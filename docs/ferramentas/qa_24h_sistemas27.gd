extends Node
## QA Onda 27 (24h) — integracao onda 26: props da casa 26
## (prateleira quarto 2, trio de quadros do estar
## superior, mangueira/ferramentas do muro, prateleira
## de toalhas, pendente da sala, sino de vento da sacada,
## cesto de mantas) ligados pelo diretor: gestos nos
## ciclos tematicos, som no contato, ambiente por
## proximidade e guardas camera/hud/visual/otimizacao.
## Animacao 26 mexeu so em corpo_mint (rosto), sem
## animacao nova. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas27.tscn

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
		"qa_24h_sistemas27")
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

	# --- Giros novos casa 26 (append tematico) ---
	var no_fake := Node3D.new()
	add_child(no_fake)
	var giros_teste: Array = [
		["quadro", 14, "trocar_lampada"],
		["caderno", 35, "guardar_livro_estante"],
		["foto", 36, "secar_maos_toalha"],
		["caixinha", 41, "dobrar_cobertor"],
		["animal", 28, "enrolar_mangueira"],
		["animal", 29, "juntar_po_pa_lixo"],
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
	for loop27: String in ["dobrar_cobertor",
			"enrolar_mangueira"]:
		gp.set("_inspecao_tipo", "caixinha")
		_livre(corpo)
		gp.call("_animacao", "marley", loop27)
		gp.call("_encerrar_inspecao", true)
		ok(bool(corpo.get("_anim_saindo")),
			"encerrar inspecao para %s" % loop27)
	_livre(corpo)
	gp.set("_rota_timers", [])
	no_fake.queue_free()

	# --- Audio novo casa 26: sintetiza e cacheia ---
	var sino: AudioStreamWAV = Audio.sino_vento_sacada(0)
	ok(sino != null and sino.data.size() > 1000,
		"sino_vento_sacada sintetiza")
	ok(Audio.sino_vento_sacada(0) == sino,
		"sino_vento_sacada cacheia a variacao")
	var pend: AudioStreamWAV = Audio.pendente_mesinha_sala(1)
	ok(pend != null and pend.data.size() > 1000,
		"pendente_mesinha_sala sintetiza")
	ok(Audio.pendente_mesinha_sala(1) == pend,
		"pendente_mesinha_sala cacheia a variacao")
	var ferr: AudioStreamWAV = \
		Audio.ferramentas_muro_quintal(2)
	ok(ferr != null and ferr.data.size() > 1000,
		"ferramentas_muro_quintal sintetiza")
	ok(Audio.ferramentas_muro_quintal(2) == ferr,
		"ferramentas_muro_quintal cacheia a variacao")
	var fras: AudioStreamWAV = \
		Audio.frascos_prateleira_toalha(0)
	ok(fras != null and fras.data.size() > 1000,
		"frascos_prateleira_toalha sintetiza")
	ok(Audio.frascos_prateleira_toalha(0) == fras,
		"frascos_prateleira_toalha cacheia a variacao")
	ok(Audio.preaquecer_casa_noite() > 0,
		"preaquecer casa noite inclui casa 26")

	# --- Som no contato ---
	for anim_som: String in ["trocar_lampada",
			"guardar_livro_estante", "secar_maos_toalha",
			"dobrar_cobertor", "enrolar_mangueira",
			"juntar_po_pa_lixo"]:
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

	# --- Ambiente casa 26: perto ouve, longe nao ---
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
			"_planta_pendente_t", "_latas_garagem_t"]:
		gp.set(timer_amb, 999.0)
	gp.set("_exploracao_parado_t", 0.0)
	marley.velocity = Vector3.ZERO
	# Sino de vento (sacada).
	var s0: int = int(gp.get("_sino_vento_ouvido27"))
	marley.global_position = Vector3(1.95, 3.4, -7.4)
	gp.set("_sino_vento_t", 0.0)
	gp.set("_pendente_sala_t", 999.0)
	gp.set("_ferramentas_muro_t", 999.0)
	gp.set("_frascos_toalha_t", 999.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_sino_vento_ouvido27")) == s0 + 1,
		"sino tilinta perto da grade da sacada")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_sino_vento_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_sino_vento_ouvido27")) == s0 + 1,
		"sino nao toca longe da sacada")
	# Pendente da mesinha (sala).
	var pd0: int = int(gp.get("_pendente_sala_ouvido27"))
	marley.global_position = Vector3(0.9, 1.2, -9.8)
	gp.set("_sino_vento_t", 999.0)
	gp.set("_pendente_sala_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendente_sala_ouvido27")) == pd0 + 1,
		"pendente soa perto da mesinha da sala")
	marley.global_position = Vector3(-4.0, 0.0, -14.0)
	gp.set("_pendente_sala_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_pendente_sala_ouvido27")) == pd0 + 1,
		"pendente nao toca longe da sala")
	# Ferramentas do muro (quintal).
	var f0: int = int(gp.get("_ferramentas_muro_ouvidas27"))
	marley.global_position = Vector3(-4.4, 0.6, -3.55)
	gp.set("_pendente_sala_t", 999.0)
	gp.set("_ferramentas_muro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_ferramentas_muro_ouvidas27")) == f0 + 1,
		"ferramentas tilintam perto do muro")
	marley.global_position = Vector3(4.0, 0.0, -14.0)
	gp.set("_ferramentas_muro_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_ferramentas_muro_ouvidas27")) == f0 + 1,
		"ferramentas nao tocam longe do quintal")
	# Frascos da prateleira de toalhas (banheiro).
	var fr0: int = int(gp.get("_frascos_toalha_ouvidos27"))
	marley.global_position = Vector3(0.68, 1.2, -16.3)
	gp.set("_ferramentas_muro_t", 999.0)
	gp.set("_frascos_toalha_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_frascos_toalha_ouvidos27")) == fr0 + 1,
		"frascos tilintam perto da prateleira")
	marley.global_position = Vector3(-4.0, 0.0, -6.0)
	gp.set("_frascos_toalha_t", 0.0)
	gp.call("_processar_exploracao", 0.1)
	ok(int(gp.get("_frascos_toalha_ouvidos27")) == fr0 + 1,
		"frascos nao tocam longe do banheiro")
	gp.set("_explorando_casa", false)

	# --- Camera: pitch teto/piso assentado usa cache ---
	var rig: Node = gp.get("_rig")
	ok(rig != null, "rig de camera presente")
	if rig != null:
		rig.set("_teto_y", rig.global_position.y + 2.0)
		rig.set("_piso_y", rig.global_position.y - 2.0)
		rig.set("_transicao_andar", false)
		rig.set_process(true)
		for i_f: int in 30:
			await get_tree().process_frame
		var ev0: int = int(rig.get("escritas_evitadas27"))
		for i_f2: int in 5:
			await get_tree().process_frame
		ok(int(rig.get("escritas_evitadas27")) > ev0,
			"pitch teto/piso assentado sem asin (ev=%d)"
				% int(rig.get("escritas_evitadas27")))
		rig.set_process(false)

	# --- HUD: largura das barras assentada usa cache ---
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
		hud.set("_status_pulso", 0.0)
		hud.set("_status_alfa", 0.0)
		var fundo_s: Node = hud.get("_barra_saude_fundo")
		var fundo_c: Node = hud.get("_barra_contam_fundo")
		if fundo_s != null:
			fundo_s.visible = true
		if fundo_c != null:
			fundo_c.visible = true
		hud.set("_montada", true)
		hud.call("_process", 0.016)
		var hv0: int = int(hud.get("escritas_evitadas27"))
		hud.call("_process", 0.016)
		hud.call("_process", 0.016)
		ok(int(hud.get("escritas_evitadas27")) > hv0,
			"largura barras assentada sem conta (ev=%d)"
				% int(hud.get("escritas_evitadas27")))
		hud.set_process(false)

	# --- Visual: slot de comodo + limpar solta ---
	var leit0: int = Visual.leituras_evitadas27
	var perfil_q: Dictionary = \
		Visual.perfil_comodo_leitura("quarto", 1)
	Visual.perfil_comodo_leitura("quarto", 1)
	Visual.perfil_comodo_leitura("quarto", 1)
	ok(Visual.leituras_evitadas27 > leit0
			and perfil_q.has("exposicao"),
		"slot de comodo acerta pedido repetido")
	Visual.limpar_cache()
	var leit1: int = Visual.leituras_evitadas27
	var perfil_q2: Dictionary = \
		Visual.perfil_comodo_leitura("quarto", 1)
	ok(Visual.leituras_evitadas27 == leit1
			and perfil_q2.has("exposicao"),
		"limpar_cache solta slot e recria perfil")

	# --- Otimizacao: resto por subtracao, sem fmod ---
	var otim: Node = gp.get("_otim")
	ok(otim != null, "otimizacao presente")
	if otim != null:
		otim.set_process(false)
		otim.set("_iniciado", true)
		var fila_qa: Array = otim.get("_fila_preaquecimento")
		fila_qa.clear()
		otim.set("_preaquecimento_pausado", false)
		otim.set("_tempo_lod", 0.0)
		otim.set("_tempo_debug", 0.0)
		otim.set("_tempo_setor", 999.0)
		otim.set("_tempo_memoria", 4.99)
		var fm0: int = int(otim.get("fmod_evitados27"))
		otim.call("_process", 0.016)
		ok(int(otim.get("fmod_evitados27")) > fm0,
			"resto setor/memoria por subtracao")
		ok(float(otim.get("_tempo_memoria")) < 1.0,
			"timer memoria assentou apos tick")

	print("QA SISTEMAS27: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
