extends RefCounted
## Construtor procedural de cenário: primitivas com material PBR simples e
## colisão StaticBody3D fiel à caixa/cilindro. Tudo em código (sem assets
## binários nesta rodada), materiais reaproveitados por cor via cache.

static var _cache_materiais: Dictionary = {}
static var _cache_texturas: Dictionary = {}


## Textura procedural (ruído) gerada em código — sem asset binário.
## Devolve tons de cinza em volta de 0,72 pra multiplicar pela cor do
## material (asfalto rachado, concreto, parede suja, terra).
static func textura_ruido(escala: float, contraste: float) -> NoiseTexture2D:
	var chave: String = "%.2f|%.2f" % [escala, contraste]
	if _cache_texturas.has(chave):
		return _cache_texturas[chave] as NoiseTexture2D
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = escala
	ruido.fractal_octaves = 4
	ruido.seed = 1612
	var rampa := Gradient.new()
	var escuro: float = clampf(0.72 - contraste, 0.15, 0.95)
	var claro: float = clampf(0.72 + contraste, 0.2, 1.0)
	rampa.set_color(0, Color(escuro, escuro, escuro))
	rampa.set_color(1, Color(claro, claro, claro))
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = ruido
	tex.color_ramp = rampa
	_cache_texturas[chave] = tex
	return tex


static func material_texturizado(cor: Color, escala_ruido: float, contraste: float, rugosidade: float = 0.95) -> StandardMaterial3D:
	var chave: String = "tex|%s|%.2f|%.2f|%.2f" % [cor.to_html(), escala_ruido, contraste, rugosidade]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = textura_ruido(escala_ruido, contraste)
	m.uv1_scale = Vector3(2.0, 2.0, 2.0)
	m.roughness = rugosidade
	_cache_materiais[chave] = m
	return m


static func material(cor: Color, rugosidade: float = 0.9, metalico: float = 0.0, emissao: float = 0.0) -> StandardMaterial3D:
	var chave: String = "%s|%.2f|%.2f|%.2f" % [cor.to_html(), rugosidade, metalico, emissao]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	if cor.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache_materiais[chave] = m
	return m


static func _base(pai: Node, nome: String, pos: Vector3, rot_graus: Vector3, colisao: bool) -> Node3D:
	var raiz: Node3D
	if colisao:
		raiz = StaticBody3D.new()
	else:
		raiz = Node3D.new()
	raiz.name = nome
	# Nome original em meta: irmãos com o mesmo nome são renomeados pelo
	# Godot (@StaticBody@123) e o mundo precisa reconhecer "Entulho" etc.
	raiz.set_meta("rotulo", nome)
	raiz.position = pos
	raiz.rotation_degrees = rot_graus
	pai.add_child(raiz)
	return raiz


static func _malha(raiz: Node3D, mesh: Mesh, cor: Color, rugosidade: float, metalico: float, emissao: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material(cor, rugosidade, metalico, emissao)
	raiz.add_child(mi)
	return mi


static func caixa(pai: Node, nome: String, pos: Vector3, tamanho: Vector3, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO, rugosidade: float = 0.92, metalico: float = 0.0, emissao: float = 0.0, textura: float = 0.0) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	var mi: MeshInstance3D = _malha(raiz, mesh, cor, rugosidade, metalico, emissao)
	if textura > 0.0:
		mi.material_override = material_texturizado(cor, textura, 0.1, rugosidade)
	if colisao:
		var forma := BoxShape3D.new()
		forma.size = tamanho
		var cs := CollisionShape3D.new()
		cs.shape = forma
		raiz.add_child(cs)
	return raiz


static func cilindro(pai: Node, nome: String, pos: Vector3, raio_topo: float, raio_base: float, altura: float, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO, segmentos: int = 14, rugosidade: float = 0.9) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = segmentos
	_malha(raiz, mesh, cor, rugosidade, 0.0, 0.0)
	if colisao:
		var forma := CylinderShape3D.new()
		forma.radius = maxf(raio_topo, raio_base)
		forma.height = altura
		var cs := CollisionShape3D.new()
		cs.shape = forma
		raiz.add_child(cs)
	return raiz


static func esfera(pai: Node, nome: String, pos: Vector3, raio: float, cor: Color, escala: Vector3 = Vector3.ONE, colisao: bool = false, rugosidade: float = 0.95) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, Vector3.ZERO, colisao)
	raiz.scale = escala
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = 18
	mesh.rings = 12
	_malha(raiz, mesh, cor, rugosidade, 0.0, 0.0)
	if colisao:
		var forma := SphereShape3D.new()
		forma.radius = raio
		var cs := CollisionShape3D.new()
		cs.shape = forma
		raiz.add_child(cs)
	return raiz


