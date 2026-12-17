extends RefCounted
## FURTIVIDADE + RUÍDO — tabelas e contas puras (sem cena).
## Agachar reduz ruído e visibilidade; correr e atirar chamam o
## bairro inteiro. Cobertura quebra linha de visão. Quem emite ruído
## no mundo (player, tiro, queda) usa raio_ruido() e avisa as IAs via
## ia.ouvir_ruido(pos, tipo, raio) — ver estado_jogador.emitir_ruido.
##
## Uso:
##   const Furtividade := preload("res://scripts/sistemas/furtividade.gd")
##   var raio: float = Furtividade.raio_ruido("corrida", false, "concreto")
##   var vis: float = Furtividade.visibilidade(true, 0.3, 0.6, 0.0)

const Validacao := preload("res://scripts/core/validacao.gd")

## Raio audível base por tipo de ruído (metros, ar livre).
const RAIOS_RUIDO_M: Dictionary = {
	"passo_agachado": 1.6,
	"passo": 4.5,
	"corrida": 11.0,
	"queda_objeto": 8.0,
	"queda_corpo": 6.0,
	"faca": 1.5,
	"grito": 16.0,
	"tiro_pistola": 45.0,
	"tiro_espingarda": 62.0,
	"tiro": 45.0,
	"vidro": 9.0,
	"porta": 7.0,
}

## Superfície multiplica o ruído do passo (vidro/entulho denuncia).
const MULT_SUPERFICIE: Dictionary = {
	"concreto": 1.0, "asfalto": 1.0, "terra": 0.7, "grama": 0.55,
	"madeira": 1.25, "metal": 1.4, "vidro": 1.8, "entulho": 1.5,
	"agua": 1.3,
}


## Raio audível de uma ação. agachado só importa pra passo/corrida
## (correndo agachado não existe: vira passo rápido abafado).
static func raio_ruido(tipo: String, agachado: bool = false,
		superficie: String = "concreto") -> float:
	var t: String = tipo
	if agachado and t == "passo":
		t = "passo_agachado"
	elif agachado and t == "corrida":
		t = "passo"
	var raio: float = Validacao.numero(RAIOS_RUIDO_M, t, 5.0, 0.0, 1000.0)
	if t in ["passo", "passo_agachado", "corrida"]:
		raio *= Validacao.numero(MULT_SUPERFICIE, superficie, 1.0,
			0.0, 100.0)
	return raio


## Tipo de ruído do movimento atual do Marley ("" = parado, sem ruído).
static func tipo_ruido_movimento(velocidade_m_s: float,
		agachado: bool, correndo: bool) -> String:
	if velocidade_m_s < 0.15:
		return ""
	if agachado:
		return "passo_agachado"
	if correndo or velocidade_m_s > 2.2:
		return "corrida"
	return "passo"


## Visibilidade 0..1 do Marley pra percepção visual: agachado, no
## escuro, atrás de cobertura e parado some; em pé, iluminado e
## correndo aparece. (percepcao.gd aplica a mesma lógica por fator;
## esta função serve pra HUD de furtividade/integração decidir.)
static func visibilidade(agachado: bool, luz_no_alvo: float,
		cobertura: float, velocidade_m_s: float) -> float:
	var v: float = 1.0
	if agachado:
		v *= 0.45
	v *= clampf(0.18 + 0.82 * clampf(luz_no_alvo, 0.0, 1.0), 0.0, 1.0)
	v *= 1.0 - 0.85 * clampf(cobertura, 0.0, 1.0)
	v *= clampf(0.55 + velocidade_m_s * 0.28, 0.55, 1.45)
	return clampf(v, 0.0, 1.0)


## Cobertura pura (sem física): o segmento ameaca->alvo passa por
## algum círculo obstáculo? Retorna fração escondida 0..1 (0.9 se
## bloqueia bem, parcial se raspa). O wrapper com raycast pode
## substituir por linha_visao_livre booleano — mesmo contrato.
static func cobertura_segmento(pos_ameaca: Vector3, pos_alvo: Vector3,
		obstaculos: Array) -> float:
	var a: Vector2 = Vector2(pos_ameaca.x, pos_ameaca.z)
	var b: Vector2 = Vector2(pos_alvo.x, pos_alvo.z)
	var ab: Vector2 = b - a
	var comp2: float = ab.length_squared()
	if comp2 < 0.0001:
		return 0.0
	var melhor: float = 0.0
	for o: Dictionary in obstaculos:
		var opos: Vector3 = Validacao.vetor3(o, "pos", Vector3.ZERO)
		var raio: float = Validacao.numero(o, "raio", 1.0, 0.0, 1000.0)
		var c: Vector2 = Vector2(opos.x, opos.z)
		var t: float = clampf((c - a).dot(ab) / comp2, 0.0, 1.0)
		if t <= 0.02 or t >= 0.98:
			continue  # obstáculo colado numa das pontas não cobre
		var dist: float = (a + ab * t).distance_to(c)
		if dist < raio:
			melhor = maxf(melhor, 0.9 * (1.0 - dist / raio) + 0.1)
	return clampf(melhor, 0.0, 0.95)
