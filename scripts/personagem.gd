extends Node3D
## Personagem construído em código com pivôs articulados (placeholder honesto
## até o modelo 3D real binário entrar pelo Xogot/asset). Proporções humanas,
## frente = +Z. Animação 100% procedural: andar/correr com balanço de braços
## e pernas, idle vivo (respirar, olhar em volta, coçar o cabelo e limpar o
## ombro SEM atravessar o corpo: cotovelo pra fora, mão por fora do tronco),
## mancar, carregar a porta e postura curvada de contaminado.

const C := preload("res://scripts/construtor.gd")

var velocidade_visual: float = 0.0  # m/s, definido pelo player/IA
var mancando: bool = false
var carregando: bool = false
var curvado: bool = false
var agachado: bool = false

var _raiz: Node3D
var _tronco: Node3D
var _cabeca: Node3D
var _ombro_e: Node3D
var _ombro_d: Node3D
var _cotovelo_e: Node3D
var _cotovelo_d: Node3D
var _quadril_e: Node3D
var _quadril_d: Node3D
var _joelho_e: Node3D
var _joelho_d: Node3D
var _fase: float = 0.0
var _tempo: float = 0.0
var _gesto: int = 0  # 0 nenhum, 1 coçar cabelo, 2 limpar ombro
var _gesto_t: float = 0.0
var _proximo_gesto: float = 6.0
var _rng := RandomNumberGenerator.new()


func montar(opcoes: Dictionary) -> void:
	_rng.randomize()
	var altura: float = float(opcoes.get("altura", 1.9))
	var pele: Color = opcoes.get("pele", Color(0.72, 0.52, 0.4))
	var camisa: Color = opcoes.get("camisa", Color(0.23, 0.27, 0.31))
	var calca: Color = opcoes.get("calca", Color(0.16, 0.19, 0.27))
	var cabelo_cor: Color = opcoes.get("cabelo", Color(0.09, 0.06, 0.04))
	var largura: float = float(opcoes.get("largura", 1.0))
	var feminino: bool = bool(opcoes.get("feminino", false))
	var cavanhaque: bool = bool(opcoes.get("cavanhaque", false))
	var oculos: bool = bool(opcoes.get("oculos", false))
	var barba: bool = bool(opcoes.get("barba", false))
	var barriga: float = float(opcoes.get("barriga", 0.0))

	_raiz = Node3D.new()
	_raiz.name = "Corpo"
	add_child(_raiz)
	var s: float = altura / 1.9
	_raiz.scale = Vector3(s * largura, s, s)

	# Pernas (pivô no quadril, joelho articulado, pé pra frente +Z).
	_quadril_e = _pivo(_raiz, Vector3(-0.11, 0.98, 0.0))
	_quadril_d = _pivo(_raiz, Vector3(0.11, 0.98, 0.0))
	_joelho_e = _perna(_quadril_e, calca, pele, feminino)
	_joelho_d = _perna(_quadril_d, calca, pele, feminino)

	# Quadril + tronco com camisa em camada (caixa sobre o corpo, barra solta).
	C.caixa(_raiz, "Quadril", Vector3(0, 1.0, 0), Vector3(0.34, 0.2, 0.21), calca, false)
	_tronco = _pivo(_raiz, Vector3(0, 1.06, 0))
	C.caixa(_tronco, "Camisa", Vector3(0, 0.27, 0), Vector3(0.43, 0.56, 0.25 + barriga), camisa, false, Vector3.ZERO, 0.95)
	if barriga > 0.0:
		C.esfera(_tronco, "Barriga", Vector3(0, 0.12, 0.08), 0.19, camisa, Vector3(1.05, 1.15, 0.45 + barriga * 3.0))
	C.caixa(_tronco, "BarraCamisa", Vector3(0, 0.0, 0), Vector3(0.45, 0.1, 0.27), camisa.darkened(0.12), false)
	if feminino:
		C.caixa(_tronco, "Saia", Vector3(0, -0.08, 0), Vector3(0.46, 0.22, 0.3), calca, false)

	# Braços (pivô no ombro, cotovelo articulado, manga curta + pele).
	_ombro_e = _pivo(_tronco, Vector3(-0.27, 0.47, 0))
	_ombro_d = _pivo(_tronco, Vector3(0.27, 0.47, 0))
	_cotovelo_e = _braco(_ombro_e, camisa, pele)
	_cotovelo_d = _braco(_ombro_d, camisa, pele)

	# Pescoço e cabeça com rosto simples (olhos, nariz, sobrancelhas, orelhas).
	C.cilindro(_tronco, "Pescoco", Vector3(0, 0.58, 0), 0.055, 0.065, 0.14, pele, false)
	_cabeca = _pivo(_tronco, Vector3(0, 0.62, 0))
	C.esfera(_cabeca, "Cranio", Vector3(0, 0.13, 0), 0.135, pele, Vector3(0.92, 1.12, 0.98))
	C.caixa(_cabeca, "Maxilar", Vector3(0, 0.02, 0.03), Vector3(0.15, 0.1, 0.14), pele, false)
	C.caixa(_cabeca, "Nariz", Vector3(0, 0.1, 0.14), Vector3(0.035, 0.07, 0.04), pele.darkened(0.08), false)
	var olho_cor: Color = opcoes.get("olhos", Color(0.12, 0.3, 0.16))
	for lado: float in [-1.0, 1.0]:
		C.esfera(_cabeca, "Olho", Vector3(0.05 * lado, 0.16, 0.115), 0.016, olho_cor, Vector3.ONE, false, 0.25)
		C.caixa(_cabeca, "Sobrancelha", Vector3(0.052 * lado, 0.205, 0.12), Vector3(0.055, 0.012, 0.02), cabelo_cor, false)
		C.esfera(_cabeca, "Orelha", Vector3(0.125 * lado, 0.13, 0), 0.032, pele, Vector3(0.45, 1.0, 0.7))
	C.caixa(_cabeca, "Boca", Vector3(0, 0.045, 0.105), Vector3(0.06, 0.012, 0.02), Color(0.45, 0.25, 0.22), false)
	if cavanhaque:
		C.caixa(_cabeca, "Cavanhaque", Vector3(0, -0.015, 0.085), Vector3(0.1, 0.09, 0.07), cabelo_cor, false)
		C.caixa(_cabeca, "Bigode", Vector3(0, 0.065, 0.11), Vector3(0.08, 0.02, 0.03), cabelo_cor, false)
	if barba:
		C.caixa(_cabeca, "Barba", Vector3(0, -0.03, 0.07), Vector3(0.17, 0.16, 0.1), cabelo_cor, false)
		C.caixa(_cabeca, "BigodeBarba", Vector3(0, 0.065, 0.11), Vector3(0.09, 0.025, 0.03), cabelo_cor, false)
	if oculos:
		C.caixa(_cabeca, "Oculos", Vector3(0, 0.165, 0.13), Vector3(0.19, 0.045, 0.015), Color(0.05, 0.05, 0.06), false, Vector3.ZERO, 0.3, 0.4)
	# Cabelo: volume no topo (ondulado médio, corte social: laterais curtas).
	C.esfera(_cabeca, "CabeloTopo", Vector3(0, 0.215, -0.025), 0.145, cabelo_cor, Vector3(0.98, 0.78, 1.05), false, 0.98)
	C.caixa(_cabeca, "CabeloFrente", Vector3(0.02, 0.24, 0.07), Vector3(0.2, 0.07, 0.1), cabelo_cor, false, Vector3(-8, 0, 4))
	for lado: float in [-1.0, 1.0]:
		C.caixa(_cabeca, "CabeloLateral", Vector3(0.115 * lado, 0.175, -0.01), Vector3(0.025, 0.11, 0.17), cabelo_cor, false)
	if feminino:
		C.caixa(_cabeca, "CabeloComprido", Vector3(0, 0.02, -0.13), Vector3(0.24, 0.42, 0.08), cabelo_cor, false)


