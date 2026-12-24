extends Node
## QA Onda 14 (24h) — integracao das animacoes/expressoes/gestos
## da onda 13 no gameplay/cutscenes/voz/perf: remap portao/
## cadeira/rede/correio, casa em sequencia (vaso/mesa varanda),
## ouvinte (cadeira/carta/gato), cafe expectativa/contentamento,
## inspecao dos 10 objetos com ciclos estendidos, capitulo com
## expressoes da onda 13, 8 emocoes de voz novas e tetos de CPU
## por nivel (luz do rosto) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas14.tscn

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
		"qa_24h_sistemas14")

	# --- Voz: 8 emocoes da onda 13 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Tô contente demais aqui, contentamento bom demais.",
				"contentamento"],
			["MARLEY: Sossego bom demais aqui, tô sossegado demais aqui.",
				"sossego"],
			["MARLEY: Na expectativa disso aqui, expectativa grande demais aqui.",
				"expectativa"],
			["MARLEY: Prazer em te ver aqui, que bom te ver de novo.",
				"cordialidade"],
			["MARLEY: Prestando atenção nisso aqui, ouvindo com atenção total.",
				"atencao"],
			["MARLEY: Tô com receio disso aqui, receio de voltar pra lá.",
				"receio"],
			["MARLEY: Tô descontraído demais aqui, descontração boa demais aqui.",
				"descontracao"],
			["MARLEY: Tenho apreço por você aqui, guardo isso com apreço.",
				"apreco"],
			["MARLEY: (contente) Boa.", "contentamento"],
			["MARLEY: (sossegado) Calma.", "sossego"],
			["MARLEY: (na expectativa) E aí?", "expectativa"],
			["MARLEY: (cordial) Entra.", "cordialidade"],
			["MARLEY: (com atenção) Ouvindo.", "atencao"],
			["MARLEY: (com receio) Sei não.", "receio"],
			["MARLEY: (descontraído) Relaxa.", "descontracao"],
			["MARLEY: (com apreço) Obrigado.", "apreco"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem sossego, ele volta.") != "sossego",
		"voz: sem sossego nao vira sossego")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["contentamento", "sossego",
			"expectativa", "cordialidade", "atencao",
			"receio", "descontracao", "apreco"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + cache visual + sons espaciais ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["luz_rosto_s"]) - 0.05) < 0.001
		and absf(float(tabela[1]["luz_rosto_s"]) - 0.025) < 0.001
		and absf(float(tabela[2]["luz_rosto_s"])) < 0.001,
		"perf: tabela luz rosto por nivel")
	var copa: ArrayMesh = Visual.malha_copa(0)
	var perfil_leitura: Dictionary = \
		Visual.perfil_atmosfera_leitura("antes", 1)
	var estado_cache: Dictionary = Visual.estado_cache()
	ok(copa != null and not perfil_leitura.is_empty()
		and int(estado_cache.get("copas", 0)) >= 1
		and int(estado_cache.get("perfis_leitura", 0)) >= 1,
		"perf: estado cache enxerga copas/leitura (%s)"
		% str(estado_cache))
	Visual.limpar_cache()
	ok(int(Visual.estado_cache().get("copas", -1)) == 0,
		"perf: limpar cache solta copas")
	var sons: Node = Audio.criar_sons_espaciais()
	add_child(sons)
	sons.call("definir_interior", true)
	var interior0: int = int(sons.get("escritas_interior"))
	for i_int: int in 10:
		sons.call("definir_interior", true)
	ok(int(sons.get("escritas_interior")) == interior0,
		"perf: interior assentado nao reescreve bus")
	sons.call("definir_ducking", true)
	var duck0: int = int(sons.get("escritas_ducking"))
	for i_duck: int in 10:
		sons.call("definir_ducking", true)
	ok(int(sons.get("escritas_ducking")) == duck0,
		"perf: ducking assentado nao rearma espera")
	sons.queue_free()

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

	# Remap do diretor pras animacoes da onda 13.
	for par2: Array in [
			["marley", "abrir_portao",
				"abrir_portao_pedestre"],
			["marley", "fechar_portao",
				"fechar_portao_pedestre"],
			["marley", "sentar_cadeira",
				"sentar_cadeira_varanda"],
			["marley", "levantar_cadeira",
				"levantar_cadeira_varanda"],
			["amaric", "sentar_rede",
				"sentar_rede_varanda"],
			["amaric", "levantar_rede",
				"levantar_rede_varanda"],
			["marley", "pegar_correio",
				"pegar_correio_caixa"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])
	corpo.set("sentado", false)
	atores["amaric"].set("sentado", false)

	# Casa da Marquise em sequencia (onda 14):
	# conferir hora->limpar maos->dobrar lencol->regar
	# vaso->limpar mesa da varanda.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "conferir_hora_relogio")
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(marquise) == "limpar_maos_pano_garagem",
		"casa: limpa as maos (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "dobrar_lencol_lavanderia",
		"casa: dobra o lencol (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "regar_vaso_varanda",
		"casa: rega o vaso (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "limpar_mesa_varanda_pano",
		"casa: limpa a mesa da varanda (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 13.
	for par3: Array in [
			["MARLEY: (contente) Boa.", "expr_contentamento"],
			["MARLEY: (sossegado) Calma.", "expr_sossego"],
			["MARLEY: (na expectativa) E aí?",
				"expr_expectativa"],
			["MARLEY: (cordial) Entra.", "expr_cordialidade"],
			["MARLEY: (com atenção) Ouvindo.", "expr_atencao"],
			["MARLEY: (com receio) Sei não.", "expr_receio"],
			["MARLEY: (descontraído) Relaxa.",
				"expr_descontracao"],
			["MARLEY: (com apreço) Obrigado.", "expr_apreco"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARQUISE: Vem pra calçada um pouco.", "vem_calcada"],
			["JOSIAS: Traz a carta pra mim.", "traz_carta"],
			["AMARIC: Olha o portão, Marley.", "olha_portao"],
			["MARQUISE: Chama o gato pra dentro.",
				"chama_gato_gesto"],
			["JOSIAS: Senta na cadeira um pouco.",
				"senta_cadeira_gesto"],
			["MARQUISE: Rega o vaso pra mim.", "rega_vaso_gesto"],
			["AMARIC: Acende a lanterna aí.",
				"acende_lanterna_gesto"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 13 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_contentamento", "contentamento"],
			["gesto:marley:expr_sossego", "sossego"],
			["gesto:marley:expr_expectativa", "expectativa"],
			["gesto:marley:expr_cordialidade", "cordialidade"],
			["gesto:marley:expr_atencao", "atencao"],
			["gesto:marley:expr_receio", "receio"],
			["gesto:marley:expr_descontracao", "descontracao"],
			["gesto:marley:expr_apreco", "apreco"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: cadeira sentado, Josias carta, Marquise varanda.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var cadeira_ok: bool = false
	var carta_ok: bool = false
	var varanda_ok: bool = false
	var falas_variadas: Array = ["Calma, pô.", "Tô aqui.",
		"Olha a TV.", "Que noite longa.", "Passa o café?",
		"O vô dormiu?", "Mãe, senta aqui.", "Pai, escuta.",
		"Depois eu conto.", "Tá tudo bem.", "Sem pressa.",
		"Olha lá fora.", "Que silêncio.", "Amanhã a gente vê.",
		"Fica mais um pouco.", "O jantar tava bom."]
	for i_fala: int in 800:
		_livre(josias)
		_livre(amaric)
		_livre(marquise)
		gp.call("_atualizar_falante",
			"MARLEY: " + String(falas_variadas[
				i_fala % falas_variadas.size()])
			+ " (%d)" % i_fala, "")
		if _anim(amaric) == "balancar_cadeira_varanda":
			cadeira_ok = true
		if _anim(josias) == "ler_carta_varanda":
			carta_ok = true
		if _anim(marquise) in ["regar_vaso_varanda",
				"limpar_mesa_varanda_pano",
				"acariciar_gato_varanda"]:
			varanda_ok = true
	ok(cadeira_ok, "ouvinte: balanca a cadeira sentado")
	ok(carta_ok, "ouvinte: Josias le a carta da varanda")
	ok(varanda_ok, "ouvinte: Marquise vaso/mesa/gato")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: ... -> relaxamento -> descontracao.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", false)
	gp.set("_cafe_fase", "")
	gp.set("_inspecao_fase", "")
	gp.set("_andar_casa", 0)
	gp.set("_exploracao_parado_t", 8.5)
	gp.set("_exploracao_descanso_feito", false)
	marley.velocity = Vector3.ZERO
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	gp.call("_processar_rota", 3.8, marley.global_position)
	gp.call("_processar_rota", 3.6, marley.global_position)
	gp.call("_processar_rota", 3.8, marley.global_position)
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"exploracao: relaxamento assentado (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "descontracao",
		"exploracao: descontracao assentada (%s)"
		% String(corpo.get("expressao_atual")))

	# Inspecao onda 13 nos 10 objetos (ciclos estendidos).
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
			["instrumento",
				["dedilhar_violao", "afinar_violao",
					"bater_palma_musica", "brindar_copo",
					"anotar_recado_geladeira",
					"pendurar_mochila_cabide_quarto",
					"limpar_maos_pano_garagem",
					"arrumar_cadeira_varanda"]],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor",
					"olhar_ceu_noite",
					"pentear_cabelo_espelho",
					"pendurar_camisa_cabide_lavanderia",
					"ler_carta_varanda"]],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira",
					"chamar_cachorro_quintal",
					"acenar_janela_rua",
					"encher_balde_tanque",
					"chamar_gato_varanda",
					"acariciar_gato_varanda"]],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo",
					"soprar_cafe_xicara", "lavar_xicara_pia",
					"beber_agua_criado_mudo",
					"por_copo_criado_mudo",
					"torcer_pano_balde",
					"limpar_mesa_varanda_pano"]],
			["janela",
				["abrir_cortina", "fechar_persiana",
					"limpar_janela", "olhar_janela_noite",
					"borrifar_agua_planta",
					"acender_luz_quintal",
					"apontar_estrela_ceu",
					"olhar_rua_janela",
					"fechar_tranca_janela",
					"sacudir_lencol_varal",
					"prender_prendedor_varal",
					"olhar_rua_mureta",
					"apoiar_cotovelos_mureta"]],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso",
					"anotar_recado_geladeira",
					"procurar_lanterna_gaveta",
					"procurar_chave_fenda_caixa",
					"abrir_envelope_varanda"]],
			["caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado",
					"abrir_caixa_papelao",
					"fechar_caixa_papelao",
					"dobrar_toalha_mesa",
					"dobrar_pijama_cama",
					"abrir_caixa_ferramentas",
					"fechar_caixa_ferramentas",
					"dobrar_carta_bolso",
					"pegar_correio_caixa"]],
			["bancada",
				["limpar_janela", "procurar_gaveta",
					"verificar_oleo_carro",
					"abrir_capo_carro", "fechar_capo_carro",
					"trocar_lampada", "passar_pano_chao",
					"abrir_gaveta_talheres",
					"pegar_talher_gaveta",
					"abrir_pote_tempero",
					"fechar_pote_tempero",
					"pendurar_casaco_cabide",
					"tirar_casaco_cabide",
					"empurrar_portao_garagem",
					"puxar_portao_garagem",
					"pegar_tenis_prateleira",
					"por_tenis_prateleira",
					"pegar_caixa_ferramentas_bancada",
					"apertar_parafuso_bancada",
					"martelar_prego_bancada",
					"serrar_madeira_bancada",
					"lixar_madeira_bancada",
					"trancar_portao_pedestre",
					"destrancar_portao_pedestre",
					"varrer_calcada_frente"]],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras",
					"anotar_recado_geladeira",
					"ler_jornal_sentado",
					"conferir_hora_relogio",
					"tirar_prendedor_varal",
					"pendurar_lanterna_varanda"]],
			["relogio",
				["trocar_lampada", "ajustar_quadro_parede",
					"fechar_armario_cozinha",
					"pegar_prato_armario",
					"guardar_prato_armario",
					"pegar_xicara_armario",
					"guardar_xicara_armario",
					"por_despertador_criado_mudo",
					"desligar_despertador_criado_mudo",
					"ligar_maquina_lavar",
					"desligar_maquina_lavar",
					"acender_lanterna_varanda",
					"apagar_lanterna_varanda"]]]:
		var tipo_nome: String = String(tipo_ciclo[0])
		if not por_tipo.has(tipo_nome):
			ok(false, "inspecao %s: objeto existe" % tipo_nome)
			continue
		var peca: Node3D = por_tipo[tipo_nome]
		marley.global_position = peca.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", peca)
		gp.call("_processar_inspecao", 0.7)
		var ciclo: Array = []
		for i_giro: int in (tipo_ciclo[1] as Array).size():
			gp.call("_girar_inspecao", 1.0)
			ciclo.append(_anim(corpo))
		ok(ciclo == tipo_ciclo[1],
			"inspecao %s onda13: %s" % [tipo_nome, str(ciclo)])
		gp.call("_encerrar_inspecao", true)
	# Caderno nona visita acumulada: le a carta da varanda.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 8:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 7:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "ler_carta_varanda",
			"inspecao caderno 9a visita: carta (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	# Encerrar para a segura da onda 13 (olhar rua mureta).
	if por_tipo.has("janela"):
		var janela_peca: Node3D = por_tipo["janela"]
		marley.global_position = janela_peca.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", janela_peca)
		gp.call("_processar_inspecao", 0.7)
		for i_giro2: int in 12:
			gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "olhar_rua_mureta",
			"inspecao janela: olha rua mureta (%s)" % _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "olhar_rua_mureta",
			"inspecao: segura onda13 nao vaza (%s)" % _anim(corpo))

	# Cafe na janela: expectativa no apoiar, contentamento beber.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	gp.call("_processar_rota", 2.2, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "distracao",
		"cafe: distracao no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "expectativa",
		"cafe: expectativa no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_cafe", 3.0)  # beber
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"cafe: relaxamento no beber (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "contentamento",
		"cafe: contentamento no beber (%s)"
		% String(corpo.get("expressao_atual")))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio expectativa entre sintonias; recompor contentamento.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 10.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 3.6, marley.global_position)
	gp.call("_processar_rota", 5.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "perplexidade",
		"radio: perplexidade (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "expectativa",
		"radio: expectativa (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 16.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.2, marley.global_position)
	gp.call("_processar_rota", 1.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "realizacao",
		"recompor: realizacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 0.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "contentamento",
		"recompor: contentamento (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: luz do rosto na taxa do nivel (Baixa).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	var luz_rosto: OmniLight3D = gp.get("_luz_rosto")
	if luz_rosto != null:
		luz_rosto.light_energy = 0.0
	gp.set("_luz_rosto_escrita_t", 0.0)
	var luz0: int = int(gp.get("_luz_rosto_escritas"))
	for i_luz: int in 6:
		gp.call("_atualizar_sistemas", 0.016, "casa")
	var escritas_luz: int = int(
		gp.get("_luz_rosto_escritas")) - luz0
	ok(escritas_luz >= 1 and escritas_luz <= 3,
		"perf: luz rosto Baixa 0,05s (%d escritas em 6)"
		% escritas_luz)
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Item agua: sossego depois do relaxamento; sintomas receio.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	gp.call("_processar_rota", 15.0, marley.global_position)
	gp.call("_processar_rota", 5.6, marley.global_position)
	gp.call("_processar_rota", 6.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"item: agua relaxamento (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "sossego",
		"item: agua sossego (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_ao_sintomas_mudaram", {"faixa": "exposto"})
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.0, marley.global_position)
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "distracao",
		"sintomas: distracao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "receio",
		"sintomas: receio (%s)"
		% String(corpo.get("expressao_atual")))

	# Suprimento comida: realizacao -> apreco.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	gp.call("_processar_rota", 3.7, marley.global_position)
	gp.call("_processar_rota", 6.0, marley.global_position)
	gp.call("_processar_rota", 6.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "realizacao",
		"suprimento comida: realizacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "apreco",
		"suprimento comida: apreco (%s)"
		% String(corpo.get("expressao_atual")))

	# Tiros do Farol: empenho -> atencao.
	gp.set("_etapa", 13)  # FAROL
	gp.call("_iniciar_tiros_farol")
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 1.5, marley.global_position)
	gp.call("_processar_rota", 0.9, marley.global_position)
	gp.call("_processar_rota", 0.6, marley.global_position)
	gp.call("_processar_rota", 1.6, marley.global_position)
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "empenho",
		"tiros: empenho (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "atencao",
		"tiros: atencao (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: HUD canhoto/digitando/daltonismo assentados.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_analogico_canhoto", true)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_canhoto: int in 10:
			hud.call("definir_analogico_canhoto", true)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD canhoto assentado nao reescreve")
		hud.call("definir_analogico_canhoto", false)
		hud.call("definir_whats_digitando", true)
		hud.set("_whats_digitando_t", 0.5)
		hud.set("_whats_digitando_pontos", 2)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_dig: int in 10:
			hud.call("definir_whats_digitando", true)
		ok(int(hud.get("escritas_hud")) == escritas1
			and absf(float(hud.get("_whats_digitando_t")) - 0.5) < 0.001
			and int(hud.get("_whats_digitando_pontos")) == 2,
			"perf: HUD digitando assentado nao reseta pontos")
		hud.call("definir_whats_digitando", false)
		hud.call("definir_modo_daltonismo", true)
		var escritas2: int = int(hud.get("escritas_hud"))
		for i_dalt: int in 10:
			hud.call("definir_modo_daltonismo", true)
		ok(int(hud.get("escritas_hud")) == escritas2,
			"perf: HUD daltonismo assentado nao reaplica")
		hud.call("definir_modo_daltonismo", false)
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera alvo/teto/piso assentados.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_alvo", marley)
		var alvo0: int = int(rig.get("escritas_alvo_cam"))
		for i_alvo: int in 10:
			rig.call("definir_alvo", marley)
		ok(int(rig.get("escritas_alvo_cam")) == alvo0,
			"perf: camera alvo assentado nao reescreve")
		rig.call("definir_teto", 3.0)
		var teto0: int = int(rig.get("escritas_teto_cam"))
		for i_teto: int in 10:
			rig.call("definir_teto", 3.0)
		ok(int(rig.get("escritas_teto_cam")) == teto0,
			"perf: camera teto assentado nao reescreve")
		rig.call("definir_piso", 0.0)
		var piso0: int = int(rig.get("escritas_piso_cam"))
		for i_piso: int in 10:
			rig.call("definir_piso", 0.0)
		ok(int(rig.get("escritas_piso_cam")) == piso0,
			"perf: camera piso assentado nao reescreve")
	else:
		ok(false, "perf: rig presente")

	print("QA SISTEMAS14: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
