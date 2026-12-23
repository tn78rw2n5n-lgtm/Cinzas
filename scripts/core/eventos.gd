extends RefCounted
## Barramento de eventos tipado, POR INSTÂNCIA (sem global/autoload).
##
## Por que instância e não um autoload "EventBus" global: quem cria o
## barramento é o dono do sistema (ex.: gameplay cria o do capítulo e
## passa pra quem precisa), então o acoplamento fica visível na
## assinatura de quem recebe — nada de qualquer script emitindo/ouvindo
## qualquer coisa escondido. Morre junto com o dono, sem assinante
## fantasma entre cenas.
##
## Uso:
##   const Eventos := preload("res://scripts/core/eventos.gd")
##   var bus := Eventos.new()
##   bus.definir_evento(&"qualidade_mudou", [TYPE_INT])
##   bus.assinar(&"qualidade_mudou", func(nivel: int) -> void: ...)
##   bus.emitir(&"qualidade_mudou", [2])  # -> 1 (ouvintes chamados)
##
## Tipagem: cada evento é declarado uma vez com os tipos dos argumentos
## (constantes TYPE_*). emitir() valida quantidade e tipo antes de
## chamar qualquer ouvinte: argumento errado retorna -1 e avisa, em vez
## de explodir dentro de um ouvinte qualquer. int é aceito onde o tipo
## declarado é float (conversão natural do GDScript). TYPE_NIL na
## declaração = "qualquer tipo" pra aquele argumento.
##
## Ouvintes são Callables; callable inválido (objeto liberado) é
## descartado silenciosamente na próxima emissão. Emitir de dentro de
## um ouvinte é seguro (a lista é fotografada antes de chamar).

## Teto de emissão reentrante (ouvinte que emite o próprio evento):
## sem ele, um ouvinte recursivo é stack overflow no aparelho.
const PROFUNDIDADE_MAX: int = 16

var _tipos: Dictionary = {}       # StringName -> Array[int]
var _ouvintes: Dictionary = {}    # StringName -> Array[Callable]
var _profundidade: int = 0
var _uma_vez: Dictionary = {}  # Callable -> true
var _prioridades: Dictionary = {}  # Callable -> int
var _emissoes: Dictionary = {}  # StringName -> int


## Declara um evento e o esquema dos argumentos ([param tipos] é um
## Array de constantes TYPE_*; aceita Array comum porque literal
## [TYPE_INT] não converte pra Array[int] em chamada dinâmica).
## Retorna false se já existia (esquema não muda depois de declarado —
## quem assina confia).
func definir_evento(nome: StringName, tipos: Array = []) -> bool:
	if _tipos.has(nome):
		return false
	var esquema: Array[int] = []
	for tipo: Variant in tipos:
		# Esquema lixo (999, "int", -1) recusado na declaração: tipo
		# impossível faria toda emissão futura falhar em silêncio.
		if typeof(tipo) != TYPE_INT or int(tipo) < 0 \
				or int(tipo) >= TYPE_MAX:
			push_warning("Eventos: tipo inválido no esquema de %s" % nome)
			return false
		esquema.append(int(tipo))
	_tipos[nome] = esquema
	_ouvintes[nome] = []
	return true


func tem_evento(nome: StringName) -> bool:
	return _tipos.has(nome)


## Assina [param ouvinte] no evento. O evento precisa ter sido definido
## antes (erro de digitação vira false + aviso, não um evento novo
## silencioso que ninguém emite). Assinar o mesmo callable duas vezes
## é ignorado. Retorna true se assinou.
func assinar(nome: StringName, ouvinte: Callable) -> bool:
	if not _tipos.has(nome):
		push_warning("Eventos: assinar em evento não definido: %s" % nome)
		return false
	if not ouvinte.is_valid():
		return false
	var lista: Array = _ouvintes[nome]
	if lista.has(ouvinte):
		return false
	lista.append(ouvinte)
	return true


