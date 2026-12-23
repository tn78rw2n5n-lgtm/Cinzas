extends Node3D
## QA Frente A 24h rostos/corpos (prints 2026-12-23 02:16):
## pecas fora do rosto, franja bicolor, cavanhaque mancha, braco
## rasgado, mao deformada, gola serrilhada.
## Headless: godot --headless --path . res://docs/ferramentas/qa_24h_rostos.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_rostos.tscn -- --captura=antes|depois
## Enquadramentos = prints: marley_frontal, marquise_cozinha, jantar_close.
const CorpoMint := preload("res://scripts/corpo_mint.gd")
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _modo: String = ""
var _cam: Camera3D
var _corpos: Dictionary = {}

const ELENCO: Array = [
	["marley", {"identidade": "marley", "altura": 1.9, "cavanhaque": true,
		"idade": 0.12, "lod": "perto"}],
	["amaric", {"identidade": "amaric", "altura": 1.88, "largura": 1.28,
		"barriga": 0.09, "barba": true, "volume": 1.3, "idade": 0.55, "lod": "perto"}],
	["marquise", {"identidade": "marquise", "altura": 1.58, "feminino": true,
		"largura": 1.14, "volume": 1.16, "idade": 0.5, "lod": "perto"}],
	["josias", {"identidade": "josias", "altura": 1.7, "largura": 0.82,
		"barba": true, "volume": 0.84, "idade": 0.92, "postura": 0.3, "lod": "perto"}],
	["kaick", {"identidade": "kaick", "altura": 1.75, "oculos": true,
		"cavanhaque": true, "idade": 0.15, "lod": "perto"}],
	["vizinha", {"identidade": "vizinha", "altura": 1.62, "feminino": true,
		"idade": 0.62, "lod": "perto"}],
]
# Pecas soltas que flutuavam nos prints: nao podem existir mais.
const PROIBIDAS: Array = ["FioSolto0", "BochechaE", "BochechaD", "SulcoNariz",
	"AsaNarizE", "AsaNarizD", "HeliceE", "HeliceD", "ConchaE", "ConchaD",
	"LobuloE", "LobuloD", "RugaGlabelaE", "LinhaTestaE", "CupidoE",
	"FiltroLabio", "CantoBocaE", "SombraOrbitaE", "DobraPalpebra",
	"CarunculaE", "AnelIrisE", "TendaoPescocoE", "ClaviculaE", "Pingente",
	"PomoAdao"]
# Pecas que a animacao usa: tem que continuar existindo.
const OBRIGATORIAS: Array = ["OlhoE", "OlhoD", "SobrancelhaE", "SobrancelhaD",
	"Boca", "LabioSuperior", "LabioInferior", "LinhaBoca", "Palpebra",
	"Cilios", "PalpebraInferiorE", "CabeloCap", "GolaCamisa"]

func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--captura="):
			_modo = arg.trim_prefix("--captura=")
	_montar_cena()
	await _frames(5)
	_asserts()
	await _asserts_animacao()
	if _modo != "":
		await _capturas()
	print("QA_24H_ROSTOS pass=%d fail=%d captura=%s" % [_pass, _fail, _modo])
	get_tree().quit(0 if (_fail == 0 or _modo == "antes") else 1)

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
	var x: float = 0.0
	for item: Array in ELENCO:
		var r: Dictionary = CorpoMint.montar(item[1])
		var raiz: Node3D = r["raiz"]
		raiz.position = Vector3(x, 0, 0)
		add_child(raiz)
		_corpos[item[0]] = {"raiz": raiz, "r": r, "x": x,
			"altura": float(item[1]["altura"]), "op": item[1]}
		x += 1.15

func _achar(raiz: Node, nome: String) -> Node:
	return raiz.find_child(nome, true, false)

func _asserts() -> void:
	# 1. Nenhuma peca solta proibida em ninguem do elenco.
	var achadas: Array = []
	for id: String in _corpos.keys():
		for nome: String in PROIBIDAS:
			if _achar(_corpos[id]["raiz"], nome) != null:
				achadas.append(id + ":" + nome)
	_ok(achadas.is_empty(), "1 sem pecas soltas", str(achadas))
	# 2. Pecas que a animacao usa continuam la (marley+marquise).
	var faltam: Array = []
	for id: String in ["marley", "marquise", "josias"]:
		for nome: String in OBRIGATORIAS:
			if _achar(_corpos[id]["raiz"], nome) == null:
				faltam.append(id + ":" + nome)
	_ok(faltam.is_empty(), "2 pecas da animacao presentes", str(faltam))
	# 3. Cabelo uma forma escura: cores do cap sem faixa clara
	# (amplitude de luminancia pequena; josias grisalho incluso).
	for id: String in ["marley", "marquise", "josias"]:
		var cap: MeshInstance3D = _achar(_corpos[id]["raiz"], "CabeloCap")
		var arr: Array = cap.mesh.surface_get_arrays(0)
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var lo: float = 9.0
		var hi: float = -9.0
		for c: Color in cores:
			lo = minf(lo, c.get_luminance())
			hi = maxf(hi, c.get_luminance())
		_ok(hi - lo < 0.13, "3 cabelo sem faixa bicolor " + id,
			"lum %.3f..%.3f" % [lo, hi])
	# 4/5/6. Zonas limpas na malha (pos ja escalada/morphada).
	_zonas("marley", false)
	_zonas("marquise", true)
	_zonas("josias", false)

