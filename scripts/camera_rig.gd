extends Node3D
## Câmera terceira pessoa PRÓXIMA: enquadramento do quadril pra cima, atrás
## das costas, um pouco acima dos ombros, SEM zoom manual. Arraste na metade
## direita da tela (ou botão direito do mouse). SpringArm3D encurta suave
## perto de paredes — sem ver através do cenário.

var altura_ancora: float = 1.55
var alvo: Node3D  # Marley

var _yaw: float = 0.0
var _pitch: float = -0.14
var _arrastando_mouse: bool = false
var _braco: SpringArm3D
var _camera: Camera3D


func montar() -> void:
	_braco = SpringArm3D.new()
	_braco.spring_length = 2.15
	_braco.margin = 0.28
	add_child(_braco)
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.08
	_camera.far = 220.0
	_braco.add_child(_camera)
	if alvo != null:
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
	if alvo == null:
		return
	var destino: Vector3 = alvo.global_position + Vector3.UP * altura_ancora
	global_position = global_position.lerp(destino, clampf(delta * 14.0, 0.0, 1.0))
	rotation = Vector3(_pitch, _yaw, 0.0)
