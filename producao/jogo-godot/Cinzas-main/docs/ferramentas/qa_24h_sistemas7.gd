extends Node
## QA Onda 7 (24h) — integracao das animacoes/expressoes/gestos
## da onda 6 no gameplay/cutscenes/voz/perf: servir/lavar com
## panela/prato, sofa deitado, chave no gancho, escada cansada/
## escuta/sentar de lado, descanso na parede, cafe com copo do
## armario e admiracao, inspecao (foto/relogio/mural/papagaio),
## radio antena/pilha, recompor curativo, resgate dor contida,
## item enxagua a boca, suprimento amarra sacola, 8 emocoes de
## voz novas + cache de inferencia e tetos de CPU por nivel
## (andar da casa/viewport/lanterna) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas7.tscn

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
		"qa_24h_sistemas7")

	# --- Voz: 8 emocoes da onda 6 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Que vista, nunca vi isso.", "admiracao"],
			["MARLEY: Que pena, não foi dessa vez.",
				"desapontamento"],
			["KAICK: Bora, bora, a gente achou!", "empolgacao"],
			["MARLEY: Foi mal, foi mal, desculpa aí.",
				"constrangimento"],
			["MARLEY: Que cheiro, tô enjoado.", "enjoo"],
			["MARLEY: Tô com pressa, preciso ir agora.",
				"pressa"],
			["MARLEY: Tá doendo, dói demais.", "dor_contida"],
			["KAICK: Fica de olho, olho no escuro.", "vigilia"],
			["MARLEY: (admirado) Olha o farol.", "admiracao"],
			["MARLEY: (desapontado) Não deu.", "desapontamento"],
			["KAICK: (empolgado) Achamos!", "empolgacao"],
			["MARLEY: (constrangido) Foi mal.",
				"constrangimento"],
			["MARLEY: (enjoado) Que cheiro.", "enjoo"],
			["MARLEY: (com pressa) Bora.", "pressa"],
			["MARLEY: (com dor) Segura aí.", "dor_contida"],
			["KAICK: (vigiando) Dorme um pouco.", "vigilia"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem pressa, a gente chega lá.") != "pressa",
		"voz: sem pressa nao vira pressa")
	# Cache de inferencia: mesma fala nao revarre o lexico.
	var hits0: int = Audio.cache_emocao_hits()
	Audio.emocao_inferida("MARLEY: Que vista, nunca vi isso.")
	ok(Audio.cache_emocao_hits() > hits0,
		"perf: cache de emocao acerta na fala repetida")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["admiracao", "empolgacao", "enjoo",
			"dor_contida", "vigilia"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica dos tetos novos por nivel ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["andar_casa_s"]) - 0.3) < 0.001
		and absf(float(tabela[1]["andar_casa_s"]) - 0.18) < 0.001
		and absf(float(tabela[2]["andar_casa_s"]) - 0.08) < 0.001
		and absf(float(tabela[0]["viewport_camera_s"]) - 0.5) < 0.001
		and absf(float(tabela[2]["viewport_camera_s"]) - 0.15) < 0.001
		and absf(float(tabela[0]["alcance_lanterna_m"]) - 11.0) < 0.001
		and absf(float(tabela[2]["alcance_lanterna_m"]) - 15.0) < 0.001,
		"perf: tabela andar/viewport/lanterna por nivel")
	var params_baixa: Dictionary = \
		Visual.parametros_luz_destaque(0)
	var params_alta: Dictionary = \
		Visual.parametros_luz_destaque(2)
	ok(absf(float(params_baixa["energia"]) - 0.45) < 0.001
		and absf(float(params_alta["energia"]) - 0.85) < 0.001
		and float(params_baixa["atenuacao"])
			> float(params_alta["atenuacao"]),
		"perf: parametros luz destaque por nivel")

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

	# Remap do diretor pras animacoes da onda 6.
	for par2: Array in [
			["marquise", "servir_mesa", "pegar_panela"],
			["marquise", "lavar_louca", "lavar_prato"],
			["marley", "levantar_sofa", "levantar_sofa_deitado"],
			["marley", "verificar_febre",
				"medir_temperatura_outro"]]:
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		var corpo_par: Node = gp.call("_corpo_de", String(par2[0]))
		ok(_anim(corpo_par) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_par)])

	# Cozinha da Marquise em sequencia: lavar->secar,
	# panela->tampar (timers guardados pelo prologo).
	var marquise: Node = atores["marquise"]
	gp.call("_animacao", "marquise", "lavar_louca")
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "secar_prato",
		"cozinha: seca o prato depois (%s)" % _anim(marquise))
	gp.call("_animacao", "marquise", "servir_mesa")
	gp.call("_processar_rota", 4.3, marley.global_position)
	ok(_anim(marquise) == "tampar_panela",
		"cozinha: tampa a panela depois (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 6.
	for par3: Array in [
			["MARLEY: (admirado) Olha.", "expr_admiracao"],
			["MARLEY: (desapontada) Não deu.",
				"expr_desapontamento"],
			["KAICK: (empolgado) Bora!", "expr_empolgacao"],
			["MARLEY: (sem graça) Foi mal.",
				"expr_constrangimento"],
			["MARLEY: (com enjoo) Que cheiro.", "expr_enjoo"],
			["MARLEY: (com pressa) Anda.", "expr_pressa"],
			["MARLEY: (segurando a dor) Tô bem.",
				"expr_dor_contida"],
			["KAICK: (vigiando) Dorme.", "expr_vigilia"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARLEY: Olha pra cima, o farol.", "olha_cima"],
			["KAICK: Abaixa a cabeça, devagar.", "abaixa_cabeca"],
			["MARLEY: Chega mais, sem barulho.", "chega_mais"],
			["KAICK: Espera um pouco, ouviu?",
				"espera_um_pouco"],
			["MARLEY: Mostra isso aqui.", "mostra_isso"],
			["KAICK: Esconde isso rápido.", "esconde_isso"],
			["MARLEY: Segura firme a corda.", "segura_firme"],
			["KAICK: Solta devagar, isso.", "solta_devagar"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 6 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_admiracao", "admiracao"],
			["gesto:marley:expr_desapontamento",
				"desapontamento"],
			["gesto:kaick:expr_empolgacao", "empolgacao"],
			["gesto:marley:expr_constrangimento",
				"constrangimento"],
			["gesto:marley:expr_enjoo", "enjoo"],
			["gesto:marley:expr_pressa", "pressa"],
			["gesto:marta:expr_dor_contida", "dor_contida"],
			["gesto:kaick:expr_vigilia", "vigilia"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: gestos novos de escuta e mexer o cafe na mesa.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	var escuta_nova_ok: bool = false
	var cafe_mesa_ok: bool = false
	var falas_variadas: Array = ["Calma, pô.", "Tô aqui.",
		"Olha a TV.", "Que noite longa.", "Passa o café?",
		"O vô dormiu?", "Mãe, senta aqui.", "Pai, escuta.",
		"Depois eu conto.", "Tá tudo bem.", "Sem pressa.",
		"Olha lá fora.", "Que silêncio.", "Amanhã a gente vê.",
		"Fica mais um pouco.", "O jantar tava bom."]
	for i_fala: int in 160:
		_livre(josias)
		_livre(amaric)
		gp.call("_atualizar_falante",
			"MARLEY: " + String(falas_variadas[
				i_fala % falas_variadas.size()])
			+ " (%d)" % i_fala, "")
		if String(josias.get("gesto_pedido")) in [
				"espera_um_pouco", "chega_mais",
				"abaixa_cabeca"]:
			escuta_nova_ok = true
		if _anim(amaric) == "mexer_cafe_xicara":
			cafe_mesa_ok = true
	ok(escuta_nova_ok, "ouvinte: escuta onda 6 no repertorio")
	ok(cafe_mesa_ok, "ouvinte: mexe o cafe sentado a mesa")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Escada depois da janta: cansada; escuta; senta de lado.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", false)
	gp.set("_andar_casa", 1)
	gp.set("_escada_anim", "")
	gp.set("_escada_sentado", false)
	gp.set("_escada_parado_t", 0.0)
	gp.set("_escada_escuta_feita", false)
	gp.set("_escada_sentou_vezes", 0)
	gp.set("_escada_yaw", marley.rotation.y)
	_livre(corpo)
	gp.call("_atualizar_escada_exploracao", 0.1, 0.01, 1.0)
	ok(_anim(corpo) == "subir_escada_cansado",
		"escada pos-janta: subir cansado (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, -0.01, 1.0)
	ok(_anim(corpo) == "descer_escada_cansado",
		"escada pos-janta: descer cansado (%s)" % _anim(corpo))
	_livre(corpo)
	gp.set("_escada_anim", "")
	gp.call("_atualizar_escada_exploracao", 2.0, 0.0, 0.0)
	ok(_anim(corpo) == "parar_degrau_escuta",
		"escada: para no degrau e escuta (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_atualizar_escada_exploracao", 3.5, 0.0, 0.0)
	ok(_anim(corpo) == "sentar_escada"
		and bool(gp.get("_escada_sentado")),
		"escada: primeira sentada de frente (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, 0.0, 1.0)
	ok(_anim(corpo) == "levantar_escada",
		"escada: levanta de frente (%s)" % _anim(corpo))
	_livre(corpo)
	gp.set("_escada_parado_t", 0.0)
	gp.set("_escada_escuta_feita", true)
	gp.call("_atualizar_escada_exploracao", 5.5, 0.0, 0.0)
	ok(_anim(corpo) == "sentar_degrau_lateral",
		"escada: segunda sentada de lado (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, 0.0, 1.0)
	ok(_anim(corpo) == "levantar_degrau_lateral"
		and not bool(gp.get("_escada_sentado")),
		"escada: levanta de lado (%s)" % _anim(corpo))
	gp.set("_pos_janta", false)

	# Descanso na parede depois de parado na exploracao.
	gp.set("_andar_casa", 0)
	gp.set("_cafe_fase", "")
	gp.set("_inspecao_fase", "")
	gp.set("_saida_exploracao_t", -1.0)
	gp.set("_exploracao_parado_t", 8.5)
	gp.set("_exploracao_descanso_feito", false)
	marley.velocity = Vector3.ZERO
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "apoiar_parede_descanso",
		"exploracao: descansa na parede (%s)" % _anim(corpo))

	# Perf: andar da casa assentado varre na taxa do nivel.
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	gp.set("_andar_casa", 0)
	gp.set("_y_anterior_exploracao", marley.global_position.y)
	gp.set("_andar_scan_t", 0.0)
	var scans0: int = int(gp.get("_andar_scans"))
	gp.call("_atualizar_andar_casa", false, 0.016)
	ok(int(gp.get("_andar_scans")) - scans0 == 1
		and absf(float(gp.get("_andar_scan_t")) - 0.3) < 0.001,
		"perf: andar casa Baixa 0,3s (%.2f)"
		% float(gp.get("_andar_scan_t")))
	gp.call("_atualizar_andar_casa", false, 0.016)
	ok(int(gp.get("_andar_scans")) - scans0 == 1,
		"perf: andar assentado nao revarre no throttle")
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Inspecao onda 6: foto/relogio/mural ciclos, papagaio.
	var por_tipo: Dictionary = {}
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var tipo: String = String(n3.get_meta("tipo_inspecao", ""))
		if not por_tipo.has(tipo):
			por_tipo[tipo] = n3
	for tipo_ciclo: Array in [
			["foto", ["enxugar_rosto", "olhar_fotografia"]],  # onda 8
			["relogio", ["trocar_lampada",
				"ajustar_quadro_parede"]],
			["mural", ["escrever_caderno",
				"ajustar_quadro_parede"]]]:
		var tipo_nome: String = String(tipo_ciclo[0])
		if por_tipo.has(tipo_nome):
			var peca: Node3D = por_tipo[tipo_nome]
			marley.global_position = peca.global_position \
				+ Vector3(0.0, 0.0, 0.9)
			gp.call("_iniciar_inspecao", peca)
			gp.call("_processar_inspecao", 0.7)
			var ciclo: Array = []
			for i_giro: int in 2:
				gp.call("_girar_inspecao", 1.0)
				ciclo.append(_anim(corpo))
			ok(ciclo == tipo_ciclo[1],
				"inspecao %s girar: ciclo onda6 (%s)"
				% [tipo_nome, str(ciclo)])
			if tipo_nome == "foto":
				gp.call("_devolver_inspecao")
				# Onda 8: guarda a fotografia de volta.
				ok(_anim(corpo) == "guardar_fotografia",
					"inspecao foto devolver: guarda onda8 (%s)"
					% _anim(corpo))
			gp.call("_encerrar_inspecao", true)
		else:
			ok(false, "inspecao %s: objeto existe" % tipo_nome)
	if por_tipo.has("animal"):
		var papagaio: Node3D = por_tipo["animal"]
		marley.global_position = papagaio.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", papagaio)
		gp.call("_processar_inspecao", 0.7)
		gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "colher_fruta",
			"inspecao papagaio girar: oferece fruta (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao papagaio: objeto existe")

	if por_tipo.has("xicara"):
		var xicara: Node3D = por_tipo["xicara"]
		marley.global_position = xicara.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", xicara)
		gp.call("_processar_inspecao", 0.7)
		gp.call("_devolver_inspecao")
		ok(_anim(corpo) == "guardar_copo_armario",
			"inspecao xicara devolver: armario (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao xicara: objeto existe")

	# Pegar cafe: copo do armario -> passar -> xicara.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", false)
	gp.set("_cafe_fase", "")
	gp.set("_inspecao_fase", "")
	gp.set("_saida_exploracao_t", -1.0)
	marley.global_position = gp.call("_ponto_cafe")
	_livre(corpo)
	gp.call("_interagir_exploracao")
	# Onda 9: abre o armario antes de pegar a xicara.
	ok(_anim(corpo) == "abrir_armario_cozinha",
		"cafe: abre armario onda9 (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 1.8, marley.global_position)
	ok(_anim(corpo) == "pegar_copo_armario",
		"cafe: pega copo no armario (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 0.8, marley.global_position)
	ok(_anim(corpo) == "passar_cafe",
		"cafe: passa o cafe depois (%s)" % _anim(corpo))
	# passar_cafe e loop: continua tocando ate a xicara.
	corpo.set("animacao_atual", "passar_cafe")
	gp.call("_processar_rota", 3.4, marley.global_position)
	ok(_anim(corpo) == "pegar_xicara",
		"cafe: pega a xicara cheia (%s)" % _anim(corpo))
	gp.set("_explorando_casa", false)

	# Radio: antena, pilha, enxuga. Recompor: curativo.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 7.2, marley.global_position)
	ok(_anim(corpo) == "girar_antena_radio",
		"radio: gira a antena (%s)" % _anim(corpo))
	gp.call("_processar_rota", 12.6, marley.global_position)
	ok(_anim(corpo) == "trocar_pilha_radio",
		"radio: troca a pilha (%s)" % _anim(corpo))
	gp.call("_processar_rota", 4.5, marley.global_position)
	ok(_anim(corpo) == "enxugar_rosto",
		"radio: enxuga no fim (%s)" % _anim(corpo))
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 10.7, marley.global_position)
	ok(_anim(corpo) == "trocar_curativo"
		and String(corpo.get("expressao_atual")) == "dor_contida",
		"recompor: troca curativo com dor (%s/%s)"
		% [_anim(corpo), String(corpo.get("expressao_atual"))])

	# Resgate: dor contida -> desespero.
	gp.call("_iniciar_resgate")
	var marta: Node = gp.get("_marta")
	ok(String(marta.get("expressao_atual")) == "dor_contida",
		"resgate: Marta dor contida (%s)"
		% String(marta.get("expressao_atual")))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(String(marta.get("expressao_atual")) == "desespero",
		"resgate: Marta desespero depois (%s)"
		% String(marta.get("expressao_atual")))

	# Item usado: curativo com dor; agua enxagua a boca.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "bandagem")
	ok(_anim(corpo) == "tirar_item_mochila"
		and String(corpo.get("expressao_atual")) == "dor_contida",
		"item: kit com dor contida (%s/%s)"
		% [_anim(corpo), String(corpo.get("expressao_atual"))])
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	_livre(corpo)
	gp.call("_processar_rota", 8.7, marley.global_position)
	_livre(corpo)
	gp.call("_processar_rota", 2.9, marley.global_position)
	ok(_anim(corpo) == "enxaguar_boca",
		"item: enxagua a boca depois do gole (%s)"
		% _anim(corpo))

	# Suprimento comida: guarda e amarra a sacola.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	_livre(corpo)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "guardar_item_mochila",
		"suprimento: guarda na mochila (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 3.4, marley.global_position)
	ok(_anim(corpo) == "amarrar_sacola",
		"suprimento: amarra a sacola (%s)" % _anim(corpo))

	# Perf: HUD pausa assentada nao reescreve.
	var hud: Node = gp.get("_hud")
	if hud != null and hud.has_method("_escrever_alfa"):
		var rotulo := Label.new()
		add_child(rotulo)
		hud.call("_escrever_alfa", rotulo, 0.5)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_alfa: int in 10:
			hud.call("_escrever_alfa", rotulo, 0.5)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD alfa assentado nao reescreve")
		rotulo.queue_free()
	else:
		ok(false, "perf: HUD com escrita guardada")

	print("QA SISTEMAS7: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
