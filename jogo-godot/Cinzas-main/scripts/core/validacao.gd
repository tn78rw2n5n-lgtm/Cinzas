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
	if minimo > maximo:
		var troca: float = minimo
		minimo = maximo
		maximo = troca
	var valor: Variant = dados.get(chave, padrao)
	# NaN não pode atravessar: clampf(NAN) é NAN e envenena HP/nível
	# pra sempre (comparações com NaN são sempre false). INF limita
	# normalmente na faixa. Padrão NaN também cai no mínimo da faixa.
	if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
		if is_nan(float(valor)):
			return clampf(padrao, minimo, maximo) \
				if not is_nan(padrao) else minimo
		return clampf(float(valor), minimo, maximo)
	return clampf(padrao, minimo, maximo) if not is_nan(padrao) else minimo


## Int de dados[chave], limitado a [minimo, maximo]. Aceita int e float
## (JSON devolve número como float); outro tipo retorna o padrão.
static func inteiro(dados: Dictionary, chave: String, padrao: int,
		minimo: int, maximo: int) -> int:
	if minimo > maximo:
		var troca: int = minimo
		minimo = maximo
		maximo = troca
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_INT or typeof(valor) == TYPE_FLOAT:
		# Limita como float ANTES do int(): int(1e30) estoura o int64
		# e int(NAN) é indefinido — save editado não pode virar lixo.
		if is_nan(float(valor)):
			return clampi(padrao, minimo, maximo)
		return int(clampf(float(valor), float(minimo), float(maximo)))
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


## Vector3 de dados[chave]; outro tipo retorna o padrão. Contextos de
## IA/percepção são Dictionary montados pela integração — Vector3
## ausente/errado não pode virar erro de script no meio do frame.
static func vetor3(dados: Dictionary, chave: String,
		padrao: Vector3) -> Vector3:
	var valor: Variant = dados.get(chave, padrao)
	if typeof(valor) == TYPE_VECTOR3:
		return valor
	return padrao


## Dictionary de dados[chave] (cópia rasa); outro tipo retorna {}.
## Pra sub-dicionários de save (saude/inventario/flags...).
static func dicionario(dados: Dictionary, chave: String) -> Dictionary:
	var valor: Variant = dados.get(chave, {})
	if typeof(valor) == TYPE_DICTIONARY:
		return (valor as Dictionary).duplicate()
	return {}


## Array de dados[chave] (cópia rasa); outro tipo retorna [].
static func lista(dados: Dictionary, chave: String) -> Array:
	var valor: Variant = dados.get(chave, [])
	if typeof(valor) == TYPE_ARRAY:
		return (valor as Array).duplicate()
	return []


## Vector2 de dados[chave] (array [x,y] do JSON ou Vector2);
## componente nao-numerica/NaN cai no padrao inteiro.
static func vetor2(dados: Dictionary, chave: String,
		padrao: Vector2) -> Vector2:
	var valor: Variant = dados.get(chave, null)
	if typeof(valor) == TYPE_VECTOR2:
		var v: Vector2 = valor
		return v if is_finite(v.x) and is_finite(v.y) else padrao
	if typeof(valor) == TYPE_ARRAY and (valor as Array).size() == 2:
		var a: Array = valor
		if (typeof(a[0]) == TYPE_INT or typeof(a[0]) == TYPE_FLOAT) \
				and (typeof(a[1]) == TYPE_INT
					or typeof(a[1]) == TYPE_FLOAT) \
				and is_finite(float(a[0])) and is_finite(float(a[1])):
			return Vector2(float(a[0]), float(a[1]))
	return padrao


## Color de dados[chave] (array [r,g,b] ou [r,g,b,a] 0..1 do JSON,
## ou Color); fora disso, padrao. Componente limita em 0..1.
static func cor(dados: Dictionary, chave: String,
		padrao: Color) -> Color:
	var valor: Variant = dados.get(chave, null)
	if typeof(valor) == TYPE_COLOR:
		return valor
	if typeof(valor) == TYPE_ARRAY:
		var a: Array = valor
		if a.size() == 3 or a.size() == 4:
			var comp: Array[float] = []
			for item: Variant in a:
				if typeof(item) != TYPE_INT \
						and typeof(item) != TYPE_FLOAT:
					return padrao
				if not is_finite(float(item)):
					return padrao
				comp.append(clampf(float(item), 0.0, 1.0))
			return Color(comp[0], comp[1], comp[2],
				comp[3] if comp.size() == 4 else 1.0)
	return padrao


