extends RefCounted
## Tecido e cabelo: material espacial (shader) com trama procedural e
## movimento de tecido no vertex shader — sem textura binária.
##
## Uso (coordenador):
##   const Tecido := preload("res://scripts/tecido.gd")
##   var mat_camisa: ShaderMaterial = Tecido.material_roupa({
##       "nivel": Config.nivel_atual(), "semente": 3.7, "sujeira": 0.35})
##   var mat_cabelo: ShaderMaterial = Tecido.material_cabelo({...})
##   # a cada frame, POR PERSONAGEM (material próprio, nunca compartilhado):
##   Tecido.atualizar(mat_camisa, velocidade_mundo, intensidade_vento, delta)
##   Tecido.atualizar(mat_cabelo, velocidade_mundo, intensidade_vento, delta)
##   # ao trocar a qualidade:
##   Tecido.definir_nivel(mat_camisa, Config.nivel_atual())
##
## Contrato da malha (frente dos personagens MakeHuman):
## - ARRAY_COLOR: cor base (albedo) por vértice, em LINEAR (o COLOR do
##   shader não converte): gravar cor pensada em sRGB crua sai escura;
##   converter com Color.srgb_to_linear() ao montar a malha.
## - ARRAY_TEX_UV: UV da malha (trama/fios/sujeira moram aqui).
## - ARRAY_TEX_UV2: x = peso_tecido 0..1 (0 preso ao corpo, 1 borda livre:
##   barra da camisa, manga, barra da calça, pontas do cabelo);
##   y = zona (id inteiro em float, só dessincroniza fase/costura).
##   Sem UV2 o Godot entrega (0,0): peso 0 = tecido parado, sem crash.
## - ARRAY_TANGENT recomendado (relevo da trama/fios usa NORMAL_MAP;
##   sem tangente o relevo some ou fica torto). Costura/sujeira moram
##   no UV: a emenda do UV pode aparecer nelas (escala_trama inteira
##   mantém a trama contínua na emenda).
## - Roupa é camada deslocada da pele: "gap" (opção, metros) é essa
##   distância; o shader nunca desloca pra dentro ao longo da normal
##   além de 50% do gap (colisão aproximada, ver abaixo).
##
## Ordem skinning × vertex() no Godot 4 (verificado): VERTEX e NORMAL
## chegam ao vertex() JÁ deformados pelos ossos (pós-skinning), em
## espaço do modelo. Ou seja, o deslocamento daqui é somado DEPOIS do
## skinning — vento/inércia/gravidade são calculados em espaço do
## mundo e convertidos pra espaço do modelo pela transposta da
## MODEL_MATRIX (assume escala uniforme ~1, verdade nos personagens).
## Consequências boas: a barra balança na direção certa do mundo mesmo
## com o braço girado, e o passe de sombra roda o mesmo vertex(), então
## a sombra acompanha o balanço. Consequência ruim: fase baseada em
## VERTEX "nada" um pouco com a animação — por isso a fase usa
## principalmente zona+semente, e VERTEX.y só como tempero.
##
## Colisão aproximada (honesto): não há simulação verlet nem colisão
## real com o corpo. O que há: (1) amplitude contida em centímetros e
## proporcional a peso^2 (perto do corpo quase não mexe); (2) clamp da
## componente ao longo da normal: pra dentro, no máximo 50% do gap —
## a borda nunca atravessa a pele na direção da normal; (3) inércia e
## vento são majoritariamente tangenciais. O que ainda pode acontecer:
## deslize tangencial sobre região côncava (axila, entre as pernas)
## encostando/atravessando levemente, e a barra não "dobra" ao bater
## numa perna ao correr. Verlet completo faria falta pra capa/saia
## longa ou tecido agarrável — camisa/calça/cabelo curto, não.
## Reação a movimento brusco: atualizar() deriva a aceleração do
## corpo e alimenta uma mola amortecida (uniform "impulso", teto
## 4cm, sempre sob o clamp de amplitude e o da normal) — arrancada
## e pouso da escalada, virada e parada fazem a borda atrasar e
## balançar uma vez antes de assentar, sem evento manual.
##
## Qualidade (uniform "nivel" 0/1/2 = Baixa/Média/Alta do Config):
## 0: trama de 1 par de senos, sem normal procedural, sem costura,
##    sujeira de 1 oitava, flutter do vertex reduzido (movimento fica:
##    é silhueta, barato e é o que o olho vê).
## 1: + normal da trama, costura na barra, sujeira completa.
## 2: + 2ª oitava de sujeira/desgaste e relevo de costura mais forte.
## Trama sempre com fade por fwidth: de longe some em vez de cintilar.
## Sem loops, sem textura: custo é ALU puro, dezenas de ops/pixel na
## área do personagem (fração pequena da tela). Fog e sombras do
## projeto funcionam: é shader espacial comum, nada desligado.
##
## Opções aceitas (Dictionary, todas opcionais):
##   nivel: int 0..2 (padrão 1)        semente: float (fase por personagem)
##   amplitude: float metros, teto do deslocamento (roupa 0.05, cabelo 0.035)
##   gap: float metros roupa↔pele (padrão 0.012; cabelo 0.006)
##   vento_direcao: Vector3 mundo (padrão (1, 0, 0.35), normalizada aqui)
##   escala_trama: float fios por unidade de UV (roupa, padrão 420)
##   escala_fio: float fios por unidade de UV (cabelo, padrão 260)
##   fio_no_u: bool — true se o comprimento do fio corre no U (padrão false = V)
##   sujeira: float 0..1 (padrão 0.3)  desgaste: float 0..1 (padrão 0.25)
##   rugosidade: float (roupa 0.88, cabelo 0.42)
##   brilho: float 0..1 sheen do cabelo (padrão 0.6)
##   cor_tinta: Color multiplicador sobre a cor do vértice (padrão branco)
## Qualquer outra chave com nome de uniform existente é repassada.
##
## POOL DE MATERIAIS (core/pool): personagem que sai de cena devolve
## os 3 materiais (devolver_material) e o próximo reusa sem criar
## ShaderMaterial novo — estado da mola/tempo é resetado na
## devolução e as opções são reaplicadas na retirada. Quem não
## devolver continua funcionando (material_* cria novo, como antes);
## o pool só guarda até 12 por tipo.

