extends CharacterBody3D
## Marley — movimento terceira pessoa + física corrigida + escalada (climb).
## Analógico esquerdo (touch) ou WASD; correr após segurar a direção por
## 1,25s, SEM sistema de fôlego. Andar 1,45 m/s, correr 3,15 m/s. Ferido
## manca e anda mais devagar; carregando a porta também reduz o ritmo.
## Frente do personagem = +Z. Origem do corpo = pés (cápsula r=0,34 h=1,9).
##
## Física: move_and_slide subdividido (sem tunneling correndo/caindo),
## deslize em parede/canto sem prender, floor snap, step-up automático só
## até ~0,36m (degrau/meio-fio/rampa baixa) com teto livre verificado —
## nunca sobe de móvel pra dentro do teto. Obstáculo maior vira escalada
## via detectar_escalada()/iniciar_escalada() (o gameplay mostra o
## "Interagir" quando possivel=true e chama iniciar_escalada() no toque).
## Teto baixo que cabe agachado: agacha sozinho (agachado_forcado).
##
## Som de movimento é do player (pool próprio, sem cortar um passo no
## outro): pisada a cada passada real percorrida, timbre pela
## superfície sob o pé (rótulo do colisor), e escalada com mão/pé/
## roupa+mochila/respiração/pouso sincronizados às fases do root
## motion. ATENÇÃO integração: se o gameplay também tocar passo/
## escalada/pouso (handlers antigos), o som dobra — remover os de lá
## ou pôr sons_proprios=false aqui.

const Audio := preload("res://scripts/audio_sintetico.gd")

signal escalada_iniciada(tipo: String)
signal escalada_terminada(tipo: String)
## "maos", "pe", "roupa", "respiracao", "pouso" nas fases da subida.
signal escalada_evento(nome: String)
signal pousou(forca: float)  # queda aterrissada (m/s), pro áudio/pose
## Pisada plantada: superfície, velocidade (m/s) e lado (0 esq, 1 dir).
signal passo_dado(superficie: String, velocidade: float, lado: int)
signal estado_mudou(de: int, para: int)  # EstadoMovimento

## Máquina de estados de movimento (explícita, somente leitura via
## estado_atual/estado_movimento()). Prioridade de resolução:
## ESCALAR > CUTSCENE > INTERAGIR > AGACHADO > MANCAR > CORRER >
## ANDAR > PARADO. É a mesma prioridade da camada de animação:
## ação (escalar/interagir) > locomoção > idle.
enum EstadoMovimento { PARADO, ANDAR, CORRER, AGACHADO, MANCAR, ESCALAR, INTERAGIR, CUTSCENE }
const NOMES_ESTADO: Array[String] = ["parado", "andar", "correr", "agachado",
	"mancar", "escalar", "interagir", "cutscene"]

const VELOCIDADE_ANDAR: float = 1.45
const VELOCIDADE_CORRER: float = 3.15
const TEMPO_PARA_CORRER: float = 1.25  # segurar a direção por 1,25s ativa a corrida

# Zona morta do analógico (Frente AN, medido): sem ela, dedo pousado
# a ~8px do centro (0,114 no vetor do HUD) já andava a 0,115 m/s e
# virava o corpo — drift. Com 0,14 (~10px) e reescala linear até 1,
# micro-empurrão vira micro-passo (0,20 bruto -> ~0,07 m/s) e o
# empurrão cheio continua exatamente 1 (vmax/parada intactos). Os
# limiares da corrida foram convertidos pra escala reescalada, então
# em pixels do dedo nada muda: conta a partir de 0,72 bruto, mantém
# acima de 0,45, zera abaixo de 0,35 (histerese original).
const ZONA_MORTA_ANALOGICO: float = 0.14
const LIMIAR_CORRER_CONTA: float = (0.72 - ZONA_MORTA_ANALOGICO) / (1.0 - ZONA_MORTA_ANALOGICO)
const LIMIAR_CORRER_MANTEM: float = (0.45 - ZONA_MORTA_ANALOGICO) / (1.0 - ZONA_MORTA_ANALOGICO)
const LIMIAR_CORRER_ZERA: float = (0.35 - ZONA_MORTA_ANALOGICO) / (1.0 - ZONA_MORTA_ANALOGICO)

# Multiplicadores de sistemas (Frente AN): sintomas/carga/necessidades
# da Frente AF entram por definir_multiplicadores_sistemas(). Padrão
# 1/1/0 = comportamento medido idêntico. Transição suavizada por
# amortecimento exponencial (independe do FPS): velocidade tau~0,42s,
# mira tau~0,5s, tremor tau~0,62s — sintoma chega como peso, não tranco.
const MULT_VELOCIDADE_MIN: float = 0.35
const MULT_VELOCIDADE_MAX: float = 1.25
const MULT_MIRA_MIN: float = 0.3

const ALTURA_DEGRAU_MAX: float = 0.36  # step-up automático até aqui
# 1,22 (não 1,28): a viga da rota tem o fundo a 1,275m — com 1,28 a
# cápsula agachada cunhava embaixo dela (normal pra baixo, zero
# progresso, medido na rota a pé Frente X). 1,22 deixa ~5cm de folga.
const ALTURA_AGACHADO: float = 1.22
const VELOCIDADE_QUEDA_MAX: float = 14.0
const DESLOCAMENTO_MAX_SUBSTEP: float = 0.055  # m por substep de física

# Faixas de escalada por altura do topo acima dos pés.
const ESCALADA_PEQUENO_MAX: float = 0.65
const ESCALADA_MEDIO_MAX: float = 1.15
const ESCALADA_GRANDE_MAX: float = 1.78
# Durações com peso: vault rápido mas legível, grande com esforço.
# (Antes 0,55/0,95/1,45 com pico de root motion de 8,2 m/s no vault —
# medido no harness; agora o pico fica ~2 m/s, ver _montar_chaves.)
const DURACAO_ESCALADA: Dictionary = {"pequeno": 0.78, "medio": 1.2, "grande": 1.8}
# Quando cada som/pose acontece na subida (fração da duração),
# alinhado aos quadros-chave de personagem._pose_escalada.
const VOLUME_EVENTO_ESCALADA: Dictionary = {"maos": -13.0, "pe": -12.0,
	"roupa": -17.0, "respiracao": -15.0, "pouso": -9.0}
const EVENTOS_ESCALADA: Dictionary = {
	"pequeno": {"maos": 0.26, "roupa": 0.42, "pe": 0.54, "respiracao": 0.8, "pouso": 0.9},
	"medio": {"maos": 0.26, "pe": 0.48, "roupa": 0.62, "respiracao": 0.82, "pouso": 0.9},
	"grande": {"maos": 0.24, "pe": 0.46, "roupa": 0.6, "respiracao": 0.78, "pouso": 0.9},
}

var direcao_analogico: Vector2 = Vector2.ZERO  # preenchido pelo HUD touch
var controle_ativo: bool = true
var ferido: bool = true
var carregando_porta: bool = false
var personagem: Node3D  # scripts/personagem.gd (animação procedural)
var escalando: bool = false  # somente leitura (root motion em andamento)
var agachado_forcado: bool = false  # somente leitura (teto baixo)
var correndo: bool = false  # somente leitura
var sons_proprios: bool = true  # pool interno de passo/escalada/pouso
var volume_sons_db: float = 0.0  # ajuste fino sobre os volumes daqui
var superficie_atual: String = "concreto"  # somente leitura (sob o pé)
var interagindo: bool = false  # gameplay liga durante interação (estado INTERAGIR)
var estado_atual: int = EstadoMovimento.PARADO  # somente leitura
# Multiplicadores de sistemas vigentes (suavizados, somente leitura;
# a câmera lê tremor_atual, o tiro lê dispersao_mira_rad()).
var mult_velocidade_atual: float = 1.0
var mult_mira_atual: float = 1.0
var tremor_atual: float = 0.0
var _mult_velocidade_alvo: float = 1.0
var _mult_mira_alvo: float = 1.0
var _tremor_alvo: float = 0.0

var _tempo_segurando: float = 0.0
var _gravidade: float = 9.8
var _estava_no_chao: bool = false
var _velocidade_queda: float = 0.0
var _y_anterior: float = 0.0
var _suave_y: float = 0.0  # suavização visual de degrau (personagem.position.y)

# Cápsula (filho CollisionShape3D é adicionado pelo gameplay DEPOIS do
# _ready, então a busca é preguiçosa e a forma é duplicada uma vez).
var _colisao: CollisionShape3D
var _altura_em_pe: float = 1.9
var _altura_atual: float = 0.0
var _raio: float = 0.34
var _formas_query: Dictionary = {}  # altura -> CapsuleShape3D encolhida
var _nos_definimos_agachado: bool = false

# Estado da escalada.
var _esc_tipo: String = ""
var _esc_tempo: float = 0.0
var _esc_duracao: float = 1.0
var _esc_altura: float = 0.0
var _esc_superficie: String = "concreto"
var _esc_chaves: Array = []  # [[t01, Vector3, easing], ...] root motion
var _esc_tempos_canonicos: Array = []  # fases da pose/eventos
var _esc_destino: Vector3 = Vector3.ZERO
var _esc_yaw_alvo: float = 0.0
var _esc_eventos: Dictionary = {}

