extends RefCounted
## Construtor procedural de cenário: primitivas com material PBR e
## colisão StaticBody3D fiel à caixa/cilindro. Tudo em código (sem assets
## binários), materiais reaproveitados via cache. A frente visual (D)
## ligou isto ao visual.gd: material_texturizado e o parâmetro opcional
## `superficie` das primitivas usam conjuntos PBR procedurais completos
## (albedo/normal/roughness/metallic/AO/heightmap). Assinaturas antigas
## intactas (parâmetros novos só no fim, com padrão) — personagens e
## gameplay não mudam.

const Visual := preload("res://scripts/visual.gd")

static var _cache_materiais: Dictionary = {}
static var _cache_texturas: Dictionary = {}
## Malhas/shapes primitivas compartilhadas por assinatura: antes cada
## caixa/cilindro/esfera criava BoxMesh/CylinderMesh/SphereMesh +
## CollisionShape novos (1.130 malhas únicas no gameplay, a maioria
## caixas de mesmo tamanho repetidas). Recurso compartilhado é seguro
## aqui: ninguém muta a malha depois de criada (material vai no
## MeshInstance3D via material_override, fusão só lê o tamanho).
static var _cache_malhas: Dictionary = {}
static var _cache_formas: Dictionary = {}
static var _mat_instancia_cor: StandardMaterial3D
const _TIPOS_TRIPLANAR: Array[String] = ["asfalto", "concreto", "calcada", "reboco", "terra", "pedra", "telha"]
const _TIPOS_PARALLAX: Array[String] = ["ceramica", "calcada", "concreto"]


static func _malha_caixa(tamanho: Vector3) -> BoxMesh:
	var chave: String = "box|%.4f,%.4f,%.4f" % [tamanho.x, tamanho.y, tamanho.z]
	if _cache_malhas.has(chave):
		return _cache_malhas[chave] as BoxMesh
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	_cache_malhas[chave] = mesh
	return mesh


static func _forma_caixa(tamanho: Vector3) -> BoxShape3D:
	var chave: String = "box|%.4f,%.4f,%.4f" % [tamanho.x, tamanho.y, tamanho.z]
	if _cache_formas.has(chave):
		return _cache_formas[chave] as BoxShape3D
	var forma := BoxShape3D.new()
	forma.size = tamanho
	_cache_formas[chave] = forma
	return forma


static func _malha_cilindro(raio_topo: float, raio_base: float, altura: float, segmentos: int) -> CylinderMesh:
	var chave: String = "cil|%.4f,%.4f,%.4f,%d" % [raio_topo, raio_base, altura, segmentos]
	if _cache_malhas.has(chave):
		return _cache_malhas[chave] as CylinderMesh
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = segmentos
	_cache_malhas[chave] = mesh
	return mesh


static func _forma_cilindro(raio: float, altura: float) -> CylinderShape3D:
	var chave: String = "cil|%.4f,%.4f" % [raio, altura]
	if _cache_formas.has(chave):
		return _cache_formas[chave] as CylinderShape3D
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = altura
	_cache_formas[chave] = forma
	return forma


static func _malha_esfera(raio: float, segmentos: int) -> SphereMesh:
	var chave: String = "esf|%.4f,%d" % [raio, segmentos]
	if _cache_malhas.has(chave):
		return _cache_malhas[chave] as SphereMesh
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = segmentos
	mesh.rings = maxi(4, segmentos * 2 / 3)
	_cache_malhas[chave] = mesh
	return mesh


static func _forma_esfera(raio: float) -> SphereShape3D:
	var chave: String = "esf|%.4f" % raio
	if _cache_formas.has(chave):
		return _cache_formas[chave] as SphereShape3D
	var forma := SphereShape3D.new()
	forma.radius = raio
	_cache_formas[chave] = forma
	return forma


static func _malha_capsula(raio: float, altura: float, segmentos: int) -> CapsuleMesh:
	var chave: String = "cap|%.4f,%.4f,%d" % [raio, altura, segmentos]
	if _cache_malhas.has(chave):
		return _cache_malhas[chave] as CapsuleMesh
	var mesh := CapsuleMesh.new()
	mesh.radius = raio
	mesh.height = altura
	mesh.radial_segments = segmentos
	mesh.rings = maxi(3, segmentos / 2)
	_cache_malhas[chave] = mesh
	return mesh