const _VERTEX_COMUM: String = """
uniform int nivel = 1;
uniform float tempo = -1.0;
uniform vec3 velocidade = vec3(0.0);
uniform float vento = 0.0;
uniform vec3 vento_direcao = vec3(0.94, 0.0, 0.33);
uniform float semente = 0.0;
uniform float amplitude = 0.05;
uniform float gap = 0.012;
// Deslocamento extra de mola (mundo, metros): reação a aceleração/
// pouso/virada calculada em atualizar(). Já vem limitado a ~4cm.
uniform vec3 impulso = vec3(0.0);

varying vec4 v_cor;
varying float v_peso;
varying float v_zona;
varying vec3 v_local;

void vertex() {
	v_cor = COLOR;
	v_local = VERTEX;
	float peso = clamp(UV2.x, 0.0, 1.0);
	v_peso = peso;
	v_zona = UV2.y;
	float w = peso * peso;
	if (w > 0.0004) {
		float t = tempo < 0.0 ? TIME : tempo;
		// Mundo -> modelo (escala uniforme: inversa = transposta).
		mat3 inv_modelo = transpose(mat3(MODEL_MATRIX));
		vec3 vento_m = inv_modelo * vento_direcao;
		vec3 vel_m = inv_modelo * velocidade;
		vec3 baixo_m = inv_modelo * vec3(0.0, -1.0, 0.0);
		float fase = semente * 6.2831 + v_zona * 1.71 + VERTEX.y * 2.3;
		float rapidez = length(velocidade.xz);
		// Clamps no shader também: uniform absurdo (teleporte, bug de
		// quem chama) vira tecido no teto, nunca explosão de vértice.
		float vento_c = clamp(vento, 0.0, 2.0);
		float amplitude_c = clamp(amplitude, 0.0, 0.08);
		float gap_c = clamp(gap, 0.002, 0.04);

		// Vento: rajada lenta dessincronizada + flutter rápido pequeno.
		// A rajada chega na borda livre com atraso (fase por peso):
		// a onda viaja até a ponta em vez de a peça inteira pular junta.
		float rajada = 0.55 + 0.45 * sin(t * 1.7 + fase - peso * 1.4)
			* (0.7 + 0.3 * sin(t * 4.3 + fase * 1.3 - peso * 2.2));
		vec3 disp = vento_m * (vento_c * rajada * 0.030);
		if (nivel > 0) {
			float flutter = sin(t * 9.0 + fase * 2.0 + VERTEX.x * 14.0
				- peso * 3.0);
			disp += NORMAL * (flutter * 0.004 * clamp(vento, 0.0, 1.5));
		}

		// Inércia: atraso oposto à velocidade do corpo (teto ~3,5 cm).
		vec3 atraso = -vel_m * 0.011;
		float atraso_len = length(atraso);
		if (atraso_len > 0.035) {
			atraso *= 0.035 / atraso_len;
		}
		disp += atraso;

		// Gravidade na borda: cai parado, levanta ao correr/ventar.
		float levantar = clamp(rapidez / 4.5, 0.0, 0.75)
			+ clamp(vento, 0.0, 1.0) * 0.35;
		disp += baixo_m * (0.010 * (1.0 - clamp(levantar, 0.0, 0.9)));

		// Ondulação ao correr, ao longo da normal (barra "respira").
		if (nivel > 0 && rapidez > 0.4) {
			float onda = sin(t * (6.0 + rapidez * 2.4) + fase
				+ VERTEX.y * 9.0 - peso * 2.6);
			disp += NORMAL * (onda * 0.010 * clamp(rapidez / 5.0, 0.0, 1.0));
		}

		// Respiracao idle: parado, a borda livre sobe/desce 2-3 mm
		// no ritmo do folego (dessincronizado por semente/zona) —
		// close de cutscene na casa nao parece estatua. Some ao
		// andar/correr (a ondulacao assume) e nao custa seno novo
		// alem deste; nivel 0 mantem (silhueta barata).
		float idle = 1.0 - clamp(rapidez / 0.6, 0.0, 1.0);
		if (idle > 0.01) {
			disp += NORMAL * (sin(t * 1.75 + fase * 1.3) * 0.0026 * idle);
			disp += baixo_m * (sin(t * 1.75 + fase * 1.3 + 1.2)
				* 0.0016 * idle);
		}

		// Mola de impulso: barra/manga/ponta atrasam na arrancada da
		// escalada, continuam no pouso e balançam até assentar.
		disp += inv_modelo * impulso;

		disp *= w;
		float disp_len = length(disp);
		if (disp_len > amplitude_c) {
			disp *= amplitude_c / disp_len;
		}
		// Colisão aproximada: pra dentro, no máximo 50% do gap
		// (margem p/ a suavização da camada não encostar na pele).
		float ao_longo = dot(disp, NORMAL);
		float limite_dentro = -gap_c * 0.5;
		if (ao_longo < limite_dentro) {
			disp -= NORMAL * (ao_longo - limite_dentro);
		}
		VERTEX += disp;
	}
}
"""

const _FRAGMENT_COMUM: String = """
uniform float sujeira = 0.06;
uniform float desgaste = 0.12;
uniform float rugosidade = 0.88;
uniform vec4 cor_tinta : source_color = vec4(1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
"""

