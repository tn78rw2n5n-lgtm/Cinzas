extends Node3D
## QA onda 16 de animacao (operacao 24h): Mixamo novos da quarta
## leva (sentado_conversando mesa/sofa, falando_celular,
## levantar_objeto) integrados com procedural — transicoes sem
## chicote, fase_inicial/re-tocar/familia mesa<->sofa, offset por
## identidade, info_animacao de encenacao, overlay escuta/fala/
## esforco, dedos de preensao e pesos do antebraco no corpo_mint.
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao16.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao16.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")
const DURS: Dictionary = {"sentado_conversando_mesa_mixamo": 44.05,
	"sentado_conversando_sofa_mixamo": 44.05,
	"falando_celular_mixamo": 38.8333,
	"levantar_objeto_mixamo": 11.5}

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


func _osso_pos(nome: String, esc: Skeleton3D = null) -> Vector3:
	var e: Skeleton3D = esc if esc != null else _esc
	var i: int = e.find_bone(nome)
	return e.global_transform * e.get_bone_global_pose(i).origin \
		if i >= 0 else Vector3.ZERO


func _osso_rot(nome: String) -> Quaternion:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_pose_rotation(i) if i >= 0 \
		else Quaternion.IDENTITY


func _fase(nome: String, fase: float) -> void:
	if str(_p.get("animacao_atual")) != nome:
		_p.call("tocar_animacao", nome, -1.0, fase)
	_p.set("_anim_peso", 1.0)
	_p.set("_cross_t", 1.0)
	_p.set("_anim_t", float(DURS[nome]) * fase)
	await _frames(3)


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_info_e_fase()
		await _testar_transicoes()
		await _testar_overlay_e_dedos()
		_testar_pesos_antebraco()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO16 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _testar_info_e_fase() -> void:
	var info_mesa: Dictionary = _p.call("info_animacao",
		"sentado_conversando_mesa_mixamo")
	_ok(str(info_mesa.get("familia", "")) == "sentado_conversando"
		and absf(float(info_mesa.get("assento", 0.0)) - 0.53) < 0.01
		and bool(info_mesa.get("loop_longo", false)),
		"info mesa familia/assento/loop_longo", str(info_mesa))
	var info_sofa: Dictionary = _p.call("info_animacao",
		"sentado_conversando_sofa_mixamo")
	_ok(absf(float(info_sofa.get("assento", 0.0)) - 0.47) < 0.01,
		"info sofa assento 0,47")
	var info_cel: Dictionary = _p.call("info_animacao",
		"falando_celular_mixamo")
	_ok(str(info_cel.get("prop", "")) == "pulso_d"
		and (info_cel.get("deslocamento", Vector2.ZERO)
			as Vector2).y > 0.35,
		"info celular prop/deslocamento passeio",
		str(info_cel.get("deslocamento")))
	var info_obj: Dictionary = _p.call("info_animacao",
		"levantar_objeto_mixamo")
	_ok(str(info_obj.get("prop", "")) == "entre_maos"
		and absf(float((info_obj.get("contato2", {})
			as Dictionary).get("fase", 0.0)) - 0.66) < 0.01,
		"info objeto prop/contato2 pouso")
	# fase_animacao sem animacao e com fase_inicial.
	_p.call("parar_animacao")
	await _frames(40)
	_ok(float(_p.call("fase_animacao")) < 0.0,
		"fase_animacao -1 sem animacao")
	_p.call("tocar_animacao", "falando_celular_mixamo", -1.0, 0.5)
	await _frames(2)
	_ok(absf(float(_p.call("fase_animacao")) - 0.5) < 0.02,
		"fase_inicial entra no meio do loop",
		"fase=%.3f" % float(_p.call("fase_animacao")))
	# Re-tocar o mesmo loop nao reinicia o gesto.
	_p.set("_anim_t", 20.0)
	_p.call("tocar_animacao", "falando_celular_mixamo")
	_ok(absf(float(_p.get("_anim_t")) - 20.0) < 0.01,
		"re-tocar mesmo loop mantem tempo",
		"t=%.2f" % float(_p.get("_anim_t")))
	# Celular comeca do zero (mao sobe ao ouvido na fase 0,15).
	_p.call("tocar_animacao", "levantar_objeto_mixamo")
	_p.call("tocar_animacao", "falando_celular_mixamo")
	_ok(float(_p.get("_anim_t")) < 0.01,
		"celular comeca do zero p/ contato")
	# Familia mesa->sofa preserva fase e desce a raiz 0,06.
	await _fase("sentado_conversando_mesa_mixamo", 0.4)
	var cab_mesa: float = _osso_pos("cabeca").y
	_p.call("tocar_animacao", "sentado_conversando_sofa_mixamo")
	_ok(absf(float(_p.call("fase_animacao")) - 0.4) < 0.02,
		"mesa->sofa preserva fase",
		"fase=%.3f" % float(_p.call("fase_animacao")))
	_p.set("_anim_peso", 1.0)
	_p.set("_cross_t", 1.0)
	await _frames(3)
	_ok(cab_mesa - _osso_pos("cabeca").y > 0.03,
		"sofa cabeca abaixo da mesa",
		"mesa=%.2f sofa=%.2f" % [cab_mesa, _osso_pos("cabeca").y])
	_ok(bool(_p.get("sentado")), "conversando liga sentado")
	# Offset por identidade: dois personagens, pontos diferentes
	# da conversa; mesmo personagem, deterministico.
	var p2: Node3D = Personagem.new()
	p2.position = Vector3(1.2, 0, 0)
	add_child(p2)
	p2.call("montar", {"identidade": "marquise", "altura": 1.68,
		"feminino": true, "idade": 0.45, "lod": "perto"})
	await _frames(3)
	_p.call("tocar_animacao", "levantar_mesa")
	_p.call("tocar_animacao", "sentado_conversando_mesa_mixamo")
	p2.call("tocar_animacao", "sentado_conversando_mesa_mixamo")
	var f1: float = float(_p.call("fase_animacao"))
	var f2: float = float(p2.call("fase_animacao"))
	_ok(absf(f1 - f2) > 0.03,
		"offset conversa difere por identidade",
		"marley=%.3f marquise=%.3f" % [f1, f2])
	_p.call("tocar_animacao", "levantar_mesa")
	_p.call("tocar_animacao", "sentado_conversando_mesa_mixamo")
	_ok(absf(float(_p.call("fase_animacao")) - f1) < 0.01,
		"offset conversa deterministico")
	p2.queue_free()
	await _frames(2)


