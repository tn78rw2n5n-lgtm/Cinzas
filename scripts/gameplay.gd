extends Node3D
## Capítulo 1 — prólogo + sequência obrigatória do início, jogável:
## 0) PRÓLOGO (~6min37 sem pular, pulável; falas com intervalo entre elas): cidade normal, café com a família,
##    jornais/TV da guerra, mensagem do Kaick, explosão, apagão de 2 dias
## 1) acordar e sair dos escombros ferido, mancando
## 2) pertences na casa destruída, sem marcador
## 3) rádio no meio dos escombros: Amaric fragmentado ("...estou na
##    Barr...") e corte definitivo — sem contato recorrente depois
## 4) Marley associa as peças e se recompõe (Barra + Kaick na quadra)
## 5) porta de madeira carregada e apoiada como ponte sobre o vão da rua
## 6) voz entre os escombros -> 7) resgate da Dona Marta (cutscene)
## 8) Mercado Ultra nasce da conversa -> 9) primeiro contato com
## contaminado em suspense (som e vulto antes de qualquer perigo).

const MundoScript := preload("res://scripts/mundo.gd")
const PlayerScript := preload("res://scripts/player.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Prologo := preload("res://scripts/prologo.gd")
const C := preload("res://scripts/construtor.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")
const Capitulo1 := preload("res://scripts/capitulo1.gd")

enum Etapa { PROLOGO, ESCOMBROS, PERTENCES, RADIO, RECOMPOR, PORTA, ATRAVESSAR, VOZ, RESGATE, MERCADO, FIM }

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
var _contaminado: Node3D
var _contaminado_ativo: bool = false
var _contaminado_t: float = 0.0
var _chiado: AudioStreamPlayer
var _pausa: PanelContainer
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
var _area_audio: String = ""
var _dialogo_audio: bool = false
# Capítulo 1 "O Farol" (frente E) em modo sombra: instanciado e
# alimentado pelos marcos que já existem (escombros/itens), sem tomar
# HUD/diálogos da sequência atual (Mercado Ultra) — a reconciliação
# de destino (Farol) é rodada futura; ver docs/capitulo1-integracao.md.
var _capitulo1: RefCounted
var _tv_material_original: Material
var _otim: Node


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
		"altura": 1.9, "pele": Color(0.70, 0.54, 0.44),
		"camisa": Color(0.31, 0.36, 0.41), "calca": Color(0.24, 0.27, 0.36),
		"cabelo": Color(0.09, 0.06, 0.04), "olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true, "volume": 1.05, "estilo_cabelo": "social",
		"idade": 0.12, "etnia_afr": 0.35, "etnia_asi": 0.1, "era": "antes",
		"lod": "perto" if Config.nivel_atual() >= 1 else "medio",
	})
	corpo.set("agachado", true)  # acorda soterrado, se arrastando
	_marley.set("personagem", corpo)
	_marley.set("controle_ativo", false)
	_marley.set("ferido", true)

	var rig: Node3D = CameraScript.new()
	rig.name = "CameraRig"
	rig.set("alvo", _marley)
	add_child(rig)
	rig.montar()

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
	_montar_contaminado()
	_montar_familia()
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
	_otim.call("iniciar", self)
	_otim.call("definir_alvo", _marley)
	_otim.call("registrar_interior",
		AABB(Vector3(-5, 0, -15.5), Vector3(10, 4, 9)))
	_registrar_lod_personagem(_marley.get_node("CorpoMarley"), 100)
	for nome_ator: String in _atores.keys():
		_registrar_lod_personagem(_atores[nome_ator], 60)
	_registrar_lod_personagem(_marta, 50)
	_registrar_lod_personagem(_contaminado, 40)
	_iniciar_prologo()


func _registrar_lod_personagem(corpo: Node, prioridade: int) -> void:
	if corpo == null or not corpo.has_method("definir_lod"):
		return
	_otim.call("registrar_personagem", corpo, prioridade,
		func(lod: String) -> void: corpo.call("definir_lod", lod))


