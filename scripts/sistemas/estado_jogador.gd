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
const Validacao := preload("res://scripts/core/validacao.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")

signal ruido_emitido(posicao: Vector3, tipo: String, raio_m: float)
signal item_usado(item: String)

const CURA_KIT: float = 45.0
const CURA_COMIDA: float = 18.0
const CURA_AGUA: float = 6.0
## Frente AF — efeitos distintos ao longo do tempo (uso gradual):
## kit age rápido e estanca; comida é lenta e longa (digestão);
## água cura pouco mas limpa contaminação leve; bandagem estanca
## e cura pouco. Totais iguais aos instantâneos legados (×cura da
## dificuldade) — o que muda é o TEMPO e o efeito colateral, não
## a generosidade: escassez continua a mesma.
const TEMPO_KIT_S: float = 12.0
const TEMPO_COMIDA_S: float = 45.0
const TEMPO_AGUA_S: float = 20.0
const TEMPO_BANDAGEM_S: float = 20.0
const CURA_BANDAGEM: float = 8.0
const LIMPEZA_AGUA: float = 4.0
## Necessidades (opt-in): fome/sede 0..100, decaimento por minuto
## de jogo. Desligadas por padrão = comportamento anterior.
const FOME_POR_MIN: float = 1.2
const SEDE_POR_MIN: float = 2.0

# Tipos são os scripts preloaded (sem class_name): chamada errada
# vira erro de parse, não surpresa em runtime no aparelho.
# Dificuldade vigente (Frente U): cura/limpeza escalam aqui, radiação
# no radiacao.gd. Fora do save de propósito (ver dificuldade.gd):
# aplicar_dificuldade() é chamado na montagem/restauração a partir
# de Config.dificuldade, e carregar() não reseta o perfil.
var _dificuldade: int = Dificuldade.NORMAL

var saude: Saude
var radiacao: Radiacao
var inventario: Inventario
var interacao: Interacao

var _necessidades_ativas: bool = false
var _fome: float = 100.0   # 100 = saciado
var _sede: float = 100.0   # 100 = hidratado


func _init() -> void:
	saude = Saude.new()
	radiacao = Radiacao.new()
	inventario = Inventario.new()
	interacao = Interacao.new()


## Aplica Fácil/Normal/Difícil (0/1/2) nos sistemas do jogador.
## Seguro chamar depois de carregar(): só troca multiplicadores,
## não mexe em HP, contaminação nem inventário salvos.
func aplicar_dificuldade(nivel_dificuldade: int) -> void:
	_dificuldade = Dificuldade.normalizar(nivel_dificuldade)
	radiacao.definir_dificuldade(_dificuldade)


func dificuldade() -> int:
	return _dificuldade


## ctx: {taxa_ambiental, em_contato} — máscara vem do inventário.
func atualizar(delta: float, ctx: Dictionary = {}) -> void:
	delta = Validacao.delta_seguro(delta)
	saude.atualizar(delta)
	inventario.atualizar(delta)
	var rad_ctx: Dictionary = ctx.duplicate()
	rad_ctx["mascara_equipada"] = inventario.mascara_equipada()
	radiacao.atualizar(delta, rad_ctx)
	atualizar_necessidades(delta)


## Tick isolado das necessidades: gameplay atualiza saúde/inventário
## e radiação (via capítulo) separadamente, então pode chamar só
## isto sem contar nenhum sistema em dobro.
func atualizar_necessidades(delta: float) -> void:
	delta = Validacao.delta_seguro(delta)
	if _necessidades_ativas and delta > 0.0:
		var mult: float = Dificuldade.mult("necessidades", _dificuldade)
		_fome = clampf(_fome - FOME_POR_MIN * mult * delta / 60.0,
			0.0, 100.0)
		_sede = clampf(_sede - SEDE_POR_MIN * mult * delta / 60.0,
			0.0, 100.0)


## Dano de contato com contaminado: fere E contamina. Com
## [param com_sangramento] (opt-in da integração), golpe de 8+ abre
## sangramento proporcional, escalado pelo eixo da dificuldade —
## bandagem/kit estanca. Sem o parâmetro, idêntico ao anterior.
func receber_ataque_contaminado(dano: float,
		com_sangramento: bool = false) -> Dictionary:
	var ctx: Dictionary = {}
	if com_sangramento and is_finite(dano) and dano >= 8.0:
		# Frente BF: 0.02*dano por 24s (antes 0.03 por 30s). Um
		# golpe isolado sem tratar custava ~14 HP extras de
		# sangramento — quase outro golpe inteiro; agora ~7-8,
		# ainda cobra bandagem/kit sem dobrar o dano do golpe.
		ctx = {"sangramento_taxa": clampf(dano * 0.02, 0.18, 0.65)
				* Dificuldade.mult("sangramento", _dificuldade),
			"sangramento_s": 24.0}
	var r: Dictionary = saude.aplicar_dano(dano, "contaminado", ctx)
	radiacao.atualizar(0.5, {"taxa_ambiental": 0.0, "em_contato": true,
		"mascara_equipada": inventario.mascara_equipada()})
	r["contaminacao"] = radiacao.nivel()
	return r


