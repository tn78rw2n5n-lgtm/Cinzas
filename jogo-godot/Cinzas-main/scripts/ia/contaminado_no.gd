extends CharacterBody3D
## CONTAMINADO (nó de cena) — casca fina sobre contaminado_ia.gd:
## raycast de linha de visão, sondas de obstáculo, move_and_slide,
## giro do corpo e repasse de sinais. A lógica/decisão é toda da IA
## pura; aqui só física e leitura do mundo.
##
## Integração (gameplay):
##   const ContaminadoNo := preload("res://scripts/ia/contaminado_no.gd")
##   var no := ContaminadoNo.new()
##   add_child(no)                       # corpo visual = filho (personagem)
##   no.configurar({"seed": 7, "waypoints": [...]}, marley)
##   no.ataque_acertou.connect(func(dano): jog.receber_ataque_contaminado(dano))
##   # ruído do mundo: no.ouvir_ruido(pos, tipo, raio)
##   # dano de arma:  no.aplicar_dano(dano, pos_origem)
##
## O alvo é lido de forma defensiva (player.gd): global_position,
## correndo, agachado via personagem/agachado_forcado. Lanterna e luz
## ambiente vêm de definir_ambiente(); sem isso, padrões de noite.

const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const Validacao := preload("res://scripts/core/validacao.gd")

signal estado_mudou(de: int, para: int)
signal ataque_iniciado
signal ataque_acertou(dano: float)
signal neutralizado
signal recuou_ferido
signal ofuscado_lanterna            # lanterna no rosto: proteger olhos
signal assustado(posicao: Vector3)  # barulho alto perto: congelar
signal desistiu_busca(frustracao: float)
signal gritou_alerta(tipo: String, posicao: Vector3)

var ia: ContaminadoIA
## Esconderijos próximos que a busca vasculha (cantos, atrás de
## carro/balcão). Integração define por área; vazio = busca genérica.
var esconderijos: Array[Vector3] = []
var _alvo: Node3D
var _luz_ambiente: float = 0.3
var _alvo_iluminado: float = 0.0   # 1 = lanterna no peito acesa
var _gravidade: float = 9.8
var _vel_y: float = 0.0
var _provedor_ctx: Callable        # opcional: () -> Dictionary (sobrescreve)


func _ready() -> void:
	# Cápsula própria se a integração não pôs uma.
	if get_child_count() == 0 or _forma_colisao() == null:
		var forma := CollisionShape3D.new()
		var capsula := CapsuleShape3D.new()
		capsula.radius = 0.34
		capsula.height = 1.8
		forma.shape = capsula
		forma.position.y = 0.9
		add_child(forma)
	floor_snap_length = 0.4


func _forma_colisao() -> CollisionShape3D:
	for filho: Node in get_children():
		if filho is CollisionShape3D:
			return filho
	return null


## params = os de contaminado_ia.gd (seed, waypoints, agressividade,
## sentado...). alvo = nó do Marley. grupo opcional (grupo_alerta.gd).
func configurar(params: Dictionary, alvo: Node3D,
		grupo: GrupoAlerta = null) -> void:
	var p: Dictionary = params.duplicate()
	if not p.has("posicao"):
		p["posicao"] = global_position
	ia = ContaminadoIA.new(p)
	_alvo = alvo
	if grupo != null:
		grupo.registrar(ia)
	ia.estado_mudou.connect(func(de: int, para: int) -> void:
		estado_mudou.emit(de, para))
	ia.ataque_iniciado.connect(func() -> void: ataque_iniciado.emit())
	ia.ataque_acertou.connect(func(dano: float) -> void:
		ataque_acertou.emit(dano))
	ia.neutralizado.connect(func() -> void: neutralizado.emit())
	ia.recuou_ferido.connect(func() -> void: recuou_ferido.emit())
	ia.ofuscado_lanterna.connect(func() -> void: ofuscado_lanterna.emit())
	ia.assustado.connect(func(pos: Vector3) -> void: assustado.emit(pos))
	ia.desistiu_busca.connect(func(f: float) -> void:
		desistiu_busca.emit(f))
	ia.gritou_alerta.connect(func(tipo: String, pos: Vector3) -> void:
		gritou_alerta.emit(tipo, pos))
	for esc: Variant in Validacao.lista(p, "esconderijos"):
		if esc is Vector3 and not esconderijos.has(esc):
			esconderijos.append(esc)


func definir_ambiente(luz_ambiente: float, alvo_iluminado: float) -> void:
	_luz_ambiente = clampf(luz_ambiente, 0.0, 1.0)
	_alvo_iluminado = clampf(alvo_iluminado, 0.0, 1.0)


## Integração pode fornecer o contexto inteiro (testes/cenas especiais).
func definir_provedor_contexto(provedor: Callable) -> void:
	_provedor_ctx = provedor


func ouvir_ruido(pos: Vector3, tipo: String, raio_m: float,
		abafamento: float = 0.0) -> void:
	if ia != null:
		ia.ouvir_ruido(pos, tipo, raio_m, abafamento)


func definir_esconderijos(lista: Array) -> void:
	esconderijos.clear()
	for esc: Variant in lista:
		if esc is Vector3:
			esconderijos.append(esc)


