extends Node3D
## QA Onda 14 animacao (24h): animacoes novas (canto de
## estudo/escritorio em casa: cadeira, luminaria,
## notebook, mouse, fone, caderno, livro, mochila,
## gaveta, calculadora, post-it, mapa, garrafa, pano),
## expressoes novas com postura, gestos do diretor,
## idle 87-92, assinatura 12 por personagem, marcha/
## escada por identidade e terreno, maos (digitar,
## luminaria, pagina), conversa/escuta/risada,
## transicao sem salto e rosto ancorado.
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao14.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao14.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D

const NOVAS: Array = [
	"sentar_cadeira_estudo", "levantar_cadeira_estudo",
	"girar_cadeira_estudo", "acender_luminaria_mesa",
	"apagar_luminaria_mesa", "ajustar_luminaria_mesa",
	"abrir_notebook_mesa", "fechar_notebook_mesa",
	"digitar_notebook_mesa", "usar_mouse_mesa",
	"clicar_mouse_mesa", "por_fone_ouvido_estudo",
	"tirar_fone_ouvido_estudo", "ajustar_fone_ouvido_estudo",
	"abrir_caderno_estudo", "virar_pagina_caderno_estudo",
	"anotar_caderno_estudo", "sublinhar_caderno_estudo",
	"apagar_borracha_caderno", "apontar_lapis_caderno",
	"guardar_lapis_estojo", "pegar_caneta_estojo",
	"abrir_livro_estudo_mesa", "ler_livro_estudo_mesa",
	"marcar_pagina_livro_estudo", "fechar_livro_estudo_mesa",
	"empilhar_livros_mesa", "pegar_mochila_cadeira_estudo",
	"guardar_caderno_mochila_estudo",
	"tirar_caderno_mochila_estudo",
	"fechar_ziper_mochila_estudo", "abrir_gaveta_mesa_estudo",
	"fechar_gaveta_mesa_estudo", "procurar_gaveta_mesa_estudo",
	"pegar_calculadora_gaveta", "usar_calculadora_mesa",
	"colar_postit_parede_estudo", "tirar_postit_parede_estudo",
	"apontar_mapa_parede_estudo", "seguir_rota_mapa_estudo",
	"pendurar_mapa_parede_estudo", "apoiar_queixo_estudo",
	"espreguicar_cadeira_estudo", "beber_agua_garrafa_estudo",
	"arrumar_mesa_estudo_pano"]
const EXPR_NOVAS: Array = [
	"foco_estudo", "interesse", "compreensao",
	"confusao_estudo", "esforco_mental", "alivio_estudo",
	"espanto_estudo", "determinacao_estudo"]
const GESTOS_DIRETOR: Array = [
	"vem_estudo", "senta_estudo", "olha_mapa", "traz_caderno",
	"acende_luminaria_gesto", "poe_fone_gesto",
	"mostra_notebook", "vem_mesa_estudo"]
const ELENCO: Array = ["marley", "amaric", "marquise", "josias",
	"kaick", "vizinha"]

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
		await _testar_anims()
		await _testar_expressoes()
		await _testar_gestos_diretor()
		await _testar_idle_novos()
		await _testar_assinatura()
		await _testar_marcha()
		await _testar_escada()
		await _testar_maos()
		await _testar_conversa()
		await _testar_transicao()
		await _testar_rosto()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO14 pass=%d fail=%d" % [_pass, _fail])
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
	plano.size = Vector2(30, 16)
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

