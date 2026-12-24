extends Node
## QA Frente Y — Kaick acompanhamento + cooperativo/suprimentos.
## Steering real contra a física do mundo (carro de cobertura,
## estrutura, parede sintética com vão), separação, velocidade
## casada, catch-up só fora de vista, repetição de interações,
## diálogo opcional em fila e restore em cada etapa pós-Kaick.
## Critério: exit 0 e zero SCRIPT ERROR no log.
##
## HOME ISOLADO RECOMENDADO (Frente AV):
##   HOME=$(mktemp -d) godot --headless --path . \
##       res://docs/ferramentas/qa_kaick.tscn
## Sem isolar, a guarda de qa_preservacao.gd preserva/restaura por
## dentro progresso.json (+.bak/.tmp), configuracoes (+.bak/.tmp)
## e o Config inteiro, inclusive em falha — o cenário apaga/cria
## checkpoint como sempre, mas o estado anterior volta no fim.
## Uso: godot --headless --path . res://docs/ferramentas/qa_kaick.tscn
##      godot --headless --path . res://docs/ferramentas/qa_kaick.tscn -- --cenario=carro
##      godot --headless --path . res://docs/ferramentas/qa_kaick.tscn -- --cenario=restore

const Salvamento := preload("res://scripts/core/salvamento.gd")
const Capitulo1 := preload("res://scripts/capitulo1.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")
const SAVE: String = "user://progresso.json"
const DT: float = 1.0 / 30.0

var _ok: int = 0
var _falha: int = 0
var _guarda: Node = null  # preservação AV (qa_preservacao.gd)
var _penetracoes: int = 0
var _min_dist: float = 99.0
var _kaick_caminho: float = 0.0
var _kaick_passo_max: float = 0.0
var _kaick_vel_max: float = 0.0
var _ultima_pos_kaick: Vector3 = Vector3.ZERO
var _tem_ultima: bool = false
var _pen_nome: String = ""


func _ready() -> void:
	print("QA_Y kaick acompanhamento/cooperativo")
	_guarda = Preservacao.iniciar(get_tree(), "qa_kaick")
	var filtro: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cenario="):
			filtro = a.trim_prefix("--cenario=")
	_teste_decisao()
	if filtro == "carro":
		Salvamento.apagar(SAVE)
		var gp2: Node = await novo_gameplay()
		await _preparar_suprimentos(gp2)
		await _cenario_carro(gp2)
		await liberar(gp2)
		Salvamento.apagar(SAVE)
		_finalizar()
		return
	if filtro == "restore":
		await _cenario_restores()
		Salvamento.apagar(SAVE)
		_finalizar()
		return
	Salvamento.apagar(SAVE)
	var gp: Node = await novo_gameplay()
	await _preparar_suprimentos(gp)
	await _cenario_seguir(gp)
	await _cenario_correr(gp)
	await _cenario_carro(gp)
	await _cenario_parede(gp)
	await _cenario_separacao(gp)
	await _cenario_explorar(gp)
	await _cenario_estreito(gp)
	await _cenario_catchup(gp)
	await _cenario_visivel_sem_teleporte(gp)
	await _cenario_suprimentos(gp)
	await _cenario_cooperativo(gp)
	await liberar(gp)
	await _cenario_restores()
	Salvamento.apagar(SAVE)
	_finalizar()


## Restaura save/config preservados e encerra com exit coerente.
func _finalizar() -> void:
	_guarda.call("encerrar")
	print("QA_Y RESULTADO: %d passaram, %d falharam" % [_ok, _falha])
	get_tree().quit(1 if _falha > 0 else 0)


func ok(cond: bool, nome: String) -> void:
	if cond:
		_ok += 1
		print("  ok  ", nome)
	else:
		_falha += 1
		print("  FALHOU  ", nome)


func info(texto: String) -> void:
	print("  info ", texto)


# ------------------------------------------------------------ utilidades
func novo_gameplay() -> Node:
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	await get_tree().physics_frame
	gp.set_process(false)
	return gp


func liberar(gp: Node) -> void:
	remove_child(gp)
	gp.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func marley(gp: Node) -> CharacterBody3D:
	return gp.get("_marley") as CharacterBody3D


func kaick(gp: Node) -> Node3D:
	return gp.get("_kaick") as Node3D


func etapa_i_cap(id: String) -> int:
	for i: int in Capitulo1.ETAPAS.size():
		if String(Capitulo1.ETAPAS[i]["id"]) == id:
			return i
	return -1