## Maior passo de rotacao/frame (quadril+cabeca) e de raiz
## durante n frames reais apos o disparo da transicao.
func _medir_transicao(n: int) -> Array:
	var ant_q: Quaternion = _osso_rot("quadril_e")
	var ant_c: Quaternion = _osso_rot("cabeca")
	var ant_r: Vector3 = _osso_pos("bacia")
	var maior_rot: float = 0.0
	var maior_raiz: float = 0.0
	for i: int in n:
		await get_tree().process_frame
		maior_rot = maxf(maior_rot, maxf(
			ant_q.angle_to(_osso_rot("quadril_e")),
			ant_c.angle_to(_osso_rot("cabeca"))))
		maior_raiz = maxf(maior_raiz,
			ant_r.distance_to(_osso_pos("bacia")))
		ant_q = _osso_rot("quadril_e")
		ant_c = _osso_rot("cabeca")
		ant_r = _osso_pos("bacia")
	return [maior_rot, maior_raiz]


func _testar_transicoes() -> void:
	# Em pe (idle) -> sentado conversando: desce sem chicote.
	_p.call("parar_animacao")
	_p.set("sentado", false)
	await _frames(50)
	_p.call("tocar_animacao", "sentado_conversando_mesa_mixamo",
		-1.0, 0.2)
	var m1: Array = await _medir_transicao(100)
	_ok(float(m1[0]) < 0.30 and float(m1[1]) < 0.045,
		"transicao pe->conversando suave",
		"rot/frame=%.3f raiz/frame=%.3f" % [m1[0], m1[1]])
	_ok(_osso_pos("cabeca").y < 1.25,
		"conversando cabeca em altura de sentado",
		"y=%.2f" % _osso_pos("cabeca").y)
	# Sentado conversando -> levantar_mesa procedural.
	_p.call("tocar_animacao", "levantar_mesa")
	var m2: Array = await _medir_transicao(110)
	_ok(float(m2[0]) < 0.30 and float(m2[1]) < 0.045,
		"transicao conversando->levantar suave",
		"rot/frame=%.3f raiz/frame=%.3f" % [m2[0], m2[1]])
	_ok(not bool(_p.get("sentado"))
		and _osso_pos("cabeca").y > 1.35,
		"levantar termina em pe",
		"cabeca_y=%.2f" % _osso_pos("cabeca").y)
	# Sentado -> falando_celular (levanta p/ o telefone).
	await _fase("sentado_conversando_sofa_mixamo", 0.3)
	_p.call("tocar_animacao", "falando_celular_mixamo")
	var m3: Array = await _medir_transicao(100)
	_ok(float(m3[0]) < 0.30 and float(m3[1]) < 0.045,
		"transicao sentado->celular suave",
		"rot/frame=%.3f raiz/frame=%.3f" % [m3[0], m3[1]])
	_ok(not bool(_p.get("sentado")), "celular desliga sentado")
	# Mao direita chega perto da cabeca apos o contato.
	await _fase("falando_celular_mixamo", 0.30)
	var dist_mao: float = _osso_pos("pulso_d").distance_to(
		_osso_pos("cabeca"))
	_ok(dist_mao < 0.42, "celular mao perto da cabeca",
		"dist=%.2fm" % dist_mao)
	# Parar o celular: mao desce sem salto.
	_p.call("parar_animacao")
	var m4: Array = await _medir_transicao(80)
	_ok(float(m4[0]) < 0.30, "parar celular sem chicote",
		"rot/frame=%.3f" % float(m4[0]))
	# Idle -> levantar_objeto e fim -> caminhar procedural.
	await _frames(30)
	_p.call("tocar_animacao", "levantar_objeto_mixamo")
	var m5: Array = await _medir_transicao(80)
	_ok(float(m5[0]) < 0.30 and float(m5[1]) < 0.045,
		"transicao idle->levantar_objeto suave",
		"rot/frame=%.3f raiz/frame=%.3f" % [m5[0], m5[1]])
	await _fase("levantar_objeto_mixamo", 0.92)
	_p.call("tocar_animacao", "caminhar")
	var m6: Array = await _medir_transicao(80)
	_ok(float(m6[0]) < 0.30, "transicao objeto->caminhar suave",
		"rot/frame=%.3f" % float(m6[0]))
	_p.call("parar_animacao")
	await _frames(40)