func _osso_euler(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_pose_rotation(i).get_euler() if i >= 0 \
		else Vector3.ZERO

func _dedo(nome: String) -> float:
	var i: int = _esc.find_bone(nome)
	return absf(_esc.get_bone_pose_rotation(i).get_euler().z) \
		if i >= 0 else 0.0

func _reset() -> void:
	_p.call("parar_animacao")
	_p.set("velocidade_visual", 0.0)
	_p.set("velocidade_local", Vector2.ZERO)
	_p.set("inclinacao_terreno", Vector2.ZERO)
	_p.set("sentado", false)
	_p.set("falando", false)
	_p.set("rindo", false)
	_p.set("gesticulando", false)
	_p.set("explorando", false)
	_p.call("definir_expressao", "neutro", 1.0)
	_p.call("limpar_olhar")
	_p.position = Vector3.ZERO
	_p.rotation = Vector3.ZERO
	await _frames(35)

func _testar_anims() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in NOVAS:
		_ok(nome in disponiveis, "nova registrada " + nome)
		var tocou: bool = bool(_p.call("tocar_animacao", nome))
		var amostras: Dictionary = {"pulso_d": [], "pulso_e": [],
			"cabeca": [], "tornozelo_d": []}
		var dedo_max: float = 0.0
		for i: int in 170:
			await get_tree().process_frame
			if i % 8 == 0:
				for bn: String in amostras.keys():
					(amostras[bn] as Array).append(_osso_pos(bn))
			for dn: String in ["indicador_d", "medio_d",
					"indicador_e", "medio_e", "polegar_d"]:
				dedo_max = maxf(dedo_max, _dedo(dn))
		var var_max: float = 0.0
		for bn: String in amostras.keys():
			var lista: Array = amostras[bn]
			var lo: Vector3 = lista[0]
			var hi: Vector3 = lista[0]
			for a: Vector3 in lista:
				lo = lo.min(a)
				hi = hi.max(a)
			var_max = maxf(var_max, (hi - lo).length())
		_ok(tocou and var_max > 0.035, "nova move " + nome,
			"desvio=%.3fm" % var_max)
		_ok(dedo_max > 0.08, "nova dedos " + nome,
			"dedo=%.2frad" % dedo_max)
		await _reset()

func _testar_expressoes() -> void:
	var sob: Node3D = _p.find_child("SobrancelhaE", true, false)
	var boca: Node3D = _p.find_child("Boca", true, false)
	await _reset()
	var y0: float = sob.position.y
	var b0: Vector3 = boca.scale
	var cab0: float = _osso_euler("cabeca").x
	var tronco0: float = _osso_euler("tronco").x
	for nome: String in EXPR_NOVAS:
		var aceitou: bool = bool(_p.call("definir_expressao", nome, 1.0))
		await _frames(60)
		var dy: float = absf(sob.position.y - y0)
		var db: float = boca.scale.distance_to(b0)
		var dc: float = absf(_osso_euler("cabeca").x - cab0)
		var dt: float = absf(_osso_euler("tronco").x - tronco0)
		_ok(aceitou and (dy > 0.0008 or db > 0.03 or dc > 0.02),
			"expressao " + nome,
			"dy=%.4f dboca=%.3f dcab=%.3f" % [dy, db, dc])
		_ok(dt > 0.012 or dc > 0.035, "postura " + nome,
			"dtronco=%.3f dcab=%.3f" % [dt, dc])
		_p.call("definir_expressao", "neutro", 1.0)
		await _frames(45)

func _testar_gestos_diretor() -> void:
	_p.set("gestos_idle", false)
	for nome: String in GESTOS_DIRETOR:
		await _reset()
		var antes: Vector3 = _osso_pos("pulso_d")
		var cab_antes: Vector3 = _osso_pos("cabeca")
		_p.set("gesto_pedido", nome)
		var desvio: float = 0.0
		for i: int in 140:
			await get_tree().process_frame
			desvio = maxf(desvio, _osso_pos("pulso_d").distance_to(antes))
			desvio = maxf(desvio, _osso_pos("cabeca").distance_to(cab_antes))
		_ok(desvio > 0.03, "gesto diretor " + nome,
			"desvio=%.3fm" % desvio)
	_p.set("gestos_idle", true)

func _testar_idle_novos() -> void:
	_p.set("gestos_idle", true)
	for g: int in [87, 88, 89, 90, 91, 92]:
		await _reset()
		if g in [87, 89, 91]:
			_p.set("sentado", true)
			await _frames(70)
		var antes: Vector3 = _osso_pos("pulso_d")
		var cab_antes: Vector3 = _osso_pos("cabeca")
		var pe_antes: Vector3 = _osso_pos("tornozelo_d")
		_p.set("_gesto", g)
		_p.set("_gesto_t", 0.0)
		_p.set("_gesto_dur", 3.2)
		_p.set("_gesto_saindo", false)
		_p.set("_gesto_espelho", false)
		var desvio: float = 0.0
		for i: int in 150:
			await get_tree().process_frame
			desvio = maxf(desvio, _osso_pos("pulso_d").distance_to(antes))
			desvio = maxf(desvio, _osso_pos("cabeca").distance_to(cab_antes))
			desvio = maxf(desvio, _osso_pos("tornozelo_d").distance_to(pe_antes))
		_ok(desvio > 0.03, "idle novo %d" % g, "desvio=%.3fm" % desvio)
		_p.set("_gesto", 0)
		_p.set("_gesto_peso", 0.0)
		_p.set("sentado", false)

func _medir_idle(id: String) -> Dictionary:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": id, "altura": 1.75, "lod": "perto"})
	q.set("gestos_idle", false)
	q.set("_olhar_t", 999.0)
	q.set("_olhar_alvo", Vector2.ZERO)
	q.set("_olhar_atual", Vector2.ZERO)
	# Dispara o episodio-assinatura 3 logo no inicio e
	# silencia os episodios das ondas 3/4 p/ isolar a medida.
	q.set("_episodio3_t", 999.0)
	q.set("_episodio4_t", 999.0)
	q.set("_episodio5_t", 999.0)
	q.set("_episodio6_t", 999.0)
	q.set("_episodio7_t", 999.0)
	q.set("_episodio8_t", 999.0)
	q.set("_episodio9_t", 999.0)
	q.set("_episodio10_t", 999.0)
	q.set("_episodio11_t", 999.0)
	q.set("_episodio12_t", 999.0)
	q.set("_episodio13_t", 999.0)
	q.set("_episodio14_t", 0.01)
	var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
	var raiz_q: Node3D = q.find_child("CorpoMint", true, false)
	var i_cab: int = esc_q.find_bone("cabeca")
	var i_tronco: int = esc_q.find_bone("tronco")
	var i_pulso: int = esc_q.find_bone("pulso_d")
	var i_pulso_e: int = esc_q.find_bone("pulso_e")
	var tronco_max: float = -9.0
	var raiz_lo: float = 9.0
	var raiz_hi: float = -9.0
	var pulso_y_max: float = -9.0
	var pulso_e_y_max: float = -9.0
	var pulso_x_var_lo: float = 9.0
	var pulso_x_var_hi: float = -9.0
	for i: int in 540:
		await get_tree().process_frame
		if i < 30:
			continue
		tronco_max = maxf(tronco_max,
			esc_q.get_bone_pose_rotation(i_tronco).get_euler().x)
		raiz_lo = minf(raiz_lo, raiz_q.position.y)
		raiz_hi = maxf(raiz_hi, raiz_q.position.y)
		pulso_y_max = maxf(pulso_y_max,
			esc_q.get_bone_global_pose(i_pulso).origin.y)
		pulso_e_y_max = maxf(pulso_e_y_max,
			esc_q.get_bone_global_pose(i_pulso_e).origin.y)
		var px: float = esc_q.get_bone_global_pose(i_pulso).origin.x
		pulso_x_var_lo = minf(pulso_x_var_lo, px)
		pulso_x_var_hi = maxf(pulso_x_var_hi, px)
	var out: Dictionary = {"tronco_max": tronco_max,
		"raiz_var": raiz_hi - raiz_lo,
		"pulso_y": pulso_y_max, "pulso_e_y": pulso_e_y_max,
		"pulso_x_var": pulso_x_var_hi - pulso_x_var_lo,
		"cabeca": esc_q.get_bone_pose_rotation(i_cab).get_euler().x}
	q.queue_free()
	await _frames(3)
	return out

func _testar_assinatura() -> void:
	var m: Dictionary = {}
	for id: String in ELENCO:
		m[id] = await _medir_idle(id)
		print("assinatura12 idle ", id, " ", m[id])
	# Marley aponta a rota no mapa: tronco avanca bem
	# mais que o Josias apoiado na mesa.
	_ok(float(m["marley"]["tronco_max"])
			> float(m["josias"]["tronco_max"]) + 0.05,
		"idle12 tronco marley>josias",
		"marley=%.3f josias=%.3f" % [m["marley"]["tronco_max"],
			m["josias"]["tronco_max"]])
	# Vizinha pendura o mapa: pulso direito sobe mais
	# que o do Amaric lendo o caderno.
	_ok(float(m["vizinha"]["pulso_y"])
			> float(m["amaric"]["pulso_y"]) + 0.03,
		"idle12 mapa vizinha>amaric caderno",
		"vizinha=%.3f amaric=%.3f" % [m["vizinha"]["pulso_y"],
			m["amaric"]["pulso_y"]])
	# Kaick poe o fone e quica: raiz varia mais que o Amaric.
	_ok(float(m["kaick"]["raiz_var"])
			> float(m["amaric"]["raiz_var"]) + 0.008,
		"idle12 raiz kaick>amaric",
		"kaick=%.3f amaric=%.3f" % [m["kaick"]["raiz_var"],
			m["amaric"]["raiz_var"]])
	_ok(float(m["kaick"]["pulso_x_var"])
			> float(m["amaric"]["pulso_x_var"]) + 0.02,
		"idle12 pulso kaick>amaric",
		"kaick=%.3f amaric=%.3f" % [m["kaick"]["pulso_x_var"],
			m["amaric"]["pulso_x_var"]])

func _medir_marcha(id: String) -> float:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": id, "altura": 1.75, "lod": "perto"})
	q.set("gestos_idle", false)
	q.set("velocidade_visual", 1.4)
	var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
	var i_pulso: int = esc_q.find_bone("pulso_d")
	var z_lo: float = 9.0
	var z_hi: float = -9.0
	for i: int in 360:
		await get_tree().process_frame
		if i < 90:
			continue
		var pz: float = esc_q.get_bone_global_pose(i_pulso).origin.z
		z_lo = minf(z_lo, pz)
		z_hi = maxf(z_hi, pz)
	q.queue_free()
	await _frames(3)
	return z_hi - z_lo

func _testar_marcha() -> void:
	var kaick: float = await _medir_marcha("kaick")
	var josias: float = await _medir_marcha("josias")
	var amaric: float = await _medir_marcha("amaric")
	print("marcha pulso_d z var kaick=%.3f josias=%.3f amaric=%.3f"
		% [kaick, josias, amaric])
	_ok(kaick > josias + 0.03, "marcha braco kaick>josias",
		"kaick=%.3f josias=%.3f" % [kaick, josias])
	_ok(kaick > amaric + 0.02, "marcha braco kaick>amaric",
		"kaick=%.3f amaric=%.3f" % [kaick, amaric])

func _medir_escada(incl: float) -> Dictionary:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": "marley", "altura": 1.9,
		"lod": "perto"})
	q.set("gestos_idle", false)
	q.set("velocidade_visual", 1.0)
	q.set("inclinacao_terreno", Vector2(incl, 0.0))
	var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
	var i_e: int = esc_q.find_bone("pulso_e")
	var i_d: int = esc_q.find_bone("pulso_d")
	var i_cab: int = esc_q.find_bone("cabeca")
	var abertura: float = 0.0
	var cab_max: float = -9.0
	for i: int in 360:
		await get_tree().process_frame
		if i < 90:
			continue
		var pe: Vector3 = esc_q.get_bone_global_pose(i_e).origin
		var pd: Vector3 = esc_q.get_bone_global_pose(i_d).origin
		abertura = maxf(abertura, absf(pd.x - pe.x))
		cab_max = maxf(cab_max,
			esc_q.get_bone_pose_rotation(i_cab).get_euler().x)
	q.queue_free()
	await _frames(3)
	return {"abertura": abertura, "cabeca": cab_max}

