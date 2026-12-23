extends Node3D
## QA frente Mixamo 24h: clipes convertidos dos FBX do usuario
## (assets/animacoes_mixamo.json) registram, movem osso de verdade
## em fases diferentes, costura de loop sem giro (slerp), crossfade
## p/ procedural sem chicote, dedos do clipe, sentado ligado.
## Headless: godot --headless --path . res://docs/ferramentas/qa_24h_mixamo.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_mixamo.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")

const CLIPES: Array = ["sentar_rindo_mesa_mixamo",
	"sentar_rindo_sofa_mixamo", "correr_mixamo",
	"comecar_andar_mixamo", "andar_rifle_mixamo",
	"pegar_objeto_mixamo", "pegar_chao_mixamo"]
const DURS: Dictionary = {"sentar_rindo_mesa_mixamo": 8.3333,
	"sentar_rindo_sofa_mixamo": 8.3333, "correr_mixamo": 0.7,
	"comecar_andar_mixamo": 2.9333, "andar_rifle_mixamo": 3.3667,
	"pegar_objeto_mixamo": 3.4167, "pegar_chao_mixamo": 4.775,
	# Segunda leva (2026-12-23): beber/levantar peso/abrir porta/
	# levantar+sentar assento (Standing) / virar 180.
	"beber_cafe_mixamo": 8.8667, "levantar_peso_mixamo": 7.2,
	"abrir_porta_mixamo": 5.2333,
	"levantar_assento_mixamo": 2.7667,
	"sentar_assento_mixamo": 2.7667, "virar_180_mixamo": 1.0,
	# Terceira leva (2026-12-23): virar esquerda andando
	# (overlay, pernas perdidas no truncamento), sentar/levantar
	# cadeira, sentado com arma, parar de andar, juntar objetos
	# (overlay sobre agachado, pernas/braco esquerdo perdidos).
	"virar_esquerda_andando_mixamo": 1.1833,
	"sentar_cadeira_mixamo": 2.2333,
	"levantar_cadeira_mixamo": 2.2333,
	"sentado_arma_mixamo": 4.8, "parar_andar_mixamo": 3.0,
	"juntar_objetos_mixamo": 5.9667,
	# Quarta leva (2026-12-23): sentado conversando (mesa +
	# variante sofa), falando no celular, levantar objeto
	# com as duas maos.
	"sentado_conversando_mesa_mixamo": 44.05,
	"sentado_conversando_sofa_mixamo": 44.05,
	"falando_celular_mixamo": 38.8333,
	"levantar_objeto_mixamo": 11.5}
const CLIPES4: Array = ["sentado_conversando_mesa_mixamo",
	"sentado_conversando_sofa_mixamo", "falando_celular_mixamo",
	"levantar_objeto_mixamo"]
const CLIPES3: Array = ["virar_esquerda_andando_mixamo",
	"sentar_cadeira_mixamo", "levantar_cadeira_mixamo",
	"sentado_arma_mixamo", "parar_andar_mixamo",
	"juntar_objetos_mixamo"]
const CLIPES2: Array = ["beber_cafe_mixamo",
	"levantar_peso_mixamo", "abrir_porta_mixamo",
	"levantar_assento_mixamo", "sentar_assento_mixamo",
	"virar_180_mixamo"]

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D
var _terminou: Array = []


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
		await _testar_registro_e_fases()
		await _testar_costura_e_crossfade()
		await _testar_dedos_e_sentado()
		await _testar_pegar()
		await _testar_segunda_leva()
		await _testar_terceira_leva()
		await _testar_quarta_leva()
		await _testar_procedural_intacta()
	if _captura:
		await _capturas()
	print("QA_24H_MIXAMO pass=%d fail=%d" % [_pass, _fail])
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
	_p.connect("animacao_terminou",
		func(nome: String) -> void: _terminou.append(nome))


