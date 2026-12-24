extends RefCounted
## GRUPO / ALERTA coletivo dos contaminados. Quando um confirma o
## Marley, leva dano ou ouve tiro, ele grita/age e os outros ficam
## sabendo — COM ATRASO (reação humana, distância) e sem telepatia:
## quem recebe o alerta ganha um PONTO pra investigar e alerta parcial,
## não a posição exata em tempo real. Dá pra quebrar o grupo fugindo
## da linha de visão antes do alerta se espalhar.
##
## Uso:
##   const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
##   var grupo := GrupoAlerta.new()
##   grupo.registrar(ia)                 # ia = contaminado_ia.gd
##   grupo.atualizar(delta)              # todo frame (entrega atrasos)
## A IA chama grupo.emitir_alerta(...) sozinha quando confirma alvo,
## leva dano ou ouve tiro (se tiver grupo ligado via registrar()).
##
## Tipagem: membros são ContaminadoIA (tipo = script preloaded, sem
## class_name) — nada de chamada por nome em string. A direção
## inversa (IA -> grupo) NÃO preload este arquivo (evita ciclo de
## preload): registrar() entrega à IA dois Callables tipados
## (emitir_alerta/posicoes_membros) via definir_callbacks_grupo().
## Além dos sinais, `eventos` (core/eventos.gd) espelha os alertas com
## esquema de tipos validado, pra quem preferir assinar no barramento.

const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const Eventos := preload("res://scripts/core/eventos.gd")
const Validacao := preload("res://scripts/core/validacao.gd")

signal alerta_emitido(origem: ContaminadoIA, posicao: Vector3, tipo: String)
signal alerta_entregue(destino: ContaminadoIA, posicao: Vector3, tipo: String)

## Atraso base + por metro de distância até quem recebe (grito leva
## tempo pra ser entendido; longe = mais tarde e menos preciso).
const ATRASO_BASE_S: float = 0.45
const ATRASO_POR_METRO_S: float = 0.045
const ATRASO_MAX_S: float = 2.2
## Tipos de alerta e força que cada um injeta no medidor de quem recebe.
const FORCA_POR_TIPO: Dictionary = {
	"alvo_confirmado": 0.55,  # "ELE TÁ AQUI!" — vão investigar o ponto
	"dano": 0.7,              # grito de dor: atenção total pro ponto
	"ferido_recuando": 0.62,  # ferido recuando/fugindo grita pros outros
	"tiro": 0.45,             # tiro ouvido por um, repassado aos outros
	"ruido_forte": 0.3,
	"perdeu_alvo": 0.35,      # "sumiu pra lá!" — ponto velho, força menor
}
## Até onde o grito alcança (m, de quem grita até quem ouve). Além
## disso ninguém ouve: sem telepatia nem enxame do bairro inteiro.
const ALCANCE_POR_TIPO: Dictionary = {
	"alvo_confirmado": 38.0, "dano": 42.0, "ferido_recuando": 42.0,
	"tiro": 60.0, "ruido_forte": 30.0, "perdeu_alvo": 32.0,
}
## Erro do ponto repassado: grito de dor localiza bem (quem grita está
## lá); direção de tiro repassada é vaga. Multiplica o erro por distância.
const ERRO_POR_TIPO: Dictionary = {
	"alvo_confirmado": 1.0, "dano": 0.7, "ferido_recuando": 0.8,
	"tiro": 1.35, "ruido_forte": 1.2, "perdeu_alvo": 1.25,
}
## Reação escalonada: cada ouvinte a mais demora um pouco mais pra
## entender/agir — o grupo não vira a cabeça em sincronia perfeita.
const ATRASO_ESCALONADO_S: float = 0.16
## Nomes dos eventos espelhados no barramento `eventos`.
const EV_ALERTA_EMITIDO: StringName = &"alerta_emitido"
const EV_ALERTA_ENTREGUE: StringName = &"alerta_entregue"

## Barramento tipado (core/eventos.gd) espelhando os sinais acima:
## argumentos (origem/destino, posicao: Vector3, tipo: String); o
## primeiro é TYPE_NIL (qualquer) porque alerta externo tem origem null.
var eventos: Eventos

var _membros: Array[ContaminadoIA] = []
var _pendentes: Array = []      # {destino, posicao, tipo, forca, resta_s}
var _tempo: float = 0.0


func _init() -> void:
	eventos = Eventos.new()
	eventos.definir_evento(EV_ALERTA_EMITIDO,
		[TYPE_NIL, TYPE_VECTOR3, TYPE_STRING])
	eventos.definir_evento(EV_ALERTA_ENTREGUE,
		[TYPE_NIL, TYPE_VECTOR3, TYPE_STRING])


