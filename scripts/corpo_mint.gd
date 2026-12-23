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
// flat nos codigos (interpolar codigo passava pelas zonas do meio
// e desenhava costura branca/marrom); a MISTURA interpola: vertice
// de fronteira guarda zona2+mistura (conversor) e a fronteira
// pele/camisa/cabelo vira transicao de ~1 anel, sem dente de serra
// (nuca/ombro/cintura do print 23:45).
varying flat float zona;
varying flat float zona2;
varying float mistura;
void vertex() {
	zona = COLOR.r * 5.0;
	zona2 = COLOR.g * 5.0;
	mistura = COLOR.b;
}
vec4 cor_da_zona(float z, vec3 tex) {
	vec3 alvo = cor_pele.rgb; vec3 base = base0; float rug = 0.62;
	if (z > 0.5 && z < 1.5) { alvo = cor_camisa.rgb; base = base1; rug = 0.92; }
	else if (z > 1.5 && z < 2.5) { alvo = cor_calca.rgb; base = base2; rug = 0.94; }
	else if (z > 2.5 && z < 3.5) { alvo = cor_cabelo.rgb; base = base3; rug = 0.82; }
	else if (z > 4.5) { alvo = cor_barba.rgb; base = base0; rug = 0.95; }
	else if (z > 3.5) { alvo = cor_calcado.rgb; base = base4; rug = 0.70; }
	bool pele_z = z < 0.5;
	float forca = pele_z ? 1.0 : 0.96;
	vec3 lim_lo = pele_z ? vec3(0.93) : vec3(0.72);
	vec3 lim_hi = pele_z ? vec3(1.07) : vec3(1.28);
	vec3 razao = clamp(tex / max(base, vec3(0.04)), lim_lo, lim_hi);
	vec3 cor = mix(tex, alvo * razao, forca);
	if (z > 4.5) { cor = mix(cor, cor_pele.rgb, 0.38); }
	return vec4(cor, rug);
}
void fragment() {
	vec3 tex = texture(textura_difusa, UV).rgb;
	vec4 c1 = cor_da_zona(zona, tex);
	vec4 c2 = cor_da_zona(zona2, tex);
	vec4 cz = mix(c1, c2, clamp(mistura, 0.0, 0.55));
	vec3 cor = cz.rgb;
	vec3 orm = texture(textura_orm, UV).rgb;
	cor = mix(cor, vec3(0.42, 0.40, 0.37), sujeira * (0.25 + 0.3 * (1.0 - orm.r)));
	ALBEDO = cor;
	ROUGHNESS = clamp(cz.a * (0.82 + 0.36 * orm.g), 0.32, 1.0);
	METALLIC = 0.0;
	SPECULAR = zona < 0.5 ? 0.34 : 0.24;
	AO = mix(1.0, orm.r, 0.10);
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
	}
	match id:
		"marley":
			# Sobrancelha grossa, olho levemente caido, labio cheio,
			# bigode fino + cavanhaque no queixo, cabelo ondulado.
			p.merge({"mandibula": 1.04, "bochecha": 0.97, "testa": 0.35,
				"labio": 0.8, "queixo": 0.4, "sobrancelha": 1.45}, true)
		"amaric":
			# Forte/robusto, barba cheia com grisalho no queixo.
			p.merge({"mandibula": 1.10, "bochecha": 1.08, "testa": 0.2,
				"labio": 0.35, "sobrancelha": 1.25, "peito": 1.10,
				"ombro_extra": 1.08}, true)
		"marquise":
			# Rosto redondo, cabelo castanho ondulado comprido.
			p.merge({"mandibula": 0.96, "bochecha": 1.14, "labio": 0.45,
				"sobrancelha": 0.8, "quadril": 1.12, "peito": 1.08}, true)
		"josias":
			# Magro, rosto marcado, grisalho fino.
			p.merge({"mandibula": 0.94, "bochecha": 0.88, "testa": 0.15,
				"labio": 0.1, "sobrancelha": 0.9, "peito": 0.92}, true)
		"kaick":
			p.merge({"mandibula": 1.0, "bochecha": 0.98, "labio": 0.4,
				"sobrancelha": 1.15}, true)
		"vizinha":
			p.merge({"bochecha": 1.08, "sobrancelha": 0.85, "quadril": 1.08}, true)
	return p


