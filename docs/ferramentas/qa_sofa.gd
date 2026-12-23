extends Node3D
## Captura rapida no enquadramento do print do usuario (sofa/TV):
## Marley sentado de frente, familia em linha e close de rosto.
const PersonagemScript := preload("res://scripts/personagem.gd")
func _ready() -> void:
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -28, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.80, 0.78, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.78, 0.72)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new(); plano.size = Vector2(14, 10)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.62, 0.55, 0.46)
	chao.material_override = mat_chao
	add_child(chao)
	# Sofa simples (assento/encosto/bracos) p/ ler maos e pose.
	var mat_sofa := StandardMaterial3D.new()
	mat_sofa.albedo_color = Color(0.32, 0.20, 0.14)
	mat_sofa.roughness = 0.85
	for dados: Array in [[Vector3(0, 0.24, -0.05), Vector3(1.5, 0.48, 0.85)],
			[Vector3(0, 0.62, -0.42), Vector3(1.5, 0.85, 0.22)],
			[Vector3(-0.82, 0.45, -0.05), Vector3(0.22, 0.65, 0.85)],
			[Vector3(0.82, 0.45, -0.05), Vector3(0.22, 0.65, 0.85)]]:
		var parte := MeshInstance3D.new()
		var caixa := BoxMesh.new(); caixa.size = dados[1]
		parte.mesh = caixa
		parte.material_override = mat_sofa
		parte.position = dados[0]
		add_child(parte)
	var marley: Node3D = PersonagemScript.new()
	marley.position = Vector3(0, 0.02, 0)
	add_child(marley)
	marley.montar({"identidade": "marley", "altura": 1.9, "cavanhaque": true,
		"estilo_cabelo": "social", "idade": 0.12, "lod": "perto",
		"camisa": Color(0.20, 0.23, 0.28), "calca": Color(0.24, 0.27, 0.36)})
	marley.set("sentado", true)
	var elenco: Array = [
		["Amaric", 2.2, {"identidade": "amaric", "altura": 1.88, "largura": 1.28, "barriga": 0.09, "barba": true, "volume": 1.3, "estilo_cabelo": "curto", "lod": "perto"}],
		["Marquise", 3.1, {"identidade": "marquise", "altura": 1.58, "feminino": true, "largura": 1.14, "volume": 1.16, "estilo_cabelo": "comprido", "lod": "perto"}],
		["Josias", 3.9, {"identidade": "josias", "altura": 1.7, "largura": 0.82, "barba": true, "volume": 0.84, "estilo_cabelo": "grisalho", "postura": 0.55, "lod": "perto"}],
		["Kaick", 4.7, {"identidade": "kaick", "altura": 1.75, "oculos": true, "cavanhaque": true, "estilo_cabelo": "cacheado", "lod": "perto", "camisa": Color(0.24, 0.3, 0.26)}],
		["Vizinha", 5.5, {"identidade": "vizinha", "altura": 1.62, "feminino": true, "estilo_cabelo": "coque", "lod": "perto"}],
	]
	for item: Array in elenco:
		var corpo: Node3D = PersonagemScript.new()
		corpo.position = Vector3(item[1], 0, 0)
		add_child(corpo)
		corpo.montar(item[2])
	await _frames(70)
	cam.position = Vector3(0.55, 1.28, 2.35); cam.look_at(Vector3(0, 0.95, 0))
	await _frames(8); await _capturar("sofa_marley")
	cam.position = Vector3(0.18, 1.52, 0.95); cam.look_at(Vector3(0, 1.38, 0))
	await _frames(8); await _capturar("sofa_marley_close")
	cam.position = Vector3(3.85, 1.45, 4.4); cam.look_at(Vector3(3.85, 1.0, 0))
	await _frames(8); await _capturar("familia_npcs")
	# Enquadramentos dos prints 23:45: nuca de costas no sofa e
	# Marquise/Josias de perto (rosto legivel, ombro, cabelo).
	cam.position = Vector3(0.35, 1.62, -1.55); cam.look_at(Vector3(0, 1.32, 0))
	await _frames(8); await _capturar("sofa_marley_costas")
	cam.position = Vector3(3.5, 1.5, 1.9); cam.look_at(Vector3(3.5, 1.32, 0))
	await _frames(8); await _capturar("marquise_josias_close")
	print("QA_SOFA ok")
	get_tree().quit(0)
func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
func _capturar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/sofa-capturas")
	img.save_png("/tmp/sofa-capturas/" + nome + ".png")
	print("CAPTURA ", nome)
