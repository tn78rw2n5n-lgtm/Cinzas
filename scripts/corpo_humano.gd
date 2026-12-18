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
## Abaixo dele, cache de BRUTAS por identidade (sem LOD, LRU 6):
## trocar de LOD reusa morphs/normais/camadas já construídos — só
## subdivide/funde o que o LOD novo pede. Topologia que não depende
## da identidade (pesos de skinning suavizados por camada, interiores
## erodidos, UV/ossos base, contorno de borda) é pré-calculada 1x em
## _carregar(), não a cada montagem fria. Materiais e primitivas do
## rosto também são reusados entre personagens.
## estatisticas_cache() expõe entradas/tris/acertos; preaquecer(opcoes)
## monta e descarta a raiz só p/ encher os caches (fila escalonada do
## otimizacao.gd chama 1 por frame fora do momento crítico).
##
## TRIÂNGULO INVISÍVEL NÃO DESENHA: em "perto"/"medio" o corpo perde
## os tris inteiramente sob camisa/calça/cinto/calçado (interior
## erodido 2 anéis — a faixa de borda pintada com a cor da camada
## continua, é ela que cobre fenda de costura) e o pé dentro do
## calçado. São ~9k tris/personagem que o depth test descartava.
## No "perto", cabeça sob cabelo/barba também não subdivide.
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
##   lod "perto"|"medio"|"distante"|"longe" (padrão "medio"),
##   sujeira_pele 0..1 (poeira em mãos/rosto; >0,45 ganha arranhão),
##   material_roupa/material_cabelo (Material opcional, substitui o padrão),
##   ombros (float, largura de ombros extra), botoes (bool, fileira na camisa),
##   identidade "marley"|"amaric"|"marquise"|"josias"|"kaick"|"vizinha"|
##     "contaminado" (referência de forma/cor do elenco; sem ela, o elenco
##     é inferido das opções — ver docs/personagens.md),
##   semente_variedade (int, balde 0..7 p/ genérico idêntico variar sem
##     explodir cache; vizinho_*/sobrevivente_*/contaminado derivam da
##     identidade+opções — aplicar_variedade, Frente AZ)
##
## LODs: "medio" = malha completa; "distante" = corpo far pintado +
##   camadas reais de roupa/cabelo/barba (~12k tris, identidade de
##   silhueta/cor sem o corpo denso); "longe" = malha far
##   (3.170 tris) com zonas pintadas por vértice (pele/camisa/calça/
##   cinto/calçado/cabelo/barba) + olhos/boca simples; "perto" =
##   subdivisão SELETIVA (~136-146k tris): 1 nível (Loop 3/8-1/8) só
##   na pele visível (cabeça/mãos/antebraço/pescoço), roupa e cabelo,
##   2º nível nos dedos distais e na frente/topo do cabelo/barba.
##   Pé dentro do calçado, torso sob a camisa e perna sob a calça
##   ficam na malha base — antes eram ~37 mil tris invisíveis. O
##   triângulo extra vira detalhe por deslocamento/cor (rosto
##   esculpido, mecha, dobra de roupa, costura/bolso/cadarço, unha),
##   não massa mais lisa. Cache de topologia por peça (corpo reusado
##   entre identidades) e de malhas por identidade (teto de tris).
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
# Brutas por identidade (chave sem LOD): pos/nor com morphs + peças
# construídas. LRU pequeno: cada entrada segura ~2MB de arrays.
static var _cache_brutas: Dictionary = {}
const CACHE_BRUTAS_MAX: int = 6
# Camada do topo por vértice, por combinação estilo/barba/cinto.
static var _cache_camada_topo: Dictionary = {}


static func estatisticas_cache() -> Dictionary:
	return {"entradas": _cache_malhas.size(), "tris": _cache_tris,
		"acertos": _cache_acertos, "falhas": _cache_falhas,
		"materiais": _cache_materiais.size(),
		"primitivas": _cache_primitivas.size(),
		"brutas": _cache_brutas.size()}


# ------------------------------------------------------------------ opções
## Pré-aquece os caches montando e descartando a raiz: a próxima
## montagem da mesma identidade+LOD sai quente (~1ms). Quem chama é
## a fila escalonada do otimizacao.gd (1 por frame, fora da ação) —
## montar frio continua custando o que custa, só sai do caminho.
static func preaquecer(opcoes: Dictionary) -> Dictionary:
	var r: Dictionary = montar(opcoes)
	(r["raiz"] as Node).free()
	return {"lod": r["lod"], "triangulos": r["triangulos"],
		"triangulos_sombra": r["triangulos_sombra"]}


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
			var _tmp_adj_corpo_1: PackedInt32Array = adj_corpo[a9] as PackedInt32Array
			_tmp_adj_corpo_1.append(b9)
			adj_corpo[a9] = _tmp_adj_corpo_1
			var _tmp_adj_corpo_2: PackedInt32Array = adj_corpo[b9] as PackedInt32Array
			_tmp_adj_corpo_2.append(a9)
			adj_corpo[b9] = _tmp_adj_corpo_2
	for nome9: String in camadas:
		var lay9: Dictionary = camadas[nome9] as Dictionary
		var membros9: PackedByteArray = lay9["membros"] as PackedByteArray
		var dilatado := PackedByteArray()
		dilatado.append_array(membros9)
		for v9: int in lay9["ids"] as PackedInt32Array:
			for nb9: int in adj_corpo[v9] as PackedInt32Array:
				dilatado[nb9] = 1
		lay9["membros_dilatados"] = dilatado
	# ---- pré-cálculos de topologia (1x, não por montagem fria) ----
	# Nada aqui depende de identidade/cor/altura: pesos suavizados,
	# interiores erodidos, UV/ossos base e contorno de borda são os
	# mesmos p/ todo personagem. Antes cada montar frio repetia a
	# suavização de pesos (Dictionary+sort por vértice, 2 passes por
	# camada) e a erosão por varredura de triângulos.
	var skin_idx_base: PackedByteArray = _b64(str(h["skinIdx"]))
	var skin_w_base: PackedByteArray = _b64(str(h["skinW"]))
	var zonas_camada: Dictionary = {"shirt": 1.0, "pants": 2.0,
		"belt": 3.0, "shoe": 3.0, "hair": 4.0, "long": 4.0,
		"beard": 4.0, "goatee": 4.0}
	for nome_p: String in camadas:
		var lay_p: Dictionary = camadas[nome_p] as Dictionary
		var ids_p: PackedInt32Array = lay_p["ids"] as PackedInt32Array
		var tecido_p: PackedFloat32Array = lay_p["tecido"] as PackedFloat32Array
		lay_p["interior"] = _erodir(
			lay_p["membros"] as PackedByteArray, adj_corpo, 1)
		var uv_p := PackedVector2Array()
		uv_p.resize(ids_p.size())
		var uv2_p := PackedVector2Array()
		uv2_p.resize(ids_p.size())
		var ossos_p := PackedInt32Array()
		ossos_p.resize(ids_p.size() * 4)
		var pesos_p := PackedFloat32Array()
		pesos_p.resize(ids_p.size() * 4)
		for li_p: int in ids_p.size():
			var v_p: int = ids_p[li_p]
			uv_p[li_p] = Vector2(uv[v_p * 2], uv[v_p * 2 + 1])
			uv2_p[li_p] = Vector2(tecido_p[li_p],
				float(zonas_camada[nome_p]))
			for j_p: int in 4:
				ossos_p[li_p * 4 + j_p] = int(skin_idx_base[v_p * 4 + j_p])
				pesos_p[li_p * 4 + j_p] = \
					float(skin_w_base[v_p * 4 + j_p]) / 255.0
			if nome_p == "long":
				# Cabelo comprido segue a cabeça em parte (ver _camada).
				_peso_cabeca(ossos_p, pesos_p, li_p, 0.55)
		var suaves: Array = _suavizar_pesos(
			ossos_p, pesos_p, lay_p["adj"] as Array, tecido_p)
		lay_p["ossos_suaves"] = suaves[0]
		lay_p["pesos_suaves"] = suaves[1]
		lay_p["uv_camada"] = uv_p
		lay_p["uv2_camada"] = uv2_p
		if nome_p in ["shirt", "pants", "belt"]:
			lay_p["viz_borda"] = _vizinhos_borda(
				lay_p["idx"] as PackedInt32Array)
	# Corpo base: UV/UV2/ossos/pesos idênticos p/ todo mundo.
	var corpo_uv := PackedVector2Array()
	corpo_uv.resize(nv)
	var corpo_uv2 := PackedVector2Array()
	corpo_uv2.resize(nv)
	var corpo_ossos := PackedInt32Array()
	corpo_ossos.resize(nv * 4)
	var corpo_pesos := PackedFloat32Array()
	corpo_pesos.resize(nv * 4)
	for v_c: int in nv:
		corpo_uv[v_c] = Vector2(uv[v_c * 2], uv[v_c * 2 + 1])
		for j_c: int in 4:
			corpo_ossos[v_c * 4 + j_c] = int(skin_idx_base[v_c * 4 + j_c])
			corpo_pesos[v_c * 4 + j_c] = \
				float(skin_w_base[v_c * 4 + j_c]) / 255.0
	# Triângulo invisível: interior profundo da roupa (união erodida
	# 2 anéis — sobra faixa de borda pintada cobrindo fenda) + pé
	# dentro do calçado (osso tornozelo abaixo do cano). O índice
	# filtrado é o mesmo p/ toda identidade.
	var uniao_roupa := PackedByteArray()
	uniao_roupa.resize(nv)
	for nome_u: String in ["shirt", "pants", "belt", "shoe"]:
		var membros_u: PackedByteArray = \
			(camadas[nome_u] as Dictionary)["membros"] as PackedByteArray
		for v_u: int in nv:
			if membros_u[v_u] == 1:
				uniao_roupa[v_u] = 1
	var oculto: PackedByteArray = _erodir(uniao_roupa, adj_corpo, 2)
	for v_o: int in nv:
		var osso_o: int = int(skin_idx_base[v_o * 4])
		if (osso_o == 11 or osso_o == 14) and pos[v_o * 3 + 1] < 0.105:
			oculto[v_o] = 1
	var idx_visivel := PackedInt32Array()
	var vertice_vivo := PackedByteArray()
	vertice_vivo.resize(nv)
	for t_v: int in range(0, idx_corpo_cache.size(), 3):
		var a_v: int = idx_corpo_cache[t_v]
		var b_v: int = idx_corpo_cache[t_v + 1]
		var c_v: int = idx_corpo_cache[t_v + 2]
		if oculto[a_v] == 1 and oculto[b_v] == 1 and oculto[c_v] == 1:
			continue
		idx_visivel.append(a_v)
		idx_visivel.append(b_v)
		idx_visivel.append(c_v)
		vertice_vivo[a_v] = 1
		vertice_vivo[b_v] = 1
		vertice_vivo[c_v] = 1
	# Cabeça sob cabelo/barba (interior erodido 1 anel): no LOD perto
	# não subdivide — detalhe ali é da camada, não da pele escondida.
	var coberto_cabelo := PackedByteArray()
	coberto_cabelo.resize(nv)
	for nome_h: String in ["hair", "long", "beard", "goatee"]:
		var interior_h: PackedByteArray = \
			(camadas[nome_h] as Dictionary)["interior"] as PackedByteArray
		for v_h: int in nv:
			if interior_h[v_h] == 1:
				coberto_cabelo[v_h] = 1
	var todos_ids := PackedInt32Array()
	todos_ids.resize(nv)
	for i: int in nv:
		todos_ids[i] = i
	_dados = {
		"nv": nv, "pos": pos, "uv": uv, "idx": idx_corpo_cache,
		"far_ids": far_ids, "far_idx": far_idx,
		"skin_idx": skin_idx_base, "skin_w": skin_w_base,
		"corpo_uv": corpo_uv, "corpo_uv2": corpo_uv2,
		"corpo_ossos": corpo_ossos, "corpo_pesos": corpo_pesos,
		"idx_visivel": idx_visivel, "vertice_vivo": vertice_vivo,
		"coberto_cabelo": coberto_cabelo,
		"col": _b64(str(h["col"])), "morphs": morphs, "camadas": camadas,
		"joints": h["joints"], "fingers": h["fingers"],
		"landmarks": h["landmarks"],
		"solda_corpo": _grupos_solda(todos_ids, pos),
	}
	return _dados


## Erosão morfológica sobre a adjacência do corpo: vértice só fica se
## todos os vizinhos também estão dentro (1 anel = borda fora).
static func _erodir(membros: PackedByteArray, adj: Array,
		aneis: int) -> PackedByteArray:
	var atual := PackedByteArray()
	atual.append_array(membros)
	for anel: int in aneis:
		var proximo := PackedByteArray()
		proximo.resize(atual.size())
		for v: int in atual.size():
			if atual[v] == 0:
				continue
			var dentro: bool = true
			for nb: int in adj[v] as PackedInt32Array:
				if atual[nb] == 0:
					dentro = false
					break
			if dentro:
				proximo[v] = 1
		atual = proximo
	return atual


## Suaviza os pesos de skinning ao longo da camada: na borda
## (barra/manga/gola/linha do cabelo/cavanhaque) vértices vizinhos
## com ossos dominantes diferentes alternavam na pose e a borda
## virava serrilha de dentes. Mistura com a vizinhança e renormaliza.
## Só depende da topologia da camada — roda 1x em _carregar().
static func _suavizar_pesos(ossos_ini: PackedInt32Array,
		pesos_ini: PackedFloat32Array, adj: Array,
		tecido: PackedFloat32Array) -> Array:
	var n: int = tecido.size()
	var ossos: PackedInt32Array = ossos_ini
	var pesos: PackedFloat32Array = pesos_ini
	for passe_peso: int in 2:
		var ossos_n := PackedInt32Array()
		ossos_n.resize(n * 4)
		var pesos_n := PackedFloat32Array()
		pesos_n.resize(n * 4)
		for li9: int in n:
			var acc: Dictionary = {}
			for j9: int in 4:
				var o9: int = ossos[li9 * 4 + j9]
				acc[o9] = float(acc.get(o9, 0.0)) + pesos[li9 * 4 + j9] \
					* lerpf(2.2, 0.7, tecido[li9])
			var viz9: PackedInt32Array = adj[li9] as PackedInt32Array
			var fatia: float = 1.0 / maxf(float(viz9.size()), 1.0)
			for nb9: int in viz9:
				for j10: int in 4:
					var o10: int = ossos[nb9 * 4 + j10]
					acc[o10] = float(acc.get(o10, 0.0)) \
						+ pesos[nb9 * 4 + j10] * fatia
			var pares: Array = []
			for o11: int in acc:
				pares.append([float(acc[o11]), o11])
			pares.sort_custom(func(a: Array, b: Array) -> bool: \
				return float(a[0]) > float(b[0]))
			var soma_p: float = 0.0
			for j11: int in mini(4, pares.size()):
				soma_p += float(pares[j11][0])
			for j12: int in 4:
				if j12 < pares.size() and soma_p > 0.0001:
					ossos_n[li9 * 4 + j12] = int(pares[j12][1])
					pesos_n[li9 * 4 + j12] = float(pares[j12][0]) / soma_p
				else:
					ossos_n[li9 * 4 + j12] = ossos[li9 * 4]
					pesos_n[li9 * 4 + j12] = 0.0
		ossos = ossos_n
		pesos = pesos_n
	return [ossos, pesos]


## Vizinhos ao longo da aresta de fronteira da camada (contorno):
## suavizar só por eles endireita a polilinha da barra/manga/gola.
## Topologia pura — pré-calculado em _carregar() p/ shirt/pants.
static func _vizinhos_borda(idx_b: PackedInt32Array) -> Dictionary:
	var cont_b: Dictionary = {}
	for t_b: int in range(0, idx_b.size(), 3):
		for e_b: int in 3:
			var a_b: int = idx_b[t_b + e_b]
			var b_b: int = idx_b[t_b + (e_b + 1) % 3]
			var k_b: int = (mini(a_b, b_b) << 32) | maxi(a_b, b_b)
			cont_b[k_b] = int(cont_b.get(k_b, 0)) + 1
	var viz_borda: Dictionary = {}
	for k_b2: int in cont_b:
		if int(cont_b[k_b2]) == 1:
			var a2: int = k_b2 >> 32
			var b2: int = k_b2 & 0xFFFFFFFF
			if not viz_borda.has(a2):
				viz_borda[a2] = PackedInt32Array()
			if not viz_borda.has(b2):
				viz_borda[b2] = PackedInt32Array()
			var tmp_a: PackedInt32Array = viz_borda[a2] as PackedInt32Array
			tmp_a.append(b2)
			viz_borda[a2] = tmp_a
			var tmp_b: PackedInt32Array = viz_borda[b2] as PackedInt32Array
			tmp_b.append(a2)
			viz_borda[b2] = tmp_b
	return viz_borda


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
			var _tmp_mapa_1: PackedInt32Array = mapa[k] as PackedInt32Array
			_tmp_mapa_1.append(li)
			mapa[k] = _tmp_mapa_1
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
			var _tmp_adj_1: PackedInt32Array = adj[a] as PackedInt32Array
			_tmp_adj_1.append(b)
			adj[a] = _tmp_adj_1
			var _tmp_adj_2: PackedInt32Array = adj[b] as PackedInt32Array
			_tmp_adj_2.append(a)
			adj[b] = _tmp_adj_2
	# Costura UV: duplicados na mesma posição suavizam juntos, senão a
	# camada abre fenda nas costas (mesma correção da versão web).
	for grupo_v: Variant in _grupos_solda(ids, pos):
		var grupo: PackedInt32Array = grupo_v as PackedInt32Array
		for a: int in grupo:
			for b: int in grupo:
				if a != b and not (adj[a] as PackedInt32Array).has(b):
					var _tmp_adj_3: PackedInt32Array = adj[a] as PackedInt32Array
					_tmp_adj_3.append(b)
					adj[a] = _tmp_adj_3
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
		var _tmp_adj_4: PackedInt32Array = adj[a] as PackedInt32Array
		_tmp_adj_4.append(b)
		adj[a] = _tmp_adj_4
		var _tmp_adj_5: PackedInt32Array = adj[b] as PackedInt32Array
		_tmp_adj_5.append(a)
		adj[b] = _tmp_adj_5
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


static func _validar_malha_debug(bruta: Dictionary) -> void:
	# Guarda de desenvolvimento: encontra arrays desalinhados, índices fora
	# da malha e pesos de skinning que não somam 1 antes de chegar à GPU.
	# Executa só em builds de debug para não cobrar varredura no iPhone final.
	var pos_v: PackedVector3Array = bruta["pos"] as PackedVector3Array
	var nor_v: PackedVector3Array = bruta["nor"] as PackedVector3Array
	var tan_v: PackedFloat32Array = bruta["tan"] as PackedFloat32Array
	var cor_v: PackedColorArray = bruta["cor"] as PackedColorArray
	var uv_v: PackedVector2Array = bruta["uv"] as PackedVector2Array
	var uv2_v: PackedVector2Array = bruta["uv2"] as PackedVector2Array
	var ossos_v: PackedInt32Array = bruta["ossos"] as PackedInt32Array
	var pesos_v: PackedFloat32Array = bruta["pesos"] as PackedFloat32Array
	var idx_v: PackedInt32Array = bruta["idx"] as PackedInt32Array
	var n_v: int = pos_v.size()
	if nor_v.size() != n_v or cor_v.size() != n_v or uv_v.size() != n_v or uv2_v.size() != n_v:
		push_warning("Cinzas: atributos por vértice desalinhados (%d vértices)." % n_v)
	if tan_v.size() != n_v * 4 or ossos_v.size() != n_v * 4 or pesos_v.size() != n_v * 4:
		push_warning("Cinzas: tangentes/ossos/pesos não têm quatro componentes por vértice.")
	if idx_v.size() % 3 != 0:
		push_warning("Cinzas: índice da malha não fecha em triângulos.")
	for indice_v: int in idx_v:
		if indice_v < 0 or indice_v >= n_v:
			push_warning("Cinzas: índice de triângulo fora dos limites da malha: %d." % indice_v)
			break
	if ossos_v.size() == n_v * 4 and pesos_v.size() == n_v * 4:
		for vertice_v: int in n_v:
			var soma_v: float = 0.0
			for slot_v: int in 4:
				var peso_v: float = pesos_v[vertice_v * 4 + slot_v]
				if peso_v < -0.0001:
					push_warning("Cinzas: peso de skinning negativo no vértice %d." % vertice_v)
					return
				soma_v += peso_v
			if absf(soma_v - 1.0) > 0.025:
				push_warning("Cinzas: pesos de skinning somam %.4f no vértice %d." % [soma_v, vertice_v])
				return


