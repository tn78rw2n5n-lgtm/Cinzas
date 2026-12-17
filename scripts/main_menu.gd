extends Node3D
## Menu vivo e limpo: Praça Tenente Domingues Fontes ao entardecer, com o
## farol destruído da Farolândia no centro da rotatória, blocos de 4
## pavimentos (tipo Conjunto Augusto Franco) e silhuetas urbanas atrás,
## luminárias acesas/piscando, árvores balançando, folhas/papéis/poeira no
## vento, pássaros, fumaça distante, nuvens andando e o feixe do farol
## varrendo a praça com volumetria (shader fresnel + poeira dentro do cone).
## Texturas 100% procedurais em código (albedo/normal/roughness por ruído
## seamless, sem asset binário), com cache em user://: a primeira abertura
## gera e salva (zstd, nome = hash dos parâmetros + versão); as seguintes
## só carregam — sem o congelamento de gerar ~118 texturas toda vez. Só título + "Iniciar campanha"/"Opções"
## (opções persistidas intactas) e violino melancólico sintetizado + vento
## com rajadas + grilos baixinhos. Desempenho iPhone 13: MultiMesh para
## janelas/grama/detalhes, grupos de qualidade (particulas/vegetacao_densa/
## decor_distante/sol/ambiente) respeitando Baixa/Média/Alta/Automática.

const C := preload("res://scripts/construtor.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")

## Cache de texturas procedurais em disco. Subir a versão (ou mudar qualquer
## parâmetro de geração, que entra no hash do nome) invalida o cache antigo;
## diretórios de versões anteriores são apagados na primeira utilização.
const CACHE_TEX_VERSAO: int = 1
const CACHE_TEX_DIR: String = "user://cinzas_menu_tex_v1"
const CACHE_TEX_MAGIC: int = 0x31545A43  # "CZT1"
var _cache_disco_pronto: bool = false

## Centro da praça/rotatória (base do farol).
const PF := Vector3(5.0, 0.0, -13.0)
const CAM_BASE := Vector3(-9.8, 4.7, 17.8)
const CAM_ALVO := Vector3(3.6, 6.4, -12.0)

var _rng := RandomNumberGenerator.new()
var _tempo: float = 0.0
var _rajada: float = 0.5

var _camera: Camera3D
var _feixe: Node3D
var _spot_farol: SpotLight3D
var _brilho_farol: OmniLight3D
var _cones_feixe: Array = []  # [{mat: ShaderMaterial, base: float}]
var _lampada_farol_mat: StandardMaterial3D
var _glow_farol_mat: StandardMaterial3D

var _painel_opcoes: PanelContainer
var _clique: AudioStreamPlayer
var _vento_player: AudioStreamPlayer

# Vida ambiente animada no _process (listas pequenas, custo desprezível).
var _copas: Array = []       # [{no, fase, amp}]
var _nuvens: Array = []      # [{no, velocidade}]
var _passaros: Array = []    # [{no, centro, raio, altura, fase, velocidade, asa_e, asa_d}]
var _papeis: Array = []      # [{no, centro, raio, fase, velocidade}]
var _folhas_sistemas: Array = []  # [GPUParticles3D] p/ speed_scale na rajada
var _tv_materiais: Array = []     # [StandardMaterial3D] janelas com TV ligada
var _aviacao_mat: StandardMaterial3D
var _lampada_piscante_luz: OmniLight3D
var _lampada_piscante_mat: StandardMaterial3D
var _lampada_piscante_glow: StandardMaterial3D

# Caches de textura/material procedural e lotes de instâncias (MultiMesh).
var _cache_texturas: Dictionary = {}
var _cache_materiais: Dictionary = {}
var _inst: Dictionary = {}        # nome -> Array[Transform3D]
var _inst_cores: Dictionary = {}  # nome -> Array[Color]


func _ready() -> void:
	_rng.seed = 20261216
	_montar_ambiente()
	_montar_praca()
	_montar_farol()
	_montar_predios()
	_montar_vida()
	_fechar_instancias()
	_desligar_sombras_distantes()
	_montar_ui()
	_montar_audio()
	Config.qualidade_mudou.connect(_ao_mudar_qualidade)
	Config.aplicar_qualidade()


# ============================================================ AMBIENTE/LUZ
func _montar_ambiente() -> void:
	# Céu de entardecer empoeirado: azul profundo em cima, laranja queimado
	# no horizonte (pós-bomba, sem virar desenho animado).
	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.11, 0.16, 0.3)
	ceu_mat.sky_horizon_color = Color(0.76, 0.47, 0.33)
	ceu_mat.sky_curve = 0.09
	ceu_mat.ground_bottom_color = Color(0.07, 0.06, 0.05)
	ceu_mat.ground_horizon_color = Color(0.48, 0.36, 0.27)
	ceu_mat.ground_curve = 0.06
	ceu_mat.sun_angle_max = 14.0
	ceu_mat.sun_curve = 0.06
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Neblina atmosférica em profundidade (sem volumetria de Forward+:
	# o Mobile não tem; a profundidade vem do fog + feixe com shader).
	env.fog_enabled = true
	env.fog_light_color = Color(0.56, 0.46, 0.4)
	env.fog_light_energy = 0.9
	env.fog_sun_scatter = 0.28
	env.fog_density = 0.0095
	env.fog_sky_affect = 0.5
	env.fog_height = 6.0
	env.fog_height_density = 0.014
	# Pós moderado: ACES + glow contido (desligado na Baixa via grupo
	# "ambiente") + ajuste de cor cinematográfico.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 0.85
	env.glow_bloom = 0.06
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.85
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = env
	ambiente.add_to_group("ambiente")
	add_child(ambiente)

	# Sol baixo e quente vindo da esquerda/frente: doura as fachadas e o
	# farol, sombras longas atravessando a praça.
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-17.0, -50.0, 0.0)
	sol.light_color = Color(1.0, 0.7, 0.48)
	sol.light_energy = 1.02
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 80.0
	# Camera do menu e fixa: sombra ortogonal de passe unico cobre a praca
	# e a frente dos blocos sem pagar 2-4 splits por frame.
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.shadow_bias = 0.06
	sol.add_to_group("sol")
	add_child(sol)

	# Preenchimento frio do céu noturno chegando (contraste quente/frio),
	# sem sombra: só recorta silhuetas do lado oposto.
	var frio := DirectionalLight3D.new()
	frio.name = "CeuFrio"
	frio.rotation_degrees = Vector3(-34.0, 128.0, 0.0)
	frio.light_color = Color(0.42, 0.56, 0.86)
	frio.light_energy = 0.3
	frio.shadow_enabled = false
	add_child(frio)

	_camera = Camera3D.new()
	_camera.name = "CameraMenu"
	_camera.position = CAM_BASE
	_camera.fov = 47.0
	_camera.far = 260.0
	add_child(_camera)
	_camera.look_at(CAM_ALVO, Vector3.UP)


func _ao_mudar_qualidade(nivel: int) -> void:
	# Glow/partículas/vegetação/decor já são tratados pelos grupos em
	# configuracoes.gd; aqui só o que é específico do menu.
	if _spot_farol != null:
		# Sombra do feixe varrendo e o luxo da Alta; Media/Baixa mantem o
		# cone volumetrico e o pool de luz sem o passe extra.
		_spot_farol.shadow_enabled = nivel >= 2


# ================================================== TEXTURAS/MATERIAIS PBR
## Altura de ruído seamless (cinza 0..1) gerada na hora, sem asset.
## É a parte cara da geração (~90ms num 256² nesta VM): por isso albedo e
## normal compartilham a MESMA altura (antes cada um gerava a sua, idêntica)
## e o resultado final vai pro cache em disco.
func _altura_ruido(tamanho: int, frequencia: float, semente: int, oitavas: int = 4) -> Image:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = frequencia
	ruido.fractal_octaves = oitavas
	ruido.fractal_gain = 0.55
	ruido.seed = semente
	return ruido.get_seamless_image(tamanho, tamanho, false, false, true, 0.12)


# ------------------------------------------------- cache em disco (user://)
## Nome do arquivo = hash de TODOS os parâmetros de geração + versão:
## mudou cor/frequência/semente/tamanho/força, o nome muda e a textura é
## regenerada; o arquivo velho fica órfão até a troca de versão limpar.
func _caminho_cache(parametros: String) -> String:
	return CACHE_TEX_DIR + "/" + parametros.sha256_text().substr(0, 20) + ".czt"


func _preparar_cache_disco() -> void:
	if _cache_disco_pronto:
		return
	_cache_disco_pronto = true
	DirAccess.make_dir_recursive_absolute(CACHE_TEX_DIR)
	# Limpa caches de versões anteriores (prefixo exclusivo deste menu).
	var raiz := DirAccess.open("user://")
	if raiz == null:
		return
	for nome_dir: String in raiz.get_directories():
		if nome_dir.begins_with("cinzas_menu_tex_v") and "user://" + nome_dir != CACHE_TEX_DIR:
			var caminho_dir: String = "user://" + nome_dir
			for arquivo: String in DirAccess.get_files_at(caminho_dir):
				DirAccess.remove_absolute(caminho_dir + "/" + arquivo)
			DirAccess.remove_absolute(caminho_dir)


func _bytes_por_pixel(formato: Image.Format) -> int:
	match formato:
		Image.FORMAT_R8:
			return 1
		Image.FORMAT_RG8:
			return 2
		Image.FORMAT_RGB8:
			return 3
		_:
			return 4


## Carrega do cache se existir e conferir (magic/tamanho/formato/bytes).
## Qualquer divergência (arquivo truncado de um fechamento no meio da
## primeira geração, parâmetro mudado etc.) devolve null e quem chamou
## regenera e sobrescreve — nunca quebra o menu.
func _carregar_cache(parametros: String, tamanho: int, formato: Image.Format) -> ImageTexture:
	_preparar_cache_disco()
	var caminho: String = _caminho_cache(parametros)
	if not FileAccess.file_exists(caminho):
		return null
	var bruto: PackedByteArray = FileAccess.get_file_as_bytes(caminho)
	if bruto.size() < 21 or bruto.decode_u32(0) != CACHE_TEX_MAGIC:
		return null
	var esperado: int = tamanho * tamanho * _bytes_por_pixel(formato)
	if bruto.decode_u32(4) != tamanho or bruto.decode_u32(8) != tamanho \
			or bruto.decode_u32(12) != int(formato) or bruto.decode_u32(16) != esperado:
		return null
	var dados: PackedByteArray = bruto.slice(20).decompress(esperado, FileAccess.COMPRESSION_ZSTD)
	if dados.size() != esperado:
		return null
	var img: Image = Image.create_from_data(tamanho, tamanho, false, formato, dados)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Salva a imagem base (sem mipmaps, que são refeitos na carga) comprimida
## em zstd, via arquivo temporário + rename: se o app fechar no meio, o
## cache nunca fica com arquivo pela metade no nome final. Falha de escrita
## (sem espaço/permissão) é silenciosa: a textura gerada já está em uso.
func _salvar_cache(parametros: String, img: Image) -> void:
	_preparar_cache_disco()
	var dados: PackedByteArray = img.get_data()
	var cabecalho := PackedByteArray()
	cabecalho.resize(20)
	cabecalho.encode_u32(0, CACHE_TEX_MAGIC)
	cabecalho.encode_u32(4, img.get_width())
	cabecalho.encode_u32(8, img.get_height())
	cabecalho.encode_u32(12, int(img.get_format()))
	cabecalho.encode_u32(16, dados.size())
	var caminho: String = _caminho_cache(parametros)
	var temporario: String = caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_buffer(cabecalho)
	arquivo.store_buffer(dados.compress(FileAccess.COMPRESSION_ZSTD))
	arquivo.close()
	if DirAccess.rename_absolute(temporario, caminho) != OK:
		DirAccess.remove_absolute(temporario)


func _textura_de_imagem(parametros: String, img: Image) -> ImageTexture:
	_salvar_cache(parametros, img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------- imagens procedurais
## Albedo em 3 tons a partir da altura (fórmula original, pixel a pixel).
func _img_albedo(altura: Image, cor_escura: Color, cor_media: Color, cor_clara: Color) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGB8)
	for y: int in tamanho:
		for x: int in tamanho:
			var v: float = altura.get_pixel(x, y).r
			var cor: Color
			if v < 0.55:
				cor = cor_escura.lerp(cor_media, smoothstep(0.08, 0.55, v))
			else:
				cor = cor_media.lerp(cor_clara, smoothstep(0.55, 0.96, v))
			img.set_pixel(x, y, cor)
	return img


## Normal RG8: o shader reconstrói o Z a partir de X/Y, então guardar o
## terceiro canal era 1/3 de memória à toa (conferido na captura: idêntica).
func _img_normal(altura: Image, forca: float) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RG8)
	for y: int in tamanho:
		for x: int in tamanho:
			var xl: float = altura.get_pixel((x - 1 + tamanho) % tamanho, y).r
			var xr: float = altura.get_pixel((x + 1) % tamanho, y).r
			var yu: float = altura.get_pixel(x, (y - 1 + tamanho) % tamanho).r
			var yd: float = altura.get_pixel(x, (y + 1) % tamanho).r
			var n := Vector3((xl - xr) * forca, (yd - yu) * forca, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, 0.0))
	return img


## Rugosidade R8 em meia resolução: o material só lê o canal vermelho e a
## variação é suave/baixa frequência — metade do tamanho com o dobro da
## frequência mantém o mesmo padrão (frequência × tamanho constante).
func _img_rugosidade(altura: Image, minimo: float, maximo: float) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_R8)
	for y: int in tamanho:
		for x: int in tamanho:
			var v: float = lerpf(minimo, maximo, altura.get_pixel(x, y).r)
			img.set_pixel(x, y, Color(v, 0.0, 0.0))
	return img


