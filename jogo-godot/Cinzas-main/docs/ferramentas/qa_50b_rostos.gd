extends Node3D
## QA Frente 50B rostos/corpos: asserts numericos/estruturais das 13
## melhorias novas em corpo_mint.gd + capturas close antes/depois.
## Uso headless (asserts): godot --headless --path . res://docs/ferramentas/qa_50b_rostos.tscn
## Capturas: xvfb-run godot --path . res://docs/ferramentas/qa_50b_rostos.tscn -- --captura=antes|depois
## Com --captura=antes os asserts so reportam (estado pre-melhoria).
const CorpoMint := preload("res://scripts/corpo_mint.gd")

var _pass: int = 0
var _fail: int = 0
var _modo_captura: String = ""
var _cam: Camera3D
var _corpos: Dictionary = {}  # id -> {raiz, op, x, altura}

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

func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)

func _contar(raiz: Node, nome: String) -> int:
	var n: int = 0
	if raiz.name == nome:
		n += 1
	for filho: Node in raiz.get_children():
		n += _contar(filho, nome)
	return n

func _achar(raiz: Node, nome: String) -> Node:
	return raiz.find_child(nome, true, false)

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--captura="):
			_modo_captura = arg.trim_prefix("--captura=")
	_montar_cena()
	await _frames(5)
	await _asserts_estrutura()
	await _asserts_integracao()
	if _modo_captura != "":
		await _capturas()
	print("QA_50B_ROSTOS pass=%d fail=%d captura=%s" % [_pass, _fail, _modo_captura])
	var codigo: int = 0 if (_fail == 0 or _modo_captura == "antes") else 1
	get_tree().quit(codigo)

func _montar_cena() -> void:
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, -25, 0)
	sol.light_energy = 1.15
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.78, 0.76, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.80, 0.74)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(20, 10)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.60, 0.54, 0.46)
	chao.material_override = mat_chao
	add_child(chao)
	var x: float = 0.0
	for item: Array in ELENCO:
		var r: Dictionary = CorpoMint.montar(item[1])
		var raiz: Node3D = r["raiz"]
		raiz.position = Vector3(x, 0, 0)
		add_child(raiz)
		_corpos[item[0]] = {"raiz": raiz, "r": r, "x": x,
			"altura": float(item[1]["altura"])}
		x += 1.1

