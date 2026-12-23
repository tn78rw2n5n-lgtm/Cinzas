extends Node
## QA Frente C (24h) — cutscenes/interacoes: abertura Marquise ->
## sair do sofa -> exploracao com transicao de camera, inspecao em
## fases (pegar/girar/devolver) por tipo real da meta, pos-janta
## livre -> cafe -> janela, dialogo cutscene com cine/foco.
## Dirige o gameplay de verdade com passos manuais deterministicos.
## Uso (HOME isolado):
##   HOME=$(mktemp -d) godot --headless --path . \
##     res://docs/ferramentas/qa_24h_cutscenes.tscn
## Exit 0 = tudo passou; zero SCRIPT ERROR esperado no log.

const Salvamento := preload("res://scripts/core/salvamento.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")

var _ok: int = 0
var _falha: int = 0


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHA  ", nome)


func passo(gp: Node, segundos: float = 0.5) -> void:
	gp.call("_process", segundos)


func _ready() -> void:
	Engine.time_scale = 10.0
	var guarda: Node = Preservacao.iniciar(get_tree(),
		"qa_24h_cutscenes")
	Salvamento.apagar("user://progresso.json")
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)
	var rig: Node = gp.get("_rig")
	rig.set_process(false)
	var hud: Node = gp.get("_hud")
	var marley: Node3D = gp.get("_marley")

	# --- Abertura: Marquise chama, Marley sai do sofa, explora ---
	var t: float = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 200.0:
		passo(gp)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")),
		"abertura: exploracao antes do jantar abriu (%.0fs)" % t)
	ok(not bool(gp.get("_pos_janta")), "abertura: ainda nao e pos-janta")
	ok(is_equal_approx(float(hud.get("_letterbox_alvo")), 0.0),
		"abertura: letterbox saindo na exploracao")
	ok(is_equal_approx(float(gp.get("_fade_alvo")), 0.0),
		"abertura: fade clareando")
	marley.set_physics_process(false)
	# Transicao de camera: nasce na pose do plano e assenta exata.
	var peso0: float = float(rig.call("peso_transicao"))
	rig.call("_process", 0.016)
	var cam: Camera3D = null
	for no: Node in rig.find_children("*", "Camera3D", true, false):
		cam = no as Camera3D
	ok(peso0 < 0.1 and cam != null,
		"transicao: comeca na pose da cutscene (peso %.2f)" % peso0)
	for i: int in 14:
		rig.call("_process", 0.1)
	ok(is_equal_approx(float(rig.call("peso_transicao")), 1.0),
		"transicao: assenta na pose aprovada (peso 1)")

	# --- Inspecao por tipo real da meta ---
	var por_tipo: Dictionary = {}
	var nomes: Array = []
	for no: Node in get_tree().get_nodes_in_group(
			"inspecionaveis_casa"):
		var n3 := no as Node3D
		if n3 == null or not n3.is_visible_in_tree():
			continue
		var tipo: String = String(n3.get_meta("tipo_inspecao", ""))
		nomes.append("%s:%s" % [tipo,
			String(n3.get_meta("nome_exibicao", "?"))])
		if not por_tipo.has(tipo):
			por_tipo[tipo] = n3
	print("  info inspecionaveis visiveis=", nomes.size(),
		" tipos=", por_tipo.keys())
	ok(nomes.size() >= 10,
		"meta: >=10 objetos inspecionaveis (%d)" % nomes.size())
	for tipo: String in ["instrumento", "foto", "animal", "relogio",
			"caderno", "caixinha", "mural", "bancada", "xicara"]:
		if not por_tipo.has(tipo):
			ok(false, "meta: tipo presente " + tipo)
			continue
		var obj: Node3D = por_tipo[tipo]
		var transform_original: Transform3D = obj.global_transform
		marley.global_position = obj.global_position \
			+ Vector3(0.0, 0.0, 0.9)
		marley.velocity = Vector3.ZERO
		gp.call("_processar_exploracao", 0.016)
		# Direto no objeto: vizinho mais perto nao rouba o teste
		# de tipo (prompt ja exercitado no fluxo do cafe/jantar).
		gp.call("_iniciar_inspecao", obj)
		ok(String(gp.get("_inspecao_fase")) == "pegar",
			"inspecao %s: fase pegar" % tipo)
		ok(String(gp.get("_inspecao_tipo")) == tipo,
			"inspecao %s: tipo da meta reconhecido" % tipo)
		for i: int in 8:
			passo(gp, 0.1)
			rig.call("_process", 0.1)
		ok(String(gp.get("_inspecao_fase")) == "examinar",
			"inspecao %s: fase examinar" % tipo)
		if bool(obj.get_meta("pode_pegar", false)) \
				and tipo not in ["animal", "janela"]:
			var centro: Vector3 = gp.call(
				"_centro_e_raio", obj)[0]
			var dist_h: float = Vector2(
				centro.x - marley.global_position.x,
				centro.z - marley.global_position.z).length()
			ok(dist_h < 0.6,
				"inspecao %s: peca veio ate a mao (%.2fm)"
					% [tipo, dist_h])
		else:
			ok(obj.global_position.distance_to(
					transform_original.origin) < 0.001,
				"inspecao %s: peca fixa examinada no lugar" % tipo)
		hud.emit_signal("inspecao_girar")
		for i: int in 4:
			passo(gp, 0.1)
			rig.call("_process", 0.1)
		ok(String(gp.get("_inspecao_fase")) == "examinar",
			"inspecao %s: girar nao encerra nem trava" % tipo)
		hud.emit_signal("inspecao_devolver")
		for i: int in 8:
			passo(gp, 0.1)
			rig.call("_process", 0.1)
		ok(String(gp.get("_inspecao_fase")) == "",
			"inspecao %s: devolver encerra" % tipo)
		ok(obj.global_position.distance_to(
				transform_original.origin) < 0.001,
			"inspecao %s: objeto voltou ao lugar exato" % tipo)
		ok(bool(marley.get("controle_ativo")),
			"inspecao %s: controle devolvido" % tipo)
	# Porta nao rouba o botao de examinar.
	if por_tipo.has("porta"):
		var porta: Node3D = por_tipo["porta"]
		marley.global_position = porta.global_position \
			+ Vector3(0.0, 0.0, 0.8)
		var perto: Node = gp.call("_inspecionavel_perto")
		ok(perto == null or String(perto.get_meta(
				"tipo_inspecao", "")) != "porta",
			"inspecao: porta fora do examinar (abre por perto)")

	# --- Sentar pra jantar: saida com fade, roteiro retoma ---
	marley.global_position = Vector3(2.3, 0.0, -12.55)
	gp.call("_processar_exploracao", 0.016)
	gp.call("_interagir_exploracao")
	ok(float(gp.get("_saida_exploracao_t")) > 0.0,
		"jantar: saida com fade (sem corte seco)")
	for i: int in 4:
		passo(gp, 0.25)
	ok(not bool(gp.get("_explorando_casa")),
		"jantar: exploracao encerrada, cutscene retomou")

	# --- Pos-janta livre -> cafe -> escada -> janela ---
	t = 0.0
	while not bool(gp.get("_explorando_casa")) and t < 300.0:
		passo(gp)
		t += 0.5
	ok(bool(gp.get("_explorando_casa")) and bool(gp.get("_pos_janta")),
		"pos-janta: exploracao livre abriu (%.0fs)" % t)
	ok(is_equal_approx(float(gp.get("_fade_alvo")), 0.0),
		"pos-janta: sem fade_meio preso (tela clara)")
	marley.set_physics_process(false)
	var ponto_cafe: Vector3 = gp.call("_ponto_cafe")
	marley.global_position = ponto_cafe + Vector3(0, 0, 0.6)
	gp.call("_processar_exploracao", 0.016)
	gp.call("_interagir_exploracao")
	ok(bool(gp.get("_com_cafe")), "cafe: xicara pega na cozinha")
	var janela: Node3D = (gp.get("_mundo") as Node).find_child(
		"JanelaAmplaSegundoAndar", true, false) as Node3D
	ok(janela != null, "cafe: janela do 2o andar achada por nome")
	if janela != null:
		marley.global_position = janela.global_position \
			+ Vector3(0.0, -1.6, -1.2)
		gp.call("_processar_exploracao", 0.016)
		gp.call("_interagir_exploracao")
		ok(String(gp.get("_cafe_fase")) == "apoiar",
			"cafe: cutscene comeca na janela (apoiar)")
		ok(is_equal_approx(float(hud.get("_letterbox_alvo")), 1.0),
			"cafe: letterbox da contemplacao")
		for i: int in 30:
			passo(gp, 0.1)
			rig.call("_process", 0.1)
		ok(String(gp.get("_cafe_fase")) == "beber",
			"cafe: apoiar -> beber em sequencia")
		var estado: Dictionary = rig.call("estado_camera")
		ok(float(estado.get("janela_peso", 0.0)) > 0.5,
			"cafe: camera de janela ativa (peso %.2f)"
				% float(estado.get("janela_peso", 0.0)))
		gp.call("_interagir_exploracao")  # Pular
		for i: int in 6:
			passo(gp, 0.25)
		ok(not bool(gp.get("_explorando_casa")),
			"cafe: pular sai com fade e roteiro retoma")

	# --- Dialogo cutscene: cine/foco/expressao, fim limpa ---
	ok(String(gp.call("_expressao_da_fala",
			"MARLEY: Pai?! Pai, sou eu!")) == "expr_surpresa",
		"dialogo: expressao lida da fala (surpresa)")
	ok(String(gp.call("_expressao_da_fala",
			"MARLEY: (tossindo) ...Mae?")) == "expr_sofrimento",
		"dialogo: expressao lida da rubrica (sofrimento)")
	gp.call("_dizer", [["MARLEY: Pai?! ...Pai!", 1.0]], true)
	ok(bool(gp.get("_dialogo_cine"))
			and is_equal_approx(
				float(hud.get("_letterbox_alvo")), 1.0),
		"dialogo: cutscene liga letterbox/cine")
	var teto: int = 0
	while bool(gp.get("_em_cutscene")) and teto < 60:
		passo(gp, 0.25)
		rig.call("_process", 0.1)
		teto += 1
	ok(not bool(gp.get("_em_cutscene"))
			and not bool(gp.get("_dialogo_cine")),
		"dialogo: fim limpa cine e devolve controle")
	ok(bool(marley.get("controle_ativo")),
		"dialogo: controle ativo no fim")

	# --- Rig: foco de inspecao desliza, FOV estreita ---
	for i: int in 4:
		rig.call("_process", 0.1)
	var fov_antes: float = float(
		rig.call("estado_camera").get("fov", 46.0))
	rig.call("definir_inspecao", true, Vector3(0, 1.3, 0))
	for i: int in 12:
		rig.call("_process", 0.1)
	var estado2: Dictionary = rig.call("estado_camera")
	ok(float(estado2.get("inspecao_peso", 0.0)) > 0.9,
		"rig: peso de inspecao assenta")
	ok(float(estado2.get("fov", 46.0)) < fov_antes - 2.0,
		"rig: FOV estreita no close (%.1f -> %.1f)"
			% [fov_antes, float(estado2.get("fov", 46.0))])
	rig.call("atualizar_foco_inspecao", Vector3(0.4, 1.3, 0))
	rig.call("_process", 0.05)
	var foco_meio: Vector3 = rig.call("estado_camera")["insp_foco"]
	ok(foco_meio.x > 0.01 and foco_meio.x < 0.39,
		"rig: foco desliza atras da peca (x=%.2f)" % foco_meio.x)
	rig.call("definir_inspecao", false)
	for i: int in 12:
		rig.call("_process", 0.1)
	ok(absf(float(rig.call("estado_camera").get("fov", 0.0))
			- fov_antes) < 0.6,
		"rig: FOV aprovado volta ao sair")

	print("QA_24H_CUTSCENES RESULTADO: %d passaram, %d falharam"
		% [_ok, _falha])
	guarda.call("restaurar_estado")
	get_tree().quit(0 if _falha == 0 and _ok > 0 else 1)
