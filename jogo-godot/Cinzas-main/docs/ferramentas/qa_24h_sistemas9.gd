extends Node
## QA Onda 9 (24h) — integracao das animacoes/expressoes/gestos
## da onda 8 no gameplay/cutscenes/voz/perf: cozinha da
## Marquise (gaveta/talher/passar prato/travessa), ouvinte
## (carta/diario/bolo/jarra/mesa), cafe (armario, contemplacao,
## satisfacao, nostalgia, arrependimento), inspecao dos 10
## objetos com ciclos novos, capitulo com expressoes da onda 8,
## 8 emocoes de voz novas + cache LRU e tetos de CPU por nivel
## (luz da inspecao) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas9.tscn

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
		"qa_24h_sistemas9")

	# --- Voz: 8 emocoes da onda 8 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Que nostalgia, a casa era cheia.",
				"nostalgia"],
			["MARQUISE: Olha que bonito, que noite bonita.",
				"encanto"],
			["MARLEY: Tô apreensivo, alguma coisa tá errada.",
				"apreensao"],
			["MARLEY: Só olhando a noite, que silêncio bom.",
				"contemplacao"],
			["MARLEY: Me arrependo, devia ter voltado.",
				"arrependimento"],
			["KAICK: Não acredito que é você, é você mesmo?",
				"incredulidade"],
			["MARLEY: Tô bem agora, valeu a pena.",
				"satisfacao"],
			["MARTA: Senta aqui comigo, tá em casa aqui.",
				"acolhimento"],
			["MARLEY: (nostálgico) Olha a sala.", "nostalgia"],
			["MARQUISE: (encantada) Que lindo.", "encanto"],
			["MARLEY: (apreensiva) Cadê ele?", "apreensao"],
			["MARLEY: (contemplando) O farol.", "contemplacao"],
			["MARLEY: (arrependido) Foi mal.", "arrependimento"],
			["KAICK: (incrédulo) É você?", "incredulidade"],
			["MARLEY: (com satisfação) Chega.", "satisfacao"],
			["MARTA: (acolhedora) Vem cá.", "acolhimento"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem nostalgia, ele volta.") != "nostalgia",
		"voz: sem nostalgia nao vira nostalgia")
	# Cache LRU: hit promove; a fala tocada sobrevive ao
	# despejo da metade antiga (sem promover, cairia).
	while Audio.cache_emocao_tamanho() < 48:
		Audio.emocao_inferida("MARLEY: Enchimento onda9 %d."
			% Audio.cache_emocao_tamanho())
	Audio.emocao_inferida("MARLEY: Fala LRU onda9 alvo.")
	for i_lru: int in 23:
		Audio.emocao_inferida("MARLEY: LRU onda9 a %d." % i_lru)
	Audio.emocao_inferida("MARLEY: LRU onda9 b.")
	var hits_lru0: int = Audio.cache_emocao_hits()
	Audio.emocao_inferida("MARLEY: Fala LRU onda9 alvo.")
	ok(Audio.cache_emocao_hits() > hits_lru0,
		"perf: cache emocao promove hit (LRU)")
	for i_lru2: int in 24:
		Audio.emocao_inferida("MARLEY: LRU onda9 c %d." % i_lru2)
	var hits_lru1: int = Audio.cache_emocao_hits()
	Audio.emocao_inferida("MARLEY: Fala LRU onda9 alvo.")
	ok(Audio.cache_emocao_hits() > hits_lru1
		and Audio.cache_emocao_tamanho() <= 48,
		"perf: fala promovida sobrevive ao despejo (%d)"
		% Audio.cache_emocao_tamanho())
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["nostalgia", "encanto", "apreensao",
			"contemplacao", "arrependimento", "incredulidade",
			"satisfacao", "acolhimento"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + cores cacheadas somente-leitura ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["luz_inspecao_s"]) - 0.12) < 0.001
		and absf(float(tabela[1]["luz_inspecao_s"]) - 0.06) < 0.001
		and absf(float(tabela[2]["luz_inspecao_s"])) < 0.001,
		"perf: tabela luz inspecao por nivel")
	var cores_a: Dictionary = Visual.cores_status(true)
	var cores_b: Dictionary = Visual.cores_status(true)
	ok(cores_a.is_read_only() and cores_a == cores_b
		and cores_a.has("saude"),
		"perf: cores status cacheadas somente-leitura")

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

	# Remap do diretor pras animacoes da onda 8.
	for par2: Array in [
			["marley", "pegar_controle", "apontar_controle_tv"],
			["marquise", "pegar_travessa", "pegar_travessa_mesa"],
			["marquise", "por_travessa", "por_travessa_mesa"],
			["marley", "abrir_bolsa", "abrir_mala"],
			["marley", "fechar_bolsa", "fechar_mala"],
			["marley", "olhar_no_espelho", "olhar_espelho"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])

	# Cozinha da Marquise em sequencia (onda 8):
	# cortar->gaveta->talher; servir->passar->travessa.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "cortar_legumes")
	_livre(marquise)
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "abrir_gaveta_talheres",
		"cozinha: abre a gaveta (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "pegar_talher_gaveta",
		"cozinha: escolhe o talher (%s)" % _anim(marquise))
	gp.call("_animacao", "marquise", "servir_prato")
	_livre(marquise)
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "passar_prato_mesa",
		"cozinha: passa o prato (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "por_travessa_mesa",
		"cozinha: pousa a travessa (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 8.
	for par3: Array in [
			["MARLEY: (nostálgico) Olha.", "expr_nostalgia"],
			["MARQUISE: (encantada) Bora!", "expr_encanto"],
			["MARLEY: (apreensivo) Cadê?", "expr_apreensao"],
			["MARLEY: (contemplando) O farol.",
				"expr_contemplacao"],
			["MARLEY: (arrependida) Tá bom.",
				"expr_arrependimento"],
			["KAICK: (incrédulo) É você?",
				"expr_incredulidade"],
			["MARLEY: (com satisfação) Chega.",
				"expr_satisfacao"],
			["MARTA: (acolhedora) Vem.", "expr_acolhimento"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARQUISE: Vem jantar, filho.", "chama_jantar"],
			["MARQUISE: Senta na mesa, anda.", "senta_mesa"],
			["AMARIC: Me passa isso aí.", "passa_isso"],
			["MARLEY: Olha a foto, pai.", "olha_foto"],
			["JOSIAS: Escuta o rádio um pouco.", "escuta_radio"],
			["MARQUISE: Fecha a porta, Marley.",
				"fecha_porta_gesto"],
			["AMARIC: Vem pra varanda ver.", "vem_varanda"],
			["MARQUISE: Cuida do papagaio pra mim.",
				"cuida_papagaio"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 8 vira emocao de voz propria (+ cache).
	for par5: Array in [
			["gesto:marley:expr_nostalgia", "nostalgia"],
			["gesto:marquise:expr_encanto", "encanto"],
			["gesto:marley:expr_apreensao", "apreensao"],
			["gesto:marley:expr_contemplacao", "contemplacao"],
			["gesto:marley:expr_arrependimento", "arrependimento"],
			["gesto:kaick:expr_incredulidade", "incredulidade"],
			["gesto:marley:expr_satisfacao", "satisfacao"],
			["gesto:marta:expr_acolhimento", "acolhimento"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])
	var emocao_hits0: int = int(gp.get("_cache_emocao_acao_hits"))
	gp.call("_emocao_da_acao", "gesto:marley:expr_nostalgia")
	ok(int(gp.get("_cache_emocao_acao_hits")) > emocao_hits0,
		"perf: cache emocao da acao acerta")

	# Ouvinte: carta/diario sentado, bolo/jarra/mesa em pe.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var carta_ok: bool = false
	var diario_ok: bool = false
	var cozinha_ok: bool = false
	var falas_variadas: Array = ["Calma, pô.", "Tô aqui.",
		"Olha a TV.", "Que noite longa.", "Passa o café?",
		"O vô dormiu?", "Mãe, senta aqui.", "Pai, escuta.",
		"Depois eu conto.", "Tá tudo bem.", "Sem pressa.",
		"Olha lá fora.", "Que silêncio.", "Amanhã a gente vê.",
		"Fica mais um pouco.", "O jantar tava bom."]
	for i_fala: int in 240:
		_livre(josias)
		_livre(amaric)
		_livre(marquise)
		gp.call("_atualizar_falante",
			"MARLEY: " + String(falas_variadas[
				i_fala % falas_variadas.size()])
			+ " (%d)" % i_fala, "")
		if _anim(amaric) == "ler_carta_sentado":
			carta_ok = true
		if _anim(josias) in ["ler_carta_sentado",
				"escrever_diario"]:
			diario_ok = true
		if _anim(marquise) in ["fatiar_bolo",
				"encher_jarra_agua", "arrumar_mesa_jantar"]:
			cozinha_ok = true
	ok(carta_ok, "ouvinte: le a carta sentado a mesa")
	ok(diario_ok, "ouvinte: Josias carta/diario")
	ok(cozinha_ok, "ouvinte: Marquise bolo/jarra/mesa em pe")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Pegar cafe: abre o armario antes da xicara.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", false)
	gp.set("_cafe_fase", "")
	gp.set("_inspecao_fase", "")
	gp.set("_saida_exploracao_t", -1.0)
	marley.global_position = gp.call("_ponto_cafe")
	_livre(corpo)
	gp.call("_interagir_exploracao")
	ok(_anim(corpo) == "abrir_armario_cozinha",
		"cafe: abre o armario (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 1.8, marley.global_position)
	ok(_anim(corpo) == "pegar_copo_armario",
		"cafe: pega a xicara depois (%s)" % _anim(corpo))

	# Escada com cafe parado: contemplacao.
	gp.set("_com_cafe", true)
	gp.set("_escada_parado_t", 2.1)
	gp.set("_escada_escuta_feita", false)
	marley.velocity = Vector3.ZERO
	marley.global_position.y = 1.2
	gp.set("_y_anterior_exploracao", 1.2)
	gp.set("_andar_casa", 1)
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "segurar_xicara_janela"
		and String(corpo.get("expressao_atual"))
			== "contemplacao",
		"escada cafe: contemplacao no degrau (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.set("_com_cafe", false)
	marley.global_position.y = 0.0
	gp.set("_y_anterior_exploracao", 0.0)

	# Descanso pos-janta com nostalgia.
	gp.set("_andar_casa", 0)
	gp.set("_exploracao_parado_t", 8.5)
	gp.set("_exploracao_descanso_feito", false)
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "apoiar_parede_descanso"
		and String(corpo.get("expressao_atual"))
			== "nostalgia",
		"exploracao: descanso nostalgico (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])

	# Inspecao onda 8 nos 10 objetos.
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
			["instrumento", "tirar_violao_suporte",
				"dedilhar_violao",
				["dedilhar_violao", "afinar_violao",
					"bater_palma_musica"],
				"pousar_violao", "encanto"],
			["foto", "pegar_foto_moldura", "olhar_fotografia",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede"],
				"guardar_fotografia", "nostalgia"],
			["animal", "papagaio_mao",
				"oferecer_semente_papagaio",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio"],
				"assobiar_papagaio", "encanto"],
			["xicara", "", "segurar_xicara_janela",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela"],
				"guardar_copo_armario", "satisfacao"],
			["janela", "abrir_janela", "olhar_janela_noite",
				["abrir_cortina", "fechar_persiana"],
				"fechar_janela", "nostalgia"],
			["caderno", "pegar_caderno", "",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario"],
				"guardar_livro_estante", "contemplacao"],
			["caixinha", "pegar_caixinha", "abrir_caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado"],
				"", "arrependimento"],
			["bancada", "apoiar_bancada", "apoiar_bancada",
				["limpar_janela", "procurar_gaveta",
					"verificar_oleo_carro",
					"abrir_capo_carro", "fechar_capo_carro",
					"trocar_lampada", "passar_pano_chao",
					"abrir_gaveta_talheres",
					"pegar_talher_gaveta"],
				"", "apreensao"],
			["mural", "", "pendurar_quadro",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado"],
				"", "nostalgia"],
			["relogio", "examinar_relogio", "examinar_relogio",
				["trocar_lampada", "ajustar_quadro_parede",
					"fechar_armario_cozinha"],
				"fechar_armario_cozinha",
				"incredulidade"]]:
		var tipo_nome: String = String(tipo_ciclo[0])
		if not por_tipo.has(tipo_nome):
			ok(false, "inspecao %s: objeto existe" % tipo_nome)
			continue
		var peca: Node3D = por_tipo[tipo_nome]
		marley.global_position = peca.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", peca)
		var fase_pegar: String = _anim(corpo)
		var expr_insp: String = String(
			corpo.get("expressao_atual"))
		gp.call("_processar_inspecao", 0.7)
		var fase_examinar: String = _anim(corpo)
		var ciclo: Array = []
		for i_giro: int in (tipo_ciclo[3] as Array).size():
			gp.call("_girar_inspecao", 1.0)
			ciclo.append(_anim(corpo))
		gp.call("_devolver_inspecao")
		var fase_devolver: String = _anim(corpo)
		ok((String(tipo_ciclo[1]) == ""
				or fase_pegar == String(tipo_ciclo[1]))
			and (String(tipo_ciclo[2]) == ""
				or fase_examinar == String(tipo_ciclo[2]))
			and ciclo == tipo_ciclo[3]
			and (String(tipo_ciclo[4]) == ""
				or fase_devolver == String(tipo_ciclo[4]))
			and expr_insp == String(tipo_ciclo[5]),
			"inspecao %s onda8: %s/%s/%s/%s expr %s"
			% [tipo_nome, fase_pegar, fase_examinar,
				str(ciclo), fase_devolver, expr_insp])
		gp.call("_encerrar_inspecao", true)
	# Caderno segunda visita: escreve no diario.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", caderno)
		gp.call("_processar_inspecao", 0.7)
		ok(_anim(corpo) == "escrever_diario",
			"inspecao caderno 2a visita: diario (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)

	# Perf: luz da inspecao na taxa do nivel (Baixa).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	if por_tipo.has("foto"):
		var foto_luz: Node3D = por_tipo["foto"]
		marley.global_position = foto_luz.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", foto_luz)
		gp.set("_luz_inspecao_t", 0.0)
		var luz_escritas0: int = int(
			gp.get("_luz_inspecao_escritas"))
		for i_luz: int in 6:
			gp.call("_processar_inspecao", 0.016)
		ok(int(gp.get("_luz_inspecao_escritas"))
				- luz_escritas0 == 1,
			"perf: luz inspecao Baixa 0,12s (%d escritas)"
			% (int(gp.get("_luz_inspecao_escritas"))
				- luz_escritas0))
		gp.call("_encerrar_inspecao", true)
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Cafe na janela: contemplacao/satisfacao/nostalgia/
	# arrependimento nas fases.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(_anim(corpo) == "janela_apoiar"
		and String(corpo.get("expressao_atual"))
			== "contemplacao",
		"cafe: apoiar contemplando (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "beber"
		and String(corpo.get("expressao_atual"))
			== "satisfacao",
		"cafe: gole satisfeito (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_cafe", 6.0)
	ok(String(gp.get("_cafe_fase")) == "peitoril"
		and _anim(corpo) == "apoiar_xicara_peitoril"
		and String(corpo.get("expressao_atual"))
			== "nostalgia",
		"cafe: peitoril nostalgico (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)
	gp.call("_processar_cafe", 3.0)
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "persiana"
		and _anim(corpo) == "fechar_persiana"
		and String(corpo.get("expressao_atual"))
			== "arrependimento",
		"cafe: persiana arrependida (%s)" % _anim(corpo))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio apreensao -> nostalgia; recompor arrependimento.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	ok(String(corpo.get("expressao_atual")) == "apreensao",
		"radio: apreensao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 24.5, marley.global_position)
	ok(_anim(corpo) == "enxugar_rosto"
		and String(corpo.get("expressao_atual"))
			== "nostalgia",
		"radio: nostalgia no fim (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 7.2, marley.global_position)
	ok(_anim(corpo) == "assoar_nariz"
		and String(corpo.get("expressao_atual"))
			== "arrependimento",
		"recompor: arrependimento (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])

	# Item usado: satisfacao/arrependimento no corpo.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "comida")
	_livre(corpo)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "cortar_pao"
		and String(corpo.get("expressao_atual"))
			== "satisfacao",
		"item: comida satisfacao (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	_livre(corpo)
	gp.call("_ao_item_usado", "bandagem")
	_livre(corpo)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "fazer_curativo"
		and String(corpo.get("expressao_atual"))
			== "arrependimento",
		"item: kit arrependimento (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	# Sintomas: apreensao no aviso.
	gp.call("_ao_sintomas_mudaram", {"faixa": "exposto"})
	ok(String(corpo.get("expressao_atual")) == "apreensao",
		"sintomas: apreensao (%s)"
		% String(corpo.get("expressao_atual")))

	# Suprimento foto: nostalgia; comida satisfacao.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "foto")
	ok(_anim(corpo) == "pegar_foto_moldura"
		and String(corpo.get("expressao_atual"))
			== "nostalgia",
		"suprimento foto: moldura nostalgica (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])

	# Perf: HUD direcao assentada nao reescreve.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_direcao_fala", 0.9)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_dir: int in 10:
			hud.call("definir_direcao_fala", 0.8)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD direcao assentada nao reescreve")
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera foco/andar assentados nao reescrevem.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_inspecao", true, Vector3(1, 1, 1))
		rig.call("atualizar_foco_inspecao", Vector3(2, 1, 1))
		var foco0: int = int(rig.get("escritas_foco_inspecao"))
		for i_foco: int in 10:
			rig.call("atualizar_foco_inspecao", Vector3(2, 1, 1))
		ok(int(rig.get("escritas_foco_inspecao")) == foco0,
			"perf: camera foco assentado nao reescreve")
		rig.call("definir_inspecao", false)
		rig.call("definir_andar", 5.0, 0.0)
		rig.set("_transicao_andar", false)
		rig.call("definir_andar", 5.0, 0.0)
		ok(not bool(rig.get("_transicao_andar")),
			"perf: camera andar assentado nao rearma")
	else:
		ok(false, "perf: rig presente")

	# Perf: duck assentado nao recalcula dB.
	gp.set("_duck_fator", 0.45)
	gp.set("_duck_fator_cache", -1.0)
	gp.set("_fala_ativa", true)
	gp.call("_process", 0.0)
	var duck_db0: float = float(gp.get("_duck_db_cache"))
	gp.call("_process", 0.0)
	ok(absf(duck_db0 - linear_to_db(0.45)) < 0.001
		and absf(float(gp.get("_duck_db_cache")) - duck_db0)
			< 0.0001,
		"perf: duck assentado cacheado (%.2f dB)" % duck_db0)

	print("QA SISTEMAS9: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
