extends RefCounted
## SAÚDE / FERIMENTO do Marley — lógica pura, só sinais (sem HUD).
## Marley é vulnerável: dano deixa ferimento que manca e treme;
## regeneração é LENTA e só fora de perigo (sem barra que enche
## sozinha no meio da briga). Kit médico cura de verdade.
##
## Uso:
##   const Saude := preload("res://scripts/sistemas/saude.gd")
##   var saude := Saude.new()
##   saude.dano_recebido.connect(func(d, fonte): ...)
##   saude.aplicar_dano(14.0, "contaminado")
##   saude.atualizar(delta)  # regeneração lenta
##   saude.velocidade_mult() # mancar: player multiplica o ritmo

signal dano_recebido(quantidade: float, fonte: String)
signal curado(quantidade: float)
signal ferimento_mudou(nivel: String)  # "inteiro"|"machucado"|"grave"|"critico"
signal morreu

const HP_MAX_PADRAO: float = 100.0
const ESPERA_REGEN_S: float = 9.0       # sem dano por esse tempo p/ regenerar
const TAXA_REGEN_POR_S: float = 1.1     # lenta de propósito
const TETO_REGEN_SEM_KIT: float = 55.0  # sozinho, só estabiliza até aqui

var hp_max: float
var _hp: float
var _tempo_sem_dano_s: float = 99.0
var _nivel: String = "inteiro"
var _morto: bool = false


func _init(hp_maximo: float = HP_MAX_PADRAO, hp_inicial: float = -1.0) -> void:
	hp_max = hp_maximo
	_hp = hp_max if hp_inicial < 0.0 else clampf(hp_inicial, 0.0, hp_max)
	_nivel = _calcular_nivel()


func hp() -> float:
	return _hp


func fracao() -> float:
	return _hp / hp_max if hp_max > 0.0 else 0.0


func esta_morto() -> bool:
	return _morto


func nivel_ferimento() -> String:
	return _nivel


## Mancando: grave/crítico anda mais devagar (player aplica).
func velocidade_mult() -> float:
	match _nivel:
		"machucado":
			return 0.92
		"grave":
			return 0.78
		"critico":
			return 0.62
	return 1.0


## Tremor de mira/respiração 0..1 (integração aplica na câmera/arma).
func tremor() -> float:
	match _nivel:
		"machucado":
			return 0.15
		"grave":
			return 0.4
		"critico":
			return 0.7
	return 0.0


func aplicar_dano(quantidade: float, fonte: String = "") -> Dictionary:
	if _morto or quantidade <= 0.0:
		return {"hp_restante": _hp, "morreu": _morto}
	_hp = maxf(_hp - quantidade, 0.0)
	_tempo_sem_dano_s = 0.0
	dano_recebido.emit(quantidade, fonte)
	_atualizar_nivel()
	if _hp <= 0.0 and not _morto:
		_morto = true
		morreu.emit()
	return {"hp_restante": _hp, "morreu": _morto, "nivel": _nivel}


## Cura de item (kit/comida). Retorna quanto curou de fato.
func curar(quantidade: float) -> float:
	if _morto or quantidade <= 0.0:
		return 0.0
	var antes: float = _hp
	_hp = minf(_hp + quantidade, hp_max)
	if _hp > antes:
		curado.emit(_hp - antes)
		_atualizar_nivel()
	return _hp - antes


## Regeneração lenta: só depois de ESPERA_REGEN_S sem dano e só até
## TETO_REGEN_SEM_KIT — acima disso, precisa de kit/comida.
func atualizar(delta: float) -> void:
	if _morto:
		return
	_tempo_sem_dano_s += delta
	if _tempo_sem_dano_s >= ESPERA_REGEN_S and _hp < TETO_REGEN_SEM_KIT:
		_hp = minf(_hp + TAXA_REGEN_POR_S * delta, TETO_REGEN_SEM_KIT)
		_atualizar_nivel()


func _calcular_nivel() -> String:
	var f: float = fracao()
	if f > 0.75:
		return "inteiro"
	if f > 0.45:
		return "machucado"
	if f > 0.2:
		return "grave"
	return "critico"


func _atualizar_nivel() -> void:
	var novo: String = _calcular_nivel()
	if novo != _nivel:
		_nivel = novo
		ferimento_mudou.emit(_nivel)


func salvar() -> Dictionary:
	return {"hp": _hp, "hp_max": hp_max}


func carregar(d: Dictionary) -> void:
	hp_max = float(d.get("hp_max", HP_MAX_PADRAO))
	_hp = clampf(float(d.get("hp", hp_max)), 0.0, hp_max)
	_morto = _hp <= 0.0
	_nivel = _calcular_nivel()
