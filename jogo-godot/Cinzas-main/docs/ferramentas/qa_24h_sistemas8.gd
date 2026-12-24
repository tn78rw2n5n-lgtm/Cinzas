extends Node
## QA Onda 8 (24h) — integracao das animacoes/expressoes/gestos
## da onda 7 no gameplay/cutscenes/voz/perf: violao do suporte/
## dedilhar/pousar, foto emoldurada, semente do papagaio, xicara
## no peitoril, persiana, cozinha da Marquise (cortar/provar/
## servir), escada de maos ocupadas com cafe, capo/oleo do carro,
## 8 emocoes de voz novas + cache com despejo parcial e tetos
## de CPU por nivel (prompt da casa) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas8.tscn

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
		"qa_24h_sistemas8")

	# --- Voz: 8 emocoes da onda 7 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Era tão bom aqui, não volta mais.",
				"melancolia"],
			["KAICK: É ele, é ele! A gente conseguiu!",
				"euforia"],
			["MARTA: Desculpa incomodar, posso só sentar?",
				"timidez"],
			["MARLEY: Tô preocupado, e se ele não voltou?",
				"preocupacao"],
			["MARLEY: Que foi aquilo? Meu deus, olha.",
				"assombro"],
			["MARLEY: Fazer o quê, é o que tem.",
				"resignacao"],
			["MARLEY: Tô satisfeito, barriga cheia.",
				"saciedade"],
			["KAICK: Problema seu, não me importa mais.",
				"desdem"],
			["MARLEY: (melancólico) Olha a noite.",
				"melancolia"],
			["KAICK: (eufórico) Achamos ele!", "euforia"],
			["MARTA: (tímida) Com licença.", "timidez"],
			["MARLEY: (preocupado) Cadê o vô?",
				"preocupacao"],
			["MARLEY: (assombrado) Que barulho foi esse?",
				"assombro"],
			["MARLEY: (resignado) Tá bom, então.",
				"resignacao"],
			["MARLEY: (satisfeito) Chega de café.",
				"saciedade"],
			["KAICK: (com desdém) Tanto faz.", "desdem"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem preocupação, ele volta.") != "preocupacao",
		"voz: sem preocupacao nao vira preocupacao")
	# Cache com despejo parcial: enche alem do teto e a fala
	# recente continua acertando (nao limpa tudo).
	for i_cache: int in 60:
		Audio.emocao_inferida("MARLEY: Fala de enchimento %d." % i_cache)
	ok(Audio.cache_emocao_tamanho() <= 48,
		"perf: cache emocao sob o teto (%d)"
		% Audio.cache_emocao_tamanho())
	var hits0: int = Audio.cache_emocao_hits()
	Audio.emocao_inferida("MARLEY: Fala de enchimento 59.")
	ok(Audio.cache_emocao_hits() > hits0,
		"perf: cache emocao mantem a fala recente")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["melancolia", "euforia", "timidez",
			"preocupacao", "assombro", "resignacao",
			"saciedade", "desdem"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + luz cacheada somente-leitura ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["prompt_casa_s"]) - 0.2) < 0.001
		and absf(float(tabela[1]["prompt_casa_s"]) - 0.12) < 0.001
		and absf(float(tabela[2]["prompt_casa_s"])) < 0.001,
		"perf: tabela prompt casa por nivel")
	var params_a: Dictionary = Visual.parametros_luz_destaque(1)
	var params_b: Dictionary = Visual.parametros_luz_destaque(1)
	ok(params_a.is_read_only() and params_a == params_b
		and absf(float(params_a["energia"]) - 0.7) < 0.001,
		"perf: luz destaque cacheada somente-leitura")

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

	# Remap do diretor pras animacoes da onda 7.
	for par2: Array in [
			["marley", "pegar_violao", "tirar_violao_suporte"],
			["marley", "guardar_violao", "pousar_violao"],
			["marley", "pegar_retrato", "pegar_foto_moldura"],
			["marley", "espiar_janela", "olhar_janela_noite"]]:
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo)])

	# Cozinha da Marquise em sequencia (onda 7):
	# lavar->secar->cortar; panela->tampar->provar->servir.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "lavar_louca")
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "secar_prato",
		"cozinha: seca o prato (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 4.2, marley.global_position)
	ok(_anim(marquise) == "cortar_legumes",
		"cozinha: corta legumes depois (%s)" % _anim(marquise))
	# Onda 9: cortou, abre a gaveta e escolhe o talher.
	_livre(marquise)
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "abrir_gaveta_talheres",
		"cozinha: abre gaveta onda9 (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "pegar_talher_gaveta",
		"cozinha: pega talher onda9 (%s)" % _anim(marquise))
	gp.call("_animacao", "marquise", "servir_mesa")
	gp.call("_processar_rota", 4.3, marley.global_position)
	ok(_anim(marquise) == "tampar_panela",
		"cozinha: tampa a panela (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "provar_tempero",
		"cozinha: prova o tempero (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "servir_prato",
		"cozinha: serve o prato (%s)" % _anim(marquise))
	# Onda 9: serviu, passa o prato e pousa a travessa.
	_livre(marquise)
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "passar_prato_mesa",
		"cozinha: passa prato onda9 (%s)" % _anim(marquise))
	_livre(marquise)
	gp.call("_processar_rota", 3.6, marley.global_position)
	ok(_anim(marquise) == "por_travessa_mesa",
		"cozinha: pousa travessa onda9 (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 7 (+ cache).
	for par3: Array in [
			["MARLEY: (melancólico) Olha.", "expr_melancolia"],
			["KAICK: (eufórica) Bora!", "expr_euforia"],
			["MARTA: (tímida) Com licença.", "expr_timidez"],
			["MARLEY: (preocupada) Cadê?", "expr_preocupacao"],
			["MARLEY: (assombrado) Que foi?", "expr_assombro"],
			["MARLEY: (resignada) Tá bom.", "expr_resignacao"],
			["MARLEY: (satisfeito) Chega.", "expr_saciedade"],
			["KAICK: (com desdém) Tanto faz.", "expr_desdem"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])
	var expr_hits0: int = int(gp.get("_cache_expr_fala_hits"))
	gp.call("_expressao_da_fala", "MARLEY: (melancólico) Olha.")
	ok(int(gp.get("_cache_expr_fala_hits")) > expr_hits0,
		"perf: cache expressao da fala acerta")

	# Gesto da fala: gestos novos do diretor (+ cache).
	for par4: Array in [
			["KAICK: Olha pra trás, rápido.", "olha_atras"],
			["MARLEY: Fica quieto um pouco.", "fica_quieto"],
			["KAICK: Anda logo, Marley.", "anda_logo"],
			["MARLEY: Mostra as mãos, devagar.", "mostra_maos"],
			["MARQUISE: Senta aí, filho.", "senta_ai"],
			["KAICK: Vem por aqui, sem barulho.",
				"vem_por_aqui"],
			["MARLEY: Fala baixo, eles ouvem.", "fala_baixo"],
			["KAICK: Não olha pra lá.", "nao_olha"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])
	var gesto_hits0: int = int(gp.get("_cache_gesto_fala_hits"))
	gp.call("_gesto_da_fala", "KAICK: Anda logo, Marley.")
	ok(int(gp.get("_cache_gesto_fala_hits")) > gesto_hits0,
		"perf: cache gesto da fala acerta")

	# expr_ da onda 7 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_melancolia", "melancolia"],
			["gesto:kaick:expr_euforia", "euforia"],
			["gesto:marta:expr_timidez", "timidez"],
			["gesto:marley:expr_preocupacao", "preocupacao"],
			["gesto:marley:expr_assombro", "assombro"],
			["gesto:marley:expr_resignacao", "resignacao"],
			["gesto:marley:expr_saciedade", "saciedade"],
			["gesto:kaick:expr_desdem", "desdem"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: escuta onda 7, mesa descasca/folheia, sopa.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var escuta_nova_ok: bool = false
	var descascar_ok: bool = false
	var folhear_ok: bool = false
	var sopa_ok: bool = false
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
		if String(josias.get("gesto_pedido")) in [
				"olha_atras", "fica_quieto", "fala_baixo",
				"nao_olha"]:
			escuta_nova_ok = true
		if _anim(amaric) == "descascar_fruta":
			descascar_ok = true
		if _anim(josias) in ["folhear_livro", "fechar_livro"]:
			folhear_ok = true
		if _anim(marquise) == "mexer_sopa_panela":
			sopa_ok = true
	ok(escuta_nova_ok, "ouvinte: escuta onda 7 no repertorio")
	ok(descascar_ok, "ouvinte: descasca fruta sentado a mesa")
	ok(folhear_ok, "ouvinte: Josias folheia/fecha o livro")
	ok(sopa_ok, "ouvinte: Marquise mexe a sopa em pe")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Escada com cafe: maos ocupadas sobe/desce, para segura.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.set("_cafe_fase", "")
	gp.set("_inspecao_fase", "")
	gp.set("_saida_exploracao_t", -1.0)
	gp.set("_escada_parado_t", 0.0)
	gp.set("_escada_escuta_feita", false)
	marley.velocity = Vector3.ZERO
	marley.global_position.y = 1.2
	gp.set("_y_anterior_exploracao", 1.0)
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "subir_escada_maos_ocupadas",
		"escada cafe: sobe maos ocupadas (%s)" % _anim(corpo))
	marley.global_position.y = 1.0
	gp.set("_y_anterior_exploracao", 1.2)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "descer_escada_maos_ocupadas",
		"escada cafe: desce maos ocupadas (%s)" % _anim(corpo))
	gp.set("_y_anterior_exploracao", 1.0)
	gp.set("_escada_parado_t", 2.1)
	gp.set("_escada_escuta_feita", false)
	_livre(corpo)
	gp.call("_processar_exploracao", 0.1)
	ok(_anim(corpo) == "segurar_xicara_janela"
		and String(corpo.get("expressao_atual"))
			== "contemplacao",
		"escada cafe: para segurando a xicara (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.set("_com_cafe", false)
	marley.global_position.y = 0.0
	gp.set("_y_anterior_exploracao", 0.0)

	# Descanso pos-janta com nostalgia (onda 9).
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

	# Perf: prompt da casa na taxa do nivel; grupo cacheado.
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	gp.set("_exploracao_parado_t", 0.0)
	gp.set("_prompt_casa_t", 0.0)
	gp.set("_prompt_casa_pos", Vector3.INF)
	var prompt_scans0: int = int(gp.get("_prompt_casa_scans"))
	gp.call("_processar_exploracao", 0.016)
	gp.call("_processar_exploracao", 0.016)
	ok(int(gp.get("_prompt_casa_scans")) - prompt_scans0 == 1
		and absf(float(gp.get("_prompt_casa_t")) - 0.184) < 0.01,
		"perf: prompt casa Baixa 0,2s (%.3f)"
		% float(gp.get("_prompt_casa_t")))
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)
	gp.set("_inspecionavel_atual", null)
	gp.set("_inspecao_scan_t", 0.0)
	gp.call("_inspecionavel_perto", true)
	var grupo_scans0: int = int(gp.get("_grupo_inspecao_scans"))
	gp.set("_inspecionavel_atual", null)
	gp.set("_inspecao_scan_t", 0.0)
	gp.call("_inspecionavel_perto", true)
	ok(int(gp.get("_grupo_inspecao_scans")) == grupo_scans0
		and not (gp.get("_grupo_inspecao_cache") as Array).is_empty(),
		"perf: grupo inspecionaveis cacheado")

	# Inspecao onda 7 nos 10 objetos.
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
				["dedilhar_violao", "afinar_violao"],
				"pousar_violao", "encanto"],
			["foto", "pegar_foto_moldura", "olhar_fotografia",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede"],
				"guardar_fotografia", "nostalgia"],
			["animal", "papagaio_mao",
				"oferecer_semente_papagaio",
				["colher_fruta", "oferecer_semente_papagaio"],
				"", "encanto"],
			["xicara", "", "segurar_xicara_janela",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela"],
				"guardar_copo_armario", "satisfacao"],
			["janela", "abrir_janela", "olhar_janela_noite",
				["abrir_cortina", "fechar_persiana"],
				"fechar_janela", "nostalgia"],
			["caderno", "pegar_caderno", "",
				["escrever_caderno", "dobrar_carta"],
				"guardar_livro_estante", "contemplacao"],
			["caixinha", "pegar_caixinha", "abrir_caixinha",
				["abrir_envelope", "fechar_garrafa"],
				"", "arrependimento"],
			["bancada", "apoiar_bancada", "apoiar_bancada",
				["limpar_janela", "procurar_gaveta",
					"verificar_oleo_carro",
					"abrir_capo_carro", "fechar_capo_carro"],
				"", "apreensao"],
			["mural", "", "pendurar_quadro",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta"],
				"", "nostalgia"],
			["relogio", "examinar_relogio", "examinar_relogio",
				["trocar_lampada"], "", "incredulidade"]]:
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
			"inspecao %s onda7: %s/%s/%s/%s expr %s"
			% [tipo_nome, fase_pegar, fase_examinar,
				str(ciclo), fase_devolver, expr_insp])
		gp.call("_encerrar_inspecao", true)

	# Cafe na janela: peitoril e persiana novos.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "beber",
		"cafe: fase beber")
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
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "sair"
		and _anim(corpo) == "bocejar",
		"cafe: bocejo na saida (%s)" % _anim(corpo))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio apreensao -> nostalgia; recompor arrependimento (onda 9).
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

	# Item usado: satisfacao/arrependimento (onda 9).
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

	# Rota do carro: capo, oleo, fechar.
	gp.set("_etapa", 12)  # ROTA
	_livre(corpo)
	gp.call("_interagir_rota", "rota_carro")
	_livre(corpo)
	gp.call("_processar_rota", 4.7, marley.global_position)
	ok(_anim(corpo) == "abrir_capo_carro",
		"carro: abre o capo (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 4.0, marley.global_position)
	ok(_anim(corpo) == "verificar_oleo_carro",
		"carro: confere o oleo (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 3.7, marley.global_position)
	ok(_anim(corpo) == "fechar_capo_carro",
		"carro: fecha o capo (%s)" % _anim(corpo))

	# Suprimento foto: nostalgia (onda 9).
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "foto")
	ok(_anim(corpo) == "pegar_foto_moldura"
		and String(corpo.get("expressao_atual"))
			== "nostalgia",
		"suprimento foto: moldura nostalgica (%s/%s)"
		% [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	_livre(corpo)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "olhar_fotografia",
		"suprimento foto: olha a foto (%s)" % _anim(corpo))

	# Perf: HUD legenda limpa e botoes assentados nao reescrevem.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("mostrar_legenda", "")
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_limpa: int in 10:
			hud.call("mostrar_legenda", "")
		hud.call("definir_inspecao", "Objeto", false)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_insp: int in 10:
			hud.call("definir_inspecao", "Objeto", false)
		ok(int(hud.get("escritas_hud")) == escritas1
			and escritas1 - escritas0 <= 1,
			"perf: HUD assentado nao reescreve")
		hud.call("definir_inspecao", "")
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera assentada nao reescreve transform.
	var rig: Node = gp.get("_rig")
	if rig != null and rig.has_method("_escrever_transform_camera"):
		var cam: Camera3D = null
		for no_cam: Node in rig.find_children("*", "Camera3D",
				true, false):
			cam = no_cam as Camera3D
			break
		if cam != null:
			var gt: Transform3D = cam.global_transform
			rig.call("_escrever_transform_camera", gt)
			var escritas_cam0: int = int(
				rig.get("escritas_camera"))
			for i_cam: int in 10:
				rig.call("_escrever_transform_camera", gt)
			ok(int(rig.get("escritas_camera")) == escritas_cam0,
				"perf: camera assentada nao reescreve")
		else:
			ok(false, "perf: camera presente")
	else:
		ok(false, "perf: rig com escrita guardada")

	print("QA SISTEMAS8: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
