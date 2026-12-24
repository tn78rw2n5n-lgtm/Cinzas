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
##    personagem por distância+orçamento de triângulos (perto ~63k,
##    medio ~30k, distante ~13k, longe ~4,6k tris — medidos no
##    corpo_humano), sombra de personagem desligada longe, pooling
##    genérico (core/pool) e overlay de debug atrás de flag.
##
## LOD DE PERSONAGEM (Frente L): fora de cutscene só o protagonista
## (prioridade >= 100, câmera nas costas dele) fica em "perto"; NPC
## ganha "perto" só em conversa/resgate (<3,4m na Alta), "medio" até
## ~7m, "distante" até ~16m e "longe" além — antes era perto até 7m
## e medio até 26m p/ todo mundo (spawn/prólogo: 255–270k tris só de
## personagem). O orçamento de tris por nível rebaixa quem passa,
## exceto quem está em conversa (<=3,6m nunca abaixo de "medio": mesa
## do prólogo/resgate não perde identidade por orçamento).
## Cutscene: definir_cutscene(true, foco) — foco (quem fala) e
## protagonista em "perto", distância medida da câmera, orçamento
## maior. Sem a chamada, vale a política agressiva de gameplay.
##
## EFEITOS (Frente T): criar_efeito("poeira"|"fumaca"|"fogo"|"folhas"|
## "cinzas", pai, rajada) monta GPUParticles3D já dentro do orçamento
## (amount base por tipo x ratio do nível, teto global TETO_PARTICULAS,
## sem sombra, faixa de visibilidade, setor por distância) e
## criar_feixe_farol() monta o cone volumétrico do farol com segmentos
## e alfa por nível. Detalhes e tabela em docs/audio.md.
##
## LIGAÇÃO ÁUDIO (Frente V): este módulo já ouve Config.qualidade_mudou
## e já segue o alvo, então é ele quem liga o orçamento de vozes do
## áudio na cena, sem tocar em gameplay.gd: definir_nivel() propaga o
## nível pros nós "AmbienteCidade"/"SonsEspaciais" filhos da raiz
## (definir_qualidade: eventos 1/2/3, vozes espaciais 4/6/8) e o tick
## de setor (4x/s) espelha o ducking de diálogo do AmbienteCidade no
## pool espacial (definir_ducking) e corrige a zona do farol: o
## gameplay mapeia x>50,z>12 pra área "canal"; aqui, nessa zona e na
## era depois, a área vira "farol" (mar/corvo/chapa da torre) e volta
## pra "canal" ao sair — o gameplay só chama definir_era_area em
## mudança de chave, então a correção não é pisada enquanto o Marley
## fica na zona, e sair pra casa/rua/mercado continua mandando pelo
## gameplay. Sem os nós de áudio na raiz, tudo é no-op.
##
## PRÉ-AQUECIMENTO ESCALONADO: agendar_preaquecimento(callable,
## rotulo) executa 1 tarefa por vez com intervalo (montar frio de
## personagem custa 0,2–0,6s na VM: não pode cair no meio da ação).
## Ex.: durante o prólogo, agendar os LODs da Marta/Kaick:
##   otim.agendar_preaquecimento(
##       CorpoHumano.preaquecer.bind(opcoes_marta_medio), "marta_medio")
##
## STREAMING/SETOR (Frente AO): faixa de nó fundido por zona ganha
## folga anti-pop pela perda da banda de faixa da fusão (peça de
## 90m fundia na banda 76 e sumia até ~14m cedo); setor decorativo
## respeita a faixa do nó (limite = max(raio do setor, faixa do
## nível) com teto +25m) em vez de cortar antes dela; sombra de
## detalhe/médio desliga por distância com histerese (estrutura e
## personagem ficam); chunk de MultiMesh ganha folga de meia célula
## na faixa (instância da borda não some com o centro longe).
## Automática: subir de nível exige o nível sustentado por 3s
## (descer é imediato) — sem isso a escala cruzando 0,92 ligava/
## desligava faixa/sombra/partícula a cada poucos segundos. Manual
## continua imediato nos dois sentidos.

signal lod_personagem_mudou(raiz: Node3D, lod: String)

const PoolCore := preload("res://scripts/core/pool.gd")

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
## LOD de personagem por nível [Baixa, Média, Alta]: distância máxima
## de cada faixa fora de cutscene (NPC; protagonista é exceção).
const DIST_LOD_PERTO: Array[float] = [0.0, 2.6, 3.4]
const DIST_LOD_MEDIO: Array[float] = [5.0, 6.5, 8.0]
const DIST_LOD_DISTANTE: Array[float] = [11.0, 14.0, 17.0]
## Tris estimados por LOD (corpo_humano medido, elenco) e orçamento
## total de personagem visível por nível. Cutscene tem teto maior
## (close-up é o ponto), gameplay protege FPS/calor.
const TRIS_LOD: Dictionary = {"perto": 63000, "medio": 30000,
	"distante": 13000, "longe": 4600}
const ORCAMENTO_TRIS: Array[int] = [105000, 160000, 195000]
const ORCAMENTO_TRIS_CUTSCENE: Array[int] = [125000, 185000, 230000]
## Conversa/mesa: abaixo disto o orçamento não rebaixa de "medio".
const DIST_PROTEGIDA: float = 3.6
## Sombra de personagem (proxy ~4,3k tris) só dentro desta distância.
const DIST_SOMBRA_PERSONAGEM: Array[float] = [11.0, 17.0, 24.0]
## Intervalo entre tarefas da fila de pré-aquecimento.
const INTERVALO_PREAQUECIMENTO: float = 0.12
const INTERVALO_SETOR: float = 0.25
const INTERVALO_LOD: float = 0.3
## Sombra por distância [Baixa, Média, Alta] x [detalhe <1,4m,
## médio <2,6m]: além disto o passe do sol não desenha a peça
## (sombra de detalhe a 50m+ é subpixel; estrutura >=2,6m e
## personagem têm regra própria). Histerese de 6m no religar.
const DIST_SOMBRA_DETALHE: Array = [[28.0, 45.0], [38.0, 60.0],
	[50.0, 80.0]]
const HISTERESE_SOMBRA_DIST: float = 6.0
## Folga anti-pop do nó fundido por banda de faixa_base (~1/4 da
## perda máxima da banda + margem de histerese cobre o resto sem
## devolver draw call: medido, metade custava +3% de draw no spawn):
## banda 76 guardava
## peça de até 90m, 92 guardava até 110m, 110 até 140m.
const FOLGA_BANDA_FUSAO: Dictionary = {38: 0.5, 48: 2.0, 62: 2.0,
	76: 3.5, 92: 4.5, 110: 5.0, 150: 0.0}
## Automática subindo de nível: sustentar o pedido por este tempo
## antes de aplicar (descer aplica na hora). Ver cabeçalho.
const TEMPO_NIVEL_AUTO_SUBIR: float = 3.0
## Teto da fila de pré-aquecimento (rótulo dedup; sem rótulo também
## não acumula sem fim se alguém agendar em loop).
const TETO_FILA_PREAQUECIMENTO: int = 64

var _raiz: Node
var _alvo: Node3D
var _nivel: int = 1
var _iniciado: bool = false
var _tempo_setor: float = 0.0
var _tempo_lod: float = 0.0
var _tempo_debug: float = 0.0
var debug_evitados21: int = 0  # onda 21: overlay escondido
var lod_evitados22: int = 0  # onda 22: LOD sem personagens
var memoria_evitadas23: int = 0  # onda 23: pressao ja avaliada
var preaquecimento_evitados24: int = 0  # onda 24: fila vazia/pausada
var nivel_evitados25: int = 0  # onda 25: sem subida pendente
var timer_evitados26: int = 0  # onda 26: timer ja zerado
var fmod_evitados27: int = 0  # onda 27: resto por subtracao
var fmod_evitados28: int = 0  # onda 28: lod/debug idem
var intervalos_evitados29: int = 0  # onda 29: rotulo 1x
static var intervalos_evitados29_static: int = 0
static var intervalos_evitados30_static: int = 0
static var intervalos_evitados31_static: int = 0
static var intervalos_evitados32_static: int = 0
static var intervalos_evitados33_static: int = 0
static var intervalos_evitados34_static: int = 0
static var intervalos_evitados35_static: int = 0
var raizes_evitadas32: int = 0  # onda 32: velocidade ao quadrado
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
var _cutscene: bool = false
var _foco_cutscene: Node3D
var _fila_preaquecimento: Array[Dictionary] = []  # {tarefa, rotulo}
var _rotulos_preaquecimento: Dictionary = {}
var _tempo_preaquecimento: float = 0.0
var _preaquecimento_pausado: bool = false
var _preaquecidos: int = 0
var _preaquecimento_max_ms: float = 0.0
var _nivel_pendente_auto: int = -1   # subida da Automática aguardando
var _tempo_nivel_pendente: float = 0.0
var _sombras_dist_desligadas: int = 0
var _relatorio: Dictionary = {}
var _debug_camada: CanvasLayer
var _debug_rotulo: Label
var _luzes_ordenadas: Array[Dictionary] = []  # reutilizada (sem alloc/frame)
var _candidatos_lod: Array[Dictionary] = []   # idem
var _memo_personagem: Dictionary = {}         # nó -> bool, por auditoria
var _setores_por_no: Dictionary = {}          # dedup O(1) no registro
var _feixes: Array[Dictionary] = []          # {no, material, comprimento}
var _objetos_casa: Array[Dictionary] = []    # {no, corte} LOD da casa
var _pool_poeira_casa: Pool
var _textura_particula: ImageTexture         # radial suave, gerada 1x
# Ligação áudio (Frente V): nós do audio_sintetico filhos da raiz,
# achados preguiçosamente e cacheados (inválido = procura de novo).
var _audio_ambiente: Node                    # "AmbienteCidade"
var _audio_sons: Node                        # "SonsEspaciais"
var _audio_ducking: bool = false             # último diálogo espelhado
var _pos_ultima_avaliacao: Vector3 = Vector3.INF
var _tempo_desde_avaliacao: float = 99.0
var avaliacoes_evitadas: int = 0  # ticks de setor pulados parado (QA)
var _audio_zona_farol: bool = false          # alvo na zona do farol
var _comodos: Array[Dictionary] = []  # casa maior: {nome, caixa, vizinhos}
var _comodo_atual: String = ""
var _amostras_frame_ms: Array[float] = []  # anel p/ p95 (debug/QA)
var _indice_frame_ms: int = 0
var _pos_anterior_setor: Vector3 = Vector3.INF
var _velocidade_alvo: Vector3 = Vector3.ZERO
var pressoes_memoria: int = 0
# Onda 500 (461-472)
var _andares: Array[Dictionary] = []  # {nome,y_min,y_max}
var _andar_atual: String = ""
var _portais: Array[Dictionary] = []  # {a,b,pos,aberto}
var _sol_interior: DirectionalLight3D
var _sol_sombra_base: bool = true
var _trocas_setor_tick: int = 0
var _camera_referencia: Camera3D
var _ultima_pressao_ms: int = -100000
var _tempo_memoria: float = 0.0  # checagem periodica de pressao
var _fator_faixa_dinamico: float = 1.0  # draw acima do teto encolhe faixa
var _ticks_draw_acima: int = 0
var _ticks_draw_abaixo: int = 0
const MAX_TROCAS_SETOR_TICK: int = 24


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


var escritas_otim: int = 0  # QA perf onda 15


func definir_alvo(alvo: Node3D) -> void:
	# Perf (onda 15): alvo assentado nao revarre setor/
	# luz/sombra (atualizar_agora inteiro); o tick
	# periodico continua avaliando o movimento.
	if alvo == _alvo and escritas_otim > 0:
		return
	escritas_otim += 1
	_alvo = alvo
	atualizar_agora()


## Nível 0 Baixa, 1 Média, 2 Alta (o Config chama via sinal; manual ok).
## Na Automática, SUBIR de nível espera o pedido sustentado por
## TEMPO_NIVEL_AUTO_SUBIR (a escala cruzando o limiar do Config
## ligava/desligava faixa/sombra/partícula em ciclo); descer e
## manual aplicam na hora. O _process promove o pendente.
func definir_nivel(nivel: int) -> void:
	nivel = clampi(nivel, 0, 2)
	if _iniciado and nivel > _nivel and _config_automatica():
		if _nivel_pendente_auto != nivel:
			_nivel_pendente_auto = nivel
			_tempo_nivel_pendente = 0.0
		return
	_nivel_pendente_auto = -1
	_tempo_nivel_pendente = 0.0
	_aplicar_nivel(nivel)


func _aplicar_nivel(nivel: int) -> void:
	_nivel = clampi(nivel, 0, 2)
	_aplicar_objetos_casa()  # barato e vale mesmo antes do iniciar()
	if not _iniciado:
		return
	_aplicar_sombras()
	_aplicar_faixas()
	_aplicar_particulas()
	_aplicar_feixes()
	_aplicar_luzes()
	_aplicar_qualidade_audio()
	atualizar_agora()
	_avaliar_lods(true)


