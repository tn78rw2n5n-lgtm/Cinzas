extends Node
## QA Onda 20 (24h) — integracao onda 19: props da casa 19
## (pendulo, porta-chaves, temperos, tapete/chinelos,
## frascos, prateleira da garagem, planta/luminaria/livros
## do estar superior) ligados pelo diretor com animacoes
## orfas do catalogo, som ambiente por proximidade, som no
## contato e guardas de escrita camera/hud/visual.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas20.tscn

const Preservacao := preload(
	"res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Visual := preload("res://scripts/visual.gd")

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
	return String(corpo.get("animacao_atual")) \
		if corpo != null else "?"


func _livre(corpo: Node) -> void:
	if corpo.has_method("parar_animacao"):
		corpo.parar_animacao()
	corpo.set("animacao_atual", "")
	corpo.set("_anim_saindo", false)


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas20")
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var marley: Node3D = gp.get("_marley")
	marley.set_physics_process(false)
	var corpo: Node = gp.get("_corpo_marley")
	corpo.set("sentado", false)

	# --- Giros novos da inspecao (append nos ciclos) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["instrumento", 10, "tocar_violao"],
		["xicara", 15, "servir_cafe"],
		["xicara", 16, "encher_copo"],
		["janela", 18, "acender_abajur"],
		["janela", 19, "apagar_abajur"],
		["janela", 20, "regar_planta"],
		["janela", 21, "podar_planta"],
		["caderno", 14, "pegar_livro"],
		["caderno", 15, "abrir_livro_estudo_mesa"],
		["caderno", 16, "marcar_pagina_livro_estudo"],
		["caderno", 17, "fechar_livro_estudo_mesa"],
		["caderno", 18, "empilhar_livros_mesa"],
		["mural", 14, "abrir_geladeira"],
		["mural", 15, "fechar_geladeira"],
		["bancada", 32, "pousar_caixa_ferramentas_bancada"],
		["bancada", 33, "pegar_escada_garagem"],
		["bancada", 34, "apoiar_escada_parede"],
		["caixinha", 18, "sacudir_tapete"],
		["caixinha", 19, "ajeitar_travesseiro"],
		["caixinha", 20, "arrumar_cama"],
		["foto", 13, "pegar_fotografia"],
		["foto", 14, "escovar_dentes"],
		["foto", 15, "lavar_rosto"],
		["animal", 14, "alimentar_gato_calcada"],
		["animal", 15, "por_agua_gato_tigela"],
		["relogio", 18, "destrancar_porta"],
		["relogio", 19, "trancar_porta"],
	]
	for caso: Array in giros_teste:
		gp.set("_inspecao_no", no_fake)
		gp.set("_inspecao_tipo", String(caso[0]))
		gp.set("_inspecao_fase", "examinar")
		gp.set("_inspecao_pode_pegar", false)
		gp.set("_inspecao_giros", int(caso[1]) - 1)
		gp.set("_inspecao_t", 9.0)
		_livre(corpo)
		gp.set("_rota_timers", [])
		gp.call("_girar_inspecao", 1)
		var info: Dictionary = corpo.call(
			"info_animacao", String(caso[2]))
		ok(_anim(corpo) == String(caso[2])
			and float(info.get("dur", 0.0)) > 0.0,
			"giro %s #%d: %s (%s)" % [String(caso[0]),
				int(caso[1]), String(caso[2]),
				_anim(corpo)])
	# Encerrar para loop novo (nao vaza pra exploracao).
	gp.set("_inspecao_tipo", "caderno")
	_livre(corpo)
	gp.call("_animacao", "marley", "empilhar_livros_mesa")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para empilhar_livros_mesa")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: pendulo/chaves sintetizam e cacheiam ---
	var pendulo: AudioStreamWAV = Audio.pendulo_relogio(0)
	ok(pendulo != null and pendulo.data.size() > 1000,
		"pendulo_relogio sintetiza")
	ok(Audio.pendulo_relogio(0) == pendulo,
		"pendulo_relogio cacheia a variacao")
	var chaves: AudioStreamWAV = Audio.chaves_porta(1)
	ok(chaves != null and chaves.data.size() > 1000,
		"chaves_porta sintetiza")
	ok(Audio.chaves_porta(1) == chaves,
		"chaves_porta cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui pendulo/chaves")

	# --- Som no contato: fechadura/abajur/livro ---
	for anim_som: String in ["destrancar_porta",
			"acender_abajur", "pegar_livro"]:
		_livre(corpo)
		gp.set("_rota_timers", [])
		var sons0: int = int(gp.get("_sons_contato18"))
		gp.call("_animacao", "marley", anim_som)
		ok(int(gp.get("_sons_contato18")) == sons0,
			"%s nao soa no disparo" % anim_som)
		var info_s: Dictionary = corpo.call(
			"info_animacao", anim_som)
		gp.call("_processar_rota",
			float(info_s.get("dur", 1.0)) * 0.6,
			marley.global_position)
		ok(int(gp.get("_sons_contato18")) == sons0 + 1,
			"%s soa no contato" % anim_som)
	_livre(corpo)
	gp.set("_rota_timers", [])

	# --- Ambiente casa 19: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_celular_ambiente_t", 999.0)
	gp.set("_conchas_t", 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var pend0: int = int(gp.get("_pendulo_ouvidos20"))
	marley.global_position = Vector3(-4.5, 0.0, -7.4)
	gp.set("_pendulo_t", 0.0)
	gp.set("_chaves_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendulo_ouvidos20")) == pend0 + 1,
		"pendulo tic-taca perto da sala")
	marley.global_position = Vector3(3.0, 0.0, -13.0)
	gp.set("_pendulo_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendulo_ouvidos20")) == pend0 + 1,
		"pendulo nao toca longe da sala")
	var chav0: int = int(gp.get("_chaves_ouvidas20"))
	marley.global_position = Vector3(4.2, 0.0, -8.2)
	gp.set("_pendulo_t", 999.0)
	gp.set("_chaves_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_chaves_ouvidas20")) == chav0 + 1,
		"chaves tilintam perto do porta-chaves")
	marley.global_position = Vector3(-4.0, 0.0, -12.0)
	gp.set("_chaves_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_chaves_ouvidas20")) == chav0 + 1,
		"chaves nao tocam longe do hall")
	gp.set("_explorando_casa", false)

	# --- Camera: ancora assentada nao reescreve ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas20"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas20")) > ev0,
			"ancora assentada evita escrita de posicao")
		rig.set_process(false)

	# --- HUD: visible assentado nao reescreve ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_insp_texto", "")
		hud.set("_insp_alfa", 0.0)
		var painel: Node = hud.get("_insp_painel")
		if painel != null:
			painel.visible = false
		if painel != null:
			hud.set("_montada", true)
		# HUD dorme assentado; chama o _process direto.
		var hv0: int = int(hud.get("escritas_evitadas20"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas20")) > hv0,
			"painel assentado nao reescreve (montada=%s painel=%s ev=%d)" % [
				str(hud.get("_montada")), str(painel != null),
				int(hud.get("escritas_evitadas20"))])
		hud.set_process(false)

	# --- Visual: luz pratica apagada nao respira ---
	var luz: OmniLight3D = Visual.luz_pratica(self,
		Vector3.ZERO, Color(1, 0.8, 0.55), 0.0, 5.0)
	luz.light_energy = 0.5
	var escritas: int = Visual.atualizar_luzes_praticas(
		[luz], 3.7)
	ok(escritas == 0 and luz.light_energy == 0.5,
		"luz pratica apagada (base 0) nao escreve")
	luz.queue_free()

	print("QA SISTEMAS20: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
