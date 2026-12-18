extends Node3D
## Luzes de inspeção facial no interior.
## Luzes sem sombras dinâmicas: custo reduzido no iPhone e catchlights visíveis.

@export_group("Intensidade do lookdev")
@export_range(0.0, 1.5, 0.01) var intensidade_principal: float = 1.0
@export_range(0.0, 1.5, 0.01) var intensidade_preenchimento: float = 1.0
@export var habilitar_catchlight: bool = true
@export_group("Intensidades por fonte")
@export_range(0.0, 1.5, 0.01) var intensidade_rebote: float = 1.0
@export_range(0.0, 1.5, 0.01) var intensidade_recorte: float = 1.0
@export_range(0.0, 1.5, 0.01) var intensidade_catchlight: float = 1.0
@export_group("Temperatura de cor")
@export var cor_principal: Color = Color(1.0, 0.88, 0.74)
@export var cor_preenchimento: Color = Color(0.76, 0.84, 1.0)
@export var cor_rebote: Color = Color(1.0, 0.70, 0.50)
@export var cor_recorte: Color = Color(0.58, 0.72, 1.0)
@export var cor_reflexo_olhos: Color = Color(1.0, 0.94, 0.82)

func _ready() -> void:
	_criar_luz_direcional()
	_criar_luz("PreenchimentoFrio", Vector3(-0.42, 1.94, -8.95),
		cor_preenchimento, 0.78 * intensidade_preenchimento, 3.8)
	_criar_luz("ReboteQuente", Vector3(0.72, 1.72, -9.05),
		cor_rebote, 0.34 * intensidade_rebote, 3.2)
	_criar_luz("RecorteSuave", Vector3(0.35, 2.12, -11.85),
		cor_recorte, 0.38 * intensidade_recorte, 3.4)
	if habilitar_catchlight:
		_criar_luz("CatchlightOlhos", Vector3(-0.12, 1.78, -9.55),
			cor_reflexo_olhos, 0.20 * intensidade_catchlight, 2.0)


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

func _criar_luz_direcional() -> void:
	# Luz principal ampla e suave: modela bochechas, nariz e gola sem
	# depender de sombras dinâmicas caras no aparelho-alvo.
	var luz := DirectionalLight3D.new()
	luz.name = "LuzPrincipalSuave"
	luz.rotation_degrees = Vector3(-32.0, -24.0, 0.0)
	luz.light_color = cor_principal
	luz.light_energy = 0.62 * intensidade_principal
	luz.shadow_enabled = false
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.angular_distance = 0.8
	add_child(luz)

