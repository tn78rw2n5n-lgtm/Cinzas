extends Node3D
## Câmera terceira pessoa PRÓXIMA: enquadramento do quadril pra cima, atrás
## das costas, um pouco acima dos ombros, SEM zoom manual. Arraste na metade
## direita da tela (ou botão direito do mouse).
## Enquadramento aprovado e INTOCADO: âncora 1,55m, braço 2,15m, FOV 46.
## O que mudou é só a colisão: o SpringArm3D varre uma ESFERA (não um raio
## fino), então a câmera não atravessa parede/canto/móvel nem entra no
## cenário pela quina; encurta rápido pra não clipar e RECUPERA suave
## (sem estalo) quando o caminho abre.
##
## Robustez (print do usuário: câmera dentro da geometria da vala):
## 1) teleporte/corte de cena: a âncora NÃO desliza (lerp) através do
##    cenário — distância grande da âncora pro alvo = snap imediato;
## 2) impacto grande (girar rápido contra a parede): encurta no mesmo
##    frame, sem os ~0,27m/frame de clip do move_toward antigo;
## 3) varredura final da esfera da âncora até a posição calculada:
##    mesmo com âncora atrasada/pitch extremo, a câmera nunca é
##    posicionada dentro de geometria. Em espaço livre nada muda:
##    mesmo braço, mesma altura, mesmo FOV.

const COMPRIMENTO_BRACO: float = 2.15
const RAIO_ESFERA: float = 0.24  # volume da câmera na varredura
const COMPRIMENTO_MINIMO: float = 0.2
const SNAP_ANCORA: float = 1.2  # acima disto é teleporte/corte, não andar
const IMPACTO_IMEDIATO: float = 0.35  # encurtar mais que isto = já, sem clip

var altura_ancora: float = 1.55
var alvo: Node3D  # Marley

var _yaw: float = 0.0
var _pitch: float = -0.14
var _arrastando_mouse: bool = false
var _braco: SpringArm3D
var _camera: Camera3D
var _comprimento: float = COMPRIMENTO_BRACO  # comprimento suavizado atual
var _esfera: SphereShape3D
var _params_varredura: PhysicsShapeQueryParameters3D


func montar() -> void:
	_braco = SpringArm3D.new()
	_braco.spring_length = COMPRIMENTO_BRACO
	_esfera = SphereShape3D.new()
	_esfera.radius = RAIO_ESFERA
	_braco.shape = _esfera
	# Com shape, quem segura a distância da parede é o raio da esfera
	# (medido no Godot 4.3: margin não soma além da esfera); margin fica
	# como folga extra caso a varredura caia pra raio.
	_braco.margin = 0.1
	_braco.collision_mask = 1  # cenário (StaticBody3D do mundo)
	add_child(_braco)
	# A câmera NÃO é filha do braço: o braço só mede (get_hit_length) e
	# quem posiciona é o _process, suavizando o comprimento. Filha do
	# braço, ela estalava de volta ao sair de perto da parede.
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.near = 0.08
	_camera.far = 220.0
	_camera.position = Vector3(0.0, 0.0, _comprimento)
	add_child(_camera)
	if alvo != null:
		if alvo is CollisionObject3D:
			_braco.add_excluded_object((alvo as CollisionObject3D).get_rid())
		_yaw = alvo.rotation.y + PI
		global_position = alvo.global_position + Vector3.UP * altura_ancora
	rotation = Vector3(_pitch, _yaw, 0.0)


func definir_yaw(yaw: float) -> void:
	_yaw = yaw


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		var metade: float = get_viewport().get_visible_rect().size.x * 0.5
		if arrasto.position.x > metade:
			_girar(arrasto.relative)
	elif event is InputEventMouseButton:
		var botao := event as InputEventMouseButton
		if botao.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando_mouse = botao.pressed
	elif event is InputEventMouseMotion and _arrastando_mouse:
		var movimento := event as InputEventMouseMotion
		_girar(movimento.relative)


func _girar(relativo: Vector2) -> void:
	var sens: float = Config.sensibilidade
	_yaw -= relativo.x * sens
	_pitch = clampf(_pitch - relativo.y * sens, -0.85, 0.65)


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo) or _braco == null:
		return
	var destino: Vector3 = alvo.global_position + Vector3.UP * altura_ancora
	if global_position.distance_squared_to(destino) > SNAP_ANCORA * SNAP_ANCORA:
		# Teleporte/corte: deslizar a âncora pelo cenário punha a
		# câmera dentro da parede da vala por vários frames.
		global_position = destino
	else:
		global_position = global_position.lerp(destino, clampf(delta * 14.0, 0.0, 1.0))
	rotation = Vector3(_pitch, _yaw, 0.0)
	# Colisão: encurta rápido (não clipa na parede), alonga suave
	# (recuperação sem estalo quando sai do canto).
	var desejado: float = clampf(_braco.get_hit_length(),
		COMPRIMENTO_MINIMO, COMPRIMENTO_BRACO)
	if desejado < _comprimento - IMPACTO_IMEDIATO:
		_comprimento = desejado  # impacto: clipar é pior que o salto
	elif desejado < _comprimento:
		_comprimento = move_toward(_comprimento, desejado, delta * 16.0)
	else:
		# Delta limitado: um hitch de frame não vira estalo de recuperação.
		_comprimento = lerpf(_comprimento, desejado,
			1.0 - exp(-minf(delta, 0.018) * 3.2))
	_camera.position = Vector3(0.0, 0.0, _comprimento)
	_varredura_final()


## Última linha de defesa: varre a esfera da câmera da âncora até a
## posição final; se o caminho bate antes, puxa a câmera pra fração
## segura. Cobre âncora ainda atrasada, pitch extremo e qualquer
## divergência entre o braço e a posição suavizada. Sem obstáculo,
## não toca em nada (enquadramento idêntico).
func _varredura_final() -> void:
	var de: Vector3 = global_position
	var para: Vector3 = _camera.global_position
	var movimento: Vector3 = para - de
	if movimento.length() < 0.05:
		return
	if _params_varredura == null:
		_params_varredura = PhysicsShapeQueryParameters3D.new()
		_params_varredura.shape = _esfera
		_params_varredura.collision_mask = 1
		if alvo is CollisionObject3D:
			_params_varredura.exclude = [(alvo as CollisionObject3D).get_rid()]
	_params_varredura.transform = Transform3D(Basis.IDENTITY, de)
	_params_varredura.motion = movimento
	var fracoes: PackedFloat32Array = get_world_3d().direct_space_state \
		.cast_motion(_params_varredura)
	if fracoes.is_empty() or fracoes[0] >= 1.0:
		return
	# fracoes[0] = até onde a esfera vai sem tocar; encosta sem entrar.
	var segura: float = maxf(fracoes[0] * movimento.length(), COMPRIMENTO_MINIMO * 0.5)
	_comprimento = minf(_comprimento, segura)
	_camera.position = Vector3(0.0, 0.0, _comprimento)
