extends RefCounted
## IA DO CONTAMINADO — humano alterado por radiação, NÃO zumbi.
## Máquina de estados + percepção (percepcao.gd) + memória + steering
## com desvio de obstáculo, tudo em lógica pura e determinística
## (seed por indivíduo): roda igual em teste headless e no jogo.
## O wrapper scripts/ia/contaminado_no.gd liga isto num CharacterBody3D
## (raycast de linha de visão, move_and_slide, animação).
##
## Humano e imprevisível de propósito: hesita antes de perseguir,
## erra a direção de ruído fraco, não corre em linha reta (oscilação
## lateral), cansa/ferido manca, recua quando a dor passa do limiar
## dele, busca onde viu por último e desiste. Cada indivíduo varia:
## agressividade, limiar de dor, visão/audição, velocidade.
##
## Uso:
##   const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
##   var ia := ContaminadoIA.new({"seed": 7, "posicao": Vector3(...),
##       "waypoints": [Vector3(...), ...], "agressividade": 0.7})
##   var saida: Dictionary = ia.atualizar(delta, {
##       "pos_alvo": marley.global_position, "alvo_presente": true,
##       "alvo_agachado": false, "alvo_velocidade": 1.4,
##       "alvo_iluminado": 1.0,        # lanterna no peito acesa
##       "luz_ambiente": 0.3, "linha_visao_livre": true,
##       "cobertura": 0.0,             # fração do Marley escondida
##       "obstaculos": [{"pos": Vector3(...), "raio": 1.2}],  # desvio
##   })
##   # saida = {velocidade_desejada, direcao_olhar, estado, alerta, ve_alvo}
##   ia.ouvir_ruido(pos, "corrida", 11.0)   # ruído do mundo
##   ia.aplicar_dano(30.0, pos_do_tiro)     # levou dano

const Percepcao := preload("res://scripts/ia/percepcao.gd")

signal estado_mudou(de: int, para: int)
signal alvo_confirmado(posicao: Vector3)
signal perdeu_alvo
signal ataque_iniciado            # telegraph: integração toca animação/som
signal ataque_acertou(dano: float) # integração aplica dano+contaminação
signal recuou_ferido
signal neutralizado

enum Estado {
	REPOUSO,        # parado/sentado, olhando em volta devagar
	PATRULHA,       # andando entre waypoints, pausas de observação
	SUSPEITA,       # "ouvi/vi alguma coisa?" — para e foca o estímulo
	INVESTIGAR,     # vai até o ponto do ruído/alerta e olha em volta
	PERSEGUIR,      # alvo confirmado, correndo atrás (não em linha reta)
	BUSCAR,         # perdeu de vista: procura na última posição conhecida
	PERDER_ALVO,    # desistiu: voltando pra patrulha/casa
	ATACAR,         # golpe com telegraph + cooldown (contato contamina)
	RECUAR_FERIDO,  # dor passou do limiar: recua, se recompõe ou foge
	FUGINDO,        # resolução sem confronto: corre pra longe e some
	NEUTRALIZADO,   # fora de combate (não presumir morte em tela)
}

const NOMES_ESTADO: Array = ["repouso", "patrulha", "suspeita", "investigar",
	"perseguir", "buscar", "perder_alvo", "atacar", "recuar_ferido",
	"fugindo", "neutralizado"]

const LIMIAR_SUSPEITA: float = 0.35
const ALCANCE_ATAQUE_M: float = 1.7
const DANO_ATAQUE: float = 14.0
const TEMPO_SEM_VER_PARA_BUSCAR_S: float = 2.2
const TEMPO_BUSCA_MAX_S: float = 10.0

var _rng := RandomNumberGenerator.new()
var _percepcao: RefCounted
var _grupo: RefCounted

# Indivíduo (variação por pessoa).
var agressividade: float = 0.6     # 0 covarde .. 1 descontrolado
var limiar_dor: float = 0.35       # fração de HP em que recua ferido
var hp_max: float = 100.0
var _vel_perseguir: float = 2.9

