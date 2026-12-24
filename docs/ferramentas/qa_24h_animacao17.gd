extends Node3D
## QA onda 17 de animacao (operacao 24h): 16 acoes curtas novas
## da casa, transicoes a partir da pose final real (troca no meio
## da entrada/saida sem salto, re-tocar loop saindo nao reinicia,
## crossfade dimensionado pela pose de entrada), boca/dedos
## acompanhando o crossfade, mao encurtada no eixo sem afinar e
## barba com borda diagonal no perfil.
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao17.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao17.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")
const NOVAS: Array[String] = ["segurar_fotografia",
	"guardar_celular_bolso", "tirar_celular_bolso",
	"apagar_luz_interruptor", "encher_copo_torneira",
	"lavar_maos_pia", "secar_maos_toalha", "acariciar_papagaio",
	"amarrar_cadarco", "acenar_despedida", "encolher_ombros",
	"esfregar_rosto_cansaco", "ajustar_camiseta",
	"pousar_xicara_mesa", "servir_cafe_garrafa",
	"cumprimentar_mao"]
const LOOPS17: Array[String] = ["segurar_fotografia",
	"lavar_maos_pia", "acariciar_papagaio"]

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


func _osso_rot(nome: String) -> Quaternion:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_pose_rotation(i) if i >= 0 \
		else Quaternion.IDENTITY


func _fase(nome: String, fase: float) -> void:
	var dur: float = float((_p.call("info_animacao", nome)
		as Dictionary).get("dur", 1.0))
	if str(_p.get("animacao_atual")) != nome:
		_p.call("tocar_animacao", nome, -1.0, fase)
	_p.set("_anim_peso", 1.0)
	_p.set("_cross_t", 1.0)
	_p.set("_anim_t", dur * fase)
	# Limitador de raiz (1,7 m/s) precisa de frames p/ assentar
	# a queda do agachamento antes de medir a pose.
	await _frames(25)