func frustracao() -> float:
	return ia.frustracao() if ia != null else 0.0


func esta_ofuscado() -> bool:
	return ia.esta_ofuscado() if ia != null else false


func aplicar_dano(dano: float, pos_fonte: Vector3 = Vector3.INF) -> Dictionary:
	if ia == null:
		return {}
	return ia.aplicar_dano(dano, pos_fonte)


func estado_nome() -> String:
	return String(ia.estado_nome()) if ia != null else "sem_ia"


func _physics_process(delta: float) -> void:
	if ia == null:
		return
	ia.definir_posicao(global_position)
	var ctx: Dictionary = _montar_contexto()
	var saida: Dictionary = ia.atualizar(delta, ctx)
	var desejada: Vector3 = saida["velocidade_desejada"] as Vector3
	if is_on_floor():
		_vel_y = -0.5
	else:
		_vel_y -= _gravidade * delta
	velocity = Vector3(desejada.x, _vel_y, desejada.z)
	move_and_slide()
	# Corpo gira pra direção do olhar da IA (frente do personagem = +Z).
	var olhar: Vector3 = saida["direcao_olhar"] as Vector3
	if olhar.length() > 0.01:
		var alvo_y: float = atan2(olhar.x, olhar.z)
		rotation.y = lerp_angle(rotation.y, alvo_y,
			clampf(delta * 6.0, 0.0, 1.0))


func _montar_contexto() -> Dictionary:
	if _provedor_ctx.is_valid():
		return _provedor_ctx.call() as Dictionary
	var ctx: Dictionary = {"alvo_presente": _alvo != null,
		"luz_ambiente": _luz_ambiente, "alvo_iluminado": _alvo_iluminado,
		"linha_visao_livre": false, "cobertura": 0.0, "obstaculos": []}
	if _alvo == null:
		return ctx
	ctx["pos_alvo"] = _alvo.global_position
	ctx["alvo_velocidade"] = _velocidade_alvo()
	# Vetor de velocidade + frente do Marley: predição de fuga e
	# lanterna-no-rosto precisos (sem eles a IA deriva do observado).
	if _alvo is CharacterBody3D:
		var v: Vector3 = (_alvo as CharacterBody3D).velocity
		v.y = 0.0
		ctx["vel_alvo"] = v
	var frente_alvo: Vector3 = _alvo.global_transform.basis.z
	frente_alvo.y = 0.0
	if frente_alvo.length() > 0.05:
		ctx["frente_alvo"] = frente_alvo.normalized()
	ctx["alvo_agachado"] = _alvo_agachado()
	ctx["linha_visao_livre"] = _linha_visao_livre()
	ctx["obstaculos"] = _sondar_obstaculos()
	if not esconderijos.is_empty():
		ctx["esconderijos"] = esconderijos
	return ctx


func _velocidade_alvo() -> float:
	if _alvo is CharacterBody3D:
		var v: Vector3 = (_alvo as CharacterBody3D).velocity
		v.y = 0.0
		return v.length()
	return 0.0


func _alvo_agachado() -> bool:
	# player.gd/personagem.gd são de outra frente e sem tipo
	# compartilhado: a leitura dinâmica fica concentrada na fronteira
	# do core (Validacao.propriedade_*), com tipo conferido.
	# agachado_forcado (teto) + personagem.agachado (voluntário).
	if Validacao.propriedade_bool(_alvo, &"agachado_forcado"):
		return true
	var personagem: Object = Validacao.propriedade_objeto(_alvo,
		&"personagem")
	if personagem != null:
		return Validacao.propriedade_bool(personagem, &"agachado")
	return false


func _linha_visao_livre() -> bool:
	# Olho do contaminado -> peito do Marley. Parede/cobertura bloqueia.
	var de: Vector3 = global_position + Vector3.UP * 1.55
	var para: Vector3 = _alvo.global_position + Vector3.UP * 1.1
	var query := PhysicsRayQueryParameters3D.create(de, para)
	query.exclude = [get_rid()]
	if _alvo is CollisionObject3D:
		# PackedArray em propriedade é cópia: append não escreve de volta.
		query.exclude = [get_rid(), (_alvo as CollisionObject3D).get_rid()]
	var resultado: Dictionary = get_world_3d().direct_space_state \
		.intersect_ray(query)
	return resultado.is_empty()


func _sondar_obstaculos() -> Array:
	# 3 sondas à frente (centro, ±35°): parede perto vira círculo de
	# desvio pro steering — não trava em canto nem abraça parede.
	var obstaculos: Array = []
	var frente: Vector3 = ia.frente()
	var origem: Vector3 = global_position + Vector3.UP * 0.9
	for angulo_graus: float in [0.0, -35.0, 35.0]:
		var dir: Vector3 = frente.rotated(Vector3.UP,
			deg_to_rad(angulo_graus))
		var query := PhysicsRayQueryParameters3D.create(
			origem, origem + dir * 2.2)
		query.exclude = [get_rid()]
		var r: Dictionary = get_world_3d().direct_space_state \
			.intersect_ray(query)
		if not r.is_empty():
			obstaculos.append({"pos": r["position"], "raio": 0.55})
	return obstaculos