# Som de movimento: pool pra passo não cortar pouso/roupa e vice-versa.
var _pool_sons: Array[AudioStreamPlayer] = []
var _pool_i: int = 0
var _variacao_som: int = 0
# Poeira de pouso (Frente V): rajada do pool da otimizacao
# (criar_efeito "poeira" one-shot, já no orçamento de partículas),
# achado preguiçosamente como irmão "Otimizacao" — sem ele, sem
# poeira e sem erro (harness/menu). _pool_poeira é o Pool dela.
var _pool_poeira: RefCounted
var _otim_poeira: Node
# Pré-aquecimento espalhado: fila drenada 1-2 sons/frame em _process
# (atrás do fade), em vez dos 23 de uma vez num call_deferred
# (~136ms de hitch). Se o jogador andar/escalar antes de a fila
# acabar, nenhum som falta: o Audio sintetiza sob demanda e cacheia
# (paga-se um hitch único daquele som, nunca silêncio) — e a ordem
# da fila põe piso/concreto/escalada comum nos primeiros frames.
var _fila_preaquecimento: Array = []
var _fila_i: int = 0
# Pisada por distância real percorrida (mesma passada da animação em
# personagem.gd: 0,72m andando -> 1,18m correndo), lado alternado e,
# ferido, passada curta do lado machucado (mancar audível).
var _distancia_passo: float = 0.0
var _lado_passo: int = 0
var _contato_idx: int = -1000000  # último contato de pé (fase_marcha)
var _pos_passo_anterior: Vector3 = Vector3.INF
var _cache_superficie: Dictionary = {}  # instance_id -> [superfície, WeakRef]
# Superfície sob o pé não precisa de raycast+classificação a 60Hz:
# reavalia a cada 120ms, 12cm andados ou no frame do pouso.
var _superficie_ms: int = -1000
var _superficie_pos: Vector3 = Vector3.INF
var _quadro_fisica: int = 0  # contador p/ espaçar sondas caras
var _cache_levantar_ms: int = -1000
# Cache do personagem: has_method e set() de bool só quando muda.
var _personagem_conhecido: Node3D
var _tem_definir_escalada: bool = false
var _ultimo_mancando: int = -1
var _ultimo_carregando: int = -1
# Cache curto do teto baixo (3 shape queries/frame andando era caro).
var _cache_teto_ms: int = -1000
var _cache_teto_pos: Vector3 = Vector3.INF
var _cache_teto_dir: Vector3 = Vector3.ZERO
var _cache_teto_resultado: bool = false

# Cache curto da detecção (gameplay pode chamar todo frame pro prompt).
var _vel_visual: float = 0.0  # velocidade_visual com blend (sem corte seco)
var _vel_local_visual: Vector2 = Vector2.ZERO  # x lateral, y frente
var _yaw_vel: float = 0.0  # velocidade angular com inércia (rad/s)
var _yaw_anterior: float = 0.0
var _vel_xz_ant: float = 0.0  # parada brusca encostado = apoia a mão
var _apoio_cd: float = 0.0
var _embalo: float = 0.0  # rampa de aceleração (peso na arrancada)
var _terreno_suave: Vector2 = Vector2.ZERO
var _cansaco_visual: float = 0.0  # 349: corrida sustentada cansa o corpo
var _taxa_curva_suave: float = 0.0  # 350: yaw sem tremor p/ animacao
# Params de query reutilizados: shape/ray query alocava objeto + array
# de exclusão a cada chamada (várias por frame de física).
var _params_forma: PhysicsShapeQueryParameters3D
var _params_raio: PhysicsRayQueryParameters3D
var _cache_escalada: Dictionary = {}
var _cache_ms: int = -1000
var _cache_pos: Vector3 = Vector3.INF
var _cache_yaw: float = 0.0


func _ready() -> void:
	_gravidade = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	floor_snap_length = 0.4  # desce escada/rampa colado, sem flutuar
	safe_margin = 0.015  # encosta sem tremer, afundar ou flutuar
	floor_max_angle = deg_to_rad(52.0)  # rampa até ~52° é chão; mais = parede
	floor_block_on_wall = true  # não "escala" parede deslizando
	floor_stop_on_slope = true  # parado em rampa não escorrega
	wall_min_slide_angle = deg_to_rad(10.0)
	max_slides = 6  # canto com duas paredes resolve sem prender
	_y_anterior = global_position.y
	for i: int in 6:
		var tocador := AudioStreamPlayer.new()
		tocador.name = "SomMovimento%d" % i
		add_child(tocador)
		_pool_sons.append(tocador)
	# Pré-sintetiza o comum espalhado pelos primeiros frames (atrás
	# do fade), pra primeira pisada não engasgar sintetizando.
	_montar_fila_preaquecimento()
	set_process(not _fila_preaquecimento.is_empty())


## Fila por probabilidade de uso imediato. Inclui as variações que
## o prewarm antigo não cobria e que o ciclo de _variacao_som pede
## em jogo (passo var 2, escalada var 1): antes elas sintetizavam
## no meio do gameplay, com hitch. Total 38 sons, 1-2 por frame.
func _montar_fila_preaquecimento() -> void:
	_fila_preaquecimento.clear()
	_fila_i = 0
	# Primeiros passos: casa (piso) e rua/escombros (concreto).
	for sup: String in ["piso", "concreto"]:
		for var_n: int in 3:
			_fila_preaquecimento.append(["passo", sup, var_n])
	# Escalada comum e pouso de queda.
	for evento: String in ["maos", "pe", "roupa", "respiracao", "pouso"]:
		_fila_preaquecimento.append(["esc", "medio", evento, "concreto", 0])
	_fila_preaquecimento.append(["esc", "grande", "pouso", "concreto", 0])
	_fila_preaquecimento.append(["esc", "grande", "respiracao", "concreto", 0])
	# Demais superfícies de passo, variações 0/1.
	for sup: String in Audio.SUPERFICIES:
		if sup == "piso" or sup == "concreto":
			continue
		for var_n: int in 2:
			_fila_preaquecimento.append(["passo", sup, var_n])
	# Variação 1 da escalada (ciclo %2 em _som_evento_escalada/pouso).
	for evento: String in ["maos", "pe", "roupa", "respiracao", "pouso"]:
		_fila_preaquecimento.append(["esc", "medio", evento, "concreto", 1])
	_fila_preaquecimento.append(["esc", "grande", "pouso", "concreto", 1])
	_fila_preaquecimento.append(["esc", "grande", "respiracao", "concreto", 1])
	# Cauda: variação 2 das superfícies raras (só da 3ª pisada nelas
	# em diante; se o fade acabar antes, é o que pode esperar).
	for sup: String in Audio.SUPERFICIES:
		if sup == "piso" or sup == "concreto":
			continue
		_fila_preaquecimento.append(["passo", sup, 2])


func _process(_delta: float) -> void:
	# 1 som sempre; o 2º só se o 1º foi barato (<2,5ms). Um som
	# isolado pode custar vários ms de síntese e não dá pra fatiar
	# sem mexer no audio_sintetico — o teto por frame é o custo do
	# som mais caro da fila, não a soma de todos. Item já sintetizado
	# sob demanda (jogador andou antes) vira acerto de cache ~0ms.
	var inicio: int = Time.get_ticks_usec()
	_sintetizar_da_fila()
	if _fila_i < _fila_preaquecimento.size() \
			and Time.get_ticks_usec() - inicio < 2500:
		_sintetizar_da_fila()
	if _fila_i >= _fila_preaquecimento.size():
		_fila_preaquecimento.clear()
		_fila_i = 0
		set_process(false)


func _sintetizar_da_fila() -> void:
	if _fila_i >= _fila_preaquecimento.size():
		return
	var item: Array = _fila_preaquecimento[_fila_i]
	_fila_i += 1
	if item[0] == "passo":
		Audio.passo_superficie(String(item[1]), int(item[2]))
	else:
		Audio.escalada_som(String(item[1]), String(item[2]),
			String(item[3]), int(item[4]))


# ------------------------------------------------------------------ frente
func _frente() -> Vector3:
	var f: Vector3 = global_basis.z  # frente do personagem é +Z
	f.y = 0.0
	if f.length() < 0.001:
		return Vector3(0.0, 0.0, 1.0)
	return f.normalized()


func _forma_colisao() -> CollisionShape3D:
	if _colisao != null:
		return _colisao
	for filho: Node in get_children():
		var cs := filho as CollisionShape3D
		if cs != null and cs.shape is CapsuleShape3D:
			cs.shape = cs.shape.duplicate()  # não mutar recurso compartilhado
			_colisao = cs
			var cap := cs.shape as CapsuleShape3D
			_altura_em_pe = cap.height
			_altura_atual = cap.height
			_raio = cap.radius
			return _colisao
	return null


func _forma_query(altura: float) -> CapsuleShape3D:
	# Cápsula de consulta levemente encolhida: encostar não conta como bater.
	var chave: float = snappedf(altura, 0.01)
	if not _formas_query.has(chave):
		var cap := CapsuleShape3D.new()
		cap.radius = maxf(_raio - 0.02, 0.1)
		# Altura também encolhe 4cm: sem isto o +0,03 de folga dos
		# pés em _capsula_livre levantava o topo da sonda agachada
		# pra dentro do fundo da viga (1,275m) e o agachamento
		# ligava/desligava na boca dela (medido, Frente X).
		cap.height = maxf(altura - 0.04, cap.radius * 2.0)
		_formas_query[chave] = cap
	return _formas_query[chave]


func _query_forma() -> PhysicsShapeQueryParameters3D:
	if _params_forma == null:
		_params_forma = PhysicsShapeQueryParameters3D.new()
		_params_forma.exclude = [get_rid()]
	_params_forma.collision_mask = collision_mask
	return _params_forma


func _query_raio(de: Vector3, ate: Vector3) -> PhysicsRayQueryParameters3D:
	if _params_raio == null:
		_params_raio = PhysicsRayQueryParameters3D.new()
		_params_raio.exclude = [get_rid()]
	_params_raio.from = de
	_params_raio.to = ate
	_params_raio.collision_mask = collision_mask
	_params_raio.collide_with_bodies = true
	_params_raio.collide_with_areas = false
	return _params_raio


## Nome do estado atual ("parado", "andar", ...), pra HUD/debug/teste.
func estado_movimento() -> String:
	return NOMES_ESTADO[estado_atual]


