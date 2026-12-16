extends RefCounted
## Corpo humano REAL no Godot — MakeHuman/MPFB2 (CC0 1.0, domínio público).
## Fonte: github.com/makehumancommunity/mpfb2 (src/mpfb/data), base hm08 +
## morphs macro + rig game_engine remapeado, posado e convertido da versão
## web do jogo. Geometria embutida como texto em res://assets/corpo_humano.json
## (snapshot do GitHub só aceita UTF-8). NÃO é boneco procedural: é a malha
## humana de verdade (14.767 vértices / 27.124 tris) com skinning.
##
## API: static func montar(opcoes) -> Dictionary {
##   raiz: Node3D (pés no chão y=0, frente +Z, esquerdo -X),
##   esqueleto: Skeleton3D, ossos: Dictionary nome->índice,
##   malhas: Array[MeshInstance3D] (corpo/roupa/cabelo + rosto/acessórios),
##   triangulos: {corpo, roupa, cabelo, total} (total = soma de tudo;
##     olhos/boca/sobrancelhas/óculos contam em "corpo", coque em "cabelo"),
##   altura_real: float, boca: Node3D (escalar p/ falar),
##   olhos: Array[Node3D] [esquerdo, direito] (scale.y pisca),
##   juntas: Dictionary nome->Vector3 (repouso, espaço da raiz),
##   escala: float (fator aplicado à pose base), lod: String,
##   triangulos_sombra: int (tris que entram no passe de sombra),
##   malhas_sombra: Array[MeshInstance3D] (proxy SHADOWS_ONLY) }
##
## SOMBRA LEVE: em "perto"/"medio" as malhas visíveis NÃO projetam;
## quem projeta é um proxy SHADOWS_ONLY com a malha far (3.170 tris)
## + camada de cabelo em resolução média (silhueta do cabelo comprido/
## cacheado), preso ao mesmo esqueleto/skin. Perto caía de ~141 mil
## tris de sombra p/ ~4-5 mil; médio de ~35 mil p/ o mesmo. Em
## "longe" a própria malha far projeta. Opção "sombra_leve": false
## volta ao comportamento antigo (visível projeta). visibility_range
## não serve p/ isso: ele corta por distância da câmera, não troca a
## malha do passe de sombra — SHADOWS_ONLY é o mecanismo do Godot
## (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY) e o
## otimizacao.gd preserva o cast_shadow base de personagem.
##
## CACHE DE MONTAGEM: malhas (visíveis + proxy) cacheadas por
## identidade+LOD com teto de tris e LRU; acerto pula morphs,
## posições, normais e construção inteira (só esqueleto/rosto/nós).
## Materiais e primitivas do rosto também são reusados entre
## personagens. estatisticas_cache() expõe entradas/tris/acertos.
##
## POSE PROCEDURAL: todos os ossos têm rest com Basis identidade, então a
## rotação de pose usa EXATAMENTE as convenções do personagem.gd atual:
##   x negativo = membro p/ frente (ombro/cotovelo/quadril), joelho x
##   positivo dobra p/ trás, tronco/cabeça x positivo inclina p/ frente,
##   z afasta o membro do corpo (sinal por lado: esquerdo -, direito +),
##   y gira. Ex.: esqueleto.set_bone_pose_rotation(ossos["ombro_e"],
##   Quaternion.from_euler(Vector3(-1.2, 0, -0.1))) levanta o braço esq.
##   p/ frente. Dedos fecham com z (+ esquerdo, - direito; polegar aprox.).
## Ossos 0..34 = índices do skinIdx: 0 bacia, 1 tronco, 2 cabeca,
##   3 ombro_e, 4 cotovelo_e, 5 pulso_e, 6 ombro_d, 7 cotovelo_d,
##   8 pulso_d, 9 quadril_e, 10 joelho_e, 11 tornozelo_e, 12 quadril_d,
##   13 joelho_d, 14 tornozelo_d, 15..24 dedos esquerdos, 25..34 direitos
##   (polegar/indicador/medio/anelar/mindinho, 2 ossos: base e "_meio").
##   Dedos são ossos de verdade na malha única — unidos à mão, sem peça
##   colada; fechar a mão é girar os 10 ossos de cada lado.
##
## Opções (mesmas do personagem.gd + novas):
##   altura (m), pele/camisa/calca/cabelo/olhos (Color), largura, volume,
##   feminino, cavanhaque, barba (barba vence se os dois), oculos, barriga,
##   estilo_cabelo "social"|"cacheado"|"comprido"|"curto"|"grisalho"|
##     "coque"|"careca" (padrão igual ao personagem.gd),
##   postura 0..1 (pose inicial tronco/cabeça; quem anima soma por cima),
##   calcado "tenis"|"bota", cor_calcado (Color), cinto (bool, padrão true),
##   idade 0..1 (padrão 0.15; grisalho sem idade -> 0.85),
##   etnia_afr/etnia_asi 0..1 (padrão 0.38/0.15), contaminado (bool),
##   lod "perto"|"medio"|"longe" (padrão "medio"),
##   material_roupa/material_cabelo (Material opcional, substitui o padrão),
##   ombros (float, largura de ombros extra), botoes (bool, fileira na camisa)
##
## LODs: "medio" = malha completa (~35k tris); "longe" = malha far
##   (3.170 tris) com zonas pintadas por vértice (pele/camisa/calça/
##   cinto/calçado/cabelo/barba) + olhos/boca simples; "perto" = subdivisão
##   1 nível (ponto de aresta tipo Loop 3/8-1/8, vértices originais fixos,
##   atributos interpolados) de corpo+roupa+cabelo (>100k tris), com cache
##   de topologia por peça e cache de malhas por identidade (até 6).
## UV = uv original do MakeHuman (0..1). UV2 = (peso_tecido 0..1, zona):
##   peso maior nas bordas (barra/manga/pontas), zona 0 pele, 1 camisa,
##   2 calça, 3 cinto/calçado, 4 cabelo/barba — p/ shader de tecido do
##   coordenador. Cor por vértice em LINEAR (srgb_to_linear ao gravar —
##   é o que o shader de tecido e o material padrão esperam) e já com
##   sombreamento de dobra/pele. ARRAY_TANGENT calculado da UV (relevo
##   de trama/fios); UV do corpo inteiro 0..1 (escala_trama no shader).
## Gap real roupa<->pele (pose base, antes da escala p/ altura): camisa
##   9-24 mm x1.5, calça 9-20 mm x1.28, cinto 15 mm x0.85, calçado
##   10-16 mm x1.9, cabelo 2-17 mm, comprido 14-40 mm, barba/cavanhaque
##   3-8 mm; a suavização de tecido aproxima um pouco nas curvas.

