extends Node
## QA Onda 16 (24h) — encenacao Mixamo nova no diretor:
## sentado conversando mesa/sofa (falante, troca para), sentar/
## levantar cadeira da janta, falando no celular (gesto da fala
## + ambiente Marquise), Kaick juntando/levantando suprimento,
## parar de andar e virar a esquerda andando; guardas perf
## (camera yaw, HUD saude/contam/arma, otimizacao portal/
## interior/pausa, audio voz/duck, visual qualidade).
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas16.tscn

const Audio := preload("res://scripts/audio_sintetico.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Visual := preload("res://scripts/visual.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func _anim(corpo: Node) -> String:
	return String(corpo.get("animacao_atual")) if corpo != null else "?"


func _livre(corpo: Node) -> void:
	if corpo.has_method("parar_animacao"):
		corpo.parar_animacao()
	corpo.set("animacao_atual", "")
	corpo.set("_anim_saindo", false)


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas16")

	# --- Perf: visual/audio/otimizacao assentados ---
	Visual.aplicar_qualidade(2)
	var vis0: int = int(Visual.estado_cache().get(
		"qualidade_escritas", -1))
	for i_vis: int in 10:
		Visual.aplicar_qualidade(2)
	ok(int(Visual.estado_cache().get("qualidade_escritas", -2))
		== vis0 and vis0 > 0,
		"perf: visual qualidade assentada nao revarre")
	Visual.aplicar_qualidade(1)
	var voz: Node = Audio.criar_voz_dialogo()
	add_child(voz)
	voz.call("definir_qualidade", 0)
	var voz0: int = int(voz.get("escritas_qualidade_voz"))
	for i_voz: int in 10:
		voz.call("definir_qualidade", 0)
	ok(int(voz.get("escritas_qualidade_voz")) == voz0,
		"perf: voz qualidade assentada nao reaplica")
	voz.queue_free()
	var duck: Node = Audio.criar_duck_prioridades()
	add_child(duck)
	duck.call("registrar", "ambiente", 1)
	duck.call("definir_ativo", "ambiente", true)
	var duck0: int = int(duck.get("escritas_ativo_duck"))
	for i_duck: int in 10:
		duck.call("definir_ativo", "ambiente", true)
	ok(int(duck.get("escritas_ativo_duck")) == duck0,
		"perf: duck ativo assentado nao acorda")
	duck.queue_free()
	var otim: Node = Otimizacao.new()
	add_child(otim)
	otim.call("registrar_portal", "sala", "cozinha",
		Vector3.ZERO, true)
	otim.call("definir_portal_aberto", "sala", "cozinha", false)
	var otim0: int = int(otim.get("escritas_otim"))
	for i_portal: int in 10:
		otim.call("definir_portal_aberto", "sala", "cozinha",
			false)
	ok(int(otim.get("escritas_otim")) == otim0,
		"perf: portal assentado nao revarre")
	var caixa: AABB = AABB(Vector3(-5, 0, -15.5),
		Vector3(10, 4, 9))
	otim.call("registrar_interior", caixa)
	var otim1: int = int(otim.get("escritas_otim"))
	for i_int: int in 10:
		otim.call("registrar_interior", caixa)
	ok(int(otim.get("escritas_otim")) == otim1,
		"perf: interior duplicado nao revarre")
	otim.call("pausar_preaquecimento", true)
	var otim2: int = int(otim.get("escritas_otim"))
	for i_pausa: int in 10:
		otim.call("pausar_preaquecimento", true)
	ok(int(otim.get("escritas_otim")) == otim2,
		"perf: pausa preaquecimento assentada")
	otim.queue_free()

	# --- Gameplay de verdade ---
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var marley: Node3D = gp.get("_marley")
	marley.set_physics_process(false)
	var corpo: Node = gp.get("_corpo_marley")
	var atores: Dictionary = gp.get("_atores")
	var amaric: Node = atores["amaric"]
	var josias: Node = atores["josias"]
	var marquise: Node = atores["marquise"]

	# Clipes novos existem no corpo (JSON Mixamo fundido).
	for clipe: String in ["sentado_conversando_mesa_mixamo",
			"sentado_conversando_sofa_mixamo",
			"falando_celular_mixamo",
			"sentar_cadeira_mixamo",
			"levantar_cadeira_mixamo",
			"parar_andar_mixamo",
			"virar_esquerda_andando_mixamo",
			"juntar_objetos_mixamo",
			"levantar_objeto_mixamo"]:
		var info: Dictionary = corpo.info_animacao(clipe)
		ok(float(info.get("dur", 0.0)) > 0.0,
			"clipe: %s dur %.2f" % [clipe,
				float(info.get("dur", 0.0))])

	# Falante sentado a mesa conversa Mixamo; troca de
	# falante para o anterior e o novo assume.
	gp.call("_sentar_ator", "amaric", true, "mesa")
	gp.call("_sentar_ator", "josias", true, "mesa")
	gp.call("_sentar_ator", "marquise", false)
	_livre(amaric)
	_livre(josias)
	_livre(marquise)
	_livre(corpo)
	corpo.set("sentado", false)
	gp.call("_atualizar_falante",
		"AMARIC: E ai, como foi o dia?", "")
	ok(_anim(amaric) == "sentado_conversando_mesa_mixamo",
		"janta: Amaric conversando mesa (%s)" % _anim(amaric))
	gp.call("_atualizar_falante",
		"JOSIAS: Esse menino era o primeiro a sentar.", "")
	ok(_anim(josias) == "sentado_conversando_mesa_mixamo",
		"janta: Josias conversando mesa (%s)" % _anim(josias))
	ok(_anim(amaric) != "sentado_conversando_mesa_mixamo",
		"janta: Amaric ouvinte para de conversar (%s)"
		% _anim(amaric))
	# Intervalo: ninguem conversa no silencio.
	gp.call("_atualizar_falante", "", "")
	ok(_anim(josias) != "sentado_conversando_mesa_mixamo",
		"intervalo: conversa para (%s)" % _anim(josias))

	# Falante no sofa conversa com a variante do sofa.
	gp.call("_sentar_ator", "marley", true, "sofa")
	_livre(corpo)
	gp.call("_atualizar_falante", "MARLEY: Ja vou!", "")
	ok(_anim(corpo) == "sentado_conversando_sofa_mixamo",
		"sofa: Marley conversando sofa (%s)" % _anim(corpo))
	# Comer em curso nao e pisado pela conversa.
	gp.call("_animacao", "marley", "comer")
	gp.call("_atualizar_falante", "MARLEY: Quero mais.", "")
	ok(_anim(corpo) == "comer_colher",
		"sofa: comer nao pisado (%s)" % _anim(corpo))
	# Anim explicita do roteiro nao e pisada.
	_livre(corpo)
	gp.call("_atualizar_falante", "MARLEY: Pera ai.",
		"anim:marley:digitar")
	ok(_anim(corpo) != "sentado_conversando_sofa_mixamo",
		"sofa: anim explicita manda (%s)" % _anim(corpo))
	gp.call("_sentar_ator", "marley", false)

	# Sentar/levantar cadeira da janta (acoes do diretor).
	_livre(corpo)
	gp.call("_acao_prologo", "anim_marley_sentar_mesa")
	ok(_anim(corpo) == "sentar_cadeira_mixamo",
		"janta: Marley senta cadeira Mixamo (%s)"
		% _anim(corpo))
	_livre(marquise)
	gp.call("_acao_prologo", "marquise_sentar")
	ok(_anim(marquise) == "sentar_cadeira_mixamo",
		"janta: Marquise senta cadeira (%s)" % _anim(marquise))
	ok(String(gp.call("_contexto_assento", "marquise"))
		== "mesa", "janta: contexto Marquise mesa")
	_livre(marquise)
	gp.call("_acao_prologo", "marquise_levantar")
	ok(_anim(marquise) == "levantar_cadeira_mixamo",
		"janta: Marquise levanta cadeira (%s)"
		% _anim(marquise))
	ok(not (gp.get("_assento_contexto") as Dictionary).has(
		"marquise"), "janta: contexto limpa ao levantar")

	# Celular: gesto da fala + falante em pe + carregar intacto.
	ok(String(gp.call("_gesto_da_fala",
		"MARQUISE: Me liga quando chegar."))
		== "falar_celular_gesto",
		"celular: gesto me liga")
	ok(String(gp.call("_gesto_da_fala",
		"MARQUISE: Poe o celular pra carregar."))
		== "poe_celular_carregar",
		"celular: carregar nao vira ligacao")
	marquise.set("sentado", false)
	_livre(marquise)
	_livre(amaric)
	_livre(josias)
	_livre(corpo)
	corpo.set("sentado", false)
	gp.call("_atualizar_falante",
		"MARQUISE: To falando no celular agora.", "")
	ok(_anim(marquise) == "falando_celular_mixamo",
		"celular: falante em pe Mixamo (%s)" % _anim(marquise))

	# Celular ambiente: Marquise na exploracao pre-janta,
	# Marley longe.
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_celular_ambiente_t", 0.0)
	marley.global_position = Vector3(-3.0, 0.0, -8.0)
	marley.velocity = Vector3.ZERO
	(atores["marquise"] as Node3D).global_position = \
		Vector3(2.0, 0.0, -13.0)
	(atores["marquise"] as Node3D).visible = true
	marquise.set("sentado", false)
	_livre(marquise)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(marquise) == "falando_celular_mixamo",
		"celular: ambiente Marquise exploracao (%s)"
		% _anim(marquise))
	gp.set("_explorando_casa", false)

	# --- Kaick Mixamo (suprimentos) ---
	var kaick: Node3D = gp.get("_kaick")
	var cap: RefCounted = load(
		"res://scripts/capitulo1.gd").new()
	cap.call("iniciar", {})
	cap.call("forcar_estado_kaick", 3)  # SEGUINDO
	gp.set("_capitulo1", cap)
	gp.set("_etapa", 14)  # SUPRIMENTOS
	gp.set("_em_cutscene", false)
	gp.set("_kaick_ativo", true)
	kaick.visible = true
	kaick.global_position = Vector3(57.4, 0.0, 38.3)
	kaick.rotation.y = 1.57
	marley.global_position = Vector3(60.0, 0.0, 38.3)
	marley.velocity = Vector3.ZERO
	gp.set("_marley_parado_t", 3.0)
	gp.set("_kaick_vel", Vector3.ZERO)
	gp.set("_kaick_juntar_cd", 0.0)
	gp.set("_kaick_juntar_vezes", 0)
	_livre(kaick)
	gp.call("_atualizar_kaick", 0.016, marley.global_position)
	ok(String(gp.get("_kaick_modo")) == "explorando",
		"kaick: modo explorando (%s)"
		% String(gp.get("_kaick_modo")))
	ok(_anim(kaick) == "juntar_objetos_mixamo",
		"kaick: junta objetos na caixa (%s)" % _anim(kaick))
	# Proxima chegada: levanta o objeto pesado.
	_livre(kaick)
	gp.set("_kaick_juntar_cd", 0.0)
	gp.set("_kaick_vel", Vector3.ZERO)
	kaick.global_position = Vector3(57.4, 0.0, 38.3)
	gp.call("_atualizar_kaick", 0.016, marley.global_position)
	ok(_anim(kaick) == "levantar_objeto_mixamo",
		"kaick: levanta objeto (%s)" % _anim(kaick))
	# Marley perto: para de andar com o clipe de freio.
	_livre(kaick)
	gp.set("_kaick_modo_anterior", "seguindo")
	gp.set("_kaick_vel_anterior", 1.5)
	gp.set("_kaick_vel", Vector3.ZERO)
	marley.global_position = kaick.global_position \
		+ Vector3(1.0, 0.0, 0.0)
	gp.call("_atualizar_kaick", 0.016, marley.global_position)
	ok(_anim(kaick) == "parar_andar_mixamo",
		"kaick: parar andar no slot (%s)" % _anim(kaick))
	# Virar a esquerda andando: clipe + giro do perfil no no.
	_livre(kaick)
	gp.set("_kaick_modo", "seguindo")
	gp.set("_kaick_virar_cd", 0.0)
	gp.set("_kaick_virar_t", -1.0)
	kaick.global_position = Vector3(62.0, 0.0, 42.0)
	kaick.rotation.y = 0.0
	gp.set("_kaick_vel", Vector3(0.0, 0.0, 1.2))
	var alvo_virar: Vector3 = kaick.global_position \
		+ Vector3(sin(-1.0), 0.0, cos(-1.0)) * 5.0
	gp.call("_kaick_mover", 0.016,
		Vector3(50.0, 0.0, 42.0), alvo_virar, 1.6, 0.34,
		alvo_virar)
	ok(_anim(kaick) == "virar_esquerda_andando_mixamo",
		"kaick: virar esquerda andando (%s)" % _anim(kaick))
	for i_virar: int in 14:
		gp.call("_kaick_mover", 0.1,
			Vector3(50.0, 0.0, 42.0), alvo_virar, 1.6,
			0.34, alvo_virar)
	ok(kaick.rotation.y < -0.5,
		"kaick: giro esquerda aplicado (%.2f rad)"
		% kaick.rotation.y)
	ok(float(gp.get("_kaick_virar_t")) < 0.0,
		"kaick: virar termina e solta o yaw")

	# --- Perf: camera yaw + HUD status ---
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_yaw", 1.25)
		var yaw0: int = int(rig.get("escritas_yaw_cam"))
		for i_yaw: int in 10:
			rig.call("definir_yaw", 1.25)
		ok(int(rig.get("escritas_yaw_cam")) == yaw0,
			"perf: camera yaw assentado nao reescreve")
	else:
		ok(false, "perf: rig presente")
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_saude", 0.62, "machucado")
		var hud0: int = int(hud.get("escritas_hud"))
		for i_hud: int in 10:
			hud.call("definir_saude", 0.62, "machucado")
		ok(int(hud.get("escritas_hud")) == hud0,
			"perf: HUD saude assentada nao reescreve")
		hud.call("definir_contaminacao", 0.4, "exposto")
		var hud1: int = int(hud.get("escritas_hud"))
		for i_hud2: int in 10:
			hud.call("definir_contaminacao", 0.4, "exposto")
		ok(int(hud.get("escritas_hud")) == hud1,
			"perf: HUD contaminacao assentada")
		hud.call("definir_arma", "pistola", 6, 12)
		var hud2: int = int(hud.get("escritas_hud"))
		for i_hud3: int in 10:
			hud.call("definir_arma", "pistola", 6, 12)
		ok(int(hud.get("escritas_hud")) == hud2,
			"perf: HUD arma assentada")
	else:
		ok(false, "perf: HUD presente")

	print("QA SISTEMAS16: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