## Multiplicadores de sistemas (Frente AN) — sintomas de contaminação,
## carga da mochila e necessidades (Frente AF:
## estado_jogador.multiplicadores()). Chamar quando mudarem (ou 1x por
## frame: é só guardar três floats, sem alocação); a transição até o
## alvo é suavizada aqui dentro, sem tranco.
##   velocidade: escala vmax (andar/correr) e a aceleração de
##     arrancada/virada. NÃO muda o tempo de ativação do correr
##     (1,25s) nem a frenagem ao soltar (parada continua firme).
##   mira: 1 = firme. Não há tiro no player (é gameplay/_jog.atirar):
##     quem atira aplica dispersao_mira_rad(base) no desvio do tiro.
##   tremor: 0..1, visual contido na câmera (camera_rig lê
##     tremor_atual; amplitude máxima ~0,18°, nunca enjoativo).
## Padrão 1/1/0 = números medidos de sempre. ATENÇÃO dupla cobrança:
## multiplicadores()["velocidade"] já inclui o ferimento
## (saude.velocidade_mult) e `ferido` aqui já cobra 0,72 + trava a
## corrida — integração escolhe um dos dois (ver docs/controle.md).
func definir_multiplicadores_sistemas(velocidade: float = 1.0,
		mira: float = 1.0, tremor: float = 0.0) -> void:
	_mult_velocidade_alvo = clampf(velocidade, MULT_VELOCIDADE_MIN,
		MULT_VELOCIDADE_MAX) if not is_nan(velocidade) else 1.0
	_mult_mira_alvo = clampf(mira, MULT_MIRA_MIN, 1.0) \
		if not is_nan(mira) else 1.0
	_tremor_alvo = clampf(tremor, 0.0, 1.0) if not is_nan(tremor) else 0.0


## Dispersão angular do tiro já cobrando mira (e um resto do tremor:
## mão tremendo desvia além da precisão): base intacta com mira=1 e
## tremor=0; mira=0,75 -> ~1,33x a base. Quem atira sorteia o desvio
## dentro deste raio (gameplay, no _golpear/atirar).
func dispersao_mira_rad(base_rad: float) -> float:
	return base_rad * (1.0 / maxf(mult_mira_atual, MULT_MIRA_MIN)) \
		* (1.0 + tremor_atual * 0.35)


## Amortecimento exponencial dos multiplicadores: mesmo tempo de
## transição a qualquer FPS, sem alocação. Epsilon fecha exato no
## alvo (padrão volta a ser 1/1/0 de verdade, não 0,9997).
func _suavizar_multiplicadores(delta: float) -> void:
	if mult_velocidade_atual == _mult_velocidade_alvo \
			and mult_mira_atual == _mult_mira_alvo \
			and tremor_atual == _tremor_alvo:
		return
	mult_velocidade_atual = _amortecer(mult_velocidade_atual,
		_mult_velocidade_alvo, delta, 2.4, 0.001)
	mult_mira_atual = _amortecer(mult_mira_atual, _mult_mira_alvo,
		delta, 2.0, 0.001)
	# Epsilon maior no tremor: abaixo de 0,01 a amplitude na câmera é
	# ~0,002° (invisível) e fechar exato em zero desliga o efeito.
	tremor_atual = _amortecer(tremor_atual, _tremor_alvo, delta, 1.6, 0.01)


static func _amortecer(atual: float, alvo: float, delta: float,
		taxa: float, epsilon: float) -> float:
	var novo: float = lerpf(atual, alvo, 1.0 - exp(-delta * taxa))
	return alvo if absf(novo - alvo) < epsilon else novo


## Resolve o estado pela prioridade ação > locomoção > idle e emite
## estado_mudou só na transição. Não decide física: lê os flags que
## o movimento já produziu neste frame.
func _atualizar_estado(velocidade_real: float) -> void:
	var novo: int
	if escalando:
		novo = EstadoMovimento.ESCALAR
	elif not controle_ativo:
		novo = EstadoMovimento.CUTSCENE
	elif interagindo:
		novo = EstadoMovimento.INTERAGIR
	elif agachado_forcado:
		novo = EstadoMovimento.AGACHADO
	elif velocidade_real < 0.12:
		novo = EstadoMovimento.PARADO
	elif ferido:
		novo = EstadoMovimento.MANCAR
	elif correndo:
		novo = EstadoMovimento.CORRER
	else:
		novo = EstadoMovimento.ANDAR
	if novo != estado_atual:
		var de: int = estado_atual
		estado_atual = novo
		estado_mudou.emit(de, novo)


## A cápsula (em pé ou agachada) cabe com os pés em `pes` sem bater em nada?
func _capsula_livre(pes: Vector3, altura: float) -> bool:
	var params: PhysicsShapeQueryParameters3D = _query_forma()
	params.shape = _forma_query(altura)
	# +0,03: pés exatamente sobre a superfície não é colisão.
	params.transform = Transform3D(Basis.IDENTITY, pes + Vector3.UP * (altura * 0.5 + 0.03))
	return get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


# ------------------------------------------------------------------ som
func _tocar_som(stream: AudioStreamWAV, volume_db: float, pitch: float = 1.0) -> void:
	if not sons_proprios or stream == null or _pool_sons.is_empty():
		return
	# Prefere tocador livre; se todos ocupados, rouba o próximo da fila
	# (o mais antigo tende a ser o da vez).
	var escolhido: AudioStreamPlayer = null
	for i: int in _pool_sons.size():
		var candidato: AudioStreamPlayer = _pool_sons[(_pool_i + i) % _pool_sons.size()]
		if not candidato.playing:
			escolhido = candidato
			_pool_i = (_pool_i + i + 1) % _pool_sons.size()
			break
	if escolhido == null:
		escolhido = _pool_sons[_pool_i]
		_pool_i = (_pool_i + 1) % _pool_sons.size()
	escolhido.stream = stream
	escolhido.volume_db = volume_db + volume_sons_db
	escolhido.pitch_scale = pitch
	escolhido.play()


## Superfície acústica de um colisor pelo meta "superficie" (se o
## mundo um dia gravar), senão pelo meta "rotulo"/nome — o construtor
## já grava o nome original em "rotulo" (MuroFrente, Entulho,
## PisoCasa...), então classificar por palavra-chave cobre o mapa
## atual sem tocar em mundo.gd/construtor.gd. Cache por instância.
func _superficie_do_colisor(colisor: Object) -> String:
	if colisor == null:
		return "concreto"
	var id: int = colisor.get_instance_id()
	if _cache_superficie.has(id):
		# instance_id é reciclado quando o colisor é liberado: sem
		# conferir a identidade, um objeto novo herdaria a superfície
		# do morto. WeakRef valida sem segurar o nó vivo.
		var entrada: Array = _cache_superficie[id]
		if (entrada[1] as WeakRef).get_ref() == colisor:
			return String(entrada[0])
	var rotulo: String = ""
	var no: Node = colisor as Node
	while no != null and rotulo == "":
		if no.has_meta("superficie"):
			rotulo = String(no.get_meta("superficie"))
		elif no.has_meta("rotulo"):
			rotulo = String(no.get_meta("rotulo"))
		elif no.name != "" and not String(no.name).begins_with("@"):
			rotulo = String(no.name)
		no = no.get_parent()
	var r: String = rotulo.to_lower()
	var superficie: String = "concreto"
	if r in Audio.SUPERFICIES:
		superficie = r
	# Vidro/água/areia antes dos genéricos: "CacosVidro" não é entulho,
	# "AguaVala"/"PocaDegelo" não é concreto e areia não é terra batida
	# (a síntese das três existe desde a Frente T; o mundo também grava
	# meta "superficie" nas lajes de caco/areia e nos leitos, que cai
	# no ramo exato acima — palavra-chave é a rede de segurança).
	elif "vidro" in r:
		superficie = "vidro"
	elif "agua" in r or "poca" in r:
		superficie = "agua"
	elif "areia" in r or "praia" in r:
		superficie = "areia"
	elif "entulho" in r or "escombro" in r or "pedra" in r or "caco" in r \
			or "telha" in r or "laje" in r or "pedaco" in r:
		superficie = "entulho"
	elif "asfalto" in r or "rua" in r or "ciclovia" in r or "lombada" in r \
			or "faixa" in r or "rachadura" in r or "mancha" in r:
		superficie = "asfalto"
	elif "tapete" in r:
		superficie = "tapete"
	elif "ceramica" in r or "azulejo" in r:
		superficie = "ceramica"
	elif "piso" in r or "soleira" in r:
		superficie = "piso"
	elif "grama" in r or "mato" in r or "arbusto" in r or "canteiro" in r \
			or "planta" in r or "folha" in r or "copa" in r:
		superficie = "vegetacao"
	elif "terra" in r or "talude" in r or "aterro" in r or "chao" in r \
			or "fundo" in r or "vala" in r or "lote" in r:
		superficie = "terra"
	elif "carro" in r or "cacamba" in r or "freezer" in r or "balcao" in r \
			or "metal" in r or "enrolar" in r or "tampa" in r \
			or "grade" in r or "geladeira" in r or "fogao" in r \
			or "carrinho" in r or "alambrado" in r or "portao" in r:
		superficie = "metal"
	elif "mesa" in r or "banco" in r or "porta" in r and "enrolar" not in r \
			or "madeira" in r or "tronco" in r or "cadeira" in r \
			or "armario" in r or "guarda" in r or "cama" in r or "sofa" in r:
		superficie = "madeira"
	if _cache_superficie.size() > 256:
		_cache_superficie.clear()
	_cache_superficie[id] = [superficie, weakref(colisor)]
	return superficie


## Superfície sob o pé agora: colisão de chão do último move_and_slide
## ou, se o snap assentou sem colisão registrada, raio curto pra baixo.
func _superficie_sob_pe() -> String:
	for i: int in get_slide_collision_count():
		var colisao: KinematicCollision3D = get_slide_collision(i)
		if colisao.get_normal().y > 0.5:
			return _superficie_do_colisor(colisao.get_collider())
	var de: Vector3 = global_position + Vector3.UP * 0.25
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(
		_query_raio(de, de + Vector3.DOWN * 0.85))
	if not hit.is_empty():
		return _superficie_do_colisor(hit.get("collider"))
	return superficie_atual


