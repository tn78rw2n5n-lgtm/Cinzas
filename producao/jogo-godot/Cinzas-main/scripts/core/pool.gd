extends RefCounted
## Pool genérico de objetos reutilizáveis (evita instanciar/liberar em
## loop quente: partículas avulsas, projéteis, sons curtos, decals...).
##
## Uso:
##   const Pool := preload("res://scripts/core/pool.gd")
##   var pool := Pool.new(
##       func() -> Node3D: return _criar_faisca(),
##       func(n: Node3D) -> void: n.visible = true,
##       func(n: Node3D) -> void: n.visible = false)
##   var faisca: Node3D = pool.pegar()
##   ...
##   pool.devolver(faisca)
##
## Regras:
## - pegar() reusa o último devolvido (LIFO, cache-friendly) ou cria um
##   novo pela fábrica. Nunca retorna objeto que já está em uso.
## - devolver() recusa objeto que não veio deste pool e devolução dupla
##   (retorna false) — os dois bugs clássicos de pool viram retorno
##   checável em vez de objeto duplicado na cena.
## - Capacidade máxima de guardados: devolveu além do teto, o excedente
##   é descartado (ao_descartar, ou queue_free() se for Node, ou free()
##   se for Object não-RefCounted). Pool não vira vazamento disfarçado.
## - O pool NÃO adiciona/remove Node da árvore: quem usa decide o pai;
##   ao_pegar/ao_devolver cuidam de visible/process_mode/etc.
##
## Não é thread-safe (nada no jogo é chamado de outra thread hoje).

var _fabrica: Callable
var _ao_pegar: Callable
var _ao_devolver: Callable
var _ao_descartar: Callable
var _capacidade_max: int
var _livres: Array = []
var _em_uso: Dictionary = {}   # instance_id -> true
var _criados: int = 0
var _reusos: int = 0
var _descartados: int = 0
var _pico_em_uso: int = 0
var _objetos_em_uso: Dictionary = {}  # id -> objeto (devolver_todos)


## [param fabrica]: Callable() -> Variant, cria um objeto novo.
## [param ao_pegar]/[param ao_devolver]: Callable(obj) -> void, opcionais
## (resetar estado, mostrar/esconder). [param capacidade_max]: teto de
## objetos guardados livres. [param ao_descartar]: Callable(obj) -> void
## opcional pra liberar o excedente do seu jeito.
func _init(fabrica: Callable, ao_pegar: Callable = Callable(),
		ao_devolver: Callable = Callable(), capacidade_max: int = 64,
		ao_descartar: Callable = Callable()) -> void:
	_fabrica = fabrica
	_ao_pegar = ao_pegar
	_ao_devolver = ao_devolver
	_ao_descartar = ao_descartar
	_capacidade_max = maxi(capacidade_max, 0)


## Pega um objeto (reusado se houver livre, senão novo da fábrica).
## Retorna null se a fábrica for inválida ou retornar null.
func pegar() -> Variant:
	var objeto: Variant
	# Livre liberado por fora enquanto guardado (queue_free da cena)
	# não pode voltar pra mão de quem pegou: descarta e segue.
	while not _livres.is_empty():
		var candidato: Variant = _livres.pop_back()
		if typeof(candidato) == TYPE_OBJECT and not is_instance_valid(candidato):
			_descartados += 1
			continue
		objeto = candidato
		_reusos += 1
		break
	if objeto == null:
		if not _fabrica.is_valid():
			return null
		objeto = _fabrica.call()
		if objeto == null:
			return null
		# Fábrica que devolve instância já entregue/guardada quebraria
		# a contabilidade (dois donos, uma devolução): recusa.
		if objeto is Object and (_em_uso.has(_id_de(objeto)) \
				or _livres.has(objeto)):
			push_warning("Pool: fábrica devolveu objeto já em uso")
			return null
		_criados += 1
	_em_uso[_id_de(objeto)] = true
	_objetos_em_uso[_id_de(objeto)] = objeto
	_pico_em_uso = maxi(_pico_em_uso, _em_uso.size())
	if _ao_pegar.is_valid():
		_ao_pegar.call(objeto)
	return objeto


