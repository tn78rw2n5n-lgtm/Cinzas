extends Node3D
## QA casa+corpos Mint: familia em linha, poses e capturas.
const PersonagemScript := preload("res://scripts/personagem.gd")
var _pass := 0
var _fail := 0
func _ok(cond: bool, nome: String) -> void:
	if cond: _pass += 1; print("PASS ", nome)
	else: _fail += 1; print("FAIL ", nome)
func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.55, 4.6)
	cam.fov = 42.0
	add_child(cam)
	cam.look_at(Vector3(0, 1.05, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -28, 0)
	sol.light_energy = 1.15
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.76, 0.80)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.74, 0.72)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new(); plano.size = Vector2(14, 10)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new(); mat_chao.albedo_color = Color(0.55, 0.48, 0.40)
	chao.material_override = mat_chao
	add_child(chao)
	var elenco: Array = [
		["Marley", -1.85, {"identidade": "marley", "altura": 1.9, "cavanhaque": true, "estilo_cabelo": "social", "idade": 0.12, "lod": "perto", "camisa": Color(0.31,0.36,0.41), "calca": Color(0.24,0.27,0.36)}],
		["Amaric", -0.92, {"identidade": "amaric", "altura": 1.88, "largura": 1.28, "barriga": 0.09, "barba": true, "volume": 1.3, "estilo_cabelo": "curto", "lod": "perto"}],
		["Marquise", 0.0, {"identidade": "marquise", "altura": 1.58, "feminino": true, "largura": 1.14, "volume": 1.16, "estilo_cabelo": "comprido", "lod": "perto"}],
		["Josias", 0.82, {"identidade": "josias", "altura": 1.7, "largura": 0.82, "barba": true, "volume": 0.84, "estilo_cabelo": "grisalho", "postura": 0.55, "lod": "perto"}],
		["Kaick", 1.62, {"identidade": "kaick", "altura": 1.75, "oculos": true, "cavanhaque": true, "estilo_cabelo": "cacheado", "lod": "perto", "camisa": Color(0.24,0.3,0.26)}],
	]
	var corpos: Array = []
	for item: Array in elenco:
		var corpo: Node3D = PersonagemScript.new()
		corpo.name = item[0]
		corpo.position = Vector3(item[1], 0, 0)
		add_child(corpo)
		corpo.montar(item[2])
		corpos.append(corpo)
		_ok(corpo.get_child_count() > 0, "montou " + item[0])
	await _frames(30)
	await _capturar("01_familia_linha")
	# Close rosto Marley
	cam.position = Vector3(-1.85, 1.72, 1.05); cam.look_at(Vector3(-1.85, 1.66, 0))
	await _frames(10); await _capturar("02_marley_rosto")
	cam.position = Vector3(-0.45, 1.62, 1.5); cam.look_at(Vector3(-0.45, 1.52, 0))
	await _frames(10); await _capturar("03_amaric_marquise_rosto")
	# Caminhada/corrida: prova de movimento por pose do esqueleto
	var marley: Node3D = corpos[0]
	marley.position = Vector3(-1.85, 0, 0.6)
	cam.position = Vector3(-1.2, 1.5, 3.4); cam.look_at(Vector3(-1.85, 1.0, 0.4))
	marley.definir_movimento(Vector2(0, 1.4))
	await _frames(45); await _capturar("04_marley_andando_a")
	var img_a: Image = get_viewport().get_texture().get_image()
	await _frames(18); await _capturar("05_marley_andando_b")
	var img_b: Image = get_viewport().get_texture().get_image()
	_ok(_diff(img_a, img_b) > 0.002, "movimento andando diff=%.4f" % _diff(img_a, img_b))
	marley.definir_movimento(Vector2(0, 3.15))
	await _frames(40); await _capturar("06_marley_correndo")
	# Sentado (jantar/sofa) e animacoes nomeadas
	marley.definir_movimento(Vector2.ZERO)
	marley.set("sentado", true)
	await _frames(50); await _capturar("07_marley_sentado")
	marley.set("sentado", false)
	await _frames(30)
	for anim: String in ["comer", "mexer_celular", "abracar", "desligar_tv", "deitar_cama"]:
		var ok_anim: bool = marley.tocar_animacao(anim)
		_ok(ok_anim, "animacao " + anim)
		await _frames(35)
		await _capturar("08_anim_" + anim)
	print("QA_CASA_MINT pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
func _capturar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/casa-mint-capturas")
	img.save_png("/tmp/casa-mint-capturas/" + nome + ".png")
	print("CAPTURA ", nome)
func _diff(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size(): return 0.0
	var soma := 0.0; var n := 0
	for yy: int in range(0, a.get_height(), 8):
		for xx: int in range(0, a.get_width(), 8):
			var ca: Color = a.get_pixel(xx, yy); var cb: Color = b.get_pixel(xx, yy)
			soma += absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b); n += 1
	return soma / maxf(float(n), 1.0)
