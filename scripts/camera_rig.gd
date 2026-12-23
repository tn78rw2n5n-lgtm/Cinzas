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
# Arraste (Frente AN, medido): o giro ia direto pro yaw — um evento
# coalescido de 300px girava 1,8 rad (103°) num frame só, e jitter de
# 1px passava inteiro. Agora o arraste move um ALVO e o yaw/pitch
# perseguem com amortecimento exponencial (tau~55ms): o total do
# arraste é o mesmo (sensibilidade das opções intacta), só espalha
# por ~0,15s; sem arraste, converge e para (zero drift). Micro-giro
# intencional não é comido por zona morta — é só filtrado.
const TAXA_ARRASTE: float = 18.0
# Tremor de sintomas (Frente AN): rotação visual mínima na câmera,
# lida de alvo.tremor_atual (player). No máximo (1,0): yaw 0,0032 rad
# (~0,18°), pitch 0,0024, roll 0,0016, senos lentos dessincronizados
# — mão tremendo, nunca enjoativo. Zero no padrão = rotação zero.
# É só rotação da câmera: posição/braço/colisão não mudam.
const TREMOR_YAW_MAX: float = 0.0032
const TREMOR_PITCH_MAX: float = 0.0024
const TREMOR_ROLL_MAX: float = 0.0016

var altura_ancora: float = 1.55
var alvo: Node3D  # Marley

var _yaw: float = 0.0
var _pitch: float = -0.14
var _yaw_alvo: float = 0.0
var _pitch_alvo: float = -0.14
var _tempo_tremor: float = 0.0
# Enquadramento cinematografico (dialogo/cutscene na casa): desloca
# a camera pro lado (regra dos tercos, sujeito fora do centro) com
# respiracao lenta de +-1,2 cm. Entra/sai suave; desligado = posicao
# aprovada exata. Reduzir tremor (Config) zera a respiracao.
var _cine_ativo: bool = false
var _cine_lado: float = 1.0
var _cine_peso: float = 0.0
var _tempo_cine: float = 0.0
const CINE_DESLOCAMENTO: float = 0.28
const CINE_RESPIRACAO: float = 0.012
# Teto do comodo (casa): Y de mundo que a camera nao pode passar.
# -INF = sem teto (rua). Quem monta a cena informa por comodo.
var _teto_y: float = -INF
const TETO_FOLGA: float = 0.25
var _alvo_tem_tremor: bool = false
var _alvo_conhecido: Node3D
var _arrastando_mouse: bool = false
var _braco: SpringArm3D
var _camera: Camera3D
var _comprimento: float = COMPRIMENTO_BRACO  # comprimento suavizado atual
var _esfera: SphereShape3D
var _params_varredura: PhysicsShapeQueryParameters3D
var _excluido_varredura: RID
## Contadores pra QA: varreduras de esfera feitas x evitadas em
## espaco livre assentado (cast_motion e o custo fixo do rig).
var varreduras_feitas: int = 0
var varreduras_evitadas: int = 0


func montar() -> void:
	if _braco != null:
		return  # remontar duplicava braco/camera e vazava nos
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
	_yaw_alvo = _yaw
	_pitch_alvo = _pitch
	rotation = Vector3(_pitch, _yaw, 0.0)


## Corte/teleporte/transicao cutscene->gameplay: snap do yaw atual
## E do alvo (sem giro residual), do pitch (sem deriva do arraste
## feito durante a cutscene), da ancora no alvo (sem deslizar
## atraves da parede do comodo quando o corte e curto, < 1,2 m) e
## do comprimento (recomeca no braco cheio e a colisao encurta no
## primeiro frame se precisar — nunca nasce dentro da geometria
## porque a varredura final roda antes de desenhar).
func definir_yaw(yaw: float) -> void:
	_yaw = yaw
	_yaw_alvo = yaw
	_pitch_alvo = _pitch
	_arrastando_mouse = false
	if alvo != null and is_instance_valid(alvo) and _braco != null:
		global_position = alvo.global_position \
			+ Vector3.UP * altura_ancora
		_comprimento = COMPRIMENTO_BRACO
		rotation = Vector3(_pitch, _yaw, 0.0)


