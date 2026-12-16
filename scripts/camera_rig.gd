extends Node3D
## Câmera terceira pessoa PRÓXIMA: enquadramento do quadril pra cima,
## atrás das costas, um pouco acima dos ombros, SEM zoom manual.
## Arraste na metade direita da tela (ou botão direito do mouse).

@export var sensibilidade := 0.005
@export var altura_ancora := 1.55  # acima dos ombros do Marley (1,90m)

var _yaw := 0.0
var _pitch := -0.12
var _arrastando := false

@onready var marley: Node3D = $"../Marley"


func _ready() -> void:
	# SpringArm3D cuida da colisão da câmera com paredes (encurta suave).
	$SpringArm3D.add_excluded_object(marley.get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var metade := get_viewport().get_visible_rect().size.x * 0.5
		if event.position.x > metade:
			_girar(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		_arrastando = event.pressed
	elif event is InputEventMouseMotion and _arrastando:
		_girar(event.relative)


func _girar(relativo: Vector2) -> void:
	_yaw -= relativo.x * sensibilidade
	_pitch = clampf(_pitch - relativo.y * sensibilidade, -0.9, 0.7)


func _process(_delta: float) -> void:
	global_position = marley.global_position + Vector3.UP * altura_ancora
	rotation = Vector3(_pitch, _yaw, 0.0)
