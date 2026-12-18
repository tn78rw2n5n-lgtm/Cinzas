extends SceneTree
## Testa a configuração dos modifiers FABRIK e a API pública de alvos.
## Rodar: godot --headless --path . --script res://scripts/sistemas/testes/teste_ik_personagem.gd

const Personagem := preload("res://scripts/personagem.gd")

var _falhas: int = 0
var _passou: int = 0


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	await process_frame
	var corpo := Personagem.new()
	root.add_child(corpo)
	var raiz_corpo := Node3D.new()
	raiz_corpo.name = "CorpoHumano"
	corpo.add_child(raiz_corpo)
	var esqueleto := Skeleton3D.new()
	esqueleto.name = "EsqueletoTeste"
	raiz_corpo.add_child(esqueleto)
	for nome: String in ["bacia", "tronco", "cabeca",
			"ombro_e", "cotovelo_e", "pulso_e",
			"ombro_d", "cotovelo_d", "pulso_d",
			"quadril_e", "joelho_e", "tornozelo_e",
			"quadril_d", "joelho_d", "tornozelo_d"]:
		esqueleto.add_bone(nome)
	corpo.set("_esqueleto", esqueleto)
	corpo.call("_montar_modificadores_ik")
	_checar(corpo.get("_ik_pes").size() == 2, "dois modifiers de IK para os pés")
	_checar((corpo.get("_ik_maos") as Dictionary).size() == 2,
		"dois modifiers de IK para as mãos")
	for lado: String in ["E", "D"]:
		var pe := esqueleto.get_node_or_null("IKPe" + lado) as SkeletonIK3D
		var mao := esqueleto.get_node_or_null("IKMao" + lado) as SkeletonIK3D
		_checar(pe != null, "solver de pé " + lado + " criado")
		_checar(mao != null, "solver de mão " + lado + " criado")
		if pe != null:
			_checar(pe.root_bone == "quadril_" + lado.to_lower(),
				"cadeia de perna " + lado + " configurada")
			_checar(pe.tip_bone == "tornozelo_" + lado.to_lower(),
				"alvo no tornozelo " + lado)
			_checar(pe.get_node_or_null(pe.target_node) != null,
				"alvo de pé " + lado + " resolvido")
		if mao != null:
			_checar(mao.root_bone == "ombro_" + lado.to_lower(),
				"cadeia de braço " + lado + " configurada")
			_checar(mao.tip_bone == "pulso_" + lado.to_lower(),
				"alvo no pulso " + lado)
			_checar(mao.get_node_or_null(mao.target_node) != null,
				"alvo de mão " + lado + " resolvido")
	corpo.call("definir_alvo_ik_mao", "d",
		Transform3D(Basis.IDENTITY, Vector3(0.4, 1.1, 0.5)), 0.7)
	var maos: Dictionary = corpo.get("_ik_maos")
	var solver_d: SkeletonIK3D = maos["d"]["solver"]
	_checar(is_equal_approx(solver_d.influence, 0.7),
		"peso do alvo de mão respeita o valor solicitado")
	corpo.call("limpar_alvo_ik_mao", "d")
	_checar(is_zero_approx(solver_d.influence),
		"alvo de mão pode ser desligado sem limpar os outros modifiers")
	corpo.call("definir_ik_pes_ativo", true, false)
	_checar(bool(corpo.get("_ik_pes_ativo")), "IK de pés pode ser ativado")
	_checar(not bool(corpo.get("_ik_pes_apoiado")),
		"estado no ar desativa a influência dos pés")
	corpo.call("definir_ik_pes_ativo", false, false)
	corpo.queue_free()
	print("TESTE_IK_PERSONAGEM: %d passaram, %d falharam" % [_passou, _falhas])
	quit(0 if _falhas == 0 else 1)


func _checar(condicao: bool, descricao: String) -> void:
	if condicao:
		_passou += 1
		print("  ok   " + descricao)
	else:
		_falhas += 1
		printerr("  FALHA " + descricao)