static func _para_array_mesh(bruta: Dictionary) -> ArrayMesh:
	if OS.is_debug_build():
		_validar_malha_debug(bruta)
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
		idx: PackedInt32Array, pos_base: PackedVector3Array,
		mascara: PackedByteArray = PackedByteArray()) -> Dictionary:
	# A chave inclui a contagem: peças com fios soltos apensados mudam de
	# topologia conforme o estilo — reusar a topologia errada quebra a
	# malha silenciosamente. Máscara seletiva entra por checksum: a
	# mesma região em identidades diferentes gera a mesma máscara
	# (mesma malha base/ossos), então a topologia é reusada.
	var soma_mascara: int = 0
	# Corpo: a máscara é anatômica (osso/região da malha base), então a
	# 1ª identidade define a topologia e as outras reusam — montar a
	# 2ª pessoa não paga o mapa de arestas de novo, e o orçamento de
	# tris fica igual p/ todo mundo.
	if not chave_bruta.begins_with("corpo"):
		for i_m: int in mascara.size():
			soma_mascara += int(mascara[i_m]) * (i_m % 977 + 1)
	var chave: String = chave_bruta + "_" + str(n) + "_" + str(idx.size()) \
		+ "_" + str(soma_mascara)
	if _topo_subdiv.has(chave):
		return _topo_subdiv[chave] as Dictionary
	var mapa: Dictionary = {}
	var arestas := PackedInt32Array()
	var meios: Array[int] = []  # por triângulo: mab, mbc, mca
	meios.resize(idx.size())
	for t: int in range(0, idx.size(), 3):
		if not mascara.is_empty() and mascara[t / 3] == 0:
			continue  # tri fora da região de detalhe fica como está
		for e: int in 3:
			var a: int = idx[t + e]
			var b: int = idx[t + (e + 1) % 3]
			var oposto: int = idx[t + (e + 2) % 3]
			var k: int = (mini(a, b) << 32) | maxi(a, b)
			if mapa.has(k):
				var m: int = int(mapa[k])
				arestas[m * 5 + 3] = oposto
				arestas[m * 5 + 4] += 1  # vizinhos subdivididos
				meios[t + e] = n + m
			else:
				var m2: int = arestas.size() / 5
				mapa[k] = m2
				arestas.append_array(PackedInt32Array([a, b, oposto, -1, 1]))
				meios[t + e] = n + m2
	var idx_novo := PackedInt32Array()
	var w: int = 0
	for t: int in range(0, idx.size(), 3):
		var a: int = idx[t]
		var b: int = idx[t + 1]
		var c: int = idx[t + 2]
		if not mascara.is_empty() and mascara[t / 3] == 0:
			idx_novo.append_array(PackedInt32Array([a, b, c]))
			continue
		var mab: int = meios[t]
		var mbc: int = meios[t + 1]
		var mca: int = meios[t + 2]
		var tris: Array[int] = [a, mab, mca, mab, b, mbc, mca, mbc, c,
			mab, mbc, mca]
		for v: int in tris:
			idx_novo.append(v)
			w += 1
	# Solda p/ normais: posições coincidentes na pose base (originais +
	# pontos médios de costura) continuam coincidentes em qualquer
	# identidade, então os grupos valem p/ todos os personagens.
	var mapa_pos: Dictionary = {}
	for i: int in n:
		var p: Vector3 = pos_base[i]
		var k2: int = _chave_vec(p)
		if mapa_pos.has(k2):
			var _tmp_mapa_pos_1: PackedInt32Array = mapa_pos[k2] as PackedInt32Array
			_tmp_mapa_pos_1.append(i)
			mapa_pos[k2] = _tmp_mapa_pos_1
		else:
			mapa_pos[k2] = PackedInt32Array([i])
	for m: int in arestas.size() / 5:
		var meio: Vector3 = (pos_base[arestas[m * 5]] +
			pos_base[arestas[m * 5 + 1]]) * 0.5
		var k3: int = _chave_vec(meio)
		if mapa_pos.has(k3):
			var _tmp_mapa_pos_2: PackedInt32Array = mapa_pos[k3] as PackedInt32Array
			_tmp_mapa_pos_2.append(n + m)
			mapa_pos[k3] = _tmp_mapa_pos_2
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
		"cacheado":  # cachos: volume macio, sem espinho fragmentado
			return k * (0.0019 * sin(angulo * 9.0 + p.y * 26.0
					+ sin(angulo * 5.0) * 2.0)
				+ 0.0011 * sin(p.x * 96.0 + 1.3) * sin(p.y * 92.0)
					* sin(p.z * 104.0))
		"comprido":  # mechas longas verticais suaves
			return k * (0.0016 * sin(angulo * 6.0 + p.y * 12.0)
				+ 0.0006 * sin(angulo * 28.0 + p.y * 6.0))
		"curto", "coque":
			return k * (0.0005 * sin(angulo * 12.0 + p.y * 32.0)
				+ 0.0002 * sin(angulo * 44.0 + p.y * 42.0))
		"grisalho":  # fino: fio legivel no relevo, fosco na cor
			return k * (0.0011 * sin(angulo * 7.0 + p.y * 20.0)
				+ 0.0004 * sin(angulo * 36.0 + p.y * 40.0))
		_:  # social ondulado (Marley): ondas médias penteadas p/ trás
			return k * (0.0017 * sin(angulo * 6.0 + p.y * 15.0
					+ sin(angulo * 3.0) * 1.6)
				+ 0.0009 * sin(p.x * 52.0 + p.y * 32.0)
				+ 0.0003 * sin(angulo * 40.0 + p.y * 54.0))


static func _ruido_barba(p: Vector3, k: float) -> float:
	return k * (0.00045 * sin(p.x * 150.0 + p.y * 68.0)
		+ 0.0002 * sin(p.x * 300.0 - p.y * 150.0))


## Deslocamento fino do LOD perto, função só da posição (duplicados
## de costura deslocam igual, sem fenda), ao longo da normal do
## vértice. É aqui que o triângulo extra vira detalhe percebido:
## rosto esculpido (maçã/mandíbula/sobrancelha/nariz/sulco), poro,
## mecha de cabelo/barba e dobra geométrica de roupa — subdivisão
## sem deslocamento só alisa a massa.
static func _offset_fino(p: Vector3, nrm: Vector3, tipo: String,
		ctx: Dictionary) -> Vector3:
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var estilo: String = str(ctx["estilo"])
	var idade: float = float(ctx.get("idade", 0.15))
	var olho: Vector3 = ctx.get("olho", Vector3(0, altura * 0.93, 0.1))
	var disp: float = 0.0
	match tipo:
		"cabelo":
			disp = _ruido_cabelo(p, estilo, k) * 0.80
		"barba":
			disp = _ruido_barba(p, k) * 1.1
		"camisa":
			# Volume sobre o peito: a camisa não imprime o mamilo.
			var peito: float = exp(-pow((absf(p.x) - 0.085 * k)
				/ (0.055 * k), 2.0)) * exp(-pow((p.y / altura - 0.72)
				/ 0.055, 2.0)) * clampf(p.z / (0.08 * k), 0.0, 1.0)
			disp = 0.0030 * k * peito
			# Dobras verticais no tronco + vinco sob o peito/axila.
			var frente: float = clampf(absf(p.z) / (0.10 * k), 0.0, 1.0)
			disp += 0.0011 * k * frente * sin(p.x * 55.0 / k
					+ sin(p.y * 9.0 / k) * 1.8)
			disp += 0.0011 * k * sin(p.y * 46.0 / k + p.x * 18.0 / k) \
				* clampf((p.y / altura - 0.52) * 4.0, 0.0, 1.0) \
				* clampf((0.78 - p.y / altura) * 5.0, 0.0, 1.0)
		"calca":
			# Vinco da frente da perna + dobras no joelho/virilha.
			var sinal_x: float = signf(p.x) if absf(p.x) > 0.01 else 1.0
			var vinco: float = exp(-pow((absf(p.x) - 0.085 * k)
				/ (0.016 * k), 2.0)) * clampf(p.z / (0.07 * k), 0.0, 1.0)
			disp = 0.0013 * k * vinco
			disp += 0.0012 * k * sin(p.y * 60.0 / k + p.x * 30.0 / k) \
				* clampf(1.0 - absf(p.y / altura - 0.28) * 6.0, 0.0, 1.0)
		"calcado":
			disp = 0.0003 * k * sin(p.z * 90.0 / k) \
				* clampf(p.y / (0.05 * k), 0.0, 1.0)
		"pele":
			if p.y > altura * 0.80:
				# Poro/microtextura.
				disp = 0.00007 * k * sin(p.x * 430.0 + p.y * 370.0) \
					* sin(p.z * 400.0 - p.y * 310.0)
				var frente_r: float = clampf((p.z - olho.z + 0.03 * k)
					/ (0.05 * k), 0.0, 1.0)
				if frente_r > 0.0:
					# Arco da sobrancelha e maçã do rosto: volume.
					var arco: float = exp(-pow((p.y - olho.y
						- 0.016 * k) / (0.011 * k), 2.0)) \
						* exp(-pow((absf(p.x) - 0.034 * k)
						/ (0.026 * k), 2.0))
					var f_marley: float = 1.45 if str(ctx.get("identidade", "")) == "marley" else 1.0
					disp += 0.0006 * k * arco * frente_r * f_marley
					var maca: float = exp(-pow((p.y - olho.y
						+ 0.034 * k) / (0.018 * k), 2.0)) \
						* exp(-pow((absf(p.x) - 0.052 * k)
						/ (0.020 * k), 2.0))
					disp += 0.0007 * k * maca * frente_r \
						* (1.0 - idade * 0.45)
					# Sulco nasolabial e olheira: depressão suave.
					var sulco: float = exp(-pow((absf(p.x)
						- 0.030 * k - (olho.y - 0.052 * k - p.y)
						* 0.35) / (0.007 * k), 2.0)) \
						* clampf(1.0 - absf(p.y - olho.y + 0.062 * k)
						/ (0.030 * k), 0.0, 1.0)
					disp -= 0.00024 * k * sulco * frente_r \
						* (0.45 + idade * 0.8)
					var olheira: float = exp(-pow((p.y - olho.y
						+ 0.021 * k) / (0.008 * k), 2.0)) \
						* exp(-pow((absf(p.x) - 0.033 * k)
						/ (0.020 * k), 2.0))
					disp -= 0.0002 * k * olheira * frente_r
					# Mandíbula/queixo definidos (menos com idade/peso).
					var mandibula: float = exp(-pow((p.y - olho.y
						+ 0.098 * k) / (0.014 * k), 2.0)) \
						* clampf((absf(p.x) - 0.018 * k)
						/ (0.03 * k), 0.0, 1.0)
					disp += 0.0005 * k * mandibula * frente_r \
						* (1.0 - idade * 0.5) * (1.35 if f_marley > 1.0 else 1.0)
					# Linhas da testa com a idade.
					var testa: float = clampf(1.0 - absf(p.y - olho.y
						- 0.062 * k) / (0.026 * k), 0.0, 1.0)
					disp -= 0.00030 * k * idade * testa * frente_r \
						* (0.5 + 0.5 * sin((p.y - olho.y) * 320.0 / k))
			elif p.y < altura * 0.62:
				# Mãos/antebraço: grão de pele + tendão do dorso.
				disp = 0.00006 * k * sin(p.x * 380.0 - p.y * 330.0) \
					* sin(p.z * 360.0 + p.y * 290.0)
	return nrm * disp


## Máscara de subdivisão seletiva do LOD perto: o orçamento de
## ~146 mil tris vai p/ onde o olho vai (rosto/mãos/cabelo/roupa
## visível), não p/ pé dentro do calçado nem torso sob a camisa.
## Nível 1 = pele visível; nível 2 = centro do rosto, pontas dos
## dedos e frente do cabelo/barba. Critério por osso+centroide na
## pose base — mesma malha base, mesma máscara p/ toda identidade.
static func _mascara_detalhe(bruta: Dictionary, ctx: Dictionary,
		peca: String, nivel: int) -> PackedByteArray:
	var pos: PackedVector3Array = bruta["pos"] as PackedVector3Array
	var idx: PackedInt32Array = bruta["idx"] as PackedInt32Array
	var ossos: PackedInt32Array = bruta["ossos"] as PackedInt32Array
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var olho: Vector3 = ctx.get("olho", Vector3(0, altura * 0.93, 0.1))
	var mascara := PackedByteArray()
	mascara.resize(idx.size() / 3)
	# Cabeça sob cabelo/barba não subdivide: o detalhe ali é da camada
	# (subdividida à parte); pele escondida lisa não muda a leitura.
	var coberto: PackedByteArray = PackedByteArray()
	if peca == "corpo" and ctx.has("dados"):
		coberto = (ctx["dados"] as Dictionary).get(
			"coberto_cabelo", PackedByteArray()) as PackedByteArray
	for t: int in mascara.size():
		var a: int = idx[t * 3]
		var cen: Vector3 = (pos[a] + pos[idx[t * 3 + 1]]
			+ pos[idx[t * 3 + 2]]) / 3.0
		var osso: int = ossos[a * 4]
		var dentro: bool = false
		if peca == "corpo" and nivel == 1:
			# So cabeca/pescoco/maos: antebraco/braco subdivididos
			# custavam dezenas de mil tris sem mudar a leitura.
			dentro = osso == 2 or osso in [5, 8] \
				or (osso == 1 and cen.y > altura * 0.795)
			if dentro and osso == 2 and not coberto.is_empty() \
					and coberto[a] == 1 \
					and coberto[idx[t * 3 + 1]] == 1 \
					and coberto[idx[t * 3 + 2]] == 1:
				dentro = false
		elif peca == "corpo" and nivel == 2:
			# Só dedos distais: a cabeça já nasce densa (8,8 mil tris,
			# 35 mil no nível 1) — 2º nível no rosto media +42 mil
			# tris p/ alisar massa, sem detalhe novo. O rosto ganha
			# detalhe por deslocamento/cor/peças no nível 1; quem
			# precisa de resolução é unha/nó dos dedos e fio de cabelo.
			dentro = osso >= 15 and cen.y < altura * 0.392
		elif peca == "cabelo" and nivel == 2:
			dentro = cen.z > 0.046 * k \
				or (cen.y > olho.y + 0.095 * k and cen.z > -0.02 * k) \
				or (cen.y < olho.y - 0.10 * k and cen.z < -0.03 * k)
		elif peca == "barba" and nivel == 2:
			dentro = cen.z > 0.035 * k and absf(cen.x) < 0.035 * k
		mascara[t] = 1 if dentro else 0
	return mascara


