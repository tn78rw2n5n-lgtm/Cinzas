extends Node3D
## QA onda 35 casa (isolado): diagnostico + rota fisica + capturas.
## Uso: godot --headless --path . res://qa_base.tscn -- diag|rota
##      Xvfb + godot --path . res://qa_base.tscn -- capturas

var _ok: int = 0
var _falha: int = 0
var mundo: Node3D
var player: CharacterBody3D
var cam: Camera3D


func ok(cond: bool, nome: String, extra: String = "") -> void:
	if cond:
		_ok += 1
		print("PASS ", nome, " ", extra)
	else:
		_falha += 1
		print("FAIL ", nome, " ", extra)


func _visivel(no: Node) -> bool:
	var n: Node = no
	while n != null and n != self:
		if n is Node3D and not (n as Node3D).visible:
			return false
		n = n.get_parent()
	return true


func _tamanho(mi: MeshInstance3D) -> float:
	if mi.mesh == null:
		return 0.0
	var aabb: AABB = mi.global_transform * mi.get_aabb()
	return aabb.size.length()


func _diag() -> void:
	var nos: int = 0
	var malhas_vis: int = 0
	var malhas_casa: int = 0
	var sombra: int = 0
	var faixa_soma: float = 0.0
	var faixa_n: int = 0
	var margem_soma: float = 0.0
	var mats: Dictionary = {}
	var superficies: int = 0
	var vertices: int = 0
	var gi: int = 0
	var corpos: int = 0
	var formas: int = 0
	var mm_vis: int = 0
	var mm_inst: int = 0
	var omnis: int = 0
	var spots: int = 0
	var part: int = 0
	var part_amount: int = 0
	var vazios: int = 0
	var fade_soma: float = 0.0
	var fade_n: int = 0
	var rot_faixa_soma: float = 0.0
	var rot_n: int = 0
	var mm_faixa_soma: float = 0.0
	var part_faixa_soma: float = 0.0
	var part_faixa_n: int = 0
	var audio_soma: float = 0.0
	var audio_n: int = 0
	var buckets: Dictionary = {}
	var luz_buckets: Dictionary = {}
	var todos: Array = mundo.find_children("*", "", true, false)
	nos = todos.size()
	for no: Node in todos:
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				sombra += 1
			if _visivel(mi):
				malhas_vis += 1
				var p: Vector3 = mi.global_position
				if absf(p.x) < 9.0 and p.z > -20.0 and p.z < 0.0:
					malhas_casa += 1
				if mi.visibility_range_end > 0.0:
					faixa_soma += mi.visibility_range_end
					faixa_n += 1
					margem_soma += mi.visibility_range_end_margin
				if mi.material_override != null:
					mats[mi.material_override] = true
				if mi.mesh != null:
					superficies += mi.mesh.get_surface_count()
					for s: int in mi.mesh.get_surface_count():
						var arr: Array = mi.mesh.surface_get_arrays(s)
						if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] != null:
							vertices += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				if mi.gi_mode != GeometryInstance3D.GI_MODE_DISABLED:
					gi += 1
				# bucket faixa x tamanho (nao isento)
				if not mi.has_meta("otim_isento"):
					var tam: float = _tamanho(mi)
					var faixa_r: float = snappedf(mi.visibility_range_end, 0.1)
					var faixa_tam: String = "<0.6" if tam < 0.6 else ("0.6-1" if tam < 1.0 else ("1-1.5" if tam < 1.5 else ("1.5-2.8" if tam < 2.8 else ("2.8-4" if tam < 4.0 else ("4-5" if tam < 5.0 else ">=5")))))
					var chave: String = "faixa=%.1f tam=%s" % [faixa_r, faixa_tam]
					buckets[chave] = int(buckets.get(chave, 0)) + 1
		elif no is MultiMeshInstance3D:
			var mmi := no as MultiMeshInstance3D
			if _visivel(mmi):
				mm_vis += 1
				if mmi.multimesh != null:
					mm_inst += mmi.multimesh.instance_count
				if mmi.visibility_range_end > 0.0:
					mm_faixa_soma += mmi.visibility_range_end
		elif no is StaticBody3D or no is AnimatableBody3D:
			corpos += 1
		elif no is CollisionShape3D:
			formas += 1
		elif no is OmniLight3D:
			var om := no as OmniLight3D
			if _visivel(om):
				omnis += 1
				var chave_l: String = "omni alcance=%.2f aten=%.2f sombra=%s" % [om.omni_range, om.omni_attenuation, str(om.shadow_enabled)]
				luz_buckets[chave_l] = int(luz_buckets.get(chave_l, 0)) + 1
			if om.distance_fade_enabled:
				fade_soma += om.distance_fade_begin
				fade_n += 1
		elif no is SpotLight3D:
			var sp := no as SpotLight3D
			if _visivel(sp):
				spots += 1
				var chave_s: String = "spot alcance=%.2f cor=%s sombra=%s" % [sp.spot_range, str(sp.light_color), str(sp.shadow_enabled)]
				luz_buckets[chave_s] = int(luz_buckets.get(chave_s, 0)) + 1
			if sp.distance_fade_enabled:
				fade_soma += sp.distance_fade_begin
				fade_n += 1
		elif no is GPUParticles3D:
			var pt := no as GPUParticles3D
			if _visivel(pt):
				part += 1
				part_amount += pt.amount
				if pt.visibility_range_end > 0.0:
					part_faixa_soma += pt.visibility_range_end
					part_faixa_n += 1
		elif no is Label3D:
			var lb := no as Label3D
			if lb.visibility_range_end > 0.0:
				rot_faixa_soma += lb.visibility_range_end
				rot_n += 1
		elif no is AudioStreamPlayer3D:
			var au := no as AudioStreamPlayer3D
			if au.max_distance > 0.0:
				audio_soma += au.max_distance
				audio_n += 1
				print("AUDIO ", au.name, " max=", au.max_distance, " unit=", au.unit_size)
		if no.get_class() == "Node3D" and no.get_child_count() == 0:
			vazios += 1
	print("DIAG nos=", nos, " malhas_vis=", malhas_vis, " casa=", malhas_casa,
		" sombra=", sombra, " faixa_media=", faixa_soma / maxf(1.0, float(faixa_n)),
		" mats=", mats.size(), " superficies=", superficies, " vertices=", vertices,
		" gi=", gi, " corpos=", corpos, " formas=", formas,
		" mm_vis=", mm_vis, " mm_inst=", mm_inst, " omnis=", omnis, " spots=", spots,
		" part=", part, "/", part_amount, " vazios=", vazios,
		" margem_media=", margem_soma / maxf(1.0, float(faixa_n)),
		" fade_begin_medio=", fade_soma / maxf(1.0, float(fade_n)),
		" rot_faixa_media=", rot_faixa_soma / maxf(1.0, float(rot_n)), " rot_n=", rot_n,
		" mm_faixa_media=", mm_faixa_soma / maxf(1.0, float(mm_vis)),
		" part_faixa_media=", part_faixa_soma / maxf(1.0, float(part_faixa_n)),
		" audio_max_medio=", audio_soma / maxf(1.0, float(audio_n)), " audio_n=", audio_n)
	var chaves: Array = buckets.keys()
	chaves.sort()
	for chave: String in chaves:
		if int(buckets[chave]) >= 2:
			print("BUCKET ", chave, " n=", buckets[chave])
	var chaves_l: Array = luz_buckets.keys()
	chaves_l.sort()
	for chave_l: String in chaves_l:
		print("LUZ ", chave_l, " n=", luz_buckets[chave_l])
	# contadores das ondas (dicts _ondaNN)
	for nome_dict: String in ["_onda34", "_onda35"]:
		var d: Variant = mundo.get(nome_dict)
		if d is Dictionary and not (d as Dictionary).is_empty():
			print("CONTADORES ", nome_dict, " ", d)