const _SHADER_ROUPA: String = """
shader_type spatial;
render_mode cull_disabled;
""" + _VERTEX_COMUM + """
uniform float escala_trama = 420.0;
uniform float altura = 1.8;
""" + _FRAGMENT_COMUM + """
// Retângulo com borda costurada em espaço local (bolso): 1 dentro,
// linha de pontos na borda. xy = plano do retângulo já projetado.
float bolso(vec2 p, vec2 centro, vec2 meio) {
	vec2 d = abs(p - centro) - meio;
	float dentro = 1.0 - smoothstep(-0.002, 0.002, max(d.x, d.y));
	float borda = (1.0 - smoothstep(0.0015, 0.004, abs(max(d.x, d.y) + 0.006)))
		* step(0.45, fract((p.x + p.y) * 260.0));
	return dentro * 0.55 + borda;
}

void fragment() {
	vec3 base = v_cor.rgb * cor_tinta.rgb;
	float k = altura / 1.8;
	float zona = v_zona;

	// Trama tecida: urdume x trama com passa-por-cima/por-baixo.
	vec2 uv_t = UV * escala_trama;
	// Fade antes do Nyquist (0,5 ciclo/px), como no cabelo: o fator
	// antigo (0,55) deixava metade do contraste a 1 ciclo/px e a
	// trama virava moiré cintilante a distância média.
	float fade = clamp(1.0 - fwidth(uv_t.x) * 1.25, 0.0, 1.0)
		* clamp(1.0 - fwidth(uv_t.y) * 1.25, 0.0, 1.0);
	float sx = sin(uv_t.x * 6.28318 + sin(uv_t.y * 0.37) * 0.12);
	float sy = sin(uv_t.y * 6.28318 + sin(uv_t.x * 0.31) * 0.10);
	float tecido = sx * sy;
	// Fio alternado: um eixo ligeiramente mais claro no cruzamento,
	// com irregularidade pequena para evitar o padrão quadriculado perfeito.
	vec2 celula = floor(uv_t);
	float alterna = mod(celula.x + celula.y, 2.0);
	float fio_luz = mix(sx, sy, alterna);
	float fiapo = ruido(UV * 93.0 + v_zona * 5.3);
	float brilho_trama = 1.0 + tecido * 0.014 * fade
		+ fio_luz * 0.006 * fade + (fiapo - 0.5) * 0.006 * fade;
	base *= brilho_trama;

	if (nivel > 0) {
		// Relevo cruzado com leve variação de espessura entre fios.
		float espessura_x = 0.040 + fiapo * 0.012;
		float espessura_y = 0.040 + (1.0 - fiapo) * 0.012;
		vec3 nmap = vec3(0.5 + cos(uv_t.x * 6.28318) * espessura_x * fade,
			0.5 + cos(uv_t.y * 6.28318) * espessura_y * fade, 1.0);
		NORMAL_MAP = normalize(nmap);
		NORMAL_MAP_DEPTH = 0.16;
	}

	// Costura: isolinha de peso perto da borda vira linha de pontos
	// seguindo a barra/manga (o peso cresce rumo à borda livre).
	if (nivel > 0) {
		float banda = smoothstep(0.60, 0.68, v_peso)
			* (1.0 - smoothstep(0.73, 0.81, v_peso));
		float ponto = step(0.55, fract(UV.x * 160.0 + v_zona * 7.0));
		float costura = banda * ponto * fade;
		base *= 1.0 - costura * 0.08;
		if (nivel > 1) {
			NORMAL_MAP_DEPTH += costura * 0.5;
		}
	}

	// ---- detalhe de peça por zona (espaço local, segue o corpo) ----
	// zona 1 camisa, 2 calça, 3 cinto/calçado. Gola, punho, barra,
	// bolso, braguilha, cadarço: é o que separa roupa de segunda pele.
	if (nivel > 0) {
		vec3 lp = v_local;
		float by = v_cor.a * altura;  // altura no repouso (alpha)
		float frente = smoothstep(0.02 * k, 0.07 * k, lp.z);
		float banda_borda = smoothstep(0.80, 0.96, v_peso);
		if (zona > 0.5 && zona < 1.5) {
			// Gola canelada: banda na borda alta (pescoço), rib vertical.
			float gola = smoothstep(0.62, 0.92, v_peso)
				* smoothstep(0.74 * altura, 0.82 * altura, by);
			float rib = 0.96 + 0.04 * sin(atan(lp.x, lp.z) * 64.0);
			base *= mix(1.0, 0.90 * rib, gola);
			// Punho da manga e barra: banda + sombra fina na aresta
			// (espessura legivel da borda, sem risca dupla: o bolso
			// de peito e a cava ja vivem na cor do vertice; repetir
			// aqui somava duas linhas deslocadas = mancha no close).
			float punho = banda_borda * smoothstep(0.17 * k, 0.23 * k, abs(lp.x));
			float barra = banda_borda
				* (1.0 - smoothstep(0.60 * altura, 0.66 * altura, by))
				* (1.0 - smoothstep(0.17 * k, 0.23 * k, abs(lp.x)));
			base *= 1.0 - max(punho, barra) * 0.14;
			float aresta = smoothstep(0.93, 1.0, v_peso);
			base *= 1.0 - aresta * 0.07;
			// Pala das costas + costura central (o que a câmera vê).
			float pala = (1.0 - smoothstep(0.003, 0.009,
				abs(by - 0.775 * altura)))
				* smoothstep(-0.02 * k, -0.07 * k, lp.z)
				* step(0.45, fract(lp.x * 320.0));
			base *= 1.0 - pala * 0.16;
		} else if (zona > 1.5 && zona < 2.5) {
			// Braguilha/bolso frontal ja vivem na cor do vertice;
			// aqui so o bolso traseiro (sem duplicar linha).
			// Bolsos traseiros retangulares.
			float atras = smoothstep(-0.02 * k, -0.07 * k, lp.z);
			float bolso_t = bolso(vec2(abs(lp.x), by),
				vec2(0.088 * k, 0.515 * altura),
				vec2(0.052 * k, 0.055 * k)) * atras;
			base *= 1.0 - bolso_t * 0.18;
			// Barra da calca: banda + aresta (joelho gasto ja e
			// vertice; clarear de novo virava mancha clara).
			base *= 1.0 - banda_borda
				* (1.0 - smoothstep(0.10 * altura, 0.16 * altura, by)) * 0.13;
			base *= 1.0 - smoothstep(0.93, 1.0, v_peso) * 0.14;
		} else if (zona > 2.5 && zona < 3.5) {
			// Sola escura + biqueira costurada + cadarços em barras.
			float sola = 1.0 - smoothstep(0.018 * k, 0.030 * k, by);
			base *= mix(1.0, 0.45, sola);
			// Cadarco ja vive na cor do vertice (faixa no peito do
			// pe); repetir aqui desalinhava e virava grade.
			// Furos do cinto na frente.
			float cinto_y = smoothstep(0.545 * altura, 0.565 * altura, by)
				* (1.0 - smoothstep(0.585 * altura, 0.605 * altura, by));
			float furo = cinto_y * frente
				* (1.0 - smoothstep(0.002, 0.005,
					abs(fract(lp.x * 55.0 / k) - 0.5) * 0.018 * k))
				* (1.0 - smoothstep(0.006, 0.012,
					abs(by - 0.575 * altura)));
			base *= 1.0 - furo * 0.5;
		}
		// Dobras: ruído alongado na vertical escurece o vinco e o
		// relevo acompanha — tecido amassado, não tubo liso.
		float dobra_larga = ruido(vec2(UV.x * 8.0, UV.y * 3.2) + zona * 4.7);
		float dobra_fina = ruido(vec2(UV.x * 26.0, UV.y * 7.0) + zona * 6.1);
		float vinco = smoothstep(0.62, 0.91, dobra_fina)
			* (0.55 + 0.45 * smoothstep(0.42, 0.78, dobra_larga));
		float vale = smoothstep(0.58, 0.9, dobra_larga) * (1.0 - vinco);
		base *= 1.0 - vinco * 0.065 + vale * 0.018;
		if (nivel > 1) {
			NORMAL_MAP_DEPTH += vinco * 0.2 + vale * 0.045;
		}
	}

	// Sujeira: ruído em UV (estável na animação), mais forte na borda
	// e na parte baixa da peça; desgaste clareia a borda.
	float n1 = ruido(UV * 7.0 + v_zona * 3.1);
	float sujeira_local = sujeira * smoothstep(0.50, 0.95, n1)
		* (0.45 + 0.55 * v_peso);
	if (nivel > 1) {
		float n2 = ruido(UV * 26.0 + v_zona);
		sujeira_local *= 0.7 + 0.6 * n2;
	}
	base = mix(base, vec3(0.34, 0.30, 0.25), clamp(sujeira_local, 0.0, 0.38));
	float gasto = desgaste * v_peso * v_peso * smoothstep(0.5, 0.9, n1);
	base = mix(base, base * 1.35 + vec3(0.05), clamp(gasto, 0.0, 0.5));

	ALBEDO = base;
	ROUGHNESS = clamp(rugosidade + tecido * 0.04 * fade
		+ sujeira_local * 0.15 - gasto * 0.1, 0.72, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.08;
}
"""