## Lista de dados[chave] com teto de itens (save editado com lista
## gigante nao vira loop/memoria no load); copia rasa truncada.
static func lista_limitada(dados: Dictionary, chave: String,
		maximo: int) -> Array:
	var valor: Variant = dados.get(chave, null)
	if typeof(valor) != TYPE_ARRAY:
		return []
	var lista: Array = (valor as Array).duplicate()
	if lista.size() > maxi(maximo, 0):
		lista.resize(maxi(maximo, 0))
	return lista


## Fronteira ÚNICA de leitura dinâmica de propriedade: objeto de outro
## script sem class_name/tipo compartilhado (ex.: player/personagem
## lidos pela IA). Concentrar aqui, com checagem de existência e tipo,
## em vez de espalhar .get("nome") pelo projeto — nome errado ou tipo
## errado retorna o padrão, nunca erro de script.
static func propriedade_bool(objeto: Variant, nome: StringName,
		padrao: bool = false) -> bool:
	# Variant de propósito: objeto já liberado passado pra parâmetro
	# tipado Object explode na fronteira da chamada, antes do corpo.
	# Aqui referência morta/tipo errado simplesmente usa o padrão.
	if typeof(objeto) != TYPE_OBJECT or not is_instance_valid(objeto) \
			or not (nome in objeto):
		return padrao
	var valor: Variant = objeto.get(nome)
	return bool(valor) if typeof(valor) == TYPE_BOOL else padrao


## Idem, retornando o objeto da propriedade (ou null). Quem chama
## continua checando o tipo com `is` antes de usar.
static func propriedade_objeto(objeto: Variant,
		nome: StringName) -> Object:
	if typeof(objeto) != TYPE_OBJECT or not is_instance_valid(objeto) \
			or not (nome in objeto):
		return null
	var valor: Variant = objeto.get(nome)
	return valor as Object if valor is Object else null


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


## Delta de tempo seguro pra atualizar(delta) dos sistemas: negativo,
## NaN ou INF viram 0 (frame quebrado não regenera pra trás, não
## contamina ao contrário nem trava recarga pra sempre).
static func delta_seguro(delta: float) -> float:
	return delta if is_finite(delta) and delta > 0.0 else 0.0


## 495: texto com teto de comprimento (objetivo/rotulo de save
## editado nao estica a HUD), vetor3 de array JSON e dicionario
## com teto de chaves (flags de save gigante).
static func texto_limitado(dados: Dictionary, chave: String,
		padrao: String, maximo: int) -> String:
	var valor: String = texto(dados, chave, padrao)
	return valor.substr(0, maxi(maximo, 0)) \
		if valor.length() > maxi(maximo, 0) else valor


static func vetor3_json(dados: Dictionary, chave: String,
		padrao: Vector3) -> Vector3:
	var valor: Variant = dados.get(chave, null)
	if typeof(valor) == TYPE_VECTOR3:
		var v: Vector3 = valor
		return v if is_finite(v.x) and is_finite(v.y) \
			and is_finite(v.z) else padrao
	if typeof(valor) == TYPE_ARRAY and (valor as Array).size() == 3:
		var a: Array = valor
		for item: Variant in a:
			if (typeof(item) != TYPE_INT and typeof(item) != TYPE_FLOAT) \
					or not is_finite(float(item)):
				return padrao
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return padrao


static func dicionario_limitado(dados: Dictionary, chave: String,
		max_chaves: int) -> Dictionary:
	var bruto: Dictionary = dicionario(dados, chave)
	var saida: Dictionary = {}
	for k: Variant in bruto.keys():
		if saida.size() >= maxi(max_chaves, 0):
			break
		saida[k] = bruto[k]
	return saida