## Devolve um objeto pego deste pool. Retorna false (sem efeito) pra
## objeto estranho, devolução dupla ou null.
func devolver(objeto: Variant) -> bool:
	if objeto == null:
		return false
	if typeof(objeto) == TYPE_OBJECT and not is_instance_valid(objeto):
		# Liberado em uso: não guarda cadáver no pool (a entrada em
		# _em_uso fica órfã — id de instância morta não é legível —
		# mas nada crasha nem objeto morto é reentregue).
		return false
	var id: int = _id_de(objeto)
	if not _em_uso.has(id):
		return false
	_em_uso.erase(id)
	_objetos_em_uso.erase(id)
	if _ao_devolver.is_valid():
		_ao_devolver.call(objeto)
	if _livres.size() >= _capacidade_max:
		_descartar(objeto)
	else:
		_livres.append(objeto)
	return true


## Cria [param quantidade] objetos adiantado (ex.: na tela de loading,
## pra não pagar a criação no meio da ação). Respeita a capacidade.
func preaquecer(quantidade: int) -> void:
	var alvo: int = mini(quantidade, _capacidade_max)
	while _livres.size() < alvo:
		if not _fabrica.is_valid():
			return
		var objeto: Variant = _fabrica.call()
		if objeto == null:
			return
		_criados += 1
		if _ao_devolver.is_valid():
			_ao_devolver.call(objeto)
		_livres.append(objeto)


## Objetos livres guardados agora.
func disponiveis() -> int:
	return _livres.size()


## Objetos pegos e ainda não devolvidos.
func em_uso() -> int:
	return _em_uso.size()


## Descarta todos os livres (os em uso continuam válidos; ao serem
## devolvidos, entram normalmente). Ex.: trocar de capítulo.
func esvaziar() -> void:
	for objeto: Variant in _livres:
		_descartar(objeto)
	_livres.clear()


## Contadores pra depuração/medição: criados, reusos, descartados,
## livres, em_uso.
func estatisticas() -> Dictionary:
	var pegadas: int = _criados + _reusos
	return {
		"criados": _criados,
		"reusos": _reusos,
		"descartados": _descartados,
		"livres": _livres.size(),
		"em_uso": _em_uso.size(),
		"taxa_reuso": snappedf(float(_reusos)
			/ maxf(float(pegadas), 1.0), 0.01),
		"pico_em_uso": _pico_em_uso,
	}


## Encolhe os livres ate `maximo` (pressao de memoria): descarta o
## excedente mais antigo, mantem os recentes (LIFO quente).
func reduzir_para(maximo: int) -> int:
	var descartados_agora: int = 0
	while _livres.size() > maxi(maximo, 0):
		_descartar(_livres.pop_front())
		descartados_agora += 1
	return descartados_agora


func _descartar(objeto: Variant) -> void:
	_descartados += 1
	if typeof(objeto) == TYPE_OBJECT and not is_instance_valid(objeto):
		return
	if _ao_descartar.is_valid():
		_ao_descartar.call(objeto)
	elif objeto is Node:
		(objeto as Node).queue_free()
	elif objeto is Object and not (objeto is RefCounted):
		(objeto as Object).free()
	# RefCounted sem callback: soltar a referência basta.


## Identidade estável pra objetos; valores (int/String/...) usam o hash
## do próprio valor — pool de valores funciona, mas devolução dupla de
## valores iguais é indistinguível (documentado; pool é pra objetos).
func _id_de(objeto: Variant) -> int:
	if objeto is Object:
		return (objeto as Object).get_instance_id()
	return hash(objeto)


## 492: devolve tudo que esta em uso (troca de cena/era sem vazar
## efeito vivo); retorna quantos voltaram.
func devolver_todos() -> int:
	var objetos: Array = _objetos_em_uso.values()
	var n: int = 0
	for objeto: Variant in objetos:
		if devolver(objeto):
			n += 1
	return n
