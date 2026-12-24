extends RefCounted
## IA DO CONTAMINADO — humano alterado por radiação, NÃO zumbi.
## Máquina de estados + percepção (percepcao.gd) + memória + steering
## com desvio de obstáculo, tudo em lógica pura e determinística
## (seed por indivíduo): roda igual em teste headless e no jogo.
## O wrapper scripts/ia/contaminado_no.gd liga isto num CharacterBody3D
## (raycast de linha de visão, move_and_slide, animação).
##
## Humano e imprevisível de propósito: hesita antes de perseguir,
## erra a direção de ruído fraco, não corre em linha reta (oscilação
## lateral), cansa/ferido manca, recua quando a dor passa do limiar
## dele, busca onde viu por último e desiste. Cada indivíduo varia:
## agressividade, coragem/medo, persistência, limiar de dor,
## visão/audição, velocidade (tudo da seed).
##
## Furtividade de verdade: quebrou a linha de visão, a IA NÃO sabe a
## posição exata — persegue a última posição conhecida + predição
## curta pela velocidade que OBSERVOU (nunca lê pos_alvo oculto pra
## decidir; pos_alvo só entra em percepção, LOD e contato físico do
## golpe). Ao perder, vasculha última posição, ponto previsto na
## direção da fuga, esconderijos próximos (ctx/params) e um flanco,
## sem repetir ponto já vasculhado, e desiste por frustração
## contextual. Lanterna no rosto ofusca (hesita/protege, com
## cooldown anti-stunlock), barulho alto perto assusta, ferido grave
## covarde foge e corajoso fica errático. Detalhes: docs/ia.md.
##
## Uso:
##   const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
##   var ia := ContaminadoIA.new({"seed": 7, "posicao": Vector3(...),
##       "waypoints": [Vector3(...), ...], "agressividade": 0.7})
##   var saida: Dictionary = ia.atualizar(delta, {
##       "pos_alvo": marley.global_position, "alvo_presente": true,
##       "alvo_agachado": false, "alvo_velocidade": 1.4,
##       "alvo_iluminado": 1.0,        # lanterna no peito acesa
##       "luz_ambiente": 0.3, "linha_visao_livre": true,
##       "cobertura": 0.0,             # fração do Marley escondida
##       "obstaculos": [{"pos": Vector3(...), "raio": 1.2}],  # desvio
##       # opcionais (sem eles a IA deriva do que observou):
##       "vel_alvo": Vector3(...),     # velocidade vetorial do Marley
##       "frente_alvo": Vector3(...),  # pra onde o Marley olha
##       "lanterna_no_rosto": 0.0,     # 0..1 feixe direto no rosto
##       "esconderijos": [Vector3(...)],  # cantos pra vasculhar
##   })
##   # saida = {velocidade_desejada, direcao_olhar, estado, alerta,
##   #          ve_alvo, ofuscado, frustracao, posicao_prevista, ...}
##   ia.ouvir_ruido(pos, "corrida", 11.0)   # ruído do mundo
##   ia.aplicar_dano(30.0, pos_do_tiro)     # levou dano

