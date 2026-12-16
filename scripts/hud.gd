extends CanvasLayer
## HUD mínima + analógico virtual na metade esquerda da tela.

var _toque_id := -1
var _origem := Vector2.ZERO

@onready var marley: CharacterBody3D = $"../Marley"


func _unhandled_input(event: InputEvent) -> void:
	var metade := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < metade and _toque_id == -1:
			_toque_id = event.index
			_origem = event.position
		elif not event.pressed and event.index == _toque_id:
			_toque_id = -1
			marley.direcao_analogico = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _toque_id:
		var vetor: Vector2 = (event.position - _origem) / 70.0
		marley.direcao_analogico = vetor.limit_length(1.0)
