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

const PersonagemScript := preload("res://scripts/personagem.gd")

const SEQUENCIA_ROSTO: Array[Dictionary] = [
	{"expressao": "neutro", "duracao": 2.2, "fala": false, "olhar": Vector3(0.0, 1.62, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": ""},
	{"expressao": "surpresa", "duracao": 1.9, "fala": true, "olhar": Vector3(-0.42, 1.72, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": "reage_escuta"},
	{"expressao": "medo", "duracao": 2.4, "fala": false, "olhar": Vector3(0.48, 1.58, -8.4), "dor": 0.08, "cansaco": 0.08, "curvado": true, "gesto": "olhar"},
	{"expressao": "tristeza", "duracao": 2.8, "fala": true, "olhar": Vector3(0.0, 1.22, -8.4), "dor": 0.12, "cansaco": 0.32, "curvado": true, "gesto": "suspiro"},
	{"expressao": "raiva", "duracao": 2.0, "fala": false, "olhar": Vector3(0.0, 1.68, -8.4), "dor": 0.0, "cansaco": 0.0, "curvado": false, "gesto": "enfase"},
	{"expressao": "sofrimento", "duracao": 2.5, "fala": true, "olhar": Vector3(-0.25, 1.48, -8.4), "dor": 0.72, "cansaco": 0.48, "curvado": true, "gesto": "desconforto"},
]

var _corpo: Node3D
var _etapa_rosto: int = -1
var _tempo_etapa: float = 0.0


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
	_aplicar_etapa_rosto(0)


func _process(delta: float) -> void:
	if not is_instance_valid(_corpo):
		return
	if not reproduzir_sequencia:
		return
	_tempo_etapa -= delta * velocidade_sequencia
	if _tempo_etapa <= 0.0:
		_aplicar_etapa_rosto((_etapa_rosto + 1) % SEQUENCIA_ROSTO.size())


func _aplicar_etapa_rosto(indice: int) -> void:
	_etapa_rosto = indice
	var etapa: Dictionary = SEQUENCIA_ROSTO[indice]
	_tempo_etapa = float(etapa["duracao"])
	_corpo.definir_expressao(str(etapa["expressao"]), 0.92, transicao_expressao)
	_corpo.falando = bool(etapa["fala"])
	_corpo.dor = float(etapa["dor"])
	_corpo.cansaco = float(etapa["cansaco"])
	_corpo.curvado = bool(etapa["curvado"])
	_corpo.gesticulando = false
	var gesto: String = str(etapa.get("gesto", ""))
	if gesto != "":
		_corpo.gesto_pedido = gesto
	_corpo.olhar_para(etapa["olhar"], float(etapa["duracao"]) * 0.9)
