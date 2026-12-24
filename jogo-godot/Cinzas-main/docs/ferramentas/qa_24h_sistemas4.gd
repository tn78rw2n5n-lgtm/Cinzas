extends Node
## QA Onda 4 (24h) — integracao das animacoes/expressoes/gestos
## das ondas 2-3 no gameplay/cutscenes/voz/perf: remap do diretor
## (digitar/comer/abracar...), parar_animacao e virar_180 fora do
## diretor do prologo (loop/segura nunca paravam na exploracao/
## inspecao/capitulo), Kaick fora de _atores (_animacao era no-op),
## inspecao em duas fases por tipo, abraco do Kaick, recomposicao
## sentado, expressao/gesto lidos da fala, emocoes novas de voz,
## teto de pre-aquecimento por nivel e scans da exploracao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas4.tscn

const Audio := preload("res://scripts/audio_sintetico.gd")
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


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas4")

	# --- Voz: emocoes novas das ondas 2-3 inferidas e sintetizadas ---
	for par: Array in [
			["MARLEY: Tô ansioso, não consigo esperar mais.", "ansiedade"],
			["MARLEY: Eu vou conseguir. Um passo de cada vez.", "determinacao"],
			["MARLEY: Obrigado. De verdade, obrigado.", "gratidao"],
			["MARLEY: Vai dar certo. Tem que ter alguém lá.", "esperanca"],
			["MARLEY: Foi minha culpa. Eu devia ter ficado.", "culpa"],
			["MARLEY: Que droga, de novo isso não.", "frustracao"],
			["MARLEY: Tá tudo bem. Respira devagar comigo.", "serenidade"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("", fala_voz,
		3.0, "neutro", 1)
	var pcm_ansiedade: AudioStreamWAV = Audio.voz_fala("", fala_voz,
		3.0, "ansiedade", 1)
	ok(pcm_ansiedade != null and pcm_neutro != null
		and pcm_ansiedade.data != pcm_neutro.data,
		"voz: ansiedade sintetiza diferente do neutro (%d x %d bytes)"
		% [pcm_ansiedade.data.size() if pcm_ansiedade else 0,
			pcm_neutro.data.size() if pcm_neutro else 0])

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

	# Kaick existe pro diretor de animacao/gesto.
	ok(gp.call("_corpo_de", "kaick") == gp.get("_kaick"),
		"kaick: _corpo_de resolve o Kaick")
	gp.call("_animacao", "kaick", "apertar_mao")
	ok(_anim(gp.get("_kaick")) == "apertar_mao",
		"kaick: _animacao toca de verdade (%s)"
		% _anim(gp.get("_kaick")))

	# Remap do diretor: acao antiga do roteiro, animacao nova.
	gp.call("_animacao", "marley", "digitar")
	ok(_anim(corpo) == "celular_duas_maos",
		"remap: digitar -> celular_duas_maos (%s)" % _anim(corpo))
	gp.call("_animacao", "marley", "mexer_celular")
	ok(_anim(corpo) == "celular_uma_mao",
		"remap: mexer_celular -> celular_uma_mao (%s)" % _anim(corpo))
	corpo.set("sentado", true)
	gp.call("_animacao", "marley", "comer")
	ok(_anim(corpo) == "comer_colher",
		"remap: comer sentado -> comer_colher (%s)" % _anim(corpo))
	corpo.set("sentado", false)
	gp.call("_animacao", "marquise", "abracar")
	ok(_anim(atores["marquise"]) == "abracar_forte",
		"remap: abracar -> abracar_forte (%s)"
		% _anim(atores["marquise"]))
	gp.call("_animacao", "marley", "proteger_rosto")
	ok(_anim(corpo) == "cobrir_rosto",
		"remap: proteger_rosto -> cobrir_rosto (%s)" % _anim(corpo))

	# Loop renovado nao reinicia do zero (digitar do WhatsApp).
	gp.call("_animacao", "marley", "digitar")
	corpo.set("_anim_t", 1.0)
	gp.call("_animacao", "marley", "digitar")
	ok(absf(float(corpo.get("_anim_t")) - 1.0) < 0.001,
		"loop: renovar digitar nao reinicia (t=%.2f)"
		% float(corpo.get("_anim_t")))

	# Duracao de parar vem do info_animacao: loop = 2 ciclos.
	gp.call("_animacao", "marley", "folhear_caderno")
	var parar: Dictionary = gp.get("_anim_parar_em")
	ok(absf(float(parar.get("marley", 0.0)) - 6.4) < 0.01,
		"parar: folhear (loop 3,2s) para em 2 ciclos (%.2fs)"
		% float(parar.get("marley", 0.0)))

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Loop iniciado na exploracao PARA sozinho (antes o tick do
	# _anim_parar_em so existia no diretor do prologo).
	gp.call("_animacao", "marley", "folhear_caderno")
	for i: int in 20:
		gp.call("_process", 0.5)
	ok(not (gp.get("_anim_parar_em") as Dictionary).has("marley")
		and (_anim(corpo) == ""
			or bool(corpo.get("_anim_saindo"))),
		"parar: loop da exploracao para sozinho (anim=%s)"
		% _anim(corpo))

	# Virar 180 da inspecao avanca na exploracao (antes travava:
	# _virar180_t nunca decrementava fora do diretor).
	marley.rotation.y = 0.0
	gp.set("_virar180_t", 0.0)
	gp.set("_virar180_yaw0", 0.0)
	gp.set("_virar180_sinal", 1.0)
	gp.set("_virar180_giro", [])
	for i2: int in 4:
		gp.call("_process", 0.5)
	ok(float(gp.get("_virar180_t")) < 0.0
		and absf(absf(marley.rotation.y) - PI) < 0.05,
		"virar180: completa na exploracao (yaw %.2f)"
		% marley.rotation.y)

	# Inspecao em duas fases por tipo (pegar -> examinar -> devolver).
	var esperado: Dictionary = {
		"caderno": ["pegar_caderno", "folhear_caderno",
			"guardar_livro_estante"],  # onda 6: volta pra estante
		"caixinha": ["pegar_caixinha", "abrir_caixinha",
			"fechar_caixa_papelao"],  # onda 10: fecha as abas
		"relogio": ["examinar_relogio", "examinar_relogio", ""],
		"bancada": ["apoiar_bancada", "apoiar_bancada", ""],
		"animal": ["papagaio_mao", "oferecer_semente_papagaio", ""],  # onda 8
		"janela": ["abrir_janela", "olhar_janela_noite", "fechar_janela"],  # onda 8
		"foto": ["pegar_foto_moldura", "olhar_fotografia",
			"guardar_fotografia"],  # onda 8
		"mural": ["examinar_quadro", "pendurar_quadro", ""],
	}
	var por_tipo: Dictionary = {}
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var tipo: String = String(n3.get_meta("tipo_inspecao", ""))
		if esperado.has(tipo) and not por_tipo.has(tipo):
			por_tipo[tipo] = n3
	for tipo2: String in esperado.keys():
		if not por_tipo.has(tipo2):
			ok(false, "inspecao %s: objeto existe na casa" % tipo2)
			continue
		var obj: Node3D = por_tipo[tipo2]
		marley.global_position = obj.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		marley.velocity = Vector3.ZERO
		gp.call("_iniciar_inspecao", obj)
		var fase1: String = _anim(corpo)
		gp.call("_processar_inspecao", 0.7)
		var fase2: String = _anim(corpo)
		gp.call("_devolver_inspecao")
		var fase3: String = _anim(corpo)
		var exp: Array = esperado[tipo2]
		ok(fase1 == String(exp[0])
			and (String(exp[1]) == "" or fase2 == String(exp[1]))
			and (String(exp[2]) == "" or fase3 == String(exp[2])),
			"inspecao %s: %s -> %s -> %s" % [tipo2, fase1, fase2,
				fase3])
		gp.call("_encerrar_inspecao", true)

	# Expressao e gesto lidos da fala (rubrica + conteudo).
	for par2: Array in [
			["MARLEY: (ansioso) Cadê ele?", "expr_ansiedade"],
			["MARLEY: (soluçando) Não consigo.", "expr_luto"],
			["KAICK: (grato) Valeu, mano.", "expr_gratidao"],
			["MARLEY: (determinado) Eu vou.", "expr_determinacao"],
			["MARLEY: (curioso) O que é isso?", "expr_curiosidade"],
			["MARLEY: (em pânico) Corre!", "expr_panico"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par2[0])))
		ok(expr == String(par2[1]),
			"expressao: %s (%s)" % [String(par2[1]), expr])
	for par3: Array in [
			["KAICK: Espera aí, não entra ainda.", "segura_ai"],
			["MARLEY: Olha ali, na esquina.", "olha_ali"],
			["MARLEY: Por favor, me ajuda.", "por_favor"],
			["MARLEY: Desculpa, eu não sabia.", "desculpa_maos"],
			["MARLEY: Calma, respira comigo.", "acalmar_palma"],
			["KAICK: Shhh, escuta.", "silencio_dedo"],
			["MARLEY: Eu prometo que volto.", "mao_peito"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par3[0])))
		ok(gesto == String(par3[1]),
			"gesto da fala: %s (%s)" % [String(par3[1]), gesto])

	# Foco do dialogo aplica gesto+expressao em quem fala (Kaick).
	gp.call("_foco_dialogo", "KAICK: (grato) Espera aí, mano.")
	var kaick: Node = gp.get("_kaick")
	ok(String(kaick.get("_gesto_dir_tipo")) == "segura_ai"
		and String(kaick.get("expressao_atual")) == "gratidao",
		"dialogo: Kaick gesticula e expressa (gesto=%s expr=%s)"
		% [String(kaick.get("_gesto_dir_tipo")),
			String(kaick.get("expressao_atual"))])

	# Perf: teto de pre-aquecimento de voz por nivel grafico.
	ok(int(gp.call("_teto_preaquecer_voz", 0)) == 2
		and int(gp.call("_teto_preaquecer_voz", 1)) == 4
		and int(gp.call("_teto_preaquecer_voz", 2)) >= 99,
		"perf: teto pre-aquecer voz Baixa2/Media4/Alta livre")

	# Perf: ponto do cafe cacheado e scan de inspecionavel com
	# throttle na exploracao (grupo nao varre todo frame).
	gp.set("_ponto_cafe_cache", Vector3.INF)
	var pc1: Vector3 = gp.call("_ponto_cafe")
	var pc2: Vector3 = gp.call("_ponto_cafe")
	ok(pc1 == pc2 and pc1 != Vector3.INF
		and (gp.get("_ponto_cafe_cache") as Vector3) == pc1,
		"perf: ponto do cafe cacheado (%s)" % str(pc1))
	marley.global_position = Vector3(0.0, 0.0, 8.0)
	gp.set("_inspecionavel_atual", null)
	gp.set("_inspecao_scan_t", 0.0)
	var scans0: int = int(gp.get("_inspecao_scans"))
	for i3: int in 5:
		gp.call("_processar_exploracao", 0.016)
	ok(int(gp.get("_inspecao_scans")) - scans0 == 1,
		"perf: scan inspecionavel 1x em 5 frames (%d)"
		% (int(gp.get("_inspecao_scans")) - scans0))

	# Recomposicao: senta de perna cruzada, respira, determinacao;
	# terminar a cutscene nao deixa sentado/animacao vazando.
	gp.set("_explorando_casa", false)
	gp.call("_iniciar_recompor")
	ok(_anim(corpo) == "sentar_chao_cruzado"
		and String(corpo.get("expressao_atual")) == "determinacao",
		"recompor: sentar_chao_cruzado + determinacao (anim=%s)"
		% _anim(corpo))
	gp.set("_falas", [])
	gp.call("_ao_terminar_cutscene")
	ok(not bool(corpo.get("sentado")),
		"recompor: fim nao deixa Marley sentado")

	# Abraco do encontro: os dois, gratidao, soltar agendado.
	gp.set("_etapa", 13)  # FAROL (soltar guardado, onda 6)
	gp.call("_iniciar_abraco_kaick")
	ok(_anim(corpo) == "abracar_forte"
		and _anim(kaick) == "abracar_forte",
		"abraco: Marley e Kaick abracar_forte (%s/%s)"
		% [_anim(corpo), _anim(kaick)])
	gp.call("_processar_rota", 10.0, marley.global_position)
	ok(_anim(corpo) == "soltar_abraco"
		and _anim(kaick) == "soltar_abraco",
		"abraco: soltar_abraco dos dois (%s/%s)"
		% [_anim(corpo), _anim(kaick)])

	# Camera: varredura final cacheada em pose parada.
	var rig: Node = gp.get("_rig")
	rig.set_process(false)
	marley.global_position = Vector3(0.0, 0.0, 8.0)
	rig.global_position = marley.global_position \
		+ Vector3(0.0, 1.55, 0.0)
	var cam_qa: Camera3D = null
	for no_cam: Node in rig.find_children("*", "Camera3D",
			true, false):
		cam_qa = no_cam as Camera3D
	if cam_qa != null:
		cam_qa.position = Vector3(0.0, 0.0, 2.2)
		rig.set("_varredura_livre_de", Vector3.INF)
		var feitas0: int = int(rig.get("varreduras_feitas"))
		rig.call("_varredura_final")
		rig.call("_varredura_final")
		rig.call("_varredura_final")
		ok(int(rig.get("varreduras_feitas")) - feitas0 <= 1,
			"camera: varredura pose parada 1x em 3 (%d)"
			% (int(rig.get("varreduras_feitas")) - feitas0))

	print("QA SISTEMAS4: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