static func _subdividir(bruta: Dictionary, chave: String,
		pos_base: PackedVector3Array, tipo_fino: String = "",
		ctx: Dictionary = {},
		mascara: PackedByteArray = PackedByteArray()) -> Dictionary:
	var pos: PackedVector3Array = bruta["pos"] as PackedVector3Array
	var cor: PackedColorArray = bruta["cor"] as PackedColorArray
	var uv: PackedVector2Array = bruta["uv"] as PackedVector2Array
	var uv2: PackedVector2Array = bruta["uv2"] as PackedVector2Array
	var ossos: PackedInt32Array = bruta["ossos"] as PackedInt32Array
	var pesos: PackedFloat32Array = bruta["pesos"] as PackedFloat32Array
	var tan: PackedFloat32Array = bruta["tan"] as PackedFloat32Array
	var idx: PackedInt32Array = bruta["idx"] as PackedInt32Array
	var n: int = pos.size()
	var topo: Dictionary = _topologia_subdiv(chave, n, idx, pos_base, mascara)
	var arestas: PackedInt32Array = topo["arestas"] as PackedInt32Array
	var n_meios: int = arestas.size() / 5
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
	# Originais deslocam primeiro (função da posição: compartilhados
	# entre tri subdividido e não subdividido, sem fenda).
	var nor_base: PackedVector3Array = bruta["nor"] as PackedVector3Array
	if tipo_fino != "":
		for i0: int in n:
			pos2[i0] = pos[i0] + _offset_fino(pos[i0], nor_base[i0],
				tipo_fino, ctx)
	for m: int in n_meios:
		var a: int = arestas[m * 5]
		var b: int = arestas[m * 5 + 1]
		var o1: int = arestas[m * 5 + 2]
		var o2: int = arestas[m * 5 + 3]
		var vizinhos: int = arestas[m * 5 + 4]
		var v: int = n + m
		if o2 >= 0 and vizinhos >= 2:
			# Ponto de aresta de Loop: suaviza sem encolher a silhueta.
			pos2[v] = (pos2[a] + pos2[b]) * 0.375 \
				+ (pos2[o1] + pos2[o2]) * 0.125
			if tipo_fino != "":
				var nrm_meio: Vector3 = (nor_base[a] + nor_base[b])
				if nrm_meio.length() > 0.001:
					pos2[v] += _offset_fino(pos2[v],
						nrm_meio.normalized(), tipo_fino, ctx)
		else:
			# Fronteira seletiva/borda: ponto médio exato do segmento
			# (o tri vizinho não subdividido cobre a mesma aresta —
			# sem fenda nem deslocamento próprio).
			pos2[v] = (pos2[a] + pos2[b]) * 0.5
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
## NOTA: PackedInt32Array dentro de Array/Dictionary é copiado na
## leitura em GDScript — append pelo cast se perde; sempre assign-back.
## Roupa/cabelo/barba = camada deslocada da superfície real (folga da
## camada + suavização de tecido), como na versão web. ctx traz pos/nor do
## corpo já com morphs e escala, cores e opções resolvidas.
static func _camada(ctx: Dictionary, nome: String, _zona: float,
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
			if estilo == "social":  # topo ondulado c/ volume, lateral/nuca curtas
				g *= 0.66 + 0.50 * clampf(nor_corpo[v].y, 0.0, 1.0)
			elif estilo == "cacheado":
				var ruido: float = sin(pos_corpo[v].x * 140.0 +
					pos_corpo[v].y * 116.0) * sin(pos_corpo[v].z * 132.0)
				g *= 1.0 + 0.16 * ruido
			elif estilo == "grisalho":  # entradas: frente recua e afina
				if pos_corpo[v].z > 0.060 * s and nor_corpo[v].y > 0.15:
					g *= 0.72  # entrada suave (0,55 abria fenda no topo)
		elif nome == "long":
			var y_h: float = pos_corpo[v].y / altura
			var afina: float = clampf((y_h - 0.665) / 0.09, 0.76, 1.0) * \
				clampf((0.082 - absf(pos_corpo[v].x) / altura) / 0.02, 0.60, 1.0)
			g *= afina * 1.35
		if nome == "shirt" and bool(ctx.get("feminino", false)):
			# Folga extra sobre o peito: a camada imprimia o seio
			# como segunda pele no frontal/jantar da Marquise.
			var peito_f: float = clampf(pos_corpo[v].z / (0.07 * s),
				0.0, 1.0) * clampf(1.0 - absf(pos_corpo[v].y / altura
				- 0.72) / 0.07, 0.0, 1.0)
			g *= 1.0 + 1.35 * peito_f
		gaps[li] = g
		pos[li] = pos_corpo[v] + nor_corpo[v] * g
		if nome == "long" and absf(pos[li].x) > 0.055 * s \
				and pos[li].y < altura * 0.88:
			# Lateral do comprido desce ATRAS da mandibula em rampa
			# suave (o recolher seco x*0,88 fazia a lasca em laco
			# atras da orelha da Marquise no close).
			var rampa_l: float = clampf((altura * 0.88 - pos[li].y)
				/ (altura * 0.10), 0.0, 1.0)
			pos[li].z -= 0.020 * s * rampa_l
			pos[li].x *= 1.0 - 0.16 * rampa_l
		if nome == "long" and pos_corpo[v].z < 0.0:
			# A camada comprida nasce colada nas costas (z>=-6cm) e
			# ficava DENTRO da camisa: Marquise lia cabelo curto e
			# costas nuas. Desce por fora, afastando ao descer.
			var descida: float = clampf((altura * 0.86 - pos[li].y)
				/ (altura * 0.22), 0.0, 1.0)
			pos[li].z -= (0.008 + 0.018 * descida) * s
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
			var na_borda: bool = tecido[li2] > 0.72
			for nb: int in vizinhos:
				if na_borda and tecido[nb] <= 0.72:
					continue
				soma += pos[nb]
				qtd += 1
			if qtd == 0:
				novo[li2] = pos[li2]
				continue
			var lam: float = 0.68 if na_borda else \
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
		var minimo: float = gaps[li4] * (0.95 if nome == "shirt" or nome == "pants" else 0.85)
		if proj < minimo:
			pos[li4] += nor_corpo[v5] * (minimo - proj)
	if nome == "shirt" or nome == "pants":
		# Borda abraça o corpo: triângulo de barra/gola/manga deitado
		# sobre a pele em vez de espinho serrilhado na silhueta.
		for li8: int in n:
			var abraco: float = clampf((tecido[li8] - 0.70) / 0.30,
				0.0, 1.0)
			if abraco > 0.0:
				var v8: int = ids[li8]
				var alvo8: Vector3 = pos_corpo[v8] + nor_corpo[v8] \
					* gaps[li8] * 0.42
				pos[li8] = pos[li8].lerp(alvo8, abraco * 0.45)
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
	if nome in ["shirt", "pants", "belt"]:
		# Contorno sem serrilha (cinto incluso: dentes na cintura): a borda da camada segue triângulos do
		# corpo e nasce em escada (dentes na barra/manga/gola). A
		# difusão antiga pela adjacência geral preservava o zigue-zague
		# (vizinho diagonal); suavizar só pelos vizinhos da aresta de
		# fronteira endireita a polilinha do contorno.
		var viz_borda: Dictionary = lay["viz_borda"] as Dictionary
		var passes_b: int = 22
		var lam_b: float = 0.5
		for passe_borda: int in passes_b:
			var novo_borda := pos.duplicate()
			for li8: int in viz_borda:
				var soma_b := Vector3.ZERO
				var viz8: PackedInt32Array = viz_borda[li8] as PackedInt32Array
				for nb2: int in viz8:
					soma_b += pos[nb2]
				if viz8.size() > 0:
					novo_borda[li8] = pos[li8].lerp(
						soma_b / float(viz8.size()), lam_b)
			pos = novo_borda
		for grupo_b_v: Variant in lay["solda"] as Array:
			var grupo_b: PackedInt32Array = grupo_b_v as PackedInt32Array
			var soma_b2 := Vector3.ZERO
			for v_b: int in grupo_b:
				soma_b2 += pos[v_b]
			var media_b: Vector3 = soma_b2 / float(grupo_b.size())
			for v_b2: int in grupo_b:
				pos[v_b2] = media_b
	if nome in ["shirt", "pants", "belt"]:
		# Barra/punho/gola enrolados: a borda ganha volume próprio em
		# vez de terminar em serrilha de triângulo rasgado.
		for li7: int in n:
			var enrolar: float = clampf((tecido[li7] - 0.82) / 0.18, 0.0, 1.0)
			if enrolar > 0.0:
				pos[li7] += nor_corpo[ids[li7]] * 0.0022 * s * enrolar
		for grupo4_v: Variant in lay["solda"] as Array:
			var grupo4: PackedInt32Array = grupo4_v as PackedInt32Array
			var soma5 := Vector3.ZERO
			for v11: int in grupo4:
				soma5 += pos[v11]
			var media4: Vector3 = soma5 / float(grupo4.size())
			for v12: int in grupo4:
				pos[v12] = media4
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
				var forca: float = 0.045 if nome == "hair" else 0.05
				p6 -= nor_corpo[v8] * gaps[li6] * forca * borda * onda_borda
				if nome == "hair" and p6.z > 0.035 * k_cab \
						and p6.y > altura * 0.855:
					# Linha do cabelo desce na frente, irregular:
					# sem isto a testa fica alta e reta (capacete).
					p6.y -= (0.0085 + 0.0032 * sin(p6.x * 95.0 / k_cab
						+ sin(p6.x * 41.0 / k_cab) * 1.8)) * k_cab * borda
					p6.z += 0.003 * k_cab * borda
				if nome == "hair" and absf(p6.x) > 0.058 * k_cab \
						and p6.y > altura * 0.825 \
						and p6.y < altura * 0.915 and p6.z > -0.03 * k_cab:
					p6.y -= 0.006 * k_cab * borda  # costeleta curta (sem mancha sobre a orelha)
				if nome == "long" and p6.y < altura * 0.80:
					# Pontas do comprido em comprimentos diferentes.
					p6.y += sin(ang6 * 23.0 + 1.7) * 0.014 * k_cab \
						* borda * borda
			if nome == "hair" and estilo == "social":
				# Topete penteado p/ trás + risca lateral suave.
				var topo: float = clampf(nor_corpo[v8].y, 0.0, 1.0)
				p6.z -= 0.004 * k_cab * topo * topo
				p6.y += 0.0006 * k_cab * topo \
					* clampf(p6.z / (0.08 * k_cab), 0.0, 1.0)
				var risca: float = exp(-pow((p6.x - 0.030 * k_cab)
					/ (0.009 * k_cab), 2.0)) * topo
				p6 -= nor_corpo[v8] * 0.0016 * k_cab * risca
				# Franja ondulada irregular + costeletas: a linha do
				# cabelo desce na frente e na frente da orelha em vez
				# de recortar reta como capacete.
				if tecido[li6] > 0.45 and p6.z > 0.040 * k_cab:
					p6.y -= 0.0055 * k_cab * tecido[li6] \
						* (0.82 + 0.18 * sin(p6.x * 88.0 / k_cab + 1.2))
					p6.z += 0.0025 * k_cab * tecido[li6]
				if tecido[li6] > 0.45 and absf(p6.x) > 0.058 * k_cab \
						and p6.z > -0.020 * k_cab and p6.z < 0.045 * k_cab:
					p6.y -= 0.004 * k_cab * tecido[li6]
				if str(ctx.get("identidade", "")) == "marley":
					# Referência: ondulado médio, franja irregular caindo
					# na testa, volume no topo, laterais curtas com orelha
					# aparente (sem boné).
					if tecido[li6] > 0.35 and p6.z > 0.038 * k_cab \
							and p6.y > altura * 0.845:
						var onda_f: float = 0.86 + 0.18 * sin(
							p6.x * 118.0 / k_cab + sin(p6.x * 52.0 / k_cab) * 1.6) \
							+ 0.16 * clampf(-p6.x / (0.05 * k_cab), 0.0, 1.0)
						p6.y -= 0.0075 * k_cab * tecido[li6] * onda_f
						p6.z += 0.0035 * k_cab * tecido[li6]
					p6.y += 0.0055 * k_cab * topo * topo
					if absf(p6.x) > 0.058 * k_cab and p6.y < altura * 0.905:
						# Lateral curta (fade): encosta e sobe em rampa,
						# liberando a orelha e quebrando a borda de tigela.
						var fade_lat: float = clampf(
							(altura * 0.905 - p6.y) / (0.045 * k_cab), 0.0, 1.0)
						p6 = p6.lerp(pos_corpo[v8], 0.18 + 0.42 * fade_lat)
						p6.y += (0.003 + 0.009 * fade_lat) * k_cab
			if nome == "hair" and absf(p6.x) > 0.058 * k_cab \
					and p6.y < altura * 0.905 and p6.z < 0.020 * k_cab:
				# Lateral curta genérica: a aba atrás da orelha
				# recolhe p/ a pele e sobe (sem aba escura solta).
				var fade_g: float = clampf(
					(altura * 0.905 - p6.y) / (0.045 * k_cab), 0.0, 1.0)
				p6 = p6.lerp(pos_corpo[v8], 0.16 + 0.34 * fade_g)
				p6.y += (0.002 + 0.007 * fade_g) * k_cab
			if nome == "hair" and absf(p6.x) > 0.052 * k_cab \
					and p6.y > altura * (0.80 if nome == "long" else 0.838) \
					and p6.y < altura * 0.92 \
					and p6.z > -0.078 * k_cab and p6.z < 0.035 * k_cab:
				# Zona da orelha: a camada encosta na pele e sobe —
				# sem isto vira mancha preta flutuando sobre a orelha
				# no close lateral (print do aparelho).
				var zona_orelha: float = clampf((absf(p6.x) - 0.052 * k_cab)
					/ (0.018 * k_cab), 0.0, 1.0)
				# Recolhe p/ dentro e p/ cima (cabelo termina acima
				# da orelha): colar na pele virava retalho escuro
				# sobre a orelha no close lateral.
				p6 = p6.lerp(pos_corpo[v8], 0.42 * zona_orelha)
				p6.y += 0.018 * k_cab * zona_orelha
				p6.x *= 1.0 - 0.14 * zona_orelha
			if nome == "hair" and estilo != "comprido" \
					and absf(p6.x) > 0.050 * k_cab \
					and p6.y < altura * 0.902 \
					and p6.z > -0.070 * k_cab and p6.z < 0.035 * k_cab:
				# Aba sobre a orelha: sobe p/ a linha do fade e
				# encosta no cranio. Sem isto era o retalho preto
				# em forma de orelha em todo close lateral.
				var zona_fade: float = clampf(
					(absf(p6.x) - 0.050 * k_cab) / (0.020 * k_cab), 0.0, 1.0) \
					* clampf((p6.z + 0.070 * k_cab) / (0.025 * k_cab), 0.0, 1.0) \
					* clampf((0.035 * k_cab - p6.z) / (0.025 * k_cab), 0.0, 1.0)
				p6.y = lerpf(p6.y, altura * 0.902, zona_fade * 0.85)
				p6 = p6.lerp(pos_corpo[v8], zona_fade * 0.30)
			if nome == "hair" and estilo == "comprido" \
					and absf(p6.x) > 0.052 * k_cab \
					and p6.y > altura * 0.82 and p6.y < altura * 0.92 \
					and p6.z > -0.070 * k_cab and p6.z < 0.035 * k_cab:
				# Comprido: camada do topo recua p/ tras da orelha
				# (cobre sem lasca na mandibula).
				p6.z -= 0.018 * k_cab
				p6.y += 0.008 * k_cab
			if nome == "beard" or nome == "goatee":
				# Boca livre: a camada recua na linha dos lábios (o
				# bigode fica acima, o cavanhaque abaixo) em vez de
				# pintar a boca de preto.
				var olho_ctx: Vector3 = ctx.get("olho",
					Vector3(0, altura * 0.93, 0.1))
				var boca_y: float = olho_ctx.y - 0.064 * k_cab
				var perto_boca: float = exp(-pow((p6.y - boca_y)
					/ (0.0085 * k_cab), 2.0)) \
					* clampf(1.0 - absf(p6.x) / (0.042 * k_cab), 0.0, 1.0)
				if perto_boca > 0.02:
					p6 = p6.lerp(pos_corpo[v8], 0.80 * perto_boca)
				if nome == "goatee" and str(ctx.get("identidade", "")) == "marley":
					# Faixa no queixo/mandíbula, bochecha limpa, bigode
					# fino: laterais da camada recuam p/ a pele.
					var lateral_b: float = clampf(
						(absf(p6.x) - 0.034 * k_cab) / (0.020 * k_cab), 0.0, 1.0)
					var faixa_queixo: float = clampf(
						(olho_ctx.y - 0.088 * k_cab - p6.y) / (0.02 * k_cab), 0.0, 1.0)
					p6 = p6.lerp(pos_corpo[v8],
						0.22 * lateral_b * (1.0 - faixa_queixo * 0.55))
					var bigode: float = exp(-pow((p6.y - boca_y
						- 0.011 * k_cab) / (0.005 * k_cab), 2.0))
					p6 = p6.lerp(pos_corpo[v8], 0.12 * bigode)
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
	# UV/UV2/ossos/pesos vêm pré-calculados de _carregar() (topologia
	# da camada, iguais p/ toda identidade); duplicate() porque os
	# fios soltos apensam nestes arrays logo abaixo.
	var uv: PackedVector2Array = \
		(lay["uv_camada"] as PackedVector2Array).duplicate()
	var uv2: PackedVector2Array = \
		(lay["uv2_camada"] as PackedVector2Array).duplicate()
	var ossos: PackedInt32Array = \
		(lay["ossos_suaves"] as PackedInt32Array).duplicate()
	var pesos: PackedFloat32Array = \
		(lay["pesos_suaves"] as PackedFloat32Array).duplicate()
	var cor := PackedColorArray()
	cor.resize(n)
	for li3: int in n:
		var v4: int = ids[li3]
		var cor_camada: Color = _cor_camada(ctx, nome, v4, pos_corpo[v4],
			tecido[li3]).srgb_to_linear()
		cor_camada.a = clampf(pos[li3].y / float(ctx["altura"]), 0.0, 1.0)
		cor[li3] = cor_camada
	var idx: PackedInt32Array = lay["idx"] as PackedInt32Array
	# Bermuda: recorte exato dos triângulos na altura da barra.
	# Cada face é recortada como polígono contra o plano Y=limite; os
	# vértices de interseção recebem UV, cor e pesos interpolados. Isso
	# elimina a antiga borda serrilhada causada pelo teste de centroide.
	if nome == "pants" and bool(ctx.get("bermuda", false)):
		var limite_barra: float = float(ctx["altura"]) * 0.425
		var idx_b := PackedInt32Array()
		var idx_original: PackedInt32Array = idx
		# A mesma aresta compartilhada por dois triângulos precisa gerar
		# um único vértice de corte. Sem cache, cada face criava uma cópia,
		# abrindo microfendas e fazendo a bainha contar arestas internas como borda.
		var intersecoes_barra: Dictionary = {}
		for tri_b: int in range(0, idx_original.size(), 3):
			var poligono: Array[Dictionary] = []
			for canto_b: int in 3:
				var id_b: int = idx_original[tri_b + canto_b]
				poligono.append({"id": id_b, "p": pos[id_b]})
			var recortado: Array[Dictionary] = []
			for lado_b: int in poligono.size():
				var atual_b: Dictionary = poligono[lado_b]
				var anterior_b: Dictionary = poligono[(lado_b - 1 + poligono.size()) % poligono.size()]
				var pa_b: Vector3 = anterior_b["p"]
				var pb_b: Vector3 = atual_b["p"]
				var dentro_a: bool = pa_b.y >= limite_barra
				var dentro_b: bool = pb_b.y >= limite_barra
				if dentro_a != dentro_b:
					var t_b: float = clampf((limite_barra - pa_b.y) / (pb_b.y - pa_b.y), 0.0, 1.0)
					var ia_b: int = int(anterior_b["id"])
					var ib_b: int = int(atual_b["id"])
					var chave_intersecao: String = str(mini(ia_b, ib_b)) + ":" + str(maxi(ia_b, ib_b))
					var novo_b: int
					if intersecoes_barra.has(chave_intersecao):
						novo_b = int(intersecoes_barra[chave_intersecao])
					else:
						novo_b = pos.size()
						intersecoes_barra[chave_intersecao] = novo_b
						pos.append(pa_b.lerp(pb_b, t_b))
						cor.append(cor[ia_b].lerp(cor[ib_b], t_b))
						uv.append(uv[ia_b].lerp(uv[ib_b], t_b))
						uv2.append(uv2[ia_b].lerp(uv2[ib_b], t_b))
						# Combina influências por identidade do osso, não por slot.
						var influencia_b: Dictionary = {}
						for slot_b: int in 4:
							var osso_a_b: int = ossos[ia_b * 4 + slot_b]
							var osso_b_b: int = ossos[ib_b * 4 + slot_b]
							influencia_b[osso_a_b] = float(influencia_b.get(osso_a_b, 0.0)) + pesos[ia_b * 4 + slot_b] * (1.0 - t_b)
							influencia_b[osso_b_b] = float(influencia_b.get(osso_b_b, 0.0)) + pesos[ib_b * 4 + slot_b] * t_b
						var ossos_intersecao: Array = influencia_b.keys()
						ossos_intersecao.sort_custom(func(a: Variant, b: Variant) -> bool:
							return float(influencia_b[a]) > float(influencia_b[b]))
						var soma_peso_b: float = 0.0
						for osso_intersecao: Variant in ossos_intersecao:
							soma_peso_b += float(influencia_b[osso_intersecao])
						for slot_final_b: int in 4:
							if slot_final_b < ossos_intersecao.size() and soma_peso_b > 0.0001:
								var osso_final_b: int = int(ossos_intersecao[slot_final_b])
								ossos.append(osso_final_b)
								pesos.append(float(influencia_b[osso_final_b]) / soma_peso_b)
							else:
								ossos.append(0)
								pesos.append(0.0)
					recortado.append({"id": novo_b, "p": pos[novo_b]})
				if dentro_b:
					recortado.append(atual_b)
			for fan_b: int in range(1, recortado.size() - 1):
				idx_b.append(int(recortado[0]["id"]))
				idx_b.append(int(recortado[fan_b]["id"]))
				idx_b.append(int(recortado[fan_b + 1]["id"]))
		idx = idx_b
		# Bainha dobrada: identifica apenas as arestas abertas do novo
		# contorno de corte e cria uma faixa estreita de tecido virada
		# para dentro. A faixa compartilha a deformação dos vértices.
		var contagem_aresta: Dictionary = {}
		var pares_aresta: Dictionary = {}
		for tri_h: int in range(0, idx.size(), 3):
			for lado_h: int in 3:
				var va_h: int = idx[tri_h + lado_h]
				var vb_h: int = idx[tri_h + ((lado_h + 1) % 3)]
				if absf(pos[va_h].y - limite_barra) > 0.0001 or absf(pos[vb_h].y - limite_barra) > 0.0001:
					continue
				var menor_h: int = mini(va_h, vb_h)
				var maior_h: int = maxi(va_h, vb_h)
				var chave_h: String = str(menor_h) + ":" + str(maior_h)
				contagem_aresta[chave_h] = int(contagem_aresta.get(chave_h, 0)) + 1
				pares_aresta[chave_h] = [menor_h, maior_h]
		var vertice_dobra: Dictionary = {}
		for chave_dobra: Variant in contagem_aresta.keys():
			if int(contagem_aresta[chave_dobra]) != 1:
				continue
			var par_dobra: Array = pares_aresta[chave_dobra]
			for original_dobra: int in par_dobra:
				if vertice_dobra.has(original_dobra):
					continue
				var novo_dobra: int = pos.size()
				vertice_dobra[original_dobra] = novo_dobra
				pos.append(pos[original_dobra] + Vector3(0.0, -0.012 * float(ctx["altura"]) / 1.8, -0.0015))
				cor.append(cor[original_dobra].darkened(0.16))
				uv.append(uv[original_dobra] + Vector2(0.0, -0.012))
				uv2.append(uv2[original_dobra])
				for slot_dobra: int in 4:
					ossos.append(ossos[original_dobra * 4 + slot_dobra])
					pesos.append(pesos[original_dobra * 4 + slot_dobra])
		for chave_costura: Variant in contagem_aresta.keys():
			if int(contagem_aresta[chave_costura]) != 1:
				continue
			var par_costura: Array = pares_aresta[chave_costura]
			var a_costura: int = int(par_costura[0])
			var b_costura: int = int(par_costura[1])
			var a_dobra: int = int(vertice_dobra[a_costura])
			var b_dobra: int = int(vertice_dobra[b_costura])
			idx.append_array(PackedInt32Array([a_costura, b_costura, b_dobra,
				a_costura, b_dobra, a_dobra]))
	# Gola polo em painéis próprios sobre a superfície da camisa. Os
	# vértices herdam os quatro pesos do vértice corporal mais próximo,
	# então acompanham o tronco sem criar um segundo esqueleto.
	if nome == "shirt" and bool(ctx.get("polo", false)):
		var escala_gola: float = float(ctx["altura"]) / 1.8
		var h_gola: float = float(ctx["altura"])
		var camisa_gola: Color = (ctx["camisa"] as Color).lightened(0.12).srgb_to_linear()
		var base_gola: int = pos.size()
		var pontos_gola: Array[Vector3] = [
			Vector3(-0.018, 0.902, 0.112),
			Vector3(-0.052, 0.902, 0.103),
			Vector3(-0.064, 0.878, 0.106),
			Vector3(-0.020, 0.884, 0.119),
			Vector3(0.018, 0.902, 0.112),
			Vector3(0.052, 0.902, 0.103),
			Vector3(0.064, 0.878, 0.106),
			Vector3(0.020, 0.884, 0.119)
		]
		for ponto_g: Vector3 in pontos_gola:
			var p_g: Vector3 = Vector3(ponto_g.x * escala_gola,
				ponto_g.y * h_gola, ponto_g.z * escala_gola)
			p_g.z += 0.0025 * escala_gola
			var mais_proximo: int = 0
			var menor_dist: float = INF
			for v_g: int in n:
				var dist_g: float = pos[v_g].distance_squared_to(p_g)
				if dist_g < menor_dist:
					menor_dist = dist_g
					mais_proximo = v_g
			pos.append(p_g)
			cor.append(camisa_gola)
			uv.append(Vector2(p_g.x / escala_gola + 0.5, p_g.y / h_gola))
			uv2.append(Vector2(0.0, 0.0))
			for peso_g: int in 4:
				ossos.append(ossos[mais_proximo * 4 + peso_g])
				pesos.append(pesos[mais_proximo * 4 + peso_g])
		# Costas da gola e laterais finas fecham a borda dos dois
		# painéis. A espessura é pequena para não criar volume exagerado.
		for i_g: int in 8:
			var frente_g: Vector3 = pos[base_gola + i_g]
			var tras_g: Vector3 = frente_g + Vector3(0.0, 0.0,
				-0.0035 * escala_gola)
			pos.append(tras_g)
			cor.append(camisa_gola.darkened(0.18))
			uv.append(uv[base_gola + i_g])
			uv2.append(Vector2(0.0, 0.0))
			for peso_g2: int in 4:
				ossos.append(ossos[(base_gola + i_g) * 4 + peso_g2])
				pesos.append(pesos[(base_gola + i_g) * 4 + peso_g2])
		# Dois botões pequenos em discos triangulados, separados da
		# pintura da carcela. A posição acompanha a escala do personagem.
		for y_rel_botao: float in [0.835, 0.865]:
			var centro_botao: Vector3 = Vector3(0.0,
				y_rel_botao * h_gola, 0.123 * escala_gola)
			var base_botao: int = pos.size()
			var cor_botao: Color = Color(0.24, 0.23, 0.21).srgb_to_linear()
			var amostras_botao: Array[Vector3] = [centro_botao]
			for seg_botao: int in 8:
				var ang_botao: float = TAU * float(seg_botao) / 8.0
				amostras_botao.append(centro_botao + Vector3(
					cos(ang_botao) * 0.0038 * escala_gola,
					sin(ang_botao) * 0.0038 * escala_gola, 0.0))
			for ponto_botao: Vector3 in amostras_botao:
				var amostra_proxima: int = 0
				var distancia_amostra: float = INF
				for v_amostra: int in n:
					var dist_amostra: float = pos[v_amostra].distance_squared_to(ponto_botao)
					if dist_amostra < distancia_amostra:
						distancia_amostra = dist_amostra
						amostra_proxima = v_amostra
				pos.append(ponto_botao)
				cor.append(cor_botao)
				uv.append(Vector2(ponto_botao.x / escala_gola + 0.5,
					ponto_botao.y / h_gola))
				uv2.append(Vector2(0.0, 0.0))
				for peso_botao: int in 4:
					ossos.append(ossos[amostra_proxima * 4 + peso_botao])
					pesos.append(pesos[amostra_proxima * 4 + peso_botao])
			for tri_botao: int in 8:
				idx.append(base_botao)
				idx.append(base_botao + 1 + tri_botao)
				idx.append(base_botao + 1 + ((tri_botao + 1) % 8))
		idx.append_array(PackedInt32Array([
			base_gola, base_gola + 1, base_gola + 2,
			base_gola, base_gola + 2, base_gola + 3,
			base_gola + 4, base_gola + 6, base_gola + 5,
			base_gola + 4, base_gola + 7, base_gola + 6,
			base_gola + 8, base_gola + 10, base_gola + 9,
			base_gola + 8, base_gola + 11, base_gola + 10,
			base_gola + 12, base_gola + 13, base_gola + 14,
			base_gola + 12, base_gola + 14, base_gola + 15,
			base_gola, base_gola + 8, base_gola + 9,
			base_gola, base_gola + 9, base_gola + 1,
			base_gola + 1, base_gola + 9, base_gola + 10,
			base_gola + 1, base_gola + 10, base_gola + 2,
			base_gola + 2, base_gola + 10, base_gola + 11,
			base_gola + 2, base_gola + 11, base_gola + 3,
			base_gola + 3, base_gola + 11, base_gola + 8,
			base_gola + 3, base_gola + 8, base_gola
		]))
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
	var teto: int = 7
	var comp_min: float = 0.005
	var comp_max: float = 0.010
	match estilo:
		"cacheado":
			teto = 23
			comp_min = 0.006
			comp_max = 0.011
		"comprido":
			teto = 9 if nome == "hair" else 12
			comp_min = 0.008 if nome == "hair" else 0.012
			comp_max = 0.016 if nome == "hair" else 0.022
		"curto", "coque":
			teto = 4
			comp_min = 0.005
			comp_max = 0.009
		"grisalho":
			teto = 3
			comp_min = 0.007
			comp_max = 0.012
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
		if nome == "hair" and absf(p.x) > 0.062 * k and p.z < 0.025 * k:
			continue  # lateral/nuca: fio solto aqui vira fragmento
		if nome == "hair" and p.z > 0.040 * k:
			continue  # franja/testa: fio solto lia espinho preto
		var h: float = _hash01(p.x * 91.7, p.y * 57.3, p.z * 73.9)
		if h > 0.34:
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
		lado_v = lado_v.normalized() * 0.0016 * k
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
		var tom: float = 0.90 + 0.22 * h
		var cor_fio := Color(base_cor.r * tom, base_cor.g * tom,
			base_cor.b * tom).srgb_to_linear()
		var cor_ponta: Color = cor_fio.lerp(
			Color(0.5, 0.45, 0.4).srgb_to_linear(), 0.18)
		cor_fio.a = clampf(p.y / altura, 0.0, 1.0)
		cor_ponta.a = cor_fio.a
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
	# Vinco vertical ao redor do corpo/perna + amassado fino: a roupa
	# ganha sombra de dobra própria, não depende só da luz da cena.
	var angulo: float = atan2(p.z, p.x)
	var f: float = 0.95 + 0.050 * sin(angulo * 9.0 + p.y * 7.0) + \
		0.030 * sin(p.x * 52.0 + p.y * 18.0) + \
		0.022 * sin(p.z * 58.0 - p.y * 26.0)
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
		# Fio fino descendo (periodo ~7mm) + mecha media discreta.
		# A versao antiga tinha faixa larga de 7cm com mancha
		# cinza: no close o cavanhaque lia como borrao pintado.
		var mecha_b: float = 0.5 + 0.5 * sin(p.x * 210.0 + p.y * 60.0
			+ sin(p.y * 90.0) * 1.5)
		var fio_b: float = 0.5 + 0.5 * sin(p.x * 880.0 + p.y * 320.0
			+ sin(p.x * 150.0) * 2.0)
		var nb: float = 0.96 + 0.06 * mecha_b + 0.04 * (fio_b - 0.5)
		# Base levantada um tico: cavanhaque/barba nao leem mancha preta.
		var cb := Color(base.r * nb + 0.070, base.g * nb + 0.058,
			base.b * nb + 0.038)
		# Fios claros esparsos (nao mancha): so onde o fio fino pega.
		cb = cb.lerp(Color(0.52, 0.50, 0.47),
			clampf(fio_b - 0.97, 0.0, 1.0) * 0.45)
		return cb.lerp(pele, mistura_pele) if mistura_pele > 0.0 else cb
	var mecha: float = 0.5 + 0.5 * sin(angulo * 6.0 + p.y * 16.0
		+ sin(angulo * 3.0) * 1.6)
	var fio: float = 0.5 + 0.5 * sin(angulo * 46.0 + p.y * 60.0)
	var n: float = 0.70 + 0.62 * mecha + 0.14 * (fio - 0.5)
	var c := Color(base.r * n, base.g * n, base.b * n)
	if base.get_luminance() < 0.2:
		# Cabelo preto puro + linear = silhueta; levanta um tico quente
		# (como já fazia a barba) p/ mecha existir sob luz de casa.
		c = Color(c.r + 0.150, c.g + 0.120, c.b + 0.090)
	var brilho: Color = base.lerp(Color(1.0, 0.94, 0.82), 0.38)
	var mecha2: float = mecha * mecha
	c = c.lerp(brilho, mecha2 * mecha2 * (0.04 if estilo == "grisalho" else 0.26))
	if estilo == "grisalho":
		# Grisalho fosco e quente: nada de mecha branca/prateada
		# (base clara x mecha x lift do shader = capacete branco).
		c = c.lerp(Color(0.46, 0.44, 0.41), 0.38 + mecha2 * mecha * 0.10)
		c = c.darkened(0.06)
	elif base.get_luminance() > 0.45:  # loiro: mechas claras, raiz escura
		c = Color(c.r * 0.90, c.g * 0.88, c.b * 0.92)
		c = c.lerp(Color(0.90, 0.78, 0.54), mecha2 * mecha * 0.10)
		var raiz: float = clampf((p.y / altura - 0.86) / 0.10, 0.0, 1.0)
		c = c.lerp(base.darkened(0.35), raiz * 0.35)
	if estilo == "social":  # risca lateral suave
		var k: float = altura / 1.8
		var risca: float = exp(-pow((p.x - 0.030 * k) / (0.009 * k), 2.0))
		c = c.darkened(0.08 * risca
			* clampf((p.y / altura - 0.88) * 8.0, 0.0, 1.0))
	return c.lerp(pele, mistura_pele) if mistura_pele > 0.0 else c


static func _cor_camada(ctx: Dictionary, nome: String, v: int,
		p: Vector3, peso_tecido: float = 0.0) -> Color:
	var s: float = float(ctx["escala"])
	var altura: float = float(ctx["altura"])
	var k: float = altura / 1.8
	var sujeira: float = float(ctx.get("sujeira", 0.05))
	# Banda de borda (gola/punho/barra/cós): peso_tecido alto perto da
	# borda da camada. Escurece + pesponto tracejado logo dentro dela —
	# é a costura que separa roupa de "pele pintada da cor da camisa".
	var banda: float = clampf((peso_tecido - 0.55) / 0.45, 0.0, 1.0)
	var pesponto: float = clampf(1.0 - absf(peso_tecido - 0.30) / 0.10,
		0.0, 1.0) * (0.5 + 0.5 * sin((p.x + p.y + p.z) * 260.0 / k))
	match nome:
		"shirt":
			var camisa: Color = ctx["camisa"] as Color
			var altura_c: float = float(ctx["altura"])
			if bool(ctx.get("polo", false)) and p.z > 0.09 * s:
				# Polo: carcela curta, concentrada logo abaixo da gola.
				var faixa_polo: float = clampf((p.y / altura - 0.805) / 0.105, 0.0, 1.0)
				var dentro_carcela: bool = absf(p.x) < 0.0075 * s and faixa_polo > 0.0
				if dentro_carcela:
					var botao_polo: float = 0.0
					for y_botao in [0.835, 0.865]:
						botao_polo = maxf(botao_polo, exp(-pow((p.y / altura - y_botao) / 0.0045, 2.0)))
					return camisa.darkened(0.12 + 0.34 * botao_polo)
				# Duas pontas discretas da gola, desenhadas na face frontal.
				var y_rel_polo: float = p.y / altura
				var x_rel_polo: float = absf(p.x) / s
				var ponta_gola: float = clampf(1.0 - absf(y_rel_polo - (0.902 - x_rel_polo * 0.72)) / 0.009, 0.0, 1.0)
				if x_rel_polo > 0.012 and x_rel_polo < 0.058 and ponta_gola > 0.0:
					return camisa.lightened(0.17).darkened(0.08 * ponta_gola)
			elif bool(ctx["botoes"]) and absf(p.x) < 0.0075 * s and \
					p.z > 0.09 * s and p.y > 0.52 * altura:
				# Carcela fina + botão pontual para camisas tradicionais.
				var botao: float = 1.0 if 0.5 + 0.5 \
					* sin(p.y * 150.0 / k) > 0.86 else 0.0
				return camisa.darkened(0.10 + 0.22 * botao)
			var c: Color = _dobra(camisa, p)
			if bool(ctx.get("estampa", false)):
				# Estampa miuda (florzinha/ponto) em duas escalas:
				# blusa legivel como tecido, nunca pele pintada.
				var ponto: float = sin(p.x * 560.0 / k + sin(p.y * 440.0 / k) * 2.0) \
					* sin(p.y * 600.0 / k + sin(p.x * 400.0 / k) * 2.0)
				var flor: float = smoothstep(0.62, 0.95, ponto)
				c = c.lerp(camisa.lightened(0.38), flor * 0.10)
				c = c.lerp(Color(0.92, 0.85, 0.70),
					smoothstep(0.90, 0.99, ponto) * 0.18)
			# Costura do ombro e da lateral.
			var costura_ombro: float = exp(-pow((absf(p.x) - 0.185 * k)
				/ (0.006 * k), 2.0)) * clampf((p.y / altura - 0.74)
				* 6.0, 0.0, 1.0)
			c = c.darkened(0.10 * costura_ombro)
			var costura_lat: float = exp(-pow((absf(p.x) - 0.165 * k)
				/ (0.005 * k), 2.0)) * clampf(1.0 - absf(p.z)
				/ (0.05 * k), 0.0, 1.0)
			c = c.darkened(0.08 * costura_lat)
			# Bolso no peito (contorno) p/ camisa sem botões.
			if not bool(ctx["botoes"]) and not bool(ctx.get("feminino", false)) \
					and p.z > 0.08 * k \
					and p.y > altura * 0.665 and p.y < altura * 0.755:
				var bx: float = absf(p.x + 0.085 * k)
				var borda_bolso: float = clampf(1.0 - minf(
					absf(bx - 0.038 * k), minf(absf(p.y - altura * 0.755),
					absf(p.y - altura * 0.672))) / (0.004 * k), 0.0, 1.0)
				if bx < 0.042 * k:
					c = c.darkened(0.04 + 0.09 * borda_bolso)
			c = c.darkened(0.07 * banda)
			c = c.lerp(camisa.lightened(0.35), pesponto * 0.16)
			# Suor/poeira: axila e barra mais sujas, peito desbotado.
			var axila: float = exp(-pow((absf(p.x) - 0.17 * k)
				/ (0.05 * k), 2.0)) * exp(-pow((p.y / altura - 0.72)
				/ 0.05, 2.0))
			c = c.darkened(0.08 * axila * (0.4 + sujeira))
			c = c.lerp(Color(0.45, 0.40, 0.34),
				sujeira * 0.16 * clampf(1.0 - p.y / (altura * 0.62),
				0.0, 1.0))
			# Rasgo contido (sobrevivente/contaminado, Frente AZ):
			# mancha escura de tecido gasto + borda desfiada clara,
			# ~6cm, posição do indivíduo. Pintura, sem tri novo e
			# sem virar estampa/logo.
			var rasgo: float = float(ctx.get("rasgo", 0.0))
			if rasgo > 0.0 and p.z > 0.02 * k:
				var rx: float = float(ctx.get("rasgo_x", 0.06)) * k
				var ry: float = float(ctx.get("rasgo_y", 0.67)) * altura
				var dr: float = sqrt(pow((p.x - rx) / (0.034 * k), 2.0)
					+ pow((p.y - ry) / (0.045 * k), 2.0))
				var nucleo: float = clampf(1.0 - dr, 0.0, 1.0)
				var borda_r: float = clampf(1.0 - absf(dr - 1.0) / 0.35,
					0.0, 1.0)
				c = c.darkened(0.30 * rasgo * nucleo)
				c = c.lerp(camisa.lightened(0.30),
					0.22 * rasgo * borda_r * (1.0 - nucleo))
			return c
		"pants":
			if str(ctx["calcado"]) == "bota" and p.y < 0.145 * altura:
				return _dobra(ctx["cor_calcado"] as Color, p).darkened(
					0.18 * banda)
			var calca: Color = ctx["calca"] as Color
			var altura_calca: float = float(ctx["altura"])
			var c2: Color = _dobra(calca, p)
			if bool(ctx.get("bermuda", false)):
				var altura_rel_bermuda: float = p.y / altura_calca
				var barra_bermuda: float = exp(-pow((altura_rel_bermuda - 0.425) / 0.006, 2.0))
				var pesponto_bermuda: float = exp(-pow((altura_rel_bermuda - 0.414) / 0.0022, 2.0))
				var desgaste_jeans: float = sin(p.x * 185.0 / k + sin(p.z * 130.0 / k) * 1.7) * sin(p.y * 240.0 / k)
				c2 = c2.lerp(calca.lightened(0.30), clampf(desgaste_jeans, 0.0, 1.0) * 0.075)
				c2 = c2.darkened(0.16 * barra_bermuda)
				c2 = c2.lerp(calca.lightened(0.34), barra_bermuda * 0.22)
				c2 = c2.lerp(Color(0.48, 0.57, 0.68), pesponto_bermuda * 0.52)
			# Bolso frontal (arco), braguilha, costura lateral, cós.
			if p.z > 0.05 * k and p.y > altura * 0.47 \
					and p.y < altura * 0.565:
				var arco: float = absf(sqrt(pow(absf(p.x) - 0.105 * k, 2.0)
					+ pow(p.y - altura * 0.555, 2.0)) - 0.052 * k)
				c2 = c2.darkened(0.18 * clampf(1.0 - arco
					/ (0.005 * k), 0.0, 1.0))
				var braguilha: float = exp(-pow(p.x / (0.004 * k), 2.0)) \
					* clampf((p.y / altura - 0.47) * 8.0, 0.0, 1.0)
				c2 = c2.darkened(0.22 * braguilha)
			var lateral: float = exp(-pow((absf(p.x) - 0.175 * k)
				/ (0.005 * k), 2.0)) * clampf(1.0 - absf(p.z)
				/ (0.06 * k), 0.0, 1.0)
			c2 = c2.darkened(0.14 * lateral)
			# Joelho gasto/desbotado e barra suja de poeira.
			var joelho: float = exp(-pow((p.y / altura - 0.28) / 0.045,
				2.0)) * clampf(p.z / (0.08 * k), 0.0, 1.0)
			c2 = c2.lerp(calca.lightened(0.30), joelho * 0.20)
			c2 = c2.darkened(0.11 * banda)
			c2 = c2.lerp(calca.lightened(0.35), pesponto * 0.15)
			c2 = c2.lerp(Color(0.42, 0.37, 0.30),
				sujeira * 0.28 * clampf(1.0 - p.y / (altura * 0.30),
				0.0, 1.0))
			# Joelho rasgado de um lado só (mesmo rasgo da camisa).
			var rasgo_p: float = float(ctx.get("rasgo", 0.0))
			if rasgo_p > 0.0 and p.z > 0.02 * k:
				var lado_r: float = 1.0 if float(ctx.get("rasgo_x", 0.06)) \
					>= 0.0 else -1.0
				var dr_p: float = sqrt(pow((p.x - lado_r * 0.085 * k)
					/ (0.038 * k), 2.0)
					+ pow((p.y - altura * 0.28) / (0.042 * k), 2.0))
				var nucleo_p: float = clampf(1.0 - dr_p, 0.0, 1.0)
				c2 = c2.darkened(0.28 * rasgo_p * nucleo_p)
				c2 = c2.lerp(calca.lightened(0.32), 0.20 * rasgo_p
					* clampf(1.0 - absf(dr_p - 1.0) / 0.35, 0.0, 1.0)
					* (1.0 - nucleo_p))
			return c2
		"belt":
			if absf(p.x) < 0.022 * s and p.z > 0.08 * s and \
					p.y > 0.52 * altura:
				return Color(0.55, 0.47, 0.33)  # fivela
			# Passantes do cinto.
			var passante: float = 0.5 + 0.5 * sin(atan2(p.x, p.z) * 5.0)
			return Color(0.20, 0.14, 0.09).darkened(0.25
				* clampf(passante - 0.82, 0.0, 1.0) * 5.0)
		"shoe":
			var calcado: Color = ctx["cor_calcado"] as Color
			var c3: Color = calcado
			if p.y < 0.020 * s:
				c3 = Color(0.16, 0.15, 0.14)  # sola
			elif p.y < 0.032 * s:
				c3 = Color(0.52, 0.50, 0.47)  # entressola
			elif p.z > 0.135 * s:
				c3 = calcado.darkened(0.30)  # biqueira
			elif p.z < -0.045 * s:
				c3 = calcado.darkened(0.18)  # calcanhar
			# Cadarço: faixas claras cruzando o peito do pé.
			if p.y > 0.045 * s and p.z > 0.01 * s and p.z < 0.115 * s \
					and absf(absf(p.x) - 0.082 * k) < 0.035 * k:
				var faixa: float = 0.5 + 0.5 * sin(p.z * 330.0 / k
					+ absf(p.x) * 60.0 / k)
				if faixa > 0.86:
					c3 = c3.lerp(Color(0.70, 0.68, 0.64), 0.35)
			c3 = c3.lerp(Color(0.40, 0.35, 0.29),
				sujeira * 0.30 * clampf(1.0 - p.y / (0.09 * k), 0.0, 1.0))
			return c3
		"hair", "long":
			var estilo_c: String = str(ctx["estilo"])
			# Pluma contida: a antiga (0,62-0,80 p/ pele pura)
			# abria ilhas claras nas têmporas/linha do cabelo,
			# onde o triângulo da borda é grande. Agora só o fio
			# da borda mistura, e p/ pele já tingida de cabelo
			# (sombra de raiz), nunca pele clara pura.
			var pluma: float = 0.36
			if estilo_c == "curto" or estilo_c == "coque":
				pluma = 0.42
			elif estilo_c == "grisalho":
				pluma = 0.40
			elif estilo_c == "cacheado":
				pluma = 0.38
			elif estilo_c == "comprido":
				pluma = 0.36
			var mistura_cab: float = pow(peso_tecido, 3.4) * pluma
			return _fio(ctx["cabelo"] as Color, p, mistura_cab,
				(ctx["pele"] as Color).lerp(ctx["cabelo"] as Color, 0.5),
				estilo_c, altura)
		"beard", "goatee":
			var base_barba: Color = ctx["cabelo"] as Color
			if str(ctx["estilo"]) == "grisalho":
				base_barba = base_barba.darkened(0.10)
			else:
				base_barba = base_barba.lerp(Color(0.26, 0.21, 0.18), 0.42)
			if str(ctx.get("identidade", "")) == "amaric" \
					and nome == "beard":
				# Referência: barba cheia preta com grisalho forte
				# no queixo e nas laterais baixas, bigode escuro.
				var olho_b: Vector3 = ctx.get("olho",
					Vector3(0, altura * 0.93, 0.1))
				var grisalho_q: float = clampf(
					(olho_b.y - 0.088 * k - p.y) / (0.036 * k), 0.0, 1.0)
				base_barba = base_barba.lerp(Color(0.58, 0.56, 0.53),
					grisalho_q * 0.42)
			if str(ctx.get("identidade", "")) == "josias":
				base_barba = Color(0.36, 0.34, 0.32)
			# Borda superior (bochecha) com pluma extra: sem isto
			# a barba terminava em faixa reta de máscara no close.
			var olho_c: Vector3 = ctx.get("olho",
				Vector3(0, altura * 0.93, 0.1))
			var topo_bochecha: float = clampf(
				(p.y - olho_c.y + 0.075 * k) / (0.030 * k), 0.0, 1.0)
			var mistura_barba: float = clampf(0.06
				+ pow(peso_tecido, 2.6) * 0.62
				+ topo_bochecha * 0.65 * peso_tecido, 0.0, 0.88)
			return _fio(base_barba, p, mistura_barba,
				(ctx["pele"] as Color).lerp(base_barba, 0.45),
				nome, altura)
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
		metalico: float = 0.0, emissivo: float = 0.0,
		especular: float = 0.5) -> StandardMaterial3D:
	var chave: String = "c_%s_%0.3f_%0.3f_%0.3f_%0.3f" % [cor.to_html(),
		rugosidade, metalico, emissivo, especular]
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metalico
	m.metallic_specular = especular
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