var _estado: int = Estado.REPOUSO
var _pos: Vector3 = Vector3.ZERO
var _frente: Vector3 = Vector3(0, 0, 1)
var _casa: Vector3 = Vector3.ZERO
var _waypoints: Array = []
var _wp_i: int = 0
var _wp_sentido: int = 1
var _sentado: bool = false         # Cena 7: sentado pedindo ajuda

var _hp: float = 100.0
var _alerta: float = 0.0           # medidor 0..1
var _ve_alvo: bool = false
var _ultima_pos: Vector3 = Vector3.ZERO
var _tem_ultima_pos: bool = false
var _tempo_sem_ver: float = 99.0
var _ponto_interesse: Vector3 = Vector3.ZERO  # ruído/alerta a investigar
var _tempo_estado: float = 0.0
var _tempo_total: float = 0.0
var _hesitacao_s: float = 0.0
var _pausa_s: float = 0.0          # pausa de observação (patrulha/busca)
var _olhar_alvo: Vector3 = Vector3(0, 0, 1)
var _fase_oscilacao: float = 0.0
var _ataque_fase: int = 0          # 0 telegraph, 1 golpe, 2 cooldown
var _ataque_t: float = 0.0
var _busca_pontos: Array = []
var _recuo_cooldown_s: float = 0.0
var _alerta_grupo_cooldown_s: float = 0.0
var _fuga_concluida: bool = false
var _destino_desvio: Vector3 = Vector3.ZERO
var _desvio_s: float = 0.0
var _pos_progresso: Vector3 = Vector3.ZERO
var _progresso_t: float = 0.0
var travamentos: int = 0           # anti-travamento acionado (telemetria)
var _acumulado_s: float = 0.0      # LOD de IA
var _ultima_saida: Dictionary = {}
var _vel_atual: Vector3 = Vector3.ZERO


func _init(params: Dictionary = {}) -> void:
	_rng.seed = int(params.get("seed", 12345))
	agressividade = clampf(float(params.get("agressividade",
		_rng.randf_range(0.35, 0.9))), 0.0, 1.0)
	limiar_dor = clampf(float(params.get("limiar_dor",
		_rng.randf_range(0.2, 0.5))), 0.05, 0.9)
	hp_max = float(params.get("hp_max", 100.0))
	_hp = hp_max
	_vel_perseguir = float(params.get("velocidade_perseguir",
		2.55 + agressividade * 0.65))  # Marley corre 3,15: dá pra escapar
	_pos = params.get("posicao", Vector3.ZERO)
	_casa = _pos
	_frente = params.get("frente", Vector3(0, 0, 1))
	_frente.y = 0.0
	_frente = _frente.normalized() if _frente.length() > 0.001 else Vector3(0, 0, 1)
	_olhar_alvo = _frente
	_waypoints = (params.get("waypoints", []) as Array).duplicate()
	_sentado = bool(params.get("sentado", false))
	_fase_oscilacao = _rng.randf_range(0.0, TAU)
	var perc_params: Dictionary = (params.get("percepcao", {}) as Dictionary).duplicate()
	if not perc_params.has("audicao_mult"):
		perc_params["audicao_mult"] = _rng.randf_range(0.85, 1.25)
	if not perc_params.has("visao_mult"):
		perc_params["visao_mult"] = _rng.randf_range(0.8, 1.1)
	_percepcao = Percepcao.new(perc_params)
	_estado = Estado.PATRULHA if not _waypoints.is_empty() and not _sentado \
		else Estado.REPOUSO
	_pos_progresso = _pos


# ---------------------------------------------------------------- API

func definir_grupo(grupo: RefCounted) -> void:
	_grupo = grupo


func posicao() -> Vector3:
	return _pos


func definir_posicao(p: Vector3) -> void:
	_pos = p  # sincroniza com o corpo físico (wrapper Node3D)


func frente() -> Vector3:
	return _frente


func estado() -> int:
	return _estado


func estado_nome() -> String:
	return String(NOMES_ESTADO[_estado])


func alerta() -> float:
	return _alerta


func hp() -> float:
	return _hp


func ve_alvo() -> bool:
	return _ve_alvo


func ultima_pos_conhecida() -> Vector3:
	return _ultima_pos


