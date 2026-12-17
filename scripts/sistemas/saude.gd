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

const Validacao := preload("res://scripts/core/validacao.gd")

signal dano_recebido(quantidade: float, fonte: String)
signal curado(quantidade: float)
signal ferimento_mudou(nivel: String)  # "inteiro"|"machucado"|"grave"|"critico"
signal morreu
## Frente AF: sangramento aberto / cura ao longo do tempo.
signal sangramento_mudou(ativo: bool, taxa_por_s: float)
signal efeito_interrompido(fonte: String)  # dano cortou comida/água

const HP_MAX_PADRAO: float = 100.0
const ESPERA_REGEN_S: float = 9.0       # sem dano por esse tempo p/ regenerar
const TAXA_REGEN_POR_S: float = 1.1     # lenta de propósito
const TETO_REGEN_SEM_KIT: float = 55.0  # sozinho, só estabiliza até aqui
## Sangramento: teto de taxa/duração (nem save editado vira morte
## instantânea) e dano mínimo que interrompe efeito de comida/água.
const SANGRAMENTO_TAXA_MAX: float = 2.0
const SANGRAMENTO_DURACAO_MAX_S: float = 120.0
const DANO_INTERROMPE_EFEITO: float = 10.0
const EFEITOS_GRADUAIS_MAX: int = 8

var hp_max: float
var _hp: float
var _tempo_sem_dano_s: float = 99.0
var _nivel: String = "inteiro"
var _morto: bool = false
# Sangramento (0 = estancado). Só existe se alguém iniciar — dano
# comum NÃO sangra sozinho (padrão = comportamento anterior).
var _sangramento_taxa: float = 0.0
var _sangramento_restante_s: float = 0.0
# Curas graduais ativas: [{restante, taxa, fonte}] — kit/comida/água
# agem ao longo do tempo em vez de encher a barra na hora.
var _efeitos: Array = []


func _init(hp_maximo: float = HP_MAX_PADRAO, hp_inicial: float = -1.0) -> void:
	hp_max = hp_maximo if is_finite(hp_maximo) and hp_maximo > 0.0 \
		else HP_MAX_PADRAO
	_hp = hp_max if not is_finite(hp_inicial) or hp_inicial < 0.0 \
		else clampf(hp_inicial, 0.0, hp_max)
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


## Precisão de mira 0..1 pelo ferimento (1 = firme). Integração
## multiplica com radiacao.sintomas()["mira_mult"].
func mira_mult() -> float:
	return 1.0 - tremor() * 0.45


func sangrando() -> bool:
	return _sangramento_taxa > 0.0 and _sangramento_restante_s > 0.0


func taxa_sangramento() -> float:
	return _sangramento_taxa if sangrando() else 0.0


## Abre (ou agrava) sangramento: taxa hp/s por duracao_s. Agravar
## soma taxa até o teto e renova a duração pela maior. Retorna a
## taxa vigente. Quem chama decide quando (golpe fundo, queda) —
## aplicar_dano comum não sangra (compatibilidade).
func iniciar_sangramento(taxa_por_s: float, duracao_s: float) -> float:
	if _morto or not is_finite(taxa_por_s) or not is_finite(duracao_s) \
			or taxa_por_s <= 0.0 or duracao_s <= 0.0:
		return taxa_sangramento()
	var era: bool = sangrando()
	_sangramento_taxa = clampf(_sangramento_taxa + taxa_por_s,
		0.0, SANGRAMENTO_TAXA_MAX)
	_sangramento_restante_s = clampf(
		maxf(_sangramento_restante_s, duracao_s),
		0.0, SANGRAMENTO_DURACAO_MAX_S)
	if not era or not is_equal_approx(_sangramento_taxa, taxa_por_s):
		sangramento_mudou.emit(true, _sangramento_taxa)
	return _sangramento_taxa


## Bandagem/kit estanca. true se havia sangramento pra estancar.
func estancar_sangramento() -> bool:
	if not sangrando():
		_sangramento_taxa = 0.0
		_sangramento_restante_s = 0.0
		return false
	_sangramento_taxa = 0.0
	_sangramento_restante_s = 0.0
	sangramento_mudou.emit(false, 0.0)
	return true


