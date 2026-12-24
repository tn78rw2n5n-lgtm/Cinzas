extends Node
## QA Onda 15 (24h) — integracao das animacoes/expressoes/gestos
## da onda 14 (canto de estudo) no gameplay/cutscenes/voz/perf:
## remap estudo/notebook/fone/mochila, casa em sequencia (mesa
## de estudo/post-it), ouvinte (cadeira/queixo/livro/caderno),
## cafe interesse/compreensao, inspecao dos 10 objetos com
## ciclos estendidos, capitulo com expressoes da onda 14, 8
## emocoes de voz novas e guardas de escrita (lanterna por
## nivel, otimizacao, sons espaciais, HUD, camera, visual).
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas15.tscn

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
		"qa_24h_sistemas15")

	# --- Voz: 8 emocoes da onda 14 inferidas do texto/rubrica ---
	for par: Array in [
			["MARLEY: Tô focado demais aqui, concentrado nisso aqui agora.",
				"foco_estudo"],
			["MARLEY: Tô interessado demais aqui, interesse grande nisso aqui.",
				"interesse"],
			["MARLEY: Agora eu entendi isso aqui, faz sentido isso aqui agora.",
				"compreensao"],
			["MARLEY: Tô confuso demais aqui, confusão grande na minha cabeça.",
				"confusao_estudo"],
			["MARLEY: Pensando forte nisso aqui, esforço mental grande demais aqui.",
				"esforco_mental"],
			["MARLEY: Que alívio bom demais aqui, tô aliviado demais aqui.",
				"alivio_estudo"],
			["MARLEY: Tô espantado demais aqui, espanto grande demais aqui.",
				"espanto_estudo"],
			["MARLEY: Determinado a estudar isso aqui, firme no estudo até o fim.",
				"determinacao_estudo"],
			["MARLEY: (focado no estudo) Peraí.", "foco_estudo"],
			["MARLEY: (interessado) Conta mais.", "interesse"],
			["MARLEY: (compreendendo) Ah, tá.", "compreensao"],
			["MARLEY: (confuso com) Como assim?", "confusao_estudo"],
			["MARLEY: (esforço mental) Pensa, Marley.", "esforco_mental"],
			["MARLEY: (alívio do estudo) Ufa.", "alivio_estudo"],
			["MARLEY: (espantado) Quê?", "espanto_estudo"],
			["MARLEY: (determinado a estudar) Bora.",
				"determinacao_estudo"]]:
		var inferida: String = Audio.emocao_inferida(String(par[0]))
		ok(inferida == String(par[1]),
			"voz: %s inferida (%s)" % [String(par[1]), inferida])
	ok(Audio.emocao_inferida(
			"MARLEY: Não tô focado demais aqui.") != "foco_estudo",
		"voz: nao focado nao vira foco")
	var fala_voz: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez na rua."
	var pcm_neutro: AudioStreamWAV = Audio.voz_fala("",
		fala_voz, 3.0, "neutro", 1)
	for emocao: String in ["foco_estudo", "interesse",
			"compreensao", "confusao_estudo", "esforco_mental",
			"alivio_estudo", "espanto_estudo",
			"determinacao_estudo"]:
		var pcm: AudioStreamWAV = Audio.voz_fala("", fala_voz,
			3.0, emocao, 1)
		ok(pcm != null and pcm_neutro != null
			and pcm.data != pcm_neutro.data,
			"voz: %s sintetiza diferente do neutro" % emocao)

	# --- Perf: visual cache + sons espaciais + otimizacao ---
	var estado_cache: Dictionary = Visual.estado_cache()
	ok(estado_cache.has("registro")
		and estado_cache.has("parallax")
		and int(estado_cache.get("registro", -1)) >= 0
		and int(estado_cache.get("parallax", -1)) >= 0,
		"perf: estado cache enxerga registro/parallax (%s)"
		% str(estado_cache))
	var sons: Node = Audio.criar_sons_espaciais()
	add_child(sons)
	sons.call("definir_qualidade", 0)
	var qualidade0: int = int(sons.get("escritas_qualidade_espacial"))
	for i_qual: int in 10:
		sons.call("definir_qualidade", 0)
	ok(int(sons.get("escritas_qualidade_espacial")) == qualidade0,
		"perf: qualidade espacial assentada nao revarre vozes")
	sons.queue_free()
	var otim: Node = Otimizacao.new()
	add_child(otim)
	var alvo_falso := Node3D.new()
	add_child(alvo_falso)
	otim.call("definir_alvo", alvo_falso)
	var otim0: int = int(otim.get("escritas_otim"))
	for i_alvo: int in 10:
		otim.call("definir_alvo", alvo_falso)
	ok(int(otim.get("escritas_otim")) == otim0,
		"perf: otimizacao alvo assentado nao revarre")
	otim.call("definir_modo_interior", 1)
	var otim1: int = int(otim.get("escritas_otim"))
	for i_modo: int in 10:
		otim.call("definir_modo_interior", 1)
	ok(int(otim.get("escritas_otim")) == otim1,
		"perf: otimizacao modo interior assentado nao revarre")
	otim.call("definir_camera_referencia", null)
	var otim2: int = int(otim.get("escritas_otim"))
	for i_cam: int in 10:
		otim.call("definir_camera_referencia", null)
	ok(int(otim.get("escritas_otim")) == otim2,
		"perf: otimizacao camera assentada nao revarre")
	otim.queue_free()
	alvo_falso.queue_free()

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

	# Remap do diretor pras animacoes da onda 14.
	for par2: Array in [
			["marley", "sentar_estudo",
				"sentar_cadeira_estudo"],
			["marley", "levantar_estudo",
				"levantar_cadeira_estudo"],
			["marley", "abrir_notebook",
				"abrir_notebook_mesa"],
			["marley", "fechar_notebook",
				"fechar_notebook_mesa"],
			["marley", "por_fone",
				"por_fone_ouvido_estudo"],
			["marley", "tirar_fone",
				"tirar_fone_ouvido_estudo"],
			["marley", "pegar_mochila",
				"pegar_mochila_cadeira_estudo"]]:
		gp.call("_animacao", String(par2[0]), String(par2[1]))
		ok(_anim(corpo) == String(par2[2]),
			"remap: %s -> %s (%s)" % [String(par2[1]),
				String(par2[2]), _anim(corpo)])
	corpo.set("sentado", false)

	# Casa da Marquise em sequencia (onda 15):
	# ... -> limpar mesa varanda -> arrumar mesa de
	# estudo -> colar post-it.
	var marquise: Node = atores["marquise"]
	marquise.set("sentado", false)
	gp.call("_animacao", "marquise", "conferir_hora_relogio")
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.6, marley.global_position)
	gp.call("_processar_rota", 3.6, marley.global_position)
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "limpar_mesa_varanda_pano",
		"casa: limpa a mesa da varanda (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "arrumar_mesa_estudo_pano",
		"casa: arruma a mesa de estudo (%s)" % _anim(marquise))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(_anim(marquise) == "colar_postit_parede_estudo",
		"casa: cola o post-it (%s)" % _anim(marquise))

	# Expressao da fala: rubricas da onda 14.
	for par3: Array in [
			["MARLEY: (focado no estudo) Peraí.",
				"expr_foco_estudo"],
			["MARLEY: (interessado) Conta mais.",
				"expr_interesse"],
			["MARLEY: (compreendendo) Ah, tá.",
				"expr_compreensao"],
			["MARLEY: (confuso com) Como assim?",
				"expr_confusao_estudo"],
			["MARLEY: (esforço mental) Pensa.",
				"expr_esforco_mental"],
			["MARLEY: (alívio do estudo) Ufa.",
				"expr_alivio_estudo"],
			["MARLEY: (espantado) Quê?",
				"expr_espanto_estudo"],
			["MARLEY: (determinado a estudar) Bora.",
				"expr_determinacao_estudo"]]:
		var expr: String = String(gp.call("_expressao_da_fala",
			String(par3[0])))
		ok(expr == String(par3[1]),
			"expressao: %s (%s)" % [String(par3[1]), expr])

	# Gesto da fala: gestos novos do diretor.
	for par4: Array in [
			["MARQUISE: Vem pra mesa de estudo um pouco.",
				"vem_mesa_estudo"],
			["MARQUISE: Vem estudar um pouco.", "vem_estudo"],
			["JOSIAS: Senta pra estudar um pouco.",
				"senta_estudo"],
			["AMARIC: Olha o mapa, Marley.", "olha_mapa"],
			["JOSIAS: Traz o caderno pra mim.", "traz_caderno"],
			["MARQUISE: Acende a luminária aí.",
				"acende_luminaria_gesto"],
			["MARLEY: Põe o fone um pouco.", "poe_fone_gesto"],
			["AMARIC: Mostra o notebook pra ele.",
				"mostra_notebook"]]:
		var gesto: String = String(gp.call("_gesto_da_fala",
			String(par4[0])))
		ok(gesto == String(par4[1]),
			"gesto da fala: %s (%s)" % [String(par4[1]), gesto])

	# expr_ da onda 14 vira emocao de voz propria.
	for par5: Array in [
			["gesto:marley:expr_foco_estudo", "foco_estudo"],
			["gesto:marley:expr_interesse", "interesse"],
			["gesto:marley:expr_compreensao", "compreensao"],
			["gesto:marley:expr_confusao_estudo",
				"confusao_estudo"],
			["gesto:marley:expr_esforco_mental",
				"esforco_mental"],
			["gesto:marley:expr_alivio_estudo", "alivio_estudo"],
			["gesto:marley:expr_espanto_estudo",
				"espanto_estudo"],
			["gesto:marley:expr_determinacao_estudo",
				"determinacao_estudo"]]:
		var emocao_acao: String = String(gp.call(
			"_emocao_da_acao", String(par5[0])))
		ok(emocao_acao == String(par5[1]),
			"voz da acao: %s (%s)" % [String(par5[1]),
				emocao_acao])

	# Ouvinte: cadeira/queixo sentado, Josias livro/caderno,
	# Marquise mesa de estudo em pe.
	var josias: Node = atores["josias"]
	josias.set("sentado", true)
	var amaric: Node = atores["amaric"]
	amaric.set("sentado", true)
	marquise.set("sentado", false)
	var cadeira_ok: bool = false
	var queixo_ok: bool = false
	var livro_ok: bool = false
	var caderno_ok: bool = false
	var mesa_ok: bool = false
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
		if _anim(amaric) == "girar_cadeira_estudo":
			cadeira_ok = true
		if _anim(amaric) == "apoiar_queixo_estudo":
			queixo_ok = true
		if _anim(josias) == "ler_livro_estudo_mesa":
			livro_ok = true
		if _anim(josias) == "anotar_caderno_estudo":
			caderno_ok = true
		if _anim(marquise) == "arrumar_mesa_estudo_pano":
			mesa_ok = true
	ok(cadeira_ok, "ouvinte: gira a cadeira sentado")
	ok(queixo_ok, "ouvinte: apoia o queixo sentado")
	ok(livro_ok, "ouvinte: Josias le o livro de estudo")
	ok(caderno_ok, "ouvinte: Josias anota no caderno")
	ok(mesa_ok, "ouvinte: Marquise arruma a mesa de estudo")

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)

	# Descanso pos-janta: ... -> descontracao -> alivio.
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
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "descontracao",
		"exploracao: descontracao assentada (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.8, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "alivio_estudo",
		"exploracao: alivio assentado (%s)"
		% String(corpo.get("expressao_atual")))
	# Inspecao onda 14 nos 10 objetos (ciclos estendidos).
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
					"arrumar_cadeira_varanda",
					"por_fone_ouvido_estudo"]],
			["foto",
				["enxugar_rosto", "olhar_fotografia",
					"ajustar_quadro_parede", "cheirar_flor",
					"olhar_ceu_noite",
					"pentear_cabelo_espelho",
					"pendurar_camisa_cabide_lavanderia",
					"ler_carta_varanda",
					"pendurar_mapa_parede_estudo"]],
			["animal",
				["colher_fruta", "oferecer_semente_papagaio",
					"assobiar_papagaio",
					"lavar_fruta_torneira",
					"chamar_cachorro_quintal",
					"acenar_janela_rua",
					"encher_balde_tanque",
					"chamar_gato_varanda",
					"acariciar_gato_varanda",
					"ajustar_fone_ouvido_estudo"]],
			["xicara",
				["apoiar_xicara_peitoril",
					"segurar_xicara_janela",
					"soprar_sopa_quente", "brindar_copo",
					"soprar_cafe_xicara", "lavar_xicara_pia",
					"beber_agua_criado_mudo",
					"por_copo_criado_mudo",
					"torcer_pano_balde",
					"limpar_mesa_varanda_pano",
					"beber_agua_garrafa_estudo"]],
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
					"apoiar_cotovelos_mureta",
					"acender_luminaria_mesa",
					"apagar_luminaria_mesa"]],
			["caderno",
				["escrever_caderno", "dobrar_carta",
					"escrever_diario", "anotar_lista_compras",
					"conferir_lista_compras",
					"guardar_lista_bolso",
					"anotar_recado_geladeira",
					"procurar_lanterna_gaveta",
					"procurar_chave_fenda_caixa",
					"abrir_envelope_varanda",
					"virar_pagina_caderno_estudo",
					"apagar_borracha_caderno"]],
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
					"pegar_correio_caixa",
					"procurar_gaveta_mesa_estudo",
					"pegar_calculadora_gaveta"]],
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
					"varrer_calcada_frente",
					"abrir_gaveta_mesa_estudo",
					"fechar_gaveta_mesa_estudo",
					"usar_calculadora_mesa"]],
			["mural",
				["escrever_caderno", "ajustar_quadro_parede",
					"dobrar_carta", "ler_carta_sentado",
					"ler_receita_sentado",
					"anotar_lista_compras",
					"anotar_recado_geladeira",
					"ler_jornal_sentado",
					"conferir_hora_relogio",
					"tirar_prendedor_varal",
					"pendurar_lanterna_varanda",
					"colar_postit_parede_estudo",
					"apontar_mapa_parede_estudo"]],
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
					"apagar_lanterna_varanda",
					"ajustar_luminaria_mesa",
					"espreguicar_cadeira_estudo"]]]:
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
			"inspecao %s onda14: %s" % [tipo_nome, str(ciclo)])
		gp.call("_encerrar_inspecao", true)
	# Caderno decima visita acumulada: anota no caderno.
	if por_tipo.has("caderno"):
		var caderno: Node3D = por_tipo["caderno"]
		marley.global_position = caderno.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		for visita: int in 9:
			gp.call("_iniciar_inspecao", caderno)
			gp.call("_processar_inspecao", 0.7)
			if visita < 8:
				gp.call("_encerrar_inspecao", true)
		ok(_anim(corpo) == "anotar_caderno_estudo",
			"inspecao caderno 10a visita: anota (%s)"
			% _anim(corpo))
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo"))
			or _anim(corpo) != "anotar_caderno_estudo",
			"inspecao: loop onda14 nao vaza (%s)" % _anim(corpo))

	# Cafe na janela: interesse no apoiar, compreensao beber.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	gp.call("_iniciar_cafe_janela")
	_livre(corpo)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	gp.call("_processar_rota", 2.2, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "expectativa",
		"cafe: expectativa no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 2.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "interesse",
		"cafe: interesse no apoiar (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_cafe", 3.0)  # beber
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "contentamento",
		"cafe: contentamento no beber (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "compreensao",
		"cafe: compreensao no beber (%s)"
		% String(corpo.get("expressao_atual")))
	gp.set("_cafe_fase", "")
	gp.set("_explorando_casa", false)

	# Radio esforco mental; recompor determinacao de estudo.
	gp.call("_preparar_pos_prologo")
	gp.call("_iniciar_radio")
	gp.call("_processar_rota", 10.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 3.6, marley.global_position)
	gp.call("_processar_rota", 5.0, marley.global_position)
	gp.call("_processar_rota", 1.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "expectativa",
		"radio: expectativa (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "esforco_mental",
		"radio: esforco mental (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_iniciar_recompor")
	gp.call("_processar_rota", 16.7, marley.global_position)
	gp.call("_processar_rota", 2.0, marley.global_position)
	gp.call("_processar_rota", 2.2, marley.global_position)
	gp.call("_processar_rota", 1.2, marley.global_position)
	gp.call("_processar_rota", 0.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "contentamento",
		"recompor: contentamento (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.0, marley.global_position)
	ok(String(corpo.get("expressao_atual"))
			== "determinacao_estudo",
		"recompor: determinacao de estudo (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: alcance da lanterna acompanha o nivel.
	var lanterna: SpotLight3D = gp.get("_lanterna")
	if lanterna != null:
		gp.call("_ao_mudar_qualidade", 0)
		ok(is_equal_approx(lanterna.spot_range,
				Otimizacao.alcance_lanterna(0)),
			"perf: lanterna Baixa encurta o feixe (%.1f)"
			% lanterna.spot_range)
		var alcance0: int = int(gp.get(
			"_lanterna_alcance_escritas"))
		for i_lant: int in 10:
			gp.call("_ao_mudar_qualidade", 0)
		ok(int(gp.get("_lanterna_alcance_escritas")) == alcance0,
			"perf: lanterna assentada nao reescreve alcance")
		gp.call("_ao_mudar_qualidade", 2)
	else:
		ok(false, "perf: lanterna presente")

	# Item agua: sossego -> alivio; sintomas receio -> esforco.
	gp.set("_em_cutscene", false)
	gp.set("_etapa", 9)  # MERCADO
	_livre(corpo)
	gp.call("_ao_item_usado", "agua")
	gp.call("_processar_rota", 15.0, marley.global_position)
	gp.call("_processar_rota", 5.6, marley.global_position)
	gp.call("_processar_rota", 6.2, marley.global_position)
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "sossego",
		"item: agua sossego (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "alivio_estudo",
		"item: agua alivio (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_ao_sintomas_mudaram", {"faixa": "exposto"})
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.0, marley.global_position)
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "receio",
		"sintomas: receio (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 3.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "esforco_mental",
		"sintomas: esforco mental (%s)"
		% String(corpo.get("expressao_atual")))

	# Suprimento comida: apreco -> compreensao.
	gp.set("_etapa", 14)  # SUPRIMENTOS
	_livre(corpo)
	gp.call("_pegar_suprimento", "comida")
	gp.call("_processar_rota", 3.7, marley.global_position)
	gp.call("_processar_rota", 6.0, marley.global_position)
	gp.call("_processar_rota", 6.2, marley.global_position)
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "apreco",
		"suprimento comida: apreco (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 6.0, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "compreensao",
		"suprimento comida: compreensao (%s)"
		% String(corpo.get("expressao_atual")))

	# Tiros do Farol: atencao -> foco de estudo.
	gp.set("_etapa", 13)  # FAROL
	gp.call("_iniciar_tiros_farol")
	gp.call("_processar_rota", 3.2, marley.global_position)
	gp.call("_processar_rota", 1.5, marley.global_position)
	gp.call("_processar_rota", 0.9, marley.global_position)
	gp.call("_processar_rota", 0.6, marley.global_position)
	gp.call("_processar_rota", 1.6, marley.global_position)
	gp.call("_processar_rota", 1.6, marley.global_position)
	gp.call("_processar_rota", 1.4, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "atencao",
		"tiros: atencao (%s)"
		% String(corpo.get("expressao_atual")))
	gp.call("_processar_rota", 1.6, marley.global_position)
	ok(String(corpo.get("expressao_atual")) == "foco_estudo",
		"tiros: foco de estudo (%s)"
		% String(corpo.get("expressao_atual")))

	# Perf: HUD vibracao/tremor assentados.
	var hud: Node = gp.get("_hud")
	if hud != null:
		hud.call("definir_vibracao_ligada", true)
		var escritas0: int = int(hud.get("escritas_hud"))
		for i_vib: int in 10:
			hud.call("definir_vibracao_ligada", true)
		ok(int(hud.get("escritas_hud")) == escritas0,
			"perf: HUD vibracao assentada nao reescreve")
		hud.call("definir_tremor_reduzido", true)
		var escritas1: int = int(hud.get("escritas_hud"))
		for i_trem: int in 10:
			hud.call("definir_tremor_reduzido", true)
		ok(int(hud.get("escritas_hud")) == escritas1,
			"perf: HUD tremor assentado nao reescreve")
		hud.call("definir_tremor_reduzido", false)
	else:
		ok(false, "perf: HUD presente")

	# Perf: camera andar assentado.
	var rig: Node = gp.get("_rig")
	if rig != null:
		rig.call("definir_andar", 6.5, 0.5)
		var andar0: int = int(rig.get("escritas_andar_cam"))
		for i_andar: int in 10:
			rig.call("definir_andar", 6.5, 0.5)
		ok(int(rig.get("escritas_andar_cam")) == andar0,
			"perf: camera andar assentado nao rearma")
	else:
		ok(false, "perf: rig presente")

	print("QA SISTEMAS15: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
