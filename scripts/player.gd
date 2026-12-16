extends CharacterBody3D
## Marley — movimento terceira pessoa + física corrigida + escalada (climb).
## Analógico esquerdo (touch) ou WASD; correr após segurar a direção por
## 1,5s, SEM sistema de fôlego. Andar 1,45 m/s, correr 3,15 m/s. Ferido
## manca e anda mais devagar; carregando a porta também reduz o ritmo.
## Frente do personagem = +Z. Origem do corpo = pés (cápsula r=0,34 h=1,9).
##
## Física: move_and_slide subdividido (sem tunneling correndo/caindo),
## deslize em parede/canto sem prender, floor snap, step-up automático só
## até ~0,36m (degrau/meio-fio/rampa baixa) com teto livre verificado —
## nunca sobe de móvel pra dentro do teto. Obstáculo maior vira escalada
## via detectar_escalada()/iniciar_escalada() (o gameplay mostra o
## "Interagir" quando possivel=true e chama iniciar_escalada() no toque).
## Teto baixo que cabe agachado: agacha sozinho (agachado_forcado).

signal escalada_iniciada(tipo: String)
signal escalada_terminada(tipo: String)
signal escalada_evento(nome: String)  # "maos", "pe", "pouso" — pro áudio
signal pousou(forca: float)  # queda aterrissada (m/s), pro áudio/pose

const VELOCIDADE_ANDAR: float = 1.45
const VELOCIDADE_CORRER: float = 3.15
const TEMPO_PARA_CORRER: float = 1.5

const ALTURA_DEGRAU_MAX: float = 0.36  # step-up automático até aqui
const ALTURA_AGACHADO: float = 1.28
const VELOCIDADE_QUEDA_MAX: float = 14.0
const DESLOCAMENTO_MAX_SUBSTEP: float = 0.055  # m por substep de física

# Faixas de escalada por altura do topo acima dos pés.
const ESCALADA_PEQUENO_MAX: float = 0.65
const ESCALADA_MEDIO_MAX: float = 1.15
const ESCALADA_GRANDE_MAX: float = 1.78
const DURACAO_ESCALADA: Dictionary = {"pequeno": 0.55, "medio": 0.95, "grande": 1.45}
# Quanto os pés ficam abaixo do topo na fase de apoio (mãos segurando).
const APOIO_ABAIXO_DO_TOPO: Dictionary = {"pequeno": 0.18, "medio": 0.5, "grande": 0.9}

var direcao_analogico: Vector2 = Vector2.ZERO  # preenchido pelo HUD touch
var controle_ativo: bool = true
var ferido: bool = true
var carregando_porta: bool = false
var personagem: Node3D  # scripts/personagem.gd (animação procedural)
var escalando: bool = false  # somente leitura (root motion em andamento)
var agachado_forcado: bool = false  # somente leitura (teto baixo)
var correndo: bool = false  # somente leitura

var _tempo_segurando: float = 0.0
var _gravidade: float = 9.8
var _estava_no_chao: bool = false
var _velocidade_queda: float = 0.0
var _y_anterior: float = 0.0
var _suave_y: float = 0.0  # suavização visual de degrau (personagem.position.y)

# Cápsula (filho CollisionShape3D é adicionado pelo gameplay DEPOIS do
# _ready, então a busca é preguiçosa e a forma é duplicada uma vez).
var _colisao: CollisionShape3D
var _altura_em_pe: float = 1.9
var _altura_atual: float = 0.0
var _raio: float = 0.34
var _formas_query: Dictionary = {}  # altura -> CapsuleShape3D encolhida
var _nos_definimos_agachado: bool = false

# Estado da escalada.
var _esc_tipo: String = ""
var _esc_tempo: float = 0.0
var _esc_duracao: float = 1.0
var _esc_chaves: Array = []  # [[t01, Vector3], ...] root motion
var _esc_destino: Vector3 = Vector3.ZERO
var _esc_yaw_alvo: float = 0.0
var _esc_eventos: Dictionary = {}

# Cache curto da detecção (gameplay pode chamar todo frame pro prompt).
var _cache_escalada: Dictionary = {}
var _cache_ms: int = -1000
var _cache_pos: Vector3 = Vector3.INF
var _cache_yaw: float = 0.0