func _pivo(pai: Node, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	pai.add_child(p)
	return p


func _perna(quadril: Node3D, calca: Color, pele: Color, feminino: bool) -> Node3D:
	C.capsula(quadril, "Coxa", Vector3(0, -0.24, 0), 0.085, 0.52, calca)
	var joelho: Node3D = _pivo(quadril, Vector3(0, -0.48, 0))
	var cor_canela: Color = pele if feminino else calca
	C.capsula(joelho, "Canela", Vector3(0, -0.22, 0), 0.062, 0.48, cor_canela)
	C.caixa(joelho, "Pe", Vector3(0, -0.465, 0.055), Vector3(0.09, 0.07, 0.26), Color(0.13, 0.11, 0.1), false)
	return joelho


func _braco(ombro: Node3D, camisa: Color, pele: Color) -> Node3D:
	C.capsula(ombro, "Manga", Vector3(0, -0.09, 0), 0.082, 0.24, camisa)
	C.capsula(ombro, "Braco", Vector3(0, -0.2, 0), 0.062, 0.36, pele)
	var cotovelo: Node3D = _pivo(ombro, Vector3(0, -0.36, 0))
	C.capsula(cotovelo, "Antebraco", Vector3(0, -0.15, 0), 0.052, 0.34, pele)
	C.esfera(cotovelo, "Mao", Vector3(0, -0.34, 0.01), 0.055, pele, Vector3(0.8, 1.15, 0.95))
	return cotovelo


func _process(delta: float) -> void:
	if _raiz == null:
		return
	_tempo += delta
	var v: float = velocidade_visual
	var andando: float = clampf(v / 1.45, 0.0, 2.2)
	if v > 0.08:
		_fase += delta * (4.6 + v * 1.7)
		_gesto = 0
	else:
		_proximo_gesto -= delta
		if _gesto == 0 and _proximo_gesto <= 0.0:
			_gesto = _rng.randi_range(1, 2)
			_gesto_t = 0.0
	var balanco: float = sin(_fase)
	var amp_perna: float = 0.55 * clampf(andando, 0.0, 1.4)
	var amp_braco: float = 0.45 * clampf(andando, 0.0, 1.4)
	if mancando:
		amp_perna *= 0.62
		amp_braco *= 0.7

	# Pernas em oposição, joelho dobra na passagem, mancar assimétrico.
	_quadril_e.rotation.x = -balanco * amp_perna
	_quadril_d.rotation.x = balanco * amp_perna * (0.72 if mancando else 1.0)
	_joelho_e.rotation.x = maxf(0.0, -cos(_fase)) * 0.85 * clampf(andando, 0.0, 1.3) + 0.05
	_joelho_d.rotation.x = maxf(0.0, cos(_fase)) * 0.85 * clampf(andando, 0.0, 1.3) + 0.05

	# Tronco: respiração no idle, contra-rotação de ombros andando, inclinação.
	var respirar: float = 1.0 + 0.012 * sin(_tempo * 1.6) * (1.0 - clampf(andando, 0.0, 1.0))
	_tronco.scale = Vector3(respirar, 1.0, respirar)
	_tronco.rotation.y = balanco * 0.09 * clampf(andando, 0.0, 1.0)
	_tronco.rotation.x = (0.32 if curvado else 0.05 * clampf(andando, 0.0, 1.5)) + (0.14 if mancando else 0.0)
	_tronco.rotation.z = (0.06 * sin(_fase) if mancando else 0.0)
	var bob: float = absf(cos(_fase)) * 0.035 * clampf(andando, 0.0, 1.4)
	if mancando:
		bob += maxf(0.0, sin(_fase)) * 0.03
	var altura_raiz: float = bob + 0.008 * sin(_tempo * 1.6)
	if agachado:
		altura_raiz -= 0.42
		_quadril_e.rotation.x = -1.5
		_quadril_d.rotation.x = -1.35
		_joelho_e.rotation.x = 2.0
		_joelho_d.rotation.x = 1.9
	_raiz.position.y = altura_raiz

	# Cabeça: olhar em volta no idle, firme andando.
	var olhar: float = (1.0 - clampf(andando, 0.0, 1.0)) * 0.35 * sin(_tempo * 0.37)
	_cabeca.rotation = Vector3(0.04 * sin(_tempo * 0.53) + (0.22 if curvado else 0.0), olhar, 0.0)

	# Braços: balanço natural, carregar porta à frente, ou gesto idle.
	if carregando:
		_ombro_e.rotation = Vector3(-1.05, 0.0, -0.18)
		_ombro_d.rotation = Vector3(-1.05, 0.0, 0.18)
		_cotovelo_e.rotation.x = -0.35
		_cotovelo_d.rotation.x = -0.35
	elif _gesto > 0 and v <= 0.08:
		_gesto_t += delta
		var duracao: float = 2.4
		var k: float = clampf(_gesto_t / duracao, 0.0, 1.0)
		var peso: float = sin(k * PI)  # entra e sai suave
		if _gesto == 1:
			# Coçar o cabelo: braço direito sobe POR FORA (z positivo afasta
			# do tronco), cotovelo apontado pra fora, mão chega ao topo.
			_ombro_d.rotation = Vector3(-0.35 * peso, 0.0, 2.45 * peso)
			_cotovelo_d.rotation.x = -1.15 * peso + 0.25 * sin(_gesto_t * 9.0) * peso
			_ombro_e.rotation = Vector3(0.0, 0.0, -0.08)
			_cotovelo_e.rotation.x = -0.25
			_cabeca.rotation.z = 0.1 * peso
		else:
			# Limpar o ombro: mão esquerda cruza POR FRENTE do peito.
			_ombro_e.rotation = Vector3(-0.95 * peso, 0.0, 0.55 * peso)
			_cotovelo_e.rotation.x = -0.7 * peso + 0.3 * sin(_gesto_t * 7.0) * peso
			_ombro_d.rotation = Vector3(0.0, 0.0, 0.08)
			_cotovelo_d.rotation.x = -0.25
		if k >= 1.0:
			_gesto = 0
			_proximo_gesto = _rng.randf_range(7.0, 15.0)
	else:
		_ombro_e.rotation = Vector3(balanco * amp_braco, 0.0, -0.07)
		_ombro_d.rotation = Vector3(-balanco * amp_braco * (0.7 if mancando else 1.0), 0.0, 0.07)
		_cotovelo_e.rotation.x = -0.3 - 0.25 * clampf(andando, 0.0, 1.5)
		_cotovelo_d.rotation.x = -0.3 - 0.25 * clampf(andando, 0.0, 1.5)
