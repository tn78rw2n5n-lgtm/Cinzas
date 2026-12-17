extends RefCounted
## Leitura segura de Dictionary + referências seguras (funções estáticas).
##
## O padrão que isto substitui, repetido pelo projeto inteiro:
##   clampf(float(d.get("volume", 0.8)), 0.0, 1.0)
## que quebra (erro de script) se o valor gravado for String/Dictionary,
## e aceita bool como número sem perceber. Aqui, tipo errado cai no
## padrão — save/config editado à mão ou de versão antiga nunca crasha
## a leitura, só volta pro valor seguro.
##
## Uso:
##   const Validacao := preload("res://scripts/core/validacao.gd")
##   volume = Validacao.numero(dados, "volume", 0.8, 0.0, 1.0)


## Float de dados[chave], limitado a [minimo, maximo]. Aceita int e
## float; qualquer outro tipo (inclusive bool) retorna o padrão limitado.
static func numero(dados: Dictionary, chave: String, padrao: float,
		minimo: float, maximo: float) -> float:
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
		return clampf(float(valor), minimo, maximo)
	return clampf(padrao, minimo, maximo)


## Int de dados[chave], limitado a [minimo, maximo]. Aceita int e float
## (JSON devolve número como float); outro tipo retorna o padrão.
static func inteiro(dados: Dictionary, chave: String, padrao: int,
		minimo: int, maximo: int) -> int:
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
		return clampi(int(valor), minimo, maximo)
	return clampi(padrao, minimo, maximo)


## Bool de dados[chave]; só aceita bool de verdade (1/"true" não viram
## true por acidente), senão retorna o padrão.
static func booleano(dados: Dictionary, chave: String, padrao: bool) -> bool:
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_BOOL:
		return bool(valor)
	return padrao


## String de dados[chave]; outro tipo retorna o padrão.
static func texto(dados: Dictionary, chave: String, padrao: String) -> String:
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_STRING or typeof(valor) == TYPE_STRING_NAME:
		return String(valor)
	return padrao


## true se o nó existe, não foi liberado e não está a caminho da fila
## de liberação. Pra checar referência guardada entre frames/cenas sem
## arriscar "previously freed instance".
static func no_valido(no: Variant) -> bool:
	if not is_instance_valid(no):
		return false
	if no is Node:
		return not (no as Node).is_queued_for_deletion()
	return true


## Filho direto por nome, ou null se o pai for inválido ou não tiver
## esse filho. Substitui get_node("X") que explode se o nome mudar.
static func filho(pai: Node, nome: StringName) -> Node:
	if not no_valido(pai):
		return null
	return pai.get_node_or_null(NodePath(nome))