func _asserts_estrutura() -> void:
	var marley: Node3D = _corpos["marley"]["raiz"]
	var amaric: Node3D = _corpos["amaric"]["raiz"]
	var marquise: Node3D = _corpos["marquise"]["raiz"]
	var josias: Node3D = _corpos["josias"]["raiz"]
	# 1. Assimetria natural: sobrancelha um lado 0,5-2,5mm mais alta,
	# sinal oposto entre Marley e Amaric (identidade, nao clone).
	var sob_e: Node3D = _achar(marley, "SobrancelhaE")
	var sob_d: Node3D = _achar(marley, "SobrancelhaD")
	var dy_marley: float = sob_e.position.y - sob_d.position.y
	var sob_e_a: Node3D = _achar(amaric, "SobrancelhaE")
	var sob_d_a: Node3D = _achar(amaric, "SobrancelhaD")
	var dy_amaric: float = sob_e_a.position.y - sob_d_a.position.y
	_ok(absf(dy_marley) > 0.0005 and absf(dy_marley) < 0.0025
		and signf(dy_marley) != signf(dy_amaric),
		"1 assimetria sobrancelha", "marley_dy=%.4f amaric_dy=%.4f" % [dy_marley, dy_amaric])
	# 1b. (efeito do morph assimetrico medido entre sementes em 1c)
	# 2. Orelha: helice/lobulo/concha nos dois lados do elenco.
	var orelha_ok: bool = true
	for id: String in _corpos.keys():
		var raiz_i: Node3D = _corpos[id]["raiz"]
		for nome_p: String in ["HeliceE", "HeliceD", "LobuloE", "LobuloD",
				"ConchaE", "ConchaD"]:
			if _contar(raiz_i, nome_p) != 1:
				orelha_ok = false
	_ok(orelha_ok, "2 orelha helice/lobulo/concha x6 elenco")
	# 3. Nariz: shader com narina/sulco + material com idade_pele.
	var mat: ShaderMaterial = (_achar(marley, "Corpo") as MeshInstance3D) \
		.material_override
	var codigo_shader: String = mat.shader.code
	_ok(codigo_shader.contains("narina") and codigo_shader.contains("sulco_alar")
		and mat.get_shader_parameter("idade_pele") != null,
		"3 nariz narina/sulco shader", "idade_pele=%s" % str(mat.get_shader_parameter("idade_pele")))
	# 4. Dentes discretos: faixa superior da cavidade da boca (shader
	# da LinhaBoca) — fechada fica fina/escondida, aberta le dente.
	var linha_boca: Node3D = _achar(marley, "LinhaBoca")
	var mat_boca: Material = (linha_boca as MeshInstance3D).material_override \
		if linha_boca != null else null
	_ok(mat_boca is ShaderMaterial \
		and (mat_boca as ShaderMaterial).shader.code.contains("dentes") \
		and linha_boca.scale.y <= 0.12,
		"4 dentes faixa da cavidade", "linha_scale_y=%.2f" % (linha_boca.scale.y if linha_boca else -1.0))
	# 5. Expressao: glabela solidaria a sobrancelha (move com ela).
	var glab: Node = _achar(marley, "RugaGlabelaE")
	_ok(glab != null and glab.get_parent() != null
		and glab.get_parent().name == "SobrancelhaE",
		"5 glabela na sobrancelha")
	# 6. Olhar: girar o olho 0,3 rad desloca a iris >= 3,5mm (sacada legivel).
	var olho: Node3D = _achar(marley, "OlhoE")
	var iris: Node3D = _achar(marley, "Iris")
	var antes: Vector3 = iris.global_position
	olho.rotation.y = 0.3
	await get_tree().process_frame
	var depois: Vector3 = iris.global_position
	olho.rotation.y = 0.0
	await get_tree().process_frame
	_ok(antes.distance_to(depois) >= 0.0035,
		"6 sacada desloca iris", "desloc=%.4f m" % antes.distance_to(depois))
	# 7. Piscar: palpebra/cilios/dobra filhos DIRETOS do olho (e o que
	# personagem.gd procura com find_child nao-recursivo).
	var piscar_ok: bool = true
	for nome_p2: String in ["Palpebra", "Cilios", "DobraPalpebra"]:
		var peca: Node = olho.find_child(nome_p2, false, false)
		if peca == null:
			piscar_ok = false
	_ok(piscar_ok, "7 palpebra/cilios/dobra alcancaveis pelo piscar")
	# 8. Canto interno (caruncula) + palpebra inferior.
	_ok(_contar(marley, "CarunculaE") == 1 and _contar(marley, "CarunculaD") == 1
		and _contar(marley, "PalpebraInferiorE") == 1
		and _contar(marley, "PalpebraInferiorD") == 1,
		"8 caruncula + palpebra inferior")
	# 9. Queixo/mandibula: sulco labiomental + sombra mandibula no shader.
	_ok(codigo_shader.contains("sulco_labio_mental")
		and codigo_shader.contains("sombra_mandibula"),
		"9 sulco labiomental/sombra mandibula shader")
	# 10. Pescoco: pomo de adao + tendoes + clavicula no masculino,
	# sem pomo nas femininas.
	_ok(_contar(marley, "PomoAdao") == 1 and _contar(amaric, "PomoAdao") == 1
		and _contar(josias, "PomoAdao") == 1
		and _contar(marquise, "PomoAdao") == 0
		and _contar(marley, "TendaoPescocoE") == 1
		and _contar(marley, "ClaviculaE") == 1
		and _contar(marquise, "ClaviculaD") == 1,
		"10 pomo/tendao/clavicula")
	# 11. Unhas: 10, perto da ponta dos dedos.
	var unhas: int = 0
	for suf: String in ["E", "D"]:
		for dedo: String in ["Polegar", "Indicador", "Medio", "Anelar", "Mindinho"]:
			unhas += _contar(marley, "Unha" + dedo + suf)
	_ok(unhas == 10, "11 unhas x10", "unhas=%d" % unhas)
	var unha: Node3D = _achar(marley, "UnhaIndicadorD")
	var unha_e: Node3D = _achar(marley, "UnhaIndicadorE")
	_ok(unha != null and unha.global_position.y > 0.80
		and unha.global_position.y < 0.90
		and absf(unha.global_position.x) > 0.36
		and absf(unha.global_position.x) < 0.46,
		"11b unha na ponta do dedo", "pos=%s" % str(unha.global_position if unha else Vector3.ZERO))
	# 12. Veias/manchas das maos no shader (regiao da mao).
	_ok(codigo_shader.contains("veia_mao") and codigo_shader.contains("mancha_mao"),
		"12 veias/manchas mao shader")
	# 13. Costeleta masculina presente, ausente na Marquise (comprido).
	_ok(_contar(marley, "CosteletaE") == 1 and _contar(marley, "CosteletaD") == 1
		and _contar(amaric, "CosteletaE") == 1
		and _contar(marquise, "CosteletaE") == 0,
		"13 costeleta")
	# Generico com sementes diferentes: assimetria muda (nao clone).
	var base_g: Dictionary = {"identidade": "generico", "altura": 1.78,
		"lod": "medio", "feminino": false, "idade": 0.3, "largura": 1.0,
		"volume": 1.0, "ombros": 1.0, "barriga": 0.0, "estilo_cabelo": "curto"}
	var op_g1: Dictionary = base_g.duplicate()
	op_g1["semente_variedade"] = 1
	var op_g2: Dictionary = base_g.duplicate()
	op_g2["semente_variedade"] = 5
	var g1: Dictionary = CorpoMint.montar(op_g1)
	var g2: Dictionary = CorpoMint.montar(op_g2)
	add_child(g1["raiz"])
	add_child(g2["raiz"])
	var g1e: Node3D = _achar(g1["raiz"], "SobrancelhaE")
	var g1d: Node3D = _achar(g1["raiz"], "SobrancelhaD")
	var g2e: Node3D = _achar(g2["raiz"], "SobrancelhaE")
	var g2d: Node3D = _achar(g2["raiz"], "SobrancelhaD")
	_ok(absf((g1e.position.y - g1d.position.y)
		- (g2e.position.y - g2d.position.y)) > 0.0003,
		"1c assimetria varia por semente",
		"g1=%.4f g2=%.4f" % [g1e.position.y - g1d.position.y,
			g2e.position.y - g2d.position.y])
	var malha_g1: ArrayMesh = (_achar(g1["raiz"], "Corpo") as MeshInstance3D).mesh
	var malha_g2: ArrayMesh = (_achar(g2["raiz"], "Corpo") as MeshInstance3D).mesh
	var vg1: PackedVector3Array = malha_g1.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var vg2: PackedVector3Array = malha_g2.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var dif_max: float = 0.0
	if vg1.size() == vg2.size():
		for i: int in vg1.size():
			if vg1[i].y > 1.60 and vg1[i].y < 1.76:
				dif_max = maxf(dif_max, vg1[i].distance_to(vg2[i]))
	_ok(dif_max > 0.0008 and dif_max < 0.006,
		"1d morph assimetrico muda a malha", "dif_max=%.4f m" % dif_max)
	(g1["raiz"] as Node).queue_free()
	(g2["raiz"] as Node).queue_free()

