extends Node3D
## QA numerico/estrutural da frente audio/camera/HUD/performance/
## acessibilidade (12 melhorias novas pos-77). Uso:
##   godot --headless --path . res://docs/ferramentas/qa_50b_sistemas.tscn
const Audio := preload("res://scripts/audio_sintetico.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Hud := preload("res://scripts/hud.gd")
const ConfigScript := preload("res://scripts/configuracoes.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")

var falhas: int = 0


func _ok(nome: String, cond: bool, detalhe: String) -> void:
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1


func _rms_pico(stream: AudioStreamWAV) -> Vector2:
	var dados: PackedByteArray = stream.data
	var n: int = dados.size() / 2
	var soma: float = 0.0
	var pico: float = 0.0
	for i: int in n:
		var v: float = float(dados.decode_s16(i * 2)) / 32767.0
		soma += v * v
		pico = maxf(pico, absf(v))
	return Vector2(sqrt(soma / maxf(float(n), 1.0)), pico)


func _ready() -> void:
	# ---- 1. Chuva na telha: loop localizado novo ----
	var chuva: AudioStreamWAV = Audio.chuva_telha_local()
	var rp: Vector2 = _rms_pico(chuva)
	_ok("chuva_telha loop", chuva.loop_mode != AudioStreamWAV.LOOP_DISABLED
		and chuva.get_length() > 10.0 and rp.x > 0.01 and rp.y < 0.6,
		"dur=%.1fs rms=%.3f pico=%.3f" % [chuva.get_length(), rp.x, rp.y])
	var emissor: AudioStreamPlayer3D = Audio.criar_emissor_localizado(
		"chuva_telha", Vector3(0, 3, 0))
	_ok("chuva_telha emissor casa", emissor != null
		and String(emissor.get("tipo")) == "chuva_telha"
		and emissor.bus == Audio.bus_interior(),
		"bus=%s alcance=%.0f" % [emissor.bus, float(emissor.get("alcance"))])
	add_child(emissor)

	# ---- 2. Rangido de movel sentar/levantar ----
	var sentar: AudioStreamWAV = Audio.rangido_movel(true, 0)
	var levantar: AudioStreamWAV = Audio.rangido_movel(false, 1)
	var rp_s: Vector2 = _rms_pico(sentar)
	_ok("rangido_movel", sentar.get_length() > 0.6 and rp_s.x > 0.005
		and rp_s.y <= 0.92 and sentar.data != levantar.data,
		"dur=%.2fs rms=%.3f pico=%.3f distinto=%s" % [
			sentar.get_length(), rp_s.x, rp_s.y,
			str(sentar.data != levantar.data)])

	# ---- 3. Colher no prato ----
	var colher0: AudioStreamWAV = Audio.colher_prato(0)
	var colher2: AudioStreamWAV = Audio.colher_prato(2)
	var rp_c: Vector2 = _rms_pico(colher0)
	_ok("colher_prato", colher0.get_length() > 0.8 and rp_c.x > 0.002
		and rp_c.y <= 0.92 and colher0.data != colher2.data
		and colher0.data != Audio.louca_casa(0).data,
		"dur=%.2fs rms=%.4f pico=%.3f" % [
			colher0.get_length(), rp_c.x, rp_c.y])

	# ---- 4/5. Camera: cinematografico + teto ----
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
	rig.call("definir_enquadramento_cinematografico", true, 1.0)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera cinematografica tercos",
		float(rig.call("peso_cinematografico")) > 0.99
		and absf(camera.position.x - 0.28) < 0.01,
		"peso=%.2f x=%.3f y=%.3f" % [
			float(rig.call("peso_cinematografico")),
			camera.position.x, camera.position.y])
	rig.call("definir_enquadramento_cinematografico", false)
	for i: int in 90:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera cinematografica sai limpo",
		absf(camera.position.x) < 0.001,
		"x=%.4f" % camera.position.x)
	rig.call("definir_teto", 2.2)
	rig.set("_pitch", -0.85)
	rig.set("_pitch_alvo", -0.85)
	for i: int in 30:
		rig.call("_process", 1.0 / 60.0)
	_ok("camera respeita teto baixo",
		camera.global_position.y <= 2.2 - 0.25 + 0.01,
		"cam_y=%.3f limite=%.2f pitch=%.3f" % [
			camera.global_position.y, 1.95, float(rig.get("_pitch"))])
	rig.call("definir_teto", -INF)

	# ---- 6. Reduzir tremor: persiste + seletor na HUD ----
	var cfg: Node = ConfigScript.new()
	cfg.set("caminho_arquivo", "user://qa_50b_config.json")
	cfg.set("caminho_legado", "user://qa_50b_config.cfg")
	add_child(cfg)
	cfg.call("definir_reduzir_tremor", true)
	var cfg2: Node = ConfigScript.new()
	cfg2.set("caminho_arquivo", "user://qa_50b_config.json")
	cfg2.set("caminho_legado", "user://qa_50b_config.cfg")
	add_child(cfg2)
	_ok("reduzir_tremor persiste", bool(cfg2.get("reduzir_tremor")),
		"lido=%s" % str(cfg2.get("reduzir_tremor")))

	# ---- 7. Vibracao por evento com cooldown ----
	cfg.call("definir_vibracao", true)
	var v1: bool = bool(cfg.call("vibrar_evento", "pisada"))
	var v2: bool = bool(cfg.call("vibrar_evento", "pisada"))
	var v3: bool = bool(cfg.call("vibrar_evento", "impacto"))
	cfg.call("definir_vibracao", false)
	var v4: bool = bool(cfg.call("vibrar_evento", "grave"))
	_ok("vibracao evento cooldown", v1 and not v2 and v3 and not v4
		and int(cfg.get("vibracoes_evento")) == 2,
		"pisada=%s repetida=%s impacto=%s desligada=%s total=%d" % [
			str(v1), str(v2), str(v3), str(v4),
			int(cfg.get("vibracoes_evento"))])

	# ---- 8. Economia de tela (pausa/menu) ----
	cfg.call("definir_economia_tela", true)
	var fps_pausa: int = Engine.max_fps
	cfg.call("definir_economia_tela", false)
	_ok("economia tela pausa", fps_pausa == 30 and Engine.max_fps == 60,
		"pausa=%d volta=%d" % [fps_pausa, Engine.max_fps])

	# ---- 9. HUD contraste adaptativo + seletor tremor ----
	var alfa_claro: float = Hud.alfa_fundo_legenda(
		Color.html("#ffd98a"), 40)
	var alfa_rubrica: float = Hud.alfa_fundo_legenda(
		Color.html("#d8d0be"), 40)
	var alfa_longa: float = Hud.alfa_fundo_legenda(
		Color.html("#ffd98a"), 140)
	_ok("legenda contraste adaptativo",
		alfa_rubrica > alfa_claro and alfa_longa > alfa_claro
		and alfa_claro >= 0.62 and alfa_rubrica <= 0.90,
		"claro=%.2f rubrica=%.2f longa=%.2f" % [
			alfa_claro, alfa_rubrica, alfa_longa])
	var hud: CanvasLayer = Hud.new()
	add_child(hud)
	hud.call("montar")
	hud.call("mostrar_legenda", "MARLEY: Cheguei, mae.")
	var alfa_aplicado: float = float(hud.get("_legenda_alfa_fundo"))
	var painel: VBoxContainer = hud.call(
		"criar_painel_acessibilidade", true, true, false)
	add_child(painel)
	var tem_tremor: bool = false
	for no: Node in painel.get_children():
		if no is Button and String((no as Button).text).contains(
				"tremor"):
			tem_tremor = true
	_ok("hud legenda aplicada + seletor tremor",
		absf(alfa_aplicado - alfa_claro) < 0.02 and tem_tremor,
		"alfa=%.2f seletor=%s" % [alfa_aplicado, str(tem_tremor)])

	# ---- 10. Save com metadados de checkpoint ----
	var caminho: String = "user://qa_50b_checkpoint.json"
	Salvamento.apagar(caminho)
	var meta: Dictionary = {"rotulo": "Casa — jantar", "capitulo": 0,
		"miniatura": "user://miniaturas/casa.png", "tempo_s": 754}
	var erro: Error = Salvamento.salvar_com_metadados(caminho,
		{"pos": [1.0, 2.0]}, 1, meta)
	# Segunda gravacao gera backup; corrompe o principal de proposito.
	Salvamento.salvar_com_metadados(caminho, {"pos": [3.0, 4.0]}, 1, meta)
	var arq := FileAccess.open(caminho, FileAccess.WRITE)
	arq.store_string("corrompido")
	arq.close()
	var lido: Dictionary = Salvamento.ler_metadados(caminho)
	var completo: Dictionary = Salvamento.carregar(caminho)
	_ok("save metadados checkpoint", erro == OK and bool(lido["ok"])
		and String(lido["origem"]) == "backup"
		and String((lido["metadados"] as Dictionary)["rotulo"]) \
			== "Casa — jantar"
		and int(lido["versao"]) == 1 and int(lido["salvo_em"]) > 0
		and bool(completo["ok"]),
		"origem=%s rotulo=%s salvo_em=%d" % [String(lido["origem"]),
			String((lido["metadados"] as Dictionary).get("rotulo", "")),
			int(lido["salvo_em"])])
	Salvamento.apagar(caminho)

	# ---- 11. LOD objetos pequenos da casa ----
	var otim: Node = Otimizacao.new()
	add_child(otim)
	var livro := MeshInstance3D.new()
	livro.mesh = BoxMesh.new()
	add_child(livro)
	otim.call("definir_nivel", 1)
	otim.call("registrar_objeto_casa", livro, 10.0)
	var corte_media: float = livro.visibility_range_end
	var margem: float = livro.visibility_range_end_margin
	otim.call("definir_nivel", 0)
	_ok("lod objeto casa por nivel",
		absf(corte_media - 8.0) < 0.01 and margem > 1.0
		and absf(livro.visibility_range_end - 5.5) < 0.01,
		"media=%.1f margem=%.2f baixa=%.1f" % [
			corte_media, margem, livro.visibility_range_end])

	# ---- 12. Pool de poeira da casa ----
	var p1: GPUParticles3D = otim.call("obter_poeira_casa",
		Vector3(1, 1, 1))
	var p2: GPUParticles3D = otim.call("obter_poeira_casa",
		Vector3(2, 1, 1))
	var devolveu: bool = bool(otim.call("devolver_poeira_casa", p1))
	var p3: GPUParticles3D = otim.call("obter_poeira_casa",
		Vector3(3, 1, 1))
	_ok("pool poeira casa reusa",
		p1 != null and p2 != null and p1 != p2 and devolveu
		and p3 == p1 and p3.amount == 18
		and p3.global_position == Vector3(3, 1, 1),
		"distintos=%s reuso=%s amount=%d" % [
			str(p1 != p2), str(p3 == p1), p3.amount])

	print("QA_50B_SISTEMAS falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
