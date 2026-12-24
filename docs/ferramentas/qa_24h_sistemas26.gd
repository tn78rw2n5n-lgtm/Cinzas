extends Node
## QA Onda 26 (24h) — integracao onda 25: props da casa 25
## (mapa emoldurado da sala, xicaras penduradas da
## cozinha, catavento central da sacada, prateleira do
## quarto superior, prateleira da garagem, armario de
## espelho do banheiro, bau de brinquedos) ligados pelo
## diretor: ciclo do quadro (parado desde a onda 21),
## som no contato, ambiente por proximidade e guardas
## camera/hud/visual/otimizacao. Orfas do catalogo
## esgotadas na onda 25 (restou segurar_rosto_outro).
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas26.tscn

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
		"qa_24h_sistemas26")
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

	# --- Giros novos do quadro (append, mapa casa 25) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["quadro", 6, "seguir_rota_mapa_estudo"],
		["quadro", 7, "apontar_mapa_parede_estudo"],
		["quadro", 8, "pendurar_mapa_parede_estudo"],
		["quadro", 9, "colar_postit_parede_estudo"],
		["quadro", 10, "tirar_postit_parede_estudo"],
		["quadro", 11, "encostar_parede"],
		["quadro", 12, "sair_parede"],
		["quadro", 13, "pegar_foto_moldura"],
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
	# Encerrar para gesto novo (nao vaza pra exploracao).
	gp.set("_inspecao_tipo", "quadro")
	_livre(corpo)
	gp.call("_animacao", "marley",
		"pendurar_mapa_parede_estudo")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para pendurar_mapa")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 25: sintetiza e cacheia ---
	var xic: AudioStreamWAV = Audio.xicaras_penduradas(0)
	ok(xic != null and xic.data.size() > 1000,
		"xicaras_penduradas sintetiza")
	ok(Audio.xicaras_penduradas(0) == xic,
		"xicaras_penduradas cacheia a variacao")
	var catc: AudioStreamWAV = Audio.catavento_central(1)
	ok(catc != null and catc.data.size() > 1000,
		"catavento_central sintetiza")
	ok(Audio.catavento_central(1) == catc,
		"catavento_central cacheia a variacao")
	var pla: AudioStreamWAV = Audio.planta_pendente(0)
	ok(pla != null and pla.data.size() > 1000,
		"planta_pendente sintetiza")
	ok(Audio.planta_pendente(0) == pla,
		"planta_pendente cacheia a variacao")
	var lat: AudioStreamWAV = Audio.latas_prateleira_garagem(2)
	ok(lat != null and lat.data.size() > 1000,
		"latas_prateleira_garagem sintetiza")
	ok(Audio.latas_prateleira_garagem(2) == lat,
		"latas_prateleira_garagem cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 25")

	# --- Som no contato ---
	for anim_som: String in ["pendurar_mapa_parede_estudo",
			"apontar_mapa_parede_estudo",
			"pegar_xicara_armario",
			"guardar_xicara_armario",
			"escovar_dentes",
			"pentear_cabelo_espelho"]:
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

	# --- Ambiente casa 25: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	for timer_amb: String in ["_celular_ambiente_t",
			"_conchas_t", "_pendulo_t", "_chaves_t",
			"_vinil_t", "_catavento_t", "_bandeirinhas_t",
			"_torneira_t", "_samambaia_t", "_correio_t",
			"_pendulo_sul_t", "_chaveiro_t",
			"_mobile_sala_t", "_panelas_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Xicaras penduradas (cozinha).
	var x0: int = int(gp.get("_xicaras_pend_ouvidas26"))
	marley.global_position = Vector3(2.3, 1.2, -13.6)
	gp.set("_xicaras_pend_t", 0.0)
	gp.set("_catavento_central_t", 999.0)
	gp.set("_planta_pendente_t", 999.0)
	gp.set("_latas_garagem_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_xicaras_pend_ouvidas26")) == x0 + 1,
		"xicaras tilintam perto do trilho da cozinha")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_xicaras_pend_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_xicaras_pend_ouvidas26")) == x0 + 1,
		"xicaras nao tocam longe da cozinha")
	# Catavento central (sacada).
	var c0: int = int(gp.get("_catavento_central_ouvido26"))
	marley.global_position = Vector3(-1.6, 3.4, -7.4)
	gp.set("_xicaras_pend_t", 999.0)
	gp.set("_catavento_central_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_catavento_central_ouvido26")) == c0 + 1,
		"catavento central gira perto da grade")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_catavento_central_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_catavento_central_ouvido26")) == c0 + 1,
		"catavento central nao toca longe da sacada")
	# Planta pendente (quarto superior).
	var p0: int = int(gp.get("_planta_pendente_ouvida26"))
	marley.global_position = Vector3(-3.4, 3.6, -13.6)
	gp.set("_catavento_central_t", 999.0)
	gp.set("_planta_pendente_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_planta_pendente_ouvida26")) == p0 + 1,
		"planta pendente roca perto da prateleira")
	marley.global_position = Vector3(4.0, 0.0, -8.0)
	gp.set("_planta_pendente_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_planta_pendente_ouvida26")) == p0 + 1,
		"planta nao toca longe do quarto superior")
	# Latas da prateleira da garagem.
	var l0: int = int(gp.get("_latas_garagem_ouvidas26"))
	marley.global_position = Vector3(5.4, 1.2, -15.7)
	gp.set("_planta_pendente_t", 999.0)
	gp.set("_latas_garagem_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_latas_garagem_ouvidas26")) == l0 + 1,
		"latas tilintam perto da prateleira da garagem")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_latas_garagem_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_latas_garagem_ouvidas26")) == l0 + 1,
		"latas nao tocam longe da garagem")
	gp.set("_explorando_casa", false)

	# --- Camera: near/fov assentados usam cache ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas26"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas26")) > ev0,
			"near/fov assentados evitam smoothstep/atan (ev=%d)"
				% int(rig.get("escritas_evitadas26")))
		rig.set_process(false)

	# --- HUD: status assentado sem maxf/move_toward ---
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
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas26"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas26")) > hv0,
			"status assentado sem maxf/move_toward (ev=%d)"
				% int(hud.get("escritas_evitadas26")))
		hud.set_process(false)

	# --- Visual: leitura alternada + mistura sem keys ---
	var env26 := Environment.new()
	var ceu26 := ProceduralSkyMaterial.new()
	Visual.aplicar_transicao_atmosfera(env26, ceu26,
		"antes", "depois", 0.0, 1)
	var exp_antes: float = env26.tonemap_exposure
	Visual.aplicar_atmosfera(env26, ceu26, "antes", 1)
	ok(is_equal_approx(exp_antes, env26.tonemap_exposure),
		"transicao t=0 aplica perfil antes direto")
	var leit0: int = Visual.leituras_evitadas26
	for i_alt: int in 3:
		Visual.perfil_atmosfera_leitura("antes", 1)
		Visual.perfil_atmosfera_leitura("depois", 1)
	ok(Visual.leituras_evitadas26 > leit0,
		"leitura alternada antes/depois acerta os 2 slots")
	var rascunho: Dictionary = {"lixo": 1}
	var mistura26: Dictionary = Visual.misturar_perfis_em(
		rascunho, Visual.perfil_atmosfera_leitura("antes", 1),
		Visual.perfil_atmosfera_leitura("depois", 1), 0.5)
	ok(mistura26 == rascunho and not rascunho.has("lixo")
			and rascunho.has("exposicao"),
		"mistura sem keys escreve no rascunho limpo")
	Visual.aplicar_transicao_atmosfera(env26, ceu26,
		"antes", "depois", 0.5, 1)
	ok(env26.tonemap_exposure > 0.0,
		"transicao t=0.5 mistura perfis leitura")

	# --- Otimizacao: timer zerado nao reescreve ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		var fila_qa: Array = otim.get("_fila_preaquecimento")
		fila_qa.clear()
		otim.set("_preaquecimento_pausado", false)
		otim.set("_tempo_lod", 0.0)
		otim.set("_tempo_debug", 0.0)
		var tv0: int = int(otim.get("timer_evitados26"))
		otim.call("_process", 0.016)
		ok(int(otim.get("timer_evitados26")) > tv0,
			"timer lod/debug zerado nao reescreve")

	print("QA SISTEMAS26: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
