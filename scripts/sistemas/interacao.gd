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

const Validacao := preload("res://scripts/core/validacao.gd")

signal interagiu(id: String, dados: Dictionary)
signal candidato_mudou(id: String)  # "" = nenhum (HUD esconde o botão)

var _registro: Dictionary = {}  # id -> {pos, raio_m, prioridade, texto, dados, habilitado}
var _candidato_atual: String = ""


func registrar(id: String, pos: Vector3, opcoes: Dictionary = {}) -> void:
	_registro[id] = {
		"pos": pos,
		"raio_m": Validacao.numero(opcoes, "raio_m", 1.8, 0.0, 1000.0),
		"prioridade": Validacao.inteiro(opcoes, "prioridade", 0,
			-1000000, 1000000),
		"texto": Validacao.texto(opcoes, "texto", "Interagir"),
		"dados": Validacao.dicionario(opcoes, "dados"),
		"habilitado": Validacao.booleano(opcoes, "habilitado", true),
		"uso_unico": Validacao.booleano(opcoes, "uso_unico", false),
		# 496: cooldown de reuso + alcance vertical (2 andares:
		# item do terreo nao e candidato do patamar de cima).
		"cooldown_s": Validacao.numero(opcoes, "cooldown_s", 0.0,
			0.0, 3600.0),
		"altura_max_m": Validacao.numero(opcoes, "altura_max_m",
			1.6, 0.1, 20.0),
		"ultimo_uso_ms": -100000000,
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
##
## Candidato correto entre vizinhos (faca/garrafa a 0,63m no mesmo
## balcão, Frente U):
## - distância HORIZONTAL: item sobre balcão (y=0,8) não pode parecer
##   mais longe que o do chão — o raio é alcance do braço no plano.
## - atrás do Marley não é candidato (dot < -0,2, além de ~102°),
##   salvo colado nele (<=0,4m, já encostou): botão não oferece o
##   que ele não está vendo.
## - histerese: quem já é o candidato ganha um bônus pequeno, então
##   o botão não fica piscando faca/garrafa a cada passo miúdo;
##   virar o olhar pro outro item vence o bônus e troca.
## - prefixo opcional filtra o registro (ex.: "item:"): sem isso um
##   interagível de outra etapa com prioridade maior (escombros)
##   roubava o candidato e a etapa atual ficava sem botão nenhum.
const BONUS_CANDIDATO_ATUAL: float = 0.35
const DOT_MINIMO_FRENTE: float = -0.2
const DISTANCIA_COLADO_M: float = 0.4


func melhor_candidato(pos_jogador: Vector3,
		frente_jogador: Vector3 = Vector3.ZERO,
		prefixo: String = "") -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_pontos: float = -1.0e9
	var frente: Vector3 = frente_jogador
	frente.y = 0.0
	var tem_frente: bool = frente.length() > 0.01
	if tem_frente:
		frente = frente.normalized()
	for id: String in _registro:
		if prefixo != "" and not id.begins_with(prefixo):
			continue
		var r: Dictionary = _registro[id]
		if not bool(r["habilitado"]):
			continue
		if Time.get_ticks_msec() - int(r.get("ultimo_uso_ms", 0)) \
				< int(float(r.get("cooldown_s", 0.0)) * 1000.0):
			continue
		var delta: Vector3 = (r["pos"] as Vector3) - pos_jogador
		if absf(delta.y) > float(r.get("altura_max_m", 1.6)):
			continue
		delta.y = 0.0
		var dist: float = delta.length()
		if dist > float(r["raio_m"]):
			continue
		var dot_frente: float = 0.0
		if tem_frente and dist > 0.05:
			dot_frente = frente.dot(delta / dist)
			if dot_frente < DOT_MINIMO_FRENTE \
					and dist > DISTANCIA_COLADO_M:
				continue  # de costas: não interage com o que não vê
		var pontos: float = float(r["prioridade"]) * 10.0 - dist * 2.0
		if tem_frente and dist > 0.05:
			# Na frente do olhar ganha; de lado perde um pouco.
			pontos += dot_frente * 3.0
		if id == _candidato_atual:
			pontos += BONUS_CANDIDATO_ATUAL
		if pontos > melhor_pontos:
			melhor_pontos = pontos
			melhor = {"id": id, "texto": String(r["texto"]),
				"distancia": dist, "prioridade": int(r["prioridade"]),
				"dados": (r["dados"] as Dictionary).duplicate()}
	var novo_id: String = String(melhor["id"]) \
		if not melhor.is_empty() else ""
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
	r["ultimo_uso_ms"] = Time.get_ticks_msec()
	interagiu.emit(id, dados)
	if bool(r["uso_unico"]):
		remover(id)
	return {"aceito": true, "id": id, "dados": dados}


func candidato_atual() -> String:
	return _candidato_atual


## 496: cooldown restante de um interagivel (HUD mostra espera).
func cooldown_restante_s(id: String) -> float:
	if not _registro.has(id):
		return 0.0
	var r: Dictionary = _registro[id]
	var falta_ms: int = int(float(r.get("cooldown_s", 0.0)) * 1000.0) \
		- (Time.get_ticks_msec() - int(r.get("ultimo_uso_ms", 0)))
	return maxf(float(falta_ms) / 1000.0, 0.0)
