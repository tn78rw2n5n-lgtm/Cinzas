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

signal nivel_mudou(nivel: float, faixa: String)
signal faixa_mudou(faixa: String, efeito: String)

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
func tremor() -> float:
	match _faixa:
		"exposto":
			return 0.1
		"contaminado":
			return 0.35
		"critico":
			return 0.6
	return 0.0


## ctx: {taxa_ambiental: float (0 = ar limpo), em_contato: bool,
##       mascara_equipada: bool}
func atualizar(delta: float, ctx: Dictionary) -> Dictionary:
	var mascara: bool = bool(ctx.get("mascara_equipada", false))
	var taxa: float = float(ctx.get("taxa_ambiental", 0.0))
	if mascara:
		taxa *= 1.0 - REDUCAO_MASCARA_AMBIENTAL
	if bool(ctx.get("em_contato", false)):
		var contato: float = TAXA_CONTATO_POR_S
		if mascara:
			contato *= 1.0 - REDUCAO_MASCARA_CONTATO
		taxa += contato
	if taxa <= 0.0:
		taxa = -TAXA_RECUPERACAO_POR_S
	_definir_nivel(_nivel + taxa * delta)
	return {"nivel": _nivel, "faixa": _faixa, "efeito": efeito_atual()}


## Limpeza com kit (quem consome o item é o inventário/fachada).
func limpar(quantidade: float = LIMPEZA_KIT) -> float:
	var antes: float = _nivel
	_definir_nivel(_nivel - quantidade)
	return antes - _nivel


func definir_nivel(novo: float) -> void:
	_definir_nivel(novo)


func _definir_nivel(novo: float) -> void:
	var anterior: float = _nivel
	_nivel = clampf(novo, MINIMO, MAXIMO)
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


func salvar() -> Dictionary:
	return {"nivel": _nivel}


func carregar(d: Dictionary) -> void:
	_definir_nivel(float(d.get("nivel", 0.0)))
