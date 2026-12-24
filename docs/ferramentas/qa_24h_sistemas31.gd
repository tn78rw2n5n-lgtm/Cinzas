extends Node
## QA Onda 31 (24h) — integracao onda 30: props da casa 30
## (pipa, pebolim, prancha, cavalete, cesta de feira,
## cesto/balanca, compressor) ligados pelo diretor: gestos
## nos ciclos tematicos, som no contato, ambiente por
## proximidade e guardas camera/hud/visual/otimizacao.
## Animacao 30 mexeu so em corpo_mint (rosto/roupa), sem
## animacao nova. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas31.tscn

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
		"qa_24h_sistemas31")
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

	# --- Giros novos casa 30 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["animal", 34, "apontar_estrela_ceu"],
		["instrumento", 32, "girar_roda_bicicleta"],
		["foto", 37, "apoiar_parede_descanso"],
		["quadro", 18, "escrever_caderno"],
		["xicara", 35, "carregar_sacola_mercado"],
		["relogio", 34, "carregar_cesto_roupa"],
		["bancada", 59, "lavar_calcada_mangueira"],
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
	# Encerrar para o loop novo (nao vaza pra exploracao).
	gp.set("_inspecao_tipo", "animal")
	_livre(corpo)
	gp.call("_animacao", "marley", "apontar_estrela_ceu")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para apontar_estrela_ceu")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 30: sintetiza e cacheia ---
	var pip: AudioStreamWAV = Audio.pipa_quintal(0)
	ok(pip != null and pip.data.size() > 1000,
		"pipa_quintal sintetiza")
	ok(Audio.pipa_quintal(0) == pip,
		"pipa_quintal cacheia a variacao")
	var peb: AudioStreamWAV = Audio.pebolim_estar_superior(1)
	ok(peb != null and peb.data.size() > 1000,
		"pebolim_estar_superior sintetiza")
	ok(Audio.pebolim_estar_superior(1) == peb,
		"pebolim_estar_superior cacheia a variacao")
	var pra: AudioStreamWAV = Audio.prancha_surf_quarto(2)
	ok(pra != null and pra.data.size() > 1000,
		"prancha_surf_quarto sintetiza")
	ok(Audio.prancha_surf_quarto(2) == pra,
		"prancha_surf_quarto cacheia a variacao")
	var com31: AudioStreamWAV = Audio.compressor_garagem(0)
	ok(com31 != null and com31.data.size() > 1000,
		"compressor_garagem sintetiza")
	ok(Audio.compressor_garagem(0) == com31,
		"compressor_garagem cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 30")

	# --- Som no contato ---
	for anim_som: String in ["apontar_estrela_ceu",
			"girar_roda_bicicleta",
			"apoiar_parede_descanso", "escrever_caderno",
			"carregar_sacola_mercado",
			"carregar_cesto_roupa",
			"lavar_calcada_mangueira"]:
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

	# --- Ambiente casa 30: perto ouve, longe nao ---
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
			"_patins_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Pipa (quintal leste, ponto no fio/carretel).
	var p0: int = int(gp.get("_pipa_ouvida31"))
	marley.global_position = Vector3(3.6, 0.6, -3.6)
	gp.set("_pipa_t", 0.0)
	gp.set("_pebolim_t", 999.0)
	gp.set("_prancha_t", 999.0)
	gp.set("_compressor_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pipa_ouvida31")) == p0 + 1,
		"rabiola da pipa farfalha perto do quintal")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_pipa_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pipa_ouvida31")) == p0 + 1,
		"pipa nao toca longe do quintal")
	# Pebolim (estar superior).
	var b0: int = int(gp.get("_pebolim_ouvido31"))
	marley.global_position = Vector3(2.45, 3.1, -11.0)
	gp.set("_pipa_t", 999.0)
	gp.set("_pebolim_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pebolim_ouvido31")) == b0 + 1,
		"bola do pebolim rola perto do estar superior")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_pebolim_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pebolim_ouvido31")) == b0 + 1,
		"pebolim nao toca longe do estar superior")
	# Prancha (quarto do Marley).
	var s0: int = int(gp.get("_prancha_ouvida31"))
	marley.global_position = Vector3(-0.2, 0.6, -10.2)
	gp.set("_pebolim_t", 999.0)
	gp.set("_prancha_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_prancha_ouvida31")) == s0 + 1,
		"prancha range perto da parede do quarto")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_prancha_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_prancha_ouvida31")) == s0 + 1,
		"prancha nao toca longe do quarto")
	# Compressor (garagem).
	var c0: int = int(gp.get("_compressor_ouvido31"))
	marley.global_position = Vector3(4.2, 0.6, -14.6)
	gp.set("_prancha_t", 999.0)
	gp.set("_compressor_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_compressor_ouvido31")) == c0 + 1,
		"compressor liga perto da garagem")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_compressor_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_compressor_ouvido31")) == c0 + 1,
		"compressor nao toca longe da garagem")
	gp.set("_explorando_casa", false)

	# --- HUD: largura do objetivo exata assentada ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.call("_posicionar")
		var hv0: int = int(hud.get("escritas_evitadas31"))
		hud.call("_posicionar")
		ok(int(hud.get("escritas_evitadas31")) > hv0,
			"largura objetivo exata sem approx (ev=%d)"
			% int(hud.get("escritas_evitadas31")))
		hud.set_process(false)

	# --- Visual: tabelas por match, valores iguais ---
	Visual.limpar_cache()
	var leit0: int = Visual.leituras_evitadas31
	var luz0: Dictionary = Visual.parametros_luz_destaque(0)
	var luz2: Dictionary = Visual.parametros_luz_destaque(2)
	ok(is_equal_approx(float(luz0.get("energia", -1.0)), 0.45)
		and is_equal_approx(float(luz0.get("alcance", -1.0)), 1.5)
		and is_equal_approx(float(luz2.get("energia", -1.0)), 0.85)
		and is_equal_approx(float(luz2.get("atenuacao", -1.0)), 1.2),
		"luz destaque por match, valores iguais")
	var comodo_qa: Dictionary = Visual.perfil_comodo_leitura(
		"cozinha", 1)
	ok(float(comodo_qa.get("rebote_energia", -1.0)) > 0.04
		and float(comodo_qa.get("rebote_energia", -1.0)) < 0.06,
		"perfil comodo por match (rebote cozinha)")
	var perfil_qa: Dictionary = Visual.perfil_atmosfera(
		"casa_noite", 0)
	ok(perfil_qa.size() > 10,
		"perfil atmosfera fog/blur por match")
	ok(Visual.leituras_evitadas31 >= leit0 + 3,
		"tabelas visuais sem Array/Dictionary literal")

	# --- Otimizacao: tabelas sem Array ---
	var iv0: int = Otimizacao.intervalos_evitados31_static
	ok(is_equal_approx(
			Otimizacao.corte_por_tamanho(1.0, 0), 18.7)
		and is_equal_approx(
			Otimizacao.corte_por_tamanho(1.0, 2), 34.0)
		and Otimizacao.orcamento_draw_calls(0) == 260
		and Otimizacao.orcamento_draw_calls(2) == 520
		and is_equal_approx(
			Otimizacao.intervalo_scan_interacao(1), 0.08)
		and is_equal_approx(
			Otimizacao.intervalo_sistemas_lentos(0), 0.25),
		"tabelas onda 31 por match, valores iguais")
	ok(Otimizacao.intervalos_evitados31_static >= iv0 + 6,
		"tabelas sem alocar Array por chamada")

	print("QA SISTEMAS31: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
