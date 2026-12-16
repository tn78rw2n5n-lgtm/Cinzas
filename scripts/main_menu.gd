extends Node3D
## Menu limpo: farol destruído da Farolândia ao entardecer, torre octogonal
## com faixas preto/branco inclinada e quebrada, feixe de luz girando,
## neblina, folhas voando no vento e violino melancólico suave sintetizado.
## Só "Iniciar campanha" e "Opções" (sensibilidade, volume, dificuldade,
## qualidade Baixa/Média/Alta/Automática — tudo persistido).

const C := preload("res://scripts/construtor.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")

var _feixe: Node3D
var _camera: Camera3D
var _tempo: float = 0.0
var _painel_opcoes: PanelContainer
var _clique: AudioStreamPlayer


func _ready() -> void:
	_montar_cenario()
	_montar_ui()
	_montar_audio()
	Config.aplicar_qualidade()


func _montar_cenario() -> void:
	# Ambiente: céu de fim de tarde empoeirado, neblina, tonemap cinematográfico.
	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.16, 0.2, 0.3)
	ceu_mat.sky_horizon_color = Color(0.72, 0.52, 0.38)
	ceu_mat.ground_bottom_color = Color(0.1, 0.09, 0.08)
	ceu_mat.ground_horizon_color = Color(0.5, 0.4, 0.32)
	ceu_mat.sun_angle_max = 18.0
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.52, 0.42)
	env.fog_density = 0.011
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82
	env.adjustment_contrast = 1.06
	var ambiente := WorldEnvironment.new()
	ambiente.environment = env
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-24.0, -38.0, 0.0)
	sol.light_color = Color(1.0, 0.78, 0.58)
	sol.light_energy = 1.15
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 90.0
	sol.add_to_group("sol")
	add_child(sol)

	_camera = Camera3D.new()
	_camera.position = Vector3(-8.5, 3.8, 20.0)
	_camera.fov = 48.0
	add_child(_camera)
	_camera.look_at(Vector3(4.5, 7.2, -12.0), Vector3.UP)

	# Chão de praça destruída + entulho.
	C.caixa(self, "Chao", Vector3(0, -0.5, -6), Vector3(110, 1, 80), Color(0.3, 0.28, 0.25), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i: int in 46:
		var px: float = rng.randf_range(-26.0, 30.0)
		var pz: float = rng.randf_range(-24.0, 8.0)
		if absf(px - 5.0) < 4.0 and absf(pz + 13.0) < 4.0:
			continue
		var tam: float = rng.randf_range(0.4, 1.8)
		C.caixa(self, "Entulho", Vector3(px, tam * 0.22, pz), Vector3(tam, tam * 0.45, tam * 0.8),
			Color(0.34, 0.32, 0.3).darkened(rng.randf_range(0.0, 0.35)), false,
			Vector3(rng.randf_range(-14, 14), rng.randf_range(0, 180), rng.randf_range(-10, 10)))
	# Silhuetas de prédios/casas destruídas ao fundo.
	for i: int in 9:
		var px2: float = -34.0 + float(i) * 9.0 + rng.randf_range(-1.5, 1.5)
		var alt: float = rng.randf_range(4.0, 11.0)
		C.caixa(self, "RuinaFundo", Vector3(px2, alt * 0.5, -34.0 - rng.randf_range(0, 6)),
			Vector3(rng.randf_range(5, 8), alt, 6), Color(0.24, 0.22, 0.21), false,
			Vector3(0, rng.randf_range(-6, 6), rng.randf_range(-2.5, 2.5)))

	# Farol da Farolândia destruído: base + torre octogonal em faixas
	# preto/branco, inclinada, topo quebrado, lanterna torta com feixe.
	var farol := Node3D.new()
	farol.name = "Farol"
	farol.position = Vector3(5.0, 0.0, -13.0)
	farol.rotation_degrees = Vector3(1.6, 0.0, -2.4)
	add_child(farol)
	C.cilindro(farol, "Base", Vector3(0, 0.7, 0), 2.5, 2.9, 1.4, Color(0.4, 0.38, 0.35), false, Vector3.ZERO, 8)
	var alturas: Array = [3.2, 3.0, 2.8, 2.5, 2.2, 1.7]
	var y: float = 1.4
	for i: int in alturas.size():
		var h: float = float(alturas[i])
		var r_base: float = lerpf(1.85, 1.05, float(i) / float(alturas.size()))
		var r_topo: float = lerpf(1.85, 1.05, float(i + 1) / float(alturas.size()))
		var cor: Color = Color(0.78, 0.75, 0.7) if i % 2 == 0 else Color(0.13, 0.13, 0.15)
		var inclinacao: Vector3 = Vector3(0, 0, 0)
		if i == alturas.size() - 1:
			inclinacao = Vector3(4.0, 0.0, 7.0)  # trecho final quebrado/torto
		C.cilindro(farol, "Faixa%d" % i, Vector3(0, y + h * 0.5, 0), r_topo, r_base, h, cor, false, inclinacao, 8)
		y += h
	# Galeria + lanterna quebrada.
	C.cilindro(farol, "Galeria", Vector3(0.35, y + 0.15, 0), 1.35, 1.35, 0.3, Color(0.16, 0.16, 0.18), false, Vector3(3, 0, 6), 8)
	C.cilindro(farol, "Lanterna", Vector3(0.5, y + 0.95, 0), 0.72, 0.8, 1.3, Color(0.1, 0.11, 0.13), false, Vector3(3, 0, 6), 8)
	C.esfera(farol, "Lampada", Vector3(0.5, y + 0.95, 0), 0.42, Color(1.0, 0.9, 0.68), Vector3.ONE, false, 0.3)
	C.cilindro(farol, "TelhadoLanterna", Vector3(0.62, y + 1.85, 0), 0.12, 0.95, 0.7, Color(0.2, 0.12, 0.1), false, Vector3(9, 0, 13), 8)
	# Pedaço caído da torre no chão.
	C.cilindro(self, "PedacoFarol", Vector3(10.5, 0.9, -8.0), 1.0, 1.15, 3.4, Color(0.7, 0.67, 0.62), false, Vector3(88, 24, 0), 8)

	# Feixe de luz girando: cone translúcido + SpotLight.
	_feixe = Node3D.new()
	_feixe.name = "Feixe"
	_feixe.position = Vector3(5.5, y + 0.95, -13.0)
	add_child(_feixe)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 4.2
	cone.height = 34.0
	cone.radial_segments = 20
	var cone_mi := MeshInstance3D.new()
	cone_mi.mesh = cone
	cone_mi.material_override = C.material(Color(1.0, 0.9, 0.66, 0.10))
	cone_mi.position = Vector3(0, 0, -17.0)
	cone_mi.rotation_degrees = Vector3(-96.0, 0, 0)
	cone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe.add_child(cone_mi)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.9, 0.7)
	spot.light_energy = 2.6
	spot.spot_range = 55.0
	spot.spot_angle = 11.0
	spot.rotation_degrees = Vector3(-6.0, 180.0, 0)
	_feixe.add_child(spot)
	var brilho := OmniLight3D.new()
	brilho.light_color = Color(1.0, 0.88, 0.64)
	brilho.light_energy = 1.4
	brilho.omni_range = 9.0
	_feixe.add_child(brilho)

	# Folhas voando no vento.
	var folhas := GPUParticles3D.new()
	folhas.name = "Folhas"
	folhas.amount = 140
	folhas.lifetime = 7.0
	folhas.position = Vector3(-16.0, 4.5, -4.0)
	folhas.visibility_aabb = AABB(Vector3(-30, -8, -30), Vector3(70, 20, 50))
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(1.0, -0.12, 0.25)
	processo.spread = 26.0
	processo.initial_velocity_min = 2.2
	processo.initial_velocity_max = 4.6
	processo.gravity = Vector3(0.4, -0.55, 0.0)
	processo.scale_min = 0.7
	processo.scale_max = 1.5
	processo.angular_velocity_min = -160.0
	processo.angular_velocity_max = 160.0
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	processo.emission_box_extents = Vector3(3.0, 3.5, 13.0)
	processo.color = Color(0.55, 0.42, 0.2, 0.9)
	folhas.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.11)
	var mat_folha := StandardMaterial3D.new()
	mat_folha.albedo_color = Color(0.58, 0.44, 0.2)
	mat_folha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_folha.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_folha.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat_folha
	folhas.draw_pass_1 = quad
	folhas.add_to_group("particulas")
	add_child(folhas)


func _montar_audio() -> void:
	var violino := AudioStreamPlayer.new()
	violino.stream = Audio.violino_menu()
	violino.volume_db = -7.0
	add_child(violino)
	violino.play()
	var vento := AudioStreamPlayer.new()
	vento.stream = Audio.vento()
	vento.volume_db = -13.0
	add_child(vento)
	vento.play()
	_clique = AudioStreamPlayer.new()
	_clique.stream = Audio.clique()
	add_child(_clique)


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


func _process(delta: float) -> void:
	_tempo += delta
	if _feixe != null:
		_feixe.rotate_y(delta * 0.22)
	if _camera != null:
		# Deriva lenta de câmera: menu vivo, sem tirar o farol do quadro.
		_camera.position.x = -8.5 + sin(_tempo * 0.07) * 1.6
		_camera.position.y = 3.8 + sin(_tempo * 0.11) * 0.35
		_camera.look_at(Vector3(4.5, 7.2, -12.0), Vector3.UP)
