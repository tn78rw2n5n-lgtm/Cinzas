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
## leva dano ou ouve tiro (se tiver grupo ligado via ia.definir_grupo).

signal alerta_emitido(origem: RefCounted, posicao: Vector3, tipo: String)
signal alerta_entregue(destino: RefCounted, posicao: Vector3, tipo: String)

## Atraso base + por metro de distância até quem recebe (grito leva
## tempo pra ser entendido; longe = mais tarde e menos preciso).
const ATRASO_BASE_S: float = 0.45
const ATRASO_POR_METRO_S: float = 0.045
const ATRASO_MAX_S: float = 2.2
## Tipos de alerta e força que cada um injeta no medidor de quem recebe.
const FORCA_POR_TIPO: Dictionary = {
	"alvo_confirmado": 0.55,  # "ELE TÁ AQUI!" — vão investigar o ponto
	"dano": 0.7,              # grito de dor: atenção total pro ponto
	"tiro": 0.45,             # tiro ouvido por um, repassado aos outros
	"ruido_forte": 0.3,
}

var _membros: Array = []        # Array[RefCounted] (contaminado_ia)
var _pendentes: Array = []      # {destino, posicao, tipo, forca, resta_s}
var _tempo: float = 0.0


func registrar(ia: RefCounted) -> void:
	if ia != null and not _membros.has(ia):
		_membros.append(ia)
		ia.call("definir_grupo", self)


func remover(ia: RefCounted) -> void:
	_membros.erase(ia)
	_pendentes = _pendentes.filter(
		func(p: Dictionary) -> bool: return p["destino"] != ia)


func membros() -> Array:
	return _membros.duplicate()


func tamanho() -> int:
	return _membros.size()


## Quantos ainda são ameaça ativa (não neutralizados/fugindo pra longe).
func ativos() -> int:
	var n: int = 0
	for ia: RefCounted in _membros:
		if bool(ia.call("esta_ativo")):
			n += 1
	return n


## Quantos estão em combate agora (perseguindo/atacando/buscando).
func em_combate() -> int:
	var n: int = 0
	for ia: RefCounted in _membros:
		if bool(ia.call("em_combate")):
			n += 1
	return n


## Um membro avisa os outros. tipo em FORCA_POR_TIPO. Quem emite não
## recebe o próprio alerta; neutralizado não emite nem recebe.
func emitir_alerta(origem: RefCounted, posicao: Vector3, tipo: String) -> int:
	if origem != null and not bool(origem.call("esta_ativo")):
		return 0
	var forca: float = float(FORCA_POR_TIPO.get(tipo, 0.3))
	var enfileirados: int = 0
	for ia: RefCounted in _membros:
		if ia == origem or not bool(ia.call("esta_ativo")):
			continue
		var dist: float = (ia.call("posicao") as Vector3).distance_to(posicao)
		var atraso: float = clampf(ATRASO_BASE_S + dist * ATRASO_POR_METRO_S,
			ATRASO_BASE_S, ATRASO_MAX_S)
		_pendentes.append({"destino": ia, "posicao": posicao, "tipo": tipo,
			"forca": forca, "resta_s": atraso})
		enfileirados += 1
	if enfileirados > 0:
		alerta_emitido.emit(origem, posicao, tipo)
	return enfileirados


## Entrega alertas vencidos. Chamar todo frame (barato: fila pequena).
func atualizar(delta: float) -> void:
	_tempo += delta
	if _pendentes.is_empty():
		return
	var restantes: Array = []
	for p: Dictionary in _pendentes:
		p["resta_s"] = float(p["resta_s"]) - delta
		if float(p["resta_s"]) <= 0.0:
			var destino: RefCounted = p["destino"]
			if bool(destino.call("esta_ativo")):
				destino.call("receber_alerta_grupo", p["posicao"],
					String(p["tipo"]), float(p["forca"]))
				alerta_entregue.emit(destino, p["posicao"], String(p["tipo"]))
		else:
			restantes.append(p)
	_pendentes = restantes


func pendentes() -> int:
	return _pendentes.size()