# ---------------------------------------------------------------- escalada
## Detecta obstáculo escalável à frente. Retorna sempre o mesmo formato:
## {possivel, tipo: "pequeno|medio|grande", altura, topo, destino,
##  profundidade, superficie, sobre_topo}. Chamar a cada ~0,1s (ou
##  todo frame: há cache de 90ms).
func detectar_escalada() -> Dictionary:
	var agora: int = Time.get_ticks_msec()
	if agora - _cache_ms < 90 and global_position.distance_to(_cache_pos) < 0.03 \
			and absf(angle_difference(rotation.y, _cache_yaw)) < 0.03 \
			and not _cache_escalada.is_empty():
		# Cópia: quem chama pode guardar/mexer no dict sem envenenar
		# o cache (o custo é ~µs, os raios evitados são o ganho).
		return _cache_escalada.duplicate()
	var resultado: Dictionary = _detectar_escalada()
	_cache_escalada = resultado
	_cache_ms = agora
	_cache_pos = global_position
	_cache_yaw = rotation.y
	return resultado.duplicate()


func _detectar_escalada() -> Dictionary:
	var vazio: Dictionary = {"possivel": false, "tipo": "", "altura": 0.0,
		"topo": Vector3.ZERO, "destino": Vector3.ZERO, "profundidade": 0.0,
		"superficie": "concreto", "sobre_topo": true}
	if escalando or carregando_porta or agachado_forcado or not is_on_floor():
		return vazio
	_forma_colisao()
	var frente: Vector3 = _frente()
	var pes: Vector3 = global_position
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# 1) Face do obstáculo: raios horizontais em várias alturas. Raios
	#    altos primeiro (parede atrás de meio-fio não é confundida); o
	#    raio baixo só entra se nada mais alto bater (obstáculo pequeno).
	var face_dist: float = INF
	var face_colisor: Object = null
	for altura_raio: float in [0.55, 0.9, 1.25, 1.6, 0.45, 0.32]:
		var de: Vector3 = pes + Vector3.UP * altura_raio
		var query := PhysicsRayQueryParameters3D.create(de, de + frente * 0.95)
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit["normal"]
		if normal.y > 0.55 or normal.dot(frente) > -0.45:
			continue  # rampa/chão ou face de lado: não é obstáculo de frente
		var dist: float = de.distance_to(hit["position"])
		if altura_raio > 0.4:
			if dist < face_dist:
				face_dist = dist
				face_colisor = hit.get("collider")
		elif face_dist == INF:
			face_dist = dist
			face_colisor = hit.get("collider")
	if face_dist == INF:
		return vazio

	# 2) Topo e profundidade: raios pra baixo além da face, até a
	#    superfície cair (borda de trás) ou acabar o alcance.
	var topo_y: float = -INF
	var profundidade: float = 0.0
	var chao_alem_y: float = -INF
	var d: float = 0.06
	while d <= 1.45:
		var ponto: Vector3 = pes + frente * (face_dist + d)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(ponto.x, pes.y + 2.3, ponto.z),
			Vector3(ponto.x, pes.y - 1.6, ponto.z))
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(query)
		var normal_topo: Vector3 = hit.get("normal", Vector3.ZERO)
		if hit.is_empty() or normal_topo.y < 0.65:
			break  # vão ou encosta atrás do topo
		var pos_hit: Vector3 = hit["position"]
		var y: float = pos_hit.y
		if topo_y == -INF:
			topo_y = y
			profundidade = d
		elif absf(y - topo_y) < 0.18:
			profundidade = d
		else:
			chao_alem_y = y  # chão do outro lado (pra vault pequeno)
			break
		d += 0.09
	if topo_y == -INF:
		return vazio
	profundidade += 0.09  # borda real fica entre o último raio e o próximo
	var altura: float = topo_y - pes.y
	vazio["altura"] = altura
	vazio["profundidade"] = profundidade
	vazio["superficie"] = _superficie_do_colisor(face_colisor)
	var topo: Vector3 = pes + frente * (face_dist + 0.05)
	topo.y = topo_y
	vazio["topo"] = topo
	if altura <= ALTURA_DEGRAU_MAX + 0.01:
		return vazio  # degrau: step-up automático resolve, sem prompt
	var tipo: String
	if altura <= ESCALADA_PEQUENO_MAX:
		tipo = "pequeno"
	elif altura <= ESCALADA_MEDIO_MAX:
		tipo = "medio"
	elif altura <= ESCALADA_GRANDE_MAX:
		tipo = "grande"
	else:
		return vazio  # alto demais pra puxar com os braços

	# 3) Destino: em cima se houver profundidade; vault pro outro lado
	#    em topo fino (muro de 1,5m com 0,24 de topo incluso — sem
	#    vault ele era inescalável, medido). Tenta recuar se parede atrás
	#    apertar o espaço de pouso.
	var candidatos: Array[Vector3] = []
	var sobre_topo: bool = true
	if profundidade >= 0.52:
		for avanco: float in [0.42, clampf(profundidade * 0.5, 0.34, 0.58), 0.36, 0.3]:
			var c: Vector3 = pes + frente * (face_dist + avanco)
			c.y = topo_y
			candidatos.append(c)
	elif chao_alem_y > -INF and chao_alem_y >= pes.y - 0.6 \
			and topo_y - chao_alem_y <= (1.3 if tipo == "pequeno" else 2.3):
		sobre_topo = false
		for avanco: float in [profundidade + 0.44, profundidade + 0.6]:
			var c: Vector3 = pes + frente * (face_dist + avanco)
			c.y = chao_alem_y
			candidatos.append(c)
	elif profundidade >= 0.26:
		var c: Vector3 = pes + frente * (face_dist + profundidade * 0.5)
		c.y = topo_y
		candidatos.append(c)
	else:
		return vazio  # topo fino demais pra pousar e sem vault possível

	# 4) Espaço livre: em cima do obstáculo (apex) e no destino. Teto
	#    baixo sobre a mesa/muro = não escala pra dentro do teto.
	var apex: Vector3 = pes + frente * (face_dist + minf(profundidade * 0.5, 0.3))
	apex.y = topo_y
	if not _capsula_livre(apex, _altura_em_pe):
		return vazio
	for destino: Vector3 in candidatos:
		if _capsula_livre(destino, _altura_em_pe):
			return {"possivel": true, "tipo": tipo, "altura": altura,
				"topo": topo, "destino": destino, "profundidade": profundidade,
				"superficie": vazio["superficie"], "sobre_topo": sobre_topo}
	return vazio


## Começa a escalada detectada. false se não houver (ou carregando porta).
## Ferido escala, só mais devagar (duração x1,3).
func iniciar_escalada() -> bool:
	if escalando or carregando_porta:
		return false
	var det: Dictionary = _detectar_escalada()  # fresco, sem cache
	if not bool(det["possivel"]):
		return false
	var tipo: String = det["tipo"]
	_esc_tipo = tipo
	_esc_destino = det["destino"]
	_esc_altura = float(det["altura"])
	_esc_superficie = String(det.get("superficie", "concreto"))
	_esc_chaves = _montar_chaves_escalada(tipo, det)
	_esc_tempo = 0.0
	# _esc_duracao é calculada em _montar_chaves_escalada (distância
	# real das fases); ferido alonga tudo proporcionalmente.
	if ferido:
		_esc_duracao *= 1.3
	_esc_yaw_alvo = atan2(_frente().x, _frente().z)
	_esc_eventos = {}
	for nome: String in EVENTOS_ESCALADA[tipo]:
		_esc_eventos[nome] = false
	escalando = true
	velocity = Vector3.ZERO
	_tempo_segurando = 0.0  # não sai correndo ao pousar
	_distancia_passo = 0.0
	_suave_y = 0.0
	_cache_ms = -1000
	escalada_iniciada.emit(tipo)
	return true


