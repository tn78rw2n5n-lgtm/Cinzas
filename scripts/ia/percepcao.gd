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
const PADRAO: Dictionary = {
	"alcance_visao_m": 22.0,        # distância máxima de detecção visual
	"cone_meio_angulo_graus": 55.0, # metade do cone (110° total)
	"distancia_proximidade_m": 2.2, # percebe mesmo fora do cone (perto demais)
	"audicao_mult": 1.0,            # multiplicador individual de audição
	"visao_mult": 1.0,              # multiplicador individual de visão
}

var _p: Dictionary


func _init(params: Dictionary = {}) -> void:
	_p = PADRAO.duplicate()
	for k: String in params:
		_p[k] = params[k]


func parametro(nome: String) -> float:
	return float(_p.get(nome, 0.0))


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
	var olho: Vector3 = ctx.get("pos_olho", Vector3.ZERO)
	var alvo: Vector3 = ctx.get("pos_alvo", Vector3.ZERO)
	var frente: Vector3 = ctx.get("frente", Vector3(0, 0, 1))
	frente.y = 0.0
	if frente.length() < 0.001:
		frente = Vector3(0, 0, 1)
	frente = frente.normalized()
	var delta: Vector3 = alvo - olho
	delta.y = 0.0
	var distancia: float = delta.length()
	var base: Dictionary = {"visivel": false, "forca": 0.0,
		"distancia": distancia, "angulo_graus": 180.0, "motivo": ""}
	if not bool(ctx.get("linha_visao_livre", true)):
		base["motivo"] = "sem linha de visão (cobertura/parede)"
		return base
	var alcance: float = parametro("alcance_visao_m") * parametro("visao_mult")
	if distancia > alcance:
		base["motivo"] = "fora do alcance visual"
		return base
	var angulo: float = 0.0
	if distancia > 0.001:
		angulo = rad_to_deg(frente.angle_to(delta / distancia))
	base["angulo_graus"] = angulo
	var meio_cone: float = parametro("cone_meio_angulo_graus")
	var proximidade: float = parametro("distancia_proximidade_m")
	if angulo > meio_cone and distancia > proximidade:
		base["motivo"] = "fora do cone de visão"
		return base
	# Fatores 0..1 (1 = mais visível).
	var f_distancia: float = clampf(1.15 - distancia / alcance, 0.05, 1.0)
	var f_cone: float = 1.0
	if angulo > meio_cone:
		f_cone = 0.55  # só pela proximidade: sente, não foca
	else:
		f_cone = clampf(1.0 - 0.65 * (angulo / meio_cone), 0.35, 1.0)
	var luz: float = clampf(float(ctx.get("luz_ambiente", 0.5)), 0.0, 1.0)
	var iluminado: float = clampf(float(ctx.get("alvo_iluminado", 0.0)), 0.0, 1.0)
	# No escuro enxerga pouco — exceto se o alvo carrega luz (lanterna).
	var f_luz: float = clampf(0.18 + 0.82 * maxf(luz, iluminado), 0.0, 1.0)
	var f_postura: float = 0.45 if bool(ctx.get("alvo_agachado", false)) else 1.0
	var vel: float = float(ctx.get("alvo_velocidade", 0.0))
	var f_movimento: float = clampf(0.55 + vel * 0.28, 0.55, 1.45)
	var cobertura: float = clampf(float(ctx.get("cobertura", 0.0)), 0.0, 1.0)
	var f_cobertura: float = 1.0 - 0.85 * cobertura
	var forca: float = clampf(f_distancia * f_cone * f_luz * f_postura
		* f_movimento * f_cobertura, 0.0, 1.0)
	# Perto demais, percebe de qualquer jeito (respiração, vulto).
	if distancia <= proximidade:
		forca = maxf(forca, 0.75 * f_cobertura)
	base["visivel"] = forca > 0.04
	base["forca"] = forca
	base["motivo"] = "visto" if base["visivel"] else "fraco demais pra notar"
	return base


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
