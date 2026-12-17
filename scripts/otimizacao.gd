extends Node
## OTIMIZAÇÃO GRÁFICA EM RUNTIME (Frente E) — iPhone 13 sem quedas
## constantes de FPS, superaquecimento ou memória excessiva, sem deixar
## feio. Quem manda nos níveis é configuracoes.gd (Config); este módulo
## aplica o que o nível significa dentro da cena: culling, LOD, sombras,
## luzes, partículas, setores e pooling. Não toca em gameplay/narrativa/
## diálogos/colisão do caminho — só decorativo, detalhe e orçamento.
##
## USO (coordenador, depois de montar a cena):
##   const Otimizacao := preload("res://scripts/otimizacao.gd")
##   var otim: Node = Otimizacao.new()
##   add_child(otim)
##   otim.iniciar(self)                 # audita + chunking + aplica nível
##   otim.definir_alvo(marley)          # setores/interior/LOD seguem ele
##   otim.registrar_personagem(raiz, 10, func(lod: String) -> void:
##       # remontar/trocar malha do personagem pro lod pedido
##       pass)
##   otim.registrar_interior(AABB(Vector3(-5, 0, -16), Vector3(10, 4, 10)))
##   # após trocar era (aplicar_era) ou montar conteúdo novo:
##   otim.reavaliar()
## O módulo ouve Config.qualidade_mudou sozinho (se o autoload existir);
## sem Config, chamar otim.definir_nivel(0|1|2) na mão.
## Opt-out por nó: no.set_meta("otim_isento", true) — nada aqui mexe nele
## (luz de narrativa, prop de cutscene, o que for).
##
## O QUE FAZ (tudo medido em docs/otimizacao-medicoes.md):
## 1. Chunking de MultiMesh: lote espalhado (mato/grama/janelas/fios) tem
##    AABB do bairro inteiro e NUNCA sai por frustum — desenha todas as
##    instâncias sempre. Aqui o lote vira células de ~18m com AABB justa
##    e origem no centro da célula (visibility_range passa a medir da
##    célula, não da origem do mundo). Grupos/meta/material/cores/
##    cast_shadow/visibility_range são preservados; referências antigas
##    ao MultiMeshInstance3D do lote grande morrem (chamar iniciar()
##    depois de montar, antes de guardar referência).
## 2. AABB correta onde a procedural engana: partículas (caixa de emissão
##    + deriva), vegetação com vento e tecido (margem pro deslocamento
##    do vertex shader não ser cortado pelo frustum).
## 3. visibility_range por importância onde a cena não definiu (respeita
##    o que mundo/menu já puseram) + margem de histerese anti-pop. Fade
##    por alpha (FADE_SELF) foi REJEITADO: joga material opaco pro passe
##    transparente (ordenação + custo) — margem + neblina escondem o
##    corte de detalhe pequeno a 40m+ sem pagar isso.
## 4. cast_shadow por tamanho/importância: detalhe <0,85m, transparente,
##    Label3D e partículas não projetam; na Média o corte sobe pra 1,4m.
##    Personagem sempre projeta (é o que ancora ele no chão).
## 5. Backface: cull_disabled só onde precisa (roupa/cabelo/folha/planta/
##    vento/transparente). Material duplo-lado usado só por caixa sólida
##    volta pra CULL_BACK (metade dos fragmentos de costas).
## 6. Setores: decorativo/partícula/Label3D longe do alvo desliga
##    (visible+process_mode) com histerese; colisão/estrutura/gameplay
##    nunca entram. Interior registrado esconde o decorativo externo
##    (prólogo dentro de casa não desenha o bairro pela parede).
## 7. Orçamento de luzes dinâmicas e partículas por nível, LOD de
##    personagem por distância+orçamento (perto >100k tris é luxo: no
##    máximo 2 na Alta, 1 na Média, 0 na Baixa), pooling genérico e
##    overlay de debug atrás de flag (Config.mostrar_fps).

signal lod_personagem_mudou(raiz: Node3D, lod: String)

const CELULA_CHUNK: float = 24.0
const CHUNK_DIAGONAL_MIN: float = 28.0
## Só divide lote com instância/tris suficiente pra pagar os draw calls
## extras das células (faixa de rua com 30 caixinhas não paga: medido).
const CHUNK_INSTANCIAS_MIN: int = 120
## Raio de setor ativo por nível [Baixa, Média, Alta].
const RAIO_SETOR: Array[float] = [48.0, 68.0, 95.0]
## Teto da faixa de visibilidade por nível (fator sobre a faixa da cena):
## na Baixa/Média o detalhe some mais cedo — a neblina cobre o corte.
const FATOR_FAIXA: Array[float] = [0.65, 0.85, 1.0]
## Teto de partículas emitindo ao mesmo tempo, por nível.
const TETO_PARTICULAS: Array[int] = [220, 450, 800]
const RATIO_PARTICULAS: Array[float] = [0.35, 0.7, 1.0]
## Teto de distância de desenho de partículas, por nível.
const DIST_PARTICULAS: Array[float] = [42.0, 58.0, 80.0]
## Luzes posicionais (omni+spot) ativas ao mesmo tempo, por nível.
const TETO_LUZES: Array[int] = [2, 4, 6]
## Sombras posicionais simultâneas (spot do farol é a única hoje).
const TETO_SOMBRAS_LUZ: Array[int] = [0, 0, 1]
## Orçamento de LOD de personagem: [perto, medio] simultâneos por nível.
const TETO_LOD_PERTO: Array[int] = [0, 1, 2]
const TETO_LOD_MEDIO: Array[int] = [3, 5, 8]
const DIST_LOD_PERTO: Array[float] = [0.0, 4.5, 7.0]
const DIST_LOD_MEDIO: float = 26.0
const INTERVALO_SETOR: float = 0.25
const INTERVALO_LOD: float = 0.3