func esta_sentado() -> bool:
	return _sentado


func esta_ativo() -> bool:
	# Ainda é ameaça/presença relevante (conta pro confronto).
	return _estado != Estado.NEUTRALIZADO \
		and not (_estado == Estado.FUGINDO and _fuga_concluida)


func em_combate() -> bool:
	return _estado in [Estado.PERSEGUIR, Estado.ATACAR, Estado.BUSCAR]


## Intervalo de tick por distância (LOD de IA): longe = pensa menos.
static func intervalo_tick(distancia_m: float) -> float:
	if distancia_m <= 18.0:
		return 0.0
	if distancia_m <= 35.0:
		return 0.2
	return 0.5


## Ruído do mundo (passo/corrida/tiro/queda...). raio vem de
## sistemas/furtividade.gd. Retorna o que a audição concluiu.
func ouvir_ruido(pos_ruido: Vector3, tipo: String, raio_m: float,
		abafamento: float = 0.0) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return {"ouviu": false, "forca": 0.0}
	var r: Dictionary = _percepcao.avaliar_ruido(_pos, pos_ruido, raio_m,
		abafamento)
	if not bool(r["ouviu"]):
		return r
	var forca: float = float(r["forca"])
	# Humano erra a direção de ruído fraco: ponto com imprecisão.
	var imprecisao: float = (1.0 - forca) * 2.4
	var ponto: Vector3 = pos_ruido + Vector3(
		_rng.randf_range(-imprecisao, imprecisao), 0.0,
		_rng.randf_range(-imprecisao, imprecisao))
	if tipo == "tiro":
		_alerta = maxf(_alerta, 0.65)
		_avisar_grupo(pos_ruido, "tiro")
		if agressividade < 0.22 and _hp / hp_max < 0.6:
			_iniciar_recuo(pos_ruido)  # covarde e ferido: foge do tiro
			return r
	elif tipo in ["corrida", "queda", "grito"]:
		_alerta = maxf(_alerta, forca * 0.75)
	else:  # passo e afins
		_alerta = maxf(_alerta, forca * 0.55)
	if em_combate() and not _ve_alvo:
		# Já caçando e sem ver: ruído redireciona a busca.
		_ultima_pos = ponto
		_tem_ultima_pos = true
		if _estado == Estado.BUSCAR:
			_montar_pontos_busca()
	elif _estado not in [Estado.PERSEGUIR, Estado.ATACAR,
			Estado.RECUAR_FERIDO, Estado.FUGINDO]:
		_ponto_interesse = ponto
		if forca >= 0.3 or tipo in ["tiro", "corrida", "queda", "grito"]:
			_mudar_estado(Estado.INVESTIGAR)
		else:
			_mudar_estado(Estado.SUSPEITA)
	return r


## Alerta vindo de outro contaminado (grupo_alerta.gd, já com atraso).
## Não é telepatia: vira ponto pra investigar + alerta parcial.
func receber_alerta_grupo(posicao_alerta: Vector3, _tipo: String,
		forca: float) -> void:
	if _estado in [Estado.NEUTRALIZADO, Estado.FUGINDO,
			Estado.RECUAR_FERIDO] or em_combate():
		return
	_alerta = maxf(_alerta, forca)
	var imprecisao: float = (1.0 - forca) * 1.8
	_ponto_interesse = posicao_alerta + Vector3(
		_rng.randf_range(-imprecisao, imprecisao), 0.0,
		_rng.randf_range(-imprecisao, imprecisao))
	_mudar_estado(Estado.INVESTIGAR)


## Dano recebido (faca/tiro/queda). pos_fonte = de onde veio, se souber.
func aplicar_dano(dano: float, pos_fonte: Vector3 = Vector3.INF) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return {"hp_restante": _hp, "neutralizado": true, "recuou": false}
	_hp = maxf(_hp - dano, 0.0)
	_sentado = false
	_alerta = 1.0
	if pos_fonte != Vector3.INF:
		_ultima_pos = pos_fonte
		_tem_ultima_pos = true
		_ponto_interesse = pos_fonte
	_avisar_grupo(_pos, "dano")
	if _hp <= 0.0:
		_mudar_estado(Estado.NEUTRALIZADO)
		neutralizado.emit()
		return {"hp_restante": _hp, "neutralizado": true, "recuou": false}
	var recuou: bool = false
	if _hp / hp_max <= limiar_dor and _recuo_cooldown_s <= 0.0:
		_iniciar_recuo(pos_fonte if pos_fonte != Vector3.INF else _ultima_pos)
		recuou = true
	elif not em_combate():
		_confirmar_alvo()
	return {"hp_restante": _hp, "neutralizado": false, "recuou": recuou}


