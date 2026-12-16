extends Node3D
## Câmera terceira pessoa PRÓXIMA: enquadramento do quadril pra cima, atrás
## das costas, um pouco acima dos ombros, SEM zoom manual. Arraste na metade
## direita da tela (ou botão direito do mouse).
## Enquadramento aprovado e INTOCADO: âncora 1,55m, braço 2,15m, FOV 46.
## O que mudou é só a colisão: o SpringArm3D varre uma ESFERA (não um raio
## fino), então a câmera não atravessa parede/canto/móvel nem entra no
## cenário pela quina; encurta rápido pra não clipar e RECUPERA suave
## (sem estalo) quando o caminho abre.

const COMPRIMENTO_BRACO: float = 2.15
const RAIO_ESFERA: float = 0.24  # volume da câmera na varredura
const COMPRIMENTO_MINIMO: float = 0.2

var altura_ancora: float = 1.55
var alvo: Node3D  # Marley

var _yaw: float = 0.0
var _pitch: float = -0.14
var _arrastando_mouse: bool = false
var _braco: SpringArm3D
var _camera: Camera3D
var _comprimento: float = COMPRIMENTO_BRACO  # comprimento suavizado atual


func montar() -> void:
	_braco = SpringArm3D.new()
	_braco.spring_length = COMPRIMENTO_BRACO
	var esfera := SphereShape3D.new()
	esfera.radius = RAIO_ESFERA
	_braco.shape = esfera
	# Com shape, quem segura a distância da parede é o raio da esfera
	# (medido no Godot 4.3: margin não soma além da esfera); margin fica
	# como folga extra caso a varredura caia pra raio.
	_braco.margin = 0.1
	_braco.collision_mask = 1  # cenário (StaticBody3D do mundo)
	add_child(_braco)
	# A câmera NÃO é filha do braço: o braço só mede (get_hit_length) e
	# quem posiciona é o _process, suavizando o comprimento. Filha do
	# braço, ela estalava de volta ao sair de perto da parede.
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.08
	_camera.far = 220.0
	_camera.position = Vector3(0.0, 0.0, _comprimento)
	add_child(_camera)
	if alvo != null:
		if alvo is CollisionObject3D:
			_braco.add_excluded_object((alvo as CollisionObject3D).get_rid())
		_yaw = alvo.rotation.y + PI
		global_position = alvo.global_position + Vector3.UP * altura_ancora
	rotation = Vector3(_pitch, _yaw, 0.0)


func definir_yaw(yaw: float) -> void:
	_yaw = yaw


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		var metade: float = get_viewport().get_visible_rect().size.x * 0.5
		if arrasto.position.x > metade:
			_girar(arrasto.relative)
	elif event is InputEventMouseButton:
		var botao := event as InputEventMouseButton
		if botao.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando_mouse = botao.pressed
	elif event is InputEventMouseMotion and _arrastando_mouse:
		var movimento := event as InputEventMouseMotion
		_girar(movimento.relative)


func _girar(relativo: Vector2) -> void:
	var sens: float = Config.sensibilidade
	_yaw -= relativo.x * sens
	_pitch = clampf(_pitch - relativo.y * sens, -0.85, 0.65)


func _process(delta: float) -> void:
	if alvo == null or _braco == null:
		return
	var destino: Vector3 = alvo.global_position + Vector3.UP * altura_ancora
	global_position = global_position.lerp(destino, clampf(delta * 14.0, 0.0, 1.0))
	rotation = Vector3(_pitch, _yaw, 0.0)
	# Colisão: encurta rápido (não clipa na parede), alonga suave
	# (recuperação sem estalo quando sai do canto).
	var desejado: float = clampf(_braco.get_hit_length(),
		COMPRIMENTO_MINIMO, COMPRIMENTO_BRACO)
	if desejado < _comprimento:
		_comprimento = move_toward(_comprimento, desejado, delta * 16.0)
	else:
		# Delta limitado: um hitch de frame não vira estalo de recuperação.
		_comprimento = lerpf(_comprimento, desejado,
			1.0 - exp(-minf(delta, 0.018) * 3.2))
	_camera.position = Vector3(0.0, 0.0, _comprimento)
