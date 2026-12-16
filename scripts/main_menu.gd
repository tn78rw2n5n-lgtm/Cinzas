extends Node3D
## Menu limpo do farol destruído da Farolândia.
## TODO: violino melancólico suave (audio/) e folhas voando.

@onready var luz_farol: SpotLight3D = $LuzFarol


func _ready() -> void:
	$UI/BotaoIniciar.pressed.connect(_iniciar)
	$UI/BotaoOpcoes.pressed.connect(_opcoes)


func _process(delta: float) -> void:
	# Feixe do farol girando devagar sobre a cidade destruída.
	luz_farol.rotate_y(delta * 0.25)


func _iniciar() -> void:
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")


func _opcoes() -> void:
	# TODO: sensibilidade da câmera, som, dificuldade, qualidade gráfica
	# (Baixa/Média/Alta/Automática).
	pass
