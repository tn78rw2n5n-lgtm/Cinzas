extends Node
## QA Onda 33 (24h) — integracao onda 32: props da casa 32
## (mobile de avioezinhos, quadro de recados, revisteiro,
## bicicleta, skate, trofeus, planta pendente da sacada)
## ligados pelo diretor: gestos nos ciclos tematicos, som
## no contato, ambiente por proximidade e guardas
## camera/hud/visual/otimizacao. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas33.tscn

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
		"qa_24h_sistemas33")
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

	# --- Giros novos casa 32 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["quadro", 20, "apontar_estrela_ceu"],
		["mural", 35, "examinar_quadro"],
		["caderno", 37, "folhear_livro"],
		["bancada", 61, "empurrar_bicicleta"],
		["relogio", 36, "segurar_corrimao"],
		["foto", 38, "limpar_mesa"],
		["janela", 44, "regar_vaso_varanda"],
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
	for anim_enc: String in ["folhear_livro",
			"segurar_corrimao"]:
		gp.set("_inspecao_tipo", "caderno")
		_livre(corpo)
		gp.call("_animacao", "marley", anim_enc)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % anim_enc)
		_livre(corpo)
		gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 32: sintetiza e cacheia ---
	var mob: AudioStreamWAV = Audio.mobile_avioes_quarto(0)
	ok(mob != null and mob.data.size() > 1000,
		"mobile_avioes_quarto sintetiza")
	ok(Audio.mobile_avioes_quarto(0) == mob,
		"mobile_avioes_quarto cacheia a variacao")
	var bic: AudioStreamWAV = Audio.bicicleta_garagem(1)
	ok(bic != null and bic.data.size() > 1000,
		"bicicleta_garagem sintetiza")
	ok(Audio.bicicleta_garagem(1) == bic,
		"bicicleta_garagem cacheia a variacao")
	var pla: AudioStreamWAV = Audio.planta_pendente_sacada(2)
	ok(pla != null and pla.data.size() > 1000,
		"planta_pendente_sacada sintetiza")
	ok(Audio.planta_pendente_sacada(2) == pla,
		"planta_pendente_sacada cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 32")

	# --- Som no contato ---
	for anim_som: String in ["examinar_quadro",
			"folhear_livro", "empurrar_bicicleta",
			"segurar_corrimao", "limpar_mesa",
			"regar_vaso_varanda"]:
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

	# --- Ambiente casa 32: perto ouve, longe nao ---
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
			"_guarda_chuvas_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Mobile de avioezinhos (quarto do Marley).
	var m0: int = int(gp.get("_mobile_avioes_ouvido33"))
	marley.global_position = Vector3(-3.0, 1.6, -12.4)
	gp.set("_mobile_avioes_t", 0.0)
	gp.set("_bicicleta_garagem_t", 999.0)
	gp.set("_planta_sacada_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_avioes_ouvido33")) == m0 + 1,
		"mobile tilinta perto do quarto do Marley")
	marley.global_position = Vector3(4.0, 0.0, -6.0)
	gp.set("_mobile_avioes_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_avioes_ouvido33")) == m0 + 1,
		"mobile nao toca longe do quarto")
	# Bicicleta pendurada (garagem).
	var b0: int = int(gp.get("_bicicleta_garagem_ouvida33"))
	marley.global_position = Vector3(5.8, 0.6, -14.4)
	gp.set("_mobile_avioes_t", 999.0)
	gp.set("_bicicleta_garagem_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_bicicleta_garagem_ouvida33")) == b0 + 1,
		"bicicleta tilinta perto da garagem")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_bicicleta_garagem_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_bicicleta_garagem_ouvida33")) == b0 + 1,
		"bicicleta nao toca longe da garagem")
	# Planta pendente (sacada).
	var p0: int = int(gp.get("_planta_sacada_ouvida33"))
	marley.global_position = Vector3(-1.2, 3.4, -6.6)
	gp.set("_bicicleta_garagem_t", 999.0)
	gp.set("_planta_sacada_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_planta_sacada_ouvida33")) == p0 + 1,
		"planta mexe perto da sacada")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_planta_sacada_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_planta_sacada_ouvida33")) == p0 + 1,
		"planta nao toca longe da sacada")
	gp.set("_explorando_casa", false)

	# --- Camera: arraste curto sem raiz ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig presente")
	if rig != null:
		var cv0: int = int(rig.get("escritas_evitadas33"))
		rig.call("_girar", Vector2(3.0, 4.0))
		ok(int(rig.get("escritas_evitadas33")) == cv0 + 1,
			"arraste curto fator 1,0 sem length()")
		rig.call("_girar", Vector2(60.0, 0.0))
		ok(int(rig.get("escritas_evitadas33")) == cv0 + 1,
			"arraste longo segue na curva")

	# --- HUD: letterbox/fade/flash assentados exatos ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_letterbox_alvo", 0.0)
		hud.set("_letterbox_t", 0.0)
		var hv0: int = int(hud.get("escritas_evitadas33"))
		hud.call("definir_letterbox", false)
		ok(int(hud.get("escritas_evitadas33")) == hv0 + 1,
			"letterbox exato assentado sem approx")
		hud.set("_fade_alfa", 0.5)
		hud.call("definir_fade", 0.5)
		ok(int(hud.get("escritas_evitadas33")) == hv0 + 2,
			"fade exato assentado sem approx")
		hud.set("_flash_alfa", 0.25)
		hud.call("definir_flash", 0.25)
		ok(int(hud.get("escritas_evitadas33")) == hv0 + 3,
			"flash exato assentado sem approx")
		hud.set_process(false)

	# --- Visual: conjunto tamanho por match ---
	var leit0: int = Visual.leituras_evitadas33
	var conj: Dictionary = Visual.conjunto("tinta")
	ok(not conj.is_empty(),
		"conjunto tinta gera com tamanho por match")
	ok(Visual.leituras_evitadas33 >= leit0 + 1,
		"conjunto sem Array de membership")
	var conj2: Dictionary = Visual.conjunto("tinta")
	ok(conj2 == conj
		and Visual.leituras_evitadas33 >= leit0 + 2,
		"conjunto cacheia e nao aloca membership")

	# --- Otimizacao: tabelas sem Array ---
	var iv0: int = Otimizacao.intervalos_evitados33_static
	ok(is_equal_approx(
			Otimizacao.intervalo_luz_inspecao(0), 0.12)
		and is_equal_approx(
			Otimizacao.intervalo_celular_mao(1), 0.016)
		and is_equal_approx(
			Otimizacao.intervalo_boca_amplitude(0), 0.04)
		and is_equal_approx(
			Otimizacao.intervalo_brilho_celular(1), 0.025)
		and is_equal_approx(
			Otimizacao.intervalo_flicker_tv(2), 0.0)
		and is_equal_approx(
			Otimizacao.intervalo_luz_rosto(0), 0.05),
		"tabelas onda 33 por match, valores iguais")
	ok(Otimizacao.intervalos_evitados33_static >= iv0 + 6,
		"tabelas sem alocar Array por chamada")

	print("QA SISTEMAS33: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