func _testar_escada() -> void:
	var plano: Dictionary = await _medir_escada(0.0)
	var descendo: Dictionary = await _medir_escada(-0.40)
	var subindo: Dictionary = await _medir_escada(0.40)
	print("escada abertura plano=%.3f descendo=%.3f subindo=%.3f cabeca desc=%.3f plano=%.3f"
		% [plano["abertura"], descendo["abertura"],
			subindo["abertura"], descendo["cabeca"], plano["cabeca"]])
	_ok(float(descendo["abertura"]) > float(plano["abertura"]) + 0.04,
		"escada descendo bracos equilibrio",
		"desc=%.3f plano=%.3f" % [descendo["abertura"],
			plano["abertura"]])
	_ok(float(descendo["cabeca"]) > float(plano["cabeca"]) + 0.05,
		"escada descendo olhar no degrau",
		"desc=%.3f plano=%.3f" % [descendo["cabeca"],
			plano["cabeca"]])
	_ok(float(subindo["abertura"]) > float(plano["abertura"]) + 0.02,
		"escada subindo mao procura apoio",
		"sobe=%.3f plano=%.3f" % [subindo["abertura"],
			plano["abertura"]])

func _testar_maos() -> void:
	# Digitar: dedos alternam entre as maos.
	await _reset()
	_p.call("tocar_animacao", "digitar_notebook_mesa")
	var dif_lo: float = 9.0
	var dif_hi: float = -9.0
	for i: int in 220:
		await get_tree().process_frame
		var dif: float = _dedo("indicador_d") - _dedo("indicador_e")
		dif_lo = minf(dif_lo, dif)
		dif_hi = maxf(dif_hi, dif)
	print("digitar dif dedos var=%.3f" % (dif_hi - dif_lo))
	_ok(dif_hi - dif_lo > 0.05, "digitar dedos alternam",
		"var=%.3f" % (dif_hi - dif_lo))
	# Acender luminaria: pinca da direita segura e aperta.
	await _reset()
	_p.call("tocar_animacao", "acender_luminaria_mesa")
	dif_lo = 9.0
	dif_hi = -9.0
	for i: int in 240:
		await get_tree().process_frame
		var dif2: float = _dedo("indicador_d") - _dedo("mindinho_d")
		dif_lo = minf(dif_lo, dif2)
		dif_hi = maxf(dif_hi, dif2)
	print("luminaria dif dedos var=%.3f" % (dif_hi - dif_lo))
	_ok(dif_hi - dif_lo > 0.05, "luminaria dedos sequencia",
		"var=%.3f" % (dif_hi - dif_lo))
	# Virar pagina: pinca esfrega a folha.
	await _reset()
	_p.call("tocar_animacao", "virar_pagina_caderno_estudo")
	var ind_lo: float = 9.0
	var ind_hi: float = -9.0
	for i: int in 200:
		await get_tree().process_frame
		var ind: float = _dedo("indicador_d")
		ind_lo = minf(ind_lo, ind)
		ind_hi = maxf(ind_hi, ind)
	print("pagina indicador var=%.3f" % (ind_hi - ind_lo))
	_ok(ind_hi - ind_lo > 0.04, "pagina pinca esfrega",
		"var=%.3f" % (ind_hi - ind_lo))
	# Procurar na gaveta: raiz desce e joelho dobra.
	await _reset()
	var raiz0: float = (_p.find_child("CorpoMint", true, false)
		as Node3D).position.y
	_p.call("tocar_animacao", "procurar_gaveta_mesa_estudo")
	var raiz_min: float = raiz0
	var joelho_max: float = 0.0
	for i: int in 200:
		await get_tree().process_frame
		raiz_min = minf(raiz_min, (_p.find_child("CorpoMint",
			true, false) as Node3D).position.y)
		joelho_max = maxf(joelho_max, _osso_euler("joelho_e").x)
	print("gaveta raiz_min=%.3f joelho=%.2f" % [raiz_min, joelho_max])
	_ok(raiz_min < raiz0 - 0.05 and joelho_max > 0.28,
		"procurar gaveta peso no corpo",
		"raiz=%.3f joelho=%.2f" % [raiz_min, joelho_max])
	# Sentar cadeira de estudo liga; levantar desliga.
	await _reset()
	_p.call("tocar_animacao", "sentar_cadeira_estudo")
	await _frames(200)
	_ok(bool(_p.get("sentado")), "sentar cadeira estudo liga sentado")
	_p.call("tocar_animacao", "levantar_cadeira_estudo")
	await _frames(30)
	_ok(not bool(_p.get("sentado")), "levantar cadeira estudo desliga sentado")
	# Seguir rota no mapa: pulso varia de verdade.
	await _reset()
	_p.call("tocar_animacao", "seguir_rota_mapa_estudo")
	var x_lo: float = 9.0
	var x_hi: float = -9.0
	for i: int in 240:
		await get_tree().process_frame
		var px: float = _osso_pos("pulso_d").z
		x_lo = minf(x_lo, px)
		x_hi = maxf(x_hi, px)
	print("rota pulso z var=%.3f" % (x_hi - x_lo))
	_ok(x_hi - x_lo > 0.08, "seguir rota varia",
		"var=%.3f" % (x_hi - x_lo))

