extends CharacterBody3D
## Marley — movimento terceira pessoa. Analógico esquerdo (touch) ou WASD;
## correr após segurar a direção por 1,5s, SEM sistema de fôlego.
## Andar 1,45 m/s, correr 3,15 m/s. Ferido manca e anda mais devagar no
## começo; carregando a porta também reduz o ritmo.

const VELOCIDADE_ANDAR: float = 1.45
const VELOCIDADE_CORRER: float = 3.15
const TEMPO_PARA_CORRER: float = 1.5

var direcao_analogico: Vector2 = Vector2.ZERO  # preenchido pelo HUD touch
var controle_ativo: bool = true
var ferido: bool = true
var carregando_porta: bool = false
var personagem: Node3D  # scripts/personagem.gd (animação procedural)

var _tempo_segurando: float = 0.0
var _gravidade: float = 9.8


func _ready() -> void:
	_gravidade = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	floor_snap_length = 0.45
	safe_margin = 0.04


func _physics_process(delta: float) -> void:
	var entrada: Vector2 = direcao_analogico
	if entrada.length() < 0.1:
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if not controle_ativo:
		entrada = Vector2.ZERO
	var correndo: bool = Input.is_key_pressed(KEY_SHIFT) and controle_ativo
	if entrada.length() > 0.5:
		_tempo_segurando += delta
		if _tempo_segurando >= TEMPO_PARA_CORRER:
			correndo = true
	else:
		_tempo_segurando = 0.0
	if ferido or carregando_porta:
		correndo = false

	# Direção relativa à câmera (sem zoom, câmera sempre atrás das costas).
	var cam: Camera3D = get_viewport().get_camera_3d()
	var desejo: Vector3 = Vector3.ZERO
	if cam != null:
		var frente: Vector3 = -cam.global_basis.z
		frente.y = 0.0
		frente = frente.normalized()
		var direita: Vector3 = cam.global_basis.x
		direita.y = 0.0
		direita = direita.normalized()
		desejo = direita * entrada.x + frente * -entrada.y
		if desejo.length() > 1.0:
			desejo = desejo.normalized()

	var velocidade: float = VELOCIDADE_CORRER if correndo else VELOCIDADE_ANDAR
	if ferido:
		velocidade *= 0.72
	if carregando_porta:
		velocidade *= 0.78
	var alvo_xz: Vector3 = desejo * velocidade * clampf(entrada.length(), 0.0, 1.0)
	velocity.x = move_toward(velocity.x, alvo_xz.x, delta * 7.0)
	velocity.z = move_toward(velocity.z, alvo_xz.z, delta * 7.0)
	if not is_on_floor():
		velocity.y -= _gravidade * delta
	else:
		velocity.y = -0.5

	if desejo.length() > 0.1:
		var alvo: float = atan2(desejo.x, desejo.z)
		rotation.y = lerp_angle(rotation.y, alvo, clampf(delta * 8.0, 0.0, 1.0))

	move_and_slide()  # colisão com deslize em paredes, sem atravessar

	if personagem != null:
		var vel_xz: float = Vector2(velocity.x, velocity.z).length()
		personagem.set("velocidade_visual", vel_xz)
		personagem.set("mancando", ferido)
		personagem.set("carregando", carregando_porta)