var _raiz: Node
var _alvo: Node3D
var _nivel: int = 1
var _iniciado: bool = false
var _tempo_setor: float = 0.0
var _tempo_lod: float = 0.0
var _tempo_debug: float = 0.0
# Registros da auditoria: {no, tamanho, sombra_base, faixa_base, personagem}
var _malhas: Array[Dictionary] = []
var _particulas: Array[Dictionary] = []  # {no, faixa_base, emitindo_base}
var _luzes: Array[Dictionary] = []       # {no, sombra_base, visivel_base}
var _setores: Array[Dictionary] = []     # {no, centro, ativo, visivel_base}
var _interiores: Array[AABB] = []
var _modo_interior_manual: int = -1      # -1 auto, 0 fora, 1 dentro
var _dentro_interior: bool = false
var _personagens: Array[Dictionary] = [] # {raiz, prioridade, trocar, lod, ultimo_troca}
var _pools: Dictionary = {}
var _relatorio: Dictionary = {}
var _debug_camada: CanvasLayer
var _debug_rotulo: Label
var _luzes_ordenadas: Array[Dictionary] = []  # reutilizada (sem alloc/frame)
var _candidatos_lod: Array[Dictionary] = []   # idem
var _memo_personagem: Dictionary = {}         # nó -> bool, por auditoria
var _setores_por_no: Dictionary = {}          # dedup O(1) no registro


# ================================================================ API
func iniciar(raiz: Node) -> void:
	_raiz = raiz
	_nivel = _nivel_do_config()
	_auditar()
	_iniciado = true
	_conectar_config()
	definir_nivel(_nivel)
	atualizar_agora()
	if _mostrar_fps_do_config():
		mostrar_debug(true)


func definir_alvo(alvo: Node3D) -> void:
	_alvo = alvo
	atualizar_agora()


## Nível 0 Baixa, 1 Média, 2 Alta (o Config chama via sinal; manual ok).
func definir_nivel(nivel: int) -> void:
	_nivel = clampi(nivel, 0, 2)
	if not _iniciado:
		return
	_aplicar_sombras()
	_aplicar_faixas()
	_aplicar_particulas()
	_aplicar_luzes()
	atualizar_agora()
	_avaliar_lods(true)


## Reaudita a cena (conteúdo novo montado, troca de era): recaptura a
## visibilidade base dos setores/luzes pra não ressuscitar o que a era
## escondeu, e inclui nós novos. Chunking roda de novo só em lote novo.
func reavaliar() -> void:
	if _raiz == null:
		return
	_auditar()
	definir_nivel(_nivel)


## Força a avaliação de setores/interior/luzes agora (cutscene, teleporte,
## harness de medição). Sem alvo, usa a câmera ativa do viewport.
func atualizar_agora() -> void:
	if not _iniciado:
		return
	var pos: Vector3 = _posicao_referencia()
	_avaliar_interior(pos)
	_avaliar_setores(pos)
	_aplicar_luzes()


## Registra personagem pro LOD por distância+orçamento. `trocar(lod)` é
## chamado com "perto"|"medio"|"longe" quando a decisão muda (com
## histerese e intervalo mínimo — remontar malha não é de graça).
## prioridade maior = ganha o orçamento primeiro (Marley = 100).
func registrar_personagem(raiz_personagem: Node3D, prioridade: int, trocar: Callable) -> void:
	for entrada: Dictionary in _personagens:
		if entrada["raiz"] == raiz_personagem:
			entrada["prioridade"] = prioridade
			entrada["trocar"] = trocar
			return
	_personagens.append({
		"raiz": raiz_personagem, "prioridade": prioridade,
		"trocar": trocar, "lod": "", "ultima_troca": -10.0,
	})
	_avaliar_lods(true)


## LOD recomendado pra uma distância no nível atual (sem orçamento).
func lod_recomendado(distancia: float) -> String:
	if distancia <= DIST_LOD_PERTO[_nivel]:
		return "perto"
	if distancia <= DIST_LOD_MEDIO:
		return "medio"
	return "longe"


## Interior (casa do Marley, mercado): dentro dele, decorativo externo
## some. AABB em coordenadas do mundo.
func registrar_interior(caixa_mundo: AABB) -> void:
	_interiores.append(caixa_mundo)
	atualizar_agora()


## Força modo interior (cutscene) ou volta pro automático com -1.
func definir_modo_interior(modo: int) -> void:
	_modo_interior_manual = clampi(modo, -1, 1)
	atualizar_agora()


## Decorativo extra pro sistema de setores (além dos grupos conhecidos).
func registrar_decorativo(no: Node3D) -> void:
	_registrar_setor(no)


## O que a auditoria fez (pra log/coordenador conferir).
func relatorio() -> Dictionary:
	return _relatorio.duplicate()