func _medir_transicao(n: int) -> Array:
	var ant_q: Quaternion = _osso_rot("ombro_d")
	var ant_c: Quaternion = _osso_rot("cabeca")
	var ant_r: Vector3 = _osso_pos("bacia")
	var maior_rot: float = 0.0
	var maior_raiz: float = 0.0
	for i: int in n:
		await get_tree().process_frame
		maior_rot = maxf(maior_rot, maxf(
			ant_q.angle_to(_osso_rot("ombro_d")),
			ant_c.angle_to(_osso_rot("cabeca"))))
		maior_raiz = maxf(maior_raiz,
			ant_r.distance_to(_osso_pos("bacia")))
		ant_q = _osso_rot("ombro_d")
		ant_c = _osso_rot("cabeca")
		ant_r = _osso_pos("bacia")
	return [maior_rot, maior_raiz]


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_novas()
		await _testar_transicoes()
		await _testar_maos_rosto()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO17 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _testar_novas() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in NOVAS:
		var info: Dictionary = _p.call("info_animacao", nome)
		var contato: Dictionary = info.get("contato", {})
		_ok(nome in disponiveis
			and float(info.get("dur", 99.0)) <= 3.4
			and bool(info.get("loop", false)) == (nome in LOOPS17)
			and contato.has("fase"),
			"nova " + nome,
			"dur=%.2f loop=%s contato=%.2f prop=%s" % [
				float(info.get("dur", 0.0)),
				str(info.get("loop", false)),
				float(contato.get("fase", -1.0)),
				str(info.get("prop", ""))])
	# Poses-chave legiveis (mao onde a acao pede).
	await _fase("segurar_fotografia", 0.2)
	_ok(_osso_pos("pulso_e").distance_to(_osso_pos("pulso_d"))
			< 0.34 and _osso_pos("pulso_d").y > 1.05,
		"fotografia duas maos juntas no peito",
		"dist=%.2f y=%.2f" % [
			_osso_pos("pulso_e").distance_to(_osso_pos("pulso_d")),
			_osso_pos("pulso_d").y])
	_ok(str(_p.get("_anim_boca")) == "ternura",
		"fotografia boca ternura")
	await _fase("apagar_luz_interruptor", 0.5)
	_ok(_osso_pos("pulso_d").z > 0.30,
		"interruptor mao alcanca a parede",
		"z=%.2f" % _osso_pos("pulso_d").z)
	await _fase("acenar_despedida", 0.4)
	_ok(_osso_pos("pulso_d").y > _osso_pos("cabeca").y,
		"acenar mao acima da cabeca",
		"mao_y=%.2f cabeca_y=%.2f" % [_osso_pos("pulso_d").y,
			_osso_pos("cabeca").y])
	await _fase("amarrar_cadarco", 0.5)
	_ok(_osso_pos("cabeca").y < 1.25
			and _osso_pos("pulso_d").y < 0.70,
		"cadarco agachado mao no pe",
		"cabeca_y=%.2f mao_y=%.2f" % [_osso_pos("cabeca").y,
			_osso_pos("pulso_d").y])
	_ok(str(_p.get("_anim_boca")) == "concentrado",
		"cadarco boca concentrado")
	await _fase("esfregar_rosto_cansaco", 0.45)
	_ok(_osso_pos("pulso_d").distance_to(_osso_pos("cabeca"))
			< 0.42,
		"esfregar rosto maos no rosto",
		"dist=%.2f" % _osso_pos("pulso_d").distance_to(
			_osso_pos("cabeca")))
	_ok(str(_p.get("_anim_boca")) == "cansaco",
		"esfregar boca cansaco")
	await _fase("cumprimentar_mao", 0.55)
	_ok(_osso_pos("pulso_d").z > 0.32,
		"cumprimento mao estendida p/ frente",
		"z=%.2f" % _osso_pos("pulso_d").z)
	await _fase("guardar_celular_bolso", 0.68)
	_ok(_osso_pos("pulso_d").y < 1.02
			and absf(_osso_pos("pulso_d").x) > 0.16,
		"bolso mao no quadril",
		"pos=%s" % str(_osso_pos("pulso_d")))
	# Cada nova entra e sai sem chicote.
	for nome: String in NOVAS:
		_p.call("parar_animacao")
		await _frames(35)
		_p.call("tocar_animacao", nome)
		var m: Array = await _medir_transicao(70)
		_ok(float(m[0]) < 0.30 and float(m[1]) < 0.045,
			"transicao idle->" + nome,
			"rot/frame=%.3f raiz/frame=%.3f" % [m[0], m[1]])


func _testar_transicoes() -> void:
	# Troca NO MEIO da entrada (peso < 0,5): parte da pose final
	# real, sem salto da fracao ja andada.
	_p.call("parar_animacao")
	await _frames(40)
	_p.call("tocar_animacao", "amarrar_cadarco")
	await _frames(10)
	var peso_meio: float = float(_p.get("_anim_peso"))
	_p.call("tocar_animacao", "acenar_despedida")
	var m1: Array = await _medir_transicao(80)
	_ok(float(m1[0]) < 0.30 and float(m1[1]) < 0.045,
		"troca no meio da entrada sem salto",
		"peso=%.2f rot/frame=%.3f raiz/frame=%.3f" % [
			peso_meio, m1[0], m1[1]])
	# Re-tocar loop durante a saida: cancela a saida, mantem fase.
	await _fase("lavar_maos_pia", 0.4)
	_p.set("_anim_t", 1.12)
	_p.call("parar_animacao")
	await _frames(8)
	_p.call("tocar_animacao", "lavar_maos_pia")
	_ok(not bool(_p.get("_anim_saindo"))
			and absf(float(_p.get("_anim_t")) - 1.25) < 0.25,
		"re-tocar loop saindo mantem tempo",
		"t=%.2f saindo=%s" % [float(_p.get("_anim_t")),
			str(_p.get("_anim_saindo"))])
	# Entrada no meio de loop longo: crossfade dimensionado pela
	# pose de entrada (dur > minimo) e transicao suave.
	_p.call("parar_animacao")
	await _frames(40)
	_p.call("tocar_animacao", "sentado_conversando_mesa_mixamo",
		-1.0, 0.5)
	var cross_dur: float = float(_p.get("_cross_dur"))
	var m2: Array = await _medir_transicao(100)
	_ok(cross_dur > 0.40 and float(m2[0]) < 0.30
			and float(m2[1]) < 0.045,
		"entrada fase 0,5 conversa dimensionada e suave",
		"cross_dur=%.2f rot/frame=%.3f raiz/frame=%.3f" % [
			cross_dur, m2[0], m2[1]])
	_ok(bool(_p.get("sentado")), "conversa liga sentado")
	_p.call("tocar_animacao", "levantar_mesa")
	await _frames(90)
	# Boca acompanha crossfade: trocar comer->fotografia nao
	# salta a LinhaBoca num frame.
	await _fase("comer", 0.5)
	var linha: Node3D = _p.find_child("LinhaBoca", true, false)
	if linha != null:
		var antes: float = linha.scale.y
		_p.call("tocar_animacao", "segurar_fotografia")
		await _frames(2)
		_ok(absf(linha.scale.y - antes) < 0.35,
			"boca sem salto na troca de animacao",
			"antes=%.2f depois=%.2f" % [antes, linha.scale.y])
	else:
		_ok(false, "LinhaBoca existe p/ teste de boca")
	_p.call("parar_animacao")
	await _frames(40)


