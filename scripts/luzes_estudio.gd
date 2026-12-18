extends Node3D
## Luzes de inspeção de rosto no interior. Sem sombras dinâmicas:
## mantém o custo baixo no iPhone e evita competir com a luz do cenário.

func _ready() -> void:
	_criar_luz("PreenchimentoRosto", Vector3(0.0, 2.0, -8.7),
		Color(0.78, 0.86, 1.0), 0.72, 4.2)
	_criar_luz("ReboteQuente", Vector3(-2.7, 1.8, -9.0),
		Color(1.0, 0.72, 0.52), 0.28, 3.6)
	_criar_luz("RecorteSuave", Vector3(2.8, 2.15, -12.0),
		Color(0.62, 0.74, 1.0), 0.34, 3.8)


func _criar_luz(nome: String, posicao: Vector3, cor: Color,
		energia: float, alcance: float) -> void:
	var luz := OmniLight3D.new()
	luz.name = nome
	luz.position = posicao
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.omni_attenuation = 1.35
	luz.shadow_enabled = false
	add_child(luz)
