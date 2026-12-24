extends Node
## QA Onda 21 (24h) — integracao onda 20: props da casa 20
## (quadro do farol, bau de cobertores, papel-toalha,
## vinis/toca-discos, toalheiro, escada/baldes/vassoura,
## catavento) ligados pelo diretor com animacoes orfas do
## catalogo, som ambiente por proximidade, som no contato
## e guardas camera/hud/visual/otimizacao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas21.tscn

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
		"qa_24h_sistemas21")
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
		["instrumento", 11, "sentar_banco"],
		["instrumento", 12, "levantar_banco"],
		["janela", 22, "acenar_vizinho_rua"],
		["janela", 23, "acenar_rua"],
		["janela", 24, "chamar_vizinho_portao"],
		["mural", 16, "mexer_panela"],
		["mural", 17, "provar_comida"],
		["mural", 18, "escorrer_macarrao"],
		["mural", 19, "acender_fogao"],
		["bancada", 35, "varrer_garagem_vassoura"],
		["bancada", 36, "carregar_balde"],
		["bancada", 37, "despejar_balde"],
		["bancada", 38, "juntar_po_pa_lixo"],
		["bancada", 39, "subir_escada"],
		["bancada", 40, "descer_escada"],
		["caixinha", 21, "por_cobertor_cama"],
		["caixinha", 22, "dobrar_roupa"],
		["caixinha", 23, "sacudir_travesseiro_cama"],
		["caixinha", 24, "puxar_lencol"],
		["foto", 16, "pendurar_toalha_banheiro"],
		["foto", 17, "secar_rosto_toalha_banheiro"],
		["foto", 18, "enxugar_cabelo_toalha"],
		["foto", 19, "lavar_maos"],
		["quadro", 4, "examinar_quadro"],
		["quadro", 5, "pendurar_quadro"],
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
	gp.call("_animacao", "marley", "varrer_garagem_vassoura")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para varrer_garagem_vassoura")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: vinil/catavento sintetizam e cacheiam ---
	var vinil: AudioStreamWAV = Audio.vinil_estalido(0)
	ok(vinil != null and vinil.data.size() > 1000,
		"vinil_estalido sintetiza")
	ok(Audio.vinil_estalido(0) == vinil,
		"vinil_estalido cacheia a variacao")
	var catavento: AudioStreamWAV = Audio.catavento_giro(1)
	ok(catavento != null and catavento.data.size() > 1000,
		"catavento_giro sintetiza")
	ok(Audio.catavento_giro(1) == catavento,
		"catavento_giro cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui vinil/catavento")

	# --- Som no contato: quadro/panela/toalha/vassoura ---
	for anim_som: String in ["pendurar_quadro",
			"mexer_panela", "pendurar_toalha_banheiro",
			"varrer_garagem_vassoura"]:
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

	# --- Ambiente casa 20: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	gp.set("_celular_ambiente_t", 999.0)
	gp.set("_conchas_t", 999.0)
	gp.set("_pendulo_t", 999.0)
	gp.set("_chaves_t", 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var vin0: int = int(gp.get("_vinil_ouvidos21"))
	marley.global_position = Vector3(-4.2, 0.0, -10.6)
	gp.set("_vinil_t", 0.0)
	gp.set("_catavento_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_vinil_ouvidos21")) == vin0 + 1,
		"vinil estala perto da prateleira da sala")
	marley.global_position = Vector3(3.0, 0.0, -13.0)
	gp.set("_vinil_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_vinil_ouvidos21")) == vin0 + 1,
		"vinil nao toca longe da sala")
	var cat0: int = int(gp.get("_catavento_ouvidos21"))
	marley.global_position = Vector3(1.8, 3.2, -6.4)
	gp.set("_vinil_t", 999.0)
	gp.set("_catavento_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_catavento_ouvidos21")) == cat0 + 1,
		"catavento gira perto da sacada")
	marley.global_position = Vector3(-4.0, 0.0, -12.0)
	gp.set("_catavento_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_catavento_ouvidos21")) == cat0 + 1,
		"catavento nao toca longe da sacada")
	gp.set("_explorando_casa", false)

	# --- Camera: lead assentado zero nao paga lerp ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas21"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas21")) > ev0,
			"lead assentado evita lerp (ev=%d)"
				% int(rig.get("escritas_evitadas21")))
		rig.set_process(false)

	# --- HUD: objetivo/status assentados nao alocam cor ---
	var hud: Node = gp.get("_hud")
	ok(hud != null, "hud presente")
	if hud != null:
		hud.set("_objetivo_texto", "")
		hud.set("_objetivo_alfa", 0.0)
		hud.set("_objetivo_pulso", 0.0)
		hud.set("_status_alfa", 0.0)
		hud.set("_status_pulso", 0.0)
		hud.set("_ferimento", "inteiro")
		hud.set("_contam_faixa", "limpo")
		hud.set("_arma", "")
		var painel_obj: Node = hud.get("_objetivo_painel")
		if painel_obj != null:
			painel_obj.modulate.a = 0.0
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas21"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas21")) > hv0,
			"objetivo/status assentados nao alocam (ev=%d)"
				% int(hud.get("escritas_evitadas21")))
		hud.set_process(false)

	# --- Visual: luz fraca assenta na base sem sin ---
	var luz: OmniLight3D = Visual.luz_pratica(self,
		Vector3.ZERO, Color(1, 0.8, 0.55), 0.01, 5.0)
	luz.light_energy = 0.5
	var escritas: int = Visual.atualizar_luzes_praticas(
		[luz], 3.7)
	ok(escritas == 1
		and is_equal_approx(luz.light_energy, 0.01),
		"luz fraca assenta exata na base (e=%.4f)"
			% luz.light_energy)
	var escritas2: int = Visual.atualizar_luzes_praticas(
		[luz], 9.1)
	ok(escritas2 == 0
		and is_equal_approx(luz.light_energy, 0.01),
		"luz fraca assentada nao reescreve")
	luz.queue_free()

	# --- Otimizacao: debug escondido nao acumula ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_tempo_debug", 0.4)
		var dv0: int = int(otim.get("debug_evitados21"))
		otim.call("_process", 0.016)
		ok(int(otim.get("debug_evitados21")) > dv0
			and float(otim.get("_tempo_debug")) == 0.0,
			"debug escondido nao acumula timer")

	print("QA SISTEMAS21: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
