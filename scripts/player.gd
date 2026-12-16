extends CharacterBody3D
## Marley — movimento em terceira pessoa.
## Analógico esquerdo (touch) ou WASD; correr após segurar 1,5s, sem fôlego.
## Corpo atual é PLACEHOLDER (cápsula de 1,90m) até o modelo 3D real.

const VELOCIDADE_ANDAR := 1.45
const VELOCIDADE_CORRER := 3.15
const TEMPO_PARA_CORRER := 1.5

var direcao_analogico := Vector2.ZERO  # preenchido pelo HUD touch
var _tempo_segurando := 0.0
var _gravidade: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _physics_process(delta: float) -> void:
	var entrada := direcao_analogico
	if entrada.length() < 0.1:
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var correndo := Input.is_key_pressed(KEY_SHIFT)
	if entrada.length() > 0.5:
		_tempo_segurando += delta
		if _tempo_segurando >= TEMPO_PARA_CORRER:
			correndo = true
	else:
		_tempo_segurando = 0.0

	# Direção relativa à câmera.
	var cam := get_viewport().get_camera_3d()
	var frente := -cam.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var direita := cam.global_basis.x
	direita.y = 0.0
	direita = direita.normalized()
	var desejo := (direita * entrada.x + frente * -entrada.y)
	if desejo.length() > 1.0:
		desejo = desejo.normalized()

	var velocidade := VELOCIDADE_CORRER if correndo else VELOCIDADE_ANDAR
	velocity.x = desejo.x * velocidade
	velocity.z = desejo.z * velocidade
	if not is_on_floor():
		velocity.y -= _gravidade * delta
	else:
		velocity.y = -0.5

	if desejo.length() > 0.1:
		var alvo := atan2(desejo.x, desejo.z)
		rotation.y = lerp_angle(rotation.y, alvo, delta * 10.0)

	move_and_slide()  # colisão com deslize em paredes, sem atravessar