## Root motion em fases com peso, por tipo. Chaves [t01, posição,
## easing do trecho que CHEGA nela]:
## carga (antecipação: passo pra dentro + abaixa) -> mãos plantam ->
## micro-pausa (peso firma nas mãos, quase parado) -> pé/joelho
## impulsiona -> transferência (peso passa por cima do topo) ->
## pouso (pés plantam, corpo absorve) -> assenta no destino.
## Deslocamento lateral pequeno acompanha a troca de apoio. O easing
## "fluxo" mistura linear+smoothstep: velocidade não zera em cada
## chave (sem robô para-arranca) e o pico fica ~1,2x a média do
## trecho, não 1,5-1,9x do smoothstep puro.
func _montar_chaves_escalada(tipo: String, det: Dictionary) -> Array:
	var topo: Vector3 = det["topo"]
	var destino: Vector3 = det["destino"]
	var frente: Vector3 = _frente()
	var direita: Vector3 = Vector3(frente.z, 0.0, -frente.x)
	var pos0: Vector3 = global_position
	var sobre_topo: bool = bool(det.get("sobre_topo", true))

	var carga_avanco: float = {"pequeno": 0.14, "medio": 0.09, "grande": 0.06}[tipo]
	var carga_dip: float = {"pequeno": 0.055, "medio": 0.06, "grande": 0.035}[tipo]
	var carga: Vector3 = pos0 + frente * carga_avanco + Vector3.DOWN * carga_dip

	# Mãos no topo, corpo ainda do lado de cá, peso indo pras mãos.
	var maos_recuo: float = {"pequeno": 0.2, "medio": 0.3, "grande": 0.34}[tipo]
	var maos_subida: float = {"pequeno": 0.1, "medio": 0.06, "grande": 0.15}[tipo]
	var maos: Vector3 = topo - frente * maos_recuo + direita * 0.03
	maos.y = pos0.y + maos_subida
	# Micro-pausa: firma a pegada, sobe só 1,5cm (respiro do esforço).
	var pausa: Vector3 = maos + Vector3.UP * 0.015

	# Pé/joelho impulsiona: quadril sobe em direção ao topo.
	var pe_recuo: float = {"pequeno": -0.02, "medio": 0.14, "grande": 0.18}[tipo]
	var pe_abaixo: float = {"pequeno": 0.18, "medio": 0.38, "grande": 0.55}[tipo]
	var pe: Vector3 = topo - frente * pe_recuo - direita * 0.035
	pe.y = maxf(topo.y - pe_abaixo, pos0.y + 0.08)

	# Transferência: peso já do outro lado do eixo do topo.
	var transf: Vector3
	if sobre_topo:
		transf = destino - frente * 0.16 + direita * 0.02
		transf.y = destino.y + 0.07
	else:
		transf = topo + frente * (float(det["profundidade"]) * 0.55) + direita * 0.02
		transf.y = topo.y + 0.1

	# Pouso: pés plantam um tico à frente do destino; a absorção é do
	# corpo (pose + _suave_y), a raiz não afunda no chão/topo.
	var pouso: Vector3 = destino + frente * 0.035
	pouso.y = destino.y + 0.012

	# Tempos canônicos das fases (pose/eventos pensados neles) e
	# posições na mesma ordem.
	var canonicos: Dictionary = {
		"pequeno": [0.0, 0.15, 0.28, 0.35, 0.56, 0.75, 0.9, 1.0],
		"medio": [0.0, 0.15, 0.28, 0.37, 0.56, 0.76, 0.9, 1.0],
		"grande": [0.0, 0.13, 0.26, 0.36, 0.55, 0.75, 0.9, 1.0],
	}
	_esc_tempos_canonicos = canonicos[tipo]
	var posicoes: Array = [pos0, carga, maos, pausa, pe, transf, pouso, destino]
	var easings: Array = ["suave", "carga", "fluxo", "linear", "fluxo",
		"fluxo", "queda", "suave"]
	# Duração de cada trecho pela distância real / velocidade da fase:
	# começar longe do obstáculo vira passo de aproximação andando,
	# não teleporte pras mãos (pico antigo: 6,2 m/s no vault longe).
	# Micro-pausa e assentamento têm tempo fixo (são respiro, não
	# deslocamento). Pose/eventos seguem os tempos canônicos via
	# _tempo_pose_escalada, então a sincronia não quebra.
	var fator: float = {"pequeno": 1.3, "medio": 1.15, "grande": 1.0}[tipo]
	var velocidades: Array = [0.65, 1.35, 0.0, 1.05, 1.15, 1.05, 0.0]
	var pausa_s: float = {"pequeno": 0.055, "medio": 0.085, "grande": 0.12}[tipo]
	var assenta_s: float = {"pequeno": 0.085, "medio": 0.1, "grande": 0.12}[tipo]
	var duracoes: Array[float] = []
	var total: float = 0.0
	for i: int in range(posicoes.size() - 1):
		var dur: float
		if i == 2:
			dur = pausa_s
		elif i == 6:
			dur = assenta_s
		else:
			var dist: float = (posicoes[i + 1] as Vector3).distance_to(posicoes[i])
			dur = maxf(dist / (float(velocidades[i]) * fator), 0.07)
		duracoes.append(dur)
		total += dur
	_esc_duracao = clampf(total, float(DURACAO_ESCALADA[tipo]),
		float(DURACAO_ESCALADA[tipo]) * 2.1)
	var chaves: Array = []
	var acumulado: float = 0.0
	for i: int in posicoes.size():
		if i > 0:
			acumulado += duracoes[i - 1]
		chaves.append([acumulado / total, posicoes[i], easings[i]])
	return chaves


