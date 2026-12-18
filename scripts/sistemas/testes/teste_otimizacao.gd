extends SceneTree
## QA headless do modo de sombras externas do otimizador.
## Rodar: godot --headless --path . --script res://scripts/sistemas/testes/teste_otimizacao.gd

const Otimizacao := preload("res://scripts/otimizacao.gd")

var _falhas: int = 0


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	await process_frame
	var externo: bool = await _caso(true)
	var padrao: bool = await _caso(false)
	if externo:
		print("  ok   modo externo preserva sombras da cena")
	else:
		_falhas += 1
		printerr("  FALHA modo externo preserva sombras da cena")
	if padrao:
		print("  ok   modo padrão aplica corte de sombras")
	else:
		_falhas += 1
		printerr("  FALHA modo padrão aplica corte de sombras")
	print("TESTE_OTIMIZACAO: %d passaram, %d falharam" % [2 - _falhas, _falhas])
	quit(0 if _falhas == 0 else 1)


func _caso(usar_externo: bool) -> bool:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var camera := Camera3D.new()
	raiz.add_child(camera)
	var malha := Label3D.new()
	malha.text = "QA"
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	raiz.add_child(malha)
	var otim := Otimizacao.new()
	raiz.add_child(otim)
	if usar_externo:
		otim.definir_sombras_externas(true)
		otim.definir_faixas_externas(true)
	otim.definir_alvo(camera)
	await process_frame
	otim.iniciar(raiz)
	otim._aplicar_nivel(1)
	var esperado: GeometryInstance3D.ShadowCastingSetting = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON if usar_externo
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var sombra_ok: bool = malha.cast_shadow == esperado
	var faixa_ok: bool = (malha.visibility_range_end == 0.0) if usar_externo \
		else (malha.visibility_range_end > 0.0)
	var resultado: bool = sombra_ok and faixa_ok
	raiz.queue_free()
	await process_frame
	return resultado
