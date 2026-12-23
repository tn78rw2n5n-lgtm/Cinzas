extends Node3D
## QA Onda 500 sistemas (426-500): camera/HUD/config/otim/visual/
## menu/core. godot --headless --path . res://docs/ferramentas/qa_500_sistemas.tscn
const CameraRig := preload("res://scripts/camera_rig.gd")
const Hud := preload("res://scripts/hud.gd")
const ConfigScript := preload("res://scripts/configuracoes.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Visual := preload("res://scripts/visual.gd")
const Menu := preload("res://scripts/main_menu.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Eventos := preload("res://scripts/core/eventos.gd")
const Maquina := preload("res://scripts/core/maquina_estados.gd")
const Validacao := preload("res://scripts/core/validacao.gd")
const Interacao := preload("res://scripts/sistemas/interacao.gd")
const Inventario := preload("res://scripts/sistemas/inventario.gd")
const Radiacao := preload("res://scripts/sistemas/radiacao.gd")
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

var falhas: int = 0
var total: int = 0


func _ok(nome: String, cond: bool, detalhe: String) -> void:
	total += 1
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1


func _ready() -> void:
	# ---------- Camera 426-437 ----------
	var alvo := Node3D.new()
	add_child(alvo)
	var rig: Node3D = CameraRig.new()
	rig.set("alvo", alvo)
	add_child(rig)
	rig.call("montar")
	rig.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var camera: Camera3D = rig.get("_camera")
	# 426 andar desliza limites
	rig.call("definir_limites_comodo", 2.4, 0.0)
	rig.call("definir_andar", 5.2, 2.8)
	rig.call("_process", 1.0 / 60.0)
	var teto_meio: float = float(rig.get("_teto_y"))
	for i: int in 120:
		rig.call("_process", 1.0 / 60.0)
	_ok("426 andar desliza limites", teto_meio > 2.4 and teto_meio < 5.2
		and absf(float(rig.get("_teto_y")) - 5.2) < 0.01
		and absf(float(rig.get("_piso_y")) - 2.8) < 0.01,
		"teto_meio=%.2f teto=%.2f piso=%.2f" % [teto_meio,
			float(rig.get("_teto_y")), float(rig.get("_piso_y"))])
	rig.call("definir_limites_comodo", INF, -INF)
	# 427 janela cafe
	rig.call("definir_janela", true, Vector3(0, 3, -60), 1.0)
	for i: int in 120:
		rig.call("_process", 1.0 / 60.0)
	var peso_j: float = float(rig.call("peso_janela"))
	var pos_j: Vector3 = camera.position
	rig.call("definir_janela", false)
	for i: int in 120:
		rig.call("_process", 1.0 / 60.0)
	_ok("427 janela cafe entra/sai", peso_j > 0.99
		and pos_j.x > 0.25 and pos_j.y > 0.1
		and float(rig.call("peso_janela")) == 0.0
		and absf(camera.position.x) < 0.02,
		"peso=%.2f pos_j=%s retorno=%s" % [peso_j, str(pos_j),
			str(camera.position)])
	# 428/429 inspecao vertical + tamanho
	var foco := Vector3(0, 1.45, -0.9)
	rig.call("definir_inspecao", true, foco, 0.55)
	var d_foto: float = float(rig.call("definir_inspecao_tamanho", 0.05))
	var d_violao: float = float(rig.call("definir_inspecao_tamanho", 0.30))
	rig.call("girar_inspecao_vertical", 0.4)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	var dist_insp: float = camera.global_position.distance_to(foco)
	_ok("428/429 inspecao vertical/tamanho", d_foto < 0.5
		and d_violao > 0.95 and dist_insp < 1.25
		and camera.global_position.y > foco.y + 0.15,
		"foto=%.2f violao=%.2f dist=%.2f cam_y=%.2f" % [d_foto,
			d_violao, dist_insp, camera.global_position.y])
	rig.call("definir_inspecao", false)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	# 430 pitch contexto + 436 arraste fino
	rig.call("definir_limites_pitch", -0.2, 0.25)
	rig.set("_pitch_alvo", 0.0)
	rig.set("_pitch", 0.0)
	rig.set("_yaw_alvo", 0.0)
	rig.set("_yaw", 0.0)
	rig.call("_girar", Vector2(0, -1000))
	var pitch_ctx: float = float(rig.get("_pitch_alvo"))
	rig.call("definir_limites_pitch", INF, -INF)
	rig.set("_yaw_alvo", 0.0)
	rig.call("_girar", Vector2(40, 0))
	var giro_normal: float = absf(float(rig.get("_yaw_alvo")))
	rig.call("definir_janela", true, Vector3(0, 3, -60))
	rig.set("_yaw_alvo", 0.0)
	rig.call("_girar", Vector2(40, 0))
	var giro_fino: float = absf(float(rig.get("_yaw_alvo")))
	rig.call("definir_janela", false)
	_ok("430/436 pitch contexto + arraste fino",
		absf(pitch_ctx - 0.25) < 0.001
		and giro_fino < giro_normal * 0.6,
		"pitch=%.3f giro=%.4f fino=%.4f" % [pitch_ctx, giro_normal,
			giro_fino])
	# 431 postura
	rig.call("definir_postura", "sentado")
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	var altura_sentado: float = float(rig.get("altura_ancora"))
	rig.call("definir_postura", "em_pe")
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	_ok("431 postura ancora", absf(altura_sentado - 1.08) < 0.01
		and absf(float(rig.get("altura_ancora")) - 1.55) < 0.01,
		"sentado=%.2f em_pe=%.2f" % [altura_sentado,
			float(rig.get("altura_ancora"))])
	# 432 lead
	alvo.position = Vector3.ZERO
	for i: int in 30:
		alvo.position.x += 3.0 / 60.0
		rig.call("_process", 1.0 / 60.0)
	var lead: Vector3 = rig.get("_lead")
	for i: int in 120:
		rig.call("_process", 1.0 / 60.0)
	var lead_parado: Vector3 = rig.get("_lead")
	_ok("432 lead movimento", lead.x > 0.05 and lead.length() <= 0.181
		and lead_parado.length() < 0.01,
		"lead=%s parado=%s" % [str(lead), str(lead_parado)])
	alvo.position = Vector3.ZERO
	rig.call("definir_alvo", alvo)
	# 433 near continuo
	var n1: float = CameraRig.near_para_comprimento(0.35)
	var n2: float = CameraRig.near_para_comprimento(0.7)
	var n3: float = CameraRig.near_para_comprimento(2.15)
	_ok("433 near continuo", absf(n1 - 0.03) < 0.001 and n2 > n1
		and n2 < n3 and absf(n3 - 0.08) < 0.001,
		"near %.3f/%.3f/%.3f" % [n1, n2, n3])
	# 434 anti-bombeamento: encurta e segura alongar
	rig.set("_comprimento", 1.0)
	rig.set("_segura_braco_s", 0.25)
	rig.call("_process", 1.0 / 60.0)
	_ok("434 anti-bombeamento braco",
		absf(float(rig.get("_comprimento")) - 1.0) < 0.01,
		"comprimento=%.3f (segurado)" % float(rig.get("_comprimento")))
	rig.set("_segura_braco_s", 0.0)
	rig.set("_comprimento", 2.15)
	# 435 multitouch dono unico
	camera.current = true
	rig.set("_yaw_alvo", 0.0)
	rig.set("_yaw", 0.0)
	var t1 := InputEventScreenTouch.new()
	t1.pressed = true
	t1.index = 5
	t1.position = Vector2(1000, 300)
	rig.call("_unhandled_input", t1)
	var d_outro := InputEventScreenDrag.new()
	d_outro.index = 6
	d_outro.position = Vector2(1000, 300)
	d_outro.relative = Vector2(80, 0)
	rig.call("_unhandled_input", d_outro)
	var yaw_outro: float = float(rig.get("_yaw_alvo"))
	var d_dono := InputEventScreenDrag.new()
	d_dono.index = 5
	d_dono.position = Vector2(1000, 300)
	d_dono.relative = Vector2(80, 0)
	rig.call("_unhandled_input", d_dono)
	_ok("435 multitouch dono unico", absf(yaw_outro) < 0.0001
		and absf(float(rig.get("_yaw_alvo"))) > 0.1,
		"outro=%.4f dono=%.4f" % [yaw_outro,
			float(rig.get("_yaw_alvo"))])
	# 437 foco suave
	rig.call("definir_foco_suave", Vector3(3, 1.5, -4), 0.5)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	var peso_foco: float = float((rig.call("estado_camera")
		as Dictionary)["foco_suave_peso"])
	rig.call("definir_foco_suave", Vector3.ZERO, 0.0)
	_ok("437 foco suave conversa", peso_foco > 0.45,
		"peso=%.2f" % peso_foco)

	# ---------- HUD 438-450 ----------
	var hud: CanvasLayer = Hud.new()
	add_child(hud)
	hud.call("montar")
	hud.call("definir_objetivo", "Chegar ao farol")
	var pulso: float = float(hud.get("_objetivo_pulso"))
	hud.call("_process", 0.1)
	_ok("438 objetivo pulso", pulso > 0.99
		and float(hud.get("_objetivo_pulso")) < pulso,
		"pulso %.2f->%.2f" % [pulso,
			float(hud.get("_objetivo_pulso"))])
	hud.set("_direcao_ligada", true)
	hud.call("mostrar_legenda", "MARLEY: Vem por aqui.")
	hud.call("definir_direcao_fala", -1.0)
	var dir_rot: Label = hud.get("_direcao_rotulo")
	hud.call("mostrar_som_ambiente", "porta rangendo", 1.0, 2.0)
	var som_rot: Label = hud.get("_som_rotulo")
	_ok("439/440 direcao fala + som ambiente",
		dir_rot.visible and dir_rot.text == "◀"
		and som_rot.visible and som_rot.text.contains("porta"),
		"dir=%s som=%s" % [dir_rot.text, som_rot.text])
	hud.call("mostrar_legenda", "")
	hud.call("definir_interacao", "Empurrar", false)
	hud.call("definir_interacao_progresso", 0.5)
	var prog: ProgressBar = hud.get("_progresso_interagir")
	_ok("441 progresso segurar", prog.visible
		and absf(prog.value - 0.5) < 0.01,
		"valor=%.2f" % prog.value)
	hud.call("definir_interacao_progresso", -1.0)
	hud.call("definir_analogico_canhoto", true)
	var marley_falso := CharacterBody3D.new()
	add_child(marley_falso)
	hud.set("marley", marley_falso)
	var toque_dir := InputEventScreenTouch.new()
	toque_dir.pressed = true
	toque_dir.index = 2
	toque_dir.position = Vector2(1000, 500)
	hud.call("_unhandled_input", toque_dir)
	var canhoto_ok: bool = int(hud.get("_toque_id")) == 2
	hud.call("_soltar_analogico")
	hud.call("definir_analogico_canhoto", false)
	hud.call("definir_hud_opacidade", 0.7)
	for i: int in 30:
		hud.call("_process", 1.0 / 60.0)
	var botao: Button = hud.get("_botao_interagir")
	_ok("442/443 canhoto + opacidade", canhoto_ok
		and botao.modulate.a <= 0.71,
		"canhoto=%s alfa_botao=%.2f" % [str(canhoto_ok),
			botao.modulate.a])
	hud.call("definir_hud_opacidade", 1.0)
	var t_curta: float = Hud.tempo_minimo_legenda("Oi.")
	var t_longa: float = Hud.tempo_minimo_legenda(
		"Precisamos atravessar a avenida inteira antes que escureca de vez.")
	_ok("444 tempo leitura legenda", t_curta >= 1.2
		and t_longa > t_curta + 2.0,
		"curta=%.1fs longa=%.1fs" % [t_curta, t_longa])
	hud.call("mostrar_notificacao", "Kaick", "primeira", 4.0)
	hud.call("mostrar_notificacao", "Kaick", "trivial", 4.0, 0)
	hud.call("mostrar_notificacao", "Kaick", "importante", 4.0, 5)
	hud.call("mostrar_notificacao", "Kaick", "importante", 4.0, 5)
	var fila: Array = hud.get("_fila_notif")
	_ok("445 notificacao prioridade/dedup", fila.size() == 2
		and String(fila[0]["texto"]) == "importante",
		"fila=%d primeira=%s" % [fila.size(),
			String(fila[0]["texto"]) if fila.size() > 0 else "-"])
	hud.call("definir_whats_digitando", true)
	for i: int in 30:
		hud.call("_process", 1.0 / 60.0)
	var status_w: String = (hud.get("_whats_status") as Label).text
	hud.call("definir_whats_digitando", false)
	_ok("446 whats digitando animado",
		status_w.begins_with("digitando"),
		"status=%s" % status_w)
	hud.call("definir_examinar_distancia", "Foto", 1.2)
	for i: int in 30:
		hud.call("_process", 1.0 / 60.0)
	_ok("447 examinar distancia",
		String(hud.call("examinar_texto")).contains("1.2m")
		and float(hud.get("_examinar_alfa")) > 0.9,
		"texto=%s" % String(hud.call("examinar_texto")))
	hud.call("definir_examinar", "")
	var giros_esq: Array[int] = [0]
	hud.connect("inspecao_girar_esquerda",
		func() -> void: giros_esq[0] += 1)
	hud.call("definir_inspecao", "Violao")
	var painel_insp: HBoxContainer = hud.get("_insp_painel")
	for filho: Node in painel_insp.get_children():
		if filho is Button and (filho as Button).text == "⟲":
			(filho as Button).pressed.emit()
	_ok("448 inspecao girar esquerda", giros_esq[0] == 1,
		"giros_esq=%d" % giros_esq[0])
	hud.call("definir_inspecao", "")
	hud.call("definir_saude", 0.5, "grave")
	hud.call("definir_modo_daltonismo", true)
	var cor_barra: Color = (hud.get("_barra_saude") as ColorRect).color
	hud.call("definir_modo_foco", true)
	for i: int in 60:
		hud.call("_process", 1.0 / 60.0)
	var pausa: Button = hud.get("_pausa")
	_ok("449/450 daltonismo + modo foco",
		cor_barra.b > 0.8 and not pausa.visible,
		"cor=%s pausa_vis=%s" % [str(cor_barra), str(pausa.visible)])
	hud.call("definir_modo_foco", false)
	hud.call("definir_modo_daltonismo", false)

	# ---------- Config 451-460 ----------
	var cfg: Node = ConfigScript.new()
	cfg.set("caminho_arquivo", "user://qa_500_config.json")
	cfg.set("caminho_legado", "user://qa_500_config.cfg")
	add_child(cfg)
	cfg.call("definir_reduzir_flash", true)
	cfg.call("definir_legenda_direcao_som", true)
	cfg.call("definir_analogico_canhoto", true)
	cfg.call("definir_hud_opacidade", 0.8)
	cfg.call("definir_camera_suavidade", 1.25)
	cfg.call("salvar")
	var cfg2: Node = ConfigScript.new()
	cfg2.set("caminho_arquivo", "user://qa_500_config.json")
	cfg2.set("caminho_legado", "user://qa_500_config.cfg")
	add_child(cfg2)
	_ok("451-455 opcoes novas persistem",
		bool(cfg2.get("reduzir_flash"))
		and bool(cfg2.get("legenda_direcao_som"))
		and bool(cfg2.get("analogico_canhoto"))
		and absf(float(cfg2.get("hud_opacidade")) - 0.8) < 0.01
		and absf(float(cfg2.get("camera_suavidade")) - 1.25) < 0.01,
		"opacidade=%.2f suavidade=%.2f" % [
			float(cfg2.get("hud_opacidade")),
			float(cfg2.get("camera_suavidade"))])
	cfg.set("_escala_auto", 0.98)
	for i: int in 3:
		cfg.call("_registrar_descida_auto")
	_ok("456 teto termico", absf(float(cfg.call("teto_termico"))
		- 0.90) < 0.001 and float(cfg.get("_escala_auto")) <= 0.90,
		"teto=%.2f escala=%.2f" % [float(cfg.call("teto_termico")),
			float(cfg.get("_escala_auto"))])
	var eco: bool = bool(cfg.call("definir_ociosidade", 25.0))
	var fps_eco: int = Engine.max_fps
	cfg.call("definir_ociosidade", 0.0)
	_ok("457 economia ociosidade", eco and fps_eco == 30
		and Engine.max_fps == int(cfg.get("limite_fps")),
		"eco=%s fps=%d volta=%d" % [str(eco), fps_eco, Engine.max_fps])
	var exportado: String = String(cfg.call("exportar_opcoes"))
	cfg.call("definir_hud_opacidade", 1.0)
	var importou: bool = bool(cfg.call("importar_opcoes", exportado))
	var importou_lixo: bool = bool(cfg.call("importar_opcoes", "lixo"))
	_ok("458 exportar/importar opcoes", importou and not importou_lixo
		and absf(float(cfg.get("hud_opacidade")) - 0.8) < 0.01,
		"importou=%s lixo=%s" % [str(importou), str(importou_lixo)])
	var perfil_ok: bool = bool(cfg.call(
		"aplicar_perfil_acessibilidade", "leitura"))
	var estado: Dictionary = cfg.call("estado_opcoes")
	_ok("459/460 perfil acessibilidade + estado", perfil_ok
		and int(cfg.get("legenda_tamanho")) == 2
		and estado.has("teto_termico")
		and estado.has("escala_efetiva"),
		"legenda=%d nivel=%d" % [int(cfg.get("legenda_tamanho")),
			int(estado["nivel_efetivo"])])
	cfg.call("restaurar_padroes")

	# ---------- Otimizacao 461-472 ----------
	var raiz := Node3D.new()
	add_child(raiz)
	var otim: Node = Otimizacao.new()
	add_child(otim)
	otim.call("iniciar", raiz)
	otim.call("registrar_andar", "terreo", 0.0, 2.8)
	otim.call("registrar_andar", "superior", 2.8, 5.6)
	otim.call("registrar_andar", "sotao", 6.5, 8.5)
	otim.call("registrar_comodo", "sala",
		AABB(Vector3(-5, 0, -5), Vector3(10, 3, 10)), ["garagem"])
	otim.call("registrar_comodo", "garagem",
		AABB(Vector3(5, 0, -5), Vector3(8, 3, 10)), ["sala"])
	var no_sotao := MeshInstance3D.new()
	no_sotao.mesh = BoxMesh.new()
	no_sotao.position = Vector3(0, 7, 0)
	raiz.add_child(no_sotao)
	var no_garagem := MeshInstance3D.new()
	no_garagem.mesh = BoxMesh.new()
	no_garagem.position = Vector3(8, 1, 0)
	raiz.add_child(no_garagem)
	alvo.position = Vector3.ZERO
	otim.call("definir_alvo", alvo)
	otim.call("registrar_no_andar", "sotao", no_sotao)
	otim.call("registrar_no_comodo", "garagem", no_garagem)
	otim.call("registrar_portal", "sala", "garagem",
		Vector3(5, 1, 0), false)
	otim.call("atualizar_agora")
	_ok("461/462 andar + portal fechado",
		String(otim.call("andar_atual")) == "terreo"
		and not no_sotao.visible and not no_garagem.visible,
		"andar=%s sotao=%s garagem=%s" % [
			String(otim.call("andar_atual")),
			str(no_sotao.visible), str(no_garagem.visible)])
	otim.call("definir_portal_aberto", "sala", "garagem", true)
	_ok("462 portal aberto religa", no_garagem.visible,
		"garagem=%s" % str(no_garagem.visible))
	var corte_pequeno: float = Otimizacao.corte_por_tamanho(0.1, 2)
	var corte_grande: float = Otimizacao.corte_por_tamanho(1.0, 2)
	var met: Dictionary = otim.call("metricas")
	_ok("465/466 corte angular + orcamento draw",
		corte_pequeno < 5.0 and corte_grande > 25.0
		and int(met["orcamento_draw_calls"]) > 0
		and met.has("andar_atual"),
		"cortes=%.1f/%.1f draw_teto=%d" % [corte_pequeno,
			corte_grande, int(met["orcamento_draw_calls"])])
	var pressao: bool = bool(otim.call("avaliar_pressao_memoria", 0.001))
	var pressao2: bool = bool(otim.call("avaliar_pressao_memoria", 0.001))
	_ok("467 pressao memoria cooldown", pressao and not pressao2,
		"pressao=%s repetida=%s" % [str(pressao), str(pressao2)])
	var ordem: Array[String] = []
	otim.call("agendar_preaquecimento_prioritario",
		func() -> void: ordem.append("rua"), "qa_rua", 0)
	otim.call("agendar_preaquecimento_prioritario",
		func() -> void: ordem.append("casa"), "qa_casa", 10)
	var fila_aq: Array = otim.get("_fila_preaquecimento")
	_ok("468 preaquecimento prioridade", fila_aq.size() == 2
		and String(fila_aq[0]["rotulo"]) == "qa_casa",
		"primeiro=%s" % String(fila_aq[0]["rotulo"]))
	var sol := DirectionalLight3D.new()
	sol.shadow_enabled = true
	add_child(sol)
	otim.call("registrar_sol_interior", sol)
	otim.call("definir_modo_interior", 1)
	var sombra_dentro: bool = sol.shadow_enabled
	otim.call("definir_modo_interior", 0)
	_ok("470 sol interior sem sombra", not sombra_dentro
		and sol.shadow_enabled,
		"dentro=%s fora=%s" % [str(sombra_dentro),
			str(sol.shadow_enabled)])
	var diag: Array = otim.call("diagnostico_gargalo")
	_ok("472 diagnostico gargalo", diag.size() == 4
		and float(diag[0]["uso_pct"]) >= float(diag[3]["uso_pct"]),
		"topo=%s %.0f%%" % [String(diag[0]["recurso"]),
			float(diag[0]["uso_pct"])])

	# 463 luz prioridade / 464 particula comodo / 469 teto trocas /
	# 471 referencia camera: cenario isolado proprio.
	var raiz2 := Node3D.new()
	add_child(raiz2)
	var otim2: Node = Otimizacao.new()
	add_child(otim2)
	otim2.call("iniciar", raiz2)
	otim2.call("definir_nivel", 0)  # teto 2 luzes
	otim2.call("registrar_comodo", "sala",
		AABB(Vector3(-5, 0, -5), Vector3(10, 3, 10)), [])
	otim2.call("registrar_comodo", "longe",
		AABB(Vector3(40, 0, -5), Vector3(10, 3, 10)), [])
	var luz_perto := OmniLight3D.new()
	luz_perto.position = Vector3(2, 2, 0)
	raiz2.add_child(luz_perto)
	var luz_prioritaria := OmniLight3D.new()
	luz_prioritaria.position = Vector3(6, 2, 0)
	luz_prioritaria.set_meta("otim_luz_prioridade", 10)
	raiz2.add_child(luz_prioritaria)
	var luz_media := OmniLight3D.new()
	luz_media.position = Vector3(4, 2, 0)
	raiz2.add_child(luz_media)
	var particula_longe := GPUParticles3D.new()
	particula_longe.amount = 20
	particula_longe.set_meta("otim_comodo", "longe")
	raiz2.add_child(particula_longe)
	otim2.call("reavaliar")
	alvo.position = Vector3.ZERO
	otim2.call("definir_alvo", alvo)
	otim2.call("atualizar_agora")
	_ok("463/464 luz prioridade + particula comodo",
		luz_prioritaria.visible and not luz_media.visible
		and not particula_longe.emitting,
		"prioritaria=%s media=%s particula_emitindo=%s" % [
			str(luz_prioritaria.visible), str(luz_media.visible),
			str(particula_longe.emitting)])
	var muitos: Array = []
	for i: int in 40:
		var no_i := MeshInstance3D.new()
		no_i.mesh = BoxMesh.new()
		no_i.position = Vector3(60, 1, float(i))
		raiz2.add_child(no_i)
		otim2.call("registrar_decorativo", no_i)
		muitos.append(no_i)
	otim2.call("atualizar_agora")
	var desligados: int = 0
	for no_i: Variant in muitos:
		if not (no_i as Node3D).visible:
			desligados += 1
	_ok("469 teto trocas setor tick", desligados > 0
		and desligados <= 24,
		"desligados_no_tick=%d teto=24" % desligados)
	var cam_ref := Camera3D.new()
	cam_ref.position = Vector3(45, 2, 0)
	add_child(cam_ref)
	otim2.call("definir_camera_referencia", cam_ref)
	_ok("471 referencia camera setores",
		String(otim2.call("comodo_atual")) == "longe",
		"comodo=%s (camera, nao alvo)" % String(
			otim2.call("comodo_atual")))
	otim2.call("definir_camera_referencia", null)

	# ---------- Visual 473-481 ----------
	var janela: Dictionary = Visual.perfil_atmosfera("janela_noite", 1)
	var casa: Dictionary = Visual.perfil_atmosfera("casa_noite", 1)
	var quarto: Dictionary = Visual.perfil_comodo("quarto", 1)
	var garagem_p: Dictionary = Visual.perfil_comodo("garagem", 1)
	_ok("473/474 janela_noite + perfil comodo",
		float(janela["frio_energia"]) > float(casa["frio_energia"])
		and float(quarto["exposicao"]) < float(casa["exposicao"])
		and float(garagem_p["saturacao"]) < float(casa["saturacao"]),
		"janela_frio=%.2f quarto_exp=%.2f" % [
			float(janela["frio_energia"]),
			float(quarto["exposicao"])])
	var env := Environment.new()
	var ceu := ProceduralSkyMaterial.new()
	Visual.aplicar_transicao_atmosfera(env, ceu, "casa_noite",
		"janela_noite", 0.5, 1)
	var exp_meio: float = env.tonemap_exposure
	_ok("475 transicao atmosfera", exp_meio > 1.0 and exp_meio < 1.2,
		"exposicao_meio=%.3f" % exp_meio)
	var luz_j: SpotLight3D = Visual.luz_janela(self,
		Vector3(0, 4, 0), Vector3(0, -0.4, -1))
	var luz_p: OmniLight3D = Visual.luz_pratica(self, Vector3(1, 2, 0))
	var energia_antes: float = luz_p.light_energy
	var atualizadas: int = Visual.atualizar_luzes_praticas(
		[luz_p], 1.3)
	_ok("476/477 luz janela + pratica respiro",
		not luz_j.shadow_enabled and luz_j.light_color.b > 0.8
		and atualizadas == 1
		and absf(luz_p.light_energy - energia_antes) > 0.0001,
		"janela_b=%.2f pratica %.3f->%.3f" % [luz_j.light_color.b,
			energia_antes, luz_p.light_energy])
	var exp_escuro: float = Visual.exposicao_por_luminancia(1.05, 0.1)
	var exp_claro: float = Visual.exposicao_por_luminancia(1.05, 0.9)
	var vidro: StandardMaterial3D = Visual.material_vidro_noite()
	_ok("478/479 exposicao luminancia + vidro noite",
		exp_escuro > 1.05 and exp_claro < 1.05
		and vidro.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
		"escuro=%.2f claro=%.2f" % [exp_escuro, exp_claro])
	var removidos: int = Visual.limitar_cache(0, 0)
	var cores: Dictionary = Visual.cores_status(true)
	_ok("480/481 limitar cache + paleta daltonismo",
		removidos >= 1
		and int(Visual.estado_cache()["materiais"]) == 0
		and (cores["saude"] as Color).b > 0.8,
		"removidos=%d" % removidos)

	# ---------- Menu 482-488 (estatico/idade) ----------
	_ok("483 texto idade save",
		Menu.texto_idade_save(30) == "salvo agora"
		and Menu.texto_idade_save(600).contains("10 min")
		and Menu.texto_idade_save(90000).contains("1 d"),
		"%s / %s" % [Menu.texto_idade_save(600),
			Menu.texto_idade_save(90000)])

	# 482/484: painel de opcoes monta controles novos e previa
	# reflete direcao/contraste (sem abrir o menu inteiro).
	var menu: Node = Menu.new()
	var camada := CanvasLayer.new()
	add_child(camada)
	menu.set("_camada_ui", camada)
	var clique := AudioStreamPlayer.new()
	add_child(clique)
	menu.set("_clique", clique)
	menu.call("_montar_opcoes")
	menu.call("_sincronizar_opcoes")
	var btn_flash: Button = menu.get("_botao_flash")
	var slider_op: HSlider = menu.get("_slider_opacidade")
	var cfg_real: Node = get_node_or_null("/root/Config")
	var flash_antes: bool = bool(cfg_real.get("reduzir_flash"))
	menu.call("_ao_alternar_flash")
	var flash_trocou: bool = bool(cfg_real.get(
		"reduzir_flash")) != flash_antes
	cfg_real.call("definir_reduzir_flash", flash_antes)
	_ok("482/484 menu opcoes novas + previa",
		btn_flash != null and slider_op != null and flash_trocou
		and btn_flash.text.contains("flash"),
		"botao=%s slider=%.2f" % [btn_flash.text, slider_op.value])
	menu.free()
	camada.queue_free()
	clique.queue_free()

	# ---------- Core/sistemas 489-500 ----------
	var base_save: String = "user://qa_500_save.json"
	for slot: int in [1, 2, 3]:
		Salvamento.apagar(Salvamento.caminho_slot(base_save, slot))
	Salvamento.salvar_slot(base_save, 2, {"v": 7}, 1,
		{"rotulo": "farol"})
	var slots: Array = Salvamento.listar_slots(base_save)
	_ok("489 slots save", slots.size() == 3
		and bool(slots[1]["ok"]) and not bool(slots[0]["ok"]),
		"slot2_ok=%s slot1_ok=%s" % [str(slots[1]["ok"]),
			str(slots[0]["ok"])])
	var caminho_rep: String = "user://qa_500_reparo.json"
	Salvamento.apagar(caminho_rep)
	Salvamento.salvar(caminho_rep, {"v": 1}, 1)
	Salvamento.salvar(caminho_rep, {"v": 2}, 1)
	var arq := FileAccess.open(caminho_rep, FileAccess.WRITE)
	arq.store_string("corrompido")
	arq.close()
	var reparo: Dictionary = Salvamento.reparar(caminho_rep)
	var lido_rep: Dictionary = Salvamento.carregar(caminho_rep)
	_ok("490 reparo save", bool(reparo["reparado"])
		and String(lido_rep["origem"]) == "principal"
		and int((lido_rep["dados"] as Dictionary)["v"]) == 1,
		"origem=%s v=%d" % [String(lido_rep["origem"]),
			int((lido_rep["dados"] as Dictionary)["v"])])
	var texto_exp: String = Salvamento.exportar_texto(caminho_rep)
	var caminho_imp: String = "user://qa_500_import.json"
	Salvamento.apagar(caminho_imp)
	var erro_imp: Error = Salvamento.importar_texto(caminho_imp,
		texto_exp)
	var erro_lixo: Error = Salvamento.importar_texto(caminho_imp,
		"!!!nao-e-base64!!!")
	_ok("491 exportar/importar save", erro_imp == OK
		and erro_lixo != OK
		and bool(Salvamento.carregar(caminho_imp)["ok"]),
		"import=%d lixo=%d" % [erro_imp, erro_lixo])
	Salvamento.apagar(caminho_rep)
	Salvamento.apagar(caminho_imp)
	Salvamento.apagar(Salvamento.caminho_slot(base_save, 2))
	var pool: RefCounted = Pool.new(func() -> RefCounted:
		return RefCounted.new())
	var a1: Variant = pool.call("pegar")
	var _a2: Variant = pool.call("pegar")
	var devolvidos: int = int(pool.call("devolver_todos"))
	var stats: Dictionary = pool.call("estatisticas")
	_ok("492 pool devolver_todos/pico", devolvidos == 2
		and int(stats["pico_em_uso"]) == 2
		and int(pool.call("em_uso")) == 0,
		"devolvidos=%d pico=%d" % [devolvidos,
			int(stats["pico_em_uso"])])
	var bus: RefCounted = Eventos.new()
	bus.call("definir_evento", &"qa500", [TYPE_INT])
	var ordem_ev: Array[String] = []
	bus.call("assinar", &"qa500",
		func(_n: int) -> void: ordem_ev.append("normal"))
	bus.call("assinar_prioritario", &"qa500",
		func(_n: int) -> void: ordem_ev.append("prioridade"), 10)
	bus.call("emitir", &"qa500", [1])
	_ok("493 eventos prioridade/emissoes",
		ordem_ev == ["prioridade", "normal"]
		and int(bus.call("emissoes", &"qa500")) == 1,
		"ordem=%s" % str(ordem_ev))
	var fsm: RefCounted = Maquina.new()
	fsm.call("registrar_estado", 1, "casa")
	fsm.call("registrar_estado", 2, "rua")
	fsm.call("registrar_estado", 3, "farol")
	fsm.call("permitir", 1, 2)
	fsm.call("permitir", 2, 3)
	fsm.call("iniciar", 1)
	var disp: Array = fsm.call("transicoes_disponiveis")
	fsm.call("ir_para", 2)
	var salvo_fsm: Dictionary = fsm.call("salvar_estado")
	var fsm2: RefCounted = Maquina.new()
	fsm2.call("registrar_estado", 1, "casa")
	fsm2.call("registrar_estado", 2, "rua")
	fsm2.call("registrar_estado", 3, "farol")
	var carregou_fsm: bool = bool(fsm2.call("carregar_estado",
		salvo_fsm))
	_ok("494 maquina disponiveis/save", disp == [2]
		and carregou_fsm and int(fsm2.call("atual")) == 2,
		"disp=%s atual=%d" % [str(disp), int(fsm2.call("atual"))])
	var txt_lim: String = Validacao.texto_limitado(
		{"o": "objetivo muito longo demais"}, "o", "", 8)
	var v3: Vector3 = Validacao.vetor3_json(
		{"p": [1, 2.5, -3]}, "p", Vector3.ZERO)
	var dict_lim: Dictionary = Validacao.dicionario_limitado(
		{"f": {"a": 1, "b": 2, "c": 3}}, "f", 2)
	_ok("495 validacao texto/vetor3/dict limitados",
		txt_lim.length() == 8 and v3 == Vector3(1, 2.5, -3)
		and dict_lim.size() == 2,
		"txt=%s v3=%s dict=%d" % [txt_lim, str(v3), dict_lim.size()])
	var inter: RefCounted = Interacao.new()
	inter.call("registrar", "foto", Vector3(0.5, 0, 0),
		{"texto": "Foto", "cooldown_s": 30.0})
	inter.call("registrar", "quadro_cima", Vector3(0.5, 3.0, 0),
		{"texto": "Quadro", "prioridade": 9})
	var cand1: Dictionary = inter.call("melhor_candidato",
		Vector3.ZERO, Vector3.RIGHT)
	inter.call("interagir", "foto")
	var cand2: Dictionary = inter.call("melhor_candidato",
		Vector3.ZERO, Vector3.RIGHT)
	_ok("496 interacao cooldown/altura",
		String(cand1.get("id", "")) == "foto" and cand2.is_empty()
		and float(inter.call("cooldown_restante_s", "foto")) > 29.0,
		"cand1=%s cand2_vazio=%s" % [String(cand1.get("id", "")),
			str(cand2.is_empty())])
	var inv: RefCounted = Inventario.new()
	inv.call("adicionar", "comida", 2)
	var sim: Dictionary = inv.call("simular_adicionar", "comida", 10)
	var inv2: RefCounted = Inventario.new()
	var transferido: int = int(inv.call("transferir_para", inv2,
		"comida", 1))
	_ok("497 inventario simular/transferir",
		int(sim["entra"]) == 2
		and int(inv.call("quantidade", "comida")) == 1
		and transferido == 1
		and int(inv2.call("quantidade", "comida")) == 1,
		"entra_sim=%d transferido=%d" % [int(sim["entra"]),
			transferido])
	var rad: RefCounted = Radiacao.new()
	rad.call("definir_nivel", 20.0)
	var prev: Dictionary = rad.call("tempo_ate_faixa", 2.0)
	_ok("498 radiacao previsao faixa",
		absf(float(prev["proxima_s"]) - 2.0) < 0.01
		and absf(float(prev["critico_s"]) - 27.0) < 0.01,
		"proxima=%.1fs critico=%.1fs" % [float(prev["proxima_s"]),
			float(prev["critico_s"])])
	var estado_j: RefCounted = EstadoJogador.new()
	estado_j.call("aplicar_preset_casa_noite")
	var resumo: Dictionary = estado_j.call("resumo_estado")
	_ok("499 estado resumo/preset casa",
		not bool(estado_j.call("necessidades_ativas"))
		and float(resumo["fome"]) >= 85.0
		and resumo.has("multiplicadores"),
		"fome=%.0f hp=%.0f" % [float(resumo["fome"]),
			float(resumo["hp"])])
	var custom: Dictionary = Dificuldade.perfil_customizado(1,
		{"dano_contaminado": 0.65, "recursos": 99.0, "lixo": 5})
	_ok("500 dificuldade perfil customizado",
		absf(float(custom["dano_contaminado"]) - 0.65) < 0.001
		and absf(float(custom["recursos"]) - 2.0) < 0.001
		and not custom.has("lixo"),
		"dano=%.2f recursos=%.2f" % [
			float(custom["dano_contaminado"]),
			float(custom["recursos"])])

	Engine.max_fps = 60
	print("QA_500_SISTEMAS %d/%d falhas=%d" % [total - falhas, total,
		falhas])
	get_tree().quit(1 if falhas > 0 else 0)