func _preparar_suprimentos(gp: Node) -> void:
	gp.call("_interagir")  # pula o prólogo
	marley(gp).set_physics_process(false)
	var cap: RefCounted = gp.get("_capitulo1")
	cap.call("carregar_estado", {"versao": 1,
		"etapa_i": etapa_i_cap("suprimentos_kaick"),
		"eventos_feitos": [], "objetivo": "", "escolha_vizinha": "ajudar",
		"flags": {}, "inventario": {"comida": 0, "kit_medico": 0,
			"agua": 0, "municao": 0, "documentos": 0},
		"contaminacao": 0.0, "kaick_estado": 3, "sem_volta": false,
		"concluido": false, "dinamicos_usados": {}})
	gp.call("_montar_fsm", 14)  # Etapa.SUPRIMENTOS
	gp.set("_kaick_ativo", true)
	gp.set("_encontro_passo", 3)
	kaick(gp).visible = true
	gp.set("_suprimentos_pegos", 0)
	var sup: Dictionary = gp.get("_suprimentos")
	for id_sup: String in sup.keys():
		sup[id_sup]["pego"] = false
		(sup[id_sup]["no"] as Node3D).visible = true
	await get_tree().physics_frame
	await get_tree().physics_frame


func _reset_metricas(gp: Node) -> void:
	_penetracoes = 0
	_min_dist = 99.0
	_kaick_caminho = 0.0
	_kaick_passo_max = 0.0
	_kaick_vel_max = 0.0
	_ultima_pos_kaick = kaick(gp).global_position
	_tem_ultima = true
	_pen_nome = ""
	(gp.get("_kaick_metricas") as Dictionary)["dist_min_marley"] = 99.0


## Penetração independente: cápsula própria no espaço físico.
func _kaick_penetrando(gp: Node) -> bool:
	var forma := CapsuleShape3D.new()
	forma.radius = 0.26  # contato nao e penetracao
	forma.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY,
		kaick(gp).global_position + Vector3(0, 0.95, 0))
	q.collision_mask = 1
	var ex: Array[RID] = [marley(gp).get_rid()]
	q.exclude = ex
	q.margin = 0.0
	var r: Array = gp.get_world_3d().direct_space_state \
		.intersect_shape(q, 4)
	if not r.is_empty() and _pen_nome == "":
		var nomes: Array = []
		for hit: Dictionary in r:
			var col: Object = hit.get("collider")
			nomes.append(String(col.get("name")) if col != null else "?")
		_pen_nome = str(nomes) + " em " + str(kaick(gp).global_position)
	return not r.is_empty()


func _amostrar(gp: Node) -> void:
	if _kaick_penetrando(gp):
		_penetracoes += 1
	var kp: Vector3 = kaick(gp).global_position
	var mp: Vector3 = marley(gp).global_position
	_min_dist = minf(_min_dist,
		Vector2(kp.x - mp.x, kp.z - mp.z).length())
	if _tem_ultima:
		var passo: float = Vector2(kp.x - _ultima_pos_kaick.x,
			kp.z - _ultima_pos_kaick.z).length()
		_kaick_caminho += passo
		_kaick_passo_max = maxf(_kaick_passo_max, passo)
		_kaick_vel_max = maxf(_kaick_vel_max, passo / DT)
	_ultima_pos_kaick = kp
	_tem_ultima = true


func passo(gp: Node) -> void:
	gp.call("_process", DT)
	_amostrar(gp)


func esperar(gp: Node, segundos: float) -> void:
	marley(gp).velocity = Vector3.ZERO
	for i: int in int(segundos / DT):
		passo(gp)


## Marley anda em linha reta (cinemático) com velocidade real no
## corpo — é ela que o Kaick casa. Retorna o tempo gasto.
func andar_marley(gp: Node, destino: Vector3, velocidade: float,
		max_s: float = 30.0) -> float:
	var t: float = 0.0
	while t < max_s:
		var mp: Vector3 = marley(gp).global_position
		var delta: Vector3 = destino - mp
		delta.y = 0.0
		if delta.length() < 0.05:
			break
		var dir: Vector3 = delta.normalized()
		var avanco: float = minf(velocidade * DT, delta.length())
		marley(gp).global_position = mp + dir * avanco
		marley(gp).velocity = dir * velocidade
		marley(gp).rotation.y = atan2(dir.x, dir.z)
		passo(gp)
		t += DT
	marley(gp).velocity = Vector3.ZERO
	return t


func dist_kaick_marley(gp: Node) -> float:
	var kp: Vector3 = kaick(gp).global_position
	var mp: Vector3 = marley(gp).global_position
	return Vector2(kp.x - mp.x, kp.z - mp.z).length()


func colocar(gp: Node, pos_marley: Vector3, pos_kaick: Vector3) -> void:
	marley(gp).global_position = pos_marley
	marley(gp).velocity = Vector3.ZERO
	kaick(gp).global_position = pos_kaick
	gp.set("_kaick_vel", Vector3.ZERO)
	gp.set("_kaick_preso_t", 0.0)
	gp.set("_kaick_desvio_t", 0.0)
	gp.set("_marley_parado_t", 0.0)
	_reset_metricas(gp)