func _config_automatica() -> bool:
	var cfg: Node = get_node_or_null("/root/Config")
	return cfg != null and int(cfg.get("qualidade")) == 3


## Reaudita a cena (conteúdo novo montado, troca de era): recaptura a
## visibilidade base dos setores/luzes pra não ressuscitar o que a era
## escondeu, e inclui nós novos. Chunking roda de novo só em lote novo.
func _notification(que: int) -> void:
	# Pressao de memoria do iOS: solta pools/fila de aquecimento
	# antes do sistema matar o app (cache recria sob demanda).
	if que == NOTIFICATION_OS_MEMORY_WARNING:
		pressoes_memoria += 1
		# Caches de PCM/textura sao o peso residente (ate ~30MB
		# de audio): soltar so pools nao aliviava o iOS (onda 3).
		_soltar_caches(0.75, true)
		for pool: Variant in _pools.values():
			if pool.has_method("esvaziar_livres"):
				pool.call("esvaziar_livres")
		_fila_preaquecimento.clear()
		_rotulos_preaquecimento.clear()
		_amostras_frame_ms.clear()
		_indice_frame_ms = 0
		for i: int in range(_objetos_casa.size() - 1, -1, -1):
			if not is_instance_valid(_objetos_casa[i]["no"]):
				_objetos_casa.remove_at(i)


func reavaliar() -> void:
	if _raiz == null:
		return
	# Poda registros de nos mortos (troca de era/cena): sem isto as
	# listas cresciam e cada tick pagava is_instance_valid a toa.
	_malhas = _malhas.filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e["no"]))
	_particulas = _particulas.filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e["no"]))
	_luzes = _luzes.filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e["no"]))
	_setores = _setores.filter(func(e: Dictionary) -> bool:
		return is_instance_valid(e["no"]))
	# Referência morta não fica segurando registro entre eras/cenas.
	_personagens = _personagens.filter(
		func(e: Dictionary) -> bool: return is_instance_valid(e["raiz"]))
	_feixes = _feixes.filter(
		func(e: Dictionary) -> bool: return is_instance_valid(e["no"]))
	_auditar()
	# Direto no aplicar: reavaliar não cancela subida pendente da
	# Automática (o Config não reemite o mesmo nível pra rearmar).
	_aplicar_nivel(_nivel)