# ------------------------------------------------- variedade do fundo
## Frente AZ: vizinho/sobrevivente/contaminado/genérico ganham
## identidade própria (porte/etnia/idade/cabelo/barba/roupa/postura)
## derivada de seed determinística — mesma pessoa em qualquer LOD,
## era ou remontagem, e o pré-aquecimento (que chama montar direto)
## deriva igual ao personagem.gd (que chama aplicar_variedade antes
## p/ sincronizar material/postura/cansaço). Elenco principal
## (marley/amaric/marquise/josias/kaick/vizinha=Marta), explícito ou
## inferido, NUNCA é tocado. Todos os eixos são quantizados em
## conjuntos pequenos: a variedade não cria chave de cache nova por
## instância — quem já era distinto continua 1 chave por pessoa+LOD,
## e genérico idêntico só varia pelo balde "semente_variedade"
## (personagem injeta instância % 8; teto de 8 assinaturas por
## conjunto de opções). Identidade de pessoa (vizinho_*/vizinha_*/
## sobrevivente_*) preserva altura/pele/camisa/calça/cabelo/estilo/
## idade que quem chama deu — a variedade preenche o que faltava
## (antes: volume/largura/etnia/barba/calçado/botões/olhos todos no
## default, clones de porte lado a lado). Identidade de classe
## (contaminado/genérico) também varia o que era default da classe
## (cabelo/calça iguais nos 4 contaminados, estilo/idade/feminino).
const _ELENCO: Array[String] = ["marley", "amaric", "marquise",
	"josias", "kaick", "vizinha"]