func _empurrar(de: Vector3, dir: Vector2, segundos: float) -> Vector3:
	player.global_position = de
	player.velocity = Vector3.ZERO
	player.set("direcao_analogico", dir)
	var frames: int = int(segundos * 60.0)
	for i: int in frames:
		await get_tree().physics_frame
	player.set("direcao_analogico", Vector2.ZERO)
	for i: int in 10:
		await get_tree().physics_frame
	return player.global_position


func _ir_ate(alvo: Vector3, segundos: float = 7.0,
		tol: float = 0.45) -> Vector3:
	var frames: int = int(segundos * 60.0)
	for i: int in frames:
		var delta: Vector3 = alvo - player.global_position
		delta.y = 0.0
		if delta.length() < tol:
			break
		player.set("direcao_analogico",
			Vector2(delta.x, delta.z).normalized())
		await get_tree().physics_frame
	player.set("direcao_analogico", Vector2.ZERO)
	for i: int in 8:
		await get_tree().physics_frame
	return player.global_position


func _perto(pos: Vector3, alvo: Vector3, tol: float = 0.75) -> bool:
	var d: Vector3 = pos - alvo
	d.y = 0.0
	return d.length() < tol


func _rota() -> void:
	var insp: Array = get_tree().get_nodes_in_group("inspecionaveis_casa")
	var insp_vis: int = 0
	for no: Node in insp:
		if _visivel(no):
			insp_vis += 1
	ok(insp.size() == 10 and insp_vis == 10, "inspecionaveis 10/10",
		"total=%d vis=%d" % [insp.size(), insp_vis])
	# empurroes registrados pela onda (se houver) + pebolim onda30
	var empurroes: Array = []
	for nome_dict: String in ["_onda34", "_onda35"]:
		var d: Variant = mundo.get(nome_dict)
		if d is Dictionary and (d as Dictionary).has("empurroes"):
			empurroes.append_array(d["empurroes"])
	for e: Array in empurroes:
		var fim: Vector3 = await _empurrar(e[1], e[2], 2.2)
		var eixo: String = String(e[3])
		var limite: float = float(e[4])
		var sinal: int = int(e[5])
		var valor: float = fim.z if eixo == "z" else fim.x
		# sinal=1: empurra p/ -eixo, bloqueia com valor>limite
		# sinal=-1: empurra p/ +eixo, bloqueia com valor<limite
		var passou: bool = valor > limite if sinal > 0 else valor < limite
		ok(passou, "empurrao " + String(e[0]), "fim=" + str(fim) + " limite=" + str(limite))
	# rota sala -> hall -> escada -> topo (waypoints aproximados casa30)
	var pos: Vector3 = await _empurrar(Vector3(-2.9, 0.1, -8.0), Vector2(0, -1), 1.0)
	print("INFO sala fim=", pos)
	# sofa bloqueia (empurrar p/ -z contra sofa em -2.9/-9.2 aprox)
	pos = await _empurrar(Vector3(-2.9, 0.1, -8.2), Vector2(0, -1), 2.0)
	ok(pos.z > -9.0 and pos.z < -8.3, "sofa bloqueia", "z=%.2f" % pos.z)
	# escada: sobe do hall (tentativa generica; registra y)
	pos = await _empurrar(Vector3(0.5, 0.1, -12.5), Vector2(0, -1), 3.0)
	print("INFO escada tentativa fim=", pos)
	# quintal/portao: andar p/ +z saindo da casa nao deve travar em parede invisivel no meio
	pos = await _empurrar(Vector3(0.5, 3.35, -8.0), Vector2(1, 0), 2.0)
	ok(pos.x > 1.5, "estar superior livre p/ leste", "x=%.2f" % pos.x)
	# sacada: andar p/ oeste sob a rede (sem colisao nova)
	pos = await _empurrar(Vector3(2.45, 3.35, -10.55), Vector2(0, 1), 1.6)
	print("INFO estar sul fim=", pos)
	ok(pos.z > -9.6, "estar livre p/ sul", "z=%.2f" % pos.z)
	# calcada sul: andar em x na rua z=0.5
	pos = await _empurrar(Vector3(-4.0, 0.1, 0.8), Vector2(1, 0), 2.5)
	ok(pos.x > -1.5, "calcada sul livre", "x=%.2f" % pos.x)

	# rota completa onda34: sala -> hall -> escada (patamar)
	# -> topo -> janela ampla -> sacada -> quarto superior
	player.global_position = Vector3(-1.2, 0.1, -9.15)
	player.velocity = Vector3.ZERO
	for i: int in 15:
		await get_tree().physics_frame
	print("INFO estado player controle=", player.get("controle_ativo"),
		" interagindo=", player.get("interagindo"),
		" estado=", player.get("estado_atual"),
		" pos=", player.global_position)
	pos = await _ir_ate(Vector3(1.6, 0.1, -9.15))
	pos = await _ir_ate(Vector3(3.6, 0.1, -9.15))
	pos = await _ir_ate(Vector3(4.6, 0.1, -8.35))
	pos = await _ir_ate(Vector3(5.52, 0.1, -7.75))
	ok(_perto(pos, Vector3(5.52, 0.1, -7.75), 0.9),
		"rota sala->hall escada", str(pos))
	pos = await _ir_ate(Vector3(5.52, 1.7, -10.7), 9.0)
	print("INFO patamar fim=", pos)
	ok(pos.y > 1.1, "rota escada patamar", "y=%.2f" % pos.y)
	pos = await _ir_ate(Vector3(5.52, 3.35, -13.0), 9.0)
	print("INFO topo escada fim=", pos)
	ok(pos.y > 2.7, "rota escada topo", "y=%.2f" % pos.y)
	pos = await _ir_ate(Vector3(3.8, 3.35, -12.8))
	pos = await _ir_ate(Vector3(3.8, 3.35, -10.8))
	pos = await _ir_ate(Vector3(1.4, 3.35, -7.95), 9.0)
	ok(_perto(pos, Vector3(1.4, 3.35, -7.95), 0.95)
			and pos.y > 2.7,
		"rota topo->janela ampla", str(pos))
	pos = await _ir_ate(Vector3(-0.55, 3.35, -7.9))
	for i: int in 40:
		await get_tree().process_frame
	pos = await _ir_ate(Vector3(-0.55, 3.35, -6.45))
	ok(pos.z > -6.95 and pos.y > 2.7, "rota sacada", str(pos))
	pos = await _ir_ate(Vector3(-1.6, 3.35, -6.45))
	print("INFO sacada oeste fim=", pos)
	pos = await _ir_ate(Vector3(-0.55, 3.35, -7.9))
	pos = await _ir_ate(Vector3(-3.4, 3.35, -8.2), 9.0)
	pos = await _ir_ate(Vector3(-3.4, 3.35, -10.9), 9.0)
	pos = await _ir_ate(Vector3(-0.05, 3.35, -11.8))
	pos = await _ir_ate(Vector3(-0.05, 3.35, -13.2))
	pos = await _ir_ate(Vector3(-2.2, 3.35, -13.6), 9.0)
	ok(_perto(pos, Vector3(-2.2, 3.35, -13.6), 1.1)
			and pos.y > 2.7,
		"rota quarto superior", str(pos))
	# Onda 35 PRIORIDADE: sala -> cozinha -> garagem ate
	# a bancada, volta, e quarto 3 -> garagem e volta,
	# tudo andando com o player real (sem teleport no
	# meio das passagens; teleport so p/ o inicio de
	# cada perna, como nas rotas anteriores).
	player.global_position = Vector3(-1.2, 0.1, -9.15)
	player.velocity = Vector3.ZERO
	for i: int in 15:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(-0.72, 0.1, -10.2))
	pos = await _ir_ate(Vector3(-0.72, 0.1, -12.3))
	pos = await _ir_ate(Vector3(1.15, 0.1, -12.75))
	ok(_perto(pos, Vector3(1.15, 0.1, -12.75), 0.95),
		"rota sala->cozinha entrada", str(pos))
	pos = await _ir_ate(Vector3(1.75, 0.1, -13.4))
	pos = await _ir_ate(Vector3(2.15, 0.1, -14.64), 7.0, 0.15)
	pos = await _ir_ate(Vector3(2.6, 0.1, -14.64), 9.0, 0.15)
	pos = await _ir_ate(Vector3(3.5, 0.1, -14.64), 9.0, 0.15)
	ok(_perto(pos, Vector3(3.5, 0.1, -14.64), 0.95),
		"rota cozinha corredor sul", str(pos))
	pos = await _ir_ate(Vector3(3.95, 0.1, -14.52))
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(4.85, 0.1, -14.6))
	pos = await _ir_ate(Vector3(5.45, 0.1, -14.35))
	ok(_perto(pos, Vector3(5.45, 0.1, -14.35), 0.95),
		"rota cozinha->garagem", str(pos))
	pos = await _empurrar(Vector3(5.45, 0.1, -14.35),
		Vector2(1, 0), 1.6)
	print("INFO empurrao bancada fim=", pos)
	ok(pos.x > 5.0 and pos.x < 5.75,
		"rota garagem ate bancada", str(pos))
	# volta garagem -> cozinha -> sala
	player.global_position = Vector3(5.45, 0.1, -14.35)
	player.velocity = Vector3.ZERO
	for i: int in 15:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(4.85, 0.1, -14.6))
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(3.95, 0.1, -14.52))
	pos = await _ir_ate(Vector3(3.5, 0.1, -14.64), 7.0, 0.15)
	pos = await _ir_ate(Vector3(2.6, 0.1, -14.64), 9.0, 0.15)
	pos = await _ir_ate(Vector3(2.15, 0.1, -14.64), 9.0, 0.15)
	ok(_perto(pos, Vector3(2.15, 0.1, -14.64), 0.95),
		"volta garagem->cozinha corredor sul", str(pos))
	pos = await _ir_ate(Vector3(1.72, 0.1, -13.4))
	pos = await _ir_ate(Vector3(1.15, 0.1, -12.75))
	pos = await _ir_ate(Vector3(-0.72, 0.1, -12.3))
	pos = await _ir_ate(Vector3(-0.72, 0.1, -10.2))
	pos = await _ir_ate(Vector3(-1.2, 0.1, -9.15))
	ok(_perto(pos, Vector3(-1.2, 0.1, -9.15), 0.95),
		"volta cozinha->sala", str(pos))
	# quarto 3 -> garagem (inicio no corredor sul)
	player.global_position = Vector3(0, 0.1, -15.65)
	player.velocity = Vector3.ZERO
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(0.9, 0.1, -15.65), 7.0, 0.2)
	pos = await _ir_ate(Vector3(1.6, 0.1, -16.25), 9.0, 0.2)
	pos = await _ir_ate(Vector3(2.3, 0.1, -16.2), 9.0)
	ok(_perto(pos, Vector3(2.3, 0.1, -16.2), 0.95),
		"rota corredor->quarto3", str(pos))
	pos = await _ir_ate(Vector3(3.0, 0.1, -16.35))
	pos = await _ir_ate(Vector3(3.15, 0.1, -15.75))
	pos = await _ir_ate(Vector3(3.9, 0.1, -15.74))
	ok(_perto(pos, Vector3(3.9, 0.1, -15.74), 0.95),
		"rota quarto3 corredor norte", str(pos))
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(4.85, 0.1, -14.6))
	pos = await _ir_ate(Vector3(5.45, 0.1, -14.35))
	ok(_perto(pos, Vector3(5.45, 0.1, -14.35), 0.95),
		"rota quarto3->garagem bancada", str(pos))
	# volta garagem -> quarto 3 -> corredor
	player.global_position = Vector3(5.45, 0.1, -14.35)
	player.velocity = Vector3.ZERO
	for i: int in 15:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(4.85, 0.1, -14.6))
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(3.9, 0.1, -15.74))
	pos = await _ir_ate(Vector3(3.15, 0.1, -15.75))
	pos = await _ir_ate(Vector3(3.0, 0.1, -16.35))
	pos = await _ir_ate(Vector3(2.3, 0.1, -16.2))
	ok(_perto(pos, Vector3(2.3, 0.1, -16.2), 0.95),
		"volta garagem->quarto3", str(pos))
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _ir_ate(Vector3(1.6, 0.1, -16.25), 9.0, 0.2)
	pos = await _ir_ate(Vector3(0.9, 0.1, -15.65), 9.0, 0.2)
	pos = await _ir_ate(Vector3(0, 0.1, -15.65), 9.0)
	ok(_perto(pos, Vector3(0, 0.1, -15.65), 0.95),
		"volta quarto3->corredor", str(pos))
	# colisoes sacada onda34 existem com forma
	for nome_col: String in ["ColisaoCadeiraBalancoSacada",
			"ColisaoTelescopioSacada"]:
		var no_col: Node = mundo.find_child(nome_col, true, false)
		ok(no_col != null, "colisao existe " + nome_col)
	# era depois oculta antes e volta
	mundo.call("aplicar_era", false)
	await get_tree().process_frame
	var insp_depois: int = 0
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		if _visivel(no):
			insp_depois += 1
	print("INFO insp visiveis no depois=", insp_depois)
	mundo.call("aplicar_era", true)
	await get_tree().process_frame
	var insp_volta: int = 0
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		if _visivel(no):
			insp_volta += 1
	ok(insp_volta == 10, "volta p/ antes restaura inspecionaveis", str(insp_volta))
	# animacao da onda: anim_ref se move em tempo absoluto
	for nome_dict: String in ["_onda35", "_onda34"]:
		var d: Variant = mundo.get(nome_dict)
		if d is Dictionary and (d as Dictionary).has("anim_ref"):
			var ref: Node3D = d["anim_ref"]
			if ref != null and is_instance_valid(ref):
				var r1: Vector3 = ref.rotation
				var p1: Vector3 = ref.position
				for i: int in 40:
					await get_tree().process_frame
				var delta: float = (ref.rotation - r1).length() + (ref.position - p1).length()
				ok(delta > 0.01, "animacao " + nome_dict + " " + ref.name, "delta=%.3f" % delta)
	print("RESULTADO ok=", _ok, " falha=", _falha)


