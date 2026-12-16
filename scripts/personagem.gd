extends Node3D
## Personagem construído em código com pivôs articulados (placeholder honesto
## até o modelo 3D real binário entrar pelo Xogot/asset — sem fingir AAA).
## Proporções humanas, frente = +Z, roupa em camada sobre o corpo (manga,
## barra, gola, cinto, barra da calça), rosto com branco/íris, sobrancelhas,
## boca que mexe, orelhas, mãos com dedos simples, tênis/bota.
##
## API (mantida): montar(opcoes), velocidade_visual, mancando, carregando,
## curvado, agachado. Novas flags (todas com padrão seguro, ligáveis via
## set() pelo diretor do prólogo): sentado, falando, rindo, gesticulando,
## gestos_idle, olhar_desvio (Vector2: x=guinada, y=inclinação da cabeça).
## sentado tem prioridade sobre agachado; carregando sobre gestos de conversa.
##
## Opções de montar() além das antigas (altura, pele, camisa, calca, cabelo,
## olhos, largura, feminino, cavanhaque, barba, oculos, barriga):
##   volume        float  massa corporal (padrão = largura); NÃO escala a
##                        cabeça — só tronco/membros/quadril.
##   estilo_cabelo String "social" (ondulado médio, laterais curtas),
##                        "cacheado", "comprido", "curto", "grisalho"
##                        (ralo nas entradas), "coque", "careca".
##                        Sem opção: feminino->comprido; barba+cabelo
##                        claro->grisalho; barba+cabelo escuro->curto;
##                        senão social.
##   postura       float  0..1 curvatura permanente suave (Josias ~0.55),
##                        sem o exagero de curvado (contaminado).
##   calcado       String "tenis" (padrão) ou "bota"; cor_calcado Color.
##   botoes        bool   fileira de botões na camisa (camisa social).
##   cinto         bool   padrão true (fivela metálica).
##   detalhe_baixo bool   corta dedos/fivela/barra da calça/ondas do cabelo
##                        (~10 malhas a menos) pra NPC distante.
##
## Animação 100% procedural com pesos suaves entre estados (sem estalo ao
## ligar/desligar flag): andar/correr com contra-rotação ombros×quadril,
## braços com atraso de fase, cotovelo semiflexionado variável, pé rolando
## (calcanhar->ponta) com pivô no tornozelo, transferência de peso, idle
## vivo (respirar, piscar, olhar pra pontos, trocar peso de perna, coçar o
## cabelo, limpar o ombro, mão na nuca, cruzar os braços, mão na cintura —
## trajetórias por FORA do tronco), sentado à mesa/sofá, conversa/risada.

const C := preload("res://scripts/construtor.gd")

var velocidade_visual: float = 0.0  # m/s, definido pelo player/IA
var mancando: bool = false
var carregando: bool = false
var curvado: bool = false
var agachado: bool = false
# Flags novas (prólogo): padrão desligado, transição suave ao ligar.
var sentado: bool = false
var falando: bool = false
var rindo: bool = false
var gesticulando: bool = false
var gestos_idle: bool = true  # desligar em cena solene pra não distrair
var olhar_desvio: Vector2 = Vector2.ZERO  # desvio manual do olhar (rad)

var _raiz: Node3D
var _bacia: Node3D
var _tronco: Node3D
var _cabeca: Node3D
var _ombro_e: Node3D
var _ombro_d: Node3D
var _cotovelo_e: Node3D
var _cotovelo_d: Node3D
var _pulso_e: Node3D
var _pulso_d: Node3D
var _quadril_e: Node3D
var _quadril_d: Node3D
var _joelho_e: Node3D
var _joelho_d: Node3D
var _tornozelo_e: Node3D
var _tornozelo_d: Node3D
var _boca: Node3D
var _olhos: Array[Node3D] = []
var _ombro_y_base: float = 0.47
var _escala: float = 1.0
var _postura: float = 0.0

var _fase: float = 0.0
var _tempo: float = 0.0
var _vel_suave: float = 0.0
# Pesos suaves 0..1 de cada estado (evita estalo quando a flag muda).
var _p_sentado: float = 0.0
var _p_agachado: float = 0.0
var _p_curvado: float = 0.0
var _p_carregando: float = 0.0
var _p_mancando: float = 0.0
var _p_falando: float = 0.0
var _p_rindo: float = 0.0
var _p_gesticulando: float = 0.0
# Idle: gesto atual (0 nenhum, 1 coçar, 2 limpar ombro, 3 nuca,
# 4 cruzar braços, 5 mão na cintura), olhar e piscar.
var _gesto: int = 0
var _gesto_t: float = 0.0
var _gesto_dur: float = 2.4
var _proximo_gesto: float = 6.0
var _olhar_alvo: Vector2 = Vector2.ZERO
var _olhar_atual: Vector2 = Vector2.ZERO
var _olhar_t: float = 2.0
var _piscar_t: float = 3.0
var _piscar_k: float = 0.0
var _rng := RandomNumberGenerator.new()


