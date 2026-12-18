extends Node3D
## Carrega o GLB original do Mint como referência visual isolada.
## Não substitui o ator jogável: o arquivo original é estático e não tem rig.
## Quando a cópia rigada existir, ela deve ficar em outro caminho.

@export_file("*.glb") var caminho_modelo: String = "res://assets/modelos/realistic-human.glb"
@export var escala_uniforme: float = 1.0
@export var ajustar_altura_alvo: bool = true
@export_range(0.5, 2.5, 0.01, "suffix:m") var altura_alvo: float = 1.90
@export var centralizar_no_chao: bool = true

var instancia_modelo: Node3D


func _ready() -> void:
	if not ResourceLoader.exists(caminho_modelo):
		push_warning("Modelo Mint ainda não encontrado: " + caminho_modelo)
		return

	var recurso := load(caminho_modelo)
	if not recurso is PackedScene:
		push_error("O arquivo Mint não foi importado como PackedScene: " + caminho_modelo)
		return

	instancia_modelo = (recurso as PackedScene).instantiate() as Node3D
	if instancia_modelo == null:
		push_error("Não foi possível instanciar o GLB do Mint.")
		return

	instancia_modelo.name = "RealisticHuman_Original"
	instancia_modelo.scale = Vector3.ONE * maxf(0.01, escala_uniforme)
	add_child(instancia_modelo)

	# A altura é medida depois de respeitar as transformações internas do GLB.
	# Isso mantém o modelo de referência na escala humana mesmo se o exportador
	# inserir nós-pivô, rotação ou escala em níveis intermediários.
	var aabb := _obter_aabb(instancia_modelo)
	if ajustar_altura_alvo and aabb.size.y > 0.001:
		var fator_altura := altura_alvo / aabb.size.y
		instancia_modelo.scale *= fator_altura
		aabb = _obter_aabb(instancia_modelo)

	if centralizar_no_chao and aabb.size != Vector3.ZERO:
		instancia_modelo.position.y -= aabb.position.y


## Retorna a caixa no espaço local da raiz, acumulando todas as transforms
## (inclusive rotação e escala) dos nós intermediários.
func _obter_aabb(no: Node, transform_pai: Transform3D = Transform3D.IDENTITY) -> AABB:
	var transform_no := transform_pai
	if no is Node3D:
		transform_no = transform_pai * (no as Node3D).transform

	var resultado := AABB()
	var encontrou := false
	if no is VisualInstance3D:
		var caixa_local := (no as VisualInstance3D).get_aabb()
		if caixa_local.size != Vector3.ZERO:
			resultado = caixa_local * transform_no
			encontrou = true

	for filho in no.get_children():
		var caixa_filho := _obter_aabb(filho, transform_no)
		if caixa_filho.size == Vector3.ZERO:
			continue
		if not encontrou:
			resultado = caixa_filho
			encontrou = true
		else:
			resultado = resultado.merge(caixa_filho)

	return resultado if encontrou else AABB()
