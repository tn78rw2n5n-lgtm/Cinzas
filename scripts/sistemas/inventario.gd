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

const Validacao := preload("res://scripts/core/validacao.gd")

signal item_mudou(item: String, quantidade: int)
signal arma_trocada(arma: String)
signal disparou(arma: String, municao_restante: int)
signal sem_municao(arma: String)
signal recarga_iniciada(arma: String, duracao_s: float)
signal recarga_concluida(arma: String, no_pente: int)
signal mascara_mudou(equipada: bool)
## Frente AF: peso da mochila e crafting.
signal peso_mudou(peso_kg: float, fracao_capacidade: float)
signal item_fabricado(receita: String, produto: String, quantidade: int)

## Definição das armas. ruido_raio_m casa com furtividade/IA auditiva.
## Dano calibrado na simulação do encontro (Frente BF,
## ia/simulacao_encontro.gd) contra HP 100 do contaminado:
## pistola 50 = 2 tiros neutralizam (antes 42 = 3 tiros, e os 8
## tiros do Normal não fechavam nem com mira perfeita: 8 acertos
## só faziam 4 recuarem); faca 40 = 2 golpes deixam 20 HP (recua/
## foge), 3 neutralizam, alcance 1.9 bate de fora do alcance do
## golpe do contaminado (1.7 — antes 1.6 obrigava entrar nele);
## espingarda 110 = 1 tiro a curta distância neutraliza (antes
## 95 nem isso, com pente de 4). Escassez continua: munição,
## ruído e cadência não mudaram.
const ARMAS: Dictionary = {
	"faca": {"dano": 40.0, "alcance_m": 1.9, "ruido_raio_m": 1.5,
		"pente": 0, "municao": "", "tempo_recarga_s": 0.0,
		"cadencia_s": 0.48},
	"pistola": {"dano": 50.0, "alcance_m": 30.0, "ruido_raio_m": 45.0,
		"pente": 8, "municao": "municao_9mm", "tempo_recarga_s": 1.6,
		"cadencia_s": 0.38},
	"espingarda": {"dano": 110.0, "alcance_m": 14.0, "ruido_raio_m": 62.0,
		"pente": 4, "municao": "municao_espingarda",
		"tempo_recarga_s": 2.6, "cadencia_s": 1.1},
}

const ITENS_EMPILHAVEIS: Array = ["comida", "agua", "kit_medico",
	"municao_9mm", "municao_espingarda", "documentos",
	"pano", "alcool", "bandagem", "kit_incompleto"]
## Tetos de mochila (escassez também é não carregar o mundo).
const TETOS: Dictionary = {"comida": 4, "agua": 3, "kit_medico": 3,
	"municao_9mm": 32, "municao_espingarda": 12, "documentos": 20,
	"pano": 6, "alcool": 3, "bandagem": 4, "kit_incompleto": 2}

## Peso unitário (kg) — mochila com limite SUAVE: passar da
## capacidade não bloqueia pegar (item de história nunca trava),
## mas sobrecarga derruba velocidade_mult_carga() até 0.75.
const PESOS_KG: Dictionary = {"comida": 0.4, "agua": 1.0,
	"kit_medico": 0.6, "municao_9mm": 0.012,
	"municao_espingarda": 0.045, "documentos": 0.05, "pano": 0.05,
	"alcool": 0.5, "bandagem": 0.08, "kit_incompleto": 0.4,
	"faca": 0.3, "pistola": 0.9, "espingarda": 3.4, "mascara": 0.2}
const CAPACIDADE_KG: float = 12.0
const SOBRECARGA_VELOCIDADE_MIN: float = 0.75

## Crafting simples e plausível (lógica pura, pronta pra UI):
## pano embebido em álcool vira bandagem; kit incompleto (faltando
## antisséptico) + álcool vira kit de verdade. Nada de bancada
## mágica: ingrediente escasso continua escasso.
const RECEITAS: Dictionary = {
	"bandagem": {"ingredientes": {"pano": 1, "alcool": 1},
		"produto": "bandagem", "quantidade": 2,
		"texto": "Pano + álcool → 2 bandagens"},
	"kit_medico": {"ingredientes": {"kit_incompleto": 1, "alcool": 1},
		"produto": "kit_medico", "quantidade": 1,
		"texto": "Kit incompleto + álcool → kit médico"},
}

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
	return Validacao.inteiro(_itens, item, 0, -1000000, 1000000)