func montar(opcoes: Dictionary) -> void:
	_rng.randomize()
	var altura: float = float(opcoes.get("altura", 1.9))
	var pele: Color = opcoes.get("pele", Color(0.72, 0.52, 0.4))
	var camisa: Color = opcoes.get("camisa", Color(0.23, 0.27, 0.31))
	var calca: Color = opcoes.get("calca", Color(0.16, 0.19, 0.27))
	var cabelo_cor: Color = opcoes.get("cabelo", Color(0.09, 0.06, 0.04))
	var largura: float = float(opcoes.get("largura", 1.0))
	var volume: float = clampf(float(opcoes.get("volume", largura)), 0.6, 1.6)
	var feminino: bool = bool(opcoes.get("feminino", false))
	var cavanhaque: bool = bool(opcoes.get("cavanhaque", false))
	var oculos: bool = bool(opcoes.get("oculos", false))
	var barba: bool = bool(opcoes.get("barba", false))
	var barriga: float = float(opcoes.get("barriga", 0.0))
	var detalhe_baixo: bool = bool(opcoes.get("detalhe_baixo", false))
	_postura = clampf(float(opcoes.get("postura", 0.0)), 0.0, 1.0)
	var estilo: String = str(opcoes.get("estilo_cabelo", ""))
	if estilo == "":
		if feminino:
			estilo = "comprido"
		elif barba and cabelo_cor.get_luminance() > 0.5:
			estilo = "grisalho"
		elif barba:
			estilo = "curto"
		else:
			estilo = "social"

	_raiz = Node3D.new()
	_raiz.name = "Corpo"
	add_child(_raiz)
	_escala = altura / 1.9
	_raiz.scale = Vector3.ONE * _escala

	var vol_perna: float = lerpf(1.0, volume, 0.75)
	var vol_braco: float = lerpf(1.0, volume, 0.7)
	var vol_quadril: float = lerpf(1.0, volume, 0.55)

	# Pernas (pivô no quadril estreito, joelho e tornozelo articulados).
	_quadril_e = _pivo(_raiz, Vector3(-0.105, 0.98, 0.0))
	_quadril_d = _pivo(_raiz, Vector3(0.105, 0.98, 0.0))
	_perna(_quadril_e, -1.0, calca, vol_perna, opcoes, detalhe_baixo)
	_perna(_quadril_d, 1.0, calca, vol_perna, opcoes, detalhe_baixo)

	# Bacia: quadril da calça + cinto com fivela (camada sobre o corpo).
	_bacia = _pivo(_raiz, Vector3(0, 0.98, 0))
	var quadril_larg: float = 0.31 * vol_quadril * (1.12 if feminino else 1.0)
	C.caixa(_bacia, "Quadril", Vector3(0, 0.02, 0),
		Vector3(quadril_larg, 0.2, 0.21), calca, false)
	if bool(opcoes.get("cinto", true)):
		C.caixa(_bacia, "Cinto", Vector3(0, 0.115, 0),
			Vector3(quadril_larg + 0.015, 0.055, 0.225), Color(0.16, 0.11, 0.08), false)
		if not detalhe_baixo:
			C.caixa(_bacia, "Fivela", Vector3(0, 0.115, 0.118),
				Vector3(0.07, 0.04, 0.015), Color(0.62, 0.6, 0.58), false,
				Vector3.ZERO, 0.35, 0.7)
	if feminino:
		var saia: Node3D = C.cilindro(_bacia, "Saia", Vector3(0, -0.06, 0),
			0.165 * vol_quadril, 0.23 * vol_quadril, 0.28, calca, false)
		saia.scale = Vector3(1.0, 1.0, 0.78)

	# Tronco: camisa em camada (abdômen afunilado, peito, ombros, barra
	# solta, gola). Barriga/busto como volume sob a camisa.
	_tronco = _pivo(_raiz, Vector3(0, 1.06, 0))
	C.caixa(_tronco, "CamisaAbdomen", Vector3(0, 0.14, 0),
		Vector3(0.38 * volume, 0.3, 0.23 + barriga * 0.5), camisa, false,
		Vector3.ZERO, 0.95)
	C.caixa(_tronco, "CamisaPeito", Vector3(0, 0.38, 0),
		Vector3(0.44 * volume, 0.3, 0.26 + barriga * 0.3), camisa, false,
		Vector3.ZERO, 0.95)
	C.capsula(_tronco, "Ombros", Vector3(0, 0.5, 0), 0.105 * vol_braco,
		0.52 * pow(volume, 0.65), camisa, Vector3(0, 0, 90))
	C.caixa(_tronco, "BarraCamisa", Vector3(0, 0.0, 0),
		Vector3(0.42 * volume, 0.11, 0.26 + barriga), camisa.darkened(0.12), false)
	C.cilindro(_tronco, "Gola", Vector3(0, 0.565, 0), 0.085, 0.095, 0.07,
		camisa.darkened(0.18), false)
	if barriga > 0.0:
		C.esfera(_tronco, "Barriga", Vector3(0, 0.1, 0.07), 0.185, camisa,
			Vector3(volume, 1.1, 0.55 + barriga * 2.2))
	if feminino:
		C.esfera(_tronco, "Busto", Vector3(0, 0.36, 0.09), 0.16, camisa,
			Vector3(1.15 * volume, 0.75, 0.55))
	if bool(opcoes.get("botoes", false)) and not detalhe_baixo:
		for i: int in 3:
			C.caixa(_tronco, "Botao", Vector3(0, 0.42 - 0.13 * float(i),
				0.135 + barriga * 0.2), Vector3(0.02, 0.02, 0.012),
				camisa.darkened(0.45), false)

	# Braços (pivô no ombro, cotovelo e pulso articulados, manga curta).
	var ombro_x: float = 0.255 * pow(volume, 0.65) * (0.92 if feminino else 1.0)
	_ombro_e = _pivo(_tronco, Vector3(-ombro_x, _ombro_y_base, 0))
	_ombro_d = _pivo(_tronco, Vector3(ombro_x, _ombro_y_base, 0))
	_braco(_ombro_e, -1.0, camisa, pele, vol_braco, detalhe_baixo)
	_braco(_ombro_d, 1.0, camisa, pele, vol_braco, detalhe_baixo)

	_cabeca_montar(opcoes, pele, cabelo_cor, estilo, cavanhaque, barba, oculos)