const _SHADER_CABELO: String = """
shader_type spatial;
render_mode cull_disabled;
""" + _VERTEX_COMUM + """
uniform float escala_fio = 260.0;
uniform float fio_no_u = 0.0;
uniform float brilho = 0.12;
""" + _FRAGMENT_COMUM + """
void fragment() {
	vec3 base = v_cor.rgb * cor_tinta.rgb;

	// Fios direcionais ao longo do comprimento (padrão: comprimento
	// no V, fios lado a lado no U). O desenho antigo lia como massa
	// com listras em luz rasante: seno de albedo + normal periódico
	// forte + roughness pela fase do seno, tudo coerente fio a fio,
	// e fade por fwidth permissivo demais (a 1 ciclo/px ainda
	// entregava metade do contraste: moiré a distância média).
	// Agora: amplitude baixa, sorte por fio, mechas com luz própria
	// e fade que some antes de aliasar — de longe sobra a mecha,
	// no close sobra fio irregular, nunca grade de veludo cotelê.
	float ao_longo = mix(UV.y, UV.x, fio_no_u);
	float atraves = mix(UV.x, UV.y, fio_no_u);
	// Mechas: ruído alongado ao longo do fio (varia rápido através,
	// devagar ao longo). Escala presa à escala_fio: mecha ~36 fios.
	float mecha = ruido(vec2(atraves * escala_fio * 0.028 + v_zona * 5.0,
		ao_longo * escala_fio * 0.006));
	// Ondulação da direção dependendo de ao_longo E atraves: mechas
	// vizinhas derivam diferente (antes era função só de ao_longo e
	// todas as listras ondulavam juntas, régua torta).
	float onda = (ruido(vec2(ao_longo * 7.0, atraves * 3.0 + v_zona))
		- 0.5) * 0.010;
	vec2 uv_f = vec2((atraves + onda) * escala_fio, ao_longo * escala_fio);
	// 0,5 ciclo/px já é Nyquist (fio de 2px): contraste ali cintila.
	float fade = clamp(1.15 - fwidth(uv_f.x) * 1.7, 0.0, 1.0);
	// Sorte por fio suavizada entre vizinhos modula a AMPLITUDE do
	// perfil (zeros do seno alinhados = sem descontinuidade na
	// borda do fio): picos de brilho dessincronizados, sem grade.
	float id_fio = floor(uv_f.x);
	float sorte = mix(hash21(vec2(id_fio, v_zona * 17.0)),
		hash21(vec2(id_fio + 1.0, v_zona * 17.0)),
		smoothstep(0.2, 0.8, fract(uv_f.x)));
	float perfil = sin(uv_f.x * 6.28318) * (0.30 + 0.70 * sorte);
	float luz_fio = 1.0 + perfil * 0.040 * fade;
	// Mecha com luz própria + raiz mais escura, ponta mais clara.
	luz_fio *= (0.93 + 0.24 * mecha) * (0.95 + 0.08 * v_peso);
	base *= luz_fio;

	if (nivel > 0) {
		// Relevo contido (amplitude 0,22->0,13, profundidade
		// 0,8->0,55) e modulado por sorte/mecha: em luz rasante o
		// normal periódico era o maior gerador de listra especular.
		// O y pela mecha inclina cada mecha um tico, quebrando a
		// banda especular contínua ao longo do comprimento.
		vec3 nmap = vec3(0.5 + cos(uv_f.x * 6.28318) * 0.06 * fade
				* (0.35 + 0.65 * sorte),
			0.5 + (mecha - 0.5) * 0.12 * fade, 1.0);
		NORMAL_MAP = normalize(nmap);
		NORMAL_MAP_DEPTH = 0.18;
	}

	// Poeira sutil (cinzas de Aracaju) nas pontas, reaproveitando a
	// mecha em vez de um terceiro ruído (custo igual ou menor).
	float poeira = sujeira * 0.5 * smoothstep(0.45, 0.9, mecha)
		* (0.3 + 0.7 * v_peso);
	base = mix(base, vec3(0.42, 0.39, 0.35), clamp(poeira, 0.0, 0.30));

	ALBEDO = base * 1.05 + vec3(0.008, 0.007, 0.006);
	// Rugosidade varia por fio/mecha, nunca pela fase do seno (fase
	// na roughness = listra especular garantida em luz rasante).
	ROUGHNESS = clamp(rugosidade + (sorte - 0.5) * 0.06 * fade
		+ (mecha - 0.5) * 0.05 + poeira * 0.2, 0.78, 0.98);
	METALLIC = 0.0;
	SPECULAR = 0.06;
	// Brilho anisotrópico aproximado e barato: sheen de fresnel na cor
	// do cabelo, modulado pela mecha pra não virar rim de plástico
	// uniforme. Não é Kajiya-Kay: sem light() próprio, pra não
	// perder ambiente/fog/sombra do projeto.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * fresnel * brilho * 0.06 * (0.5 + 0.5 * mecha);
}
"""

