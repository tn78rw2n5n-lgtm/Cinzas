extends RefCounted
## RADIAÇÃO / CONTAMINAÇÃO do Marley — lógica pura, só sinais.
## Sobe por exposição ambiental (área irradiada) e por contato com
## contaminado; máscara reduz drasticamente a ambiental (contato,
## menos). Desce devagar em ar limpo; kit/limpeza reduz na hora.
## Taxas e faixas espelham capitulo1.CONTAMINACAO (roteiro: interface
## discreta, sem barra gigante, sem morte súbita por número).
##
## Uso:
##   const Radiacao := preload("res://scripts/sistemas/radiacao.gd")
##   var rad := Radiacao.new()
##   rad.faixa_mudou.connect(func(faixa): ...)  # HUD discreto reage
##   rad.atualizar(delta, {"taxa_ambiental": 0.6, "em_contato": false,
##       "mascara_equipada": true})

const Validacao := preload("res://scripts/core/validacao.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

signal nivel_mudou(nivel: float, faixa: String)
signal faixa_mudou(faixa: String, efeito: String)
## Frente AF: sintomas sistêmicos do estágio (ver sintomas()).
signal sintomas_mudaram(sintomas: Dictionary)

const MINIMO: float = 0.0
const MAXIMO: float = 100.0
const TAXA_AREA_POR_S: float = 0.6      # área comercial / Cena 7
const TAXA_CONTATO_POR_S: float = 4.0   # contaminado agarrando/atacando
const TAXA_RECUPERACAO_POR_S: float = 0.15
const LIMPEZA_KIT: float = 25.0
const REDUCAO_MASCARA_AMBIENTAL: float = 0.75  # máscara corta 75%
const REDUCAO_MASCARA_CONTATO: float = 0.3     # contato fura mais

const FAIXAS: Array = [
	{"ate": 24.0, "id": "limpo", "efeito": "nenhum; ícone discreto apagado"},
	{"ate": 49.0, "id": "exposto", "efeito": "tosse leve ocasional; ícone acende discreto"},
	{"ate": 74.0, "id": "contaminado", "efeito": "tremor na mão (mira/respiração), náusea em falas"},
	{"ate": 100.0, "id": "critico", "efeito": "visão/respiração pesadas; procurar kit/limpeza — sem morte súbita por número"},
]

var _nivel: float = 0.0
var _faixa: String = "limpo"
# Dificuldade (Frente U): multiplicadores de exposição/recuperação.
# Não entram no save (só o nível entra): quem restaura reaplica a
# partir de Config.dificuldade — trocar no menu vale no checkpoint
# antigo sem invalidar o formato salvo.
var _mult_exposicao: float = 1.0
var _mult_recuperacao: float = 1.0
var _mult_sintomas: float = 1.0
# Limpeza gradual (kit agindo ao longo do tempo) e carga acumulada
# (integral da exposição: quanto o corpo já absorveu na campanha).
var _limpeza_restante: float = 0.0
var _limpeza_taxa: float = 0.0
var _carga_acumulada: float = 0.0


## Aplica o perfil de dificuldade (0 Fácil, 1 Normal, 2 Difícil).
func definir_dificuldade(nivel_dificuldade: int) -> void:
	_mult_exposicao = Dificuldade.mult("radiacao", nivel_dificuldade)
	_mult_recuperacao = Dificuldade.mult("recuperacao_radiacao",
		nivel_dificuldade)
	_mult_sintomas = Dificuldade.mult("sintomas", nivel_dificuldade)


func nivel() -> float:
	return _nivel


func faixa() -> String:
	return _faixa


func efeito_atual() -> String:
	for f: Dictionary in FAIXAS:
		if String(f["id"]) == _faixa:
			return String(f["efeito"])
	return ""


## Tremor corporal pela contaminação 0..1 (soma com o de ferimento).
## Escala com o eixo "sintomas" da dificuldade (Normal = base).
func tremor() -> float:
	var base: float = 0.0
	match _faixa:
		"exposto":
			base = 0.1
		"contaminado":
			base = 0.35
		"critico":
			base = 0.6
	return clampf(base * _mult_sintomas, 0.0, 1.0)


## Sintomas sistêmicos do estágio atual (Frente AF) — multiplicadores
## prontos pra integração aplicar, sem a cena conhecer as faixas:
##   mira_mult: precisão (1 = firme; tremor/visão pesada derrubam)
##   velocidade_mult / ritmo_mult: passo e cadência de ação
##   nausea: 0..1 (áudio/falas/HUD discreto)
##   tosse_intervalo_s: 0 = sem tosse; senão intervalo médio
##     determinístico pra integração agendar (sem RNG aqui)
##   visao_mult: alcance/contraste percebido (pós-processo discreto)
## Penalidades escalam com "sintomas" da dificuldade de forma
## monotônica: Fácil amortece o desvio de 1.0, Difícil aprofunda.
func sintomas() -> Dictionary:
	var mira: float = 1.0
	var velocidade: float = 1.0
	var nausea: float = 0.0
	var tosse_s: float = 0.0
	var visao: float = 1.0
	match _faixa:
		"exposto":
			mira = 0.97
			velocidade = 0.99
			nausea = 0.15
			tosse_s = 25.0
			visao = 0.98
		"contaminado":
			mira = 0.85
			velocidade = 0.94
			nausea = 0.45
			tosse_s = 12.0
			visao = 0.92
		"critico":
			mira = 0.68
			velocidade = 0.85
			nausea = 0.8
			tosse_s = 6.0
			visao = 0.82
	return {
		"faixa": _faixa,
		"tremor": tremor(),
		"mira_mult": clampf(1.0 - (1.0 - mira) * _mult_sintomas, 0.3, 1.0),
		"velocidade_mult": clampf(
			1.0 - (1.0 - velocidade) * _mult_sintomas, 0.5, 1.0),
		"ritmo_mult": clampf(
			1.0 - (1.0 - velocidade) * _mult_sintomas, 0.5, 1.0),
		"nausea": clampf(nausea * _mult_sintomas, 0.0, 1.0),
		"tosse_intervalo_s": tosse_s / _mult_sintomas \
			if tosse_s > 0.0 else 0.0,
		"visao_mult": clampf(1.0 - (1.0 - visao) * _mult_sintomas, 0.5, 1.0),
	}


## Carga de exposição acumulada (nível·segundo/100). Não pune sozinha
## — é memória pra narrativa/HUD ("quanto já absorveu") e futuros
## efeitos tardios sem inventar número novo depois.
func carga_acumulada() -> float:
	return _carga_acumulada


## Limpeza ao longo do tempo (kit): total removido em duracao_s,
## agindo dentro de atualizar() mesmo em área contaminada (líquido
## pode ser subida se a exposição vencer — escassez de verdade).
func iniciar_limpeza_gradual(total: float, duracao_s: float) -> float:
	if not is_finite(total) or not is_finite(duracao_s) \
			or total <= 0.0 or duracao_s <= 0.0:
		return 0.0
	_limpeza_restante = minf(_limpeza_restante + total, MAXIMO)
	_limpeza_taxa = maxf(_limpeza_taxa, total / duracao_s)
	return _limpeza_taxa


func limpeza_gradual_restante() -> float:
	return _limpeza_restante


## ctx: {taxa_ambiental: float (0 = ar limpo), em_contato: bool,
##       mascara_equipada: bool}
func atualizar(delta: float, ctx: Dictionary) -> Dictionary:
	delta = Validacao.delta_seguro(delta)
	var mascara: bool = Validacao.booleano(ctx, "mascara_equipada", false)
	var taxa: float = Validacao.numero(ctx, "taxa_ambiental", 0.0,
		-1000.0, 1000.0)
	if mascara:
		taxa *= 1.0 - REDUCAO_MASCARA_AMBIENTAL
	if Validacao.booleano(ctx, "em_contato", false):
		var contato: float = TAXA_CONTATO_POR_S
		if mascara:
			contato *= 1.0 - REDUCAO_MASCARA_CONTATO
		taxa += contato
	# Dificuldade: exposição (ambiental já com máscara + contato)
	# escala inteira; ar limpo recupera na taxa do perfil.
	if taxa > 0.0:
		taxa *= _mult_exposicao
	else:
		taxa = -TAXA_RECUPERACAO_POR_S * _mult_recuperacao
	# Limpeza gradual do kit compete com a exposição do tick.
	if _limpeza_restante > 0.0 and delta > 0.0:
		var limpa: float = minf(_limpeza_taxa * delta, _limpeza_restante)
		_limpeza_restante -= limpa
		if _limpeza_restante <= 0.0001:
			_limpeza_restante = 0.0
			_limpeza_taxa = 0.0
		taxa -= limpa / delta
	_definir_nivel(_nivel + taxa * delta)
	_carga_acumulada += _nivel * delta / 100.0
	return {"nivel": _nivel, "faixa": _faixa, "efeito": efeito_atual(),
		"sintomas": sintomas()}


## Limpeza com kit (quem consome o item é o inventário/fachada).
func limpar(quantidade: float = LIMPEZA_KIT) -> float:
	if not is_finite(quantidade) or quantidade <= 0.0:
		return 0.0
	var antes: float = _nivel
	_definir_nivel(_nivel - quantidade)
	return antes - _nivel


func definir_nivel(novo: float) -> void:
	_definir_nivel(novo)


func _definir_nivel(novo: float) -> void:
	var anterior: float = _nivel
	_nivel = clampf(novo, MINIMO, MAXIMO) if is_finite(novo) else anterior
	var nova_faixa: String = _faixa
	for f: Dictionary in FAIXAS:
		if _nivel <= float(f["ate"]):
			nova_faixa = String(f["id"])
			break
	if not is_equal_approx(anterior, _nivel):
		nivel_mudou.emit(_nivel, nova_faixa)
	if nova_faixa != _faixa:
		_faixa = nova_faixa
		faixa_mudou.emit(_faixa, efeito_atual())
		sintomas_mudaram.emit(sintomas())


## "carga" é opcional/aditivo: save antigo carrega com carga 0.
func salvar() -> Dictionary:
	return {"nivel": _nivel, "carga": _carga_acumulada}


func carregar(d: Dictionary) -> void:
	_carga_acumulada = Validacao.numero(d, "carga", 0.0, 0.0, 1000000.0)
	_limpeza_restante = 0.0
	_limpeza_taxa = 0.0
	_definir_nivel(Validacao.numero(d, "nivel", 0.0, MINIMO, MAXIMO))


## 498: previsao de tempo ate a proxima faixa/critico na taxa
## atual (HUD/diretor avisam antes, nao depois). -1 = nunca.
func tempo_ate_faixa(taxa_por_s: float) -> Dictionary:
	if not is_finite(taxa_por_s) or taxa_por_s <= 0.0:
		return {"proxima_s": -1.0, "critico_s": -1.0}
	var proxima: float = -1.0
	for f: Dictionary in FAIXAS:
		if _nivel <= float(f["ate"]) and float(f["ate"]) < MAXIMO:
			proxima = (float(f["ate"]) - _nivel) / taxa_por_s
			break
	return {"proxima_s": proxima,
		"critico_s": maxf(74.0 - _nivel, 0.0) / taxa_por_s}
