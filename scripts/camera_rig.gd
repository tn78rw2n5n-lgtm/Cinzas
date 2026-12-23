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
var _piso_y: float = INF  # chao do comodo/garagem (camera nao entra)
var _encurtamentos: int = 0
var _tam_viewport_cache: Vector2 = Vector2.ZERO
# Micro-cutscene de inspecao (foto/violao/papagaio/quadros): peso
# 0..1 com ease, foco em mundo, distancia e giro orbital. So
# apresentacao: nao trava gameplay, nao muda ancora/yaw aprovados;
# desligar devolve suave a camera de sempre. A varredura final
# continua valendo (nao atravessa parede/objeto ao aproximar).
var _insp_ativo: bool = false
var _insp_peso: float = 0.0
var _insp_foco: Vector3 = Vector3.ZERO
var _insp_distancia: float = 0.55
var _insp_giro: float = 0.0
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
# Onda 500 (426-437): andar/escada, janela do cafe, inspecao
# vertical/tamanho, pitch por contexto, postura, lead, near continuo,
# anti-bombeamento do braco, multitouch, arraste fino e foco suave.
var _limite_teto_alvo: float = -INF
var _limite_piso_alvo: float = INF
var _transicao_andar: bool = false
var _janela_ativo: bool = false
var _janela_peso: float = 0.0
var _janela_foco: Vector3 = Vector3.ZERO
var _janela_lado: float = 1.0
var _insp_pitch: float = 0.12
var _pitch_min_ctx: float = -0.85
var _pitch_max_ctx: float = 0.65
var _altura_alvo: float = 1.55
var _pos_alvo_anterior: Vector3 = Vector3.INF
var _lead: Vector3 = Vector3.ZERO
var _segura_braco_s: float = 0.0
var _toque_camera_id: int = -1
var _foco_suave: Vector3 = Vector3.ZERO
var _foco_suave_peso: float = 0.0
var _foco_suave_max: float = 0.0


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


## Piso do comodo (Y de mundo); INF limpa. Simetrico ao teto:
## pitch que abaixaria a camera pra dentro do chao/escombro e
## limitado e a posicao final nunca desce de piso+folga. Vale
## garagem/quintal/vala, onde o chao sobe em relacao a ancora.
func definir_piso(y_mundo: float) -> void:
	_piso_y = y_mundo if is_finite(y_mundo) else INF


## Limites do comodo atual de uma vez (casa maior: quarto baixo,
## garagem com teto proprio, quintal sem teto). INF/-INF = livre.
## Integracao: diretor/encenacao chama ao trocar de comodo.
func definir_limites_comodo(teto_y: float, piso_y: float) -> void:
	_transicao_andar = false
	definir_teto(teto_y)
	definir_piso(piso_y)


## Troca de alvo limpa: exclui o corpo novo da varredura (e tira o
## velho), snap da ancora (sem deslizar pela parede) e braco cheio
## (a colisao encurta no 1o frame). Atribuir `alvo` direto continua
## valendo pro montar inicial.
func definir_alvo(novo: Node3D) -> void:
	if _braco != null and alvo is CollisionObject3D \
			and alvo != novo:
		_braco.remove_excluded_object(
			(alvo as CollisionObject3D).get_rid())
	alvo = novo
	_alvo_conhecido = null
	if _braco != null and alvo is CollisionObject3D:
		_braco.add_excluded_object(
			(alvo as CollisionObject3D).get_rid())
	if alvo != null and is_instance_valid(alvo):
		global_position = alvo.global_position \
			+ Vector3.UP * altura_ancora
		_comprimento = COMPRIMENTO_BRACO


## FOV vertical p/ manter o campo horizontal aprovado (46 em
## 16:9) em telas mais estreitas (expand/janela): aspecto menor
## sobe o FOV ate 54; mais largo mantem 46 (sem distorcer).
static func fov_para_aspecto(aspecto: float) -> float:
	if aspecto <= 0.1 or aspecto >= 16.0 / 9.0:
		return 46.0
	var horiz: float = 2.0 * atan(tan(deg_to_rad(23.0)) * (16.0 / 9.0))
	return clampf(rad_to_deg(2.0 * atan(tan(horiz * 0.5) / aspecto)),
		46.0, 54.0)