## Cura ao longo do tempo: [param total] hp distribuídos em
## [param duracao_s] (kit rápido, comida lenta). Empilha até
## EFEITOS_GRADUAIS_MAX; além disso o novo efeito é recusado (0.0)
## em vez de virar cura infinita. Retorna a taxa hp/s aceita.
func aplicar_cura_gradual(total: float, duracao_s: float,
		fonte: String = "") -> float:
	if _morto or not is_finite(total) or not is_finite(duracao_s) \
			or total <= 0.0 or duracao_s <= 0.0 \
			or _efeitos.size() >= EFEITOS_GRADUAIS_MAX:
		return 0.0
	var taxa: float = total / duracao_s
	_efeitos.append({"restante": total, "taxa": taxa, "fonte": fonte})
	return taxa


## Cópia dos efeitos graduais ativos (UI mostra "curando…").
func efeitos_ativos() -> Array:
	return _efeitos.duplicate(true)


func cura_gradual_restante() -> float:
	var soma: float = 0.0
	for e: Dictionary in _efeitos:
		soma += float(e["restante"])
	return soma


## ctx opcional (Frente AF): {"sangramento_taxa": float,
## "sangramento_s": float} abre sangramento junto do golpe.
## Sem ctx, comportamento idêntico ao anterior.
func aplicar_dano(quantidade: float, fonte: String = "",
		ctx: Dictionary = {}) -> Dictionary:
	if _morto or not is_finite(quantidade) or quantidade <= 0.0:
		return {"hp_restante": _hp, "morreu": _morto}
	_hp = maxf(_hp - quantidade, 0.0)
	_tempo_sem_dano_s = 0.0
	dano_recebido.emit(quantidade, fonte)
	# Golpe forte interrompe digestão/hidratação em curso (comida e
	# água); curativo de kit/bandagem já aplicado continua agindo.
	if quantidade >= DANO_INTERROMPE_EFEITO:
		var mantidos: Array = []
		for e: Dictionary in _efeitos:
			if String(e["fonte"]) in ["comida", "agua"]:
				efeito_interrompido.emit(String(e["fonte"]))
			else:
				mantidos.append(e)
		_efeitos = mantidos
	var taxa_sang: float = Validacao.numero(ctx, "sangramento_taxa",
		0.0, 0.0, SANGRAMENTO_TAXA_MAX)
	if taxa_sang > 0.0 and _hp > 0.0:
		iniciar_sangramento(taxa_sang, Validacao.numero(ctx,
			"sangramento_s", 30.0, 0.0, SANGRAMENTO_DURACAO_MAX_S))
	_atualizar_nivel()
	if _hp <= 0.0 and not _morto:
		_morto = true
		_efeitos.clear()
		estancar_sangramento()
		morreu.emit()
	return {"hp_restante": _hp, "morreu": _morto, "nivel": _nivel,
		"sangrando": sangrando()}


## Cura de item (kit/comida). Retorna quanto curou de fato.
func curar(quantidade: float) -> float:
	if _morto or not is_finite(quantidade) or quantidade <= 0.0:
		return 0.0
	var antes: float = _hp
	_hp = minf(_hp + quantidade, hp_max)
	if _hp > antes:
		curado.emit(_hp - antes)
		_atualizar_nivel()
	return _hp - antes