## Material PBR procedural completo: albedo 3 tons + normal do mesmo ruído
## + roughness variando (ferrugem áspera, ferro liso etc.). Com cache em
## disco quente, nenhuma altura é gerada: as três texturas só carregam.
func _material(chave: String, cor_escura: Color, cor_media: Color, cor_clara: Color,
		frequencia: float, semente: int, uv: Vector2, rugosidade: float,
		metalico: float = 0.0, normal_forca: float = 1.4, tamanho: int = 128) -> StandardMaterial3D:
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var rug_min: float = clampf(rugosidade - 0.22, 0.05, 1.0)
	var rug_max: float = clampf(rugosidade + 0.12, 0.05, 1.0)
	var tam_rug: int = maxi(32, tamanho / 2)
	var param_albedo: String = "v%d|albedo|%d|%.6f|%d|%s|%s|%s" % [CACHE_TEX_VERSAO,
		tamanho, frequencia, semente, cor_escura.to_html(), cor_media.to_html(), cor_clara.to_html()]
	var param_normal: String = "v%d|normal|%d|%.6f|%d|%.4f" % [CACHE_TEX_VERSAO,
		tamanho, frequencia, semente, normal_forca]
	var param_rug: String = "v%d|rug|%d|%.6f|%d|%.4f|%.4f" % [CACHE_TEX_VERSAO,
		tam_rug, frequencia, semente, rug_min, rug_max]
	var tex_albedo: ImageTexture = _carregar_cache(param_albedo, tamanho, Image.FORMAT_RGB8)
	var tex_normal: ImageTexture = _carregar_cache(param_normal, tamanho, Image.FORMAT_RG8)
	if tex_albedo == null or tex_normal == null:
		var altura: Image = _altura_ruido(tamanho, frequencia, semente)
		if tex_albedo == null:
			tex_albedo = _textura_de_imagem(param_albedo,
				_img_albedo(altura, cor_escura, cor_media, cor_clara))
		if tex_normal == null:
			tex_normal = _textura_de_imagem(param_normal, _img_normal(altura, normal_forca))
	var tex_rug: ImageTexture = _carregar_cache(param_rug, tam_rug, Image.FORMAT_R8)
	if tex_rug == null:
		# Meia resolução, frequência dobrada em relação à original
		# (frequencia * 1.7 no tamanho cheio): mesmo padrão, 1/12 dos bytes.
		var altura_rug: Image = _altura_ruido(tam_rug, frequencia * 3.4, semente + 31)
		tex_rug = _textura_de_imagem(param_rug, _img_rugosidade(altura_rug, rug_min, rug_max))
	_cache_texturas[chave] = tex_albedo
	_cache_texturas[chave + "|normal"] = tex_normal
	_cache_texturas[chave + "|rug"] = tex_rug
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex_albedo
	m.normal_enabled = true
	m.normal_texture = tex_normal
	m.normal_scale = 0.85
	m.roughness = 1.0
	m.roughness_texture = tex_rug
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic = metalico
	m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_materiais[chave] = m
	return m


func _mat_simples(cor: Color, rugosidade: float = 0.92, metalico: float = 0.0, emissao: float = 0.0) -> StandardMaterial3D:
	return C.material(cor, rugosidade, metalico, emissao)


## Textura radial suave (halo de lâmpada/poeira brilhante), gerada em código.
## Gradiente macio: 64² com a mesma fórmula é visualmente igual ao 128².
func _tex_radial() -> ImageTexture:
	if _cache_texturas.has("radial"):
		return _cache_texturas["radial"] as ImageTexture
	var parametros: String = "v%d|radial|64" % CACHE_TEX_VERSAO
	var tex: ImageTexture = _carregar_cache(parametros, 64, Image.FORMAT_RGBA8)
	if tex == null:
		var tamanho: int = 64
		var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGBA8)
		for y: int in tamanho:
			for x: int in tamanho:
				var d: float = Vector2(float(x) / float(tamanho) - 0.5, float(y) / float(tamanho) - 0.5).length() * 2.0
				var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.4)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		tex = _textura_de_imagem(parametros, img)
	_cache_texturas["radial"] = tex
	return tex


func _mat_halo(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = _tex_radial()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.no_depth_test = false
	return m


# ======================================================= GEOMETRIA BÁSICA
func _caixa(pai: Node, nome: String, pos: Vector3, tamanho: Vector3,
		material: Material, rot_graus: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_graus
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node, nome: String, pos: Vector3, raio_topo: float, raio_base: float,
		altura: float, material: Material, rot_graus: Vector3 = Vector3.ZERO,
		segmentos: int = 14) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = segmentos
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_graus
	pai.add_child(mi)
	return mi


func _esfera(pai: Node, nome: String, pos: Vector3, raio: float, material: Material,
		escala: Vector3 = Vector3.ONE, segmentos: int = 14) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = segmentos
	mesh.rings = maxi(6, segmentos * 2 / 3)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _halo(pai: Node, pos: Vector3, tamanho: float, cor: Color) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(tamanho, tamanho)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = quad
	mi.material_override = _mat_halo(cor)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


# ==================================================== INSTÂNCIAS (1 draw)
func _instanciar(nome: String, transformacao: Transform3D, cor: Color = Color.WHITE, com_cor: bool = false) -> void:
	if not _inst.has(nome):
		_inst[nome] = []
		_inst_cores[nome] = []
	(_inst[nome] as Array).append(transformacao)
	if com_cor:
		(_inst_cores[nome] as Array).append(cor)


func _multimesh(nome: String, mesh: Mesh, material: Material, pontos: Array,
		cores: Array, faixa_visivel: float, grupo: String) -> void:
	if pontos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var usa_cores: bool = cores.size() == pontos.size() and cores.size() > 0
	mm.use_colors = usa_cores
	mm.mesh = mesh
	mm.instance_count = pontos.size()
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for i: int in pontos.size():
		var t: Transform3D = pontos[i] as Transform3D
		mm.set_instance_transform(i, t)
		if usa_cores:
			mm.set_instance_color(i, cores[i] as Color)
		minimo = minimo.min(t.origin)
		maximo = maximo.max(t.origin)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	mmi.material_override = material
	var margem: float = mesh.get_aabb().size.length() * 2.0 + 1.0
	mmi.custom_aabb = AABB(minimo - Vector3.ONE * margem, (maximo - minimo) + Vector3.ONE * margem * 2.0)
	mmi.visibility_range_end = faixa_visivel
	mmi.visibility_range_end_margin = 10.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grupo != "":
		mmi.add_to_group(grupo)
	add_child(mmi)


func _caixa_unitaria() -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	return mesh


func _fechar_instancias() -> void:
	var unitaria: BoxMesh = _caixa_unitaria()
	# Janelas: vidro refletivo / acesa quente / acesa fria / quebrada / moldura.
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.16, 0.22, 0.3)
	vidro.metallic = 0.72
	vidro.roughness = 0.22
	_multimesh("JanelasVidro", unitaria, vidro, _inst.get("janela_vidro", []), [], 115.0, "")
	var acesa := StandardMaterial3D.new()
	acesa.albedo_color = Color(1.0, 0.72, 0.38)
	acesa.emission_enabled = true
	acesa.emission = Color(1.0, 0.66, 0.3)
	acesa.emission_energy_multiplier = 1.45
	acesa.roughness = 0.6
	_multimesh("JanelasAcesas", unitaria, acesa, _inst.get("janela_acesa", []), [], 115.0, "")
	var acesa_fria := StandardMaterial3D.new()
	acesa_fria.albedo_color = Color(0.78, 0.88, 1.0)
	acesa_fria.emission_enabled = true
	acesa_fria.emission = Color(0.66, 0.8, 1.0)
	acesa_fria.emission_energy_multiplier = 1.15
	_multimesh("JanelasAcesasFrias", unitaria, acesa_fria, _inst.get("janela_acesa_fria", []), [], 115.0, "")
	_multimesh("JanelasQuebradas", unitaria, _mat_simples(Color(0.05, 0.055, 0.07), 0.95),
		_inst.get("janela_quebrada", []), [], 115.0, "")
	_multimesh("MoldurasJanela", unitaria, _mat_simples(Color(0.5, 0.48, 0.44), 0.9),
		_inst.get("moldura", []), [], 115.0, "")
	# Detalhes de fachada e telhado.
	_multimesh("AparelhosAr", unitaria, _mat_simples(Color(0.66, 0.67, 0.66), 0.55, 0.35),
		_inst.get("ar_condicionado", []), [], 100.0, "")
	_multimesh("Sacadas", unitaria, _mat_simples(Color(0.55, 0.52, 0.47), 0.92),
		_inst.get("sacada", []), [], 100.0, "")
	_multimesh("ManchasFachada", unitaria, _mat_simples(Color(0.2, 0.17, 0.14), 0.98),
		_inst.get("mancha", []), [], 100.0, "")
	var antena_mesh := CylinderMesh.new()
	antena_mesh.top_radius = 0.02
	antena_mesh.bottom_radius = 0.035
	antena_mesh.height = 1.0
	antena_mesh.radial_segments = 5
	_multimesh("Antenas", antena_mesh, _mat_simples(Color(0.42, 0.43, 0.46), 0.45, 0.6),
		_inst.get("antena", []), [], 115.0, "")
	var roupa_mat := StandardMaterial3D.new()
	roupa_mat.vertex_color_use_as_albedo = true
	roupa_mat.roughness = 0.95
	_multimesh("RoupasVaral", unitaria, roupa_mat, _inst.get("roupa", []),
		_inst_cores.get("roupa", []), 95.0, "")
	# Praça/rua.
	var meio_fio_mat := StandardMaterial3D.new()
	meio_fio_mat.vertex_color_use_as_albedo = true
	meio_fio_mat.roughness = 0.92
	_multimesh("MeioFio", unitaria, meio_fio_mat, _inst.get("meio_fio", []),
		_inst_cores.get("meio_fio", []), 95.0, "")
	_multimesh("FaixasRua", unitaria, _mat_simples(Color(0.78, 0.76, 0.68), 0.9),
		_inst.get("faixa_rua", []), [], 95.0, "")
	_multimesh("JuntasCalcada", unitaria, _mat_simples(Color(0.24, 0.23, 0.21), 0.98),
		_inst.get("junta", []), [], 80.0, "")
	_multimesh("Rachaduras", unitaria, _mat_simples(Color(0.1, 0.095, 0.09), 1.0),
		_inst.get("rachadura", []), [], 80.0, "")
	_multimesh("FiosPoste", unitaria, _mat_simples(Color(0.07, 0.07, 0.08), 0.7),
		_inst.get("fio", []), [], 110.0, "")
	# Vegetação/detalhe de chão (reduz na Baixa/Média via grupo).
	var tufo := CylinderMesh.new()
	tufo.top_radius = 0.008
	tufo.bottom_radius = 0.07
	tufo.height = 0.34
	tufo.radial_segments = 5
	var grama_mat := StandardMaterial3D.new()
	grama_mat.vertex_color_use_as_albedo = true
	grama_mat.roughness = 1.0
	_multimesh("TufosGrama", tufo, grama_mat, _inst.get("grama", []),
		_inst_cores.get("grama", []), 70.0, "vegetacao_densa")
	var folha_mat := StandardMaterial3D.new()
	folha_mat.vertex_color_use_as_albedo = true
	folha_mat.roughness = 1.0
	_multimesh("FolhasChao", unitaria, folha_mat, _inst.get("folha_chao", []),
		_inst_cores.get("folha_chao", []), 70.0, "vegetacao_densa")
	var pedra_mat := StandardMaterial3D.new()
	pedra_mat.vertex_color_use_as_albedo = true
	pedra_mat.roughness = 0.98
	_multimesh("PedrasEntulho", unitaria, pedra_mat, _inst.get("pedra", []),
		_inst_cores.get("pedra", []), 80.0, "vegetacao_densa")
	_inst.clear()
	_inst_cores.clear()


func _desligar_sombras_distantes() -> void:
	# Sombra direcional é o custo fixo maior: prédios longe não projetam
	# (ninguém vê), o miolo da praça continua sombreado.
	var sem_sombra: Array = ["Assento", "Encosto", "PeBanco", "ApoioEncosto", "RipaCaida",
		"Gradil", "MontanteLanterna", "AnelRebite", "JanelaEscada", "LascaTopo", "FaixaAndar",
		"Rodape", "Platibanda", "CanoTelhado", "Degraus", "Marquise", "MuroCasa", "Portao",
		"Cruzeta", "Transformador", "Palma", "Galho", "Coco", "Entulho", "BasePoste", "Braco",
		"Chapeu", "GloboLuminaria", "VidroQuebrado", "PortaAberta", "LuzPortaria", "JanelaTV"]
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi == null:
			continue
		if mi.global_position.z < -30.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		for prefixo: String in sem_sombra:
			if mi.name.begins_with(prefixo):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break