## Roteiro Cena 7: sentado pedindo ajuda; levanta descontrolado quando
## o Marley chega perto / a lanterna bate no rosto (percepção forte).
func definir_sentado(sentado: bool) -> void:
	_sentado = sentado
	if sentado:
		_mudar_estado(Estado.REPOUSO)


func forcar_fuga(destino: Vector3) -> void:
	_ponto_interesse = destino
	_fuga_concluida = false
	_mudar_estado(Estado.FUGINDO)


# ------------------------------------------------------------- núcleo

func atualizar(delta: float, ctx: Dictionary) -> Dictionary:
	if _estado == Estado.NEUTRALIZADO:
		return _saida(Vector3.ZERO)
	var pos_alvo: Vector3 = ctx.get("pos_alvo", _pos)
	var dist_alvo: float = _pos.distance_to(pos_alvo) \
		if bool(ctx.get("alvo_presente", true)) else 999.0
	_acumulado_s += delta
	var intervalo: float = intervalo_tick(dist_alvo)
	if intervalo > 0.0 and _acumulado_s < intervalo \
			and not _ultima_saida.is_empty():
		# LOD: entre ticks, só integra o movimento já decidido.
		_pos += _vel_atual * delta
		return _ultima_saida
	var dt: float = _acumulado_s
	_acumulado_s = 0.0
	_passo(dt, ctx)
	_pos += _vel_atual * dt
	_ultima_saida = _saida(_vel_atual)
	return _ultima_saida


func _saida(vel: Vector3) -> Dictionary:
	return {"velocidade_desejada": vel, "direcao_olhar": _frente,
		"estado": _estado, "estado_nome": estado_nome(),
		"alerta": _alerta, "ve_alvo": _ve_alvo, "sentado": _sentado}


func _passo(dt: float, ctx: Dictionary) -> void:
	_tempo_total += dt
	_tempo_estado += dt
	_tempo_sem_ver += dt
	_recuo_cooldown_s = maxf(_recuo_cooldown_s - dt, 0.0)
	_alerta_grupo_cooldown_s = maxf(_alerta_grupo_cooldown_s - dt, 0.0)
	_desvio_s = maxf(_desvio_s - dt, 0.0)
	_perceber(dt, ctx)
	var obstaculos: Array = ctx.get("obstaculos", [])
	var vel: Vector3 = Vector3.ZERO
	match _estado:
		Estado.REPOUSO:
			_olhar_em_volta(dt, 0.25)
		Estado.PATRULHA:
			vel = _patrulhar(dt, obstaculos)
		Estado.SUSPEITA:
			_encarar(_ponto_interesse, dt, 3.2)
			if _alerta < 0.12 or _tempo_estado > 4.5:
				_voltar_a_rotina()
		Estado.INVESTIGAR:
			vel = _ir_para(_ponto_interesse, 1.45, dt, obstaculos, 0.9)
			if _chegou(_ponto_interesse, 0.9):
				_olhar_em_volta(dt, 0.9)
				if _tempo_estado > 3.2:
					_alerta = minf(_alerta, 0.2)
					_mudar_estado(Estado.PERDER_ALVO)
		Estado.PERSEGUIR:
			vel = _perseguir(dt, ctx, obstaculos)
		Estado.BUSCAR:
			vel = _buscar(dt, obstaculos)
		Estado.PERDER_ALVO:
			vel = _ir_para(_casa, 1.25, dt, obstaculos, 1.2)
			if _chegou(_casa, 1.2) or _tempo_estado > 14.0:
				_alerta = 0.0
				_voltar_a_rotina()
		Estado.ATACAR:
			vel = _atacar(dt, ctx)
		Estado.RECUAR_FERIDO:
			vel = _recuar(dt, obstaculos)
		Estado.FUGINDO:
			vel = _ir_para(_ponto_interesse, 3.0, dt, obstaculos, 1.5)
			if _chegou(_ponto_interesse, 1.5) or _tempo_estado > 12.0:
				_fuga_concluida = true
				_alerta = 0.0
				_mudar_estado(Estado.REPOUSO)
	_vel_atual = vel
	# Frente acompanha o movimento (ou o olhar parado) com suavidade.
	if vel.length() > 0.15:
		_olhar_alvo = vel.normalized()
	_frente = _girar_para(_frente, _olhar_alvo, dt * 5.0)
	_anti_travamento(dt, vel)