static func capsula(pai: Node, nome: String, pos: Vector3, raio: float, altura: float, cor: Color, rot_graus: Vector3 = Vector3.ZERO, rugosidade: float = 0.85) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, false)
	var mesh := CapsuleMesh.new()
	mesh.radius = raio
	mesh.height = altura
	mesh.radial_segments = 14
	mesh.rings = 6
	_malha(raiz, mesh, cor, rugosidade, 0.0, 0.0)
	return raiz


static func placa(pai: Node, texto: String, pos: Vector3, rot_y_graus: float, tamanho_fonte: int = 96, cor: Color = Color(0.92, 0.9, 0.85), fundo: Color = Color(0.12, 0.2, 0.32)) -> Node3D:
	# Placa de rua/comércio: fundo físico + texto Label3D (sem textura
	# binária). O fundo é dimensionado PELO texto (largura média de glifo
	# ~0,55em) pra manchete nunca vazar da placa — antes "MERCADO ULTRA"
	# tinha texto de ~4m sobre fundo de 2,1m.
	var pixel: float = 0.004
	var altura_texto: float = float(tamanho_fonte) * pixel
	var largura: float = maxf(1.2, float(texto.length()) * 0.55 * altura_texto + 0.34)
	var altura: float = maxf(0.52, altura_texto * 1.5)
	var raiz: Node3D = caixa(pai, "Placa", pos, Vector3(largura, altura, 0.06), fundo, false, Vector3(0.0, rot_y_graus, 0.0), 0.6, 0.2)
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho_fonte
	rotulo.pixel_size = pixel
	rotulo.modulate = cor
	rotulo.outline_size = 8
	rotulo.outline_modulate = Color(0, 0, 0, 0.85)
	rotulo.double_sided = false
	rotulo.position = Vector3(0.0, 0.0, 0.05)
	rotulo.visibility_range_end = 75.0
	rotulo.visibility_range_end_margin = 8.0
	raiz.add_child(rotulo)
	return raiz


## Texto 3D solto (manchete de TV, cartaz, recado na geladeira): Label3D
## com contorno e LOD próprio. `rot_graus` orienta a face do texto
## (padrão Label3D encara +Z; pra encarar -Z use rot_y=180).
static func texto_3d(pai: Node, texto: String, pos: Vector3, rot_graus: Vector3 = Vector3.ZERO, tamanho_fonte: int = 64, pixel: float = 0.002, cor: Color = Color(0.95, 0.94, 0.9), faixa_visivel: float = 40.0) -> Label3D:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho_fonte
	rotulo.pixel_size = pixel
	rotulo.modulate = cor
	rotulo.outline_size = 6
	rotulo.outline_modulate = Color(0, 0, 0, 0.8)
	rotulo.double_sided = false
	rotulo.position = pos
	rotulo.rotation_degrees = rot_graus
	rotulo.visibility_range_end = faixa_visivel
	rotulo.visibility_range_end_margin = 5.0
	pai.add_child(rotulo)
	return rotulo


