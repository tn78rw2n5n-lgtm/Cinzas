extends Node3D
## Ator de referência do Marley para inspeção de rosto, roupa e silhueta.
## A sequência de atuação é apenas ferramenta de revisão; não afeta a campanha.
##
## Roupa-piloto aprovada: polo preta e bermuda jeans azul. O padrão é "antes": a aparência limpa do jantar em família. Use
## "depois" apenas para inspecionar a sujeira/fuligem da fase pós-explosão.

@export_enum("antes", "depois") var era_visual: String = "antes"
@export_enum("perto", "medio") var lod_visual: String = "perto"
@export_group("Direção de atuação")
@export var reproduzir_sequencia: bool = true
@export_range(0.5, 1.5, 0.05) var velocidade_sequencia: float = 1.0
@export_range(0.15, 0.8, 0.05) var transicao_expressao: float = 0.38
@export_range(0, 5, 0.05) var pausa_entre_etapas: float = 0.25
@export_range(0.5, 2.0, 0.05) var intensidade_atuacao: float = 1.0
@export var repetir_sequencia: bool = true
@export_range(0, 5, 1) var etapa_inicial: int = 0

const PersonagemScript := preload("res://scripts/personagem.gd")

const SEQUENCIA_ROSTO: Array[Dictionary] = [
	{"expressao": "neutro", "intensidade": 0.72, "duracao": 2.2, "fala": false, "olhar": Vector3(0.0, 1.62, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": ""},
	{"expressao": "surpresa", "intensidade": 0.92, "duracao": 1.9, "fala": true, "olhar": Vector3(-0.42, 1.72, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": "reage_escuta"},
	{"expressao": "medo", "intensidade": 0.88, "duracao": 2.4, "fala": false, "olhar": Vector3(0.48, 1.58, -8.4), "dor": 0.08, "cansaco": 0.08, "curvado": true, "gesto": "olhar"},
	{"expressao": "tristeza", "intensidade": 0.82, "duracao": 2.8, "fala": true, "olhar": Vector3(0.0, 1.22, -8.4), "dor": 0.12, "cansaco": 0.32, "curvado": true, "gesto": "suspiro"},
	{"expressao": "raiva", "intensidade": 0.76, "duracao": 2.0, "fala": false, "olhar": Vector3(0.0, 1.68, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": "enfase"},
	{"expressao": "sofrimento", "intensidade": 0.94, "duracao": 2.5, "fala": true, "olhar": Vector3(-0.25, 1.48, -8.4), "dor": 0.72, "cansaco": 0.48, "curvado": true, "gesto": "desconforto"},
]

var _corpo: Node3D
var _etapa_rosto: int = -1
var _tempo_etapa: float = 0.0
var _sequencia_encerrada: bool = false


func _ready() -> void:
	_corpo = PersonagemScript.new()
	_corpo.name = "Corpo"
	add_child(_corpo)
	_corpo.montar({
		"identidade": "marley",
		"altura": 1.9,
		"pele": Color(0.70, 0.54, 0.44),
		"camisa": Color(0.018, 0.020, 0.024), # polo preta fosca
		"calca": Color(0.105, 0.205, 0.335), # jeans azul escuro
		"roupa_override": true,
		"bermuda": true,
		"polo": true,
		"botoes": false,
		"cabelo": Color(0.09, 0.06, 0.04),
		"olhos": Color(0.12, 0.32, 0.16),
		"cavanhaque": true,
		"volume": 1.05,
		"estilo_cabelo": "social",
		"idade": 0.12,
		"etnia_afr": 0.35,
		"etnia_asi": 0.1,
		"era": era_visual,
		"lod": lod_visual,
	})
	_corpo.gesticulando = true
	_corpo.gestos_idle = false
	_aplicar_etapa_rosto(posmod(etapa_inicial, SEQUENCIA_ROSTO.size()))


func _process(delta: float) -> void:
	if not is_instance_valid(_corpo):
		return
	if not reproduzir_sequencia or _sequencia_encerrada:
		return
	_tempo_etapa -= delta * velocidade_sequencia
	if _tempo_etapa <= 0.0:
		var proxima := _etapa_rosto + 1
		if proxima >= SEQUENCIA_ROSTO.size():
			if not repetir_sequencia:
				_sequencia_encerrada = true
				reproduzir_sequencia = false
				return
			proxima = 0
		_aplicar_etapa_rosto(proxima)


## Permite que uma cutscene ou ferramenta de revisão selecione uma reação
## sem reiniciar o ator nem reconstruir o esqueleto.
func definir_etapa(indice: int) -> void:
	if SEQUENCIA_ROSTO.is_empty():
		return
	_sequencia_encerrada = false
	reproduzir_sequencia = false
	_aplicar_etapa_rosto(posmod(indice, SEQUENCIA_ROSTO.size()))


func retomar_sequencia() -> void:
	if _etapa_rosto < 0:
		_aplicar_etapa_rosto(0)
	_sequencia_encerrada = false
	reproduzir_sequencia = true


func avancar_etapa() -> void:
	if SEQUENCIA_ROSTO.is_empty():
		return
	_sequencia_encerrada = false
	var proxima := posmod(_etapa_rosto + 1, SEQUENCIA_ROSTO.size())
	_aplicar_etapa_rosto(proxima)


func voltar_etapa() -> void:
	if SEQUENCIA_ROSTO.is_empty():
		return
	_sequencia_encerrada = false
	var anterior := posmod(_etapa_rosto - 1, SEQUENCIA_ROSTO.size())
	_aplicar_etapa_rosto(anterior)


func reiniciar_atuacao() -> void:
	_sequencia_encerrada = false
	_aplicar_etapa_rosto(0)
	reproduzir_sequencia = true


func obter_etapa_atual() -> int:
	return _etapa_rosto


func obter_corpo() -> Node3D:
	return _corpo


func pausar_sequencia() -> void:
	reproduzir_sequencia = false


func _aplicar_etapa_rosto(indice: int) -> void:
	_etapa_rosto = indice
	var etapa: Dictionary = SEQUENCIA_ROSTO[indice]
	_tempo_etapa = float(etapa["duracao"]) + pausa_entre_etapas
	_corpo.definir_expressao(str(etapa["expressao"]), clampf(float(etapa.get("intensidade", 0.85)) * intensidade_atuacao, 0.0, 1.0), transicao_expressao)
	_corpo.falando = bool(etapa["fala"])
	_corpo.dor = float(etapa["dor"])
	_corpo.cansaco = float(etapa["cansaco"])
	_corpo.curvado = bool(etapa["curvado"])
	_corpo.gesticulando = false
	var gesto: String = str(etapa.get("gesto", ""))
	if gesto != "":
		_corpo.gesto_pedido = gesto
	_corpo.olhar_para(etapa["olhar"], float(etapa.get("duracao_olhar", etapa["duracao"])) * 0.9)