func _ready() -> void:
	_gravidade = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	floor_snap_length = 0.4  # desce escada/rampa colado, sem flutuar
	safe_margin = 0.015  # encosta sem tremer, afundar ou flutuar
	floor_max_angle = deg_to_rad(52.0)  # rampa até ~52° é chão; mais = parede
	floor_block_on_wall = true  # não "escala" parede deslizando
	floor_stop_on_slope = true  # parado em rampa não escorrega
	wall_min_slide_angle = deg_to_rad(10.0)
	max_slides = 6  # canto com duas paredes resolve sem prender
	_y_anterior = global_position.y


# ------------------------------------------------------------------ frente
func _frente() -> Vector3:
	var f: Vector3 = global_basis.z  # frente do personagem é +Z
	f.y = 0.0
	if f.length() < 0.001:
		return Vector3(0.0, 0.0, 1.0)
	return f.normalized()


func _forma_colisao() -> CollisionShape3D:
	if _colisao != null:
		return _colisao
	for filho: Node in get_children():
		var cs := filho as CollisionShape3D
		if cs != null and cs.shape is CapsuleShape3D:
			cs.shape = cs.shape.duplicate()  # não mutar recurso compartilhado
			_colisao = cs
			var cap := cs.shape as CapsuleShape3D
			_altura_em_pe = cap.height
			_altura_atual = cap.height
			_raio = cap.radius
			return _colisao
	return null


func _forma_query(altura: float) -> CapsuleShape3D:
	# Cápsula de consulta levemente encolhida: encostar não conta como bater.
	var chave: float = snappedf(altura, 0.01)
	if not _formas_query.has(chave):
		var cap := CapsuleShape3D.new()
		cap.radius = maxf(_raio - 0.02, 0.1)
		cap.height = maxf(altura, cap.radius * 2.0)
		_formas_query[chave] = cap
	return _formas_query[chave]


## A cápsula (em pé ou agachada) cabe com os pés em `pes` sem bater em nada?
func _capsula_livre(pes: Vector3, altura: float) -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _forma_query(altura)
	# +0,03: pés exatamente sobre a superfície não é colisão.
	params.transform = Transform3D(Basis.IDENTITY, pes + Vector3.UP * (altura * 0.5 + 0.03))
	params.collision_mask = collision_mask
	params.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


# ---------------------------------------------------------------- escalada
## Detecta obstáculo escalável à frente. Retorna sempre o mesmo formato:
## {possivel, tipo: "pequeno|medio|grande", altura, topo, destino,
##  profundidade}. Chamar a cada ~0,1s (ou todo frame: há cache de 90ms).
func detectar_escalada() -> Dictionary:
	var agora: int = Time.get_ticks_msec()
	if agora - _cache_ms < 90 and global_position.distance_to(_cache_pos) < 0.03 \
			and absf(angle_difference(rotation.y, _cache_yaw)) < 0.03 \
			and not _cache_escalada.is_empty():
		return _cache_escalada
	var resultado: Dictionary = _detectar_escalada()
	_cache_escalada = resultado
	_cache_ms = agora
	_cache_pos = global_position
	_cache_yaw = rotation.y
	return resultado


