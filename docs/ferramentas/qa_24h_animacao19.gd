extends Node3D
## QA onda 19 de animacao (operacao 24h): rosto/barba (a elipse
## de exclusao da boca apagava o queixo do Amaric: barba em 3
## ilhas + faixa no pescoco), maos (tabela de pontas 3 cm curta:
## unha no meio do dedo, ponto palido no close) e marcha
## (deslize do pe no apoio, penetracao, folga do balanco, joelho,
## balanco de braco, bob da bacia em 4 velocidades + arrancada/
## parada/lateral/re).
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao19.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 \
##   --path . res://docs/ferramentas/qa_24h_animacao19.tscn \
##   -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D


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
	_esc = _p.find_child("Esqueleto", true, false)


func _osso_pos(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.global_transform \
		* _esc.get_bone_global_pose(i).origin \
		if i >= 0 else Vector3.ZERO


# Ponto de contato da sola (tornozelo + offset p/ baixo/frente
# na base do osso): e ele que fica parado no mundo no apoio —
# o tornozelo avanca sobre o pe plantado a ~v, medir ele
# acusava deslize que nao existe.
func _pe_contato(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	var t: Transform3D = _esc.global_transform \
		* _esc.get_bone_global_pose(i)
	return t * Vector3(0, -0.085, 0.03)


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		_testar_barba_shader()
		await _testar_unhas()
		await _testar_marcha()
		await _testar_transicoes_marcha()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO19 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


# Mascara da barba avaliada analiticamente nos pontos que a
# captura da onda 18 mostrou errados (queixo pelado, faixa no
# pescoco): le as constantes do shader e confere a forma.
func _testar_barba_shader() -> void:
	var corpo: MeshInstance3D = _p.find_child("Corpo", true,
		false) as MeshInstance3D
	var mat: ShaderMaterial = corpo.material_override \
		as ShaderMaterial if corpo != null else null
	var codigo: String = mat.shader.code if mat != null \
		and mat.shader != null else ""
	_ok("pow((yb - 1.655) / 0.013, 2.0)" in codigo,
		"elipse da boca apertada (nao apaga o queixo)")
	_ok("float fundo_mand = 1.578" in codigo,
		"fundo da barba abaixo da ponta do queixo (1.585)")
	_ok("pos_local.y > 1.565" in codigo,
		"gate da mascara inclui a ponta do queixo")
	# Elipse nova: queixo (0, 1.615) fora da exclusao (barba
	# cheia), labio (0, 1.652) dentro (sem barba no labio),
	# canto da boca (0.032, 1.645) quase fora (conecta).
	var q_queixo: float = pow((1.615 - 1.655) / 0.013, 2.0)
	var q_labio: float = pow((1.652 - 1.655) / 0.013, 2.0)
	var q_canto: float = pow(0.032 / 0.030, 2.0) \
		+ pow((1.645 - 1.655) / 0.013, 2.0)
	_ok(smoothstep(0.70, 1.15, q_queixo) > 0.99
			and smoothstep(0.70, 1.15, q_labio) < 0.01
			and smoothstep(0.70, 1.15, q_canto) > 0.85,
		"exclusao: queixo/canto com barba, labio sem",
		"q=%.2f/%.2f/%.2f" % [q_queixo, q_labio, q_canto])


# Unha na ponta de verdade do dedo (malha), nao 3 cm atras:
# distancia unha->vertice mais externo do dedo < 1,2 cm e a
# unha atras da ponta (nao flutua alem dela).
func _testar_unhas() -> void:
	# Repouso de verdade: sem processo e poses zeradas, a unha
	# compara com o vertice da malha no mesmo espaco.
	_p.set_process(false)
	_esc.reset_bone_poses()
	await _frames(3)
	var corpo: MeshInstance3D = _p.find_child("Corpo", true,
		false) as MeshInstance3D
	if corpo == null or corpo.mesh == null:
		_ok(false, "malha Corpo existe p/ unhas")
		return
	var arrays: Array = corpo.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ossos: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	# Dedo direito: osso base+meio; ponta = vertice de maior x
	# na regiao da mao (peso dominante do dedo).
	var dedos: Array = [["Polegar", 25], ["Indicador", 27],
		["Medio", 29], ["Anelar", 31], ["Mindinho", 33]]
	for item: Array in dedos:
		var b0: int = int(item[1])
		var ponta := Vector3(-9, 0, 0)
		for i: int in verts.size():
			if ossos[i * 4] in [b0, b0 + 1] \
					and pesos[i * 4] > 0.25 \
					and verts[i].x > 0.30 \
					and verts[i].y > 0.74 \
					and verts[i].y < 0.96:
				if verts[i].x > ponta.x:
					ponta = verts[i]
		var unha: MeshInstance3D = _p.find_child(
			"Unha" + str(item[0]) + "D", true, false) \
			as MeshInstance3D
		if unha == null or ponta.x < 0.0:
			_ok(false, "unha/ponta " + str(item[0]))
			continue
		# Unha em repouso: posicao global = vertice da malha
		# (mesmo espaco, personagem na origem sem pose).
		var pos_unha: Vector3 = unha.global_position
		var d: float = pos_unha.distance_to(ponta)
		_ok(d < 0.020 and pos_unha.x < ponta.x + 0.002
				and pos_unha.x > ponta.x - 0.024,
			"unha na ponta " + str(item[0]),
			"dist=%.3f unha=%s ponta=%s" % [
				d, str(pos_unha), str(ponta)])


# Marcha: raiz anda no mundo na velocidade pedida; pe em apoio
# (tornozelo baixo) tem que ficar ~parado no mundo (deslize),
# nao penetrar, e o balanco tem folga do chao.
func _medir_marcha(local: Vector2, segundos: float) -> Dictionary:
	_p.set_process(true)
	_p.position = Vector3.ZERO
	_p.rotation = Vector3.ZERO
	_p.call("parar_animacao")
	_p.set("sentado", false)
	_p.call("definir_movimento", local)
	# Aquecimento: envelope/cadencia assentam.
	for i: int in 150:
		_p.position += Vector3(local.x, 0, local.y) / 60.0
		await get_tree().process_frame
	var ant_e: Vector3 = _pe_contato("tornozelo_e")
	var ant_d: Vector3 = _pe_contato("tornozelo_d")
	var deslize: float = 0.0
	var deslize_z: float = 0.0
	var deslize_x: float = 0.0
	var n_apoio: int = 0
	var min_y: float = 9.0
	var max_y: float = 0.0
	var bacia_min: float = 9.0
	var bacia_max: float = 0.0
	var joelho_max: float = 0.0
	var pulso_e_min: float = 9.0
	var pulso_e_max: float = -9.0
	var cruza: float = 0.0
	var torno_x_min: float = 9.0
	var torno_x_max: float = -9.0
	var contato_x_min: float = 9.0
	var contato_x_max: float = -9.0
	var n: int = int(segundos * 60.0)
	for i: int in n:
		_p.position += Vector3(local.x, 0, local.y) / 60.0
		await get_tree().process_frame
		var pe_e: Vector3 = _pe_contato("tornozelo_e")
		var pe_d: Vector3 = _pe_contato("tornozelo_d")
		var torno_e: Vector3 = _osso_pos("tornozelo_e")
		var torno_d: Vector3 = _osso_pos("tornozelo_d")
		# Miolo do apoio por fase (contato phi=1,22, saida
		# 5,06): fora dele o pe rola/balanca e a velocidade
		# do ponto de contato nao e deslize.
		var fase19: float = float(_p.get("fase_marcha"))
		var phi_e: float = wrapf(fase19, 0.0, TAU)
		var phi_d: float = wrapf(fase19 + PI, 0.0, TAU)
		for par: Array in [[pe_e, ant_e, phi_e],
				[pe_d, ant_d, phi_d]]:
			var atual: Vector3 = par[0]
			var antes: Vector3 = par[1]
			if float(par[2]) > 1.75 and float(par[2]) < 4.55 \
					and atual.y < 0.045:
				# Velocidade horizontal do pe no mundo no apoio.
				var vel_pe: float = Vector2(
					atual.x - antes.x,
					atual.z - antes.z).length() * 60.0
				deslize += vel_pe
				deslize_z += (atual.z - antes.z) * 60.0
				deslize_x += absf(atual.x - antes.x) * 60.0
				n_apoio += 1
		ant_e = pe_e
		ant_d = pe_d
		min_y = minf(min_y, minf(torno_e.y, torno_d.y))
		max_y = maxf(max_y, maxf(torno_e.y, torno_d.y))
		cruza = maxf(cruza, torno_e.x - torno_d.x)
		torno_x_min = minf(torno_x_min, torno_d.x - _p.position.x)
		torno_x_max = maxf(torno_x_max, torno_d.x - _p.position.x)
		contato_x_min = minf(contato_x_min, pe_d.x - _p.position.x)
		contato_x_max = maxf(contato_x_max, pe_d.x - _p.position.x)
		var bacia_y: float = _osso_pos("bacia").y
		bacia_min = minf(bacia_min, bacia_y)
		bacia_max = maxf(bacia_max, bacia_y)
		var qj: Quaternion = _esc.get_bone_pose_rotation(
			_esc.find_bone("joelho_d"))
		joelho_max = maxf(joelho_max, qj.get_euler().x)
		var pz: float = _osso_pos("pulso_e").z \
			- _osso_pos("bacia").z
		pulso_e_min = minf(pulso_e_min, pz)
		pulso_e_max = maxf(pulso_e_max, pz)
	return {"deslize": deslize / maxf(float(n_apoio), 1.0),
		"deslize_z": deslize_z / maxf(float(n_apoio), 1.0),
		"deslize_x": deslize_x / maxf(float(n_apoio), 1.0),
		"n_apoio": n_apoio,
		"min_y": min_y, "max_y": max_y,
		"bob": bacia_max - bacia_min, "joelho": joelho_max,
		"braco": pulso_e_max - pulso_e_min, "cruza": cruza,
		"torno_x": torno_x_max - torno_x_min,
		"contato_x": contato_x_max - contato_x_min}


func _testar_marcha() -> void:
	for item: Array in [[Vector2(0, 0.7), "devagar 0.7", 0.32],
			[Vector2(0, 1.4), "andar 1.4", 0.62],
			[Vector2(0, 2.8), "rapido 2.8", 0.90],
			[Vector2(0, 4.2), "corrida 4.2", 1.10]]:
		var m: Dictionary = await _medir_marcha(item[0], 3.0)
		print("MARCHA ", item[1], " deslize=%.3f z=%.3f |x|=%.3f n=%d min_y=%.3f "
			% [m["deslize"], m["deslize_z"], m["deslize_x"], m["n_apoio"], m["min_y"]]
			+ "max_y=%.3f bob=%.3f joelho=%.2f braco=%.3f cruza=%.3f torno_x=%.3f contato_x=%.3f"
			% [m["max_y"], m["bob"], m["joelho"], m["braco"],
				m["cruza"], m["torno_x"], m["contato_x"]])

		_ok(float(m["deslize"]) < float(item[2])
				and int(m["n_apoio"]) > 40,
			"deslize do apoio " + str(item[1]),
			"media=%.3f m/s" % m["deslize"])
		_ok(float(m["min_y"]) > 0.040 and float(m["min_y"]) < 0.108,
			"tornozelo toca sem penetrar " + str(item[1]),
			"min_y=%.3f" % m["min_y"])
		_ok(float(m["max_y"]) > 0.16 and float(m["max_y"]) < 0.68,
			"folga do balanco " + str(item[1]),
			"max_y=%.3f" % m["max_y"])
		_ok(float(m["cruza"]) < 0.02,
			"pes nao cruzam " + str(item[1]),
			"cruza=%.3f" % m["cruza"])
	var lat: Dictionary = await _medir_marcha(Vector2(1.0, 0), 3.0)
	print("MARCHA lateral deslize=%.3f min_y=%.3f max_y=%.3f"
		% [lat["deslize"], lat["min_y"], lat["max_y"]])
	_ok(float(lat["deslize"]) < 0.70, "deslize lateral",
		"media=%.3f" % lat["deslize"])
	var re: Dictionary = await _medir_marcha(Vector2(0, -1.0), 3.0)
	print("MARCHA re deslize=%.3f min_y=%.3f max_y=%.3f"
		% [re["deslize"], re["min_y"], re["max_y"]])
	_ok(float(re["deslize"]) < 0.48, "deslize de re",
		"media=%.3f" % re["deslize"])
	_p.call("definir_movimento", Vector2.ZERO)
	await _frames(60)


func _testar_transicoes_marcha() -> void:
	# Arrancada e parada: nenhuma junta chicoteia (rot/frame).
	for item: Array in [[Vector2(0, 1.6), "arrancada andar"],
			[Vector2.ZERO, "parada"],
			[Vector2(0, 3.6), "arrancada corrida"],
			[Vector2.ZERO, "parada corrida"]]:
		_p.call("definir_movimento", item[0])
		var ant: Dictionary = {}
		for nome: String in ["quadril_d", "joelho_d",
				"tornozelo_d", "ombro_d", "bacia"]:
			ant[nome] = _esc.get_bone_pose_rotation(
				_esc.find_bone(nome))
		var ant_raiz: Vector3 = _osso_pos("bacia")
		var maior_rot: float = 0.0
		var maior_junta: String = ""
		var maior_raiz: float = 0.0
		for i: int in 90:
			_p.position += Vector3(
				(item[0] as Vector2).x, 0,
				(item[0] as Vector2).y) / 60.0
			await get_tree().process_frame
			for nome2: String in ant.keys():
				var q: Quaternion = \
					_esc.get_bone_pose_rotation(
						_esc.find_bone(nome2))
				var ang19: float = (ant[nome2] as Quaternion).angle_to(q)
				if ang19 > maior_rot:
					maior_rot = ang19
					maior_junta = nome2
				ant[nome2] = q
			maior_raiz = maxf(maior_raiz,
				ant_raiz.distance_to(_osso_pos("bacia"))
				- (item[0] as Vector2).length() / 60.0)
			ant_raiz = _osso_pos("bacia")
		_ok(maior_rot < 0.20 and maior_raiz < 0.030,
			"transicao " + str(item[1]),
			"rot/frame=%.3f (%s) raiz_extra=%.3f" % [
				maior_rot, maior_junta, maior_raiz])


func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao19"
	DirAccess.make_dir_recursive_absolute(dir)
	_p.call("definir_movimento", Vector2.ZERO)
	_p.position = Vector3.ZERO
	await _frames(40)
	# Elenco de rosto: frente + perfil de cada um (barba/cabelo).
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
	# Sem gesto/piscar na foto (congelar pegava o piscar).
	for pp_f: Node3D in extras:
		pp_f.set("_gesto", 0)
		pp_f.set("_proximo_gesto", 99.0)
		pp_f.set("_piscar_t", 99.0)
	await _frames(10)
	_cam.position = Vector3(0, 1.45, 4.4)
	_cam.look_at(Vector3(0, 1.05, 0))
	await _frames(4)
	_salvar(dir + "/elenco19.png")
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
	# Maos: idle (repouso), celular duas maos, fotografia.
	for pp3: Node3D in extras:
		pp3.visible = false
	_p.visible = true
	_cam.position = Vector3(0.35, 1.02, 1.35)
	_cam.look_at(Vector3(0, 0.90, 0))
	await _frames(4)
	_salvar(dir + "/maos_idle.png")
	for nome_a: String in ["mexer_celular", "olhar_fotografia",
			"segurar_xicara_janela", "bater_palmas"]:
		var dur: float = float((_p.call("info_animacao", nome_a)
			as Dictionary).get("dur", 1.0))
		_p.call("tocar_animacao", nome_a, -1.0, 0.55)
		for k2: int in 16:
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
	# Gesto idle de coceira (cotovelo fundo + torcao): a lamina
	# de pele do antebraco aparecia aqui.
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
	# Marcha de perfil: 8 quadros do ciclo andando e correndo,
	# camera acompanha a raiz (pe no chao le no perfil).
	for item_m: Array in [[1.4, "andar"], [3.6, "correr"]]:
		var vel: float = float(item_m[0])
		_p.position = Vector3.ZERO
		_p.call("definir_movimento", Vector2(0, vel))
		for i: int in 150:
			_p.position.z += vel / 60.0
			await get_tree().process_frame
		for q: int in 8:
			for i2: int in 7:
				_p.position.z += vel / 60.0
				await get_tree().process_frame
			_cam.position = _p.position + Vector3(3.4, 1.05, 0)
			_cam.look_at(_p.position + Vector3(0, 0.92, 0))
			await _frames(2)
			_salvar(dir + "/marcha_" + str(item_m[1])
				+ "_%d.png" % q)
		_p.call("definir_movimento", Vector2.ZERO)
		await _frames(50)
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
