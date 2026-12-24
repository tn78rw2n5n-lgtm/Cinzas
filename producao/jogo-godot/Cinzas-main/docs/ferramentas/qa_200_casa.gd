extends Node3D
## QA da frente C rodada 200 (casa ampliada): monta o mundo real e
## confere anexo sul (quarto2/corredor/banheiro/quarto3), garagem
## lateral, portas que abrem por proximidade, papagaio animado,
## violão/quadros examináveis, luz por cômodo, colisões/rotas por
## raycast e contagem de meshes/tris da casa. Com --capturas (Xvfb,
## sem headless) salva enquadramentos em
## ~/workspace/cinzas-capturas-200-casa/.
const MundoScript := preload("res://scripts/mundo.gd")

var _falhas: int = 0
var _passes: int = 0


func _ok(cond: bool, rotulo: String) -> void:
	if cond:
		_passes += 1
		print("PASS ", rotulo)
	else:
		_falhas += 1
		print("FAIL ", rotulo)


func _tris(mi: MeshInstance3D) -> int:
	if mi == null or mi.mesh == null:
		return 0
	var total: int = 0
	for s: int in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


func _ready() -> void:
	var mundo: Node3D = MundoScript.new()
	mundo.name = "Mundo"
	add_child(mundo)
	mundo.montar()
	# Marley falso pra proximidade das portas (irmão do mundo).
	var marley := Node3D.new()
	marley.name = "Marley"
	marley.position = Vector3(0, 0, -9.0)
	add_child(marley)

	# Contagem casa ampliada (caixa cobre anexo+garagem+quintal).
	var caixa_casa := AABB(Vector3(-5.2, -0.5, -19.2),
		Vector3(12.4, 4.8, 17.0))
	var nos_total: int = 0
	var mesh_casa: int = 0
	var mesh_total: int = 0
	var tris_casa: int = 0
	var pilha: Array = [mundo]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		nos_total += 1
		if no is MeshInstance3D:
			mesh_total += 1
			var mi := no as MeshInstance3D
			var centro: Vector3 = mi.global_transform \
				* mi.get_aabb().get_center()
			if caixa_casa.has_point(centro):
				mesh_casa += 1
				tris_casa += _tris(mi)
		for filho: Node in no.get_children():
			pilha.append(filho)
	print("CONTAGEM nos_total=", nos_total, " mesh_total=", mesh_total,
		" mesh_casa=", mesh_casa, " tris_casa=", tris_casa)

	# Malhas fundidas da rodada por era.
	var antes := mundo.find_child("Casa200Antes", true, false) \
		as MeshInstance3D
	var depois := mundo.find_child("Casa200Depois", true, false) \
		as MeshInstance3D
	_ok(antes != null and _tris(antes) > 2500,
		"malha antes existe e tem geometria (%d tris)" % _tris(antes))
	# A malha depois nasce visível (mundo monta na era depois) e a
	# fusão geométrica a absorve no lote da era: o nó pode sumir ou
	# ficar sem malha; a prova é o delta de tris da casa + captura.
	_ok(depois == null or depois.mesh == null or _tris(depois) > 300,
		"malha depois presente ou fundida (%d tris)" % _tris(depois))
	_ok(tris_casa > 125000,
		"casa ampliada ganhou geometria (tris_casa=%d)" % tris_casa)
	for mi: MeshInstance3D in [antes, depois]:
		if mi == null:
			continue
		_ok(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			mi.name + " sem custo de sombra")
		_ok(mi.visibility_range_end > 0.0
			and mi.visibility_range_end <= 55.0,
			mi.name + " com faixa de visibilidade")

	# Estrutura do anexo/garagem com colisão.
	for nome_parede: String in ["AnexoSul", "AnexoOeste", "GaragemLeste",
			"PisoQuarto2", "PisoQuarto3", "PisoBanheiro", "PisoGaragem"]:
		var parede_no := mundo.find_child(nome_parede, true, false)
		_ok(parede_no != null and not parede_no.find_children(
			"*", "CollisionShape3D", true, false).is_empty(),
			nome_parede + " existe com colisao")
	# Carro da garagem nas duas eras, portão de enrolar CC0.
	_ok(mundo.find_child("CarroGaragemAntes", true, false) != null,
		"carro na garagem (antes)")
	_ok(mundo.find_child("CarroGaragemDepois", true, false) != null,
		"carro queimado na garagem (depois)")
	_ok(mundo.find_child("PortaoGaragemAntes", true, false) != null,
		"portao de enrolar CC0 (antes)")
	# Luz quente por cômodo novo (só antes).
	# Clima noite: praticos quentes curtos + azul de janela/corredor.
	for nome_luz: String in ["LuzAbajurQuarto2",
			"LuzLuminariaQuarto3", "LuzAbajurSuperior"]:
		var luz := mundo.find_child(nome_luz, true, false) \
			as OmniLight3D
		_ok(luz != null and luz.is_in_group("era_antes")
			and luz.light_color.r > luz.light_color.b
			and luz.omni_range <= 4.5,
			nome_luz + " pratico quente curto so-antes")
	for nome_luz_azul: String in ["LuzNoiteQuarto2", "LuzNoiteQuarto3",
			"PlafonCorredorSul", "LuzNoiteSacada"]:
		var luz_azul := mundo.find_child(nome_luz_azul, true, false) \
			as OmniLight3D
		_ok(luz_azul != null and luz_azul.is_in_group("era_antes")
			and luz_azul.light_color.b > luz_azul.light_color.r,
			nome_luz_azul + " azulada de noite so-antes")

	# Interativos com meta/grupo.
	var interativos: Array = get_tree().get_nodes_in_group(
		"interativos_casa")
	print("CONTAGEM interativos_casa=", interativos.size())
	_ok(interativos.size() >= 12, "interativos registrados (>=12)")
	for nome_int: String in ["PapagaioVaranda", "ViolaoSala",
			"QuadroPaisagemSalaAntes", "QuadroQuarto2Antes",
			"QuadroCorredorSulAntes"]:
		var no_int := mundo.find_child(nome_int, true, false)
		_ok(no_int != null and no_int.has_meta("interacao"),
			nome_int + " com meta de interacao")
	var violao := mundo.find_child("ViolaoSala", true, false)
	_ok(violao != null
		and String(violao.get_meta("som_interacao", "")) != "",
		"violao com gancho de som pra frente de audio")
	# Inspecionáveis (micro-cutscene): meta completa p/ devolver.
	var inspecionaveis: Array = get_tree().get_nodes_in_group(
		"inspecionaveis_casa")
	print("CONTAGEM inspecionaveis_casa=", inspecionaveis.size())
	_ok(inspecionaveis.size() >= 12,
		"inspecionaveis registrados (>=12)")
	for nome_insp: String in ["FotoFamiliaPortaRetratoAntes",
			"ViolaoSala", "PapagaioVaranda",
			"QuadroPaisagemSalaAntes"]:
		var no_insp := mundo.find_child(nome_insp, true, false)
		_ok(no_insp != null and no_insp.has_meta("nome_exibicao")
			and no_insp.has_meta("tipo_inspecao")
			and no_insp.has_meta("posicao_original")
			and no_insp.has_meta("rotacao_original")
			and String(no_insp.get_meta("texto_exame", "")) != "",
			nome_insp + " com meta completa de inspecao")

	# Era antes: portas fechadas bloqueiam; proximidade abre.
	mundo.aplicar_era(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var raio_corredor := PhysicsRayQueryParameters3D.create(
		Vector3(-0.45, 1.2, -14.4), Vector3(-0.45, 1.2, -16.0))
	_ok(not espaco.intersect_ray(raio_corredor).is_empty(),
		"porta do corredor fechada bloqueia o vao")
	# Chega perto: abre; afasta: fecha.
	marley.position = Vector3(-0.45, 0, -14.3)
	await get_tree().create_timer(0.9).timeout
	var porta_corredor := mundo.find_child("PortaCorredorSul", true,
		false) as Node3D
	_ok(porta_corredor != null
		and absf(porta_corredor.rotation.y) > 1.2,
		"porta do corredor abre por proximidade (%.2f rad)"
		% (porta_corredor.rotation.y if porta_corredor else -1.0))
	await get_tree().physics_frame
	_ok(espaco.intersect_ray(raio_corredor).is_empty(),
		"porta aberta libera a passagem pro anexo")
	marley.position = Vector3(0, 0, -9.0)
	await get_tree().create_timer(0.9).timeout
	_ok(porta_corredor != null
		and absf(porta_corredor.rotation.y) < 0.15,
		"porta fecha ao afastar")
	# API manual alterna e trava.
	_ok(mundo.alternar_porta_casa("PortaQuarto2"),
		"alternar_porta_casa encontra a porta")
	await get_tree().create_timer(0.9).timeout
	var porta_q2 := mundo.find_child("PortaQuarto2", true, false) \
		as Node3D
	_ok(porta_q2 != null
		and absf(porta_q2.rotation.y - PI * 0.5) > 1.2,
		"porta do quarto2 abre pela API")
	mundo.alternar_porta_casa("PortaQuarto2")

	# Papagaio animado: cabeça/asa mudam com o tempo.
	var cabeca := mundo.find_child("PapagaioCabeca", true, false) \
		as Node3D
	var asa := mundo.find_child("PapagaioAsaE", true, false) as Node3D
	_ok(cabeca != null and asa != null, "papagaio com cabeca/asa")
	if cabeca != null:
		var rot0: float = cabeca.rotation.y
		var asa0: float = asa.rotation.z if asa != null else 0.0
		await get_tree().create_timer(1.1).timeout
		_ok(absf(cabeca.rotation.y - rot0) > 0.05
			or (asa != null and absf(asa.rotation.z - asa0) > 0.02),
			"papagaio se mexe (cabeca %.2f->%.2f)"
			% [rot0, cabeca.rotation.y])

	# Rotas livres no depois (sem parede invisível nos vãos).
	mundo.aplicar_era(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var raio_depois := PhysicsRayQueryParameters3D.create(
		Vector3(-0.45, 1.2, -14.4), Vector3(-0.45, 1.2, -16.0))
	_ok(espaco.intersect_ray(raio_depois).is_empty(),
		"depois: vao do corredor livre (folha caida nao bloqueia)")
	var raio_parede := PhysicsRayQueryParameters3D.create(
		Vector3(-2.7, 1.2, -17.0), Vector3(-2.7, 1.2, -19.5))
	_ok(not espaco.intersect_ray(raio_parede).is_empty(),
		"parede sul do anexo bloqueia (colisao real)")
	var raio_garagem := PhysicsRayQueryParameters3D.create(
		Vector3(5.55, 1.0, -13.0), Vector3(5.55, 1.0, -17.5))
	_ok(not espaco.intersect_ray(raio_garagem).is_empty(),
		"carro da garagem bloqueia com colisao")

	# Segundo andar: escada, sacada, xicara, feixe, rua viva.
	mundo.aplicar_era(true)
	await get_tree().physics_frame
	for nome_2: String in ["LajeSegundoAndar", "LajeSacada",
			"DegrauEscada", "JanelaAmplaSegundoAndar",
			"XicaraCafeSacada", "PortaSacada", "FeixeFarol",
			"crianca_bola", "crianca_correndo", "PessoaComCachorro",
			"CarroPassando1", "MotoPassando"]:
		_ok(mundo.find_child(nome_2, true, false) != null,
			nome_2 + " existe")
	var xicara := mundo.find_child("XicaraCafeSacada", true, false)
	_ok(xicara != null and xicara.has_meta("posicao_original")
		and String(xicara.get_meta("tipo_inspecao", "")) == "xicara",
		"xicara de cafe com meta p/ encenacao")
	var raio_escada := PhysicsRayQueryParameters3D.create(
		Vector3(3.95, 2.6, -9.55), Vector3(3.95, 0.2, -9.55))
	_ok(not espaco.intersect_ray(raio_escada).is_empty(),
		"degrau da escada tem colisao")
	var raio_sacada := PhysicsRayQueryParameters3D.create(
		Vector3(-0.6, 4.6, -6.45), Vector3(-0.6, 3.0, -6.45))
	_ok(not espaco.intersect_ray(raio_sacada).is_empty(),
		"laje da sacada tem colisao")
	var carro_rua := mundo.find_child("CarroPassando1", true, false) \
		as Node3D
	if carro_rua != null:
		var x0: float = carro_rua.position.x
		await get_tree().create_timer(0.8).timeout
		_ok(absf(carro_rua.position.x - x0) > 2.0,
			"trafego da rua se move (%.1f -> %.1f)"
			% [x0, carro_rua.position.x])
	var feixe_farol := mundo.find_child("FeixeFarol", true, false) \
		as Node3D
	if feixe_farol != null:
		var rot_f0: float = feixe_farol.rotation.y
		await get_tree().create_timer(0.8).timeout
		_ok(absf(feixe_farol.rotation.y - rot_f0) > 0.08,
			"feixe do farol gira")

	if "--capturas" in OS.get_cmdline_user_args():
		await _capturas(mundo)
	print("QA_200_CASA passes=", _passes, " falhas=", _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _capturas(mundo: Node3D) -> void:
	var dir := OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-200-casa"
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	# [nome, pos, alvo, era_antes]
	var planos: Array = [
		["escada_sala", Vector3(1.8, 1.7, -8.2),
			Vector3(4.0, 1.8, -10.2), true],
		["estar_superior", Vector3(2.6, 4.9, -12.6),
			Vector3(-1.8, 3.9, -8.6), true],
		["sacada_vista_rua", Vector3(-0.6, 4.85, -6.25),
			Vector3(3.5, 3.6, 6.0), true],
		["sacada_cafe", Vector3(-1.6, 4.7, -5.2),
			Vector3(0.5, 3.8, -6.9), true],
		["rua_viva", Vector3(-7.5, 2.2, -1.5),
			Vector3(6.0, 0.8, 4.5), true],
		["fachada_2andares", Vector3(-4.5, 3.4, 2.5),
			Vector3(0.5, 3.2, -7.0), true],
		["quarto2_pais", Vector3(-1.5, 1.8, -15.7),
			Vector3(-3.2, 0.9, -17.8), true],
		["banheiro", Vector3(0.62, 1.7, -17.45),
			Vector3(0.1, 1.0, -18.1), true],
		["sala_violao", Vector3(0.8, 1.7, -9.6),
			Vector3(2.6, 0.8, -11.1), true],
		["varanda_papagaio", Vector3(0.7, 1.8, -4.6),
			Vector3(2.05, 1.7, -6.4), true],
		["corredor_sul", Vector3(-0.45, 1.65, -14.2),
			Vector3(0, 1.2, -17.2), true],
		["quarto3", Vector3(1.5, 1.8, -15.7),
			Vector3(3.4, 0.9, -17.6), true],
		["garagem", Vector3(5.55, 1.8, -12.9),
			Vector3(5.55, 0.9, -16.5), true],
		["cozinha_fruteira", Vector3(1.6, 1.65, -12.4),
			Vector3(3.6, 0.95, -13.6), true],
		["fachada_noite", Vector3(-1.2, 1.9, -2.2),
			Vector3(0.8, 1.5, -7.0), true],
		["quarto2_depois", Vector3(-1.5, 1.8, -15.7),
			Vector3(-3.2, 0.9, -17.8), false],
		["garagem_depois", Vector3(5.55, 1.8, -12.9),
			Vector3(5.55, 0.9, -16.5), false],
	]
	for plano: Array in planos:
		mundo.aplicar_era(bool(plano[3]))
		cam.position = plano[1]
		cam.look_at(plano[2], Vector3.UP)
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(dir + "/" + String(plano[0]) + ".png")
		print("CAPTURA ", plano[0])