# ================================================================ POOL
## Pool genérico de nós (partículas de impacto, poeira de passo, cascas,
## o que aparecer em rajada): reutiliza em vez de instanciar/liberar no
## meio do frame. `fabrica` devolve um Node novo já montado.
##   var pool = otim.criar_pool("poeira_passo", func() -> Node: ..., 24)
##   var p: Node = pool.obter()        # visível, processando
##   pool.devolver(p)                  # some e para de processar
func criar_pool(nome: String, fabrica: Callable, maximo: int = 32) -> Pool:
	if _pools.has(nome):
		return _pools[nome] as Pool
	var pool := Pool.new()
	pool.configurar(self, fabrica, maximo)
	_pools[nome] = pool
	return pool


class Pool:
	extends RefCounted
	var _dono: Node
	var _fabrica: Callable
	var _maximo: int = 32
	var _livres: Array[Node] = []
	var _em_uso: int = 0

	func configurar(dono: Node, fabrica: Callable, maximo: int) -> void:
		_dono = dono
		_fabrica = fabrica
		_maximo = maxi(maximo, 1)

	func preaquecer(quantidade: int) -> void:
		for i: int in mini(quantidade, _maximo):
			var no: Node = _fabrica.call() as Node
			if no != null:
				_guardar(no)

	func obter() -> Node:
		var no: Node
		if _livres.is_empty():
			no = _fabrica.call() as Node
			if no == null:
				return null
			_dono.add_child(no)
		else:
			no = _livres.pop_back() as Node
		_em_uso += 1
		no.process_mode = Node.PROCESS_MODE_INHERIT
		if no is Node3D:
			(no as Node3D).visible = true
		if no is GPUParticles3D:
			(no as GPUParticles3D).restart()
		return no

	func devolver(no: Node) -> void:
		if no == null or not is_instance_valid(no):
			return
		_em_uso = maxi(_em_uso - 1, 0)
		if _livres.size() >= _maximo:
			no.queue_free()
			return
		_guardar(no)

	func _guardar(no: Node) -> void:
		if no.get_parent() == null:
			_dono.add_child(no)
		no.process_mode = Node.PROCESS_MODE_DISABLED
		if no is Node3D:
			(no as Node3D).visible = false
		if no is GPUParticles3D:
			(no as GPUParticles3D).emitting = false
		_livres.append(no)

	func livres() -> int:
		return _livres.size()

	func em_uso() -> int:
		return _em_uso


# ================================================================ DEBUG
## Overlay de desempenho (atrás de flag: Config.mostrar_fps ou chamada
## direta). Atualiza 2x/s; não captura toque.
func mostrar_debug(ligado: bool) -> void:
	if ligado and _debug_camada == null:
		_debug_camada = CanvasLayer.new()
		_debug_camada.layer = 128
		add_child(_debug_camada)
		_debug_rotulo = Label.new()
		_debug_rotulo.position = Vector2(12, 10)
		_debug_rotulo.add_theme_font_size_override("font_size", 20)
		_debug_rotulo.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
		_debug_rotulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		_debug_rotulo.add_theme_constant_override("shadow_offset_x", 2)
		_debug_rotulo.add_theme_constant_override("shadow_offset_y", 2)
		_debug_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_debug_camada.add_child(_debug_rotulo)
	if _debug_camada != null:
		_debug_camada.visible = ligado


func _atualizar_debug() -> void:
	if _debug_camada == null or not _debug_camada.visible:
		return
	var setores_ativos: int = 0
	for s: Dictionary in _setores:
		if bool(s["ativo"]):
			setores_ativos += 1
	_debug_rotulo.text = "FPS %d  frame %.1fms  nível %d  escala %.2f\n" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		_nivel, get_tree().root.scaling_3d_scale]
	_debug_rotulo.text += "draw %d  prim %d  obj %d\n" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))]
	_debug_rotulo.text += "RAM %.0fMB  VRAM %.0fMB  setores %d/%d  interior %s" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		setores_ativos, _setores.size(), "sim" if _dentro_interior else "não"]


# ================================================================ INTERNO
func _nivel_do_config() -> int:
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_method("nivel_atual"):
		return clampi(int(cfg.call("nivel_atual")), 0, 2)
	return 1


func _mostrar_fps_do_config() -> bool:
	var cfg: Node = get_node_or_null("/root/Config")
	return cfg != null and bool(cfg.get("mostrar_fps"))


func _conectar_config() -> void:
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_signal("qualidade_mudou") \
			and not cfg.is_connected("qualidade_mudou", definir_nivel):
		cfg.connect("qualidade_mudou", definir_nivel)


func _posicao_referencia() -> Vector3:
	if _alvo != null and is_instance_valid(_alvo):
		return _alvo.global_position
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		return camera.global_position
	return Vector3.ZERO


func _isento(no: Node) -> bool:
	return no.has_meta("otim_isento") and bool(no.get_meta("otim_isento"))


func _eh_personagem(no: Node) -> bool:
	# Memo por auditoria: antes cada malha subia a árvore inteira
	# comparando com todos os personagens registrados (reavaliar na
	# troca de era custava 195–371ms nesta VM — hitch visível).
	if _memo_personagem.has(no):
		return bool(_memo_personagem[no])
	var cadeia: Array[Node] = []
	var atual: Node = no
	var resultado: bool = false
	while atual != null and atual != _raiz:
		if _memo_personagem.has(atual):
			resultado = bool(_memo_personagem[atual])
			break
		cadeia.append(atual)
		if atual.is_in_group("personagem"):
			resultado = true
			break
		var script: Script = atual.get_script() as Script
		if script != null:
			var caminho: String = script.resource_path
			if caminho.ends_with("personagem.gd") or caminho.ends_with("corpo_humano.gd"):
				resultado = true
				break
		for entrada: Dictionary in _personagens:
			if entrada["raiz"] == atual:
				resultado = true
				break
		if resultado:
			break
		atual = atual.get_parent()
	for no_cadeia: Node in cadeia:
		_memo_personagem[no_cadeia] = resultado
	return resultado