func _passagem() -> void:
	var pos: Vector3 = await _empurrar(Vector3(2.15, 0.1, -14.64),
		Vector2(1, 0), 3.0)
	print("PASSAGEM corredor sul leste fim=", pos)
	pos = await _empurrar(Vector3(3.5, 0.1, -14.64),
		Vector2(-1, 0), 3.0)
	print("PASSAGEM corredor sul oeste fim=", pos)
	pos = await _empurrar(Vector3(1.72, 0.1, -13.4),
		Vector2(0, -1), 2.0)
	print("PASSAGEM desce oeste mesa fim=", pos)
	player.global_position = Vector3(0, 0.1, -15.65)
	player.velocity = Vector3.ZERO
	for i: int in 100:
		await get_tree().physics_frame
	pos = await _empurrar(Vector3(0, 0.1, -15.65),
		Vector2(1, 0), 2.0)
	print("PASSAGEM porta quarto3 leste fim=", pos)
	pos = await _ir_ate(Vector3(1.6, 0.1, -16.25), 7.0, 0.2)
	print("PASSAGEM quarto3 entrada fim=", pos)
	pos = await _ir_ate(Vector3(3.9, 0.1, -15.74), 9.0, 0.2)
	print("PASSAGEM quarto3 norte fim=", pos)
	print("RESULTADO passagem ok")


