extends Node
## QA Onda 28 (24h) — integracao onda 27: props da casa 27
## (comedouro de passaros, casinha do cachorro, cabideiro
## de chapeus, prateleira de plantas, quadro de formatura,
## nicho com vela, mobile de origami) ligados pelo diretor:
## gestos nos ciclos tematicos, som no contato, ambiente
## por proximidade e guardas camera/hud/visual/otimizacao.
## Animacao 27 mexeu so em corpo_mint (rosto/roupa), sem
## animacao nova. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas28.tscn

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
		"qa_24h_sistemas28")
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

	# --- Giros novos casa 27 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["quadro", 15, "limpar_janela"],
		["mural", 32, "olhar_fotografia"],
		["animal", 30, "borrifar_agua_planta"],
		["animal", 31, "acariciar_cachorro"],
		["janela", 41, "pendurar_casaco_cabide"],
		["instrumento", 29, "regar_planta"],
		["caderno", 36, "dobrar_carta_bolso"],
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
	for loop28: String in ["acariciar_cachorro",
			"regar_planta"]:
		gp.set("_inspecao_tipo", "animal")
		_livre(corpo)
		gp.call("_animacao", "marley", loop28)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % loop28)
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 27: sintetiza e cacheia ---
	var com: AudioStreamWAV = Audio.comedouro_passaros(0)
	ok(com != null and com.data.size() > 1000,
		"comedouro_passaros sintetiza")
	ok(Audio.comedouro_passaros(0) == com,
		"comedouro_passaros cacheia a variacao")
	var cas: AudioStreamWAV = \
		Audio.casinha_cachorro_varanda(1)
	ok(cas != null and cas.data.size() > 1000,
		"casinha_cachorro_varanda sintetiza")
	ok(Audio.casinha_cachorro_varanda(1) == cas,
		"casinha_cachorro_varanda cacheia a variacao")
	var nic: AudioStreamWAV = Audio.nicho_vela_corredor(2)
	ok(nic != null and nic.data.size() > 1000,
		"nicho_vela_corredor sintetiza")
	ok(Audio.nicho_vela_corredor(2) == nic,
		"nicho_vela_corredor cacheia a variacao")
	var ori: AudioStreamWAV = Audio.mobile_origami_quarto(0)
	ok(ori != null and ori.data.size() > 1000,
		"mobile_origami_quarto sintetiza")
	ok(Audio.mobile_origami_quarto(0) == ori,
		"mobile_origami_quarto cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 27")

	# --- Som no contato ---
	for anim_som: String in ["limpar_janela",
			"olhar_fotografia", "borrifar_agua_planta",
			"acariciar_cachorro", "pendurar_casaco_cabide",
			"regar_planta", "dobrar_carta_bolso"]:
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

	# --- Ambiente casa 27: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	for timer_amb: String in ["_celular_ambiente_t",
			"_conchas_t", "_pendulo_t", "_chaves_t",
			"_vinil_t", "_catavento_t", "_bandeirinhas_t",
			"_torneira_t", "_samambaia_t", "_correio_t",
			"_pendulo_sul_t", "_chaveiro_t",
			"_mobile_sala_t", "_panelas_t",
			"_xicaras_pend_t", "_catavento_central_t",
			"_planta_pendente_t", "_latas_garagem_t",
			"_sino_vento_t", "_pendente_sala_t",
			"_ferramentas_muro_t", "_frascos_toalha_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Comedouro de passaros (quintal).
	var c0: int = int(gp.get("_comedouro_ouvido28"))
	marley.global_position = Vector3(-3.9, 0.9, -5.2)
	gp.set("_comedouro_t", 0.0)
	gp.set("_casinha_cachorro_t", 999.0)
	gp.set("_nicho_vela_t", 999.0)
	gp.set("_mobile_origami_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_comedouro_ouvido28")) == c0 + 1,
		"comedouro bica perto do quintal")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_comedouro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_comedouro_ouvido28")) == c0 + 1,
		"comedouro nao toca longe do quintal")
	# Casinha do cachorro (varanda oeste).
	var ca0: int = int(gp.get("_casinha_cachorro_ouvida28"))
	marley.global_position = Vector3(-2.6, 0.9, -5.0)
	gp.set("_comedouro_t", 999.0)
	gp.set("_casinha_cachorro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_casinha_cachorro_ouvida28")) == ca0 + 1,
		"tigela tilinta perto da casinha")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_casinha_cachorro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_casinha_cachorro_ouvida28")) == ca0 + 1,
		"casinha nao toca longe da varanda")
	# Nicho com vela (corredor).
	var n0: int = int(gp.get("_nicho_vela_ouvido28"))
	marley.global_position = Vector3(-1.02, 1.2, -11.5)
	gp.set("_casinha_cachorro_t", 999.0)
	gp.set("_nicho_vela_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_nicho_vela_ouvido28")) == n0 + 1,
		"vela crepita perto do nicho")
	marley.global_position = Vector3(4.0, 0.0, -6.0)
	gp.set("_nicho_vela_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_nicho_vela_ouvido28")) == n0 + 1,
		"vela nao toca longe do corredor")
	# Mobile de origami (quarto 3).
	var o0: int = int(gp.get("_mobile_origami_ouvido28"))
	marley.global_position = Vector3(1.4, 3.4, -15.2)
	gp.set("_nicho_vela_t", 999.0)
	gp.set("_mobile_origami_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_origami_ouvido28")) == o0 + 1,
		"origami farfalha perto do quarto 3")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_mobile_origami_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_origami_ouvido28")) == o0 + 1,
		"origami nao toca longe do quarto 3")
	gp.set("_explorando_casa", false)

	# --- Camera: destino/salto/fov assentados ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set("_transicao_andar", false)
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas28"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas28")) > ev0,
			"camera assentada sem conta repetida (ev=%d)"
			% int(rig.get("escritas_evitadas28")))
		rig.set_process(false)

	# --- HUD: largura aplicada assentada usa cache ---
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
		hud.set("_examinar_texto", "")
		hud.set("_examinar_alfa", 0.0)
		hud.set("_objetivo_texto", "")
		hud.set("_objetivo_alfa", 0.0)
		hud.set("_legenda_alvo", 0.0)
		hud.set("_legenda_alfa", 0.0)
		hud.set("_status_pulso", 0.0)
		hud.set("_status_alfa", 0.0)
		var fundo_s: Node = hud.get("_barra_saude_fundo")
		var fundo_c: Node = hud.get("_barra_contam_fundo")
		if fundo_s != null:
			fundo_s.visible = true
		if fundo_c != null:
			fundo_c.visible = true
		hud.set("_montada", true)
		hud.call("_process", 0.016)
		var hv0: int = int(hud.get("escritas_evitadas28"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas28")) > hv0,
			"largura aplicada assentada sem absf (ev=%d)"
			% int(hud.get("escritas_evitadas28")))
		hud.set_process(false)

	# --- Visual: slots atmosfera/luz + limpar solta ---
	var leit0: int = Visual.leituras_evitadas28
	var perfil_a: Dictionary = \
		Visual.perfil_atmosfera("casa_noite", 1)
	Visual.perfil_atmosfera("casa_noite", 1)
	ok(Visual.leituras_evitadas28 > leit0
			and perfil_a.has("exposicao"),
		"slot de atmosfera acerta pedido repetido")
	perfil_a["exposicao"] = 9.9
	ok(float(Visual.perfil_atmosfera("casa_noite", 1)
			["exposicao"]) < 9.0,
		"slot devolve duplicate mutavel (cache limpo)")
	var leit1: int = Visual.leituras_evitadas28
	var params_l: Dictionary = \
		Visual.parametros_luz_destaque(1)
	Visual.parametros_luz_destaque(1)
	ok(Visual.leituras_evitadas28 > leit1
			and params_l.has("energia"),
		"slot de luz de destaque acerta repetido")
	Visual.limpar_cache()
	var leit2: int = Visual.leituras_evitadas28
	var perfil_a2: Dictionary = \
		Visual.perfil_atmosfera("casa_noite", 1)
	ok(Visual.leituras_evitadas28 == leit2
			and perfil_a2.has("exposicao"),
		"limpar_cache solta slots e recria perfil")

	# --- Otimizacao: resto lod/debug por subtracao ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		var fila_qa: Array = otim.get("_fila_preaquecimento")
		fila_qa.clear()
		otim.set("_preaquecimento_pausado", false)
		otim.set("_tempo_setor", 0.0)
		otim.set("_tempo_memoria", 0.0)
		otim.set("_tempo_lod", 0.29)
		otim.set("_tempo_debug", 0.0)
		var fm0: int = int(otim.get("fmod_evitados28"))
		otim.call("_process", 0.016)
		ok(int(otim.get("fmod_evitados28")) > fm0,
			"resto do timer de lod por subtracao")
		ok(float(otim.get("_tempo_lod")) < 0.3,
			"timer lod assentou apos tick")
		var camada := CanvasLayer.new()
		add_child(camada)
		var rotulo := Label.new()
		camada.add_child(rotulo)
		otim.set("_debug_camada", camada)
		otim.set("_debug_rotulo", rotulo)
		otim.set("_tempo_lod", 0.0)
		otim.set("_tempo_debug", 0.49)
		var fm1: int = int(otim.get("fmod_evitados28"))
		otim.call("_process", 0.016)
		ok(int(otim.get("fmod_evitados28")) > fm1,
			"resto do timer de debug por subtracao")
		otim.set("_debug_camada", null)
		otim.set("_debug_rotulo", null)
		camada.queue_free()

	print("QA SISTEMAS28: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