## Pele: poro/micro-relevo procedural, oleosidade na zona T, veia e
## tendão sutis no antebraço/mão, sujeira de cinza nas extremidades e
## um fresnel quente que aproxima o SSS sem fingir SSS de verdade.
## Alpha da cor do vértice = altura no repouso/altura (0..1), gravado
## pelo corpo_humano.gd; sem isso (alpha 1) os efeitos por faixa
## somem e sobra só o poro — degrada sem quebrar.
const _SHADER_PELE: String = """
shader_type spatial;
render_mode cull_back;
uniform int nivel = 1;
uniform float sujeira = 0.05;
uniform float rugosidade = 0.62;
uniform float altura = 1.8;
uniform float semente = 0.0;

varying vec4 v_cor;
varying vec3 v_local;

void vertex() {
	v_cor = COLOR;
	v_local = VERTEX;
}

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec3 base = v_cor.rgb;
	// Dessatura um tico: sob luz quente de casa a pele lia laranja.
	base = mix(base, vec3(dot(base, vec3(0.333))), 0.34);
	float k = altura / 1.8;
	float by = v_cor.a * altura;
	// Variação dérmica em três escalas: subtom largo, rubor suave e
	// pequenas diferenças locais (sem transformar pele em mármore).
	float mancha = ruido(UV * 9.0 + semente);
	float subtom = ruido(UV * 23.0 + semente * 1.7);
	base *= 0.989 + 0.018 * mancha;
	base *= mix(vec3(0.99, 0.965, 0.95), vec3(1.012, 0.99, 0.982), subtom);
	float poro = 0.0;
	float fade_poro = 0.0;
	if (nivel > 0) {
		// Poro e microtextura: contraste baixo, fade antes de cintilar.
		vec2 uv_p = UV * 1500.0;
		fade_poro = clamp(1.1 - fwidth(uv_p.x) * 1.6, 0.0, 1.0)
			* clamp(1.1 - fwidth(uv_p.y) * 1.6, 0.0, 1.0);
		poro = ruido(uv_p + semente * 7.0);
		float poro2 = ruido(uv_p * 0.37 + 31.0);
		float micro_poro = smoothstep(0.64, 0.94, poro);
		base *= 1.0 - micro_poro * 0.024 * fade_poro;
		base *= 0.989 + 0.021 * poro2 * fade_poro;
		// Relevo de poro e pequenas irregularidades da superfície.
		vec3 nmap = vec3(0.5 + (poro - 0.5) * 0.22 * fade_poro,
			0.5 + (poro2 - 0.5) * 0.21 * fade_poro, 1.0);
		NORMAL_MAP = normalize(nmap);
		NORMAL_MAP_DEPTH = 0.12;
	}
	// Veia/tendão do antebraço e dorso da mão: estrias azuladas
	// alongadas, só na faixa de altura do braço e longe do tronco.
	if (nivel > 0) {
		float faixa_braco = smoothstep(0.40 * altura, 0.46 * altura, by)
			* (1.0 - smoothstep(0.60 * altura, 0.66 * altura, by))
			* smoothstep(0.20 * k, 0.26 * k, abs(v_local.x));
		float estria = ruido(vec2(UV.x * 150.0 + UV.y * 40.0, UV.y * 18.0) + semente);
		float veia = smoothstep(0.60, 0.88, estria) * faixa_braco;
		base = mix(base, base * vec3(0.72, 0.78, 0.95), veia * 0.09);
	}
	// Sujeira de cinza: extremidades (mãos, pernas, pés) e pescoço.
	float extremidade = (1.0 - smoothstep(0.30 * altura, 0.55 * altura, by))
		+ smoothstep(0.20 * k, 0.27 * k, abs(v_local.x))
			* (1.0 - smoothstep(0.55 * altura, 0.70 * altura, by));
	float sujeira_local = sujeira * clamp(extremidade, 0.0, 1.0)
		* smoothstep(0.45, 0.9, ruido(UV * 13.0 + semente * 3.0));
	base = mix(base, vec3(0.30, 0.27, 0.23), clamp(sujeira_local, 0.0, 0.42));
	ALBEDO = base * 0.99;
	// Zona T (testa/nariz) mais oleosa; resto fosco com variação.
	float zona_t = smoothstep(0.86 * altura, 0.92 * altura, by)
		* (1.0 - smoothstep(0.05 * k, 0.09 * k, abs(v_local.x)));
	ROUGHNESS = clamp(rugosidade - zona_t * 0.04
		+ (poro - 0.5) * 0.08 * fade_poro
		+ sujeira_local * 0.25, 0.28, 0.95);
	METALLIC = 0.0;
	SPECULAR = 0.12;
	// SSS aproximado: borda quente contra a luz (orelha, nariz,
	// dedo). Não é translucência de verdade — é o truque barato.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * vec3(1.15, 0.55, 0.40) * fresnel * 0.010;
}
"""

