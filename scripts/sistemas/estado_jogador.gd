extends RefCounted
## ESTADO DO JOGADOR — fachada que agrega saúde + radiação +
## inventário/armas + interação + emissão de ruído. Só sinais, zero
## acoplamento com HUD/cena: integração conecta os sinais onde quiser
## (HUD discreto, áudio, câmera) e alimenta atualizar() por frame.
##
## Uso:
##   const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
##   var jog := EstadoJogador.new()
##   jog.ruido_emitido.connect(func(pos, tipo, raio):
##       for ia in contaminados: ia.ouvir_ruido(pos, tipo, raio))
##   jog.atualizar(delta, {"taxa_ambiental": 0.6, "em_contato": false})
##   jog.usar_kit_medico()       # cura + limpa contaminação
##   jog.comer() / jog.beber_agua()
##   var tiro: Dictionary = jog.atirar(pos_marley)  # já emite o ruído

const Saude := preload("res://scripts/sistemas/saude.gd")
const Radiacao := preload("res://scripts/sistemas/radiacao.gd")
const Inventario := preload("res://scripts/sistemas/inventario.gd")
const Interacao := preload("res://scripts/sistemas/interacao.gd")
const Furtividade := preload("res://scripts/sistemas/furtividade.gd")

signal ruido_emitido(posicao: Vector3, tipo: String, raio_m: float)
signal item_usado(item: String)

const CURA_KIT: float = 45.0
const CURA_COMIDA: float = 18.0
const CURA_AGUA: float = 6.0

var saude: RefCounted
var radiacao: RefCounted
var inventario: RefCounted
var interacao: RefCounted


func _init() -> void:
	saude = Saude.new()
	radiacao = Radiacao.new()
	inventario = Inventario.new()
	interacao = Interacao.new()


## ctx: {taxa_ambiental, em_contato} — máscara vem do inventário.
func atualizar(delta: float, ctx: Dictionary = {}) -> void:
	saude.atualizar(delta)
	inventario.atualizar(delta)
	var rad_ctx: Dictionary = ctx.duplicate()
	rad_ctx["mascara_equipada"] = inventario.mascara_equipada()
	radiacao.atualizar(delta, rad_ctx)


## Dano de contato com contaminado: fere E contamina.
func receber_ataque_contaminado(dano: float) -> Dictionary:
	var r: Dictionary = saude.aplicar_dano(dano, "contaminado")
	radiacao.atualizar(0.5, {"taxa_ambiental": 0.0, "em_contato": true,
		"mascara_equipada": inventario.mascara_equipada()})
	r["contaminacao"] = radiacao.nivel()
	return r


## Tremor total (ferimento + contaminação) pra mira/câmera.
func tremor_total() -> float:
	return clampf(saude.tremor() + radiacao.tremor(), 0.0, 1.0)


func usar_kit_medico() -> Dictionary:
	if inventario.remover("kit_medico", 1) <= 0:
		return {"aceito": false, "motivo": "sem kit médico"}
	var curado: float = saude.curar(CURA_KIT)
	var limpo: float = radiacao.limpar()
	item_usado.emit("kit_medico")
	return {"aceito": true, "curado": curado, "contaminacao_removida": limpo,
		"hp": saude.hp(), "contaminacao": radiacao.nivel()}


func comer() -> Dictionary:
	if inventario.remover("comida", 1) <= 0:
		return {"aceito": false, "motivo": "sem comida"}
	var curado: float = saude.curar(CURA_COMIDA)
	item_usado.emit("comida")
	return {"aceito": true, "curado": curado, "hp": saude.hp()}


func beber_agua() -> Dictionary:
	if inventario.remover("agua", 1) <= 0:
		return {"aceito": false, "motivo": "sem água"}
	var curado: float = saude.curar(CURA_AGUA)
	item_usado.emit("agua")
	return {"aceito": true, "curado": curado, "hp": saude.hp()}


## Atira com a arma equipada e emite o ruído do tiro na posição.
func atirar(posicao: Vector3) -> Dictionary:
	var r: Dictionary = inventario.atirar()
	if bool(r.get("disparou", false)):
		var tipo: String = "tiro_" + String(r["arma"]) \
			if String(r["arma"]) != "faca" else "faca"
		emitir_ruido(posicao, tipo)
	return r


## Emite ruído de qualquer ação (passo, corrida, queda, vidro...).
## Retorna o raio audível usado.
func emitir_ruido(posicao: Vector3, tipo: String,
		agachado: bool = false, superficie: String = "concreto") -> float:
	var raio: float = Furtividade.raio_ruido(tipo, agachado, superficie)
	ruido_emitido.emit(posicao, tipo, raio)
	return raio


## Ruído de movimento por passo dado (ligar no player.passo_dado).
func ruido_de_passo(posicao: Vector3, velocidade_m_s: float,
		agachado: bool, correndo: bool,
		superficie: String = "concreto") -> float:
	var tipo: String = Furtividade.tipo_ruido_movimento(
		velocidade_m_s, agachado, correndo)
	if tipo == "":
		return 0.0
	return emitir_ruido(posicao, tipo, agachado, superficie)


func salvar() -> Dictionary:
	return {"versao": 1, "saude": saude.salvar(),
		"radiacao": radiacao.salvar(), "inventario": inventario.salvar()}


func carregar(d: Dictionary) -> bool:
	if int(d.get("versao", 0)) != 1:
		return false
	saude.carregar(d.get("saude", {}))
	radiacao.carregar(d.get("radiacao", {}))
	inventario.carregar(d.get("inventario", {}))
	return true