static func _cores(op: Dictionary) -> Dictionary:
	var id: String = str(op.get("identidade", ""))
	var pele: Color = _cor(op, "pele", Color(0.70, 0.54, 0.44))
	var camisa: Color = _cor(op, "camisa", Color(0.31, 0.36, 0.41))
	var calca: Color = _cor(op, "calca", Color(0.24, 0.27, 0.36))
	var cabelo: Color = _cor(op, "cabelo", Color(0.09, 0.06, 0.04))
	var calcado: Color = _cor(op, "cor_calcado", Color(0.75, 0.73, 0.70))
	# Identidade corrige cor generica/errada das opcoes (foto = referencia).
	match id:
		"marley":
			pele = Color(0.64, 0.47, 0.36); cabelo = Color(0.10, 0.07, 0.05)
		"amaric":
			pele = Color(0.51, 0.36, 0.26); cabelo = Color(0.09, 0.07, 0.06)
			camisa = Color(0.40, 0.33, 0.24)
		"marquise":
			pele = Color(0.79, 0.61, 0.48); cabelo = Color(0.32, 0.19, 0.11)
			camisa = Color(0.22, 0.45, 0.42)  # verde-azulada, nunca cor de pele
		"josias":
			pele = Color(0.69, 0.53, 0.40); cabelo = Color(0.68, 0.68, 0.66)
			camisa = Color(0.58, 0.62, 0.68)
		"kaick":
			pele = Color(0.62, 0.45, 0.34); cabelo = Color(0.10, 0.08, 0.06)
		"vizinha":
			cabelo = Color(0.42, 0.36, 0.32); camisa = Color(0.55, 0.40, 0.42)
	if _bool(op, "contaminado", false):
		var lum: float = pele.get_luminance()
		pele = pele.lerp(Color(lum, lum, lum), 0.35) \
			.lerp(Color(0.60, 0.57, 0.50), _num(op, "palidez", 0.30))
	var barba: Color = cabelo
	if id == "amaric":
		barba = Color(0.32, 0.30, 0.29)
	elif id == "josias":
		barba = Color(0.52, 0.52, 0.50)
	return {"pele": pele, "camisa": camisa, "calca": calca,
		"cabelo": cabelo, "calcado": calcado, "barba": barba}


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
		# Barriga: empurra a frente do tronco.
		if barriga > 0.001 and v.z > 0.0:
			z += barriga * 0.65 * _gauss(y, 1.08, 0.20) * clampf(v.z / 0.12, 0.0, 1.0)
		# Rosto (y 1.54..1.90, frente +z).
		if y > 1.50:
			var frente: float = clampf(v.z / 0.10, 0.0, 1.0)
			x *= lerpf(1.0, float(par["mandibula"]), _gauss(y, 1.60, 0.055))
			x *= lerpf(1.0, float(par["bochecha"]), _gauss(y, 1.68, 0.06))
			z += float(par["testa"]) * 0.006 * _gauss(y, 1.775, 0.035) * frente
			z += float(par["labio"]) * 0.007 * _gauss(y, 1.645, 0.028) * frente \
				* (1.0 - clampf(absf(v.x) / 0.045, 0.0, 1.0))
			z += float(par["queixo"]) * 0.006 * _gauss(y, 1.585, 0.035) * frente
		saida[i] = Vector3(x * escala, y * escala, z * escala)
	return saida


