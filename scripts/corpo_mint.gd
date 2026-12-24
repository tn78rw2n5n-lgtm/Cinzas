extends RefCounted
## Corpo humano Mint (mint.gg) — biblioteca CC0 1.0 Universal.
## Modelos: "A-Pose Male Character" e "Realistic Female Character"
## (GLB estatico, sem rig, ~19,5 mil tris, texturas PBR embutidas).
## Rig de 35 ossos + pesos + zonas de cor + LOD longe gerados por
## docs/ferramentas/mint_converter.py e embutidos como texto em
## assets/corpo_mint_m.json / corpo_mint_f.json (snapshot do GitHub
## so aceita UTF-8; nenhum binario entra, o Xogot clona igual).
##
## API identica a do corpo anterior (personagem.gd nao muda):
##   montar(opcoes) -> {raiz, esqueleto, ossos, malhas, triangulos,
##     altura_real, boca, olhos, juntas, escala, lod,
##     triangulos_sombra, malhas_sombra}
## Ossos 0..34 com os mesmos nomes/convencoes de pose procedural:
## x negativo = membro p/ frente, joelho x positivo dobra p/ tras,
## z afasta do corpo (esquerdo -, direito +). Rest com Basis
## identidade; a A-pose do Mint foi "assada" p/ bracos ao lado do
## corpo no conversor, entao pose zero = idle natural.
##
## Identidade pelas referencias fotograficas do usuario entra como
## FORMA (morphs de rosto/porte) e COR (zonas pele/camisa/calca/
## cabelo/calcado no shader) — nunca foto como textura, sem bone,
## sem logo. Peca sobreposta (sobrancelha, cavanhaque/barba, cabelo
## longo/coque/cacheado, oculos) e camada presa ao osso da cabeca.

