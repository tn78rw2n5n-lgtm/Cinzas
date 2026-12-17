extends RefCounted
## Frente visual (D): fabrica procedural de materiais PBR, decals, feixes
## de luz, vento em vegetacao e sombras de contato. Tudo gerado em codigo
## (sem asset binario), com cache estatico e mipmaps + anisotropia.
##
## O que o renderer Mobile do Godot 4 suporta de verdade e e usado aqui:
## StandardMaterial3D completo (albedo/normal/roughness/metallic/AO/
## heightmap-parallax), fog de profundidade+altura, glow, ACES,
## ReflectionProbe, MSAA/FXAA (configuracoes.gd, frente E), MultiMesh,
## shaders espaciais. O que NAO existe no Mobile (docs oficiais
## "Overview of renderers"): SSAO, SSIL, SDFGI, VoxelGI, fog volumetrico,
## SSR, TAA, FSR1/FSR2, DLSS/XeSS, Nanite/virtual texturing/tessellation.
## Substitutos honestos: AO assado no material (canal R do ORM) + sombras
## de contato, feixes por shader aditivo, poeira em particulas, LOD por
## visibility_range (grupos expostos p/ frente E auditar/aplicar).
##
## Grupos expostos: "visual_detalhe" (decals/contato/detritos),
## "visual_feixe" (feixes+poeira de feixe), "visual_vento" (vegetacao
## com shader de vento; materiais double-sided auditaveis via
## registro_materiais()).

static var _cache_texturas: Dictionary = {}
static var _cache_materiais: Dictionary = {}
static var _materiais_parallax: Array = []  # p/ ligar/desligar por qualidade
static var _registro: Array = []  # [{nome, cull, parallax}] p/ auditoria (E)
static var _nivel_textura: int = -1  # resolvido 1x a partir do Config
static var _cache_malhas: Dictionary = {}  # grama/rocha/quad unitário
static var _quad_unitario: QuadMesh


## Quad 1x1 compartilhado: decal/feixe/quadro escalam o nó em vez de
## criar um QuadMesh por tamanho (dezenas de malhas iguais no mundo).
static func quad_unitario() -> QuadMesh:
	if _quad_unitario == null:
		_quad_unitario = QuadMesh.new()
		_quad_unitario.size = Vector2.ONE
	return _quad_unitario


# ============================================================ QUALIDADE
## Nivel efetivo (0 Baixa, 1 Media, 2 Alta) lido do autoload Config sem
## depender dele em tempo de parse (fallback Media). So leitura: quem
## manda nos niveis e a frente E (configuracoes.gd).
static func nivel() -> int:
	if _nivel_textura >= 0:
		return _nivel_textura
	_nivel_textura = 1
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var cfg: Node = arvore.root.get_node_or_null("Config")
		if cfg != null and cfg.has_method("nivel_atual"):
			_nivel_textura = clampi(int(cfg.call("nivel_atual")), 0, 2)
	return _nivel_textura


## Chamado quando a qualidade muda (mundo conecta em Config.qualidade_mudou):
## parallax e o item caro por pixel que da pra desligar sem recriar nada.
static func aplicar_qualidade(nivel_novo: int) -> void:
	for m: StandardMaterial3D in _materiais_parallax:
		m.heightmap_enabled = nivel_novo > 0
		m.heightmap_deep_parallax = nivel_novo >= 2
		# Deep parallax amostra a altura por camada: 12 -> 7 na Alta
		# (perto continua com relevo; o piso e visto de cima, rasante
		# so nas bordas) e 4 na Media (sem deep).
		m.heightmap_max_layers = 7 if nivel_novo >= 2 else 4
		m.heightmap_min_layers = 2


## Lista auditavel dos materiais criados (nome, cull_mode, parallax).
static func registro_materiais() -> Array:
	return _registro.duplicate()


static func _registrar(nome: String, m: BaseMaterial3D, parallax: bool) -> void:
	_registro.append({"nome": nome, "cull": m.cull_mode, "parallax": parallax,
		"transparente": m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED})


# ============================================================ CAMPOS
## Campo de ruido seamless 0..1 (FastNoiseLite em C++, rapido).
static func _campo(tamanho: int, frequencia: float, semente: int,
		tipo: int = FastNoiseLite.TYPE_SIMPLEX_SMOOTH, oitavas: int = 4) -> PackedFloat32Array:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = tipo
	ruido.frequency = frequencia
	ruido.fractal_octaves = oitavas
	ruido.fractal_gain = 0.55
	ruido.seed = semente
	var img: Image = ruido.get_seamless_image(tamanho, tamanho, false, false, false, 0.1)  # blending=true custa ~20x; toroidal ja e seamless
	img.convert(Image.FORMAT_R8)
	var dados: PackedByteArray = img.get_data()
	var campo := PackedFloat32Array()
	campo.resize(tamanho * tamanho)
	for i: int in campo.size():
		campo[i] = float(dados[i]) / 255.0
	return campo