func _sonda() -> void:
	var pontos: Array = [
		Vector3(2, 0.1, -3), Vector3(1, 0.1, -3), Vector3(3, 0.1, -3),
		Vector3(0, 0.1, -4), Vector3(5, 0.1, -3.5), Vector3(-2, 0.1, -4),
		Vector3(5, 0.1, -12), Vector3(5.5, 0.1, -12.5),
		Vector3(6, 0.1, -13), Vector3(4.9, 0.1, -13.5),
		Vector3(5.8, 0.1, -11), Vector3(6.2, 0.1, -10),
		Vector3(4.12, 3.35, -8.7), Vector3(3.3, 3.35, -8.6),
		Vector3(2.45, 3.35, -10.55), Vector3(0.5, 3.35, -8),
		Vector3(-4.75, 3.35, -6.87), Vector3(-2.9, 0.1, -8.2),
		Vector3(0, 0.1, -11), Vector3(8.6, 0.1, -2.6),
	]
	for ponto: Vector3 in pontos:
		player.global_position = ponto
		player.velocity = Vector3.ZERO
		player.set("direcao_analogico", Vector2.ZERO)
		for i: int in 30:
			await get_tree().physics_frame
		print("SONDA ", ponto, " -> ", player.global_position,
			" chao=", player.is_on_floor())


