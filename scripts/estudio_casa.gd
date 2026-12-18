extends Node3D
## Cena de inspeção visual do interior: não altera o fluxo da campanha.
## Use o inspetor para alternar entre close do rosto e corpo inteiro.

enum Enquadramento { ROSTO, CORPO }

@export var enquadramento: Enquadramento = Enquadramento.CORPO
@export var exibir_luzes_de_estudio: bool = true
@export var exibir_marley: bool = true

const MundoScript := preload("res://scripts/mundo.gd")
const MarleyEstudioScene := preload("res://scenes/marley_estudio.tscn")
const LuzesEstudioScene := preload("res://scenes/luzes_estudio.tscn")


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
	_montar_camera()


func _montar_marley() -> void:
	var ator := MarleyEstudioScene.instantiate() as Node3D
	ator.position = Vector3(0.0, 0.04, -10.65)
	add_child(ator)


func _montar_luzes() -> void:
	var luzes := LuzesEstudioScene.instantiate()
	add_child(luzes)


func _montar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraEstudio"
	camera.near = 0.06
	camera.far = 80.0
	if enquadramento == Enquadramento.ROSTO:
		camera.position = Vector3(0.02, 1.72, -9.25)
		camera.fov = 36.0
		camera.look_at(Vector3(0.0, 1.62, -10.65), Vector3.UP)
	else:
		camera.position = Vector3(0.0, 2.45, -6.95)
		camera.fov = 43.0
		camera.look_at(Vector3(0.0, 0.96, -10.65), Vector3.UP)
	add_child(camera)
	camera.current = true
