extends Node3D
## Capítulo 1 — prólogo + sequência obrigatória do início, jogável:
## 0) PRÓLOGO (~6min37 sem pular, pulável; falas com intervalo entre elas): cidade normal, café com a família,
##    jornais/TV da guerra, mensagem do Kaick, explosão, apagão de 2 dias
## 1) acordar e sair dos escombros ferido, mancando
## 2) pertences na casa destruída, sem marcador
## 3) rádio no meio dos escombros: Amaric fragmentado ("...estou na
##    Barr...") e corte definitivo — sem contato recorrente depois
## 4) Marley se recompõe (Barra) e a placa da Farolândia define o
## destino: CHEGAR AO FAROL (capitulo1.gd manda na sequência)
## 5) porta de madeira como ponte sobre o vão da rua
## 6) voz -> 7) resgate da vizinha + ESCOLHA MORAL
## 8) área comercial (Mercado Ultra é cenário, não destino):
## contaminados Cena 7 -> 9) limite leste -> avenida do farol:
## viga/carro/corda Canal 4/alambrado/passagem estreita (sem volta)
## 10) praça do Farol: tiros, encontro com Kaick, suprimentos com
## Kaick acompanhando, saída cooperativa, tela Capítulo 1/2 Atalaia.

const MundoScript := preload("res://scripts/mundo.gd")
const PlayerScript := preload("res://scripts/player.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Prologo := preload("res://scripts/prologo.gd")
const C := preload("res://scripts/construtor.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const CorpoHumano := preload("res://scripts/corpo_mint.gd")
const Capitulo1 := preload("res://scripts/capitulo1.gd")
# Integração (Frente H): IA/sistemas/core ligados de verdade no loop.
const ContaminadoNo := preload("res://scripts/ia/contaminado_no.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const MaquinaEstados := preload("res://scripts/core/maquina_estados.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

const CAMINHO_SAVE: String = "user://progresso.json"
const VERSAO_SAVE: int = 1
# Área comercial (frente do Mercado Ultra): 4 contaminados humanos —
# o primeiro sentado (Cena 7 do roteiro), dois em patrulha curta, um
# em repouso. Dormem invisíveis até o gatilho da Cena 7 (etapa MERCADO).
const CONTAMINADOS_AREA: Array = [
	{"pos": Vector3(36.5, 0.0, 0.5), "rot": -0.8, "seed": 7101,
		"agressividade": 0.62, "sentado": true, "altura": 1.74,
		"pele": Color(0.55, 0.5, 0.44), "camisa": Color(0.34, 0.3, 0.26)},
	{"pos": Vector3(36.0, 0.0, 3.2), "rot": -1.57, "seed": 7232,
		"agressividade": 0.72, "sentado": false, "altura": 1.82,
		"pele": Color(0.47, 0.35, 0.27), "camisa": Color(0.26, 0.3, 0.34),
		"waypoints": [Vector3(33.0, 0.0, 3.2), Vector3(39.0, 0.0, 3.2)]},
	{"pos": Vector3(41.0, 0.0, -1.5), "rot": 0.4, "seed": 7363,
		"agressividade": 0.48, "sentado": false, "altura": 1.66,
		"pele": Color(0.62, 0.48, 0.38), "camisa": Color(0.4, 0.32, 0.3),
		"waypoints": [Vector3(41.0, 0.0, -1.5), Vector3(44.0, 0.0, 2.0)]},
	{"pos": Vector3(45.5, 0.0, -3.0), "rot": -2.2, "seed": 7494,
		"agressividade": 0.84, "sentado": false, "altura": 1.78,
		"pele": Color(0.52, 0.4, 0.32), "camisa": Color(0.3, 0.3, 0.26)}]

# Esconderijos plausíveis da área comercial pra busca da IA (Frente
# AE): interior do mercado (prateleiras/balcão), carro queimado,
# calçada da máscara e esquina leste — cobertura real do cenário,
# não pontos mágicos. A IA escolhe até 2 perto da última posição.
const ESCONDERIJOS_COMERCIAL: Array = [
	Vector3(33.0, 0.0, -6.0), Vector3(42.0, 0.0, -6.0),
	Vector3(36.6, 0.0, -8.6), Vector3(30.0, 0.0, 8.8),
	Vector3(25.2, 0.0, -4.6), Vector3(45.0, 0.0, 4.0)]

# FIM = tela Capítulo 1 concluído. Valores novos no fim (save antigo
# continua legível: MERCADO/FIM mantêm os números).
enum Etapa { PROLOGO, ESCOMBROS, PERTENCES, RADIO, RECOMPOR, PORTA, ATRAVESSAR, VOZ, RESGATE, MERCADO, FIM, ESCOLHA, ROTA, FAROL, SUPRIMENTOS, COOPERATIVO, DESPEDIDA }

var _mundo: Node3D
var _marley: CharacterBody3D
var _hud: CanvasLayer
var _etapa: int = Etapa.PROLOGO
var _falas: Array = []
var _fala_tempo: float = 0.0
# Intervalo entre falas: a legenda atual sai e só depois do respiro
# (Prologo.intervalo_entre) a próxima entra — nunca uma em cima da
# outra, nem quando a fila recebe fala nova no meio.
var _fala_ativa: bool = false
var _em_intervalo_fala: bool = false
var _intervalo_fala_restante: float = 0.0
var _ultima_fala_texto: String = ""
var _em_cutscene: bool = false
var _pertences: Dictionary = {}
var _carregando_porta: bool = false
var _ponte_pronta: bool = false
var _marta: Node3D
var _contaminados: Array = []       # nós contaminado_no.gd (IA viva)
var _corpos_contaminados: Array = []  # corpo visual filho de cada nó
var _grupo_alerta: RefCounted       # alerta coletivo sem telepatia
var _contaminado_ativo: bool = false  # encontro da área comercial ligado
var _alerta_som_em: Dictionary = {}  # nó -> próximo instante de som
var _chiado: AudioStreamPlayer
var _pausa: PanelContainer
var _pausa_aviso: Label  # resultado do "Salvar checkpoint" (Frente U)
var _interacao_atual: String = ""
# Diretor do prólogo
var _atores: Dictionary = {}
var _passos: Array = []
var _passo_i: int = -1
var _prologo_t: float = 0.0
var _cam_cut: Camera3D
var _cam_de: Vector3
var _cam_para: Vector3
var _alvo_de: Vector3
var _alvo_para: Vector3
var _movimentos: Array = []
var _fade_alvo: float = 0.0
var _fade_atual: float = 0.0
var _flash_atual: float = 0.0
var _tremor: float = 0.0
var _tempo_tremor: float = 0.0  # fase contínua do impacto; evita ruído aleatório por frame
var _som_ambiente: AudioStreamPlayer
var _som_extra: AudioStreamPlayer
# Polimento prólogo/áudio: camada (tensão/avião sob o ambiente), deriva e
# FOV por plano, gestos por passo, ações agendadas (sentar, explosão após
# o silêncio), velocidade de fade por cena e flicker da tela da TV.
var _som_camada: AudioStreamPlayer
var _duracao_atual: float = 1.0
# Respiro sem legenda depois do passo atual do prólogo (ver
# Prologo.intervalo_entre): câmera/atores terminam o plano no
# silêncio e só então a próxima fala entra.
var _intervalo_atual: float = 0.0
var _intervalo_prologo_restante: float = 0.0
var _em_intervalo_prologo: bool = false
var _deriva_atual: Vector3 = Vector3.ZERO
var _alvo_deriva_atual: Vector3 = Vector3.ZERO
var _fov_de: float = 46.0
var _fov_para: float = 46.0
# Exploracao livre da casa (2026-12-23): entre a chamada da
# Marquise e o jantar, e pos-janta ate o cafe na janela do 2o
# andar. Roteiro/falas intactos: o diretor pausa, o jogador
# explora, e o proximo passo do roteiro retoma igual.
var _explorando_casa: bool = false
var _exploracao_antes_feita: bool = false
var _exploracao_pos_feita: bool = false
var _pos_janta: bool = false
var _com_cafe: bool = false
var _inspecao_t: float = 0.0
var _inspecao_no: Node3D
var _cafe_cutscene_t: float = 0.0
var _gestos: Array = []
var _agendadas: Array = []
var _fade_vel: float = 0.55
var _flash_espera: float = 0.0
var _tv_flicker_t: float = 0.0
# Encenação (correção visual): celular fino com tela acesa preso à mão
# direita do Marley (osso pulso_d) ou pousado na mesa do jantar;
# animações nomeadas com fallback p/ gesto.
var _celular: Node3D
var _celular_modo: String = "mao"  # "mao" | "mesa"
var _celular_tela_mat: StandardMaterial3D
var _celular_brilho: float = 0.0
var _celular_transicao: float = 1.0
var _celular_de: Transform3D
var _esqueleto_marley: Skeleton3D
var _gesto_celular_t: float = 0.0
var _anim_parar_em: Dictionary = {}  # ator -> s restantes p/ parar_animacao()
const SENTADO_Y: float = 0.06  # compensa bacia sentada afundada no assento
const CELULAR_MESA_POS := Vector3(2.8, 0.758, -12.92)
# Animação nomeada (frente de personagens) -> gesto atual equivalente,
# usado só se a API de animações ainda não existir no personagem.
const ANIM_FALLBACK: Dictionary = {
	"levantar_sofa": "suspiro", "sentar_sofa": "suspiro",
	"deitar_sofa": "suspiro", "levantar_mesa": "suspiro",
	"sentar_mesa": "suspiro", "deitar_cama": "suspiro",
	"levantar_cama": "suspiro", "espreguicar": "suspiro",
	"proteger_cabeca": "suspiro", "comer": "beber", "beber": "beber",
	"mexer_celular": "celular", "digitar": "celular",
	"servir_mesa": "servir",
	"beijar_cabeca": "beijo", "abracar": "beijo",
	"procurar_caixa": "olhar", "olhar_tv": "olhar",
	"abrir_porta": "enfase",
	"desligar_tv": "enfase", "pegar_prato": "enfase",
	"lavar_louca": "enfase", "guardar_mochila": "enfase",
	"pegar_controle": "enfase", "chamar": "enfase",
}
var _tv_malha: MeshInstance3D
# Ambiente da cidade viva (frente D): era/área + ducking sob diálogo.
var _ambiente_cidade: Node
var _voz_dialogo: Node  # VozDialogo (audio_sintetico, Frente AB)
# Boca sincronizada com a voz (Frente BQ): o VozDialogo não expõe
# envelope, mas o stream da fala é cacheado e legível — o envelope
# real sai do PCM uma vez por fala (no pré-aquecimento do intervalo,
# junto da síntese) em bins de 20ms; por frame é só indexar e chamar
# definir_fala_amplitude no corpo de quem fala. Sem envelope (rádio,
# contaminado, formato inesperado) a boca fica no procedural (-1).
const BOCA_BINS_POR_S: float = 50.0
const BOCA_CACHE_TETO: int = 10
var _boca_corpo: Node = null  # corpo recebendo o envelope agora
var _boca_envelope: PackedFloat32Array = PackedFloat32Array()
var _boca_t: float = 0.0  # s desde o início da voz (relógio real)
var _boca_cache: Dictionary = {}  # chave da fala -> envelope
var _boca_cache_ordem: Array[String] = []
# Resultado do último uso/fabricação na pausa (Frente BU): vai no
# `aviso` do painel de sobrevivência da HUD (BT) a cada atualização.
var _pausa_aviso_sobrevivencia: String = ""
var _dificuldade_runtime_ligada: bool = false
var _mult_sistemas_t: float = 0.0  # relógio dos multiplicadores
var _sobrecarregado_avisado: bool = false
var _fome_avisada: bool = false
var _sede_avisada: bool = false
var _area_audio: String = ""
var _dialogo_audio: bool = false
# Capítulo 1 "O Farol": capitulo1.gd manda em etapas/objetivos/
# diálogos (falas do roteiro; lacunas marcadas seguem marcadas);
# gameplay alimenta eventos físicos e executa os efeitos.
var _capitulo1: RefCounted
var _tv_material_original: Material
var _otim: Node
# Integração: referências cacheadas (antes get_node("CorpoMarley") 13x),
# FSM das etapas, sistemas do jogador, sons espaciais, lanterna de
# peito, luz de preenchimento do rosto e estado discreto do HUD.
var _corpo_marley: Node3D
var _rig: Node3D
var _fsm: RefCounted
var _jog: RefCounted  # sistemas/estado_jogador.gd via capitulo1
var _sons_espaciais: Node3D
var _lanterna: SpotLight3D
var _lanterna_acesa: bool = false
var _luz_rosto: OmniLight3D
var _objetivo_base: String = ""
var _extra_db: float = -60.0
# Isenção do duck de diálogo só pro som extra atual (explosão do
# prólogo, Frente BI/BE): o estrondo corta a legenda, não o
# contrário. Qualquer _tocar_extra seguinte sem a isenção volta ao
# duck normal; ao terminar de tocar, a isenção também cai.
var _extra_sem_duck: bool = false
var _camada_db: float = -60.0
var _duck_fator: float = 1.0
var _tensao_db: float = -60.0
var _luz_ambiente_ia: float = 0.45
var _morte_tratada: bool = false
# Rota do Farol (Frente I): Kaick ator, placa, escolha, suprimentos,
# estrutura cooperativa, concreto sem-volta, tela de conclusão.
var _kaick: Node3D
var _kaick_ativo: bool = false       # revelado e acompanhando
var _placa_feita: bool = false
var _escolha_ui: PanelContainer
var _suprimentos: Dictionary = {}    # id -> {no, item, pego}
var _suprimentos_pegos: int = 0
var _estrutura_saida: Node3D
var _estrutura_aberta: bool = false
var _concreto_sem_volta: Node3D
var _tela_fim: PanelContainer
var _rota_timers: Array = []         # [restante, Callable]
var _encontro_passo: int = 0
var _marley_parado_t: float = 0.0
var _primeiro_levantou: bool = false
var _confronto_fechado: bool = false
# Kaick acompanhando (Frente Y): steering com sondas físicas (sem
# navmesh pesado), separação, catch-up só fora de vista e estados
# cooperativos explícitos à prova de soft-lock/repetição.
const KAICK_RAIO: float = 0.34          # cápsula de sondagem do corpo
const KAICK_SEPARACAO: float = 1.15     # distância mínima do Marley
const KAICK_PONTO_SUSTENTAR := Vector3(65.95, 0.0, 33.0)
const KAICK_PONTO_BOCA := Vector3(66.1, 0.0, 33.0)  # espera ajuda
const ESTRUTURA_X_FECHADA: float = 66.8
const ESTRUTURA_X_ABERTA: float = 69.0
var _kaick_vel: Vector3 = Vector3.ZERO  # velocidade XZ suavizada
var _kaick_modo: String = "ausente"      # seguir/esperar/explorar/...
var _kaick_preso_t: float = 0.0         # sem progredir (obstáculo)
var _kaick_desvio_alvo: Vector3 = Vector3.ZERO
var _kaick_desvio_t: float = 0.0        # waypoint lateral anti-preso
var _kaick_lado: float = 1.0            # lado do slot de conversa
var _kaick_olhar_t: float = 0.0         # relógio do olhar em volta
var _kaick_waypoints: Array = []        # travessia cooperativa
var _kaick_metricas: Dictionary = {"reposicionamentos": 0,
	"desvios": 0, "preso_max_s": 0.0, "dist_min_marley": 99.0}
var _coop_estado: String = ""  # indo_sustentar/sustentando/aguardando/atravessando
var _coop_tempo: float = 0.0
var _dinamico_pendente: Array = []  # gatilhos opcionais aguardando fila livre
# Integrações (Frente M): pickups do mundo (pistola/máscara/kit) pelo
# mesmo botão de interação e estado do modo cutscene da otimização
# (dedup: _avaliar_lods só roda quando ativa/foco realmente mudam).
var _pickups: Dictionary = {}  # id -> {no, texto, pego}
# Arma na mão (Frente BO): prop preso ao osso pulso_d do Marley,
# um modelo por arma equipável, visível só o da equipada. O anexo
# mora na raiz do corpo, que o rebuild de LOD/era libera — por isso
# a sincronização recria quando a referência morre (ver
# _sincronizar_arma_mao, chamado por sinal e 1x/s no loop).
var _arma_anexo: BoneAttachment3D
var _arma_props: Dictionary = {}  # id -> Node3D
var _arma_mao_t: float = 0.0
var _otim_cutscene_ativa: bool = false
var _otim_cutscene_foco: Node3D


func _ready() -> void:
	_mundo = MundoScript.new()
	_mundo.name = "Mundo"
	add_child(_mundo)
	_mundo.montar()

	_marley = PlayerScript.new()
	_marley.name = "Marley"
	_marley.position = _mundo.pos_spawn
	_marley.rotation.y = PI * 0.5  # de frente pra cozinha; câmera respira na sala
	add_child(_marley)
	var colisao := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.34
	capsula.height = 1.9
	colisao.shape = capsula
	colisao.position = Vector3(0, 0.95, 0)
	_marley.add_child(colisao)
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = "CorpoMarley"
	_marley.add_child(corpo)
	# Marley é quem a câmera vê de perto: LOD subdividido (>100k tris)
	# na Média/Alta; na Baixa cai pra malha completa (~37k).
	corpo.montar({
		"identidade": "marley",
		"altura": 1.9, "pele": Color(0.70, 0.54, 0.44),
		"camisa": Color(0.31, 0.36, 0.41), "calca": Color(0.24, 0.27, 0.36),
		"cabelo": Color(0.09, 0.06, 0.04), "olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true, "volume": 1.05, "estilo_cabelo": "social",
		"idade": 0.12, "etnia_afr": 0.35, "etnia_asi": 0.1, "era": "antes",
		"lod": "perto" if Config.nivel_atual() >= 1 else "medio",
	})
	corpo.set("agachado", true)  # acorda soterrado, se arrastando
	_corpo_marley = corpo
	_marley.set("personagem", corpo)
	_marley.set("controle_ativo", false)
	_marley.set("ferido", true)

	_rig = CameraScript.new()
	_rig.name = "CameraRig"
	_rig.set("alvo", _marley)
	add_child(_rig)
	_rig.montar()

	_hud = HudScript.new()
	_hud.name = "HUD"
	_hud.set("marley", _marley)
	add_child(_hud)
	_hud.montar()
	_hud.interagir_pressionado.connect(_interagir)
	_hud.pausa_pressionado.connect(_alternar_pausa)
	_montar_pausa()
	_montar_audio()
	_montar_marta()
	_montar_contaminados()
	_montar_pickups()
	_montar_rota_farol()
	_montar_familia()
	_montar_fsm(Etapa.PROLOGO)
	# Ruído do corpo do Marley alimenta a IA (passo/pouso/escalada);
	# o som do passo em si continua do pool do player, por superfície.
	_marley.passo_dado.connect(_ao_passo_dado)
	_marley.pousou.connect(_ao_pousar)
	_marley.escalada_evento.connect(_ao_evento_escalada)
	Config.aplicar_qualidade()
	# Sons de movimento (passo/escalada/pouso) são do player (pool próprio,
	# superfície e fase sincronizadas) — não duplicar aqui.
	Config.qualidade_mudou.connect(_ao_mudar_qualidade)
	# Otimização: culling/LOD/setores/orçamento (frente E). Personagens
	# registrados com prioridade — perto (>100k) só pra quem está perto
	# e dentro do orçamento do nível (Baixa 0, Média 1, Alta 2).
	_otim = Otimizacao.new()
	_otim.name = "Otimizacao"
	add_child(_otim)
	_otim.iniciar(self)
	_otim.definir_alvo(_marley)
	_otim.registrar_interior(AABB(Vector3(-5, 0, -15.5), Vector3(10, 4, 9)))
	_registrar_lod_personagem(_corpo_marley, 100)
	for nome_ator: String in _atores.keys():
		_registrar_lod_personagem(_atores[nome_ator], 60)
	_registrar_lod_personagem(_marta, 50)
	# Kaick também entra no orçamento (foco de diálogo na praça pede
	# "perto" via definir_cutscene; oculto não conta nem troca).
	_registrar_lod_personagem(_kaick, 55)
	# Contaminados fora do LOD dinâmico: dormentes longe da câmera e o
	# rebuild de malha do personagem invalida referências internas
	# (olhos) — corpo médio fixo é o custo certo pra 4 NPCs de área.
	# Lanterna/luz de rosto depois da auditoria da otimização: luz
	# posicional registrada em setor seria desligada por distância.
	_montar_lanterna_e_luz()
	# Checkpoint válido além do prólogo retoma de onde parou (save via
	# core/salvamento); sem save, o prólogo roda palavra por palavra.
	var salvo: Dictionary = _ler_checkpoint()
	if not salvo.is_empty():
		_restaurar_checkpoint(salvo)
	else:
		_iniciar_prologo()


func _registrar_lod_personagem(corpo: Node, prioridade: int) -> void:
	if corpo == null or not corpo.has_method("definir_lod"):
		return
	_otim.registrar_personagem(corpo, prioridade,
		func(lod: String) -> void: corpo.definir_lod(lod))


## Modo cutscene/diálogo da otimização (Frente L): foco (quem fala) e
## Marley em "perto", orçamento maior; false devolve a política
## agressiva de gameplay. Dedup aqui porque cada chamada reavalia
## LODs — fala seguida do mesmo ator não reavalia à toa.
func _definir_cutscene_otim(ativa: bool, foco: Node3D = null) -> void:
	if not ativa:
		foco = null
	if ativa == _otim_cutscene_ativa and foco == _otim_cutscene_foco:
		return
	_otim_cutscene_ativa = ativa
	_otim_cutscene_foco = foco
	if _otim != null and _otim.has_method("definir_cutscene"):
		_otim.definir_cutscene(ativa, foco)


## Quem fala numa legenda ("MARLEY: ...", "[rádio] AMARIC: ...") ->
## nó registrado no orçamento de LOD. Narração/rádio/TV: Marley (é
## quem a câmera acompanha; Amaric do rádio nem está em cena).
func _foco_da_fala(legenda: String) -> Node3D:
	var texto: String = legenda.to_upper()
	if texto.begins_with("MARLEY:"):
		return _corpo_marley
	if texto.contains("KAIQUE:") or texto.contains("KAICK:") \
			or texto.begins_with("DESCONHECIDO:"):
		return _kaick
	if texto.contains("MARTA:") or texto.begins_with("VIZINHA:"):
		return _marta
	for nome: String in ["amaric", "marquise", "josias"]:
		if texto.contains(nome.to_upper() + ":") \
				and _etapa == Etapa.PROLOGO:
			return _atores.get(nome)
	return _corpo_marley


## Pré-aquecimento escalonado durante o prólogo (fila do otimizacao,
## 1 tarefa/0,12s, dedup por rótulo): os LODs que Marta/Kaick vão
## trocar na aproximação/resgate/encontro e os dos contaminados
## nascem quentes no cache, sem hitch frio no encontro. As opções
## replicam o que personagem.gd entrega ao corpo_humano (idade
## padrão 0,18 e sujeira_pele da era) — é a chave do cache.
func _agendar_preaquecimento_personagens() -> void:
	if _otim == null or not _otim.has_method("agendar_preaquecimento"):
		return
	var fila: Array = []  # [opcoes, sujeira_pele, rotulo]
	for i: int in CONTAMINADOS_AREA.size():
		for lod: String in ["distante", "perto"]:
			fila.append([_opcoes_contaminado(CONTAMINADOS_AREA[i]),
				0.9, "contaminado%d:%s" % [i + 1, lod]])
	for lod: String in ["distante", "longe", "perto"]:
		fila.append([_opcoes_kaick(), 0.42, "kaick:" + lod])
	# Marta por último: é o encontro mais próximo do fim do prólogo,
	# fica no topo do LRU do cache.
	for lod: String in ["distante", "longe", "perto"]:
		fila.append([_opcoes_marta(), 0.42, "marta:" + lod])
	for item: Array in fila:
		var opcoes: Dictionary = (item[0] as Dictionary).duplicate()
		opcoes["lod"] = String(item[2]).split(":")[1]
		opcoes["sujeira_pele"] = float(item[1])
		if not opcoes.has("idade"):
			opcoes["idade"] = 0.18
		_otim.agendar_preaquecimento(
			CorpoHumano.preaquecer.bind(opcoes), String(item[2]))


## Qualidade manda no LOD do Marley (perto >100k só com folga).
func _ao_mudar_qualidade(nivel: int) -> void:
	if _corpo_marley != null and _corpo_marley.has_method("definir_lod"):
		_corpo_marley.definir_lod("perto" if nivel >= 1 else "medio")
	if _voz_dialogo != null:
		_voz_dialogo.definir_qualidade(nivel)


func _montar_audio() -> void:
	_som_ambiente = AudioStreamPlayer.new()
	add_child(_som_ambiente)
	_som_extra = AudioStreamPlayer.new()
	add_child(_som_extra)
	_som_camada = AudioStreamPlayer.new()
	add_child(_som_camada)
	_chiado = AudioStreamPlayer.new()
	_chiado.stream = Audio.chiado_radio()
	_chiado.volume_db = -16.0
	add_child(_chiado)
	# Cidade viva: loops por era/área + eventos distantes, com
	# crossfade e ducking. Pré-aquece as bases do prólogo e do
	# pós-bomba em segundo plano (1 som a cada 0,22s, sem engasgo).
	_ambiente_cidade = Audio.criar_ambiente_cidade()
	add_child(_ambiente_cidade)
	# Sons posicionais (contaminado/tiro/impacto/interação no mundo).
	_sons_espaciais = Audio.criar_sons_espaciais()
	add_child(_sons_espaciais)
	# Voz sintética provisória por personagem (Frente AB + A/200):
	# vocaliza a legenda e termina antes dela sair; WhatsApp/rubrica
	# recusam, TV/jornalista vocaliza broadcast, [rádio] abafa.
	# Ducking continua do gameplay.
	_voz_dialogo = Audio.criar_voz_dialogo()
	add_child(_voz_dialogo)
	_voz_dialogo.definir_qualidade(Config.nivel_atual())
	Audio.preaquecer_ambiente_cidade(true, "casa")
	Audio.preaquecer_ambiente_cidade(false, "casa")


## Emoção da voz quando a encenação já a declara (expr_* do passo);
## sem marcador, neutro aqui — quem toca infere do texto da legenda
## (_emocao_resolvida). Roteiro intacto: a voz interpreta, não edita.
func _emocao_da_acao(acao: String) -> String:
	if "expr_medo" in acao:
		return "medo"
	if "expr_tristeza" in acao or "expr_sofrimento" in acao:
		return "tristeza"
	if "expr_raiva" in acao:
		return "raiva"
	if "expr_alegria" in acao:
		return "alegria"
	if "expr_surpresa" in acao:
		return "surpresa"
	if "expr_carinho" in acao:
		return "carinho"
	if "expr_cansaco" in acao:
		return "cansaco"
	if "expr_urgencia" in acao:
		return "urgencia"
	return "neutro"


## Emoção final da fala: declarada pela encenação manda; neutra
## infere do texto/momento (léxico + pontuação no audio_sintetico).
## Pré-aquecer, tocar e envelope resolvem igual — cache e boca
## batem com a voz que toca.
func _emocao_resolvida(legenda: String, emocao: String) -> String:
	if emocao != "" and emocao != "neutro":
		return emocao
	return Audio.emocao_inferida(legenda)


## Para a voz ao pular/interromper: fade limpo, nada vaza pra cena
## seguinte nem pro intervalo entre falas. A boca desliga junto
## (amplitude volta a -1 e o falando que ligamos cai) — pular nunca
## deixa boca mexendo no silêncio.
func _parar_voz() -> void:
	_desligar_boca()
	if _voz_dialogo != null:
		_voz_dialogo.parar_voz()


## Corpo em cena de quem fala na legenda, ou null sem boca:
## WhatsApp/rubrica (personagem_da_legenda recusa), TV (voz vem do
## aparelho, sem corpo), rádio (voz
## sem corpo em cena) e contaminado (sem corpo único). Família só
## no prólogo — depois ela está escondida e a voz é do rádio.
func _corpo_falante(legenda: String) -> Node:
	if legenda.strip_edges().begins_with("[rádio"):
		return null
	match Audio.personagem_da_legenda(legenda):
		"marley":
			return _corpo_marley
		"kaick":
			return _kaick
		"marta":
			return _marta
		"amaric", "marquise", "josias":
			if _etapa == Etapa.PROLOGO:
				return _atores.get(
					Audio.personagem_da_legenda(legenda))
	return null


## Envelope real da voz da fala: pico do PCM por bin de 20ms,
## mapeado pra 0..1 (pausa/consoante fechada perto de 0, vogal
## tônica perto de 1). Mesmo stream que o tocar_voz toca (cache do
## audio_sintetico acerta: mesmos argumentos), stride 3 no pico —
## medido igual ao stride 1 e ~4x mais barato. Cache FIFO pequeno;
## vazio = sem envelope, boca procedural.
func _envelope_da_voz(legenda: String, duracao: float,
		emocao: String) -> PackedFloat32Array:
	emocao = _emocao_resolvida(legenda, emocao)
	var chave: String = "%s|%.1f|%s|%d" % [legenda,
		snappedf(duracao, 0.1), emocao, Config.nivel_atual()]
	if _boca_cache.has(chave):
		return _boca_cache[chave]
	var envelope := PackedFloat32Array()
	var stream: AudioStreamWAV = Audio.voz_fala("", legenda,
		duracao, emocao, Config.nivel_atual())
	if stream != null and not stream.stereo \
			and stream.format == AudioStreamWAV.FORMAT_16_BITS:
		var dados: PackedByteArray = stream.data
		var amostras: int = dados.size() / 2
		var por_bin: int = maxi(1,
			int(float(stream.mix_rate) / BOCA_BINS_POR_S))
		envelope.resize(int(ceil(float(amostras) / float(por_bin))))
		var i: int = 0
		while i < amostras:
			var valor: float = absf(
				float(dados.decode_s16(i * 2)) / 32767.0)
			var bin_i: int = i / por_bin
			if valor > envelope[bin_i]:
				envelope[bin_i] = valor
			i += 3
		for b: int in envelope.size():
			envelope[b] = pow(clampf(
				(envelope[b] - 0.02) / 0.55, 0.0, 1.0), 0.75)
	_boca_cache[chave] = envelope
	_boca_cache_ordem.append(chave)
	while _boca_cache_ordem.size() > BOCA_CACHE_TETO:
		_boca_cache.erase(_boca_cache_ordem.pop_front())
	return envelope


## Pré-aquece voz + envelope no intervalo (custo fora do frame em
## que a legenda entra, como a síntese já fazia).
func _preaquecer_voz_boca(legenda: String, duracao: float,
		emocao: String) -> void:
	emocao = _emocao_resolvida(legenda, emocao)
	Audio.preaquecer_voz("", legenda, duracao, emocao,
		Config.nivel_atual())
	if _corpo_falante(legenda) != null:
		_envelope_da_voz(legenda, duracao, emocao)


## Toca a voz da legenda e liga a boca de quem fala no envelope
## dela. Recusa do sistema (WhatsApp/TV/rubrica) ou falante sem
## corpo em cena (rádio) = nenhuma boca. Fora do prólogo ninguém
## ligava o falando — é aqui, só no ator falante, e desliga no
## fim da voz/intervalo/pular (ver _desligar_boca).
func _tocar_voz_com_boca(legenda: String, duracao: float,
		emocao: String = "neutro") -> void:
	emocao = _emocao_resolvida(legenda, emocao)
	_desligar_boca()
	if _voz_dialogo == null:
		return
	if not _voz_dialogo.tocar_voz("", legenda, duracao, emocao):
		return
	var corpo: Node = _corpo_falante(legenda)
	if corpo == null or not corpo.has_method(
			"definir_fala_amplitude"):
		return
	_boca_corpo = corpo
	_boca_envelope = _envelope_da_voz(legenda, duracao, emocao)
	_boca_t = 0.0
	corpo.set("falando", true)
	# Envelope vazio: -1 mantém o procedural do personagem.
	corpo.definir_fala_amplitude(
		0.0 if not _boca_envelope.is_empty() else -1.0)


## Desliga a boca: amplitude volta a -1 (procedural) e o falando
## cai — no intervalo a boca está fechada e quieta, nunca mexendo
## no respiro. Idempotente (intervalo, fim e pular chamam).
func _desligar_boca() -> void:
	if _boca_corpo != null and is_instance_valid(_boca_corpo):
		if _boca_corpo.has_method("definir_fala_amplitude"):
			_boca_corpo.definir_fala_amplitude(-1.0)
		_boca_corpo.set("falando", false)
	_boca_corpo = null
	_boca_envelope = PackedFloat32Array()
	_boca_t = 0.0


## Por frame: um índice e uma chamada no falante — custo nulo.
## Relógio real (delta sem teto): a voz toca em tempo real, o
## teto de 0,05s é só do relógio de cena/legenda. Envelope acabou
## = voz acabou (ela termina antes da legenda sair): desliga e a
## boca fecha no resto da exibição.
func _atualizar_boca(delta: float) -> void:
	if _boca_corpo == null:
		return
	if not is_instance_valid(_boca_corpo):
		_desligar_boca()
		return
	if _boca_envelope.is_empty():
		return  # sem envelope: falando ligado, boca procedural
	_boca_t += delta
	var bin_i: int = int(_boca_t * BOCA_BINS_POR_S)
	if bin_i >= _boca_envelope.size():
		_desligar_boca()
		return
	_boca_corpo.definir_fala_amplitude(_boca_envelope[bin_i])


## Liga era/área do ambiente da cidade (só chama em mudança).
func _audio_era_area(antes: bool, area: String, intensidade: float = 1.0) -> void:
	if _ambiente_cidade == null:
		return
	var chave: String = ("antes:" if antes else "depois:") + area
	if chave != _area_audio:
		_area_audio = chave
		_ambiente_cidade.definir_era_area(antes, area)
		if _sons_espaciais != null and _sons_espaciais.has_method("definir_interior"):
			_sons_espaciais.definir_interior(area == "casa")
	_ambiente_cidade.definir_intensidade(intensidade)


## Opções dos atores nomeados num lugar só: identidade explícita
## (docs/personagens.md — aposenta a inferência por combinação) e a
## MESMA dict alimenta montar() e o pré-aquecimento de LOD, senão o
## cache do corpo_humano (chave = opções completas) não acerta.
func _opcoes_marta() -> Dictionary:
	return {
		"identidade": "vizinha",
		"altura": 1.58, "pele": Color(0.62, 0.44, 0.34), "feminino": true,
		"camisa": Color(0.55, 0.4, 0.42), "calca": Color(0.36, 0.3, 0.38), "era": "depois",
		"cabelo": Color(0.45, 0.42, 0.4), "largura": 1.12, "idade": 0.72,
	}


func _opcoes_kaick() -> Dictionary:
	return {
		"identidade": "kaick", "oculos": true,
		"altura": 1.75, "pele": Color(0.58, 0.42, 0.32),
		"camisa": Color(0.24, 0.3, 0.26), "calca": Color(0.2, 0.2, 0.24),
		"cabelo": Color(0.08, 0.06, 0.05), "cavanhaque": true,
		"estilo_cabelo": "cacheado", "era": "depois", "perfil": "kaick",
	}


func _opcoes_contaminado(def: Dictionary) -> Dictionary:
	return {
		"identidade": "contaminado",
		"altura": float(def["altura"]), "pele": def["pele"],
		"camisa": def["camisa"], "calca": Color(0.22, 0.22, 0.2),
		"cabelo": Color(0.12, 0.1, 0.08), "largura": 0.84,
		"contaminado": true, "sujeira": 0.9, "era": "depois",
	}


func _montar_marta() -> void:
	_marta = PersonagemScript.new()
	_marta.name = "DonaMarta"
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5
	add_child(_marta)
	_marta.montar(_opcoes_marta())
	_marta.set("agachado", true)  # presa sob a viga


## Quatro contaminados de verdade (contaminado_no + IA pura + grupo):
## corpo visual filho, sinais ligados em saúde/áudio/HUD. Nascem
## dormentes (invisíveis, sem processar) — o encontro acorda no mesmo
## gatilho de suspense de antes (etapa MERCADO, x > 27), então a
## sequência e as falas não mudam; o que muda é que agora eles ouvem,
## veem, investigam, perseguem e atacam de verdade.
func _montar_contaminados() -> void:
	_grupo_alerta = GrupoAlerta.new()
	for i: int in CONTAMINADOS_AREA.size():
		var def: Dictionary = CONTAMINADOS_AREA[i]
		var no: CharacterBody3D = ContaminadoNo.new()
		no.name = "Contaminado%d" % (i + 1)
		no.position = def["pos"]
		no.rotation.y = float(def["rot"])
		add_child(no)
		var corpo: Node3D = PersonagemScript.new()
		corpo.name = "Corpo"
		no.add_child(corpo)
		corpo.montar(_opcoes_contaminado(def))
		corpo.set("curvado", true)
		corpo.set("sentado", bool(def["sentado"]))
		var rot: float = float(def["rot"])
		var params: Dictionary = {"seed": int(def["seed"]),
			"dificuldade": _dificuldade_atual(),
			"agressividade": float(def["agressividade"]),
			"sentado": bool(def["sentado"]),
			# Frente da IA = frente do corpo (senão enxerga de costas).
			"frente": Vector3(sin(rot), 0.0, cos(rot))}
		if def.has("waypoints"):
			params["waypoints"] = def["waypoints"]
		no.configurar(params, _marley, _grupo_alerta)
		# Provedor próprio: o raycast interno do nó monta o exclude com
		# append() numa propriedade (não escreve de volta), então o raio
		# sempre bate no Marley e a IA nunca enxerga. Aqui o exclude vai
		# numa atribuição só. (Correção na origem: contaminado_no.gd.)
		no.definir_provedor_contexto(_contexto_contaminado.bind(no))
		no.ataque_acertou.connect(_ao_ataque_contaminado.bind(no))
		no.ataque_iniciado.connect(_ao_contaminado_atacar.bind(no))
		no.estado_mudou.connect(_ao_contaminado_estado.bind(no))
		no.recuou_ferido.connect(_ao_contaminado_ferido.bind(no))
		no.neutralizado.connect(_ao_contaminado_neutralizado.bind(no))
		no.visible = false
		no.process_mode = Node.PROCESS_MODE_DISABLED
		_contaminados.append(no)
		_corpos_contaminados.append(corpo)


## Modelo simples e legível de cada arma equipável, construído ao
## longo de +Z (frente do personagem; cano/lâmina pra +Z, origem na
## empunhadura). Mesmo modelo no pickup do mundo e na mão do Marley
## — o que ele pega é o que aparece na mão. Sem colisão (prop),
## isento da otimização (não funde nem some por setor).
func _modelo_arma(id: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Arma_" + id
	raiz.set_meta("otim_isento", true)
	var metal := Color(0.13, 0.13, 0.15)
	var madeira := Color(0.32, 0.20, 0.12)
	match id:
		"faca":
			C.caixa(raiz, "Cabo", Vector3(0, 0, -0.05),
				Vector3(0.035, 0.045, 0.11), madeira, false,
				Vector3.ZERO, 0.8)
			C.caixa(raiz, "Guarda", Vector3(0, 0, 0.02),
				Vector3(0.07, 0.015, 0.02), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.caixa(raiz, "Lamina", Vector3(0, 0.005, 0.14),
				Vector3(0.012, 0.05, 0.22), Color(0.62, 0.64, 0.66),
				false, Vector3.ZERO, 0.3, 0.8)
			C.caixa(raiz, "Ponta", Vector3(0, 0.0, 0.27),
				Vector3(0.012, 0.04, 0.05), Color(0.62, 0.64, 0.66),
				false, Vector3(45, 0, 0), 0.3, 0.8)
		"pistola":
			C.caixa(raiz, "Ferrolho", Vector3(0, 0.03, 0.05),
				Vector3(0.045, 0.055, 0.20), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.cilindro(raiz, "Cano", Vector3(0, 0.035, 0.17),
				0.016, 0.016, 0.05, metal, false, Vector3(90, 0, 0),
				10, 0.45)
			C.caixa(raiz, "Cabo", Vector3(0, -0.06, -0.045),
				Vector3(0.04, 0.13, 0.055), Color(0.2, 0.18, 0.17),
				false, Vector3(12, 0, 0), 0.7)
			C.caixa(raiz, "GuardaMato", Vector3(0, -0.025, 0.03),
				Vector3(0.012, 0.045, 0.07), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.caixa(raiz, "Mira", Vector3(0, 0.068, 0.13),
				Vector3(0.01, 0.02, 0.015), metal, false,
				Vector3.ZERO, 0.45, 0.65)
		"espingarda":
			C.caixa(raiz, "Receptor", Vector3.ZERO,
				Vector3(0.055, 0.075, 0.24), metal, false,
				Vector3.ZERO, 0.45, 0.65)
			C.cilindro(raiz, "Cano", Vector3(0, 0.025, 0.36),
				0.021, 0.021, 0.52, metal, false, Vector3(90, 0, 0),
				12, 0.45)
			C.cilindro(raiz, "TuboCarregador",
				Vector3(0, -0.028, 0.30), 0.017, 0.017, 0.42,
				metal, false, Vector3(90, 0, 0), 10, 0.45)
			C.caixa(raiz, "Bomba", Vector3(0, -0.032, 0.24),
				Vector3(0.06, 0.055, 0.17), madeira, false,
				Vector3.ZERO, 0.8)
			C.caixa(raiz, "Coronha", Vector3(0, -0.045, -0.26),
				Vector3(0.05, 0.11, 0.30), madeira, false,
				Vector3(-8, 0, 0), 0.8)
			C.caixa(raiz, "Soleira", Vector3(0, -0.065, -0.41),
				Vector3(0.052, 0.13, 0.02), Color(0.16, 0.15, 0.15),
				false, Vector3(-8, 0, 0), 0.7)
	return raiz


## Arma equipada aparece na mão direita (osso pulso_d); as outras
## somem. Recria o anexo se o rebuild de LOD/era do corpo liberou
## a raiz antiga (referência morta nunca é reusada). No prólogo
## nada aparece — arma é do pós-bomba. Palma medida nas juntas do
## corpo (pulso_d -> base dos dedos ≈ (-0,05; -0,06; -0,04)).
func _sincronizar_arma_mao() -> void:
	if _corpo_marley == null:
		return
	if not is_instance_valid(_arma_anexo):
		var esqueleto := _corpo_marley.find_child("Esqueleto", true,
			false) as Skeleton3D
		if esqueleto == null or esqueleto.find_bone("pulso_d") < 0:
			return
		_arma_anexo = BoneAttachment3D.new()
		_arma_anexo.name = "AnexoArmaMao"
		_arma_anexo.bone_name = "pulso_d"
		esqueleto.add_child(_arma_anexo)
		_arma_props.clear()
		for id_arma: String in ["faca", "pistola", "espingarda"]:
			var prop: Node3D = _modelo_arma(id_arma)
			prop.name = "ArmaMao_" + id_arma
			prop.position = Vector3(-0.04, -0.05, -0.01)
			prop.rotation_degrees = Vector3(8, 0, 0)
			prop.visible = false
			_arma_anexo.add_child(prop)
			_arma_props[id_arma] = prop
	var equipada: String = _jog.inventario.arma_equipada() \
		if _jog != null else ""
	# Porte/empunhadura (Frente BY): mesma sincronização do prop —
	# pickup/troca (arma_trocada), etapa (_ir_etapa), restore e o
	# tick de 1x/s passam todos por aqui. No prólogo, mão vazia.
	_corpo_marley.definir_arma_porte(
		equipada if _etapa != Etapa.PROLOGO else "")
	for id_prop: String in _arma_props.keys():
		var prop_no: Node3D = _arma_props[id_prop]
		if is_instance_valid(prop_no):
			prop_no.visible = id_prop == equipada \
				and _etapa != Etapa.PROLOGO


## Animação corporal existente de arma (trocar_equipamento /
## recarregar do personagem.gd), só no pós-bomba e fora de
## cutscene — gesto de cutscene/prólogo nunca é atropelado.
func _animar_arma(nome: String, duracao: float = -1.0) -> void:
	if _etapa == Etapa.PROLOGO or _em_cutscene \
			or _corpo_marley == null:
		return
	_corpo_marley.tocar_animacao(nome, duracao)


## Pickups do pós-bomba (pistola/máscara/kit/espingarda) pelo mesmo
## botão de interação: máscara no caminho da área comercial (antes
## da radiação do mercado), pistola sobre o balcão do Mercado Ultra
## (risco/recompensa entre os contaminados), kit na avenida do
## farol entre a viga e o carro. Sem colisão (não bloqueiam rota),
## ocultos no prólogo, estado salvo no checkpoint. Pegar já deixa
## utilizável (máscara equipada; pistola/espingarda equipadas e
## recarregando) — não há botão de equipar/recarregar no jogo.
##
## Espingarda (Frente BO): deitada junto à parede do FUNDO do
## mercado (41,9; 0,09; -15,15), atrás das gôndolas e a ~9 m da
## entrada — fora do caminho crítico (a rota passa na frente do
## mercado, rumo ao farol) e só alcançável cruzando a área
## comercial já acordada (Cena 7 dispara em x > 27, bem antes) e
## atravessando o interior irradiado até o fundo. Não trivializa a
## Cena 7: quem chega lá já se expôs aos 4 contaminados e à
## radiação, a munição é mínima (base 5 escalada pela dificuldade:
## Fácil 8 = pente 4 + 4, Normal 5 = 4 + 1, Difícil 3 no pente),
## o botão de atirar só aparece com contaminado a <2,1 m, a
## cadência é 1,1 s, a recarga 2,6 s vulnerável e cada tiro (raio
## de ruído 62 m) chama o bairro inteiro. Nos suprimentos do Farol
## ela seria recompensa morta (nenhum combate depois do encontro);
## no fundo do mercado é escolha de risco com uso imediato — e o
## que sobrar de cartucho segue pro Capítulo 2.
func _montar_pickups() -> void:
	var defs: Array = [
		["mascara", Vector3(25.2, 0.12, -4.6), "Pegar a máscara",
			Vector3(0.32, 0.24, 0.26), Color(0.3, 0.42, 0.4)],
		["pistola", Vector3(36.6, 1.16, -7.5), "Pegar a pistola",
			Vector3(0.3, 0.09, 0.18), Color(0.12, 0.12, 0.14)],
		["kit_medico", Vector3(57.6, 0.18, 19.6), "Pegar kit médico",
			Vector3(0.44, 0.36, 0.34), Color(0.82, 0.82, 0.8)],
	]
	for def: Array in defs:
		var id: String = String(def[0])
		var no: Node3D = C.caixa(self, "Pickup_" + id, def[1], def[3],
			def[4], false, Vector3(0, 24, 0), 0.55,
			0.65 if id == "pistola" else 0.0)
		if id == "kit_medico":
			# Cruz vermelha sobre a tampa: leitura imediata de longe.
			C.caixa(no, "CruzKitH", Vector3(0, 0.19, 0),
				Vector3(0.26, 0.03, 0.09), Color(0.72, 0.16, 0.14),
				false)
			C.caixa(no, "CruzKitV", Vector3(0, 0.19, 0),
				Vector3(0.09, 0.03, 0.26), Color(0.72, 0.16, 0.14),
				false)
		elif id == "mascara":
			C.cilindro(no, "FiltroMascara", Vector3(0, -0.02, 0.16),
				0.07, 0.07, 0.09, Color(0.2, 0.22, 0.22), false,
				Vector3(90, 0, 0), 12, 0.6)
		no.visible = false  # pós-bomba; _preparar_pos_prologo mostra
		_pickups[id] = {"no": no, "texto": String(def[2]),
			"pego": false}
	# Espingarda no fundo do mercado (ver cabeçalho): modelo de
	# verdade deitado junto à parede do fundo, não caixa genérica —
	# lê como arma longa de longe, sem colisão nem marcador.
	var espingarda_no: Node3D = _modelo_arma("espingarda")
	espingarda_no.name = "Pickup_espingarda"
	espingarda_no.position = Vector3(41.9, 0.09, -15.15)
	espingarda_no.rotation_degrees = Vector3(0, -18, 0)
	add_child(espingarda_no)
	espingarda_no.visible = false  # pós-bomba, como os demais
	_pickups["espingarda"] = {"no": espingarda_no,
		"texto": "Pegar a espingarda", "pego": false}
	# Loot de sobrevivência do mundo (Frente AK): 8 pontos pano/álcool/
	# kit_incompleto já modelados, no grupo loot_sobrevivencia e em
	# mundo.loot_sobrevivencia[id] com meta pronta. Registra no MESMO
	# _pickups: botão existente coleta, some da cena e o checkpoint
	# (pickups_pegos) persiste — restore marca pego sem duplicar.
	# Visibilidade é da era do mundo; _preparar_pos_prologo reafirma
	# visible = not pego depois do aplicar_era.
	var loot: Dictionary = _mundo.get("loot_sobrevivencia")
	if loot != null:
		for id_loot: String in loot.keys():
			var no_loot: Node3D = loot[id_loot]
			if no_loot == null or _pickups.has(id_loot):
				continue
			_pickups[id_loot] = {"no": no_loot,
				"texto": String(no_loot.get_meta(
					"texto_interacao", "Pegar")),
				"pego": false,
				"item": String(no_loot.get_meta("item", "")),
				"quantidade": int(no_loot.get_meta("quantidade", 1))}


func _pegar_pickup(id: String) -> void:
	if not _pickups.has(id) or _jog == null:
		return
	var pickup: Dictionary = _pickups[id]
	if bool(pickup["pego"]):
		return
	# Loot de sobrevivência: item empilhável com teto — mochila cheia
	# NÃO consome o ponto (fica no mundo pra voltar depois).
	if pickup.has("item"):
		var item_loot: String = String(pickup["item"])
		var entrou: int = _jog.inventario.adicionar(item_loot,
			int(pickup.get("quantidade", 1)))
		if entrou <= 0:
			_hud.mostrar_aviso(
				"Mochila cheia — não coube. Fica aqui pra depois.",
				3.0, false)
			return
		pickup["pego"] = true
		(pickup["no"] as Node3D).visible = false
		_som_espacial(Audio.interagir_pegar(),
			_marley.global_position, -14.0)
		var aviso_loot: String = "Guardado na mochila."
		match item_loot:
			"pano":
				aviso_loot = "Pano limpo guardado. Com álcool, vira bandagem (pausa)."
			"alcool":
				aviso_loot = "Álcool guardado — bandagem ou completar kit (pausa)."
			"kit_incompleto":
				aviso_loot = "Kit incompleto: álcool completa ele (pausa)."
		_hud.mostrar_aviso(aviso_loot, 3.4, true)
		_salvar_checkpoint()
		return
	pickup["pego"] = true
	(pickup["no"] as Node3D).visible = false
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	match id:
		"mascara":
			_jog.inventario.adicionar("mascara", 1)
			_jog.inventario.equipar_mascara(true)
			_dizer([["MARLEY: Uma máscara. Melhor respirar por isso do que esse ar.", 3.4]])
		"pistola":
			_jog.inventario.adicionar("pistola", 1)
			# Recursos pela dificuldade: Fácil acha mais munição,
			# Difícil menos (nunca zero — ver dificuldade.gd).
			_jog.inventario.adicionar("municao_9mm",
				Dificuldade.quantidade_recurso(8, _dificuldade_atual()))
			_jog.inventario.equipar("pistola")
			_jog.inventario.recarregar()
			_dizer([["MARLEY: Uma pistola... e munição. Tomara que eu não precise.", 3.6]])
		"espingarda":
			_jog.inventario.adicionar("espingarda", 1)
			# Escassez (Frente BO): base 5 cartuchos escalada pela
			# dificuldade — Fácil 8 (pente 4 + reserva 4), Normal 5
			# (4 + 1), Difícil 3 (pente nem enche). Sem fala nova:
			# o aviso é UI, como os de loot/sobrecarga.
			_jog.inventario.adicionar("municao_espingarda",
				Dificuldade.quantidade_recurso(5,
					_dificuldade_atual()))
			_jog.inventario.equipar("espingarda")
			_jog.inventario.recarregar()
			_hud.mostrar_aviso(
				"Espingarda — poucos cartuchos. Cada tiro chama o bairro.",
				3.6, false)
		"kit_medico":
			_jog.inventario.adicionar("kit_medico", 1)
			if _capitulo1 != null:
				_capitulo1.adicionar_item("kit_medico", 1)
			_dizer([["MARLEY: Kit médico. Isso aqui vale ouro agora.", 3.2]])
	_salvar_checkpoint()


## Lanterna de peito (SpotLight no tronco, sem sombra por orçamento) +
## luz de preenchimento quente e fraca que acompanha o Marley no
## pós-bomba: rosto nunca escurece de vez em interior/contraluz.
func _montar_lanterna_e_luz() -> void:
	_lanterna = SpotLight3D.new()
	_lanterna.name = "LanternaPeito"
	_lanterna.position = Vector3(0.0, 1.38, 0.24)
	_lanterna.rotation.y = PI  # frente do personagem é +Z; spot mira -Z
	_lanterna.light_color = Color(1.0, 0.92, 0.78)
	_lanterna.light_energy = 2.4
	_lanterna.spot_range = 15.0
	_lanterna.spot_angle = 40.0
	_lanterna.spot_attenuation = 1.1
	_lanterna.shadow_enabled = false
	_lanterna.visible = false
	_lanterna.set_meta("otim_isento", true)  # luz de narrativa
	_marley.add_child(_lanterna)
	_luz_rosto = OmniLight3D.new()
	_luz_rosto.name = "PreenchimentoRosto"
	_luz_rosto.position = Vector3(0.0, 1.7, 0.6)
	_luz_rosto.light_color = Color(1.0, 0.9, 0.8)
	_luz_rosto.light_energy = 0.0
	_luz_rosto.omni_range = 4.5
	_luz_rosto.omni_attenuation = 1.6
	_luz_rosto.shadow_enabled = false
	_luz_rosto.set_meta("otim_isento", true)
	_marley.add_child(_luz_rosto)


## Acende/apaga a lanterna: clique, feixe e o fato que a IA enxerga
## (alvo_iluminado alimenta a percepção — sentado levanta com luz).
func _definir_lanterna(acesa: bool) -> void:
	if acesa == _lanterna_acesa:
		return
	_lanterna_acesa = acesa
	_lanterna.visible = acesa
	_tocar_extra(Audio.lanterna_clique(), -14.0)


# ------------------------------------------------- integração (Frente H)
## FSM das etapas (core/maquina_estados): transição fora da sequência
## declarada é recusada com aviso em vez de silenciosa. Se recusar
## (bug de fluxo), a sequência NÃO trava: avisa e ressincroniza.
func _montar_fsm(etapa_inicial: int) -> void:
	_fsm = MaquinaEstados.new()
	var nomes: Dictionary = {Etapa.PROLOGO: "prologo",
		Etapa.ESCOMBROS: "escombros", Etapa.PERTENCES: "pertences",
		Etapa.RADIO: "radio", Etapa.RECOMPOR: "recompor",
		Etapa.PORTA: "porta", Etapa.ATRAVESSAR: "atravessar",
		Etapa.VOZ: "voz", Etapa.RESGATE: "resgate",
		Etapa.ESCOLHA: "escolha", Etapa.MERCADO: "contaminados",
		Etapa.ROTA: "rota_farol", Etapa.FAROL: "farol",
		Etapa.SUPRIMENTOS: "suprimentos",
		Etapa.COOPERATIVO: "cooperativo",
		Etapa.DESPEDIDA: "despedida", Etapa.FIM: "tela_concluido"}
	for i: int in nomes.keys():
		_fsm.registrar_estado(i, String(nomes[i]))
	var fluxo: Array = [[Etapa.PROLOGO, Etapa.ESCOMBROS],
		[Etapa.ESCOMBROS, Etapa.PERTENCES],
		[Etapa.PERTENCES, Etapa.RADIO], [Etapa.RADIO, Etapa.RADIO],
		[Etapa.RADIO, Etapa.RECOMPOR], [Etapa.RECOMPOR, Etapa.PORTA],
		[Etapa.PORTA, Etapa.ATRAVESSAR],
		[Etapa.ATRAVESSAR, Etapa.VOZ], [Etapa.VOZ, Etapa.RESGATE],
		[Etapa.RESGATE, Etapa.ESCOLHA], [Etapa.ESCOLHA, Etapa.MERCADO],
		[Etapa.MERCADO, Etapa.ROTA], [Etapa.ROTA, Etapa.FAROL],
		[Etapa.FAROL, Etapa.SUPRIMENTOS],
		[Etapa.SUPRIMENTOS, Etapa.COOPERATIVO],
		[Etapa.COOPERATIVO, Etapa.DESPEDIDA],
		[Etapa.DESPEDIDA, Etapa.FIM], [Etapa.FIM, Etapa.FIM]]
	for par: Array in fluxo:
		_fsm.permitir(int(par[0]), int(par[1]))
	_fsm.iniciar(etapa_inicial)
	_etapa = etapa_inicial


func _ir_etapa(nova: int) -> void:
	if _fsm == null or not _fsm.ir_para(nova):
		push_warning("gameplay: transição de etapa recusada %d -> %d; ressincronizando" % [_etapa, nova])
		_montar_fsm(nova)
	else:
		_etapa = nova
	# Etapa manda na visibilidade da arma na mão (prólogo esconde;
	# restore/fim do prólogo mostra a equipada sem esperar o tick).
	_sincronizar_arma_mao()


## Objetivo do HUD limpo: ferimento/contaminação/arma agora moram no
## painel de sistemas do HUD (ligar_sistemas) — as marcas
## "[machucado]" anexadas aqui duplicavam a informação e saíram.
func _definir_objetivo(texto: String) -> void:
	_objetivo_base = texto
	_atualizar_objetivo_hud()


func _atualizar_objetivo_hud() -> void:
	if _hud == null:
		return
	_hud.definir_objetivo(_objetivo_base)


## Liga os sistemas do jogador (saúde/radiação/inventário/interação/
## furtividade) nos sinais: ruído -> IA, dano/cura/faixa -> HUD e
## corpo, recarga/item -> áudio. Nenhum sistema conhece HUD/cena.
## Dificuldade vigente (menu -> Config, persistida nas opções).
## Lida na montagem/restauração: trocar no menu e continuar um
## checkpoint antigo aplica o perfil novo sem tocar no save.
func _dificuldade_atual() -> int:
	return Dificuldade.normalizar(Config.dificuldade)


func _ligar_sistemas() -> void:
	if _jog == null:
		return
	# Cura/limpeza/radiação pelo perfil (depois do carregar() do
	# restore: só multiplicadores, estado salvo intacto).
	_jog.aplicar_dificuldade(_dificuldade_atual())
	# Dificuldade em runtime (Frente AC): trocar na pausa vale já no
	# jogador e nos contaminados vivos, sem esperar checkpoint — é o
	# que a nota "Vale já e fica salvo." promete. Conexão única (o
	# Config é autoload; religar sistemas não duplica o ouvinte).
	if not _dificuldade_runtime_ligada:
		_dificuldade_runtime_ligada = true
		Config.dificuldade_mudou.connect(func(nivel: int) -> void:
			if _jog != null:
				_jog.aplicar_dificuldade(nivel)
			for no: Node in _contaminados:
				var ia_no: RefCounted = no.get("ia")
				if ia_no != null:
					ia_no.definir_dificuldade(nivel))
	# Necessidades (Frente AF): fome/sede ligadas — decaem devagar e
	# só cobram no fundo (<25, via multiplicadores); comer/beber na
	# pausa repõem. Valores restaurados do save ficam intactos.
	_jog.ativar_necessidades(true)
	_jog.ruido_emitido.connect(_ao_ruido_emitido)
	_jog.item_usado.connect(_ao_item_usado)
	# Sinais novos da AF -> HUD existente (toast discreto, sem barra
	# nova): sangramento, sintomas por faixa, sobrecarga, efeito
	# interrompido por golpe.
	_jog.saude.sangramento_mudou.connect(_ao_sangramento_mudou)
	_jog.saude.efeito_interrompido.connect(_ao_efeito_interrompido)
	_jog.radiacao.sintomas_mudaram.connect(_ao_sintomas_mudaram)
	_jog.inventario.peso_mudou.connect(_ao_peso_mudou)
	_jog.saude.morreu.connect(_ao_marley_morrer)
	_jog.inventario.recarga_iniciada.connect(
		func(_arma: String, dur: float) -> void:
			_tocar_extra(Audio.recarga_arma(), -16.0)
			# Corpo recarrega junto (animação existente esticada
			# pra duração real: pistola 1,6 s, espingarda 2,6 s).
			_animar_arma("recarregar", dur))
	# Arma na mão (Frente BO): trocar de arma troca o prop no
	# pulso_d e toca trocar_equipamento; quando a recarga vem logo
	# atrás (pickup de pistola/espingarda), ela assume o corpo pelo
	# crossfade — a troca continua valendo pra faca/trocas futuras.
	_jog.inventario.arma_trocada.connect(
		func(_arma: String) -> void:
			_sincronizar_arma_mao()
			_animar_arma("trocar_equipamento"))
	# Restore/pos-prólogo: prop reflete a arma salva sem esperar
	# troca; pente vazio com reserva recarrega sozinho (checkpoint
	# salvo no meio da recarga não deixa arma morta na mão — não há
	# botão de recarregar).
	_sincronizar_arma_mao()
	if _jog.inventario.arma_equipada() not in ["", "faca"] \
			and _jog.inventario.municao_no_pente() <= 0 \
			and _jog.inventario.municao_reserva() > 0:
		_jog.inventario.recarregar()
	# Painel discreto de sistemas (saúde/contaminação/arma/máscara):
	# só sinais, sincroniza uma vez — depois do montar() e com _jog
	# criado (docs/menu-hud.md). Religar não duplica conexão.
	_hud.ligar_sistemas(_jog)
	_registrar_interagiveis()


## Registro de interagíveis do sistema de interação (candidato por
## distância/prioridade/frente). A etapa continua decidindo o que está
## habilitado; o registro decide QUAL item está na frente do Marley.
func _registrar_interagiveis() -> void:
	var inter: RefCounted = _jog.interacao
	inter.registrar("escombros", _mundo.pos_spawn,
		{"raio_m": 2.2, "prioridade": 3, "texto": "Empurrar os escombros"})
	var textos: Dictionary = {"mochila": "Pegar a mochila",
		"faca": "Pegar a faca", "garrafa": "Pegar a garrafa",
		"foto": "Pegar a foto"}
	for id: String in _mundo.itens.keys():
		var item: Node3D = _mundo.itens[id]
		inter.registrar("item:" + id, item.global_position,
			{"raio_m": 1.7, "prioridade": 2,
			"texto": String(textos.get(id, "Pegar"))})
	inter.registrar("porta", _mundo.porta.global_position,
		{"raio_m": 2.0, "prioridade": 2,
		"texto": "Pegar a porta de madeira"})
	inter.registrar("marta", _mundo.pos_marta,
		{"raio_m": 2.6, "prioridade": 3, "texto": "Ajudar a vizinha"})


func _ao_item_usado(_item: String) -> void:
	_tocar_extra(Audio.interagir_pegar(), -16.0)


func _ao_sangramento_mudou(ativo: bool, _taxa: float) -> void:
	if _hud == null:
		return
	if ativo:
		_hud.mostrar_aviso(
			"Sangrando — bandagem ou kit estanca (pausa).", 3.6, false)
	else:
		_hud.mostrar_aviso("O sangramento parou.", 2.6, true)


func _ao_efeito_interrompido(fonte: String) -> void:
	if _hud == null:
		return
	var nome: String = "comida" if fonte == "comida" else "água"
	_hud.mostrar_aviso(
		"O golpe cortou o efeito da %s." % nome, 3.0, false)


func _ao_sintomas_mudaram(sintomas: Dictionary) -> void:
	if _hud == null:
		return
	match String(sintomas.get("faixa", "")):
		"exposto":
			_hud.mostrar_aviso(
				"Ar pesado na garganta. Máscara ajuda.", 3.4, false)
		"contaminado":
			_hud.mostrar_aviso(
				"Contaminação subindo — mira e passo pesam.", 3.6, false)
		"critico":
			_hud.mostrar_aviso(
				"Contaminação crítica. Sai daqui e se trata.", 3.8, false)


func _ao_peso_mudou(_peso_kg: float, fracao: float) -> void:
	# Só avisa na travessia pra sobrecarga (peso_mudou dispara a cada
	# item); aliviar a mochila rearma o aviso.
	if fracao > 1.0 and not _sobrecarregado_avisado:
		_sobrecarregado_avisado = true
		if _hud != null:
			_hud.mostrar_aviso(
				"Mochila pesada demais — o passo arrasta.", 3.4, false)
	elif fracao <= 1.0:
		_sobrecarregado_avisado = false


func _ao_ruido_emitido(pos: Vector3, tipo: String, raio_m: float) -> void:
	if not _contaminado_ativo:
		return
	for no: Node in _contaminados:
		no.ouvir_ruido(pos, tipo, raio_m)


func _ao_passo_dado(superficie: String, velocidade: float,
		_lado: int) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO:
		return
	_jog.ruido_de_passo(_marley.global_position, velocidade,
		bool(_corpo_marley.get("agachado")),
		bool(_marley.get("correndo")), superficie)


func _ao_pousar(forca: float) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO or forca < 2.5:
		return
	_jog.emitir_ruido(_marley.global_position, "queda_corpo")


func _ao_evento_escalada(_nome: String) -> void:
	if _jog == null or _etapa == Etapa.PROLOGO:
		return
	_jog.emitir_ruido(_marley.global_position, "passo")


## Ataque de contaminado acerta: saúde + contaminação + som + HUD.
func _ao_ataque_contaminado(dano: float, no: Node3D) -> void:
	if _jog == null:
		return
	# Golpe forte abre sangramento (Frente AF): bandagem/kit na pausa
	# estanca; sem tratar, drena até coagular.
	_jog.receber_ataque_contaminado(dano, true)
	_som_espacial(Audio.impacto_corpo(), no.global_position, -10.0)
	_tocar_extra(Audio.dano_marley(), -12.0)
	_marley.set("ferido", true)


func _ao_contaminado_atacar(no: Node3D) -> void:
	_som_espacial(Audio.contaminado_ataque(), no.global_position, -9.0)


func _ao_contaminado_estado(_de: int, para: int, no: Node3D) -> void:
	# Suspeita/investigar/perseguir têm voz espacial (com respiro por
	# indivíduo pra não virar coro); o resto é silêncio e corpo.
	if para not in [2, 3, 4]:  # SUSPEITA, INVESTIGAR, PERSEGUIR
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	if agora < float(_alerta_som_em.get(no, 0.0)):
		return
	_alerta_som_em[no] = agora + 4.0
	var variacao: int = _contaminados.find(no) % 2
	_som_espacial(Audio.contaminado_alerta(variacao),
		no.global_position, -11.0 if para < 4 else -7.0)


func _ao_contaminado_ferido(no: Node3D) -> void:
	_som_espacial(Audio.contaminado_ferido(), no.global_position, -10.0)


func _ao_contaminado_neutralizado(no: Node3D) -> void:
	# Fora de combate sem presumir morte em tela: cai de joelhos.
	var idx: int = _contaminados.find(no)
	if idx >= 0:
		var corpo: Node = _corpos_contaminados[idx]
		corpo.set("sentado", false)
		corpo.set("agachado", true)
		corpo.set("velocidade_visual", 0.0)
	no.process_mode = Node.PROCESS_MODE_DISABLED


func _ao_marley_morrer() -> void:
	if _morte_tratada:
		return
	_morte_tratada = true
	_parar_voz()
	_marley.set("controle_ativo", false)
	_fade_alvo = 1.0
	_fade_vel = 0.8
	_dizer([["[o mundo apaga. Respira... de novo.]", 3.2]], true)
	# Volta ao último checkpoint (a cena recarrega e restaura o save).
	var tween: Tween = create_tween()
	tween.tween_interval(3.4)
	tween.tween_callback(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())


func _som_espacial(stream: AudioStream, pos: Vector3,
		volume_db: float) -> void:
	if _sons_espaciais != null:
		_sons_espaciais.tocar(stream, pos + Vector3.UP * 1.2,
			volume_db)


## Acorda o encontro da área comercial (mesmo gatilho/falas de antes).
func _ativar_contaminados() -> void:
	_contaminado_ativo = true
	for no: Node in _contaminados:
		no.visible = true
		no.process_mode = Node.PROCESS_MODE_INHERIT
	_som_espacial(Audio.contaminado(),
		(_contaminados[0] as Node3D).global_position, -6.0)
	_tocar_dialogo_cap("cena7_encontro")


## Golpe com a arma equipada (botão interagir perto de contaminado):
## faca é silenciosa e curta; pistola/espingarda resolvem por raio e
## o ruído do tiro chama o bairro (inventário emite via _jog.atirar).
func _golpear() -> void:
	if _jog == null:
		return
	var pos: Vector3 = _marley.global_position
	var tiro: Dictionary = _jog.atirar(pos)
	if not bool(tiro.get("disparou", false)):
		return
	var arma: String = String(tiro["arma"])
	var dano: float = float(tiro["dano"])
	var alcance: float = float(tiro["alcance_m"])
	var frente: Vector3 = _marley.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	# Dispersão de mira (Frentes AF+AN): sintomas/tremor desviam o
	# tiro dentro do raio da arma; faca é corpo a corpo, sem desvio.
	# Mira firme (1/0) = só a base da arma, como sempre foi.
	if arma != "faca":
		var base_rad: float = 0.02 if arma == "pistola" else 0.045
		var desvio: float = randf_range(-1.0, 1.0) \
			* _marley.dispersao_mira_rad(base_rad)
		frente = frente.rotated(Vector3.UP, desvio)
	if arma == "faca":
		_som_espacial(Audio.faca_golpe(), pos, -14.0)
	else:
		_som_espacial(Audio.tiro_pistola() if arma == "pistola"
			else Audio.tiro_espingarda(), pos, -4.0, )
	# Alvo: contaminado ativo mais próximo dentro do alcance e do arco.
	var alvo: Node3D = null
	var melhor: float = alcance
	for no: Node in _contaminados:
		if not no.visible or no.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var delta: Vector3 = (no as Node3D).global_position - pos
		delta.y = 0.0
		var dist: float = delta.length()
		if dist > alcance or dist >= melhor:
			continue
		if dist > 0.4 and frente.dot(delta.normalized()) < 0.25:
			continue
		melhor = dist
		alvo = no
	if alvo != null:
		alvo.aplicar_dano(dano, pos)
		_som_espacial(Audio.impacto_corpo(), alvo.global_position, -9.0)
	# Pente zerou com reserva: recarga automática (sem botão próprio,
	# o jogador ficaria com a pistola morta na mão).
	if arma != "faca" and _jog.inventario.municao_no_pente() <= 0 \
			and _jog.inventario.municao_reserva() > 0:
		_jog.inventario.recarregar()


# ------------------------------------------------------- save/checkpoint
## Checkpoint via core/salvamento (atômico + backup + checksum):
## etapa, posição, pertences, capítulo e sistemas do jogador.
## Feedback do salvar manual: linha dentro do painel de pausa (é
## onde o dedo tocou) + toast do HUD, que continua visível ao
## fechar a pausa. Salvamento automático segue silencioso.
func _avisar_resultado_salvar(resultado: String, erro: int = 0) -> void:
	var texto: String = HudScript.texto_resultado_salvar(resultado, erro)
	if texto == "":
		return
	if _pausa_aviso != null:
		_pausa_aviso.text = texto
		_pausa_aviso.add_theme_color_override("font_color",
			Color(0.62, 0.85, 0.55) if resultado == "salvo"
			else Color(1.0, 0.62, 0.5))
	if _hud != null and _hud.has_method("mostrar_aviso"):
		_hud.mostrar_aviso(texto, 3.2, resultado == "salvo")


func _salvar_checkpoint(manual: bool = false) -> bool:
	if _etapa == Etapa.PROLOGO or _capitulo1 == null:
		if manual:
			_avisar_resultado_salvar("prologo")
		return false
	# Checkpoint de morto é armadilha: pausar na tela da morte e
	# salvar gravava HP 0 e o reload restaurava o zumbi (QA Q).
	if _morte_tratada or (_jog != null and _jog.saude.hp() <= 0.0):
		if manual:
			_avisar_resultado_salvar("morto")
		return false
	var dados: Dictionary = {
		# Informativo (qual perfil gerou o checkpoint): a restauração
		# NÃO força este valor — quem manda é Config.dificuldade, pra
		# trocar no menu valer num save antigo. Save sem a chave (de
		# antes da Frente U) restaura igual; VERSAO_SAVE inalterada.
		"dificuldade": _dificuldade_atual(),
		"etapa": _etapa,
		"posicao": [_marley.global_position.x,
			_marley.global_position.y, _marley.global_position.z],
		"rotacao_y": _marley.rotation.y,
		"pertences": _pertences.duplicate(),
		"carregando_porta": _carregando_porta,
		"ponte_pronta": _ponte_pronta,
		"contaminado_ativo": _contaminado_ativo,
		"lanterna_acesa": _lanterna_acesa,
		"objetivo": _objetivo_base,
		"capitulo1": _capitulo1.salvar_estado(),
		"jogador": _jog.salvar() if _jog != null else {},
		"placa_feita": _placa_feita,
		"kaick_ativo": _kaick_ativo,
		"suprimentos_pegos": _suprimentos_pegos,
		"suprimentos_ids": _suprimentos.keys().filter(
			func(id: String) -> bool:
				return bool(_suprimentos[id]["pego"])),
		"estrutura_aberta": _estrutura_aberta,
		# Opcionais (Frente Y): save antigo sem as chaves restaura
		# igual (Kaick ao lado do Marley, cooperativo deduzido da
		# etapa/evento); build antiga ignora as chaves novas.
		"kaick_coop": _coop_estado,
		"kaick_pos": [_kaick.global_position.x,
			_kaick.global_position.y, _kaick.global_position.z] \
			if _kaick != null else [],
		"primeiro_levantou": _primeiro_levantou,
		"confronto_fechado": _confronto_fechado,
		"pickups_pegos": _pickups.keys().filter(
			func(id: String) -> bool:
				return bool(_pickups[id]["pego"])),
	}
	var erro: Error = Salvamento.salvar(CAMINHO_SAVE, dados, VERSAO_SAVE)
	if erro != OK:
		push_warning("gameplay: checkpoint não salvou (%s)" % erro)
		if manual:
			_avisar_resultado_salvar("erro", int(erro))
		return false
	if manual:
		_tocar_extra(Audio.nota_checkpoint(), -18.0)
		_avisar_resultado_salvar("salvo")
	return true


func _ler_checkpoint() -> Dictionary:
	var r: Dictionary = Salvamento.carregar(CAMINHO_SAVE, VERSAO_SAVE)
	if not bool(r.get("ok", false)):
		return {}
	var dados: Dictionary = r["dados"]
	var etapa: int = int(dados.get("etapa", 0))
	if etapa <= Etapa.PROLOGO or etapa > Etapa.DESPEDIDA:
		return {}
	var pos: Variant = dados.get("posicao", [])
	if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		return {}
	return dados


## Retoma do checkpoint: mesmo pós-prólogo, estado salvo por cima.
func _restaurar_checkpoint(dados: Dictionary) -> void:
	_preparar_pos_prologo(dados.get("capitulo1", {}),
		dados.get("jogador", {}))
	var etapa: int = int(dados["etapa"])
	_montar_fsm(etapa)
	_pertences = (dados.get("pertences", {}) as Dictionary).duplicate()
	for id: String in _pertences.keys():
		if _mundo.itens.has(id):
			(_mundo.itens[id] as Node3D).visible = false
		if _jog != null:
			_jog.interacao.remover("item:" + id)
		if id == "mochila" and _corpo_marley.has_method("anexar_mochila"):
			_corpo_marley.anexar_mochila()
	if etapa != Etapa.ESCOMBROS:
		_mundo.escombros_spawn.visible = false
	_ponte_pronta = bool(dados.get("ponte_pronta", false))
	if _ponte_pronta:
		_colocar_ponte(6.0)
	_carregando_porta = bool(dados.get("carregando_porta", false))
	_marley.set("carregando_porta", _carregando_porta)
	if etapa in [Etapa.MERCADO, Etapa.ROTA, Etapa.FAROL,
			Etapa.SUPRIMENTOS, Etapa.COOPERATIVO, Etapa.DESPEDIDA,
			Etapa.FIM]:
		_marta.set("agachado", false)
		_mundo.escombros_marta.visible = false
	_marley.set("ferido", etapa not in [Etapa.MERCADO, Etapa.ROTA,
		Etapa.FAROL, Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
		Etapa.DESPEDIDA, Etapa.FIM])
	_placa_feita = bool(dados.get("placa_feita", false))
	_kaick_ativo = bool(dados.get("kaick_ativo", false))
	if _kaick != null:
		_kaick.visible = _kaick_ativo
		# Posição ao lado do Marley é aplicada depois de restaurar a
		# posição dele (abaixo) — aqui ele ainda está no spawn (QA Q).
	_suprimentos_pegos = int(dados.get("suprimentos_pegos", 0))
	for id_sup: String in dados.get("suprimentos_ids", []):
		if _suprimentos.has(id_sup):
			_suprimentos[id_sup]["pego"] = true
			(_suprimentos[id_sup]["no"] as Node3D).visible = false
	# Contagem coerente com os ids (save editado/antigo com contador
	# divergente não pode trancar nem liberar a saída sozinho; a
	# foto opcional não conta como suprimento).
	if dados.has("suprimentos_ids"):
		var contados: int = 0
		for id_sup2: String in _suprimentos.keys():
			if id_sup2 != "foto" and bool(_suprimentos[id_sup2]["pego"]):
				contados += 1
		_suprimentos_pegos = contados
	# Save antigo sem a chave: nenhum pickup pego (inventário salvo
	# continua valendo; pegar de novo não duplica arma/máscara).
	for id_pickup: String in dados.get("pickups_pegos", []):
		if _pickups.has(id_pickup):
			_pickups[id_pickup]["pego"] = true
			(_pickups[id_pickup]["no"] as Node3D).visible = false
	_estrutura_aberta = bool(dados.get("estrutura_aberta", false))
	if _estrutura_aberta and _estrutura_saida != null:
		# Posição absoluta (não +=): restaurar/abrir duas vezes não
		# empurra a estrutura cada vez mais pra leste.
		_estrutura_saida.position.x = ESTRUTURA_X_ABERTA
		_estrutura_saida.rotation_degrees.z = 18.0
	if _capitulo1 != null and bool(_capitulo1.flags().get(
			"sem_volta_passagem_estreita", false)):
		_mostrar_concreto_sem_volta()
	_corpo_marley.set("agachado", etapa == Etapa.ESCOMBROS)
	var pos: Array = dados["posicao"]
	_marley.position = Vector3(float(pos[0]), float(pos[1]),
		float(pos[2]))
	_marley.rotation = Vector3(0.0, float(dados.get("rotacao_y", 0.0)), 0.0)
	_marley.velocity = Vector3.ZERO
	_rig.definir_yaw(_marley.rotation.y + PI)
	if bool(dados.get("lanterna_acesa", false)):
		_definir_lanterna(true)
	if bool(dados.get("contaminado_ativo", false)):
		_contaminado_ativo = true
		for no: Node in _contaminados:
			no.visible = true
			no.process_mode = Node.PROCESS_MODE_INHERIT
	_primeiro_levantou = bool(dados.get("primeiro_levantou", false))
	_confronto_fechado = bool(dados.get("confronto_fechado", false))
	# Kaick pós-encontro: ao lado do Marley em ponto LIVRE validado
	# (nunca dentro de carro/estrutura/parede) e estado cooperativo
	# coerente com etapa+próximo evento — qualquer etapa pós-Kaick.
	_restaurar_kaick(dados, etapa)
	_definir_objetivo(String(dados.get("objetivo", "")))
	# Etapas cuja cena/timer não sobrevive ao reload (save manual no
	# meio da cutscene/sequência): rearma o que faltava, senão o
	# restore nascia em soft-lock sem interação nem saída (QA Q).
	match etapa:
		Etapa.ESCOLHA:
			_mostrar_escolha_vizinha()
		Etapa.RESGATE, Etapa.RECOMPOR:
			# A cutscene já foi vista/salva no meio: fecha a cena
			# pelo mesmo caminho do fim dela (eventos + checkpoint).
			_ao_terminar_cutscene()
		Etapa.FAROL:
			if _kaick_ativo:
				# Encontro interrompido: retoma diálogo + timers.
				_iniciar_encontro_kaick()
		Etapa.COOPERATIVO:
			# _restaurar_kaick já deixou Kaick sustentando/aguardando
			# e a estrutura aberta (o timer da abertura não sobrevive
			# ao reload; reabrir aqui é o anti-soft-lock do QA Q).
			pass
		Etapa.DESPEDIDA:
			if _tela_fim != null:
				_tela_fim.visible = true
	# Arma salva já na mão no restore (a etapa só assentou agora).
	_sincronizar_arma_mao()



# ---------------------------------------------------------------- prólogo
func _ator(nome: String, pos: Vector3, rot_y: float, opcoes: Dictionary) -> Node3D:
	# Família/vizinho do prólogo: era antes, pele e roupa limpas.
	if not opcoes.has("era") and not opcoes.has("sujeira"):
		opcoes["era"] = "antes"
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = nome
	corpo.position = pos
	corpo.rotation.y = rot_y
	add_child(corpo)
	corpo.montar(opcoes)
	_atores[nome.to_lower()] = corpo
	return corpo


func _montar_familia() -> void:
	_ator("Amaric", Vector3(3.32, SENTADO_Y, -12.52), -2.9, {
		"identidade": "amaric",
		"altura": 1.88, "pele": Color(0.47, 0.32, 0.23), "largura": 1.28,
		"barriga": 0.09, "barba": true, "volume": 1.3, "estilo_cabelo": "curto", "calcado": "bota",
		"camisa": Color(0.42, 0.36, 0.26), "calca": Color(0.3, 0.28, 0.24),
		"cabelo": Color(0.05, 0.04, 0.03), "olhos": Color(0.1, 0.07, 0.05), "idade": 0.55, "etnia_afr": 0.9, "etnia_asi": 0.0,
	})
	_ator("Marquise", Vector3(1.82, 0, -12.85), 1.98, {
		"identidade": "marquise",
		"altura": 1.58, "pele": Color(0.82, 0.64, 0.52), "feminino": true,
		"largura": 1.14, "barriga": 0.015, "volume": 1.16, "estilo_cabelo": "comprido",
		"camisa": Color(0.24, 0.46, 0.43), "calca": Color(0.4, 0.36, 0.44), "estampa": true,
		"cabelo": Color(0.76, 0.60, 0.33), "olhos": Color(0.14, 0.36, 0.18), "idade": 0.5, "etnia_afr": 0.15,
	})
	var josias: Node3D = _ator("Josias", Vector3(2.35, SENTADO_Y, -14.25), 0.72, {
		"identidade": "josias",
		"altura": 1.7, "pele": Color(0.5, 0.34, 0.24), "largura": 0.82,
		"barba": true, "volume": 0.84, "estilo_cabelo": "grisalho", "postura": 0.55, "botoes": true,
		"camisa": Color(0.62, 0.6, 0.54), "calca": Color(0.36, 0.34, 0.3),
		"cabelo": Color(0.78, 0.78, 0.76), "olhos": Color(0.12, 0.09, 0.06), "idade": 0.92,
	})
	josias.set("gestos_idle", false)  # postura vem da opção; sem curvado exagerado
	_ator("Vizinho", Vector3(-16.0, 0, 8.8), PI * 0.5, {
		"altura": 1.76, "pele": Color(0.6, 0.44, 0.32),
		"camisa": Color(0.3, 0.42, 0.55), "calca": Color(0.25, 0.25, 0.3),
		"cabelo": Color(0.08, 0.06, 0.04), "lod": "longe",
	})
	_atores["marley"] = _marley
	# Cadeiras das cabeceiras são do mundo (corrigidas na integração:
	# saíram de dentro da geladeira/pia pros lugares de Amaric e
	# Marquise) — sem cadeira duplicada do diretor.
	_montar_celular()
	_atores["marta"] = _marta
	# Marta/vizinho não estão no roteiro do prólogo: só depois da bomba.
	_marta.visible = false
	(_atores["vizinho"] as Node3D).visible = false


## Celular fino (7,2x14,8x0,9cm) com tela acesa e conversa simples
## (cabeçalho verde + balões), câmera atrás e botão lateral. O
## transform é dirigido por _atualizar_celular: preso à mão direita
## (osso pulso_d + dedos) ou pousado de tela pra cima na mesa.
func _montar_celular() -> void:
	_celular = Node3D.new()
	_celular.name = "CelularMarley"
	add_child(_celular)
	C.caixa(_celular, "CorpoCelular", Vector3.ZERO, Vector3(0.072, 0.148, 0.009), Color(0.05, 0.05, 0.07), false, Vector3.ZERO, 0.3, 0.5)
	var tela: Node3D = C.caixa(_celular, "TelaCelular", Vector3(0, 0, 0.0052), Vector3(0.064, 0.136, 0.002), Color(0.72, 0.82, 0.88), false, Vector3.ZERO, 0.2, 0.0, 1.15)
	for no: Node in tela.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.material_override != null:
			mi.material_override = mi.material_override.duplicate()
			_celular_tela_mat = mi.material_override as StandardMaterial3D
	C.caixa(_celular, "CabecalhoChat", Vector3(0, 0.057, 0.0068), Vector3(0.064, 0.021, 0.0012), Color(0.05, 0.42, 0.36), false, Vector3.ZERO, 0.4, 0.0, 0.75)
	C.caixa(_celular, "BalaoChat1", Vector3(-0.011, 0.033, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.92, 0.93, 0.92), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat2", Vector3(0.011, 0.009, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.62, 0.88, 0.66), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat3", Vector3(-0.011, -0.015, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.92, 0.93, 0.92), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "BalaoChat4", Vector3(0.011, -0.039, 0.0068), Vector3(0.04, 0.017, 0.0012), Color(0.62, 0.88, 0.66), false, Vector3.ZERO, 0.5, 0.0, 0.8)
	C.caixa(_celular, "CampoTextoChat", Vector3(0, -0.061, 0.0068), Vector3(0.056, 0.013, 0.0012), Color(0.95, 0.95, 0.94), false, Vector3.ZERO, 0.5, 0.0, 0.7)
	C.cilindro(_celular, "CameraCelular", Vector3(-0.022, 0.057, -0.0052), 0.007, 0.007, 0.002, Color(0.1, 0.12, 0.2), false, Vector3(90, 0, 0), 12, 0.25)
	C.caixa(_celular, "BotaoLateral", Vector3(0.037, 0.028, 0), Vector3(0.003, 0.03, 0.006), Color(0.16, 0.16, 0.2), false, Vector3.ZERO, 0.35, 0.5)


## Corpo animado de um ator (Marley mora dentro do player).
func _corpo_de(nome: String) -> Node:
	if nome == "marley":
		return _corpo_marley
	return _atores.get(nome)


## Senta/levanta com o ajuste de altura do assento (bacia sentada do
## personagem fica em 0,46 e afundava no assento de 0,48/sofá 0,50;
## +6cm põe o quadril no assento sem flutuar o pé de forma visível).
func _sentar_ator(nome: String, sentado: bool) -> void:
	var corpo: Node = _corpo_de(nome)
	if corpo != null:
		corpo.set("sentado", sentado)
	var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
	if ator != null:
		ator.position.y = SENTADO_Y if sentado else 0.0


## Animação nomeada da cutscene (API da frente de personagens:
## tocar_animacao(nome) -> bool, parar_animacao()). Nome que a API
## não conhece (servir_mesa, beijar_cabeca, olhar_tv...) cai pro
## gesto equivalente de hoje — nunca quebra nem congela o ator.
## Cíclicas (comer/digitar) e transições que seguram pose ganham
## parar_animacao() agendado pra pose voltar ao estado do diretor.
func _animacao(nome: String, anim: String) -> void:
	var corpo: Node = _corpo_de(nome)
	if corpo != null and corpo.has_method("tocar_animacao"):
		if bool(corpo.tocar_animacao(anim)):
			var dur: float = 4.0
			match anim:
				"comer":
					# Dois ciclos completos de 3,15s: a animação termina
					# na pose neutra, nunca no meio da mão indo à boca.
					dur = 6.3
				"beber":
					# Dois ciclos completos de 3,4s, incluindo gole,
					# pausa e descida do copo.
					dur = 6.8
				"mexer_celular":
					# Um ciclo inteiro; evita cortar o gesto no meio.
					dur = 4.0
				"digitar":
					dur = 3.0
				"servir_mesa":
					dur = 2.35
				"pegar_prato":
					dur = 1.9
				"sentar_mesa", "levantar_mesa", "sentar_sofa", "levantar_sofa":
					dur = 3.0
				"abracar":
					# A animacao segura o contato ate o fim da saida;
					# nao interromper 0,1s antes do ultimo keyframe.
					dur = 3.25
			_anim_parar_em[nome] = dur
			# Sons do gesto na casa (50b): rangido do móvel ao
			# sentar/levantar e colher no prato ao comer, na
			# posição de quem faz o gesto.
			var pos_som: Vector3 = (corpo as Node3D).global_position \
				if corpo is Node3D else Vector3.ZERO
			match anim:
				"sentar_sofa", "sentar_mesa":
					_som_espacial(Audio.rangido_movel(true,
						randi() % 3), pos_som, -16.0)
				"levantar_sofa", "levantar_mesa":
					_som_espacial(Audio.rangido_movel(false,
						randi() % 3), pos_som, -16.0)
				"comer":
					_som_espacial(Audio.colher_prato(randi() % 3),
						pos_som, -18.0)
			return
	var gesto: String = String(ANIM_FALLBACK.get(anim, ""))
	if gesto != "":
		_gesto(nome, gesto, 2.4 if gesto == "celular" else 1.6)


## Celular acompanha a mão direita de verdade: origem do pulso +
## direção dos dedos (osso medio_d) + normal da palma (indicador x
## mindinho). Na mesa, pousa de tela pra cima ao lado do prato, com
## transição curta da mão pra mesa (sem teleporte/caixa flutuando).
func _atualizar_celular(delta: float) -> void:
	if _celular == null or not _celular.visible:
		return
	_celular_brilho = maxf(0.0, _celular_brilho - delta * 1.4)
	if _celular_tela_mat != null:
		_celular_tela_mat.emission_energy_multiplier = 1.15 + _celular_brilho * 1.6
	if _celular_modo == "mesa":
		var alvo := Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.35)), CELULAR_MESA_POS)
		if _celular_transicao < 1.0:
			_celular_transicao = minf(1.0, _celular_transicao + delta / 0.45)
			var k: float = _celular_transicao
			k = k * k * (3.0 - 2.0 * k)
			_celular.global_transform = _celular_de.interpolate_with(alvo, k)
		else:
			_celular.global_transform = alvo
		return
	var corpo: Node = _corpo_de("marley")
	if corpo == null:
		return
	if _esqueleto_marley == null or not is_instance_valid(_esqueleto_marley) \
			or not _esqueleto_marley.is_inside_tree():
		_esqueleto_marley = null
		for no: Node in corpo.find_children("*", "Skeleton3D", true, false):
			_esqueleto_marley = no as Skeleton3D
			break
		if _esqueleto_marley == null:
			return
	var esc: Skeleton3D = _esqueleto_marley
	var i_pulso: int = esc.find_bone("pulso_d")
	var i_medio: int = esc.find_bone("medio_d")
	var i_ind: int = esc.find_bone("indicador_d")
	var i_min: int = esc.find_bone("mindinho_d")
	if i_pulso < 0 or i_medio < 0 or i_ind < 0 or i_min < 0:
		return
	var base: Transform3D = esc.global_transform
	var p_pulso: Vector3 = (base * esc.get_bone_global_pose(i_pulso)).origin
	var p_medio: Vector3 = (base * esc.get_bone_global_pose(i_medio)).origin
	var p_ind: Vector3 = (base * esc.get_bone_global_pose(i_ind)).origin
	var p_min: Vector3 = (base * esc.get_bone_global_pose(i_min)).origin
	var cima: Vector3 = (p_medio - p_pulso)
	if cima.length() < 0.01:
		return
	cima = cima.normalized()
	var lado: Vector3 = (p_ind - p_min)
	if lado.length() < 0.005:
		return
	var normal: Vector3 = lado.normalized().cross(cima).normalized()
	var eixo_x: Vector3 = cima.cross(normal).normalized()
	normal = eixo_x.cross(cima).normalized()
	_celular.global_transform = Transform3D(
		Basis(eixo_x, cima, normal),
		p_pulso + cima * 0.034 + normal * 0.011)


func _iniciar_prologo() -> void:
	_mundo.aplicar_era(true)
	if _otim != null:
		_otim.reavaliar()
	# Prólogo é cutscene longa: família/Marley em "perto" com foco em
	# quem fala (troca em _atualizar_falante) e pré-aquecimento dos
	# LODs de Marta/Kaick/contaminados espalhado pelos ~6min37.
	_definir_cutscene_otim(true, _corpo_marley)
	_agendar_preaquecimento_personagens()
	_marley.set_physics_process(false)
	_marley.position = Vector3(-2.6, SENTADO_Y, -9.3)
	_marley.rotation.y = 0.15
	# Encenação inicial sempre a mesma (replay/skip não vazam estado):
	# família à mesa, Marquise servindo em pé a oeste, celular na mão.
	(_atores["amaric"] as Node3D).position = Vector3(3.32, SENTADO_Y, -12.52)
	(_atores["amaric"] as Node3D).rotation = Vector3(0, -2.9, 0)
	(_atores["josias"] as Node3D).position = Vector3(2.35, SENTADO_Y, -14.25)
	(_atores["josias"] as Node3D).rotation = Vector3(0, 0.72, 0)
	(_atores["marquise"] as Node3D).position = Vector3(1.82, 0, -12.85)
	(_atores["marquise"] as Node3D).rotation = Vector3(0, 1.98, 0)
	(_atores["marquise"] as Node3D).set("sentado", false)
	for nome_fam: String in ["amaric", "marquise", "josias"]:
		(_atores[nome_fam] as Node3D).visible = true
	_celular_modo = "mao"
	_celular_transicao = 1.0
	if _celular != null:
		_celular.visible = true
		_atualizar_celular(0.016)  # já nasce na mão, sem frame na origem
	_fade_atual = 1.0
	_fade_alvo = 1.0
	_corpo_marley.set("agachado", false)
	_cam_cut = Camera3D.new()
	_cam_cut.fov = 46.0
	_cam_cut.near = 0.08
	_cam_cut.far = 220.0
	add_child(_cam_cut)
	_cam_cut.current = true
	_hud.definir_letterbox(true)
	_definir_objetivo("")
	_hud.mostrar_interagir("Pular ▸")
	# Cidade viva lá fora, abafada pelas paredes, sob a TV.
	_audio_era_area(true, "casa", 0.45)
	if _ambiente_cidade != null:
		_ambiente_cidade.silenciar(false)
	# Tela preta com som de televisão ao fundo (roteiro), não vento.
	_som_ambiente.stream = Audio.tv_noticias()
	_som_ambiente.volume_db = -12.0
	_som_ambiente.play()
	_som_camada.stop()
	_gestos.clear()
	_agendadas.clear()
	_fade_vel = 0.32
	_flash_espera = 0.0
	_tv_flicker_t = 0.0
	_passos = Prologo.passos()
	_passo_i = -1
	_proximo_passo()


func _proximo_passo() -> void:
	_passo_i += 1
	if _passo_i >= _passos.size():
		_terminar_prologo()
		return
	var passo: Array = _passos[_passo_i]
	_prologo_t = 0.0
	_em_intervalo_prologo = false
	_hud.mostrar_legenda(String(passo[1]))
	_atualizar_falante(String(passo[1]), String(passo[4]), passo[5])
	# Duração 0 = proporcional à legenda (ver prologo.gd). Depois da
	# exibição vem o intervalo sem legenda até a próxima fala.
	_duracao_atual = Prologo.duracao_exibicao(passo)
	# Voz provisória acompanha a legenda e termina antes dela sair
	# (nunca vaza pro intervalo); emoção vem do expr_* do passo.
	# Boca de quem fala segue o envelope dessa voz (Frente BQ).
	_tocar_voz_com_boca(String(passo[1]), _duracao_atual,
		_emocao_da_acao(String(passo[4])))
	var proxima_legenda: String = ""
	if _passo_i + 1 < _passos.size():
		proxima_legenda = String(_passos[_passo_i + 1][1])
	_intervalo_atual = Prologo.intervalo_entre(String(passo[1]), proxima_legenda)
	var opcoes: Dictionary = passo[6] if passo.size() > 6 else {}
	var corte: bool = bool(opcoes.get("corte", false)) or _passo_i == 0
	_cam_de = passo[2] if corte else _cam_para + _deriva_atual
	_cam_para = passo[2]
	_alvo_de = passo[3] if corte else _alvo_para + _alvo_deriva_atual
	_alvo_para = passo[3]
	_deriva_atual = opcoes.get("deriva", Vector3.ZERO)
	_alvo_deriva_atual = opcoes.get("alvo_deriva", Vector3.ZERO)
	_fov_para = float(opcoes.get("fov", 46.0))
	_fov_de = _fov_para if corte else _cam_cut.fov
	if corte:
		_cam_cut.global_position = _cam_para
		_cam_cut.fov = _fov_para
	_movimentos = []
	for mov: Array in passo[5]:
		var ator: Node3D = _atores.get(String(mov[0]))
		if ator == null:
			continue
		# Caminho com waypoints opcionais (pelo vão da divisória, nunca
		# atravessando parede): [ator, destino, rot_y, [via...], modo].
		var pontos: Array = [ator.position]
		if mov.size() > 3:
			for via: Vector3 in mov[3]:
				pontos.append(via)
		pontos.append(mov[1])
		var total: float = 0.0
		for j: int in range(1, pontos.size()):
			total += (pontos[j] as Vector3).distance_to(pontos[j - 1])
		var olhar_caminho: bool = mov.size() > 4 and String(mov[4]) == "olhar_caminho"
		_movimentos.append([ator, pontos, ator.rotation.y, float(mov[2]), olhar_caminho, total, String(mov[0])])
		# velocidade_visual mora no CORPO animado: no Marley o ator é o
		# player (physics desligado no prólogo) e setar nele não animava
		# perna nenhuma — ele deslizava pela casa.
		var corpo_mov: Node = _corpo_de(String(mov[0]))
		if corpo_mov != null:
			corpo_mov.set("velocidade_visual", clampf(total / maxf(_duracao_atual, 0.1), 0.9, 2.3) if total > 0.3 else 0.0)
	# Ação pode encadear várias com ";".
	for acao: String in String(passo[4]).split(";", false):
		_acao_prologo(acao)
	# Pré-sintetiza sons futuros em passos calmos (cache em
	# audio_sintetico.gd): nenhum engasgo de síntese na hora do uso.
	match _passo_i:
		8:
			Audio.risada_suave()
		30:
			Audio.ambiente_sala()
		55:
			Audio.tensao_baixa()
			Audio.tv_interferencia()
		75:
			Audio.passos_casa()
			Audio.aviao_distante()
		95:
			Audio.apagao_zumbido()
		110:
			Audio.radio_fragmento()
		125:
			Audio.violino_recomposicao()


## Quem fala gesticula/move a boca; risada liga o rindo de quem ri.
## Texto da legenda intacto — só leitura do prefixo do roteiro.
func _atualizar_falante(legenda: String, acao: String = "",
		movimentos_passo: Array = []) -> void:
	# Normaliza o início da legenda antes de identificar o falante:
	# uma indentação acidental não pode deixar a boca/LOD no ator errado.
	var texto: String = legenda.strip_edges()
	var texto_maiusculo: String = texto.to_upper()
	# Foco do orçamento de LOD acompanha quem fala no prólogo (no
	# intervalo sem legenda volta pro Marley, plano respirando).
	if _etapa == Etapa.PROLOGO and not _passos.is_empty():
		_definir_cutscene_otim(true, _foco_da_fala(texto))
	var falante: String = ""
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		if texto_maiusculo.begins_with(nome.to_upper() + ":"):
			falante = nome
	var todos_riem: bool = "todos riem" in texto_maiusculo
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		var corpo: Node = _corpo_de(nome)
		if corpo == null:
			continue
		corpo.set("falando", nome == falante)
		# Marley também gesticula falando — menos sentado no sofá com
		# o celular na mão (aí o gesto celular manda nos braços).
		var marley_sentado: bool = nome == "marley" and bool(corpo.get("sentado"))
		corpo.set("gesticulando", nome == falante and not marley_sentado)
		# Ouvinte não fica em pose morta entre as falas: uma reação
		# discreta de escuta é o padrão, mas nunca pisa numa ação
		# específica do roteiro nem num deslocamento em andamento.
		if falante != "" and nome != falante:
			var acao_explicita: bool = ("gesto:" + nome + ":") in acao \
				or ("anim:" + nome + ":") in acao
			var esta_movendo: bool = false
			for movimento: Array in movimentos_passo:
				if String(movimento[0]) == nome:
					esta_movendo = true
					break
			if not acao_explicita and not esta_movendo:
				corpo.set("gesto_pedido", "escuta")
		corpo.set("rindo", todos_riem or (("RI]" in texto_maiusculo or "RI DA PRÓPRIA" in texto_maiusculo) and nome == "amaric"))
		corpo.set("gestos_idle", nome != "josias")
		# Olhos e cabeça miram a altura real do rosto do interlocutor,
		# não apenas o yaw do tronco. Isso evita que personagens sentados
		# olhem para o peito ou acima da cabeça de quem está em pé.
		var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
		var alvo_nome: String = falante
		if alvo_nome == "" or alvo_nome == nome:
			alvo_nome = "marley" if nome != "marley" else "amaric"
		var alvo: Node3D = _marley if alvo_nome == "marley" else _atores.get(alvo_nome)
		if ator != null and alvo != null and ator != alvo:
			var dir_alvo: Vector3 = alvo.global_position - ator.global_position
			var yaw_alvo: float = atan2(dir_alvo.x, dir_alvo.z)
			var desvio: float = clampf(wrapf(yaw_alvo - ator.rotation.y, -PI, PI), -0.55, 0.55)
			corpo.set("olhar_desvio", Vector2(desvio, 0.0))
			if corpo.has_method("olhar_para"):
				# A altura pertence ao corpo visual, não ao Player raiz
				# (Marley é CharacterBody3D e não expõe _altura).
				var corpo_alvo: Node = _corpo_de(alvo_nome)
				var altura_alvo: float = 1.7
				if corpo_alvo != null and corpo_alvo.get("_altura") != null:
					altura_alvo = float(corpo_alvo.get("_altura"))
				var ponto_olhos: Vector3 = alvo.global_position + Vector3.UP * altura_alvo * 0.93
				corpo.call("olhar_para", ponto_olhos)
		elif corpo.has_method("limpar_olhar"):
			corpo.call("limpar_olhar")

func _acao_prologo(acao: String) -> void:
	# Gestos e risadas têm sintaxe própria: "gesto:<ator>:<tipo>".
	if acao.begins_with("gesto:"):
		var partes: PackedStringArray = acao.split(":")
		if partes.size() == 3:
			_gesto(partes[1], partes[2])
		return
	if acao.begins_with("anim:"):
		var partes_anim: PackedStringArray = acao.split(":")
		if partes_anim.size() == 3:
			_animacao(partes_anim[1], partes_anim[2])
		return
	if acao.begins_with("risada:"):
		var quem: String = acao.trim_prefix("risada:")
		if quem == "todos":
			for nome: String in ["amaric", "marley", "josias", "marquise"]:
				_gesto(nome, "risada", 1.9)
			_tocar_extra(Audio.risada_suave(), -15.0)
		else:
			_gesto(quem, "risada", 1.7)
			_tocar_extra(Audio.risada_suave(), -19.0)
		return
	match acao:
		"abertura", "sentar_marley":
			# Família já posta: Amaric/Josias sentados à mesa nas
			# cadeiras deles, Marquise servindo em pé a oeste da mesa
			# (longe da geladeira), Marley no sofá. Fade lento.
			_sentar_ator("marley", true)
			_sentar_ator("amaric", true)
			_sentar_ator("josias", true)
			_sentar_ator("marquise", false)
			_fade_vel = 0.32
			_fade_alvo = 0.0
			_som_ambiente.stream = Audio.tv_noticias()
			_som_ambiente.volume_db = -12.0
			_som_ambiente.play()
		"tv_baixa":
			_som_ambiente.volume_db = -17.0
		"levantar_marley":
			_sentar_ator("marley", false)
		"sentar_jantar":
			_som_ambiente.stream = Audio.jantar()
			_som_ambiente.volume_db = -9.0
			_som_ambiente.play()
			_sentar_ator("amaric", true)
			_sentar_ator("josias", true)
			# Marley senta ao chegar na cadeira, não andando agachado;
			# o celular pousa na mesa ao lado do prato no mesmo instante.
			_agendar(2.75, "anim_marley_sentar_mesa")
			_agendar(2.9, "sentar_marley_cadeira")
			_agendar(2.9, "celular_mesa")
		"anim_marley_sentar_mesa":
			_animacao("marley", "sentar_mesa")
		"sentar_marley_cadeira":
			_sentar_ator("marley", true)
		"celular_mesa":
			if _celular != null:
				_celular_de = _celular.global_transform
			_celular_transicao = 0.0
			_celular_modo = "mesa"
		"marquise_senta_logo":
			_agendar(1.35, "marquise_sentar")
		"marquise_sentar":
			_animacao("marquise", "sentar_mesa")
			_sentar_ator("marquise", true)
		"marquise_levantar":
			_animacao("marquise", "levantar_mesa")
			_sentar_ator("marquise", false)
		"amaric_senta_logo":
			_agendar(1.45, "amaric_sentar_sofa")
		"amaric_sentar_sofa":
			_animacao("amaric", "sentar_sofa")
			_sentar_ator("amaric", true)
		"cena_sofa":
			# Corte com fade: Marley já deitado no sofá, TV qualquer +
			# ventilador + grilos. Família fica na cozinha (fora de quadro).
			_marley.position = Vector3(-2.6, SENTADO_Y, -9.3)
			_marley.rotation = Vector3(0.0, 0.15, 0.0)
			_sentar_ator("marley", true)
			_celular_modo = "mao"
			_celular_transicao = 1.0
			_atualizar_celular(0.016)
			_animacao("marley", "deitar_sofa")
			_fade_vel = 0.7
			_fade_alvo = 0.0
			_som_ambiente.stream = Audio.ambiente_sala()
			_som_ambiente.volume_db = -11.0
			_som_ambiente.play()
		"fade_meio":
			_fade_vel = 0.8
			_fade_alvo = 0.55
		"whats_recebe":
			_celular_brilho = 1.0
			_tocar_extra(Audio.celular_notificacao(), -15.0)
		"whats_envia":
			_tocar_extra(Audio.celular_tecla(), -18.0)
		"celular_vibra":
			_tocar_extra(Audio.celular_vibra(), -12.0)
		"celular":
			_celular_brilho = 1.0
			_tocar_extra(Audio.celular_notificacao(), -11.0)
		"tv_tensao":
			# TV volta ao noticiário, volume baixo; tensão discreta entra.
			_som_ambiente.stream = Audio.tv_noticias()
			_som_ambiente.volume_db = -16.0
			_som_ambiente.play()
			_tocar_camada(Audio.tensao_baixa(), -25.0)
		"tv_interferencia":
			_tocar_extra(Audio.tv_interferencia(), -13.0)
			_tv_flicker_t = 1.9
			_som_camada.volume_db = -20.0
		"amaric_porta":
			# Amaric vindo da área externa: entra pela porta da frente
			# enquanto a câmera está no Marley (posiciona fora de quadro).
			var amaric: Node3D = _atores["amaric"]
			amaric.position = Vector3(-0.95, 0, -7.55)
			amaric.rotation.y = PI
			amaric.set("agachado", false)
			_sentar_ator("amaric", false)
			_animacao("amaric", "abrir_porta")
			_som_camada.volume_db = -27.0
		"passos_casa":
			_tocar_extra(Audio.passos_casa(), -14.0)
		"levantar_todos":
			_sentar_ator("marley", false)
			_sentar_ator("amaric", false)
			_sentar_ator("josias", false)
			_sentar_ator("marquise", false)
		"tv":
			_fade_alvo = 0.0
		"preto":
			_fade_vel = 1.5
			_fade_alvo = 1.0
		"tempo2":
			_fade_vel = 0.5
			_fade_alvo = 1.0
		"aviao":
			# Avião grave e longe, crescendo na camada; sala quase some.
			_som_ambiente.stream = Audio.ambiente_sala()
			_som_ambiente.volume_db = -21.0
			_som_ambiente.play()
			_tocar_camada(Audio.aviao_distante(), -8.0)
		"sirene":
			_tocar_extra(Audio.sirene(), -14.0)
		"pre_explosao":
			# Antes de enviar: silêncio absoluto por um instante. O
			# clarão (e só depois o estrondo) vem agendado.
			_som_ambiente.stop()
			_som_camada.stop()
			_som_extra.stop()
			if _ambiente_cidade != null:
				_ambiente_cidade.silenciar(true)
			Audio.explosao()  # pré-sintetiza no silêncio, sem engasgo no clarão
			_agendar(1.35, "explosao")
		"explosao":
			_tempo_tremor = 0.0
			_flash_atual = 1.0
			_flash_espera = 0.45
			_tremor = 0.55
			_som_ambiente.stop()
			_som_camada.stop()
			# Sem duck (BE/BI): o passo está em legenda no estrondo e
			# o duck de diálogo (−6,9 dB) derrubava a explosão pra
			# RMS ≈ −25/pico ≈ 0,36; isenta, ela soa nos −1 dB
			# medidos (RMS −18,1/pico 0,79). Mix dos demais intacto.
			_tocar_extra(Audio.explosao(), -1.0, true)
		"onda":
			_tempo_tremor = 0.0
			_tremor = 1.0
			_fade_vel = 1.0
			_fade_alvo = 0.8
		"apagao":
			_fade_vel = 1.1
			_fade_alvo = 1.0
			_som_camada.stop()
			_som_ambiente.stream = Audio.apagao_zumbido()
			_som_ambiente.volume_db = -15.0
			_som_ambiente.play()
			# A bomba já caiu: mundo destruído por baixo do preto.
			_mundo.aplicar_era(false)
			if _otim != null:
				_otim.reavaliar()
			# Sob o preto: Marley ganha poeira de cinza (era depois) e
			# a cidade troca pra era depois — sem vazamento da viva.
			_corpo_marley.definir_era("depois")
			_audio_era_area(false, "casa", 0.5)
			if _ambiente_cidade != null:
				_ambiente_cidade.silenciar(false)
			_esconder_familia()
			_marley.position = _mundo.pos_spawn
			_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
			_corpo_marley.set("agachado", true)
		"zumbido":
			_som_ambiente.volume_db = -9.0
		"acordar":
			_fade_vel = 0.4
			_fade_alvo = 0.42
		"acordar2":
			_fade_vel = 0.3
			_fade_alvo = 0.12


func _tocar_camada(stream: AudioStream, volume_db: float) -> void:
	_camada_db = volume_db
	_som_camada.stream = stream
	_som_camada.volume_db = volume_db + linear_to_db(maxf(_duck_fator, 0.001))
	_som_camada.play()


func _agendar(segundos: float, acao: String) -> void:
	_agendadas.append([segundos, acao])


## Gesto corporal por passo, aplicado sobre a raiz do ator pelo diretor
## (não depende de API nova do personagem; se ele ganhar "gesto_pedido",
## recebe o pedido via set() e pode assumir a animação fina).
func _gesto(nome: String, tipo: String, duracao: float = 1.6) -> void:
	if tipo == "celular":
		duracao = maxf(duracao, 2.8)  # segura o celular a fala inteira
	var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
	if ator == null:
		return
	var corpo: Node = _corpo_marley if nome == "marley" else ator
	if corpo != null:
		corpo.set("gesto_pedido", tipo)
	for i: int in range(_gestos.size() - 1, -1, -1):
		if _gestos[i][0] == ator:
			ator.position -= _gestos[i][4]
			ator.rotation -= _gestos[i][5]
			_gestos.remove_at(i)
	_gestos.append([ator, tipo, 0.0, duracao, Vector3.ZERO, Vector3.ZERO])


func _gestos_remover() -> void:
	for gesto: Array in _gestos:
		var ator: Node3D = gesto[0]
		ator.position -= gesto[4]
		ator.rotation -= gesto[5]
		gesto[4] = Vector3.ZERO
		gesto[5] = Vector3.ZERO


func _gestos_aplicar(delta: float) -> void:
	for i: int in range(_gestos.size() - 1, -1, -1):
		var gesto: Array = _gestos[i]
		var ator: Node3D = gesto[0]
		gesto[2] = float(gesto[2]) + delta
		var t: float = float(gesto[2])
		var k: float = clampf(t / float(gesto[3]), 0.0, 1.0)
		# Envelope com entrada/saída de velocidade zero: evita o tranco
		# no primeiro e último frame dos gestos de raiz da cutscene.
		# O corpo esquelético continua fazendo a atuação fina por baixo.
		var env_entrada: float = smoothstep(0.0, 0.16, k)
		var env_saida: float = 1.0 - smoothstep(0.78, 1.0, k)
		var env: float = env_entrada * env_saida
		var frente := Vector3(sin(ator.rotation.y), 0.0, cos(ator.rotation.y))
		var pos := Vector3.ZERO
		var rot := Vector3.ZERO
		match String(gesto[1]):
			"risada":
				pos.y = 0.028 * absf(sin(t * 17.0)) * env
				rot.x = 0.07 * sin(t * 17.0) * env
				rot.z = 0.03 * sin(t * 13.0) * env
			"enfase":
				rot.x = 0.08 * sin(t * 9.0) * env
				pos.y = 0.012 * absf(sin(t * 9.0)) * env
			"suspiro":
				rot.x = 0.13 * env
				pos.y = -0.025 * env
			"olhar":
				# Varredura curta de cabeça, amortecida nas duas pontas.
				rot.y = 0.34 * sin(k * TAU) * env
			"servir":
				pos += frente * 0.2 * env
				rot.x = 0.16 * env
			"beijo":
				pos += frente * 0.42 * env
				pos.y -= 0.13 * env
				rot.x = 0.22 * env
			"beber":
				rot.x = -0.14 * env
				pos.y = 0.03 * env
			"celular":
				var segurar: float = clampf(minf(k / 0.18, (1.0 - k) / 0.18), 0.0, 1.0)
				rot.x = 0.2 * segurar
				pos.y = -0.02 * segurar
		ator.position += pos
		ator.rotation += rot
		gesto[4] = pos
		gesto[5] = rot
		if k >= 1.0:
			ator.position -= pos
			ator.rotation -= rot
			_gestos.remove_at(i)


## Interferência visual na TV: pisca a emissão da tela (material duplicado
## pra não sujar o cache do construtor) e restaura no fim.
func _processar_tv_flicker(delta: float) -> void:
	if _tv_flicker_t <= 0.0:
		return
	_tv_flicker_t -= delta
	if _tv_malha == null:
		var tela: Node = _mundo.get_node_or_null("TVLigada/TelaTV")
		if tela != null:
			for no: Node in tela.find_children("*", "MeshInstance3D", true, false):
				_tv_malha = no as MeshInstance3D
				break
		if _tv_malha != null and _tv_malha.material_override != null:
			_tv_material_original = _tv_malha.material_override
			_tv_malha.material_override = _tv_material_original.duplicate()
	if _tv_malha == null or _tv_malha.material_override == null:
		_tv_flicker_t = 0.0
		return
	if _tv_flicker_t <= 0.0:
		_tv_malha.material_override = _tv_material_original
		return
	var mat := _tv_malha.material_override as StandardMaterial3D
	if mat != null:
		mat.emission_enabled = true
		mat.emission_energy_multiplier = randf_range(0.12, 2.3)
		mat.albedo_color = Color(0.25, 0.45, 0.7).lerp(Color(0.75, 0.78, 0.8), randf())


## Som extra (risada, celular, rádio, explosão...). Por padrão sob o
## duck de diálogo; `sem_duck` isenta só este som (impacto maior que
## corta a fala — hoje só a explosão do prólogo). O próximo extra
## sem o parâmetro volta ao duck normal, sem estado vazando.
func _tocar_extra(stream: AudioStream, volume_db: float,
		sem_duck: bool = false) -> void:
	_extra_db = volume_db
	_extra_sem_duck = sem_duck
	_som_extra.stream = stream
	_som_extra.volume_db = volume_db if sem_duck \
		else volume_db + linear_to_db(maxf(_duck_fator, 0.001))
	_som_extra.play()


func _esconder_familia() -> void:
	if _celular != null:
		_celular.visible = false
	for nome: String in ["amaric", "marquise", "josias", "vizinho"]:
		var ator: Node3D = _atores.get(nome)
		if ator != null:
			ator.visible = false
	_marta.visible = true
	_marta.set("agachado", true)
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5


func _processar_prologo(delta: float) -> void:
	if _passo_i < 0 or _passo_i >= _passos.size():
		return
	# Ações agendadas (sentar ao chegar, explosão após o silêncio).
	for i: int in range(_agendadas.size() - 1, -1, -1):
		_agendadas[i][0] = float(_agendadas[i][0]) - delta
		if float(_agendadas[i][0]) <= 0.0:
			var acao: String = String(_agendadas[i][1])
			_agendadas.remove_at(i)
			_acao_prologo(acao)
	_processar_tv_flicker(delta)
	var duracao: float = _duracao_atual
	_prologo_t += delta
	var k: float = clampf(_prologo_t / duracao, 0.0, 1.0)
	# Smootherstep (5ª ordem): velocidade e aceleração chegam a zero
	# nas duas pontas do plano, reduzindo a sensação de câmera robótica.
	var suave: float = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
	# Câmera dirigida: desliza entre planos (ou fica no corte), com deriva
	# lenta dentro do plano, FOV interpolado e tremor na explosão.
	var pos: Vector3 = _cam_de.lerp(_cam_para, suave) + _deriva_atual * k
	_cam_cut.global_position = pos
	_cam_cut.fov = lerpf(_fov_de, _fov_para, suave)
	var alvo: Vector3 = _alvo_de.lerp(_alvo_para, suave) + _alvo_deriva_atual * k
	if pos.distance_squared_to(alvo) > 0.01:
		_cam_cut.look_at(alvo, Vector3.UP)
	# Tremor cinematográfico contínuo: frequências sobrepostas e
	# decaimento suave. Aleatoriedade por frame parecia vibração digital
	# e mudava de direção a cada FPS; a fase contínua mantém coerência.
	if _tremor > 0.001:
		_tempo_tremor += delta
		var amp: float = _tremor
		var tt: float = _tempo_tremor
		_cam_cut.global_position += Vector3(
			(sin(tt * 31.0) * 0.62 + sin(tt * 47.0 + 0.8) * 0.38),
			(sin(tt * 27.0 + 1.4) * 0.65 + sin(tt * 39.0) * 0.35),
			(sin(tt * 23.0 + 2.1) * 0.55 + sin(tt * 43.0 + 0.4) * 0.45)
		) * (0.05 * amp)
		_tremor = maxf(0.0, _tremor - delta * 0.35)
	else:
		_tempo_tremor = 0.0
	# Gestos saem antes dos movimentos e voltam por cima deles.
	_gestos_remover()
	for mov: Array in _movimentos:
		var ator: Node3D = mov[0]
		var pontos: Array = mov[1]
		var total: float = float(mov[5])
		if total > 0.001:
			var resto: float = suave * total
			var j: int = 1
			while j < pontos.size() - 1 and resto > (pontos[j] as Vector3).distance_to(pontos[j - 1]):
				resto -= (pontos[j] as Vector3).distance_to(pontos[j - 1])
				j += 1
			var de: Vector3 = pontos[j - 1]
			var para: Vector3 = pontos[j]
			var trecho: float = de.distance_to(para)
			ator.position = de.lerp(para, clampf(resto / trecho, 0.0, 1.0) if trecho > 0.001 else 1.0)
			if bool(mov[4]) and k < 0.85 and trecho > 0.05:
				# Anda olhando pra onde vai; no fim assume a rotação final.
				var dir: Vector3 = para - de
				ator.rotation.y = lerp_angle(ator.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))
			else:
				ator.rotation.y = lerp_angle(float(mov[2]), float(mov[3]), suave)
		else:
			ator.position = pontos[pontos.size() - 1]
			ator.rotation.y = lerp_angle(float(mov[2]), float(mov[3]), suave)
		if k >= 1.0:
			var corpo_parado: Node = _corpo_de(String(mov[6])) if mov.size() > 6 else null
			if corpo_parado != null:
				corpo_parado.set("velocidade_visual", 0.0)
	_gestos_aplicar(delta)
	_atualizar_celular(delta)
	# WhatsApp: mantém as duas mãos no celular entre uma mensagem e
	# outra (o gesto do personagem dura 1,7s; sem renovar, os braços
	# caíam no meio da conversa e o celular ficava solto na mão).
	for nome_anim: String in _anim_parar_em.keys():
		_anim_parar_em[nome_anim] = float(_anim_parar_em[nome_anim]) - delta
		if float(_anim_parar_em[nome_anim]) <= 0.0:
			_anim_parar_em.erase(nome_anim)
			var corpo_anim: Node = _corpo_de(nome_anim)
			if corpo_anim != null and corpo_anim.has_method("parar_animacao"):
				corpo_anim.parar_animacao()
	_gesto_celular_t -= delta
	# Renovação do digitar só em passo de RESPONDER (a ação do passo
	# declara anim:marley:digitar); no passo de "ler" (gesto celular)
	# renovar sobrepunha a alternância ler/digitar da encenação (AM).
	if _passo_i >= 0 and _passo_i < _passos.size() \
			and "anim:marley:digitar" in String(_passos[_passo_i][4]) \
			and _gesto_celular_t <= 0.0:
		_gesto_celular_t = 2.6
		_animacao("marley", "digitar")
	# Fim da exibição: a legenda sai (fade no HUD), a boca para e o
	# plano respira no silêncio pelo intervalo antes da próxima fala.
	if not _em_intervalo_prologo and _prologo_t >= duracao:
		_em_intervalo_prologo = true
		# Conta a partir do frame em que a legenda realmente sai,
		# pra o respiro nunca encolher num frame lento.
		_intervalo_prologo_restante = _intervalo_atual
		_hud.mostrar_legenda("")
		_desligar_boca()  # intervalo: boca fechada, amplitude -1
		_atualizar_falante("")
		var legenda_atual: String = String(_passos[_passo_i][1])
		var legenda_proxima: String = ""
		if _passo_i + 1 < _passos.size():
			legenda_proxima = String(_passos[_passo_i + 1][1])
			# Intervalo é o momento barato: sintetiza a próxima fala
			# agora (custo fora do frame em que a legenda entra).
			var passo_proximo: Array = _passos[_passo_i + 1]
			_preaquecer_voz_boca(legenda_proxima,
				Prologo.duracao_exibicao(passo_proximo),
				_emocao_da_acao(String(passo_proximo[4])))
		# Saindo do celular: o painel desliza pra fora durante o
		# intervalo, não junto com a próxima fala.
		if Prologo.eh_whatsapp(legenda_atual) and not Prologo.eh_whatsapp(legenda_proxima):
			_hud.fechar_whatsapp()
	elif _em_intervalo_prologo:
		_intervalo_prologo_restante -= delta
		if _intervalo_prologo_restante <= 0.0:
			var legenda_feita: String = String(_passos[_passo_i][1])
			if not _exploracao_antes_feita and legenda_feita.begins_with("MARLEY: Meu Deus"):
				_exploracao_antes_feita = true
				_iniciar_exploracao(false)
			elif not _exploracao_pos_feita and "termina o jantar" in legenda_feita:
				_exploracao_pos_feita = true
				_iniciar_exploracao(true)
			else:
				_proximo_passo()



## --- Exploracao livre da casa (antes do jantar / pos-janta) ---
func _iniciar_exploracao(pos_janta: bool) -> void:
	_explorando_casa = true
	_pos_janta = pos_janta
	_hud.mostrar_legenda("")
	_hud.definir_letterbox(false)
	_definir_cutscene_otim(false)
	_sentar_ator("marley", false)
	_marley.set_physics_process(true)
	_marley.set("controle_ativo", true)
	_marley.velocity = Vector3.ZERO
	if _corpo_marley != null:
		_corpo_marley.set("explorando", true)
		_corpo_marley.set("falando", false)
		_corpo_marley.set("gesticulando", false)
	_rig.definir_yaw(_marley.rotation.y + PI)
	for no_cam: Node in _rig.find_children("*", "Camera3D", true, false):
		(no_cam as Camera3D).current = true
	if pos_janta:
		_definir_objetivo("Pega um cafe na cozinha e sobe pra ver a noite da janela.")
	else:
		_definir_objetivo("A comida ta na mesa. Explora a casa ou vai jantar.")


func _terminar_exploracao() -> void:
	_explorando_casa = false
	_inspecao_t = 0.0
	_inspecao_no = null
	if _corpo_marley != null:
		_corpo_marley.set("explorando", false)
	_marley.set_physics_process(false)
	_marley.set("controle_ativo", false)
	_marley.velocity = Vector3.ZERO
	_hud.mostrar_interagir("")
	_definir_objetivo("")
	_hud.definir_letterbox(true)
	if _cam_cut != null:
		_cam_cut.current = true
	_definir_cutscene_otim(true, _corpo_marley)
	if not _pos_janta:
		# Volta pro ponto exato de onde o roteiro continua.
		_marley.position = Vector3(0.15, 0, -10.15)
		_marley.rotation.y = 2.55
	_proximo_passo()


func _inspecionavel_perto() -> Node3D:
	var melhor: Node3D = null
	var melhor_d: float = 1.7
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.visible:
			continue
		var d: float = _marley.global_position.distance_to(n3.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = n3
	return melhor


func _processar_exploracao(delta: float) -> void:
	_gestos_aplicar(delta)
	if _cafe_cutscene_t > 0.0:
		_cafe_cutscene_t -= delta
		if _cafe_cutscene_t <= 0.0:
			_hud.definir_letterbox(false)
			_terminar_exploracao()
		return
	if _inspecao_t > 0.0:
		_inspecao_t -= delta
		if _inspecao_t <= 0.0:
			_encerrar_inspecao()
		return
	var perto: Node3D = _inspecionavel_perto()
	var pos: Vector3 = _marley.global_position
	if not _pos_janta and pos.distance_to(Vector3(2.3, 0, -12.55)) < 1.5:
		_hud.mostrar_interagir("Sentar pra jantar")
	elif _pos_janta and not _com_cafe and pos.distance_to(Vector3(3.1, 0, -13.4)) < 1.8:
		_hud.mostrar_interagir("Pegar cafe")
	elif _pos_janta and _com_cafe and _perto_janela_ampla():
		_hud.mostrar_interagir("Ver a noite")
	elif perto != null:
		_hud.mostrar_interagir("Examinar " + String(perto.get_meta("nome_exibicao", "objeto")))
	else:
		_hud.mostrar_interagir("")


func _perto_janela_ampla() -> bool:
	var janela: Node = _mundo.find_child("JanelaAmplaSegundoAndar", true, false)
	if janela is Node3D:
		return _marley.global_position.distance_to((janela as Node3D).global_position) < 2.2
	return _marley.global_position.y > 2.4


func _interagir_exploracao() -> void:
	if _cafe_cutscene_t > 0.0:
		_cafe_cutscene_t = 0.01  # pulavel
		return
	if _inspecao_t > 0.0:
		_encerrar_inspecao()  # devolver/pular
		return
	var pos: Vector3 = _marley.global_position
	if not _pos_janta and pos.distance_to(Vector3(2.3, 0, -12.55)) < 1.5:
		_terminar_exploracao()
		return
	if _pos_janta and not _com_cafe and pos.distance_to(Vector3(3.1, 0, -13.4)) < 1.8:
		_com_cafe = true
		_animacao("marley", "pegar_xicara")
		_definir_objetivo("Sobe pro segundo andar, ate a janela.")
		return
	if _pos_janta and _com_cafe and _perto_janela_ampla():
		# Cutscene do cafe: so comeca aqui, na janela.
		_cafe_cutscene_t = 7.0
		_marley.set("controle_ativo", false)
		_hud.definir_letterbox(true)
		_hud.mostrar_interagir("Pular")
		_definir_objetivo("")
		_animacao("marley", "janela_apoiar")
		_animacao("marley", "beber_cafe_paisagem")
		return
	var perto: Node3D = _inspecionavel_perto()
	if perto != null:
		_iniciar_inspecao(perto)


func _iniciar_inspecao(no: Node3D) -> void:
	_inspecao_no = no
	_inspecao_t = 3.2
	_marley.set("controle_ativo", false)
	var tipo: String = String(no.get_meta("tipo_inspecao", "objeto"))
	var nome: String = String(no.get_meta("nome_exibicao", "Objeto"))
	if _rig.has_method("definir_inspecao"):
		_rig.definir_inspecao(true, no.global_position + Vector3(0, 0.25, 0))
	if _hud.has_method("definir_inspecao"):
		_hud.definir_inspecao(nome)
	match tipo:
		"violao":
			_animacao("marley", "pegar_violao")
			_tocar_extra(Audio.tocar_violao("arpejo"), -12.0)
		"papagaio":
			_animacao("marley", "papagaio_mao")
			_tocar_extra(Audio.papagaio_reagir("aproximar"), -12.0)
		"quadro", "foto":
			_animacao("marley", "examinar_quadro")
			_tocar_extra(Audio.inspecao_som("pegar", "foto"), -16.0)
		_:
			_animacao("marley", "inspecionar_objeto")
			_tocar_extra(Audio.inspecao_som("pegar", "madeira"), -16.0)
	var texto: String = String(no.get_meta("texto_exame", ""))
	if texto != "":
		_hud.mostrar_legenda(texto)


func _encerrar_inspecao() -> void:
	_inspecao_t = 0.0
	_inspecao_no = null
	if _rig.has_method("definir_inspecao"):
		_rig.definir_inspecao(false)
	if _hud.has_method("definir_inspecao"):
		_hud.definir_inspecao("")
	_hud.mostrar_legenda("")
	_tocar_extra(Audio.inspecao_som("devolver", "madeira"), -18.0)
	_marley.set("controle_ativo", true)


## Pós-prólogo compartilhado (fim natural, Pular ou restauração de
## checkpoint): limpa filas/sons da era antes — nenhum som do antes
## (TV, jantar, camada) vaza pro depois —, troca a era, liga capítulo
## + sistemas e devolve câmera/controle. Posição/etapa/fala de entrada
## são de quem chama.
func _preparar_pos_prologo(dados_capitulo: Dictionary = {},
		dados_jogador: Dictionary = {}) -> void:
	_passos = []
	_passo_i = -1
	_em_intervalo_prologo = false
	_intervalo_atual = 0.0
	# A fila do gameplay começa limpa (o respiro final do prólogo já
	# passou; no Pular, a troca imediata é a intenção do jogador).
	_falas.clear()
	_fala_ativa = false
	_em_intervalo_fala = false
	_intervalo_fala_restante = 0.0
	_ultima_fala_texto = ""
	_gestos_remover()
	_gestos.clear()
	_agendadas.clear()
	# Pular no meio de uma animação cíclica (digitar/comer) não pode
	# deixar a pose presa no gameplay.
	_anim_parar_em.clear()
	for nome_anim: String in ["marley", "amaric", "marquise", "josias"]:
		var corpo_anim: Node = _corpo_de(nome_anim)
		if corpo_anim != null and corpo_anim.has_method("parar_animacao"):
			corpo_anim.parar_animacao()
	_parar_voz()
	_som_camada.stop()
	_som_extra.stop()
	_som_ambiente.stop()
	if _sons_espaciais != null:
		_sons_espaciais.parar_todos()
	_tv_flicker_t = 0.0
	if _tv_malha != null and _tv_material_original != null:
		_tv_malha.material_override = _tv_material_original
	_fade_vel = 0.55
	_flash_espera = 0.0
	_mundo.aplicar_era(false)
	_aplicar_grading_depois()
	if _otim != null:
		_otim.reavaliar()
	# Voltou pro gameplay (fim/Pular/checkpoint): política agressiva
	# de LOD de novo; diálogo novo religa via _dizer.
	_definir_cutscene_otim(false)
	# Pickups do pós-bomba aparecem (no prólogo ficam ocultos).
	for id_pickup: String in _pickups.keys():
		var pickup: Dictionary = _pickups[id_pickup]
		(pickup["no"] as Node3D).visible = not bool(pickup["pego"])
	_esconder_familia()
	# Pós-bomba: quem manda no ambiente é a cidade viva (era depois,
	# vento/estalos/silêncio) — sem loop de vento duplicado por cima.
	# No Pular, a troca de era e a sujeira do Marley acontecem aqui.
	_corpo_marley.definir_era("depois")
	_audio_era_area(false, "casa", 0.55)
	if _ambiente_cidade != null:
		_ambiente_cidade.silenciar(false)
	Audio.preaquecer_integracao()
	# Capítulo 1 + sistemas do jogador ligados de verdade: o capítulo
	# recebe os marcos, os sistemas rodam no loop (saúde/radiação/
	# inventário/interação/ruído) e o HUD reage por sinais.
	_capitulo1 = Capitulo1.new()
	if dados_capitulo.is_empty():
		_capitulo1.iniciar({})
	else:
		_capitulo1.carregar_estado(dados_capitulo)
	_jog = _capitulo1.sistemas_jogador()
	if not dados_jogador.is_empty():
		_jog.carregar(dados_jogador)
	_ligar_sistemas()
	_marley.set_physics_process(true)
	_marley.set("controle_ativo", true)
	_fade_alvo = 0.0
	_flash_atual = 0.0
	_hud.definir_letterbox(false)
	_hud.mostrar_legenda("")
	_hud.mostrar_interagir("")
	_rig.definir_yaw(_marley.rotation.y + PI)
	# Câmera de gameplay volta a ser a atual (enquadramento aprovado).
	for no: Node in _rig.find_children("*", "Camera3D", true, false):
		(no as Camera3D).current = true
	if _cam_cut != null:
		_cam_cut.queue_free()
		_cam_cut = null
	_atualizar_falante("")
	_sentar_ator("marley", false)
	# Por último: _atualizar_falante acima ainda enxerga etapa
	# PROLOGO na restauração (FSM troca depois) e religaria o modo.
	_definir_cutscene_otim(false)


## Grading do pós-bomba: quem manda é o perfil único
## visual.aplicar_atmosfera (Frente Z, ligado no mundo pela AK —
## saturação 0,87/contraste 1,05/glow contido por qualidade).
## Esvaziado de propósito: sobrescrever aqui com valores próprios
## desfazia o perfil logo depois do aplicar_era.
func _aplicar_grading_depois() -> void:
	pass


func _terminar_prologo() -> void:
	_preparar_pos_prologo()
	_marley.position = _mundo.pos_spawn
	_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
	_marley.velocity = Vector3.ZERO
	_corpo_marley.set("agachado", true)
	_marley.position.y = 0.0
	_ir_etapa(Etapa.ESCOMBROS)
	_definir_objetivo("Sai dos escombros.")
	_dizer([["MARLEY: (tossindo) ...Mãe? Pai? ...Alguém?", 4.0]])
	_salvar_checkpoint()


# ---------------------------------------------------------------- diálogos
func _dizer(falas: Array, cutscene: bool = false) -> void:
	# Toda fala entra no fim da fila: nada apaga nem encurta a fala
	# que está na tela (nem cutscene nova, nem fala enfileirada no
	# meio). O relógio da fala atual não é resetado aqui.
	_falas.append_array(falas)
	# Diálogo (cutscene ou exploração) pede LOD de conversa: foco em
	# quem fala; _processar_falas troca o foco e desliga ao esvaziar.
	if not falas.is_empty():
		_definir_cutscene_otim(true, _foco_da_fala(String(falas[0][0])))
	if cutscene:
		_em_cutscene = true
		_marley.set("controle_ativo", false)
		_hud.mostrar_interagir("Pular ▸")


func _processar_falas(delta: float) -> void:
	# Fase de intervalo: tela sem legenda pelo respiro definido em
	# Prologo.intervalo_entre antes da próxima fala (ou do fim).
	if _em_intervalo_fala:
		_intervalo_fala_restante -= delta
		if _intervalo_fala_restante > 0.0:
			return
		_em_intervalo_fala = false
		if _falas.is_empty():
			_hud.mostrar_interagir("")
			# Diálogo acabou: volta a política de gameplay antes do
			# encadeamento (que pode abrir diálogo novo e religar).
			_definir_cutscene_otim(false)
			if _em_cutscene:
				_em_cutscene = false
				_ao_terminar_cutscene()
			return
	if _falas.is_empty():
		return
	var atual: Array = _falas[0]
	if not _fala_ativa:
		_fala_ativa = true
		_fala_tempo = 0.0
		_hud.mostrar_legenda(String(atual[0]))
		_definir_cutscene_otim(true, _foco_da_fala(String(atual[0])))
		# Mesma regra do prólogo: voz dentro da legenda, sem vazar
		# pro intervalo; rubrica/WhatsApp/TV não vocalizam nem
		# mexem boca. Quem fala (Marley/Kaick/Marta) ganha a boca
		# sincronizada no envelope da voz (Frente BQ).
		_tocar_voz_com_boca(String(atual[0]),
			maxf(float(atual[1]),
				Prologo.duracao_legenda(String(atual[0]))))
	_fala_tempo += delta
	# Exibição: o tempo do roteiro, nunca menos que o tempo de
	# leitura proporcional ao tamanho da fala (rubrica pura vale o
	# tempo dado — ver _exibicao_fala, Frente BX).
	var exibicao: float = _exibicao_fala(String(atual[0]),
		float(atual[1]))
	if _fala_tempo >= exibicao:
		_ultima_fala_texto = String(atual[0])
		_falas.pop_front()
		_fala_ativa = false
		_fala_tempo = 0.0
		_hud.mostrar_legenda("")
		_desligar_boca()  # intervalo: boca fechada, amplitude -1
		var proxima_texto: String = String(_falas[0][0]) if not _falas.is_empty() else ""
		if Prologo.eh_whatsapp(_ultima_fala_texto) and not Prologo.eh_whatsapp(proxima_texto):
			_hud.fechar_whatsapp()
		# Intervalo mesmo com a fila vazia: se outra fala chegar logo
		# em seguida, ela espera o respiro restante em vez de entrar
		# em cima da anterior; o fim da cutscene também respira.
		_em_intervalo_fala = true
		_intervalo_fala_restante = Prologo.intervalo_entre(_ultima_fala_texto, proxima_texto)
		# Pré-aquece a próxima fala no respiro (síntese fora do frame
		# em que a legenda entra; cache acerta na hora de tocar).
		if not _falas.is_empty():
			_preaquecer_voz_boca(proxima_texto,
				maxf(float(_falas[0][1]),
					Prologo.duracao_legenda(proxima_texto)),
				"neutro")


func _ao_terminar_cutscene() -> void:
	# Pular/fim da fala da morte não avança a história: o reload pro
	# checkpoint já está agendado em _ao_marley_morrer (QA Q).
	if _morte_tratada:
		return
	# Cutscene que termina devolve o controle por padrão; quem
	# encadeia outra cutscene (rádio -> recomposição) desliga de
	# novo no _dizer. Sem isto o encontro com o Kaick (FAROL) nunca
	# devolvia o controle e SUPRIMENTOS nascia em soft-lock (QA Q).
	_marley.set("controle_ativo", true)
	match _etapa:
		Etapa.RADIO:
			_chiado.stop()
			_iniciar_recompor()
		Etapa.RECOMPOR:
			_ir_etapa(Etapa.PORTA)
			_corpo_marley.set("agachado", false)  # levantou (vale no Pular)
			_marley.set("controle_ativo", true)
			_definir_objetivo("Sai pra rua. Segue em direção ao farol — e depois, a Barra.")
			_salvar_checkpoint()
		Etapa.RESGATE:
			# Vizinha de pé: checkpoint ANTES da escolha moral (Cena 4).
			_marta.set("agachado", false)
			_marley.set("ferido", false)
			_marley.set("controle_ativo", true)
			# Pular a cutscene não pode pular evento: rangeu antes de puxar.
			if _capitulo1.proximo_evento() == "estrutura_rangeu":
				_cap_evento("estrutura_rangeu")
			_cap_evento("vizinha_puxada")
			_ir_etapa(Etapa.ESCOLHA)
			_definir_objetivo("Ela precisa de água, comida e remédio.")
			_salvar_checkpoint()
			_mostrar_escolha_vizinha()
		Etapa.FIM:
			_marley.set("controle_ativo", true)
			_salvar_checkpoint()


func _iniciar_radio() -> void:
	# Rádio no meio dos escombros: Amaric fragmentado, corte definitivo.
	_ir_etapa(Etapa.RADIO)
	_chiado.play()
	_tocar_extra(Audio.radio_fragmento(), -7.0)
	_dizer([
		["[rádio, chiado] AMARIC: Marley*]€\'&/@38: s...corro$2'elaksj...", 4.2],
		["MARLEY: Pai?! Pai, sou eu! Tô aqui, tô vivo!", 3.6],
		["[rádio] AMARIC: ...estou na Barr2&3&&3... tua mãe... o vô...", 4.2],
		["MARLEY: Barra? Barra dos Coqueiros? Fala de novo, tá cortando!", 3.8],
		["[rádio] AMARIC: ...não volta pra— [chiado] ...Kaick... farol...", 4.2],
		["[o rádio morre de vez. Só o chiado, depois nem isso.]", 3.6],
		["MARLEY: Pai? ...Pai!", 3.2],
	], true)


func _iniciar_recompor() -> void:
	# Marley associa as peças: senta, respira, monta o plano.
	_ir_etapa(Etapa.RECOMPOR)
	_tocar_extra(Audio.violino_recomposicao(), -15.0)
	_corpo_marley.set("agachado", true)
	_dizer([
		["MARLEY: Tá. Tá bom. Respira, Marley. Pensa.", 3.8],
		["MARLEY: Eles saíram. Mãe, pai, vô... saíram achando que eu tinha morrido.", 4.6],
		["MARLEY: 'Estou na Barra'. Barra dos Coqueiros. É pra lá que eles foram.", 4.4],
		["MARLEY: E o Kaick... 'farol'. Foi o que deu pra ouvir.", 4.4],
		["MARLEY: Primeiro o Kaick. Depois a Barra. Um passo de cada vez.", 4.2],
		["[ele se levanta devagar, com a foto da família no bolso.]", 3.8],
	], true)
	var tween: Tween = create_tween()
	tween.tween_interval(17.0)
	tween.tween_callback(func() -> void: _corpo_marley.set("agachado", false))


# ---------------------------------------------------------------- interação
func _distancia_de(pos: Vector3) -> float:
	var a: Vector3 = _marley.global_position
	return Vector2(a.x - pos.x, a.z - pos.z).length()


func _atualizar_interacao() -> void:
	if _em_cutscene:
		return
	_interacao_atual = ""
	var texto: String = ""
	match _etapa:
		Etapa.ESCOMBROS:
			if _distancia_de(_mundo.pos_spawn) < 2.2:
				_interacao_atual = "escombros"
				texto = "Empurrar os escombros"
		Etapa.PERTENCES:
			# Sistema de interação escolhe o item (distância/frente);
			# item já pego sai do registro em _pegar_item.
			if _jog != null:
				var frente: Vector3 = _marley.global_basis.z
				# Prefixo "item:": escombros/porta/marta (prioridade
				# maior, outras etapas) não roubam o candidato dos
				# pertences — faca/garrafa decidem entre si por
				# distância/olhar/histerese (sistemas/interacao.gd).
				var cand: Dictionary = _jog.interacao.melhor_candidato(
					_marley.global_position, frente, "item:")
				var cand_id: String = String(cand.get("id", ""))
				if cand_id.begins_with("item:"):
					_interacao_atual = cand_id
					texto = String(cand["texto"])
				else:
					# Pertence colado (<1,7m) não some do botão só
					# por estar de costas pro Marley (faca/garrafa a
					# <1m uma da outra): o mais perto não pego entra.
					var melhor_item: float = 1.7
					for id_item: String in ["mochila", "faca",
							"garrafa"]:
						if _pertences.has(id_item) \
								or not _mundo.itens.has(id_item):
							continue
						var dist_item: float = _distancia_de(
							(_mundo.itens[id_item] as Node3D)
								.global_position)
						if dist_item < melhor_item:
							melhor_item = dist_item
							_interacao_atual = "item:" + id_item
							texto = {"mochila": "Pegar a mochila",
								"faca": "Pegar a faca",
								"garrafa": "Pegar a garrafa"}.get(
								id_item, "Pegar")
		Etapa.RADIO:
			# Foto opcional continua coletável até o rádio disparar.
			if not _pertences.has("foto") and _distancia_de((_mundo.itens["foto"] as Node3D).global_position) < 1.7:
				_interacao_atual = "item:foto"
				texto = "Pegar a foto"
		Etapa.PORTA:
			if not _carregando_porta and _distancia_de(_mundo.porta.global_position) < 2.0:
				_interacao_atual = "porta"
				texto = "Pegar a porta de madeira"
			elif _carregando_porta and _marley.global_position.x > 10.6 and _marley.global_position.x < 13.2 and absf(_marley.global_position.z - 6.0) < 4.6:
				_interacao_atual = "ponte"
				texto = "Apoiar a porta sobre o vão"
		Etapa.VOZ:
			if _distancia_de(_mundo.pos_marta) < 2.6:
				_interacao_atual = "marta"
				texto = "Ajudar a vizinha"
		Etapa.ROTA:
			var prox: String = _capitulo1.proximo_evento() \
				if _capitulo1 != null else ""
			if prox in ["viga_pegada", "viga_posicionada"] \
					and _distancia_de(Vector3(58.2, 0, 15.6)) < 3.2:
				_interacao_atual = "rota_viga"
				texto = "Escorar a viga" if prox == "viga_pegada" \
					else "Firmar a viga e passar por baixo"
			elif prox == "carro_arrastado" \
					and _distancia_de(Vector3(59.6, 0, 20.8)) < 3.4:
				_interacao_atual = "rota_carro"
				texto = "Empurrar o carro"
			elif prox == "corda_alcancada" \
					and _distancia_de(Vector3(56.4, 0, 23.4)) < 3.2:
				_interacao_atual = "rota_corda"
				texto = "Segurar na corda"
			elif prox == "madeira_movida" \
					and _distancia_de(Vector3(59.0, 0, 31.4)) < 3.2:
				_interacao_atual = "rota_madeira"
				texto = "Mover a madeira"
		Etapa.FAROL:
			if _capitulo1 != null and _capitulo1.proximo_evento() \
					== "abrigado_atras_do_carro" \
					and _distancia_de(Vector3(59.9, 0, 36.6)) < 3.0:
				_interacao_atual = "rota_abrigo"
				texto = "Se abrigar atrás do carro"
		Etapa.SUPRIMENTOS:
			var melhor_sup: float = 2.2
			for id_sup: String in _suprimentos.keys():
				var sup: Dictionary = _suprimentos[id_sup]
				var dist_sup: float = _distancia_de(
					(sup["no"] as Node3D).global_position)
				if not bool(sup["pego"]) and dist_sup < melhor_sup:
					melhor_sup = dist_sup
					_interacao_atual = "suprimento:" + id_sup
					texto = String(sup["texto"])
			if _interacao_atual == "" and _suprimentos_pegos >= 3 \
					and _distancia_de(Vector3(66.8, 0, 33.0)) < 3.2:
				_interacao_atual = "rota_saida"
				texto = "Mover a estrutura da saída"
		Etapa.COOPERATIVO:
			# Ajudar vale perto da estrutura OU perto do Kaick (se o
			# Marley saiu da zona e voltou por outro ângulo, a ajuda
			# continua alcançável — sem soft-lock de zona).
			if _capitulo1 != null and _capitulo1.proximo_evento() \
					== "ajudou_kaick_atravessar" \
					and (_distancia_de(Vector3(66.8, 0, 33.0)) < 3.6
						or (_kaick != null and _distancia_de(
							_kaick.global_position) < 3.0)):
				_interacao_atual = "rota_ajudar_kaick"
				texto = "Ajudar o Kaick a atravessar"
	# Pickup do mundo (pistola/máscara/kit): depois da interação da
	# etapa (sequência manda), antes do combate — pegar a pistola
	# com contaminado perto não pode virar tiro sem querer.
	if _interacao_atual == "" and _etapa != Etapa.PROLOGO \
			and _jog != null:
		var melhor_pickup: float = 2.0
		for id_pickup: String in _pickups.keys():
			var pickup: Dictionary = _pickups[id_pickup]
			if bool(pickup["pego"]):
				continue
			# Loot da casa (álcool a 1,2m da garrafa) não rouba o botão
			# dos pertences/escombros: sequência da casa manda primeiro,
			# o loot continua lá pra pegar no rádio/porta.
			if pickup.has("item") and _etapa in [Etapa.ESCOMBROS,
					Etapa.PERTENCES]:
				continue
			var dist_pickup: float = _distancia_de(
				(pickup["no"] as Node3D).global_position)
			if dist_pickup < melhor_pickup:
				melhor_pickup = dist_pickup
				_interacao_atual = "pickup:" + id_pickup
				texto = String(pickup["texto"])
	# Combate: contaminado perto + arma equipada, o mesmo botão vira
	# golpe (faca silenciosa; tiro chama o bairro pelo ruído).
	if _interacao_atual == "" and _contaminado_ativo and _jog != null \
			and _jog.inventario.arma_equipada() != "":
		for no: Node in _contaminados:
			if no.visible and no.process_mode != Node.PROCESS_MODE_DISABLED \
					and _distancia_de((no as Node3D).global_position) < 2.1:
				_interacao_atual = "atacar"
				texto = "Golpear com a faca" \
					if _jog.inventario.arma_equipada() == "faca" \
					else "Atirar"
				break
	# Escalada contextual (estilo TLOU): sem interação de etapa na
	# frente, obstáculo escalável oferece Subir/Passar por cima.
	if _interacao_atual == "" and _marley.has_method("detectar_escalada") \
			and bool(_marley.get("controle_ativo")):
		var det: Dictionary = _marley.detectar_escalada()
		if bool(det.get("possivel", false)):
			_interacao_atual = "escalar"
			texto = "Passar por cima" if str(det.get("tipo", "")) == "pequeno" \
				else "Subir"
	# Borda vermelha quando o botão vira golpear/atirar (HUD Frente K).
	_hud.definir_interacao(texto, _interacao_atual == "atacar")


func _interagir() -> void:
	if _etapa == Etapa.PROLOGO and _explorando_casa:
		_interagir_exploracao()
		return
	if _etapa == Etapa.PROLOGO:
		_terminar_prologo()
		return
	if _em_cutscene:
		# Pular: limpa fila e intervalo pendente de uma vez.
		_parar_voz()
		_falas.clear()
		_fala_ativa = false
		_em_intervalo_fala = false
		_intervalo_fala_restante = 0.0
		_hud.mostrar_legenda("")
		_hud.mostrar_interagir("")
		_em_cutscene = false
		_definir_cutscene_otim(false)
		_ao_terminar_cutscene()
		return
	match _interacao_atual:
		"atacar":
			_golpear()
		"escombros":
			_som_espacial(Audio.interagir_empurrar(),
				_marley.global_position, -10.0)
			if _jog != null:
				_jog.emitir_ruido(_marley.global_position,
					"queda_objeto")
			if _capitulo1 != null:
				_capitulo1.registrar_evento("escombros_afastados")
				_capitulo1.registrar_evento("controle_assumido")
			_mundo.escombros_spawn.visible = false
			_corpo_marley.set("agachado", false)
			_ir_etapa(Etapa.PERTENCES)
			_definir_objetivo("Pega o que der pra aproveitar na casa. Mochila, alguma coisa pra se defender, água.")
			_dizer([["MARLEY: Ai... dois dias. Dois dias embaixo disso.", 3.4]])
		"porta":
			_carregando_porta = true
			_marley.set("carregando_porta", true)
			_som_espacial(Audio.porta_madeira(),
				_marley.global_position, -12.0)
			if _jog != null:
				_jog.emitir_ruido(_marley.global_position, "porta")
			_definir_objetivo("Leva a porta até o vão na rua e apoia ela atravessada.")
		"ponte":
			_apoiar_ponte()
		"marta":
			_iniciar_resgate()
		"rota_viga", "rota_carro", "rota_corda", "rota_madeira", \
				"rota_abrigo", "rota_saida", "rota_ajudar_kaick":
			_interagir_rota(_interacao_atual)
		"escalar":
			if _marley.has_method("iniciar_escalada"):
				_marley.iniciar_escalada()
		_:
			if _interacao_atual.begins_with("item:"):
				_pegar_item(_interacao_atual.trim_prefix("item:"))
			elif _interacao_atual.begins_with("suprimento:"):
				_pegar_suprimento(
					_interacao_atual.trim_prefix("suprimento:"))
			elif _interacao_atual.begins_with("pickup:"):
				_pegar_pickup(_interacao_atual.trim_prefix("pickup:"))


func _pegar_item(id: String) -> void:
	# Já pego não pega de novo: no restore o registro de interagíveis
	# nasce completo e a mochila duplicava comida/kit (QA Q).
	if _pertences.has(id):
		return
	_pertences[id] = true
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	if _jog != null:
		_jog.interacao.remover("item:" + id)
		# Inventário de verdade: faca equipa, garrafa vira água.
		if id == "faca":
			_jog.inventario.adicionar("faca", 1)
		elif id == "garrafa":
			_jog.inventario.adicionar("agua", 1)
	if _capitulo1 != null and id == "garrafa":
		_capitulo1.adicionar_item("agua", 1)
	var item: Node3D = _mundo.itens[id]
	item.visible = false
	if id == "mochila":
		# Dentro da mochila: comida + kit médico — é o que a escolha
		# moral da Cena 4 pode entregar (sem isso ela não pesa).
		if _capitulo1 != null:
			_capitulo1.adicionar_item("comida", 1)
			_capitulo1.adicionar_item("kit_medico", 1)
		if _jog != null:
			_jog.inventario.adicionar("comida", 1)
			_jog.inventario.adicionar("kit_medico", 1)
		# Mochila presa ao tronco do Marley (reage ao corpo/escalada).
		var corpo_m: Node = _corpo_marley
		if corpo_m != null and corpo_m.has_method("anexar_mochila"):
			corpo_m.anexar_mochila()
		_dizer([["MARLEY: Minha mochila. Tá... tá inteira, pelo menos.", 3.2]])
	elif id == "faca":
		_dizer([["MARLEY: A faca do pai. Melhor que nada.", 3.0]])
	elif id == "garrafa":
		_dizer([["MARLEY: Água. Não sei há quanto tempo, mas é água.", 3.2]])
	elif id == "foto":
		_dizer([["MARLEY: ...A gente vai se ver de novo. Vai.", 3.6]])
	var faltam: Array = []
	for necessario: String in ["mochila", "faca", "garrafa"]:
		if not _pertences.has(necessario):
			faltam.append(necessario)
	if faltam.is_empty() and _etapa == Etapa.PERTENCES:
		_cap_evento("celular_examinado")  # Cena 1 fecha; placa é a Cena 2
		_ir_etapa(Etapa.RADIO)
		_definir_objetivo("Tem um chiado vindo dos escombros da sala...")
		_dizer([["MARLEY: Que barulho é esse? ...É o rádio do pai.", 3.6]])


func _apoiar_ponte() -> void:
	_carregando_porta = false
	_marley.set("carregando_porta", false)
	_ponte_pronta = true
	_som_espacial(Audio.porta_madeira(), _marley.global_position, -10.0)
	if _jog != null:
		_jog.emitir_ruido(_marley.global_position, "porta")
	_colocar_ponte(clampf(_marley.global_position.z, 2.6, 9.4))
	_ir_etapa(Etapa.ATRAVESSAR)
	_definir_objetivo("Atravessa com calma. Ela aguenta... eu acho.")
	_dizer([["MARLEY: Se isso quebrar no meio, eu juro que— tá. Vai.", 3.4]])


func _colocar_ponte(z: float) -> void:
	var porta: Node3D = _mundo.porta
	# Porta deitada atravessando o vão, com colisão do tamanho dela.
	porta.global_transform = Transform3D(
		Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)),
		Vector3(12.7, 0.02, z))  # folha (2,6m) cobre o vão de 13 a 15 com apoio dos dois lados
	var corpo := StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.05, 2.6, 0.09)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, 1.3, 0)
	corpo.add_child(cs)
	porta.add_child(corpo)


