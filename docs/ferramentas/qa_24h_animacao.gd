extends Node3D
## QA Frente A 24h animacao: cada animacao nova/refinada toca, move
## osso de verdade (variancia medida), dedos fecham por objeto,
## expressoes novas movem sobrancelha, assinatura por personagem.
## Headless: godot --headless --path . res://docs/ferramentas/qa_24h_animacao.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D

const NOVAS: Array = ["pegar_fotografia", "pegar_livro", "pegar_chave",
	"pegar_garrafa", "pegar_radio", "abrir_gaveta", "fechar_gaveta",
	"servir_cafe", "provar_comida", "despedir", "bater_palmas",
	"espreguicar", "cocar_cabeca", "ajeitar_oculos", "amarrar_cadarco",
	"vestir_mochila", "limpar_mesa"]
const REFINADAS: Array = ["pegar_xicara", "beber_cafe_paisagem",
	"subir_escada_xicara", "pegar_prato"]
const EXPR_NOVAS: Array = ["vergonha", "desconfianca", "alivio",
	"concentracao", "exausto"]

func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)

func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_anims(NOVAS, "nova")
		await _testar_anims(REFINADAS, "refinada-dedos")
		await _testar_expressoes()
		await _testar_assinatura()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)

func _montar_cena() -> void:
	_cam = Camera3D.new()
	_cam.fov = 42.0
	add_child(_cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, -28, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.78, 0.71)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.81, 0.74)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(24, 12)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.62, 0.55, 0.47)
	chao.material_override = mat_chao
	add_child(chao)
	_p = Personagem.new()
	add_child(_p)
	_p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	_esc = _p.find_child("Esqueleto", true, false)

func _osso_pos(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO

func _testar_anims(lista: Array, rotulo: String) -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in lista:
		_ok(nome in disponiveis, rotulo + " registrada " + nome)
		var tocou: bool = bool(_p.call("tocar_animacao", nome))
		var amostras: Array = []
		var dedo_max: float = 0.0
		for i: int in 150:  # ~2,5s a 60fps
			await get_tree().process_frame
			if i % 10 == 0:
				amostras.append(_osso_pos("pulso_d"))
				amostras.append(_osso_pos("cabeca"))
			var di: int = _esc.find_bone("indicador_d")
			if di >= 0:
				dedo_max = maxf(dedo_max,
					_esc.get_bone_pose_rotation(di).get_euler().length())
		var centro := Vector3.ZERO
		for a: Vector3 in amostras:
			centro += a
		centro /= maxf(amostras.size(), 1)
		var var_max: float = 0.0
		for a: Vector3 in amostras:
			var_max = maxf(var_max, a.distance_to(centro))
		_ok(tocou and var_max > 0.03, rotulo + " move " + nome,
			"desvio=%.3fm" % var_max)
		_ok(dedo_max > 0.08, rotulo + " dedos " + nome,
			"indicador_d=%.2frad" % dedo_max)
		_p.call("parar_animacao")
		await _frames(20)

func _testar_expressoes() -> void:
	var sob: Node3D = _p.find_child("SobrancelhaE", true, false)
	_p.call("definir_expressao", "neutro", 1.0)
	await _frames(40)
	var y0: float = sob.position.y
	for nome: String in EXPR_NOVAS:
		var aceitou: bool = bool(_p.call("definir_expressao", nome, 1.0))
		await _frames(50)
		_ok(aceitou and absf(sob.position.y - y0) > 0.0008,
			"expressao " + nome, "dy=%.4f" % (sob.position.y - y0))
		_p.call("definir_expressao", "neutro", 1.0)
		await _frames(40)

func _testar_assinatura() -> void:
	# Caminhada: amplitude do balanco do pulso difere por personagem
	# (assinatura de movimento), medida no osso.
	var amps: Dictionary = {}
	for id: String in ["marley", "josias", "kaick", "marquise"]:
		var q: Node3D = Personagem.new()
		q.position = Vector3(3, 0, 0)
		add_child(q)
		q.call("montar", {"identidade": id, "altura": 1.75, "lod": "perto"})
		q.set("velocidade_visual", 1.4)
		var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
		var i_d: int = esc_q.find_bone("pulso_d")
		var lo: float = 9.0
		var hi: float = -9.0
		for i: int in 180:
			await get_tree().process_frame
			var z: float = esc_q.get_bone_global_pose(i_d).origin.z
			lo = minf(lo, z)
			hi = maxf(hi, z)
		amps[id] = hi - lo
		q.queue_free()
		await _frames(3)
	print("assinatura pulso_d amplitude: ", amps)
	_ok(float(amps["kaick"]) > float(amps["josias"]) + 0.02,
		"assinatura caminhada kaick>josias", str(amps))
	_ok(float(amps["marley"]) > 0.08, "caminhada balanco real",
		"marley=%.3f" % float(amps["marley"]))

func _capturas() -> void:
	Engine.time_scale = 0.3  # tempos diferentes mesmo com fps baixo
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-rostos/animacao"
	DirAccess.make_dir_recursive_absolute(dir)
	# Tempos diferentes: pegar xicara, fotografia, caminhada, expressao.
	for nome: String in ["pegar_xicara", "pegar_fotografia", "pegar_chave"]:
		_p.call("tocar_animacao", nome)
		for t: int in 3:
			await _frames(28)
			_cam.position = Vector3(0.35, 1.62, 1.35)
			_cam.look_at(Vector3(0, 1.30, 0))
			await _salvar(dir, "%s_t%d" % [nome, t])
		_p.call("parar_animacao")
		await _frames(25)
	_p.set("velocidade_visual", 1.4)
	for t: int in 3:
		await _frames(16)
		_cam.position = Vector3(1.15, 1.45, 2.1)
		_cam.look_at(Vector3(0, 1.05, 0))
		await _salvar(dir, "caminhada_t%d" % t)
	_p.set("velocidade_visual", 0.0)
	for nome: String in EXPR_NOVAS:
		_p.call("definir_expressao", nome, 1.0)
		await _frames(45)
		_cam.position = Vector3(0.06, 1.74, 0.55)
		_cam.look_at(Vector3(0, 1.70, 0.02))
		await _salvar(dir, "expr_" + nome)

func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
