extends Node3D
## QA onda 18 de animacao (operacao 24h): ombro Z das
## animacoes antigas de duas maos (maos longe segurando o
## mesmo objeto: celular/foto a 0,74 m, bater_palmas nunca
## abaixo de 0,76 m na auditoria das 635 procedurais),
## barba do Amaric conectada na mandibula (perfil nao le
## retangulo flutuando na bochecha) e pivo dos dedos na
## junta do dedo (era no pulso: flexionar arrastava a palma).
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao18.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 \
##   --path . res://docs/ferramentas/qa_24h_animacao18.tscn \
##   -- --captura
const Personagem := preload("res://scripts/personagem.gd")
# Duas maos no mesmo objeto pequeno/medio: teto de distancia
# entre pulsos na fase de trabalho (antes: 0,60-0,87 m).
const DUAS_MAOS: Array = [
	["mexer_celular", 0.5, 0.44], ["olhar_fotografia", 0.65, 0.46],
	["digitar", 0.5, 0.52], ["ler_livro", 0.5, 0.54],
	["folhear_livro", 0.5, 0.54], ["abrir_envelope", 0.65, 0.50],
	["dobrar_carta", 0.5, 0.52], ["examinar_objeto", 0.65, 0.50],
	["pegar_fotografia", 0.8, 0.52],
	["segurar_xicara_janela", 0.65, 0.48],
	["celular_duas_maos", 0.5, 0.46],
	["segurar_volante", 0.8, 0.64], ["lavar_louca", 0.5, 0.56],
	["comer", 0.5, 0.58]]
# Largura intencional: nao pode colapsar junto.
const LARGAS: Array = [
	["ler_jornal_sentado", 0.65, 0.55],
	["carregar_caixa_papelao", 0.65, 0.48],
	["abracar", 0.5, 0.70], ["caminhar", 0.5, 0.52],
	["dancar_devagar", 0.5, 0.70],
	["sacudir_roupa_varal", 0.5, 0.60]]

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
	return _esc.global_transform \
		* _esc.get_bone_global_pose(i).origin \
		if i >= 0 else Vector3.ZERO


func _dist_maos() -> float:
	return _osso_pos("pulso_e").distance_to(_osso_pos("pulso_d"))