func _perceber(dt: float, ctx: Dictionary) -> void:
	_ve_alvo = false
	if not bool(ctx.get("alvo_presente", true)) \
			or _estado in [Estado.NEUTRALIZADO, Estado.FUGINDO]:
		_alerta = maxf(_alerta - dt * 0.08, 0.0)
		return
	var r: Dictionary = _percepcao.avaliar_visao({
		"pos_olho": _pos + Vector3.UP * 1.6, "frente": _frente,
		"pos_alvo": ctx.get("pos_alvo", _pos),
		"linha_visao_livre": ctx.get("linha_visao_livre", true),
		"alvo_agachado": ctx.get("alvo_agachado", false),
		"alvo_velocidade": ctx.get("alvo_velocidade", 0.0),
		"alvo_iluminado": ctx.get("alvo_iluminado", 0.0),
		"luz_ambiente": ctx.get("luz_ambiente", 0.5),
		"cobertura": ctx.get("cobertura", 0.0),
	})
	if bool(r["visivel"]):
		_ve_alvo = true
		_tempo_sem_ver = 0.0
		_ultima_pos = ctx.get("pos_alvo", _pos)
		_tem_ultima_pos = true
		var taxa: float = 1.5 * (0.65 + agressividade * 0.8)
		_alerta = clampf(_alerta + float(r["forca"]) * taxa * dt, 0.0, 1.0)
		if _sentado and float(r["forca"]) > 0.45:
			# Lanterna no rosto / proximidade: levanta descontrolado.
			_sentado = false
			_alerta = 1.0
		if _alerta >= 1.0 and not em_combate() \
				and _estado not in [Estado.RECUAR_FERIDO]:
			_confirmar_alvo()
		elif _alerta >= LIMIAR_SUSPEITA and _estado in [Estado.REPOUSO,
				Estado.PATRULHA, Estado.PERDER_ALVO]:
			_ponto_interesse = _ultima_pos
			_mudar_estado(Estado.SUSPEITA)
		elif _estado == Estado.BUSCAR and _alerta >= 0.6:
			_confirmar_alvo()
	else:
		var decaimento: float = 0.05 if em_combate() else 0.14
		_alerta = maxf(_alerta - dt * decaimento, 0.0)


func _confirmar_alvo() -> void:
	_alerta = 1.0
	_sentado = false
	# Hesitação humana: congela/grita antes de correr (menos se agressivo).
	_hesitacao_s = lerpf(0.85, 0.2, agressividade) \
		* _rng.randf_range(0.7, 1.3)
	_mudar_estado(Estado.PERSEGUIR)
	alvo_confirmado.emit(_ultima_pos)
	_avisar_grupo(_ultima_pos, "alvo_confirmado")


func _avisar_grupo(posicao_alerta: Vector3, tipo: String) -> void:
	if _grupo == null or _alerta_grupo_cooldown_s > 0.0:
		return
	_alerta_grupo_cooldown_s = 3.0
	_grupo.call("emitir_alerta", self, posicao_alerta, tipo)