func drenar(gp: Node, teto: int = 900) -> void:
	var n: int = 0
	while n < teto and (bool(gp.get("_em_cutscene"))
			or not (gp.get("_falas") as Array).is_empty()
			or bool(gp.get("_em_intervalo_fala"))):
		gp.call("_process", 0.5)
		n += 1


func contar_fala(gp: Node, trecho: String) -> int:
	var n: int = 0
	for fala: Array in gp.get("_falas"):
		if String(fala[0]).contains(trecho):
			n += 1
	return n


# ------------------------------------------------------------ decisão
func _teste_decisao() -> void:
	var cap: RefCounted = Capitulo1.new()
	cap.call("carregar_estado", {"versao": 1,
		"etapa_i": etapa_i_cap("suprimentos_kaick"),
		"eventos_feitos": [], "kaick_estado": 3})
	var d: Dictionary = cap.call("decidir_kaick", 0.9, 5.0, true, true)
	ok(String(d["acao"]) == "parar_nao_empurrar",
		"decisão: perto demais manda sobre explorar (não cola)")
	d = cap.call("decidir_kaick", 5.0, 5.0, true, true)
	ok(String(d["acao"]) == "seguir",
		"decisão: Marley parado longe -> aproxima antes de esperar")
	d = cap.call("decidir_kaick", 2.4, 5.0, true, true)
	ok(String(d["acao"]) == "explorar_perto",
		"decisão: parado perto em suprimentos -> explorar")
	d = cap.call("decidir_kaick", 6.5, 0.0, true, true)
	ok(String(d["acao"]) == "correr_pra_alcancar",
		"decisão: 6,5m -> correr")
	d = cap.call("decidir_kaick", 4.0, 0.0, true, true)
	ok(String(d["acao"]) == "correr_pra_alcancar",
		"decisão: histerese mantém correr a 4m")
	d = cap.call("decidir_kaick", 3.0, 0.0, true, true)
	ok(String(d["acao"]) == "seguir",
		"decisão: histerese desarma a 3m")
	d = cap.call("decidir_kaick", 19.0, 0.0, true, true)
	ok(String(d["acao"]) == "correr_pra_alcancar",
		"decisão: 19m VISÍVEL -> corre, sem teleporte")
	d = cap.call("decidir_kaick", 19.0, 0.0, true, false)
	ok(String(d["acao"]) == "reposicionar_discreto",
		"decisão: 19m fora de vista -> catch-up discreto")
	d = cap.call("decidir_kaick", 11.0, 0.0, true, false, 3.0)
	ok(String(d["acao"]) == "reposicionar_discreto",
		"decisão: preso 3s a 11m fora de vista -> catch-up")
	d = cap.call("decidir_kaick", 11.0, 0.0, true, true, 3.0)
	ok(String(d["acao"]) == "correr_pra_alcancar",
		"decisão: preso VISÍVEL -> continua tentando, sem teleporte")


# ------------------------------------------------------------ steering
func _cenario_seguir(gp: Node) -> void:
	colocar(gp, Vector3(20, 0, 6), Vector3(18.0, 0, 6.8))
	var t: float = andar_marley(gp, Vector3(28, 0, 6), 1.45)
	esperar(gp, 2.5)
	info("seguir: t=%.1fs dist_final=%.2f min=%.2f caminho_kaick=%.1f pen=%d %s"
		% [t, dist_kaick_marley(gp), _min_dist, _kaick_caminho,
			_penetracoes, _pen_nome])
	ok(dist_kaick_marley(gp) < 3.2, "seguir andando: Kaick acompanha")
	ok(_min_dist >= 0.95, "seguir andando: separação mínima respeitada")
	ok(_penetracoes_zero(), "seguir andando: sem penetração")


func _penetracoes_zero() -> bool:
	return _penetracoes == 0


func _cenario_correr(gp: Node) -> void:
	# Kaick ao sul da linha do Marley: (52, 40,8) caía dentro do
	# AterroPracaNorte (face z=40,4, Frente AR) e o espelho
	# (52, 39,2) dentro de um prop CC0 (x52-53, z39-40, medido por
	# sonda de cápsula). (52, 38,6) é livre: mesmo x, afastamento
	# (-2, -1,4), o teste volta a medir acompanhamento.
	colocar(gp, Vector3(54, 0, 40), Vector3(52.0, 0, 38.6))
	var t: float = andar_marley(gp, Vector3(68, 0, 40), 3.15)
	var dist_fim_corrida: float = dist_kaick_marley(gp)
	esperar(gp, 3.0)
	info("correr: t=%.1fs dist_fim=%.2f dist_final=%.2f vel_max_kaick=%.2f pen=%d %s"
		% [t, dist_fim_corrida, dist_kaick_marley(gp), _kaick_vel_max,
			_penetracoes, _pen_nome])
	ok(dist_fim_corrida < 6.5, "correr: Kaick não fica pra trás")
	ok(dist_kaick_marley(gp) < 3.2, "correr: alcança e assenta no slot")
	ok(_kaick_vel_max <= 3.85, "correr: velocidade do Kaick com teto")
	ok(_penetracoes_zero(), "correr: sem penetração")


