extends Node
## QA Onda 30 (24h) — integracao onda 29: props da casa 29
## (telescopio, bateria, telefone fixo, cesta, maquina de
## escrever, xadrez, patins) ligados pelo diretor: gestos
## nos ciclos tematicos, som no contato, ambiente por
## proximidade e guardas camera/hud/visual/otimizacao.
## Animacao 29 mexeu so em corpo_mint (rosto/roupa), sem
## animacao nova. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas30.tscn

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
		"qa_24h_sistemas30")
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

	# --- Giros novos casa 29 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["janela", 42, "olhar_ceu_noite"],
		["instrumento", 31, "tamborilar_mesa"],
		["xicara", 34, "atender_celular"],
		["animal", 33, "apontar_longe"],
		["mural", 33, "anotar_caderno_estudo"],
		["quadro", 17, "apontar_lapis_caderno"],
		["relogio", 33, "amarrar_cadarco"],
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
	for loop30: String in ["tamborilar_mesa",
			"apontar_longe", "apontar_lapis_caderno"]:
		gp.set("_inspecao_tipo", "instrumento")
		_livre(corpo)
		gp.call("_animacao", "marley", loop30)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % loop30)
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 29: sintetiza e cacheia ---
	var tel: AudioStreamWAV = Audio.telescopio_sacada(0)
	ok(tel != null and tel.data.size() > 1000,
		"telescopio_sacada sintetiza")
	ok(Audio.telescopio_sacada(0) == tel,
		"telescopio_sacada cacheia a variacao")
	var tfx: AudioStreamWAV = Audio.telefone_fixo_cozinha(1)
	ok(tfx != null and tfx.data.size() > 1000,
		"telefone_fixo_cozinha sintetiza")
	ok(Audio.telefone_fixo_cozinha(1) == tfx,
		"telefone_fixo_cozinha cacheia a variacao")
	var ces: AudioStreamWAV = Audio.cesta_basquete_quintal(2)
	ok(ces != null and ces.data.size() > 1000,
		"cesta_basquete_quintal sintetiza")
	ok(Audio.cesta_basquete_quintal(2) == ces,
		"cesta_basquete_quintal cacheia a variacao")
	var pat: AudioStreamWAV = Audio.patins_hall(0)
	ok(pat != null and pat.data.size() > 1000,
		"patins_hall sintetiza")
	ok(Audio.patins_hall(0) == pat,
		"patins_hall cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 29")

	# --- Som no contato ---
	for anim_som: String in ["olhar_ceu_noite",
			"tamborilar_mesa", "atender_celular",
			"apontar_longe", "anotar_caderno_estudo",
			"apontar_lapis_caderno", "amarrar_cadarco"]:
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

	# --- Ambiente casa 29: perto ouve, longe nao ---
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
			"_porta_chaves_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Telescopio (sacada).
	var t0: int = int(gp.get("_telescopio_ouvido30"))
	marley.global_position = Vector3(1.82, 3.6, -5.5)
	gp.set("_telescopio_t", 0.0)
	gp.set("_telefone_fixo_t", 999.0)
	gp.set("_cesta_basquete_t", 999.0)
	gp.set("_patins_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_telescopio_ouvido30")) == t0 + 1,
		"telescopio varre perto da sacada")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_telescopio_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_telescopio_ouvido30")) == t0 + 1,
		"telescopio nao toca longe da sacada")
	# Telefone fixo (cozinha).
	var f0: int = int(gp.get("_telefone_fixo_ouvido30"))
	marley.global_position = Vector3(2.35, 1.0, -13.9)
	gp.set("_telescopio_t", 999.0)
	gp.set("_telefone_fixo_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_telefone_fixo_ouvido30")) == f0 + 1,
		"telefone fixo toca perto da cozinha")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_telefone_fixo_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_telefone_fixo_ouvido30")) == f0 + 1,
		"telefone fixo nao toca longe da cozinha")
	# Cesta de basquete (quintal).
	var c0: int = int(gp.get("_cesta_basquete_ouvida30"))
	marley.global_position = Vector3(2.55, 1.2, -5.8)
	gp.set("_telefone_fixo_t", 999.0)
	gp.set("_cesta_basquete_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_cesta_basquete_ouvida30")) == c0 + 1,
		"rede da cesta balanca perto do quintal")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_cesta_basquete_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_cesta_basquete_ouvida30")) == c0 + 1,
		"cesta nao toca longe do quintal")
	# Patins (hall).
	var p0: int = int(gp.get("_patins_ouvidos30"))
	marley.global_position = Vector3(5.4, 0.6, -7.9)
	gp.set("_cesta_basquete_t", 999.0)
	gp.set("_patins_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_patins_ouvidos30")) == p0 + 1,
		"rodas dos patins giram perto do hall")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_patins_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_patins_ouvidos30")) == p0 + 1,
		"patins nao tocam longe do hall")
	gp.set("_explorando_casa", false)

	# --- Camera: tremor sem alvo sai cedo ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		var cam_qa: Node3D = rig.get("_camera")
		if cam_qa != null:
			cam_qa.rotation = Vector3.ZERO
		rig.set("_alvo_tem_tremor", false)
		rig.set("_alvo_conhecido", rig.get("alvo"))
		var ev0: int = int(rig.get("escritas_evitadas30"))
		rig.call("_aplicar_tremor", 0.016)
		ok(int(rig.get("escritas_evitadas30")) > ev0,
			"tremor sem alvo sai sem ler Config (ev=%d)"
			% int(rig.get("escritas_evitadas30")))

	# --- HUD: aviso assentado exato ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_aviso_t", float(hud.get("_aviso_alvo")))
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas30"))
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas30")) > hv0,
			"aviso exato sem approx (ev=%d)"
			% int(hud.get("escritas_evitadas30")))
		hud.set_process(false)

	# --- Visual: mistura t>=1, fase base, vidro slot ---
	var perfil_a: Dictionary = Visual.perfil_atmosfera(
		"casa_noite", 1)
	var perfil_b: Dictionary = Visual.perfil_atmosfera(
		"antes", 1)
	var leit0: int = Visual.leituras_evitadas30
	var saida: Dictionary = Visual.misturar_perfis_em(
		{}, perfil_a, perfil_b, 1.0)
	ok(Visual.leituras_evitadas30 > leit0
		and saida.size() == perfil_b.size()
		and is_equal_approx(float(saida.get("exposicao", -1.0)),
			float(perfil_b.get("exposicao", -2.0))),
		"mistura t=1 devolve perfil b exato")
	var luzes_qa: Array = []
	for i_luz: int in 2:
		var omni := OmniLight3D.new()
		add_child(omni)
		omni.set_meta("energia_base", 1.0)
		omni.set_meta("fase_respiro", float(i_luz))
		omni.light_energy = 0.5
		luzes_qa.append(omni)
	var leit1: int = Visual.leituras_evitadas30
	var escritas_luz: int = Visual.atualizar_luzes_praticas(
		luzes_qa, 1.0, false)
	ok(Visual.leituras_evitadas30 > leit1
		and escritas_luz >= 1,
		"fase base do respiro 1x fora do loop")
	for omni_qa: Variant in luzes_qa:
		(omni_qa as Node).queue_free()
	var vidro_a: StandardMaterial3D = \
		Visual.material_vidro_noite()
	var leit2: int = Visual.leituras_evitadas30
	var vidro_b: StandardMaterial3D = \
		Visual.material_vidro_noite()
	ok(vidro_a != null and vidro_b == vidro_a
		and Visual.leituras_evitadas30 > leit2,
		"slot do vidro da noite acerta repetido")
	Visual.limpar_cache()
	var leit3: int = Visual.leituras_evitadas30
	var vidro_c: StandardMaterial3D = \
		Visual.material_vidro_noite()
	ok(vidro_c != null
		and Visual.leituras_evitadas30 == leit3,
		"limpar_cache solta slot do vidro e recria")

	# --- Otimizacao: tabelas sem Array ---
	var iv0: int = Otimizacao.intervalos_evitados30_static
	ok(is_equal_approx(
			Otimizacao.intervalo_scan_inspecao(0), 0.18)
		and is_equal_approx(
			Otimizacao.intervalo_scan_inspecao(2), 0.06)
		and is_equal_approx(
			Otimizacao.intervalo_mult_sistemas(1), 0.2)
		and is_equal_approx(
			Otimizacao.intervalo_andar_casa(0), 0.3)
		and is_equal_approx(
			Otimizacao.intervalo_prompt_casa(1), 0.12)
		and is_equal_approx(
			Otimizacao.intervalo_prompt_casa(2), 0.0),
		"tabelas onda 30 por match, valores iguais")
	ok(Otimizacao.intervalos_evitados30_static >= iv0 + 6,
		"tabelas sem alocar Array por chamada")

	print("QA SISTEMAS30: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
