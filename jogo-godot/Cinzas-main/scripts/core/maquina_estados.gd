extends RefCounted
## Máquina de estados finita genérica, tipada por int (enum-friendly).
##
## Uso típico (ex.: etapas do Capítulo 1, estados do Kaick/contaminado,
## fases do prólogo — hoje cada um reinventa a sua com enum + if solto):
##   const MaquinaEstados := preload("res://scripts/core/maquina_estados.gd")
##   var fsm := MaquinaEstados.new()
##   fsm.registrar_estado(Etapa.PORTA, "porta")
##   fsm.registrar_estado(Etapa.VOZ, "voz", _ao_entrar_voz)
##   fsm.permitir(Etapa.PORTA, Etapa.VOZ, func(_de, _para, ctx): return ctx.get("abriu", false))
##   fsm.iniciar(Etapa.PORTA)
##   if fsm.ir_para(Etapa.VOZ, {"abriu": true}): ...
##
## Regras:
## - Estrita por padrão: só transita pelo que foi declarado com
##   permitir(). Transição não declarada, estado desconhecido ou guarda
##   que retorna false => ir_para() retorna false, nada muda, e o sinal
##   transicao_recusada explica o motivo (nunca crasha, nunca ignora
##   calado). definir_estrito(false) libera qualquer transição entre
##   estados registrados (guardas declaradas continuam valendo).
## - Autotransição (de == para) só se declarada com permitir(x, x).
## - ao_sair do estado velho roda antes de ao_entrar do novo; o sinal
##   mudou dispara por último, já com atual() no estado novo.
## - Histórico limitado (últimas 32 transições) pra depuração.
##
## Não é Node: quem usa chama ir_para() quando o evento acontece. Se um
## dia precisar de update por frame, o dono chama uma função sua — a
## máquina não impõe _process a ninguém.

## Emitido após uma transição aceita (atual() já é [param para]).
signal mudou(de: int, para: int)
## Emitido quando ir_para() é recusado; [param motivo] é legível.
signal transicao_recusada(de: int, para: int, motivo: String)

const SEM_ESTADO: int = -1
const _HISTORICO_MAX: int = 32

var _estrito: bool = true
var _atual: int = SEM_ESTADO
var _nomes: Dictionary = {}        # int -> String
var _ao_entrar: Dictionary = {}    # int -> Callable
var _ao_sair: Dictionary = {}      # int -> Callable
var _transicoes: Dictionary = {}   # int(de) -> Dictionary{int(para): Callable guarda}
var _historico: Array[int] = []
var _entrou_em_ms: int = 0


## Registra um estado. [param ao_entrar]/[param ao_sair] opcionais:
## Callable(de: int, para: int, contexto: Dictionary) -> void.
## Retorna false se o id já estava registrado.
func registrar_estado(id: int, nome: String = "",
		ao_entrar: Callable = Callable(), ao_sair: Callable = Callable()) -> bool:
	# SEM_ESTADO é o sentinela de "não iniciada": registrá-lo travaria
	# iniciar() pra sempre (atual() já seria ele antes de iniciar).
	if id == SEM_ESTADO or _nomes.has(id):
		return false
	_nomes[id] = nome if not nome.is_empty() else str(id)
	if ao_entrar.is_valid():
		_ao_entrar[id] = ao_entrar
	if ao_sair.is_valid():
		_ao_sair[id] = ao_sair
	return true


## Declara a transição [param de] -> [param para]. [param guarda]
## opcional: Callable(de, para, contexto) -> bool; false veta a
## transição na hora (ex.: "só sai daqui com a corda"). Redeclarar a
## mesma transição substitui a guarda. Retorna false se algum dos
## estados não foi registrado.
func permitir(de: int, para: int, guarda: Callable = Callable()) -> bool:
	if not _nomes.has(de) or not _nomes.has(para):
		return false
	if not _transicoes.has(de):
		_transicoes[de] = {}
	(_transicoes[de] as Dictionary)[para] = guarda
	return true


## true = só transições declaradas (padrão). false = qualquer transição
## entre estados registrados, respeitando guardas declaradas.
func definir_estrito(estrito: bool) -> void:
	_estrito = estrito


## Coloca a máquina no estado inicial (dispara ao_entrar com
## de == SEM_ESTADO). Só pode ser chamado uma vez; retorna false se já
## iniciada ou se o estado não existe.
func iniciar(id: int, contexto: Dictionary = {}) -> bool:
	if _atual != SEM_ESTADO or not _nomes.has(id):
		return false
	_atual = id
	_entrou_em_ms = Time.get_ticks_msec()
	_historico.append(id)
	_chamar(_callback_de(_ao_entrar, id), SEM_ESTADO, id, contexto)
	return true