static func _textura_de_dados(dados: PackedByteArray, tamanho: int, formato: int) -> ImageTexture:
	var img := Image.create_from_data(tamanho, tamanho, false, formato, dados)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Gera o conjunto PBR de uma superficie: albedo (cinza p/ multiplicar
## pela cor, ou colorido), normal derivada da altura, ORM empacotado
## (R=AO assado, G=roughness, B=metallic) e altura (parallax, opcional).
## Retorna Dictionary com as texturas (cacheado por tipo+tamanho).
static func conjunto(tipo: String) -> Dictionary:
	# Potencia de dois (128/96) em vez de 160/112: mipmap+repeat em
	# NPOT custa banda/cache no TBDR do A15 e a textura e ruido com
	# tiling — 128 vs 160 nao se percebe a 1 repeticao/1,4m. Baixa: 64.
	var tamanho: int = 128 if tipo in ["asfalto", "reboco", "concreto", "ceramica"] else 96
	if nivel() == 0:
		tamanho = 64
	var chave: String = tipo + "|" + str(tamanho)
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var semente: int = 7000 + tipo.hash() % 9000
	var base: PackedFloat32Array = _campo(tamanho, 0.035, semente)
	var medio: PackedFloat32Array = _campo(tamanho, 0.11, semente + 7)
	var fino: PackedFloat32Array = _campo(tamanho, 0.42, semente + 13, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var celula: PackedFloat32Array = PackedFloat32Array()
	if tipo in ["asfalto", "concreto", "calcada", "pedra", "terra", "folhagem", "madeira"]:
		celula = _campo(tamanho, 0.16, semente + 29, FastNoiseLite.TYPE_CELLULAR, 1)
	else:
		celula.resize(tamanho * tamanho)
	var altura := PackedFloat32Array()
	altura.resize(tamanho * tamanho)
	var albedo := PackedByteArray()
	albedo.resize(tamanho * tamanho * 3)
	var orm := PackedByteArray()
	orm.resize(tamanho * tamanho * 3)
	var com_altura: bool = tipo in ["asfalto", "concreto", "reboco", "ceramica", "pedra", "telha"]
	var col_aux := PackedFloat32Array()
	col_aux.resize(tamanho)
	var row_aux := PackedFloat32Array()
	row_aux.resize(tamanho)
	for k: int in tamanho:
		match tipo:
			"calcada":
				col_aux[k] = 1.0 if k % (tamanho / 2) < 3 else 0.0
				row_aux[k] = col_aux[k]
			"madeira":
				row_aux[k] = 1.0 if k % (tamanho / 4) < 2 else 0.0
			"ceramica":
				col_aux[k] = 1.0 if k % (tamanho / 4) < 1 else 0.0
				row_aux[k] = col_aux[k]
	for y: int in tamanho:
		var v: float = float(y) / float(tamanho)
		for x: int in tamanho:
			var i: int = y * tamanho + x
			var u: float = float(x) / float(tamanho)
			var b: float = base[i]
			var md: float = medio[i]
			var f: float = fino[i]
			var ce: float = celula[i]
			var h: float = 0.55
			var tom: float = 0.86  # multiplicador de albedo (cinza)
			var rug: float = 0.94
			var met: float = 0.0
			var cr: float = -1.0  # <0 = usa tom cinza
			var cg: float = -1.0
			var cb: float = -1.0
			match tipo:
				"asfalto":
					# Agregado fino + remendos escuros + rachaduras (ridged).
					var rachadura: float = smoothstep(0.93, 0.995, 1.0 - absf(md * 2.0 - 1.0))
					h = 0.5 + (f - 0.5) * 0.55 + (ce - 0.5) * 0.3 - rachadura * 0.45
					tom = 0.7 + f * 0.13 + (b - 0.5) * 0.2 - rachadura * 0.32
					tom *= 0.9 + 0.18 * smoothstep(0.35, 0.75, b)  # remendo
					rug = 0.97 - f * 0.08
				"concreto", "calcada":
					# Poros (celular invertido), manchas, juntas na calcada.
					var poro: float = smoothstep(0.94, 0.995, ce)
					h = 0.58 + (md - 0.5) * 0.16 + (f - 0.5) * 0.07 - poro * 0.14
					tom = 0.94 + (b - 0.5) * 0.13 + (f - 0.5) * 0.035 - poro * 0.05
					tom *= 0.93 + 0.13 * smoothstep(0.3, 0.8, md)  # umidade/mancha
					rug = 0.95 - poro * 0.1
					if tipo == "calcada":
						var junta: float = maxf(col_aux[x], row_aux[y])
						h -= junta * 0.3
						tom *= 1.0 - junta * 0.2
				"reboco":
					# Reboco pintado de casa brasileira: tinta quase lisa,
					# variacao so em mancha grande e MUITO sutil. O salpico
					# tipo granito (campo fino + normal forte) foi removido
					# a pedido do usuario; dano da era depois vem dos
					# decals (fuligem/rachadura/descascado), nao daqui.
					var descasca: float = smoothstep(0.88, 0.97, b + (md - 0.5) * 0.12)
					var fio: float = smoothstep(0.986, 0.999, 1.0 - absf(medio[i] * 2.0 - 1.0))
					h = 0.6 + (md - 0.5) * 0.06 + (f - 0.5) * 0.025 - descasca * 0.22 - fio * 0.12
					tom = 0.965 + (b - 0.5) * 0.07 + (f - 0.5) * 0.025
					tom = lerpf(tom, 0.88 + f * 0.05, descasca * 0.55)
					tom *= 1.0 - fio * 0.28
					tom *= 0.975 + 0.045 * smoothstep(0.25, 0.75, md)
					rug = 0.94
				"tinta":
					# Parede interna pintada: lisa de verdade. So respira
					# em escala grande (+-2%), sem grao, sem fio, sem mancha.
					h = 0.55 + (md - 0.5) * 0.035
					tom = 0.985 + (b - 0.5) * 0.035 + (md - 0.5) * 0.02
					rug = 0.92
				"madeira":
					# Fibra: aneis senoidais deformados por ruido + nos.
					var fibra: float = 0.5 + 0.5 * sin((u * 17.0 + (md - 0.5) * 3.2) * TAU)
					var no_madeira: float = smoothstep(0.78, 0.95, ce)
					h = 0.55 + (fibra - 0.5) * 0.16 + (f - 0.5) * 0.07 - no_madeira * 0.16
					tom = 0.9 + fibra * 0.13 + (b - 0.5) * 0.1 - no_madeira * 0.14
					if row_aux[y] > 0.0:  # junta entre tabuas
						h -= 0.22
						tom *= 0.74
					rug = 0.88 - fibra * 0.1
				"metal_ferrugem":
					# Chapa pintada/gasta + ferrugem alaranjada aspera.
					var ferrugem: float = smoothstep(0.58, 0.78, b + (md - 0.5) * 0.35)
					var risco: float = smoothstep(0.9, 0.99, f)
					h = 0.6 + (f - 0.5) * 0.2 - ferrugem * (0.25 + f * 0.3)
					var mistura_f: float = ferrugem * smoothstep(0.6, 0.9, md)
					cr = lerpf(lerpf(0.78, 0.52, ferrugem), 0.35, mistura_f)
					cg = lerpf(lerpf(0.8, 0.26, ferrugem), 0.18, mistura_f)
					cb = lerpf(lerpf(0.82, 0.13, ferrugem), 0.1, mistura_f)
					var brilho_m: float = 0.93 + f * 0.14 + risco * 0.15
					cr *= brilho_m
					cg *= brilho_m
					cb *= brilho_m
					rug = lerpf(0.42, 0.98, ferrugem)
					met = lerpf(0.85, 0.05, ferrugem)
				"telha":
					# Canais de telha (seno em x, fileiras em y) + musgo/terra.
					var canal: float = 0.5 + 0.5 * sin(u * TAU * 6.0)
					var fileira: float = fmod(v * 4.0, 1.0)
					h = 0.35 + canal * 0.45 + smoothstep(0.85, 1.0, fileira) * 0.2 + (f - 0.5) * 0.15
					tom = 0.9 + canal * 0.13 + (b - 0.5) * 0.15
					tom *= 1.0 - smoothstep(0.85, 1.0, fileira) * 0.2  # sombra da fileira
					var musgo: float = smoothstep(0.62, 0.85, md) * 0.5
					cr = lerpf(tom, 0.3, musgo)
					cg = lerpf(tom, 0.42, musgo)
					cb = lerpf(tom, 0.22, musgo)
					rug = 0.94
				"terra", "pedra":
					var pedra_c: float = smoothstep(0.45, 0.8, ce)
					h = 0.45 + (md - 0.5) * 0.36 + (f - 0.5) * 0.16 + pedra_c * 0.2
					tom = 0.7 + md * 0.22 + (f - 0.5) * 0.11
					tom *= 0.92 + 0.15 * smoothstep(0.3, 0.8, b)
					rug = 0.99
				"tecido":
					var trama: float = 0.5 + 0.5 * sin(u * TAU * 30.0) * sin(v * TAU * 30.0)
					h = 0.5 + (trama - 0.5) * 0.045 + (md - 0.5) * 0.06
					tom = 0.97 + trama * 0.03 + (b - 0.5) * 0.06  # desbotado leve
					rug = 1.0
				"ceramica":
					# Piso ceramico: placas 4x4, rejunte, trinca e sujeira.
					var rejunte: float = maxf(col_aux[x], row_aux[y])
					var placa: float = float(((x >> 5) * 7 + (y >> 5) * 13) % 5) / 5.0
					var trinca: float = smoothstep(0.986, 0.999, 1.0 - absf(b * 2.0 - 1.0))
					h = 0.66 + (f - 0.5) * 0.02 - rejunte * 0.12 - trinca * 0.1
					tom = 0.96 + placa * 0.03 + (f - 0.5) * 0.02
					tom = lerpf(tom, 0.88, rejunte)
					tom *= (1.0 - trinca * 0.28) * (0.95 + 0.09 * smoothstep(0.3, 0.8, md))
					rug = lerpf(0.34 + f * 0.14, 0.92, rejunte)
				"folhagem":
					# Massa de folhas: celulas = tufos, variacao verde seca.
					var tufo: float = ce
					h = 0.4 + tufo * 0.45 + (f - 0.5) * 0.3
					# Luminancia com leve tinta verde: a cor do material
					# (verde vivo, seco, vermelho do flamboyant) manda.
					var lum: float = (0.42 + tufo * 0.62) * (0.7 + f * 0.55)
					var seco_f: float = smoothstep(0.6, 0.9, b) * 0.5
					cr = lum * lerpf(0.72, 1.05, seco_f)
					cg = lum
					cb = lum * lerpf(0.62, 0.55, seco_f)
					rug = 0.98
				"tronco":
					var casca: float = 0.5 + 0.5 * sin((u * 18.0 + (md - 0.5) * 4.0) * TAU)
					h = 0.45 + casca * 0.4 + (f - 0.5) * 0.25
					tom = 0.7 + casca * 0.32 + (b - 0.5) * 0.17
					rug = 0.99
				_:  # generico (parede/tecido liso): sujeira suave
					h = 0.56 + (md - 0.5) * 0.1 + (f - 0.5) * 0.05
					tom = 0.965 + (b - 0.5) * 0.08 + (f - 0.5) * 0.035
					rug = 0.95
			altura[i] = clampf(h, 0.0, 1.0)
			if cr < 0.0:
				cr = tom
				cg = tom
				cb = tom
			albedo[i * 3] = int(clampf(cr, 0.0, 1.0) * 255.0)
			albedo[i * 3 + 1] = int(clampf(cg, 0.0, 1.0) * 255.0)
			albedo[i * 3 + 2] = int(clampf(cb, 0.0, 1.0) * 255.0)
			orm[i * 3 + 1] = int(clampf(rug, 0.0, 1.0) * 255.0)
			orm[i * 3 + 2] = int(clampf(met, 0.0, 1.0) * 255.0)
	# AO assado (cavidade via laplaciano da altura) + normal derivada +
	# bytes de altura, num loop so. Sem blur: barato e suficiente.
	var normal := PackedByteArray()
	normal.resize(tamanho * tamanho * 3)
	var alt_bytes := PackedByteArray()
	if com_altura:
		alt_bytes.resize(tamanho * tamanho)
	# Forca da normal e do AO assado por superficie: parede pintada
	# e tecido sao lisos (o 1.7 global era metade do granito);
	# asfalto/pedra mantem relevo, mas sem exagero.
	var forca: float = 1.3
	var escala_cavidade: float = 2.2
	match tipo:
		"tinta":
			forca = 0.2
			escala_cavidade = 0.4
		"reboco", "generico":
			forca = 0.35
			escala_cavidade = 0.9
		"tecido":
			forca = 0.38
			escala_cavidade = 0.8
		"madeira":
			forca = 0.7
			escala_cavidade = 1.4
		"ceramica":
			forca = 0.35
			escala_cavidade = 0.7
	for y: int in tamanho:
		var y_cima: int = ((y - 1 + tamanho) % tamanho) * tamanho
		var y_baixo: int = ((y + 1) % tamanho) * tamanho
		var y_meio: int = y * tamanho
		for x: int in tamanho:
			var i: int = y_meio + x
			var xl: float = altura[y_meio + ((x - 1 + tamanho) % tamanho)]
			var xr: float = altura[y_meio + ((x + 1) % tamanho)]
			var yu: float = altura[y_cima + x]
			var yd: float = altura[y_baixo + x]
			var cavidade: float = clampf(((xl + xr + yu + yd) * 0.25 - altura[i]) * escala_cavidade, 0.0, 0.6)
			orm[i * 3] = int((1.0 - cavidade) * 255.0)
			var nx: float = (xl - xr) * forca
			var ny: float = (yd - yu) * forca
			var inv: float = 1.0 / sqrt(nx * nx + ny * ny + 1.0)
			normal[i * 3] = int((nx * inv * 0.5 + 0.5) * 255.0)
			normal[i * 3 + 1] = int((ny * inv * 0.5 + 0.5) * 255.0)
			normal[i * 3 + 2] = int((inv * 0.5 + 0.5) * 255.0)
			if com_altura:
				alt_bytes[i] = int(altura[i] * 255.0)
	var resultado: Dictionary = {
		"albedo": _textura_de_dados(albedo, tamanho, Image.FORMAT_RGB8),
		"normal": _textura_de_dados(normal, tamanho, Image.FORMAT_RGB8),
		"orm": _textura_de_dados(orm, tamanho, Image.FORMAT_RGB8),
		"tamanho": tamanho,
	}
	if com_altura:
		resultado["altura"] = _textura_de_dados(alt_bytes, tamanho, Image.FORMAT_R8)
	_cache_texturas[chave] = resultado
	return resultado


# ============================================================ MATERIAIS
## Material PBR de superficie: cor multiplica o albedo procedural (exceto
## tipos coloridos: metal_ferrugem/folhagem/telha usam cor ~branca).
## `escala_uv`: repeticoes da textura; `triplanar`: escala em metros
## locais (superficies grandes sem esticar); `parallax`: heightmap
## (so superficies proximas planas; desligado na Baixa).
static func material_superficie(tipo: String, cor: Color, escala_uv: float = 2.0,
		triplanar: bool = false, parallax: bool = false, rugosidade_base: float = 1.0,
		escala_uv_y: float = -1.0) -> StandardMaterial3D:
	var chave: String = "sup|%s|%s|%.2f|%s|%s|%.2f|%.2f" % [tipo, cor.to_html(), escala_uv, triplanar, parallax, rugosidade_base, escala_uv_y]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var conj: Dictionary = conjunto(tipo)
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = conj["albedo"]
	m.normal_enabled = true
	m.normal_texture = conj["normal"]
	match tipo:
		"tinta":
			m.normal_scale = 0.12
		"reboco", "generico", "tecido", "ceramica":
			m.normal_scale = 0.3
		"madeira":
			m.normal_scale = 0.42
		_:
			m.normal_scale = 0.55
	m.roughness = rugosidade_base
	m.roughness_texture = conj["orm"]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = conj["orm"]
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = conj["orm"]
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	match tipo:
		"tinta":
			m.ao_light_affect = 0.15
		"reboco", "generico", "tecido":
			m.ao_light_affect = 0.35
		"madeira", "ceramica":
			m.ao_light_affect = 0.5
		_:
			m.ao_light_affect = 0.7
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * escala_uv
	else:
		# escala_uv_y separado: chao/asfalto planar com densidade igual
		# nos dois eixos sem pagar triplanar (3x amostras) na tela toda.
		m.uv1_scale = Vector3(escala_uv, escala_uv_y if escala_uv_y > 0.0 else escala_uv, 1.0)
	if parallax and conj.has("altura"):
		m.heightmap_enabled = nivel() > 0
		m.heightmap_texture = conj["altura"]
		m.heightmap_scale = 0.015
		m.heightmap_deep_parallax = nivel() >= 2
		m.heightmap_min_layers = 2
		m.heightmap_max_layers = 7 if nivel() >= 2 else 4
		_materiais_parallax.append(m)
	if cor.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache_materiais[chave] = m
	_registrar("superficie:" + tipo, m, parallax)
	return m


## Vidro sujo: transparente, reflexo do ambiente (IBL), sujeira na
## rugosidade (risco/escorrido) e normal fraca. Sem SSR (Mobile nao tem).
static func material_vidro(cor: Color) -> StandardMaterial3D:
	var chave: String = "vidro|" + cor.to_html()
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var conj: Dictionary = conjunto("generico")
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = conj["albedo"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.55
	m.roughness_texture = conj["orm"]
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 0.35
	m.normal_enabled = true
	m.normal_texture = conj["normal"]
	m.normal_scale = 0.25
	m.uv1_scale = Vector3(1.5, 1.5, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_materiais[chave] = m
	_registrar("vidro_sujo", m, false)
	return m


# ============================================================ DECALS
## Textura RGBA de decal procedural (alpha = forma). Tipos: mancha,
## rachadura, ferrugem (escorrido vertical), umidade, fuligem, oleo,
## pneu (faixa), grafite (tracos coloridos), descascado, impacto.
static func textura_decal(tipo: String) -> ImageTexture:
	var chave: String = "decal|" + tipo
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 96
	var semente: int = 31000 + tipo.hash() % 9000
	var b: PackedFloat32Array = _campo(tamanho, 0.03, semente)
	var md: PackedFloat32Array = _campo(tamanho, 0.1, semente + 7)
	var f: PackedFloat32Array = _campo(tamanho, 0.4, semente + 13, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3)
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)
	for y: int in tamanho:
		var v: float = float(y) / float(tamanho)
		for x: int in tamanho:
			var u: float = float(x) / float(tamanho)
			var i: int = y * tamanho + x
			var du: float = u - 0.5
			var dv: float = v - 0.5
			var d: float = sqrt(du * du + dv * dv) * 2.0
			var queda: float = clampf(1.0 - d, 0.0, 1.0)
			queda = queda * queda * (3.0 - 2.0 * queda)
			var alfa: float = 0.0
			var cor := Color(0.08, 0.07, 0.06)
			match tipo:
				"mancha", "oleo":
					alfa = queda * smoothstep(0.35, 0.8, b[i] + (md[i] - 0.5) * 0.4) * 0.75
					cor = Color(0.05, 0.05, 0.05) if tipo == "oleo" else Color(0.16, 0.13, 0.1)
				"rachadura":
					var linha: float = smoothstep(0.94, 0.995, 1.0 - absf(md[i] * 2.0 - 1.0))
					var linha2: float = smoothstep(0.96, 0.998, 1.0 - absf(b[i] * 2.0 - 1.0))
					alfa = maxf(linha, linha2 * 0.7) * queda * 0.9
					cor = Color(0.04, 0.04, 0.04)
				"ferrugem", "umidade":
					# Escorrido: faixa vertical com bordas de ruido.
					var faixa: float = smoothstep(0.42, 0.12, absf(u - 0.5) + (md[i] - 0.5) * 0.22)
					alfa = faixa * (1.0 - v * 0.72) * (0.35 + 0.65 * b[i]) * 0.8
					alfa *= smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.9, u) * smoothstep(0.0, 0.05, v) * smoothstep(1.0, 0.82, v)
					cor = Color(0.42, 0.22, 0.1) if tipo == "ferrugem" else Color(0.13, 0.16, 0.13)
				"fuligem":
					alfa = queda * (0.45 + 0.55 * md[i]) * 0.85
					cor = Color(0.03, 0.03, 0.03)
				"pneu":
					var faixa_p: float = smoothstep(0.3, 0.16, absf(u - 0.5))
					var sulco: float = 0.65 + 0.35 * sin(v * TAU * 22.0)
					alfa = faixa_p * sulco * smoothstep(0.0, 0.12, v) * smoothstep(1.0, 0.88, v) * 0.8
					cor = Color(0.04, 0.04, 0.04)
				"grafite":
					var traco: float = smoothstep(0.9, 0.99, 1.0 - absf(md[i] * 2.0 - 1.0))
					var traco2: float = smoothstep(0.92, 0.995, 1.0 - absf(b[i] * 2.0 - 1.0))
					alfa = maxf(traco, traco2) * queda * 0.85
					cor = Color(0.75, 0.2, 0.35).lerp(Color(0.15, 0.45, 0.8), 1.0 if b[i] >= 0.5 else 0.0)
				"descascado":
					alfa = smoothstep(0.58, 0.66, b[i] + (f[i] - 0.5) * 0.2) * queda * 0.9
					cor = Color(0.45, 0.38, 0.3) * (0.8 + f[i] * 0.4)
				"impacto":
					var anel: float = smoothstep(0.16, 0.05, absf(d - 0.45))
					var raios: float = smoothstep(0.93, 0.995, 1.0 - absf(f[i] * 2.0 - 1.0)) * queda
					alfa = maxf(anel * 0.38 * (0.35 + 0.65 * md[i]), raios * 0.8) * 0.9
					cor = Color(0.1, 0.09, 0.08)
				"contato":
					alfa = queda * 0.62
					cor = Color(0.02, 0.02, 0.02)
			dados[i * 4] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i * 4 + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i * 4 + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
			dados[i * 4 + 3] = int(clampf(alfa, 0.0, 1.0) * 255.0)
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


static func material_decal(tipo: String, intensidade: float = 1.0) -> StandardMaterial3D:
	var chave: String = "matdecal|%s|%.2f" % [tipo, intensidade]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = textura_decal(tipo)
	m.albedo_color = Color(1, 1, 1, intensidade)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.roughness = 0.96
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.render_priority = 1
	_cache_materiais[chave] = m
	_registrar("decal:" + tipo, m, false)
	return m


## Decal em plano (1-2cm fora da superficie, sem colisor). Decal node e
## suportado no Mobile, mas plano+shader e mais barato, sem limite de
## cluster e verificavel nas capturas locais (Compatibility nao tem Decal).
## rot_graus orienta o plano: chao = (-90, giro, 0); parede sul (+Z) = 0.
static func decal(pai: Node, tipo: String, pos: Vector3, rot_graus: Vector3,
		tamanho: Vector2, intensidade: float = 1.0, faixa_visivel: float = 48.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Decal_" + tipo
	mi.set_meta("rotulo", "Decal_" + tipo)
	mi.mesh = quad_unitario()
	mi.material_override = material_decal(tipo, intensidade)
	mi.position = pos
	mi.rotation_degrees = rot_graus
	mi.scale = Vector3(tamanho.x, tamanho.y, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = faixa_visivel
	mi.visibility_range_end_margin = 6.0
	mi.add_to_group("visual_detalhe")
	pai.add_child(mi)
	return mi


## Sombra de contato / AO de canto em lote (1 draw call): planos com
## gradiente radial escuro sob objetos e junto a paredes. `itens` =
## Array de [pos: Vector3, tamanho: Vector2, giro_y_graus: float].
static func sombras_contato(pai: Node, nome: String, itens: Array, intensidade: float = 0.85) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y  # orientação própria: não é o unitário +Z
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = itens.size()
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for i: int in itens.size():
		var item: Array = itens[i]
		var pos: Vector3 = item[0]
		var tam: Vector2 = item[1]
		var giro: float = deg_to_rad(float(item[2])) if item.size() > 2 else 0.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(tam.x, 1.0, tam.y)), pos))
		minimo = minimo.min(pos)
		maximo = maximo.max(pos)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.set_meta("rotulo", nome)
	mmi.multimesh = mm
	mmi.material_override = material_decal("contato", intensidade)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if itens.size() > 0:
		mmi.custom_aabb = AABB(minimo - Vector3(4, 2, 4), (maximo - minimo) + Vector3(8, 4, 8))
	mmi.visibility_range_end = 60.0
	mmi.visibility_range_end_margin = 8.0
	mmi.add_to_group("visual_detalhe")
	pai.add_child(mmi)
	return mmi


# ============================================================ FEIXES
const _SHADER_FEIXE: String = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.85, 0.62, 0.16);
uniform float intensidade = 1.0;
varying vec2 uv_local;
void vertex() { uv_local = UV; }
void fragment() {
	// UV.y: 0 na origem (janela/fresta), 1 na ponta. Bordas macias em x,
	// desvanecimento ao longo do comprimento e perto da camera (fresnel
	// invertido evita o plano "cortando" a vista).
	float borda = sin(uv_local.x * 3.14159);
	borda = borda * borda;
	float comprimento = pow(1.0 - uv_local.y, 1.6);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float suave = smoothstep(0.0, 0.45, facing);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * intensidade * borda * comprimento * suave;
}
"""

static var _shader_feixe: Shader


## Feixe de luz macio (volumetria fake): dois planos cruzados com shader
## aditivo. `origem` na fresta, `direcao` normalizada do sol, `comprimento`
## e `largura` em metros. Grupo visual_feixe (qualidade pode esconder).
static func feixe(pai: Node, origem: Vector3, direcao: Vector3, comprimento: float,
		largura: float, intensidade: float = 1.0, cor: Color = Color(1.0, 0.85, 0.62, 0.15)) -> Node3D:
	if _shader_feixe == null:
		_shader_feixe = Shader.new()
		_shader_feixe.code = _SHADER_FEIXE
	var raiz := Node3D.new()
	raiz.name = "FeixeLuz"
	raiz.set_meta("rotulo", "FeixeLuz")
	raiz.position = origem
	pai.add_child(raiz)
	# Eixo Y local aponta contra a direcao (UV.y cresce p/ ponta em -Y do quad
	# virado): orienta -Y local ao longo da direcao do feixe.
	var dir: Vector3 = direcao.normalized()
	var lado: Vector3 = dir.cross(Vector3.UP)
	if lado.length() < 0.05:
		lado = dir.cross(Vector3.RIGHT)
	lado = lado.normalized()
	var frente: Vector3 = lado.cross(dir).normalized()
	raiz.global_transform = Transform3D(Basis(lado, -dir, frente), origem)
	var chave_feixe: String = "feixe|%s|%.3f" % [cor.to_html(), intensidade]
	var mat: ShaderMaterial = _cache_materiais.get(chave_feixe) as ShaderMaterial
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _shader_feixe
		mat.set_shader_parameter("cor", cor)
		mat.set_shader_parameter("intensidade", intensidade)
		_cache_materiais[chave_feixe] = mat
	for giro: float in [0.0, PI * 0.5]:
		var mi := MeshInstance3D.new()
		mi.mesh = quad_unitario()
		mi.material_override = mat
		mi.position = Vector3(0, -comprimento * 0.5, 0)
		mi.rotation.y = giro
		mi.scale = Vector3(largura, comprimento, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 55.0
		mi.visibility_range_end_margin = 6.0
		raiz.add_child(mi)
	raiz.add_to_group("visual_feixe")
	return raiz


# ============================================================ VENTO
const _SHADER_VENTO: String = """
#define COM_NORMAL 1
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float forca_vento = 0.06;
uniform float altura_ref = 0.5;
uniform float escala_uv = 1.0;
uniform float alpha_corte = 0.0;
varying vec3 pos_mundo;
varying float fase;
void vertex() {
	// Fase por instancia a partir da posicao no mundo: dessincroniza sem
	// precisar de INSTANCE_CUSTOM; peso pela altura local (base fixa).
	vec4 origem_mundo = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	fase = origem_mundo.x * 1.37 + origem_mundo.z * 2.11;
	float peso = clamp(VERTEX.y / altura_ref, 0.0, 1.0);
	peso = peso * peso;
	float t = TIME * 1.6 + fase;
	// Rajada viajante: a onda atravessa o bairro (fase espacial), nao
	// so dessincroniza por instancia.
	float rajada = 0.55 + 0.45 * sin(TIME * 0.5 - (origem_mundo.x + origem_mundo.z) * 0.09 + fase * 0.12);
	vec2 balanco = vec2(sin(t) + 0.5 * sin(t * 2.7), cos(t * 0.83)) * forca_vento * rajada * peso;
	VERTEX.xz += balanco;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 tex = texture(tex_albedo, UV * escala_uv);
	ALBEDO = tex.rgb * tint.rgb * COLOR.rgb;
	// Translucidez fake de folha contra o sol (sem SSS no Mobile):
	// copa nao vira silhueta preta quando o sol esta atras dela.
	BACKLIGHT = ALBEDO * 0.45;
	ROUGHNESS = 0.97;
	SPECULAR = 0.18;
#if COM_NORMAL
	NORMAL_MAP = texture(tex_normal, UV * escala_uv).rgb;
	NORMAL_MAP_DEPTH = 0.55;
#endif
	if (alpha_corte > 0.0) {
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_corte;
	}
}
"""

static var _shader_vento: Shader
static var _shader_vento_sem_normal: Shader


## Material de vegetacao com vento dessincronizado por instancia.
## alpha_corte > 0 = alpha scissor (grama/folhas cruzadas).
static func material_vento(tipo: String, tint: Color, forca: float = 0.06,
		altura_ref: float = 0.5, escala_uv: float = 1.0, alpha_corte: float = 0.0,
		textura_albedo: Texture2D = null, com_normal: bool = true) -> ShaderMaterial:
	var chave_v: String = "vento|%s|%s|%.3f|%.2f|%.2f|%.2f|%s|%s" % [tipo, tint.to_html(), forca, altura_ref, escala_uv, alpha_corte, textura_albedo != null, com_normal]
	if _cache_materiais.has(chave_v):
		return _cache_materiais[chave_v]
	if _shader_vento == null:
		_shader_vento = Shader.new()
		_shader_vento.code = _SHADER_VENTO
		# Variante sem normal map: grama alpha-scissor e folha seca no
		# chao pagavam 1 amostra/pixel a toa (fill alto, relevo invisivel).
		_shader_vento_sem_normal = Shader.new()
		_shader_vento_sem_normal.code = _SHADER_VENTO.replace("#define COM_NORMAL 1", "#define COM_NORMAL 0")
	var conj: Dictionary = conjunto(tipo)
	var mat := ShaderMaterial.new()
	mat.shader = _shader_vento if com_normal else _shader_vento_sem_normal
	mat.set_shader_parameter("tex_albedo", textura_albedo if textura_albedo != null else conj["albedo"])
	mat.set_shader_parameter("tex_normal", conj["normal"])
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("forca_vento", forca)
	mat.set_shader_parameter("altura_ref", altura_ref)
	mat.set_shader_parameter("escala_uv", escala_uv)
	mat.set_shader_parameter("alpha_corte", alpha_corte)
	_cache_materiais[chave_v] = mat
	_registro.append({"nome": "vento:" + tipo, "cull": BaseMaterial3D.CULL_DISABLED,
		"parallax": false, "transparente": alpha_corte > 0.0})
	return mat


## Textura de tufo de grama (laminas procedurais, alpha) p/ planos cruzados.
static func textura_grama() -> ImageTexture:
	var chave: String = "grama_alpha"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 128
	var md: PackedFloat32Array = _campo(tamanho, 0.14, 9911)
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)  # nasce transparente
	var rng := RandomNumberGenerator.new()
	rng.seed = 1612
	# Laminas desenhadas direto no buffer: colunas estreitas que afinam
	# e entortam pro topo (46 laminas x 160 linhas, sem varrer a imagem).
	for lamina: int in 52:
		var base_u: float = rng.randf()
		var altura_l: float = rng.randf_range(0.55, 1.0)
		var entorta: float = rng.randf_range(-0.16, 0.16)
		var meia: float = rng.randf_range(0.008, 0.02)
		var tom_lamina: float = rng.randf()
		var linhas: int = int(altura_l * float(tamanho))
		for linha: int in linhas:
			var v: float = float(linha) / float(tamanho)  # 0 base, 1 topo
			var y: int = tamanho - 1 - linha
			var centro: float = base_u + entorta * v * v
			var meia_largura: float = meia * (1.0 - v / altura_l * 0.85)
			var x0: int = maxi(0, int((centro - meia_largura) * float(tamanho)))
			var x1: int = mini(tamanho - 1, int((centro + meia_largura) * float(tamanho)))
			for x: int in range(x0, x1 + 1):
				var i: int = y * tamanho + x
				var seco: float = smoothstep(0.45, 0.85, md[i])
				var brilho: float = 0.75 + tom_lamina * 0.55 + v * 0.3
				dados[i * 4] = int(clampf(lerpf(0.2, 0.52, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 1] = int(clampf(lerpf(0.4, 0.46, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 2] = int(clampf(lerpf(0.14, 0.22, seco) * brilho, 0.0, 1.0) * 255.0)
				dados[i * 4 + 3] = 255
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


## Malha de grama: dois planos cruzados (X) com UV 0..1, base em y=0.
static func malha_grama(largura: float = 0.55, altura: float = 0.42) -> ArrayMesh:
	var chave_g: String = "grama|%.3f|%.3f" % [largura, altura]
	if _cache_malhas.has(chave_g):
		return _cache_malhas[chave_g] as ArrayMesh
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	for ang: float in [0.0, PI * 0.5]:
		var dir := Vector3(cos(ang), 0, sin(ang)) * largura * 0.5
		var n := Vector3(-sin(ang), 0.35, cos(ang)).normalized()
		var cantos: Array = [
			[-dir, Vector2(0, 1)], [dir, Vector2(1, 1)],
			[dir + Vector3(0, altura, 0), Vector2(1, 0)],
			[-dir + Vector3(0, altura, 0), Vector2(0, 0)],
		]
		for idx: int in [0, 1, 2, 0, 2, 3]:
			verts.append(cantos[idx][0])
			normais.append(n)
			uvs.append(cantos[idx][1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_malhas[chave_g] = mesh
	return mesh


## Rocha subdividida e deslocada por ruido (substituto honesto de
## tessellation, que o Mobile nao tem): esfera segmentada com vertices
## empurrados e normais facetadas. Decorativo, sem colisor.
static func malha_rocha(raio: float = 0.32, semente: int = 4242) -> ArrayMesh:
	var chave_r: String = "rocha|%.3f|%d" % [raio, semente]
	if _cache_malhas.has(chave_r):
		return _cache_malhas[chave_r] as ArrayMesh
	var seg: int = 7
	var aneis: int = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var ruido := FastNoiseLite.new()
	ruido.frequency = 1.6
	ruido.seed = semente
	var pontos: Array = []  # [anel][seg] Vector3
	for a: int in aneis + 1:
		var phi: float = PI * float(a) / float(aneis)
		var linha: Array = []
		for s: int in seg:
			var theta: float = TAU * float(s) / float(seg)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var desloc: float = 1.0 + ruido.get_noise_3dv(dir * 1.8) * 0.38
			var p: Vector3 = dir * raio * desloc
			p.y *= 0.72
			linha.append(p)
		pontos.append(linha)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	for a: int in aneis:
		for s: int in seg:
			var s2: int = (s + 1) % seg
			var quad: Array = [pontos[a][s], pontos[a][s2], pontos[a + 1][s2], pontos[a + 1][s]]
			var uv_quad: Array = [Vector2(float(s) / seg, float(a) / aneis),
				Vector2(float(s + 1) / seg, float(a) / aneis),
				Vector2(float(s + 1) / seg, float(a + 1) / aneis),
				Vector2(float(s) / seg, float(a + 1) / aneis)]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[idx])
			var n1: Vector3 = (quad[1] - quad[0]).cross(quad[2] - quad[0]).normalized()
			var n2: Vector3 = (quad[2] - quad[0]).cross(quad[3] - quad[0]).normalized()
			for n: Vector3 in [n1, n1, n1, n2, n2, n2]:
				normais.append(n)
			for idx: int in [0, 1, 2, 0, 2, 3]:
				uvs.append(uv_quad[idx])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_malhas[chave_r] = mesh
	return mesh


static var _cache_copas: Dictionary = {}


## Copa irregular barata: esfera deslocada por ruido (silhueta nao e
## bola de sinuca), ~150 tris contra ~470 da SphereMesh 18x12, com cor
## de vertice (base escura -> topo claro + manchas) que o shader de
## vento multiplica — profundidade sem custo por pixel. Raio unitario;
## quem chama escala. 4 variantes cacheadas p/ fundir em MultiMesh.
static func malha_copa(variante: int) -> ArrayMesh:
	var v: int = absi(variante) % 4
	if _cache_copas.has(v):
		return _cache_copas[v]
	var seg: int = 11
	var aneis: int = 7
	var ruido := FastNoiseLite.new()
	ruido.frequency = 1.35
	ruido.fractal_octaves = 3
	ruido.seed = 5100 + v * 733
	var pontos: Array = []
	var cores_p: Array = []
	for a: int in aneis + 1:
		var phi: float = PI * float(a) / float(aneis)
		var linha: Array = []
		var linha_c: Array = []
		for s2: int in seg:
			var theta: float = TAU * float(s2) / float(seg)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var n1: float = ruido.get_noise_3dv(dir * 1.9)
			var n2: float = ruido.get_noise_3dv(dir * 4.2 + Vector3(9, 0, 0))
			var desloc: float = 1.0 + n1 * 0.24 + n2 * 0.09
			# Achata o polo inferior: copa apoia nos galhos, nao flutua.
			if dir.y < -0.55:
				desloc *= 0.82
			linha.append(dir * desloc)
			var altura_t: float = clampf(dir.y * 0.5 + 0.5, 0.0, 1.0)
			var brilho: float = lerpf(0.85, 1.38, altura_t) * (0.9 + n2 * 0.24)
			linha_c.append(Color(brilho * 0.94, brilho, brilho * 0.88))
		pontos.append(linha)
		cores_p.append(linha_c)
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	for a: int in aneis:
		for s2: int in seg:
			var s3: int = (s2 + 1) % seg
			var quad: Array = [pontos[a][s2], pontos[a][s3], pontos[a + 1][s3], pontos[a + 1][s2]]
			var quad_c: Array = [cores_p[a][s2], cores_p[a][s3], cores_p[a + 1][s3], cores_p[a + 1][s2]]
			var uv_quad: Array = [Vector2(float(s2) / seg, float(a) / aneis),
				Vector2(float(s3) / seg, float(a) / aneis),
				Vector2(float(s3) / seg, float(a + 1) / aneis),
				Vector2(float(s2) / seg, float(a + 1) / aneis)]
			for idx: int in [0, 1, 2, 0, 2, 3]:
				verts.append(quad[idx])
				# Normal suave aproximada: radial puxada pro centro.
				normais.append((quad[idx] as Vector3).normalized())
				uvs.append(uv_quad[idx])
				cores.append(quad_c[idx])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cores
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache_copas[v] = mesh
	return mesh


## Bytes estimados das texturas geradas (RGBA8/RGB8 + mipmaps), p/ relatorio.
static func bytes_texturas_estimados() -> int:
	var total: int = 0
	var vistos: Dictionary = {}
	for valor: Variant in _cache_texturas.values():
		var texturas: Array = []
		if valor is Dictionary:
			for t: Variant in (valor as Dictionary).values():
				if t is Texture2D:
					texturas.append(t)
		elif valor is Texture2D:
			texturas.append(valor)
		for tex: Texture2D in texturas:
			if vistos.has(tex.get_rid()):
				continue
			vistos[tex.get_rid()] = true
			var img: Image = tex.get_image()
			var bpp: int = 4
			if img != null:
				match img.get_format():
					Image.FORMAT_RGB8: bpp = 3
					Image.FORMAT_R8: bpp = 1
					Image.FORMAT_RG8: bpp = 2
			total += int(float(tex.get_width() * tex.get_height() * bpp) * 1.333)
	return total

# ============================================================ IMAGENS
## Quadros/fotos/poster e tela de TV desenhados em codigo (sem asset
## binario): cena simples mas reconhecivel — paisagem, familia, farol —
## em vez de retangulo colorido vazio. Sem grao/ruido (o usuario pediu
## parede lisa; quadro tambem nao salpica).

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (p - (a + ab * t)).length()


static func _elipse(p: Vector2, centro: Vector2, raios: Vector2) -> float:
	var d: Vector2 = (p - centro) / raios
	return d.length()


static func _retangulo(p: Vector2, centro: Vector2, metade: Vector2) -> bool:
	return absf(p.x - centro.x) < metade.x and absf(p.y - centro.y) < metade.y


## Textura de quadro por tipo: praia, familia, farol, campo, retrato, poster.
static func textura_quadro(tipo: String) -> ImageTexture:
	var chave: String = "quadro|" + tipo
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var retrato: bool = tipo in ["poster", "retrato"]
	var largura: int = 120 if retrato else 160
	var altura: int = 160 if retrato else 120
	var dados := PackedByteArray()
	dados.resize(largura * altura * 3)
	for y: int in altura:
		var v: float = float(y) / float(altura)
		for x: int in largura:
			var u: float = float(x) / float(largura)
			var p := Vector2(u, v)
			var cor := Color(0.8, 0.78, 0.72)
			match tipo:
				"praia":
					if v < 0.44:
						cor = Color(0.45, 0.68, 0.88).lerp(Color(0.92, 0.86, 0.66), v / 0.44)
					elif v < 0.72:
						cor = Color(0.16, 0.52, 0.6).lerp(Color(0.35, 0.72, 0.72), (v - 0.44) / 0.28)
						if sin(u * 90.0 + v * 160.0) > 0.92:
							cor = cor.lerp(Color.WHITE, 0.5)
					else:
						cor = Color(0.9, 0.8, 0.58).lerp(Color(0.82, 0.68, 0.44), (v - 0.72) / 0.28)
					if _elipse(p, Vector2(0.73, 0.26), Vector2(0.075, 0.1)) < 1.0:
						cor = Color(0.98, 0.85, 0.45)
					# Coqueiro torto a esquerda (tronco curvo + palmas).
					var tronco: float = _seg_dist(p, Vector2(0.16, 1.0), Vector2(0.24, 0.34))
					if tronco < 0.016:
						cor = Color(0.32, 0.24, 0.16)
					for ang: float in [-2.6, -2.0, -1.35, -0.7, -0.15]:
						var ponta := Vector2(0.24, 0.34) + Vector2(cos(ang), sin(ang) * 0.7) * 0.17
						if _seg_dist(p, Vector2(0.24, 0.34), ponta) < 0.012:
							cor = Color(0.16, 0.42, 0.2)
				"familia":
					cor = Color(0.74, 0.62, 0.48).lerp(Color(0.62, 0.5, 0.38), v)
					if _retangulo(p, Vector2(0.82, 0.3), Vector2(0.13, 0.24)):
						cor = Color(0.75, 0.84, 0.88)
					if v > 0.82:
						cor = Color(0.5, 0.38, 0.26)
					var pessoas: Array = [
						[0.24, 0.42, Color(0.55, 0.4, 0.3), Color(0.25, 0.38, 0.58), Color(0.1, 0.08, 0.06)],
						[0.44, 0.36, Color(0.68, 0.5, 0.38), Color(0.72, 0.36, 0.3), Color(0.16, 0.1, 0.07)],
						[0.62, 0.5, Color(0.62, 0.46, 0.34), Color(0.32, 0.52, 0.36), Color(0.09, 0.07, 0.05)],
						[0.79, 0.4, Color(0.5, 0.37, 0.28), Color(0.78, 0.68, 0.48), Color(0.55, 0.53, 0.5)],
					]
					for pessoa: Array in pessoas:
						var cx: float = pessoa[0]
						var topo: float = pessoa[1]
						# Ombros/tronco, cabeca e cabelo (cap so no topo).
						if _elipse(p, Vector2(cx, topo + 0.34), Vector2(0.098, 0.21)) < 1.0 and v > topo + 0.13:
							cor = pessoa[3]
						if _elipse(p, Vector2(cx, topo), Vector2(0.062, 0.098)) < 1.0:
							cor = pessoa[2]
						if _elipse(p, Vector2(cx, topo - 0.032), Vector2(0.066, 0.08)) < 1.0 and v < topo - 0.01:
							cor = pessoa[4]
				"farol":
					cor = Color(0.16, 0.2, 0.42).lerp(Color(0.92, 0.55, 0.32), clampf(v / 0.62, 0.0, 1.0))
					if v > 0.68:
						cor = Color(0.12, 0.3, 0.42).lerp(Color(0.2, 0.42, 0.5), (v - 0.68) / 0.32)
					var estrela: float = fposmod(sin(float(x * 37 + y * 91)) * 43758.5, 1.0)
					if v < 0.4 and estrela > 0.997:
						cor = Color(0.95, 0.95, 0.9)
					# Feixe de luz pra direita.
					if u > 0.34 and absf(v - (0.3 + (u - 0.34) * 0.16)) < 0.02 + (u - 0.34) * 0.09:
						cor = cor.lerp(Color(1.0, 0.9, 0.6), 0.45)
					# Torre afunilada com faixas vermelhas/brancas.
					if v > 0.3 and v < 0.82:
						var meia: float = lerpf(0.035, 0.065, (v - 0.3) / 0.52)
						if absf(u - 0.3) < meia:
							cor = Color(0.85, 0.3, 0.24) if int(v * 9.0) % 2 == 0 else Color(0.93, 0.9, 0.84)
					if _retangulo(p, Vector2(0.3, 0.27), Vector2(0.045, 0.04)):
						cor = Color(1.0, 0.88, 0.5)
					if _elipse(p, Vector2(0.3, 0.86), Vector2(0.2, 0.09)) < 1.0:
						cor = Color(0.2, 0.18, 0.16)
				"campo":
					cor = Color(0.55, 0.75, 0.9).lerp(Color(0.88, 0.9, 0.78), clampf(v / 0.5, 0.0, 1.0))
					var morro1: float = 0.52 + sin(u * 5.0) * 0.05
					var morro2: float = 0.68 + sin(u * 4.0 + 2.0) * 0.045
					if v > morro2:
						cor = Color(0.34, 0.58, 0.28)
					elif v > morro1:
						cor = Color(0.45, 0.66, 0.34)
					if _elipse(p, Vector2(0.16, 0.2), Vector2(0.06, 0.08)) < 1.0:
						cor = Color(0.98, 0.86, 0.48)
					# Casinha com telhado e arvore.
					if _retangulo(p, Vector2(0.66, 0.72), Vector2(0.09, 0.09)):
						cor = Color(0.92, 0.86, 0.72)
					if v > 0.56 and v < 0.65 and absf(u - 0.66) < (0.65 - v) * 1.5:
						cor = Color(0.72, 0.34, 0.22)
					if _retangulo(p, Vector2(0.66, 0.76), Vector2(0.025, 0.05)):
						cor = Color(0.4, 0.28, 0.18)
					if _seg_dist(p, Vector2(0.3, 0.86), Vector2(0.3, 0.6)) < 0.014:
						cor = Color(0.36, 0.26, 0.17)
					for centro_copa: Vector2 in [Vector2(0.3, 0.5), Vector2(0.22, 0.58), Vector2(0.38, 0.58)]:
						if _elipse(p, centro_copa, Vector2(0.09, 0.12)) < 1.0:
							cor = Color(0.22, 0.5, 0.24)
				"retrato":
					cor = Color(0.24, 0.42, 0.46).lerp(Color(0.16, 0.3, 0.36), v)
					if _elipse(p, Vector2(0.5, 0.46), Vector2(0.2, 0.36)) < 1.0:
						cor = Color(0.2, 0.13, 0.09)  # cabelo comprido
					if _elipse(p, Vector2(0.5, 0.94), Vector2(0.3, 0.26)) < 1.0:
						cor = Color(0.62, 0.3, 0.34)  # vestido
					if _elipse(p, Vector2(0.5, 0.42), Vector2(0.125, 0.19)) < 1.0:
						cor = Color(0.72, 0.54, 0.42)  # rosto
					if _elipse(p, Vector2(0.5, 0.3), Vector2(0.14, 0.13)) < 1.0 and v < 0.36:
						cor = Color(0.2, 0.13, 0.09)
				_:  # poster
					cor = Color(0.1, 0.14, 0.3).lerp(Color(0.3, 0.2, 0.42), v)
					if _elipse(p, Vector2(0.5, 0.44), Vector2(0.24, 0.32)) < 1.0:
						cor = Color(0.95, 0.58, 0.26)
					var montanha: float = 0.78 - absf(u - 0.3) * 0.55
					var montanha2: float = 0.84 - absf(u - 0.72) * 0.6
					if v > minf(montanha, montanha2):
						cor = Color(0.12, 0.16, 0.26)
					if v > 0.9:
						cor = Color(0.85, 0.72, 0.3) if int(u * 12.0) % 2 == 0 else Color(0.6, 0.24, 0.24)
			var i: int = (y * largura + x) * 3
			dados[i] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache_texturas[chave] = tex
	return tex


## Material de imagem (quadro/foto/poster/tela): albedo + emissao leve
## da mesma imagem pra cena ler no escuro sem virar lampada.
static func material_imagem(tex: Texture2D, energia: float = 0.14, rugosidade: float = 0.55, so_emissao: bool = false) -> StandardMaterial3D:
	var chave: String = "imagem|%d|%.2f|%.2f|%s" % [tex.get_rid().get_id(), energia, rugosidade, so_emissao]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	if so_emissao:
		m.albedo_color = Color.BLACK
	m.roughness = rugosidade
	m.emission_enabled = true
	# MULTIPLY: o padrao ADD soma a cor branca por cima da imagem
	# (tela de TV branca, quadro lavado nas capturas).
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color.WHITE
	m.emission_texture = tex
	m.emission_energy_multiplier = energia
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_materiais[chave] = m
	_registrar("imagem", m, false)
	return m


static func material_quadro(tipo: String) -> StandardMaterial3D:
	return material_imagem(textura_quadro(tipo), 0.05, 0.5)


## Tela do noticiario desenhada: estudio, mapa e apresentador de terno
## (ombros, camisa, gravata, cabelo) — nao mais esfera-ovo. A tarja e
## os textos AO VIVO/manchete continuam em geometria por cima.
static func textura_tv() -> ImageTexture:
	var chave: String = "tela_tv"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var largura: int = 256
	var altura: int = 160
	var dados := PackedByteArray()
	dados.resize(largura * altura * 3)
	for y: int in altura:
		var v: float = float(y) / float(altura)
		for x: int in largura:
			var u: float = float(x) / float(largura)
			var p := Vector2(u, v)
			# Estudio: gradiente azul + paineis verticais de luz.
			var cor: Color = Color(0.1, 0.2, 0.45).lerp(Color(0.2, 0.38, 0.68), 1.0 - v)
			if int(u * 14.0) % 3 == 0:
				cor = cor.lerp(Color(0.45, 0.65, 0.95), 0.35)
			if v > 0.84:
				cor = Color(0.08, 0.14, 0.32)
			# Painel do mapa a direita com massa de terra.
			if _retangulo(p, Vector2(0.76, 0.38), Vector2(0.19, 0.26)):
				cor = Color(0.16, 0.34, 0.55)
				for massa: Array in [[0.7, 0.3, 0.09, 0.13], [0.8, 0.42, 0.11, 0.15], [0.73, 0.52, 0.07, 0.09]]:
					if _elipse(p, Vector2(massa[0], massa[1]), Vector2(massa[2], massa[3])) < 1.0:
						cor = Color(0.35, 0.62, 0.38)
				if _elipse(p, Vector2(0.83, 0.47), Vector2(0.02, 0.03)) < 1.0:
					cor = Color(0.9, 0.3, 0.22)
			# Apresentador a esquerda: terno, camisa, gravata, rosto.
			var cx: float = 0.3
			if v > 0.52:
				var meia_ombro: float = lerpf(0.13, 0.21, clampf((v - 0.52) / 0.48, 0.0, 1.0))
				if absf(u - cx) < meia_ombro:
					cor = Color(0.1, 0.12, 0.22)
				if absf(u - cx) < lerpf(0.055, 0.015, clampf((v - 0.52) / 0.3, 0.0, 1.0)) and v < 0.84:
					cor = Color(0.92, 0.92, 0.9)
				if absf(u - cx) < 0.014 and v > 0.55 and v < 0.86:
					cor = Color(0.68, 0.16, 0.18)
			if _retangulo(p, Vector2(cx, 0.5), Vector2(0.028, 0.045)):
				cor = Color(0.66, 0.48, 0.36)
			for lado_orelha: float in [-1.0, 1.0]:
				if _elipse(p, Vector2(cx + lado_orelha * 0.062, 0.36), Vector2(0.014, 0.028)) < 1.0:
					cor = Color(0.72, 0.53, 0.4)
			if _elipse(p, Vector2(cx, 0.35), Vector2(0.062, 0.115)) < 1.0:
				cor = Color(0.78, 0.58, 0.44)
				# Sombra suave de um lado do rosto (volume sem grao).
				if u > cx + 0.03:
					cor = cor.darkened(0.12)
			if _elipse(p, Vector2(cx, 0.265), Vector2(0.066, 0.075)) < 1.0 and v < 0.315:
				cor = Color(0.14, 0.11, 0.09)
			for lado_olho: float in [-1.0, 1.0]:
				if _elipse(p, Vector2(cx + lado_olho * 0.026, 0.36), Vector2(0.008, 0.011)) < 1.0:
					cor = Color(0.12, 0.1, 0.09)
				if _seg_dist(p, Vector2(cx + lado_olho * 0.04, 0.335), Vector2(cx + lado_olho * 0.014, 0.33)) < 0.006:
					cor = Color(0.2, 0.15, 0.12)
			if _seg_dist(p, Vector2(cx - 0.02, 0.435), Vector2(cx + 0.02, 0.435)) < 0.006:
				cor = Color(0.55, 0.34, 0.28)
			# Pilula vermelha atras do texto AO VIVO (canto superior).
			if _retangulo(p, Vector2(0.145, 0.085), Vector2(0.115, 0.055)):
				cor = Color(0.78, 0.14, 0.12)
			var i: int = (y * largura + x) * 3
			dados[i] = int(clampf(cor.r, 0.0, 1.0) * 255.0)
			dados[i + 1] = int(clampf(cor.g, 0.0, 1.0) * 255.0)
			dados[i + 2] = int(clampf(cor.b, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache_texturas[chave] = tex
	return tex


static func material_tela_tv() -> StandardMaterial3D:
	return material_imagem(textura_tv(), 0.95, 0.35, true)


# ============================================================ FOLHAS (cards)
## Textura de aglomerado de folhas (alpha) p/ cards de copa profissional:
## ~240 elipses sobrepostas em tons de verde com sombra no miolo e luz na
## borda — a silhueta recortada do alpha-scissor substitui a "bola de
## massinha" das copas esféricas. 256² RGBA, gerada 1x e cacheada.
static func textura_folhas() -> ImageTexture:
	var chave: String = "folhas_alpha"
	if _cache_texturas.has(chave):
		return _cache_texturas[chave]
	var tamanho: int = 256
	var dados := PackedByteArray()
	dados.resize(tamanho * tamanho * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	# Folhas de tras pra frente: escuras e grandes primeiro, claras e
	# menores por cima (profundidade dentro do proprio card).
	for folha: int in 260:
		var t: float = float(folha) / 260.0
		var ang: float = rng.randf() * TAU
		var raio_c: float = pow(rng.randf(), 0.6) * 0.42
		var cx: float = 0.5 + cos(ang) * raio_c
		var cy: float = 0.5 + sin(ang) * raio_c * 0.92
		var rx: float = rng.randf_range(0.035, 0.085) * (1.15 - t * 0.4)
		var ry: float = rx * rng.randf_range(0.45, 0.7)
		var giro: float = rng.randf() * PI
		var cos_g: float = cos(giro)
		var sin_g: float = sin(giro)
		var luz: float = 0.72 + t * 0.85 + rng.randf_range(-0.1, 0.2)
		var seco: float = rng.randf() * 0.35
		var cr: float = clampf(lerpf(0.13, 0.42, seco) * luz, 0.0, 1.0)
		var cg: float = clampf(lerpf(0.3, 0.44, seco) * luz, 0.0, 1.0)
		var cb: float = clampf(lerpf(0.1, 0.16, seco) * luz, 0.0, 1.0)
		var x0: int = maxi(0, int((cx - rx * 1.4) * float(tamanho)))
		var x1: int = mini(tamanho - 1, int((cx + rx * 1.4) * float(tamanho)))
		var y0: int = maxi(0, int((cy - rx * 1.4) * float(tamanho)))
		var y1: int = mini(tamanho - 1, int((cy + rx * 1.4) * float(tamanho)))
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var dx: float = float(x) / float(tamanho) - cx
				var dy: float = float(y) / float(tamanho) - cy
				var lx: float = dx * cos_g + dy * sin_g
				var ly: float = -dx * sin_g + dy * cos_g
				var d: float = (lx * lx) / (rx * rx) + (ly * ly) / (ry * ry)
				if d < 1.0:
					var i: int = (y * tamanho + x) * 4
					var borda: float = 0.82 + 0.18 * (1.0 - d)
					dados[i] = int(cr * borda * 255.0)
					dados[i + 1] = int(cg * borda * 255.0)
					dados[i + 2] = int(cb * borda * 255.0)
					dados[i + 3] = 255
	var tex: ImageTexture = _textura_de_dados(dados, tamanho, Image.FORMAT_RGBA8)
	_cache_texturas[chave] = tex
	return tex


## Material dos cards de copa: vento por shader + alpha-scissor + cor de
## vertice (cada card com seu tom). altura_ref = y local onde o balanco
## satura (copa inteira balanca, tronco nao usa este material).
static func material_folhas(altura_ref: float = 2.0, forca: float = 0.045) -> ShaderMaterial:
	return material_vento("folhagem", Color.WHITE, forca, altura_ref, 1.0, 0.4,
		textura_folhas(), false)
