extends Node3D
## Capítulo 1 — sequência obrigatória do início, jogável:
## 1) rádio com Amaric no caos (corte definitivo, sem contato recorrente)
## 2) sair dos escombros ferido, mancando
## 3) pertences na casa destruída, sem marcador
## 4) porta de madeira carregada e apoiada como ponte sobre o vão da rua
## 5) voz entre os escombros -> 6) resgate da Dona Marta (cutscene simples)
## 7) Mercado Ultra nasce da conversa -> 8) caminho com primeiro contato
## com contaminado em suspense (som e vulto antes de qualquer perigo).

const MundoScript := preload("res://scripts/mundo.gd")
const PlayerScript := preload("res://scripts/player.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")
const CameraScript := preload("res://scripts/camera_rig.gd")
const HudScript := preload("res://scripts/hud.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const C := preload("res://scripts/construtor.gd")

enum Etapa { RADIO, ESCOMBROS, PERTENCES, PORTA, ATRAVESSAR, VOZ, RESGATE, MERCADO, FIM }

var _mundo: Node3D
var _marley: CharacterBody3D
var _hud: CanvasLayer
var _etapa: int = Etapa.RADIO
var _falas: Array = []
var _fala_tempo: float = 0.0
var _em_cutscene: bool = false
var _pertences: Dictionary = {}
var _carregando_porta: bool = false
var _ponte_pronta: bool = false
var _marta: Node3D
var _contaminado: Node3D
var _contaminado_ativo: bool = false
var _contaminado_t: float = 0.0
var _chiado: AudioStreamPlayer
var _passo: AudioStreamPlayer
var _passo_t: float = 0.0
var _pausa: PanelContainer
var _interacao_atual: String = ""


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
	corpo.montar({
		"altura": 1.9, "pele": Color(0.72, 0.52, 0.4),
		"camisa": Color(0.23, 0.27, 0.31), "calca": Color(0.16, 0.19, 0.27),
		"cabelo": Color(0.09, 0.06, 0.04), "olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true,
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
	Config.aplicar_qualidade()
	_iniciar_radio()


func _montar_audio() -> void:
	var vento := AudioStreamPlayer.new()
	vento.stream = Audio.vento()
	vento.volume_db = -15.0
	add_child(vento)
	vento.play()
	_chiado = AudioStreamPlayer.new()
	_chiado.stream = Audio.chiado_radio()
	_chiado.volume_db = -16.0
	add_child(_chiado)
	_passo = AudioStreamPlayer.new()
	_passo.stream = Audio.passo()
	_passo.volume_db = -10.0
	add_child(_passo)


func _montar_marta() -> void:
	_marta = PersonagemScript.new()
	_marta.name = "DonaMarta"
	_marta.position = _mundo.pos_marta + Vector3(0, 0.05, -0.4)
	_marta.rotation.y = 0.5
	add_child(_marta)
	_marta.montar({
		"altura": 1.58, "pele": Color(0.62, 0.44, 0.34), "feminino": true,
		"camisa": Color(0.55, 0.4, 0.42), "calca": Color(0.36, 0.3, 0.38),
		"cabelo": Color(0.45, 0.42, 0.4), "largura": 1.12,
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
		"cabelo": Color(0.12, 0.1, 0.08), "largura": 0.82,
	})
	_contaminado.set("curvado", true)


# ---------------------------------------------------------------- diálogos
func _dizer(falas: Array, cutscene: bool = false) -> void:
	# Fala de gameplay entra na fila (não apaga a anterior); cutscene assume.
	if cutscene or _falas.is_empty():
		_falas = falas.duplicate()
	else:
		_falas.append_array(falas)
	_fala_tempo = 0.0
	_em_cutscene = cutscene
	if cutscene:
		_marley.set("controle_ativo", false)
		_hud.mostrar_interagir("Pular ▸")


func _processar_falas(delta: float) -> void:
	if _falas.is_empty():
		return
	var atual: Array = _falas[0]
	_hud.mostrar_legenda(String(atual[0]))
	_fala_tempo += delta
	if _fala_tempo >= float(atual[1]):
		_falas.pop_front()
		_fala_tempo = 0.0
		if _falas.is_empty():
			_hud.mostrar_legenda("")
			_hud.mostrar_interagir("")
			if _em_cutscene:
				_em_cutscene = false
				_ao_terminar_cutscene()


func _ao_terminar_cutscene() -> void:
	match _etapa:
		Etapa.RADIO:
			_chiado.stop()
			_etapa = Etapa.ESCOMBROS
			_marley.set("controle_ativo", true)
			_hud.definir_objetivo("Sai dos escombros.")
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
	_chiado.play()
	_hud.definir_objetivo("")
	_dizer([
		["[rádio, chiado] AMARIC: —arley? Marley! Tu tá me ouvindo?!", 3.6],
		["MARLEY: Pai? Pai, eu tô aqui... tá tudo caindo, eu não consigo—", 3.6],
		["AMARIC: Escuta. Não fica em casa. A gente teve que sair, tua mãe— [chiado]", 4.0],
		["MARLEY: Vocês tão onde? Fala de novo, tá cortando!", 3.2],
		["AMARIC: Barra dos Coqueiros. A gente achou que tu tinha... Marley, procura o Kaick e vem pra—", 4.6],
		["[a repetidora cai. Só chiado.]", 3.0],
		["MARLEY: Pai? ...Pai!", 3.0],
		["MARLEY: Tá. Tá bom. Um passo de cada vez.", 3.4],
	], true)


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
	_hud.mostrar_interagir(texto)


func _interagir() -> void:
	if _em_cutscene:
		_falas.clear()
		_hud.mostrar_legenda("")
		_hud.mostrar_interagir("")
		_em_cutscene = false
		_ao_terminar_cutscene()
		return
	match _interacao_atual:
		"escombros":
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
		_:
			if _interacao_atual.begins_with("item:"):
				_pegar_item(_interacao_atual.trim_prefix("item:"))


func _pegar_item(id: String) -> void:
	_pertences[id] = true
	var item: Node3D = _mundo.itens[id]
	item.visible = false
	if id == "mochila":
		# Mochila vai pras costas do Marley.
		C.caixa(_marley, "MochilaCostas", Vector3(0, 1.28, -0.24), Vector3(0.42, 0.55, 0.24), Color(0.2, 0.3, 0.22), false)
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
		_etapa = Etapa.PORTA
		_hud.definir_objetivo("Sai pra rua. Preciso chegar no Kaick e depois na Barra.")
		_dizer([["MARLEY: Tá bom. Rua, Kaick, Barra. Nessa ordem.", 3.4]])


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
	_processar_falas(delta)
	_atualizar_interacao()
	# Porta carregada acompanha a frente do Marley.
	if _carregando_porta:
		var frente: Vector3 = _marley.global_basis.z
		frente.y = 0.0
		frente = frente.normalized()
		_mundo.porta.global_position = _marley.global_position + frente * 0.62 + Vector3(0, -0.12, 0)
		_mundo.porta.rotation = Vector3(-0.12, _marley.rotation.y, 0.0)
	# Passos conforme a velocidade real.
	var vel: float = Vector2(_marley.velocity.x, _marley.velocity.z).length()
	if vel > 0.25 and _marley.is_on_floor():
		_passo_t -= delta * vel
		if _passo_t <= 0.0:
			_passo_t = 0.85
			_passo.pitch_scale = randf_range(0.85, 1.1)
			_passo.play()
	# Gatilhos da sequência.
	var pos: Vector3 = _marley.global_position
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
