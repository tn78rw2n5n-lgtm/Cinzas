extends Node
## QA Onda 13 (24h) — integracao das animacoes/expressoes/gestos
## da onda 12 no gameplay/cutscenes/voz/perf: remap garagem/
## carro, casa em sequencia (pano/lencol), ouvinte (balde/
## varal), cafe distracao/relaxamento, inspecao dos 10
## objetos com ciclos estendidos, capitulo com expressoes
## da onda 12, 8 emocoes de voz novas e tetos de CPU por
## nivel (flicker da TV) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas13.tscn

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
		"qa_24h_sistemas13")

	# --- Voz: 8 emocoes da onda 12 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Terminei e ficou bom, ficou pronto do meu jeito.",
				"realizacao"],
			["MARLEY: Que alívio bom aqui, soltei o ar de vez.",
				"desafogo"],
			["MARLEY: Tô empenhado nisso aqui, foco total nessa tarefa.",
				"empenho"],
			["MARLEY: Viajei olhando pra longe, perdi o fio da conversa.",
				"distracao"],
			["MARLEY: Não entendi nada disso, fiquei perplexo com isso.",
				"perplexidade"],
			["MARLEY: Cuidando com todo zelo, com zelo em cada canto.",
				"zelo"],
			["MARLEY: Tô afobado demais aqui, fazendo tudo de uma vez.",
				"afobacao"],
			["MARLEY: Tô relaxado demais aqui, ombros soltos de vez.",
				"relaxamento"],
			["MARLEY: (realizado) Pronto.", "realizacao"],
			["MARLEY: (aliviado) Ufa.", "desafogo"],
			["MARLEY: (empenhado) Vai.", "empenho"],
			["MARLEY: (distraído) Hã?", "distracao"],
			["MARLEY: (perplexo) Como?", "perplexidade"],
			["MARLEY: (zeloso) Guarda.", "zelo"],
			["MARLEY: (afobado) Bora!", "afobacao"],
			["MARLEY: (relaxado) Calma.", "relaxamento"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem relaxamento, ele volta.") != "relaxamento",
		"voz: sem relaxamento nao vira relaxamento")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["realizacao", "desafogo", "empenho",
			"distracao", "perplexidade", "zelo",
			"afobacao", "relaxamento"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + cache visual + ambiente/trilha ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["flicker_tv_s"]) - 0.05) < 0.001
		and absf(float(tabela[1]["flicker_tv_s"]) - 0.025) < 0.001
		and absf(float(tabela[2]["flicker_tv_s"])) < 0.001,
		"perf: tabela flicker TV por nivel")
	var cores: Dictionary = Visual.cores_status(false)
	var estado_cache: Dictionary = Visual.estado_cache()
	ok(cores.size() == 3
		and int(estado_cache.get("cores_status", 0)) >= 1
		and estado_cache.has("malhas")
		and estado_cache.has("perfis_atmosfera"),
		"perf: estado cache enxerga cores/malhas/perfis (%s)"
		% str(estado_cache))
	Visual.limpar_cache()
	ok(int(Visual.estado_cache().get("cores_status", -1)) == 0,
		"perf: limpar cache solta cores de status")
	var ambiente: Node = Audio.criar_ambiente_cidade()
	add_child(ambiente)
	ambiente.call("definir_era_area", true, "casa", 0.45)
	var era0: int = int(ambiente.get("escritas_era_area"))
	for i_era: int in 10:
		ambiente.call("definir_era_area", true, "casa", 0.45)
	ok(int(ambiente.get("escritas_era_area")) == era0,
		"perf: ambiente era/area assentada nao remonta")
	ambiente.queue_free()
	var trilha: Node = Audio.criar_trilha_noite()
	add_child(trilha)
	trilha.set("_duck", 0.35)
	trilha.call("definir_dialogo", true)
	var dialogo0: int = int(trilha.get("escritas_dialogo_trilha"))
	for i_dialogo: int in 10:
		trilha.call("definir_dialogo", true)
	ok(int(trilha.get("escritas_dialogo_trilha")) == dialogo0,
		"perf: trilha dialogo assentado nao acorda")
	trilha.queue_free()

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

	# Remap do diretor pras animacoes da onda 12.
	for par2: Array in [
			["marley", "abrir_garagem",
				"abrir_porta_garagem_manual"],
			["marley", "fechar_garagem",
				"fechar_porta_garagem_manual"],
			["amaric", "abrir_carro",
				"abrir_porta_carro_garagem"],
			["amaric", "fechar_carro",
				"fechar_porta_carro_garagem"],
			["marley", "sentar_carro",
				"sentar_banco_carro"],
			["marley", "levantar_carro",
				"levantar_banco_carro"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])
	corpo.set("sentado", false)

	# Casa da Marquise em sequencia (onda 13):
	# conferir hora->limpar maos->dobrar lencol.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "conferir_hora_relogio")
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(marquise) == "limpar_maos_pano_garagem",
		"casa: limpa as maos (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "dobrar_lencol_lavanderia",
		"casa: dobra o lencol (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 12.
	for par3: Array in [
			["MARLEY: (realizado) Pronto.", "expr_realizacao"],
			["MARLEY: (aliviado) Ufa.", "expr_desafogo"],
			["MARLEY: (empenhado) Vai.", "expr_empenho"],
			["MARLEY: (distraído) Hã?", "expr_distracao"],
			["MARLEY: (perplexo) Como?", "expr_perplexidade"],
			["MARLEY: (zeloso) Guarda.", "expr_zelo"],
			["MARLEY: (afobado) Bora!", "expr_afobacao"],
			["MARLEY: (relaxado) Calma.", "expr_relaxamento"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["AMARIC: Vem pra garagem um pouco.", "vem_garagem"],
			["AMARIC: Traz a ferramenta pra mim.",
				"traz_ferramenta"],
			["MARLEY: Segura a escada aí.", "segura_escada"],
			["AMARIC: Olha o pneu, Marley.", "olha_pneu"],
			["MARQUISE: Fecha a garagem quando sair.",
				"fecha_garagem_gesto"],
			["MARQUISE: Vem pra lavanderia um pouco.",
				"vem_lavanderia"],
			["MARQUISE: Estende a roupa pra mim.",
				"estende_roupa_gesto"],
			["JOSIAS: Desliga a máquina, filha.",
				"desliga_maquina_gesto"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 12 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_realizacao", "realizacao"],
			["gesto:marley:expr_desafogo", "desafogo"],
			["gesto:marley:expr_empenho", "empenho"],
			["gesto:marley:expr_distracao", "distracao"],
			["gesto:marley:expr_perplexidade", "perplexidade"],
			["gesto:marley:expr_zelo", "zelo"],
			["gesto:marley:expr_afobacao", "afobacao"],
			["gesto:marley:expr_relaxamento", "relaxamento"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: agua sentado, Josias oculos, Marquise varal.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var bolo_ok: bool = false
	var jornal_ok: bool = false
	var xicara_ok: bool = false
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
		if _anim(amaric) == "beber_agua_criado_mudo":
			bolo_ok = true
		if _anim(josias) == "guardar_oculos_criado_mudo":
			jornal_ok = true
		if _anim(marquise) in ["torcer_pano_balde",
				"sacudir_lencol_varal",
				"prender_prendedor_varal"]:
			xicara_ok = true
	ok(bolo_ok, "ouvinte: bebe agua sentado a mesa")
	ok(jornal_ok, "ouvinte: Josias guarda os oculos")
	ok(xicara_ok, "ouvinte: Marquise balde/varal/prendedor")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: nostalgia -> descanso -> sono -> relaxa.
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
	ok(String(corpo.get("expressao_atual")) == "descanso",
		"exploracao: descanso assentado (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "aconchego",
		"exploracao: aconchego assentado (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "sonolencia",
		"exploracao: sonolencia assentada (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"exploracao: relaxamento assentado (%s)"
		% String(corpo.get("expressao_atual")))

	# Inspecao onda 12 nos 10 objetos (ciclos estendidos).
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
					"limpar_maos_pano_garagem"]],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor",
					"olhar_ceu_noite",
					"pentear_cabelo_espelho",
					"pendurar_camisa_cabide_lavanderia"]],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira",
					"chamar_cachorro_quintal",
					"acenar_janela_rua",
					"encher_balde_tanque"]],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo",
					"soprar_cafe_xicara", "lavar_xicara_pia",
					"beber_agua_criado_mudo",
					"por_copo_criado_mudo",
					"torcer_pano_balde"]],
			["janela",
				["abrir_cortina", "fechar_persiana",
					"limpar_janela", "olhar_janela_noite",
					"borrifar_agua_planta",
					"acender_luz_quintal",
					"apontar_estrela_ceu",
					"olhar_rua_janela",
					"fechar_tranca_janela",
					"sacudir_lencol_varal",
					"prender_prendedor_varal"]],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso",
					"anotar_recado_geladeira",
					"procurar_lanterna_gaveta",
					"procurar_chave_fenda_caixa"]],
			["caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado",
					"abrir_caixa_papelao",
					"fechar_caixa_papelao",
					"dobrar_toalha_mesa",
					"dobrar_pijama_cama",
					"abrir_caixa_ferramentas",
					"fechar_caixa_ferramentas"]],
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
					"lixar_madeira_bancada"]],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras",
					"anotar_recado_geladeira",
					"ler_jornal_sentado",
					"conferir_hora_relogio",
					"tirar_prendedor_varal"]],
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
					"desligar_maquina_lavar"]]]:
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
			"inspecao %s onda12: %s" % [tipo_nome, str(ciclo)])
		gp.call("_encerrar_inspecao", true)
	# Caderno oitava visita acumulada: dobra o lencol.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 7:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 6:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "dobrar_lencol_lavanderia",
			"inspecao caderno 8a visita: lencol (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	# Encerrar para o loop da onda 12 (sacudir lencol).
	if por_tipo.has("janela"):
		var janela_peca: Node3D = por_tipo["janela"]
		marley.global_position = janela_peca.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", janela_peca)
		gp.call("_processar_inspecao", 0.7)
		for i_giro2: int in 10:
			gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "sacudir_lencol_varal",
			"inspecao janela: sacode lencol (%s)" % _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "sacudir_lencol_varal",
			"inspecao: loop onda12 nao vaza (%s)" % _anim(corpo))

	# Perf: flicker da TV na taxa do nivel (Baixa).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	gp.set("_tv_flicker_t", 2.0)
	gp.set("_tv_flicker_escrita_t", 0.0)
	var flicker0: int = int(gp.get("_tv_flicker_escritas"))
	for i_flicker: int in 6:
		gp.call("_processar_tv_flicker", 0.016)
	var escritas_flicker: int = int(
		gp.get("_tv_flicker_escritas")) - flicker0
	ok(escritas_flicker >= 1 and escritas_flicker <= 3,
		"perf: flicker TV Baixa 0,05s (%d escritas em 6)"
		% escritas_flicker)
	gp.set("_tv_flicker_t", 0.0)
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Cafe na janela: distracao no apoiar, relaxa no beber.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "devaneio",
		"cafe: devaneio no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 2.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "quietude",
		"cafe: quietude no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "distracao",
		"cafe: distracao no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_cafe", 3.0)  # beber
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"cafe: relaxamento no beber (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_cafe", 6.0)  # peitoril
	gp.call("_processar_cafe", 3.0)  # frio
	gp.call("_processar_cafe", 3.0)  # casaco
	gp.call("_processar_rota", 1.8, marley.global_position)
	ok(String(gp.get("_cafe_fase")) == "casaco"
		and _anim(corpo) == "vestir_casaco"
		and String(corpo.get("expressao_atual")) == "aconchego",
		"cafe: casaco aconchego (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_processar_rota", 0.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "abrigo",
		"cafe: casaco abrigo (%s)"
		% String(corpo.get("expressao_atual")))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio perplexidade entre sintonias; recompor realizacao.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 10.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "inquietacao",
		"radio: inquietacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "aguardo",
		"radio: aguardo (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 5.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "perplexidade",
		"radio: perplexidade (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 16.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "mansidao",
		"recompor: mansidao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 2.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "quietude",
		"recompor: quietude (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "realizacao",
		"recompor: realizacao (%s)"
		% String(corpo.get("expressao_atual")))

	# Item agua: relaxamento depois da quietude; sintomas distracao.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	gp.call("_processar_rota", 15.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "leveza",
		"item: agua leveza (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 5.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "quietude",
		"item: agua quietude (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "relaxamento",
		"item: agua relaxamento (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_ao_sintomas_mudaram", {"faixa": "exposto"})
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "protecao",
		"sintomas: protecao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "aperto_peito",
		"sintomas: aperto no peito (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "aguardo",
		"sintomas: aguardo (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "distracao",
		"sintomas: distracao (%s)"
		% String(corpo.get("expressao_atual")))

	# Suprimento comida: apetite -> desvelo -> realizacao.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	ok(String(corpo.get("expressao_atual")) == "apetite",
		"suprimento comida: apetite (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.7, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "cumplicidade",
		"suprimento comida: cumplicidade (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "desvelo",
		"suprimento comida: desvelo (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "realizacao",
		"suprimento comida: realizacao (%s)"
		% String(corpo.get("expressao_atual")))

	# Tiros do Farol: protecao -> vigilia -> susto -> empenho.
	gp.set("_etapa", 13)  # FAROL
	gp.call("_iniciar_tiros_farol")
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 1.5, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "protecao",
		"tiros: protecao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 0.9, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "inquietacao",
		"tiros: inquietacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 0.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "vigilia",
		"tiros: vigilia (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "sobressalto",
		"tiros: sobressalto (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "empenho",
		"tiros: empenho (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: HUD objetivo/interacao assentados.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_objetivo", "Segue pela avenida.")
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_obj: int in 10:
			hud.call("definir_objetivo", "Segue pela avenida.")
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD objetivo assentado nao reescreve")
		hud.call("definir_interacao", "Examinar", false)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_inter: int in 10:
			hud.call("definir_interacao", "Examinar", false)
		ok(int(hud.get("escritas_hud")) == escritas1,
			"perf: HUD interacao assentada nao reescreve")
		hud.call("definir_objetivo", "")
		hud.call("definir_interacao", "", false)
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera inspecao/tamanho assentados.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_inspecao", true,
			Vector3(1.0, 1.2, -3.0), 0.55)
		var insp0: int = int(rig.get("escritas_inspecao_cam"))
		for i_insp: int in 10:
			rig.call("definir_inspecao", true,
				Vector3(1.0, 1.2, -3.0), 0.55)
		ok(int(rig.get("escritas_inspecao_cam")) == insp0,
			"perf: camera inspecao assentada nao reescreve")
		rig.call("definir_inspecao", false)
		rig.call("definir_inspecao_tamanho", 0.2)
		var tam0: int = int(rig.get("escritas_inspecao_tamanho"))
		for i_tam: int in 10:
			rig.call("definir_inspecao_tamanho", 0.2)
		ok(int(rig.get("escritas_inspecao_tamanho")) == tam0,
			"perf: camera tamanho inspecao assentado")
	else:
		ok(false, "perf: rig presente")

	print("QA SISTEMAS13: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