# ================================================================ A PRAÇA
func _montar_praca() -> void:
	var asfalto: StandardMaterial3D = _material("asfalto",
		Color(0.13, 0.13, 0.14), Color(0.2, 0.2, 0.21), Color(0.3, 0.29, 0.28),
		0.11, 41, Vector2(34.0, 34.0), 0.96, 0.0, 1.1, 256)
	var terra: StandardMaterial3D = _material("terra",
		Color(0.16, 0.13, 0.1), Color(0.26, 0.21, 0.16), Color(0.38, 0.31, 0.24),
		0.05, 43, Vector2(40.0, 40.0), 1.0, 0.0, 1.6, 256)
	var calcada: StandardMaterial3D = _material("calcada",
		Color(0.42, 0.4, 0.37), Color(0.58, 0.55, 0.5), Color(0.72, 0.69, 0.63),
		0.07, 47, Vector2(16.0, 16.0), 0.94, 0.0, 1.5, 256)
	var concreto: StandardMaterial3D = _material("concreto",
		Color(0.34, 0.33, 0.31), Color(0.5, 0.48, 0.45), Color(0.64, 0.62, 0.58),
		0.06, 53, Vector2(6.0, 6.0), 0.95, 0.0, 1.9)
	var grama: StandardMaterial3D = _material("grama",
		Color(0.07, 0.14, 0.05), Color(0.14, 0.24, 0.09), Color(0.28, 0.36, 0.14),
		0.13, 59, Vector2(18.0, 18.0), 1.0, 0.0, 1.2, 256)
	var pedra_passeio: StandardMaterial3D = _material("passeio",
		Color(0.3, 0.28, 0.26), Color(0.46, 0.43, 0.39), Color(0.6, 0.56, 0.5),
		0.09, 61, Vector2(9.0, 9.0), 0.93, 0.0, 1.7)

	# Solo distante + malha viária de asfalto em volta da rotatória.
	_caixa(self, "SoloDistante", Vector3(0, -0.62, -38), Vector3(260, 1, 190), terra)
	_caixa(self, "Asfalto", Vector3(2, -0.03, -16), Vector3(170, 0.1, 105), asfalto)
	# Calçadas das frentes dos prédios (atrás da praça).
	_caixa(self, "CalcadaFundo", Vector3(0, 0.05, -29.6), Vector3(130, 0.16, 3.4), calcada)

	# Ilha da praça em anéis: meio-fio -> calçada -> gramado -> passeio
	# interno de pedra ao redor do farol (discos sobrepostos).
	_cilindro(self, "IlhaMeioFio", PF + Vector3(0, 0.07, 0), 17.3, 17.5, 0.16, concreto, Vector3.ZERO, 56)
	_cilindro(self, "IlhaCalcada", PF + Vector3(0, 0.13, 0), 16.5, 16.6, 0.24, calcada, Vector3.ZERO, 56)
	_cilindro(self, "IlhaGrama", PF + Vector3(0, 0.19, 0), 14.7, 14.85, 0.34, grama, Vector3.ZERO, 56)
	_cilindro(self, "PasseioInterno", PF + Vector3(0, 0.25, 0), 6.3, 6.45, 0.44, pedra_passeio, Vector3.ZERO, 44)
	# Anel de pedra do passeio interno (juntas radiais).
	for i: int in 28:
		var ang: float = TAU * float(i) / 28.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 5.2, 0.475, sin(ang) * 5.2)
		_instanciar("junta", Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(2.1, 0.012, 0.05)), pos))

	# Meio-fio pintado (branco/amarelo gasto) e faixa tracejada da rotatória.
	for i: int in 64:
		var ang: float = TAU * float(i) / 64.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 17.35, 0.1, sin(ang) * 17.35)
		var cor: Color = Color(0.72, 0.7, 0.64) if i % 2 == 0 else Color(0.62, 0.48, 0.16)
		if _rng.randf() < 0.22:
			cor = cor.darkened(0.45)  # pintura comida pela explosão/tempo
		_instanciar("meio_fio",
			Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(0.34, 0.2, 1.62)), pos), cor, true)
	for i: int in 40:
		if i % 2 == 1:
			continue
		var ang: float = TAU * float(i) / 40.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 19.6, 0.035, sin(ang) * 19.6)
		_instanciar("faixa_rua",
			Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(0.16, 0.012, 2.4)), pos))
	# Faixas de pedestre atravessando até a praça (lado da câmera e fundo).
	for base_ang: float in [1.25, -1.85]:
		for k: int in 5:
			var r: float = 18.2 + float(k) * 0.85
			var pos: Vector3 = PF + Vector3(cos(base_ang) * r, 0.035, sin(base_ang) * r)
			_instanciar("faixa_rua",
				Transform3D(Basis(Vector3.UP, -base_ang).scaled(Vector3(2.6, 0.012, 0.45)), pos))

	# Caminhos radiais de calçada sobre o gramado (4 acessos).
	var angulos_caminho: Array = [0.55, 1.85, 3.35, 4.9]
	for ang_v: float in angulos_caminho:
		var dir := Vector3(cos(ang_v), 0, sin(ang_v))
		var centro: Vector3 = PF + dir * 11.4 + Vector3(0, 0.36, 0)
		_caixa(self, "CaminhoPraca", centro, Vector3(2.3, 0.1, 10.6), calcada,
			Vector3(0, -rad_to_deg(ang_v) + 90.0, 0))
		for k: int in 8:
			var pos: Vector3 = PF + dir * (7.0 + float(k) * 1.3) + Vector3(0, 0.415, 0)
			_instanciar("junta", Transform3D(
				Basis(Vector3.UP, -ang_v).scaled(Vector3(0.05, 0.012, 2.3)), pos))

	# Tufos de grama/mato no gramado (evitando caminhos e passeio).
	var cores_grama: Array = [Color(0.1, 0.22, 0.08), Color(0.16, 0.3, 0.1),
		Color(0.3, 0.36, 0.14), Color(0.22, 0.28, 0.1)]
	for i: int in 760:
		var ang: float = _rng.randf() * TAU
		var r: float = 6.7 + pow(_rng.randf(), 0.7) * 7.7
		var perto_caminho: bool = false
		for ang_c: float in angulos_caminho:
			if absf(wrapf(ang - ang_c, -PI, PI)) < 0.13:
				perto_caminho = true
		if perto_caminho:
			continue
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.48, sin(ang) * r)
		var s: float = _rng.randf_range(0.55, 1.25)
		_instanciar("grama", Transform3D(
			Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.5), s)), pos),
			cores_grama[_rng.randi() % cores_grama.size()] as Color, true)
	# Folhas secas acumuladas no chão + pedrinhas/entulho miúdo.
	var cores_folha: Array = [Color(0.5, 0.34, 0.14), Color(0.62, 0.42, 0.16),
		Color(0.42, 0.3, 0.16), Color(0.55, 0.46, 0.2)]
	for i: int in 240:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(3.4, 19.5)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.42 if r < 14.7 else 0.06, sin(ang) * r)
		_instanciar("folha_chao", Transform3D(
			Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, 0.0))
				.scaled(Vector3(0.17, 0.012, 0.12)), pos),
			cores_folha[_rng.randi() % cores_folha.size()] as Color, true)
	for i: int in 130:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(4.0, 21.0)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.45 if r < 14.7 else 0.09, sin(ang) * r)
		var s: float = _rng.randf_range(0.08, 0.34)
		_instanciar("pedra", Transform3D(
			Basis.from_euler(Vector3(_rng.randf() * 0.6, _rng.randf() * TAU, _rng.randf() * 0.6))
				.scaled(Vector3(s, s * 0.6, s * 0.85)), pos),
			Color(0.42, 0.4, 0.37).darkened(_rng.randf_range(0.0, 0.3)), true)
	# Rachaduras no asfalto/calçada (cadeias de segmentos escuros).
	for i: int in 30:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(7.0, 22.0)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.43 if r < 14.7 else 0.045, sin(ang) * r)
		var dir_ang: float = _rng.randf() * TAU
		for k: int in _rng.randi_range(3, 7):
			dir_ang += _rng.randf_range(-0.55, 0.55)
			pos += Vector3(cos(dir_ang), 0, sin(dir_ang)) * 0.42
			_instanciar("rachadura", Transform3D(
				Basis(Vector3.UP, -dir_ang).scaled(Vector3(0.46, 0.012, 0.045)), pos))

	_montar_bancos_e_luminarias(calcada)
	_montar_arvores_praca()
	_montar_placa_praca(concreto)
	_montar_carro_queimado()
	_montar_postes_fios()
	# Poças refletindo o céu do entardecer (metal liso = espelho barato).
	var poca := StandardMaterial3D.new()
	poca.albedo_color = Color(0.24, 0.3, 0.42)
	poca.metallic = 0.9
	poca.roughness = 0.16
	_cilindro(self, "Poca", Vector3(-7.5, 0.045, 3.5), 1.9, 1.9, 0.03, poca, Vector3.ZERO, 24)
	_cilindro(self, "Poca", Vector3(15.5, 0.045, 1.0), 1.3, 1.3, 0.03, poca, Vector3.ZERO, 24)
	_cilindro(self, "Poca", PF + Vector3(-8.6, 0.43, 6.8), 1.05, 1.05, 0.03, poca, Vector3.ZERO, 24)
	# Cone de trânsito caído e placa de rua torta: detalhe de rua viva/morta.
	var cone_mat: StandardMaterial3D = _material("cone",
		Color(0.5, 0.2, 0.06), Color(0.72, 0.32, 0.1), Color(0.85, 0.45, 0.18),
		0.09, 67, Vector2(2.0, 2.0), 0.8)
	_cilindro(self, "ConeCaido", Vector3(-12.5, 0.16, 2.2), 0.05, 0.2, 0.62, cone_mat,
		Vector3(88, 0, 24), 12)
	_cilindro(self, "ConePe", Vector3(19.8, 0.33, -2.5), 0.05, 0.2, 0.62, cone_mat,
		Vector3(4, 0, -6), 12)


func _montar_bancos_e_luminarias(_calcada: StandardMaterial3D) -> void:
	var madeira: StandardMaterial3D = _material("madeira_banco",
		Color(0.24, 0.15, 0.09), Color(0.4, 0.27, 0.16), Color(0.55, 0.39, 0.24),
		0.16, 71, Vector2(2.5, 1.0), 0.88, 0.0, 1.2)
	var ferro: StandardMaterial3D = _material("ferro_verde",
		Color(0.05, 0.09, 0.07), Color(0.1, 0.17, 0.13), Color(0.2, 0.26, 0.2),
		0.1, 73, Vector2(2.0, 2.0), 0.55, 0.55, 1.0)
	# Bancos em volta do passeio interno, olhando pro farol (um quebrado).
	for i: int in 6:
		var ang: float = 0.28 + TAU * float(i) / 6.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 7.9, 0.37, sin(ang) * 7.9)
		var banco := Node3D.new()
		banco.name = "BancoPraca"
		banco.position = pos
		banco.rotation_degrees = Vector3(0, -rad_to_deg(ang) - 90.0, 0)
		add_child(banco)
		var quebrado: bool = i == 2
		if quebrado:
			banco.rotation_degrees.z = 5.0
		for k: int in 3:
			if quebrado and k == 1:
				# Ripado caído no gramado ao lado.
				_caixa(self, "RipaCaida", pos + Vector3(0.7, 0.05, 0.9),
					Vector3(1.9, 0.06, 0.16), madeira, Vector3(0, 32, 3))
				continue
			_caixa(banco, "Assento", Vector3(0, 0.46, -0.18 + float(k) * 0.18),
				Vector3(1.95, 0.06, 0.15), madeira)
		for k: int in 2:
			_caixa(banco, "Encosto", Vector3(0, 0.78 + float(k) * 0.24, 0.3 + float(k) * 0.05),
				Vector3(1.95, 0.15, 0.05), madeira, Vector3(-12, 0, 0))
		for lado: float in [-0.85, 0.85]:
			_caixa(banco, "PeBanco", Vector3(lado, 0.23, 0.0), Vector3(0.08, 0.46, 0.55), ferro)
			_caixa(banco, "ApoioEncosto", Vector3(lado, 0.62, 0.3), Vector3(0.07, 0.75, 0.07),
				ferro, Vector3(-12, 0, 0))

	# Luminárias da praça: poste de ferro, braço curvo, globo aceso quente.
	# Só 3 têm OmniLight de verdade (custo mobile); as outras são emissivas
	# com halo — e uma pisca, defeito pós-bomba.
	var angulos: Array = [0.15, 1.2, 2.25, 3.3, 4.35, 5.4]
	for idx: int in angulos.size():
		var ang: float = float(angulos[idx])
		var pos: Vector3 = PF + Vector3(cos(ang) * 13.9, 0.37, sin(ang) * 13.9)
		var poste := Node3D.new()
		poste.name = "LuminariaPraca"
		poste.position = pos
		poste.rotation_degrees = Vector3(0, -rad_to_deg(ang) + 90.0, 0)
		if idx == 4:
			poste.rotation_degrees.z = 4.5  # poste entortado pela onda de choque
		add_child(poste)
		_cilindro(poste, "BasePoste", Vector3(0, 0.3, 0), 0.16, 0.24, 0.6, ferro, Vector3.ZERO, 10)
		_cilindro(poste, "Poste", Vector3(0, 2.5, 0), 0.055, 0.085, 4.4, ferro, Vector3.ZERO, 10)
		_cilindro(poste, "Braco", Vector3(0, 4.82, -0.55), 0.04, 0.04, 1.35, ferro,
			Vector3(78, 0, 0), 8)
		_cilindro(poste, "Chapeu", Vector3(0, 5.06, -1.18), 0.08, 0.34, 0.22, ferro,
			Vector3.ZERO, 12)
		var piscante: bool = idx == 1
		var bulbo_mat := StandardMaterial3D.new()
		bulbo_mat.albedo_color = Color(1.0, 0.82, 0.55)
		bulbo_mat.emission_enabled = true
		bulbo_mat.emission = Color(1.0, 0.74, 0.42)
		bulbo_mat.emission_energy_multiplier = 2.6
		_esfera(poste, "GloboLuminaria", Vector3(0, 4.88, -1.18), 0.17, bulbo_mat,
			Vector3(1, 1.15, 1), 12)
		var halo_mi: MeshInstance3D = _halo(poste, Vector3(0, 4.88, -1.18), 2.1,
			Color(1.0, 0.76, 0.45, 0.42))
		if piscante:
			_lampada_piscante_mat = bulbo_mat
			_lampada_piscante_glow = halo_mi.material_override as StandardMaterial3D
		if idx in [0, 1, 5]:
			var luz := OmniLight3D.new()
			luz.name = "LuzLuminaria"
			luz.position = Vector3(0, 4.8, -1.18)
			luz.light_color = Color(1.0, 0.74, 0.45)
			luz.light_energy = 0.95
			luz.omni_range = 12.0
			luz.omni_attenuation = 1.15
			poste.add_child(luz)
			if piscante:
				_lampada_piscante_luz = luz


