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
	vec3 lim_lo = pele_z ? vec3(0.965) : vec3(0.72);
	vec3 lim_hi = pele_z ? vec3(1.045) : vec3(1.28);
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
		cor = mix(cor, cor_cabelo_claro.rgb, fio * 0.14);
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
	vec4 cz = mix(c1, c2, clamp(mistura, 0.0, 0.55));
	vec3 cor = cz.rgb;
	vec3 orm = texture(textura_orm, UV).rgb;
	float pele_f = zona < 0.5 ? 1.0 : 0.0;
	// Forma da barba/cavanhaque por pixel (pos_local): pintar zona
	// por vertice fragmentava em manchas (malha esparsa no queixo).
	// A zona pintada continua como base; a mascara desenha a forma.
	if (barba_tipo > 0 && pele_f > 0.5 && pos_local.y > 1.58 && pos_local.y < 1.74) {
		float axb = abs(pos_local.x);
		float yb = pos_local.y;
		float frente_b = smoothstep(0.005, 0.045, pos_local.z);
		float boca_fora = smoothstep(0.55, 1.0,
			pow(pos_local.x / 0.036, 2.0) + pow((yb - 1.652) / 0.021, 2.0));
		float m = 0.0;
		if (barba_tipo == 1) {
			// Amaric cheia: mandibula + costeleta + bigode fechado.
			float lim_mand = min(1.638 + 0.38 * axb, 1.670);
			float mand = smoothstep(1.600, 1.616, yb)
				* (1.0 - smoothstep(lim_mand - 0.010, lim_mand + 0.010, yb))
				* (1.0 - smoothstep(0.082, 0.094, axb))
				* smoothstep(-0.020, 0.025, pos_local.z);
			float cost = smoothstep(0.054, 0.066, axb)
				* (1.0 - smoothstep(0.080, 0.090, axb))
				* smoothstep(1.655, 1.678, yb)
				* (1.0 - smoothstep(1.688, 1.704, yb)) * frente_b;
			float big = (1.0 - smoothstep(0.028, 0.036, axb))
				* smoothstep(1.660, 1.668, yb)
				* (1.0 - smoothstep(1.678, 1.686, yb)) * frente_b;
			m = max(max(mand, cost), big);
		} else if (barba_tipo == 2) {
			// Josias rala: faixa estreita queixo/mandibula.
			m = smoothstep(1.604, 1.620, yb)
				* (1.0 - smoothstep(1.650, 1.668, yb))
				* (1.0 - smoothstep(0.062, 0.076, axb))
				* smoothstep(-0.02, 0.02, pos_local.z);
		} else if (barba_tipo == 3) {
			// Marley: faixa vertical sob o labio + queixo + bigode fino.
			float faixa = (1.0 - smoothstep(0.016, 0.023, axb))
				* smoothstep(1.610, 1.622, yb)
				* (1.0 - smoothstep(1.632, 1.642, yb)) * frente_b;
			float queixo_b = (1.0 - smoothstep(0.026, 0.036, axb))
				* smoothstep(1.606, 1.618, yb)
				* (1.0 - smoothstep(1.628, 1.640, yb)) * frente_b;
			float big3 = (1.0 - smoothstep(0.014, 0.020, axb))
				* smoothstep(1.670, 1.674, yb)
				* (1.0 - smoothstep(1.676, 1.680, yb)) * frente_b;
			m = max(max(faixa, queixo_b), big3);
		} else {
			// Kaick fechado: cavanhaque largo ligando no bigode.
			float cav = (1.0 - smoothstep(0.030, 0.040, axb))
				* smoothstep(1.606, 1.620, yb)
				* (1.0 - smoothstep(1.640, 1.652, yb)) * frente_b;
			float liga = smoothstep(0.024, 0.032, axb)
				* (1.0 - smoothstep(0.038, 0.046, axb))
				* smoothstep(1.640, 1.652, yb)
				* (1.0 - smoothstep(1.664, 1.676, yb)) * frente_b;
			float big4 = (1.0 - smoothstep(0.026, 0.034, axb))
				* smoothstep(1.662, 1.670, yb)
				* (1.0 - smoothstep(1.680, 1.688, yb)) * frente_b;
			m = max(max(cav, liga), big4);
		}
		m *= boca_fora;
		// Fio: quebra a borda com a variacao da textura.
		float fio_m = 0.90 + 0.20 * clamp(
			dot(tex / max(base0, vec3(0.04)), vec3(0.333)), 0.0, 1.2);
		// Frente 200: fio da barba desce (listras verticais finas)
		// e o grisalho concentra no queixo (Amaric/Josias).
		float fio_dir = 0.92 + 0.08 * sin(pos_local.x * 900.0
			+ pos_local.y * 160.0);
		float gris_queixo = (1.0 - smoothstep(1.618, 1.652, yb))
			* (1.0 - smoothstep(0.020, 0.045, axb));
		vec3 cor_b = mix(cor_barba.rgb, vec3(0.68, 0.67, 0.65),
			clamp(smoothstep(1.03, 1.28,
				dot(tex / max(base0, vec3(0.04)), vec3(0.333))) * 0.5
				+ gris_queixo * (0.18 + 0.30 * idade_pele), 0.0, 0.8))
			* fio_dir;
		cor = mix(cor, cor_b, clamp(m * barba_forca * fio_m, 0.0, 0.88));
	}
	// Fill de rosto: print no celular lia rosto escuro/sem leitura
	// em luz de casa. Levanta so a faixa do rosto (pele), sem
	// clarear roupa nem lavar o tom; sujeira quase some no rosto.
	// Fecha o V de pele entre gola e camisa (fronteira de zona
	// serrilhada no peito/nuca) pintando a faixa da gola de camisa.
	if (zona < 1.5 && pos_local.y > 1.38 && pos_local.y < 1.545) {
		float mg = smoothstep(1.380, 1.425, pos_local.y)
			* (1.0 - smoothstep(1.505, 1.545, pos_local.y))
			* (1.0 - smoothstep(0.10, 0.22, abs(pos_local.x)))
			* smoothstep(0.015, 0.05, pos_local.z);
		cor = mix(cor, cor_camisa.rgb, mg * 0.92);
	}
	float rosto = smoothstep(1.50, 1.60, pos_local.y)
		* smoothstep(-0.03, 0.04, pos_local.z);
	cor = mix(cor, vec3(0.42, 0.40, 0.37),
		sujeira * (1.0 - rosto * 0.75) * (0.25 + 0.3 * (1.0 - orm.r)));
	cor *= 1.0 + rosto * pele_f * 0.06;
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
		cor = mix(cor, cor * 0.45, clamp(narina, 0.0, 1.0) * 0.52);
		float sulco_alar = exp(-pow((abs(pos_local.x) - 0.024) / 0.006, 2.0))
			* exp(-pow((pos_local.y - 1.686) / 0.017, 2.0))
			* smoothstep(0.05, 0.08, pos_local.z);
		cor *= 1.0 - sulco_alar * 0.16;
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
		cor *= 1.0 - sulco_naso * (0.05 + 0.14 * idade_pele);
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
		cor *= 1.0 - sombra_mandibula * 0.15;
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
		cor = mix(cor, cor * vec3(0.80, 0.87, 1.06), veia_mao * mao * 0.20);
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
		float rib_gola = smoothstep(1.488, 1.508, pos_local.y)
			* (1.0 - smoothstep(1.528, 1.548, pos_local.y))
			* (1.0 - smoothstep(0.055, 0.085, abs(pos_local.x)));
		float rib = 0.97 + 0.03 * sin(pos_local.x * 700.0);
		cor *= mix(1.0, rib, rib_gola);
		float bainha_manga = exp(-pow((abs(pos_local.x) - 0.265) / 0.016, 2.0))
			* smoothstep(1.24, 1.30, pos_local.y)
			* (1.0 - smoothstep(1.40, 1.46, pos_local.y));
		cor *= 1.0 - bainha_manga * 0.16;
		float costura_ombro = exp(-pow((abs(pos_local.x) - 0.185) / 0.007, 2.0))
			* smoothstep(1.40, 1.46, pos_local.y)
			* (1.0 - smoothstep(1.50, 1.55, pos_local.y));
		cor *= 1.0 - costura_ombro * 0.13;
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
		cor *= 1.0 - bolso * 0.22;
		float costura_lat = exp(-pow((abs(pos_local.x) - 0.175) / 0.005, 2.0))
			* smoothstep(0.16, 0.24, pos_local.y)
			* (1.0 - smoothstep(0.92, 1.0, pos_local.y))
			* (1.0 - smoothstep(0.05, 0.10, abs(pos_local.z)));
		cor *= 1.0 - costura_lat * 0.16;
		float barra_calca = smoothstep(0.115, 0.135, pos_local.y)
			* (1.0 - smoothstep(0.155, 0.175, pos_local.y));
		cor *= 1.0 - barra_calca * 0.14;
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
		cor *= 1.0 - dobra_cot * 0.13;
		float axila = exp(-pow((abs(pos_local.x) - 0.185) / 0.035, 2.0))
			* exp(-pow((pos_local.y - 1.38) / 0.050, 2.0));
		cor *= 1.0 - axila * 0.16;
		// 346) Gola por identidade: V abre triangulo de pele,
		// quadrada abre retangulo, redonda fica no rib.
		float frente_g = smoothstep(0.03, 0.07, pos_local.z);
		if (gola_tipo == 1) {
			float v_gola = (1.0 - smoothstep(0.0, 0.055,
				abs(pos_local.x) + (pos_local.y - 1.455) * 0.85))
				* smoothstep(1.44, 1.47, pos_local.y)
				* (1.0 - smoothstep(1.52, 1.545, pos_local.y)) * frente_g;
			cor = mix(cor, cor_pele.rgb, clamp(v_gola, 0.0, 1.0) * 0.92);
		} else if (gola_tipo == 2) {
			float q_gola = (1.0 - smoothstep(0.048, 0.058, abs(pos_local.x)))
				* smoothstep(1.475, 1.495, pos_local.y)
				* (1.0 - smoothstep(1.525, 1.545, pos_local.y)) * frente_g;
			cor = mix(cor, cor_pele.rgb, clamp(q_gola, 0.0, 1.0) * 0.92);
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
	NORMAL_MAP_DEPTH = 0.26;
	ROUGHNESS = clamp(cz.a * (0.82 + 0.36 * orm.g), 0.32, 1.0);
	METALLIC = 0.0;
	SPECULAR = zona < 0.5 ? 0.38 : (zona > 2.5 && zona < 3.5 ? 0.32 : 0.24);
	// Frente 200: zona T (testa/nariz) brilha um tico mais que a
	// bochecha fosca — pele nao e plastico uniforme.
	if (pele_f > 0.5 && pos_local.y > 1.64 && pos_local.z > 0.04) {
		float zona_t = exp(-pow(pos_local.x / 0.030, 2.0))
			* smoothstep(1.68, 1.76, pos_local.y);
		SPECULAR += zona_t * 0.16;
		ROUGHNESS = clamp(ROUGHNESS - zona_t * 0.14, 0.28, 1.0);
	}
	AO = mix(1.0, orm.r, 0.05);
	// Rim quente de pele: separa rosto/pescoco do fundo escuro.
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	EMISSION = cor_pele.rgb * rim * pele_f * 0.04;
}
"""


## Cavidade da boca com dentes: a faixa superior da LinhaBoca le
## dente quando a fala abre (a peca escala em y); fechada a faixa
## tem <1mm e some atras dos labios. Sem dente solto p/ atravessar.
const _SHADER_BOCA := """
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;
uniform vec4 cor_cavidade : source_color = vec4(0.23, 0.11, 0.10, 1.0);
uniform vec4 cor_dentes : source_color = vec4(0.83, 0.80, 0.73, 1.0);
varying vec3 pos_peca;
void vertex() { pos_peca = VERTEX; }
void fragment() {
	float r = max(length(pos_peca), 0.0001);
	float faixa_dentes = smoothstep(0.26, 0.46, pos_peca.y / r)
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
				"boca_larg": 1.05, "assim": 0.6, "supercilio": 0.85,
				"labio_sup": 0.62, "queixo_larg": 1.02, "clavicula": 0.55}, true)
		"amaric":
			# Forte/robusto, barba cheia com grisalho no queixo.
			p.merge({"mandibula": 1.12, "bochecha": 1.08, "testa": 0.2,
				"labio": 0.35, "sobrancelha": 1.3, "peito": 1.10,
				"ombro_extra": 1.08, "nariz": 0.45, "nariz_larg": 1.14,
				"pescoco": 1.16, "macas": 0.35, "olho_caido": 0.2,
				"boca_larg": 1.08, "assim": -0.5, "supercilio": 0.95,
				"labio_sup": 0.45, "queixo_larg": 1.14, "clavicula": 0.9}, true)
		"marquise":
			# Rosto redondo, cabelo castanho ondulado comprido.
			p.merge({"mandibula": 0.94, "bochecha": 1.16, "labio": 0.6,
				"sobrancelha": 0.85, "quadril": 1.12, "peito": 1.08,
				"nariz": 0.1, "nariz_larg": 0.88, "pescoco": 0.92,
				"orelha": 0.94, "macas": 0.85, "testa_larg": 1.03,
				"olho_caido": 0.1, "olho_dist": 1.04, "boca_larg": 0.96, "assim": 0.4,
				"supercilio": 0.25, "labio_sup": 0.58, "queixo_larg": 0.88,
				"clavicula": 0.35}, true)
		"josias":
			# Magro, rosto marcado, grisalho fino.
			p.merge({"mandibula": 0.92, "bochecha": 0.86, "testa": 0.15,
				"labio": 0.1, "sobrancelha": 0.95, "peito": 0.92,
				"nariz": 0.65, "nariz_larg": 0.96, "pescoco": 0.88,
				"orelha": 1.14, "macas": 0.95, "testa_larg": 0.96,
				"olho_caido": 0.5, "boca_larg": 0.94, "assim": -0.7,
				"supercilio": 0.65, "labio_sup": 0.38, "queixo_larg": 0.92,
				"clavicula": 0.15}, true)
		"kaick":
			p.merge({"mandibula": 1.0, "bochecha": 0.98, "labio": 0.45,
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
			pele = Color(0.57, 0.40, 0.29); cabelo = Color(0.14, 0.10, 0.07)
			calca = Color(0.22, 0.25, 0.34)
			iris = Color(0.26, 0.24, 0.11)  # castanho-esverdeado
			labio_cor = Color(0.56, 0.32, 0.28)
			sobr_cor = Color(0.07, 0.05, 0.04)
			cabelo_claro = Color(0.30, 0.22, 0.14)  # mechas sutis (print 00:53: franja loira)
			barba_forca = 0.62; rubor = 0.05
		"amaric":
			pele = Color(0.48, 0.34, 0.25); cabelo = Color(0.11, 0.09, 0.08)
			camisa = Color(0.42, 0.35, 0.25); calca = Color(0.30, 0.28, 0.24)
			iris = Color(0.16, 0.10, 0.06)
			labio_cor = Color(0.48, 0.30, 0.26)
			sobr_cor = Color(0.14, 0.12, 0.11)
			cabelo_claro = Color(0.34, 0.30, 0.26)
			barba_forca = 0.88; rubor = 0.03; gola_tipo = 1
		"marquise":
			pele = Color(0.66, 0.48, 0.37); cabelo = Color(0.26, 0.15, 0.09)
			camisa = Color(0.22, 0.45, 0.42)  # verde-azulada, nunca cor de pele
			calca = Color(0.26, 0.28, 0.38)
			iris = Color(0.20, 0.36, 0.26)  # olhos claros esverdeados
			labio_cor = Color(0.63, 0.36, 0.34)
			sobr_cor = Color(0.21, 0.13, 0.09)
			cabelo_claro = Color(0.36, 0.23, 0.14)
			rubor = 0.13; gola_tipo = 2
		"josias":
			pele = Color(0.64, 0.48, 0.36); cabelo = Color(0.36, 0.36, 0.35)
			camisa = Color(0.56, 0.60, 0.66); calca = Color(0.34, 0.32, 0.29)
			iris = Color(0.36, 0.39, 0.41)  # cinza claro de idade
			labio_cor = Color(0.53, 0.37, 0.33)
			sobr_cor = Color(0.42, 0.42, 0.40)
			cabelo_claro = Color(0.48, 0.48, 0.46)
			barba_forca = 0.55; rubor = 0.02; gola_tipo = 1
		"kaick":
			pele = Color(0.59, 0.42, 0.32); cabelo = Color(0.12, 0.09, 0.07)
			calca = Color(0.20, 0.20, 0.24)
			iris = Color(0.24, 0.15, 0.09)
			labio_cor = Color(0.53, 0.33, 0.29)
			sobr_cor = Color(0.08, 0.06, 0.05)
			cabelo_claro = Color(0.38, 0.27, 0.17)
			barba_forca = 0.84; rubor = 0.04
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
	var barba: Color = cabelo
	if id == "amaric":
		barba = Color(0.20, 0.18, 0.17)  # cheia escura, grisalho no fio
	elif id == "josias":
		barba = Color(0.48, 0.48, 0.46)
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
	# Barba/cavanhaque como zona pintada no rosto (sem esfera solta).
	var id_malha: String = str(op.get("identidade", ""))
	var quer_barba_m: bool = _bool(op, "barba", false) or id_malha in ["amaric", "josias"]
	var quer_cav_m: bool = _bool(op, "cavanhaque", false) or id_malha in ["marley", "kaick"]
	if quer_barba_m or quer_cav_m:
		for i: int in nv:
			var v: Vector3 = pos[i]
			# So na superficie do queixo/mandibula (z alto): a regra
			# antiga pintava o pescoco e virava mancha fragmentada.
			var ax: float = absf(v.x)
			var boca_fora: bool = v.y > 1.638 and v.y < 1.670 \
				and ax < 0.036 and v.z > 0.078
			if quer_barba_m and id_malha == "amaric":
				# Cheia: mandibula inteira + costeleta subindo, bigode
				# fechando em volta da boca (sem cobrir o labio).
				if not boca_fora and v.z > 0.038 and ax < 0.082 \
						and ((v.y > 1.604 and v.y < 1.664) \
						or (v.y >= 1.664 and v.y < 1.700 and ax > 0.064)):
					cor[i] = Color(1.0, 0, 0.22)
			elif quer_barba_m and id_malha == "josias":
				# Rala/grisalha: faixa estreita no queixo e mandibula,
				# bochecha limpa (rosto marcado aparece).
				if not boca_fora and v.y > 1.604 and v.y < 1.664 \
						and v.z > 0.045 and ax < 0.074:
					cor[i] = Color(1.0, 0, 0.30)
			elif quer_barba_m:
				if not boca_fora and v.y > 1.604 and v.y < 1.674 \
						and v.z > 0.042 and ax < 0.084:
					cor[i] = Color(1.0, 0, 0.26)
			elif quer_cav_m and id_malha == "kaick":
				# Cavanhaque fechado: bigode liga nos cantos da boca.
				if (v.y > 1.608 and v.y < 1.646 and ax < 0.040 and v.z > 0.048) \
						or (v.y > 1.664 and v.y < 1.684 and ax < 0.030 and v.z > 0.090) \
						or (v.y >= 1.646 and v.y <= 1.664 and ax > 0.028 \
						and ax < 0.042 and v.z > 0.072):
					cor[i] = Color(1.0, 0, 0.18)
			elif quer_cav_m:
				# Marley (referencia): faixa vertical sob o labio ate o
				# queixo + bigode fino separado da boca por pele.
				if (v.y > 1.612 and v.y < 1.648 and ax < 0.021 and v.z > 0.052) \
						or (v.y > 1.608 and v.y < 1.632 and ax < 0.034 and v.z > 0.052) \
						or (v.y > 1.668 and v.y < 1.678 and ax < 0.023 and v.z > 0.100):
					cor[i] = Color(1.0, 0, 0.16)
	var idx := PackedInt32Array()
	idx.resize(bruto_idx.size() / 4)
	for i: int in idx.size():
		idx[i] = bruto_idx.decode_u32(i * 4)
	var ossos := PackedInt32Array(); ossos.resize(nv * 4)
	var pesos := PackedFloat32Array(); pesos.resize(nv * 4)
	for i: int in nv * 4:
		ossos[i] = bruto_ossos[i]
		pesos[i] = float(bruto_pesos[i]) / 255.0
	# Maos grandes/espalmadas no print: encolhe palma/dedos p/ o
	# pulso pela dominancia de osso (dedo 0.86, palma 0.93). Ao
	# regenerar assets com o conversor novo (mao 0.86), zerar aqui
	# p/ nao encolher duas vezes — ver mint_converter.py.
	var juntas_m: Dictionary = modelo["juntas"]
	var feminino_mao: bool = _bool(op, "feminino", false) or id_malha in ["marquise", "vizinha"]
	var encolhe_dedo: float = 0.76 if feminino_mao else 0.86
	var encolhe_palma: float = 0.87 if feminino_mao else 0.93
	for i: int in nv:
		var osso_dom: int = ossos[i * 4]
		if osso_dom >= 15:
			var pulso_nome: String = "pulso_e" if osso_dom < 25 else "pulso_d"
			var jp: Array = juntas_m[pulso_nome]
			var pulso := Vector3(float(jp[0]), float(jp[1]), float(jp[2]))
			pos[i] = pulso + (pos[i] - pulso) * encolhe_dedo
		elif osso_dom == 5 or osso_dom == 8:
			var jp2: Array = juntas_m["pulso_e" if osso_dom == 5 else "pulso_d"]
			var pulso2 := Vector3(float(jp2[0]), float(jp2[1]), float(jp2[2]))
			if pos[i].distance_to(pulso2) > 0.035:
				pos[i] = pulso2 + (pos[i] - pulso2) * encolhe_palma
	pos = _morph(pos, op, par, escala)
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
		"cacheado": volume = 1.25
	if id == "marley":
		volume = 1.0  # ondulado com volume da referencia, nao capacete
	var centro := Vector3(0, 1.755, 0.014)
	var raios := Vector3(0.102, 0.115, 0.132) \
		+ Vector3.ONE * (0.002 + 0.006 * volume)
	var destaque: Color = cabelo.lerp(Color(0.40, 0.29, 0.18), 0.30)
	var forca_mecha: float = 0.16
	if id == "marley":
		forca_mecha = 0.20
	elif id == "marquise":
		forca_mecha = 0.22
	elif id == "josias":
		destaque = cabelo.lightened(0.10)
		forca_mecha = 0.08
	var seg: int = 64
	var aneis: int = 14
	var freq_cacho: float = 11.0 if estilo == "cacheado" or id == "marley" else 7.0
	var verts := PackedVector3Array()
	var cores := PackedColorArray()
	for anel: int in aneis + 1:
		var t: float = float(anel) / float(aneis)
		for j: int in seg + 1:
			var phi: float = float(j) / float(seg) * TAU
			var dirx: float = sin(phi)
			var dirz: float = cos(phi)  # phi 0 = frente (+z)
			var alpha_max: float = 1.24 - 0.26 * maxf(dirz, 0.0) \
				+ 0.42 * maxf(-dirz, 0.0)
			if estilo == "grisalho":
				alpha_max -= 0.22 * maxf(dirz, 0.0)  # entradas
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
				alpha_max -= 0.11 * maxf(dirz, 0.0) * dirx * dirx
			# Nuca afunilada: centro desce, laterais sobem (sem
			# terminar em faixa reta atras da orelha).
			alpha_max += 0.10 * maxf(-dirz, 0.0) * (1.0 - absf(dirx)) \
				- 0.07 * maxf(-dirz, 0.0) * absf(dirx)
			# Franja irregular suave: a amplitude antiga (0.022 em
			# 5 ondas/48 seg) desenhava dente de serra na testa.
			var franja: float = 0.010 * sin(phi * 3.0 + 1.3) \
				* smoothstep(0.75, 1.0, t) * maxf(dirz, 0.0)
			if estilo in ["social", "cacheado"]:
				# Recorte fino irregular da linha frontal (fio solto,
				# amplitude contida p/ nao virar dente de serra).
				franja += 0.005 * sin(phi * 7.0 + 0.7) \
					* smoothstep(0.80, 1.0, t) * maxf(dirz, 0.0)
			var alpha: float = t * alpha_max + franja
			var pos := centro + Vector3(sin(alpha) * dirx * raios.x,
				cos(alpha) * raios.y, sin(alpha) * dirz * raios.z)
			var cacho: float = 0.5 * sin(phi * freq_cacho + alpha * 9.0) \
				+ 0.5 * sin(phi * (freq_cacho + 6.0) - alpha * 5.0 + 2.0)
			var normal_aprox: Vector3 = (pos - centro).normalized()
			# Borda recolhe p/ a cabeca (fundindo na linha do cabelo
			# em vez de terminar em degrau serrilhado na nuca/testa).
			var recolhe: float = smoothstep(0.86, 1.0, t) * 0.010
			pos.x += repart500 * 0.004 * t * maxf(dirz, 0.0)
			pos += normal_aprox * ((0.0015 + 0.0045 * volume) * cacho * t
				* (1.0 - smoothstep(0.78, 1.0, t) * 0.75) - recolhe)
			verts.append(pos * s - Vector3(0, 1.54 * s, 0.01 * s))
			var mecha: float = clampf(cacho * 0.5 + 0.5, 0.0, 1.0)
			var cor_v: Color = cabelo.lerp(destaque,
				mecha * mecha * forca_mecha * t * (1.0 - smoothstep(0.78, 1.0, t)))
			# Raiz/borda um tom acima do preto puro p/ ler fio na luz.
			cor_v = cor_v.lerp(destaque, 0.06 * (1.0 - t))
			# Frente 200: fade lateral/nuca — a borda fora da frente
			# clareia p/ pele (corte degradê, nao capacete fechado).
			var fade200: float = smoothstep(0.72, 1.0, t) \
				* (1.0 - maxf(dirz, 0.0) * 0.85)
			if estilo in ["curto", "social", "cacheado", "grisalho"]:
				cor_v = cor_v.lerp(destaque.lightened(0.25), fade200 * 0.38)
			# 344) Rarefacao no topo (Josias): o topo clareia p/
			# o tom da pele/grisalho, laterais mantem o fio.
			if id == "josias" and t < 0.42:
				cor_v = cor_v.lerp(destaque.lightened(0.42),
					(1.0 - t / 0.42) * 0.50)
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
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.78
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "CabeloCap"
	mi.mesh = st.commit()
	mi.material_override = mat
	anexo.add_child(mi)


## Pecas de identidade presas a cabeca: sobrancelhas (expressao),
## olhos com palpebra (piscar), boca com labios/linha (fala),
## cavanhaque/barba, cabelo (franja/comprido/coque/cacheado), oculos.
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
			forma.position = Vector3(0, 0, 0.013 * s)
			olho.add_child(forma)
			var cor_iris: Color = cores.get("iris", Color(0.24, 0.15, 0.09))
			var inclinacao200: float = -sinal_lado * float(par["olho_caido"]) * 0.09
			_peca(forma, "Globo", _esfera(0.0095 * s),
				_mat_cor(Color(0.90, 0.87, 0.82), 0.30),
				Vector3(0, 0, 0.003 * s), Vector3(1.18, 0.72, 0.4))
			_peca(forma, "Iris", _esfera(0.0064 * s),
				_mat_cor(cor_iris, 0.25),
				Vector3(0, 0.0038 * s, 0.0048 * s), Vector3(1.0, 1.0, 0.45))
			_peca(forma, "Pupila" + suf.to_upper(), _esfera(0.0030 * s),
				_mat_cor(Color(0.02, 0.02, 0.02), 0.2),
				Vector3(0, 0.0038 * s, 0.0070 * s), Vector3(1.0, 1.0, 0.4))
			# Frente 200: anel limbal escuro em volta da iris (olho
			# sem anel lia adesivo) e sombra suave da orbita.
			var anel_i := TorusMesh.new()
			anel_i.inner_radius = 0.0056 * s
			anel_i.outer_radius = 0.0067 * s
			anel_i.rings = 20
			anel_i.ring_segments = 5
			_peca(forma, "AnelIris" + suf.to_upper(), anel_i,
				_mat_cor(cor_iris.darkened(0.55), 0.35),
				Vector3(0, 0.0038 * s, 0.0052 * s),
				Vector3(1.0, 1.0, 0.5), Vector3(PI * 0.5, 0, 0))
			_peca(olho, "SombraOrbita" + suf.to_upper(),
				_esfera(0.0135 * s), _mat_cor(pele.darkened(0.30), 0.7),
				Vector3(0, 0.0085 * s, 0.0105 * s),
				Vector3(1.18, 0.55, 0.30), Vector3(0, 0, inclinacao200))
			var mat_brilho := StandardMaterial3D.new()
			mat_brilho.albedo_color = Color(1, 1, 1)
			mat_brilho.emission_enabled = true
			mat_brilho.emission = Color(1, 1, 1)
			mat_brilho.emission_energy_multiplier = 0.9
			mat_brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_peca(forma, "Brilho", _esfera(0.0016 * s), mat_brilho,
				Vector3(-0.0022 * s, 0.0068 * s, 0.0082 * s), Vector3.ONE)
			var inclinacao: float = -sinal_lado * float(par["olho_caido"]) * 0.09
			_peca(olho, "Palpebra", _esfera(0.013 * s), mat_pele,
				Vector3(0, 0.0120 * s, 0.0180 * s), Vector3(1.12, 0.24, 0.4),
				Vector3(0, 0, inclinacao))
			# Cilios: linha escura fina na borda da palpebra (leitura
			# do olho no close, sem virar barra preta).
			_peca(olho, "Cilios", _esfera(0.0105 * s),
				_mat_cor(cores.get("sobrancelha_cor", cabelo), 0.7),
				Vector3(0, 0.0050 * s, 0.0212 * s), Vector3(1.12, 0.13, 0.32),
				Vector3(0, 0, inclinacao))
			# Dobra da palpebra: sombra suave acima dos cilios.
			_peca(olho, "DobraPalpebra", _esfera(0.0115 * s),
				_mat_cor(pele.darkened(0.22), 0.65),
				Vector3(0, 0.0092 * s, 0.0190 * s), Vector3(1.08, 0.12, 0.3),
				Vector3(0, 0, inclinacao))
			# Palpebra inferior + caruncula do canto interno (50B):
			# olho sem borda de baixo lia esfera colada no rosto.
			_peca(olho, "PalpebraInferior" + suf.to_upper(),
				_esfera(0.011 * s), _mat_cor(pele.darkened(0.18), 0.62),
				Vector3(0, -0.0072 * s, 0.0200 * s), Vector3(1.05, 0.13, 0.32),
				Vector3(0, 0, inclinacao))
			_peca(olho, "Caruncula" + suf.to_upper(), _esfera(0.0020 * s),
				_mat_cor(pele.lerp(Color(0.62, 0.30, 0.28), 0.35), 0.45),
				Vector3(-sinal_lado * 0.0105 * s, -0.0012 * s, 0.0230 * s),
				Vector3(1.0, 0.8, 0.5))
		# Sobrancelha grossa/fina por identidade (expressao move o no).
		var sob := Node3D.new()
		sob.name = "SobrancelhaE" if lado == 0 else "SobrancelhaD"
		var ps: Array = lm["sobrancelha_" + suf]
		sob.position = Vector3(float(ps[0]) * wx0, float(ps[1]), (float(ps[2]) + 0.002) * wz0) * s \
			- Vector3(0, 1.54 * s, 0.01 * s)
		# Assimetria natural: uma sobrancelha 1-2mm mais alta.
		sob.position.y += float(par["assim"]) \
			* (1.0 if lado == 0 else -0.6) * 0.0016 * s
		anexo.add_child(sob)
		var grossa: float = float(par["sobrancelha"])
		# Sobrancelha em 3 segmentos com taper (grossa dentro, fina
		# na ponta) e arco por personagem: Marley reta e grossa,
		# Marquise arqueada, Josias grisalha. A escala antiga
		# (0.20) lia como traco fino mesmo com grossa=1.45.
		var arco: float = 0.0012
		if id == "marquise":
			arco = 0.0032
		elif id == "marley":
			arco = 0.0006
		var mat_sobr: Material = _mat_cor(
			cores.get("sobrancelha_cor", cabelo), 0.85)
		for seg: int in 3:
			var t_seg: float = float(seg - 1)  # -1 dentro, +1 ponta
			var sinal_seg: float = -1.0 if lado == 0 else 1.0
			var taper: float = 1.0 - 0.38 * maxf(t_seg, 0.0) \
				- 0.12 * maxf(-t_seg, 0.0)
			_peca(sob, "Fio%d" % seg, _esfera(0.0085 * s), mat_sobr,
				Vector3(sinal_seg * t_seg * 0.0105 * s,
					(arco * (1.0 - absf(t_seg)) - maxf(t_seg, 0.0) * 0.0022) * s,
					-0.0028 * s),
				Vector3(1.30 - 0.22 * maxf(t_seg, 0.0),
					0.34 * grossa * taper, 0.34),
				# Frente 200: fio deita na direcao do crescimento
				# (cabeca vertical, corpo inclinado, cauda fina).
				Vector3(0, sinal_seg * t_seg * 0.35,
					sinal_seg * (-t_seg * 0.12 - 0.10 - 0.16 * maxf(-t_seg, 0.0))))
		if detalhe:
			# Ruga da glabela + linha da testa solidarias a
			# sobrancelha (50B): descem/juntam na raiva, sobem na
			# surpresa — expressao com relevo, nao so o fio mexendo.
			var sinal_sob: float = -1.0 if lado == 0 else 1.0
			_peca(sob, "RugaGlabela" + suf.to_upper(), _esfera(0.006 * s),
				_mat_cor(pele.darkened(0.26), 0.7),
				Vector3(-sinal_sob * 0.0175 * s, -0.0035 * s, -0.0072 * s),
				Vector3(0.30, 1.15, 0.30), Vector3(0, 0, sinal_sob * 0.16))
			_peca(sob, "LinhaTesta" + suf.to_upper(), _esfera(0.008 * s),
				_mat_cor(pele.darkened(0.04), 0.7),
				Vector3(0, 0.0105 * s, -0.0082 * s),
				Vector3(1.45, 0.07, 0.25))
	# Boca: labios + linha escura que abre na fala.
	var boca := Node3D.new()
	boca.name = "Boca"
	var pb: Array = lm["boca"]
	boca.position = Vector3(float(pb[0]) * wx0, float(pb[1]) + 0.007, (float(pb[2]) + 0.003) * wz0) * s \
		- Vector3(0, 1.54 * s, 0.01 * s)
	anexo.add_child(boca)
	if detalhe:
		# Labios como pecas nomeadas (personagem.gd abre a fala por
		# LabioSuperior/Inferior/LinhaBoca; sem elas so a linha
		# mexia). Cheios no Marley/Marquise, finos no Josias,
		# cor por personagem, colados na superficie (z recuado).
		var cheio: float = clampf(float(par["labio"]), 0.0, 1.0)
		var larg_boca: float = float(par["boca_larg"])
		var mat_labio: Material = _mat_cor(
			cores.get("labio", pele.lerp(Color(0.58, 0.33, 0.30), 0.55)), 0.55)
		_peca(boca, "LabioSuperior", _esfera(0.010 * s), mat_labio,
			Vector3(0, 0.0032 * s, -0.0055 * s),
			Vector3(1.62 * larg_boca, 0.20 + 0.20 * cheio, 0.34))
		_peca(boca, "LabioInferior", _esfera(0.010 * s), mat_labio,
			Vector3(0, -0.0038 * s, -0.0050 * s),
			Vector3(1.48 * larg_boca, 0.24 + 0.26 * cheio, 0.38))
		var mat_boca := ShaderMaterial.new()
		var sh_boca := Shader.new()
		sh_boca.code = _SHADER_BOCA
		mat_boca.shader = sh_boca
		_peca(boca, "LinhaBoca", _esfera(0.010 * s), mat_boca,
			Vector3(0, -0.0004 * s, -0.0038 * s),
			Vector3(1.55 * larg_boca, 0.10, 0.30))
		# Cantos da boca com sombra propria e altura assimetrica
		# (sorriso de um lado so, boca de gente).
		for lado_canto: int in 2:
			var sinal_canto: float = -1.0 if lado_canto == 0 else 1.0
			_peca(boca, "CantoBoca" + ("E" if lado_canto == 0 else "D"),
				_esfera(0.0042 * s),
				_mat_cor((cores.get("labio", pele) as Color).darkened(0.35), 0.6),
				Vector3(sinal_canto * 0.0162 * larg_boca * s,
					float(par["assim"]) * sinal_canto * 0.0009 * s,
					-0.0042 * s),
				Vector3(0.75, 0.38, 0.32))
	if detalhe:
		# Frente 200: bochechas moveis (sobem no sorriso/fala via
		# personagem.gd), sulco do nariz que franze e arco do
		# cupido/filtro do labio superior.
		for lado_b200: int in 2:
			var sinal_b200: float = -1.0 if lado_b200 == 0 else 1.0
			_peca(anexo, "Bochecha" + ("E" if lado_b200 == 0 else "D"),
				_esfera(0.020 * s),
				_mat_cor(pele.lerp(Color(0.62, 0.36, 0.32),
					0.04 + 0.18 * float(cores.get("rubor", 0.05))), 0.60),
				Vector3(sinal_b200 * 0.052 * wx0, 1.678, 0.046 * wz0) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(1.05, 0.72, 0.26))
		_peca(anexo, "SulcoNariz", _esfera(0.009 * s),
			_mat_cor(pele.darkened(0.30), 0.68),
			Vector3(0, 1.716, 0.082 * wz0) * s
			- Vector3(0, 1.54 * s, 0.01 * s),
			Vector3(1.55, 0.30, 0.30))
		# 330) Asas do nariz moveis (personagem.gd dilata no
		# medo/esforco); largura segue o nariz da identidade.
		for lado_a500: int in 2:
			var sinal_a500: float = -1.0 if lado_a500 == 0 else 1.0
			_peca(anexo, "AsaNariz" + ("E" if lado_a500 == 0 else "D"),
				_esfera(0.0085 * s),
				_mat_cor(pele.darkened(0.10), 0.60),
				Vector3(sinal_a500 * 0.019 * float(par["nariz_larg"]) * wx0,
					1.684, 0.078 * wz0) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(0.85, 0.62, 0.55))
		for lado_c200: int in 2:
			var sinal_c200: float = -1.0 if lado_c200 == 0 else 1.0
			_peca(boca, "Cupido" + ("E" if lado_c200 == 0 else "D"),
				_esfera(0.0032 * s),
				_mat_cor((cores.get("labio", pele) as Color).lightened(0.10), 0.5),
				Vector3(sinal_c200 * 0.0042 * s, 0.0062 * s, -0.0038 * s),
				Vector3(0.85, 0.55, 0.35))
		_peca(boca, "FiltroLabio", _esfera(0.0045 * s),
			_mat_cor(pele.darkened(0.08), 0.65),
			Vector3(0, 0.0105 * s, -0.0085 * s),
			Vector3(0.34, 0.95, 0.22))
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
		var feminino_r: bool = _bool(op, "feminino", false) \
			or id in ["marquise", "vizinha"]
		var mat_concha: Material = _mat_cor(
			pele.darkened(0.18).lerp(Color(0.55, 0.30, 0.26), 0.12), 0.65)
		for lado_or: int in 2:
			var sinal_or: float = -1.0 if lado_or == 0 else 1.0
			var suf_or: String = "E" if lado_or == 0 else "D"
			var x_or: float = sinal_or * 0.087 * float(par["orelha"]) * wx_r
			var helice := TorusMesh.new()
			helice.inner_radius = 0.0155 * s
			helice.outer_radius = 0.0180 * s
			helice.rings = 20
			helice.ring_segments = 6
			_peca(anexo, "Helice" + suf_or, helice,
				_mat_cor(pele.darkened(0.04), 0.62),
				Vector3(x_or - sinal_or * 0.002, 1.730, 0.006) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(1.0, 0.50, 0.75),
				Vector3(0, 0, PI * 0.5 + sinal_or * 0.08))
			_peca(anexo, "Concha" + suf_or, _esfera(0.010 * s), mat_concha,
				Vector3(x_or - sinal_or * 0.004, 1.718, 0.008) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(0.32, 0.92, 0.62))
			_peca(anexo, "Lobulo" + suf_or, _esfera(0.0060 * s),
				_mat_cor(pele.darkened(0.04), 0.6),
				Vector3(x_or - sinal_or * 0.005, 1.696, 0.010) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(0.50, 0.95, 0.72))
			# Costeleta (50B): faixa afunilada na frente da orelha
			# ligando cabelo e barba (masculino; Marquise comprido
			# ja cobre a lateral).
			if not feminino_r and estilo != "careca":
				# 342) Comprimento da costeleta por identidade:
				# Amaric longa ligando na barba, Marley curta.
				var cost_comp500: float = 1.30
				match id:
					"amaric": cost_comp500 = 1.75
					"marley": cost_comp500 = 1.05
					"josias": cost_comp500 = 1.35
					"kaick": cost_comp500 = 1.50
				var mat_cost: Material = _mat_cor(
					cores.get("barba", cabelo) if id in ["amaric", "josias"]
					else cabelo, 0.88)
				_peca(anexo, "Costeleta" + suf_or, _esfera(0.009 * s),
					mat_cost,
					Vector3(sinal_or * 0.076 * float(par["orelha"]) * wx_r,
						1.722 - (cost_comp500 - 1.30) * 0.010, 0.031 * wz_r) * s
					- Vector3(0, 1.54 * s, 0.01 * s),
					Vector3(0.18, cost_comp500, 0.38), Vector3(0.06, 0, 0))
		# Pomo de adao (50B): relevo na garganta do masculino, por
		# identidade (Amaric forte, Kaick discreto, feminina nao tem).
		if not feminino_r:
			var pomo_f: float = 0.85
			match id:
				"amaric": pomo_f = 1.18
				"josias": pomo_f = 1.0
				"marley": pomo_f = 0.92
				"kaick": pomo_f = 0.72
			_peca(anexo, "PomoAdao", _esfera(0.010 * s),
				_mat_cor(pele.darkened(0.08), 0.62),
				Vector3(0, 1.559, 0.034 * wz_r) * s
				- Vector3(0, 1.54 * s, 0.01 * s),
				Vector3(1.05, 0.55, 0.28) * pomo_f)
	# Cabelo: o Mint ja traz cabelo texturizado; a camada extra da
	# identidade (franja ondulada, comprido, coque, cacheado).
	if detalhe:
		_cabelo_cap(anexo, estilo, id, cabelo, s)
		# Frente 200: fios soltos/baby hairs na linha frontal com
		# repartido por identidade (linha dura lia peruca).
		if estilo != "careca":
			var repartido200: float = 0.0
			match id:
				"marley": repartido200 = -0.30
				"amaric": repartido200 = 0.20
				"marquise": repartido200 = 0.45
				"kaick": repartido200 = -0.15
				"josias": repartido200 = 0.55
			for i200: int in 9:
				var t200: float = float(i200) / 8.0 * 2.0 - 1.0
				var alt200: float = 1.806 - 0.028 * t200 * t200 \
					+ 0.006 * sin(float(i200) * 2.7)
				_peca(anexo, "FioSolto%d" % i200, _esfera(0.0075 * s),
					_mat_cor(cabelo.lightened(0.06), 0.85),
					Vector3(t200 * 0.062 * wx0, alt200,
						(0.082 - 0.030 * t200 * t200) * wz0) * s
					- Vector3(0, 1.54 * s, 0.01 * s),
					Vector3(0.55, 1.25, 0.28),
					Vector3(0.25, 0, repartido200 + t200 * 0.35))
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
						cabelo.lerp(claro_l, 0.08 + 0.28 * t), 0.8)
					_peca(anexo, "CabeloLongo%d" % i, _esfera(0.056 * s),
						mat_mecha,
						Vector3(sin(t * 6.0) * 0.014, 1.75 - t * 0.50,
							-0.098 - t * 0.030) * s
						- Vector3(0, 1.54 * s, 0.01 * s),
						Vector3(1.12 - 0.25 * t, 1.35, 0.42))
				for lado_c: int in 2:
					var sx: float = -0.100 if lado_c == 0 else 0.100
					for j: int in 3:
						var tj: float = float(j) / 2.0
						# 343) Pontas afinam e ondulam mais embaixo
						# (mecha viva, nao coluna uniforme).
						_peca(anexo, "CabeloLado%d_%d" % [lado_c, j],
							_esfera(0.046 * s),
							_mat_cor(cabelo.lerp(claro_l, 0.08 + 0.30 * tj), 0.8),
							Vector3(sx + sin(tj * 6.5 + float(lado_c) * 1.7) * (0.006 + 0.010 * tj),
								1.66 - tj * 0.30, -0.038 + tj * 0.022) * s
							- Vector3(0, 1.54 * s, 0.01 * s),
							Vector3(0.42 - 0.17 * tj, 1.55 - 0.25 * tj, 0.5 - 0.14 * tj))
			"coque":
				_peca(anexo, "Coque", _esfera(0.048 * s),
					_mat_cor(cabelo.lerp(
						cores.get("cabelo_claro", cabelo), 0.18), 0.82),
					Vector3(0, 1.842, -0.072) * s - Vector3(0, 1.54 * s, 0.01 * s),
					Vector3(1.0, 0.88, 1.0))
	# Oculos do Kaick.
	if detalhe and (_bool(op, "oculos", false) or id == "kaick"):
		var mat_aro: Material = _mat_cor(Color(0.08, 0.08, 0.09), 0.4)
		for lado_o: int in 2:
			var suf_o: String = "e" if lado_o == 0 else "d"
			var po: Array = lm["olho_" + suf_o]
			var centro := Vector3(float(po[0]) * wx0, float(po[1]), (float(po[2]) + 0.006) * wz0) * s \
				- Vector3(0, 1.54 * s, 0.01 * s)
			var aro := TorusMesh.new()
			aro.inner_radius = 0.0215 * s
			aro.outer_radius = 0.0245 * s
			aro.rings = 24
			aro.ring_segments = 6
			# TorusMesh nasce deitado (anel no XZ): sem girar 90 graus
			# em X o aro ficava horizontal e sumia no rosto.
			_peca(anexo, "OculosAro%d" % lado_o, aro, mat_aro, centro,
				Vector3(1.08, 0.92, 1.0), Vector3(PI * 0.5, 0, 0))
			var mat_lente := StandardMaterial3D.new()
			mat_lente.albedo_color = Color(0.75, 0.85, 0.90, 0.16)
			mat_lente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_lente.roughness = 0.12
			_peca(anexo, "OculosLente%d" % lado_o, _esfera(0.0215 * s),
				mat_lente, centro, Vector3(1.08, 0.92, 0.10))
			var sx_o: float = -1.0 if lado_o == 0 else 1.0
			_peca(anexo, "OculosHaste%d" % lado_o,
				_caixa(Vector3(0.004, 0.004, 0.12) * s), mat_aro,
				centro + Vector3(sx_o * 0.027 * s, 0.004 * s, -0.055 * s), Vector3.ONE)
		_peca(anexo, "OculosPonte", _caixa(Vector3(0.024, 0.004, 0.004) * s),
			mat_aro, Vector3(0, 1.738, 0.110) * s - Vector3(0, 1.54 * s, 0.01 * s),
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
		var jb: Array = juntas_brutas.get(nomes[i], [0, 1, 0])
		var pos_junta := Vector3(float(jb[0]), float(jb[1]), float(jb[2])) * escala
		juntas[nomes[i]] = pos_junta
		var origem: Vector3 = pos_junta
		if pais[i] >= 0:
			var jp: Array = juntas_brutas.get(nomes[pais[i]], [0, 0, 0])
			origem = pos_junta - Vector3(float(jp[0]), float(jp[1]), float(jp[2])) * escala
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
		var jb2: Array = juntas_brutas.get(nomes[i], [0, 1, 0])
		var pos_j := Vector3(float(jb2[0]), float(jb2[1]), float(jb2[2])) * escala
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
		gola.inner_radius = (0.048 if feminino else 0.054) * escala
		gola.outer_radius = (0.082 if feminino else 0.094) * escala
		gola.rings = 28
		gola.ring_segments = 8
		var largura_gola: float = clampf(_num(op, "largura", 1.0), 0.8, 1.35)
		_peca(anexo_tronco, "GolaCamisa", gola,
			_mat_cor((cores["camisa"] as Color).darkened(0.22), 0.92),
			Vector3(0, (1.490 - 1.24) * escala, 0.008 * escala),
			Vector3(1.08 * largura_gola, 0.55, 1.18),
			Vector3(0.18, 0, 0))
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
		# Tendao do pescoco + clavicula (50B): relevo meio enterrado
		# na pele; pescoco/peito lisos liam manequim no close.
		var largura_tc: float = clampf(_num(op, "largura", 1.0), 0.7, 1.45)
		var volume_tc: float = clampf(_num(op, "volume", largura_tc), 0.7, 1.5)
		var wx_tc: float = largura_tc * (0.86 + 0.14 * volume_tc)
		var wz_tc: float = lerpf(1.0, wx_tc, 0.72)
		for lado_tc: int in 2:
			var sinal_tc: float = -1.0 if lado_tc == 0 else 1.0
			var suf_tc: String = "E" if lado_tc == 0 else "D"
			var de_t := Vector3(sinal_tc * 0.058 * wx_tc, 1.620, 0.000)
			var ate_t := Vector3(sinal_tc * 0.021 * wx_tc, 1.492,
				0.060 * wz_tc)
			var tendao := CapsuleMesh.new()
			tendao.radius = 0.0058 * escala
			tendao.height = de_t.distance_to(ate_t) * escala
			tendao.radial_segments = 8
			var mi_tendao := _peca(anexo_tronco, "TendaoPescoco" + suf_tc,
				tendao, _mat_cor((cores["pele"] as Color).darkened(0.13), 0.62),
				((de_t + ate_t) * 0.5 - Vector3(0, 1.24, 0)) * escala,
				Vector3.ONE)
			mi_tendao.quaternion = Quaternion(Vector3.UP,
				(ate_t - de_t).normalized())
			var de_c := Vector3(sinal_tc * 0.018 * wx_tc, 1.515,
				0.058 * wz_tc)
			var ate_c := Vector3(sinal_tc * 0.135 * wx_tc, 1.500,
				0.040 * wz_tc)
			var clav := CapsuleMesh.new()
			clav.radius = 0.0042 * escala
			clav.height = de_c.distance_to(ate_c) * escala
			clav.radial_segments = 8
			var mi_clav := _peca(anexo_tronco, "Clavicula" + suf_tc, clav,
				_mat_cor((cores["pele"] as Color).darkened(0.05), 0.58),
				((de_c + ate_c) * 0.5 - Vector3(0, 1.24, 0)) * escala,
				Vector3.ONE)
			mi_clav.quaternion = Quaternion(Vector3.UP,
				(ate_c - de_c).normalized())
		# Unhas (50B): lamina palida sobre a ponta de cada dedo.
		# As juntas dos dedos do conversor nao casam com a malha
		# (dedos apontam p/ fora, juntas p/ baixo): a posicao vem da
		# ponta medida na malha e a ancora e o osso base do dedo, com
		# offset ponta-junta — segue o mesmo skinning do vertice da
		# ponta quando o dedo flexiona.
		var mat_unha: Material = _mat_cor(
			Color(0.86, 0.74, 0.68).lerp(cores["pele"], 0.30), 0.35)
		var pontas_dedo: Array = [
			Vector3(0.345, 0.862, 0.045), Vector3(0.412, 0.849, 0.006),
			Vector3(0.416, 0.846, -0.018), Vector3(0.411, 0.852, -0.040),
			Vector3(0.404, 0.859, -0.062)] if not feminino else [
			Vector3(0.304, 0.859, 0.040), Vector3(0.306, 0.854, 0.012),
			Vector3(0.302, 0.852, -0.008), Vector3(0.294, 0.856, -0.028),
			Vector3(0.284, 0.864, -0.045)]
		for suf_unha: String in ["e", "d"]:
			var sinal_unha: float = -1.0 if suf_unha == "e" else 1.0
			for idx_unha: int in NOMES_DEDOS.size():
				var dedo_unha: String = NOMES_DEDOS[idx_unha]
				var anexo_dedo := BoneAttachment3D.new()
				anexo_dedo.name = "AnexoUnha" + dedo_unha + suf_unha
				anexo_dedo.bone_name = dedo_unha + "_" + suf_unha
				esqueleto.add_child(anexo_dedo)
				var jb_unha: Array = juntas_g[dedo_unha + "_" + suf_unha]
				var junta_base := Vector3(float(jb_unha[0]),
					float(jb_unha[1]), float(jb_unha[2]))
				var ponta: Vector3 = pontas_dedo[idx_unha] as Vector3
				ponta.x *= sinal_unha
				# Frente 200: unha proporcional ao dedo (polegar
				# larga, mindinho pequena), nao 10 clones.
				var tam_unha: float = [1.25, 1.0, 1.08, 0.95, 0.78][idx_unha]
				_peca(anexo_dedo,
					"Unha" + dedo_unha.capitalize() + suf_unha.to_upper(),
					_esfera(0.0055 * escala), mat_unha,
					(ponta - junta_base) * escala,
					Vector3(1.15, 0.36, 0.85) * tam_unha)
		# Colar fino com pingente do Marley (referencia), sem logo:
		# cordao inclinado acompanhando o peito, pingente encostado.
		if id == "marley":
			var mat_ouro: Material = _mat_cor(Color(0.74, 0.60, 0.32), 0.32)
			var cordao := TorusMesh.new()
			cordao.inner_radius = 0.068 * escala
			cordao.outer_radius = 0.0715 * escala
			cordao.rings = 32
			cordao.ring_segments = 6
			_peca(anexo_tronco, "Colar", cordao, mat_ouro,
				Vector3(0, (1.478 - 1.24) * escala, 0.018 * escala),
				Vector3(1.0, 1.0, 1.12), Vector3(0.38, 0, 0))
			_peca(anexo_tronco, "Pingente", _esfera(0.0095 * escala),
				mat_ouro,
				Vector3(0, (1.398 - 1.24) * escala, 0.122 * escala),
				Vector3(0.8, 1.15, 0.35))
	return {
		"raiz": raiz, "esqueleto": esqueleto, "ossos": ossos,
		"malhas": malhas,
		"triangulos": {"corpo": tris, "roupa": 0, "cabelo": 0, "total": tris},
		"altura_real": altura, "boca": rosto["boca"], "olhos": rosto["olhos"],
		"juntas": juntas, "escala": escala, "lod": lod,
		"triangulos_sombra": tris_sombra, "malhas_sombra": malhas_sombra,
	}