## Remove a assinatura. Retorna true se havia o que remover.
## Assina p/ uma emissao so (ex.: primeiro checkpoint, fim do
## aquecimento): desassina sozinho depois de chamado.
func assinar_uma_vez(nome: StringName, ouvinte: Callable) -> bool:
	if not assinar(nome, ouvinte):
		return false
	_uma_vez[ouvinte] = true
	return true


## 493: ouvinte com prioridade (maior roda antes: HUD antes de
## log, checkpoint antes de som) + contagem de emissoes p/ QA.
func assinar_prioritario(nome: StringName, ouvinte: Callable,
		prioridade: int) -> bool:
	if not assinar(nome, ouvinte):
		return false
	_prioridades[ouvinte] = prioridade
	var lista: Array = _ouvintes[nome]
	lista.sort_custom(func(a: Callable, b: Callable) -> bool:
		return int(_prioridades.get(a, 0)) > int(_prioridades.get(b, 0)))
	return true


func emissoes(nome: StringName) -> int:
	return int(_emissoes.get(nome, 0))


func desassinar(nome: StringName, ouvinte: Callable) -> bool:
	if not _ouvintes.has(nome):
		return false
	var lista: Array = _ouvintes[nome]
	var indice: int = lista.find(ouvinte)
	if indice < 0:
		return false
	lista.remove_at(indice)
	return true


## Emite o evento validando os argumentos contra o esquema.
## Retorna quantos ouvintes foram chamados, ou -1 se o evento não
## existe ou os argumentos não conferem (ninguém é chamado nesse caso).
func emitir(nome: StringName, argumentos: Array = []) -> int:
	if not _tipos.has(nome):
		push_warning("Eventos: emitir evento não definido: %s" % nome)
		return -1
	if not _argumentos_validos(nome, argumentos):
		return -1
	if _profundidade >= PROFUNDIDADE_MAX:
		push_warning("Eventos: emissão reentrante demais em %s" % nome)
		return -1
	_emissoes[nome] = int(_emissoes.get(nome, 0)) + 1
	var foto: Array = (_ouvintes[nome] as Array).duplicate()
	var chamados: int = 0
	_profundidade += 1
	for ouvinte: Callable in foto:
		if ouvinte.is_valid():
			ouvinte.callv(argumentos)
			chamados += 1
			if _uma_vez.has(ouvinte):
				_uma_vez.erase(ouvinte)
				desassinar(nome, ouvinte)
		else:
			_uma_vez.erase(ouvinte)
			desassinar(nome, ouvinte)
	_profundidade -= 1
	return chamados


## Quantos ouvintes o evento tem agora (0 se não existe).
func assinantes(nome: StringName) -> int:
	if not _ouvintes.has(nome):
		return 0
	return (_ouvintes[nome] as Array).size()


## Remove todos os ouvintes de um evento (o esquema fica), ou de todos
## se [param nome] for vazio. Útil ao trocar de cena/capítulo.
func limpar(nome: StringName = &"") -> void:
	if nome.is_empty():
		for chave: StringName in _ouvintes:
			(_ouvintes[chave] as Array).clear()
	elif _ouvintes.has(nome):
		(_ouvintes[nome] as Array).clear()


func _argumentos_validos(nome: StringName, argumentos: Array) -> bool:
	var tipos: Array = _tipos[nome]
	if argumentos.size() != tipos.size():
		push_warning("Eventos: %s espera %d argumento(s), recebeu %d" % [
			nome, tipos.size(), argumentos.size()])
		return false
	for i: int in tipos.size():
		var esperado: int = int(tipos[i])
		if esperado == TYPE_NIL:
			continue
		var recebido: int = typeof(argumentos[i])
		if recebido == esperado:
			continue
		if esperado == TYPE_FLOAT and recebido == TYPE_INT:
			continue
		push_warning("Eventos: %s argumento %d espera tipo %d, recebeu %d" % [
			nome, i, esperado, recebido])
		return false
	return true