## Liga/desliga a inspecao de objeto. Integracao (gameplay/
## encenacao): ao interagir com foto/violao/papagaio/quadro,
## definir_inspecao(true, posicao_global_do_objeto, 0.55) +
## hud.definir_inspecao("Foto da familia") + Visual.luz_destaque;
## devolver/pular = definir_inspecao(false) + hud.definir_inspecao("").
## Girar: hud sinal inspecao_girar -> girar_inspecao(0.6).
func definir_inspecao(ativo: bool, foco_global: Vector3 = Vector3.ZERO,
		distancia: float = 0.55) -> void:
	_insp_ativo = ativo
	if ativo:
		_insp_foco = foco_global
		_insp_distancia = clampf(distancia, 0.3, 1.2)
		_insp_giro = 0.0
		_insp_pitch = 0.12


func girar_inspecao(delta_yaw: float) -> void:
	if _insp_ativo:
		_insp_giro = wrapf(_insp_giro + delta_yaw, -PI, PI)


func peso_inspecao() -> float:
	return _insp_peso


## Diagnostico p/ QA/debug (sem efeito colateral).
func estado_camera() -> Dictionary:
	return {"comprimento": _comprimento, "yaw": _yaw,
		"pitch": _pitch, "teto_y": _teto_y, "piso_y": _piso_y,
		"cine_peso": _cine_peso, "encurtamentos": _encurtamentos,
		"varreduras_feitas": varreduras_feitas,
		"varreduras_evitadas": varreduras_evitadas,
		"near": _camera.near if _camera != null else 0.0,
		"far": _camera.far if _camera != null else 0.0,
		"fov": _camera.fov if _camera != null else 0.0,
		"inspecao_peso": _insp_peso, "janela_peso": _janela_peso,
		"altura_ancora": altura_ancora, "lead": _lead,
		"foco_suave_peso": _foco_suave_peso}


## 426: troca de andar/escada da casa de 2 andares: teto/piso
## deslizam em ~0,6s em vez de estalar na soleira da escada (o
## limite instantaneo antigo cortava o pitch de uma vez ao cruzar
## o patamar). definir_limites_comodo continua instantaneo.
func definir_andar(teto_y: float, piso_y: float) -> void:
	_limite_teto_alvo = teto_y if is_finite(teto_y) else -INF
	_limite_piso_alvo = piso_y if is_finite(piso_y) else INF
	_transicao_andar = true


## 427: enquadramento da janela do cafe (2o andar, pos-janta):
## camera recua pro lado/altura de quem observa a Farolandia de
## cima, olhar mistura pro foco distante (farol/rua) e o braco
## aprovado nao muda (sem zoom manual). Desligar devolve exato.
func definir_janela(ativo: bool, foco_global: Vector3 = Vector3.ZERO,
		lado: float = 1.0) -> void:
	_janela_ativo = ativo
	if ativo:
		_janela_foco = foco_global
		_janela_lado = -1.0 if lado < 0.0 else 1.0


func peso_janela() -> float:
	return _janela_peso


## 428: inspecao tambem inclina (ver o verso da foto / tampo do
## violao / topo da gaiola): pitch orbital limitado, sem virar.
func girar_inspecao_vertical(delta_pitch: float) -> void:
	if _insp_ativo:
		_insp_pitch = clampf(_insp_pitch + delta_pitch, -0.55, 0.75)


## 429: distancia de inspecao pelo TAMANHO do objeto: foto pequena
## chega perto (0,38m), violao/papagaio recuam (ate 1,05m) sem
## cortar a peca no quadro. Raio em metros do objeto.
func definir_inspecao_tamanho(raio_objeto_m: float) -> float:
	_insp_distancia = clampf(0.34 + maxf(raio_objeto_m, 0.0) * 2.4,
		0.36, 1.05)
	return _insp_distancia


## 430: limites de pitch por contexto (escada: olhar degrau sem
## enfiar a camera no teto; janela: nao olhar pro chao). Padrao =
## faixa aprovada de sempre; (INF,-INF) restaura.
func definir_limites_pitch(minimo: float, maximo: float) -> void:
	if not is_finite(minimo) or not is_finite(maximo):
		_pitch_min_ctx = -0.85
		_pitch_max_ctx = 0.65
		return
	_pitch_min_ctx = clampf(minf(minimo, maximo), -0.85, 0.65)
	_pitch_max_ctx = clampf(maxf(minimo, maximo), -0.85, 0.65)
	_pitch_alvo = clampf(_pitch_alvo, _pitch_min_ctx, _pitch_max_ctx)