func _cenario_carro(gp: Node) -> void:
	# Marley atravessa reto por um carro (caixa fiel 4,2x1,85
	# atravessada na rua); o Kaick tem que CONTORNAR.
	var carro := StaticBody3D.new()
	carro.name = "CarroTeste"
	var forma_c := CollisionShape3D.new()
	var caixa_c := BoxShape3D.new()
	caixa_c.size = Vector3(4.2, 1.1, 1.85)
	forma_c.shape = caixa_c
	forma_c.position = Vector3(0, 0.62, 0)
	carro.add_child(forma_c)
	carro.position = Vector3(24, 0, 6)
	carro.rotation_degrees = Vector3(0, 96, 0)
	add_child(carro)
	await get_tree().physics_frame
	colocar(gp, Vector3(20, 0, 6), Vector3(18.2, 0, 6))
	var desvio_z_max: float = 0.0
	var t: float = 0.0
	while marley(gp).global_position.x < 27.9 and t < 20.0:
		andar_marley(gp, Vector3(28, 0, 6), 1.45, DT * 1.5)
		desvio_z_max = maxf(desvio_z_max,
			absf(kaick(gp).global_position.z - 6.0))
		t += DT
	for i: int in int(12.0 / DT):
		passo(gp)
		desvio_z_max = maxf(desvio_z_max,
			absf(kaick(gp).global_position.z - 6.0))
	desvio_z_max = maxf(desvio_z_max,
		absf(kaick(gp).global_position.z - 6.0))
	info("carro: dist_final=%.2f desvio_z=%.2f caminho=%.1f pen=%d desvios=%d preso_max=%.2f %s"
		% [dist_kaick_marley(gp), desvio_z_max, _kaick_caminho,
			_penetracoes, int((gp.get("_kaick_metricas")
				as Dictionary)["desvios"]),
			float((gp.get("_kaick_metricas") as Dictionary)["preso_max_s"]), _pen_nome])
	ok(_penetracoes_zero(), "carro: Kaick não atravessa o carro")
	ok(desvio_z_max > 0.8, "carro: Kaick contorna (desvio lateral)")
	ok(dist_kaick_marley(gp) < 3.5, "carro: reencontra o Marley")
	remove_child(carro)
	carro.queue_free()
	await get_tree().physics_frame


func _cenario_parede(gp: Node) -> void:
	# Parede sintética com vão ao sul: steering tem que achar a saída.
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.6, 2.4, 6.5)
	forma.shape = caixa
	parede.add_child(forma)
	parede.position = Vector3(24, 1.2, 6)
	add_child(parede)
	await get_tree().physics_frame
	colocar(gp, Vector3(20, 0, 6), Vector3(18.5, 0, 6))
	andar_marley(gp, Vector3(20, 0, 1), 1.45)
	andar_marley(gp, Vector3(28, 0, 1), 1.45)
	andar_marley(gp, Vector3(28, 0, 6), 1.45)
	esperar(gp, 10.0)
	info("parede: dist_final=%.2f caminho=%.1f pen=%d preso_max=%.2f %s"
		% [dist_kaick_marley(gp), _kaick_caminho, _penetracoes,
			float((gp.get("_kaick_metricas") as Dictionary)["preso_max_s"]), _pen_nome])
	ok(_penetracoes_zero(), "parede com vão: sem atravessar a parede")
	ok(dist_kaick_marley(gp) < 3.5, "parede com vão: Kaick acha a saída")
	remove_child(parede)
	parede.queue_free()
	await get_tree().physics_frame


func _cenario_separacao(gp: Node) -> void:
	colocar(gp, Vector3(20, 0, 6), Vector3(20.9, 0, 6))
	esperar(gp, 2.0)
	info("separação: dist_apos=%.2f min=%.2f" % [dist_kaick_marley(gp),
		_min_dist])
	ok(dist_kaick_marley(gp) >= 1.05,
		"separação: Kaick recua pra distância de conversa")
	# Marley anda pra cima do Kaick: ele sai da frente.
	var alvo: Vector3 = kaick(gp).global_position + Vector3(2.5, 0, 0)
	andar_marley(gp, alvo, 1.45)
	esperar(gp, 1.5)
	info("separação2: min=%.2f dist_final=%.2f pen=%d %s"
		% [_min_dist, dist_kaick_marley(gp), _penetracoes, _pen_nome])
	ok(_min_dist >= 0.75, "separação: Marley não atravessa o Kaick")
	ok(_penetracoes_zero(), "separação: sem penetração")