## Força a avaliação de setores/interior/luzes agora (cutscene, teleporte,
## harness de medição). Sem alvo, usa a câmera ativa do viewport.
func atualizar_agora() -> void:
	if not _iniciado:
		return
	_avaliar_orcamento_draw(int(Performance.get_monitor(
		Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var pos: Vector3 = _posicao_referencia()
	# Velocidade estimada do alvo p/ streaming preditivo: setor
	# avalia 0,5s a frente (teto 6m) — correr pelo quintal nao
	# chega antes do decorativo ligar.
	if _pos_anterior_setor != Vector3.INF:
		var dt: float = maxf(_tempo_desde_avaliacao, 0.05)
		_velocidade_alvo = (pos - _pos_anterior_setor) / dt
		# Onda 32: teleporte por quadrado, sem raiz.
		raizes_evitadas32 += 1
		if _velocidade_alvo.length_squared() > 64.0:
			_velocidade_alvo = Vector3.ZERO  # teleporte, nao corrida
	_pos_anterior_setor = pos
	_pos_ultima_avaliacao = pos
	_tempo_desde_avaliacao = 0.0
	_avaliar_interior(pos)
	_avaliar_setores(pos)
	_avaliar_sombras_distancia(pos)
	_aplicar_luzes()
	atualizar_audio_agora()


## Tick periodico (4x/s): parado (cutscene na casa, dialogo, menu
## sobre o mundo) setor/luz/sombra nao mudam — pular a varredura
## inteira e so espelhar o audio (ducking muda com o jogador
## parado!). Forca a cada 2 s pra mudanca externa (era/visible)
## nao ficar velha; andar 0,35 m reavalia na hora.
func _atualizar_periodico(delta: float) -> void:
	_tempo_desde_avaliacao += delta
	var pos: Vector3 = _posicao_referencia()
	if _tempo_desde_avaliacao < 2.0 \
			and pos.distance_squared_to(_pos_ultima_avaliacao) < 0.1225:
		avaliacoes_evitadas += 1
		atualizar_audio_agora()
		return
	atualizar_agora()


## Registra personagem pro LOD por distância+orçamento. `trocar(lod)` é
## chamado com "perto"|"medio"|"longe" quando a decisão muda (com
## histerese e intervalo mínimo — remontar malha não é de graça).
## prioridade maior = ganha o orçamento primeiro (Marley = 100).
func registrar_personagem(raiz_personagem: Node3D, prioridade: int, trocar: Callable) -> void:
	for entrada: Dictionary in _personagens:
		if entrada["raiz"] == raiz_personagem:
			# Perf (onda 17): mesmo registro nao reescreve;
			# prioridade nova reavalia o orcamento na hora
			# (antes so no tick, close-up atrasava).
			if int(entrada["prioridade"]) == prioridade \
					and (entrada["trocar"] as Callable) == trocar:
				return
			escritas_otim += 1
			entrada["prioridade"] = prioridade
			entrada["trocar"] = trocar
			_avaliar_lods(false)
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
	if distancia <= DIST_LOD_MEDIO[_nivel]:
		return "medio"
	if distancia <= DIST_LOD_DISTANTE[_nivel]:
		return "distante"
	return "longe"


## Modo cutscene/diálogo: foco (quem fala, pode trocar a cada fala) e
## protagonista em "perto", distância dos demais medida da câmera e
## orçamento de tris maior. Fora dela vale a política agressiva.
## Chamar com (false) ao voltar pro gameplay.
func definir_cutscene(ativa: bool, foco: Node3D = null) -> void:
	# Mesmo estado repetido (fala seguida do mesmo ator chamando
	# de novo) nao reavalia LOD: sort + varredura por nada.
	var foco_novo: Node3D = foco if ativa else null
	if ativa == _cutscene and foco_novo == _foco_cutscene:
		return
	var mudou_modo: bool = ativa != _cutscene
	_cutscene = ativa
	_foco_cutscene = foco_novo
	# Avaliar so na entrada/saida da cutscene: trocar o FOCO a
	# cada fala forcava rebuild de malha dos dois atores
	# (foco novo sobe, anterior desce) no frame da legenda —
	# medido 916ms num toggle na VM. Dentro da cutscene o foco
	# novo e so guardado: o tick de LOD (0,3s, com intervalo
	# minimo de 1s por personagem) promove o close-up sem
	# hitch no frame em que a legenda entra.
	if mudou_modo:
		# Sem forcar: primeira decisao (lod "") passa direto e
		# quem trocou ha <1s segura o LOD — entrada/saida de
		# cutscene nao paga rebuild em rajada (toggle medido
		# 471ms forcado na VM).
		_avaliar_lods(false)


## Fila de pré-aquecimento escalonado: 1 tarefa por intervalo, fora
## do momento crítico (menu, prólogo, tela preta). `rotulo` dedup —
## agendar o mesmo rótulo 2x executa 1x. A tarefa é um Callable sem
## argumentos (ex.: CorpoHumano.preaquecer.bind(opcoes)).
func agendar_preaquecimento(tarefa: Callable, rotulo: String = "") -> bool:
	if not tarefa.is_valid():
		return false
	if _fila_preaquecimento.size() >= TETO_FILA_PREAQUECIMENTO:
		return false
	if rotulo != "" and _rotulos_preaquecimento.has(rotulo):
		return false
	if rotulo != "":
		_rotulos_preaquecimento[rotulo] = true
	_fila_preaquecimento.append({"tarefa": tarefa, "rotulo": rotulo})
	return true


func pausar_preaquecimento(pausado: bool) -> void:
	# Perf (onda 16): pausa assentada nao conta escrita.
	if pausado == _preaquecimento_pausado and escritas_otim > 0:
		return
	escritas_otim += 1
	_preaquecimento_pausado = pausado


func fila_preaquecimento() -> int:
	return _fila_preaquecimento.size()


## Interior (casa do Marley, mercado): dentro dele, decorativo externo
## some. AABB em coordenadas do mundo.
func registrar_interior(caixa_mundo: AABB) -> void:
	# Perf (onda 16): interior ja registrado nao revarre o
	# mundo (montagem repetida da casa chamava de novo).
	if caixa_mundo in _interiores:
		return
	escritas_otim += 1
	_interiores.append(caixa_mundo)
	atualizar_agora()


## Força modo interior (cutscene) ou volta pro automático com -1.
func definir_modo_interior(modo: int) -> void:
	# Perf (onda 15): modo assentado nao revarre o mundo.
	var novo_modo: int = clampi(modo, -1, 1)
	if novo_modo == _modo_interior_manual and escritas_otim > 0:
		return
	escritas_otim += 1
	_modo_interior_manual = novo_modo
	atualizar_agora()


## Decorativo extra pro sistema de setores (além dos grupos conhecidos).
func _setor_registrado(no: Node3D) -> bool:
	return _setores_por_no.has(no)


func registrar_decorativo(no: Node3D) -> void:
	# Perf (onda 17): decorativo ja registrado nao revarre.
	if no == null or _setor_registrado(no):
		return
	escritas_otim += 1
	_registrar_setor(no)


## Casa maior (3 quartos/garagem/sala/quintal/cozinha): setor por
## comodo. Decorativo/detalhe de comodo nao-vizinho desliga mesmo
## perto em linha reta (atras de 2 paredes nao se ve; sem occlusion
## no Mobile desenhava). Vizinhos = comodos que se veem pela porta.
## Integracao: registrar_comodo("quarto1", AABB(...), ["corredor"])
## + registrar_no_comodo("quarto1", no) p/ cada decorativo/detalhe.
func registrar_comodo(nome: String, caixa_mundo: AABB,
		vizinhos: Array = []) -> int:
	for c: Dictionary in _comodos:
		if String(c["nome"]) == nome:
			# Perf (onda 17): comodo assentado nao reescreve.
			if c["caixa"] == caixa_mundo \
					and (c["vizinhos"] as Array) == vizinhos:
				return _comodos.size()
			escritas_otim += 1
			c["caixa"] = caixa_mundo
			c["vizinhos"] = vizinhos.duplicate()
			return _comodos.size()
	escritas_otim += 1
	_comodos.append({"nome": nome, "caixa": caixa_mundo,
		"vizinhos": vizinhos.duplicate()})
	return _comodos.size()


func registrar_no_comodo(nome: String, no: Node3D) -> void:
	if no == null:
		return
	# Perf (onda 17): mesmo no/comodo (remontagem da casa)
	# nao revarre o mundo inteiro por decorativo.
	if no.has_meta("otim_comodo") \
			and String(no.get_meta("otim_comodo")) == nome \
			and _setor_registrado(no):
		return
	escritas_otim += 1
	no.set_meta("otim_comodo", nome)
	_registrar_setor(no)
	atualizar_agora()


func comodo_atual() -> String:
	return _comodo_atual


func _comodo_de(pos: Vector3) -> String:
	# Histerese: fica no comodo atual ate sair da caixa+1m (porta
	# nao pisca setor dos dois lados a cada passo).
	for c: Dictionary in _comodos:
		if String(c["nome"]) == _comodo_atual \
				and (c["caixa"] as AABB).grow(1.0).has_point(pos):
			return _comodo_atual
	for c: Dictionary in _comodos:
		if (c["caixa"] as AABB).has_point(pos):
			return String(c["nome"])
	return ""


func _comodo_visivel(nome: String) -> bool:
	if nome == "" or _comodo_atual == "" or nome == _comodo_atual:
		return true
	for c: Dictionary in _comodos:
		if String(c["nome"]) == _comodo_atual:
			return (c["vizinhos"] as Array).has(nome)
	return true


## Orcamento da casa maior p/ log/QA: comodos, nos por comodo
## ativos/total, objetos pequenos, luzes e tetos do nivel.
func metricas_casa() -> Dictionary:
	var por_comodo: Dictionary = {}
	for s: Dictionary in _setores:
		if not is_instance_valid(s["no"]):
			continue
		var no := s["no"] as Node3D
		if no == null or not no.has_meta("otim_comodo"):
			continue
		var nome: String = String(no.get_meta("otim_comodo"))
		var reg: Dictionary = por_comodo.get(nome,
			{"ativos": 0, "total": 0})
		reg["total"] = int(reg["total"]) + 1
		if bool(s["ativo"]):
			reg["ativos"] = int(reg["ativos"]) + 1
		por_comodo[nome] = reg
	return {"comodos": _comodos.size(),
		"comodo_atual": _comodo_atual, "por_comodo": por_comodo,
		"objetos_casa": _objetos_casa.size(),
		"teto_luzes": TETO_LUZES[_nivel],
		"luzes_ativas": int(_relatorio.get("luzes_ativas", 0)),
		"teto_particulas": TETO_PARTICULAS[_nivel]}


## LOD de objeto pequeno da casa (livro, copo, enfeite, utensilio):
## some alem de `distancia_corte` (escalada pelo nivel: Baixa corta
## antes) com margem de 18% — a margem e a histerese do motor, sem
## piscar na fronteira ao andar pelo comodo. Objeto grande/estrutural
## NAO entra aqui (parede/movel continua sempre). Integracao: quem
## monta a casa registra os detalhes pequenos com corte ~6-10 m.
## Retorna quantos objetos estao registrados.
func registrar_objeto_casa(no: GeometryInstance3D,
		distancia_corte: float = 8.0) -> int:
	if no == null:
		return _objetos_casa.size()
	for entrada: Dictionary in _objetos_casa:
		if entrada["no"] == no:
			# Perf (onda 17): mesmo corte nao reaplica a
			# lista inteira (remontagem registrava tudo).
			# Onda 35: corte exato repetido nao paga
			# is_equal_approx na remontagem.
			if float(entrada["corte"]) == \
					maxf(distancia_corte, 1.0):
				intervalos_evitados35_static += 1
				return _objetos_casa.size()
			if is_equal_approx(float(entrada["corte"]),
					maxf(distancia_corte, 1.0)):
				return _objetos_casa.size()
			escritas_otim += 1
			entrada["corte"] = maxf(distancia_corte, 1.0)
			_aplicar_objetos_casa()
			return _objetos_casa.size()
	escritas_otim += 1
	_objetos_casa.append({"no": no,
		"corte": maxf(distancia_corte, 1.0)})
	_aplicar_objetos_casa()
	return _objetos_casa.size()


func _aplicar_objetos_casa() -> void:
	# Fator por nivel: detalhe pequeno e o primeiro a ceder na Baixa.
	# Onda 34: fator por match, sem Array por chamada.
	intervalos_evitados34_static += 1
	var fator: float = 1.0
	match _nivel:
		0:
			fator = 0.55
		1:
			fator = 0.8
	for i: int in range(_objetos_casa.size() - 1, -1, -1):
		if not is_instance_valid(_objetos_casa[i]["no"]):
			_objetos_casa.remove_at(i)
	for entrada: Dictionary in _objetos_casa:
		var no := entrada["no"] as GeometryInstance3D
		var corte: float = float(entrada["corte"]) * fator
		no.visibility_range_end = corte
		no.visibility_range_end_margin = corte * 0.18
		# 24h: sem FADE_SELF — ele joga objeto opaco pro passe
		# transparente (ordenacao+custo) so pra sumir livro/copo;
		# a margem de 18% ja e a histerese anti-pop.
		no.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


func objetos_casa_registrados() -> int:
	return _objetos_casa.size()


## Pool de rajadas de poeira da casa (sentar no sofa, mexer em
## caixa, bater tapete): sistemas pequenos pre-aquecidos e reusados,
## sem alocar GPUParticles no gesto. obter posiciona e dispara;
## devolver apaga e recicla. Integracao: encenacao chama
## obter_poeira_casa(pos) e devolve apos ~1 s (ou no fim do gesto).
func criar_pool_poeira_casa(maximo: int = 6) -> Pool:
	if _pool_poeira_casa != null:
		return _pool_poeira_casa
	_pool_poeira_casa = criar_pool("poeira_casa", func() -> Node:
		var efeito: GPUParticles3D = criar_efeito("poeira", null, true)
		efeito.amount = 18  # rajada domestica, nao nuvem de rua
		efeito.lifetime = 1.1
		return efeito, maxi(maximo, 1))
	_pool_poeira_casa.preaquecer(mini(maxi(maximo, 1), 4))
	return _pool_poeira_casa


func obter_poeira_casa(posicao: Vector3) -> GPUParticles3D:
	var pool: Pool = criar_pool_poeira_casa()
	var efeito := pool.obter() as GPUParticles3D
	if efeito == null:
		return null
	efeito.global_position = posicao
	efeito.restart()
	return efeito


func devolver_poeira_casa(efeito: GPUParticles3D) -> bool:
	if _pool_poeira_casa == null or efeito == null:
		return false
	return _pool_poeira_casa.devolver(efeito)


## 461: andares da casa de 2 pisos: decorativo com meta
## "otim_andar" de andar nao-vizinho desliga (2o andar nao desenha
## visto do terreo fechado e vice-versa; escada = andares vizinhos
## por sobreposicao de faixa Y na registrar).
func registrar_andar(nome: String, y_min: float, y_max: float) -> int:
	for a: Dictionary in _andares:
		if String(a["nome"]) == nome:
			# Perf (onda 17): andar assentado nao reescreve.
			# Onda 35: faixa exata repetida idem.
			if float(a["y_min"]) == minf(y_min, y_max) \
					and float(a["y_max"]) == maxf(y_min, y_max):
				intervalos_evitados35_static += 1
				return _andares.size()
			if is_equal_approx(float(a["y_min"]),
					minf(y_min, y_max)) \
					and is_equal_approx(float(a["y_max"]),
					maxf(y_min, y_max)):
				return _andares.size()
			escritas_otim += 1
			a["y_min"] = minf(y_min, y_max)
			a["y_max"] = maxf(y_min, y_max)
			return _andares.size()
	escritas_otim += 1
	_andares.append({"nome": nome, "y_min": minf(y_min, y_max),
		"y_max": maxf(y_min, y_max)})
	return _andares.size()


func registrar_no_andar(nome: String, no: Node3D) -> void:
	if no == null:
		return
	# Perf (onda 17): idem registrar_no_comodo.
	if no.has_meta("otim_andar") \
			and String(no.get_meta("otim_andar")) == nome \
			and _setor_registrado(no):
		return
	escritas_otim += 1
	no.set_meta("otim_andar", nome)
	_registrar_setor(no)
	atualizar_agora()


func andar_atual() -> String:
	return _andar_atual


func _andar_de(pos: Vector3) -> String:
	for a: Dictionary in _andares:
		if pos.y >= float(a["y_min"]) and pos.y <= float(a["y_max"]):
			return String(a["nome"])
	return _andar_atual


func _andar_visivel(nome: String) -> bool:
	if nome == "" or _andar_atual == "" or nome == _andar_atual:
		return true
	# Vizinho = faixas Y encostam/sobrepoem (escada/patamar).
	var atual: Dictionary = {}
	var outro: Dictionary = {}
	for a: Dictionary in _andares:
		if String(a["nome"]) == _andar_atual:
			atual = a
		if String(a["nome"]) == nome:
			outro = a
	if atual.is_empty() or outro.is_empty():
		return true
	return float(outro["y_min"]) <= float(atual["y_max"]) + 0.6 \
		and float(atual["y_min"]) <= float(outro["y_max"]) + 0.6


## 462: portal/porta entre comodos: comodo vizinho so conta como
## visivel com a porta aberta ou o jogador perto dela (porta
## fechada da garagem nao mantem a garagem desenhando).
func registrar_portal(comodo_a: String, comodo_b: String,
		pos: Vector3, aberto: bool = true) -> int:
	# Onda 17: remontar a casa registrava o mesmo portal de
	# novo; o duplicado velho (aberto) continuava permitindo
	# o comodo vizinho depois de fechar a porta, e
	# definir_portal_aberto so atualizava o primeiro.
	for portal: Dictionary in _portais:
		if (String(portal["a"]) == comodo_a \
				and String(portal["b"]) == comodo_b) or \
				(String(portal["a"]) == comodo_b \
				and String(portal["b"]) == comodo_a):
			if portal["pos"] == pos \
					and bool(portal["aberto"]) == aberto:
				return _portais.size()
			escritas_otim += 1
			portal["pos"] = pos
			portal["aberto"] = aberto
			atualizar_agora()
			return _portais.size()
	escritas_otim += 1
	_portais.append({"a": comodo_a, "b": comodo_b, "pos": pos,
		"aberto": aberto})
	return _portais.size()


func definir_portal_aberto(comodo_a: String, comodo_b: String,
		aberto: bool) -> bool:
	for portal: Dictionary in _portais:
		if (String(portal["a"]) == comodo_a \
				and String(portal["b"]) == comodo_b) or \
				(String(portal["a"]) == comodo_b \
				and String(portal["b"]) == comodo_a):
			# Perf (onda 16): portal assentado nao revarre.
			if bool(portal["aberto"]) == aberto \
					and escritas_otim > 0:
				return true
			escritas_otim += 1
			portal["aberto"] = aberto
			atualizar_agora()
			return true
	return false


func _portal_permite(nome: String, pos: Vector3) -> bool:
	var tem_portal: bool = false
	for portal: Dictionary in _portais:
		var liga: bool = (String(portal["a"]) == _comodo_atual \
			and String(portal["b"]) == nome) or \
			(String(portal["b"]) == _comodo_atual \
			and String(portal["a"]) == nome)
		if not liga:
			continue
		tem_portal = true
		if bool(portal["aberto"]) or pos.distance_to(
				portal["pos"] as Vector3) < 2.2:
			return true
	return not tem_portal


## 465: corte de LOD por tamanho angular: objeto de 10cm some a
## ~4m, movel de 1m fica ate 30m (formula unica p/ casa/rua).
static func corte_por_tamanho(tamanho_m: float, nivel: int) -> float:
	var base: float = clampf(maxf(tamanho_m, 0.02) * 34.0, 3.0, 42.0)
	# Onda 31: fator por match, sem Array por chamada.
	intervalos_evitados31_static += 1
	match clampi(nivel, 0, 2):
		0:
			return base * 0.55
		1:
			return base * 0.8
		_:
			return base


## 466: orcamento de draw calls por nivel (iPhone 13) + leitura.
static func orcamento_draw_calls(nivel: int) -> int:
	intervalos_evitados31_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 260
		1:
			return 380
		_:
			return 520


## Onda 5: tetos de CPU por nivel que o gameplay/camera leem
## daqui (fonte unica — nada de numero solto em cada frente).
## Scan de interacao do capitulo (pickups/suprimentos/escalada):
## Baixa 6-7x/s, Media ~12x/s, Alta todo frame. O botao forca
## varredura no toque, entao o prompt nunca atrasa a acao.
static func intervalo_scan_interacao(nivel: int) -> float:
	intervalos_evitados31_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.15
		1:
			return 0.08
		_:
			return 0.0


## Sistemas lentos (necessidades/contaminacao/saude gradual):
## acumulam delta e rodam na taxa do nivel com o total exato —
## mesmo efeito, menos chamadas por frame na Baixa/Media.
static func intervalo_sistemas_lentos(nivel: int) -> float:
	intervalos_evitados31_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.25
		1:
			return 0.1
		_:
			return 0.0


## Subpasso maximo do steering do Kaick (cada subpasso sonda a
## capsula na fisica): Baixa aceita passo maior, Alta mantem o
## fino de sempre. O teto de 0,5s por frame nao muda.
static func subpasso_kaick(nivel: int) -> float:
	# Onda 32: tabela por match, sem Array por chamada.
	intervalos_evitados32_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.05
		1:
			return 0.04
		_:
			return 0.033


## Tolerancia (m) do cache da varredura final da camera: pose
## dentro disto da ultima varredura livre nao paga cast_motion
## de novo. Baixa tolera 3cm (esfera de 24cm ja provou o
## caminho), Media/Alta mantem os 2cm de sempre.
static func tolerancia_cache_camera(nivel: int) -> float:
	# Onda 29: tabela por match — o literal [..] alocava
	# um Array novo a cada chamada (varredura da camera
	# pede todo frame).
	intervalos_evitados29_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.03
		_:
			return 0.02


## Onda 6: scan do prompt de inspecao na exploracao da casa
## (grupo inspecionaveis_casa). Era 0,12s fixo; Baixa varre
## menos (mover/virar forca na hora), Alta responde antes.
static func intervalo_scan_inspecao(nivel: int) -> float:
	# Onda 30: tabela por match, sem Array por chamada.
	intervalos_evitados30_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.18
		1:
			return 0.12
		_:
			return 0.06


## Multiplicadores sintomas x carga x necessidades -> player:
## era 0,2s fixo; Baixa 0,34s (transicao suave e do player),
## Alta 0,1s (resposta fina de mira/velocidade).
static func intervalo_mult_sistemas(nivel: int) -> float:
	intervalos_evitados30_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.34
		1:
			return 0.2
		_:
			return 0.1


## Conferencia da arma na mao (sobrevive a rebuild de LOD):
## era 1x/s fixo; Baixa 0,5x/s, Media/Alta mantem 1x/s.
static func intervalo_arma_mao(nivel: int) -> float:
	# Onda 32: tabela por match, sem Array por chamada.
	intervalos_evitados32_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 2.0
		1:
			return 1.0
		_:
			return 1.0


## Varredura final da camera em pose assentada com braco
## encurtado (parede perto, dialogo parado): re-varrer so a
## cada intervalo do nivel se a pose nao saiu da tolerancia
## dobrada — cast_motion nao e custo fixo do dialogo.
static func intervalo_varredura_camera(nivel: int) -> float:
	# Onda 29: idem tolerancia_cache_camera, sem Array.
	intervalos_evitados29_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.25
		1:
			return 0.12
		_:
			return 0.0


## Onda 7: andar da casa na exploracao (terreo/2o andar
## assentados). Era varredura todo frame; escada e mudanca
## de altura varrem na hora no gameplay, entao o limite de
## pitch nunca atrasa — so o assentado economiza.
static func intervalo_andar_casa(nivel: int) -> float:
	intervalos_evitados30_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.3
		1:
			return 0.18
		_:
			return 0.08


## Conferencia do tamanho do viewport na camera (FOV por
## aspecto): rotacao/resize e raro, ler o rect todo frame
## nao. Alta confere mais seguido, Baixa respira.
static func intervalo_viewport_camera(nivel: int) -> float:
	# Onda 32: tabela por match, sem Array por chamada.
	intervalos_evitados32_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.5
		1:
			return 0.3
		_:
			return 0.15


## Alcance da lanterna de peito por nivel: Baixa feixe
## mais curto (menos pixels iluminados no tile), Alta
## mantem os 15m de sempre. Angulo nao muda (leitura).
static func alcance_lanterna(nivel: int) -> float:
	# Onda 32: tabela por match, sem Array por chamada.
	intervalos_evitados32_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 11.0
		1:
			return 13.0
		_:
			return 15.0


## Onda 8: prompt da exploracao da casa (jantar/cafe/
## janela/examinar) recalculado na taxa do nivel; mover
## de verdade recalcula na hora no gameplay, entao o
## botao nunca atrasa — so o parado economiza.
static func intervalo_prompt_casa(nivel: int) -> float:
	intervalos_evitados30_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.2
		1:
			return 0.12
		_:
			return 0.0


## Onda 9: luz de destaque da inspecao acompanhando a
## peca na mao; foco da camera segue todo frame (leitura),
## so a escrita da posicao da luz respira na Baixa/Media.
static func intervalo_luz_inspecao(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.12
		1:
			return 0.06
		_:
			return 0.0


## Onda 10: transform do celular na mao (leitura dos
## ossos do pulso/dedos) na taxa do nivel; brilho e
## transicao pra mesa seguem todo frame no gameplay.
static func intervalo_celular_mao(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.033
		1:
			return 0.016
		_:
			return 0.0


## Onda 11: amplitude da boca (envelope da voz) escrita
## na taxa do nivel; o bin anda pelo relogio real no
## gameplay, so a escrita no corpo respira na Baixa/Media.
static func intervalo_boca_amplitude(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.04
		1:
			return 0.02
		_:
			return 0.0


## Onda 12: emissao da tela do celular (brilho da
## notificacao) escrita na taxa do nivel; o brilho decai
## pelo relogio real no gameplay, so a escrita no
## material respira na Baixa/Media.
static func intervalo_brilho_celular(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.05
		1:
			return 0.025
		_:
			return 0.0


## Onda 13: escrita do material do flicker da TV
## (interferencia) na taxa do nivel; o tempo do flicker
## anda pelo relogio real no gameplay, so a escrita
## respira na Baixa/Media.
static func intervalo_flicker_tv(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.05
		1:
			return 0.025
		_:
			return 0.0


## Onda 14: escrita da energia da luz de preenchimento
## do rosto na taxa do nivel; a transicao anda pelo
## delta acumulado no gameplay, so a escrita respira
## na Baixa/Media (olho adaptando nao pede 60 Hz).
static func intervalo_luz_rosto(nivel: int) -> float:
	# Onda 33: tabela por match, sem Array por chamada.
	intervalos_evitados33_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.05
		1:
			return 0.025
		_:
			return 0.0


## Tabela unica dos tetos por nivel (Baixa/Media/Alta) p/ QA,
## log e suporte: o que cada nivel realmente limita, num lugar so.
static func tabela_niveis() -> Array:
	var tabela: Array = []
	for nivel: int in 3:
		tabela.append({
			"nivel": nivel,
			"raio_setor_m": RAIO_SETOR[nivel],
			"fator_faixa": FATOR_FAIXA[nivel],
			"teto_particulas": TETO_PARTICULAS[nivel],
			"ratio_particulas": RATIO_PARTICULAS[nivel],
			"dist_particulas_m": DIST_PARTICULAS[nivel],
			"teto_luzes": TETO_LUZES[nivel],
			"teto_sombras_luz": TETO_SOMBRAS_LUZ[nivel],
			"lod_perto_m": DIST_LOD_PERTO[nivel],
			"lod_medio_m": DIST_LOD_MEDIO[nivel],
			"lod_distante_m": DIST_LOD_DISTANTE[nivel],
			"orcamento_tris_personagens": ORCAMENTO_TRIS[nivel],
			"orcamento_tris_cutscene": ORCAMENTO_TRIS_CUTSCENE[nivel],
			"sombra_personagem_m": DIST_SOMBRA_PERSONAGEM[nivel],
			"sombra_detalhe_m": DIST_SOMBRA_DETALHE[nivel],
			"orcamento_draw_calls": orcamento_draw_calls(nivel),
			"scan_interacao_s": intervalo_scan_interacao(nivel),
			"sistemas_lentos_s": intervalo_sistemas_lentos(nivel),
			"subpasso_kaick_s": subpasso_kaick(nivel),
			"cache_camera_m": tolerancia_cache_camera(nivel),
			"scan_inspecao_s": intervalo_scan_inspecao(nivel),
			"mult_sistemas_s": intervalo_mult_sistemas(nivel),
			"arma_mao_s": intervalo_arma_mao(nivel),
			"varredura_camera_s": intervalo_varredura_camera(nivel),
			"andar_casa_s": intervalo_andar_casa(nivel),
			"viewport_camera_s": intervalo_viewport_camera(nivel),
			"alcance_lanterna_m": alcance_lanterna(nivel),
			"prompt_casa_s": intervalo_prompt_casa(nivel),
			"luz_inspecao_s": intervalo_luz_inspecao(nivel),
			"celular_mao_s": intervalo_celular_mao(nivel),
			"boca_amplitude_s": intervalo_boca_amplitude(nivel),
			"brilho_celular_s": intervalo_brilho_celular(nivel),
			"flicker_tv_s": intervalo_flicker_tv(nivel),
			"luz_rosto_s": intervalo_luz_rosto(nivel),
		})
	return tabela


## Orcamento de draw calls com dente (24h): acima do teto do
## nivel por 3 ticks seguidos, a faixa de visibilidade encolhe
## 15% (min 0,55x) ate caber; folgado por 8 ticks, devolve
## devagar. Sem isso o teto era so diagnostico e cena pesada
## travava igual nos tres niveis. Chamado do tick de setor com
## o monitor real; QA chama direto com numero simulado.
func _avaliar_orcamento_draw(draw_calls: int) -> float:
	var teto: int = orcamento_draw_calls(_nivel)
	if draw_calls > teto:
		_ticks_draw_acima += 1
		_ticks_draw_abaixo = 0
		if _ticks_draw_acima >= 3 and _fator_faixa_dinamico > 0.55:
			_ticks_draw_acima = 0
			_fator_faixa_dinamico = maxf(
				_fator_faixa_dinamico * 0.85, 0.55)
			_aplicar_faixas()
	elif draw_calls < int(float(teto) * 0.7):
		_ticks_draw_abaixo += 1
		_ticks_draw_acima = 0
		if _ticks_draw_abaixo >= 8 and _fator_faixa_dinamico < 1.0:
			_ticks_draw_abaixo = 0
			_fator_faixa_dinamico = minf(
				_fator_faixa_dinamico * 1.08, 1.0)
			_aplicar_faixas()
	else:
		_ticks_draw_acima = 0
		_ticks_draw_abaixo = 0
	return _fator_faixa_dinamico


## Solta caches residentes sob pressao: audio (voz+sons, com
## trilha/violino protegidos) e, no aviso do iOS, tambem
## texturas/materiais do visual (recriam sob demanda; nos
## vivos seguram a propria referencia).
func _soltar_caches(fracao: float, incluir_visual: bool) -> int:
	var liberados: int = 0
	var audio_script: GDScript = load(
		"res://scripts/audio_sintetico.gd")
	if audio_script != null:
		liberados += int(Callable(audio_script,
			"liberar_memoria").call(fracao))
	if incluir_visual:
		var visual_script: GDScript = load("res://scripts/visual.gd")
		if visual_script != null:
			Callable(visual_script, "limpar_cache").call()
	return liberados


## 467: pressao de memoria sob demanda (sem esperar o iOS):
## acima do limite, pools encolhem com cooldown de 10s.
func avaliar_pressao_memoria(limite_mb: float = 420.0) -> bool:
	var agora: int = Time.get_ticks_msec()
	if agora - _ultima_pressao_ms < 10000:
		return false
	var mb: float = Performance.get_monitor(
		Performance.MEMORY_STATIC) / 1048576.0
	if mb < limite_mb:
		return false
	_ultima_pressao_ms = agora
	pressoes_memoria += 1
	_soltar_caches(0.5, false)
	for pool: Variant in _pools.values():
		if pool.has_method("reduzir_para"):
			pool.call("reduzir_para", 2)
		elif pool.has_method("esvaziar_livres"):
			pool.call("esvaziar_livres")
	return true


## 468: pre-aquecimento com prioridade (casa antes de rua): fila
## ordenada, dedup por rotulo continua valendo.
func agendar_preaquecimento_prioritario(tarefa: Callable,
		rotulo: String, prioridade: int) -> bool:
	if not agendar_preaquecimento(tarefa, rotulo):
		return false
	var item: Dictionary = _fila_preaquecimento.pop_back()
	item["prioridade"] = prioridade
	var pos_ins: int = _fila_preaquecimento.size()
	for i: int in _fila_preaquecimento.size():
		if prioridade > int(_fila_preaquecimento[i].get(
				"prioridade", 0)):
			pos_ins = i
			break
	_fila_preaquecimento.insert(pos_ins, item)
	return true


## 470: sol nao projeta sombra dentro da casa a noite (passe
## inteiro economizado no prologo); fora, restaura a base.
func registrar_sol_interior(sol: DirectionalLight3D) -> void:
	_sol_interior = sol
	if sol != null:
		_sol_sombra_base = sol.shadow_enabled
	_aplicar_sol_interior()


func _aplicar_sol_interior() -> void:
	if _sol_interior != null and is_instance_valid(_sol_interior):
		_sol_interior.shadow_enabled = _sol_sombra_base \
			and not _dentro_interior


## 472: diagnostico de gargalo: uso%% de cada orcamento, ordenado
## do mais apertado pro folgado (log/QA, sem efeito colateral).
func diagnostico_gargalo() -> Array:
	var m: Dictionary = metricas()
	var itens: Array = [
		{"recurso": "luzes", "uso_pct": 100.0
			* float(m["luzes_ativas"]) / maxf(float(m["teto_luzes"]), 1.0)},
		{"recurso": "particulas", "uso_pct": 100.0
			* float(m["particulas_emitindo_est"])
			/ maxf(float(m["teto_particulas"]), 1.0)},
		{"recurso": "draw_calls", "uso_pct": 100.0
			* float(m["draw_calls"])
			/ float(orcamento_draw_calls(_nivel))},
		{"recurso": "setores", "uso_pct": 100.0
			* float(m["setores_ativos"])
			/ maxf(float(m["setores_total"]), 1.0)},
	]
	itens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["uso_pct"]) > float(b["uso_pct"]))
	return itens


## O que a auditoria fez (pra log/coordenador conferir).
func relatorio() -> Dictionary:
	return _relatorio.duplicate()


# ================================================================ ÁUDIO
## Ligação do orçamento de vozes + zona do farol (Frente V, ver
## cabeçalho). Os nós de áudio são filhos da raiz auditada com nome
## fixo (criar_ambiente_cidade/criar_sons_espaciais do
## audio_sintetico); achar por nome evita depender de referência que
## só o gameplay tem. Cache com validade: cena recarregada libera os
## nós e a próxima procura acha os novos.
func _nos_audio() -> void:
	if _raiz == null:
		return
	if _audio_ambiente == null or not is_instance_valid(_audio_ambiente):
		_audio_ambiente = _raiz.get_node_or_null("AmbienteCidade")
	if _audio_sons == null or not is_instance_valid(_audio_sons):
		_audio_sons = _raiz.get_node_or_null("SonsEspaciais")


## Qualidade manda nas vozes: eventos do ambiente 1/2/3 e pool
## espacial 4/6/8 (Baixa/Média/Alta). Chamado de definir_nivel —
## cobre o nível inicial (iniciar) e toda troca do Config, inclusive
## a Automática mudando de faixa.
func _aplicar_qualidade_audio() -> void:
	_nos_audio()
	if _audio_ambiente != null \
			and _audio_ambiente.has_method("definir_qualidade"):
		_audio_ambiente.call("definir_qualidade", _nivel)
	if _audio_sons != null and _audio_sons.has_method("definir_qualidade"):
		_audio_sons.call("definir_qualidade", _nivel)


## Tick da ligação (4x/s pelo atualizar_agora do setor; chamar na mão
## força): espelha o ducking de diálogo no pool espacial e mantém a
## área "farol" enquanto o alvo está na zona x>50,z>12 da era depois.
## O gameplay mapeia essa zona pra "canal" e só chama
## definir_era_area quando a chave muda, então: entrar na zona troca
## canal->farol aqui e nada pisa de volta; sair pra outra área muda a
## chave lá e o gameplay manda; sair da zona mas continuar em "canal"
## (z>16, x<=50) não muda chave lá, então a volta farol->canal é
## daqui. Na era antes nunca mexe (prólogo é casa/rua do gameplay).
func atualizar_audio_agora() -> void:
	if not _iniciado:
		return
	_nos_audio()
	if _audio_ambiente == null \
			or not _audio_ambiente.has_method("estado"):
		return
	var est: Dictionary = _audio_ambiente.call("estado")
	# Ducking: o gameplay já chama definir_dialogo no ambiente; o
	# pool espacial segue o mesmo estado (-4 dB sob fala).
	var dialogo: bool = bool(est.get("dialogo", false))
	if dialogo != _audio_ducking:
		_audio_ducking = dialogo
		if _audio_sons != null \
				and _audio_sons.has_method("definir_ducking"):
			_audio_sons.call("definir_ducking", dialogo)
	if not bool(est.get("tem_alvo", false)) \
			or bool(est.get("antes", true)) \
			or not _audio_ambiente.has_method("definir_era_area"):
		_audio_zona_farol = false
		return
	var pos: Vector3 = _posicao_referencia()
	_audio_zona_farol = pos.x > 50.0 and pos.z > 12.0
	var area: String = String(est.get("area", ""))
	if _audio_zona_farol and area == "canal":
		_audio_ambiente.call("definir_era_area", false, "farol")
	elif not _audio_zona_farol and area == "farol":
		_audio_ambiente.call("definir_era_area", false, "canal")


## Estado da ligação pra log/QA (sem efeito colateral além de achar
## os nós): nível aplicado, tetos de voz, ducking e zona do farol.
func estado_audio() -> Dictionary:
	_nos_audio()
	var resultado: Dictionary = {"nivel": _nivel,
		"ambiente": _audio_ambiente != null,
		"sons": _audio_sons != null,
		"ducking": _audio_ducking,
		"zona_farol": _audio_zona_farol}
	if _audio_ambiente != null and _audio_ambiente.has_method("estado"):
		var est: Dictionary = _audio_ambiente.call("estado")
		resultado["area"] = String(est.get("area", ""))
		resultado["antes"] = bool(est.get("antes", true))
		resultado["teto_eventos"] = int(est.get("teto_eventos", -1))
	if _audio_sons != null and _audio_sons.has_method("estado"):
		var est_sons: Dictionary = _audio_sons.call("estado")
		resultado["teto_espacial"] = int(est_sons.get("teto", -1))
		resultado["duck_db"] = float(est_sons.get("duck_db", 0.0))
	return resultado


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
	## Adaptador do core/pool.gd p/ nós da cena: o núcleo cuida de
	## reuso LIFO, devolução dupla/estranha recusada e capacidade;
	## aqui ficam só pai/visible/process_mode/partículas.
	extends RefCounted
	var _nucleo: RefCounted  # core/pool.gd
	var _dono: Node

	func configurar(dono: Node, fabrica: Callable, maximo: int) -> void:
		_dono = dono
		_nucleo = PoolCore.new(fabrica,
			func(no: Node) -> void: _ao_pegar(no),
			func(no: Node) -> void: _ao_devolver(no),
			maxi(maximo, 1))

	func _ao_pegar(no: Node) -> void:
		if no.get_parent() == null:
			_dono.add_child(no)
		no.process_mode = Node.PROCESS_MODE_INHERIT
		if no is Node3D:
			(no as Node3D).visible = true
		if no is GPUParticles3D:
			(no as GPUParticles3D).restart()

	func _ao_devolver(no: Node) -> void:
		if no.get_parent() == null:
			_dono.add_child(no)
		no.process_mode = Node.PROCESS_MODE_DISABLED
		if no is Node3D:
			(no as Node3D).visible = false
		if no is GPUParticles3D:
			(no as GPUParticles3D).emitting = false

	func preaquecer(quantidade: int) -> void:
		_nucleo.preaquecer(quantidade)

	func obter() -> Node:
		return _nucleo.pegar() as Node

	## false = devolução dupla ou nó estranho (core/pool recusa).
	func devolver(no: Node) -> bool:
		if no == null or not is_instance_valid(no):
			return false
		return bool(_nucleo.devolver(no))

	func esvaziar_livres() -> void:
		_nucleo.esvaziar()

	func livres() -> int:
		return int(_nucleo.disponiveis())

	func em_uso() -> int:
		return int(_nucleo.em_uso())

	func estatisticas() -> Dictionary:
		return _nucleo.estatisticas() as Dictionary


# ================================================================ EFEITOS
## Orçamento base por tipo (amount na Alta; o ratio do nível e o teto
## global TETO_PARTICULAS cortam por cima — ninguém estoura sozinho):
## poeira 48 / fumaca 40 / fogo 64 / folhas 36 / cinzas 40. Somando
## um de cada: 228 na Alta, ~160 na Média, ~80 na Baixa — dentro dos
## tetos 800/450/220 com folga pra poeira de passo/impacto em pool.
const EFEITO_AMOUNT: Dictionary = {"poeira": 26, "fumaca": 40,
	"fogo": 64, "folhas": 36, "cinzas": 40}
const EFEITO_FAIXA: Dictionary = {"poeira": 55.0, "fumaca": 70.0,
	"fogo": 60.0, "folhas": 48.0, "cinzas": 42.0}


## Textura radial suave compartilhada (halo de partícula sem asset).
func _textura_radial() -> ImageTexture:
	if _textura_particula != null:
		return _textura_particula
	var lado: int = 64
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	for y: int in lado:
		for x: int in lado:
			var d: float = Vector2(float(x) - 31.5, float(y) - 31.5) \
				.length() / 31.5
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_textura_particula = ImageTexture.create_from_image(img)
	return _textura_particula


## Cria um sistema de partículas do tipo dado, já orçado e registrado
## (setor + teto global). `pai` padrão é este nó; passar o emissor da
## cena (fogueira, copa, vala) posiciona no mundo. `rajada` = one-shot
## explosivo (poeira de impacto/pouso/escombro caindo) pra usar com
## criar_pool: obter() dá restart(), devolver() apaga.
## Tipos: poeira (suspensa, deriva lenta), fumaca (coluna que sobe),
## fogo (chama aditiva rápida), folhas (vento lateral, caixa larga),
## cinzas (caindo devagar sobre a cidade depois).
func criar_efeito(tipo: String, pai: Node3D = null,
		rajada: bool = false) -> GPUParticles3D:
	var t: String = tipo if EFEITO_AMOUNT.has(tipo) else "poeira"
	var p := GPUParticles3D.new()
	p.name = "Efeito_" + t
	p.set_meta("efeito_tipo", t)
	p.set_meta("rotulo", "efeito_" + t)
	p.amount = int(EFEITO_AMOUNT[t])
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = minf(float(EFEITO_FAIXA[t]),
		DIST_PARTICULAS[_nivel])
	p.visibility_range_end_margin = p.visibility_range_end * 0.1
	p.local_coords = false  # partícula fica no mundo se o emissor anda
	p.add_to_group("particulas")
	var processo := ParticleProcessMaterial.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _textura_radial()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var rampa := Gradient.new()
	match t:
		"fumaca":
			p.lifetime = 4.5
			processo.emission_shape = \
				ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			processo.emission_sphere_radius = 0.55
			processo.direction = Vector3(0.12, 1, 0.05)
			processo.spread = 14.0
			processo.initial_velocity_min = 0.45
			processo.initial_velocity_max = 0.8
			processo.gravity = Vector3(0.06, 0.10, 0)
			processo.scale_min = 0.7
			processo.scale_max = 1.3
			rampa.set_color(0, Color(0.16, 0.15, 0.14, 0.34))
			rampa.set_color(1, Color(0.30, 0.29, 0.28, 0.0))
		"fogo":
			p.lifetime = 0.85
			processo.emission_shape = \
				ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			processo.emission_sphere_radius = 0.4
			processo.direction = Vector3(0, 1, 0)
			processo.spread = 18.0
			processo.initial_velocity_min = 1.1
			processo.initial_velocity_max = 1.9
			processo.gravity = Vector3(0, 0.6, 0)
			processo.scale_min = 0.35
			processo.scale_max = 0.7
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			rampa.set_color(0, Color(1.0, 0.72, 0.25, 0.85))
			rampa.add_point(0.55, Color(0.92, 0.32, 0.08, 0.5))
			rampa.set_color(1, Color(0.35, 0.05, 0.02, 0.0))
		"folhas":
			p.lifetime = 6.0
			processo.emission_shape = \
				ParticleProcessMaterial.EMISSION_SHAPE_BOX
			processo.emission_box_extents = Vector3(11, 2.2, 11)
			processo.direction = Vector3(1, -0.12, 0.25)
			processo.spread = 32.0
			processo.initial_velocity_min = 0.8
			processo.initial_velocity_max = 1.7
			processo.gravity = Vector3(0.25, -0.32, 0.06)
			processo.angular_velocity_min = -160.0
			processo.angular_velocity_max = 160.0
			processo.scale_min = 0.10
			processo.scale_max = 0.2
			rampa.set_color(0, Color(0.42, 0.40, 0.18, 0.9))
			rampa.set_color(1, Color(0.50, 0.36, 0.14, 0.55))
		"cinzas":
			p.lifetime = 5.5
			processo.emission_shape = \
				ParticleProcessMaterial.EMISSION_SHAPE_BOX
			processo.emission_box_extents = Vector3(9, 3.0, 9)
			processo.direction = Vector3(0.3, -1, 0.1)
			processo.spread = 20.0
			processo.initial_velocity_min = 0.22
			processo.initial_velocity_max = 0.45
			processo.gravity = Vector3(0.05, -0.06, 0)
			processo.scale_min = 0.05
			processo.scale_max = 0.11
			rampa.set_color(0, Color(0.75, 0.73, 0.70, 0.75))
			rampa.set_color(1, Color(0.55, 0.53, 0.50, 0.35))
		_:  # poeira
			p.lifetime = 2.8
			processo.emission_shape = \
				ParticleProcessMaterial.EMISSION_SHAPE_BOX
			processo.emission_box_extents = Vector3(3.2, 0.5, 3.2)
			processo.direction = Vector3(0.5, 0.35, 0.15)
			processo.spread = 38.0
			processo.initial_velocity_min = 0.18
			processo.initial_velocity_max = 0.5
			processo.gravity = Vector3(0.04, -0.03, 0)
			# Print 00:53: quad de 1m virava bolha branca na sala.
			processo.scale_min = 0.10
			processo.scale_max = 0.26
			rampa.set_color(0, Color(0.72, 0.64, 0.52, 0.10))
			rampa.set_color(1, Color(0.72, 0.64, 0.52, 0.0))
	var rampa_tex := GradientTexture1D.new()
	rampa_tex.gradient = rampa
	processo.color_ramp = rampa_tex
	p.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = mat
	p.draw_pass_1 = quad
	if rajada:
		p.one_shot = true
		p.explosiveness = 0.88
		p.emitting = false
	# AABB de visibilidade justa (emissão + deriva), igual à auditoria.
	var extents := Vector3.ONE
	if processo.emission_shape == \
			ParticleProcessMaterial.EMISSION_SHAPE_BOX:
		extents = processo.emission_box_extents
	elif processo.emission_shape == \
			ParticleProcessMaterial.EMISSION_SHAPE_SPHERE:
		extents = Vector3.ONE * processo.emission_sphere_radius
	var deriva: float = processo.initial_velocity_max * p.lifetime \
		+ processo.gravity.length() * p.lifetime * p.lifetime * 0.5
	var meia: Vector3 = extents + Vector3.ONE * (deriva + 0.5)
	p.visibility_aabb = AABB(-meia, meia * 2.0)
	var destino: Node = pai if pai != null else self
	destino.add_child(p)
	if _iniciado:
		_particulas.append({"no": p,
			"faixa_base": float(EFEITO_FAIXA[t]),
			"emitindo_base": not rajada})
		_registrar_setor(p)
		_aplicar_particulas()
		_relatorio["particulas_gerenciadas"] = _particulas.size()
	return p


## Reaplica ratio/teto de partículas sem reauditar a cena: pra quem
## ajusta `amount` de um efeito depois de criar_efeito (o mundo
## espalha vários e calibra cada um) não pagar uma auditoria inteira
## só pra conta do orçamento fechar.
func reaplicar_orcamento_particulas() -> void:
	if _iniciado:
		_aplicar_particulas()


## Cone volumétrico do feixe do farol (shader fresnel + fade ao longo
## do comprimento, aditivo, sem sombra, sem depth write). Eixo local
## +Y com a boca larga em -Y: posicionar na lanterna e girar o pai
## (rotation.y varre a praça; inclinar rotation.x/z mira o chão).
## Qualidade: segmentos radiais 12/18/24 e alfa 0,10/0,14/0,18 —
## na Baixa o feixe continua (é a identidade do menu), só mais barato.
## Poeira dentro do cone: criar_efeito("poeira", feixe) com caixa
## própria se quiser o brilho de partículas varrendo junto.
## Onda 34: alfa/segmentos do feixe e corte de sombra
## por match — os literais [..][_nivel] alocavam Array
## a cada criar/aplicar feixe e a cada passada de sombra
## (valores iguais).
static func alfa_feixe(nivel: int) -> float:
	intervalos_evitados34_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 0.10
		1:
			return 0.14
		_:
			return 0.18


static func segmentos_feixe(nivel: int) -> int:
	intervalos_evitados34_static += 1
	match clampi(nivel, 0, 2):
		0:
			return 12
		1:
			return 18
		_:
			return 24


static func corte_sombra(nivel: int) -> float:
	intervalos_evitados34_static += 1
	match clampi(nivel, 0, 2):
		1:
			return 1.4
		_:
			return 0.85


func criar_feixe_farol(comprimento: float = 42.0,
		raio_boca: float = 7.0, pai: Node3D = null) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = 0.35
	malha.bottom_radius = raio_boca
	malha.height = comprimento
	malha.radial_segments = segmentos_feixe(_nivel)
	malha.rings = 1
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.88, 0.66, 0.14);
void fragment() {
	float ao_longo = smoothstep(0.0, 0.25, UV.y)
		* (1.0 - smoothstep(0.55, 1.0, UV.y) * 0.75);
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = cor.rgb;
	ALPHA = cor.a * ao_longo * (0.25 + 0.75 * fresnel);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("cor",
		Color(1.0, 0.88, 0.66, alfa_feixe(_nivel)))
	var mi := MeshInstance3D.new()
	mi.name = "FeixeFarol"
	mi.mesh = malha
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("efeito_tipo", "feixe_farol")
	mi.set_meta("rotulo", "feixe_farol")
	mi.visibility_range_end = 170.0
	mi.visibility_range_end_margin = 17.0
	var meia := Vector3(raio_boca, comprimento * 0.5, raio_boca)
	mi.custom_aabb = AABB(-meia, meia * 2.0)
	var destino: Node = pai if pai != null else self
	destino.add_child(mi)
	_feixes.append({"no": mi, "material": mat,
		"comprimento": comprimento})
	return mi


func _aplicar_feixes() -> void:
	for entrada: Dictionary in _feixes:
		if not is_instance_valid(entrada["no"]):
			continue
		var mi := entrada["no"] as MeshInstance3D
		var malha := mi.mesh as CylinderMesh
		if malha != null:
			malha.radial_segments = segmentos_feixe(_nivel)
		var mat := entrada["material"] as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("cor",
				Color(1.0, 0.88, 0.66, alfa_feixe(_nivel)))


## Métricas pra log/QA (vozes ficam no audio_sintetico; aqui é o
## orçamento visual): partículas emitindo estimadas vs teto, luzes,
## setores, LOD e feixes no nível atual. Sem efeito colateral.
func metricas() -> Dictionary:
	var emitindo: float = 0.0
	var sistemas: int = 0
	for entrada: Dictionary in _particulas:
		if not is_instance_valid(entrada["no"]):
			continue
		var p := entrada["no"] as GPUParticles3D
		if p == null:
			continue
		sistemas += 1
		if p.emitting and p.visible:
			emitindo += float(p.amount) * p.amount_ratio
	var setores_ativos: int = 0
	for s: Dictionary in _setores:
		if bool(s["ativo"]):
			setores_ativos += 1
	return {"nivel": _nivel,
		"nivel_pendente_auto": _nivel_pendente_auto,
		"sombras_distancia_desligadas": _sombras_dist_desligadas,
		"preaquecimento_fila": _fila_preaquecimento.size(),
		"preaquecimento_max_ms": snappedf(_preaquecimento_max_ms, 0.1),
		"particulas_sistemas": sistemas,
		"particulas_emitindo_est": int(round(emitindo)),
		"teto_particulas": TETO_PARTICULAS[_nivel],
		"ratio_particulas": RATIO_PARTICULAS[_nivel],
		"luzes_ativas": int(_relatorio.get("luzes_ativas", 0)),
		"teto_luzes": TETO_LUZES[_nivel],
		"setores_ativos": setores_ativos,
		"setores_total": _setores.size(),
		"feixes": _feixes.size(),
		"lod_personagens": _relatorio.get("lod_personagens", {}),
		"tris_personagens_est": int(_relatorio.get(
			"tris_personagens_estimados", 0)),
		"memoria_mb": snappedf(Performance.get_monitor(
			Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"vram_mb": snappedf(Performance.get_monitor(
			Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"draw_calls": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitivas": int(Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"frame_p95_ms": frame_p95_ms(),
		"comodo_atual": _comodo_atual,
		"andar_atual": _andar_atual,
		"orcamento_draw_calls": orcamento_draw_calls(_nivel),
		"draw_calls_pct": snappedf(100.0 * float(int(Performance
			.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			/ float(orcamento_draw_calls(_nivel)), 0.1),
		"fator_faixa_dinamico": snappedf(_fator_faixa_dinamico, 0.01),
		"avaliacoes_evitadas": avaliacoes_evitadas,
		"avaliacoes_lod": _avaliacoes_lod,
		"pressoes_memoria": pressoes_memoria}


## p95 do tempo de frame (anel de 120 amostras do _process):
## media esconde engasgo; p95 mostra o frame que o jogador sente.
func frame_p95_ms() -> float:
	if _amostras_frame_ms.is_empty():
		return 0.0
	var ordenadas: Array[float] = _amostras_frame_ms.duplicate()
	ordenadas.sort()
	return snappedf(ordenadas[mini(int(float(ordenadas.size()) * 0.95),
		ordenadas.size() - 1)], 0.1)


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
	# Onda 20: texto montado local e escrito 1x (3 escritas
	# no rotulo = 3 relayouts por atualizacao do overlay).
	var texto_debug: String = "FPS %d  frame %.1fms p95 %.1fms  nível %d  escala %.2f\n" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		frame_p95_ms(), _nivel, get_tree().root.scaling_3d_scale]
	texto_debug += "draw %d  prim %d  obj %d\n" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))]
	texto_debug += "RAM %.0fMB  VRAM %.0fMB  setores %d/%d  interior %s" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		setores_ativos, _setores.size(), "sim" if _dentro_interior else "não"]
	if _debug_rotulo.text != texto_debug:
		_debug_rotulo.text = texto_debug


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


## 471: referencia de camera p/ setores/luzes/LOD em cutscene e
## janela do cafe (quem ve e a camera, nao o Marley parado atras):
## definir com a camera do diretor, limpar com null ao voltar.
func definir_camera_referencia(camera: Camera3D) -> void:
	# Perf (onda 15): camera assentada nao revarre o
	# mundo; trocar/limpar continua avaliando na hora.
	if camera == _camera_referencia and escritas_otim > 0:
		return
	escritas_otim += 1
	_camera_referencia = camera
	atualizar_agora()


func _posicao_referencia() -> Vector3:
	if _camera_referencia != null \
			and is_instance_valid(_camera_referencia):
		return _camera_referencia.global_position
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
			if caminho.ends_with("personagem.gd") or caminho.ends_with("corpo_humano.gd") or caminho.ends_with("corpo_mint.gd") or script.resource_path.ends_with("corpo_mint.gd"):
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
	# Uma passada só pela árvore coletando tudo, inclusive os lotes
	# pro chunking (antes o _dividir_lotes fazia outra varredura
	# tipada inteira antes desta — reavaliar na troca de era pagava
	# as duas). Chunk criado entra na lista; lote dividido sai.
	var geometrias: Array[GeometryInstance3D] = []
	var lotes: Array[MultiMeshInstance3D] = []
	for no: Node in _raiz.find_children("*", "", true, false):
		if no is GeometryInstance3D:
			geometrias.append(no as GeometryInstance3D)
			if no is MultiMeshInstance3D:
				lotes.append(no as MultiMeshInstance3D)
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
	var divisao: Dictionary = _dividir_lotes(lotes)
	if not (divisao["removidos"] as Dictionary).is_empty():
		var removidos: Dictionary = divisao["removidos"]
		geometrias = geometrias.filter(
			func(gi: GeometryInstance3D) -> bool:
				return not removidos.has(gi))
		for chunk: GeometryInstance3D in divisao["chunks"]:
			geometrias.append(chunk)
	_auditar_malhas(geometrias)
	_auditar_particulas(geometrias)
	_auditar_backface(geometrias)
	_relatorio["setores"] = _setores.size()
	_relatorio["luzes_gerenciadas"] = _luzes.size()
	_relatorio["auditoria_ms"] = snappedf(
		float(Time.get_ticks_usec() - t_inicio) / 1000.0, 0.1)


# ---- Chunking de MultiMesh -------------------------------------------
## Devolve {"chunks": [...], "removidos": {lote: true}} pra auditoria
## ajustar a lista coletada na mesma passada.
func _dividir_lotes(lotes: Array[MultiMeshInstance3D]) -> Dictionary:
	var resultado: Dictionary = {"chunks": [], "removidos": {}}
	for mmi: MultiMeshInstance3D in lotes:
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
			# Faixa mede do centro da célula: sem folga, instância da
			# borda longe some com ela ainda perto do jogador (célula
			# de 24m = até ~17m de erro). Folga = meia diagonal XZ das
			# instâncias da célula, teto 12m; _aplicar_faixas soma.
			if mmi.visibility_range_end > 0.0:
				var meia_diag: float = Vector2(maximo.x - minimo.x,
					maximo.z - minimo.z).length() * 0.5
				chunk.set_meta("otim_faixa_base",
					mmi.visibility_range_end)
				chunk.set_meta("otim_faixa_extra",
					clampf(meia_diag, 2.0, 12.0))
			pai.add_child(chunk)
			(resultado["chunks"] as Array).append(chunk)
			indice_chunk += 1
		_relatorio["lotes_divididos"] = int(_relatorio["lotes_divididos"]) + 1
		_relatorio["chunks_criados"] = int(_relatorio["chunks_criados"]) + indice_chunk
		(resultado["removidos"] as Dictionary)[mmi] = true
		pai.remove_child(mmi)
		mmi.queue_free()
	return resultado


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
		if gi.has_meta("otim_tamanho"):
			# Nó fundido por zona (mundo._fundir_geometria): a AABB é a
			# da célula, mas corte de sombra/faixa/setor valem pela
			# classe de tamanho das peças que entraram na fusão.
			tamanho = float(gi.get_meta("otim_tamanho"))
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
		var sombra_base: GeometryInstance3D.ShadowCastingSetting = \
			gi.cast_shadow
		if gi.has_meta("sombra_proxy"):
			sombra_base = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif gi.has_meta("projeta_base"):
			sombra_base = int(gi.get_meta("projeta_base")) \
				as GeometryInstance3D.ShadowCastingSetting
		_malhas.append({
			"no": gi, "tamanho": tamanho, "personagem": personagem,
			"sombra_base": sombra_base,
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
		# Vale p/ detalhe encolhido e p/ nó fundido por zona (a faixa
		# base dele mora no meta; a atual inclui a folga do centroide).
		faixa_base = float(no.get_meta("otim_faixa_base"))
	# Faixa do nó pro limite do setor ser coerente com ela: setor
	# cortando antes da faixa fazia decorativo/fundido sumir com a
	# faixa ainda mandando desenhar (pop). Meta manda (fundido/chunk).
	var faixa_setor: float = faixa_base
	if no.has_meta("otim_faixa_base"):
		faixa_setor = float(no.get_meta("otim_faixa_base"))
		if no.has_meta("otim_faixa_extra"):
			faixa_setor += float(no.get_meta("otim_faixa_extra"))
	elif no is GeometryInstance3D:
		faixa_setor = (no as GeometryInstance3D).visibility_range_end
	_setores.append({
		"no": no, "centro": centro, "ativo": true, "so_interior": so_interior,
		"faixa_base": faixa_base, "faixa_setor": faixa_setor,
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
			"comodo": String(p.get_meta("otim_comodo"))
				if p.has_meta("otim_comodo") else "",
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
		# Fundido por zona preserva o material exato das peças: o
		# duplo-lado dele é decisão da peça (palma/folha), não erro.
		var precisa: bool = gi.is_in_group("visual_vento") \
			or _eh_personagem(gi) or gi.has_meta("otim_fundido_geo")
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
	var corte: float = corte_sombra(_nivel)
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
				# Alpha-scissor fundido (folhagem) projetava como peça;
				# a fusão não pode apagar a sombra dela.
				if mat != null and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
						and not gi.has_meta("otim_fundido_geo"):
					projetar = false
		gi.cast_shadow = base if projetar \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Nível novo zera o estado de distância: quem projeta pela
		# regra de tamanho/material volta ligado e o tick decide;
		# quem ela desligou (transparente, pequeno) nunca religa aqui.
		entrada["sombra_dist_ligada"] = projetar
		entrada["sombra_permitida"] = projetar
		if not projetar and base != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			desligadas += 1
	_relatorio["sombras_desligadas"] = desligadas


## Sombra por distância (tick de setor, 4x/s): detalhe/médio longe
## sai do passe do sol com histerese; aproximar religa antes de a
## sombra fazer falta. Estrutura (>=2,6m), personagem (regra
## própria) e quem a regra de tamanho já desligou não entram.
func _avaliar_sombras_distancia(pos: Vector3) -> void:
	var corte: float = corte_sombra(_nivel)
	var limites: Array = DIST_SOMBRA_DETALHE[_nivel]
	var desligadas: int = 0
	for entrada: Dictionary in _malhas:
		if bool(entrada["personagem"]) \
				or not bool(entrada.get("sombra_permitida", false)) \
				or not is_instance_valid(entrada["no"]):
			continue
		var tamanho: float = float(entrada["tamanho"])
		if tamanho >= 2.6 or tamanho < corte:
			continue
		var base: GeometryInstance3D.ShadowCastingSetting = \
			entrada["sombra_base"]
		if base == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var gi := entrada["no"] as GeometryInstance3D
		if gi == null or gi is Label3D or gi is GPUParticles3D:
			continue
		var limite: float = float(limites[0] if tamanho < 1.4 \
			else limites[1])
		var ligada: bool = bool(entrada.get("sombra_dist_ligada", true))
		var dist2: float = pos.distance_squared_to(gi.global_position)
		var limite_fora: float = limite + HISTERESE_SOMBRA_DIST
		if ligada and dist2 > limite_fora * limite_fora:
			ligada = false
		elif not ligada and dist2 < limite * limite:
			ligada = true
		if ligada != bool(entrada.get("sombra_dist_ligada", true)):
			entrada["sombra_dist_ligada"] = ligada
			gi.cast_shadow = base if ligada \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not ligada:
			desligadas += 1
	_sombras_dist_desligadas = desligadas
	_relatorio["sombras_distancia_desligadas"] = desligadas


func _aplicar_faixas() -> void:
	for entrada: Dictionary in _malhas:
		if not is_instance_valid(entrada["no"]) or bool(entrada["personagem"]):
			continue
		var gi := entrada["no"] as GeometryInstance3D
		if gi == null:
			continue
		var faixa_base: float = float(entrada.get("faixa_base", 0.0))
		if faixa_base > 0.0:
			# Nó fundido por zona: faixa mede do centroide, a folga
			# (otim_faixa_extra) cobre a peça mais longe dele; a folga
			# de banda devolve metade do que a banda da fusão cortou
			# da faixa original da peça (pop até ~14m cedo na banda
			# 76). Chunk de MultiMesh usa o mesmo extra (meia célula).
			var faixa_extra: float = float(gi.get_meta(
				"otim_faixa_extra")) if gi.has_meta(
				"otim_faixa_extra") else 0.0
			if gi.has_meta("otim_fundido_geo"):
				faixa_extra += float(FOLGA_BANDA_FUSAO.get(
					int(round(faixa_base)), 0.0))
			gi.visibility_range_end = (faixa_base + faixa_extra) \
				* FATOR_FAIXA[_nivel] * _fator_faixa_dinamico
			if _dentro_interior and gi.has_meta("otim_faixa_encolhida"):
				gi.visibility_range_end = minf(gi.visibility_range_end, 20.0)
			# Margem = histerese do corte: fundido/chunk ganha margem
			# proporcional à folga (sair andando não pisca na borda).
			gi.visibility_range_end_margin = maxf(
				gi.visibility_range_end * 0.1,
				minf(faixa_extra * 0.5 * FATOR_FAIXA[_nivel], 8.0))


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
		# 464: particula de comodo nao-vizinho nao emite (poeira
		# do quarto nao custa na cozinha). 24h: ao voltar pro
		# comodo vizinho ela RELIGA (antes emitting=false era
		# definitivo ate o setor reativar por outro caminho).
		var comodo_p: String = String(entrada.get("comodo", ""))
		if comodo_p == "" and p.has_meta("otim_comodo"):
			comodo_p = String(p.get_meta("otim_comodo"))
			entrada["comodo"] = comodo_p
		if comodo_p != "" and not _comodo_visivel(comodo_p):
			p.emitting = false
			continue
		if comodo_p != "" and bool(entrada["emitindo_base"]) \
				and not p.emitting and p.visible:
			p.emitting = true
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
			var d2_real: float = pos.distance_squared_to(
				(entrada_luz["no"] as Light3D).global_position)
			var d2: float = d2_real
			# Histerese: luz ja ativa ganha vantagem na FILA do
			# orcamento (duas luzes a mesma distancia nao trocam
			# de lugar a cada tick piscando o comodo).
			if (entrada_luz["no"] as Light3D).visible:
				d2 *= 0.72
			# 463: prioridade de luz por comodo/cena (meta
			# otim_luz_prioridade 0..10): abajur da sala de jantar
			# ganha do poste do quintal a mesma distancia.
			var luz_no := entrada_luz["no"] as Light3D
			if luz_no.has_meta("otim_luz_prioridade"):
				var prio: float = clampf(float(luz_no.get_meta(
					"otim_luz_prioridade")), 0.0, 10.0)
				d2 *= 1.0 - prio * 0.07
			# 24h: dist2 penalizada e so ORDEM. O limite de
			# alcance usa a distancia REAL — antes luz prioritaria
			# a 40 m (alcance 5 m) "cabia" no limite e roubava o
			# orcamento de quem estava do lado do jogador.
			entrada_luz["dist2"] = d2
			entrada_luz["dist2_real"] = d2_real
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
		var dentro: bool = float(entrada.get("dist2_real",
			entrada["dist2"])) <= limite * limite \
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
		_aplicar_sol_interior()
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
	_aplicar_sol_interior()


func _avaliar_setores(pos: Vector3) -> void:
	var comodo_antes: String = _comodo_atual
	_comodo_atual = _comodo_de(pos)
	if _comodo_atual != comodo_antes and not _particulas.is_empty():
		_aplicar_particulas()
	_andar_atual = _andar_de(pos)
	_trocas_setor_tick = 0
	var pos_pred: Vector3 = pos + (_velocidade_alvo * 0.5).limit_length(6.0)
	var raio: float = RAIO_SETOR[_nivel]
	for s: Dictionary in _setores:
		if not is_instance_valid(s["no"]):
			continue
		var no := s["no"] as Node3D
		if no == null:
			continue
		var centro: Vector3 = s["centro"]
		var dist2: float = pos_pred.distance_squared_to(centro)
		if bool(s.get("so_interior", false)):
			# Detalhe pequeno: dentro de interior a faixa encolhe pra
			# 20m (atrás de parede não se vê; sem occlusion no Mobile
			# desenhava mesmo assim). Via faixa, não visible: era e
			# reavaliar() não brigam com o setor.
			var gi_det := no as GeometryInstance3D
			var encolher: bool = _dentro_interior
			if encolher and not no.has_meta("otim_faixa_encolhida"):
				no.set_meta("otim_faixa_encolhida", true)
				if not no.has_meta("otim_faixa_base"):
					no.set_meta("otim_faixa_base", float(s["faixa_base"]))
				gi_det.visibility_range_end = minf(
					float(s["faixa_base"]) * FATOR_FAIXA[_nivel], 20.0)
				gi_det.visibility_range_end_margin = \
					gi_det.visibility_range_end * 0.1
			elif not encolher and no.has_meta("otim_faixa_encolhida"):
				no.remove_meta("otim_faixa_encolhida")
				if not no.has_meta("otim_fundido_geo"):
					no.remove_meta("otim_faixa_base")
				var extra_det: float = float(no.get_meta(
					"otim_faixa_extra")) if no.has_meta(
					"otim_faixa_extra") else 0.0
				if no.has_meta("otim_fundido_geo"):
					extra_det += float(FOLGA_BANDA_FUSAO.get(
						int(round(float(s["faixa_base"]))), 0.0))
				gi_det.visibility_range_end = \
					(float(s["faixa_base"]) + extra_det) \
					* FATOR_FAIXA[_nivel]
				gi_det.visibility_range_end_margin = maxf(
					gi_det.visibility_range_end * 0.1,
					minf(extra_det * 0.5 * FATOR_FAIXA[_nivel], 8.0))
			continue
		# Limite coerente com a faixa do nó (teto raio+25 mantém o
		# streaming): fundido/decorativo não some pelo setor antes
		# de a própria faixa mandar sumir.
		var limite_base: float = raio
		var faixa_setor: float = float(s.get("faixa_setor", 0.0))
		if faixa_setor > 0.0:
			limite_base = maxf(raio, minf(
				faixa_setor * FATOR_FAIXA[_nivel], raio + 25.0))
		var limite: float = limite_base + (8.0 if bool(s["ativo"]) else 0.0)
		var deve_ativar: bool = dist2 <= limite * limite
		if no.has_meta("otim_comodo") and not _comodo_visivel(
				String(no.get_meta("otim_comodo"))):
			deve_ativar = false  # comodo nao-vizinho: atras de parede
		elif no.has_meta("otim_comodo") and not _portal_permite(
				String(no.get_meta("otim_comodo")), pos):
			deve_ativar = false  # 462: porta fechada entre comodos
		if no.has_meta("otim_andar") and not _andar_visivel(
				String(no.get_meta("otim_andar"))):
			deve_ativar = false  # 461: outro andar fechado
		if _dentro_interior and dist2 > 196.0:
			# Dentro de casa, decorativo externo longe não desenha
			# pela parede (o prólogo era o ponto mais caro medido).
			deve_ativar = false
		# 469: teto de trocas por tick (teleporte/era nao liga 200
		# nos num frame); o resto entra no proximo tick de setor.
		if deve_ativar != bool(s["ativo"]) \
				and _trocas_setor_tick >= MAX_TROCAS_SETOR_TICK:
			continue
		if deve_ativar == bool(s["ativo"]):
			if not deve_ativar and no.visible:
				no.visible = false  # Config/era pode ter religado: setor manda
			continue
		s["ativo"] = deve_ativar
		_trocas_setor_tick += 1
		if deve_ativar:
			# decor_distante a visibilidade é do nível (Config), não da base.
			if no.is_in_group("decor_distante"):
				no.visible = _nivel > 0
			else:
				no.visible = bool(s["visivel_base"])
			no.process_mode = s["processo_base"]
			if no is GPUParticles3D:
				var emitir: bool = _emitindo_base(no)
				# Efeito de criar_efeito sob raiz de era escondida
				# (ex.: EfeitosCenaDepois na era antes) não volta a
				# emitir só porque o setor reativou: quem religa é a
				# troca de era, que mostra a raiz e o emitting junto.
				if emitir and no.has_meta("efeito_tipo") \
						and not _ancestral_visivel(no):
					emitir = false
				(no as GPUParticles3D).emitting = emitir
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


## Algum ancestral Node3D escondido? (raiz de era, grupo desligado)
func _ancestral_visivel(no: Node) -> bool:
	var atual: Node = no.get_parent()
	while atual != null:
		if atual is Node3D and not (atual as Node3D).visible:
			return false
		atual = atual.get_parent()
	return true


# ---- LOD de personagem --------------------------------------------------
## Política (Frente L): distância + orçamento de tris por nível.
## Protagonista (prioridade >= 100) em "perto" na Média/Alta e
## "medio" na Baixa (câmera colada nas costas dele); foco de cutscene
## em "perto"; NPC por faixa de distância; orçamento rebaixa o
## excedente sem tirar "medio" de quem está em conversa. Oculto não
## conta nem troca (era/esconderijo não paga rebuild).
var _avaliacoes_lod: int = 0


func _avaliar_lods(forcar: bool = false) -> void:
	_avaliacoes_lod += 1
	if _personagens.is_empty():
		return
	var pos: Vector3 = _posicao_referencia()
	if _cutscene:
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera != null:
			pos = camera.global_position
	var agora: float = Time.get_ticks_msec() / 1000.0
	_candidatos_lod.clear()
	for entrada: Dictionary in _personagens:
		if not is_instance_valid(entrada["raiz"]):
			continue
		var raiz_p := entrada["raiz"] as Node3D
		if raiz_p == null:
			continue
		entrada["dist"] = pos.distance_to(raiz_p.global_position)
		entrada["visivel"] = raiz_p.is_visible_in_tree()
		_candidatos_lod.append(entrada)
	# Foco de cutscene ganha o orçamento logo depois do protagonista:
	# quem fala em close-up não pode ser rebaixado por NPC de fundo.
	var foco_ref: Node3D = _foco_cutscene if _cutscene else null
	_candidatos_lod.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = 90 if foco_ref != null and a["raiz"] == foco_ref \
			else int(a["prioridade"])
		var pb: int = 90 if foco_ref != null and b["raiz"] == foco_ref \
			else int(b["prioridade"])
		if pa != pb:
			return pa > pb
		return float(a["dist"]) < float(b["dist"]))
	var orcamento: int = (ORCAMENTO_TRIS_CUTSCENE if _cutscene \
		else ORCAMENTO_TRIS)[_nivel]
	var tris_usados: int = 0
	var contagem: Dictionary = {"perto": 0, "medio": 0,
		"distante": 0, "longe": 0}
	for entrada: Dictionary in _candidatos_lod:
		if not bool(entrada["visivel"]):
			continue
		var dist: float = float(entrada["dist"])
		var atual: String = String(entrada["lod"])
		var protagonista: bool = int(entrada["prioridade"]) >= 100
		var foco: bool = _cutscene and _foco_cutscene != null \
			and entrada["raiz"] == _foco_cutscene
		# Histerese: quem já está num LOD segura ele além do corte.
		var folga: float = 1.2 if atual != "" else 0.0
		var desejado: String
		if protagonista:
			desejado = "perto" if _nivel >= 1 else "medio"
		elif foco:
			desejado = "perto" if _nivel >= 1 else "medio"
		elif dist <= DIST_LOD_PERTO[_nivel] + (folga if atual == "perto" else 0.0):
			desejado = "perto"
		elif dist <= DIST_LOD_MEDIO[_nivel] \
				+ (folga if atual == "medio" or atual == "perto" else 0.0):
			desejado = "medio"
		elif dist <= DIST_LOD_DISTANTE[_nivel] \
				+ (2.0 if atual == "distante" or atual == "medio" else 0.0):
			desejado = "distante"
		else:
			desejado = "longe"
		# Orçamento: rebaixa até caber, sem tirar o chão de conversa
		# (protagonista/foco/mesa nunca abaixo de "medio").
		var piso: String = "medio" if protagonista or foco \
			or dist <= DIST_PROTEGIDA else "longe"
		while tris_usados + int(TRIS_LOD[desejado]) > orcamento \
				and desejado != piso:
			desejado = _lod_abaixo(desejado)
		tris_usados += int(TRIS_LOD[desejado])
		contagem[desejado] = int(contagem[desejado]) + 1
		_aplicar_sombra_personagem(entrada, dist)
		if desejado == atual:
			continue
		# Intervalo mínimo entre trocas (remontar tem custo); primeira
		# decisão e troca forçada por nível/cutscene passam direto.
		if not forcar and atual != "" \
				and agora - float(entrada["ultima_troca"]) < 1.0:
			continue
		entrada["lod"] = desejado
		entrada["ultima_troca"] = agora
		var trocar: Callable = entrada["trocar"]
		if trocar.is_valid():
			trocar.call(desejado)
		lod_personagem_mudou.emit(entrada["raiz"] as Node3D, desejado)
		# A troca recria as malhas: reaplica a sombra por distância.
		_aplicar_sombra_personagem(entrada, dist, true)
	_relatorio["lod_personagens"] = contagem
	_relatorio["tris_personagens_estimados"] = tris_usados
	_relatorio["orcamento_tris_personagens"] = orcamento


func _lod_abaixo(lod: String) -> String:
	match lod:
		"perto":
			return "medio"
		"medio":
			return "distante"
		_:
			return "longe"


## Sombra de personagem só perto o bastante p/ ser lida: proxy
## SHADOWS_ONLY (perto/medio/distante) ou a própria malha far
## (longe) desligam além da distância do nível — ~4,3k tris de
## sombra por personagem longe somem do passe do sol.
func _aplicar_sombra_personagem(entrada: Dictionary, dist: float,
		forcar: bool = false) -> void:
	var raiz_p := entrada["raiz"] as Node3D
	if raiz_p == null or not is_instance_valid(raiz_p):
		return
	var ligar: bool = dist <= DIST_SOMBRA_PERSONAGEM[_nivel]
	# 24h: cache do ja-aplicado. O tick de LOD (0,3 s) varria a
	# arvore inteira de cada personagem com find_children mesmo
	# sem nada mudar; troca de LOD chama com forcar=true (malha
	# nova nasce com a base e precisa reaplicar).
	if not forcar and entrada.has("sombra_ligada") \
			and bool(entrada["sombra_ligada"]) == ligar:
		return
	entrada["sombra_ligada"] = ligar
	for no: Node in raiz_p.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.has_meta("sombra_proxy"):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
				if ligar else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mi.has_meta("projeta_base"):
			var base: int = int(mi.get_meta("projeta_base"))
			mi.cast_shadow = (base \
				as GeometryInstance3D.ShadowCastingSetting) if ligar \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Troca de cena: solta registros/pools/fila e desassina o Config
## (autoload vive além da cena; nada aqui pode segurar nó morto).
func _exit_tree() -> void:
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_signal("qualidade_mudou") \
			and cfg.is_connected("qualidade_mudou", definir_nivel):
		cfg.disconnect("qualidade_mudou", definir_nivel)
	_malhas.clear()
	_particulas.clear()
	_luzes.clear()
	_setores.clear()
	_setores_por_no.clear()
	_personagens.clear()
	_pools.clear()
	_feixes.clear()
	_interiores.clear()
	_andares.clear()
	_portais.clear()
	_sol_interior = null
	_camera_referencia = null
	_fila_preaquecimento.clear()
	_rotulos_preaquecimento.clear()
	_memo_personagem.clear()
	_luzes_ordenadas.clear()
	_candidatos_lod.clear()
	_alvo = null
	_foco_cutscene = null
	_raiz = null
	_iniciado = false


func _process(delta: float) -> void:
	if not _iniciado:
		return
	if is_finite(delta) and delta > 0.0:
		# Anel com indice (pop_front deslocava 120 floats/frame).
		if _amostras_frame_ms.size() < 120:
			_amostras_frame_ms.append(delta * 1000.0)
		else:
			_amostras_frame_ms[_indice_frame_ms] = delta * 1000.0
			# Onda 27: wrap por comparacao, sem modulo
			# por frame no anel de amostras.
			_indice_frame_ms += 1
			if _indice_frame_ms >= 120:
				_indice_frame_ms = 0
	# Timers com resto (nao zeram): a FPS baixo o intervalo real
	# nao escorrega pra 1,5x o nominal a cada tick.
	_tempo_setor += delta
	if _tempo_setor >= INTERVALO_SETOR:
		var passo_setor: float = _tempo_setor
		# Onda 27: resto comum (< 2 intervalos) por
		# subtracao; fmod so no hitch grande.
		if _tempo_setor < INTERVALO_SETOR * 2.0:
			_tempo_setor -= INTERVALO_SETOR
			fmod_evitados27 += 1
		else:
			_tempo_setor = fmod(_tempo_setor, INTERVALO_SETOR)
		_atualizar_periodico(passo_setor)
	# Onda 22: sem personagem registrado, o timer de LOD
	# nao acumula nem acorda _avaliar_lods pra retornar
	# vazio; registrar ja avalia na hora.
	if _personagens.is_empty():
		# Onda 26: ja zerado nao reescreve por frame.
		if _tempo_lod != 0.0:
			_tempo_lod = 0.0
		else:
			timer_evitados26 += 1
		lod_evitados22 += 1
	else:
		_tempo_lod += delta
		if _tempo_lod >= INTERVALO_LOD:
			# Onda 28: resto comum por subtracao (idem
			# setor/memoria da onda 27); fmod so no hitch.
			if _tempo_lod < INTERVALO_LOD * 2.0:
				_tempo_lod -= INTERVALO_LOD
				fmod_evitados28 += 1
			else:
				_tempo_lod = fmod(_tempo_lod, INTERVALO_LOD)
			_avaliar_lods()
	# Pressao de memoria periodica: avaliar_pressao_memoria
	# existia sem nenhum chamador no jogo (onda 3).
	_tempo_memoria += delta
	if _tempo_memoria >= 5.0:
		if _tempo_memoria < 10.0:
			_tempo_memoria -= 5.0
			fmod_evitados27 += 1
		else:
			_tempo_memoria = fmod(_tempo_memoria, 5.0)
		# Onda 23: avaliar_pressao_memoria ja tem trava
		# interna de 10 s apos uma pressao real — chamar
		# no tick de 5 s dentro da trava so pagava a
		# leitura de relogio pra retornar false.
		if _ultima_pressao_ms > 0 and Time.get_ticks_msec() \
				- _ultima_pressao_ms < 10000:
			memoria_evitadas23 += 1
		else:
			avaliar_pressao_memoria()
	# Onda 21: overlay escondido nao acumula timer nem
	# chama a montagem a cada 0,5 s pra retornar vazia;
	# ao ligar, o primeiro texto sai no proximo tick.
	if _debug_camada != null and _debug_camada.visible:
		_tempo_debug += delta
		if _tempo_debug >= 0.5:
			if _tempo_debug < 1.0:
				_tempo_debug -= 0.5
				fmod_evitados28 += 1
			else:
				_tempo_debug = fmod(_tempo_debug, 0.5)
			_atualizar_debug()
	else:
		if _tempo_debug != 0.0:
			_tempo_debug = 0.0
		else:
			timer_evitados26 += 1
		debug_evitados21 += 1
	# Subida da Automática sustentada: promove depois do tempo de
	# histerese; se o Config desistiu (manual/desceu), definir_nivel
	# já limpou o pendente.
	if _nivel_pendente_auto <= _nivel:
		# Onda 25: sem subida pendente (manual ou
		# Automatica estavel, o caso comum) o timer de
		# histerese nao acumula nem compara por frame.
		nivel_evitados25 += 1
	else:
		_tempo_nivel_pendente += delta
		if _tempo_nivel_pendente >= TEMPO_NIVEL_AUTO_SUBIR:
			var pendente: int = _nivel_pendente_auto
			_nivel_pendente_auto = -1
			_tempo_nivel_pendente = 0.0
			_aplicar_nivel(pendente)
	# Pré-aquecimento escalonado: 1 tarefa por intervalo (montar frio
	# é o hitch que queremos fora da ação, não um por frame). Tarefa
	# cara espaça a próxima (intervalo cresce com o custo medido) e
	# frame já pesado não ganha tarefa por cima.
	# Orcamento de frame: tarefa so entra se o frame ja esta leve
	# (processo < 9ms); frame pesado adia em vez de empilhar hitch.
	# Onda 19: monitor de processo só quando há fila pra
	# drenar (fila vazia/pausada não paga a leitura/frame).
	# Onda 24: estado da fila resolvido 1x por frame (eram
	# dois is_empty + ternario); fila vazia/pausada, o caso
	# comum pos-aquecimento, nao le monitor nenhum.
	var fila_ativa: bool = not _preaquecimento_pausado \
		and not _fila_preaquecimento.is_empty()
	if not fila_ativa:
		preaquecimento_evitados24 += 1
	var processo_ms: float = Performance.get_monitor(
		Performance.TIME_PROCESS) * 1000.0 \
		if fila_ativa else 0.0
	if fila_ativa and delta <= 0.034 and processo_ms < 9.0:
		_tempo_preaquecimento += delta
		var ultimo_ms: float = float(_relatorio.get(
			"preaquecimento_ultimo_ms", 0.0))
		var intervalo: float = clampf(INTERVALO_PREAQUECIMENTO
			+ ultimo_ms * 0.0005, INTERVALO_PREAQUECIMENTO, 0.6)
		if _tempo_preaquecimento >= intervalo:
			_tempo_preaquecimento = 0.0
			var item: Dictionary = _fila_preaquecimento.pop_front()
			# Rótulo liberado ao executar: reagendar o mesmo depois
			# (troca de era/cena) volta a aquecer em vez de dedup eterno.
			# Onda 29: rotulo lido 1x (String() duas vezes
			# na mesma tarefa executada).
			var rotulo_item: String = String(item["rotulo"])
			if rotulo_item != "":
				_rotulos_preaquecimento.erase(rotulo_item)
				intervalos_evitados29 += 1
			var tarefa: Callable = item["tarefa"]
			if tarefa.is_valid():
				var t0: int = Time.get_ticks_usec()
				tarefa.call()
				_preaquecidos += 1
				var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
				_preaquecimento_max_ms = maxf(_preaquecimento_max_ms, ms)
				_relatorio["preaquecidos"] = _preaquecidos
				_relatorio["preaquecimento_ultimo_ms"] = snappedf(ms, 0.1)
				_relatorio["preaquecimento_max_ms"] = snappedf(
					_preaquecimento_max_ms, 0.1)
			_relatorio["preaquecimento_fila"] = _fila_preaquecimento.size()