func _iniciar_resgate() -> void:
	_ir_etapa(Etapa.RESGATE)
	_marley.look_at(Vector3(_mundo.pos_marta.x, _marley.global_position.y, _mundo.pos_marta.z), Vector3.UP)
	_marley.rotate_y(PI)  # frente do personagem é +Z
	# Falas transcritas da Cena 4 (lacuna marcada no capitulo1.gd:
	# diálogo completo está no chat de 2026-12-16, não inventado aqui).
	_cap_evento("localizou_vizinha")
	_cap_evento("destrocos_retirados")
	_tocar_dialogo_cap("cena4_resgate", true)
	_tocar_dialogo_cap("cena4_pos_resgate")
	_rota_agendar(6.0, func() -> void: _cap_evento("estrutura_rangeu"))
	# Escombros saem do caminho durante a conversa.
	var tween: Tween = create_tween()
	tween.tween_interval(9.0)
	tween.tween_property(_mundo.escombros_marta, "position:y", -1.4, 1.6)
	tween.tween_callback(func() -> void: _mundo.escombros_marta.visible = false)


# ---------------------------------------------------------------- pausa
func _montar_pausa() -> void:
	var camada := CanvasLayer.new()
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	_pausa = PanelContainer.new()
	_pausa.set_anchors_preset(Control.PRESET_CENTER)
	# Tamanho da Frente AC (acessibilidade na pausa): 480x648.
	_pausa.position = Vector2(-240, -324)
	_pausa.custom_minimum_size = Vector2(480, 648)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(28.0)
	_pausa.add_theme_stylebox_override("panel", fundo)
	_pausa.visible = false
	camada.add_child(_pausa)
	# Lista rolável (mesmo desenho das Opções da Frente AL): com
	# acessibilidade + sobrevivência o conteúdo passa de 648 e rola
	# dentro do painel, sem estourar a tela nem encolher toque.
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(424, 592)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pausa.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista)
	var titulo := Label.new()
	titulo.text = "Pausa"
	titulo.add_theme_font_size_override("font_size", 36)
	lista.add_child(titulo)
	var continuar := Button.new()
	continuar.text = "Continuar"
	continuar.custom_minimum_size = Vector2(400, 64)
	continuar.add_theme_font_size_override("font_size", 28)
	continuar.pressed.connect(_alternar_pausa)
	lista.add_child(continuar)
	var salvar := Button.new()
	salvar.text = "Salvar checkpoint"
	salvar.custom_minimum_size = Vector2(400, 64)
	salvar.add_theme_font_size_override("font_size", 28)
	salvar.pressed.connect(func() -> void: _salvar_checkpoint(true))
	lista.add_child(salvar)
	# Resultado do salvar (salvo/recusado e por quê): sem isto, tocar
	# no prólogo parecia botão quebrado. Nasce vazio, sem ocupar a
	# leitura dos botões; autowrap pra caber no painel estreito.
	_pausa_aviso = Label.new()
	_pausa_aviso.name = "AvisoSalvar"
	_pausa_aviso.text = ""
	_pausa_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pausa_aviso.custom_minimum_size = Vector2(400, 0)
	_pausa_aviso.add_theme_font_size_override("font_size", 23)
	_pausa_aviso.add_theme_color_override("font_color",
		Color(0.9, 0.88, 0.82))
	lista.add_child(_pausa_aviso)
	# Acessibilidade (Frente AC + bônus BT/BU): dificuldade com
	# runtime ligado em _ligar_sistemas — a nota diz "Vale já e fica
	# salvo." — e legenda/vibração também na pausa (segundo arg true):
	# a lista já é rolável, então o custo é só altura de rolagem.
	lista.add_child(_hud.criar_painel_acessibilidade(true, true, true))
	# Sobrevivência (Frente BT/BU): painel legível da HUD no lugar da
	# grade própria — barras do corpo + cartões com motivo. A HUD só
	# apresenta; toque volta por sinal pra _ao_botao_sobrevivencia.
	lista.add_child(_hud.criar_painel_sobrevivencia())
	if not _hud.sobrevivencia_pressionado.is_connected(
			_ao_botao_sobrevivencia):
		_hud.sobrevivencia_pressionado.connect(_ao_botao_sobrevivencia)
	_atualizar_pausa_sobrevivencia()
	var reiniciar := Button.new()
	reiniciar.text = "Reiniciar do zero"
	reiniciar.custom_minimum_size = Vector2(400, 64)
	reiniciar.add_theme_font_size_override("font_size", 28)
	reiniciar.pressed.connect(func() -> void:
		Salvamento.apagar(CAMINHO_SAVE)
		get_tree().paused = false
		get_tree().reload_current_scene())
	lista.add_child(reiniciar)
	var menu := Button.new()
	menu.text = "Voltar ao menu"
	menu.custom_minimum_size = Vector2(400, 64)
	menu.add_theme_font_size_override("font_size", 28)
	menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	lista.add_child(menu)


