extends Node3D
## Cena de inspeção visual do interior: não altera o fluxo da campanha.
## Use esta cena para trabalhar na casa e avaliar o personagem de perto.

const MundoScript := preload("res://scripts/mundo.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")

func _ready() -> void:
	var mundo := MundoScript.new()
	mundo.name = "MundoCasa"
	mundo.modo_foco_casa = true
	add_child(mundo)
	mundo.montar()

	_montar_marley()
	_montar_camera()


func _montar_marley() -> void:
	var ator := Node3D.new()
	ator.name = "MarleyEstudio"
	ator.position = Vector3(0.0, 0.04, -10.65)
	add_child(ator)

	var corpo: Node3D = PersonagemScript.new()
	corpo.name = "Corpo"
	ator.add_child(corpo)
	corpo.montar({
		"identidade": "marley",
		"altura": 1.9,
		"pele": Color(0.70, 0.54, 0.44),
		"camisa": Color(0.31, 0.36, 0.41),
		"calca": Color(0.24, 0.27, 0.36),
		"cabelo": Color(0.09, 0.06, 0.04),
		"olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true,
		"volume": 1.05,
		"estilo_cabelo": "social",
		"idade": 0.12,
		"etnia_afr": 0.35,
		"etnia_asi": 0.1,
		"era": "depois",
		"lod": "perto",
	})
	if corpo.has_method("definir_expressao"):
		corpo.definir_expressao("neutro")


func _montar_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "CameraEstudio"
	camera.position = Vector3(0.0, 2.55, -5.45)
	camera.fov = 52.0
	camera.near = 0.06
	camera.far = 80.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, -10.65), Vector3.UP)
	camera.current = true
