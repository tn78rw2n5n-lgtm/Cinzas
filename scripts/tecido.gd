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
##   além de 60% do gap (colisão aproximada, ver abaixo).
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
## componente ao longo da normal: pra dentro, no máximo 60% do gap —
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

void vertex() {
	v_cor = COLOR;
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
		float rajada = 0.55 + 0.45 * sin(t * 1.7 + fase)
			* (0.7 + 0.3 * sin(t * 4.3 + fase * 1.3));
		vec3 disp = vento_m * (vento_c * rajada * 0.030);
		if (nivel > 0) {
			float flutter = sin(t * 9.0 + fase * 2.0 + VERTEX.x * 14.0);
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
				+ VERTEX.y * 9.0);
			disp += NORMAL * (onda * 0.010 * clamp(rapidez / 5.0, 0.0, 1.0));
		}

		// Mola de impulso: barra/manga/ponta atrasam na arrancada da
		// escalada, continuam no pouso e balançam até assentar.
		disp += inv_modelo * impulso;

		disp *= w;
		float disp_len = length(disp);
		if (disp_len > amplitude_c) {
			disp *= amplitude_c / disp_len;
		}
		// Colisão aproximada: pra dentro, no máximo 60% do gap.
		float ao_longo = dot(disp, NORMAL);
		float limite_dentro = -gap_c * 0.6;
		if (ao_longo < limite_dentro) {
			disp -= NORMAL * (ao_longo - limite_dentro);
		}
		VERTEX += disp;
	}
}
"""

const _FRAGMENT_COMUM: String = """
uniform float sujeira = 0.3;
uniform float desgaste = 0.25;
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
""" + _FRAGMENT_COMUM + """
void fragment() {
	vec3 base = v_cor.rgb * cor_tinta.rgb;

	// Trama tecida: urdume x trama com passa-por-cima/por-baixo.
	vec2 uv_t = UV * escala_trama;
	float fade = clamp(1.0 - fwidth(uv_t.x) * 0.55, 0.0, 1.0)
		* clamp(1.0 - fwidth(uv_t.y) * 0.55, 0.0, 1.0);
	float sx = sin(uv_t.x * 6.28318);
	float sy = sin(uv_t.y * 6.28318);
	float tecido = sx * sy;
	float brilho_trama = 1.0 + tecido * 0.11 * fade;
	// Rib do fio dominante alternando por célula (xadrez do tecido).
	vec2 celula = floor(uv_t);
	float alterna = mod(celula.x + celula.y, 2.0);
	brilho_trama += (mix(sx, sy, alterna) * 0.05) * fade;
	base *= brilho_trama;

	if (nivel > 0) {
		// Relevo da trama via normal em espaço tangente.
		vec3 nmap = vec3(0.5 + cos(uv_t.x * 6.28318) * 0.22 * fade,
			0.5 + cos(uv_t.y * 6.28318) * 0.22 * fade, 1.0);
		NORMAL_MAP = normalize(nmap);
		NORMAL_MAP_DEPTH = 0.6;
	}

	// Costura: isolinha de peso perto da borda vira linha de pontos
	// seguindo a barra/manga (o peso cresce rumo à borda livre).
	if (nivel > 0) {
		float banda = smoothstep(0.60, 0.68, v_peso)
			* (1.0 - smoothstep(0.73, 0.81, v_peso));
		float ponto = step(0.55, fract(UV.x * 160.0 + v_zona * 7.0));
		float costura = banda * ponto * fade;
		base *= 1.0 - costura * 0.22;
		if (nivel > 1) {
			NORMAL_MAP_DEPTH += costura * 0.5;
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
	base = mix(base, vec3(0.32, 0.28, 0.23), clamp(sujeira_local, 0.0, 0.50));
	float gasto = desgaste * v_peso * v_peso * smoothstep(0.5, 0.9, n1);
	base = mix(base, base * 1.35 + vec3(0.05), clamp(gasto, 0.0, 0.5));

	ALBEDO = base;
	ROUGHNESS = clamp(rugosidade + tecido * 0.04 * fade
		+ sujeira_local * 0.15 - gasto * 0.1, 0.55, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.28;
}
"""

const _SHADER_CABELO: String = """
shader_type spatial;
render_mode cull_disabled;
""" + _VERTEX_COMUM + """
uniform float escala_fio = 260.0;
uniform float fio_no_u = 0.0;
uniform float brilho = 0.6;
""" + _FRAGMENT_COMUM + """
void fragment() {
	vec3 base = v_cor.rgb * cor_tinta.rgb;

	// Fios direcionais: listras ao longo do comprimento do fio
	// (padrão: comprimento no V, fios lado a lado no U), com leve
	// ondulação por ruído pra não virar régua.
	float ao_longo = mix(UV.y, UV.x, fio_no_u);
	float atraves = mix(UV.x, UV.y, fio_no_u);
	float onda = (ruido(vec2(ao_longo * 9.0, v_zona * 2.0)) - 0.5) * 0.012;
	vec2 uv_f = vec2((atraves + onda) * escala_fio, ao_longo * escala_fio);
	float fade = clamp(1.0 - fwidth(uv_f.x) * 0.5, 0.0, 1.0);
	float fio = sin(uv_f.x * 6.28318);
	float fio2 = sin(uv_f.x * 18.8495 + 1.7);
	float luz_fio = 1.0 + (fio * 0.10 + fio2 * 0.045) * fade;
	// Raiz mais escura, ponta levemente mais clara (peso alto = ponta).
	luz_fio *= 0.88 + 0.20 * v_peso;
	base *= luz_fio;

	if (nivel > 0) {
		vec3 nmap = vec3(0.5 + cos(uv_f.x * 6.28318) * 0.22 * fade,
			0.5, 1.0);
		NORMAL_MAP = normalize(nmap);
		NORMAL_MAP_DEPTH = 0.8;
	}

	// Sujeira/poeira sutil (cinzas de Aracaju) nas pontas.
	float n1 = ruido(UV * 8.0 + v_zona * 2.3);
	float poeira = sujeira * 0.5 * smoothstep(0.5, 0.9, n1)
		* (0.3 + 0.7 * v_peso);
	base = mix(base, vec3(0.42, 0.39, 0.35), clamp(poeira, 0.0, 0.45));

	ALBEDO = base;
	ROUGHNESS = clamp(rugosidade + fio * 0.08 * fade + poeira * 0.2,
		0.25, 0.9);
	METALLIC = 0.0;
	SPECULAR = 0.55;
	// Brilho anisotrópico aproximado e barato: sheen de fresnel na cor
	// do cabelo (o especular PBR faz o resto). Não é Kajiya-Kay: sem
	// light() próprio, pra não perder ambiente/fog/sombra do projeto.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = base * fresnel * brilho * 0.16;
}
"""

static var _shader_roupa: Shader = null
static var _shader_cabelo: Shader = null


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
	var conhecidos: Dictionary = {}
	for info: Dictionary in mat.shader.get_shader_uniform_list():
		conhecidos[String(info.get("name", ""))] = true
	for chave: Variant in opcoes.keys():
		var nome: String = String(chave)
		if nome == "vento_direcao":
			var dir: Vector3 = opcoes[chave] as Vector3
			if dir.length() > 0.001:
				mat.set_shader_parameter(nome, dir.normalized())
		elif nome == "fio_no_u":
			mat.set_shader_parameter(nome, 1.0 if bool(opcoes[chave]) else 0.0)
		elif nome in ["amplitude", "gap", "sujeira", "desgaste", "rugosidade", "brilho"]:
			# Opção fora da faixa é erro de quem chama; limitar aqui
			# evita tecido atravessando o corpo ou material quebrado.
			var limites: Dictionary = {"amplitude": [0.0, 0.08],
				"gap": [0.002, 0.04], "sujeira": [0.0, 1.0],
				"desgaste": [0.0, 1.0], "rugosidade": [0.05, 1.0],
				"brilho": [0.0, 1.0]}
			var faixa: Array = limites[nome]
			mat.set_shader_parameter(nome,
				clampf(float(opcoes[chave]), float(faixa[0]), float(faixa[1])))
		elif nome == "nivel":
			mat.set_shader_parameter(nome, clampi(int(opcoes[chave]), 0, 2))
		elif conhecidos.has(nome) and nome != "impulso":
			mat.set_shader_parameter(nome, opcoes[chave])
		# Chave desconhecida é ignorada de propósito: opção velha de uma
		# rodada anterior não pode quebrar o material.


## Material de roupa (camisa/calça/manga). Um por personagem/peça.
static func material_roupa(opcoes: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _obter_shader(false)
	_aplicar_opcoes(mat, opcoes)
	return mat


## Material de cabelo (camada sólida, pontas com peso alto no UV2).
static func material_cabelo(opcoes: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _obter_shader(true)
	if not opcoes.has("amplitude"):
		mat.set_shader_parameter("amplitude", 0.035)
	if not opcoes.has("gap"):
		mat.set_shader_parameter("gap", 0.006)
	if not opcoes.has("rugosidade"):
		mat.set_shader_parameter("rugosidade", 0.42)
	if not opcoes.has("sujeira"):
		mat.set_shader_parameter("sujeira", 0.25)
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
## satura no teto em vez de explodir. Custo medido no harness:
## poucos µs por material (meta + 4 uniforms + mola).
static func atualizar(material: ShaderMaterial, velocidade: Vector3, vento: float, delta: float) -> void:
	if material == null:
		return
	var dt: float = clampf(delta, 0.0, 0.05)
	if is_nan(dt):
		dt = 0.0
	var vel_alvo: Vector3 = _vetor_seguro(velocidade, 6.0)
	var vento_alvo: float = 0.0 if is_nan(vento) else clampf(vento, 0.0, 2.0)
	var tempo: float = float(material.get_meta("tecido_tempo", 0.0)) + dt
	material.set_meta("tecido_tempo", tempo)
	var vel_suave: Vector3 = material.get_meta("tecido_velocidade", vel_alvo) as Vector3
	var vel_anterior: Vector3 = vel_suave
	if dt > 0.0:
		vel_suave = vel_suave.lerp(vel_alvo, 1.0 - exp(-dt * 5.0))
	material.set_meta("tecido_velocidade", vel_suave)
	var vento_suave: float = float(material.get_meta("tecido_vento", vento_alvo))
	if dt > 0.0:
		vento_suave = lerpf(vento_suave, vento_alvo, 1.0 - exp(-dt * 2.5))
	material.set_meta("tecido_vento", vento_suave)

	# Mola do impulso (semi-implícita, subdividida em frame longo:
	# estável a 20fps sem oscilar pra sempre; zeta ~0,35 = balança
	# uma vez e assenta, como pano de verdade).
	var imp: Vector3 = material.get_meta("tecido_impulso", Vector3.ZERO) as Vector3
	var imp_vel: Vector3 = material.get_meta("tecido_impulso_vel", Vector3.ZERO) as Vector3
	if dt > 0.0001:
		var aceleracao: Vector3 = _vetor_seguro(
			(vel_suave - vel_anterior) / dt, 18.0)
		var alvo: Vector3 = (-aceleracao * 0.0016).limit_length(0.03)
		var passos: int = 2 if dt > 1.0 / 30.0 else 1
		var sub: float = dt / float(passos)
		for i: int in passos:
			var forca: Vector3 = (alvo - imp) * 90.0 - imp_vel * 6.6
			imp_vel = (imp_vel + forca * sub).limit_length(0.6)
			imp = (imp + imp_vel * sub).limit_length(0.04)
		if imp.length() < 0.00005 and imp_vel.length() < 0.0005:
			imp = Vector3.ZERO
			imp_vel = Vector3.ZERO
	material.set_meta("tecido_impulso", imp)
	material.set_meta("tecido_impulso_vel", imp_vel)
	material.set_shader_parameter("tempo", tempo)
	material.set_shader_parameter("velocidade", vel_suave)
	material.set_shader_parameter("vento", vento_suave)
	material.set_shader_parameter("impulso", imp)


## Empurrão direto na mola (ex.: pouso de escalada, esbarrão) pra quem
## quiser reforçar um evento específico. Vetor em espaço do mundo,
## metros/segundo de velocidade da borda; limitado por segurança.
## Opcional: atualizar() já reage à aceleração sozinho.
static func impulso(material: ShaderMaterial, empurrao_mundo: Vector3) -> void:
	if material == null:
		return
	var imp_vel: Vector3 = material.get_meta("tecido_impulso_vel", Vector3.ZERO) as Vector3
	imp_vel = (imp_vel + _vetor_seguro(empurrao_mundo, 0.6)).limit_length(0.6)
	material.set_meta("tecido_impulso_vel", imp_vel)


## Troca o nível de qualidade (0/1/2) sem recriar o material.
static func definir_nivel(material: ShaderMaterial, nivel: int) -> void:
	if material != null:
		material.set_shader_parameter("nivel", clampi(nivel, 0, 2))
