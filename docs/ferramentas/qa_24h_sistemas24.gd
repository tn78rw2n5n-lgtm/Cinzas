extends Node
## QA Onda 24 (24h) — integracao onda 23: props da casa 23
## (pendulo sul, banco varanda, skate/bola/tenis,
## prateleira garagem, cadeira roupa, temperos, chaveiro)
## ligados pelo
## diretor com animacoes orfas do catalogo, som ambiente
## por proximidade, som no contato e guardas
## camera/hud/visual/otimizacao.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas24.tscn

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
		"qa_24h_sistemas24")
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
		["instrumento", 21, "sentar_banco_quintal"],
		["instrumento", 22, "levantar_banco_quintal"],
		["instrumento", 23, "encostar_parede"],
		["instrumento", 24, "sair_parede"],
		["xicara", 25, "por_leite_geladeira"],
		["xicara", 26, "beber_garrafa"],
		["xicara", 27, "comer_lata"],
		["xicara", 28, "puxar_cadeira_mesa"],
		["janela", 33, "pendurar_rede_varanda"],
		["janela", 34, "desamarrar_rede_varanda"],
		["janela", 35, "ligar_ventilador_teto"],
		["janela", 36, "desligar_ventilador_teto"],
		["caderno", 27, "abrir_gaveta"],
		["caderno", 28, "fechar_gaveta"],
		["caderno", 29, "colocar_mochila_chao"],
		["caderno", 30, "tirar_mochila_cabide_quarto"],
		["mural", 24, "acender_vela"],
		["mural", 25, "apagar_vela_sopro"],
		["mural", 26, "escutar_porta"],
		["mural", 27, "bater_porta"],
		["bancada", 50, "acender_luz_garagem"],
		["bancada", 51, "apagar_luz_garagem"],
		["bancada", 52, "encher_pneu_bicicleta"],
		["bancada", 53, "girar_roda_bicicleta"],
		["caixinha", 33, "fechar_gaveta_criado_mudo"],
		["caixinha", 34, "sentar_cama_beira"],
		["caixinha", 35, "levantar_cama_beira"],
		["caixinha", 36, "rolar_cama"],
		["foto", 28, "acender_luz_banheiro"],
		["foto", 29, "apagar_luz_banheiro"],
		["foto", 30, "abrir_torneira_tanque"],
		["foto", 31, "fechar_torneira_tanque"],
		["animal", 20, "por_racao_cachorro"],
		["animal", 21, "trocar_agua_cachorro"],
		["animal", 22, "por_milho_galinha"],
		["animal", 23, "colher_limao_pe"],
		["relogio", 24, "empurrar_porta_pesada"],
		["relogio", 25, "atender_celular"],
		["relogio", 26, "guardar_celular"],
		["relogio", 27, "tirar_celular_tomada"],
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
	gp.call("_animacao", "marley", "por_racao_cachorro")
	gp.call("_encerrar_inspecao", true)
	ok(bool(corpo.get("_anim_saindo")),
		"encerrar inspecao para por_racao_cachorro")
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo: pendulo sul/chaveiro sintetizam ---
	var psul: AudioStreamWAV = Audio.pendulo_parede_sul(0)
	ok(psul != null and psul.data.size() > 1000,
		"pendulo_parede_sul sintetiza")
	ok(Audio.pendulo_parede_sul(0) == psul,
		"pendulo_parede_sul cacheia a variacao")
	var chav: AudioStreamWAV = Audio.chaveiro_hall(1)
	ok(chav != null and chav.data.size() > 1000,
		"chaveiro_hall sintetiza")
	ok(Audio.chaveiro_hall(1) == chav,
		"chaveiro_hall cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui pendulo/chaveiro")

	# --- Som no contato ---
	for anim_som: String in ["sentar_banco_quintal",
			"por_leite_geladeira",
			"encher_pneu_bicicleta",
			"fechar_gaveta_criado_mudo"]:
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

	# --- Ambiente casa 23: perto ouve, longe nao ---
	gp.set("_explorando_casa", true)
	gp.set("_pos_janta", false)
	gp.set("_inspecao_fase", "")
	gp.set("_cafe_fase", "")
	for timer_amb: String in ["_celular_ambiente_t",
			"_conchas_t", "_pendulo_t", "_chaves_t",
			"_vinil_t", "_catavento_t", "_bandeirinhas_t",
			"_torneira_t", "_samambaia_t", "_correio_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	var ps0: int = int(gp.get("_pendulo_sul_ouvido24"))
	marley.global_position = Vector3(2.2, 1.2, -9.6)
	gp.set("_pendulo_sul_t", 0.0)
	gp.set("_chaveiro_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendulo_sul_ouvido24")) == ps0 + 1,
		"pendulo sul tic-taca perto do aparador")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_pendulo_sul_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendulo_sul_ouvido24")) == ps0 + 1,
		"pendulo sul nao toca longe da sala")
	var ch0: int = int(gp.get("_chaveiro_ouvido24"))
	marley.global_position = Vector3(3.6, 0.2, -8.2)
	gp.set("_pendulo_sul_t", 999.0)
	gp.set("_chaveiro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_chaveiro_ouvido24")) == ch0 + 1,
		"chaveiro tilinta perto do hall")
	marley.global_position = Vector3(-4.0, 0.0, -12.0)
	gp.set("_chaveiro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_chaveiro_ouvido24")) == ch0 + 1,
		"chaveiro nao toca longe do hall")
	gp.set("_explorando_casa", false)

	# --- Camera: janela/segura assentados ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas24"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas24")) > ev0,
			"cine/comprimento assentados evitam soma/exp (ev=%d)"
				% int(rig.get("escritas_evitadas24")))
		rig.set_process(false)

	# --- HUD: inspecao/barras assentados ---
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
		var hv0: int = int(hud.get("escritas_evitadas24"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas24")) > hv0,
			"examinar/objetivo/legenda assentados (ev=%d)"
				% int(hud.get("escritas_evitadas24")))
		hud.set_process(false)

	# --- Visual: perfil leitura sem duplicate ---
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
	ok(Visual.perfil_atmosfera_leitura("antes", 1) \
			== Visual.perfil_atmosfera_leitura("antes", 1),
		"perfil leitura e o mesmo objeto cacheado")

	# --- Otimizacao: fila vazia nao le monitor ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		var fila_qa: Array = otim.get("_fila_preaquecimento")
		fila_qa.clear()  # Array[Dictionary]: set([]) nao esvazia
		otim.set("_preaquecimento_pausado", false)
		var pv0: int = int(otim.get(
			"preaquecimento_evitados24"))
		otim.call("_process", 0.016)
		ok(int(otim.get("preaquecimento_evitados24")) > pv0,
			"fila vazia nao le monitor de processo")

	print("QA SISTEMAS24: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
