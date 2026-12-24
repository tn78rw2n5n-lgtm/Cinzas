extends Node
## QA Onda 11 (24h) — integracao das animacoes/expressoes/gestos
## da onda 10 no gameplay/cutscenes/voz/perf: remap sacola/
## compras/cafe/ceu/cachorro, cozinha em sequencia (leite/
## cafe/acucar/soprar), ouvinte (bolo/jornal/xicara), cafe
## devaneio/aconchego, inspecao dos 10 objetos com ciclos
## estendidos, capitulo com expressoes da onda 10, 8 emocoes
## de voz novas e tetos de CPU por nivel (boca) com escritas
## guardadas.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas11.tscn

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
		"qa_24h_sistemas11")

	# --- Voz: 8 emocoes da onda 10 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Que aconchego bom, fica aqui comigo um pouco.",
				"aconchego"],
			["MARLEY: Tô inquieto demais, não consigo ficar parado.",
				"inquietacao"],
			["MARLEY: Viajei aqui agora, olhando o céu da noite.",
				"devaneio"],
			["MARLEY: Só entre a gente, segredo nosso aqui.",
				"cumplicidade"],
			["MARLEY: Que estranho isso aqui, tudo diferente aqui.",
				"estranheza"],
			["MARLEY: Tô manso agora, sem pressa nenhuma agora.",
				"mansidao"],
			["MARLEY: Aperto no peito aqui, falta ar aqui dentro.",
				"aperto_peito"],
			["MARLEY: Tô leve agora, o peso saiu de mim.",
				"leveza"],
			["MARLEY: (aconchegado) Fica.", "aconchego"],
			["MARLEY: (inquieta) Espera.", "inquietacao"],
			["MARLEY: (devaneando) Hmm.", "devaneio"],
			["MARLEY: (cúmplice) Shh.", "cumplicidade"],
			["MARLEY: (estranhando) Ué.", "estranheza"],
			["MARLEY: (mansa) Pronto.", "mansidao"],
			["MARLEY: (com aperto no peito) Ai.", "aperto_peito"],
			["MARLEY: (com leveza) Bora.", "leveza"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Sem aconchego, ele volta.") != "aconchego",
		"voz: sem aconchego nao vira aconchego")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["aconchego", "inquietacao", "devaneio",
			"cumplicidade", "estranheza", "mansidao",
			"aperto_peito", "leveza"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: tabela unica + perfil comodo + ambiente ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and absf(float(tabela[0]["boca_amplitude_s"]) - 0.04) < 0.001
		and absf(float(tabela[1]["boca_amplitude_s"]) - 0.02) < 0.001
		and absf(float(tabela[2]["boca_amplitude_s"])) < 0.001,
		"perf: tabela boca amplitude por nivel")
	var comodo_a: Dictionary = Visual.perfil_comodo_leitura(
		"cozinha", 1)
	var comodo_b: Dictionary = Visual.perfil_comodo("cozinha", 1)
	comodo_b["exposicao"] = 9.9
	ok(comodo_a.is_read_only()
		and float(comodo_a["exposicao"]) < 2.0
		and comodo_a.size() > 10,
		"perf: perfil comodo leitura somente-leitura (%d chaves)"
		% comodo_a.size())
	var ambiente: Node = Audio.criar_ambiente_cidade()
	add_child(ambiente)
	ambiente.call("definir_dialogo", true)
	var dialogo0: int = int(ambiente.get("escritas_dialogo"))
	for i_dial: int in 10:
		ambiente.call("definir_dialogo", true)
	ok(int(ambiente.get("escritas_dialogo")) == dialogo0,
		"perf: dialogo assentado nao rearma hold")
	ambiente.call("silenciar", true)
	var silencio0: int = int(ambiente.get("escritas_silencio"))
	for i_sil: int in 10:
		ambiente.call("silenciar", true)
	ok(int(ambiente.get("escritas_silencio")) == silencio0,
		"perf: silencio assentado nao reescreve")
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

	# Remap do diretor pras animacoes da onda 10.
	for par2: Array in [
			["marley", "pegar_sacola", "pegar_sacola_mercado"],
			["marquise", "guardar_compras",
				"guardar_compras_geladeira"],
			["marquise", "fazer_cafe", "coar_cafe_pano"],
			["marley", "olhar_ceu", "olhar_ceu_noite"],
			["marley", "chamar_cachorro",
				"chamar_cachorro_quintal"]]:
		var corpo_remap: Node = corpo if String(par2[0]) == "marley" \
			else atores[String(par2[0])]
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo_remap) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo_remap)])

	# Cozinha da Marquise em sequencia (onda 10):
	# suco->leite->cafe->acucar->soprar.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "servir_suco_copo")
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "esquentar_leite_fogao",
		"cozinha: esquenta o leite (%s)" % _anim(marquise))
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "coar_cafe_pano",
		"cozinha: coa o cafe (%s)" % _anim(marquise))
	gp.call("_processar_rota", 4.6, marley.global_position)
	ok(_anim(marquise) == "por_acucar_cafe",
		"cozinha: poe o acucar (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.4, marley.global_position)
	ok(_anim(marquise) == "soprar_cafe_xicara",
		"cozinha: sopra a xicara (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 10.
	for par3: Array in [
			["MARLEY: (aconchegado) Fica.", "expr_aconchego"],
			["MARLEY: (inquieto) Espera.", "expr_inquietacao"],
			["MARLEY: (em devaneio) Hmm.", "expr_devaneio"],
			["MARLEY: (cúmplice) Shh.", "expr_cumplicidade"],
			["MARLEY: (com estranheza) Ué.", "expr_estranheza"],
			["MARLEY: (manso) Pronto.", "expr_mansidao"],
			["MARLEY: (peito apertado) Ai.", "expr_aperto_peito"],
			["MARLEY: (leve) Bora.", "expr_leveza"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["AMARIC: Vem pro banco do quintal.",
				"vem_banco_quintal"],
			["MARLEY: Olha o céu, mãe.", "olha_ceu"],
			["MARQUISE: Traz a sacola pra mim.", "traz_sacola"],
			["MARQUISE: Guarda as compras na geladeira.",
				"guarda_compras"],
			["AMARIC: Faz um café pra gente.", "faz_cafe"],
			["JOSIAS: Senta no banco um pouco.", "senta_banco"],
			["MARLEY: Chama o cachorro aqui.",
				"chama_cachorro"],
			["AMARIC: Fecha o portão quando sair.",
				"fecha_portao_gesto"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 10 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_aconchego", "aconchego"],
			["gesto:marley:expr_inquietacao", "inquietacao"],
			["gesto:marley:expr_devaneio", "devaneio"],
			["gesto:marley:expr_cumplicidade", "cumplicidade"],
			["gesto:marley:expr_estranheza", "estranheza"],
			["gesto:marley:expr_mansidao", "mansidao"],
			["gesto:marley:expr_aperto_peito", "aperto_peito"],
			["gesto:marley:expr_leveza", "leveza"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: bolo sentado, Josias jornal, Marquise xicara.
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
	for i_fala: int in 400:
		_livre(josias)
		_livre(amaric)
		_livre(marquise)
		gp.call("_atualizar_falante",
			"MARLEY: " + String(falas_variadas[
				i_fala % falas_variadas.size()])
			+ " (%d)" % i_fala, "")
		if _anim(amaric) == "comer_bolo_sentado":
			bolo_ok = true
		if _anim(josias) == "ler_jornal_sentado":
			jornal_ok = true
		if _anim(marquise) in ["lavar_xicara_pia",
				"secar_xicara_pano", "guardar_xicara_armario"]:
			xicara_ok = true
	ok(bolo_ok, "ouvinte: come o bolo sentado a mesa")
	ok(jornal_ok, "ouvinte: Josias le o jornal")
	ok(xicara_ok, "ouvinte: Marquise lava/seca/guarda xicara")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: nostalgia -> descanso -> aconchego.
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

	# Inspecao onda 10 nos 10 objetos (ciclos estendidos).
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
					"anotar_recado_geladeira"]],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor",
					"olhar_ceu_noite"]],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira",
					"chamar_cachorro_quintal"]],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo",
					"soprar_cafe_xicara", "lavar_xicara_pia"]],
			["janela",
				["abrir_cortina", "fechar_persiana",
					"limpar_janela", "olhar_janela_noite",
					"borrifar_agua_planta",
					"acender_luz_quintal",
					"apontar_estrela_ceu"]],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso",
					"anotar_recado_geladeira"]],
			["caixinha",
				["abrir_envelope", "fechar_garrafa",
					"procurar_gaveta", "ler_carta_sentado",
					"abrir_caixa_papelao",
					"fechar_caixa_papelao",
					"dobrar_toalha_mesa"]],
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
					"puxar_portao_garagem"]],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras",
					"anotar_recado_geladeira",
					"ler_jornal_sentado"]],
			["relogio",
				["trocar_lampada", "ajustar_quadro_parede",
					"fechar_armario_cozinha",
					"pegar_prato_armario",
					"guardar_prato_armario",
					"pegar_xicara_armario",
					"guardar_xicara_armario"]]]:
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
			"inspecao %s onda10: %s" % [tipo_nome, str(ciclo)])
		gp.call("_encerrar_inspecao", true)
	# Caderno quinta visita: le o jornal sentado.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 5:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 4:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "ler_jornal_sentado",
			"inspecao caderno 5a visita: jornal (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
	# Encerrar para a segura da onda 10 (olhar o ceu).
	if por_tipo.has("foto"):
		var foto: Node3D = por_tipo["foto"]
		marley.global_position = foto.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		gp.call("_iniciar_inspecao", foto)
		gp.call("_processar_inspecao", 0.7)
		for i_giro2: int in 5:
			gp.call("_girar_inspecao", 1.0)
		ok(_anim(corpo) == "olhar_ceu_noite",
			"inspecao foto: olha o ceu (%s)" % _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "olhar_ceu_noite",
			"inspecao: segura onda10 nao vaza (%s)" % _anim(corpo))

	# Perf: celular na mesa assentado nao reescreve.
	var celular: Node3D = gp.get("_celular")
	if celular != null:
		celular.visible = true
		gp.set("_celular_modo", "mesa")
		gp.set("_celular_transicao", 1.0)
		gp.set("_celular_mesa_assentado", false)
		var celular_escritas0: int = int(
			gp.get("_celular_escritas"))
		for i_cel: int in 5:
			gp.call("_atualizar_celular", 0.016)
		ok(int(gp.get("_celular_escritas"))
				- celular_escritas0 == 1,
			"perf: celular mesa assentado 1 escrita em 5")
	else:
		ok(false, "perf: celular presente")

	# Perf: boca amplitude na taxa do nivel (Baixa) + LRU.
	var cfg: Node = get_tree().root.get_node_or_null("Config")
	var qualidade_antes: int = int(cfg.get("qualidade")) \
		if cfg != null else 3
	if cfg != null:
		cfg.set("qualidade", 0)
	var envelope_teste := PackedFloat32Array()
	envelope_teste.resize(200)
	for i_env: int in 200:
		envelope_teste[i_env] = 0.5
	gp.set("_boca_corpo", corpo)
	gp.set("_boca_envelope", envelope_teste)
	gp.set("_boca_t", 0.0)
	gp.set("_boca_escrita_t", 0.0)
	var boca0: int = int(gp.get("_boca_escritas"))
	for i_boca: int in 6:
		gp.call("_atualizar_boca", 0.016)
	var escritas_boca: int = int(gp.get("_boca_escritas")) - boca0
	ok(escritas_boca >= 1 and escritas_boca <= 3,
		"perf: boca Baixa 0,04s (%d escritas em 6)"
		% escritas_boca)
	gp.call("_desligar_boca")
	var cache_boca: Dictionary = gp.get("_boca_cache")
	var ordem_boca: Array = gp.get("_boca_cache_ordem")
	var chave_alvo: String = "MARLEY: Alvo onda11.|3.0|aconchego|0"
	cache_boca[chave_alvo] = PackedFloat32Array([0.5])
	ordem_boca.clear()
	ordem_boca.append("velha1")
	ordem_boca.append(chave_alvo)
	ordem_boca.append("velha2")
	gp.call("_envelope_da_voz", "MARLEY: Alvo onda11.", 3.0,
		"aconchego")
	ok(String(ordem_boca[ordem_boca.size() - 1]) == chave_alvo,
		"perf: envelope cache promove hit (LRU)")
	cache_boca.erase(chave_alvo)
	ordem_boca.clear()
	if cfg != null:
		cfg.set("qualidade", qualidade_antes)

	# Cafe na janela: devaneio no apoiar, aconchego no casaco.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "devaneio",
		"cafe: devaneio no apoiar (%s)"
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
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio inquietacao entre sintonias; recompor mansidao.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 10.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "inquietacao",
		"radio: inquietacao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 16.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "mansidao",
		"recompor: mansidao (%s)"
		% String(corpo.get("expressao_atual")))

	# Item agua: leveza depois do enxaguar; sintomas aperto.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	gp.call("_processar_rota", 15.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "leveza",
		"item: agua leveza (%s)"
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

	# Suprimento comida: apetite -> cumplicidade.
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

	# Tiros do Farol: protecao -> inquietacao -> vigilia.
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

	# Perf: HUD examinar/foco/opacidade assentados.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_examinar_distancia", "Foto", 1.24)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_ex: int in 10:
			hud.call("definir_examinar_distancia", "Foto", 1.21)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD examinar distancia assentado")
		hud.call("definir_modo_foco", true)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_foco_hud: int in 10:
			hud.call("definir_modo_foco", true)
		ok(int(hud.get("escritas_hud")) == escritas1,
			"perf: HUD modo foco assentado nao reescreve")
		hud.call("definir_modo_foco", false)
		hud.call("definir_hud_opacidade", 0.8)
		var escritas2: int = int(hud.get("escritas_hud"))
		for i_op: int in 10:
			hud.call("definir_hud_opacidade", 0.8)
		ok(int(hud.get("escritas_hud")) == escritas2,
			"perf: HUD opacidade assentada nao reescreve")
		hud.call("definir_hud_opacidade", 1.0)
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera janela/limites pitch assentados.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_janela", true, Vector3(1, 2, 3), 1.0)
		var janela0: int = int(rig.get("escritas_janela"))
		for i_jan: int in 10:
			rig.call("definir_janela", true, Vector3(1, 2, 3), 1.0)
		ok(int(rig.get("escritas_janela")) == janela0,
			"perf: camera janela assentada nao reescreve")
		rig.call("definir_janela", false)
		rig.call("definir_limites_pitch", -0.4, 0.4)
		var limites0: int = int(rig.get("escritas_limites_pitch"))
		for i_lim: int in 10:
			rig.call("definir_limites_pitch", -0.4, 0.4)
		ok(int(rig.get("escritas_limites_pitch")) == limites0,
			"perf: camera limites pitch assentados")
		rig.call("definir_limites_pitch", INF, -INF)
	else:
		ok(false, "perf: rig presente")

	print("QA SISTEMAS11: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