func _cenario_explorar(gp: Node) -> void:
	colocar(gp, Vector3(58.5, 0, 36.8), Vector3(57.3, 0, 36.8))
	var modos: Dictionary = {}
	for i: int in int(7.0 / DT):
		passo(gp)
		modos[String(gp.get("_kaick_modo"))] = true
	info("explorar: modos=%s caminho=%.1f dist=%.2f pen=%d %s"
		% [str(modos.keys()), _kaick_caminho, dist_kaick_marley(gp),
			_penetracoes, _pen_nome])
	ok(modos.has("explorando") or modos.has("esperando"),
		"explorar: Marley parado -> Kaick explora/espera")
	ok(_kaick_caminho > 0.35, "explorar: Kaick se move examinando")
	andar_marley(gp, Vector3(54, 0, 36.8), 1.45)
	esperar(gp, 2.5)
	ok(dist_kaick_marley(gp) < 3.5,
		"explorar: Marley anda -> Kaick retoma o acompanhamento")
	ok(_penetracoes_zero(), "explorar: sem penetração")


func _cenario_estreito(gp: Node) -> void:
	colocar(gp, Vector3(67.0, 0, 33), Vector3(64.0, 0, 33))
	var viu_espera: bool = false
	for i: int in int(3.0 / DT):
		passo(gp)
		if String(gp.get("_kaick_modo")) == "esperando_estreito":
			viu_espera = true
	info("estreito: kaick_x=%.2f dist=%.2f" % [
		kaick(gp).global_position.x, dist_kaick_marley(gp)])
	ok(viu_espera, "estreito: Kaick espera na boca da fenda")
	ok(kaick(gp).global_position.x < 66.2,
		"estreito: não entra junto nem empurra")
	andar_marley(gp, Vector3(63, 0, 33), 1.45)
	esperar(gp, 2.5)
	ok(dist_kaick_marley(gp) < 3.5, "estreito: retoma depois da fenda")


func _cenario_catchup(gp: Node) -> void:
	colocar(gp, Vector3(63, 0, 36.8), Vector3(43, 0, 36.8))
	marley(gp).rotation.y = PI * 0.5  # olhando pra leste
	(gp.get("_rig") as Node).call("definir_yaw", PI * 0.5 + PI)
	for i: int in 8:
		await get_tree().process_frame
	var visivel: bool = bool(gp.call("_kaick_visivel_camera"))
	var repos_antes: int = int((gp.get("_kaick_metricas")
		as Dictionary)["reposicionamentos"])
	esperar(gp, 1.0)
	var repos_depois: int = int((gp.get("_kaick_metricas")
		as Dictionary)["reposicionamentos"])
	info("catchup: visivel_antes=%s repos %d->%d dist=%.2f pen=%d %s"
		% [str(visivel), repos_antes, repos_depois,
			dist_kaick_marley(gp), _penetracoes, _pen_nome])
	ok(not visivel, "catch-up: Kaick longe atrás da câmera = fora de vista")
	ok(repos_depois > repos_antes,
		"catch-up: reposiciona discreto fora de vista")
	ok(dist_kaick_marley(gp) < 7.0,
		"catch-up: destino atrás da câmera, perto do Marley")
	esperar(gp, 5.0)
	ok(dist_kaick_marley(gp) < 3.5,
		"catch-up: entra andando e assenta no slot")
	ok(_penetracoes_zero(), "catch-up: destino livre (sem penetração)")


func _cenario_visivel_sem_teleporte(gp: Node) -> void:
	colocar(gp, Vector3(52, 0, 47), Vector3(70, 0, 47))
	marley(gp).rotation.y = PI * 0.5
	(gp.get("_rig") as Node).call("definir_yaw", PI * 0.5 + PI)
	for i: int in 8:
		await get_tree().process_frame
	var visivel: bool = bool(gp.call("_kaick_visivel_camera"))
	var repos_antes: int = int((gp.get("_kaick_metricas")
		as Dictionary)["reposicionamentos"])
	esperar(gp, 2.0)
	var repos_depois: int = int((gp.get("_kaick_metricas")
		as Dictionary)["reposicionamentos"])
	info("visível longe: visivel=%s repos %d->%d passo_max=%.3f dist=%.2f"
		% [str(visivel), repos_antes, repos_depois, _kaick_passo_max,
			dist_kaick_marley(gp)])
	ok(visivel, "visível longe: Kaick no frustum com linha de visão")
	ok(repos_depois == repos_antes,
		"visível longe: nenhum teleporte")
	ok(_kaick_passo_max < 0.16,
		"visível longe: movimento contínuo (passo máximo pequeno)")
	ok(dist_kaick_marley(gp) < 16.0, "visível longe: vem correndo")


