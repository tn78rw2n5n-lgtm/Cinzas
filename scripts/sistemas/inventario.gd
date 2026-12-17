extends RefCounted
## INVENTÁRIO + ARMAS — lógica pura, só sinais (sem HUD).
## Munição ESCASSA de propósito: pente pequeno, reserva rara, recarga
## leva tempo (vulnerável recarregando). Faca é silenciosa mas exige
## chegar perto — o jogo é sobrevivência, não power fantasy.
##
## Itens empilháveis: comida, agua, kit_medico, municao_9mm,
## municao_espingarda, documentos. Equipáveis: faca, pistola,
## espingarda, mascara (bool). IDs espelham capitulo1 (comida/
## kit_medico/agua) pra escolha moral e suprimentos da Cena 9.
##
## Uso:
##   const Inventario := preload("res://scripts/sistemas/inventario.gd")
##   var inv := Inventario.new()
##   inv.adicionar("municao_9mm", 6)
##   inv.equipar("pistola")
##   var tiro: Dictionary = inv.atirar()  # {disparou, dano, ruido_raio_m,...}
##   inv.recarregar()                     # inicia; atualizar(delta) conclui

signal item_mudou(item: String, quantidade: int)
signal arma_trocada(arma: String)
signal disparou(arma: String, municao_restante: int)
signal sem_municao(arma: String)
signal recarga_iniciada(arma: String, duracao_s: float)
signal recarga_concluida(arma: String, no_pente: int)
signal mascara_mudou(equipada: bool)

## Definição das armas. ruido_raio_m casa com furtividade/IA auditiva.
const ARMAS: Dictionary = {
	"faca": {"dano": 34.0, "alcance_m": 1.6, "ruido_raio_m": 1.5,
		"pente": 0, "municao": "", "tempo_recarga_s": 0.0,
		"cadencia_s": 0.55},
	"pistola": {"dano": 42.0, "alcance_m": 30.0, "ruido_raio_m": 45.0,
		"pente": 8, "municao": "municao_9mm", "tempo_recarga_s": 1.6,
		"cadencia_s": 0.38},
	"espingarda": {"dano": 95.0, "alcance_m": 14.0, "ruido_raio_m": 62.0,
		"pente": 4, "municao": "municao_espingarda",
		"tempo_recarga_s": 2.6, "cadencia_s": 1.1},
}

const ITENS_EMPILHAVEIS: Array = ["comida", "agua", "kit_medico",
	"municao_9mm", "municao_espingarda", "documentos"]
## Tetos de mochila (escassez também é não carregar o mundo).
const TETOS: Dictionary = {"comida": 4, "agua": 3, "kit_medico": 3,
	"municao_9mm": 32, "municao_espingarda": 12, "documentos": 20}

var _itens: Dictionary = {}
var _possui_arma: Dictionary = {"faca": false, "pistola": false,
	"espingarda": false}
var _no_pente: Dictionary = {"pistola": 0, "espingarda": 0}
var _equipada: String = ""
var _mascara_possui: bool = false
var _mascara_equipada: bool = false
var _recarga_restante_s: float = 0.0
var _cadencia_restante_s: float = 0.0


func quantidade(item: String) -> int:
	return int(_itens.get(item, 0))


func itens() -> Dictionary:
	return _itens.duplicate()


## Adiciona respeitando o teto; retorna quanto entrou de fato.
func adicionar(item: String, qtd: int = 1) -> int:
	if qtd <= 0:
		return 0
	if ARMAS.has(item):
		if not bool(_possui_arma[item]):
			_possui_arma[item] = true
			if _equipada == "":
				equipar(item)
			return 1
		return 0
	if item == "mascara":
		if _mascara_possui:
			return 0
		_mascara_possui = true
		return 1
	var teto: int = int(TETOS.get(item, 99))
	var entra: int = mini(qtd, maxi(teto - quantidade(item), 0))
	if entra > 0:
		_itens[item] = quantidade(item) + entra
		item_mudou.emit(item, quantidade(item))
	return entra


## Remove; retorna quanto saiu de fato (sem soft-lock por falta).
func remover(item: String, qtd: int = 1) -> int:
	var sai: int = mini(qtd, quantidade(item))
	if sai > 0:
		_itens[item] = quantidade(item) - sai
		item_mudou.emit(item, quantidade(item))
	return sai


func tem(item: String, qtd: int = 1) -> bool:
	if ARMAS.has(item):
		return bool(_possui_arma[item])
	if item == "mascara":
		return _mascara_possui
	return quantidade(item) >= qtd


func arma_equipada() -> String:
	return _equipada


func equipar(arma: String) -> bool:
	if not ARMAS.has(arma) or not bool(_possui_arma[arma]):
		return false
	if _recarga_restante_s > 0.0:
		return false  # não troca no meio da recarga
	_equipada = arma
	arma_trocada.emit(arma)
	return true


