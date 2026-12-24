extends Node3D
## QA da onda 2 casa/cenário (itens 351-425): monta o mundo real e
## confere luz azul de janela + práticos curtos sem sombra, tecido
## da casa, inspecionáveis novos com meta/item_500, animações
## (pêndulo, disco, móbile, ventilador, gato, skate, ônibus),
## colisões novas por raycast, malhas fundidas por era com faixa
## e contagem de meshes/tris da casa. Com --capturas (Xvfb, sem
## headless) salva enquadramentos em
## ~/workspace/cinzas-capturas-500-casa/.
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
	var t0: int = Time.get_ticks_msec()
	mundo.montar()
	print("CONTAGEM montar_ms=", Time.get_ticks_msec() - t0)
	var marley := Node3D.new()
	marley.name = "Marley"
	marley.position = Vector3(0, 0, -9.0)
	add_child(marley)

	# Contagem casa (mesma caixa do qa_200_casa, teto mais alto p/
	# incluir o 2º andar inteiro).
	var caixa_casa := AABB(Vector3(-5.2, -0.5, -19.2),
		Vector3(12.4, 7.6, 17.0))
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
	# Teto folgado: outras frentes da onda somam meshes no mesmo
	# mundo; o delta desta frente está medido no doc (1112->1158).
	_ok(mesh_total <= 1450,
		"meshes do mundo sob teto (mesh_total=%d)" % mesh_total)

	# Malhas fundidas da onda por era + tecido.
	for nome_malha: String in ["Casa500Antes", "Casa500Sempre",
			"Casa500Depois", "Casa500TecidoAntes",
			"Casa500TecidoDepois"]:
		var mi500 := mundo.find_child(nome_malha, true, false) \
			as MeshInstance3D
		_ok(mi500 != null and _tris(mi500) > 120,
			nome_malha + " existe com geometria (%d tris)"
			% _tris(mi500))
		if mi500 != null:
			_ok(mi500.cast_shadow
				== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				nome_malha + " sem custo de sombra")
			_ok(mi500.visibility_range_end > 0.0
				and mi500.visibility_range_end <= 70.0,
				nome_malha + " com faixa de visibilidade")
	var tecido_mi := mundo.find_child("Casa500TecidoAntes", true,
		false) as MeshInstance3D
	_ok(tecido_mi != null
		and tecido_mi.material_override is ShaderMaterial,
		"tecido da casa com shader proprio")

	# Luz: spots azuis de janela + práticos curtos sem sombra.
	for nome_spot: String in ["SpotAzulJanelaSala",
			"SpotAzulJanelaQuarto"]:
		var spot := mundo.find_child(nome_spot, true, false) \
			as SpotLight3D
		_ok(spot != null and spot.is_in_group("era_antes")
			and spot.light_color.b > spot.light_color.r
			and not spot.shadow_enabled
			and spot.spot_angle <= 36.0,
			nome_spot + " azul, fechado, sem sombra, so-antes")
	for nome_feixe: String in ["FeixeAzulJanelaSala",
			"FeixeAzulJanelaQuarto"]:
		_ok(mundo.find_child(nome_feixe, true, false) != null,
			nome_feixe + " existe")
	var luzes500: Array = get_tree().get_nodes_in_group("luzes_500")
	print("CONTAGEM luzes_500=", luzes500.size())
	_ok(luzes500.size() >= 7 and luzes500.size() <= 9,
		"orcamento de luzes novas (%d)" % luzes500.size())
	for luz_no: Node in luzes500:
		var luz := luz_no as Light3D
		_ok(luz != null and not luz.shadow_enabled,
			luz_no.name + " sem sombra")
		if luz is OmniLight3D:
			_ok((luz as OmniLight3D).omni_range <= 4.5,
				luz_no.name + " alcance curto")

	# Inspecionáveis novos: meta completa + item_500 na faixa.
	var casa500: Array = get_tree().get_nodes_in_group("casa_500")
	print("CONTAGEM casa_500=", casa500.size())
	_ok(casa500.size() >= 14,
		"nos da onda registrados (%d)" % casa500.size())
	for nome_insp: String in ["RelogioCucoCozinha", "VitrolaSala",
			"RedeSala", "PlantaSala500", "AdegaCozinha500",
			"CadernoDesenho500", "PortaJoias500", "MobileQuarto3",
			"MuralCortica500", "EscrivaninhaSuperior500",
			"BancadaGaragem500", "VentiladorGaragem500",
			"ChurrasqueiraQuintal500", "CasinhaCachorro500",
			"GatoMuro500", "SinoVento500"]:
		var no_insp := mundo.find_child(nome_insp, true, false)
		_ok(no_insp != null and no_insp.has_meta("item_500")
			and int(no_insp.get_meta("item_500")) >= 351
			and int(no_insp.get_meta("item_500")) <= 425
			and no_insp.has_meta("nome_exibicao")
			and no_insp.has_meta("posicao_original")
			and String(no_insp.get_meta("texto_exame", "")) != "",
			nome_insp + " inspecionavel com item_500 e meta")
	var sino := mundo.find_child("SinoVento500", true, false)
	_ok(sino != null
		and String(sino.get_meta("som_interacao", "")) != "",
		"sino com gancho de som pra frente de audio")
	for nome_rua: String in ["senhor_jornal_500", "SkateRua500",
			"EntregaBike500", "OnibusRua500", "JanelaTVVizinha500",
			"MariposasPoste500", "LuzTopoFarol500", "CeuNoite500",
			"PipaFio500", "CachorroRua500", "LuzinhasQuintal500"]:
		_ok(mundo.find_child(nome_rua, true, false) != null,
			nome_rua + " existe na rua viva")

	# Animação na era antes: pêndulo/disco/skate/ônibus se mexem.
	mundo.aplicar_era(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var pendulo := mundo.find_child("PenduloCuco", true, false) \
		as Node3D
	var disco := mundo.find_child("DiscoVitrola", true, false) \
		as Node3D
	var skate := mundo.find_child("SkateRua500", true, false) \
		as Node3D
	var onibus := mundo.find_child("OnibusRua500", true, false) \
		as Node3D
	var entrega := mundo.find_child("EntregaBike500", true, false) \
		as Node3D
	_ok(pendulo != null and disco != null and skate != null
		and onibus != null and entrega != null,
		"animados da onda existem")
	if pendulo != null and disco != null:
		var rot_p0: float = pendulo.rotation.z
		var rot_d0: float = disco.rotation.y
		var x_sk0: float = skate.position.x
		var x_on0: float = onibus.position.x
		var x_en0: float = entrega.position.x
		var pendulo_max: float = absf(rot_p0)
		for amostra: int in 9:
			await get_tree().create_timer(0.16).timeout
			pendulo_max = maxf(pendulo_max,
				absf(pendulo.rotation.z))
		_ok(pendulo_max > 0.18,
			"pendulo balanca (%.2f->%.2f)"
			% [rot_p0, pendulo.rotation.z])
		_ok(absf(disco.rotation.y - rot_d0) > 0.5,
			"disco da vitrola gira")
		_ok(absf(skate.position.x - x_sk0) > 0.4,
			"skate se desloca na calcada")
		_ok(absf(onibus.position.x - x_on0) > 2.0,
			"onibus passa na avenida")
		_ok(absf(entrega.position.x - x_en0) > 1.0,
			"entregador pedala")

	# Colisões novas bloqueiam; rota da entrada segue livre.
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	for raio_d: Array in [
			[Vector3(2.55, 0.8, -6.9), Vector3(2.55, 0.8, -8.6),
				"planta da sala bloqueia"],
			[Vector3(5.6, 0.7, -14.3), Vector3(6.5, 0.7, -14.3),
				"bancada da garagem bloqueia"],
			[Vector3(-3.85, 0.8, -2.9), Vector3(-3.85, 0.8, -4.2),
				"churrasqueira bloqueia"],
			[Vector3(3.35, 0.5, -3.0), Vector3(3.35, 0.5, -4.4),
				"casinha bloqueia"],
			[Vector3(0.9, 0.6, -3.4), Vector3(0.9, 0.6, -5.0),
				"mesa do quintal bloqueia"]]:
		var raio := PhysicsRayQueryParameters3D.create(
			raio_d[0], raio_d[1])
		_ok(not espaco.intersect_ray(raio).is_empty(),
			String(raio_d[2]))
	var raio_entrada := PhysicsRayQueryParameters3D.create(
		Vector3(-1.08, 1.1, -5.2), Vector3(-1.08, 1.1, -6.6))
	_ok(espaco.intersect_ray(raio_entrada).is_empty(),
		"caminho da porta livre (sem parede invisivel)")

	# Era depois: inspecionáveis somem, malha depois aparece.
	mundo.aplicar_era(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var cuco := mundo.find_child("RelogioCucoCozinha", true, false) \
		as Node3D
	_ok(cuco != null and not cuco.visible,
		"depois: cuco some com a era antes")
	var depois500 := mundo.find_child("Casa500Depois", true, false) \
		as Node3D
	_ok(depois500 != null and depois500.visible,
		"depois: malha da onda visivel")

	if "--capturas" in OS.get_cmdline_user_args() \
			or "--capturas-faltantes" in OS.get_cmdline_user_args():
		await _capturas(mundo)
	print("QA_500_CASA passes=", _passes, " falhas=", _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _capturas(mundo: Node3D) -> void:
	var dir := OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-500-casa"
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	var planos: Array = [
		["sala_azul_voil", Vector3(0.3, 1.85, -9.1),
			Vector3(-3.1, 1.5, -7.2), true],
		["sala_rede_vitrola", Vector3(0.4, 1.7, -8.3),
			Vector3(-3.6, 1.0, -9.6), true],
		["cozinha_cuco_adega", Vector3(2.2, 1.75, -12.6),
			Vector3(1.2, 1.5, -14.8), true],
		["quarto_marley_azul", Vector3(-1.7, 1.7, -11.6),
			Vector3(-3.9, 1.1, -13.4), true],
		["quarto_pais_blackout", Vector3(-1.4, 1.8, -15.8),
			Vector3(-3.1, 1.0, -17.9), true],
		["quarto3_mobile_mural", Vector3(1.6, 1.9, -15.9),
			Vector3(2.9, 1.6, -16.9), true],
		["garagem_bancada", Vector3(5.5, 1.75, -12.9),
			Vector3(6.0, 0.9, -15.2), true],
		["quintal_luzinhas", Vector3(-1.1, 2.1, -1.6),
			Vector3(0.6, 1.2, -6.2), true],
		["quintal_churras_casinha", Vector3(-0.6, 2.0, -2.2),
			Vector3(-3.6, 0.8, -4.4), true],
		["sacada_arandela_ervas", Vector3(-2.2, 4.85, -5.3),
			Vector3(1.4, 4.2, -7.0), true],
		["estar_superior_mesa", Vector3(-0.4, 4.9, -10.8),
			Vector3(1.6, 4.2, -7.6), true],
		["rua_viva_500", Vector3(-9.5, 2.4, -1.2),
			Vector3(7.0, 1.0, 5.0), true],
		["fachada_gato_sino", Vector3(-4.6, 2.0, -0.6),
			Vector3(-1.2, 1.6, -6.8), true],
		["sala_depois_500", Vector3(1.6, 1.8, -10.6),
			Vector3(-3.1, 1.2, -7.4), false],
	]
	for plano: Array in planos:
		if "--capturas-faltantes" in OS.get_cmdline_user_args() \
				and FileAccess.file_exists(
					dir + "/" + String(plano[0]) + ".png"):
			continue
		mundo.aplicar_era(bool(plano[3]))
		cam.position = plano[1]
		cam.look_at(plano[2], Vector3.UP)
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(dir + "/" + String(plano[0]) + ".png")
		print("CAPTURA ", plano[0])