## AABB que o culling enxerga: custom_aabb quando definida (o get_aabb()
## do MultiMeshInstance3D devolve caixa vazia no 4.3 — lote com custom
## gigante parecia pontinho na origem e nunca era dividido/cortado).
func _aabb_efetiva(gi: GeometryInstance3D) -> AABB:
	if gi.custom_aabb.size.length() > 0.001:
		return gi.custom_aabb
	return gi.get_aabb()


func _rotulo(no: Node) -> String:
	if no.has_meta("rotulo"):
		return String(no.get_meta("rotulo"))
	return no.name


func _auditar() -> void:
	_malhas.clear()
	_particulas.clear()
	_luzes.clear()
	_setores.clear()
	_setores_por_no.clear()
	_relatorio = {
		"lotes_divididos": 0, "chunks_criados": 0, "aabbs_corrigidas": 0,
		"faixas_definidas": 0, "sombras_desligadas": 0,
		"materiais_backface_corrigidos": 0, "setores": 0,
		"luzes_gerenciadas": 0, "particulas_gerenciadas": 0,
	}
	var t_inicio: int = Time.get_ticks_usec()
	_memo_personagem.clear()
	_dividir_lotes()
	# Uma passada só pela árvore coletando tudo (antes: 5 find_children
	# tipados + get_nodes_in_group, cada um varrendo ~4.000 nós).
	var geometrias: Array[GeometryInstance3D] = []
	for no: Node in _raiz.find_children("*", "", true, false):
		if no is GeometryInstance3D:
			geometrias.append(no as GeometryInstance3D)
		elif no is Light3D and not (no is DirectionalLight3D):
			var luz := no as Light3D
			if not _isento(luz):
				_luzes.append({
					"no": luz, "sombra_base": luz.shadow_enabled,
					"visivel_base": luz.visible, "dist2": 0.0,
				})
		elif no is Node3D and (no.is_in_group("decor_distante") \
				or no.is_in_group("visual_detalhe")):
			_registrar_setor(no as Node3D)
	_auditar_malhas(geometrias)
	_auditar_particulas(geometrias)
	_auditar_backface(geometrias)
	_relatorio["setores"] = _setores.size()
	_relatorio["luzes_gerenciadas"] = _luzes.size()
	_relatorio["auditoria_ms"] = snappedf(
		float(Time.get_ticks_usec() - t_inicio) / 1000.0, 0.1)


# ---- Chunking de MultiMesh -------------------------------------------
func _dividir_lotes() -> void:
	var lotes: Array[Node] = _raiz.find_children("*", "MultiMeshInstance3D", true, false)
	for no: Node in lotes:
		var mmi := no as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null or mmi.multimesh.mesh == null:
			continue
		if _isento(mmi) or mmi.has_meta("otim_chunk"):
			continue
		var mm: MultiMesh = mmi.multimesh
		if mm.instance_count == 0:
			continue
		var caixa: AABB = _aabb_efetiva(mmi)
		var diagonal_xz: float = Vector2(caixa.size.x, caixa.size.z).length()
		if diagonal_xz < CHUNK_DIAGONAL_MIN or mm.instance_count < CHUNK_INSTANCIAS_MIN:
			continue
		# Agrupa instâncias por célula XZ (coordenadas locais do lote).
		var celulas: Dictionary = {}  # Vector2i -> Array[int]
		for i: int in mm.instance_count:
			var origem: Vector3 = mm.get_instance_transform(i).origin
			var chave := Vector2i(
				int(floor(origem.x / CELULA_CHUNK)),
				int(floor(origem.z / CELULA_CHUNK)))
			if not celulas.has(chave):
				celulas[chave] = []
			(celulas[chave] as Array).append(i)
		if celulas.size() <= 1:
			# Driver dummy (headless) não retém transforms de MultiMesh:
			# tudo cai numa célula só. No aparelho/driver real divide.
			_relatorio["lotes_sem_transforms"] = \
				int(_relatorio.get("lotes_sem_transforms", 0)) + 1
			continue
		var pai: Node = mmi.get_parent()
		if pai == null:
			continue
		var indice_chunk: int = 0
		for chave: Vector2i in celulas.keys():
			var indices: Array = celulas[chave]
			# Centro da célula: origem do chunk (visibility_range e frustum
			# passam a medir daqui). Instâncias são deslocadas por -centro.
			var centro := Vector3(
				(float(chave.x) + 0.5) * CELULA_CHUNK, 0.0,
				(float(chave.y) + 0.5) * CELULA_CHUNK)
			var mm_chunk := MultiMesh.new()
			mm_chunk.transform_format = mm.transform_format
			mm_chunk.use_colors = mm.use_colors
			mm_chunk.use_custom_data = mm.use_custom_data
			mm_chunk.mesh = mm.mesh
			mm_chunk.instance_count = indices.size()
			var minimo := Vector3(1e9, 1e9, 1e9)
			var maximo := Vector3(-1e9, -1e9, -1e9)
			for j: int in indices.size():
				var t: Transform3D = mm.get_instance_transform(int(indices[j]))
				t.origin -= centro
				mm_chunk.set_instance_transform(j, t)
				if mm.use_colors:
					mm_chunk.set_instance_color(j, mm.get_instance_color(int(indices[j])))
				if mm.use_custom_data:
					mm_chunk.set_instance_custom_data(j, mm.get_instance_custom_data(int(indices[j])))
				minimo = minimo.min(t.origin)
				maximo = maximo.max(t.origin)
			var chunk := MultiMeshInstance3D.new()
			chunk.name = "%s_c%d" % [mmi.name, indice_chunk]
			chunk.set_meta("otim_chunk", true)
			if mmi.has_meta("rotulo"):
				chunk.set_meta("rotulo", mmi.get_meta("rotulo"))
			chunk.multimesh = mm_chunk
			chunk.material_override = mmi.material_override
			chunk.cast_shadow = mmi.cast_shadow
			chunk.visibility_range_begin = mmi.visibility_range_begin
			chunk.visibility_range_begin_margin = mmi.visibility_range_begin_margin
			chunk.visibility_range_end = mmi.visibility_range_end
			chunk.visibility_range_end_margin = mmi.visibility_range_end_margin
			chunk.gi_mode = mmi.gi_mode
			chunk.visible = mmi.visible
			chunk.transform = mmi.transform * Transform3D(Basis.IDENTITY, centro)
			var margem: float = mm.mesh.get_aabb().size.length() * 0.5 + 0.25
			chunk.custom_aabb = AABB(
				minimo - Vector3.ONE * margem,
				(maximo - minimo) + Vector3.ONE * margem * 2.0)
			for grupo: StringName in mmi.get_groups():
				chunk.add_to_group(grupo)
			pai.add_child(chunk)
			indice_chunk += 1
		_relatorio["lotes_divididos"] = int(_relatorio["lotes_divididos"]) + 1
		_relatorio["chunks_criados"] = int(_relatorio["chunks_criados"]) + indice_chunk
		pai.remove_child(mmi)
		mmi.queue_free()