## Sobrevivência na pausa (Frentes AF+AN, painel BT ligado na BU):
## usos graduais (kit/comida/água/bandagem agem ao longo do tempo) e
## crafting (pano+álcool, kit_incompleto+álcool) nos cartões da HUD.
## O jogo pausa, então usar/fabricar é decisão calma; o efeito gradual
## corre no gameplay, vulnerável, como a AF desenhou. Atualiza só por
## evento (abrir a pausa, usar, fabricar) — nunca por frame; repetido
## idêntico é no-op dentro da HUD.
func _atualizar_pausa_sobrevivencia() -> void:
	if _hud == null:
		return
	if _jog == null:
		# Prólogo: sem sistemas ainda — motivo escrito no cartão, não
		# só depois do toque (BT). Barras omitidas: corpo desconhecido
		# mostra "—", não um 100 inventado.
		var itens_prologo: Dictionary = {}
		for id: String in ["kit_medico", "bandagem", "comida", "agua",
				"fabricar_bandagem", "fabricar_kit"]:
			itens_prologo[id] = {"quantidade": 0, "disponivel": false,
				"motivo": "Disponível depois do prólogo."}
		_hud.atualizar_painel_sobrevivencia({"itens": itens_prologo,
			"aviso": _pausa_aviso_sobrevivencia})
		return
	var itens: Dictionary = {}
	for id: String in ["kit_medico", "bandagem", "comida", "agua"]:
		var qtd: int = _jog.inventario.quantidade(id)
		var disponivel: bool = qtd > 0
		var motivo_uso: String = "" if disponivel else "Nada na mochila."
		# Bandagem em corpo inteiro e sem sangrar é recusada pelo
		# sistema (anti-desperdício): o cartão já diz isso, em vez de
		# deixar tocar pra descobrir.
		if id == "bandagem" and disponivel \
				and not _jog.saude.sangrando() \
				and _jog.saude.hp() >= _jog.saude.hp_max:
			disponivel = false
			motivo_uso = "Sem ferimento pra tratar."
		itens[id] = {"quantidade": qtd, "disponivel": disponivel,
			"motivo": motivo_uso}
	# Crafting: disponivel/motivo da receita real (falta exata, ex.
	# "Falta pano ×1 e álcool ×1.") via receitas() + motivo_falta().
	var receitas_por_id: Dictionary = {}
	for receita: Dictionary in _jog.inventario.receitas():
		receitas_por_id[String(receita.get("id", ""))] = receita
	for par: Array in [["fabricar_bandagem", "bandagem"],
			["fabricar_kit", "kit_medico"]]:
		var receita: Dictionary = receitas_por_id.get(par[1], {})
		var pode: bool = bool(receita.get("pode_fabricar", false))
		var motivo: String = ""
		if not pode:
			motivo = _hud.motivo_falta(receita.get("falta", {}))
			if motivo == "":
				motivo = "Faltam ingredientes."
		itens[par[0]] = {"quantidade": _jog.inventario.quantidade(par[1]),
			"disponivel": pode, "motivo": motivo}
	_hud.atualizar_painel_sobrevivencia({
		"saude": _jog.saude.fracao() * 100.0,
		"fome": _jog.fome(), "sede": _jog.sede(),
		"contaminacao": _jog.radiacao.nivel(),
		"itens": itens, "aviso": _pausa_aviso_sobrevivencia})


