extends RefCounted
## Construtor procedural de cenário: primitivas com material PBR simples e
## colisão StaticBody3D fiel à caixa/cilindro. Tudo em código (sem assets
## binários nesta rodada), materiais reaproveitados por cor via cache.

static var _cache_materiais: Dictionary = {}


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


static func caixa(pai: Node, nome: String, pos: Vector3, tamanho: Vector3, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO, rugosidade: float = 0.92, metalico: float = 0.0, emissao: float = 0.0) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	_malha(raiz, mesh, cor, rugosidade, metalico, emissao)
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
	# Placa de rua/comércio: fundo físico + texto Label3D (sem textura binária).
	var largura: float = maxf(1.6, float(texto.length()) * 0.16)
	var raiz: Node3D = caixa(pai, "Placa", pos, Vector3(largura, 0.55, 0.06), fundo, false, Vector3(0.0, rot_y_graus, 0.0), 0.6, 0.2)
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho_fonte
	rotulo.pixel_size = 0.004
	rotulo.modulate = cor
	rotulo.outline_size = 8
	rotulo.outline_modulate = Color(0, 0, 0, 0.85)
	rotulo.double_sided = false
	rotulo.position = Vector3(0.0, 0.0, 0.05)
	raiz.add_child(rotulo)
	return raiz