## Tenta transitar para [param para]. Retorna true se transitou.
func ir_para(para: int, contexto: Dictionary = {}) -> bool:
	var motivo: String = _motivo_recusa(para, contexto)
	if not motivo.is_empty():
		transicao_recusada.emit(_atual, para, motivo)
		return false
	var de: int = _atual
	_chamar(_callback_de(_ao_sair, de), de, para, contexto)
	_atual = para
	_entrou_em_ms = Time.get_ticks_msec()
	_historico.append(para)
	if _historico.size() > _HISTORICO_MAX:
		_historico.pop_front()
	_chamar(_callback_de(_ao_entrar, para), de, para, contexto)
	mudou.emit(de, para)
	return true


## true se ir_para(para, contexto) seria aceito agora (sem transitar).
## Atenção: avalia a guarda, então guardas devem ser puras (sem efeito
## colateral) — como devem ser de qualquer forma.
func pode_ir(para: int, contexto: Dictionary = {}) -> bool:
	return _motivo_recusa(para, contexto).is_empty()


## Estado atual, ou SEM_ESTADO antes de iniciar().
func atual() -> int:
	return _atual


## Nome legível do estado atual ("" antes de iniciar()).
func nome_atual() -> String:
	return nome_de(_atual)


## Nome legível de um estado registrado ("" se desconhecido).
func nome_de(id: int) -> String:
	return String(_nomes[id]) if _nomes.has(id) else ""


func esta_em(id: int) -> bool:
	return _atual == id


## Segundos (tempo real) desde que entrou no estado atual.
func tempo_no_estado() -> float:
	if _atual == SEM_ESTADO:
		return 0.0
	return float(Time.get_ticks_msec() - _entrou_em_ms) / 1000.0


## Últimos estados visitados, do mais antigo ao atual (cópia).
func historico() -> Array[int]:
	return _historico.duplicate()


## "" se a transição é válida; senão o motivo legível da recusa.
func _motivo_recusa(para: int, contexto: Dictionary) -> String:
	if _atual == SEM_ESTADO:
		return "máquina não iniciada (chamar iniciar())"
	if not _nomes.has(para):
		return "estado %d não registrado" % para
	var declaradas: Dictionary = _transicoes[_atual] \
		if _transicoes.has(_atual) else {}
	if not declaradas.has(para):
		if _estrito:
			return "transição %s -> %s não declarada" % [nome_atual(), nome_de(para)]
		return ""
	var guarda: Callable = declaradas[para]
	# Só `true` de verdade libera: guarda que retorna 1/"sim"/null por
	# engano veta em vez de liberar (bool("false") seria true, e
	# comparar String com bool direto é erro de script).
	if guarda.is_valid():
		var veredito: Variant = guarda.call(_atual, para, contexto)
		if typeof(veredito) != TYPE_BOOL or not bool(veredito):
			return "guarda vetou %s -> %s" % [nome_atual(), nome_de(para)]
	return ""


func _callback_de(mapa: Dictionary, id: int) -> Callable:
	return mapa[id] if mapa.has(id) else Callable()


func _chamar(callback: Callable, de: int, para: int, contexto: Dictionary) -> void:
	if callback.is_valid():
		callback.call(de, para, contexto)


## 494: transicoes disponiveis agora (UI/diretor sem tentar e
## falhar) + salvar/carregar estado e historico (checkpoint).
func transicoes_disponiveis(contexto: Dictionary = {}) -> Array[int]:
	var lista: Array[int] = []
	if _atual == SEM_ESTADO:
		return lista
	for para: Variant in _nomes.keys():
		if pode_ir(int(para), contexto):
			lista.append(int(para))
	return lista


func salvar_estado() -> Dictionary:
	return {"atual": _atual, "historico": Array(_historico)}


func carregar_estado(dados: Dictionary) -> bool:
	var atual_salvo: int = int(dados.get("atual", SEM_ESTADO))
	if not _nomes.has(atual_salvo):
		return false
	_atual = atual_salvo
	_entrou_em_ms = Time.get_ticks_msec()
	_historico.clear()
	var hist: Variant = dados.get("historico", [])
	if typeof(hist) == TYPE_ARRAY:
		for item: Variant in (hist as Array):
			if typeof(item) == TYPE_INT or typeof(item) == TYPE_FLOAT:
				if _nomes.has(int(item)):
					_historico.append(int(item))
	if _historico.is_empty() or _historico[-1] != _atual:
		_historico.append(_atual)
	while _historico.size() > _HISTORICO_MAX:
		_historico.pop_front()
	return true
