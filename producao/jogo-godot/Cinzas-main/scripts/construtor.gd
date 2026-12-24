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
## Tetos dos caches estáticos (Frente AO): cache quente entre cenas é
## feature (menu→gameplay sem remontar primitiva), mas sem teto um
## vazamento de chaves novas seguraria recurso pra sempre. Tetos ~2x
## o uso medido no gameplay (malhas 487, formas 146, materiais 531);
## cheio = não guarda o novo (quem pediu usa e solta), nunca despeja
## o que a cena atual pode estar compartilhando.
const TETO_CACHE_MALHAS: int = 1024
const TETO_CACHE_FORMAS: int = 384
const TETO_CACHE_MATERIAIS: int = 1280
const TETO_CACHE_TEXTURAS: int = 64
const TETO_CACHE_ASSINATURA: int = 1024
const TETO_CACHE_CC0_MATERIAIS: int = 256


static func _guardar(cache: Dictionary, chave: Variant, valor: Variant,
		teto: int) -> void:
	if cache.size() < teto:
		cache[chave] = valor
const _TIPOS_TRIPLANAR: Array[String] = ["asfalto", "concreto", "calcada", "reboco", "terra", "pedra", "telha", "ciclovia", "pedra_portuguesa", "meio_fio"]
const _TIPOS_PARALLAX: Array[String] = ["ceramica", "calcada", "concreto", "pedra_portuguesa"]


static func _malha_caixa(tamanho: Vector3) -> BoxMesh:
	var chave: String = "box|%.4f,%.4f,%.4f" % [tamanho.x, tamanho.y, tamanho.z]
	if _cache_malhas.has(chave):
		return _cache_malhas[chave] as BoxMesh
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	_guardar(_cache_malhas, chave, mesh, TETO_CACHE_MALHAS)
	return mesh


static func _forma_caixa(tamanho: Vector3) -> BoxShape3D:
	var chave: String = "box|%.4f,%.4f,%.4f" % [tamanho.x, tamanho.y, tamanho.z]
	if _cache_formas.has(chave):
		return _cache_formas[chave] as BoxShape3D
	var forma := BoxShape3D.new()
	forma.size = tamanho
	_guardar(_cache_formas, chave, forma, TETO_CACHE_FORMAS)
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
	_guardar(_cache_malhas, chave, mesh, TETO_CACHE_MALHAS)
	return mesh


static func _forma_cilindro(raio: float, altura: float) -> CylinderShape3D:
	var chave: String = "cil|%.4f,%.4f" % [raio, altura]
	if _cache_formas.has(chave):
		return _cache_formas[chave] as CylinderShape3D
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = altura
	_guardar(_cache_formas, chave, forma, TETO_CACHE_FORMAS)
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
	_guardar(_cache_malhas, chave, mesh, TETO_CACHE_MALHAS)
	return mesh


static func _forma_esfera(raio: float) -> SphereShape3D:
	var chave: String = "esf|%.4f" % raio
	if _cache_formas.has(chave):
		return _cache_formas[chave] as SphereShape3D
	var forma := SphereShape3D.new()
	forma.radius = raio
	_guardar(_cache_formas, chave, forma, TETO_CACHE_FORMAS)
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
	_guardar(_cache_malhas, chave, mesh, TETO_CACHE_MALHAS)
	return mesh