## Tecido da casa (rodada 500): cortina/tapete/manta/toalha em malha
## fundida com cor de vértice. Trama procedural com fade por fwidth,
## sheen de fresnel e balanço de cortina preso no topo (uniforms
## topo_y/base_y em espaço do modelo; vento 0 = tapete parado).
## Sem textura binária; custo é ALU na área da peça.
const _SHADER_CASA: String = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 cor_tinta : source_color = vec4(1.0);
uniform float escala_trama_casa = 90.0;
uniform float rugosidade_casa = 0.92;
uniform float vento_casa = 0.0;
uniform float topo_y = 3.0;
uniform float base_y = 0.0;
uniform float semente_casa = 0.0;
uniform float translucidez = 0.0;
varying vec4 v_cor;
varying vec3 v_local;
void vertex() {
	v_cor = COLOR;
	v_local = VERTEX;
	float faixa = max(topo_y - base_y, 0.001);
	float peso = clamp((topo_y - VERTEX.y) / faixa, 0.0, 1.0);
	float w = peso * peso * clamp(vento_casa, 0.0, 1.5);
	if (w > 0.0004) {
		float fase = semente_casa * 6.2831 + VERTEX.x * 2.1
			+ VERTEX.z * 1.7;
		VERTEX.z += sin(TIME * 1.35 + fase - peso * 1.6) * 0.035 * w;
		VERTEX.x += sin(TIME * 0.9 + fase * 1.3 - peso) * 0.012 * w;
		VERTEX.y += sin(TIME * 1.8 + fase * 0.7) * 0.006 * w;
	}
}
void fragment() {
	vec2 uv = v_local.xz + v_local.yy * 0.37;
	float fade = clamp(1.6 - fwidth(uv.x + uv.y)
		* escala_trama_casa * 0.22, 0.0, 1.0);
	float trama = sin(uv.x * escala_trama_casa)
		* sin(uv.y * escala_trama_casa);
	float fio = sin((uv.x + uv.y) * escala_trama_casa * 0.5);
	vec3 base = v_cor.rgb * cor_tinta.rgb;
	base *= 1.0 + (trama * 0.055 + fio * 0.025) * fade;
	ALBEDO = base;
	ALPHA = v_cor.a * cor_tinta.a;
	ROUGHNESS = clamp(rugosidade_casa - trama * 0.05 * fade,
		0.35, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.18;
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)),
		0.0, 1.0), 3.0);
	EMISSION = base * (fresnel * 0.05
		+ translucidez * 0.10);
}
"""

static var _shader_roupa: Shader = null
static var _shader_cabelo: Shader = null
static var _shader_pele: Shader = null
static var _shader_casa: Shader = null
const PoolCore := preload("res://scripts/core/pool.gd")
static var _pools_material: Dictionary = {}  # tipo -> core/pool
## Uniforms conhecidos por shader + limites de opção: antes eram
## reconstruídos (Dictionary novo) a cada material criado — dezenas
## de NPCs/peças na montagem do mundo.
static var _uniforms_por_shader: Dictionary = {}
const _LIMITES_OPCAO: Dictionary = {
	"amplitude": [0.0, 0.08], "gap": [0.002, 0.04],
	"sujeira": [0.0, 1.0], "desgaste": [0.0, 1.0],
	"rugosidade": [0.05, 1.0], "brilho": [0.0, 1.0]}


static func _obter_shader(cabelo: bool) -> Shader:
	if cabelo:
		if _shader_cabelo == null:
			_shader_cabelo = Shader.new()
			_shader_cabelo.code = _SHADER_CABELO
		return _shader_cabelo
	if _shader_roupa == null:
		_shader_roupa = Shader.new()
		_shader_roupa.code = _SHADER_ROUPA
	return _shader_roupa


static func _aplicar_opcoes(mat: ShaderMaterial, opcoes: Dictionary) -> void:
	var conhecidos: Dictionary = _uniforms_por_shader.get(mat.shader, {})
	if conhecidos.is_empty():
		for info: Dictionary in mat.shader.get_shader_uniform_list():
			conhecidos[String(info.get("name", ""))] = true
		_uniforms_por_shader[mat.shader] = conhecidos
	for chave: Variant in opcoes.keys():
		var nome: String = String(chave)
		if nome == "vento_direcao":
			if opcoes[chave] is Vector3:
				var dir: Vector3 = opcoes[chave]
				if dir.length() > 0.001:
					mat.set_shader_parameter(nome, dir.normalized())
		elif nome == "fio_no_u":
			mat.set_shader_parameter(nome, 1.0 if bool(opcoes[chave]) else 0.0)
		elif nome in ["amplitude", "gap", "sujeira", "desgaste", "rugosidade", "brilho"]:
			# Opção fora da faixa é erro de quem chama; limitar aqui
			# evita tecido atravessando o corpo ou material quebrado.
			var faixa: Array = _LIMITES_OPCAO[nome]
			mat.set_shader_parameter(nome,
				clampf(float(opcoes[chave]), float(faixa[0]), float(faixa[1])))
		elif nome == "nivel":
			mat.set_shader_parameter(nome, clampi(int(opcoes[chave]), 0, 2))
		elif nome in ["escala_trama", "escala_fio"]:
			# A UV da malha é o corpo INTEIRO em 0..1 (não atlas de
			# peça): escala 680 = fio de ~2mm que a 2m já aliasa e
			# lia como trama de rede nos prints do aparelho. O valor
			# de quem chama é remapeado p/ a faixa que a UV sustenta
			# (trama ~240, fio ~210 no teto) sem mudar a API.
			var teto: float = 240.0 if nome == "escala_trama" else 210.0
			mat.set_shader_parameter(nome,
				clampf(float(opcoes[chave]) * 0.36, 60.0, teto))
		elif nome == "semente":
			mat.set_shader_parameter(nome,
				clampf(float(opcoes[chave]), -1000.0, 1000.0))
		elif conhecidos.has(nome) and nome != "impulso":
			mat.set_shader_parameter(nome, opcoes[chave])
		# Chave desconhecida é ignorada de propósito: opção velha de uma
		# rodada anterior não pode quebrar o material.


static func _novo_material(shader: Shader, opcoes: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_aplicar_opcoes(mat, opcoes)
	return mat


## Pool por tipo ("roupa"|"cabelo"|"pele") sobre o core/pool:
## reuso LIFO, devolução dupla/estranha recusada, teto de guardados.
static func _criar_material_tipo(tipo: String) -> ShaderMaterial:
	match tipo:
		"cabelo":
			return material_cabelo()
		"pele":
			return material_pele()
		_:
			return material_roupa()


static func _pool_material(tipo: String) -> RefCounted:
	if _pools_material.has(tipo):
		return _pools_material[tipo] as RefCounted
	var pool: RefCounted = PoolCore.new(
		_criar_material_tipo.bind(tipo),
		Callable(),
		func(mat: ShaderMaterial) -> void:
			# Reset: mola/tempo/uniforms dinâmicos não vazam pro
			# próximo personagem que reusar o material.
			if mat.has_meta("tecido_estado"):
				mat.remove_meta("tecido_estado")
			mat.set_shader_parameter("tempo", -1.0)
			mat.set_shader_parameter("velocidade", Vector3.ZERO)
			mat.set_shader_parameter("vento", 0.0)
			mat.set_shader_parameter("impulso", Vector3.ZERO)
			# Sujeira/desgaste do dono anterior não vazam (Frente AZ:
			# sobrevivente gasto não pode sujar o vizinho seguinte).
			if mat.shader != null and mat.shader.get_shader_uniform_list() \
					.any(func(u: Dictionary) -> bool:
						return String(u.get("name", "")) == "desgaste"):
				mat.set_shader_parameter("desgaste", 0.12)
				mat.set_shader_parameter("sujeira", 0.06),
		12)
	_pools_material[tipo] = pool
	return pool


## Retira material do pool (ou cria) já com as opções aplicadas.
## Par de devolver_material(): personagem/NPC temporário usa isto.
static func obter_material(tipo: String,
		opcoes: Dictionary = {}) -> ShaderMaterial:
	var mat: ShaderMaterial = _pool_material(tipo).pegar() as ShaderMaterial
	if tipo == "cabelo":
		# Padrões do material_cabelo que a opção pode não trazer.
		if not opcoes.has("amplitude"):
			mat.set_shader_parameter("amplitude", 0.035)
		if not opcoes.has("gap"):
			mat.set_shader_parameter("gap", 0.006)
		if not opcoes.has("rugosidade"):
			mat.set_shader_parameter("rugosidade", 0.86)
		if not opcoes.has("sujeira"):
			mat.set_shader_parameter("sujeira", 0.05)
	_aplicar_opcoes(mat, opcoes)
	return mat


## Devolve material retirado via obter_material(). false = material
## que não veio do pool ou devolução dupla (core/pool recusa).
static func devolver_material(tipo: String,
		mat: ShaderMaterial) -> bool:
	if mat == null:
		return false
	return bool(_pool_material(tipo).devolver(mat))


## Material de roupa (camisa/calça/manga). Um por personagem/peça.
static func material_roupa(opcoes: Dictionary = {}) -> ShaderMaterial:
	return _novo_material(_obter_shader(false), opcoes)


## Material de pele (corpo inteiro; cor por vértice em linear,
## alpha = altura no repouso/altura). Um por personagem.
static func material_pele(opcoes: Dictionary = {}) -> ShaderMaterial:
	if _shader_pele == null:
		_shader_pele = Shader.new()
		_shader_pele.code = _SHADER_PELE
	return _novo_material(_shader_pele, opcoes)


## Material de cabelo (camada sólida, pontas com peso alto no UV2).
static func material_cabelo(opcoes: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _obter_shader(true)
	if not opcoes.has("amplitude"):
		mat.set_shader_parameter("amplitude", 0.035)
	if not opcoes.has("gap"):
		mat.set_shader_parameter("gap", 0.006)
	if not opcoes.has("rugosidade"):
		mat.set_shader_parameter("rugosidade", 0.86)
	if not opcoes.has("sujeira"):
		mat.set_shader_parameter("sujeira", 0.05)
	_aplicar_opcoes(mat, opcoes)
	return mat


static func _vetor_seguro(v: Vector3, maximo: float) -> Vector3:
	if is_nan(v.x) or is_nan(v.y) or is_nan(v.z) \
			or is_inf(v.x) or is_inf(v.y) or is_inf(v.z):
		return Vector3.ZERO
	return v.limit_length(maximo)


## Alimenta o material a cada frame: velocidade do corpo em espaço do
## mundo (m/s), intensidade do vento (0 calmo, ~1 brisa forte, 2 rajada
## de tempestade de cinzas) e delta. Suaviza velocidade/vento pra troca
## brusca de direção não dar tranco no tecido, acumula o tempo próprio
## do material (pausa junto com o jogo, ao contrário do TIME) e roda
## uma molinha de impulso: a aceleração do corpo (arrancada da
## escalada, transferência de peso, pouso, virada correndo) desloca
## barra/manga/pontas com atraso e balanço amortecido, sem precisar
## de quem chama avisar evento nenhum. Entradas absurdas (teleporte:
## velocidade de centenas de m/s, vento 99) são limitadas — o tecido
## satura no teto em vez de explodir. Custo medido no harness
## (VM, Godot 4.3): ~4,3µs/chamada em movimento, ~4,1µs parado
## (estado num Array só em meta + uniform só quando muda).
# Estado por material num Array só em meta (referência: muta no
# lugar, 1 get_meta/chamada em vez de 12 get/set). Índices:
# 0 tempo, 1 vel_suave (null = ainda sem 1ª amostra), 2 vento_suave
# (null idem), 3 impulso, 4 impulso_vel, 5/6/7 últimos valores
# enviados aos uniforms velocidade/vento/impulso (null = nunca).
static func _estado(material: ShaderMaterial) -> Array:
	# has_meta antes: get_meta com default ainda loga ERROR no 4.3.
	if material.has_meta("tecido_estado"):
		var estado: Variant = material.get_meta("tecido_estado")
		if estado is Array and (estado as Array).size() == 8:
			return estado
	var novo: Array = [0.0, null, null, Vector3.ZERO, Vector3.ZERO,
		null, null, null]
	material.set_meta("tecido_estado", novo)
	return novo


## perfil: 0 = roupa (mola mais lenta/pesada, viaja mais), 1 = cabelo
## (leve: responde rápido, viaja menos). Omitido = roupa (compatível).
static func atualizar(material: ShaderMaterial, velocidade: Vector3, vento: float, delta: float, perfil: float = 0.0) -> void:
	if material == null or material.shader == null:
		return
	var dt: float = clampf(delta, 0.0, 0.05)
	if is_nan(dt):
		dt = 0.0
	var vel_alvo: Vector3 = _vetor_seguro(velocidade, 6.0)
	var vento_alvo: float = 0.0 if is_nan(vento) else clampf(vento, 0.0, 2.0)
	var estado: Array = _estado(material)
	var tempo: float = float(estado[0]) + dt
	estado[0] = tempo
	var cabelo_k: float = clampf(perfil, 0.0, 1.0)
	var vel_suave: Vector3 = vel_alvo if estado[1] == null else estado[1]
	var vel_anterior: Vector3 = vel_suave
	if dt > 0.0:
		# Cabelo acompanha o corpo mais de perto; roupa atrasa.
		vel_suave = vel_suave.lerp(vel_alvo,
			1.0 - exp(-dt * lerpf(5.0, 7.5, cabelo_k)))
		# Snap ao assentar: sem isto o lerp muda um epsilon pra
		# sempre e o uniform é reenviado todo frame à toa.
		if vel_suave.distance_squared_to(vel_alvo) < 0.000001:
			vel_suave = vel_alvo
	estado[1] = vel_suave
	var vento_suave: float = vento_alvo if estado[2] == null else float(estado[2])
	if dt > 0.0:
		vento_suave = lerpf(vento_suave, vento_alvo, 1.0 - exp(-dt * 2.5))
		if absf(vento_suave - vento_alvo) < 0.001:
			vento_suave = vento_alvo
	estado[2] = vento_suave

	# Mola do impulso (semi-implícita, subdividida em frame longo:
	# estável a 20fps sem oscilar pra sempre; zeta ~0,35 = balança
	# uma vez e assenta, como pano de verdade). Roupa: mola lenta e
	# pesada (atrasa e viaja ~3,5cm); cabelo: leve e rápida (viaja
	# menos, assenta antes) — antes os dois eram idênticos.
	var imp: Vector3 = estado[3]
	var imp_vel: Vector3 = estado[4]
	if dt > 0.0001:
		var aceleracao: Vector3 = _vetor_seguro(
			(vel_suave - vel_anterior) / dt, 18.0)
		var alvo: Vector3 = (-aceleracao
			* lerpf(0.0022, 0.0014, cabelo_k)).limit_length(
			lerpf(0.035, 0.022, cabelo_k))
		var rigidez: float = lerpf(70.0, 125.0, cabelo_k)
		var amortecimento: float = lerpf(5.6, 8.6, cabelo_k)
		var passos: int = 2 if dt > 1.0 / 30.0 else 1
		var sub: float = dt / float(passos)
		for i: int in passos:
			var forca: Vector3 = (alvo - imp) * rigidez \
				- imp_vel * amortecimento
			imp_vel = (imp_vel + forca * sub).limit_length(0.6)
			imp = (imp + imp_vel * sub).limit_length(0.04)
		if imp.length() < 0.00005 and imp_vel.length() < 0.0005:
			imp = Vector3.ZERO
			imp_vel = Vector3.ZERO
		estado[3] = imp
		estado[4] = imp_vel
	# Uniform só quando muda (parado/calmo: só o tempo, 1 envio em
	# vez de 4 por material por frame).
	if dt > 0.0 or estado[5] == null:
		material.set_shader_parameter("tempo", tempo)
	if estado[5] == null or estado[5] != vel_suave:
		material.set_shader_parameter("velocidade", vel_suave)
		estado[5] = vel_suave
	if estado[6] == null or float(estado[6]) != vento_suave:
		material.set_shader_parameter("vento", vento_suave)
		estado[6] = vento_suave
	if estado[7] == null or estado[7] != imp:
		material.set_shader_parameter("impulso", imp)
		estado[7] = imp


## Empurrão direto na mola (ex.: pouso de escalada, esbarrão) pra quem
## quiser reforçar um evento específico. Vetor em espaço do mundo,
## metros/segundo de velocidade da borda; limitado por segurança.
## Opcional: atualizar() já reage à aceleração sozinho.
static func impulso(material: ShaderMaterial, empurrao_mundo: Vector3) -> void:
	if material == null or material.shader == null:
		return
	var estado: Array = _estado(material)
	var imp_vel: Vector3 = estado[4]
	estado[4] = (imp_vel + _vetor_seguro(empurrao_mundo, 0.6)).limit_length(0.6)


## Troca o nível de qualidade (0/1/2) sem recriar o material.
static func definir_nivel(material: ShaderMaterial, nivel: int) -> void:
	if material != null and material.shader != null:
		material.set_shader_parameter("nivel", clampi(nivel, 0, 2))


## Material de tecido da casa (cortina voil/blackout, tapete,
## manta, toalha, rede): cor vem do vértice da malha fundida.
## Opções: vento (0 parado..1,5), topo_y/base_y (prisão da
## cortina), escala (trama), rugosidade, semente, translucidez
## (voil contra a luz azul da janela), cor (tinta multiplicadora).
static func material_casa(opcoes: Dictionary = {}) -> ShaderMaterial:
	if _shader_casa == null:
		_shader_casa = Shader.new()
		_shader_casa.code = _SHADER_CASA
	var mat := ShaderMaterial.new()
	mat.shader = _shader_casa
	mat.set_shader_parameter("vento_casa",
		clampf(float(opcoes.get("vento", 0.0)), 0.0, 1.5))
	mat.set_shader_parameter("topo_y", float(opcoes.get("topo_y", 3.0)))
	mat.set_shader_parameter("base_y", float(opcoes.get("base_y", 0.0)))
	mat.set_shader_parameter("escala_trama_casa",
		clampf(float(opcoes.get("escala", 90.0)), 20.0, 220.0))
	mat.set_shader_parameter("rugosidade_casa",
		clampf(float(opcoes.get("rugosidade", 0.92)), 0.35, 1.0))
	mat.set_shader_parameter("semente_casa",
		float(opcoes.get("semente", 0.0)))
	mat.set_shader_parameter("translucidez",
		clampf(float(opcoes.get("translucidez", 0.0)), 0.0, 1.0))
	if opcoes.has("cor"):
		mat.set_shader_parameter("cor_tinta", opcoes["cor"])
	return mat