## Regeneração lenta: só depois de ESPERA_REGEN_S sem dano e só até
## TETO_REGEN_SEM_KIT — acima disso, precisa de kit/comida.
## Frente AF: sangramento drena (e pode matar se ignorado) e bloqueia
## a regen; curas graduais agem mesmo sangrando (kit segurando o
## Marley de pé enquanto a bandagem não vem).
func atualizar(delta: float) -> void:
	if _morto:
		return
	delta = Validacao.delta_seguro(delta)
	_tempo_sem_dano_s += delta
	# Curas graduais primeiro: o curativo age antes do dreno do tick.
	if not _efeitos.is_empty() and delta > 0.0:
		var curado_tick: float = 0.0
		var restantes: Array = []
		for e: Dictionary in _efeitos:
			var aplica: float = minf(float(e["taxa"]) * delta,
				float(e["restante"]))
			var antes: float = _hp
			_hp = minf(_hp + aplica, hp_max)
			curado_tick += _hp - antes
			e["restante"] = float(e["restante"]) - aplica
			if float(e["restante"]) > 0.0001:
				restantes.append(e)
		_efeitos = restantes
		if curado_tick > 0.0:
			curado.emit(curado_tick)
			_atualizar_nivel()
	if sangrando() and delta > 0.0:
		var tempo: float = minf(delta, _sangramento_restante_s)
		_sangramento_restante_s -= tempo
		_hp = maxf(_hp - _sangramento_taxa * tempo, 0.0)
		_tempo_sem_dano_s = 0.0
		_atualizar_nivel()
		if _hp <= 0.0:
			_morto = true
			_efeitos.clear()
			estancar_sangramento()
			morreu.emit()
			return
		if _sangramento_restante_s <= 0.0:
			# Coagulou sozinho: para de sangrar, mas o HP perdido
			# não volta — escassez continua cobrando.
			_sangramento_taxa = 0.0
			sangramento_mudou.emit(false, 0.0)
		return  # sangrando não regenera
	# Regen não empilha com cura gradual: o total do item é o total
	# (senão kit+regen entregava mais que o kit, furando a escassez).
	if _efeitos.is_empty() and _tempo_sem_dano_s >= ESPERA_REGEN_S \
			and _hp < TETO_REGEN_SEM_KIT:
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


## Campos da Frente AF são opcionais e aditivos: save antigo (só
## hp/hp_max) carrega com sangramento/efeitos zerados, e código
## antigo lendo save novo ignora as chaves extras.
func salvar() -> Dictionary:
	return {"hp": _hp, "hp_max": hp_max,
		"sangramento_taxa": taxa_sangramento(),
		"sangramento_restante_s": _sangramento_restante_s
			if sangrando() else 0.0,
		"efeitos": _efeitos.duplicate(true)}


func carregar(d: Dictionary) -> void:
	hp_max = Validacao.numero(d, "hp_max", HP_MAX_PADRAO, 1.0, 100000.0)
	_hp = Validacao.numero(d, "hp", hp_max, 0.0, hp_max)
	# Save nunca restaura morto: checkpoint gravado no instante da
	# morte voltaria um Marley zumbi (sem regen, sem morrer de novo,
	# soft-lock). Revive estabilizado no teto da regen sem kit (QA Q).
	if _hp <= 0.0:
		_hp = minf(TETO_REGEN_SEM_KIT, hp_max)
	_morto = false
	_sangramento_taxa = Validacao.numero(d, "sangramento_taxa", 0.0,
		0.0, SANGRAMENTO_TAXA_MAX)
	_sangramento_restante_s = Validacao.numero(d,
		"sangramento_restante_s", 0.0, 0.0, SANGRAMENTO_DURACAO_MAX_S)
	if _sangramento_taxa <= 0.0 or _sangramento_restante_s <= 0.0:
		_sangramento_taxa = 0.0
		_sangramento_restante_s = 0.0
	# Efeitos: só entradas bem-formadas e limitadas sobrevivem;
	# tipo errado/lixo no save é descartado, nunca crasha a leitura.
	_efeitos = []
	for bruto: Variant in Validacao.lista(d, "efeitos"):
		if typeof(bruto) != TYPE_DICTIONARY \
				or _efeitos.size() >= EFEITOS_GRADUAIS_MAX:
			continue
		var e: Dictionary = bruto
		var restante: float = Validacao.numero(e, "restante", 0.0,
			0.0, 10000.0)
		var taxa: float = Validacao.numero(e, "taxa", 0.0, 0.0, 1000.0)
		if restante > 0.0 and taxa > 0.0:
			_efeitos.append({"restante": restante, "taxa": taxa,
				"fonte": Validacao.texto(e, "fonte", "")})
	_nivel = _calcular_nivel()