func municao_no_pente(arma: String = "") -> int:
	return int(_no_pente.get(arma if arma != "" else _equipada, 0))


func municao_reserva(arma: String = "") -> int:
	var a: String = arma if arma != "" else _equipada
	if not ARMAS.has(a):
		return 0
	var item: String = String(ARMAS[a]["municao"])
	return quantidade(item) if item != "" else 0


func recarregando() -> bool:
	return _recarga_restante_s > 0.0


## Dispara a arma equipada. Integração resolve o acerto (raycast) e
## emite o ruído (ruido_raio_m) pros contaminados ouvirem.
func atirar() -> Dictionary:
	if _equipada == "" or not ARMAS.has(_equipada):
		return {"disparou": false, "motivo": "sem arma equipada"}
	if _recarga_restante_s > 0.0:
		return {"disparou": false, "motivo": "recarregando"}
	if _cadencia_restante_s > 0.0:
		return {"disparou": false, "motivo": "cadencia"}
	var def: Dictionary = ARMAS[_equipada]
	if int(def["pente"]) > 0:
		if municao_no_pente() <= 0:
			sem_municao.emit(_equipada)
			return {"disparou": false, "motivo": "pente vazio",
				"arma": _equipada}
		_no_pente[_equipada] = municao_no_pente() - 1
	_cadencia_restante_s = float(def["cadencia_s"])
	disparou.emit(_equipada, municao_no_pente())
	return {"disparou": true, "arma": _equipada,
		"dano": float(def["dano"]), "alcance_m": float(def["alcance_m"]),
		"ruido_raio_m": float(def["ruido_raio_m"]),
		"municao_restante": municao_no_pente(),
		"reserva": municao_reserva()}


## Inicia a recarga (leva tempo; atualizar() conclui). Faca não recarrega.
func recarregar() -> Dictionary:
	if _equipada == "" or not ARMAS.has(_equipada):
		return {"iniciou": false, "motivo": "sem arma equipada"}
	var def: Dictionary = ARMAS[_equipada]
	var capacidade: int = int(def["pente"])
	if capacidade <= 0:
		return {"iniciou": false, "motivo": "arma sem pente"}
	if _recarga_restante_s > 0.0:
		return {"iniciou": false, "motivo": "já recarregando"}
	if municao_no_pente() >= capacidade:
		return {"iniciou": false, "motivo": "pente cheio"}
	if municao_reserva() <= 0:
		sem_municao.emit(_equipada)
		return {"iniciou": false, "motivo": "sem munição na reserva"}
	_recarga_restante_s = float(def["tempo_recarga_s"])
	recarga_iniciada.emit(_equipada, _recarga_restante_s)
	return {"iniciou": true, "duracao_s": _recarga_restante_s}


func atualizar(delta: float) -> void:
	_cadencia_restante_s = maxf(_cadencia_restante_s - delta, 0.0)
	if _recarga_restante_s <= 0.0:
		return
	_recarga_restante_s -= delta
	if _recarga_restante_s <= 0.0 and ARMAS.has(_equipada):
		var def: Dictionary = ARMAS[_equipada]
		var falta: int = int(def["pente"]) - municao_no_pente()
		var carrega: int = remover(String(def["municao"]), falta)
		_no_pente[_equipada] = municao_no_pente() + carrega
		recarga_concluida.emit(_equipada, municao_no_pente())


func mascara_equipada() -> bool:
	return _mascara_equipada


func equipar_mascara(equipar_agora: bool) -> bool:
	if equipar_agora and not _mascara_possui:
		return false
	if _mascara_equipada != equipar_agora:
		_mascara_equipada = equipar_agora
		mascara_mudou.emit(_mascara_equipada)
	return true


func salvar() -> Dictionary:
	return {"itens": _itens.duplicate(), "possui_arma": _possui_arma.duplicate(),
		"no_pente": _no_pente.duplicate(), "equipada": _equipada,
		"mascara_possui": _mascara_possui,
		"mascara_equipada": _mascara_equipada}


func carregar(d: Dictionary) -> void:
	_itens = (d.get("itens", {}) as Dictionary).duplicate()
	for k: String in _possui_arma:
		_possui_arma[k] = bool((d.get("possui_arma", {}) as Dictionary).get(k, false))
	for k: String in _no_pente:
		_no_pente[k] = int((d.get("no_pente", {}) as Dictionary).get(k, 0))
	_equipada = String(d.get("equipada", ""))
	_mascara_possui = bool(d.get("mascara_possui", false))
	_mascara_equipada = bool(d.get("mascara_equipada", false))
	_recarga_restante_s = 0.0
	_cadencia_restante_s = 0.0