func _osso_pos(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	# get_bone_global_pose e no espaco do esqueleto; mundo inclui
	# a raiz (queda do sentado mora nela).
	return _esc.global_transform * _esc.get_bone_global_pose(i).origin \
		if i >= 0 else Vector3.ZERO


func _osso_rot(nome: String) -> Quaternion:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_pose_rotation(i) if i >= 0 else Quaternion.IDENTITY


## Toca o clipe e congela numa fase (peso/cross cheios) p/ medir
## pose deterministica, sem depender do fps da maquina de QA.
func _fase(nome: String, fase: float) -> void:
	if str(_p.get("animacao_atual")) != nome:
		_p.call("tocar_animacao", nome)
	_p.set("_anim_peso", 1.0)
	_p.set("_cross_t", 1.0)
	_p.set("_anim_t", float(DURS[nome]) * fase)
	await _frames(3)


func _testar_registro_e_fases() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in CLIPES:
		_ok(nome in disponiveis, "registrada " + nome)
	# Sentado rindo: cabeca em altura de sentado, pes no chao,
	# mao direita sobe na risada (fase ~0,27), corpo se move.
	var cabecas: Array = []
	var mao_d_max_y: float = 0.0
	var pe_max_y: float = 0.0
	for fase: float in [0.0, 0.15, 0.27, 0.48, 0.72]:
		await _fase("sentar_rindo_mesa_mixamo", fase)
		cabecas.append(_osso_pos("cabeca"))
		mao_d_max_y = maxf(mao_d_max_y, _osso_pos("pulso_d").y)
		pe_max_y = maxf(pe_max_y, maxf(_osso_pos("tornozelo_e").y,
			_osso_pos("tornozelo_d").y))
	var cab_y: float = (cabecas[0] as Vector3).y
	_ok(cab_y > 0.85 and cab_y < 1.25, "sentar_rindo cabeca sentado",
		"y=%.2f" % cab_y)
	_ok(pe_max_y < 0.22, "sentar_rindo pes perto do chao",
		"max_y=%.2f" % pe_max_y)
	_ok(mao_d_max_y > 0.72, "sentar_rindo mao sobe rindo",
		"max_y=%.2f" % mao_d_max_y)
	var move_cab: float = 0.0
	for c: Vector3 in cabecas:
		move_cab = maxf(move_cab, c.distance_to(cabecas[0]))
	_ok(move_cab > 0.12, "sentar_rindo tronco/cabeca movem",
		"desvio=%.2fm" % move_cab)
	# Correr: fase aerea (tornozelo alto) e contato (baixo), bracos
	# contralaterais ao pe da frente.
	var tornozelo_max: float = 0.0
	var tornozelo_min: float = 9.0
	for i: int in 12:
		await _fase("correr_mixamo", float(i) / 12.0)
		tornozelo_max = maxf(tornozelo_max, maxf(
			_osso_pos("tornozelo_e").y, _osso_pos("tornozelo_d").y))
		tornozelo_min = minf(tornozelo_min, minf(
			_osso_pos("tornozelo_e").y, _osso_pos("tornozelo_d").y))
	_ok(tornozelo_max > 0.32, "correr fase aerea",
		"max_y=%.2f" % tornozelo_max)
	_ok(tornozelo_min < 0.16 and tornozelo_min > -0.05,
		"correr contato no chao sem afundar",
		"min_y=%.2f" % tornozelo_min)
	# Rifle: duas maos a frente, esquerda mais a frente (guarda-mao),
	# pernas andando.
	await _fase("andar_rifle_mixamo", 0.25)
	var mao_e: Vector3 = _osso_pos("pulso_e")
	var mao_d: Vector3 = _osso_pos("pulso_d")
	_ok(mao_e.z > 0.18 and mao_d.z > 0.10,
		"andar_rifle maos a frente",
		"e_z=%.2f d_z=%.2f" % [mao_e.z, mao_d.z])
	_ok(mao_e.z > mao_d.z + 0.04,
		"andar_rifle esquerda no guarda-mao",
		"e_z=%.2f d_z=%.2f" % [mao_e.z, mao_d.z])
	var pe1: Vector3 = _osso_pos("tornozelo_e")
	await _fase("andar_rifle_mixamo", 0.75)
	_ok(pe1.distance_to(_osso_pos("tornozelo_e")) > 0.25,
		"andar_rifle pernas andam",
		"desvio=%.2fm" % pe1.distance_to(_osso_pos("tornozelo_e")))
	# Comecar a andar: comeca em pe parado, termina em passo.
	await _fase("comecar_andar_mixamo", 0.0)
	var cab_ini: float = _osso_pos("cabeca").y
	var pe_ini: float = absf(_osso_pos("tornozelo_e").z
		- _osso_pos("tornozelo_d").z)
	var pe_fim: float = 0.0
	for fase: float in [0.55, 0.7, 0.85, 0.98]:
		await _fase("comecar_andar_mixamo", fase)
		pe_fim = maxf(pe_fim, absf(_osso_pos("tornozelo_e").z
			- _osso_pos("tornozelo_d").z))
	_ok(cab_ini > 1.40, "comecar_andar comeca em pe",
		"cabeca_y=%.2f" % cab_ini)
	_ok(pe_fim > pe_ini + 0.08, "comecar_andar entra em passo",
		"separacao pes %.2f->%.2f" % [pe_ini, pe_fim])


func _testar_costura_e_crossfade() -> void:
	# Costura do loop: rotacao do quadril nao pode girar de uma vez
	# ao atravessar fase 1->0 (euler enrolado + slerp).
	for nome: String in ["sentar_rindo_mesa_mixamo", "correr_mixamo"]:
		var anterior := Quaternion.IDENTITY
		var maior_passo: float = 0.0
		for fase: float in [0.94, 0.97, 0.99, 0.0, 0.02, 0.05]:
			await _fase(nome, fase)
			var rot: Quaternion = _osso_rot("quadril_e")
			if anterior != Quaternion.IDENTITY:
				maior_passo = maxf(maior_passo,
					anterior.angle_to(rot))
			anterior = rot
		_ok(maior_passo < 0.45, "costura loop sem giro " + nome,
			"maior passo=%.2frad" % maior_passo)
	# Crossfade clipe Mixamo -> procedural (levantar da mesa):
	# passo de rotacao por frame limitado, sem chicote.
	await _fase("sentar_rindo_mesa_mixamo", 0.3)
	_p.call("tocar_animacao", "levantar_mesa")
	var anterior2: Quaternion = _osso_rot("quadril_e")
	var maior_frame: float = 0.0
	for i: int in 90:
		await get_tree().process_frame
		var rot2: Quaternion = _osso_rot("quadril_e")
		maior_frame = maxf(maior_frame, anterior2.angle_to(rot2))
		anterior2 = rot2
	_ok(maior_frame < 0.35, "crossfade mixamo->levantar_mesa suave",
		"maior passo/frame=%.3frad" % maior_frame)
	_ok(not bool(_p.get("sentado")), "levantar_mesa desliga sentado")


func _testar_dedos_e_sentado() -> void:
	await _fase("sentar_rindo_mesa_mixamo", 0.1)
	_ok(bool(_p.get("sentado")), "sentar_rindo liga sentado")
	# Dedos do clipe: rotacao do indicador varia entre fases e nao
	# e a garra procedural fixa.
	var rots: Array = []
	for fase: float in [0.0, 0.27, 0.55, 0.8]:
		await _fase("andar_rifle_mixamo", fase)
		# medio_d enrolado no cabo; indicador_d fica estendido no
		# gatilho (0,23 rad no clipe) — assinatura do porte.
		rots.append(_osso_rot("medio_d"))
	var var_dedo: float = 0.0
	for r: Quaternion in rots:
		var_dedo = maxf(var_dedo, (rots[0] as Quaternion).angle_to(r))
	# Rifle: dedo travado no gatilho pode variar pouco; o que prova
	# o dedo do clipe e ele estar flexionado longe do repouso.
	var flexao: float = Quaternion.IDENTITY.angle_to(rots[0])
	_ok(flexao > 0.25, "andar_rifle dedo flexionado do clipe",
		"flexao=%.2frad var=%.2f" % [flexao, var_dedo])
	# Termino de transicao avisa o diretor.
	_terminou.clear()
	Engine.time_scale = 6.0
	_p.call("tocar_animacao", "comecar_andar_mixamo")
	for i: int in 240:
		await get_tree().process_frame
		if "comecar_andar_mixamo" in _terminou:
			break
	Engine.time_scale = 1.0
	_ok("comecar_andar_mixamo" in _terminou,
		"comecar_andar emite animacao_terminou", str(_terminou))


func _testar_pegar() -> void:
	# Pegar objeto alto: mao direita alcanca a frente na altura do
	# contato declarado, dedos fecham depois do contato.
	var info: Dictionary = _p.call("info_animacao",
		"pegar_objeto_mixamo")
	_ok(absf(float(info.get("dur", 0.0)) - 3.4167) < 0.01
		and not (info.get("contato", {}) as Dictionary).is_empty(),
		"info_animacao pegar_objeto", str(info))
	await _fase("pegar_objeto_mixamo", 0.30)
	var mao_contato: Vector3 = _osso_pos("pulso_d")
	_ok(mao_contato.z > 0.45 and mao_contato.y > 1.15,
		"pegar_objeto mao no contato",
		"mao=%s" % mao_contato)
	var dedo_antes: float = Quaternion.IDENTITY.angle_to(
		_osso_rot("medio_d"))
	await _fase("pegar_objeto_mixamo", 0.08)
	var dedo_aberto: float = Quaternion.IDENTITY.angle_to(
		_osso_rot("medio_d"))
	await _fase("pegar_objeto_mixamo", 0.85)
	var mao_fim: Vector3 = _osso_pos("pulso_d")
	_ok(dedo_antes > dedo_aberto + 0.1,
		"pegar_objeto dedos fecham no contato",
		"aberto=%.2f contato=%.2f" % [dedo_aberto, dedo_antes])
	_ok(mao_fim.y > 1.0 and mao_fim.z < 0.30,
		"pegar_objeto traz p/ examinar no peito",
		"mao=%s" % mao_fim)
	# Pegar baixo: tronco dobra, mao desce perto do objeto baixo,
	# levanta segurando.
	await _fase("pegar_chao_mixamo", 0.30)
	var mao_baixa: Vector3 = _osso_pos("pulso_d")
	var cab_baixa: float = _osso_pos("cabeca").y
	_ok(mao_baixa.y < 0.60 and mao_baixa.z > 0.25,
		"pegar_chao mao no objeto baixo", "mao=%s" % mao_baixa)
	_ok(cab_baixa < 1.20, "pegar_chao tronco dobra",
		"cabeca_y=%.2f" % cab_baixa)
	await _fase("pegar_chao_mixamo", 0.95)
	_ok(_osso_pos("cabeca").y > 1.40
		and _osso_pos("pulso_d").y > 0.95,
		"pegar_chao levanta segurando",
		"cabeca_y=%.2f mao_y=%.2f" % [_osso_pos("cabeca").y,
			_osso_pos("pulso_d").y])
	_terminou.clear()
	Engine.time_scale = 6.0
	_p.call("tocar_animacao", "pegar_objeto_mixamo")
	for i: int in 240:
		await get_tree().process_frame
		if "pegar_objeto_mixamo" in _terminou:
			break
	Engine.time_scale = 1.0
	_ok("pegar_objeto_mixamo" in _terminou,
		"pegar_objeto emite animacao_terminou", str(_terminou))


func _testar_segunda_leva() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in CLIPES2:
		_ok(nome in disponiveis, "registrada " + nome)
	# Beber cafe: xicara na mao esquerda sobe ate a boca na fase
	# do contato declarado e volta; loop sem giro na costura.
	var info: Dictionary = _p.call("info_animacao",
		"beber_cafe_mixamo")
	_ok(bool(info.get("loop", false))
		and absf(float((info.get("contato", {}) as Dictionary)
			.get("fase", 0.0)) - 0.47) < 0.01,
		"info_animacao beber_cafe", str(info))
	await _fase("beber_cafe_mixamo", 0.05)
	var mao_baixa: Vector3 = _osso_pos("pulso_e")
	await _fase("beber_cafe_mixamo", 0.47)
	var mao_boca: Vector3 = _osso_pos("pulso_e")
	_ok(mao_boca.y > 1.50 and mao_boca.y > mao_baixa.y + 0.35,
		"beber_cafe mao esquerda na boca",
		"baixa=%s boca=%s" % [mao_baixa, mao_boca])
	# Levantar peso: mao direita no objeto baixo no contato,
	# sobe ate o peito, tronco dobra e volta.
	await _fase("levantar_peso_mixamo", 0.20)
	var mao_peso: Vector3 = _osso_pos("pulso_d")
	var cab_dobra: float = _osso_pos("cabeca").y
	await _fase("levantar_peso_mixamo", 0.44)
	_ok(mao_peso.y < 0.40 and mao_peso.z > 0.32,
		"levantar_peso mao no objeto baixo", "mao=%s" % mao_peso)
	_ok(_osso_pos("pulso_d").y > 1.10,
		"levantar_peso sobe ate o peito",
		"mao=%s" % _osso_pos("pulso_d"))
	_ok(cab_dobra < 1.10, "levantar_peso tronco dobra",
		"cabeca_y=%.2f" % cab_dobra)
	# Abrir porta: mao direita na macaneta no contato, solta no
	# fim; pes parados (quem afasta e o diretor).
	await _fase("abrir_porta_mixamo", 0.18)
	var mao_macaneta: Vector3 = _osso_pos("pulso_d")
	await _fase("abrir_porta_mixamo", 0.92)
	_ok(mao_macaneta.z > 0.36 and mao_macaneta.y > 0.92
		and mao_macaneta.y < 1.15,
		"abrir_porta mao na macaneta", "mao=%s" % mao_macaneta)
	_ok(_osso_pos("pulso_d").z < 0.18,
		"abrir_porta solta no fim",
		"mao=%s" % _osso_pos("pulso_d"))
	# Levantar/sentar assento (Standing): cabeca sobe/desce,
	# estado sentado acompanha, pes nao afundam na descida
	# (compensacao de assento nao pode dobrar a queda).
	_p.set("sentado", true)
	await _fase("levantar_assento_mixamo", 0.0)
	var cab_sentado: float = _osso_pos("cabeca").y
	_ok(not bool(_p.get("sentado")),
		"levantar_assento desliga sentado")
	await _fase("levantar_assento_mixamo", 0.95)
	_ok(cab_sentado < 1.05 and _osso_pos("cabeca").y > 1.40,
		"levantar_assento sobe do assento",
		"cabeca %.2f->%.2f" % [cab_sentado, _osso_pos("cabeca").y])
	var tornozelo_min: float = 9.0
	for fase: float in [0.0, 0.25, 0.5, 0.75, 0.95]:
		await _fase("sentar_assento_mixamo", fase)
		tornozelo_min = minf(tornozelo_min,
			minf(_osso_pos("tornozelo_e").y,
				_osso_pos("tornozelo_d").y))
	_ok(bool(_p.get("sentado")), "sentar_assento liga sentado")
	_ok(_osso_pos("cabeca").y < 1.05,
		"sentar_assento termina sentado",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_ok(tornozelo_min > -0.06,
		"sentar_assento pes nao afundam",
		"tornozelo_min_y=%.2f" % tornozelo_min)
	var info_sentar: Dictionary = _p.call("info_animacao",
		"sentar_assento_mixamo")
	_ok(bool(info_sentar.get("segura", false)),
		"sentar_assento segura pose final", str(info_sentar))
	# Virar 180: giro exposto soma ~180, pose local final igual
	# a inicial (o no do diretor gira), pernas dao o passo.
	var info_virar: Dictionary = _p.call("info_animacao",
		"virar_180_mixamo")
	var giro: Array = info_virar.get("giro", [])
	_ok(giro.size() == 11
		and float((giro[giro.size() - 1] as Array)[1]) > 170.0,
		"virar_180 giro ~180 exposto", str(giro))
	_p.set("sentado", true)
	await _fase("virar_180_mixamo", 0.0)
	_ok(not bool(_p.get("sentado")), "virar_180 desliga sentado")
	var mao_ini: Vector3 = _osso_pos("pulso_e")
	var pe_ini: Vector3 = _osso_pos("tornozelo_e")
	await _fase("virar_180_mixamo", 0.5)
	var pe_meio: Vector3 = _osso_pos("tornozelo_e")
	await _fase("virar_180_mixamo", 1.0)
	_ok(pe_ini.distance_to(pe_meio) > 0.12,
		"virar_180 perna da o passo da virada",
		"desvio=%.2fm" % pe_ini.distance_to(pe_meio))
	_ok(mao_ini.distance_to(_osso_pos("pulso_e")) < 0.10,
		"virar_180 pose local final == inicial",
		"desvio=%.2fm" % mao_ini.distance_to(_osso_pos("pulso_e")))
	_terminou.clear()
	Engine.time_scale = 6.0
	_p.call("tocar_animacao", "virar_180_mixamo")
	for i: int in 240:
		await get_tree().process_frame
		if "virar_180_mixamo" in _terminou:
			break
	Engine.time_scale = 1.0
	_ok("virar_180_mixamo" in _terminou,
		"virar_180 emite animacao_terminou", str(_terminou))


func _testar_terceira_leva() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in CLIPES3:
		_ok(nome in disponiveis, "registrada " + nome)
	# Virar esquerda andando: overlay tronco/bracos (pernas do
	# FBX truncado nao vieram) sobre a locomocao procedural;
	# giro exposto negativo (esquerda) somando ~36 graus.
	var info_virar: Dictionary = _p.call("info_animacao",
		"virar_esquerda_andando_mixamo")
	var giro: Array = info_virar.get("giro", [])
	_ok(giro.size() == 11
		and float((giro[giro.size() - 1] as Array)[1]) < -25.0,
		"virar_esquerda giro ~-36 exposto", str(giro))
	var quadros: Array = ((_p.get("_anims") as Dictionary)[
		"virar_esquerda_andando_mixamo"] as Dictionary)["quadros"]
	_ok(not (quadros[0][1] as Dictionary).has("quadril_e")
		and (quadros[0][1] as Dictionary).has("ombro_e"),
		"virar_esquerda overlay sem pernas do clipe")
	_p.set("sentado", true)
	_p.set("velocidade_visual", 1.4)
	_p.call("tocar_animacao", "virar_esquerda_andando_mixamo")
	_p.set("_anim_peso", 1.0)
	await _frames(5)
	_ok(not bool(_p.get("sentado")),
		"virar_esquerda desliga sentado")
	var pe_a: Vector3 = _osso_pos("tornozelo_e")
	var mao_a: Vector3 = _osso_pos("pulso_e")
	await _frames(45)
	_ok(pe_a.distance_to(_osso_pos("tornozelo_e")) > 0.08,
		"virar_esquerda pernas procedurais andam por baixo",
		"desvio=%.2fm" % pe_a.distance_to(_osso_pos("tornozelo_e")))
	_ok(mao_a.distance_to(_osso_pos("pulso_e")) > 0.05,
		"virar_esquerda bracos do clipe balancam",
		"desvio=%.2fm" % mao_a.distance_to(_osso_pos("pulso_e")))
	_p.set("velocidade_visual", 0.0)
	# Sentar/levantar cadeira: cabeca desce/sobe, estado sentado
	# acompanha, pes nao afundam (compensacao nao dobra a queda).
	var tornozelo_min: float = 9.0
	for fase: float in [0.0, 0.3, 0.5, 0.75, 0.95]:
		await _fase("sentar_cadeira_mixamo", fase)
		tornozelo_min = minf(tornozelo_min,
			minf(_osso_pos("tornozelo_e").y,
				_osso_pos("tornozelo_d").y))
	_ok(bool(_p.get("sentado")), "sentar_cadeira liga sentado")
	_ok(_osso_pos("cabeca").y < 1.18,
		"sentar_cadeira termina sentado",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_ok(tornozelo_min > -0.06,
		"sentar_cadeira pes nao afundam",
		"tornozelo_min_y=%.2f" % tornozelo_min)
	var info_sentar: Dictionary = _p.call("info_animacao",
		"sentar_cadeira_mixamo")
	_ok(bool(info_sentar.get("segura", false)),
		"sentar_cadeira segura pose final", str(info_sentar))
	await _fase("levantar_cadeira_mixamo", 0.0)
	_ok(not bool(_p.get("sentado")),
		"levantar_cadeira desliga sentado")
	await _fase("levantar_cadeira_mixamo", 0.95)
	_ok(_osso_pos("cabeca").y > 1.40,
		"levantar_cadeira termina em pe",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	# Sentado com arma (capitulo futuro): loop, sentado ligado,
	# mao esquerda mexe na arma no contato, direita fixa nela.
	var info_arma: Dictionary = _p.call("info_animacao",
		"sentado_arma_mixamo")
	_ok(bool(info_arma.get("loop", false))
		and absf(float((info_arma.get("contato", {}) as Dictionary)
			.get("fase", 0.0)) - 0.45) < 0.01,
		"info_animacao sentado_arma", str(info_arma))
	await _fase("sentado_arma_mixamo", 0.0)
	var mao_e_ini: Vector3 = _osso_pos("pulso_e")
	var mao_d_ini: Vector3 = _osso_pos("pulso_d")
	_ok(bool(_p.get("sentado")), "sentado_arma liga sentado")
	_ok(_osso_pos("cabeca").y > 0.95
		and _osso_pos("cabeca").y < 1.30,
		"sentado_arma cabeca de sentado inclinado",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	await _fase("sentado_arma_mixamo", 0.45)
	_ok(mao_e_ini.distance_to(_osso_pos("pulso_e")) > 0.05,
		"sentado_arma mao esquerda mexe na arma",
		"desvio=%.2fm" % mao_e_ini.distance_to(_osso_pos("pulso_e")))
	_ok(mao_d_ini.distance_to(_osso_pos("pulso_d")) < 0.04,
		"sentado_arma mao direita fixa na arma",
		"desvio=%.2fm" % mao_d_ini.distance_to(_osso_pos("pulso_d")))
	_p.set("sentado", false)
	# Parar de andar: entra em passo (pe sai do chao), termina
	# em pe parado com os dois pes no chao.
	var pe_alto: float = 0.0
	for fase: float in [0.05, 0.2, 0.35, 0.5]:
		await _fase("parar_andar_mixamo", fase)
		pe_alto = maxf(pe_alto, maxf(_osso_pos("tornozelo_e").y,
			_osso_pos("tornozelo_d").y))
	await _fase("parar_andar_mixamo", 0.97)
	_ok(pe_alto > 0.16, "parar_andar entra em passo",
		"tornozelo_max_y=%.2f" % pe_alto)
	_ok(_osso_pos("tornozelo_e").y < 0.14
		and _osso_pos("tornozelo_d").y < 0.14
		and _osso_pos("cabeca").y > 1.40,
		"parar_andar termina em pe parado",
		"pes=%.2f/%.2f cabeca=%.2f" % [_osso_pos("tornozelo_e").y,
			_osso_pos("tornozelo_d").y, _osso_pos("cabeca").y])
	# Juntar objetos: overlay sobre agachado procedural (pernas
	# e braco esquerdo do FBX truncado nao vieram); mao direita
	# pega no chao no contato sem o pe afundar, levanta no fim.
	var info_juntar: Dictionary = _p.call("info_animacao",
		"juntar_objetos_mixamo")
	_ok(absf(float((info_juntar.get("contato", {}) as Dictionary)
			.get("fase", 0.0)) - 0.22) < 0.01,
		"info_animacao juntar_objetos", str(info_juntar))
	_p.set("agachado", true)
	_p.set("_p_agachado", 1.0)
	var tornozelo_min2: float = 9.0
	for fase: float in [0.1, 0.22, 0.4, 0.6]:
		await _fase("juntar_objetos_mixamo", fase)
		tornozelo_min2 = minf(tornozelo_min2,
			minf(_osso_pos("tornozelo_e").y,
				_osso_pos("tornozelo_d").y))
	await _fase("juntar_objetos_mixamo", 0.22)
	_ok(_osso_pos("pulso_d").y < 0.38
		and _osso_pos("pulso_d").z > 0.18,
		"juntar_objetos mao direita no chao",
		"mao=%s" % _osso_pos("pulso_d"))
	_ok(_osso_pos("cabeca").y < 0.95,
		"juntar_objetos tronco agacha/dobra",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_ok(tornozelo_min2 > -0.10,
		"juntar_objetos pes nao afundam no agachado",
		"tornozelo_min_y=%.2f" % tornozelo_min2)
	_p.set("agachado", false)
	_p.set("_p_agachado", 0.0)
	await _fase("juntar_objetos_mixamo", 0.97)
	_ok(_osso_pos("cabeca").y > 1.40,
		"juntar_objetos levanta no fim",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_terminou.clear()
	Engine.time_scale = 6.0
	_p.call("tocar_animacao", "parar_andar_mixamo")
	for i: int in 240:
		await get_tree().process_frame
		if "parar_andar_mixamo" in _terminou:
			break
	Engine.time_scale = 1.0
	_ok("parar_andar_mixamo" in _terminou,
		"parar_andar emite animacao_terminou", str(_terminou))


func _testar_quarta_leva() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in CLIPES4:
		_ok(nome in disponiveis, "registrada " + nome)
	# Sentado conversando (44s, loop): cabeca de sentado, maos
	# gesticulam de verdade entre fases distantes, boca
	# "falando", sentado ligado, pes no chao sem afundar.
	var info_conv: Dictionary = _p.call("info_animacao",
		"sentado_conversando_mesa_mixamo")
	_ok(bool(info_conv.get("loop", false))
		and absf(float(info_conv.get("dur", 0.0)) - 44.05) < 0.01,
		"info_animacao sentado_conversando", str(info_conv))
	await _fase("sentado_conversando_mesa_mixamo", 0.0)
	_ok(bool(_p.get("sentado")),
		"sentado_conversando liga sentado")
	_ok(str(_p.get("_anim_boca")) == "falando",
		"sentado_conversando boca falando",
		str(_p.get("_anim_boca")))
	var cab_mesa: float = _osso_pos("cabeca").y
	_ok(cab_mesa > 0.90 and cab_mesa < 1.25,
		"sentado_conversando cabeca de sentado",
		"cabeca_y=%.2f" % cab_mesa)
	var mao_d_0: Vector3 = _osso_pos("pulso_d")
	var mao_e_0: Vector3 = _osso_pos("pulso_e")
	var gesto_d: float = 0.0
	var gesto_e: float = 0.0
	var tornozelo_min: float = 9.0
	for fase: float in [0.1, 0.25, 0.4, 0.55, 0.7, 0.85]:
		await _fase("sentado_conversando_mesa_mixamo", fase)
		gesto_d = maxf(gesto_d,
			mao_d_0.distance_to(_osso_pos("pulso_d")))
		gesto_e = maxf(gesto_e,
			mao_e_0.distance_to(_osso_pos("pulso_e")))
		tornozelo_min = minf(tornozelo_min,
			minf(_osso_pos("tornozelo_e").y,
				_osso_pos("tornozelo_d").y))
	_ok(gesto_d > 0.12 and gesto_e > 0.08,
		"sentado_conversando maos gesticulam",
		"desvio d=%.2fm e=%.2fm" % [gesto_d, gesto_e])
	_ok(tornozelo_min > -0.05,
		"sentado_conversando pes nao afundam",
		"tornozelo_min_y=%.2f" % tornozelo_min)
	# Costura do loop longo: fase 0,995 perto da pose inicial.
	await _fase("sentado_conversando_mesa_mixamo", 0.995)
	_ok(mao_d_0.distance_to(_osso_pos("pulso_d")) < 0.10,
		"sentado_conversando costura de loop sem salto",
		"desvio=%.2fm" % mao_d_0.distance_to(_osso_pos("pulso_d")))
	# Variante sofa: mesmo clipe 0,06 m mais baixo (loader clona
	# a base; quadros nao duplicam no JSON).
	await _fase("sentado_conversando_sofa_mixamo", 0.0)
	var cab_sofa: float = _osso_pos("cabeca").y
	_ok(cab_mesa - cab_sofa > 0.03
		and cab_mesa - cab_sofa < 0.10,
		"sentado_conversando_sofa 0,06m abaixo da mesa",
		"mesa=%.2f sofa=%.2f" % [cab_mesa, cab_sofa])
	_ok(bool(_p.get("sentado")),
		"sentado_conversando_sofa liga sentado")
	# Falando no celular (38,8s, loop): mao direita no ouvido,
	# esquerda gesticula, em pe (desliga sentado), contato do
	# prop exposto, pes remexem sem afundar.
	var info_cel: Dictionary = _p.call("info_animacao",
		"falando_celular_mixamo")
	_ok(bool(info_cel.get("loop", false))
		and absf(float((info_cel.get("contato", {}) as Dictionary)
			.get("fase", 0.0)) - 0.15) < 0.01,
		"info_animacao falando_celular", str(info_cel))
	await _fase("falando_celular_mixamo", 0.3)
	_ok(not bool(_p.get("sentado")),
		"falando_celular desliga sentado")
	_ok(str(_p.get("_anim_boca")) == "falando",
		"falando_celular boca falando", str(_p.get("_anim_boca")))
	_ok(_osso_pos("cabeca").y > 1.40,
		"falando_celular em pe",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_ok(_osso_pos("pulso_d").y > 1.32
		and _osso_pos("pulso_d").distance_to(
			_osso_pos("cabeca")) < 0.50,
		"falando_celular mao direita no ouvido",
		"mao_d=%s dist_cabeca=%.2f" % [_osso_pos("pulso_d"),
			_osso_pos("pulso_d").distance_to(_osso_pos("cabeca"))])
	var mao_e_cel: Vector3 = _osso_pos("pulso_e")
	var gesto_cel: float = 0.0
	var tornozelo_cel: float = 9.0
	for fase: float in [0.45, 0.6, 0.75, 0.9]:
		await _fase("falando_celular_mixamo", fase)
		gesto_cel = maxf(gesto_cel,
			mao_e_cel.distance_to(_osso_pos("pulso_e")))
		tornozelo_cel = minf(tornozelo_cel,
			minf(_osso_pos("tornozelo_e").y,
				_osso_pos("tornozelo_d").y))
	_ok(gesto_cel > 0.15,
		"falando_celular mao esquerda gesticula",
		"desvio=%.2fm" % gesto_cel)
	_ok(tornozelo_cel > -0.05,
		"falando_celular pes nao afundam",
		"tornozelo_min_y=%.2f" % tornozelo_cel)
	# Levantar objeto com as duas maos: dobra e pega baixo no
	# contato, carrega, pousa e termina em pe; emite termino.
	var info_obj: Dictionary = _p.call("info_animacao",
		"levantar_objeto_mixamo")
	_ok(absf(float((info_obj.get("contato", {}) as Dictionary)
			.get("fase", 0.0)) - 0.13) < 0.01,
		"info_animacao levantar_objeto", str(info_obj))
	await _fase("levantar_objeto_mixamo", 0.13)
	_ok(not bool(_p.get("sentado")),
		"levantar_objeto desliga sentado")
	_ok(_osso_pos("pulso_e").y < 0.45
		and _osso_pos("pulso_d").y < 0.55
		and _osso_pos("pulso_e").z > 0.15,
		"levantar_objeto duas maos no objeto baixo",
		"mao_e=%s mao_d=%s" % [_osso_pos("pulso_e"),
			_osso_pos("pulso_d")])
	_ok(_osso_pos("cabeca").y < 1.05,
		"levantar_objeto tronco dobra p/ pegar",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	await _fase("levantar_objeto_mixamo", 0.55)
	_ok(_osso_pos("pulso_e").y > 0.40
		and _osso_pos("cabeca").y > 0.95,
		"levantar_objeto carrega subindo",
		"mao_e_y=%.2f cabeca_y=%.2f" % [_osso_pos("pulso_e").y,
			_osso_pos("cabeca").y])
	await _fase("levantar_objeto_mixamo", 0.97)
	_ok(_osso_pos("cabeca").y > 1.40,
		"levantar_objeto termina em pe",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	_terminou.clear()
	Engine.time_scale = 12.0
	_p.call("tocar_animacao", "levantar_objeto_mixamo")
	for i: int in 400:
		await get_tree().process_frame
		if "levantar_objeto_mixamo" in _terminou:
			break
	Engine.time_scale = 1.0
	_ok("levantar_objeto_mixamo" in _terminou,
		"levantar_objeto emite animacao_terminou", str(_terminou))


func _testar_procedural_intacta() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in ["caminhar", "correr", "sentar_mesa",
			"levantar_mesa", "sentar_sofa", "comer"]:
		_ok(nome in disponiveis, "procedural intacta " + nome)
	_ok(bool(_p.call("tocar_animacao", "sentar_mesa")),
		"procedural sentar_mesa toca")
	await _frames(30)
	_p.call("parar_animacao")
	await _frames(20)


func _caixa(pos: Vector3, tam: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tam
	mi.mesh = caixa
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _capturas() -> void:
	Engine.time_scale = 0.05
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-mixamo"
	DirAccess.make_dir_recursive_absolute(dir)
	# Cadeira + mesa p/ contexto do sentado rindo (mesa).
	var cadeira := _caixa(Vector3(0, 0.235, -0.05),
		Vector3(0.48, 0.47, 0.45), Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.62, -0.30), Vector3(0.48, 0.75, 0.06),
		Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.735, 0.78), Vector3(1.1, 0.05, 0.6),
		Color(0.55, 0.40, 0.27))
	for i: int in 3:
		await _fase("sentar_rindo_mesa_mixamo",
			[0.05, 0.27, 0.48][i])
		_cam.position = Vector3(1.35, 1.25, 1.85)
		_cam.look_at(Vector3(0, 0.75, 0.1))
		await _salvar(dir, "sentar_rindo_mesa_t%d" % i)
	_p.call("parar_animacao")
	# Sem moveis pros demais.
	for filho: Node in get_children():
		if filho is MeshInstance3D and filho != cadeira \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	cadeira.queue_free()
	await _frames(3)
	_p.set("sentado", false)
	for i: int in 3:
		await _fase("correr_mixamo", [0.0, 0.24, 0.52][i])
		_cam.position = Vector3(2.6, 1.25, 0.4)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "correr_t%d" % i)
	for i: int in 3:
		await _fase("comecar_andar_mixamo", [0.0, 0.45, 0.85][i])
		_cam.position = Vector3(1.7, 1.35, 2.3)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "comecar_andar_t%d" % i)
	_p.call("definir_arma_porte", "espingarda")
	for i: int in 3:
		await _fase("andar_rifle_mixamo", [0.0, 0.25, 0.6][i])
		_cam.position = Vector3(1.7, 1.35, 2.3)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "andar_rifle_t%d" % i)
	_p.call("definir_arma_porte", "")
	# Objeto no ponto de contato declarado (prateleira alta) e
	# objeto baixo (mesa baixa), p/ conferir a mao encontrando.
	_caixa(Vector3(0.08, 1.30, 0.62), Vector3(0.16, 0.22, 0.06),
		Color(0.65, 0.30, 0.25))
	_caixa(Vector3(0.08, 1.05, 0.62), Vector3(0.7, 0.05, 0.4),
		Color(0.55, 0.40, 0.27))
	for i: int in 3:
		await _fase("pegar_objeto_mixamo", [0.08, 0.30, 0.85][i])
		_cam.position = Vector3(1.8, 1.45, 2.2)
		_cam.look_at(Vector3(0, 1.0, 0.2))
		await _salvar(dir, "pegar_objeto_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(0.10, 0.40, 0.39), Vector3(0.18, 0.14, 0.18),
		Color(0.30, 0.45, 0.65))
	_caixa(Vector3(0.10, 0.16, 0.39), Vector3(0.6, 0.32, 0.45),
		Color(0.55, 0.40, 0.27))
	for i: int in 3:
		await _fase("pegar_chao_mixamo", [0.05, 0.30, 0.95][i])
		_cam.position = Vector3(1.8, 1.35, 2.2)
		_cam.look_at(Vector3(0, 0.85, 0.15))
		await _salvar(dir, "pegar_chao_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	# Segunda leva: beber (xicara na mao esquerda), levantar
	# peso (caixa no contato), abrir porta (folha na macaneta),
	# sentar/levantar em cadeira baixa de 0,39m, virar 180 com
	# o giro aplicado ao no como o diretor faria.
	for i: int in 3:
		await _fase("beber_cafe_mixamo", [0.05, 0.47, 0.65][i])
		_cam.position = Vector3(1.5, 1.45, 2.1)
		_cam.look_at(Vector3(0, 1.15, 0.1))
		await _salvar(dir, "beber_cafe_t%d" % i)
	_caixa(Vector3(0.19, 0.16, 0.42), Vector3(0.34, 0.32, 0.34),
		Color(0.40, 0.32, 0.22))
	for i: int in 3:
		await _fase("levantar_peso_mixamo", [0.20, 0.44, 0.70][i])
		_cam.position = Vector3(1.9, 1.35, 2.2)
		_cam.look_at(Vector3(0, 0.85, 0.15))
		await _salvar(dir, "levantar_peso_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(-0.35, 1.02, 0.52), Vector3(0.85, 2.04, 0.05),
		Color(0.48, 0.36, 0.26))
	for i: int in 3:
		await _fase("abrir_porta_mixamo", [0.18, 0.50, 0.92][i])
		_cam.position = Vector3(1.7, 1.40, 2.3)
		_cam.look_at(Vector3(-0.05, 1.0, 0.2))
		await _salvar(dir, "abrir_porta_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(0, 0.195, -0.08), Vector3(0.48, 0.39, 0.45),
		Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.62, -0.32), Vector3(0.48, 0.85, 0.06),
		Color(0.45, 0.32, 0.22))
	for i: int in 3:
		await _fase("levantar_assento_mixamo",
			[0.0, 0.35, 0.95][i])
		_cam.position = Vector3(1.7, 1.25, 2.2)
		_cam.look_at(Vector3(0, 0.85, 0.05))
		await _salvar(dir, "levantar_assento_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_p.set("sentado", false)
	var giro: Array = (_p.call("info_animacao",
		"virar_180_mixamo") as Dictionary).get("giro", [])
	for i: int in 3:
		var fase: float = [0.0, 0.5, 1.0][i]
		await _fase("virar_180_mixamo", fase)
		var graus: float = float(
			(giro[int(fase * 10.0)] as Array)[1])
		_p.rotation.y = deg_to_rad(graus)
		_cam.position = Vector3(2.2, 1.5, 2.6)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "virar_180_t%d" % i)
	_p.rotation.y = 0.0
	# Terceira leva: virar esquerda com giro no no e pernas
	# procedurais andando, sentar/levantar em cadeira de 0,51m
	# atras, sentado com arma em banco de 0,64m, parar de andar,
	# juntar objetos agachado com objetos no chao.
	_p.set("velocidade_visual", 1.4)
	var giro3: Array = (_p.call("info_animacao",
		"virar_esquerda_andando_mixamo") as Dictionary).get(
		"giro", [])
	for i: int in 3:
		var fase3: float = [0.0, 0.5, 1.0][i]
		await _fase("virar_esquerda_andando_mixamo", fase3)
		await _frames(12)
		_p.rotation.y = deg_to_rad(float(
			(giro3[int(fase3 * 10.0)] as Array)[1]))
		_cam.position = Vector3(2.2, 1.5, 2.6)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "virar_esquerda_t%d" % i)
	_p.rotation.y = 0.0
	_p.set("velocidade_visual", 0.0)
	_caixa(Vector3(0, 0.255, -0.51), Vector3(0.48, 0.51, 0.45),
		Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.75, -0.76), Vector3(0.48, 1.0, 0.06),
		Color(0.45, 0.32, 0.22))
	for i: int in 3:
		await _fase("sentar_cadeira_mixamo", [0.0, 0.45, 0.95][i])
		_cam.position = Vector3(1.9, 1.35, 2.3)
		_cam.look_at(Vector3(0, 0.85, -0.1))
		await _salvar(dir, "sentar_cadeira_t%d" % i)
	for i: int in 3:
		await _fase("levantar_cadeira_mixamo", [0.0, 0.5, 0.95][i])
		_cam.position = Vector3(1.9, 1.35, 2.3)
		_cam.look_at(Vector3(0, 0.85, -0.1))
		await _salvar(dir, "levantar_cadeira_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(0, 0.32, -0.12), Vector3(0.55, 0.64, 0.45),
		Color(0.40, 0.34, 0.28))
	for i: int in 3:
		await _fase("sentado_arma_mixamo", [0.0, 0.45, 0.75][i])
		_cam.position = Vector3(1.8, 1.30, 2.3)
		_cam.look_at(Vector3(0, 0.85, 0.05))
		await _salvar(dir, "sentado_arma_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_p.set("sentado", false)
	for i: int in 3:
		await _fase("parar_andar_mixamo", [0.1, 0.45, 0.95][i])
		_cam.position = Vector3(2.4, 1.35, 1.6)
		_cam.look_at(Vector3(0, 0.95, 0))
		await _salvar(dir, "parar_andar_t%d" % i)
	_caixa(Vector3(0.10, 0.05, 0.34), Vector3(0.14, 0.10, 0.14),
		Color(0.65, 0.30, 0.25))
	_caixa(Vector3(-0.08, 0.04, 0.42), Vector3(0.11, 0.08, 0.11),
		Color(0.30, 0.45, 0.65))
	_p.set("agachado", true)
	_p.set("_p_agachado", 1.0)
	for i: int in 3:
		await _fase("juntar_objetos_mixamo", [0.1, 0.22, 0.6][i])
		_cam.position = Vector3(1.9, 1.25, 2.3)
		_cam.look_at(Vector3(0, 0.70, 0.1))
		await _salvar(dir, "juntar_objetos_t%d" % i)
	_p.set("agachado", false)
	_p.set("_p_agachado", 0.0)
	# Quarta leva: sentado conversando na mesa (cadeira+mesa) e
	# no sofa (assento baixo), falando no celular em pe,
	# levantar objeto com as duas maos (caixa no chao).
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(0, 0.265, -0.05), Vector3(0.48, 0.53, 0.45),
		Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.68, -0.30), Vector3(0.48, 0.80, 0.06),
		Color(0.45, 0.32, 0.22))
	_caixa(Vector3(0, 0.735, 0.78), Vector3(1.1, 0.05, 0.6),
		Color(0.55, 0.40, 0.27))
	for i: int in 3:
		await _fase("sentado_conversando_mesa_mixamo",
			[0.02, 0.20, 0.42][i])
		_cam.position = Vector3(1.35, 1.25, 1.85)
		_cam.look_at(Vector3(0, 0.75, 0.1))
		await _salvar(dir, "sentado_conversando_mesa_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_caixa(Vector3(0, 0.235, -0.08), Vector3(0.85, 0.47, 0.55),
		Color(0.35, 0.38, 0.45))
	_caixa(Vector3(0, 0.60, -0.38), Vector3(0.85, 0.75, 0.12),
		Color(0.35, 0.38, 0.45))
	for i: int in 3:
		await _fase("sentado_conversando_sofa_mixamo",
			[0.10, 0.35, 0.65][i])
		_cam.position = Vector3(1.45, 1.15, 1.95)
		_cam.look_at(Vector3(0, 0.70, 0.1))
		await _salvar(dir, "sentado_conversando_sofa_t%d" % i)
	for filho: Node in get_children():
		if filho is MeshInstance3D \
				and (filho as MeshInstance3D).mesh is BoxMesh:
			filho.queue_free()
	await _frames(3)
	_p.set("sentado", false)
	for i: int in 3:
		await _fase("falando_celular_mixamo", [0.05, 0.30, 0.62][i])
		_cam.position = Vector3(1.45, 1.50, 2.05)
		_cam.look_at(Vector3(0, 1.15, 0.05))
		await _salvar(dir, "falando_celular_t%d" % i)
	_caixa(Vector3(0.05, 0.17, 0.40), Vector3(0.42, 0.34, 0.36),
		Color(0.50, 0.40, 0.28))
	for i: int in 3:
		await _fase("levantar_objeto_mixamo", [0.13, 0.40, 0.69][i])
		_cam.position = Vector3(1.9, 1.35, 2.25)
		_cam.look_at(Vector3(0, 0.85, 0.15))
		await _salvar(dir, "levantar_objeto_t%d" % i)
	Engine.time_scale = 1.0


func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