func _fase(nome: String, fase: float) -> void:
	var dur: float = float((_p.call("info_animacao", nome)
		as Dictionary).get("dur", 1.0))
	# Estado sentado de animacao anterior nao pode vazar p/
	# a medida (raiz afundada mudava o meio, nao a distancia,
	# mas a pose base sentada muda os bracos).
	_p.set("sentado", false)
	_p.call("tocar_animacao", nome, -1.0, fase)
	_p.set("_anim_peso", 1.0)
	_p.set("_cross_t", 1.0)
	for k: int in 14:
		_p.set("_anim_t", dur * fase)
		_p.set("_anim_peso", 1.0)
		_p.set("_cross_t", 1.0)
		await get_tree().process_frame


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_duas_maos()
		await _testar_transicoes()
		await _testar_dedos_barba()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO18 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _testar_duas_maos() -> void:
	for item: Array in DUAS_MAOS:
		await _fase(str(item[0]), float(item[1]))
		var dd: float = _dist_maos()
		_ok(dd < float(item[2]) and dd > 0.13,
			"duas maos juntas " + str(item[0]),
			"dist=%.3f teto=%.2f" % [dd, float(item[2])])
	for item2: Array in LARGAS:
		await _fase(str(item2[0]), float(item2[1]))
		var dd2: float = _dist_maos()
		_ok(dd2 > float(item2[2]),
			"largura intencional " + str(item2[0]),
			"dist=%.3f piso=%.2f" % [dd2, float(item2[2])])
	# Bater palmas: as maos se encontram em algum ponto do
	# ciclo (antes o minimo era 0,764 m: palma no ar).
	var menor_palmas: float = 99.0
	for fase_p: float in [0.25, 0.4, 0.55, 0.7, 0.85]:
		await _fase("bater_palmas", fase_p)
		menor_palmas = minf(menor_palmas, _dist_maos())
	_ok(menor_palmas < 0.34, "bater_palmas maos se encontram",
		"min=%.3f" % menor_palmas)
	# Sentar a mesa: maos de apoio nao cruzam no caminho
	# (a correcao nao pode pegar a pose de apoio).
	var menor_sentar: float = 99.0
	for fase_s: float in [0.25, 0.45, 0.65, 0.85]:
		await _fase("sentar_mesa", fase_s)
		menor_sentar = minf(menor_sentar, _dist_maos())
	_ok(menor_sentar > 0.25, "sentar_mesa maos de apoio apartadas",
		"min=%.3f" % menor_sentar)
	# Cobrir o rosto continua com as maos no rosto.
	await _fase("cobrir_rosto", 0.5)
	_ok(_osso_pos("pulso_d").distance_to(_osso_pos("cabeca"))
			< 0.45, "cobrir_rosto maos no rosto",
		"dist=%.3f" % _osso_pos("pulso_d").distance_to(
			_osso_pos("cabeca")))
	# Dedos apontam p/ cima/frente, nao p/ fora como
	# nadadeira (antes |x| 0,77-0,89 na direcao do dedo).
	for item4: Array in [["mexer_celular", 0.5],
			["olhar_fotografia", 0.65],
			["segurar_fotografia", 0.3], ["ler_livro", 0.5]]:
		await _fase(str(item4[0]), float(item4[1]))
		var dir_e: Vector3 = (_osso_pos("indicador_e_meio")
			- _osso_pos("pulso_e")).normalized()
		var dir_d: Vector3 = (_osso_pos("indicador_d_meio")
			- _osso_pos("pulso_d")).normalized()
		_ok(absf(dir_e.x) < 0.75 and absf(dir_d.x) < 0.75
				and dir_e.z > 0.45 and dir_d.z > 0.45,
			"dedos p/ frente " + str(item4[0]),
			"e=%s d=%s" % [str(dir_e), str(dir_d)])
	_p.call("parar_animacao")
	await _frames(35)


func _medir_transicao(n: int) -> Array:
	var ant_q: Quaternion = _esc.get_bone_pose_rotation(
		_esc.find_bone("ombro_d"))
	var ant_r: Vector3 = _osso_pos("bacia")
	var maior_rot: float = 0.0
	var maior_raiz: float = 0.0
	for i: int in n:
		await get_tree().process_frame
		var q: Quaternion = _esc.get_bone_pose_rotation(
			_esc.find_bone("ombro_d"))
		maior_rot = maxf(maior_rot, ant_q.angle_to(q))
		maior_raiz = maxf(maior_raiz,
			ant_r.distance_to(_osso_pos("bacia")))
		ant_q = q
		ant_r = _osso_pos("bacia")
	return [maior_rot, maior_raiz]


func _testar_transicoes() -> void:
	for nome: String in ["mexer_celular", "olhar_fotografia",
			"bater_palmas", "ler_livro"]:
		_p.call("parar_animacao")
		await _frames(35)
		_p.call("tocar_animacao", nome)
		var m: Array = await _medir_transicao(70)
		_ok(float(m[0]) < 0.30 and float(m[1]) < 0.045,
			"transicao idle->" + nome,
			"rot/frame=%.3f raiz/frame=%.3f" % [m[0], m[1]])
	_p.call("parar_animacao")
	await _frames(35)