# ---- Malhas: AABB, faixa de visibilidade, sombra, setores ------------
func _auditar_malhas(geometrias: Array[GeometryInstance3D]) -> void:
	var decor_grupos: Array[String] = ["decor_distante", "visual_detalhe"]
	for no: Node in geometrias:
		var gi := no as GeometryInstance3D
		if gi == null or _isento(gi):
			continue
		var personagem: bool = _eh_personagem(gi)
		var tamanho: float = 3.0
		var caixa: AABB = _aabb_efetiva(gi)
		if caixa.size.length() > 0.001:
			var escala: Vector3 = gi.global_transform.basis.get_scale()
			tamanho = maxf(caixa.size.x * absf(escala.x),
				maxf(caixa.size.y * absf(escala.y), caixa.size.z * absf(escala.z)))
		# AABB com margem onde o vertex shader desloca (vento/tecido):
		# sem margem o frustum corta a folha/barra na borda da tela.
		if gi.custom_aabb.size.length() <= 0.001 and caixa.size.length() > 0.001:
			var margem: float = 0.0
			if gi.is_in_group("visual_vento"):
				margem = 0.35
			elif personagem:
				margem = 0.15
			if margem > 0.0:
				gi.custom_aabb = caixa.grow(margem)
				_relatorio["aabbs_corrigidas"] = int(_relatorio["aabbs_corrigidas"]) + 1
		# Faixa de visibilidade por importância, só onde a cena não pôs.
		if gi.visibility_range_end <= 0.0 and not personagem:
			var faixa: float = 130.0
			if tamanho < 1.1:
				faixa = 48.0
			elif tamanho < 2.6:
				faixa = 80.0
			gi.visibility_range_end = faixa
			gi.visibility_range_end_margin = maxf(gi.visibility_range_end_margin, faixa * 0.12)
			_relatorio["faixas_definidas"] = int(_relatorio["faixas_definidas"]) + 1
		elif gi.visibility_range_end > 0.0:
			# Margem de histerese anti-pop (sem custo de alpha).
			gi.visibility_range_end_margin = maxf(
				gi.visibility_range_end_margin, gi.visibility_range_end * 0.1)
		_malhas.append({
			"no": gi, "tamanho": tamanho, "personagem": personagem,
			"sombra_base": gi.cast_shadow,
			"faixa_base": float(gi.get_meta("otim_faixa_base")) \
				if gi.has_meta("otim_faixa_base") else gi.visibility_range_end,
		})
		# Setores: só decorativo conhecido. Estrutura/colisão/gameplay fora.
		var decorativo: bool = false
		for grupo: String in decor_grupos:
			if gi.is_in_group(grupo):
				decorativo = true
		# Chunks de vegetação entram no setor só pelo modo interior
		# (o raio de setor é maior que a faixa deles: fora de interior
		# quem corta é o visibility_range, sem pop de setor).
		if gi.has_meta("otim_chunk") and gi.is_in_group("vegetacao_densa"):
			decorativo = true
		if decorativo and not personagem:
			_registrar_setor(gi)
		elif not personagem and gi is MeshInstance3D and tamanho < 2.6 \
				and gi.visibility_range_end > 0.0 and gi.visibility_range_end <= 80.0:
			# Detalhe pequeno longe, dentro de casa/mercado: atrás de
			# parede não se vê (sem occlusion culling no Mobile, ele
			# desenhava mesmo assim — ~190 meshes no spawn/prólogo).
			# Fora de interior quem manda é o visibility_range.
			_registrar_setor(gi, true, gi.visibility_range_end)


