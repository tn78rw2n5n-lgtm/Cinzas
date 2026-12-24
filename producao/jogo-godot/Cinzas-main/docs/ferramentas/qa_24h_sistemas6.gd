extends Node
## QA Onda 6 (24h) — integracao das animacoes/expressoes/gestos
## da onda 5 no gameplay/cutscenes/voz/perf: lanterna com
## varredura, mochila abre/confere/fecha, escada apoiada/patamar/
## sentar no degrau, inspecao (violao/bancada/caixinha/caderno/
## relogio), cafe com casaco, radio desespero, resgate carinho,
## abraco carinho/coragem, item usado (tirar da mochila, cantil,
## lata), suprimento guarda/encher, 7 emocoes de voz novas e
## tetos de CPU por nivel (scan inspecao/mult/arma/varredura).
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas6.tscn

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
		"qa_24h_sistemas6")

	# --- Voz: 7 emocoes da onda 5 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Acabou tudo, perdi todo mundo.", "desespero"],
			["MARLEY: Vou mesmo assim, pode vir.", "coragem"],
			["KAICK: Para com isso, que saco.", "irritacao"],
			["MARLEY: Fica atento, olho vivo.", "alerta"],
			["MARLEY: Tô com calor, suando demais.", "calor"],
			["MARLEY: Tô com fome, barriga roncando.", "fome"],
			["MARLEY: Tô com sede, garganta seca.", "sede"],
			["VIZINHA: (desesperada) Me ajuda.", "desespero"],
			["MARLEY: (com coragem) Eu vou.", "coragem"],
			["KAICK: (irritado) Chega.", "irritacao"],
			["MARLEY: (em alerta) Ouviu isso?", "alerta"],
			["MARLEY: (com calor) Que noite.", "calor"],
			["MARLEY: (com fome) Tem comida?", "fome"],
			["MARLEY: (com sede) Tem água?", "sede"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Não tenho coragem de olhar pra trás.")
			!= "coragem",
		"voz: sem coragem nao vira coragem")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("", fala_voz,
		3.0, "neutro", 1)
	for emocao: String in ["desespero", "coragem", "alerta",
			"sede"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica dos tetos novos por nivel ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["scan_inspecao_s"]) - 0.18) < 0.001
		and absf(float(tabela[1]["scan_inspecao_s"]) - 0.12) < 0.001
		and absf(float(tabela[2]["scan_inspecao_s"]) - 0.06) < 0.001
		and absf(float(tabela[0]["mult_sistemas_s"]) - 0.34) < 0.001
		and absf(float(tabela[2]["mult_sistemas_s"]) - 0.1) < 0.001
		and absf(float(tabela[0]["arma_mao_s"]) - 2.0) < 0.001
		and absf(float(tabela[2]["arma_mao_s"]) - 1.0) < 0.001
		and absf(float(tabela[0]["varredura_camera_s"]) - 0.25) < 0.001
		and float(tabela[2]["varredura_camera_s"]) == 0.0,
		"perf: tabela scan-insp/mult/arma/varredura por nivel")
	Visual.aplicar_qualidade(0)
	var luz_baixa: OmniLight3D = Visual.luz_destaque(self,
		Vector3.ZERO)
	Visual.aplicar_qualidade(2)
	var luz_alta: OmniLight3D = Visual.luz_destaque(self,
		Vector3.ZERO)
	ok(absf(luz_baixa.light_energy - 0.45) < 0.01
		and absf(luz_alta.light_energy - 0.85) < 0.01
		and luz_baixa.omni_attenuation > luz_alta.omni_attenuation,
		"perf: luz inspecao energia/atenuacao por nivel (%.2f/%.2f)"
		% [luz_baixa.light_energy, luz_alta.light_energy])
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

	# Remap do diretor pras animacoes da onda 5.
	for par2: Array in [
			["marley", "acender_luz", "acender_lanterna"],
			["marley", "apagar_luz", "apagar_lanterna"],
			["marley", "procurar_bolso", "abrir_mochila"]]:
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo)])

	# Expressao da fala: rubricas da onda 5.
	for par3: Array in [
			["MARLEY: (desesperado) Pai...", "expr_desespero"],
			["MARLEY: (com coragem) Eu vou.", "expr_coragem"],
			["MARLEY: (com carinho) Mãe...", "expr_carinho"],
			["KAICK: (irritado) Chega disso.", "expr_irritacao"],
			["MARLEY: (em alerta) Ouviu?", "expr_alerta"],
			["MARLEY: (com calor) Que noite.", "expr_calor"],
			["MARLEY: (com fome) Tem comida?", "expr_fome"],
			["MARLEY: (com sede) Tem água?", "expr_sede"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["KAICK: Vem devagar, sem barulho.", "vem_devagar"],
			["MARLEY: Para aí, não mexe.", "para_ai"],
			["KAICK: Olha pro chão, tem vidro.", "olha_chao"],
			["MARLEY: Escuta isso, ouviu?", "escuta_isso"],
			["KAICK: Pega isso aqui, rápido.", "pega_isso"],
			["MARLEY: Guarda isso na mochila.", "guarda_isso"],
			["KAICK: Fica perto de mim.", "fica_perto"],
			["MARLEY: Vai na frente, eu cubro.", "vai_na_frente"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 5 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marta:expr_desespero", "desespero"],
			["gesto:marley:expr_coragem", "coragem"],
			["gesto:marley:expr_carinho", "carinho"],
			["gesto:kaick:expr_irritacao", "irritacao"],
			["gesto:marley:expr_alerta", "alerta"],
			["gesto:marley:expr_calor", "calor"],
			["gesto:marley:expr_fome", "fome"],
			["gesto:marley:expr_sede", "sede"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: Josias sentado mexe nos oculos; Marquise em pe
	# prende/solta o cabelo entre falas (deterministico).
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var oculos_ok: bool = false
	var cabelo_ok: bool = false
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	for i_fala: int in 24:
		_livre(josias)
		_livre(marquise)
		gp.call("_atualizar_falante",
			"MARLEY: Calma, pô. Tô aqui %d." % i_fala, "")
		if _anim(josias) in ["limpar_oculos", "colocar_oculos",
				"tirar_oculos"]:
			oculos_ok = true
		if _anim(marquise) in ["prender_cabelo",
				"soltar_cabelo"]:
			cabelo_ok = true
	ok(oculos_ok, "ouvinte: Josias limpa/coloca/tira oculos")
	ok(cabelo_ok, "ouvinte: Marquise prende/solta o cabelo")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Escada da casa com o corpo da onda 5.
	gp.set("_pos_janta", false)
	gp.set("_com_cafe", false)
	gp.set("_andar_casa", 1)
	gp.set("_escada_anim", "")
	gp.set("_escada_sentado", false)
	gp.set("_escada_parado_t", 0.0)
	gp.set("_escada_yaw", marley.rotation.y)
	_livre(corpo)
	gp.call("_atualizar_escada_exploracao", 0.1, 0.01, 1.0)
	ok(_anim(corpo) == "subir_escada_apoiado",
		"escada: subir apoiado (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, -0.01, 1.0)
	ok(_anim(corpo) == "descer_escada_apoiado",
		"escada: descer apoiado (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, 0.01, 1.0)
	gp.set("_andar_casa", 2)
	gp.set("_patamar_feito", false)
	gp.call("_atualizar_escada_exploracao", 0.1, 0.0, 0.5)
	ok(_anim(corpo) == "parar_patamar",
		"escada: parar no patamar (%s)" % _anim(corpo))
	gp.set("_andar_casa", 1)
	_livre(corpo)
	gp.set("_escada_yaw", marley.rotation.y)
	marley.rotation.y += 1.6
	gp.call("_atualizar_escada_exploracao", 0.1, 0.0, 0.0)
	ok(_anim(corpo) == "virar_patamar",
		"escada: virar no patamar (%s)" % _anim(corpo))
	marley.rotation.y -= 1.6
	gp.set("_escada_yaw", marley.rotation.y)
	gp.set("_escada_anim", "")
	gp.set("_escada_parado_t", 0.0)
	_livre(corpo)
	gp.call("_atualizar_escada_exploracao", 5.2, 0.0, 0.0)
	ok(_anim(corpo) == "sentar_escada"
		and bool(gp.get("_escada_sentado")),
		"escada: senta no degrau parado (%s)" % _anim(corpo))
	gp.call("_atualizar_escada_exploracao", 0.1, 0.0, 1.0)
	ok(_anim(corpo) == "levantar_escada"
		and not bool(gp.get("_escada_sentado")),
		"escada: levanta ao andar (%s)" % _anim(corpo))

	# Inspecao onda 5: violao carinho/guardar, bancada ciclo,
	# caixinha ciclo, caderno guardar na estante, relogio lampada.
	var por_tipo: Dictionary = {}
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var tipo: String = String(n3.get_meta("tipo_inspecao", ""))
		if not por_tipo.has(tipo):
			por_tipo[tipo] = n3
	if por_tipo.has("instrumento"):
		var violao: Node3D = por_tipo["instrumento"]
		marley.global_position = violao.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", violao)
		ok(String(corpo.get("expressao_atual")) == "encanto",
			"inspecao violao: expr_encanto onda9 (%s)"
			% String(corpo.get("expressao_atual")))
		gp.call("_processar_inspecao", 0.7)
		gp.call("_devolver_inspecao")
		ok(_anim(corpo) == "pousar_violao",
			"inspecao violao devolver: pousar_violao onda8 (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao violao: objeto existe")
	if por_tipo.has("bancada"):
		var bancada: Node3D = por_tipo["bancada"]
		marley.global_position = bancada.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", bancada)
		gp.call("_processar_inspecao", 0.7)
		var ciclo_b: Array = []
		for i_giro: int in 4:
			gp.call("_girar_inspecao", 1.0)
			ciclo_b.append(_anim(corpo))
		ok(ciclo_b == ["limpar_janela", "procurar_gaveta",
				"verificar_oleo_carro", "abrir_capo_carro"],  # onda 8
			"inspecao bancada girar: ciclo onda5 (%s)"
			% str(ciclo_b))
		gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) != "abrir_capo_carro"
			or bool(corpo.get("_anim_saindo")),
			"inspecao bancada: loop nao vaza ao encerrar")
	else:
		ok(false, "inspecao bancada: objeto existe")
	if por_tipo.has("caixinha"):
		var caixinha: Node3D = por_tipo["caixinha"]
		marley.global_position = caixinha.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", caixinha)
		gp.call("_processar_inspecao", 0.7)
		var ciclo_c: Array = []
		for i_giro2: int in 2:
			gp.call("_girar_inspecao", 1.0)
			ciclo_c.append(_anim(corpo))
		ok(ciclo_c == ["abrir_envelope", "fechar_garrafa"],  # onda 8
			"inspecao caixinha girar: rosqueia/revira (%s)"
			% str(ciclo_c))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao caixinha: objeto existe")
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", caderno)
		gp.call("_processar_inspecao", 0.7)
		gp.call("_devolver_inspecao")
		ok(_anim(corpo) == "guardar_livro_estante",
			"inspecao caderno devolver: estante (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao caderno: objeto existe")
	if por_tipo.has("relogio"):
		var relogio: Node3D = por_tipo["relogio"]
		marley.global_position = relogio.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", relogio)
		gp.call("_processar_inspecao", 0.7)
		gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "trocar_lampada",
			"inspecao relogio girar: alcanca o cuco (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	else:
		ok(false, "inspecao relogio: objeto existe")

	# Cafe: frio -> vestir casaco -> bocejo com sono.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	gp.call("_processar_cafe", 3.0)
	gp.call("_processar_cafe", 6.0)
	# Onda 8: peitoril antes do frio.
	ok(String(gp.get("_cafe_fase")) == "peitoril",
		"cafe: fase peitoril onda8")
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "frio",
		"cafe: fase frio")
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "casaco"
		and _anim(corpo) == "vestir_casaco",
		"cafe: veste o casaco (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)  # onda 8: persiana
	ok(String(gp.get("_cafe_fase")) == "persiana"
		and _anim(corpo) == "fechar_persiana",
		"cafe: persiana onda8 (%s)" % _anim(corpo))
	gp.call("_processar_cafe", 3.0)
	ok(String(gp.get("_cafe_fase")) == "sair"
		and _anim(corpo) == "bocejar",
		"cafe: bocejo depois da persiana (%s)" % _anim(corpo))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Pertences: mochila abre, confere e fecha.
	gp.call("_preparar_pos_prologo")
	gp.set("_etapa", 2)  # PERTENCES
	gp.set("_em_cutscene", false)
	_livre(corpo)
	gp.call("_pegar_item", "mochila")
	ok(_anim(corpo) == "pegar_mochila_chao",
		"pertences: pegar mochila (%s)" % _anim(corpo))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "abrir_mochila",
		"pertences: abre a mochila (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "fechar_mochila",
		"pertences: fecha a mochila (%s)" % _anim(corpo))

	# Radio morre: melancolia (onda 8). Recomposicao: cadarco.
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 25.0, marley.global_position)
	ok(_anim(corpo) == "enxugar_rosto"
		and String(corpo.get("expressao_atual")) == "nostalgia",
		"radio: nostalgia no fim onda9 (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 30.0, marley.global_position)
	ok(_anim(corpo) == "ajustar_tenis",
		"recompor: aperta o cadarco (%s)" % _anim(corpo))

	# Resgate: ela dor contida -> desespero (onda 7), ele
	# carinho ao enxugar a lagrima.
	gp.call("_iniciar_resgate")
	var marta: Node = gp.get("_marta")
	ok(String(marta.get("expressao_atual")) == "dor_contida",
		"resgate: Marta dor contida (%s)"
		% String(marta.get("expressao_atual")))
	gp.call("_processar_rota", 12.5, marley.global_position)
	ok(_anim(corpo) == "enxugar_lagrima_outro"
		and String(corpo.get("expressao_atual")) == "carinho",
		"resgate: carinho na lagrima (%s/%s)" % [_anim(corpo),
			String(corpo.get("expressao_atual"))])

	# Abraco: carinho x coragem.
	var kaick: Node = gp.get("_kaick")
	gp.call("_iniciar_abraco_kaick")
	ok(String(corpo.get("expressao_atual")) == "carinho"
		and String(kaick.get("expressao_atual")) == "coragem",
		"abraco: carinho x coragem (%s/%s)"
		% [String(corpo.get("expressao_atual")),
			String(kaick.get("expressao_atual"))])

	# Item usado: tirar da mochila -> curativo; cantil; lata.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "bandagem")
	ok(_anim(corpo) == "tirar_item_mochila",
		"item: tira kit da mochila (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "fazer_curativo",
		"item: curativo depois (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	ok(_anim(corpo) == "abrir_garrafa"
		and String(corpo.get("expressao_atual")) == "sede",
		"item: agua abre com sede (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(_anim(corpo) == "beber_cantil",
		"item: bebe do cantil (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 6.6, marley.global_position)
	ok(_anim(corpo) == "fechar_garrafa",
		"item: fecha garrafa depois (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_ao_item_usado", "comida")
	ok(_anim(corpo) == "abrir_lata"
		and String(corpo.get("expressao_atual")) == "fome",
		"item: abre lata com fome (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(_anim(corpo) == "cortar_pao",
		"item: come depois da lata (%s)" % _anim(corpo))

	# Lanterna: acende e varre o escuro.
	_livre(corpo)
	gp.set("_lanterna_acesa", false)
	gp.call("_definir_lanterna", true)
	ok(_anim(corpo) == "acender_lanterna",
		"lanterna: acender_lanterna (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_processar_rota", 2.8, marley.global_position)
	ok(_anim(corpo) == "varrer_lanterna",
		"lanterna: varre o escuro (%s)" % _anim(corpo))
	gp.call("_definir_lanterna", false)

	# Suprimento: guarda na mochila; agua enche o cantil.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	_livre(corpo)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "guardar_item_mochila",
		"suprimento: guarda na mochila (%s)" % _anim(corpo))
	_livre(corpo)
	gp.call("_pegar_suprimento", "agua")
	_livre(corpo)
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(corpo) == "encher_cantil",
		"suprimento: enche o cantil (%s)" % _anim(corpo))

	# Perf: scan de inspecao por nivel (Baixa segura o prompt).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	gp.set("_inspecionavel_atual", null)
	gp.set("_inspecao_scan_t", 0.0)
	gp.set("_inspecao_scan_pos", Vector3.INF)
	var scans0: int = int(gp.get("_inspecao_scans"))
	gp.call("_inspecionavel_perto")
	var intervalo_baixa: float = float(gp.get("_inspecao_scan_t"))
	ok(absf(intervalo_baixa - 0.18) < 0.001
		and int(gp.get("_inspecao_scans")) - scans0 == 1,
		"perf: scan inspecao Baixa 0,18s (%.2f)"
		% intervalo_baixa)
	if cfg != null:
		cfg.set("qualidade", 2)
	gp.set("_inspecao_scan_t", 0.0)
	gp.call("_inspecionavel_perto", true)
	ok(absf(float(gp.get("_inspecao_scan_t")) - 0.06) < 0.001,
		"perf: scan inspecao Alta 0,06s (%.2f)"
		% float(gp.get("_inspecao_scan_t")))
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# HUD: alfa assentado nao reescreve o canvas.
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
		hud.call("_escrever_alfa", rotulo, 0.9)
		ok(int(hud.get("escritas_hud")) == escritas0 + 1
			and absf(rotulo.modulate.a - 0.9) < 0.001,
			"perf: HUD alfa novo escreve 1x")
		rotulo.queue_free()
	else:
		ok(false, "perf: HUD com escrita guardada")

	print("QA SISTEMAS6: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