func itens() -> Dictionary:
	return _itens.duplicate()


## Adiciona respeitando o teto; retorna quanto entrou de fato.
## Peso NÃO bloqueia (limite suave — ver velocidade_mult_carga).
func adicionar(item: String, qtd: int = 1) -> int:
	if qtd <= 0 or item.is_empty():
		return 0
	if ARMAS.has(item):
		if not bool(_possui_arma[item]):
			_possui_arma[item] = true
			if _equipada == "":
				equipar(item)
			_emitir_peso()
			return 1
		return 0
	if item == "mascara":
		if _mascara_possui:
			return 0
		_mascara_possui = true
		_emitir_peso()
		return 1
	var teto: int = Validacao.inteiro(TETOS, item, 99, 0, 1000000)
	var entra: int = mini(qtd, maxi(teto - quantidade(item), 0))
	if entra > 0:
		_itens[item] = quantidade(item) + entra
		item_mudou.emit(item, quantidade(item))
		_emitir_peso()
	return entra


## Remove; retorna quanto saiu de fato (sem soft-lock por falta).
func remover(item: String, qtd: int = 1) -> int:
	if qtd <= 0 or item.is_empty():
		return 0
	var sai: int = mini(qtd, quantidade(item))
	if sai > 0:
		_itens[item] = quantidade(item) - sai
		item_mudou.emit(item, quantidade(item))
		_emitir_peso()
	return sai


## Peso total carregado (itens + armas possuídas + máscara), kg.
func peso_total_kg() -> float:
	var peso: float = 0.0
	for item: String in _itens:
		peso += Validacao.numero(PESOS_KG, item, 0.1, 0.0, 100.0) \
			* float(maxi(quantidade(item), 0))
	for arma: String in _possui_arma:
		if bool(_possui_arma[arma]):
			peso += Validacao.numero(PESOS_KG, arma, 0.0, 0.0, 100.0)
	if _mascara_possui:
		peso += Validacao.numero(PESOS_KG, "mascara", 0.0, 0.0, 100.0)
	return peso


## Fração da capacidade (1.0 = mochila no limite suave).
func carga_fracao() -> float:
	return peso_total_kg() / CAPACIDADE_KG


func sobrecarregado() -> bool:
	return carga_fracao() > 1.0


## Ritmo pela carga: 1.0 até a capacidade, caindo linear até
## SOBRECARGA_VELOCIDADE_MIN em 150% da capacidade (e travando aí).
func velocidade_mult_carga() -> float:
	var fracao: float = carga_fracao()
	if fracao <= 1.0:
		return 1.0
	var excesso: float = clampf((fracao - 1.0) / 0.5, 0.0, 1.0)
	return lerpf(1.0, SOBRECARGA_VELOCIDADE_MIN, excesso)


func _emitir_peso() -> void:
	peso_mudou.emit(peso_total_kg(), carga_fracao())


## Receitas com estado pra UI: [{id, texto, produto, quantidade,
## ingredientes, pode_fabricar, falta: {item: qtd}}].
func receitas() -> Array:
	var lista: Array = []
	for id: String in RECEITAS:
		var r: Dictionary = RECEITAS[id]
		var falta: Dictionary = {}
		for ing: String in r["ingredientes"]:
			var precisa: int = int(r["ingredientes"][ing])
			if quantidade(ing) < precisa:
				falta[ing] = precisa - quantidade(ing)
		lista.append({"id": id, "texto": String(r["texto"]),
			"produto": String(r["produto"]),
			"quantidade": int(r["quantidade"]),
			"ingredientes": (r["ingredientes"] as Dictionary).duplicate(),
			"pode_fabricar": falta.is_empty(), "falta": falta})
	return lista


func pode_fabricar(receita: String) -> bool:
	if not RECEITAS.has(receita):
		return false
	for ing: String in RECEITAS[receita]["ingredientes"]:
		if quantidade(ing) < int(RECEITAS[receita]["ingredientes"][ing]):
			return false
	return true


