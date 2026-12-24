extends Node
## QA Onda 22 (24h) — integracao onda 21: props da casa 21
## (aparador, canecas, trofeus, penteadeira, roupao,
## mangueira, bandeirinhas) ligados pelo diretor com
## animacoes orfas do catalogo, som ambiente por
## proximidade, som no contato e guardas
## camera/hud/visual/otimizacao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas22.tscn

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
		"qa_24h_sistemas22")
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
		["instrumento", 13, "sentar_poltrona"],
		["instrumento", 14, "levantar_poltrona"],
		["instrumento", 15, "ajustar_antena_tv"],
		["instrumento", 16, "pegar_almofada_chao"],
		["xicara", 17, "guardar_copo_armario"],
		["xicara", 18, "por_jarra_mesa"],
		["xicara", 19, "abrir_forno"],
		["xicara", 20, "fechar_forno"],
		["janela", 25, "pendurar_camisa_varal"],
		["janela", 26, "recolher_camisa_varal"],
		["janela", 27, "sacudir_roupa_varal"],
		["janela", 28, "pendurar_toalha_varal"],
		["caderno", 19, "abrir_caderno_estudo"],
		["caderno", 20, "sublinhar_caderno_estudo"],
		["caderno", 21, "apontar_lapis_caderno"],
		["caderno", 22, "guardar_lapis_estojo"],
		["bancada", 41, "guardar_mangueira_suporte"],
		["bancada", 42, "abrir_torneira_quintal"],
		["bancada", 43, "fechar_torneira_quintal"],
		["bancada", 44, "limpar_parabrisa_carro"],
		["bancada", 45, "passar_cera_carro_pano"],
		["caixinha", 25, "ajeitar_gola_espelho"],
		["caixinha", 26, "aplicar_pomada"],
		["caixinha", 27, "pegar_oculos_criado_mudo"],
		["caixinha", 28, "abrir_gaveta_criado_mudo"],
		["foto", 20, "abrir_chuveiro"],
		["foto", 21, "fechar_chuveiro"],
		["foto", 22, "lavar_cabelo"],
		["foto", 23, "secar_maos"],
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
	gp.set("_inspecao_tipo", "bancada")
	_livre(corpo)
	gp.call("_animacao", "marley", "guardar_mangueira_suporte")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para guardar_mangueira_suporte")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: bandeirinhas/torneira sintetizam ---
	var band: AudioStreamWAV = Audio.bandeirinhas_vento(0)
	ok(band != null and band.data.size() > 1000,
		"bandeirinhas_vento sintetiza")
	ok(Audio.bandeirinhas_vento(0) == band,
		"bandeirinhas_vento cacheia a variacao")
	var torn: AudioStreamWAV = Audio.torneira_pingo(1)
	ok(torn != null and torn.data.size() > 1000,
		"torneira_pingo sintetiza")
	ok(Audio.torneira_pingo(1) == torn,
		"torneira_pingo cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui bandeirinhas/torneira")

	# --- Som no contato ---
	for anim_som: String in ["guardar_mangueira_suporte",
			"guardar_copo_armario", "ajustar_antena_tv",
			"pendurar_camisa_varal"]:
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

	# --- Ambiente casa 21: perto ouve, longe nao ---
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
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var band0: int = int(gp.get("_bandeirinhas_ouvidas22"))
	marley.global_position = Vector3(0.4, 3.2, -6.4)
	gp.set("_bandeirinhas_t", 0.0)
	gp.set("_torneira_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_bandeirinhas_ouvidas22")) == band0 + 1,
		"bandeirinhas tremulam perto da sacada")
	marley.global_position = Vector3(-4.0, 0.0, -12.0)
	gp.set("_bandeirinhas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_bandeirinhas_ouvidas22")) == band0 + 1,
		"bandeirinhas nao tocam longe da sacada")
	var torn0: int = int(gp.get("_torneira_ouvida22"))
	marley.global_position = Vector3(4.2, 0.0, -15.6)
	gp.set("_bandeirinhas_t", 999.0)
	gp.set("_torneira_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_torneira_ouvida22")) == torn0 + 1,
		"torneira pinga perto da mangueira da garagem")
	marley.global_position = Vector3(-4.0, 0.0, -10.0)
	gp.set("_torneira_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_torneira_ouvida22")) == torn0 + 1,
		"torneira nao toca longe da garagem")
	gp.set("_explorando_casa", false)

	# --- Camera: altura/cine/foco assentados ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas22"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas22")) > ev0,
			"altura/cine/foco assentados evitam move_toward (ev=%d)"
				% int(rig.get("escritas_evitadas22")))
		rig.set_process(false)

	# --- HUD: examinar/legenda/interagir assentados ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_examinar_texto", "")
		hud.set("_examinar_alfa", 0.0)
		hud.set("_legenda_alfa", 0.0)
		hud.set("_legenda_alvo", 0.0)
		hud.set("_interagir_alfa", 0.0)
		var ex_no: Node = hud.get("_examinar")
		if ex_no != null:
			ex_no.modulate.a = 0.0
		var leg_no: Node = hud.get("_legenda_painel")
		if leg_no != null:
			leg_no.visible = false
		var btn_no: Node = hud.get("_botao_interagir")
		if btn_no != null:
			btn_no.visible = false
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas22"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas22")) > hv0,
			"examinar/legenda/interagir assentados nao alocam (ev=%d)"
				% int(hud.get("escritas_evitadas22")))
		hud.set_process(false)

	# --- Visual: luz sem fase respira sem erro ---
	var luz: OmniLight3D = Visual.luz_pratica(self,
		Vector3.ZERO, Color(1, 0.8, 0.55), 0.9, 5.0)
	luz.remove_meta("fase_respiro")
	luz.light_energy = 0.5
	var escritas: int = Visual.atualizar_luzes_praticas(
		[luz], 0.0)
	ok(escritas == 1
		and is_equal_approx(luz.light_energy, 0.9),
		"luz sem fase assenta na base em t=0 (e=%.4f)"
			% luz.light_energy)
	luz.queue_free()

	# --- Otimizacao: LOD sem personagens nao acumula ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		var personagens0: Array = otim.get("_personagens")
		var copia_personagens: Array = personagens0.duplicate()
		personagens0.clear()
		otim.set("_tempo_lod", 0.4)
		var lv0: int = int(otim.get("lod_evitados22"))
		otim.call("_process", 0.016)
		ok(int(otim.get("lod_evitados22")) > lv0
			and float(otim.get("_tempo_lod")) == 0.0,
			"LOD sem personagens nao acumula timer")
		personagens0.assign(copia_personagens)

	print("QA SISTEMAS22: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