## Liga/desliga o enquadramento cinematografico. `lado` -1/+1 escolhe
## de que lado o sujeito fica fora do centro. Integracao: diretor de
## cutscene/dialogo chama (true, lado) ao entrar e (false) ao sair.
func definir_enquadramento_cinematografico(ativo: bool,
		lado: float = 1.0) -> void:
	_cine_ativo = ativo
	_cine_lado = -1.0 if lado < 0.0 else 1.0


func peso_cinematografico() -> float:
	return _cine_peso


## Informa o teto do comodo atual (Y de mundo); INF/-INF limpa.
## Com teto baixo o pitch que levantaria a camera pra dentro do
## forro e limitado e a posicao final nunca passa de teto-folga.
func definir_teto(y_mundo: float) -> void:
	_teto_y = y_mundo if is_finite(y_mundo) else -INF


func _unhandled_input(event: InputEvent) -> void:
	# Durante cutscene a camera atual e a do diretor: arraste na
	# tela nao pode girar o rig escondido e devolver o gameplay
	# olhando pra parede. Sem camera montada, idem.
	if _camera == null or not _camera.current:
		_arrastando_mouse = false
		return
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
	# Sensibilidade das opções aplicada no alvo: total do arraste é
	# exatamente relativo*sens, como antes — o _process só suaviza.
	var sens: float = Config.sensibilidade
	_yaw_alvo -= relativo.x * sens
	_pitch_alvo = clampf(_pitch_alvo - relativo.y * sens, -0.85, 0.65)
	# Mantém alvo e atual na mesma volta pra lerp_angle não dar a
	# volta longa nem perder precisão após horas girando.
	var volta: float = wrapf(_yaw_alvo, -PI, PI) - _yaw_alvo
	if volta != 0.0:
		_yaw_alvo += volta
		_yaw += volta


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo) or _braco == null:
		return
	var destino: Vector3 = alvo.global_position + Vector3.UP * altura_ancora
	if global_position.distance_squared_to(destino) > SNAP_ANCORA * SNAP_ANCORA:
		# Teleporte/corte: deslizar a âncora pelo cenário punha a
		# câmera dentro da parede da vala por vários frames.
		global_position = destino
	else:
		# Exponencial (k=15,9 = mesmo passo do antigo delta*14 a
		# 60Hz): a FPS baixo a âncora alcança no mesmo tempo real,
		# sem o clamp virar snap nem a câmera atrasar em câmera lenta.
		global_position = global_position.lerp(destino,
			1.0 - exp(-delta * 15.9))
	# Arraste suavizado: yaw/pitch perseguem o alvo; epsilon fecha
	# exato (parado é parado, sem drift residual).
	if _yaw != _yaw_alvo or _pitch != _pitch_alvo:
		var peso: float = 1.0 - exp(-delta * TAXA_ARRASTE)
		_yaw = lerp_angle(_yaw, _yaw_alvo, peso)
		_pitch = lerpf(_pitch, _pitch_alvo, peso)
		if absf(angle_difference(_yaw, _yaw_alvo)) < 0.0001:
			_yaw = _yaw_alvo
		if absf(_pitch - _pitch_alvo) < 0.0001:
			_pitch = _pitch_alvo
	if _teto_y > -INF:
		# Pitch minimo (camera mais alta) que o teto permite com o
		# braco atual: altura = ancora - sin(pitch)*comprimento.
		var sobra: float = (_teto_y - TETO_FOLGA) - global_position.y
		var pitch_min: float = -asin(clampf(
			sobra / maxf(_comprimento, 0.2), -1.0, 1.0))
		_pitch = maxf(_pitch, pitch_min)
		_pitch_alvo = maxf(_pitch_alvo, pitch_min)
	rotation = Vector3(_pitch, _yaw, 0.0)
	# Peso cinematografico entra/sai em ~0,8 s, sem salto de posicao.
	var cine_alvo: float = 1.0 if _cine_ativo else 0.0
	if _cine_peso != cine_alvo:
		_cine_peso = move_toward(_cine_peso, cine_alvo, delta * 1.25)
	_tempo_cine += delta
	# Colisão: encurta rápido (não clipa na parede), alonga suave
	# (recuperação sem estalo quando sai do canto).
	var desejado: float = clampf(_braco.get_hit_length(),
		COMPRIMENTO_MINIMO, COMPRIMENTO_BRACO)
	if desejado < _comprimento - IMPACTO_IMEDIATO:
		_comprimento = desejado  # impacto: clipar é pior que o salto
	elif desejado < _comprimento:
		_comprimento = move_toward(_comprimento, desejado, delta * 16.0)
	else:
		# Delta limitado a 50ms: um hitch não vira estalo, mas a FPS
		# baixo (20-30) a recuperação anda em tempo real, sem o
		# teto antigo de 18ms deixá-la ~3x mais lenta (slow-motion).
		_comprimento = lerpf(_comprimento, desejado,
			1.0 - exp(-minf(delta, 0.05) * 3.2))
	var respiro: float = 0.0
	if _cine_peso > 0.001 and not Config.reduzir_tremor:
		respiro = sin(_tempo_cine * TAU * 0.22) * CINE_RESPIRACAO
	_camera.position = Vector3(
		CINE_DESLOCAMENTO * _cine_lado * _cine_peso,
		respiro * _cine_peso, _comprimento)
	if _teto_y > -INF and _camera.global_position.y > _teto_y - TETO_FOLGA:
		# Ultima linha: desce a camera (local Y ~ mundo Y / cos pitch)
		# em vez de entrar no forro; direcao do olhar nao muda.
		var excesso: float = _camera.global_position.y \
			- (_teto_y - TETO_FOLGA)
		_camera.position.y -= excesso / maxf(cos(_pitch), 0.5)
	_aplicar_tremor(delta)
	# Espaco livre comprovado pelo braco (hit = braco cheio) com a
	# ancora assentada no alvo: a esfera ja varreu esse caminho,
	# cast_motion de novo e custo fixo sem informacao nova. Qualquer
	# duvida (parede perto, ancora atrasada, encurtando) varre.
	if desejado >= COMPRIMENTO_BRACO - 0.001 \
			and _comprimento >= COMPRIMENTO_BRACO - 0.001 \
			and _cine_peso < 0.001 \
			and global_position.distance_squared_to(destino) < 0.0004:
		varreduras_evitadas += 1
	else:
		_varredura_final()