## Telhado em prisma triangular (duas águas), cumeeira ao longo de X.
static func telhado(pai: Node, nome: String, pos: Vector3, largura: float, altura: float, profundidade: float, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var x: float = largura * 0.5
	var z: float = profundidade * 0.5
	# Vértices: base retangular + cumeeira.
	var a := Vector3(-x, 0, -z)
	var b := Vector3(x, 0, -z)
	var c := Vector3(x, 0, z)
	var d := Vector3(-x, 0, z)
	var e := Vector3(-x, altura, 0)
	var f := Vector3(x, altura, 0)
	var tris: Array = [
		[d, c, f], [d, f, e],      # água da frente (+Z)
		[b, a, e], [b, e, f],      # água de trás (-Z)
		[a, d, e],                 # empena esquerda
		[c, b, f],                 # empena direita
		[a, b, c], [a, c, d],      # base
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	for tri: Array in tris:
		var p0: Vector3 = tri[0]
		var p1: Vector3 = tri[1]
		var p2: Vector3 = tri[2]
		var n: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
		verts.append_array([p0, p1, p2])
		normais.append_array([n, n, n])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: MeshInstance3D = _malha(raiz, mesh, cor, 0.95, 0.0, 0.0)
	mi.material_override = material_texturizado(cor, 0.55, 0.2, 0.95)
	if colisao:
		var forma := ConvexPolygonShape3D.new()
		forma.points = PackedVector3Array([a, b, c, d, e, f])
		var cs := CollisionShape3D.new()
		cs.shape = forma
		raiz.add_child(cs)
	return raiz


## Espalha muitas cópias baratas de uma primitiva (grama, mato, pedras,
## folhas, juntas de calçada, faixas da rua) num único draw call via
## MultiMesh. `pontos` = Array de Transform3D. Por padrão entra no grupo
## "vegetacao_densa" pra qualidade adaptativa reduzir a contagem visível
## sem recriar nada; passe `grupo=""` pra detalhe que NÃO pode sumir na
## Baixa (janelas de bloco, faixas da rua — sumir 65% delas quebra a cena).
static func multimesh(pai: Node, nome: String, mesh: Mesh, cor: Color, pontos: Array, faixa_visivel: float = 55.0, grupo: String = "vegetacao_densa", cores: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if cores.size() == pontos.size() and cores.size() > 0:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = pontos.size()
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for i: int in pontos.size():
		var t: Transform3D = pontos[i] as Transform3D
		mm.set_instance_transform(i, t)
		if mm.use_colors:
			mm.set_instance_color(i, cores[i] as Color)
		minimo = minimo.min(t.origin)
		maximo = maximo.max(t.origin)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.set_meta("rotulo", nome)
	mmi.multimesh = mm
	if mm.use_colors:
		var mat_inst := StandardMaterial3D.new()
		mat_inst.albedo_color = Color.WHITE
		mat_inst.vertex_color_use_as_albedo = true
		mat_inst.roughness = 0.95
		mmi.material_override = mat_inst
	else:
		mmi.material_override = material(cor, 0.95)
	# AABB explícita cobrindo todas as instâncias: sem isso o culling pode
	# apagar o lote inteiro quando a origem sai da tela (mato/juntas
	# espalhados por 90m de rua).
	if pontos.size() > 0:
		var margem: float = mesh.get_aabb().size.length()
		mmi.custom_aabb = AABB(minimo - Vector3.ONE * margem, (maximo - minimo) + Vector3.ONE * margem * 2.0)
	mmi.visibility_range_end = faixa_visivel
	mmi.visibility_range_end_margin = 8.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grupo != "":
		mmi.add_to_group(grupo)
	pai.add_child(mmi)
	return mmi


## Rampa em cunha (prisma triangular): o pé nasce no nível do piso, sem
## degrau — laje inclinada vira parede pro CharacterBody na entrada.
## Local: pé em +Z (y=0), topo em -Z (y=altura). Gire com rot_y_graus:
## subir pro sul=0, norte=180, leste=-90, oeste=90.
static func rampa(pai: Node, nome: String, pos: Vector3, largura: float, comprimento: float, altura: float, cor: Color, rot_y_graus: float = 0.0) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, Vector3(0, rot_y_graus, 0), true)
	var x: float = largura * 0.5
	var z: float = comprimento * 0.5
	var a := Vector3(-x, 0, z)    # pé esquerdo
	var b := Vector3(x, 0, z)     # pé direito
	var c := Vector3(x, 0, -z)    # base topo direito
	var d := Vector3(-x, 0, -z)   # base topo esquerdo
	var e := Vector3(-x, altura, -z)
	var f := Vector3(x, altura, -z)
	var tris: Array = [
		[a, b, f], [a, f, e],      # inclinação
		[d, c, f], [d, f, e],      # costas (vertical)
		[a, e, d],                 # lateral esquerda
		[b, c, f],                 # lateral direita
		[a, d, c], [a, c, b],      # base
	]
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	for tri: Array in tris:
		var p0: Vector3 = tri[0]
		var p1: Vector3 = tri[1]
		var p2: Vector3 = tri[2]
		var n: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
		verts.append_array([p0, p1, p2])
		normais.append_array([n, n, n])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normais
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: MeshInstance3D = _malha(raiz, mesh, cor, 0.98, 0.0, 0.0)
	mi.material_override = material_texturizado(cor, 0.5, 0.16, 0.98)
	var forma := ConvexPolygonShape3D.new()
	forma.points = PackedVector3Array([a, b, c, d, e, f])
	var cs := CollisionShape3D.new()
	cs.shape = forma
	raiz.add_child(cs)
	return raiz