## Tremor total (ferimento + contaminação) pra mira/câmera.
func tremor_total() -> float:
	return clampf(saude.tremor() + radiacao.tremor(), 0.0, 1.0)


## Liga/desliga fome/sede (Frente AF). Desligado = padrão anterior:
## comer/beber só curam. Ligado, comer/beber (qualquer via) também
## repõem saciedade/hidratação e o vazio cobra em multiplicadores().
func ativar_necessidades(ativas: bool) -> void:
	_necessidades_ativas = ativas


func necessidades_ativas() -> bool:
	return _necessidades_ativas


func fome() -> float:
	return _fome


func sede() -> float:
	return _sede


## Multiplicadores combinados prontos pra integração (player/câmera/
## arma): ferimento × sintomas de contaminação × carga da mochila
## × necessidades. Tudo 1.0 com Marley inteiro, limpo, leve e
## saciado — nenhum sistema cobra sem motivo visível.
func multiplicadores() -> Dictionary:
	var sintomas: Dictionary = radiacao.sintomas()
	var ritmo_necessidades: float = 1.0
	if _necessidades_ativas:
		# Só cobra no fundo do poço (<25): fome/sede são pressão de
		# exploração, não barra que pune o tempo todo.
		if _fome < 25.0:
			ritmo_necessidades *= lerpf(0.9, 1.0, _fome / 25.0)
		if _sede < 25.0:
			ritmo_necessidades *= lerpf(0.88, 1.0, _sede / 25.0)
	return {
		"velocidade": saude.velocidade_mult()
			* float(sintomas["velocidade_mult"])
			* inventario.velocidade_mult_carga()
			* ritmo_necessidades,
		"mira": saude.mira_mult() * float(sintomas["mira_mult"]),
		"tremor": tremor_total(),
		"ritmo": float(sintomas["ritmo_mult"]) * ritmo_necessidades,
		"sintomas": sintomas,
	}


func usar_kit_medico() -> Dictionary:
	if inventario.remover("kit_medico", 1) <= 0:
		return {"aceito": false, "motivo": "sem kit médico"}
	var mult_cura: float = Dificuldade.mult("cura", _dificuldade)
	var curado: float = saude.curar(CURA_KIT * mult_cura)
	var limpo: float = radiacao.limpar(Radiacao.LIMPEZA_KIT * mult_cura)
	item_usado.emit("kit_medico")
	return {"aceito": true, "curado": curado, "contaminacao_removida": limpo,
		"hp": saude.hp(), "contaminacao": radiacao.nivel()}


func comer() -> Dictionary:
	if inventario.remover("comida", 1) <= 0:
		return {"aceito": false, "motivo": "sem comida"}
	var curado: float = saude.curar(CURA_COMIDA
		* Dificuldade.mult("cura", _dificuldade))
	_fome = clampf(_fome + 45.0, 0.0, 100.0)
	item_usado.emit("comida")
	return {"aceito": true, "curado": curado, "hp": saude.hp()}


func beber_agua() -> Dictionary:
	if inventario.remover("agua", 1) <= 0:
		return {"aceito": false, "motivo": "sem água"}
	var curado: float = saude.curar(CURA_AGUA
		* Dificuldade.mult("cura", _dificuldade))
	_sede = clampf(_sede + 50.0, 0.0, 100.0)
	item_usado.emit("agua")
	return {"aceito": true, "curado": curado, "hp": saude.hp()}


## --- Uso gradual (Frente AF): mesmo total, ao longo do tempo ---
## Os usar_* instantâneos acima ficam como compatibilidade (HUD/
## gameplay atuais); a integração troca a chamada por estas quando
## quiser o tempo de uso cobrando vulnerabilidade. Item só é
## consumido se o efeito couber (fila cheia não come o item).

func usar_kit_medico_gradual() -> Dictionary:
	if not inventario.tem("kit_medico"):
		return {"aceito": false, "motivo": "sem kit médico"}
	var mult_cura: float = Dificuldade.mult("cura", _dificuldade)
	var taxa: float = saude.aplicar_cura_gradual(
		CURA_KIT * mult_cura, TEMPO_KIT_S, "kit_medico")
	if taxa <= 0.0:
		return {"aceito": false, "motivo": "efeitos demais em curso"}
	inventario.remover("kit_medico", 1)
	var estancou: bool = saude.estancar_sangramento()
	radiacao.iniciar_limpeza_gradual(
		Radiacao.LIMPEZA_KIT * mult_cura, TEMPO_KIT_S)
	item_usado.emit("kit_medico")
	return {"aceito": true, "cura_total": CURA_KIT * mult_cura,
		"duracao_s": TEMPO_KIT_S, "estancou_sangramento": estancou,
		"hp": saude.hp(), "contaminacao": radiacao.nivel()}