## Tremor visual de sintomas: só rotação local da câmera (posição e
## colisão intactas). Sem tremor, rotação exatamente zero e nenhum
## seno é calculado. has_method cacheado por alvo (sem alocação).
func _aplicar_tremor(delta: float) -> void:
	if alvo != _alvo_conhecido:
		_alvo_conhecido = alvo
		_alvo_tem_tremor = alvo != null \
			and alvo.has_method("definir_multiplicadores_sistemas")
	var tremor: float = float(alvo.get("tremor_atual")) \
		if _alvo_tem_tremor else 0.0
	if Config.reduzir_tremor:
		tremor *= 0.2  # acessibilidade: sintoma presente, sem enjoo
	if tremor < 0.001:
		if _camera.rotation != Vector3.ZERO:
			_camera.rotation = Vector3.ZERO
		return
	_tempo_tremor += delta
	var t: float = _tempo_tremor
	_camera.rotation = Vector3(
		sin(t * TAU * 2.3 + 1.7) * TREMOR_PITCH_MAX * tremor,
		sin(t * TAU * 1.7) * TREMOR_YAW_MAX * tremor,
		sin(t * TAU * 1.3 + 0.6) * TREMOR_ROLL_MAX * tremor)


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
	# Exclude acompanha o alvo atual (troca de alvo nao pode deixar
	# o corpo novo colidindo com a propria camera).
	var rid_alvo: RID = (alvo as CollisionObject3D).get_rid() \
		if alvo is CollisionObject3D else RID()
	if rid_alvo != _excluido_varredura:
		_excluido_varredura = rid_alvo
		_params_varredura.exclude = [rid_alvo] \
			if rid_alvo.is_valid() else []
	_params_varredura.transform = Transform3D(Basis.IDENTITY, de)
	_params_varredura.motion = movimento
	varreduras_feitas += 1
	var fracoes: PackedFloat32Array = get_world_3d().direct_space_state \
		.cast_motion(_params_varredura)
	if fracoes.is_empty() or fracoes[0] >= 1.0:
		return
	# fracoes[0] = até onde a esfera vai sem tocar; encosta sem entrar.
	var segura: float = maxf(fracoes[0] * movimento.length(), COMPRIMENTO_MINIMO * 0.5)
	_comprimento = minf(_comprimento, segura)
	# Mantem deslocamento cinematografico/respiro ja aplicados.
	_camera.position.z = _comprimento
