extends Node3D
## Cena de inspeção visual do interior: não altera o fluxo da campanha.
## Use o inspetor para alternar entre close do rosto e corpo inteiro.

enum Enquadramento { ROSTO, CORPO, PERFIL }

@export var enquadramento: Enquadramento = Enquadramento.CORPO
@export var exibir_luzes_de_estudio: bool = true
@export var exibir_marley: bool = true
@export var atalhos_teclado: bool = true
@export_group("Câmera")
@export_range(25.0, 70.0, 0.5) var fov_rosto: float = 36.0
@export_range(25.0, 70.0, 0.5) var fov_corpo: float = 43.0
@export_range(0.1, 2.0, 0.05) var duracao_transicao_camera: float = 0.65
@export var deslocamento_camera: Vector3 = Vector3.ZERO
@export var deslocamento_alvo: Vector3 = Vector3.ZERO
@export_group("Imagem")
@export_range(0.1, 1.5, 0.01) var energia_ambiente: float = 0.42
@export_range(0.8, 1.3, 0.01) var contraste: float = 1.08
@export_range(0.5, 1.3, 0.01) var saturacao: float = 0.92

const MundoScript := preload("res://scripts/mundo.gd")
const MarleyEstudioScene := preload("res://scenes/marley_estudio.tscn")
const LuzesEstudioScene := preload("res://scenes/luzes_estudio.tscn")

var _camera_estudio: Camera3D
var _transicao_camera: Tween


func _ready() -> void:
	var mundo := MundoScript.new()
	mundo.name = "MundoCasa"
	mundo.modo_foco_casa = true
	add_child(mundo)
	mundo.montar()

	if exibir_marley:
		_montar_marley()
	if exibir_luzes_de_estudio:
		_montar_luzes()
	# O ambiente de inspeção precisa ser aplicado DEPOIS da montagem da
	# casa, que cria o WorldEnvironment base. Assim alteramos o nó certo.
	_montar_ambiente()
	_montar_camera()


func _montar_marley() -> void:
	var ator := MarleyEstudioScene.instantiate() as Node3D
	var ponto := get_node_or_null("PontosDeEnquadramento/PontoMarley") as Marker3D
	ator.position = ponto.position if ponto != null else Vector3(0.0, 0.04, -10.65)
	add_child(ator)


func _montar_luzes() -> void:
	var luzes := LuzesEstudioScene.instantiate()
	add_child(luzes)


func _montar_camera() -> void:
	# A câmera permanece declarada na cena para inspeção no editor.
	var camera := get_node_or_null("CameraEstudio") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "CameraEstudio"
		add_child(camera)
	camera.near = 0.06
	camera.far = 80.0
	_camera_estudio = camera
	camera.current = true
	definir_enquadramento(enquadramento, false)

## Troca entre close facial e corpo inteiro durante a inspeção,
## interpolando posição, orientação e lente sem corte brusco.
func definir_enquadramento(novo: Enquadramento, animar: bool = true) -> void:
	enquadramento = novo
	if not is_instance_valid(_camera_estudio):
		return
	var pontos := get_node_or_null("PontosDeEnquadramento")
	var posicao: Vector3
	var alvo: Vector3
	var lente: float
	var nome_camera := "CameraCorpo"
	var nome_alvo := "AlvoCorpo"
	var posicao_padrao := Vector3(0.0, 2.45, -6.95)
	var alvo_padrao := Vector3(0.0, 0.96, -10.65)
	lente = fov_corpo
	match novo:
		Enquadramento.ROSTO:
			nome_camera = "CameraRosto"
			nome_alvo = "AlvoRosto"
			posicao_padrao = Vector3(0.02, 1.72, -9.25)
			alvo_padrao = Vector3(0.0, 1.62, -10.65)
			lente = fov_rosto
		Enquadramento.PERFIL:
			nome_camera = "CameraPerfil"
			nome_alvo = "AlvoPerfil"
			posicao_padrao = Vector3(1.62, 1.62, -9.32)
			alvo_padrao = Vector3(0.0, 1.48, -10.65)
			lente = fov_rosto
	var camera_marcador := pontos.get_node_or_null(nome_camera) as Marker3D if pontos != null else null
	var alvo_marcador := pontos.get_node_or_null(nome_alvo) as Marker3D if pontos != null else null
	posicao = (camera_marcador.position if camera_marcador != null else posicao_padrao) + deslocamento_camera
	alvo = (alvo_marcador.position if alvo_marcador != null else alvo_padrao) + deslocamento_alvo
	var orientacao := Basis.looking_at(alvo - posicao, Vector3.UP).get_euler()
	if not animar or not is_inside_tree() or duracao_transicao_camera <= 0.0:
		_camera_estudio.position = posicao
		_camera_estudio.rotation = orientacao
		_camera_estudio.fov = lente
		return
	if _transicao_camera != null and _transicao_camera.is_running():
		_transicao_camera.kill()
	_transicao_camera = create_tween().set_parallel(true)
	_transicao_camera.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_transicao_camera.tween_property(_camera_estudio, "position", posicao, duracao_transicao_camera)
	_transicao_camera.tween_property(_camera_estudio, "rotation", orientacao, duracao_transicao_camera)
	_transicao_camera.tween_property(_camera_estudio, "fov", lente, duracao_transicao_camera)


func alternar_enquadramento() -> void:
	match enquadramento:
		Enquadramento.ROSTO:
			definir_enquadramento(Enquadramento.CORPO)
		Enquadramento.CORPO:
			definir_enquadramento(Enquadramento.PERFIL)
		Enquadramento.PERFIL:
			definir_enquadramento(Enquadramento.ROSTO)


func _unhandled_key_input(event: InputEvent) -> void:
	if not atalhos_teclado or not (event is InputEventKey):
		return
	var tecla := event as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.keycode:
		KEY_1:
			definir_enquadramento(Enquadramento.ROSTO)
		KEY_2:
			definir_enquadramento(Enquadramento.CORPO)
		KEY_3:
			definir_enquadramento(Enquadramento.PERFIL)
		KEY_TAB:
			alternar_enquadramento()


func _montar_ambiente() -> void:
	# Fundo neutro e iluminação ambiente controlada: evita que a inspeção
	# dependa do céu/tonemapping padrão do projeto e mantém a pele legível.
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.026, 0.032, 0.043)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.58, 0.64, 0.76)
	ambiente.ambient_light_energy = energia_ambiente
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.adjustment_enabled = true
	ambiente.adjustment_brightness = 1.0
	ambiente.adjustment_contrast = contraste
	ambiente.adjustment_saturation = saturacao
	# O mundo da casa cria primeiro um WorldEnvironment próprio. Como
	# Godot só deve ter um ambiente ativo por World3D, substituir o recurso
	# no nó existente evita dois WorldEnvironment concorrentes.
	var mundo_visual := get_node_or_null("MundoCasa/Ambiente") as WorldEnvironment
	if mundo_visual == null:
		mundo_visual = WorldEnvironment.new()
		mundo_visual.name = "AmbienteInspecao"
		add_child(mundo_visual)
	mundo_visual.environment = ambiente
