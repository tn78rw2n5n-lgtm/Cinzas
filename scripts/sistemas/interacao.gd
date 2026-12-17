extends RefCounted
## INTERAÇÃO CONTEXTUAL genérica — registro de interagíveis com
## distância/prioridade. Lógica pura, só sinais: o HUD mostra o
## candidato (texto vem de quem registrou — nenhuma fala inventada
## aqui) e o toque chama interagir().
##
## Uso:
##   const Interacao := preload("res://scripts/sistemas/interacao.gd")
##   var inter := Interacao.new()
##   inter.registrar("kit_1", pos, {"raio_m": 1.8, "prioridade": 5,
##       "texto": "Pegar kit médico", "dados": {"item": "kit_medico"}})
##   var cand: Dictionary = inter.melhor_candidato(marley_pos, frente)
##   if not cand.is_empty(): inter.interagir(String(cand["id"]))

signal interagiu(id: String, dados: Dictionary)
signal candidato_mudou(id: String)  # "" = nenhum (HUD esconde o botão)

var _registro: Dictionary = {}  # id -> {pos, raio_m, prioridade, texto, dados, habilitado}
var _candidato_atual: String = ""


func registrar(id: String, pos: Vector3, opcoes: Dictionary = {}) -> void:
	_registro[id] = {
		"pos": pos,
		"raio_m": float(opcoes.get("raio_m", 1.8)),
		"prioridade": int(opcoes.get("prioridade", 0)),
		"texto": String(opcoes.get("texto", "Interagir")),
		"dados": (opcoes.get("dados", {}) as Dictionary).duplicate(),
		"habilitado": bool(opcoes.get("habilitado", true)),
		"uso_unico": bool(opcoes.get("uso_unico", false)),
	}


func remover(id: String) -> void:
	_registro.erase(id)
	if _candidato_atual == id:
		_candidato_atual = ""
		candidato_mudou.emit("")


func definir_habilitado(id: String, habilitado: bool) -> void:
	if _registro.has(id):
		_registro[id]["habilitado"] = habilitado


func atualizar_posicao(id: String, pos: Vector3) -> void:
	if _registro.has(id):
		_registro[id]["pos"] = pos


func registrado(id: String) -> bool:
	return _registro.has(id)


func total() -> int:
	return _registro.size()


## Melhor interagível ao alcance: pontua prioridade alta, perto e na
## frente do olhar. Retorna {} se nenhum. Emite candidato_mudou
## quando o escolhido troca (HUD não precisa fazer polling de texto).
func melhor_candidato(pos_jogador: Vector3,
		frente_jogador: Vector3 = Vector3.ZERO) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_pontos: float = -1.0e9
	var frente: Vector3 = frente_jogador
	frente.y = 0.0
	var tem_frente: bool = frente.length() > 0.01
	if tem_frente:
		frente = frente.normalized()
	for id: String in _registro:
		var r: Dictionary = _registro[id]
		if not bool(r["habilitado"]):
			continue
		var delta: Vector3 = (r["pos"] as Vector3) - pos_jogador
		var dist: float = delta.length()
		if dist > float(r["raio_m"]):
			continue
		var pontos: float = float(r["prioridade"]) * 10.0 - dist * 2.0
		if tem_frente and dist > 0.05:
			var d_h: Vector3 = delta
			d_h.y = 0.0
			if d_h.length() > 0.01:
				# Na frente do olhar ganha; atrás perde (não interage de costas).
				pontos += frente.dot(d_h.normalized()) * 3.0
		if pontos > melhor_pontos:
			melhor_pontos = pontos
			melhor = {"id": id, "texto": String(r["texto"]),
				"distancia": dist, "prioridade": int(r["prioridade"]),
				"dados": (r["dados"] as Dictionary).duplicate()}
	var novo_id: String = String(melhor.get("id", ""))
	if novo_id != _candidato_atual:
		_candidato_atual = novo_id
		candidato_mudou.emit(novo_id)
	return melhor


## Executa a interação (sinal pra integração aplicar o efeito).
## uso_unico remove do registro depois (item pego some do mundo).
func interagir(id: String) -> Dictionary:
	if not _registro.has(id):
		return {"aceito": false, "motivo": "interagível inexistente: " + id}
	var r: Dictionary = _registro[id]
	if not bool(r["habilitado"]):
		return {"aceito": false, "motivo": "interagível desabilitado: " + id}
	var dados: Dictionary = (r["dados"] as Dictionary).duplicate()
	interagiu.emit(id, dados)
	if bool(r["uso_unico"]):
		remover(id)
	return {"aceito": true, "id": id, "dados": dados}


func candidato_atual() -> String:
	return _candidato_atual
