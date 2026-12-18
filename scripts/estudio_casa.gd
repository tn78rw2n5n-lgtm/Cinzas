extends Node3D
## Cena de inspeção visual do interior: não altera o fluxo da campanha.
## Use esta cena para trabalhar na casa e avaliar o personagem de perto.

const MundoScript := preload("res://scripts/mundo.gd")
const MarleyEstudioScene := preload("res://scenes/marley_estudio.tscn")
const LuzesEstudioScene := preload("res://scenes/luzes_estudio.tscn")

func _ready() -> void:
	var mundo := MundoScript.new()
	mundo.name = "MundoCasa"
	mundo.modo_foco_casa = true
	add_child(mundo)
	mundo.montar()

	_montar_marley()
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
	camera.position = Vector3(0.02, 1.72, -9.25)
	camera.fov = 36.0
	camera.near = 0.06
	camera.far = 80.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.62, -10.65), Vector3.UP)
	camera.current = true
