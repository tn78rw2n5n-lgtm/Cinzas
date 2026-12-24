extends Node
## QA Onda 12 (24h) — integracao das animacoes/expressoes/gestos
## da onda 11 no gameplay/cutscenes/voz/perf: remap porta/
## peitoril/espelho, cozinha em sequencia (copo/hora), ouvinte
## (agua/oculos/ventilador), cafe quietude/abrigo, inspecao
## dos 10 objetos com ciclos estendidos, capitulo com
## expressoes da onda 11, 8 emocoes de voz novas e tetos de
## CPU por nivel (brilho do celular) com escritas guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas12.tscn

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
		"qa_24h_sistemas12")

	# --- Voz: 8 emocoes da onda 11 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Aqui tô abrigado, abrigo seguro aqui.",
				"abrigo"],
			["MARLEY: Que susto foi esse, quase pulei da cadeira.",
				"sobressalto"],
			["MARLEY: Olhos pesados demais, sonolência batendo aqui.",
				"sonolencia"],
			["MARLEY: Só a gente sabe disso, perto assim de você.",
				"intimidade"],
			["MARLEY: Que vergonha de mim, vergonha do que eu fiz.",
				"pudor"],
			["MARLEY: Deixa que eu cuido, cuido de você aqui.",
				"desvelo"],
			["MARLEY: Quietude boa aqui, tudo quieto agora aqui.",
				"quietude"],
			["MARLEY: Tô esperando ela voltar, aguardando aqui na porta.",
				"aguardo"],
			["MARLEY: (em abrigo) Fica.", "abrigo"],
			["MARLEY: (sobressalto) Ai!", "sobressalto"],
			["MARLEY: (olhos pesados) Hmm.", "sonolencia"],
			["MARLEY: (com intimidade) Shh.", "intimidade"],
			["MARLEY: (com pudor) Desculpa.", "pudor"],
			["MARLEY: (com desvelo) Pronto.", "desvelo"],
			["MARLEY: (em quietude) Bora.", "quietude"],
			["MARLEY: (aguardando) Espera.", "aguardo"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem abrigo, ele volta.") != "abrigo",
		"voz: sem abrigo nao vira abrigo")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["abrigo", "sobressalto", "sonolencia",
			"intimidade", "pudor", "desvelo",
			"quietude", "aguardo"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + cache visual + ambiente/trilha ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["brilho_celular_s"]) - 0.05) < 0.001
		and absf(float(tabela[1]["brilho_celular_s"]) - 0.025) < 0.001
		and absf(float(tabela[2]["brilho_celular_s"])) < 0.001,
		"perf: tabela brilho celular por nivel")
	var params_luz: Dictionary = Visual.parametros_luz_destaque(1)
	var estado_cache: Dictionary = Visual.estado_cache()
	ok(params_luz.size() == 3
		and int(estado_cache.get("luz_destaque", 0)) >= 1
		and estado_cache.has("perfis_comodo"),
		"perf: estado cache enxerga luz/perfis (%s)"
		% str(estado_cache))
	Visual.limpar_cache()
	ok(int(Visual.estado_cache().get("luz_destaque", -1)) == 0,
		"perf: limpar cache solta luz de destaque")
	var ambiente: Node = Audio.criar_ambiente_cidade()
	add_child(ambiente)
	ambiente.call("definir_qualidade", 0)
	var qualidade0: int = int(ambiente.get("escritas_qualidade"))
	for i_qual: int in 10:
		ambiente.call("definir_qualidade", 0)
	ok(int(ambiente.get("escritas_qualidade")) == qualidade0,
		"perf: ambiente qualidade assentada nao reescreve")
	ambiente.queue_free()
	var trilha: Node = Audio.criar_trilha_noite()
	add_child(trilha)
	trilha.set("_peso_piano", 0.75)
	trilha.call("definir_peso_piano", 0.75)
	var peso0: int = int(trilha.get("escritas_peso_piano"))
	for i_peso: int in 10:
		trilha.call("definir_peso_piano", 0.75)
	ok(int(trilha.get("escritas_peso_piano")) == peso0,
		"perf: trilha peso piano assentado nao acorda")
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

	# Remap do diretor pras animacoes da onda 11.
	for par2: Array in [
			["marley", "abrir_porta",
				"abrir_porta_quarto_devagar"],
			["marley", "fechar_porta",
				"fechar_porta_quarto_devagar"],
			["marley", "sentar_janela",
				"sentar_peitoril_janela"],
			["marley", "levantar_janela",
				"levantar_peitoril_janela"],
			["marquise", "pentear_cabelo",
				"pentear_cabelo_espelho"],
			["marley", "ajeitar_camisa",
				"ajeitar_camisa_espelho"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])
	corpo.set("sentado", false)

	# Cozinha da Marquise em sequencia (onda 12):
	# soprar->por copo->conferir hora.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "soprar_cafe_xicara")
	gp.call("_processar_rota", 3.4, marley.global_position)
	ok(_anim(marquise) == "por_copo_criado_mudo",
		"cozinha: poe o copo (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.2, marley.global_position)
	ok(_anim(marquise) == "conferir_hora_relogio",
		"cozinha: confere a hora (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 11.
	for par3: Array in [
			["MARLEY: (em abrigo) Fica.", "expr_abrigo"],
			["MARLEY: (sobressalto) Ai!", "expr_sobressalto"],
			["MARLEY: (olhos pesados) Hmm.", "expr_sonolencia"],
			["MARLEY: (com intimidade) Shh.", "expr_intimidade"],
			["MARLEY: (com pudor) Desculpa.", "expr_pudor"],
			["MARLEY: (com desvelo) Pronto.", "expr_desvelo"],
			["MARLEY: (em quietude) Bora.", "expr_quietude"],
			["MARLEY: (aguardando) Espera.", "expr_aguardo"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARQUISE: Vem pro quarto um pouco.", "vem_quarto"],
			["MARLEY: Olha a rua, mãe.", "olha_rua"],
			["AMARIC: Traz a lanterna pra mim.", "traz_lanterna"],
			["MARQUISE: Põe o celular pra carregar.",
				"poe_celular_carregar"],
			["JOSIAS: Senta no peitoril um pouco.",
				"senta_peitoril"],
			["AMARIC: Fecha a janela quando sair.",
				"fecha_janela_gesto"],
			["MARLEY: Acende a luz do corredor.",
				"acende_luz_gesto"],
			["MARQUISE: Vem pro banheiro lavar a mão.",
				"vem_banheiro"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 11 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_abrigo", "abrigo"],
			["gesto:marley:expr_sobressalto", "sobressalto"],
			["gesto:marley:expr_sonolencia", "sonolencia"],
			["gesto:marley:expr_intimidade", "intimidade"],
			["gesto:marley:expr_pudor", "pudor"],
			["gesto:marley:expr_desvelo", "desvelo"],
			["gesto:marley:expr_quietude", "quietude"],
			["gesto:marley:expr_aguardo", "aguardo"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: agua sentado, Josias oculos, Marquise ventilador.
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
		if _anim(marquise) in ["ajustar_ventilador_mesa",
				"conferir_hora_relogio",
				"carregar_celular_tomada"]:
			xicara_ok = true
	ok(bolo_ok, "ouvinte: bebe agua sentado a mesa")
	ok(jornal_ok, "ouvinte: Josias guarda os oculos")
	ok(xicara_ok, "ouvinte: Marquise ventilador/hora/celular")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: nostalgia -> descanso -> aconchego -> sono.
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

	# Inspecao onda 11 nos 10 objetos (ciclos estendidos).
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
					"pendurar_mochila_cabide_quarto"]],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor",
					"olhar_ceu_noite",
					"pentear_cabelo_espelho"]],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira",
					"chamar_cachorro_quintal",
					"acenar_janela_rua"]],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo",
					"soprar_cafe_xicara", "lavar_xicara_pia",
					"beber_agua_criado_mudo",
					"por_copo_criado_mudo"]],
			["janela",
				["abrir_cortina", "fechar_persiana",
					"limpar_janela", "olhar_janela_noite",
					"borrifar_agua_planta",
					"acender_luz_quintal",
					"apontar_estrela_ceu",
					"olhar_rua_janela",
					"fechar_tranca_janela"]],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso",
					"anotar_recado_geladeira",
					"procurar_lanterna_gaveta"]],
			["caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado",
					"abrir_caixa_papelao",
					"fechar_caixa_papelao",
					"dobrar_toalha_mesa",
					"dobrar_pijama_cama"]],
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
					"por_tenis_prateleira"]],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras",
					"anotar_recado_geladeira",
					"ler_jornal_sentado",
					"conferir_hora_relogio"]],
			["relogio",
				["trocar_lampada", "ajustar_quadro_parede",
					"fechar_armario_cozinha",
					"pegar_prato_armario",
					"guardar_prato_armario",
					"pegar_xicara_armario",
					"guardar_xicara_armario",
					"por_despertador_criado_mudo",
					"desligar_despertador_criado_mudo"]]]:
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
			"inspecao %s onda11: %s" % [tipo_nome, str(ciclo)])
		gp.call("_encerrar_inspecao", true)
	# Caderno setima visita acumulada: confere a hora.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 6:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 5:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "conferir_hora_relogio",
			"inspecao caderno 7a visita: hora (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	# Encerrar para a segura da onda 11 (olhar a rua).
	if por_tipo.has("janela"):
		var janela_peca: Node3D = por_tipo["janela"]
		marley.global_position = janela_peca.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", janela_peca)
		gp.call("_processar_inspecao", 0.7)
		for i_giro2: int in 8:
			gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "olhar_rua_janela",
			"inspecao janela: olha a rua (%s)" % _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "olhar_rua_janela",
			"inspecao: segura onda11 nao vaza (%s)" % _anim(corpo))

	# Perf: brilho do celular na taxa do nivel (Baixa).
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	var celular: Node3D = gp.get("_celular")
	if celular != null:
		celular.visible = true
		gp.set("_celular_modo", "mesa")
		gp.set("_celular_transicao", 1.0)
		gp.set("_celular_mesa_assentado", true)
		gp.set("_celular_brilho", 1.0)
		gp.set("_celular_brilho_t", 0.0)
		gp.set("_celular_brilho_visto", -1.0)
		var brilho0: int = int(gp.get("_celular_brilho_escritas"))
		for i_brilho: int in 6:
			gp.call("_atualizar_celular", 0.016)
		var escritas_brilho: int = int(
			gp.get("_celular_brilho_escritas")) - brilho0
		ok(escritas_brilho >= 1 and escritas_brilho <= 3,
			"perf: brilho celular Baixa 0,05s (%d escritas em 6)"
			% escritas_brilho)
		gp.set("_celular_brilho", 0.0)
	else:
		ok(false, "perf: celular presente")
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Cafe na janela: quietude no apoiar, abrigo no casaco.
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
	gp.call("_processar_cafe", 3.0)  # beber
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

	# Radio aguardo entre sintonias; recompor quietude.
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

	# Item agua: quietude depois da leveza; sintomas aguardo.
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

	# Suprimento comida: apetite -> cumplicidade -> desvelo.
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

	# Tiros do Farol: protecao -> inquietacao -> vigilia -> susto.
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

	# Perf: HUD letterbox/fade/flash assentados.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_letterbox", true)
		hud.set("_letterbox_t", 1.0)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_lb: int in 10:
			hud.call("definir_letterbox", true)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD letterbox assentado nao reescreve")
		hud.call("definir_fade", 0.5)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_fade: int in 10:
			hud.call("definir_fade", 0.5)
		ok(int(hud.get("escritas_hud")) == escritas1,
			"perf: HUD fade assentado nao reescreve")
		hud.call("definir_flash", 0.4)
		var escritas2: int = int(hud.get("escritas_hud"))
		for i_flash: int in 10:
			hud.call("definir_flash", 0.4)
		ok(int(hud.get("escritas_hud")) == escritas2,
			"perf: HUD flash assentado nao reescreve")
		hud.call("definir_fade", 0.0)
		hud.call("definir_flash", 0.0)
		hud.call("definir_letterbox", false)
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera cine/limites comodo assentados.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_enquadramento_cinematografico",
			true, 1.0)
		var cine0: int = int(rig.get("escritas_cine"))
		for i_cine: int in 10:
			rig.call("definir_enquadramento_cinematografico",
				true, 1.0)
		ok(int(rig.get("escritas_cine")) == cine0,
			"perf: camera cine assentado nao reescreve")
		rig.call("definir_enquadramento_cinematografico",
			false, 1.0)
		rig.call("definir_limites_comodo", 3.0, 0.0)
		var comodo0: int = int(rig.get("escritas_limites_comodo"))
		for i_comodo: int in 10:
			rig.call("definir_limites_comodo", 3.0, 0.0)
		ok(int(rig.get("escritas_limites_comodo")) == comodo0,
			"perf: camera limites comodo assentados")
		rig.call("definir_limites_comodo", INF, -INF)
	else:
		ok(false, "perf: rig presente")

	print("QA SISTEMAS12: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