func registrar(ia: ContaminadoIA) -> void:
	if ia != null and not _membros.has(ia):
		_membros.append(ia)
		ia.definir_callbacks_grupo(emitir_alerta, posicoes_membros)


func remover(ia: ContaminadoIA) -> void:
	_membros.erase(ia)
	_pendentes = _pendentes.filter(
		func(p: Dictionary) -> bool: return p["destino"] != ia)


func membros() -> Array[ContaminadoIA]:
	return _membros.duplicate()


## Posições dos outros membros (separação/steering da IA, sem ela
## precisar conhecer o grupo nem os colegas).
func posicoes_membros(exceto: ContaminadoIA) -> Array[Vector3]:
	var posicoes: Array[Vector3] = []
	for ia: ContaminadoIA in _membros:
		if ia != exceto:
			posicoes.append(ia.posicao())
	return posicoes


func tamanho() -> int:
	return _membros.size()


## Quantos ainda são ameaça ativa (não neutralizados/fugindo pra longe).
func ativos() -> int:
	var n: int = 0
	for ia: ContaminadoIA in _membros:
		if ia.esta_ativo():
			n += 1
	return n


## Quantos estão em combate agora (perseguindo/atacando/buscando).
func em_combate() -> int:
	var n: int = 0
	for ia: ContaminadoIA in _membros:
		if ia.em_combate():
			n += 1
	return n


## Um membro avisa os outros. tipo em FORCA_POR_TIPO. Quem emite não
## recebe o próprio alerta; neutralizado não emite nem recebe.
func emitir_alerta(origem: ContaminadoIA, posicao: Vector3,
		tipo: String) -> int:
	if origem != null and not origem.esta_ativo():
		return 0
	var forca: float = Validacao.numero(FORCA_POR_TIPO, tipo, 0.3,
		0.0, 1.0)
	var alcance: float = Validacao.numero(ALCANCE_POR_TIPO, tipo, 35.0,
		0.0, 1000.0)
	var erro_tipo: float = Validacao.numero(ERRO_POR_TIPO, tipo, 1.0,
		0.0, 10.0)
	# O grito viaja de QUEM GRITA até quem ouve (não do ponto do alvo):
	# atraso, alcance, força e erro nascem dessa distância.
	var pos_origem: Vector3 = origem.posicao() if origem != null else posicao
	var enfileirados: int = 0
	for ia: ContaminadoIA in _membros:
		if ia == origem or not ia.esta_ativo():
			continue
		var dist: float = ia.posicao().distance_to(pos_origem)
		if dist > alcance:
			continue  # longe demais: não ouviu o grito
		var atraso: float = clampf(ATRASO_BASE_S + dist * ATRASO_POR_METRO_S,
			ATRASO_BASE_S, ATRASO_MAX_S) \
			+ minf(ATRASO_ESCALONADO_S * enfileirados, 0.8)
		# Longe = entende menos e localiza pior (erro em metros, a IA
		# sorteia o ponto dela dentro desse raio: ninguém converge no
		# mesmo pixel — enxame perfeito não existe).
		var forca_efetiva: float = forca \
			* clampf(1.1 - dist / 55.0, 0.55, 1.0)
		var erro_m: float = clampf(0.35 + dist * 0.055, 0.35, 2.4) \
			* erro_tipo
		_pendentes.append({"destino": ia, "posicao": posicao, "tipo": tipo,
			"forca": forca_efetiva, "erro_m": erro_m, "resta_s": atraso})
		enfileirados += 1
	if enfileirados > 0:
		alerta_emitido.emit(origem, posicao, tipo)
		eventos.emitir(EV_ALERTA_EMITIDO, [origem, posicao, tipo])
	return enfileirados


## Entrega alertas vencidos. Chamar todo frame (barato: fila pequena,
## sem alocar array novo quando nada vence — varre de trás pra frente).
func atualizar(delta: float) -> void:
	_tempo += delta
	if _pendentes.is_empty():
		return
	var i: int = _pendentes.size() - 1
	while i >= 0:
		var p: Dictionary = _pendentes[i]
		p["resta_s"] = float(p["resta_s"]) - delta
		if float(p["resta_s"]) <= 0.0:
			_pendentes.remove_at(i)
			var destino: ContaminadoIA = p["destino"]
			if destino.esta_ativo():
				var posicao: Vector3 = p["posicao"]
				var tipo: String = String(p["tipo"])
				destino.receber_alerta_grupo(posicao, tipo,
					float(p["forca"]), float(p.get("erro_m", -1.0)))
				alerta_entregue.emit(destino, posicao, tipo)
				eventos.emitir(EV_ALERTA_ENTREGUE,
					[destino, posicao, tipo])
		i -= 1


func pendentes() -> int:
	return _pendentes.size()