func _perseguir(dt: float, ctx: Dictionary, obstaculos: Array) -> Vector3:
	var pos_alvo: Vector3 = ctx.get("pos_alvo", _ultima_pos)
	if _hesitacao_s > 0.0:
		_hesitacao_s -= dt
		_encarar(pos_alvo, dt, 6.0)
		return Vector3.ZERO
	var destino: Vector3 = pos_alvo if _ve_alvo or _tempo_sem_ver < 0.6 \
		else _ultima_pos
	var dist: float = _pos.distance_to(pos_alvo)
	if _ve_alvo and dist <= ALCANCE_ATAQUE_M:
		_ataque_fase = 0
		_ataque_t = 0.0
		_mudar_estado(Estado.ATACAR)
		ataque_iniciado.emit()
		return Vector3.ZERO
	if not _ve_alvo and _tempo_sem_ver > TEMPO_SEM_VER_PARA_BUSCAR_S:
		_montar_pontos_busca()
		_mudar_estado(Estado.BUSCAR)
		return Vector3.ZERO
	if _chegou(destino, 0.8) and not _ve_alvo:
		_montar_pontos_busca()
		_mudar_estado(Estado.BUSCAR)
		return Vector3.ZERO
	var vel: float = _vel_perseguir * _fator_ferimento()
	return _ir_para(destino, vel, dt, obstaculos, 0.0, true)


func _atacar(dt: float, ctx: Dictionary) -> Vector3:
	var pos_alvo: Vector3 = ctx.get("pos_alvo", _ultima_pos)
	_encarar(pos_alvo, dt, 7.0)
	_ataque_t += dt
	match _ataque_fase:
		0:  # telegraph: levanta o braço/corpo, dá pra reagir/fugir
			if _ataque_t >= 0.45:
				_ataque_fase = 1
				_ataque_t = 0.0
				if _pos.distance_to(pos_alvo) <= ALCANCE_ATAQUE_M + 0.45:
					ataque_acertou.emit(DANO_ATAQUE * (0.8 + agressividade * 0.5))
			# Avança devagar durante o telegraph (pressão, não teleporte).
			var dir: Vector3 = pos_alvo - _pos
			dir.y = 0.0
			return dir.normalized() * 0.55 if dir.length() > 0.4 else Vector3.ZERO
		1:  # investida curta do golpe
			if _ataque_t >= 0.22:
				_ataque_fase = 2
				_ataque_t = 0.0
			var dir2: Vector3 = pos_alvo - _pos
			dir2.y = 0.0
			return dir2.normalized() * 1.6 if dir2.length() > 0.3 else Vector3.ZERO
		_:  # cooldown: respira, reavalia
			if _ataque_t >= 1.05:
				_mudar_estado(Estado.PERSEGUIR)
			return Vector3.ZERO


func _buscar(dt: float, obstaculos: Array) -> Vector3:
	if _tempo_estado > TEMPO_BUSCA_MAX_S:
		_alerta = minf(_alerta, 0.25)
		perdeu_alvo.emit()
		_mudar_estado(Estado.PERDER_ALVO)
		return Vector3.ZERO
	if _busca_pontos.is_empty():
		_olhar_em_volta(dt, 1.4)
		if _tempo_estado > 4.0:
			_alerta = minf(_alerta, 0.25)
			perdeu_alvo.emit()
			_mudar_estado(Estado.PERDER_ALVO)
		return Vector3.ZERO
	var ponto: Vector3 = _busca_pontos[0]
	if _chegou(ponto, 1.0):
		_pausa_s -= dt
		_olhar_em_volta(dt, 1.6)
		if _pausa_s <= 0.0:
			_busca_pontos.pop_front()
			_pausa_s = _rng.randf_range(0.9, 1.6)
		return Vector3.ZERO
	return _ir_para(ponto, 1.85 * _fator_ferimento(), dt, obstaculos, 1.0)


func _montar_pontos_busca() -> void:
	# Última posição + arredores (cantos onde alguém se esconderia).
	_busca_pontos = [_ultima_pos]
	for i: int in 3:
		var ang: float = _rng.randf_range(0.0, TAU)
		var raio: float = _rng.randf_range(2.5, 5.5)
		_busca_pontos.append(_ultima_pos
			+ Vector3(cos(ang) * raio, 0.0, sin(ang) * raio))
	_pausa_s = _rng.randf_range(0.9, 1.6)