func _testar_dedos_barba() -> void:
	# Pivo do dedo na junta (knuckle), nao no pulso: base do
	# indicador a > 4 cm do pulso no eixo da mao, e o meio
	# entre a base e a ponta.
	var pulso: Vector3 = _esc.get_bone_global_rest(
		_esc.find_bone("pulso_d")).origin
	var base_ind: Vector3 = _esc.get_bone_global_rest(
		_esc.find_bone("indicador_d")).origin
	var meio_ind: Vector3 = _esc.get_bone_global_rest(
		_esc.find_bone("indicador_d_meio")).origin
	_ok(base_ind.x > pulso.x + 0.040,
		"pivo indicador na junta, nao no pulso",
		"base_x=%.3f pulso_x=%.3f meio-base=%.3f" % [
			base_ind.x, pulso.x,
			meio_ind.distance_to(base_ind)])
	_ok(meio_ind.x > base_ind.x + 0.015,
		"pivo meio do indicador rumo a ponta",
		"base_x=%.3f meio_x=%.3f" % [base_ind.x, meio_ind.x])
	# Flexionar o indicador move a ponta sem arrastar a palma:
	# vertice da ponta (osso indicador_d_meio dominante, x
	# alto) desloca bem mais que vertice da palma (pulso_d).
	var corpo: MeshInstance3D = _p.find_child("Corpo", true,
		false) as MeshInstance3D
	_ok(corpo != null and corpo.mesh != null, "malha Corpo existe")
	if corpo != null and corpo.mesh != null:
		var arrays: Array = corpo.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ossos: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var idx_ponta: int = -1
		var idx_palma: int = -1
		for i: int in verts.size():
			if ossos[i * 4] == 28 and verts[i].x > 0.36 \
					and verts[i].y > 0.78 and verts[i].y < 0.95:
				if idx_ponta < 0 or verts[i].x \
						> verts[idx_ponta].x:
					idx_ponta = i
			if ossos[i * 4] == 8 and verts[i].x > 0.30 \
					and verts[i].x < 0.34 \
					and verts[i].y > 0.84 and verts[i].y < 0.92:
				idx_palma = i
		_ok(idx_ponta >= 0 and idx_palma >= 0,
			"vertices ponta/palma achados",
			"ponta=%d palma=%d" % [idx_ponta, idx_palma])
		if idx_ponta >= 0 and idx_palma >= 0:
			# Skinning manual simplificado: transform do osso
			# dominante (repouso -> pose) aplicado ao vertice.
			var antes_ponta: Vector3 = _skinned(
				verts[idx_ponta], 28)
			var antes_palma: Vector3 = _skinned(
				verts[idx_palma], 8)
			_p.set_process(false)
			var ib: int = _esc.find_bone("indicador_d")
			var im: int = _esc.find_bone("indicador_d_meio")
			_esc.set_bone_pose_rotation(ib,
				Quaternion.from_euler(Vector3(0, 0, -0.65)))
			_esc.set_bone_pose_rotation(im,
				Quaternion.from_euler(Vector3(0, 0, -0.45)))
			var depois_ponta: Vector3 = _skinned(
				verts[idx_ponta], 28)
			var depois_palma: Vector3 = _skinned(
				verts[idx_palma], 8)
			_esc.reset_bone_poses()
			_p.set_process(true)
			var move_ponta: float = antes_ponta.distance_to(
				depois_ponta)
			var move_palma: float = antes_palma.distance_to(
				depois_palma)
			_ok(move_ponta > 0.035 and move_ponta < 0.105
					and move_palma < 0.012,
				"flexao do indicador nao arrasta a palma",
				"ponta=%.3f palma=%.3f" % [move_ponta,
					move_palma])
		# Barba: mascara nova conectada na mandibula.
		var mat: ShaderMaterial = corpo.material_override \
			as ShaderMaterial
		var codigo: String = mat.shader.code if mat != null \
			and mat.shader != null else ""
		_ok("1.656 + 0.22 * axb" in codigo,
			"barba linha da bochecha alta (onda 18)")
		_ok("fundo_mand = 1.578" in codigo,
			"barba desce ate a mandibula (onda 18/19)")
	# Unha menor e menos branca (ponto branco no close).
	var unha: MeshInstance3D = _p.find_child("UnhaIndicadorD",
		true, false) as MeshInstance3D
	if unha != null:
		var mat_u: StandardMaterial3D = \
			unha.material_override as StandardMaterial3D
		var lum: float = mat_u.albedo_color.get_luminance() \
			if mat_u != null else 1.0
		_ok(unha.scale.x < 1.0 and lum < 0.72,
			"unha discreta (tamanho/cor)",
			"escala_x=%.2f lum=%.2f" % [unha.scale.x, lum])
	else:
		_ok(false, "unha existe")


