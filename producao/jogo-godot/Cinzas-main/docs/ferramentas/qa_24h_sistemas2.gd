extends Node
## QA Onda 2 (24h) — cutscenes/voz/perf: defeitos que a onda 1
## nao cobria (trilha do cafe sobrescrita/completa fria, peca
## atras no giro 180, limites da escada congelados, rubrica de
## emocao removida antes da inferencia, legenda radio/TV, pitch
## alvo comido pelo teto, varredura empurrando pra parede) +
## medicoes por nivel. HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas2.tscn

const Audio := preload("res://scripts/audio_sintetico.gd")
const Visual := preload("res://scripts/visual.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func _ready() -> void:
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas2")
	# --- Trilha async: chamar nao pode travar a main thread ---
	var t0: int = Time.get_ticks_msec()
	var chamou: bool = false
	var script_audio: GDScript = Audio
	for metodo: Dictionary in script_audio.get_script_method_list():
		if String(metodo.get("name", "")) == "preaquecer_trilha_async":
			chamou = bool(Callable(script_audio,
				"preaquecer_trilha_async").call())
	var ms_chamada: int = Time.get_ticks_msec() - t0
	ok(chamou, "trilha: preaquecer_trilha_async existe e agenda")
	ok(ms_chamada < 250,
		"trilha: chamada nao bloqueia (%d ms)" % ms_chamada)
	var espera: float = 0.0
	while not Audio.trilha_pronta() and espera < 25.0:
		await get_tree().create_timer(0.1).timeout
		espera += 0.1
	ok(Audio.trilha_pronta(),
		"trilha: camadas prontas via async (%.1fs)" % espera)
	if Audio.trilha_pronta():
		var v: AudioStreamWAV = Audio.trilha_noite_cafe("violao")
		ok(v != null and v.loop_mode != AudioStreamWAV.LOOP_DISABLED
			and v.data.size() > 100000,
			"trilha: violao loop com PCM (%d bytes)"
			% (v.data.size() if v != null else 0))

	# --- Voz: emocao por rubrica/palavra/negacao/falante ---
	ok(Audio.emocao_inferida("MARLEY: [ri] Que bom te ver.")
		in ["rindo", "alegria"],
		"voz: rubrica [ri] vira rindo/alegria (%s)"
		% Audio.emocao_inferida("MARLEY: [ri] Que bom te ver."))
	ok(Audio.emocao_inferida("MARLEY: [sussurra] Vem ca.")
		== "sussurro", "voz: rubrica [sussurra] vira sussurro")
	ok(Audio.emocao_inferida("MARQUISE: [chora] Meu filho...")
		== "choro", "voz: rubrica [chora] vira choro")
	ok(Audio.emocao_inferida(
		"MARLEY: O corredor esta vazio e calmo.") == "neutro",
		"voz: 'corredor' nao e urgencia (fronteira de palavra)")
	ok(Audio.emocao_inferida("MARLEY: Nao sei, corre!") == "urgencia",
		"voz: negacao distante nao cancela 'corre'")
	ok(Audio.emocao_inferida("MARLEY: Nao corre, espera.")
		!= "urgencia", "voz: 'nao corre' nao e urgencia")
	ok(Audio.personagem_da_legenda(
		"MARLEY (sussurrando): Vem ca.") == "marley",
		"voz: falante com parenteses reconhecido")
	ok(Audio.emocao_inferida(
		"MARLEY (sussurrando): Vem ca.") == "sussurro",
		"voz: parenteses do falante dao a emocao")
	# Intensidade da escrita mesmo com emocao declarada.
	var calma: AudioStreamWAV = Audio.voz_fala("", "MARLEY: Vem ca.",
		1.6, "neutro", 1)
	var grito: AudioStreamWAV = Audio.voz_fala("",
		"MARLEY: VEM CA AGORA!!!", 1.6, "neutro", 1)
	ok(calma != null and grito != null and calma != grito,
		"voz: grito escrito difere da fala calma (intensidade)")
	# Medicao sintese por nivel (fala nova por nivel).
	for nivel: int in 3:
		var ti: int = Time.get_ticks_msec()
		var s: AudioStreamWAV = Audio.voz_fala("",
			"MARLEY: A casa esta quieta demais esta noite %d."
			% nivel, 3.4, "pensativo", nivel)
		print("  info voz nivel %d: %d ms, %d bytes"
			% [nivel, Time.get_ticks_msec() - ti,
			s.data.size() if s != null else 0])
		ok(s != null, "voz: sintese nivel %d ok" % nivel)

	# --- Visual/otimizacao por nivel ---
	var tabela: Array = Otimizacao.tabela_niveis()
	ok(tabela.size() == 3
		and int(tabela[0]["teto_luzes"]) < int(tabela[2]["teto_luzes"])
		and int(tabela[0]["orcamento_draw_calls"])
			< int(tabela[2]["orcamento_draw_calls"]),
		"perf: tabela Baixa<Alta em luzes/draw")
	Visual.aplicar_qualidade(2)
	var mat: StandardMaterial3D = Visual.material_superficie(
		"madeira", Color(0.5, 0.4, 0.3), 2.0)
	ok(mat.texture_filter
		== BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
		"visual: Alta com anisotropia")
	Visual.aplicar_qualidade(0)
	ok(mat.texture_filter
		== BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"visual: Baixa sem anisotropia (material vivo)")
	var conj_baixa: Dictionary = Visual.conjunto("madeira")
	var tex_baixa: Texture2D = conj_baixa["albedo"]
	ok(tex_baixa.get_width() <= 64,
		"visual: textura Baixa <=64px (%d)" % tex_baixa.get_width())
	Visual.aplicar_qualidade(1)
	# Otim: cutscene repetida com mesmo foco nao reavalia LOD.
	var otim: Node = Otimizacao.new()
	add_child(otim)
	var raiz_fake := Node3D.new()
	add_child(raiz_fake)
	otim.call("iniciar", raiz_fake)
	var foco := Node3D.new()
	add_child(foco)
	otim.call("definir_cutscene", true, foco)
	var m1: Dictionary = otim.call("metricas")
	otim.call("definir_cutscene", true, foco)
	otim.call("definir_cutscene", true, foco)
	var m2: Dictionary = otim.call("metricas")
	ok(m1.has("avaliacoes_lod")
		and int(m2.get("avaliacoes_lod", -1))
			== int(m1.get("avaliacoes_lod", -2)),
		"perf: cutscene mesmo foco nao reavalia LOD (%s->%s)"
		% [str(m1.get("avaliacoes_lod")), str(m2.get("avaliacoes_lod"))])
	otim.call("definir_cutscene", false)

	# --- Gameplay real: exploracao/inspecao/cafe/escada/fade ---
	Engine.time_scale = 10.0
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var rig: Node = gp.get("_rig")
	rig.set_process(false)
	var hud: Node = gp.get("_hud")
	var marley: Node3D = gp.get("_marley")
	# Legenda radio/TV/Kaique com nome destacado.
	hud.call("mostrar_legenda", "[rádio] AMARIC: Estou na Barra...")
	var txt_leg: String = String((hud.get("_legenda") as RichTextLabel).text)
	ok("ffb37a" in txt_leg and "AMARIC" in txt_leg,
		"hud: legenda de radio destaca falante")
	hud.call("mostrar_legenda", "JORNALISTA (TV): Boa noite.")
	txt_leg = String((hud.get("_legenda") as RichTextLabel).text)
	ok("[color=" in txt_leg and "JORNALISTA" in txt_leg,
		"hud: legenda TV destaca falante")
	hud.call("mostrar_legenda", "KAIQUE: Marley, sou eu.")
	txt_leg = String((hud.get("_legenda") as RichTextLabel).text)
	ok("8ad8ff" in txt_leg, "hud: KAIQUE usa cor do Kaick")
	hud.call("mostrar_legenda", "")

	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")), "fluxo: exploracao abriu")
	marley.set_physics_process(false)

	# Fade com ease: primeiro passo menor que o linear.
	gp.set("_fade_atual", 0.0)
	gp.set("_fade_alvo", 1.0)
	gp.set("_fade_vel", 1.0)
	gp.call("_process", 0.1)
	var fade1: float = float(gp.get("_fade_atual"))
	ok(fade1 > 0.0 and fade1 < 0.09,
		"fade: entrada suave, nao linear (%.3f em 0,1s)" % fade1)
	for i: int in 14:
		gp.call("_process", 0.1)
	ok(float(gp.get("_fade_atual")) > 0.99,
		"fade: assenta no alvo (%.3f)" % float(gp.get("_fade_atual")))
	gp.set("_fade_alvo", 0.0)
	for i: int in 14:
		gp.call("_process", 0.1)

	# Escada: limites acompanham a subida (nao congelam na entrada).
	marley.global_position = Vector3(0.0, 1.2, -10.0)
	gp.call("_atualizar_andar_casa", true)
	var teto1: float = float(rig.get("_limite_teto_alvo"))
	marley.global_position = Vector3(0.0, 2.4, -10.0)
	gp.call("_atualizar_andar_casa")
	var teto2: float = float(rig.get("_limite_teto_alvo"))
	ok(teto2 > teto1 + 0.8,
		"escada: teto acompanha subida (%.2f->%.2f)" % [teto1, teto2])

	# Inspecao com objeto atras (>150 graus): peca vem pra frente
	# do rosto final, nao pra tras; girar mantem o centro.
	var foto: Node3D = null
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 != null and String(n3.get_meta("tipo_inspecao", "")) == "foto" \
				and bool(n3.get_meta("pode_pegar", false)):
			foto = n3
			break
	ok(foto != null, "inspecao: foto pegavel presente")
	if foto != null:
		var original: Transform3D = foto.global_transform
		marley.global_position = foto.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		# De costas pro objeto (objeto em -Z, frente +Z).
		marley.rotation.y = 0.0
		gp.call("_iniciar_inspecao", foto)
		var para: Transform3D = gp.get("_inspecao_para")
		var centro_local: Vector3 = gp.get("_inspecao_centro_local") \
			if gp.get("_inspecao_centro_local") != null else Vector3.ZERO
		var centro_para: Vector3 = para * centro_local
		var dir_obj: Vector3 = foto.global_position \
			- marley.global_position
		dir_obj.y = 0.0
		var frente_final: Vector3 = dir_obj.normalized()
		var desloc: Vector3 = centro_para - marley.global_position
		desloc.y = 0.0
		ok(desloc.dot(frente_final) > 0.2,
			"inspecao 180: peca pousa na frente (dot %.2f)"
			% desloc.dot(frente_final))
		for i: int in 10:
			gp.call("_process", 0.1)
			rig.call("_process", 0.1)
		ok(String(gp.get("_inspecao_fase")) == "examinar",
			"inspecao 180: chegou em examinar")
		var centro_antes: Vector3 = gp.call("_centro_e_raio", foto)[0]
		hud.emit_signal("inspecao_girar")
		for i: int in 8:
			gp.call("_process", 0.1)
		var centro_depois: Vector3 = gp.call("_centro_e_raio", foto)[0]
		ok(centro_antes.distance_to(centro_depois) < 0.03,
			"inspecao: girar mantem centro (%.3fm)"
			% centro_antes.distance_to(centro_depois))
		hud.emit_signal("inspecao_devolver")
		for i: int in 10:
			gp.call("_process", 0.1)
		ok(foto.global_position.distance_to(original.origin) < 0.001,
			"inspecao: devolveu ao lugar exato")

	# Cafe: trilha por camadas (controlador), nao completa fria
	# no _som_camada com volume sobrescrito pelo _camada_db.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	var janela: Node3D = (gp.get("_mundo") as Node).find_child(
		"JanelaAmplaSegundoAndar", true, false) as Node3D
	if janela != null:
		marley.global_position = janela.global_position \
			+ Vector3(0.0, -1.6, -1.2)
		gp.call("_iniciar_cafe_janela")
		var trilha: Node = gp.get("_trilha_noite")
		ok(trilha != null, "cafe: controlador de trilha existe")
		if trilha != null:
			for i: int in 20:
				trilha.call("_process", 0.1)
				gp.call("_process", 0.1)
			var est: Dictionary = trilha.call("estado")
			ok(bool(est.get("dentro", false))
				and float(est.get("ganho", 0.0)) > 0.5
				and float(est.get("db_violao", -60.0)) > -40.0,
				"cafe: trilha audivel em fade (ganho %.2f db %.1f)"
				% [float(est.get("ganho", 0.0)),
				float(est.get("db_violao", -60.0))])
		var camada: AudioStreamPlayer = gp.get("_som_camada")
		ok(camada == null or not camada.playing,
			"cafe: _som_camada nao toca completa por cima")
		# Pular: trilha sai em fade, nao corta.
		gp.call("_interagir_exploracao")
		if trilha != null:
			var est2: Dictionary = trilha.call("estado")
			ok(float(est2.get("ganho", 1.0)) > 0.0,
				"cafe: pular mantem fade de saida (sem corte)")

	# Camera: pitch alvo preservado sob teto; varredura segura.
	rig.call("definir_limites_comodo", INF, -INF)
	rig.set("_pitch_alvo", -0.6)
	rig.set("_pitch", -0.6)
	rig.call("definir_teto", marley.global_position.y + 1.7)
	for i: int in 5:
		rig.call("_process", 0.016)
	ok(float(rig.get("_pitch_alvo")) < -0.55,
		"camera: teto nao come o pitch alvo (%.2f)"
		% float(rig.get("_pitch_alvo")))
	rig.call("definir_teto", INF)
	rig.set("_pitch_alvo", -0.14)
	rig.set("_pitch", -0.14)

	print("QA SISTEMAS2: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
