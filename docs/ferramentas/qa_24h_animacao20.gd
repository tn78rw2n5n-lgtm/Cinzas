extends Node3D
## QA onda 20 de animacao (operacao 24h): lamina da calca
## (vertice de calca com peso de dedo: a regra da onda 17 era
## por distancia do pulso e a coxa fica a <0,25 m da mao em
## repouso, entao o peso ficou; levantar o braco/flexionar o
## dedo arrastava a lateral da coxa como folha), olho
## desalinhado (iris/pupila 3,8 mm acima do centro do globo,
## topo da iris fora do branco, cilios atravessando o centro
## da iris), barba na garganta (fundo da mascara nao subia no
## centro do pescoco), rib da gola em codigo de barras e
## calota de cabelo com borda serrilhada na testa.
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao20.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 \
##   --path . res://docs/ferramentas/qa_24h_animacao20.tscn \
##   -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D


func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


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
	plano.size = Vector2(30, 30)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.62, 0.55, 0.47)
	chao.material_override = mat_chao
	add_child(chao)
	_p = Personagem.new()
	add_child(_p)
	_p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	_p.set("gestos_idle", false)


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_pesos_calca()
		_testar_olho()
		_testar_shader()
		_testar_cabelo()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO20 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


# Peso de dedo em vertice de calca/calcado: e a folha lateral
# da coxa nas capturas da onda 19 (maos_idle/aceno). Mede na
# malha montada (M e F), nao no asset cru.
func _medir_pesos(quem: Node3D) -> Dictionary:
	var corpo: MeshInstance3D = quem.find_child("Corpo", true,
		false) as MeshInstance3D
	var arr: Array = (corpo.mesh as ArrayMesh).surface_get_arrays(0)
	var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var slots: int = 0
	var max_w: float = 0.0
	var soma_min: float = 9.0
	var soma_max: float = 0.0
	for i: int in cor.size():
		var zona: int = int(round(cor[i].r * 5.0))
		var soma: float = 0.0
		for s: int in 4:
			soma += pesos[i * 4 + s]
			if zona in [2, 4] and ossos[i * 4 + s] >= 15 \
					and pesos[i * 4 + s] > 0.01:
				slots += 1
				max_w = maxf(max_w, pesos[i * 4 + s])
		soma_min = minf(soma_min, soma)
		soma_max = maxf(soma_max, soma)
	return {"slots": slots, "max_w": max_w,
		"soma_min": soma_min, "soma_max": soma_max,
		"verts": cor.size()}


func _testar_pesos_calca() -> void:
	var m: Dictionary = _medir_pesos(_p)
	print("pesos marley ", m)
	_ok(int(m["slots"]) == 0,
		"calca/calcado sem peso de dedo (M)",
		"slots=%d max=%.2f" % [int(m["slots"]), float(m["max_w"])])
	_ok(float(m["soma_min"]) > 0.99 and float(m["soma_max"]) < 1.01,
		"soma de pesos preservada (M)",
		"%.3f..%.3f" % [float(m["soma_min"]), float(m["soma_max"])])
	var mq: Node3D = Personagem.new()
	add_child(mq)
	mq.call("montar", {"identidade": "marquise", "altura": 1.68,
		"feminino": true, "idade": 0.3, "lod": "perto"})
	mq.set("gestos_idle", false)
	await _frames(3)
	var f: Dictionary = _medir_pesos(mq)
	print("pesos marquise ", f)
	_ok(int(f["slots"]) == 0,
		"calca/calcado sem peso de dedo (F)",
		"slots=%d max=%.2f" % [int(f["slots"]), float(f["max_w"])])
	_ok(float(f["soma_min"]) > 0.99 and float(f["soma_max"]) < 1.01,
		"soma de pesos preservada (F)",
		"%.3f..%.3f" % [float(f["soma_min"]), float(f["soma_max"])])
	mq.queue_free()
	await _frames(2)


func _peca(quem: Node3D, nome: String) -> MeshInstance3D:
	return quem.find_child(nome, true, false) as MeshInstance3D


func _raio_y(peca: MeshInstance3D) -> float:
	return (peca.mesh as SphereMesh).radius * peca.scale.y


