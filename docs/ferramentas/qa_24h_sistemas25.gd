extends Node
## QA Onda 25 (24h) — integracao onda 24: props da casa 24
## (mobile conchas sala, panelas cozinha, toalhas
## banheiro, varal fotos, jardinagem varanda, painel
## ferramentas garagem, guarda-chuveiro hall)
## ligados pelo
## diretor com animacoes orfas do catalogo, som ambiente
## por proximidade, som no contato e guardas
## camera/hud/visual/otimizacao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas25.tscn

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
		"qa_24h_sistemas25")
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
		["instrumento", 25, "abrir_tranca_janela"],
		["instrumento", 26, "apagar_luz_quintal"],
		["instrumento", 27, "descruzar_pernas"],
		["instrumento", 28, "desenrolar_manga"],
		["xicara", 29, "sentar_cadeira_cozinha"],
		["xicara", 30, "levantar_cadeira_cozinha"],
		["xicara", 31, "empurrar_cadeira_mesa"],
		["xicara", 32, "pousar_sacola_mercado"],
		["janela", 37, "abrir_torneira_jardim_frente"],
		["janela", 38, "fechar_torneira_jardim_frente"],
		["janela", 39, "encher_regador_torneira_frente"],
		["janela", 40, "regar_horta"],
		["caderno", 31, "seguir_rota_mapa_estudo"],
		["caderno", 32, "subir_escada_pesado"],
		["caderno", 33, "descer_escada_lado"],
		["caderno", 34, "levantar_degrau"],
		["mural", 28, "esfregar_chao"],
		["mural", 29, "borrifar_agua_camisa_tabua"],
		["mural", 30, "por_roupa_maquina_lavar"],
		["mural", 31, "por_sabao_maquina_lavar"],
		["bancada", 54, "ajustar_espelho_carro"],
		["bancada", 55, "olhar_retrovisor"],
		["bancada", 56, "segurar_volante"],
		["bancada", 57, "girar_chave_ignicao"],
		["caixinha", 37, "cobrir_outro_cobertor"],
		["caixinha", 38, "sentar_degrau"],
		["caixinha", 39, "descer_escada_garagem_apoiado"],
		["caixinha", 40, "despejar_po_lixo_garagem"],
		["foto", 32, "recolher_toalha_varal"],
		["foto", 33, "torcer_roupa_tanque"],
		["foto", 34, "fechar_tampa_maquina_lavar"],
		["foto", 35, "tirar_roupa_maquina_lavar"],
		["animal", 24, "podar_galho_arvore"],
		["animal", 25, "juntar_folhas"],
		["animal", 26, "despejar_folhas_saco"],
		["animal", 27, "empurrar_bicicleta"],
		["relogio", 28, "abrir_guarda_chuva"],
		["relogio", 29, "fechar_guarda_chuva"],
		["relogio", 30, "buzinar_volante_garagem"],
		["relogio", 31, "trocar_marcha"],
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
	gp.set("_inspecao_tipo", "animal")
	_livre(corpo)
	gp.call("_animacao", "marley", "podar_galho_arvore")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para podar_galho_arvore")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: mobile sala/panelas sintetizam ---
	var psul: AudioStreamWAV = Audio.mobile_conchas_sala(0)
	ok(psul != null and psul.data.size() > 1000,
		"mobile_conchas_sala sintetiza")
	ok(Audio.mobile_conchas_sala(0) == psul,
		"mobile_conchas_sala cacheia a variacao")
	var chav: AudioStreamWAV = Audio.panelas_suspensas(1)
	ok(chav != null and chav.data.size() > 1000,
		"panelas_suspensas sintetiza")
	ok(Audio.panelas_suspensas(1) == chav,
		"panelas_suspensas cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui mobile/panelas")

	# --- Som no contato ---
	for anim_som: String in ["sentar_cadeira_cozinha",
			"abrir_guarda_chuva",
			"regar_horta",
			"girar_chave_ignicao"]:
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

	# --- Ambiente casa 24: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	for timer_amb: String in ["_celular_ambiente_t",
			"_conchas_t", "_pendulo_t", "_chaves_t",
			"_vinil_t", "_catavento_t", "_bandeirinhas_t",
			"_torneira_t", "_samambaia_t", "_correio_t",
			"_pendulo_sul_t", "_chaveiro_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var ps0: int = int(gp.get("_mobile_sala_ouvido25"))
	marley.global_position = Vector3(-4.2, 1.2, -8.6)
	gp.set("_mobile_sala_t", 0.0)
	gp.set("_panelas_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_sala_ouvido25")) == ps0 + 1,
		"mobile de conchas roca perto da janela da sala")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_mobile_sala_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_mobile_sala_ouvido25")) == ps0 + 1,
		"mobile nao toca longe da sala")
	var ch0: int = int(gp.get("_panelas_ouvidas25"))
	marley.global_position = Vector3(3.1, 1.2, -12.2)
	gp.set("_mobile_sala_t", 999.0)
	gp.set("_panelas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_panelas_ouvidas25")) == ch0 + 1,
		"panelas tilintam perto da mesa da cozinha")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_panelas_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_panelas_ouvidas25")) == ch0 + 1,
		"panelas nao tocam longe da cozinha")
	gp.set("_explorando_casa", false)

	# --- Camera: cine/insp/respiro assentados ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas25"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas25")) > ev0,
			"cine/insp assentados evitam move_toward (ev=%d)"
				% int(rig.get("escritas_evitadas25")))
		rig.set_process(false)

	# --- HUD: interagir/pulso assentados ---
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
		hud.set("_montada", true)
		var hv0: int = int(hud.get("escritas_evitadas25"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas25")) > hv0,
			"interagir/pulso assentados (ev=%d)"
				% int(hud.get("escritas_evitadas25")))
		hud.set_process(false)

	# --- Visual: mistura em rascunho reutilizado ---
	var env24 := Environment.new()
	var ceu24 := ProceduralSkyMaterial.new()
	Visual.aplicar_transicao_atmosfera(env24, ceu24,
		"antes", "depois", 0.0, 1)
	var exp_antes: float = env24.tonemap_exposure
	Visual.aplicar_atmosfera(env24, ceu24, "antes", 1)
	ok(is_equal_approx(exp_antes, env24.tonemap_exposure),
		"transicao t=0 aplica perfil antes direto")
	Visual.aplicar_transicao_atmosfera(env24, ceu24,
		"antes", "depois", 0.5, 1)
	ok(env24.tonemap_exposure > 0.0,
		"transicao t=0.5 mistura perfis leitura")
	var rascunho: Dictionary = {"lixo": 1}
	var mistura25: Dictionary = Visual.misturar_perfis_em(
		rascunho, Visual.perfil_atmosfera_leitura("antes", 1),
		Visual.perfil_atmosfera_leitura("depois", 1), 0.5)
	ok(mistura25 == rascunho and not rascunho.has("lixo")
			and rascunho.has("exposicao"),
		"mistura escreve no rascunho limpo do chamador")
	var copia25: Dictionary = Visual.misturar_perfis(
		Visual.perfil_atmosfera_leitura("antes", 1),
		Visual.perfil_atmosfera_leitura("depois", 1), 0.5)
	copia25["exposicao"] = -99.0
	ok(float(rascunho["exposicao"]) > 0.0,
		"misturar_perfis segue copia propria")

	# --- Otimizacao: sem subida pendente nao acumula ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		var fila_qa: Array = otim.get("_fila_preaquecimento")
		fila_qa.clear()  # Array[Dictionary]: set([]) nao esvazia
		otim.set("_preaquecimento_pausado", false)
		otim.set("_nivel_pendente_auto", -1)
		var pv0: int = int(otim.get("nivel_evitados25"))
		otim.call("_process", 0.016)
		ok(int(otim.get("nivel_evitados25")) > pv0,
			"sem subida pendente nao acumula histerese")

	print("QA SISTEMAS25: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