func _ao_botao_sobrevivencia(id: String) -> void:
	if _jog == null:
		_pausa_aviso_sobrevivencia = "Disponível depois do prólogo."
		_atualizar_pausa_sobrevivencia()
		return
	var r: Dictionary = {}
	var texto_ok: String = ""
	match id:
		"kit_medico":
			r = _jog.usar_kit_medico_gradual()
			texto_ok = "Kit aplicado — cura e limpa ao longo de 12s."
		"comida":
			r = _jog.comer_gradual()
			texto_ok = "Comendo — o efeito vem aos poucos (45s)."
		"agua":
			r = _jog.beber_agua_gradual()
			texto_ok = "Bebendo água — hidrata aos poucos (20s)."
		"bandagem":
			r = _jog.usar_bandagem()
			texto_ok = "Bandagem aplicada — estanca e cura aos poucos."
		"fabricar_bandagem":
			r = _jog.fabricar("bandagem")
			texto_ok = "Pano + álcool viraram 2 bandagens."
		"fabricar_kit":
			r = _jog.fabricar("kit_medico")
			texto_ok = "Kit completado com o álcool."
	if bool(r.get("aceito", false)):
		_pausa_aviso_sobrevivencia = texto_ok
		# Espelho narrativo do capítulo (escolha moral) acompanha:
		# usar kit/comida/água debita, fabricar kit credita.
		if _capitulo1 != null:
			if id in ["kit_medico", "comida", "agua"] and int(
					_capitulo1.inventario().get(id, 0)) > 0:
				_capitulo1.adicionar_item(id, -1)
			elif id == "fabricar_kit":
				_capitulo1.adicionar_item("kit_medico", 1)
		if id.begins_with("fabricar"):
			_tocar_extra(Audio.interagir_pegar(), -16.0)
	else:
		# Falta exata quando o sistema a devolve; senão o motivo dele.
		var motivo: String = _hud.motivo_falta(r.get("falta", {}))
		if motivo == "":
			motivo = String(r.get("motivo", "não deu")).capitalize() + "."
		_pausa_aviso_sobrevivencia = motivo
	_atualizar_pausa_sobrevivencia()