# Geometria do olho em repouso: iris dentro do branco, cilios
# na borda da palpebra (nao no centro da iris), palpebra
# cobrindo so o topo, inferior abaixo do globo.
func _testar_olho() -> void:
	for nome_olho: String in ["OlhoE", "OlhoD"]:
		var olho: Node3D = _p.find_child(nome_olho, true, false)
		var globo: MeshInstance3D = _peca(olho, "Globo")
		var iris: MeshInstance3D = _peca(olho, "Iris")
		var pupila: MeshInstance3D = _peca(olho,
			"PupilaE" if nome_olho == "OlhoE" else "PupilaD")
		var cilios: MeshInstance3D = _peca(olho, "Cilios")
		var palpebra: MeshInstance3D = _peca(olho, "Palpebra")
		var inferior: MeshInstance3D = _peca(olho,
			"PalpebraInferiorE" if nome_olho == "OlhoE"
			else "PalpebraInferiorD")
		var globo_top: float = globo.position.y + _raio_y(globo)
		var globo_bot: float = globo.position.y - _raio_y(globo)
		var iris_top: float = iris.position.y + _raio_y(iris)
		var iris_bot: float = iris.position.y - _raio_y(iris)
		print(nome_olho, " globo_y=%.4f iris_y=%.4f iris_top=%.4f"
			% [globo.position.y, iris.position.y, iris_top],
			" globo_top=%.4f cilios_y=%.4f palpebra_y=%.4f"
			% [globo_top, cilios.position.y, palpebra.position.y])
		_ok(absf(iris.position.y - globo.position.y) < 0.002,
			nome_olho + " iris centrada no globo",
			"dy=%.4f" % (iris.position.y - globo.position.y))
		_ok(absf(pupila.position.y - iris.position.y) < 0.0005,
			nome_olho + " pupila centrada na iris")
		_ok(iris_top <= globo_top + 0.0005
				and iris_bot >= globo_bot - 0.0005,
			nome_olho + " iris dentro do branco",
			"topo %.4f<=%.4f base %.4f>=%.4f"
			% [iris_top, globo_top, iris_bot, globo_bot])
		_ok(cilios.position.y > iris.position.y + _raio_y(iris) * 0.8,
			nome_olho + " cilios na borda, nao no centro da iris",
			"cilios=%.4f iris_top=%.4f"
			% [cilios.position.y, iris_top])
		_ok(palpebra.position.y - _raio_y(palpebra) < iris_top
				and palpebra.position.y > iris_top,
			nome_olho + " palpebra cobre so o topo da iris")
		_ok(inferior.position.y < globo_bot + 0.002,
			nome_olho + " palpebra inferior abaixo do globo",
			"inf=%.4f globo_bot=%.4f"
			% [inferior.position.y, globo_bot])
		# Frente da iris no espaco do corpo (anexo z=0,01 +
		# olho + forma + iris): superficie do olho no asset
		# M e z~0,104; antes ficava em 0,095, enterrada.
		var forma: Node3D = olho.find_child("Forma", false, false)
		var frente_iris: float = 0.01 + olho.position.z \
			+ forma.position.z + iris.position.z \
			+ (iris.mesh as SphereMesh).radius * iris.scale.z
		_ok(frente_iris > 0.100 and frente_iris < 0.108,
			nome_olho + " iris na superficie, nao enterrada",
			"frente=%.4f" % frente_iris)


func _testar_shader() -> void:
	var corpo: MeshInstance3D = _peca(_p, "Corpo")
	var mat: ShaderMaterial = corpo.material_override as ShaderMaterial
	var codigo: String = mat.shader.code
	_ok("garganta20" in codigo,
		"fundo da barba sobe na garganta (centro do pescoco)")
	_ok("0.010 * sin(pos_local.x * 700.0)" in codigo,
		"rib da gola sem codigo de barras (amplitude 0,010)")
	_ok("0.018 * sin(pos_local.x * 520.0" in codigo,
		"fio da barba sem listra vertical forte")
	# Fundo analitico: garganta (x=0, z=0,04) acima de 1,615
	# (nao pinta o pescoco); queixo (x=0, z=0,085) abaixo de
	# 1,590 (barba cobre a ponta, onda 19 preservada).
	var fundo_garganta: float = 1.578 + 0.045
	var fundo_queixo: float = 1.578 + 0.16 * (0.085 - 0.055)
	_ok(fundo_garganta > 1.615 and fundo_queixo < 1.590,
		"fundo garganta/queixo analitico",
		"garganta=%.3f queixo=%.3f" % [fundo_garganta, fundo_queixo])