func _zonas(id: String, feminino: bool) -> void:
	var r: Dictionary = _corpos[id]["r"]
	var esc: float = float(r["escala"])
	var mi: MeshInstance3D = (r["malhas"] as Array)[0]
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var camisa_no_antebraco: int = 0
	var pele_no_ombro: int = 0
	var camisa_na_cabeca: int = 0
	var mistura_max: float = 0.0
	for i: int in pos.size():
		var p: Vector3 = pos[i] / esc
		var zona: int = int(round(cor[i].r * 5.0))
		mistura_max = maxf(mistura_max, cor[i].b)
		if not feminino and zona == 1 and p.y > 0.92 and p.y < 1.24 \
				and absf(p.x) > 0.22:
			camisa_no_antebraco += 1
		if zona == 0 and p.y > 1.42 and p.y < 1.56 and absf(p.x) > 0.085:
			pele_no_ombro += 1
		if zona == 1 and p.y > 1.60 and absf(p.x) < 0.10:
			camisa_na_cabeca += 1
	if not feminino:
		_ok(camisa_no_antebraco == 0, "4 manga nao rasga antebraco " + id,
			"verts=%d" % camisa_no_antebraco)
	_ok(pele_no_ombro <= 4, "5 ombro sem mancha de pele " + id,
		"verts=%d" % pele_no_ombro)
	_ok(camisa_na_cabeca == 0, "6 cabeca sem zona de camisa " + id,
		"verts=%d" % camisa_na_cabeca)
	_ok(mistura_max <= 0.20, "7 mistura de zona contida " + id,
		"max=%.3f" % mistura_max)

func _asserts_animacao() -> void:
	# Regressao: personagem.gd monta, fala (boca abre), pisca e anda
	# sem as pecas removidas (guards de null) e sem erro.
	var p: Node3D = Personagem.new()
	add_child(p)
	p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	p.set("falando", true)
	p.set("velocidade_visual", 1.4)
	if p.has_method("definir_expressao"):
		p.call("definir_expressao", "medo", 0.8, 1.0)
	var boca: Node3D = _achar(p, "LinhaBoca")
	var esc0: float = boca.scale.y if boca != null else -1.0
	var abriu: bool = false
	for i: int in 90:
		await get_tree().process_frame
		if boca != null and boca.scale.y > esc0 + 0.05:
			abriu = true
	_ok(boca != null and abriu, "8 regressao animacao fala/boca",
		"esc0=%.3f esc=%.3f" % [esc0, boca.scale.y if boca != null else -1.0])
	p.queue_free()
	await _frames(3)

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-rostos/" + _modo
	DirAccess.make_dir_recursive_absolute(dir)
	# Marley frontal (print 55b1: tronco p/ cima, braco a mostra).
	await _foto(dir, "marley_frontal", "marley",
		Vector3(0.10, -0.28, 1.55), Vector3(0, -0.42, 0))
	# Marquise cozinha (print 5efe centro: cintura p/ cima, 3/4).
	await _foto(dir, "marquise_cozinha", "marquise",
		Vector3(0.35, -0.18, 1.35), Vector3(0, -0.30, 0))
	# Jantar close (print 5efe/3e10): perfis frente a frente.
	var xm: float = float(_corpos["marley"]["x"])
	var xq: float = float(_corpos["marquise"]["x"])
	var xj: float = float(_corpos["josias"]["x"])
	(_corpos["marley"]["raiz"] as Node3D).rotation.y = PI * 0.5
	(_corpos["josias"]["raiz"] as Node3D).rotation.y = -PI * 0.5
	_cam.position = Vector3((xm + xj) * 0.5, 1.62, 2.5)
	_cam.look_at(Vector3((xm + xj) * 0.5, 1.45, 0))
	await _frames(6)
	await _salvar(dir, "jantar_close")
	(_corpos["marley"]["raiz"] as Node3D).rotation.y = 0.0
	(_corpos["josias"]["raiz"] as Node3D).rotation.y = 0.0
	# Extras de conferencia: perfil close, mao, elenco.
	await _foto(dir, "marley_perfil", "marley",
		Vector3(0.62, 0.02, 0.12), Vector3(0, -0.03, 0))
	await _foto(dir, "marquise_perfil", "marquise",
		Vector3(0.58, 0.02, 0.12), Vector3(0, -0.03, 0))
	_cam.position = Vector3(xm + 0.58, 0.95, 0.45)
	_cam.look_at(Vector3(xm + 0.33, 0.82, 0.02))
	await _frames(6)
	await _salvar(dir, "marley_mao")
	_cam.position = Vector3(xq + 0.6, 1.62, 3.4)
	_cam.look_at(Vector3(xq + 0.6, 1.35, 0))
	await _frames(6)
	await _salvar(dir, "elenco")

func _foto(dir: String, nome: String, id: String, desloc: Vector3,
		alvo_desloc: Vector3) -> void:
	var x: float = float(_corpos[id]["x"])
	var altura: float = float(_corpos[id]["altura"])
	var olho_y: float = altura * 0.905
	_cam.position = Vector3(x, olho_y, 0) + desloc
	_cam.look_at(Vector3(x, olho_y, 0.02) + alvo_desloc)
	await _frames(6)
	await _salvar(dir, nome)

func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