static func _var01(semente: int, sal: int) -> float:
	var h: int = (semente ^ (sal * 2654435761)) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h = (h ^ (h >> 16)) & 0xffffffff
	return float(h) / 4294967296.0


static func _var_pick(semente: int, sal: int, opcoes_pick: Array) -> Variant:
	var i: int = mini(int(_var01(semente, sal) * float(opcoes_pick.size())),
		opcoes_pick.size() - 1)
	return opcoes_pick[i]


static func _semente_variedade(op: Dictionary, identidade: String) -> int:
	# FNV-1a sobre identidade + o que distingue a pessoa nas opções
	# (quantizado: ajuste fino de cor/altura não troca a pessoa).
	var texto: String = identidade + "|" + \
		str(snappedf(_num(op, "altura", 1.78), 0.02))
	for chave_cor: String in ["pele", "camisa"]:
		var cor: Color = _cor(op, chave_cor, Color(0.5, 0.5, 0.5))
		texto += "|%.2f,%.2f,%.2f" % [snappedf(cor.r, 0.05),
			snappedf(cor.g, 0.05), snappedf(cor.b, 0.05)]
	if op.has("semente_variedade"):
		texto += "|b" + str(int(op["semente_variedade"]) % 8)
	var h: int = 2166136261
	for i: int in texto.length():
		h = ((h ^ texto.unicode_at(i)) * 16777619) & 0xffffffff
	return h


## Mesma inferência de elenco do montar (opções cruas, defaults
## iguais), p/ a variedade saber quem NÃO tocar.
static func _identidade_inferida(op: Dictionary) -> String:
	if _bool(op, "contaminado", false):
		return "contaminado"
	var feminino: bool = _bool(op, "feminino", false)
	var barba: bool = _bool(op, "barba", false)
	var cavanhaque: bool = _bool(op, "cavanhaque", false)
	var cabelo: Color = _cor(op, "cabelo", Color(0.09, 0.06, 0.04))
	var estilo: String = str(op.get("estilo_cabelo", ""))
	if estilo == "":
		if feminino:
			estilo = "comprido"
		elif barba and cabelo.get_luminance() > 0.5:
			estilo = "grisalho"
		elif barba:
			estilo = "curto"
		else:
			estilo = "social"
	var idade: float = _num(op, "idade",
		0.85 if estilo == "grisalho" else 0.15)
	var altura: float = _num(op, "altura", 1.78)
	var largura: float = _num(op, "largura", 1.0)
	var volume: float = _num(op, "volume", largura)
	if _bool(op, "oculos", false) and cavanhaque and estilo == "cacheado":
		return "kaick"
	if cavanhaque and estilo == "social" and idade <= 0.2 and altura >= 1.85:
		return "marley"
	if barba and estilo == "grisalho" and idade >= 0.85:
		return "josias"
	if barba and volume >= 1.2 and altura >= 1.82 \
			and _num(op, "etnia_afr", 0.38) >= 0.7:
		return "amaric"
	if feminino and estilo == "comprido" and altura <= 1.65 \
			and idade >= 0.35 and idade <= 0.65 \
			and _bool(op, "estampa", false):
		return "marquise"
	if feminino and altura <= 1.65 and idade >= 0.65 and idade <= 0.82 \
			and largura >= 1.05:
		return "vizinha"
	return ""


## Preenche a identidade do fundo; elenco volta intacto. Idempotente
## (marcador interno): personagem preenche 1x, montar não refaz.
static func aplicar_variedade(opcoes: Dictionary) -> Dictionary:
	var op: Dictionary = opcoes.duplicate()
	if bool(op.get("_variedade_aplicada", false)):
		return op
	var identidade: String = str(op.get("identidade", ""))
	if identidade == "":
		identidade = _identidade_inferida(op)
	if identidade in _ELENCO:
		return op
	var perfil: String = str(op.get("perfil", ""))
	var contaminado: bool = _bool(op, "contaminado", false) \
		or identidade == "contaminado" or perfil == "contaminado"
	var pessoa: bool = identidade.begins_with("vizinho_") \
		or identidade.begins_with("vizinha_") \
		or identidade.begins_with("sobrevivente_")
	var sobrevivente: bool = perfil == "sobrevivente" \
		or identidade.begins_with("sobrevivente_")
	var depois: bool = sobrevivente or contaminado \
		or str(op.get("era", "")) == "depois"
	if identidade == "":
		# Genérico carimbado: sem isto, cavanhaque+social+jovem+alto
		# derivado cairia na heurística do Marley na remontagem.
		identidade = "generico"
		op["identidade"] = identidade
	var sem: int = _semente_variedade(op, identidade)
	# --- sexo/idade/estilo (classe varia; pessoa preserva) ---
	if not op.has("feminino") and not pessoa:
		op["feminino"] = _var01(sem, 1) < (0.28 if contaminado else 0.5)
	var feminino: bool = _bool(op, "feminino", false)
	if not pessoa and (not op.has("idade")
			or (contaminado and _num(op, "idade", 0.15) <= 0.2)):
		# Contaminado vinha com idade default de classe (0,15/0,18):
		# ninguém curado tem 18 anos em todos os 4.
		op["idade"] = _var_pick(sem, 2, [0.24, 0.38, 0.52, 0.66, 0.78]) \
			if contaminado else _var_pick(sem, 2,
			[0.18, 0.32, 0.46, 0.60, 0.74])
	var idade: float = clampf(_num(op, "idade", 0.3), 0.0, 1.0)
	if not op.has("estilo_cabelo") or str(op["estilo_cabelo"]) == "":
		if feminino:
			op["estilo_cabelo"] = _var_pick(sem, 3,
				["comprido", "coque", "cacheado", "comprido"])
		elif idade >= 0.62:
			op["estilo_cabelo"] = _var_pick(sem, 3,
				["grisalho", "curto", "careca", "social"])
		else:
			op["estilo_cabelo"] = _var_pick(sem, 3,
				["curto", "social", "cacheado", "curto", "social"])
	var estilo: String = str(op["estilo_cabelo"])
	if not op.has("altura") and not pessoa:
		op["altura"] = _var_pick(sem, 4,
			[1.56, 1.60, 1.64, 1.68, 1.72] if feminino
			else [1.66, 1.70, 1.74, 1.78, 1.82, 1.86])
	# --- cores que eram default de classe/genérico ---
	if not op.has("pele"):
		op["pele"] = _var_pick(sem, 5, [Color(0.84, 0.66, 0.54),
			Color(0.74, 0.57, 0.44), Color(0.64, 0.47, 0.36),
			Color(0.54, 0.39, 0.30), Color(0.44, 0.31, 0.24),
			Color(0.36, 0.26, 0.20)])
	if not op.has("camisa"):
		op["camisa"] = _var_pick(sem, 6, [Color(0.62, 0.30, 0.28),
			Color(0.28, 0.42, 0.55), Color(0.34, 0.52, 0.40),
			Color(0.72, 0.55, 0.28), Color(0.45, 0.36, 0.55),
			Color(0.75, 0.70, 0.62), Color(0.30, 0.30, 0.32),
			Color(0.55, 0.42, 0.30)])
	if not pessoa:
		# Calça/cabelo idênticos nos 4 contaminados = uniforme.
		op["calca"] = _var_pick(sem, 7, [Color(0.24, 0.27, 0.36),
			Color(0.30, 0.28, 0.24), Color(0.20, 0.22, 0.20),
			Color(0.38, 0.34, 0.30), Color(0.28, 0.32, 0.30)])
		if estilo != "grisalho":
			op["cabelo"] = _var_pick(sem, 8, [Color(0.09, 0.07, 0.05),
				Color(0.16, 0.11, 0.07), Color(0.28, 0.18, 0.11),
				Color(0.36, 0.25, 0.15)])
	elif not op.has("calca"):
		op["calca"] = Color(0.28, 0.30, 0.34)
	# Grisalho parcial por idade (sem virar capacete branco): quem
	# tem 50+ já grisalha nas têmporas/barba, cada um no seu grau.
	if estilo != "grisalho" and idade >= 0.45 and op.has("cabelo"):
		var grau: float = float(_var_pick(sem, 9, [0.0, 0.16, 0.30])) \
			* clampf((idade - 0.4) / 0.5, 0.0, 1.0)
		if grau > 0.01:
			op["cabelo"] = (_cor(op, "cabelo", Color(0.1, 0.08, 0.06))) \
				.lerp(Color(0.52, 0.50, 0.47), grau)
	# --- porte/etnia (o clone era aqui: tudo default 1,0/0,38/0,15) ---
	if not op.has("volume"):
		if op.has("largura"):
			op["volume"] = snappedf(_num(op, "largura", 1.0)
				+ float(_var_pick(sem, 10, [-0.03, 0.0, 0.04, 0.07])), 0.01)
		elif contaminado or sobrevivente:
			op["volume"] = _var_pick(sem, 10, [0.86, 0.92, 0.98, 1.05])
		elif feminino:
			op["volume"] = _var_pick(sem, 10, [0.90, 0.97, 1.04, 1.12])
		else:
			op["volume"] = _var_pick(sem, 10,
				[0.88, 0.95, 1.02, 1.10, 1.18])
	if not op.has("largura"):
		op["largura"] = clampf(snappedf(_num(op, "volume", 1.0)
			+ float(_var_pick(sem, 11, [-0.06, -0.02, 0.02, 0.06])), 0.01),
			0.80, 1.20)
	if not op.has("ombros"):
		op["ombros"] = _var_pick(sem, 12,
			[0.92, 0.96, 1.00, 1.03] if feminino
			else [0.94, 0.98, 1.02, 1.07])
	if not op.has("etnia_afr"):
		var tons: Array = [0.06, 0.24, 0.44, 0.64, 0.84]
		var idx_tom: int = mini(int(_var01(sem, 13) * 5.0), 4)
		var lum_pele: float = _cor(op, "pele",
			Color(0.62, 0.47, 0.36)).get_luminance()
		if lum_pele < 0.38:
			idx_tom = mini(idx_tom + 1, 4)
		elif lum_pele > 0.58:
			idx_tom = maxi(idx_tom - 1, 0)
		op["etnia_afr"] = tons[idx_tom]
	if not op.has("etnia_asi"):
		var asi: float = float(_var_pick(sem, 14,
			[0.02, 0.10, 0.20, 0.34]))
		if _num(op, "etnia_afr", 0.38) >= 0.64:
			asi = minf(asi, 0.10)
		op["etnia_asi"] = asi
	if not op.has("olhos"):
		op["olhos"] = _var_pick(sem, 15, [Color(0.20, 0.13, 0.09),
			Color(0.12, 0.09, 0.06), Color(0.28, 0.20, 0.12),
			Color(0.22, 0.30, 0.20), Color(0.25, 0.32, 0.38)])
	# --- barba/cavanhaque, peça de roupa, calçado (sem logo) ---
	if not feminino and not op.has("barba") and not op.has("cavanhaque"):
		var escolha: String = str(_var_pick(sem, 16,
			["nada", "nada", "cavanhaque", "barba"] if idade < 0.3
			else ["nada", "cavanhaque", "barba", "barba"]))
		op["barba"] = escolha == "barba"
		op["cavanhaque"] = escolha == "cavanhaque"
	if not op.has("calcado"):
		op["calcado"] = _var_pick(sem, 17,
			["tenis", "bota", "bota", "tenis"] if depois
			else ["tenis", "tenis", "tenis", "bota"])
	if not op.has("cor_calcado"):
		op["cor_calcado"] = _var_pick(sem, 18,
			[Color(0.32, 0.22, 0.15), Color(0.22, 0.16, 0.12),
			Color(0.40, 0.30, 0.20)] if str(op["calcado"]) == "bota"
			else [Color(0.75, 0.73, 0.70), Color(0.25, 0.27, 0.30),
			Color(0.55, 0.30, 0.26), Color(0.30, 0.38, 0.45),
			Color(0.15, 0.15, 0.16)])
	if not op.has("botoes"):
		op["botoes"] = not feminino and idade >= 0.4 \
			and _var01(sem, 19) < 0.45
	if not op.has("estampa"):
		op["estampa"] = feminino and _var01(sem, 20) \
			< (0.25 if depois else 0.40)
	if not op.has("cinto"):
		op["cinto"] = _var01(sem, 21) < (0.70 if sobrevivente else 0.82)
	# --- depois: desbotado, rasgo contido, postura cansada ---
	if depois:
		var desbota: float = float(_var_pick(sem, 22, [0.10, 0.18, 0.26]))
		op["camisa"] = _cor(op, "camisa", Color(0.4, 0.4, 0.38)) \
			.lerp(Color(0.45, 0.42, 0.38), desbota)
		op["calca"] = _cor(op, "calca", Color(0.28, 0.28, 0.26)) \
			.lerp(Color(0.38, 0.36, 0.33), desbota * 0.5)
		op["cor_calcado"] = _cor(op, "cor_calcado",
			Color(0.25, 0.25, 0.26)).lerp(Color(0.40, 0.38, 0.35), 0.30)
	if sobrevivente or contaminado:
		op["rasgo"] = _var_pick(sem, 23,
			[0.45, 0.65, 0.85] if contaminado else [0.35, 0.55, 0.75])
		op["rasgo_x"] = _var_pick(sem, 24, [-0.11, -0.05, 0.06, 0.12])
		op["rasgo_y"] = _var_pick(sem, 25, [0.60, 0.67, 0.74])
	if contaminado:
		# Palidez por indivíduo (montar aplica; alvo quente, sem verde).
		op["palidez"] = _var_pick(sem, 26, [0.20, 0.30, 0.40])
	elif sobrevivente:
		var pele_s: Color = _cor(op, "pele", Color(0.62, 0.47, 0.36))
		var lum_s: float = pele_s.get_luminance()
		op["pele"] = pele_s.lerp(Color(lum_s, lum_s, lum_s),
			float(_var_pick(sem, 27, [0.06, 0.12])))
	if not op.has("postura"):
		if contaminado:
			op["postura"] = _var_pick(sem, 28, [0.28, 0.40, 0.52])
		elif sobrevivente:
			op["postura"] = _var_pick(sem, 28, [0.20, 0.30, 0.40])
		elif depois:
			op["postura"] = _var_pick(sem, 28, [0.16, 0.26, 0.36])
		else:
			op["postura"] = snappedf(idade * 0.18, 0.02)
	if not op.has("cansaco"):
		if sobrevivente:
			op["cansaco"] = _var_pick(sem, 29, [0.35, 0.50, 0.65])
		elif contaminado:
			op["cansaco"] = _var_pick(sem, 29, [0.55, 0.70])
	# --- roupa nunca cor de pele (fundo inteiro, não só genérico) ---
	var pele_f: Color = _cor(op, "pele", Color(0.62, 0.47, 0.36))
	var lum_f: float = pele_f.get_luminance()
	pele_f = pele_f.lerp(Color(lum_f, lum_f, lum_f), 0.24)
	if contaminado:
		pele_f = pele_f.lerp(Color(0.60, 0.57, 0.50),
			_num(op, "palidez", 0.30))
	for chave_roupa: String in ["camisa", "calca"]:
		var roupa: Color = _cor(op, chave_roupa, Color(0.4, 0.4, 0.4))
		var dist: float = Vector3(roupa.r - pele_f.r, roupa.g - pele_f.g,
			roupa.b - pele_f.b).length()
		var dh: float = absf(roupa.h - pele_f.h)
		dh = minf(dh, 1.0 - dh)
		var limiar: float = 0.21 if chave_roupa == "camisa" else 0.15
		# Saturação alta lê tecido mesmo no matiz da pele (laranja
		# vivo da passeando) — só o tom apagado confunde com pele.
		if dist < limiar and dh < 0.07 and roupa.s < 0.55:
			# Escurece+satura p/ tecido tingido (não gira matiz:
			# camisa rosa/mostarda legítima continua ela mesma).
			op[chave_roupa] = Color.from_hsv(
				fmod(roupa.h + 0.035, 1.0),
				clampf(roupa.s + 0.20, 0.32, 0.58),
				clampf(roupa.v * 0.80, 0.28, 0.60))
			if chave_roupa == "camisa" and feminino:
				op["estampa"] = true
	op["_variedade_aplicada"] = true
	return op