func _registrar_setor(no: Node3D, so_interior: bool = false, faixa_base: float = 0.0) -> void:
	if no == null or _isento(no) or _setores_por_no.has(no):
		return
	_setores_por_no[no] = true
	var centro: Vector3 = no.global_position
	if no is GeometryInstance3D:
		var caixa_mundo: AABB = no.global_transform * _aabb_efetiva(no as GeometryInstance3D)
		centro = caixa_mundo.get_center()
	# Detalhe interior já encolhido numa auditoria anterior: a faixa
	# base verdadeira mora no meta (a atual está em 20m).
	if so_interior and no.has_meta("otim_faixa_base"):
		faixa_base = float(no.get_meta("otim_faixa_base"))
	_setores.append({
		"no": no, "centro": centro, "ativo": true, "so_interior": so_interior,
		"faixa_base": faixa_base,
		"visivel_base": no.visible, "processo_base": no.process_mode,
	})


func _auditar_particulas(geometrias: Array[GeometryInstance3D]) -> void:
	for no: Node in geometrias:
		var p := no as GPUParticles3D
		if p == null or _isento(p):
			continue
		# AABB de visibilidade das partículas: a padrão é uma caixinha na
		# origem — poeira emitida numa caixa de 34m some quando a origem
		# sai da tela. Caixa = emissão + deriva (velocidade x vida).
		var extents := Vector3(1, 1, 1)
		var deriva: float = 2.0
		var processo := p.process_material as ParticleProcessMaterial
		if processo != null:
			if processo.emission_shape == ParticleProcessMaterial.EMISSION_SHAPE_BOX:
				extents = processo.emission_box_extents
			elif processo.emission_shape == ParticleProcessMaterial.EMISSION_SHAPE_SPHERE:
				extents = Vector3.ONE * processo.emission_sphere_radius
			deriva = processo.initial_velocity_max * p.lifetime \
				+ processo.gravity.length() * p.lifetime * p.lifetime * 0.5
		var meia: Vector3 = extents + Vector3.ONE * (deriva + 0.5)
		p.visibility_aabb = AABB(-meia, meia * 2.0)
		_relatorio["aabbs_corrigidas"] = int(_relatorio["aabbs_corrigidas"]) + 1
		_particulas.append({
			"no": p, "faixa_base": p.visibility_range_end,
			"emitindo_base": p.emitting,
		})
		_registrar_setor(p)
	_relatorio["particulas_gerenciadas"] = _particulas.size()
	# Luzes posicionais já coletadas na passada única de _auditar
	# (sol é do Config, grupo "sol"; aqui só omni/spot).


# ---- Backface ---------------------------------------------------------
func _auditar_backface(geometrias: Array[GeometryInstance3D]) -> void:
	# Material duplo-lado só fica se algum usuário precisa (roupa/cabelo/
	# folha/planta/vento/transparente). Compartilhado com caixa sólida e
	# nada mais: volta pra CULL_BACK.
	var uso: Dictionary = {}  # Material -> bool precisa_duplo
	var dicas: Array[String] = ["roupa", "camisa", "calca", "cabelo", "folha",
		"planta", "copa", "mato", "grama", "tecido", "saia", "capa", "bandeira"]
	for gi: GeometryInstance3D in geometrias:
		var materiais: Array[Material] = []
		if gi.material_override != null:
			materiais.append(gi.material_override)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var mi := gi as MeshInstance3D
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.mesh.surface_get_material(s)
				if m != null:
					materiais.append(m)
		var precisa: bool = gi.is_in_group("visual_vento") or _eh_personagem(gi)
		if not precisa and not materiais.is_empty():
			var todos_decididos: bool = true
			for mat_pre: Material in materiais:
				if mat_pre is BaseMaterial3D and not bool(uso.get(mat_pre, false)):
					todos_decididos = false
					break
			if todos_decididos:
				continue
		if not precisa:
			var rotulo: String = _rotulo(gi).to_lower()
			var pai: Node = gi.get_parent()
			if pai != null:
				rotulo += " " + _rotulo(pai).to_lower()
			for dica: String in dicas:
				if dica in rotulo:
					precisa = true
					break
		for mat: Material in materiais:
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					precisa = true
				uso[bm] = bool(uso.get(bm, false)) or precisa
	for mat: BaseMaterial3D in uso.keys():
		if mat.cull_mode == BaseMaterial3D.CULL_DISABLED and not bool(uso[mat]):
			mat.cull_mode = BaseMaterial3D.CULL_BACK
			_relatorio["materiais_backface_corrigidos"] = \
				int(_relatorio["materiais_backface_corrigidos"]) + 1


# ---- Aplicação por nível ----------------------------------------------
func _aplicar_sombras() -> void:
	var corte: float = [0.85, 1.4, 0.85][_nivel]
	var desligadas: int = 0
	for entrada: Dictionary in _malhas:
		if not is_instance_valid(entrada["no"]):
			continue
		var gi := entrada["no"] as GeometryInstance3D
		if gi == null:
			continue
		var base: GeometryInstance3D.ShadowCastingSetting = entrada["sombra_base"]
		var projetar: bool = base != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if projetar and not bool(entrada["personagem"]):
			if gi is Label3D or gi is GPUParticles3D:
				projetar = false
			elif float(entrada["tamanho"]) < corte:
				projetar = false
			else:
				var mat := gi.material_override as BaseMaterial3D
				if mat != null and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					projetar = false
		gi.cast_shadow = base if projetar \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not projetar and base != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			desligadas += 1
	_relatorio["sombras_desligadas"] = desligadas


