extends RefCounted
## PERCEPÇÃO do contaminado — visão e audição como funções puras e
## testáveis (sem cena, sem física). Quem chama informa linha de visão
## livre (o wrapper Node3D faz o raycast; testes passam direto).
##
## Contaminados são HUMANOS alterados por radiação: enxergam mal no
## escuro, dependem muito de audição, e a lanterna no peito do Marley
## é um farol pra eles. Agachado + parado + fora do cone = quase
## invisível; correndo de lanterna acesa = detectado de longe.
##
## Uso:
##   const Percepcao := preload("res://scripts/ia/percepcao.gd")
##   var p := Percepcao.new()          # ou Percepcao.new({...params})
##   var r: Dictionary = p.avaliar_visao(ctx)
##   # r = {visivel, forca (0..1), distancia, angulo_graus, motivo}
##   var o: Dictionary = p.avaliar_ruido(pos_ouvinte, pos_ruido, raio)

## Parâmetros padrão (sobrescrevíveis por indivíduo via construtor).
const Validacao := preload("res://scripts/core/validacao.gd")

const PADRAO: Dictionary = {
	"alcance_visao_m": 22.0,        # distância máxima de detecção visual
	"cone_meio_angulo_graus": 55.0, # metade do cone (110° total)
	"distancia_proximidade_m": 2.2, # percebe mesmo fora do cone (perto demais)
	"audicao_mult": 1.0,            # multiplicador individual de audição
	"visao_mult": 1.0,              # multiplicador individual de visão
}

var _p: Dictionary
# Sentidos-base do indivíduo (antes da dificuldade): ajustar o perfil
# multiplica a partir daqui, sem apagar a variação de cada um nem
# acumular multiplicação a cada troca de dificuldade.
var _visao_base: float = 1.0
var _audicao_base: float = 1.0
# Resultado da última avaliação visual (caminho rápido sem Dictionary:
# a IA lê daqui no tick; avaliar_visao() monta o dicionário pra fora).
# Instância é por indivíduo e o uso é sequencial — não reentrante.
var _ultimo_visivel: bool = false
var _ultima_forca: float = 0.0
var _ultima_distancia: float = 0.0
var _ultimo_angulo: float = 180.0
var _ultimo_motivo: String = ""


func _init(params: Dictionary = {}) -> void:
	_p = PADRAO.duplicate()
	for k: String in params:
		_p[k] = params[k]
	_visao_base = parametro("visao_mult")
	_audicao_base = parametro("audicao_mult")


## Dificuldade (Frente U): escala visão/audição sobre a base do
## indivíduo. Chamar de novo com outro perfil substitui, não soma.
func ajustar_dificuldade(visao_mult: float, audicao_mult: float) -> void:
	_p["visao_mult"] = _visao_base * maxf(visao_mult, 0.0)
	_p["audicao_mult"] = _audicao_base * maxf(audicao_mult, 0.0)


func parametro(nome: String) -> float:
	return Validacao.numero(_p, nome, 0.0, -1000000.0, 1000000.0)


## Avalia se o alvo é visto AGORA e com que força (0..1). A força
## alimenta o medidor de alerta da IA: alvo no centro do cone, perto,
## iluminado e em pé enche rápido; na borda do cone, longe, agachado
## e no escuro enche devagar (dá tempo de recuar pra sombra).
##
## ctx: {
##   pos_olho: Vector3, frente: Vector3 (normalizada, horizontal),
##   pos_alvo: Vector3, linha_visao_livre: bool,
##   alvo_agachado: bool, alvo_velocidade: float (m/s),
##   alvo_iluminado: float 0..1 (lanterna no peito acesa ≈ 1),
##   luz_ambiente: float 0..1 (noite fechada ≈ 0.15, dia ≈ 1),
##   cobertura: float 0..1 (fração do corpo escondida atrás de algo),
## }
func avaliar_visao(ctx: Dictionary) -> Dictionary:
	var forca: float = forca_visao(
		Validacao.vetor3(ctx, "pos_olho", Vector3.ZERO),
		Validacao.vetor3(ctx, "frente", Vector3(0, 0, 1)),
		Validacao.vetor3(ctx, "pos_alvo", Vector3.ZERO),
		Validacao.booleano(ctx, "linha_visao_livre", true),
		Validacao.booleano(ctx, "alvo_agachado", false),
		Validacao.numero(ctx, "alvo_velocidade", 0.0, -1000.0, 1000.0),
		Validacao.numero(ctx, "alvo_iluminado", 0.0, 0.0, 1.0),
		Validacao.numero(ctx, "luz_ambiente", 0.5, 0.0, 1.0),
		Validacao.numero(ctx, "cobertura", 0.0, 0.0, 1.0))
	return {"visivel": _ultimo_visivel, "forca": forca,
		"distancia": _ultima_distancia, "angulo_graus": _ultimo_angulo,
		"motivo": _ultimo_motivo}


func ultimo_visivel() -> bool:
	return _ultimo_visivel


func ultima_distancia_visao() -> float:
	return _ultima_distancia


