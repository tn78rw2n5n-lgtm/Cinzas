extends Node
## QA Onda 17 (24h) — integracao da onda 16 na arvore
## assentada (animacao/casa 16) + cutscenes/voz/perf:
## loop Mixamo reafirmado apos parar nao deixa
## animacao_atual "" (QA16 caiu 41/42 nisso: ambiente
## Marquise), pular cutscene limpa falante/WhatsApp,
## pre-aquecimento de voz com teto/janela/promocao,
## seta de direcao some com a legenda, registros da
## otimizacao assentados (portal duplicado nao ressuscita
## porta fechada), transicao de camera assentada.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas17.tscn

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
		"qa_24h_sistemas17")

	# --- Voz: ligada assentada + teto gravacao ausente ---
	Audio.definir_voz_ligada(true)
	var vl0: int = int(Audio.metricas_voz() \
		.get("escritas_voz_ligada", -1))
	for i_vl: int in 10:
		Audio.definir_voz_ligada(true)
	ok(int(Audio.metricas_voz().get("escritas_voz_ligada", -2)) == vl0
		and vl0 > 0, "voz: ligada assentada nao conta escrita")
	var ausentes: Dictionary = Audio._gravacao_ausente
	for i_aus: int in 512:
		ausentes["fake_%d" % i_aus] = true
	Audio._gravacao_voz("marley",
		"MARLEY: fala nova da onda dezessete xyz")
	ok(ausentes.size() <= 300,
		"voz: teto gravacao ausente despeja (%d)" % ausentes.size())
	ausentes.clear()

	# --- Voz async: pedir de novo promove na fila ---
	Audio.preaquecer_voz_async("marley",
		"MARLEY: primeira fala longa da fila de teste um", 6.0)
	Audio.preaquecer_voz_async("marley",
		"MARLEY: segunda fala longa da fila de teste dois", 6.0)
	Audio.preaquecer_voz_async("marley",
		"MARLEY: terceira fala longa da fila de teste tres", 6.0)
	var fila: Array = Audio._fila_voz_async
	var frente_antes: String = String(fila[0]["chave_cache"]) \
		if not fila.is_empty() else ""
	Audio.preaquecer_voz_async("marley",
		"MARLEY: terceira fala longa da fila de teste tres", 6.0)
	ok(not fila.is_empty()
		and String(fila[0]["chave_cache"]) != frente_antes,
		"voz: re-pedido promove pra frente da fila")

	# --- Otimizacao: registros assentados ---
	var otim: Node = Otimizacao.new()
	add_child(otim)
	otim.call("registrar_portal", "sala", "cozinha",
		Vector3.ZERO, true)
	otim.call("registrar_portal", "cozinha", "sala",
		Vector3.ZERO, true)
	ok(int(otim.call("registrar_portal", "sala", "cozinha",
		Vector3.ZERO, true)) == 1,
		"otim: portal duplicado nao entra 2x")
	otim.call("definir_portal_aberto", "sala", "cozinha", false)
	var e0: int = int(otim.get("escritas_otim"))
	for i_p: int in 10:
		otim.call("registrar_portal", "sala", "cozinha",
			Vector3.ZERO, false)
	ok(int(otim.get("escritas_otim")) == e0,
		"otim: portal assentado nao reescreve")
	var caixa: AABB = AABB(Vector3(-5, 0, -15), Vector3(10, 4, 9))
	otim.call("registrar_comodo", "sala", caixa, ["cozinha"])
	otim.call("registrar_andar", "terreo", 0.0, 2.8)
	var no_c: Node3D = Node3D.new()
	add_child(no_c)
	otim.call("registrar_no_comodo", "sala", no_c)
	otim.call("registrar_no_andar", "terreo", no_c)
	otim.call("registrar_decorativo", no_c)
	var objeto: MeshInstance3D = MeshInstance3D.new()
	add_child(objeto)
	otim.call("registrar_objeto_casa", objeto, 8.0)
	var trocas: Array = []
	var trocar := func(lod: String) -> void: trocas.append(lod)
	otim.call("registrar_personagem", no_c, 50, trocar)
	var e1: int = int(otim.get("escritas_otim"))
	for i_r: int in 10:
		otim.call("registrar_comodo", "sala", caixa, ["cozinha"])
		otim.call("registrar_andar", "terreo", 0.0, 2.8)
		otim.call("registrar_no_comodo", "sala", no_c)
		otim.call("registrar_no_andar", "terreo", no_c)
		otim.call("registrar_decorativo", no_c)
		otim.call("registrar_objeto_casa", objeto, 8.0)
		otim.call("registrar_personagem", no_c, 50, trocar)
	ok(int(otim.get("escritas_otim")) == e1,
		"otim: registros assentados nao revarrem")
	otim.queue_free()
	no_c.queue_free()
	objeto.queue_free()

	# --- Visual: qualidade troca sem erro, assentada guarda ---
	Visual.aplicar_qualidade(0)
	Visual.aplicar_qualidade(2)
	var vis0: int = int(Visual.estado_cache() \
		.get("qualidade_escritas", -1))
	for i_v: int in 10:
		Visual.aplicar_qualidade(2)
	ok(int(Visual.estado_cache().get("qualidade_escritas", -2)) == vis0
		and vis0 > 0, "visual: qualidade assentada nao revarre")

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
	var marquise: Node = atores["marquise"]
	var hud: Node = gp.get("_hud")

	# Integracao 16: conversa para no intervalo (diretor
	# limpa animacao_atual) e o MESMO falante volta na fala
	# seguinte — o loop reafirmado tem que constar.
	gp.call("_sentar_ator", "amaric", true, "mesa")
	_livre(amaric)
	gp.call("_atualizar_falante", "AMARIC: E ai, como foi o dia?", "")
	ok(_anim(amaric) == "sentado_conversando_mesa_mixamo",
		"integracao: Amaric conversando (%s)" % _anim(amaric))
	gp.call("_atualizar_falante", "", "")
	ok(_anim(amaric) != "sentado_conversando_mesa_mixamo",
		"integracao: intervalo para a conversa")
	gp.call("_atualizar_falante", "AMARIC: Conta ai, vai.", "")
	ok(_anim(amaric) == "sentado_conversando_mesa_mixamo",
		"integracao: conversa volta apos parar (%s)" % _anim(amaric))
	gp.call("_atualizar_falante", "", "")

	# Celular ambiente (o 41/42 do QA16 na arvore assentada).
	marquise.set("sentado", false)
	_livre(marquise)
	gp.call("_atualizar_falante",
		"MARQUISE: To falando no celular agora.", "")
	ok(_anim(marquise) == "falando_celular_mixamo",
		"celular: falante em pe (%s)" % _anim(marquise))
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

	# _animacao generico: loop reafirmado apos parar consta.
	_livre(corpo)
	corpo.set("sentado", false)
	gp.call("_animacao", "marley", "celular_uma_mao")
	var anim_loop: String = _anim(corpo)
	_livre(corpo)
	gp.call("_animacao", "marley", "celular_uma_mao")
	ok(anim_loop != "" and _anim(corpo) == anim_loop,
		"animacao: loop reafirmado consta (%s)" % _anim(corpo))
	_livre(corpo)

	# Pular cutscene: falante limpa, WhatsApp fecha,
	# ultima fala registra.
	gp.set("_etapa", 1)  # ESCOMBROS, fora do prologo
	gp.call("_sentar_ator", "amaric", true, "mesa")
	_livre(amaric)
	gp.call("_atualizar_falante", "AMARIC: Nao pula isso.", "")
	hud.call("mostrar_legenda",
		"KAICK · WhatsApp\nchega ai no farol")
	ok(bool(hud.call("whatsapp_aberto")),
		"pular: whatsapp aberto antes")
	gp.set("_em_cutscene", true)
	gp.set("_falas", [["AMARIC: Nao pula isso.", 3.0],
		["MARLEY: Ja vou.", 2.0]])
	gp.set("_fala_ativa", true)
	gp.call("_interagir")
	ok(not bool(amaric.get("falando"))
		and _anim(amaric) != "sentado_conversando_mesa_mixamo",
		"pular: falante para de conversar")
	ok(not bool(hud.call("whatsapp_aberto")),
		"pular: whatsapp fecha")
	ok(String(gp.get("_ultima_fala_texto")) == "AMARIC: Nao pula isso.",
		"pular: ultima fala registrada")
	ok(not bool(gp.get("_em_cutscene")),
		"pular: cutscene encerra")

	# HUD: seta de direcao some quando a legenda fecha.
	hud.set("_direcao_ligada", true)
	hud.call("mostrar_legenda", "MARLEY: Oi, to aqui.")
	hud.call("definir_direcao_fala", 1.0)
	var rotulo: Node = hud.get("_direcao_rotulo")
	ok(rotulo != null and bool(rotulo.get("visible")),
		"hud: seta aparece com a fala")
	hud.call("mostrar_legenda", "")
	ok(rotulo != null and not bool(rotulo.get("visible")),
		"hud: seta some no intervalo")

	# Camera: transicao assentada nao rearma; cancelar idem.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("transicao_de_pose", Vector3(1, 2, 3),
			Basis.IDENTITY, 46.0, 1.1)
		var t0: int = int(rig.get("escritas_transicao_cam"))
		rig.call("set", "_trans_t", 0.5)
		for i_t: int in 10:
			rig.call("transicao_de_pose", Vector3(1, 2, 3),
				Basis.IDENTITY, 46.0, 1.1)
		ok(int(rig.get("escritas_transicao_cam")) == t0
			and is_equal_approx(float(rig.get("_trans_t")), 0.5),
			"camera: transicao assentada nao rearma")
		rig.call("cancelar_transicao")
		var t1: int = int(rig.get("escritas_transicao_cam"))
		for i_c: int in 10:
			rig.call("cancelar_transicao")
		ok(int(rig.get("escritas_transicao_cam")) == t1,
			"camera: cancelar assentado nao conta")
	else:
		ok(false, "camera: rig presente")

	print("QA SISTEMAS17: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