# ------------------------------------------------- suprimentos/diálogo
func _cenario_suprimentos(gp: Node) -> void:
	await _preparar_suprimentos(gp)
	colocar(gp, Vector3(60.5, 0, 38.3), Vector3(59.0, 0, 37.0))
	var jog: RefCounted = gp.get("_jog")
	var inv: RefCounted = jog.get("inventario")
	var comida_antes: int = int(inv.call("quantidade", "comida"))
	for i: int in 3:
		gp.call("_pegar_suprimento", "comida")
	ok(int(gp.get("_suprimentos_pegos")) == 1,
		"suprimentos: repetir comida não duplica contagem")
	ok(int(inv.call("quantidade", "comida")) == comida_antes + 1,
		"suprimentos: repetir comida não duplica item")
	ok(contar_fala(gp, "Divide aí") == 1,
		"suprimentos: diálogo dinâmico uma vez só")
	drenar(gp)
	for i: int in 2:
		gp.call("_pegar_suprimento", "foto")
	ok(int(gp.get("_suprimentos_pegos")) == 1,
		"suprimentos: foto opcional não conta como suprimento")
	ok(contar_fala(gp, "Olha isso aqui") == 1,
		"suprimentos: foto repetida não repete diálogo")
	drenar(gp)
	# Dinâmico com fala principal na tela: espera, não atropela,
	# não se perde; entra depois do intervalo entre falas.
	await _preparar_suprimentos(gp)
	colocar(gp, Vector3(60.5, 0, 38.3), Vector3(59.0, 0, 37.0))
	gp.call("_dizer", [["[fala principal de teste]", 3.0]])
	gp.call("_process", 0.1)  # principal entra na tela
	gp.call("_pegar_suprimento", "comida")
	ok(contar_fala(gp, "Divide aí") == 0,
		"dinâmico: não atropela fala principal")
	ok((gp.get("_dinamico_pendente") as Array).has("comida_encontrada"),
		"dinâmico: fica pendente em vez de se perder")
	drenar(gp, 200)
	# Pendente drena no loop da rota com a fila livre.
	for i: int in 30:
		gp.call("_process", 0.1)
	drenar(gp, 200)
	var cap: RefCounted = gp.get("_capitulo1")
	ok(bool(cap.call("dialogo_dinamico_usado", "comida_encontrada")),
		"dinâmico: tocou depois da principal + intervalo")
	ok(contar_fala(gp, "Divide aí") == 0,
		"dinâmico: fila limpa no fim (tocou uma vez)")


# ------------------------------------------------- cooperativo
func _cenario_cooperativo(gp: Node) -> void:
	await _preparar_suprimentos(gp)
	gp.set("_suprimentos_pegos", 3)
	# Kaick longe: a estrutura só abre quando ele chega (ou teto).
	colocar(gp, Vector3(66.8, 0, 33), Vector3(58, 0, 36.8))
	gp.call("_atualizar_interacao")
	ok(String(gp.get("_interacao_atual")) == "rota_saida",
		"cooperativo: saída oferecida com 3 suprimentos")
	gp.call("_interagir")
	gp.call("_interagir_rota", "rota_saida")  # repetição
	gp.call("_interagir_rota", "rota_saida")
	ok(int(gp.get("_etapa")) == 15, "cooperativo: etapa COOPERATIVO")
	ok(contar_fala(gp, "Tô segurando") == 1,
		"cooperativo: repetir saída não repete diálogo")
	var t_abertura: float = -1.0
	for i: int in int(5.0 / DT):
		passo(gp)
		if bool(gp.get("_estrutura_aberta")) and t_abertura < 0.0:
			t_abertura = float(i) * DT
			break
	info("cooperativo: abertura em %.2fs kaick=%s pen=%d %s" % [t_abertura,
		str(kaick(gp).global_position), _penetracoes, _pen_nome])
	ok(t_abertura >= 0.0 and t_abertura <= 2.6,
		"cooperativo: estrutura abre (chegada ou teto anti-soft-lock)")
	esperar(gp, 2.5)
	var d_sustentar: float = kaick(gp).global_position.distance_to(
		Vector3(65.95, 0, 33))
	ok(d_sustentar < 0.9, "cooperativo: Kaick sustenta no ponto")
	ok(_penetracoes_zero(), "cooperativo: sem penetração até sustentar")
	drenar(gp)
	await get_tree().create_timer(1.8).timeout  # tween real termina
	# Marley atravessa e SAI da zona: Kaick aguarda na boca.
	marley(gp).global_position = Vector3(67.2, 0, 33)
	passo(gp)
	ok(String(gp.get("_coop_estado")) == "aguardando",
		"cooperativo: Marley atravessou -> aguardando ajuda")
	andar_marley(gp, Vector3(67.2, 0, 36.8), 1.45)
	esperar(gp, 2.0)
	ok(kaick(gp).global_position.distance_to(Vector3(66.1, 0, 33)) < 1.3,
		"cooperativo: Marley saiu da zona, Kaick aguarda na boca")
	andar_marley(gp, Vector3(67.2, 0, 33), 1.45)
	gp.call("_atualizar_interacao")
	ok(String(gp.get("_interacao_atual")) == "rota_ajudar_kaick",
		"cooperativo: ajuda oferecida ao voltar")
	gp.call("_interagir")
	gp.call("_interagir_rota", "rota_ajudar_kaick")  # repetição
	ok(int(gp.get("_etapa")) == 16, "cooperativo: etapa DESPEDIDA")
	ok(contar_fala(gp, "Tem que ter") == 1,
		"cooperativo: repetir ajuda não repete despedida")
	_reset_metricas(gp)
	esperar(gp, 9.0)
	info("cooperativo: kaick final=%s dist=%.2f pen=%d %s" % [
		str(kaick(gp).global_position), dist_kaick_marley(gp),
		_penetracoes, _pen_nome])
	ok(kaick(gp).global_position.x > 66.3 and dist_kaick_marley(gp) < 2.6,
		"cooperativo: Kaick atravessa pro lado do Marley")
	ok(dist_kaick_marley(gp) < 3.6,
		"cooperativo: Kaick termina ao lado do Marley")
	ok(_penetracoes_zero(),
		"cooperativo: travessia sem atravessar a estrutura")


