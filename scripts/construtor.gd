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


# ============================================================ NOMES (trocar aqui)
## FONTE ÚNICA dos nomes de rua/praça exibidos em placas. O usuário vai
## trocar os nomes depois: basta editar ESTE dicionário — mundo.gd e
## main_menu.gd leem daqui, nenhum nome novo fica fixo em placa solta.
const NOMES: Dictionary = {
	"avenida_principal": "Av. Josino José de Almeida",
	"avenida_leste": "Av. Murilo Dantas",
	"canal_3": "Av. Caçula Barreto · Canal 3",
	"canal_4": "Av. Adel Nunes · Canal 4",
	"canal_5": "Av. Dr. José Tomaz · Canal 5",
	"praca_farol": "Praça Tenente Domingues Fontes",
	"praca_sul": "Praça Acrísio Garcez",
	"praca_oeste": "Praça do Triângulo",
	"bairro": "FAROLÂNDIA",
	"mercado": "MERCADO ULTRA",
	"universidade": "UNIT",
	"beco_sul": "Rua Agenor Machado",
}


# ============================================================ KIT DE MODELAGEM
## Modelagem profissional por código (frente G): construtor de malha
## fundida com cor de vértice — centenas de peças (treliça do farol,
## carroceria, galhos, telhado) viram 1 MeshInstance3D por material,
## sem asset binário. UV planar por eixo dominante (0,45 rep/m) pra
## textura PBR procedural assentar sem esticar.
class Malha:
	var verts := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()

	func _uv(p: Vector3, n: Vector3) -> Vector2:
		var an: Vector3 = n.abs()
		if an.y >= an.x and an.y >= an.z:
			return Vector2(p.x, p.z) * 0.45
		if an.x >= an.z:
			return Vector2(p.z, p.y) * 0.45
		return Vector2(p.x, p.y) * 0.45

	func tri(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
		var n: Vector3 = (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		# Godot: face frontal e horaria; normal externa pede ordem a,c,b.
		for p: Vector3 in [a, c, b]:
			verts.append(p)
			normais.append(n)
			cores.append(cor)
			uvs.append(_uv(p, n))

	func tri_uv(a: Vector3, b: Vector3, c: Vector3, cor: Color,
			ua: Vector2, ub: Vector2, uc: Vector2, normal: Vector3) -> void:
		var n: Vector3 = normal.normalized()
		var pontos: Array = [a, b, c]
		var coords: Array = [ua, ub, uc]
		for i: int in 3:
			verts.append(pontos[i])
			normais.append(n)
			cores.append(cor)
			uvs.append(coords[i])

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
		# a-b-c-d em ordem (perimetro); dois triangulos.
		tri(a, b, c, cor)
		tri(a, c, d, cor)

	func caixa(centro: Vector3, tamanho: Vector3, cor: Color,
			base: Basis = Basis.IDENTITY) -> void:
		var h: Vector3 = tamanho * 0.5
		var cantos: Array = []
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					cantos.append(centro + base * Vector3(sx * h.x, sy * h.y, sz * h.z))
		# indices: x*4+y*2+z (0=-,1=+)
		var faces: Array = [
			[5, 7, 3, 1], [0, 2, 6, 4], [3, 7, 6, 2],
			[4, 5, 1, 0], [4, 6, 7, 5], [1, 3, 2, 0],
		]
		for f: Array in faces:
			quad(cantos[f[0]], cantos[f[1]], cantos[f[2]], cantos[f[3]], cor)

	## Viga/cano entre dois pontos (trelica, galho, corda, gradil).
	func viga(a: Vector3, b: Vector3, raio: float, cor: Color,
			lados: int = 6, raio_b: float = -1.0, tampas: bool = false) -> void:
		var eixo: Vector3 = b - a
		var comp: float = eixo.length()
		if comp < 1e-5:
			return
		eixo /= comp
		var ref: Vector3 = Vector3.UP if absf(eixo.y) < 0.92 else Vector3.RIGHT
		var u: Vector3 = eixo.cross(ref).normalized()
		var v: Vector3 = eixo.cross(u).normalized()
		var rb: float = raio if raio_b < 0.0 else raio_b
		for i: int in lados:
			var a0: float = TAU * float(i) / float(lados)
			var a1: float = TAU * float(i + 1) / float(lados)
			var d0: Vector3 = u * cos(a0) + v * sin(a0)
			var d1: Vector3 = u * cos(a1) + v * sin(a1)
			quad(a + d0 * raio, a + d1 * raio, b + d1 * rb, b + d0 * rb, cor)
			if tampas:
				tri(a, a + d1 * raio, a + d0 * raio, cor)
				tri(b, b + d0 * rb, b + d1 * rb, cor)

	func cilindro(centro: Vector3, raio_topo: float, raio_base: float,
			altura: float, cor: Color, lados: int = 14,
			base: Basis = Basis.IDENTITY, tampas: bool = true) -> void:
		var topo: Vector3 = centro + base * Vector3(0, altura * 0.5, 0)
		var fundo: Vector3 = centro + base * Vector3(0, -altura * 0.5, 0)
		for i: int in lados:
			var a0: float = TAU * float(i) / float(lados)
			var a1: float = TAU * float(i + 1) / float(lados)
			var d0: Vector3 = base * Vector3(cos(a0), 0, sin(a0))
			var d1: Vector3 = base * Vector3(cos(a1), 0, sin(a1))
			quad(fundo + d0 * raio_base, topo + d0 * raio_topo,
				topo + d1 * raio_topo, fundo + d1 * raio_base, cor)
			if tampas:
				tri(topo, topo + d1 * raio_topo, topo + d0 * raio_topo, cor)
				tri(fundo, fundo + d0 * raio_base, fundo + d1 * raio_base, cor)

	func esfera(centro: Vector3, raio: float, cor: Color,
			escala: Vector3 = Vector3.ONE, segmentos: int = 12,
			aneis: int = 8) -> void:
		for anel: int in aneis:
			var v0: float = PI * float(anel) / float(aneis)
			var v1: float = PI * float(anel + 1) / float(aneis)
			for seg: int in segmentos:
				var u0: float = TAU * float(seg) / float(segmentos)
				var u1: float = TAU * float(seg + 1) / float(segmentos)
				var pontos: Array = []
				for par: Array in [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]:
					var dir := Vector3(sin(par[1]) * cos(par[0]), cos(par[1]),
						sin(par[1]) * sin(par[0]))
					pontos.append([centro + dir * raio * escala, dir])
				# quad com normais suaves (direcao da esfera)
				for idx: Array in [[0, 1, 2], [0, 2, 3]]:
					for k: int in idx:
						var p: Vector3 = pontos[k][0]
						var n: Vector3 = (pontos[k][1] as Vector3).normalized()
						verts.append(p)
						normais.append(n)
						cores.append(cor)
						uvs.append(_uv(p, n))

	## Anel plano (piso da praca) com desgaste alternado por segmento.
	func anel(centro: Vector3, r_int: float, r_ext: float, cor: Color,
			segmentos: int = 48, desgaste: float = 0.16,
			rng: RandomNumberGenerator = null) -> void:
		for i: int in segmentos:
			var a0: float = TAU * float(i) / float(segmentos)
			var a1: float = TAU * float(i + 1) / float(segmentos)
			var c: Color = cor
			if rng != null:
				c = cor.darkened(rng.randf() * desgaste)
				if rng.randf() < 0.1:
					c = c.lerp(Color(0.45, 0.42, 0.38), 0.55)  # pintura comida
			var p0: Vector3 = centro + Vector3(cos(a0) * r_int, 0, sin(a0) * r_int)
			var p1: Vector3 = centro + Vector3(cos(a1) * r_int, 0, sin(a1) * r_int)
			var p2: Vector3 = centro + Vector3(cos(a1) * r_ext, 0, sin(a1) * r_ext)
			var p3: Vector3 = centro + Vector3(cos(a0) * r_ext, 0, sin(a0) * r_ext)
			quad(p0, p1, p2, p3, c)

	## Revolucao de perfil (raio, altura): tambor do farol, cupula, vaso.
	## `cores_seg` opcional: cor por segmento angular (ferrugem/grafite).
	func lathe(perfil: Array, cor: Color, lados: int = 20,
			centro: Vector3 = Vector3.ZERO, cores_seg: Array = []) -> void:
		for i: int in lados:
			var a0: float = TAU * float(i) / float(lados)
			var a1: float = TAU * float(i + 1) / float(lados)
			var c: Color = cores_seg[i % cores_seg.size()] if not cores_seg.is_empty() else cor
			for j: int in perfil.size() - 1:
				var q0: Vector2 = perfil[j]
				var q1: Vector2 = perfil[j + 1]
				var p0: Vector3 = centro + Vector3(cos(a0) * q0.x, q0.y, sin(a0) * q0.x)
				var p1: Vector3 = centro + Vector3(cos(a1) * q0.x, q0.y, sin(a1) * q0.x)
				var p2: Vector3 = centro + Vector3(cos(a1) * q1.x, q1.y, sin(a1) * q1.x)
				var p3: Vector3 = centro + Vector3(cos(a0) * q1.x, q1.y, sin(a0) * q1.x)
				quad(p0, p3, p2, p1, c)

	## Extrusao de perfil 2D (XY) entre z0..z1: carroceria, cabine.
	func extrude(perfil: Array, z0: float, z1: float, cor: Color) -> void:
		var n: int = perfil.size()
		for i: int in n:
			var q0: Vector2 = perfil[i]
			var q1: Vector2 = perfil[(i + 1) % n]
			quad(Vector3(q0.x, q0.y, z0), Vector3(q1.x, q1.y, z0),
				Vector3(q1.x, q1.y, z1), Vector3(q0.x, q0.y, z1), cor)
		var poligono := PackedVector2Array()
		for q: Vector2 in perfil:
			poligono.append(q)
		var indices: PackedInt32Array = Geometry2D.triangulate_polygon(poligono)
		for t: int in range(0, indices.size(), 3):
			var a: Vector2 = perfil[indices[t]]
			var b: Vector2 = perfil[indices[t + 1]]
			var c: Vector2 = perfil[indices[t + 2]]
			tri(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1), cor)
			tri(Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0), Vector3(b.x, b.y, z0), cor)

	## Telhado ceramico de 4 aguas com beiral, testeira e cumeeira/espigoes
	## (casa sergipana). Base em `centro` (y = topo da parede).
	func telhado_quatro_aguas(centro: Vector3, largura: float,
			profundidade: float, altura: float, cor: Color,
			cor_cumeeira: Color, beiral: float = 0.55) -> void:
		var lx: float = largura * 0.5 + beiral
		var lz: float = profundidade * 0.5 + beiral
		var meia_cumeeira: float = maxf(0.0, (largura - profundidade) * 0.5)
		var eave: Array = [
			centro + Vector3(-lx, 0, -lz), centro + Vector3(lx, 0, -lz),
			centro + Vector3(lx, 0, lz), centro + Vector3(-lx, 0, lz)]
		var cume_e: Vector3 = centro + Vector3(-meia_cumeeira, altura, 0)
		var cume_d: Vector3 = centro + Vector3(meia_cumeeira, altura, 0)
		# aguas: frente/tras (trapezio) e laterais (triangulo)
		quad(eave[3], eave[2], cume_d, cume_e, cor)
		quad(eave[1], eave[0], cume_e, cume_d, cor)
		tri(eave[0], eave[3], cume_e, cor)
		tri(eave[2], eave[1], cume_d, cor)
		# testeira (faixa vertical do beiral) + forro
		for i: int in 4:
			var a: Vector3 = eave[i]
			var b: Vector3 = eave[(i + 1) % 4]
			quad(a, b, b + Vector3(0, -0.16, 0), a + Vector3(0, -0.16, 0),
				cor_cumeeira.darkened(0.25))
		quad(eave[0] + Vector3(0, -0.16, 0), eave[1] + Vector3(0, -0.16, 0),
			eave[2] + Vector3(0, -0.16, 0), eave[3] + Vector3(0, -0.16, 0),
			Color(0.82, 0.8, 0.74))
		# cumeeira e espigoes (telha de acabamento, canos achatados)
		if meia_cumeeira > 0.05:
			viga(cume_e, cume_d, 0.13, cor_cumeeira, 7)
		for i: int in 4:
			var topo: Vector3 = cume_e if i in [0, 3] else cume_d
			viga(eave[i] + Vector3(0, 0.02, 0), topo, 0.1, cor_cumeeira, 6)

	func tris() -> int:
		return verts.size() / 3

	func fechar(nome: String, material: Material,
			sombra: bool = true) -> MeshInstance3D:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normais
		arr[Mesh.ARRAY_COLOR] = cores
		arr[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = nome
		mi.set_meta("rotulo", nome)
		mi.mesh = mesh
		mi.material_override = material
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return mi


## Material PBR com cor de vertice (modelos fundidos do kit).
static func material_vertice(tipo: String = "generico",
		rugosidade: float = 0.92, metalico: float = 0.0) -> StandardMaterial3D:
	var chave: String = "vert|%s|%.2f|%.2f" % [tipo, rugosidade, metalico]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m: StandardMaterial3D = Visual.material_superficie(
		tipo, Color.WHITE, 1.0).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.roughness = rugosidade
	m.heightmap_enabled = false
	if metalico > 0.0:
		m.metallic = metalico
		m.metallic_texture = null
	_cache_materiais[chave] = m
	return m


# ============================================================ MODELO: FAROL
## Farol da Farolândia conforme as fotos do usuário (01:09): treliça
## metálica preta/branca sobre pernas (pilotis), tambor cilíndrico
## branco ELEVADO, coluna central preto/branco, galeria e lanterna com
## cúpula branca. Nada de torre sólida. `dano` 0..1 remove contraventos
## e gradil (destruído, mas reconhecível). Retorna {raiz, altura_lanterna,
## lampada_mat, vidro_mat} — quem chama posiciona/inclina e liga o feixe.
static func modelo_farol(altura: float = 17.0, dano: float = 0.35,
		semente: int = 7, com_colisao: bool = false) -> Dictionary:
	var u: float = altura / 17.0
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var preto := Malha.new()
	var branco := Malha.new()
	var concreto := Malha.new()
	var cor_preto := Color(0.09, 0.09, 0.1)
	var cor_branco := Color(0.86, 0.84, 0.79)
	var cor_ferrugem := Color(0.45, 0.27, 0.16)
	var raiz := Node3D.new()
	raiz.name = "FarolTrelica"
	raiz.set_meta("rotulo", "FarolTrelica")
	raiz.set_meta("otim_isento", true)

	# Plinto circular de concreto + anel de pedra.
	concreto.cilindro(Vector3(0, 0.16 * u, 0), 3.35 * u, 3.55 * u, 0.32 * u,
		Color(0.52, 0.5, 0.46), 24)
	concreto.anel(Vector3(0, 0.33 * u, 0), 2.9 * u, 3.35 * u,
		Color(0.58, 0.55, 0.5), 24, 0.2, rng)

	# Pernas: 8 pilotis inclinados do plinto ao tambor + contraventos.
	var pes: Array = []
	var topos_perna: Array = []
	for i: int in 8:
		var ang: float = TAU * float(i) / 8.0 + 0.2
		var pe := Vector3(cos(ang) * 3.0, 0.3, sin(ang) * 3.0) * u
		var topo := Vector3(cos(ang) * 2.42, 3.15, sin(ang) * 2.42) * u
		pes.append(pe)
		topos_perna.append(topo)
		preto.viga(pe, topo, 0.1 * u, cor_preto, 7)
		concreto.caixa(pe + Vector3(0, 0.05 * u, 0),
			Vector3(0.5, 0.18, 0.5) * u, Color(0.5, 0.48, 0.44),
			Basis(Vector3.UP, -ang))
	for i: int in 8:
		var j: int = (i + 1) % 8
		# anéis horizontais entre pernas (2 alturas)
		for t: float in [0.38, 0.78]:
			var a: Vector3 = (pes[i] as Vector3).lerp(topos_perna[i], t)
			var b: Vector3 = (pes[j] as Vector3).lerp(topos_perna[j], t)
			preto.viga(a, b, 0.045 * u, cor_preto, 5)
		# X do vão inferior (some com dano)
		if rng.randf() > dano * 0.5:
			var a2: Vector3 = (pes[i] as Vector3).lerp(topos_perna[i], 0.05)
			var b2: Vector3 = (pes[j] as Vector3).lerp(topos_perna[j], 0.72)
			preto.viga(a2, b2, 0.04 * u, cor_preto.darkened(0.1), 5)
		if rng.randf() > dano * 0.5:
			var a3: Vector3 = (pes[j] as Vector3).lerp(topos_perna[j], 0.05)
			var b3: Vector3 = (pes[i] as Vector3).lerp(topos_perna[i], 0.72)
			preto.viga(a3, b3, 0.04 * u, cor_preto.darkened(0.1), 5)
	# Viga-anel sob o tambor.
	for i: int in 8:
		preto.viga(topos_perna[i], topos_perna[(i + 1) % 8], 0.09 * u, cor_preto, 6)

	# Tambor branco elevado (lathe com ferrugem/grafite por segmento).
	var cores_tambor: Array = []
	for i: int in 24:
		var c: Color = cor_branco.darkened(rng.randf() * 0.14)
		if rng.randf() < 0.22:
			c = c.lerp(cor_ferrugem, rng.randf_range(0.25, 0.6))
		cores_tambor.append(c)
	branco.lathe([
		Vector2(2.42, 3.15) * u, Vector2(2.58, 3.4) * u, Vector2(2.52, 5.85) * u,
		Vector2(2.44, 6.22) * u, Vector2(2.66, 6.38) * u, Vector2(2.66, 6.56) * u,
		Vector2(2.3, 6.56) * u], cor_branco, 24, Vector3.ZERO, cores_tambor)
	# Porta de ferro do tambor + escada externa de marinheiro.
	var porta_ang: float = 0.9
	var porta_pos := Vector3(cos(porta_ang) * 2.52, 4.35, sin(porta_ang) * 2.52) * u
	preto.caixa(porta_pos, Vector3(0.85, 1.9, 0.1) * u, Color(0.16, 0.15, 0.15),
		Basis(Vector3.UP, -porta_ang + PI * 0.5))
	for degrau: int in 9:
		var y: float = (0.55 + float(degrau) * 0.32) * u
		var r_esc: float = lerpf(3.05, 2.6, float(degrau) / 8.0) * u
		var p := Vector3(cos(porta_ang) * r_esc, y, sin(porta_ang) * r_esc)
		var lado := Vector3(-sin(porta_ang), 0, cos(porta_ang))
		preto.viga(p - lado * 0.3 * u, p + lado * 0.3 * u, 0.03 * u, cor_preto, 5)

	# Gradil do topo do tambor.
	for i: int in 20:
		if rng.randf() < dano * 0.45:
			continue
		var ang: float = TAU * float(i) / 20.0
		var base_p := Vector3(cos(ang) * 2.58, 6.56, sin(ang) * 2.58) * u
		preto.viga(base_p, base_p + Vector3(0, 0.8, 0) * u, 0.028 * u, cor_preto, 5)
	for i: int in 20:
		var a0: float = TAU * float(i) / 20.0
		var a1: float = TAU * float(i + 1) / 20.0
		preto.viga(Vector3(cos(a0) * 2.58, 7.34, sin(a0) * 2.58) * u,
			Vector3(cos(a1) * 2.58, 7.34, sin(a1) * 2.58) * u,
			0.032 * u, cor_preto, 5)

	# Treliça piramidal: 8 montantes convergindo, anéis e X por vão.
	# Pintura das fotos: metade inferior branca, superior preta.
	var niveis_y: Array = [6.56, 8.35, 10.1, 11.85, 13.55]
	var niveis_r: Array = [2.32, 1.94, 1.55, 1.18, 0.88]
	var nos: Array = []  # [nivel][i] -> Vector3
	for nv: int in niveis_y.size():
		var linha: Array = []
		for i: int in 8:
			var ang: float = TAU * float(i) / 8.0 + 0.2
			linha.append(Vector3(cos(ang) * niveis_r[nv], niveis_y[nv],
				sin(ang) * niveis_r[nv]) * u)
		nos.append(linha)
	for nv: int in niveis_y.size() - 1:
		var malha_montante: Malha = branco if nv < 2 else preto
		var cor_montante: Color = cor_branco if nv < 2 else cor_preto
		for i: int in 8:
			var j: int = (i + 1) % 8
			malha_montante.viga(nos[nv][i], nos[nv + 1][i],
				lerpf(0.085, 0.06, float(nv) / 3.0) * u, cor_montante, 6)
			# anel do nível
			malha_montante.viga(nos[nv][i], nos[nv][j], 0.05 * u, cor_montante, 5)
			# X do painel
			if rng.randf() > dano * 0.4:
				malha_montante.viga(nos[nv][i], nos[nv + 1][j], 0.04 * u,
					cor_montante.darkened(0.08), 5)
			if rng.randf() > dano * 0.4:
				malha_montante.viga(nos[nv][j], nos[nv + 1][i], 0.04 * u,
					cor_montante.darkened(0.08), 5)
	for i: int in 8:
		preto.viga(nos[4][i], nos[4][(i + 1) % 8], 0.055 * u, cor_preto, 5)

	# Coluna central preto/branco (o eixo da escada).
	preto.cilindro(Vector3(0, 8.15, 0) * u, 0.54 * u, 0.6 * u, 3.3 * u, cor_preto, 14)
	branco.cilindro(Vector3(0, 10.55, 0) * u, 0.5 * u, 0.54 * u, 1.6 * u, cor_branco, 14)
	preto.cilindro(Vector3(0, 12.65, 0) * u, 0.46 * u, 0.5 * u, 2.7 * u, cor_preto, 14)
	# Janelinhas da coluna.
	for k: int in 3:
		var ang_j: float = 0.6 + float(k) * 2.1
		var pj := Vector3(cos(ang_j) * 0.55, 8.6 + float(k) * 1.9, sin(ang_j) * 0.55) * u
		concreto.caixa(pj, Vector3(0.3, 0.55, 0.08) * u, Color(0.05, 0.06, 0.08),
			Basis(Vector3.UP, -ang_j + PI * 0.5))

	# Galeria + gradil + lanterna + cúpula branca.
	preto.cilindro(Vector3(0, 13.95, 0) * u, 1.32 * u, 1.2 * u, 0.24 * u, cor_preto, 18)
	for i: int in 16:
		if rng.randf() < dano * 0.4:
			continue
		var ang: float = TAU * float(i) / 16.0
		var base_g := Vector3(cos(ang) * 1.24, 14.07, sin(ang) * 1.24) * u
		preto.viga(base_g, base_g + Vector3(0, 0.78, 0) * u, 0.026 * u, cor_preto, 5)
	for i: int in 16:
		var a0: float = TAU * float(i) / 16.0
		var a1: float = TAU * float(i + 1) / 16.0
		preto.viga(Vector3(cos(a0) * 1.24, 14.85, sin(a0) * 1.24) * u,
			Vector3(cos(a1) * 1.24, 14.85, sin(a1) * 1.24) * u, 0.03 * u, cor_preto, 5)
	branco.cilindro(Vector3(0, 14.22, 0) * u, 0.86 * u, 0.92 * u, 0.34 * u, cor_branco, 16)
	for i: int in 8:
		var ang: float = TAU * float(i) / 8.0 + 0.2
		var pm := Vector3(cos(ang) * 0.74, 0, sin(ang) * 0.74) * u
		preto.viga(pm + Vector3(0, 14.38, 0) * u, pm + Vector3(0, 15.78, 0) * u,
			0.045 * u, cor_preto, 5)
	branco.lathe([
		Vector2(0.98, 15.78) * u, Vector2(0.94, 16.02) * u, Vector2(0.66, 16.52) * u,
		Vector2(0.3, 16.84) * u, Vector2(0.06, 17.0) * u], cor_branco, 18)
	preto.viga(Vector3(0, 16.95, 0) * u, Vector3(0, 17.55, 0) * u, 0.025 * u, cor_preto, 5)
	preto.esfera(Vector3(0, 17.02, 0) * u, 0.11 * u, cor_ferrugem, Vector3.ONE, 10, 7)

	# Vidro da lanterna + lâmpada (materiais próprios p/ cintilação).
	var vidro := Malha.new()
	vidro.cilindro(Vector3(0, 15.08, 0) * u, 0.72 * u, 0.76 * u, 1.4 * u,
		Color(1.0, 0.85, 0.58), 16, Basis.IDENTITY, false)
	var vidro_mat := StandardMaterial3D.new()
	vidro_mat.albedo_color = Color(1.0, 0.85, 0.58, 0.42)
	vidro_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro_mat.emission_enabled = true
	vidro_mat.emission = Color(1.0, 0.78, 0.45)
	vidro_mat.emission_energy_multiplier = 1.3
	vidro_mat.roughness = 0.25
	var lampada := Malha.new()
	lampada.esfera(Vector3(0, 15.08, 0) * u, 0.4 * u, Color(1.0, 0.92, 0.72),
		Vector3.ONE, 14, 10)
	var lampada_mat := StandardMaterial3D.new()
	lampada_mat.albedo_color = Color(1.0, 0.92, 0.72)
	lampada_mat.emission_enabled = true
	lampada_mat.emission = Color(1.0, 0.87, 0.6)
	lampada_mat.emission_energy_multiplier = 3.4

	raiz.add_child(preto.fechar("FarolPreto", material_vertice("generico", 0.5, 0.6)))
	raiz.add_child(branco.fechar("FarolBranco", material_vertice("generico", 0.58, 0.25)))
	raiz.add_child(concreto.fechar("FarolConcreto", material_vertice("concreto", 0.95)))
	var vidro_mi: MeshInstance3D = vidro.fechar("FarolVidro", vidro_mat, false)
	raiz.add_child(vidro_mi)
	raiz.add_child(lampada.fechar("FarolLampada", lampada_mat, false))

	if com_colisao:
		var corpo := StaticBody3D.new()
		corpo.name = "ColisaoFarol"
		raiz.add_child(corpo)
		# Tambor (acima da cabeça) + plinto; sob o tambor dá pra passar.
		var forma_tambor := CylinderShape3D.new()
		forma_tambor.radius = 2.62 * u
		forma_tambor.height = 3.6 * u
		var cs1 := CollisionShape3D.new()
		cs1.shape = forma_tambor
		cs1.position = Vector3(0, 4.9, 0) * u
		corpo.add_child(cs1)
		for i: int in 8:
			var forma_perna := BoxShape3D.new()
			forma_perna.size = Vector3(0.34, 3.2, 0.34) * u
			var cs2 := CollisionShape3D.new()
			cs2.shape = forma_perna
			cs2.position = (pes[i] as Vector3).lerp(topos_perna[i], 0.5)
			corpo.add_child(cs2)
	return {"raiz": raiz, "altura_lanterna": 15.08 * u,
		"lampada_mat": lampada_mat, "vidro_mat": vidro_mat}


# ============================================================ MODELO: CARRO
## Hatch popular brasileiro detalhado (perfil extrudado + cabine de vidro
## com pilares, rodas com calota/raios, para-choques, faróis, espelhos,
## maçanetas, placa). Queimado: paleta carbonizada, sem vidro, capô e
## porta abertos, roda faltando. Fundido por material: ~5 draws.
## Frente = +X, origem no chão. `com_colisao` p/ uso no mundo.
static func modelo_carro(cor: Color, queimado: bool = false,
		dano: float = 0.3, semente: int = 3,
		com_colisao: bool = false) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var lataria := Malha.new()
	var vidro := Malha.new()
	var pneu := Malha.new()
	var detalhe := Malha.new()
	var cor_lata: Color = Color(0.13, 0.11, 0.1) if queimado else cor
	var cor_escura: Color = cor_lata.darkened(0.45)
	# Carroceria: perfil lateral extrudado + saias laterais.
	lataria.extrude([
		Vector2(-2.02, 0.3), Vector2(-2.08, 0.58), Vector2(-1.96, 0.8),
		Vector2(-1.2, 0.87), Vector2(0.5, 0.9), Vector2(1.5, 0.87),
		Vector2(1.98, 0.74), Vector2(2.08, 0.5), Vector2(2.0, 0.3)],
		-0.84, 0.84, cor_lata)
	for lado: float in [-1.0, 1.0]:
		lataria.caixa(Vector3(0, 0.34, lado * 0.86), Vector3(3.1, 0.22, 0.06),
			cor_escura)
		# Friso lateral + maçanetas + espelho.
		detalhe.caixa(Vector3(0, 0.72, lado * 0.86), Vector3(2.9, 0.05, 0.04),
			Color(0.1, 0.1, 0.11) if not queimado else cor_escura)
		for mx: float in [-0.55, 0.45]:
			detalhe.caixa(Vector3(mx, 0.8, lado * 0.87), Vector3(0.22, 0.045, 0.04),
				Color(0.55, 0.56, 0.58) if not queimado else cor_escura)
		if not queimado or lado < 0.0:
			detalhe.viga(Vector3(0.78, 0.95, lado * 0.84),
				Vector3(0.82, 1.02, lado * 1.0), 0.03, cor_escura, 5)
			lataria.caixa(Vector3(0.82, 1.04, lado * 1.02), Vector3(0.1, 0.16, 0.2),
				cor_lata)
	# Cabine: vidro extrudado, teto e pilares na cor da lataria.
	if not queimado:
		vidro.extrude([
			Vector2(-1.08, 0.87), Vector2(-0.74, 1.3), Vector2(-0.28, 1.4),
			Vector2(0.58, 1.4), Vector2(1.0, 0.9)], -0.76, 0.76,
			Color(0.16, 0.24, 0.3))
	lataria.caixa(Vector3(0.14, 1.43, 0), Vector3(1.05, 0.07, 1.52), cor_lata,
		Basis(Vector3.BACK, deg_to_rad(-1.5)))
	for lado2: float in [-1.0, 1.0]:
		lataria.viga(Vector3(0.98, 0.9, lado2 * 0.76),
			Vector3(0.6, 1.42, lado2 * 0.74), 0.055, cor_lata, 5)
		lataria.viga(Vector3(-1.06, 0.87, lado2 * 0.76),
			Vector3(-0.72, 1.36, lado2 * 0.74), 0.07, cor_lata, 5)
		lataria.caixa(Vector3(-0.05, 1.15, lado2 * 0.77), Vector3(0.09, 0.55, 0.05),
			cor_escura)
	# Para-choques, grade, faróis, lanternas, placa, escapamento.
	detalhe.caixa(Vector3(2.06, 0.42, 0), Vector3(0.22, 0.3, 1.72), cor_escura)
	detalhe.caixa(Vector3(-2.06, 0.44, 0), Vector3(0.22, 0.32, 1.72), cor_escura)
	detalhe.caixa(Vector3(2.1, 0.66, 0), Vector3(0.08, 0.16, 0.9),
		Color(0.08, 0.08, 0.09))
	var cor_farol: Color = Color(0.2, 0.18, 0.14) if queimado else Color(0.92, 0.9, 0.78)
	var cor_lanterna: Color = Color(0.16, 0.08, 0.07) if queimado else Color(0.62, 0.12, 0.1)
	for lado3: float in [-1.0, 1.0]:
		detalhe.caixa(Vector3(2.08, 0.68, lado3 * 0.62), Vector3(0.1, 0.17, 0.42),
			cor_farol, Basis(Vector3.UP, lado3 * 0.12))
		detalhe.caixa(Vector3(-2.1, 0.7, lado3 * 0.62), Vector3(0.08, 0.18, 0.44),
			cor_lanterna)
	detalhe.caixa(Vector3(2.18, 0.4, 0), Vector3(0.04, 0.16, 0.52),
		Color(0.85, 0.86, 0.84) if not queimado else cor_escura)
	detalhe.viga(Vector3(-2.05, 0.22, 0.55), Vector3(-2.3, 0.2, 0.55), 0.045,
		Color(0.5, 0.5, 0.52) if not queimado else cor_escura, 7)
	if not queimado:
		detalhe.viga(Vector3(-0.95, 1.32, 0.5), Vector3(-1.05, 1.95, 0.55), 0.012,
			Color(0.3, 0.3, 0.32), 4)
		# Limpadores no para-brisa.
		for lado4: float in [-0.35, 0.35]:
			detalhe.viga(Vector3(0.96, 0.94, lado4), Vector3(0.82, 1.18, lado4 + 0.22),
				0.018, Color(0.08, 0.08, 0.09), 4)
	# Rodas: pneu + calota + raios; caixa de roda escura atrás.
	var base_roda := Basis(Vector3.RIGHT, PI * 0.5)
	for rx: float in [-1.32, 1.32]:
		for lado5: float in [-1.0, 1.0]:
			detalhe.cilindro(Vector3(rx, 0.36, lado5 * 0.8), 0.44, 0.44, 0.1,
				Color(0.05, 0.05, 0.055), 16, base_roda)
			if queimado and rx > 0.0 and lado5 > 0.0:
				continue  # roda arrancada
			pneu.cilindro(Vector3(rx, 0.34, lado5 * 0.82), 0.34, 0.34, 0.24,
				Color(0.06, 0.06, 0.065), 18, base_roda)
			detalhe.cilindro(Vector3(rx, 0.34, lado5 * 0.95), 0.2, 0.2, 0.04,
				Color(0.62, 0.63, 0.65) if not queimado else Color(0.3, 0.24, 0.2),
				14, base_roda)
			for raio_i: int in 5:
				var ang_r: float = TAU * float(raio_i) / 5.0 + rng.randf() * 0.4
				detalhe.caixa(Vector3(rx + cos(ang_r) * 0.11, 0.34 + sin(ang_r) * 0.11,
					lado5 * 0.97), Vector3(0.2, 0.055, 0.03),
					Color(0.2, 0.2, 0.22), Basis(Vector3.BACK, ang_r))
	if queimado:
		# Capô aberto torto + porta escancarada + ferrugem no teto.
		lataria.caixa(Vector3(1.62, 1.12, 0), Vector3(1.15, 0.06, 1.55),
			cor_lata.lightened(0.12), Basis(Vector3.BACK, deg_to_rad(38.0)))
		lataria.caixa(Vector3(0.15, 0.68, 1.28), Vector3(1.05, 0.85, 0.06),
			cor_lata, Basis(Vector3.UP, deg_to_rad(-55.0)))
		lataria.caixa(Vector3(0.1, 1.48, 0), Vector3(0.9, 0.04, 1.2),
			Color(0.4, 0.24, 0.15), Basis(Vector3.BACK, deg_to_rad(3.0)))
	elif dano > 0.45:
		# Amassado: para-lama e porta em tom mais escuro, farol quebrado.
		lataria.caixa(Vector3(1.55, 0.62, 0.86), Vector3(0.8, 0.45, 0.05),
			cor_lata.darkened(0.3), Basis(Vector3.UP, 0.06))
	var raiz := Node3D.new()
	raiz.name = "CarroModelo"
	raiz.set_meta("rotulo", "CarroModelo")
	raiz.set_meta("otim_isento", true)
	raiz.add_child(lataria.fechar("CarroLataria",
		material_vertice("generico", 0.34, 0.6)))
	if not queimado:
		var vidro_mat := StandardMaterial3D.new()
		vidro_mat.albedo_color = Color(0.16, 0.24, 0.3)
		vidro_mat.metallic = 0.7
		vidro_mat.roughness = 0.18
		raiz.add_child(vidro.fechar("CarroVidro", vidro_mat))
	raiz.add_child(pneu.fechar("CarroPneus", material_vertice("generico", 0.96)))
	raiz.add_child(detalhe.fechar("CarroDetalhe",
		material_vertice("generico", 0.55, 0.35)))
	if com_colisao:
		var corpo := StaticBody3D.new()
		corpo.name = "ColisaoCarro"
		var forma := BoxShape3D.new()
		forma.size = Vector3(4.2, 1.1, 1.85)
		var cs := CollisionShape3D.new()
		cs.shape = forma
		cs.position = Vector3(0, 0.62, 0)
		corpo.add_child(cs)
		raiz.add_child(corpo)
	return raiz


# ============================================================ MODELO: ÁRVORE
## Árvore profissional: tronco afunilado com galhos recursivos fundidos
## + copa de cards de folhas (alpha-scissor, vento no shader) em vez de
## esferas. Tipos: "copa" (mangueira/amendoeira), "flamboyant" (guarda-
## sol com flores), "coqueiro" (palmas em tiras curvadas), "morta".
## Retorna {raiz, copa} — copa é o nó que balança no vento do chamador.
static func modelo_arvore(tipo: String, semente: int = 11,
		viva: bool = true, escala: float = 1.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var raiz := Node3D.new()
	raiz.name = "ArvoreModelo"
	raiz.set_meta("rotulo", "ArvoreModelo")
	raiz.set_meta("otim_isento", true)
	raiz.scale = Vector3.ONE * escala
	var tronco := Malha.new()
	var cor_tronco: Color = Color(0.34, 0.25, 0.17) if viva else Color(0.14, 0.12, 0.1)
	var copa := Node3D.new()
	copa.name = "CopaModelo"
	copa.set_meta("rotulo", "Copa")
	raiz.add_child(copa)

	if tipo == "coqueiro":
		var curva: float = rng.randf_range(-1.1, 1.1)
		var p := Vector3.ZERO
		for i: int in 6:
			var t: float = float(i) / 5.0
			var q := Vector3(curva * t * t, 1.35 * float(i + 1), 0)
			tronco.viga(p, q, lerpf(0.19, 0.11, t), cor_tronco, 8)
			# anéis do estipe
			tronco.viga(q - Vector3(0, 0.06, 0), q + Vector3(0, 0.06, 0),
				lerpf(0.2, 0.12, t), cor_tronco.darkened(0.18), 8)
			p = q
		copa.position = p
		var palmas := Malha.new()
		var cor_palma: Color = Color(0.24, 0.46, 0.18) if viva else Color(0.42, 0.33, 0.19)
		var n_palmas: int = 11 if viva else 6
		for k: int in n_palmas:
			var ang: float = TAU * float(k) / float(n_palmas) + rng.randf() * 0.4
			var dir := Vector3(cos(ang), 0, sin(ang))
			var lado := Vector3(-sin(ang), 0, cos(ang))
			var queda: float = 0.55 if viva else 1.5
			var pontos: Array = []
			for seg: int in 5:
				var t2: float = float(seg) / 4.0
				pontos.append(dir * (t2 * 2.9) + Vector3(0,
					(0.75 * sin(t2 * PI * 0.62) - queda * t2 * t2) + 0.25, 0))
			for seg2: int in 4:
				var larg: float = lerpf(0.34, 0.07, float(seg2) / 3.0)
				var c: Color = cor_palma.darkened(rng.randf() * 0.25)
				palmas.quad(pontos[seg2] - lado * larg, pontos[seg2] + lado * larg,
					pontos[seg2 + 1] + lado * larg * 0.7,
					pontos[seg2 + 1] - lado * larg * 0.7, c)
				# nervura central
				palmas.viga(pontos[seg2], pontos[seg2 + 1], 0.022,
					cor_palma.darkened(0.3), 4)
		if viva:
			for k2: int in 4:
				tronco.esfera(p + Vector3(rng.randf_range(-0.3, 0.3), -0.32,
					rng.randf_range(-0.3, 0.3)), 0.14, Color(0.38, 0.44, 0.2),
					Vector3.ONE, 8, 6)
		var palmas_mi: MeshInstance3D = palmas.fechar("Palmas",
			material_vertice("folhagem", 0.95))
		copa.add_child(palmas_mi)
		raiz.add_child(tronco.fechar("TroncoModelo",
			material_vertice("tronco", 0.97)))
		return {"raiz": raiz, "copa": copa}

	# Tronco + galhos recursivos (2 níveis) terminando nos centros de copa.
	var altura_tronco: float = 3.1 if tipo != "flamboyant" else 2.6
	var inclinacao := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
	var topo_tronco := Vector3(inclinacao.x, altura_tronco, inclinacao.z)
	tronco.viga(Vector3(0, -0.1, 0), topo_tronco * 0.55, 0.34, cor_tronco, 9, 0.24)
	tronco.viga(topo_tronco * 0.55, topo_tronco, 0.24, cor_tronco, 8, 0.15)
	# Raízes tabulares na base.
	for k: int in 5:
		var ang_r: float = TAU * float(k) / 5.0 + rng.randf() * 0.5
		tronco.viga(Vector3(cos(ang_r) * 0.65, -0.05, sin(ang_r) * 0.65),
			Vector3(cos(ang_r) * 0.14, 0.75, sin(ang_r) * 0.14), 0.09,
			cor_tronco.darkened(0.12), 5, 0.05)
	var centros: Array = []
	var n_galhos: int = 6
	for g: int in n_galhos:
		var ang_g: float = TAU * float(g) / float(n_galhos) + rng.randf_range(-0.4, 0.4)
		var alcance: float = rng.randf_range(1.5, 2.5) * (1.35 if tipo == "flamboyant" else 1.0)
		var fim := topo_tronco + Vector3(cos(ang_g) * alcance,
			rng.randf_range(0.7, 1.6) * (0.45 if tipo == "flamboyant" else 1.0),
			sin(ang_g) * alcance)
		var meio: Vector3 = topo_tronco.lerp(fim, 0.5) + Vector3(0, 0.35, 0)
		tronco.viga(topo_tronco, meio, 0.13, cor_tronco, 7, 0.09)
		tronco.viga(meio, fim, 0.09, cor_tronco, 6, 0.045)
		centros.append(fim)
		for sub: int in 2:
			var ang_s: float = ang_g + rng.randf_range(-0.9, 0.9)
			var fim2: Vector3 = fim + Vector3(cos(ang_s) * rng.randf_range(0.7, 1.3),
				rng.randf_range(0.25, 0.85), sin(ang_s) * rng.randf_range(0.7, 1.3))
			tronco.viga(fim, fim2, 0.045, cor_tronco, 5, 0.02)
			centros.append(fim2)
	centros.append(topo_tronco + Vector3(0, 1.7, 0))
	raiz.add_child(tronco.fechar("TroncoModelo", material_vertice("tronco", 0.97)))

	if viva and tipo != "morta":
		copa.position = topo_tronco + Vector3(0, 0.9, 0)
		var folhas := Malha.new()
		var base_verde := Color(0.82, 1.0, 0.78)
		if tipo == "flamboyant":
			base_verde = Color(0.85, 1.0, 0.8)
		for centro_v: Vector3 in centros:
			var local: Vector3 = centro_v - copa.position
			var n_cards: int = 16
			for card: int in n_cards:
				var desloc := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.7),
					rng.randf_range(-1, 1)) * rng.randf_range(0.3, 0.85)
				var pos_card: Vector3 = local + desloc
				var tam: float = rng.randf_range(0.95, 1.55)
				var base_card := Basis.from_euler(Vector3(
					rng.randf_range(-0.9, 0.9), rng.randf() * TAU,
					rng.randf_range(-0.9, 0.9)))
				var cor_card: Color = base_verde.lerp(Color(1.05, 1.02, 0.72),
					rng.randf() * 0.55)
				if tipo == "flamboyant" and rng.randf() < 0.34:
					cor_card = Color(1.15, 0.42, 0.26).lerp(Color(1.2, 0.62, 0.3),
						rng.randf())
				var hx: Vector3 = base_card.x * tam * 0.5
				var hy: Vector3 = base_card.y * tam * 0.42
				var n_card: Vector3 = base_card.z
				folhas.tri_uv(pos_card - hx - hy, pos_card + hx - hy,
					pos_card + hx + hy, cor_card,
					Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), n_card)
				folhas.tri_uv(pos_card - hx - hy, pos_card + hx + hy,
					pos_card - hx + hy, cor_card,
					Vector2(0, 1), Vector2(1, 0), Vector2(0, 0), n_card)
		var folhas_mi: MeshInstance3D = folhas.fechar("CopaFolhas",
			Visual.material_folhas(2.4, 0.04))
		folhas_mi.set_meta("rotulo", "Copa")
		copa.add_child(folhas_mi)
	return {"raiz": raiz, "copa": copa}