func comer_gradual() -> Dictionary:
	if not inventario.tem("comida"):
		return {"aceito": false, "motivo": "sem comida"}
	var total: float = CURA_COMIDA \
		* Dificuldade.mult("cura", _dificuldade)
	if saude.aplicar_cura_gradual(total, TEMPO_COMIDA_S, "comida") <= 0.0:
		return {"aceito": false, "motivo": "efeitos demais em curso"}
	inventario.remover("comida", 1)
	_fome = clampf(_fome + 45.0, 0.0, 100.0)
	item_usado.emit("comida")
	return {"aceito": true, "cura_total": total,
		"duracao_s": TEMPO_COMIDA_S, "hp": saude.hp()}


func beber_agua_gradual() -> Dictionary:
	if not inventario.tem("agua"):
		return {"aceito": false, "motivo": "sem água"}
	var mult_cura: float = Dificuldade.mult("cura", _dificuldade)
	var total: float = CURA_AGUA * mult_cura
	if saude.aplicar_cura_gradual(total, TEMPO_AGUA_S, "agua") <= 0.0:
		return {"aceito": false, "motivo": "efeitos demais em curso"}
	inventario.remover("agua", 1)
	# Água limpa contaminação leve (enxágue/hidratação) — pouco,
	# pra não substituir kit/máscara.
	radiacao.iniciar_limpeza_gradual(LIMPEZA_AGUA * mult_cura,
		TEMPO_AGUA_S)
	_sede = clampf(_sede + 50.0, 0.0, 100.0)
	item_usado.emit("agua")
	return {"aceito": true, "cura_total": total,
		"duracao_s": TEMPO_AGUA_S, "hp": saude.hp()}


## Bandagem (fabricável: pano+álcool): estanca sangramento e cura
## pouco ao longo do tempo. Recusa desperdício óbvio (inteiro e sem
## sangrar) sem consumir — UI explica pelo motivo.
func usar_bandagem() -> Dictionary:
	if not inventario.tem("bandagem"):
		return {"aceito": false, "motivo": "sem bandagem"}
	if not saude.sangrando() and saude.hp() >= saude.hp_max:
		return {"aceito": false, "motivo": "sem ferimento pra tratar"}
	var total: float = CURA_BANDAGEM \
		* Dificuldade.mult("cura", _dificuldade)
	if saude.aplicar_cura_gradual(total, TEMPO_BANDAGEM_S,
			"bandagem") <= 0.0:
		return {"aceito": false, "motivo": "efeitos demais em curso"}
	inventario.remover("bandagem", 1)
	var estancou: bool = saude.estancar_sangramento()
	item_usado.emit("bandagem")
	return {"aceito": true, "cura_total": total,
		"duracao_s": TEMPO_BANDAGEM_S,
		"estancou_sangramento": estancou, "hp": saude.hp()}


## Crafting pela fachada (UI lê inventario.receitas()).
func fabricar(receita: String) -> Dictionary:
	return inventario.fabricar(receita)


## Atira com a arma equipada e emite o ruído do tiro na posição.
func atirar(posicao: Vector3) -> Dictionary:
	var r: Dictionary = inventario.atirar()
	if Validacao.booleano(r, "disparou", false):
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


## Formato inalterado pela dificuldade (versao 1): save antigo carrega
## igual e save novo abre em código antigo; o perfil vem das opções.
## "necessidades" (Frente AF) é chave opcional aditiva na versao 1.
func salvar() -> Dictionary:
	return {"versao": 1, "saude": saude.salvar(),
		"radiacao": radiacao.salvar(), "inventario": inventario.salvar(),
		"necessidades": {"ativas": _necessidades_ativas,
			"fome": _fome, "sede": _sede}}


func carregar(d: Dictionary) -> bool:
	if Validacao.inteiro(d, "versao", 0, -1000000, 1000000) != 1:
		return false
	saude.carregar(Validacao.dicionario(d, "saude"))
	radiacao.carregar(Validacao.dicionario(d, "radiacao"))
	inventario.carregar(Validacao.dicionario(d, "inventario"))
	var nec: Dictionary = Validacao.dicionario(d, "necessidades")
	_necessidades_ativas = Validacao.booleano(nec, "ativas", false)
	_fome = Validacao.numero(nec, "fome", 100.0, 0.0, 100.0)
	_sede = Validacao.numero(nec, "sede", 100.0, 0.0, 100.0)
	return true


## 499: resumo unico p/ HUD/pausa/save-debug + preset da casa a
## noite (necessidades pausadas e saciadas no prologo domestico).
func resumo_estado() -> Dictionary:
	return {"hp": saude.hp(), "ferimento": saude.nivel_ferimento(),
		"contaminacao": radiacao.nivel(),
		"faixa": radiacao.faixa(), "fome": _fome, "sede": _sede,
		"peso_kg": inventario.peso_total_kg(),
		"carga": inventario.carga_fracao(),
		"arma": inventario.arma_equipada(),
		"mascara": inventario.mascara_equipada(),
		"multiplicadores": multiplicadores()}


func aplicar_preset_casa_noite() -> void:
	_necessidades_ativas = false
	_fome = maxf(_fome, 85.0)
	_sede = maxf(_sede, 85.0)