## Caminho rápido do tick da IA: mesmos fatores de avaliar_visao(),
## sem montar Dictionary nem passar por Validacao a cada frame.
## Retorna a força 0..1; visível/distância/ângulo ficam nos getters.
func forca_visao(olho: Vector3, frente_bruta: Vector3, alvo: Vector3,
		linha_visao_livre: bool, alvo_agachado: bool,
		alvo_velocidade: float, alvo_iluminado: float,
		luz_ambiente: float, cobertura: float) -> float:
	var frente: Vector3 = frente_bruta
	frente.y = 0.0
	if frente.length() < 0.001:
		frente = Vector3(0, 0, 1)
	frente = frente.normalized()
	var delta: Vector3 = alvo - olho
	delta.y = 0.0
	var distancia: float = delta.length()
	_ultimo_visivel = false
	_ultima_forca = 0.0
	_ultima_distancia = distancia
	_ultimo_angulo = 180.0
	if not linha_visao_livre:
		_ultimo_motivo = "sem linha de visão (cobertura/parede)"
		return 0.0
	var alcance: float = parametro("alcance_visao_m") * parametro("visao_mult")
	if distancia > alcance:
		_ultimo_motivo = "fora do alcance visual"
		return 0.0
	var angulo: float = 0.0
	if distancia > 0.001:
		angulo = rad_to_deg(frente.angle_to(delta / distancia))
	_ultimo_angulo = angulo
	var meio_cone: float = parametro("cone_meio_angulo_graus")
	var proximidade: float = parametro("distancia_proximidade_m")
	if angulo > meio_cone and distancia > proximidade:
		_ultimo_motivo = "fora do cone de visão"
		return 0.0
	# Fatores 0..1 (1 = mais visível).
	var f_distancia: float = clampf(1.15 - distancia / alcance, 0.05, 1.0)
	var f_cone: float = 1.0
	if angulo > meio_cone:
		f_cone = 0.55  # só pela proximidade: sente, não foca
	else:
		f_cone = clampf(1.0 - 0.65 * (angulo / meio_cone), 0.35, 1.0)
	var luz: float = clampf(luz_ambiente, 0.0, 1.0)
	var iluminado: float = clampf(alvo_iluminado, 0.0, 1.0)
	# No escuro enxerga pouco — exceto se o alvo carrega luz (lanterna).
	var f_luz: float = clampf(0.18 + 0.82 * maxf(luz, iluminado), 0.0, 1.0)
	var parado: bool = absf(alvo_velocidade) < 0.15
	var f_postura: float = 1.0
	if alvo_agachado:
		# Agachado e imóvel some no vulto; agachado andando ainda mexe.
		f_postura = 0.32 if parado else 0.45
	var vel: float = clampf(alvo_velocidade, -1000.0, 1000.0)
	var f_movimento: float = clampf(0.55 + vel * 0.28, 0.55, 1.45)
	# Congelou na sombra: sem luz própria, parado e no escuro, o olho
	# alterado perde o contorno (furtividade de verdade, não invisível:
	# perto demais a proximidade abaixo ainda denuncia).
	if parado and luz < 0.25 and iluminado < 0.2:
		f_movimento *= 0.7
	var f_cobertura: float = 1.0 - 0.85 * clampf(cobertura, 0.0, 1.0)
	var forca: float = clampf(f_distancia * f_cone * f_luz * f_postura
		* f_movimento * f_cobertura, 0.0, 1.0)
	# Perto demais, percebe de qualquer jeito (respiração, vulto).
	if distancia <= proximidade:
		forca = maxf(forca, 0.75 * f_cobertura)
	_ultima_forca = forca
	_ultimo_visivel = forca > 0.04
	_ultimo_motivo = "visto" if _ultimo_visivel \
		else "fraco demais pra notar"
	return forca


## Avalia um ruído: ouviu? com que força (0..1)? O raio vem do tipo de
## ruído (ver sistemas/furtividade.gd: passo/corrida/tiro/queda...).
## Parede entre ouvinte e ruído abafa (fator informado por quem chama,
## que é quem tem a física): abafamento 0 = livre, 1 = totalmente abafado.
func avaliar_ruido(pos_ouvinte: Vector3, pos_ruido: Vector3,
		raio_ruido_m: float, abafamento: float = 0.0) -> Dictionary:
	var distancia: float = pos_ouvinte.distance_to(pos_ruido)
	var raio_efetivo: float = raio_ruido_m * parametro("audicao_mult") \
		* (1.0 - 0.75 * clampf(abafamento, 0.0, 1.0))
	if raio_efetivo <= 0.0 or distancia > raio_efetivo:
		return {"ouviu": false, "forca": 0.0, "distancia": distancia,
			"raio_efetivo": raio_efetivo}
	# Perto = certeza da direção; na borda = "ouvi alguma coisa".
	var forca: float = clampf(1.1 - distancia / raio_efetivo, 0.08, 1.0)
	return {"ouviu": true, "forca": forca, "distancia": distancia,
		"raio_efetivo": raio_efetivo}