## Qualidade manda no LOD do Marley (perto >100k só com folga).
func _ao_mudar_qualidade(nivel: int) -> void:
	var corpo: Node = _marley.get_node_or_null("CorpoMarley")
	if corpo != null and corpo.has_method("definir_lod"):
		corpo.call("definir_lod", "perto" if nivel >= 1 else "medio")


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
	Audio.preaquecer_ambiente_cidade(true, "casa")
	Audio.preaquecer_ambiente_cidade(false, "casa")


## Liga era/área do ambiente da cidade (só chama em mudança).
func _audio_era_area(antes: bool, area: String, intensidade: float = 1.0) -> void:
	if _ambiente_cidade == null:
		return
	var chave: String = ("antes:" if antes else "depois:") + area
	if chave != _area_audio:
		_area_audio = chave
		_ambiente_cidade.call("definir_era_area", antes, area)
	_ambiente_cidade.call("definir_intensidade", intensidade)


func _montar_marta() -> void:
	_marta = PersonagemScript.new()
	_marta.name = "DonaMarta"
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5
	add_child(_marta)
	_marta.montar({
		"altura": 1.58, "pele": Color(0.62, 0.44, 0.34), "feminino": true,
		"camisa": Color(0.55, 0.4, 0.42), "calca": Color(0.36, 0.3, 0.38), "era": "depois",
		"cabelo": Color(0.45, 0.42, 0.4), "largura": 1.12, "idade": 0.72,
	})
	_marta.set("agachado", true)  # presa sob a viga