static func montar(opcoes: Dictionary) -> Dictionary:
	opcoes = aplicar_variedade(opcoes)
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
	var roupa_override: bool = _bool(opcoes, "roupa_override", false)
	var bermuda: bool = _bool(opcoes, "bermuda", false)
	var polo: bool = _bool(opcoes, "polo", false)
	var barba: bool = _bool(opcoes, "barba", false)
	var oculos: bool = _bool(opcoes, "oculos", false)
	var cinto: bool = _bool(opcoes, "cinto", true)
	var botoes: bool = _bool(opcoes, "botoes", false)
	var postura: float = clampf(_num(opcoes, "postura", 0.0), 0.0, 1.0)
	var calcado: String = str(opcoes.get("calcado", "tenis"))
	var cor_calcado: Color = _cor(opcoes, "cor_calcado",
		Color(0.23, 0.25, 0.27) if calcado == "tenis" else Color(0.29, 0.20, 0.14))
	var lod: String = str(opcoes.get("lod", "medio"))
	if lod != "perto" and lod != "longe" and lod != "distante":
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
		cabelo = cabelo.lerp(Color(0.30, 0.29, 0.27), 0.85)
	elif cabelo.get_luminance() > 0.45 and estilo == "comprido":
		cabelo = cabelo.lerp(Color(0.74, 0.62, 0.44), 0.45)  # loiro claro sem laranja
	var estampa: bool = _bool(opcoes, "estampa", false)
	var identidade: String = str(opcoes.get("identidade", ""))
	if identidade == "":
		# Quem chama nem sempre passa "identidade" (gameplay/mundo
		# montam por opções): o elenco principal é reconhecido pela
		# combinação que só ele tem, p/ a referência de forma/cor
		# valer sem exigir mudança fora deste arquivo. Vizinho/
		# sobrevivente genérico não casa com nenhuma regra.
		if contaminado:
			identidade = "contaminado"
		elif oculos and cavanhaque and estilo == "cacheado":
			identidade = "kaick"
		elif cavanhaque and estilo == "social" and idade <= 0.2 \
				and altura >= 1.85:
			identidade = "marley"
		elif barba and estilo == "grisalho" and idade >= 0.85:
			identidade = "josias"
		elif barba and volume >= 1.2 and altura >= 1.82 \
				and etnia_afr >= 0.7:
			identidade = "amaric"
		elif feminino and estilo == "comprido" and altura <= 1.65 \
				and idade >= 0.35 and idade <= 0.65 \
				and _bool(opcoes, "estampa", false):
			identidade = "marquise"
		elif feminino and altura <= 1.65 and idade >= 0.65 \
				and idade <= 0.82 and largura >= 1.05:
			identidade = "vizinha"
	var eh_marley: bool = identidade == "marley"
	# Identidades do elenco (referências fotográficas do usuário,
	# FORMA e cor — nunca foto como textura, sem boné/logo): cada um
	# com pele/cabelo/olhos próprios, corrigindo o que vinha genérico
	# ou errado nas opções (Marquise loira, Josias de pele escura,
	# camisa da Marta/Amaric girando de matiz).
	match identidade:
		"marley":
			pele = pele.lerp(Color(0.79, 0.64, 0.54), 0.88)
			if not roupa_override:
				camisa = Color(0.37, 0.43, 0.50)
				calca = Color(0.31, 0.34, 0.40)
			cor_olhos = Color(0.23, 0.26, 0.16)  # castanho-esverdeado
			cabelo = Color(0.10, 0.08, 0.06)
			etnia_afr = minf(etnia_afr, 0.30)
			etnia_asi = minf(etnia_asi, 0.06)
		"amaric":
			# Moreno escuro quente, cabelo preto curto cacheado,
			# barba cheia com grisalho no queixo (ver _fio).
			pele = Color(0.50, 0.35, 0.25)
			camisa = Color(0.50, 0.43, 0.33)
			cabelo = Color(0.09, 0.07, 0.06)
			cor_olhos = Color(0.20, 0.13, 0.09)
			estilo = "cacheado"
		"marquise":
			# Pele clara rosada, cabelo castanho escuro avermelhado
			# comprido ondulado, olhos claros, roupa nunca cor de pele.
			pele = Color(0.84, 0.66, 0.54)
			cabelo = Color(0.34, 0.19, 0.13)
			cor_olhos = Color(0.30, 0.36, 0.24)
			camisa = Color(0.34, 0.48, 0.45)
			calca = Color(0.38, 0.36, 0.41)
			estampa = true
		"josias":
			# Idoso magro, pele clara bronzeada, grisalho fino.
			pele = Color(0.78, 0.62, 0.48)
			cabelo = Color(0.54, 0.52, 0.49)
			camisa = Color(0.59, 0.57, 0.53)
			cor_olhos = Color(0.24, 0.17, 0.11)
		"kaick":
			pele = Color(0.74, 0.57, 0.45)  # moreno de pele clara
			camisa = Color(0.31, 0.37, 0.33)
			cabelo = Color(0.10, 0.08, 0.06)
			cor_olhos = Color(0.22, 0.15, 0.10)
		"vizinha":
			# Marta: cabelo castanho já grisalhando, preso (coque
			# prático p/ quem estava sob os escombros).
			pele = Color(0.66, 0.48, 0.37)
			cabelo = Color(0.40, 0.34, 0.30)
			camisa = Color(0.52, 0.38, 0.38)
			estilo = "coque"
	var lum: float = pele.get_luminance()
	pele = pele.lerp(Color(lum, lum, lum), 0.24)
	if contaminado:
		# Pálido doente por indivíduo (Frente AZ), alvo quente
		# dessaturado — nunca verde de zumbi de desenho.
		pele = pele.lerp(Color(0.60, 0.57, 0.50),
			clampf(_num(opcoes, "palidez", 0.24), 0.0, 0.6))
	# Roupa nunca cor de pele: camisa perto do tom da pele (Marquise
	# laranja "nua", Amaric marrom sobre pele marrom nos prints do
	# iPhone) gira o matiz p/ cor de tecido clara e distinta; no
	# feminino ganha estampa miuda, que separa blusa de pele de vez.
	var dist_camisa_pele: float = Vector3(camisa.r - pele.r,
		camisa.g - pele.g, camisa.b - pele.b).length()
	var dif_matiz: float = absf(camisa.h - pele.h)
	dif_matiz = minf(dif_matiz, 1.0 - dif_matiz)
	# O limiar antigo (0,34) girava camisa legítima: a rosa da Marta
	# virava verde-água e a marrom do Amaric, petróleo. Só gira
	# quando é cor de pele de verdade (perto E mesmo matiz), e gira
	# pouco — tecido tingido, não outra peça.
	if identidade not in _ELENCO and dist_camisa_pele < 0.15 \
			and dif_matiz < 0.07:
		camisa = Color.from_hsv(fmod(camisa.h + 0.16, 1.0),
			clampf(camisa.s + 0.10, 0.34, 0.50),
			clampf(camisa.v * 1.10, 0.46, 0.66))
		if feminino:
			estampa = true

	# ----- cache de montagem (identidade + LOD) -----
	# Acerto pula morphs/posições/normais/construção: só esqueleto,
	# instâncias e rosto são refeitos (são por personagem). É o que
	# torna a troca de LOD do orçamento barata depois da 1ª vez.
	var barriga: float = _num(opcoes, "barriga",
		clampf((volume - 1.04) * 1.7, 0.0, 0.7))
	var ombro_k: float = 1.0 + ((_num(opcoes, "ombros", 1.0) - 1.0) * 0.85 +
		(largura - 1.0) * 0.25)
	var sombra_leve: bool = _bool(opcoes, "sombra_leve", true)
	var sujeira_pele: float = clampf(_num(opcoes, "sujeira_pele", 0.05),
		0.0, 1.0)
	var chave_base: String = str([altura, pele.to_html(),
		camisa.to_html(), calca.to_html(), cabelo.to_html(), volume,
		largura, feminino, estilo, barba, cavanhaque, cinto, calcado,
		cor_calcado.to_html(), idade, etnia_afr, etnia_asi, contaminado,
		barriga, botoes, _num(opcoes, "ombros", 1.0), sujeira_pele,
		oculos, identidade, estampa, cor_olhos.to_html(),
		_num(opcoes, "rasgo", 0.0), _num(opcoes, "rasgo_x", 0.0),
		_num(opcoes, "rasgo_y", 0.0), bermuda, polo])
	var chave_cache: String = lod + "|" + chave_base
	var meshes: Dictionary = {}
	var olho_real := Vector3.ZERO  # derivado da malha, guardado no cache
	var pos_corpo_cache := PackedVector3Array()  # pos c/ morphs (ancora unha)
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
		olho_real = guardado.get("olho_real", Vector3.ZERO) as Vector3
		pos_corpo_cache = guardado.get("pos_corpo",
			PackedVector3Array()) as PackedVector3Array
	else:
		_cache_falhas += 1
		# Brutas por identidade (sem LOD): morphs/normais/camadas são
		# os mesmos em perto/medio/distante/longe — construir 1x e
		# reusar na troca de LOD (antes cada LOD frio pagava tudo).
		var entrada: Dictionary
		var pos_v: PackedVector3Array
		var nor_corpo: PackedVector3Array
		var olho0: Vector3
		if _cache_brutas.has(chave_base):
			entrada = _cache_brutas[chave_base] as Dictionary
			_cache_brutas.erase(chave_base)  # LRU: reinsere no fim
			_cache_brutas[chave_base] = entrada
			pos_v = entrada["pos"] as PackedVector3Array
			nor_corpo = entrada["nor"] as PackedVector3Array
			olho0 = entrada["olho"] as Vector3
			s = float(entrada["escala"])
			min_y = float(entrada["min_y"])
			altura_real = float(entrada["altura_real"])
		else:
			# ----- morphs de identidade (sexo/idade/músculo/peso/etnia) -----
			var sexo: String = "F" if feminino else "M"
			var gordura_k: float = clampf((volume - 1.0) * 1.5
				+ barriga * 0.95, 0.0, 1.0)
			var magro_k: float = 0.55 if contaminado else \
				clampf((0.985 - volume) * 2.3, 0.0, 0.85)
			var musculo_k: float = clampf(0.58 - barriga * 0.75 - idade * 0.38
				+ (volume - 1.0) * 0.35
				+ (0.14 if eh_marley else 0.0), 0.04, 0.82) \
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
			pos_v = PackedVector3Array()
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
			nor_corpo = _normais(pos_v, idx_corpo,
				d["solda_corpo"] as Array)
			var landmarks0: Dictionary = d["landmarks"] as Dictionary
			olho0 = _ponto(
				(landmarks0["joint-l-eye"] as Dictionary)[
					"female" if feminino else "male"], s, min_y, ombro_k)
			# O landmark é da pose base: morph de peso/idade desloca a
			# órbita p/ cima em relação a ele (Amaric: sobrancelha nascia
			# na bochecha e a boca no queixo). Correção empírica medida
			# nas capturas das 5 identidades.
			olho0.y += s * (maxf(volume - 1.0, 0.0) * 0.13
				- (0.004 if feminino else 0.0))
			olho_real = olho0
			entrada = {"pos": pos_v, "nor": nor_corpo, "olho": olho0,
				"escala": s, "min_y": min_y, "altura_real": altura_real,
				"corpo": {}, "far": {}, "proxy": {},
				"roupa": [], "cabelo": [], "cabelo_proxy": []}
			_cache_brutas[chave_base] = entrada
			while _cache_brutas.size() > CACHE_BRUTAS_MAX:
				_cache_brutas.erase(str(_cache_brutas.keys()[0]))
		olho_real = olho0
		pos_corpo_cache = pos_v
		var ctx: Dictionary = {
			"dados": d, "pos": pos_v, "nor": nor_corpo, "escala": s,
			"altura": altura, "estilo": estilo, "pele": pele,
			"camisa": camisa, "calca": calca, "cabelo": cabelo,
			"calcado": calcado, "cor_calcado": cor_calcado,
			"botoes": botoes, "idade": idade, "olho": olho0,
			"bermuda": bermuda, "polo": polo,
			"sujeira": sujeira_pele, "feminino": feminino, "estampa": estampa,
			"rasgo": _num(opcoes, "rasgo", 0.0),
			"rasgo_x": _num(opcoes, "rasgo_x", 0.0),
			"rasgo_y": _num(opcoes, "rasgo_y", 0.0),
			"identidade": identidade,
			"cavanhaque": cavanhaque and not barba,
			"centro_cabeca": Vector3(0.0, olho0.y + 0.015 * s,
				olho0.z - 0.075 * s),
		}
		# Peças sob demanda, guardadas na entrada p/ os outros LODs.
		if (lod == "longe" or lod == "distante") \
				and (entrada["far"] as Dictionary).is_empty():
			entrada["far"] = _malha_longe(ctx, estilo, barba,
				cavanhaque, cinto, contaminado)
		if (lod == "medio" or lod == "perto") \
				and (entrada["corpo"] as Dictionary).is_empty():
			entrada["corpo"] = _malha_corpo(ctx, contaminado, estilo,
				barba, cavanhaque, cinto)
		if lod != "longe" and (entrada["roupa"] as Array).is_empty():
			var roupa_e: Array = entrada["roupa"] as Array
			var cabelo_e: Array = entrada["cabelo"] as Array
			var proxy_e: Array = entrada["cabelo_proxy"] as Array
			roupa_e.append([_camada(ctx, "shirt", 1.0, 1.78, 8),
				"shirt", "camisa"])
			roupa_e.append([_camada(ctx, "pants", 2.0, 1.58, 3),
				"pants", "calca"])
			if cinto:
				roupa_e.append([_camada(ctx, "belt", 3.0, 1.05, 1),
					"belt", ""])
			roupa_e.append([_camada(ctx, "shoe", 3.0,
				2.3 if calcado == "bota" else 2.05, 3), "shoe", "calcado"])
			if estilo != "careca":
				var gap_cabelo: float = 1.05
				match estilo:
					"social":
						gap_cabelo = 1.04
					"cacheado":
						gap_cabelo = 1.22
					"comprido":
						gap_cabelo = 1.0
					"curto", "coque":
						gap_cabelo = 0.78
					"grisalho":
						gap_cabelo = 0.80
				var bruta_hair: Dictionary = _camada(ctx, "hair", 4.0,
					gap_cabelo, 1)
				cabelo_e.append([bruta_hair, "hair", "cabelo"])
				proxy_e.append(bruta_hair)
				if estilo == "comprido":
					var bruta_long: Dictionary = _camada(ctx, "long",
						4.0, 1.10, 4)
					cabelo_e.append([bruta_long, "long", "cabelo"])
					proxy_e.append(bruta_long)
			# Cavanhaque sem camada 3D: a camada fina virava caco/
			# espinho no queixo e no bigode no close (Marley/Kaick).
			# Ele vive pintado com pluma em _cor_pele (bigode fino,
			# alma, faixa no queixo, bochecha limpa) — e devolve
			# os tris da camada. Barba cheia mantém camada.
			if not feminino and barba:
				cabelo_e.append([_camada(ctx, "beard", 4.0,
					0.30, 5), "beard", "barba"])
		# ----- partes da malha por LOD -----
		# distante: corpo far pintado + camadas reais (silhueta/cor da
		# identidade sem o corpo denso de 31k tris).
		var partes: Dictionary = {"corpo": [], "roupa": [], "cabelo": []}
		var brutas_cabelo: Array = entrada["cabelo_proxy"] as Array
		if lod == "longe" or lod == "distante":
			(partes["corpo"] as Array).append([entrada["far"], "far", ""])
		else:
			(partes["corpo"] as Array).append(
				[entrada["corpo"], "corpo", "pele"])
		if lod != "longe":
			partes["roupa"] = entrada["roupa"]
			partes["cabelo"] = entrada["cabelo"]
		for categoria: String in partes:
			var lista: Array = partes[categoria] as Array
			if lista.is_empty():
				continue
			var brutas: Array = []
			for parte_v: Variant in lista:
				var parte: Array = parte_v as Array
				var bruta: Dictionary = parte[0] as Dictionary
				if lod == "perto":
					# Detalhe onde o olho vai (ver _mascara_detalhe):
					# corpo só pele visível + 2º nível rosto/dedos;
					# cabelo/barba 2º nível na frente; roupa 1 nível
					# com dobra geométrica; cinto nem subdivide.
					var nome_peca: String = str(parte[1])
					# Perto enxuto (correcao visual): 1 nivel seletivo
					# so onde o olho vai. O 2o nivel (rosto/cabelo/
					# dedos) e a roupa inteira subdividida somavam
					# ~80 mil tris que nao mudavam a leitura e
					# derrubavam o FPS/animacao no iPhone 13; detalhe
					# agora vem de material/cor, nao de poligono.
					if nome_peca == "corpo":
						bruta = _subdividir(bruta, nome_peca,
							bruta["pos"] as PackedVector3Array,
							str(parte[2]), ctx,
							_mascara_detalhe(bruta, ctx, "corpo", 1))
					elif nome_peca in ["hair", "long", "beard", "goatee"]:
						# Seletivo: frente/topo do cabelo e centro da
						# barba ganham o nível; nuca/costas do comprido
						# ficam na malha base (era 4x em tudo).
						var peca_mascara: String = "barba" \
							if nome_peca in ["beard", "goatee"] else "cabelo"
						bruta = _subdividir(bruta, nome_peca,
							bruta["pos"] as PackedVector3Array,
							str(parte[2]), ctx,
							_mascara_detalhe(bruta, ctx, peca_mascara, 2))
				brutas.append(bruta)
			var fundida: Dictionary = _fundir(brutas)
			meshes[categoria] = _para_array_mesh(fundida)
			tris[categoria] = (fundida["idx"] as PackedInt32Array).size() / 3
		# ----- proxy de sombra (malha far + cabelo médio) -----
		if lod == "longe":
			sombra_mesh = meshes["corpo"] as Mesh
			tris_sombra = int(tris["corpo"])
		else:
			if (entrada["proxy"] as Dictionary).is_empty():
				entrada["proxy"] = _malha_proxy(ctx)
			var partes_proxy: Array = [entrada["proxy"]]
			partes_proxy.append_array(brutas_cabelo)
			var fundida_proxy: Dictionary = _fundir(partes_proxy)
			sombra_mesh = _para_array_mesh(fundida_proxy)
			tris_sombra = (fundida_proxy["idx"] as PackedInt32Array).size() / 3
		var tris_entrada: int = int(tris["corpo"]) + int(tris["roupa"]) \
			+ int(tris["cabelo"]) + tris_sombra
		_cache_malhas[chave_cache] = {"meshes": meshes,
			"tris": tris.duplicate(), "sombra_mesh": sombra_mesh,
			"tris_sombra": tris_sombra, "escala": s, "min_y": min_y,
			"altura_real": altura_real, "tris_entrada": tris_entrada,
			"olho_real": olho_real, "pos_corpo": pos_v}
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
	raiz.set_meta("lod", lod)
	raiz.set_meta("triangulos_sombra", tris_sombra)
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
	var mat_pele: Material = opcoes.get("material_pele") as Material
	var materiais: Dictionary = {
		# Pele: shader próprio (poro/oleosidade/veia) quando o
		# personagem passa; senão material padrão contido.
		"corpo": mat_pele if mat_pele != null else _material(0.62, false, 0.22),
		"roupa": mat_roupa if mat_roupa != null else _material(0.94, true, 0.16),
		"cabelo": mat_cabelo if mat_cabelo != null else _material(0.90, true, 0.12),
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
		# Base p/ otimizacao.gd restaurar após desligar sombra longe.
		mi.set_meta("projeta_base", int(mi.cast_shadow))
		mi.custom_aabb = AABB(Vector3(-1.3, -0.15, -1.3),
			Vector3(2.6, altura + 0.7, 2.6))
		raiz.add_child(mi)
		malhas.append(mi)
	if usar_proxy:
		var proxy := MeshInstance3D.new()
		proxy.name = "SombraProxy"
		# otimizacao.gd liga/desliga a sombra por distância/qualidade
		# sem confundir o proxy com malha visível na auditoria.
		proxy.set_meta("sombra_proxy", true)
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
	if olho_real != Vector3.ZERO:
		olho_d.y = olho_real.y
	var pescoco: Vector3 = pos_osso[2]
	var seg: int = 18 if lod == "perto" else \
		(8 if lod == "longe" or lod == "distante" else 14)
	# longe/distante: sem peças finas de rosto (olho simples fica).
	var detalhe_rosto: bool = lod == "perto" or lod == "medio"
	var olhos: Array = []
	var tris_rosto: int = 0
	var sq: float = snappedf(s, 0.01)  # quantiza p/ reusar primitivas
	var esclera_cor: Color = Color(0.82, 0.80, 0.76) if not contaminado \
		else Color(0.74, 0.68, 0.48)
	var iris_cor: Color = cor_olhos.lerp(
		Color(cor_olhos.get_luminance(), cor_olhos.get_luminance(),
			cor_olhos.get_luminance()), 0.08).darkened(0.15)
	if contaminado:
		iris_cor = iris_cor.lerp(Color(0.75, 0.72, 0.45), 0.55)
	var cor_sobrancelha: Color = Color(0.17, 0.13, 0.10) if eh_marley \
		else cabelo.lerp(pele, 0.10).darkened(0.05)
	if identidade == "marquise":
		cor_sobrancelha = Color(0.38, 0.26, 0.19)
	if cabelo.get_luminance() > 0.5 and estilo != "grisalho":
		cor_sobrancelha = Color(0.42, 0.31, 0.19)  # loira: sobrancelha escura
	if estilo == "grisalho":
		cor_sobrancelha = Color(0.23, 0.21, 0.19)  # grisalho: nunca branca
	for lado2: int in 2:
		var sinal: float = -1.0 if lado2 == 0 else 1.0
		var olho_no := Node3D.new()
		olho_no.name = "OlhoE" if lado2 == 0 else "OlhoD"
		# Globo recuado e um tico acima: antes saltava da órbita e a
		# íris ficava baixa, com crescente branco em cima. Frente BM:
		# na Marquise o globo nascia ~24 mm acima da órbita (íris
		# enterrada, olho fechado no close; varredura dy 0/-6/-12/-18
		# nas capturas BM) — desce só nela, resto do elenco intacto.
		var dy_olho: float = -0.024 * s if identidade == "marquise" else 0.0
		olho_no.position = Vector3(sinal * olho_d.x,
			olho_d.y + 0.0028 * s + dy_olho,
			olho_d.z + 0.0015 * s) - pescoco
		anexo.add_child(olho_no)
		olhos.append(olho_no)
		var raio_olho: float = 0.0120 * s
		var esfera: Array = _primitiva("esfera_%0.4f_%d" % [0.0127 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0127 * sq
				m.height = 0.0254 * sq
				m.radial_segments = seg
				m.rings = maxi(6, seg / 2)
				return m)
		tris_rosto += int(esfera[1])
		_peca(olho_no, "Esclera", esfera[0] as Mesh,
			_material_cor(esclera_cor, 0.12),
			Vector3.ZERO, Vector3(1.0, 0.96, 0.94))
		if detalhe_rosto:
			# Anel limbal escuro atrás da íris (profundidade no close).
			var limbal: Array = _primitiva("esfera_%0.4f_%d" % [0.0073 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0073 * sq
					m.height = 0.0146 * sq
					m.radial_segments = seg
					m.rings = maxi(6, seg / 2)
					return m)
			tris_rosto += int(limbal[1])
			_peca(olho_no, "Limbal", limbal[0] as Mesh,
				_material_cor(iris_cor.darkened(0.38), 0.25),
				Vector3(0.0, 0.0, raio_olho * 0.86), Vector3(1.0, 1.0, 0.32))
		var iris: Array = _primitiva("esfera_%0.4f_%d" % [0.0072 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0072 * sq
				m.height = 0.0144 * sq
				m.radial_segments = seg
				m.rings = maxi(6, seg / 2)
				return m)
		tris_rosto += int(iris[1])
		_peca(olho_no, "Iris", iris[0] as Mesh,
			_material_cor(iris_cor, 0.10),
			Vector3(0.0, 0.0, raio_olho * 0.92), Vector3(1.0, 1.0, 0.35))
		var pupila: Array = _primitiva("esfera_%0.4f_%d" % [0.0029 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0029 * sq
				m.height = 0.0058 * sq
				m.radial_segments = maxi(8, seg - 4)
				m.rings = 6
				return m)
		tris_rosto += int(pupila[1])
		_peca(olho_no, "Pupila", pupila[0] as Mesh,
			_material_cor(Color(0.02, 0.02, 0.02), 0.12),
			Vector3(0.0, 0.0, raio_olho * 1.04), Vector3(1.0, 1.0, 0.3))
		if detalhe_rosto:
			# Brilho de vida (catchlight): pontinho emissivo no canto
			# superior da íris; pisca junto porque mora no nó do olho.
			var brilho: Array = _primitiva("esfera_%0.4f_8" % (0.0013 * sq),
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0013 * sq
					m.height = 0.0026 * sq
					m.radial_segments = 8
					m.rings = 4
					return m)
			tris_rosto += int(brilho[1])
			_peca(olho_no, "BrilhoOlho", brilho[0] as Mesh,
				_material_cor(Color(1.0, 0.99, 0.96), 0.1, 0.0, 0.55),
				Vector3(-0.0032 * s, 0.0038 * s, raio_olho * 1.0),
				Vector3(1.0, 1.0, 0.3))
		if detalhe_rosto:
			# Córnea: cúpula transparente e brilhante sobre a íris —
			# olho úmido, não botão pintado. Sem profundidade p/ não
			# brigar com a íris no passe transparente.
			var cornea: Array = _primitiva(
				"esfera_%0.4f_%d" % [0.0062 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0062 * sq
					m.height = 0.0124 * sq
					m.radial_segments = seg
					m.rings = maxi(6, seg / 2)
					return m)
			tris_rosto += int(cornea[1])
			var mat_cornea := StandardMaterial3D.new()
			mat_cornea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_cornea.albedo_color = Color(0.9, 0.95, 1.0, 0.06)
			mat_cornea.roughness = 0.05
			mat_cornea.metallic_specular = 1.0
			mat_cornea.no_depth_test = false
			mat_cornea.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			_peca(olho_no, "Cornea", cornea[0] as Mesh, mat_cornea,
				Vector3(0.0, 0.0, raio_olho * 0.96), Vector3(1.0, 1.0, 0.42))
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
				_material_cor(pele.darkened(0.07), 0.62),
				Vector3(0.0, (0.0135 if eh_marley else 0.0165) * s, -0.0040 * s),
				Vector3(1.06, 0.44 if eh_marley else 0.32, 0.92))
			# Dobra da pálpebra + linha de cílios: cápsulas finas e
			# escuras marcando a margem do olho (sem cards alpha).
			var cilio: Array = _primitiva(
				"capsula_%0.4f_%0.4f" % [0.0009 * sq, 0.024 * sq],
				func() -> Mesh:
					var m := CapsuleMesh.new()
					m.radius = 0.0009 * sq
					m.height = 0.017 * sq
					m.radial_segments = 6
					m.rings = 2
					return m)
			tris_rosto += int(cilio[1]) * 2
			_peca(olho_no, "Cilios", cilio[0] as Mesh,
				_material_cor(cabelo.darkened(0.25), 0.8),
				Vector3(0.0, 0.0068 * s, raio_olho * 0.88),
				Vector3(0.55, 1.0, 0.6), Vector3(0.0, 0.0, PI / 2.0))
			_peca(olho_no, "DobraPalpebra", cilio[0] as Mesh,
				_material_cor(pele.darkened(0.22), 0.65),
				Vector3(0.0, 0.0098 * s, raio_olho * 0.72),
				Vector3(0.5, 1.08, 0.5), Vector3(0.0, 0.0, PI / 2.0))
			# Margem inferior discreta: acompanha a curvatura do globo sem
			# virar um risco escuro ou fechar a abertura do olho.
			_peca(olho_no, "MargemPalpebraInferior", cilio[0] as Mesh,
				_material_cor(pele.darkened(0.13), 0.72),
				Vector3(0.0, -0.0088 * s, raio_olho * 0.73),
				Vector3(0.43, 0.72, 0.42), Vector3(0.0, 0.0, PI / 2.0))
		if detalhe_rosto:
			# Canto lacrimal: pequeno volume rosado junto ao canto interno,
			# sem invadir a íris nem parecer maquiagem.
			var caruncula: Array = _primitiva(
				"esfera_%0.4f_%d" % [0.0020 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0020 * sq
					m.height = 0.0038 * sq
					m.radial_segments = maxi(8, seg - 4)
					m.rings = 5
					return m)
			tris_rosto += int(caruncula[1])
			_peca(olho_no, "CantoLacrimal", caruncula[0] as Mesh,
				_material_cor(pele.lerp(Color(0.72, 0.36, 0.34), 0.18), 0.42),
				Vector3(-sinal * 0.0080 * s, -0.0015 * s,
					raio_olho * 0.78), Vector3(0.72, 0.75, 0.52))
		# Sobrancelha UNICA e continua, rente a pele: os 2 trechos em V
		# com rotacao Y invertida flutuavam como tracos pretos soltos.
		# Capsula achatada (espessura vertical > profundidade), ponta
		# externa recuando com a testa (rotacao Y no sentido certo).
		var raio_sob: float = (0.0016 if feminino else \
			(0.0036 if eh_marley else \
			(0.0028 if identidade == "amaric" else 0.0019))) * sq
		var sob: Array = _primitiva(
			"capsula_%0.4f_%0.4f" % [raio_sob, 0.036 * sq],
			func() -> Mesh:
				var m := CapsuleMesh.new()
				m.radius = raio_sob
				m.height = 0.036 * sq
				m.radial_segments = 8
				m.rings = 3
				return m)
		tris_rosto += int(sob[1])
		var mat_sob: Material = _material_cor(cor_sobrancelha, 0.95, 0.0, 0.0, 0.08)
		_peca(anexo, "SobrancelhaE" if lado2 == 0 else "SobrancelhaD",
			sob[0] as Mesh, mat_sob,
			Vector3(sinal * (olho_d.x + 0.001 * s),
				olho_d.y + (0.0142 if eh_marley else 0.0095) * s,
				olho_d.z + (0.0130 if eh_marley else 0.0085) * s) - pescoco,
			Vector3(0.95, 0.65, 0.20) if eh_marley else Vector3(0.62, 0.55, 0.18),
			Vector3(0.0, sinal * 0.34, PI / 2.0 - sinal * 0.07))
	if detalhe_rosto:
		# A cabeça base já contém as duas orelhas modeladas. Estas peças
		# pequenas só reforçam a concha interna em close, sem substituir
		# nem duplicar a silhueta externa da orelha.
		var concha: Array = _primitiva(
			"esfera_%0.4f_%d" % [0.0105 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.0105 * sq
				m.height = 0.021 * sq
				m.radial_segments = seg
				m.rings = maxi(6, seg / 2)
				return m)
		tris_rosto += int(concha[1]) * 2
		for lado_orelha: int in 2:
			var sinal_orelha: float = -1.0 if lado_orelha == 0 else 1.0
			_peca(anexo, "ConchaOrelhaE" if lado_orelha == 0 else "ConchaOrelhaD",
				concha[0] as Mesh,
				_material_cor(pele.darkened(0.10), 0.72),
				Vector3(sinal_orelha * 0.084 * s,
					olho_d.y - 0.014 * s, olho_d.z - 0.080 * s) - pescoco,
				Vector3(0.28, 0.78, 0.24),
				Vector3(0.0, 0.0, sinal_orelha * 0.12))
			var tragus: Array = _primitiva(
				"esfera_%0.4f_%d" % [0.0042 * sq, seg],
				func() -> Mesh:
					var m := SphereMesh.new()
					m.radius = 0.0042 * sq
					m.height = 0.0084 * sq
					m.radial_segments = maxi(8, seg - 4)
					m.rings = 5
					return m)
			tris_rosto += int(tragus[1]) * 2
			_peca(anexo, "TragusOrelhaE" if lado_orelha == 0 else "TragusOrelhaD",
				tragus[0] as Mesh,
				_material_cor(pele.darkened(0.035), 0.68),
				Vector3(sinal_orelha * 0.075 * s,
					olho_d.y - 0.026 * s, olho_d.z - 0.066 * s) - pescoco,
				Vector3(0.22, 0.42, 0.28))
	var boca := Node3D.new()
	boca.name = "Boca"
	boca.position = Vector3(0.0, olho_d.y - 0.064 * s, olho_d.z + 0.008 * s) \
		- pescoco
	anexo.add_child(boca)
	# Lábios em duas peças + linha da boca: antes era uma esfera
	# achatada que lia como borrão vermelho no close.
	var cor_labio: Color = Color(0.58, 0.32, 0.30).lerp(pele,
		0.44 if eh_marley else 0.52)
	if identidade == "marquise":
		cor_labio = Color(0.66, 0.38, 0.36).lerp(pele, 0.30)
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
		_material_cor(cor_labio.darkened(0.10), 0.5),
		Vector3(0.0, 0.0032 * s, -0.0006 * s),
		Vector3(1.55, 0.21, 0.26) if eh_marley else Vector3(1.48, 0.19, 0.24))
	_peca(boca, "LabioInferior", labio_inf[0] as Mesh,
		_material_cor(cor_labio, 0.46),
		Vector3(0.0, -0.0038 * s, 0.0002 * s),
		Vector3(1.45, 0.27, 0.28) if eh_marley else Vector3(1.35, 0.20, 0.24))
	if detalhe_rosto:
		# LinhaBoca = cavidade (Frente BM): fechada é a linha entre
		# os lábios; falando, personagem.gd estica em Y e vira o
		# interior escuro entre eles. Escura, recuada e mais
		# estreita que os lábios p/ não vazar pelos cantos.
		_peca(boca, "LinhaBoca", labio_inf[0] as Mesh,
			_material_cor(Color(0.16, 0.07, 0.06).lerp(pele, 0.18), 0.85),
			Vector3(0.0, 0.0, -0.0012 * s), Vector3(1.28, 0.055, 0.18))
	# Sem peca de dentes: boca fechada (a caixa branca aparecia
	# sob o bigode no close). Linha da boca + labios bastam.
	if oculos:
		var mat_aro: Material = _material_cor(Color(0.11, 0.11, 0.12), 0.35, 0.4)
		var aro: Array = _primitiva("aro_%0.4f" % (0.0275 * sq),
			func() -> Mesh:
				var m := TorusMesh.new()
				m.inner_radius = 0.0175 * sq
				m.outer_radius = 0.0210 * sq
				m.rings = 20
				m.ring_segments = 8
				return m)
		var haste: Array = _primitiva("haste_%0.4f" % (0.13 * sq),
			func() -> Mesh:
				var m := BoxMesh.new()
				m.size = Vector3(0.004 * sq, 0.004 * sq, 0.115 * sq)
				return m)
		var ponte: Array = _primitiva("ponte_%0.4f" % (0.024 * sq),
			func() -> Mesh:
				var m := BoxMesh.new()
				m.size = Vector3(0.024 * sq, 0.004 * sq, 0.004 * sq)
				return m)
		for lado3: int in 2:
			var sinal3: float = -1.0 if lado3 == 0 else 1.0
			tris_rosto += int(aro[1]) + int(haste[1])
			# TorusMesh nasce deitado (XZ): sem girar X 90° o aro vira
			# uma linha horizontal atravessando os olhos.
			_peca(anexo, "AroE" if lado3 == 0 else "AroD", aro[0] as Mesh,
				mat_aro,
				Vector3(sinal3 * olho_d.x, olho_d.y + 0.002 * s,
					olho_d.z + 0.022 * s) - pescoco, Vector3(1.05, 0.85, 1.0),
				Vector3(PI / 2.0, 0.0, 0.0))
			if detalhe_rosto:
				var lente: Array = _primitiva(
					"esfera_%0.4f_%d" % [0.0195 * sq, seg],
					func() -> Mesh:
						var m := SphereMesh.new()
						m.radius = 0.0195 * sq
						m.height = 0.039 * sq
						m.radial_segments = seg
						m.rings = maxi(6, seg / 2)
						return m)
				tris_rosto += int(lente[1])
				var mat_lente := StandardMaterial3D.new()
				mat_lente.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat_lente.albedo_color = Color(0.85, 0.92, 1.0, 0.09)
				mat_lente.roughness = 0.06
				mat_lente.metallic_specular = 1.0
				mat_lente.depth_draw_mode = \
					BaseMaterial3D.DEPTH_DRAW_DISABLED
				_peca(anexo, "LenteE" if lado3 == 0 else "LenteD",
					lente[0] as Mesh, mat_lente,
					Vector3(sinal3 * olho_d.x, olho_d.y + 0.002 * s,
						olho_d.z + 0.022 * s) - pescoco,
					Vector3(1.05, 0.85, 0.10))
			_peca(anexo, "HasteE" if lado3 == 0 else "HasteD",
				haste[0] as Mesh, mat_aro,
				Vector3(sinal3 * 0.074 * s, olho_d.y + 0.011 * s, 0.018 * s) \
				- pescoco)
		tris_rosto += int(ponte[1])
		_peca(anexo, "Ponte", ponte[0] as Mesh, mat_aro,
			Vector3(0.0, olho_d.y + 0.010 * s, olho_d.z + 0.022 * s) - pescoco)
	if estilo == "coque":
		var coque: Array = _primitiva("esfera_%0.4f_%d" % [0.040 * sq, seg],
			func() -> Mesh:
				var m := SphereMesh.new()
				m.radius = 0.040 * sq
				m.height = 0.080 * sq
				m.radial_segments = seg
				m.rings = maxi(8, seg / 2)
				return m)
		tris["cabelo"] = int(tris["cabelo"]) + int(coque[1])
		tris_sombra += int(coque[1])  # coque projeta (proxy não o tem)
		# Coque na cor do fio e encostado na nuca: antes lia
		# como bola clara solta atrás da cabeça no close/grupo.
		var coque_mi: MeshInstance3D = _peca(anexo, "Coque",
			coque[0] as Mesh,
			_material_cor(cabelo.darkened(0.55), 0.97, 0.0, 0.0, 0.08),
			Vector3(0.0, 0.102 * s, -0.030 * s), Vector3(0.80, 0.72, 0.60))
		coque_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		malhas.append(coque_mi)
	# Unhas 3D DESLIGADAS: as juntas dos dedos do JSON nao seguem
	# os morphs de identidade (a malha anda ~8cm em Z no morph
	# masculino, a junta nao), entao qualquer placa rigida com
	# skinning descola na pose e vira pontinho solto ao lado do
	# dedo. A unha vive pintada na ponta em _cor_pele (dorso +-X),
	# que acompanha a malha em qualquer pose. Reativar so com
	# juntas de dedo derivadas da malha com morph.
	if false and detalhe_rosto:
		var seg_unha: int = 8 if lod == "perto" else 6
		var aneis_unha: int = 5 if lod == "perto" else 4
		var pos_u := PackedVector3Array()
		var cor_u := PackedColorArray()
		var uv_u := PackedVector2Array()
		var uv2_u := PackedVector2Array()
		var ossos_u := PackedInt32Array()
		var pesos_u := PackedFloat32Array()
		var idx_u := PackedInt32Array()
		var cor_unha: Color = pele.lerp(Color(0.85, 0.70, 0.66), 0.30) \
			.srgb_to_linear()
		for lado_u: int in 2:
			var sinal_u: float = -1.0 if lado_u == 0 else 1.0
			var base_osso_u: int = 15 if lado_u == 0 else 25
			for fi_u: int in 5:
				var osso_base: int = base_osso_u + fi_u * 2
				var osso_meio: int = osso_base + 1
				var p_base: Vector3 = pos_osso[osso_base]
				var p_meio: Vector3 = pos_osso[osso_meio]
				var dir_dedo: Vector3 = p_meio - p_base
				var comp_dedo: float = dir_dedo.length()
				if comp_dedo < 0.001:
					continue
				dir_dedo = dir_dedo / comp_dedo
				# Pose base: dedos p/ baixo, palma p/ dentro (coxa),
				# dorso p/ FORA (+-X). O vetor antigo (frente +Z)
				# punha a unha na lateral do dedo: pontinho solto.
				var dorso := Vector3(sinal_u * 0.55, 0.10, 0.82) \
					if fi_u == 0 else Vector3(sinal_u * 0.96, 0.05, 0.10)
				dorso = (dorso - dir_dedo * dorso.dot(dir_dedo)).normalized()
				var lado_dedo: Vector3 = dir_dedo.cross(dorso).normalized()
				# Centro ancorado nos vértices reais da ponta (peso do
				# osso meio): a junta do JSON não acompanha morph/pose
				# e a unha flutuava ao lado do dedo.
				# Posicao COM morphs de identidade (a crua do JSON
				# nao acompanha volume/musculo e a unha descolava).
				var pos_base_u: PackedFloat32Array = d["pos"] as PackedFloat32Array
				var skin_idx_u: PackedByteArray = d["skin_idx"] as PackedByteArray
				var skin_w_u: PackedByteArray = d["skin_w"] as PackedByteArray
				var soma_ponta := Vector3.ZERO
				var qtd_ponta: int = 0
				var proj_max: float = -1e9
				var ponta_pts: Array[Vector3] = []
				for v_u: int in nv:
					if int(skin_idx_u[v_u * 4]) != osso_meio \
							or int(skin_w_u[v_u * 4]) < 100:
						continue
					var pv: Vector3 = pos_corpo_cache[v_u] \
						if pos_corpo_cache.size() == nv else Vector3(
						pos_base_u[v_u * 3] * s,
						(pos_base_u[v_u * 3 + 1] - min_y) * s,
						pos_base_u[v_u * 3 + 2] * s)
					ponta_pts.append(pv)
					proj_max = maxf(proj_max, pv.dot(dir_dedo))
				for pv2: Vector3 in ponta_pts:
					if pv2.dot(dir_dedo) > proj_max - 0.012 * s:
						soma_ponta += pv2
						qtd_ponta += 1
				var centro_unha: Vector3 = p_meio + dir_dedo * comp_dedo * 0.4
				if qtd_ponta > 0:
					var centro_ponta: Vector3 = soma_ponta / float(qtd_ponta)
					# Raio real do dedo na ponta: a placa senta no
					# dorso (centro do dedo + dorso*raio), meio
					# embutida, em vez de flutuar ao lado.
					var raio_dedo: float = 0.004 * s
					for pv3: Vector3 in ponta_pts:
						if pv3.dot(dir_dedo) > proj_max - 0.012 * s:
							var rel3: Vector3 = pv3 - centro_ponta
							raio_dedo = maxf(raio_dedo,
								(rel3 - dir_dedo * rel3.dot(dir_dedo)).length())
					raio_dedo = clampf(raio_dedo, 0.004 * s, 0.0085 * s)
					centro_unha = centro_ponta - dir_dedo * 0.0015 * s \
						+ dorso * raio_dedo * 0.80
				# Pesos = media dos pesos reais dos vertices da
				# ponta: a junta do JSON nao coincide com a malha e
				# peso fixo no osso meio fazia a unha orbitar o
				# centro errado na pose (pontinho solto ao lado).
				var peso_acc: Dictionary = {}
				for v_w: int in nv:
					if int(skin_idx_u[v_w * 4]) != osso_meio \
							or int(skin_w_u[v_w * 4]) < 100:
						continue
					var pv_w: Vector3 = pos_corpo_cache[v_w] \
						if pos_corpo_cache.size() == nv else Vector3.ZERO
					if pv_w.dot(dir_dedo) <= proj_max - 0.012 * s:
						continue
					for j_w: int in 4:
						var o_w: int = int(skin_idx_u[v_w * 4 + j_w])
						peso_acc[o_w] = float(peso_acc.get(o_w, 0.0)) \
							+ float(skin_w_u[v_w * 4 + j_w])
				var pares_w: Array = []
				for o_w2: int in peso_acc:
					pares_w.append([float(peso_acc[o_w2]), o_w2])
				pares_w.sort_custom(func(a: Array, b: Array) -> bool: \
					return float(a[0]) > float(b[0]))
				var soma_w: float = 0.0
				for j_w2: int in mini(4, pares_w.size()):
					soma_w += float(pares_w[j_w2][0])
				var ossos_unha := PackedInt32Array([osso_meio, osso_meio,
					osso_meio, osso_meio])
				var pesos_unha := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
				if soma_w > 0.0:
					for j_w3: int in 4:
						if j_w3 < pares_w.size():
							ossos_unha[j_w3] = int(pares_w[j_w3][1])
							pesos_unha[j_w3] = float(pares_w[j_w3][0]) / soma_w
						else:
							pesos_unha[j_w3] = 0.0
				var raio_u: float = (0.0060 if fi_u == 0 else 0.0052) * s
				var raio_v: float = (0.0038 if fi_u == 0 else 0.0032) * s
				var vi_u: int = pos_u.size()
				for anel: int in aneis_unha + 1:
					var phi: float = PI * float(anel) / float(aneis_unha)
					for seg_i: int in seg_unha + 1:
						var teta: float = TAU * float(seg_i) / float(seg_unha)
						var local_u: Vector3 = dir_dedo * (cos(phi) * raio_u) \
							+ lado_dedo * (sin(phi) * cos(teta) * raio_v) \
							+ dorso * (sin(phi) * sin(teta) * 0.0012 * s)
						pos_u.append(centro_unha + local_u)
						var cu: Color = cor_unha
						cu.a = clampf(centro_unha.y / altura, 0.0, 1.0)
						cor_u.append(cu)
						uv_u.append(Vector2.ZERO)
						uv2_u.append(Vector2.ZERO)
						ossos_u.append_array(ossos_unha)
						pesos_u.append_array(pesos_unha)
				for anel2: int in aneis_unha:
					for seg2: int in seg_unha:
						var a_u: int = vi_u + anel2 * (seg_unha + 1) + seg2
						var b_u: int = a_u + seg_unha + 1
						idx_u.append_array(PackedInt32Array(
							[a_u, b_u, a_u + 1, b_u, b_u + 1, a_u + 1]))
		var nor_u: PackedVector3Array = _normais(pos_u, idx_u, [])
		var tan_u := PackedFloat32Array()
		tan_u.resize(pos_u.size() * 4)
		for i_u: int in pos_u.size():
			tan_u[i_u * 4] = 1.0
			tan_u[i_u * 4 + 3] = 1.0
		var malha_unhas: ArrayMesh = _para_array_mesh({
			"pos": pos_u, "nor": nor_u, "tan": tan_u, "cor": cor_u,
			"uv": uv_u, "uv2": uv2_u, "ossos": ossos_u,
			"pesos": pesos_u, "idx": idx_u})
		var mi_unhas := MeshInstance3D.new()
		mi_unhas.name = "Unhas"
		mi_unhas.mesh = malha_unhas
		mi_unhas.material_override = _material(0.32, true, 0.55)
		mi_unhas.skeleton = NodePath("../Esqueleto")
		mi_unhas.skin = skin
		mi_unhas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_unhas.custom_aabb = AABB(Vector3(-1.3, -0.15, -1.3),
			Vector3(2.6, altura + 0.7, 2.6))
		raiz.add_child(mi_unhas)
		malhas.append(mi_unhas)
		tris_rosto += idx_u.size() / 3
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
	# Mapa col entra suave e com piso: a 0,72 ele pintava órbita,
	# narina e boca de preto e o rosto lia como máscara suja.
	var fr: float = maxf(lerpf(1.0, float(col[v * 3]) / 255.0, 0.15), 0.87)
	var fg: float = maxf(lerpf(1.0, float(col[v * 3 + 1]) / 255.0, 0.15), 0.85)
	var fb: float = maxf(lerpf(1.0, float(col[v * 3 + 2]) / 255.0, 0.15), 0.83)
	# Variação de tom em duas escalas (mancha larga + grão fino).
	var variacao: float = 0.995 + 0.011 * sin(p.x * 47.0 + p.y * 31.0) \
		* sin(p.z * 53.0 - p.y * 23.0) \
		+ 0.005 * sin(p.x * 131.0 + p.z * 97.0) * sin(p.y * 117.0) \
		+ 0.003 * sin(p.x * 311.0 + p.y * 271.0) * sin(p.z * 293.0)
	variacao = lerpf(variacao, 1.0 + (variacao - 1.0) * 1.35, idade * 0.5)
	var c := Color(pele.r * fr * variacao, pele.g * fg * variacao,
		pele.b * fb * variacao)
	if p.y > altura * 0.80:
		var quente: Color = pele.lerp(Color(0.80, 0.56, 0.45), 0.20)
		# Bochechas.
		for sinal: float in [-1.0, 1.0]:
			var centro_b := Vector3(sinal * 0.048 * k,
				olho.y - 0.040 * k, olho.z - 0.018 * k)
			var db: float = p.distance_squared_to(centro_b) \
				/ (0.0016 * k * k)
			if db < 4.0:
				c = c.lerp(quente, 0.07 * exp(-db) * (1.0 - idade * 0.3))
			# Olheira leve sob os olhos.
			var centro_o := Vector3(sinal * olho.x, olho.y - 0.020 * k,
				olho.z + 0.004 * k)
			var do2: float = p.distance_squared_to(centro_o) \
				/ (0.00045 * k * k)
			if do2 < 4.0:
				c = c.darkened(0.028 * exp(-do2))
			# Orelhas mais quentes.
			var centro_e := Vector3(sinal * 0.082 * k,
				olho.y - 0.012 * k, olho.z - 0.085 * k)
			var de: float = p.distance_squared_to(centro_e) \
				/ (0.0008 * k * k)
			if de < 4.0:
				c = c.lerp(quente, 0.16 * exp(-de))
		# Sobrancelha pintada com pluma (a peça 3D sozinha enterra
		# o meio na testa curva e sobram dois pontos pretos).
		var esp_sob: float = 0.0038 if bool(ctx.get("feminino", false)) \
			else 0.0052
		if str(ctx.get("identidade", "")) == "marley":
			esp_sob = 0.0046
		var faixa_sob: float = exp(-pow((p.y - olho.y - 0.0145 * k)
			/ (esp_sob * k), 2.0)) \
			* clampf((absf(p.x) - 0.010 * k) / (0.010 * k), 0.0, 1.0) \
			* clampf((0.056 * k - absf(p.x)) / (0.012 * k), 0.0, 1.0) \
			* clampf((p.z - olho.z + 0.010 * k) / (0.020 * k), 0.0, 1.0)
		if faixa_sob > 0.01:
			var cor_sob: Color = Color(0.16, 0.12, 0.09)
			if str(ctx.get("identidade", "")) == "marquise":
				cor_sob = Color(0.38, 0.26, 0.19)
			elif str(ctx.get("identidade", "")) == "josias":
				cor_sob = Color(0.42, 0.40, 0.37)
			c = c.lerp(cor_sob, faixa_sob * 0.62)
		# Sombra da linha do cabelo na testa/têmporas: baixa a
		# linha percebida (testa alta de capacete) com borda
		# irregular de fio, sem geometria nova. Coque/careca não.
		var estilo_ctx: String = str(ctx.get("estilo", "social"))
		if estilo_ctx not in ["careca", "coque"]:
			var forca_linha: float = 0.13 if estilo_ctx == "grisalho" \
				else (0.17 if estilo_ctx == "comprido" else 0.22)
			var borda_linha: float = olho.y + 0.052 * k \
				+ 0.006 * k * sin(p.x * 130.0 / k + 1.7) \
				- 0.020 * k * clampf((absf(p.x) - 0.038 * k)
					/ (0.026 * k), 0.0, 1.0)
			var sombra_linha: float = clampf(
				(p.y - borda_linha + 0.010 * k) / (0.012 * k), 0.0, 1.0) \
				* clampf((p.z - olho.z + 0.030 * k) / (0.030 * k),
					0.0, 1.0) \
				* clampf((0.072 * k - absf(p.x)) / (0.014 * k), 0.0, 1.0)
			if sombra_linha > 0.01:
				c = c.lerp(ctx["cabelo"] as Color,
					sombra_linha * forca_linha)
		# Ponta do nariz.
		var centro_n := Vector3(0.0, olho.y - 0.038 * k, olho.z + 0.028 * k)
		var dn: float = p.distance_squared_to(centro_n) / (0.0005 * k * k)
		if dn < 4.0:
			c = c.lerp(quente, 0.08 * exp(-dn))
		# Transição tonal estreita no dorso: preserva o nariz esculpido
		# na malha, mas evita que a iluminação frontal apague sua ponte.
		var dorso_n := exp(-pow((p.x / (0.010 * k)), 2.0)) \
			* exp(-pow((p.y - (olho.y - 0.025 * k)) / (0.026 * k), 2.0)) \
			* clampf((p.z - olho.z + 0.010 * k) / (0.035 * k), 0.0, 1.0)
		if dorso_n > 0.01:
			c = c.lerp(quente, dorso_n * 0.035)
		# Asa do nariz e sulco nasolabial sombreados (relevo que a
		# malha tem mas a luz chapada apaga).
		for sinal2: float in [-1.0, 1.0]:
			var centro_a := Vector3(sinal2 * 0.021 * k,
				olho.y - 0.047 * k, olho.z + 0.016 * k)
			var da: float = p.distance_squared_to(centro_a) \
				/ (0.00028 * k * k)
			if da < 4.0:
				c = c.darkened(0.025 * exp(-da))
			# Sombra muito suave sob cada asa: dá leitura às narinas sem
			# desenhar dois pontos pretos artificiais no rosto.
			var centro_narina := Vector3(sinal2 * 0.0125 * k,
				olho.y - 0.0505 * k, olho.z + 0.022 * k)
			var dn2: float = p.distance_squared_to(centro_narina) \
				/ (0.00011 * k * k)
			if dn2 < 3.0:
				c = c.darkened(0.045 * exp(-dn2))
			var centro_s := Vector3(sinal2 * 0.030 * k,
				olho.y - 0.058 * k, olho.z + 0.010 * k)
			var ds: float = p.distance_squared_to(centro_s) \
				/ (0.0004 * k * k)
			if ds < 4.0:
				c = c.darkened((0.018 + 0.035 * idade) * exp(-ds))
	if bool(ctx.get("cavanhaque", false)) and p.y > altura * 0.80:
		# Cavanhaque de referencia (bigode fino + faixa no queixo e na
		# mandibula, bochecha limpa): pintura com pluma sob a camada 3D
		# conecta as pecas; alpha de barba rala, nunca mancha solida.
		var boca_p: float = olho.y - 0.064 * k
		var frente_p: float = clampf((p.z - olho.z + 0.048 * k)
			/ (0.036 * k), 0.0, 1.0)
		if frente_p > 0.0:
			var bigode_p: float = exp(-pow((p.y - boca_p - 0.0095 * k)
				/ (0.0042 * k), 2.0)) * clampf(
				(0.023 * k - absf(p.x)) / (0.009 * k), 0.0, 1.0)
			var alma_p: float = exp(-pow((p.y - boca_p + 0.011 * k)
				/ (0.005 * k), 2.0)) * clampf(
				(0.011 * k - absf(p.x)) / (0.006 * k), 0.0, 1.0)
			var queixo_p: float = clampf(
				(boca_p - 0.013 * k - p.y) / (0.010 * k), 0.0, 1.0) \
				* clampf((0.026 * k - absf(p.x)) / (0.010 * k), 0.0, 1.0)
			var faixa_p: float = exp(-pow((p.y - boca_p + 0.041 * k)
				/ (0.009 * k), 2.0)) * clampf(
				(absf(p.x) - 0.016 * k) / (0.010 * k), 0.0, 1.0) \
				* clampf((0.050 * k - absf(p.x)) / (0.012 * k), 0.0, 1.0)
			var cav: float = maxf(maxf(bigode_p * 0.68, alma_p),
				maxf(queixo_p, faixa_p * 0.8)) * frente_p
			if cav > 0.01:
				var fio_p: float = 0.82 + 0.18 * sin(p.x * 720.0 / k
					+ p.y * 260.0 / k)
				c = c.lerp(Color(0.15, 0.12, 0.10), cav * 0.72 * fio_p)
	# Mão/antebraço: nó dos dedos e cotovelo mais escuros e secos,
	# palma mais clara — mão de quem trabalha, não luva laranja.
	var osso_v: int = int((d["skin_idx"] as PackedByteArray)[v * 4])
	if osso_v >= 15:
		var grao: float = 0.5 + 0.5 * sin(p.y * 210.0 / k + p.x * 90.0)
		c = c.darkened(0.03 + 0.03 * grao)
	elif (osso_v == 4 or osso_v == 7) and p.y < altura * 0.62:
		c = c.darkened(0.04)
	# Unha, nó dos dedos, tendão e sujeira de mão/antebraço.
	var nrm_v: Vector3 = (ctx["nor"] as PackedVector3Array)[v]
	if osso_v >= 15:
		# Dorso do dedo na pose base aponta p/ fora (+-X, palma p/
		# dentro); usar nrm.z pintava a unha na lateral do dedo.
		var unha: float = clampf((altura * 0.390 - p.y) / (0.018 * k),
			0.0, 1.0) * clampf((absf(nrm_v.x) - 0.20) * 2.4, 0.0, 1.0) \
			* clampf(1.0 - absf(nrm_v.y + 0.15) * 1.6, 0.0, 1.0)
		if unha > 0.0:
			c = c.lerp(Color(0.84, 0.72, 0.66), unha * 0.62)
		var no_dedo: float = exp(-pow((p.y / altura - 0.415) / 0.012, 2.0))
		c = c.darkened(0.07 * no_dedo * clampf(nrm_v.z * 2.0, 0.0, 1.0))
	if osso_v in [4, 7]:
		c = c.darkened(0.035 * (0.5 + 0.5 * sin(p.x * 210.0 / k
			+ p.y * 40.0 / k)))
	var sujeira: float = float(ctx.get("sujeira", 0.05))
	if sujeira > 0.03:
		# Poeira pós-bomba: mãos, antebraço, pescoço e lateral do rosto;
		# arranhão leve na bochecha/antebraço quando a sujeira é alta.
		var poeira: float = sujeira * (0.13 if osso_v >= 4 and osso_v != 6
			and osso_v != 9 and osso_v != 12 else 0.045)
		var mancha: float = 0.5 + 0.5 * sin(p.x * 61.0 + p.y * 83.0) \
			* sin(p.z * 71.0 - p.y * 37.0)
		c = c.lerp(Color(0.38, 0.33, 0.27), poeira * mancha)
		if sujeira > 0.45 and p.y > altura * 0.80:
			var arranhao: float = exp(-pow((p.x - 0.045 * k
				- (olho.y - p.y) * 0.5) / (0.0035 * k), 2.0)) \
				* clampf(1.0 - absf(p.y - olho.y + 0.045 * k)
				/ (0.028 * k), 0.0, 1.0) * clampf(p.z / (0.06 * k),
				0.0, 1.0)
			c = c.lerp(Color(0.55, 0.22, 0.18), arranhao * 0.55)
	if contaminado:
		var h: float = _hash01(p.x * 61.7, p.y * 43.3, p.z * 29.1)
		if h > 0.95:
			c = c.darkened(0.22)
		elif h > 0.88:
			c = c.darkened(0.10)
		c = c.lerp(Color(0.50, 0.53, 0.40), 0.08)
	return c


static func _malha_corpo(ctx: Dictionary, contaminado: bool,
		estilo: String, barba: bool, cavanhaque: bool,
		cinto: bool) -> Dictionary:
	var d: Dictionary = ctx["dados"] as Dictionary
	var nv: int = int(d["nv"])
	var pos: PackedVector3Array = ctx["pos"] as PackedVector3Array
	var nor: PackedVector3Array = ctx["nor"] as PackedVector3Array
	# Em bermuda, a perna antes escondida pela calça precisa voltar
	# à malha visível. Nos demais figurinos, mantém a erosão de tris
	# sob roupa/calçado para poupar overdraw.
	var bermuda_corpo: bool = bool(ctx.get("bermuda", false))
	var idx: PackedInt32Array = (d["idx"] if bermuda_corpo \
		else d["idx_visivel"]) as PackedInt32Array
	var vivo: PackedByteArray = d["vertice_vivo"] as PackedByteArray
	var cor := PackedColorArray()
	cor.resize(nv)
	# Corpo sob roupa/cabelo pintado com a cor da camada (escurecida):
	# qualquer vazamento entre triângulos ou fenda de costura mostra a
	# cor da roupa, não um risco de pele no meio das costas/manga.
	# A camada do topo por vértice só depende da combinação
	# estilo/barba/cinto — cacheada entre identidades. Interior é o
	# erodido de 1 anel (borda não pinta: espinho escuro sobre a pele).
	var altura_ctx: float = float(ctx["altura"])
	var bermuda_ctx: bool = bool(ctx.get("bermuda", false))
	var chave_topo: String = "%s|%s|%s|%s|%s" % [estilo, barba, cavanhaque, cinto, bermuda_ctx]
	var topo: PackedByteArray
	if _cache_camada_topo.has(chave_topo):
		topo = _cache_camada_topo[chave_topo] as PackedByteArray
	else:
		var camadas: Dictionary = d["camadas"] as Dictionary
		var ordem: Array = [["shoe", 1], ["pants", 2], ["shirt", 3]]
		if cinto:
			ordem.append(["belt", 4])
		if estilo != "careca":
			ordem.append(["hair", 5])
			if estilo == "comprido":
				ordem.append(["long", 6])
		if barba:
			ordem.append(["beard", 7])
		# cavanhaque: pintado em _cor_pele, sem pintar o topo
		topo = PackedByteArray()
		topo.resize(nv)
		for item_v: Variant in ordem:
			var item: Array = item_v as Array
			# Cabelo/comprido/cinto pintam também o anel dilatado:
			# a borda da camada deslocada expunha pele clara em
			# ilhas nas têmporas e dentes no cinto. Sombra de raiz
			# sob a borda fecha a leitura sem triângulo novo.
			var chave_membros: String = "membros_dilatados" \
				if str(item[0]) in ["hair", "long", "belt"] else "interior"
			var interior: PackedByteArray = (camadas[str(item[0])] \
				as Dictionary)[chave_membros] as PackedByteArray
			var codigo: int = int(item[1])
			for v_t: int in nv:
				if interior[v_t] != 1:
					continue
				# Bermuda: o corpo volta a ser pele abaixo da barra.
				# A chave do cache inclui o tipo de peça para não contaminar
				# personagens que continuam usando calça comprida.
				if str(item[0]) == "pants" and bool(ctx.get("bermuda", false)) \
						and pos[v_t].y < altura_ctx * 0.425:
					continue
				topo[v_t] = codigo
		_cache_camada_topo[chave_topo] = topo
	var nomes_topo: Array[String] = ["", "shoe", "pants", "shirt",
		"belt", "hair", "long", "beard", "goatee"]
	var k_ctx: float = altura_ctx / 1.8
	var olho_ctx: Vector3 = ctx.get("olho",
		Vector3(0, altura_ctx * 0.93, 0.1))
	for v: int in nv:
		if vivo[v] == 0 and not bermuda_corpo:
			continue  # nenhum tri visível usa: cor irrelevante
		var codigo_v: int = topo[v]
		# Orelha nunca pintada de cabelo: era o retalho escuro
		# lateral em todos os closes de perfil.
		if codigo_v in [5, 6, 7] and absf(pos[v].x) > 0.045 * k_ctx \
				and pos[v].y > olho_ctx.y - 0.065 * k_ctx \
				and pos[v].y < olho_ctx.y + 0.040 * k_ctx \
				and pos[v].z > olho_ctx.z - 0.140 * k_ctx \
				and pos[v].z < olho_ctx.z - 0.020 * k_ctx:
			codigo_v = 0
		var cor_v: Color
		if codigo_v == 0:
			cor_v = _cor_pele(ctx, v, contaminado)
		elif codigo_v in [5, 6]:
			# Couro cabeludo um tico mais claro que o fio (raiz),
			# não buraco preto quando a camada abre.
			cor_v = _cor_camada(ctx, nomes_topo[codigo_v], v,
				pos[v]).lightened(0.05)
		else:
			cor_v = _cor_camada(ctx, nomes_topo[codigo_v], v,
				pos[v]).darkened(0.14)
		var cor_final: Color = cor_v.srgb_to_linear()
		cor_final.a = clampf(pos[v].y / altura_ctx, 0.0, 1.0)
		cor[v] = cor_final
	var uv: PackedVector2Array = d["corpo_uv"] as PackedVector2Array
	return {"pos": pos, "nor": nor, "tan": _tangentes(pos, nor, uv, idx),
		"cor": cor, "uv": uv, "uv2": d["corpo_uv2"],
		"ossos": d["corpo_ossos"], "pesos": d["corpo_pesos"],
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
		var cor_longe: Color = cor_v.srgb_to_linear()
		cor_longe.a = clampf(pos[li].y / float(ctx["altura"]), 0.0, 1.0)
		cor[li] = cor_longe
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
	for li2: int in n:
		pos[li2] += nor[li2] * 0.003
	return {"pos": pos, "nor": nor, "tan": tan, "cor": cor, "uv": uv,
		"uv2": uv2, "ossos": ossos, "pesos": pesos, "idx": idx}