func _raio(de: Vector3, ate: Vector3, rotulo: String) -> void:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var origem: Vector3 = de
	for i: int in 14:
		var params := PhysicsRayQueryParameters3D.create(
			origem, ate)
		params.exclude = [player.get_rid()]
		var hit: Dictionary = espaco.intersect_ray(params)
		if hit.is_empty():
			print("RAIO ", rotulo, " fim livre")
			return
		var col: Object = hit["collider"]
		print("RAIO ", rotulo, " ", hit["position"],
			" ", (col as Node).name if col is Node else str(col))
		var dir: Vector3 = (ate - de).normalized()
		origem = (hit["position"] as Vector3) + dir * 0.06
		if origem.distance_to(ate) < 0.1:
			return


func _raios() -> void:
	player.global_position = Vector3(-6.0, 0.1, -3.0)
	for i: int in 10:
		await get_tree().physics_frame
	_raio(Vector3(-6.4, 1.0, -8.1), Vector3(6.4, 1.0, -8.1), "sala z-8.1")
	_raio(Vector3(-6.4, 1.0, -7.7), Vector3(6.4, 1.0, -7.7), "sala z-7.7")
	_raio(Vector3(-6.4, 1.0, -8.6), Vector3(6.4, 1.0, -8.6), "sala z-8.6")
	_raio(Vector3(5.52, 1.0, -7.0), Vector3(5.52, 1.0, -14.0), "escada x5.52")
	_raio(Vector3(2.7, 1.0, -14.3), Vector3(6.4, 1.0, -14.3), "garagem z-14.3")
	_raio(Vector3(0.9, 1.0, -17.7), Vector3(4.5, 1.0, -17.7), "quarto3 z-17.7")
	_raio(Vector3(3.9, 1.0, -15.0), Vector3(3.9, 1.0, -18.4), "quarto3 x3.9")
	_raio(Vector3(-6.4, 4.2, -8.0), Vector3(4.4, 4.2, -8.0), "estar z-8")
	_raio(Vector3(-6.4, 0.4, -8.1), Vector3(6.4, 0.4, -8.1), "sala z-8.1 y0.4")
	_raio(Vector3(-6.4, 1.6, -8.1), Vector3(6.4, 1.6, -8.1), "sala z-8.1 y1.6")
	_raio(Vector3(1.4, 1.0, -6.8), Vector3(1.4, 1.0, -11.5), "sala x1.4")
	_raio(Vector3(2.0, 1.0, -6.8), Vector3(2.0, 1.0, -11.5), "sala x2.0")
	_raio(Vector3(3.5, 1.0, -6.8), Vector3(3.5, 1.0, -13.5), "sala x3.5")
	for ponto: Vector3 in [Vector3(3.6, 1.0, -15.78),
			Vector3(3.9, 1.0, -15.78),
			Vector3(4.2, 1.0, -15.78),
			Vector3(0.5, 1.0, -8.0),
			Vector3(0.44, 1.0, -7.89),
			Vector3(1.376, 1.0, -7.895),
			Vector3(3.77, 1.0, -15.5),
			Vector3(2.35, 1.0, -17.7)]:
		var forma_q := SphereShape3D.new()
		forma_q.radius = 0.34
		var params_q := PhysicsShapeQueryParameters3D.new()
		params_q.shape = forma_q
		params_q.transform = Transform3D(Basis.IDENTITY, ponto)
		params_q.exclude = [player.get_rid()]
		var hits: Array = get_world_3d().direct_space_state\
			.intersect_shape(params_q, 16)
		for hit: Dictionary in hits:
			var col_q: Object = hit["collider"]
			print("ESFERA ", ponto, " ",
				(col_q as Node).name if col_q is Node else str(col_q),
				" pai=", (col_q as Node).get_parent().name \
					if col_q is Node and (col_q as Node).get_parent() != null else "?")
	_raio(Vector3(2.0, 1.0, -15.6), Vector3(6.4, 1.0, -15.6), "garagem z-15.6")
	_raio(Vector3(2.0, 0.4, -15.6), Vector3(6.4, 0.4, -15.6), "garagem z-15.6 y0.4")
	_raio(Vector3(2.0, 1.0, -14.8), Vector3(6.4, 1.0, -14.8), "garagem z-14.8")
	print("RESULTADO raios ok")