func _alternar_pausa() -> void:
	var pausar: bool = not get_tree().paused
	get_tree().paused = pausar
	_pausa.visible = pausar
	# Pausa é tela parada: teto de 30 FPS economiza bateria/calor
	# no iPhone; ao fechar volta ao teto normal (50b).
	if Config.has_method("definir_economia_tela"):
		Config.definir_economia_tela(pausar)
	if pausar and _pausa_aviso != null:
		_pausa_aviso.text = ""  # resultado velho não finge ser novo
	if pausar:
		# Barras/cartões com o estado de agora; aviso de uso anterior
		# não finge ser novo (fome/sede agora têm barra própria).
		_pausa_aviso_sobrevivencia = ""
		_atualizar_pausa_sobrevivencia()


# ---------------------------------------------------------------- loop
func _process(delta: float) -> void:
	# Relógio de cena (prólogo + falas) com teto por frame: um hitch
	# (rebuild de LOD num corte, síntese de som) não pode comer o
	# tempo de exibição da fala que acabou de entrar nem esticar o
	# respiro anterior — a legenda fica o tempo do roteiro na tela.
	# 0,05s = piso de 20fps; acima disso o delta passa intacto.
	var delta_cena: float = minf(delta, 0.05 * Engine.time_scale)
	if _etapa == Etapa.PROLOGO and _explorando_casa:
		_processar_exploracao(delta)
	elif _etapa == Etapa.PROLOGO:
		_processar_prologo(delta_cena)
	_fade_atual = move_toward(_fade_atual, _fade_alvo, delta * _fade_vel)
	_hud.definir_fade(_fade_atual)
	if _flash_espera > 0.0:
		_flash_espera -= delta
	else:
		_flash_atual = maxf(0.0, _flash_atual - delta * 1.4)
	_hud.definir_flash(_flash_atual)
	_processar_falas(delta_cena)
	_atualizar_boca(delta)  # envelope da voz no falante (BQ)
	_atualizar_interacao()
	# Porta carregada acompanha a frente do Marley.
	if _carregando_porta:
		var frente: Vector3 = _marley.global_basis.z
		frente.y = 0.0
		frente = frente.normalized()
		_mundo.porta.global_position = _marley.global_position + frente * 0.62 + Vector3(0, -0.12, 0)
		_mundo.porta.rotation = Vector3(-0.12, _marley.rotation.y, 0.0)
	# Ducking do ambiente sob diálogo: fala na tela abaixa a cidade,
	# intervalo respira com ela de volta.
	var dialogo_agora: bool = _fala_ativa or \
			(_etapa == Etapa.PROLOGO and not _em_intervalo_prologo)
	if dialogo_agora != _dialogo_audio:
		_dialogo_audio = dialogo_agora
		if _ambiente_cidade != null:
			_ambiente_cidade.definir_dialogo(dialogo_agora)
	# Ducking também no extra/camada (risada, avião, tensão): ataque
	# rápido sob a fala, volta lenta no intervalo — mesmo desenho do
	# ambiente da cidade, sem pisar na legenda.
	var duck_alvo: float = 0.45 if dialogo_agora else 1.0
	var taxa_duck: float = 5.0 if duck_alvo < _duck_fator else 1.6
	_duck_fator = move_toward(_duck_fator, duck_alvo, taxa_duck * delta)
	var duck_db: float = linear_to_db(maxf(_duck_fator, 0.001))
	if _som_extra.playing:
		# Explosão isenta (BI): mantém os −1 dB mesmo com a legenda
		# na tela; todo o resto segue duckado como sempre.
		_som_extra.volume_db = _extra_db if _extra_sem_duck \
			else _extra_db + duck_db
	elif _extra_sem_duck:
		_extra_sem_duck = false  # estrondo acabou: isenção não vaza
	if _som_camada.playing and _etapa == Etapa.PROLOGO:
		_som_camada.volume_db = _camada_db + duck_db
	# Gatilhos da sequência.
	var pos: Vector3 = _marley.global_position
	# Área do ambiente segue o Marley no pós-bomba (casa/rua/mercado/
	# canal); crossfade só em mudança de área.
	if _etapa != Etapa.PROLOGO:
		var area: String = "rua"
		if pos.x > -5.5 and pos.x < 5.5 and pos.z < -6.0 and pos.z > -16.0:
			area = "casa"
		elif pos.x > 50.0 and pos.z > 12.0:
			area = "canal"  # avenida/praça do farol: vento e mar
		elif pos.x > 28.0:
			area = "mercado"
		elif pos.z > 16.0 or pos.z < -18.0:
			area = "canal"
		_audio_era_area(false, area, 0.55 if area == "casa" else 1.0)
		_atualizar_sistemas(delta, area)
	if _etapa == Etapa.RADIO and not _em_cutscene and _mundo.radio != null and _distancia_de(_mundo.radio.global_position) < 1.9:
		_iniciar_radio()
	if _etapa == Etapa.ATRAVESSAR and pos.x > 16.2:
		_ir_etapa(Etapa.VOZ)
		_definir_objetivo("Tem alguém chamando entre os escombros. Segue a voz.")
		_cap_evento("chegou_ao_bloqueio")
		_cap_evento("ouviu_toc_toc")
		_tocar_dialogo_cap("cena4_voz")
	if _etapa == Etapa.MERCADO and not _contaminado_ativo and pos.x > 27.0:
		_ativar_contaminados()
	_processar_rota(delta, pos)
	# Caiu na vala: objetivo ajuda sem punir (rampa de entulho no canto sul).
	if pos.y < -1.2 and _etapa in [Etapa.PORTA, Etapa.ATRAVESSAR]:
		_definir_objetivo("Sobe pela rampa de entulho no canto da vala.")