## 431: altura da ancora por postura (sofa/mesa sentado, agachado
## examinando, em pe aprovado 1,55): desliza, nao teleporta.
func definir_postura(postura: String) -> float:
	match postura:
		"sentado":
			_altura_alvo = 1.08
		"agachado":
			_altura_alvo = 1.24
		_:
			_altura_alvo = 1.55
	return _altura_alvo


## 433: near CONTINUO pelo comprimento do braco (antes binario
## 0,03/0,08 estalava a profundidade ao cruzar 0,6m na porta).
static func near_para_comprimento(comprimento: float) -> float:
	return lerpf(0.03, 0.08,
		smoothstep(0.5, 1.2, clampf(comprimento, 0.2, 2.15)))


## 437: foco suave de conversa: olhar mistura pro interlocutor sem
## mover a camera nem roubar o arraste (peso maximo 0..0,65).
func definir_foco_suave(foco_global: Vector3, peso_max: float) -> void:
	_foco_suave = foco_global
	_foco_suave_max = clampf(peso_max, 0.0, 0.65)


func _unhandled_input(event: InputEvent) -> void:
	# Durante cutscene a camera atual e a do diretor: arraste na
	# tela nao pode girar o rig escondido e devolver o gameplay
	# olhando pra parede. Sem camera montada, idem.
	if _camera == null or not _camera.current:
		_arrastando_mouse = false
		return
	# 435: multitouch dono unico: o 1o dedo do lado da camera manda;
	# segundo dedo (analogico escorregando p/ direita) nao gira junto
	# nem rouba o giro no meio do gesto. Canhoto inverte o lado.
	var canhoto: bool = "analogico_canhoto" in Config \
		and bool(Config.get("analogico_canhoto"))
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		var metade_t: float = get_viewport().get_visible_rect().size.x * 0.5
		var lado_camera: bool = toque.position.x < metade_t \
			if canhoto else toque.position.x > metade_t
		if toque.pressed and lado_camera and _toque_camera_id == -1:
			_toque_camera_id = toque.index
		elif not toque.pressed and toque.index == _toque_camera_id:
			_toque_camera_id = -1
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		var metade: float = get_viewport().get_visible_rect().size.x * 0.5
		var no_lado: bool = arrasto.position.x < metade \
			if canhoto else arrasto.position.x > metade
		if no_lado and (_toque_camera_id == -1 \
				or arrasto.index == _toque_camera_id):
			_toque_camera_id = arrasto.index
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
	# Curva de arraste: gesto rapido/longo gira ate 1,6x (virar pra
	# tras sem 3 arrastes); gesto curto mantem a sensibilidade exata
	# das opcoes (precisao no close da casa nao muda).
	var fator: float = 1.0 + clampf(
		(relativo.length() - 18.0) / 120.0, 0.0, 0.6)
	var sinal_y: float = -1.0 if Config.inverter_camera_y else 1.0
	# 436: arraste fino em inspecao/janela (girar a foto nao pode
	# varrer 90 graus com o gesto de virar o corpo).
	var fino: float = 0.45 if (_insp_ativo or _janela_ativo) else 1.0
	_yaw_alvo -= relativo.x * sens * fator * fino
	_pitch_alvo = clampf(
		_pitch_alvo - sinal_y * relativo.y * sens * fator * fino,
		_pitch_min_ctx, _pitch_max_ctx)
	# Mantém alvo e atual na mesma volta pra lerp_angle não dar a
	# volta longa nem perder precisão após horas girando.
	var volta: float = wrapf(_yaw_alvo, -PI, PI) - _yaw_alvo
	if volta != 0.0:
		_yaw_alvo += volta
		_yaw += volta


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo) or _braco == null:
		return
	# 426: limites do andar deslizam (escada/patamar sem estalo).
	if _transicao_andar:
		var passo: float = delta * 4.5
		_teto_y = move_toward(_teto_y, _limite_teto_alvo, passo) \
			if is_finite(_teto_y) and is_finite(_limite_teto_alvo) \
			else _limite_teto_alvo
		_piso_y = move_toward(_piso_y, _limite_piso_alvo, passo) \
			if is_finite(_piso_y) and is_finite(_limite_piso_alvo) \
			else _limite_piso_alvo
		if _teto_y == _limite_teto_alvo \
				and _piso_y == _limite_piso_alvo:
			_transicao_andar = false
	# 431: postura desliza a ancora (sentar no sofa nao salta).
	altura_ancora = move_toward(altura_ancora, _altura_alvo,
		delta * 1.6)
	# 432: lead horizontal limitado (correr nao deixa a camera
	# atrasada; parado o lead zera, enquadramento aprovado exato).
	if _pos_alvo_anterior != Vector3.INF and delta > 0.001:
		var vel: Vector3 = (alvo.global_position \
			- _pos_alvo_anterior) / delta
		vel.y = 0.0
		var lead_alvo: Vector3 = (vel * 0.055).limit_length(0.18) \
			if vel.length() < 8.0 else Vector3.ZERO
		_lead = _lead.lerp(lead_alvo, 1.0 - exp(-delta * 6.0))
		if lead_alvo == Vector3.ZERO and _lead.length() < 0.002:
			_lead = Vector3.ZERO
	_pos_alvo_anterior = alvo.global_position
	var destino: Vector3 = alvo.global_position + _lead \
		+ Vector3.UP * altura_ancora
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
		var suav: float = clampf(float(Config.get("camera_suavidade")),
			0.7, 1.4) if "camera_suavidade" in Config else 1.0
		var peso: float = 1.0 - exp(-delta * TAXA_ARRASTE / suav)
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
	if _piso_y < INF:
		var sobra_piso: float = global_position.y - (_piso_y + TETO_FOLGA)
		var pitch_max: float = asin(clampf(
			sobra_piso / maxf(_comprimento, 0.2), -1.0, 1.0))
		_pitch = minf(_pitch, pitch_max)
		_pitch_alvo = minf(_pitch_alvo, pitch_max)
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
	if desejado < _comprimento - 0.01:
		_encurtamentos += 1
	if desejado < _comprimento - 0.01:
		_segura_braco_s = 0.25  # 434: segura antes de alongar
	else:
		_segura_braco_s = maxf(_segura_braco_s - delta, 0.0)
	if desejado < _comprimento - IMPACTO_IMEDIATO:
		_comprimento = desejado  # impacto: clipar é pior que o salto
	elif desejado < _comprimento:
		_comprimento = move_toward(_comprimento, desejado, delta * 16.0)
	elif _segura_braco_s > 0.0:
		pass  # batente de porta: nao bombeia alonga/encurta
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
	# 427: janela do cafe entra/sai em ~1,4s (contemplacao, nao
	# corte): desloca lado/altura e o olhar mistura pro foco.
	var janela_alvo: float = 1.0 if _janela_ativo else 0.0
	if _janela_peso != janela_alvo:
		_janela_peso = move_toward(_janela_peso, janela_alvo,
			delta / 1.4)
	if _janela_peso > 0.001:
		var tj: float = _janela_peso * _janela_peso \
			* (3.0 - 2.0 * _janela_peso)
		_camera.position.x += 0.34 * _janela_lado * tj
		_camera.position.y += 0.16 * tj
	if _teto_y > -INF and _camera.global_position.y > _teto_y - TETO_FOLGA:
		# Ultima linha: desce a camera (local Y ~ mundo Y / cos pitch)
		# em vez de entrar no forro; direcao do olhar nao muda.
		var excesso: float = _camera.global_position.y \
			- (_teto_y - TETO_FOLGA)
		_camera.position.y -= excesso / maxf(cos(_pitch), 0.5)
	if _piso_y < INF and _camera.global_position.y < _piso_y + TETO_FOLGA:
		var falta: float = (_piso_y + TETO_FOLGA) \
			- _camera.global_position.y
		_camera.position.y += falta / maxf(cos(_pitch), 0.5)
	# Near adaptativo: braco encurtado contra parede = camera a
	# centimetros da geometria; near 0,08 cortava parede/rosto no
	# close. Perto encurta o near (profundidade ainda ok: far curto
	# por qualidade compensa), longe volta ao aprovado.
	var near_alvo: float = near_para_comprimento(_comprimento)
	if not is_equal_approx(_camera.near, near_alvo):
		_camera.near = near_alvo
	# Far por qualidade: Baixa nao desenha alem da neblina (150m
	# cobre rua/farol); Alta mantem o fundo. Menos profundidade =
	# menos overdraw de predio distante no tile GPU.
	var far_alvo: float = [150.0, 190.0, 230.0][Config.nivel_atual()]
	if not is_equal_approx(_camera.far, far_alvo):
		_camera.far = far_alvo
	# FOV por aspecto (so quando a janela muda de tamanho).
	var tam_vp: Vector2 = get_viewport().get_visible_rect().size
	if tam_vp != _tam_viewport_cache and tam_vp.y > 0.0:
		_tam_viewport_cache = tam_vp
		_camera.fov = fov_para_aspecto(tam_vp.x / tam_vp.y)
	_aplicar_tremor(delta)
	# Inspecao: peso entra/sai em ~0,9s com smoothstep; posicao
	# mistura da aprovada pra perto do foco (orbita pelo giro) e o
	# olhar mistura pro objeto. Peso 0 = camera aprovada exata.
	var insp_alvo: float = 1.0 if _insp_ativo else 0.0
	if _insp_peso != insp_alvo:
		_insp_peso = move_toward(_insp_peso, insp_alvo, delta / 0.9)
	if _insp_peso > 0.001:
		var t_insp: float = _insp_peso * _insp_peso \
			* (3.0 - 2.0 * _insp_peso)
		var foco_local: Vector3 = to_local(_insp_foco)
		var recuo := Vector3(sin(_insp_giro) * cos(_insp_pitch),
			sin(_insp_pitch),
			cos(_insp_giro) * cos(_insp_pitch)) * _insp_distancia
		var pos_insp: Vector3 = foco_local + recuo
		_camera.position = _camera.position.lerp(pos_insp, t_insp)
		var dir_olhar: Vector3 = _insp_foco - _camera.global_position
		if dir_olhar.length() > 0.01:
			var base_alvo := Basis.looking_at(
				dir_olhar.normalized(), Vector3.UP)
			var gt: Transform3D = _camera.global_transform
			gt.basis = gt.basis.slerp(base_alvo, t_insp)
			_camera.global_transform = gt
	if _janela_peso > 0.001 and _insp_peso < 0.001:
		var tj2: float = _janela_peso * _janela_peso \
			* (3.0 - 2.0 * _janela_peso)
		var dir_j: Vector3 = _janela_foco - _camera.global_position
		if dir_j.length() > 0.05:
			var gt_j: Transform3D = _camera.global_transform
			gt_j.basis = gt_j.basis.slerp(Basis.looking_at(
				dir_j.normalized(), Vector3.UP), tj2 * 0.85)
			_camera.global_transform = gt_j
	# 437: foco suave de conversa (so olhar, peso limitado).
	_foco_suave_peso = move_toward(_foco_suave_peso,
		_foco_suave_max, delta * 1.8)
	if _foco_suave_peso > 0.001 and _insp_peso < 0.001 \
			and _janela_peso < 0.001:
		var dir_f: Vector3 = _foco_suave - _camera.global_position
		if dir_f.length() > 0.05:
			var gt_f: Transform3D = _camera.global_transform
			gt_f.basis = gt_f.basis.slerp(Basis.looking_at(
				dir_f.normalized(), Vector3.UP), _foco_suave_peso)
			_camera.global_transform = gt_f
	# Espaco livre comprovado pelo braco (hit = braco cheio) com a
	# ancora assentada no alvo: a esfera ja varreu esse caminho,
	# cast_motion de novo e custo fixo sem informacao nova. Qualquer
	# duvida (parede perto, ancora atrasada, encurtando) varre.
	if desejado >= COMPRIMENTO_BRACO - 0.001 \
			and _comprimento >= COMPRIMENTO_BRACO - 0.001 \
			and _cine_peso < 0.001 and _janela_peso < 0.001 \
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
	# Escala x/y junto: so encurtar z deixava o deslocamento
	# cinematografico lateral dentro da parede do lado.
	var fracao: float = segura / maxf(movimento.length(), 0.001)
	_camera.position.x *= fracao
	_camera.position.y *= fracao
	_camera.position.z = _comprimento