func _montar_arvores_praca() -> void:
	# Árvores da praça: copas vivas balançando, coqueiros, duas mortas
	# (galhos secos) — a praça sobreviveu, mas não inteira.
	var posicoes: Array = [
		[0.85, 11.6, "copa"], [2.35, 12.2, "coqueiro"], [2.5, 11.2, "copa"],
		[3.05, 12.6, "morta"], [3.85, 11.4, "copa"], [4.55, 12.3, "coqueiro"],
		[5.25, 11.5, "copa"], [5.95, 12.5, "copa"], [2.05, 10.4, "morta"],
	]
	for item: Array in posicoes:
		var ang: float = float(item[0])
		var r: float = float(item[1])
		var tipo: String = String(item[2])
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.36, sin(ang) * r)
		_arvore(pos, tipo, _rng.randf_range(0.9, 1.25))
	# Moldura lateral fora da ilha (primeiro plano, sem tapar o farol).
	_arvore(Vector3(-19.5, 0.0, -3.0), "copa", 1.35)
	_arvore(Vector3(28.5, 0.0, 1.5), "coqueiro", 1.15)
	_arvore(Vector3(-24.0, 0.0, -20.0), "morta", 1.1)


func _arvore(pos: Vector3, tipo: String, escala: float) -> void:
	var tronco_mat: StandardMaterial3D = _material("casca",
		Color(0.14, 0.1, 0.07), Color(0.26, 0.19, 0.13), Color(0.4, 0.31, 0.22),
		0.14, 79, Vector2(2.0, 3.0), 0.98, 0.0, 2.0)
	var arvore := Node3D.new()
	arvore.name = "ArvorePraca"
	arvore.position = pos
	arvore.scale = Vector3.ONE * escala
	arvore.rotation_degrees = Vector3(0, _rng.randf_range(0, 360), 0)
	add_child(arvore)
	if tipo == "coqueiro":
		# Tronco curvo em segmentos + leque de palmas caindo.
		var p := Vector3.ZERO
		var inclinacao: float = _rng.randf_range(4.0, 9.0)
		for k: int in 5:
			var seg_pos: Vector3 = p + Vector3(sin(deg_to_rad(inclinacao)) * float(k) * 0.55,
				0.75 + float(k) * 1.35, 0)
			_cilindro(arvore, "TroncoCoqueiro", seg_pos, 0.13, 0.17, 1.5, tronco_mat,
				Vector3(0, 0, -inclinacao), 8)
			p = seg_pos
		var copa := Node3D.new()
		copa.name = "Copa"
		copa.position = p + Vector3(0.35, 0.85, 0)
		arvore.add_child(copa)
		var palma_mat: StandardMaterial3D = _material("palma",
			Color(0.04, 0.1, 0.04), Color(0.08, 0.19, 0.07), Color(0.18, 0.3, 0.11),
			0.18, 83, Vector2(3.0, 1.0), 0.95, 0.0, 0.8)
		for k: int in 9:
			var ang: float = TAU * float(k) / 9.0
			var folha := Node3D.new()
			folha.rotation_degrees = Vector3(0, -rad_to_deg(ang), 0)
			copa.add_child(folha)
			_caixa(folha, "Palma", Vector3(1.05, 0.3, 0), Vector3(2.2, 0.05, 0.72),
				palma_mat, Vector3(0, 0, -16))
			_caixa(folha, "PalmaPonta", Vector3(2.15, -0.18, 0), Vector3(1.0, 0.04, 0.44),
				palma_mat, Vector3(0, 0, -42))
		for k: int in 3:
			_esfera(copa, "Coco", Vector3(_rng.randf_range(-0.3, 0.3), -0.28, _rng.randf_range(-0.3, 0.3)), 0.14, tronco_mat, Vector3.ONE, 8)
		_copas.append({"no": copa, "fase": _rng.randf() * TAU, "amp": 0.045})
		return
	# Tronco com galhos.
	_cilindro(arvore, "Tronco", Vector3(0, 1.5, 0), 0.17, 0.3, 3.0, tronco_mat,
		Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3)), 9)
	for k: int in 4:
		var ang: float = TAU * float(k) / 4.0 + _rng.randf_range(-0.4, 0.4)
		_cilindro(arvore, "Galho", Vector3(cos(ang) * 0.75, 3.35, sin(ang) * 0.75),
			0.05, 0.11, 1.9, tronco_mat,
			Vector3(sin(ang) * 48.0, 0, -cos(ang) * 48.0), 7)
	if tipo == "morta":
		# Galhos secos retorcidos, sem copa.
		for k: int in 5:
			var ang2: float = _rng.randf() * TAU
			_cilindro(arvore, "GalhoSeco",
				Vector3(cos(ang2) * 1.15, 4.15 + _rng.randf_range(-0.3, 0.5), sin(ang2) * 1.15),
				0.015, 0.05, 1.7, tronco_mat,
				Vector3(sin(ang2) * 62.0, 0, -cos(ang2) * 62.0), 6)
		return
	var copa2 := Node3D.new()
	copa2.name = "Copa"
	copa2.position = Vector3(0, 3.6, 0)
	arvore.add_child(copa2)
	var tons: Array = [
		[Color(0.04, 0.1, 0.04), Color(0.09, 0.2, 0.07), Color(0.2, 0.32, 0.12)],
		[Color(0.06, 0.12, 0.04), Color(0.13, 0.24, 0.08), Color(0.3, 0.38, 0.13)],
		[Color(0.1, 0.13, 0.05), Color(0.2, 0.27, 0.1), Color(0.38, 0.4, 0.15)],
	]
	var tom: Array = tons[_rng.randi() % tons.size()]
	var folha_mat2: StandardMaterial3D = _material("copa_" + str(_rng.randi() % 3),
		tom[0] as Color, tom[1] as Color, tom[2] as Color,
		0.2, 89, Vector2(3.0, 3.0), 0.98, 0.0, 1.6)
	for k: int in 6:
		var ang3: float = TAU * float(k) / 6.0
		var raio: float = _rng.randf_range(1.15, 1.75)
		_esfera(copa2, "Folhagem",
			Vector3(cos(ang3) * _rng.randf_range(0.95, 1.5), _rng.randf_range(0.25, 1.25), sin(ang3) * _rng.randf_range(0.95, 1.5)),
			raio, folha_mat2, Vector3(_rng.randf_range(1.0, 1.35), _rng.randf_range(0.62, 0.92), _rng.randf_range(1.0, 1.35)), 13)
	_esfera(copa2, "FolhagemTopo", Vector3(0, 1.55, 0), 1.65, folha_mat2,
		Vector3(1.2, 0.82, 1.2), 13)
	_copas.append({"no": copa2, "fase": _rng.randf() * TAU, "amp": 0.028})


func _montar_placa_praca(concreto: StandardMaterial3D) -> void:
	# Placa da praça no acesso da câmera, levemente torta.
	var pos := Vector3(-8.8, 0.0, 5.2)
	for lado: float in [-1.25, 1.25]:
		_cilindro(self, "PePlaca", pos + Vector3(lado * cos(deg_to_rad(-16.0)), 0.65,
			-lado * sin(deg_to_rad(-16.0))), 0.045, 0.045, 1.3,
			_mat_simples(Color(0.3, 0.32, 0.34), 0.45, 0.6), Vector3(0, 0, 2.5), 8)
	C.placa(self, "Praça Tenente Domingues Fontes", pos + Vector3(0, 1.5, 0), -16.0, 54,
		Color(0.93, 0.9, 0.82), Color(0.1, 0.22, 0.3))
	_caixa(self, "BasePlaca", pos + Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 0.7), concreto,
		Vector3(0, -16, 0))


func _montar_carro_queimado() -> void:
	# Carro queimado abandonado na rotatória (história sem texto).
	var carro := Node3D.new()
	carro.name = "CarroQueimado"
	carro.position = Vector3(23.5, 0.02, -3.5)
	carro.rotation_degrees = Vector3(0, -38, 0)
	add_child(carro)
	var lataria: StandardMaterial3D = _material("carro_queimado",
		Color(0.05, 0.045, 0.04), Color(0.16, 0.12, 0.1), Color(0.34, 0.2, 0.12),
		0.09, 97, Vector2(3.0, 2.0), 0.72, 0.45, 1.3)
	_caixa(carro, "Carroceria", Vector3(0, 0.55, 0), Vector3(4.1, 0.62, 1.75), lataria)
	_caixa(carro, "Cabine", Vector3(-0.25, 1.08, 0), Vector3(2.1, 0.55, 1.6), lataria)
	_caixa(carro, "VidroQuebrado", Vector3(-0.25, 1.1, 0.82), Vector3(1.9, 0.42, 0.04),
		_mat_simples(Color(0.06, 0.07, 0.09), 0.35, 0.4))
	_caixa(carro, "CapoAberto", Vector3(1.85, 0.95, 0), Vector3(1.15, 0.06, 1.6), lataria,
		Vector3(0, 0, 34))
	_caixa(carro, "PortaAberta", Vector3(0.35, 0.62, 1.25), Vector3(1.05, 0.85, 0.06), lataria,
		Vector3(0, -52, 0))
	var pneu: StandardMaterial3D = _mat_simples(Color(0.05, 0.05, 0.055), 0.95)
	for px: float in [-1.35, 1.35]:
		for pz: float in [-0.82, 0.82]:
			if px > 0.0 and pz > 0.0:
				continue  # roda arrancada
			_cilindro(carro, "Roda", Vector3(px, 0.34, pz), 0.34, 0.34, 0.24, pneu,
				Vector3(90, 0, 0), 14)
	_cilindro(self, "RodaSolta", Vector3(20.6, 0.34, 0.8), 0.34, 0.34, 0.24, pneu,
		Vector3(90, 20, 0), 14)


func _montar_postes_fios() -> void:
	# Postes de energia atrás da praça com fios em catenária; um caído
	# arrastando o fio baixo sobre a rua.
	var poste_mat: StandardMaterial3D = _material("poste_concreto",
		Color(0.3, 0.3, 0.3), Color(0.46, 0.46, 0.45), Color(0.6, 0.6, 0.58),
		0.08, 101, Vector2(1.5, 4.0), 0.95, 0.0, 1.4)
	var xs: Array = [-30.0, -14.0, 2.0, 18.0, 34.0]
	var topos: Array = []
	for idx: int in xs.size():
		var x: float = float(xs[idx])
		var inclinacao: float = 7.0 if idx == 3 else _rng.randf_range(-1.2, 1.2)
		var poste := Node3D.new()
		poste.name = "PosteEnergia"
		poste.position = Vector3(x, 0, -27.6)
		poste.rotation_degrees = Vector3(0, 0, inclinacao)
		add_child(poste)
		_cilindro(poste, "Poste", Vector3(0, 3.6, 0), 0.11, 0.16, 7.2, poste_mat, Vector3.ZERO, 10)
		_caixa(poste, "Cruzeta", Vector3(0, 6.85, 0), Vector3(1.7, 0.12, 0.12), poste_mat)
		if idx == 1:
			_cilindro(poste, "Transformador", Vector3(0.55, 6.0, 0), 0.42, 0.42, 1.1,
				_mat_simples(Color(0.32, 0.36, 0.38), 0.5, 0.55), Vector3.ZERO, 12)
		topos.append(Vector3(x - sin(deg_to_rad(inclinacao)) * 6.85,
			cos(deg_to_rad(inclinacao)) * 6.85, -27.6))
	for idx: int in topos.size() - 1:
		var a: Vector3 = topos[idx] as Vector3
		var b: Vector3 = topos[idx + 1] as Vector3
		for fio_z: float in [-0.7, 0.0, 0.7]:
			var queda: float = 1.5 if idx == 2 else 0.85
			for seg: int in 9:
				var t0: float = float(seg) / 9.0
				var t1: float = float(seg + 1) / 9.0
				var p0: Vector3 = a.lerp(b, t0) + Vector3(0, -sin(t0 * PI) * queda, fio_z)
				var p1: Vector3 = a.lerp(b, t1) + Vector3(0, -sin(t1 * PI) * queda, fio_z)
				var meio: Vector3 = (p0 + p1) * 0.5
				var comp: float = p0.distance_to(p1)
				var ang_z: float = atan2(p1.y - p0.y, p1.x - p0.x)
				_instanciar("fio", Transform3D(
					Basis(Vector3.BACK, ang_z).scaled(Vector3(comp + 0.04, 0.028, 0.028)), meio))


