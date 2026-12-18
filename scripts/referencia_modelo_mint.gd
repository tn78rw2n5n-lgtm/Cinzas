extends Node3D
## Carrega o GLB original do Mint como referência visual isolada.
## Não substitui o ator jogável: o arquivo original é estático e não tem rig.
## Quando a cópia rigada existir, ela deve ficar em outro caminho.

@export_file("*.glb") var caminho_modelo: String = "res://assets/modelos/realistic-human.glb"
@export var escala_uniforme: float = 1.0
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

	if centralizar_no_chao:
		var aabb := _obter_aabb(instancia_modelo)
		if aabb.size != Vector3.ZERO:
			instancia_modelo.position.y -= aabb.position.y


func _obter_aabb(no: Node) -> AABB:
	var resultado := AABB()
	var encontrou := false
	if no is MeshInstance3D:
		resultado = (no as MeshInstance3D).get_aabb()
		encontrou = true
	for filho in no.get_children():
		var filho_aabb := _obter_aabb(filho)
		if filho_aabb.size == Vector3.ZERO:
			continue
		filho_aabb.position += filho.position
		if not encontrou:
			resultado = filho_aabb
			encontrou = true
		else:
			resultado = resultado.merge(filho_aabb)
	return resultado if encontrou else AABB()