func _detectar_escalada() -> Dictionary:
	var vazio: Dictionary = {"possivel": false, "tipo": "", "altura": 0.0,
		"topo": Vector3.ZERO, "destino": Vector3.ZERO, "profundidade": 0.0}
	if escalando or carregando_porta or agachado_forcado or not is_on_floor():
		return vazio
	_forma_colisao()
	var frente: Vector3 = _frente()
	var pes: Vector3 = global_position
	var espaco: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state

	# 1) Face do obstáculo: raios horizontais em várias alturas. Raios
	#    altos primeiro (parede atrás de meio-fio não é confundida); o
	#    raio baixo só entra se nada mais alto bater (obstáculo pequeno).
	var face_dist: float = INF
	for altura_raio: float in [0.55, 0.9, 1.25, 1.6, 0.32]:
		var de: Vector3 = pes + Vector3.UP * altura_raio
		var query := PhysicsRayQueryParameters3D.create(de, de + frente * 0.95)
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(query)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit["normal"]
		if normal.y > 0.55 or normal.dot(frente) > -0.45:
			continue  # rampa/chão ou face de lado: não é obstáculo de frente
		var dist: float = de.distance_to(hit["position"])
		if altura_raio > 0.4:
			face_dist = minf(face_dist, dist)
		elif face_dist == INF:
			face_dist = dist
	if face_dist == INF:
		return vazio

	# 2) Topo e profundidade: raios pra baixo além da face, até a
	#    superfície cair (borda de trás) ou acabar o alcance.
	var topo_y: float = -INF
	var profundidade: float = 0.0
	var chao_alem_y: float = -INF
	var d: float = 0.06
	while d <= 1.45:
		var ponto: Vector3 = pes + frente * (face_dist + d)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(ponto.x, pes.y + 2.3, ponto.z),
			Vector3(ponto.x, pes.y - 1.6, ponto.z))
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit: Dictionary = espaco.intersect_ray(query)
		var normal_topo: Vector3 = hit.get("normal", Vector3.ZERO)
		if hit.is_empty() or normal_topo.y < 0.65:
			break  # vão ou encosta atrás do topo
		var pos_hit: Vector3 = hit["position"]
		var y: float = pos_hit.y
		if topo_y == -INF:
			topo_y = y
			profundidade = d
		elif absf(y - topo_y) < 0.18:
			profundidade = d
		else:
			chao_alem_y = y  # chão do outro lado (pra vault pequeno)
			break
		d += 0.09
	if topo_y == -INF:
		return vazio
	profundidade += 0.09  # borda real fica entre o último raio e o próximo
	var altura: float = topo_y - pes.y
	vazio["altura"] = altura
	vazio["profundidade"] = profundidade
	var topo: Vector3 = pes + frente * (face_dist + 0.05)
	topo.y = topo_y
	vazio["topo"] = topo
	if altura <= ALTURA_DEGRAU_MAX + 0.01:
		return vazio  # degrau: step-up automático resolve, sem prompt
	var tipo: String
	if altura <= ESCALADA_PEQUENO_MAX:
		tipo = "pequeno"
	elif altura <= ESCALADA_MEDIO_MAX:
		tipo = "medio"
	elif altura <= ESCALADA_GRANDE_MAX:
		tipo = "grande"
	else:
		return vazio  # alto demais pra puxar com os braços

	# 3) Destino: em cima se houver profundidade; vault pro outro lado
	#    só no pequeno (muro baixo fino). Tenta recuar se parede atrás
	#    apertar o espaço de pouso.
	var candidatos: Array[Vector3] = []
	var sobre_topo: bool = true
	if profundidade >= 0.52:
		for avanco: float in [clampf(profundidade * 0.5, 0.34, 0.62), 0.36, 0.3]:
			var c: Vector3 = pes + frente * (face_dist + avanco)
			c.y = topo_y
			candidatos.append(c)
	elif tipo == "pequeno" and chao_alem_y > -INF \
			and topo_y - chao_alem_y <= 1.3 and chao_alem_y >= pes.y - 0.6:
		sobre_topo = false
		for avanco: float in [profundidade + 0.44, profundidade + 0.6]:
			var c: Vector3 = pes + frente * (face_dist + avanco)
			c.y = chao_alem_y
			candidatos.append(c)
	elif profundidade >= 0.26:
		var c: Vector3 = pes + frente * (face_dist + profundidade * 0.5)
		c.y = topo_y
		candidatos.append(c)
	else:
		return vazio  # topo fino demais pra pousar e sem vault possível

	# 4) Espaço livre: em cima do obstáculo (apex) e no destino. Teto
	#    baixo sobre a mesa/muro = não escala pra dentro do teto.
	var apex: Vector3 = pes + frente * (face_dist + minf(profundidade * 0.5, 0.3))
	apex.y = topo_y
	if not _capsula_livre(apex, _altura_em_pe):
		return vazio
	for destino: Vector3 in candidatos:
		if _capsula_livre(destino, _altura_em_pe):
			return {"possivel": true, "tipo": tipo, "altura": altura,
				"topo": topo, "destino": destino, "profundidade": profundidade,
				"sobre_topo": sobre_topo}
	return vazio