## Loop dos sistemas + IA + luz no pós-bomba. Saúde/inventário pelo
## fachada; radiação pelo capítulo (que delega pra radiacao.gd e
## mantém o nível do capítulo em sincronia — sem contar em dobro).
## Área comercial irradia (0,6/s do roteiro); fora dela, ar limpo.
func _atualizar_sistemas(delta: float, area: String) -> void:
	if _jog == null:
		return
	# Arma na mão sobrevive a rebuild de LOD/era do corpo: confere
	# 1x/s (barato) e recria o anexo se a raiz antiga foi liberada.
	_arma_mao_t -= delta
	if _arma_mao_t <= 0.0:
		_arma_mao_t = 1.0
		_sincronizar_arma_mao()
	_jog.saude.atualizar(delta)
	_jog.inventario.atualizar(delta)
	if _capitulo1 != null:
		_capitulo1.atualizar_contaminacao(delta,
			area == "mercado", false)
	# Luz de preenchimento do rosto: interior pede mais, rua menos —
	# transição suave (olho adaptando), nunca rosto apagado.
	var alvo_luz: float = 0.30
	match area:
		"casa": alvo_luz = 0.55
		"mercado": alvo_luz = 0.45
		"canal": alvo_luz = 0.22
	_luz_rosto.light_energy = move_toward(_luz_rosto.light_energy,
		alvo_luz, delta * 0.8)
	# Necessidades decaem no loop (só agem se ativadas no ligar).
	_jog.atualizar_necessidades(delta)
	# Multiplicadores sintomas x carga x necessidades -> player
	# (Frentes AF+AN), 5x/s (a transição suave é do player). O
	# ferimento NÃO entra: player.ferido já cobra 0,72 + trava a
	# corrida — dividir fora saude.velocidade/mira evita cobrar duas
	# vezes (decisão AN, docs/controle.md); tremor é só o de sintomas.
	_mult_sistemas_t -= delta
	if _mult_sistemas_t <= 0.0:
		_mult_sistemas_t = 0.2
		var mult: Dictionary = _jog.multiplicadores()
		_marley.definir_multiplicadores_sistemas(
			float(mult["velocidade"]) / _jog.saude.velocidade_mult(),
			float(mult["mira"]) / _jog.saude.mira_mult(),
			_jog.radiacao.tremor())
		# Fome/sede no fundo avisam uma vez (rearma ao repor).
		if _jog.fome() < 25.0 and not _fome_avisada:
			_fome_avisada = true
			_hud.mostrar_aviso(
				"Fome apertando — comer ajuda (pausa).", 3.4, false)
		elif _jog.fome() >= 30.0:
			_fome_avisada = false
		if _jog.sede() < 25.0 and not _sede_avisada:
			_sede_avisada = true
			_hud.mostrar_aviso(
				"Sede apertando — beber água ajuda (pausa).", 3.4, false)
		elif _jog.sede() >= 30.0:
			_sede_avisada = false
	if not _contaminado_ativo:
		return
	if _grupo_alerta != null:
		_grupo_alerta.atualizar(delta)
	# Ambiente que a IA enxerga: luz da área + lanterna no peito.
	var luz_ambiente: float = 0.55
	match area:
		"casa": luz_ambiente = 0.25
		"mercado": luz_ambiente = 0.45
		"canal": luz_ambiente = 0.4
	_luz_ambiente_ia = luz_ambiente
	var iluminado: float = 1.0 if _lanterna_acesa else 0.0
	var perseguindo: bool = false
	for i: int in _contaminados.size():
		var no: CharacterBody3D = _contaminados[i]
		if no.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		no.definir_ambiente(luz_ambiente, iluminado)
		var corpo: Node = _corpos_contaminados[i]
		var vel: Vector3 = no.velocity
		vel.y = 0.0
		corpo.set("velocidade_visual", vel.length())
		# Sentado só enquanto a IA está em repouso sentado (Cena 7).
		if bool(CONTAMINADOS_AREA[i]["sentado"]):
			corpo.set("sentado", no.estado_nome() == "repouso")
		if no.estado_nome() in ["perseguir", "atacar", "buscar"]:
			perseguindo = true
	# Camada de tensão sob perseguição (pós-bomba; no prólogo a camada
	# é do diretor). Entra/sai por volume, sem corte.
	var tensao_alvo: float = -19.0 if perseguindo else -60.0
	if perseguindo and not _som_camada.playing:
		_som_camada.stream = Audio.tensao_baixa()
		_som_camada.volume_db = -60.0
		_som_camada.play()
	_tensao_db = move_toward(_tensao_db, tensao_alvo, delta * 14.0)
	if _som_camada.playing:
		_som_camada.volume_db = _tensao_db \
			+ linear_to_db(maxf(_duck_fator, 0.001))
		if _tensao_db <= -59.0 and not perseguindo:
			_som_camada.stop()


## Contexto de percepção pro contaminado (ver _montar_contaminados):
## mesmo desenho do nó — raycast olho->peito, sondas de obstáculo,
## velocidade/agachado do Marley — com o exclude do raio correto.
func _contexto_contaminado(no: CharacterBody3D) -> Dictionary:
	var ctx: Dictionary = {"alvo_presente": true,
		"pos_alvo": _marley.global_position,
		"luz_ambiente": _luz_ambiente_ia,
		"alvo_iluminado": 1.0 if _lanterna_acesa else 0.0,
		"cobertura": 0.0, "obstaculos": []}
	var vel: Vector3 = _marley.velocity
	vel.y = 0.0
	ctx["alvo_velocidade"] = vel.length()
	# Predição e lanterna-no-rosto precisas (Frente AE): velocidade
	# vetorial observada, frente real do Marley (de costas a lanterna
	# não ofusca) e esconderijos da área comercial pra busca.
	ctx["vel_alvo"] = vel
	ctx["frente_alvo"] = _marley.global_transform.basis.z
	ctx["esconderijos"] = ESCONDERIJOS_COMERCIAL
	ctx["alvo_agachado"] = bool(_marley.get("agachado_forcado")) \
		or bool(_corpo_marley.get("agachado"))
	var espaco: PhysicsDirectSpaceState3D = \
		no.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		no.global_position + Vector3.UP * 1.55,
		_marley.global_position + Vector3.UP * 1.1)
	query.exclude = [no.get_rid(), _marley.get_rid()]
	ctx["linha_visao_livre"] = espaco.intersect_ray(query).is_empty()
	var obstaculos: Array = []
	var frente: Vector3 = no.ia.frente()
	var origem: Vector3 = no.global_position + Vector3.UP * 0.9
	for angulo_graus: float in [0.0, -35.0, 35.0]:
		var dir: Vector3 = frente.rotated(Vector3.UP,
			deg_to_rad(angulo_graus))
		var sonda := PhysicsRayQueryParameters3D.create(
			origem, origem + dir * 2.2)
		sonda.exclude = [no.get_rid(), _marley.get_rid()]
		var r: Dictionary = espaco.intersect_ray(sonda)
		if not r.is_empty():
			obstaculos.append({"pos": r["position"], "raio": 0.55})
	ctx["obstaculos"] = obstaculos
	return ctx


# ------------------------------------------------- rota do Farol (Frente I)
## capitulo1.gd manda: aqui só alimentamos eventos físicos, tocamos as
## falas transcritas do roteiro (lacunas marcadas NÃO são preenchidas)
## e executamos efeitos (objetivo, lanterna, checkpoint, Kaick, tela).

func _cap_evento(evento: String, dados: Dictionary = {}) -> Dictionary:
	if _capitulo1 == null:
		return {}
	var r: Dictionary = _capitulo1.registrar_evento(evento, dados)
	if not bool(r.get("aceito", false)):
		return r
	for efeito: String in r.get("efeitos", []):
		if efeito == "lanterna_peito:acender":
			_definir_lanterna(true)
		elif efeito.begins_with("checkpoint:"):
			_salvar_checkpoint()
		elif efeito.begins_with("objetivo:"):
			# Só quando a etapa MUDA o objetivo (placa: CHEGAR AO
			# FAROL). Antes todo evento reaplicava o objetivo geral
			# e apagava a orientação específica da etapa (ex.: o
			# primeiro contaminado levantar trocava o objetivo do
			# confronto por "CHEGAR AO FAROL" no meio da briga).
			_definir_objetivo(efeito.trim_prefix("objetivo:"))
	return r


## Toca um diálogo do capitulo1.gd pela fila existente (intervalos
## entre falas vigentes). Rubrica/som viram legenda entre colchetes;
## objetivo/tela são tratados fora. Resumo de lacuna nunca vira fala.
##
## Ritmo (Frente BX, medido): a fórmula antiga (2,4 + len*0,055,
## piso 2,6s) segurava cada linha curta/rubrica ~2x o padrão do
## prólogo — cena4_voz levava 28,0s pra uma travessia de ~10-14s e
## a fila empilhava legenda velha dentro do resgate travado. Agora
## fala segue a leitura proporcional do prólogo com respiro de
## atuação, e rubrica/som (direção de cena, não fala) passa rápido:
## cena4_voz 15,1s, placa 21,2->10,5s, encontro 31,4->17,9s.
## Nenhuma fala cortada/inventada; intervalos reais intactos.
func _linhas_dialogo_cap(dialogo_id: String) -> Array:
	var linhas: Array = []
	for fala: Array in Capitulo1.falas(dialogo_id):
		var falante: String = String(fala[0])
		var texto: String = String(fala[1])
		var tipo: String = String(fala[2])
		if tipo in ["objetivo", "tela"]:
			continue
		var linha: String = (falante + ": " + texto) if falante != "" \
			else ("[" + texto + "]")
		var duracao: float = clampf(0.8 + texto.length() / 18.0,
			1.3, 3.8) if tipo == "fala" else clampf(
			0.9 + texto.length() / 50.0, 1.1, 2.2)
		linhas.append([linha, duracao])
	return linhas


## Tempo total que um diálogo do capítulo ocupa na fila (exibição +
## intervalo entre falas, mesma conta de _processar_falas). Timers
## de encenação (abraço, tiros, tela) agendam por este tempo em vez
## de número fixo: se as falas completas das lacunas entrarem, o
## respiro acompanha sem atropelar a última fala.
func _tempo_dialogo_cap(dialogo_id: String) -> float:
	var linhas: Array = _linhas_dialogo_cap(dialogo_id)
	var total: float = 0.0
	for i: int in linhas.size():
		var texto: String = String(linhas[i][0])
		var proxima: String = String(linhas[i + 1][0]) \
			if i + 1 < linhas.size() else ""
		total += _exibicao_fala(texto, float(linhas[i][1])) \
			+ Prologo.intervalo_entre(texto, proxima)
	return total


## Exibição de uma linha da fila: tempo dado, nunca menos que a
## leitura proporcional — exceto rubrica pura entre colchetes
## (direção de cena do roteiro): ela vale o tempo dado, sem o piso
## de legenda que a segurava até 2,8s. "[rádio] AMARIC: ..." tem
## falante e mantém o piso.
func _exibicao_fala(texto: String, duracao: float) -> float:
	if texto.begins_with("["):
		var fecha: int = texto.find("] ")
		if fecha < 0 or not (":" in texto.substr(fecha + 2)):
			return duracao
	return maxf(duracao, Prologo.duracao_legenda(texto))


func _tocar_dialogo_cap(dialogo_id: String, cutscene: bool = false) -> void:
	var linhas: Array = _linhas_dialogo_cap(dialogo_id)
	if not linhas.is_empty():
		_dizer(linhas, cutscene)


func _rota_agendar(segundos: float, acao: Callable) -> void:
	_rota_timers.append([segundos, acao])


func _montar_rota_farol() -> void:
	# Kaick ator (escondido até a Cena 8, na praça do Farol).
	_kaick = PersonagemScript.new()
	_kaick.name = "Kaick"
	_kaick.position = Vector3(65.5, 0.0, 36.5)
	_kaick.rotation.y = -2.2
	add_child(_kaick)
	_kaick.montar(_opcoes_kaick())
	_kaick.visible = false
	# Carro de cobertura pros tiros (Cena 8), na entrada da praça.
	var cobertura: Node3D = C.modelo_carro(Color(0.42, 0.44, 0.46),
		false, 0.45, 881, true)
	cobertura.name = "CarroCoberturaFarol"
	cobertura.position = Vector3(59.9, 0.0, 36.6)
	cobertura.rotation_degrees = Vector3(0, 45, 0)
	add_child(cobertura)
	# Suprimentos da Cena 9 ao redor da praça/base do farol.
	var defs: Array = [
		["comida", Vector3(60.5, 0.35, 38.3), "Pegar comida", Color(0.55, 0.4, 0.22)],
		["kit_medico", Vector3(65.2, 0.35, 35.6), "Pegar kit médico", Color(0.75, 0.75, 0.72)],
		["agua", Vector3(57.2, 0.35, 38.6), "Pegar água", Color(0.3, 0.45, 0.55)],
		["municao", Vector3(63.2, 0.3, 35.9), "Pegar munição", Color(0.35, 0.32, 0.2)],
		["foto", Vector3(63.8, 0.12, 38.4), "Olhar a foto caída", Color(0.85, 0.82, 0.75)],
	]
	for def: Array in defs:
		var caixa: Node3D = C.caixa(self, "Suprimento_" + String(def[0]),
			def[1], Vector3(0.7, 0.7, 0.7) if String(def[0]) != "foto"
			else Vector3(0.4, 0.06, 0.3), def[3], true)
		_suprimentos[String(def[0])] = {"no": caixa, "item": String(def[0]),
			"texto": String(def[2]), "pego": false}
	# Estrutura pesada fechando a saída leste da praça (Puzzle 7).
	_estrutura_saida = C.caixa(self, "EstruturaSaidaFarol",
		Vector3(66.8, 1.05, 33.0), Vector3(0.7, 2.1, 3.4),
		Color(0.44, 0.42, 0.4), true, Vector3(0, 0, 4), 0.95, 0.0, 0.0,
		0.0, "concreto")
	# Concreto que cai atrás na passagem estreita (sem volta físico).
	_concreto_sem_volta = C.caixa(self, "ConcretoSemVolta",
		Vector3(59.0, 1.15, 32.5), Vector3(1.5, 2.3, 0.9),
		Color(0.46, 0.43, 0.39), true, Vector3(3, 6, -2), 0.95, 0.0,
		0.0, 0.0, "concreto")
	_concreto_sem_volta.visible = false
	_definir_colisao(_concreto_sem_volta, false)
	_montar_escolha_ui()
	_montar_tela_fim()


func _definir_colisao(raiz: Node, ligada: bool) -> void:
	for no: Node in raiz.find_children("*", "CollisionShape3D", true, false):
		(no as CollisionShape3D).disabled = not ligada


func _mostrar_concreto_sem_volta() -> void:
	if _concreto_sem_volta == null:
		return
	_concreto_sem_volta.visible = true
	_definir_colisao(_concreto_sem_volta, true)


func _montar_escolha_ui() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	_escolha_ui = PanelContainer.new()
	_escolha_ui.set_anchors_preset(Control.PRESET_CENTER)
	_escolha_ui.position = Vector2(-260, -150)
	_escolha_ui.custom_minimum_size = Vector2(520, 300)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(28.0)
	_escolha_ui.add_theme_stylebox_override("panel", fundo)
	_escolha_ui.visible = false
	camada.add_child(_escolha_ui)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	_escolha_ui.add_child(lista)
	var opcoes: Dictionary = Capitulo1.ESCOLHA_VIZINHA["opcoes"]
	for opcao: String in ["ajudar", "recusar"]:
		var botao := Button.new()
		botao.text = String(opcoes[opcao]["rotulo"])
		botao.custom_minimum_size = Vector2(440, 72)
		botao.add_theme_font_size_override("font_size", 28)
		botao.pressed.connect(_escolher_vizinha_ui.bind(opcao))
		lista.add_child(botao)


func _mostrar_escolha_vizinha() -> void:
	# Modal de verdade: sem travar o controle dava pra andar até a
	# praça do Farol com a UI aberta, escolher lá e cair em MERCADO
	# longe dos contaminados sem o confronto nunca fechar (QA Q).
	_marley.set("controle_ativo", false)
	if _escolha_ui != null:
		_escolha_ui.visible = true


## Escolha moral (Cena 4): custo/flags no capitulo1, inventário real
## sincronizado, fala transcrita do ramo, segue pra área comercial.
func _escolher_vizinha_ui(opcao: String) -> void:
	if _capitulo1 == null:
		return
	var r: Dictionary = _capitulo1.escolher_vizinha(opcao)
	if not bool(r.get("aceito", false)):
		# Recusada (ex.: toque duplo): UI continua aberta e modal —
		# esconder aqui deixava ESCOLHA sem saída (QA Q).
		_mostrar_escolha_vizinha()
		return
	if _escolha_ui != null:
		_escolha_ui.visible = false
	_marley.set("controle_ativo", true)
	for dialogo_id: String in r.get("dialogos_escolha", []):
		_tocar_dialogo_cap(dialogo_id)
	_ir_etapa(Etapa.MERCADO)
	_definir_objetivo("Segue pela avenida em direção ao farol. Com cuidado.")
	_salvar_checkpoint()


func _montar_tela_fim() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 6
	add_child(camada)
	_tela_fim = PanelContainer.new()
	_tela_fim.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.02, 0.02, 0.03, 0.97)
	_tela_fim.add_theme_stylebox_override("panel", fundo)
	_tela_fim.visible = false
	camada.add_child(_tela_fim)
	var lista := VBoxContainer.new()
	lista.alignment = BoxContainer.ALIGNMENT_CENTER
	lista.add_theme_constant_override("separation", 18)
	_tela_fim.add_child(lista)
	for linha: Array in [["CAPÍTULO 1 CONCLUÍDO", 44], ["O FAROL", 32],
			["CAPÍTULO 2", 36], ["ATALAIA", 36]]:
		var rotulo := Label.new()
		rotulo.text = String(linha[0])
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rotulo.add_theme_font_size_override("font_size", int(linha[1]))
		lista.add_child(rotulo)
	var botao := Button.new()
	botao.text = "Continuar"
	botao.custom_minimum_size = Vector2(320, 68)
	botao.add_theme_font_size_override("font_size", 28)
	botao.pressed.connect(_confirmar_tela_fim)
	lista.add_child(botao)