func _iniciar_recuo(pos_ameaca: Vector3) -> void:
	_recuo_cooldown_s = 7.0
	_ponto_interesse = pos_ameaca  # de onde fugir
	_mudar_estado(Estado.RECUAR_FERIDO)
	recuou_ferido.emit()


func _recuar(dt: float, obstaculos: Array) -> Vector3:
	var longe: Vector3 = _pos + (_pos - _ponto_interesse).normalized() * 6.0
	# Desvia de lado: humano ferido procura cobertura, não corre reto.
	var lado: Vector3 = Vector3(-(_pos - _ponto_interesse).z, 0.0,
		(_pos - _ponto_interesse).x).normalized()
	longe += lado * sin(_fase_oscilacao) * 3.0
	var dist_ameaca: float = _pos.distance_to(_ponto_interesse)
	if _tempo_estado > 3.5 or dist_ameaca > 10.0:
		if agressividade > 0.72 and _hp / hp_max > limiar_dor * 0.55:
			_montar_pontos_busca()  # descontrolado volta a caçar
			_mudar_estado(Estado.BUSCAR)
		elif agressividade < 0.3:
			forcar_fuga(_casa + (_casa - _ponto_interesse).normalized() * 8.0)
		else:
			_alerta = minf(_alerta, 0.4)
			_mudar_estado(Estado.PERDER_ALVO)
		return Vector3.ZERO
	_encarar(_ponto_interesse, dt, 4.0)  # recua de frente pra ameaça
	return _ir_para(longe, 2.35 * _fator_ferimento(), dt, obstaculos, 0.0,
		false, true)


func _patrulhar(dt: float, obstaculos: Array) -> Vector3:
	if _waypoints.is_empty():
		_mudar_estado(Estado.REPOUSO)
		return Vector3.ZERO
	if _pausa_s > 0.0:
		_pausa_s -= dt
		_olhar_em_volta(dt, 0.7)
		return Vector3.ZERO
	var destino: Vector3 = _waypoints[_wp_i]
	if _chegou(destino, 0.8):
		_pausa_s = _rng.randf_range(1.0, 3.0)
		_wp_i += _wp_sentido
		if _wp_i >= _waypoints.size() or _wp_i < 0:
			_wp_sentido = -_wp_sentido
			_wp_i = clampi(_wp_i, 0, _waypoints.size() - 1)
		return Vector3.ZERO
	return _ir_para(destino, 0.95, dt, obstaculos, 0.8)


func _voltar_a_rotina() -> void:
	_mudar_estado(Estado.PATRULHA if not _waypoints.is_empty()
		else Estado.REPOUSO)


# ------------------------------------------------------------- steering

## Steering: rumo ao destino + desvio de obstáculos (círculos) +
## oscilação lateral humana + separação dos colegas de grupo.
## obstaculos: Array de {pos: Vector3, raio: float}.
func _ir_para(destino: Vector3, velocidade: float, _dt: float,
		obstaculos: Array, _raio_chegada: float,
		oscilar: bool = false, manter_olhar: bool = false) -> Vector3:
	var alvo: Vector3 = _destino_desvio if _desvio_s > 0.0 else destino
	var dir: Vector3 = alvo - _pos
	dir.y = 0.0
	if dir.length() < 0.05:
		return Vector3.ZERO
	dir = dir.normalized()
	var desvio: Vector3 = Vector3.ZERO
	# Obstáculo no caminho: mira um ponto tangente ao lado dele
	# (contorna de verdade, sem orbitar nem abraçar a parede).
	for o: Dictionary in obstaculos:
		var opos: Vector3 = o.get("pos", Vector3.ZERO)
		var oraio: float = float(o.get("raio", 1.0))
		var para_obs: Vector3 = opos - _pos
		para_obs.y = 0.0
		var dist: float = para_obs.length()
		if dist < oraio + 2.4 and dist > 0.01 \
				and dir.dot(para_obs / dist) > 0.2:
			var lado: float = signf(dir.cross(para_obs).y)
			if lado == 0.0:
				lado = 1.0 if sin(_fase_oscilacao) >= 0.0 else -1.0
			var perp: Vector3 = Vector3(-dir.z, 0.0, dir.x)
			var ponto_lateral: Vector3 = opos \
				+ perp * lado * (oraio + 0.85) + dir * 0.4
			var novo_dir: Vector3 = ponto_lateral - _pos
			novo_dir.y = 0.0
			if novo_dir.length() > 0.05:
				dir = novo_dir.normalized()
			if dist < oraio + 0.45:  # colado: empurra pra fora
				desvio -= (para_obs / dist) * 0.8
			break
	if _grupo != null:
		for outro: RefCounted in _grupo.call("membros"):
			if outro == self:
				continue
			var d: Vector3 = _pos - (outro.call("posicao") as Vector3)
			d.y = 0.0
			var dist2: float = d.length()
			if dist2 > 0.01 and dist2 < 1.3:
				desvio += (d / dist2) * (1.3 - dist2) * 0.9
	var rumo: Vector3 = dir + desvio
	if oscilar:
		# Não corre reto: zigue-zague de corpo descontrolado.
		var perp: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		rumo += perp * sin(_tempo_total * 2.1 + _fase_oscilacao) * 0.22
	if rumo.length() < 0.01:
		rumo = dir
	rumo = rumo.normalized()
	if not manter_olhar:
		_olhar_alvo = rumo
	return rumo * velocidade