func _skinned(v: Vector3, osso: int) -> Vector3:
	var rest: Transform3D = _esc.get_bone_global_rest(osso)
	var pose: Transform3D = _esc.get_bone_global_pose(osso)
	return pose * (rest.affine_inverse() * v)


func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao18"
	DirAccess.make_dir_recursive_absolute(dir)
	# Elenco: celular duas maos, fotografia, livro, palmas.
	var elenco: Array = [["marley", "mexer_celular", 0.5, -1.65],
		["marquise", "olhar_fotografia", 0.65, -0.55],
		["amaric", "ler_livro", 0.5, 0.55],
		["kaick", "bater_palmas", 0.55, 1.65]]
	var extras: Array = []
	for item: Array in elenco:
		var pp: Node3D = Personagem.new()
		pp.position = Vector3(float(item[3]), 0, 0)
		add_child(pp)
		pp.call("montar", {"identidade": str(item[0]),
			"altura": 1.68 if str(item[0]) == "marquise" else 1.9,
			"feminino": str(item[0]) == "marquise",
			"idade": 0.3, "lod": "perto"})
		extras.append(pp)
	await _frames(5)
	for k: int in elenco.size():
		var pp2: Node3D = extras[k]
		pp2.call("tocar_animacao", str(elenco[k][1]), -1.0,
			float(elenco[k][2]))
		pp2.set("_anim_peso", 1.0)
		pp2.set("_cross_t", 1.0)
	_p.visible = false
	await _frames(30)
	_cam.position = Vector3(0, 1.35, 4.6)
	_cam.look_at(Vector3(0, 0.95, 0))
	await _frames(4)
	_salvar(dir + "/elenco18.png")
	# Amaric frente + perfil (barba), Josias e Kaick rosto.
	var amaric: Node3D = extras[2]
	amaric.call("parar_animacao")
	await _frames(30)
	_cam.position = Vector3(0.55, 1.62, 0.85)
	_cam.look_at(Vector3(0.55, 1.56, 0))
	await _frames(4)
	_salvar(dir + "/amaric_frente_barba.png")
	amaric.rotation.y = -PI * 0.5
	await _frames(4)
	_salvar(dir + "/amaric_perfil_barba.png")
	amaric.rotation.y = PI * 0.35
	await _frames(4)
	_salvar(dir + "/amaric_tres_quartos_barba.png")
	amaric.rotation.y = 0.0
	# Close das maos no celular (Marley).
	_cam.position = Vector3(-1.65, 1.38, 1.05)
	_cam.look_at(Vector3(-1.65, 1.22, 0))
	await _frames(4)
	_salvar(dir + "/maos_celular_close.png")
	# Cada duas-maos na fase de trabalho (Marley solo).
	_p.visible = true
	for pp3: Node3D in extras:
		pp3.visible = false
	_cam.position = Vector3(1.7, 1.45, 3.2)
	_cam.look_at(Vector3(0, 0.92, 0))
	for item3: Array in DUAS_MAOS:
		await _fase(str(item3[0]), float(item3[1]))
		await _frames(3)
		_salvar(dir + "/" + str(item3[0]) + ".png")
	for nome_l: String in ["bater_palmas", "ler_jornal_sentado",
			"carregar_caixa_papelao", "abracar"]:
		await _fase(nome_l, 0.6)
		await _frames(3)
		_salvar(dir + "/" + nome_l + ".png")
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