const Percepcao := preload("res://scripts/ia/percepcao.gd")
const MaquinaEstados := preload("res://scripts/core/maquina_estados.gd")
const Validacao := preload("res://scripts/core/validacao.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

signal estado_mudou(de: int, para: int)
signal alvo_confirmado(posicao: Vector3)
signal perdeu_alvo
signal ataque_iniciado            # telegraph: integração toca animação/som
signal ataque_acertou(dano: float) # integração aplica dano+contaminação
signal recuou_ferido
signal neutralizado
signal ofuscado_lanterna           # lanterna no rosto: hesitou/protegeu
signal assustado(posicao: Vector3) # barulho alto perto: congelou
signal desistiu_busca(frustracao: float)  # frustração venceu a busca
signal gritou_alerta(tipo: String, posicao: Vector3)  # avisou o grupo

enum Estado {
	REPOUSO,        # parado/sentado, olhando em volta devagar
	PATRULHA,       # andando entre waypoints, pausas de observação
	SUSPEITA,       # "ouvi/vi alguma coisa?" — para e foca o estímulo
	INVESTIGAR,     # vai até o ponto do ruído/alerta e olha em volta
	PERSEGUIR,      # alvo confirmado, correndo atrás (não em linha reta)
	BUSCAR,         # perdeu de vista: procura na última posição conhecida
	PERDER_ALVO,    # desistiu: voltando pra patrulha/casa
	ATACAR,         # golpe com telegraph + cooldown (contato contamina)
	RECUAR_FERIDO,  # dor passou do limiar: recua, se recompõe ou foge
	FUGINDO,        # resolução sem confronto: corre pra longe e some
	NEUTRALIZADO,   # fora de combate (não presumir morte em tela)
}

const NOMES_ESTADO: Array[String] = ["repouso", "patrulha", "suspeita",
	"investigar", "perseguir", "buscar", "perder_alvo", "atacar",
	"recuar_ferido", "fugindo", "neutralizado"]

## Fases do golpe (antes int solto 0/1/2 em _ataque_fase).
enum FaseAtaque { TELEGRAPH, GOLPE, COOLDOWN }

## Grafo de transições da FSM (core/maquina_estados.gd, estrita):
## TODAS as transições alcançáveis pelo código atual, declaradas —
## incluindo as de evento externo (dano/ruído/fuga/sentado podem vir
## de quase qualquer estado). Transição fora daqui é recusada com
## aviso em vez de acontecer em silêncio; dentro daqui, comportamento
## idêntico ao enum+ifs anterior. NEUTRALIZADO só sai por
## definir_sentado/forcar_fuga (guardas existentes nos demais caminhos).
const TRANSICOES: Dictionary = {
	Estado.REPOUSO: [Estado.SUSPEITA, Estado.INVESTIGAR,
		Estado.PERSEGUIR, Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO,
		Estado.FUGINDO],
	Estado.PATRULHA: [Estado.SUSPEITA, Estado.INVESTIGAR,
		Estado.PERSEGUIR, Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO,
		Estado.FUGINDO, Estado.REPOUSO],
	Estado.SUSPEITA: [Estado.INVESTIGAR, Estado.PERSEGUIR,
		Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO, Estado.FUGINDO,
		Estado.REPOUSO, Estado.PATRULHA],
	Estado.INVESTIGAR: [Estado.SUSPEITA, Estado.PERSEGUIR,
		Estado.PERDER_ALVO, Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO,
		Estado.FUGINDO, Estado.REPOUSO],
	Estado.PERSEGUIR: [Estado.ATACAR, Estado.BUSCAR,
		Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO, Estado.FUGINDO,
		Estado.REPOUSO],
	Estado.BUSCAR: [Estado.PERSEGUIR, Estado.PERDER_ALVO,
		Estado.SUSPEITA, Estado.INVESTIGAR, Estado.RECUAR_FERIDO,
		Estado.NEUTRALIZADO, Estado.FUGINDO, Estado.REPOUSO],
	Estado.PERDER_ALVO: [Estado.SUSPEITA, Estado.INVESTIGAR,
		Estado.PERSEGUIR, Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO,
		Estado.FUGINDO, Estado.REPOUSO, Estado.PATRULHA],
	Estado.ATACAR: [Estado.PERSEGUIR, Estado.RECUAR_FERIDO,
		Estado.NEUTRALIZADO, Estado.FUGINDO, Estado.REPOUSO],
	Estado.RECUAR_FERIDO: [Estado.BUSCAR, Estado.FUGINDO,
		Estado.PERDER_ALVO, Estado.PERSEGUIR, Estado.NEUTRALIZADO,
		Estado.REPOUSO],
	Estado.FUGINDO: [Estado.REPOUSO, Estado.PERSEGUIR,
		Estado.RECUAR_FERIDO, Estado.NEUTRALIZADO],
	Estado.NEUTRALIZADO: [Estado.REPOUSO, Estado.FUGINDO],
}

const LIMIAR_SUSPEITA: float = 0.35
const ALCANCE_ATAQUE_M: float = 1.7
## 12 (antes 14, Frente BF): com sangramento, 14 matava o Marley
## em ~6 golpes no Normal e a faca fechava 0% até no Fácil na
## simulação do encontro; 12 = ~7-8 golpes no Normal, mantendo
## Fácil ~9-10 e Difícil ~5 pela tabela de dificuldade.
const DANO_ATAQUE: float = 12.0
const TEMPO_SEM_VER_PARA_BUSCAR_S: float = 2.2
## Teto de referência da busca; o tempo real é contextual por
## indivíduo (persistência/agressividade/ferimento) — ver
## tempo_busca_maximo(). Mantido como constante pública histórica.
const TEMPO_BUSCA_MAX_S: float = 10.0
const VEL_PERSEGUIR_MAX: float = 3.2  # teto: Marley corre 3,15, escapa

var _rng := RandomNumberGenerator.new()
var _percepcao: Percepcao
var _fsm: MaquinaEstados
# Grupo (grupo_alerta.gd) sem preload daqui pra não fechar ciclo
# grupo<->IA: registrar() entrega estes Callables tipados.
# _emitir_alerta_grupo(origem, posicao, tipo) -> int
# _posicoes_grupo(exceto) -> Array[Vector3]
var _emitir_alerta_grupo: Callable
var _posicoes_grupo: Callable

# Indivíduo (variação por pessoa).
var agressividade: float = 0.6     # 0 covarde .. 1 descontrolado
var coragem: float = 0.5           # 0 medo .. 1 corajoso (≠ agressividade)
var persistencia: float = 0.5      # quanto insiste na busca antes de desistir
var limiar_dor: float = 0.35       # fração de HP em que recua ferido
var hp_max: float = 100.0
var _vel_perseguir: float = 2.9
# Dificuldade (Frente U): dano do golpe, taxa de alerta e sentidos
# escalam pelo perfil; Normal (1) = balanceamento original.
var _dificuldade: int = Dificuldade.NORMAL
var _dano_mult: float = 1.0
var _alerta_mult: float = 1.0

var _estado: Estado = Estado.REPOUSO
var _pos: Vector3 = Vector3.ZERO
var _frente: Vector3 = Vector3(0, 0, 1)
var _casa: Vector3 = Vector3.ZERO
var _waypoints: Array[Vector3] = []
var _wp_i: int = 0
var _wp_sentido: int = 1
var _sentado: bool = false         # Cena 7: sentado pedindo ajuda

var _hp: float = 100.0
var _alerta: float = 0.0           # medidor 0..1
var _ve_alvo: bool = false
var _ultima_pos: Vector3 = Vector3.ZERO
var _tem_ultima_pos: bool = false
var _tempo_sem_ver: float = 99.0
var _ponto_interesse: Vector3 = Vector3.ZERO  # ruído/alerta a investigar
var _tempo_estado: float = 0.0
var _tempo_total: float = 0.0
var _hesitacao_s: float = 0.0
var _pausa_s: float = 0.0          # pausa de observação (patrulha/busca)
var _olhar_alvo: Vector3 = Vector3(0, 0, 1)
var _frente_base: Vector3 = Vector3(0, 0, 1)  # eixo da varredura
var _fase_oscilacao: float = 0.0
var _ataque_fase: FaseAtaque = FaseAtaque.TELEGRAPH
var _ataque_t: float = 0.0
var _busca_pontos: Array[Vector3] = []
var _recuo_cooldown_s: float = 0.0
var _alerta_grupo_cooldown_s: float = 0.0
var _fuga_concluida: bool = false
var _destino_desvio: Vector3 = Vector3.ZERO
var _desvio_s: float = 0.0
var _pos_progresso: Vector3 = Vector3.ZERO
var _progresso_t: float = 0.0
var travamentos: int = 0           # anti-travamento acionado (telemetria)
var _acumulado_s: float = 0.0      # LOD de IA
var _ultima_saida: Dictionary = {}
var _vel_atual: Vector3 = Vector3.ZERO
# Memória de observação (só do que foi VISTO — base da predição).
var _vel_alvo_obs: Vector3 = Vector3.ZERO
var _vel_alvo_memoria: Vector3 = Vector3.ZERO  # última observada ao sumir
var _pos_vista_anterior: Vector3 = Vector3.ZERO
var _tem_pos_vista: bool = false
# Busca inteligente + frustração contextual.
var _frustracao: float = 0.0
var _tempo_busca_max_s: float = TEMPO_BUSCA_MAX_S
var _busca_visitados: Array[Vector3] = []
var _busca_ponto_t: float = 0.0
var _busca_ponto_timeout_s: float = 6.0
var _esconderijos_params: Array[Vector3] = []
var _esconderijos_ctx: Array = []  # referência do ctx, sem cópia/tick
# Reações contextuais.
var _ofuscado_s: float = 0.0
var _ofuscar_cooldown_s: float = 0.0
var _susto_s: float = 0.0
var _ponto_susto: Vector3 = Vector3.ZERO
var _investigar_apos_s: float = -1.0  # covarde hesita antes de investigar
var _dir_golpe: Vector3 = Vector3(0, 0, 1)
var _ultimo_grito_t: float = -99.0
# Separação do grupo com cache (posicoes_membros aloca; 0,15s basta).
var _grupo_pos_cache: Array[Vector3] = []
var _grupo_cache_t: float = 0.0
# Contexto do tick lido UMA vez em atualizar() (hot path sem reler
# Dictionary/Validacao em cada função — zero alocação pesada/tick).
var _ctx_pos_alvo: Vector3 = Vector3.ZERO
var _ctx_presente: bool = true
var _ctx_agachado: bool = false
var _ctx_vel_escalar: float = 0.0
var _ctx_iluminado: float = 0.0
var _ctx_luz: float = 0.5
var _ctx_linha_livre: bool = true
var _ctx_cobertura: float = 0.0
var _ctx_obstaculos: Array = []
var _ctx_vel_alvo: Vector3 = Vector3.ZERO
var _ctx_tem_vel_alvo: bool = false
var _ctx_frente_alvo: Vector3 = Vector3.ZERO
var _ctx_tem_frente_alvo: bool = false
var _ctx_lanterna_rosto: float = -1.0  # -1 = não informado, derivar


func _init(params: Dictionary = {}) -> void:
	var seed_individuo: int = Validacao.inteiro(params, "seed", 12345,
		-1000000000, 1000000000)
	_rng.seed = seed_individuo
	agressividade = Validacao.numero(params, "agressividade",
		_rng.randf_range(0.35, 0.9), 0.0, 1.0)
	# Coragem/persistência derivam da seed SEM consumir o _rng (não
	# desloca a sequência histórica dos outros sorteios): mesmo com a
	# mesma agressividade forçada, cada seed é uma pessoa diferente.
	var h_coragem: float = float(
		absi(seed_individuo * 2654435761) % 1000) / 1000.0
	var h_persist: float = float(
		absi(seed_individuo * 2246822519 + 97) % 1000) / 1000.0
	coragem = Validacao.numero(params, "coragem",
		clampf(agressividade * 0.72 + h_coragem * 0.28, 0.0, 1.0),
		0.0, 1.0)
	persistencia = Validacao.numero(params, "persistencia",
		clampf(0.25 + agressividade * 0.45 + h_persist * 0.3, 0.0, 1.0),
		0.0, 1.0)
	limiar_dor = Validacao.numero(params, "limiar_dor",
		_rng.randf_range(0.2, 0.5), 0.05, 0.9)
	hp_max = Validacao.numero(params, "hp_max", 100.0, 1.0, 100000.0)
	_hp = hp_max
	# 2.42+agr*0.65 = 2.73..2.97 (antes 2.55+.. = 2.86..3.10,
	# Frente BF): margem real pra corrida do Marley (3.15, e só
	# após 1.25s segurando) abrir espaço no kite/fuga; andando
	# (1.45) ele continua sendo alcançado.
	_vel_perseguir = Validacao.numero(params, "velocidade_perseguir",
		2.42 + agressividade * 0.65, 0.0, 100.0)  # Marley corre 3,15
	_pos = Validacao.vetor3(params, "posicao", Vector3.ZERO)
	_casa = _pos
	_frente = Validacao.vetor3(params, "frente", Vector3(0, 0, 1))
	_frente.y = 0.0
	_frente = _frente.normalized() if _frente.length() > 0.001 else Vector3(0, 0, 1)
	_olhar_alvo = _frente
	_frente_base = _frente
	for wp: Variant in Validacao.lista(params, "waypoints"):
		if wp is Vector3:
			_waypoints.append(wp)
	for esc: Variant in Validacao.lista(params, "esconderijos"):
		if esc is Vector3:
			_esconderijos_params.append(esc)
	_sentado = Validacao.booleano(params, "sentado", false)
	_fase_oscilacao = _rng.randf_range(0.0, TAU)
	var perc_params: Dictionary = Validacao.dicionario(params, "percepcao")
	if not perc_params.has("audicao_mult"):
		perc_params["audicao_mult"] = _rng.randf_range(0.85, 1.25)
	if not perc_params.has("visao_mult"):
		perc_params["visao_mult"] = _rng.randf_range(0.8, 1.1)
	_percepcao = Percepcao.new(perc_params)
	# params["dificuldade"]: 0 Fácil, 1 Normal, 2 Difícil (menu).
	definir_dificuldade(Validacao.inteiro(params, "dificuldade",
		Dificuldade.NORMAL, -1000000, 1000000))
	_estado = Estado.PATRULHA if not _waypoints.is_empty() and not _sentado \
		else Estado.REPOUSO
	_pos_progresso = _pos
	_iniciar_fsm()


# ---------------------------------------------------------------- API

## Liga o grupo pelos Callables que grupo_alerta.registrar() entrega
## (caminho normal, sem ciclo de preload nem chamada por string).
func definir_callbacks_grupo(emitir_alerta: Callable,
		posicoes_membros: Callable) -> void:
	_emitir_alerta_grupo = emitir_alerta
	_posicoes_grupo = posicoes_membros


## Compatibilidade: aceita o objeto do grupo e extrai os Callables
## uma única vez, aqui na fronteira. Preferir registrar() no grupo.
func definir_grupo(grupo: RefCounted) -> void:
	if grupo == null:
		definir_callbacks_grupo(Callable(), Callable())
		return
	definir_callbacks_grupo(Callable(grupo, &"emitir_alerta"),
		Callable(grupo, &"posicoes_membros"))


## Aplica Fácil/Normal/Difícil neste indivíduo (dano, alerta,
## visão/audição sobre a base dele). Pode trocar em runtime — ex.:
## jogador mudou no menu e continuou o checkpoint.
func definir_dificuldade(nivel_dificuldade: int) -> void:
	_dificuldade = Dificuldade.normalizar(nivel_dificuldade)
	_dano_mult = Dificuldade.mult("dano_contaminado", _dificuldade)
	_alerta_mult = Dificuldade.mult("alerta", _dificuldade)
	if _percepcao != null:
		_percepcao.ajustar_dificuldade(
			Dificuldade.mult("percepcao_visao", _dificuldade),
			Dificuldade.mult("percepcao_audicao", _dificuldade))


func dificuldade() -> int:
	return _dificuldade


## Dano que o golpe emite agora (base × agressividade × dificuldade).
func dano_ataque() -> float:
	return DANO_ATAQUE * (0.8 + agressividade * 0.5) * _dano_mult


func posicao() -> Vector3:
	return _pos


func definir_posicao(p: Vector3) -> void:
	_pos = p  # sincroniza com o corpo físico (wrapper Node3D)


func frente() -> Vector3:
	return _frente


func estado() -> Estado:
	return _estado


## Últimos estados visitados (FSM do core), pra depuração/telemetria.
func historico_estados() -> Array[int]:
	return _fsm.historico()


func estado_nome() -> String:
	return NOMES_ESTADO[_estado]


func alerta() -> float:
	return _alerta


func hp() -> float:
	return _hp


func ve_alvo() -> bool:
	return _ve_alvo


func ultima_pos_conhecida() -> Vector3:
	return _ultima_pos


## Ponto que está investigando/suspeitando (telemetria/teste).
func ponto_interesse() -> Vector3:
	return _ponto_interesse


func esta_sentado() -> bool:
	return _sentado


## Frustração acumulada da busca (0..1): sobe vasculhando ponto
## vazio, cai ao ver o alvo. Em 1, desiste (desistiu_busca).
func frustracao() -> float:
	return _frustracao


## Pontos que ainda vai vasculhar, na ordem (telemetria/teste).
func pontos_busca() -> Array[Vector3]:
	return _busca_pontos.duplicate()


## Tempo máximo desta busca (contextual, calculado ao montar).
func tempo_busca_maximo() -> float:
	return _tempo_busca_max_s


## Velocidade do Marley que a IA OBSERVOU (só enquanto via).
func velocidade_alvo_observada() -> Vector3:
	return _vel_alvo_obs


func esta_ofuscado() -> bool:
	return _ofuscado_s > 0.0


## Onde a IA ACHA que o Marley está: última posição vista + predição
## curta pela velocidade observada. Sem ver, nunca é a posição real.
func posicao_prevista() -> Vector3:
	if not _tem_ultima_pos:
		return _pos
	if _ve_alvo:
		return _ultima_pos
	return _ultima_pos + _vel_alvo_memoria \
		* minf(_tempo_sem_ver, 1.1) * 0.85


func esta_ativo() -> bool:
	# Ainda é ameaça/presença relevante (conta pro confronto).
	return _estado != Estado.NEUTRALIZADO \
		and not (_estado == Estado.FUGINDO and _fuga_concluida)


func em_combate() -> bool:
	return _estado in [Estado.PERSEGUIR, Estado.ATACAR, Estado.BUSCAR]


## Intervalo de tick por distância (LOD de IA): longe = pensa menos.
static func intervalo_tick(distancia_m: float) -> float:
	if distancia_m <= 18.0:
		return 0.0
	if distancia_m <= 35.0:
		return 0.2
	if distancia_m <= 70.0:
		return 0.5
	return 1.0  # muito longe: pensa 1x/s, movimento segue integrando


## Ruído do mundo (passo/corrida/tiro/queda...). raio vem de
## sistemas/furtividade.gd. Retorna o que a audição concluiu.
func ouvir_ruido(pos_ruido: Vector3, tipo: String, raio_m: float,
		abafamento: float = 0.0) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return {"ouviu": false, "forca": 0.0}
	var r: Dictionary = _percepcao.avaliar_ruido(_pos, pos_ruido, raio_m,
		abafamento)
	if not bool(r["ouviu"]):
		return r
	var forca: float = float(r["forca"])
	var distancia: float = float(r["distancia"])
	# Categorias pelos tipos REAIS de sistemas/furtividade.gd — antes
	# "tiro_pistola"/"tiro_espingarda"/"queda_objeto" não casavam com
	# "tiro"/"queda" e tiro de verdade virava ruído fraco sem alerta.
	var eh_tiro: bool = tipo.begins_with("tiro")
	var eh_alto: bool = eh_tiro or tipo in ["grito", "queda_objeto",
		"queda_corpo", "queda", "vidro", "explosao"]
	var eh_medio: bool = tipo in ["corrida", "porta"]
	# Humano erra a direção de ruído fraco: ponto com imprecisão.
	var imprecisao: float = (1.0 - forca) * 2.4
	var ponto: Vector3 = pos_ruido + Vector3(
		_rng.randf_range(-imprecisao, imprecisao), 0.0,
		_rng.randf_range(-imprecisao, imprecisao))
	if eh_tiro:
		_alerta = maxf(_alerta, 0.65)
		_avisar_grupo(pos_ruido, "tiro", true)
		if (agressividade < 0.22 or coragem < 0.25) \
				and _hp / hp_max < 0.6:
			_iniciar_recuo(pos_ruido)  # covarde e ferido: foge do tiro
			return r
	elif eh_alto:
		_alerta = maxf(_alerta, forca * 0.85)
	elif eh_medio:
		_alerta = maxf(_alerta, forca * 0.75)
	else:  # passo e afins
		_alerta = maxf(_alerta, forca * 0.55)
	# Barulho alto bem perto ASSUSTA: congela e encara antes de agir
	# (medo encurta/alonga pela coragem). Vidro pisado colado também.
	var assusta: bool = (eh_alto and distancia <= 6.0 and forca >= 0.55) \
		or (forca >= 0.92 and distancia <= 2.5
			and tipo != "passo_agachado")
	if assusta and _susto_s <= 0.0 and _estado not in [Estado.ATACAR,
			Estado.RECUAR_FERIDO, Estado.FUGINDO]:
		_susto_s = lerpf(0.65, 0.25, coragem) \
			* _rng.randf_range(0.8, 1.2)
		_ponto_susto = ponto
		assustado.emit(pos_ruido)
	if em_combate() and not _ve_alvo:
		# Já caçando e sem ver: ruído redireciona a busca (informação
		# nova alivia a frustração, mas ponto vasculhado não repete).
		_ultima_pos = ponto
		_tem_ultima_pos = true
		_frustracao *= 0.5
		if _estado == Estado.BUSCAR:
			_montar_pontos_busca(false)
	elif _estado not in [Estado.PERSEGUIR, Estado.ATACAR,
			Estado.RECUAR_FERIDO, Estado.FUGINDO]:
		_ponto_interesse = ponto
		_investigar_apos_s = -1.0
		if forca >= 0.3 or eh_alto or eh_medio:
			_mudar_estado(Estado.INVESTIGAR)
		else:
			_mudar_estado(Estado.SUSPEITA)
	return r


## Alerta vindo de outro contaminado (grupo_alerta.gd, já com atraso).
## Não é telepatia: vira ponto pra investigar + alerta parcial.
func receber_alerta_grupo(posicao_alerta: Vector3, tipo: String,
		forca: float, erro_m: float = -1.0) -> void:
	if _estado in [Estado.NEUTRALIZADO, Estado.FUGINDO,
			Estado.RECUAR_FERIDO, Estado.PERSEGUIR, Estado.ATACAR]:
		return  # quem já tem o alvo não larga por grito de outro
	_alerta = maxf(_alerta, forca)
	# Ponto com erro em anel: cada um investiga um lugar um pouco
	# diferente ao redor do grito — sem convergência perfeita.
	var erro: float = erro_m if erro_m >= 0.0 else (1.0 - forca) * 1.8
	var ang: float = _rng.randf_range(0.0, TAU)
	var raio_erro: float = erro * _rng.randf_range(0.35, 1.0)
	var ponto: Vector3 = posicao_alerta + Vector3(
		cos(ang) * raio_erro, 0.0, sin(ang) * raio_erro)
	if _estado == Estado.BUSCAR:
		# Grito de colega redireciona a busca (sem repetir vasculhado).
		_ultima_pos = ponto
		_tem_ultima_pos = true
		_frustracao *= 0.5
		_montar_pontos_busca(false)
		return
	_ponto_interesse = ponto
	if coragem < 0.35 and tipo == "alvo_confirmado":
		# Medo: para, escuta, só depois vai — o grupo não avança junto.
		_investigar_apos_s = lerpf(1.6, 0.6, coragem / 0.35)
		_mudar_estado(Estado.SUSPEITA)
	else:
		_investigar_apos_s = -1.0
		_mudar_estado(Estado.INVESTIGAR)


## Dano recebido (faca/tiro/queda). pos_fonte = de onde veio, se souber.
func aplicar_dano(dano: float, pos_fonte: Vector3 = Vector3.INF) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return {"hp_restante": _hp, "neutralizado": true, "recuou": false}
	_hp = maxf(_hp - dano, 0.0)
	_sentado = false
	_alerta = 1.0
	if pos_fonte != Vector3.INF:
		_ultima_pos = pos_fonte
		_tem_ultima_pos = true
		_ponto_interesse = pos_fonte
	_avisar_grupo(_pos, "dano", true)  # grito de dor fura o cooldown
	if _hp <= 0.0:
		_mudar_estado(Estado.NEUTRALIZADO)
		neutralizado.emit()
		return {"hp_restante": _hp, "neutralizado": true, "recuou": false}
	var recuou: bool = false
	var frac_hp: float = _hp / hp_max
	if frac_hp <= 0.15 and coragem < 0.42 \
			and _estado != Estado.FUGINDO:
		# Ferido grave e com medo: não recua pra pensar, FOGE (e o
		# grito de dor acima já chamou os próximos pra cá).
		var ameaca: Vector3 = pos_fonte \
			if pos_fonte != Vector3.INF else _ultima_pos
		var longe: Vector3 = _pos \
			+ (_pos - ameaca).normalized() * 14.0
		forcar_fuga(longe)
		recuou = true
	elif frac_hp <= limiar_dor and _recuo_cooldown_s <= 0.0:
		_iniciar_recuo(pos_fonte if pos_fonte != Vector3.INF else _ultima_pos)
		recuou = true
	elif not em_combate():
		_confirmar_alvo()
	return {"hp_restante": _hp, "neutralizado": false, "recuou": recuou}


## Roteiro Cena 7: sentado pedindo ajuda; levanta descontrolado quando
## o Marley chega perto / a lanterna bate no rosto (percepção forte).
func definir_sentado(sentado: bool) -> void:
	_sentado = sentado
	if sentado:
		_mudar_estado(Estado.REPOUSO)


func forcar_fuga(destino: Vector3) -> void:
	_ponto_interesse = destino
	_fuga_concluida = false
	_mudar_estado(Estado.FUGINDO)


# ------------------------------------------------------------- núcleo

func atualizar(delta: float, ctx: Dictionary) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return _saida(Vector3.ZERO)
	_ler_contexto(ctx)
	var dist_alvo: float = _pos.distance_to(_ctx_pos_alvo) \
		if _ctx_presente else 999.0
	_acumulado_s += delta
	var intervalo: float = intervalo_tick(dist_alvo)
	if intervalo > 0.0 and _acumulado_s < intervalo \
			and not _ultima_saida.is_empty():
		# LOD: entre ticks, só integra o movimento já decidido.
		_pos += _vel_atual * delta
		return _ultima_saida
	var dt: float = _acumulado_s
	_acumulado_s = 0.0
	_passo(dt)
	_pos += _vel_atual * dt
	_ultima_saida = _saida(_vel_atual)
	return _ultima_saida


## Lê o ctx do tick pros membros, com tipo conferido e sem alocar:
## as funções do passo usam os membros em vez de reler o Dictionary.
## pos_alvo é guardado pra percepção/LOD/contato — decisão sem ver
## usa só última posição conhecida + predição (ver posicao_prevista).
func _ler_contexto(ctx: Dictionary) -> void:
	var v: Variant = ctx.get("pos_alvo", _pos)
	_ctx_pos_alvo = v if v is Vector3 else _pos
	_ctx_presente = bool(ctx.get("alvo_presente", true))
	_ctx_agachado = bool(ctx.get("alvo_agachado", false))
	_ctx_linha_livre = bool(ctx.get("linha_visao_livre", true))
	v = ctx.get("alvo_velocidade", 0.0)
	_ctx_vel_escalar = clampf(float(v), -1000.0, 1000.0) \
		if v is float or v is int else 0.0
	v = ctx.get("alvo_iluminado", 0.0)
	_ctx_iluminado = clampf(float(v), 0.0, 1.0) \
		if v is float or v is int else 0.0
	v = ctx.get("luz_ambiente", 0.5)
	_ctx_luz = clampf(float(v), 0.0, 1.0) \
		if v is float or v is int else 0.5
	v = ctx.get("cobertura", 0.0)
	_ctx_cobertura = clampf(float(v), 0.0, 1.0) \
		if v is float or v is int else 0.0
	v = ctx.get("obstaculos", [])
	_ctx_obstaculos = v if v is Array else []
	v = ctx.get("vel_alvo", null)
	_ctx_tem_vel_alvo = v is Vector3
	if _ctx_tem_vel_alvo:
		_ctx_vel_alvo = v
	v = ctx.get("frente_alvo", null)
	_ctx_tem_frente_alvo = v is Vector3
	if _ctx_tem_frente_alvo:
		_ctx_frente_alvo = v
	v = ctx.get("lanterna_no_rosto", -1.0)
	_ctx_lanterna_rosto = clampf(float(v), 0.0, 1.0) \
		if (v is float or v is int) and float(v) >= 0.0 else -1.0
	v = ctx.get("esconderijos", null)
	if v is Array:
		_esconderijos_ctx = v  # referência: quem fornece não muta no tick


func _saida(vel: Vector3) -> Dictionary:
	return {"velocidade_desejada": vel, "direcao_olhar": _frente,
		"estado": _estado, "estado_nome": estado_nome(),
		"alerta": _alerta, "ve_alvo": _ve_alvo, "sentado": _sentado,
		"ofuscado": _ofuscado_s > 0.0, "frustracao": _frustracao,
		"posicao_prevista": posicao_prevista()}


func _passo(dt: float) -> void:
	_tempo_total += dt
	_tempo_estado += dt
	_tempo_sem_ver += dt
	_recuo_cooldown_s = maxf(_recuo_cooldown_s - dt, 0.0)
	_alerta_grupo_cooldown_s = maxf(_alerta_grupo_cooldown_s - dt, 0.0)
	_desvio_s = maxf(_desvio_s - dt, 0.0)
	_ofuscado_s = maxf(_ofuscado_s - dt, 0.0)
	_ofuscar_cooldown_s = maxf(_ofuscar_cooldown_s - dt, 0.0)
	_susto_s = maxf(_susto_s - dt, 0.0)
	_grupo_cache_t = maxf(_grupo_cache_t - dt, 0.0)
	_perceber(dt)
	var obstaculos: Array = _ctx_obstaculos
	var vel: Vector3 = Vector3.ZERO
	match _estado:
		Estado.REPOUSO:
			_olhar_em_volta(dt, 0.25)
		Estado.PATRULHA:
			vel = _patrulhar(dt, obstaculos)
		Estado.SUSPEITA:
			_encarar(_ponto_interesse, dt, 3.2)
			if _investigar_apos_s > 0.0:
				# Covarde chamado pelo grupo: escuta antes de ir.
				_investigar_apos_s -= dt
				if _investigar_apos_s <= 0.0:
					_investigar_apos_s = -1.0
					_mudar_estado(Estado.INVESTIGAR)
			elif _alerta < 0.12 or _tempo_estado > 4.5:
				_voltar_a_rotina()
		Estado.INVESTIGAR:
			# Medo anda devagar pra cima do barulho; coragem, normal.
			var vel_inv: float = 1.45 * (0.78 + 0.34 * coragem)
			vel = _ir_para(_ponto_interesse, vel_inv, dt, obstaculos, 0.9)
			if _chegou(_ponto_interesse, 0.9):
				_olhar_em_volta(dt, 0.9)
				if _tempo_estado > 3.2:
					_alerta = minf(_alerta, 0.2)
					_mudar_estado(Estado.PERDER_ALVO)
			elif _tempo_estado > 18.0:
				# Ponto longe demais/bloqueado: desiste em vez de
				# empurrar parede pra sempre (sem navmesh real).
				_alerta = minf(_alerta, 0.2)
				_mudar_estado(Estado.PERDER_ALVO)
		Estado.PERSEGUIR:
			vel = _perseguir(dt, obstaculos)
		Estado.BUSCAR:
			vel = _buscar(dt, obstaculos)
		Estado.PERDER_ALVO:
			vel = _ir_para(_casa, 1.25, dt, obstaculos, 1.2)
			if _chegou(_casa, 1.2) or _tempo_estado > 14.0:
				_alerta = 0.0
				_frustracao = 0.0
				_voltar_a_rotina()
		Estado.ATACAR:
			vel = _atacar(dt)
		Estado.RECUAR_FERIDO:
			vel = _recuar(dt, obstaculos)
		Estado.FUGINDO:
			vel = _ir_para(_ponto_interesse, 3.0, dt, obstaculos, 1.5)
			if _chegou(_ponto_interesse, 1.5) or _tempo_estado > 12.0:
				_fuga_concluida = true
				_alerta = 0.0
				_mudar_estado(Estado.REPOUSO)
	# Susto: congelado encarando o barulho (não interrompe golpe/fuga).
	if _susto_s > 0.0 and _estado not in [Estado.ATACAR,
			Estado.RECUAR_FERIDO, Estado.FUGINDO]:
		vel = Vector3.ZERO
		_encarar(_ponto_susto, dt, 8.0)
	# Ofuscado: protege o rosto, avança devagar e desvia o olhar.
	if _ofuscado_s > 0.0 and _estado not in [Estado.RECUAR_FERIDO,
			Estado.FUGINDO]:
		vel *= 0.3
		var lado: float = 1.0 if sin(_fase_oscilacao) >= 0.0 else -1.0
		_olhar_alvo = _frente.rotated(Vector3.UP, 0.65 * lado)
	_vel_atual = vel
	# Frente acompanha o movimento (ou o olhar parado) com suavidade.
	if vel.length() > 0.15:
		_olhar_alvo = vel.normalized()
		_frente_base = _olhar_alvo
	_frente = _girar_para(_frente, _olhar_alvo, dt * 5.0)
	_anti_travamento(dt, vel)


func _perceber(dt: float) -> void:
	_ve_alvo = false
	if not _ctx_presente or _estado in [Estado.NEUTRALIZADO,
			Estado.FUGINDO]:
		_alerta = maxf(_alerta - dt * 0.08, 0.0)
		return
	var forca: float = _percepcao.forca_visao(
		_pos + Vector3.UP * 1.6, _frente, _ctx_pos_alvo,
		_ctx_linha_livre, _ctx_agachado, _ctx_vel_escalar,
		_ctx_iluminado, _ctx_luz, _ctx_cobertura)
	if _percepcao.ultimo_visivel():
		_ve_alvo = true
		_tempo_sem_ver = 0.0
		# Velocidade OBSERVADA: do ctx se veio, senão derivada das
		# posições que ele realmente viu (nunca da posição oculta).
		var vel_inst: Vector3 = _vel_alvo_obs
		if _ctx_tem_vel_alvo:
			vel_inst = _ctx_vel_alvo
		elif _tem_pos_vista and dt > 0.001:
			vel_inst = (_ctx_pos_alvo - _pos_vista_anterior) / dt
		vel_inst.y = 0.0
		if vel_inst.length() > 4.5:
			vel_inst = vel_inst.normalized() * 4.5
		_vel_alvo_obs = _vel_alvo_obs.lerp(vel_inst, 0.55) \
			if _tem_pos_vista else vel_inst
		_pos_vista_anterior = _ctx_pos_alvo
		_tem_pos_vista = true
		_vel_alvo_memoria = _vel_alvo_obs
		_ultima_pos = _ctx_pos_alvo
		_tem_ultima_pos = true
		_frustracao = maxf(_frustracao - dt * 0.5, 0.0)
		if _sentado and forca > 0.45:
			# Lanterna no rosto / proximidade: levanta descontrolado.
			_sentado = false
			_alerta = 1.0
		_avaliar_ofuscamento()
		if _ofuscado_s > 0.0:
			forca *= 0.45  # protegendo os olhos, foca mal
		var taxa: float = 1.5 * (0.65 + agressividade * 0.8) \
			* _alerta_mult
		_alerta = clampf(_alerta + forca * taxa * dt, 0.0, 1.0)
		if _alerta >= 1.0 and not em_combate() \
				and _estado not in [Estado.RECUAR_FERIDO]:
			if _ferido_grave_sem_coragem():
				# Ferido grave sem coragem não volta pra cima da
				# faca/arma: recua de novo (humano, não zumbi).
				# Corajoso (>=0.65) continua errático perigoso.
				if _recuo_cooldown_s <= 0.0:
					_iniciar_recuo(_ultima_pos)
			else:
				_confirmar_alvo()
		elif _alerta >= LIMIAR_SUSPEITA and _estado in [Estado.REPOUSO,
				Estado.PATRULHA, Estado.PERDER_ALVO]:
			_ponto_interesse = _ultima_pos
			_investigar_apos_s = -1.0
			_mudar_estado(Estado.SUSPEITA)
		elif _estado == Estado.BUSCAR and _alerta >= 0.6 \
				and not _ferido_grave_sem_coragem():
			_confirmar_alvo()
		elif _estado == Estado.PERSEGUIR:
			# Vendo de novo: re-grita a posição pro grupo (cooldown
			# interno espaça; quem ouve recebe com atraso e erro).
			_avisar_grupo(_ultima_pos, "alvo_confirmado")
	else:
		_tem_pos_vista = false
		# _vel_alvo_obs/memoria NÃO decaem: predição curta já é
		# limitada pelo tempo sem ver em posicao_prevista().
		var decaimento: float = 0.05 if em_combate() else 0.14
		_alerta = maxf(_alerta - dt * decaimento, 0.0)


## Lanterna no rosto: hesita/protege os olhos por um instante.
## Cooldown longo impede stunlock segurando o feixe; corajoso se
## recupera rápido. Sentado da Cena 7 é isento (a luz o levanta).
func _avaliar_ofuscamento() -> void:
	if _sentado or _ofuscado_s > 0.0 or _ofuscar_cooldown_s > 0.0:
		return
	if _estado in [Estado.RECUAR_FERIDO, Estado.FUGINDO,
			Estado.NEUTRALIZADO, Estado.PERDER_ALVO]:
		return
	var rosto: float
	if _ctx_lanterna_rosto >= 0.0:
		rosto = _ctx_lanterna_rosto
	elif _ctx_iluminado <= 0.05:
		return
	elif _ctx_tem_frente_alvo:
		var para_ia: Vector3 = _pos - _ctx_pos_alvo
		para_ia.y = 0.0
		if para_ia.length() < 0.05:
			return
		var frente_alvo: Vector3 = _ctx_frente_alvo
		frente_alvo.y = 0.0
		if frente_alvo.length() < 0.05:
			return
		rosto = _ctx_iluminado * clampf(
			frente_alvo.normalized().dot(para_ia.normalized()), 0.0, 1.0)
	else:
		# Sem frente do Marley: feixe parcial presumido (vemos a luz
		# forte dele de frente pra nós, parte bate no rosto).
		rosto = _ctx_iluminado * 0.65
	var dist: float = _pos.distance_to(_ctx_pos_alvo)
	rosto *= clampf(1.15 - dist / 11.0, 0.0, 1.0)
	if rosto <= 0.55:
		return
	_ofuscado_s = lerpf(0.8, 0.32, coragem) * (0.7 + 0.5 * rosto) \
		* _rng.randf_range(0.85, 1.15)
	_ofuscar_cooldown_s = 4.5
	ofuscado_lanterna.emit()


## HP <=25% e coragem <0.65: não reengaja (Frente BF, simulação
## do encontro: ferido a 20 HP voltava a perseguir e o confronto
## nunca fechava por recuo). O corajoso segue errático (AE).
func _ferido_grave_sem_coragem() -> bool:
	return _hp / hp_max <= 0.25 and coragem < 0.65


func _confirmar_alvo() -> void:
	_alerta = 1.0
	_sentado = false
	# Hesitação humana: congela/grita antes de correr (coragem manda).
	_hesitacao_s = lerpf(0.95, 0.15, coragem) \
		* _rng.randf_range(0.7, 1.3)
	_frustracao = 0.0
	_mudar_estado(Estado.PERSEGUIR)
	alvo_confirmado.emit(_ultima_pos)
	_avisar_grupo(_ultima_pos, "alvo_confirmado")


## Grita pro grupo (atraso/erro/alcance são do grupo_alerta).
## urgente (dor/tiro) fura o cooldown, mas não grita 2x no mesmo
## instante — dor + recuo no mesmo tick é um grito só.
func _avisar_grupo(posicao_alerta: Vector3, tipo: String,
		urgente: bool = false) -> void:
	if not _emitir_alerta_grupo.is_valid():
		return
	if _alerta_grupo_cooldown_s > 0.0 and not (urgente
			and _tempo_total - _ultimo_grito_t > 0.8):
		return
	_alerta_grupo_cooldown_s = 3.0
	_ultimo_grito_t = _tempo_total
	gritou_alerta.emit(tipo, posicao_alerta)
	_emitir_alerta_grupo.call(self, posicao_alerta, tipo)


func _perseguir(dt: float, obstaculos: Array) -> Vector3:
	if _hesitacao_s > 0.0:
		_hesitacao_s -= dt
		_encarar(_ultima_pos, dt, 6.0)  # encara onde VIU, não onde está
		return Vector3.ZERO
	var dist_real: float = _pos.distance_to(_ctx_pos_alvo)
	if _ve_alvo and dist_real <= ALCANCE_ATAQUE_M:
		_ataque_fase = FaseAtaque.TELEGRAPH
		_ataque_t = 0.0
		_mudar_estado(Estado.ATACAR)
		ataque_iniciado.emit()
		return Vector3.ZERO
	# Destino: vendo, intercepta um pouco à frente do movimento
	# observado; sem ver, última posição + predição curta que decai.
	# A posição real oculta NUNCA entra aqui (furtividade de verdade).
	var destino: Vector3
	if _ve_alvo:
		destino = _ctx_pos_alvo + _vel_alvo_obs \
			* clampf(dist_real / maxf(_vel_perseguir, 0.1), 0.0, 0.4) \
			* 0.55
	else:
		destino = posicao_prevista()
	if not _ve_alvo and _tempo_sem_ver > TEMPO_SEM_VER_PARA_BUSCAR_S:
		_montar_pontos_busca()
		_mudar_estado(Estado.BUSCAR)
		return Vector3.ZERO
	if not _ve_alvo and _chegou(destino, 0.8):
		_montar_pontos_busca()
		_mudar_estado(Estado.BUSCAR)
		return Vector3.ZERO
	var vel: float = _vel_perseguir * _fator_ferimento()
	if _erratico():
		# Ferido grave corajoso: arrancos descontrolados (teto mantido:
		# nunca passa de 3,2 — correr do Marley continua escapando).
		vel = minf(vel * (1.0 + 0.14
			* sin(_tempo_total * 3.3 + _fase_oscilacao)),
			VEL_PERSEGUIR_MAX)
	return _ir_para(destino, vel, dt, obstaculos, 0.0, true)


## Ferido grave que não foge: corpo descontrolado, steering errático.
func _erratico() -> bool:
	return _hp / hp_max < 0.25 and coragem >= 0.45 \
		and _estado in [Estado.PERSEGUIR, Estado.BUSCAR, Estado.ATACAR]


func _atacar(dt: float) -> Vector3:
	# Mira onde acha que o Marley está (visto ou previsto); o acerto
	# é contato físico: se ele saiu da frente do golpe, erra.
	var referencia: Vector3 = _ctx_pos_alvo if _ve_alvo \
		else posicao_prevista()
	_encarar(referencia, dt, 7.0)
	match _ataque_fase:
		FaseAtaque.TELEGRAPH:  # levanta o braço/corpo, dá pra reagir
			if _ofuscado_s > 0.0:
				return Vector3.ZERO  # protegendo o rosto, golpe atrasa
			_ataque_t += dt
			if _ataque_t >= 0.45:
				_ataque_fase = FaseAtaque.GOLPE
				_ataque_t = 0.0
				var dir: Vector3 = referencia - _pos
				dir.y = 0.0
				_dir_golpe = dir.normalized() if dir.length() > 0.05 \
					else _frente
				var para_real: Vector3 = _ctx_pos_alvo - _pos
				para_real.y = 0.0
				var dist_real: float = para_real.length()
				if dist_real <= ALCANCE_ATAQUE_M + 0.45 and (
						dist_real < 0.85 or _dir_golpe.dot(
							para_real / maxf(dist_real, 0.01)) > 0.3):
					ataque_acertou.emit(dano_ataque())
			# Avança devagar durante o telegraph (pressão, não teleporte).
			var dir2: Vector3 = referencia - _pos
			dir2.y = 0.0
			return dir2.normalized() * 0.55 if dir2.length() > 0.4 else Vector3.ZERO
		FaseAtaque.GOLPE:  # investida curta na direção travada do golpe
			_ataque_t += dt
			if _ataque_t >= 0.22:
				_ataque_fase = FaseAtaque.COOLDOWN
				_ataque_t = 0.0
			return _dir_golpe * 1.6
		FaseAtaque.COOLDOWN:  # respira, reavalia (1.15s, Frente BF:
			# ciclo total 1.82s; com 1.05 o grupo de 4 batia sem
			# respiro e a faca fechava 0% até no Fácil)
			_ataque_t += dt
			if _ataque_t >= 1.15:
				_mudar_estado(Estado.PERSEGUIR)
			return Vector3.ZERO
	return Vector3.ZERO  # inalcançável: match cobre o enum inteiro


func _buscar(dt: float, obstaculos: Array) -> Vector3:
	# Frustração contextual: sobe com o tempo e a cada ponto vazio;
	# persistente aguenta mais, ferido grave desiste antes.
	_frustracao += dt * (0.045 + 0.075 * (1.0 - persistencia)
		+ (0.03 if _hp / hp_max < 0.35 else 0.0))
	if _tempo_estado > _tempo_busca_max_s or _frustracao >= 1.0:
		_desistir_busca()
		return Vector3.ZERO
	if _busca_pontos.is_empty():
		_olhar_em_volta(dt, 1.4)
		_frustracao += dt * 0.12  # vasculhou tudo: varre e desiste
		if _tempo_estado > 4.0 or _frustracao >= 1.0:
			_desistir_busca()
		return Vector3.ZERO
	var ponto: Vector3 = _busca_pontos[0]
	_busca_ponto_t += dt
	if _chegou(ponto, 1.0):
		_pausa_s -= dt
		_olhar_em_volta(dt, 1.6)
		if _pausa_s <= 0.0:
			_avancar_ponto_busca()
		return Vector3.ZERO
	if _busca_ponto_t > _busca_ponto_timeout_s:
		# Ponto inalcançável (parede/canto sem navmesh): pula em vez
		# de ficar preso em loop empurrando a parede até o tempo acabar.
		_avancar_ponto_busca()
		return Vector3.ZERO
	return _ir_para(ponto, 2.05 * _fator_ferimento(), dt, obstaculos, 1.0)


func _avancar_ponto_busca() -> void:
	if _busca_pontos.is_empty():
		return
	_busca_visitados.append(_busca_pontos[0])
	_busca_pontos.pop_front()
	_frustracao += 0.16 * (1.15 - persistencia)  # ponto vazio frustra
	_pausa_s = _rng.randf_range(0.6, 1.1)
	_busca_ponto_t = 0.0
	_definir_timeout_ponto()


func _definir_timeout_ponto() -> void:
	if _busca_pontos.is_empty():
		_busca_ponto_timeout_s = 6.0
		return
	var dist: float = _pos.distance_to(_busca_pontos[0])
	_busca_ponto_timeout_s = clampf(2.5 + dist * 0.55, 2.5, 6.0)


func _desistir_busca() -> void:
	_alerta = minf(_alerta, 0.25)
	desistiu_busca.emit(_frustracao)
	perdeu_alvo.emit()
	_mudar_estado(Estado.PERDER_ALVO)


## Monta a vasculha: última posição vista, ponto previsto na direção
## da fuga observada, esconderijos próximos (ctx tem prioridade sobre
## params), um flanco e, se faltar, anel aleatório. Sem repetir ponto
## já vasculhado (fresco=false preserva os visitados ao redirecionar).
func _montar_pontos_busca(fresco: bool = true) -> void:
	if fresco:
		_busca_visitados.clear()
		_frustracao *= 0.35  # resíduo de buscas anteriores pesa um pouco
	_busca_pontos.clear()
	var dir_fuga: Vector3 = _direcao_fuga()
	var perp: Vector3 = Vector3(-dir_fuga.z, 0.0, dir_fuga.x)
	# Previsto: pra onde ele ia, na velocidade que foi OBSERVADA.
	# Fugiu correndo: vasculha o previsto ANTES de voltar à última
	# posição (ele não parou no canto onde sumiu).
	var vel_fuga: float = clampf(_vel_alvo_memoria.length(), 1.2, 3.15)
	var ponto_previsto: Vector3 = _ultima_pos + dir_fuga * vel_fuga * 1.7 \
		+ perp * _rng.randf_range(-0.7, 0.7)
	if _vel_alvo_memoria.length() > 1.8:
		_adicionar_ponto_busca(ponto_previsto)
		_adicionar_ponto_busca(_ultima_pos)
	else:
		_adicionar_ponto_busca(_ultima_pos)
		_adicionar_ponto_busca(ponto_previsto)
	# Esconderijos: até 2, perto da última posição e na direção da
	# fuga valem mais (seleção simples, só na transição — sem custo
	# por tick; lista vem do ctx ou dos params do indivíduo).
	var pool: Array = _esconderijos_ctx \
		if not _esconderijos_ctx.is_empty() else _esconderijos_params
	var escolhidos: Array[Vector3] = []
	for rodada: int in 2:
		var melhor: Vector3 = Vector3.INF
		var melhor_score: float = 1e9
		for esc: Variant in pool:
			if not esc is Vector3:
				continue
			var e: Vector3 = esc
			if escolhidos.has(e):
				continue
			var d: float = e.distance_to(_ultima_pos)
			if d > 10.0:
				continue
			var alinhamento: float = 0.0
			if d > 0.05:
				alinhamento = maxf(dir_fuga.dot(
					(e - _ultima_pos) / d), 0.0)
			var score: float = d - 2.0 * alinhamento
			if score < melhor_score:
				melhor_score = score
				melhor = e
		if melhor == Vector3.INF:
			break
		escolhidos.append(melhor)
		_adicionar_ponto_busca(melhor)
	# Flanco: olha o canto do lado (onde alguém dobraria pra sumir).
	var lado: float = 1.0 if _rng.randf() < 0.5 else -1.0
	_adicionar_ponto_busca(_ultima_pos + perp * 3.6 * lado
		+ dir_fuga * 1.2)
	# Completar com anel ao redor se dedup/visitados cortaram demais.
	var tentativas: int = 0
	while _busca_pontos.size() < 4 and tentativas < 6:
		tentativas += 1
		var ang: float = _rng.randf_range(0.0, TAU)
		var raio: float = _rng.randf_range(2.5, 5.5)
		_adicionar_ponto_busca(_ultima_pos
			+ Vector3(cos(ang) * raio, 0.0, sin(ang) * raio))
	# Tempo de busca contextual: persistente/agressivo insiste;
	# alerta alto (viu bem) insiste; ferido grave desiste antes.
	_tempo_busca_max_s = clampf(6.5 + persistencia * 4.5
		+ agressividade * 1.5 + (0.8 if _alerta > 0.85 else 0.0)
		- (2.2 if _hp / hp_max < 0.35 else 0.0), 4.5, 12.5)
	_pausa_s = _rng.randf_range(0.6, 1.1)
	_busca_ponto_t = 0.0
	_definir_timeout_ponto()


func _adicionar_ponto_busca(ponto: Vector3) -> void:
	if _busca_pontos.size() >= 5:
		return
	if _pos.distance_to(ponto) < 1.1:
		_busca_visitados.append(ponto)  # já está aqui: não volta
		return
	for existente: Vector3 in _busca_pontos:
		if existente.distance_to(ponto) < 1.4:
			return  # duplicado perto demais
	for visitado: Vector3 in _busca_visitados:
		if visitado.distance_to(ponto) < 1.5:
			return  # já vasculhou aqui: não entra em loop
	_busca_pontos.append(ponto)


## Direção da fuga OBSERVADA; sem observação, a direção em que ele
## estava em relação à IA (continuou pra lá, provavelmente).
func _direcao_fuga() -> Vector3:
	var v: Vector3 = _vel_alvo_memoria
	v.y = 0.0
	if v.length() > 0.35:
		return v.normalized()
	var d: Vector3 = _ultima_pos - _pos
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else _frente


func _iniciar_recuo(pos_ameaca: Vector3) -> void:
	_recuo_cooldown_s = 7.0
	_ponto_interesse = pos_ameaca  # de onde fugir
	_mudar_estado(Estado.RECUAR_FERIDO)
	recuou_ferido.emit()
	# Recuando ferido, grita pros próximos (atraso/erro do grupo).
	_avisar_grupo(_pos, "ferido_recuando", true)


func _recuar(dt: float, obstaculos: Array) -> Vector3:
	var longe: Vector3 = _pos + (_pos - _ponto_interesse).normalized() * 6.0
	# Desvia de lado: humano ferido procura cobertura, não corre reto.
	var lado: Vector3 = Vector3(-(_pos - _ponto_interesse).z, 0.0,
		(_pos - _ponto_interesse).x).normalized()
	longe += lado * sin(_fase_oscilacao) * 3.0
	var dist_ameaca: float = _pos.distance_to(_ponto_interesse)
	if _tempo_estado > 3.5 or dist_ameaca > 10.0:
		if agressividade > 0.72 and coragem > 0.5 \
				and _hp / hp_max > limiar_dor * 0.55 \
				and not _ferido_grave_sem_coragem():
			_montar_pontos_busca()  # descontrolado volta a caçar
			_mudar_estado(Estado.BUSCAR)
		elif agressividade < 0.3 or (coragem < 0.3
				and _hp / hp_max < 0.25):
			_avisar_grupo(_pos, "ferido_recuando", true)
			forcar_fuga(_casa + (_casa - _ponto_interesse).normalized() * 8.0)
		else:
			_alerta = minf(_alerta, 0.4)
			_mudar_estado(Estado.PERDER_ALVO)
		return Vector3.ZERO
	_encarar(_ponto_interesse, dt, 4.0)  # recua de frente pra ameaça
	return _ir_para(longe, 2.35 * _fator_ferimento(), dt, obstaculos, 0.0,
		false, true)


func _patrulhar(dt: float, obstaculos: Array) -> Vector3:
	if _waypoints.is_empty():
		_mudar_estado(Estado.REPOUSO)
		return Vector3.ZERO
	if _pausa_s > 0.0:
		_pausa_s -= dt
		_olhar_em_volta(dt, 0.7)
		return Vector3.ZERO
	var destino: Vector3 = _waypoints[_wp_i]
	if _chegou(destino, 0.8):
		_pausa_s = _rng.randf_range(1.0, 3.0)
		_wp_i += _wp_sentido
		if _wp_i >= _waypoints.size() or _wp_i < 0:
			_wp_sentido = -_wp_sentido
			_wp_i = clampi(_wp_i, 0, _waypoints.size() - 1)
		return Vector3.ZERO
	return _ir_para(destino, 0.95, dt, obstaculos, 0.8)


func _voltar_a_rotina() -> void:
	_mudar_estado(Estado.PATRULHA if not _waypoints.is_empty()
		else Estado.REPOUSO)


# ------------------------------------------------------------- steering

## Steering: rumo ao destino + desvio de obstáculos (círculos) +
## oscilação lateral humana + separação dos colegas de grupo.
## obstaculos: Array de {pos: Vector3, raio: float}.
func _ir_para(destino: Vector3, velocidade: float, _dt: float,
		obstaculos: Array, _raio_chegada: float,
		oscilar: bool = false, manter_olhar: bool = false) -> Vector3:
	var alvo: Vector3 = _destino_desvio if _desvio_s > 0.0 else destino
	var dir: Vector3 = alvo - _pos
	dir.y = 0.0
	if dir.length() < 0.05:
		return Vector3.ZERO
	dir = dir.normalized()
	var desvio: Vector3 = Vector3.ZERO
	# Obstáculo no caminho: mira um ponto tangente ao lado dele
	# (contorna de verdade, sem orbitar nem abraçar a parede).
	for o: Variant in obstaculos:
		if not o is Dictionary:
			continue
		# Leitura inline com tipo conferido (hot path, sem Validacao).
		var vpos: Variant = (o as Dictionary).get("pos", null)
		if not vpos is Vector3:
			continue
		var opos: Vector3 = vpos
		var vraio: Variant = (o as Dictionary).get("raio", 1.0)
		var oraio: float = clampf(float(vraio), 0.0, 1000.0) \
			if vraio is float or vraio is int else 1.0
		var para_obs: Vector3 = opos - _pos
		para_obs.y = 0.0
		var dist: float = para_obs.length()
		if dist < oraio + 2.4 and dist > 0.01 \
				and dir.dot(para_obs / dist) > 0.2:
			var lado: float = signf(dir.cross(para_obs).y)
			if lado == 0.0:
				lado = 1.0 if sin(_fase_oscilacao) >= 0.0 else -1.0
			var perp: Vector3 = Vector3(-dir.z, 0.0, dir.x)
			var ponto_lateral: Vector3 = opos \
				+ perp * lado * (oraio + 0.85) + dir * 0.4
			var novo_dir: Vector3 = ponto_lateral - _pos
			novo_dir.y = 0.0
			if novo_dir.length() > 0.05:
				dir = novo_dir.normalized()
			if dist < oraio + 0.45:  # colado: empurra pra fora
				desvio -= (para_obs / dist) * 0.8
			break
	if _posicoes_grupo.is_valid():
		# Cache de 0,15s: posicoes_membros() aloca array a cada chamada;
		# separação não precisa de posição fresca todo tick.
		if _grupo_cache_t <= 0.0:
			_grupo_pos_cache = _posicoes_grupo.call(self)
			_grupo_cache_t = 0.15
		for pos_outro: Vector3 in _grupo_pos_cache:
			var d: Vector3 = _pos - pos_outro
			d.y = 0.0
			var dist2: float = d.length()
			if dist2 > 0.01 and dist2 < 1.3:
				desvio += (d / dist2) * (1.3 - dist2) * 0.9
	var rumo: Vector3 = dir + desvio
	if oscilar:
		# Não corre reto: zigue-zague de corpo descontrolado (ferido
		# grave corajoso: amplitude/frequência bem maiores, errático).
		var perp: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		var amplitude: float = 0.5 if _erratico() else 0.22
		var frequencia: float = 3.4 if _erratico() else 2.1
		rumo += perp * sin(_tempo_total * frequencia
			+ _fase_oscilacao) * amplitude
	if rumo.length() < 0.01:
		rumo = dir
	rumo = rumo.normalized()
	if not manter_olhar:
		_olhar_alvo = rumo
	return rumo * velocidade


func _anti_travamento(dt: float, vel: Vector3) -> void:
	# Quer andar mas não sai do lugar (canto/parede): desvio lateral.
	_progresso_t += dt
	if _progresso_t < 0.8:
		return
	var andou: float = _pos.distance_to(_pos_progresso)
	_pos_progresso = _pos
	_progresso_t = 0.0
	if vel.length() > 0.5 and andou < 0.18 and _desvio_s <= 0.0:
		travamentos += 1
		var lado: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var perp: Vector3 = Vector3(-_frente.z, 0.0, _frente.x) * lado
		_destino_desvio = _pos + perp * 2.4 + _frente * 0.6
		_desvio_s = 1.1


func _chegou(destino: Vector3, raio: float) -> bool:
	var d: Vector3 = destino - _pos
	d.y = 0.0
	return d.length() <= raio


func _encarar(ponto: Vector3, dt: float, velocidade_giro: float) -> void:
	var dir: Vector3 = ponto - _pos
	dir.y = 0.0
	if dir.length() > 0.05:
		_olhar_alvo = dir.normalized()
		_frente_base = _olhar_alvo
		_frente = _girar_para(_frente, _olhar_alvo, dt * velocidade_giro)


func _olhar_em_volta(_dt: float, velocidade: float) -> void:
	# Varredura de cabeça: oscila ±~51° em volta da frente-base
	# (não integra rotação: ninguém gira 360° parado no repouso).
	var ang: float = sin(_tempo_total * velocidade + _fase_oscilacao) * 0.9
	_olhar_alvo = _frente_base.rotated(Vector3.UP, ang)


func _fator_ferimento() -> float:
	var frac: float = _hp / hp_max
	if frac > 0.6:
		return 1.0
	if frac > 0.3:
		return 0.88
	return 0.74  # mancando, tremendo


func _iniciar_fsm() -> void:
	_fsm = MaquinaEstados.new()
	for id: int in NOMES_ESTADO.size():
		_fsm.registrar_estado(id, NOMES_ESTADO[id])
	for de: int in TRANSICOES:
		for para: int in TRANSICOES[de]:
			_fsm.permitir(de, para)
	_fsm.transicao_recusada.connect(
		func(de: int, para: int, motivo: String) -> void:
			push_warning("contaminado_ia: transição recusada %s -> %s (%s)"
				% [NOMES_ESTADO[de], NOMES_ESTADO[para], motivo]))
	_fsm.iniciar(_estado)


## Único caminho de troca de estado: passa pela FSM estrita do core
## (grafo TRANSICOES). Recusada = nada muda (nem _tempo_estado, nem
## sinal) — só acontece se um caminho novo esquecer de declarar a
## transição, e aí o aviso acima denuncia em teste, não no aparelho.
func _mudar_estado(novo: Estado) -> void:
	if novo == _estado:
		return
	var de: Estado = _estado
	if not _fsm.ir_para(novo):
		return
	_estado = novo
	_tempo_estado = 0.0
	estado_mudou.emit(de, novo)


## Giro horizontal seguro (slerp reclama de eixo com vetores opostos).
static func _girar_para(atual: Vector3, alvo: Vector3,
		peso: float) -> Vector3:
	var a: Vector3 = atual
	a.y = 0.0
	var b: Vector3 = alvo
	b.y = 0.0
	if a.length() < 0.001:
		return b.normalized() if b.length() > 0.001 else Vector3(0, 0, 1)
	if b.length() < 0.001:
		return a.normalized()
	var ang_atual: float = atan2(a.x, a.z)
	var ang_alvo: float = atan2(b.x, b.z)
	var novo: float = lerp_angle(ang_atual, ang_alvo,
		clampf(peso, 0.0, 1.0))
	return Vector3(sin(novo), 0.0, cos(novo))