func _asserts_integracao() -> void:
	# Personagem de verdade: piscar move a palpebra, raiva move a
	# sobrancelha (e a glabela junto), olhar gira o olho.
	# Carga dinamica: frente paralela pode estar no meio de uma
	# edicao de personagem.gd; nesse caso pula so a integracao.
	var script_personagem: GDScript = load("res://scripts/personagem.gd")
	if script_personagem == null or not script_personagem.can_instantiate():
		print("SKIP integracao personagem (script nao carrega agora)")
		return
	var p: Node3D = script_personagem.new()
	p.position = Vector3(-2.0, 0, 0)
	add_child(p)
	p.montar({"identidade": "marley", "altura": 1.9, "cavanhaque": true,
		"idade": 0.12, "lod": "perto"})
	await _frames(10)
	var pecas: Array = p.get("_olho_pecas")
	var pecas_ok: bool = pecas.size() == 2
	if pecas_ok:
		for d: Dictionary in pecas:
			if d.size() < 3:
				pecas_ok = false
	_ok(pecas_ok, "7b personagem capturou pecas do olho",
		"tamanhos=%s" % str(pecas.map(func(d: Dictionary) -> int: return d.size())))
	var raiz_p: Node = p.get("_raiz")
	var palpebra: Node3D = _achar(raiz_p, "Palpebra") if raiz_p != null else null
	if palpebra != null:
		var y0: float = palpebra.position.y
		var y_min: float = y0
		p.set("_piscar_t", 0.0)
		p.set("_piscar_k", 0.0)
		for i: int in 40:
			await get_tree().process_frame
			y_min = minf(y_min, palpebra.position.y)
		_ok(y0 - y_min > 0.003, "7c piscar desce a palpebra",
			"queda=%.4f m" % (y0 - y_min))
	else:
		_ok(false, "7c piscar desce a palpebra", "palpebra ausente")
	var sob: Node3D = _achar(raiz_p, "SobrancelhaE") if raiz_p != null else null
	if sob != null:
		var pos0: Vector3 = sob.position
		p.definir_expressao("raiva", 1.0)
		await _frames(45)
		_ok(sob.position.distance_to(pos0) > 0.0015,
			"5b raiva move sobrancelha+glabela",
			"desloc=%.4f m" % sob.position.distance_to(pos0))
		p.definir_expressao("neutro", 1.0)
	else:
		_ok(false, "5b raiva move sobrancelha+glabela", "sobrancelha ausente")
	p.queue_free()
	await _frames(2)

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-50b-rostos/" + _modo_captura
	DirAccess.make_dir_recursive_absolute(dir)
	# Rosto frente/3-4/perfil dos principais + boca aberta + mao + pescoco.
	await _foto(dir, "marley_frente", "marley", Vector3(0.06, 0.02, 0.62))
	await _foto(dir, "marley_34", "marley", Vector3(0.42, 0.04, 0.52))
	await _foto(dir, "marley_perfil", "marley", Vector3(0.62, 0.02, 0.10))
	await _foto(dir, "amaric_frente", "amaric", Vector3(0.06, 0.02, 0.62))
	await _foto(dir, "marquise_frente", "marquise", Vector3(0.06, 0.02, 0.55))
	await _foto(dir, "josias_frente", "josias", Vector3(0.06, 0.02, 0.58))
	await _foto(dir, "kaick_frente", "kaick", Vector3(0.06, 0.02, 0.58))
	# Boca aberta (simula a fala: labio superior sobe, cavidade abre).
	var marley: Node3D = _corpos["marley"]["raiz"]
	var labio_sup: Node3D = _achar(marley, "LabioSuperior")
	var labio_inf: Node3D = _achar(marley, "LabioInferior")
	var linha: Node3D = _achar(marley, "LinhaBoca")
	var base_sup: Vector3 = labio_sup.position
	var base_inf: Vector3 = labio_inf.position
	var base_linha_pos: Vector3 = linha.position
	var base_linha_esc: Vector3 = linha.scale
	labio_sup.position.y += 0.0021
	labio_inf.position.y -= 0.0080
	linha.position += Vector3(0, -0.0019, 0.0048)
	linha.scale.y = base_linha_esc.y + 0.58
	await _foto(dir, "marley_boca_aberta", "marley", Vector3(0.03, -0.06, 0.42))
	labio_sup.position = base_sup
	labio_inf.position = base_inf
	linha.position = base_linha_pos
	linha.scale = base_linha_esc
	# Mao direita de perto (unhas/veias) e pescoco/torso (pomo/clavicula).
	var x_m: float = float(_corpos["marley"]["x"])
	_cam.position = Vector3(x_m + 0.55, 0.86, 0.42)
	_cam.look_at(Vector3(x_m + 0.29, 0.80, 0.02))
	await _frames(6)
	await _salvar(dir, "marley_mao")
	_cam.position = Vector3(x_m + 0.18, 1.58, 0.72)
	_cam.look_at(Vector3(x_m, 1.44, 0))
	await _frames(6)
	await _salvar(dir, "marley_pescoco")

func _foto(dir: String, nome: String, id: String, desloc: Vector3) -> void:
	var x: float = float(_corpos[id]["x"])
	var altura: float = float(_corpos[id]["altura"])
	var olho_y: float = altura * 0.905
	_cam.position = Vector3(x, olho_y, 0) + desloc
	_cam.look_at(Vector3(x, olho_y - 0.03, 0.02))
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