func _testar_conversa() -> void:
	await _reset()
	_p.set("falando", true)
	_p.set("gesticulando", true)
	var posicoes: Dictionary = {}
	var pulso_ini: Vector3 = _osso_pos("pulso_d")
	var desvio: float = 0.0
	for i: int in 480:
		await get_tree().process_frame
		if i % 6 == 0:
			var p: Vector3 = _osso_pos("pulso_d")
			posicoes["%d,%d,%d" % [int(p.x * 14), int(p.y * 14),
				int(p.z * 14)]] = true
			desvio = maxf(desvio, p.distance_to(pulso_ini))
	_ok(desvio > 0.10 and posicoes.size() >= 10,
		"conversa gestos variados",
		"desvio=%.3f posicoes=%d" % [desvio, posicoes.size()])
	_p.set("falando", false)
	_p.set("gesticulando", false)
	# Escuta: mao na testa em episodio (cabeca rola).
	await _reset()
	_p.call("olhar_para", Vector3(0, 1.6, 2.0))
	_p.set("_escuta6_t", 999.0)
	_p.set("_escuta7_t", 999.0)
	_p.set("_escuta8_t", 999.0)
	_p.set("_escuta9_t", 999.0)
	_p.set("_escuta10_t", 999.0)
	_p.set("_escuta11_t", 999.0)
	_p.set("_escuta12_t", 999.0)
	_p.set("_escuta13_t", 999.0)
	_p.set("_escuta14_t", 0.01)
	var roll_max: float = 0.0
	for i: int in 420:
		await get_tree().process_frame
		roll_max = maxf(roll_max, absf(_osso_euler("cabeca").z))
	print("escuta tronco roll_max=%.3f" % roll_max)
	_ok(roll_max > 0.06, "escuta mao na testa",
		"roll=%.3f" % roll_max)
	_p.call("limpar_olhar")
	# Risada: ombros tremem em rajadas.
	await _reset()
	_p.set("rindo", true)
	var omb_lo: float = 9.0
	var omb_hi: float = -9.0
	for i: int in 300:
		await get_tree().process_frame
		if i < 40:
			continue
		var oy: float = _osso_pos("pulso_e").y
		omb_lo = minf(omb_lo, oy)
		omb_hi = maxf(omb_hi, oy)
	_ok(omb_hi - omb_lo > 0.03, "risada ombros rajada",
		"var=%.3f" % (omb_hi - omb_lo))
	_p.set("rindo", false)