func _montar_contaminado() -> void:
	_contaminado = PersonagemScript.new()
	_contaminado.name = "Contaminado"
	_contaminado.position = Vector3(31.5, 0.0, 10.8)
	_contaminado.rotation.y = PI  # atravessa a rua em direção ao sul
	_contaminado.visible = false
	add_child(_contaminado)
	_contaminado.montar({
		"altura": 1.78, "pele": Color(0.55, 0.52, 0.46),
		"camisa": Color(0.3, 0.3, 0.26), "calca": Color(0.22, 0.22, 0.2),
		"cabelo": Color(0.12, 0.1, 0.08), "largura": 0.82, "contaminado": true, "sujeira": 0.9,
	})
	_contaminado.set("curvado", true)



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
		"altura": 1.88, "pele": Color(0.47, 0.32, 0.23), "largura": 1.28,
		"barriga": 0.09, "barba": true, "volume": 1.3, "estilo_cabelo": "curto", "calcado": "bota",
		"camisa": Color(0.42, 0.36, 0.26), "calca": Color(0.3, 0.28, 0.24),
		"cabelo": Color(0.05, 0.04, 0.03), "olhos": Color(0.1, 0.07, 0.05), "idade": 0.55, "etnia_afr": 0.9, "etnia_asi": 0.0,
	})
	_ator("Marquise", Vector3(1.82, 0, -12.85), 1.98, {
		"altura": 1.58, "pele": Color(0.82, 0.64, 0.52), "feminino": true,
		"largura": 1.14, "barriga": 0.015, "volume": 1.16, "estilo_cabelo": "comprido",
		"camisa": Color(0.24, 0.46, 0.43), "calca": Color(0.4, 0.36, 0.44), "estampa": true,
		"cabelo": Color(0.76, 0.60, 0.33), "olhos": Color(0.14, 0.36, 0.18), "idade": 0.5, "etnia_afr": 0.15,
	})
	var josias: Node3D = _ator("Josias", Vector3(2.35, SENTADO_Y, -14.25), 0.72, {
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
		return _marley.get_node_or_null("CorpoMarley")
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
		if bool(corpo.call("tocar_animacao", anim)):
			var dur: float = 4.0
			match anim:
				"comer", "beber":
					dur = 5.0
				"digitar", "mexer_celular":
					dur = 3.0
				"sentar_mesa", "levantar_mesa", "sentar_sofa", "levantar_sofa", "abracar":
					dur = 3.0
			_anim_parar_em[nome] = dur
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
		_otim.call("reavaliar")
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
	_marley.get_node("CorpoMarley").set("agachado", false)
	_cam_cut = Camera3D.new()
	_cam_cut.fov = 46.0
	_cam_cut.near = 0.08
	_cam_cut.far = 220.0
	add_child(_cam_cut)
	_cam_cut.current = true
	_hud.definir_letterbox(true)
	_hud.definir_objetivo("")
	_hud.mostrar_interagir("Pular ▸")
	# Cidade viva lá fora, abafada pelas paredes, sob a TV.
	_audio_era_area(true, "casa", 0.45)
	if _ambiente_cidade != null:
		_ambiente_cidade.call("silenciar", false)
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
	_atualizar_falante(String(passo[1]))
	# Duração 0 = proporcional à legenda (ver prologo.gd). Depois da
	# exibição vem o intervalo sem legenda até a próxima fala.
	_duracao_atual = Prologo.duracao_exibicao(passo)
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
func _atualizar_falante(legenda: String) -> void:
	var falante: String = ""
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		if legenda.begins_with(nome.to_upper() + ":"):
			falante = nome
	var todos_riem: bool = "todos riem" in legenda
	for nome: String in ["marley", "amaric", "marquise", "josias"]:
		var corpo: Node = _corpo_de(nome)
		if corpo == null:
			continue
		corpo.set("falando", nome == falante)
		# Marley também gesticula falando — menos sentado no sofá com
		# o celular na mão (aí o gesto celular manda nos braços).
		var marley_sentado: bool = nome == "marley" and bool(corpo.get("sentado"))
		corpo.set("gesticulando", nome == falante and not marley_sentado)
		corpo.set("rindo", todos_riem or (("ri]" in legenda or "ri da própria" in legenda) and nome == "amaric"))
		corpo.set("gestos_idle", nome != "josias")
		# Olhar: ouvintes olham pra quem fala; quem fala olha pro
		# Marley (ou pra mesa, se é o Marley falando no jantar).
		var ator: Node3D = _marley if nome == "marley" else _atores.get(nome)
		var alvo_nome: String = falante
		if alvo_nome == "" or alvo_nome == nome:
			alvo_nome = "marley" if nome != "marley" else "amaric"
		var alvo: Node3D = _marley if alvo_nome == "marley" else _atores.get(alvo_nome)
		if ator != null and alvo != null and ator != alvo:
			var dir_alvo: Vector3 = alvo.global_position - ator.global_position
			var yaw_alvo: float = atan2(dir_alvo.x, dir_alvo.z)
			var desvio: float = clampf(wrapf(yaw_alvo - ator.rotation.y, -PI, PI), -0.55, 0.55)
			corpo.set("olhar_desvio", Vector2(desvio, 0.04))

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
				_ambiente_cidade.call("silenciar", true)
			Audio.explosao()  # pré-sintetiza no silêncio, sem engasgo no clarão
			_agendar(1.35, "explosao")
		"explosao":
			_flash_atual = 1.0
			_flash_espera = 0.45
			_tremor = 0.55
			_som_ambiente.stop()
			_som_camada.stop()
			_tocar_extra(Audio.explosao(), -1.0)
		"onda":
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
				_otim.call("reavaliar")
			# Sob o preto: Marley ganha poeira de cinza (era depois) e
			# a cidade troca pra era depois — sem vazamento da viva.
			_marley.get_node("CorpoMarley").call("definir_era", "depois")
			_audio_era_area(false, "casa", 0.5)
			if _ambiente_cidade != null:
				_ambiente_cidade.call("silenciar", false)
			_esconder_familia()
			_marley.position = _mundo.pos_spawn
			_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
			_marley.get_node("CorpoMarley").set("agachado", true)
		"zumbido":
			_som_ambiente.volume_db = -9.0
		"acordar":
			_fade_vel = 0.4
			_fade_alvo = 0.42
		"acordar2":
			_fade_vel = 0.3
			_fade_alvo = 0.12


func _tocar_camada(stream: AudioStream, volume_db: float) -> void:
	_som_camada.stream = stream
	_som_camada.volume_db = volume_db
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
	var corpo: Node = _marley.get_node_or_null("CorpoMarley") if nome == "marley" else ator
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
		var env: float = sin(k * PI)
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
				rot.y = 0.4 * sin(k * TAU)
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


func _tocar_extra(stream: AudioStream, volume_db: float) -> void:
	_som_extra.stream = stream
	_som_extra.volume_db = volume_db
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
	var suave: float = k * k * (3.0 - 2.0 * k)
	# Câmera dirigida: desliza entre planos (ou fica no corte), com deriva
	# lenta dentro do plano, FOV interpolado e tremor na explosão.
	var pos: Vector3 = _cam_de.lerp(_cam_para, suave) + _deriva_atual * k
	if _tremor > 0.0:
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.05 * _tremor
		_tremor = maxf(0.0, _tremor - delta * 0.35)
	_cam_cut.global_position = pos
	_cam_cut.fov = lerpf(_fov_de, _fov_para, suave)
	var alvo: Vector3 = _alvo_de.lerp(_alvo_para, suave) + _alvo_deriva_atual * k
	if pos.distance_squared_to(alvo) > 0.01:
		_cam_cut.look_at(alvo, Vector3.UP)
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
				corpo_anim.call("parar_animacao")
	_gesto_celular_t -= delta
	if _passo_i >= 0 and _passo_i < _passos.size() \
			and Prologo.eh_whatsapp(String(_passos[_passo_i][1])) \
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
		_atualizar_falante("")
		var legenda_atual: String = String(_passos[_passo_i][1])
		var legenda_proxima: String = ""
		if _passo_i + 1 < _passos.size():
			legenda_proxima = String(_passos[_passo_i + 1][1])
		# Saindo do celular: o painel desliza pra fora durante o
		# intervalo, não junto com a próxima fala.
		if Prologo.eh_whatsapp(legenda_atual) and not Prologo.eh_whatsapp(legenda_proxima):
			_hud.fechar_whatsapp()
	elif _em_intervalo_prologo:
		_intervalo_prologo_restante -= delta
		if _intervalo_prologo_restante <= 0.0:
			_proximo_passo()


func _terminar_prologo() -> void:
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
			corpo_anim.call("parar_animacao")
	_som_camada.stop()
	_som_extra.stop()
	_tv_flicker_t = 0.0
	if _tv_malha != null and _tv_material_original != null:
		_tv_malha.material_override = _tv_material_original
	_fade_vel = 0.55
	_flash_espera = 0.0
	_mundo.aplicar_era(false)
	if _otim != null:
		_otim.call("reavaliar")
	_esconder_familia()
	_som_ambiente.stop()
	# Pós-bomba: quem manda no ambiente é a cidade viva (era depois,
	# vento/estalos/silêncio) — sem loop de vento duplicado por cima.
	# No Pular, a troca de era e a sujeira do Marley acontecem aqui.
	_marley.get_node("CorpoMarley").call("definir_era", "depois")
	_audio_era_area(false, "casa", 0.55)
	if _ambiente_cidade != null:
		_ambiente_cidade.call("silenciar", false)
	# Capítulo 1 em modo sombra (ver declaração): começa junto com o
	# gameplay e recebe os marcos existentes; não muda objetivo/HUD.
	_capitulo1 = Capitulo1.new()
	_capitulo1.call("iniciar", {})
	_marley.position = _mundo.pos_spawn
	_marley.rotation = Vector3(0.0, PI * 0.5, 0.0)
	_marley.velocity = Vector3.ZERO
	_marley.get_node("CorpoMarley").set("agachado", true)
	_marley.set_physics_process(true)
	_marley.set("controle_ativo", true)
	_fade_alvo = 0.0
	_flash_atual = 0.0
	_hud.definir_letterbox(false)
	_hud.mostrar_legenda("")
	_hud.mostrar_interagir("")
	var rig: Node3D = get_node("CameraRig")
	rig.call("definir_yaw", _marley.rotation.y + PI)
	# Câmera de gameplay volta a ser a atual (enquadramento aprovado).
	for no: Node in rig.find_children("*", "Camera3D", true, false):
		(no as Camera3D).current = true
	if _cam_cut != null:
		_cam_cut.queue_free()
		_cam_cut = null
	_atualizar_falante("")
	_sentar_ator("marley", false)
	_marley.position.y = 0.0
	_etapa = Etapa.ESCOMBROS
	_hud.definir_objetivo("Sai dos escombros.")
	_dizer([["MARLEY: (tossindo) ...Mãe? Pai? ...Alguém?", 4.0]])


# ---------------------------------------------------------------- diálogos
func _dizer(falas: Array, cutscene: bool = false) -> void:
	# Toda fala entra no fim da fila: nada apaga nem encurta a fala
	# que está na tela (nem cutscene nova, nem fala enfileirada no
	# meio). O relógio da fala atual não é resetado aqui.
	_falas.append_array(falas)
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
	_fala_tempo += delta
	# Exibição: o tempo do roteiro, nunca menos que o tempo de
	# leitura proporcional ao tamanho da fala.
	var exibicao: float = maxf(float(atual[1]), Prologo.duracao_legenda(String(atual[0])))
	if _fala_tempo >= exibicao:
		_ultima_fala_texto = String(atual[0])
		_falas.pop_front()
		_fala_ativa = false
		_fala_tempo = 0.0
		_hud.mostrar_legenda("")
		var proxima_texto: String = String(_falas[0][0]) if not _falas.is_empty() else ""
		if Prologo.eh_whatsapp(_ultima_fala_texto) and not Prologo.eh_whatsapp(proxima_texto):
			_hud.fechar_whatsapp()
		# Intervalo mesmo com a fila vazia: se outra fala chegar logo
		# em seguida, ela espera o respiro restante em vez de entrar
		# em cima da anterior; o fim da cutscene também respira.
		_em_intervalo_fala = true
		_intervalo_fala_restante = Prologo.intervalo_entre(_ultima_fala_texto, proxima_texto)


func _ao_terminar_cutscene() -> void:
	match _etapa:
		Etapa.RADIO:
			_chiado.stop()
			_iniciar_recompor()
		Etapa.RECOMPOR:
			_etapa = Etapa.PORTA
			_marley.set("controle_ativo", true)
			_hud.definir_objetivo("Sai pra rua. Acha o Kaick na quadra da escola — e depois, a Barra.")
		Etapa.RESGATE:
			# Marta de pé, Marley respira: para de mancar depois do resgate.
			_marta.set("agachado", false)
			_marley.set("ferido", false)
			_marley.set("controle_ativo", true)
			_etapa = Etapa.MERCADO
			_hud.definir_objetivo("Vai até o Mercado Ultra. Com cuidado.")
		Etapa.FIM:
			_marley.set("controle_ativo", true)
			_hud.definir_objetivo("Mercado Ultra. O Kaick deve estar por perto — continua na próxima rodada.")


func _iniciar_radio() -> void:
	# Rádio no meio dos escombros: Amaric fragmentado, corte definitivo.
	_etapa = Etapa.RADIO
	_chiado.play()
	_tocar_extra(Audio.radio_fragmento(), -7.0)
	_dizer([
		["[rádio, chiado] AMARIC: Marley*]€\'&/@38: s...corro$2'elaksj...", 4.2],
		["MARLEY: Pai?! Pai, sou eu! Tô aqui, tô vivo!", 3.6],
		["[rádio] AMARIC: ...estou na Barr2&3&&3... tua mãe... o vô...", 4.2],
		["MARLEY: Barra? Barra dos Coqueiros? Fala de novo, tá cortando!", 3.8],
		["[rádio] AMARIC: ...não volta pra— [chiado] ...Kaick... quadra...", 4.2],
		["[o rádio morre de vez. Só o chiado, depois nem isso.]", 3.6],
		["MARLEY: Pai? ...Pai!", 3.2],
	], true)


func _iniciar_recompor() -> void:
	# Marley associa as peças: senta, respira, monta o plano.
	_etapa = Etapa.RECOMPOR
	_tocar_extra(Audio.violino_recomposicao(), -15.0)
	_marley.get_node("CorpoMarley").set("agachado", true)
	_dizer([
		["MARLEY: Tá. Tá bom. Respira, Marley. Pensa.", 3.8],
		["MARLEY: Eles saíram. Mãe, pai, vô... saíram achando que eu tinha morrido.", 4.6],
		["MARLEY: 'Estou na Barra'. Barra dos Coqueiros. É pra lá que eles foram.", 4.4],
		["MARLEY: E o Kaick... a quadra da escola. Igual ele falou na mensagem.", 4.4],
		["MARLEY: Primeiro o Kaick. Depois a Barra. Um passo de cada vez.", 4.2],
		["[ele se levanta devagar, com a foto da família no bolso.]", 3.8],
	], true)
	var tween: Tween = create_tween()
	tween.tween_interval(17.0)
	tween.tween_callback(func() -> void: _marley.get_node("CorpoMarley").set("agachado", false))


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
			for id: String in _mundo.itens.keys():
				if _pertences.has(id):
					continue
				var item: Node3D = _mundo.itens[id]
				if _distancia_de(item.global_position) < 1.7:
					_interacao_atual = "item:" + id
					texto = "Pegar " + {"mochila": "a mochila", "faca": "a faca", "garrafa": "a garrafa", "foto": "a foto"}[id]
					break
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
	# Escalada contextual (estilo TLOU): sem interação de etapa na
	# frente, obstáculo escalável oferece Subir/Passar por cima.
	if _interacao_atual == "" and _marley.has_method("detectar_escalada") \
			and bool(_marley.get("controle_ativo")):
		var det: Dictionary = _marley.call("detectar_escalada")
		if bool(det.get("possivel", false)):
			_interacao_atual = "escalar"
			texto = "Passar por cima" if str(det.get("tipo", "")) == "pequeno" \
				else "Subir"
	_hud.mostrar_interagir(texto)


func _interagir() -> void:
	if _etapa == Etapa.PROLOGO:
		_terminar_prologo()
		return
	if _em_cutscene:
		# Pular: limpa fila e intervalo pendente de uma vez.
		_falas.clear()
		_fala_ativa = false
		_em_intervalo_fala = false
		_intervalo_fala_restante = 0.0
		_hud.mostrar_legenda("")
		_hud.mostrar_interagir("")
		_em_cutscene = false
		_ao_terminar_cutscene()
		return
	match _interacao_atual:
		"escombros":
			if _capitulo1 != null:
				_capitulo1.call("registrar_evento", "escombros_afastados")
				_capitulo1.call("registrar_evento", "controle_assumido")
			_mundo.escombros_spawn.visible = false
			_marley.get_node("CorpoMarley").set("agachado", false)
			_etapa = Etapa.PERTENCES
			_hud.definir_objetivo("Pega o que der pra aproveitar na casa. Mochila, alguma coisa pra se defender, água.")
			_dizer([["MARLEY: Ai... dois dias. Dois dias embaixo disso.", 3.4]])
		"porta":
			_carregando_porta = true
			_marley.set("carregando_porta", true)
			_hud.definir_objetivo("Leva a porta até o vão na rua e apoia ela atravessada.")
		"ponte":
			_apoiar_ponte()
		"marta":
			_iniciar_resgate()
		"escalar":
			if _marley.has_method("iniciar_escalada"):
				_marley.call("iniciar_escalada")
		_:
			if _interacao_atual.begins_with("item:"):
				_pegar_item(_interacao_atual.trim_prefix("item:"))


func _pegar_item(id: String) -> void:
	_pertences[id] = true
	if _capitulo1 != null and id == "garrafa":
		_capitulo1.call("adicionar_item", "agua", 1)
	var item: Node3D = _mundo.itens[id]
	item.visible = false
	if id == "mochila":
		# Mochila presa ao tronco do Marley (reage ao corpo/escalada).
		var corpo_m: Node = _marley.get_node_or_null("CorpoMarley")
		if corpo_m != null and corpo_m.has_method("anexar_mochila"):
			corpo_m.call("anexar_mochila")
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
		_etapa = Etapa.RADIO
		_hud.definir_objetivo("Tem um chiado vindo dos escombros da sala...")
		_dizer([["MARLEY: Que barulho é esse? ...É o rádio do pai.", 3.6]])


func _apoiar_ponte() -> void:
	_carregando_porta = false
	_marley.set("carregando_porta", false)
	_ponte_pronta = true
	var z: float = clampf(_marley.global_position.z, 2.6, 9.4)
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
	_etapa = Etapa.ATRAVESSAR
	_hud.definir_objetivo("Atravessa com calma. Ela aguenta... eu acho.")
	_dizer([["MARLEY: Se isso quebrar no meio, eu juro que— tá. Vai.", 3.4]])


func _iniciar_resgate() -> void:
	_etapa = Etapa.RESGATE
	_marley.look_at(Vector3(_mundo.pos_marta.x, _marley.global_position.y, _mundo.pos_marta.z), Vector3.UP)
	_marley.rotate_y(PI)  # frente do personagem é +Z
	_dizer([
		["DONA MARTA: Marley? Meu Deus, é tu mesmo? A gente achou que tu tinha morrido!", 4.2],
		["MARLEY: Calma, dona Marta. Não se mexe. Eu vou tirar essa viga.", 3.8],
		["DONA MARTA: Minha perna tá presa... eu ouvi a casa caindo e depois nada. Nada por dois dias.", 4.6],
		["MARLEY: Eu sei. Eu também. No três, tá? Um... dois...", 3.8],
		["[escombros se mexem. Ela sai, chorando e rindo ao mesmo tempo.]", 3.6],
		["DONA MARTA: Tu tá vivo. Olha pra ti, menino, tu tá vivo.", 3.8],
		["MARLEY: A senhora consegue andar? Precisa de água, de alguma coisa.", 3.8],
		["DONA MARTA: O Mercado Ultra, ali na frente. Se sobrou alguma coisa em pé nessa rua, é lá.", 4.6],
		["MARLEY: Então é pra lá que eu vou. Fica aqui, longe da rua. Eu volto.", 4.0],
		["DONA MARTA: Marley... tem uns barulhos à noite. Não são de gente, não.", 4.2],
	], true)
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
	_pausa.position = Vector2(-240, -190)
	_pausa.custom_minimum_size = Vector2(480, 380)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(28.0)
	_pausa.add_theme_stylebox_override("panel", fundo)
	_pausa.visible = false
	camada.add_child(_pausa)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 16)
	_pausa.add_child(lista)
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
	var menu := Button.new()
	menu.text = "Voltar ao menu"
	menu.custom_minimum_size = Vector2(400, 64)
	menu.add_theme_font_size_override("font_size", 28)
	menu.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn"))
	lista.add_child(menu)


func _alternar_pausa() -> void:
	var pausar: bool = not get_tree().paused
	get_tree().paused = pausar
	_pausa.visible = pausar


# ---------------------------------------------------------------- loop
func _process(delta: float) -> void:
	# Relógio de cena (prólogo + falas) com teto por frame: um hitch
	# (rebuild de LOD num corte, síntese de som) não pode comer o
	# tempo de exibição da fala que acabou de entrar nem esticar o
	# respiro anterior — a legenda fica o tempo do roteiro na tela.
	# 0,05s = piso de 20fps; acima disso o delta passa intacto.
	var delta_cena: float = minf(delta, 0.05 * Engine.time_scale)
	if _etapa == Etapa.PROLOGO:
		_processar_prologo(delta_cena)
	_fade_atual = move_toward(_fade_atual, _fade_alvo, delta * _fade_vel)
	_hud.definir_fade(_fade_atual)
	if _flash_espera > 0.0:
		_flash_espera -= delta
	else:
		_flash_atual = maxf(0.0, _flash_atual - delta * 1.4)
	_hud.definir_flash(_flash_atual)
	_processar_falas(delta_cena)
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
			_ambiente_cidade.call("definir_dialogo", dialogo_agora)
	# Gatilhos da sequência.
	var pos: Vector3 = _marley.global_position
	# Área do ambiente segue o Marley no pós-bomba (casa/rua/mercado/
	# canal); crossfade só em mudança de área.
	if _etapa != Etapa.PROLOGO:
		var area: String = "rua"
		if pos.x > -5.5 and pos.x < 5.5 and pos.z < -6.0 and pos.z > -16.0:
			area = "casa"
		elif pos.x > 28.0:
			area = "mercado"
		elif pos.z > 16.0 or pos.z < -18.0:
			area = "canal"
		_audio_era_area(false, area, 0.55 if area == "casa" else 1.0)
	if _etapa == Etapa.RADIO and not _em_cutscene and _mundo.radio != null and _distancia_de(_mundo.radio.global_position) < 1.9:
		_iniciar_radio()
	if _etapa == Etapa.ATRAVESSAR and pos.x > 16.2:
		_etapa = Etapa.VOZ
		_hud.definir_objetivo("Tem alguém chamando entre os escombros. Segue a voz.")
		_dizer([
			["[uma voz fraca, do outro lado da rua] ...alguém? Por favor...", 4.0],
			["MARLEY: Dona Marta? Dona Marta, é a senhora? Tô indo!", 3.6],
		])
	if _etapa == Etapa.MERCADO and not _contaminado_ativo and pos.x > 27.0:
		_contaminado_ativo = true
		_contaminado.visible = true
		var som := AudioStreamPlayer.new()
		som.stream = Audio.contaminado()
		som.volume_db = -6.0
		add_child(som)
		som.finished.connect(som.queue_free)
		som.play()
		_dizer([
			["[respiração áspera. Um vulto atravessa a rua, curvado, rápido demais.]", 4.2],
			["MARLEY: ...Isso não era uma pessoa. Não era.", 3.6],
		])
	if _contaminado_ativo and _contaminado.visible:
		_contaminado_t += delta
		_contaminado.position.z -= delta * 2.6
		_contaminado.set("velocidade_visual", 2.6)
		if _contaminado_t > 4.2:
			_contaminado.visible = false
			_contaminado.set("velocidade_visual", 0.0)
	if _etapa == Etapa.MERCADO and _distancia_de(_mundo.pos_mercado) < 3.6:
		_etapa = Etapa.FIM
		_dizer([
			["MARLEY: Mercado Ultra. Ainda de pé. Tá... respira.", 3.8],
			["MARLEY: Pega o que der, acha o Kaick, e some daqui.", 3.8],
		], true)
	# Caiu na vala: objetivo ajuda sem punir (rampa de entulho no canto sul).
	if pos.y < -1.2 and _etapa in [Etapa.PORTA, Etapa.ATRAVESSAR]:
		_hud.definir_objetivo("Sobe pela rampa de entulho no canto da vala.")