# ============================================================ O FAROL
func _montar_farol() -> void:
	# Ferro fundido com faixas preto/branco e ferrugem escorrendo: albedo
	# em 3 tons (tinta -> sujeira -> ferrugem), metalicidade parcial e
	# roughness variando (ferrugem áspera, ferro liso).
	var ferro_branco: StandardMaterial3D = _material("farol_branco",
		Color(0.58, 0.45, 0.34), Color(0.8, 0.76, 0.68), Color(0.9, 0.87, 0.8),
		0.055, 103, Vector2(2.2, 1.5), 0.62, 0.38, 1.5)
	var ferro_preto: StandardMaterial3D = _material("farol_preto",
		Color(0.04, 0.04, 0.05), Color(0.1, 0.1, 0.11), Color(0.3, 0.19, 0.12),
		0.055, 107, Vector2(2.2, 1.5), 0.58, 0.45, 1.5)
	var ferro_escuro: StandardMaterial3D = _material("ferro_escuro",
		Color(0.06, 0.06, 0.07), Color(0.15, 0.14, 0.15), Color(0.3, 0.2, 0.14),
		0.1, 109, Vector2(2.0, 2.0), 0.55, 0.55, 1.2)
	var concreto: StandardMaterial3D = _material("concreto",
		Color(0.34, 0.33, 0.31), Color(0.5, 0.48, 0.45), Color(0.64, 0.62, 0.58),
		0.06, 53, Vector2(6.0, 6.0), 0.95, 0.0, 1.9)

	var farol := Node3D.new()
	farol.name = "Farol"
	farol.position = PF + Vector3(0, 0.47, 0)
	farol.rotation_degrees = Vector3(1.4, 12.0, -2.2)
	add_child(farol)
	# Pedestal octogonal + degraus + porta de ferro entreaberta.
	_cilindro(farol, "Pedestal", Vector3(0, 0.55, 0), 2.6, 3.0, 1.1, concreto, Vector3.ZERO, 8)
	_cilindro(farol, "Degrau", Vector3(0, 0.1, 2.9), 1.1, 1.25, 0.22, concreto, Vector3.ZERO, 8)
	_caixa(farol, "PortaFarol", Vector3(0.32, 1.55, 1.86), Vector3(0.85, 1.9, 0.09),
		ferro_escuro, Vector3(0, -24, 0))
	_caixa(farol, "VaoPorta", Vector3(-0.08, 1.55, 1.8), Vector3(0.8, 1.9, 0.06),
		_mat_simples(Color(0.03, 0.03, 0.035), 1.0))
	# Torre octogonal em faixas, afunilando; anéis de rebite entre faixas
	# e janelinhas de escada subindo em espiral.
	var alturas: Array = [3.1, 2.9, 2.7, 2.45, 2.15, 1.65]
	var y: float = 1.1
	for i: int in alturas.size():
		var h: float = float(alturas[i])
		var r_base: float = lerpf(1.8, 1.02, float(i) / float(alturas.size()))
		var r_topo: float = lerpf(1.8, 1.02, float(i + 1) / float(alturas.size()))
		var mat: StandardMaterial3D = ferro_branco if i % 2 == 0 else ferro_preto
		var inclinacao := Vector3.ZERO
		var desloc := Vector3.ZERO
		if i == alturas.size() - 1:
			inclinacao = Vector3(4.5, 0.0, 7.5)  # trecho final quebrado/torto
			desloc = Vector3(0.14, 0.05, 0)
		_cilindro(farol, "Faixa%d" % i, desloc + Vector3(0, y + h * 0.5, 0),
			r_topo, r_base, h, mat, inclinacao, 8)
		_cilindro(farol, "AnelRebite", Vector3(0, y + 0.07, 0), r_base + 0.045,
			r_base + 0.045, 0.14, ferro_escuro, Vector3.ZERO, 8)
		if i > 0 and i < 5:
			var ang_j: float = 0.7 + float(i) * 1.15
			var rj: float = lerpf(1.8, 1.02, (float(i) + 0.5) / float(alturas.size()))
			_caixa(farol, "JanelaEscada",
				Vector3(cos(ang_j) * rj, y + h * 0.55, sin(ang_j) * rj),
				Vector3(0.34, 0.62, 0.07), _mat_simples(Color(0.05, 0.06, 0.08), 0.4, 0.3),
				Vector3(0, -rad_to_deg(ang_j) + 90.0, 0))
		y += h
	# Lascas do topo quebrado.
	for k: int in 5:
		var ang_l: float = _rng.randf() * TAU
		_caixa(farol, "LascaTopo",
			Vector3(cos(ang_l) * 0.85 + 0.3, y - 0.12, sin(ang_l) * 0.85),
			Vector3(0.3, _rng.randf_range(0.25, 0.6), 0.08),
			ferro_branco if k % 2 == 0 else ferro_preto,
			Vector3(_rng.randf_range(-24, 24), _rng.randf_range(0, 180), _rng.randf_range(-24, 24)))
	# Galeria com gradil torto + lanterna: montantes, vidro quente aceso,
	# lâmpada, telhado de cobre enferrujado e para-raios entortado.
	var topo := Node3D.new()
	topo.name = "TopoFarol"
	topo.position = Vector3(0.42, y + 0.1, 0)
	topo.rotation_degrees = Vector3(3.0, 0.0, 6.5)
	farol.add_child(topo)
	_cilindro(topo, "Galeria", Vector3(0, 0.12, 0), 1.42, 1.3, 0.24, ferro_escuro, Vector3.ZERO, 8)
	for k: int in 12:
		var ang_g: float = TAU * float(k) / 12.0
		if k == 3 or k == 4:
			continue  # trecho do gradil arrancado
		_cilindro(topo, "Gradil", Vector3(cos(ang_g) * 1.32, 0.62, sin(ang_g) * 1.32),
			0.022, 0.022, 0.78, ferro_escuro, Vector3.ZERO, 6)
	var corrimao := TorusMesh.new()
	corrimao.inner_radius = 1.29
	corrimao.outer_radius = 1.35
	corrimao.rings = 28
	corrimao.ring_segments = 6
	var corr_mi := MeshInstance3D.new()
	corr_mi.name = "Corrimao"
	corr_mi.mesh = corrimao
	corr_mi.material_override = ferro_escuro
	corr_mi.position = Vector3(0, 1.0, 0)
	topo.add_child(corr_mi)
	for k: int in 8:
		var ang_m: float = TAU * float(k) / 8.0
		_caixa(topo, "MontanteLanterna",
			Vector3(cos(ang_m) * 0.78, 1.05, sin(ang_m) * 0.78),
			Vector3(0.09, 1.5, 0.09), ferro_escuro, Vector3(0, -rad_to_deg(ang_m), 0))
	var vidro_lanterna := StandardMaterial3D.new()
	vidro_lanterna.albedo_color = Color(1.0, 0.84, 0.55, 0.5)
	vidro_lanterna.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro_lanterna.emission_enabled = true
	vidro_lanterna.emission = Color(1.0, 0.78, 0.45)
	vidro_lanterna.emission_energy_multiplier = 1.35
	vidro_lanterna.roughness = 0.25
	_cilindro(topo, "VidroLanterna", Vector3(0, 1.05, 0), 0.74, 0.8, 1.42, vidro_lanterna,
		Vector3.ZERO, 8)
	_lampada_farol_mat = StandardMaterial3D.new()
	_lampada_farol_mat.albedo_color = Color(1.0, 0.92, 0.72)
	_lampada_farol_mat.emission_enabled = true
	_lampada_farol_mat.emission = Color(1.0, 0.87, 0.6)
	_lampada_farol_mat.emission_energy_multiplier = 3.4
	_esfera(topo, "Lampada", Vector3(0, 1.05, 0), 0.4, _lampada_farol_mat, Vector3.ONE, 16)
	var cobre: StandardMaterial3D = _material("cobre_enferrujado",
		Color(0.14, 0.2, 0.18), Color(0.3, 0.42, 0.38), Color(0.45, 0.3, 0.18),
		0.1, 113, Vector2(3.0, 1.5), 0.6, 0.5, 1.1)
	_cilindro(topo, "TelhadoLanterna", Vector3(0.06, 2.12, 0), 0.1, 1.02, 0.78, cobre,
		Vector3(5, 0, 9), 8)
	_esfera(topo, "EsferaTopo", Vector3(0.12, 2.58, 0), 0.13, cobre, Vector3.ONE, 10)
	_cilindro(topo, "ParaRaios", Vector3(0.2, 3.05, 0), 0.012, 0.025, 1.0, ferro_escuro,
		Vector3(0, 0, -13), 6)
	# Halo da lâmpada (billboard aditivo) — respira com a cintilação.
	var halo_mi: MeshInstance3D = _halo(topo, Vector3(0, 1.05, 0), 4.6,
		Color(1.0, 0.85, 0.58, 0.5))
	_glow_farol_mat = halo_mi.material_override as StandardMaterial3D

	# Pedaço da torre caído no gramado + escombros ao redor da base.
	_cilindro(self, "PedacoFarol", PF + Vector3(6.4, 0.95, 4.6), 0.95, 1.1, 3.6,
		ferro_branco, Vector3(87, 28, 0), 8)
	_cilindro(self, "PedacoFarol2", PF + Vector3(-5.6, 0.6, 6.2), 0.7, 0.82, 2.2,
		ferro_preto, Vector3(84, -40, 0), 8)
	for k: int in 26:
		var ang_e: float = _rng.randf() * TAU
		var r_e: float = _rng.randf_range(3.6, 9.5)
		var tam: float = _rng.randf_range(0.3, 1.15)
		_instanciar("pedra", Transform3D(
			Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-16, 16)),
				_rng.randf() * TAU, deg_to_rad(_rng.randf_range(-12, 12))))
				.scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
			PF + Vector3(cos(ang_e) * r_e, 0.42 + tam * 0.16, sin(ang_e) * r_e)),
			Color(0.5, 0.48, 0.45).darkened(_rng.randf_range(0.0, 0.35)), true)

	_montar_feixe(y)