func _testar_maos_rosto() -> void:
	# Pinca da fotografia: indicador fecha mais que o medio.
	await _fase("segurar_fotografia", 0.3)
	var ind: Quaternion = _osso_rot("indicador_d")
	var med: Quaternion = _osso_rot("medio_d")
	_ok(ind.angle_to(Quaternion.IDENTITY)
			> med.angle_to(Quaternion.IDENTITY) + 0.03,
		"pinca fotografia indicador lidera",
		"ind=%.2f med=%.2f" % [
			ind.angle_to(Quaternion.IDENTITY),
			med.angle_to(Quaternion.IDENTITY)])
	# Interruptor: indicador aperta no contato.
	await _fase("apagar_luz_interruptor", 0.15)
	var ind_antes: Quaternion = _osso_rot("indicador_d")
	await _fase("apagar_luz_interruptor", 0.50)
	_ok(ind_antes.angle_to(_osso_rot("indicador_d")) > 0.10,
		"interruptor indicador aperta no contato",
		"angulo=%.2f" % ind_antes.angle_to(
			_osso_rot("indicador_d")))
	# Acenar: dedos espalham (indicador x mindinho divergem).
	await _fase("acenar_despedida", 0.4)
	_ok(_osso_rot("indicador_d").angle_to(
			_osso_rot("mindinho_d")) > 0.10,
		"acenar dedos em leque",
		"angulo=%.2f" % _osso_rot("indicador_d").angle_to(
			_osso_rot("mindinho_d")))
	# Malha: dedo encurtado no eixo, palma mantem largura.
	var corpo: MeshInstance3D = _p.find_child("Corpo", true,
		false) as MeshInstance3D
	_ok(corpo != null and corpo.mesh != null, "malha Corpo existe")
	if corpo != null and corpo.mesh != null:
		var arrays: Array = corpo.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ossos: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		# Centroide dos vertices do pulso na malha (o morph
		# escala x; a junta do asset nao serve de referencia).
		var centro_pulso := Vector3.ZERO
		var n_pulso: int = 0
		for j: int in verts.size():
			if ossos[j * 4] == 8 \
					and verts[j].x > 0.15 and verts[j].y > 0.75 \
					and verts[j].y < 1.0:
				centro_pulso += verts[j]
				n_pulso += 1
		var pulso_d: Vector3 = centro_pulso / maxf(n_pulso, 1)
		var maior_dedo: float = 0.0
		var min_x: float = 9.0
		var max_x: float = -9.0
		for i: int in verts.size():
			# So vertice da mao de verdade (< 0,20 m do pulso):
			# o asset tem vertice longe com osso de dedo no
			# slot 0 e peso ~0 (nao e dedo, e ruido de peso).
			# medio_d (base+meio = ossos 29/30): a ponta dele
			# e a maior distancia pulso->dedo da mao.
			if ossos[i * 4] in [29, 30] \
					and verts[i].distance_to(pulso_d) < 0.20:
				maior_dedo = maxf(maior_dedo,
					verts[i].distance_to(pulso_d))
			if ossos[i * 4] == 8 and verts[i].y > 0.75 \
					and verts[i].y < 1.0:
				# Largura da palma = espalhamento em z (A-pose).
				min_x = minf(min_x, verts[i].z)
				max_x = maxf(max_x, verts[i].z)
		# Nenhum vertice longe do pulso com peso de mao
		# (era a nadadeira do quadril ate a mao).
		var pesos_q: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var longe_mao: int = 0
		for i2: int in verts.size():
			for slot_q: int in 4:
				var b_q: int = ossos[i2 * 4 + slot_q]
				var lado_q: int = 0 if (b_q == 5
					or (b_q >= 15 and b_q < 25)) else \
					1 if (b_q == 8 or b_q >= 25) else -1
				if lado_q >= 0 and pesos_q[i2 * 4 + slot_q] > 0.03:
					var pulso_q := Vector3(
						-0.2903 if lado_q == 0 else 0.2903,
						0.8882, 0.01)
					if verts[i2].distance_to(pulso_q) > 0.25:
						longe_mao += 1
		_ok(longe_mao == 0,
			"sem peso de mao longe do pulso",
			"slots=%d" % longe_mao)
		_ok(maior_dedo < 0.160,
			"dedo encurtado no eixo (ponta ao pulso)",
			"maior=%.3fm" % maior_dedo)
		_ok(max_x - min_x > 0.055,
			"palma mantem largura",
			"largura=%.3fm" % (max_x - min_x))
		# Barba: shader com borda diagonal (nao reta horizontal).
		var mat: ShaderMaterial = corpo.material_override \
			as ShaderMaterial
		var codigo: String = mat.shader.code if mat != null \
			and mat.shader != null else ""
		# Onda 18 refez a mascara (linha alta + fundo na
		# mandibula); o marcador acompanha a forma vigente.
		_ok("1.656 + 0.22 * axb" in codigo,
			"barba borda superior diagonal no shader")
	_p.call("parar_animacao")
	await _frames(30)


