extends Node
## FERRAMENTA DE MEDIÇÃO (Frente E) — fora do caminho de runtime: nada no
## jogo carrega este arquivo. Mede custo de renderização/CPU por ponto de
## câmera (menu/spawn/rua/mercado/prólogo) em cada nível de qualidade.
##
## Como rodar (Godot 4.3 headless = CPU de script/física, sem GPU;
## Xvfb+opengl3 = draw calls/triângulos reais do Compatibility em
## llvmpipe — NÃO é o iPhone 13, serve pra validar as estimativas):
##   Godot --headless --path . res://docs/ferramentas/medicao.tscn
##   xvfb-run Godot --rendering-driver opengl3 --path . \
##       res://docs/ferramentas/medicao.tscn -- otimizar
## Sem o argumento "otimizar": mede o estado puro (antes).
## Com "otimizar": instancia scripts/otimizacao.gd (se existir), chama
## iniciar(cena) + definir_nivel(n) e mede o depois com o mesmo harness.
##
## Saída: linhas "MEDICAO {json}" no stdout, uma por ponto×nível, mais
## "MEDICAO_CENA {json}" com totais da cena (nós/materiais/texturas/...).

var _otimizar: bool = false
var _cache_tris: Dictionary = {}  # Mesh -> triângulos por instância


func _ready() -> void:
	_otimizar = "otimizar" in OS.get_cmdline_user_args()
	# Sem teto de FPS: o tempo de frame medido é o custo real do harness.
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_medir_tudo()