## Fabrica de forma atômica: confere ingredientes E espaço do
## produto (teto) antes de consumir qualquer coisa — nunca come
## ingrediente pra depois descobrir que o produto não cabia.
func fabricar(receita: String) -> Dictionary:
	if not RECEITAS.has(receita):
		return {"aceito": false, "motivo": "receita desconhecida"}
	var r: Dictionary = RECEITAS[receita]
	var produto: String = String(r["produto"])
	var qtd: int = int(r["quantidade"])
	if not pode_fabricar(receita):
		return {"aceito": false, "motivo": "faltam ingredientes",
			"falta": _falta_da_receita(receita)}
	var teto: int = Validacao.inteiro(TETOS, produto, 99, 0, 1000000)
	if quantidade(produto) + qtd > teto:
		return {"aceito": false, "motivo": "mochila cheia de " + produto}
	for ing: String in r["ingredientes"]:
		remover(ing, int(r["ingredientes"][ing]))
	adicionar(produto, qtd)
	item_fabricado.emit(receita, produto, qtd)
	return {"aceito": true, "produto": produto, "quantidade": qtd}


func _falta_da_receita(receita: String) -> Dictionary:
	var falta: Dictionary = {}
	for ing: String in RECEITAS[receita]["ingredientes"]:
		var precisa: int = int(RECEITAS[receita]["ingredientes"][ing])
		if quantidade(ing) < precisa:
			falta[ing] = precisa - quantidade(ing)
	return falta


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
	return Validacao.inteiro(_no_pente,
		arma if arma != "" else _equipada, 0, 0, 1000000)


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
	delta = Validacao.delta_seguro(delta)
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
	# Saneia item a item: tipo errado/negativo/acima do teto no save
	# vira quantidade válida (ou some) — nunca inventário impossível.
	# Item desconhecido é preservado limitado (compat. futura), mas
	# arma/máscara em "itens" não duplicam o estado equipável.
	_itens = {}
	var brutos: Dictionary = Validacao.dicionario(d, "itens")
	for item: Variant in brutos:
		if typeof(item) != TYPE_STRING or String(item).is_empty() \
				or ARMAS.has(String(item)) or String(item) == "mascara":
			continue
		var teto: int = Validacao.inteiro(TETOS, String(item), 99,
			0, 1000000)
		var qtd: int = Validacao.inteiro(brutos, String(item), 0, 0, teto)
		if qtd > 0:
			_itens[String(item)] = qtd
	var possui: Dictionary = Validacao.dicionario(d, "possui_arma")
	for k: String in _possui_arma:
		_possui_arma[k] = Validacao.booleano(possui, k, false)
	var pentes: Dictionary = Validacao.dicionario(d, "no_pente")
	for k: String in _no_pente:
		# Pente nunca acima da capacidade da arma (save editado com
		# 999 balas no pente de 8 quebrava a escassez em silêncio).
		_no_pente[k] = Validacao.inteiro(pentes, k, 0, 0,
			int(ARMAS[k]["pente"])) if bool(_possui_arma[k]) else 0
	_equipada = Validacao.texto(d, "equipada", "")
	if not ARMAS.has(_equipada) or not bool(_possui_arma[_equipada]):
		_equipada = ""
	_mascara_possui = Validacao.booleano(d, "mascara_possui", false)
	_mascara_equipada = _mascara_possui \
		and Validacao.booleano(d, "mascara_equipada", false)
	_recarga_restante_s = 0.0
	_cadencia_restante_s = 0.0


## 497: simulacao sem mutar (UI pergunta antes de pegar: quanto
## cabe, peso depois) + transferencia entre inventarios.
func simular_adicionar(item: String, qtd: int = 1) -> Dictionary:
	if qtd <= 0 or item.is_empty():
		return {"entra": 0, "peso_depois_kg": peso_total_kg()}
	var entra: int = 0
	if ARMAS.has(item) or item == "mascara":
		entra = 0 if tem(item) else 1
	else:
		var teto: int = Validacao.inteiro(TETOS, item, 99, 0, 1000000)
		entra = mini(qtd, maxi(teto - quantidade(item), 0))
	var peso_item: float = Validacao.numero(PESOS_KG, item, 0.1,
		0.0, 100.0)
	return {"entra": entra,
		"peso_depois_kg": peso_total_kg() + peso_item * float(entra),
		"carga_depois": (peso_total_kg()
			+ peso_item * float(entra)) / CAPACIDADE_KG}


func transferir_para(outro: RefCounted, item: String,
		qtd: int = 1) -> int:
	if outro == null or not outro.has_method("adicionar"):
		return 0
	var pode: int = mini(qtd, quantidade(item))
	if pode <= 0:
		return 0
	var entrou: int = int(outro.call("adicionar", item, pode))
	if entrou > 0:
		remover(item, entrou)
	return entrou
