extends Node3D
## Personagem com corpo humano REAL (MakeHuman/MPFB2 CC0, malha única
## com skinning — ver scripts/corpo_humano.gd) + animação procedural
## nos ossos. Frente = +Z, esquerdo = -X.
##
## API mantida: montar(opcoes), velocidade_visual, mancando, carregando,
## curvado, agachado, sentado, falando, rindo, gesticulando,
## gestos_idle, olhar_desvio. Novas: gesto_pedido (String, gesto do
## diretor do prólogo; também aceita "expr_<expressão>" e
## "olhar_<ator>" — encenação facial/olhar do prólogo pelo canal que
## o diretor já entrega, ver _gesto_diretor), definir_escalada
## obstáculo pequeno/medio/grande, chamada pelo player), definir_lod
## ("perto"|"medio"|"distante"|"longe"), triangulos (Dictionary),
## anexar_mochila() (mochila presa ao tronco, reage ao corpo).
##
## LOD: perto = subdivisão >100 mil tris (close/cutscene), medio =
## malha completa ~30 mil, distante = ~13 mil (corpo far + camadas),
## longe = ~4,5 mil pintado. Quem escolhe é o
## gameplay pela qualidade/distância — 100k em todo mundo ao mesmo
## tempo mata o iPhone 13; perto é pra quem está perto da câmera.
## Sombra não dobra mais o custo: perto/medio projetam por proxy
## SHADOWS_ONLY de ~4-5 mil tris (ver corpo_humano.gd), e a troca de
## LOD reusa malhas cacheadas por identidade depois da 1ª montagem.
##
## Roupa/cabelo: camada deslocada da superfície real com shader de
## tecido (scripts/tecido.gd): trama, costura, sujeira e movimento de
## barra/manga/pontas com vento, inércia e gravidade.
##
## Era/sujeira: opção "era" "antes"|"depois" (ou "sujeira" 0..1 direta).
## Antes = pele/roupa LIMPA (sujeira 0,05); depois = poeira de cinza
## (0,42). Sem era nem sujeira, o padrão é limpo — o jantar em família
## não pode ter cara de pós-bomba. Contaminado passa sujeira alta.
##
## Animações do diretor: tocar_animacao(nome) / parar_animacao() /
## animacoes_disponiveis() / signal animacao_terminou(nome). 30 ações
## com antecipação/absorção e blend suave (sem corte seco): caminhar,
## correr, mancar, sentar_sofa, levantar_sofa, sentar_mesa,
## levantar_mesa, comer, beber, desligar_tv, deitar_cama,
## levantar_cama, mexer_celular, digitar, abrir_porta, abracar,
## tapinha_ombro, rastejar, tossir, empurrar, puxar, subir_corda,
## passar_apertado, mirar_arma, abaixar_arma, procurar_caixa,
## guardar_mochila, segurar_lanterna, chamar, sentar_chao_exausto.
## Frente F soma (sem quebrar as 30): pegar_objeto, examinar_objeto,
## recarregar, trocar_equipamento, impacto, tropecar, proteger_rosto,
## morte, levantar_chao. Locomoção direcional (lateral/trás), inércia,
## inclinação em curva/terreno, cansaço/dor, impacto por mola, facial
## (definir_expressao/olhar_para) e estado de contaminado da IA
## (definir_estado_contaminado) — ver docs/animacao.md.
##
## Frente K: telegraph de ataque sincronizado com a IA (0,45s — o
## corpo se liga sozinho aos sinais do nó pai contaminado_no:
## estado_mudou/ataque_iniciado/neutralizado/recuou_ferido; chamar
## definir_estado_contaminado por frame continua seguro, repetir
## "atacar" NÃO reinicia o telegraph), expressão facial por estado
## do contaminado, e LOD de animação pra NPC distante
## (definir_lod_animacao/definir_taxa_animacao; automático por
## distância pra contaminado/sobrevivente/vizinho e pela malha
## "longe"/"distante" — distante amostra pose como longe (20Hz);
## telegraph/golpe, animação do diretor, escalada e fala sempre em
## taxa cheia — ver docs/menu-hud.md).
## Cíclicas (caminhar/comer/...) rodam até parar_animacao(); de
## transição (sentar/levantar/deitar) seguram a pose final até parar
## ou tocar outra. sentar_mesa/levantar_mesa ligam/desligam "sentado"
## sozinhos no fim/início; as outras seguram pela própria animação.
##
## Frente AA (animação contextual + vida NPC): microvida por perfil
## (respiração assimétrica/irregular, ofego pós-corrida, transferência
## de peso com eventos, cabeça com mola, piscar assimétrico, dedos em
## cascata), secundário com atraso (mochila em mola própria, tecido/
## cabelo diferenciados em tecido.gd, impacto alimenta o tecido),
## transições sem pop (gesto idle/diretor interrompido sai em fade,
## crossfade entre gestos do diretor e ao reiniciar animação) e
## passada casada com a velocidade (amplitude do quadril derivada do
## comprimento da passada/perna — pé não desliza em média). Variação
## por indivíduo via seed: opção "semente_anim" explícita vence;
## elenco nomeado tem seed fixa da identidade; contaminado/vizinho/
## sobrevivente ganham seed da instância (ninguém respira em coro).
##
## Frente BM (facial/fala close): boca por peças (lábio inferior
## desce como mandíbula, superior sobe pouco, cavidade escura abre
## entre eles — sem escalar a boca inteira), sílabas por eventos
## com perfil por personagem (Amaric lento/contido, Marquise
## expressiva, Josias pausas longas, Kaick rápido, Marta média,
## Marley contido), sobrancelha de ênfase, cabeça micro por frase
## (sem seno balançando), pálpebra que viaja no piscar (íris não
## achata) e expressão com ataque/soltura próprios sem pop.
## definir_fala_amplitude(0..1) liga o envelope real da voz
## sintética quando quem chama tiver a amplitude; -1 = procedural.
##
## Frente CA (animação real): passada com apoio quase-linear (o seno
## puro fazia o pé deslizar 33-38% da velocidade no miolo do apoio),
## sinais de bacia/tronco/peso corrigidos (giravam contra a perna da
## frente e o peso caía no pé que balança), joelho com resposta de
## carga e flexão pré-balanço, tornozelo por fase (calcanhar->plano->
## ponta), quadril assimétrico (flexão > extensão), envelope de
## marcha (arrancada cresce, parada termina o passo e assenta),
## keyframes interpolados com tangente (Catmull-Rom: a velocidade não
## zera mais em cada quadro-chave), conversa por eventos com pausas
## (antes: seno de 2,7Hz, desvio de intervalo 0,01s), gestos idle
## espelhados/variados sem repetição imediata, apoio de mãos ao
## sentar/levantar, variação de loop (olhar ao redor comendo/no
## celular, tapinha no abraço) e dedos por contexto. Medido em
## docs/ferramentas/qa_animacao_real.gd.
##
## Frente BY (porte de arma): definir_arma_porte("faca"|"pistola"|
## "espingarda"|"") assume os braços em idle/locomoção/agachado —
## faca baixa contida junto à coxa, pistola numa mão baixa sem mira
## de soldado, espingarda em duas mãos atravessada no quadril com a
## esquerda no guarda-mão. Camada abaixo da escalada e da animação
## do diretor: climb, interação (pegar/examinar), trocar_equipamento
## e recarregar soltam o porte sozinhos e ele volta ao fim; sentado/
## carregando/morto também soltam. Sem IK: poses FK calibradas pro
## prop do gameplay preso em pulso_d (cano/lâmina em +Z do osso).

const CorpoHumano := preload("res://scripts/corpo_mint.gd")
const Tecido := preload("res://scripts/tecido.gd")
const C := preload("res://scripts/construtor.gd")

## Telegraph/golpe do contaminado — MESMOS tempos da IA
## (ia/contaminado_ia.gd _atacar: telegraph 0,45s, golpe 0,22s,
## cooldown 1,05s). O golpe visual termina quando o dano já caiu;
## mudar um lado sem o outro dessincroniza a leitura do ataque.
const TELEGRAPH_ATAQUE_S: float = 0.45
const GOLPE_ATAQUE_S: float = 0.22
const EXPRESSOES: Array = ["neutro", "medo", "tristeza", "raiva",
	"surpresa", "sofrimento", "alegria", "contaminado"]
## Ordem do enum Estado da IA (contaminado_ia.NOMES_ESTADO) pra
## traduzir estado_mudou(de, para) sem acoplar no script da IA.
const NOMES_ESTADO_IA: Array = ["repouso", "patrulha", "suspeita",
	"investigar", "perseguir", "buscar", "perder_alvo", "atacar",
	"recuar_ferido", "fugindo", "neutralizado"]

var velocidade_visual: float = 0.0
var mancando: bool = false
var carregando: bool = false
var curvado: bool = false
var agachado: bool = false
var sentado: bool = false
var falando: bool = false
var rindo: bool = false
var gesticulando: bool = false
var gestos_idle: bool = true
var olhar_desvio: Vector2 = Vector2.ZERO
## Locomoção direcional no espaço do corpo: x = lateral (+ direita),
## y = frente (+ pra frente, - recuando). ZERO = usa velocidade_visual
## como frente (compatível com quem só alimenta o escalar).
var velocidade_local: Vector2 = Vector2.ZERO
var taxa_curva: float = 0.0  # rad/s do yaw (+ anti-horário de cima)
## x = subida do terreno (rad, + subindo), y = inclinação lateral.
var inclinacao_terreno: Vector2 = Vector2.ZERO
var cansaco: float = 0.0  # 0..1 visual (sem efeito de gameplay)
var dor: float = 0.0  # 0..1: mancar é "mancando"; dor é rosto/guarda
var perfil: String = ""  # marley|familia|kaick|vizinha|contaminado|sobrevivente
var expressao_atual: String = "neutro"
var estado_contaminado: String = ""
var morto: bool = false  # somente leitura (tocar_animacao("morte"))
var triangulos: Dictionary = {}
var triangulos_sombra: int = 0
var lod_atual: String = "medio"

signal animacao_terminou(nome: String)

var animacao_atual: String = ""

var gesto_pedido: String = "":
	set(valor):
		gesto_pedido = valor
		if valor != "":
			_gesto_diretor(valor)

var _opcoes: Dictionary = {}
var _raiz: Node3D
var _esqueleto: Skeleton3D
var _ossos: Dictionary = {}
var _boca: Node3D
var _olhos: Array = []
var _juntas: Dictionary = {}
var _altura: float = 1.9
var _postura: float = 0.0
var _materiais_pool: bool = false  # NPC temporário: materiais do pool
var _mat_roupa: ShaderMaterial
var _mat_cabelo: ShaderMaterial
var _mat_pele: ShaderMaterial
var _mochila: Node3D
var _pos_anterior: Vector3 = Vector3.ZERO
var _vel_mundo: Vector3 = Vector3.ZERO
var _primeiro_frame: bool = true

var _fase: float = 0.0
var _tempo: float = 0.0
var _vel_suave: float = 0.0
var _p_sentado: float = 0.0
var _p_agachado: float = 0.0
var _p_curvado: float = 0.0
var _p_carregando: float = 0.0
var _p_mancando: float = 0.0
var _p_falando: float = 0.0
var _p_rindo: float = 0.0
var _p_gesticulando: float = 0.0
var _gesto: int = 0
var _gesto_t: float = 0.0
var _gesto_dur: float = 2.4
var _proximo_gesto: float = 3.5
var _gesto_dir_tipo: String = ""
var _gesto_dir_t: float = 99.0
var _gesto_dir_dur: float = 1.7
var _olhar_alvo: Vector2 = Vector2.ZERO
var _olhar_atual: Vector2 = Vector2.ZERO
var _olhar_t: float = 2.0
var _piscar_t: float = 3.0
var _piscar_k: float = 0.0
var _escalada_tipo: String = ""
var _escalada_t: float = 1.0
var _sujeira: float = 0.05
var _anim_nome: String = ""
var _anim_t: float = 0.0
var _anim_dur: float = 1.0
var _anim_loop: bool = false
var _anim_segura: bool = false
var _anim_saindo: bool = false
var _anim_peso: float = 0.0
var _anim_boca: String = ""
var _anims: Dictionary = {}
var _rng := RandomNumberGenerator.new()
# --- Frente F: inércia/blend/facial/contaminado ---
var _vel_local: Vector2 = Vector2.ZERO
var _vel_local_ant: Vector2 = Vector2.ZERO
var _acel_local: Vector2 = Vector2.ZERO
var _curva_suave: float = 0.0
var _resp_fase: float = 0.0
var _p_cansaco: float = 0.0
var _p_dor: float = 0.0
var _dor_pulso: float = 0.0
var _dor_t: float = 5.0
var _suspiro_t: float = 7.0
var _suspiro: float = 0.0
var _impacto_pos: Vector2 = Vector2.ZERO  # pitch/roll do tronco
var _impacto_vel: Vector2 = Vector2.ZERO
var _expr_alvo: String = "neutro"
var _expr_intensidade: float = 1.0
var _expr_t: float = 0.0  # >0: volta a neutro ao zerar
var _expr_pesos: Dictionary = {}
var _sobrancelhas: Array = []
var _sobr_base: Array = []  # [pos, rot] por lado
var _rosto_falhou: bool = false  # recaptura já tentada nesta raiz
var _boca_base: Vector3 = Vector3.ZERO
var _olhar_mundo: Vector3 = Vector3.ZERO
var _olhar_ativo: bool = false
var _olhar_dur: float = 0.0
var _sacada: Vector2 = Vector2.ZERO
var _sacada_t: float = 0.8
var _cont_alerta: float = 0.0
var _cont_peso: float = 0.0
var _ataque_t: float = 99.0
var _ia_ligada_para: Node  # pai contaminado_no já conectado (sinais)
# LOD de animação: intervalo entre poses (0 = toda frame). Explícito
# vence o automático; acumulado carrega o delta inteiro pra pose
# andar na velocidade certa mesmo pulando frames.
var lod_animacao: String = ""  # "" auto|perto|medio|distante|longe
var _anim_intervalo_explicito: float = -1.0
var _anim_acumulado: float = 0.0
var _anim_intervalo_auto: float = 0.0
var _anim_checagem_t: float = 0.0
var _caido: float = 0.0
var _cross_pose: Dictionary = {}
var _cross_raiz: Vector3 = Vector3.ZERO
var _cross_t: float = 1.0
var _cross_dur: float = 0.28
var _ultima_pose_base: Dictionary = {}
var _ultima_raiz_base: Vector3 = Vector3.ZERO
var _ultima_pose_anim: Dictionary = {}
var _ultima_raiz_anim: Vector3 = Vector3.ZERO
var _anim_avisou: bool = false
# --- Frente AA: indivíduo/microvida/secundário/transições ---
var _fase_ind: float = 0.0  # fase dos micro-movimentos (seed)
var _ind_resp_freq: float = 1.0
var _ind_resp_amp: float = 1.0
var _ind_gesto_amp: float = 1.0
var _ind_ombro_assim: float = 0.0
var _ind_peso_pref: float = 0.0
var _ind_peso_amp: float = 1.0
var _ind_piscar: float = 1.0
# Assimetrias faciais estáveis: cada pessoa sorri, tensiona e enfatiza
# um lado do rosto de forma ligeiramente diferente.
var _face_sorriso_assim: float = 0.0
var _face_sobr_assim: float = 0.0
var _face_tensao: float = 0.0
var _piscar_assim: float = 0.0  # atraso minúsculo entre as pálpebras
var _l_perna: float = 0.92  # quadril->tornozelo (case da passada)
var _apoio: float = 0.0  # -1 peso na esquerda .. +1 na direita
var _apoio_alvo: float = 0.0
var _apoio_t: float = 4.0  # até a próxima transferência de peso
var _ofego: float = 0.0  # panting pós-corrida (sobe rápido, cai lento)
var _olhar_vel: Vector2 = Vector2.ZERO  # mola da cabeça (olhar)
var _olhar_alvo_ant: Vector2 = Vector2.ZERO
var _olho_rot: Vector2 = Vector2.ZERO  # rotação dos globos (suavizada)
var _gesto_peso: float = 0.0  # envelope suavizado do gesto idle
var _gesto_saindo: bool = false  # interrompido: sai em fade, sem pop
var _gesto_dir_ant_tipo: String = ""
var _gesto_dir_ant_t: float = 99.0
var _gesto_dir_ant_dur: float = 1.7
var _gesto_dir_cross: float = 1.0  # 0..1 crossfade entre gestos
var _mochila_base: Vector3 = Vector3.ZERO
var _mochila_rot: Vector2 = Vector2.ZERO  # pitch/roll da mola
var _mochila_rot_vel: Vector2 = Vector2.ZERO
var _mochila_bounce: float = 0.0
var _mochila_bounce_vel: float = 0.0
var _pivo_fase: float = 0.0  # passo de pivô ao virar no lugar
var _pivo_peso: float = 0.0
var _degrau_t: float = 99.0  # tempo desde o aviso de degrau
var _degrau_alt: float = 0.0  # + sobe / - desce (m)
var _degrau_lado: int = 1  # alterna a perna que lidera
var _compressao_peito: float = 0.0  # aperto do abraço (escala)
var _taxa_fase_atual: float = 0.0  # cadência da passada (respiração)
var _scroll_ativo: bool = false  # polegar rolando a tela
var _scroll_k: float = 0.0
var _scroll_pausa: float = 1.2  # lendo entre rolagens
var _scroll_leitura: float = 0.0  # progresso da leitura 0..1
var _scroll_ultimo: float = 0.0
# --- Frente BM: fala/facial close ---
var _rng_fala := RandomNumberGenerator.new()
var _boca_pecas: Dictionary = {}  # nome -> [nó, pos_base, escala_base]
var _olho_pecas: Array = []  # por olho: nome -> [nó, pos_base, escala_base]
var _fala_amp: float = 0.75
var _fala_dur_min: float = 0.14
var _fala_dur_max: float = 0.22
var _fala_pausa_min: float = 0.25
var _fala_pausa_max: float = 0.55
var _fala_frase_min: int = 4
var _fala_frase_max: int = 8
var _fala_sobr_ganho: float = 0.85
var _fala_cab_ganho: float = 0.8
var _fala_ataque: float = 22.0
var _fala_soltura: float = 13.0
var _fala_abertura: float = 0.0  # 0 fechada .. ~1 aberta (suavizada)
var _fala_alvo: float = 0.0
var _fala_largura: float = 1.0
var _fala_largura_alvo: float = 1.0
var _fala_t: float = 0.0  # até a próxima sílaba/pausa
var _fala_dur_atual: float = 0.18  # duração da sílaba corrente
var _fala_frase_restam: int = 5
var _fala_em_pausa: bool = false
var _fala_sobr: float = 0.0  # ênfase de sobrancelha 0..1
var _fala_sobr_alvo: float = 0.0
var _fala_cabeca: Vector2 = Vector2.ZERO  # micro pitch/roll da frase
var _fala_cabeca_alvo: Vector2 = Vector2.ZERO
var _fala_lenta: float = 0.0  # abertura em passa-baixa (aceno sutil)
var _fala_amplitude_ext: float = -1.0  # >=0: envelope da voz real
var _facial_abertura: float = 0.0
var _facial_largura: float = 1.0
var _facial_dy: float = 0.0
var _facial_rot: float = 0.0
# --- Frente BY: porte de arma (empunhadura idle/locomoção) ---
## Arma equipada cujo prop o gameplay pendura em pulso_d (Frente BO).
## "" = sem porte (pose de sempre). Somente leitura p/ quem chama;
## quem muda é definir_arma_porte().
var arma_porte_atual: String = ""
var _arma_porte: String = ""
var _p_porte: float = 0.0  # peso suavizado da camada de porte
var _porte_suave: Dictionary = {}  # alvo suavizado (crossfade de arma)
var _porte_arma_pose: String = ""  # ultima arma da pose (saida em fade)
var _fechar_porte_d: float = 0.0  # dedos da mão da arma (0..1)
var _fechar_porte_e: float = 0.0  # dedos da esquerda (espingarda)
# --- Frente CA: marcha/conversa/idle por eventos ---
## Fase da marcha (somente leitura): o player sincroniza a pisada
## audível com o contato do pé (fase = PI/2 + k*PI), não com uma
## distância média que dessincronizava do pé visível.
var fase_marcha: float = 0.0
var _marcha_k: float = 0.0  # envelope da passada (arranca/assenta)
var _p_vel: Dictionary = {}  # velocidade das molas de peso (_peso)
var _gesto_ultimo: int = 0
var _gesto_espelho: bool = false
var _gesto_amp_var: float = 1.0
var _conv_t: float = 0.0
var _conv_dur: float = 0.6
var _conv_de: Dictionary = {}
var _conv_para: Dictionary = {}
var _perna_bounce_t: float = 5.0  # balanço episódico da perna sentada
var _perna_bounce_k: float = 0.0
var _esc_cache: Dictionary = {}
# --- Frente 200: interacao casa + animacao natural + facial close ---
var explorando: bool = false  # olhar ao redor explorando a casa
var queda_visual: float = 0.0  # player: <0 caindo, >0 subindo (m/s)
var _pouso_t: float = 99.0
var _pouso_forca: float = 0.0
var _arranque: float = 0.0
var _parada_pos: float = 0.0
var _parada_vel: float = 0.0
var _v_ant200: float = 0.0
var _curva_lag: float = 0.0
var _escuta_t: float = 2.0
var _escuta_k: float = 0.0
var _fala_prepara: float = 0.0
var _falando_ant: bool = false
var _micro_passo_t: float = 6.0
var _micro_passo_k: float = 0.0
var _cruza_t: float = 5.0
var _cruza_k: float = 0.0
var _cel_duas: float = 0.0
var _cel_t: float = 4.0
var _explora_t: float = 0.0
var _explora_alvo: Vector2 = Vector2.ZERO
var _explora_atual: Vector2 = Vector2.ZERO
var _pecas_200: Dictionary = {}  # nome -> [no, pos_base, esc_base]
var _engole_k: float = 0.0
# --- Onda 500 (276-350): peso/tempo/facial que faltavam ---
var _pecas_500: Dictionary = {}  # nome -> [no, pos_base, esc_base]
var _sobr_fios500: Array = []  # por lado: seg -> [no, pos_base]
var _bacia_roll_lag: float = 0.0
var _tronco_yaw_lag: float = 0.0
var _cabeca_roll_lag: float = 0.0
var _lat_vel_ant: float = 0.0
var _parada_lat_pos: float = 0.0
var _parada_lat_vel: float = 0.0
var _parada_lat_cd: float = 0.0
var _recuo_t500: float = 0.0
var _ombro_epi_t: float = 5.0
var _ombro_epi_k: float = 0.0
var _ombro_epi_lado: float = 1.0
var _sentado_desliza_t: float = 7.0
var _sentado_desliza_k: float = 0.0
var _calcanhar_t: float = 4.0
var _calcanhar_k: float = 0.0
var _explora_baixo_t: float = 6.0
var _explora_baixo_k: float = 0.0
var _explora_baixo_dir: float = 1.0
var _pensa_t: float = 5.0
var _pensa_k: float = 0.0
var _palpebra_lag: float = 0.0
var _sorriso_t500: float = 0.0
var _fixacao_t500: float = 0.0
var _fechar_ant500: Array = [0.0, 0.0]  # k anterior por mao (soltar)
var _solta_t500: Array = [9.0, 9.0]  # tempo desde que a mao abriu


# ------------------------------------------------- API Frente F
## Blend próprio (sem AnimationTree: não há clipes assados, a pose é
## procedural por osso; árvore exigiria AnimationPlayer com clipes e
## perderia a mistura contínua locomoção+ação+facial). Camadas, da
## base ao topo: locomoção direcional -> posturas (sentado/agachado/
## curvado/carregando/mancando, pesos com amortecimento exponencial)
## -> idle vivo/gestos -> conversa/risada -> contaminado/cansaço/dor
## -> impacto (mola) -> escalada -> animação do diretor -> facial.
## Toda entrada é contínua: nenhum peso salta num frame.

func definir_movimento(local: Vector2, curva: float = 0.0,
		terreno: Vector2 = Vector2.ZERO) -> void:
	velocidade_local = local
	velocidade_visual = local.length()
	taxa_curva = curva
	inclinacao_terreno = terreno


func definir_perfil(nome: String) -> void:
	perfil = nome
	if nome == "contaminado" and estado_contaminado == "":
		estado_contaminado = "repouso"
	_aplicar_perfil_fala()


func expressoes_disponiveis() -> Array:
	return EXPRESSOES


## Envelope real da voz (0..1, por frame) p/ casar a boca com a
## fala sintetizada; -1 volta ao envelope procedural por sílaba.
func definir_fala_amplitude(valor: float) -> void:
	_fala_amplitude_ext = clampf(valor, -1.0, 1.15) if valor >= 0.0 else -1.0


## Ritmo/amplitude de fala por personagem (Frente BM). Identidade
## do elenco vence; perfil cobre Kaick/contaminado/fundo. Amaric
## grave e lento (sílaba longa, boca contida, cabeça quieta),
## Marquise expressiva (rápida, abre mais, sobrancelha/cabeça
## acompanham), Josias idoso (pausas longas, frase curta), Kaick
## jovem rápido, Marta média-expressiva, Marley contido.
func _aplicar_perfil_fala() -> void:
	var quem: String = str(_opcoes.get("identidade", ""))
	if quem == "vizinha":
		quem = "marta"
	if quem not in ["marley", "amaric", "marquise", "josias", "kaick",
			"marta", "contaminado"]:
		quem = perfil
	match quem:
		"marley":
			_fala_amp = 0.58
			_fala_dur_min = 0.16
			_fala_dur_max = 0.24
			_fala_pausa_min = 0.30
			_fala_pausa_max = 0.65
			_fala_frase_min = 4
			_fala_frase_max = 7
			_fala_sobr_ganho = 0.65
			_fala_cab_ganho = 0.55
			_fala_ataque = 20.0
			_fala_soltura = 12.0
		"amaric":
			_fala_amp = 0.52
			_fala_dur_min = 0.24
			_fala_dur_max = 0.36
			_fala_pausa_min = 0.40
			_fala_pausa_max = 0.85
			_fala_frase_min = 3
			_fala_frase_max = 6
			_fala_sobr_ganho = 0.5
			_fala_cab_ganho = 0.45
			_fala_ataque = 16.0
			_fala_soltura = 10.0
		"marquise":
			_fala_amp = 1.0
			_fala_dur_min = 0.12
			_fala_dur_max = 0.19
			_fala_pausa_min = 0.20
			_fala_pausa_max = 0.45
			_fala_frase_min = 5
			_fala_frase_max = 9
			_fala_sobr_ganho = 1.3
			_fala_cab_ganho = 1.15
			_fala_ataque = 26.0
			_fala_soltura = 15.0
		"josias":
			_fala_amp = 0.68
			_fala_dur_min = 0.22
			_fala_dur_max = 0.34
			_fala_pausa_min = 0.55
			_fala_pausa_max = 1.15
			_fala_frase_min = 3
			_fala_frase_max = 5
			_fala_sobr_ganho = 0.8
			_fala_cab_ganho = 0.6
			_fala_ataque = 17.0
			_fala_soltura = 10.0
		"kaick":
			_fala_amp = 0.82
			_fala_dur_min = 0.11
			_fala_dur_max = 0.17
			_fala_pausa_min = 0.18
			_fala_pausa_max = 0.40
			_fala_frase_min = 5
			_fala_frase_max = 10
			_fala_sobr_ganho = 1.0
			_fala_cab_ganho = 0.9
			_fala_ataque = 26.0
			_fala_soltura = 15.0
		"marta":
			_fala_amp = 0.85
			_fala_dur_min = 0.15
			_fala_dur_max = 0.22
			_fala_pausa_min = 0.28
			_fala_pausa_max = 0.60
			_fala_frase_min = 4
			_fala_frase_max = 8
			_fala_sobr_ganho = 1.05
			_fala_cab_ganho = 0.85
			_fala_ataque = 22.0
			_fala_soltura = 13.0
		"contaminado":
			_fala_amp = 0.72
			_fala_dur_min = 0.09
			_fala_dur_max = 0.30
			_fala_pausa_min = 0.35
			_fala_pausa_max = 1.0
			_fala_frase_min = 2
			_fala_frase_max = 5
			_fala_sobr_ganho = 0.4
			_fala_cab_ganho = 0.7
			_fala_ataque = 18.0
			_fala_soltura = 9.0
		_:
			_fala_amp = 0.75
			_fala_dur_min = 0.14
			_fala_dur_max = 0.22
			_fala_pausa_min = 0.25
			_fala_pausa_max = 0.55
			_fala_frase_min = 4
			_fala_frase_max = 8
			_fala_sobr_ganho = 0.85
			_fala_cab_ganho = 0.8
			_fala_ataque = 22.0
			_fala_soltura = 13.0


## Sílabas por eventos (Frente BM): cada sílaba tem duração,
## amplitude e largura próprias; consoante fecha a boca, sílaba
## tônica abre mais e levanta a sobrancelha, frase termina em
## pausa de verdade (boca fecha, piscar provável, cabeça muda de
## micro-pose). Substitui o seno+pausa binária que saltava
## ~7 mm num frame e era idêntico p/ todo o elenco.
func _atualizar_fala(delta: float) -> void:
	if not falando and _p_falando < 0.02:
		_fala_alvo = 0.0
		_fala_largura_alvo = 1.0
		_fala_sobr_alvo = 0.0
		_fala_cabeca_alvo = Vector2.ZERO
		_fala_t = 0.0
		_fala_em_pausa = false
	elif falando:
		_fala_t -= delta
		if _fala_t <= 0.0:
			if _fala_em_pausa:
				_fala_em_pausa = false
				_fala_frase_restam = _rng_fala.randi_range(
					_fala_frase_min, _fala_frase_max)
			_fala_frase_restam -= 1
			if _fala_frase_restam < 0:
				# Pausa entre frases: fecha, respira, pisca, recentra.
				_fala_em_pausa = true
				_fala_t = _rng_fala.randf_range(
					_fala_pausa_min, _fala_pausa_max)
				_fala_dur_atual = _fala_t
				_fala_alvo = _fala_amp * 0.03
				_fala_largura_alvo = 0.98
				_fala_sobr_alvo = 0.0
				_fala_cabeca_alvo = Vector2(
					_rng_fala.randf_range(-0.016, 0.020),
					_rng_fala.randf_range(-0.013, 0.013)) * _fala_cab_ganho
				if _piscar_k <= 0.0 and _rng_fala.randf() < 0.55:
					_piscar_t = minf(_piscar_t,
						_rng_fala.randf_range(0.02, 0.14))
			else:
				_fala_t = _rng_fala.randf_range(_fala_dur_min, _fala_dur_max)
				_fala_dur_atual = _fala_t
				var sorteio: float = _rng_fala.randf()
				if sorteio < 0.22:
					# Consoante de boca fechada (p/b/m): fecha mesmo.
					_fala_alvo = _fala_amp * _rng_fala.randf_range(0.03, 0.18)
				elif sorteio < 0.47:
					# Tônica: abre mais, sobrancelha acompanha.
					_fala_alvo = _fala_amp * _rng_fala.randf_range(0.85, 1.12)
					if _rng_fala.randf() < 0.6:
						_fala_sobr_alvo = _rng_fala.randf_range(0.45, 1.0)
				else:
					_fala_alvo = _fala_amp * _rng_fala.randf_range(0.25, 0.75)
					_fala_sobr_alvo *= 0.45
				# Vogal aberta estreita um tico, fechada alarga.
				_fala_largura_alvo = clampf(1.07 - _fala_alvo * 0.24
					+ _rng_fala.randf_range(-0.05, 0.07), 0.82, 1.10)
	if _fala_amplitude_ext >= 0.0 and falando:
		# Envelope da voz real vence o alvo procedural da sílaba.
		_fala_alvo = clampf(_fala_amplitude_ext, 0.0, 1.15) * _fala_amp
		_fala_largura_alvo = clampf(1.07 - _fala_alvo * 0.24, 0.82, 1.10)
	# Soltura no fim da sílaba: a boca fecha um tico antes da
	# próxima (oscilação de fala, não platô de boca aberta).
	var alvo_efetivo: float = _fala_alvo
	if falando and not _fala_em_pausa and _fala_amplitude_ext < 0.0 \
			and _fala_dur_atual > 0.01 \
			and _fala_t < _fala_dur_atual * 0.45:
		alvo_efetivo = _fala_alvo * 0.38
	var taxa: float = _fala_ataque if alvo_efetivo > _fala_abertura \
		else _fala_soltura
	_fala_abertura = lerpf(_fala_abertura, alvo_efetivo,
		1.0 - exp(-delta * taxa))
	_fala_largura = lerpf(_fala_largura, _fala_largura_alvo,
		1.0 - exp(-delta * 9.0))
	_fala_sobr = lerpf(_fala_sobr, _fala_sobr_alvo,
		1.0 - exp(-delta * (5.0 if _fala_sobr_alvo > _fala_sobr else 3.0)))
	_fala_cabeca = _fala_cabeca.lerp(_fala_cabeca_alvo,
		1.0 - exp(-delta * 3.2))
	# A mandíbula acompanha a sílaba com ataque mais vivo e retorno
	# mais pesado, evitando uma abertura que pareça flutuar em platôs.
	var taxa_mandibula: float = 3.1 if _fala_abertura > _fala_lenta \
		else 2.0
	_fala_lenta = lerpf(_fala_lenta, _fala_abertura,
		1.0 - exp(-delta * taxa_mandibula))


## Boca por peças (Frente BM): abertura 0..~1.1 (negativo = lábios
## apertados). Lábio inferior desce como mandíbula e recua um tico,
## superior sobe pouco, cavidade escura (LinhaBoca) abre entre
## eles, lábios afinam ao abrir e a largura acompanha a vogal.
## Sem escalar o nó inteiro: lábio não infla nem atravessa o
## queixo, e não há dente p/ atravessar (cavidade lê interior).
func _aplicar_boca(abertura: float, largura: float, dy: float,
		rot_z: float) -> void:
	if not is_instance_valid(_boca):
		return
	var a: float = clampf(abertura, -0.25, 1.15)
	var a_pos: float = maxf(a, 0.0)
	var aperto: float = maxf(-a, 0.0)
	var k: float = _altura / 1.8
	_boca.scale = Vector3(
		clampf(largura * (1.0 - 0.10 * a_pos), 0.6, 1.48), 1.0, 1.0)
	_boca.position = _boca_base + Vector3(0.0,
		dy - a_pos * 0.0016 * k, a_pos * 0.0005 * k)
	_boca.rotation.z = rot_z
	for nome_peca: String in _boca_pecas.keys():
		var entrada: Array = _boca_pecas[nome_peca] as Array
		var peca: Node3D = entrada[0] as Node3D
		if not is_instance_valid(peca):
			continue
		var pos_base: Vector3 = entrada[1] as Vector3
		var esc_base: Vector3 = entrada[2] as Vector3
		match nome_peca:
			"LabioSuperior":
				peca.position = pos_base + Vector3(0.0,
					a_pos * 0.0021 * k - aperto * 0.0028 * k, 0.0)
				peca.scale = Vector3(esc_base.x * (1.0 - 0.04 * a_pos),
					esc_base.y * (1.0 - 0.16 * a_pos + 0.10 * aperto),
					esc_base.z)
			"LabioInferior":
				peca.position = pos_base + Vector3(0.0,
					-a_pos * 0.0080 * k + aperto * 0.0042 * k,
					-a_pos * 0.0018 * k)
				peca.scale = Vector3(esc_base.x * (1.0 - 0.05 * a_pos),
					esc_base.y * (1.0 - 0.20 * a_pos + 0.08 * aperto),
					esc_base.z)
			"LinhaBoca":
				# Avança ao abrir: sem furo na malha do rosto, a
				# cavidade precisa ficar à frente da pele entre os
				# lábios, senão o vão mostra pele (boca de boneco).
				peca.position = pos_base + Vector3(0.0,
					-a_pos * 0.0019 * k, a_pos * 0.0048 * k)
				peca.scale = Vector3(esc_base.x * (1.0 - 0.10 * a_pos),
					maxf(0.018, esc_base.y + a_pos * 0.58),
					esc_base.z)


## duracao > 0: expressão temporária, volta a neutro sozinha.
func definir_expressao(nome: String, intensidade: float = 1.0,
		duracao: float = 0.0) -> bool:
	if nome not in EXPRESSOES:
		return false
	# Mudanças emocionais importantes costumam vir acompanhadas
	# de um piscar curto: ajuda a marcar a reação sem congelar o rosto.
	# Alegria pisca menos; medo/surpresa/tristeza tendem a piscar
	# quando a atenção muda de estado.
	if nome != _expr_alvo and _piscar_k <= 0.0:
		var chance_piscar: float = 0.0
		match nome:
			"medo", "surpresa", "tristeza", "sofrimento":
				chance_piscar = 0.48
			"alegria":
				chance_piscar = 0.22
		if chance_piscar > 0.0 and _rng.randf() < chance_piscar:
			_piscar_t = minf(_piscar_t, _rng.randf_range(0.035, 0.11))
	_expr_alvo = nome
	expressao_atual = nome
	_expr_intensidade = clampf(intensidade, 0.0, 1.0)
	_expr_t = duracao
	return true


## Olhos lideram, cabeça segue com atraso. duracao 0 = até limpar.
func olhar_para(pos_mundo: Vector3, duracao: float = 0.0) -> void:
	_olhar_mundo = pos_mundo
	_olhar_ativo = true
	_olhar_dur = duracao


func limpar_olhar() -> void:
	_olhar_ativo = false
	_olhar_dur = 0.0


## Gesto do diretor (prólogo): além dos gestos corporais
## (risada/enfase/suspiro/olhar/servir/beijo/beber/celular), aceita
## encenação facial pelo mesmo canal que o diretor já entrega via
## gesto_pedido — sem exigir sintaxe nova no gameplay:
##   "expr_<nome>"   -> definir_expressao(nome, intensidade da cena)
##                      (persiste até o próximo expr_; neutro limpa)
##   "olhar_<ator>"  -> olhar_para(olhos do ator nomeado na cena:
##                      marley/amaric/marquise/josias/marta/kaick/tv)
##   "olhar_limpar"  -> limpar_olhar() (sem isto o olhar de uma cena
##                      vazava p/ seguinte: Marley carregava o
##                      olhar_amaric pelo quarto/escombros)
##   "expr_limpar"   -> definir_expressao("neutro") (alias do
##                      expr_neutro, que já existia)
## Intensidade por expressão: medo/tristeza/alegria de cena são
## legíveis sem virar careta; surpresa/sofrimento pedem mais.
const _EXPR_CENA_INTENSIDADE: Dictionary = {
	"neutro": 1.0, "alegria": 0.75, "tristeza": 0.8, "medo": 0.85,
	"surpresa": 0.9, "sofrimento": 0.9, "raiva": 0.7,
	"contaminado": 0.8}
const _ATOR_NO_CENA: Dictionary = {
	"marley": "Marley", "amaric": "Amaric", "marquise": "Marquise",
	"josias": "Josias", "marta": "DonaMarta", "kaick": "Kaick",
	"tv": "TVLigada"}


## Ajusta microvida e linguagem corporal por identidade do elenco.
## Mantém a variação aleatória individual como base; o perfil só dá
## uma assinatura consistente, sem transformar ninguém em caricatura.
func _aplicar_perfil_atuacao(identidade: String) -> void:
	var ajuste: Dictionary = {}
	match identidade:
		"marley":
			ajuste = {"gesto": 0.88, "respiracao": 1.04, "peso": 0.82,
				"apoio": 0.04, "tensao": 1.02, "piscar": 1.08,
				"assimetria": 0.025}
		"amaric":
			ajuste = {"gesto": 0.76, "respiracao": 0.88, "peso": 0.78,
				"apoio": 0.13, "tensao": 1.16, "piscar": 0.88,
				"assimetria": -0.035}
		"marquise":
			ajuste = {"gesto": 1.12, "respiracao": 1.03, "peso": 0.9,
				"apoio": -0.06, "tensao": 0.94, "piscar": 1.12,
				"assimetria": 0.055}
		"josias":
			ajuste = {"gesto": 0.62, "respiracao": 0.78, "peso": 0.72,
				"apoio": 0.18, "tensao": 1.1, "piscar": 0.92,
				"assimetria": -0.02}
		_:
			return
	_ind_gesto_amp = clampf(_ind_gesto_amp * float(ajuste.get("gesto", 1.0)), 0.55, 1.35)
	_ind_resp_freq = clampf(_ind_resp_freq * float(ajuste.get("respiracao", 1.0)), 0.65, 1.3)
	_ind_peso_pref = clampf(_ind_peso_pref * float(ajuste.get("peso", 1.0)) + float(ajuste.get("apoio", 0.0)), -0.55, 0.55)
	_face_tensao = clampf(_face_tensao * float(ajuste.get("tensao", 1.0)), 0.75, 1.35)
	_ind_piscar = clampf(_ind_piscar * float(ajuste.get("piscar", 1.0)), 0.65, 1.4)
	_face_sorriso_assim = clampf(_face_sorriso_assim + float(ajuste.get("assimetria", 0.0)), -0.3, 0.3)


func _gesto_diretor(valor: String) -> void:
	if valor == "olhar_limpar":
		limpar_olhar()
		return
	if valor == "expr_limpar":
		definir_expressao("neutro", 1.0)
		return
	if valor.begins_with("expr_"):
		var nome_expr: String = valor.trim_prefix("expr_")
		definir_expressao(nome_expr,
			float(_EXPR_CENA_INTENSIDADE.get(nome_expr, 0.8)))
		return
	if valor.begins_with("olhar_"):
		_olhar_ator_cena(valor.trim_prefix("olhar_"))
		return
	# Crossfade com o gesto anterior ainda vivo: trocar de gesto no
	# meio não pode teleportar o braço (pop medido de ~1 rad/frame).
	if _gesto_dir_tipo != "" and _gesto_dir_t < _gesto_dir_dur:
		_gesto_dir_ant_tipo = _gesto_dir_tipo
		_gesto_dir_ant_t = _gesto_dir_t
		_gesto_dir_ant_dur = _gesto_dir_dur
		_gesto_dir_cross = 0.0
	_gesto_dir_tipo = valor
	_gesto_dir_t = 0.0
	_gesto_dir_dur = 1.7
	match valor:
		"reagir_susto": _gesto_dir_dur = 1.1
		"reagir_ternura": _gesto_dir_dur = 2.4
		"reagir_riso": _gesto_dir_dur = 1.9
		"reagir_chamado_gesto": _gesto_dir_dur = 1.4
		"apontar": _gesto_dir_dur = 2.0
		"vem_ca": _gesto_dir_dur = 1.8
		"espera": _gesto_dir_dur = 1.9


## Olhar pra outro ator da cena pelo nome do roteiro: resolve o nó
## na árvore (elenco do gameplay) e mira na altura dos olhos dele.
## Alvo fora de cena/inexistente = mantém o olhar atual (nunca
## quebra a encenação). A posição é a do início do passo; quem
## dirige reemite o olhar a cada troca de plano/fala.
func _olhar_ator_cena(ator: String) -> void:
	if not is_inside_tree():
		return
	var nome_no: String = String(_ATOR_NO_CENA.get(ator, ""))
	if nome_no == "":
		return
	var raiz_cena: Node = get_tree().current_scene
	if raiz_cena == null:
		raiz_cena = get_tree().root
	var alvo: Node = raiz_cena.find_child(nome_no, true, false)
	if alvo == null or not (alvo is Node3D) or alvo == self \
			or alvo == get_parent():
		return
	var pos_alvo: Vector3 = (alvo as Node3D).global_position
	# Olhos do alvo (TV: centro da tela fica ~1,05m; ator sentado ou
	# em pé, 1,35m lê como rosto sem mirar no topo da cabeça).
	pos_alvo.y += 1.05 if ator == "tv" else 1.35
	olhar_para(pos_alvo)


## Empurrão/golpe/queda: direção no espaço do corpo (x lateral,
## y frente), força ~0,5 (esbarrão) a 2,5 (golpe forte).
func aplicar_impacto(dir_local: Vector2, forca: float) -> void:
	var d: Vector2 = dir_local.normalized() if dir_local.length() > 0.01 \
		else Vector2(0.0, 1.0)
	_impacto_vel += Vector2(d.y, -d.x) * clampf(forca, 0.0, 3.0) * 2.6
	# Secundário: roupa/cabelo/mochila levam o empurrão junto (antes
	# só o tronco reagia e o tecido ficava colado no impacto).
	var empurrao_mundo: Vector3 = global_transform.basis \
		* Vector3(d.x, 0.25, d.y) * clampf(forca, 0.0, 3.0) * 0.16
	if _mat_roupa != null:
		Tecido.impulso(_mat_roupa, empurrao_mundo)
	if _mat_cabelo != null:
		Tecido.impulso(_mat_cabelo, empurrao_mundo * 0.7)
	_mochila_rot_vel += Vector2(d.y, -d.x) * clampf(forca, 0.0, 3.0) * 0.55
	if forca > 0.8:
		definir_expressao("sofrimento", clampf(forca * 0.45, 0.0, 1.0), 1.4)


## Degrau/soleira/escada da casa: o player avisa a altura real
## (+ sobe, - desce, até ~0,36m) e a perna que lidera levanta na
## medida (subir) ou alcança com a ponta e cede (descer), em vez
## de a cápsula teleportar e o corpo só suavizar no eixo Y.
## Pouso (player avisa a forca): absorcao em camadas com atraso
## joelho -> quadril -> tronco -> cabeca (Frente 200).
func avisar_pouso(forca: float) -> void:
	if morto:
		return
	_pouso_forca = clampf(forca, 0.0, 2.0)
	_pouso_t = 0.0


func avisar_degrau(altura: float) -> void:
	if absf(altura) < 0.03 or morto:
		return
	_degrau_alt = clampf(altura, -0.40, 0.40)
	_degrau_t = 0.0
	_degrau_lado = 1 - _degrau_lado


## Estados da IA (docs/ia-e-sistemas.md): repouso, patrulha, suspeita,
## investigar, perseguir, atacar, buscar, perder_alvo, recuar_ferido,
## fugindo, neutralizado. alerta 0..1 modula foco/tremor.
## Contrato de sincronia: o telegraph só (re)começa na TRANSIÇÃO pra
## "atacar" (ou em iniciar_ataque_contaminado, ligado ao sinal
## ataque_iniciado da IA) — chamar isto todo frame com o mesmo estado
## não reinicia nada, então integração por polling e por sinal podem
## coexistir sem dessincronizar os 0,45s.
func definir_estado_contaminado(estado: String, alerta: float = 0.0) -> void:
	var mudou: bool = estado != estado_contaminado
	if mudou and estado == "atacar":
		_ataque_t = 0.0
		_anim_acumulado = 0.0  # telegraph nunca espera o LOD
	estado_contaminado = estado
	_cont_alerta = clampf(alerta, 0.0, 1.0)
	if estado != "":
		perfil = "contaminado"
	if estado == "neutralizado":
		morto = true
	elif estado != "":
		morto = false
	if mudou and estado != "":
		_expressao_do_estado(estado)


## Início do ataque pela IA (sinal ataque_iniciado): zera o relógio
## do telegraph no mesmo frame em que a IA começa a contar os 0,45s.
func iniciar_ataque_contaminado() -> void:
	_ataque_t = 0.0
	_anim_acumulado = 0.0
	estado_contaminado = "atacar"
	perfil = "contaminado"
	morto = false
	_expressao_do_estado("atacar")


## Fase atual do ataque: "" | "telegraph" | "golpe" | "cooldown".
func fase_ataque() -> String:
	if estado_contaminado != "atacar":
		return ""
	if _ataque_t < TELEGRAPH_ATAQUE_S:
		return "telegraph"
	if _ataque_t < TELEGRAPH_ATAQUE_S + GOLPE_ATAQUE_S:
		return "golpe"
	return "cooldown"


## 0..1 do telegraph (1 = golpe caindo agora, junto do dano da IA).
func progresso_telegraph() -> float:
	if estado_contaminado != "atacar":
		return 0.0
	return clampf(_ataque_t / TELEGRAPH_ATAQUE_S, 0.0, 1.0)


## Expressão facial por estado — só na transição (nunca por frame):
## quem manda no rosto entre transições continua sendo o diretor via
## definir_expressao; o estado seguinte retoma daqui.
func _expressao_do_estado(estado: String) -> void:
	match estado:
		"repouso", "patrulha":
			definir_expressao("contaminado", 0.55)
		"suspeita", "investigar", "buscar", "perder_alvo":
			definir_expressao("contaminado", 0.8)
		"perseguir":
			definir_expressao("raiva", 0.85)
		"atacar":
			definir_expressao("raiva", 1.0)
		"recuar_ferido":
			definir_expressao("sofrimento", 0.9)
		"fugindo":
			definir_expressao("medo", 0.85)
		"neutralizado":
			definir_expressao("sofrimento", 0.6, 2.5)


## Liga o corpo aos sinais do nó pai quando ele é um contaminado_no
## (estado_mudou/ataque_iniciado/neutralizado/recuou_ferido): o
## telegraph e as expressões passam a seguir a IA sem o gameplay
## precisar chamar nada por frame. Pai sem esses sinais (Marley,
## família, Marta) = nada acontece. Idempotente por pai.
func _ligar_ia_do_pai() -> void:
	var pai: Node = get_parent()
	if pai == null or pai == _ia_ligada_para:
		return
	if not (pai.has_signal("ataque_iniciado")
			and pai.has_signal("estado_mudou")
			and pai.has_method("estado_nome")):
		return
	_ia_ligada_para = pai
	pai.connect("ataque_iniciado", iniciar_ataque_contaminado)
	pai.connect("estado_mudou", _ao_ia_estado_mudou)
	if pai.has_signal("neutralizado"):
		pai.connect("neutralizado", _ao_ia_neutralizado)
	if pai.has_signal("recuou_ferido"):
		pai.connect("recuou_ferido", _ao_ia_recuou_ferido)
	# Estado inicial (ex.: sentado da Cena 7 em repouso).
	var inicial: String = String(pai.call("estado_nome"))
	if inicial in NOMES_ESTADO_IA:
		definir_estado_contaminado(inicial, _alerta_da_ia())


func _alerta_da_ia() -> float:
	if _ia_ligada_para == null:
		return _cont_alerta
	var ia: Variant = _ia_ligada_para.get("ia")
	if ia != null and ia.has_method("alerta"):
		return clampf(float(ia.call("alerta")), 0.0, 1.0)
	return _cont_alerta


func _ao_ia_estado_mudou(_de: int, para: int) -> void:
	if para >= 0 and para < NOMES_ESTADO_IA.size():
		definir_estado_contaminado(String(NOMES_ESTADO_IA[para]),
			_alerta_da_ia())


func _ao_ia_neutralizado() -> void:
	definir_estado_contaminado("neutralizado", _cont_alerta)


func _ao_ia_recuou_ferido() -> void:
	# O estado_mudou pra recuar_ferido/fugindo também dispara; aqui é
	# só a careta imediata do golpe que fez ele recuar.
	definir_expressao("sofrimento", 1.0, 1.6)
	aplicar_impacto(Vector2(0.0, 1.0), 0.9)


## LOD de animação explícito (integração por distância/setor):
## "perto" = toda frame, "medio" = 30Hz, "longe"/"distante" = 15Hz
## (distante é alias de longe aqui), "" = volta
## ao automático. A pose usa o delta acumulado, então a velocidade
## do movimento não muda — só a taxa de amostragem da pose.
func definir_lod_animacao(nivel: String) -> void:
	lod_animacao = nivel
	match nivel:
		"perto":
			_anim_intervalo_explicito = 0.0
		"medio":
			_anim_intervalo_explicito = 1.0 / 30.0
		"longe", "distante":
			_anim_intervalo_explicito = 1.0 / 15.0
		_:
			lod_animacao = ""
			_anim_intervalo_explicito = -1.0
	_anim_acumulado = 0.0


## Taxa explícita em Hz (<= 0 = toda frame). Vence o automático.
func definir_taxa_animacao(hz: float) -> void:
	_anim_intervalo_explicito = 1.0 / hz if hz > 0.0 else 0.0
	_anim_acumulado = 0.0


func _intervalo_animacao() -> float:
	if _anim_intervalo_explicito >= 0.0:
		return _anim_intervalo_explicito
	if lod_atual == "longe" or lod_atual == "distante":
		# Malha longe/distante = corpo longe: pose a 20Hz (distante
		# tratado como longe — a 12-17m ninguém lê pose a 60Hz).
		return 1.0 / 20.0
	return _anim_intervalo_auto


func _nivel_qualidade() -> int:
	if is_inside_tree():
		var cfg: Node = get_tree().root.get_node_or_null("Config")
		if cfg != null and cfg.has_method("nivel_atual"):
			return int(cfg.call("nivel_atual"))
	return 1


func _ready() -> void:
	# Animação nunca pode nascer desligada (setor/pausa herdada):
	# personagem vivo é requisito, não enfeite.
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)
	_ligar_ia_do_pai()
	# Dessincroniza a checagem de distância do LOD entre NPCs (não
	# pode todo mundo medir câmera no mesmo frame).
	_anim_checagem_t = randf() * 0.3


func montar(opcoes: Dictionary) -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)
	_ligar_ia_do_pai()
	# Identidade do fundo (Frente AZ): corpo_humano deriva porte/
	# etnia/cabelo/barba/roupa/postura/cansaço da identidade (elenco
	# principal intacto). Genérico sem identidade ganha balde da
	# instância (0..7) p/ não clonar lado a lado sem explodir o
	# cache de malhas — no máximo 8 assinaturas por opções iguais.
	var op_var: Dictionary = opcoes.duplicate()
	if str(op_var.get("identidade", "")) in ["", "generico"] \
			and not op_var.has("semente_variedade"):
		op_var["semente_variedade"] = int(get_instance_id() % 8)
	_opcoes = CorpoHumano.aplicar_variedade(op_var)
	opcoes = _opcoes
	_altura = float(opcoes.get("altura", 1.9))
	_postura = clampf(float(opcoes.get("postura", 0.0)), 0.0, 1.0)
	if opcoes.has("cansaco"):
		cansaco = clampf(float(opcoes["cansaco"]), 0.0, 1.0)
	lod_atual = str(opcoes.get("lod", "medio"))
	var nivel: int = _nivel_qualidade()
	# Seed do indivíduo (Frente AA): explícita vence; elenco nomeado
	# (identidade única) tem traços estáveis entre sessões; fundo
	# (contaminado/vizinho/sobrevivente/genérico) varia por instância
	# pra ninguém respirar/piscar/transferir peso em coro.
	var identidade_op: String = str(opcoes.get("identidade", ""))
	var fundo: bool = bool(opcoes.get("contaminado", false)) \
		or str(opcoes.get("perfil", "")) in ["contaminado", "vizinho",
			"sobrevivente"] or identidade_op in ["", "contaminado",
			"generico"] or identidade_op.begins_with("vizinho_") \
		or identidade_op.begins_with("vizinha_") \
		or identidade_op.begins_with("sobrevivente_")
	var semente_anim: float
	if opcoes.has("semente_anim"):
		semente_anim = float(opcoes["semente_anim"])
	elif fundo:
		semente_anim = float(get_instance_id() % 100000)
	else:
		semente_anim = float(absi(identidade_op.hash()) % 100000)
	var rng_ind := RandomNumberGenerator.new()
	rng_ind.seed = int(semente_anim * 7919.0) + 12345
	_fase_ind = rng_ind.randf_range(0.0, TAU)
	_ind_resp_freq = rng_ind.randf_range(0.92, 1.09)
	_ind_resp_amp = rng_ind.randf_range(0.85, 1.16)
	_ind_gesto_amp = rng_ind.randf_range(0.85, 1.12)
	_ind_ombro_assim = rng_ind.randf_range(-0.022, 0.022)
	_ind_peso_pref = rng_ind.randf_range(-0.38, 0.38)
	_ind_peso_amp = rng_ind.randf_range(0.72, 1.18)
	_ind_piscar = rng_ind.randf_range(0.85, 1.22)
	# Traços faciais sutis e persistentes: não mudam a identidade a
	# cada fala, mas impedem sorrisos e caretas perfeitamente espelhados.
	_face_sorriso_assim = rng_ind.randf_range(-0.18, 0.18)
	_face_sobr_assim = rng_ind.randf_range(-0.0007, 0.0007)
	_face_tensao = rng_ind.randf_range(0.88, 1.12)
	_piscar_assim = rng_ind.randf_range(-0.035, 0.035)
	# Relógios dessincronizados já no nascimento.
	_resp_fase = rng_ind.randf_range(0.0, TAU)
	_proximo_gesto = rng_ind.randf_range(2.5, 8.0)
	_piscar_t = rng_ind.randf_range(0.8, 4.0)
	_olhar_t = rng_ind.randf_range(0.5, 3.0)
	# A assinatura do elenco é aplicada depois do sorteio individual:
	# mantém pequenas diferenças pessoais sem perder a identidade.
	_aplicar_perfil_atuacao(identidade_op)
	_apoio = _ind_peso_pref
	_apoio_alvo = _ind_peso_pref
	_apoio_t = rng_ind.randf_range(2.0, 6.0)
	_sacada_t = rng_ind.randf_range(0.3, 1.2)
	# Fala com seed do indivíduo: elenco repete o ritmo próprio,
	# fundo não fala em coro (Frente BM).
	_rng_fala.seed = int(semente_anim * 104729.0) + 999331
	_fala_abertura = 0.0
	_fala_alvo = 0.0
	_fala_t = 0.0
	_fala_em_pausa = false
	_fala_frase_restam = 5
	# Semente do tecido amarrada ao indivíduo (fase de trama/vento
	# estável p/ elenco, própria p/ fundo).
	var semente: float = fmod(absf(semente_anim) * 0.371, 20.0)
	# Era: antes limpo, depois poeira. Sujeira direta vence a era,
	# mas "antes" trava o teto (ninguém janta coberto de cinza).
	var era: String = str(opcoes.get("era", ""))
	_sujeira = float(opcoes.get("sujeira", -1.0))
	if _sujeira < 0.0:
		_sujeira = 0.42 if era == "depois" else 0.05
	if era == "antes":
		_sujeira = minf(_sujeira, 0.08)
	_sujeira = clampf(_sujeira, 0.0, 1.0)
	# NPC temporário (vizinho/sobrevivente de fundo): materiais vêm
	# do pool do tecido e voltam na morte/remontagem — elenco fixo
	# (Marley/família) mantém material próprio, como antes.
	_materiais_pool = bool(opcoes.get("temporario", false)) \
		or bool(opcoes.get("pool_materiais", false))
	_criar_materiais(nivel, semente,
		str(opcoes.get("estilo_cabelo", "social")))
	if bool(opcoes.get("contaminado", false)):
		definir_perfil("contaminado")
	elif opcoes.has("perfil"):
		definir_perfil(str(opcoes["perfil"]))
	_aplicar_perfil_fala()
	_reconstruir()


## Materiais roupa/pele/cabelo (montar e definir_era): NPC
## temporário retira do pool do tecido (obter_material) e devolve
## os anteriores; elenco fixo cria material próprio. Cabelo fosco
## por estilo (o padrão antigo lia capacete de plástico no close;
## social com sheen contido separa mecha sem virar silhueta preta).
func _criar_materiais(nivel: int, semente: float,
		estilo_cab: String) -> void:
	_devolver_materiais()
	# Desgaste de borda (Frente AZ): sobrevivente/contaminado com
	# roupa gasta; vizinho de antes quase novo. 3 níveis só.
	var desgaste: float = 0.12
	if str(_opcoes.get("perfil", "")) in ["sobrevivente", "contaminado"] \
			or bool(_opcoes.get("contaminado", false)) or _sujeira >= 0.6:
		desgaste = 0.55
	elif _sujeira >= 0.3:
		desgaste = 0.35
	var op_roupa: Dictionary = {
		"nivel": nivel, "semente": semente, "desgaste": desgaste,
		"sujeira": _sujeira, "gap": 0.014, "rugosidade": 0.94,
		"escala_trama": 680.0, "altura": _altura}
	var op_pele: Dictionary = {
		"nivel": nivel, "semente": semente + 7.3,
		"sujeira": _sujeira * 0.75, "rugosidade": 0.72,
		"altura": _altura}
	var fio_escala: float = 560.0
	var cab_rugosidade: float = 0.86
	var cab_brilho: float = 0.10
	match estilo_cab:
		"cacheado":
			fio_escala = 460.0
			cab_rugosidade = 0.90
		"comprido":
			fio_escala = 620.0
			cab_rugosidade = 0.80
			cab_brilho = 0.12
		"curto", "coque":
			fio_escala = 520.0
			cab_rugosidade = 0.88
			cab_brilho = 0.08
		"grisalho":
			fio_escala = 560.0
			cab_rugosidade = 0.95
			cab_brilho = 0.03
	var op_cabelo: Dictionary = {
		"nivel": nivel, "semente": semente + 3.1,
		"rugosidade": cab_rugosidade, "brilho": cab_brilho,
		"escala_fio": fio_escala, "sujeira": _sujeira * 0.35,
		"amplitude": 0.03, "fio_no_u": true}
	if _materiais_pool:
		_mat_roupa = Tecido.obter_material("roupa", op_roupa)
		_mat_pele = Tecido.obter_material("pele", op_pele)
		_mat_cabelo = Tecido.obter_material("cabelo", op_cabelo)
	else:
		_mat_roupa = Tecido.material_roupa(op_roupa)
		_mat_pele = Tecido.material_pele(op_pele)
		_mat_cabelo = Tecido.material_cabelo(op_cabelo)


## Devolve os 3 materiais ao pool (só NPC temporário; material de
## elenco fixo nunca entra no pool). Idempotente.
func _devolver_materiais() -> void:
	if not _materiais_pool:
		return
	if _mat_roupa != null:
		Tecido.devolver_material("roupa", _mat_roupa)
		_mat_roupa = null
	if _mat_pele != null:
		Tecido.devolver_material("pele", _mat_pele)
		_mat_pele = null
	if _mat_cabelo != null:
		Tecido.devolver_material("cabelo", _mat_cabelo)
		_mat_cabelo = null


func _notification(what: int) -> void:
	# PREDELETE (não _exit_tree): sair da árvore pode ser temporário
	# e a malha continuaria apontando pro material devolvido/reusado
	# por outro NPC. Morrendo, a malha morre junto — devolve seguro.
	if what == NOTIFICATION_PREDELETE:
		_devolver_materiais()


## Troca a era depois de montado (Marley janta limpo no prólogo e
## acorda coberto de cinza pós-bomba): recalcula sujeira/materiais e
## reconstrói a malha mantendo estado (sentado/agachado/mochila).
## Chamado sob tela preta — a reconstrução não aparece pro jogador.
func definir_era(era: String) -> void:
	if _opcoes.is_empty() or str(_opcoes.get("era", "")) == era:
		return
	_opcoes["era"] = era
	_opcoes.erase("sujeira")
	_sujeira = 0.42 if era == "depois" else 0.05
	if era == "antes":
		_sujeira = minf(_sujeira, 0.08)
	_criar_materiais(_nivel_qualidade(), _rng.randf_range(0.0, 20.0),
		str(_opcoes.get("estilo_cabelo", "social")))
	_reconstruir()


func definir_lod(lod: String) -> void:
	if lod == lod_atual or _opcoes.is_empty():
		return
	lod_atual = lod
	_reconstruir()


func _reconstruir() -> void:
	var tinha_mochila: bool = is_instance_valid(_mochila)
	# Limpa as referências cacheadas ANTES de liberar a raiz: nenhum
	# caminho (reentrância, free externo, troca de LOD/era) pode
	# enxergar nó liberado em _sobrancelhas/_olhos/_boca/_esqueleto.
	_sobrancelhas.clear()
	_sobr_base.clear()
	_boca_pecas.clear()
	_pecas_200.clear()
	_olho_pecas.clear()
	_rosto_falhou = false
	_olhos = []
	_boca = null
	_esqueleto = null
	_ossos = {}
	_mochila = null
	if is_instance_valid(_raiz):
		remove_child(_raiz)
		_raiz.free()
	_raiz = null
	var op: Dictionary = _opcoes.duplicate()
	op["lod"] = lod_atual
	# Mesma sujeira do tecido na pele (mãos/antebraço/rosto): pós-bomba
	# quem chama passa "sujeira" alta e ganha poeira + arranhão leve.
	op["sujeira_pele"] = _sujeira
	# Identidade do Marley (referência fotográfica do usuário, forma —
	# nunca textura): cavanhaque + social + jovem só ele tem no elenco.
	# corpo_humano usa p/ pele morena clara, olhos castanho-esverdeados,
	# sobrancelha grossa, lábios cheios, franja ondulada e físico enxuto.
	if not op.has("identidade") and bool(op.get("cavanhaque", false)) \
			and str(op.get("estilo_cabelo", "")) == "social" \
			and float(op.get("idade", 0.15)) <= 0.2:
		op["identidade"] = "marley"
		if not op.has("ombros"):
			op["ombros"] = 1.06
	op["material_roupa"] = _mat_roupa
	op["material_cabelo"] = _mat_cabelo
	op["material_pele"] = _mat_pele
	if not op.has("idade"):
		op["idade"] = 0.85 if str(op.get("estilo_cabelo", "")) == "grisalho" \
			else 0.18
	var r: Dictionary = CorpoHumano.montar(op)
	_raiz = r["raiz"]
	_esqueleto = r["esqueleto"]
	_ossos = r["ossos"]
	_boca = r["boca"]
	_olhos = r["olhos"]
	_juntas = r["juntas"]
	triangulos = r["triangulos"]
	triangulos_sombra = int(r.get("triangulos_sombra", 0))
	add_child(_raiz)
	_recapturar_rosto()
	# Comprimento da perna p/ casar passada×velocidade (Frente AA).
	if _juntas.has("quadril_e") and _juntas.has("tornozelo_e"):
		_l_perna = clampf((_juntas["quadril_e"] as Vector3).distance_to(
			_juntas["tornozelo_e"] as Vector3), 0.55, 1.15)
	if tinha_mochila:
		anexar_mochila()


## (Re)captura sobrancelhas/boca/olhos da raiz atual. Também é a
## auto-cura do _process se algum nó do rosto foi liberado por fora
## (cena/cache): referência velha nunca é usada, é recapturada ou
## descartada — "previously freed instance" não volta.
func _recapturar_rosto() -> void:
	_sobrancelhas.clear()
	_sobr_base.clear()
	if not is_instance_valid(_raiz):
		_boca = null
		_olhos = []
		return
	for nome_sob: String in ["SobrancelhaE", "SobrancelhaD"]:
		var sob: Node = _raiz.find_child(nome_sob, true, false)
		_sobrancelhas.append(sob)
		if sob is Node3D:
			_sobr_base.append([(sob as Node3D).position,
				(sob as Node3D).rotation])
		else:
			_sobr_base.append([Vector3.ZERO, Vector3.ZERO])
	if not is_instance_valid(_boca):
		_boca = _raiz.find_child("Boca", true, false) as Node3D
	_boca_base = _boca.position if is_instance_valid(_boca) else Vector3.ZERO
	_pecas_200.clear()
	for nome_200: String in ["PalpebraInferiorE", "PalpebraInferiorD",
			"BochechaE", "BochechaD", "SulcoNariz", "PomoAdao",
			"PupilaE", "PupilaD"]:
		var peca_200: Node = _raiz.find_child(nome_200, true, false)
		if peca_200 is Node3D:
			_pecas_200[nome_200] = [peca_200,
				(peca_200 as Node3D).position, (peca_200 as Node3D).scale]
	# Pecas Onda 500: cantos da boca, asas do nariz, linhas da
	# testa e segmentos da sobrancelha (base p/ facial fina).
	_pecas_500.clear()
	for nome_500: String in ["CantoBocaE", "CantoBocaD", "AsaNarizE",
			"AsaNarizD", "LinhaTestaE", "LinhaTestaD"]:
		var peca_500: Node = _raiz.find_child(nome_500, true, false)
		if peca_500 is Node3D:
			_pecas_500[nome_500] = [peca_500,
				(peca_500 as Node3D).position, (peca_500 as Node3D).scale]
	_sobr_fios500.clear()
	for lado_f500: int in 2:
		var fios_lado: Array = []
		var sob_f: Variant = _sobrancelhas[lado_f500] \
			if _sobrancelhas.size() > lado_f500 else null
		for seg_f500: int in 3:
			var fio_f: Node = (sob_f as Node).find_child(
				"Fio%d" % seg_f500, false, false) \
				if sob_f is Node else null
			if fio_f is Node3D:
				fios_lado.append([fio_f, (fio_f as Node3D).position])
			else:
				fios_lado.append([null, Vector3.ZERO])
		_sobr_fios500.append(fios_lado)
	# Peças da boca (Frente BM): base p/ abrir por lábio/cavidade.
	_boca_pecas.clear()
	if is_instance_valid(_boca):
		for nome_peca: String in ["LabioSuperior", "LabioInferior",
				"LinhaBoca"]:
			var peca: Node = _boca.find_child(nome_peca, false, false)
			if peca is Node3D:
				_boca_pecas[nome_peca] = [peca,
					(peca as Node3D).position, (peca as Node3D).scale]
	var olhos_ok: bool = _olhos.size() == 2
	if olhos_ok:
		for olho: Variant in _olhos:
			if not is_instance_valid(olho):
				olhos_ok = false
	if not olhos_ok:
		_olhos = []
		for nome_olho: String in ["OlhoE", "OlhoD"]:
			var olho_no: Node = _raiz.find_child(nome_olho, true, false)
			if olho_no != null:
				_olhos.append(olho_no)
	# Peças do olho (pálpebra/cílios/dobra) p/ o piscar viajar pela
	# pálpebra em vez de achatar o globo (Frente BM). LOD longe/
	# distante não tem as peças: dicionário vazio, sem erro.
	_olho_pecas.clear()
	for olho_v: Variant in _olhos:
		var pecas_olho: Dictionary = {}
		if olho_v is Node3D and is_instance_valid(olho_v):
			for nome_peca_o: String in ["Palpebra", "Cilios",
					"DobraPalpebra"]:
				var peca_o: Node = (olho_v as Node3D).find_child(
					nome_peca_o, false, false)
				if peca_o is Node3D:
					pecas_olho[nome_peca_o] = [peca_o,
						(peca_o as Node3D).position,
						(peca_o as Node3D).scale]
		_olho_pecas.append(pecas_olho)


## Mochila presa ao osso do tronco (acompanha respiração, corrida e
## escalada; alças sobre os ombros, bolso e tampa).
func anexar_mochila() -> void:
	if not is_instance_valid(_esqueleto) or is_instance_valid(_mochila):
		return
	var anexo := BoneAttachment3D.new()
	anexo.name = "AnexoMochila"
	anexo.bone_name = "tronco"
	_esqueleto.add_child(anexo)
	_mochila = Node3D.new()
	_mochila.name = "Mochila"
	var bacia_y: float = (_juntas.get("bacia", Vector3(0, 0.95, 0)) as Vector3).y
	_mochila.position = Vector3(0, _altura * 0.66 - bacia_y, -0.21)
	_mochila_base = _mochila.position
	_mochila_rot = Vector2.ZERO
	_mochila_rot_vel = Vector2.ZERO
	_mochila_bounce = 0.0
	_mochila_bounce_vel = 0.0
	anexo.add_child(_mochila)
	var verde := Color(0.23, 0.32, 0.24)
	var verde_esc := Color(0.16, 0.24, 0.18)
	var fita := Color(0.12, 0.16, 0.12)
	# Corpo macio (esfera achatada em tecido): a caixa lia como
	# bloco flutuando nas costas no close de cutscene. Bolso e
	# tampa em caixa fina de tecido, fita vertical com fivela
	# metalica e alcas achatadas descendo sobre o ombro ate o
	# peito (e o que a camera ve de frente). Sem logo/marca.
	C.esfera(_mochila, "CorpoMochila", Vector3.ZERO, 0.19, verde,
		Vector3(0.90, 1.12, 0.55), false, 0.98, "tecido", 14)
	C.esfera(_mochila, "BolsoMochila", Vector3(0, -0.11, -0.085),
		0.13, verde_esc, Vector3(0.95, 0.82, 0.30), false, 0.98,
		"tecido", 12)
	C.esfera(_mochila, "TampaMochila", Vector3(0, 0.175, -0.03),
		0.15, verde_esc, Vector3(1.02, 0.30, 0.55), false, 0.98,
		"tecido", 12)
	C.caixa(_mochila, "FitaMochila", Vector3(0, 0.02, -0.125),
		Vector3(0.045, 0.34, 0.015), fita, false, Vector3(4, 0, 0), 0.95)
	C.caixa(_mochila, "FivelaMochila", Vector3(0, 0.10, -0.138),
		Vector3(0.065, 0.05, 0.018), Color(0.45, 0.44, 0.42), false,
		Vector3(4, 0, 0), 0.45, 0.65)
	for lado: float in [-1.0, 1.0]:
		var alca: Node3D = C.capsula(_mochila, "Alca",
			Vector3(lado * 0.135, 0.05, 0.32), 0.032, 0.40, fita,
			Vector3(22, 0, lado * 5.0), 0.95, 10)
		alca.scale = Vector3(1.15, 1.0, 0.42)  # fita achatada, nao corda


## Pose de escalada: player chama a cada frame da subida com t 0..1.
func definir_escalada(tipo: String, t: float) -> void:
	_escalada_tipo = tipo
	_escalada_t = clampf(t, 0.0, 1.0)


## Porte da arma equipada (Frente BY): "faca"|"pistola"|"espingarda"
## assume a empunhadura em idle/locomoção/agachado; "" (ou valor
## desconhecido) solta. Quem chama é o gameplay ao sincronizar o
## prop na mão (mesmo lugar que mostra/esconde o modelo em pulso_d):
##   corpo.definir_arma_porte(equipada if etapa != PROLOGO else "")
## Trocar de arma cruza as poses sem corte; escalada, animação do
## diretor (trocar_equipamento/recarregar/pegar_objeto/...), gesto
## de cutscene, sentado e carregando soltam o porte automaticamente
## enquanto duram — não precisa desligar na mão.
func definir_arma_porte(arma: String) -> void:
	_arma_porte = arma if arma in ["faca", "pistola", "espingarda"] else ""
	arma_porte_atual = _arma_porte
	if _arma_porte != "" and _gesto > 0 and not _gesto_saindo:
		# Gesto idle (coçar/cruzar) com arma na mão não existe: sai
		# em fade e não volta enquanto houver porte (ver _animar).
		_gesto_saindo = true
		_proximo_gesto = _rng.randf_range(3.5, 7.5)


func arma_porte() -> String:
	return _arma_porte


func _peso(nome: String, atual: float, ligado: bool, delta: float,
		taxa: float = 6.0) -> float:
	# Mola criticamente amortecida: velocidade nasce zero, acelera e
	# assenta sem overshoot. O exponencial antigo arrancava com
	# velocidade máxima no primeiro frame (postura "ligava" de soco).
	var alvo: float = 1.0 if ligado else 0.0
	var vel: float = float(_p_vel.get(nome, 0.0))
	var omega: float = taxa * 1.55
	var passos: int = 2 if delta > 1.0 / 30.0 else 1
	var sub: float = delta / float(passos)
	var valor: float = atual
	for i: int in passos:
		vel += (omega * omega * (alvo - valor)
			- 2.0 * omega * vel) * sub
		valor += vel * sub
	if valor <= 0.0:
		valor = 0.0
		vel = maxf(vel, 0.0)
	elif valor >= 1.0:
		valor = 1.0
		vel = minf(vel, 0.0)
	_p_vel[nome] = vel
	return valor


## Onda da passada: posição ântero-posterior normalizada do pé.
## O seno puro tem velocidade de pico 57% acima da do corpo no
## miolo do apoio (pé deslizando pra trás) e ~0 nos contatos (pé
## arrastando pra frente) — patinação clássica. A deformação de
## fase sin(phi + 0,38*sin(phi)) desacelera o relógio durante o
## apoio e acelera no balanço: velocidade do pé no apoio fica
## 1,05x a do corpo (quase parado no mundo), o apoio dura 61% do
## ciclo (real: ~62%), o balanço é rápido e o pé já retrai antes
## do contato. Contato do calcanhar em phi=1,22; desprendimento
## em phi=5,06 — os pulsos de joelho/tornozelo usam esses marcos.
func _onda_apoio(phi: float, forca: float = 0.38) -> float:
	return sin(phi + forca * sin(phi))


## Pulso gaussiano na fase do ciclo (distância circular): eventos
## da marcha (carga, ponta do pé) com entrada/saída suaves.
func _pulso_fase(phi: float, centro: float, largura: float) -> float:
	var d: float = wrapf(phi - centro, -PI, PI)
	return exp(-d * d / (2.0 * largura * largura))


# ---------------------------------------------------------------- animação
## Pose procedural completa calculada em euler por osso e aplicada no
## Skeleton3D. Convenções (rest identidade): x- membro p/ frente,
## joelho x+ dobra p/ trás, tronco/cabeça x+ inclina p/ frente,
## z afasta do corpo (esquerdo -, direito +).
## Porta do LOD de animação: NPC distante amostra a pose a 30/15Hz
## com o delta acumulado (movimento na velocidade certa, custo
## proporcional). Taxa cheia sempre que a leitura importa:
## telegraph/golpe do contaminado (sincronia dos 0,45s), perseguição,
## animação do diretor, escalada, fala e impacto assentando.
func _process(delta_bruto: float) -> void:
	if not is_instance_valid(_esqueleto):
		return
	_anim_acumulado += delta_bruto
	_atualizar_lod_animacao_auto(delta_bruto)
	var intervalo: float = _intervalo_animacao()
	var taxa_cheia: bool = intervalo <= 0.0 \
		or estado_contaminado in ["atacar", "perseguir"] \
		or _anim_nome != "" or falando \
		or (_escalada_tipo != "" and _escalada_t < 1.0) \
		or _impacto_vel.length_squared() > 0.04
	if not taxa_cheia and _anim_acumulado < intervalo:
		return
	var delta_anim: float = _anim_acumulado
	_anim_acumulado = 0.0
	_animar(delta_anim)


## Automático por distância à câmera, só pra NPC de fundo
## (contaminado/sobrevivente/vizinho — Marley/elenco nunca):
## >32m = 15Hz, 18–32m = 30Hz, perto = taxa cheia. Mede a cada
## ~0,3s dessincronizado por instância, sem alocação.
func _atualizar_lod_animacao_auto(delta: float) -> void:
	if _anim_intervalo_explicito >= 0.0 or lod_atual == "longe" \
			or lod_atual == "distante":
		return
	if perfil not in ["contaminado", "sobrevivente", "vizinho"]:
		_anim_intervalo_auto = 0.0
		return
	_anim_checagem_t -= delta
	if _anim_checagem_t > 0.0:
		return
	_anim_checagem_t = 0.3
	var camera: Camera3D = get_viewport().get_camera_3d() \
		if get_viewport() != null else null
	if camera == null:
		_anim_intervalo_auto = 0.0
		return
	var dist2: float = global_position.distance_squared_to(
		camera.global_position)
	if dist2 > 32.0 * 32.0:
		_anim_intervalo_auto = 1.0 / 15.0
	elif dist2 > 18.0 * 18.0:
		_anim_intervalo_auto = 1.0 / 30.0
	else:
		_anim_intervalo_auto = 0.0


func _animar(delta_bruto: float) -> void:
	if not is_instance_valid(_esqueleto):
		return
	var delta: float = clampf(delta_bruto, 0.0, 0.10)
	_tempo += delta
	# Velocidade no mundo p/ inércia do tecido.
	if _primeiro_frame:
		_pos_anterior = global_position
		_primeiro_frame = false
	elif delta > 0.0001:
		var v_inst: Vector3 = (global_position - _pos_anterior) / delta
		_vel_mundo = _vel_mundo.lerp(v_inst, 1.0 - exp(-delta * 6.0))
		_pos_anterior = global_position
	# Vento com fase do indivíduo: a rajada não bate em todo mundo
	# no mesmo frame (grupo parado ondulando em coro lia robô).
	var vento: float = 0.4 + 0.25 * sin(_tempo * 0.37 + _fase_ind) \
		+ 0.15 * sin(_tempo * 1.13 + 2.0 + _fase_ind * 1.7)
	if _mat_roupa != null:
		Tecido.atualizar(_mat_roupa, _vel_mundo, vento, delta, 0.0)
	if _mat_cabelo != null:
		Tecido.atualizar(_mat_cabelo, _vel_mundo, vento, delta, 1.0)

	_p_sentado = _peso("sentado", _p_sentado, sentado, delta, 4.5)
	_p_agachado = _peso("agachado", _p_agachado, agachado, delta, 4.5)
	_p_curvado = _peso("curvado", _p_curvado, curvado, delta, 4.0)
	_p_carregando = _peso("carregando", _p_carregando, carregando, delta, 6.0)
	_p_mancando = _peso("mancando", _p_mancando, mancando, delta, 5.0)
	_p_falando = _peso("falando", _p_falando, falando, delta, 7.0)
	_p_rindo = _peso("rindo", _p_rindo, rindo, delta, 7.0)
	_p_gesticulando = _peso("gesticulando", _p_gesticulando, gesticulando, delta, 6.0)
	var peso_ag: float = _p_agachado * (1.0 - _p_sentado)
	var escalando: bool = _escalada_tipo != "" and _escalada_t < 1.0
	# Condição/contaminado/morte: pesos contínuos como os demais.
	_p_cansaco = lerpf(_p_cansaco, clampf(cansaco, 0.0, 1.0),
		1.0 - exp(-delta * 1.6))
	_p_dor = lerpf(_p_dor, clampf(dor, 0.0, 1.0), 1.0 - exp(-delta * 3.0))
	var cont_alvo: float = 1.0 if (perfil == "contaminado"
		or estado_contaminado != "") else 0.0
	_cont_peso = lerpf(_cont_peso, cont_alvo, 1.0 - exp(-delta * 2.5))
	_caido = lerpf(_caido, 1.0 if morto else 0.0,
		1.0 - exp(-delta * (2.2 if morto else 3.5)))
	_ataque_t += delta
	# Dor pulsa (careta/guarda) em intervalos irregulares.
	_dor_pulso = maxf(_dor_pulso - delta * 1.4, 0.0)
	if _p_dor > 0.22 and not morto:
		_dor_t -= delta
		if _dor_t <= 0.0:
			_dor_pulso = clampf(_p_dor, 0.0, 1.0)
			_dor_t = _rng.randf_range(3.5, 8.0) / maxf(_p_dor, 0.25)
	# Suspiro de cansaço/tristeza: respiração funda + ombros caem.
	# Contaminado/dor: engasgo irregular, mais raro e mais fundo.
	_suspiro = maxf(_suspiro - delta * 0.55, 0.0)
	if (_p_cansaco > 0.35 or _expr_alvo == "tristeza" \
			or _cont_peso > 0.5 or _p_dor > 0.4) and not morto:
		_suspiro_t -= delta
		if _suspiro_t <= 0.0:
			_suspiro = 1.0
			_suspiro_t = _rng.randf_range(6.0, 11.0) \
				* (1.6 if _cont_peso > 0.5 else 1.0)
	# Impacto: mola amortecida (tronco/cabeça reagem e assentam).
	var imp_acel: Vector2 = -_impacto_pos * 95.0 - _impacto_vel * 13.0
	_impacto_vel += imp_acel * delta
	_impacto_pos += _impacto_vel * delta
	# Expressão temporária expira pra neutro; pesos sempre suaves.
	if _expr_t > 0.0:
		_expr_t -= delta
		if _expr_t <= 0.0:
			_expr_alvo = "neutro"
			expressao_atual = "neutro"
	for nome_expr: String in EXPRESSOES:
		var alvo_expr: float = _expr_intensidade \
			if nome_expr == _expr_alvo else 0.0
		if nome_expr == "sofrimento":
			alvo_expr = maxf(alvo_expr, _dor_pulso * 0.85)
		if nome_expr == "contaminado":
			alvo_expr = maxf(alvo_expr, _cont_peso * 0.8)
		# Ataque/soltura por expressão (Frente BM): surpresa/medo
		# entram rápido, tristeza devagar, sofrimento solta lento —
		# entrar/sair sem pop e sem o mesmo relógio p/ tudo.
		var peso_atual: float = float(_expr_pesos.get(nome_expr, 0.0))
		var taxa_expr: float = 5.0
		match nome_expr:
			"medo":
				taxa_expr = 9.0 if alvo_expr > peso_atual else 5.0
			"surpresa":
				taxa_expr = 8.0 if alvo_expr > peso_atual else 5.0
			"raiva":
				taxa_expr = 7.5 if alvo_expr > peso_atual else 4.5
			"alegria":
				taxa_expr = 5.5 if alvo_expr > peso_atual else 4.0
			"tristeza":
				taxa_expr = 3.4 if alvo_expr > peso_atual else 2.8
			"sofrimento":
				taxa_expr = 8.0 if alvo_expr > peso_atual else 3.2
			"contaminado":
				taxa_expr = 4.0 if alvo_expr > peso_atual else 2.6
		_expr_pesos[nome_expr] = lerpf(peso_atual, alvo_expr,
			1.0 - exp(-delta * taxa_expr))

	# Locomoção direcional: vetor local suavizado (inércia visual);
	# a derivada vira aceleração p/ inclinar tronco/cabeça/braços.
	var local_alvo: Vector2 = velocidade_local \
		if velocidade_local.length() > 0.001 \
		else Vector2(0.0, maxf(velocidade_visual, 0.0))
	local_alvo *= (1.0 - _p_sentado) * (1.0 - 0.85 * peso_ag) \
		* (1.0 - _caido)
	if escalando:
		local_alvo = Vector2.ZERO
	_vel_local_ant = _vel_local
	_vel_local = _vel_local.lerp(local_alvo, 1.0 - exp(-delta * 7.0))
	if delta > 0.0001:
		var acel_inst: Vector2 = (_vel_local - _vel_local_ant) / delta
		acel_inst = acel_inst.limit_length(9.0)
		_acel_local = _acel_local.lerp(acel_inst, 1.0 - exp(-delta * 9.0))
	_curva_suave = lerpf(_curva_suave, taxa_curva, 1.0 - exp(-delta * 7.0))
	var vel_alvo: float = local_alvo.length()
	_vel_suave = lerpf(_vel_suave, vel_alvo, 1.0 - exp(-delta * 8.0))
	var v: float = _vel_suave
	# Razões de direção: frente(+1)/trás(-1), lateral(+1 direita).
	var dir_frente: float = clampf(_vel_local.y / maxf(v, 0.05), -1.0, 1.0) \
		if v > 0.05 else 1.0
	var dir_lateral: float = clampf(_vel_local.x / maxf(v, 0.05), -1.0, 1.0) \
		if v > 0.05 else 0.0
	var movimento: float = clampf(v / 1.45, 0.0, 1.0)
	var corrida: float = clampf((v - 1.9) / 1.7, 0.0, 1.0)
	var ritmo: float = clampf(v / 0.9, 0.0, 1.0)
	# Ofego: sobe correndo e continua depois de parar (decai em
	# segundos) — parou de correr, o peito ainda denuncia o esforço.
	_ofego = lerpf(_ofego, corrida, 1.0 - exp(-delta
		* (2.2 if corrida > _ofego else 0.22)))
	# Passada casada com a velocidade (Frente AA): o comprimento do
	# passo cresce com v e a amplitude do quadril é DERIVADA dele
	# (asin(passada/2L)) — antes amp e cadência eram independentes e
	# o pé varria 43% rápido demais no andar (deslize visível).
	# v_fase mistura alvo/suave p/ a fase não atrasar na arrancada.
	# v_fase adianta a fase na arrancada, mas NUNCA cai de soco na
	# parada (vel_alvo zera num frame e a amplitude saltava junto).
	var v_fase: float = v + 0.5 * maxf(vel_alvo - v, 0.0)
	var passada: float = clampf(0.38 + 0.22 * v_fase, 0.38, 1.12) \
		* (1.0 - 0.18 * absf(dir_lateral)) \
		* (1.0 - 0.12 * clampf(-dir_frente, 0.0, 1.0)) \
		* (1.0 - 0.10 * _p_cansaco) \
		* clampf(v_fase / 0.55, 0.0, 1.0)
	passada = maxf(passada, 0.12)
	var amp_quad_x: float = asin(clampf(
		passada * dir_frente / (2.0 * _l_perna), -0.82, 0.82))
	var amp_quad_z: float = asin(clampf(
		passada * dir_lateral / (2.0 * _l_perna), -0.82, 0.82))
	# Envelope da marcha: a passada CRESCE na arrancada (primeiro
	# passo curto) e, ao parar, o passo em andamento TERMINA e os
	# pés assentam — antes a amplitude colapsava com a velocidade e
	# a perna congelava aberta no meio do ciclo (salto de 7,4 rad/s
	# medido no QA ao soltar o analógico).
	var marcha_alvo: float = clampf(v / 0.38, 0.0, 1.0) \
		* (1.0 - _p_sentado) * (1.0 - _caido)
	_marcha_k = lerpf(_marcha_k, marcha_alvo, 1.0 - exp(-delta
		* (3.4 if marcha_alvo > _marcha_k else 1.9)))
	var env_marcha: float = _marcha_k * _marcha_k \
		* (3.0 - 2.0 * _marcha_k)
	amp_quad_x *= env_marcha
	amp_quad_z *= env_marcha
	if v > 0.08 or _marcha_k > 0.04:
		# Cadência com teto por velocidade: devagar não vira
		# passinho rápido de desenho (a passada encolhia e a fase
		# disparava a 3,8 rad/s andando a 0,2 m/s).
		var taxa_fase: float = PI * v_fase / passada if v > 0.08 \
			else 2.6 * _marcha_k
		taxa_fase = minf(taxa_fase, 2.6 + 2.3 * v_fase)
		# Mancando: atravessa rápido o apoio da perna doente
		# (direita, fase em [-PI/2, PI/2]) e demora no lado bom —
		# tempo de apoio assimétrico é a assinatura do mancar.
		taxa_fase *= 1.0 + 0.22 * _p_mancando * cos(_fase)
		_taxa_fase_atual = taxa_fase
		_fase += delta * taxa_fase
		fase_marcha = _fase
		if _gesto > 0 and not _gesto_saindo and v > 0.08:
			# Interrompido por andar: sai em fade (pop era 3,8 rad).
			_gesto_saindo = true
			_proximo_gesto = _rng.randf_range(3.5, 7.5)
	elif gestos_idle and _arma_porte == "" and _marcha_k < 0.25 \
			and not (carregando or falando or rindo or gesticulando
			or escalando):
		_proximo_gesto -= delta
		if _gesto == 0 and _proximo_gesto <= 0.0:
			# Variedade de verdade: 8 gestos, nunca o mesmo em
			# sequência, lado espelhado ao acaso e duração/amplitude
			# com jitter (antes: 5 gestos fixos, sempre mão direita,
			# repetindo em sequência — o QA pegou [1,1,1]).
			var pool: Array = [1, 2, 3, 6, 7, 9, 10, 11, 12, 14] if _p_sentado > 0.5 \
				else [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
			_gesto = int(pool[_rng.randi_range(0, pool.size() - 1)])
			if _gesto == _gesto_ultimo and pool.size() > 1:
				_gesto = int(pool[(pool.find(_gesto) + 1
					+ _rng.randi_range(0, pool.size() - 2))
					% pool.size()])
			_gesto_ultimo = _gesto
			_gesto_espelho = _gesto in [1, 2, 3, 5, 7, 10, 11, 13, 14] \
				and _rng.randf() < 0.5
			_gesto_amp_var = _rng.randf_range(0.8, 1.1)
			_gesto_t = 0.0
			_gesto_dur = [0.0, 2.6, 2.2, 3.0, 4.5, 3.6, 3.8, 2.4,
				3.2, 2.6, 3.4, 2.8, 3.0, 4.2, 3.4][_gesto] * _rng.randf_range(0.85, 1.25)
			_gesto_saindo = false
	elif _gesto > 0 and (carregando or falando or rindo or gesticulando) \
			and not _gesto_saindo:
		_gesto_saindo = true
		_proximo_gesto = _rng.randf_range(3.5, 7.5)

	if v <= 0.08 and _marcha_k <= 0.04:
		_taxa_fase_atual = lerpf(_taxa_fase_atual, 0.0,
			1.0 - exp(-delta * 3.0))
	_degrau_t += delta
	_compressao_peito = lerpf(_compressao_peito, 0.0,
		1.0 - exp(-delta * 6.0))
	var balanco: float = _onda_apoio(_fase)
	var idle_k: float = (1.0 - movimento) * (1.0 - 0.45 * _p_sentado) * (1.0 - peso_ag)
	# Transferência de peso: eventos irregulares (segura, transfere
	# em ~1,5s, segura) em vez do seno sincronizado de 30s de antes.
	# Andando/sentado o apoio volta ao centro; cansado troca mais,
	# contaminado apoia torto e segura mais tempo.
	if movimento > 0.35 or peso_ag > 0.5 or _caido > 0.5:
		_apoio_alvo = 0.0
	else:
		_apoio_t -= delta * (1.5 if _p_cansaco > 0.5 else 1.0) \
			* (0.6 if _cont_peso > 0.5 else 1.0)
		if _apoio_t <= 0.0:
			_apoio_t = _rng.randf_range(3.5, 8.5)
			_apoio_alvo = clampf(_ind_peso_pref
				+ _rng.randf_range(-0.85, 0.85)
				+ _cont_peso * 0.35, -1.0, 1.0)
			if _rng.randf() < 0.25:
				_apoio_alvo *= 0.25  # às vezes só recentra
	_apoio = lerpf(_apoio, _apoio_alvo,
		1.0 - exp(-delta * (2.6 if movimento > 0.35 else 0.85)))
	var apoio_vivo: float = _apoio * _ind_peso_amp \
		+ idle_k * 0.10 * sin(_tempo * 0.83 + _fase_ind)
	# Respiração com fase integrada: frequência muda sem salto.
	# Corrida/ofego/cansaço/dor/contaminado aceleram e aprofundam;
	# fala encurta; morto para. Onda assimétrica (inspira mais
	# rápido do que expira) e profundidade irregular por perfil.
	var cont_ativo: bool = estado_contaminado in ["perseguir", "atacar",
		"fugindo", "recuar_ferido"]
	var resp_freq: float = 1.55 * _ind_resp_freq \
		* (1.0 + 0.85 * corrida + 0.55 * _ofego + 0.75 * _p_cansaco
			+ 0.45 * _p_dor + 0.25 * _p_falando
			+ _cont_peso * (0.55 if cont_ativo else 0.25)) \
		* (1.0 + (0.10 + 0.22 * _cont_peso)
			* sin(_tempo * 0.23 + _fase_ind * 1.3))
	# Acoplamento respiração×passada: correndo o corpo trava ~1
	# respiração a cada 2 passos (entrainment real); sem isso o
	# peito pulsava num ritmo e a passada noutro, dessincronizados.
	if corrida > 0.05 and _taxa_fase_atual > 1.0:
		resp_freq = lerpf(resp_freq, _taxa_fase_atual * 0.5,
			0.78 * corrida)
	_resp_fase += delta * resp_freq * (1.0 - _caido)
	var resp_prof: float = clampf((1.0 - 0.35 * movimento)
		* (1.0 + 0.9 * _p_cansaco + 0.5 * corrida + 0.55 * _ofego
			+ 0.8 * _suspiro + 0.45 * _cont_peso)
		* (1.0 - 0.30 * _p_falando) * _ind_resp_amp, 0.0, 2.0) \
		* (1.0 - _caido) \
		* (0.82 + 0.18 * sin(_tempo * 0.11 + _fase_ind))
	var respirar: float = (sin(_resp_fase)
		+ 0.22 * sin(2.0 * _resp_fase + 0.6)) * 0.92 * resp_prof
	# Cabeça/ombros atrasam em relação ao peito (cadeia, não bloco).
	var respirar_atrasado: float = sin(_resp_fase - 0.7) * resp_prof
	var pose: Dictionary = {}
	# Virar no lugar com passos: yaw rápido sem deslocar não gira
	# como pião de perna plantada — os pés reposicionam alternados
	# na direção da virada, tronco lidera e braços contra-balançam.
	var pivo_alvo: float = clampf((absf(_curva_suave) - 0.55) / 1.6,
		0.0, 1.0) * (1.0 - movimento) * (1.0 - _p_sentado) \
		* (1.0 - _caido) * (0.0 if escalando else 1.0)
	_pivo_peso = lerpf(_pivo_peso, pivo_alvo,
		1.0 - exp(-delta * 5.0))
	var dir_pivo: float = signf(_curva_suave) if _curva_suave != 0.0 \
		else 1.0
	if _pivo_peso > 0.01:
		_pivo_fase += delta * clampf(absf(_curva_suave), 0.0, 4.5) \
			* 1.55
	# Degrau: envelope de ~0,55s (levanta, pousa, absorve).
	var deg_k: float = 0.0
	if _degrau_t < 0.65:
		var deg_s: float = sin(PI * clampf(_degrau_t / 0.65, 0.0, 1.0))
		deg_k = deg_s * deg_s  # derivada zero nas pontas (sem tranco)
	var deg_norm: float = clampf(absf(_degrau_alt) / 0.30, 0.25, 1.2)

	# ---- Pernas: oposição, joelho na passagem, pé rolando, peso.
	# Amplitude vem da passada casada (amp_quad_x/z acima).
	var peso_perna: float = 0.5 + 0.5 * clampf(apoio_vivo, -1.0, 1.0)
	var quad: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var joelho: Array[float] = [0.0, 0.0]
	var tornozelo: Array[float] = [0.0, 0.0]
	for i: int in 2:
		var phi: float = _fase + PI * float(i)
		var assimetria: float = 1.0 - 0.3 * _p_mancando if i == 1 else 1.0
		# Recuando, o sinal da amplitude inverte (calcanhar lidera);
		# lateral, a perna abre/fecha em z na mesma passada casada.
		# Quadril assimétrico: flexão à frente maior que a extensão
		# atrás (andar: ~30° x ~12°; o simétrico levantava o
		# tornozelo 29cm no desprendimento). Onda de apoio quase
		# linear no contato: pé parado no mundo durante o apoio.
		var qx: float = -_onda_apoio(phi) \
			* amp_quad_x * assimetria \
			- (0.10 - 0.05 * corrida) * movimento * env_marcha \
			* signf(dir_frente)
		# Joelho por eventos do ciclo: quase estendido no contato,
		# flexão de carga logo depois (absorve o peso), estende no
		# apoio médio e dobra forte no pré-balanço/balanço inicial,
		# estendendo de novo pra preparar o próximo contato. O
		# cosseno antigo dobrava no contato e esticava na ponta.
		var jx: float = 0.045 + 0.06 * corrida + movimento * (
			0.30 * _pulso_fase(phi, 1.77, 0.42)
			+ (0.85 + 0.65 * corrida)
				* _pulso_fase(phi, 5.61, 0.62))
		if i == 1:
			jx *= 1.0 - 0.45 * _p_mancando
		# Compensação quadril×joelho no apoio: quando o joelho dobra
		# pra absorver a carga, o quadril estende um pouco mais pra
		# canela manter a trajetória — sem isso o tornozelo varria
		# 0,9 m/s pra trás durante a flexão de carga (deslize).
		var apoio_k: float = smoothstep(0.25, -0.45,
			cos(phi + 0.38 * sin(phi)))
		qx -= 0.50 * apoio_k * maxf(jx - 0.10, 0.0) * movimento
		var carga: float = peso_perna if i == 0 else 1.0 - peso_perna
		jx += idle_k * carga * 0.14
		# Perna livre no idle: joelho solta e pé gira um tico pra fora
		# (postura de quem está apoiado na outra, não de soldado).
		jx += idle_k * (1.0 - carga) * 0.10
		qx -= idle_k * carga * 0.05
		qx -= _p_curvado * 0.18
		jx += _p_curvado * 0.28
		# Tornozelo por fase: calcanhar toca com a ponta pra cima
		# (correndo, antepé: ponta já pra baixo), pé plano no apoio
		# médio, calcanhar sobe e a ponta empurra no desprendimento,
		# dorsiflexão no balanço pra não arrastar a ponta.
		var tx: float = clampf(movimento * (
			-0.35 * (qx + jx)
			+ lerpf(-0.20, 0.22, corrida)
				* _pulso_fase(phi, 1.22, 0.40)
			+ 0.58 * _pulso_fase(phi, 5.16, 0.45)
			- 0.12 * _pulso_fase(phi, 0.2, 0.60)), -0.65, 0.85)
		var lado: float = -1.0 if i == 0 else 1.0
		var qz: float = lado * 0.02 + _onda_apoio(phi) * amp_quad_z \
			+ dir_lateral * 0.04 * movimento \
			+ idle_k * lado * (1.0 - carga) * 0.035
		# Terreno/escada: pé acompanha a inclinação, joelho absorve.
		tx += inclinacao_terreno.x * movimento * 0.8
		jx += maxf(inclinacao_terreno.x, 0.0) * 0.55 * movimento
		if _pivo_peso > 0.01:
			var phi_p: float = _pivo_fase + PI * float(i)
			var levanta: float = pow(maxf(sin(phi_p), 0.0), 1.5)
			jx += 0.58 * _pivo_peso * levanta
			qx -= 0.30 * _pivo_peso * levanta
			tx += 0.38 * _pivo_peso * levanta
			qz += lado * 0.05 * _pivo_peso * levanta
		if deg_k > 0.01:
			if i == _degrau_lado:
				if _degrau_alt > 0.0:
					# Sobe: joelho levanta na medida do degrau e
					# o pé chega plano pra pousar no topo.
					jx += 0.72 * deg_k * deg_norm
					qx -= 0.48 * deg_k * deg_norm
					tx -= 0.22 * deg_k * deg_norm
				else:
					# Desce: perna alcança à frente com a ponta
					# procurando o chão antes do peso cair.
					qx -= 0.32 * deg_k * deg_norm
					jx += 0.16 * deg_k * deg_norm
					tx += 0.58 * deg_k * deg_norm
			else:
				jx += 0.26 * deg_k * deg_norm  # apoio absorve
		quad[i] = Vector3(qx, lado * 0.03 + dir_lateral * 0.10 * ritmo
			+ idle_k * lado * (1.0 - carga) * 0.10
			+ dir_pivo * 0.30 * _pivo_peso
				* (0.5 + 0.5 * cos(_pivo_fase + PI * float(i))), qz)
		joelho[i] = jx
		tornozelo[i] = tx
	var quad_sent: Array[Vector3] = [Vector3(-1.5, -0.09, -0.04),
		Vector3(-1.44, 0.09, 0.04)]
	var joelho_sent: Array[float] = [1.46, 1.52]
	# Balanço da perna sentada em episódios (começa, dura uns
	# segundos, para) — o seno contínuo de 2,6Hz lia metrônomo.
	_perna_bounce_t -= delta
	if _perna_bounce_t <= 0.0:
		_perna_bounce_t = _rng.randf_range(4.0, 11.0)
		_perna_bounce_k = 1.0 if _perna_bounce_k < 0.5 else 0.0
	var bounce_k: float = _perna_bounce_k * clampf(
		_perna_bounce_t / 1.2, 0.0, 1.0)
	var tornozelo_sent: Array[float] = [0.02,
		0.05 + 0.09 * bounce_k * sin(_tempo * 6.8)
			* (1.0 - _p_falando)]
	var quad_ag: Array[Vector3] = [Vector3(-1.72, -0.12, -0.06),
		Vector3(-1.62, 0.12, 0.06)]
	var joelho_ag: Array[float] = [2.08, 1.98]
	var tornozelo_ag: Array[float] = [0.5, 0.42]
	for i: int in 2:
		quad[i] = quad[i].lerp(quad_sent[i], _p_sentado).lerp(quad_ag[i], peso_ag)
		joelho[i] = lerpf(lerpf(joelho[i], joelho_sent[i], _p_sentado),
			joelho_ag[i], peso_ag)
		tornozelo[i] = lerpf(lerpf(tornozelo[i], tornozelo_sent[i], _p_sentado),
			tornozelo_ag[i], peso_ag)
	pose["quadril_e"] = quad[0]
	pose["quadril_d"] = quad[1]
	pose["joelho_e"] = Vector3(joelho[0], 0, 0)
	pose["joelho_d"] = Vector3(joelho[1], 0, 0)
	pose["tornozelo_e"] = Vector3(tornozelo[0], 0, 0)
	pose["tornozelo_d"] = Vector3(tornozelo[1], 0, 0)

	# ---- Tronco/bacia: contra-rotação ombros×quadril, peso, respiração.
	# Inércia: acelera = inclina pra frente; freia = corpo segura atrás;
	# curva = inclina pra dentro; terreno compensa metade no tronco.
	var inclinacao: float = (0.03 * movimento + 0.16 * corrida) * dir_frente \
		+ clampf(_acel_local.y * 0.028, -0.14, 0.16) \
		+ inclinacao_terreno.x * 0.45 * movimento \
		+ 0.10 * _p_cansaco * (0.4 + 0.6 * movimento)
	var tronco_pitch: float = inclinacao \
		+ _postura * 0.2 * (1.0 - 0.45 * _p_sentado) \
		+ _p_curvado * 0.34 + peso_ag * 0.38 + _p_sentado * 0.07 \
		+ _p_carregando * 0.07 + _p_mancando * 0.1 * movimento \
		+ _p_falando * 0.012 * _fala_lenta \
		+ 0.020 * respirar * (1.0 - 0.5 * movimento) \
		+ _p_rindo * (-0.05 + 0.055 * sin(_tempo * 7.5))
	# Sinais (frente +Z, esquerda -X): perna esquerda à frente =>
	# quadril esquerdo à frente (bacia yaw +), ombro direito à
	# frente (tronco yaw -), peso sobre a esquerda (raiz x -),
	# pelve cai do lado que balança (bacia roll -) e o tronco
	# contra-inclina (roll +). Estava tudo invertido: o corpo
	# girava contra a própria passada e o peso caía no pé livre.
	var tronco_yaw: float = -balanco * 0.11 * movimento * dir_frente \
		+ _p_gesticulando * 0.05 * sin(_tempo * 1.7 + _fase_ind) \
		+ clampf(_curva_suave * 0.05, -0.16, 0.16) * movimento \
		+ dir_lateral * 0.14 * movimento \
		+ idle_k * apoio_vivo * 0.035 \
		+ dir_pivo * 0.11 * _pivo_peso
	var tronco_roll: float = balanco * 0.032 * movimento \
		- _p_mancando * balanco * 0.06 * movimento \
		- idle_k * apoio_vivo * 0.028 \
		+ idle_k * 0.010 * sin(_tempo * 0.45 + _fase_ind) \
		+ _p_sentado * (0.016 * sin(_tempo * 0.38 + 1.3 + _fase_ind)
			+ apoio_vivo * 0.018) \
		+ _p_rindo * 0.03 * sin(_tempo * 6.3) \
		+ clampf(-_curva_suave * v * 0.038, -0.20, 0.20) \
		+ clampf(-_acel_local.x * 0.022, -0.12, 0.12) \
		+ inclinacao_terreno.y * 0.5 * movimento \
		+ _impacto_pos.y * 0.55
	tronco_pitch += deg_k * deg_norm * 0.10
	tronco_pitch += _impacto_pos.x * 0.55 + _dor_pulso * 0.10 \
		+ _suspiro * 0.05
	pose["tronco"] = Vector3(tronco_pitch, tronco_yaw, tronco_roll)
	pose["bacia"] = Vector3(
		_postura * 0.05 + _p_curvado * 0.12 - _p_sentado * 0.05
			+ 0.028 * sin(2.0 * _fase) * movimento,
		balanco * 0.07 * movimento + idle_k * apoio_vivo * 0.02,
		-balanco * 0.05 * movimento + idle_k * apoio_vivo * 0.038
			+ clampf(-_curva_suave * v * 0.02, -0.10, 0.10))
	var escala_alt: float = _altura / 1.9
	# Bob com peso: sobe no apoio médio, cai no duplo apoio e
	# absorve um mergulho extra logo após cada contato (carga).
	# Excursão ~3,5cm andando, ~9cm correndo (fase aérea inclusa).
	var bob: float = env_marcha * ((0.5 * cos(2.0 * _fase))
		* (0.034 * movimento + 0.055 * corrida)
		- 0.016 * movimento * (_pulso_fase(_fase, 1.72, 0.35)
			+ _pulso_fase(_fase, 4.86, 0.35))) \
		+ _p_mancando * maxf(0.0, balanco) * 0.025 * movimento \
		+ _pivo_peso * 0.014 * absf(sin(_pivo_fase)) \
		- deg_k * deg_norm * (0.020 if _degrau_alt > 0.0 else 0.036)
	var bacia_y: float = (_juntas.get("bacia", Vector3(0, 0.95, 0)) as Vector3).y
	var raiz_pos := Vector3(
		-balanco * 0.026 * movimento + idle_k * apoio_vivo * 0.030
			+ dir_lateral * 0.03 * movimento
			+ clampf(_curva_suave * v * 0.012, -0.05, 0.05)
			+ clampf(-_acel_local.x * 0.008, -0.04, 0.04),
		bob + 0.0055 * respirar
			- _p_sentado * maxf(bacia_y - 0.46, 0.2)
			- peso_ag * 0.5 * escala_alt - _p_curvado * 0.05 * escala_alt
			- absf(_impacto_pos.x) * 0.05 - _dor_pulso * 0.02,
		# Mancando o corpo avança em surtos (rápido sobre a perna
		# doente, devagar sobre a boa), não em velocidade constante.
		_p_mancando * movimento * 0.030 * sin(_fase))

	# ---- Cabeça/facial: olhar (olhos lideram), piscar, expressão, boca.
	# Parâmetros por expressão: [sobrancelha_y, ângulo interno,
	# pálpebra, boca_x, boca_y, boca_dy, cabeça_pitch, cabeça_roll,
	# multiplicador de piscar]. Misturados pelos pesos suaves.
	var expr_tab: Dictionary = {
		"medo": [0.008, -0.42, 1.22, 0.78, 1.42, -0.0015, -0.07, 0.015, 2.2],
		"tristeza": [0.0055, -0.50, 0.78, 0.88, 0.68, -0.0032, 0.17, 0.045, 0.8],
		"raiva": [-0.007, 0.58, 0.72, 1.10, 0.48, -0.0015, 0.075, 0.0, 0.45],
		"surpresa": [0.012, -0.12, 1.32, 0.68, 2.05, -0.0025, -0.12, 0.0, 0.25],
		"sofrimento": [-0.003, -0.36, 0.54, 1.16, 0.78, -0.0020, 0.20, 0.085, 1.9],
		"alegria": [0.003, 0.08, 0.84, 1.42, 1.12, 0.0015, -0.04, 0.03, 1.1],
		"contaminado": [-0.003, 0.26, 0.86, 0.94, 1.20, -0.0015, 0.10, 0.12, 0.6],
	}
	# Mistura normalizada a partir do neutro (Frente BM): o lerp
	# sequencial antigo dependia da ordem do dicionário e duas
	# expressões juntas (dor+medo) estouravam o parâmetro.
	var ex_neutro: Array = [0.0, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	var ex: Array = ex_neutro.duplicate()
	var soma_w: float = 0.0
	for nome_ex: String in expr_tab.keys():
		soma_w += maxf(float(_expr_pesos.get(nome_ex, 0.0)), 0.0)
	var escala_w: float = 1.0 / soma_w if soma_w > 1.0 else 1.0
	for nome_ex: String in expr_tab.keys():
		var w_ex: float = float(_expr_pesos.get(nome_ex, 0.0)) * escala_w
		if w_ex <= 0.001:
			continue
		var tab: Array = expr_tab[nome_ex] as Array
		for j: int in 9:
			ex[j] = float(ex[j]) + w_ex \
				* (float(tab[j]) - float(ex_neutro[j]))
	ex[2] = clampf(float(ex[2]), 0.5, 1.3)
	ex[8] = clampf(float(ex[8]), 0.2, 2.4)
	_atualizar_fala(delta)
	# Alvo de olhar: mundo (olhar_para) vence; senão vagueia por estado.
	if _olhar_dur > 0.0:
		_olhar_dur -= delta
		if _olhar_dur <= 0.0:
			_olhar_ativo = false
	var olhar_fixo: bool = _cont_peso > 0.5 and estado_contaminado in \
		["suspeita", "perseguir", "atacar"]
	_olhar_t -= delta
	if _olhar_ativo and is_inside_tree():
		var local_olho: Vector3 = global_transform.affine_inverse() \
			* _olhar_mundo
		var dist_xz: float = Vector2(local_olho.x, local_olho.z).length()
		_olhar_alvo = Vector2(
			clampf(atan2(local_olho.x, local_olho.z), -0.95, 0.95),
			clampf(-atan2(local_olho.y - _altura * 0.93,
				maxf(dist_xz, 0.2)), -0.55, 0.65))
	elif _olhar_t <= 0.0:
		if olhar_fixo:
			_olhar_alvo = Vector2(_rng.randf_range(-0.05, 0.05),
				_rng.randf_range(-0.02, 0.05))
			_olhar_t = _rng.randf_range(0.7, 1.4)
		elif _cont_peso > 0.5:
			# Desorientação: olhar deriva devagar, para em pontos vazios.
			_olhar_alvo = Vector2(_rng.randf_range(-0.65, 0.65),
				_rng.randf_range(-0.08, 0.30))
			_olhar_t = _rng.randf_range(1.8, 4.2)
		elif falando or gesticulando:
			_olhar_alvo = Vector2(_rng.randf_range(-0.18, 0.18),
				_rng.randf_range(-0.06, 0.08))
			_olhar_t = _rng.randf_range(1.2, 2.5)
		elif movimento > 0.5:
			_olhar_alvo = Vector2(_rng.randf_range(-0.12, 0.12),
				_rng.randf_range(-0.04, 0.1))
			_olhar_t = _rng.randf_range(2.0, 4.0)
		else:
			_olhar_alvo = Vector2(_rng.randf_range(-0.38, 0.38),
				_rng.randf_range(-0.05, 0.18))
			_olhar_t = _rng.randf_range(2.5, 5.5)
	# Sacadas: micro-saltos dos olhos (cabeça não acompanha) que
	# decaem conforme a cabeça alcança o alvo — fixação, não tremor.
	_sacada_t -= delta
	if _sacada_t <= 0.0:
		# Falando com interlocutor, a sacada encolhe: olho preso
		# em quem ouve, micro-desvio só (Frente BM).
		_sacada = Vector2(_rng.randf_range(-0.07, 0.07),
			_rng.randf_range(-0.03, 0.03)) * (0.4 if olhar_fixo else 1.0) \
			* (1.0 - 0.45 * _p_falando)
		_sacada_t = _rng.randf_range(0.35, 1.3) \
			* (2.2 if _cont_peso > 0.5 and not olhar_fixo else 1.0) \
			* (1.18 if _p_falando > 0.6 else 1.0)
	_sacada *= exp(-delta * 6.0)
	# Troca grande de olhar costuma vir com piscar (humano faz isso
	# pra esconder o borrão da sacada).
	if _olhar_alvo.distance_to(_olhar_alvo_ant) > 0.38 \
			and _piscar_k <= 0.0 and _piscar_t > 0.05 \
			and _rng.randf() < 0.5:
		_piscar_t = 0.03
	_olhar_alvo_ant = _olhar_alvo
	var olhar_antes: Vector2 = _olhar_atual
	# Cabeça em mola subamortecida leve: acelera, desacelera e assenta
	# (o lerp exponencial arrancava com velocidade máxima = robô).
	var olhar_k: float = 13.0 if _cont_peso > 0.5 else 30.0
	var olhar_c: float = 2.0 * sqrt(olhar_k) * 0.94
	var passos_olhar: int = 2 if delta > 1.0 / 30.0 else 1
	var sub_olhar: float = delta / float(passos_olhar)
	for i_olhar: int in passos_olhar:
		_olhar_vel += ((_olhar_alvo - _olhar_atual) * olhar_k
			- _olhar_vel * olhar_c) * sub_olhar
		_olhar_atual += _olhar_vel * sub_olhar
	# Piscar: fecha rápido, abre devagar (assimétrico), ritmo pela
	# expressão/cansaço/indivíduo, piscar-duplo ocasional; morto fecha.
	# 326) Fixacao intensa suprime o piscar (olho preso no alvo);
	# ao soltar o olhar, pisca em rebote (compensacao).
	var fixacao500: bool = olhar_fixo or (_olhar_ativo
		and _expr_alvo in ["medo", "surpresa"])
	if fixacao500:
		_fixacao_t500 += delta
	elif _fixacao_t500 > 1.2:
		_fixacao_t500 = 0.0
		if _piscar_k <= 0.0:
			_piscar_t = minf(_piscar_t, 0.06)
	else:
		_fixacao_t500 = 0.0
	_piscar_t -= delta * float(ex[8]) * (1.0 + 0.5 * _p_cansaco) \
		* (1.0 + 0.30 * _p_falando) \
		* (0.22 if fixacao500 else 1.0)
	var piscar_y: float = 1.0
	var dur_piscar: float = 0.26 * (1.0 + 0.8 * _p_cansaco) * _ind_piscar
	if _piscar_t <= 0.0 and not morto:
		_piscar_k += delta / dur_piscar
		if _piscar_k >= 1.0:
			_piscar_k = 0.0
			_piscar_t = _rng.randf_range(2.4, 5.5) \
				* (1.7 if _cont_peso > 0.5 else 1.0) * _ind_piscar
			if _rng.randf() < 0.12:
				_piscar_t = 0.14  # piscar-duplo
		elif _piscar_k < 0.38:
			var kc: float = _piscar_k / 0.38
			piscar_y = 1.0 - 0.90 * kc * kc * (3.0 - 2.0 * kc)
		else:
			var ka: float = (_piscar_k - 0.38) / 0.62
			piscar_y = 0.10 + 0.90 * ka * ka * (3.0 - 2.0 * ka)
	var olho_y: float = piscar_y * float(ex[2]) \
		* (1.0 - 0.24 * _p_rindo) \
		* (1.0 - 0.10 * float(_expr_pesos.get("alegria", 0.0))) \
		* (1.0 - 0.94 * _caido)
	# Tremor facial contido do contaminado (Frente BM): pálpebra
	# vibra um tico, sem virar careta.
	olho_y *= 1.0 - _cont_peso * 0.05 \
		* (0.5 + 0.5 * sin(_tempo * 17.3 + _fase_ind * 3.0)) \
		* (0.5 + 0.5 * sin(_tempo * 5.9))
	# Olhos giram antes da cabeça: resíduo alvo-atual + sacada.
	# Ref liberada por fora: recaptura da raiz em vez de usar velha.
	var rosto_ok: bool = is_instance_valid(_boca) \
		and _sobrancelhas.size() == 2
	if rosto_ok:
		for sob_v: Variant in _sobrancelhas:
			if not is_instance_valid(sob_v):
				rosto_ok = false
	if not rosto_ok and not _rosto_falhou:
		_recapturar_rosto()
		# Nó do rosto sumiu de vez nesta raiz: não procura todo frame.
		_rosto_falhou = not is_instance_valid(_boca) \
			or _sobrancelhas.size() != 2 \
			or not is_instance_valid(_sobrancelhas[0])
	var residuo: Vector2 = (_olhar_alvo - olhar_antes) + _sacada
	# Globo gira em ~40ms (sacada de verdade), não num frame só.
	var olho_alvo := Vector2(
		clampf(residuo.x * 0.68, -0.42, 0.42),
		clampf(residuo.y * 0.68, -0.32, 0.32))
	var resposta_olho: float = 26.0 \
		+ float(_expr_pesos.get("surpresa", 0.0)) * 5.0 \
		+ float(_expr_pesos.get("medo", 0.0)) * 2.5 \
		- float(_expr_pesos.get("tristeza", 0.0)) * 4.0 \
		- float(_expr_pesos.get("sofrimento", 0.0)) * 2.0
	resposta_olho = clampf(resposta_olho, 18.0, 32.0)
	_olho_rot = _olho_rot.lerp(olho_alvo,
		1.0 - exp(-delta * resposta_olho))
	# Piscar pela pálpebra (Frente BM): a calota desce e estica,
	# cílios acompanham, globo achata só metade — íris não vira
	# elipse de boneco. Expressão sobe/desce a pálpebra também.
	var k_rosto: float = _altura / 1.8
	var fechamento: float = clampf(1.0 - piscar_y, 0.0, 1.0)
	# Os dois olhos não precisam fechar no mesmo milissegundo: a
	# diferença é quase imperceptível, mas quebra o efeito mecânico.
	var globo_y: float = clampf(0.42 + 0.58 * minf(olho_y, 1.0),
		0.36, 1.02)
	# 332) Palpebra segue o olhar vertical com atraso proprio
	# (olha p/ baixo, a palpebra desce depois; p/ cima, sobe).
	_palpebra_lag = lerpf(_palpebra_lag, _olhar_atual.y,
		1.0 - exp(-delta * 7.0))
	var palpebra_dy: float = -fechamento * 0.0092 * k_rosto \
		- _palpebra_lag * 0.0046 * k_rosto \
		+ (clampf(float(ex[2]), 0.55, 1.28) - 1.0) * 0.0045 * k_rosto \
		- 0.0015 * _p_rindo - 0.008 * _caido
	for idx_olho: int in _olhos.size():
		var olho: Variant = _olhos[idx_olho]
		if is_instance_valid(olho) and olho is Node3D:
			var o3 := olho as Node3D
			var lado_olho: float = -1.0 if idx_olho == 0 else 1.0
			var atraso_piscar: float = _piscar_assim * lado_olho
			# A assimetria só existe durante a passagem da pálpebra;
			# olhos abertos permanecem exatamente na pose de repouso.
			var pulso_assim: float = atraso_piscar * fechamento * (1.0 - fechamento) * 4.0
			var fechamento_local: float = clampf(fechamento + pulso_assim, 0.0, 1.0)
			var globo_local: float = clampf(globo_y - pulso_assim * 0.035, 0.42, 1.04)
			o3.scale = Vector3(1.0, globo_local, 1.0)
			# Frente 200: convergencia (alvo perto = olhos giram pra
			# dentro) e fenomeno de Bell (globo rola pra cima ao
			# piscar, escondendo a iris atras da palpebra).
			var conv200: float = 0.0
			if _olhar_ativo:
				var dist200: float = (global_position + Vector3(0, 1.65, 0)).distance_to(_olhar_mundo)
				conv200 = clampf((1.6 - dist200) / 1.6, 0.0, 1.0) * 0.16
			o3.rotation = Vector3(_olho_rot.y - fechamento_local * 0.38,
				_olho_rot.x + lado_olho * (0.003 - conv200), 0.0)
			if idx_olho < _olho_pecas.size():
				var pecas_o: Dictionary = _olho_pecas[idx_olho] as Dictionary
				for nome_peca_o: String in pecas_o.keys():
					var entrada_o: Array = pecas_o[nome_peca_o] as Array
					var peca_o: Node3D = entrada_o[0] as Node3D
					if not is_instance_valid(peca_o):
						continue
					var fator_o: float = 1.0
					if nome_peca_o == "Cilios":
						fator_o = 0.92
					elif nome_peca_o == "DobraPalpebra":
						fator_o = 0.45
					var deslocamento_local: float = palpebra_dy
					if nome_peca_o == "Palpebra" or nome_peca_o == "Cilios":
						deslocamento_local -= (fechamento_local - fechamento) \
							* 0.0078 * k_rosto
					peca_o.position = (entrada_o[1] as Vector3) \
						+ Vector3(0.0, deslocamento_local * fator_o, 0.0)
					if nome_peca_o == "Palpebra":
						var esc_o: Vector3 = entrada_o[2] as Vector3
						peca_o.scale = Vector3(esc_o.x,
							esc_o.y * (1.0 + fechamento_local * 0.9
								+ maxf(1.0 - float(ex[2]), 0.0) * 0.5),
							esc_o.z)
	# Sobrancelhas (Frente BM): giram menos em torno do centro e
	# transladam junto (canto externo não sobe na raiva = sem
	# gangorra/graveto), juntam no corrugador, ênfase da fala
	# levanta com assimetria, contaminado treme contido.
	for lado_sob: int in mini(_sobrancelhas.size(), 2):
		var sob_no: Variant = _sobrancelhas[lado_sob]
		if is_instance_valid(sob_no) and sob_no is Node3D \
				and _sobr_base.size() > lado_sob:
			var base_sob: Array = _sobr_base[lado_sob] as Array
			var sinal_sob: float = -1.0 if lado_sob == 0 else 1.0
			var assimetria_sob: float = _cont_peso * 0.0018 \
				* (1.0 if lado_sob == 0 else -0.4)
			var tremor_sob: float = _cont_peso * 0.00055 \
				* sin(_tempo * 17.3 + _fase_ind * 3.0
					+ float(lado_sob) * 2.1) * sin(_tempo * 5.7)
			var lado_fator: float = 1.0 + _face_sobr_assim \
				* (1.0 if lado_sob == 0 else -1.0)
			var bloqueio_enfase: float = clampf( \
				float(_expr_pesos.get("sofrimento", 0.0)) * 0.55 \
				+ float(_expr_pesos.get("tristeza", 0.0)) * 0.28, 0.0, 0.72)
			var enfase_sob: float = _p_falando * _fala_sobr \
				* _fala_sobr_ganho * 0.0024 \
				* (1.0 - bloqueio_enfase) \
				* (1.0 if lado_sob == 0 else 0.82)
			var tensao_corrugador: float = clampf(maxf(float(ex[1]), 0.0) \
				+ float(_expr_pesos.get("medo", 0.0)) * 0.12 \
				+ float(_expr_pesos.get("sofrimento", 0.0)) * 0.16, \
				0.0, 0.62)
			var juntar_sob: float = tensao_corrugador \
				* 0.0050 * k_rosto
			(sob_no as Node3D).position = (base_sob[0] as Vector3) \
				+ Vector3(-sinal_sob * juntar_sob,
					(float(ex[0]) - float(ex[1]) * 0.0022 \
						+ float(_expr_pesos.get("tristeza", 0.0)) \
						* 0.0011 - float(_expr_pesos.get("raiva", 0.0)) \
						* 0.0007) * lado_fator + _face_sobr_assim \
						* (1.0 if lado_sob == 0 else -1.0) \
						+ assimetria_sob + tremor_sob \
						+ enfase_sob * lado_fator, 0.0)
			var rot_sob: Vector3 = base_sob[1] as Vector3
			rot_sob.z += sinal_sob * float(ex[1]) * 0.43
			# Frente 200: sobrancelha obliqua da tristeza (canto
			# interno sobe, externo cai) — nao e so levantar as duas.
			rot_sob.z -= sinal_sob * clampf(float(
				_expr_pesos.get("tristeza", 0.0)), 0.0, 1.0) * 0.18
			(sob_no as Node3D).rotation = rot_sob
	if is_instance_valid(_boca):
		# Abertura total: expressão (boca_y da tabela vira abertura,
		# negativo aperta) + sílaba da fala + risada + tremor
		# contido do contaminado. Largura: expressão × vogal.
		var abertura_expr: float = (float(ex[4]) - 1.0) * 0.55
		_facial_abertura = abertura_expr \
			+ _p_falando * _fala_abertura \
			+ _p_rindo * (0.62 + 0.18 * sin(_tempo * 7.5)) \
			+ _cont_peso * 0.035 * sin(_tempo * 19.1 + _fase_ind) \
				* sin(_tempo * 7.3)
		_facial_largura = float(ex[3]) \
			* lerpf(1.0, _fala_largura, _p_falando) \
			* (1.0 + 0.22 * _p_rindo)
		_facial_dy = float(ex[5]) \
			+ float(_expr_pesos.get("alegria", 0.0)) \
			* (0.00065 + _face_sorriso_assim * 0.00025)
		# Sorriso humano raramente é perfeitamente simétrico: um canto
		# sobe um pouco antes/mais que o outro. A tensão também aperta
		# discretamente a boca quando a fala fica séria.
		var sorriso_ativo: float = clampf(_expr_pesos.get("alegria", 0.0), 0.0, 1.0)
		var tensao_fala: float = _p_falando * (1.0 - _fala_largura)
		_facial_rot = _dor_pulso * 0.06 + _cont_peso * 0.02 \
			* sin(_tempo * 0.9 + _fase_ind) \
			+ _cont_peso * 0.012 * sin(_tempo * 13.7 + _fase_ind * 2.0) \
			+ sorriso_ativo * _face_sorriso_assim * 0.11 \
			- tensao_fala * _face_tensao * 0.018
		var tensao_emocional: float = clampf( \
			float(_expr_pesos.get("raiva", 0.0)) * 0.045 \
			+ float(_expr_pesos.get("sofrimento", 0.0)) * 0.025 \
			+ _p_dor * 0.035, 0.0, 0.09)
		_facial_largura *= 1.0 - tensao_fala * 0.035 \
			- tensao_emocional
		# Frente 200: queixo treme contido na tristeza/dor (choro
		# segurado), sem virar tremor de contaminado.
		var treme_queixo: float = clampf(float(
			_expr_pesos.get("tristeza", 0.0)) * 0.7
			+ float(_expr_pesos.get("sofrimento", 0.0)) * 0.5, 0.0, 1.0)
		_facial_dy += treme_queixo * 0.00045 * sin(_tempo * 11.7
			+ _fase_ind) * sin(_tempo * 3.1)
		_aplicar_boca(_facial_abertura, _facial_largura,
			_facial_dy, _facial_rot)
	_aplicar_pecas_200(delta)
	_aplicar_pecas_500(delta)
	# olhar_para (alvo no mundo) vence o olhar_desvio do diretor:
	# somar os dois girava a cabeça além do alvo na conversa.
	var desvio: Vector2 = Vector2.ZERO if _olhar_ativo else olhar_desvio
	var cabeca_pitch: float = _postura * 0.16 + _p_curvado * 0.26 \
		- inclinacao * 0.55 + _olhar_atual.y * (1.0 - movimento * 0.6) \
		+ desvio.y + float(ex[6]) \
		+ 0.13 * _p_cansaco + _dor_pulso * 0.14 + _suspiro * 0.08 \
		+ float(_expr_pesos.get("tristeza", 0.0)) * 0.035 \
		- float(_expr_pesos.get("surpresa", 0.0)) * 0.018 \
		+ _impacto_pos.x * 0.8 \
		+ _p_falando * (_fala_cabeca.x + 0.014 * _fala_lenta
			* _fala_cab_ganho) \
		+ 0.017 * respirar_atrasado \
		+ idle_k * 0.012 * sin(_tempo * 0.53 + _fase_ind) \
		+ _p_rindo * (-0.16 + 0.04 * sin(_tempo * 7.5)) \
		- 0.030 * sin(2.0 * _fase + 0.6) * movimento * env_marcha
	var cabeca_yaw: float = _olhar_atual.x * (1.0 - movimento * 0.65) \
		- tronco_yaw * 0.55 + desvio.x \
		+ clampf(_curva_suave * 0.12, -0.28, 0.28) * movimento \
		+ _p_gesticulando * 0.08 * sin(_tempo * 1.3 + _fase_ind) \
		+ idle_k * 0.011 * sin(_tempo * 0.37 + _fase_ind * 1.7)
	var cabeca_roll: float = -tronco_roll * 0.5 + float(ex[7]) \
		+ _impacto_pos.y * 0.8 \
		+ idle_k * (0.006 * sin(_tempo * 0.43 + _fase_ind * 2.3)
			- apoio_vivo * 0.012) \
		+ _p_falando * _fala_cabeca.y

	# ---- Braços: balanço com atraso, cotovelo variável, misturas.
	var balanco_braco: float = _onda_apoio(_fase - 0.32)
	# Balanço do braço acompanha a passada casada (não um número
	# solto): andar ~0,27 rad, correr ~0,45, cansado encolhe.
	var amp_braco: float = clampf(absf(amp_quad_x) * 0.62, 0.0, 0.5) \
		* (1.0 - 0.35 * _p_cansaco) * _ind_gesto_amp
	var cot_base: float = -0.18 * (1.0 - movimento) \
		- (0.32 + 0.55 * corrida) * movimento
	# Braço atrasa em relação à perna e reage à aceleração (inércia);
	# recuando, abre em guarda; lateral, o lado da direção lidera.
	# Idle: ombro sobe/abre com a respiração (atrasado), assimetria
	# do indivíduo e balanço pendular mínimo — sem rigidez de boneco.
	var atraso_braco: float = clampf(-_acel_local.y * 0.05, -0.22, 0.22)
	var guarda_recuo: float = clampf(-dir_frente, 0.0, 1.0) * movimento
	var omb_e := Vector3(balanco_braco * amp_braco
			* (1.0 if dir_frente >= 0.0 else -1.0)
		+ idle_k * (0.052 * respirar_atrasado
			+ 0.030 * sin(_tempo * 0.83 + _fase_ind)) + atraso_braco
		- 0.45 * guarda_recuo + 0.12 * _p_cansaco,
		0.0, -0.075 - 0.03 * movimento - 0.22 * guarda_recuo
			- dir_lateral * 0.10 * movimento
			- idle_k * 0.013 * respirar_atrasado - _ind_ombro_assim)
	var omb_d := Vector3(-balanco_braco * amp_braco
			* (1.0 if dir_frente >= 0.0 else -1.0)
			* (1.0 - 0.3 * _p_mancando)
		+ idle_k * (0.052 * respirar_atrasado
			+ 0.030 * sin(_tempo * 0.83 + _fase_ind + 2.4)) + atraso_braco
		- 0.45 * guarda_recuo + 0.12 * _p_cansaco,
		0.0, 0.075 + 0.03 * movimento + 0.22 * guarda_recuo
			- dir_lateral * 0.10 * movimento
			+ idle_k * 0.013 * respirar_atrasado + _ind_ombro_assim * 0.7)
	# Cotovelo lidera o ombro um tico e dobra mais com o braço à
	# frente (mão sobe), estende atrás — pêndulo com articulação,
	# não vara rígida. Correndo os braços abrem e respiram em z.
	var cot_e := Vector3(cot_base
		- (0.34 + 0.30 * corrida)
			* maxf(0.0, -_onda_apoio(_fase - 0.12)) * movimento
		- idle_k * 0.03 * (0.5 + 0.5 * sin(_tempo * 0.61 + _fase_ind)),
		0.0, 0.0)
	var cot_d := Vector3(cot_base
		- (0.34 + 0.30 * corrida)
			* maxf(0.0, _onda_apoio(_fase - 0.12)) * movimento
		- idle_k * 0.03 * (0.5 + 0.5 * sin(_tempo * 0.61 + _fase_ind + 3.1)),
		0.0, 0.0)
	omb_e.z -= (0.015 + 0.05 * corrida) * movimento \
		* (0.5 + 0.5 * cos(2.0 * _fase))
	omb_d.z += (0.015 + 0.05 * corrida) * movimento \
		* (0.5 + 0.5 * cos(2.0 * _fase))
	# Pulso atrasa em relação ao antebraço (mão solta no fim da
	# cadeia, não soldada).
	var pulso_e_x: float = -0.10 - 0.13 * sin(_fase - 1.05) * movimento \
		+ idle_k * 0.03 * sin(_tempo * 0.97 + _fase_ind)
	var pulso_d_x: float = -0.10 + 0.13 * sin(_fase - 1.05) * movimento \
		+ idle_k * 0.03 * sin(_tempo * 0.97 + _fase_ind + 1.9)
	if _pivo_peso > 0.01:
		var contra: float = sin(_pivo_fase) * _pivo_peso
		omb_e.x += dir_pivo * 0.20 * contra
		omb_d.x -= dir_pivo * 0.20 * contra
	# Ombros sobem/abrem ao inspirar no esforço (respiração
	# torácica visível), sincronizados com o peito e atrasados.
	var esforco_resp: float = clampf(corrida + 0.7 * _ofego, 0.0, 1.0)
	omb_e.z -= 0.030 * respirar_atrasado * esforco_resp
	omb_d.z += 0.030 * respirar_atrasado * esforco_resp
	omb_e.x -= 0.35 * _p_curvado
	omb_d.x -= 0.35 * _p_curvado
	omb_e.z -= 0.12 * _p_curvado
	omb_d.z += 0.12 * _p_curvado
	# Sentado: maos sobre as coxas, cotovelos junto ao corpo.
	# Y grande no cotovelo torcia o antebraco p/ cima (mao sumia
	# na almofada / braco quebrado no print do sofa).
	omb_e = omb_e.lerp(Vector3(-0.52, 0.0, 0.02), _p_sentado)
	omb_d = omb_d.lerp(Vector3(-0.50, 0.0, -0.02), _p_sentado)
	cot_e = cot_e.lerp(Vector3(-0.95, 0.0, 0.0), _p_sentado)
	cot_d = cot_d.lerp(Vector3(-0.92, 0.0, 0.0), _p_sentado)
	omb_e = omb_e.lerp(Vector3(-0.55, 0.0, -0.22), peso_ag)
	omb_d = omb_d.lerp(Vector3(-0.55, 0.0, 0.22), peso_ag)
	cot_e = cot_e.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)
	cot_d = cot_d.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)

	# Idle vivo: gestos por FORA do tronco. Envelope com derivada
	# zero nas pontas + peso suavizado: entrar, sair e ser
	# interrompido (andar/falar) nunca teleporta o braço.
	if _gesto > 0:
		if not _gesto_saindo:
			_gesto_t += delta
		var k: float = clampf(_gesto_t / _gesto_dur, 0.0, 1.0)
		var alvo_gesto: float = 0.0
		if not _gesto_saindo:
			alvo_gesto = smoothstep(0.0, 0.32, k) \
				* smoothstep(1.0, 0.68, k) \
				* minf(_ind_gesto_amp, 1.0) * _gesto_amp_var
			_gesto_peso = lerpf(_gesto_peso, alvo_gesto,
				1.0 - exp(-delta * 9.0))
		else:
			# Saída linear ~0,45s: derivada constante e baixa mesmo
			# com pose longe da base (coçar -> andar).
			_gesto_peso = move_toward(_gesto_peso, 0.0, delta * 2.2)
		var peso_gesto: float = _gesto_peso
		var g_omb_e := omb_e
		var g_omb_d := omb_d
		var g_cot_e := cot_e
		var g_cot_d := cot_d
		var s_esp: float = -1.0 if _gesto_espelho else 1.0
		match _gesto:
			1:  # Coçar o cabelo: sobe por fora, cotovelo bem pra fora
				# (antes a mão enterrava ~8cm na cápsula da cabeça).
				g_omb_d = Vector3(-0.10, 0.0, 3.02)
				g_cot_d = Vector3(-1.95 + 0.22 * sin(_gesto_t * 9.0), 0.0, 1.5)
				g_omb_e = Vector3(0.05, 0.0, -0.1)
				g_cot_e = Vector3(-0.3, 0.0, 0.0)
				cabeca_roll -= 0.12 * peso_gesto * s_esp
			2:  # Limpar o ombro: braço à frente do tronco, cotovelo
				# fora do peito (antes enterrava ~11cm no tronco).
				g_omb_e = Vector3(-0.58, 0.0, 0.82)
				g_cot_e = Vector3(-2.05 + 0.22 * sin(_gesto_t * 7.0), 0.0, 0.0)
				g_omb_d = Vector3(0.05, 0.0, 0.1)
				g_cot_d = Vector3(-0.3, 0.0, 0.0)
				cabeca_pitch += 0.14 * peso_gesto
			3:  # Mão na nuca (contato atrás da cabeça, sem enterrar).
				g_omb_d = Vector3(-0.35, 0.0, 2.9)
				g_cot_d = Vector3(-2.42, 0.0, 1.45)
				g_omb_e = Vector3(0.1, 0.0, -0.35)
				g_cot_e = Vector3(-0.9, 0.0, 0.0)
				cabeca_pitch -= 0.08 * peso_gesto
				cabeca_roll -= 0.08 * peso_gesto * s_esp
			4:  # Cruzar os braços (antebraços à frente da barriga).
				g_omb_e = Vector3(-0.56, 0.0, 0.5)
				g_omb_d = Vector3(-0.6, 0.0, -0.5)
				g_cot_e = Vector3(-1.3, 1.3, 0.0)
				g_cot_d = Vector3(-1.3, -1.35, 0.0)
				cabeca_yaw += 0.25 * peso_gesto * s_esp
			5:  # Mão na cintura.
				g_omb_d = Vector3(0.55, 0.0, 0.3)
				g_cot_d = Vector3(-1.75, 0.0, 0.0)
				g_omb_e = Vector3(0.05, 0.0, -0.12)
				g_cot_e = Vector3(-0.35, 0.0, 0.0)
				cabeca_yaw += 0.35 * peso_gesto * s_esp
				cabeca_pitch -= 0.05 * peso_gesto
			6:  # Mãos juntas à frente (quem espera/escuta).
				var aperto: float = 0.03 * sin(_gesto_t * 1.9)
				g_omb_e = Vector3(-0.48, -0.18, -0.10)
				g_omb_d = Vector3(-0.48, 0.18, 0.10)
				g_cot_e = Vector3(-0.98 + aperto, 0.55, 0.0)
				g_cot_d = Vector3(-0.98 - aperto, -0.55, 0.0)
				cabeca_pitch += 0.06 * peso_gesto
			7:  # Olhar o pulso (relógio/checar a mão).
				g_omb_e = Vector3(-0.72, 0.0, -0.28)
				g_cot_e = Vector3(-1.55, 0.35, 0.0)
				g_omb_d = Vector3(0.05, 0.0, 0.12)
				g_cot_d = Vector3(-0.35, 0.0, 0.0)
				cabeca_pitch += 0.28 * peso_gesto
				cabeca_yaw -= 0.18 * peso_gesto * s_esp
			9:  # Encolher os ombros: sobem e fecham, queixo afunda
				# entre eles (frio, vergonha, "sei lá" sem fala).
				g_omb_e = Vector3(-0.02, 0.0, -0.44)
				g_omb_d = Vector3(-0.02, 0.0, 0.44)
				g_cot_e = Vector3(-0.60, 0.0, 0.0)
				g_cot_d = Vector3(-0.60, 0.0, 0.0)
				cabeca_pitch += 0.10 * peso_gesto
				cabeca_roll += 0.05 * sin(_gesto_t * 1.9) * peso_gesto
			10:  # Esfregar o antebraço: mão varre o outro braço
				# (frio/ansiedade), olhar acompanha a mão.
				g_omb_e = Vector3(-0.62, 0.0, -0.18)
				g_cot_e = Vector3(-0.25, 0.0, 0.0)
				g_omb_d = Vector3(-0.58 + 0.10 * sin(_gesto_t * 5.2),
					0.28, 0.05)
				g_cot_d = Vector3(-1.15 + 0.42 * sin(_gesto_t * 5.2),
					-0.55, 0.0)
				cabeca_pitch += 0.16 * peso_gesto
				cabeca_yaw -= 0.14 * peso_gesto * s_esp
			11:  # 316) Passar a mao no rosto/testa (cansaco,
				# calor, pensando): palma varre a testa e desce.
				g_omb_d = Vector3(-0.55 + 0.10 * sin(_gesto_t * 2.6),
					0.0, 0.55)
				g_cot_d = Vector3(-2.30 + 0.18 * sin(_gesto_t * 2.6),
					-0.30, 0.0)
				g_omb_e = Vector3(0.05, 0.0, -0.12)
				g_cot_e = Vector3(-0.32, 0.0, 0.0)
				cabeca_pitch += 0.10 * peso_gesto
				cabeca_roll += 0.06 * peso_gesto * s_esp
			12:  # 317) Esfregar as maos (frio/ansiedade): palmas
				# juntas a frente, vaivem curto dos antebracos.
				var esfrega500: float = sin(_gesto_t * 7.5)
				g_omb_e = Vector3(-0.52 + 0.07 * esfrega500, -0.22, -0.06)
				g_omb_d = Vector3(-0.52 - 0.07 * esfrega500, 0.22, 0.06)
				g_cot_e = Vector3(-1.05 - 0.16 * esfrega500, 0.45, 0.0)
				g_cot_d = Vector3(-1.05 + 0.16 * esfrega500, -0.45, 0.0)
				cabeca_pitch += 0.13 * peso_gesto
			13:  # 318) Mao no bolso: braco desce junto a coxa,
				# ombro cai, peso vai p/ a outra perna, olhar longe.
				g_omb_d = Vector3(0.28, 0.0, 0.16)
				g_cot_d = Vector3(-0.55, -0.25, 0.0)
				g_omb_e = Vector3(0.02, 0.0, -0.14)
				g_cot_e = Vector3(-0.38, 0.0, 0.0)
				cabeca_yaw += 0.20 * peso_gesto * s_esp
				cabeca_pitch -= 0.04 * peso_gesto
			14:  # 319) Alongar o pescoco com a mao: puxa a cabeca
				# p/ o lado, ombro oposto desce (tensao do dia).
				g_omb_d = Vector3(-0.15, 0.0, 2.85)
				g_cot_d = Vector3(-2.55, 0.0, 1.35)
				g_omb_e = Vector3(0.18, 0.0, -0.30)
				g_cot_e = Vector3(-0.22, 0.0, 0.0)
				cabeca_roll += 0.30 * peso_gesto * s_esp
				cabeca_pitch += 0.05 * peso_gesto
			8:  # Alongar ombros/pescoço: abre o peito, cabeça rola.
				g_omb_e = Vector3(0.28, 0.0, -0.55)
				g_omb_d = Vector3(0.28, 0.0, 0.55)
				g_cot_e = Vector3(-0.25, 0.0, 0.0)
				g_cot_d = Vector3(-0.25, 0.0, 0.0)
				cabeca_pitch -= 0.12 * peso_gesto
				cabeca_roll += 0.14 * sin(_gesto_t * 1.6) * peso_gesto
		if _gesto_espelho:
			# Espelha o gesto (troca os lados, nega y/z): coçar com
			# a esquerda não é o mesmo desenho da direita repetido.
			var tmp_omb: Vector3 = g_omb_e
			var tmp_cot: Vector3 = g_cot_e
			g_omb_e = Vector3(g_omb_d.x, -g_omb_d.y, -g_omb_d.z)
			g_omb_d = Vector3(tmp_omb.x, -tmp_omb.y, -tmp_omb.z)
			g_cot_e = Vector3(g_cot_d.x, -g_cot_d.y, -g_cot_d.z)
			g_cot_d = Vector3(tmp_cot.x, -tmp_cot.y, -tmp_cot.z)
		omb_e = omb_e.lerp(g_omb_e, peso_gesto)
		omb_d = omb_d.lerp(g_omb_d, peso_gesto)
		cot_e = cot_e.lerp(g_cot_e, peso_gesto)
		cot_d = cot_d.lerp(g_cot_d, peso_gesto)
		if (k >= 1.0 and not _gesto_saindo) \
				or (_gesto_saindo and _gesto_peso < 0.01):
			_gesto = 0
			_gesto_saindo = false
			_gesto_peso = 0.0
			_proximo_gesto = _rng.randf_range(3.5, 7.5)

	# Gesto do diretor (prólogo): risada/enfase/suspiro/olhar/servir/
	# beijo/beber/celular — braços e cabeça assumem a animação fina.
	# Interrompido por outro gesto: crossfade de 0,28s entre os dois
	# (antes o envelope zerava e o braço teleportava ~1 rad/frame).
	_gesto_dir_t += delta
	_gesto_dir_ant_t += delta
	if _gesto_dir_cross < 1.0:
		_gesto_dir_cross = minf(_gesto_dir_cross + delta / 0.28, 1.0)
	var gesto_dir_ativo: bool = _gesto_dir_t < _gesto_dir_dur \
		or (_gesto_dir_cross < 1.0 and _gesto_dir_ant_t < _gesto_dir_ant_dur)
	var estado_gesto: Dictionary = {}
	if gesto_dir_ativo:
		estado_gesto = {
			"omb_e": omb_e, "omb_d": omb_d, "cot_e": cot_e, "cot_d": cot_d,
			"cabeca_pitch": cabeca_pitch, "cabeca_yaw": cabeca_yaw,
			"raiz_y": raiz_pos.y, "raiz_x": raiz_pos.x,
			"tronco": pose["tronco"], "bacia": pose["bacia"]}
	if _gesto_dir_cross < 1.0 and _gesto_dir_ant_t < _gesto_dir_ant_dur:
		var kc: float = _gesto_dir_cross
		kc = kc * kc * kc * (kc * (kc * 6.0 - 15.0) + 10.0)
		estado_gesto = _aplicar_gesto_diretor(_gesto_dir_ant_tipo,
			_gesto_dir_ant_t, _gesto_dir_ant_dur, 1.0 - kc, estado_gesto)
		estado_gesto = _aplicar_gesto_diretor(_gesto_dir_tipo,
			_gesto_dir_t, _gesto_dir_dur, kc, estado_gesto)
	elif _gesto_dir_t < _gesto_dir_dur:
		estado_gesto = _aplicar_gesto_diretor(_gesto_dir_tipo,
			_gesto_dir_t, _gesto_dir_dur, 1.0, estado_gesto)
	if gesto_dir_ativo:
		omb_e = estado_gesto["omb_e"]
		omb_d = estado_gesto["omb_d"]
		cot_e = estado_gesto["cot_e"]
		cot_d = estado_gesto["cot_d"]
		cabeca_pitch = float(estado_gesto["cabeca_pitch"])
		cabeca_yaw = float(estado_gesto["cabeca_yaw"])
		raiz_pos.y = float(estado_gesto["raiz_y"])
		raiz_pos.x = float(estado_gesto.get("raiz_x", raiz_pos.x))
		pose["tronco"] = estado_gesto["tronco"]
		pose["bacia"] = estado_gesto.get("bacia", pose["bacia"])

	# Conversa e risada.
	# Com arma na mão a conversa gesticula quase só com a cabeça:
	# braço armado acenando lia soldado distraído (Frente BY).
	var amp_conversa: float = maxf(_p_gesticulando, _p_falando * 0.68) \
		* (1.0 - _p_carregando) * (1.0 - 0.35 * movimento) \
		* (1.0 - 0.85 * _p_porte)
	if amp_conversa > 0.001:
		# Conversa por EVENTOS, não por seno: frases gestuais com
		# alvo sorteado (uma mão lidera, a outra apoia/repousa),
		# chegada rápida + pausa de verdade entre gestos, e repouso
		# quando a fala pausa. O seno fixo de 2,7Hz tinha desvio de
		# intervalo de 0,01s no QA — metrônomo de braço.
		if _conv_para.is_empty():
			_conv_de = _pose_conversa_repouso()
			_conv_para = _conv_de.duplicate()
			_conv_t = 0.0
			_conv_dur = 0.4
		_conv_t += delta
		if _conv_t >= _conv_dur:
			_conv_de = _conv_para
			_conv_para = _sortear_gesto_conversa()
			_conv_t = 0.0
		# Chega em ~55% do tempo e SEGURA o resto (beat + hold).
		var kc: float = clampf(_conv_t / maxf(_conv_dur * 0.55, 0.01),
			0.0, 1.0)
		kc = kc * kc * kc * (kc * (kc * 6.0 - 15.0) + 10.0)
		var conv: Dictionary = {}
		for nome_c: String in _conv_para.keys():
			conv[nome_c] = ((_conv_de.get(nome_c, _conv_para[nome_c])
				as Vector3).lerp(_conv_para[nome_c] as Vector3, kc))
		omb_e = omb_e.lerp(conv["omb_e"] as Vector3, amp_conversa)
		omb_d = omb_d.lerp(conv["omb_d"] as Vector3, amp_conversa)
		cot_e = cot_e.lerp(conv["cot_e"] as Vector3, amp_conversa)
		cot_d = cot_d.lerp(conv["cot_d"] as Vector3, amp_conversa)
		pulso_e_x = lerpf(pulso_e_x,
			(conv["pulso_e"] as Vector3).x, amp_conversa)
		pulso_d_x = lerpf(pulso_d_x,
			(conv["pulso_d"] as Vector3).x, amp_conversa)
	var peso_riso: float = _p_rindo * (1.0 - _p_carregando)
	if peso_riso > 0.001:
		var treme: float = 0.06 * sin(_tempo * 7.5)
		omb_e = omb_e.lerp(Vector3(-0.28 + treme, 0.0, -0.42), peso_riso)
		var omb_d_riso := Vector3(-0.28 - treme, 0.0, 0.42).lerp(
			Vector3(0.05, 0.0, 0.32), _p_sentado)
		omb_d = omb_d.lerp(omb_d_riso, peso_riso)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), peso_riso)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0).lerp(
			Vector3(-1.8, -0.8, 0.0), _p_sentado), peso_riso)
	if _p_carregando > 0.001:
		# A carga atrasa em relação ao passo: os braços cedem um
		# tico a cada apoio e o tronco compensa — peso carregado,
		# não caixa colada no peito.
		var cede: float = 0.045 * sin(2.0 * _fase - 0.7) * movimento
		omb_e = omb_e.lerp(Vector3(-0.72 + cede, -0.1, -0.2),
			_p_carregando)
		omb_d = omb_d.lerp(Vector3(-0.72 + cede, 0.1, 0.2),
			_p_carregando)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		pulso_e_x = lerpf(pulso_e_x, -0.15, _p_carregando)
		pulso_d_x = lerpf(pulso_d_x, -0.15, _p_carregando)

	pose["cabeca"] = Vector3(cabeca_pitch, cabeca_yaw, cabeca_roll)
	pose["ombro_e"] = omb_e
	pose["ombro_d"] = omb_d
	pose["cotovelo_e"] = cot_e
	pose["cotovelo_d"] = cot_d
	# Sentado: pulso gira p/ palma sobre a coxa (antes palma p/ cima,
	# mao espalmada no print do sofa).
	pulso_e_x = lerpf(pulso_e_x, -0.35, _p_sentado)
	pulso_d_x = lerpf(pulso_d_x, -0.35, _p_sentado)
	pose["pulso_e"] = Vector3(pulso_e_x, 0,
		-0.07 * idle_k + 0.85 * _p_sentado)
	pose["pulso_d"] = Vector3(pulso_d_x, 0,
		0.07 * idle_k - 0.85 * _p_sentado)

	# ---- Camada contaminado/cansaço/dor/morte sobre a pose montada.
	if _cont_peso > 0.001 or _p_dor > 0.001 or _caido > 0.001:
		var est: String = estado_contaminado
		var tremor_amp: float = _cont_peso * (0.020
			+ 0.016 * _cont_alerta
			+ (0.018 if est in ["perseguir", "atacar", "fugindo"] else 0.0))
		# Tremor com fase do indivíduo: grupo de contaminados não
		# treme em coro no mesmo frame.
		var tremor: float = sin(_tempo * 23.0 + _fase_ind * 7.0) \
			+ 0.6 * sin(_tempo * 31.7 + 1.3 + _fase_ind * 3.0)
		var tremor2: float = sin(_tempo * 19.3 + 2.1 + _fase_ind * 5.0) \
			+ 0.6 * sin(_tempo * 27.9 + _fase_ind * 11.0)
		var curv_cont: float = _cont_peso * (0.16
			+ (0.10 if est in ["repouso", "patrulha", "buscar"] else 0.0)
			+ (0.06 if est == "perseguir" else 0.0))
		var cab: Vector3 = pose["cabeca"] as Vector3
		# Cabeça treme menos que o corpo (Frente BM): tremor facial
		# contido lê doença; cabeça chacoalhando lia boneco.
		cab.x += curv_cont * 0.38 + tremor * tremor_amp * 0.35
		cab.z += _cont_peso * 0.11 + tremor2 * tremor_amp * 0.3
		if est in ["repouso", "investigar", "buscar", "perder_alvo"]:
			cab.y += _cont_peso * 0.16 * sin(_tempo * 0.43 + 1.0)
		pose["cabeca"] = cab
		var tro: Vector3 = pose["tronco"] as Vector3
		tro.x += curv_cont + tremor2 * tremor_amp * 0.45
		tro.z += _cont_peso * 0.045 + tremor * tremor_amp * 0.4
		pose["tronco"] = tro
		# Braço pendurado assimétrico + dedos em garra (fechar abaixo).
		var oe: Vector3 = pose["ombro_e"] as Vector3
		var od: Vector3 = pose["ombro_d"] as Vector3
		oe.x += _cont_peso * 0.22 + tremor * tremor_amp * 1.4
		od.x += _cont_peso * 0.05 + tremor2 * tremor_amp * 1.4
		oe.z -= _cont_peso * 0.10
		od.z += _cont_peso * 0.16
		if est == "suspeita":
			# Congela e foca: tronco sobe, braços param meio caminho.
			tro.x -= _cont_peso * 0.10
			pose["tronco"] = tro
			oe = oe.lerp(Vector3(-0.25, 0, -0.28), _cont_peso * 0.7)
			od = od.lerp(Vector3(-0.25, 0, 0.28), _cont_peso * 0.7)
		elif est == "atacar":
			# Telegraph 0,45s (IA): encolhe e levanta o braço, depois
			# golpe — encolhe chega no auge exatamente quando o dano
			# da IA cai (TELEGRAPH_ATAQUE_S, mesmo relógio).
			var tele: float = clampf(_ataque_t / TELEGRAPH_ATAQUE_S, 0.0, 1.0)
			var golpe: float = clampf((_ataque_t - TELEGRAPH_ATAQUE_S)
				/ GOLPE_ATAQUE_S, 0.0, 1.0)
			var encolhe: float = sin(tele * PI * 0.5) * (1.0 - golpe)
			tro.x += _cont_peso * (0.22 * encolhe + 0.30 * golpe)
			pose["tronco"] = tro
			od = od.lerp(Vector3(-2.35, 0, 0.45), _cont_peso * encolhe)
			od = od.lerp(Vector3(-0.75, 0.25, 0.10), _cont_peso * golpe)
			oe = oe.lerp(Vector3(0.35, 0, -0.40),
				_cont_peso * maxf(encolhe, golpe))
			raiz_pos.y -= _cont_peso * 0.07 * encolhe
		elif est in ["recuar_ferido", "fugindo"]:
			# Guarda o lado ferido, recua de frente pra ameaça.
			oe = oe.lerp(Vector3(-0.85, 0.35, -0.10), _cont_peso * 0.8)
			od = od.lerp(Vector3(-0.55, -0.2, 0.35), _cont_peso * 0.6)
		pose["ombro_e"] = oe
		pose["ombro_d"] = od
		if _p_dor > 0.001:
			# Mão protege o tronco no pulso de dor.
			var guarda: float = clampf(_p_dor * 0.45 + _dor_pulso * 0.6,
				0.0, 1.0) * (1.0 - _p_carregando)
			pose["ombro_d"] = (pose["ombro_d"] as Vector3).lerp(
				Vector3(-0.62, -0.42, 0.06), guarda)
			pose["cotovelo_d"] = (pose["cotovelo_d"] as Vector3).lerp(
				Vector3(-1.55, -0.5, 0), guarda)
		if _caido > 0.001:
			# Morte/neutralizado: corpo cede e assenta (sem respawn seco).
			var pose_caido: Dictionary = {
				"bacia": Vector3(-1.40, 0.06, 0.05),
				"tronco": Vector3(-0.06, 0.10, 0.08),
				"cabeca": Vector3(0.30, 0.42, 0.10),
				"ombro_e": Vector3(0.30, 0, -0.55),
				"ombro_d": Vector3(-0.20, 0, 0.62),
				"cotovelo_e": Vector3(-0.35, 0, 0),
				"cotovelo_d": Vector3(-0.55, -0.3, 0),
				"quadril_e": Vector3(-0.12, -0.05, -0.10),
				"quadril_d": Vector3(-0.38, 0.12, 0.14),
				"joelho_e": Vector3(0.16, 0, 0),
				"joelho_d": Vector3(0.58, 0, 0),
				"tornozelo_e": Vector3(0.40, 0, 0),
				"tornozelo_d": Vector3(0.34, 0, 0)}
			for nome_c: String in pose_caido.keys():
				if pose.has(nome_c):
					pose[nome_c] = (pose[nome_c] as Vector3).lerp(
						pose_caido[nome_c] as Vector3, _caido)
			raiz_pos = raiz_pos.lerp(Vector3(0.06, -0.60, -0.10), _caido)

	# ---- Porte de arma (Frente BY): empunhadura em idle/locomoção/
	# agachado. Fica ABAIXO da escalada e da animação do diretor
	# (ambas misturam por cima logo abaixo) e o peso zera durante
	# elas: climb/interação/trocar/recarregar soltam o porte e ele
	# volta sozinho ao fim, sem o gameplay desligar nada. Sentado,
	# carregando, gesto de cutscene e morto também soltam (mãos
	# ocupadas/cena manda). Marley vulnerável, não soldado: tudo
	# baixo, cotovelo junto ao corpo, cano/lâmina apontando pra
	# baixo-frente, peso da arma derrubando o braço no cansaço.
	# Sem IK: FK calibrada pro prop em pulso_d (cano em +Z do osso;
	# pulso x positivo compensa o antebraço levantado p/ o cano não
	# subir — sem isso a arma apontava pro céu ao dobrar o cotovelo).
	var porte_suprimido: bool = escalando or _anim_nome != "" \
		or gesto_dir_ativo or _caido > 0.3
	var alvo_peso_porte: float = 0.0
	if _arma_porte != "" and not porte_suprimido:
		alvo_peso_porte = (1.0 - _p_sentado) * (1.0 - _p_carregando) \
			* (1.0 - _cont_peso)
	_p_porte = move_toward(_p_porte, alvo_peso_porte,
		delta * (2.4 if alvo_peso_porte > _p_porte else 4.2))
	_fechar_porte_d = 0.0
	_fechar_porte_e = 0.0
	if _arma_porte != "":
		_porte_arma_pose = _arma_porte
	if _p_porte > 0.001 and _porte_arma_pose != "":
		# Dinâmica comum: balanço contido da passada (braço armado
		# não balança livre), respiração no ombro, agachado empurra
		# as mãos pra frente e compensa o tronco inclinado p/ o cano
		# não cravar no chão, corrida quica a ponta, cansaço/dor
		# derrubam o porte (arma pesando de verdade).
		var bob_porte: float = balanco * movimento
		var quica: float = sin(2.0 * _fase) * corrida
		var queda: float = 0.10 * _p_cansaco + 0.05 * _p_dor
		var alvo_porte: Dictionary = {}
		match _porte_arma_pose:
			"faca":
				# Baixa e contida junto à coxa, lâmina pra baixo-
				# frente, cotovelo quase colado: medo, não ameaça.
				# Mão esquerda livre (balanço/idle de sempre).
				alvo_porte = {
					"ombro_d": Vector3(-0.24 - 0.16 * peso_ag
						+ 0.05 * bob_porte + queda, -0.10,
						0.17 + 0.015 * respirar_atrasado),
					"cotovelo_d": Vector3(-0.52 - 0.14 * peso_ag
						- 0.05 * bob_porte, -0.20, 0.0),
					"pulso_d": Vector3(0.92 - 0.28 * peso_ag
						+ 0.05 * quica + queda, -0.08, 0.06),
				}
				_fechar_porte_d = 0.88
			"pistola":
				# Uma mão baixa na frente do quadril, cano pra
				# baixo-frente, cotovelo recolhido — sem mira, sem
				# duas mãos, sem postura de soldado. Tremor fino
				# de quem não está acostumado (some andando).
				var tremor_mao: float = 0.010 * sin(_tempo * 7.3
					+ _fase_ind) * (1.0 - movimento) \
					* (1.0 + _p_dor + _p_cansaco)
				alvo_porte = {
					"ombro_d": Vector3(-0.30 - 0.16 * peso_ag
						+ 0.04 * bob_porte + queda, -0.06,
						0.22 + 0.015 * respirar_atrasado),
					"cotovelo_d": Vector3(-0.56 - 0.14 * peso_ag
						- 0.04 * bob_porte, -0.16, 0.0),
					"pulso_d": Vector3(1.04 - 0.26 * peso_ag
						+ 0.07 * quica + queda + tremor_mao,
						-0.06, 0.04),
				}
				_fechar_porte_d = 0.82
			"espingarda":
				# Duas mãos atravessada no quadril: direita na
				# empunhadura junto ao quadril direito, coronha
				# pra trás ao lado da coxa (fora da mochila),
				# esquerda atravessando a barriga até o guarda-
				# mão, cano diagonal pra esquerda-baixo-frente.
				# Tronco gira um tico com o peso, cabeça compensa.
				alvo_porte = {
					"ombro_d": Vector3(-0.02 - 0.12 * peso_ag
						+ 0.03 * bob_porte + queda, -0.42,
						0.46 + 0.015 * respirar_atrasado),
					"cotovelo_d": Vector3(-0.95 - 0.10 * peso_ag
						- 0.03 * bob_porte, -0.36, 0.0),
					"pulso_d": Vector3(0.66 - 0.18 * peso_ag
						+ 0.05 * quica + queda, -0.26, 0.05),
					"ombro_e": Vector3(-0.60 - 0.14 * peso_ag
						- 0.03 * bob_porte + queda * 0.7, 0.22,
						0.20 + 0.015 * respirar_atrasado),
					"cotovelo_e": Vector3(-0.14 - 0.12 * peso_ag
						+ 0.03 * bob_porte, 0.42, 0.0),
					"pulso_e": Vector3(0.70 - 0.18 * peso_ag
						+ 0.04 * quica, 0.18, -0.06),
					"tronco": (pose["tronco"] as Vector3)
						+ Vector3(0.05, 0.16, 0.01),
					"cabeca": (pose["cabeca"] as Vector3)
						+ Vector3(0.02, -0.13, -0.01),
				}
				_fechar_porte_d = 0.88
				_fechar_porte_e = 0.78
		# Crossfade entre armas: o alvo suaviza (trocar faca->
		# espingarda atravessa as poses, não teleporta). Ao nascer
		# do zero o alvo já nasce certo — quem suaviza é o peso.
		if _porte_suave.is_empty() or _p_porte < 0.03:
			_porte_suave = alvo_porte.duplicate()
		else:
			var k_suave: float = 1.0 - exp(-delta * 7.0)
			for nome_p: String in alvo_porte.keys():
				if _porte_suave.has(nome_p):
					_porte_suave[nome_p] = (_porte_suave[nome_p]
						as Vector3).lerp(alvo_porte[nome_p] as Vector3,
						k_suave)
				else:
					# Osso novo na pose (esquerda da espingarda):
					# nasce da pose base atual, sem salto.
					_porte_suave[nome_p] = (pose.get(nome_p,
						Vector3.ZERO) as Vector3).lerp(
						alvo_porte[nome_p] as Vector3, k_suave)
			for nome_velho: String in _porte_suave.keys():
				if not alvo_porte.has(nome_velho):
					# Osso que saiu (espingarda->faca): volta pra
					# pose base e some do alvo quando chega.
					var atual_p: Vector3 = _porte_suave[nome_velho]
					var base_p: Vector3 = pose.get(nome_velho,
						Vector3.ZERO)
					atual_p = atual_p.lerp(base_p, k_suave)
					if atual_p.distance_to(base_p) < 0.01:
						_porte_suave.erase(nome_velho)
					else:
						_porte_suave[nome_velho] = atual_p
		var k_porte: float = _p_porte * _p_porte * (3.0 - 2.0 * _p_porte)
		for nome_p2: String in _porte_suave.keys():
			if pose.has(nome_p2):
				pose[nome_p2] = (pose[nome_p2] as Vector3).lerp(
					_porte_suave[nome_p2] as Vector3, k_porte)
		_fechar_porte_d *= k_porte
		_fechar_porte_e *= k_porte
	elif _p_porte <= 0.001:
		_porte_suave.clear()
		_porte_arma_pose = _arma_porte

	# Escalada sobrescreve a pose (mistura nas pontas p/ não estalar).
	if escalando:
		var esc: Dictionary = _pose_escalada(_escalada_tipo, _escalada_t)
		# Janela de mistura larga: entrar na pose de maos no topo
		# em 10% da subida era um chicote de 20 rad/s no ombro.
		var peso_esc: float = clampf(minf(_escalada_t / 0.30,
			(1.0 - _escalada_t) / 0.30), 0.0, 1.0)
		peso_esc = peso_esc * peso_esc * (3.0 - 2.0 * peso_esc)
		for nome: String in esc.keys():
			if nome == "_raiz_y":
				raiz_pos.y = lerpf(raiz_pos.y, float(esc[nome]), peso_esc)
			elif pose.has(nome):
				pose[nome] = (pose[nome] as Vector3).lerp(
					esc[nome] as Vector3, peso_esc)
			else:
				pose[nome] = (esc[nome] as Vector3) * peso_esc

	# Animação do diretor (tocar_animacao) mistura por cima da pose
	# base com peso suave — entrada/saída sem corte seco.
	if _anim_peso < 0.9:
		_ultima_pose_base = pose.duplicate()
		_ultima_raiz_base = raiz_pos
	var anim: Dictionary = _amostrar_animacao(delta)
	if not anim.is_empty():
		var peso_anim: float = float(anim["peso"])
		var pose_anim: Dictionary = anim["pose"] as Dictionary
		for nome_a: String in pose_anim.keys():
			if pose.has(nome_a):
				pose[nome_a] = (pose[nome_a] as Vector3).lerp(
					pose_anim[nome_a] as Vector3, peso_anim)
			else:
				pose[nome_a] = (pose_anim[nome_a] as Vector3) * peso_anim
		var raiz_anim: Vector3 = anim["raiz"] as Vector3
		raiz_pos = raiz_pos.lerp(raiz_anim, peso_anim)
		var residuo_cross: Dictionary = anim.get("cross", {}) as Dictionary
		var kc_res: float = float(anim.get("kc", 1.0))
		for nome_r: String in residuo_cross.keys():
			if pose.has(nome_r):
				pose[nome_r] = (pose[nome_r] as Vector3).lerp(
					(residuo_cross[nome_r] as Vector3).lerp(
						pose[nome_r] as Vector3, kc_res), peso_anim)
		# Anim sem queda de assento (mexer_celular, comer...) nao pode
		# apagar o drop do sentado: perna sentada + bacia em pe =
		# empoleirado no sofa. So sentar_* codifica a queda na raiz.
		if raiz_anim.y > -0.2 and _p_sentado > 0.01:
			raiz_pos.y -= _p_sentado * maxf(bacia_y - 0.46, 0.2) * peso_anim
		if is_instance_valid(_boca) and _anim_boca != "":
			# Boca da animação vira abertura por peças (Frente BM),
			# misturada com a facial — mastigar/tossir/chamar sem
			# inflar o nó inteiro.
			var abertura_anim: float = _facial_abertura
			var rot_anim: float = _facial_rot
			match _anim_boca:
				"mastigar":
					# Mastiga ENTRE garfadas: quando o garfo sobe
					# (fase ~0,39 do loop) a boca abre pra receber
					# e para de mastigar no ar; a mandíbula varre
					# de lado sincronizada com a abertura e, no fim
					# do ciclo, engole (boca fecha um instante).
					var fase_comer: float = fmod(_anim_t
						/ maxf(_anim_dur, 0.01), 1.0)
					var garfada: float = smoothstep(0.24, 0.34,
						fase_comer) * (1.0 - smoothstep(0.44, 0.54,
						fase_comer))
					var engole_comer: float = exp(-pow(
						(fase_comer - 0.90) / 0.045, 2.0))
					abertura_anim = lerpf(
						0.12 + 0.38 * absf(sin(_anim_t * 7.0)), 0.62,
						garfada)
					abertura_anim = lerpf(abertura_anim, 0.05,
						engole_comer)
					rot_anim = 0.09 * sin(_anim_t * 7.0) \
						* (1.0 - garfada) * (1.0 - engole_comer)
				"tossir":
					abertura_anim = 0.85 \
						* pow(absf(sin(_anim_t * 5.2)), 3.0)
				"chamar":
					abertura_anim = 0.25 + 0.55 \
						* (0.5 + 0.5 * sin(_anim_t * 3.4))
				"aberta":
					abertura_anim = 0.55
			_aplicar_boca(lerpf(_facial_abertura, abertura_anim,
				peso_anim), _facial_largura, _facial_dy,
				lerpf(_facial_rot, rot_anim, peso_anim))

	# Variação viva sobre loops/seguras: o keyframe repete, a
	# pessoa não — olhar ao redor entre garfadas, levantar os olhos
	# do celular de vez em quando, tapinha nas costas no abraço,
	# engolir ao beber. Frequências incomensuráveis com o loop.
	if _anim_nome != "" and _anim_peso > 0.01:
		# Overlay entra junto com o crossfade (senão o olhar de
		# lado do comer saltava 0,22 rad no primeiro frame).
		var pw: float = _anim_peso * _cross_t * _cross_t \
			* (3.0 - 2.0 * _cross_t)
		# Loop: fase dá a volta (senão goles/engolir só existiam
		# no primeiro ciclo e depois a fase saturava em 1,0).
		var fase_anim: float = fmod(_anim_t
			/ maxf(_anim_dur, 0.01), 1.0) if _anim_loop else clampf(
			_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		match _anim_nome:
			"comer":
				var olhar_lado: float = pow(maxf(0.0,
					sin(_anim_t * 0.53 + 1.7)), 6.0)
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(-0.10 * olhar_lado,
							0.26 * olhar_lado, 0.0) * pw
				if pose.has("ombro_e"):
					pose["ombro_e"] = (pose["ombro_e"] as Vector3) \
						+ Vector3(0.025 * sin(_anim_t * 0.91),
							0.0, 0.015 * sin(_anim_t * 0.37)) * pw
				var engole_c: float = exp(-pow(
					(fase_anim - 0.90) / 0.045, 2.0))
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.07 * engole_c, 0.0, 0.0) * pw
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(0.02 * engole_c, 0.0, 0.0) * pw
			"beber":
				var engole: float = pow(maxf(0.0,
					sin(_anim_t * 1.85 + 0.6)), 8.0)
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.055 * engole, 0.0, 0.0) * pw
				# Goles: o copo inclina um pouco mais a cada gole
				# e a cabeça acompanha junto (sincronizados), em
				# vez de uma pose inclinada congelada no contato.
				var contato_b: float = smoothstep(0.30, 0.42,
					fase_anim) * (1.0 - smoothstep(0.64, 0.76,
					fase_anim))
				var gole: float = sin(_anim_t * 7.6) * contato_b
				if pose.has("pulso_d"):
					pose["pulso_d"] = (pose["pulso_d"] as Vector3) \
						+ Vector3(0.075 * gole, 0.0, 0.0) * pw
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(-0.055 * gole, 0.0, 0.0) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(-0.03 * gole, 0.0, 0.0) * pw
			"mexer_celular", "digitar":
				var levanta_olhar: float = pow(maxf(0.0,
					sin(_anim_t * 0.41 + 0.5)), 8.0)
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(-0.32 * levanta_olhar,
							0.18 * levanta_olhar, 0.0) * pw
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(-0.045 * levanta_olhar, 0.0,
							0.012 * sin(_anim_t * 0.23)) * pw
				raiz_pos.x += 0.012 * sin(_anim_t * 0.23) * pw
				# Olhar desce pela tela enquanto lê e volta ao
				# topo quando o polegar rola (ver scroll nos dedos).
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.07 * _scroll_leitura - 0.02,
							0.0, 0.0) * pw
			"abracar":
				var contato: float = smoothstep(0.45, 0.60, fase_anim)
				var tapinha: float = pow(maxf(0.0,
					sin(_anim_t * 4.2)), 3.0) * contato
				if pose.has("cotovelo_d"):
					pose["cotovelo_d"] = (pose["cotovelo_d"]
						as Vector3) + Vector3(-0.17 * tapinha,
							0.0, 0.0) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(0.0, 0.0, 0.05 * tapinha) * pw
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(0.018 * sin(_anim_t * 1.4)
							* contato, 0.0, 0.0) * pw
				# Compressão: apertos em ciclo — o peito cede
				# (escala), os ombros fecham e o corpo aproxima
				# junto, depois alivia. Abraço com peso, não pose.
				var aperto: float = contato * pow(0.5 + 0.5
					* sin(_anim_t * 2.6 - 1.2), 2.0)
				_compressao_peito = 0.038 * aperto * pw
				if pose.has("ombro_e"):
					pose["ombro_e"] = (pose["ombro_e"] as Vector3) \
						+ Vector3(0.0, 0.0, 0.055 * aperto) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(0.0, 0.0, -0.055 * aperto) * pw
				if pose.has("cotovelo_e"):
					pose["cotovelo_e"] = (pose["cotovelo_e"]
						as Vector3) + Vector3(-0.08 * aperto, 0.0,
						0.0) * pw
				if pose.has("cotovelo_d"):
					pose["cotovelo_d"] = (pose["cotovelo_d"]
						as Vector3) + Vector3(-0.08 * aperto, 0.0,
						0.0) * pw
				raiz_pos.z += 0.018 * aperto * pw
			"sentar_sofa", "deitar_cama":
				# Olha pra onde vai sentar/deitar no meio do gesto.
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.16 * sin(PI * fase_anim),
							0.0, 0.0) * pw
			"sentar_mesa":
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.16 * sin(PI * fase_anim),
							0.0, 0.0) * pw
				# Puxa/acomoda a cadeira: a mão direita procura o
				# encosto atrás e puxa antes de sentar; no fim o
				# corpo desliza pra perto da mesa.
				var puxa: float = smoothstep(0.02, 0.14, fase_anim) \
					* (1.0 - smoothstep(0.26, 0.40, fase_anim))
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(0.38 * puxa, 0.0, 0.10 * puxa) * pw
				if pose.has("cotovelo_d"):
					pose["cotovelo_d"] = (pose["cotovelo_d"]
						as Vector3) + Vector3(0.25 * puxa, 0.0,
						0.0) * pw
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(0.0, -0.14 * puxa, 0.0) * pw
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.0, 0.18 * puxa, 0.0) * pw
				var acomoda: float = smoothstep(0.68, 0.92, fase_anim)
				raiz_pos.z += 0.055 * acomoda * pw
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(0.07 * acomoda, 0.0, 0.0) * pw
				if pose.has("ombro_e"):
					pose["ombro_e"] = (pose["ombro_e"] as Vector3) \
						+ Vector3(-0.12 * acomoda, 0.0, 0.0) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(-0.12 * acomoda, 0.0, 0.0) * pw
			"levantar_mesa", "levantar_cama":
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(-0.10 * sin(PI * fase_anim),
							0.0, 0.0) * pw
			"levantar_sofa":
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(-0.10 * sin(PI * fase_anim),
							0.0, 0.0) * pw
				# Passo de ajuste ao ficar em pé: um pé avança pra
				# achar o equilíbrio e o corpo cede um tico antes
				# de assentar — ninguém nasce plantado simétrico.
				var ajuste: float = smoothstep(0.74, 0.86, fase_anim) \
					* (1.0 - smoothstep(0.94, 1.0, fase_anim))
				if pose.has("quadril_e"):
					pose["quadril_e"] = (pose["quadril_e"]
						as Vector3) + Vector3(-0.34 * ajuste, 0.0,
						0.0) * pw
				if pose.has("joelho_e"):
					pose["joelho_e"] = (pose["joelho_e"] as Vector3) \
						+ Vector3(0.30 * ajuste, 0.0, 0.0) * pw
				if pose.has("tornozelo_e"):
					pose["tornozelo_e"] = (pose["tornozelo_e"]
						as Vector3) + Vector3(0.18 * ajuste, 0.0,
						0.0) * pw
				if pose.has("quadril_d"):
					pose["quadril_d"] = (pose["quadril_d"]
						as Vector3) + Vector3(0.10 * ajuste, 0.0,
						0.0) * pw
				if pose.has("ombro_e"):
					pose["ombro_e"] = (pose["ombro_e"] as Vector3) \
						+ Vector3(-0.15 * ajuste, 0.0, 0.0) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(0.10 * ajuste, 0.0, 0.0) * pw
				raiz_pos.z += 0.03 * ajuste * pw
				raiz_pos.y -= 0.015 * ajuste * pw
			"abrir_porta":
				# Porta com peso: tensão no tronco/braço enquanto
				# a maçaneta resiste e, quando ela cede, o corpo
				# recua um passo pra não tomar a folha no peito.
				var tensao_p: float = smoothstep(0.30, 0.46,
					fase_anim) * (1.0 - smoothstep(0.50, 0.62,
					fase_anim))
				if pose.has("tronco"):
					pose["tronco"] = (pose["tronco"] as Vector3) \
						+ Vector3(0.11 * tensao_p, 0.0, 0.0) * pw
				if pose.has("ombro_d"):
					pose["ombro_d"] = (pose["ombro_d"] as Vector3) \
						+ Vector3(-0.08 * tensao_p, 0.0,
							0.012 * sin(_anim_t * 31.0)
							* tensao_p) * pw
				if pose.has("cotovelo_d"):
					pose["cotovelo_d"] = (pose["cotovelo_d"]
						as Vector3) + Vector3(-0.10 * tensao_p,
						0.0, 0.0) * pw
				var cede_p: float = smoothstep(0.50, 0.60, fase_anim) \
					* (1.0 - smoothstep(0.68, 0.82, fase_anim))
				raiz_pos.z -= 0.075 * cede_p * pw
				raiz_pos.x += 0.02 * cede_p * pw
				if pose.has("cabeca"):
					pose["cabeca"] = (pose["cabeca"] as Vector3) \
						+ Vector3(0.0, 0.15 * cede_p, 0.0) * pw
				if pose.has("quadril_e"):
					pose["quadril_e"] = (pose["quadril_e"]
						as Vector3) + Vector3(0.15 * cede_p, 0.0,
						0.0) * pw
				if pose.has("joelho_e"):
					pose["joelho_e"] = (pose["joelho_e"] as Vector3) \
						+ Vector3(0.18 * cede_p, 0.0, 0.0) * pw

	# ===== Frente 200: camada de peso/tempo sobre a pose montada =====
	# Interacao da casa (explorar) + antecipacao/follow-through/
	# contato que faltavam: o corpo prepara, cede e assenta em
	# camadas, nao chega na pose de uma vez.
	_pouso_t += delta
	# 9) Antecipacao do arranque: recua e abaixa um tico ANTES do
	# primeiro passo (peso prepara), some quando a marcha engrena.
	var arranque_alvo: float = clampf((vel_alvo - v) * 1.6, 0.0, 1.0) \
		* (1.0 - _marcha_k) * (1.0 - _p_sentado) * (1.0 - _caido)
	_arranque = lerpf(_arranque, arranque_alvo,
		1.0 - exp(-delta * (14.0 if arranque_alvo > _arranque else 5.0)))
	if _arranque > 0.01:
		_somar_pose(pose, "tronco", Vector3(-0.055, 0, 0) * _arranque)
		_somar_pose(pose, "bacia", Vector3(0.04, 0, 0) * _arranque)
		_somar_pose(pose, "joelho_e", Vector3(0.14, 0, 0) * _arranque)
		_somar_pose(pose, "joelho_d", Vector3(0.10, 0, 0) * _arranque)
		raiz_pos.y -= 0.020 * _arranque
		raiz_pos.z -= 0.018 * _arranque
	# 10) Follow-through da parada: tronco/cabeca/braco passam do
	# ponto e voltam em mola subamortecida ao frear de verdade.
	if _v_ant200 > 0.9 and v < _v_ant200 - 0.55 and _p_sentado < 0.3:
		_parada_vel += clampf(_v_ant200 - v, 0.0, 2.2) * 0.55
	_v_ant200 = v
	_parada_vel += (-_parada_pos * 42.0 - _parada_vel * 6.2) * delta
	_parada_pos = clampf(_parada_pos + _parada_vel * delta, -0.22, 0.22)
	if absf(_parada_pos) > 0.002:
		_somar_pose(pose, "tronco", Vector3(_parada_pos * 0.55, 0, 0))
		_somar_pose(pose, "cabeca", Vector3(-_parada_pos * 0.38, 0, 0))
		_somar_pose(pose, "ombro_e", Vector3(_parada_pos * 0.7, 0, 0))
		_somar_pose(pose, "ombro_d", Vector3(_parada_pos * 0.7, 0, 0))
		raiz_pos.z += _parada_pos * 0.045
	# 11) Pouso em camadas: joelho absorve primeiro, quadril,
	# tronco e cabeca chegam atrasados (cadeia, nao bloco).
	if _pouso_t < 0.85:
		var pf: float = _pouso_forca
		var p_joelho: float = exp(-pow((_pouso_t - 0.10) / 0.11, 2.0)) * pf
		var p_quadril: float = exp(-pow((_pouso_t - 0.18) / 0.13, 2.0)) * pf
		var p_tronco: float = exp(-pow((_pouso_t - 0.27) / 0.15, 2.0)) * pf
		var p_cabeca: float = exp(-pow((_pouso_t - 0.36) / 0.16, 2.0)) * pf
		_somar_pose(pose, "joelho_e", Vector3(0.42 * p_joelho, 0, 0))
		_somar_pose(pose, "joelho_d", Vector3(0.36 * p_joelho, 0, 0))
		_somar_pose(pose, "quadril_e", Vector3(-0.30 * p_quadril, 0, -0.03 * p_quadril))
		_somar_pose(pose, "quadril_d", Vector3(-0.26 * p_quadril, 0, 0.03 * p_quadril))
		_somar_pose(pose, "tornozelo_e", Vector3(-0.22 * p_joelho, 0, 0))
		_somar_pose(pose, "tornozelo_d", Vector3(-0.20 * p_joelho, 0, 0))
		_somar_pose(pose, "tronco", Vector3(0.20 * p_tronco, 0, 0))
		_somar_pose(pose, "cabeca", Vector3(-0.13 * p_cabeca, 0, 0))
		_somar_pose(pose, "ombro_e", Vector3(-0.30 * p_tronco, 0, -0.22 * p_tronco))
		_somar_pose(pose, "ombro_d", Vector3(-0.30 * p_tronco, 0, 0.22 * p_tronco))
		raiz_pos.y -= 0.055 * p_quadril
	# 12) Queda no ar: pernas buscam o chao (uma a frente), bracos
	# abrem p/ equilibrar, tronco inclina e o olhar desce.
	var queda_k: float = clampf(-queda_visual / 5.0, 0.0, 1.0) \
		* (1.0 - _caido) * (0.0 if escalando else 1.0)
	if queda_k > 0.02:
		_somar_pose(pose, "quadril_e", Vector3(-0.38, 0, -0.10) * queda_k)
		_somar_pose(pose, "quadril_d", Vector3(0.16, 0, 0.12) * queda_k)
		_somar_pose(pose, "joelho_e", Vector3(0.34, 0, 0) * queda_k)
		_somar_pose(pose, "joelho_d", Vector3(0.52, 0, 0) * queda_k)
		_somar_pose(pose, "tornozelo_e", Vector3(0.30, 0, 0) * queda_k)
		_somar_pose(pose, "tornozelo_d", Vector3(0.42, 0, 0) * queda_k)
		_somar_pose(pose, "ombro_e", Vector3(-0.55, 0, -0.85) * queda_k)
		_somar_pose(pose, "ombro_d", Vector3(-0.35, 0, 0.95) * queda_k)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.35, 0, 0) * queda_k)
		_somar_pose(pose, "cotovelo_d", Vector3(-0.55, 0, 0) * queda_k)
		_somar_pose(pose, "tronco", Vector3(0.16, 0, 0.05) * queda_k)
		_somar_pose(pose, "cabeca", Vector3(0.30, 0, 0) * queda_k)
	# 13) Degrau com contrapeso: braco oposto a perna que lidera
	# abre, o outro procura apoio e a cabeca olha o degrau.
	if deg_k > 0.01:
		var lado_deg: float = 1.0 if _degrau_lado == 1 else -1.0
		_somar_pose(pose, "ombro_e", Vector3(-0.20 * lado_deg, 0, -0.30) * deg_k)
		_somar_pose(pose, "ombro_d", Vector3(0.20 * lado_deg, 0, 0.30) * deg_k)
		_somar_pose(pose, "cabeca", Vector3(0.20, -0.10 * lado_deg, 0) * deg_k)
		_somar_pose(pose, "tronco", Vector3(0.0, 0.09 * lado_deg, -0.05 * lado_deg) * deg_k)
	# 14) Virada andando: cabeca lidera p/ onde vai, quadril atrasa
	# (mola de lag da curva) — corpo nao gira como peca unica.
	_curva_lag = lerpf(_curva_lag, _curva_suave, 1.0 - exp(-delta * 3.2))
	var lag_curva: float = clampf((_curva_suave - _curva_lag) * 0.16,
		-0.20, 0.20) * movimento
	if absf(lag_curva) > 0.002:
		_somar_pose(pose, "cabeca", Vector3(0, lag_curva * 1.6, 0))
		_somar_pose(pose, "tronco", Vector3(0, lag_curva * 0.7, 0))
		_somar_pose(pose, "bacia", Vector3(0, -lag_curva * 0.9, 0))
	# 15+16) Marcha fina: rotacao interna do quadril no apoio e
	# pronacao do pe (tornozelo rola pra dentro ao carregar).
	if movimento > 0.03:
		for i200: int in 2:
			var phi200: float = _fase + PI * float(i200)
			var apoio200: float = _pulso_fase(phi200, 2.6, 1.15)
			var lado200: float = -1.0 if i200 == 0 else 1.0
			var suf200: String = "_e" if i200 == 0 else "_d"
			_somar_pose(pose, "quadril" + suf200,
				Vector3(0, -lado200 * 0.115 * apoio200 * movimento, 0))
			_somar_pose(pose, "tornozelo" + suf200,
				Vector3(0, 0, lado200 * 0.085 * apoio200 * movimento))
			# 18) Pronacao do antebraco acompanhando o balanco.
			_somar_pose(pose, "cotovelo" + suf200,
				Vector3(0, lado200 * 0.16 * sin(phi200 - 0.9) * movimento, 0))
	# 19) Clavicula viva: ombro sobe/fecha ao inspirar, assimetrico
	# por individuo, e cede um tico a cada apoio da marcha.
	var clav200: float = (0.030 * respirar + 0.018 * _suspiro) \
		* (1.0 - 0.5 * movimento)
	_somar_pose(pose, "ombro_e", Vector3(0, 0,
		-clav200 * (1.0 + _ind_ombro_assim) - 0.020 * balanco * movimento))
	_somar_pose(pose, "ombro_d", Vector3(0, 0,
		clav200 * (1.0 - _ind_ombro_assim) + 0.020 * balanco * movimento))
	# 20) Cabeca estabiliza o olhar contra o bob (contra-pitch na
	# frequencia da passada) e 21) olha o chao/destino conforme
	# velocidade, terreno e curva.
	if movimento > 0.03:
		_somar_pose(pose, "cabeca", Vector3(
			0.045 * sin(2.0 * _fase + 0.9) * movimento * env_marcha
			+ 0.17 * corrida + maxf(inclinacao_terreno.x, 0.0) * 0.35,
			clampf(_curva_suave * 0.10, -0.22, 0.22) * movimento, 0))
	# 7) Explorando a casa: olhar varre pontos (quadros, quintal,
	# papagaio) com pausas de fixacao; tronco segue atrasado.
	if explorando and not morto and _anim_nome == "":
		_explora_t -= delta
		if _explora_t <= 0.0:
			_explora_t = _rng.randf_range(1.1, 2.6)
			_explora_alvo = Vector2(_rng.randf_range(-0.55, 0.55),
				_rng.randf_range(-0.16, 0.34))
		_explora_atual = _explora_atual.lerp(_explora_alvo,
			1.0 - exp(-delta * 4.2))
		var expl_k: float = 1.0 - 0.55 * movimento
		_somar_pose(pose, "cabeca", Vector3(_explora_atual.y,
			_explora_atual.x, _explora_atual.x * 0.14) * expl_k)
		_somar_pose(pose, "tronco", Vector3(_explora_atual.y * 0.22,
			_explora_atual.x * 0.30, 0) * expl_k)
	# 22) Escuta viva (backchannel): quem ouve acena de leve em
	# episodios, sem competir com quem fala.
	if _olhar_ativo and not falando and not morto:
		_escuta_t -= delta
		if _escuta_t <= 0.0:
			_escuta_t = _rng.randf_range(2.2, 5.0)
			_escuta_k = 1.0
	_escuta_k = maxf(_escuta_k - delta * 1.7, 0.0)
	if _escuta_k > 0.01:
		var nod200: float = sin((1.0 - _escuta_k) * PI) * _escuta_k
		_somar_pose(pose, "cabeca", Vector3(0.085 * nod200, 0,
			0.03 * nod200))
		_somar_pose(pose, "tronco", Vector3(0.022 * nod200, 0, 0))
	# 23) Gesto prepara ANTES da fala e beat de cabeca na tonica.
	if falando and not _falando_ant:
		_fala_prepara = 1.0
	_falando_ant = falando
	_fala_prepara = maxf(_fala_prepara - delta * 3.4, 0.0)
	if _fala_prepara > 0.01 and _anim_nome == "":
		var prep200: float = sin(_fala_prepara * PI * 0.5) \
			* (1.0 - _p_carregando)
		_somar_pose(pose, "ombro_d", Vector3(-0.34, 0, 0.10) * prep200)
		_somar_pose(pose, "cotovelo_d", Vector3(-0.42, 0, 0) * prep200)
		_somar_pose(pose, "cabeca", Vector3(-0.045, 0, 0) * prep200)
	if _p_falando > 0.2:
		_somar_pose(pose, "cabeca", Vector3(
			0.030 * _fala_sobr * _p_falando, 0, 0))
		# 24) Respiracao de frase: na pausa inspira de verdade
		# (ombros/peito sobem) antes da proxima frase.
		if _fala_em_pausa:
			_somar_pose(pose, "ombro_e", Vector3(-0.05, 0, -0.045) * _p_falando)
			_somar_pose(pose, "ombro_d", Vector3(-0.05, 0, 0.045) * _p_falando)
			_somar_pose(pose, "tronco", Vector3(-0.028, 0, 0) * _p_falando)
			raiz_pos.y += 0.006 * _p_falando
	# 25) Micro-passo idle: de vez em quando reposiciona um pe
	# curtinho ao trocar o apoio (nao so inclina a bacia).
	if idle_k > 0.5 and _p_sentado < 0.3 and _anim_nome == "":
		_micro_passo_t -= delta
		if _micro_passo_t <= 0.0:
			_micro_passo_t = _rng.randf_range(7.0, 15.0)
			_micro_passo_k = 1.0
	_micro_passo_k = maxf(_micro_passo_k - delta * 1.25, 0.0)
	if _micro_passo_k > 0.01:
		var mp200: float = sin((1.0 - _micro_passo_k) * PI)
		_somar_pose(pose, "quadril_e", Vector3(-0.30, 0.06, -0.05) * mp200)
		_somar_pose(pose, "joelho_e", Vector3(0.38, 0, 0) * mp200)
		_somar_pose(pose, "tornozelo_e", Vector3(0.24, 0, 0) * mp200)
		_somar_pose(pose, "bacia", Vector3(0, 0, 0.045) * mp200)
		raiz_pos.y += 0.008 * mp200
	var pw200: float = _anim_peso * _cross_t * _cross_t \
		* (3.0 - 2.0 * _cross_t)
	# 26) Sentado vivo: cruza/descruza tornozelos em episodios e
	# recosta/varia o tronco; deitar/levantar varre pernas juntas.
	if _p_sentado > 0.5 and _anim_nome == "":
		_cruza_t -= delta
		if _cruza_t <= 0.0:
			_cruza_t = _rng.randf_range(6.0, 13.0)
			_cruza_k = 1.0 - _cruza_k
	var cruza_suave: float = _cruza_k * _p_sentado
	if cruza_suave > 0.01:
		_somar_pose(pose, "quadril_e", Vector3(0.05, 0.16, 0.10) * cruza_suave)
		_somar_pose(pose, "quadril_d", Vector3(-0.03, -0.10, -0.04) * cruza_suave)
		_somar_pose(pose, "tornozelo_e", Vector3(0.10, 0, 0.22) * cruza_suave)
		_somar_pose(pose, "tronco", Vector3(-0.045, 0.03, 0.02) * cruza_suave)
	if _anim_nome in ["deitar_cama", "levantar_cama", "sentar_sofa",
			"levantar_sofa_abertura"] and _anim_peso > 0.01:
		var fase200: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var varre200: float = sin(PI * fase200) * pw200
		_somar_pose(pose, "quadril_e", Vector3(0, 0.10, 0.05) * varre200)
		_somar_pose(pose, "quadril_d", Vector3(0, 0.10, -0.05) * varre200)
		_somar_pose(pose, "bacia", Vector3(0, 0.07, 0.03) * varre200)
		# Expira no esforco de sentar/levantar (tronco cede).
		_somar_pose(pose, "tronco", Vector3(0.035 * varre200, 0, 0))
	# 28) Comer: cabeca encontra o garfo no meio do caminho e o
	# cotovelo de apoio varia (nao e so o braco que sobe).
	if _anim_nome == "comer" and _anim_peso > 0.01:
		var fc200: float = fmod(_anim_t / maxf(_anim_dur, 0.01), 1.0)
		var garfo200: float = smoothstep(0.26, 0.40, fc200) \
			* (1.0 - smoothstep(0.48, 0.60, fc200)) * pw200
		_somar_pose(pose, "cabeca", Vector3(0.13, -0.05, 0.03) * garfo200)
		_somar_pose(pose, "tronco", Vector3(0.045, 0, 0) * garfo200)
		_somar_pose(pose, "ombro_e",
			Vector3(0.03 * sin(_anim_t * 0.7), 0, -0.04) * pw200)
	# 29) Beber: mao livre apoia (mesa/coxa) e a cabeca volta do
	# gole com overshoot curto.
	if _anim_nome == "beber" and _anim_peso > 0.01:
		var fb200: float = fmod(_anim_t / maxf(_anim_dur, 0.01), 1.0)
		var volta200: float = exp(-pow((fb200 - 0.80) / 0.07, 2.0)) \
			* pw200
		_somar_pose(pose, "ombro_e", Vector3(-0.30, 0, -0.16) * pw200)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.55, 0.15, 0) * pw200)
		_somar_pose(pose, "cabeca", Vector3(0.09 * volta200, 0, 0))
	# 30) Celular: alterna uma/duas maos em episodios e corrige a
	# postura do pescoco de vez em quando (levanta e assenta).
	if _anim_nome in ["mexer_celular", "digitar"] and _anim_peso > 0.01:
		_cel_t -= delta
		if _cel_t <= 0.0:
			_cel_t = _rng.randf_range(5.0, 10.0)
			_cel_duas = 1.0 - _cel_duas
		var duas200: float = _cel_duas * pw200
		_somar_pose(pose, "ombro_e", Vector3(-0.34, 0, 0.10) * duas200)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.55, 0.20, 0) * duas200)
		var corrige200: float = pow(maxf(0.0,
			sin(_anim_t * 0.33 + 2.0)), 10.0) * pw200
		_somar_pose(pose, "cabeca", Vector3(-0.20, 0.06, 0) * corrige200)
		_somar_pose(pose, "tronco", Vector3(-0.05, 0, 0) * corrige200)
	# Abraco com balanco conjunto: sway lateral lento e cabeca
	# encostada de lado, respirando junto.
	if _anim_nome == "abracar" and _anim_peso > 0.01:
		var sway200: float = sin(_anim_t * 1.15 + _fase_ind) * pw200
		_somar_pose(pose, "tronco", Vector3(0, 0, 0.045 * sway200))
		_somar_pose(pose, "bacia", Vector3(0, 0, 0.030 * sway200))
		_somar_pose(pose, "cabeca", Vector3(0.05, 0.16, 0.14) * pw200)
		raiz_pos.x += 0.016 * sway200

	# Onda 500: peso/tempo sobre a pose montada (276-315).
	raiz_pos = _camada_500(delta, pose, raiz_pos, v, movimento,
		corrida, idle_k, respirar, balanco, env_marcha, pw200,
		amp_conversa, escalando, gesto_dir_ativo)

	# Aplica nos ossos.
	for nome: String in pose.keys():
		if _ossos.has(nome):
			_esqueleto.set_bone_pose_rotation(int(_ossos[nome]),
				Quaternion.from_euler(pose[nome] as Vector3))
	# Respiração no peito: no repouso expande mais na largura
	# (abdominal); no esforço vira torácica — frente sobe mais,
	# sincronizada com os ombros. O aperto do abraço comprime.
	if _ossos.has("tronco"):
		var esforco_esc: float = clampf(corrida + 0.7 * _ofego,
			0.0, 1.0)
		var esc_x: float = 1.0 + (0.019 - 0.008 * esforco_esc) \
			* respirar + _p_falando * 0.006 \
			* sin(_tempo * 2.2 + _fase_ind) - _compressao_peito
		var esc_z: float = 1.0 + (0.013 + 0.016 * esforco_esc) \
			* respirar - _compressao_peito * 0.7
		_esqueleto.set_bone_pose_scale(int(_ossos["tronco"]),
			Vector3(esc_x, 1.0, esc_z))
	# Dedos: relaxados em cascata (ver _fechar_dedos), fecham
	# carregando/escalando/celular; cansado abre mais a mão.
	var fechar: float = 0.085 + 0.04 * sin(_tempo * 0.9 + _fase_ind) \
		- 0.03 * _p_cansaco
	var fechar_e: float = fechar
	var fechar_d: float = fechar
	fechar = maxf(fechar, _p_carregando * 0.85)
	fechar_e = maxf(fechar_e, _p_carregando * 0.85)
	fechar_d = maxf(fechar_d, _p_carregando * 0.85)
	# Interações com objetos têm preensão própria: a mão abre antes
	# do contato e fecha durante o levantamento, em vez de manter
	# a mesma garra durante toda a animação.
	if _anim_nome == "pegar_prato":
		var fase_pega: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var contato_pega: float = smoothstep(0.24, 0.48, fase_pega) \
			* (1.0 - smoothstep(0.72, 0.94, fase_pega))
		fechar_d = lerpf(fechar_d, 0.62, contato_pega * _anim_peso)
		fechar_e = lerpf(fechar_e, 0.30, contato_pega * _anim_peso)
	elif _anim_nome == "servir_mesa":
		var fase_servir: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var apoio_prato: float = smoothstep(0.12, 0.38, fase_servir) \
			* (1.0 - smoothstep(0.72, 0.96, fase_servir))
		fechar_e = lerpf(fechar_e, 0.20, apoio_prato * _anim_peso)
		fechar_d = lerpf(fechar_d, 0.23, apoio_prato * _anim_peso)
	if escalando:
		fechar = maxf(fechar, 0.9)
		fechar_e = maxf(fechar_e, 0.9)
		fechar_d = maxf(fechar_d, 0.9)
	if _gesto_dir_tipo == "celular" and _gesto_dir_t < _gesto_dir_dur:
		fechar = maxf(fechar, 0.65)
	if _anim_nome in ["mexer_celular", "digitar"]:
		fechar = maxf(fechar, 0.65 * _anim_peso)
	if _anim_nome in ["recarregar", "trocar_equipamento"]:
		fechar = maxf(fechar, 0.75 * _anim_peso)
	if _anim_nome == "inspecionar_objeto":
		# Mao abre antes do contato, fecha segurando/girando e
		# abre de novo ao devolver (dedos acompanham o objeto).
		var fase_insp: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var segura_insp: float = smoothstep(0.24, 0.34, fase_insp) \
			* (1.0 - smoothstep(0.84, 0.92, fase_insp))
		fechar_d = lerpf(fechar_d, lerpf(0.08, 0.62, segura_insp), _anim_peso)
		fechar_e = lerpf(fechar_e, 0.22, _anim_peso)
	elif _anim_nome in ["pegar_objeto", "examinar_objeto"]:
		var fase_objeto: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var contato_objeto: float = smoothstep(0.16, 0.42, fase_objeto) \
			* (1.0 - smoothstep(0.82, 0.98, fase_objeto))
		fechar_d = lerpf(fechar_d, 0.68, contato_objeto * _anim_peso)
	fechar = maxf(fechar, _cont_peso * 0.55)
	fechar *= 1.0 - 0.85 * _caido
	fechar_d = maxf(fechar_d, fechar)
	fechar_e = maxf(fechar_e, fechar)
	# Dedos por contexto (Frente CA): mão aberta espalmada no
	# abraço/apoio, garfo e copo com preensão própria, palma
	# aberta gesticulando na conversa. Antes tudo era a mesma
	# garra relaxada, inclusive abraçando de punho fechado.
	if _anim_nome != "" and _anim_peso > 0.01:
		var pw_f: float = _anim_peso
		match _anim_nome:
			"comer":
				fechar_d = lerpf(fechar_d, 0.52, pw_f)
				fechar_e = lerpf(fechar_e, 0.18, pw_f)
			"beber":
				fechar_d = lerpf(fechar_d, 0.62, pw_f)
				fechar_e = lerpf(fechar_e, 0.15, pw_f)
			"abracar", "tapinha_ombro", "beijar_cabeca":
				fechar_d = lerpf(fechar_d, 0.14, pw_f)
				fechar_e = lerpf(fechar_e, 0.14, pw_f)
			"sentar_sofa", "levantar_sofa", "sentar_mesa", "levantar_mesa", "deitar_cama", "levantar_cama":
				fechar_d = lerpf(fechar_d, 0.10, pw_f)
				fechar_e = lerpf(fechar_e, 0.10, pw_f)
			"mexer_celular", "digitar":
				fechar_d = lerpf(fechar_d, 0.55, pw_f)
				fechar_e = lerpf(fechar_e, 0.55, pw_f)
			"examinar_quadro":
				fechar_d = lerpf(fechar_d, 0.16, pw_f)
				fechar_e = lerpf(fechar_e, 0.20, pw_f)
			"pegar_violao", "tocar_violao":
				fechar_d = lerpf(fechar_d, 0.34, pw_f)
				fechar_e = lerpf(fechar_e, 0.58, pw_f)
			"pegar_xicara", "subir_escada_xicara", "beber_cafe_paisagem":
				fechar_d = lerpf(fechar_d, 0.52, pw_f)
				fechar_e = lerpf(fechar_e, 0.20, pw_f)
			"janela_apoiar":
				fechar_d = lerpf(fechar_d, 0.14, pw_f)
				fechar_e = lerpf(fechar_e, 0.14, pw_f)
			"papagaio_mao":
				fechar_d = lerpf(fechar_d, 0.42, pw_f)
				fechar_e = lerpf(fechar_e, 0.18, pw_f)
			"mexer_panela", "lavar_louca", "varrer_chao", "regar_planta":
				fechar_d = lerpf(fechar_d, 0.48, pw_f)
				fechar_e = lerpf(fechar_e, 0.34, pw_f)
			"ler_livro":
				fechar_d = lerpf(fechar_d, 0.34, pw_f)
				fechar_e = lerpf(fechar_e, 0.34, pw_f)
			"acenar_rua":
				fechar_d = lerpf(fechar_d, 0.08, pw_f)
				fechar_e = lerpf(fechar_e, 0.16, pw_f)
			"passear_cachorro":
				fechar_d = lerpf(fechar_d, 0.66, pw_f)
				fechar_e = lerpf(fechar_e, 0.16, pw_f)
			"dobrar_roupa":
				fechar_d = lerpf(fechar_d, 0.18, pw_f)
				fechar_e = lerpf(fechar_e, 0.18, pw_f)
	if amp_conversa > 0.001:
		fechar_d = lerpf(fechar_d, 0.20, amp_conversa * 0.7)
		fechar_e = lerpf(fechar_e, 0.20, amp_conversa * 0.7)
	_fechar_dedos(maxf(fechar_d, _fechar_porte_d),
		maxf(fechar_e, _fechar_porte_e))
	# Ao usar o celular, a mão direita não fica congelada em punho:
	# indicador e polegar fazem toques curtos, com pausa irregular.
	var usando_celular: bool = _anim_nome in ["mexer_celular", "digitar"] \
		or (_gesto_dir_tipo == "celular" and _gesto_dir_t < _gesto_dir_dur)
	if usando_celular and _fechar_porte_d < 0.1:
		_animar_toques_dedos(1, 0.72)
	_dedos_200(delta)
	_dedos_500(delta)
	# Mochila em mola própria (secundário): atrasa na aceleração/
	# parada/curva/impacto e quica com a passada, assentando com
	# amortecimento. Presa ao tronco, mas não soldada nele.
	if is_instance_valid(_mochila):
		var alvo_rot := Vector2(
			clampf(-_acel_local.y * 0.032, -0.15, 0.15)
				+ _impacto_pos.x * 0.25,
			clampf(_acel_local.x * 0.03, -0.14, 0.14)
				+ clampf(_curva_suave * v * 0.03, -0.16, 0.16)
				+ _impacto_pos.y * 0.25)
		var passos_m: int = 2 if delta > 1.0 / 30.0 else 1
		var sub_m: float = delta / float(passos_m)
		for i_m: int in passos_m:
			_mochila_rot_vel += ((alvo_rot - _mochila_rot) * 55.0
				- _mochila_rot_vel * 7.5) * sub_m
			_mochila_rot += _mochila_rot_vel * sub_m
			var alvo_bounce: float = -bob * 0.55
			_mochila_bounce_vel += ((alvo_bounce - _mochila_bounce) * 80.0
				- _mochila_bounce_vel * 8.0) * sub_m
			_mochila_bounce += _mochila_bounce_vel * sub_m
		_mochila_rot = _mochila_rot.clamp(Vector2(-0.30, -0.28),
			Vector2(0.30, 0.28))
		_mochila.rotation = Vector3(_mochila_rot.x, 0.0, _mochila_rot.y)
		# Gira em torno do topo (alças): ao inclinar, afasta um tico
		# das costas em vez de enterrar a parte de baixo no tronco.
		_mochila.position = _mochila_base + Vector3(
			-_mochila_rot.y * 0.10,
			clampf(_mochila_bounce, -0.035, 0.035)
				- absf(_mochila_rot.x) * 0.02,
			-absf(_mochila_rot.x) * 0.06)
	if is_instance_valid(_raiz):
		_raiz.position = raiz_pos


func _somar_pose(pose: Dictionary, nome: String, delta_pose: Vector3) -> void:
	if pose.has(nome):
		pose[nome] = (pose[nome] as Vector3) + delta_pose


## Pecas faciais Frente 200: bochecha do sorriso (Duchenne com a
## palpebra inferior), sulco do nariz ao franzir, pupila que dilata
## no medo e pomo de adao que sobe ao engolir.
func _aplicar_pecas_200(delta: float) -> void:
	if _pecas_200.is_empty():
		return
	var sorriso: float = clampf(float(_expr_pesos.get("alegria", 0.0))
		+ _p_rindo * 0.8, 0.0, 1.0)
	var franze: float = clampf(float(_expr_pesos.get("raiva", 0.0)) * 0.8
		+ float(_expr_pesos.get("sofrimento", 0.0)) * 0.6
		+ _dor_pulso * 0.5, 0.0, 1.0)
	var dilata: float = clampf(float(_expr_pesos.get("medo", 0.0)) * 0.45
		+ float(_expr_pesos.get("surpresa", 0.0)) * 0.35
		+ _cont_peso * 0.25, 0.0, 0.6)
	# Engolir: pausa da fala, fim do gole/garfada e episodio idle.
	var engole_alvo: float = 0.0
	if _anim_nome in ["beber", "comer"]:
		var fa: float = fmod(_anim_t / maxf(_anim_dur, 0.01), 1.0)
		engole_alvo = exp(-pow((fa - 0.90) / 0.05, 2.0))
	elif _p_falando > 0.4 and _fala_em_pausa:
		engole_alvo = 0.7
	_engole_k = lerpf(_engole_k, engole_alvo, 1.0 - exp(-delta * 9.0))
	for nome_p: String in _pecas_200.keys():
		var ent: Array = _pecas_200[nome_p] as Array
		var no_p: Node3D = ent[0] as Node3D
		if not is_instance_valid(no_p):
			continue
		var pos_b: Vector3 = ent[1] as Vector3
		var esc_b: Vector3 = ent[2] as Vector3
		match nome_p:
			"BochechaE", "BochechaD":
				no_p.position = pos_b + Vector3(0.0,
					sorriso * 0.0038 + _p_falando * _fala_abertura * 0.0012,
					sorriso * 0.0018)
				no_p.scale = esc_b * (1.0 + sorriso * 0.22)
			"PalpebraInferiorE", "PalpebraInferiorD":
				# Duchenne: sobe no sorriso e encontra a superior
				# no piscar (fechamento vem do _piscar_k via escala).
				no_p.position = pos_b + Vector3(0.0,
					sorriso * 0.0026 + _p_rindo * 0.0018, 0.0)
			"SulcoNariz":
				no_p.scale = Vector3(esc_b.x * (1.0 + franze * 0.5),
					esc_b.y * (1.0 + franze * 0.9), esc_b.z)
				no_p.position = pos_b + Vector3(0.0, franze * 0.0016, 0.0)
			"PupilaE", "PupilaD":
				no_p.scale = esc_b * (1.0 + dilata)
			"PomoAdao":
				no_p.position = pos_b + Vector3(0.0,
					_engole_k * 0.0075, _engole_k * 0.0018)


## Onda 500 (276-315, 335): camada de peso/tempo sobre a pose
## montada (depois da Frente 200, antes de aplicar nos ossos).
## Cada bloco e um item numerado em docs/atualizacoes-500-animacao.md.
func _camada_500(delta: float, pose: Dictionary, raiz_pos: Vector3,
		v: float, movimento: float, corrida: float, idle_k: float,
		respirar: float, balanco: float, env_marcha: float,
		pw200: float, amp_conversa: float, escalando: bool,
		gesto_dir_ativo: bool) -> Vector3:
	var livre: float = (1.0 - _caido) * (0.0 if escalando else 1.0)
	var fase_anim: float = 0.0
	if _anim_nome != "":
		fase_anim = fmod(_anim_t / maxf(_anim_dur, 0.01), 1.0) \
			if _anim_loop else clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
	# 276) Base da passada: correndo os pes pousam quase na linha
	# do centro (base estreita); devagar/cansado a base alarga
	# p/ nao tombar. Quadril z abre/fecha na medida.
	if movimento > 0.03 and _p_sentado < 0.3:
		var base500: float = (0.055 * (1.0 - corrida)
			+ 0.045 * _p_cansaco + 0.030 * _p_mancando) * movimento
		_somar_pose(pose, "quadril_e", Vector3(0, 0, -base500))
		_somar_pose(pose, "quadril_d", Vector3(0, 0, base500))
		# 277) Clearance da ponta no balanco: o pe que passa levanta
		# a ponta (dorsiflexao) e o joelho dobra um tico mais;
		# cansado arrasta mais baixo (tropeco quase).
		# 278) Calcanhar inverte no contato e everte ao carregar,
		# voltando a inverter no desprendimento (tornozelo z).
		# 279) Rotacao tibial: a canela gira p/ dentro no apoio e
		# p/ fora no balanco (joelho y acompanha o pe).
		for i500: int in 2:
			var phi500: float = _fase + PI * float(i500)
			var lado500: float = -1.0 if i500 == 0 else 1.0
			var suf500: String = "_e" if i500 == 0 else "_d"
			var balanco_pe: float = _pulso_fase(phi500, 4.55, 0.55)
			var clear500: float = balanco_pe * movimento * env_marcha \
				* (1.0 - 0.78 * _p_cansaco)
			_somar_pose(pose, "tornozelo" + suf500,
				Vector3(-0.24 * clear500, 0, 0))
			_somar_pose(pose, "joelho" + suf500,
				Vector3(0.17 * clear500, 0, 0))
			var contato500: float = _pulso_fase(phi500, 1.22, 0.34)
			var carga500: float = _pulso_fase(phi500, 2.85, 0.62)
			var despr500: float = _pulso_fase(phi500, 5.06, 0.34)
			_somar_pose(pose, "tornozelo" + suf500, Vector3(0, 0,
				lado500 * (-0.075 * contato500 + 0.060 * carga500
				- 0.055 * despr500) * movimento))
			_somar_pose(pose, "joelho" + suf500, Vector3(0,
				lado500 * (-0.085 * carga500 + 0.070 * balanco_pe)
				* movimento, 0))
		# 280) Queda pelvica com atraso: a bacia rola depois do
		# apoio (mola lenta), nao colada na fase da perna.
		_bacia_roll_lag = lerpf(_bacia_roll_lag, balanco,
			1.0 - exp(-delta * 6.5))
		_somar_pose(pose, "bacia", Vector3(0, 0,
			-0.028 * _bacia_roll_lag * movimento))
		# 281) Toracica atrasa em relacao a bacia: o yaw do tronco
		# chega depois do yaw pelvico (coluna torce, nao bloco).
		_tronco_yaw_lag = lerpf(_tronco_yaw_lag, balanco,
			1.0 - exp(-delta * 5.0))
		_somar_pose(pose, "tronco", Vector3(0,
			0.045 * (_tronco_yaw_lag - balanco) * movimento, 0))
		# 282) Angulo de carregamento do cotovelo: antebraco abre
		# p/ fora quando o braco vem a frente, fecha atras.
		# 283) Pulso desvia radial/ulnar acompanhando o balanco.
		var bal_braco500: float = _onda_apoio(_fase - 0.32)
		_somar_pose(pose, "cotovelo_e", Vector3(0, 0,
			-0.10 * maxf(bal_braco500, 0.0) * movimento))
		_somar_pose(pose, "cotovelo_d", Vector3(0, 0,
			0.10 * maxf(-bal_braco500, 0.0) * movimento))
		_somar_pose(pose, "pulso_e", Vector3(0,
			0.07 * sin(_fase - 1.4) * movimento,
			-0.09 * sin(_fase - 1.1) * movimento))
		_somar_pose(pose, "pulso_d", Vector3(0,
			-0.07 * sin(_fase - 1.4) * movimento,
			0.09 * sin(_fase - 1.1) * movimento))
		# 284) Cabeca estabiliza o roll contra a bacia com atraso
		# proprio (olhar nivelado, pescoco absorve o resto).
		_cabeca_roll_lag = lerpf(_cabeca_roll_lag, balanco,
			1.0 - exp(-delta * 4.2))
		_somar_pose(pose, "cabeca", Vector3(0, 0,
			0.030 * _cabeca_roll_lag * movimento))
	# 285) Antecipacao lateral: antes do passo p/ lado o peso
	# transfere p/ o lado contrario e o tronco contra-inclina
	# (derivada da velocidade lateral, nao a velocidade em si).
	var lat500: float = _vel_local.x
	var lat_ant500: float = _lat_vel_ant
	var dlat500: float = clampf((lat500 - lat_ant500)
		/ maxf(delta, 0.001), -6.0, 6.0)
	_lat_vel_ant = lat500
	if absf(dlat500) > 0.4 and _p_sentado < 0.3 and livre > 0.5:
		var ant500: float = clampf(dlat500 * 0.05, -0.16, 0.16) \
			* (1.0 - 0.5 * movimento)
		raiz_pos.x -= ant500 * 0.14
		_somar_pose(pose, "tronco", Vector3(0, 0, ant500 * 0.55))
		_somar_pose(pose, "bacia", Vector3(0, 0, -ant500 * 0.35))
	# 286) Follow-through lateral da parada: freou de lado, o
	# corpo passa do ponto e volta em mola (raiz x + roll).
	_parada_lat_cd = maxf(_parada_lat_cd - delta, 0.0)
	if absf(lat_ant500) > 0.55 and absf(velocidade_local.x) < 0.12 \
			and absf(lat500) < absf(lat_ant500) - 0.06 \
			and _parada_lat_cd <= 0.0 and _p_sentado < 0.3:
		_parada_lat_vel += signf(lat_ant500) * 0.55
		_parada_lat_cd = 1.2
	_parada_lat_vel += (-_parada_lat_pos * 46.0
		- _parada_lat_vel * 6.8) * delta
	_parada_lat_pos = clampf(_parada_lat_pos
		+ _parada_lat_vel * delta, -0.20, 0.20)
	if absf(_parada_lat_pos) > 0.002:
		raiz_pos.x += _parada_lat_pos * 0.10
		_somar_pose(pose, "tronco", Vector3(0, 0, _parada_lat_pos * 0.5))
		_somar_pose(pose, "cabeca", Vector3(0, 0, -_parada_lat_pos * 0.35))
	# 287) Recuo sustentado: quanto mais recua, mais a guarda
	# sobe, o tronco recolhe e o calcanhar procura o chao atras.
	var recuando500: float = clampf(-_vel_local.y / 1.2, 0.0, 1.0) \
		* movimento
	_recuo_t500 = clampf(_recuo_t500 + delta
		* (1.0 if recuando500 > 0.25 else -2.2), 0.0, 2.5)
	if _recuo_t500 > 0.05 and livre > 0.5:
		var guarda500: float = clampf(_recuo_t500 / 2.0, 0.0, 1.0) \
			* recuando500
		_somar_pose(pose, "ombro_e", Vector3(-0.30, 0, -0.16) * guarda500)
		_somar_pose(pose, "ombro_d", Vector3(-0.24, 0, 0.20) * guarda500)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.45, 0, 0) * guarda500)
		_somar_pose(pose, "cotovelo_d", Vector3(-0.38, 0, 0) * guarda500)
		_somar_pose(pose, "tronco", Vector3(-0.07, 0, 0) * guarda500)
		_somar_pose(pose, "tornozelo_e", Vector3(0.14, 0, 0) * guarda500)
		_somar_pose(pose, "tornozelo_d", Vector3(0.18, 0, 0) * guarda500)
	# 288) Agachado andando: joelhos abrem p/ fora, o bob achata
	# e os bracos balancam baixos junto ao chao.
	var ag_and500: float = clampf((peso_ag_local() - 0.35) / 0.65,
		0.0, 1.0) * movimento
	if ag_and500 > 0.01:
		_somar_pose(pose, "quadril_e", Vector3(0, -0.14, -0.13) * ag_and500)
		_somar_pose(pose, "quadril_d", Vector3(0, 0.14, 0.13) * ag_and500)
		_somar_pose(pose, "ombro_e", Vector3(
			0.18 * balanco, 0, -0.10) * ag_and500)
		_somar_pose(pose, "ombro_d", Vector3(
			-0.18 * balanco, 0, 0.10) * ag_and500)
		raiz_pos.y += 0.012 * absf(balanco) * ag_and500
	# 289) Carregando: contra-inclinacao a cada apoio (a carga
	# puxa p/ um lado, o tronco compensa p/ outro) e raiz baixa.
	if _p_carregando > 0.02 and movimento > 0.03:
		var carga_yaw500: float = balanco * movimento * _p_carregando
		_somar_pose(pose, "tronco", Vector3(0, -0.075 * carga_yaw500,
			-0.045 * carga_yaw500))
		_somar_pose(pose, "bacia", Vector3(0, -0.05 * carga_yaw500, 0))
		raiz_pos.y -= 0.010 * _p_carregando * movimento
		raiz_pos.x += 0.014 * carga_yaw500
	# 290) Mancando: mergulho do tronco sobre o lado bom a cada
	# apoio e mao que apoia na coxa doente em episodios.
	if _p_mancando > 0.02 and movimento > 0.03:
		var merg500: float = _pulso_fase(_fase, 4.85, 0.75) \
			* movimento * _p_mancando
		_somar_pose(pose, "tronco", Vector3(0.15 * merg500, 0,
			-0.13 * merg500))
		_somar_pose(pose, "cabeca", Vector3(-0.05 * merg500, 0,
			0.04 * merg500))
		var apoia_coxa: float = pow(maxf(0.0,
			sin(_tempo * 0.23 + _fase_ind * 1.7)), 6.0) \
			* _p_mancando * (1.0 - _p_carregando)
		if apoia_coxa > 0.02 and _anim_nome == "":
			_somar_pose(pose, "ombro_d", Vector3(-0.42, -0.10, -0.06)
				* apoia_coxa)
			_somar_pose(pose, "cotovelo_d", Vector3(-0.30, 0, 0)
				* apoia_coxa)
	# 291) Idle: um ombro sobe e rola sozinho em episodio (tensao
	# que a pessoa nem percebe), lado sorteado a cada vez.
	if idle_k > 0.4 and _anim_nome == "" and not gesto_dir_ativo:
		_ombro_epi_t -= delta
		if _ombro_epi_t <= 0.0:
			_ombro_epi_t = _rng.randf_range(6.0, 14.0)
			_ombro_epi_k = 1.0
			_ombro_epi_lado = 1.0 if _rng.randf() < 0.5 else -1.0
	_ombro_epi_k = maxf(_ombro_epi_k - delta * 0.55, 0.0)
	if _ombro_epi_k > 0.01:
		var omb_epi: float = sin((1.0 - _ombro_epi_k) * PI) \
			* idle_k * livre
		var chave_omb500: String = "ombro_d" if _ombro_epi_lado > 0.0 \
			else "ombro_e"
		_somar_pose(pose, chave_omb500, Vector3(-0.06, 0,
			_ombro_epi_lado * 0.17) * omb_epi)
		_somar_pose(pose, "cabeca", Vector3(0, 0,
			-_ombro_epi_lado * 0.045) * omb_epi)
	# 292) Idle: calcanhar do pe livre levanta ao transferir o
	# peso (ponta fica no chao, joelho solta junto).
	if idle_k > 0.3 and _p_sentado < 0.3 and livre > 0.5:
		var livre500: float = clampf(absf(_apoio), 0.0, 1.0) * idle_k
		var suf_livre: String = "_e" if _apoio > 0.0 else "_d"
		_somar_pose(pose, "tornozelo" + suf_livre,
			Vector3(0.30 * livre500, 0, 0))
		_somar_pose(pose, "joelho" + suf_livre,
			Vector3(0.16 * livre500, 0, 0))
		# 293) Joelho do apoio trava e destrava devagar (micro
		# ajuste de quem fica em pe muito tempo).
		var trava500: float = (0.5 + 0.5 * sin(_tempo * 0.31
			+ _fase_ind * 2.2)) * idle_k
		var suf_apoio: String = "_d" if _apoio > 0.0 else "_e"
		_somar_pose(pose, "joelho" + suf_apoio,
			Vector3(-0.055 * trava500 + 0.03, 0, 0))
	# 294) Sentado: desliza a bacia p/ frente/tras em episodios
	# (acomoda no sofa), tronco compensa em sentido contrario.
	if _p_sentado > 0.5 and _anim_nome == "":
		_sentado_desliza_t -= delta
		if _sentado_desliza_t <= 0.0:
			_sentado_desliza_t = _rng.randf_range(7.0, 15.0)
			_sentado_desliza_k = 1.0 - _sentado_desliza_k
	var desliza500: float = lerpf(0.0, _sentado_desliza_k,
		_p_sentado) if _anim_nome == "" else 0.0
	if desliza500 > 0.01:
		raiz_pos.z += 0.045 * desliza500
		raiz_pos.y -= 0.008 * desliza500
		_somar_pose(pose, "tronco", Vector3(-0.06, 0.02, 0) * desliza500)
		_somar_pose(pose, "quadril_e", Vector3(0.08, 0, 0) * desliza500)
		_somar_pose(pose, "quadril_d", Vector3(0.08, 0, 0) * desliza500)
	# 295) Sentado: calcanhar esquerdo bate no chao em episodios
	# (o outro pe; o bounce da ponta direita ja existia).
	if _p_sentado > 0.5 and _anim_nome == "" and not falando:
		_calcanhar_t -= delta
		if _calcanhar_t <= 0.0:
			_calcanhar_t = _rng.randf_range(5.0, 12.0)
			_calcanhar_k = 1.0 if _calcanhar_k < 0.5 else 0.0
	var calc500: float = _calcanhar_k * _p_sentado \
		* clampf(_calcanhar_t / 1.0, 0.0, 1.0)
	if calc500 > 0.01:
		var bate500: float = pow(maxf(0.0, sin(_tempo * 5.4
			+ _fase_ind)), 2.0) * calc500
		_somar_pose(pose, "tornozelo_e", Vector3(-0.20 * bate500, 0, 0))
		_somar_pose(pose, "joelho_e", Vector3(0.07 * bate500, 0, 0))
	# 296) Sentado conversando: inclina p/ o interlocutor (tronco
	# vem a frente, cabeca acompanha, maos apoiam nos joelhos).
	if _p_sentado > 0.4 and _p_falando > 0.15 and _anim_nome == "":
		var incl500: float = _p_sentado * _p_falando
		_somar_pose(pose, "tronco", Vector3(0.13, 0.03, 0) * incl500)
		_somar_pose(pose, "cabeca", Vector3(-0.05, -0.02, 0) * incl500)
		_somar_pose(pose, "ombro_e", Vector3(-0.16, 0, -0.05) * incl500)
		_somar_pose(pose, "ombro_d", Vector3(-0.16, 0, 0.05) * incl500)
		raiz_pos.z += 0.020 * incl500
	# 297) Beat de pulso na silaba tonica: a mao marca o acento
	# junto com a sobrancelha (gesto e voz no mesmo relogio).
	if amp_conversa > 0.05 and _p_falando > 0.2:
		var beat500: float = _fala_sobr * amp_conversa
		_somar_pose(pose, "pulso_d", Vector3(-0.22 * beat500, 0,
			0.06 * beat500))
		_somar_pose(pose, "cotovelo_d", Vector3(-0.10 * beat500, 0, 0))
		# 325) Pronacao do pulso gesticulando (palma vira p/ cima
		# ao oferecer a ideia, p/ baixo ao afirmar).
		var pron500: float = sin(_tempo * 1.9 + _fase_ind) \
			* amp_conversa
		_somar_pose(pose, "pulso_e", Vector3(0, 0.20 * pron500, 0))
		_somar_pose(pose, "pulso_d", Vector3(0, -0.20 * pron500, 0))
	# 306) Examinar quadro: aproxima o rosto p/ ler detalhe e a
	# mao limpa o vidro em circulo curto no fim do loop.
	if _anim_nome == "examinar_quadro" and pw200 > 0.01:
		var perto500: float = smoothstep(0.18, 0.34, fase_anim) \
			* (1.0 - smoothstep(0.52, 0.66, fase_anim)) * pw200
		raiz_pos.z += 0.055 * perto500
		_somar_pose(pose, "tronco", Vector3(0.10, 0, 0) * perto500)
		_somar_pose(pose, "cabeca", Vector3(0.06, 0.10, 0) * perto500)
		var limpa500: float = smoothstep(0.70, 0.80, fase_anim) \
			* (1.0 - smoothstep(0.92, 1.0, fase_anim)) * pw200
		if limpa500 > 0.01:
			var circ500: float = _anim_t * 6.3
			_somar_pose(pose, "ombro_d", Vector3(
				0.10 * sin(circ500), 0.12 * cos(circ500), 0) * limpa500)
			_somar_pose(pose, "pulso_d", Vector3(
				0.18 * cos(circ500), 0, 0.14 * sin(circ500)) * limpa500)
	# 307) Inspecionar: traz o objeto perto do rosto no meio da
	# examinacao e a mao livre apoia embaixo (duas maos no peso).
	if _anim_nome == "inspecionar_objeto" and pw200 > 0.01:
		var rosto500: float = smoothstep(0.40, 0.52, fase_anim) \
			* (1.0 - smoothstep(0.74, 0.86, fase_anim)) * pw200
		_somar_pose(pose, "cotovelo_d", Vector3(-0.38, 0, 0) * rosto500)
		_somar_pose(pose, "cabeca", Vector3(0.10, -0.14, 0.08) * rosto500)
		_somar_pose(pose, "tronco", Vector3(0.05, 0, 0) * rosto500)
		var apoia500: float = smoothstep(0.34, 0.46, fase_anim) \
			* (1.0 - smoothstep(0.80, 0.90, fase_anim)) * pw200
		_somar_pose(pose, "ombro_e", Vector3(-0.38, 0.22, 0.06) * apoia500)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.72, 0.30, 0) * apoia500)
	# 309) Violao: tronco balanca no ritmo do dedilhado e o olhar
	# desce p/ a mao esquerda quando o acorde troca.
	if _anim_nome == "tocar_violao" and pw200 > 0.01:
		var ritmo500: float = sin(_anim_t * 2.8) * pw200
		_somar_pose(pose, "tronco", Vector3(0.025 * ritmo500, 0,
			0.035 * ritmo500))
		_somar_pose(pose, "cabeca", Vector3(0.05, 0,
			0.04 * ritmo500) * pw200)
		var troca500: float = pow(maxf(0.0, sin(_anim_t * 1.57)), 8.0) \
			* pw200
		_somar_pose(pose, "cabeca", Vector3(0.16, -0.30, 0) * troca500)
	# 310) Papagaio: cabeca inclina curiosa p/ a ave e a mao livre
	# sobe devagar (sem assustar) na segunda tentativa.
	if _anim_nome == "papagaio_mao" and pw200 > 0.01:
		var curioso500: float = smoothstep(0.55, 0.75, fase_anim) * pw200
		_somar_pose(pose, "cabeca", Vector3(0.04, 0.18, 0.16)
			* curioso500)
		_somar_pose(pose, "ombro_e", Vector3(-0.30, 0, -0.10)
			* curioso500)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.35, 0, 0)
			* curioso500)
	# 311) Janela: mao espalma o vidro em episodio e a testa
	# aproxima (olhar a rua colado no vidro, depois recua).
	if _anim_nome == "janela_apoiar" and pw200 > 0.01:
		var vidro500: float = pow(maxf(0.0,
			sin(_anim_t * 0.42 + 1.1)), 6.0) * pw200
		_somar_pose(pose, "ombro_d", Vector3(-0.55, 0, 0.18) * vidro500)
		_somar_pose(pose, "cotovelo_d", Vector3(0.55, 0, 0) * vidro500)
		_somar_pose(pose, "pulso_d", Vector3(-0.30, 0, 0) * vidro500)
		_somar_pose(pose, "tronco", Vector3(0.09, 0, 0) * vidro500)
		_somar_pose(pose, "cabeca", Vector3(-0.04, 0, 0) * vidro500)
		raiz_pos.z += 0.035 * vidro500
	# 312) Cafe na janela: sopra a xicara antes do gole (cabeca
	# desce, boca sopra) e segura com as duas maos em episodio.
	if _anim_nome == "beber_cafe_paisagem" and pw200 > 0.01:
		var sopra500: float = exp(-pow((fase_anim - 0.16) / 0.045, 2.0)) \
			* pw200
		_somar_pose(pose, "cabeca", Vector3(0.20, 0, 0) * sopra500)
		_somar_pose(pose, "cotovelo_d", Vector3(-0.30, 0, 0) * sopra500)
		var duas500: float = pow(maxf(0.0,
			sin(_anim_t * 0.36 + 2.4)), 6.0) * pw200
		_somar_pose(pose, "ombro_e", Vector3(-0.42, 0.30, 0.10) * duas500)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.95, 0.35, 0) * duas500)
	# 313) Escada com xicara: olhar alterna degrau e xicara e o
	# tronco contra-balanca a cada passo (peso nao derrama).
	if _anim_nome == "subir_escada_xicara" and pw200 > 0.01:
		var alterna500: float = sin(_anim_t * 3.3) * pw200
		_somar_pose(pose, "cabeca", Vector3(0.13 * alterna500,
			-0.10 * alterna500, 0))
		_somar_pose(pose, "tronco", Vector3(0, 0,
			0.045 * sin(_anim_t * 3.3 - 0.7)) * pw200)
		_somar_pose(pose, "ombro_e", Vector3(
			0.10 * sin(_anim_t * 3.3 - 0.7), 0, 0) * pw200)
	# 314) Pegar xicara: mao livre apoia o fundo ao levantar
	# (xicara quente/pesada nao vai so na alca).
	if _anim_nome == "pegar_xicara" and pw200 > 0.01:
		var fundo500: float = smoothstep(0.42, 0.60, fase_anim) * pw200
		_somar_pose(pose, "ombro_e", Vector3(-0.40, 0.26, 0.08) * fundo500)
		_somar_pose(pose, "cotovelo_e", Vector3(-0.80, 0.32, 0) * fundo500)
		_somar_pose(pose, "cabeca", Vector3(0.10, 0, 0) * fundo500)
	# 315) Explorando: para e olha p/ baixo (objeto no chao/mesa)
	# ou p/ cima (prateleira) em episodios, tronco junto.
	if explorando and _anim_nome == "" and not morto:
		_explora_baixo_t -= delta
		if _explora_baixo_t <= 0.0:
			_explora_baixo_t = _rng.randf_range(7.0, 14.0)
			_explora_baixo_k = 1.0
			_explora_baixo_dir = 1.0 if _rng.randf() < 0.62 else -1.0
	_explora_baixo_k = maxf(_explora_baixo_k - delta * 0.42, 0.0)
	if _explora_baixo_k > 0.01 and explorando:
		var olhar500: float = sin((1.0 - _explora_baixo_k) * PI) \
			* (1.0 - 0.6 * movimento) * livre
		_somar_pose(pose, "cabeca", Vector3(
			0.42 * _explora_baixo_dir, 0.08, 0) * olhar500)
		_somar_pose(pose, "tronco", Vector3(
			0.16 * _explora_baixo_dir, 0, 0) * olhar500)
		if _explora_baixo_dir > 0.0:
			_somar_pose(pose, "joelho_e", Vector3(0.14, 0, 0) * olhar500)
			_somar_pose(pose, "joelho_d", Vector3(0.14, 0, 0) * olhar500)
			raiz_pos.y -= 0.025 * olhar500
	# 327) Olhar de quem pensa: na pausa da fala o olhar desvia
	# p/ baixo-lado em episodio e volta p/ o interlocutor.
	if falando and _fala_em_pausa and _anim_nome == "":
		_pensa_t -= delta
		if _pensa_t <= 0.0:
			_pensa_t = _rng.randf_range(3.0, 7.0)
			_pensa_k = 1.0
	_pensa_k = maxf(_pensa_k - delta * 0.85, 0.0)
	if _pensa_k > 0.01:
		var pensa500: float = sin((1.0 - _pensa_k) * PI) * _p_falando
		_somar_pose(pose, "cabeca", Vector3(0.17, 0.30, 0.05) * pensa500)
	# 335) Mandibula avanca na raiva e recua no medo (boca inteira
	# desloca em z; o labio sozinho nao lia a tensao).
	if is_instance_valid(_boca):
		var mand500: float = clampf(float(_expr_pesos.get("raiva", 0.0))
			* 0.0032 - float(_expr_pesos.get("medo", 0.0)) * 0.0024
			- float(_expr_pesos.get("tristeza", 0.0)) * 0.0012,
			-0.003, 0.0035)
		_boca.position.z += mand500
	return raiz_pos


func peso_ag_local() -> float:
	return _p_agachado * (1.0 - _p_sentado)


## Pecas faciais Onda 500 (328-334): cantos da boca, asas do
## nariz, linhas da testa, segmentos da sobrancelha e bochecha
## da fala. Roda depois de _aplicar_pecas_200 (soma por cima).
func _aplicar_pecas_500(delta: float) -> void:
	var sorriso500: float = clampf(float(_expr_pesos.get("alegria", 0.0))
		+ _p_rindo * 0.8, 0.0, 1.0)
	# 328) Sorriso temporal assimetrico: um canto sobe antes e
	# mais; o outro alcanca depois (sorriso nao nasce simetrico).
	_sorriso_t500 = lerpf(_sorriso_t500, sorriso500,
		1.0 - exp(-delta * (3.2 if sorriso500 > _sorriso_t500 else 5.0)))
	var tensao500: float = clampf(float(_expr_pesos.get("raiva", 0.0))
		+ float(_expr_pesos.get("sofrimento", 0.0)) * 0.7
		+ _p_dor * 0.4, 0.0, 1.0)
	var dilata500: float = clampf(float(_expr_pesos.get("medo", 0.0)) * 0.8
		+ float(_expr_pesos.get("surpresa", 0.0)) * 0.55
		+ _ofego * 0.45 + _cont_peso * 0.3, 0.0, 1.0)
	var surpresa500: float = clampf(float(_expr_pesos.get("surpresa", 0.0))
		+ float(_expr_pesos.get("medo", 0.0)) * 0.4, 0.0, 1.0)
	for nome_p: String in _pecas_500.keys():
		var ent: Array = _pecas_500[nome_p] as Array
		var no_p: Node3D = ent[0] as Node3D
		if not is_instance_valid(no_p):
			continue
		var pos_b: Vector3 = ent[1] as Vector3
		var esc_b: Vector3 = ent[2] as Vector3
		match nome_p:
			"CantoBocaE":
				no_p.position = pos_b + Vector3(-0.0016 * _sorriso_t500,
					0.0034 * _sorriso_t500, 0.0008 * _sorriso_t500)
			"CantoBocaD":
				var atraso500: float = clampf((_sorriso_t500 - 0.25)
					/ 0.75, 0.0, 1.0)
				no_p.position = pos_b + Vector3(0.0016 * atraso500,
					0.0030 * atraso500, 0.0008 * atraso500)
			"AsaNarizE", "AsaNarizD":
				# 330) Narinas dilatam no medo/esforco (asa abre
				# p/ fora e sobe um tico a cada inspiracao).
				var sinal_asa: float = -1.0 if nome_p == "AsaNarizE" else 1.0
				var resp_asa: float = 0.5 + 0.5 * sin(_resp_fase)
				no_p.position = pos_b + Vector3(
					sinal_asa * 0.0018 * dilata500,
					0.0009 * dilata500 * resp_asa, 0.0006 * dilata500)
				no_p.scale = esc_b * (1.0 + 0.30 * dilata500)
			"LinhaTestaE", "LinhaTestaD":
				# 331) Linhas horizontais da testa aparecem na
				# surpresa (escala y cresce, desce um tico).
				no_p.position = pos_b + Vector3(0,
					-0.0012 * surpresa500, 0.0006 * surpresa500)
				no_p.scale = Vector3(esc_b.x,
					esc_b.y * (1.0 + 1.6 * surpresa500), esc_b.z)
	# 329) Labio inferior pressiona p/ cima na tensao (boca
	# segurada), sem fechar a cavidade da fala.
	if _boca_pecas.has("LabioInferior") and tensao500 > 0.02 \
			and _p_falando < 0.5:
		var ent_lab: Array = _boca_pecas["LabioInferior"] as Array
		var lab_no: Node3D = ent_lab[0] as Node3D
		if is_instance_valid(lab_no):
			lab_no.position.y += 0.0026 * tensao500 \
				* (1.0 - _p_falando)
			lab_no.position.z -= 0.0010 * tensao500
	# 333) Segmentos da sobrancelha independentes: o interno
	# desce/junta na raiva e sobe na tristeza; o externo segue
	# menos (a sobrancelha nao e uma barra rigida).
	var raiva500: float = clampf(float(_expr_pesos.get("raiva", 0.0)), 0.0, 1.0)
	var triste500: float = clampf(float(_expr_pesos.get("tristeza", 0.0)), 0.0, 1.0)
	for lado500: int in mini(_sobr_fios500.size(), 2):
		var fios500: Array = _sobr_fios500[lado500] as Array
		var sinal500: float = -1.0 if lado500 == 0 else 1.0
		for seg500: int in mini(fios500.size(), 3):
			var ent_f: Array = fios500[seg500] as Array
			var fio_no: Node3D = ent_f[0] as Node3D
			if not is_instance_valid(fio_no):
				continue
			var base_f: Vector3 = ent_f[1] as Vector3
			var peso_seg: float = [1.0, 0.55, 0.2][seg500]
			fio_no.position = base_f + Vector3(
				-sinal500 * 0.0022 * raiva500 * peso_seg,
				(-0.0030 * raiva500 + 0.0034 * triste500) * peso_seg,
				0.0006 * raiva500 * peso_seg)
	# 334) Bochecha da fala assimetrica: cada lado responde a
	# silaba com fase propria (fala nao e espelho).
	if _p_falando > 0.1:
		for lado_b: int in 2:
			var nome_b: String = "BochechaE" if lado_b == 0 else "BochechaD"
			if _pecas_200.has(nome_b):
				var ent_b: Array = _pecas_200[nome_b] as Array
				var bo_no: Node3D = ent_b[0] as Node3D
				if is_instance_valid(bo_no):
					bo_no.position.y += _p_falando * _fala_abertura \
						* 0.0016 * (1.0 if lado_b == 0 else 0.55) \
						* (0.6 + 0.4 * sin(_tempo * 9.0
						+ float(lado_b) * 2.4))


## Dedos Onda 500 (308, 323, 324): reposiciona a pegada na
## inspecao, indicador aponta gesticulando e dedos entrelacam
## com as maos juntas sentado. Roda depois de _dedos_200.
func _dedos_500(_delta: float) -> void:
	if _anim_nome == "inspecionar_objeto" and _anim_peso > 0.01:
		# 308) Pegada reposiciona: dedos aliviam e refecham em
		# sequencia enquanto gira o objeto (nao e garra fixa).
		var fase_i: float = clampf(_anim_t / maxf(_anim_dur, 0.01),
			0.0, 1.0)
		var janela_i: float = smoothstep(0.38, 0.48, fase_i) \
			* (1.0 - smoothstep(0.78, 0.88, fase_i))
		if janela_i > 0.01:
			var nomes_i: Array[String] = ["indicador", "medio",
				"anelar", "mindinho"]
			for fi: int in 4:
				var onda_i: float = pow(maxf(0.0,
					sin(_anim_t * 4.4 - float(fi) * 1.35)), 2.0) \
					* janela_i
				var base_i: String = nomes_i[fi] + "_d"
				if _ossos.has(base_i):
					_esqueleto.set_bone_pose_rotation(
						int(_ossos[base_i]),
						Quaternion.from_euler(Vector3(0,
							0.06 * onda_i,
							-(0.42 - 0.34 * onda_i))))
	elif amp_conversa_local() > 0.25 and _anim_nome == "":
		# 323) Indicador aponta em episodios gesticulando (enfase
		# de quem explica), resto da mao recolhido.
		var aponta500: float = pow(maxf(0.0,
			sin(_tempo * 0.83 + _fase_ind * 2.0)), 8.0) \
			* amp_conversa_local()
		if aponta500 > 0.03 and _ossos.has("indicador_d"):
			_esqueleto.set_bone_pose_rotation(
				int(_ossos["indicador_d"]),
				Quaternion.from_euler(Vector3(0, 0,
					lerpf(-0.18, -0.03, aponta500))))
			if _ossos.has("medio_d"):
				_esqueleto.set_bone_pose_rotation(
					int(_ossos["medio_d"]),
					Quaternion.from_euler(Vector3(0, 0,
						lerpf(-0.20, -0.62, aponta500))))
	# 324) Maos juntas sentado: dedos entrelacam (cruzam em y
	# alternados) e apertam devagar, em vez de palmas coladas.
	if _p_sentado > 0.5 and _anim_nome == "" and not falando \
			and _gesto in [0, 6]:
		var entre500: float = pow(maxf(0.0,
			sin(_tempo * 0.27 + _fase_ind * 1.3)), 4.0) * _p_sentado
		if entre500 > 0.03:
			var nomes_e: Array[String] = ["indicador", "medio",
				"anelar", "mindinho"]
			for fi2: int in 4:
				var cruza500: float = (0.16 if fi2 % 2 == 0 else -0.16) \
					* entre500
				for lado_e: int in 2:
					var suf_e: String = "_e" if lado_e == 0 else "_d"
					var sinal_e: float = 1.0 if lado_e == 0 else -1.0
					var base_e: String = nomes_e[fi2] + suf_e
					if _ossos.has(base_e):
						_esqueleto.set_bone_pose_rotation(
							int(_ossos[base_e]),
							Quaternion.from_euler(Vector3(0,
								cruza500 * sinal_e,
								sinal_e * (0.30 + 0.10 * entre500))))


func amp_conversa_local() -> float:
	return maxf(_p_gesticulando, _p_falando * 0.68) \
		* (1.0 - _p_carregando)


## Pose de repouso da conversa: mãos baixas, uma sobre a outra —
## pra onde o gesto volta entre frases (ninguém gesticula sem parar).
func _pose_conversa_repouso() -> Dictionary:
	return {
		"omb_e": Vector3(-0.38, -0.10, -0.16),
		"omb_d": Vector3(-0.34, 0.12, 0.18),
		"cot_e": Vector3(-0.78, 0.30, 0.0),
		"cot_d": Vector3(-0.72, -0.34, 0.0),
		"pulso_e": Vector3(-0.25, 0, 0),
		"pulso_d": Vector3(-0.25, 0, 0)}


## Sorteia o próximo alvo gestual da conversa e sua duração. Pausa
## da fala puxa repouso; ênfase (sobrancelha) puxa gesto maior.
func _sortear_gesto_conversa() -> Dictionary:
	var repouso: Dictionary = _pose_conversa_repouso()
	var sorteio: float = _rng.randf()
	if _fala_em_pausa:
		sorteio *= 0.45  # entre frases a mão descansa
	var enfase: float = 0.75 + 0.5 * _fala_sobr
	var jitter := func(v: Vector3, amp: float) -> Vector3:
		return v + Vector3(_rng.randf_range(-amp, amp),
			_rng.randf_range(-amp, amp) * 0.5,
			_rng.randf_range(-amp, amp) * 0.6)
	if sorteio < 0.30:
		_conv_dur = _rng.randf_range(0.55, 1.25)
		return repouso
	elif sorteio < 0.55:
		# Direita lidera (palma aberta), esquerda apoia baixa.
		_conv_dur = _rng.randf_range(0.5, 0.95)
		var pose_d: Dictionary = repouso.duplicate()
		pose_d["omb_d"] = jitter.call(Vector3(
			-0.72 - 0.22 * enfase, 0.16, 0.30), 0.10)
		pose_d["cot_d"] = jitter.call(Vector3(
			-0.85 - 0.35 * enfase, -0.15, 0.0), 0.12)
		pose_d["pulso_d"] = Vector3(-0.55, 0, 0)
		return pose_d
	elif sorteio < 0.78:
		# Esquerda lidera, direita repousa (assimetria de verdade).
		_conv_dur = _rng.randf_range(0.5, 0.95)
		var pose_e: Dictionary = repouso.duplicate()
		pose_e["omb_e"] = jitter.call(Vector3(
			-0.70 - 0.20 * enfase, -0.16, -0.30), 0.10)
		pose_e["cot_e"] = jitter.call(Vector3(
			-0.82 - 0.32 * enfase, 0.15, 0.0), 0.12)
		pose_e["pulso_e"] = Vector3(-0.55, 0, 0)
		return pose_e
	# Duas mãos, alturas diferentes (explicar/abrir o assunto).
	_conv_dur = _rng.randf_range(0.65, 1.15)
	var pose_2: Dictionary = repouso.duplicate()
	pose_2["omb_e"] = jitter.call(Vector3(-0.62, -0.20, -0.34), 0.09)
	pose_2["omb_d"] = jitter.call(Vector3(
		-0.78 - 0.14 * enfase, 0.20, 0.34), 0.09)
	pose_2["cot_e"] = jitter.call(Vector3(-0.95, 0.20, 0.0), 0.10)
	pose_2["cot_d"] = jitter.call(Vector3(-1.10, -0.20, 0.0), 0.10)
	pose_2["pulso_e"] = Vector3(-0.50, 0, 0)
	pose_2["pulso_d"] = Vector3(-0.58, 0, 0)
	return pose_2


## Um gesto do diretor sobre o estado parcial da pose, escalado por
## `peso` (crossfade). Envelope com derivada zero nas pontas.
func _aplicar_gesto_diretor(tipo: String, t: float, dur: float,
		peso: float, e: Dictionary) -> Dictionary:
	if peso <= 0.001 or t >= dur:
		return e
	var kd: float = clampf(t / maxf(dur, 0.01), 0.0, 1.0)
	var env: float = smoothstep(0.0, 0.36, kd) \
		* smoothstep(1.0, 0.64, kd) * peso
	match tipo:
		"nega":
			# Negação: cabeça oscila em yaw 2x e pouco, amplitude
			# caindo; tronco quase não acompanha (é a cabeça que diz).
			var onda_nega: float = sin(kd * TAU * 2.25) \
				* smoothstep(0.0, 0.12, kd) \
				* (1.0 - smoothstep(0.78, 1.0, kd)) * peso
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.36 * onda_nega
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.03 * env
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.0, 0.03 * onda_nega, 0.0)
		"afirma":
			# Afirmação: dois acenos de pitch, o segundo menor.
			var aceno: float = pow(maxf(sin(kd * TAU * 1.5), 0.0),
				1.5) * (1.0 - 0.35 * kd) \
				* smoothstep(0.0, 0.10, kd) \
				* (1.0 - smoothstep(0.85, 1.0, kd)) * peso
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.20 * aceno
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.03 * aceno, 0.0, 0.0)
		"encolhe_ombros":
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(
				Vector3(-0.02, 0, -0.44), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(
				Vector3(-0.02, 0, 0.44), env)
			e["cot_e"] = (e["cot_e"] as Vector3).lerp(
				Vector3(-0.60, 0, 0), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(
				Vector3(-0.60, 0, 0), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.10 * env
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.05 * env, 0, 0)
		"apoia_parede_d", "apoia_parede_e":
			# Apoiar a mão na parede/mesa ao parar: braço estende
			# pro apoio, tronco inclina pra ele e o peso transfere
			# (raiz desloca) — não é só levantar o braço no ar.
			var lado_ap: float = 1.0 if tipo == "apoia_parede_d" else -1.0
			var chave_omb: String = "omb_d" if lado_ap > 0.0 else "omb_e"
			var chave_cot: String = "cot_d" if lado_ap > 0.0 else "cot_e"
			e[chave_omb] = (e[chave_omb] as Vector3).lerp(
				Vector3(-0.15, 0, lado_ap * 1.05), env)
			e[chave_cot] = (e[chave_cot] as Vector3).lerp(
				Vector3(-0.12, 0, 0), env)
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.04 * env, -lado_ap * 0.08 * env,
					lado_ap * 0.13 * env)
			e["raiz_x"] = float(e.get("raiz_x", 0.0)) \
				+ lado_ap * 0.045 * env
			e["raiz_y"] = float(e["raiz_y"]) - 0.012 * env
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) \
				+ lado_ap * 0.22 * env
		"apoia_maos":
			# Cotovelos relaxam junto ao tronco; punhos descem sem travar
			# os ombros, sugerindo mãos pousadas perto da borda da mesa.
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.12, 0, -0.24), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.12, 0, 0.24), env)
			e["cot_e"] = (e["cot_e"] as Vector3).lerp(Vector3(-0.72, 0.12, 0), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-0.72, -0.12, 0), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.008 * env, 0, 0)
		"escuta":
			# Escuta viva: inclina levemente a cabeça, faz um microaceno
			# irregular e transfere o peso sem repetir um loop mecânico.
			var micro_nod: float = sin(kd * TAU * 1.25) * env
			var micro_turn: float = sin(kd * TAU * 0.72 + 0.8) * env
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.035 * env + 0.018 * micro_nod
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.045 * env + 0.012 * micro_turn
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.06, -0.015, -0.035), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.025, 0.012, 0.018), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.012 * env + 0.006 * micro_nod, 0, 0)
		"ajusta_postura":
			# Pequena acomodação do peso na cadeira: quadril e tronco
			# compensam em sentidos opostos, sem deslocar a raiz do ator.
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.018 * env, 0, 0.012 * env)
			e["bacia"] = (e["bacia"] as Vector3) + Vector3(-0.025 * env, 0, 0)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.025, 0, -0.025), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.01, 0, 0.025), env)
		"hesita":
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.045 * env
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) - 0.055 * env
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(0.045, 0.025, 0.065), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-0.16, -0.035, 0), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(-0.018 * env, 0, 0)
		"respira_sentado":
			# Um único ciclo lento de inspiração/expiração; amplitudes
			# pequenas para não parecer fala nem movimento de caminhada.
			var breath: float = sin(kd * TAU)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.012 * breath * env, 0, 0)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.035 - 0.012 * breath, 0, -0.02), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.035 - 0.012 * breath, 0, 0.02), env)
		"concorda":
			var nod: float = sin(kd * PI) * env
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.085 * nod
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.018 * nod, 0, 0)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.018, 0, -0.012), env)
		"reage_escuta":
			# Micro reação ao ouvir algo pessoal: o queixo recolhe e
			# o tronco acompanha poucos graus, sem competir com a fala.
			var reage: float = sin(kd * PI) * env
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.055 * reage
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.025 * reage
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.016 * reage, 0, 0)
		"desconforto":
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.035 * env
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.075 * env
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(0.035, -0.018, -0.035), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(0.075, 0.025, 0.045), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(-0.025 * env, 0, 0)
		"reagir_susto":
			# Susto curto: encolhe, maos sobem de guarda e a cabeca
			# recua; solta rapido (nao vira pose de medo).
			var susto: float = pow(sin(kd * PI), 0.6) * peso
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.85, 0, -0.55), susto)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.85, 0, 0.55), susto)
			e["cot_e"] = (e["cot_e"] as Vector3).lerp(Vector3(-1.35, 0.3, 0), susto)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-1.35, -0.3, 0), susto)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.16 * susto
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(-0.10 * susto, 0, 0)
			e["raiz_y"] = float(e["raiz_y"]) - 0.025 * susto
		"reagir_ternura":
			# Ternura: cabeca inclina, ombros derretem, mao no peito.
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.10 * env
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.12 * env
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.42, 0.25, 0.18), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-1.85, -0.45, 0), env)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.12, 0, -0.20), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.05 * env, 0, 0.03 * env)
		"reagir_riso":
			# Riso contido: ombros tremem, cabeca baixa, mao cobre
			# a boca por um instante.
			var treme_r: float = (0.5 + 0.5 * sin(t * 13.0)) * env
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.14 * env + 0.03 * treme_r
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.55, 0.15, 0.25), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-2.25, -0.35, 0), env)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(
				Vector3(-0.18 - 0.05 * treme_r, 0, -0.30), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.06 * env + 0.02 * treme_r, 0, 0)
		"apontar":
			# 320) Apontar direcao: braco estende, tronco gira
			# junto e o olhar segue o dedo (rua/casa: "e ali").
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(
				Vector3(-1.35, 0.15, 0.10), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(
				Vector3(-0.08, 0, 0), env)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(
				Vector3(0.10, 0, -0.25), env)
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.03 * env, -0.16 * env, 0)
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) + 0.20 * env
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.03 * env
		"vem_ca":
			# Chamar com a mao: antebraco acena p/ dentro em
			# pulsos, cabeca acena junto (vem, vem).
			var acena500: float = (0.5 + 0.5 * sin(t * 7.0)) * env
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(
				Vector3(-0.85, 0.10, 0.28), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(
				Vector3(-1.15 - 0.75 * acena500, -0.20, 0), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) \
				+ 0.07 * acena500
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(0.04 * env, 0, 0)
		"espera":
			# Palma de espera: mao sobe espalmada, tronco recua
			# um tico, cabeca nega devagar (calma, espera ai).
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(
				Vector3(-0.95, 0.05, 0.22), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(
				Vector3(-0.55, 0, 0), env)
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(
				Vector3(-0.30, 0, -0.35), env)
			e["tronco"] = (e["tronco"] as Vector3) \
				+ Vector3(-0.05 * env, 0, 0)
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) \
				+ 0.10 * sin(t * 3.4) * env
		"risada":
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.3, 0, -0.45), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.3, 0, 0.45), env)
			e["cot_e"] = (e["cot_e"] as Vector3).lerp(Vector3(-0.8, 0, 0), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-0.8, 0, 0), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.14 * env
		"enfase":
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(
				Vector3(-0.85 - 0.2 * sin(t * 9.0), 0.1, 0.25), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-0.5, 0, 0), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.06 * env
		"suspiro":
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(0.15, 0, -0.05), env)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(0.15, 0, 0.05), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.16 * env
			e["raiz_y"] = float(e["raiz_y"]) - 0.02 * env
		"olhar":
			e["cabeca_yaw"] = float(e["cabeca_yaw"]) \
				+ 0.45 * sin(kd * TAU) * peso
		"servir":
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.95, 0, 0.15), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-0.25, 0, 0), env)
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.14 * env, 0, 0)
		"beijo":
			e["tronco"] = (e["tronco"] as Vector3) + Vector3(0.2 * env, 0, 0)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.1 * env
		"beber":
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.5, 0, 0.35), env)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-2.2, 0, 0), env)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) - 0.12 * env
		"celular":
			var segurar: float = smoothstep(0.0, 0.18, kd) \
				* smoothstep(1.0, 0.82, kd) * peso
			e["omb_e"] = (e["omb_e"] as Vector3).lerp(Vector3(-0.55, -0.2, -0.15), segurar)
			e["omb_d"] = (e["omb_d"] as Vector3).lerp(Vector3(-0.55, 0.2, 0.15), segurar)
			e["cot_e"] = (e["cot_e"] as Vector3).lerp(Vector3(-1.15, 0.3, 0), segurar)
			e["cot_d"] = (e["cot_d"] as Vector3).lerp(Vector3(-1.15, -0.3, 0), segurar)
			e["cabeca_pitch"] = float(e["cabeca_pitch"]) + 0.22 * segurar
	return e


## Toques finos no ecrã: dois dedos alternam pressão, sem
## animar a mão inteira nem competir com a pose do pulso.
func _animar_toques_dedos(lado: int, intensidade: float) -> void:
	# Polegar rola a tela (varredura) e para pra ler, em eventos
	# irregulares — o toque senoidal contínuo de antes lia robô
	# tamborilando. A leitura avança _scroll_leitura (olhar desce).
	var sufixo: String = "_d" if lado == 1 else "_e"
	var sinal: float = -1.0 if lado == 1 else 1.0
	var dt_s: float = clampf(_tempo - _scroll_ultimo, 0.0, 0.1)
	_scroll_ultimo = _tempo
	if _scroll_ativo:
		_scroll_k += dt_s / 0.38
		_scroll_leitura = lerpf(_scroll_leitura, 0.0,
			1.0 - exp(-dt_s * 9.0))
		if _scroll_k >= 1.0:
			_scroll_ativo = false
			_scroll_k = 0.0
			_scroll_pausa = _rng.randf_range(0.9, 2.2)
	else:
		_scroll_pausa -= dt_s
		_scroll_leitura = clampf(_scroll_leitura + dt_s * 0.45,
			0.0, 1.0)
		if _scroll_pausa <= 0.0:
			_scroll_ativo = true
			_scroll_k = 0.0
	var arrasto: float = smoothstep(0.0, 1.0, _scroll_k) \
		if _scroll_ativo else 0.0
	var polegar: String = "polegar" + sufixo
	var indicador: String = "indicador" + sufixo
	if _ossos.has(polegar):
		_esqueleto.set_bone_pose_rotation(int(_ossos[polegar]),
			Quaternion.from_euler(Vector3(0,
				0.10 * arrasto * intensidade,
				sinal * (0.15 + 0.70 * arrasto) * intensidade
					+ sinal * 0.15 * (1.0 - intensidade))))
	if _ossos.has(indicador):
		# Indicador segura a lateral, micro-ajuste ao rolar.
		_esqueleto.set_bone_pose_rotation(int(_ossos[indicador]),
			Quaternion.from_euler(Vector3(0,
				-0.025 * arrasto,
				sinal * (0.30 + 0.10 * arrasto) * intensidade)))
	var meio_indice: String = indicador + "_meio"
	if _ossos.has(meio_indice):
		_esqueleto.set_bone_pose_rotation(int(_ossos[meio_indice]),
			Quaternion.from_euler(Vector3(0, 0,
				sinal * (0.18 + 0.08 * arrasto) * intensidade)))


func _fechar_dedos(k: float, k_e: float = -1.0) -> void:
	# Cascata natural: mindinho/anelar fecham mais que indicador,
	# polegar menos; micro-variação dessincronizada por dedo/mão —
	# mão relaxada, não garra de boneco com 5 dedos iguais.
	# k = mão direita, k_e = esquerda (-1 = igual à direita).
	var nomes: Array[String] = ["polegar", "indicador", "medio",
		"anelar", "mindinho"]
	var cascata: Array[float] = [0.5, 0.82, 0.95, 1.06, 1.16]
	# Abertura lateral: dedos não ficam paralelos como um leque rígido.
	# A separação diminui naturalmente conforme a mão fecha.
	var abertura: Array[float] = [-0.11, -0.045, 0.0, 0.035, 0.075]
	for lado: int in 2:
		var k_lado: float = k if lado == 1 else (k if k_e < 0.0 else k_e)
		var sufixo: String = "_e" if lado == 0 else "_d"
		var sinal: float = 1.0 if lado == 0 else -1.0
		# 322) Soltar sequencial: ao abrir a mao de repente, os
		# dedos abrem um depois do outro (indicador primeiro,
		# mindinho por ultimo), nao todos no mesmo frame.
		if float(_fechar_ant500[lado]) - k_lado > 0.05:
			_solta_t500[lado] = 0.0
		else:
			_solta_t500[lado] = minf(float(_solta_t500[lado]) + 0.016, 9.0)
		_fechar_ant500[lado] = k_lado
		for fi: int in 5:
			var base: String = nomes[fi] + sufixo
			var micro: float = 0.028 * sin(_tempo * 1.13 + _fase_ind
				+ float(fi) * 0.9 + float(lado) * 2.1) * (1.0 - k_lado)
			var forca: float = maxf(k_lado * cascata[fi] + micro, 0.0)
			var atraso_solta: float = clampf(
				(float(fi) * 0.07 - float(_solta_t500[lado])) / 0.07,
				0.0, 1.0)
			forca = maxf(forca, atraso_solta * 0.45 * cascata[fi]
				* clampf(1.0 - k_lado, 0.0, 1.0))
			var abrir_lado: float = sinal * abertura[fi] * (1.0 - clampf(k_lado, 0.0, 1.0))
			# 321) Polegar em oposicao: ao fechar, gira p/ encarar
			# os dedos (pinca de gente, nao dedo colado na palma).
			if fi == 0:
				abrir_lado += sinal * 0.38 * clampf(k_lado, 0.0, 1.0)
			if _ossos.has(base):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base]),
					Quaternion.from_euler(Vector3(0, abrir_lado, sinal * forca * 0.72)))
			if _ossos.has(base + "_meio"):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base + "_meio"]),
					Quaternion.from_euler(Vector3(0, abrir_lado * 0.22,
						sinal * forca * 0.52)))


# ------------------------------------------------------------- escalada
## Três animações distintas por altura do obstáculo, em quadros-chave
## [t, pose, raiz_y]: antecipação, apoio de mãos/pés, transferência de
## peso e absorção na aterrissagem. O player move a raiz (root motion);
## aqui mora só o corpo. Roupa/mochila reagem pelo tecido/osso.
## Dedos Frente 200: dedilhado do violao (sequencia nas cordas,
## mao esquerda troca acorde), indicador estendido pro papagaio e
## tamborilar na coxa sentado (ansiedade/espera).
func _dedos_200(_delta: float) -> void:
	if _anim_nome == "tocar_violao" and _anim_peso > 0.01:
		var nomes_d: Array[String] = ["polegar", "indicador", "medio",
			"anelar", "mindinho"]
		for fi: int in 5:
			var onda_d: float = pow(maxf(0.0,
				sin(_anim_t * 5.6 - float(fi) * 1.25)), 3.0)
			var base_d: String = nomes_d[fi] + "_d"
			if _ossos.has(base_d):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base_d]),
					Quaternion.from_euler(Vector3(0,
						0.05 * onda_d, -(0.16 + 0.55 * onda_d))))
			if _ossos.has(base_d + "_meio"):
				_esqueleto.set_bone_pose_rotation(
					int(_ossos[base_d + "_meio"]),
					Quaternion.from_euler(Vector3(0, 0,
						-(0.12 + 0.42 * onda_d))))
		# Mao esquerda: dedos pressionam e trocam de posicao (acorde)
		# a cada ~2s, com um alivia-pressao entre trocas.
		var acorde: float = 0.5 + 0.5 * sin(_anim_t * 3.14)
		for fi2: int in range(1, 5):
			var base_e: String = nomes_d[fi2] + "_e"
			var pressao: float = 0.55 + 0.30 * sin(_anim_t * 3.14
				+ float(fi2) * 0.8) * acorde
			if _ossos.has(base_e):
				_esqueleto.set_bone_pose_rotation(int(_ossos[base_e]),
					Quaternion.from_euler(Vector3(0,
						0.10 * sin(_anim_t * 1.57 + float(fi2)),
						pressao * 0.72)))
			if _ossos.has(base_e + "_meio"):
				_esqueleto.set_bone_pose_rotation(
					int(_ossos[base_e + "_meio"]),
					Quaternion.from_euler(Vector3(0, 0, pressao * 0.52)))
	elif _anim_nome == "papagaio_mao" and _anim_peso > 0.01:
		# Indicador estendido como poleiro, resto recolhido; treme
		# um tico no recuo (susto) e firma na segunda tentativa.
		var fp: float = clampf(_anim_t / maxf(_anim_dur, 0.01), 0.0, 1.0)
		var treme_p: float = exp(-pow((fp - 0.52) / 0.06, 2.0))
		if _ossos.has("indicador_d"):
			_esqueleto.set_bone_pose_rotation(int(_ossos["indicador_d"]),
				Quaternion.from_euler(Vector3(0,
					0.03 * sin(_tempo * 23.0) * treme_p, -0.04)))
		if _ossos.has("indicador_d_meio"):
			_esqueleto.set_bone_pose_rotation(
				int(_ossos["indicador_d_meio"]),
				Quaternion.from_euler(Vector3(0, 0, -0.03)))
	elif _p_sentado > 0.5 and _anim_nome == "" and not falando:
		# Tamborila na coxa em episodios (espera/ansiedade): onda
		# sequencial indicador->mindinho, para e volta.
		var episodio: float = pow(maxf(0.0,
			sin(_tempo * 0.31 + _fase_ind * 2.0)), 6.0)
		if episodio > 0.05:
			var nomes_t: Array[String] = ["indicador", "medio",
				"anelar", "mindinho"]
			for fi3: int in 4:
				var onda_t: float = pow(maxf(0.0,
					sin(_tempo * 7.0 - float(fi3) * 1.1)), 2.0) * episodio
				var base_t: String = nomes_t[fi3] + "_d"
				if _ossos.has(base_t):
					_esqueleto.set_bone_pose_rotation(int(_ossos[base_t]),
						Quaternion.from_euler(Vector3(0, 0,
							-(0.10 + 0.38 * onda_t))))


func _pose_escalada(tipo: String, t: float) -> Dictionary:
	var quadros: Array = []
	match tipo:
		"pequeno":  # vault: mão apoia, pernas passam por cima
			quadros = [
				[0.0, {"tronco": Vector3(0.12, 0, 0),
					"ombro_e": Vector3(0.3, 0, -0.15),
					"ombro_d": Vector3(0.3, 0, 0.15),
					"cotovelo_e": Vector3(-0.4, 0, 0),
					"cotovelo_d": Vector3(-0.4, 0, 0),
					"quadril_e": Vector3(-0.25, 0, -0.05),
					"quadril_d": Vector3(0.15, 0, 0.05),
					"joelho_e": Vector3(0.5, 0, 0),
					"joelho_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.15, 0, 0)}, -0.08],
				[0.3, {"tronco": Vector3(0.38, -0.15, 0.08),
					"ombro_d": Vector3(-0.75, 0, 0.3),
					"cotovelo_d": Vector3(-0.25, 0, 0),
					"ombro_e": Vector3(0.45, 0, -0.35),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-1.15, -0.2, -0.25),
					"joelho_e": Vector3(1.5, 0, 0),
					"quadril_d": Vector3(0.35, 0, 0.1),
					"joelho_d": Vector3(0.25, 0, 0),
					"cabeca": Vector3(-0.05, 0.1, 0)}, 0.02],
				[0.6, {"tronco": Vector3(0.42, 0.12, -0.06),
					"ombro_d": Vector3(-0.55, 0, 0.45),
					"cotovelo_d": Vector3(-0.5, 0, 0),
					"ombro_e": Vector3(-0.3, 0, -0.5),
					"cotovelo_e": Vector3(-0.7, 0, 0),
					"quadril_e": Vector3(-0.85, 0, -0.15),
					"joelho_e": Vector3(0.7, 0, 0),
					"quadril_d": Vector3(-0.95, 0, 0.3),
					"joelho_d": Vector3(1.35, 0, 0),
					"cabeca": Vector3(0.05, -0.1, 0)}, 0.05],
				[0.85, {"tronco": Vector3(0.3, 0, 0),
					"ombro_e": Vector3(-0.35, 0, -0.4),
					"ombro_d": Vector3(-0.35, 0, 0.4),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"cotovelo_d": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-0.55, 0, -0.08),
					"quadril_d": Vector3(-0.4, 0, 0.08),
					"joelho_e": Vector3(0.95, 0, 0),
					"joelho_d": Vector3(0.8, 0, 0),
					"tornozelo_e": Vector3(0.35, 0, 0),
					"tornozelo_d": Vector3(0.3, 0, 0),
					"cabeca": Vector3(0.12, 0, 0)}, -0.16],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
		"medio":  # mãos no topo, joelho sobe, tronco passa por cima
			quadros = [
				[0.0, {"tronco": Vector3(0.1, 0, 0),
					"ombro_e": Vector3(-1.5, 0, -0.25),
					"ombro_d": Vector3(-1.5, 0, 0.25),
					"cotovelo_e": Vector3(-0.35, 0, 0),
					"cotovelo_d": Vector3(-0.35, 0, 0),
					"quadril_e": Vector3(-0.15, 0, -0.05),
					"quadril_d": Vector3(0.1, 0, 0.05),
					"joelho_e": Vector3(0.3, 0, 0),
					"joelho_d": Vector3(0.25, 0, 0),
					"cabeca": Vector3(-0.12, 0, 0)}, -0.05],
				[0.35, {"tronco": Vector3(0.3, 0.08, 0),
					"ombro_e": Vector3(-1.15, 0, -0.35),
					"ombro_d": Vector3(-1.05, 0, 0.35),
					"cotovelo_e": Vector3(-0.85, 0, 0),
					"cotovelo_d": Vector3(-0.95, 0, 0),
					"quadril_d": Vector3(-1.65, 0, 0.3),
					"joelho_d": Vector3(2.0, 0, 0),
					"quadril_e": Vector3(0.25, 0, -0.08),
					"joelho_e": Vector3(0.2, 0, 0),
					"tornozelo_d": Vector3(0.5, 0, 0),
					"cabeca": Vector3(-0.02, 0, 0)}, 0.04],
				[0.65, {"tronco": Vector3(0.55, -0.1, 0.05),
					"ombro_e": Vector3(-0.8, 0, -0.45),
					"ombro_d": Vector3(-0.7, 0, 0.4),
					"cotovelo_e": Vector3(-0.55, 0, 0),
					"cotovelo_d": Vector3(-0.65, 0, 0),
					"quadril_d": Vector3(-1.35, 0, 0.22),
					"joelho_d": Vector3(1.55, 0, 0),
					"quadril_e": Vector3(-0.75, 0, -0.2),
					"joelho_e": Vector3(1.25, 0, 0),
					"cabeca": Vector3(0.1, 0.08, 0)}, 0.03],
				[0.85, {"tronco": Vector3(0.35, 0, 0),
					"ombro_e": Vector3(-0.45, 0, -0.4),
					"ombro_d": Vector3(-0.45, 0, 0.4),
					"cotovelo_e": Vector3(-0.6, 0, 0),
					"cotovelo_d": Vector3(-0.6, 0, 0),
					"quadril_e": Vector3(-0.85, 0, -0.1),
					"quadril_d": Vector3(-0.65, 0, 0.1),
					"joelho_e": Vector3(1.35, 0, 0),
					"joelho_d": Vector3(1.1, 0, 0),
					"tornozelo_e": Vector3(0.4, 0, 0),
					"tornozelo_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.14, 0, 0)}, -0.2],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
		_:  # grande: alcança alto, puxa, cotovelo por cima, rola
			quadros = [
				[0.0, {"tronco": Vector3(-0.05, 0, 0),
					"ombro_e": Vector3(-2.75, 0, -0.2),
					"ombro_d": Vector3(-2.75, 0, 0.2),
					"cotovelo_e": Vector3(-0.2, 0, 0),
					"cotovelo_d": Vector3(-0.2, 0, 0),
					"quadril_e": Vector3(-0.1, 0, -0.05),
					"quadril_d": Vector3(0.08, 0, 0.05),
					"joelho_e": Vector3(0.25, 0, 0),
					"joelho_d": Vector3(0.2, 0, 0),
					"tornozelo_e": Vector3(-0.35, 0, 0),
					"tornozelo_d": Vector3(-0.35, 0, 0),
					"cabeca": Vector3(-0.3, 0, 0)}, 0.03],
				[0.3, {"tronco": Vector3(0.12, 0.06, 0),
					"ombro_e": Vector3(-2.35, 0, -0.35),
					"ombro_d": Vector3(-2.25, 0, 0.35),
					"cotovelo_e": Vector3(-1.15, 0, 0),
					"cotovelo_d": Vector3(-1.3, 0, 0),
					"quadril_d": Vector3(-1.5, 0, 0.28),
					"joelho_d": Vector3(1.95, 0, 0),
					"quadril_e": Vector3(0.2, 0, -0.08),
					"joelho_e": Vector3(0.35, 0, 0),
					"tornozelo_d": Vector3(0.55, 0, 0),
					"cabeca": Vector3(-0.15, 0, 0)}, 0.05],
				[0.55, {"tronco": Vector3(0.42, -0.08, 0.06),
					"ombro_e": Vector3(-1.55, 0, -0.55),
					"ombro_d": Vector3(-1.3, 0, 0.45),
					"cotovelo_e": Vector3(-1.5, 0, 0.4),
					"cotovelo_d": Vector3(-1.1, 0, 0),
					"quadril_d": Vector3(-1.45, 0, 0.24),
					"joelho_d": Vector3(1.7, 0, 0),
					"quadril_e": Vector3(-0.55, 0, -0.18),
					"joelho_e": Vector3(1.1, 0, 0),
					"cabeca": Vector3(0.02, 0.06, 0)}, 0.02],
				[0.78, {"tronco": Vector3(0.62, 0.1, -0.05),
					"ombro_e": Vector3(-0.85, 0, -0.5),
					"ombro_d": Vector3(-0.75, 0, 0.45),
					"cotovelo_e": Vector3(-0.7, 0, 0),
					"cotovelo_d": Vector3(-0.8, 0, 0),
					"quadril_e": Vector3(-1.15, 0, -0.18),
					"joelho_e": Vector3(1.6, 0, 0),
					"quadril_d": Vector3(-0.9, 0, 0.16),
					"joelho_d": Vector3(1.25, 0, 0),
					"cabeca": Vector3(0.16, -0.06, 0)}, -0.04],
				[0.92, {"tronco": Vector3(0.38, 0, 0),
					"ombro_e": Vector3(-0.45, 0, -0.42),
					"ombro_d": Vector3(-0.45, 0, 0.42),
					"cotovelo_e": Vector3(-0.65, 0, 0),
					"cotovelo_d": Vector3(-0.65, 0, 0),
					"quadril_e": Vector3(-0.8, 0, -0.1),
					"quadril_d": Vector3(-0.6, 0, 0.1),
					"joelho_e": Vector3(1.3, 0, 0),
					"joelho_d": Vector3(1.05, 0, 0),
					"tornozelo_e": Vector3(0.4, 0, 0),
					"tornozelo_d": Vector3(0.35, 0, 0),
					"cabeca": Vector3(0.14, 0, 0)}, -0.22],
				[1.0, {"tronco": Vector3(0.05, 0, 0),
					"ombro_e": Vector3(-0.1, 0, -0.12),
					"ombro_d": Vector3(-0.1, 0, 0.12),
					"cotovelo_e": Vector3(-0.3, 0, 0),
					"cotovelo_d": Vector3(-0.3, 0, 0),
					"quadril_e": Vector3(-0.08, 0, -0.03),
					"quadril_d": Vector3(0.05, 0, 0.03),
					"joelho_e": Vector3(0.18, 0, 0),
					"joelho_d": Vector3(0.14, 0, 0),
					"cabeca": Vector3(0.02, 0, 0)}, 0.0],
			]
	# Interpola com tangente (mesma curva das animações do diretor:
	# o corpo não para em cada quadro da escalada).
	if not _esc_cache.has(tipo):
		_esc_cache[tipo] = _preencher_quadros(quadros, false)
	var amostrado: Array = _interpolar_quadros(
		_esc_cache[tipo] as Array, t, false)
	var out: Dictionary = amostrado[0] as Dictionary
	out["_raiz_y"] = (amostrado[1] as Vector3).y
	return out


# ------------------------------------------------- animações do diretor
## tocar_animacao(nome): 30 ações com antecipação/absorção e blend
## suave. Cíclicas rodam até parar_animacao(); transições seguram a
## pose final. Retorna false se o nome não existe (diretor não quebra).
func animacoes_disponiveis() -> Array:
	if _anims.is_empty():
		_anims = _definir_anims()
	var nomes: Array = _anims.keys()
	nomes.sort()
	return nomes


func tocar_animacao(nome: String, duracao: float = -1.0) -> bool:
	if _anims.is_empty():
		_anims = _definir_anims()
	if not _anims.has(nome):
		return false
	var def: Dictionary = _anims[nome] as Dictionary
	# Crossfade de verdade: guarda a pose atual (animação anterior
	# ou pose base) e mistura pra nova; a duração cresce com a
	# distância da raiz (deitar/levantar não teleporta o corpo em
	# 0,28s — a raiz chegava a 3,7 m/s no QA).
	if _anim_nome != "" and _anim_peso > 0.5 \
			and not _ultima_pose_anim.is_empty():
		_cross_pose = _ultima_pose_anim.duplicate()
		_cross_raiz = _ultima_raiz_anim
		_cross_t = 0.0
	elif not _ultima_pose_base.is_empty():
		_cross_pose = _ultima_pose_base.duplicate()
		_cross_raiz = _ultima_raiz_base
		_cross_t = 0.0
		_anim_peso = maxf(_anim_peso, 0.85)
	var raiz_inicial: Vector3 = (def["quadros"] as Array)[0][2]
	# Duração também pela maior distância de junta: sair de um
	# gesto idle extremo (mão na cabeça, ombro z=3,0) pra sentar
	# em 0,28s era um chicote de 14 rad/s.
	var pose_inicial: Dictionary = (def["quadros"] as Array)[0][1]
	var diff_junta: float = 0.0
	for nome_j: String in _cross_pose.keys():
		if pose_inicial.has(nome_j):
			diff_junta = maxf(diff_junta,
				(_cross_pose[nome_j] as Vector3).distance_to(
					pose_inicial[nome_j] as Vector3))
	_cross_dur = clampf(0.28 + _cross_raiz.distance_to(raiz_inicial)
		* 0.8 + diff_junta * 0.22, 0.28, 1.10)
	if _gesto > 0 and not _gesto_saindo:
		_gesto_saindo = true
	_anim_nome = nome
	animacao_atual = nome
	_anim_t = 0.0
	_anim_dur = duracao if duracao > 0.05 else float(def["dur"])
	_anim_loop = bool(def.get("loop", false))
	_anim_segura = bool(def.get("segura", false))
	_anim_boca = str(def.get("boca", ""))
	_anim_saindo = false
	_anim_avisou = false
	if nome in ["levantar_mesa", "levantar_sofa", "levantar_cama",
			"levantar_sofa_abertura",
			"levantar_chao"]:
		sentado = false
		morto = false
	elif nome == "morte":
		morto = true
		definir_expressao("sofrimento", 0.9, 2.2)
	elif morto and nome != "morte":
		morto = false
	set_process(true)
	return true


func parar_animacao() -> void:
	if _anim_nome != "":
		_anim_saindo = true


## Interpolação entre quadros-chave com tangente (Catmull-Rom):
## a velocidade da junta atravessa o keyframe sem zerar. O quintic
## por trecho fazia a pose parar e rearrancar em TODO quadro-chave
## (comer/caminhar pulsando como robô). Overshoot limitado a 18%
## do salto do trecho pra mão não atravessar a mesa/boca.
func _interpolar_quadros(quadros: Array, fase: float,
		loop: bool) -> Array:
	var n: int = quadros.size()
	var i: int = n - 2
	for j: int in n - 1:
		if fase >= float(quadros[j][0]) \
				and fase <= float(quadros[j + 1][0]):
			i = j
			break
	var idx: Array[int] = []
	var tempos: Array[float] = []
	for desloc: int in [-1, 0, 1, 2]:
		var bruto: int = i + desloc
		if loop:
			idx.append(posmod(bruto, n - 1) if n > 2 else 0)
			# Tempo desenrolado: vizinho do loop fica a um ciclo.
			var t_base: float = float(quadros[idx[idx.size() - 1]][0])
			if bruto < 0:
				t_base -= 1.0
			elif bruto >= n - 1:
				t_base += 1.0
			tempos.append(t_base)
		else:
			idx.append(clampi(bruto, 0, n - 1))
			tempos.append(float(quadros[idx[idx.size() - 1]][0]))
	var span: float = maxf(tempos[2] - tempos[1], 0.0001)
	var k: float = clampf((fase - tempos[1]) / span, 0.0, 1.0)
	var poses: Array = []
	var raizes: Array = []
	for m: int in 4:
		poses.append(quadros[idx[m]][1] as Dictionary)
		var r: Variant = quadros[idx[m]][2]
		raizes.append(r as Vector3 if r is Vector3
			else Vector3(0.0, float(r), 0.0))
	var hermite := func(p0: Vector3, p1: Vector3, p2: Vector3,
			p3: Vector3) -> Vector3:
		var m1: Vector3 = (p2 - p0) * (span
			/ maxf(tempos[2] - tempos[0], 0.0001))
		var m2: Vector3 = (p3 - p1) * (span
			/ maxf(tempos[3] - tempos[1], 0.0001))
		var k2: float = k * k
		var k3: float = k2 * k
		var valor: Vector3 = p1 * (2.0 * k3 - 3.0 * k2 + 1.0) \
			+ m1 * (k3 - 2.0 * k2 + k) \
			+ p2 * (-2.0 * k3 + 3.0 * k2) \
			+ m2 * (k3 - k2)
		var margem: Vector3 = (p2 - p1).abs() * 0.18 \
			+ Vector3.ONE * 0.02
		return valor.clamp(p1.min(p2) - margem, p1.max(p2) + margem)
	var pose: Dictionary = {}
	var nomes: Dictionary = {}
	for m: int in 4:
		for nome_q: String in (poses[m] as Dictionary).keys():
			nomes[nome_q] = true
	for nome_q: String in nomes.keys():
		# Chave ausente herda do vizinho presente (segura o valor);
		# só nasce do zero se nunca apareceu antes no trecho. Sem
		# isso a junta teleportava ao sumir de um quadro-chave.
		var p1: Vector3 = poses[1].get(nome_q,
			poses[0].get(nome_q, Vector3.ZERO))
		var p2: Vector3 = poses[2].get(nome_q, p1)
		var p0: Vector3 = poses[0].get(nome_q, p1)
		var p3: Vector3 = poses[3].get(nome_q, p2)
		pose[nome_q] = hermite.call(p0, p1, p2, p3)
	var raiz: Vector3 = hermite.call(raizes[0], raizes[1],
		raizes[2], raizes[3])
	return [pose, raiz]


## Completa os quadros-chave por forward-fill: junta que some de
## um quadro segura o último valor até reaparecer (sem isso ela
## teleportava pra zero quando sumia por dois quadros seguidos).
## Junta que nunca aparece continua fora (volta pra pose base).
func _preencher_quadros(quadros: Array, loop: bool) -> Array:
	var carry: Dictionary = {}
	if loop and quadros.size() > 1:
		carry = (quadros[quadros.size() - 2][1] as Dictionary).duplicate()
	var saida: Array = []
	for q: Array in quadros:
		var pose_q: Dictionary = q[1] as Dictionary
		for nome_q: String in pose_q.keys():
			carry[nome_q] = pose_q[nome_q]
		saida.append([q[0], carry.duplicate(), q[2]])
	return saida


func _amostrar_animacao(delta: float) -> Dictionary:
	if _anim_nome == "" and _anim_peso <= 0.001:
		return {}
	if _anim_nome != "":
		_anim_t += delta
		if _anim_segura and not _anim_avisou and _anim_t >= _anim_dur:
			_anim_avisou = true
			animacao_terminou.emit(_anim_nome)
		var fim: bool = not _anim_loop and not _anim_segura \
			and _anim_t >= _anim_dur
		if fim and not _anim_saindo:
			_anim_saindo = true
			if _anim_nome == "sentar_mesa":
				sentado = true
			animacao_terminou.emit(_anim_nome)
	var alvo: float = 0.0 if _anim_saindo else 1.0
	# Entrada ágil, saída mais lenta (assenta na pose base sem pop).
	_anim_peso = move_toward(_anim_peso, alvo,
		delta * (2.1 if _anim_saindo else 2.7))
	if _anim_peso <= 0.001 and _anim_saindo:
		_anim_nome = ""
		animacao_atual = ""
		_anim_boca = ""
		return {}
	var def: Dictionary = _anims[_anim_nome] as Dictionary
	if not def.has("preenchido"):
		def["quadros"] = _preencher_quadros(def["quadros"] as Array,
			_anim_loop)
		def["preenchido"] = true
	var quadros: Array = def["quadros"] as Array
	var fase: float = _anim_t / maxf(_anim_dur, 0.01)
	fase = fmod(fase, 1.0) if _anim_loop else clampf(fase, 0.0, 1.0)
	var amostrado: Array = _interpolar_quadros(quadros, fase,
		_anim_loop)
	var pose: Dictionary = amostrado[0] as Dictionary
	var raiz: Vector3 = amostrado[1] as Vector3
	var cross_residuo: Dictionary = {}
	var kc_cross: float = 1.0
	if _cross_t < 1.0 and not _cross_pose.is_empty():
		_cross_t = minf(_cross_t + delta / _cross_dur, 1.0)
		kc_cross = _cross_t * _cross_t * _cross_t \
			* (_cross_t * (_cross_t * 6.0 - 15.0) + 10.0)
		for nome_x: String in _cross_pose.keys():
			if pose.has(nome_x):
				pose[nome_x] = (_cross_pose[nome_x] as Vector3).lerp(
					pose[nome_x] as Vector3, kc_cross)
			else:
				# Junta fora da animação nova: volta pra pose BASE
				# (resíduo aplicado no _animar), não pra zero — o
				# zero fazia a junta saltar quando o cross acabava.
				cross_residuo[nome_x] = _cross_pose[nome_x]
		raiz = _cross_raiz.lerp(raiz, kc_cross)
	_ultima_pose_anim = pose.duplicate()
	_ultima_raiz_anim = raiz
	var peso: float = _anim_peso * _anim_peso * _anim_peso \
		* (_anim_peso * (_anim_peso * 6.0 - 15.0) + 10.0)
	return {"pose": pose, "raiz": raiz, "peso": peso,
		"cross": cross_residuo, "kc": kc_cross}


## Quadros-chave [fase, pose, raiz]. Convenções de eixo iguais às da
## pose base. Raiz = deslocamento a partir de em pé (y negativo senta/
## deita). Toda transição tem antecipação (prepara) e absorção (passa
## um tico e volta) — nada de corte seco nem robô linear.
func _definir_anims() -> Dictionary:
	var pe: Dictionary = {
		"tronco": Vector3(0.03, 0, 0), "cabeca": Vector3(0, 0, 0),
		"ombro_e": Vector3(0, 0, -0.10), "ombro_d": Vector3(0, 0, 0.10),
		"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.22, 0, 0),
		"pulso_e": Vector3(-0.1, 0, 0), "pulso_d": Vector3(-0.1, 0, 0),
		"quadril_e": Vector3(-0.04, 0, -0.03), "quadril_d": Vector3(0.03, 0, 0.03),
		"joelho_e": Vector3(0.08, 0, 0), "joelho_d": Vector3(0.06, 0, 0),
		"tornozelo_e": Vector3(0, 0, 0), "tornozelo_d": Vector3(0, 0, 0),
		"bacia": Vector3(0, 0, 0)}
	var sent_mesa: Dictionary = {
		"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(-0.04, 0, 0),
		"ombro_e": Vector3(-0.32, 0, -0.30), "ombro_d": Vector3(-0.30, 0, 0.30),
		"cotovelo_e": Vector3(-1.28, 0.55, 0), "cotovelo_d": Vector3(-1.14, -0.5, 0),
		"quadril_e": Vector3(-1.5, -0.09, -0.04), "quadril_d": Vector3(-1.44, 0.09, 0.04),
		"joelho_e": Vector3(1.46, 0, 0), "joelho_d": Vector3(1.52, 0, 0),
		"tornozelo_e": Vector3(0.02, 0, 0), "tornozelo_d": Vector3(0.05, 0, 0),
		"bacia": Vector3(-0.05, 0, 0)}
	var sent_sofa: Dictionary = sent_mesa.duplicate()
	sent_sofa["tronco"] = Vector3(0.02, 0, 0.03)
	sent_sofa["quadril_e"] = Vector3(-1.32, -0.14, -0.10)
	sent_sofa["quadril_d"] = Vector3(-1.26, 0.14, 0.10)
	sent_sofa["joelho_e"] = Vector3(1.30, 0, 0)
	sent_sofa["joelho_d"] = Vector3(1.36, 0, 0)
	sent_sofa["ombro_e"] = Vector3(-0.12, 0, -0.48)
	sent_sofa["ombro_d"] = Vector3(-0.12, 0, 0.48)
	sent_sofa["cotovelo_e"] = Vector3(-0.55, 0.3, 0)
	sent_sofa["cotovelo_d"] = Vector3(-0.55, -0.3, 0)
	var deitado: Dictionary = {
		"bacia": Vector3(-1.42, 0, 0), "tronco": Vector3(-0.10, 0, 0),
		"cabeca": Vector3(0.28, 0.12, 0),
		"ombro_e": Vector3(0.08, 0, -0.22), "ombro_d": Vector3(-0.35, 0, 0.35),
		"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-1.15, -0.4, 0),
		"quadril_e": Vector3(-0.10, 0, -0.06), "quadril_d": Vector3(-0.28, 0.10, 0.08),
		"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.42, 0, 0),
		"tornozelo_e": Vector3(0.35, 0, 0), "tornozelo_d": Vector3(0.3, 0, 0)}
	var z: Vector3 = Vector3.ZERO
	var d: Dictionary = {}
	# --- locomoção cíclica (quem move o nó é o diretor/player)
	d["caminhar"] = {"dur": 1.05, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.52, 0, -0.03), "quadril_d": Vector3(0.42, 0, 0.03),
			"joelho_e": Vector3(0.18, 0, 0), "joelho_d": Vector3(0.72, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.11), "ombro_d": Vector3(-0.46, 0, 0.11),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.62, 0, 0),
			"tronco": Vector3(0.07, 0.09, -0.03), "bacia": Vector3(0, -0.07, 0.035),
			"cabeca": Vector3(-0.03, -0.05, 0),
			"tornozelo_e": Vector3(-0.18, 0, 0), "tornozelo_d": Vector3(0.42, 0, 0)},
			Vector3(0.015, -0.012, 0)],
		[0.25, {"quadril_e": Vector3(-0.08, 0, -0.03), "quadril_d": Vector3(-0.05, 0, 0.03),
			"joelho_e": Vector3(0.22, 0, 0), "joelho_d": Vector3(0.95, 0, 0),
			"ombro_e": Vector3(0.05, 0, -0.11), "ombro_d": Vector3(-0.06, 0, 0.11),
			"cotovelo_e": Vector3(-0.48, 0, 0), "cotovelo_d": Vector3(-0.48, 0, 0),
			"tronco": Vector3(0.07, 0, 0), "bacia": Vector3(0, 0, 0),
			"cabeca": Vector3(-0.03, 0, 0),
			"tornozelo_e": Vector3(0.05, 0, 0), "tornozelo_d": Vector3(0.1, 0, 0)},
			Vector3(0, 0.018, 0)],
		[0.5, {"quadril_e": Vector3(0.42, 0, -0.03), "quadril_d": Vector3(-0.52, 0, 0.03),
			"joelho_e": Vector3(0.72, 0, 0), "joelho_d": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.46, 0, -0.11), "ombro_d": Vector3(0.42, 0, 0.11),
			"cotovelo_e": Vector3(-0.62, 0, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"tronco": Vector3(0.07, -0.09, 0.03), "bacia": Vector3(0, 0.07, -0.035),
			"cabeca": Vector3(-0.03, 0.05, 0),
			"tornozelo_e": Vector3(0.42, 0, 0), "tornozelo_d": Vector3(-0.18, 0, 0)},
			Vector3(-0.015, -0.012, 0)],
		[0.75, {"quadril_e": Vector3(-0.05, 0, -0.03), "quadril_d": Vector3(-0.08, 0, 0.03),
			"joelho_e": Vector3(0.95, 0, 0), "joelho_d": Vector3(0.22, 0, 0),
			"ombro_e": Vector3(-0.06, 0, -0.11), "ombro_d": Vector3(0.05, 0, 0.11),
			"cotovelo_e": Vector3(-0.48, 0, 0), "cotovelo_d": Vector3(-0.48, 0, 0),
			"tronco": Vector3(0.07, 0, 0), "bacia": Vector3(0, 0, 0),
			"cabeca": Vector3(-0.03, 0, 0),
			"tornozelo_e": Vector3(0.1, 0, 0), "tornozelo_d": Vector3(0.05, 0, 0)},
			Vector3(0, 0.018, 0)],
		[1.0, {}, z]]}
	(d["caminhar"]["quadros"] as Array)[4][1] = (d["caminhar"]["quadros"] as Array)[0][1]
	(d["caminhar"]["quadros"] as Array)[4][2] = (d["caminhar"]["quadros"] as Array)[0][2]
	d["correr"] = {"dur": 0.68, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.95, 0, -0.03), "quadril_d": Vector3(0.62, 0, 0.03),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(1.65, 0, 0),
			"ombro_e": Vector3(0.72, 0, -0.14), "ombro_d": Vector3(-0.85, 0, 0.14),
			"cotovelo_e": Vector3(-1.05, 0, 0), "cotovelo_d": Vector3(-1.45, 0, 0),
			"tronco": Vector3(0.22, 0.13, -0.05), "bacia": Vector3(0.04, -0.10, 0.05),
			"cabeca": Vector3(-0.10, -0.07, 0),
			"tornozelo_e": Vector3(-0.25, 0, 0), "tornozelo_d": Vector3(0.55, 0, 0)},
			Vector3(0.02, 0.035, 0)],
		[0.3, {"quadril_e": Vector3(-0.25, 0, -0.03), "quadril_d": Vector3(-0.35, 0, 0.03),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(1.85, 0, 0),
			"ombro_e": Vector3(0.1, 0, -0.14), "ombro_d": Vector3(-0.15, 0, 0.14),
			"cotovelo_e": Vector3(-1.3, 0, 0), "cotovelo_d": Vector3(-1.3, 0, 0),
			"tronco": Vector3(0.22, 0, 0), "bacia": Vector3(0.04, 0, 0),
			"cabeca": Vector3(-0.10, 0, 0),
			"tornozelo_e": Vector3(0.35, 0, 0), "tornozelo_d": Vector3(0.2, 0, 0)},
			Vector3(0, -0.03, 0)],
		[0.55, {"quadril_e": Vector3(0.62, 0, -0.03), "quadril_d": Vector3(-0.95, 0, 0.03),
			"joelho_e": Vector3(1.65, 0, 0), "joelho_d": Vector3(0.55, 0, 0),
			"ombro_e": Vector3(-0.85, 0, -0.14), "ombro_d": Vector3(0.72, 0, 0.14),
			"cotovelo_e": Vector3(-1.45, 0, 0), "cotovelo_d": Vector3(-1.05, 0, 0),
			"tronco": Vector3(0.22, -0.13, 0.05), "bacia": Vector3(0.04, 0.10, -0.05),
			"cabeca": Vector3(-0.10, 0.07, 0),
			"tornozelo_e": Vector3(0.55, 0, 0), "tornozelo_d": Vector3(-0.25, 0, 0)},
			Vector3(-0.02, 0.035, 0)],
		[0.8, {"quadril_e": Vector3(-0.35, 0, -0.03), "quadril_d": Vector3(-0.25, 0, 0.03),
			"joelho_e": Vector3(1.85, 0, 0), "joelho_d": Vector3(0.85, 0, 0),
			"ombro_e": Vector3(-0.15, 0, -0.14), "ombro_d": Vector3(0.1, 0, 0.14),
			"cotovelo_e": Vector3(-1.3, 0, 0), "cotovelo_d": Vector3(-1.3, 0, 0),
			"tronco": Vector3(0.22, 0, 0), "bacia": Vector3(0.04, 0, 0),
			"cabeca": Vector3(-0.10, 0, 0),
			"tornozelo_e": Vector3(0.2, 0, 0), "tornozelo_d": Vector3(0.35, 0, 0)},
			Vector3(0, -0.03, 0)],
		[1.0, {}, z]]}
	(d["correr"]["quadros"] as Array)[4][1] = (d["correr"]["quadros"] as Array)[0][1]
	(d["correr"]["quadros"] as Array)[4][2] = (d["correr"]["quadros"] as Array)[0][2]
	d["mancar"] = {"dur": 1.35, "loop": true, "quadros": [
		[0.0, {"quadril_e": Vector3(-0.48, 0, -0.04), "quadril_d": Vector3(0.18, 0, 0.04),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.30, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.22), "ombro_d": Vector3(-0.28, 0, 0.20),
			"cotovelo_e": Vector3(-0.4, 0, 0), "cotovelo_d": Vector3(-0.55, 0, 0),
			"tronco": Vector3(0.14, 0.08, -0.10), "bacia": Vector3(0.03, -0.06, 0.08),
			"cabeca": Vector3(0.06, -0.05, 0.04)}, Vector3(0.03, -0.045, 0)],
		[0.35, {"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(-0.28, 0, 0.04),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.38, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.20), "ombro_d": Vector3(-0.05, 0, 0.18),
			"cotovelo_e": Vector3(-0.5, 0, 0), "cotovelo_d": Vector3(-0.5, 0, 0),
			"tronco": Vector3(0.16, 0, -0.05), "bacia": Vector3(0.03, 0, 0.03),
			"cabeca": Vector3(0.08, 0, 0.02)}, Vector3(0.01, 0.005, 0)],
		[0.62, {"quadril_e": Vector3(0.30, 0, -0.04), "quadril_d": Vector3(-0.42, 0, 0.04),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.14, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.16), "ombro_d": Vector3(0.26, 0, 0.16),
			"cotovelo_e": Vector3(-0.65, 0, 0), "cotovelo_d": Vector3(-0.38, 0, 0),
			"tronco": Vector3(0.13, -0.07, 0.06), "bacia": Vector3(0.03, 0.05, -0.05),
			"cabeca": Vector3(0.05, 0.04, -0.03)}, Vector3(-0.02, -0.02, 0)],
		[0.85, {"quadril_e": Vector3(-0.05, 0, -0.04), "quadril_d": Vector3(-0.12, 0, 0.04),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.24, 0, 0),
			"ombro_e": Vector3(-0.08, 0, -0.18), "ombro_d": Vector3(0.05, 0, 0.18),
			"cotovelo_e": Vector3(-0.52, 0, 0), "cotovelo_d": Vector3(-0.46, 0, 0),
			"tronco": Vector3(0.15, 0, -0.02), "bacia": Vector3(0.03, 0, 0.01),
			"cabeca": Vector3(0.07, 0, 0.01)}, Vector3(0, 0.0, 0)],
		[1.0, {}, z]]}
	(d["mancar"]["quadros"] as Array)[4][1] = (d["mancar"]["quadros"] as Array)[0][1]
	(d["mancar"]["quadros"] as Array)[4][2] = (d["mancar"]["quadros"] as Array)[0][2]
	# --- sentar / levantar (antecipação + absorção)
	d["sentar_mesa"] = {"dur": 1.5, "segura": false, "quadros": [
		[0.0, pe, z],
		[0.22, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(-0.10, 0, 0),
			# Maos procuram a borda da cadeira atras do corpo e
			# seguram a descida (pulso dorsifletido, cotovelo firme).
			"ombro_e": Vector3(0.52, 0, -0.34), "ombro_d": Vector3(0.52, 0, 0.34),
			"cotovelo_e": Vector3(-0.16, 0, 0), "cotovelo_d": Vector3(-0.16, 0, 0),
			"pulso_e": Vector3(0.55, 0, 0), "pulso_d": Vector3(0.55, 0, 0),
			"quadril_e": Vector3(-0.55, -0.05, -0.04), "quadril_d": Vector3(-0.50, 0.05, 0.04),
			"joelho_e": Vector3(0.75, 0, 0), "joelho_d": Vector3(0.80, 0, 0),
			"bacia": Vector3(0.16, 0, 0)}, Vector3(0, -0.16, -0.05)],
		[0.62, sent_mesa, Vector3(0, -0.46, -0.10)],
		[0.80, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.02, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.32), "ombro_d": Vector3(-0.36, 0, 0.32),
			"cotovelo_e": Vector3(-1.32, 0.55, 0), "cotovelo_d": Vector3(-1.18, -0.5, 0),
			"quadril_e": Vector3(-1.52, -0.09, -0.04), "quadril_d": Vector3(-1.46, 0.09, 0.04),
			"joelho_e": Vector3(1.48, 0, 0), "joelho_d": Vector3(1.54, 0, 0),
			"bacia": Vector3(-0.07, 0, 0)}, Vector3(0, -0.475, -0.10)],
		[1.0, sent_mesa, Vector3(0, -0.46, -0.10)]]}
	d["levantar_mesa"] = {"dur": 1.45, "quadros": [
		[0.0, sent_mesa, Vector3(0, -0.46, -0.10)],
		[0.25, {"tronco": Vector3(0.34, 0, 0), "cabeca": Vector3(-0.14, 0, 0),
			# Maos espalmadas nas coxas, empurrando o tronco pra cima.
			"ombro_e": Vector3(-0.68, 0, -0.26), "ombro_d": Vector3(-0.68, 0, 0.26),
			"cotovelo_e": Vector3(-0.42, 0.2, 0), "cotovelo_d": Vector3(-0.42, -0.2, 0),
			"pulso_e": Vector3(-0.35, 0, 0), "pulso_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-1.35, -0.07, -0.04), "quadril_d": Vector3(-1.30, 0.07, 0.04),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(1.60, 0, 0),
			"bacia": Vector3(0.10, 0, 0)}, Vector3(0, -0.44, -0.04)],
		[0.46, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(-0.10, 0, 0),
			# Quadril sai da cadeira: maos empurram a borda atras.
			"ombro_e": Vector3(0.38, 0, -0.32), "ombro_d": Vector3(0.38, 0, 0.32),
			"cotovelo_e": Vector3(-0.18, 0, 0), "cotovelo_d": Vector3(-0.18, 0, 0),
			"pulso_e": Vector3(0.50, 0, 0), "pulso_d": Vector3(0.50, 0, 0),
			"quadril_e": Vector3(-0.95, -0.06, -0.04),
			"quadril_d": Vector3(-0.90, 0.06, 0.04),
			"joelho_e": Vector3(1.05, 0, 0), "joelho_d": Vector3(1.10, 0, 0),
			"bacia": Vector3(0.10, 0, 0)}, Vector3(0, -0.30, -0.02)],
		[0.68, {"tronco": Vector3(0.20, 0, 0), "cabeca": Vector3(-0.06, 0, 0),
			"ombro_e": Vector3(0.28, 0, -0.24), "ombro_d": Vector3(0.28, 0, 0.24),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.42, -0.04, -0.03), "quadril_d": Vector3(-0.38, 0.04, 0.03),
			"joelho_e": Vector3(0.58, 0, 0), "joelho_d": Vector3(0.62, 0, 0),
			"bacia": Vector3(0.08, 0, 0)}, Vector3(0, -0.13, 0.02)],
		[0.86, {"tronco": Vector3(-0.02, 0, 0), "cabeca": Vector3(0.03, 0, 0),
			"ombro_e": Vector3(-0.06, 0, -0.13), "ombro_d": Vector3(-0.06, 0, 0.13),
			"cotovelo_e": Vector3(-0.26, 0, 0), "cotovelo_d": Vector3(-0.26, 0, 0),
			"quadril_e": Vector3(-0.02, 0, -0.03), "quadril_d": Vector3(0.01, 0, 0.03),
			"joelho_e": Vector3(0.05, 0, 0), "joelho_d": Vector3(0.04, 0, 0),
			"bacia": Vector3(-0.02, 0, 0)}, Vector3(0, 0.012, 0.03)],
		[1.0, pe, Vector3(0, 0, 0.03)]]}
	d["sentar_sofa"] = {"dur": 1.7, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.25, {"tronco": Vector3(0.26, 0, 0.02), "cabeca": Vector3(-0.08, 0, 0),
			# Maos descem atras e apoiam no assento: quem senta
			# no sofa se segura, nao despenca de braco solto.
			"ombro_e": Vector3(0.58, 0, -0.50), "ombro_d": Vector3(0.58, 0, 0.50),
			"cotovelo_e": Vector3(-0.12, 0, 0), "cotovelo_d": Vector3(-0.12, 0, 0),
			"pulso_e": Vector3(0.55, 0, 0), "pulso_d": Vector3(0.55, 0, 0),
			"quadril_e": Vector3(-0.62, -0.08, -0.06), "quadril_d": Vector3(-0.56, 0.08, 0.06),
			"joelho_e": Vector3(0.88, 0, 0), "joelho_d": Vector3(0.92, 0, 0),
			"bacia": Vector3(0.14, 0, 0)}, Vector3(0, -0.20, -0.06)],
		[0.48, {"tronco": Vector3(0.18, 0, 0.02), "cabeca": Vector3(-0.02, 0, 0),
			# Peso nas maos e nos calcanhares, quadril descendo.
			"ombro_e": Vector3(0.52, 0, -0.52), "ombro_d": Vector3(0.52, 0, 0.52),
			"cotovelo_e": Vector3(-0.20, 0, 0), "cotovelo_d": Vector3(-0.20, 0, 0),
			"pulso_e": Vector3(0.60, 0, 0), "pulso_d": Vector3(0.60, 0, 0),
			"quadril_e": Vector3(-1.05, -0.12, -0.09),
			"quadril_d": Vector3(-0.99, 0.12, 0.09),
			"joelho_e": Vector3(1.18, 0, 0), "joelho_d": Vector3(1.24, 0, 0),
			"bacia": Vector3(0.02, 0, 0)}, Vector3(0, -0.40, -0.10)],
		[0.66, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.84, {"tronco": Vector3(-0.03, 0, 0.05), "cabeca": Vector3(0.05, 0.10, 0.03),
			"ombro_e": Vector3(-0.08, 0, -0.52), "ombro_d": Vector3(-0.08, 0, 0.52),
			"cotovelo_e": Vector3(-0.48, 0.3, 0), "cotovelo_d": Vector3(-0.48, -0.3, 0),
			"quadril_e": Vector3(-1.34, -0.15, -0.11), "quadril_d": Vector3(-1.28, 0.15, 0.11),
			"joelho_e": Vector3(1.32, 0, 0), "joelho_d": Vector3(1.38, 0, 0),
			"bacia": Vector3(-0.08, 0, 0)}, Vector3(0, -0.545, -0.12)],
		[1.0, sent_sofa, Vector3(0, -0.52, -0.12)]]}
	d["levantar_sofa"] = {"dur": 1.6, "quadros": [
		[0.0, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.28, {"tronco": Vector3(0.40, 0, 0), "cabeca": Vector3(-0.16, 0, 0),
			"ombro_e": Vector3(-0.62, 0, -0.40), "ombro_d": Vector3(-0.62, 0, 0.40),
			"cotovelo_e": Vector3(-0.45, 0.2, 0), "cotovelo_d": Vector3(-0.45, -0.2, 0),
			"quadril_e": Vector3(-1.22, -0.10, -0.07), "quadril_d": Vector3(-1.18, 0.10, 0.07),
			"joelho_e": Vector3(1.58, 0, 0), "joelho_d": Vector3(1.62, 0, 0),
			"bacia": Vector3(0.12, 0, 0)}, Vector3(0, -0.50, -0.05)],
		[0.50, {"tronco": Vector3(0.34, 0, 0), "cabeca": Vector3(-0.12, 0, 0),
			# Maos empurram o assento atras enquanto o quadril sobe.
			"ombro_e": Vector3(0.44, 0, -0.44), "ombro_d": Vector3(0.44, 0, 0.44),
			"cotovelo_e": Vector3(-0.16, 0, 0), "cotovelo_d": Vector3(-0.16, 0, 0),
			"pulso_e": Vector3(0.55, 0, 0), "pulso_d": Vector3(0.55, 0, 0),
			"quadril_e": Vector3(-0.92, -0.08, -0.06),
			"quadril_d": Vector3(-0.88, 0.08, 0.06),
			"joelho_e": Vector3(1.02, 0, 0), "joelho_d": Vector3(1.06, 0, 0),
			"bacia": Vector3(0.10, 0, 0)}, Vector3(0, -0.34, -0.01)],
		[0.70, {"tronco": Vector3(0.22, 0, 0), "cabeca": Vector3(-0.07, 0, 0),
			"ombro_e": Vector3(0.34, 0, -0.30), "ombro_d": Vector3(0.34, 0, 0.30),
			"cotovelo_e": Vector3(-0.28, 0, 0), "cotovelo_d": Vector3(-0.28, 0, 0),
			"quadril_e": Vector3(-0.48, -0.05, -0.04), "quadril_d": Vector3(-0.44, 0.05, 0.04),
			"joelho_e": Vector3(0.66, 0, 0), "joelho_d": Vector3(0.70, 0, 0),
			"bacia": Vector3(0.09, 0, 0)}, Vector3(0, -0.16, 0.03)],
		[0.88, pe, Vector3(0, 0.014, 0.05)],
		[1.0, pe, Vector3(0, 0, 0.05)]]}
	d["sentar_chao_exausto"] = {"dur": 2.2, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.34, 0, 0.04), "cabeca": Vector3(0.30, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.34), "ombro_d": Vector3(0.30, 0, 0.34),
			"cotovelo_e": Vector3(-0.28, 0, 0), "cotovelo_d": Vector3(-0.28, 0, 0),
			"quadril_e": Vector3(-0.95, -0.10, -0.08), "quadril_d": Vector3(-0.88, 0.10, 0.08),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(1.62, 0, 0),
			"bacia": Vector3(0.18, 0, 0)}, Vector3(0, -0.42, -0.04)],
		[0.62, {"tronco": Vector3(0.30, 0.06, 0.03), "cabeca": Vector3(0.38, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.38), "ombro_d": Vector3(-0.42, 0.2, 0.28),
			"cotovelo_e": Vector3(-0.18, 0, 0), "cotovelo_d": Vector3(-0.85, 0, 0),
			"quadril_e": Vector3(-1.42, -0.16, -0.14), "quadril_d": Vector3(-1.38, 0.20, 0.16),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.95, 0, 0),
			"bacia": Vector3(-0.10, 0, 0)}, Vector3(0, -0.80, -0.10)],
		[0.82, {"tronco": Vector3(0.36, 0.06, 0.04), "cabeca": Vector3(0.46, 0, 0.03),
			"ombro_e": Vector3(0.48, 0, -0.40), "ombro_d": Vector3(-0.50, 0.2, 0.30),
			"cotovelo_e": Vector3(-0.14, 0, 0), "cotovelo_d": Vector3(-0.95, 0, 0),
			"quadril_e": Vector3(-1.45, -0.17, -0.15), "quadril_d": Vector3(-1.40, 0.22, 0.17),
			"joelho_e": Vector3(0.36, 0, 0), "joelho_d": Vector3(1.02, 0, 0),
			"bacia": Vector3(-0.12, 0, 0)}, Vector3(0, -0.845, -0.10)],
		[1.0, {"tronco": Vector3(0.32, 0.06, 0.03), "cabeca": Vector3(0.42, 0, 0.02),
			"ombro_e": Vector3(0.44, 0, -0.38), "ombro_d": Vector3(-0.46, 0.2, 0.29),
			"cotovelo_e": Vector3(-0.16, 0, 0), "cotovelo_d": Vector3(-0.90, 0, 0),
			"quadril_e": Vector3(-1.44, -0.16, -0.14), "quadril_d": Vector3(-1.39, 0.21, 0.16),
			"joelho_e": Vector3(0.38, 0, 0), "joelho_d": Vector3(0.98, 0, 0),
			"bacia": Vector3(-0.11, 0, 0)}, Vector3(0, -0.83, -0.10)]]}
	# --- cama
	d["deitar_cama"] = {"dur": 2.4, "segura": true, "quadros": [
		[0.0, sent_mesa, Vector3(0, -0.42, 0)],
		[0.18, {"tronco": Vector3(0.06, 0.10, 0.06),
			"cabeca": Vector3(0.10, 0.18, 0),
			# Mao atras na cama segurando o tronco, olha onde deita.
			"ombro_e": Vector3(0.48, 0, -0.42),
			"ombro_d": Vector3(-0.30, 0.1, 0.30),
			"cotovelo_e": Vector3(-0.18, 0, 0),
			"cotovelo_d": Vector3(-0.70, -0.2, 0),
			"pulso_e": Vector3(0.55, 0, 0),
			"quadril_e": Vector3(-1.45, -0.10, -0.06),
			"quadril_d": Vector3(-1.38, 0.12, 0.06),
			"joelho_e": Vector3(1.42, 0, 0), "joelho_d": Vector3(1.48, 0, 0),
			"bacia": Vector3(-0.02, 0.06, 0.02)},
			Vector3(0.02, -0.44, -0.02)],
		[0.35, {"tronco": Vector3(-0.35, 0.18, 0.10), "cabeca": Vector3(0.05, 0.15, 0),
			"ombro_e": Vector3(0.55, 0, -0.45), "ombro_d": Vector3(-0.45, 0, 0.40),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.85, -0.3, 0),
			"quadril_e": Vector3(-1.05, -0.10, -0.08), "quadril_d": Vector3(-0.95, 0.12, 0.08),
			"joelho_e": Vector3(0.95, 0, 0), "joelho_d": Vector3(1.05, 0, 0),
			"bacia": Vector3(-0.55, 0.10, 0.05)}, Vector3(0.06, -0.50, -0.08)],
		[0.54, {"tronco": Vector3(-0.22, 0.12, 0.08),
			"cabeca": Vector3(0.16, 0.16, 0.02),
			# Cotovelo apoia e as pernas sobem juntas pra cama.
			"ombro_e": Vector3(0.38, 0, -0.40),
			"ombro_d": Vector3(-0.42, 0, 0.38),
			"cotovelo_e": Vector3(-0.55, 0, 0),
			"cotovelo_d": Vector3(-0.95, -0.35, 0),
			"quadril_e": Vector3(-1.18, -0.12, -0.08),
			"quadril_d": Vector3(-1.08, 0.14, 0.08),
			"joelho_e": Vector3(1.15, 0, 0), "joelho_d": Vector3(1.25, 0, 0),
			"bacia": Vector3(-0.95, 0.06, 0.04)},
			Vector3(0.08, -0.54, -0.10)],
		[0.72, deitado, Vector3(0.10, -0.58, -0.14)],
		[0.88, {"bacia": Vector3(-1.44, 0, 0), "tronco": Vector3(-0.06, 0, 0),
			"cabeca": Vector3(0.34, 0.18, 0.04),
			"ombro_e": Vector3(0.12, 0, -0.26), "ombro_d": Vector3(-0.42, 0, 0.40),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-1.28, -0.45, 0),
			"quadril_e": Vector3(-0.08, 0, -0.06), "quadril_d": Vector3(-0.34, 0.12, 0.09),
			"joelho_e": Vector3(0.12, 0, 0), "joelho_d": Vector3(0.52, 0, 0),
			"tornozelo_e": Vector3(0.38, 0, 0), "tornozelo_d": Vector3(0.32, 0, 0)},
			Vector3(0.10, -0.595, -0.14)],
		[1.0, deitado, Vector3(0.10, -0.58, -0.14)]]}
	d["levantar_cama"] = {"dur": 2.3, "quadros": [
		[0.0, deitado, Vector3(0.10, -0.58, -0.14)],
		[0.16, {"bacia": Vector3(-1.28, -0.10, 0.06),
			"tronco": Vector3(-0.02, -0.08, 0.10),
			"cabeca": Vector3(0.30, 0.05, 0.05),
			# Rola pro lado e apoia o cotovelo antes de sentar.
			"ombro_e": Vector3(0.42, 0, -0.40),
			"ombro_d": Vector3(-0.40, 0, 0.38),
			"cotovelo_e": Vector3(-0.85, 0, 0),
			"cotovelo_d": Vector3(-0.90, -0.3, 0),
			"quadril_e": Vector3(-0.42, -0.08, -0.06),
			"quadril_d": Vector3(-0.58, 0.12, 0.08),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.80, 0, 0)},
			Vector3(0.08, -0.56, -0.10)],
		[0.32, {"bacia": Vector3(-0.62, -0.08, 0), "tronco": Vector3(0.30, -0.12, 0),
			"cabeca": Vector3(0.22, 0, 0),
			"ombro_e": Vector3(0.62, 0, -0.42), "ombro_d": Vector3(-0.35, 0, 0.35),
			"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.70, -0.2, 0),
			"quadril_e": Vector3(-0.85, -0.08, -0.06), "quadril_d": Vector3(-0.75, 0.10, 0.06),
			"joelho_e": Vector3(0.80, 0, 0), "joelho_d": Vector3(0.92, 0, 0)},
			Vector3(0.04, -0.52, -0.06)],
		[0.58, sent_mesa, Vector3(0, -0.44, 0)],
		[0.70, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(-0.04, 0, 0),
			# Sentado na borda, maos ao lado do corpo no colchao.
			"ombro_e": Vector3(0.34, 0, -0.40),
			"ombro_d": Vector3(0.34, 0, 0.40),
			"cotovelo_e": Vector3(-0.20, 0, 0),
			"cotovelo_d": Vector3(-0.20, 0, 0),
			"pulso_e": Vector3(0.50, 0, 0), "pulso_d": Vector3(0.50, 0, 0),
			"quadril_e": Vector3(-1.42, -0.08, -0.05),
			"quadril_d": Vector3(-1.36, 0.08, 0.05),
			"joelho_e": Vector3(1.44, 0, 0), "joelho_d": Vector3(1.50, 0, 0),
			"bacia": Vector3(-0.02, 0, 0)}, Vector3(0, -0.43, 0.01)],
		[0.82, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(0.30, 0, -0.26), "ombro_d": Vector3(0.30, 0, 0.26),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.52, -0.04, -0.03), "quadril_d": Vector3(-0.48, 0.04, 0.03),
			"joelho_e": Vector3(0.72, 0, 0), "joelho_d": Vector3(0.76, 0, 0),
			"bacia": Vector3(0.12, 0, 0)}, Vector3(0, -0.18, 0.04)],
		[1.0, pe, Vector3(0, 0, 0.06)]]}
	# --- mesa / objetos
	d["comer"] = {"dur": 3.15, "loop": true, "boca": "mastigar", "quadros": [
		[0.0, {"tronco": Vector3(0.12, 0, 0), "cabeca": Vector3(0.12, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.52, 0.08, 0.22),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-0.72, -0.22, 0),
			"pulso_d": Vector3(-0.32, 0, 0)}, z],
		[0.12, {"tronco": Vector3(0.18, 0, 0.01), "cabeca": Vector3(0.18, -0.02, 0),
			"ombro_e": Vector3(-0.40, -0.015, -0.31), "ombro_d": Vector3(-0.60, 0.10, 0.24),
			"cotovelo_e": Vector3(-1.16, 0.46, 0), "cotovelo_d": Vector3(-0.88, -0.26, 0),
			"pulso_e": Vector3(-0.06, 0.02, 0), "pulso_d": Vector3(-0.48, 0, 0)}, Vector3(0, -0.006, 0)],
		[0.28, {"tronco": Vector3(0.20, 0, 0.015), "cabeca": Vector3(0.26, -0.015, 0.015),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.44, 0.06, 0.18),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-1.72, -0.32, 0),
			"pulso_d": Vector3(-0.22, 0, 0)}, Vector3(0, -0.010, 0.005)],
		[0.39, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.30, -0.01, 0.01),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.40, 0.05, 0.16),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-2.22, -0.34, 0),
			"pulso_d": Vector3(0.08, 0, 0)}, Vector3(0, -0.006, 0.008)],
		[0.52, {"tronco": Vector3(0.13, 0, 0), "cabeca": Vector3(0.22, 0.015, 0),
			"ombro_e": Vector3(-0.42, -0.01, -0.32), "ombro_d": Vector3(-0.45, 0.06, 0.18),
			"cotovelo_e": Vector3(-1.14, 0.45, 0), "cotovelo_d": Vector3(-1.88, -0.30, 0),
			"pulso_e": Vector3(-0.08, 0.02, 0), "pulso_d": Vector3(-0.12, 0, 0)}, Vector3(0, 0.002, 0.006)],
		[0.68, {"tronco": Vector3(0.10, 0, -0.005), "cabeca": Vector3(0.08, 0.035, -0.01),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.52, 0.08, 0.22),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-1.18, -0.27, 0),
			"pulso_d": Vector3(-0.38, 0, 0)}, Vector3(0, 0.004, 0)],
		[0.84, {"tronco": Vector3(0.11, 0, 0), "cabeca": Vector3(0.02, 0.02, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.54, 0.08, 0.23),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-0.82, -0.24, 0),
			"pulso_d": Vector3(-0.34, 0, 0)}, z],
		[1.0, {"tronco": Vector3(0.12, 0, 0), "cabeca": Vector3(0.12, 0, 0),
			"ombro_e": Vector3(-0.38, 0, -0.30), "ombro_d": Vector3(-0.52, 0.08, 0.22),
			"cotovelo_e": Vector3(-1.20, 0.48, 0), "cotovelo_d": Vector3(-0.72, -0.22, 0),
			"pulso_d": Vector3(-0.32, 0, 0)}, z]]}
	d["beber"] = {"dur": 3.4, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.08, 0, 0), "cabeca": Vector3(0.04, 0, 0),
			"ombro_d": Vector3(-0.42, 0, 0.24), "cotovelo_d": Vector3(-1.02, -0.20, 0),
			"pulso_d": Vector3(-0.18, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)}, z],
		[0.16, {"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(0.02, 0, 0),
			"ombro_d": Vector3(-0.50, 0, 0.26), "cotovelo_d": Vector3(-1.38, -0.22, 0),
			"pulso_d": Vector3(0.05, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.004, 0)],
		[0.32, {"tronco": Vector3(0.06, 0, 0), "cabeca": Vector3(-0.18, 0, 0.025),
			"ombro_d": Vector3(-0.54, 0, 0.28), "cotovelo_d": Vector3(-2.02, -0.24, 0),
			"pulso_d": Vector3(0.28, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.007, 0)],
		[0.48, {"tronco": Vector3(0.025, 0, 0), "cabeca": Vector3(-0.31, 0.015, 0.055),
			"ombro_d": Vector3(-0.56, 0, 0.29), "cotovelo_d": Vector3(-2.34, -0.23, 0),
			"pulso_d": Vector3(0.44, 0.015, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.010, 0)],
		[0.62, {"tronco": Vector3(0.03, 0, 0), "cabeca": Vector3(-0.30, 0, 0.04),
			"ombro_d": Vector3(-0.57, 0, 0.30), "cotovelo_d": Vector3(-2.36, -0.25, 0),
			"pulso_d": Vector3(0.46, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.009, 0)],
		[0.78, {"tronco": Vector3(0.06, 0, 0), "cabeca": Vector3(-0.08, 0, 0.015),
			"ombro_d": Vector3(-0.50, 0, 0.27), "cotovelo_d": Vector3(-1.72, -0.22, 0),
			"pulso_d": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)},
			Vector3(0, 0.004, 0)],
		[0.90, {"tronco": Vector3(0.08, 0, 0), "cabeca": Vector3(0.015, 0, 0),
			"ombro_d": Vector3(-0.43, 0, 0.24), "cotovelo_d": Vector3(-1.12, -0.20, 0),
			"pulso_d": Vector3(-0.12, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)}, z],
		[1.0, {"tronco": Vector3(0.08, 0, 0), "cabeca": Vector3(0.04, 0, 0),
			"ombro_d": Vector3(-0.42, 0, 0.24), "cotovelo_d": Vector3(-1.02, -0.20, 0),
			"pulso_d": Vector3(-0.18, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.30), "cotovelo_e": Vector3(-1.2, 0.5, 0)}, z]]}
	d["desligar_tv"] = {"dur": 1.6, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.05, -0.08, 0), "cabeca": Vector3(-0.05, -0.05, 0),
			"ombro_d": Vector3(-0.95, 0.08, 0.18), "cotovelo_d": Vector3(-0.28, 0, 0),
			"pulso_d": Vector3(-0.30, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.004, 0.01)],
		[0.45, {"tronco": Vector3(0.06, -0.08, 0), "cabeca": Vector3(-0.04, -0.05, 0),
			"ombro_d": Vector3(-0.98, 0.08, 0.18), "cotovelo_d": Vector3(-0.24, 0, 0),
			"pulso_d": Vector3(-0.62, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.002, 0.015)],
		[0.72, {"tronco": Vector3(0.04, 0.10, 0), "cabeca": Vector3(0.06, 0.22, 0),
			"ombro_d": Vector3(-0.45, 0, 0.22), "cotovelo_d": Vector3(-0.85, 0, 0),
			"pulso_d": Vector3(-0.2, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.30, 0, 0)}, z],
		[1.0, pe, z]]}
	d["mexer_celular"] = {"dur": 4.0, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.14, 0, 0), "cabeca": Vector3(0.40, 0.04, 0),
			"ombro_e": Vector3(-0.52, -0.18, -0.16), "ombro_d": Vector3(-0.52, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.22, 0.28, 0), "cotovelo_d": Vector3(-1.22, -0.28, 0),
			"pulso_e": Vector3(-0.30, 0, 0), "pulso_d": Vector3(-0.42, 0, 0)}, z],
		[0.14, {"tronco": Vector3(0.16, 0, 0.005), "cabeca": Vector3(0.43, 0.02, 0),
			"ombro_e": Vector3(-0.53, -0.18, -0.16), "ombro_d": Vector3(-0.51, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.24, 0.28, 0), "cotovelo_d": Vector3(-1.20, -0.28, 0),
			"pulso_e": Vector3(-0.43, 0, 0), "pulso_d": Vector3(-0.28, 0, 0)}, z],
		[0.29, {"tronco": Vector3(0.14, 0.01, 0), "cabeca": Vector3(0.39, 0.07, -0.015),
			"ombro_e": Vector3(-0.51, -0.18, -0.16), "ombro_d": Vector3(-0.53, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.20, 0.28, 0), "cotovelo_d": Vector3(-1.24, -0.28, 0),
			"pulso_e": Vector3(-0.31, 0, 0), "pulso_d": Vector3(-0.48, 0, 0)}, z],
		[0.43, {"tronco": Vector3(0.13, 0, -0.005), "cabeca": Vector3(0.35, 0.12, -0.025),
			"ombro_e": Vector3(-0.52, -0.18, -0.16), "ombro_d": Vector3(-0.52, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.22, 0.28, 0), "cotovelo_d": Vector3(-1.22, -0.28, 0),
			"pulso_e": Vector3(-0.39, 0, 0), "pulso_d": Vector3(-0.34, 0, 0)}, z],
		[0.58, {"tronco": Vector3(0.15, 0, 0), "cabeca": Vector3(0.42, 0.015, 0.01),
			"ombro_e": Vector3(-0.54, -0.19, -0.17), "ombro_d": Vector3(-0.50, 0.17, 0.15),
			"cotovelo_e": Vector3(-1.26, 0.30, 0), "cotovelo_d": Vector3(-1.18, -0.26, 0),
			"pulso_e": Vector3(-0.46, 0, 0), "pulso_d": Vector3(-0.29, 0, 0)}, z],
		[0.73, {"tronco": Vector3(0.13, -0.01, 0), "cabeca": Vector3(0.37, 0.08, -0.015),
			"ombro_e": Vector3(-0.51, -0.18, -0.16), "ombro_d": Vector3(-0.53, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.20, 0.28, 0), "cotovelo_d": Vector3(-1.24, -0.28, 0),
			"pulso_e": Vector3(-0.32, 0, 0), "pulso_d": Vector3(-0.49, 0, 0)}, z],
		[0.88, {"tronco": Vector3(0.15, 0, 0), "cabeca": Vector3(0.41, 0.035, 0),
			"ombro_e": Vector3(-0.52, -0.18, -0.16), "ombro_d": Vector3(-0.52, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.22, 0.28, 0), "cotovelo_d": Vector3(-1.22, -0.28, 0),
			"pulso_e": Vector3(-0.35, 0, 0), "pulso_d": Vector3(-0.40, 0, 0)}, z],
		[1.0, {"tronco": Vector3(0.14, 0, 0), "cabeca": Vector3(0.40, 0.04, 0),
			"ombro_e": Vector3(-0.52, -0.18, -0.16), "ombro_d": Vector3(-0.52, 0.18, 0.16),
			"cotovelo_e": Vector3(-1.22, 0.28, 0), "cotovelo_d": Vector3(-1.22, -0.28, 0),
			"pulso_e": Vector3(-0.30, 0, 0), "pulso_d": Vector3(-0.42, 0, 0)}, z]]}
	d["digitar"] = {"dur": 1.4, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.28, 0, 0),
			"ombro_e": Vector3(-0.58, -0.12, -0.24), "ombro_d": Vector3(-0.58, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.05, 0.18, 0), "cotovelo_d": Vector3(-1.05, -0.18, 0),
			"pulso_e": Vector3(-0.55, 0, 0), "pulso_d": Vector3(-0.30, 0, 0)}, z],
		[0.25, {"tronco": Vector3(0.17, 0.01, 0), "cabeca": Vector3(0.30, 0.04, 0),
			"ombro_e": Vector3(-0.59, -0.12, -0.24), "ombro_d": Vector3(-0.57, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.03, 0.18, 0), "cotovelo_d": Vector3(-1.07, -0.18, 0),
			"pulso_e": Vector3(-0.28, 0, 0), "pulso_d": Vector3(-0.58, 0, 0)},
			Vector3(0, -0.003, 0)],
		[0.5, {"tronco": Vector3(0.16, -0.01, 0), "cabeca": Vector3(0.27, -0.03, 0),
			"ombro_e": Vector3(-0.57, -0.12, -0.24), "ombro_d": Vector3(-0.59, 0.12, 0.24),
			"cotovelo_e": Vector3(-1.07, 0.18, 0), "cotovelo_d": Vector3(-1.03, -0.18, 0),
			"pulso_e": Vector3(-0.58, 0, 0), "pulso_d": Vector3(-0.32, 0, 0)}, z],
		[0.75, {"tronco": Vector3(0.18, 0, 0), "cabeca": Vector3(0.24, 0, 0),
			"ombro_e": Vector3(-0.60, -0.14, -0.26), "ombro_d": Vector3(-0.56, 0.10, 0.22),
			"cotovelo_e": Vector3(-1.10, 0.20, 0), "cotovelo_d": Vector3(-1.00, -0.16, 0),
			"pulso_e": Vector3(-0.36, 0, 0), "pulso_d": Vector3(-0.52, 0, 0)},
			Vector3(0, -0.004, 0)],
		[1.0, {}, z]]}
	(d["digitar"]["quadros"] as Array)[4][1] = (d["digitar"]["quadros"] as Array)[0][1]
	d["abrir_porta"] = {"dur": 2.0, "quadros": [
		[0.0, pe, z],
		[0.28, {"tronco": Vector3(0.08, -0.10, 0), "cabeca": Vector3(0.10, -0.08, 0),
			"ombro_d": Vector3(-0.92, 0.10, 0.16), "cotovelo_d": Vector3(-0.22, 0, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(0.05, 0, -0.13), "cotovelo_e": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.18, 0, -0.03), "joelho_e": Vector3(0.22, 0, 0)},
			Vector3(0, -0.01, 0.03)],
		[0.48, {"tronco": Vector3(0.10, -0.16, 0), "cabeca": Vector3(0.08, -0.10, 0),
			"ombro_d": Vector3(-0.95, 0.12, 0.18), "cotovelo_d": Vector3(-0.30, 0, 0),
			"pulso_d": Vector3(-0.15, -0.85, 0),
			"ombro_e": Vector3(0.08, 0, -0.14), "cotovelo_e": Vector3(-0.34, 0, 0),
			"quadril_e": Vector3(-0.22, 0, -0.03), "joelho_e": Vector3(0.28, 0, 0)},
			Vector3(0, -0.014, 0.04)],
		[0.78, {"tronco": Vector3(0.14, 0.14, 0), "cabeca": Vector3(0.02, 0.10, 0),
			"ombro_d": Vector3(-0.70, -0.25, 0.42), "cotovelo_d": Vector3(-0.55, 0, 0),
			"pulso_d": Vector3(-0.15, -0.3, 0),
			"ombro_e": Vector3(-0.18, 0, -0.16), "cotovelo_e": Vector3(-0.42, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.03), "quadril_d": Vector3(0.22, 0, 0.03),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0.02, -0.01, 0.14)],
		[1.0, pe, Vector3(0.02, 0, 0.20)]]}
	# --- interação com gente
	d["abracar"] = {"dur": 3.1, "segura": true, "quadros": [
		# Antecipacao: o peito abre antes dos bracos; a cabeca procura
		# o outro personagem, sem saltar direto para a pose de contato.
		[0.0, pe, z],
		[0.14, {"tronco": Vector3(0.045, 0, -0.015), "cabeca": Vector3(-0.015, 0.08, 0.025),
			"ombro_e": Vector3(-0.42, -0.10, -0.26), "ombro_d": Vector3(-0.50, 0.12, 0.30),
			"cotovelo_e": Vector3(-0.56, 0.16, 0), "cotovelo_d": Vector3(-0.60, -0.18, 0),
			"quadril_e": Vector3(-0.035, 0, -0.012)},
			Vector3(0, 0.004, 0.015)],
		# Abertura dos bracos: cotovelos ficam flexionados para envolver,
		# em vez de formar uma cruz rigida.
		[0.34, {"tronco": Vector3(0.09, 0.015, 0.015), "cabeca": Vector3(0.035, 0.16, 0.06),
			"ombro_e": Vector3(-0.78, -0.30, -0.48), "ombro_d": Vector3(-0.76, 0.30, 0.48),
			"cotovelo_e": Vector3(-0.78, 0.52, 0), "cotovelo_d": Vector3(-0.74, -0.54, 0),
			"pulso_e": Vector3(-0.16, 0, 0), "pulso_d": Vector3(-0.14, 0, 0)},
			Vector3(0, 0.008, 0.045)],
		# Contato: o tronco avanca um pouco depois dos bracos, absorvendo
		# o encontro. Os lados nao sao perfeitamente espelhados.
		[0.54, {"tronco": Vector3(0.17, 0.035, 0.035), "cabeca": Vector3(0.12, 0.28, 0.12),
			"ombro_e": Vector3(-0.88, -0.48, -0.38), "ombro_d": Vector3(-0.70, 0.52, 0.42),
			"cotovelo_e": Vector3(-1.02, 0.78, 0), "cotovelo_d": Vector3(-0.88, -0.88, 0),
			"pulso_e": Vector3(-0.22, 0, 0), "pulso_d": Vector3(-0.18, 0, 0)},
			Vector3(0, -0.012, 0.095)],
		# Acomodacao do abraco: pequena mudanca de peso e cabeca
		# descansa; nao fica congelado na mesma silhueta.
		[0.70, {"tronco": Vector3(0.155, 0.025, 0.045), "cabeca": Vector3(0.085, 0.31, 0.13),
			"ombro_e": Vector3(-0.82, -0.52, -0.34), "ombro_d": Vector3(-0.68, 0.56, 0.40),
			"cotovelo_e": Vector3(-1.08, 0.82, 0), "cotovelo_d": Vector3(-0.82, -0.94, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.20, 0, 0),
			"quadril_e": Vector3(-0.20, 0.012, -0.025), "quadril_d": Vector3(0.08, -0.008, 0.018)},
			Vector3(0, -0.006, 0.105)],
		# Pequeno aperto e relaxamento dos ombros durante a pausa.
		[0.84, {"tronco": Vector3(0.17, 0.03, 0.04), "cabeca": Vector3(0.10, 0.29, 0.12),
			"ombro_e": Vector3(-0.86, -0.50, -0.36), "ombro_d": Vector3(-0.72, 0.54, 0.42),
			"cotovelo_e": Vector3(-1.04, 0.80, 0), "cotovelo_d": Vector3(-0.86, -0.91, 0),
			"pulso_e": Vector3(-0.20, 0, 0), "pulso_d": Vector3(-0.18, 0, 0)},
			Vector3(0, -0.009, 0.10)],
		# Saida: os bracos aliviam antes do tronco recuar.
		[0.94, {"tronco": Vector3(0.08, 0.01, 0.015), "cabeca": Vector3(0.035, 0.12, 0.045),
			"ombro_e": Vector3(-0.52, -0.16, -0.28), "ombro_d": Vector3(-0.54, 0.18, 0.28),
			"cotovelo_e": Vector3(-0.52, 0.20, 0), "cotovelo_d": Vector3(-0.50, -0.20, 0)},
			Vector3(0, 0.004, 0.025)],
		[1.0, pe, z]]}
	d["tapinha_ombro"] = {"dur": 2.15, "quadros": [
		# Olhar e inclinacao do tronco antecipam o gesto.
		[0.0, pe, z],
		[0.16, {"tronco": Vector3(0.035, 0.12, 0), "cabeca": Vector3(0.015, 0.22, 0),
			"ombro_d": Vector3(-0.62, 0.22, 0.28), "cotovelo_d": Vector3(-0.48, -0.22, 0),
			"pulso_d": Vector3(-0.12, 0, 0),
			"ombro_e": Vector3(0.01, 0, -0.10), "cotovelo_e": Vector3(-0.26, 0, 0)},
			Vector3(0, 0.004, 0.015)],
		# Elevacao e extensao gradual do braco, sem teleporte.
		[0.34, {"tronco": Vector3(0.055, 0.16, 0), "cabeca": Vector3(0.025, 0.27, 0),
			"ombro_d": Vector3(-0.90, 0.32, 0.34), "cotovelo_d": Vector3(-0.58, -0.28, 0),
			"pulso_d": Vector3(-0.18, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, 0.006, 0.025)],
		# Contato breve: punho amortece e ombro cede alguns graus.
		[0.48, {"tronco": Vector3(0.060, 0.15, 0), "cabeca": Vector3(0.030, 0.25, 0),
			"ombro_d": Vector3(-0.94, 0.34, 0.34), "cotovelo_d": Vector3(-0.46, -0.28, 0),
			"pulso_d": Vector3(-0.40, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, -0.006, 0.030)],
		# A mao permanece um instante no ombro: contato com pausa,
		# nao uma oscilacao continua de braco.
		[0.60, {"tronco": Vector3(0.055, 0.15, 0), "cabeca": Vector3(0.025, 0.27, 0),
			"ombro_d": Vector3(-0.98, 0.36, 0.37), "cotovelo_d": Vector3(-0.46, -0.29, 0),
			"pulso_d": Vector3(-0.44, 0, 0),
			"ombro_e": Vector3(0.02, 0, -0.12), "cotovelo_e": Vector3(-0.28, 0, 0)},
			Vector3(0, -0.003, 0.03)],
		# Recuo do pulso antes do cotovelo e do ombro.
		[0.76, {"tronco": Vector3(0.04, 0.10, 0), "cabeca": Vector3(0.015, 0.19, 0),
			"ombro_d": Vector3(-0.72, 0.25, 0.30), "cotovelo_d": Vector3(-0.54, -0.25, 0),
			"pulso_d": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(0.01, 0, -0.10), "cotovelo_e": Vector3(-0.26, 0, 0)},
			Vector3(0, 0.004, 0.018)],
		[0.90, {"tronco": Vector3(0.015, 0.035, 0), "cabeca": Vector3(0.005, 0.06, 0),
			"ombro_d": Vector3(-0.18, 0.06, 0.12), "cotovelo_d": Vector3(-0.30, -0.08, 0),
			"pulso_d": Vector3(-0.02, 0, 0)}, Vector3(0, 0.002, 0.005)],
		[1.0, pe, z]]}
	d["chamar"] = {"dur": 2.4, "loop": true, "boca": "chamar", "quadros": [
		[0.0, {"tronco": Vector3(-0.04, -0.25, 0), "cabeca": Vector3(-0.10, -0.42, 0),
			"ombro_e": Vector3(-0.85, -0.35, -0.30), "ombro_d": Vector3(-0.85, 0.35, 0.30),
			"cotovelo_e": Vector3(-2.15, 0.55, 0), "cotovelo_d": Vector3(-2.15, -0.55, 0)},
			Vector3(0, 0.01, 0)],
		[0.35, {"tronco": Vector3(-0.02, 0.05, 0), "cabeca": Vector3(-0.08, 0.08, 0),
			"ombro_e": Vector3(-0.88, -0.36, -0.32), "ombro_d": Vector3(-0.88, 0.36, 0.32),
			"cotovelo_e": Vector3(-2.22, 0.58, 0), "cotovelo_d": Vector3(-2.22, -0.58, 0)},
			Vector3(0, 0.016, 0)],
		[0.65, {"tronco": Vector3(-0.04, 0.28, 0), "cabeca": Vector3(-0.10, 0.45, 0),
			"ombro_e": Vector3(-0.85, -0.35, -0.30), "ombro_d": Vector3(-0.85, 0.35, 0.30),
			"cotovelo_e": Vector3(-2.15, 0.55, 0), "cotovelo_d": Vector3(-2.15, -0.55, 0)},
			Vector3(0, 0.01, 0)],
		[0.85, {"tronco": Vector3(0.02, 0.10, 0), "cabeca": Vector3(0.02, 0.15, 0),
			"ombro_e": Vector3(-0.55, -0.2, -0.35), "ombro_d": Vector3(-0.55, 0.2, 0.35),
			"cotovelo_e": Vector3(-1.55, 0.4, 0), "cotovelo_d": Vector3(-1.55, -0.4, 0)},
			Vector3(0, -0.004, 0)],
		[1.0, {}, z]]}
	(d["chamar"]["quadros"] as Array)[4][1] = (d["chamar"]["quadros"] as Array)[0][1]
	(d["chamar"]["quadros"] as Array)[4][2] = (d["chamar"]["quadros"] as Array)[0][2]
	# --- sobrevivência / esforço
	d["rastejar"] = {"dur": 1.9, "loop": true, "quadros": [
		[0.0, {"bacia": Vector3(0.85, 0.10, 0.06), "tronco": Vector3(0.55, -0.14, 0.08),
			"cabeca": Vector3(-0.55, 0.18, 0),
			"ombro_e": Vector3(-1.65, 0, -0.30), "ombro_d": Vector3(-0.35, 0, 0.48),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-1.45, -0.3, 0),
			"quadril_e": Vector3(0.55, 0, -0.14), "quadril_d": Vector3(-0.75, 0.15, 0.18),
			"joelho_e": Vector3(0.35, 0, 0), "joelho_d": Vector3(1.25, 0, 0)},
			Vector3(0.02, -0.66, 0)],
		[0.5, {"bacia": Vector3(0.85, -0.10, -0.06), "tronco": Vector3(0.55, 0.14, -0.08),
			"cabeca": Vector3(-0.55, -0.18, 0),
			"ombro_e": Vector3(-0.35, 0, -0.48), "ombro_d": Vector3(-1.65, 0, 0.30),
			"cotovelo_e": Vector3(-1.45, 0.3, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.75, -0.15, -0.18), "quadril_d": Vector3(0.55, 0, 0.14),
			"joelho_e": Vector3(1.25, 0, 0), "joelho_d": Vector3(0.35, 0, 0)},
			Vector3(-0.02, -0.63, 0.04)],
		[1.0, {}, z]]}
	(d["rastejar"]["quadros"] as Array)[2][1] = (d["rastejar"]["quadros"] as Array)[0][1]
	(d["rastejar"]["quadros"] as Array)[2][2] = (d["rastejar"]["quadros"] as Array)[0][2]
	d["tossir"] = {"dur": 1.7, "loop": true, "boca": "tossir", "quadros": [
		[0.0, {"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(0.14, 0, 0),
			"ombro_d": Vector3(-0.55, 0.15, 0.22), "cotovelo_d": Vector3(-1.65, -0.35, 0),
			"ombro_e": Vector3(-0.15, 0, -0.24), "cotovelo_e": Vector3(-0.75, 0.2, 0)},
			Vector3(0, -0.01, 0)],
		[0.22, {"tronco": Vector3(0.42, 0, 0.03), "cabeca": Vector3(0.38, 0, 0),
			"ombro_d": Vector3(-0.62, 0.18, 0.24), "cotovelo_d": Vector3(-2.25, -0.40, 0),
			"ombro_e": Vector3(-0.35, 0, -0.30), "cotovelo_e": Vector3(-1.05, 0.25, 0)},
			Vector3(0, -0.045, 0.02)],
		[0.40, {"tronco": Vector3(0.30, 0, 0.02), "cabeca": Vector3(0.28, 0, 0),
			"ombro_d": Vector3(-0.58, 0.16, 0.23), "cotovelo_d": Vector3(-2.05, -0.38, 0),
			"ombro_e": Vector3(-0.25, 0, -0.27), "cotovelo_e": Vector3(-0.90, 0.22, 0)},
			Vector3(0, -0.03, 0.01)],
		[0.58, {"tronco": Vector3(0.46, 0, 0.04), "cabeca": Vector3(0.42, 0, 0),
			"ombro_d": Vector3(-0.64, 0.18, 0.25), "cotovelo_d": Vector3(-2.32, -0.42, 0),
			"ombro_e": Vector3(-0.38, 0, -0.32), "cotovelo_e": Vector3(-1.12, 0.26, 0)},
			Vector3(0, -0.052, 0.025)],
		[0.85, {"tronco": Vector3(0.16, 0, 0), "cabeca": Vector3(0.20, 0.08, 0),
			"ombro_d": Vector3(-0.50, 0.12, 0.20), "cotovelo_d": Vector3(-1.45, -0.3, 0),
			"ombro_e": Vector3(-0.18, 0, -0.25), "cotovelo_e": Vector3(-0.82, 0.2, 0)},
			Vector3(0, -0.016, 0)],
		[1.0, {}, z]]}
	(d["tossir"]["quadros"] as Array)[5][1] = (d["tossir"]["quadros"] as Array)[0][1]
	(d["tossir"]["quadros"] as Array)[5][2] = (d["tossir"]["quadros"] as Array)[0][2]
	d["empurrar"] = {"dur": 1.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.48, 0, 0), "cabeca": Vector3(-0.28, 0, 0),
			"ombro_e": Vector3(-1.28, -0.10, -0.26), "ombro_d": Vector3(-1.28, 0.10, 0.26),
			"cotovelo_e": Vector3(-0.22, 0, 0), "cotovelo_d": Vector3(-0.22, 0, 0),
			"quadril_e": Vector3(-0.72, 0, -0.05), "quadril_d": Vector3(0.48, 0, 0.05),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.28, 0, 0),
			"bacia": Vector3(0.18, 0, 0)}, Vector3(0, -0.07, 0.02)],
		[0.5, {"tronco": Vector3(0.54, 0.04, 0.02), "cabeca": Vector3(-0.32, 0, 0),
			"ombro_e": Vector3(-1.34, -0.10, -0.28), "ombro_d": Vector3(-1.30, 0.10, 0.27),
			"cotovelo_e": Vector3(-0.14, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(0.42, 0, -0.05), "quadril_d": Vector3(-0.68, 0, 0.05),
			"joelho_e": Vector3(0.32, 0, 0), "joelho_d": Vector3(0.80, 0, 0),
			"bacia": Vector3(0.20, 0.04, 0)}, Vector3(0.015, -0.085, 0.05)],
		[1.0, {}, z]]}
	(d["empurrar"]["quadros"] as Array)[2][1] = (d["empurrar"]["quadros"] as Array)[0][1]
	(d["empurrar"]["quadros"] as Array)[2][2] = (d["empurrar"]["quadros"] as Array)[0][2]
	d["puxar"] = {"dur": 1.7, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(-0.18, 0, 0), "cabeca": Vector3(0.10, 0, 0),
			"ombro_e": Vector3(-1.05, -0.12, -0.28), "ombro_d": Vector3(-1.05, 0.12, 0.28),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.05), "quadril_d": Vector3(0.35, 0, 0.05),
			"joelho_e": Vector3(0.70, 0, 0), "joelho_d": Vector3(0.25, 0, 0),
			"bacia": Vector3(-0.08, 0, 0)}, Vector3(0, -0.05, -0.02)],
		[0.45, {"tronco": Vector3(-0.34, -0.05, -0.03), "cabeca": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.55, -0.25, -0.38), "ombro_d": Vector3(-0.55, 0.25, 0.38),
			"cotovelo_e": Vector3(-1.65, 0.3, 0), "cotovelo_d": Vector3(-1.65, -0.3, 0),
			"quadril_e": Vector3(0.30, 0, -0.05), "quadril_d": Vector3(-0.50, 0, 0.05),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.65, 0, 0),
			"bacia": Vector3(-0.14, -0.04, 0)}, Vector3(-0.015, -0.075, -0.06)],
		[1.0, {}, z]]}
	(d["puxar"]["quadros"] as Array)[2][1] = (d["puxar"]["quadros"] as Array)[0][1]
	(d["puxar"]["quadros"] as Array)[2][2] = (d["puxar"]["quadros"] as Array)[0][2]
	d["subir_corda"] = {"dur": 1.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(-0.10, 0.08, 0.04), "cabeca": Vector3(-0.38, 0, 0),
			"ombro_e": Vector3(-2.85, 0, -0.18), "ombro_d": Vector3(-1.55, 0, 0.30),
			"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-1.75, -0.2, 0),
			"quadril_e": Vector3(-1.15, -0.12, -0.16), "quadril_d": Vector3(-0.85, 0.18, 0.20),
			"joelho_e": Vector3(1.65, 0, 0), "joelho_d": Vector3(1.95, 0, 0)},
			Vector3(0.01, 0.05, 0)],
		[0.5, {"tronco": Vector3(-0.08, -0.08, -0.04), "cabeca": Vector3(-0.40, 0, 0),
			"ombro_e": Vector3(-1.55, 0, -0.30), "ombro_d": Vector3(-2.85, 0, 0.18),
			"cotovelo_e": Vector3(-1.75, 0.2, 0), "cotovelo_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.85, -0.18, -0.20), "quadril_d": Vector3(-1.15, 0.12, 0.16),
			"joelho_e": Vector3(1.95, 0, 0), "joelho_d": Vector3(1.65, 0, 0)},
			Vector3(-0.01, 0.10, 0)],
		[1.0, {}, z]]}
	(d["subir_corda"]["quadros"] as Array)[2][1] = (d["subir_corda"]["quadros"] as Array)[0][1]
	(d["subir_corda"]["quadros"] as Array)[2][2] = (d["subir_corda"]["quadros"] as Array)[0][2]
	d["passar_apertado"] = {"dur": 1.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, 1.15, 0.06), "cabeca": Vector3(0.02, -0.85, 0),
			"bacia": Vector3(0.02, 1.05, 0),
			"ombro_e": Vector3(-0.25, 0, -0.06), "ombro_d": Vector3(0.28, 0, 0.06),
			"cotovelo_e": Vector3(-0.55, 0, 0), "cotovelo_d": Vector3(-0.40, 0, 0),
			"quadril_e": Vector3(-0.35, 0.9, -0.05), "quadril_d": Vector3(0.12, 0.9, 0.05),
			"joelho_e": Vector3(0.45, 0, 0), "joelho_d": Vector3(0.22, 0, 0)},
			Vector3(0.05, -0.02, 0)],
		[0.5, {"tronco": Vector3(0.12, 1.22, -0.04), "cabeca": Vector3(0.04, -0.92, 0),
			"bacia": Vector3(0.02, 1.12, 0),
			"ombro_e": Vector3(0.24, 0, -0.06), "ombro_d": Vector3(-0.28, 0, 0.06),
			"cotovelo_e": Vector3(-0.42, 0, 0), "cotovelo_d": Vector3(-0.58, 0, 0),
			"quadril_e": Vector3(0.10, 0.95, -0.05), "quadril_d": Vector3(-0.38, 0.95, 0.05),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.48, 0, 0)},
			Vector3(0.11, -0.03, 0)],
		[1.0, {}, z]]}
	(d["passar_apertado"]["quadros"] as Array)[2][1] = (d["passar_apertado"]["quadros"] as Array)[0][1]
	(d["passar_apertado"]["quadros"] as Array)[2][2] = (d["passar_apertado"]["quadros"] as Array)[0][2]
	d["mirar_arma"] = {"dur": 1.1, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.55, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"bacia": Vector3(0.03, -0.18, 0),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)],
		[0.80, {"tronco": Vector3(0.11, -0.23, 0.03), "cabeca": Vector3(0.07, 0.19, -0.05),
			"bacia": Vector3(0.03, -0.19, 0),
			"ombro_e": Vector3(-1.44, -0.29, -0.18), "ombro_d": Vector3(-1.32, 0.31, 0.35),
			"cotovelo_e": Vector3(-0.14, 0.30, 0), "cotovelo_d": Vector3(-0.70, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.39, 0.12, -0.06), "quadril_d": Vector3(0.29, -0.10, 0.07),
			"joelho_e": Vector3(0.44, 0, 0), "joelho_d": Vector3(0.31, 0, 0)},
			Vector3(0.004, -0.038, 0.02)],
		[1.0, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"bacia": Vector3(0.03, -0.18, 0),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"pulso_e": Vector3(-0.18, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)]]}
	d["abaixar_arma"] = {"dur": 1.2, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.22, 0.03), "cabeca": Vector3(0.06, 0.18, -0.05),
			"ombro_e": Vector3(-1.42, -0.28, -0.18), "ombro_d": Vector3(-1.30, 0.30, 0.34),
			"cotovelo_e": Vector3(-0.16, 0.30, 0), "cotovelo_d": Vector3(-0.72, -0.45, 0),
			"quadril_e": Vector3(-0.38, 0.12, -0.06), "quadril_d": Vector3(0.28, -0.10, 0.07),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.30, 0, 0)},
			Vector3(0, -0.035, 0.02)],
		[0.55, {"tronco": Vector3(0.06, -0.08, 0), "cabeca": Vector3(0.14, 0.05, 0),
			"ombro_e": Vector3(-0.62, -0.15, -0.22), "ombro_d": Vector3(-0.58, 0.15, 0.28),
			"cotovelo_e": Vector3(-0.55, 0.2, 0), "cotovelo_d": Vector3(-0.85, -0.3, 0),
			"quadril_e": Vector3(-0.20, 0.05, -0.04), "quadril_d": Vector3(0.14, -0.04, 0.05),
			"joelho_e": Vector3(0.26, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0, -0.018, 0.01)],
		[1.0, {"tronco": Vector3(0.04, 0, 0), "cabeca": Vector3(0.08, 0, 0),
			"ombro_e": Vector3(-0.28, -0.08, -0.20), "ombro_d": Vector3(-0.30, 0.10, 0.24),
			"cotovelo_e": Vector3(-0.65, 0.15, 0), "cotovelo_d": Vector3(-0.80, -0.25, 0),
			"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(0.06, 0, 0.04),
			"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.12, 0, 0)}, z]]}
	d["procurar_caixa"] = {"dur": 2.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.62, 0.10, 0.05), "cabeca": Vector3(0.25, 0.15, 0),
			"bacia": Vector3(0.22, 0.06, 0),
			"ombro_e": Vector3(-0.95, -0.15, -0.28), "ombro_d": Vector3(-0.70, 0.20, 0.32),
			"cotovelo_e": Vector3(-0.45, 0.2, 0), "cotovelo_d": Vector3(-0.85, -0.25, 0),
			"quadril_e": Vector3(-0.42, 0, -0.06), "quadril_d": Vector3(-0.30, 0, 0.06),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.45, 0, 0)},
			Vector3(0.02, -0.10, 0.03)],
		[0.35, {"tronco": Vector3(0.68, -0.12, -0.04), "cabeca": Vector3(0.30, -0.18, 0),
			"bacia": Vector3(0.24, -0.07, 0),
			"ombro_e": Vector3(-0.68, -0.20, -0.34), "ombro_d": Vector3(-1.02, 0.12, 0.26),
			"cotovelo_e": Vector3(-0.95, 0.25, 0), "cotovelo_d": Vector3(-0.38, -0.2, 0),
			"quadril_e": Vector3(-0.36, 0, -0.06), "quadril_d": Vector3(-0.40, 0, 0.06),
			"joelho_e": Vector3(0.50, 0, 0), "joelho_d": Vector3(0.56, 0, 0)},
			Vector3(-0.02, -0.115, 0.04)],
		[0.65, {"tronco": Vector3(0.55, 0.02, 0), "cabeca": Vector3(0.18, 0.05, 0),
			"bacia": Vector3(0.20, 0, 0),
			"ombro_e": Vector3(-0.88, -0.18, -0.30), "ombro_d": Vector3(-0.88, 0.18, 0.30),
			"cotovelo_e": Vector3(-0.70, 0.22, 0), "cotovelo_d": Vector3(-0.62, -0.22, 0),
			"quadril_e": Vector3(-0.40, 0, -0.06), "quadril_d": Vector3(-0.34, 0, 0.06),
			"joelho_e": Vector3(0.52, 0, 0), "joelho_d": Vector3(0.50, 0, 0)},
			Vector3(0, -0.095, 0.03)],
		[1.0, {}, z]]}
	(d["procurar_caixa"]["quadros"] as Array)[3][1] = (d["procurar_caixa"]["quadros"] as Array)[0][1]
	(d["procurar_caixa"]["quadros"] as Array)[3][2] = (d["procurar_caixa"]["quadros"] as Array)[0][2]
	d["guardar_mochila"] = {"dur": 2.0, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.10, -0.28, 0.06), "cabeca": Vector3(0.12, -0.35, 0),
			"ombro_d": Vector3(-0.85, 0.30, 0.45), "cotovelo_d": Vector3(-1.55, -0.45, 0),
			"ombro_e": Vector3(-0.35, -0.15, -0.30), "cotovelo_e": Vector3(-0.95, 0.3, 0)},
			Vector3(0, -0.01, 0)],
		[0.58, {"tronco": Vector3(0.14, -0.38, 0.08), "cabeca": Vector3(0.16, -0.45, 0),
			"ombro_d": Vector3(0.85, 0.45, 0.85), "cotovelo_d": Vector3(-2.35, -0.55, 0.6),
			"ombro_e": Vector3(-0.42, -0.18, -0.34), "cotovelo_e": Vector3(-1.10, 0.35, 0)},
			Vector3(0, -0.018, -0.01)],
		[0.80, {"tronco": Vector3(0.08, -0.18, 0.03), "cabeca": Vector3(0.08, -0.20, 0),
			"ombro_d": Vector3(0.30, 0.25, 0.55), "cotovelo_d": Vector3(-1.85, -0.4, 0.3),
			"ombro_e": Vector3(-0.25, -0.10, -0.24), "cotovelo_e": Vector3(-0.70, 0.22, 0)},
			Vector3(0, -0.006, 0)],
		[1.0, pe, z]]}
	d["segurar_lanterna"] = {"dur": 2.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.14, 0), "cabeca": Vector3(0.08, -0.18, 0),
			"ombro_e": Vector3(-0.98, -0.20, -0.24), "cotovelo_e": Vector3(-0.30, 0.15, 0),
			"pulso_e": Vector3(-0.22, 0, 0),
			"ombro_d": Vector3(0.06, 0, 0.14), "cotovelo_d": Vector3(-0.38, 0, 0),
			"quadril_e": Vector3(-0.28, 0, -0.04), "quadril_d": Vector3(0.16, 0, 0.04),
			"joelho_e": Vector3(0.34, 0, 0), "joelho_d": Vector3(0.24, 0, 0)},
			Vector3(0, -0.02, 0)],
		[0.4, {"tronco": Vector3(0.11, 0.10, 0.02), "cabeca": Vector3(0.10, 0.16, 0),
			"ombro_e": Vector3(-0.92, 0.28, -0.10), "cotovelo_e": Vector3(-0.34, 0.10, 0),
			"pulso_e": Vector3(-0.26, 0, 0),
			"ombro_d": Vector3(-0.10, 0, 0.16), "cotovelo_d": Vector3(-0.52, 0, 0),
			"quadril_e": Vector3(-0.22, 0, -0.04), "quadril_d": Vector3(0.10, 0, 0.04),
			"joelho_e": Vector3(0.30, 0, 0), "joelho_d": Vector3(0.22, 0, 0)},
			Vector3(0.01, -0.024, 0)],
		[0.75, {"tronco": Vector3(0.09, -0.04, -0.02), "cabeca": Vector3(0.16, -0.06, 0),
			"ombro_e": Vector3(-1.02, -0.05, -0.20), "cotovelo_e": Vector3(-0.26, 0.12, 0),
			"pulso_e": Vector3(-0.18, 0, 0),
			"ombro_d": Vector3(0.02, 0, 0.13), "cotovelo_d": Vector3(-0.42, 0, 0),
			"quadril_e": Vector3(-0.30, 0, -0.04), "quadril_d": Vector3(0.18, 0, 0.04),
			"joelho_e": Vector3(0.36, 0, 0), "joelho_d": Vector3(0.26, 0, 0)},
			Vector3(-0.01, -0.018, 0)],
		[1.0, {}, z]]}
	(d["segurar_lanterna"]["quadros"] as Array)[3][1] = (d["segurar_lanterna"]["quadros"] as Array)[0][1]
	(d["segurar_lanterna"]["quadros"] as Array)[3][2] = (d["segurar_lanterna"]["quadros"] as Array)[0][2]
	# --- Frente F: contextuais novas (antecipação/absorção iguais)
	d["pegar_objeto"] = {"dur": 1.9, "quadros": [
		[0.0, pe, z],
		[0.22, {"tronco": Vector3(0.16, 0.10, 0.02), "cabeca": Vector3(0.34, 0.08, 0),
			"ombro_d": Vector3(-0.35, 0.1, 0.22), "cotovelo_d": Vector3(-0.45, 0, 0),
			"quadril_e": Vector3(-0.30, 0, -0.05), "quadril_d": Vector3(0.12, 0, 0.05),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0.01, -0.03, 0.02)],
		[0.52, {"tronco": Vector3(0.78, 0.14, 0.05), "cabeca": Vector3(0.30, 0.10, 0),
			"bacia": Vector3(0.30, 0.05, 0),
			"ombro_d": Vector3(-1.05, 0.12, 0.18), "cotovelo_d": Vector3(-0.12, 0, 0),
			"pulso_d": Vector3(-0.30, 0, 0),
			"ombro_e": Vector3(0.42, 0, -0.38), "cotovelo_e": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.72, -0.06, -0.08), "quadril_d": Vector3(-0.18, 0.06, 0.08),
			"joelho_e": Vector3(1.05, 0, 0), "joelho_d": Vector3(0.48, 0, 0)},
			Vector3(0.02, -0.24, 0.05)],
		[0.68, {"tronco": Vector3(0.72, 0.12, 0.04), "cabeca": Vector3(0.26, 0.08, 0),
			"bacia": Vector3(0.28, 0.04, 0),
			"ombro_d": Vector3(-0.92, 0.10, 0.20), "cotovelo_d": Vector3(-0.55, 0, 0),
			"ombro_e": Vector3(0.40, 0, -0.36), "cotovelo_e": Vector3(-0.32, 0, 0),
			"quadril_e": Vector3(-0.70, -0.06, -0.08), "quadril_d": Vector3(-0.20, 0.06, 0.08),
			"joelho_e": Vector3(1.02, 0, 0), "joelho_d": Vector3(0.50, 0, 0)},
			Vector3(0.02, -0.225, 0.05)],
		[1.0, {"tronco": Vector3(0.08, 0.04, 0), "cabeca": Vector3(0.14, 0.03, 0),
			"ombro_d": Vector3(-0.48, 0.08, 0.24), "cotovelo_d": Vector3(-1.15, -0.2, 0),
			"ombro_e": Vector3(-0.05, 0, -0.16), "cotovelo_e": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.14, 0, -0.04), "quadril_d": Vector3(0.02, 0, 0.04),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.14, 0, 0)}, z]]}
	d["examinar_objeto"] = {"dur": 3.0, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.06, 0), "cabeca": Vector3(0.38, -0.10, 0.05),
			"ombro_e": Vector3(-0.62, -0.18, -0.18), "ombro_d": Vector3(-0.66, 0.18, 0.18),
			"cotovelo_e": Vector3(-1.25, 0.35, 0), "cotovelo_d": Vector3(-1.30, -0.35, 0),
			"pulso_e": Vector3(-0.30, 0.3, 0), "pulso_d": Vector3(-0.30, -0.3, 0)},
			Vector3(0, -0.012, 0)],
		[0.38, {"tronco": Vector3(0.12, 0.05, -0.02), "cabeca": Vector3(0.42, 0.12, -0.06),
			"ombro_e": Vector3(-0.58, -0.22, -0.14), "ombro_d": Vector3(-0.70, 0.14, 0.22),
			"cotovelo_e": Vector3(-1.35, 0.40, 0), "cotovelo_d": Vector3(-1.18, -0.30, 0),
			"pulso_e": Vector3(-0.42, -0.35, 0), "pulso_d": Vector3(-0.22, 0.35, 0)},
			Vector3(0.006, -0.016, 0)],
		[0.72, {"tronco": Vector3(0.09, 0.0, 0.02), "cabeca": Vector3(0.34, 0.02, 0.10),
			"ombro_e": Vector3(-0.66, -0.14, -0.20), "ombro_d": Vector3(-0.60, 0.22, 0.16),
			"cotovelo_e": Vector3(-1.18, 0.30, 0), "cotovelo_d": Vector3(-1.38, -0.40, 0),
			"pulso_e": Vector3(-0.25, 0.15, 0), "pulso_d": Vector3(-0.38, -0.15, 0)},
			Vector3(-0.005, -0.011, 0)],
		[1.0, {}, z]]}
	(d["examinar_objeto"]["quadros"] as Array)[3][1] = (d["examinar_objeto"]["quadros"] as Array)[0][1]
	(d["examinar_objeto"]["quadros"] as Array)[3][2] = (d["examinar_objeto"]["quadros"] as Array)[0][2]
	d["recarregar"] = {"dur": 1.7, "quadros": [
		[0.0, {"tronco": Vector3(0.10, -0.18, 0.02), "cabeca": Vector3(0.28, 0.10, 0),
			"ombro_e": Vector3(-0.85, -0.25, -0.22), "ombro_d": Vector3(-0.78, 0.28, 0.30),
			"cotovelo_e": Vector3(-0.55, 0.25, 0), "cotovelo_d": Vector3(-1.05, -0.45, 0)},
			Vector3(0, -0.02, 0)],
		[0.24, {"tronco": Vector3(0.12, -0.14, 0.02), "cabeca": Vector3(0.34, 0.08, 0),
			"ombro_e": Vector3(-0.72, -0.30, -0.18), "ombro_d": Vector3(-0.82, 0.24, 0.28),
			"cotovelo_e": Vector3(-1.15, 0.45, 0), "cotovelo_d": Vector3(-1.00, -0.40, 0),
			"pulso_e": Vector3(0.35, 0.4, 0)}, Vector3(0, -0.026, 0)],
		[0.48, {"tronco": Vector3(0.11, -0.20, 0.03), "cabeca": Vector3(0.32, 0.12, 0),
			"ombro_e": Vector3(-0.55, -0.10, -0.30), "ombro_d": Vector3(-0.80, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.85, 0.15, 0), "cotovelo_d": Vector3(-1.02, -0.42, 0),
			"pulso_e": Vector3(-0.20, 0, 0)}, Vector3(0, -0.024, 0)],
		[0.72, {"tronco": Vector3(0.13, -0.16, 0.02), "cabeca": Vector3(0.26, 0.09, 0),
			"ombro_e": Vector3(-0.95, -0.28, -0.16), "ombro_d": Vector3(-0.84, 0.22, 0.28),
			"cotovelo_e": Vector3(-0.35, 0.30, 0), "cotovelo_d": Vector3(-0.98, -0.38, 0),
			"pulso_e": Vector3(0.45, 0, 0)}, Vector3(0.004, -0.03, 0)],
		[1.0, {"tronco": Vector3(0.10, -0.20, 0.02), "cabeca": Vector3(0.14, 0.14, 0),
			"ombro_e": Vector3(-1.05, -0.26, -0.20), "ombro_d": Vector3(-0.88, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.42, 0.28, 0), "cotovelo_d": Vector3(-0.92, -0.42, 0)},
			Vector3(0, -0.022, 0)]]}
	d["trocar_equipamento"] = {"dur": 1.5, "quadros": [
		[0.0, {"tronco": Vector3(0.08, -0.10, 0), "cabeca": Vector3(0.18, 0.05, 0),
			"ombro_e": Vector3(-0.70, -0.20, -0.24), "ombro_d": Vector3(-0.72, 0.24, 0.28),
			"cotovelo_e": Vector3(-0.80, 0.3, 0), "cotovelo_d": Vector3(-0.95, -0.4, 0)},
			Vector3(0, -0.015, 0)],
		[0.30, {"tronco": Vector3(0.14, 0.22, -0.04), "cabeca": Vector3(0.24, -0.28, 0),
			"ombro_e": Vector3(-0.45, -0.35, -0.35), "ombro_d": Vector3(0.55, 0.40, 0.55),
			"cotovelo_e": Vector3(-1.05, 0.4, 0), "cotovelo_d": Vector3(-2.15, -0.5, 0.4)},
			Vector3(-0.01, -0.03, -0.01)],
		[0.58, {"tronco": Vector3(0.12, 0.05, 0.02), "cabeca": Vector3(0.30, -0.05, 0),
			"ombro_e": Vector3(-0.60, -0.25, -0.22), "ombro_d": Vector3(-0.85, 0.30, 0.42),
			"cotovelo_e": Vector3(-0.95, 0.35, 0), "cotovelo_d": Vector3(-1.45, -0.45, 0)},
			Vector3(0, -0.028, 0)],
		[1.0, {"tronco": Vector3(0.09, -0.14, 0.02), "cabeca": Vector3(0.12, 0.10, 0),
			"ombro_e": Vector3(-0.95, -0.24, -0.20), "ombro_d": Vector3(-0.80, 0.26, 0.30),
			"cotovelo_e": Vector3(-0.50, 0.28, 0), "cotovelo_d": Vector3(-0.98, -0.42, 0)},
			Vector3(0, -0.02, 0)]]}
	d["impacto"] = {"dur": 0.85, "boca": "aberta", "quadros": [
		[0.0, pe, z],
		[0.16, {"tronco": Vector3(-0.22, 0.14, 0.10), "cabeca": Vector3(-0.30, 0.18, 0.12),
			"bacia": Vector3(-0.08, 0.08, 0.05),
			"ombro_e": Vector3(0.55, 0, -0.55), "ombro_d": Vector3(0.48, 0, 0.52),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-0.40, 0, 0),
			"quadril_e": Vector3(0.28, 0, -0.08), "quadril_d": Vector3(-0.35, 0, 0.08),
			"joelho_e": Vector3(0.30, 0, 0), "joelho_d": Vector3(0.55, 0, 0)},
			Vector3(0.03, -0.02, -0.05)],
		[0.45, {"tronco": Vector3(0.24, -0.06, -0.04), "cabeca": Vector3(0.28, -0.08, -0.05),
			"ombro_e": Vector3(-0.55, 0.2, -0.30), "ombro_d": Vector3(-0.62, -0.42, 0.08),
			"cotovelo_e": Vector3(-0.85, 0.3, 0), "cotovelo_d": Vector3(-1.50, -0.5, 0),
			"quadril_e": Vector3(-0.22, 0, -0.05), "quadril_d": Vector3(0.10, 0, 0.05),
			"joelho_e": Vector3(0.52, 0, 0), "joelho_d": Vector3(0.34, 0, 0)},
			Vector3(0.01, -0.045, -0.02)],
		[1.0, {"tronco": Vector3(0.10, 0, 0), "cabeca": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.18, 0, -0.20), "ombro_d": Vector3(-0.42, -0.25, 0.12),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-1.15, -0.4, 0),
			"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(0.04, 0, 0.04),
			"joelho_e": Vector3(0.26, 0, 0), "joelho_d": Vector3(0.20, 0, 0)},
			Vector3(0, -0.015, 0)]]}
	d["tropecar"] = {"dur": 1.15, "quadros": [
		[0.0, pe, z],
		[0.20, {"tronco": Vector3(0.42, 0.10, 0.06), "cabeca": Vector3(-0.12, 0.08, 0),
			"ombro_e": Vector3(-1.15, 0, -0.55), "ombro_d": Vector3(-0.95, 0, 0.62),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.55, 0, 0),
			"quadril_e": Vector3(0.35, 0, -0.06), "quadril_d": Vector3(-0.65, 0, 0.10),
			"joelho_e": Vector3(0.45, 0, 0), "joelho_d": Vector3(0.85, 0, 0)},
			Vector3(0.02, -0.06, 0.06)],
		[0.48, {"tronco": Vector3(0.55, -0.08, -0.05), "cabeca": Vector3(0.05, -0.06, 0),
			"ombro_e": Vector3(-0.85, 0.15, -0.45), "ombro_d": Vector3(-1.25, -0.1, 0.50),
			"cotovelo_e": Vector3(-0.65, 0, 0), "cotovelo_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.80, -0.08, -0.10), "quadril_d": Vector3(0.25, 0.05, 0.08),
			"joelho_e": Vector3(1.15, 0, 0), "joelho_d": Vector3(0.40, 0, 0)},
			Vector3(-0.015, -0.10, 0.10)],
		[0.78, {"tronco": Vector3(0.22, 0.03, 0.02), "cabeca": Vector3(0.14, 0.02, 0),
			"ombro_e": Vector3(-0.40, 0, -0.32), "ombro_d": Vector3(-0.48, 0, 0.36),
			"cotovelo_e": Vector3(-0.70, 0, 0), "cotovelo_d": Vector3(-0.65, 0, 0),
			"quadril_e": Vector3(-0.35, 0, -0.05), "quadril_d": Vector3(-0.15, 0, 0.05),
			"joelho_e": Vector3(0.60, 0, 0), "joelho_d": Vector3(0.45, 0, 0)},
			Vector3(0, -0.035, 0.04)],
		[1.0, pe, Vector3(0, 0, 0.02)]]}
	d["proteger_rosto"] = {"dur": 1.4, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.30, {"tronco": Vector3(0.30, 0.16, 0.06), "cabeca": Vector3(0.38, 0.30, 0.08),
			"ombro_e": Vector3(-1.55, -0.45, -0.25), "ombro_d": Vector3(-1.45, 0.50, 0.30),
			"cotovelo_e": Vector3(-2.05, 0.65, 0), "cotovelo_d": Vector3(-2.15, -0.70, 0),
			"quadril_e": Vector3(-0.35, -0.06, -0.08), "quadril_d": Vector3(0.14, 0.06, 0.08),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.32, 0, 0)},
			Vector3(0.01, -0.05, -0.02)],
		[1.0, {"tronco": Vector3(0.34, 0.18, 0.07), "cabeca": Vector3(0.42, 0.34, 0.09),
			"ombro_e": Vector3(-1.60, -0.48, -0.22), "ombro_d": Vector3(-1.50, 0.54, 0.32),
			"cotovelo_e": Vector3(-2.10, 0.68, 0), "cotovelo_d": Vector3(-2.20, -0.72, 0),
			"quadril_e": Vector3(-0.38, -0.06, -0.08), "quadril_d": Vector3(0.16, 0.06, 0.08),
			"joelho_e": Vector3(0.58, 0, 0), "joelho_d": Vector3(0.34, 0, 0)},
			Vector3(0.01, -0.055, -0.02)]]}
	d["morte"] = {"dur": 2.0, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.18, {"tronco": Vector3(-0.18, 0.12, 0.10), "cabeca": Vector3(-0.26, 0.16, 0.12),
			"ombro_e": Vector3(0.45, 0, -0.50), "ombro_d": Vector3(-0.55, -0.3, 0.20),
			"cotovelo_e": Vector3(-0.40, 0, 0), "cotovelo_d": Vector3(-1.35, -0.45, 0),
			"quadril_e": Vector3(0.22, 0, -0.06), "quadril_d": Vector3(-0.30, 0, 0.08),
			"joelho_e": Vector3(0.35, 0, 0), "joelho_d": Vector3(0.60, 0, 0)},
			Vector3(0.02, -0.03, -0.04)],
		[0.48, {"tronco": Vector3(0.38, 0.08, 0.10), "cabeca": Vector3(0.34, 0.22, 0.10),
			"bacia": Vector3(-0.35, 0.04, 0.04),
			"ombro_e": Vector3(0.25, 0, -0.58), "ombro_d": Vector3(-0.35, 0, 0.55),
			"cotovelo_e": Vector3(-0.30, 0, 0), "cotovelo_d": Vector3(-0.60, -0.3, 0),
			"quadril_e": Vector3(-0.85, -0.08, -0.12), "quadril_d": Vector3(-0.62, 0.10, 0.14),
			"joelho_e": Vector3(1.25, 0, 0), "joelho_d": Vector3(0.95, 0, 0)},
			Vector3(0.04, -0.34, -0.06)],
		[0.78, {"bacia": Vector3(-1.25, 0.05, 0.05), "tronco": Vector3(0.05, 0.10, 0.08),
			"cabeca": Vector3(0.32, 0.40, 0.10),
			"ombro_e": Vector3(0.34, 0, -0.58), "ombro_d": Vector3(-0.24, 0, 0.64),
			"cotovelo_e": Vector3(-0.32, 0, 0), "cotovelo_d": Vector3(-0.52, -0.3, 0),
			"quadril_e": Vector3(-0.20, -0.05, -0.10), "quadril_d": Vector3(-0.45, 0.12, 0.14),
			"joelho_e": Vector3(0.28, 0, 0), "joelho_d": Vector3(0.70, 0, 0),
			"tornozelo_e": Vector3(0.38, 0, 0), "tornozelo_d": Vector3(0.32, 0, 0)},
			Vector3(0.06, -0.58, -0.09)],
		[1.0, {"bacia": Vector3(-1.40, 0.06, 0.05), "tronco": Vector3(-0.06, 0.10, 0.08),
			"cabeca": Vector3(0.30, 0.42, 0.10),
			"ombro_e": Vector3(0.30, 0, -0.55), "ombro_d": Vector3(-0.20, 0, 0.62),
			"cotovelo_e": Vector3(-0.35, 0, 0), "cotovelo_d": Vector3(-0.55, -0.3, 0),
			"quadril_e": Vector3(-0.12, -0.05, -0.10), "quadril_d": Vector3(-0.38, 0.12, 0.14),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.58, 0, 0),
			"tornozelo_e": Vector3(0.40, 0, 0), "tornozelo_d": Vector3(0.34, 0, 0)},
			Vector3(0.06, -0.60, -0.10)]]}
	d["levantar_chao"] = {"dur": 2.4, "quadros": [
		[0.0, (d["morte"]["quadros"] as Array)[3][1], Vector3(0.06, -0.60, -0.10)],
		[0.34, {"bacia": Vector3(-0.55, -0.05, 0), "tronco": Vector3(0.42, -0.08, 0),
			"cabeca": Vector3(0.22, -0.10, 0),
			"ombro_e": Vector3(0.55, 0, -0.45), "ombro_d": Vector3(-0.45, 0.2, 0.35),
			"cotovelo_e": Vector3(-0.25, 0, 0), "cotovelo_d": Vector3(-0.95, -0.35, 0),
			"quadril_e": Vector3(-0.95, -0.08, -0.10), "quadril_d": Vector3(-0.80, 0.10, 0.12),
			"joelho_e": Vector3(1.35, 0, 0), "joelho_d": Vector3(1.10, 0, 0)},
			Vector3(0.03, -0.48, -0.04)],
		[0.64, {"tronco": Vector3(0.52, 0.04, 0.03), "cabeca": Vector3(0.30, 0, 0),
			"bacia": Vector3(0.18, 0, 0),
			"ombro_e": Vector3(-0.55, 0, -0.30), "ombro_d": Vector3(-0.40, 0, 0.34),
			"cotovelo_e": Vector3(-0.45, 0, 0), "cotovelo_d": Vector3(-0.60, 0, 0),
			"quadril_e": Vector3(-1.05, -0.08, -0.10), "quadril_d": Vector3(-0.45, 0.08, 0.10),
			"joelho_e": Vector3(1.55, 0, 0), "joelho_d": Vector3(0.75, 0, 0)},
			Vector3(0, -0.34, 0.02)],
		[0.86, {"tronco": Vector3(0.30, 0, 0), "cabeca": Vector3(0.16, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.28), "ombro_d": Vector3(-0.32, 0, 0.30),
			"cotovelo_e": Vector3(-0.60, 0, 0), "cotovelo_d": Vector3(-0.58, 0, 0),
			"quadril_e": Vector3(-0.55, 0, -0.06), "quadril_d": Vector3(-0.35, 0, 0.06),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.60, 0, 0)},
			Vector3(0, -0.13, 0.03)],
		[1.0, pe, z]]}
	# Beijo na cabeca: aproximacao delicada, pausa curta de contato
	# e afastamento. A cabeca lidera; tronco e braco chegam depois.
	d["beijar_cabeca"] = {"dur": 2.25, "quadros": [
		[0.0, pe, z],
		[0.16, {"tronco": Vector3(0.045, 0.02, 0), "cabeca": Vector3(0.12, 0.10, 0.10),
			"ombro_d": Vector3(-0.32, 0.08, 0.20), "cotovelo_d": Vector3(-0.42, -0.12, 0),
			"ombro_e": Vector3(-0.08, 0, -0.12)}, Vector3(0, 0.004, 0.012)],
		[0.34, {"tronco": Vector3(0.12, 0.035, 0.02), "cabeca": Vector3(0.42, 0.18, 0.18),
			"ombro_d": Vector3(-0.62, 0.16, 0.30), "cotovelo_d": Vector3(-0.72, -0.18, 0),
			"pulso_d": Vector3(-0.16, 0, 0),
			"ombro_e": Vector3(-0.16, 0, -0.16), "cotovelo_e": Vector3(-0.30, 0.05, 0)},
			Vector3(0, 0.006, 0.035)],
		[0.50, {"tronco": Vector3(0.145, 0.035, 0.02), "cabeca": Vector3(0.50, 0.17, 0.16),
			"ombro_d": Vector3(-0.66, 0.18, 0.31), "cotovelo_d": Vector3(-0.80, -0.18, 0),
			"pulso_d": Vector3(-0.18, 0, 0),
			"ombro_e": Vector3(-0.16, 0, -0.15), "cotovelo_e": Vector3(-0.30, 0.05, 0)},
			Vector3(0, -0.005, 0.040)],
		# Contato/pausa: o corpo estabiliza, sem continuar avancando.
		[0.64, {"tronco": Vector3(0.15, 0.035, 0.02), "cabeca": Vector3(0.55, 0.19, 0.19),
			"ombro_d": Vector3(-0.70, 0.19, 0.33), "cotovelo_d": Vector3(-0.86, -0.20, 0),
			"pulso_d": Vector3(-0.20, 0, 0),
			"ombro_e": Vector3(-0.17, 0, -0.15), "cotovelo_e": Vector3(-0.31, 0.05, 0)},
			Vector3(0, -0.004, 0.043)],
		[0.80, {"tronco": Vector3(0.10, 0.02, 0.01), "cabeca": Vector3(0.34, 0.12, 0.12),
			"ombro_d": Vector3(-0.50, 0.12, 0.26), "cotovelo_d": Vector3(-0.58, -0.16, 0),
			"pulso_d": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(-0.10, 0, -0.12)}, Vector3(0, 0.003, 0.025)],
		[0.93, {"tronco": Vector3(0.025, 0, 0), "cabeca": Vector3(0.08, 0.04, 0.035),
			"ombro_d": Vector3(-0.16, 0.04, 0.12), "cotovelo_d": Vector3(-0.28, -0.06, 0)},
			Vector3(0, 0.002, 0.006)],
		[1.0, pe, z]]}
	# Servir: as duas maos avancam em alturas diferentes para apoiar
	# um prato; o tronco acompanha e depois recolhe com peso controlado.
	d["servir_mesa"] = {"dur": 2.35, "quadros": [
		[0.0, pe, z],
		[0.18, {"tronco": Vector3(0.08, 0, 0), "cabeca": Vector3(0.10, 0, 0),
			"ombro_e": Vector3(-0.42, 0, -0.26), "ombro_d": Vector3(-0.40, 0, 0.26),
			"cotovelo_e": Vector3(-0.72, 0.16, 0), "cotovelo_d": Vector3(-0.70, -0.16, 0)},
			Vector3(0, 0.004, 0.015)],
		[0.40, {"tronco": Vector3(0.17, 0, 0.01), "cabeca": Vector3(0.16, 0.02, 0),
			"ombro_e": Vector3(-0.72, -0.06, -0.30), "ombro_d": Vector3(-0.70, 0.06, 0.30),
			"cotovelo_e": Vector3(-0.92, 0.18, 0), "cotovelo_d": Vector3(-0.90, -0.18, 0),
			"pulso_e": Vector3(-0.08, 0, 0), "pulso_d": Vector3(-0.08, 0, 0)},
			Vector3(0, 0.008, 0.045)],
		[0.62, {"tronco": Vector3(0.20, 0, 0.015), "cabeca": Vector3(0.12, 0.02, 0),
			"ombro_e": Vector3(-0.78, -0.075, -0.30), "ombro_d": Vector3(-0.82, 0.085, 0.33),
			"cotovelo_e": Vector3(-1.02, 0.20, 0), "cotovelo_d": Vector3(-1.10, -0.24, 0),
			"pulso_e": Vector3(-0.10, 0.015, 0), "pulso_d": Vector3(-0.13, -0.01, 0)},
			Vector3(0, -0.008, 0.06)],
		[0.78, {"tronco": Vector3(0.12, 0, 0), "cabeca": Vector3(0.08, 0, 0),
			"ombro_e": Vector3(-0.54, -0.04, -0.26), "ombro_d": Vector3(-0.52, 0.04, 0.26),
			"cotovelo_e": Vector3(-0.78, 0.16, 0), "cotovelo_d": Vector3(-0.76, -0.16, 0)},
			Vector3(0, 0.004, 0.03)],
		[1.0, pe, z]]}
	# Pegar prato: olhar/alcance, inclinacao do tronco, mao fecha a
	# aproximacao e o peso retorna ao centro depois de levantar.
	d["pegar_prato"] = {"dur": 1.9, "quadros": [
		[0.0, pe, z],
		[0.18, {"tronco": Vector3(0.14, 0.06, 0), "cabeca": Vector3(0.30, 0.06, 0),
			"ombro_d": Vector3(-0.38, 0.08, 0.22), "cotovelo_d": Vector3(-0.42, -0.10, 0),
			"quadril_e": Vector3(-0.18, 0, -0.03), "quadril_d": Vector3(0.08, 0, 0.03)},
			Vector3(0.005, -0.025, 0.015)],
		[0.42, {"tronco": Vector3(0.42, 0.10, 0.02), "cabeca": Vector3(0.34, 0.07, 0.015),
			"ombro_d": Vector3(-0.88, 0.11, 0.23), "cotovelo_d": Vector3(-0.34, -0.07, 0),
			"pulso_d": Vector3(-0.18, 0.015, 0),
			"ombro_e": Vector3(0.16, -0.015, -0.18), "cotovelo_e": Vector3(-0.44, 0.02, 0),
			"quadril_e": Vector3(-0.42, -0.03, -0.05), "quadril_d": Vector3(-0.12, 0.03, 0.05)},
			Vector3(0.01, -0.13, 0.035)],
		[0.60, {"tronco": Vector3(0.38, 0.08, 0.02), "cabeca": Vector3(0.30, 0.06, 0),
			"ombro_d": Vector3(-0.86, 0.10, 0.22), "cotovelo_d": Vector3(-0.62, -0.12, 0),
			"pulso_d": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(0.16, 0, -0.18), "cotovelo_e": Vector3(-0.34, 0, 0),
			"quadril_e": Vector3(-0.38, -0.03, -0.05), "quadril_d": Vector3(-0.10, 0.03, 0.05)},
			Vector3(0.008, -0.11, 0.03)],
		[0.82, {"tronco": Vector3(0.18, 0.03, 0), "cabeca": Vector3(0.18, 0.03, 0),
			"ombro_d": Vector3(-0.58, 0.08, 0.22), "cotovelo_d": Vector3(-0.92, -0.18, 0),
			"pulso_d": Vector3(-0.08, 0, 0),
			"ombro_e": Vector3(-0.12, 0, -0.14), "cotovelo_e": Vector3(-0.34, 0, 0)},
			Vector3(0.004, -0.04, 0.015)],
		[1.0, pe, z]]}
	# --- Frente 200: interacoes da casa (abertura/exploracao) ---
	# Examinar quadro: aproxima, inclina a cabeca pros dois lados
	# lendo a foto, mao sobe e endireita a moldura no fim do loop.
	d["examinar_quadro"] = {"dur": 4.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.04, 0, 0), "cabeca": Vector3(-0.10, -0.14, 0.10),
			"ombro_e": Vector3(-0.10, 0, -0.16), "ombro_d": Vector3(-0.14, 0, 0.18),
			"cotovelo_e": Vector3(-0.42, 0.15, 0), "cotovelo_d": Vector3(-0.55, -0.15, 0),
			"quadril_e": Vector3(-0.10, 0, -0.04), "quadril_d": Vector3(0.06, 0, 0.04),
			"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.10, 0, 0)},
			Vector3(0, -0.006, 0.015)],
		[0.30, {"tronco": Vector3(0.07, 0.05, -0.02), "cabeca": Vector3(-0.04, 0.18, -0.14),
			"ombro_d": Vector3(-0.30, 0, 0.22), "cotovelo_d": Vector3(-0.85, -0.25, 0),
			"pulso_d": Vector3(-0.20, 0, 0)}, Vector3(0.008, -0.010, 0.035)],
		[0.55, {"tronco": Vector3(0.05, -0.04, 0.02), "cabeca": Vector3(0.02, -0.05, 0.16),
			"ombro_d": Vector3(-0.72, 0.10, 0.30), "cotovelo_d": Vector3(-0.55, -0.20, 0),
			"pulso_d": Vector3(0.15, 0, 0.10)}, Vector3(0.004, -0.004, 0.045)],
		[0.72, {"tronco": Vector3(0.06, -0.06, 0.03), "cabeca": Vector3(-0.02, -0.10, 0.10),
			"ombro_d": Vector3(-0.95, 0.14, 0.34), "cotovelo_d": Vector3(-0.32, -0.15, 0),
			"pulso_d": Vector3(0.30, 0, -0.12)}, Vector3(0, 0.002, 0.05)],
		[0.86, {"tronco": Vector3(0.04, -0.03, 0.01), "cabeca": Vector3(-0.06, -0.08, 0.04),
			"ombro_d": Vector3(-0.55, 0.05, 0.24), "cotovelo_d": Vector3(-0.65, -0.18, 0),
			"pulso_d": Vector3(-0.05, 0, 0)}, Vector3(0, -0.002, 0.03)],
		[1.0, {}, z]]}
	(d["examinar_quadro"]["quadros"] as Array)[5][1] = (d["examinar_quadro"]["quadros"] as Array)[0][1]
	(d["examinar_quadro"]["quadros"] as Array)[5][2] = (d["examinar_quadro"]["quadros"] as Array)[0][2]
	# Pegar violao: alcanca com as duas maos, levanta com peso e
	# acomoda atravessado no colo/peito, segurando (segura).
	d["pegar_violao"] = {"dur": 2.6, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.22, {"tronco": Vector3(0.24, 0.12, 0.02), "cabeca": Vector3(0.34, 0.14, 0),
			"ombro_e": Vector3(-0.55, -0.10, -0.28), "ombro_d": Vector3(-0.45, 0.10, 0.30),
			"cotovelo_e": Vector3(-0.45, 0.10, 0), "cotovelo_d": Vector3(-0.40, -0.10, 0),
			"quadril_e": Vector3(-0.28, 0, -0.05), "quadril_d": Vector3(0.10, 0, 0.05),
			"joelho_e": Vector3(0.40, 0, 0), "joelho_d": Vector3(0.18, 0, 0)},
			Vector3(0.01, -0.05, 0.03)],
		[0.45, {"tronco": Vector3(0.52, 0.16, 0.04), "cabeca": Vector3(0.36, 0.16, 0.02),
			"bacia": Vector3(0.22, 0.04, 0),
			"ombro_e": Vector3(-0.95, -0.05, -0.22), "ombro_d": Vector3(-0.70, 0.15, 0.42),
			"cotovelo_e": Vector3(-0.30, 0.15, 0), "cotovelo_d": Vector3(-0.55, -0.25, 0),
			"quadril_e": Vector3(-0.55, -0.05, -0.07), "quadril_d": Vector3(-0.15, 0.05, 0.07),
			"joelho_e": Vector3(0.85, 0, 0), "joelho_d": Vector3(0.42, 0, 0)},
			Vector3(0.015, -0.16, 0.05)],
		[0.68, {"tronco": Vector3(0.30, 0.08, 0.02), "cabeca": Vector3(0.28, 0.06, 0.04),
			"ombro_e": Vector3(-0.85, -0.30, -0.10), "ombro_d": Vector3(-0.45, 0.20, 0.48),
			"cotovelo_e": Vector3(-0.85, 0.45, 0), "cotovelo_d": Vector3(-1.05, -0.35, 0),
			"quadril_e": Vector3(-0.35, -0.04, -0.06), "quadril_d": Vector3(-0.05, 0.04, 0.06),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.28, 0, 0)},
			Vector3(0.005, -0.07, 0.03)],
		[0.88, {"tronco": Vector3(0.14, -0.06, 0.03), "cabeca": Vector3(0.22, -0.12, 0.08),
			"ombro_e": Vector3(-0.78, -0.42, 0.05), "ombro_d": Vector3(-0.38, 0.28, 0.52),
			"cotovelo_e": Vector3(-1.05, 0.55, 0), "cotovelo_d": Vector3(-1.20, -0.45, 0),
			"pulso_e": Vector3(-0.25, 0.30, 0), "pulso_d": Vector3(-0.35, -0.20, 0),
			"quadril_e": Vector3(-0.16, -0.03, -0.05), "quadril_d": Vector3(0.02, 0.03, 0.05),
			"joelho_e": Vector3(0.26, 0, 0), "joelho_d": Vector3(0.16, 0, 0)},
			Vector3(0, -0.02, 0.015)],
		[1.0, {"tronco": Vector3(0.12, -0.07, 0.03), "cabeca": Vector3(0.20, -0.14, 0.09),
			"ombro_e": Vector3(-0.80, -0.44, 0.06), "ombro_d": Vector3(-0.36, 0.30, 0.54),
			"cotovelo_e": Vector3(-1.08, 0.58, 0), "cotovelo_d": Vector3(-1.24, -0.48, 0),
			"pulso_e": Vector3(-0.28, 0.32, 0), "pulso_d": Vector3(-0.38, -0.22, 0),
			"quadril_e": Vector3(-0.14, -0.03, -0.05), "quadril_d": Vector3(0.03, 0.03, 0.05),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.15, 0, 0)},
			Vector3(0, -0.018, 0.012)]]}
	# Tocar violao (loop): dedilhado nos dedos (ver _dedos_200),
	# pulso direito varre as cordas, cabeca balanca, pe marca tempo.
	d["tocar_violao"] = {"dur": 2.24, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.12, -0.07, 0.03), "cabeca": Vector3(0.20, -0.14, 0.09),
			"ombro_e": Vector3(-0.80, -0.44, 0.06), "ombro_d": Vector3(-0.36, 0.30, 0.54),
			"cotovelo_e": Vector3(-1.08, 0.58, 0), "cotovelo_d": Vector3(-1.24, -0.48, 0),
			"pulso_e": Vector3(-0.28, 0.32, 0), "pulso_d": Vector3(-0.38, -0.22, 0),
			"quadril_e": Vector3(-0.14, -0.03, -0.05), "quadril_d": Vector3(0.03, 0.03, 0.05),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.15, 0, 0),
			"tornozelo_d": Vector3(0.05, 0, 0)}, Vector3(0, -0.018, 0.012)],
		[0.25, {"tronco": Vector3(0.13, -0.05, 0.045), "cabeca": Vector3(0.16, -0.08, 0.13),
			"ombro_d": Vector3(-0.40, 0.32, 0.56), "cotovelo_d": Vector3(-1.16, -0.44, 0),
			"pulso_d": Vector3(-0.12, -0.30, 0.12), "tornozelo_d": Vector3(-0.28, 0, 0)},
			Vector3(0.004, -0.014, 0.012)],
		[0.5, {"tronco": Vector3(0.11, -0.09, 0.02), "cabeca": Vector3(0.24, -0.18, 0.06),
			"ombro_e": Vector3(-0.76, -0.40, 0.04), "cotovelo_e": Vector3(-1.00, 0.52, 0),
			"ombro_d": Vector3(-0.34, 0.28, 0.52), "cotovelo_d": Vector3(-1.30, -0.52, 0),
			"pulso_d": Vector3(-0.52, -0.14, -0.10), "tornozelo_d": Vector3(0.12, 0, 0)},
			Vector3(-0.004, -0.020, 0.012)],
		[0.75, {"tronco": Vector3(0.13, -0.06, 0.04), "cabeca": Vector3(0.18, -0.10, 0.11),
			"ombro_d": Vector3(-0.39, 0.31, 0.55), "cotovelo_d": Vector3(-1.18, -0.46, 0),
			"pulso_d": Vector3(-0.16, -0.28, 0.10), "tornozelo_d": Vector3(-0.24, 0, 0)},
			Vector3(0.003, -0.015, 0.012)],
		[1.0, {}, z]]}
	(d["tocar_violao"]["quadros"] as Array)[4][1] = (d["tocar_violao"]["quadros"] as Array)[0][1]
	(d["tocar_violao"]["quadros"] as Array)[4][2] = (d["tocar_violao"]["quadros"] as Array)[0][2]
	# Papagaio: estende o indicador devagar, recua no susto (bicada/
	# asa), ri e estende de novo mais firme, segurando o poleiro.
	d["papagaio_mao"] = {"dur": 3.6, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.20, {"tronco": Vector3(0.06, -0.08, 0), "cabeca": Vector3(0.05, -0.18, 0.06),
			"ombro_d": Vector3(-0.55, 0.05, 0.28), "cotovelo_d": Vector3(-0.75, -0.15, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(-0.08, 0, -0.18), "cotovelo_e": Vector3(-0.45, 0.15, 0)},
			Vector3(0, -0.004, 0.01)],
		[0.42, {"tronco": Vector3(0.09, -0.10, 0.01), "cabeca": Vector3(0.08, -0.22, 0.10),
			"ombro_d": Vector3(-0.88, 0.08, 0.32), "cotovelo_d": Vector3(-0.28, -0.10, 0),
			"pulso_d": Vector3(-0.05, 0, 0)}, Vector3(0.005, -0.002, 0.035)],
		[0.52, {"tronco": Vector3(-0.10, 0.06, -0.05), "cabeca": Vector3(-0.16, 0.10, -0.08),
			"ombro_d": Vector3(-0.35, -0.10, 0.55), "cotovelo_d": Vector3(-1.35, -0.35, 0),
			"pulso_d": Vector3(-0.45, 0, 0),
			"ombro_e": Vector3(-0.45, 0, -0.42), "cotovelo_e": Vector3(-0.85, 0.25, 0),
			"quadril_e": Vector3(0.14, 0, -0.05), "quadril_d": Vector3(-0.24, 0, 0.05),
			"joelho_e": Vector3(0.22, 0, 0), "joelho_d": Vector3(0.38, 0, 0)},
			Vector3(-0.02, 0.012, -0.045)],
		[0.68, {"tronco": Vector3(0.02, -0.04, 0.02), "cabeca": Vector3(0.02, -0.14, 0.14),
			"ombro_d": Vector3(-0.50, 0.02, 0.34), "cotovelo_d": Vector3(-0.95, -0.20, 0),
			"ombro_e": Vector3(-0.15, 0, -0.24), "cotovelo_e": Vector3(-0.55, 0.18, 0)},
			Vector3(-0.005, -0.006, -0.01)],
		[0.88, {"tronco": Vector3(0.08, -0.09, 0.01), "cabeca": Vector3(0.06, -0.20, 0.12),
			"ombro_d": Vector3(-0.90, 0.08, 0.33), "cotovelo_d": Vector3(-0.24, -0.08, 0),
			"pulso_d": Vector3(-0.02, 0, 0)}, Vector3(0.005, -0.002, 0.04)],
		[1.0, {"tronco": Vector3(0.08, -0.09, 0.01), "cabeca": Vector3(0.07, -0.21, 0.13),
			"ombro_d": Vector3(-0.91, 0.08, 0.33), "cotovelo_d": Vector3(-0.23, -0.08, 0),
			"pulso_d": Vector3(-0.02, 0, 0),
			"ombro_e": Vector3(-0.12, 0, -0.20), "cotovelo_e": Vector3(-0.50, 0.16, 0)},
			Vector3(0.005, -0.002, 0.042)]]}
	# Reagir ao chamado (Marquise chama p/ jantar): cabeca vira
	# rapido pra voz, tronco segue, mao apoia p/ levantar.
	d["reagir_chamado"] = {"dur": 1.5, "quadros": [
		[0.0, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.18, {"tronco": Vector3(0.06, 0.30, 0.04), "cabeca": Vector3(-0.10, 0.62, 0.06),
			"ombro_e": Vector3(-0.25, 0, -0.45), "ombro_d": Vector3(0.30, 0, 0.50),
			"cotovelo_e": Vector3(-0.70, 0.30, 0), "cotovelo_d": Vector3(-0.25, -0.15, 0),
			"quadril_e": Vector3(-1.30, -0.14, -0.10), "quadril_d": Vector3(-1.24, 0.14, 0.10),
			"joelho_e": Vector3(1.32, 0, 0), "joelho_d": Vector3(1.38, 0, 0)},
			Vector3(0.01, -0.515, -0.11)],
		[0.45, {"tronco": Vector3(0.14, 0.38, 0.05), "cabeca": Vector3(-0.06, 0.55, 0.05),
			"ombro_d": Vector3(0.48, 0, 0.48), "cotovelo_d": Vector3(-0.18, -0.10, 0),
			"pulso_d": Vector3(0.50, 0, 0)}, Vector3(0.015, -0.50, -0.08)],
		[0.75, {"tronco": Vector3(0.10, 0.28, 0.03), "cabeca": Vector3(0.02, 0.42, 0.04),
			"ombro_d": Vector3(0.35, 0, 0.46), "cotovelo_d": Vector3(-0.30, -0.12, 0)},
			Vector3(0.01, -0.505, -0.09)],
		[1.0, sent_sofa, Vector3(0, -0.52, -0.12)]]}
	# Levantar do sofa da abertura (cutscene): espreguica, apoia as
	# maos, levanta devagar e ajeita a camisa ao ficar em pe.
	d["levantar_sofa_abertura"] = {"dur": 3.4, "quadros": [
		[0.0, sent_sofa, Vector3(0, -0.52, -0.12)],
		[0.20, {"tronco": Vector3(-0.10, 0, -0.04), "cabeca": Vector3(-0.22, 0.18, -0.10),
			"ombro_e": Vector3(-2.45, 0, -0.35), "ombro_d": Vector3(-2.30, 0, 0.42),
			"cotovelo_e": Vector3(-0.55, 0.25, 0), "cotovelo_d": Vector3(-0.75, -0.30, 0),
			"quadril_e": Vector3(-1.28, -0.16, -0.12), "quadril_d": Vector3(-1.22, 0.16, 0.12),
			"joelho_e": Vector3(1.28, 0, 0), "joelho_d": Vector3(1.34, 0, 0),
			"bacia": Vector3(-0.06, 0, -0.02)}, Vector3(0, -0.50, -0.13)],
		[0.38, {"tronco": Vector3(0.34, 0.06, 0.02), "cabeca": Vector3(-0.10, 0.22, 0),
			"ombro_e": Vector3(-0.55, 0, -0.42), "ombro_d": Vector3(-0.55, 0, 0.42),
			"cotovelo_e": Vector3(-0.45, 0.20, 0), "cotovelo_d": Vector3(-0.45, -0.20, 0),
			"quadril_e": Vector3(-1.20, -0.12, -0.09), "quadril_d": Vector3(-1.16, 0.12, 0.09),
			"joelho_e": Vector3(1.58, 0, 0), "joelho_d": Vector3(1.62, 0, 0),
			"bacia": Vector3(0.10, 0.03, 0)}, Vector3(0, -0.50, -0.04)],
		[0.58, {"tronco": Vector3(0.36, 0.03, 0.01), "cabeca": Vector3(-0.12, 0.10, 0),
			"ombro_e": Vector3(0.46, 0, -0.46), "ombro_d": Vector3(0.46, 0, 0.46),
			"cotovelo_e": Vector3(-0.16, 0, 0), "cotovelo_d": Vector3(-0.16, 0, 0),
			"pulso_e": Vector3(0.55, 0, 0), "pulso_d": Vector3(0.55, 0, 0),
			"quadril_e": Vector3(-0.90, -0.08, -0.06), "quadril_d": Vector3(-0.86, 0.08, 0.06),
			"joelho_e": Vector3(1.00, 0, 0), "joelho_d": Vector3(1.04, 0, 0),
			"bacia": Vector3(0.10, 0, 0)}, Vector3(0, -0.33, 0.0)],
		[0.76, {"tronco": Vector3(0.18, 0, 0), "cabeca": Vector3(-0.04, 0.05, 0),
			"ombro_e": Vector3(0.25, 0, -0.30), "ombro_d": Vector3(0.25, 0, 0.30),
			"cotovelo_e": Vector3(-0.35, 0.10, 0), "cotovelo_d": Vector3(-0.35, -0.10, 0),
			"quadril_e": Vector3(-0.40, -0.05, -0.04), "quadril_d": Vector3(-0.36, 0.05, 0.04),
			"joelho_e": Vector3(0.55, 0, 0), "joelho_d": Vector3(0.58, 0, 0)},
			Vector3(0, -0.13, 0.04)],
		[0.90, {"tronco": Vector3(0.08, 0, 0.02), "cabeca": Vector3(0.16, -0.06, 0),
			"ombro_e": Vector3(-0.25, -0.10, -0.22), "ombro_d": Vector3(-0.25, 0.10, 0.22),
			"cotovelo_e": Vector3(-0.85, 0.30, 0), "cotovelo_d": Vector3(-0.85, -0.30, 0),
			"pulso_e": Vector3(0.35, 0, 0), "pulso_d": Vector3(0.35, 0, 0),
			"quadril_e": Vector3(-0.10, -0.03, -0.04), "quadril_d": Vector3(0.0, 0.03, 0.04),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.12, 0, 0)},
			Vector3(0, 0.008, 0.05)],
		[1.0, pe, Vector3(0, 0, 0.05)]]}
	# Inspecao de objeto (micro-cutscene): mao alcanca com
	# antecipacao, pega, traz p/ perto do rosto, gira o objeto no
	# pulso examinando, devolve ao lugar e recua com follow-through.
	# API p/ gameplay: tocar_animacao("inspecionar_objeto"[, dur]);
	# objeto preso em pulso_d entre as fases 0,30 (contato) e 0,88
	# (devolve); animacao_terminou avisa o fim; parar_animacao()
	# pula com crossfade (nenhum movimento travado).
	d["inspecionar_objeto"] = {"dur": 4.6, "quadros": [
		[0.0, pe, z],
		[0.12, {"tronco": Vector3(-0.03, -0.04, 0), "cabeca": Vector3(0.10, -0.08, 0),
			"ombro_d": Vector3(0.14, 0, 0.24), "cotovelo_d": Vector3(-0.38, -0.10, 0),
			"ombro_e": Vector3(-0.06, 0, -0.16), "cotovelo_e": Vector3(-0.40, 0.15, 0)},
			Vector3(0, -0.008, -0.012)],
		[0.30, {"tronco": Vector3(0.20, -0.10, 0.02), "cabeca": Vector3(0.26, -0.14, 0.03),
			"ombro_d": Vector3(-0.92, 0.08, 0.30), "cotovelo_d": Vector3(-0.30, -0.12, 0),
			"pulso_d": Vector3(-0.18, 0.10, 0),
			"ombro_e": Vector3(0.18, 0, -0.30), "cotovelo_e": Vector3(-0.35, 0.12, 0),
			"quadril_e": Vector3(-0.24, 0, -0.05), "quadril_d": Vector3(0.08, 0, 0.05),
			"joelho_e": Vector3(0.36, 0, 0), "joelho_d": Vector3(0.16, 0, 0)},
			Vector3(0.008, -0.035, 0.045)],
		[0.45, {"tronco": Vector3(0.10, -0.05, 0.01), "cabeca": Vector3(0.30, -0.10, 0.08),
			"ombro_d": Vector3(-0.62, 0.18, 0.34), "cotovelo_d": Vector3(-1.45, -0.35, 0),
			"pulso_d": Vector3(-0.30, -0.45, 0.25),
			"ombro_e": Vector3(-0.35, -0.05, -0.24), "cotovelo_e": Vector3(-0.95, 0.30, 0)},
			Vector3(0.004, -0.015, 0.02)],
		[0.58, {"tronco": Vector3(0.08, 0.03, -0.01), "cabeca": Vector3(0.26, 0.08, -0.10),
			"ombro_d": Vector3(-0.58, -0.12, 0.30), "cotovelo_d": Vector3(-1.55, -0.15, 0),
			"pulso_d": Vector3(0.25, 0.85, -0.40)}, Vector3(0, -0.012, 0.018)],
		[0.72, {"tronco": Vector3(0.09, -0.03, 0.01), "cabeca": Vector3(0.32, -0.06, 0.12),
			"ombro_d": Vector3(-0.64, 0.14, 0.36), "cotovelo_d": Vector3(-1.40, -0.40, 0),
			"pulso_d": Vector3(-0.42, -0.70, 0.35),
			"ombro_e": Vector3(-0.42, -0.08, -0.22), "cotovelo_e": Vector3(-1.05, 0.35, 0)},
			Vector3(0.003, -0.014, 0.02)],
		[0.88, {"tronco": Vector3(0.19, -0.09, 0.02), "cabeca": Vector3(0.24, -0.12, 0.02),
			"ombro_d": Vector3(-0.90, 0.08, 0.30), "cotovelo_d": Vector3(-0.34, -0.12, 0),
			"pulso_d": Vector3(-0.10, 0.05, 0),
			"ombro_e": Vector3(0.14, 0, -0.28), "cotovelo_e": Vector3(-0.38, 0.12, 0)},
			Vector3(0.008, -0.032, 0.042)],
		[1.0, pe, Vector3(0, 0, 0.01)]]}
	# --- Frente 200: janela + cafe (clima leve da manha/noite) ---
	# Apoiar na janela: antebracos no peitoril, peso transfere,
	# olhar varre a paisagem e volta (loop, segura a pose).
	d["janela_apoiar"] = {"dur": 5.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.16, 0, 0.02), "cabeca": Vector3(-0.06, -0.28, 0.05),
			"ombro_e": Vector3(-0.72, -0.10, -0.30), "ombro_d": Vector3(-0.72, 0.10, 0.30),
			"cotovelo_e": Vector3(-0.95, 0.35, 0), "cotovelo_d": Vector3(-0.95, -0.35, 0),
			"pulso_e": Vector3(0.30, 0, 0), "pulso_d": Vector3(0.30, 0, 0),
			"quadril_e": Vector3(-0.16, 0, -0.05), "quadril_d": Vector3(0.10, 0, 0.06),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.14, 0, 0),
			"bacia": Vector3(0.04, 0, 0.03)}, Vector3(-0.015, -0.030, 0.055)],
		[0.32, {"tronco": Vector3(0.17, 0.10, -0.02), "cabeca": Vector3(-0.10, 0.30, -0.04),
			"ombro_e": Vector3(-0.70, -0.08, -0.32), "ombro_d": Vector3(-0.74, 0.12, 0.28)},
			Vector3(0.018, -0.032, 0.058)],
		[0.58, {"tronco": Vector3(0.15, 0.04, 0.01), "cabeca": Vector3(0.04, 0.08, 0.02),
			"cotovelo_d": Vector3(-1.25, -0.45, 0), "pulso_d": Vector3(-0.15, 0, 0)},
			Vector3(0.006, -0.028, 0.052)],
		[0.82, {"tronco": Vector3(0.18, -0.06, 0.03), "cabeca": Vector3(-0.04, -0.20, 0.06),
			"cotovelo_d": Vector3(-0.95, -0.35, 0), "pulso_d": Vector3(0.30, 0, 0)},
			Vector3(-0.012, -0.031, 0.056)],
		[1.0, {}, z]]}
	(d["janela_apoiar"]["quadros"] as Array)[4][1] = (d["janela_apoiar"]["quadros"] as Array)[0][1]
	(d["janela_apoiar"]["quadros"] as Array)[4][2] = (d["janela_apoiar"]["quadros"] as Array)[0][2]
	# Pegar xicara: alcanca a alca com cuidado, levanta nivelada e
	# traz p/ perto do peito (segura; objeto em pulso_d de 0,42).
	d["pegar_xicara"] = {"dur": 2.2, "segura": true, "quadros": [
		[0.0, pe, z],
		[0.24, {"tronco": Vector3(0.18, -0.06, 0), "cabeca": Vector3(0.32, -0.10, 0),
			"ombro_d": Vector3(-0.60, 0.05, 0.26), "cotovelo_d": Vector3(-0.45, -0.12, 0),
			"pulso_d": Vector3(-0.10, 0, 0),
			"ombro_e": Vector3(-0.10, 0, -0.20), "cotovelo_e": Vector3(-0.55, 0.18, 0)},
			Vector3(0.005, -0.025, 0.03)],
		[0.42, {"tronco": Vector3(0.30, -0.08, 0.01), "cabeca": Vector3(0.36, -0.12, 0),
			"ombro_d": Vector3(-0.85, 0.08, 0.28), "cotovelo_d": Vector3(-0.35, -0.10, 0),
			"pulso_d": Vector3(0.05, 0, 0),
			"quadril_e": Vector3(-0.28, 0, -0.05), "quadril_d": Vector3(0.08, 0, 0.05),
			"joelho_e": Vector3(0.42, 0, 0), "joelho_d": Vector3(0.18, 0, 0)},
			Vector3(0.008, -0.07, 0.045)],
		[0.68, {"tronco": Vector3(0.14, -0.03, 0), "cabeca": Vector3(0.24, -0.06, 0.03),
			"ombro_d": Vector3(-0.55, 0.12, 0.32), "cotovelo_d": Vector3(-1.05, -0.25, 0),
			"pulso_d": Vector3(-0.05, 0, 0)}, Vector3(0.003, -0.02, 0.02)],
		[1.0, {"tronco": Vector3(0.08, -0.02, 0), "cabeca": Vector3(0.16, -0.04, 0.04),
			"ombro_d": Vector3(-0.48, 0.14, 0.34), "cotovelo_d": Vector3(-1.18, -0.30, 0),
			"pulso_d": Vector3(-0.02, 0, 0),
			"ombro_e": Vector3(-0.14, 0, -0.22), "cotovelo_e": Vector3(-0.65, 0.20, 0)},
			Vector3(0, -0.010, 0.012)]]}
	# Subir escada com xicara (loop): passos curtos e cuidadosos,
	# mao da xicara nivelada (pulso compensa), outra mao no corrimao,
	# olhar alterna degrau/xicara. Quem move a raiz e o gameplay.
	d["subir_escada_xicara"] = {"dur": 1.9, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.14, -0.05, 0.02), "cabeca": Vector3(0.30, -0.08, 0),
			"ombro_d": Vector3(-0.48, 0.14, 0.34), "cotovelo_d": Vector3(-1.18, -0.30, 0),
			"pulso_d": Vector3(-0.02, 0, 0),
			"ombro_e": Vector3(-0.55, -0.15, -0.42), "cotovelo_e": Vector3(-0.55, 0.25, 0),
			"quadril_e": Vector3(-0.85, 0, -0.05), "quadril_d": Vector3(0.18, 0, 0.05),
			"joelho_e": Vector3(1.25, 0, 0), "joelho_d": Vector3(0.30, 0, 0),
			"tornozelo_e": Vector3(-0.25, 0, 0), "tornozelo_d": Vector3(0.35, 0, 0)},
			Vector3(0.01, -0.035, 0)],
		[0.28, {"tronco": Vector3(0.16, 0.02, -0.01), "cabeca": Vector3(0.22, 0.02, 0.02),
			"pulso_d": Vector3(0.10, 0, -0.06),
			"quadril_e": Vector3(-0.45, 0, -0.05), "quadril_d": Vector3(-0.35, 0, 0.05),
			"joelho_e": Vector3(0.65, 0, 0), "joelho_d": Vector3(0.95, 0, 0),
			"tornozelo_e": Vector3(0.05, 0, 0), "tornozelo_d": Vector3(-0.20, 0, 0)},
			Vector3(-0.008, 0.012, 0)],
		[0.55, {"tronco": Vector3(0.14, 0.05, -0.02), "cabeca": Vector3(0.12, 0.10, 0.04),
			"pulso_d": Vector3(-0.08, 0, 0.05),
			"ombro_e": Vector3(-0.62, -0.18, -0.45), "cotovelo_e": Vector3(-0.45, 0.28, 0),
			"quadril_e": Vector3(0.18, 0, -0.05), "quadril_d": Vector3(-0.85, 0, 0.05),
			"joelho_e": Vector3(0.30, 0, 0), "joelho_d": Vector3(1.25, 0, 0),
			"tornozelo_e": Vector3(0.35, 0, 0), "tornozelo_d": Vector3(-0.25, 0, 0)},
			Vector3(-0.01, -0.035, 0)],
		[0.80, {"tronco": Vector3(0.15, -0.02, 0.01), "cabeca": Vector3(0.26, -0.04, 0),
			"pulso_d": Vector3(0.08, 0, -0.04),
			"quadril_e": Vector3(-0.38, 0, -0.05), "quadril_d": Vector3(-0.42, 0, 0.05),
			"joelho_e": Vector3(0.92, 0, 0), "joelho_d": Vector3(0.62, 0, 0),
			"tornozelo_e": Vector3(-0.18, 0, 0), "tornozelo_d": Vector3(0.04, 0, 0)},
			Vector3(0.008, 0.012, 0)],
		[1.0, {}, z]]}
	(d["subir_escada_xicara"]["quadros"] as Array)[4][1] = (d["subir_escada_xicara"]["quadros"] as Array)[0][1]
	(d["subir_escada_xicara"]["quadros"] as Array)[4][2] = (d["subir_escada_xicara"]["quadros"] as Array)[0][2]
	# Beber cafe olhando a paisagem (loop): gole lento, abaixa a
	# xicara, olhar longe com suspiro leve, outro gole.
	d["beber_cafe_paisagem"] = {"dur": 5.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.05, 0, 0.02), "cabeca": Vector3(-0.08, -0.22, 0.05),
			"ombro_d": Vector3(-0.48, 0.14, 0.34), "cotovelo_d": Vector3(-1.18, -0.30, 0),
			"pulso_d": Vector3(-0.02, 0, 0),
			"ombro_e": Vector3(-0.30, 0, -0.38), "cotovelo_e": Vector3(-0.85, 0.30, 0),
			"quadril_e": Vector3(-0.10, 0, -0.05), "quadril_d": Vector3(0.08, 0, 0.06),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.12, 0, 0)},
			Vector3(-0.01, -0.012, 0.02)],
		[0.22, {"tronco": Vector3(0.06, 0.03, 0.01), "cabeca": Vector3(-0.16, -0.05, 0.02),
			"ombro_d": Vector3(-0.42, 0.18, 0.36), "cotovelo_d": Vector3(-1.95, -0.40, 0),
			"pulso_d": Vector3(-0.35, 0, 0)}, Vector3(-0.006, -0.008, 0.025)],
		[0.38, {"tronco": Vector3(0.05, 0.04, 0.01), "cabeca": Vector3(-0.22, -0.02, 0.02),
			"cotovelo_d": Vector3(-2.05, -0.42, 0), "pulso_d": Vector3(-0.55, 0, 0)},
			Vector3(-0.005, -0.006, 0.026)],
		[0.55, {"tronco": Vector3(0.04, -0.02, 0.03), "cabeca": Vector3(-0.10, 0.24, 0.07),
			"ombro_d": Vector3(-0.50, 0.12, 0.32), "cotovelo_d": Vector3(-1.10, -0.28, 0),
			"pulso_d": Vector3(0.02, 0, 0)}, Vector3(0.008, -0.014, 0.018)],
		[0.80, {"tronco": Vector3(0.03, -0.04, 0.02), "cabeca": Vector3(-0.04, 0.10, 0.10),
			"ombro_e": Vector3(-0.38, 0, -0.42), "cotovelo_e": Vector3(-0.70, 0.25, 0)},
			Vector3(0.012, -0.016, 0.015)],
		[1.0, {}, z]]}
	(d["beber_cafe_paisagem"]["quadros"] as Array)[5][1] = (d["beber_cafe_paisagem"]["quadros"] as Array)[0][1]
	(d["beber_cafe_paisagem"]["quadros"] as Array)[5][2] = (d["beber_cafe_paisagem"]["quadros"] as Array)[0][2]
	# --- Onda 500: NPC vivo na casa/rua (298-305). Loops de
	# tarefa domestica/rua p/ elenco e vizinhos; objeto/camera
	# sao do gameplay, aqui so corpo/peso/olhar.
	# 298) Mexer panela: colher gira, outra mao segura a panela,
	# tronco acompanha e o olhar fica no fogao.
	d["mexer_panela"] = {"dur": 3.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.14, 0, 0), "cabeca": Vector3(0.30, -0.06, 0),
			"ombro_d": Vector3(-0.62, 0.10, 0.26), "cotovelo_d": Vector3(-0.72, -0.30, 0),
			"pulso_d": Vector3(-0.25, 0, 0),
			"ombro_e": Vector3(-0.48, -0.12, -0.20), "cotovelo_e": Vector3(-0.55, 0.28, 0),
			"quadril_e": Vector3(-0.08, 0, -0.05), "quadril_d": Vector3(0.05, 0, 0.05),
			"joelho_e": Vector3(0.12, 0, 0), "joelho_d": Vector3(0.08, 0, 0)},
			Vector3(0.01, -0.012, 0.02)],
		[0.25, {"tronco": Vector3(0.15, 0.06, -0.02), "cabeca": Vector3(0.32, 0.04, 0.03),
			"ombro_d": Vector3(-0.70, 0.22, 0.20), "cotovelo_d": Vector3(-0.58, -0.42, 0),
			"pulso_d": Vector3(0.10, 0.15, 0.12)}, Vector3(0.016, -0.014, 0.022)],
		[0.50, {"tronco": Vector3(0.13, -0.02, 0.02), "cabeca": Vector3(0.28, -0.10, -0.02),
			"ombro_d": Vector3(-0.54, -0.02, 0.32), "cotovelo_d": Vector3(-0.88, -0.18, 0),
			"pulso_d": Vector3(-0.40, -0.12, -0.10)}, Vector3(-0.006, -0.010, 0.018)],
		[0.75, {"tronco": Vector3(0.16, -0.07, 0.01), "cabeca": Vector3(0.34, -0.02, 0),
			"ombro_d": Vector3(-0.66, 0.16, 0.24), "cotovelo_d": Vector3(-0.66, -0.38, 0),
			"pulso_d": Vector3(0.02, 0.10, 0.08)}, Vector3(0.012, -0.015, 0.021)],
		[1.0, {}, z]]}
	(d["mexer_panela"]["quadros"] as Array)[4][1] = (d["mexer_panela"]["quadros"] as Array)[0][1]
	(d["mexer_panela"]["quadros"] as Array)[4][2] = (d["mexer_panela"]["quadros"] as Array)[0][2]
	# 299) Lavar louca: esfrega em circulo, enxagua sacudindo,
	# ombros sobem no esforco, peso troca de pe.
	d["lavar_louca"] = {"dur": 3.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.17, 0, 0), "cabeca": Vector3(0.34, 0, 0),
			"ombro_e": Vector3(-0.58, -0.10, -0.22), "cotovelo_e": Vector3(-0.85, 0.30, 0),
			"ombro_d": Vector3(-0.60, 0.14, 0.24), "cotovelo_d": Vector3(-0.95, -0.32, 0),
			"pulso_d": Vector3(-0.30, 0, 0),
			"quadril_e": Vector3(-0.10, 0, -0.06), "quadril_d": Vector3(0.04, 0, 0.06),
			"joelho_e": Vector3(0.14, 0, 0), "joelho_d": Vector3(0.07, 0, 0)},
			Vector3(-0.012, -0.014, 0.02)],
		[0.28, {"tronco": Vector3(0.18, 0.05, -0.03), "cabeca": Vector3(0.36, 0.08, 0.04),
			"ombro_d": Vector3(-0.72, 0.24, 0.18), "cotovelo_d": Vector3(-0.72, -0.48, 0),
			"pulso_d": Vector3(0.18, 0.20, 0.15)}, Vector3(0.010, -0.016, 0.022)],
		[0.55, {"tronco": Vector3(0.15, -0.04, 0.02), "cabeca": Vector3(0.30, -0.06, -0.03),
			"ombro_e": Vector3(-0.66, -0.20, -0.16), "cotovelo_e": Vector3(-0.70, 0.42, 0),
			"ombro_d": Vector3(-0.50, 0.02, 0.30), "cotovelo_d": Vector3(-1.10, -0.20, 0),
			"pulso_d": Vector3(-0.45, -0.10, -0.12)}, Vector3(-0.014, -0.012, 0.019)],
		[0.80, {"tronco": Vector3(0.12, 0.02, 0), "cabeca": Vector3(0.22, 0.14, 0.02),
			"ombro_d": Vector3(-0.78, 0.18, 0.34), "cotovelo_d": Vector3(-0.45, -0.30, 0),
			"pulso_d": Vector3(0.35, 0, 0.20)}, Vector3(0.008, -0.008, 0.024)],
		[1.0, {}, z]]}
	(d["lavar_louca"]["quadros"] as Array)[4][1] = (d["lavar_louca"]["quadros"] as Array)[0][1]
	(d["lavar_louca"]["quadros"] as Array)[4][2] = (d["lavar_louca"]["quadros"] as Array)[0][2]
	# 300) Varrer o chao: vassoura varre lateral, tronco gira
	# junto, peso transfere e o olhar segue a sujeira.
	d["varrer_chao"] = {"dur": 2.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.24, -0.18, 0.04), "cabeca": Vector3(0.36, -0.22, 0),
			"ombro_e": Vector3(-0.72, -0.25, -0.18), "cotovelo_e": Vector3(-0.55, 0.30, 0),
			"ombro_d": Vector3(-0.42, 0.20, 0.30), "cotovelo_d": Vector3(-0.95, -0.35, 0),
			"quadril_e": Vector3(-0.22, 0, -0.08), "quadril_d": Vector3(0.12, 0, 0.08),
			"joelho_e": Vector3(0.24, 0, 0), "joelho_d": Vector3(0.10, 0, 0)},
			Vector3(-0.03, -0.020, 0.01)],
		[0.32, {"tronco": Vector3(0.27, 0.02, 0), "cabeca": Vector3(0.38, -0.02, 0),
			"ombro_e": Vector3(-0.62, -0.10, -0.24), "cotovelo_e": Vector3(-0.72, 0.22, 0),
			"ombro_d": Vector3(-0.55, 0.05, 0.24), "cotovelo_d": Vector3(-0.80, -0.28, 0)},
			Vector3(0.0, -0.026, 0.03)],
		[0.58, {"tronco": Vector3(0.24, 0.22, -0.04), "cabeca": Vector3(0.36, 0.24, 0),
			"ombro_e": Vector3(-0.45, 0.05, -0.30), "cotovelo_e": Vector3(-0.95, 0.18, 0),
			"ombro_d": Vector3(-0.68, -0.08, 0.16), "cotovelo_d": Vector3(-0.52, -0.22, 0),
			"quadril_e": Vector3(0.10, 0, -0.08), "quadril_d": Vector3(-0.20, 0, 0.08),
			"joelho_e": Vector3(0.10, 0, 0), "joelho_d": Vector3(0.22, 0, 0)},
			Vector3(0.032, -0.020, 0.01)],
		[0.82, {"tronco": Vector3(0.20, 0.06, -0.01), "cabeca": Vector3(0.30, 0.10, 0),
			"ombro_e": Vector3(-0.58, -0.05, -0.26), "cotovelo_e": Vector3(-0.80, 0.25, 0),
			"ombro_d": Vector3(-0.50, 0.10, 0.26), "cotovelo_d": Vector3(-0.88, -0.30, 0)},
			Vector3(0.012, -0.016, 0.02)],
		[1.0, {}, z]]}
	(d["varrer_chao"]["quadros"] as Array)[4][1] = (d["varrer_chao"]["quadros"] as Array)[0][1]
	(d["varrer_chao"]["quadros"] as Array)[4][2] = (d["varrer_chao"]["quadros"] as Array)[0][2]
	# 301) Ler livro sentado: segura com as duas maos, olhar
	# varre as linhas e vira a pagina no fim do ciclo.
	d["ler_livro"] = {"dur": 5.2, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.10, 0, 0.02), "cabeca": Vector3(0.30, -0.16, 0.03),
			"ombro_e": Vector3(-0.46, -0.16, -0.14), "cotovelo_e": Vector3(-1.05, 0.38, 0),
			"ombro_d": Vector3(-0.46, 0.16, 0.14), "cotovelo_d": Vector3(-1.05, -0.38, 0),
			"pulso_e": Vector3(-0.20, 0, 0), "pulso_d": Vector3(-0.20, 0, 0),
			"quadril_e": Vector3(-1.42, -0.10, -0.05), "quadril_d": Vector3(-1.36, 0.10, 0.05),
			"joelho_e": Vector3(1.40, 0, 0), "joelho_d": Vector3(1.46, 0, 0),
			"tornozelo_e": Vector3(0.03, 0, 0), "tornozelo_d": Vector3(0.05, 0, 0)},
			Vector3(0, -0.42, 0.02)],
		[0.35, {"cabeca": Vector3(0.32, 0.02, 0.01),
			"tronco": Vector3(0.11, 0.02, 0.01)}, Vector3(0.004, -0.42, 0.022)],
		[0.62, {"cabeca": Vector3(0.30, 0.17, -0.02),
			"tronco": Vector3(0.10, 0.04, 0)}, Vector3(0.006, -0.42, 0.02)],
		[0.78, {"cabeca": Vector3(0.28, 0.10, 0),
			"ombro_d": Vector3(-0.52, 0.26, 0.22), "cotovelo_d": Vector3(-0.78, -0.55, 0),
			"pulso_d": Vector3(0.30, -0.30, 0.15)}, Vector3(0.004, -0.418, 0.024)],
		[0.90, {"cabeca": Vector3(0.30, -0.14, 0.03),
			"ombro_d": Vector3(-0.46, 0.16, 0.14), "cotovelo_d": Vector3(-1.05, -0.38, 0),
			"pulso_d": Vector3(-0.20, 0, 0)}, Vector3(0, -0.42, 0.02)],
		[1.0, {}, z]]}
	(d["ler_livro"]["quadros"] as Array)[5][1] = (d["ler_livro"]["quadros"] as Array)[0][1]
	(d["ler_livro"]["quadros"] as Array)[5][2] = (d["ler_livro"]["quadros"] as Array)[0][2]
	# 302) Acenar na rua: braco alto acena p/ vizinho, cabeca
	# acena junto e o peso apoia num pe so.
	d["acenar_rua"] = {"dur": 2.6, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.02, -0.06, 0.03), "cabeca": Vector3(-0.06, 0.18, 0.05),
			"ombro_d": Vector3(-0.20, 0, 2.55), "cotovelo_d": Vector3(-0.35, 0, 0.55),
			"ombro_e": Vector3(0.05, 0, -0.18), "cotovelo_e": Vector3(-0.35, 0, 0),
			"quadril_e": Vector3(-0.12, 0, -0.05), "quadril_d": Vector3(0.06, 0, 0.07),
			"joelho_e": Vector3(0.16, 0, 0), "joelho_d": Vector3(0.08, 0, 0)},
			Vector3(-0.015, -0.008, 0)],
		[0.22, {"cabeca": Vector3(-0.04, 0.20, -0.04),
			"ombro_d": Vector3(-0.16, 0, 2.62), "cotovelo_d": Vector3(-0.30, 0, 1.05)},
			Vector3(-0.016, -0.006, 0)],
		[0.45, {"cabeca": Vector3(-0.07, 0.16, 0.06),
			"ombro_d": Vector3(-0.24, 0, 2.48), "cotovelo_d": Vector3(-0.42, 0, 0.25)},
			Vector3(-0.014, -0.009, 0)],
		[0.68, {"cabeca": Vector3(-0.05, 0.19, -0.03),
			"ombro_d": Vector3(-0.17, 0, 2.60), "cotovelo_d": Vector3(-0.32, 0, 0.95)},
			Vector3(-0.016, -0.007, 0)],
		[0.88, {"tronco": Vector3(0.03, -0.04, 0.02),
			"ombro_d": Vector3(-0.35, 0, 1.85), "cotovelo_d": Vector3(-0.45, 0, 0.45)},
			Vector3(-0.010, -0.008, 0)],
		[1.0, {}, z]]}
	(d["acenar_rua"]["quadros"] as Array)[5][1] = (d["acenar_rua"]["quadros"] as Array)[0][1]
	(d["acenar_rua"]["quadros"] as Array)[5][2] = (d["acenar_rua"]["quadros"] as Array)[0][2]
	# 303) Passear com cachorro: guia na mao baixa a frente,
	# olhar desce p/ o cao e o braco cede no puxao leve.
	d["passear_cachorro"] = {"dur": 3.4, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.06, 0.05, 0), "cabeca": Vector3(0.16, 0.12, 0),
			"ombro_d": Vector3(-0.42, 0.08, 0.22), "cotovelo_d": Vector3(-0.55, -0.18, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(0.08, 0, -0.16), "cotovelo_e": Vector3(-0.38, 0, 0),
			"quadril_e": Vector3(-0.18, 0, -0.05), "quadril_d": Vector3(0.10, 0, 0.05),
			"joelho_e": Vector3(0.20, 0, 0), "joelho_d": Vector3(0.10, 0, 0)},
			Vector3(0.008, -0.010, 0.01)],
		[0.30, {"tronco": Vector3(0.08, 0.09, -0.02), "cabeca": Vector3(0.34, 0.20, 0.04),
			"ombro_d": Vector3(-0.55, 0.14, 0.28), "cotovelo_d": Vector3(-0.38, -0.12, 0)},
			Vector3(0.014, -0.014, 0.025)],
		[0.52, {"tronco": Vector3(0.05, 0.02, 0.01), "cabeca": Vector3(0.10, -0.08, 0),
			"ombro_d": Vector3(-0.38, 0.04, 0.20), "cotovelo_d": Vector3(-0.62, -0.22, 0)},
			Vector3(0.004, -0.008, 0.008)],
		[0.78, {"tronco": Vector3(0.07, -0.04, 0.02), "cabeca": Vector3(0.26, -0.18, -0.03),
			"ombro_e": Vector3(-0.25, 0, -0.28), "cotovelo_e": Vector3(-0.65, 0.15, 0)},
			Vector3(-0.008, -0.011, 0.012)],
		[1.0, {}, z]]}
	(d["passear_cachorro"]["quadros"] as Array)[4][1] = (d["passear_cachorro"]["quadros"] as Array)[0][1]
	(d["passear_cachorro"]["quadros"] as Array)[4][2] = (d["passear_cachorro"]["quadros"] as Array)[0][2]
	# 304) Regar planta: regador inclina pelo pulso, varre
	# devagar de um vaso p/ outro, outra mao apoia no joelho.
	d["regar_planta"] = {"dur": 4.4, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.16, -0.10, 0.02), "cabeca": Vector3(0.32, -0.18, 0),
			"ombro_d": Vector3(-0.58, 0.12, 0.30), "cotovelo_d": Vector3(-0.62, -0.28, 0),
			"pulso_d": Vector3(-0.15, 0, 0),
			"ombro_e": Vector3(-0.35, 0, -0.30), "cotovelo_e": Vector3(-0.45, 0.15, 0),
			"quadril_e": Vector3(-0.14, 0, -0.06), "quadril_d": Vector3(0.08, 0, 0.06),
			"joelho_e": Vector3(0.18, 0, 0), "joelho_d": Vector3(0.09, 0, 0)},
			Vector3(-0.012, -0.014, 0.015)],
		[0.28, {"tronco": Vector3(0.18, -0.04, 0.01), "cabeca": Vector3(0.34, -0.10, 0.02),
			"pulso_d": Vector3(-0.62, 0, 0.18),
			"ombro_d": Vector3(-0.64, 0.16, 0.32)}, Vector3(-0.008, -0.016, 0.018)],
		[0.55, {"tronco": Vector3(0.16, 0.10, -0.02), "cabeca": Vector3(0.32, 0.16, -0.02),
			"ombro_d": Vector3(-0.60, -0.06, 0.22), "cotovelo_d": Vector3(-0.58, -0.18, 0),
			"pulso_d": Vector3(-0.58, 0, 0.12)}, Vector3(0.014, -0.015, 0.016)],
		[0.80, {"tronco": Vector3(0.13, 0.04, 0), "cabeca": Vector3(0.26, 0.06, 0),
			"pulso_d": Vector3(-0.10, 0, 0),
			"ombro_d": Vector3(-0.50, 0.06, 0.26)}, Vector3(0.006, -0.012, 0.014)],
		[1.0, {}, z]]}
	(d["regar_planta"]["quadros"] as Array)[4][1] = (d["regar_planta"]["quadros"] as Array)[0][1]
	(d["regar_planta"]["quadros"] as Array)[4][2] = (d["regar_planta"]["quadros"] as Array)[0][2]
	# 305) Dobrar roupa: alisa com as palmas, dobra trazendo as
	# maos p/ o centro e empilha do lado.
	d["dobrar_roupa"] = {"dur": 3.8, "loop": true, "quadros": [
		[0.0, {"tronco": Vector3(0.15, 0, 0), "cabeca": Vector3(0.32, 0, 0),
			"ombro_e": Vector3(-0.55, -0.18, -0.28), "cotovelo_e": Vector3(-0.62, 0.35, 0),
			"ombro_d": Vector3(-0.55, 0.18, 0.28), "cotovelo_d": Vector3(-0.62, -0.35, 0),
			"pulso_e": Vector3(-0.25, 0, 0), "pulso_d": Vector3(-0.25, 0, 0),
			"quadril_e": Vector3(-0.09, 0, -0.05), "quadril_d": Vector3(0.05, 0, 0.05),
			"joelho_e": Vector3(0.12, 0, 0), "joelho_d": Vector3(0.08, 0, 0)},
			Vector3(0, -0.013, 0.02)],
		[0.26, {"tronco": Vector3(0.17, 0.03, -0.02), "cabeca": Vector3(0.34, 0.06, 0.02),
			"ombro_e": Vector3(-0.62, -0.28, -0.34), "cotovelo_e": Vector3(-0.48, 0.45, 0),
			"ombro_d": Vector3(-0.62, 0.28, 0.34), "cotovelo_d": Vector3(-0.48, -0.45, 0)},
			Vector3(0.006, -0.016, 0.024)],
		[0.52, {"tronco": Vector3(0.14, -0.02, 0.01), "cabeca": Vector3(0.30, -0.04, 0),
			"ombro_e": Vector3(-0.50, 0.10, -0.10), "cotovelo_e": Vector3(-0.85, 0.20, 0),
			"ombro_d": Vector3(-0.50, -0.10, 0.10), "cotovelo_d": Vector3(-0.85, -0.20, 0),
			"pulso_e": Vector3(0.15, 0, 0), "pulso_d": Vector3(0.15, 0, 0)},
			Vector3(-0.004, -0.012, 0.022)],
		[0.78, {"tronco": Vector3(0.15, 0.14, -0.03), "cabeca": Vector3(0.28, 0.22, 0),
			"ombro_e": Vector3(-0.45, 0.05, -0.22), "cotovelo_e": Vector3(-0.70, 0.30, 0),
			"ombro_d": Vector3(-0.68, 0.30, 0.42), "cotovelo_d": Vector3(-0.55, -0.40, 0)},
			Vector3(0.018, -0.014, 0.02)],
		[1.0, {}, z]]}
	(d["dobrar_roupa"]["quadros"] as Array)[4][1] = (d["dobrar_roupa"]["quadros"] as Array)[0][1]
	(d["dobrar_roupa"]["quadros"] as Array)[4][2] = (d["dobrar_roupa"]["quadros"] as Array)[0][2]
	return d
