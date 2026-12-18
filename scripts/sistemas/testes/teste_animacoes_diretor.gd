extends SceneTree
## Garante que toda ação animada chamada pelo prólogo existe no personagem.
## Rodar: godot --headless --path . --script res://scripts/sistemas/testes/teste_animacoes_diretor.gd

const Personagem := preload("res://scripts/personagem.gd")
const Prologo := preload("res://scripts/prologo.gd")

var _falhas: int = 0
var _passou: int = 0


func _initialize() -> void:
	call_deferred("_executar")


func _executar() -> void:
	await process_frame
	var corpo := Personagem.new()
	var disponiveis: Array = corpo.animacoes_disponiveis()
	for nome: String in ["servir_mesa", "pegar_prato", "lavar_louca",
			"beijar_cabeca", "pegar_controle"]:
		_checar(disponiveis.has(nome), "animação doméstica disponível: " + nome)
		_checar(corpo.tocar_animacao(nome),
			"API aceita a animação doméstica: " + nome)
	# A interpolação cúbica deve preservar as chaves, manter continuidade
	# e limitar overshoot para não estourar articulações em close-up.
	var curva_inicio: Vector3 = corpo._catmull_rom_limitado(
		Vector3(-0.4, 0, 0), Vector3.ZERO, Vector3(0.5, 0, 0),
		Vector3(0.9, 0, 0), 0.0, 0.075)
	var curva_fim: Vector3 = corpo._catmull_rom_limitado(
		Vector3(-0.4, 0, 0), Vector3.ZERO, Vector3(0.5, 0, 0),
		Vector3(0.9, 0, 0), 1.0, 0.075)
	var curva_meio: Vector3 = corpo._catmull_rom_limitado(
		Vector3(-0.4, 0, 0), Vector3.ZERO, Vector3(0.5, 0, 0),
		Vector3(0.9, 0, 0), 0.5, 0.075)
	_checar(curva_inicio.is_equal_approx(Vector3.ZERO),
		"interpolação cúbica preserva a pose inicial")
	_checar(curva_fim.is_equal_approx(Vector3(0.5, 0, 0)),
		"interpolação cúbica preserva a pose final")
	_checar(curva_meio.x >= -0.075 and curva_meio.x <= 0.575,
		"interpolação cúbica limita overshoot das juntas")
	var curva_antes: Vector3 = corpo._catmull_rom_limitado(
		Vector3(-0.4, 0, 0), Vector3.ZERO, Vector3(0.5, 0, 0),
		Vector3(0.9, 0, 0), 0.49, 0.075)
	var curva_depois: Vector3 = corpo._catmull_rom_limitado(
		Vector3(-0.4, 0, 0), Vector3.ZERO, Vector3(0.5, 0, 0),
		Vector3(0.9, 0, 0), 0.51, 0.075)
	_checar(curva_antes.distance_to(curva_depois) < 0.05,
		"interpolação cúbica não dá salto entre amostras próximas")

	# O olhar roteirizado acompanha o ator em movimento, não uma
	# coordenada congelada quando a fala começou.
	var alvo_olhar := Node3D.new()
	alvo_olhar.position = Vector3(1.0, 1.2, 2.0)
	corpo._olhar_no = alvo_olhar
	corpo._olhar_altura = 1.35
	corpo._atualizar_alvo_olhar_vivo()
	_checar(corpo._olhar_mundo.is_equal_approx(
		Vector3(1.0, 2.55, 2.0)),
		"olhar roteirizado mira a altura dos olhos do interlocutor")
	alvo_olhar.position = Vector3(2.0, 1.5, 4.0)
	corpo._atualizar_alvo_olhar_vivo()
	_checar(corpo._olhar_mundo.is_equal_approx(
		Vector3(2.0, 2.85, 4.0)),
		"olhar acompanha o interlocutor quando ele se move")
	alvo_olhar.free()
	corpo._olhar_no = null

	var pedidos: Dictionary = {}
	for passo: Array in Prologo.passos():
		var acao: String = String(passo[4])
		for comando: String in acao.split(";"):
			if not comando.begins_with("anim:"):
				continue
			var partes: PackedStringArray = comando.split(":")
			if partes.size() != 3:
				_falha("comando de animação malformado: " + comando)
				continue
			pedidos[partes[2]] = true
	for nome: String in pedidos.keys():
		_checar(disponiveis.has(nome),
			"prólogo não solicita animação inexistente: " + nome)
	corpo.free()
	print("TESTE_ANIMACOES_DIRETOR: %d passaram, %d falharam" % [_passou, _falhas])
	quit(0 if _falhas == 0 else 1)


func _checar(condicao: bool, descricao: String) -> void:
	if condicao:
		_passou += 1
		print("  ok   " + descricao)
	else:
		_falha(descricao)


func _falha(descricao: String) -> void:
	_falhas += 1
	printerr("  FALHA " + descricao)
