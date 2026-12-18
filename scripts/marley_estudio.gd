extends Node3D
## Ator de referência do Marley para inspeção de rosto, roupa e silhueta.

const PersonagemScript := preload("res://scripts/personagem.gd")

func _ready() -> void:
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = "Corpo"
	add_child(corpo)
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