func _tris_da_malha(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	if _cache_tris.has(mesh):
		return int(_cache_tris[mesh])
	var tris: int = mesh.get_faces().size() / 3
	_cache_tris[mesh] = tris
	return tris


func _bytes_textura(tex: Texture2D) -> int:
	if tex == null:
		return 0
	if tex is ImageTexture:
		var img: Image = (tex as ImageTexture).get_image()
		if img != null:
			# get_data() já inclui a cadeia de mipmaps quando gerada.
			return img.get_data().size()
	# NoiseTexture2D e afins: estima RGBA8 + mipmaps (+33%).
	return int(float(tex.get_width() * tex.get_height() * 4) * 1.33)


func _coletar_materiais(raiz: Node) -> Dictionary:
	var materiais: Dictionary = {}  # Material -> true
	var texturas: Dictionary = {}   # Texture2D -> bytes
	for no: Node in raiz.find_children("*", "GeometryInstance3D", true, false):
		var gi := no as GeometryInstance3D
		if gi.material_override != null:
			materiais[gi.material_override] = true
		if gi is MeshInstance3D:
			var mi := gi as MeshInstance3D
			for s: int in mi.get_surface_override_material_count():
				var m: Material = mi.get_surface_override_material(s)
				if m != null:
					materiais[m] = true
			if mi.mesh != null:
				for s: int in mi.mesh.get_surface_count():
					var m2: Material = mi.mesh.surface_get_material(s)
					if m2 != null:
						materiais[m2] = true
		if gi is MultiMeshInstance3D:
			var mmi := gi as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.mesh != null:
				for s: int in mmi.multimesh.mesh.get_surface_count():
					var m3: Material = mmi.multimesh.mesh.surface_get_material(s)
					if m3 != null:
						materiais[m3] = true
	for no: Node in raiz.find_children("*", "GPUParticles3D", true, false):
		var p := no as GPUParticles3D
		for passe: int in p.draw_passes:
			var mesh: Mesh = p.get_draw_pass_mesh(passe)
			if mesh != null:
				for s: int in mesh.get_surface_count():
					var m4: Material = mesh.surface_get_material(s)
					if m4 != null:
						materiais[m4] = true
	var slots: Array[String] = ["albedo_texture", "metallic_texture",
		"roughness_texture", "emission_texture", "normal_texture",
		"ao_texture", "heightmap_texture", "refraction_texture",
		"rim_texture", "clearcoat_texture", "anisotropy_texture",
		"detail_albedo", "detail_normal", "backlight_texture"]
	var duplo_lado: int = 0
	var transparentes: int = 0
	for mat: Material in materiais.keys():
		if mat is BaseMaterial3D:
			var bm := mat as BaseMaterial3D
			if bm.cull_mode == BaseMaterial3D.CULL_DISABLED:
				duplo_lado += 1
			if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				transparentes += 1
			for slot: String in slots:
				var tex: Texture2D = bm.get(slot) as Texture2D
				if tex != null and not texturas.has(tex):
					texturas[tex] = _bytes_textura(tex)
	var bytes_tex: int = 0
	for b: int in texturas.values():
		bytes_tex += b
	return {
		"materiais_unicos": materiais.size(),
		"materiais_duplo_lado": duplo_lado,
		"materiais_transparentes": transparentes,
		"texturas_unicas": texturas.size(),
		"texturas_bytes_est": bytes_tex,
	}


func _totais_cena(raiz: Node, rotulo: String) -> Dictionary:
	var contagem: Dictionary = {}
	var instancias_mm: int = 0
	var instancias_mm_visiveis: int = 0
	var tris_malhas_unicas: int = 0
	var malhas_vistas: Dictionary = {}
	var luzes: Array = []
	var particulas_total: int = 0
	var sistemas_particulas: int = 0
	var todos: Array[Node] = raiz.find_children("*", "", true, false)
	todos.append(raiz)
	for no: Node in todos:
		var classe: String = no.get_class()
		contagem[classe] = int(contagem.get(classe, 0)) + 1
		if no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if mmi.multimesh != null:
				instancias_mm += mmi.multimesh.instance_count
				var vis: int = mmi.multimesh.visible_instance_count
				instancias_mm_visiveis += vis if vis >= 0 else mmi.multimesh.instance_count
				if mmi.multimesh.mesh != null and not malhas_vistas.has(mmi.multimesh.mesh):
					malhas_vistas[mmi.multimesh.mesh] = true
					tris_malhas_unicas += _tris_da_malha(mmi.multimesh.mesh)
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.mesh != null and not malhas_vistas.has(mi.mesh):
				malhas_vistas[mi.mesh] = true
				tris_malhas_unicas += _tris_da_malha(mi.mesh)
		if no is Light3D:
			var luz := no as Light3D
			luzes.append({
				"nome": luz.name, "classe": classe,
				"sombra": luz.shadow_enabled,
				"visivel": luz.is_visible_in_tree(),
				"energia": snappedf(luz.light_energy, 0.01),
			})
		if no is GPUParticles3D:
			var p := no as GPUParticles3D
			sistemas_particulas += 1
			if p.emitting and p.is_visible_in_tree():
				particulas_total += int(float(p.amount) * p.amount_ratio)
	var dados: Dictionary = {
		"cena": rotulo,
		"nos_total": todos.size(),
		"por_classe": contagem,
		"multimesh_instancias": instancias_mm,
		"multimesh_instancias_visiveis": instancias_mm_visiveis,
		"malhas_unicas": malhas_vistas.size(),
		"tris_malhas_unicas": tris_malhas_unicas,
		# Estimativa grosseira: vértice pos+normal+uv = 32B, sem índice.
		"malhas_bytes_est": tris_malhas_unicas * 3 * 32,
		"luzes": luzes,
		"sistemas_particulas": sistemas_particulas,
		"particulas_emitindo": particulas_total,
		"memoria_estatica_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"video_mem_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
		"objetos": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
	}
	dados.merge(_coletar_materiais(raiz))
	return dados


## Estimativa por ponto de câmera replicando as regras do renderer:
## visível na árvore + visibility_range (distância à origem + margem) +
## frustum (cantos/centro da AABB mundial). Sem occlusion culling (o
## Mobile também não faz por padrão) — é o teto que o GPU recebe.
func _medir_ponto(raiz: Node, camera: Camera3D, rotulo: String, nivel: int) -> Dictionary:
	var cam_pos: Vector3 = camera.global_position
	var draw_calls: int = 0
	var tris: int = 0
	var instancias_desenhadas: int = 0
	var objetos: int = 0
	var sombras_draw: int = 0
	var sombras_tris: int = 0
	var transparentes_draw: int = 0
	# Distância de sombra do sol (grupo "sol"), se houver.
	var dist_sombra: float = 0.0
	var sol_sombra: bool = false
	for no: Node in get_tree().get_nodes_in_group("sol"):
		var luz := no as DirectionalLight3D
		if luz != null and luz.shadow_enabled and luz.is_visible_in_tree():
			sol_sombra = true
			dist_sombra = luz.directional_shadow_max_distance
	for no: Node in raiz.find_children("*", "GeometryInstance3D", true, false):
		var gi := no as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var dist: float = cam_pos.distance_to(gi.global_position)
		if gi.visibility_range_end > 0.0 and dist > gi.visibility_range_end + gi.visibility_range_end_margin:
			continue
		if gi.visibility_range_begin > 0.0 and dist < gi.visibility_range_begin - gi.visibility_range_begin_margin:
			continue
		# custom_aabb manda (get_aabb() de MultiMesh vem vazio no 4.3).
		var caixa_local: AABB = gi.custom_aabb if gi.custom_aabb.size.length() > 0.001 else gi.get_aabb()
		var aabb_mundo: AABB = gi.global_transform * caixa_local
		if not _aabb_no_frustum(camera, aabb_mundo):
			continue
		var superficies: int = 1
		var tris_instancia: int = 0
		var instancias: int = 1
		if gi is MeshInstance3D:
			var mi := gi as MeshInstance3D
			if mi.mesh == null:
				continue
			superficies = mi.mesh.get_surface_count()
			tris_instancia = _tris_da_malha(mi.mesh)
		elif gi is MultiMeshInstance3D:
			var mmi := gi as MultiMeshInstance3D
			if mmi.multimesh == null or mmi.multimesh.mesh == null:
				continue
			superficies = mmi.multimesh.mesh.get_surface_count()
			tris_instancia = _tris_da_malha(mmi.multimesh.mesh)
			instancias = mmi.multimesh.visible_instance_count
			if instancias < 0:
				instancias = mmi.multimesh.instance_count
		elif gi is Label3D:
			superficies = 1
			tris_instancia = 2
		elif gi is GPUParticles3D:
			var p := gi as GPUParticles3D
			if not p.emitting:
				continue
			superficies = maxi(p.draw_passes, 1)
			var mesh_p: Mesh = p.get_draw_pass_mesh(0)
			tris_instancia = _tris_da_malha(mesh_p)
			instancias = int(float(p.amount) * p.amount_ratio)
		else:
			continue
		objetos += 1
		draw_calls += superficies
		tris += tris_instancia * instancias
		instancias_desenhadas += instancias
		var mat: Material = gi.material_override
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			transparentes_draw += superficies
		if sol_sombra and gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and dist <= dist_sombra + 15.0:
			sombras_draw += superficies
			sombras_tris += tris_instancia * instancias
	return {
		"ponto": rotulo, "nivel": nivel, "otimizado": _otimizar,
		"draw_calls_est": draw_calls, "tris_est": tris,
		"objetos_est": objetos, "instancias_est": instancias_desenhadas,
		"sombra_draw_est": sombras_draw, "sombra_tris_est": sombras_tris,
		"transparentes_draw_est": transparentes_draw,
		"escala_3d": snappedf(get_tree().root.scaling_3d_scale, 0.001),
		"msaa": int(get_tree().root.msaa_3d),
	}


func _aabb_no_frustum(camera: Camera3D, aabb: AABB) -> bool:
	if aabb.has_point(camera.global_position):
		return true
	var centro: Vector3 = aabb.get_center()
	if camera.is_position_in_frustum(centro):
		return true
	for i: int in 8:
		var canto := Vector3(
			aabb.position.x + (aabb.size.x if i & 1 else 0.0),
			aabb.position.y + (aabb.size.y if i & 2 else 0.0),
			aabb.position.z + (aabb.size.z if i & 4 else 0.0))
		if camera.is_position_in_frustum(canto):
			return true
	# Caixa enorme (chão/base) pode cruzar o frustum sem canto dentro.
	if aabb.size.length() > 30.0 and camera.global_position.distance_to(centro) < camera.far:
		return true
	return false


## Tempo de frame real do harness + monitores do Performance (draw calls
## reais só existem com driver gráfico; headless devolve 0 — declarar).
func _medir_frames(camera: Camera3D, quadros: int = 0) -> Dictionary:
	if "sem-frames" in OS.get_cmdline_user_args():
		return {}
	if quadros <= 0:
		quadros = 150 if DisplayServer.get_name() == "headless" else 20
	camera.current = true
	for i: int in 30:
		await get_tree().process_frame
	# Monitores do Performance atualizam 1x/s: mede parede por N quadros
	# e lê os monitores uma vez no fim (valor do último segundo).
	var inicio: int = Time.get_ticks_usec()
	for i: int in quadros:
		await get_tree().process_frame
	var total_ms: float = float(Time.get_ticks_usec() - inicio) / 1000.0
	return {
		"frame_ms_medio": snappedf(total_ms / float(quadros), 0.01),
		"fps_harness": snappedf(1000.0 / maxf(total_ms / float(quadros), 0.001), 0.1),
		"draw_calls_real": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitivas_real": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objetos_real": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
	}


func _instanciar_otimizacao(cena: Node) -> Node:
	if not _otimizar:
		return null
	if not ResourceLoader.exists("res://scripts/otimizacao.gd"):
		print("MEDICAO_AVISO otimizacao.gd nao existe; medindo sem otimizar")
		return null
	var script: GDScript = load("res://scripts/otimizacao.gd") as GDScript
	var otim: Node = script.new() as Node
	otim.name = "OtimizacaoMedicao"
	add_child(otim)
	if otim.has_method("iniciar"):
		otim.call("iniciar", cena)
	return otim


func _aplicar_nivel(nivel: int, otim: Node) -> void:
	var config: Node = get_node_or_null("/root/Config")
	if config != null:
		config.set("qualidade", nivel)
		config.call("aplicar_qualidade")
	if otim != null and otim.has_method("definir_nivel"):
		otim.call("definir_nivel", nivel)


func _camera_ponto(pos: Vector3, alvo: Vector3) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 220.0
	add_child(cam)
	cam.global_position = pos
	cam.look_at(alvo, Vector3.UP)
	return cam


func _medir_tudo() -> void:
	var so_menu: bool = "so-menu" in OS.get_cmdline_user_args()
	var so_gameplay: bool = "so-gameplay" in OS.get_cmdline_user_args()
	print("MEDICAO_INICIO otimizar=", _otimizar,
		" display=", DisplayServer.get_name(),
		" metodo=", ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"))
	# ---------------- MENU ----------------
	var t0: int = Time.get_ticks_msec()
	if so_gameplay:
		t0 = Time.get_ticks_msec()
		_medir_gameplay()
		return
	var menu: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(menu)
	print("MEDICAO_BUILD {\"cena\":\"menu\",\"build_ms\":", Time.get_ticks_msec() - t0, "}")
	for i: int in 20:
		await get_tree().process_frame
	var otim_menu: Node = _instanciar_otimizacao(menu)
	var cam_menu: Camera3D = menu.find_child("CameraMenu", true, false) as Camera3D
	if cam_menu == null:
		cam_menu = _camera_ponto(Vector3(-9.8, 4.7, 17.8), Vector3(3.6, 6.4, -12.0))
	_aplicar_nivel(2, otim_menu)
	await get_tree().process_frame
	print("MEDICAO_CENA ", JSON.stringify(_totais_cena(menu, "menu")))
	for nivel: int in [2, 1, 0]:
		_aplicar_nivel(nivel, otim_menu)
		await get_tree().process_frame
		if otim_menu != null:
			otim_menu.call("definir_alvo", cam_menu)
			otim_menu.call("atualizar_agora")
		var dados: Dictionary = _medir_ponto(menu, cam_menu, "menu", nivel)
		if nivel == 2:
			dados.merge(await _medir_frames(cam_menu))
		print("MEDICAO ", JSON.stringify(dados))
	if otim_menu != null:
		otim_menu.queue_free()
	menu.queue_free()
	for i: int in 10:
		await get_tree().process_frame

	if so_menu:
		print("MEDICAO_FIM")
		get_tree().quit()
		return
	_medir_gameplay()


func _medir_gameplay() -> void:
	var t0: int = Time.get_ticks_msec()
	var jogo: Node = (load("res://scenes/gameplay.tscn") as PackedScene).instantiate()
	add_child(jogo)
	print("MEDICAO_BUILD {\"cena\":\"gameplay\",\"build_ms\":", Time.get_ticks_msec() - t0, "}")
	for i: int in 20:
		await get_tree().process_frame
	var mundo: Node = jogo.get_node_or_null("Mundo")
	var otim: Node = _instanciar_otimizacao(jogo)
	# Pontos: spawn (casa destruída, olhando pra rua), rua (vão, olhando
	# pro mercado), mercado (fachada), prólogo (interior, era antes).
	var pontos: Array = [
		["spawn", Vector3(0, 2.3, -14.5), Vector3(2, 1.2, 4)],
		["rua", Vector3(10, 2.1, 6), Vector3(42, 1.6, -2)],
		["mercado", Vector3(29, 2.1, 3), Vector3(40, 2.2, -7)],
	]
	if mundo != null and mundo.has_method("aplicar_era"):
		mundo.call("aplicar_era", false)
	_aplicar_nivel(2, otim)
	await get_tree().process_frame
	print("MEDICAO_CENA ", JSON.stringify(_totais_cena(jogo, "gameplay")))
	for nivel: int in [2, 1, 0]:
		_aplicar_nivel(nivel, otim)
		await get_tree().process_frame
		for ponto: Array in pontos:
			var cam: Camera3D = _camera_ponto(ponto[1], ponto[2])
			if otim != null:
				otim.call("definir_alvo", cam)
				otim.call("atualizar_agora")
			var dados2: Dictionary = _medir_ponto(jogo, cam, String(ponto[0]), nivel)
			if nivel == 2:
				dados2.merge(await _medir_frames(cam))
			print("MEDICAO ", JSON.stringify(dados2))
			cam.queue_free()
	# Prólogo interior (era antes), nível Alto.
	if mundo != null and mundo.has_method("aplicar_era"):
		mundo.call("aplicar_era", true)
	_aplicar_nivel(2, otim)
	await get_tree().process_frame
	var cam_prologo: Camera3D = _camera_ponto(Vector3(-3.4, 2.0, -8.6), Vector3(2.5, 1.1, -12.5))
	if otim != null:
		# Coordenador registraria o interior da casa; aqui força o modo.
		otim.call("definir_alvo", cam_prologo)
		otim.call("definir_modo_interior", 1)
		otim.call("atualizar_agora")
	var dados3: Dictionary = _medir_ponto(jogo, cam_prologo, "prologo_interior", 2)
	if otim != null:
		otim.call("definir_modo_interior", -1)
		print("MEDICAO_RELATORIO ", JSON.stringify(otim.call("relatorio")))
	dados3.merge(await _medir_frames(cam_prologo))
	print("MEDICAO ", JSON.stringify(dados3))
	if mundo != null and mundo.has_method("aplicar_era"):
		mundo.call("aplicar_era", false)
	print("MEDICAO_FIM")
	get_tree().quit()