func _confirmar_tela_fim() -> void:
	if _etapa != Etapa.DESPEDIDA:
		return  # toque duplo não reconfirma nem ressalva (QA Q)
	if _tela_fim != null:
		_tela_fim.visible = false
	# Restore antes da câmera subir: fecha o evento pendente antes
	# da tela, senão "tela_confirmada" era rejeitado e o capítulo
	# ficava não-concluído com a etapa já em FIM.
	if _capitulo1 != null and _capitulo1.proximo_evento() == "camera_subiu":
		_cap_evento("camera_subiu")
	_cap_evento("tela_confirmada")  # desbloqueia Capítulo 2 — Atalaia
	_ir_etapa(Etapa.FIM)
	_definir_objetivo("Capítulo 2 — Atalaia. Continua na próxima rodada.")
	_salvar_checkpoint()


func _interagir_rota(id: String) -> void:
	match id:
		"rota_viga":
			if _capitulo1.proximo_evento() == "viga_pegada":
				_cap_evento("viga_pegada")
				_cap_evento("viga_escorregou")  # escorrega na 1ª vez
				_tocar_dialogo_cap("cena3_viga")
				_som_espacial(Audio.interagir_empurrar(),
					Vector3(58.2, 1.2, 17.0), -9.0)
			else:
				_cap_evento("viga_posicionada")
				_definir_objetivo("Passa por baixo da viga.")
		"rota_carro":
			_cap_evento("carro_arrastado")
			_tocar_dialogo_cap("cena3_carro")
			_som_espacial(Audio.interagir_empurrar(),
				Vector3(59.6, 0.8, 20.8), -9.0)
			_definir_objetivo("Sobe no capô e atravessa.")
		"rota_corda":
			_cap_evento("corda_alcancada")
			_tocar_dialogo_cap("cena5_corda")
			_definir_objetivo("Atravessa o canal pela corda.")
		"rota_madeira":
			_cap_evento("madeira_movida")
			_tocar_dialogo_cap("cena5_estreita")
			_som_espacial(Audio.porta_madeira(),
				Vector3(59.0, 1.0, 32.5), -10.0)
			_definir_objetivo("Passa pela fenda. De lado, com calma.")
		"rota_abrigo":
			_cap_evento("abrigado_atras_do_carro")
			_iniciar_encontro_kaick()
		"rota_saida":
			# Guarda anti-repetição: toque duplo/interação velha não
			# repete diálogo, timer nem empurrão da estrutura.
			if _etapa != Etapa.SUPRIMENTOS or _coop_estado != "" \
					or _capitulo1 == null \
					or _capitulo1.proximo_evento() \
						!= "suprimentos_encerrados":
				return
			if not bool(_cap_evento("suprimentos_encerrados").get(
					"aceito", false)):
				return
			_ir_etapa(Etapa.COOPERATIVO)
			_cap_evento("marley_moveu_estrutura")
			_coop_estado = "indo_sustentar"
			_coop_tempo = 0.0
			_tocar_dialogo_cap("cena10_cooperativo")
			_definir_objetivo("O Kaick sustenta. Atravessa.")
			# A estrutura abre quando o Kaick CHEGA e sustenta (ver
			# _atualizar_kaick), com teto de tempo anti-soft-lock —
			# não mais num timer cego com ele longe/atravessando parede.
		"rota_ajudar_kaick":
			if _etapa != Etapa.COOPERATIVO or _capitulo1 == null \
					or _coop_estado == "atravessando":
				return
			# Interação velha (Marley já do outro lado mas o evento
			# de travessia ainda não caiu): fecha na ordem certa.
			if _capitulo1.proximo_evento() == "marley_atravessou":
				_cap_evento("marley_atravessou")
			if _capitulo1.proximo_evento() != "ajudou_kaick_atravessar":
				return
			if not bool(_cap_evento("ajudou_kaick_atravessar").get(
					"aceito", false)):
				return
			_ir_etapa(Etapa.DESPEDIDA)
			_coop_estado = "atravessando"
			# Kaick atravessa de verdade, contornando a estrutura
			# aberta pelo lado do Marley (waypoints + steering),
			# em vez de seguir em linha reta por dentro dela.
			var z_lado: float = 30.0 \
				if _marley.global_position.z <= 33.0 else 36.0
			# Primeiro sai pro lado ainda a oeste, depois cruza
			# com folga da estrutura aberta (diagonal cortava o
			# canto e o steering ficava preso nele).
			# Pelo vão do portão (z=33, entre os muros da saída)
			# antes de contornar a estrutura aberta pelo lado:
			# diagonal direta pro waypoint lateral cruza o muro.
			_kaick_waypoints = [Vector3(66.1, 0, 33.0),
				Vector3(67.9, 0, 33.0), Vector3(67.9, 0, z_lado)]
			if _kaick != null and _kaick.global_position.x > 67.15:
				_kaick_waypoints = []  # já estava do lado de lá
			_tocar_extra(Audio.violino_recomposicao(), -14.0)
			_tocar_dialogo_cap("cena10_despedida")
			_definir_objetivo("")
			# Tela só depois da despedida sair da legenda
			# (Frente BX): o fixo de 9s cobria "Tem que ter,
			# mano." e a rubrica final (fila de 19,0s na fórmula
			# antiga, 10,2s na nova). +0,5s de violino sozinho
			# antes do fade pra tela.
			_rota_agendar(maxf(9.0,
				_tempo_dialogo_cap("cena10_despedida") + 0.5),
				func() -> void:
					if _capitulo1 != null \
							and _capitulo1.proximo_evento() == "camera_subiu":
						_cap_evento("camera_subiu")
					if _tela_fim != null:
						_tela_fim.visible = true)


func _pegar_suprimento(id: String) -> void:
	if not _suprimentos.has(id):
		return
	var sup: Dictionary = _suprimentos[id]
	if bool(sup["pego"]):
		return
	sup["pego"] = true
	(sup["no"] as Node3D).visible = false
	_som_espacial(Audio.interagir_pegar(), _marley.global_position, -14.0)
	if id == "foto":
		_tentar_dialogo_dinamico("foto_caida")
		return
	_suprimentos_pegos += 1
	if _capitulo1 != null:
		_capitulo1.adicionar_item(id, 1)
	if _jog != null:
		# "municao" do roteiro é 9mm no inventário (senão o HUD/reserva
		# da pistola nunca viam o suprimento); recarrega na hora se a
		# pistola está equipada — não há botão de recarregar.
		if id == "municao":
			_jog.inventario.adicionar("municao_9mm",
				Dificuldade.quantidade_recurso(6, _dificuldade_atual()))
			if _jog.inventario.arma_equipada() == "pistola":
				_jog.inventario.recarregar()
		else:
			_jog.inventario.adicionar(id, 1)
	if id == "comida":
		_tentar_dialogo_dinamico("comida_encontrada")
	if _suprimentos_pegos >= 3:
		_definir_objetivo("Já dá pra seguir. Saída a leste da praça.")


func _tentar_dialogo_dinamico(gatilho: String) -> void:
	if _capitulo1 == null or _capitulo1.dialogo_dinamico_usado(gatilho):
		return
	# Fala principal ativa/na fila/no intervalo entre falas (ou
	# cutscene): o opcional ESPERA numa fila própria em vez de
	# atropelar — e em vez de se perder pra sempre, como antes
	# (o gatilho só dispara na coleta, que não se repete).
	if _fala_ativa or not _falas.is_empty() or _em_intervalo_fala \
			or _em_cutscene:
		if gatilho not in _dinamico_pendente:
			_dinamico_pendente.append(gatilho)
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	var r: Dictionary = _capitulo1.dialogo_dinamico_disponivel(
		gatilho, false, agora)
	if bool(r.get("disponivel", false)):
		_capitulo1.registrar_dialogo_dinamico(gatilho, agora)
		_tocar_dialogo_cap(String(r["dialogo"]))
	elif gatilho not in _dinamico_pendente:
		# Cooldown: tenta de novo quando a fila liberar.
		_dinamico_pendente.append(gatilho)


## Drena o diálogo opcional pendente só com a fila principal livre,
## fora do intervalo entre falas e com o Kaick por perto (ele é quem
## fala). Fora da exploração de suprimentos, descarta sem tocar.
func _processar_dinamico_pendente() -> void:
	if _dinamico_pendente.is_empty() or _capitulo1 == null:
		return
	if _etapa not in [Etapa.SUPRIMENTOS, Etapa.FAROL]:
		_dinamico_pendente.clear()
		return
	if _fala_ativa or not _falas.is_empty() or _em_intervalo_fala \
			or _em_cutscene:
		return
	if _kaick != null and _kaick_ativo and _distancia_de(
			_kaick.global_position) > 11.0:
		return  # Kaick longe: a fala espera ele chegar perto
	var gatilho: String = String(_dinamico_pendente[0])
	if _capitulo1.dialogo_dinamico_usado(gatilho):
		_dinamico_pendente.pop_front()
		return
	var agora: float = Time.get_ticks_msec() / 1000.0
	var r: Dictionary = _capitulo1.dialogo_dinamico_disponivel(
		gatilho, false, agora)
	if bool(r.get("disponivel", false)):
		_dinamico_pendente.pop_front()
		_capitulo1.registrar_dialogo_dinamico(gatilho, agora)
		_tocar_dialogo_cap(String(r["dialogo"]))


## Cena 8: reconhecimento por voz, armas abaixadas, abraço (lacuna do
## diálogo completo marcada no capitulo1.gd — só falas transcritas).
func _iniciar_encontro_kaick() -> void:
	# Guarda: abrigo repetido/restore duplicado não empilha timers
	# nem repete o reconhecimento (a fala do KAIQUE toca uma vez).
	if _encontro_passo > 0:
		return
	_encontro_passo = 1
	_kaick.visible = true
	_kaick_ativo = true
	# Retomada coerente (restore no meio do encontro): continua do
	# próximo evento esperado em vez de replayar a cena inteira.
	var prox: String = _capitulo1.proximo_evento() \
		if _capitulo1 != null else "reconhecimento"
	if prox == "suprimentos_encerrados":
		_encontro_passo = 3
		_ir_etapa(Etapa.SUPRIMENTOS)
		_definir_objetivo("Procura suprimentos na praça, com o Kaick.")
		return
	if prox == "dialogo_encontro_fim":
		_rota_agendar(1.5, func() -> void: _fechar_encontro_kaick())
		return
	if prox == "abraco":
		_tocar_dialogo_cap("cena8_abraco", true)
		_rota_agendar(_tempo_dialogo_cap("cena8_abraco") + 0.8,
			func() -> void: _fechar_encontro_kaick())
		return
	# Timers pelo tempo real da fila (Frente BX): o fixo de 16s
	# disparava o abraço com o reconhecimento ainda na tela
	# (31,4s na fórmula antiga; 17,9s na nova) e fechava o
	# encontro 1,5s antes da última fala do abraço sair — o
	# objetivo de suprimentos atropelava o respiro do reencontro.
	_tocar_dialogo_cap("cena8_reconhecimento", true)
	_rota_agendar(_tempo_dialogo_cap("cena8_reconhecimento"),
		func() -> void:
			_cap_evento("reconhecimento")
			_cap_evento("abraco")
			_tocar_dialogo_cap("cena8_abraco", true)
			_rota_agendar(_tempo_dialogo_cap("cena8_abraco") + 0.8,
				func() -> void: _fechar_encontro_kaick()))


func _fechar_encontro_kaick() -> void:
	if _encontro_passo >= 3:
		return
	_encontro_passo = 3
	if _capitulo1 != null \
			and _capitulo1.proximo_evento() == "dialogo_encontro_fim":
		_cap_evento("dialogo_encontro_fim")
	if _etapa == Etapa.FAROL:
		_ir_etapa(Etapa.SUPRIMENTOS)
		_definir_objetivo("Procura suprimentos na praça, com o Kaick.")
		_salvar_checkpoint()


## Loop da rota: placa, contaminados, puzzles por zona, tiros, Kaick.
func _processar_rota(delta: float, pos: Vector3) -> void:
	# Timers da rota (sequências sem travar o controle).
	for i: int in range(_rota_timers.size() - 1, -1, -1):
		_rota_timers[i][0] = float(_rota_timers[i][0]) - delta
		if float(_rota_timers[i][0]) <= 0.0:
			var acao: Callable = _rota_timers[i][1]
			_rota_timers.remove_at(i)
			acao.call()
	if _capitulo1 == null or _etapa == Etapa.PROLOGO:
		return
	# Cena 2: placa caída da Farolândia define o objetivo + lanterna.
	if not _placa_feita and _capitulo1.etapa_id() == "placa_farolandia" \
			and _distancia_de(Vector3(8.6, 0, 0.9)) < 3.8:
		_placa_feita = true
		_cap_evento("placa_examinada")
		_cap_evento("mochila_ajeitada")  # lanterna no peito acende
		_tocar_dialogo_cap("cena2_placa")
		_definir_objetivo("CHEGAR AO FAROL")
		_salvar_checkpoint()
	# Cena 7: primeiro a perseguir levanta; confronto fecha por
	# neutralização/fuga ou escapando pelo limite leste.
	if _etapa == Etapa.MERCADO and _contaminado_ativo:
		if not _primeiro_levantou:
			for no: Node in _contaminados:
				if no.estado_nome() in ["perseguir", "atacar"]:
					_primeiro_levantou = true
					_cap_evento("primeiro_contaminado_levantou")
					_tocar_dialogo_cap("cena7_confronto")
					break
		if not _confronto_fechado:
			var restantes: int = 0
			var neutralizados: int = 0
			for no2: Node in _contaminados:
				if no2.process_mode == Node.PROCESS_MODE_DISABLED:
					neutralizados += 1
				elif no2.visible and no2.estado_nome() in ["perseguir",
						"atacar", "buscar", "investigar", "suspeita"]:
					restantes += 1
			var escapou: bool = pos.x > 48.5
			# Fuga ou neutralização total fecha mesmo se o "primeiro
			# levantou" não foi visto nesta sessão (restore no meio
			# do confronto, faca silenciosa em todos): sem isto o
			# MERCADO nunca virava ROTA. Restantes==0 sozinho NÃO
			# fecha antes do primeiro levantar (é o estado inicial).
			if escapou or neutralizados >= _contaminados.size() \
					or (_primeiro_levantou and restantes == 0):
				if not _primeiro_levantou:
					_primeiro_levantou = true
					_cap_evento("primeiro_contaminado_levantou")
				_confronto_fechado = true
				_cap_evento("confronto_resolvido",
					{"restantes": restantes, "escapou": escapou})
				_tocar_dialogo_cap("cena7_pos")
				_definir_objetivo("Segue pra avenida do farol, a leste.")
		if _confronto_fechado and pos.x > 49.5:
			_cap_evento("seguiu_pro_farol")
			_ir_etapa(Etapa.ROTA)
			_definir_objetivo("CHEGAR AO FAROL")
			_salvar_checkpoint()
	# Puzzles da avenida do farol por zona (ordem do capitulo1 manda).
	if _etapa == Etapa.ROTA:
		match _capitulo1.proximo_evento():
			"atravessou_viga":
				if pos.z > 18.4:
					_cap_evento("atravessou_viga")
					_definir_objetivo("O carro atravessado bloqueia a avenida.")
			"subiu_no_capo":
				if pos.z > 21.4 or (pos.y > 0.7
						and _distancia_de(Vector3(59.6, 0, 20.8)) < 3.0):
					_cap_evento("subiu_no_capo")
			"entrou_pela_janela":
				if pos.z > 22.3:
					_cap_evento("entrou_pela_janela")
			"sala_examinada":
				if pos.z > 23.1:
					_cap_evento("sala_examinada")
					_definir_objetivo("O Canal 4. A corda sobre as tábuas.")
			"subiu_pela_corda":
				if pos.z > 28.8:
					_cap_evento("subiu_pela_corda")
					_definir_objetivo("O alambrado tombado, logo ali.")
			"atravessou_estrutura":
				if pos.z > 30.6:
					_cap_evento("atravessou_estrutura")
			"chegou_plataforma":
				if pos.z > 31.3:
					_cap_evento("chegou_plataforma")
					_definir_objetivo("A fenda no prédio desabado.")
			"atravessou_estreito":
				if pos.z > 34.3:
					_cap_evento("atravessou_estreito")
					_rota_agendar(0.8, func() -> void:
						_cap_evento("concreto_caiu_atras")
						_mostrar_concreto_sem_volta()
						_som_espacial(Audio.interagir_empurrar(),
							Vector3(59.0, 1.0, 32.5), -6.0)
						_tocar_dialogo_cap("cena6_farol")
						# Tiros só depois da vista do Farol respirar
						# (Frente BX): o fixo de 5s atirava com "Tomara
						# que tenha alguém…" ainda na tela e trocava o
						# objetivo no meio da fala. Agora espera a fila
						# da cena6 acabar (o tempo inclui o intervalo
						# final; -0,2s entra no respiro, não na fala).
						_rota_agendar(maxf(5.0,
							_tempo_dialogo_cap("cena6_farol") - 0.2),
							func() -> void:
								_cap_evento("viu_farol")
								_ir_etapa(Etapa.FAROL)
								_iniciar_tiros_farol()))
	# Cooperativo: Marley atravessou a estrutura.
	# Limiar a leste da estrutura original (67,15): o aterro do
	# perímetro (x>=67,4) torna x>67,6 inalcançável andando.
	if _etapa == Etapa.COOPERATIVO and _capitulo1.proximo_evento() \
			== "marley_atravessou" and pos.x > 67.15:
		_cap_evento("marley_atravessou")
		if _coop_estado in ["indo_sustentar", "sustentando"]:
			_coop_estado = "aguardando"
		_definir_objetivo("Ajuda o Kaick a atravessar.")
	_processar_dinamico_pendente()
	_atualizar_kaick(delta, pos)


func _iniciar_tiros_farol() -> void:
	_cap_evento("tiros_ouvidos")
	_tocar_dialogo_cap("cena8_tiros")
	_definir_objetivo("Tiros! Se abriga atrás do carro.")
	for atraso: float in [0.4, 1.1]:
		_rota_agendar(atraso, func() -> void:
			_som_espacial(Audio.tiro_pistola(),
				Vector3(65.5, 1.4, 36.5), -5.0))
	_kaick.visible = false  # escondido até o reconhecimento
	_encontro_passo = 0
	_coop_estado = ""


## Kaick acompanhando (Frente Y): steering com sondas físicas, sem
## navmesh pesado. Decisão (seguir/esperar/explorar/correr/catch-up)
## é do capitulo1.gd; aqui ficam corpo, desvio de obstáculos,
## separação do Marley, velocidade casada com a dele, espera em
## passagem estreita, olhar ao esperar e os estados cooperativos.
## O Kaick não tem corpo físico próprio: cada passo é validado por
## cast de cápsula no espaço físico (mesmos colisores que o Marley
## respeita) — não atravessa parede/carro/escombro/estrutura.

var _kaick_lado_desvio: float = 0.0  # compromisso de lado no leque
var _kaick_rota: Array = []  # waypoints da rota local (grade)
var _kaick_alvo_final: Vector3 = Vector3.ZERO
var _kaick_progresso_t: float = 0.0
var _kaick_melhor_dist_alvo: float = 1.0e9
var _kaick_forma: CapsuleShape3D
var _kaick_forma_menor: CapsuleShape3D
var _kaick_vel_visual: float = 0.0


func _atualizar_kaick(delta: float, pos: Vector3) -> void:
	if not _kaick_ativo or _kaick == null or not _kaick.visible:
		return
	if _etapa not in [Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
			Etapa.DESPEDIDA, Etapa.FAROL]:
		return
	var vel_marley: Vector3 = _marley.velocity
	vel_marley.y = 0.0
	_marley_parado_t = _marley_parado_t + delta \
		if vel_marley.length() < 0.25 else 0.0
	# Subpassos: delta grande (hitch/QA com passo manual de 0,5s)
	# nunca vira um salto que atravessa obstáculo.
	var total: float = clampf(delta, 0.0, 0.5)
	var n: int = maxi(1, int(ceil(total / 0.033)))
	for i: int in n:
		_kaick_passo(total / float(n), pos)


func _kaick_passo(dt: float, pos: Vector3) -> void:
	var kp: Vector3 = _kaick.global_position
	var dist_marley: float = Vector2(kp.x - pos.x, kp.z - pos.z).length()
	_kaick_metricas["dist_min_marley"] = minf(
		float(_kaick_metricas["dist_min_marley"]), dist_marley)
	var vel_marley_v: Vector3 = _marley.velocity
	vel_marley_v.y = 0.0
	var vel_marley: float = vel_marley_v.length()
	var alvo: Vector3 = _kaick_alvo_seguir(pos)
	var vel_max: float = 1.6
	var parar: float = 0.34
	var olhar: Vector3 = pos
	_kaick_olhar_t += dt
	if _kaick_desvio_t > 0.0:
		_kaick_desvio_t -= dt

	match _etapa:
		Etapa.FAROL:
			# Encontro: parado, olhando pro Marley (cutscene manda).
			_kaick_modo = "encontro"
			alvo = kp
			vel_max = 0.0
		Etapa.COOPERATIVO:
			_coop_tempo += dt
			match _coop_estado:
				"indo_sustentar":
					_kaick_modo = "indo_sustentar"
					alvo = KAICK_PONTO_SUSTENTAR
					olhar = Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
					parar = 0.38
					vel_max = 3.65 if kp.distance_to(alvo) > 4.0 else 2.3
					var chegou: bool = Vector2(kp.x - alvo.x,
						kp.z - alvo.z).length() < 0.62
					if (chegou and _coop_tempo >= 0.6) \
							or _coop_tempo >= 2.4:
						# Teto anti-soft-lock: se ele ficou preso
						# longe E fora de vista, entra discreto no
						# ponto; visível, a estrutura abre e ele
						# termina de chegar correndo (sem teleporte).
						if not chegou and not _kaick_visivel_camera() \
								and _kaick_livre(KAICK_PONTO_SUSTENTAR):
							_kaick.global_position = KAICK_PONTO_SUSTENTAR
							_kaick_vel = Vector3.ZERO
							_kaick_metricas["reposicionamentos"] = \
								int(_kaick_metricas["reposicionamentos"]) + 1
						_abrir_estrutura_coop()
				"sustentando":
					_kaick_modo = "sustentando"
					alvo = KAICK_PONTO_SUSTENTAR
					olhar = Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
					parar = 0.3
					vel_max = 1.7
				"aguardando":
					# Marley atravessou (ou saiu da zona): Kaick fica
					# na boca da passagem olhando pra ele até a ajuda.
					_kaick_modo = "aguardando_ajuda"
					alvo = KAICK_PONTO_BOCA
					olhar = pos
					parar = 0.36
					vel_max = 1.8
				_:
					_kaick_modo = "cooperativo"
					vel_max = 2.0
		Etapa.DESPEDIDA:
			if _coop_estado == "atravessando" \
					and not _kaick_waypoints.is_empty():
				_kaick_modo = "atravessando"
				alvo = _kaick_waypoints[0]
				olhar = alvo
				parar = 0.45
				vel_max = 2.5
				if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.55:
					_kaick_waypoints.pop_front()
					if _kaick_waypoints.is_empty():
						_coop_estado = "concluido"
			elif _kaick_preso_t >= 2.5 and dist_marley >= 10.0 \
					and not _kaick_visivel_camera() \
					and _kaick_reposicionar_discreto(pos):
				_kaick_modo = "reposicionado"
				return
			else:
				_kaick_modo = "despedida"
				vel_max = _kaick_vel_casada(vel_marley, kp, alvo, false)
				olhar = pos
		Etapa.SUPRIMENTOS:
			var decisao: Dictionary = _capitulo1.decidir_kaick(
				dist_marley, _marley_parado_t, true,
				_kaick_visivel_camera(), _kaick_preso_t)
			var acao: String = String(decisao.get("acao", "manter"))
			# Passagem estreita da saída: Marley dentro da fenda da
			# estrutura, Kaick espera na boca oeste e retoma depois
			# (não entra junto, não empurra, não trava a passagem).
			var marley_na_fenda: bool = pos.x > 65.9 and pos.x < 68.3 \
				and pos.z > 31.2 and pos.z < 34.8
			if marley_na_fenda and kp.x < 66.4:
				_kaick_modo = "esperando_estreito"
				alvo = Vector3(64.7, 0, 33.0)
				olhar = pos
				parar = 0.4
				vel_max = 1.8
			elif acao == "reposicionar_discreto" \
					and _kaick_reposicionar_discreto(pos):
				_kaick_modo = "reposicionado"
				return
			elif acao in ["seguir", "correr_pra_alcancar",
					"reposicionar_discreto"]:
				_kaick_modo = "correndo" \
					if acao == "correr_pra_alcancar" else "seguindo"
				vel_max = _kaick_vel_casada(vel_marley, kp, alvo,
					acao == "correr_pra_alcancar"
						or acao == "reposicionar_discreto")
				olhar = pos
			elif acao == "explorar_perto":
				var exp: Dictionary = _kaick_alvo_explorar(pos)
				if exp.is_empty():
					_kaick_modo = "esperando"
					olhar = _kaick_objetivo_olhar()
					vel_max = 1.2
				else:
					_kaick_modo = "explorando"
					alvo = exp["alvo"]
					olhar = exp["olhar"]
					parar = 0.5
					vel_max = 1.15
			else:  # esperar / parar_nao_empurrar / manter
				_kaick_modo = "esperando"
				olhar = pos if dist_marley < 4.5 \
					else _kaick_objetivo_olhar()
				vel_max = 1.25
				if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.6:
					alvo = kp  # já no slot: fica e olha em volta
					vel_max = 0.0

	_kaick_alvo_final = alvo
	# Rota local planejada (grade) tem prioridade sobre o alvo de
	# acompanhamento; some quando o Marley volta a andar longe.
	if not _kaick_rota.is_empty() and _kaick_modo in ["seguindo",
			"correndo", "explorando", "despedida"]:
		alvo = _kaick_rota[0]
		parar = 0.42
		vel_max = maxf(vel_max, 2.0)
		if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.5:
			_kaick_rota.pop_front()
	elif _kaick_desvio_t > 0.0 and _kaick_modo in ["seguindo", "correndo",
			"explorando", "atravessando", "despedida"]:
		alvo = _kaick_desvio_alvo
		parar = 0.42
		vel_max = maxf(vel_max, 1.9)
		if Vector2(kp.x - alvo.x, kp.z - alvo.z).length() < 0.5:
			_kaick_desvio_t = 0.0

	_kaick_mover(dt, pos, alvo, vel_max, parar, olhar)


## Velocidade casada com o Marley: a dele + aproximação proporcional
## ao atraso até o slot, com teto de andar/correr do capitulo1.
func _kaick_vel_casada(vel_marley: float, kp: Vector3, alvo: Vector3,
		correndo: bool) -> float:
	var atraso: float = Vector2(kp.x - alvo.x, kp.z - alvo.z).length()
	var teto: float = float(Capitulo1.KAICK["velocidade_correr_max"]) \
		if correndo else float(Capitulo1.KAICK["velocidade_andar_max"])
	if vel_marley < 0.25:
		# Marley parado: aproxima andando (correndo só se longe).
		return teto if correndo else minf(1.6, 0.8 + atraso * 0.35)
	return clampf(vel_marley + atraso * 0.5, 0.9, teto)


## Slot de conversa: atrás e ao lado do Marley (não em cima dele).
## Se o lado atual está bloqueado e o outro está livre, troca.
func _kaick_slot(pos: Vector3) -> Vector3:
	var frente: Vector3 = _marley.velocity
	frente.y = 0.0
	if frente.length() < 0.5:
		frente = _marley.global_basis.z
		frente.y = 0.0
	if frente.length() < 0.01:
		frente = Vector3(0, 0, 1)
	frente = frente.normalized()
	var direita := Vector3(-frente.z, 0, frente.x)
	var slot: Vector3 = pos - frente * 1.95 \
		+ direita * 0.8 * _kaick_lado
	slot.y = _kaick.global_position.y
	if not _kaick_livre(slot):
		var outro: Vector3 = pos - frente * 1.95 \
			- direita * 0.8 * _kaick_lado
		outro.y = slot.y
		if _kaick_livre(outro):
			_kaick_lado = -_kaick_lado
			slot = outro
	return slot


## Alvo de acompanhamento: slot de conversa; se o slot está
## dentro de parede/prédio (Marley encostado), cai pra um ponto
## alcançável do lado onde o Kaick já está — sem ficar empurrando
## a parede tentando entrar no slot impossível.
func _kaick_alvo_seguir(pos: Vector3) -> Vector3:
	var slot: Vector3 = _kaick_slot(pos)
	if _kaick_livre(slot):
		return slot
	var kp: Vector3 = _kaick.global_position
	var dir: Vector3 = kp - pos
	dir.y = 0.0
	if dir.length() > 0.05:
		var candidato: Vector3 = pos + dir.normalized() * 2.3
		candidato.y = kp.y
		if _kaick_livre(candidato):
			return candidato
	# Slot e candidato dentro de geometria (Marley encostado em
	# prédio/parede): ponto livre do anel ao redor dele mais
	# próximo do slot — nunca devolver alvo dentro do obstáculo,
	# senão o Kaick empurra a face sem nunca assentar.
	var melhor: Vector3 = slot
	var melhor_nota: float = 1.0e9
	for raio: float in [2.1, 2.6, 1.7, 3.1]:
		for i: int in 16:
			var dir_anel := Vector3(sin(TAU * float(i) / 16.0), 0.0,
				cos(TAU * float(i) / 16.0))
			var ponto: Vector3 = pos + dir_anel * raio
			ponto.y = kp.y
			if not _kaick_livre(ponto):
				continue
			var nota: float = Vector2(ponto.x - slot.x,
				ponto.z - slot.z).length() + raio * 0.15
			if nota < melhor_nota:
				melhor_nota = nota
				melhor = ponto
	return melhor


func _kaick_alvo_explorar(pos: Vector3) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_dist: float = 9.5
	for id_sup: String in _suprimentos.keys():
		var sup: Dictionary = _suprimentos[id_sup]
		if bool(sup["pego"]):
			continue
		var sp: Vector3 = (sup["no"] as Node3D).global_position
		var d: float = Vector2(sp.x - pos.x, sp.z - pos.z).length()
		if d < melhor_dist:
			melhor_dist = d
			var dir: Vector3 = _kaick.global_position - sp
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 \
				else Vector3(-1, 0, 0)
			var alvo: Vector3 = sp + dir * 1.3
			alvo.y = _kaick.global_position.y
			# Suprimento encostado em parede/aterro: alvo recua
			# até um ponto livre (não fica empurrando a parede).
			var recuo: float = 1.3
			while not _kaick_livre(alvo) and recuo < 3.1:
				recuo += 0.45
				alvo = sp + dir * recuo
				alvo.y = _kaick.global_position.y
			melhor = {"alvo": alvo, "olhar": sp}
	return melhor


func _kaick_objetivo_olhar() -> Vector3:
	if _suprimentos_pegos >= 3 or _etapa == Etapa.COOPERATIVO:
		return Vector3(ESTRUTURA_X_FECHADA, 0, 33.0)
	return Vector3(63.0, 0, 33.0)  # o farol


# ------------------------------------------------- sondas físicas
func _kaick_excluir() -> Array[RID]:
	var ex: Array[RID] = []
	if _marley != null:
		ex.append(_marley.get_rid())
	return ex


