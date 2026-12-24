extends Node
## QA Onda 29 (24h) — integracao onda 28: props da casa 28
## (piscina inflavel, aquario, teclado musical, globo,
## varas de pesca, porta-chaves, maquina de costura)
## ligados pelo diretor: gestos nos ciclos tematicos, som
## no contato, ambiente por proximidade e guardas
## camera/hud/visual/otimizacao. Animacao 28 mexeu so em
## corpo_mint (rosto/roupa), sem animacao nova. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas29.tscn

const Preservacao := preload(
	"res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Visual := preload("res://scripts/visual.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")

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
		"qa_24h_sistemas29")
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

	# --- Giros novos casa 28 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["quadro", 16, "girar_antena_radio"],
		["instrumento", 30, "digitar_notebook_mesa"],
		["animal", 32, "regar_planta_mangueira"],
		["xicara", 33, "alimentar_papagaio"],
		["bancada", 58, "amarrar_sacola"],
		["relogio", 32, "pendurar_chave"],
		["caixinha", 42, "costurar"],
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
	for loop29: String in ["digitar_notebook_mesa", "costurar",
			"girar_antena_radio", "amarrar_sacola",
			"pendurar_chave"]:
		gp.set("_inspecao_tipo", "instrumento")
		_livre(corpo)
		gp.call("_animacao", "marley", loop29)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % loop29)
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 28: sintetiza e cacheia ---
	var pis: AudioStreamWAV = Audio.piscina_inflavel_quintal(0)
	ok(pis != null and pis.data.size() > 1000,
		"piscina_inflavel_quintal sintetiza")
	ok(Audio.piscina_inflavel_quintal(0) == pis,
		"piscina_inflavel_quintal cacheia a variacao")
	var aqu: AudioStreamWAV = Audio.aquario_cozinha(1)
	ok(aqu != null and aqu.data.size() > 1000,
		"aquario_cozinha sintetiza")
	ok(Audio.aquario_cozinha(1) == aqu,
		"aquario_cozinha cacheia a variacao")
	var glo: AudioStreamWAV = Audio.globo_estar_superior(2)
	ok(glo != null and glo.data.size() > 1000,
		"globo_estar_superior sintetiza")
	ok(Audio.globo_estar_superior(2) == glo,
		"globo_estar_superior cacheia a variacao")
	var pch: AudioStreamWAV = Audio.porta_chaves_hall(0)
	ok(pch != null and pch.data.size() > 1000,
		"porta_chaves_hall sintetiza")
	ok(Audio.porta_chaves_hall(0) == pch,
		"porta_chaves_hall cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 28")

	# --- Som no contato ---
	for anim_som: String in ["girar_antena_radio",
			"digitar_notebook_mesa", "regar_planta_mangueira",
			"alimentar_papagaio", "amarrar_sacola",
			"pendurar_chave", "costurar"]:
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

	# --- Ambiente casa 28: perto ouve, longe nao ---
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
			"_ferramentas_muro_t", "_frascos_toalha_t",
			"_comedouro_t", "_casinha_cachorro_t",
			"_nicho_vela_t", "_mobile_origami_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Piscina inflavel (quintal leste).
	var p0: int = int(gp.get("_piscina_ouvida29"))
	marley.global_position = Vector3(5.02, 0.9, -4.6)
	gp.set("_piscina_t", 0.0)
	gp.set("_aquario_t", 999.0)
	gp.set("_globo_t", 999.0)
	gp.set("_porta_chaves_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_piscina_ouvida29")) == p0 + 1,
		"piscina balanca perto do quintal leste")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_piscina_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_piscina_ouvida29")) == p0 + 1,
		"piscina nao toca longe do quintal")
	# Aquario (cozinha).
	var a0: int = int(gp.get("_aquario_ouvido29"))
	marley.global_position = Vector3(3.3, 1.2, -13.8)
	gp.set("_piscina_t", 999.0)
	gp.set("_aquario_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_aquario_ouvido29")) == a0 + 1,
		"aquario borbulha perto da cozinha")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_aquario_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_aquario_ouvido29")) == a0 + 1,
		"aquario nao toca longe da cozinha")
	# Globo (estar superior).
	var g0: int = int(gp.get("_globo_ouvido29"))
	marley.global_position = Vector3(3.3, 3.6, -6.4)
	gp.set("_aquario_t", 999.0)
	gp.set("_globo_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_globo_ouvido29")) == g0 + 1,
		"globo gira perto do estar superior")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_globo_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_globo_ouvido29")) == g0 + 1,
		"globo nao toca longe do estar")
	# Porta-chaves (hall).
	var h0: int = int(gp.get("_porta_chaves_ouvido29"))
	marley.global_position = Vector3(4.34, 1.2, -8.9)
	gp.set("_globo_t", 999.0)
	gp.set("_porta_chaves_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_porta_chaves_ouvido29")) == h0 + 1,
		"chaves tilintam perto do hall")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_porta_chaves_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_porta_chaves_ouvido29")) == h0 + 1,
		"porta-chaves nao toca longe do hall")
	gp.set("_explorando_casa", false)

	# --- Camera: varredura assentada sem raiz ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set("_transicao_andar", false)
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		rig.set_process(false)
		var cam_qa: Node3D = rig.get("_camera")
		if cam_qa != null:
			cam_qa.global_position = rig.global_position
		var ev0: int = int(rig.get("escritas_evitadas29"))
		rig.call("_varredura_final", 1)
		ok(int(rig.get("escritas_evitadas29")) > ev0,
			"varredura assentada por length_squared (ev=%d)"
			% int(rig.get("escritas_evitadas29")))

	# --- HUD: letterbox/whats/notif assentados exatos ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_letterbox_t", float(hud.get("_letterbox_alvo")))
		hud.set("_whats_t", float(hud.get("_whats_alvo")))
		hud.set("_notif_t", float(hud.get("_notif_alvo")))
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas29"))
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas29")) >= hv0 + 3,
			"letterbox/whats/notif exatos sem approx (ev=%d)"
			% int(hud.get("escritas_evitadas29")))
		hud.set_process(false)

	# --- Visual: mistura t=0, cores slot, amp fora do loop ---
	var leit0: int = Visual.leituras_evitadas29
	var perfil_a: Dictionary = Visual.perfil_atmosfera(
		"casa_noite", 1)
	var perfil_b: Dictionary = Visual.perfil_atmosfera(
		"antes", 1)
	var saida: Dictionary = Visual.misturar_perfis_em(
		{}, perfil_a, perfil_b, 0.0)
	ok(Visual.leituras_evitadas29 > leit0
		and saida.size() == perfil_a.size()
		and is_equal_approx(float(saida.get("exposicao", -1.0)),
			float(perfil_a.get("exposicao", -2.0))),
		"mistura t=0 devolve perfil a exato")
	var saida_meio: Dictionary = Visual.misturar_perfis_em(
		{}, perfil_a, perfil_b, 0.5)
	ok(saida_meio.size() == perfil_a.size(),
		"mistura t=0.5 segue chave a chave")
	var leit1: int = Visual.leituras_evitadas29
	var cores_a: Dictionary = Visual.cores_status(false)
	Visual.cores_status(false)
	ok(Visual.leituras_evitadas29 > leit1
		and cores_a.has("saude"),
		"slot de cores de status acerta repetido")
	var luzes_qa: Array = []
	for i_luz: int in 2:
		var omni := OmniLight3D.new()
		add_child(omni)
		omni.set_meta("energia_base", 1.0)
		omni.set_meta("fase_respiro", float(i_luz))
		omni.light_energy = 0.5
		luzes_qa.append(omni)
	var leit2: int = Visual.leituras_evitadas29
	var escritas_luz: int = Visual.atualizar_luzes_praticas(
		luzes_qa, 1.0, false)
	ok(Visual.leituras_evitadas29 > leit2
		and escritas_luz >= 1,
		"amp do respiro 1x fora do loop de luzes")
	for omni_qa: Variant in luzes_qa:
		(omni_qa as Node).queue_free()
	Visual.limpar_cache()
	var leit3: int = Visual.leituras_evitadas29
	var cores_b: Dictionary = Visual.cores_status(false)
	ok(Visual.leituras_evitadas29 == leit3
		and cores_b.has("saude"),
		"limpar_cache solta slot de cores e recria")

	# --- Otimizacao: tabelas sem Array + rotulo 1x ---
	var iv0: int = Otimizacao.intervalos_evitados29_static
	ok(is_equal_approx(Otimizacao.tolerancia_cache_camera(0), 0.03)
		and is_equal_approx(
			Otimizacao.tolerancia_cache_camera(2), 0.02)
		and is_equal_approx(
			Otimizacao.intervalo_varredura_camera(0), 0.25)
		and is_equal_approx(
			Otimizacao.intervalo_varredura_camera(1), 0.12)
		and is_equal_approx(
			Otimizacao.intervalo_varredura_camera(2), 0.0),
		"tabelas camera por match, valores iguais")
	ok(Otimizacao.intervalos_evitados29_static >= iv0 + 5,
		"tabelas sem alocar Array por chamada")
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	# Rotulo do preaquecimento: qa_24h_sistemas29_otim
	# (gate de processo leve nao abre com a casa rodando
	# no headless; cena minima, mesmo codigo).

	print("QA SISTEMAS29: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