func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao17"
	DirAccess.make_dir_recursive_absolute(dir)
	# Elenco em acoes novas + Amaric de perfil (barba) e close mao.
	var elenco: Array = [["marley", "segurar_fotografia", 0.3,
			-1.65], ["marquise", "lavar_maos_pia", 0.3, -0.55],
		["amaric", "cumprimentar_mao", 0.55, 0.55],
		["kaick", "acariciar_papagaio", 0.3, 1.65]]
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
	await _frames(35)
	_cam.position = Vector3(0, 1.35, 4.6)
	_cam.look_at(Vector3(0, 0.95, 0))
	await _frames(4)
	_salvar(dir + "/elenco17.png")
	# Amaric de perfil: borda da barba.
	var amaric: Node3D = extras[2]
	amaric.rotation.y = -PI * 0.5
	_cam.position = Vector3(0.55, 1.62, 1.05)
	_cam.look_at(Vector3(0.55, 1.55, 0))
	await _frames(4)
	_salvar(dir + "/amaric_perfil_barba.png")
	amaric.rotation.y = 0.0
	# Close das maos na fotografia.
	_cam.position = Vector3(-1.65, 1.42, 1.15)
	_cam.look_at(Vector3(-1.65, 1.28, 0))
	await _frames(4)
	_salvar(dir + "/maos_fotografia_close.png")
	# Cada animacao nova na fase de contato.
	_p.visible = true
	for pp3: Node3D in extras:
		pp3.visible = false
	_cam.position = Vector3(1.7, 1.45, 3.2)
	_cam.look_at(Vector3(0, 0.92, 0))
	for nome: String in NOVAS:
		var contato: Dictionary = (_p.call("info_animacao", nome)
			as Dictionary).get("contato", {})
		await _fase(nome, float(contato.get("fase", 0.45)))
		await _frames(3)
		_salvar(dir + "/" + nome + ".png")
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