func _testar_transicao() -> void:
	var pares: Array = [["sentar_cadeira_estudo", "levantar_cadeira_estudo"],
		["abrir_notebook_mesa", "fechar_notebook_mesa"],
		["acender_luminaria_mesa", "apagar_luminaria_mesa"],
		["por_fone_ouvido_estudo", "tirar_fone_ouvido_estudo"],
		["abrir_caderno_estudo", "fechar_livro_estudo_mesa"],
		["abrir_gaveta_mesa_estudo", "fechar_gaveta_mesa_estudo"]]
	for par: Array in pares:
		await _reset()
		_p.call("tocar_animacao", par[0])
		await _frames(100)
		_p.call("tocar_animacao", par[1])
		var ant: Dictionary = {}
		for jn: String in ["ombro_d", "ombro_e", "quadril_e",
				"tronco", "cabeca", "cotovelo_d", "pulso_d"]:
			ant[jn] = _esc.get_bone_pose_rotation(_esc.find_bone(jn))
		var salto: float = 0.0
		var salto_cab: float = 0.0
		for i: int in 120:
			await get_tree().process_frame
			for jn: String in ant.keys():
				var atual: Quaternion = _esc.get_bone_pose_rotation(
					_esc.find_bone(jn))
				var ang: float = (ant[jn] as Quaternion).angle_to(atual)
				salto = maxf(salto, ang)
				if jn == "cabeca":
					salto_cab = maxf(salto_cab, ang)
				ant[jn] = atual
		_ok(salto < 0.30, "transicao %s->%s" % [par[0], par[1]],
			"salto_max=%.3frad/frame" % salto)
		_ok(salto_cab < 0.22, "transicao cabeca suave %s->%s"
			% [par[0], par[1]], "salto_cab=%.3f" % salto_cab)

