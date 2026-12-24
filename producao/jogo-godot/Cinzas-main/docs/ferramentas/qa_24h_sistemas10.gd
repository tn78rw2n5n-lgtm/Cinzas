extends Node
## QA Onda 10 (24h) — integracao das animacoes/expressoes/gestos
## da onda 9 no gameplay/cutscenes/voz/perf: remap caixa/prato,
## cozinha em sequencia (arroz/sopa/suco), ouvinte (sopa/receita/
## lista/assadeira/cebola/salada), cafe pertencimento, inspecao
## dos 10 objetos com ciclos estendidos, capitulo com expressoes
## da onda 9, 8 emocoes de voz novas e tetos de CPU por nivel
## (celular na mao) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas10.tscn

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
		"qa_24h_sistemas10")

	# --- Voz: 8 emocoes da onda 9 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Tô empolgado demais, bora comemorar isso.",
				"entusiasmo"],
			["MARLEY: Não sei se vou, deixa eu pensar um pouco.",
				"hesitacao"],
			["MARLEY: Fica atrás de mim, eu te protejo aqui.",
				"protecao"],
			["MARLEY: Vou sentir saudade daqui, fica bem por aqui.",
				"despedida"],
			["KAICK: Te ver de novo aqui, você tá vivo mesmo.",
				"reencontro"],
			["MARLEY: Que cheiro bom de comida, abriu meu apetite.",
				"apetite"],
			["MARLEY: Só descansar um pouco, respirar e descansar.",
				"descanso"],
			["MARLEY: Aqui é meu lugar, essa casa é minha.",
				"pertencimento"],
			["MARLEY: (entusiasmado) Bora!", "entusiasmo"],
			["MARLEY: (hesitante) Talvez.", "hesitacao"],
			["MARLEY: (protetora) Fica aqui.", "protecao"],
			["MARLEY: (se despedindo) Até logo.", "despedida"],
			["KAICK: (de reencontro) É você!", "reencontro"],
			["MARLEY: (com apetite) Chega.", "apetite"],
			["MARLEY: (descansada) Pronto.", "descanso"],
			["MARLEY: (pertencente) É aqui.", "pertencimento"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem entusiasmo, ele volta.") != "entusiasmo",
		"voz: sem entusiasmo nao vira entusiasmo")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["entusiasmo", "hesitacao", "protecao",
			"despedida", "reencontro", "apetite", "descanso",
			"pertencimento"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + perfil leitura + intensidade ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["celular_mao_s"]) - 0.033) < 0.001
		and absf(float(tabela[1]["celular_mao_s"]) - 0.016) < 0.001
		and absf(float(tabela[2]["celular_mao_s"])) < 0.001,
		"perf: tabela celular mao por nivel")
	var perfil_a: Dictionary = Visual.perfil_atmosfera_leitura(
		"antes", 1)
	var perfil_b: Dictionary = Visual.perfil_atmosfera_leitura(
		"antes", 1)
	ok(perfil_a.is_read_only() and perfil_a == perfil_b
		and perfil_a.size() > 10,
		"perf: perfil atmosfera leitura somente-leitura (%d chaves)"
		% perfil_a.size())
	var ambiente: Node = Audio.criar_ambiente_cidade()
	add_child(ambiente)
	for i_int: int in 10:
		ambiente.call("definir_intensidade", 0.55)
	ok(int(ambiente.get("escritas_intensidade")) == 1,
		"perf: intensidade assentada nao reescreve (%d)"
		% int(ambiente.get("escritas_intensidade")))
	ambiente.queue_free()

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

	# Remap do diretor pras animacoes da onda 9.
	for par2: Array in [
			["marquise", "pegar_prato", "pegar_prato_armario"],
			["marley", "procurar_caixa", "abrir_caixa_papelao"],
			["marley", "segurar_caixa", "carregar_caixa_papelao"],
			["marley", "pegar_caixa_chao", "pegar_caixa_papelao"],
			["marley", "colocar_caixa_chao", "pousar_caixa_papelao"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])

	# Cozinha da Marquise em sequencia (onda 9):
	# talher->arroz->prova; travessa->sopa->tigela->suco.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "pegar_talher_gaveta")
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "mexer_arroz_panela",
		"cozinha: mexe o arroz (%s)" % _anim(marquise))
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "provar_arroz_colher",
		"cozinha: prova o arroz (%s)" % _anim(marquise))
	gp.call("_animacao", "marquise", "por_travessa_mesa")
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "servir_sopa_tigela",
		"cozinha: serve a sopa (%s)" % _anim(marquise))
	gp.call("_processar_rota", 4.2, marley.global_position)
	ok(_anim(marquise) == "passar_tigela_mesa",
		"cozinha: passa a tigela (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "abrir_garrafa_suco",
		"cozinha: abre o suco (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.4, marley.global_position)
	ok(_anim(marquise) == "servir_suco_copo",
		"cozinha: serve o suco (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 9.
	for par3: Array in [
			["MARLEY: (entusiasmado) Bora!", "expr_entusiasmo"],
			["MARLEY: (hesitante) Talvez.", "expr_hesitacao"],
			["MARLEY: (protetor) Fica.", "expr_protecao"],
			["MARLEY: (de despedida) Até.", "expr_despedida"],
			["KAICK: (de reencontro) É você!", "expr_reencontro"],
			["MARLEY: (com apetite) Chega.", "expr_apetite"],
			["MARLEY: (descansado) Pronto.", "expr_descanso"],
			["MARLEY: (com pertencimento) Aqui.",
				"expr_pertencimento"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARQUISE: Vem pra cozinha, filho.", "vem_cozinha"],
			["MARQUISE: Prova isso aqui.", "prova_isso"],
			["MARQUISE: Serve a sopa pra ele.", "serve_sopa"],
			["AMARIC: Brinda comigo, vai.", "brinda_comigo"],
			["MARQUISE: Senta na cozinha um pouco.",
				"senta_cozinha"],
			["MARLEY: Guarda a caixa ali.", "guarda_caixa"],
			["AMARIC: Vem pro quintal ver.", "vem_quintal"],
			["MARQUISE: Olha a receita pra mim.", "olha_receita"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 9 vira emocao de voz propria (+ cache).
	for par5: Array in [
			["gesto:marley:expr_entusiasmo", "entusiasmo"],
			["gesto:marley:expr_hesitacao", "hesitacao"],
			["gesto:marley:expr_protecao", "protecao"],
			["gesto:marley:expr_despedida", "despedida"],
			["gesto:kaick:expr_reencontro", "reencontro"],
			["gesto:marley:expr_apetite", "apetite"],
			["gesto:marley:expr_descanso", "descanso"],
			["gesto:marley:expr_pertencimento", "pertencimento"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])
	var emocao_hits0: int = int(gp.get("_cache_emocao_acao_hits"))
	gp.call("_emocao_da_acao", "gesto:marley:expr_entusiasmo")
	ok(int(gp.get("_cache_emocao_acao_hits")) > emocao_hits0,
		"perf: cache emocao da acao acerta")

	# Cache de expressao promove o hit (LRU): a fala tocada
	# sobrevive ao despejo da metade antiga.
	var cache_expr: Dictionary = gp.get("_cache_expr_fala")
	while cache_expr.size() < 64:
		gp.call("_expressao_da_fala",
			"MARLEY: Enchimento onda10 %d." % cache_expr.size())
	gp.call("_expressao_da_fala", "MARLEY: Fala LRU onda10 alvo.")
	for i_lru: int in 31:
		gp.call("_expressao_da_fala",
			"MARLEY: LRU onda10 a %d." % i_lru)
	gp.call("_expressao_da_fala", "MARLEY: Fala LRU onda10 alvo.")
	for i_lru2: int in 32:
		gp.call("_expressao_da_fala",
			"MARLEY: LRU onda10 c %d." % i_lru2)
	var expr_hits0: int = int(gp.get("_cache_expr_fala_hits"))
	gp.call("_expressao_da_fala", "MARLEY: Fala LRU onda10 alvo.")
	ok(int(gp.get("_cache_expr_fala_hits")) > expr_hits0
		and cache_expr.size() <= 64,
		"perf: cache expressao promove hit (LRU, %d)"
		% cache_expr.size())
	var gesto_hits0: int = int(gp.get("_cache_gesto_fala_hits"))
	gp.call("_gesto_da_fala", "MARQUISE: Vem pra cozinha, filho.")
	ok(int(gp.get("_cache_gesto_fala_hits")) > gesto_hits0,
		"perf: cache gesto da fala acerta")

	# Ouvinte: sopa sentado, Josias receita/lista, Marquise
	# assadeira/cebola/salada em pe.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var sopa_ok: bool = false
	var josias_ok: bool = false
	var cozinha_ok: bool = false
	var falas_variadas: Array = ["Calma, pô.", "Tô aqui.",
		"Olha a TV.", "Que noite longa.", "Passa o café?",
		"O vô dormiu?", "Mãe, senta aqui.", "Pai, escuta.",
		"Depois eu conto.", "Tá tudo bem.", "Sem pressa.",
		"Olha lá fora.", "Que silêncio.", "Amanhã a gente vê.",
		"Fica mais um pouco.", "O jantar tava bom."]
	for i_fala: int in 320:
		_livre(josias)
		_livre(amaric)
		_livre(marquise)
		gp.call("_atualizar_falante",
			"MARLEY: " + String(falas_variadas[
				i_fala % falas_variadas.size()])
			+ " (%d)" % i_fala, "")
		if _anim(amaric) == "comer_sopa_sentado":
			sopa_ok = true
		if _anim(josias) in ["ler_receita_sentado",
				"anotar_lista_compras"]:
			josias_ok = true
		if _anim(marquise) in ["tirar_assadeira_forno",
				"cortar_cebola", "temperar_salada"]:
			cozinha_ok = true
	ok(sopa_ok, "ouvinte: come a sopa sentado a mesa")
	ok(josias_ok, "ouvinte: Josias receita/lista")
	ok(cozinha_ok, "ouvinte: Marquise assadeira/cebola/salada")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: nostalgia -> descanso assentado.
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
	ok(_anim(corpo) == "apoiar_parede_descanso"
		and String(corpo.get("expressao_atual")) == "nostalgia",
		"exploracao: descanso nostalgico (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "descanso",
		"exploracao: descanso assentado (%s)"
		% String(corpo.get("expressao_atual")))

	# Inspecao onda 9 nos 10 objetos (ciclos estendidos).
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
					"bater_palma_musica", "brindar_copo"], ""],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor"], ""],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira"], ""],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo"], ""],
			["janela",
				["abrir_cortina", "fechar_persiana",
					"limpar_janela", "olhar_janela_noite",
					"borrifar_agua_planta"], ""],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso"], ""],
			["caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado",
					"abrir_caixa_papelao",
					"fechar_caixa_papelao"],
				"fechar_caixa_papelao"],
			["bancada",
				["limpar_janela", "procurar_gaveta",
					"verificar_oleo_carro", "abrir_capo_carro",
					"fechar_capo_carro", "trocar_lampada",
					"passar_pano_chao", "abrir_gaveta_talheres",
					"pegar_talher_gaveta", "abrir_pote_tempero",
					"fechar_pote_tempero",
					"pendurar_casaco_cabide",
					"tirar_casaco_cabide"], ""],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras"], ""],
			["relogio",
				["trocar_lampada", "ajustar_quadro_parede",
					"fechar_armario_cozinha",
					"pegar_prato_armario",
					"guardar_prato_armario"], ""]]:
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
		gp.call("_devolver_inspecao")
		var fase_devolver: String = _anim(corpo)
		ok(ciclo == tipo_ciclo[1]
			and (String(tipo_ciclo[2]) == ""
				or fase_devolver == String(tipo_ciclo[2])),
			"inspecao %s onda9: %s devolver %s"
			% [tipo_nome, str(ciclo), fase_devolver])
		gp.call("_encerrar_inspecao", true)
	# Caderno terceira visita: le a receita sentado.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 3:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 2:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "ler_receita_sentado",
			"inspecao caderno 3a visita: receita (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	# Encerrar para a segura da onda 9 (cheirar a flor).
	if por_tipo.has("foto"):
		var foto: Node3D = por_tipo["foto"]
		marley.global_position = foto.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", foto)
		gp.call("_processar_inspecao", 0.7)
		for i_giro2: int in 4:
			gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "cheirar_flor",
			"inspecao foto: cheira a flor (%s)" % _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "cheirar_flor",
			"inspecao: segura onda9 nao vaza (%s)" % _anim(corpo))

	# Perf: celular na mao na taxa do nivel (Baixa).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	var celular: Node3D = gp.get("_celular")
	if celular != null:
		celular.visible = true
		gp.set("_celular_modo", "mao")
		gp.set("_celular_mao_t", 0.0)
		var celular_escritas0: int = int(
			gp.get("_celular_escritas"))
		for i_cel: int in 6:
			gp.call("_atualizar_celular", 0.016)
		var escritas_cel: int = int(gp.get("_celular_escritas")) \
			- celular_escritas0
		ok(escritas_cel >= 1 and escritas_cel <= 2,
			"perf: celular mao Baixa 0,033s (%d escritas em 6)"
			% escritas_cel)
	else:
		ok(false, "perf: celular presente")
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Cafe na janela: casaco com pertencimento.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_cafe", 3.0)  # beber
	gp.call("_processar_cafe", 6.0)  # peitoril
	gp.call("_processar_cafe", 3.0)  # frio
	gp.call("_processar_cafe", 3.0)  # casaco
	ok(String(gp.get("_cafe_fase")) == "casaco"
		and _anim(corpo) == "vestir_casaco"
		and String(corpo.get("expressao_atual"))
			== "pertencimento",
		"cafe: casaco pertencimento (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio hesitacao entre sintonias; recompor descanso.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 10.7, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "hesitacao",
		"radio: hesitacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 14.0, marley.global_position)
	ok(_anim(corpo) == "enxugar_rosto"
		and String(corpo.get("expressao_atual")) == "nostalgia",
		"radio: nostalgia no fim (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 16.7, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "descanso",
		"recompor: descanso (%s)"
		% String(corpo.get("expressao_atual")))

	# Item comida: satisfacao -> apetite; sintomas protecao.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "comida")
	_livre(corpo)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "cortar_pao"
		and String(corpo.get("expressao_atual")) == "satisfacao",
		"item: comida satisfacao (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "apetite",
		"item: comida apetite (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_ao_sintomas_mudaram", {"faixa": "exposto"})
	ok(String(corpo.get("expressao_atual")) == "apreensao",
		"sintomas: apreensao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "protecao",
		"sintomas: protecao (%s)"
		% String(corpo.get("expressao_atual")))

	# Suprimento comida: caixa de papelao + apetite.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	ok(_anim(corpo) == "pegar_caixa_papelao"
		and String(corpo.get("expressao_atual")) == "apetite",
		"suprimento comida: caixa apetite (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])

	# Tiros do Farol: apreensao -> protecao -> vigilia.
	gp.set("_etapa", 13)  # FAROL
	gp.call("_iniciar_tiros_farol")
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "apreensao",
		"tiros: apreensao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.5, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "protecao",
		"tiros: protecao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.5, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "vigilia",
		"tiros: vigilia (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: HUD som/progresso assentados nao reescrevem.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("mostrar_som_ambiente", "porta rangendo", -0.9)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_som: int in 10:
			hud.call("mostrar_som_ambiente", "porta rangendo", -0.8)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD som assentado nao reescreve")
		hud.call("mostrar_interagir", "Examinar")
		hud.call("definir_interacao_progresso", 0.5)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_prog: int in 10:
			hud.call("definir_interacao_progresso", 0.5)
		ok(int(hud.get("escritas_hud")) == escritas1,
			"perf: HUD progresso assentado nao reescreve")
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera foco suave/postura assentados.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_foco_suave", Vector3(1, 1, 1), 0.5)
		var foco0: int = int(rig.get("escritas_foco_suave"))
		for i_foco: int in 10:
			rig.call("definir_foco_suave", Vector3(1, 1, 1), 0.5)
		ok(int(rig.get("escritas_foco_suave")) == foco0,
			"perf: camera foco suave assentado nao reescreve")
		rig.call("definir_postura", "sentado")
		var postura0: int = int(rig.get("escritas_postura"))
		for i_post: int in 10:
			rig.call("definir_postura", "sentado")
		ok(int(rig.get("escritas_postura")) == postura0
			and absf(float(rig.call("definir_postura",
				"sentado")) - 1.08) < 0.001,
			"perf: camera postura assentada nao reescreve")
		rig.call("definir_postura", "em_pe")
		rig.call("definir_foco_suave", Vector3.ZERO, 0.0)
	else:
		ok(false, "perf: rig presente")

	# Perf: porta carregada assentada nao reescreve.
	gp.set("_carregando_porta", true)
	gp.set("_porta_pos_vista", Vector3.INF)
	var porta0: int = int(gp.get("_porta_escritas"))
	for i_porta: int in 5:
		gp.call("_process", 0.016)
	ok(int(gp.get("_porta_escritas")) - porta0 == 1,
		"perf: porta assentada 1 escrita em 5 frames (%d)"
		% (int(gp.get("_porta_escritas")) - porta0))
	gp.set("_carregando_porta", false)

	print("QA SISTEMAS10: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