# ------------------------------------------------- restore pós-Kaick
func _base_save(gp: Node) -> Dictionary:
	gp.call("_salvar_checkpoint")
	var r: Dictionary = Salvamento.carregar(SAVE, 1)
	return (r["dados"] as Dictionary).duplicate(true)


func _cenario_restores() -> void:
	Salvamento.apagar(SAVE)
	var gp: Node = await novo_gameplay()
	await _preparar_suprimentos(gp)
	colocar(gp, Vector3(63, 0, 36), Vector3(61, 0, 35))
	var base: Dictionary = _base_save(gp)
	await liberar(gp)

	# SUPRIMENTOS save antigo: sem kaick_pos/kaick_coop, contador
	# incoerente, estado ESPERANDO — Kaick ao lado, contagem certa.
	var dados: Dictionary = base.duplicate(true)
	dados.erase("kaick_pos")
	dados.erase("kaick_coop")
	dados["etapa"] = 14
	dados["posicao"] = [63.0, 0.0, 36.0]
	dados["kaick_ativo"] = true
	dados["suprimentos_pegos"] = 99
	dados["suprimentos_ids"] = ["comida", "foto"]
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("suprimentos_kaick")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = []
	(dados["capitulo1"] as Dictionary)["kaick_estado"] = 4
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	_reset_metricas(gp)
	_amostrar(gp)
	info("restore suprimentos: dist=%.2f pegos=%d modo=%s pen=%d %s" % [
		dist_kaick_marley(gp), int(gp.get("_suprimentos_pegos")),
		String(gp.get("_kaick_modo")), _penetracoes, _pen_nome])
	ok(kaick(gp).visible and dist_kaick_marley(gp) < 3.6,
		"restore SUPRIMENTOS: Kaick ao lado do Marley")
	ok(int(gp.get("_suprimentos_pegos")) == 1,
		"restore SUPRIMENTOS: contagem coerente com ids")
	ok(_penetracoes_zero(), "restore SUPRIMENTOS: ponto livre")
	# Contorna o carro diagonal de cobertura (59,9; 36,6, rot 45°)
	# pelo norte, como jogador real: em linha reta (63,36)->(58,36)
	# o Marley atravessava o carro e o Kaick ficava preso no bolsão
	# NE; pelo sul idem (medido 3,33-4,72, Kaick não desce com o
	# Marley). Corredor norte z=39,3: entre o canto do carro
	# (z=38,7) e a face do aterro (z=40,4).
	andar_marley(gp, Vector3(63, 0, 39.3), 1.45)
	andar_marley(gp, Vector3(58, 0, 39.3), 1.45)
	andar_marley(gp, Vector3(58, 0, 36), 1.45)
	esperar(gp, 2.5)
	info("restore suprimentos pos-contorno: dist=%.2f kaick=%s pen=%d %s"
		% [dist_kaick_marley(gp), str(kaick(gp).global_position),
		_penetracoes, _pen_nome])
	ok(dist_kaick_marley(gp) < 3.5,
		"restore SUPRIMENTOS: acompanhamento funciona")
	await liberar(gp)

	# SUPRIMENTOS com kaick_pos dentro do carro: cai pro ponto livre.
	dados = base.duplicate(true)
	dados["etapa"] = 14
	dados["posicao"] = [63.0, 0.0, 36.0]
	dados["kaick_ativo"] = true
	dados["kaick_pos"] = [60.5, 0.0, 34.5]  # dentro do carro
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("suprimentos_kaick")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = []
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	_reset_metricas(gp)
	_amostrar(gp)
	ok(_penetracoes_zero() and dist_kaick_marley(gp) < 3.6,
		"restore kaick_pos inválida: ponto livre ao lado")
	await liberar(gp)

	# COOPERATIVO sustentando (timer morreu no reload).
	dados = base.duplicate(true)
	dados["etapa"] = 15
	dados["posicao"] = [66.8, 0.0, 33.0]
	dados["kaick_ativo"] = true
	dados["estrutura_aberta"] = false
	dados["suprimentos_pegos"] = 3
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("puzzle_cooperativo")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = \
		["marley_moveu_estrutura"]
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	ok(bool(gp.get("_estrutura_aberta")),
		"restore COOPERATIVO: estrutura aberta")
	ok(String(gp.get("_coop_estado")) == "sustentando"
		and kaick(gp).global_position.distance_to(
			Vector3(65.95, 0, 33)) < 0.2,
		"restore COOPERATIVO: Kaick sustentando no ponto")
	marley(gp).global_position = Vector3(68.5, 0, 33)
	passo(gp)
	gp.call("_atualizar_interacao")
	gp.call("_interagir")
	ok(int(gp.get("_etapa")) == 16,
		"restore COOPERATIVO: ajuda completa -> DESPEDIDA")
	await liberar(gp)

	# COOPERATIVO aguardando ajuda.
	dados = base.duplicate(true)
	dados["etapa"] = 15
	dados["posicao"] = [68.5, 0.0, 33.0]
	dados["kaick_ativo"] = true
	dados["estrutura_aberta"] = true
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("puzzle_cooperativo")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = \
		["marley_moveu_estrutura", "kaick_sustentando",
			"marley_atravessou"]
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	info("restore aguardando: etapa=%d coop=%s kaick=%s prox=%s" % [
		int(gp.get("_etapa")), String(gp.get("_coop_estado")),
		str(kaick(gp).global_position),
		String((gp.get("_capitulo1") as RefCounted).call("proximo_evento"))])
	ok(String(gp.get("_coop_estado")) == "aguardando"
		and kaick(gp).global_position.distance_to(
			Vector3(66.1, 0, 33)) < 0.2,
		"restore COOPERATIVO aguardando: Kaick na boca")
	gp.call("_atualizar_interacao")
	ok(String(gp.get("_interacao_atual")) == "rota_ajudar_kaick",
		"restore COOPERATIVO aguardando: ajuda oferecida")
	await liberar(gp)

	# DESPEDIDA antes da câmera subir: tela + confirmar conclui.
	dados = base.duplicate(true)
	dados["etapa"] = 16
	dados["posicao"] = [68.5, 0.0, 33.0]
	dados["kaick_ativo"] = true
	dados["estrutura_aberta"] = true
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("despedida_violino")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = []
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	info("restore despedida: etapa=%d kaick_vis=%s dist=%.2f tela=%s" % [
		int(gp.get("_etapa")), str(kaick(gp).visible),
		dist_kaick_marley(gp),
		str((gp.get("_tela_fim") as Control).visible)])
	ok(kaick(gp).visible and dist_kaick_marley(gp) < 3.6,
		"restore DESPEDIDA: Kaick ao lado")
	ok((gp.get("_tela_fim") as Control).visible,
		"restore DESPEDIDA: tela final visível")
	gp.call("_confirmar_tela_fim")
	var cap: RefCounted = gp.get("_capitulo1")
	ok(int(gp.get("_etapa")) == 10
		and String(cap.call("etapa_id")) == "concluido",
		"restore DESPEDIDA: confirmar conclui o capítulo")
	await liberar(gp)

	# FAROL encontro interrompido: retoma até SUPRIMENTOS.
	dados = base.duplicate(true)
	dados["etapa"] = 13
	dados["posicao"] = [60.5, 0.0, 34.5]
	dados["kaick_ativo"] = true
	(dados["capitulo1"] as Dictionary)["etapa_i"] = \
		etapa_i_cap("encontro_kaick")
	(dados["capitulo1"] as Dictionary)["eventos_feitos"] = []
	Salvamento.salvar(SAVE, dados, 1)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	ok(kaick(gp).visible, "restore FAROL: Kaick revelado")
	drenar(gp, 600)
	for i: int in 120:
		gp.call("_process", 0.5)
	drenar(gp, 900)
	info("restore farol: etapa=%d prox=%s falas=%d timers=%d encontro=%d" % [
		int(gp.get("_etapa")),
		String((gp.get("_capitulo1") as RefCounted).call("proximo_evento")),
		(gp.get("_falas") as Array).size(),
		(gp.get("_rota_timers") as Array).size(),
		int(gp.get("_encontro_passo"))])
	ok(int(gp.get("_etapa")) == 14,
		"restore FAROL: encontro retoma -> SUPRIMENTOS")
	esperar(gp, 4.0)
	ok(dist_kaick_marley(gp) < 3.5,
		"restore FAROL: Kaick chega ao lado do Marley")
	await liberar(gp)