func _peca(q: Node3D, nome: String) -> Node3D:
	return q.find_child(nome, true, false) as Node3D

func _testar_rosto() -> void:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": "kaick", "altura": 1.75,
		"lod": "perto"})
	await _frames(10)
	var aro: Node3D = _peca(q, "OculosAro1")
	var ponte: Node3D = _peca(q, "OculosPonte")
	var haste: Node3D = _peca(q, "OculosHaste1")
	if aro != null and ponte != null and haste != null:
		var dz: float = absf(ponte.position.z - aro.position.z)
		print("oculos ponte dz=%.4f haste x=%.4f z=%.4f"
			% [dz, haste.position.x, haste.position.z])
		_ok(dz < 0.004, "oculos ponte alinhada aro", "dz=%.4f" % dz)
		_ok(absf(haste.position.x) < 0.073,
			"oculos haste junto a cabeca",
			"x=%.4f" % haste.position.x)
	else:
		_ok(false, "oculos pecas existem")
	var fio: Node3D = _peca(q, "Fio1")
	var labio: Node3D = _peca(q, "LabioSuperior")
	var palpebra: Node3D = _peca(q, "Palpebra")
	if fio != null:
		print("sobrancelha fio z=%.4f escala_z=%.3f"
			% [fio.position.z, fio.scale.z])
		_ok(fio.position.z < -0.0095 and fio.scale.z < 0.09,
			"sobrancelha colada", "z=%.4f" % fio.position.z)
	if labio != null:
		print("labio superior z=%.4f" % labio.position.z)
		_ok(labio.position.z < -0.0115, "labio colado",
			"z=%.4f" % labio.position.z)
	if palpebra != null:
		print("palpebra z=%.4f" % palpebra.position.z)
		_ok(palpebra.position.z < 0.0085, "palpebra colada",
			"z=%.4f" % palpebra.position.z)
	var pupila: Node3D = _peca(q, "PupilaD")
	if pupila != null:
		print("pupila z=%.4f escala_z=%.3f"
			% [pupila.position.z, pupila.scale.z])
		_ok(pupila.position.z < 0.0065 and pupila.scale.z < 0.34,
			"pupila ancorada", "z=%.4f" % pupila.position.z)
	var lente: Node3D = _peca(q, "OculosLente1")
	if lente != null:
		print("lente escala_z=%.3f" % lente.scale.z)
		_ok(lente.scale.z < 0.065, "lente achatada",
			"escala_z=%.3f" % lente.scale.z)
	var costeleta: Node3D = _peca(q, "CosteletaD")
	if costeleta != null:
		print("costeleta x=%.4f z=%.4f"
			% [costeleta.position.x, costeleta.position.z])
		_ok(absf(costeleta.position.x) < 0.066,
			"costeleta junto a cabeca",
			"x=%.4f" % costeleta.position.x)
	q.queue_free()
	await _frames(3)
	var r: Node3D = Personagem.new()
	r.position = Vector3(4, 0, 0)
	add_child(r)
	r.call("montar", {"identidade": "marquise", "altura": 1.68,
		"lod": "perto"})
	await _frames(10)
	var x_max: float = 0.0
	for lado_c: int in 2:
		for j: int in 3:
			var mecha: Node3D = _peca(r, "CabeloLado%d_%d" % [lado_c, j])
			if mecha != null:
				x_max = maxf(x_max, absf(mecha.position.x))
	print("marquise cabelo lado x_max=%.4f" % x_max)
	_ok(x_max > 0.05 and x_max < 0.080,
		"cabelo comprido lateral ancorado", "x_max=%.4f" % x_max)
	r.queue_free()
	await _frames(3)

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao14"
	DirAccess.make_dir_recursive_absolute(dir)
	var elenco: Array = []
	for idx: int in ELENCO.size():
		var q: Node3D = Personagem.new()
		q.position = Vector3(-2.5 + float(idx) * 1.0, 0, 0)
		add_child(q)
		q.call("montar", {"identidade": ELENCO[idx],
			"altura": 1.75, "lod": "perto"})
		elenco.append(q)
	await _frames(40)
	_cam.position = Vector3(0.4, 1.62, 3.4)
	_cam.look_at(Vector3(0, 1.45, 0))
	await _salvar(dir, "elenco_frente")
	for q: Node3D in elenco:
		q.rotation.y = PI * 0.5
	await _frames(40)
	_cam.position = Vector3(0.4, 1.62, 3.4)
	_cam.look_at(Vector3(0, 1.45, 0))
	await _salvar(dir, "elenco_perfil")
	for q: Node3D in elenco:
		q.queue_free()
	for nome: String in EXPR_NOVAS:
		await _reset()
		_p.call("definir_expressao", nome, 1.0)
		await _frames(55)
		_cam.position = Vector3(0.06, 1.78, 0.58)
		_cam.look_at(Vector3(0, 1.72, 0.02))
		await _salvar(dir, "expr_" + nome)
	for nome: String in ["digitar_notebook_mesa",
			"sentar_cadeira_estudo", "procurar_gaveta_mesa_estudo",
			"apoiar_queixo_estudo", "seguir_rota_mapa_estudo",
			"anotar_caderno_estudo", "pendurar_mapa_parede_estudo"]:
		await _reset()
		_p.call("tocar_animacao", nome)
		for t: int in 2:
			await _frames(30)
			_cam.position = Vector3(0.85, 1.55, 2.0)
			_cam.look_at(Vector3(0, 1.05, 0))
			await _salvar(dir, "%s_t%d" % [nome, t])

func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