## Quantos recursos primitivos o cache segura (relatório/medição).
static func cache_primitivas() -> Dictionary:
	return {"malhas": _cache_malhas.size(), "formas": _cache_formas.size(),
		"materiais": _cache_materiais.size(), "texturas": _cache_texturas.size()}


## Textura procedural (ruído) gerada em código — sem asset binário.
## Devolve tons de cinza em volta de 0,86 pra multiplicar pela cor do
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
	var escuro: float = clampf(0.86 - contraste * 0.35, 0.55, 0.95)
	var claro: float = clampf(0.86 + contraste * 0.3, 0.6, 1.0)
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


## Antes: só albedo com ruído cinza. Agora: conjunto PBR completo do
## visual.gd (normal + AO assado + roughness variando), mesmo contrato.
## `escala_ruido` vira escala de UV; `contraste` é absorvido pelo padrão.
static func material_texturizado(cor: Color, escala_ruido: float, contraste: float, rugosidade: float = 0.95) -> StandardMaterial3D:
	var uv: float = clampf(0.8 + escala_ruido * 1.1, 0.9, 2.0)
	return Visual.material_superficie("generico", cor, uv, false, false, rugosidade)


## Material de superfície nomeada (tinta/asfalto/concreto/reboco/madeira/
## metal_ferrugem/telha/terra/tecido/ceramica/folhagem/tronco/vidro).
## Superfícies grandes usam triplanar (sem esticar a textura na caixa de
## 40m); pisos próximos ganham parallax (heightmap, fora na Baixa).
static func material_superficie(tipo: String, cor: Color, tamanho: Vector3) -> StandardMaterial3D:
	if tipo == "vidro":
		return Visual.material_vidro(cor)
	var maior: float = maxf(tamanho.x, maxf(tamanho.y, tamanho.z))
	if tipo == "tinta":
		# Parede interna pintada: repeticao larga, variacao quase
		# invisivel. Triplanar aqui so custava amostra por pixel.
		return Visual.material_superficie(tipo, cor, clampf(maior / 3.2, 0.8, 2.2), false, false)
	if tipo in _TIPOS_PARALLAX and tamanho.y <= 0.35 and maior <= 14.0:
		# Piso próximo: UV proporcional ao tamanho real + parallax.
		var uv_piso: float = clampf(maior / 1.5, 1.0, 16.0)
		return Visual.material_superficie(tipo, cor, uv_piso, false, true)
	if tipo in _TIPOS_TRIPLANAR and maior > 2.4:
		# Escala triplanar em metros locais: 1 repetição a cada ~2m
		return Visual.material_superficie(tipo, cor, 0.5, true, false)
	var uv: float = clampf(maior / 1.6, 1.0, 3.5)
	return Visual.material_superficie(tipo, cor, uv, false, false)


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


static func caixa(pai: Node, nome: String, pos: Vector3, tamanho: Vector3, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO, rugosidade: float = 0.92, metalico: float = 0.0, emissao: float = 0.0, textura: float = 0.0, superficie: String = "") -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var mi: MeshInstance3D = _malha(raiz, _malha_caixa(tamanho), cor, rugosidade, metalico, emissao)
	if superficie != "":
		mi.material_override = material_superficie(superficie, cor, tamanho)
	elif textura > 0.0:
		mi.material_override = material_texturizado(cor, textura, 0.1, rugosidade)
	if colisao:
		var cs := CollisionShape3D.new()
		cs.shape = _forma_caixa(tamanho)
		raiz.add_child(cs)
	return raiz


static func cilindro(pai: Node, nome: String, pos: Vector3, raio_topo: float, raio_base: float, altura: float, cor: Color, colisao: bool = true, rot_graus: Vector3 = Vector3.ZERO, segmentos: int = 14, rugosidade: float = 0.9, superficie: String = "") -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, colisao)
	var mi_cil: MeshInstance3D = _malha(raiz, _malha_cilindro(raio_topo, raio_base, altura, segmentos), cor, rugosidade, 0.0, 0.0)
	if superficie != "":
		mi_cil.material_override = material_superficie(superficie, cor, Vector3(raio_base * 2.0, altura, raio_base * 2.0))
	if colisao:
		var cs := CollisionShape3D.new()
		cs.shape = _forma_cilindro(maxf(raio_topo, raio_base), altura)
		raiz.add_child(cs)
	return raiz