const CAMINHO_JSON := "res://assets/corpo_humano.json"
const NOMES_DEDOS: Array[String] = ["polegar", "indicador", "medio", "anelar", "mindinho"]
const NOMES_OSSO: Array[String] = [
	"bacia", "tronco", "cabeca",
	"ombro_e", "cotovelo_e", "pulso_e", "ombro_d", "cotovelo_d", "pulso_d",
	"quadril_e", "joelho_e", "tornozelo_e", "quadril_d", "joelho_d", "tornozelo_d",
]
# Pai de cada osso principal (-1 = raiz do esqueleto).
const PAIS: Array[int] = [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
# Junta do JSON que posiciona cada osso principal. ATENÇÃO: no JSON,
# *_l é +X (direito do personagem) e *_r é -X (esquerdo do jogo).
const JUNTAS_JSON: Array[String] = [
	"pelvis", "", "neck_01",
	"upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l",
	"thigh_r", "calf_r", "foot_r", "thigh_l", "calf_l", "foot_l",
]

static var _dados: Dictionary = {}
static var _topo_subdiv: Dictionary = {}
# Cache de montagem: chave identidade+lod -> {meshes, sombra_mesh, tris,
# tris_sombra, escala, min_y, altura_real}. LRU por ordem de inserção
# (acerto reinsere no fim); teto em tris p/ não segurar VRAM à toa —
# evictar só solta a referência do cache, quem usa mantém a malha viva.
static var _cache_malhas: Dictionary = {}
static var _cache_tris: int = 0
static var _cache_acertos: int = 0
static var _cache_falhas: int = 0
const CACHE_TRIS_MAX: int = 1100000
static var _cache_materiais: Dictionary = {}
static var _cache_primitivas: Dictionary = {}


static func estatisticas_cache() -> Dictionary:
	return {"entradas": _cache_malhas.size(), "tris": _cache_tris,
		"acertos": _cache_acertos, "falhas": _cache_falhas,
		"materiais": _cache_materiais.size(),
		"primitivas": _cache_primitivas.size()}


# ------------------------------------------------------------------ opções
static func _num(o: Dictionary, chave: String, padrao: float) -> float:
	var v: Variant = o.get(chave, padrao)
	return float(v) if (v is float or v is int) else padrao


static func _bool(o: Dictionary, chave: String, padrao: bool) -> bool:
	var v: Variant = o.get(chave, padrao)
	return bool(v) if v is bool else padrao


static func _cor(o: Dictionary, chave: String, padrao: Color) -> Color:
	var v: Variant = o.get(chave, padrao)
	return v if v is Color else padrao


static func _hash01(x: float, y: float, z: float) -> float:
	var h: float = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453
	return h - floorf(h)


# ------------------------------------------------------- carga/decodificação
static func _b64(s: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(s)


static func _u16s(s: String) -> PackedInt32Array:
	var b: PackedByteArray = _b64(s)
	var n: int = b.size() / 2
	var out := PackedInt32Array()
	out.resize(n)
	for i: int in n:
		out[i] = b.decode_u16(i * 2)
	return out


static func _carregar() -> Dictionary:
	if not _dados.is_empty():
		return _dados
	var texto: String = FileAccess.get_file_as_string(CAMINHO_JSON)
	var bruto: Variant = JSON.parse_string(texto)
	var h: Dictionary = bruto as Dictionary
	var nv: int = int(h["nv"])
	var pos_b: PackedByteArray = _b64(str(h["pos"]))
	var pos := PackedFloat32Array()
	pos.resize(nv * 3)
	for i: int in nv * 3:
		pos[i] = float(pos_b.decode_s16(i * 2)) / 1000.0
	var uv_b: PackedByteArray = _b64(str(h["uv"]))
	var uv := PackedFloat32Array()
	uv.resize(nv * 2)
	for i: int in nv * 2:
		uv[i] = float(uv_b.decode_u16(i * 2)) / 8192.0
	# Morphs já decodificados p/ float (cache 1x; aplicar vira multiply-add).
	var morphs: Dictionary = {}
	var morphs_brutos: Dictionary = h["morphs"] as Dictionary
	for nome: String in morphs_brutos:
		var md: Dictionary = morphs_brutos[nome] as Dictionary
		var raw: PackedByteArray = _b64(str(md["d"]))
		var escala_m: float = float(md["s"])
		var delta := PackedFloat32Array()
		delta.resize(nv * 3)
		for i: int in nv * 3:
			var byte_v: int = raw[i]
			if byte_v > 127:
				byte_v -= 256
			delta[i] = float(byte_v) * escala_m
		morphs[nome] = delta
	# Camadas: ids compactos, índice local, adjacência (com costura UV
	# soldada), grupos de solda e peso de tecido por distância da borda.
	var camadas: Dictionary = {}
	var camadas_brutas: Dictionary = h["layers"] as Dictionary
	for nome: String in camadas_brutas:
		var lay: Dictionary = camadas_brutas[nome] as Dictionary
		var idx_global: PackedInt32Array = _u16s(str(lay["idx"]))
		var remap: Dictionary = {}
		var ids := PackedInt32Array()
		var idx_local := PackedInt32Array()
		idx_local.resize(idx_global.size())
		for i: int in idx_global.size():
			var v: int = idx_global[i]
			if not remap.has(v):
				remap[v] = ids.size()
				ids.append(v)
			idx_local[i] = int(remap[v])
		var membros := PackedByteArray()
		membros.resize(nv)
		for v: int in ids:
			membros[v] = 1
		camadas[nome] = {
			"ids": ids, "idx": idx_local, "gap": _b64(str(lay["gap"])),
			"membros": membros,
			"adj": _adjacencia(ids.size(), idx_local, ids, pos),
			"solda": _grupos_solda(ids, pos),
			"tecido": _peso_tecido(ids.size(), idx_local),
		}
	var far_global: PackedInt32Array = _u16s(str(h["far"]))
	var far_remap: Dictionary = {}
	var far_ids := PackedInt32Array()
	var far_idx := PackedInt32Array()
	far_idx.resize(far_global.size())
	for i: int in far_global.size():
		var v: int = far_global[i]
		if not far_remap.has(v):
			far_remap[v] = far_ids.size()
			far_ids.append(v)
		far_idx[i] = int(far_remap[v])
	# Membros dilatados 1 anel sobre a malha do corpo: pintar o LOD longe
	# sem deixar ponta do pé/linha do cabelo de fora da zona.
	var adj_corpo: Array = []
	adj_corpo.resize(nv)
	for i9: int in nv:
		adj_corpo[i9] = PackedInt32Array()
	var idx_corpo_cache: PackedInt32Array = _u16s(str(h["idx"]))
	var arestas_vistas: Dictionary = {}
	for t9: int in range(0, idx_corpo_cache.size(), 3):
		for e9: int in 3:
			var a9: int = idx_corpo_cache[t9 + e9]
			var b9: int = idx_corpo_cache[t9 + (e9 + 1) % 3]
			var k9: int = (mini(a9, b9) << 32) | maxi(a9, b9)
			if arestas_vistas.has(k9):
				continue
			arestas_vistas[k9] = true
			(adj_corpo[a9] as PackedInt32Array).append(b9)
			(adj_corpo[b9] as PackedInt32Array).append(a9)
	for nome9: String in camadas:
		var lay9: Dictionary = camadas[nome9] as Dictionary
		var membros9: PackedByteArray = lay9["membros"] as PackedByteArray
		var dilatado := PackedByteArray()
		dilatado.append_array(membros9)
		for v9: int in lay9["ids"] as PackedInt32Array:
			for nb9: int in adj_corpo[v9] as PackedInt32Array:
				dilatado[nb9] = 1
		lay9["membros_dilatados"] = dilatado
	var todos_ids := PackedInt32Array()
	todos_ids.resize(nv)
	for i: int in nv:
		todos_ids[i] = i
	_dados = {
		"nv": nv, "pos": pos, "uv": uv, "idx": idx_corpo_cache,
		"far_ids": far_ids, "far_idx": far_idx,
		"skin_idx": _b64(str(h["skinIdx"])), "skin_w": _b64(str(h["skinW"])),
		"col": _b64(str(h["col"])), "morphs": morphs, "camadas": camadas,
		"joints": h["joints"], "fingers": h["fingers"],
		"landmarks": h["landmarks"],
		"solda_corpo": _grupos_solda(todos_ids, pos),
	}
	return _dados


static func _chave_pos(pos: PackedFloat32Array, v: int) -> int:
	var qx: int = int(roundf(pos[v * 3] * 4096.0)) + 8192
	var qy: int = int(roundf(pos[v * 3 + 1] * 4096.0)) + 8192
	var qz: int = int(roundf(pos[v * 3 + 2] * 4096.0)) + 8192
	return (qx << 30) | (qy << 15) | qz


## Grupos de vértices locais que ocupam a mesma posição (costura de UV).
static func _grupos_solda(ids: PackedInt32Array, pos: PackedFloat32Array) -> Array:
	var mapa: Dictionary = {}
	for li: int in ids.size():
		var k: int = _chave_pos(pos, ids[li])
		if mapa.has(k):
			(mapa[k] as PackedInt32Array).append(li)
		else:
			var g := PackedInt32Array([li])
			mapa[k] = g
	var grupos: Array = []
	for k: int in mapa:
		var g: PackedInt32Array = mapa[k] as PackedInt32Array
		if g.size() > 1:
			grupos.append(g)
	return grupos


static func _adjacencia(n: int, idx: PackedInt32Array, ids: PackedInt32Array,
		pos: PackedFloat32Array) -> Array:
	var adj: Array = []
	adj.resize(n)
	for i: int in n:
		adj[i] = PackedInt32Array()
	var vistas: Dictionary = {}
	for t: int in range(0, idx.size(), 3):
		for e: int in 3:
			var a: int = idx[t + e]
			var b: int = idx[t + (e + 1) % 3]
			var k: int = (mini(a, b) << 32) | maxi(a, b)
			if vistas.has(k):
				continue
			vistas[k] = true
			(adj[a] as PackedInt32Array).append(b)
			(adj[b] as PackedInt32Array).append(a)
	# Costura UV: duplicados na mesma posição suavizam juntos, senão a
	# camada abre fenda nas costas (mesma correção da versão web).
	for grupo_v: Variant in _grupos_solda(ids, pos):
		var grupo: PackedInt32Array = grupo_v as PackedInt32Array
		for a: int in grupo:
			for b: int in grupo:
				if a != b and not (adj[a] as PackedInt32Array).has(b):
					(adj[a] as PackedInt32Array).append(b)
	return adj


## Peso de tecido: 1 na borda da camada (barra/manga/ponta), decaindo
## p/ dentro em 3 anéis — é o que um shader/simulação de borda consome.
static func _peso_tecido(n: int, idx: PackedInt32Array) -> PackedFloat32Array:
	var contagem: Dictionary = {}
	for t: int in range(0, idx.size(), 3):
		for e: int in 3:
			var a: int = idx[t + e]
			var b: int = idx[t + (e + 1) % 3]
			var k: int = (mini(a, b) << 32) | maxi(a, b)
			contagem[k] = int(contagem.get(k, 0)) + 1
	var peso := PackedFloat32Array()
	peso.resize(n)
	var frente: Array[int] = []
	for k: int in contagem:
		if int(contagem[k]) == 1:
			var a: int = k >> 32
			var b: int = k & 0xFFFFFFFF
			if peso[a] < 1.0:
				peso[a] = 1.0
				frente.append(a)
			if peso[b] < 1.0:
				peso[b] = 1.0
				frente.append(b)
	var adj: Array = []
	adj.resize(n)
	for i: int in n:
		adj[i] = PackedInt32Array()
	for k2: int in contagem:
		var a: int = k2 >> 32
		var b: int = k2 & 0xFFFFFFFF
		(adj[a] as PackedInt32Array).append(b)
		(adj[b] as PackedInt32Array).append(a)
	# Gradiente curto de propósito: longo vira banda larga de costura
	# no shader de tecido (recado da frente C).
	var valores: Array[float] = [0.55, 0.22, 0.07]
	for anel: int in 3:
		var proxima: Array[int] = []
		for v: int in frente:
			for nb: int in adj[v] as PackedInt32Array:
				if peso[nb] < valores[anel]:
					peso[nb] = valores[anel]
					proxima.append(nb)
		frente = proxima
	return peso


# ------------------------------------------------------------ malha bruta
## Malha bruta = Dictionary com Packed arrays:
## pos/nor PackedVector3Array, cor PackedColorArray, uv/uv2
## PackedVector2Array, ossos PackedInt32Array (4/vértice), pesos
## PackedFloat32Array (4/vértice), idx PackedInt32Array (winding CCW de
## fora; o flip p/ o Godot acontece só ao montar o ArrayMesh).

static func _normais(pos: PackedVector3Array, idx: PackedInt32Array,
		solda: Array) -> PackedVector3Array:
	var nor := PackedVector3Array()
	nor.resize(pos.size())
	for t: int in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		var n: Vector3 = (pos[b] - pos[a]).cross(pos[c] - pos[a])
		nor[a] += n
		nor[b] += n
		nor[c] += n
	for grupo_v: Variant in solda:
		var grupo: PackedInt32Array = grupo_v as PackedInt32Array
		var soma := Vector3.ZERO
		for v: int in grupo:
			soma += nor[v]
		for v: int in grupo:
			nor[v] = soma
	for i: int in nor.size():
		var l: float = nor[i].length()
		nor[i] = nor[i] / l if l > 0.000001 else Vector3.UP
	return nor


## Tangentes da UV (p/ normal map de trama/fios no shader de tecido).
static func _tangentes(pos: PackedVector3Array, nor: PackedVector3Array,
		uv: PackedVector2Array, idx: PackedInt32Array) -> PackedFloat32Array:
	var acum := PackedVector3Array()
	acum.resize(pos.size())
	var sinal := PackedFloat32Array()
	sinal.resize(pos.size())
	for t: int in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		var e1: Vector3 = pos[b] - pos[a]
		var e2: Vector3 = pos[c] - pos[a]
		var duv1: Vector2 = uv[b] - uv[a]
		var duv2: Vector2 = uv[c] - uv[a]
		var det: float = duv1.x * duv2.y - duv2.x * duv1.y
		if absf(det) < 0.0000001:
			continue
		var tang: Vector3 = (e1 * duv2.y - e2 * duv1.y) / det
		var bitang: Vector3 = (e2 * duv1.x - e1 * duv2.x) / det
		var w: float = 1.0 if e1.cross(e2).dot(bitang) >= 0.0 else -1.0
		acum[a] += tang
		acum[b] += tang
		acum[c] += tang
		sinal[a] = w
		sinal[b] = w
		sinal[c] = w
	var out := PackedFloat32Array()
	out.resize(pos.size() * 4)
	for i: int in pos.size():
		var tang2: Vector3 = acum[i] - nor[i] * nor[i].dot(acum[i])
		if tang2.length() < 0.000001:
			tang2 = Vector3.RIGHT.cross(nor[i])
			if tang2.length() < 0.000001:
				tang2 = Vector3.FORWARD
		tang2 = tang2.normalized()
		out[i * 4] = tang2.x
		out[i * 4 + 1] = tang2.y
		out[i * 4 + 2] = tang2.z
		out[i * 4 + 3] = sinal[i] if sinal[i] != 0.0 else 1.0
	return out


static func _para_array_mesh(bruta: Dictionary) -> ArrayMesh:
	var idx: PackedInt32Array = bruta["idx"] as PackedInt32Array
	# Godot considera frente o triângulo em sentido horário; a malha do
	# MakeHuman/Three.js é anti-horário visto de fora -> inverte cada tri.
	# As normais já apontam p/ fora e não mudam.
	var idx_godot := PackedInt32Array()
	idx_godot.resize(idx.size())
	for t: int in range(0, idx.size(), 3):
		idx_godot[t] = idx[t]
		idx_godot[t + 1] = idx[t + 2]
		idx_godot[t + 2] = idx[t + 1]
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bruta["pos"]
	arrays[Mesh.ARRAY_NORMAL] = bruta["nor"]
	arrays[Mesh.ARRAY_TANGENT] = bruta["tan"]
	arrays[Mesh.ARRAY_COLOR] = bruta["cor"]
	arrays[Mesh.ARRAY_TEX_UV] = bruta["uv"]
	arrays[Mesh.ARRAY_TEX_UV2] = bruta["uv2"]
	arrays[Mesh.ARRAY_BONES] = bruta["ossos"]
	arrays[Mesh.ARRAY_WEIGHTS] = bruta["pesos"]
	arrays[Mesh.ARRAY_INDEX] = idx_godot
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _fundir(partes: Array) -> Dictionary:
	if partes.size() == 1:
		return partes[0] as Dictionary
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var cor := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var idx := PackedInt32Array()
	for parte_v: Variant in partes:
		var p: Dictionary = parte_v as Dictionary
		var base: int = pos.size()
		pos.append_array(p["pos"] as PackedVector3Array)
		nor.append_array(p["nor"] as PackedVector3Array)
		tan.append_array(p["tan"] as PackedFloat32Array)
		cor.append_array(p["cor"] as PackedColorArray)
		uv.append_array(p["uv"] as PackedVector2Array)
		uv2.append_array(p["uv2"] as PackedVector2Array)
		ossos.append_array(p["ossos"] as PackedInt32Array)
		pesos.append_array(p["pesos"] as PackedFloat32Array)
		for v: int in p["idx"] as PackedInt32Array:
			idx.append(base + v)
	return {"pos": pos, "nor": nor, "tan": tan, "cor": cor, "uv": uv, "uv2": uv2,
		"ossos": ossos, "pesos": pesos, "idx": idx}


# ------------------------------------------------------------- subdivisão
## Topologia subdividida de uma peça, cacheada entre personagens:
## arestas = [a, b, oposto1, oposto2] por vértice novo (oposto -1 = borda),
## idx_novo já com os 4 sub-triângulos, solda = grupos p/ normais.
static func _topologia_subdiv(chave_bruta: String, n: int,
		idx: PackedInt32Array, pos_base: PackedVector3Array) -> Dictionary:
	# A chave inclui a contagem: peças com fios soltos apensados mudam de
	# topologia conforme o estilo — reusar a topologia errada quebra a
	# malha silenciosamente.
	var chave: String = chave_bruta + "_" + str(n) + "_" + str(idx.size())
	if _topo_subdiv.has(chave):
		return _topo_subdiv[chave] as Dictionary
	var mapa: Dictionary = {}
	var arestas := PackedInt32Array()
	var meios: Array[int] = []  # por triângulo: mab, mbc, mca
	meios.resize(idx.size())
	for t: int in range(0, idx.size(), 3):
		for e: int in 3:
			var a: int = idx[t + e]
			var b: int = idx[t + (e + 1) % 3]
			var oposto: int = idx[t + (e + 2) % 3]
			var k: int = (mini(a, b) << 32) | maxi(a, b)
			if mapa.has(k):
				var m: int = int(mapa[k])
				arestas[m * 4 + 3] = oposto
				meios[t + e] = n + m
			else:
				var m2: int = arestas.size() / 4
				mapa[k] = m2
				arestas.append_array(PackedInt32Array([a, b, oposto, -1]))
				meios[t + e] = n + m2
	var idx_novo := PackedInt32Array()
	idx_novo.resize(idx.size() * 4)
	var w: int = 0
	for t: int in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		var mab: int = meios[t]
		var mbc: int = meios[t + 1]
		var mca: int = meios[t + 2]
		var tris: Array[int] = [a, mab, mca, mab, b, mbc, mca, mbc, c,
			mab, mbc, mca]
		for v: int in tris:
			idx_novo[w] = v
			w += 1
	# Solda p/ normais: posições coincidentes na pose base (originais +
	# pontos médios de costura) continuam coincidentes em qualquer
	# identidade, então os grupos valem p/ todos os personagens.
	var mapa_pos: Dictionary = {}
	for i: int in n:
		var p: Vector3 = pos_base[i]
		var k2: int = _chave_vec(p)
		if mapa_pos.has(k2):
			(mapa_pos[k2] as PackedInt32Array).append(i)
		else:
			mapa_pos[k2] = PackedInt32Array([i])
	for m: int in arestas.size() / 4:
		var meio: Vector3 = (pos_base[arestas[m * 4]] +
			pos_base[arestas[m * 4 + 1]]) * 0.5
		var k3: int = _chave_vec(meio)
		if mapa_pos.has(k3):
			(mapa_pos[k3] as PackedInt32Array).append(n + m)
		else:
			mapa_pos[k3] = PackedInt32Array([n + m])
	var solda: Array = []
	for k4: int in mapa_pos:
		var g: PackedInt32Array = mapa_pos[k4] as PackedInt32Array
		if g.size() > 1:
			solda.append(g)
	var topo: Dictionary = {"arestas": arestas, "idx": idx_novo, "solda": solda}
	_topo_subdiv[chave] = topo
	return topo


static func _chave_vec(p: Vector3) -> int:
	var qx: int = int(roundf(p.x * 4096.0)) + 8192
	var qy: int = int(roundf(p.y * 4096.0)) + 8192
	var qz: int = int(roundf(p.z * 4096.0)) + 8192
	return (qx << 30) | (qy << 15) | qz


## Deslocamento contínuo do cabelo (mechas + fio), em metros, função só
## da posição: duplicados de costura deslocam igual (sem fenda) e a
## mesma identidade gera o mesmo cabelo. É o que quebra o "capacete":
## a silhueta e o especular deixam de ser uma calota lisa.
static func _ruido_cabelo(p: Vector3, estilo: String, k: float) -> float:
	var angulo: float = atan2(p.x, p.z)
	match estilo:
		"cacheado":  # cachos: mechas curtas e volume irregular
			return k * (0.0042 * sin(angulo * 11.0 + p.y * 34.0
					+ sin(angulo * 5.0) * 2.0)
				+ 0.0024 * sin(p.x * 150.0 + 1.3) * sin(p.y * 140.0)
					* sin(p.z * 160.0))
		"comprido":  # mechas longas verticais
			return k * (0.0020 * sin(angulo * 6.0 + p.y * 12.0)
				+ 0.0011 * sin(angulo * 40.0 + p.y * 9.0))
		"curto", "coque":
			return k * (0.0009 * sin(angulo * 14.0 + p.y * 40.0)
				+ 0.0005 * sin(angulo * 60.0 + p.y * 55.0))
		"grisalho":  # fino e ralo: relevo baixo
			return k * (0.0014 * sin(angulo * 8.0 + p.y * 24.0)
				+ 0.0006 * sin(angulo * 48.0 + p.y * 50.0))
		_:  # social ondulado (Marley): ondas médias penteadas p/ trás
			return k * (0.0026 * sin(angulo * 6.0 + p.y * 16.0
					+ sin(angulo * 3.0) * 1.6)
				+ 0.0016 * sin(p.x * 64.0 + p.y * 38.0)
				+ 0.0007 * sin(angulo * 52.0 + p.y * 70.0))


static func _ruido_barba(p: Vector3, k: float) -> float:
	return k * (0.0016 * sin(p.x * 95.0 + p.y * 45.0)
		+ 0.0008 * sin(p.x * 170.0 - p.y * 80.0))


## Deslocamento fino pós-subdivisão (LOD perto), antes de recalcular
## normais: cabelo ganha mecha/fio na resolução do close e a pele da
## cabeça ganha micro-relevo (poro) em vez de plástico liso. Direção
## radial a partir do centro da cabeça — aproximação boa na calota e
## no rosto, amplitude de milímetros.
static func _deslocar_fino(pos: PackedVector3Array, tipo: String,
		ctx: Dictionary) -> void:
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var centro: Vector3 = ctx["centro_cabeca"] as Vector3
	var estilo: String = str(ctx["estilo"])
	var idade: float = float(ctx.get("idade", 0.15))
	var olho: Vector3 = ctx.get("olho", Vector3(0, altura * 0.93, 0.1))
	for i: int in pos.size():
		var p: Vector3 = pos[i]
		var disp: float = 0.0
		if tipo == "cabelo":
			disp = _ruido_cabelo(p, estilo, k) * 0.75
		elif tipo == "barba":
			disp = _ruido_barba(p, k) * 0.75
		elif tipo == "pele":
			if p.y < altura * 0.80:
				continue
			# Poro/microtextura + linhas da testa com a idade.
			disp = 0.00016 * k * sin(p.x * 420.0 + p.y * 360.0) \
				* sin(p.z * 390.0 - p.y * 300.0)
			var testa: float = clampf(1.0 - absf(p.y - olho.y - 0.065 * k)
				/ (0.028 * k), 0.0, 1.0) * clampf(p.z / (0.09 * k), 0.0, 1.0)
			disp -= 0.00035 * k * idade * testa \
				* (0.5 + 0.5 * sin((p.y - olho.y) * 300.0 / k))
		if disp == 0.0:
			continue
		var dir: Vector3 = p - centro
		var comp: float = dir.length()
		if comp < 0.001:
			continue
		pos[i] = p + dir / comp * disp


static func _subdividir(bruta: Dictionary, chave: String,
		pos_base: PackedVector3Array, tipo_fino: String = "",
		ctx: Dictionary = {}) -> Dictionary:
	var pos: PackedVector3Array = bruta["pos"] as PackedVector3Array
	var cor: PackedColorArray = bruta["cor"] as PackedColorArray
	var uv: PackedVector2Array = bruta["uv"] as PackedVector2Array
	var uv2: PackedVector2Array = bruta["uv2"] as PackedVector2Array
	var ossos: PackedInt32Array = bruta["ossos"] as PackedInt32Array
	var pesos: PackedFloat32Array = bruta["pesos"] as PackedFloat32Array
	var tan: PackedFloat32Array = bruta["tan"] as PackedFloat32Array
	var idx: PackedInt32Array = bruta["idx"] as PackedInt32Array
	var n: int = pos.size()
	var topo: Dictionary = _topologia_subdiv(chave, n, idx, pos_base)
	var arestas: PackedInt32Array = topo["arestas"] as PackedInt32Array
	var n_meios: int = arestas.size() / 4
	var pos2 := PackedVector3Array()
	pos2.resize(n + n_meios)
	var cor2 := PackedColorArray()
	cor2.resize(n + n_meios)
	var uv_2 := PackedVector2Array()
	uv_2.resize(n + n_meios)
	var uv2_2 := PackedVector2Array()
	uv2_2.resize(n + n_meios)
	var ossos2 := PackedInt32Array()
	ossos2.resize((n + n_meios) * 4)
	var pesos2 := PackedFloat32Array()
	pesos2.resize((n + n_meios) * 4)
	var tan2 := PackedFloat32Array()
	tan2.resize((n + n_meios) * 4)
	for i: int in n:
		pos2[i] = pos[i]
		cor2[i] = cor[i]
		uv_2[i] = uv[i]
		uv2_2[i] = uv2[i]
		for j: int in 4:
			ossos2[i * 4 + j] = ossos[i * 4 + j]
			pesos2[i * 4 + j] = pesos[i * 4 + j]
			tan2[i * 4 + j] = tan[i * 4 + j]
	for m: int in n_meios:
		var a: int = arestas[m * 4]
		var b: int = arestas[m * 4 + 1]
		var o1: int = arestas[m * 4 + 2]
		var o2: int = arestas[m * 4 + 3]
		var v: int = n + m
		if o2 >= 0:
			# Ponto de aresta de Loop: suaviza sem encolher a silhueta.
			pos2[v] = (pos[a] + pos[b]) * 0.375 + (pos[o1] + pos[o2]) * 0.125
		else:
			pos2[v] = (pos[a] + pos[b]) * 0.5
		cor2[v] = cor[a].lerp(cor[b], 0.5)
		uv_2[v] = (uv[a] + uv[b]) * 0.5
		uv2_2[v] = (uv2[a] + uv2[b]) * 0.5
		_mesclar_pesos(ossos, pesos, a, b, ossos2, pesos2, v)
		var tang_meio := Vector3(tan[a * 4] + tan[b * 4],
			tan[a * 4 + 1] + tan[b * 4 + 1], tan[a * 4 + 2] + tan[b * 4 + 2])
		if tang_meio.length() < 0.000001:
			tang_meio = Vector3(tan[a * 4], tan[a * 4 + 1], tan[a * 4 + 2])
		tang_meio = tang_meio.normalized()
		tan2[v * 4] = tang_meio.x
		tan2[v * 4 + 1] = tang_meio.y
		tan2[v * 4 + 2] = tang_meio.z
		tan2[v * 4 + 3] = tan[a * 4 + 3]
	var idx2: PackedInt32Array = topo["idx"] as PackedInt32Array
	if tipo_fino != "":
		_deslocar_fino(pos2, tipo_fino, ctx)
	var nor2: PackedVector3Array = _normais(pos2, idx2, topo["solda"] as Array)
	# Re-ortogonaliza a tangente interpolada contra a normal nova.
	for i2: int in pos2.size():
		var tang3 := Vector3(tan2[i2 * 4], tan2[i2 * 4 + 1], tan2[i2 * 4 + 2])
		tang3 = tang3 - nor2[i2] * nor2[i2].dot(tang3)
		if tang3.length() < 0.000001:
			tang3 = Vector3.RIGHT.cross(nor2[i2])
		tang3 = tang3.normalized()
		tan2[i2 * 4] = tang3.x
		tan2[i2 * 4 + 1] = tang3.y
		tan2[i2 * 4 + 2] = tang3.z
	return {"pos": pos2, "nor": nor2, "tan": tan2,
		"cor": cor2, "uv": uv_2, "uv2": uv2_2, "ossos": ossos2,
		"pesos": pesos2, "idx": idx2}


static func _mesclar_pesos(ossos: PackedInt32Array, pesos: PackedFloat32Array,
		a: int, b: int, ossos2: PackedInt32Array, pesos2: PackedFloat32Array,
		v: int) -> void:
	var ids: Array[int] = [0, 0, 0, 0]
	var ws: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var qtd: int = 0
	for fonte: int in 2:
		var origem: int = a if fonte == 0 else b
		for j: int in 4:
			var peso: float = pesos[origem * 4 + j] * 0.5
			if peso <= 0.0001:
				continue
			var osso: int = ossos[origem * 4 + j]
			var achou: int = -1
			for k: int in qtd:
				if ids[k] == osso:
					achou = k
					break
			if achou >= 0:
				ws[achou] += peso
			elif qtd < 4:
				ids[qtd] = osso
				ws[qtd] = peso
				qtd += 1
			else:
				var menor: int = 0
				for k2: int in 4:
					if ws[k2] < ws[menor]:
						menor = k2
				if peso > ws[menor]:
					ids[menor] = osso
					ws[menor] = peso
	var soma: float = 0.0
	for k3: int in qtd:
		soma += ws[k3]
	if soma <= 0.0:
		ossos2[v * 4] = 0
		pesos2[v * 4] = 1.0
		return
	for k4: int in 4:
		ossos2[v * 4 + k4] = ids[k4] if k4 < qtd else ids[0]
		pesos2[v * 4 + k4] = ws[k4] / soma if k4 < qtd else 0.0


# ----------------------------------------------------------------- camadas
## Roupa/cabelo/barba = camada deslocada da superfície real (folga da
## camada + suavização de tecido), como na versão web. ctx traz pos/nor do
## corpo já com morphs e escala, cores e opções resolvidas.
static func _camada(ctx: Dictionary, nome: String, zona: float,
		gap_k: float, suavizar: int) -> Dictionary:
	var d: Dictionary = ctx["dados"] as Dictionary
	var lay: Dictionary = (d["camadas"] as Dictionary)[nome] as Dictionary
	var ids: PackedInt32Array = lay["ids"] as PackedInt32Array
	var gap: PackedByteArray = lay["gap"] as PackedByteArray
	var tecido: PackedFloat32Array = lay["tecido"] as PackedFloat32Array
	var pos_corpo: PackedVector3Array = ctx["pos"] as PackedVector3Array
	var nor_corpo: PackedVector3Array = ctx["nor"] as PackedVector3Array
	var s: float = float(ctx["escala"])
	var altura: float = float(ctx["altura"])
	var estilo: String = str(ctx["estilo"])
	var n: int = ids.size()
	var pos := PackedVector3Array()
	pos.resize(n)
	var gaps := PackedFloat32Array()
	gaps.resize(n)
	for li: int in n:
		var v: int = ids[li]
		var g: float = float(gap[v]) / 1000.0 * s * gap_k
		if nome == "hair":
			if estilo == "social":  # topo com volume, lateral curta
				g *= 0.45 + 0.85 * clampf(nor_corpo[v].y, 0.0, 1.0)
			elif estilo == "cacheado":
				var ruido: float = sin(pos_corpo[v].x * 211.0 +
					pos_corpo[v].y * 167.0) * sin(pos_corpo[v].z * 197.0)
				g *= 1.0 + 0.45 * ruido
			elif estilo == "grisalho":  # entradas: frente recua e afina
				if pos_corpo[v].z > 0.045 * s and nor_corpo[v].y > 0.15:
					g *= 0.30
		elif nome == "long":
			var y_h: float = pos_corpo[v].y / altura
			var afina: float = clampf((y_h - 0.665) / 0.09, 0.25, 1.0) * \
				clampf((0.082 - absf(pos_corpo[v].x) / altura) / 0.02, 0.35, 1.0)
			g *= afina
		gaps[li] = g
		pos[li] = pos_corpo[v] + nor_corpo[v] * g
		if nome == "shoe":
			if pos[li].y < 0.030 * s:
				pos[li].y *= 0.30  # sola
			if pos[li].z > 0.125 * s:
				pos[li].z += 0.020 * s  # biqueira
	# Suavização de tecido: relaxa a camada p/ não imprimir o músculo.
	var adj: Array = lay["adj"] as Array
	for iteracao: int in suavizar:
		var novo := PackedVector3Array()
		novo.resize(n)
		for li2: int in n:
			var vizinhos: PackedInt32Array = adj[li2] as PackedInt32Array
			if vizinhos.is_empty():
				novo[li2] = pos[li2]
				continue
			var soma := Vector3.ZERO
			var qtd: int = 0
			# Borda (barra/manga/gola): suaviza só ao longo do contorno,
			# p/ arredondar o serrilhado dos triângulos sem encolher.
			var na_borda: bool = tecido[li2] >= 0.99
			for nb: int in vizinhos:
				if na_borda and tecido[nb] < 0.99:
					continue
				soma += pos[nb]
				qtd += 1
			if qtd == 0:
				novo[li2] = pos[li2]
				continue
			var lam: float = 0.45 if na_borda else \
				0.42 * (1.0 - tecido[li2] * 0.85)
			novo[li2] = pos[li2].lerp(soma / float(qtd), lam)
		pos = novo
	# Solda exata dos duplicados de costura (sem fenda).
	for grupo_v: Variant in lay["solda"] as Array:
		var grupo: PackedInt32Array = grupo_v as PackedInt32Array
		var soma2 := Vector3.ZERO
		for v2: int in grupo:
			soma2 += pos[v2]
		var media: Vector3 = soma2 / float(grupo.size())
		for v3: int in grupo:
			pos[v3] = media
	# A suavização não pode deixar a camada entrar na pele (costura das
	# costas/manga vazando): folga mínima ao longo da normal do corpo.
	for li4: int in n:
		var v5: int = ids[li4]
		var proj: float = (pos[li4] - pos_corpo[v5]).dot(nor_corpo[v5])
		var minimo: float = gaps[li4] * 0.85
		if proj < minimo:
			pos[li4] += nor_corpo[v5] * (minimo - proj)
	# Re-solda: o empurrão acima separa duplicados de costura (normais
	# diferentes) e abre a fenda no meio das costas/cabelo.
	for grupo2_v: Variant in lay["solda"] as Array:
		var grupo2: PackedInt32Array = grupo2_v as PackedInt32Array
		var soma3 := Vector3.ZERO
		for v6: int in grupo2:
			soma3 += pos[v6]
		var media2: Vector3 = soma3 / float(grupo2.size())
		for v7: int in grupo2:
			pos[v7] = media2
	if nome == "shoe":
		for li5: int in n:
			pos[li5].y = maxf(pos[li5].y, 0.001)  # sola no chão, não abaixo
	# Cabelo/barba: mechas (deslocamento contínuo), borda irregular
	# (linha do cabelo com pluma, não recorte de capacete) e penteado.
	if nome == "hair" or nome == "long" or nome == "beard" \
			or nome == "goatee":
		var k_cab: float = altura / 1.8
		for li6: int in n:
			var v8: int = ids[li6]
			var p6: Vector3 = pos[li6]
			var disp: float = (_ruido_barba(p6, k_cab) if nome == "beard"
				or nome == "goatee" else _ruido_cabelo(p6, estilo, k_cab))
			p6 += nor_corpo[v8] * disp * 0.55
			# Borda: parte dos vértices encosta na pele, parte fica —
			# a linha do cabelo/barba fica irregular como fio de verdade.
			var borda: float = clampf((tecido[li6] - 0.45) / 0.55, 0.0, 1.0)
			if borda > 0.0:
				var ang6: float = atan2(p6.x, p6.z)
				var onda_borda: float = 0.5 + 0.5 * sin(ang6 * 31.0
					+ p6.y * 47.0 + sin(ang6 * 13.0) * 2.0)
				var forca: float = 0.5 if nome == "hair" else 0.38
				p6 -= nor_corpo[v8] * gaps[li6] * forca * borda * onda_borda
				if nome == "long" and p6.y < altura * 0.80:
					# Pontas do comprido em comprimentos diferentes.
					p6.y += sin(ang6 * 23.0 + 1.7) * 0.014 * k_cab \
						* borda * borda
			if nome == "hair" and estilo == "social":
				# Topete penteado p/ trás + risca lateral suave.
				var topo: float = clampf(nor_corpo[v8].y, 0.0, 1.0)
				p6.z -= 0.007 * k_cab * topo * topo
				p6.y += 0.004 * k_cab * topo \
					* clampf(p6.z / (0.08 * k_cab), 0.0, 1.0)
				var risca: float = exp(-pow((p6.x - 0.030 * k_cab)
					/ (0.009 * k_cab), 2.0)) * topo
				p6 -= nor_corpo[v8] * 0.0016 * k_cab * risca
			pos[li6] = p6
		# Re-solda depois do deslocamento (duplicados já deslocam igual
		# por ser função da posição, mas a risca/borda usa normal do
		# corpo, que difere entre duplicados).
		for grupo3_v: Variant in lay["solda"] as Array:
			var grupo3: PackedInt32Array = grupo3_v as PackedInt32Array
			var soma4 := Vector3.ZERO
			for v9: int in grupo3:
				soma4 += pos[v9]
			var media3: Vector3 = soma4 / float(grupo3.size())
			for v10: int in grupo3:
				pos[v10] = media3
	var cor := PackedColorArray()
	cor.resize(n)
	var uv := PackedVector2Array()
	uv.resize(n)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	var ossos := PackedInt32Array()
	ossos.resize(n * 4)
	var pesos := PackedFloat32Array()
	pesos.resize(n * 4)
	var skin_idx: PackedByteArray = d["skin_idx"] as PackedByteArray
	var skin_w: PackedByteArray = d["skin_w"] as PackedByteArray
	var uv_base: PackedFloat32Array = d["uv"] as PackedFloat32Array
	for li3: int in n:
		var v4: int = ids[li3]
		cor[li3] = _cor_camada(ctx, nome, v4, pos_corpo[v4], tecido[li3]).srgb_to_linear()
		uv[li3] = Vector2(uv_base[v4 * 2], uv_base[v4 * 2 + 1])
		uv2[li3] = Vector2(tecido[li3], zona)
		for j: int in 4:
			ossos[li3 * 4 + j] = int(skin_idx[v4 * 4 + j])
			pesos[li3 * 4 + j] = float(skin_w[v4 * 4 + j]) / 255.0
		if nome == "long":
			# Cabelo comprido segue a cabeça em parte e atrasa no tronco.
			_peso_cabeca(ossos, pesos, li3, 0.55)
	var idx: PackedInt32Array = lay["idx"] as PackedInt32Array
	# Fios soltos baratos (3 tris cada) na borda/topo do cabelo: quebram
	# a silhueta de capacete e o vento do shader de tecido move as
	# pontas (uv2.x alto). Determinístico pela posição.
	if nome == "hair" or nome == "long":
		var fios: Dictionary = _fios_soltos(ctx, nome, pos, nor_corpo, ids,
			tecido)
		pos.append_array(fios["pos"] as PackedVector3Array)
		cor.append_array(fios["cor"] as PackedColorArray)
		uv.append_array(fios["uv"] as PackedVector2Array)
		uv2.append_array(fios["uv2"] as PackedVector2Array)
		ossos.append_array(fios["ossos"] as PackedInt32Array)
		pesos.append_array(fios["pesos"] as PackedFloat32Array)
		idx = idx.duplicate()
		idx.append_array(fios["idx"] as PackedInt32Array)
	var nor: PackedVector3Array = _normais(pos, idx, lay["solda"] as Array)
	return {"pos": pos, "nor": nor, "tan": _tangentes(pos, nor, uv, idx),
		"cor": cor, "uv": uv, "uv2": uv2, "ossos": ossos, "pesos": pesos,
		"idx": idx}


## Fios soltos apensados à camada de cabelo. Cada fio: base larga
## (2 vértices), meio (2) e ponta (1) = 3 tris, curvado pela gravidade
## (e enrolado no cacheado). Cor variada por fio, zona 4 no uv2.
static func _fios_soltos(ctx: Dictionary, nome: String,
		pos_camada: PackedVector3Array, nor_corpo: PackedVector3Array,
		ids: PackedInt32Array, tecido: PackedFloat32Array) -> Dictionary:
	var estilo: String = str(ctx["estilo"])
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var base_cor: Color = ctx["cabelo"] as Color
	var teto: int = 22
	var comp_min: float = 0.010
	var comp_max: float = 0.020
	match estilo:
		"cacheado":
			teto = 30
			comp_min = 0.008
			comp_max = 0.015
		"comprido":
			teto = 14 if nome == "hair" else 22
			comp_min = 0.014 if nome == "hair" else 0.020
			comp_max = 0.026 if nome == "hair" else 0.038
		"curto", "coque":
			teto = 10
			comp_min = 0.007
			comp_max = 0.013
		"grisalho":
			teto = 12
			comp_min = 0.010
			comp_max = 0.018
	var d: Dictionary = ctx["dados"] as Dictionary
	var skin_idx: PackedByteArray = d["skin_idx"] as PackedByteArray
	var skin_w: PackedByteArray = d["skin_w"] as PackedByteArray
	var uv_base: PackedFloat32Array = d["uv"] as PackedFloat32Array
	var pos := PackedVector3Array()
	var cor := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var idx := PackedInt32Array()
	var base_idx: int = pos_camada.size()
	var feitos: int = 0
	for li: int in ids.size():
		if feitos >= teto:
			break
		var v: int = ids[li]
		var p: Vector3 = pos_camada[li]
		var na_borda: bool = tecido[li] > 0.45
		var no_topo: bool = nor_corpo[v].y > 0.55 and nome == "hair"
		if not na_borda and not no_topo:
			continue
		var h: float = _hash01(p.x * 91.7, p.y * 57.3, p.z * 73.9)
		if h > 0.13:
			continue
		var h2: float = _hash01(p.y * 41.1, p.z * 97.7, p.x * 63.3)
		var fluxo := Vector3(signf(p.x) * 0.30, -0.55, -0.35)
		if p.z > 0.045 * k and nome == "hair":
			fluxo = Vector3(signf(p.x) * 0.15, -0.75, 0.30)  # franja
		if nome == "long":
			fluxo = Vector3(signf(p.x) * 0.35, -0.85, -0.15)
		var dir: Vector3 = (nor_corpo[v] * 0.45 + fluxo * 1.1
			+ Vector3(h - 0.5, h2 - 0.5, h * h2 - 0.25) * 0.3).normalized()
		var comp: float = lerpf(comp_min, comp_max, h2) * k
		var lado_v: Vector3 = dir.cross(nor_corpo[v])
		if lado_v.length() < 0.01:
			lado_v = dir.cross(Vector3.UP)
		lado_v = lado_v.normalized() * 0.00075 * k
		var enrolar := Vector3.ZERO
		if estilo == "cacheado":
			enrolar = lado_v * 6.0 * (h - 0.5)
		var p0: Vector3 = p - dir * 0.004 * k  # raiz dentro da camada
		var p1: Vector3 = p + dir * comp * 0.55 \
			+ Vector3(0, -0.18, 0) * comp * 0.55 + enrolar
		var p2: Vector3 = p + dir * comp \
			+ Vector3(0, -0.42, 0) * comp - enrolar * 0.6
		var vi: int = base_idx + pos.size()
		pos.append(p0 - lado_v)
		pos.append(p0 + lado_v)
		pos.append(p1 - lado_v * 0.55)
		pos.append(p1 + lado_v * 0.55)
		pos.append(p2)
		var tom: float = 0.8 + 0.55 * h
		var cor_fio := Color(base_cor.r * tom, base_cor.g * tom,
			base_cor.b * tom).srgb_to_linear()
		var cor_ponta: Color = cor_fio.lerp(
			Color(0.5, 0.45, 0.4).srgb_to_linear(), 0.18)
		cor.append(cor_fio)
		cor.append(cor_fio)
		cor.append(cor_fio)
		cor.append(cor_fio)
		cor.append(cor_ponta)
		var uv_p := Vector2(uv_base[v * 2], uv_base[v * 2 + 1])
		for j: int in 5:
			uv.append(uv_p)
			for b: int in 4:
				ossos.append(int(skin_idx[v * 4 + b]))
				pesos.append(float(skin_w[v * 4 + b]) / 255.0)
		uv2.append(Vector2(0.30, 4.0))
		uv2.append(Vector2(0.30, 4.0))
		uv2.append(Vector2(0.72, 4.0))
		uv2.append(Vector2(0.72, 4.0))
		uv2.append(Vector2(1.0, 4.0))
		idx.append_array(PackedInt32Array([vi, vi + 1, vi + 2,
			vi + 1, vi + 3, vi + 2, vi + 2, vi + 3, vi + 4]))
		feitos += 1
	return {"pos": pos, "cor": cor, "uv": uv, "uv2": uv2, "ossos": ossos,
		"pesos": pesos, "idx": idx}


static func _peso_cabeca(ossos: PackedInt32Array, pesos: PackedFloat32Array,
		v: int, fracao: float) -> void:
	var ids: Array[int] = [0, 0, 0, 0]
	var ws: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var qtd: int = 0
	for j: int in 4:
		var osso: int = ossos[v * 4 + j]
		var peso: float = pesos[v * 4 + j] * (1.0 - fracao)
		if osso == 2:
			peso += fracao
		var achou: int = -1
		for k: int in qtd:
			if ids[k] == osso:
				achou = k
				break
		if achou >= 0:
			ws[achou] += peso
		elif qtd < 4:
			ids[qtd] = osso
			ws[qtd] = peso
			qtd += 1
	var tem_cabeca: bool = false
	for k2: int in qtd:
		if ids[k2] == 2:
			tem_cabeca = true
	if not tem_cabeca:
		if qtd < 4:
			ids[qtd] = 2
			ws[qtd] = fracao
			qtd += 1
		else:
			var menor: int = 0
			for k3: int in 4:
				if ws[k3] < ws[menor]:
					menor = k3
			ids[menor] = 2
			ws[menor] = fracao
	var soma: float = 0.0
	for k4: int in qtd:
		soma += ws[k4]
	for k5: int in 4:
		ossos[v * 4 + k5] = ids[k5] if k5 < qtd else ids[0]
		pesos[v * 4 + k5] = ws[k5] / soma if k5 < qtd and soma > 0.0 else 0.0


static func _dobra(base: Color, p: Vector3) -> Color:
	var f: float = 0.94 + 0.06 * sin(p.x * 38.0 + p.y * 14.0) + \
		0.04 * sin(p.z * 44.0 - p.y * 20.0)
	return Color(base.r * f, base.g * f, base.b * f)


## Cor do fio com mechas coerentes (não ruído por vértice): mecha larga
## clareia/escurece em faixas ao redor da cabeça, fio fino modula por
## cima e o topo da mecha ganha brilho quente — é o que separa cabelo
## de calota pintada no close. Grisalho ganha mechas brancas; loiro,
## mechas claras e raiz mais escura.
static func _fio(base: Color, p: Vector3, mistura_pele: float,
		pele: Color, estilo: String = "social",
		altura: float = 1.8) -> Color:
	var angulo: float = atan2(p.x, p.z)
	if estilo == "beard" or estilo == "goatee":
		var mecha_b: float = 0.5 + 0.5 * sin(p.x * 90.0 + p.y * 35.0)
		var nb: float = 0.82 + 0.34 * mecha_b
		var cb := Color(base.r * nb, base.g * nb, base.b * nb)
		return cb.lerp(pele, mistura_pele) if mistura_pele > 0.0 else cb
	var mecha: float = 0.5 + 0.5 * sin(angulo * 6.0 + p.y * 16.0
		+ sin(angulo * 3.0) * 1.6)
	var fio: float = 0.5 + 0.5 * sin(angulo * 46.0 + p.y * 60.0)
	var n: float = 0.76 + 0.42 * mecha + 0.10 * (fio - 0.5)
	var c := Color(base.r * n, base.g * n, base.b * n)
	var brilho: Color = base.lerp(Color(1.0, 0.94, 0.82), 0.55)
	var mecha2: float = mecha * mecha
	c = c.lerp(brilho, mecha2 * mecha2 * 0.20)
	if estilo == "grisalho":
		c = c.lerp(Color(0.88, 0.88, 0.86), mecha2 * mecha * 0.30)
	elif base.get_luminance() > 0.45:  # loiro: mechas claras, raiz escura
		c = c.lerp(Color(0.96, 0.88, 0.66), mecha2 * mecha * 0.28)
		var raiz: float = clampf((p.y / altura - 0.86) / 0.10, 0.0, 1.0)
		c = c.lerp(base.darkened(0.35), raiz * 0.35)
	if estilo == "social":  # risca lateral mais escura
		var k: float = altura / 1.8
		var risca: float = exp(-pow((p.x - 0.030 * k) / (0.009 * k), 2.0))
		c = c.darkened(0.30 * risca
			* clampf((p.y / altura - 0.88) * 8.0, 0.0, 1.0))
	return c.lerp(pele, mistura_pele) if mistura_pele > 0.0 else c


static func _cor_camada(ctx: Dictionary, nome: String, v: int,
		p: Vector3, peso_tecido: float = 0.0) -> Color:
	var s: float = float(ctx["escala"])
	match nome:
		"shirt":
			var camisa: Color = ctx["camisa"] as Color
			if bool(ctx["botoes"]) and absf(p.x) < 0.012 * s and \
					p.z > 0.09 * s and p.y > 0.52 * float(ctx["altura"]):
				return camisa.darkened(0.45)
			return _dobra(camisa, p)
		"pants":
			# Bota: cano pintado na própria calça (segue a canela exata).
			if str(ctx["calcado"]) == "bota" and \
					p.y < 0.145 * float(ctx["altura"]):
				return _dobra(ctx["cor_calcado"] as Color, p)
			return _dobra(ctx["calca"] as Color, p)
		"belt":
			if absf(p.x) < 0.022 * s and p.z > 0.08 * s and \
					p.y > 0.52 * float(ctx["altura"]):
				return Color(0.55, 0.47, 0.33)  # fivela
			return Color(0.20, 0.14, 0.09)
		"shoe":
			var calcado: Color = ctx["cor_calcado"] as Color
			var f: float = 0.72 if p.z > 0.13 * s else \
				(0.5 if p.y < 0.03 * s else 1.0)
			return Color(calcado.r * f, calcado.g * f, calcado.b * f)
		"hair", "long":
			# Borda do cabelo mistura com a pele (linha do cabelo com
			# pluma, não capacete recortado). Curto/grisalho são ralos:
			# a pele aparece mais na borda.
			var estilo_c: String = str(ctx["estilo"])
			var pluma: float = 0.42
			if estilo_c == "curto" or estilo_c == "coque":
				pluma = 0.62
			elif estilo_c == "grisalho":
				pluma = 0.58
			elif estilo_c == "cacheado":
				pluma = 0.30
			return _fio(ctx["cabelo"] as Color, p,
				pow(peso_tecido, 1.5) * pluma, ctx["pele"] as Color,
				estilo_c, float(ctx["altura"]))
		"beard", "goatee":
			return _fio(ctx["cabelo"] as Color, p,
				0.10 + pow(peso_tecido, 1.5) * 0.42, ctx["pele"] as Color,
				nome, float(ctx["altura"]))
	return Color.WHITE


# --------------------------------------------------------------- materiais
## Materiais cacheados e reusados entre personagens (antes cada montar
## criava ~12 materiais novos). Quem recebe reafirma o cull_mode: a
## auditoria do otimizacao.gd pode ter mexido no material compartilhado.
static func _material(rugosidade: float, cull_desligado: bool,
		especular: float = 0.5) -> StandardMaterial3D:
	var chave: String = "v_%0.3f_%s_%0.3f" % [rugosidade,
		str(cull_desligado), especular]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rugosidade
	m.metallic = 0.0
	m.metallic_specular = especular
	if cull_desligado:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cache_materiais[chave] = m
	return m


static func _material_cor(cor: Color, rugosidade: float,
		metalico: float = 0.0, emissivo: float = 0.0) -> StandardMaterial3D:
	var chave: String = "c_%s_%0.3f_%0.3f_%0.3f" % [cor.to_html(),
		rugosidade, metalico, emissivo]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	if emissivo > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissivo
	_cache_materiais[chave] = m
	return m


## Primitiva do rosto cacheada por parâmetros quantizados: personagens
## de altura parecida reusam a mesma SphereMesh/CapsuleMesh/etc.
## Retorna [mesh, tris] (tris contado 1x, não a cada montar).
static func _primitiva(chave: String, fabrica: Callable) -> Array:
	if _cache_primitivas.has(chave):
		return _cache_primitivas[chave] as Array
	var mesh: Mesh = fabrica.call() as Mesh
	var entrada: Array = [mesh, _tris_mesh(mesh)]
	_cache_primitivas[chave] = entrada
	return entrada


static func _tris_mesh(mesh: Mesh) -> int:
	if mesh is ArrayMesh:
		var total: int = 0
		var am: ArrayMesh = mesh as ArrayMesh
		for superficie: int in am.get_surface_count():
			var arrays: Array = am.surface_get_arrays(superficie)
			total += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		return total
	if mesh is PrimitiveMesh:
		var arrays2: Array = (mesh as PrimitiveMesh).get_mesh_arrays()
		var idx_v: Variant = arrays2[Mesh.ARRAY_INDEX]
		if idx_v is PackedInt32Array:
			return (idx_v as PackedInt32Array).size() / 3
		return (arrays2[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return 0


static func _peca(pai: Node3D, nome: String, mesh: Mesh, material: Material,
		posicao: Vector3, escala_peca: Vector3 = Vector3.ONE,
		rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	if material != null:
		mi.material_override = material
	mi.position = posicao
	mi.scale = escala_peca
	mi.rotation = rotacao
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


# ------------------------------------------------------------------ montar
static func _ponto(bruto: Variant, s: float, min_y: float,
		ombro_k: float) -> Vector3:
	var a: Array = bruto as Array
	return Vector3(float(a[0]) * s * ombro_k, (float(a[1]) - min_y) * s,
		float(a[2]) * s)


static func montar(opcoes: Dictionary) -> Dictionary:
	var d: Dictionary = _carregar()
	var nv: int = int(d["nv"])
	var altura: float = clampf(_num(opcoes, "altura", 1.78), 1.2, 2.2)
	var feminino: bool = _bool(opcoes, "feminino", false)
	var contaminado: bool = _bool(opcoes, "contaminado", false)
	var pele: Color = _cor(opcoes, "pele", Color(0.72, 0.52, 0.4))
	var camisa: Color = _cor(opcoes, "camisa", Color(0.23, 0.27, 0.31))
	var calca: Color = _cor(opcoes, "calca", Color(0.16, 0.19, 0.27))
	var cabelo: Color = _cor(opcoes, "cabelo", Color(0.09, 0.06, 0.04))
	var cor_olhos: Color = _cor(opcoes, "olhos", Color(0.23, 0.16, 0.09))
	var largura: float = clampf(_num(opcoes, "largura", 1.0), 0.6, 1.6)
	var volume: float = clampf(_num(opcoes, "volume", largura), 0.6, 1.6)
	var cavanhaque: bool = _bool(opcoes, "cavanhaque", false)
	var barba: bool = _bool(opcoes, "barba", false)
	var oculos: bool = _bool(opcoes, "oculos", false)
	var cinto: bool = _bool(opcoes, "cinto", true)
	var botoes: bool = _bool(opcoes, "botoes", false)
	var postura: float = clampf(_num(opcoes, "postura", 0.0), 0.0, 1.0)
	var calcado: String = str(opcoes.get("calcado", "tenis"))
	var cor_calcado: Color = _cor(opcoes, "cor_calcado",
		Color(0.23, 0.25, 0.27) if calcado == "tenis" else Color(0.29, 0.20, 0.14))
	var lod: String = str(opcoes.get("lod", "medio"))
	if lod != "perto" and lod != "longe":
		lod = "medio"
	var estilo: String = str(opcoes.get("estilo_cabelo", ""))
	if estilo == "":
		if feminino:
			estilo = "comprido"
		elif barba and cabelo.get_luminance() > 0.5:
			estilo = "grisalho"
		elif barba:
			estilo = "curto"
		else:
			estilo = "social"
	var idade: float = clampf(_num(opcoes, "idade",
		0.85 if estilo == "grisalho" else 0.15), 0.0, 1.0)
	var etnia_afr: float = clampf(_num(opcoes, "etnia_afr", 0.38), 0.0, 1.0)
	var etnia_asi: float = clampf(_num(opcoes, "etnia_asi", 0.15), 0.0, 1.0)
	if estilo == "grisalho":
		cabelo = cabelo.lerp(Color(0.72, 0.72, 0.70), 0.7)
	var lum: float = pele.get_luminance()
	pele = pele.lerp(Color(lum, lum, lum), 0.14)
	if contaminado:
		pele = pele.lerp(Color(0.54, 0.58, 0.39), 0.35)

	# ----- cache de montagem (identidade + LOD) -----
	# Acerto pula morphs/posições/normais/construção: só esqueleto,
	# instâncias e rosto são refeitos (são por personagem). É o que
	# torna a troca de LOD do orçamento barata depois da 1ª vez.
	var barriga: float = _num(opcoes, "barriga",
		clampf((volume - 1.04) * 1.7, 0.0, 0.7))
	var ombro_k: float = 1.0 + ((_num(opcoes, "ombros", 1.0) - 1.0) * 0.85 +
		(largura - 1.0) * 0.25)
	var sombra_leve: bool = _bool(opcoes, "sombra_leve", true)
	var chave_cache: String = str([lod, altura, pele.to_html(),
		camisa.to_html(), calca.to_html(), cabelo.to_html(), volume,
		largura, feminino, estilo, barba, cavanhaque, cinto, calcado,
		cor_calcado.to_html(), idade, etnia_afr, etnia_asi, contaminado,
		barriga, botoes, _num(opcoes, "ombros", 1.0)])
	var meshes: Dictionary = {}
	var tris: Dictionary = {"corpo": 0, "roupa": 0, "cabelo": 0}
	var sombra_mesh: Mesh = null
	var tris_sombra: int = 0
	var s: float = 1.0
	var min_y: float = 0.0
	var altura_real: float = altura
	if _cache_malhas.has(chave_cache):
		_cache_acertos += 1
		var guardado: Dictionary = _cache_malhas[chave_cache] as Dictionary
		_cache_malhas.erase(chave_cache)  # LRU: reinsere no fim
		_cache_malhas[chave_cache] = guardado
		meshes = guardado["meshes"] as Dictionary
		tris = (guardado["tris"] as Dictionary).duplicate()
		sombra_mesh = guardado["sombra_mesh"] as Mesh
		tris_sombra = int(guardado["tris_sombra"])
		s = float(guardado["escala"])
		min_y = float(guardado["min_y"])
		altura_real = float(guardado["altura_real"])
	else:
		_cache_falhas += 1
		# ----- morphs de identidade (sexo/idade/músculo/peso/etnia) -----
		var sexo: String = "F" if feminino else "M"
		var gordura_k: float = clampf((volume - 1.0) * 1.5
			+ barriga * 0.95, 0.0, 1.0)
		var magro_k: float = 0.55 if contaminado else \
			clampf((0.985 - volume) * 2.3, 0.0, 0.85)
		var musculo_k: float = clampf(0.58 - barriga * 0.75 - idade * 0.38
			+ (volume - 1.0) * 0.35, 0.04, 0.78) \
			* (0.55 if feminino else 1.0) * (0.35 if contaminado else 1.0)
		var velho_k: float = clampf(idade * 1.15 - 0.06, 0.0, 1.0)
		var mistura: Array = [
			["female" if feminino else "male", 1.0],
			["old" + sexo, velho_k], ["muscle" + sexo, musculo_k],
			["fat" + sexo, gordura_k], ["thin" + sexo, magro_k],
			["afr" + sexo, etnia_afr], ["asi" + sexo, etnia_asi],
		]
		var pos := PackedFloat32Array()
		pos.append_array(d["pos"] as PackedFloat32Array)
		var morphs: Dictionary = d["morphs"] as Dictionary
		for item_v: Variant in mistura:
			var item: Array = item_v as Array
			var peso_m: float = float(item[1])
			if peso_m <= 0.001:
				continue
			var delta: PackedFloat32Array = \
				morphs[str(item[0])] as PackedFloat32Array
			for i: int in nv * 3:
				pos[i] += delta[i] * peso_m
		min_y = 1e9
		var max_y: float = -1e9
		for i2: int in nv:
			min_y = minf(min_y, pos[i2 * 3 + 1])
			max_y = maxf(max_y, pos[i2 * 3 + 1])
		s = altura / (max_y - min_y)
		var skin_idx0: PackedByteArray = d["skin_idx"] as PackedByteArray
		var pos_v := PackedVector3Array()
		pos_v.resize(nv)
		for i3: int in nv:
			var osso0: int = int(skin_idx0[i3 * 4])
			var xk: float = ombro_k if osso0 == 1 or osso0 == 2 \
				or osso0 == 3 or osso0 == 6 else \
				(1.0 + (ombro_k - 1.0) * 0.4 if osso0 == 0 else 1.0)
			pos_v[i3] = Vector3(pos[i3 * 3] * s * xk,
				(pos[i3 * 3 + 1] - min_y) * s, pos[i3 * 3 + 2] * s)
		altura_real = (max_y - min_y) * s
		var idx_corpo: PackedInt32Array = d["idx"] as PackedInt32Array
		var nor_corpo: PackedVector3Array = _normais(pos_v, idx_corpo,
			d["solda_corpo"] as Array)
		var landmarks0: Dictionary = d["landmarks"] as Dictionary
		var olho0: Vector3 = _ponto(
			(landmarks0["joint-l-eye"] as Dictionary)[
				"female" if feminino else "male"], s, min_y, ombro_k)
		var ctx: Dictionary = {
			"dados": d, "pos": pos_v, "nor": nor_corpo, "escala": s,
			"altura": altura, "estilo": estilo, "pele": pele,
			"camisa": camisa, "calca": calca, "cabelo": cabelo,
			"calcado": calcado, "cor_calcado": cor_calcado,
			"botoes": botoes, "idade": idade, "olho": olho0,
			"centro_cabeca": Vector3(0.0, olho0.y + 0.015 * s,
				olho0.z - 0.075 * s),
		}
		# ----- partes da malha -----
		var partes: Dictionary = {"corpo": [], "roupa": [], "cabelo": []}
		var brutas_cabelo: Array = []  # resolução média, p/ o proxy
		if lod == "longe":
			(partes["corpo"] as Array).append(
				[_malha_longe(ctx, estilo, barba, cavanhaque, cinto,
					contaminado), "far", ""])
		else:
			(partes["corpo"] as Array).append(
				[_malha_corpo(ctx, contaminado, estilo, barba, cavanhaque,
					cinto), "corpo", "pele"])
			(partes["roupa"] as Array).append(
				[_camada(ctx, "shirt", 1.0, 1.5, 4), "shirt", ""])
			(partes["roupa"] as Array).append(
				[_camada(ctx, "pants", 2.0, 1.28, 2), "pants", ""])
			if cinto:
				(partes["roupa"] as Array).append(
					[_camada(ctx, "belt", 3.0, 0.85, 1), "belt", ""])
			(partes["roupa"] as Array).append(
				[_camada(ctx, "shoe",
					3.0, 2.3 if calcado == "bota" else 1.9, 3), "shoe", ""])
			if estilo != "careca":
				var gap_cabelo: float = 1.05
				match estilo:
					"cacheado":
						gap_cabelo = 1.3
					"comprido":
						gap_cabelo = 1.0
					"curto", "coque":
						gap_cabelo = 0.85
					"grisalho":
						gap_cabelo = 0.7
				var bruta_hair: Dictionary = _camada(ctx, "hair", 4.0,
					gap_cabelo, 0 if estilo == "cacheado" else 1)
				(partes["cabelo"] as Array).append(
					[bruta_hair, "hair", "cabelo"])
				brutas_cabelo.append(bruta_hair)
				if estilo == "comprido":
					var bruta_long: Dictionary = _camada(ctx, "long",
						4.0, 0.85, 3)
					(partes["cabelo"] as Array).append(
						[bruta_long, "long", "cabelo"])
					brutas_cabelo.append(bruta_long)
			if not feminino and (barba or cavanhaque):
				var nome_barba: String = "beard" if barba else "goatee"
				(partes["cabelo"] as Array).append(
					[_camada(ctx, nome_barba, 4.0,
						1.0 if barba else 0.8, 1), nome_barba, "barba"])
		for categoria: String in partes:
			var lista: Array = partes[categoria] as Array
			if lista.is_empty():
				continue
			var brutas: Array = []
			for parte_v: Variant in lista:
				var parte: Array = parte_v as Array
				var bruta: Dictionary = parte[0] as Dictionary
				if lod == "perto":
					bruta = _subdividir(bruta, str(parte[1]),
						bruta["pos"] as PackedVector3Array,
						str(parte[2]), ctx)
				brutas.append(bruta)
			var fundida: Dictionary = _fundir(brutas)
			meshes[categoria] = _para_array_mesh(fundida)
			tris[categoria] = (fundida["idx"] as PackedInt32Array).size() / 3
		# ----- proxy de sombra (malha far + cabelo médio) -----
		if lod == "longe":
			sombra_mesh = meshes["corpo"] as Mesh
			tris_sombra = int(tris["corpo"])
		else:
			var partes_proxy: Array = [_malha_proxy(ctx)]
			partes_proxy.append_array(brutas_cabelo)
			var fundida_proxy: Dictionary = _fundir(partes_proxy)
			sombra_mesh = _para_array_mesh(fundida_proxy)
			tris_sombra = (fundida_proxy["idx"] as PackedInt32Array).size() / 3
		var tris_entrada: int = int(tris["corpo"]) + int(tris["roupa"]) \
			+ int(tris["cabelo"]) + tris_sombra
		_cache_malhas[chave_cache] = {"meshes": meshes,
			"tris": tris.duplicate(), "sombra_mesh": sombra_mesh,
			"tris_sombra": tris_sombra, "escala": s, "min_y": min_y,
			"altura_real": altura_real, "tris_entrada": tris_entrada}
		_cache_tris += tris_entrada
		while _cache_tris > CACHE_TRIS_MAX and _cache_malhas.size() > 1:
			var velha: String = str(_cache_malhas.keys()[0])
			_cache_tris -= int((_cache_malhas[velha] as Dictionary)[
				"tris_entrada"])
			_cache_malhas.erase(velha)

	# ----- juntas / esqueleto / skin -----
	var joints: Dictionary = d["joints"] as Dictionary
	var sexo_junta: String = "female" if feminino else "male"
	var pos_osso: Array[Vector3] = []
	pos_osso.resize(35)
	var pais: Array[int] = []
	pais.resize(35)
	var ossos: Dictionary = {}
	var juntas: Dictionary = {}
	for i4: int in 15:
		pais[i4] = PAIS[i4]
		ossos[NOMES_OSSO[i4]] = i4
		if i4 == 1:
			pos_osso[i4] = pos_osso[0] + Vector3(0.0, 0.055 * s, -0.004 * s)
		else:
			var junta_bruta: Dictionary = joints[JUNTAS_JSON[i4]] as Dictionary
			pos_osso[i4] = _ponto(junta_bruta[sexo_junta], s, min_y, ombro_k)
		juntas[NOMES_OSSO[i4]] = pos_osso[i4]
	var dedos: Dictionary = d["fingers"] as Dictionary
	for lado: int in 2:  # 0 esquerdo (-X, "r" do JSON), 1 direito (+X, "l")
		var sufixo: String = "_e" if lado == 0 else "_d"
		var base_osso: int = 15 if lado == 0 else 25
		var pulso: int = 5 if lado == 0 else 8
		var dedos_lado: Dictionary = dedos["r" if lado == 0 else "l"] as Dictionary
		var nomes_json: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
		for fi: int in 5:
			var pts: Array = dedos_lado[nomes_json[fi]] as Array
			var idx_base: int = base_osso + fi * 2
			pos_osso[idx_base] = _ponto(pts[0], s, min_y, ombro_k)
			pos_osso[idx_base + 1] = _ponto(pts[1], s, min_y, ombro_k)
			pais[idx_base] = pulso
			pais[idx_base + 1] = idx_base
			ossos[NOMES_DEDOS[fi] + sufixo] = idx_base
			ossos[NOMES_DEDOS[fi] + sufixo + "_meio"] = idx_base + 1
			juntas[NOMES_DEDOS[fi] + sufixo] = pos_osso[idx_base]
			juntas[NOMES_DEDOS[fi] + sufixo + "_meio"] = pos_osso[idx_base + 1]

	var raiz := Node3D.new()
	raiz.name = "CorpoHumano"
	var esqueleto := Skeleton3D.new()
	esqueleto.name = "Esqueleto"
	raiz.add_child(esqueleto)
	for i5: int in 35:
		var nome_osso: String = ""
		for chave: String in ossos:
			if int(ossos[chave]) == i5:
				nome_osso = chave
				break
		esqueleto.add_bone(nome_osso)
	for i6: int in 35:
		if pais[i6] >= 0:
			esqueleto.set_bone_parent(i6, pais[i6])
		var origem: Vector3 = pos_osso[i6] - \
			(pos_osso[pais[i6]] if pais[i6] >= 0 else Vector3.ZERO)
		esqueleto.set_bone_rest(i6, Transform3D(Basis.IDENTITY, origem))
	# No Godot a pose NÃO herda o rest sozinha: sem isto a malha colapsa
	# p/ a origem. reset_bone_poses() põe pose = rest (posição da junta,
	# rotação identidade) — daí set_bone_pose_rotation(euler) é a pose
	# procedural nas convenções documentadas no topo.
	esqueleto.reset_bone_poses()
	if postura > 0.0:
		esqueleto.set_bone_pose_rotation(0,
			Quaternion.from_euler(Vector3(0.05 * postura, 0.0, 0.0)))
		esqueleto.set_bone_pose_rotation(1,
			Quaternion.from_euler(Vector3(0.20 * postura, 0.0, 0.0)))
		esqueleto.set_bone_pose_rotation(2,
			Quaternion.from_euler(Vector3(0.12 * postura, 0.0, 0.0)))
	var skin := Skin.new()
	skin.bind_count = 35
	for i7: int in 35:
		skin.set_bind_bone(i7, i7)
		skin.set_bind_pose(i7, Transform3D(Basis.IDENTITY, -pos_osso[i7]))

	var malhas: Array[MeshInstance3D] = []
	var malhas_sombra: Array[MeshInstance3D] = []
	var mat_roupa: Material = opcoes.get("material_roupa") as Material
	var mat_cabelo: Material = opcoes.get("material_cabelo") as Material
	var materiais: Dictionary = {
		# Pele: rugosidade menor + especular contido (sem plástico).
		"corpo": _material(0.56, false, 0.38),
		"roupa": mat_roupa if mat_roupa != null else _material(0.92, true),
		"cabelo": mat_cabelo if mat_cabelo != null else _material(0.62, true),
	}
	# Sombra leve: visível não projeta, proxy far projeta (ver topo).
	var usar_proxy: bool = sombra_leve and lod != "longe" \
		and sombra_mesh != null
	for categoria2: String in ["corpo", "roupa", "cabelo"]:
		if not meshes.has(categoria2):
			continue
		var mi := MeshInstance3D.new()
		mi.name = categoria2.capitalize()
		mi.mesh = meshes[categoria2] as Mesh
		mi.material_override = materiais[categoria2] as Material
		mi.skeleton = NodePath("../Esqueleto")
		mi.skin = skin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
			if usar_proxy else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.custom_aabb = AABB(Vector3(-1.3, -0.15, -1.3),
			Vector3(2.6, altura + 0.7, 2.6))
		raiz.add_child(mi)
		malhas.append(mi)
	if usar_proxy:
		var proxy := MeshInstance3D.new()
		proxy.name = "SombraProxy"
		proxy.mesh = sombra_mesh
		proxy.material_override = _material(0.9, true)
		proxy.skeleton = NodePath("../Esqueleto")
		proxy.skin = skin
		proxy.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		proxy.custom_aabb = AABB(Vector3(-1.3, -0.15, -1.3),
			Vector3(2.6, altura + 0.7, 2.6))
		raiz.add_child(proxy)
		malhas_sombra.append(proxy)
	else:
		# Sem proxy quem projeta é o visível: tris_sombra = visível
		# (longe já vem certo do cache; perto/medio sem sombra_leve não).
		if lod != "longe":
			tris_sombra = int(tris["corpo"]) + int(tris["roupa"]) \
				+ int(tris["cabelo"])

	# ----- rosto/acessórios presos ao osso da cabeça -----
	var anexo := BoneAttachment3D.new()
	anexo.name = "CabecaAnexo"
	anexo.bone_name = "cabeca"
	esqueleto.add_child(anexo)
	var landmarks: Dictionary = d["landmarks"] as Dictionary
	var olho_bruto: Dictionary = landmarks["joint-l-eye"] as Dictionary
	var olho_d: Vector3 = _ponto(olho_bruto[sexo_junta], s, min_y, ombro_k)
	var pescoco: Vector3 = pos_osso[2]
	var seg: int = 20 if lod == "perto" else (8 if lod == "longe" else 14)
	var detalhe_rosto: bool = lod != "longe"  # longe: sem peças finas
	var olhos: Array = []
	var tris_rosto: int = 0
	var sq: float = snappedf(s, 0.01)  # quantiza p/ reusar primitivas
	var esclera_cor: Color = Color(0.92, 0.90, 0.84) if not contaminado \
		else Color(0.78, 0.72, 0.52)
	var iris_cor: Color = cor_olhos.lerp(
		Color(cor_olhos.get_luminance(), cor_olhos.get_luminance(),
			cor_olhos.get_luminance()), 0.28).darkened(0.12)
	if contaminado:
		iris_cor = iris_cor.lerp(Color(0.75, 0.72, 0.45), 0.55)
	var cor_sobrancelha: Color = cabelo.lerp(pele, 0.07)
	if cabelo.get_luminance() > 0.5 and estilo != "grisalho":
		cor_sobrancelha = Color(0.42, 0.31, 0.19)  # loira: sobrancelha escura
	for lado2: int in 2:
		var sinal: float = -1.0 if lado2 == 0 else 1.0
		var olho_no := Node3D.new()
		olho_no.name = "OlhoE" if lado2 == 0 else "OlhoD"
		# Globo recuado e um tico acima: antes saltava da órbita e a
		# íris ficava baixa, com crescente branco em cima.
		olho_no.position = Vector3(sinal * olho_d.x, olho_d.y + 0.0015 * s,
			olho_d.z - 0.007 * s) - pescoco
		anexo.add_child(olho_no)
		olhos.append(olho_no)
		var raio_olho: float = 0.0119 * s
		var esfera: Array = _primitiva("esfera_%0.4f_%d" % [0.0119 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0119 * sq
				m.height = 0.0238 * sq
				m.radial_segments = seg
				m.rings = maxi(6, seg / 2)
				return m)
		tris_rosto += int(esfera[1])
		_peca(olho_no, "Esclera", esfera[0] as Mesh,
			_material_cor(esclera_cor, 0.12),
			Vector3.ZERO, Vector3(1.0, 0.96, 0.94))
		if detalhe_rosto:
			# Anel limbal escuro atrás da íris (profundidade no close).
			var limbal: Array = _primitiva("esfera_%0.4f_%d" % [0.0066 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0066 * sq
					m.height = 0.0132 * sq
					m.radial_segments = seg
					m.rings = maxi(6, seg / 2)
					return m)
			tris_rosto += int(limbal[1])
			_peca(olho_no, "Limbal", limbal[0] as Mesh,
				_material_cor(iris_cor.darkened(0.55), 0.2),
				Vector3(0.0, 0.0, raio_olho * 0.76), Vector3(1.0, 1.0, 0.32))
		var iris: Array = _primitiva("esfera_%0.4f_%d" % [0.0059 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0059 * sq
				m.height = 0.0118 * sq
				m.radial_segments = seg
				m.rings = maxi(6, seg / 2)
				return m)
		tris_rosto += int(iris[1])
		_peca(olho_no, "Iris", iris[0] as Mesh,
			_material_cor(iris_cor, 0.10),
			Vector3(0.0, 0.0, raio_olho * 0.82), Vector3(1.0, 1.0, 0.35))
		var pupila: Array = _primitiva("esfera_%0.4f_%d" % [0.0025 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0025 * sq
				m.height = 0.0050 * sq
				m.radial_segments = maxi(8, seg - 4)
				m.rings = 6
				return m)
		tris_rosto += int(pupila[1])
		_peca(olho_no, "Pupila", pupila[0] as Mesh,
			_material_cor(Color(0.02, 0.02, 0.02), 0.12),
			Vector3(0.0, 0.0, raio_olho * 0.97), Vector3(1.0, 1.0, 0.3))
		if detalhe_rosto:
			# Brilho de vida (catchlight): pontinho emissivo no canto
			# superior da íris; pisca junto porque mora no nó do olho.
			var brilho: Array = _primitiva("esfera_%0.4f_8" % (0.0016 * sq),
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0016 * sq
					m.height = 0.0032 * sq
					m.radial_segments = 8
					m.rings = 4
					return m)
			tris_rosto += int(brilho[1])
			_peca(olho_no, "BrilhoOlho", brilho[0] as Mesh,
				_material_cor(Color(1.0, 0.99, 0.96), 0.1, 0.0, 1.4),
				Vector3(-0.0032 * s, 0.0038 * s, raio_olho * 1.0),
				Vector3(1.0, 1.0, 0.3))
		if detalhe_rosto:
			# Pálpebra superior: calota de pele sobre o topo do globo.
			# Dentro do nó do olho, o piscar (scale.y) a traz p/ baixo.
			var palpebra: Array = _primitiva(
				"esfera_%0.4f_%d" % [0.0126 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0126 * sq
					m.height = 0.0252 * sq
					m.radial_segments = seg
					m.rings = maxi(6, seg / 2)
					return m)
			tris_rosto += int(palpebra[1])
			_peca(olho_no, "Palpebra", palpebra[0] as Mesh,
				_material_cor(pele.darkened(0.07), 0.6),
				Vector3(0.0, 0.0095 * s, -0.0018 * s),
				Vector3(1.06, 0.50, 0.92))
		# Sobrancelha em 2 trechos com arco (fora do nó do olho p/ não
		# achatar ao piscar): interna sobe, externa cai.
		var raio_sob: float = (0.0026 if feminino else 0.0032) * sq
		var sob_interna: Array = _primitiva(
			"capsula_%0.4f_%0.4f" % [raio_sob, 0.026 * sq],
			func() -> Mesh:
				var m := CapsuleMesh.new()
				m.radius = raio_sob
				m.height = 0.026 * sq
				m.radial_segments = 8
				m.rings = 3
				return m)
		var sob_externa: Array = _primitiva(
			"capsula_%0.4f_%0.4f" % [raio_sob * 0.82, 0.028 * sq],
			func() -> Mesh:
				var m := CapsuleMesh.new()
				m.radius = raio_sob * 0.82
				m.height = 0.028 * sq
				m.radial_segments = 8
				m.rings = 3
				return m)
		tris_rosto += int(sob_interna[1]) + (int(sob_externa[1]) if detalhe_rosto else 0)
		var mat_sob: Material = _material_cor(cor_sobrancelha, 0.85)
		_peca(anexo, "SobrancelhaE" if lado2 == 0 else "SobrancelhaD",
			sob_interna[0] as Mesh, mat_sob,
			Vector3(sinal * (olho_d.x - 0.009 * s), olho_d.y + 0.0215 * s,
				olho_d.z + 0.013 * s) - pescoco,
			Vector3(1.0, 1.0, 0.5),
			Vector3(0.0, sinal * -0.12, PI / 2.0 - sinal * 0.16))
		if detalhe_rosto:
			_peca(anexo, "SobrancelhaExtE" if lado2 == 0 else "SobrancelhaExtD",
				sob_externa[0] as Mesh, mat_sob,
				Vector3(sinal * (olho_d.x + 0.014 * s), olho_d.y + 0.0210 * s,
					olho_d.z + 0.011 * s) - pescoco,
				Vector3(1.0, 1.0, 0.5),
				Vector3(0.0, sinal * -0.30, PI / 2.0 + sinal * 0.30))
	var boca := Node3D.new()
	boca.name = "Boca"
	boca.position = Vector3(0.0, olho_d.y - 0.064 * s, olho_d.z + 0.008 * s) \
		- pescoco
	anexo.add_child(boca)
	# Lábios em duas peças + linha da boca: antes era uma esfera
	# achatada que lia como borrão vermelho no close.
	var cor_labio: Color = Color(0.52, 0.28, 0.26).lerp(pele, 0.58)
	if contaminado:
		cor_labio = cor_labio.lerp(Color(0.4, 0.42, 0.3), 0.4)
	var labio_sup: Array = _primitiva("esfera_%0.4f_%d" % [0.0135 * sq, seg],
		func() -> Mesh:
			var m := SphereMesh.new()
			m.radius = 0.0135 * sq
			m.height = 0.027 * sq
			m.radial_segments = seg
			m.rings = maxi(6, seg / 2)
			return m)
	var labio_inf: Array = _primitiva("esfera_%0.4f_%d" % [0.0130 * sq, seg],
		func() -> Mesh:
			var m := SphereMesh.new()
			m.radius = 0.0130 * sq
			m.height = 0.026 * sq
			m.radial_segments = seg
			m.rings = maxi(6, seg / 2)
			return m)
	tris_rosto += int(labio_sup[1]) + int(labio_inf[1]) * (2 if detalhe_rosto else 1)
	_peca(boca, "LabioSuperior", labio_sup[0] as Mesh,
		_material_cor(cor_labio.darkened(0.08), 0.45),
		Vector3(0.0, 0.0035 * s, 0.0), Vector3(0.95, 0.20, 0.30))
	_peca(boca, "LabioInferior", labio_inf[0] as Mesh,
		_material_cor(cor_labio, 0.42),
		Vector3(0.0, -0.0042 * s, 0.0008 * s), Vector3(0.88, 0.26, 0.34))
	if detalhe_rosto:
		_peca(boca, "LinhaBoca", labio_inf[0] as Mesh,
			_material_cor(Color(0.30, 0.13, 0.12).lerp(pele, 0.25), 0.6),
			Vector3(0.0, 0.0, -0.0012 * s), Vector3(0.92, 0.07, 0.28))
	var dentes: Array = _primitiva("caixa_%0.4f" % (0.015 * sq),
		func() -> Mesh:
			var m := BoxMesh.new()
			m.size = Vector3(0.015 * sq, 0.005 * sq, 0.0025 * sq)
			return m)
	tris_rosto += int(dentes[1])
	_peca(boca, "Dentes", dentes[0] as Mesh,
		_material_cor(Color(0.88, 0.86, 0.80), 0.35),
		Vector3(0.0, 0.0028 * s, -0.0005 * s))
	if oculos:
		var mat_aro: Material = _material_cor(Color(0.11, 0.11, 0.12), 0.35, 0.4)
		var aro: Array = _primitiva("aro_%0.4f" % (0.0275 * sq),
			func() -> Mesh:
				var m := TorusMesh.new()
				m.inner_radius = 0.023 * sq
				m.outer_radius = 0.0275 * sq
				m.rings = 20
				m.ring_segments = 8
				return m)
		var haste: Array = _primitiva("haste_%0.4f" % (0.13 * sq),
			func() -> Mesh:
				var m := BoxMesh.new()
				m.size = Vector3(0.004 * sq, 0.004 * sq, 0.13 * sq)
				return m)
		var ponte: Array = _primitiva("ponte_%0.4f" % (0.024 * sq),
			func() -> Mesh:
				var m := BoxMesh.new()
				m.size = Vector3(0.024 * sq, 0.004 * sq, 0.004 * sq)
				return m)
		for lado3: int in 2:
			var sinal3: float = -1.0 if lado3 == 0 else 1.0
			tris_rosto += int(aro[1]) + int(haste[1])
			_peca(anexo, "AroE" if lado3 == 0 else "AroD", aro[0] as Mesh,
				mat_aro,
				Vector3(sinal3 * olho_d.x, olho_d.y + 0.002 * s,
					olho_d.z + 0.020 * s) - pescoco, Vector3(1.18, 0.94, 1.0))
			_peca(anexo, "HasteE" if lado3 == 0 else "HasteD",
				haste[0] as Mesh, mat_aro,
				Vector3(sinal3 * 0.088 * s, olho_d.y + 0.014 * s, 0.035 * s) \
				- pescoco)
		tris_rosto += int(ponte[1])
		_peca(anexo, "Ponte", ponte[0] as Mesh, mat_aro,
			Vector3(0.0, olho_d.y + 0.010 * s, olho_d.z + 0.020 * s) - pescoco)
	if estilo == "coque":
		var coque: Array = _primitiva("esfera_%0.4f_%d" % [0.048 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.048 * sq
				m.height = 0.096 * sq
				m.radial_segments = seg
				m.rings = maxi(8, seg / 2)
				return m)
		tris["cabelo"] = int(tris["cabelo"]) + int(coque[1])
		tris_sombra += int(coque[1])  # coque projeta (proxy não o tem)
		var coque_mi: MeshInstance3D = _peca(anexo, "Coque",
			coque[0] as Mesh, _material_cor(cabelo, 0.62),
			Vector3(0.0, 0.220 * s, -0.120 * s), Vector3(1.0, 0.9, 1.0))
		coque_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		malhas.append(coque_mi)
	tris["corpo"] = int(tris["corpo"]) + tris_rosto
	# malhas inclui também as peças do rosto (olhos/boca/óculos/coque).
	for filho: Node in anexo.get_children():
		if filho is MeshInstance3D and not malhas.has(filho):
			malhas.append(filho as MeshInstance3D)
		for neto: Node in filho.get_children():
			if neto is MeshInstance3D:
				malhas.append(neto as MeshInstance3D)
	tris["total"] = int(tris["corpo"]) + int(tris["roupa"]) + int(tris["cabelo"])
	tris["sombra"] = tris_sombra
	return {
		"raiz": raiz, "esqueleto": esqueleto, "ossos": ossos,
		"malhas": malhas, "triangulos": tris, "altura_real": altura_real,
		"boca": boca, "olhos": olhos, "juntas": juntas, "escala": s,
		"lod": lod, "triangulos_sombra": tris_sombra,
		"malhas_sombra": malhas_sombra,
	}

## Pele sem plástico: o mapa `col` do MakeHuman entra suavizado (antes
## escurecia demais a órbita), com variação larga/fina de tom, calor
## nas bochechas/nariz/orelhas, olheira leve e manchas com a idade.
## Tudo função da posição — subdivisão interpola e o close lê como
## pele, não como boneco pintado de uma cor só.
static func _cor_pele(ctx: Dictionary, v: int, contaminado: bool) -> Color:
	var d: Dictionary = ctx["dados"] as Dictionary
	var col: PackedByteArray = d["col"] as PackedByteArray
	var pele: Color = ctx["pele"] as Color
	var p: Vector3 = (ctx["pos"] as PackedVector3Array)[v]
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var idade: float = float(ctx.get("idade", 0.15))
	var olho: Vector3 = ctx.get("olho", Vector3(0, altura * 0.93, 0.1))
	var fr: float = lerpf(1.0, float(col[v * 3]) / 255.0, 0.72)
	var fg: float = lerpf(1.0, float(col[v * 3 + 1]) / 255.0, 0.72)
	var fb: float = lerpf(1.0, float(col[v * 3 + 2]) / 255.0, 0.72)
	# Variação de tom em duas escalas (mancha larga + grão fino).
	var variacao: float = 0.97 + 0.045 * sin(p.x * 47.0 + p.y * 31.0) \
		* sin(p.z * 53.0 - p.y * 23.0) \
		+ 0.022 * sin(p.x * 131.0 + p.z * 97.0) * sin(p.y * 117.0)
	variacao = lerpf(variacao, 1.0 + (variacao - 1.0) * 1.6, idade * 0.5)
	var c := Color(pele.r * fr * variacao, pele.g * fg * variacao,
		pele.b * fb * variacao)
	if p.y > altura * 0.80:
		var quente: Color = pele.lerp(Color(0.85, 0.45, 0.38), 0.40)
		# Bochechas.
		for sinal: float in [-1.0, 1.0]:
			var centro_b := Vector3(sinal * 0.048 * k,
				olho.y - 0.040 * k, olho.z - 0.018 * k)
			var db: float = p.distance_squared_to(centro_b) \
				/ (0.0016 * k * k)
			if db < 4.0:
				c = c.lerp(quente, 0.10 * exp(-db) * (1.0 - idade * 0.3))
			# Olheira leve sob os olhos.
			var centro_o := Vector3(sinal * olho.x, olho.y - 0.020 * k,
				olho.z + 0.004 * k)
			var do2: float = p.distance_squared_to(centro_o) \
				/ (0.00045 * k * k)
			if do2 < 4.0:
				c = c.darkened(0.07 * exp(-do2))
			# Orelhas mais quentes.
			var centro_e := Vector3(sinal * 0.082 * k,
				olho.y - 0.012 * k, olho.z - 0.085 * k)
			var de: float = p.distance_squared_to(centro_e) \
				/ (0.0008 * k * k)
			if de < 4.0:
				c = c.lerp(quente, 0.13 * exp(-de))
		# Ponta do nariz.
		var centro_n := Vector3(0.0, olho.y - 0.038 * k, olho.z + 0.028 * k)
		var dn: float = p.distance_squared_to(centro_n) / (0.0005 * k * k)
		if dn < 4.0:
			c = c.lerp(quente, 0.10 * exp(-dn))
	if contaminado:
		var h: float = _hash01(p.x * 61.7, p.y * 43.3, p.z * 29.1)
		if h > 0.93:
			c = c.darkened(0.55)
		elif h > 0.86:
			c = c.darkened(0.28)
		c = c.lerp(Color(0.45, 0.52, 0.34), 0.12)
	return c


static func _malha_corpo(ctx: Dictionary, contaminado: bool,
		estilo: String, barba: bool, cavanhaque: bool,
		cinto: bool) -> Dictionary:
	var d: Dictionary = ctx["dados"] as Dictionary
	var nv: int = int(d["nv"])
	var pos: PackedVector3Array = ctx["pos"] as PackedVector3Array
	var nor: PackedVector3Array = ctx["nor"] as PackedVector3Array
	var idx: PackedInt32Array = d["idx"] as PackedInt32Array
	var uv_base: PackedFloat32Array = d["uv"] as PackedFloat32Array
	var skin_idx: PackedByteArray = d["skin_idx"] as PackedByteArray
	var skin_w: PackedByteArray = d["skin_w"] as PackedByteArray
	var cor := PackedColorArray()
	cor.resize(nv)
	var uv := PackedVector2Array()
	uv.resize(nv)
	var uv2 := PackedVector2Array()
	uv2.resize(nv)
	var ossos := PackedInt32Array()
	ossos.resize(nv * 4)
	var pesos := PackedFloat32Array()
	pesos.resize(nv * 4)
	# Corpo sob roupa/cabelo pintado com a cor da camada (escurecida):
	# qualquer vazamento entre triângulos ou fenda de costura mostra a
	# cor da roupa, não um risco de pele no meio das costas/manga.
	var camadas: Dictionary = d["camadas"] as Dictionary
	var ordem: Array = [["shoe"], ["pants"], ["shirt"]]
	if cinto:
		ordem.append(["belt"])
	if estilo != "careca":
		ordem.append(["hair"])
		if estilo == "comprido":
			ordem.append(["long"])
	if barba:
		ordem.append(["beard"])
	elif cavanhaque:
		ordem.append(["goatee"])
	for v: int in nv:
		# Só calcula pele onde ela aparece; sob camada vai a cor dela.
		var cor_v := Color(-1, -1, -1)
		for item_v: Variant in ordem:
			var nome_camada: String = str((item_v as Array)[0])
			var membros: PackedByteArray = \
				(camadas[nome_camada] as Dictionary)["membros"] as PackedByteArray
			if membros[v] == 1:
				cor_v = _cor_camada(ctx, nome_camada, v,
					pos[v]).darkened(0.18)
		if cor_v.r < 0.0:
			cor_v = _cor_pele(ctx, v, contaminado)
		cor[v] = cor_v.srgb_to_linear()
		uv[v] = Vector2(uv_base[v * 2], uv_base[v * 2 + 1])
		uv2[v] = Vector2(0.0, 0.0)
		for j: int in 4:
			ossos[v * 4 + j] = int(skin_idx[v * 4 + j])
			pesos[v * 4 + j] = float(skin_w[v * 4 + j]) / 255.0
	return {"pos": pos, "nor": nor, "tan": _tangentes(pos, nor, uv, idx),
		"cor": cor, "uv": uv, "uv2": uv2, "ossos": ossos, "pesos": pesos,
		"idx": idx}


## LOD longe: malha far com zonas pintadas por vértice (a própria malha
## vira roupa/cabelo pintados — sem camadas). Prioridade: cabelo/barba >
## cinto > camisa > calça > calçado > pele.
static func _malha_longe(ctx: Dictionary, estilo: String, barba: bool,
		cavanhaque: bool, cinto: bool, contaminado: bool) -> Dictionary:
	var d: Dictionary = ctx["dados"] as Dictionary
	var ids: PackedInt32Array = d["far_ids"] as PackedInt32Array
	var idx: PackedInt32Array = d["far_idx"] as PackedInt32Array
	var pos_corpo: PackedVector3Array = ctx["pos"] as PackedVector3Array
	var uv_base: PackedFloat32Array = d["uv"] as PackedFloat32Array
	var skin_idx: PackedByteArray = d["skin_idx"] as PackedByteArray
	var skin_w: PackedByteArray = d["skin_w"] as PackedByteArray
	var camadas: Dictionary = d["camadas"] as Dictionary
	var n: int = ids.size()
	var pos := PackedVector3Array()
	pos.resize(n)
	var cor := PackedColorArray()
	cor.resize(n)
	var uv := PackedVector2Array()
	uv.resize(n)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	var ossos := PackedInt32Array()
	ossos.resize(n * 4)
	var pesos := PackedFloat32Array()
	pesos.resize(n * 4)
	for li: int in n:
		var v: int = ids[li]
		pos[li] = pos_corpo[v]
		uv[li] = Vector2(uv_base[v * 2], uv_base[v * 2 + 1])
		for j: int in 4:
			ossos[li * 4 + j] = int(skin_idx[v * 4 + j])
			pesos[li * 4 + j] = float(skin_w[v * 4 + j]) / 255.0
		var zona: float = 0.0
		var cor_v: Color = _cor_pele(ctx, v, contaminado)
		var ordem: Array = [["shoe", 3.0], ["pants", 2.0], ["shirt", 1.0]]
		if cinto:
			ordem.append(["belt", 3.0])
		if estilo != "careca":
			ordem.append(["hair", 4.0])
			if estilo == "comprido":
				ordem.append(["long", 4.0])
		if barba:
			ordem.append(["beard", 4.0])
		elif cavanhaque:
			ordem.append(["goatee", 4.0])
		for item_v: Variant in ordem:
			var item: Array = item_v as Array
			var membros: PackedByteArray = \
				(camadas[str(item[0])] as Dictionary)["membros_dilatados"] as PackedByteArray
			if membros[v] == 1:
				zona = float(item[1])
				cor_v = _cor_camada(ctx, str(item[0]), v, pos_corpo[v])
		cor[li] = cor_v.srgb_to_linear()
		uv2[li] = Vector2(0.0, zona)
	var nor: PackedVector3Array = _normais(pos, idx, [])
	return {"pos": pos, "nor": nor, "tan": _tangentes(pos, nor, uv, idx),
		"cor": cor, "uv": uv, "uv2": uv2, "ossos": ossos, "pesos": pesos,
		"idx": idx}


## Corpo do proxy de sombra: mesma malha far do LOD longe, mas sem
## pintar zonas nem calcular tangentes — no passe de sombra só a
## geometria importa, e montar frio não pode pagar cor à toa.
static func _malha_proxy(ctx: Dictionary) -> Dictionary:
	var d: Dictionary = ctx["dados"] as Dictionary
	var ids: PackedInt32Array = d["far_ids"] as PackedInt32Array
	var idx: PackedInt32Array = d["far_idx"] as PackedInt32Array
	var pos_corpo: PackedVector3Array = ctx["pos"] as PackedVector3Array
	var skin_idx: PackedByteArray = d["skin_idx"] as PackedByteArray
	var skin_w: PackedByteArray = d["skin_w"] as PackedByteArray
	var n: int = ids.size()
	var pos := PackedVector3Array()
	pos.resize(n)
	var cor := PackedColorArray()
	cor.resize(n)
	var uv := PackedVector2Array()
	uv.resize(n)
	var uv2 := PackedVector2Array()
	uv2.resize(n)
	var tan := PackedFloat32Array()
	tan.resize(n * 4)
	var ossos := PackedInt32Array()
	ossos.resize(n * 4)
	var pesos := PackedFloat32Array()
	pesos.resize(n * 4)
	for li: int in n:
		var v: int = ids[li]
		pos[li] = pos_corpo[v]
		cor[li] = Color.WHITE
		tan[li * 4] = 1.0
		tan[li * 4 + 3] = 1.0
		for j: int in 4:
			ossos[li * 4 + j] = int(skin_idx[v * 4 + j])
			pesos[li * 4 + j] = float(skin_w[v * 4 + j]) / 255.0
	var nor: PackedVector3Array = _normais(pos, idx, [])
	return {"pos": pos, "nor": nor, "tan": tan, "cor": cor, "uv": uv,
		"uv2": uv2, "ossos": ossos, "pesos": pesos, "idx": idx}