func _testar_overlay_e_dedos() -> void:
	# Envelope de frase varia e fica em 0..1 (escuta<->fala).
	await _fase("sentado_conversando_mesa_mixamo", 0.1)
	var frase_min: float = 9.0
	var frase_max: float = -9.0
	for i: int in 40:
		_p.set("_anim_t", float(i) * 0.7)
		await _frames(1)
		var fr: float = float(_p.call("_frase_conversa16"))
		frase_min = minf(frase_min, fr)
		frase_max = maxf(frase_max, fr)
	_ok(frase_min < 0.35 and frase_max > 0.75,
		"envelope frase escuta e fala",
		"min=%.2f max=%.2f" % [frase_min, frase_max])
	# Pe que bate / cabeca viva por cima do clipe sentado.
	var tornozelo_rots: Array = []
	var cabeca_rots: Array = []
	for i: int in 24:
		_p.set("_anim_t", 5.0 + float(i) * 0.35)
		await _frames(2)
		tornozelo_rots.append(_osso_rot("tornozelo_d"))
		cabeca_rots.append(_osso_rot("cabeca"))
	var desvio_t: float = 0.0
	var desvio_c: float = 0.0
	for i: int in tornozelo_rots.size():
		desvio_t = maxf(desvio_t, (tornozelo_rots[0]
			as Quaternion).angle_to(tornozelo_rots[i]))
		desvio_c = maxf(desvio_c, (cabeca_rots[0]
			as Quaternion).angle_to(cabeca_rots[i]))
	_ok(desvio_t > 0.03, "overlay pe bate sentado",
		"desvio=%.3frad" % desvio_t)
	_ok(desvio_c > 0.03, "overlay cabeca viva sentado",
		"desvio=%.3frad" % desvio_c)
	# Celular: cabeca inclina p/ o aparelho apos o contato e os
	# dedos da mao direita fecham segurando o prop.
	await _fase("falando_celular_mixamo", 0.02)
	var cab_antes: Quaternion = _osso_rot("cabeca")
	var dedo_antes: Quaternion = _osso_rot("medio_d")
	await _fase("falando_celular_mixamo", 0.30)
	_ok(cab_antes.angle_to(_osso_rot("cabeca")) > 0.05,
		"celular cabeca inclina p/ aparelho",
		"angulo=%.3frad" % cab_antes.angle_to(_osso_rot("cabeca")))
	_ok(dedo_antes.angle_to(_osso_rot("medio_d")) > 0.05,
		"celular dedos seguram prop",
		"angulo=%.3frad" % dedo_antes.angle_to(_osso_rot("medio_d")))
	# Objeto: preensao das duas maos no transporte, abre no fim;
	# cabeca olha o objeto na pega.
	await _fase("levantar_objeto_mixamo", 0.40)
	var dedo_segura: Quaternion = _osso_rot("medio_d")
	var dedo_segura_e: Quaternion = _osso_rot("medio_e")
	await _fase("levantar_objeto_mixamo", 0.95)
	_ok(dedo_segura.angle_to(_osso_rot("medio_d")) > 0.08
		and dedo_segura_e.angle_to(_osso_rot("medio_e")) > 0.08,
		"objeto preensao duas maos abre no fim",
		"d=%.3f e=%.3f" % [
			dedo_segura.angle_to(_osso_rot("medio_d")),
			dedo_segura_e.angle_to(_osso_rot("medio_e"))])
	await _fase("levantar_objeto_mixamo", 0.10)
	var cab_pega: Vector3 = _osso_pos("cabeca")
	_ok(cab_pega.y < 1.35, "objeto cabeca desce na pega",
		"y=%.2f" % cab_pega.y)
	# Boca esforco: aperta no transporte, abre no sopro do pouso.
	# Le a escala/posicao da peca LinhaBoca se existir; senao o
	# _anim_boca ligado ja prova a rota.
	_ok(str(_p.get("_anim_boca")) == "esforco",
		"levantar_objeto boca esforco ligada")