static func _malha(modelo: Dictionary, lod: String, op: Dictionary,
		par: Dictionary, escala: float) -> ArrayMesh:
	var chave: String = "%s|%s|%s|%.3f|%.2f|%.2f|%.3f|%.2f" % [
		modelo["sexo"], lod, str(op.get("identidade", "")),
		_num(op, "altura", 1.78), _num(op, "largura", 1.0),
		_num(op, "volume", 1.0), _num(op, "barriga", 0.0),
		_num(op, "ombros", 1.0)]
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
			if quer_barba_m and v.y > 1.580 and v.y < 1.660 and v.z > 0.048 \
					and absf(v.x) < 0.082 \
					and not (v.y > 1.622 and absf(v.x) < 0.034 and v.z > 0.078):
				cor[i] = Color(1.0, 0, 0.30)
			elif quer_cav_m and ((v.y > 1.588 and v.y < 1.620 \
					and absf(v.x) < 0.036 and v.z > 0.050) \
					or (v.y > 1.660 and v.y < 1.674 and absf(v.x) < 0.024 \
					and v.z > 0.095)):  # cavanhaque em faixa + bigode fino
				cor[i] = Color(1.0, 0, 0.15)
	pos = _morph(pos, op, par, escala)
	var idx := PackedInt32Array()
	idx.resize(bruto_idx.size() / 4)
	for i: int in idx.size():
		idx[i] = bruto_idx.decode_u32(i * 4)
	var ossos := PackedInt32Array(); ossos.resize(nv * 4)
	var pesos := PackedFloat32Array(); pesos.resize(nv * 4)
	for i: int in nv * 4:
		ossos[i] = bruto_ossos[i]
		pesos[i] = float(bruto_pesos[i]) / 255.0
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = nor
	arrays[Mesh.ARRAY_TEX_UV] = uv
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
		sujeira: float) -> ShaderMaterial:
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
		"comprido": volume = 0.8
		"coque": volume = 0.6
		"social": volume = 0.95
	var centro := Vector3(0, 1.735, -0.004)
	var raios := Vector3(0.096, 0.104, 0.112) \
		+ Vector3.ONE * (0.002 + 0.006 * volume)
	var destaque: Color = cabelo.lerp(Color(0.52, 0.38, 0.24), 0.55)
	var forca_mecha: float = 0.35
	if id == "marley":
		forca_mecha = 0.45
	elif id == "marquise":
		forca_mecha = 0.5
	elif id == "josias":
		destaque = Color(0.82, 0.82, 0.80)
		forca_mecha = 0.45
	var seg: int = 48
	var aneis: int = 12
	var verts := PackedVector3Array()
	var cores := PackedColorArray()
	for anel: int in aneis + 1:
		var t: float = float(anel) / float(aneis)
		for j: int in seg + 1:
			var phi: float = float(j) / float(seg) * TAU
			var dirx: float = sin(phi)
			var dirz: float = cos(phi)  # phi 0 = frente (+z)
			var alpha_max: float = 1.22 - 0.34 * maxf(dirz, 0.0) \
				+ 0.42 * maxf(-dirz, 0.0)
			if estilo == "grisalho":
				alpha_max -= 0.22 * maxf(dirz, 0.0)  # entradas
			# Franja irregular: borda ondula so perto da linha.
			var franja: float = 0.022 * sin(phi * 5.0 + 1.3) \
				* smoothstep(0.75, 1.0, t) * maxf(dirz, 0.0)
			var alpha: float = t * alpha_max + franja
			var pos := centro + Vector3(sin(alpha) * dirx * raios.x,
				cos(alpha) * raios.y, sin(alpha) * dirz * raios.z)
			var cacho: float = 0.5 * sin(phi * 7.0 + alpha * 9.0) \
				+ 0.5 * sin(phi * 13.0 - alpha * 5.0 + 2.0)
			var normal_aprox: Vector3 = (pos - centro).normalized()
			pos += normal_aprox * (0.002 + 0.0075 * volume) \
				* cacho * t
			verts.append(pos * s - Vector3(0, 1.54 * s, 0.01 * s))
			var mecha: float = clampf(cacho * 0.5 + 0.5, 0.0, 1.0)
			cores.append(cabelo.lerp(destaque,
				mecha * mecha * forca_mecha * t * (1.0 - smoothstep(0.78, 1.0, t))))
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
	mat.roughness = 0.9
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
	var detalhe: bool = lod in ["perto", "medio"]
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
		olho.position = Vector3(float(p[0]), float(p[1]), float(p[2])) * s \
			- Vector3(0, 1.54 * s, 0.01 * s)
		anexo.add_child(olho)
		olhos.append(olho)
		if detalhe:
			# Olho de verdade, discreto: branco + iris castanha,
			# achatado na superficie. A calota/cilios antigos viravam
			# barra preta e olho fechado (print 22/12).
			# Iris da referencia: Marley/Marquise castanho-esverdeado
			# claro; demais castanho. Pecas recuadas p/ nao flutuar
			# no perfil (bits soltos no rosto do Josias, print 23:45).
			var cor_iris: Color = Color(0.36, 0.27, 0.13) \
				if id in ["marley", "marquise"] else Color(0.25, 0.15, 0.09)
			_peca(olho, "Globo", _esfera(0.0095 * s),
				_mat_cor(Color(0.88, 0.85, 0.80), 0.35),
				Vector3(0, 0, -0.009 * s), Vector3(1.15, 0.68, 0.4))
			_peca(olho, "Iris", _esfera(0.0062 * s),
				_mat_cor(cor_iris, 0.3),
				Vector3(0, 0.002 * s, -0.004 * s), Vector3(1.0, 1.0, 0.45))
			_peca(olho, "Palpebra", _esfera(0.013 * s), mat_pele,
				Vector3(0, 0.010 * s, -0.008 * s), Vector3(1.1, 0.34, 0.4))
		# Sobrancelha grossa/fina por identidade (expressao move o no).
		var sob := Node3D.new()
		sob.name = "SobrancelhaE" if lado == 0 else "SobrancelhaD"
		var ps: Array = lm["sobrancelha_" + suf]
		sob.position = Vector3(float(ps[0]), float(ps[1]), float(ps[2])) * s \
			- Vector3(0, 1.54 * s, 0.01 * s)
		anexo.add_child(sob)
		var grossa: float = float(par["sobrancelha"])
		# Sobrancelha em 3 segmentos achatados seguindo o arco
		# (caixa unica virava barra/graveto).
		for seg: int in 3:
			var t_seg: float = float(seg - 1)
			var sinal_seg: float = -1.0 if lado == 0 else 1.0
			_peca(sob, "Fio%d" % seg, _esfera(0.0085 * s), mat_cabelo,
				Vector3(t_seg * 0.010 * s,
					(0.0022 - absf(t_seg) * 0.0018) * s, -0.002 * s),
				Vector3(1.25, 0.20 * grossa, 0.30),
				Vector3(0, sinal_seg * t_seg * 0.35, sinal_seg * -t_seg * 0.10))
	# Boca: labios + linha escura que abre na fala.
	var boca := Node3D.new()
	boca.name = "Boca"
	var pb: Array = lm["boca"]
	boca.position = Vector3(float(pb[0]), float(pb[1]), float(pb[2])) * s \
		- Vector3(0, 1.54 * s, 0.01 * s)
	anexo.add_child(boca)
	if detalhe:
		# Labios da textura/morph; esfera sobreposta caia no queixo.
		# So a linha fina da boca p/ leitura da fala.
		_peca(boca, "LinhaBoca", _esfera(0.010 * s),
			_mat_cor(pele.lerp(Color(0.42, 0.20, 0.18), 0.65), 0.6),
			Vector3(0, -0.001 * s, -0.004 * s), Vector3(1.85, 0.16, 0.35))
	# Cabelo: o Mint ja traz cabelo texturizado; a camada extra da
	# identidade (franja ondulada, comprido, coque, cacheado).
	if detalhe:
		_cabelo_cap(anexo, estilo, id, cabelo, s)
		match estilo:
			"comprido":
				# Marquise: ondulado descendo pelas costas por fora da blusa.
				for i: int in 6:
					var t: float = float(i) / 5.0
					_peca(anexo, "CabeloLongo%d" % i, _esfera(0.058 * s),
						mat_cabelo,
						Vector3(sin(t * 5.0) * 0.018, 1.74 - t * 0.52, -0.105 - t * 0.04) * s
						- Vector3(0, 1.54 * s, 0.01 * s),
						Vector3(1.05, 1.55, 0.5))
				for lado_c: int in 2:
					var sx: float = -0.095 if lado_c == 0 else 0.095
					_peca(anexo, "CabeloLado%d" % lado_c, _esfera(0.05 * s),
						mat_cabelo,
						Vector3(sx, 1.60, -0.035) * s - Vector3(0, 1.54 * s, 0.01 * s),
						Vector3(0.4, 1.9, 0.55))
			"coque":
				_peca(anexo, "Coque", _esfera(0.052 * s), mat_cabelo,
					Vector3(0, 1.845, -0.075) * s - Vector3(0, 1.54 * s, 0.01 * s),
					Vector3.ONE)
	# Oculos do Kaick.
	if detalhe and (_bool(op, "oculos", false) or id == "kaick"):
		var mat_aro: Material = _mat_cor(Color(0.08, 0.08, 0.09), 0.4)
		for lado_o: int in 2:
			var suf_o: String = "e" if lado_o == 0 else "d"
			var po: Array = lm["olho_" + suf_o]
			var centro := Vector3(float(po[0]), float(po[1]), float(po[2]) + 0.004) * s \
				- Vector3(0, 1.54 * s, 0.01 * s)
			var aro := TorusMesh.new()
			aro.inner_radius = 0.022 * s
			aro.outer_radius = 0.0255 * s
			aro.rings = 20
			aro.ring_segments = 6
			_peca(anexo, "OculosAro%d" % lado_o, aro, mat_aro, centro, Vector3.ONE)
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

	var material: Material = _material(modelo, cores, sujeira)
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
		var gola := TorusMesh.new()
		gola.inner_radius = 0.058 * escala
		gola.outer_radius = 0.078 * escala
		gola.rings = 24
		gola.ring_segments = 8
		var largura_gola: float = clampf(_num(op, "largura", 1.0), 0.8, 1.35)
		_peca(anexo_tronco, "GolaCamisa", gola,
			_mat_cor((cores["camisa"] as Color).darkened(0.28), 0.92),
			Vector3(0, (1.525 - 1.24) * escala, 0.0),
			Vector3(1.05 * largura_gola, 0.45, 0.9),
			Vector3(1.35, 0, 0))
		# Colar fino com pingente do Marley (referencia nova), sem logo.
		if id == "marley":
			var mat_ouro: Material = _mat_cor(Color(0.72, 0.58, 0.30), 0.35)
			var cordao := TorusMesh.new()
			cordao.inner_radius = 0.076 * escala
			cordao.outer_radius = 0.080 * escala
			cordao.rings = 28
			cordao.ring_segments = 6
			_peca(anexo_tronco, "Colar", cordao, mat_ouro,
				Vector3(0, (1.472 - 1.24) * escala, 0.030 * escala),
				Vector3(1.0, 0.85, 1.0), Vector3(1.12, 0, 0))
			_peca(anexo_tronco, "Pingente", _esfera(0.010 * escala),
				mat_ouro,
				Vector3(0, (1.380 - 1.24) * escala, 0.140 * escala),
				Vector3(0.8, 1.15, 0.35))
	return {
		"raiz": raiz, "esqueleto": esqueleto, "ossos": ossos,
		"malhas": malhas,
		"triangulos": {"corpo": tris, "roupa": 0, "cabelo": 0, "total": tris},
		"altura_real": altura, "boca": rosto["boca"], "olhos": rosto["olhos"],
		"juntas": juntas, "escala": escala, "lod": lod,
		"triangulos_sombra": tris_sombra, "malhas_sombra": malhas_sombra,
	}