func _aplicar_faixas() -> void:
	for entrada: Dictionary in _malhas:
		if not is_instance_valid(entrada["no"]) or bool(entrada["personagem"]):
			continue
		var gi := entrada["no"] as GeometryInstance3D
		if gi == null:
			continue
		var faixa_base: float = float(entrada.get("faixa_base", 0.0))
		if faixa_base > 0.0:
			gi.visibility_range_end = faixa_base * FATOR_FAIXA[_nivel]
			if _dentro_interior and gi.has_meta("otim_faixa_base"):
				gi.visibility_range_end = minf(gi.visibility_range_end, 20.0)
			gi.visibility_range_end_margin = gi.visibility_range_end * 0.1


func _aplicar_particulas() -> void:
	# Orçamento absoluto: soma do que emitiria no ratio do nível; se
	# passar do teto, todos cedem proporcionalmente (ninguém some).
	var total: float = 0.0
	for entrada: Dictionary in _particulas:
		if not is_instance_valid(entrada["no"]):
			continue
		var p := entrada["no"] as GPUParticles3D
		if p != null and bool(entrada["emitindo_base"]):
			total += float(p.amount) * RATIO_PARTICULAS[_nivel]
	var fator: float = 1.0
	if total > float(TETO_PARTICULAS[_nivel]) and total > 0.0:
		fator = float(TETO_PARTICULAS[_nivel]) / total
	for entrada: Dictionary in _particulas:
		if not is_instance_valid(entrada["no"]):
			continue
		var p := entrada["no"] as GPUParticles3D
		if p == null:
			continue
		p.amount_ratio = clampf(RATIO_PARTICULAS[_nivel] * fator, 0.02, 1.0)
		var faixa_base: float = float(entrada["faixa_base"])
		if faixa_base > 0.0:
			p.visibility_range_end = minf(faixa_base, DIST_PARTICULAS[_nivel])
	_relatorio["particulas_fator_orcamento"] = snappedf(fator, 0.01)


func _aplicar_luzes() -> void:
	if _luzes.is_empty():
		return
	var pos: Vector3 = _posicao_referencia()
	# Ordena por distância: as mais perto do jogador ganham o orçamento.
	# Sem alocação: array reutilizado + dist2 pré-calculada (o comparador
	# antigo buscava global_position a cada comparação, 4x/s).
	_luzes_ordenadas.clear()
	for entrada_luz: Dictionary in _luzes:
		if is_instance_valid(entrada_luz["no"]):
			entrada_luz["dist2"] = pos.distance_squared_to(
				(entrada_luz["no"] as Light3D).global_position)
			_luzes_ordenadas.append(entrada_luz)
	_luzes_ordenadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist2"]) < float(b["dist2"]))
	var ordenadas: Array[Dictionary] = _luzes_ordenadas
	var ativas: int = 0
	var sombras: int = 0
	for entrada: Dictionary in ordenadas:
		if not is_instance_valid(entrada["no"]):
			continue
		var luz := entrada["no"] as Light3D
		if luz == null:
			continue
		if not bool(entrada["visivel_base"]):
			luz.visible = false  # era/cena escondeu: respeita
			continue
		var alcance: float = 30.0
		if luz is OmniLight3D:
			alcance = (luz as OmniLight3D).omni_range
		elif luz is SpotLight3D:
			alcance = (luz as SpotLight3D).spot_range
		var limite: float = alcance + 18.0
		# Longe além do alcance + margem: nem entra na lista de luzes.
		var dentro: bool = float(entrada["dist2"]) <= limite * limite \
			and ativas < TETO_LUZES[_nivel]
		luz.visible = dentro
		if dentro:
			ativas += 1
			var quer_sombra: bool = bool(entrada["sombra_base"])
			luz.shadow_enabled = quer_sombra and sombras < TETO_SOMBRAS_LUZ[_nivel]
			if luz.shadow_enabled:
				sombras += 1
	_relatorio["luzes_ativas"] = ativas


# ---- Setores / interior -----------------------------------------------
func _avaliar_interior(pos: Vector3) -> void:
	if _modo_interior_manual >= 0:
		_dentro_interior = _modo_interior_manual == 1
		return
	if _interiores.is_empty():
		_dentro_interior = false
		return
	var dentro: bool = false
	for caixa: AABB in _interiores:
		# Histerese de 1m: entrar exige estar dentro; sair exige afastar.
		var margem: float = 1.0 if _dentro_interior else 0.0
		if caixa.grow(margem).has_point(pos):
			dentro = true
			break
	_dentro_interior = dentro


