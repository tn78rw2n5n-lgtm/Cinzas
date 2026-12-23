extends Node
## QA Onda 5 (24h) — integracao das animacoes/expressoes/gestos
## da onda 4 no gameplay/cutscenes/voz/perf: remap do diretor
## (beijar_cabeca/tossir/servir_mesa/lavar_louca/pegar_controle),
## ouvinte sentado a mesa, inspecao com segunda acao no girar,
## cafe (cortina/frio/sono), radio sintonizando, resgate em
## sequencia (ajoelhar/pulso/febre/lagrima/mao/puxar), abraco
## saudade/confianca, item usado/fabricar no corpo, 8 emocoes
## de voz novas e throttles de CPU por nivel grafico.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas5.tscn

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


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas5")

	# --- Voz: 8 emocoes da onda 4 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Tô com uma saudade deles, cara.", "saudade"],
			["VIZINHA: Não me deixa aqui, por favor…",
				"desamparo"],
			["MARLEY: Já disse que não. Não vou.", "teimosia"],
			["KAICK: Bora logo, demora demais isso.",
				"impaciencia"],
			["MARLEY: Será que eles tão vivos mesmo?", "duvida"],
			["KAICK: Confia em mim, deixa comigo.", "confianca"],
			["MARLEY: Tô caindo de sono aqui.", "sono"],
			["MARLEY: Que frio é esse, tremendo de frio.",
				"frio"],
			["MARLEY: (com saudade) Mãe...", "saudade"],
			["MARLEY: (bocejando) Já vou.", "sono"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	# Negacao nao vira teimosia nem sono.
	ok(Audio.emocao_inferida(
			"MARLEY: Não vou desistir, eu vou conseguir.")
			== "determinacao",
		"voz: nao vou desistir continua determinacao")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("", fala_voz,
		3.0, "neutro", 1)
	for emocao: String in ["saudade", "frio", "sono", "teimosia"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica dos tetos novos por nivel ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["scan_interacao_s"]) - 0.15) < 0.001
		and absf(float(tabela[1]["scan_interacao_s"]) - 0.08) < 0.001
		and float(tabela[2]["scan_interacao_s"]) == 0.0
		and absf(float(tabela[0]["sistemas_lentos_s"]) - 0.25) < 0.001
		and float(tabela[2]["sistemas_lentos_s"]) == 0.0
		and absf(float(tabela[0]["subpasso_kaick_s"]) - 0.05) < 0.001
		and absf(float(tabela[2]["subpasso_kaick_s"]) - 0.033) < 0.001
		and absf(float(tabela[0]["cache_camera_m"]) - 0.03) < 0.001
		and absf(float(tabela[2]["cache_camera_m"]) - 0.02) < 0.001,
		"perf: tabela scan/sistemas/subpasso/cache por nivel")
	# Luz de destaque da inspecao: alcance por nivel.
	Visual.aplicar_qualidade(0)
	var luz_baixa: OmniLight3D = Visual.luz_destaque(self,
		Vector3.ZERO)
	Visual.aplicar_qualidade(2)
	var luz_alta: OmniLight3D = Visual.luz_destaque(self,
		Vector3.ZERO)
	ok(absf(luz_baixa.omni_range - 1.5) < 0.01
		and absf(luz_alta.omni_range - 2.6) < 0.01,
		"perf: luz inspecao alcance Baixa1,5 Alta2,6 (%.1f/%.1f)"
		% [luz_baixa.omni_range, luz_alta.omni_range])
	luz_baixa.queue_free()
	luz_alta.queue_free()
	Visual.aplicar_qualidade(1)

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

	# Remap do diretor pras animacoes da onda 4.
	for par2: Array in [
			["marquise", "beijar_cabeca", "beijar_testa"],
			["marley", "tossir", "tossir_cotovelo"],
			["marquise", "servir_mesa", "pegar_panela"],
			["marquise", "lavar_louca", "lavar_prato"],
			["amaric", "pegar_controle", "apontar_controle_tv"]]:
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		var corpo_par: Node = gp.call("_corpo_de", String(par2[0]))
		ok(_anim(corpo_par) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_par)])

	# Expressao da fala: rubricas da onda 4.
	for par3: Array in [
			["MARLEY: (com saudade) Mãe...", "expr_saudade"],
			["VIZINHA: (desamparada) Me ajuda.",
				"expr_desamparo"],
			["MARLEY: (teimoso) Não vou.", "expr_teimosia"],
			["KAICK: (impaciente) Bora.", "expr_impaciencia"],
			["MARLEY: (em dúvida) Será?", "expr_duvida"],
			["KAICK: (confiante) Deixa comigo.",
				"expr_confianca"],
			["MARLEY: (bocejando) Já vou.", "expr_sono"],
			["MARLEY: (com frio) Tá ventando.", "expr_frio"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["KAICK: Vem comigo, rápido.", "vem_comigo"],
			["MARLEY: Fica aqui, não sai daí.", "fica_aqui"],
			["KAICK: Abaixa aí, tem gente.", "abaixa_ai"],
			["MARLEY: Levanta aí, vamo.", "levanta_ai"],
			["MARLEY: Olha pra mim. Tô aqui.", "olha_pra_mim"],
			["KAICK: Deixa comigo, eu resolvo.", "deixa_comigo"],
			["KAICK: Confia em mim, mano.", "confia_em_mim"],
			["MARLEY: Sai da frente!", "sai_da_frente"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 4 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_saudade", "saudade"],
			["gesto:marta:expr_desamparo", "desamparo"],
			["gesto:marley:expr_teimosia", "teimosia"],
			["gesto:kaick:expr_impaciencia", "impaciencia"],
			["gesto:marley:expr_duvida", "duvida"],
			["gesto:kaick:expr_confianca", "confianca"],
			["gesto:marley:expr_sono", "sono"],
			["gesto:marley:expr_frio", "frio"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte sentado a mesa ganha corpo de mesa (onda 4) sem
	# pisar em animacao explicita.
	for nome_sent: String in ["amaric", "josias", "marquise"]:
		var corpo_sent: Node = atores[nome_sent]
		corpo_sent.set("sentado", true)
		if corpo_sent.has_method("parar_animacao"):
			corpo_sent.parar_animacao()
		corpo_sent.set("animacao_atual", "")
	gp.call("_atualizar_falante",
		"MARLEY: Calma, pô. Tô aqui.", "")
	var mesa_ok: bool = false
	for nome_mesa: String in ["amaric", "josias", "marquise"]:
		if _anim(atores[nome_mesa]) in ["tamborilar_mesa",
				"apoiar_queixo_mesa", "cruzar_pernas_sentado",
				"espreguicar_sentado", "limpar_oculos",
				"colocar_oculos", "tirar_oculos"]:
			mesa_ok = true
	ok(mesa_ok,
		"mesa: ouvinte sentado tamborila/apoia/cruza/espreguica")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Inspecao: foto saudade, janela gira cortina/limpa/fecha,
	# caderno na segunda visita escreve.
	var por_tipo: Dictionary = {}
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var tipo: String = String(n3.get_meta("tipo_inspecao", ""))
		if tipo in ["foto", "janela", "caderno", "xicara"] \
				and not por_tipo.has(tipo):
			por_tipo[tipo] = n3
	if por_tipo.has("foto"):
		var foto: Node3D = por_tipo["foto"]
		marley.global_position = foto.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", foto)
		ok(String(corpo.get("expressao_atual")) == "nostalgia",
			"inspecao foto: expr_nostalgia onda9 (%s)"
			% String(corpo.get("expressao_atual")))
		gp.call("_processar_inspecao", 0.7)
		gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "enxugar_rosto",
			"inspecao foto girar: enxugar_rosto (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao foto: objeto existe")
	if por_tipo.has("janela"):
		var janela: Node3D = por_tipo["janela"]
		marley.global_position = janela.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", janela)
		gp.call("_processar_inspecao", 0.7)
		var ciclo: Array = []
		for i_giro: int in 3:
			gp.call("_girar_inspecao", 1.0)
			ciclo.append(_anim(corpo))
		ok(ciclo == ["abrir_cortina", "fechar_persiana",
				"limpar_janela"],  # onda 8
			"inspecao janela girar: cortina/limpa/fecha (%s)"
			% str(ciclo))
		gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) != "limpar_janela"
			or bool(corpo.get("_anim_saindo")),
			"inspecao janela: loop nao vaza ao encerrar")
	else:
		ok(false, "inspecao janela: objeto existe")
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", caderno)
		gp.call("_processar_inspecao", 0.7)
		var primeira: String = _anim(corpo)
		gp.call("_encerrar_inspecao", true)
		gp.call("_iniciar_inspecao", caderno)
		gp.call("_processar_inspecao", 0.7)
		ok(primeira == "folhear_caderno"
			and _anim(corpo) == "escrever_diario",
			"inspecao caderno: folheia, depois diario onda9 (%s/%s)"
			% [primeira, _anim(corpo)])
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao caderno: objeto existe")

	# Cafe na janela: cortina -> apoiar -> beber -> frio -> sono.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	ok(_anim(corpo) == "abrir_cortina"
		and String(gp.get("_cafe_fase")) == "apoiar",
		"cafe: abre a cortina (%s)" % _anim(corpo))
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(_anim(corpo) == "janela_apoiar",
		"cafe: apoia depois da cortina (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "beber",
		"cafe: fase beber")
	gp.call("_processar_cafe", 6.0)
	# Onda 8: apoia a xicara no peitoril antes do frio.
	ok(String(gp.get("_cafe_fase")) == "peitoril"
		and _anim(corpo) == "apoiar_xicara_peitoril",
		"cafe: peitoril onda8 (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "frio"
		and _anim(corpo) == "esfregar_bracos_frio"
		and String(corpo.get("expressao_atual")) == "frio",
		"cafe: frio na janela (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_processar_cafe", 3.0)  # onda 6: vestir casaco
	gp.call("_processar_cafe", 3.0)  # onda 8: fechar persiana
	ok(String(gp.get("_cafe_fase")) == "persiana"
		and _anim(corpo) == "fechar_persiana",
		"cafe: persiana onda8 (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "sair"
		and _anim(corpo) == "bocejar"
		and String(corpo.get("expressao_atual")) == "sono",
		"cafe: bocejo com sono na saida (%s)" % _anim(corpo))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio sintonizando + preocupacao (onda 8); enxuga.
	gp.call("_iniciar_radio")
	ok(_anim(corpo) == "sintonizar_radio"
		and String(corpo.get("expressao_atual")) == "apreensao",
		"radio: sintonizar_radio + apreensao onda9 (%s)" % _anim(corpo))
	gp.call("_processar_rota", 25.0, marley.global_position)
	ok(_anim(corpo) == "enxugar_rosto",
		"radio: enxuga o rosto no fim (%s)" % _anim(corpo))

	# Resgate em sequencia guardada pela etapa/cutscene.
	gp.call("_iniciar_resgate")
	ok(_anim(corpo) == "ajoelhar",
		"resgate: ajoelhar (%s)" % _anim(corpo))
	gp.call("_processar_rota", 6.5, marley.global_position)
	ok(_anim(corpo) == "verificar_pulso",
		"resgate: verificar_pulso (%s)" % _anim(corpo))
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "medir_temperatura_outro",
		"resgate: medir temperatura (onda 7) (%s)" % _anim(corpo))
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "enxugar_lagrima_outro",
		"resgate: enxugar_lagrima_outro (%s)" % _anim(corpo))
	gp.call("_processar_rota", 30.0, marley.global_position)
	ok(_anim(corpo) == "puxar_pessoa_chao",
		"resgate: puxar_pessoa_chao no fim (%s)" % _anim(corpo))

	# Abraco: carinho/coragem (onda 6) e confia_em_mim.
	var kaick: Node = gp.get("_kaick")
	gp.set("_etapa", 13)  # FAROL (soltar guardado, onda 6)
	gp.call("_iniciar_abraco_kaick")
	ok(String(corpo.get("expressao_atual")) == "carinho"
		and String(kaick.get("expressao_atual")) == "coragem",
		"abraco: carinho x coragem (%s/%s)"
		% [String(corpo.get("expressao_atual")),
			String(kaick.get("expressao_atual"))])
	gp.call("_processar_rota", 5.0, marley.global_position)
	ok(String(kaick.get("_gesto_dir_tipo")) == "confia_em_mim",
		"abraco: Kaick confia_em_mim ao soltar (%s)"
		% String(kaick.get("_gesto_dir_tipo")))

	# Item usado mora no corpo (fora de cutscene, corpo livre).
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	if corpo.has_method("parar_animacao"):
		corpo.parar_animacao()
	corpo.set("animacao_atual", "")
	gp.call("_ao_item_usado", "bandagem")
	# Onda 6: tira da mochila antes do curativo.
	corpo.set("animacao_atual", "")
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "fazer_curativo",
		"item: bandagem faz curativo (%s)" % _anim(corpo))
	corpo.set("animacao_atual", "")
	gp.call("_ao_item_usado", "agua")
	ok(_anim(corpo) == "abrir_garrafa",
		"item: agua abre garrafa (%s)" % _anim(corpo))
	corpo.set("animacao_atual", "")
	gp.call("_processar_rota", 9.0, marley.global_position)
	ok(_anim(corpo) == "fechar_garrafa",
		"item: fecha garrafa depois (%s)" % _anim(corpo))
	corpo.set("animacao_atual", "")
	gp.call("_ao_item_usado", "comida")
	corpo.set("animacao_atual", "")
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "cortar_pao",
		"item: comida corta pao (%s)" % _anim(corpo))

	# Pos-prologo de verdade: capitulo + sistemas ligados
	# (sem isso _jog/_capitulo1 sao null e o perf nao mede).
	gp.call("_preparar_pos_prologo")
	gp.set("_etapa", 9)  # MERCADO
	gp.set("_em_cutscene", false)
	# Perf: scan de interacao com throttle na Baixa, forcar varre.
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	gp.set("_interacao_scan_t", 0.0)
	gp.set("_interacao_scan_pos", Vector3.INF)
	var scans0: int = int(gp.get("_interacao_scans"))
	for i_scan: int in 5:
		gp.call("_atualizar_interacao")
	ok(int(gp.get("_interacao_scans")) - scans0 == 1,
		"perf: scan interacao 1x em 5 frames na Baixa (%d)"
		% (int(gp.get("_interacao_scans")) - scans0))
	gp.call("_atualizar_interacao", true)
	ok(int(gp.get("_interacao_scans")) - scans0 == 2,
		"perf: scan forcado varre na hora")
	# Sistemas lentos: 10 frames de 0,016 na Baixa = 0 rodadas;
	# completar 0,25s = 1 rodada com delta acumulado.
	if gp.get("_jog") != null:
		gp.set("_sistemas_lentos_t", 0.0)
		var rodadas0: int = int(gp.get("_sistemas_lentos_rodadas"))
		for i_sis: int in 10:
			gp.call("_atualizar_sistemas", 0.016, "rua")
		var rodadas_meio: int = int(
			gp.get("_sistemas_lentos_rodadas")) - rodadas0
		for i_sis2: int in 10:
			gp.call("_atualizar_sistemas", 0.016, "rua")
		ok(rodadas_meio == 0
			and int(gp.get("_sistemas_lentos_rodadas"))
				- rodadas0 == 1,
			"perf: sistemas lentos 1 rodada em 0,32s na Baixa")
	else:
		ok(false, "perf: sistemas ligados p/ medir")
	# Subpasso do Kaick: delta 0,5 na Baixa = 10, na Alta = 16.
	kaick.set("visible", true)
	gp.set("_kaick_ativo", true)
	gp.set("_etapa", 14)  # SUPRIMENTOS
	gp.call("_atualizar_kaick", 0.5, marley.global_position)
	var sub_baixa: int = int(gp.get("_kaick_subpassos_ultimo"))
	if cfg != null:
		cfg.set("qualidade", 2)
	gp.call("_atualizar_kaick", 0.5, marley.global_position)
	var sub_alta: int = int(gp.get("_kaick_subpassos_ultimo"))
	ok(sub_baixa == 10 and sub_alta == 16,
		"perf: subpassos Kaick Baixa10 Alta16 (%d/%d)"
		% [sub_baixa, sub_alta])
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	print("QA SISTEMAS5: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
