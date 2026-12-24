extends Node
## QA Onda 32 (24h) — integracao onda 31: props da casa 31
## (rede da sacada, estojo de violino, temperos, caixa de
## ferramentas/capacete, tapete de ioga, guarda-chuvas,
## caixa de som) ligados pelo diretor: gestos nos ciclos
## tematicos, som no contato, ambiente por proximidade e
## guardas camera/hud/visual/otimizacao. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas32.tscn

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
		"qa_24h_sistemas32")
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

	# --- Giros novos casa 31 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["janela", 43, "balancar_rede_varanda_pe"],
		["instrumento", 33, "tirar_violao_suporte"],
		["xicara", 36, "provar_tempero"],
		["bancada", 60, "procurar_chave_fenda_caixa"],
		["quadro", 19, "alongar_pescoco_mao"],
		["relogio", 35, "pendurar_casaco_cabide"],
		["mural", 34, "sintonizar_radio"],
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
	# Encerrar para os loops novos (nao vazam).
	for anim_enc: String in ["provar_tempero",
			"sintonizar_radio"]:
		gp.set("_inspecao_tipo", "xicara")
		_livre(corpo)
		gp.call("_animacao", "marley", anim_enc)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % anim_enc)
		_livre(corpo)
		gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 31: sintetiza e cacheia ---
	var red: AudioStreamWAV = Audio.rede_sacada(0)
	ok(red != null and red.data.size() > 1000,
		"rede_sacada sintetiza")
	ok(Audio.rede_sacada(0) == red,
		"rede_sacada cacheia a variacao")
	var cxs: AudioStreamWAV = Audio.caixa_som_estar_superior(1)
	ok(cxs != null and cxs.data.size() > 1000,
		"caixa_som_estar_superior sintetiza")
	ok(Audio.caixa_som_estar_superior(1) == cxs,
		"caixa_som_estar_superior cacheia a variacao")
	var gch: AudioStreamWAV = Audio.guarda_chuvas_hall(2)
	ok(gch != null and gch.data.size() > 1000,
		"guarda_chuvas_hall sintetiza")
	ok(Audio.guarda_chuvas_hall(2) == gch,
		"guarda_chuvas_hall cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 31")

	# --- Som no contato ---
	for anim_som: String in ["balancar_rede_varanda_pe",
			"tirar_violao_suporte", "provar_tempero",
			"procurar_chave_fenda_caixa",
			"alongar_pescoco_mao", "sintonizar_radio"]:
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

	# --- Ambiente casa 31: perto ouve, longe nao ---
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
			"_nicho_vela_t", "_mobile_origami_t",
			"_piscina_t", "_aquario_t", "_globo_t",
			"_porta_chaves_t", "_telescopio_t",
			"_telefone_fixo_t", "_cesta_basquete_t",
			"_patins_t", "_pipa_t", "_pebolim_t",
			"_prancha_t", "_compressor_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Rede (sacada oeste).
	var r0: int = int(gp.get("_rede_sacada_ouvida32"))
	marley.global_position = Vector3(-3.0, 3.4, -6.6)
	gp.set("_rede_sacada_t", 0.0)
	gp.set("_caixa_som_t", 999.0)
	gp.set("_guarda_chuvas_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_rede_sacada_ouvida32")) == r0 + 1,
		"corda da rede range perto da sacada oeste")
	marley.global_position = Vector3(4.0, 0.0, -6.0)
	gp.set("_rede_sacada_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_rede_sacada_ouvida32")) == r0 + 1,
		"rede nao toca longe da sacada")
	# Caixa de som (estar superior).
	var x0: int = int(gp.get("_caixa_som_ouvida32"))
	marley.global_position = Vector3(3.8, 3.1, -6.8)
	gp.set("_rede_sacada_t", 999.0)
	gp.set("_caixa_som_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_caixa_som_ouvida32")) == x0 + 1,
		"caixa de som chia perto do estar superior")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_caixa_som_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_caixa_som_ouvida32")) == x0 + 1,
		"caixa de som nao toca longe do estar")
	# Guarda-chuvas (hall).
	var g0: int = int(gp.get("_guarda_chuvas_ouvidos32"))
	marley.global_position = Vector3(5.8, 0.6, -6.8)
	gp.set("_caixa_som_t", 999.0)
	gp.set("_guarda_chuvas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_guarda_chuvas_ouvidos32")) == g0 + 1,
		"gota pinga perto do suporte do hall")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_guarda_chuvas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_guarda_chuvas_ouvidos32")) == g0 + 1,
		"guarda-chuvas nao tocam longe do hall")
	gp.set("_explorando_casa", false)

	# --- HUD: alfa/cor assentados exatos ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		var ret := ColorRect.new()
		hud.add_child(ret)
		hud.call("_escrever_alfa", ret, 1.0)
		var hv0: int = int(hud.get("escritas_evitadas32"))
		hud.call("_escrever_alfa", ret, 1.0)
		ok(int(hud.get("escritas_evitadas32")) == hv0 + 1,
			"alfa exato assentado sem approx")
		hud.call("_escrever_cor", ret,
			Color(0.2, 0.3, 0.4, 1.0))
		hud.call("_escrever_cor", ret,
			Color(0.2, 0.3, 0.4, 1.0))
		ok(int(hud.get("escritas_evitadas32")) == hv0 + 2,
			"cor exata assentada sem absf")
		ret.queue_free()
		hud.set_process(false)

	# --- Visual: glow por match, valores iguais ---
	Visual.limpar_cache()
	var leit0: int = Visual.leituras_evitadas32
	var antes1: Dictionary = Visual.perfil_atmosfera(
		"antes", 1)
	var casa2: Dictionary = Visual.perfil_atmosfera(
		"casa_noite", 2)
	var depois0: Dictionary = Visual.perfil_atmosfera(
		"depois", 0)
	ok(is_equal_approx(float(
			antes1.get("glow_intensidade", -1.0)), 0.14)
		and is_equal_approx(float(
			antes1.get("glow_bloom", -1.0)), 0.012)
		and is_equal_approx(float(
			casa2.get("glow_intensidade", -1.0)), 0.20)
		and is_equal_approx(float(
			casa2.get("glow_bloom", -1.0)), 0.02)
		and is_equal_approx(float(
			depois0.get("glow_intensidade", -1.0)), 0.0),
		"glow por match, valores iguais")
	ok(Visual.leituras_evitadas32 >= leit0 + 3,
		"glow sem Array de tabela na criacao")

	# --- Otimizacao: tabelas sem Array ---
	var iv0: int = Otimizacao.intervalos_evitados32_static
	ok(is_equal_approx(Otimizacao.subpasso_kaick(0), 0.05)
		and is_equal_approx(
			Otimizacao.subpasso_kaick(2), 0.033)
		and is_equal_approx(
			Otimizacao.intervalo_arma_mao(0), 2.0)
		and is_equal_approx(
			Otimizacao.intervalo_viewport_camera(1), 0.3)
		and is_equal_approx(
			Otimizacao.alcance_lanterna(2), 15.0),
		"tabelas onda 32 por match, valores iguais")
	ok(Otimizacao.intervalos_evitados32_static >= iv0 + 5,
		"tabelas sem alocar Array por chamada")

	print("QA SISTEMAS32: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