const CAMINHO_M := "res://assets/corpo_mint_m.json"
const CAMINHO_F := "res://assets/corpo_mint_f.json"
const NOMES_DEDOS: Array[String] = ["polegar", "indicador", "medio", "anelar", "mindinho"]
const NOMES_OSSO: Array[String] = [
	"bacia", "tronco", "cabeca",
	"ombro_e", "cotovelo_e", "pulso_e", "ombro_d", "cotovelo_d", "pulso_d",
	"quadril_e", "joelho_e", "tornozelo_e", "quadril_d", "joelho_d", "tornozelo_d",
]
const PAIS: Array[int] = [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
const ELENCO: Array[String] = ["marley", "amaric", "marquise", "josias", "kaick", "vizinha"]

static var _modelos: Dictionary = {}
static var _cache_malhas: Dictionary = {}
static var _cache_acertos: int = 0
static var _cache_falhas: int = 0

const _SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
uniform sampler2D textura_difusa : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D textura_orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 cor_pele : source_color = vec4(0.70, 0.54, 0.44, 1.0);
uniform vec4 cor_camisa : source_color = vec4(0.31, 0.36, 0.41, 1.0);
uniform vec4 cor_calca : source_color = vec4(0.24, 0.27, 0.36, 1.0);
uniform vec4 cor_cabelo : source_color = vec4(0.09, 0.06, 0.04, 1.0);
uniform vec4 cor_calcado : source_color = vec4(0.75, 0.73, 0.70, 1.0);
uniform vec4 cor_barba : source_color = vec4(0.08, 0.06, 0.05, 1.0);
uniform vec3 base0 = vec3(0.78, 0.59, 0.51);
uniform vec3 base1 = vec3(0.09, 0.09, 0.09);
uniform vec3 base2 = vec3(0.70, 0.71, 0.71);
uniform vec3 base3 = vec3(0.08, 0.08, 0.07);
uniform vec3 base4 = vec3(0.92, 0.93, 0.94);
uniform float sujeira = 0.05;
uniform vec4 cor_cabelo_claro : source_color = vec4(0.42, 0.30, 0.18, 1.0);
uniform float barba_forca = 0.75;
uniform int barba_tipo = 0;  // 0 nada 1 cheia 2 rala 3 faixa 4 fechado
uniform float rubor = 0.05;
uniform float idade_pele = 0.3;
uniform float escala_corpo = 1.0;
uniform int gola_tipo = 0;  // 346: 0 redonda 1 V 2 quadrada
// flat nos codigos (interpolar codigo passava pelas zonas do meio
// e desenhava costura branca/marrom); a MISTURA interpola: vertice
// de fronteira guarda zona2+mistura (conversor) e a fronteira
// pele/camisa/cabelo vira transicao de ~1 anel, sem dente de serra
// (nuca/ombro/cintura do print 23:45).
varying flat float zona;
varying flat float zona2;
varying float mistura;
varying vec3 pos_local;
void vertex() {
	zona = COLOR.r * 5.0;
	zona2 = COLOR.g * 5.0;
	mistura = COLOR.b;
	pos_local = VERTEX / max(escala_corpo, 0.001);
}
vec4 cor_da_zona(float z, vec3 tex) {
	vec3 alvo = cor_pele.rgb; vec3 base = base0; float rug = 0.62;
	if (z > 0.5 && z < 1.5) { alvo = cor_camisa.rgb; base = base1; rug = 0.92; }
	else if (z > 1.5 && z < 2.5) { alvo = cor_calca.rgb; base = base2; rug = 0.94; }
	else if (z > 2.5 && z < 3.5) { alvo = cor_cabelo.rgb; base = base3; rug = 0.74; }
	else if (z > 4.5) { alvo = cor_barba.rgb; base = base0; rug = 0.95; }
	else if (z > 3.5) { alvo = cor_calcado.rgb; base = base4; rug = 0.70; }
	bool pele_z = z < 0.5;
	float forca = pele_z ? 1.0 : 0.96;
	// Pele: variacao da textura apertada e dessaturada — a razao
	// colorida larga desenhava mancha marrom/verde no braco/rosto.
	vec3 lim_lo = pele_z ? vec3(0.992) : vec3(0.978);  // onda34 roupa34 (roupa33): contorno de textura sem rachadura
	vec3 lim_hi = pele_z ? vec3(1.012) : vec3(1.012);  // onda34 roupa34
	vec3 razao = clamp(tex / max(base, vec3(0.04)), lim_lo, lim_hi);
	if (pele_z) {
		float lum_r = dot(razao, vec3(0.299, 0.587, 0.114));
		razao = mix(vec3(lum_r), razao, 0.45);
	}
	vec3 cor = mix(tex, alvo * razao, forca);
	float lum_tex = dot(razao, vec3(0.299, 0.587, 0.114));
	if (z > 2.5 && z < 3.5) {
		// Mechas: fios claros onde a textura clareia (cabelo nao e
		// mais massa preta chapada no close).
		float fio = smoothstep(0.62, 1.30, lum_tex);
		cor = mix(cor, cor_cabelo_claro.rgb, fio * 0.08);  // onda24
	}
	if (z > 4.5) {
		// Barba/cavanhaque: cobertura por personagem + fios
		// grisalhos nos picos da textura (Amaric/Josias).
		float fio_b = smoothstep(1.03, 1.28, lum_tex);
		cor = mix(cor, vec3(0.68, 0.67, 0.65), fio_b * 0.50);
		cor = mix(cor, cor_pele.rgb, (1.0 - barba_forca) * 0.55);
	}
	return vec4(cor, rug);
}
void fragment() {
	vec3 tex = texture(textura_difusa, UV).rgb;
	vec4 c1 = cor_da_zona(zona, tex);
	vec4 c2 = cor_da_zona(zona2, tex);
	vec4 cz = mix(c1, c2, clamp(mistura * 2.4, 0.0, 0.50));  // 24h: transicao completa dentro do anel de fronteira
	vec3 cor = cz.rgb;
	// Onda 25 (testa25): triangulos de zona cabelo vazavam
	// abaixo da calota na testa frontal em zigzag marrom/
	// preto (rosto_* onda 24). Na testa central quem manda
	// e a calota; a zona da malha vira pele. Laterais
	// (|x| grande) e nuca intactas.
	float cabelo_z25 = ((zona > 2.5 && zona < 3.5) || zona > 4.5) ? 1.0
		: (((zona2 > 2.5 && zona2 < 3.5) || zona2 > 4.5)
			? clamp(mistura * 4.0, 0.0, 1.0) : 0.0);  // onda26 testa26
	// Onda 26 (testa26): o gate da 25 parava em y 1,82/|x|
	// 0,075 e sobrava o ponto preto na linha do cabelo do
	// Amaric e o zigzag nas temporas (rosto_* onda 25).
	// A borda frontal da calota mora em y~1,82 no centro;
	// zona cabelo abaixo dela e pele, ate a tempora.
	if (cabelo_z25 > 0.01 && pos_local.y > 1.70
			&& pos_local.y < 1.86 && pos_local.z > 0.004
			&& abs(pos_local.x) < 0.112) {  // onda34 testa34 (testa33): tempora sem triangulo palido
		// Onda 29 (testa29): o gate parava em y 1,842/|x|
		// 0,088 e a zona cabelo da malha lia banda preta
		// (Amaric/Marley) ou faixa clara ondulada (Josias)
		// entre a borda da calota e a testa (perfil_* 28).
		// Quem desenha cabelo frontal e a calota; a malha
		// embaixo dela e pele, ate a tempora.
		// Onda 30 (testa30/cabelo30): o topo da malha e
		// 1,903 e o da calota era 1,871: a testa atravessava
		// a calota e lia ilha de pele + faixa-tiara preta
		// (rosto_marley/kaick onda 29). Acima da linha do
		// cabelo quem aparece e a zona cabelo da malha
		// (cabelo de verdade), abaixo vira pele; a linha
		// curva sobe nas temporas e quebra com fio.
		float linha30 = 1.772 + 1.05 * pos_local.x * pos_local.x  // onda35 testa35/cabelo35 (testa33/cabelo33): testa menos alta
			+ 0.0045 * sin(pos_local.x * 115.0 + 1.7)  // onda35 testa35: linha irregular
			+ 0.0022 * sin(pos_local.x * 263.0 + 0.4);  // onda35 testa35
		float testa25 = smoothstep(0.012, 0.042, pos_local.z)
			* (1.0 - smoothstep(0.096, 0.114, abs(pos_local.x)))  // onda34 testa34
			* smoothstep(1.70, 1.745, pos_local.y)
			* (1.0 - smoothstep(linha30, linha30 + 0.022,  // onda31 testa31: transicao difusa
				pos_local.y));  // onda30 testa30
		float razao_pele25 = clamp(dot(tex / max(base0, vec3(0.04)),
			vec3(0.333)), 0.92, 1.05);
		cor = mix(cor, cor_pele.rgb * razao_pele25,
			testa25 * cabelo_z25 * 0.97);  // onda25c
	}
	vec3 orm = texture(textura_orm, UV).rgb;
	float pele_f = zona < 0.5 ? 1.0 : 0.0;
	// Forma da barba/cavanhaque por pixel (pos_local): pintar zona
	// por vertice fragmentava em manchas (malha esparsa no queixo).
	// A zona pintada continua como base; a mascara desenha a forma.
	if (barba_tipo > 0 && pele_f > 0.5 && pos_local.y > 1.565 && pos_local.y < 1.74) {
		float axb = abs(pos_local.x);
		float yb = pos_local.y;
		float frente_b = smoothstep(0.005, 0.045, pos_local.z);
		// Onda 19: elipse apertada nos labios (boca 1.645,
		// queixo 1.585 nos landmarks). A antiga (raio y
		// 0.021) apagava o queixo inteiro e a barba do
		// Amaric lia 3 ilhas: bochechas + faixa no pescoco
		// com o queixo pelado no meio (captura onda 18/19).
		float boca_fora = smoothstep(0.70, 1.15,  // onda33 boca33: barba fora da boca
			pow(pos_local.x / 0.026, 2.0) + pow((yb - 1.655) / 0.011, 2.0));  // onda24
		float m = 0.0;
		if (barba_tipo == 1) {
			// Amaric cheia: mandibula + costeleta + bigode fechado.
			// Onda 17: borda superior segue a mandibula
			// (alta na costeleta, baixa no queixo) com
			// irregularidade de fio — a reta horizontal
			// lia retangulo colado na bochecha no perfil.
			// Onda 18: a captura de perfil mostrou a faixa
			// ainda flutuando — fundo alto demais cortava a
			// barba antes da linha da mandibula (queixo e
			// pescoco pelados embaixo do retangulo) e a
			// bochecha frontal ficava pelada (lim baixo no
			// z alto). Agora a linha da bochecha sobe na
			// frente, o fundo desce ate embaixo da
			// mandibula e a lateral cobre ate a orelha,
			// sumindo so atras dela (z negativo).
			float lim_mand = min(1.656 + 0.22 * axb + 0.007  // onda23: bochecha nao fica pelada
				- 0.22 * max(pos_local.z - 0.03, 0.0), 1.680)
				+ 0.003 * sin(axb * 380.0 + yb * 130.0)
				+ 0.002 * sin(pos_local.z * 460.0 - yb * 90.0);
			// Fundo sobe na frente do pescoco (barba nao
			// desce pela garganta) e atras da mandibula.
			// Onda 19: fundo abaixo da ponta do queixo
			// (1.585, z 0.085) e subindo atras da mandibula
			// p/ nao descer pelo pescoco.
			// Onda 20: garganta20 — no centro do pescoco
			// (z ~0,04, atras do queixo) o fundo ficava em
			// 1,578 e a mascara pintava a garganta com
			// listras (rosto_amaric onda 19). Sobe so no
			// centro e atras do queixo; ponta do queixo
			// (z 0,085) e angulo da mandibula nao mudam.
			float garganta20 = 0.045
				* (1.0 - smoothstep(0.020, 0.050, axb))
				* (1.0 - smoothstep(0.050, 0.075, pos_local.z));
			float fundo_mand = 1.578 + garganta20
				+ 0.55 * max(0.045 - pos_local.z, 0.0)
				+ 0.16 * max(pos_local.z - 0.055, 0.0);
			float mand = smoothstep(fundo_mand, fundo_mand + 0.022, yb)
				* (1.0 - smoothstep(lim_mand - 0.070, lim_mand + 0.014, yb))  // onda30 barba30: topo difuso
				* (1.0 - smoothstep(0.050, 0.115, axb))  // onda33 barba33 (barba31): lateral difusa
				* smoothstep(-0.018, 0.022, pos_local.z);
			// Costeleta desce e FUNDE na mandibula (antes
			// era um segundo retangulo separado por um vao
			// de pele no perfil).
			float cost = smoothstep(0.056, 0.068, axb)  // onda27 barba27
				* (1.0 - smoothstep(0.080, 0.090, axb))
				* smoothstep(1.640, 1.668, yb)
				* (1.0 - smoothstep(1.684, 1.700, yb))
				* smoothstep(-0.010, 0.030, pos_local.z);
			float big = (1.0 - smoothstep(0.026, 0.038, axb))
				* smoothstep(1.657, 1.663, yb)
				* (1.0 - smoothstep(1.671 - 0.30 * axb,
					1.678 - 0.30 * axb, yb)) * frente_b;
			// Onda 24 (barba24): bochecha frontal cheia — a
			// mascara so pegava as laterais e o centro lia
			// focinho pelado com contorno (rosto_amaric 23).
			float bochecha24 = smoothstep(0.010, 0.058, axb)
				* (1.0 - smoothstep(0.060, 0.098, axb))
				* smoothstep(1.584, 1.640, yb)
				* (1.0 - smoothstep(1.652, 1.700, yb))  // onda26 barba26: sem quadrado
				* smoothstep(0.0, 0.040, pos_local.z);
			// Onda 28 (barba28): queixo/bigode frontais pelados e
			// so manchas laterais (rosto_amaric onda 27). O centro
			// frontal ganha cobertura propria; a bochecha recua.
			float queixo28 = (1.0 - smoothstep(0.042, 0.070, axb))
				* smoothstep(1.582, 1.604, yb)
				* (1.0 - smoothstep(1.640, 1.662, yb))
				* smoothstep(0.028, 0.060, pos_local.z);  // onda29 barba29
			m = max(max(max(mand * 0.80, cost * 0.62), big * 1.15),  // onda34 barba34: mandibula difusa
				max(bochecha24 * 0.68, queixo28 * 0.92));  // onda34 barba34 (barba33): bochecha sem mancha no angulo
		} else if (barba_tipo == 2) {
			// Josias rala: faixa estreita queixo/mandibula.
			// Onda 21: garganta21 — o fundo fixo pintava a
			// frente do pescoco (z 0,04-0,06) como faixa;
			// sobe atras do queixo, como no tipo 1 (onda 20).
			float garganta21 = 0.040
				* (1.0 - smoothstep(0.045, 0.070, pos_local.z));
			// Onda 22 (barba22): largura afunila no topo e no
			// fundo (retangulo lia faixa colada na mandibula).
			float larg22 = 0.064 + 0.020  // onda34 barba34 (barba33): rala larga e difusa
				* exp(-pow((yb - 1.618) / 0.030, 2.0));
			m = smoothstep(1.580 + garganta21,
					1.596 + garganta21, yb)
				* (1.0 - smoothstep(1.624, 1.652, yb))  // onda34 barba34: topo baixo, sem faixa
				* (1.0 - smoothstep(larg22 - 0.012, larg22, axb))
				* smoothstep(-0.02, 0.02, pos_local.z);
		} else if (barba_tipo == 3) {
			// Marley 24h: SO o queixo (print: faixa+bigode viravam
			// mancha). Patch pequeno, borda larga e suave.
			float garganta21 = 0.038
				* (1.0 - smoothstep(0.050, 0.072, pos_local.z));
			// Onda 22 (barba22): patch em elipse (canto do
			// retangulo lia mancha quadrada no queixo).
			// Onda 23 (queixo23): frente_b (z>0,045) deixava
			// a elipse pintar a frente do PESCOCO abaixo do
			// queixo — moeda escura solta na garganta
			// (rosto_marley/aceno onda 22). Gate no z do
			// queixo (0,085): so a ponta do queixo pinta.
			float queixo23 = smoothstep(0.060, 0.080, pos_local.z);
			// Onda 24 (barba24): patch menor e mais alto,
			// borda quebrada por fio e ligacao estreita sob
			// o labio — a elipse lisa lia moeda oval solta
			// separada da boca (rosto_marley onda 23).
			float fio24 = 0.34 * sin(axb * 430.0 + yb * 310.0)  // onda35 barba35 (barba34): borda quebrada
					+ 0.10 * sin(pos_local.z * 520.0 - yb * 180.0);
			// Onda 25 (barba25): elipse menor e borda larga/
			// quebrada — a lisa lia carimbo retangular.
			float elipse22 = pow(axb / 0.024, 2.0)  // onda35 barba35 (barba34): patch largo/redondo
					+ pow((yb - 1.638) / 0.0125, 2.0) + fio24;
			float patch23 = (1.0 - smoothstep(0.30, 1.15, elipse22))  // onda28 barba28
					* smoothstep(1.586 + garganta21,
						1.602 + garganta21, yb) * queixo23 * 0.43;  // onda35 barba35 (barba34): sem carimbo
			float liga24 = (1.0 - smoothstep(0.014, 0.021, axb))  // onda30 barba30: ligacao larga
					* smoothstep(1.630, 1.642, yb)
					* (1.0 - smoothstep(1.650, 1.658, yb)) * queixo23;  // onda24c
			// Onda 23 (bigode23): bigode fino da referencia
			// (so o patch lia queixo pintado, sem bigode).
			float bigode23 = (1.0 - smoothstep(0.021, 0.030, axb))  // onda25: fino
				* smoothstep(1.658, 1.664, yb)
				* (1.0 - smoothstep(1.672 - 0.30 * axb,
					1.679 - 0.30 * axb, yb)) * frente_b;
			m = max(max(patch23, liga24 * 0.58), bigode23 * 0.58);  // onda30 barba30: sem bloco sob a boca
		} else {
			// Kaick fechado: cavanhaque largo ligando no bigode.
			// Onda 21: garganta21 — o cavanhaque descia
			// pela garganta como retangulo preto abaixo
			// do queixo (rosto_kaick onda 20).
			float garganta21 = 0.042
				* (1.0 - smoothstep(0.048, 0.072, pos_local.z));
			// Onda 22 (barba22): cavanhaque em elipse ligando
			// nas laterais da boca e bigode com taper (topo
			// cai nas pontas, sulco no centro). Antes: barra
			// retangular sobre a boca + dois blocos soltos
			// nas laterais, desconectados do queixo
			// (rosto_kaick onda 21).
			// Onda 23 (queixo23): mesmo gate do tipo 3 e
			// ligacao estreita — a larga lia ferradura/
			// boca de palhaco ao redor da boca (onda 22).
			float queixo23 = smoothstep(0.052, 0.072, pos_local.z);
			float elipse22 = pow(axb / 0.030, 2.0)  // onda30 barba30
				+ pow((yb - 1.620) / 0.028, 2.0);
			float cav = (1.0 - smoothstep(0.66, 1.06, elipse22))
				* smoothstep(1.584 + garganta21,
					1.598 + garganta21, yb) * queixo23;
			float liga = smoothstep(0.024, 0.031, axb)
				* (1.0 - smoothstep(0.034, 0.041, axb))
				* smoothstep(1.632, 1.644, yb)
				* (1.0 - smoothstep(1.662, 1.674, yb)) * frente_b;
			float topo_big22 = 1.674 - 0.38 * axb;  // onda23
			float big4 = (1.0 - smoothstep(0.025, 0.035, axb))
				* smoothstep(1.659, 1.665, yb)
				* (1.0 - smoothstep(topo_big22 - 0.007,
					topo_big22, yb))
				* (0.80 + 0.20 * smoothstep(0.0, 0.009, axb))
				* frente_b;
			m = max(max(cav * 0.78, liga * 0.36), big4 * 0.80);  // onda33 barba33: sem pontinhos laterais
		}
		m *= boca_fora;
		// Fio: quebra a borda com a variacao da textura.
		float fio_m = 0.96 + 0.08 * clamp(
			dot(tex / max(base0, vec3(0.04)), vec3(0.333)), 0.0, 1.2);
		// Frente 200: fio da barba desce (listras verticais finas)
		// e o grisalho concentra no queixo (Amaric/Josias).
		// Onda 17: listra fina demais lia codigo de barras
		// no perfil; fio diagonal suave.
		float fio_dir = 0.982 + 0.018 * sin(pos_local.x * 520.0
			+ pos_local.y * 260.0);
		float gris_queixo = (1.0 - smoothstep(1.618, 1.652, yb))
			* (1.0 - smoothstep(0.020, 0.045, axb));
		vec3 cor_b = mix(cor_barba.rgb, vec3(0.68, 0.67, 0.65),
			clamp(smoothstep(1.03, 1.28,
					dot(tex / max(base0, vec3(0.04)), vec3(0.333))) * 0.26
					+ gris_queixo * (0.04 + 0.08 * idade_pele), 0.0, 0.42))  // onda29 barba29: centro nao apaga
			* fio_dir;
		cor = mix(cor, cor_b, clamp(m * barba_forca * fio_m, 0.0, 0.72));  // onda33 barba33 (barba31): teto uniforme
	}
	// Fill de rosto: print no celular lia rosto escuro/sem leitura
	// em luz de casa. Levanta so a faixa do rosto (pele), sem
	// clarear roupa nem lavar o tom; sujeira quase some no rosto.
	// Fecha o V de pele entre gola e camisa (fronteira de zona
	// serrilhada no peito/nuca) pintando a faixa da gola de camisa.
	if (zona < 1.5 && pos_local.y > 1.38 && pos_local.y < 1.66) {
		// Onda 21: gola21 — a faixa parcial anterior deixava a
		// estrela de pele no peito/ombro (captura da retomada:
		// mistura 0,5 nao fecha triangulo claro). Agora a
		// abertura do pescoco e uma elipse e tudo fora dela,
		// abaixo da linha do ombro, e camisa: peito, clavicula
		// e ombro fecham; pescoco (centro da elipse) fica pele.
		float abertura21 = pow(pos_local.x / 0.037, 2.0)  // onda26 gola26: abertura justa
			+ pow((pos_local.y - 1.572) / 0.023, 2.0);
		// Onda 28 (gola28): a faixa descia ate y 1,38 pintando
		// o peito inteiro (diamante escuro sob a gola, rosto_*
		// onda 27). So a faixa junto a abertura fecha.
		float gola21 = smoothstep(0.68, 1.50, abertura21)  // onda24: borda suave
			* smoothstep(1.492, 1.522, pos_local.y)  // onda28 gola28: so a faixa da abertura
			* (1.0 - smoothstep(1.56, 1.585, pos_local.y))
			* (1.0 - smoothstep(0.20, 0.26, abs(pos_local.x)));
		gola21 = max(gola21, smoothstep(0.055, 0.075, abs(pos_local.x))
			* smoothstep(1.40, 1.44, pos_local.y)
			* (1.0 - smoothstep(1.53, 1.565, pos_local.y))
			* (1.0 - smoothstep(0.20, 0.26, abs(pos_local.x))));
		// Topo do trapezio/ombro (x longe do pescoco): camisa
		// ate y 1,58 sem pintar a mandibula (x pequeno).
		gola21 = max(gola21, smoothstep(0.08, 0.11, abs(pos_local.x))
			* smoothstep(1.48, 1.52, pos_local.y)
			* (1.0 - smoothstep(1.58, 1.605, pos_local.y))
			* (1.0 - smoothstep(0.20, 0.26, abs(pos_local.x))));
		// Onda 22 (gola22): topo do ombro ate y 1,63 longe
		// do pescoco (sobrava triangulo claro no ombro no
		// close da onda 21; mandibula em |x| pequeno fica).
		gola21 = max(gola21, smoothstep(0.10, 0.14, abs(pos_local.x))
			* smoothstep(1.50, 1.54, pos_local.y)
			* (1.0 - smoothstep(1.60, 1.635, pos_local.y))
			* (1.0 - smoothstep(0.20, 0.26, abs(pos_local.x))));
		// Onda 29 (gola29): triangulos de pele sobravam no
		// topo do ombro/costas (perfil_josias/marley 28).
		gola21 = max(gola21, smoothstep(0.07, 0.11, abs(pos_local.x))
			* smoothstep(1.44, 1.49, pos_local.y)
			* (1.0 - smoothstep(1.585, 1.62, pos_local.y))
			* (1.0 - smoothstep(0.22, 0.28, abs(pos_local.x)))
			* (1.0 - smoothstep(0.02, 0.06, pos_local.z)));
		// Onda 25 (gola25): pintar a elipse tambem sobre a
		// zona camisa desenhava segunda gola fantasma no
		// peito. Fecha so a pele; na camisa quase nada.
		// Onda 26 (gola26): pintar a zona camisa com razao
		// clampada desenhava o halo claro em volta do
		// pescoco (rosto_* onda 25). So pele e a fronteira
		// de mistura fecham; camisa pronta nao se repinta.
		float gola25 = gola21 * (zona < 0.5 ? 0.97
			: clamp(mistura * 6.0, 0.0, 0.97));  // onda26b gola26
		// Onda 27 (gola27): triangulo de zona camisa com
		// mistura dentro da abertura ficava meio pele
		// (crescente azul-claro sob o queixo, rosto_* 26).
		// A fronteira fecha p/ camisa mesmo dentro da
		// elipse; pescoco de zona pele nao e tocado.
		if (zona > 0.5 && zona < 1.5 && mistura > 0.02) {
			gola25 = max(gola25, clamp(mistura * 4.0, 0.0, 0.92)  // onda34 gola34: fronteira fecha inteira
				* smoothstep(1.42, 1.47, pos_local.y)  // onda29 gola29
				* (1.0 - smoothstep(1.56, 1.60, pos_local.y)));
		}
		// Onda 29 (gola29): losango claro no centro do peito
		// (triangulos de mistura pele/camisa abaixo da gola).
		// Abaixo da abertura quem manda e a camisa.
		if (pos_local.z > 0.04 && abs(pos_local.x) < 0.10) {
			// Onda 30 (gola30): a fronteira dura da pintura
			// desenhava o losango claro no peito (rosto_* 29);
			// feather largo em x/y dissolve a fronteira.
			gola25 = max(gola25, smoothstep(1.220, 1.450, pos_local.y)  // onda33 gola33 (gola31): feather largo
				* (1.0 - smoothstep(1.500, 1.558, pos_local.y))
				* (1.0 - smoothstep(0.030, 0.160, abs(pos_local.x))) * 0.97
				* (zona < 0.5 ? 1.0 : clamp(mistura * 9.0, 0.0, 1.0)));  // onda34 gola34 (gola33): mistura fecha, sem losango claro
		}
		// Onda 29 (gola29): a razao vinha da textura da
		// PELE sob a pintura (clara) e desenhava o losango
		// claro facetado no peito (rosto_* onda 28). A
		// pintura usa o tom da camisa, sem razao.
		vec3 razao_cam25 = vec3(0.965);  // onda35 gola35 (gola34): tom da camisa, sem losango escuro
		// Onda 28 (gola28): compensar so a face virada p/ cima
		// (crescente claro da clavicula); a face frontal fica no
		// tom da camisa, sem diamante escuro no peito.
		float cima28 = clamp((INV_VIEW_MATRIX
			* vec4(NORMAL, 0.0)).y, 0.0, 1.0);
		// Onda 29 (gola29): face frontal virada p/ cima
		// (clavicula) compensa forte; costas/ombro nao
		// viram mancha preta.
		float frente29 = smoothstep(-0.02, 0.05, pos_local.z);
		cor = mix(cor, cor_camisa.rgb * razao_cam25
			* mix(1.0, 0.78, pow(cima28, 1.5)  // onda35 gola35 (gola34): clavicula sem losango
				* mix(0.22, 1.0, frente29)), gola25);  // onda31 gola31: clavicula nao clareia
	}
	// Onda 34 (ombro34): triangulos pretos/claros no topo do
	// ombro junto ao pescoco (rosto_* onda 33) — zona cabelo/
	// pele/mistura fora da cabeca (|x| > 0,115) e camisa.
	// Costas (z < -0,02) fora: cabelo comprido nao vira blusa.
	// Onda 35 (ombro35): triangulos pequenos restavam junto
	// ao pescoco (|x| 0,078-0,098) e acima de y 1,605.
	if (pos_local.y > 1.40 && pos_local.y < 1.64
			&& abs(pos_local.x) > 0.078 && pos_local.z > -0.05) {
		float ombro34 = smoothstep(0.084, 0.118, abs(pos_local.x))
			* smoothstep(1.42, 1.47, pos_local.y)
			* (1.0 - smoothstep(1.59, 1.62, pos_local.y))
			* (1.0 - smoothstep(0.23, 0.27, abs(pos_local.x)));
		float fecha34 = zona < 0.5 ? 0.97
			: (zona > 0.5 && zona < 1.5
				? clamp(mistura * 9.0, 0.0, 0.97)
				: (zona > 2.5 && zona < 3.5
					&& (gola_tipo != 2 || abs(pos_local.x) > 0.11)
					? 0.97 : 0.0));
		cor = mix(cor, cor_camisa.rgb * 0.965, ombro34 * fecha34);
	}
	// Onda 21: bainha21 — a fronteira camisa/calca desenhava
	// dente de serra escuro na barra (maos_idle onda 20).
	// Faixa de bainha uniforme por cima da mistura de zona.
	if (zona < 2.5 && pos_local.y > 0.955 && pos_local.y < 1.07) {
		// Retomada: a bainha so na zona camisa nao cobria os
		// triangulos de calca que sobem na fronteira (dente
		// escuro continuava no elenco). Faixa sobre a fronteira
		// inteira, borda inferior reta em y~0,98.
		// |x| contido: sem isso a faixa pintava o pulso dos
		// bracos ao lado do corpo como pulseira (elenco21).
		// Onda 22 (bainha22): faixa mais estreita e clara
		// (a de 0,82 com 95mm lia cinto no elenco 21).
		// Onda 29 (bainha29): a faixa parava em y 0,975 e
		// o dente escuro da calca subia em zigzag na barra
		// (maos_* onda 28). Desce e fecha no tom da camisa.
		float bainha21 = smoothstep(1.045, 1.010, pos_local.y)
			* smoothstep(0.925, 0.960, pos_local.y)  // onda34 bainha34 (bainha33): feather largo
			* (1.0 - smoothstep(0.17, 0.20, abs(pos_local.x)));
		cor = mix(cor, cor_camisa.rgb * 1.0, bainha21 * 0.44);  // onda34 bainha34 (bainha33): sem faixa/zigzag
	}
	// Onda 29 (manga29): triangulo laranja de pele na axila/
	// borda da manga (maos_idle/aceno onda 28). Pele do braco
	// alto e longe do tronco e manga; antebraco nao muda.
	if (zona < 1.5 && pos_local.y > 1.22 && pos_local.y < 1.56
			&& abs(pos_local.x) > 0.138) {  // onda34 manga34 (manga33): axila fecha mais baixo
		float manga29 = smoothstep(0.138, 0.180, abs(pos_local.x))
			* smoothstep(1.22, 1.30, pos_local.y)  // onda34 manga34
			* (1.0 - smoothstep(1.50, 1.56, pos_local.y))
			* (zona < 0.5 ? 0.92 : clamp(mistura * 3.0, 0.0, 0.92));
		cor = mix(cor, cor_camisa.rgb * 0.99, manga29);  // onda34 manga34 (manga33): sem triangulo laranja
	}
	float rosto = smoothstep(1.50, 1.60, pos_local.y)
		* smoothstep(-0.03, 0.04, pos_local.z);
	cor = mix(cor, vec3(0.42, 0.40, 0.37),
		sujeira * (1.0 - rosto * 0.75) * (0.25 + 0.3 * (1.0 - orm.r)) * 0.45);  // onda34 roupa34: sem mancha na barra
	cor *= 1.0 + rosto * pele_f * 0.03;  // onda24
	// Rubor de bochecha por personagem (Marquise mais, Josias quase nada).
	float bx = exp(-pow((abs(pos_local.x) - 0.052) / 0.030, 2.0))
		* exp(-pow((pos_local.y - 1.672) / 0.036, 2.0))
		* smoothstep(0.03, 0.08, pos_local.z);
	cor = mix(cor, cor * vec3(1.12, 0.90, 0.88) + vec3(0.018, 0.0, 0.0),
		bx * rubor * pele_f);
	// 50B nariz: narinas escuras, sulco alar e sombra sob a ponta
	// (o morph da forma; isto e a leitura de luz no close).
	if (pele_f > 0.5 && pos_local.y > 1.63 && pos_local.y < 1.74
			&& pos_local.z > 0.05) {
		float narina = exp(-pow((abs(pos_local.x) - 0.0105) / 0.0045, 2.0))
			* exp(-pow((pos_local.y - 1.680) / 0.005, 2.0))
			* smoothstep(0.055, 0.085, pos_local.z);
		cor = mix(cor, cor * 0.52, clamp(narina, 0.0, 1.0) * 0.40);  // onda27
		float sulco_alar = exp(-pow((abs(pos_local.x) - 0.024) / 0.006, 2.0))
			* exp(-pow((pos_local.y - 1.686) / 0.017, 2.0))
			* smoothstep(0.05, 0.08, pos_local.z);
		cor *= 1.0 - sulco_alar * 0.11;  // onda27
		float sombra_ponta = exp(-pow(pos_local.x / 0.020, 2.0))
			* exp(-pow((pos_local.y - 1.671) / 0.007, 2.0))
			* smoothstep(0.06, 0.09, pos_local.z);
		cor *= 1.0 - sombra_ponta * 0.13;
		// Sulco nasolabial: nasce na asa do nariz e desce p/ o canto
		// da boca; aprofunda com a idade (sorriso/expressao mora aqui).
		float x_naso = 0.029 + (1.685 - pos_local.y) * 0.30;
		float sulco_naso = exp(-pow((abs(pos_local.x) - x_naso) / 0.0045, 2.0))
			* smoothstep(1.632, 1.652, pos_local.y)
			* (1.0 - smoothstep(1.672, 1.690, pos_local.y))
			* smoothstep(0.045, 0.075, pos_local.z);
		cor *= 1.0 - sulco_naso * (0.035 + 0.10 * idade_pele);  // onda27
		// Linhas da testa por idade (surpresa/raiva leem nelas).
		float linha_testa = pow(0.5 + 0.5 * sin(pos_local.y * 820.0), 8.0)
			* smoothstep(1.772, 1.786, pos_local.y)
			* (1.0 - smoothstep(1.798, 1.812, pos_local.y))
			* (1.0 - smoothstep(0.030, 0.052, abs(pos_local.x)))
			* smoothstep(0.05, 0.08, pos_local.z);
		cor *= 1.0 - linha_testa * idade_pele * 0.10;
	}
	// 50B queixo/mandibula: sulco labiomental + sombra sob a linha
	// da mandibula (separa queixo do pescoco sem barba).
	if (pele_f > 0.5 && pos_local.y > 1.55 && pos_local.y < 1.67
			&& pos_local.z > 0.02) {
		float sulco_labio_mental = exp(-pow(pos_local.x / 0.026, 2.0))
			* exp(-pow((pos_local.y - 1.626) / 0.006, 2.0))
			* smoothstep(0.04, 0.07, pos_local.z);
		cor *= 1.0 - sulco_labio_mental * (0.10 + 0.09 * idade_pele);
		float sombra_mandibula = exp(-pow((pos_local.y - 1.596) / 0.015, 2.0))
			* smoothstep(0.018, 0.045, abs(pos_local.x))
			* (1.0 - smoothstep(0.072, 0.094, abs(pos_local.x)))
			* smoothstep(-0.01, 0.03, pos_local.z);
		cor *= 1.0 - sombra_mandibula * 0.11;  // onda27
	}
	// 50B maos: veias do dorso, manchas por idade e sombra nos nos
	// dos dedos (mao lisa de boneco no close do sofa).
	if (pele_f > 0.5 && pos_local.y > 0.74 && pos_local.y < 0.98
			&& abs(pos_local.x) > 0.25) {
		float mao = smoothstep(0.25, 0.30, abs(pos_local.x))
			* smoothstep(0.76, 0.81, pos_local.y)
			* (1.0 - smoothstep(0.92, 0.97, pos_local.y));
		float veia_mao = pow(0.5 + 0.5 * sin(pos_local.y * 210.0
				+ sin(abs(pos_local.x) * 160.0) * 2.4), 6.0)
			* pow(0.5 + 0.5 * sin(abs(pos_local.x) * 190.0
				+ pos_local.y * 60.0), 4.0);
		cor = mix(cor, cor * vec3(0.80, 0.87, 1.06), veia_mao * mao * 0.14);  // onda28 pele28
		float mancha_mao = pow(0.5 + 0.5 * sin(pos_local.y * 95.0
			+ abs(pos_local.x) * 140.0), 8.0);
		cor = mix(cor, cor * vec3(1.06, 0.92, 0.81),
			mancha_mao * mao * (0.03 + 0.17 * idade_pele));
		float no_dedo = exp(-pow((abs(pos_local.x) - 0.375) / 0.013, 2.0))
			+ 0.7 * exp(-pow((abs(pos_local.x) - 0.315) / 0.012, 2.0));
		cor *= 1.0 - clamp(no_dedo, 0.0, 1.0) * mao * 0.10;
	}
	// Frente 200 pele viva: poros finos, sardas discretas no
	// nariz/bochecha e olheira que aprofunda com a idade.
	if (pele_f > 0.5 && pos_local.y > 1.52) {
		float poro = pow(0.5 + 0.5 * sin(pos_local.x * 1400.0
			+ sin(pos_local.y * 1200.0) * 3.0), 6.0)
			* pow(0.5 + 0.5 * sin(pos_local.y * 1500.0
			+ pos_local.z * 900.0), 6.0);
		cor *= 1.0 - poro * 0.045;
		float sarda_zona = exp(-pow((abs(pos_local.x) - 0.038) / 0.030, 2.0))
			* exp(-pow((pos_local.y - 1.695) / 0.028, 2.0))
			* smoothstep(0.04, 0.075, pos_local.z);
		float sarda = pow(0.5 + 0.5 * sin(pos_local.x * 620.0
			+ sin(pos_local.y * 540.0) * 4.0), 14.0)
			* pow(0.5 + 0.5 * cos(pos_local.y * 680.0
			- pos_local.x * 300.0), 14.0);
		cor = mix(cor, cor * vec3(0.82, 0.70, 0.62),
			sarda * sarda_zona * (0.10 + 0.35 * rubor));
		float olheira = exp(-pow((abs(pos_local.x) - 0.033) / 0.020, 2.0))
			* exp(-pow((pos_local.y - 1.716) / 0.011, 2.0))
			* smoothstep(0.045, 0.080, pos_local.z);
		cor = mix(cor, cor * vec3(0.86, 0.84, 0.94),
			olheira * (0.05 + 0.20 * idade_pele));
	}
	// Frente 200 roupa: rib da gola/bainha da manga e costura do
	// ombro desenhados na zona da camisa; sola escura do calcado.
	if (zona > 0.5 && zona < 1.5) {
		// Onda 20: faixa mais alta/estreita e amplitude
		// contida — a antiga descia pelo peito em listras
		// verticais (codigo de barras no close da onda 19).
		float rib_gola = smoothstep(1.512, 1.528, pos_local.y)
			* (1.0 - smoothstep(1.540, 1.552, pos_local.y))
			* (1.0 - smoothstep(0.045, 0.065, abs(pos_local.x)));
		float rib = 0.990 + 0.010 * sin(pos_local.x * 700.0);
		cor *= mix(1.0, rib, rib_gola);
		float bainha_manga = exp(-pow((abs(pos_local.x) - 0.265) / 0.016, 2.0))
			* smoothstep(1.24, 1.30, pos_local.y)
			* (1.0 - smoothstep(1.40, 1.46, pos_local.y));
		cor *= 1.0 - bainha_manga * 0.03;  // onda31 roupa31
		float costura_ombro = exp(-pow((abs(pos_local.x) - 0.185) / 0.007, 2.0))
			* smoothstep(1.40, 1.46, pos_local.y)
			* (1.0 - smoothstep(1.50, 1.55, pos_local.y));
		cor *= 1.0 - costura_ombro * 0.025;  // onda31 roupa31
	}
	if (zona > 3.5 && zona < 4.5) {
		float sola = 1.0 - smoothstep(0.018, 0.038, pos_local.y);
		cor = mix(cor, vec3(0.16, 0.15, 0.14), sola * 0.85);
		float biqueira = smoothstep(0.10, 0.16, pos_local.z)
			* (1.0 - smoothstep(0.05, 0.09, pos_local.y));
		cor *= 1.0 - biqueira * 0.10;
	}
	// Onda 500 roupa/calcado (345-348).
	if (zona > 1.5 && zona < 2.5) {
		// 345) Calca: bolso frontal diagonal, costura lateral,
		// barra com dobra e vinco (jeans, nao tubo liso).
		float bolso = exp(-pow((abs(pos_local.x) - 0.115
			+ (pos_local.y - 0.94) * 0.55) / 0.006, 2.0))
			* smoothstep(0.86, 0.90, pos_local.y)
			* (1.0 - smoothstep(0.99, 1.03, pos_local.y))
			* smoothstep(0.03, 0.07, pos_local.z);
		cor *= 1.0 - bolso * 0.08;  // onda26
		float costura_lat = exp(-pow((abs(pos_local.x) - 0.175) / 0.005, 2.0))
			* smoothstep(0.16, 0.24, pos_local.y)
			* (1.0 - smoothstep(0.92, 1.0, pos_local.y))
			* (1.0 - smoothstep(0.05, 0.10, abs(pos_local.z)));
		cor *= 1.0 - costura_lat * 0.07;  // onda26
		float barra_calca = smoothstep(0.115, 0.135, pos_local.y)
			* (1.0 - smoothstep(0.155, 0.175, pos_local.y));
		cor *= 1.0 - barra_calca * 0.09;  // onda25
		float vinco = exp(-pow(pos_local.x / 0.006, 2.0))
			* smoothstep(0.20, 0.35, pos_local.y)
			* (1.0 - smoothstep(0.80, 0.95, pos_local.y))
			* smoothstep(0.06, 0.10, pos_local.z);
		cor *= 1.0 + vinco * 0.05;
	}
	if (zona > 0.5 && zona < 1.5) {
		// 347) Dobra do cotovelo e sombra da axila na camisa.
		float dobra_cot = exp(-pow((abs(pos_local.x) - 0.335) / 0.030, 2.0))
			* exp(-pow((pos_local.y - 1.13) / 0.045, 2.0));
		cor *= 1.0 - dobra_cot * 0.05;  // onda28 roupa28
		float axila = exp(-pow((abs(pos_local.x) - 0.185) / 0.035, 2.0))
			* exp(-pow((pos_local.y - 1.38) / 0.050, 2.0));
		cor *= 1.0 - axila * 0.06;  // onda28 roupa28
		// 346) Gola por identidade: V abre triangulo de pele,
		// quadrada abre retangulo, redonda fica no rib.
		float frente_g = smoothstep(0.03, 0.07, pos_local.z);
		if (gola_tipo == 1) {
			// Onda 24 (gola24): V raso e contiguo ao pescoco.
			// O antigo descia a 1,44 e a faixa da gola21
			// cortava o topo: sobrava triangulo laranja
			// solto no peito (rosto_amaric/josias onda 23).
			float v_gola = (1.0 - smoothstep(0.0, 0.027,
					abs(pos_local.x) + (pos_local.y - 1.515) * 1.30))
					* smoothstep(1.506, 1.520, pos_local.y)
					* (1.0 - smoothstep(1.538, 1.555, pos_local.y)) * frente_g;
			cor = mix(cor, cor_pele.rgb * 0.82,
					clamp(v_gola, 0.0, 1.0) * 0.55);  // onda25: sem triangulo laranja
		} else if (gola_tipo == 2) {
			float q_gola = (1.0 - smoothstep(0.040, 0.050, abs(pos_local.x)))
					* smoothstep(1.498, 1.514, pos_local.y)
					* (1.0 - smoothstep(1.532, 1.550, pos_local.y)) * frente_g;
			cor = mix(cor, cor_pele.rgb * 0.88,
					clamp(q_gola, 0.0, 1.0) * 0.50);  // onda35 gola35: quadrada sem retangulo
		}
	}
	if (zona > 3.5 && zona < 4.5) {
		// 348) Cadarco (listras atravessadas) e lingueta do tenis.
		float cadarco = pow(0.5 + 0.5 * sin(pos_local.z * 300.0), 3.0)
			* (1.0 - smoothstep(0.028, 0.040, abs(pos_local.x)))
			* smoothstep(0.045, 0.075, pos_local.z)
			* (1.0 - smoothstep(0.135, 0.160, pos_local.z))
			* smoothstep(0.025, 0.045, pos_local.y);
		cor = mix(cor, cor * 0.72 + vec3(0.06), cadarco * 0.55);
		float lingueta = (1.0 - smoothstep(0.024, 0.034, abs(pos_local.x)))
			* smoothstep(0.055, 0.075, pos_local.y)
			* smoothstep(0.01, 0.04, pos_local.z)
			* (1.0 - smoothstep(0.07, 0.10, pos_local.z));
		cor *= 1.0 - lingueta * 0.18;
	}
	ALBEDO = cor;
	// Normal map do Mint finalmente ligado (tangentes calculadas na
	// montagem): nariz/bochecha/labio ganham forma na luz rasante.
	NORMAL_MAP = texture(textura_normal, UV).rgb;
	NORMAL_MAP_DEPTH = pele_f > 0.5 ? 0.0035 : 0.005;  // onda35 roupa35 (roupa27/roupa30/roupa31/roupa33/roupa34): sem rachadura
	ROUGHNESS = clamp(cz.a * (0.82 + 0.36 * orm.g), 0.32, 1.0);
	METALLIC = 0.0;
	SPECULAR = zona < 0.5 ? 0.28 : (zona > 2.5 && zona < 3.5 ? 0.26 : 0.20);  // onda33 pele33
	// Frente 200: zona T (testa/nariz) brilha um tico mais que a
	// bochecha fosca — pele nao e plastico uniforme.
	if (pele_f > 0.5 && pos_local.y > 1.64 && pos_local.z > 0.04) {
		float zona_t = exp(-pow(pos_local.x / 0.030, 2.0))
			* smoothstep(1.68, 1.76, pos_local.y);
		SPECULAR += zona_t * 0.04;  // onda28 pele28: testa sem plastico
		ROUGHNESS = clamp(ROUGHNESS - zona_t * 0.06, 0.28, 1.0);  // onda27
	}
	AO = mix(1.0, orm.r, 0.03);  // onda33 roupa33
	// Rim quente de pele: separa rosto/pescoco do fundo escuro.
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	EMISSION = cor_pele.rgb * rim * pele_f * 0.022;  // onda24: rosto nao estoura
}
"""


## Cavidade da boca com dentes: a faixa superior da LinhaBoca le
## dente quando a fala abre (a peca escala em y); fechada a faixa
## tem <1mm e some atras dos labios. Sem dente solto p/ atravessar.
const _SHADER_BOCA := """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
uniform vec4 cor_cavidade : source_color = vec4(0.20, 0.12, 0.11, 1.0);  // onda34 boca34: sem ponto vermelho
uniform vec4 cor_dentes : source_color = vec4(0.72, 0.68, 0.60, 1.0);  // onda27
varying vec3 pos_peca;
void vertex() { pos_peca = VERTEX; }
void fragment() {
	float r = max(length(pos_peca), 0.0001);
	float faixa_dentes = smoothstep(0.40, 0.60, pos_peca.y / r)  // onda27: dente so com a boca aberta
		* (1.0 - smoothstep(0.72, 0.92, abs(pos_peca.x) / r))
		* smoothstep(-0.1, 0.25, pos_peca.z / r);
	// Separacao fina entre os dentes da frente.
	float separacao = 0.92 + 0.08 * sin(pos_peca.x / r * 22.0);
	// Frente 200: dentes inferiores discretos na faixa de baixo.
	float faixa_inf = smoothstep(-0.30, -0.52, pos_peca.y / r)
		* (1.0 - smoothstep(0.55, 0.80, abs(pos_peca.x) / r))
		* smoothstep(-0.1, 0.25, pos_peca.z / r);
	vec3 cor = mix(cor_cavidade.rgb,
		cor_dentes.rgb * separacao, faixa_dentes);
	cor = mix(cor, cor_dentes.rgb * 0.88 * separacao, faixa_inf * 0.75);
	ALBEDO = cor;
	ROUGHNESS = mix(0.65, 0.32, faixa_dentes);
	SPECULAR = 0.35;
}
"""


static func estatisticas_cache() -> Dictionary:
	return {"entradas": _cache_malhas.size(), "acertos": _cache_acertos,
		"falhas": _cache_falhas, "modelos": _modelos.size()}


static func preaquecer(opcoes: Dictionary) -> Dictionary:
	var r: Dictionary = montar(opcoes)
	(r["raiz"] as Node).free()
	return estatisticas_cache()


static func _num(o: Dictionary, chave: String, padrao: float) -> float:
	return float(o[chave]) if o.has(chave) else padrao


static func _bool(o: Dictionary, chave: String, padrao: bool) -> bool:
	return bool(o[chave]) if o.has(chave) else padrao


static func _cor(o: Dictionary, chave: String, padrao: Color) -> Color:
	return o[chave] as Color if o.has(chave) and o[chave] is Color else padrao


static func _var01(semente: int, sal: int) -> float:
	var h: int = (semente ^ (sal * 2654435761)) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h = (h ^ (h >> 16)) & 0xffffffff
	return float(h) / 4294967296.0


static func _pick(semente: int, sal: int, opcoes_pick: Array) -> Variant:
	var i: int = mini(int(_var01(semente, sal) * float(opcoes_pick.size())),
		opcoes_pick.size() - 1)
	return opcoes_pick[i]


## Variedade do fundo (vizinho/sobrevivente/contaminado/generico):
## elenco nomeado volta intacto. Deterministica por identidade +
## semente, p/ ninguem clonar lado a lado nem explodir o cache.
static func aplicar_variedade(opcoes: Dictionary) -> Dictionary:
	var op: Dictionary = opcoes.duplicate()
	if bool(op.get("_variedade_aplicada", false)):
		return op
	var identidade: String = str(op.get("identidade", ""))
	if identidade in ELENCO:
		return op
	var perfil: String = str(op.get("perfil", ""))
	var contaminado: bool = _bool(op, "contaminado", false) \
		or identidade == "contaminado" or perfil == "contaminado"
	if identidade == "":
		identidade = "generico"
		op["identidade"] = identidade
	var sem: int = absi((identidade + "|" + str(int(op.get("semente_variedade", 0)) % 8)
		+ "|" + str(snappedf(_num(op, "altura", 1.78), 0.02))).hash())
	if not op.has("feminino"):
		op["feminino"] = _var01(sem, 1) < (0.28 if contaminado else 0.5)
	var feminino: bool = _bool(op, "feminino", false)
	if not op.has("idade"):
		op["idade"] = _pick(sem, 2, [0.24, 0.38, 0.52, 0.66, 0.78] if contaminado
			else [0.18, 0.32, 0.46, 0.60, 0.74])
	var idade: float = clampf(_num(op, "idade", 0.3), 0.0, 1.0)
	if not op.has("estilo_cabelo") or str(op["estilo_cabelo"]) == "":
		if feminino:
			op["estilo_cabelo"] = _pick(sem, 3, ["comprido", "coque", "cacheado", "comprido"])
		elif idade >= 0.62:
			op["estilo_cabelo"] = _pick(sem, 3, ["grisalho", "curto", "careca", "social"])
		else:
			op["estilo_cabelo"] = _pick(sem, 3, ["curto", "social", "cacheado", "curto", "social"])
	if not op.has("altura"):
		op["altura"] = _pick(sem, 4, [1.56, 1.60, 1.64, 1.68, 1.72] if feminino
			else [1.66, 1.70, 1.74, 1.78, 1.82, 1.86])
	if not op.has("pele"):
		op["pele"] = _pick(sem, 5, [Color(0.84, 0.66, 0.54), Color(0.74, 0.57, 0.44),
			Color(0.64, 0.47, 0.36), Color(0.54, 0.39, 0.30),
			Color(0.44, 0.31, 0.24), Color(0.36, 0.26, 0.20)])
	if not op.has("camisa"):
		op["camisa"] = _pick(sem, 6, [Color(0.62, 0.30, 0.28), Color(0.28, 0.42, 0.55),
			Color(0.34, 0.52, 0.40), Color(0.72, 0.55, 0.28), Color(0.45, 0.36, 0.55),
			Color(0.75, 0.70, 0.62), Color(0.30, 0.30, 0.32), Color(0.55, 0.42, 0.30)])
	if not op.has("calca"):
		op["calca"] = _pick(sem, 7, [Color(0.24, 0.27, 0.36), Color(0.30, 0.28, 0.24),
			Color(0.20, 0.22, 0.20), Color(0.38, 0.34, 0.30), Color(0.28, 0.32, 0.30)])
	if not op.has("cabelo"):
		op["cabelo"] = _pick(sem, 8, [Color(0.09, 0.07, 0.05), Color(0.16, 0.11, 0.07),
			Color(0.28, 0.18, 0.11), Color(0.36, 0.25, 0.15)])
	if not op.has("volume"):
		op["volume"] = _pick(sem, 10, [0.86, 0.92, 0.98, 1.05] if contaminado
			else [0.88, 0.95, 1.02, 1.10, 1.18])
	if not feminino and not op.has("barba") and not op.has("cavanhaque"):
		var escolha: String = str(_pick(sem, 16,
			["nada", "nada", "cavanhaque", "barba"] if idade < 0.3
			else ["nada", "cavanhaque", "barba", "barba"]))
		op["barba"] = escolha == "barba"
		op["cavanhaque"] = escolha == "cavanhaque"
	if contaminado:
		op["palidez"] = _pick(sem, 26, [0.20, 0.30, 0.40])
		if not op.has("postura"):
			op["postura"] = _pick(sem, 28, [0.28, 0.40, 0.52])
	op["_variedade_aplicada"] = true
	return op


static func _carregar(sexo: String) -> Dictionary:
	if _modelos.has(sexo):
		return _modelos[sexo]
	var caminho: String = CAMINHO_F if sexo == "f" else CAMINHO_M
	var texto: String = FileAccess.get_file_as_string(caminho)
	var dados: Dictionary = JSON.parse_string(texto)
	var modelo: Dictionary = dados["modelo"]
	# Texturas JPEG embutidas -> ImageTexture (1x por sexo).
	var texs: Dictionary = {}
	for nome: String in (modelo["texturas"] as Dictionary).keys():
		var bytes: PackedByteArray = Marshalls.base64_to_raw(
			str(modelo["texturas"][nome]))
		var img := Image.new()
		img.load_jpg_from_buffer(bytes)
		img.generate_mipmaps()
		texs[nome] = ImageTexture.create_from_image(img)
	modelo["_tex"] = texs
	_modelos[sexo] = modelo
	return modelo


static func _bytes(s: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(s)


## Parametros de identidade (referencia fotografica = forma/cor).
static func _identidade(op: Dictionary) -> Dictionary:
	var id: String = str(op.get("identidade", ""))
	var p: Dictionary = {
		"mandibula": 1.0, "bochecha": 1.0, "testa": 0.0, "labio": 0.0,
		"queixo": 0.0, "nariz": 0.0, "sobrancelha": 1.0, "quadril": 1.0,
		"peito": 1.0, "ombro_extra": 1.0,
		"nariz_larg": 1.0, "pescoco": 1.0, "orelha": 1.0, "macas": 0.3,
		"testa_larg": 1.0, "olho_caido": 0.15, "olho_dist": 1.0,
		"boca_larg": 1.0,
		# Onda 500: supercilio, proporcao do labio, largura do
		# queixo e slope da clavicula por identidade.
		"supercilio": 0.3, "labio_sup": 0.5, "queixo_larg": 1.0,
		"clavicula": 0.3,
		# Assimetria natural (50B): rosto espelhado le boneco. Sinal
		# e forca por identidade; generico deriva da semente.
		"assim": (_var01(int(op.get("semente_variedade", 0)) * 7919 + 13, 41)
			* 2.0 - 1.0) * 0.8,
	}
	match id:
		"marley":
			# Sobrancelha grossa, olho levemente caido, labio cheio,
			# bigode fino + cavanhaque no queixo, cabelo ondulado.
			p.merge({"mandibula": 1.04, "bochecha": 0.97, "testa": 0.35,
				"labio": 0.9, "queixo": 0.4, "sobrancelha": 1.5,
				"nariz": 0.3, "nariz_larg": 1.02, "pescoco": 1.03,
				"orelha": 1.06, "macas": 0.55, "olho_caido": 0.75,
				"boca_larg": 1.05, "assim": 0.6, "supercilio": 0.75,  # onda24
				"labio_sup": 0.62, "queixo_larg": 1.02, "clavicula": 0.55}, true)
		"amaric":
			# Forte/robusto, barba cheia com grisalho no queixo.
			p.merge({"mandibula": 1.12, "bochecha": 1.08, "testa": 0.2,
				"labio": 0.35, "sobrancelha": 1.45, "peito": 1.10,  # onda23
				"ombro_extra": 1.08, "nariz": 0.45, "nariz_larg": 1.14,
				"pescoco": 1.16, "macas": 0.35, "olho_caido": 0.2,
				"boca_larg": 1.08, "assim": -0.5, "supercilio": 0.80,  # onda24
				"labio_sup": 0.45, "queixo_larg": 1.14, "clavicula": 0.9}, true)
		"marquise":
			# Rosto redondo, cabelo castanho ondulado comprido.
			p.merge({"mandibula": 0.94, "bochecha": 1.16, "labio": 0.6,
				"sobrancelha": 1.35, "quadril": 1.12, "peito": 1.08,  # onda23
				"nariz": 0.1, "nariz_larg": 0.88, "pescoco": 0.92,
				"orelha": 0.94, "macas": 0.85, "testa_larg": 1.03,
				"olho_caido": 0.1, "olho_dist": 1.04, "boca_larg": 1.00, "assim": 0.4,  # onda23
				"supercilio": 0.25, "labio_sup": 0.58, "queixo_larg": 0.88,
				"clavicula": 0.35}, true)
		"josias":
			# Magro, rosto marcado, grisalho fino.
			p.merge({"mandibula": 0.92, "bochecha": 0.86, "testa": 0.15,
				"labio": 0.3, "sobrancelha": 1.45, "peito": 0.92,  # onda25: peito estava comentado
				"nariz": 0.65, "nariz_larg": 0.96, "pescoco": 0.88,
				"orelha": 1.14, "macas": 0.95, "testa_larg": 0.96,
				"olho_caido": 0.5, "boca_larg": 1.10, "assim": -0.7,  # onda24c
				"supercilio": 0.65, "labio_sup": 0.38, "queixo_larg": 0.92,
				"clavicula": 0.15}, true)
		"kaick":
			p.merge({"mandibula": 1.0, "bochecha": 0.98, "labio": 0.45,
				"boca_larg": 1.08,
				"sobrancelha": 1.15, "nariz": 0.25, "pescoco": 0.98,
				"macas": 0.4, "olho_caido": 0.25, "assim": 0.5,
				"supercilio": 0.55, "labio_sup": 0.52, "queixo_larg": 1.0,
				"clavicula": 0.45}, true)
		"vizinha":
			p.merge({"bochecha": 1.08, "sobrancelha": 0.85, "quadril": 1.08,
				"pescoco": 0.94, "macas": 0.6, "olho_caido": 0.35, "assim": -0.4,
				"supercilio": 0.3, "labio_sup": 0.5, "queixo_larg": 0.9,
				"clavicula": 0.3}, true)
	return p


static func _cores(op: Dictionary) -> Dictionary:
	var id: String = str(op.get("identidade", ""))
	var pele: Color = _cor(op, "pele", Color(0.70, 0.54, 0.44))
	var camisa: Color = _cor(op, "camisa", Color(0.31, 0.36, 0.41))
	var calca: Color = _cor(op, "calca", Color(0.24, 0.27, 0.36))
	var cabelo: Color = _cor(op, "cabelo", Color(0.09, 0.06, 0.04))
	var calcado: Color = _cor(op, "cor_calcado", Color(0.75, 0.73, 0.70))
	# Identidade corrige cor generica/errada das opcoes (foto = referencia).
	# Tons aprofundados: o render lavava a pele (amarelada/clara) e
	# o cabelo caia p/ preto puro; fill de rosto no shader compensa
	# a luz de casa sem apagar o tom de cada um.
	var iris: Color = Color(0.24, 0.15, 0.09)
	var labio_cor: Color = pele.lerp(Color(0.58, 0.33, 0.30), 0.55)
	var sobr_cor: Color = cabelo.darkened(0.15)
	var cabelo_claro: Color = cabelo.lerp(Color(0.40, 0.29, 0.18), 0.32)
	var barba_forca: float = 0.75
	var rubor: float = 0.05
	var gola_tipo: int = 0
	match id:
		"marley":
			pele = Color(0.495, 0.41, 0.36); cabelo = Color(0.21, 0.165, 0.13)  # onda29 pele29
			calca = Color(0.22, 0.25, 0.34)
			iris = Color(0.17, 0.185, 0.115)  # onda31 olho31: verde dessaturado
			labio_cor = Color(0.47, 0.27, 0.235)  # onda29 boca29
			sobr_cor = Color(0.265, 0.20, 0.145)  # onda28: castanha, nao barra
			cabelo_claro = Color(0.30, 0.22, 0.14)  # mechas sutis (print 00:53: franja loira)
			barba_forca = 0.63; rubor = 0.04  # onda29 barba29
		"amaric":
			pele = Color(0.45, 0.375, 0.33); cabelo = Color(0.19, 0.155, 0.135)  # onda29 pele29
			camisa = Color(0.42, 0.35, 0.25); calca = Color(0.30, 0.28, 0.24)
			iris = Color(0.20, 0.13, 0.08)  # onda24: olho le
			labio_cor = Color(0.36, 0.245, 0.22)  # onda29 boca29: sem pontinho rosa
			sobr_cor = Color(0.23, 0.185, 0.15)  # onda28
			cabelo_claro = Color(0.34, 0.30, 0.26)
			barba_forca = 0.84; rubor = 0.025; gola_tipo = 1  # onda29 barba29
		"marquise":
			pele = Color(0.525, 0.45, 0.42); cabelo = Color(0.27, 0.175, 0.125)  # onda33 cabelo33 (pele31)
			camisa = Color(0.20, 0.38, 0.36)  # onda24: verde sem brilho
			calca = Color(0.26, 0.28, 0.38)
			iris = Color(0.185, 0.215, 0.19)  # onda31 olho31: verde dessaturado
			labio_cor = Color(0.30, 0.165, 0.15)  # onda35 boca35 (boca34): boca le no close
			sobr_cor = Color(0.17, 0.105, 0.07)  # onda27
			cabelo_claro = Color(0.33, 0.21, 0.13)  # onda33 cabelo33
			rubor = 0.085; gola_tipo = 2  # onda27: sem mancha rosa
		"josias":
			pele = Color(0.495, 0.43, 0.405); cabelo = Color(0.335, 0.335, 0.325)  # onda33 cabelo33 (pele31): sem mancha branca
			camisa = Color(0.42, 0.46, 0.52); calca = Color(0.34, 0.32, 0.29)  # onda24
			iris = Color(0.17, 0.195, 0.215)  # onda30 olho30: azul dessaturado
			labio_cor = Color(0.30, 0.235, 0.22)  # onda34 boca34 (boca33): presente sem ponto
			sobr_cor = Color(0.30, 0.30, 0.29)  # onda23: asinhas claras
			cabelo_claro = Color(0.43, 0.43, 0.41)  # onda33 cabelo33
			barba_forca = 0.62; rubor = 0.02; gola_tipo = 1  # onda24
		"kaick":
			pele = Color(0.52, 0.44, 0.40); cabelo = Color(0.20, 0.16, 0.13)  # onda30 pele30
			calca = Color(0.20, 0.20, 0.24)
			iris = Color(0.17, 0.11, 0.065)  # onda27
			labio_cor = Color(0.33, 0.225, 0.205)  # onda34 boca34 (boca33): sem pontinho rosa
			sobr_cor = Color(0.23, 0.18, 0.14)  # onda28
			cabelo_claro = Color(0.38, 0.27, 0.17)
			barba_forca = 0.80; rubor = 0.04  # onda29 barba29
		"vizinha":
			cabelo = Color(0.42, 0.36, 0.32); camisa = Color(0.55, 0.40, 0.42)
			iris = Color(0.30, 0.22, 0.14)
			sobr_cor = Color(0.38, 0.34, 0.31)
			cabelo_claro = Color(0.52, 0.47, 0.42)
			rubor = 0.08; gola_tipo = 2
	# Opcao "olhos" do gameplay entra como tempero, nao manda sozinha.
	if op.has("olhos") and op["olhos"] is Color:
		iris = iris.lerp((op["olhos"] as Color).lightened(0.25), 0.35)
	if _bool(op, "contaminado", false):
		var lum: float = pele.get_luminance()
		pele = pele.lerp(Color(lum, lum, lum), 0.35) \
			.lerp(Color(0.60, 0.57, 0.50), _num(op, "palidez", 0.30))
	# Onda 24: calcado da identidade quando a opcao nao manda
	# (elenco inteiro de tenis branco generico na captura).
	if not op.has("cor_calcado"):
		match id:
			"marley": calcado = Color(0.32, 0.30, 0.29)
			"amaric": calcado = Color(0.28, 0.24, 0.20)
			"marquise": calcado = Color(0.45, 0.38, 0.34)
			"josias": calcado = Color(0.36, 0.33, 0.30)
			"kaick": calcado = Color(0.25, 0.25, 0.27)
	var barba: Color = cabelo
	if id == "amaric":
		barba = Color(0.20, 0.18, 0.16)  # onda29 barba29: cheia legivel
	elif id == "josias":
		barba = Color(0.36, 0.36, 0.345)  # onda33 barba33
	return {"idade": clampf(_num(op, "idade", 0.3), 0.0, 1.0),
		"pele": pele, "camisa": camisa, "calca": calca,
		"cabelo": cabelo, "calcado": calcado, "barba": barba,
		"iris": iris, "labio": labio_cor, "sobrancelha_cor": sobr_cor,
		"cabelo_claro": cabelo_claro, "barba_forca": barba_forca,
		"rubor": rubor, "gola_tipo": gola_tipo}


static func _gauss(x: float, centro: float, largura: float) -> float:
	var d: float = (x - centro) / largura
	return exp(-d * d)


## Morph de forma: porte (largura/volume/barriga/ombros) + rosto da
## identidade. Roda na montagem fria e fica no cache por chave.
static func _morph(pos: PackedVector3Array, op: Dictionary,
		par: Dictionary, escala: float) -> PackedVector3Array:
	var largura: float = clampf(_num(op, "largura", 1.0), 0.7, 1.45)
	var volume: float = clampf(_num(op, "volume", largura), 0.7, 1.5)
	var w: float = largura * (0.86 + 0.14 * volume)
	var barriga: float = clampf(_num(op, "barriga", 0.0), 0.0, 0.12)
	var ombros: float = clampf(_num(op, "ombros", 1.0), 0.8, 1.25) \
		* float(par["ombro_extra"])
	var saida := PackedVector3Array()
	saida.resize(pos.size())
	for i: int in pos.size():
		var v: Vector3 = pos[i]
		var y: float = v.y
		var wx: float = w
		var wz: float = lerpf(1.0, w, 0.72)
		# Quadril/peito por identidade, ombros na faixa do ombro.
		wx *= lerpf(1.0, float(par["quadril"]), _gauss(y, 0.98, 0.16))
		wx *= lerpf(1.0, float(par["peito"]), _gauss(y, 1.34, 0.18))
		wz *= lerpf(1.0, float(par["peito"]), _gauss(y, 1.34, 0.18) * 0.8)
		wx *= lerpf(1.0, ombros, _gauss(y, 1.46, 0.10))
		var x: float = v.x * wx
		var z: float = v.z * wz
		# Frente 200: trapezio/ombro por identidade (Amaric sobe,
		# Josias cai) e dedos afinando p/ a ponta (mao de gente).
		var trap200: float = clampf((float(par["peito"]) - 1.0) * 0.10
			+ (float(par["pescoco"]) - 1.0) * 0.06, -0.022, 0.022)
		if y > 1.34 and y < 1.58 and absf(v.x) > 0.05:
			# 340) Slope da clavicula: ombro sobe (Amaric) ou cai
			# (Josias) na faixa entre pescoco e ponta do ombro.
			var clav500: float = (float(par["clavicula"]) - 0.4) * 0.020
			var y_trap: float = y + (trap200 + clav500) * _gauss(y, 1.47, 0.09) \
				* clampf((absf(v.x) - 0.05) / 0.14, 0.0, 1.0)
			v.y = y_trap
			y = y_trap
		if absf(v.x) > 0.30 and y > 0.78 and y < 0.95:
			var afina200: float = clampf((absf(v.x) - 0.30) / 0.12, 0.0, 1.0)
			v.y = lerpf(v.y, 0.862, afina200 * 0.10)
			v.z *= 1.0 - afina200 * 0.06
		# Barriga: empurra a frente do tronco.
		if barriga > 0.001 and v.z > 0.0:
			z += barriga * 0.65 * _gauss(y, 1.08, 0.20) * clampf(v.z / 0.12, 0.0, 1.0)
		# Pescoco: grosso no Amaric, fino no Josias/Marquise. Mascara
		# central p/ nao arrastar ombro/gola junto.
		if y > 1.40 and y < 1.64 and absf(v.x) < 0.10 and absf(v.z) < 0.10:
			var fp: float = lerpf(1.0, float(par["pescoco"]),
				_gauss(y, 1.52, 0.075) * (1.0 - clampf(absf(v.x) / 0.10, 0.0, 1.0)))
			x *= fp
			z = 0.01 + (z - 0.01) * fp
		# Rosto (y 1.54..1.90, frente +z).
		if y > 1.50:
			var frente: float = clampf(v.z / 0.10, 0.0, 1.0)
			x *= lerpf(1.0, float(par["mandibula"]), _gauss(y, 1.628, 0.055))
			x *= lerpf(1.0, float(par["bochecha"]), _gauss(y, 1.68, 0.06))
			x *= lerpf(1.0, float(par["testa_larg"]), _gauss(y, 1.795, 0.045))
			z += float(par["testa"]) * 0.006 * _gauss(y, 1.775, 0.035) * frente
			z += float(par["labio"]) * 0.007 * _gauss(y, 1.652, 0.028) * frente \
				* (1.0 - clampf(absf(v.x) / 0.045, 0.0, 1.0))
			z += float(par["queixo"]) * 0.006 * _gauss(y, 1.618, 0.035) * frente
			# Macas do rosto: projecao ossea (marcado no Josias,
			# redondo na Marquise) pega luz e separa bochecha/olho.
			z += float(par["macas"]) * 0.005 * _gauss(y, 1.705, 0.032) \
				* _gauss(absf(v.x), 0.052, 0.024) * frente
			# Nariz: dorso/ponta avancam, asas abrem ou fecham.
			z += float(par["nariz"]) * 0.007 * _gauss(y, 1.698, 0.034) \
				* (1.0 - clampf(absf(v.x) / 0.030, 0.0, 1.0)) * frente
			if v.z > 0.055:
				x *= lerpf(1.0, float(par["nariz_larg"]),
					_gauss(y, 1.682, 0.020)
					* clampf((absf(v.x) - 0.006) / 0.022, 0.0, 1.0))
			# Assimetria natural: bochecha de um lado projeta 1-2mm,
			# mandibula do outro abre um tico (rosto vivo, nao espelho).
			var assim: float = float(par["assim"])
			var lado_assim: float = signf(assim)
			z += assim * 0.0022 * _gauss(y, 1.692, 0.038) \
				* _gauss(v.x, lado_assim * 0.055, 0.028) * frente
			x *= 1.0 + assim * 0.014 * _gauss(y, 1.630, 0.040) \
				* clampf(-v.x * lado_assim / 0.06, 0.0, 1.0)
			# Nariz (50B): ponta definida, sulco alar recuado e
			# columela entre as narinas (forma, nao so pintura).
			z += 0.0028 * _gauss(y, 1.690, 0.016) \
				* (1.0 - clampf(absf(v.x) / 0.016, 0.0, 1.0)) * frente
			z -= 0.0022 * _gauss(y, 1.686, 0.018) \
				* _gauss(absf(v.x), 0.024, 0.007) * frente
			z += 0.0016 * _gauss(y, 1.674, 0.008) \
				* (1.0 - clampf(absf(v.x) / 0.008, 0.0, 1.0)) * frente
			# Fenda sutil do queixo em quem tem queixo marcado.
			z -= float(par["queixo"]) * 0.0020 * _gauss(y, 1.612, 0.020) \
				* (1.0 - clampf(absf(v.x) / 0.007, 0.0, 1.0)) * frente
			# 336) Supercilio/testa: arco osseo sobre os olhos
			# projeta por identidade (Amaric/Marley marcados,
			# Marquise suave) e a testa recua um tico acima.
			z += float(par["supercilio"]) * 0.0045 \
				* _gauss(y, 1.748, 0.020) \
				* _gauss(absf(v.x), 0.034, 0.026) * frente
			z -= float(par["supercilio"]) * 0.0020 \
				* _gauss(y, 1.782, 0.022) * frente \
				* (1.0 - clampf(absf(v.x) / 0.06, 0.0, 1.0))
			# 337) Sulco infraorbital: recuo suave sob o olho
			# entre maca e palpebra (idade/cansaco leem aqui).
			z -= (0.0020 + 0.0038 * float(par["macas"])) \
				* _gauss(y, 1.724, 0.012) \
				* _gauss(absf(v.x), 0.034, 0.018) * frente
			# 338) Proporcao labio superior x inferior: quem tem
			# labio_sup alto projeta mais em cima que embaixo.
			var lab_sup500: float = float(par["labio_sup"])
			z += (lab_sup500 - 0.5) * 0.006 \
				* _gauss(y, 1.660, 0.011) * frente \
				* (1.0 - clampf(absf(v.x) / 0.038, 0.0, 1.0))
			z -= (lab_sup500 - 0.5) * 0.005 \
				* _gauss(y, 1.644, 0.011) * frente \
				* (1.0 - clampf(absf(v.x) / 0.036, 0.0, 1.0))
			# 339) Largura do queixo/angulo da mandibula: queixo
			# largo no Amaric, estreito na Marquise (x na faixa
			# do queixo, sem mexer na bochecha).
			x *= lerpf(1.0, float(par["queixo_larg"]),
				_gauss(y, 1.618, 0.030)
				* clampf(absf(v.x) / 0.045, 0.0, 1.0))
			# Orelha: afasta/encolhe (Josias maior, Marquise menor).
			if absf(v.x) > 0.070 and y > 1.63 and y < 1.80 \
					and v.z > -0.03 and v.z < 0.065:
				x *= lerpf(1.0, float(par["orelha"]), _gauss(y, 1.715, 0.055))
		saida[i] = Vector3(x * escala, y * escala, z * escala)
	return saida


static func _malha(modelo: Dictionary, lod: String, op: Dictionary,
		par: Dictionary, escala: float) -> ArrayMesh:
	# Barba/cavanhaque pintam zona na malha: sem entrar na chave, o
	# cache devolvia a malha do outro (com/sem barba) p/ mesma altura.
	var id_chave: String = str(op.get("identidade", ""))
	var chave: String = "%s|%s|%s|%.3f|%.2f|%.2f|%.3f|%.2f|%d%d|%d" % [
		modelo["sexo"], lod, str(op.get("identidade", "")),
		_num(op, "altura", 1.78), _num(op, "largura", 1.0),
		_num(op, "volume", 1.0), _num(op, "barriga", 0.0),
		_num(op, "ombros", 1.0),
		1 if _bool(op, "barba", false) else 0,
		1 if _bool(op, "cavanhaque", false) else 0,
		0 if id_chave in ELENCO else int(op.get("semente_variedade", 0)) % 16]
	if _cache_malhas.has(chave):
		_cache_acertos += 1
		return _cache_malhas[chave]
	_cache_falhas += 1
	var fonte: Dictionary = modelo["longe"] if lod == "longe" else modelo["perto"]
	var bruto_pos: PackedByteArray = _bytes(str(fonte["pos"]))
	var bruto_nor: PackedByteArray = _bytes(str(fonte["nor"]))
	var bruto_uv: PackedByteArray = _bytes(str(fonte["uv"]))
	var bruto_idx: PackedByteArray = _bytes(str(fonte["idx"]))
	var bruto_zona: PackedByteArray = _bytes(str(fonte["zonas"]))
	var bruto_ossos: PackedByteArray = _bytes(str(fonte["ossos"]))
	var bruto_pesos: PackedByteArray = _bytes(str(fonte["pesos"]))
	var nv: int = int(fonte["verts"])
	var pos := PackedVector3Array(); pos.resize(nv)
	var nor := PackedVector3Array(); nor.resize(nv)
	var uv := PackedVector2Array(); uv.resize(nv)
	var cor := PackedColorArray(); cor.resize(nv)
	for i: int in nv:
		pos[i] = Vector3(bruto_pos.decode_s16(i * 6), bruto_pos.decode_s16(i * 6 + 2),
			bruto_pos.decode_s16(i * 6 + 4)) / 1000.0
		nor[i] = Vector3(bruto_nor.decode_s8(i * 3), bruto_nor.decode_s8(i * 3 + 1),
			bruto_nor.decode_s8(i * 3 + 2)) / 127.0
		uv[i] = Vector2(bruto_uv.decode_u16(i * 4), bruto_uv.decode_u16(i * 4 + 2)) / 65535.0
		cor[i] = Color(float(bruto_zona[i * 3]) / 5.0,
			float(bruto_zona[i * 3 + 1]) / 5.0, float(bruto_zona[i * 3 + 2]) / 255.0)
	var id_malha: String = str(op.get("identidade", ""))
	# 24h: barba/cavanhaque SO pela mascara suave do shader
	# (zona pintada por vertice virava estrela/mancha nos prints).
	# 24h limpeza de zonas na raiz (prints 02:16): a zona do asset
	# vazava camisa p/ antebraco/cabeca e pele p/ ombro, e a mistura
	# larga desenhava o rasgo. Regra anatomica por osso dominante +
	# regiao; mistura teto 0.18 (transicao de 1 anel, sem mancha).
	var feminino_z: bool = _bool(op, "feminino", false) \
		or id_malha in ["marquise", "vizinha"]
	for i: int in nv:
		var vz: Vector3 = pos[i]
		var osso_z: int = bruto_ossos[i * 4]
		var zona_z: int = int(round(cor[i].r * 5.0))
		if vz.y > 1.57 and zona_z == 1:
			zona_z = 3 if vz.y > 1.74 else 0
		if feminino_z:
			if osso_z in [3, 4, 6, 7] and zona_z == 0:
				zona_z = 1  # manga comprida ate o pulso
			if (osso_z in [5, 8] or osso_z >= 15) and zona_z == 1:
				zona_z = 0
		else:
			if osso_z in [4, 5, 7, 8] and zona_z == 1:
				zona_z = 0  # manga curta: cotovelo p/ baixo e pele
			if osso_z in [3, 6] and vz.y < 1.27 and zona_z == 1:
				zona_z = 0  # bainha da manga reta no biceps
			if zona_z == 1 and vz.y < 1.30 and absf(vz.x) > 0.235:
				zona_z = 0  # resto de manga solta no braco (qualquer osso)
		if zona_z == 0 and vz.y > 1.40 and vz.y < 1.62 \
				and absf(vz.x) > (0.105 if vz.y > 1.56 else 0.070) \
				and osso_z in [1, 2, 3, 6]:
			zona_z = 1  # ombro/top da blusa sem mancha de pele
		var zona2_z: int = int(round(cor[i].g * 5.0))
		if zona2_z == zona_z:
			cor[i] = Color(float(zona_z) / 5.0, cor[i].g, 0.0)
		else:
			cor[i] = Color(float(zona_z) / 5.0, cor[i].g,
				minf(cor[i].b, 0.18))
	var idx := PackedInt32Array()
	idx.resize(bruto_idx.size() / 4)
	for i: int in idx.size():
		idx[i] = bruto_idx.decode_u32(i * 4)
	var ossos := PackedInt32Array(); ossos.resize(nv * 4)
	var pesos := PackedFloat32Array(); pesos.resize(nv * 4)
	for i: int in nv * 4:
		ossos[i] = bruto_ossos[i]
		pesos[i] = float(bruto_pesos[i]) / 255.0
	# Onda 16 (Mixamo celular/conversa): peso de pulso comecava
	# no meio do antebraco (t~0,47 de cotovelo->pulso no asset M)
	# e peso de dedo na palma; com o cotovelo dobrado fundo e o
	# pulso girado (mao no ouvido do falando_celular) a pele do
	# antebraco esticava atras da mao como nadadeira/espigao.
	# Regra anatomica: pulso so manda perto do pulso
	# (smoothstep 0,55..1,00 — largo p/ nao colapsar o
	# antebraco em tubo fino na torcao do pulso), dedo apos palma
	# (0,95..1,10); o excedente migra p/ cotovelo/pulso do mesmo
	# lado, soma preservada. Antebraco rigido com o cotovelo,
	# mao gira so no pulso — como gente.
	var juntas_w: Dictionary = modelo["juntas"]
	for lado_w: int in 2:
		var suf_w: String = "e" if lado_w == 0 else "d"
		var cot_w: Array = juntas_w["cotovelo_" + suf_w]
		var pul_w: Array = juntas_w["pulso_" + suf_w]
		var c_w := Vector3(float(cot_w[0]), float(cot_w[1]),
			float(cot_w[2]))
		var eixo_w := Vector3(float(pul_w[0]), float(pul_w[1]),
			float(pul_w[2])) - c_w
		var len2_w: float = eixo_w.length_squared()
		var osso_cot_w: int = 4 if lado_w == 0 else 7
		var osso_pul_w: int = 5 if lado_w == 0 else 8
		var pulso_w := Vector3(float(pul_w[0]), float(pul_w[1]),
			float(pul_w[2]))
		for i: int in nv:
			# Onda 17: vertice longe do pulso (> 0,25 m, ex.:
			# coxa) com peso de pulso/dedo do asset esticava
			# ate a mao quando ela saia de perto do corpo —
			# a nadadeira do quadril nas capturas. Peso migra
			# p/ o quadril do mesmo lado (perna) ou cotovelo.
			if pos[i].distance_to(pulso_w) > 0.25:
				var destino_longe17: int = (9 if lado_w == 0 else 12) \
					if pos[i].y < 0.85 else osso_cot_w
				for slot_l17: int in 4:
					var b_l17: int = ossos[i * 4 + slot_l17]
					var mao_l17: bool = b_l17 == osso_pul_w \
						or (lado_w == 0 and b_l17 >= 15 and b_l17 < 25) \
						or (lado_w == 1 and b_l17 >= 25)
					if mao_l17 and pesos[i * 4 + slot_l17] > 0.001:
						var slot_dest17: int = -1
						for slot_d17: int in 4:
							if ossos[i * 4 + slot_d17] == destino_longe17:
								slot_dest17 = slot_d17
								break
						if slot_dest17 >= 0:
							pesos[i * 4 + slot_dest17] += \
								pesos[i * 4 + slot_l17]
							pesos[i * 4 + slot_l17] = 0.0
						else:
							ossos[i * 4 + slot_l17] = destino_longe17
				continue
			var t_w: float = (pos[i] - c_w).dot(eixo_w) / len2_w
			if t_w >= 1.10:
				continue
			var fica_pul_w: float = smoothstep(0.55, 1.00, t_w)
			var fica_dedo_w: float = smoothstep(0.95, 1.10, t_w)
			var migra_cot_w: float = 0.0
			var migra_pul_w: float = 0.0
			for slot_w: int in 4:
				var b_w: int = ossos[i * 4 + slot_w]
				var dedo_w: bool = (lado_w == 0 and b_w >= 15
					and b_w < 25) or (lado_w == 1 and b_w >= 25)
				if dedo_w and pesos[i * 4 + slot_w] > 0.001:
					migra_pul_w += pesos[i * 4 + slot_w] \
						* (1.0 - fica_dedo_w)
					pesos[i * 4 + slot_w] *= fica_dedo_w
				elif b_w == osso_pul_w \
						and pesos[i * 4 + slot_w] > 0.001:
					migra_cot_w += pesos[i * 4 + slot_w] \
						* (1.0 - fica_pul_w)
					pesos[i * 4 + slot_w] *= fica_pul_w
			# Dedo excedente vira pulso (palma), mas a parte do
			# pulso abaixo do pulso de verdade segue p/ cotovelo.
			migra_cot_w += migra_pul_w * (1.0 - fica_pul_w)
			migra_pul_w *= fica_pul_w
			for destino_osso_w: int in [osso_cot_w, osso_pul_w]:
				var migra_w: float = migra_cot_w \
					if destino_osso_w == osso_cot_w else migra_pul_w
				if migra_w <= 0.001:
					continue
				var destino_w: int = -1
				for slot2_w: int in 4:
					if ossos[i * 4 + slot2_w] == destino_osso_w:
						destino_w = slot2_w
						break
				if destino_w < 0:
					var menor_w: float = 2.0
					for slot3_w: int in 4:
						if pesos[i * 4 + slot3_w] < menor_w:
							menor_w = pesos[i * 4 + slot3_w]
							destino_w = slot3_w
					ossos[i * 4 + destino_w] = destino_osso_w
				pesos[i * 4 + destino_w] += migra_w
	# Onda 19: peso de tronco/bacia/cabeca no braco. O asset
	# punha ~45% de peso de tronco no braco superior (manga/
	# deltoide): ao levantar o braco (gesto de coceira) esses
	# vertices ficavam com o tronco e a pele virava lamina
	# entre ombro e cotovelo (captura gesto_coceira). Vertice
	# alem da junta do ombro migra p/ ombro/cotovelo/pulso do
	# mesmo lado conforme a altura; peito (|x| menor) intacto.
	for lado_t19: int in 2:
		var sinal_t19: float = -1.0 if lado_t19 == 0 else 1.0
		var ombro_x19: float = absf(float(
			juntas_w["ombro_" + ("e" if lado_t19 == 0 else "d")][0]))
		for i19: int in nv:
			var p19: Vector3 = pos[i19]
			if signf(p19.x) != sinal_t19 or p19.y < 0.75 \
					or absf(p19.x) < ombro_x19 + 0.005:
				continue
			var destino19: int = (3 if lado_t19 == 0 else 6) \
				if p19.y > 1.28 else \
				(4 if lado_t19 == 0 else 7) if p19.y > 1.00 \
				else (5 if lado_t19 == 0 else 8)
			var migra19: float = 0.0
			for slot19: int in 4:
				if ossos[i19 * 4 + slot19] in [0, 1, 2] \
						and pesos[i19 * 4 + slot19] > 0.001:
					migra19 += pesos[i19 * 4 + slot19]
					pesos[i19 * 4 + slot19] = 0.0
			if migra19 <= 0.001:
				continue
			var slot_dest19: int = -1
			for slot2_19: int in 4:
				if ossos[i19 * 4 + slot2_19] == destino19:
					slot_dest19 = slot2_19
					break
			if slot_dest19 < 0:
				var menor19: float = 2.0
				for slot3_19: int in 4:
					if pesos[i19 * 4 + slot3_19] < menor19:
						menor19 = pesos[i19 * 4 + slot3_19]
						slot_dest19 = slot3_19
				ossos[i19 * 4 + slot_dest19] = destino19
			pesos[i19 * 4 + slot_dest19] += migra19
	# Onda 19: peso de bacia/tronco na perna/pe. O asset punha
	# ~12% de peso de bacia no pe (vertices do tenis ate 100%):
	# na saida do apoio o bico ficava com a bacia e desenhava
	# espigao branco no chao (captura marcha de perfil).
	# Abaixo do quadril, esse peso migra p/ quadril/joelho/
	# tornozelo do mesmo lado conforme a altura.
	for i20: int in nv:
		var p20: Vector3 = pos[i20]
		if p20.y > 0.72 or absf(p20.x) < 0.02:
			continue
		var lado20: int = 0 if p20.x < 0.0 else 1
		var destino20: int = (9 if lado20 == 0 else 12) \
			if p20.y > 0.62 else \
			(10 if lado20 == 0 else 13) if p20.y > 0.28 \
			else (11 if lado20 == 0 else 14)
		var migra20: float = 0.0
		for slot20: int in 4:
			if ossos[i20 * 4 + slot20] in [0, 1, 2] \
					and pesos[i20 * 4 + slot20] > 0.001:
				migra20 += pesos[i20 * 4 + slot20]
				pesos[i20 * 4 + slot20] = 0.0
		if migra20 <= 0.001:
			continue
		var slot_dest20: int = -1
		for slot2_20: int in 4:
			if ossos[i20 * 4 + slot2_20] == destino20:
				slot_dest20 = slot2_20
				break
		if slot_dest20 < 0:
			var menor20: float = 2.0
			for slot3_20: int in 4:
				if pesos[i20 * 4 + slot3_20] < menor20:
					menor20 = pesos[i20 * 4 + slot3_20]
					slot_dest20 = slot3_20
			ossos[i20 * 4 + slot_dest20] = destino20
		pesos[i20 * 4 + slot_dest20] += migra20
	# Onda 20: peso de DEDO em vertice de calca/calcado. A
	# regra da onda 17 era por distancia do pulso (>0,25 m),
	# mas em repouso a lateral da coxa fica a <0,25 m da mao:
	# 218 slots (M) / 618 (F) com ate 0,63 de peso de dedo
	# ficaram na calca. Levantar o braco ou flexionar o dedo
	# arrastava a coxa como folha/lamina (maos_idle e o
	# espigao da mao da Marquise nas capturas da onda 19).
	# Zona manda, nao distancia: calca/calcado nunca segue
	# dedo; o peso migra p/ quadril/joelho/tornozelo do lado
	# do dedo conforme a altura. Depois normaliza a soma de
	# cada vertice p/ 1 (migracoes antigas perdiam peso ao
	# substituir slot; vertice com soma 0,836 colapsava).
	for i_f20: int in nv:
		var zona_f20: int = int(round(cor[i_f20].r * 5.0))
		# Onda 34 (flap34): a regra da onda 20 so cobria zona
		# calca/calcado; vertice de pele/camisa do quadril com
		# peso de dedo/pulso ainda virava folha na coxa ao
		# levantar o braco (maos_idle/aceno onda 33). Abaixo da
		# cintura e perto do tronco, mao nao manda em nada.
		var quadril34: bool = pos[i_f20].y < 1.02 \
			and absf(pos[i_f20].x) < 0.22
		if zona_f20 not in [2, 4] and not quadril34:
			continue
		for slot_f20: int in 4:
			var b_f20: int = ossos[i_f20 * 4 + slot_f20]
			if (b_f20 < 15 and b_f20 not in [5, 8]) \
					or pesos[i_f20 * 4 + slot_f20] <= 0.001:
				continue
			if b_f20 in [5, 8] and not quadril34:
				continue
			var lado_f20: int = 0 if b_f20 == 5 \
				or (b_f20 >= 15 and b_f20 < 25) else 1
			var y_f20: float = pos[i_f20].y
			var destino_f20: int = (9 if lado_f20 == 0 else 12) \
				if y_f20 > 0.62 else \
				(10 if lado_f20 == 0 else 13) if y_f20 > 0.28 \
				else (11 if lado_f20 == 0 else 14)
			var slot_dest_f20: int = -1
			for slot2_f20: int in 4:
				if ossos[i_f20 * 4 + slot2_f20] == destino_f20:
					slot_dest_f20 = slot2_f20
					break
			if slot_dest_f20 >= 0:
				pesos[i_f20 * 4 + slot_dest_f20] += \
					pesos[i_f20 * 4 + slot_f20]
				pesos[i_f20 * 4 + slot_f20] = 0.0
			else:
				ossos[i_f20 * 4 + slot_f20] = destino_f20
	for i_n20: int in nv:
		var soma_n20: float = 0.0
		for slot_n20: int in 4:
			soma_n20 += pesos[i_n20 * 4 + slot_n20]
		if soma_n20 > 0.5 and absf(soma_n20 - 1.0) > 0.002:
			for slot_n20: int in 4:
				pesos[i_n20 * 4 + slot_n20] /= soma_n20
	# Maos grandes/espalmadas no print: encolhe palma/dedos p/ o
	# pulso pela dominancia de osso (dedo 0.86, palma 0.93). Ao
	# regenerar assets com o conversor novo (mao 0.86), zerar aqui
	# p/ nao encolher duas vezes — ver mint_converter.py.
	var juntas_m: Dictionary = modelo["juntas"]
	var feminino_mao: bool = _bool(op, "feminino", false) or id_malha in ["marquise", "vizinha"]
	# Onda 17: encolhimento uniforme afinava a mao junto com
	# o comprimento (dedo longo E fino no close do celular).
	# Agora encurta so no eixo cotovelo->pulso (comprimento
	# do dedo) e preserva a largura da palma/dedo.
	var encolhe_dedo: float = 0.74 if feminino_mao else 0.82  # onda35 mao35 (mao34): sem pa
	var encolhe_largura17: float = 0.85 if feminino_mao else 0.87  # onda35 mao35: palma estreita
	var encolhe_palma: float = 0.86 if feminino_mao else 0.90  # onda35 mao35
	for i: int in nv:
		var osso_dom: int = ossos[i * 4]
		if osso_dom >= 15:
			var pulso_nome: String = "pulso_e" if osso_dom < 25 else "pulso_d"
			var jp: Array = juntas_m[pulso_nome]
			var pulso := Vector3(float(jp[0]), float(jp[1]), float(jp[2]))
			var jc17: Array = juntas_m["cotovelo_e" if osso_dom < 25 else "cotovelo_d"]
			var eixo17: Vector3 = (pulso - Vector3(float(jc17[0]),
				float(jc17[1]), float(jc17[2]))).normalized()
			var d17: Vector3 = pos[i] - pulso
			# So vertice da mao de verdade: o asset tem vertice
			# longe (quadril) com osso de dedo no slot 0 e peso
			# ~0 — puxar esse vertice p/ o pulso desenhava a
			# nadadeira/espigao do quadril ate a mao (captura 17).
			if d17.length() < 0.20:
				var axial17: Vector3 = eixo17 * d17.dot(eixo17)
				pos[i] = pulso + axial17 * encolhe_dedo \
					+ (d17 - axial17) * encolhe_largura17
		elif osso_dom == 5 or osso_dom == 8:
			var jp2: Array = juntas_m["pulso_e" if osso_dom == 5 else "pulso_d"]
			var pulso2 := Vector3(float(jp2[0]), float(jp2[1]), float(jp2[2]))
			if pos[i].distance_to(pulso2) > 0.035 \
					and pos[i].distance_to(pulso2) < 0.20:
				pos[i] = pulso2 + (pos[i] - pulso2) * encolhe_palma
	pos = _morph(pos, op, par, escala)
	# Onda 35 (peito35): normal do asset (s8 quantizada, pre-
	# morph) facetava peito/ombro/pescoco no close (triangulos
	# verdes da Marquise, onda 34). Normal suave soldada por
	# posicao (vertices duplicados de costura compartilham),
	# misturada 85% com a do asset p/ nao apagar nariz/orelha.
	var acum_n35: Dictionary = {}
	for t35: int in idx.size() / 3:
		var a35: int = idx[t35 * 3]
		var b35: int = idx[t35 * 3 + 1]
		var c35: int = idx[t35 * 3 + 2]
		var fn35: Vector3 = (pos[b35] - pos[a35]) \
			.cross(pos[c35] - pos[a35])
		for iv35: int in [a35, b35, c35]:
			var chave35: Vector3 = pos[iv35].snapped(Vector3.ONE * 0.0004)
			acum_n35[chave35] = (acum_n35.get(chave35, Vector3.ZERO)
				as Vector3) + fn35
	for i35: int in nv:
		var suave35: Vector3 = acum_n35.get(
			pos[i35].snapped(Vector3.ONE * 0.0004), Vector3.ZERO) as Vector3
		if suave35.length() > 0.000001:
			# Winding do asset e invertido vs normal: inverte
			# global (por vertice preservava a oposicao da costura).
			suave35 = -suave35.normalized()
			nor[i35] = nor[i35].normalized().lerp(suave35, 0.85).normalized()
	# Tangentes p/ NORMAL_MAP (asset nao traz; calcula do UV, fica
	# no cache da malha). Sem isso o normal map nao tem base.
	var tang := PackedFloat32Array(); tang.resize(nv * 4)
	var acum_t := PackedVector3Array(); acum_t.resize(nv)
	var acum_b := PackedVector3Array(); acum_b.resize(nv)
	for t: int in idx.size() / 3:
		var i0: int = idx[t * 3]; var i1: int = idx[t * 3 + 1]; var i2: int = idx[t * 3 + 2]
		var e1: Vector3 = pos[i1] - pos[i0]
		var e2: Vector3 = pos[i2] - pos[i0]
		var d1: Vector2 = uv[i1] - uv[i0]
		var d2: Vector2 = uv[i2] - uv[i0]
		var det: float = d1.x * d2.y - d2.x * d1.y
		if absf(det) < 0.0000001:
			continue
		var r: float = 1.0 / det
		var tv: Vector3 = (e1 * d2.y - e2 * d1.y) * r
		var bv: Vector3 = (e2 * d1.x - e1 * d2.x) * r
		acum_t[i0] += tv; acum_t[i1] += tv; acum_t[i2] += tv
		acum_b[i0] += bv; acum_b[i1] += bv; acum_b[i2] += bv
	for i: int in nv:
		var nrm: Vector3 = nor[i].normalized()
		var tv2: Vector3 = acum_t[i] - nrm * nrm.dot(acum_t[i])
		if tv2.length() < 0.0001:
			tv2 = nrm.cross(Vector3.UP)
			if tv2.length() < 0.0001:
				tv2 = nrm.cross(Vector3.RIGHT)
		tv2 = tv2.normalized()
		var sinal: float = 1.0 if nrm.cross(tv2).dot(acum_b[i]) >= 0.0 else -1.0
		tang[i * 4] = tv2.x; tang[i * 4 + 1] = tv2.y
		tang[i * 4 + 2] = tv2.z; tang[i * 4 + 3] = sinal
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TANGENT] = tang
	arrays[Mesh.ARRAY_COLOR] = cor
	arrays[Mesh.ARRAY_BONES] = ossos
	arrays[Mesh.ARRAY_WEIGHTS] = pesos
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _cache_malhas.size() > 48:
		_cache_malhas.clear()
	_cache_malhas[chave] = mesh
	return mesh


static func _material(modelo: Dictionary, cores: Dictionary,
		sujeira: float, escala: float = 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = _SHADER
	mat.shader = sh
	var texs: Dictionary = modelo["_tex"]
	mat.set_shader_parameter("textura_difusa", texs["difusa"])
	mat.set_shader_parameter("textura_normal", texs["normal"])
	mat.set_shader_parameter("textura_orm", texs["orm"])
	mat.set_shader_parameter("cor_pele", cores["pele"])
	mat.set_shader_parameter("cor_camisa", cores["camisa"])
	mat.set_shader_parameter("cor_calca", cores["calca"])
	mat.set_shader_parameter("cor_cabelo", cores["cabelo"])
	mat.set_shader_parameter("cor_calcado", cores["calcado"])
	mat.set_shader_parameter("cor_barba", cores.get("barba", cores["cabelo"]))
	var base: Array = modelo["base_zonas"]
	for i: int in 5:
		var b: Array = base[i]
		mat.set_shader_parameter("base%d" % i,
			Vector3(float(b[0]), float(b[1]), float(b[2])))
	mat.set_shader_parameter("sujeira", sujeira)
	mat.set_shader_parameter("cor_cabelo_claro",
		cores.get("cabelo_claro", cores["cabelo"]))
	mat.set_shader_parameter("barba_forca", float(cores.get("barba_forca", 0.75)))
	mat.set_shader_parameter("barba_tipo", int(cores.get("barba_tipo", 0)))
	mat.set_shader_parameter("rubor", float(cores.get("rubor", 0.05)))
	mat.set_shader_parameter("idade_pele", float(cores.get("idade", 0.3)))
	mat.set_shader_parameter("escala_corpo", escala)
	mat.set_shader_parameter("gola_tipo", int(cores.get("gola_tipo", 0)))
	return mat


static func _mat_cor(cor: Color, rugosidade: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = 0.0
	return m


static func _peca(pai: Node3D, nome: String, mesh: Mesh, material: Material,
		pos: Vector3, escala_peca: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = escala_peca
	mi.rotation = rot
	pai.add_child(mi)
	return mi


static func _esfera(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s


static func _caixa(tam: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	return b


## Calota de cabelo com volume/forma (print 23:45: capacete preto).
## Superficie parametrica sobre o cranio: linha do cabelo varia por
## direcao (franja irregular na frente, laterais curtas acima da
## orelha, nuca mais baixa), deslocamento senoidal = cachos/ondas e
## cor por vertice com mechas claras nos picos (referencia do
## Marley). Nao e esfera: acompanha a forma da cabeca.
static func _cabelo_cap(anexo: Node3D, estilo: String, id: String,
		cabelo: Color, s: float) -> void:
	if estilo == "careca":
		return
	var volume: float = 1.0
	match estilo:
		"curto": volume = 0.55
		"grisalho": volume = 0.45
		"comprido": volume = 0.85
		"coque": volume = 0.6
		"social": volume = 1.0
		"cacheado": volume = 1.08  # onda27: sem capacete dentado
	if id == "marley":
		volume = 1.0  # ondulado com volume da referencia, nao capacete
	var centro := Vector3(0, 1.758, 0.008)  # onda30 cabelo30: centro do cranio medido (topo 1,903)
	# Onda 21: raios +3mm e borda sem recolher 15mm — a borda
	# recolhida expunha a fronteira de zona cabelo/pele da
	# malha em triangulos claros nas temporas/nuca (rosto_*
	# onda 20). A calota agora cobre a fronteira.
	var raios := Vector3(0.107, 0.130, 0.124) \
		+ Vector3.ONE * (0.002 + 0.004 * volume)  # onda30 cabelo30: cobre topo/testa da malha
	# 24h: uma forma escura, mecha sutil. O destaque claro + fade
	# de borda desenhavam a faixa bicolor dos prints.
	var destaque: Color = cabelo.lerp(Color(0.40, 0.29, 0.18), 0.16)
	var forca_mecha: float = 0.08
	if id == "marley":
		forca_mecha = 0.04  # onda33 cabelo33 (cabelo31): mecha le
	elif id == "marquise":
		forca_mecha = 0.04  # onda33 cabelo33
	elif id == "josias":
		destaque = cabelo.darkened(0.06)  # onda33 cabelo33: sem mancha clara no grisalho
		forca_mecha = 0.01
	# Onda 20: malha mais fina (80x22) — a borda frontal
	# 64x14 desenhava dente de serra na testa no close.
	var seg: int = 128  # onda35 cabelo35: anel fino, sem banda
	var aneis: int = 40  # onda35 cabelo35 (era 96x26)
	var freq_cacho: float = 8.0 if estilo == "cacheado" or id == "marley" else 7.0  # onda27
	var verts := PackedVector3Array()
	var cores := PackedColorArray()
	for anel: int in aneis + 1:
		var t: float = float(anel) / float(aneis)
		for j: int in seg + 1:
			var phi: float = float(j) / float(seg) * TAU
			var dirx: float = sin(phi)
			var dirz: float = cos(phi)  # phi 0 = frente (+z)
			# Onda 28 (cabelo28): linha frontal desce ~4mm (testa
			# enorme sob capacete alto, rosto_* onda 27).
			# onda31 cabelo31: borda frontal desce (testa menos alta)
			var alpha_max: float = 1.36 - 0.18 * maxf(dirz, 0.0) \
				+ 0.36 * maxf(-dirz, 0.0)  # onda30 cabelo30: borda na linha do cabelo
			# Onda 30: linha frontal ondula (franja reta da
			# Marquise lia corte de tigela, rosto_marquise 29).
			# onda31 cabelo31: franja ondula, sem tigela
			alpha_max += (0.060 if estilo == "comprido" else 0.024) \
				* sin(phi * 5.0 + 0.6) * pow(maxf(dirz, 0.0), 2.0)  # onda30 cabelo30
			if estilo == "grisalho":
				alpha_max -= 0.19 * maxf(dirz, 0.0)  # onda33 cabelo33: grisalho desce sem expor zona
			if id == "marquise":
				alpha_max += 0.085 * maxf(dirz, 0.0)  # onda29 cabelo29: franja desce, sem testa de capacete
				# Onda 34 (cabelo34): repartido no centro sobe a
				# franja no meio e desce dos lados (sem tigela).
				alpha_max -= 0.055 * pow(maxf(dirz, 0.0), 3.0) \
					* (1.0 - smoothstep(0.0, 0.35, absf(dirx)))
			# Onda 24b: cobre a tempora (losango escuro de
			# zona no perfil do Marley, captura onda 24).
			alpha_max += 0.26 * absf(dirx) * maxf(dirz, 0.0)  # onda34 cabelo34: cobre a tempora
			# Onda 33 (cabelo33): borda frontal desce (testa alta/
			# capacete nas capturas 31); comprido ja desce.
			alpha_max += (0.0 if estilo == "comprido" else 0.045) \
				* maxf(dirz, 0.0)  # onda33 cabelo33
			# 341) Repartido assimetrico: a linha frontal sobe de
			# um lado e o volume cai p/ o outro (cabelo penteado
			# p/ um lado, nao capacete simetrico).
			var repart500: float = 0.0
			match id:
				"marley": repart500 = -0.55
				"amaric": repart500 = 0.35
				"marquise": repart500 = 0.65
				"kaick": repart500 = -0.30
				"josias": repart500 = 0.45
			alpha_max -= repart500 * dirx * maxf(dirz, 0.0) * 0.085
			# Entradas nas temporas (50B): linha frontal recua nos
			# cantos em vez de arco perfeito de capacete.
			if id in ["marley", "amaric", "josias", "kaick"]:
				alpha_max -= 0.045 * maxf(dirz, 0.0) * smoothstep(0.25, 1.0, dirx * dirx)  # onda34 cabelo34: entrada contida
			# Onda 35 (cabelo35/testa35): borda frontal desce
			# mais um passo (testa alta) e quebra o arco perfeito
			# do elipsoide com irregularidade fina por direcao
			# (capacete no close, onda 34). Comprido ja desce.
			if estilo != "comprido":
				alpha_max += 0.035 * pow(maxf(dirz, 0.0), 2.0)
			alpha_max += (0.045 * sin(phi * 9.0 + 1.3)
				+ 0.024 * sin(phi * 17.0 + 0.4)) \
				* pow(maxf(dirz, 0.0), 2.0)
			# Nuca afunilada: centro desce, laterais sobem (sem
			# terminar em faixa reta atras da orelha).
			alpha_max += 0.10 * maxf(-dirz, 0.0) * (1.0 - absf(dirx)) \
				- 0.07 * maxf(-dirz, 0.0) * absf(dirx)
			# Franja irregular suave: a amplitude antiga (0.022 em
			# 5 ondas/48 seg) desenhava dente de serra na testa.
			var franja: float = (0.00045 if estilo in ["grisalho", "curto", "cacheado"] else 0.0011) * sin(phi * 3.0 + 1.3) \
				* smoothstep(0.75, 1.0, t) * maxf(dirz, 0.0)  # onda23: faixa ondulada do Josias
			if estilo in ["social", "cacheado"]:
				# Recorte fino irregular da linha frontal (fio solto,
				# amplitude contida p/ nao virar dente de serra).
				franja += 0.00008 * sin(phi * 7.0 + 0.7) \
					* smoothstep(0.80, 1.0, t) * maxf(dirz, 0.0)
			var alpha: float = t * alpha_max + franja
			var pos := centro + Vector3(sin(alpha) * dirx * raios.x,
				cos(alpha) * raios.y, sin(alpha) * dirz * raios.z)
			var cacho: float = 0.5 * sin(phi * freq_cacho + alpha * 9.0) \
				+ 0.5 * sin(phi * (freq_cacho + 6.0) - alpha * 5.0 + 2.0)
			var normal_aprox: Vector3 = (pos - centro).normalized()
			# Borda recolhe p/ a cabeca (fundindo na linha do cabelo
			# em vez de terminar em degrau serrilhado na nuca/testa).
			var recolhe: float = smoothstep(0.84, 1.0, t) * 0.013  # onda35 cabelo35 (cabelo34): borda encosta, sem aro
			pos.x += repart500 * 0.004 * t * maxf(dirz, 0.0)
			# Onda 28 (cabelo28): cacho some antes da borda (a
			# borda ondulada lia babado/recorte, rosto_kaick 27).
			pos += normal_aprox * ((0.0015 + 0.0045 * volume) * cacho * t
				* (0.0 if estilo == "grisalho" else 0.7 if estilo == "comprido" else 1.0)  # onda34 cabelo34 (cabelo33): grisalho sem anel
				* (1.0 - smoothstep(0.55, 0.92, t)) - recolhe)  # onda28 cabelo28
			# Onda 30 (cabelo30): a testa da malha e vertical
			# (z 0,105-0,117 entre y 1,80-1,86) e o elipsoide
			# recua: sem o avanco frontal a malha atravessa a
			# calota. Avanco maximo no meio do arco, zero na
			# borda e no topo (sem aba de capacete).
			pos.z += (0.014 if estilo in ["comprido", "grisalho"] else 0.016) * pow(maxf(dirz, 0.0), 3.0) \
				* sin(PI * clampf(t, 0.0, 1.0))  # onda33 cabelo33: sem aba
			pos.x += signf(dirx) * 0.004 * pow(absf(dirx), 3.0) \
				* sin(PI * clampf(t, 0.0, 1.0))
			verts.append(pos * s - Vector3(0, 1.54 * s, 0.01 * s))
			var mecha: float = clampf(cacho * 0.5 + 0.5, 0.0, 1.0)
			var cor_v: Color = cabelo.lerp(destaque,
				mecha * mecha * forca_mecha * t * (1.0 - smoothstep(0.78, 1.0, t)))
			if estilo == "grisalho":
				cor_v = cabelo  # onda33 cabelo33: grisalho uniforme, sem aneis/blob
			# Raiz/borda um tom acima do preto puro p/ ler fio na luz.
			cor_v = cor_v.lerp(destaque, 0.06 * (1.0 - t))
			# 24h: borda escurece p/ a linha do cabelo (fade claro
			# antigo = faixa bege ao redor da cabeca nos prints).
			# Onda 24 (cap24): borda sem faixa — grisalho
			# escurece p/ fundir, curto nao vira faixa preta.
			var borda24: float = 0.10 if estilo == "grisalho" \
					else 0.04 if estilo == "curto" else 0.07  # onda29 cabelo29: sem faixa
			cor_v = cor_v.lerp(cabelo.lightened(0.03),  # onda29 cabelo29: borda funde
					smoothstep(0.80, 1.0, t) * borda24)
			# Onda 35 (cabelo35): fio segue a direcao do
			# penteado (phi manda, alpha so torce um fio) — o
			# termo alpha*11 da onda 34 desenhava bandas
			# concentricas/aneis no grisalho e listra no resto.
			var fio34: float = 0.5 + 0.5 * sin(phi * 44.0
				+ alpha * (1.5 if estilo == "grisalho" else 4.0)
				+ sin(phi * 13.0) * 1.6
				+ sin(phi * 5.0 + alpha * 2.0) * 1.2)
			var forca_fio34: float = 0.45 + 0.55 * t
			if estilo == "grisalho":
				cor_v = cabelo.lerp(cabelo.darkened(0.20),
					fio34 * 0.42 * forca_fio34)
			else:
				cor_v = cor_v.lerp(destaque, fio34 * 0.44
					* forca_fio34
					* (1.0 - smoothstep(0.85, 1.0, t)))
				cor_v = cor_v.lerp(cabelo.darkened(0.30),
					(1.0 - fio34) * 0.32 * forca_fio34
					* (1.0 - smoothstep(0.85, 1.0, t)))
			cores.append(cor_v)
	var idx := PackedInt32Array()
	for anel: int in aneis:
		for j: int in seg:
			var a: int = anel * (seg + 1) + j
			var b: int = a + seg + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in idx:
		st.set_color(cores[i])
		st.add_vertex(verts[i])
	st.index()  # onda33 cabelo33: solda vertices, normal suave (sem faceta/anel)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.97 if estilo in ["grisalho", "curto"] else 0.93  # onda33 cabelo33 (cabelo31): sem mancha de brilho
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED  # onda31 cabelo31: sem mancha de brilho
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "CabeloCap"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # onda25b
	mi.mesh = st.commit()
	mi.material_override = mat
	anexo.add_child(mi)


## Pecas de identidade presas a cabeca: sobrancelhas (expressao),
## olhos com palpebra (piscar), boca com labios/linha (fala),
## cavanhaque/barba, cabelo (franja/comprido/coque/cacheado), oculos.
## Onda 3 (24h): pecas recuadas/achatadas e ancoradas no morph
## (wx0/wz0) — sobrancelha, palpebras, cilios, labios, costeleta,
## cabelo comprido/coque e oculos (ponte no landmark do olho,
## haste terminando na orelha). Nenhuma peca solta nova.
## Onda 4 (24h): pecas recuadas mais um passo (palpebras/
## cilios/fio/labios/linha/costeleta/cabelo/coque/oculos)
## p/ nao lerem bit solto no perfil; sem peca nova.
## Onda 5 (24h): recuo final contido (0,4-0,8mm e escala z
## menor) nas mesmas pecas; sem peca nova nem enterrada.
## Onda 9 (24h): ancoragem fina do olho (globo/iris/pupila/
## brilho recuados e achatados), palpebras/cilios/labios/
## linha mais um passo contido, lente/haste dos oculos,
## costeleta, cabelo comprido/coque, gola, colar e unha
## junto ao corpo; sem peca nova nem enterrada.
## Onda 10 (24h): ancoragem fina mais um passo contido
## (0,4mm e escala z menor) nas mesmas pecas do olho/
## sobrancelha/labios/costeleta/cabelo/oculos/gola/colar/
## unha; sem peca nova nem enterrada.
## Onda 11 (24h): ancoragem fina mais um passo contido
## (0,3mm e escala z menor) nas mesmas pecas; sem peca
## nova nem enterrada (leitura do rosto preservada).
## Onda 12 (24h): ancoragem fina mais um passo contido
## (0,2mm e escala z menor) nas mesmas pecas; sem peca
## nova nem enterrada (leitura do rosto preservada).
## Onda 13 (24h): ancoragem fina mais um passo contido
## (0,1mm e escala z menor) nas mesmas pecas; sem peca
## nova nem enterrada (leitura do rosto preservada).
## Onda 14 (24h): ancoragem fina mais um passo contido
## (0,05mm e escala z menor) nas mesmas pecas; sem peca
## nova nem enterrada (leitura do rosto preservada).
static func _rosto(anexo: Node3D, modelo: Dictionary, op: Dictionary,
		par: Dictionary, cores: Dictionary, escala: float,
		lod: String) -> Dictionary:
	var lm: Dictionary = modelo["landmarks"]
	var id: String = str(op.get("identidade", ""))
	var estilo: String = str(op.get("estilo_cabelo", "social"))
	# Cabelo do elenco e identidade, nao opcao solta: Marquise
	# comprido, Josias grisalho, Kaick cacheado, Amaric curto.
	match id:
		"marley": estilo = "social"
		"amaric": estilo = "curto"
		"marquise": estilo = "comprido"
		"josias": estilo = "grisalho"
		"kaick": estilo = "cacheado"
		"vizinha": estilo = "coque"
	var detalhe: bool = lod in ["perto", "medio"]
	# Onda 21: o landmark z foi copiado entre os assets, mas a
	# superficie nao: olho M z=0,104 / F z=0,089, sobrancelha
	# M 0,109-0,118 / F 0,070-0,086, boca M 0,116 / F 0,095
	# (projecao dos triangulos do asset). Com um z so, as pecas
	# enterravam no masculino (olho/sobrancelha/labio somem) e
	# flutuavam no feminino (sobrancelha 21-31mm a frente da
	# testa). Deslocamento por sexo medido, nao chute.
	var feminino21: bool = str(modelo.get("sexo", "m")) == "f"
	var dz_olho21: float = -0.0064 if feminino21 else 0.0036
	var dz_palpebra21: float = -0.0055 if feminino21 else 0.0048
	var dz_sob21: float = -0.0184 if feminino21 else 0.0080  # onda27: fio F na superficie medida
	var dz_boca21: float = -0.0008 if feminino21 else 0.0078  # onda34 boca34 (boca30): labio inteiro emerge, sem pontas
	var dz_linha21: float = -0.0028 if feminino21 else 0.0051  # onda35 boca35 (boca33): linha emerge da malha
	# Pecas acompanham o morph (largura/volume): sem isto flutuavam
	# fora da cabeca no perfil e enterravam no robusto (print 00:53).
	var larg_r0: float = clampf(_num(op, "largura", 1.0), 0.7, 1.45)
	var vol_r0: float = clampf(_num(op, "volume", larg_r0), 0.7, 1.5)
	var wx0: float = larg_r0 * (0.86 + 0.14 * vol_r0)
	var wz0: float = lerpf(1.0, wx0, 0.72)
	var pele: Color = cores["pele"]
	var cabelo: Color = cores["cabelo"]
	var mat_cabelo: Material = _mat_cor(cabelo, 0.88)
	var mat_pele: Material = _mat_cor(pele, 0.62)
	var s: float = escala
	var olhos: Array = []
	for lado: int in 2:
		var suf: String = "e" if lado == 0 else "d"
		var nome: String = "OlhoE" if lado == 0 else "OlhoD"
		var olho := Node3D.new()
		olho.name = nome
		var p: Array = lm["olho_" + suf]
		# Origem no centro do globo ocular (18mm atras do landmark):
		# personagem.gd gira este no p/ o olhar, e a iris a ~14mm do
		# pivo desloca de verdade na sacada (antes: 1,3mm, invisivel).
		olho.position = Vector3(float(p[0]) * float(par["olho_dist"]) * wx0,
			float(p[1]), (float(p[2]) - 0.028) * wz0) * s \
			- Vector3(0, 1.54 * s, 0.01 * s)
		anexo.add_child(olho)
		olhos.append(olho)
		if detalhe:
			# Olho completo e discreto: branco, iris por personagem,
			# pupila, brilho (catchlight), palpebra + cilios + dobra
			# (pecas que personagem.gd anima no piscar). Sub-no Forma
			# carrega o olho levemente caido do Marley sem brigar com
			# a rotacao do olhar. Pecas recuadas p/ nao flutuar no
			# perfil (bits soltos no rosto do Josias, print 23:45).
			var forma := Node3D.new()
			forma.name = "Forma"
			var sinal_lado: float = -1.0 if lado == 0 else 1.0
			forma.rotation.z = -sinal_lado * float(par["olho_caido"]) * 0.09
			# Onda 20: pecas do olho na superficie da malha
			# (z do olho ~0,104 no asset M). Antes a frente
			# da iris ficava em 0,095, 8,6 mm ENTERRADA:
			# so o topo aparecia e o olho lia palido/fechado
			# (limite registrado na onda 19). +8 mm em forma,
			# palpebra, cilios e inferior, sem flutuar.
			# Onda 24: supercilio do morph enterrava o globo
			# do Amaric (olho fechado/palido na captura 23).
			var avanco24: float = 0.0060 if id == "amaric" \
					else 0.0010 if id == "josias" else 0.0
			forma.position = Vector3(0, 0, (0.021 + dz_olho21 + avanco24) * s)
			olho.add_child(forma)
			var cor_iris: Color = cores.get("iris", Color(0.24, 0.15, 0.09))
			var inclinacao200: float = -sinal_lado * float(par["olho_caido"]) * 0.09
			# Onda 20: iris/pupila centradas no globo. Antes
			# ficavam 3,8 mm acima do centro, com o topo da
			# iris fora do branco (0,0102 > 0,0065) e os
			# cilios atravessando o centro da iris — um olho
			# lia ponto, o outro esfera (rosto_marley 19).
			_peca(forma, "Globo", _esfera(0.0095 * s),
				_mat_cor(Color(0.55, 0.53, 0.50), 0.42),  # onda33 olho33: branco quente contido
				Vector3(0, 0, 0.00055 * s), Vector3(1.098, 0.698, 0.24))  # onda33 olho33 (olho31): globo assentado
			_peca(forma, "Iris", _esfera((0.0059 if id == "josias" else 0.00625) * s),  # onda25b
				_mat_cor(cor_iris, 0.25),
				Vector3(0, 0.0003 * s, 0.00335 * s), Vector3(1.10, 1.08, 0.355))  # onda34 olho34: iris larga, sem ponto
			_peca(forma, "Pupila" + suf.to_upper(), _esfera(0.0018 * s),  # onda30 olho30: sem ponto preto
				_mat_cor(Color(0.02, 0.02, 0.02), 0.2),
				Vector3(0, 0.0003 * s, 0.00555 * s), Vector3(1.0, 1.0, 0.285))
			var mat_brilho := StandardMaterial3D.new()
			mat_brilho.albedo_color = Color(1, 1, 1)
			mat_brilho.emission_enabled = true
			mat_brilho.emission = Color(1, 1, 1)
			mat_brilho.emission_energy_multiplier = 0.55  # onda26
			mat_brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_peca(forma, "Brilho", _esfera(0.0009 * s), mat_brilho,  # onda26
				Vector3(-0.0022 * s, 0.0036 * s, 0.00675 * s), Vector3.ONE)
			var inclinacao: float = -sinal_lado * float(par["olho_caido"]) * 0.09
			# Onda 19: palpebra/cilios a FRENTE da iris
			# (z antigo punha as pecas atras do globo: olho
			# lia ponto verde/preto solto, piscar invisivel).
			_peca(olho, "Palpebra", _esfera(0.013 * s), mat_pele,
				Vector3(0, 0.0124 * s, (0.0235 + dz_palpebra21 + avanco24 * 0.7) * s),  # onda33 olho33: palpebra abre
				Vector3(1.18, 0.10, 0.11),  # onda33 olho33: palpebra fina
				Vector3(0, 0, inclinacao))
			# Cilios: linha escura fina na borda da palpebra (leitura
			# do olho no close, sem virar barra preta).
			_peca(olho, "Cilios", _esfera(0.0105 * s),
				_mat_cor(Color(0.10, 0.075, 0.055), 0.7),  # onda27: cilio escuro proprio
				Vector3(0, 0.0068 * s, (0.0265 + dz_palpebra21 + avanco24 * 0.7) * s), Vector3(0.98, 0.042, 0.073),  # onda33 olho33: cilio fino
				Vector3(0, 0, inclinacao))
			# Palpebra inferior + caruncula do canto interno (50B):
			# olho sem borda de baixo lia esfera colada no rosto.
			_peca(olho, "PalpebraInferior" + suf.to_upper(),
				_esfera(0.011 * s), _mat_cor(pele.darkened(0.08), 0.62),  # onda27
				Vector3(0, -0.0060 * s, (0.0255 + dz_palpebra21) * s), Vector3(0.96, 0.09, 0.073),  # onda26: cobre a base
				Vector3(0, 0, inclinacao))
		# Sobrancelha grossa/fina por identidade (expressao move o no).
		var sob := Node3D.new()
		sob.name = "SobrancelhaE" if lado == 0 else "SobrancelhaD"
		var ps: Array = lm["sobrancelha_" + suf]
		sob.position = Vector3(float(ps[0]) * wx0, float(ps[1]), (float(ps[2]) + 0.002) * wz0) * s \
			- Vector3(0, 1.54 * s, 0.01 * s)
		# Assimetria natural: uma sobrancelha 1-2mm mais alta.
		sob.position.y += float(par["assim"]) \
			* (1.0 if lado == 0 else -0.6) * 0.0016 * s
		# Onda 24: landmark 30mm acima do olho lia arco
		# flutuante na testa; desce p/ ~21mm do centro.
		sob.position.y -= (0.0075 if feminino21 else 0.0145) * s  # onda35 sobrancelha35: fio F cobre o arco fantasma
		anexo.add_child(sob)
		var grossa: float = float(par["sobrancelha"])
		# Onda 23: supercilio do morph enterrava o fio do
		# Amaric (pontinhos na captura); avanca so quem some.
		var sobr_z23: float = 0.004 if id == "amaric" \
			else 0.002 if id == "josias" else 0.0
		# Sobrancelha em 3 segmentos com taper (grossa dentro, fina
		# na ponta) e arco por personagem: Marley reta e grossa,
		# Marquise arqueada, Josias grisalha. A escala antiga
		# (0.20) lia como traco fino mesmo com grossa=1.45.
		var arco: float = 0.0012
		if id == "marquise":
			arco = 0.0008  # onda27: fio unico, sem barra dupla
		elif id == "marley":
			arco = 0.0006
		var mat_sobr: Material = _mat_cor(
			cores.get("sobrancelha_cor", cabelo), 0.85)
		for seg: int in 3:
			var t_seg: float = float(seg - 1)  # -1 dentro, +1 ponta
			var sinal_seg: float = -1.0 if lado == 0 else 1.0
			# Onda 25: ponta da sobrancelha presente (taper 0,45 -> 0,38).
			var taper: float = 1.0 - 0.48 * maxf(t_seg, 0.0) \
				- 0.20 * maxf(-t_seg, 0.0)  # onda26: ponta/cabeca afinam
			_peca(sob, "Fio%d" % seg, _esfera(0.0085 * s), mat_sobr,
				Vector3(sinal_seg * t_seg * 0.0073 * s,  # onda27: sobrancelha curta
					(arco * (1.0 - absf(t_seg)) - maxf(t_seg, 0.0) * 0.0012) * s,  # onda27
					# Onda 21: fio sobre a testa nos dois sexos
					# (M enterrado, F flutuando), com o segmento
					# interno mais a frente (glabella) e a ponta
					# recuando com a curvatura da testa.
					((-0.0045 if feminino21 else -0.0033) + dz_sob21 + sobr_z23
						- t_seg * (-0.0010 if feminino21 else 0.0022)
						+ (absf(t_seg) * 0.0046 if feminino21 else 0.0)) * s),  # onda27: fio F continuo
				# Retomada: fio fino (z 0,16) lia so pontinhos
				# escuros na testa; volume real de sobrancelha.
				Vector3(1.60 - 0.30 * maxf(t_seg, 0.0),  # onda27
					(0.24 if feminino21 else 0.28 if id in ["amaric", "josias"] else 0.215) * grossa * taper,  # onda34 sobrancelha34: presente sem barra
					0.44 if feminino21 else 0.34),  # onda25c: volume F
				# Frente 200: fio deita na direcao do crescimento
				# (cabeca vertical, corpo inclinado, cauda fina).
				Vector3(0, sinal_seg * t_seg * 0.22,  # onda23
					sinal_seg * (-t_seg * 0.12 - 0.10 - 0.16 * maxf(-t_seg, 0.0))))
	# Boca: labios + linha escura que abre na fala.
	var boca := Node3D.new()
	boca.name = "Boca"
	var pb: Array = lm["boca"]
	# Onda 35 (boca35): centro sobe p/ a protrusao dos labios
	# da malha (y ~1,655); abaixo dela so a borda inferior das
	# pecas emergia (risquinho sob o queixo da Marquise).
	boca.position = Vector3(float(pb[0]) * wx0,
		float(pb[1]) + (0.0125 if feminino21 else 0.0105),
		(float(pb[2]) + 0.003) * wz0) * s \
		- Vector3(0, 1.54 * s, 0.01 * s)
	anexo.add_child(boca)
	if detalhe:
		# Labios como pecas nomeadas (personagem.gd abre a fala por
		# LabioSuperior/Inferior/LinhaBoca; sem elas so a linha
		# mexia). Cheios no Marley/Marquise, finos no Josias,
		# cor por personagem, colados na superficie (z recuado).
		var cheio: float = clampf(float(par["labio"]), 0.0, 1.0)
		var dz_labio25: float = lerpf(0.0023, 0.0011, cheio) \
			if not feminino21 else 0.0012  # onda26: centro do labio emerge
		var larg_boca: float = float(par["boca_larg"])
		var mat_labio: Material = _mat_cor(
			cores.get("labio", pele.lerp(Color(0.58, 0.33, 0.30), 0.55)), 0.55)
		_peca(boca, "LabioSuperior", _esfera(0.010 * s), mat_labio,
			Vector3(0, 0.0029 * s, (-0.00615 + dz_boca21 + dz_labio25) * s),  # onda28 boca28: labio assentado
			Vector3((1.40 if feminino21 else 1.28) * larg_boca, 0.25 + 0.17 * cheio + (0.17 if feminino21 else 0.0), 0.16))  # onda35 boca35 (boca34): labio F emerge
		_peca(boca, "LabioInferior", _esfera(0.010 * s), mat_labio,
			Vector3(0, -0.0004 * s, (-0.0070 + dz_boca21 + dz_labio25) * s),  # onda30 boca30: sem pontos sob a boca
			Vector3((1.44 if feminino21 else 1.32) * larg_boca, 0.26 + 0.18 * cheio + (0.17 if feminino21 else 0.0), 0.17))  # onda35 boca35 (boca34): labio largo
		var mat_boca := ShaderMaterial.new()
		var sh_boca := Shader.new()
		sh_boca.code = _SHADER_BOCA
		mat_boca.shader = sh_boca
		_peca(boca, "LinhaBoca", _esfera(0.010 * s), mat_boca,
			Vector3(0, -0.0002 * s, (-0.00385 + dz_linha21 + dz_labio25 * 0.7) * s),  # onda28 boca28
			Vector3(1.30 * larg_boca, 0.075 if feminino21 else 0.056, 0.11))  # onda35 boca35 (boca34): linha F presente
	if detalhe:
		# Porte (largura/volume) escala a malha no morph; as pecas
		# laterais acompanham o mesmo fator, senao flutuam no magro
		# (Josias) e enterram no robusto (Amaric).
		var largura_r: float = clampf(_num(op, "largura", 1.0), 0.7, 1.45)
		var volume_r: float = clampf(_num(op, "volume", largura_r), 0.7, 1.5)
		var wx_r: float = largura_r * (0.86 + 0.14 * volume_r)
		var wz_r: float = lerpf(1.0, wx_r, 0.72)
		# Orelha com relevo (50B): helice (anel), concha interna em
		# sombra e lobulo — a orelha da malha lia mancha lisa no
		# perfil. Pecas meio enterradas na superficie da orelha.
		# 24h: helice/concha/lobulo/pomo removidos (anel flutuando
		# na bochecha no perfil). A orelha da malha basta.
		var feminino_r: bool = _bool(op, "feminino", false) \
			or id in ["marquise", "vizinha"]
		for lado_or: int in 2:
			var sinal_or: float = -1.0 if lado_or == 0 else 1.0
			var suf_or: String = "E" if lado_or == 0 else "D"
			# Costeleta: faixa fina e recuada na frente da orelha.
			if not feminino_r and estilo != "careca":
				# 342) Comprimento da costeleta por identidade:
				# Amaric longa ligando na barba, Marley curta.
				var cost_comp500: float = 1.30
				match id:
					"amaric": cost_comp500 = 1.75
					"marley": cost_comp500 = 1.05
					"josias": cost_comp500 = 0.95  # onda34 costeleta34: curta, sem palito
					"kaick": cost_comp500 = 1.50
				var mat_cost: Material = _mat_cor(
					(cores.get("barba", cabelo) if id in ["amaric", "josias"]
					else cabelo).lerp(cores.get("cabelo_claro", cabelo), 0.28), 0.88)  # onda30: sem palito claro
				_peca(anexo, "Costeleta" + suf_or, _esfera(0.009 * s),
					mat_cost,
					# Onda 21: x 0,0545 morava DENTRO da cabeca
					# (lateral x 0,092-0,103); costeleta na
					# superficie, a frente da orelha.
					# Retomada: escala 0,083 lia risco vertical
					# solto na bochecha (perfil); faixa com
					# largura frente-tras na superficie.
					# Onda 22: z recuado p/ frente da orelha e
					# faixa mais larga (lia risco preto solto
					# ao lado do rosto na frente, onda 21).
					Vector3(sinal_or * 0.084 * float(par["orelha"]) * wx_r
						* (0.92 if id == "josias" else 1.0),  # onda34 costeleta34: assentada
						1.713 - (cost_comp500 - 1.30) * 0.010, -0.006 * wz_r) * s  # onda29: recuada p/ a orelha
					- Vector3(0, 1.54 * s, 0.01 * s),
					Vector3(0.15, cost_comp500 * 0.98, 0.50),  # onda30: faixa assentada
					Vector3(0.06, sinal_or * 0.15, 0))
	# Cabelo: o Mint ja traz cabelo texturizado; a camada extra da
	# identidade (franja ondulada, comprido, coque, cacheado).
	if detalhe:
		_cabelo_cap(anexo, estilo, id, cabelo, s)
		match estilo:
			"comprido":
				# Marquise: ondulado castanho descendo pelas costas e
				# laterais da frente dos ombros, com gradiente p/ as
				# pontas claras. Mechas achatadas e sobrepostas (a
				# coluna de esferas lia como massa/salsicha).
				var claro_l: Color = cores.get("cabelo_claro", cabelo)
				for i: int in 7:
					var t: float = float(i) / 6.0
					var mat_mecha: Material = _mat_cor(
						cabelo.lerp(claro_l, 0.02 + 0.10 * t), 0.8)  # onda34 cabelo34: costas sem clarear
					_peca(anexo, "CabeloLongo%d" % i, _esfera(0.056 * s),
						mat_mecha,
						# Onda 21: z -0,080 era dentro da nuca
						# (z -0,125); mecha atras da cabeca/costas.
							Vector3(sin(t * 6.0) * 0.014, 1.75 - t * 0.50,
							(-0.112 - t * 0.030) * wz0) * s
						- Vector3(0, 1.54 * s, 0.01 * s),
						Vector3(1.10 - 0.35 * t, 1.32 - 0.28 * t, 0.36 - 0.10 * t))  # onda25
				for lado_c: int in 2:
					# Onda 21: x 0,0735 era dentro da bochecha
					# (lateral F x 0,105-0,115): a pele vazava
					# por fora da mecha (perfil_marquise 20).
					var sx: float = (-0.104 if lado_c == 0 else 0.104) * wx0  # onda28 cabelo28: fora da bochecha
					for j: int in 4:  # onda22: 3 pecas deixavam a ponta solta
						var tj: float = float(j) / 3.0
						# 343) Pontas afinam e ondulam mais embaixo
						# (mecha viva, nao coluna uniforme).
						_peca(anexo, "CabeloLado%d_%d" % [lado_c, j],
							_esfera(0.046 * s),
							_mat_cor(cabelo.lerp(claro_l, 0.02 + 0.10 * tj), 0.8),  # onda34 cabelo34
							# Onda 22: mecha larga e mais a frente
							# (aba de pele vazava dos lados e a
							# ponta lia salsicha no pescoco).
							Vector3(sx + sin(tj * 6.5 + float(lado_c) * 1.7) * (0.006 + 0.010 * tj),
								1.70 - tj * 0.19, (-0.074 + tj * 0.004) * wz0) * s  # onda34 cabelo34 (cabelo30): folha junto a bochecha
							- Vector3(0, 1.54 * s, 0.01 * s),
							Vector3(0.57 - 0.36 * tj, 1.25 - 0.60 * tj, 0.27 - 0.13 * tj))  # onda34 cabelo34: folha presente sem protetor
			"coque":
				_peca(anexo, "Coque", _esfera(0.048 * s),
					_mat_cor(cabelo.lerp(
						cores.get("cabelo_claro", cabelo), 0.18), 0.82),
					Vector3(0, 1.842, -0.05355 * wz0) * s - Vector3(0, 1.54 * s, 0.01 * s),
					Vector3(0.93, 0.84, 0.655))
	# Oculos do Kaick.
	if detalhe and (_bool(op, "oculos", false) or id == "kaick"):
		var mat_aro: Material = _mat_cor(Color(0.20, 0.18, 0.17), 0.42)  # onda28: aro nao domina
		for lado_o: int in 2:
			var suf_o: String = "e" if lado_o == 0 else "d"
			var po: Array = lm["olho_" + suf_o]
			# Onda 21: aro em z 0,1045 enterrava na testa/
			# bochecha (superficie 0,107-0,111 no topo/base
			# do aro): so o arco de baixo aparecia. +8mm e
			# aro menor (24,5 -> 21mm de raio externo).
			var centro := Vector3(float(po[0]) * wx0, float(po[1]) - 0.002, (float(po[2]) + 0.0155) * wz0) * s \
				- Vector3(0, 1.54 * s, 0.01 * s)  # onda33 oculos33: aro inteiro
			var aro := TorusMesh.new()
			aro.inner_radius = 0.0163 * s  # onda27: tubo fino
			aro.outer_radius = 0.0180 * s  # onda26
			aro.rings = 24
			aro.ring_segments = 6
			# TorusMesh nasce deitado (anel no XZ): sem girar 90 graus
			# em X o aro ficava horizontal e sumia no rosto.
			_peca(anexo, "OculosAro%d" % lado_o, aro, mat_aro, centro,
				Vector3(1.14, 0.76, 1.0), Vector3(PI * 0.5, 0, 0))  # onda30: oval contido, brow fora
			var mat_lente := StandardMaterial3D.new()
			mat_lente.albedo_color = Color(0.75, 0.85, 0.90, 0.09)  # onda27
			mat_lente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_lente.roughness = 0.12
			_peca(anexo, "OculosLente%d" % lado_o, _esfera(0.0165 * s),
				mat_lente, centro, Vector3(1.14, 0.76, 0.046))  # onda30
			var sx_o: float = -1.0 if lado_o == 0 else 1.0
			_peca(anexo, "OculosHaste%d" % lado_o,
				_caixa(Vector3(0.003, 0.003, 0.088) * s), mat_aro,  # onda27
				centro + Vector3(sx_o * 0.0195 * s, 0.004 * s, -0.038 * s), Vector3.ONE)  # onda30: haste no aro
		_peca(anexo, "OculosPonte", _caixa(Vector3(0.024, 0.003, 0.003) * s),  # onda28: ponte presente
			mat_aro, Vector3(0, 1.736, (float(lm["olho_d"][2]) + 0.0155) * wz0) * s - Vector3(0, 1.54 * s, 0.01 * s),  # onda33 oculos33
			Vector3.ONE)
	return {"boca": boca, "olhos": olhos}


static func montar(opcoes: Dictionary) -> Dictionary:
	var op: Dictionary = aplicar_variedade(opcoes)
	var id: String = str(op.get("identidade", ""))
	var feminino: bool = _bool(op, "feminino", false) or id in ["marquise", "vizinha"]
	var modelo: Dictionary = _carregar("f" if feminino else "m")
	var altura: float = clampf(_num(op, "altura", 1.78), 1.35, 2.05)
	if id == "kaick":
		altura = 1.75  # referencia: Kaick 1,75m, de oculos e cavanhaque
	elif id == "marley":
		altura = 1.90
	var escala: float = altura / 1.9
	var lod: String = str(op.get("lod", "medio"))
	if lod not in ["perto", "medio", "distante", "longe"]:
		lod = "medio"
	var par: Dictionary = _identidade(op)
	var cores: Dictionary = _cores(op)
	var sujeira: float = clampf(_num(op, "sujeira_pele", 0.05), 0.0, 1.0)

	var raiz := Node3D.new()
	raiz.name = "CorpoMint"
	var esqueleto := Skeleton3D.new()
	esqueleto.name = "Esqueleto"
	raiz.add_child(esqueleto)
	var juntas_brutas: Dictionary = modelo["juntas"]
	# Onda 18: pivo dos dedos na junta do dedo. As juntas do
	# conversor punham a base do dedo no pulso (x 0,293 c/
	# pulso 0,290) e o meio ABAIXO da mao: flexionar girava
	# o dedo inteiro num arco de ~13 cm em volta do pulso e
	# arrastava a palma (mao espalmada/mangueira no close).
	# Base/meio agora moram no eixo pulso->ponta medida na
	# malha (knuckle ~52%, meio ~76%; polegar mais perto),
	# com o mesmo encurtamento axial da malha (onda 17).
	# Rest + bind usam a MESMA junta efetiva: a malha em
	# repouso nao muda, so o pivo da flexao.
	# Onda 19: pontas MEDIDAS na malha (media dos 12 vertices
	# mais externos de cada dedo, osso dominante). A tabela da
	# onda 18 era ~3 cm curta: a unha morava no meio do dedo
	# (ponto palido no close) e o pivo era fracao de um dedo
	# que nao existia. t_base/t_meio abaixo preservam a posicao
	# absoluta do pivo da onda 18 sobre o dedo de verdade.
	var pontas_dedo18: Array = [
		Vector3(0.440, 0.813, 0.016), Vector3(0.446, 0.828, 0.005),
		Vector3(0.447, 0.835, -0.023), Vector3(0.444, 0.857, -0.042),
		Vector3(0.442, 0.878, -0.062)] if not feminino else [
		Vector3(0.324, 0.837, 0.041), Vector3(0.324, 0.832, 0.022),
		Vector3(0.326, 0.830, 0.016), Vector3(0.318, 0.836, -0.006),
		Vector3(0.306, 0.868, -0.029)]
	var juntas_efetivas: Dictionary = {}
	for nome_j18: String in juntas_brutas.keys():
		var arr_j18: Array = juntas_brutas[nome_j18] as Array
		juntas_efetivas[nome_j18] = Vector3(float(arr_j18[0]),
			float(arr_j18[1]), float(arr_j18[2]))
	for suf18: String in ["e", "d"]:
		var sinal18: float = -1.0 if suf18 == "e" else 1.0
		var pulso18: Vector3 = juntas_efetivas["pulso_" + suf18]
		var cot18: Vector3 = juntas_efetivas["cotovelo_" + suf18]
		var eixo18: Vector3 = (pulso18 - cot18).normalized()
		for idx18: int in NOMES_DEDOS.size():
			var ponta18: Vector3 = pontas_dedo18[idx18] as Vector3
			ponta18.x *= sinal18
			var t_base18: float = 0.34 if idx18 == 0 else 0.40
			var t_meio18: float = 0.55 if idx18 == 0 else 0.58
			for par18: Array in [[t_base18, ""],
					[t_meio18, "_meio"]]:
				var p18: Vector3 = pulso18.lerp(ponta18,
					float(par18[0]))
				var d18: Vector3 = p18 - pulso18
				var axial18: Vector3 = eixo18 * d18.dot(eixo18)
				juntas_efetivas[NOMES_DEDOS[idx18] + "_" + suf18
					+ str(par18[1])] = pulso18 + axial18 \
					* (0.74 if feminino else 0.82) \
					+ (d18 - axial18) \
					* (0.85 if feminino else 0.87)
	var ossos: Dictionary = {}
	var juntas: Dictionary = {}
	var nomes: Array[String] = []
	nomes.append_array(NOMES_OSSO)
	for suf: String in ["e", "d"]:
		for dedo: String in NOMES_DEDOS:
			nomes.append(dedo + "_" + suf)
			nomes.append(dedo + "_" + suf + "_meio")
	var pais: Array[int] = []
	pais.append_array(PAIS)
	for suf_i: int in 2:
		var pulso: int = 5 if suf_i == 0 else 8
		for _d: int in 5:
			pais.append(pulso)
			pais.append(pais.size() - 1)
	for i: int in nomes.size():
		esqueleto.add_bone(nomes[i])
		ossos[nomes[i]] = i
	for i: int in nomes.size():
		if pais[i] >= 0:
			esqueleto.set_bone_parent(i, pais[i])
	for i: int in nomes.size():
		var pos_junta: Vector3 = (juntas_efetivas.get(nomes[i],
			Vector3(0, 1, 0)) as Vector3) * escala
		juntas[nomes[i]] = pos_junta
		var origem: Vector3 = pos_junta
		if pais[i] >= 0:
			origem = pos_junta - (juntas_efetivas.get(
				nomes[pais[i]], Vector3.ZERO) as Vector3) * escala
		esqueleto.set_bone_rest(i, Transform3D(Basis.IDENTITY, origem))
	esqueleto.reset_bone_poses()
	# Postura inicial (tronco/cabeca); quem anima soma por cima.
	var postura: float = clampf(_num(op, "postura", 0.0), 0.0, 1.0)
	if postura > 0.001:
		esqueleto.set_bone_pose_rotation(1,
			Quaternion.from_euler(Vector3(postura * 0.22, 0, 0)))
		esqueleto.set_bone_pose_rotation(2,
			Quaternion.from_euler(Vector3(postura * 0.12, 0, 0)))
	var skin := Skin.new()
	for i: int in nomes.size():
		skin.set_bind_count(nomes.size())
		skin.set_bind_bone(i, i)
		var pos_j: Vector3 = (juntas_efetivas.get(nomes[i],
			Vector3(0, 1, 0)) as Vector3) * escala
		skin.set_bind_pose(i, Transform3D(Basis.IDENTITY, -pos_j))

	# Tipo de barba p/ mascara do shader (forma por personagem).
	if feminino:
		cores["barba_tipo"] = 0
	elif id == "amaric" or (_bool(op, "barba", false) and id == ""):
		cores["barba_tipo"] = 1
	elif id == "josias":
		cores["barba_tipo"] = 2
	elif id == "marley" or (_bool(op, "cavanhaque", false) and id == ""):
		cores["barba_tipo"] = 3
	elif id == "kaick":
		cores["barba_tipo"] = 4
	elif _bool(op, "barba", false):
		cores["barba_tipo"] = 1
	elif _bool(op, "cavanhaque", false):
		cores["barba_tipo"] = 4
	else:
		cores["barba_tipo"] = 0
	var material: Material = _material(modelo, cores, sujeira, escala)
	var mesh: ArrayMesh = _malha(modelo, lod, op, par, escala)
	var mi := MeshInstance3D.new()
	mi.name = "Corpo"
	mi.mesh = mesh
	mi.material_override = material
	mi.skin = skin
	mi.skeleton = NodePath("..")
	esqueleto.add_child(mi)
	var malhas: Array = [mi]
	var tris: int = int((modelo["longe"] if lod == "longe" else modelo["perto"])["tris"])
	# Sombra leve: proxy longe SHADOWS_ONLY, visivel nao projeta.
	var malhas_sombra: Array = []
	var tris_sombra: int = tris
	if lod != "longe":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var proxy := MeshInstance3D.new()
		proxy.name = "SombraProxy"
		proxy.mesh = _malha(modelo, "longe", op, par, escala)
		proxy.material_override = material
		proxy.skin = skin
		proxy.skeleton = NodePath("..")
		proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		esqueleto.add_child(proxy)
		malhas_sombra.append(proxy)
		tris_sombra = int(modelo["longe"]["tris"])
	# Rosto/identidade presos ao osso da cabeca.
	var anexo := BoneAttachment3D.new()
	anexo.name = "AnexoCabeca"
	anexo.bone_name = "cabeca"
	esqueleto.add_child(anexo)
	var rosto: Dictionary = _rosto(anexo, modelo, op, par, cores, escala, lod)
	# Gola da camisa/blusa: anel achatado preso ao tronco cobrindo a
	# transicao pele/roupa do pescoco (nuca serrilhada do print) e
	# lendo como roupa de verdade, nao pintura.
	var anexo_tronco := BoneAttachment3D.new()
	anexo_tronco.name = "AnexoTronco"
	anexo_tronco.bone_name = "tronco"
	esqueleto.add_child(anexo_tronco)
	if lod in ["perto", "medio"]:
		# Gola deitada ao redor do pescoco (anel no XZ, tubo achatado):
		# a rotacao antiga punha o anel em pe e a transicao pele/
		# camisa serrilhava no peito/nuca. Blusa feminina fecha mais.
		var gola := TorusMesh.new()
		gola.inner_radius = (0.0385 if feminino else 0.0440) * escala  # onda26: tubo fino
		gola.outer_radius = (0.0525 if feminino else 0.0585) * escala  # onda26
		gola.rings = 28
		gola.ring_segments = 8
		var largura_gola: float = clampf(_num(op, "largura", 1.0), 0.8, 1.35)
		var gola_mi25: MeshInstance3D = _peca(anexo_tronco, "GolaCamisa", gola,
			_mat_cor((cores["camisa"] as Color).darkened(0.05), 0.95),  # onda33 gola33 (gola31): anel no tom da camisa
			Vector3(0, (1.521 - 1.24) * escala, 0.00715 * escala),  # onda27 gola27: assentado
			Vector3(1.04 * largura_gola, 0.155, 1.00),  # onda27 gola27: tubo achatado
			Vector3(0.12, 0, 0))  # onda23
		gola_mi25.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Punho/bainha da manga: anel na direcao do braco cobrindo a
		# fronteira camisa/pele (manga rasgada no ombro da Marquise).
		# Masculino manga curta no biceps; feminino manga ate o pulso.
		var juntas_g: Dictionary = modelo["juntas"]
		for lado_m: int in 0:  # punho-anel flutuava (prints 00:53): removido
			var suf_m: String = "e" if lado_m == 0 else "d"
			var anexo_braco := BoneAttachment3D.new()
			anexo_braco.name = "AnexoBraco" + suf_m.to_upper()
			anexo_braco.bone_name = ("pulso_" if feminino else "ombro_") + suf_m
			esqueleto.add_child(anexo_braco)
			var ja: Array = juntas_g["ombro_" + suf_m]
			var jb: Array = juntas_g["cotovelo_" + suf_m]
			var ombro_p := Vector3(float(ja[0]), float(ja[1]), float(ja[2]))
			var cotovelo_p := Vector3(float(jb[0]), float(jb[1]), float(jb[2]))
			var dir_braco: Vector3 = (cotovelo_p - ombro_p).normalized()
			var punho := TorusMesh.new()
			var fator_braco: float = clampf(_num(op, "largura", 1.0), 0.85, 1.35)
			punho.inner_radius = (0.028 if feminino else 0.042 * fator_braco) * escala
			punho.outer_radius = (0.040 if feminino else 0.056 * fator_braco) * escala
			punho.rings = 20
			punho.ring_segments = 6
			var centro_punho: Vector3
			if feminino:
				var jp3: Array = juntas_g["pulso_" + suf_m]
				centro_punho = (Vector3(float(jp3[0]), float(jp3[1]),
					float(jp3[2])) - dir_braco * 0.035
					- Vector3(float(jp3[0]), float(jp3[1]), float(jp3[2]))) * escala
			else:
				centro_punho = (ombro_p.lerp(cotovelo_p, 0.34) - ombro_p) * escala
			var mi_punho := _peca(anexo_braco, "PunhoManga", punho,
				_mat_cor((cores["camisa"] as Color).darkened(0.18), 0.92),
				centro_punho, Vector3(1.0, 1.15, 1.0))
			mi_punho.quaternion = Quaternion(Vector3.UP, dir_braco)
		# Unhas (50B): lamina palida sobre a ponta de cada dedo.
		# As juntas dos dedos do conversor nao casam com a malha
		# (dedos apontam p/ fora, juntas p/ baixo): a posicao vem da
		# ponta medida na malha e a ancora e o osso base do dedo, com
		# offset ponta-junta — segue o mesmo skinning do vertice da
		# ponta quando o dedo flexiona.
		# Onda 18: unha menor, mais perto do tom da pele e
		# assentada — lia ponto branco solto no close.
		var mat_unha: Material = _mat_cor(
			Color(0.80, 0.68, 0.62).lerp(cores["pele"], 0.45), 0.42)
		var pontas_dedo: Array = pontas_dedo18
		for suf_unha: String in ["e", "d"]:
			var sinal_unha: float = -1.0 if suf_unha == "e" else 1.0
			for idx_unha: int in NOMES_DEDOS.size():
				var dedo_unha: String = NOMES_DEDOS[idx_unha]
				var anexo_dedo := BoneAttachment3D.new()
				anexo_dedo.name = "AnexoUnha" + dedo_unha + suf_unha
				anexo_dedo.bone_name = dedo_unha + "_" + suf_unha
				esqueleto.add_child(anexo_dedo)
				# Onda 18: ancora na junta efetiva (knuckle),
				# nao na junta crua do conversor (pulso).
				var junta_base: Vector3 = juntas_efetivas[
					dedo_unha + "_" + suf_unha] as Vector3
				var ponta: Vector3 = pontas_dedo[idx_unha] as Vector3
				ponta.x *= sinal_unha
				# 24h: a ponta medida e pre-encolhimento; aplicar o
				# mesmo fator da malha (unha flutuava alem do dedo).
				var jp_unha: Array = juntas_g["pulso_" + suf_unha]
				var pulso_unha := Vector3(float(jp_unha[0]),
					float(jp_unha[1]), float(jp_unha[2]))
				# Onda 17: mesmo encurtamento axial da malha.
				var jc_unha: Array = juntas_g["cotovelo_" + suf_unha]
				var eixo_unha: Vector3 = (pulso_unha - Vector3(
					float(jc_unha[0]), float(jc_unha[1]),
					float(jc_unha[2]))).normalized()
				var d_unha: Vector3 = ponta - pulso_unha
				var axial_unha: Vector3 = eixo_unha \
					* d_unha.dot(eixo_unha)
				ponta = pulso_unha + axial_unha \
					* (0.74 if feminino else 0.82) \
					+ (d_unha - axial_unha) \
					* (0.85 if feminino else 0.87)
				# Onda 19: unha recuada 10 mm da ponta de
				# verdade e assentada no dorso (+y em
				# repouso, palma p/ baixo) — antes o centro
				# ficava alem/no meio do dedo.
				ponta -= (ponta - junta_base).normalized() * 0.010
				ponta.y += 0.0025
				# Frente 200: unha proporcional ao dedo (polegar
				# larga, mindinho pequena), nao 10 clones.
				var tam_unha: float = [1.25, 1.0, 1.08, 0.95, 0.78][idx_unha]
				_peca(anexo_dedo,
					"Unha" + dedo_unha.capitalize() + suf_unha.to_upper(),
					_esfera(0.0045 * escala), mat_unha,
					(ponta - junta_base) * escala,
					Vector3(0.85, 0.17, 0.56) * tam_unha)
		# Colar fino com pingente do Marley (referencia), sem logo:
		# cordao inclinado acompanhando o peito, pingente encostado.
		if id == "marley":
			var mat_ouro: Material = _mat_cor(Color(0.74, 0.60, 0.32), 0.32)
			var cordao := TorusMesh.new()
			cordao.inner_radius = 0.05265 * escala
			cordao.outer_radius = 0.05525 * escala
			cordao.rings = 32
			cordao.ring_segments = 6
			_peca(anexo_tronco, "Colar", cordao, mat_ouro,
				Vector3(0, (1.500 - 1.24) * escala, 0.00915 * escala),  # onda25
				Vector3(0.99, 1.0, 1.05), Vector3(0.30, 0, 0))
	return {
		"raiz": raiz, "esqueleto": esqueleto, "ossos": ossos,
		"malhas": malhas,
		"triangulos": {"corpo": tris, "roupa": 0, "cabelo": 0, "total": tris},
		"altura_real": altura, "boca": rosto["boca"], "olhos": rosto["olhos"],
		"juntas": juntas, "escala": escala, "lod": lod,
		"triangulos_sombra": tris_sombra, "malhas_sombra": malhas_sombra,
	}
