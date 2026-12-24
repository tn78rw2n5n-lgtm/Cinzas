extends Node
## QA Onda 23 (24h) — integracao onda 22: props da casa 22
## (correio, samambaia, cabideiro, cortica, miniaturas,
## cesto de revistas, prateleira suspensa) ligados pelo
## diretor com animacoes orfas do catalogo, som ambiente
## por proximidade, som no contato e guardas
## camera/hud/visual/otimizacao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas23.tscn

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
		"qa_24h_sistemas23")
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
		["instrumento", 17, "pegar_cesto_roupa"],
		["instrumento", 18, "pousar_cesto_roupa"],
		["instrumento", 19, "sentar_banqueta"],
		["instrumento", 20, "levantar_banqueta"],
		["xicara", 21, "amassar_alho"],
		["xicara", 22, "partir_bolo_mao"],
		["xicara", 23, "por_assadeira_forno"],
		["xicara", 24, "tirar_leite_geladeira"],
		["janela", 29, "acender_luz_varanda"],
		["janela", 30, "apagar_luz_varanda"],
		["janela", 31, "balancar_rede"],
		["janela", 32, "deitar_rede"],
		["caderno", 23, "pegar_caneta_estojo"],
		["caderno", 24, "guardar_caderno_mochila_estudo"],
		["caderno", 25, "tirar_caderno_mochila_estudo"],
		["caderno", 26, "fechar_ziper_mochila_estudo"],
		["mural", 20, "tirar_postit_parede_estudo"],
		["mural", 21, "digitar_notebook_mesa"],
		["mural", 22, "clicar_mouse_mesa"],
		["mural", 23, "usar_mouse_mesa"],
		["bancada", 46, "amarrar_saco_lixo_calcada"],
		["bancada", 47, "por_saco_lixo_portao"],
		["bancada", 48, "juntar_folhas_calcada"],
		["bancada", 49, "varrer_quintal"],
		["caixinha", 29, "abrir_guarda_roupa"],
		["caixinha", 30, "fechar_guarda_roupa"],
		["caixinha", 31, "pendurar_roupa"],
		["caixinha", 32, "recolher_roupa"],
		["foto", 24, "abrir_torneira_pia_banheiro"],
		["foto", 25, "fechar_torneira_pia_banheiro"],
		["foto", 26, "por_pasta_escova_dentes"],
		["foto", 27, "aparar_barba"],
		["animal", 16, "carregar_regador_varanda"],
		["animal", 17, "trocar_agua_vaso"],
		["animal", 18, "trocar_vaso_lugar"],
		["animal", 19, "catar_folhas_chao"],
		["relogio", 20, "tirar_casaco"],
		["relogio", 21, "vestir_mochila"],
		["relogio", 22, "acender_luz_corredor"],
		["relogio", 23, "apagar_luz_corredor"],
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
	gp.set("_inspecao_tipo", "animal")
	_livre(corpo)
	gp.call("_animacao", "marley", "carregar_regador_varanda")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para carregar_regador_varanda")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: samambaia/correio sintetizam ---
	var sam: AudioStreamWAV = Audio.samambaia_folhas(0)
	ok(sam != null and sam.data.size() > 1000,
		"samambaia_folhas sintetiza")
	ok(Audio.samambaia_folhas(0) == sam,
		"samambaia_folhas cacheia a variacao")
	var cor: AudioStreamWAV = Audio.correio_tampa(1)
	ok(cor != null and cor.data.size() > 1000,
		"correio_tampa sintetiza")
	ok(Audio.correio_tampa(1) == cor,
		"correio_tampa cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui samambaia/correio")

	# --- Som no contato ---
	for anim_som: String in ["pousar_cesto_roupa",
			"tirar_postit_parede_estudo",
			"amarrar_saco_lixo_calcada",
			"carregar_regador_varanda"]:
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

	# --- Ambiente casa 22: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_celular_ambiente_t", 999.0)
	gp.set("_conchas_t", 999.0)
	gp.set("_pendulo_t", 999.0)
	gp.set("_chaves_t", 999.0)
	gp.set("_vinil_t", 999.0)
	gp.set("_catavento_t", 999.0)
	gp.set("_bandeirinhas_t", 999.0)
	gp.set("_torneira_t", 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var sam0: int = int(gp.get("_samambaia_ouvida23"))
	marley.global_position = Vector3(-3.9, 1.2, -6.0)
	gp.set("_samambaia_t", 0.0)
	gp.set("_correio_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_samambaia_ouvida23")) == sam0 + 1,
		"samambaia farfalha perto da varanda")
	marley.global_position = Vector3(-4.0, 0.0, -12.0)
	gp.set("_samambaia_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_samambaia_ouvida23")) == sam0 + 1,
		"samambaia nao toca longe da varanda")
	var cor0: int = int(gp.get("_correio_ouvido23"))
	marley.global_position = Vector3(-5.2, 0.2, -3.6)
	gp.set("_samambaia_t", 999.0)
	gp.set("_correio_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_correio_ouvido23")) == cor0 + 1,
		"tampa do correio bate perto do muro")
	marley.global_position = Vector3(-4.0, 0.0, -10.0)
	gp.set("_correio_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_correio_ouvido23")) == cor0 + 1,
		"correio nao toca longe do quintal")
	gp.set("_explorando_casa", false)

	# --- Camera: janela/segura assentados ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas23"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas23")) > ev0,
			"janela/segura assentados evitam move_toward/maxf (ev=%d)"
				% int(rig.get("escritas_evitadas23")))
		rig.set_process(false)

	# --- HUD: inspecao/barras assentados ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_insp_texto", "")
		hud.set("_insp_alfa", 0.0)
		var insp_no: Node = hud.get("_insp_painel")
		if insp_no != null:
			insp_no.visible = false
		hud.set("_saude_exibida",
			float(hud.get("_saude_pct")))
		hud.set("_contam_exibida",
			float(hud.get("_contam_pct")))
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas23"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas23")) > hv0,
			"inspecao/barras assentados nao alocam (ev=%d)"
				% int(hud.get("escritas_evitadas23")))
		hud.set_process(false)

	# --- Visual: ponta da transicao = perfil direto ---
	var env23 := Environment.new()
	var ceu23 := ProceduralSkyMaterial.new()
	Visual.aplicar_transicao_atmosfera(env23, ceu23,
		"antes", "depois", 0.0, 1)
	var exp_antes: float = env23.tonemap_exposure
	Visual.aplicar_atmosfera(env23, ceu23, "antes", 1)
	ok(is_equal_approx(exp_antes, env23.tonemap_exposure),
		"transicao t=0 aplica perfil antes direto")
	Visual.aplicar_transicao_atmosfera(env23, ceu23,
		"antes", "depois", 1.0, 1)
	var exp_depois: float = env23.tonemap_exposure
	Visual.aplicar_atmosfera(env23, ceu23, "depois", 1)
	ok(is_equal_approx(exp_depois, env23.tonemap_exposure)
		and not is_equal_approx(exp_antes, exp_depois),
		"transicao t=1 aplica perfil depois direto")

	# --- Otimizacao: pressao dentro da trava nao chama ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		otim.set("_ultima_pressao_ms",
			Time.get_ticks_msec())
		otim.set("_tempo_memoria", 4.99)
		var mv0: int = int(otim.get("memoria_evitadas23"))
		otim.call("_process", 0.016)
		ok(int(otim.get("memoria_evitadas23")) > mv0,
			"pressao de memoria dentro da trava nao chama")

	print("QA SISTEMAS23: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
