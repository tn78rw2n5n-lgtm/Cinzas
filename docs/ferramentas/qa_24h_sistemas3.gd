extends Node
## QA Onda 3 (24h) — sistemas/voz/perf/cutscenes: prompt do
## prologo/exploracao apagado pelo _atualizar_interacao, sintese
## de voz fria sincrona (hitch 124-177ms da onda 2), lado dos
## tercos invertendo de uma vez, foco suave apontando pra origem
## ao desligar, gestos acumulando na exploracao, agendadas
## cruzadas inspecao x prologo, rubrica entre parenteses
## vocalizada, pressao de memoria sem soltar cache de audio.
## HOME isolado:
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_sistemas3.tscn

const Audio := preload("res://scripts/audio_sintetico.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func _audio_call(nome: String, a1: Variant = null, a2: Variant = null,
		a3: Variant = null, a4: Variant = null,
		a5: Variant = null) -> Variant:
	var args: Array = []
	for a: Variant in [a1, a2, a3, a4, a5]:
		if a != null:
			args.append(a)
	return Callable(Audio, nome).callv(args)


func otim_existe(gp: Node) -> bool:
	return gp.get("_otim") != null


func _tem_metodo(script: GDScript, nome: String) -> bool:
	for metodo: Dictionary in script.get_script_method_list():
		if String(metodo.get("name", "")) == nome:
			return true
	return false


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_sistemas3")

	# --- Voz: rubrica entre parenteses nao e falada ---
	ok(Audio.texto_da_fala("MARLEY: (sussurrando) Vem ca, depressa.") \
			== "Vem ca, depressa.",
		"voz: (sussurrando) fora do texto falavel (%s)"
		% Audio.texto_da_fala("MARLEY: (sussurrando) Vem ca, depressa."))
	ok(Audio.texto_da_fala("MARLEY: [ri] Que bom (rindo) te ver.") \
			== "Que bom te ver.",
		"voz: rubricas [] e () fora do texto falavel")

	# --- Voz async: agenda sem travar, PCM identico ao sincrono ---
	var tem_async: bool = _tem_metodo(Audio, "preaquecer_voz_async") \
		and _tem_metodo(Audio, "voz_pronta")
	ok(tem_async, "voz async: preaquecer_voz_async + voz_pronta existem")
	if tem_async:
		var fala: String = "MARLEY: A gente precisa sair daqui agora, " \
			+ "antes que escureca de vez na rua."
		ok(not bool(_audio_call("voz_pronta", "", fala, 4.0,
				"urgencia", 1)),
			"voz async: fala fria nao esta pronta")
		var t0: int = Time.get_ticks_msec()
		var agendou: bool = bool(_audio_call("preaquecer_voz_async",
			"", fala, 4.0, "urgencia", 1))
		var ms_chamada: int = Time.get_ticks_msec() - t0
		ok(agendou and ms_chamada < 50,
			"voz async: chamada agenda sem travar (%d ms)" % ms_chamada)
		# Dedup: mesma fala de novo nao enfileira segunda sintese.
		var antes: Dictionary = Audio.metricas_voz()
		_audio_call("preaquecer_voz_async", "", fala, 4.0, "urgencia", 1)
		var depois: Dictionary = Audio.metricas_voz()
		ok(int(depois.get("voz_async_pendentes", -1)) \
				== int(antes.get("voz_async_pendentes", -2)),
			"voz async: dedup da mesma fala (pendentes %s)"
			% str(depois.get("voz_async_pendentes", "?")))
		var espera: float = 0.0
		while not bool(_audio_call("voz_pronta", "", fala, 4.0,
				"urgencia", 1)) and espera < 10.0:
			await get_tree().create_timer(0.05).timeout
			espera += 0.05
		ok(bool(_audio_call("voz_pronta", "", fala, 4.0, "urgencia", 1)),
			"voz async: pronta via worker (%.2fs)" % espera)
		var stream_async: AudioStreamWAV = Audio.voz_fala("", fala, 4.0,
			"urgencia", 1)
		ok(stream_async != null and stream_async.data.size() > 10000,
			"voz async: cache acerta sem ressintetizar (%d bytes)"
			% (stream_async.data.size() if stream_async != null else 0))
		# PCM identico: mesma fala em outra qualidade via sincrono
		# nao serve de referencia; compara async x sync na MESMA
		# chave despejando o cache entre os dois caminhos.
		var dados_async: PackedByteArray = stream_async.data.duplicate()
		_audio_call("liberar_memoria_voz", 1.0)
		ok(not bool(_audio_call("voz_pronta", "", fala, 4.0,
				"urgencia", 1)),
			"memoria: liberar_memoria_voz(1.0) despeja o cache")
		var stream_sync: AudioStreamWAV = Audio.voz_fala("", fala, 4.0,
			"urgencia", 1)
		ok(stream_sync != null and stream_sync.data == dados_async,
			"voz async: PCM byte a byte igual ao sincrono")

	# --- Gameplay de verdade ---
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var hud: Node = gp.get("_hud")
	var rig: Node = gp.get("_rig")
	rig.set_process(false)
	var marley: Node3D = gp.get("_marley")
	marley.set_physics_process(false)

	# Prompt do prologo: "Pular" nao pode ser apagado pelo
	# _atualizar_interacao no frame seguinte.
	gp.call("_process", 0.016)
	gp.call("_process", 0.016)
	ok(String(hud.get("_interagir_texto")).begins_with("Pular"),
		"prompt: Pular do prologo sobrevive ao frame (%s)"
		% String(hud.get("_interagir_texto")))

	# Avanca ate a exploracao antes do jantar.
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		gp.call("_process", 0.5)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"exploracao: abriu (%.0fs de passos)" % t)
	# Perto da mesa: prompt "Sentar pra jantar" visivel apos _process.
	marley.global_position = Vector3(2.3, 0.0, -12.55)
	marley.velocity = Vector3.ZERO
	gp.call("_process", 0.016)
	ok(String(hud.get("_interagir_texto")) == "Sentar pra jantar",
		"prompt: Sentar pra jantar sobrevive ao frame (%s)"
		% String(hud.get("_interagir_texto")))
	# Perto de um inspecionavel longe da mesa: Examinar sobrevive.
	var obj: Node3D = null
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 != null and n3.is_visible_in_tree() \
				and n3.global_position.distance_to(
					Vector3(2.3, 0.0, -12.55)) > 3.0 \
				and String(n3.get_meta("tipo_inspecao", "")) \
					!= "porta":
			obj = n3
			break
	if obj != null:
		marley.global_position = obj.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		marley.velocity = Vector3.ZERO
		gp.set("_inspecionavel_atual", null)
		gp.call("_process", 0.016)
		ok(String(hud.get("_interagir_texto")).begins_with("Examinar"),
			"prompt: Examinar sobrevive ao frame (%s)"
			% String(hud.get("_interagir_texto")))

	# Gestos na exploracao nao acumulam posicao/rotacao.
	var amaric: Node3D = (gp.get("_atores") as Dictionary)["amaric"]
	var pos0: Vector3 = amaric.position
	var rot0: Vector3 = amaric.rotation
	gp.call("_gesto", "amaric", "enfase", 1.6)
	for i: int in 24:
		gp.call("_gestos_aplicar", 0.1)
	ok(amaric.position.distance_to(pos0) < 0.01
			and amaric.rotation.distance_to(rot0) < 0.01,
		"gestos: exploracao nao acumula (desvio %.3fm)"
		% amaric.position.distance_to(pos0))

	# Agendadas cruzadas: inspecao nao come a do prologo e
	# iniciar inspecao limpa inspecao_* velha.
	if obj != null:
		gp.set("_agendadas", [[0.01, "marquise_sentar"],
			[0.01, "inspecao_violao"]])
		gp.call("_iniciar_inspecao", obj)
		var ags: Array = gp.get("_agendadas")
		var tem_prologo: bool = false
		var tem_violao_velho: bool = false
		for ag: Array in ags:
			if String(ag[1]) == "marquise_sentar":
				tem_prologo = true
			if String(ag[1]) == "inspecao_violao":
				tem_violao_velho = true
		ok(tem_prologo and not tem_violao_velho,
			"agendadas: inspecao limpa a velha, guarda a do prologo")
		gp.call("_processar_inspecao", 0.1)
		gp.call("_processar_inspecao", 0.1)
		var sobrou_prologo: bool = false
		for ag2: Array in gp.get("_agendadas"):
			if String(ag2[1]) == "marquise_sentar":
				sobrou_prologo = true
		ok(sobrou_prologo,
			"agendadas: loop da inspecao nao come a do prologo")
		ok(gp.get("_inspecao_luz") != null,
			"inspecao: luz de destaque ligada na peca")
		gp.call("_encerrar_inspecao", true)
		ok(gp.get("_inspecao_luz") == null,
			"inspecao: luz de destaque apaga ao encerrar")
		gp.set("_agendadas", [])

	# Camera: lado dos tercos desliza, nao salta 0,56m.
	marley.global_position = Vector3(0.0, 0.0, 5.0)
	rig.call("definir_yaw", 0.0)
	rig.call("definir_limites_comodo", INF, -INF)
	for i_cam: int in 5:
		rig.call("_process", 0.05)
	rig.call("definir_enquadramento_cinematografico", true, 1.0)
	rig.set("_cine_peso", 1.0)
	rig.call("_process", 0.016)
	var cam: Camera3D = null
	for no_cam: Node in rig.find_children("*", "Camera3D", true, false):
		cam = no_cam as Camera3D
	var x_antes: float = cam.position.x
	rig.call("definir_enquadramento_cinematografico", true, -1.0)
	rig.call("_process", 0.016)
	ok(absf(cam.position.x - x_antes) < 0.1,
		"camera: troca de lado desliza (salto %.3fm)"
		% absf(cam.position.x - x_antes))
	for i: int in 30:
		rig.call("_process", 0.05)
	ok(cam.position.x < -0.2,
		"camera: lado novo assenta (x %.2f)" % cam.position.x)
	rig.call("definir_enquadramento_cinematografico", false)

	# Foco suave: desligar nao aponta pra origem.
	var foco: Vector3 = marley.global_position + Vector3(2.0, 1.4, 0.0)
	rig.call("definir_foco_suave", foco, 0.5)
	rig.call("definir_foco_suave", Vector3.ZERO, 0.0)
	ok((rig.get("_foco_suave") as Vector3).distance_to(foco) < 0.001,
		"camera: foco suave mantem o ponto ao desligar")

	# definir_yaw zera o lead (teleporte nao herda corrida).
	rig.set("_lead", Vector3(0.18, 0.0, 0.0))
	rig.call("definir_yaw", 0.5)
	ok((rig.get("_lead") as Vector3).length() < 0.001,
		"camera: definir_yaw zera o lead")

	# _dizer pre-aquece async a fila inteira sem travar a chamada.
	if tem_async:
		var falas: Array = [
			["MARLEY: Primeira fala da fila de teste da onda tres.", 3.0],
			["KAICK: Segunda fala, respondendo do outro lado.", 3.0],
			["MARLEY: Terceira fala pra fechar a fila do teste.", 3.0],
		]
		var sinteses_antes: int = int(Audio.metricas_voz() \
			.get("sinteses_voz", 0))
		var t1: int = Time.get_ticks_msec()
		gp.call("_dizer", falas, false)
		var ms_dizer: int = Time.get_ticks_msec() - t1
		ok(int(Audio.metricas_voz().get("sinteses_voz", 0)) \
				== sinteses_antes,
			"dizer: enfileirar nao sintetiza na main (%d ms total)"
			% ms_dizer)
		var espera2: float = 0.0
		var nivel: int = int(gp.get("_voz_dialogo").get("_nivel")) \
			if gp.get("_voz_dialogo") != null else 1
		while espera2 < 10.0:
			var todas: bool = true
			for f: Array in falas:
				var emocao: String = String(gp.call(
					"_emocao_resolvida", String(f[0]), "neutro"))
				if not bool(_audio_call("voz_pronta", "", String(f[0]),
						maxf(float(f[1]), 3.0), emocao, nivel)):
					# duracao real do _dizer usa duracao_legenda;
					# aceita pronta em qualquer duracao proxima
					if not bool(_audio_call("voz_pronta", "",
							String(f[0]), float(f[1]), emocao, nivel)):
						todas = false
			if todas:
				break
			await get_tree().create_timer(0.05).timeout
			espera2 += 0.05
		ok(espera2 < 10.0,
			"dizer: fila inteira pronta via async (%.2fs)" % espera2)
		gp.set("_falas", [])
		gp.set("_fala_ativa", false)
		gp.set("_em_intervalo_fala", false)
		# Info: onde mora o custo restante do _dizer?
		var tp: int = Time.get_ticks_msec()
		gp.call("_preaquecer_voz_boca",
			"MARLEY: Fala de medicao de custo do pre-aquecimento.",
			3.0, "neutro")
		print("  info preaquecer_voz_boca ms=",
			Time.get_ticks_msec() - tp)
		tp = Time.get_ticks_msec()
		gp.call("_definir_cutscene_otim", false)
		gp.call("_definir_cutscene_otim", true, marley)
		print("  info definir_cutscene_otim ms=",
			Time.get_ticks_msec() - tp)
		tp = Time.get_ticks_msec()
		gp.call("_foco_dialogo", "MARLEY: teste de foco.")
		print("  info foco_dialogo ms=", Time.get_ticks_msec() - tp)
		var te: int = Time.get_ticks_msec()
		var env: PackedFloat32Array = gp.call("_envelope_da_voz",
			String(falas[0][0]), 3.0, "neutro")
		print("  info envelope ms=", Time.get_ticks_msec() - te,
			" bins=", env.size())

	# LOD: alternar foco a cada fala nao rebuilda os dois atores.
	if otim_existe(gp):
		var otim_lod: Node = gp.get("_otim")
		var foco_a: Node3D = gp.call("_foco_da_fala", "MARLEY: oi.")
		var foco_b: Node3D = gp.call("_foco_da_fala", "AMARIC: oi.")
		gp.call("_definir_cutscene_otim", true, foco_a)
		var trocas: Array = [0]
		var contador := func(_raiz: Node3D, _lod: String) -> void:
			trocas[0] = int(trocas[0]) + 1
		otim_lod.connect("lod_personagem_mudou", contador)
		for i_foco: int in 6:
			gp.call("_definir_cutscene_otim", true,
				foco_b if i_foco % 2 == 0 else foco_a)
		otim_lod.disconnect("lod_personagem_mudou", contador)
		ok(int(trocas[0]) <= 2,
			"lod: foco alternado nao rebuilda a cada fala (%d trocas)"
			% int(trocas[0]))
		gp.call("_definir_cutscene_otim", false)

	# Cafe: trilha pendente entra no peso da fase atual.
	gp.set("_pos_janta", true)
	gp.set("_com_cafe", true)
	var janela: Node3D = (gp.get("_mundo") as Node).find_child(
		"JanelaAmplaSegundoAndar", true, false) as Node3D
	if janela != null:
		marley.global_position = janela.global_position \
			+ Vector3(0.0, -1.6, -1.2)
		_audio_call("preaquecer_trilha_async")
		var espera3: float = 0.0
		while not Audio.trilha_pronta() and espera3 < 25.0:
			await get_tree().create_timer(0.1).timeout
			espera3 += 0.1
		gp.call("_iniciar_cafe_janela")
		var trilha: Node = gp.get("_trilha_noite")
		# Simula trilha que so ficou pronta ja na fase beber.
		trilha.call("sair")
		gp.set("_cafe_fase", "beber")
		gp.set("_cafe_cutscene_t", 5.6)
		gp.set("_cafe_trilha_pendente", true)
		gp.call("_processar_cafe", 0.01)
		ok(absf(float(trilha.get("_peso_alvo")) - 0.75) < 0.01,
			"cafe: trilha tardia entra no peso do beber (%.2f)"
			% float(trilha.get("_peso_alvo")))
		gp.call("_interagir_exploracao")

	# Pressao de memoria solta cache de voz (otimizacao).
	var otim: Node = gp.get("_otim")
	if otim != null and tem_async:
		Audio.voz_fala("", "MARLEY: Fala pra encher o cache de voz.", 3.0,
			"neutro", 1)
		var bytes_antes: int = int(Audio.metricas_voz() \
			.get("cache_voz_bytes", 0))
		otim.set("_ultima_pressao_ms", -100000)
		var agiu: bool = bool(otim.call("avaliar_pressao_memoria", 0.001))
		var bytes_depois: int = int(Audio.metricas_voz() \
			.get("cache_voz_bytes", 0))
		ok(agiu and bytes_depois < bytes_antes,
			"memoria: pressao solta cache de voz (%d -> %d bytes)"
			% [bytes_antes, bytes_depois])

	print("QA SISTEMAS3: %d PASS, %d FAIL" % [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 else 1)