## Converte o progresso real (tempos por distância) pro tempo
## canônico das fases, que é onde pose e eventos foram coreografados.
func _tempo_pose_escalada(t01: float) -> float:
	for i: int in range(_esc_chaves.size() - 1):
		var t0: float = _esc_chaves[i][0]
		var t1: float = _esc_chaves[i + 1][0]
		if t01 <= t1 or i == _esc_chaves.size() - 2:
			var s: float = clampf((t01 - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			return lerpf(float(_esc_tempos_canonicos[i]),
				float(_esc_tempos_canonicos[i + 1]), s)
	return 1.0


static func _easing_escalada(s: float, tipo: String) -> float:
	match tipo:
		"carga":  # smootherstep: sai do repouso sem tranco
			return s * s * s * (s * (s * 6.0 - 15.0) + 10.0)
		"fluxo":  # linear+smoothstep: mantém embalo entre fases
			return 0.6 * s + 0.4 * s * s * (3.0 - 2.0 * s)
		"queda":  # acelera pra baixo como gravidade, para no pouso
			return pow(s, 1.55)
		"linear":
			return s
		_:  # "suave" smoothstep (assentamento final)
			return s * s * (3.0 - 2.0 * s)


func _processar_escalada(delta: float) -> void:
	_esc_tempo += delta
	var t01: float = clampf(_esc_tempo / _esc_duracao, 0.0, 1.0)
	for i: int in range(_esc_chaves.size() - 1):
		var t0: float = _esc_chaves[i][0]
		var t1: float = _esc_chaves[i + 1][0]
		if t01 <= t1 or i == _esc_chaves.size() - 2:
			var s: float = clampf((t01 - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			s = _easing_escalada(s, String(_esc_chaves[i + 1][2]))
			var de: Vector3 = _esc_chaves[i][1]
			var para: Vector3 = _esc_chaves[i + 1][1]
			global_position = de.lerp(para, s)
			break
	rotation.y = lerp_angle(rotation.y, _esc_yaw_alvo, clampf(delta * 10.0, 0.0, 1.0))
	velocity = Vector3.ZERO
	var t_pose: float = _tempo_pose_escalada(t01)
	_conferir_personagem()
	if _tem_definir_escalada:
		personagem.call("definir_escalada", _esc_tipo, t_pose)
	var limiares: Dictionary = EVENTOS_ESCALADA[_esc_tipo]
	for nome: String in _esc_eventos:
		if t_pose >= float(limiares[nome]) and not bool(_esc_eventos[nome]):
			_esc_eventos[nome] = true
			_som_evento_escalada(nome)
			escalada_evento.emit(nome)
	if t01 >= 1.0:
		global_position = _esc_destino
		velocity = Vector3.ZERO
		escalando = false
		_estava_no_chao = true
		_y_anterior = global_position.y
		_pos_passo_anterior = global_position
		_cache_ms = -1000
		escalada_terminada.emit(_esc_tipo)


## Som sincronizado da fase: timbre pela superfície do obstáculo,
## volume pelo esforço (tipo/altura/ferido). Pouso também dispara a
## absorção visual (_suave_y) — corpo desce um tico e volta.
func _som_evento_escalada(nome: String) -> void:
	if nome == "pouso":
		_suave_y = clampf(_suave_y - lerpf(0.025, 0.05,
			clampf(_esc_altura / 1.6, 0.0, 1.0)), -0.45, 0.45)
	_variacao_som = (_variacao_som + 1) % 2
	var volume: float = float(VOLUME_EVENTO_ESCALADA.get(nome, -14.0))
	if _esc_tipo == "grande":
		volume += 1.5
	elif _esc_tipo == "pequeno":
		volume -= 1.5
	if ferido:
		volume += 0.5  # esforço de quem já está machucado
	var pitch: float = 0.96 if _variacao_som == 0 else 1.04
	_tocar_som(Audio.escalada_som(_esc_tipo, nome, _esc_superficie,
		_variacao_som), volume, pitch)


# ---------------------------------------------------------------- agachar
func _atualizar_agachamento(delta: float, desejo: Vector3) -> void:
	var cs: CollisionShape3D = _forma_colisao()
	if cs == null or not controle_ativo:
		return
	if agachado_forcado:
		# Levanta só com espaço em pé aqui E sem teto baixo logo à frente
		# (senão fica io-iô na borda da passagem). Sonda de 60 em 60ms:
		# levantar até 60ms depois é imperceptível e poupa uma shape
		# query por frame de física enquanto agachado.
		var agora: int = Time.get_ticks_msec()
		if agora - _cache_levantar_ms >= 60:
			_cache_levantar_ms = agora
			var dir: Vector3 = desejo.normalized() if desejo.length() > 0.1 else _frente()
			if _capsula_livre(global_position, _altura_em_pe) \
					and not _teto_baixo_a_frente(dir):
				agachado_forcado = false
	elif desejo.length() > 0.1 and _teto_baixo_a_frente(desejo.normalized()):
		agachado_forcado = true
	var alvo: float = ALTURA_AGACHADO if agachado_forcado else _altura_em_pe
	if not is_equal_approx(_altura_atual, alvo):
		_altura_atual = move_toward(_altura_atual, alvo, delta * 6.0)
		var cap := cs.shape as CapsuleShape3D
		cap.height = _altura_atual
		cs.position.y = _altura_atual * 0.5
	if personagem != null and is_instance_valid(personagem):
		if agachado_forcado and not _nos_definimos_agachado:
			personagem.set("agachado", true)
			_nos_definimos_agachado = true
		elif not agachado_forcado and _nos_definimos_agachado:
			personagem.set("agachado", false)
			_nos_definimos_agachado = false


func _teto_baixo_a_frente(dir: Vector3) -> bool:
	# À frente: em pé bate, agachado cabe = teto baixo (não parede/móvel,
	# onde agachado também bateria). Cache de 60ms/4cm: são 3 shape
	# queries e isto roda todo frame de física andando; a sonda fica
	# 0,48m à frente, então 60ms de atraso não chega no teto.
	var agora: int = Time.get_ticks_msec()
	if agora - _cache_teto_ms < 60 \
			and global_position.distance_to(_cache_teto_pos) < 0.04 \
			and dir.dot(_cache_teto_dir) > 0.98:
		return _cache_teto_resultado
	var a_frente: Vector3 = global_position + dir * 0.48
	var resultado: bool = not _capsula_livre(a_frente, _altura_em_pe) \
		and _capsula_livre(a_frente, ALTURA_AGACHADO) \
		and _capsula_livre(global_position, ALTURA_AGACHADO)
	_cache_teto_ms = agora
	_cache_teto_pos = global_position
	_cache_teto_dir = dir
	_cache_teto_resultado = resultado
	return resultado


# ------------------------------------------------------------------- degrau
func _tentar_degrau(delta: float) -> void:
	# Step-up SÓ degrau/meio-fio/rampa baixa (<=0,36m): sobe, avança e
	# desce em teste antes de aplicar; teto livre verificado no elevado.
	if not is_on_floor() or agachado_forcado:
		return
	var vel_xz := Vector3(velocity.x, 0.0, velocity.z)
	if vel_xz.length() < 0.25:
		return
	var dir: Vector3 = vel_xz.normalized()
	var col := KinematicCollision3D.new()
	var sonda: Vector3 = dir * (vel_xz.length() * delta + 0.06)
	if not test_move(global_transform, sonda, col):
		return  # caminho livre, move_and_slide resolve
	if col.get_normal().y > 0.65:
		return  # rampa/chão: deslize sobe sozinho
	# Sonda 4cm ACIMA do teto do degrau: medir a altura real do topo.
	# (Antes a sonda era exatamente ALTURA_DEGRAU_MAX e um bloco de
	# 0,40m já nascia penetrado nela — travel ~0 fingia altura 0,36
	# e o step-up subia obstáculo de escalada andando. Medido.)
	var sonda_y: float = ALTURA_DEGRAU_MAX + 0.04
	var t_elevado: Transform3D = global_transform.translated(Vector3.UP * sonda_y)
	if test_move(t_elevado, dir * 0.16, col) and col.get_normal().y < 0.65:
		return  # continua bloqueado acima (mesa/muro/parede: é escalada)
	# Mede o topo com raio vertical em três avanços e fica com o
	# MAIOR: sonda de cápsula encosta no canto e a altura aparente
	# sai menor que a real (era assim que bloco de 0,38-0,40m subia
	# em prestações, medido no harness). Raio no ponto à frente lê
	# a altura exata do topo; avanço maior alcança além da borda.
	var altura_degrau: float = -INF
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for avanco: float in [0.16, 0.3, 0.44]:
		var ponto: Vector3 = global_position + dir * avanco
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(ponto.x, global_position.y + sonda_y + 0.3, ponto.z),
			Vector3(ponto.x, global_position.y - 0.1, ponto.z))
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal_topo: Vector3 = hit["normal"]
		if normal_topo.y < 0.65:
			continue
		var pos_hit: Vector3 = hit["position"]
		altura_degrau = maxf(altura_degrau, pos_hit.y - global_position.y)
	if altura_degrau == -INF:
		return  # sem chão pisável em cima (vão/inclinado): não sobe
	# Tolerância de ~1cm: a leitura varia com o repouso da cápsula
	# (0,36m lê 0,347-0,360; 0,38m lê 0,367-0,380 e fica fora).
	if altura_degrau < 0.03 or altura_degrau > ALTURA_DEGRAU_MAX + 0.002:
		return
	# Destino final livre (teto baixo sobre o degrau não vira subida
	# pra dentro do teto; encostar no topo com 2cm de folga não conta).
	var t_destino: Transform3D = global_transform.translated(
		dir * 0.16 + Vector3.UP * (altura_degrau + 0.02))
	if test_move(t_destino, Vector3.ZERO):
		return
	# Sobe com folga e já avança um pé sobre o degrau: só levantar
	# fazia o corpo cair de volta antes de o centro passar da borda
	# no degrau máximo. O visual suaviza a subida (_suave_y).
	global_position += dir * 0.04 + Vector3.UP * (altura_degrau + 0.055)
	velocity.y = maxf(velocity.y, 0.0)
	_suave_y = clampf(_suave_y - altura_degrau, -0.45, 0.45)
	# Corpo levanta a perna na medida do degrau (não só o Y suave).
	if personagem != null and is_instance_valid(personagem) \
			and personagem.has_method("avisar_degrau"):
		personagem.call("avisar_degrau", altura_degrau)


func _despenetrar() -> void:
	# Se nasceu/teleportou dentro de geometria, sai devagar pela normal,
	# sem explodir nem tremer. Encostar (margem) não conta como dentro.
	# Shape query todo frame de física era custo fixo à toa: roda
	# quando há colisão de deslize (encostado/embutido) ou a cada 8
	# frames como rede de segurança (teleporte pra dentro de parede
	# começa a sair em <=133ms, e o move_and_slide também empurra).
	if not controle_ativo or escalando:
		return
	if get_slide_collision_count() == 0 and _quadro_fisica % 8 != 0:
		return
	var altura: float = maxf(_altura_atual, ALTURA_AGACHADO)
	var params: PhysicsShapeQueryParameters3D = _query_forma()
	params.shape = _forma_query(altura)
	params.transform = Transform3D(Basis.IDENTITY,
		global_position + Vector3.UP * (altura * 0.5 + 0.03))
	var rest: Dictionary = get_world_3d().direct_space_state.get_rest_info(params)
	if rest.is_empty():
		return
	var normal: Vector3 = rest["normal"]
	normal.y = 0.0
	if normal.length() < 0.1:
		return
	var empurrao: Vector3 = normal.normalized() * 0.02
	if not test_move(global_transform, empurrao):
		global_position += empurrao


func _mover(delta: float) -> void:
	# Substeps: nenhum passo desloca mais que ~5,5cm, então nem correndo
	# (3,15m/s) nem caindo (14m/s) atravessa parede/chão fino, mesmo se
	# o tick de física cair no aparelho.
	var n: int = clampi(ceili(velocity.length() * delta / DESLOCAMENTO_MAX_SUBSTEP), 1, 10)
	if n == 1:
		move_and_slide()
		return
	var restante: Vector3 = velocity * delta
	for i: int in n:
		velocity = restante / (delta * float(n - i))
		move_and_slide()  # projeta velocity no deslize
		restante = velocity * delta * float(n - i - 1)
	velocity *= float(n)  # volta à escala real, já projetada na parede


# ---------------------------------------------------------------- principal
## Orquestra o frame: entrada -> corrida -> desejo -> agachamento ->
## velocidade -> mover -> pós (pouso/superfície/pisada/personagem).
## Cada etapa é uma função com uma responsabilidade; ordem e números
## são os mesmos de antes da refatoração (medidos no harness).
func _physics_process(delta: float) -> void:
	_quadro_fisica += 1
	_suavizar_multiplicadores(delta)
	if escalando:
		_processar_escalada(delta)
		_atualizar_estado(0.0)
		_atualizar_personagem(0.0, delta)
		return
	var entrada: Vector2 = _ler_entrada(delta)
	var desejo: Vector3 = _direcao_desejada(entrada)
	_atualizar_agachamento(delta, desejo)
	_integrar_velocidade(delta, entrada, desejo)
	_virar_para(desejo, delta)
	_despenetrar()
	_tentar_degrau(delta)
	_mover(delta)
	_projetar_parede()
	_pos_movimento(delta)


## Entrada do frame + regra de corrida (segurar 1,25s, sem fôlego).
func _ler_entrada(delta: float) -> Vector2:
	var entrada: Vector2 = direcao_analogico
	if entrada.length() < ZONA_MORTA_ANALOGICO:
		# Dentro da zona morta o analógico é zero de verdade (sem
		# drift); teclado assume se estiver apertado.
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	else:
		# Reescala [zona_morta..1] -> [0..1]: logo fora da zona morta
		# o passo é micro, no fim do curso é cheio (sem salto).
		var mag: float = entrada.length()
		entrada *= clampf((mag - ZONA_MORTA_ANALOGICO)
			/ (1.0 - ZONA_MORTA_ANALOGICO), 0.0, 1.0) / mag
	if not controle_ativo:
		entrada = Vector2.ZERO
	correndo = Input.is_key_pressed(KEY_SHIFT) and controle_ativo
	# Correr segurando: conta com analógico bem empurrado, mantém com
	# folga (histerese) e só zera soltando de verdade — aliviar o
	# polegar um instante não derruba a corrida nem reinicia a conta.
	# Limiares na escala reescalada = mesmos pixels de antes. O
	# multiplicador de velocidade NÃO entra aqui: sintoma/carga não
	# atrasam nem adiantam a ativação dos 1,25s.
	if entrada.length() > LIMIAR_CORRER_CONTA:
		_tempo_segurando += delta
	elif entrada.length() < LIMIAR_CORRER_ZERA:
		_tempo_segurando = 0.0
	if _tempo_segurando >= TEMPO_PARA_CORRER \
			and entrada.length() > LIMIAR_CORRER_MANTEM:
		correndo = true
	if ferido or carregando_porta or agachado_forcado:
		correndo = false
	return entrada


## Direção desejada relativa à câmera (sem zoom, atrás das costas).
## Sem entrada não busca câmera: desejo é zero de qualquer forma.
func _direcao_desejada(entrada: Vector2) -> Vector3:
	# Direção relativa à câmera (sem zoom, câmera sempre atrás das costas).
	var desejo: Vector3 = Vector3.ZERO
	if entrada.length() < 0.01:
		return desejo
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var frente: Vector3 = -cam.global_basis.z
		frente.y = 0.0
		frente = frente.normalized()
		var direita: Vector3 = cam.global_basis.x
		direita.y = 0.0
		direita = direita.normalized()
		desejo = direita * entrada.x + frente * -entrada.y
		if desejo.length() > 1.0:
			desejo = desejo.normalized()
	return desejo


## Velocidade-alvo por estado (andar/correr/mancar/porta/agachado)
## + aceleração vetorial + gravidade. Números inalterados.
func _integrar_velocidade(delta: float, entrada: Vector2, desejo: Vector3) -> void:
	var velocidade: float = VELOCIDADE_CORRER if correndo else VELOCIDADE_ANDAR
	if ferido:
		velocidade *= 0.72
	if carregando_porta:
		velocidade *= 0.78
	if agachado_forcado:
		velocidade *= 0.55
	# Sintomas/carga (Frente AN): escala o teto; com o padrão 1,0 é o
	# número medido de sempre.
	velocidade *= mult_velocidade_atual
	# Magnitude do analógico uma vez só (antes desejo já vinha com a
	# magnitude e multiplicava de novo: meio analógico = 1/4 da
	# velocidade). Curva suave: empurrão leve anda devagar de verdade.
	var magnitude: float = clampf(entrada.length(), 0.0, 1.0)
	var alvo_xz: Vector3 = Vector3.ZERO
	if desejo.length() > 0.01:
		alvo_xz = desejo.normalized() * velocidade * pow(magnitude, 1.15)
	# Aceleração vetorial (não por eixo: virar não vira diagonal
	# escorregando). Arranca com peso, freia firme sem patinar longe
	# (parada da corrida ~0,3m, medido) e vira em arco.
	var atual_xz := Vector3(velocity.x, 0.0, velocity.z)
	var taxa: float
	if alvo_xz.length() < 0.05:
		# Soltou: frenagem com peso — forte no início, assentando no
		# fim (o taxa constante antigo parava de soco no último
		# frame). Distância de parada da corrida ~0,35m, como antes.
		# A frenagem NÃO escala com sintomas/carga: é segurança.
		taxa = 9.0 + 7.0 * clampf(atual_xz.length()
			/ VELOCIDADE_CORRER, 0.0, 1.0)
		_embalo = 0.0
	elif atual_xz.length() < alvo_xz.length() \
			and atual_xz.normalized().dot(alvo_xz.normalized()) > 0.7:
		# Arrancada com peso: a aceleração rampa em ~0,18s em vez de
		# nascer cheia (jerk). Velocidade máxima e parada intactas.
		# Sintomas/carga pesam também na arrancada (taxa escala).
		_embalo = minf(_embalo + delta * 5.5, 1.0)
		taxa = 6.5 * (0.42 + 0.58 * _embalo) \
			* clampf(mult_velocidade_atual, 0.5, 1.15)
	else:
		taxa = 12.0 * clampf(mult_velocidade_atual, 0.5, 1.15)
		_embalo = maxf(_embalo - delta * 3.0, 0.0)
	# Aceleração lateral menor que a longitudinal: virar é arco com
	# transferência de peso, não deslize diagonal instantâneo.
	var delta_v: Vector3 = alvo_xz - atual_xz
	if atual_xz.length() > 0.25 and delta_v.length() > 0.001:
		var dir_atual: Vector3 = atual_xz.normalized()
		var comp_long: Vector3 = dir_atual * delta_v.dot(dir_atual)
		var comp_lat: Vector3 = delta_v - comp_long
		var taxa_lat: float = taxa * 0.62
		atual_xz += comp_long.limit_length(delta * taxa) \
			+ comp_lat.limit_length(delta * taxa_lat)
	else:
		atual_xz = atual_xz.move_toward(alvo_xz, delta * taxa)
	velocity.x = atual_xz.x
	velocity.z = atual_xz.z
	var vel_xz: Vector2 = Vector2(velocity.x, velocity.z)
	# Teto duro só acima do vmax vigente: se o multiplicador cai
	# correndo, quem reduz é a taxa (suave), não um corte seco aqui.
	var teto_xz: float = VELOCIDADE_CORRER * maxf(1.0, mult_velocidade_atual)
	if vel_xz.length() > teto_xz:
		vel_xz = vel_xz.normalized() * teto_xz
		velocity.x = vel_xz.x
		velocity.z = vel_xz.y
	if is_on_floor():
		velocity.y = -0.5  # mantém colado no chão/rampa (snap faz o resto)
	else:
		velocity.y = maxf(velocity.y - _gravidade * delta, -VELOCIDADE_QUEDA_MAX)


func _virar_para(desejo: Vector3, delta: float) -> void:
	# Virada com inércia angular: parado gira rápido no lugar,
	# correndo vira em arco (teto cai com a velocidade) — o corpo
	# inclina pra dentro via taxa_curva no personagem. Sem fôlego,
	# sem mudar velocidade máxima nem a regra dos 1,25s.
	# 0,03 (não 0,1): com a zona morta reescalada, micro-empurrão de
	# correção também vira o corpo pra direção do passo.
	if desejo.length() <= 0.03:
		_yaw_vel = move_toward(_yaw_vel, 0.0, delta * 22.0)
		return
	var alvo_yaw: float = atan2(desejo.x, desejo.z)
	var diff: float = wrapf(alvo_yaw - rotation.y, -PI, PI)
	var vel_xz: float = Vector2(velocity.x, velocity.z).length()
	# Na reversão a velocidade passa por ~0, mas a intenção continua
	# sendo correr: o teto usa a maior entre velocidade real e pedida,
	# senão o corpo gira no lugar a 7 rad/s no meio da curva.
	var vel_pedida: float = desejo.length() \
		* (VELOCIDADE_CORRER if correndo else VELOCIDADE_ANDAR) * 0.85 \
		* mult_velocidade_atual
	var teto: float = lerpf(7.0, 3.4,
		clampf(maxf(vel_xz, vel_pedida) / VELOCIDADE_CORRER, 0.0, 1.0))
	# Virada grande parado: teto menor pro passo de pivô do corpo
	# acompanhar (a 5,6 rad/s girava como pião de pé plantado).
	# Correção pequena de direção continua ágil.
	if vel_xz < 0.35 and absf(diff) > 0.45:
		teto = minf(teto, 3.9)
	if agachado_forcado:
		teto = minf(teto, 4.2)
	# Mola subamortecida leve: o corpo acelera a virada, desacelera
	# e assenta na direção (o move_toward antigo girava em rampa
	# linear e parava seco — cabeça/corpo de robô).
	var yaw_acel: float = diff * 60.0 - _yaw_vel * 13.5
	_yaw_vel = clampf(_yaw_vel + yaw_acel * delta, -teto, teto)
	var passo: float = _yaw_vel * delta
	if absf(diff) < 0.02 and absf(_yaw_vel) < 0.12:
		passo = diff
		_yaw_vel = 0.0
	rotation.y = wrapf(rotation.y + passo, -PI, PI)


func _projetar_parede() -> void:
	# Empurrar parede não acumula velocidade: tira a componente pra dentro
	# (move_and_slide já projeta; isto cobre os substeps e o canto).
	for i: int in get_slide_collision_count():
		var normal: Vector3 = get_slide_collision(i).get_normal()
		if normal.y < 0.65 and velocity.dot(normal) < 0.0:
			var y: float = velocity.y
			velocity = velocity.slide(normal)
			velocity.y = y


## Poeira levantada no pouso (Frente V): rajada one-shot do pool da
## otimizacao (criar_efeito já orçado por qualidade), devolvida ao
## fim da vida das partículas. Só era depois (prólogo é casa limpa)
## e só onde pouso levanta poeira de verdade — água espirra (som),
## piso/madeira/metal/vidro não empoeiram. Sem otimizacao irmã
## (harness, menu), simplesmente não acontece.
func _poeira_pouso(forca: float) -> void:
	if forca < 3.2:
		return
	if superficie_atual not in ["entulho", "concreto", "asfalto",
			"terra", "areia"]:
		return
	var pai: Node = get_parent()
	if pai == null:
		return
	var mundo: Node = pai.get_node_or_null("Mundo")
	if mundo != null and bool(mundo.get("era_antes")):
		return
	if _pool_poeira == null:
		if _otim_poeira == null or not is_instance_valid(_otim_poeira):
			_otim_poeira = pai.get_node_or_null("Otimizacao")
		if _otim_poeira == null \
				or not _otim_poeira.has_method("criar_pool") \
				or not _otim_poeira.has_method("criar_efeito"):
			return
		var otim: Node = _otim_poeira
		var cena: Node = pai
		_pool_poeira = otim.call("criar_pool", "poeira_pouso",
			func() -> Node:
				return otim.call("criar_efeito", "poeira", cena, true),
			6)
	var rajada := _pool_poeira.call("obter") as GPUParticles3D
	if rajada == null:
		return
	rajada.global_position = global_position + Vector3(0, 0.12, 0)
	var escala: float = clampf(forca / 6.0, 0.7, 1.45)
	rajada.scale = Vector3.ONE * escala
	rajada.restart()
	var pool: RefCounted = _pool_poeira
	get_tree().create_timer(rajada.lifetime + 0.15).timeout.connect(
		func() -> void:
			if is_instance_valid(rajada):
				pool.call("devolver", rajada))


## Pouso, superfície, pisada, estado e personagem após o movimento.
func _pos_movimento(delta: float) -> void:
	# Pouso e suavização visual de descida de degrau.
	var no_chao: bool = is_on_floor()
	if no_chao and (not _estava_no_chao \
			or Time.get_ticks_msec() - _superficie_ms >= 120 \
			or global_position.distance_squared_to(_superficie_pos) > 0.0144):
		# Pouso força leitura fresca (o som usa já neste frame);
		# andando, 120ms/12cm de atraso no timbre da pisada não se
		# ouve, e poupa raycast+classificação a 60Hz.
		superficie_atual = _superficie_sob_pe()
		_superficie_ms = Time.get_ticks_msec()
		_superficie_pos = global_position
	if no_chao and not _estava_no_chao and _velocidade_queda < -2.5:
		var forca_pouso: float = -_velocidade_queda
		pousou.emit(forca_pouso)
		_suave_y = clampf(_suave_y - minf(0.06, forca_pouso * 0.008), -0.45, 0.45)
		_variacao_som = (_variacao_som + 1) % 2
		_tocar_som(Audio.escalada_som(
			"grande" if forca_pouso > 6.5 else "medio", "pouso",
			superficie_atual, _variacao_som),
			clampf(-13.0 + forca_pouso * 0.7, -11.0, -5.0))
		_distancia_passo = 0.0
		_poeira_pouso(forca_pouso)
		# Pouso pesado vira impacto no corpo (tronco/cabeça absorvem).
		if personagem != null and is_instance_valid(personagem) \
				and personagem.has_method("aplicar_impacto"):
			personagem.call("aplicar_impacto", Vector2(0.0, 1.0),
				clampf((forca_pouso - 3.0) / 4.0, 0.3, 1.6))
		# Frente 200: pouso tambem absorve em camadas no corpo
		# (joelho->quadril->tronco->cabeca), nao so o impacto.
		if personagem != null and is_instance_valid(personagem) \
				and personagem.has_method("avisar_pouso"):
			personagem.call("avisar_pouso",
				clampf((forca_pouso - 2.0) / 4.5, 0.25, 1.8))
	if no_chao and _estava_no_chao:
		var dy: float = global_position.y - _y_anterior
		if dy < -0.045 and dy > -0.5:
			_suave_y = clampf(_suave_y - dy, -0.45, 0.45)
			# Descida de degrau/soleira: perna alcança com a
			# ponta e o corpo cede, em vez de só suavizar o Y.
			if personagem != null and is_instance_valid(personagem) \
					and personagem.has_method("avisar_degrau"):
				personagem.call("avisar_degrau", dy)
	_velocidade_queda = 0.0 if no_chao else minf(_velocidade_queda, velocity.y)
	_estava_no_chao = no_chao
	_y_anterior = global_position.y

	var real_xz: float = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	# Parou de repente encostado em parede/móvel: apoia a mão do
	# lado do apoio pra segurar o peso (gesto no personagem).
	_apoio_cd = maxf(_apoio_cd - delta, 0.0)
	if no_chao and not escalando and _apoio_cd <= 0.0 \
			and _vel_xz_ant > 1.25 and real_xz < 0.35 \
			and personagem != null and is_instance_valid(personagem):
		for i_col: int in get_slide_collision_count():
			var normal_col: Vector3 = get_slide_collision(i_col) \
				.get_normal()
			if absf(normal_col.y) > 0.4:
				continue
			var lateral_col: float = normal_col.dot(global_basis.x)
			if absf(lateral_col) > 0.45:
				# Normal aponta pra longe da parede: parede à
				# direita tem normal pra esquerda (lateral < 0).
				personagem.set("gesto_pedido",
					"apoia_parede_d" if lateral_col < 0.0
					else "apoia_parede_e")
				_apoio_cd = 2.5
				break
	_vel_xz_ant = real_xz
	_atualizar_pisada(real_xz, no_chao)
	_atualizar_estado(real_xz)
	_atualizar_personagem(real_xz, delta)

## Pisada quando o corpo percorreu uma passada de verdade (distância
## real no chão, não tempo nem velocidade pedida): encostado na
## parede não pisa no ar, e o som cai junto com o pé da animação
## (mesma passada de personagem.gd). Ferido: passada curta de um
## lado, longa do outro — mancar também se ouve. Volume/pitch por
## velocidade e lado; timbre pela superfície sob o pé.
func _atualizar_pisada(velocidade_real: float, no_chao: bool) -> void:
	if _pos_passo_anterior == Vector3.INF:
		_pos_passo_anterior = global_position
		return
	var deslocamento: Vector3 = global_position - _pos_passo_anterior
	_pos_passo_anterior = global_position
	deslocamento.y = 0.0
	if not controle_ativo or not no_chao or escalando:
		_distancia_passo = 0.0
		return
	if deslocamento.length() > 0.6:
		_distancia_passo = 0.0  # teleporte/corte: não inventa pisada
		return
	if velocidade_real < 0.22:
		# Parando: guarda só um resto pra primeira pisada da próxima
		# arrancada não sair atrasada nem imediata demais.
		_distancia_passo = minf(_distancia_passo, 0.25)
		_contato_idx = -1000000
		return
	# Pisada no CONTATO do pé visível (fase_marcha do personagem:
	# calcanhar em 1,22 + k*PI), não numa distância média que
	# dessincronizava do pé em poucos passos.
	if personagem != null and is_instance_valid(personagem):
		var fase_v: Variant = personagem.get("fase_marcha")
		if fase_v != null:
			var idx: int = int(floor((float(fase_v) - 1.22) / PI))
			if _contato_idx == -1000000:
				_contato_idx = idx
			elif idx != _contato_idx:
				_contato_idx = idx
				_lado_passo = absi(idx) % 2
				_emitir_pisada(velocidade_real)
			return
	_distancia_passo += deslocamento.length()
	# Mesma passada do personagem.gd (0,38 + 0,22*v): período do
	# som igual ao período do pé mesmo sem fase disponível.
	var passada: float = clampf(0.38 + 0.22 * velocidade_real,
		0.38, 1.12)
	if ferido:
		passada *= 0.8 if _lado_passo == 0 else 1.14
	if agachado_forcado:
		passada *= 0.72
	if _distancia_passo < passada:
		return
	_distancia_passo -= passada
	_emitir_pisada(velocidade_real)
	_lado_passo = 1 - _lado_passo


func _emitir_pisada(velocidade_real: float) -> void:
	_variacao_som = (_variacao_som + 1) % 3
	var volume: float = lerpf(-17.0, -10.5,
		clampf(velocidade_real / VELOCIDADE_CORRER, 0.0, 1.0))
	if agachado_forcado:
		volume -= 3.0
	if carregando_porta:
		volume += 1.0  # peso extra na sola
	var pitch: float = (0.94 if _lado_passo == 0 else 1.03) \
		* randf_range(0.97, 1.03)
	_tocar_som(Audio.passo_superficie(superficie_atual, _variacao_som),
		volume, pitch)
	passo_dado.emit(superficie_atual, velocidade_real, _lado_passo)


## Personagem trocado/liberado por fora: recacheia has_method e
## força reenvio dos bools. Sem isto era has_method + 2 set() por
## string todo frame, e personagem liberado derrubava o frame.
func _conferir_personagem() -> void:
	if personagem != null and not is_instance_valid(personagem):
		_personagem_conhecido = null
		_tem_definir_escalada = false
		return
	if personagem == _personagem_conhecido:
		return
	_personagem_conhecido = personagem
	_tem_definir_escalada = personagem != null \
		and personagem.has_method("definir_escalada")
	_ultimo_mancando = -1
	_ultimo_carregando = -1


func _atualizar_personagem(velocidade_visual: float, delta: float) -> void:
	# Blend atualiza sempre (mesmo sem personagem ligado neste frame),
	# senão religar o corpo herdaria velocidade visual velha/saltada.
	var taxa_blend: float = 14.0 if velocidade_visual > _vel_visual else 11.0
	_vel_visual = move_toward(_vel_visual, velocidade_visual, delta * taxa_blend)
	_conferir_personagem()
	if personagem == null or not is_instance_valid(personagem):
		return
	# Degrau sobe/desce o corpo de uma vez; o visual alcança suave.
	_suave_y *= exp(-delta * 11.0)
	if absf(_suave_y) < 0.001:
		_suave_y = 0.0
	personagem.position.y = _suave_y
	# Camada de transição: velocidade_visual nunca salta (bater na
	# parede correndo derrubava a locomoção a 0 num frame = corte
	# seco). Blend rápido o bastante pra não atrasar o pé (sobe
	# 14 m/s², desce 11 m/s²: corrida cheia em ~0,23s, parada
	# visual em ~0,29s) e a prioridade já vem do estado: ação
	# (escalar) alimenta 0, locomoção alimenta a real, idle 0.
	# O personagem ainda suaviza por dentro (pesos _p_*); aqui só
	# se garante que a ENTRADA dele é contínua.
	personagem.set("velocidade_visual", _vel_visual)
	# Direcional + curva + terreno: durante a virada o corpo anda de
	# lado/recua de verdade na animação; rampa/escada inclina o pé.
	var local_alvo := Vector2.ZERO
	if not escalando:
		var vel_real: Vector3 = get_real_velocity()
		vel_real.y = 0.0
		local_alvo = Vector2(vel_real.dot(global_basis.x),
			vel_real.dot(global_basis.z))
	var taxa_local: float = 14.0 \
		if local_alvo.length() > _vel_local_visual.length() else 11.0
	_vel_local_visual = _vel_local_visual.move_toward(local_alvo,
		delta * taxa_local)
	personagem.set("velocidade_local", _vel_local_visual)
	if delta > 0.0001:
		# 350) Taxa de curva suavizada: a derivada crua do yaw
		# tremia frame a frame e a inclinacao na curva vibrava;
		# o passa-baixa mantem a leitura sem o tremor.
		var taxa_crua: float = clampf(
			wrapf(rotation.y - _yaw_anterior, -PI, PI) / delta,
			-7.0, 7.0)
		_taxa_curva_suave = lerpf(_taxa_curva_suave, taxa_crua,
			1.0 - exp(-delta * 18.0))
		personagem.set("taxa_curva", _taxa_curva_suave)
	_yaw_anterior = rotation.y
	var terreno_alvo := Vector2.ZERO
	if is_on_floor():
		var normal: Vector3 = get_floor_normal()
		terreno_alvo = Vector2(
			-asin(clampf(normal.dot(global_basis.z), -1.0, 1.0)),
			asin(clampf(normal.dot(global_basis.x), -1.0, 1.0)))
	_terreno_suave = _terreno_suave.lerp(terreno_alvo,
		1.0 - exp(-delta * 8.0))
	personagem.set("inclinacao_terreno", _terreno_suave)
	personagem.set("dor", 0.4 if ferido else 0.0)
	# 349) Cansaco visual (sem folego de gameplay): corrida
	# sustentada pesa no corpo (postura/passada/respiracao do
	# personagem), parado recupera. Ferido cansa mais rapido.
	if _vel_visual > 2.4 and not escalando:
		_cansaco_visual = minf(_cansaco_visual
			+ delta * (0.020 if ferido else 0.013), 0.85)
	elif _vel_visual < 0.25:
		_cansaco_visual = maxf(_cansaco_visual - delta * 0.030, 0.0)
	elif _vel_visual < 1.1:
		_cansaco_visual = maxf(_cansaco_visual - delta * 0.010, 0.0)
	personagem.set("cansaco", _cansaco_visual)
	# Frente 200: queda no ar vira pose (pernas buscam o chao,
	# bracos equilibram); no chao/escalando zera sem salto.
	var queda_alvo: float = 0.0
	if not is_on_floor() and not escalando:
		queda_alvo = clampf(velocity.y, -9.0, 4.0)
	personagem.set("queda_visual", lerpf(
		float(personagem.get("queda_visual")), queda_alvo,
		1.0 - exp(-delta * 10.0)))
	if _ultimo_mancando != int(ferido):
		_ultimo_mancando = int(ferido)
		personagem.set("mancando", ferido)
	if _ultimo_carregando != int(carregando_porta):
		_ultimo_carregando = int(carregando_porta)
		personagem.set("carregando", carregando_porta)