func _shader_feixe() -> Shader:
	# Volumetria convincente sem custo de Forward+: cone aditivo com fade
	# axial (forte na lâmpada, some longe), fade de borda por fresnel
	# (silhueta macia) e fade perto da câmera (sem estourar a tela quando
	# o feixe varre por cima dela).
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.88, 0.62, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.16;
uniform float comprimento = 38.0;
varying float axial;
void vertex() {
	axial = clamp(VERTEX.y / comprimento + 0.5, 0.0, 1.0);
}
void fragment() {
	float fresnel = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float borda = pow(fresnel, 2.3);
	float queda = pow(axial, 1.7);
	float perto = smoothstep(1.5, 10.0, length(VERTEX));
	ALBEDO = cor.rgb;
	ALPHA = intensidade * borda * queda * perto;
}
"""
	return shader


func _montar_feixe(altura_torre: float) -> void:
	# Feixe girando: 2 cones aninhados com shader + SpotLight de verdade
	# varrendo praça/prédios + poeira brilhando dentro do cone.
	_feixe = Node3D.new()
	_feixe.name = "FeixeFarol"
	_feixe.position = PF + Vector3(0.55, 0.47 + altura_torre + 1.15, 0.0)
	_feixe.rotation_degrees = Vector3(0, 38.0, 0)
	add_child(_feixe)
	var shader: Shader = _shader_feixe()
	var comprimento: float = 38.0
	var cones: Array = [
		[0.32, 4.6, 0.13],   # externo, largo e tênue
		[0.2, 2.5, 0.2],     # núcleo mais denso
	]
	for dados: Array in cones:
		var cone := CylinderMesh.new()
		cone.top_radius = float(dados[0])
		cone.bottom_radius = float(dados[1])
		cone.height = comprimento
		cone.radial_segments = 24
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("intensidade", float(dados[2]))
		mat.set_shader_parameter("comprimento", comprimento)
		var mi := MeshInstance3D.new()
		mi.name = "ConeFeixe"
		mi.mesh = cone
		mi.material_override = mat
		# Topo estreito (+Y local) encostado na lâmpada, boca larga longe,
		# inclinado levemente pra baixo: varre o chão da praça.
		mi.position = Vector3(0, 0, -comprimento * 0.5)
		mi.rotation_degrees = Vector3(83.5, 0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_feixe.add_child(mi)
		_cones_feixe.append({"mat": mat, "base": float(dados[2])})
	_spot_farol = SpotLight3D.new()
	_spot_farol.name = "SpotFarol"
	_spot_farol.light_color = Color(1.0, 0.88, 0.66)
	_spot_farol.light_energy = 3.1
	_spot_farol.spot_range = 62.0
	_spot_farol.spot_angle = 10.5
	_spot_farol.spot_attenuation = 0.85
	_spot_farol.shadow_enabled = true
	_spot_farol.rotation_degrees = Vector3(-6.5, 0, 0)
	_feixe.add_child(_spot_farol)
	_brilho_farol = OmniLight3D.new()
	_brilho_farol.name = "BrilhoLanterna"
	_brilho_farol.light_color = Color(1.0, 0.86, 0.6)
	_brilho_farol.light_energy = 1.5
	_brilho_farol.omni_range = 10.0
	_brilho_farol.omni_attenuation = 1.1
	_feixe.add_child(_brilho_farol)
	# Poeira dentro do feixe (coords locais: gira junto com o cone).
	var poeira := GPUParticles3D.new()
	poeira.name = "PoeiraFeixe"
	poeira.amount = 110
	poeira.lifetime = 4.5
	poeira.local_coords = true
	poeira.position = Vector3(0, -0.8, -15.0)
	poeira.visibility_aabb = AABB(Vector3(-8, -8, -24), Vector3(16, 16, 48))
	var processo := ParticleProcessMaterial.new()
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	processo.emission_box_extents = Vector3(1.7, 1.7, 14.0)
	processo.direction = Vector3(0.15, -0.05, -1.0)
	processo.spread = 14.0
	processo.initial_velocity_min = 0.25
	processo.initial_velocity_max = 0.8
	processo.gravity = Vector3(0.06, -0.05, 0.0)
	processo.scale_min = 0.5
	processo.scale_max = 1.4
	processo.color = Color(1.0, 0.9, 0.68, 0.5)
	poeira.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var mat_poeira := StandardMaterial3D.new()
	mat_poeira.albedo_color = Color(1.0, 0.9, 0.68, 0.55)
	mat_poeira.albedo_texture = _tex_radial()
	mat_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poeira.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_poeira.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_poeira.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_poeira.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat_poeira
	poeira.draw_pass_1 = quad
	poeira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	poeira.add_to_group("particulas")
	_feixe.add_child(poeira)


# ============================================================ OS PRÉDIOS
func _montar_predios() -> void:
	# Camada da frente: casas/comércio baixos do outro lado da rotatória.
	_casa_baixa(Vector3(-26, 0, -33), 4.0, Color(0.72, 0.62, 0.48), 0.15)
	_casa_baixa(Vector3(-15.5, 0, -33.5), -3.0, Color(0.55, 0.64, 0.6), 0.3)
	_casa_baixa(Vector3(24, 0, -33), -5.0, Color(0.7, 0.55, 0.46), 0.55)
	_casa_baixa(Vector3(34.5, 0, -33.5), 3.0, Color(0.62, 0.6, 0.52), 0.2)
	# Blocos de 4 pavimentos tipo Conjunto Augusto Franco atrás do farol
	# (sem caixa d'água aparente, como o usuário mandou): fachada texturizada
	# desbotada, janelas em grade (vidro/acesas/quebradas), sacadas, ar-
	# condicionado, varais com roupa, antenas, caixa de escada, platibanda.
	_bloco(Vector3(-37, 0, -44), 5.0, Color(0.62, 0.54, 0.44), 0.25)
	_bloco(Vector3(-19.5, 0, -45), -2.0, Color(0.42, 0.58, 0.5), 0.12)
	_bloco(Vector3(-2, 0, -44.5), 1.5, Color(0.68, 0.5, 0.44), 0.3)
	_bloco(Vector3(15.5, 0, -45), -3.5, Color(0.48, 0.56, 0.66), 0.62)  # o mais atingido
	_bloco(Vector3(33, 0, -44), 4.0, Color(0.72, 0.6, 0.38), 0.18)
	# Moldura lateral: blocos nas pontas, de frente pra praça.
	_bloco(Vector3(-36, 0, -17), 74.0, Color(0.64, 0.56, 0.48), 0.35)
	_bloco(Vector3(40, 0, -19), -70.0, Color(0.56, 0.6, 0.56), 0.22)
	# Silhuetas urbanas ao fundo: torres mais altas e escuras, janelas
	# esparsas acesas, antenas e luz de aviação piscando na mais alta.
	_torre(Vector3(-32, 0, -63), 19.0, 20.0, false)
	_torre(Vector3(-9, 0, -66), 26.0, 22.0, true)
	_torre(Vector3(14, 0, -64), 21.0, 19.0, false)
	_torre(Vector3(36, 0, -66), 29.0, 23.0, false)
	_torre(Vector3(-52, 0, -58), 16.0, 17.0, false)
	_torre(Vector3(55, 0, -60), 18.0, 18.0, false)


func _janela_mundo(base: Basis, origem: Vector3, local: Vector3, escala: Vector3,
		tipo: String, rot_local_y: float = 0.0) -> void:
	var basis_local: Basis = Basis(Vector3.UP, rot_local_y).scaled(escala)
	_instanciar(tipo, Transform3D(base * basis_local, origem + base * local))


func _bloco(pos: Vector3, rot_y: float, cor: Color, dano: float) -> void:
	var largura: float = 16.0
	var altura: float = 12.0
	var profundidade: float = 8.0
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	if dano > 0.5:
		base = Basis.from_euler(Vector3(0.012, deg_to_rad(rot_y), 0.02))
	var bloco := Node3D.new()
	bloco.name = "BlocoAugustoFranco"
	bloco.position = pos
	bloco.basis = base
	add_child(bloco)
	# Fachada a ~45m da câmera: 128² com frequência dobrada mantém o mesmo
	# padrão do 256² (frequência × tamanho constante) por 1/4 dos bytes.
	var fachada: StandardMaterial3D = _material("fachada_" + cor.to_html(false),
		cor.darkened(0.2), cor.darkened(0.06), cor.lightened(0.08),
		0.06, 120 + int(cor.r * 97.0), Vector2(3.2, 2.4), 0.94, 0.0, 0.75, 128)
	var laje_mat: StandardMaterial3D = _material("laje",
		Color(0.3, 0.28, 0.26), Color(0.46, 0.43, 0.4), Color(0.6, 0.57, 0.52),
		0.06, 131, Vector2(4.0, 4.0), 0.96, 0.0, 1.6)
	_caixa(bloco, "Corpo", Vector3(0, altura * 0.5, 0),
		Vector3(largura, altura, profundidade), fachada)
	# Faixas horizontais entre pavimentos + rodapé escuro de fuligem/terra.
	for andar: int in 4:
		_janela_mundo(base, pos, Vector3(0, 0.25 + float(andar) * 2.95, profundidade * 0.5 + 0.03),
			Vector3(largura + 0.06, 0.2, 0.08), "sacada")
	_caixa(bloco, "Rodape", Vector3(0, 0.45, profundidade * 0.5 + 0.02),
		Vector3(largura + 0.04, 0.9, 0.06), _mat_simples(cor.darkened(0.42), 0.97))
	# Laje com platibanda (SEM caixa d'água) + caixa de escada + canos.
	_caixa(bloco, "Laje", Vector3(0, altura + 0.22, 0),
		Vector3(largura + 0.7, 0.45, profundidade + 0.7), laje_mat,
		Vector3(dano * 2.2, 0, dano * 1.4))
	for lado: float in [-1.0, 1.0]:
		_janela_mundo(base, pos, Vector3(lado * (largura * 0.5 + 0.2), altura + 0.75, 0),
			Vector3(0.24, 0.65, profundidade + 0.5), "sacada")
		_janela_mundo(base, pos, Vector3(0, altura + 0.75, lado * (profundidade * 0.5 + 0.2)),
			Vector3(largura + 0.5, 0.65, 0.24), "sacada")
	_caixa(bloco, "CaixaEscada", Vector3(-largura * 0.28, altura + 1.05, -0.6),
		Vector3(3.4, 2.1, 3.2), fachada)
	_caixa(bloco, "PortaEscada", Vector3(-largura * 0.28, altura + 0.85, 1.04),
		Vector3(0.95, 1.7, 0.07), _mat_simples(Color(0.16, 0.17, 0.19), 0.6, 0.4))
	for k: int in 3:
		_janela_mundo(base, pos,
			Vector3(_rng.randf_range(-6.5, 6.5), altura + 0.95, _rng.randf_range(-3.0, 3.0)),
			Vector3(2.6, 1.0, 2.6), "antena")
	# Antenas de TV nos telhados (algumas tombadas).
	for k: int in 5:
		var local := Vector3(_rng.randf_range(-7.2, 7.2), altura + 1.15, _rng.randf_range(-3.2, 3.2))
		var tomba: float = _rng.randf_range(0.5, 1.0) if _rng.randf() < dano else 0.0
		var basis_ant: Basis = Basis.from_euler(Vector3(tomba * 0.9, _rng.randf() * TAU, tomba * 0.5)) \
			.scaled(Vector3(1.0, _rng.randf_range(1.7, 2.6), 1.0))
		_instanciar("antena", Transform3D(base * basis_ant, pos + base * local))
		# Travessas da antena.
		for t: int in 2:
			var local_t: Vector3 = local + Vector3(0, 0.55 + float(t) * 0.5, 0)
			_janela_mundo(base, pos, local_t, Vector3(0.85 - float(t) * 0.25, 0.03, 0.03),
				"fio", _rng.randf() * PI)
	# Entrada do bloco: vão escuro, marquise, degraus, luzinha de portaria.
	_caixa(bloco, "Entrada", Vector3(0, 1.25, profundidade * 0.5 + 0.04),
		Vector3(1.9, 2.5, 0.1), _mat_simples(Color(0.07, 0.07, 0.08), 0.95))
	_janela_mundo(base, pos, Vector3(0, 2.72, profundidade * 0.5 + 0.55),
		Vector3(2.7, 0.14, 1.15), "sacada")
	_janela_mundo(base, pos, Vector3(0, 0.14, profundidade * 0.5 + 0.7),
		Vector3(2.4, 0.28, 1.3), "sacada")
	var portaria := StandardMaterial3D.new()
	portaria.albedo_color = Color(1.0, 0.8, 0.5)
	portaria.emission_enabled = true
	portaria.emission = Color(1.0, 0.72, 0.4)
	portaria.emission_energy_multiplier = 2.0 if dano < 0.5 else 0.25
	_esfera(bloco, "LuzPortaria", Vector3(1.35, 2.45, profundidade * 0.5 + 0.18), 0.09,
		portaria, Vector3.ONE, 10)

	# Janelas da fachada (grade 6x4) + laterais esparsas.
	var cores_roupa: Array = [Color(0.75, 0.72, 0.68), Color(0.5, 0.62, 0.78),
		Color(0.78, 0.45, 0.4), Color(0.55, 0.7, 0.5), Color(0.85, 0.75, 0.45)]
	for andar: int in 4:
		for janela: int in 6:
			var jx: float = -6.6 + float(janela) * 2.65
			var jy: float = 1.95 + float(andar) * 2.95
			var jz: float = profundidade * 0.5
			_janela_mundo(base, pos, Vector3(jx, jy, jz + 0.025),
				Vector3(1.44, 1.64, 0.05), "moldura")
			var sorte: float = _rng.randf()
			var tipo: String
			if sorte < dano * 0.75:
				tipo = "janela_quebrada"
			elif sorte < dano * 0.75 + 0.1:
				tipo = "janela_acesa"
			elif sorte < dano * 0.75 + 0.135:
				tipo = "janela_acesa_fria"
			else:
				tipo = "janela_vidro"
			_janela_mundo(base, pos, Vector3(jx, jy, jz + 0.06),
				Vector3(1.26, 1.46, 0.06), tipo)
			# Mancha de infiltração escorrendo sob algumas janelas.
			if _rng.randf() < 0.3:
				_janela_mundo(base, pos, Vector3(jx + _rng.randf_range(-0.2, 0.2),
					jy - 1.15, jz + 0.035), Vector3(0.55, 0.95, 0.03), "mancha")
			# Ar-condicionado pingando / sacada com varal em alguns apartamentos.
			if _rng.randf() < 0.34:
				_janela_mundo(base, pos, Vector3(jx + 0.55, jy - 1.02, jz + 0.2),
					Vector3(0.78, 0.56, 0.34), "ar_condicionado")
			if andar > 0 and _rng.randf() < 0.3:
				_janela_mundo(base, pos, Vector3(jx, jy - 0.85, jz + 0.42),
					Vector3(1.7, 0.1, 0.85), "sacada")
				_janela_mundo(base, pos, Vector3(jx, jy - 0.42, jz + 0.82),
					Vector3(1.7, 0.07, 0.06), "sacada")
				for lado_s: float in [-0.82, 0.82]:
					_janela_mundo(base, pos, Vector3(jx + lado_s, jy - 0.42, jz + 0.45),
						Vector3(0.06, 0.07, 0.8), "sacada")
				if _rng.randf() < 0.55:
					for peca: int in _rng.randi_range(2, 4):
						var local_r := Vector3(jx - 0.55 + float(peca) * 0.38,
							jy - 0.62, jz + 0.8)
						_instanciar("roupa", Transform3D(
							base * Basis(Vector3.UP, _rng.randf_range(-0.14, 0.14))
								.scaled(Vector3(0.34, _rng.randf_range(0.4, 0.62), 0.03)),
							pos + base * local_r),
							cores_roupa[_rng.randi() % cores_roupa.size()] as Color, true)
	# Janelas laterais (vistas de esguelha nos blocos da moldura).
	for lado: float in [-1.0, 1.0]:
		for andar: int in 4:
			for janela: int in 3:
				var lz: float = -2.6 + float(janela) * 2.6
				var ly: float = 1.95 + float(andar) * 2.95
				var tipo2: String = "janela_quebrada" if _rng.randf() < dano * 0.7 \
					else ("janela_acesa" if _rng.randf() < 0.14 else "janela_vidro")
				_janela_mundo(base, pos, Vector3(lado * (largura * 0.5 + 0.05), ly, lz),
					Vector3(1.15, 1.4, 0.06), tipo2, PI * 0.5)
	# Dano: fuligem subindo da base, laje de canto caída e entulho na frente.
	if dano > 0.35:
		for k: int in 7:
			_janela_mundo(base, pos,
				Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(1.2, 4.6),
					profundidade * 0.5 + 0.04),
				Vector3(_rng.randf_range(1.2, 2.6), _rng.randf_range(2.0, 4.2), 0.04), "mancha")
		var frente: Vector3 = pos + base * Vector3(2.5, 0, profundidade * 0.5 + 3.2)
		_caixa(self, "LajeCaida", frente + Vector3(0, 0.55, 0), Vector3(4.6, 0.32, 3.2),
			laje_mat, Vector3(9, rot_y + 14.0, 6))
		for k: int in 16:
			var tam: float = _rng.randf_range(0.35, 1.3)
			var local_e := Vector3(_rng.randf_range(-7.5, 7.5), tam * 0.2,
				profundidade * 0.5 + _rng.randf_range(0.8, 4.6))
			_instanciar("pedra", Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-18, 18)),
					_rng.randf() * TAU, deg_to_rad(_rng.randf_range(-14, 14))))
					.scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
				pos + base * local_e),
				Color(0.48, 0.45, 0.42).darkened(_rng.randf_range(0.0, 0.35)), true)
	# Uma janela com TV ligada cintilando (vida teimosa dentro do bloco).
	if dano < 0.4:
		var tv_mat := StandardMaterial3D.new()
		tv_mat.albedo_color = Color(0.62, 0.76, 0.95)
		tv_mat.emission_enabled = true
		tv_mat.emission = Color(0.55, 0.72, 1.0)
		tv_mat.emission_energy_multiplier = 1.4
		var local_tv := Vector3(-6.6 + float(_rng.randi() % 6) * 2.65,
			1.95 + float(_rng.randi_range(1, 3)) * 2.95, profundidade * 0.5 + 0.09)
		_caixa(bloco, "JanelaTV", local_tv, Vector3(1.1, 1.3, 0.05), tv_mat)
		_tv_materiais.append(tv_mat)


func _torre(pos: Vector3, altura: float, largura: float, com_aviacao: bool) -> void:
	var profundidade: float = 12.0
	var rot_y: float = _rng.randf_range(-4.0, 4.0)
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	var torre := Node3D.new()
	torre.name = "TorreFundo"
	torre.position = pos
	torre.basis = base
	add_child(torre)
	var tom: float = _rng.randf_range(0.0, 0.08)
	var corpo_cor := Color(0.2 + tom, 0.23 + tom, 0.3 + tom)
	# Torre de fundo a ~65-85m: idem fachada, 128²/frequência dobrada.
	var fachada: StandardMaterial3D = _material("torre_" + str(int(pos.x)),
		corpo_cor.darkened(0.35), corpo_cor, corpo_cor.lightened(0.16),
		0.08, 140 + int(pos.x), Vector2(3.0, 4.0), 0.92, 0.0, 1.1, 128)
	_caixa(torre, "CorpoTorre", Vector3(0, altura * 0.5, 0),
		Vector3(largura, altura, profundidade), fachada)
	_caixa(torre, "TopoTorre", Vector3(0, altura + 0.5, 0),
		Vector3(largura * 0.55, 1.0, profundidade * 0.6), fachada)
	# Grade de janelas esparsa: maioria escura, algumas acesas (gente ficou).
	var andares: int = int(altura / 3.0)
	var colunas: int = int(largura / 2.4)
	for andar: int in andares:
		for janela: int in colunas:
			var jx: float = -largura * 0.5 + 1.4 + float(janela) * 2.4
			var jy: float = 2.0 + float(andar) * 3.0
			var sorte: float = _rng.randf()
			var tipo: String = "janela_quebrada"
			if sorte < 0.09:
				tipo = "janela_acesa"
			elif sorte < 0.13:
				tipo = "janela_acesa_fria"
			elif sorte < 0.45:
				tipo = "janela_vidro"
			_janela_mundo(base, pos, Vector3(jx, jy, profundidade * 0.5 + 0.05),
				Vector3(1.35, 1.6, 0.06), tipo)
	for k: int in 4:
		var local := Vector3(_rng.randf_range(-largura * 0.4, largura * 0.4),
			altura + 1.6, _rng.randf_range(-3.5, 3.5))
		_instanciar("antena", Transform3D(
			base * Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))
				.scaled(Vector3(1.4, _rng.randf_range(2.4, 3.6), 1.4)),
			pos + base * local))
	if com_aviacao:
		_aviacao_mat = StandardMaterial3D.new()
		_aviacao_mat.albedo_color = Color(1.0, 0.16, 0.12)
		_aviacao_mat.emission_enabled = true
		_aviacao_mat.emission = Color(1.0, 0.12, 0.08)
		_aviacao_mat.emission_energy_multiplier = 2.6
		_esfera(torre, "LuzAviacao", Vector3(0, altura + 2.6, 0), 0.22, _aviacao_mat,
			Vector3.ONE, 10)
		_cilindro(torre, "MastroAviacao", Vector3(0, altura + 1.7, 0), 0.04, 0.05, 1.7,
			_mat_simples(Color(0.3, 0.31, 0.34), 0.5, 0.5), Vector3.ZERO, 6)


func _casa_baixa(pos: Vector3, rot_y: float, cor: Color, dano: float) -> void:
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	var casa := Node3D.new()
	casa.name = "CasaBaixa"
	casa.position = pos
	casa.basis = base
	add_child(casa)
	var parede: StandardMaterial3D = _material("casa_" + cor.to_html(false),
		cor.darkened(0.32), cor, cor.lightened(0.12),
		0.055, 150 + int(cor.g * 89.0), Vector2(2.6, 1.6), 0.94, 0.0, 1.3)
	var telha: StandardMaterial3D = _material("telha",
		Color(0.22, 0.11, 0.08), Color(0.4, 0.21, 0.14), Color(0.55, 0.33, 0.22),
		0.17, 157, Vector2(5.0, 3.0), 0.9, 0.0, 1.7)
	_caixa(casa, "CorpoCasa", Vector3(0, 2.1, 0), Vector3(9.0, 4.2, 7.0), parede)
	# Telhado de telha (prisma do construtor, material trocado depois).
	var telhado: Node3D = C.telhado(casa, "TelhadoCasa", Vector3(0, 4.2, 0),
		9.7, 2.0, 7.7, Color(0.5, 0.26, 0.16), false, Vector3(0, 0, dano * 2.5))
	for filho: Node in telhado.get_children():
		var mi := filho as MeshInstance3D
		if mi != null:
			mi.material_override = telha
	_caixa(casa, "PortaCasa", Vector3(-2.4, 1.15, 3.54), Vector3(1.05, 2.3, 0.08),
		_mat_simples(Color(0.2, 0.14, 0.1), 0.8))
	for jx: float in [0.6, 3.1]:
		var tipo: String = "janela_quebrada" if _rng.randf() < dano + 0.25 \
			else ("janela_acesa" if _rng.randf() < 0.35 else "janela_vidro")
		_janela_mundo(base, pos, Vector3(jx, 2.2, 3.54), Vector3(1.5, 1.5, 0.06), tipo)
		_janela_mundo(base, pos, Vector3(jx, 2.2, 3.52), Vector3(1.68, 1.68, 0.04), "moldura")
	# Grade/muro baixo na frente, portão torto.
	_janela_mundo(base, pos, Vector3(-2.8, 0.55, 5.2), Vector3(3.6, 1.1, 0.18), "sacada")
	_janela_mundo(base, pos, Vector3(3.1, 0.55, 5.2), Vector3(2.8, 1.1, 0.18), "sacada")
	_janela_mundo(base, pos, Vector3(0.35, 0.6, 5.35), Vector3(1.5, 1.2, 0.06), "mancha", -0.49)
	if dano > 0.45:
		_janela_mundo(base, pos, Vector3(1.8, 2.6, 3.56), Vector3(3.4, 3.6, 0.04), "mancha")
		for k: int in 8:
			var tam: float = _rng.randf_range(0.3, 0.9)
			var local_c := Vector3(_rng.randf_range(-4.0, 4.0), tam * 0.2,
				_rng.randf_range(4.2, 6.0))
			_instanciar("pedra", Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-16, 16)),
					_rng.randf() * TAU, 0.0)).scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
				pos + base * local_c),
				cor.darkened(_rng.randf_range(0.1, 0.4)), true)


# ============================================================ VIDA/VENTO
func _rampa_alpha(cor: Color, alfa_pico: float) -> GradientTexture1D:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
	gradiente.add_point(0.25, Color(cor.r, cor.g, cor.b, alfa_pico))
	gradiente.add_point(0.7, Color(cor.r, cor.g, cor.b, alfa_pico * 0.55))
	gradiente.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	var tex := GradientTexture1D.new()
	tex.gradient = gradiente
	return tex


func _particulas(nome: String, pos: Vector3, quantidade: int, vida: float,
		processo: ParticleProcessMaterial, malha: Mesh, decor: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.position = pos
	p.amount = quantidade
	p.lifetime = vida
	p.process_material = processo
	p.draw_pass_1 = malha
	p.visibility_aabb = AABB(Vector3(-45, -12, -45), Vector3(90, 34, 90))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_to_group("particulas")
	if decor:
		p.add_to_group("decor_distante")
	add_child(p)
	return p


func _quad_particula(tamanho: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = tamanho
	quad.material = material
	return quad


func _montar_vida() -> void:
	# --- Folhas voando no vento (dois tons), velocidade segue a rajada.
	for cfg: Array in [[150, Color(0.46, 0.33, 0.14)], [90, Color(0.31, 0.31, 0.13)]]:
		var processo := ParticleProcessMaterial.new()
		processo.direction = Vector3(1.0, -0.1, 0.3)
		processo.spread = 28.0
		processo.initial_velocity_min = 2.4
		processo.initial_velocity_max = 5.2
		processo.gravity = Vector3(0.5, -0.62, 0.1)
		processo.scale_min = 0.7
		processo.scale_max = 1.6
		processo.angular_velocity_min = -220.0
		processo.angular_velocity_max = 220.0
		processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		processo.emission_box_extents = Vector3(3.0, 4.0, 15.0)
		processo.color = cfg[1] as Color
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cfg[1] as Color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var folhas: GPUParticles3D = _particulas("FolhasVento", Vector3(-19, 4.6, -6),
			int(cfg[0]), 7.5, processo, _quad_particula(Vector2(0.14, 0.1), mat))
		_folhas_sistemas.append(folhas)
	# --- Poeira suspensa atravessando a praça na luz do entardecer.
	var proc_poeira := ParticleProcessMaterial.new()
	proc_poeira.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_poeira.emission_box_extents = Vector3(24, 3.2, 14)
	proc_poeira.direction = Vector3(1, -0.06, 0.22)
	proc_poeira.spread = 22.0
	proc_poeira.initial_velocity_min = 0.35
	proc_poeira.initial_velocity_max = 1.0
	proc_poeira.gravity = Vector3.ZERO
	proc_poeira.scale_min = 0.4
	proc_poeira.scale_max = 1.1
	proc_poeira.color_ramp = _rampa_alpha(Color(0.92, 0.8, 0.62), 0.32)
	var mat_poeira := StandardMaterial3D.new()
	mat_poeira.albedo_color = Color(0.92, 0.8, 0.62, 0.32)
	mat_poeira.albedo_texture = _tex_radial()
	mat_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poeira.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_poeira.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_poeira.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_poeira.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("PoeiraPraca", PF + Vector3(-4, 2.6, 2), 200, 6.5, proc_poeira,
		_quad_particula(Vector2(0.1, 0.1), mat_poeira))
	# --- Vaga-lumes/poeira brilhante sobre o gramado (parcimônia).
	var proc_vaga := ParticleProcessMaterial.new()
	proc_vaga.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_vaga.emission_box_extents = Vector3(13, 1.1, 13)
	proc_vaga.direction = Vector3(0.4, 0.25, 0.2)
	proc_vaga.spread = 60.0
	proc_vaga.initial_velocity_min = 0.12
	proc_vaga.initial_velocity_max = 0.4
	proc_vaga.gravity = Vector3(0, 0.05, 0)
	proc_vaga.scale_min = 0.6
	proc_vaga.scale_max = 1.2
	proc_vaga.color_ramp = _rampa_alpha(Color(0.78, 0.95, 0.45), 0.75)
	var mat_vaga := StandardMaterial3D.new()
	mat_vaga.albedo_color = Color(0.78, 0.95, 0.45, 0.8)
	mat_vaga.albedo_texture = _tex_radial()
	mat_vaga.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_vaga.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_vaga.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_vaga.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_vaga.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("VagaLumes", PF + Vector3(0, 1.15, 0), 42, 5.0, proc_vaga,
		_quad_particula(Vector2(0.13, 0.13), mat_vaga), true)
	# --- Fumaça distante: bloco atingido, torre ao fundo e motor do carro.
	_fumaca(Vector3(15.5, 12.9, -42.5), 1.5, 40)
	_fumaca(Vector3(-30, 20.5, -63), 2.2, 26)
	_fumaca(Vector3(25.2, 1.25, -4.6), 0.45, 16)
	# --- Papéis rodando no chão da praça, levantados pela rajada.
	var papel_mat := StandardMaterial3D.new()
	papel_mat.albedo_color = Color(0.7, 0.68, 0.62)
	papel_mat.roughness = 0.95
	papel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k: int in 9:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, 0.42)
		quad.material = papel_mat
		var mi := MeshInstance3D.new()
		mi.name = "PapelVento"
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_papeis.append({"no": mi,
			"centro": PF + Vector3(_rng.randf_range(-11, 10), 0, _rng.randf_range(-4, 19)),
			"raio": _rng.randf_range(0.7, 2.4), "fase": _rng.randf() * TAU,
			"velocidade": _rng.randf_range(0.7, 1.5)})
	_montar_ceu_vivo()
	_montar_passaros()


func _fumaca(pos: Vector3, escala: float, quantidade: int) -> void:
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(0.32, 1, 0.05)
	processo.spread = 13.0
	processo.initial_velocity_min = 1.0 * escala
	processo.initial_velocity_max = 1.8 * escala
	processo.gravity = Vector3(0.55, 0.42, 0.0)
	processo.scale_min = 1.3 * escala
	processo.scale_max = 3.4 * escala
	processo.color_ramp = _rampa_alpha(Color(0.15, 0.14, 0.14), 0.38)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.14, 0.14, 0.38)
	mat.albedo_texture = _tex_radial()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("FumacaDistante", pos, quantidade, 5.5, processo,
		_quad_particula(Vector2(1.5, 1.5), mat), true)


func _montar_ceu_vivo() -> void:
	# Nuvens baixas do entardecer andando devagar (grupos de esferas
	# achatadas translúcidas, barriga escura e topo dourado pelo material).
	var nuvem_mat := StandardMaterial3D.new()
	nuvem_mat.albedo_color = Color(0.32, 0.27, 0.34, 0.42)
	nuvem_mat.albedo_texture = _tex_radial()
	nuvem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nuvem_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nuvem_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	nuvem_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var nuvem_clara := StandardMaterial3D.new()
	nuvem_clara.albedo_color = Color(0.7, 0.48, 0.38, 0.3)
	nuvem_clara.albedo_texture = _tex_radial()
	nuvem_clara.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nuvem_clara.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nuvem_clara.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	nuvem_clara.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for k: int in 9:
		var nuvem := Node3D.new()
		nuvem.name = "Nuvem"
		nuvem.position = Vector3(_rng.randf_range(-85, 85), _rng.randf_range(37, 54),
			_rng.randf_range(-128, -98))
		nuvem.add_to_group("decor_distante")
		add_child(nuvem)
		for j: int in _rng.randi_range(3, 5):
			var quad := QuadMesh.new()
			quad.size = Vector2(_rng.randf_range(20.0, 34.0), _rng.randf_range(4.5, 7.5))
			quad.material = nuvem_clara if j % 2 == 0 else nuvem_mat
			var mi := MeshInstance3D.new()
			mi.name = "MassaNuvem"
			mi.mesh = quad
			mi.position = Vector3(float(j) * _rng.randf_range(5.0, 8.0) - 10.0,
				_rng.randf_range(-1.2, 1.2), _rng.randf_range(-2.0, 2.0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nuvem.add_child(mi)
		_nuvens.append({"no": nuvem, "velocidade": _rng.randf_range(0.35, 0.8)})
	# Lua pálida subindo + primeiras estrelas (entardecer virando noite).
	var lua_mat := StandardMaterial3D.new()
	lua_mat.albedo_color = Color(0.9, 0.92, 0.95, 0.92)
	lua_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var lua: MeshInstance3D = _esfera(self, "Lua", Vector3(-33, 39, -118), 3.1, lua_mat,
		Vector3(1, 1, 0.25), 24)
	lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lua.add_to_group("decor_distante")
	_halo(self, Vector3(-33, 39, -117), 11.0, Color(0.75, 0.82, 0.95, 0.1)) \
		.add_to_group("decor_distante")
	var estrela_mat := StandardMaterial3D.new()
	estrela_mat.albedo_color = Color(0.9, 0.93, 1.0, 0.42)
	estrela_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	estrela_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	estrela_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	estrela_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for k: int in 70:
		var s: float = _rng.randf_range(0.1, 0.26)
		_instanciar("estrela", Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)),
			Vector3(_rng.randf_range(-110, 110), _rng.randf_range(38, 95),
				_rng.randf_range(-135, -120))))
	_multimesh("Estrelas", _caixa_unitaria(), estrela_mat, _inst.get("estrela", []),
		[], 260.0, "decor_distante")
	_inst.erase("estrela")


func _montar_passaros() -> void:
	# Dois bandos em círculo lento sobre a praça/prédios (silhuetas).
	var ave_mat: StandardMaterial3D = _mat_simples(Color(0.08, 0.08, 0.1), 1.0)
	for k: int in 9:
		var ave := Node3D.new()
		ave.name = "Passaro"
		ave.add_to_group("decor_distante")
		add_child(ave)
		_caixa(ave, "CorpoAve", Vector3.ZERO, Vector3(0.16, 0.13, 0.55), ave_mat)
		var asas: Array = []
		for lado: float in [-1.0, 1.0]:
			var asa := Node3D.new()
			ave.add_child(asa)
			_caixa(asa, "Asa", Vector3(lado * 0.52, 0, 0), Vector3(1.05, 0.03, 0.32), ave_mat)
			asas.append(asa)
		var bando: int = 0 if k < 5 else 1
		_passaros.append({"no": ave,
			"centro": Vector3(2.0, 0, -22.0) if bando == 0 else Vector3(-18.0, 0, -40.0),
			"raio": 26.0 + float(k % 5) * 2.2 if bando == 0 else 34.0 + float(k) * 1.8,
			"altura": 24.0 + float(k % 4) * 1.6 if bando == 0 else 31.0 + float(k) * 0.9,
			"fase": float(k) * 1.37, "velocidade": 0.055 if bando == 0 else -0.042,
			"asa_e": asas[0], "asa_d": asas[1]})


# ================================================================ ÁUDIO
func _montar_audio() -> void:
	var violino := AudioStreamPlayer.new()
	violino.name = "ViolinoMenu"
	violino.stream = Audio.violino_menu()
	violino.volume_db = -7.0
	add_child(violino)
	violino.play()
	_vento_player = AudioStreamPlayer.new()
	_vento_player.name = "VentoPraca"
	_vento_player.stream = Audio.vento()
	_vento_player.volume_db = -13.0
	add_child(_vento_player)
	_vento_player.play()
	var grilos := AudioStreamPlayer.new()
	grilos.name = "GrilosPraca"
	grilos.stream = Audio.grilos()
	grilos.volume_db = -27.0
	add_child(grilos)
	grilos.play()
	_clique = AudioStreamPlayer.new()
	_clique.stream = Audio.clique()
	add_child(_clique)
	# Pré-aquece o ambiente da cidade viva enquanto o jogador está no
	# menu: controlador sem alvo (silencioso) só drena a fila de
	# síntese 1 som a cada 0,22s — prólogo e pós-bomba nascem prontos.
	var preaquecer: Node = Audio.criar_ambiente_cidade()
	preaquecer.name = "PreaquecerAmbienteCidade"
	add_child(preaquecer)
	Audio.preaquecer_ambiente_cidade(true, "casa")
	Audio.preaquecer_ambiente_cidade(false, "casa")
	Audio.preaquecer_ambiente_cidade(false, "rua")




# ================================================================ UI LIMPA
func _rotulo(texto: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(0.94, 0.92, 0.87))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _botao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(340, 68)
	b.add_theme_font_size_override("font_size", 30)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.05, 0.06, 0.62)
	estilo.border_color = Color(0.85, 0.8, 0.7, 0.5)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", estilo)
	var estilo_foco := estilo.duplicate() as StyleBoxFlat
	estilo_foco.bg_color = Color(0.22, 0.2, 0.16, 0.8)
	b.add_theme_stylebox_override("hover", estilo_foco)
	b.add_theme_stylebox_override("pressed", estilo_foco)
	b.add_theme_stylebox_override("focus", estilo_foco)
	return b


func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var titulo: Label = _rotulo("CINZAS DE ARACAJU", 58)
	titulo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	titulo.position = Vector2(-330, 56)
	titulo.size = Vector2(660, 84)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(titulo)

	var caixa_botoes := VBoxContainer.new()
	caixa_botoes.set_anchors_preset(Control.PRESET_CENTER)
	caixa_botoes.position = Vector2(-170, 60)
	caixa_botoes.add_theme_constant_override("separation", 18)
	camada.add_child(caixa_botoes)
	var iniciar: Button = _botao("Iniciar campanha")
	iniciar.pressed.connect(_iniciar)
	caixa_botoes.add_child(iniciar)
	var opcoes: Button = _botao("Opções")
	opcoes.pressed.connect(func() -> void:
		_clique.play()
		_painel_opcoes.visible = true)
	caixa_botoes.add_child(opcoes)

	_painel_opcoes = PanelContainer.new()
	_painel_opcoes.set_anchors_preset(Control.PRESET_CENTER)
	_painel_opcoes.position = Vector2(-300, -270)
	_painel_opcoes.custom_minimum_size = Vector2(600, 540)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.92)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(30.0)
	_painel_opcoes.add_theme_stylebox_override("panel", fundo)
	_painel_opcoes.visible = false
	camada.add_child(_painel_opcoes)

	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	_painel_opcoes.add_child(lista)
	lista.add_child(_rotulo("Opções", 36))

	lista.add_child(_rotulo("Sensibilidade da câmera", 24))
	var sens := HSlider.new()
	sens.min_value = 0.0015
	sens.max_value = 0.012
	sens.step = 0.0005
	sens.value = Config.sensibilidade
	sens.custom_minimum_size = Vector2(520, 44)
	sens.value_changed.connect(func(v: float) -> void:
		Config.sensibilidade = v
		Config.salvar())
	lista.add_child(sens)

	lista.add_child(_rotulo("Volume", 24))
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Config.volume
	vol.custom_minimum_size = Vector2(520, 44)
	vol.value_changed.connect(func(v: float) -> void:
		Config.volume = v
		Config.aplicar_volume()
		Config.salvar())
	lista.add_child(vol)

	lista.add_child(_rotulo("Dificuldade", 24))
	var dif := OptionButton.new()
	for nome: String in ["Fácil", "Normal", "Difícil"]:
		dif.add_item(nome)
	dif.selected = Config.dificuldade
	dif.custom_minimum_size = Vector2(520, 56)
	dif.add_theme_font_size_override("font_size", 26)
	dif.item_selected.connect(func(i: int) -> void:
		Config.dificuldade = i
		Config.salvar())
	lista.add_child(dif)

	lista.add_child(_rotulo("Qualidade gráfica", 24))
	var qual := OptionButton.new()
	for nome: String in ["Baixa", "Média", "Alta", "Automática"]:
		qual.add_item(nome)
	qual.selected = Config.qualidade
	qual.custom_minimum_size = Vector2(520, 56)
	qual.add_theme_font_size_override("font_size", 26)
	qual.item_selected.connect(func(i: int) -> void:
		Config.qualidade = i
		Config.salvar()
		Config.aplicar_qualidade())
	lista.add_child(qual)

	var voltar: Button = _botao("Voltar")
	voltar.pressed.connect(func() -> void:
		_clique.play()
		_painel_opcoes.visible = false)
	lista.add_child(voltar)


func _iniciar() -> void:
	_clique.play()
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")


# ============================================================ ANIMAÇÃO
func _process(delta: float) -> void:
	_tempo += delta
	# Rajada de vento: respiração lenta com picos — manda nas folhas,
	# copas, papéis e no volume do vento (tudo sincronizado).
	_rajada = clampf(0.52 + 0.3 * sin(_tempo * 0.43) * sin(_tempo * 0.17 + 1.9)
		+ 0.18 * sin(_tempo * 1.31 + 0.6), 0.08, 1.0)
	for sistema: GPUParticles3D in _folhas_sistemas:
		sistema.speed_scale = 0.65 + _rajada * 0.85
	if _vento_player != null:
		_vento_player.volume_db = lerpf(-16.5, -10.0, _rajada)

	# Feixe girando devagar, com cintilação de lâmpada velha e uma falha
	# breve a cada ~17s (o farol está destruído, mas teimoso).
	if _feixe != null:
		_feixe.rotate_y(delta * 0.2)
		var cintila: float = 0.94 + 0.06 * sin(_tempo * 23.0) * sin(_tempo * 7.3)
		var ciclo_falha: float = fmod(_tempo, 17.0)
		if ciclo_falha > 16.55 and ciclo_falha < 16.8:
			cintila *= 0.35
		if _spot_farol != null:
			_spot_farol.light_energy = 3.1 * cintila
		if _brilho_farol != null:
			_brilho_farol.light_energy = 1.5 * cintila
		if _lampada_farol_mat != null:
			_lampada_farol_mat.emission_energy_multiplier = 3.4 * cintila
		if _glow_farol_mat != null:
			_glow_farol_mat.albedo_color.a = 0.5 * cintila
		for dados: Dictionary in _cones_feixe:
			(dados["mat"] as ShaderMaterial).set_shader_parameter(
				"intensidade", float(dados["base"]) * cintila)

	# Deriva lenta de câmera: menu vivo, farol sempre no quadro.
	if _camera != null:
		_camera.position = CAM_BASE + Vector3(
			sin(_tempo * 0.07) * 1.7,
			sin(_tempo * 0.11) * 0.38,
			sin(_tempo * 0.05 + 1.2) * 0.9)
		_camera.look_at(CAM_ALVO + Vector3(sin(_tempo * 0.06) * 0.7,
			sin(_tempo * 0.09) * 0.3, 0), Vector3.UP)

	# Copas balançando dessincronizadas, mais forte na rajada.
	for dados: Dictionary in _copas:
		var copa := dados["no"] as Node3D
		if copa == null:
			continue
		var fase: float = float(dados["fase"])
		var amp: float = float(dados["amp"]) * (0.45 + _rajada)
		copa.rotation.z = amp * sin(_tempo * 0.95 + fase)
		copa.rotation.x = amp * 0.7 * sin(_tempo * 0.73 + fase * 1.7)

	# Nuvens andando com o vento, reciclando nas bordas.
	for dados: Dictionary in _nuvens:
		var nuvem := dados["no"] as Node3D
		if nuvem == null:
			continue
		nuvem.position.x += float(dados["velocidade"]) * delta * (0.6 + _rajada)
		if nuvem.position.x > 105.0:
			nuvem.position.x = -105.0

	# Pássaros em círculo, asas batendo (planeio de vez em quando).
	for dados: Dictionary in _passaros:
		var ave := dados["no"] as Node3D
		if ave == null or not ave.visible:
			continue
		var ang: float = _tempo * float(dados["velocidade"]) + float(dados["fase"])
		var centro: Vector3 = dados["centro"] as Vector3
		var raio: float = float(dados["raio"])
		ave.position = Vector3(centro.x + cos(ang) * raio,
			float(dados["altura"]) + sin(_tempo * 0.5 + float(dados["fase"])) * 1.4,
			centro.z + sin(ang) * raio * 0.72)
		ave.rotation.y = -ang + (0.0 if float(dados["velocidade"]) > 0.0 else PI)
		var planeio: float = clampf(sin(_tempo * 0.34 + float(dados["fase"]) * 2.0) * 1.6, 0.0, 1.0)
		var bater: float = lerpf(0.08, 0.62, planeio) * sin(_tempo * 6.2 + float(dados["fase"]) * 3.0)
		(dados["asa_e"] as Node3D).rotation.z = bater
		(dados["asa_d"] as Node3D).rotation.z = -bater

	# Papéis rodando e quicando no chão conforme a rajada.
	for dados: Dictionary in _papeis:
		var papel := dados["no"] as MeshInstance3D
		if papel == null:
			continue
		var fase: float = float(dados["fase"])
		var ang: float = _tempo * float(dados["velocidade"]) * (0.5 + _rajada) + fase
		var centro: Vector3 = dados["centro"] as Vector3
		var raio: float = float(dados["raio"])
		var altura: float = 0.48 + _rajada * (0.55 + 0.5 * sin(_tempo * 2.3 + fase * 2.0))
		papel.position = Vector3(centro.x + cos(ang) * raio + _tempo * 0.0,
			maxf(0.47, altura), centro.z + sin(ang) * raio)
		papel.rotation = Vector3(_tempo * 1.7 + fase, ang, _tempo * 1.15 + fase)

	# Luminária piscante (defeito intermitente, não estroboscópio).
	if _lampada_piscante_luz != null:
		var bruto: float = sin(floor(_tempo * 11.0) * 12.9898) * 43758.5453
		var sorte: float = bruto - floor(bruto)
		var fator: float = 0.12 if sorte < 0.14 else (0.55 if sorte < 0.24 else 1.0)
		_lampada_piscante_luz.light_energy = 0.95 * fator
		if _lampada_piscante_mat != null:
			_lampada_piscante_mat.emission_energy_multiplier = 2.6 * fator
		if _lampada_piscante_glow != null:
			_lampada_piscante_glow.albedo_color.a = 0.42 * fator

	# TVs ligadas cintilando + luz de aviação pulsando ao fundo.
	for i: int in _tv_materiais.size():
		var tv := _tv_materiais[i] as StandardMaterial3D
		if tv != null:
			tv.emission_energy_multiplier = 1.25 + 0.45 * sin(_tempo * 9.0 + float(i) * 2.7) \
				* sin(_tempo * 3.1 + float(i))
	if _aviacao_mat != null:
		var pulso: float = pow(maxf(sin(_tempo * 1.9), 0.0), 6.0)
		_aviacao_mat.emission_energy_multiplier = 0.25 + 3.2 * pulso
