extends Node
## QA Onda 35 (24h) — integracao casa 34: ventilador de
## pe do estar superior, caixa de correio da calcada,
## cafeteira/bule da cozinha, prateleira alta da
## garagem, aspirador do quarto 3 e pintura da
## Farolandia da sala ligados
## pelo diretor: gestos nos ciclos tematicos, som no
## contato, ambiente por proximidade e guardas
## camera/hud/visual/otimizacao. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas35.tscn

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
		"qa_24h_sistemas35")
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

	# --- Giros novos casa 34 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["janela", 46, "ajustar_ventilador_mesa"],
		["caderno", 38, "pegar_correio_caixa"],
		["xicara", 38, "passar_cafe"],
		["bancada", 63, "pegar_caixa_papelao"],
		["caixinha", 44, "passar_pano_chao"],
		["quadro", 22, "olhar_ceu_noite"],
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
	for anim_enc: String in ["pegar_correio_caixa",
			"passar_cafe", "pegar_caixa_papelao"]:
		gp.set("_inspecao_tipo", "foto")
		_livre(corpo)
		gp.call("_animacao", "marley", anim_enc)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % anim_enc)
		_livre(corpo)
		gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 34: sintetiza e cacheia ---
	var ven: AudioStreamWAV = Audio.ventilador_pe_estar(0)
	ok(ven != null and ven.data.size() > 1000,
		"ventilador_pe_estar sintetiza")
	ok(Audio.ventilador_pe_estar(0) == ven,
		"ventilador_pe_estar cacheia a variacao")
	var caf: AudioStreamWAV = Audio.cafeteira_cozinha(1)
	ok(caf != null and caf.data.size() > 1000,
		"cafeteira_cozinha sintetiza")
	ok(Audio.cafeteira_cozinha(1) == caf,
		"cafeteira_cozinha cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 34")
	# inspecao_som: acao por match, material 1 to_lower.
	var la0: int = Audio.leituras_evitadas35
	ok(Audio.inspecao_som("girar", "METAL", 0)
		== Audio.inspecao_som("girar", "metal", 0),
		"inspecao_som material maiusculo cai no cache")
	ok(Audio.inspecao_som("acao_invalida35", "papel", 0)
		== Audio.inspecao_som("pegar", "papel", 0),
		"inspecao_som acao invalida vira pegar")
	ok(Audio.leituras_evitadas35 >= la0 + 4,
		"inspecao_som sem Array/to_lower duplicado")

	# --- Som no contato ---
	for anim_som: String in ["ajustar_ventilador_mesa",
			"pegar_correio_caixa", "passar_cafe",
			"pegar_caixa_papelao", "passar_pano_chao",
			"olhar_ceu_noite"]:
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

	# --- Ambiente casa 34: perto ouve, longe nao ---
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
			"_bicicleta_garagem_t", "_planta_sacada_t",
			"_balanco_sacada_t", "_varal_fotos_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Ventilador de pe (estar superior).
	var v0: int = int(gp.get("_ventilador_pe_ouvido35"))
	marley.global_position = Vector3(-4.55, 3.6, -10.0)
	gp.set("_ventilador_pe_t", 0.0)
	gp.set("_cafeteira_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_ventilador_pe_ouvido35")) == v0 + 1,
		"ventilador zumbe perto do estar superior")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_ventilador_pe_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_ventilador_pe_ouvido35")) == v0 + 1,
		"ventilador nao toca longe do estar")
	# Cafeteira (mesa da cozinha).
	var c0: int = int(gp.get("_cafeteira_ouvida35"))
	marley.global_position = Vector3(2.34, 0.9, -13.2)
	gp.set("_ventilador_pe_t", 999.0)
	gp.set("_cafeteira_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_cafeteira_ouvida35")) == c0 + 1,
		"cafeteira borbulha perto da cozinha")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_cafeteira_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_cafeteira_ouvida35")) == c0 + 1,
		"cafeteira nao toca longe da cozinha")
	gp.set("_explorando_casa", false)

	# --- Camera: guardas exatas sem approx ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig presente")
	if rig != null:
		var cv0: int = int(rig.get("escritas_evitadas35"))
		rig.set("_insp_ativo", true)
		rig.set("escritas_inspecao_cam", 1)
		rig.set("_insp_foco_alvo", Vector3(1, 2, 3))
		rig.set("_insp_distancia", 0.55)
		rig.set("_insp_giro", 0.0)
		rig.set("_insp_pitch", 0.12)
		rig.call("definir_inspecao", true,
			Vector3(1, 2, 3), 0.55)
		ok(int(rig.get("escritas_evitadas35")) == cv0 + 1,
			"inspecao exata assentada sem approx")
		rig.set("_janela_ativo", true)
		rig.set("escritas_janela", 1)
		rig.set("_janela_foco", Vector3(4, 5, 6))
		rig.set("_janela_lado", 1.0)
		rig.call("definir_janela", true,
			Vector3(4, 5, 6), 1.0)
		ok(int(rig.get("escritas_evitadas35")) == cv0 + 2,
			"janela lado exato sem approx")
		rig.set("_insp_raio_visto", 0.2)
		rig.set("escritas_inspecao_tamanho", 1)
		rig.set("_insp_distancia", 0.82)
		ok(is_equal_approx(float(rig.call(
			"definir_inspecao_tamanho", 0.2)), 0.82)
			and int(rig.get("escritas_evitadas35"))
				== cv0 + 3,
			"tamanho inspecao exato sem approx")
		rig.set("_pitch_min_ctx", -0.5)
		rig.set("_pitch_max_ctx", 0.4)
		rig.set("escritas_limites_pitch", 1)
		rig.call("definir_limites_pitch", -0.5, 0.4)
		ok(int(rig.get("escritas_evitadas35")) == cv0 + 4,
			"limites pitch exatos sem approx")
		rig.set("_altura_alvo", 1.08)
		rig.set("escritas_postura", 1)
		ok(is_equal_approx(float(rig.call(
			"definir_postura", "sentado")), 1.08)
			and int(rig.get("escritas_evitadas35"))
				== cv0 + 5,
			"postura exata assentada sem approx")

	# --- HUD: fade/som ambiente/direcao exatos ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		var hv0: int = int(hud.get("escritas_evitadas35"))
		hud.set("_fade_alfa", 0.5)
		hud.set("_tween_fade", null)
		var fade: ColorRect = hud.get("_fade")
		if fade != null:
			fade.color = Color(0, 0, 0, 0.5)
		hud.call("animar_fade", 0.5)
		ok(int(hud.get("escritas_evitadas35")) == hv0 + 1,
			"animar_fade exato assentado sem approx")
		var som_rot: Label = hud.get("_som_rotulo")
		if som_rot != null:
			hud.set("_som_texto", "porta rangendo")
			hud.set("_som_direcao_bucket", -1)
			hud.set("_direcao_ligada", true)
			som_rot.visible = true
			som_rot.text = "◀ [porta rangendo]"
			hud.call("mostrar_som_ambiente",
				"porta rangendo", -1.0)
			ok(int(hud.get("escritas_evitadas35"))
				== hv0 + 2
				and som_rot.text == "◀ [porta rangendo]",
				"som ambiente repetido sem montar string")
		var dir_rot: Label = hud.get("_direcao_rotulo")
		if dir_rot != null:
			hud.set("_direcao_fala", 0.8)
			hud.set("_direcao_ligada", false)
			hud.set("_legenda_alvo", 0.0)
			hud.set("escritas_hud", 1)
			dir_rot.visible = false
			hud.call("definir_direcao_fala", 0.8)
			ok(int(hud.get("escritas_evitadas35"))
				== hv0 + 3,
				"direcao fala exata sem signf/absf")
		hud.set_process(false)

	# --- Visual: retrato por match, indices partilhados ---
	var leit0: int = Visual.leituras_evitadas35
	var tex_q: ImageTexture = Visual.textura_quadro(
		"qa35_tipo")
	ok(tex_q != null and tex_q.get_width() == 160,
		"textura_quadro gera com retrato por match")
	var grama: ArrayMesh = Visual.malha_grama(0.61, 0.43)
	ok(grama != null and grama.get_surface_count() > 0,
		"malha_grama gera com indices partilhados")
	var rocha: ArrayMesh = Visual.malha_rocha(0.37, 3535)
	ok(rocha != null and rocha.get_surface_count() > 0,
		"malha_rocha gera com indices partilhados")
	ok(Visual.leituras_evitadas35 >= leit0 + 3,
		"visual sem Array de membership/indices")

	# --- Otimizacao: registro exato sem approx ---
	var otim: Node = Otimizacao.new()
	add_child(otim)
	var iv0: int = Otimizacao.intervalos_evitados35_static
	var geo := GeometryInstance3D.new()
	add_child(geo)
	otim.call("registrar_objeto_casa", geo, 8.0)
	otim.call("registrar_objeto_casa", geo, 8.0)
	ok(Otimizacao.intervalos_evitados35_static == iv0 + 1,
		"objeto casa corte exato sem approx")
	otim.call("registrar_andar", "qa35", 0.0, 3.0)
	otim.call("registrar_andar", "qa35", 0.0, 3.0)
	ok(Otimizacao.intervalos_evitados35_static == iv0 + 2,
		"andar faixa exata sem approx")
	geo.queue_free()
	otim.queue_free()

	print("QA SISTEMAS35: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