func _pivo(pai: Node, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	pai.add_child(p)
	return p


## Detalhe miúdo (olho, boca, dedo, lente) não projeta sombra: economiza
## no mapa de sombras do iPhone sem mudar a leitura do rosto/mão.
func _sem_sombra(no: Node3D) -> void:
	for filho: Node in no.get_children():
		if filho is MeshInstance3D:
			(filho as MeshInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _perna(quadril: Node3D, lado: float, calca: Color, vol: float,
		opcoes: Dictionary, detalhe_baixo: bool) -> void:
	C.capsula(quadril, "Coxa", Vector3(0, -0.24, 0), 0.088 * vol, 0.54, calca)
	var joelho: Node3D = _pivo(quadril, Vector3(0, -0.48, 0))
	C.capsula(joelho, "Canela", Vector3(0, -0.21, 0), 0.064 * vol, 0.46, calca)
	if not detalhe_baixo:
		C.cilindro(joelho, "BarraCalca", Vector3(0, -0.4, 0), 0.072 * vol,
			0.076 * vol, 0.09, calca.darkened(0.15), false)
	var tornozelo: Node3D = _pivo(joelho, Vector3(0, -0.46, 0))
	var cor_calcado: Color = opcoes.get("cor_calcado", Color(0.2, 0.2, 0.22))
	if str(opcoes.get("calcado", "tenis")) == "bota":
		C.cilindro(tornozelo, "CanoBota", Vector3(0, 0.09, 0), 0.075 * vol,
			0.08 * vol, 0.18, cor_calcado, false)
		C.caixa(tornozelo, "Bota", Vector3(0, -0.005, 0.05),
			Vector3(0.095, 0.075, 0.27), cor_calcado, false, Vector3(3, 0, 0))
		C.caixa(tornozelo, "Sola", Vector3(0, -0.04, 0.05),
			Vector3(0.1, 0.03, 0.28), Color(0.1, 0.09, 0.08), false)
	else:
		C.caixa(tornozelo, "Tenis", Vector3(0, 0.012, 0.045),
			Vector3(0.09, 0.065, 0.25), cor_calcado, false, Vector3(4, 0, 0))
		C.caixa(tornozelo, "Sola", Vector3(0, -0.028, 0.05),
			Vector3(0.098, 0.032, 0.27), Color(0.82, 0.8, 0.76), false)
	if lado < 0.0:
		_joelho_e = joelho
		_tornozelo_e = tornozelo
	else:
		_joelho_d = joelho
		_tornozelo_d = tornozelo


func _braco(ombro: Node3D, lado: float, camisa: Color, pele: Color,
		vol: float, detalhe_baixo: bool) -> void:
	C.capsula(ombro, "Manga", Vector3(0, -0.08, 0), 0.09 * vol, 0.26, camisa)
	C.capsula(ombro, "Braco", Vector3(0, -0.22, 0), 0.064 * vol, 0.38, pele)
	var cotovelo: Node3D = _pivo(ombro, Vector3(0, -0.38, 0))
	C.capsula(cotovelo, "Antebraco", Vector3(0, -0.14, 0), 0.054 * vol, 0.32, pele)
	var pulso: Node3D = _pivo(cotovelo, Vector3(0, -0.3, 0))
	C.esfera(pulso, "Palma", Vector3(0, -0.05, 0), 0.055, pele,
		Vector3(0.78, 1.15, 0.45))
	if not detalhe_baixo:
		# Três dedos + polegar simples, levemente curvados pra frente.
		var comprimentos: Array[float] = [0.07, 0.082, 0.068]
		for i: int in 3:
			var dedo: Node3D = C.capsula(pulso, "Dedo",
				Vector3(-0.028 + 0.028 * float(i), -0.125, 0.008), 0.011,
				comprimentos[i], pele, Vector3(-14, 0, 0))
			_sem_sombra(dedo)
		var polegar: Node3D = C.capsula(pulso, "Polegar",
			Vector3(-lado * 0.018, -0.062, 0.032), 0.013, 0.07, pele,
			Vector3(-28, 0, lado * 18))
		_sem_sombra(polegar)
	if lado < 0.0:
		_cotovelo_e = cotovelo
		_pulso_e = pulso
	else:
		_cotovelo_d = cotovelo
		_pulso_d = pulso


func _cabeca_montar(opcoes: Dictionary, pele: Color, cabelo_cor: Color,
		estilo: String, cavanhaque: bool, barba: bool, oculos: bool) -> void:
	# Pescoço (levemente pra frente com postura) e cabeça.
	var pescoco: Node3D = C.cilindro(_tronco, "Pescoco",
		Vector3(0, 0.58, 0.012 * _postura), 0.055, 0.068, 0.16, pele, false)
	pescoco.rotation.x = 0.12 * _postura
	_cabeca = _pivo(_tronco, Vector3(0, 0.58, 0.025 * _postura))
	C.esfera(_cabeca, "Cranio", Vector3(0, 0.115, -0.005), 0.128, pele,
		Vector3(0.9, 1.08, 0.96))
	C.esfera(_cabeca, "Maxilar", Vector3(0, 0.005, 0.025), 0.095, pele,
		Vector3(0.82, 0.85, 0.9))
	C.caixa(_cabeca, "Nariz", Vector3(0, 0.08, 0.125),
		Vector3(0.034, 0.065, 0.045), pele.darkened(0.07), false, Vector3(12, 0, 0))

	# Olhos com branco + íris (pivô por olho pra piscar escalando Y).
	var olho_cor: Color = opcoes.get("olhos", Color(0.12, 0.3, 0.16))
	for lado: float in [-1.0, 1.0]:
		var olho: Node3D = _pivo(_cabeca, Vector3(0.047 * lado, 0.14, 0.108))
		_sem_sombra(C.esfera(olho, "BrancoOlho", Vector3.ZERO, 0.021,
			Color(0.93, 0.92, 0.9), Vector3(1.0, 0.82, 0.55), false, 0.35))
		_sem_sombra(C.esfera(olho, "Iris", Vector3(0, 0, 0.014), 0.0105,
			olho_cor, Vector3(1.0, 1.0, 0.5), false, 0.22))
		_olhos.append(olho)
		_sem_sombra(C.caixa(_cabeca, "Sobrancelha",
			Vector3(0.05 * lado, 0.175, 0.115), Vector3(0.055, 0.011, 0.018),
			cabelo_cor, false, Vector3(0, 0, -6.0 * lado)))
		C.esfera(_cabeca, "Orelha", Vector3(0.117 * lado, 0.105, 0), 0.03,
			pele, Vector3(0.42, 1.0, 0.68))

	# Boca em pivô (escala Y mexe falando, X/Y abre rindo).
	_boca = _pivo(_cabeca, Vector3(0, 0.032, 0.108))
	var cor_boca: Color = pele.lerp(Color(0.5, 0.22, 0.2), 0.55)
	_sem_sombra(C.caixa(_boca, "Labios", Vector3.ZERO,
		Vector3(0.052, 0.014, 0.018), cor_boca, false))

	if cavanhaque:
		# Volume arredondado no queixo + bigode, boca livre no meio.
		C.esfera(_cabeca, "Cavanhaque", Vector3(0, -0.04, 0.045), 0.075,
			cabelo_cor, Vector3(0.85, 1.0, 0.85), false, 0.98)
		C.caixa(_cabeca, "Bigode", Vector3(0, 0.055, 0.112),
			Vector3(0.07, 0.018, 0.025), cabelo_cor, false)
	if barba:
		C.esfera(_cabeca, "Barba", Vector3(0, -0.045, 0.02), 0.105,
			cabelo_cor, Vector3(0.95, 1.05, 0.8), false, 0.98)
		C.caixa(_cabeca, "BigodeBarba", Vector3(0, 0.055, 0.112),
			Vector3(0.08, 0.022, 0.028), cabelo_cor, false)
	if oculos:
		_oculos_montar()
	_cabelo_montar(estilo, cabelo_cor, bool(opcoes.get("detalhe_baixo", false)))


func _oculos_montar() -> void:
	# Armação: aro superior, ponte, hastes até as orelhas e lentes
	# translúcidas (alpha via material do construtor, sem sombra).
	var armacao := Color(0.06, 0.06, 0.07)
	var lente := Color(0.75, 0.85, 0.9, 0.16)
	for lado: float in [-1.0, 1.0]:
		_sem_sombra(C.caixa(_cabeca, "Lente", Vector3(0.052 * lado, 0.145, 0.135),
			Vector3(0.085, 0.06, 0.008), lente, false, Vector3.ZERO, 0.15, 0.2))
		C.caixa(_cabeca, "AroOculos", Vector3(0.052 * lado, 0.178, 0.135),
			Vector3(0.09, 0.012, 0.012), armacao, false, Vector3.ZERO, 0.35, 0.3)
		C.caixa(_cabeca, "HasteOculos", Vector3(0.1 * lado, 0.165, 0.045),
			Vector3(0.012, 0.012, 0.19), armacao, false, Vector3.ZERO, 0.35, 0.3)
	C.caixa(_cabeca, "PonteOculos", Vector3(0, 0.162, 0.135),
		Vector3(0.032, 0.01, 0.012), armacao, false, Vector3.ZERO, 0.35, 0.3)


func _cabelo_montar(estilo: String, cor: Color, detalhe_baixo: bool) -> void:
	match estilo:
		"careca":
			pass
		"cacheado":
			# Base rente + cachos (esferas) no topo e laterais curtas.
			C.esfera(_cabeca, "CabeloBase", Vector3(0, 0.17, -0.015), 0.135,
				cor, Vector3(0.98, 0.75, 1.0), false, 0.98)
			var cachos: Array[Vector3] = [
				Vector3(-0.07, 0.225, 0.045), Vector3(0.0, 0.24, 0.03),
				Vector3(0.07, 0.225, 0.045), Vector3(-0.095, 0.195, -0.03),
				Vector3(0.095, 0.195, -0.03), Vector3(-0.05, 0.235, -0.07),
				Vector3(0.05, 0.235, -0.07), Vector3(-0.11, 0.145, 0.01),
				Vector3(0.11, 0.145, 0.01),
			]
			for pos: Vector3 in cachos:
				C.esfera(_cabeca, "Cacho", pos, 0.045, cor,
					Vector3.ONE, false, 0.98)
		"comprido":
			C.esfera(_cabeca, "CabeloTopo", Vector3(0, 0.185, -0.02), 0.138,
				cor, Vector3(0.97, 0.72, 1.02), false, 0.98)
			for lado: float in [-1.0, 1.0]:
				C.caixa(_cabeca, "CabeloFrente", Vector3(0.105 * lado, 0.1, 0.06),
					Vector3(0.045, 0.24, 0.07), cor, false, Vector3(0, 0, -4.0 * lado))
				C.caixa(_cabeca, "CabeloLateralLongo",
					Vector3(0.125 * lado, -0.05, -0.03),
					Vector3(0.04, 0.34, 0.13), cor, false)
			C.caixa(_cabeca, "CabeloCostas", Vector3(0, 0.02, -0.125),
				Vector3(0.23, 0.34, 0.07), cor, false)
			C.caixa(_cabeca, "CabeloPontas", Vector3(0, -0.22, -0.115),
				Vector3(0.2, 0.22, 0.06), cor, false)
		"curto":
			# Rente à cabeça, sem chapéu (Amaric).
			C.esfera(_cabeca, "CabeloTopo", Vector3(0, 0.165, -0.01), 0.133,
				cor, Vector3(0.95, 0.78, 0.99), false, 0.98)
			for lado: float in [-1.0, 1.0]:
				C.caixa(_cabeca, "CabeloLateral", Vector3(0.11 * lado, 0.13, -0.01),
					Vector3(0.024, 0.09, 0.15), cor, false)
			C.caixa(_cabeca, "CabeloNuca", Vector3(0, 0.12, -0.11),
				Vector3(0.18, 0.13, 0.04), cor, false)
		"grisalho":
			# Ralo: entradas abertas, laterais e nuca, topo fino recuado.
			C.esfera(_cabeca, "CabeloTopoFino", Vector3(0, 0.2, -0.055), 0.12,
				cor, Vector3(0.92, 0.55, 0.85), false, 0.98)
			for lado: float in [-1.0, 1.0]:
				C.caixa(_cabeca, "CabeloLateral", Vector3(0.112 * lado, 0.135, -0.02),
					Vector3(0.028, 0.11, 0.15), cor, false)
			C.caixa(_cabeca, "CabeloNuca", Vector3(0, 0.13, -0.11),
				Vector3(0.19, 0.15, 0.045), cor, false)
		"coque":
			C.esfera(_cabeca, "CabeloTopo", Vector3(0, 0.175, -0.015), 0.135,
				cor, Vector3(0.96, 0.76, 1.0), false, 0.98)
			C.esfera(_cabeca, "Coque", Vector3(0, 0.19, -0.135), 0.055, cor,
				Vector3.ONE, false, 0.98)
			for lado: float in [-1.0, 1.0]:
				C.caixa(_cabeca, "CabeloLateral", Vector3(0.112 * lado, 0.14, -0.01),
					Vector3(0.026, 0.1, 0.15), cor, false)
		_:  # "social": ondulado médio, volume/onda no topo, laterais curtas.
			C.esfera(_cabeca, "CabeloTopo", Vector3(0, 0.185, -0.02), 0.138,
				cor, Vector3(0.96, 0.72, 1.02), false, 0.98)
			if not detalhe_baixo:
				for i: int in 3:
					var onda: Node3D = C.esfera(_cabeca, "OndaCabelo",
						Vector3(-0.07 + 0.07 * float(i), 0.225, 0.055), 0.055,
						cor, Vector3(1.15, 0.62, 1.25), false, 0.98)
					onda.rotation.z = deg_to_rad(-8.0 + 8.0 * float(i))
					onda.rotation.x = deg_to_rad(-10.0)
			for lado: float in [-1.0, 1.0]:
				C.caixa(_cabeca, "CabeloLateral", Vector3(0.112 * lado, 0.145, -0.01),
					Vector3(0.028, 0.1, 0.16), cor, false)
			C.caixa(_cabeca, "CabeloNuca", Vector3(0, 0.13, -0.115),
				Vector3(0.19, 0.16, 0.045), cor, false)


func _peso(atual: float, ligado: bool, delta: float, taxa: float = 6.0) -> float:
	return lerpf(atual, 1.0 if ligado else 0.0, 1.0 - exp(-delta * taxa))


func _process(delta_bruto: float) -> void:
	if _raiz == null:
		return
	var delta: float = clampf(delta_bruto, 0.0, 0.05)
	_tempo += delta
	_p_sentado = _peso(_p_sentado, sentado, delta, 4.5)
	_p_agachado = _peso(_p_agachado, agachado, delta, 4.5)
	_p_curvado = _peso(_p_curvado, curvado, delta, 4.0)
	_p_carregando = _peso(_p_carregando, carregando, delta, 6.0)
	_p_mancando = _peso(_p_mancando, mancando, delta, 5.0)
	_p_falando = _peso(_p_falando, falando, delta, 7.0)
	_p_rindo = _peso(_p_rindo, rindo, delta, 7.0)
	_p_gesticulando = _peso(_p_gesticulando, gesticulando, delta, 6.0)
	var peso_ag: float = _p_agachado * (1.0 - _p_sentado)

	var vel_alvo: float = maxf(velocidade_visual, 0.0) \
		* (1.0 - _p_sentado) * (1.0 - 0.85 * peso_ag)
	_vel_suave = lerpf(_vel_suave, vel_alvo, 1.0 - exp(-delta * 8.0))
	var v: float = _vel_suave
	var movimento: float = clampf(v / 1.45, 0.0, 1.0)
	var corrida: float = clampf((v - 1.9) / 1.7, 0.0, 1.0)
	var ritmo: float = clampf(v / 0.9, 0.0, 1.0)
	if v > 0.08:
		# Fase pelo comprimento do passo: pé não patina no chão.
		_fase += delta * v / lerpf(0.72, 1.18, corrida) * PI
		if _gesto > 0:
			_gesto = 0
			_proximo_gesto = _rng.randf_range(7.0, 15.0)
	elif gestos_idle and not (carregando or falando or rindo or gesticulando):
		_proximo_gesto -= delta
		if _gesto == 0 and _proximo_gesto <= 0.0:
			_gesto = _rng.randi_range(1, 3) if _p_sentado > 0.5 \
				else _rng.randi_range(1, 5)
			_gesto_t = 0.0
			_gesto_dur = [0.0, 2.6, 2.2, 3.0, 4.5, 3.6][_gesto]
	elif _gesto > 0 and (carregando or falando or rindo or gesticulando):
		_gesto = 0
		_proximo_gesto = _rng.randf_range(7.0, 15.0)

	var balanco: float = sin(_fase)
	var idle_k: float = (1.0 - movimento) * (1.0 - _p_sentado) * (1.0 - peso_ag)
	var respirar: float = sin(_tempo * 1.55) * (1.0 - 0.6 * movimento)

	# ---- Pernas: oposição, joelho dobra na passagem (swing), pé rolando.
	var amp_perna: float = (0.28 + 0.3 * movimento + 0.28 * corrida) * ritmo
	var peso_perna: float = 0.5 + 0.5 * sin(_tempo * 0.21)
	var quad: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var joelho: Array[float] = [0.0, 0.0]
	var tornozelo: Array[float] = [0.0, 0.0]
	for i: int in 2:
		var phi: float = _fase + PI * float(i)
		var assimetria: float = 1.0 - 0.3 * _p_mancando if i == 1 else 1.0
		var qx: float = -sin(phi) * amp_perna * assimetria
		var jx: float = 0.05 + 0.1 * corrida + pow(maxf(0.0, cos(phi - 0.35)), 1.4) \
			* (0.75 * movimento + 0.65 * corrida) * ritmo
		if i == 1:
			jx *= 1.0 - 0.45 * _p_mancando  # perna dura ao mancar
		# Idle: trocar o peso de perna (joelho do lado carregado relaxa).
		var carga: float = peso_perna if i == 0 else 1.0 - peso_perna
		jx += idle_k * carga * 0.14
		qx -= idle_k * carga * 0.05
		qx -= _p_curvado * 0.18
		jx += _p_curvado * 0.28
		# Pé: calcanhar no contato, plano no apoio, ponta na saída.
		var pitch_pe: float = movimento * (-0.1
			+ 0.45 * pow(maxf(0.0, -cos(phi - 1.1)), 1.5)
			- 0.14 * pow(maxf(0.0, cos(phi - 1.57)), 2.0)
			- 0.08 * maxf(0.0, cos(phi)))
		var tx: float = clampf(pitch_pe - (qx + jx) * 0.7 * movimento, -0.65, 0.85)
		var lado: float = -1.0 if i == 0 else 1.0
		quad[i] = Vector3(qx, lado * 0.03, lado * 0.02)
		joelho[i] = jx
		tornozelo[i] = tx
	# Sentado (coxa horizontal, canela vertical, um pé batendo de leve) e
	# agachado (cócoras, calcanhar levantado) entram por mistura suave.
	var quad_sent: Array[Vector3] = [Vector3(-1.5, -0.09, -0.04),
		Vector3(-1.44, 0.09, 0.04)]
	var joelho_sent: Array[float] = [1.46, 1.52]
	var tornozelo_sent: Array[float] = [0.02,
		0.05 + 0.08 * sin(_tempo * 2.6) * (1.0 - _p_falando)]
	var quad_ag: Array[Vector3] = [Vector3(-1.72, -0.12, -0.06),
		Vector3(-1.62, 0.12, 0.06)]
	var joelho_ag: Array[float] = [2.08, 1.98]
	var tornozelo_ag: Array[float] = [0.5, 0.42]
	for i: int in 2:
		quad[i] = quad[i].lerp(quad_sent[i], _p_sentado).lerp(quad_ag[i], peso_ag)
		joelho[i] = lerpf(lerpf(joelho[i], joelho_sent[i], _p_sentado),
			joelho_ag[i], peso_ag)
		tornozelo[i] = lerpf(lerpf(tornozelo[i], tornozelo_sent[i], _p_sentado),
			tornozelo_ag[i], peso_ag)
	_quadril_e.rotation = quad[0]
	_quadril_d.rotation = quad[1]
	_joelho_e.rotation.x = joelho[0]
	_joelho_d.rotation.x = joelho[1]
	_tornozelo_e.rotation.x = tornozelo[0]
	_tornozelo_d.rotation.x = tornozelo[1]

	# ---- Tronco/bacia/raiz: contra-rotação, peso, respiração, risada.
	var inclinacao: float = 0.03 * movimento + 0.16 * corrida
	var tronco_pitch: float = inclinacao \
		+ _postura * 0.2 * (1.0 - 0.45 * _p_sentado) \
		+ _p_curvado * 0.34 + peso_ag * 0.38 + _p_sentado * 0.07 \
		+ _p_carregando * 0.07 + _p_mancando * 0.1 * movimento \
		+ _p_falando * 0.015 * sin(_tempo * 2.1) \
		+ _p_rindo * (-0.05 + 0.055 * sin(_tempo * 7.5))
	var tronco_yaw: float = balanco * 0.1 * movimento \
		+ _p_gesticulando * 0.05 * sin(_tempo * 1.7)
	var tronco_roll: float = -balanco * 0.035 * movimento \
		+ _p_mancando * balanco * 0.07 * movimento \
		+ idle_k * 0.02 * sin(_tempo * 0.21) \
		+ _p_rindo * 0.03 * sin(_tempo * 6.3)
	_tronco.rotation = Vector3(tronco_pitch, tronco_yaw, tronco_roll)
	var escala_respira: float = 1.0 + 0.012 * respirar \
		+ _p_falando * 0.006 * sin(_tempo * 2.2)
	_tronco.scale = Vector3(escala_respira, 1.0, escala_respira)
	_bacia.rotation = Vector3(
		_postura * 0.05 + _p_curvado * 0.12 - _p_sentado * 0.05,
		-balanco * 0.06 * movimento,
		balanco * 0.045 * movimento + idle_k * 0.025 * sin(_tempo * 0.21))
	var bob: float = (0.5 * cos(2.0 * _fase)) \
		* (0.028 * movimento + 0.05 * corrida) \
		+ _p_mancando * maxf(0.0, balanco) * 0.025 * movimento
	_raiz.position = Vector3(
		balanco * 0.022 * movimento + idle_k * 0.018 * sin(_tempo * 0.21),
		bob + 0.006 * respirar - _p_sentado * 0.44 * _escala
			- peso_ag * 0.5 * _escala - _p_curvado * 0.05 * _escala,
		0.0)

	# ---- Cabeça: olhar pra pontos (não varredura contínua), piscar, boca.
	_olhar_t -= delta
	if _olhar_t <= 0.0:
		if falando or gesticulando:
			_olhar_alvo = Vector2(_rng.randf_range(-0.18, 0.18),
				_rng.randf_range(-0.06, 0.08))
			_olhar_t = _rng.randf_range(1.2, 2.5)
		elif movimento > 0.5:
			_olhar_alvo = Vector2(_rng.randf_range(-0.12, 0.12),
				_rng.randf_range(-0.04, 0.1))
			_olhar_t = _rng.randf_range(2.0, 4.0)
		else:
			_olhar_alvo = Vector2(_rng.randf_range(-0.5, 0.5),
				_rng.randf_range(-0.05, 0.18))
			_olhar_t = _rng.randf_range(2.5, 5.5)
	_olhar_atual = _olhar_atual.lerp(_olhar_alvo, 1.0 - exp(-delta * 3.5))
	_piscar_t -= delta
	var piscar_y: float = 1.0
	if _piscar_t <= 0.0:
		_piscar_k += delta / 0.22
		if _piscar_k >= 1.0:
			_piscar_k = 0.0
			_piscar_t = _rng.randf_range(2.2, 5.0)
		else:
			piscar_y = 1.0 - 0.88 * sin(_piscar_k * PI)
	var olho_y: float = piscar_y * (1.0 - 0.35 * _p_rindo)
	for olho: Node3D in _olhos:
		olho.scale = Vector3(1.0, olho_y, 1.0)
	_boca.scale = Vector3(1.0 + 0.35 * _p_rindo,
		1.0 + _p_falando * (0.9 + 0.8 * absf(sin(_tempo * 6.5)))
			+ _p_rindo * 1.8 * (0.7 + 0.3 * sin(_tempo * 7.5)),
		1.0)
	var cabeca_pitch: float = _postura * 0.16 + _p_curvado * 0.26 \
		- inclinacao * 0.55 + _olhar_atual.y * (1.0 - movimento * 0.6) \
		+ olhar_desvio.y \
		+ _p_falando * (0.035 * sin(_tempo * 2.6) + 0.02 * sin(_tempo * 4.7)) \
		+ _p_rindo * (-0.16 + 0.04 * sin(_tempo * 7.5))
	var cabeca_yaw: float = _olhar_atual.x * (1.0 - movimento * 0.65) \
		- tronco_yaw * 0.55 + olhar_desvio.x \
		+ _p_gesticulando * 0.08 * sin(_tempo * 1.3)
	var cabeca_roll: float = -tronco_roll * 0.5 \
		+ _p_falando * 0.03 * sin(_tempo * 1.9)

	# ---- Braços: balanço com atraso, cotovelo variável; depois misturas
	# sentado/agachado -> gesto idle -> conversa -> risada -> carregando.
	var balanco_braco: float = sin(_fase - 0.38)  # braço atrasa vs perna
	var amp_braco: float = (0.18 + 0.3 * movimento + 0.22 * corrida) * ritmo
	var cot_base: float = -0.18 * (1.0 - movimento) \
		- (0.32 + 0.55 * corrida) * movimento
	var omb_e := Vector3(balanco_braco * amp_braco
		+ idle_k * 0.03 * respirar, 0.0, -0.09 - 0.03 * movimento)
	var omb_d := Vector3(-balanco_braco * amp_braco * (1.0 - 0.3 * _p_mancando)
		- idle_k * 0.03 * respirar, 0.0, 0.09 + 0.03 * movimento)
	var cot_e := Vector3(cot_base - 0.28 * maxf(0.0, -balanco_braco) * movimento,
		0.0, 0.0)
	var cot_d := Vector3(cot_base - 0.28 * maxf(0.0, balanco_braco) * movimento,
		0.0, 0.0)
	var pulso_e_x: float = -0.12 - 0.1 * sin(_fase - 0.8) * movimento
	var pulso_d_x: float = -0.12 + 0.1 * sin(_fase - 0.8) * movimento
	# Curvado: braços pendem pra frente e pra fora.
	omb_e.x -= 0.35 * _p_curvado
	omb_d.x -= 0.35 * _p_curvado
	omb_e.z -= 0.12 * _p_curvado
	omb_d.z += 0.12 * _p_curvado
	# Sentado: antebraços pra frente (mesa/coxa); agachado: apoio à frente.
	omb_e = omb_e.lerp(Vector3(-0.3, 0.0, -0.3), _p_sentado)
	omb_d = omb_d.lerp(Vector3(-0.28, 0.0, 0.3), _p_sentado)
	cot_e = cot_e.lerp(Vector3(-1.3, 0.6, 0.0), _p_sentado)
	cot_d = cot_d.lerp(Vector3(-1.15, -0.55, 0.0), _p_sentado)
	omb_e = omb_e.lerp(Vector3(-0.55, 0.0, -0.22), peso_ag)
	omb_d = omb_d.lerp(Vector3(-0.55, 0.0, 0.22), peso_ag)
	cot_e = cot_e.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)
	cot_d = cot_d.lerp(Vector3(-0.35, 0.0, 0.0), peso_ag)

	if _gesto > 0:
		_gesto_t += delta
		var k: float = clampf(_gesto_t / _gesto_dur, 0.0, 1.0)
		var peso_gesto: float = sin(k * PI)
		if _gesto == 4:  # cruzar os braços segura um tempo no meio
			peso_gesto = clampf(minf(k / 0.25, (1.0 - k) / 0.25), 0.0, 1.0)
			peso_gesto = peso_gesto * peso_gesto * (3.0 - 2.0 * peso_gesto)
		var g_omb_e := omb_e
		var g_omb_d := omb_d
		var g_cot_e := cot_e
		var g_cot_d := cot_d
		match _gesto:
			1:  # Coçar o cabelo: sobe POR FORA (z afasta), cotovelo pra fora.
				g_omb_d = Vector3(-0.3, 0.0, 2.7)
				g_cot_d = Vector3(-2.3 + 0.25 * sin(_gesto_t * 9.0), 0.0, 1.1)
				g_omb_e = Vector3(0.05, 0.0, -0.1)
				g_cot_e = Vector3(-0.3, 0.0, 0.0)
				cabeca_roll -= 0.12 * peso_gesto
			2:  # Limpar o ombro/peito: mão cruza POR FRENTE do tronco.
				g_omb_e = Vector3(-0.2, 0.0, 1.05)
				g_cot_e = Vector3(-2.35 + 0.25 * sin(_gesto_t * 7.0), 0.0, 0.0)
				g_omb_d = Vector3(0.05, 0.0, 0.1)
				g_cot_d = Vector3(-0.3, 0.0, 0.0)
				cabeca_pitch += 0.14 * peso_gesto
			3:  # Mão na nuca: cotovelo apontado pra fora, mão atrás da cabeça.
				g_omb_d = Vector3(-0.55, 0.0, 2.85)
				g_cot_d = Vector3(-2.65, 0.0, 1.2)
				g_omb_e = Vector3(0.1, 0.0, -0.35)
				g_cot_e = Vector3(-0.9, 0.0, 0.0)
				cabeca_pitch -= 0.08 * peso_gesto
				cabeca_roll -= 0.08 * peso_gesto
			4:  # Cruzar os braços, olhar longe.
				g_omb_e = Vector3(-0.45, 0.0, 0.5)
				g_omb_d = Vector3(-0.5, 0.0, -0.5)
				g_cot_e = Vector3(-1.3, 1.3, 0.0)
				g_cot_d = Vector3(-1.3, -1.35, 0.0)
				cabeca_yaw += 0.25 * peso_gesto
			5:  # Mão na cintura, cotovelo pra fora, olhar longe.
				g_omb_d = Vector3(0.55, 0.0, 0.3)
				g_cot_d = Vector3(-1.75, 0.0, 0.0)
				g_omb_e = Vector3(0.05, 0.0, -0.12)
				g_cot_e = Vector3(-0.35, 0.0, 0.0)
				cabeca_yaw += 0.35 * peso_gesto
				cabeca_pitch -= 0.05 * peso_gesto
		omb_e = omb_e.lerp(g_omb_e, peso_gesto)
		omb_d = omb_d.lerp(g_omb_d, peso_gesto)
		cot_e = cot_e.lerp(g_cot_e, peso_gesto)
		cot_d = cot_d.lerp(g_cot_d, peso_gesto)
		if k >= 1.0:
			_gesto = 0
			_proximo_gesto = _rng.randf_range(7.0, 15.0)

	# Conversa: gesticulando manda; falando sozinho gesticula de leve.
	var amp_conversa: float = maxf(_p_gesticulando, _p_falando * 0.4) \
		* (1.0 - _p_carregando) * (1.0 - 0.35 * movimento)
	if amp_conversa > 0.001:
		var g_e: float = sin(_tempo * 2.7 + 2.1)
		var g_d: float = sin(_tempo * 2.7)
		omb_e = omb_e.lerp(Vector3(-0.58 - 0.28 * g_e, -0.15,
			-0.3 - 0.1 * cos(_tempo * 2.2)), amp_conversa)
		omb_d = omb_d.lerp(Vector3(-0.58 - 0.32 * g_d, 0.15,
			0.3 + 0.1 * sin(_tempo * 2.4)), amp_conversa)
		cot_e = cot_e.lerp(Vector3(-0.85 - 0.35 * sin(_tempo * 3.4 + 1.0),
			0.0, 0.0), amp_conversa)
		cot_d = cot_d.lerp(Vector3(-0.85 - 0.4 * sin(_tempo * 3.4),
			0.0, 0.0), amp_conversa)
		pulso_e_x = lerpf(pulso_e_x, -0.35 + 0.2 * sin(_tempo * 3.1), amp_conversa)
		pulso_d_x = lerpf(pulso_d_x, -0.35 - 0.2 * sin(_tempo * 3.1), amp_conversa)

	# Risada: braços abrem e tremem; sentado, uma mão vai pra barriga.
	var peso_riso: float = _p_rindo * (1.0 - _p_carregando)
	if peso_riso > 0.001:
		var treme: float = 0.06 * sin(_tempo * 7.5)
		omb_e = omb_e.lerp(Vector3(-0.28 + treme, 0.0, -0.42), peso_riso)
		var omb_d_riso := Vector3(-0.28 - treme, 0.0, 0.42).lerp(
			Vector3(0.05, 0.0, 0.32), _p_sentado)
		omb_d = omb_d.lerp(omb_d_riso, peso_riso)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), peso_riso)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0).lerp(
			Vector3(-1.8, -0.8, 0.0), _p_sentado), peso_riso)

	# Carregando a porta: mãos afastadas segurando as laterais, sem balanço.
	if _p_carregando > 0.001:
		omb_e = omb_e.lerp(Vector3(-0.72, -0.1, -0.2), _p_carregando)
		omb_d = omb_d.lerp(Vector3(-0.72, 0.1, 0.2), _p_carregando)
		cot_e = cot_e.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		cot_d = cot_d.lerp(Vector3(-0.75, 0.0, 0.0), _p_carregando)
		pulso_e_x = lerpf(pulso_e_x, -0.15, _p_carregando)
		pulso_d_x = lerpf(pulso_d_x, -0.15, _p_carregando)

	_cabeca.rotation = Vector3(cabeca_pitch, cabeca_yaw, cabeca_roll)
	_ombro_e.rotation = omb_e
	_ombro_d.rotation = omb_d
	_cotovelo_e.rotation = cot_e
	_cotovelo_d.rotation = cot_d
	_pulso_e.rotation.x = pulso_e_x
	_pulso_d.rotation.x = pulso_d_x
	var ombro_sobe: float = 0.006 * respirar \
		+ _p_rindo * 0.012 * sin(_tempo * 7.5)
	_ombro_e.position.y = _ombro_y_base + ombro_sobe
	_ombro_d.position.y = _ombro_y_base + ombro_sobe