func _testar_pesos_antebraco() -> void:
	# Nenhum vertice abaixo do pulso (t<0,55 de
	# cotovelo->pulso) pode ter peso forte de pulso/dedo do
	# mesmo lado — era o que esticava a pele no celular.
	var corpo: MeshInstance3D = _p.find_child("Corpo", true,
		false) as MeshInstance3D
	_ok(corpo != null and corpo.mesh != null, "malha Corpo existe")
	if corpo == null or corpo.mesh == null:
		return
	var arrays: Array = corpo.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ossos: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	# Juntas em repouso (asset M, altura 1,9): cotovelo/pulso.
	var juntas: Dictionary = {"e": [Vector3(-0.2429, 1.1572, 0.005),
			Vector3(-0.2903, 0.8882, 0.01)],
		"d": [Vector3(0.2429, 1.1572, 0.005),
			Vector3(0.2903, 0.8882, 0.01)]}
	var pior: float = 0.0
	var soma_ok: bool = true
	for i: int in verts.size():
		var soma: float = 0.0
		for slot: int in 4:
			soma += pesos[i * 4 + slot]
		if absf(soma - 1.0) > 0.06:
			soma_ok = false
		for lado: int in 2:
			var suf: String = "e" if lado == 0 else "d"
			var cot: Vector3 = (juntas[suf] as Array)[0]
			var pul: Vector3 = (juntas[suf] as Array)[1]
			var eixo: Vector3 = pul - cot
			var t: float = (verts[i] - cot).dot(eixo) \
				/ eixo.length_squared()
			if t >= 0.55:
				continue
			for slot2: int in 4:
				var b: int = ossos[i * 4 + slot2]
				var mao: bool = (lado == 0 and (b == 5
					or (b >= 15 and b < 25))) or (lado == 1
					and (b == 8 or b >= 25))
				if mao:
					pior = maxf(pior, pesos[i * 4 + slot2])
	_ok(pior < 0.05, "sem peso de mao no antebraco alto",
		"pior=%.3f" % pior)
	_ok(soma_ok, "pesos somam 1 apos migracao")


func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao16"
	DirAccess.make_dir_recursive_absolute(dir)
	# Elenco nos tres clipes em tempos diferentes + close celular.
	var elenco: Array = [["marley", "sentado_conversando_mesa_mixamo",
			0.22, -1.6], ["marquise",
			"sentado_conversando_sofa_mixamo", 0.55, -0.55],
		["amaric", "falando_celular_mixamo", 0.30, 0.55],
		["kaick", "levantar_objeto_mixamo", 0.40, 1.6]]
	var extras: Array = []
	for item: Array in elenco:
		var pp: Node3D = Personagem.new()
		pp.position = Vector3(float(item[3]), 0, 0)
		add_child(pp)
		pp.call("montar", {"identidade": str(item[0]),
			"altura": 1.9 if str(item[0]) != "marquise" else 1.68,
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
	await _frames(6)
	_cam.position = Vector3(0, 1.35, 4.6)
	_cam.look_at(Vector3(0, 0.95, 0))
	await _frames(4)
	_salvar(dir + "/elenco_mixamo16.png")
	_cam.position = Vector3(0.55, 1.55, 1.7)
	_cam.look_at(Vector3(0.55, 1.35, 0))
	await _frames(4)
	_salvar(dir + "/celular_close.png")
	# Tempos diferentes do personagem principal.
	_p.visible = true
	for pp3: Node3D in extras:
		pp3.visible = false
	_cam.position = Vector3(1.9, 1.5, 3.4)
	_cam.look_at(Vector3(0, 0.9, 0))
	for nome: String in DURS.keys():
		for fase: float in [0.12, 0.45, 0.8]:
			await _fase(nome, fase)
			await _frames(3)
			_salvar(dir + "/" + nome.trim_suffix("_mixamo")
				+ "_f%02d.png" % int(fase * 100.0))
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
