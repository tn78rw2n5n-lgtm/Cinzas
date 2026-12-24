extends Node
## QA Onda 34 (24h) — integracao casa 33: cadeira de
## balanco da sacada, alvo de dardos da garagem, cesta
## de piquenique do quintal, varal de fotos do quarto
## do Marley, camera/binoculo da estante, liquidificador
## da cozinha e mala do guarda-roupa superior ligados
## pelo diretor: gestos nos ciclos tematicos, som no
## contato, ambiente por proximidade e guardas
## camera/hud/visual/otimizacao. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas34.tscn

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
		"qa_24h_sistemas34")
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

	# --- Giros novos casa 33 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["janela", 45, "balancar_cadeira_varanda"],
		["bancada", 62, "mirar_arma"],
		["animal", 35, "carregar_balde"],
		["foto", 39, "prender_prendedor_varal"],
		["quadro", 21, "examinar_objeto"],
		["xicara", 37, "abrir_garrafa_suco"],
		["caixinha", 43, "fechar_mala"],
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
	for anim_enc: String in ["mirar_arma",
			"prender_prendedor_varal",
			"abrir_garrafa_suco", "fechar_mala"]:
		gp.set("_inspecao_tipo", "foto")
		_livre(corpo)
		gp.call("_animacao", "marley", anim_enc)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % anim_enc)
		_livre(corpo)
		gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 33: sintetiza e cacheia ---
	var bal: AudioStreamWAV = Audio.balanco_sacada(0)
	ok(bal != null and bal.data.size() > 1000,
		"balanco_sacada sintetiza")
	ok(Audio.balanco_sacada(0) == bal,
		"balanco_sacada cacheia a variacao")
	var varf: AudioStreamWAV = Audio.varal_fotos_quarto(1)
	ok(varf != null and varf.data.size() > 1000,
		"varal_fotos_quarto sintetiza")
	ok(Audio.varal_fotos_quarto(1) == varf,
		"varal_fotos_quarto cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 33")

	# --- Som no contato ---
	for anim_som: String in ["balancar_cadeira_varanda",
			"mirar_arma", "carregar_balde",
			"prender_prendedor_varal", "examinar_objeto",
			"abrir_garrafa_suco", "fechar_mala"]:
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

	# --- Ambiente casa 33: perto ouve, longe nao ---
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
			"_prancha_t", "_compressor_t",
			"_rede_sacada_t", "_caixa_som_t",
			"_guarda_chuvas_t", "_mobile_avioes_t",
			"_bicicleta_garagem_t", "_planta_sacada_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Cadeira de balanco (sacada).
	var b0: int = int(gp.get("_balanco_sacada_ouvido34"))
	marley.global_position = Vector3(0.75, 3.4, -6.2)
	gp.set("_balanco_sacada_t", 0.0)
	gp.set("_varal_fotos_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_balanco_sacada_ouvido34")) == b0 + 1,
		"balanco range perto da sacada")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_balanco_sacada_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_balanco_sacada_ouvido34")) == b0 + 1,
		"balanco nao toca longe da sacada")
	# Varal de fotos (quarto do Marley).
	var v0: int = int(gp.get("_varal_fotos_ouvido34"))
	marley.global_position = Vector3(-1.9, 1.6, -11.0)
	gp.set("_balanco_sacada_t", 999.0)
	gp.set("_varal_fotos_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_varal_fotos_ouvido34")) == v0 + 1,
		"varal mexe perto do quarto do Marley")
	marley.global_position = Vector3(4.0, 0.0, -6.0)
	gp.set("_varal_fotos_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_varal_fotos_ouvido34")) == v0 + 1,
		"varal nao toca longe do quarto")
	gp.set("_explorando_casa", false)

	# --- Camera: yaw/enquadramento exatos sem approx ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig presente")
	if rig != null:
		rig.set("_cine_ativo", true)
		rig.set("_cine_lado", 1.0)
		rig.set("escritas_cine", 1)
		var cv0: int = int(rig.get("escritas_evitadas34"))
		rig.call("definir_enquadramento_cinematografico",
			true, 1.0)
		ok(int(rig.get("escritas_evitadas34")) == cv0 + 1,
			"enquadramento exato sem approx")
		var alvo_rig: Node3D = rig.get("alvo")
		if alvo_rig != null and rig.get("_braco") != null:
			rig.set("escritas_yaw_cam", 1)
			rig.set("_yaw", 0.5)
			rig.set("_yaw_alvo", 0.5)
			rig.set("_trans_ativa", false)
			rig.set("_lead", Vector3.ZERO)
			(rig as Node3D).global_position = \
				alvo_rig.global_position + Vector3.UP \
				* float(rig.get("altura_ancora"))
			(rig as Node3D).rotation.y = 0.5
			rig.call("definir_yaw", 0.5)
			ok(int(rig.get("escritas_evitadas34"))
				== cv0 + 2,
				"yaw exato assentado sem approx")

	# --- HUD: progresso/opacidade exatos sem approx ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		var hv0: int = int(hud.get("escritas_evitadas34"))
		var prog: Control = hud.get("_progresso_interagir")
		var botao: Control = hud.get("_botao_interagir")
		if prog != null and botao != null:
			botao.visible = true
			prog.visible = true
			hud.set("_progresso_fracao", 0.5)
			hud.call("definir_interacao_progresso", 0.5)
			ok(int(hud.get("escritas_evitadas34"))
				== hv0 + 1,
				"progresso exato assentado sem approx")
		hud.set("_hud_opacidade", 0.8)
		hud.set("escritas_hud", 1)
		var hv1: int = int(hud.get("escritas_evitadas34"))
		hud.call("definir_hud_opacidade", 0.8)
		ok(int(hud.get("escritas_evitadas34")) == hv1 + 1
			and is_equal_approx(
				float(hud.get("_hud_opacidade")), 0.8),
			"opacidade exata assentada sem approx")
		hud.set_process(false)

	# --- Visual: celula/com_altura por match ---
	var leit0: int = Visual.leituras_evitadas34
	var conj: Dictionary = Visual.conjunto("qa34_tipo")
	ok(not conj.is_empty(),
		"conjunto gera com membership por match")
	ok(Visual.leituras_evitadas34 >= leit0 + 1,
		"conjunto sem Array de membership na geracao")

	# --- Otimizacao: tabelas do feixe/sombra sem Array ---
	var iv0: int = Otimizacao.intervalos_evitados34_static
	ok(is_equal_approx(Otimizacao.alfa_feixe(0), 0.10)
		and is_equal_approx(Otimizacao.alfa_feixe(2), 0.18)
		and Otimizacao.segmentos_feixe(0) == 12
		and Otimizacao.segmentos_feixe(2) == 24
		and is_equal_approx(Otimizacao.corte_sombra(0), 0.85)
		and is_equal_approx(Otimizacao.corte_sombra(1), 1.4)
		and is_equal_approx(Otimizacao.corte_sombra(2), 0.85),
		"tabelas onda 34 por match, valores iguais")
	ok(Otimizacao.intervalos_evitados34_static >= iv0 + 7,
		"tabelas sem alocar Array por chamada")
	var otim: Node = Otimizacao.new()
	add_child(otim)
	var iv1: int = Otimizacao.intervalos_evitados34_static
	otim.call("_aplicar_objetos_casa")
	ok(Otimizacao.intervalos_evitados34_static == iv1 + 1,
		"fator objetos casa por match")
	otim.queue_free()

	print("QA SISTEMAS34: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