func _avaliar_setores(pos: Vector3) -> void:
	var raio: float = RAIO_SETOR[_nivel]
	for s: Dictionary in _setores:
		if not is_instance_valid(s["no"]):
			continue
		var no := s["no"] as Node3D
		if no == null:
			continue
		var centro: Vector3 = s["centro"]
		var dist2: float = pos.distance_squared_to(centro)
		if bool(s.get("so_interior", false)):
			# Detalhe pequeno: dentro de interior a faixa encolhe pra
			# 20m (atrás de parede não se vê; sem occlusion no Mobile
			# desenhava mesmo assim). Via faixa, não visible: era e
			# reavaliar() não brigam com o setor.
			var gi_det := no as GeometryInstance3D
			var encolher: bool = _dentro_interior
			if encolher and not no.has_meta("otim_faixa_base"):
				no.set_meta("otim_faixa_base", float(s["faixa_base"]))
				gi_det.visibility_range_end = minf(
					float(s["faixa_base"]) * FATOR_FAIXA[_nivel], 20.0)
				gi_det.visibility_range_end_margin = \
					gi_det.visibility_range_end * 0.1
			elif not encolher and no.has_meta("otim_faixa_base"):
				no.remove_meta("otim_faixa_base")
				gi_det.visibility_range_end = \
					float(s["faixa_base"]) * FATOR_FAIXA[_nivel]
				gi_det.visibility_range_end_margin = \
					gi_det.visibility_range_end * 0.1
			continue
		var limite: float = raio + (8.0 if bool(s["ativo"]) else 0.0)
		var deve_ativar: bool = dist2 <= limite * limite
		if _dentro_interior and dist2 > 196.0:
			# Dentro de casa, decorativo externo longe não desenha
			# pela parede (o prólogo era o ponto mais caro medido).
			deve_ativar = false
		if deve_ativar == bool(s["ativo"]):
			if not deve_ativar and no.visible:
				no.visible = false  # Config/era pode ter religado: setor manda
			continue
		s["ativo"] = deve_ativar
		if deve_ativar:
			# decor_distante a visibilidade é do nível (Config), não da base.
			if no.is_in_group("decor_distante"):
				no.visible = _nivel > 0
			else:
				no.visible = bool(s["visivel_base"])
			no.process_mode = s["processo_base"]
			if no is GPUParticles3D:
				(no as GPUParticles3D).emitting = _emitindo_base(no)
		else:
			# Captura o estado atual antes de desligar (era pode ter
			# mudado): reativar devolve exatamente o que estava.
			s["visivel_base"] = no.visible
			s["processo_base"] = no.process_mode
			no.visible = false
			no.process_mode = Node.PROCESS_MODE_DISABLED
			if no is GPUParticles3D:
				(no as GPUParticles3D).emitting = false


func _emitindo_base(no: Node) -> bool:
	for entrada: Dictionary in _particulas:
		if entrada["no"] == no:
			return bool(entrada["emitindo_base"])
	return true


# ---- LOD de personagem --------------------------------------------------
func _avaliar_lods(forcar: bool = false) -> void:
	if _personagens.is_empty():
		return
	var pos: Vector3 = _posicao_referencia()
	var agora: float = Time.get_ticks_msec() / 1000.0
	# Candidatos ordenados: prioridade, depois proximidade.
	_candidatos_lod.clear()
	for entrada: Dictionary in _personagens:
		if not is_instance_valid(entrada["raiz"]):
			continue
		var raiz_p := entrada["raiz"] as Node3D
		if raiz_p == null:
			continue
		entrada["dist"] = pos.distance_to(raiz_p.global_position)
		_candidatos_lod.append(entrada)
	_candidatos_lod.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a["prioridade"])
		var pb: int = int(b["prioridade"])
		if pa != pb:
			return pa > pb
		return float(a["dist"]) < float(b["dist"]))
	var perto_usados: int = 0
	var medio_usados: int = 0
	for entrada: Dictionary in _candidatos_lod:
		var dist: float = float(entrada["dist"])
		var atual: String = String(entrada["lod"])
		# Histerese: quem já está num LOD segura ele 1,5m além do corte.
		var folga_perto: float = 1.5 if atual == "perto" else 0.0
		var folga_medio: float = 2.5 if atual == "medio" or atual == "perto" else 0.0
		var desejado: String = "longe"
		# Protagonista (prioridade >= 100) está sempre na tela: perto
		# sempre que o nível tem orçamento, mesmo em plano aberto do
		# prólogo (câmera longe dele, mas ele é o foco).
		var protagonista: bool = int(entrada["prioridade"]) >= 100
		if (protagonista or dist <= DIST_LOD_PERTO[_nivel] + folga_perto) \
				and perto_usados < TETO_LOD_PERTO[_nivel]:
			desejado = "perto"
			perto_usados += 1
			medio_usados += 1
		elif (protagonista or dist <= DIST_LOD_MEDIO + folga_medio) \
				and medio_usados < TETO_LOD_MEDIO[_nivel]:
			desejado = "medio"
			medio_usados += 1
		if desejado == atual:
			continue
		# Intervalo mínimo entre trocas (remontar tem custo); primeira
		# decisão e troca forçada por nível passam direto.
		if not forcar and atual != "" and agora - float(entrada["ultima_troca"]) < 1.0:
			continue
		entrada["lod"] = desejado
		entrada["ultima_troca"] = agora
		var trocar: Callable = entrada["trocar"]
		if trocar.is_valid():
			trocar.call(desejado)
		lod_personagem_mudou.emit(entrada["raiz"] as Node3D, desejado)


func _process(delta: float) -> void:
	if not _iniciado:
		return
	_tempo_setor += delta
	if _tempo_setor >= INTERVALO_SETOR:
		_tempo_setor = 0.0
		atualizar_agora()
	_tempo_lod += delta
	if _tempo_lod >= INTERVALO_LOD:
		_tempo_lod = 0.0
		_avaliar_lods()
	_tempo_debug += delta
	if _tempo_debug >= 0.5:
		_tempo_debug = 0.0
		_atualizar_debug()
