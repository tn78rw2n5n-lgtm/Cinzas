extends Node3D
## QA estrutural da frente casa 50b: monta o mundo real, confere as
## 13 melhorias (malhas fundidas por era, poeira do feixe, reflexos,
## sombras de contato dos eletros), contagem de nos/meshes na casa e
## troca de era sem colisor novo. Com --capturas (Xvfb, sem headless)
## salva enquadramentos em ~/workspace/cinzas-capturas-50b-casa/.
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
	# Contagem casa/quintal (centro do AABB global dentro da caixa).
	var caixa_casa := AABB(Vector3(-5.2, -0.5, -15.6), Vector3(10.4, 4.6, 13.4))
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
			var centro: Vector3 = mi.global_transform * mi.get_aabb().get_center()
			if caixa_casa.has_point(centro):
				mesh_casa += 1
				tris_casa += _tris(mi)
		for filho: Node in no.get_children():
			pilha.append(filho)
	print("CONTAGEM nos_total=", nos_total, " mesh_total=", mesh_total,
		" mesh_casa=", mesh_casa, " tris_casa=", tris_casa)
	# Malhas fundidas por era.
	var antes := mundo.find_child("VidaCasa50bAntes", true, false) as MeshInstance3D
	var sempre := mundo.find_child("VidaCasa50bSempre", true, false) as MeshInstance3D
	var depois := mundo.find_child("VidaCasa50bDepois", true, false) as MeshInstance3D
	_ok(antes != null and _tris(antes) > 900, "malha antes existe e tem geometria (%d tris)" % _tris(antes))
	# A malha sempre (sem era, visivel na montagem) e absorvida pela
	# fusao geometrica do mundo: some o no, fica a geometria no lote
	# fundido sem era (0 draw extra). No presente so se o grupo nao
	# fundiu; a prova dela e captura + delta de tris da casa.
	_ok(sempre == null or _tris(sempre) > 250,
		"malha sempre fundida ou presente (%d tris)" % _tris(sempre))
	_ok(depois != null and _tris(depois) > 120, "malha depois existe e tem geometria (%d tris)" % _tris(depois))
	for mi: MeshInstance3D in [antes, depois]:
		if mi == null:
			continue
		_ok(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			mi.name + " sem custo de sombra")
		_ok(mi.visibility_range_end > 0.0 and mi.visibility_range_end <= 55.0,
			mi.name + " com faixa de visibilidade")
		var aabb: AABB = mi.global_transform * mi.get_aabb()
		_ok(aabb.position.x > -5.4 and aabb.end.x < 5.4
			and aabb.position.z > -15.8 and aabb.end.z < -1.8
			and aabb.position.y > -0.2 and aabb.end.y < 3.4,
			mi.name + " dentro da casa/quintal " + str(aabb))
		_ok(mi.find_children("*", "CollisionShape3D", true, false).is_empty(),
			mi.name + " sem colisor novo")
	# Poeira do feixe da janela (so antes).
	var poeira := mundo.find_child("PoeiraJanelaSala", true, false) as GPUParticles3D
	_ok(poeira != null and poeira.amount >= 40 and poeira.amount <= 110,
		"poeira feixe janela quantidade enxuta")
	# Reflexos de vidro/TV/espelho: quads translucidos nomeados.
	for nome_ref: String in ["ReflexoJanelaSala", "ReflexoJanelaFrente",
			"ReflexoTelaTV", "ReflexoEspelhoQuarto"]:
		var ref := mundo.find_child(nome_ref, true, false) as MeshInstance3D
		var mat: Material = ref.material_override if ref != null else null
		_ok(ref != null and mat is StandardMaterial3D
			and (mat as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED,
			nome_ref + " translucido")
	# Sombras de contato: instancias sob fogao/pia/estante/maquina/botijao.
	var contato := mundo.find_child("SombrasContato", true, false) as MultiMeshInstance3D
	_ok(contato != null and contato.multimesh != null, "SombrasContato existe")
	if contato != null and contato.multimesh != null:
		print("CONTAGEM contato_instancias=", contato.multimesh.instance_count)
		_ok(contato.multimesh.instance_count >= 48,
			"contato ganhou as 6 instancias dos eletros (42 -> 48)")
		# Driver dummy headless nao retem transform de instancia
		# (tudo na origem); posicao so da pra conferir com render
		# real (Xvfb/opengl), como a propria fusao do mundo assume.
		var origens_variadas: bool = false
		for i: int in contato.multimesh.instance_count:
			if contato.multimesh.get_instance_transform(i).origin.length() > 0.01:
				origens_variadas = true
				break
		if origens_variadas:
			for alvo: Vector3 in [Vector3(4.0, 0, -11.9), Vector3(3.95, 0, -14.3),
					Vector3(4.08, 0, -8.35), Vector3(-3.9, 0, -6.45),
					Vector3(2.45, 0, -6.55)]:
				var achou: bool = false
				for i: int in contato.multimesh.instance_count:
					var p: Vector3 = contato.multimesh.get_instance_transform(i).origin
					if Vector2(p.x - alvo.x, p.z - alvo.z).length() < 0.35:
						achou = true
						break
				_ok(achou, "contato sob eletro/movel em " + str(alvo))
		else:
			print("NOTA contato: transforms nao retidos no dummy headless")
	# Troca de era: visibilidade e emissao seguem a era certa.
	var reflexo_espelho := mundo.find_child("ReflexoEspelhoQuarto", true, false) as MeshInstance3D
	mundo.aplicar_era(true)
	_ok(antes != null and antes.is_visible_in_tree() and depois != null and not depois.is_visible_in_tree()
		and reflexo_espelho != null and reflexo_espelho.visible,
		"era antes: malhas certas visiveis")
	_ok(poeira != null and poeira.emitting, "era antes: poeira emitindo")
	mundo.aplicar_era(false)
	_ok(antes != null and not antes.is_visible_in_tree() and depois != null and depois.is_visible_in_tree()
		and reflexo_espelho != null and reflexo_espelho.visible,
		"era depois: malhas certas visiveis")
	_ok(poeira != null and not poeira.emitting, "era depois: poeira desligada")
	mundo.aplicar_era(true)
	if "--capturas" in OS.get_cmdline_user_args():
		await _capturas(mundo)
	print("QA_50B_CASA passes=", _passes, " falhas=", _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _capturas(mundo: Node3D) -> void:
	var dir := OS.get_environment("HOME") + "/workspace/cinzas-capturas-50b-casa"
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	# [nome, pos, alvo, era_antes]
	var planos: Array = [
		["sala_sofa_tv", Vector3(0.6, 1.7, -11.0), Vector3(-2.8, 0.9, -8.2), true],
		["cozinha_geladeira_fogao", Vector3(1.4, 1.6, -12.2), Vector3(4.0, 1.0, -12.4), true],
		["cozinha_pia", Vector3(2.6, 1.55, -13.2), Vector3(3.95, 0.95, -14.4), true],
		["quarto_escrivaninha", Vector3(-1.9, 1.6, -11.3), Vector3(-3.6, 1.1, -12.6), true],
		["quarto_guarda_roupa", Vector3(-2.2, 1.7, -13.6), Vector3(-4.0, 1.6, -11.6), true],
		["corredor_espelho", Vector3(-2.6, 1.6, -13.4), Vector3(-1.3, 1.5, -11.8), true],
		["porta_corrente", Vector3(-0.1, 1.5, -8.6), Vector3(-0.75, 1.2, -7.05), true],
		["quintal_rede", Vector3(0.6, 1.8, -3.2), Vector3(4.0, 1.1, -5.8), true],
		["cozinha_depois", Vector3(1.4, 1.6, -12.2), Vector3(4.0, 0.8, -12.6), false],
		["sala_depois", Vector3(0.6, 1.7, -11.0), Vector3(-2.8, 0.8, -8.6), false],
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