func _anti_travamento(dt: float, vel: Vector3) -> void:
	# Quer andar mas não sai do lugar (canto/parede): desvio lateral.
	_progresso_t += dt
	if _progresso_t < 0.8:
		return
	var andou: float = _pos.distance_to(_pos_progresso)
	_pos_progresso = _pos
	_progresso_t = 0.0
	if vel.length() > 0.5 and andou < 0.18 and _desvio_s <= 0.0:
		travamentos += 1
		var lado: float = 1.0 if _rng.randf() < 0.5 else -1.0
		var perp: Vector3 = Vector3(-_frente.z, 0.0, _frente.x) * lado
		_destino_desvio = _pos + perp * 2.4 + _frente * 0.6
		_desvio_s = 1.1


func _chegou(destino: Vector3, raio: float) -> bool:
	var d: Vector3 = destino - _pos
	d.y = 0.0
	return d.length() <= raio


func _encarar(ponto: Vector3, dt: float, velocidade_giro: float) -> void:
	var dir: Vector3 = ponto - _pos
	dir.y = 0.0
	if dir.length() > 0.05:
		_olhar_alvo = dir.normalized()
		_frente = _girar_para(_frente, _olhar_alvo, dt * velocidade_giro)


func _olhar_em_volta(dt: float, velocidade: float) -> void:
	# Varredura de cabeça: gira devagar de um lado pro outro.
	var ang: float = sin(_tempo_total * velocidade + _fase_oscilacao) * 0.9
	var base: Vector3 = _frente.normalized()
	_olhar_alvo = base.rotated(Vector3.UP, ang * dt * 2.0)


func _fator_ferimento() -> float:
	var frac: float = _hp / hp_max
	if frac > 0.6:
		return 1.0
	if frac > 0.3:
		return 0.88
	return 0.74  # mancando, tremendo


func _mudar_estado(novo: int) -> void:
	if novo == _estado:
		return
	var de: int = _estado
	_estado = novo
	_tempo_estado = 0.0
	estado_mudou.emit(de, novo)


## Giro horizontal seguro (slerp reclama de eixo com vetores opostos).
static func _girar_para(atual: Vector3, alvo: Vector3,
		peso: float) -> Vector3:
	var a: Vector3 = atual
	a.y = 0.0
	var b: Vector3 = alvo
	b.y = 0.0
	if a.length() < 0.001:
		return b.normalized() if b.length() > 0.001 else Vector3(0, 0, 1)
	if b.length() < 0.001:
		return a.normalized()
	var ang_atual: float = atan2(a.x, a.z)
	var ang_alvo: float = atan2(b.x, b.z)
	var novo: float = lerp_angle(ang_atual, ang_alvo,
		clampf(peso, 0.0, 1.0))
	return Vector3(sin(novo), 0.0, cos(novo))