func _kaick_forma_capsula() -> CapsuleShape3D:
	if _kaick_forma == null:
		_kaick_forma = CapsuleShape3D.new()
		_kaick_forma.radius = KAICK_RAIO
		_kaick_forma.height = 1.7
	return _kaick_forma


func _kaick_params(pos: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_forma_capsula()
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.01
	return q


## Ponto livre pra cápsula do Kaick (mesmos colisores do Marley).
func _kaick_livre(pos: Vector3) -> bool:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(_kaick_params(pos), 1).is_empty()


## Livre pra cápsula reduzida: contato com a face não conta, só
## estar DENTRO do obstáculo (garantia final do passo).
func _kaick_livre_menor(pos: Vector3) -> bool:
	if _kaick_forma_menor == null:
		_kaick_forma_menor = CapsuleShape3D.new()
		_kaick_forma_menor.radius = 0.30
		_kaick_forma_menor.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_forma_menor
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.0
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(q, 1).is_empty()


var _kaick_formas_raio: Dictionary = {}


func _kaick_livre_raio(pos: Vector3, raio: float) -> bool:
	if not _kaick_formas_raio.has(raio):
		var forma := CapsuleShape3D.new()
		forma.radius = raio
		forma.height = 1.7
		_kaick_formas_raio[raio] = forma
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _kaick_formas_raio[raio]
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	q.exclude = _kaick_excluir()
	q.margin = 0.0
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	return espaco.intersect_shape(q, 1).is_empty()


## 0 = livre; 1..4 = contato cada vez mais fundo no obstáculo.
func _kaick_classe_penetracao(pos: Vector3) -> int:
	var classe: int = 0
	for raio: float in [0.30, 0.26, 0.22, 0.18]:
		if not _kaick_livre_raio(pos, raio):
			classe += 1
		else:
			break
	return classe


## Fração segura do passo (cast de cápsula): 1 = livre inteiro.
func _kaick_fracao_passo(de: Vector3, passo: Vector3) -> float:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q: PhysicsShapeQueryParameters3D = _kaick_params(de)
	q.motion = passo
	var r: PackedFloat32Array = espaco.cast_motion(q)
	return r[0] if r.size() > 0 else 0.0


## Distância livre numa direção (raycast em duas alturas: caixa
## baixa e carro/parede). Limitada a "alcance".
func _kaick_alcance_livre(origem: Vector3, dir: Vector3,
		alcance: float) -> float:
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var livre: float = alcance
	for altura: float in [0.55, 1.15]:
		var de: Vector3 = origem + Vector3(0, altura, 0)
		var q := PhysicsRayQueryParameters3D.create(
			de, de + dir * alcance, 1, _kaick_excluir())
		var r: Dictionary = espaco.intersect_ray(q)
		if not r.is_empty():
			livre = minf(livre, de.distance_to(r["position"]))
	return livre


## Visibilidade real: dentro do frustum da câmera E sem parede/
## carro/estrutura entre a câmera e o Kaick. Sem câmera (headless
## de bancada), distância grande conta como fora de vista.
func _kaick_visivel_camera() -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var kp: Vector3 = _kaick.global_position + Vector3(0, 1.2, 0)
	if cam == null:
		return kp.distance_to(_marley.global_position) < 14.0
	if not cam.is_position_in_frustum(kp):
		return false
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		cam.global_position, kp, 1, _kaick_excluir())
	var r: Dictionary = espaco.intersect_ray(q)
	if r.is_empty():
		return true
	# Batida colada no Kaick (encostado em parede) ainda é visível.
	return (r["position"] as Vector3).distance_to(kp) < 0.7


## Catch-up discreto: só chamado fora de vista; destino atrás da
## câmera (fora do frustum) e validado livre — nunca pop visível,
## nunca dentro de parede. Sem destino válido, não teleporta.
func _kaick_reposicionar_discreto(pos: Vector3) -> bool:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var atras := Vector3(0, 0, 1)
	if cam != null:
		atras = pos - cam.global_position
		atras.y = 0.0
		# Da câmera pro Marley é a direção do olhar; atrás da
		# câmera (fora de vista) é o oposto a partir do Marley.
		atras = -atras.normalized() if atras.length() > 0.05 \
			else Vector3(0, 0, 1)
	for raio: float in [4.6, 5.4, 3.8]:
		for graus: float in [0.0, -35.0, 35.0, -70.0, 70.0, -110.0, 110.0]:
			var dir: Vector3 = atras.rotated(Vector3.UP, deg_to_rad(graus))
			var destino: Vector3 = pos + dir * raio
			destino.y = _kaick.global_position.y
			if cam != null and cam.is_position_in_frustum(
					destino + Vector3(0, 1.2, 0)):
				continue
			if not _kaick_livre(destino):
				continue
			_kaick.global_position = destino
			_kaick_vel = Vector3.ZERO
			_kaick_preso_t = 0.0
			_kaick_desvio_t = 0.0
			_kaick_metricas["reposicionamentos"] = \
				int(_kaick_metricas["reposicionamentos"]) + 1
			return true
	return false


# ------------------------------------------------- movimento/steering
func _kaick_mover(dt: float, pos: Vector3, alvo: Vector3,
		vel_max: float, parar: float, olhar: Vector3) -> void:
	var kp: Vector3 = _kaick.global_position
	var para_alvo: Vector3 = alvo - kp
	para_alvo.y = 0.0
	var dist_alvo: float = para_alvo.length()
	var dist_marley: float = Vector2(kp.x - pos.x, kp.z - pos.z).length()
	# Separação: nunca cola/atravessa o Marley. Nos pontos
	# roteirizados do cooperativo ele passa mais perto (fenda).
	# Modos roteirizados do cooperativo: Marley fica perto por
	# desenho (boca/ponto) — separação empurraria o Kaick pra
	# fora do ponto. Atravessando mantém folga reduzida.
	var separacao: float = 0.0 if _kaick_modo in ["sustentando",
		"aguardando_ajuda", "indo_sustentar"] else \
		(0.8 if _kaick_modo == "atravessando" else KAICK_SEPARACAO)
	var desejada := Vector3.ZERO
	if vel_max > 0.0 and dist_alvo > parar:
		var dir_alvo: Vector3 = para_alvo / dist_alvo
		# Chegada suave: desacelera perto do alvo, sem orbitar.
		var velocidade: float = minf(vel_max,
			maxf(0.55, dist_alvo * 1.5))
		var dir: Vector3 = _kaick_dir_desvio(kp, dir_alvo, velocidade)
		desejada = dir * velocidade
	if dist_marley < separacao + 0.45 and dist_marley > 0.01:
		var afastar: Vector3 = (kp - pos)
		afastar.y = 0.0
		afastar = afastar.normalized()
		var forca: float = (separacao + 0.45 - dist_marley) * 3.2
		desejada += afastar * forca
		if dist_marley < separacao:
			# Dentro do raio: sair é prioridade sobre seguir.
			desejada = afastar * maxf(desejada.length(), 1.5)
	# Em contato com obstáculo: empurrão pra fora ao longo da
	# normal, pra deslizar pela face (inclusive inclinada) sem
	# aprofundar nem congelar encostado nela.
	if desejada.length() > 0.1 and _kaick_classe_penetracao(kp) >= 1:
		var espaco_contato: PhysicsDirectSpaceState3D = \
			get_world_3d().direct_space_state
		var info_contato: Dictionary = espaco_contato.get_rest_info(
			_kaick_params(kp))
		if not info_contato.is_empty():
			var normal_contato: Vector3 = info_contato["normal"]
			normal_contato.y = 0.0
			if normal_contato.length() > 0.01:
				desejada += normal_contato.normalized() * 1.15
	# Inércia: acelera/freia com teto (peso, sem corte seco).
	var accel: float = 10.0 if _kaick_vel.dot(desejada) < 0.0 else 7.0
	_kaick_vel = _kaick_vel.move_toward(desejada, accel * dt)
	_kaick_vel.y = 0.0
	var passo: Vector3 = _kaick_vel * dt
	var deslocado := Vector3.ZERO
	if passo.length() > 0.0005:
		var fracao: float = _kaick_fracao_passo(kp, passo)
		var seguro: Vector3 = passo * clampf(fracao, 0.0, 1.0)
		deslocado = seguro
		if fracao < 0.02 and _kaick_classe_penetracao(kp) <= 2:
			# Cast a partir de contato (ou de dentro, se nasceu/
			# foi empurrado pra dentro) retorna 0 e congelava o
			# deslize e a saída; a validação de classe abaixo
			# continua impedindo aprofundar — só sai/desliza.
			deslocado = passo
			fracao = 1.0
		if fracao < 0.98:
			# Desliza ao longo do obstáculo com o resto do passo.
			var resto: Vector3 = passo * (1.0 - clampf(fracao, 0.0, 1.0))
			var espaco: PhysicsDirectSpaceState3D = \
				get_world_3d().direct_space_state
			var info: Dictionary = espaco.get_rest_info(
				_kaick_params(kp + seguro + resto.normalized() * 0.05))
			if not info.is_empty():
				var normal: Vector3 = info["normal"]
				normal.y = 0.0
				if normal.length() > 0.01:
					normal = normal.normalized()
					var tangente: Vector3 = resto \
						- normal * resto.dot(normal)
					if tangente.length() > 0.002:
						var f2: float = _kaick_fracao_passo(
							kp + seguro, tangente)
						deslocado += tangente * clampf(f2, 0.0, 1.0)
			# Bateu: mata a componente pra dentro (sem acumular).
			if deslocado.length() < passo.length() * 0.35:
				_kaick_vel *= 0.35
		# Garantia final: o passo nunca APROFUNDA dentro de
		# obstáculo (o deslize tangencial em corredor estreito
		# podia empurrar pra dentro), mas deslizar encostado na
		# face continua valendo. Classe = profundidade do contato.
		if deslocado.length() > 0.0005:
			# Classe 1 é só contato com a face (deslizar vale);
			# além disso, nunca aprofunda.
			var limite_classe: int = maxi(
				_kaick_classe_penetracao(kp), 1)
			if _kaick_classe_penetracao(kp + deslocado) > limite_classe:
				var achou: bool = false
				for fracao_recuo: float in [0.6, 0.35, 0.15]:
					if _kaick_classe_penetracao(
							kp + deslocado * fracao_recuo) <= limite_classe:
						deslocado *= fracao_recuo
						achou = true
						break
				if not achou:
					deslocado = Vector3.ZERO
					_kaick_vel *= 0.3
		_kaick.global_position = kp + deslocado
	# Chão: acompanha o piso/degrau baixo sem flutuar nem afundar.
	_kaick_ajustar_chao(dt)
	# Progresso/preso: querendo andar e não saindo do lugar.
	var vel_real: float = deslocado.length() / maxf(dt, 0.001)
	var quer_andar: bool = vel_max > 0.0 and dist_alvo > parar + 0.25
	if quer_andar and vel_real < 0.18:
		_kaick_preso_t += dt
		_kaick_metricas["preso_max_s"] = maxf(
			float(_kaick_metricas["preso_max_s"]), _kaick_preso_t)
		if _kaick_preso_t > 0.4 and _kaick_desvio_t <= 0.0 \
				and (_kaick_rota.is_empty() or _kaick_preso_t > 1.2) \
				and _kaick_modo in ["seguindo", "correndo",
					"explorando", "atravessando", "despedida",
					"indo_sustentar"]:
			_kaick_rota.clear()
			if not _kaick_planejar_rota(kp, _kaick_alvo_final):
				_kaick_escolher_desvio(kp, para_alvo)
	else:
		_kaick_preso_t = maxf(0.0, _kaick_preso_t - dt * 1.2)
	# Sem progresso até o alvo (oscilando na face do obstáculo,
	# andando mas não chegando): desvio lateral sondado.
	if quer_andar and dist_alvo > parar + 0.5:
		if dist_alvo < _kaick_melhor_dist_alvo - 0.25:
			_kaick_melhor_dist_alvo = dist_alvo
			_kaick_progresso_t = 0.0
		else:
			_kaick_progresso_t += dt
			if _kaick_progresso_t > 1.1 and _kaick_desvio_t <= 0.0 \
					and _kaick_modo in ["seguindo", "correndo",
						"explorando", "atravessando", "despedida",
						"indo_sustentar"]:
				_kaick_rota.clear()
				if not _kaick_planejar_rota(kp, _kaick_alvo_final):
					_kaick_escolher_desvio(kp, para_alvo)
				_kaick_progresso_t = 0.0
				_kaick_melhor_dist_alvo = 1.0e9
	else:
		_kaick_progresso_t = 0.0
		_kaick_melhor_dist_alvo = 1.0e9
	# Orientação: andando olha pra onde vai; parado olha pro
	# Marley/objetivo, com varredura lenta ao esperar.
	var alvo_yaw: float = _kaick.rotation.y
	var taxa_yaw: float = 3.2
	if vel_real > 0.25 and deslocado.length() > 0.001:
		alvo_yaw = atan2(deslocado.x, deslocado.z)
		taxa_yaw = 6.5
	else:
		var dir_olhar: Vector3 = olhar - _kaick.global_position
		dir_olhar.y = 0.0
		if dir_olhar.length() > 0.4:
			if _kaick_modo == "esperando":
				dir_olhar = dir_olhar.rotated(Vector3.UP,
					sin(_kaick_olhar_t * 0.55) * 0.38)
			alvo_yaw = atan2(dir_olhar.x, dir_olhar.z)
	var dyaw: float = wrapf(alvo_yaw - _kaick.rotation.y, -PI, PI)
	_kaick.rotation.y += clampf(dyaw, -taxa_yaw * dt, taxa_yaw * dt)
	_kaick_vel_visual = lerpf(_kaick_vel_visual, vel_real,
		clampf(dt * 10.0, 0.0, 1.0))
	if _kaick_vel_visual < 0.04 and vel_real < 0.04:
		_kaick_vel_visual = 0.0
	_kaick.set("velocidade_visual", _kaick_vel_visual)
	_kaick.set("velocidade_local", Vector2(0.0, _kaick_vel_visual))


## Direção com desvio: leque de candidatos pontuado por progresso
## ao alvo + folga física à frente. É o "contornar carro/escombro"
## sem navmesh; o cast do passo continua sendo a garantia final.
func _kaick_dir_desvio(kp: Vector3, dir_alvo: Vector3,
		velocidade: float) -> Vector3:
	var alcance: float = clampf(velocidade * 0.6 + 0.75, 0.95, 2.6)
	var frente_livre: float = _kaick_alcance_livre(kp, dir_alvo, alcance)
	var peso_progresso: float = 1.7 if frente_livre > 0.85 else 0.85
	var peso_folga: float = 1.15 if frente_livre > 0.85 else 1.7
	var melhor_dir: Vector3 = dir_alvo
	var melhor_nota: float = -1.0e9
	var melhor_graus: float = 0.0
	for graus: float in [0.0, -22.0, 22.0, -45.0, 45.0, -70.0, 70.0,
			-100.0, 100.0, -135.0, 135.0]:
		var dir: Vector3 = dir_alvo.rotated(Vector3.UP, deg_to_rad(graus))
		var livre: float = _kaick_alcance_livre(kp, dir, alcance)
		var nota: float = dir.dot(dir_alvo) * peso_progresso \
			+ (livre / alcance) * peso_folga - absf(graus) * 0.0012
		if livre < 0.55:
			nota -= 2.5  # obstáculo colado: quase nunca
		# Compromisso: manter o lado do desvio anterior evita
		# oscilar norte/sul encostado na face do obstáculo.
		if graus != 0.0 and signf(graus) == _kaick_lado_desvio:
			nota += 0.38
		if nota > melhor_nota:
			melhor_nota = nota
			melhor_dir = dir
			melhor_graus = graus
	# Mistura com o alvo pra não ziguezaguear; frente bloqueada,
	# mistura pouco (diagonal pra dentro da face trava o deslize).
	if absf(melhor_graus) >= 22.0:
		_kaick_lado_desvio = signf(melhor_graus)
	elif frente_livre > 1.6:
		_kaick_lado_desvio = 0.0
	var mistura: float = 0.28 if frente_livre > 0.85 else 0.08
	var dir_final: Vector3 = melhor_dir * (1.0 - mistura) \
		+ dir_alvo * mistura
	return dir_final.normalized() if dir_final.length() > 0.01 \
		else dir_alvo


## Rota local em grade (A* leve) quando o steering local não
## progride: células de 0,55 m ao redor de Kaick+alvo, livre =
## cápsula reduzida sem colisão. Não é navmesh do mapa inteiro —
## é um plano curto de contorno, calculado só quando preso.
func _kaick_planejar_rota(de: Vector3, para: Vector3) -> bool:
	var celula: float = 0.55
	var min_x: float = minf(de.x, para.x) - 7.5
	var max_x: float = maxf(de.x, para.x) + 7.5
	var min_z: float = minf(de.z, para.z) - 7.5
	var max_z: float = maxf(de.z, para.z) + 7.5
	# Teto de grade: plano local, nunca o mapa inteiro.
	if max_x - min_x > 23.0 or max_z - min_z > 23.0:
		return false
	var nx: int = int((max_x - min_x) / celula) + 1
	var nz: int = int((max_z - min_z) / celula) + 1
	var livre_cache: Dictionary = {}
	var livre := func(cx: int, cz: int) -> bool:
		var chave := Vector2i(cx, cz)
		if livre_cache.has(chave):
			return bool(livre_cache[chave])
		var ponto := Vector3(min_x + float(cx) * celula, de.y,
			min_z + float(cz) * celula)
		var ok_livre: bool = _kaick_livre(ponto)
		livre_cache[chave] = ok_livre
		return ok_livre
	var celula_de := func(p: Vector3) -> Vector2i:
		return Vector2i(
			clampi(int(round((p.x - min_x) / celula)), 0, nx - 1),
			clampi(int(round((p.z - min_z) / celula)), 0, nz - 1))
	var inicio: Vector2i = celula_de.call(de)
	var fim: Vector2i = celula_de.call(para)
	# Início/fim dentro de obstáculo: célula livre mais próxima.
	for alvo_celula: Array in [[inicio, true], [fim, false]]:
		var c: Vector2i = alvo_celula[0]
		if livre.call(c.x, c.y):
			continue
		var achou: bool = false
		for raio: int in range(1, 6):
			for dx: int in range(-raio, raio + 1):
				for dz: int in range(-raio, raio + 1):
					var n := Vector2i(c.x + dx, c.y + dz)
					if n.x >= 0 and n.y >= 0 and n.x < nx and n.y < nz \
							and livre.call(n.x, n.y):
						c = n
						achou = true
						break
				if achou:
					break
			if achou:
				break
		if not achou:
			return false
		if bool(alvo_celula[1]):
			inicio = c
		else:
			fim = c
	# A* 8 direções sem cortar canto por diagonal bloqueada.
	var aberto: Array = [inicio]
	var veio_de: Dictionary = {}
	var custo: Dictionary = {inicio: 0.0}
	var estimado: Dictionary = {inicio: Vector2(inicio - fim).length()}
	var fechado: Dictionary = {}
	var direcoes: Array = [Vector2i(1, 0), Vector2i(-1, 0),
		Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1),
		Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while not aberto.is_empty():
		var atual: Vector2i = aberto[0]
		var melhor_i: int = 0
		for i: int in aberto.size():
			if float(estimado.get(aberto[i], 1.0e9)) \
					< float(estimado.get(atual, 1.0e9)):
				atual = aberto[i]
				melhor_i = i
		aberto.remove_at(melhor_i)
		if atual == fim:
			break
		if fechado.has(atual):
			continue
		fechado[atual] = true
		for dir: Vector2i in direcoes:
			var viz: Vector2i = atual + dir
			if viz.x < 0 or viz.y < 0 or viz.x >= nx or viz.y >= nz:
				continue
			if not livre.call(viz.x, viz.y):
				continue
			if dir.x != 0 and dir.y != 0 and (
					not livre.call(atual.x + dir.x, atual.y)
					or not livre.call(atual.x, atual.y + dir.y)):
				continue
			var novo_custo: float = float(custo[atual]) \
				+ Vector2(dir).length()
			if novo_custo < float(custo.get(viz, 1.0e9)):
				custo[viz] = novo_custo
				veio_de[viz] = atual
				estimado[viz] = novo_custo \
					+ Vector2(viz - fim).length()
				if viz not in aberto:
					aberto.append(viz)
	if not veio_de.has(fim) and fim != inicio:
		return false
	# Reconstrói e simplifica por linha de visão livre.
	var caminho: Array = []
	var cursor: Vector2i = fim
	while cursor != inicio:
		caminho.push_front(Vector3(min_x + float(cursor.x) * celula,
			de.y, min_z + float(cursor.y) * celula))
		cursor = veio_de[cursor]
	var simplificado: Array = []
	var ancora: Vector3 = de
	var i: int = 0
	while i < caminho.size():
		var j: int = caminho.size() - 1
		while j > i and not _kaick_segmento_livre(ancora, caminho[j]):
			j -= 1
		simplificado.append(caminho[j])
		ancora = caminho[j]
		i = j + 1
	_kaick_rota = simplificado
	_kaick_metricas["rotas_planejadas"] = \
		int(_kaick_metricas.get("rotas_planejadas", 0)) + 1
	return not simplificado.is_empty()


## Segmento livre pra cápsula reduzida (amostras a cada ~0,35 m).
func _kaick_segmento_livre(de: Vector3, para: Vector3) -> bool:
	var dist: float = Vector2(para.x - de.x, para.z - de.z).length()
	var amostras: int = maxi(1, int(dist / 0.35))
	for i: int in range(1, amostras + 1):
		var ponto: Vector3 = de.lerp(para, float(i) / float(amostras))
		if not _kaick_livre_menor(ponto):
			return false
	return true


## Preso: waypoint lateral pelo lado com mais folga (fallback).
func _kaick_escolher_desvio(kp: Vector3, para_alvo: Vector3) -> void:
	var dir_alvo: Vector3 = para_alvo
	dir_alvo.y = 0.0
	dir_alvo = dir_alvo.normalized() if dir_alvo.length() > 0.05 \
		else Vector3(1, 0, 0)
	var perp := Vector3(-dir_alvo.z, 0, dir_alvo.x)
	# Sonda candidatos laterais em várias larguras e pontua pela
	# folga PRA FRENTE a partir de cada um: é assim que ele acha
	# a ponta do carro/parede sem navmesh (candidato aquém da
	# ponta continua com a frente bloqueada e perde).
	var largura_base: float = 1.9 \
		+ clampf(_kaick_preso_t - 0.85, 0.0, 2.4) * 0.9
	var melhor: Vector3 = Vector3.ZERO
	var melhor_nota: float = -1.0e9
	for lado: float in [1.0, -1.0]:
		for extra: float in [0.0, 0.9, 1.8, 2.7, 3.6]:
			var largura: float = largura_base + extra
			# Lateral e levemente pra trás: waypoint à frente caía
			# dentro do obstáculo e o caminho diagonal travava.
			var candidato: Vector3 = kp + perp * lado * largura \
				- dir_alvo * 0.35
			candidato.y = kp.y
			if not _kaick_livre(candidato):
				continue
			# Folga pra frente e de retorno ao eixo (contornando
			# a ponta): a diagonal direta pro alvo ainda bate no
			# obstáculo a partir do candidato certo.
			var folga_frente: float = maxf(
				_kaick_alcance_livre(candidato, dir_alvo, 3.4),
				_kaick_alcance_livre(candidato,
					dir_alvo.rotated(Vector3.UP, lado * 0.61), 3.4))
			var folga_lateral: float = _kaick_alcance_livre(kp,
				(perp * lado).normalized(), largura + 0.6)
			# E do candidato até o alvo: candidato aquém da ponta
			# tem retorno livre mas continua sem caminho pro alvo.
			var alvo_pos: Vector3 = kp + para_alvo
			var para_alvo_cand: Vector3 = alvo_pos - candidato
			para_alvo_cand.y = 0.0
			var dist_alvo_cand: float = maxf(para_alvo_cand.length(), 0.1)
			var folga_alvo: float = _kaick_alcance_livre(candidato,
				para_alvo_cand / dist_alvo_cand, dist_alvo_cand)
			var nota: float = folga_frente * 1.2 \
				+ (folga_alvo / dist_alvo_cand) * 3.0 \
				+ minf(folga_lateral, largura) * 0.35 \
				- largura * 0.22
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = candidato
	if melhor == Vector3.ZERO:
		melhor = kp + perp * largura_base - dir_alvo * 0.35
	_kaick_desvio_alvo = melhor
	_kaick_desvio_t = 3.2
	_kaick_metricas["desvios"] = int(_kaick_metricas["desvios"]) + 1


func _kaick_ajustar_chao(dt: float) -> void:
	var kp: Vector3 = _kaick.global_position
	var espaco: PhysicsDirectSpaceState3D = \
		get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
		kp + Vector3(0, 1.6, 0), kp + Vector3(0, -1.6, 0),
		1, _kaick_excluir())
	var r: Dictionary = espaco.intersect_ray(q)
	var alvo_y: float = 0.0
	if not r.is_empty():
		var hy: float = (r["position"] as Vector3).y
		if hy >= -0.6 and hy <= 1.0:
			alvo_y = hy
	kp.y = move_toward(kp.y, alvo_y, 3.0 * dt)
	_kaick.global_position = kp


# ------------------------------------------------- cooperativo/restore
## Kaick chegou (ou teto anti-soft-lock): sustenta e a estrutura
## abre UMA vez, pra posição absoluta (repetir não empurra mais).
func _abrir_estrutura_coop() -> void:
	if _estrutura_aberta or _coop_estado != "indo_sustentar":
		return
	if _capitulo1 != null \
			and _capitulo1.proximo_evento() == "kaick_sustentando":
		_cap_evento("kaick_sustentando")
	_estrutura_aberta = true
	_coop_estado = "sustentando"
	if _estrutura_saida != null:
		var tween: Tween = create_tween()
		tween.tween_property(_estrutura_saida, "position:x",
			ESTRUTURA_X_ABERTA, 1.6)
		tween.parallel().tween_property(_estrutura_saida,
			"rotation_degrees:z", 18.0, 1.6)


## Ponto livre ao lado do Marley (anel validado): restore/catch-up
## nunca colocam o Kaick dentro de carro/estrutura/parede.
func _kaick_ponto_ao_lado(pos: Vector3) -> Vector3:
	var frente: Vector3 = _marley.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 \
		else Vector3(0, 0, 1)
	var base: Vector3 = (-frente).rotated(Vector3.UP, -0.6)
	for raio: float in [2.1, 2.7, 3.4, 1.6]:
		for i: int in 16:
			var dir: Vector3 = base.rotated(Vector3.UP,
				TAU * float(i) / 16.0)
			var candidato: Vector3 = pos + dir * raio
			candidato.y = 0.0
			if _kaick_livre(candidato):
				return candidato
	var reserva: Vector3 = pos + Vector3(-2.1, 0, -2.1)
	reserva.y = 0.0
	return reserva


## Restore pós-Kaick em qualquer etapa: Kaick visível ao lado (ou no
## ponto roteirizado do cooperativo), estado coerente com etapa +
## próximo evento do capítulo, sem depender de timer que morreu no
## reload. Save antigo (sem kaick_coop/kaick_pos) deduz tudo daqui.
func _restaurar_kaick(dados: Dictionary, etapa: int) -> void:
	_kaick_vel = Vector3.ZERO
	_kaick_vel_visual = 0.0
	_kaick_preso_t = 0.0
	_kaick_desvio_t = 0.0
	_kaick_waypoints = []
	_dinamico_pendente.clear()
	_coop_estado = ""
	_coop_tempo = 0.0
	if _kaick == null:
		return
	if etapa not in [Etapa.FAROL, Etapa.SUPRIMENTOS, Etapa.COOPERATIVO,
			Etapa.DESPEDIDA]:
		# Antes do encontro o Kaick não acompanha (save editado
		# com kaick_ativo cedo não vaza ator pra cena errada).
		_kaick_ativo = false
		_kaick.visible = false
		_kaick_modo = "ausente"
		return
	if not _kaick_ativo and etapa != Etapa.FAROL:
		# Etapas depois do encontro implicam Kaick revelado, mesmo
		# se um save antigo/manual perdeu a flag.
		_kaick_ativo = true
	_kaick.visible = _kaick_ativo
	if not _kaick_ativo:
		_kaick_modo = "escondido"
		return
	var pos: Vector3 = _marley.global_position
	var prox: String = _capitulo1.proximo_evento() \
		if _capitulo1 != null else ""
	match etapa:
		Etapa.FAROL:
			# Ponto da revelação, se livre; senão ao lado do Marley.
			var revelacao := Vector3(65.5, 0, 36.5)
			_kaick.global_position = revelacao \
				if _kaick_livre(revelacao) else _kaick_ponto_ao_lado(pos)
			_kaick_modo = "encontro"
			if _capitulo1 != null:
				_capitulo1.forcar_estado_kaick(2)  # REVELADO
		Etapa.SUPRIMENTOS:
			_kaick.global_position = _kaick_pos_salva_ou_ao_lado(
				dados, pos)
			_kaick_modo = "seguindo"
			if _capitulo1 != null and _capitulo1.kaick_estado_nome() \
					not in ["seguindo", "esperando", "explorando"]:
				_capitulo1.forcar_estado_kaick(3)  # SEGUINDO
		Etapa.COOPERATIVO:
			# Fecha eventos que o timer levaria e deixa a estrutura
			# aberta com o Kaick sustentando/aguardando no ponto.
			for evento: String in ["suprimentos_encerrados",
					"marley_moveu_estrutura", "kaick_sustentando"]:
				if _capitulo1 != null \
						and _capitulo1.proximo_evento() == evento:
					_cap_evento(evento)
			_estrutura_aberta = true
			if _estrutura_saida != null:
				_estrutura_saida.position.x = ESTRUTURA_X_ABERTA
				_estrutura_saida.rotation_degrees.z = 18.0
			prox = _capitulo1.proximo_evento() \
				if _capitulo1 != null else ""
			if prox == "ajudou_kaick_atravessar":
				_coop_estado = "aguardando"
				_kaick.global_position = KAICK_PONTO_BOCA
				_kaick_modo = "aguardando_ajuda"
				if _capitulo1 != null:
					_capitulo1.forcar_estado_kaick(7)  # AGUARDANDO_AJUDA
			else:
				_coop_estado = "sustentando"
				_kaick.global_position = KAICK_PONTO_SUSTENTAR
				_kaick_modo = "sustentando"
				if _capitulo1 != null:
					_capitulo1.forcar_estado_kaick(6)  # COOPERANDO
		Etapa.DESPEDIDA:
			_coop_estado = "concluido"
			_kaick.global_position = _kaick_pos_salva_ou_ao_lado(
				dados, pos)
			_kaick_modo = "despedida"
			if _capitulo1 != null:
				_capitulo1.forcar_estado_kaick(8)  # SAINDO
	# Olhando pro Marley, velocidade visual zerada (sem deslize).
	var olhar: Vector3 = pos - _kaick.global_position
	olhar.y = 0.0
	if olhar.length() > 0.3:
		_kaick.rotation.y = atan2(olhar.x, olhar.z)
	_kaick.set("velocidade_visual", 0.0)
	_kaick.set("velocidade_local", Vector2.ZERO)


func _kaick_pos_salva_ou_ao_lado(dados: Dictionary,
		pos: Vector3) -> Vector3:
	var salva: Variant = dados.get("kaick_pos", [])
	if typeof(salva) == TYPE_ARRAY and (salva as Array).size() == 3:
		var candidato := Vector3(float(salva[0]), 0.0, float(salva[2]))
		var d: float = Vector2(candidato.x - pos.x,
			candidato.z - pos.z).length()
		if d >= 1.25 and d <= 6.0 and _kaick_livre(candidato):
			return candidato
	return _kaick_ponto_ao_lado(pos)