static func esfera(pai: Node, nome: String, pos: Vector3, raio: float, cor: Color, escala: Vector3 = Vector3.ONE, colisao: bool = false, rugosidade: float = 0.95, superficie: String = "", segmentos: int = 18) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, Vector3.ZERO, colisao)
	raiz.scale = escala
	var mi_esf: MeshInstance3D = _malha(raiz, _malha_esfera(raio, segmentos), cor, rugosidade, 0.0, 0.0)
	if superficie != "":
		mi_esf.material_override = material_superficie(superficie, cor, Vector3.ONE * raio * 2.0)
	if colisao:
		var cs := CollisionShape3D.new()
		cs.shape = _forma_esfera(raio)
		raiz.add_child(cs)
	return raiz


static func capsula(pai: Node, nome: String, pos: Vector3, raio: float, altura: float, cor: Color, rot_graus: Vector3 = Vector3.ZERO, rugosidade: float = 0.85, segmentos: int = 14) -> Node3D:
	var raiz: Node3D = _base(pai, nome, pos, rot_graus, false)
	_malha(raiz, _malha_capsula(raio, altura, segmentos), cor, rugosidade, 0.0, 0.0)
	return raiz


## Troca o material da primeira MeshInstance3D de um prop criado
## pelas primitivas acima (quadro com imagem, tela de TV etc.).
static func definir_material(no: Node, mat: Material) -> void:
	for filho: Node in no.find_children("*", "MeshInstance3D", true, false):
		(filho as MeshInstance3D).material_override = mat
		return


static func placa(pai: Node, texto: String, pos: Vector3, rot_y_graus: float, tamanho_fonte: int = 96, cor: Color = Color(0.92, 0.9, 0.85), fundo: Color = Color(0.12, 0.2, 0.32)) -> Node3D:
	# Placa de rua/comércio: fundo físico + texto Label3D (sem textura
	# binária). O fundo é dimensionado PELO texto (largura média de glifo
	# ~0,55em) pra manchete nunca vazar da placa — antes "MERCADO ULTRA"
	# tinha texto de ~4m sobre fundo de 2,1m.
	var pixel: float = 0.004
	var altura_texto: float = float(tamanho_fonte) * pixel
	var largura: float = maxf(1.2, float(texto.length()) * 0.55 * altura_texto + 0.34)
	var altura: float = maxf(0.52, altura_texto * 1.5)
	var raiz: Node3D = caixa(pai, "Placa", pos, Vector3(largura, altura, 0.06), fundo, false, Vector3(0.0, rot_y_graus, 0.0), 0.6, 0.2, 0.0, 0.35)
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
	mi.material_override = material_superficie("telha", cor, Vector3(largura, altura, profundidade))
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
static func multimesh(pai: Node, nome: String, mesh: Mesh, cor: Color, pontos: Array, faixa_visivel: float = 55.0, grupo: String = "vegetacao_densa", cores: Array = [], material_extra: Material = null) -> MultiMeshInstance3D:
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
	if material_extra != null:
		mmi.material_override = material_extra
	elif mm.use_colors:
		# Cor por instancia x detalhe PBR (pedra/concreto): entulho e
		# muretas deixam de ser caixas lisas sem custo de draw call.
		# Um material só pra todos os lotes com cor por instância
		# (antes: duplicate() por lote, dezenas de materiais iguais).
		if _mat_instancia_cor == null:
			_mat_instancia_cor = Visual.material_superficie("pedra", Color.WHITE, 2.4).duplicate() as StandardMaterial3D
			_mat_instancia_cor.vertex_color_use_as_albedo = true
		mmi.material_override = _mat_instancia_cor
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
	mi.material_override = material_superficie("pedra", cor, Vector3(largura, altura, comprimento))
	var forma := ConvexPolygonShape3D.new()
	forma.points = PackedVector3Array([a, b, c, d, e, f])
	var cs := CollisionShape3D.new()
	cs.shape = forma
	raiz.add_child(cs)
	return raiz