## Começa a escalada detectada. false se não houver (ou carregando porta).
## Ferido escala, só mais devagar (duração x1,35).
func iniciar_escalada() -> bool:
	if escalando or carregando_porta:
		return false
	var det: Dictionary = _detectar_escalada()  # fresco, sem cache
	if not bool(det["possivel"]):
		return false
	var tipo: String = det["tipo"]
	var topo: Vector3 = det["topo"]
	var destino: Vector3 = det["destino"]
	var frente: Vector3 = _frente()
	var pos0: Vector3 = global_position
	var antecipacao: Vector3 = pos0 + frente * 0.07 + Vector3.DOWN * 0.045
	# Apoio: mãos no topo, corpo encostado na face, pés abaixo do topo.
	var recuo_apoio: float = {"pequeno": -0.05, "medio": 0.22, "grande": 0.3}[tipo]
	var apoio: Vector3 = topo - frente * recuo_apoio
	apoio.y = maxf(topo.y - float(APOIO_ABAIXO_DO_TOPO[tipo]), pos0.y + 0.04)
	# Sobre: já transferiu o peso pra cima do obstáculo.
	var sobre: Vector3
	if bool(det.get("sobre_topo", true)):
		sobre = destino + Vector3.UP * 0.04
	else:
		sobre = topo + frente * (float(det["profundidade"]) * 0.5)
		sobre.y = topo.y + 0.05
	var pouso: Vector3 = destino + Vector3.DOWN * 0.025  # absorção
	_esc_chaves = [[0.0, pos0], [0.16, antecipacao], [0.46, apoio],
		[0.72, sobre], [0.9, pouso], [1.0, destino]]
	_esc_tipo = tipo
	_esc_destino = destino
	_esc_tempo = 0.0
	_esc_duracao = float(DURACAO_ESCALADA[tipo]) * (1.35 if ferido else 1.0)
	_esc_yaw_alvo = atan2(frente.x, frente.z)
	_esc_eventos = {"maos": false, "pe": false, "pouso": false}
	escalando = true
	velocity = Vector3.ZERO
	_tempo_segurando = 0.0  # não sai correndo ao pousar
	_suave_y = 0.0
	_cache_ms = -1000
	escalada_iniciada.emit(tipo)
	return true


