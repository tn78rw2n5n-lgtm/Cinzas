extends Node3D
## QA Frente D (200): camera/HUD/config/otimizacao/visual/menu/core.
## godot --headless --path . res://docs/ferramentas/qa_200_sistemas.tscn
const CameraRig := preload("res://scripts/camera_rig.gd")
const Hud := preload("res://scripts/hud.gd")
const ConfigScript := preload("res://scripts/configuracoes.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Visual := preload("res://scripts/visual.gd")
const Menu := preload("res://scripts/main_menu.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Eventos := preload("res://scripts/core/eventos.gd")
const Validacao := preload("res://scripts/core/validacao.gd")

var falhas: int = 0
var total: int = 0


func _ok(nome: String, cond: bool, detalhe: String) -> void:
	total += 1
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1


func _ready() -> void:
	# ---------- Camera ----------
	var alvo := Node3D.new()
	alvo.position = Vector3(0, 0, 0)
	add_child(alvo)
	var rig: Node3D = CameraRig.new()
	rig.set("alvo", alvo)
	add_child(rig)
	rig.call("montar")
	rig.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var camera: Camera3D = rig.get("_camera")
	# Piso/limites de comodo (garagem): pitch extremo nao entra no chao.
	rig.call("definir_limites_comodo", 2.4, 0.9)
	rig.set("_pitch", 0.65)
	rig.set("_pitch_alvo", 0.65)
	for i: int in 30:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera piso comodo", camera.global_position.y >= 0.9 + 0.25 - 0.02,
		"cam_y=%.3f piso+folga=1.15 pitch=%.3f" % [
			camera.global_position.y, float(rig.get("_pitch"))])
	rig.call("definir_limites_comodo", INF, -INF)
	# Near adaptativo + far por qualidade.
	rig.set("_comprimento", 0.4)
	rig.call("_process", 1.0 / 60.0)
	var near_perto: float = camera.near
	rig.set("_comprimento", 2.15)
	rig.call("_process", 1.0 / 60.0)
	_ok("camera near/far adaptativos", near_perto <= 0.031
		and camera.near >= 0.079 and camera.far >= 150.0,
		"near_perto=%.3f near_longe=%.3f far=%.0f" % [
			near_perto, camera.near, camera.far])
	# FOV por aspecto.
	var fov_169: float = CameraRig.fov_para_aspecto(16.0 / 9.0)
	var fov_43: float = CameraRig.fov_para_aspecto(4.0 / 3.0)
	_ok("camera fov aspecto", absf(fov_169 - 46.0) < 0.01
		and fov_43 > 52.0 and fov_43 <= 54.0,
		"16:9=%.1f 4:3=%.1f" % [fov_169, fov_43])
	# Varredura lateral cinematografica contra parede do lado.
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.2, 4.0, 6.0)
	forma.shape = caixa
	parede.add_child(forma)
	parede.position = Vector3(-0.45, 1.5, 2.0)
	add_child(parede)
	await get_tree().physics_frame
	await get_tree().physics_frame
	rig.call("definir_enquadramento_cinematografico", true, 1.0)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera cine nao atravessa parede lateral",
		camera.global_position.x > -0.20,
		"cam_x=%.3f face_parede=-0.35 raio=0.24" % camera.global_position.x)
	rig.call("definir_enquadramento_cinematografico", false)
	parede.queue_free()
	# Curva de arraste: gesto longo gira mais que proporcional.
	rig.set("_yaw_alvo", 0.0)
	rig.call("_girar", Vector2(10, 0))
	var giro_curto: float = absf(float(rig.get("_yaw_alvo")))
	rig.set("_yaw_alvo", 0.0)
	rig.set("_yaw", 0.0)
	rig.call("_girar", Vector2(200, 0))
	var giro_longo: float = absf(float(rig.get("_yaw_alvo")))
	_ok("camera curva arraste", giro_longo > giro_curto * 20.0 * 1.3,
		"curto=%.4f longo=%.4f razao=%.1fx p/ 20x px" % [
			giro_curto, giro_longo, giro_longo / maxf(giro_curto, 0.0001)])
	# Definir alvo + estado.
	var alvo2 := Node3D.new()
	alvo2.position = Vector3(10, 0, 10)
	add_child(alvo2)
	rig.call("definir_alvo", alvo2)
	var estado: Dictionary = rig.call("estado_camera")
	_ok("camera definir_alvo/estado",
		rig.global_position.distance_to(Vector3(10, 1.55, 10)) < 0.01
		and estado.has("encurtamentos") and estado.has("fov"),
		"ancora=%s encurt=%d" % [str(rig.global_position),
			int(estado["encurtamentos"])])

	# ---------- HUD/touch ----------
	var mg: Vector4 = Hud.margens_de_safe_area(
		Rect2(47, 0, 2438, 1170), Vector2(1280, 720), Vector2(2532, 1170))
	_ok("hud safe area notch", mg.x > 20.0 and mg.z > 20.0 and mg.y == 0.0,
		"margens=%s" % str(mg))
	var v_morto: Vector2 = Hud.vetor_analogico(Vector2(0.05, 0))
	var v_meio: Vector2 = Hud.vetor_analogico(Vector2(0.56, 0))
	var v_fundo: Vector2 = Hud.vetor_analogico(Vector2(1, 0))
	_ok("hud analogico deadzone/curva", v_morto == Vector2.ZERO
		and v_meio.x > 0.3 and v_meio.x < 0.5 and absf(v_fundo.x - 1.0) < 0.01,
		"morto=%s meio=%.2f fundo=%.2f" % [str(v_morto), v_meio.x, v_fundo.x])
	var hud: CanvasLayer = Hud.new()
	add_child(hud)
	hud.call("montar")
	# Origem flutuante + cancelamento.
	var marley_falso := CharacterBody3D.new()
	marley_falso.set_meta("x", 1)
	add_child(marley_falso)
	hud.set("marley", marley_falso)
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	toque.index = 3
	toque.position = Vector2(200, 500)
	hud.call("_unhandled_input", toque)
	var arrasto := InputEventScreenDrag.new()
	arrasto.index = 3
	arrasto.position = Vector2(420, 500)
	hud.call("_unhandled_input", arrasto)
	var origem: Vector2 = hud.get("_origem")
	var cancela := InputEventScreenTouch.new()
	cancela.pressed = false
	cancela.canceled = true
	cancela.index = 3
	hud.call("_unhandled_input", cancela)
	_ok("hud origem flutuante + cancelado", origem.x > 300.0
		and int(hud.get("_toque_id")) == -1,
		"origem=%s toque_id=%d" % [str(origem), int(hud.get("_toque_id"))])
	# Legenda multilinha mede maior linha.
	hud.call("mostrar_legenda", "MARLEY: linha curta\nsegunda")
	var largura_multi: float = float(hud.get("_legenda_largura_texto"))
	hud.call("mostrar_legenda", "")
	hud.call("mostrar_legenda",
		"MARLEY: linha curta segunda tudo numa linha so bem mais larga")
	var largura_unica: float = float(hud.get("_legenda_largura_texto"))
	_ok("hud legenda multilinha", largura_multi < largura_unica * 0.7,
		"multi=%.0f unica=%.0f" % [largura_multi, largura_unica])
	# Fila de notificacoes.
	hud.call("mostrar_notificacao", "Kaick", "primeira", 0.05)
	hud.call("mostrar_notificacao", "Kaick", "segunda", 4.0)
	var fila: Array = hud.get("_fila_notif")
	_ok("hud fila notificacao", fila.size() == 1
		and String((hud.get("_notif_texto") as Label).text) == "primeira",
		"fila=%d atual=%s" % [fila.size(),
			String((hud.get("_notif_texto") as Label).text)])
	# Teto de bolhas WhatsApp.
	for i: int in 35:
		hud.call("adicionar_mensagem_whatsapp", "KAICK", "msg %d" % i, false)
	var bolhas: int = (hud.get("_whats_lista") as VBoxContainer).get_child_count()
	_ok("hud teto bolhas whatsapp", bolhas <= 30, "bolhas=%d teto=30" % bolhas)
	# Cooldown interagir.
	hud.call("_ao_interagir")
	hud.call("_ao_interagir")
	hud.call("_ao_interagir")
	_ok("hud cooldown interagir", int(hud.get("interagir_emitidos")) == 1,
		"emitidos=%d de 3 toques" % int(hud.get("interagir_emitidos")))
	# Barras suaves + examinar discreto.
	hud.call("definir_saude", 1.0, "machucado")
	hud.set("_saude_exibida", 100.0)
	hud.call("definir_saude", 0.4, "grave")
	hud.call("_process", 1.0 / 60.0)
	var exibida: float = float(hud.get("_saude_exibida"))
	hud.call("definir_examinar", "Examinar foto")
	for i: int in 30:
		hud.call("_process", 1.0 / 60.0)
	_ok("hud barra suave + examinar", exibida < 100.0 and exibida > 40.0
		and float(hud.get("_examinar_alfa")) > 0.9,
		"exibida=%.1f alvo=40 examinar_alfa=%.2f" % [
			exibida, float(hud.get("_examinar_alfa"))])

	# ---------- Config/opcoes ----------
	var cfg: Node = ConfigScript.new()
	cfg.set("caminho_arquivo", "user://qa_200_config.json")
	cfg.set("caminho_legado", "user://qa_200_config.cfg")
	add_child(cfg)
	cfg.call("definir_inverter_camera_y", true)
	cfg.call("definir_legenda_contraste", true)
	cfg.call("definir_hud_escala", 2)
	cfg.call("definir_brilho", 1.1)
	cfg.call("definir_limite_fps", 30)
	var fps30: int = Engine.max_fps
	var cfg2: Node = ConfigScript.new()
	cfg2.set("caminho_arquivo", "user://qa_200_config.json")
	cfg2.set("caminho_legado", "user://qa_200_config.cfg")
	add_child(cfg2)
	_ok("config opcoes extras persistem", fps30 == 30
		and bool(cfg2.get("inverter_camera_y"))
		and bool(cfg2.get("legenda_contraste"))
		and int(cfg2.get("hud_escala")) == 2
		and absf(float(cfg2.get("brilho")) - 1.1) < 0.01
		and int(cfg2.get("limite_fps")) == 30,
		"fps=%d hud=%d brilho=%.2f" % [fps30,
			int(cfg2.get("hud_escala")), float(cfg2.get("brilho"))])
	cfg.call("definir_limite_fps", 60)
	# Jank + quantizacao: janela com variancia alta desce 0,03.
	cfg.set("qualidade", 3)
	cfg.set("_qualidade_anterior", 3)
	cfg.set("_tempo_avaliacao", 10.0)
	cfg.set("_escala_auto", 0.85)
	cfg.set("_nivel_auto", 1)
	for i: int in 15:
		cfg.call("_process", 0.006)
		cfg.call("_process", 0.030)
	var escala_jank: float = float(cfg.get("_escala_auto"))
	_ok("config automatica jank/quantiza",
		escala_jank < 0.85 and absf(escala_jank * 100.0
			- roundf(escala_jank * 100.0)) < 0.001,
		"escala 0.85 -> %.2f" % escala_jank)
	# MSAA histerese + mipmap bias.
	cfg.call("_aplicar_viewport", 0.59)
	var msaa_059: int = get_tree().root.msaa_3d
	cfg.call("_aplicar_viewport", 0.57)
	var fxaa_057: int = get_tree().root.screen_space_aa
	cfg.call("_aplicar_viewport", 0.60)
	var fxaa_060: int = get_tree().root.screen_space_aa
	cfg.call("_aplicar_viewport", 0.85)
	_ok("config msaa histerese/mipmap", msaa_059 == Viewport.MSAA_2X
		and fxaa_057 == Viewport.SCREEN_SPACE_AA_FXAA
		and fxaa_060 == Viewport.SCREEN_SPACE_AA_FXAA
		and get_tree().root.texture_mipmap_bias < 0.0,
		"bias=%.2f" % get_tree().root.texture_mipmap_bias)
	cfg.call("aplicar_qualidade")
	# Debounce + restaurar.
	cfg.set("sensibilidade", 0.009)
	cfg.call("salvar_agendado")
	await get_tree().create_timer(0.55).timeout
	var cfg3: Node = ConfigScript.new()
	cfg3.set("caminho_arquivo", "user://qa_200_config.json")
	cfg3.set("caminho_legado", "user://qa_200_config.cfg")
	add_child(cfg3)
	var sens_salva: float = float(cfg3.get("sensibilidade"))
	cfg.call("restaurar_padroes")
	_ok("config debounce/restaurar", absf(sens_salva - 0.009) < 0.0001
		and int(cfg.get("qualidade")) == 3
		and not bool(cfg.get("inverter_camera_y"))
		and Engine.max_fps == 60,
		"sens_salva=%.4f qualidade=%d" % [sens_salva,
			int(cfg.get("qualidade"))])

	# ---------- Otimizacao/casa maior ----------
	var raiz := Node3D.new()
	add_child(raiz)
	var otim: Node = Otimizacao.new()
	add_child(otim)
	otim.call("iniciar", raiz)
	otim.call("registrar_comodo", "sala",
		AABB(Vector3(-5, 0, -5), Vector3(10, 3, 10)), ["cozinha"])
	otim.call("registrar_comodo", "cozinha",
		AABB(Vector3(5, 0, -5), Vector3(8, 3, 10)), ["sala"])
	otim.call("registrar_comodo", "quarto3",
		AABB(Vector3(-25, 0, -5), Vector3(8, 3, 10)), ["corredor"])
	var detalhe_sala := MeshInstance3D.new()
	detalhe_sala.mesh = BoxMesh.new()
	detalhe_sala.position = Vector3(0, 1, 0)
	raiz.add_child(detalhe_sala)
	var detalhe_quarto := MeshInstance3D.new()
	detalhe_quarto.mesh = BoxMesh.new()
	detalhe_quarto.position = Vector3(-21, 1, 0)
	raiz.add_child(detalhe_quarto)
	otim.call("definir_alvo", alvo)
	otim.call("registrar_no_comodo", "sala", detalhe_sala)
	otim.call("registrar_no_comodo", "quarto3", detalhe_quarto)
	otim.call("atualizar_agora")
	var mc: Dictionary = otim.call("metricas_casa")
	_ok("otim setores por comodo", String(otim.call("comodo_atual")) == "sala"
		and detalhe_sala.visible and not detalhe_quarto.visible,
		"comodo=%s sala_vis=%s quarto_vis=%s" % [
			String(otim.call("comodo_atual")),
			str(detalhe_sala.visible), str(detalhe_quarto.visible)])
	_ok("otim orcamento casa", int(mc["comodos"]) == 3
		and int(mc["teto_luzes"]) > 0 and mc.has("por_comodo"),
		"comodos=%d teto_luzes=%d objetos=%d" % [int(mc["comodos"]),
			int(mc["teto_luzes"]), int(mc["objetos_casa"])])
	var met: Dictionary = otim.call("metricas")
	_ok("otim metricas memoria/draw/p95", met.has("memoria_mb")
		and met.has("draw_calls") and met.has("frame_p95_ms"),
		"mem=%.1fMB draw=%d p95=%.1fms" % [float(met["memoria_mb"]),
			int(met["draw_calls"]), float(met["frame_p95_ms"])])
	# Preditiva: velocidade estimada apos mover alvo.
	alvo.position = Vector3(2, 0, 0)
	otim.set("_tempo_desde_avaliacao", 0.5)
	otim.call("atualizar_agora")
	var vel: Vector3 = otim.get("_velocidade_alvo")
	_ok("otim streaming preditivo", vel.x > 1.0,
		"vel=%s" % str(vel))
	# Pressao de memoria limpa fila.
	otim.call("agendar_preaquecimento", func() -> void: pass, "qa200")
	otim.call("_notification", NOTIFICATION_OS_MEMORY_WARNING)
	_ok("otim pressao memoria", int(otim.call("fila_preaquecimento")) == 0
		and int(otim.get("pressoes_memoria")) == 1,
		"fila=%d pressoes=%d" % [int(otim.call("fila_preaquecimento")),
			int(otim.get("pressoes_memoria"))])

	# ---------- Visual/menu ----------
	var noite: Dictionary = Visual.perfil_atmosfera("casa_noite", 1)
	var antes: Dictionary = Visual.perfil_atmosfera("antes", 1)
	var mistura: Dictionary = Visual.misturar_perfis(antes, noite, 0.5)
	_ok("visual casa_noite + mistura grading",
		float(noite["exposicao"]) > float(antes["exposicao"])
		and absf(float(mistura["exposicao"])
			- (float(antes["exposicao"]) + float(noite["exposicao"])) * 0.5) < 0.001,
		"antes=%.2f noite=%.2f mistura=%.2f" % [
			float(antes["exposicao"]), float(noite["exposicao"]),
			float(mistura["exposicao"])])
	var cache_antes: Dictionary = Visual.estado_cache()
	var limpos: int = Visual.limpar_cache()
	_ok("visual cache estado/limpar", cache_antes.has("bytes_texturas_est")
		and limpos >= 0 and int(Visual.estado_cache()["texturas"]) == 0,
		"texturas=%d limpos=%d" % [int(cache_antes["texturas"]), limpos])
	var tam_painel: Vector2 = Menu.tamanho_painel_opcoes(Vector2(800, 450))
	_ok("menu painel responsivo", tam_painel.x <= 768.0
		and tam_painel.y <= 418.0,
		"painel=%s em 800x450" % str(tam_painel))

	# ---------- Core/save ----------
	var caminho: String = "user://qa_200_save.json"
	Salvamento.apagar(caminho)
	Salvamento.salvar(caminho, {"v": 1}, 1)
	Salvamento.salvar(caminho, {"v": 2}, 1)
	Salvamento.salvar(caminho, {"v": 3}, 1)
	for sufixo: String in ["", ".bak"]:
		var arq := FileAccess.open(caminho + sufixo, FileAccess.WRITE)
		arq.store_string("corrompido")
		arq.close()
	var lido: Dictionary = Salvamento.carregar(caminho)
	var info: Dictionary = Salvamento.ler_info(caminho)
	_ok("save backup2 rotacao/info", bool(lido["ok"])
		and String(lido["origem"]) == "backup2"
		and int((lido["dados"] as Dictionary)["v"]) == 1
		and int(info["bytes"]) > 0 and int(info["idade_s"]) >= 0,
		"origem=%s v=%d bytes=%d" % [String(lido["origem"]),
			int((lido["dados"] as Dictionary).get("v", -1)),
			int(info["bytes"])])
	Salvamento.apagar(caminho)
	var pool: RefCounted = Pool.new(func() -> RefCounted:
		return RefCounted.new())
	pool.call("preaquecer", 6)
	var um: Variant = pool.call("pegar")
	pool.call("devolver", um)
	var stats: Dictionary = pool.call("estatisticas")
	var cortados: int = int(pool.call("reduzir_para", 2))
	_ok("pool reduzir/taxa reuso", cortados >= 3
		and int(pool.call("disponiveis")) == 2
		and float(stats["taxa_reuso"]) > 0.0,
		"cortados=%d livres=%d taxa=%.2f" % [cortados,
			int(pool.call("disponiveis")), float(stats["taxa_reuso"])])
	var bus: RefCounted = Eventos.new()
	bus.call("definir_evento", &"qa", [TYPE_INT])
	var chamadas: Array[int] = [0]
	bus.call("assinar_uma_vez", &"qa",
		func(_n: int) -> void: chamadas[0] += 1)
	bus.call("emitir", &"qa", [1])
	bus.call("emitir", &"qa", [2])
	_ok("eventos assinar_uma_vez", chamadas[0] == 1,
		"chamadas=%d de 2 emissoes" % chamadas[0])
	var v2: Vector2 = Validacao.vetor2({"p": [3, 4]}, "p", Vector2.ZERO)
	var cor: Color = Validacao.cor({"c": [2.0, 0.5, 0.0]}, "c", Color.BLACK)
	var lista: Array = Validacao.lista_limitada(
		{"l": [1, 2, 3, 4, 5]}, "l", 2)
	_ok("validacao vetor2/cor/lista", v2 == Vector2(3, 4)
		and cor.r == 1.0 and lista.size() == 2,
		"v2=%s cor=%s lista=%d" % [str(v2), str(cor), lista.size()])

	# ---------- Inspecao (micro-cutscene) ----------
	alvo2.position = Vector3(0, 0, 0)
	rig.call("definir_alvo", alvo2)
	rig.set("_yaw", 0.0)
	rig.set("_yaw_alvo", 0.0)
	rig.set("_pitch", -0.14)
	rig.set("_pitch_alvo", -0.14)
	var foco := Vector3(0, 1.45, -0.9)
	rig.call("definir_inspecao", true, foco, 0.55)
	for i: int in 80:
		rig.call("_process", 1.0 / 60.0)
	var dist_insp: float = camera.global_position.distance_to(foco)
	rig.call("girar_inspecao", 0.6)
	for i: int in 10:
		rig.call("_process", 1.0 / 60.0)
	var dist_giro: float = camera.global_position.distance_to(foco)
	rig.call("definir_inspecao", false)
	for i: int in 80:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera inspecao aproxima/gira/retorna",
		dist_insp < 0.75 and dist_giro < 0.85
		and float(rig.call("peso_inspecao")) == 0.0
		and absf(camera.position.z - 2.15) < 0.05,
		"dist=%.2f giro=%.2f retorno_z=%.2f" % [
			dist_insp, dist_giro, camera.position.z])
	var giros: Array[int] = [0]
	hud.connect("inspecao_girar", func() -> void: giros[0] += 1)
	hud.call("definir_inspecao", "Foto da familia")
	for i: int in 30:
		hud.call("_process", 1.0 / 60.0)
	var painel_insp: HBoxContainer = hud.get("_insp_painel")
	for filho: Node in painel_insp.get_children():
		if filho is Button and (filho as Button).text == "Girar":
			(filho as Button).pressed.emit()
	var luz: OmniLight3D = Visual.luz_destaque(self, foco)
	_ok("hud inspecao girar/devolver + luz destaque",
		painel_insp.visible and giros[0] == 1
		and luz != null and not luz.shadow_enabled
		and luz.omni_range <= 2.5,
		"visivel=%s giros=%d luz_range=%.1f" % [
			str(painel_insp.visible), giros[0], luz.omni_range])
	hud.call("definir_inspecao", "")

	Engine.max_fps = 60
	print("QA_200_SISTEMAS %d/%d falhas=%d" % [total - falhas, total, falhas])
	get_tree().quit(1 if falhas > 0 else 0)
