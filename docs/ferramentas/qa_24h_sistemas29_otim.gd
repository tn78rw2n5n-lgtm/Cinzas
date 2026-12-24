extends Node
## QA Onda 29 (otimizacao, cena minima): rotulo da tarefa
## de preaquecimento lido 1x ao executar e liberado. Cena
## separada porque o gate de processo leve (<9ms) nao abre
## com a cena da casa rodando no headless.

const Otimizacao := preload("res://scripts/otimizacao.gd")

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func _ready() -> void:
	var otim: Node = Otimizacao.new()
	add_child(otim)
	otim.set_process(false)
	otim.set("_iniciado", true)
	ok(bool(otim.call("agendar_preaquecimento",
		func() -> void: pass, "qa29")),
		"preaquecimento agenda com rotulo")
	var iv0: int = int(otim.get("intervalos_evitados29"))
	for i_pre: int in 10:
		await get_tree().process_frame
		otim.set("_tempo_preaquecimento", 10.0)
		otim.call("_process", 0.016)
		if int(otim.get("intervalos_evitados29")) > iv0:
			break
	var rotulos: Dictionary = otim.get(
		"_rotulos_preaquecimento")
	ok(int(otim.get("intervalos_evitados29")) > iv0
		and not rotulos.has("qa29")
		and (otim.get("_fila_preaquecimento") as Array).is_empty(),
		"rotulo lido 1x, tarefa executada e liberado")
	print("QA SISTEMAS29 OTIM: %d PASS, %d FAIL" % [_ok, _falha])
	get_tree().quit(0 if _falha == 0 else 1)