func _capturas() -> void:
	var dir_saida: String = OS.get_environment("QA35_CAPTURAS")
	if dir_saida == "":
		dir_saida = "/tmp/qa35-capturas"
	DirAccess.make_dir_recursive_absolute(dir_saida)
	var vistas: Array = []
	var arquivo: String = OS.get_environment("QA35_VISTAS")
	if arquivo != "" and FileAccess.file_exists(arquivo):
		var texto: String = FileAccess.get_file_as_string(arquivo)
		for linha: String in texto.split("\n"):
			var partes: PackedStringArray = linha.strip_edges().split(" ")
			if partes.size() == 7:
				vistas.append([partes[0],
					Vector3(float(partes[1]), float(partes[2]), float(partes[3])),
					Vector3(float(partes[4]), float(partes[5]), float(partes[6]))])
	if vistas.is_empty():
		vistas = [["casa_sala", Vector3(-2.9, 1.7, -6.5), Vector3(-2.9, 1.0, -10.0)]]
	player.visible = false
	player.set_physics_process(false)
	for v: Array in vistas:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		for i: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(dir_saida + "/" + String(v[0]) + ".png")
		print("CAPTURA ", v[0])
	print("RESULTADO capturas=", vistas.size())


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var modo: String = args[0] if args.size() > 0 else "diag"
	var t0: int = Time.get_ticks_msec()
	mundo = (load("res://scripts/mundo.gd") as GDScript).new()
	mundo.name = "Mundo"
	add_child(mundo)
	mundo.call("montar")
	print("MONTAR_MS=", Time.get_ticks_msec() - t0)
	mundo.call("aplicar_era", true)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.7, 4)
	cam.rotation_degrees = Vector3(0, 0, 0)
	add_child(cam)
	cam.current = true
	player = (load("res://scripts/player.gd") as GDScript).new()
	player.name = "Marley"  # portas abrem por proximidade do irmao Marley
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.34
	capsula.height = 1.9
	forma.shape = capsula
	forma.position = Vector3(0, 0.95, 0)
	player.add_child(forma)
	player.position = Vector3(-2.9, 0.1, -7.0)
	player.set("ferido", false)
	player.set("sons_proprios", false)
	add_child(player)
	for i: int in 5:
		await get_tree().physics_frame
	if modo == "diag":
		_diag()
	elif modo == "rota":
		await _rota()
	elif modo == "capturas":
		await _capturas()
	elif modo == "raios":
		await _raios()
	elif modo == "passagem":
		await _passagem()
	elif modo == "sonda":
		await _sonda()
	elif modo == "tudo":
		_diag()
		await _rota()
	get_tree().quit(1 if _falha > 0 else 0)