## Quantos recursos primitivos o cache segura (relatório/medição).
static func cache_primitivas() -> Dictionary:
	return {"malhas": _cache_malhas.size(), "formas": _cache_formas.size(),
		"materiais": _cache_materiais.size(),
		"texturas": _cache_texturas.size(),
		"assinatura_fusao": _cache_assinatura_fusao.size(),
		"tetos": {"malhas": TETO_CACHE_MALHAS, "formas": TETO_CACHE_FORMAS,
			"materiais": TETO_CACHE_MATERIAIS,
			"texturas": TETO_CACHE_TEXTURAS,
			"assinatura_fusao": TETO_CACHE_ASSINATURA}}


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
	_guardar(_cache_texturas, chave, tex, TETO_CACHE_TEXTURAS)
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
	_guardar(_cache_materiais, chave, m, TETO_CACHE_MATERIAIS)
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
	# Faixa por tamanho do letreiro (Frente W): placa de rua (fonte
	# <=92, texto ~0,37m) é ilegível além de ~48m — o fundo físico
	# continua desenhando (faixa própria do _aplicar_lod); letreiro
	# grande (mercado/UNIT) segue visível de longe, é marco do bairro.
	rotulo.visibility_range_end = 90.0 if tamanho_fonte >= 140 \
		else (64.0 if tamanho_fonte >= 110 else 48.0)
	rotulo.visibility_range_end_margin = 6.0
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
	"farol": "Farol da Farolândia",
	"ponto_onibus": "ÔNIBUS",
	"perigo_canal_5": "Canal 5 · perigo",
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
	## Tangentes (xyz + sinal w) só quando absorver() traz de malha que
	## tinha (primitiva com normal map); fechar() omite se vazia.
	var tangentes := PackedFloat32Array()
	var caixa_min := Vector3(1e9, 1e9, 1e9)
	var caixa_max := Vector3(-1e9, -1e9, -1e9)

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
		# Fileiras de telha ceramica aparente: ripas seguindo as 4 aguas
		# (a referencia do usuario e telha de barro visivel, nao chapa
		# lisa) — geometria fundida, tom alternado por fileira.
		var fileiras: int = clampi(int(altura / 0.17), 4, 10)
		for f: int in range(1, fileiras):
			var t: float = float(f) / float(fileiras)
			var cor_f: Color = cor.darkened(0.12) if f % 2 == 0 \
				else cor.lightened(0.06)
			var sobe := Vector3(0, 0.02, 0)
			viga(eave[3].lerp(cume_e, t) + sobe,
				eave[2].lerp(cume_d, t) + sobe, 0.034, cor_f, 5)
			viga(eave[0].lerp(cume_e, t) + sobe,
				eave[1].lerp(cume_d, t) + sobe, 0.034, cor_f, 5)
			viga(eave[0].lerp(cume_e, t) + sobe,
				eave[3].lerp(cume_e, t) + sobe, 0.034, cor_f, 5)
			viga(eave[1].lerp(cume_d, t) + sobe,
				eave[2].lerp(cume_d, t) + sobe, 0.034, cor_f, 5)
		# cumeeira e espigoes (telha de acabamento, canos achatados)
		if meia_cumeeira > 0.05:
			viga(cume_e, cume_d, 0.13, cor_cumeeira, 7)
		for i: int in 4:
			var topo: Vector3 = cume_e if i in [0, 3] else cume_d
			viga(eave[i] + Vector3(0, 0.02, 0), topo, 0.1, cor_cumeeira, 6)

	## Quad com cor por vertice (fuligem que desbota, desgaste, sombra
	## assada na fachada) sem precisar de textura/decal transparente.
	func quad_gradiente(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
			ca: Color, cb: Color, cc: Color, cd: Color) -> void:
		var n: Vector3 = (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		# mesma ordem horaria do tri(): a,c,b e a,d,c
		for item: Array in [[a, ca], [c, cc], [b, cb], [a, ca], [d, cd], [c, cc]]:
			var ponto: Vector3 = item[0]
			verts.append(ponto)
			normais.append(n)
			cores.append(item[1])
			uvs.append(_uv(ponto, n))

	## Telhado ceramico de duas aguas (cumeeira em X) com fileiras de
	## telha aparente; oitao (empena) vai pra malha de parede se dada.
	func telhado_duas_aguas(centro: Vector3, largura: float,
			profundidade: float, altura: float, cor: Color,
			cor_cumeeira: Color, beiral: float = 0.5,
			malha_oitao: Malha = null, cor_oitao: Color = Color.WHITE) -> void:
		var lx: float = largura * 0.5 + beiral
		var lz: float = profundidade * 0.5 + beiral
		var eave: Array = [
			centro + Vector3(-lx, 0, -lz), centro + Vector3(lx, 0, -lz),
			centro + Vector3(lx, 0, lz), centro + Vector3(-lx, 0, lz)]
		var cume_e: Vector3 = centro + Vector3(-lx, altura, 0)
		var cume_d: Vector3 = centro + Vector3(lx, altura, 0)
		quad(eave[3], eave[2], cume_d, cume_e, cor)
		quad(eave[1], eave[0], cume_e, cume_d, cor)
		var destino_oitao: Malha = malha_oitao if malha_oitao != null else self
		var cor_o: Color = cor_oitao if malha_oitao != null else cor.darkened(0.15)
		var bx: float = largura * 0.5
		destino_oitao.tri(centro + Vector3(-bx, 0, -profundidade * 0.5),
			centro + Vector3(-bx, 0, profundidade * 0.5),
			centro + Vector3(-bx, altura, 0), cor_o)
		destino_oitao.tri(centro + Vector3(bx, 0, profundidade * 0.5),
			centro + Vector3(bx, 0, -profundidade * 0.5),
			centro + Vector3(bx, altura, 0), cor_o)
		for i: int in 4:
			var a: Vector3 = eave[i]
			var b: Vector3 = eave[(i + 1) % 4]
			quad(a, b, b + Vector3(0, -0.15, 0), a + Vector3(0, -0.15, 0),
				cor_cumeeira.darkened(0.25))
		quad(eave[0] + Vector3(0, -0.15, 0), eave[1] + Vector3(0, -0.15, 0),
			eave[2] + Vector3(0, -0.15, 0), eave[3] + Vector3(0, -0.15, 0),
			Color(0.82, 0.8, 0.74))
		var fileiras: int = clampi(int(altura / 0.17), 4, 10)
		for f: int in range(1, fileiras):
			var t: float = float(f) / float(fileiras)
			var cor_f: Color = cor.darkened(0.12) if f % 2 == 0 \
				else cor.lightened(0.06)
			var sobe := Vector3(0, 0.02, 0)
			viga(eave[3].lerp(cume_e, t) + sobe,
				eave[2].lerp(cume_d, t) + sobe, 0.034, cor_f, 5)
			viga(eave[0].lerp(cume_e, t) + sobe,
				eave[1].lerp(cume_d, t) + sobe, 0.034, cor_f, 5)
		viga(cume_e, cume_d, 0.13, cor_cumeeira, 7)

	## Caixa com chanfro nas 12 arestas (móvel/almofada/bancada sem
	## quina viva de bloco): faces recuadas + faixas de chanfro.
	## `chanfro` em metros, limitado a 40% da menor dimensão.
	func caixa_chanfrada(centro: Vector3, tamanho: Vector3,
			cor: Color, chanfro: float = 0.03,
			base: Basis = Basis.IDENTITY) -> void:
		var h: Vector3 = tamanho * 0.5
		var c: float = clampf(chanfro, 0.004,
			minf(h.x, minf(h.y, h.z)) * 0.8)
		# Núcleo menor + casca: 6 faces recuadas ligadas por chanfros
		# aproximados com vigas de seção quadrada nas arestas.
		caixa(centro, tamanho - Vector3.ONE * c * 1.2, cor, base)
		var eixos: Array = [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		for eixo_i: int in 3:
			var eixo: Vector3 = eixos[eixo_i]
			var outros: Array = [0, 1, 2]
			outros.erase(eixo_i)
			for s1: float in [-1.0, 1.0]:
				for s2: float in [-1.0, 1.0]:
					var desloc := Vector3.ZERO
					desloc[outros[0]] = s1 * (h[outros[0]] - c * 0.6)
					desloc[outros[1]] = s2 * (h[outros[1]] - c * 0.6)
					var meio: Vector3 = centro + base * desloc
					var dir_eixo: Vector3 = base * eixo
					viga(meio - dir_eixo * (h[eixo_i] - c * 0.6),
						meio + dir_eixo * (h[eixo_i] - c * 0.6),
						c * 0.72, cor, 4)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					esfera(centro + base * Vector3(
						sx * (h.x - c * 0.6), sy * (h.y - c * 0.6),
						sz * (h.z - c * 0.6)), c * 0.72, cor,
						Vector3.ONE, 6, 4)

	## Tubo curvo por pontos de controle (torneira, cabo, fio,
	## mangueira, alça): Catmull-Rom amostrado + vigas curtas.
	func tubo_curvo(pontos: Array, raio: float, cor: Color,
			lados: int = 7, amostras: int = 14) -> void:
		if pontos.size() < 2:
			return
		var pts: Array = []
		pts.append(pontos[0])
		pts.append_array(pontos)
		pts.append(pontos[pontos.size() - 1])
		var anterior: Vector3 = pontos[0]
		for seg: int in pts.size() - 3:
			var p0: Vector3 = pts[seg]
			var p1: Vector3 = pts[seg + 1]
			var p2: Vector3 = pts[seg + 2]
			var p3: Vector3 = pts[seg + 3]
			var passos: int = maxi(2, amostras / maxi(1, pontos.size() - 1))
			for i: int in range(1, passos + 1):
				var t: float = float(i) / float(passos)
				var t2: float = t * t
				var t3: float = t2 * t
				var p: Vector3 = 0.5 * ((2.0 * p1)
					+ (-p0 + p2) * t
					+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
				viga(anterior, p, raio, cor, lados)
				anterior = p

	## Cortina pregueada de verdade: folha ondulada (seno nas
	## pregas, amplitude crescendo pra barra) com sombreado por
	## prega na cor do vértice. Local: largura em X, altura em Y,
	## ondulação em Z; `base` gira o conjunto. Dupla face pelo
	## material (tecido.material_casa usa cull_disabled).
	func cortina(centro: Vector3, largura: float, altura: float,
			cor: Color, base: Basis = Basis.IDENTITY,
			pregas: int = 9) -> void:
		var colunas: int = maxi(12, pregas * 3)
		var linhas: int = 4
		for li: int in linhas:
			var v0: float = float(li) / float(linhas)
			var v1: float = float(li + 1) / float(linhas)
			for co: int in colunas:
				var u0: float = float(co) / float(colunas)
				var u1: float = float(co + 1) / float(colunas)
				var quad_pts: Array = []
				for par: Array in [[u0, v0], [u1, v0], [u1, v1],
						[u0, v1]]:
					var u: float = par[0]
					var v: float = par[1]
					var onda: float = sin(u * TAU * float(pregas)) \
						* 0.035 * (0.55 + 0.45 * v)
					var local := Vector3((u - 0.5) * largura,
						(0.5 - v) * altura, onda)
					quad_pts.append(centro + base * local)
				var luz_prega: float = 0.82 + 0.18 * cos(
					(u0 + u1) * 0.5 * TAU * float(pregas))
				quad(quad_pts[0], quad_pts[1], quad_pts[2],
					quad_pts[3], cor * luz_prega)

	## Folha de planta: tira afunilada que curva pra baixo
	## (costela-de-adão/horta/trepadeira sem textura alfa).
	func folha_planta(origem: Vector3, direcao: Vector3,
			comprimento: float, largura: float, cor: Color,
			queda: float = 0.35) -> void:
		var dir: Vector3 = direcao.normalized()
		var lado: Vector3 = dir.cross(Vector3.UP)
		if lado.length() < 0.05:
			lado = Vector3.RIGHT
		lado = lado.normalized()
		var passos: int = 5
		var anterior_e: Vector3 = origem
		var anterior_d: Vector3 = origem
		for i: int in range(1, passos + 1):
			var t: float = float(i) / float(passos)
			var centro_f: Vector3 = origem + dir * comprimento * t \
				+ Vector3(0, -queda * comprimento * t * t, 0)
			var meia: float = largura * 0.5 * sin(PI * clampf(
				0.12 + t * 0.88, 0.0, 1.0))
			var pe: Vector3 = centro_f - lado * meia
			var pd: Vector3 = centro_f + lado * meia
			quad(anterior_e, anterior_d, pd, pe,
				cor.darkened(0.12 * t))
			quad(anterior_d, anterior_e, pe, pd,
				cor.darkened(0.2 + 0.1 * t))
			anterior_e = pe
			anterior_d = pd

	## Livro fechado: capa com lombada e faixas, miolo de páginas
	## claro recuado. Local: largura X, altura Y, espessura Z.
	func livro(centro: Vector3, tamanho: Vector3, cor_capa: Color,
			base: Basis = Basis.IDENTITY) -> void:
		caixa(centro, tamanho, cor_capa, base)
		caixa(centro + base * Vector3(tamanho.x * 0.06, 0,
			tamanho.z * 0.18), Vector3(tamanho.x * 0.88,
			tamanho.y * 0.94, tamanho.z * 0.72),
			Color(0.92, 0.89, 0.82), base)
		for faixa_y: float in [-0.32, 0.32]:
			caixa(centro + base * Vector3(-tamanho.x * 0.5 - 0.002,
				tamanho.y * faixa_y, 0),
				Vector3(0.006, tamanho.y * 0.07, tamanho.z * 0.9),
				cor_capa.lightened(0.35), base)

	## Garrafa/frasco por revolução (vinho, azeite, shampoo sem
	## marca): corpo, ombro, gargalo e tampa opcional.
	func garrafa(centro: Vector3, altura: float, raio: float,
			cor: Color, cor_tampa: Color = Color(0.25, 0.25, 0.27),
			lados: int = 14) -> void:
		var perfil: Array = [
			Vector2(0.001, 0.0), Vector2(raio * 0.92, 0.0),
			Vector2(raio, altura * 0.06),
			Vector2(raio, altura * 0.58),
			Vector2(raio * 0.82, altura * 0.74),
			Vector2(raio * 0.36, altura * 0.86),
			Vector2(raio * 0.34, altura * 0.97),
			Vector2(raio * 0.4, altura)]
		lathe(perfil, cor, lados, centro)
		cilindro(centro + Vector3(0, altura * 1.01, 0),
			raio * 0.42, raio * 0.42, altura * 0.05, cor_tampa, lados)

	## Grade/gradil: montantes + travessas (sacada, janela, portão
	## pequeno). Local: largura X, altura Y, plano Z=0.
	func grade(centro: Vector3, largura: float, altura: float,
			cor: Color, base: Basis = Basis.IDENTITY,
			espacamento: float = 0.13) -> void:
		var n: int = maxi(2, int(largura / espacamento))
		for i: int in n + 1:
			var x: float = -largura * 0.5 + largura * float(i) / float(n)
			viga(centro + base * Vector3(x, -altura * 0.5, 0),
				centro + base * Vector3(x, altura * 0.5, 0),
				0.011, cor, 5)
		for fy: float in [-0.5, 0.0, 0.5]:
			viga(centro + base * Vector3(-largura * 0.5,
				altura * fy, 0),
				centro + base * Vector3(largura * 0.5,
				altura * fy, 0), 0.014, cor, 5)

	func tris() -> int:
		return verts.size() / 3

	## Absorve a superfície de outra malha já transformada (fusão
	## geométrica por zona, Frente W): vértices/normais/tangentes pelo
	## transform, cor de vértice multiplicada por `cor_mult` (albedo/
	## tint do material original — o material fundido vai branco com
	## vertex_color, então o resultado é o mesmo produto). Índice é
	## expandido; cor/UV/tangente ausentes viram branco/zero/padrão
	## (o que o renderer já assumia pra essa peça). `com_tangente`
	## deve ser uniforme no grupo fundido (chave do chamador).
	func absorver(arrays: Array, transform: Transform3D,
			cor_mult: Color, com_tangente: bool,
			uv_mult: Vector2 = Vector2.ONE,
			uv_add: Vector2 = Vector2.ZERO) -> void:
		var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if posicoes == null or posicoes.is_empty():
			return
		# Sem tipo: atributo ausente vem null e Packed* tipado recusa.
		var normais_orig: Variant = arrays[Mesh.ARRAY_NORMAL]
		var cores_orig: Variant = arrays[Mesh.ARRAY_COLOR]
		var uvs_orig: Variant = arrays[Mesh.ARRAY_TEX_UV]
		var tang_orig: Variant = arrays[Mesh.ARRAY_TANGENT]
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		var base_normal: Basis = transform.basis.inverse().transposed()
		var com_indices: bool = indices != null and not indices.is_empty()
		var total: int = indices.size() if com_indices else posicoes.size()
		# Pré-dimensiona e escreve por índice (Frente AO): absorver é o
		# laço quente da fusão do mundo (centenas de milhares de
		# vértices no build); append por vértice + checagem de atributo
		# a cada volta custava o dobro. Saída idêntica, ordem idêntica.
		var base_v: int = verts.size()
		verts.resize(base_v + total)
		normais.resize(base_v + total)
		cores.resize(base_v + total)
		uvs.resize(base_v + total)
		var base_t: int = tangentes.size()
		if com_tangente:
			tangentes.resize(base_t + total * 4)
		var n_normais: int = normais_orig.size() if normais_orig != null else 0
		var n_cores: int = cores_orig.size() if cores_orig != null else 0
		var n_uvs: int = uvs_orig.size() if uvs_orig != null else 0
		var n_tang: int = tang_orig.size() if tang_orig != null else 0
		var cmin: Vector3 = caixa_min
		var cmax: Vector3 = caixa_max
		for k: int in total:
			var i: int = indices[k] if com_indices else k
			var p: Vector3 = transform * posicoes[i]
			verts[base_v + k] = p
			cmin = cmin.min(p)
			cmax = cmax.max(p)
			normais[base_v + k] = (base_normal * normais_orig[i]) \
				.normalized() if i < n_normais else Vector3.UP
			var c: Color = cores_orig[i] if i < n_cores else Color.WHITE
			cores[base_v + k] = Color(c.r * cor_mult.r, c.g * cor_mult.g,
				c.b * cor_mult.b, c.a * cor_mult.a)
			# uv1_scale/offset do material assados no UV: peças com
			# escala de textura diferente fundem sem mudar o desenho.
			uvs[base_v + k] = (uvs_orig[i] if i < n_uvs \
				else Vector2.ZERO) * uv_mult + uv_add
			if com_tangente:
				var o: int = base_t + k * 4
				if i * 4 + 3 < n_tang:
					var t: Vector3 = (transform.basis * Vector3(
						tang_orig[i * 4], tang_orig[i * 4 + 1],
						tang_orig[i * 4 + 2])).normalized()
					tangentes[o] = t.x
					tangentes[o + 1] = t.y
					tangentes[o + 2] = t.z
					tangentes[o + 3] = tang_orig[i * 4 + 3]
				else:
					tangentes[o] = 1.0
					tangentes[o + 1] = 0.0
					tangentes[o + 2] = 0.0
					tangentes[o + 3] = 1.0
		caixa_min = cmin
		caixa_max = cmax

	func fechar(nome: String, material: Material,
			sombra: bool = true) -> MeshInstance3D:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normais
		arr[Mesh.ARRAY_COLOR] = cores
		arr[Mesh.ARRAY_TEX_UV] = uvs
		if tangentes.size() == verts.size() * 4 and not tangentes.is_empty():
			arr[Mesh.ARRAY_TANGENT] = tangentes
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
	_guardar(_cache_materiais, chave, m, TETO_CACHE_MATERIAIS)
	return m


## Assinatura de fusão geométrica (Frente W): {} = material não funde.
## Retorna {chave, material, cor}: peças cuja chave bate podem virar
## uma malha só, com `cor` (albedo/tint original) assada na cor de
## vértice e `material` duplicado branco + vertex_color — produto
## idêntico, UV/normal/tangente preservados peça a peça.
## StandardMaterial3D: chave = todas as propriedades armazenadas
## menos albedo_color/vertex_color (textura por identidade), então
## só funde quem difere no máximo na cor. Fora: emissão (lâmpada/TV
## tem dono), heightmap/parallax (tangente da peça fundida não é a
## da primitiva em todo caso), transparência alpha (ordenação) e
## billboard. Alpha-scissor funde (escreve depth, sem ordenação).
## ShaderMaterial: só o vento da folhagem (visual.gd), com tint
## assado; fase/peso do vento passam a ser da zona fundida.
static var _cache_assinatura_fusao: Dictionary = {}
static var _mat_padrao_assinatura: StandardMaterial3D


static func assinatura_fusao(mat: Material) -> Dictionary:
	if mat == null:
		return {}
	var id_mat: int = mat.get_instance_id()
	if _cache_assinatura_fusao.has(id_mat):
		# instance_id é reciclado quando o material morre (troca de
		# cena): sem validar a identidade, um material novo herdaria
		# a assinatura/cor de outro. WeakRef confirma que é o mesmo.
		var guardado: Dictionary = _cache_assinatura_fusao[id_mat]
		var ref: WeakRef = guardado.get("ref")
		if ref != null and ref.get_ref() == mat:
			return guardado["resultado"]
		_cache_assinatura_fusao.erase(id_mat)
	var resultado: Dictionary = {}
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if not sm.emission_enabled and not sm.heightmap_enabled \
				and sm.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
				and sm.transparency in [
					BaseMaterial3D.TRANSPARENCY_DISABLED,
					BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
					BaseMaterial3D.TRANSPARENCY_ALPHA_HASH]:
			if _mat_padrao_assinatura == null:
				_mat_padrao_assinatura = StandardMaterial3D.new()
			var partes: Array[String] = ["std"]
			for prop: Dictionary in sm.get_property_list():
				if not (int(prop["usage"]) & PROPERTY_USAGE_STORAGE):
					continue
				var nome_prop: String = String(prop["name"])
				if nome_prop in ["albedo_color",
						"vertex_color_use_as_albedo",
						"vertex_color_is_srgb", "resource_name",
						"resource_path", "resource_local_to_scene"]:
					continue
				# Sem triplanar, uv1_scale/offset assam no UV da peça
				# (absorver) e saem da chave; com triplanar a escala
				# é densidade no espaço local e continua na chave.
				if not sm.uv1_triplanar and nome_prop in [
						"uv1_scale", "uv1_offset"]:
					continue
				var valor: Variant = sm.get(nome_prop)
				# Propriedade no padrão não distingue material nenhum:
				# fora da chave (chave curta = hash barato por peça na
				# fusão; semântica idêntica, padrão == ausente).
				if valor == _mat_padrao_assinatura.get(nome_prop):
					continue
				if valor is Resource:
					partes.append(nome_prop + "=#" + str(
						(valor as Resource).get_instance_id()))
				elif valor != null:
					partes.append(nome_prop + "=" + str(valor))
			var dup := sm.duplicate() as StandardMaterial3D
			dup.albedo_color = Color.WHITE
			dup.vertex_color_use_as_albedo = true
			dup.vertex_color_is_srgb = false
			var uv_mult := Vector2.ONE
			var uv_add := Vector2.ZERO
			if not sm.uv1_triplanar:
				uv_mult = Vector2(sm.uv1_scale.x, sm.uv1_scale.y)
				uv_add = Vector2(sm.uv1_offset.x, sm.uv1_offset.y)
				dup.uv1_scale = Vector3.ONE
				dup.uv1_offset = Vector3.ZERO
			resultado = {"chave": "|".join(partes), "material": dup,
				"cor": sm.albedo_color, "uv_mult": uv_mult,
				"uv_add": uv_add}
	elif mat is ShaderMaterial:
		var sh := mat as ShaderMaterial
		if sh.shader != null and "forca_vento" in sh.shader.code \
				and "altura_ref" in sh.shader.code:
			var tex_albedo: Texture2D = sh.get_shader_parameter(
				"tex_albedo") as Texture2D
			var tex_normal: Texture2D = sh.get_shader_parameter(
				"tex_normal") as Texture2D
			var chave_vento: String = "vento|%d|%d|%d|%.3f|%.2f|%.2f|%.2f" % [
				sh.shader.get_instance_id(),
				tex_albedo.get_instance_id() if tex_albedo != null else 0,
				tex_normal.get_instance_id() if tex_normal != null else 0,
				float(sh.get_shader_parameter("forca_vento")),
				float(sh.get_shader_parameter("altura_ref")),
				float(sh.get_shader_parameter("escala_uv")),
				float(sh.get_shader_parameter("alpha_corte"))]
			var dup_vento := sh.duplicate() as ShaderMaterial
			dup_vento.set_shader_parameter("tint", Color.WHITE)
			resultado = {"chave": chave_vento, "material": dup_vento,
				"cor": sh.get_shader_parameter("tint"),
				"uv_mult": Vector2.ONE, "uv_add": Vector2.ZERO}
	if _cache_assinatura_fusao.size() >= TETO_CACHE_ASSINATURA:
		# Cheio: despeja tudo (assinatura recalcula igual; o material
		# duplicado novo é equivalente e a chave é a mesma string).
		_cache_assinatura_fusao.clear()
	_cache_assinatura_fusao[id_mat] = {
		"ref": weakref(mat), "resultado": resultado}
	return resultado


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

	# Frente BC: metal_pintado (AW) no preto/branco — ORM absoluto
	# (tinta rug ~0,5/metallic 0, ferrugem 0,95, risco metallic 0,85),
	# por isso rugosidade 1,0 e sem metalico (multiplicaria o ORM).
	raiz.add_child(preto.fechar("FarolPreto", material_vertice("metal_pintado", 1.0)))
	raiz.add_child(branco.fechar("FarolBranco", material_vertice("metal_pintado", 1.0)))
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
## sol com flores), "coqueiro" (palmas em tiras curvadas), "palmeira"
## (imperial, tronco liso alto), "ipe" (copa florida rosa/amarela),
## "cajueiro" (copa baixa e larga), "bananeira" (folhas grandes),
## "morta".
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

	if tipo in ["coqueiro", "palmeira"]:
		var curva: float = rng.randf_range(-1.1, 1.1) if tipo == "coqueiro" \
			else rng.randf_range(-0.25, 0.25)
		var passo_tronco: float = 1.35 if tipo == "coqueiro" else 1.95
		var p := Vector3.ZERO
		for i: int in 6:
			var t: float = float(i) / 5.0
			var q := Vector3(curva * t * t, passo_tronco * float(i + 1), 0)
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
				pontos.append(dir * (t2 * (2.9 if tipo == "coqueiro" else 3.7)) + Vector3(0,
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
		if viva and tipo == "coqueiro":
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

	if tipo == "bananeira":
		# Pseudocaule verde + folhas grandes em tiras curvadas + cacho.
		var cor_caule := Color(0.36, 0.48, 0.24) if viva else Color(0.4, 0.36, 0.2)
		tronco.viga(Vector3(0, -0.1, 0), Vector3(0.15, 2.5, 0), 0.2,
			cor_caule, 8, 0.13)
		for bainha: int in 4:
			tronco.viga(Vector3(0.03 * float(bainha), 0.5 + float(bainha) * 0.55, 0),
				Vector3(0.05 + 0.03 * float(bainha), 0.85 + float(bainha) * 0.55, 0),
				0.21 - float(bainha) * 0.02, cor_caule.darkened(0.12), 8)
		copa.position = Vector3(0.15, 2.55, 0)
		var folhas_b := Malha.new()
		var cor_folha_b: Color = Color(0.3, 0.55, 0.2) if viva \
			else Color(0.48, 0.4, 0.2)
		var n_folhas_b: int = 9 if viva else 5
		for k_b: int in n_folhas_b:
			var ang_b: float = TAU * float(k_b) / float(n_folhas_b) + rng.randf() * 0.5
			var dir_b := Vector3(cos(ang_b), 0, sin(ang_b))
			var lado_b := Vector3(-sin(ang_b), 0, cos(ang_b))
			var queda_b: float = rng.randf_range(0.7, 1.3) if viva else 1.9
			var pontos_b: Array = []
			for seg_b: int in 5:
				var t_b: float = float(seg_b) / 4.0
				pontos_b.append(dir_b * (t_b * 2.3) + Vector3(0,
					0.85 * sin(t_b * PI * 0.55) - queda_b * t_b * t_b, 0))
			for seg2_b: int in 4:
				var larg_b: float = lerpf(0.3, 0.06, float(seg2_b) / 3.0)
				var c_b: Color = cor_folha_b.darkened(rng.randf() * 0.22)
				folhas_b.quad(pontos_b[seg2_b] - lado_b * larg_b,
					pontos_b[seg2_b] + lado_b * larg_b,
					pontos_b[seg2_b + 1] + lado_b * larg_b * 0.75,
					pontos_b[seg2_b + 1] - lado_b * larg_b * 0.75, c_b)
				folhas_b.viga(pontos_b[seg2_b], pontos_b[seg2_b + 1], 0.02,
					cor_folha_b.darkened(0.3), 4)
		if viva:
			# cacho de bananas + coracao roxo
			for banana: int in 7:
				tronco.esfera(copa.position + Vector3(
					rng.randf_range(-0.14, 0.14), -0.42 - float(banana) * 0.07,
					rng.randf_range(-0.14, 0.14)), 0.075,
					Color(0.85, 0.72, 0.25), Vector3(0.7, 1.5, 0.7), 7, 5)
			tronco.esfera(copa.position + Vector3(0, -1.05, 0), 0.11,
				Color(0.45, 0.2, 0.4), Vector3(0.8, 1.6, 0.8), 8, 6)
		var folhas_b_mi: MeshInstance3D = folhas_b.fechar("FolhasBananeira",
			material_vertice("folhagem", 0.95))
		folhas_b_mi.set_meta("rotulo", "Copa")
		copa.add_child(folhas_b_mi)
		raiz.add_child(tronco.fechar("TroncoModelo",
			material_vertice("tronco", 0.97)))
		return {"raiz": raiz, "copa": copa}

	# Tronco + galhos recursivos (2 níveis) terminando nos centros de copa.
	var altura_tronco: float = 3.1
	if tipo == "flamboyant":
		altura_tronco = 2.6
	elif tipo == "cajueiro":
		altura_tronco = 1.9
	elif tipo == "ipe":
		altura_tronco = 3.4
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
		var alcance: float = rng.randf_range(1.5, 2.5)
		if tipo == "flamboyant":
			alcance *= 1.35
		elif tipo == "cajueiro":
			alcance *= 1.55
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
		var flores := Malha.new()
		# ipe rosa ou amarelo conforme a semente
		var cor_ipe: Color = Color(1.0, 0.42, 0.62) if semente % 2 == 0 \
			else Color(1.05, 0.72, 0.18)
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
				# ipe: maioria dos cards e flor (textura clara tingida)
				var destino: Malha = folhas
				if tipo == "ipe" and rng.randf() < 0.62:
					destino = flores
					cor_card = cor_ipe.lerp(Color(1.1, 0.95, 0.95),
						rng.randf() * 0.4)
				destino.tri_uv(pos_card - hx - hy, pos_card + hx - hy,
					pos_card + hx + hy, cor_card,
					Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), n_card)
				destino.tri_uv(pos_card - hx - hy, pos_card + hx + hy,
					pos_card - hx + hy, cor_card,
					Vector2(0, 1), Vector2(1, 0), Vector2(0, 0), n_card)
		var folhas_mi: MeshInstance3D = folhas.fechar("CopaFolhas",
			Visual.material_folhas(2.4, 0.04))
		folhas_mi.set_meta("rotulo", "Copa")
		copa.add_child(folhas_mi)
		if flores.tris() > 0:
			var flores_mi: MeshInstance3D = flores.fechar("CopaFlores",
				Visual.material_flores(2.4, 0.04))
			flores_mi.set_meta("rotulo", "Copa")
			copa.add_child(flores_mi)
	return {"raiz": raiz, "copa": copa}




## Arbusto de jardim/praca: massa densa de cards de folhas (+ flores de
## ixora vermelha/rosa quando tipo="ixora"). 1-2 draws, LOD proprio.
## Retorna {raiz, copa} como modelo_arvore.
static func modelo_arbusto(tipo: String = "ixora", semente: int = 5,
		escala: float = 1.0, viva: bool = true) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var raiz := Node3D.new()
	raiz.name = "ArbustoModelo"
	raiz.set_meta("rotulo", "ArbustoModelo")
	raiz.set_meta("otim_isento", true)
	raiz.scale = Vector3.ONE * escala
	var copa := Node3D.new()
	copa.name = "CopaArbusto"
	copa.set_meta("rotulo", "Copa")
	copa.position = Vector3(0, 0.55, 0)
	raiz.add_child(copa)
	var folhas := Malha.new()
	var base_verde: Color = Color(0.32, 0.58, 0.28) if viva \
		else Color(0.55, 0.48, 0.34)
	for card: int in 34:
		var ang: float = rng.randf() * TAU
		var raio_c: float = pow(rng.randf(), 0.6) * 0.62
		var pos_card := Vector3(cos(ang) * raio_c,
			rng.randf_range(-0.32, 0.42), sin(ang) * raio_c)
		var tam: float = rng.randf_range(0.55, 0.9)
		var base_card := Basis.from_euler(Vector3(
			rng.randf_range(-0.9, 0.9), rng.randf() * TAU,
			rng.randf_range(-0.9, 0.9)))
		var hx: Vector3 = base_card.x * tam * 0.5
		var hy: Vector3 = base_card.y * tam * 0.42
		var cor_card: Color = base_verde.lerp(Color(1.0, 1.0, 0.7),
			rng.randf() * 0.5)
		if tipo == "ixora" and viva and rng.randf() < 0.42:
			cor_card = Color(1.05, 0.3, 0.26).lerp(Color(1.05, 0.55, 0.5),
				rng.randf() * 0.6)
		folhas.tri_uv(pos_card - hx - hy, pos_card + hx - hy,
			pos_card + hx + hy, cor_card,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), base_card.z)
		folhas.tri_uv(pos_card - hx - hy, pos_card + hx + hy,
			pos_card - hx + hy, cor_card,
			Vector2(0, 1), Vector2(1, 0), Vector2(0, 0), base_card.z)
	var folhas_mi: MeshInstance3D = folhas.fechar("ArbustoFolhas",
		Visual.material_flores(0.9, 0.03))
	folhas_mi.set_meta("rotulo", "Copa")
	folhas_mi.visibility_range_end = 52.0
	folhas_mi.visibility_range_end_margin = 6.0
	copa.add_child(folhas_mi)
	return {"raiz": raiz, "copa": copa}

# ============================================================ MODELO: CASA SERGIPANA
## Casa de bairro sergipano detalhada e fundida por material (5 draws):
## fachada com rodape/faixa/pilastras, varanda coberta OU platibanda OU
## telhado aparente, grade nas janelas e no muro da frente, portao,
## veneziana, ar-condicionado split, calha/condutor, caixa de correio,
## numero da casa. `destruida` 0..1: fuligem em gradiente, rachadura,
## telha faltando com ripas, lona, vidro quebrado, portao aberto
## (era depois). SEM caixa d'agua aparente (pedido do usuario).
## Opcoes: largura, profundidade, altura, cor, cor_detalhe, cor_telha,
## estilo ("varanda"/"platibanda"/"grade"), destruida, semente,
## com_colisao, grade_frontal, frente_z (distancia fachada->grade),
## portao, portao_aberto_depois, numero (texto, "" = sem numero).
## Origem no centro da casa, chao y=0, fachada para +Z.
## Retorna {raiz, vidro} — vidro e o MeshInstance p/ trocar o material
## entre eras (aceso antes, escuro depois).
static func modelo_casa_sergipana(op: Dictionary = {}) -> Dictionary:
	var larg: float = float(op.get("largura", 7.6))
	var prof: float = float(op.get("profundidade", 7.6))
	var alt: float = float(op.get("altura", 3.2))
	var cor: Color = op.get("cor", Color(0.66, 0.6, 0.52))
	var cor_det: Color = op.get("cor_detalhe", cor.darkened(0.3))
	var cor_telha: Color = op.get("cor_telha", Color(0.56, 0.32, 0.22))
	var estilo: String = String(op.get("estilo", "varanda"))
	var destruida: float = clampf(float(op.get("destruida", 0.0)), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(op.get("semente", 31))
	var com_colisao: bool = bool(op.get("com_colisao", true))
	var grade_frontal: bool = bool(op.get("grade_frontal", true))
	var frente_z: float = float(op.get("frente_z", prof * 0.5 + 4.3))
	var tem_portao: bool = bool(op.get("portao", true))
	var portao_aberto: bool = bool(op.get("portao_aberto_depois", false))
	var numero: String = String(op.get("numero", ""))
	var zf: float = prof * 0.5  # plano da fachada
	var cor_muro: Color = cor.lerp(Color(0.58, 0.54, 0.48), 0.55)
	var cor_grade: Color = Color(0.16, 0.17, 0.19)
	var cor_madeira: Color = Color(0.36, 0.23, 0.14)

	var parede := Malha.new()
	var detalhe := Malha.new()
	var telha_m := Malha.new()
	var vidro_m := Malha.new()
	var metal_m := Malha.new()

	# --- corpo, rodape, faixa, pilastras
	parede.caixa(Vector3(0, alt * 0.5, 0), Vector3(larg, alt, prof), cor)
	parede.caixa(Vector3(0, 0.26, 0), Vector3(larg + 0.07, 0.52, prof + 0.07),
		Color(0.32, 0.36, 0.4).lerp(cor, 0.25))
	parede.caixa(Vector3(0, alt - 0.13, 0), Vector3(larg + 0.12, 0.26, prof + 0.12),
		cor_det)
	for sx: float in [-1.0, 1.0]:
		parede.caixa(Vector3(sx * (larg * 0.5 - 0.16), alt * 0.5, zf + 0.04),
			Vector3(0.32, alt, 0.14), cor_det)
	# Platibanda: mureta escondendo o telhado de duas aguas.
	if estilo == "platibanda":
		parede.caixa(Vector3(0, alt + 0.4, zf - 0.1), Vector3(larg, 0.8, 0.2), cor)
		parede.caixa(Vector3(0, alt + 0.84, zf - 0.08),
			Vector3(larg + 0.16, 0.09, 0.34), cor_det)
		for sx2: float in [-1.0, 1.0]:
			parede.caixa(Vector3(sx2 * (larg * 0.5 - 0.1), alt + 0.32, 0),
				Vector3(0.2, 0.64, prof), cor)

	# --- telhado ceramico (4 aguas aparente ou 2 atras da platibanda)
	var alt_telhado: float = 1.65
	if estilo == "platibanda":
		telha_m.telhado_duas_aguas(Vector3(0, alt - 0.05, 0), larg, prof,
			1.35, cor_telha, cor_telha.lightened(0.14), 0.32, parede, cor)
	else:
		telha_m.telhado_quatro_aguas(Vector3(0, alt, 0), larg, prof,
			alt_telhado, cor_telha, cor_telha.lightened(0.16), 0.62)
	# Calha frontal + condutor na esquina.
	var y_calha: float = alt - 0.18 if estilo == "platibanda" else alt - 0.24
	var z_calha: float = zf + (0.18 if estilo == "platibanda" else 0.66)
	detalhe.viga(Vector3(-larg * 0.5 - 0.3, y_calha, z_calha),
		Vector3(larg * 0.5 + 0.3, y_calha, z_calha), 0.07,
		Color(0.55, 0.56, 0.57), 6)
	detalhe.viga(Vector3(larg * 0.5 + 0.18, y_calha, z_calha),
		Vector3(larg * 0.5 + 0.18, 0.12, z_calha - 0.35), 0.045,
		Color(0.5, 0.51, 0.52), 6)
	# Dano no telhado: buraco escuro com ripas + lona azul parcial.
	if destruida > 0.4:
		var bx: float = rng.randf_range(-1.6, 1.6)
		var base_buraco := Vector3(bx, alt + alt_telhado * 0.52, zf * 0.52)
		var incl := Basis(Vector3.RIGHT, -0.42)
		detalhe.caixa(base_buraco, Vector3(1.7, 0.05, 1.5),
			Color(0.09, 0.08, 0.07), incl)
		for ripa: int in 4:
			var off: float = -0.6 + float(ripa) * 0.4
			detalhe.viga(base_buraco + incl * Vector3(off, 0.05, -0.72),
				base_buraco + incl * Vector3(off, 0.05, 0.72), 0.03,
				cor_madeira.lightened(0.15), 4)
	if destruida > 0.25 and destruida < 0.8 and rng.randf() < 0.7:
		var incl_lona := Basis(Vector3.RIGHT, -0.42)
		detalhe.caixa(Vector3(rng.randf_range(-2.2, 2.2),
			alt + alt_telhado * 0.62, zf * 0.4), Vector3(2.1, 0.04, 1.8),
			Color(0.14, 0.3, 0.62), incl_lona)

	# --- porta com moldura, frisos, macaneta, degrau, luminaria, numero
	var x_porta: float = -0.95
	detalhe.caixa(Vector3(x_porta, 1.14, zf + 0.03), Vector3(1.24, 2.34, 0.1),
		cor_det)
	detalhe.caixa(Vector3(x_porta, 1.06, zf + 0.09), Vector3(0.98, 2.12, 0.07),
		cor_madeira)
	for friso: int in 3:
		detalhe.caixa(Vector3(x_porta - 0.3 + float(friso) * 0.3, 1.06, zf + 0.135),
			Vector3(0.05, 1.9, 0.02), cor_madeira.darkened(0.25))
	detalhe.esfera(Vector3(x_porta + 0.36, 1.05, zf + 0.17), 0.045,
		Color(0.62, 0.56, 0.4), Vector3.ONE, 8, 6)
	detalhe.caixa(Vector3(x_porta, 0.09, zf + 0.42), Vector3(1.5, 0.18, 0.7),
		Color(0.55, 0.52, 0.47))
	detalhe.caixa(Vector3(x_porta + 0.85, 2.42, zf + 0.12), Vector3(0.16, 0.1, 0.2),
		cor_grade)
	detalhe.esfera(Vector3(x_porta + 0.85, 2.3, zf + 0.16), 0.075,
		Color(0.85, 0.8, 0.68) if destruida < 0.5 else Color(0.3, 0.29, 0.27),
		Vector3.ONE, 8, 6)
	if numero != "":
		detalhe.caixa(Vector3(x_porta - 0.85, 1.85, zf + 0.05),
			Vector3(0.42, 0.3, 0.04), Color(0.1, 0.22, 0.42))

	# --- janelas frontais com moldura, veneziana, cortina, grade, peitoril
	var cor_vidro: Color = Color(0.14, 0.19, 0.24) if destruida > 0.4 \
		else Color(0.42, 0.56, 0.62)
	for x_jan: float in [-2.75, 1.45]:
		detalhe.caixa(Vector3(x_jan, 1.92, zf + 0.03), Vector3(1.42, 1.32, 0.1),
			Color(0.88, 0.86, 0.8))
		detalhe.caixa(Vector3(x_jan, 1.92, zf + 0.055), Vector3(1.2, 1.1, 0.04),
			Color(0.82, 0.78, 0.68))  # cortina atras do vidro
		if destruida > 0.55 and x_jan > 0.0:
			# vidro quebrado: so metade + cacos na moldura
			vidro_m.caixa(Vector3(x_jan - 0.3, 1.92, zf + 0.09),
				Vector3(0.58, 1.08, 0.03), cor_vidro)
			for caco: int in 3:
				vidro_m.tri(Vector3(x_jan + 0.05, 1.45 + float(caco) * 0.4, zf + 0.09),
					Vector3(x_jan + 0.5, 1.6 + float(caco) * 0.38, zf + 0.09),
					Vector3(x_jan + 0.08, 1.75 + float(caco) * 0.36, zf + 0.09),
					cor_vidro.lightened(0.25))
		else:
			vidro_m.caixa(Vector3(x_jan, 1.92, zf + 0.09),
				Vector3(1.18, 1.08, 0.03), cor_vidro)
		detalhe.caixa(Vector3(x_jan, 1.92, zf + 0.11), Vector3(0.05, 1.08, 0.03),
			Color(0.85, 0.83, 0.78))
		detalhe.caixa(Vector3(x_jan, 1.92, zf + 0.11), Vector3(1.18, 0.05, 0.03),
			Color(0.85, 0.83, 0.78))
		detalhe.caixa(Vector3(x_jan, 1.3, zf + 0.12), Vector3(1.5, 0.09, 0.24),
			Color(0.85, 0.83, 0.78))
		# veneziana de um lado (palhetas)
		for palheta: int in 6:
			detalhe.caixa(Vector3(x_jan - 0.88, 1.5 + float(palheta) * 0.17, zf + 0.07),
				Vector3(0.3, 0.1, 0.03), cor_det.lightened(0.1),
				Basis(Vector3.RIGHT, 0.5))
		# grade de ferro: barras verticais + duas horizontais
		for barra: int in 5:
			metal_m.viga(Vector3(x_jan - 0.52 + float(barra) * 0.26, 1.38, zf + 0.17),
				Vector3(x_jan - 0.52 + float(barra) * 0.26, 2.46, zf + 0.17),
				0.016, cor_grade, 4)
		for y_grade: float in [1.55, 2.3]:
			metal_m.viga(Vector3(x_jan - 0.62, y_grade, zf + 0.17),
				Vector3(x_jan + 0.62, y_grade, zf + 0.17), 0.016, cor_grade, 4)
	# Janela lateral (parede +X) com grade.
	detalhe.caixa(Vector3(larg * 0.5 + 0.03, 1.9, -0.6), Vector3(0.1, 1.24, 1.3),
		Color(0.88, 0.86, 0.8))
	vidro_m.caixa(Vector3(larg * 0.5 + 0.08, 1.9, -0.6), Vector3(0.03, 1.04, 1.1),
		cor_vidro)
	for barra_l: int in 4:
		metal_m.viga(Vector3(larg * 0.5 + 0.15, 1.4, -1.05 + float(barra_l) * 0.3),
			Vector3(larg * 0.5 + 0.15, 2.42, -1.05 + float(barra_l) * 0.3),
			0.016, cor_grade, 4)
	# Ar-condicionado split com suporte e cano.
	var x_ac: float = 2.95
	detalhe.caixa(Vector3(x_ac, 2.5, zf + 0.24), Vector3(0.82, 0.56, 0.34),
		Color(0.82, 0.83, 0.82))
	for linha_ac: int in 4:
		detalhe.caixa(Vector3(x_ac, 2.34 + float(linha_ac) * 0.11, zf + 0.42),
			Vector3(0.7, 0.035, 0.02), Color(0.45, 0.46, 0.47))
	detalhe.caixa(Vector3(x_ac - 0.3, 2.14, zf + 0.14), Vector3(0.06, 0.24, 0.3),
		cor_grade)
	detalhe.caixa(Vector3(x_ac + 0.3, 2.14, zf + 0.14), Vector3(0.06, 0.24, 0.3),
		cor_grade)
	detalhe.viga(Vector3(x_ac + 0.44, 2.45, zf + 0.1),
		Vector3(x_ac + 0.44, 0.5, zf + 0.08), 0.028, Color(0.75, 0.74, 0.7), 5)

	# --- varanda coberta (piso, pilares, cobertura de telha, guarda-corpo)
	var colisoes: Array = []  # [pos, tamanho]
	colisoes.append([Vector3(0, alt * 0.5, 0), Vector3(larg, alt, prof)])
	if estilo == "varanda":
		var larg_v: float = larg * 0.86
		var z_v: float = zf + 0.95
		detalhe.caixa(Vector3(0.2, 0.07, z_v), Vector3(larg_v, 0.14, 1.9),
			Color(0.58, 0.5, 0.42))
		for px: float in [-larg_v * 0.5 + 0.25, 0.2, larg_v * 0.5 - 0.25]:
			detalhe.cilindro(Vector3(px + 0.2, 1.32, zf + 1.72), 0.09, 0.11, 2.5,
				cor_det, 9)
			colisoes.append([Vector3(px + 0.2, 1.25, zf + 1.72),
				Vector3(0.24, 2.5, 0.24)])
		var incl_v := Basis(Vector3.RIGHT, -0.3)
		telha_m.caixa(Vector3(0.2, 2.78, z_v + 0.1), Vector3(larg_v + 0.5, 0.09, 2.3),
			cor_telha, incl_v)
		for fileira_v: int in 5:
			var t_v: float = -0.85 + float(fileira_v) * 0.42
			telha_m.viga(Vector3(0.2 - larg_v * 0.5 - 0.2, 2.78, z_v + 0.1)
				+ incl_v * Vector3(0, 0.07, t_v),
				Vector3(0.2 + larg_v * 0.5 + 0.2, 2.78, z_v + 0.1)
				+ incl_v * Vector3(0, 0.07, t_v), 0.032,
				cor_telha.darkened(0.1) if fileira_v % 2 == 0 else cor_telha, 5)
		detalhe.caixa(Vector3(0.2, 2.52, zf + 1.98), Vector3(larg_v + 0.4, 0.16, 0.06),
			cor_det)
		# forro claro sob a cobertura da varanda
		detalhe.caixa(Vector3(0.2, 2.66, z_v + 0.1), Vector3(larg_v + 0.3, 0.04, 2.1),
			Color(0.84, 0.8, 0.72), incl_v)
		# guarda-corpo de grade na frente (vao na porta) e laterais
		for trecho_g: Array in [[-larg_v * 0.5 + 0.2, x_porta - 0.75],
				[x_porta + 0.75, larg_v * 0.5 + 0.2]]:
			var gx0: float = trecho_g[0]
			var gx1: float = trecho_g[1]
			metal_m.viga(Vector3(gx0, 0.98, zf + 1.8), Vector3(gx1, 0.98, zf + 1.8),
				0.025, cor_grade, 5)
			colisoes.append([Vector3((gx0 + gx1) * 0.5, 0.55, zf + 1.8),
				Vector3(gx1 - gx0, 0.95, 0.08)])
			var n_barras: int = maxi(2, int((gx1 - gx0) / 0.16))
			for b_g: int in n_barras + 1:
				var bx_g: float = gx0 + (gx1 - gx0) * float(b_g) / float(n_barras)
				metal_m.viga(Vector3(bx_g, 0.16, zf + 1.8),
					Vector3(bx_g, 0.98, zf + 1.8), 0.014, cor_grade, 4)

	# --- muro + grade frontal com portao (quintal sergipano)
	var folhas_portao: Array = []  # [malha, era: 0 sempre, 1 antes, 2 depois]
	if grade_frontal:
		var meia_larg: float = larg * 0.5 + 0.9
		var vao: float = 0.75 if tem_portao else 0.0  # meia-largura do portao
		for lado_m: float in [-1.0, 1.0]:
			var x0: float = vao if lado_m > 0.0 else -meia_larg
			var x1: float = meia_larg if lado_m > 0.0 else -vao
			var comp: float = x1 - x0
			if comp <= 0.05:
				continue
			detalhe.caixa(Vector3((x0 + x1) * 0.5, 0.52, frente_z),
				Vector3(comp, 1.04, 0.18), cor_muro)
			detalhe.caixa(Vector3((x0 + x1) * 0.5, 1.08, frente_z),
				Vector3(comp, 0.09, 0.26), cor_det)
			colisoes.append([Vector3((x0 + x1) * 0.5, 0.75, frente_z),
				Vector3(comp, 1.5, 0.2)])
			# grade sobre o muro
			metal_m.viga(Vector3(x0, 1.52, frente_z), Vector3(x1, 1.52, frente_z),
				0.022, cor_grade, 4)
			var n_grade: int = maxi(2, int(comp / 0.15))
			for b_m: int in n_grade + 1:
				var bx_m: float = x0 + comp * float(b_m) / float(n_grade)
				metal_m.viga(Vector3(bx_m, 1.1, frente_z),
					Vector3(bx_m, 1.52, frente_z), 0.013, cor_grade, 4)
			# muro lateral ligando fachada a grade
			var z_lat: float = (zf + frente_z) * 0.5
			var comp_lat: float = frente_z - zf
			detalhe.caixa(Vector3(lado_m * meia_larg, 0.52, z_lat),
				Vector3(0.18, 1.04, comp_lat), cor_muro)
			detalhe.caixa(Vector3(lado_m * meia_larg, 1.08, z_lat),
				Vector3(0.26, 0.09, comp_lat), cor_det)
			colisoes.append([Vector3(lado_m * meia_larg, 0.75, z_lat),
				Vector3(0.2, 1.5, comp_lat)])
		if tem_portao:
			for lado_p: float in [-1.0, 1.0]:
				detalhe.caixa(Vector3(lado_p * (vao + 0.17), 0.85, frente_z),
					Vector3(0.34, 1.7, 0.34), cor_det)
				detalhe.caixa(Vector3(lado_p * (vao + 0.17), 1.76, frente_z),
					Vector3(0.46, 0.12, 0.46), cor_det.darkened(0.15))
			# caixa de correio + campainha no pilar
			detalhe.caixa(Vector3(vao + 0.17, 1.25, frente_z + 0.24),
				Vector3(0.3, 0.36, 0.16), Color(0.55, 0.3, 0.2))
			detalhe.caixa(Vector3(-vao - 0.17, 1.45, frente_z + 0.2),
				Vector3(0.09, 0.14, 0.05), Color(0.85, 0.83, 0.78))
			# folha(s) do portao de grade
			var folha_fechada := Malha.new()
			_folha_portao(folha_fechada, Vector3(-vao, 0, frente_z),
				Vector3(vao, 0, frente_z), cor_grade)
			if portao_aberto:
				folhas_portao.append([folha_fechada, 1])
				var folha_aberta := Malha.new()
				var dobradica := Vector3(-vao, 0, frente_z)
				var ponta: Vector3 = dobradica + Vector3(
					cos(deg_to_rad(118.0)), 0, sin(deg_to_rad(118.0))) * (vao * 2.0)
				_folha_portao(folha_aberta, dobradica, ponta, cor_grade)
				folhas_portao.append([folha_aberta, 2])
			else:
				folhas_portao.append([folha_fechada, 0])
				colisoes.append([Vector3(0, 0.8, frente_z),
					Vector3(vao * 2.0, 1.6, 0.12)])

	# --- dano de fachada: fuligem em gradiente + rachadura + descascado
	if destruida > 0.3:
		var forca_f: float = destruida * 0.75
		var cor_fuligem: Color = cor.lerp(Color(0.05, 0.05, 0.05), forca_f)
		var cor_limpa: Color = cor.lerp(Color(0.05, 0.05, 0.05), forca_f * 0.12)
		detalhe.quad_gradiente(
			Vector3(-larg * 0.5, alt, zf + 0.015),
			Vector3(larg * 0.5, alt, zf + 0.015),
			Vector3(larg * 0.5, alt * 0.35, zf + 0.015),
			Vector3(-larg * 0.5, alt * 0.35, zf + 0.015),
			cor_fuligem, cor_fuligem, cor_limpa, cor_limpa)
		# rachadura em zigzag descendo da faixa
		var ponto_r := Vector3(rng.randf_range(-2.0, 2.0), alt - 0.2, zf + 0.02)
		for passo_r: int in 6:
			var prox_r: Vector3 = ponto_r + Vector3(
				rng.randf_range(-0.28, 0.28), -0.34, 0)
			detalhe.viga(ponto_r, prox_r, 0.02, Color(0.12, 0.1, 0.09), 4)
			ponto_r = prox_r
		# descascado: reboco cru aparecendo
		for desc: int in 3:
			var cx_d: float = rng.randf_range(-3.0, 3.0)
			var cy_d: float = rng.randf_range(0.7, 2.2)
			var tam_d: float = rng.randf_range(0.4, 0.9)
			detalhe.quad_gradiente(
				Vector3(cx_d - tam_d, cy_d + tam_d * 0.7, zf + 0.012),
				Vector3(cx_d + tam_d, cy_d + tam_d * 0.7, zf + 0.012),
				Vector3(cx_d + tam_d, cy_d - tam_d * 0.7, zf + 0.012),
				Vector3(cx_d - tam_d, cy_d - tam_d * 0.7, zf + 0.012),
				cor, Color(0.52, 0.44, 0.36), Color(0.52, 0.44, 0.36), cor)

	# --- monta a raiz fundida por material, com LOD por camada
	var raiz := Node3D.new()
	raiz.name = "CasaSergipana"
	raiz.set_meta("rotulo", "CasaSergipana")
	raiz.set_meta("otim_isento", true)
	var camadas: Array = [
		[parede, "CasaParede", material_vertice("reboco", 0.94), 150.0, true],
		[telha_m, "CasaTelhado", material_vertice("telha", 0.92), 150.0, true],
		[detalhe, "CasaDetalhe", material_vertice("generico", 0.88), 92.0, true],
		[metal_m, "CasaGrade", material_vertice("generico", 0.45, 0.6), 76.0, false],
		[vidro_m, "CasaVidro", material_vertice("generico", 0.18, 0.35), 92.0, false],
	]
	var vidro_mi: MeshInstance3D = null
	for camada: Array in camadas:
		var mi: MeshInstance3D = (camada[0] as Malha).fechar(
			String(camada[1]), camada[2], bool(camada[4]))
		mi.set_meta("otim_isento", true)
		mi.visibility_range_end = float(camada[3])
		mi.visibility_range_end_margin = 8.0
		raiz.add_child(mi)
		if String(camada[1]) == "CasaVidro":
			vidro_mi = mi
	for folha: Array in folhas_portao:
		var mi_f: MeshInstance3D = (folha[0] as Malha).fechar("PortaoGradeCasa",
			material_vertice("generico", 0.45, 0.6), false)
		mi_f.set_meta("otim_isento", true)
		mi_f.visibility_range_end = 88.0
		mi_f.visibility_range_end_margin = 8.0
		if int(folha[1]) == 1:
			mi_f.add_to_group("era_antes")
			mi_f.visible = false
		elif int(folha[1]) == 2:
			mi_f.add_to_group("era_depois")
		raiz.add_child(mi_f)
	if numero != "":
		texto_3d(raiz, numero, Vector3(x_porta - 0.85, 1.85, zf + 0.09),
			Vector3.ZERO, 64, 0.0022, Color(0.95, 0.93, 0.85), 42.0)
	if com_colisao:
		for dados_col: Array in colisoes:
			var corpo := StaticBody3D.new()
			corpo.name = "ColisaoCasa"
			var forma := BoxShape3D.new()
			forma.size = dados_col[1]
			var cs := CollisionShape3D.new()
			cs.shape = forma
			cs.position = dados_col[0]
			corpo.add_child(cs)
			raiz.add_child(corpo)
		# colisao do telhado (caixa fiel ao volume)
		var corpo_t := StaticBody3D.new()
		corpo_t.name = "ColisaoTelhadoCasa"
		var forma_t := BoxShape3D.new()
		forma_t.size = Vector3(larg + 0.8, 0.5, prof + 0.8)
		var cs_t := CollisionShape3D.new()
		cs_t.shape = forma_t
		cs_t.position = Vector3(0, alt + 0.45, 0)
		corpo_t.add_child(cs_t)
		raiz.add_child(corpo_t)
	return {"raiz": raiz, "vidro": vidro_mi}


## Folha de portao de grade entre dois pontos do chao (quadro + barras
## verticais + travessa), altura 1,55m.
static func _folha_portao(malha: Malha, a: Vector3, b: Vector3,
		cor: Color) -> void:
	var y0: float = 0.12
	var y1: float = 1.55
	malha.viga(a + Vector3(0, y1, 0), b + Vector3(0, y1, 0), 0.028, cor, 5)
	malha.viga(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), 0.028, cor, 5)
	malha.viga(a + Vector3(0, 0.85, 0), b + Vector3(0, 0.85, 0), 0.02, cor, 4)
	var comp: float = a.distance_to(b)
	var n_barras: int = maxi(3, int(comp / 0.15))
	for i: int in n_barras + 1:
		var p: Vector3 = a.lerp(b, float(i) / float(n_barras))
		malha.viga(p + Vector3(0, y0, 0), p + Vector3(0, y1, 0), 0.014, cor, 4)


# ============================================================ MODELO: POSTE
## Poste de concreto brasileiro desenhado em malhas compartilhadas
## (todos os postes da avenida = 3 draws): poste afunilado, duas
## cruzetas de madeira com isoladores, transformador opcional com
## aletas, braco curvo de luminaria, degraus, placa e fio de
## aterramento. `malhas` = {concreto, detalhe, vidro} Malha do
## chamador; a lente da luminaria vai pra malha "vidro" (quem chama
## separa era antes acesa / depois apagada se quiser).
## Opcoes: altura, rot_y (graus), transformador, luminaria (direcao
## local +Z do braco), semente.
static func poste_na_malha(malhas: Dictionary, pos: Vector3,
		op: Dictionary = {}) -> void:
	var alt: float = float(op.get("altura", 7.6))
	var base := Basis(Vector3.UP, deg_to_rad(float(op.get("rot_y", 0.0))))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(op.get("semente", 7))
	var concreto: Malha = malhas["concreto"]
	var detalhe: Malha = malhas["detalhe"]
	var vidro_m: Malha = malhas["vidro"]
	var cor_concreto := Color(0.52, 0.5, 0.47)
	var cor_madeira := Color(0.34, 0.26, 0.18)
	var cor_metal := Color(0.3, 0.31, 0.33)
	concreto.viga(pos + Vector3(0, -0.2, 0), pos + Vector3(0, alt, 0),
		0.17, cor_concreto, 9, 0.11, true)
	concreto.caixa(pos + Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 0.62),
		cor_concreto.darkened(0.12), base)
	# cruzetas com isoladores (vidro verde-escuro) e mao-francesa
	for dados_cruz: Array in [[alt - 0.45, 2.0], [alt - 1.35, 1.6]]:
		var y_c: float = float(dados_cruz[0])
		var larg_c: float = float(dados_cruz[1])
		detalhe.caixa(pos + Vector3(0, y_c, 0), Vector3(larg_c, 0.11, 0.09),
			cor_madeira, base)
		for lado_i: float in [-0.82, 0.0, 0.82]:
			var p_iso: Vector3 = pos + base * Vector3(lado_i * larg_c * 0.5, y_c + 0.12, 0)
			vidro_m.esfera(p_iso, 0.055, Color(0.16, 0.3, 0.24),
				Vector3(1, 1.25, 1), 6, 4)
			detalhe.viga(p_iso + Vector3(0, -0.09, 0), p_iso, 0.018, cor_metal, 4)
		for lado_mf: float in [-1.0, 1.0]:
			detalhe.viga(pos + Vector3(0, y_c - 0.85, 0),
				pos + base * Vector3(lado_mf * larg_c * 0.42, y_c - 0.05, 0),
				0.02, cor_metal, 4)
	# transformador com aletas e buchas
	if bool(op.get("transformador", false)):
		var centro_t: Vector3 = pos + base * Vector3(0.62, alt - 2.1, 0)
		detalhe.cilindro(centro_t, 0.42, 0.42, 1.15, Color(0.42, 0.46, 0.48), 12, base)
		for aleta: int in 6:
			var ang_a: float = TAU * float(aleta) / 6.0
			detalhe.caixa(centro_t + base * Vector3(cos(ang_a) * 0.46, 0, sin(ang_a) * 0.46),
				Vector3(0.05, 0.95, 0.16), Color(0.38, 0.42, 0.44),
				base * Basis(Vector3.UP, -ang_a))
		for bucha: int in 3:
			var p_b: Vector3 = centro_t + base * Vector3(-0.24 + float(bucha) * 0.24, 0.68, 0)
			vidro_m.cilindro(p_b, 0.035, 0.05, 0.24, Color(0.55, 0.5, 0.44), 7, base)
		detalhe.caixa(pos + base * Vector3(0.3, alt - 2.75, 0),
			Vector3(0.9, 0.08, 0.5), cor_metal, base)
	# braco curvo da luminaria (segmentos) + caixa + lente
	if bool(op.get("luminaria", true)):
		var anterior: Vector3 = pos + base * Vector3(0, alt - 0.9, 0.12)
		for seg: int in 4:
			var t: float = float(seg + 1) / 4.0
			var p_seg: Vector3 = pos + base * Vector3(0,
				alt - 0.9 + sin(t * PI * 0.5) * 0.55, 0.12 + t * 1.7)
			detalhe.viga(anterior, p_seg, 0.035, cor_metal, 6)
			anterior = p_seg
		var p_lum: Vector3 = pos + base * Vector3(0, alt - 0.42, 1.95)
		detalhe.caixa(p_lum, Vector3(0.3, 0.13, 0.72), Color(0.36, 0.38, 0.4), base)
		vidro_m.caixa(p_lum + Vector3(0, -0.08, 0) + base * Vector3(0, 0, 0.08),
			Vector3(0.22, 0.04, 0.5), Color(0.9, 0.82, 0.62), base)
	# degraus de subida, placa de identificacao e aterramento
	for degrau: int in 5:
		var y_d: float = 2.2 + float(degrau) * 0.85
		detalhe.viga(pos + base * Vector3(-0.16, y_d, 0.1),
			pos + base * Vector3(0.16, y_d, 0.1), 0.018, cor_metal, 4)
	detalhe.caixa(pos + base * Vector3(0, 2.6, 0.19), Vector3(0.24, 0.32, 0.03),
		Color(0.8, 0.62, 0.14), base)
	detalhe.viga(pos + base * Vector3(0.14, alt - 0.6, -0.1),
		pos + base * Vector3(0.18, 0.05, -0.14), 0.014, Color(0.25, 0.2, 0.14), 4)


# ============================================================ MODELOS CC0
## Biblioteca profissional CC0 (Poly Haven + 3DAssets.dev, dominio
## publico; 45 modelos, tabela em docs/cenario.md frentes J/BG)
## embarcada como texto em assets/cenario_cc0.json +
## assets/cenario_cc0_parte2.json (catalogo dividido em 2 arquivos
## pelo limite de tamanho do snapshot GitHub; o carregador junta): GLB simplificado
## (gltfpack, texturas 512/384/256) em base64 por modelo — mesmo
## padrao do corpo humano, snapshot so aceita UTF-8. Carregamento
## preguicoso com cache: cada chave decodifica/parseia UMA vez
## (template fora da arvore); instancias duplicam a cena
## compartilhando malha e texturas (1-5 draws por modelo; os de
## eletrodomestico da 3DAssets.dev sao 3-5, resto 1-2). Chave fora
## da lista de pre-aquecimento do menu so parseia no 1o uso. Tint (poeira da era depois x limpo da era antes)
## vira material duplicado em cache por chave+superficie+cor — nunca
## muta o material do template. Se o catalogo/modelo faltar ou o GLB
## falhar, cai pra caixa procedural reconhecivel (fallback) e avisa
## uma vez por chave: o jogo nunca quebra por asset.
static var _cc0_catalogo: Dictionary = {}
static var _cc0_tentou: bool = false
static var _cc0_templates: Dictionary = {}
static var _cc0_materiais: Dictionary = {}
static var _cc0_falhas: Dictionary = {}
static var _cc0_instancias: int = 0
static var _cc0_texturas: Dictionary = {}


static func _cc0_carregar_catalogo() -> Dictionary:
	if _cc0_tentou:
		return _cc0_catalogo
	_cc0_tentou = true
	for caminho: String in ["res://assets/cenario_cc0.json",
			"res://assets/cenario_cc0_parte2.json"]:
		if FileAccess.file_exists(caminho):
			var dados: Variant = JSON.parse_string(
				FileAccess.get_file_as_string(caminho))
			if dados is Dictionary and (dados as Dictionary).has("modelos"):
				_cc0_catalogo.merge((dados as Dictionary)["modelos"])
	if _cc0_catalogo.is_empty():
		push_warning("CC0: catalogo assets/cenario_cc0.json ausente/" +
			"invalido — modelos caem pro fallback procedural")
	return _cc0_catalogo


static func _cc0_template(chave: String) -> Node3D:
	if _cc0_templates.has(chave):
		return _cc0_templates[chave] as Node3D
	var catalogo: Dictionary = _cc0_carregar_catalogo()
	var cena: Node3D = null
	if catalogo.has(chave):
		var info: Dictionary = catalogo[chave]
		var bytes := Marshalls.base64_to_raw(String(info.get("glb_b64", "")))
		if not bytes.is_empty():
			var doc := GLTFDocument.new()
			var estado := GLTFState.new()
			if doc.append_from_buffer(bytes, "", estado) == OK:
				cena = doc.generate_scene(estado) as Node3D
		# Template pronto (ou falhou): o base64 (~7,8MB somando os 45)
		# não precisa ficar na RAM a sessão inteira. tam_m fica pro
		# LOD automático; cc0_liberar() relê o JSON se precisar voltar.
		info.erase("glb_b64")
	if cena != null:
		_cc0_comprimir_texturas(cena)
	if cena == null and not _cc0_falhas.has(chave):
		_cc0_falhas[chave] = true
		push_warning("CC0: modelo '" + chave +
			"' nao carregou — fallback procedural")
	_cc0_templates[chave] = cena
	return cena


## Textura de GLB em runtime nasce RGBA8 sem compressao (editor
## importaria ETC2/ASTC; GLTFDocument nao): os modelos texturizados
## somariam dezenas de MiB de VRAM se todos parsearem. No iPhone comprime pra ASTC 4x4 uma vez por
## textura (cache; tint compartilha a mesma textura) — ~3x menos
## VRAM/banda, cor conferida em captura forcada (ETC2 rendeu preto
## no llvmpipe/Compatibility, por isso ASTC). Desktop/VM mantem
## RGBA (captura fiel); CINZAS_CC0_COMPRESS=1 forca o caminho aqui.
static func _cc0_comprimir_texturas(cena: Node3D) -> void:
	if OS.get_name() != "iOS" \
			and not OS.has_environment("CINZAS_CC0_COMPRESS"):
		return
	var slots: Array[String] = ["albedo_texture", "normal_texture",
		"roughness_texture", "metallic_texture", "ao_texture",
		"emission_texture"]
	for no: Node in cena.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null:
			continue
		for sup: int in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(sup)
			if not mat is BaseMaterial3D:
				continue
			var bm := mat as BaseMaterial3D
			for slot: String in slots:
				var tex: Texture2D = bm.get(slot) as Texture2D
				if tex == null or not tex is ImageTexture:
					continue
				var id_tex: int = tex.get_instance_id()
				if _cc0_texturas.has(id_tex):
					# instance_id reciclado não pode trocar a textura
					# de um modelo pela comprimida de outro.
					var guardada: Array = _cc0_texturas[id_tex]
					var ref_tex: WeakRef = guardada[0]
					if ref_tex != null and ref_tex.get_ref() == tex:
						bm.set(slot, guardada[1])
						continue
					_cc0_texturas.erase(id_tex)
				var img: Image = (tex as ImageTexture).get_image()
				if img == null or img.is_compressed():
					continue
				img = img.duplicate() as Image
				if not img.has_mipmaps():
					img.generate_mipmaps()
				if img.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_GENERIC, Image.ASTC_FORMAT_4x4) == OK:
					var comprimida := ImageTexture.create_from_image(img)
					_cc0_texturas[id_tex] = [weakref(tex), comprimida]
					bm.set(slot, comprimida)


## Aquece o cache (parse antecipado) das chaves dadas; sem argumento,
## todas. Util pra nao pagar parse no meio de uma cutscene.
static func cc0_aquecer(chaves: Array = []) -> void:
	var lista: Array = chaves
	if lista.is_empty():
		lista = _cc0_carregar_catalogo().keys()
	for chave: Variant in lista:
		_cc0_template(String(chave))


static func cc0_stats() -> Dictionary:
	var b64_pendente: int = 0
	for info: Variant in _cc0_catalogo.values():
		if info is Dictionary and (info as Dictionary).has("glb_b64"):
			b64_pendente += 1
	return {
		"catalogo": _cc0_carregar_catalogo().size(),
		"templates": _cc0_templates.size(),
		"materiais_tint": _cc0_materiais.size(),
		"texturas_comprimidas": _cc0_texturas.size(),
		"b64_pendente": b64_pendente,
		"instancias": _cc0_instancias,
		"falhas": _cc0_falhas.keys(),
	}


## Solta templates/tints/texturas CC0 e o catálogo (pressão de
## memória, troca de cena longa). Instância viva não quebra: a
## duplicata segura malha/textura por referência. O próximo
## modelo_cc0 relê o JSON e reparseia só a chave pedida — por isso
## NÃO chamar no caminho quente; cache quente é o padrão.
static func cc0_liberar() -> void:
	_cc0_templates.clear()
	_cc0_materiais.clear()
	_cc0_texturas.clear()
	_cc0_falhas.clear()
	_cc0_catalogo = {}
	_cc0_tentou = false


static func _cc0_material(chave: String, indice: int, original: Material,
		tint: Color, emissao: float) -> Material:
	var chave_mat: String = "%s|%d|%s|%.2f" % [chave, indice,
		tint.to_html(), emissao]
	if _cc0_materiais.has(chave_mat):
		return _cc0_materiais[chave_mat] as Material
	var m: Material = original.duplicate() as Material
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		bm.albedo_color = Color(
			bm.albedo_color.r * tint.r, bm.albedo_color.g * tint.g,
			bm.albedo_color.b * tint.b, bm.albedo_color.a * tint.a)
		# Catalogo vem double-sided em tudo: movel fechado opaco nao
		# precisa pagar fragmento dos dois lados no iPhone. Folha
		# (alpha-scissor) e vidro/franja (transparente) mantem.
		if bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and bm.alpha_scissor_threshold <= 0.0:
			bm.cull_mode = BaseMaterial3D.CULL_BACK
		# Lampada acesa (bulbo da luminaria de praca/mesa) sem luz real.
		var nome_mat: String = bm.resource_name.to_lower()
		if emissao > 0.0 and ("bulb" in nome_mat or "light" in nome_mat):
			bm.emission_enabled = true
			bm.emission = Color(1.0, 0.84, 0.56)
			bm.emission_energy_multiplier = emissao
	_guardar(_cc0_materiais, chave_mat, m, TETO_CACHE_CC0_MATERIAIS)
	return m


## Instancia um modelo CC0. `escala` em unidades do modelo (origem no
## chao, frente +Z na maioria — conferir docs/cenario.md). Opcoes:
##   cor: Color tint (poeira/limpo; padrao branco)
##   colisao: Vector3 caixa em unidades do modelo (ZERO = sem colisao)
##   colisao_centro: Vector3 centro da caixa (padrao metade da altura)
##   lod: float visibility_range_end (0 = automatico pelo tamanho)
##   sombra: bool cast_shadow (padrao true)
##   emissao: float emissao do bulbo (luminarias)
##   fallback_tam: Vector3 caixa procedural se o modelo faltar
##   fallback_cor: Color da caixa procedural
static func modelo_cc0(pai: Node, chave: String, nome: String,
		pos: Vector3, rot_graus: Vector3 = Vector3.ZERO,
		escala: Vector3 = Vector3.ONE, opcoes: Dictionary = {}) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = nome
	raiz.set_meta("rotulo", nome)
	raiz.set_meta("cc0", chave)
	raiz.set_meta("otim_isento", true)
	raiz.position = pos
	raiz.rotation_degrees = rot_graus
	raiz.scale = escala
	pai.add_child(raiz)
	_cc0_instancias += 1
	var tint: Color = opcoes.get("cor", Color.WHITE)
	var emissao: float = float(opcoes.get("emissao", 0.0))
	var template: Node3D = _cc0_template(chave)
	if template == null:
		# Fallback procedural: volume reconhecivel no lugar do modelo.
		var tam: Vector3 = opcoes.get("fallback_tam", Vector3.ONE)
		var col: Vector3 = opcoes.get("colisao", Vector3.ZERO)
		caixa(raiz, nome + "Fallback", Vector3(0, tam.y * 0.5, 0), tam,
			opcoes.get("fallback_cor", Color(0.5, 0.45, 0.4)),
			col.length() > 0.01)
		return raiz
	var instancia: Node3D = template.duplicate() as Node3D
	instancia.name = "Modelo"
	raiz.add_child(instancia)
	# LOD automatico pelo maior eixo ja escalado (interior some cedo,
	# luminaria de praca fica); margem evita pop seco.
	var lod: float = float(opcoes.get("lod", 0.0))
	if lod <= 0.0:
		var info: Dictionary = _cc0_catalogo.get(chave, {})
		var tam_m: Array = info.get("tam_m", [1.0, 1.0, 1.0])
		var maior: float = maxf(float(tam_m[0]) * escala.x,
			maxf(float(tam_m[1]) * escala.y, float(tam_m[2]) * escala.z))
		lod = clampf(maior * 34.0, 42.0, 140.0)
	var sombra: bool = bool(opcoes.get("sombra", true))
	var indice: int = 0
	for no: Node in instancia.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		mi.visibility_range_end = lod
		mi.visibility_range_end_margin = 6.0
		if not sombra:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			for s: int in mi.mesh.get_surface_count():
				var original: Material = mi.mesh.surface_get_material(s)
				if original != null:
					mi.set_surface_override_material(s, _cc0_material(
						chave, indice, original, tint, emissao))
				indice += 1
	var colisao: Vector3 = opcoes.get("colisao", Vector3.ZERO)
	if colisao.length() > 0.01:
		var corpo := StaticBody3D.new()
		corpo.name = "ColisaoCC0"
		var forma := CollisionShape3D.new()
		forma.shape = _forma_caixa(colisao)
		forma.position = opcoes.get("colisao_centro",
			Vector3(0, colisao.y * 0.5, 0))
		corpo.add_child(forma)
		raiz.add_child(corpo)
	return raiz