func _processar_escalada(delta: float) -> void:
	_esc_tempo += delta
	var t01: float = clampf(_esc_tempo / _esc_duracao, 0.0, 1.0)
	# Root motion suave entre chaves (antecipação→apoio→transferência→pouso).
	for i: int in range(_esc_chaves.size() - 1):
		var t0: float = _esc_chaves[i][0]
		var t1: float = _esc_chaves[i + 1][0]
		if t01 <= t1 or i == _esc_chaves.size() - 2:
			var s: float = clampf((t01 - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
			s = s * s * (3.0 - 2.0 * s)  # smoothstep
			var de: Vector3 = _esc_chaves[i][1]
			var para: Vector3 = _esc_chaves[i + 1][1]
			global_position = de.lerp(para, s)
			break
	rotation.y = lerp_angle(rotation.y, _esc_yaw_alvo, clampf(delta * 10.0, 0.0, 1.0))
	velocity = Vector3.ZERO
	if personagem != null and personagem.has_method("definir_escalada"):
		personagem.call("definir_escalada", _esc_tipo, t01)
	for nome: String in _esc_eventos:
		var limiar: float = {"maos": 0.2, "pe": 0.6, "pouso": 0.9}[nome]
		if t01 >= limiar and not bool(_esc_eventos[nome]):
			_esc_eventos[nome] = true
			escalada_evento.emit(nome)
	if t01 >= 1.0:
		global_position = _esc_destino
		velocity = Vector3.ZERO
		escalando = false
		_estava_no_chao = true
		_y_anterior = global_position.y
		_cache_ms = -1000
		escalada_terminada.emit(_esc_tipo)


# ---------------------------------------------------------------- agachar
func _atualizar_agachamento(delta: float, desejo: Vector3) -> void:
	var cs: CollisionShape3D = _forma_colisao()
	if cs == null or not controle_ativo:
		return
	if agachado_forcado:
		# Levanta só com espaço em pé aqui E sem teto baixo logo à frente
		# (senão fica io-iô na borda da passagem).
		var dir: Vector3 = desejo.normalized() if desejo.length() > 0.1 else _frente()
		if _capsula_livre(global_position, _altura_em_pe) \
				and not _teto_baixo_a_frente(dir):
			agachado_forcado = false
	elif desejo.length() > 0.1 and _teto_baixo_a_frente(desejo.normalized()):
		agachado_forcado = true
	var alvo: float = ALTURA_AGACHADO if agachado_forcado else _altura_em_pe
	if not is_equal_approx(_altura_atual, alvo):
		_altura_atual = move_toward(_altura_atual, alvo, delta * 6.0)
		var cap := cs.shape as CapsuleShape3D
		cap.height = _altura_atual
		cs.position.y = _altura_atual * 0.5
	if personagem != null:
		if agachado_forcado and not _nos_definimos_agachado:
			personagem.set("agachado", true)
			_nos_definimos_agachado = true
		elif not agachado_forcado and _nos_definimos_agachado:
			personagem.set("agachado", false)
			_nos_definimos_agachado = false


func _teto_baixo_a_frente(dir: Vector3) -> bool:
	# À frente: em pé bate, agachado cabe = teto baixo (não parede/móvel,
	# onde agachado também bateria).
	var a_frente: Vector3 = global_position + dir * 0.48
	return not _capsula_livre(a_frente, _altura_em_pe) \
		and _capsula_livre(a_frente, ALTURA_AGACHADO) \
		and _capsula_livre(global_position, ALTURA_AGACHADO)


# ------------------------------------------------------------------- degrau
func _tentar_degrau(delta: float) -> void:
	# Step-up SÓ degrau/meio-fio/rampa baixa (<=0,36m): sobe, avança e
	# desce em teste antes de aplicar; teto livre verificado no elevado.
	if not is_on_floor() or agachado_forcado:
		return
	var vel_xz := Vector3(velocity.x, 0.0, velocity.z)
	if vel_xz.length() < 0.25:
		return
	var dir: Vector3 = vel_xz.normalized()
	var col := KinematicCollision3D.new()
	var sonda: Vector3 = dir * (vel_xz.length() * delta + 0.06)
	if not test_move(global_transform, sonda, col):
		return  # caminho livre, move_and_slide resolve
	if col.get_normal().y > 0.65:
		return  # rampa/chão: deslize sobe sozinho
	var t_elevado: Transform3D = global_transform.translated(Vector3.UP * ALTURA_DEGRAU_MAX)
	if test_move(t_elevado, Vector3.ZERO):
		return  # teto/móvel acima: nunca subir pra dentro
	if test_move(t_elevado, dir * 0.16, col) and col.get_normal().y < 0.65:
		return  # continua bloqueado acima (mesa/muro/parede: é escalada)
	var t_sobre: Transform3D = t_elevado.translated(dir * 0.16)
	if not test_move(t_sobre, Vector3.DOWN * (ALTURA_DEGRAU_MAX + 0.08), col):
		return  # sem chão em cima (vão): não sobe pro nada
	if col.get_normal().y < 0.65:
		return  # topo inclinado demais pra pisar
	var altura_degrau: float = ALTURA_DEGRAU_MAX + col.get_travel().y
	if altura_degrau < 0.03 or altura_degrau > ALTURA_DEGRAU_MAX:
		return
	# Sobe só o necessário; o avanço horizontal fica pro move_and_slide
	# (sem velocidade extra) e o snap assenta no topo. O visual suaviza.
	global_position.y += altura_degrau + 0.035
	_suave_y = clampf(_suave_y - altura_degrau, -0.45, 0.45)


func _despenetrar() -> void:
	# Se nasceu/teleportou dentro de geometria, sai devagar pela normal,
	# sem explodir nem tremer. Encostar (margem) não conta como dentro.
	if not controle_ativo or escalando:
		return
	var params := PhysicsShapeQueryParameters3D.new()
	var altura: float = maxf(_altura_atual, ALTURA_AGACHADO)
	params.shape = _forma_query(altura)
	params.transform = Transform3D(Basis.IDENTITY,
		global_position + Vector3.UP * (altura * 0.5 + 0.03))
	params.collision_mask = collision_mask
	params.exclude = [get_rid()]
	var rest: Dictionary = get_world_3d().direct_space_state.get_rest_info(params)
	if rest.is_empty():
		return
	var normal: Vector3 = rest["normal"]
	normal.y = 0.0
	if normal.length() < 0.1:
		return
	var empurrao: Vector3 = normal.normalized() * 0.02
	if not test_move(global_transform, empurrao):
		global_position += empurrao


func _mover(delta: float) -> void:
	# Substeps: nenhum passo desloca mais que ~5,5cm, então nem correndo
	# (3,15m/s) nem caindo (14m/s) atravessa parede/chão fino, mesmo se
	# o tick de física cair no aparelho.
	var n: int = clampi(ceili(velocity.length() * delta / DESLOCAMENTO_MAX_SUBSTEP), 1, 10)
	if n == 1:
		move_and_slide()
		return
	var restante: Vector3 = velocity * delta
	for i: int in n:
		velocity = restante / (delta * float(n - i))
		move_and_slide()  # projeta velocity no deslize
		restante = velocity * delta * float(n - i - 1)
	velocity *= float(n)  # volta à escala real, já projetada na parede


# ---------------------------------------------------------------- principal
func _physics_process(delta: float) -> void:
	if escalando:
		_processar_escalada(delta)
		_atualizar_personagem(0.0, delta)
		return

	var entrada: Vector2 = direcao_analogico
	if entrada.length() < 0.1:
		entrada = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if not controle_ativo:
		entrada = Vector2.ZERO
	correndo = Input.is_key_pressed(KEY_SHIFT) and controle_ativo
	if entrada.length() > 0.5:
		_tempo_segurando += delta
		if _tempo_segurando >= TEMPO_PARA_CORRER:
			correndo = true
	else:
		_tempo_segurando = 0.0
	if ferido or carregando_porta or agachado_forcado:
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

	_atualizar_agachamento(delta, desejo)

	var velocidade: float = VELOCIDADE_CORRER if correndo else VELOCIDADE_ANDAR
	if ferido:
		velocidade *= 0.72
	if carregando_porta:
		velocidade *= 0.78
	if agachado_forcado:
		velocidade *= 0.55
	var alvo_xz: Vector3 = desejo * velocidade * clampf(entrada.length(), 0.0, 1.0)
	# Acelera no ritmo de antes; freia um pouco mais rápido pra não patinar.
	var taxa_x: float = 7.0 if absf(alvo_xz.x) > absf(velocity.x) else 11.0
	var taxa_z: float = 7.0 if absf(alvo_xz.z) > absf(velocity.z) else 11.0
	velocity.x = move_toward(velocity.x, alvo_xz.x, delta * taxa_x)
	velocity.z = move_toward(velocity.z, alvo_xz.z, delta * taxa_z)
	var vel_xz: Vector2 = Vector2(velocity.x, velocity.z)
	if vel_xz.length() > VELOCIDADE_CORRER:
		vel_xz = vel_xz.normalized() * VELOCIDADE_CORRER
		velocity.x = vel_xz.x
		velocity.z = vel_xz.y
	if is_on_floor():
		velocity.y = -0.5  # mantém colado no chão/rampa (snap faz o resto)
	else:
		velocity.y = maxf(velocity.y - _gravidade * delta, -VELOCIDADE_QUEDA_MAX)

	if desejo.length() > 0.1:
		var alvo_yaw: float = atan2(desejo.x, desejo.z)
		rotation.y = lerp_angle(rotation.y, alvo_yaw, clampf(delta * 8.0, 0.0, 1.0))

	_despenetrar()
	_tentar_degrau(delta)
	_mover(delta)

	# Empurrar parede não acumula velocidade: tira a componente pra dentro
	# (move_and_slide já projeta; isto cobre os substeps e o canto).
	for i: int in get_slide_collision_count():
		var normal: Vector3 = get_slide_collision(i).get_normal()
		if normal.y < 0.65 and velocity.dot(normal) < 0.0:
			var y: float = velocity.y
			velocity = velocity.slide(normal)
			velocity.y = y

	# Pouso e suavização visual de descida de degrau.
	var no_chao: bool = is_on_floor()
	if no_chao and not _estava_no_chao and _velocidade_queda < -2.5:
		pousou.emit(-_velocidade_queda)
		_suave_y = clampf(_suave_y - minf(0.06, -_velocidade_queda * 0.008), -0.45, 0.45)
	if no_chao and _estava_no_chao:
		var dy: float = global_position.y - _y_anterior
		if dy < -0.045 and dy > -0.5:
			_suave_y = clampf(_suave_y - dy, -0.45, 0.45)
	_velocidade_queda = 0.0 if no_chao else minf(_velocidade_queda, velocity.y)
	_estava_no_chao = no_chao
	_y_anterior = global_position.y

	var real_xz: float = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	_atualizar_personagem(real_xz, delta)


func _atualizar_personagem(velocidade_visual: float, delta: float) -> void:
	if personagem == null:
		return
	# Degrau sobe/desce o corpo de uma vez; o visual alcança suave.
	_suave_y *= exp(-delta * 11.0)
	if absf(_suave_y) < 0.001:
		_suave_y = 0.0
	personagem.position.y = _suave_y
	personagem.set("velocidade_visual", velocidade_visual)
	personagem.set("mancando", ferido)
	personagem.set("carregando", carregando_porta)