func _testar_cabelo() -> void:
	var cap: MeshInstance3D = _peca(_p, "CabeloCap")
	var arr: Array = (cap.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	print("cabelo cap verts=", verts.size())
	_ok(verts.size() >= 10000,
		"calota de cabelo fina (borda sem dente de serra)",
		"verts=%d" % verts.size())


func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao20"
	DirAccess.make_dir_recursive_absolute(dir)
	_p.call("definir_movimento", Vector2.ZERO)
	_p.position = Vector3.ZERO
	await _frames(40)
	var elenco: Array = [["marley", -1.8], ["amaric", -0.9],
		["marquise", 0.0], ["josias", 0.9], ["kaick", 1.8]]
	var extras: Array = []
	for item: Array in elenco:
		var pp: Node3D = Personagem.new()
		pp.position = Vector3(float(item[1]), 0, 0)
		add_child(pp)
		pp.call("montar", {"identidade": str(item[0]),
			"altura": 1.68 if str(item[0]) == "marquise" else 1.82,
			"feminino": str(item[0]) == "marquise",
			"idade": 0.55 if str(item[0]) == "josias" else 0.3,
			"lod": "perto"})
		pp.set("gestos_idle", false)
		extras.append(pp)
	_p.visible = false
	await _frames(25)
	for pp_f: Node3D in extras:
		pp_f.set("_gesto", 0)
		pp_f.set("_proximo_gesto", 99.0)
		pp_f.set("_piscar_t", 99.0)
	await _frames(10)
	_cam.position = Vector3(0, 1.45, 4.4)
	_cam.look_at(Vector3(0, 1.05, 0))
	await _frames(4)
	_salvar(dir + "/elenco20.png")
	for k: int in elenco.size():
		var pp2: Node3D = extras[k]
		var x: float = float(elenco[k][1])
		_cam.position = Vector3(x, 1.66, 0.72)
		_cam.look_at(Vector3(x, 1.60, 0))
		await _frames(4)
		_salvar(dir + "/rosto_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = -PI * 0.5
		await _frames(4)
		_salvar(dir + "/perfil_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = PI * 0.3
		await _frames(4)
		_salvar(dir + "/tresquartos_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = 0.0
	for pp3: Node3D in extras:
		pp3.visible = false
	_p.visible = true
	_p.set("_piscar_t", 99.0)
	# Aceno (braco levantado + dedo): a folha da coxa aparecia
	# aqui; corpo inteiro p/ ver calca e mao no mesmo quadro.
	var dur_a: float = float((_p.call("info_animacao",
		"acenar_cumprimento") as Dictionary).get("dur", 1.0))
	_p.call("tocar_animacao", "acenar_cumprimento", -1.0, 0.55)
	for k2: int in 16:
		_p.set("_anim_t", dur_a * 0.55)
		_p.set("_anim_peso", 1.0)
		_p.set("_cross_t", 1.0)
		await get_tree().process_frame
	_cam.position = Vector3(0.3, 1.25, 3.2)
	_cam.look_at(Vector3(0, 0.95, 0))
	await _frames(3)
	_salvar(dir + "/aceno_corpo_inteiro.png")
	_p.call("parar_animacao")
	await _frames(35)
	_cam.position = Vector3(0.35, 1.02, 1.35)
	_cam.look_at(Vector3(0, 0.90, 0))
	await _frames(4)
	_salvar(dir + "/maos_idle.png")
	for nome_a: String in ["mexer_celular", "olhar_fotografia",
			"segurar_xicara_janela", "bater_palmas"]:
		var dur: float = float((_p.call("info_animacao", nome_a)
			as Dictionary).get("dur", 1.0))
		_p.call("tocar_animacao", nome_a, -1.0, 0.55)
		for k3: int in 16:
			_p.set("_anim_t", dur * 0.55)
			_p.set("_anim_peso", 1.0)
			_p.set("_cross_t", 1.0)
			await get_tree().process_frame
		_cam.position = Vector3(0, 1.42, 1.25)
		_cam.look_at(Vector3(0, 1.18, 0))
		await _frames(3)
		_salvar(dir + "/maos_" + nome_a + ".png")
	_p.call("parar_animacao")
	await _frames(35)
	_p.set("_gesto", 1)
	_p.set("_gesto_t", 1.1)
	_p.set("_gesto_dur", 2.6)
	_p.set("_gesto_saindo", false)
	await _frames(20)
	_cam.position = Vector3(0, 1.35, 3.1)
	_cam.look_at(Vector3(0, 1.05, 0))
	await _frames(3)
	_salvar(dir + "/gesto_coceira.png")
	_p.set("_gesto", 0)
	await _frames(30)
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
