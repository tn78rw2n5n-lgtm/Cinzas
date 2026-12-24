extends Node
## Capturas da casa no prologo real (gameplay), tempos fixos.
func _ready() -> void:
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var jogo: Node = cena.instantiate()
	add_child(jogo)
	Engine.time_scale = 5.0
	var tempos: Array = [70.0, 110.0, 150.0, 190.0]
	var decorrido := 0.0
	for t: float in tempos:
		await get_tree().create_timer(t - decorrido).timeout
		decorrido = t
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute("/tmp/casa-mint-capturas")
		img.save_png("/tmp/casa-mint-capturas/casa_%03ds.png" % int(t))
		print("CAPTURA casa ", t)
	get_tree().quit(0)
