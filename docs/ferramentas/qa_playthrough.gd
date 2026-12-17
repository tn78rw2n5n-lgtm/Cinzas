extends Node
## QA Frente Q — playthrough headless completo (Operação Marley).
## Fora do runtime do jogo (como medicao.gd): instancia menu/gameplay
## de verdade, dirige por teleporte + interação real (_atualizar_
## interacao/_interagir) e passos manuais de _process, e confere
## etapas/objetivos/save/controle. Critério: exit 0 e zero
## SCRIPT ERROR no log.
##
## HOME ISOLADO RECOMENDADO (Frente AV): user:// nasce vazio e o
## save/opções reais nem entram na história — uma rodada por HOME.
## Reuse o MESMO HOME entre rodadas (cache de textura/áudio do menu
## quente; HOME frio paga a geração dos caches) e apague no fim:
##   HOME=$(mktemp -d) godot --headless --path . \
##       res://docs/ferramentas/qa_playthrough.tscn -- --cenario=bateria
## Sem isolar, a guarda de qa_preservacao.gd preserva/restaura por
## dentro os bytes crus de progresso.json (+.bak/.tmp),
## configuracoes.json/cfg (+.bak/.tmp), qa_config.json, marcador e
## o Config inteiro em memória — em TODOS os cenários (antigos da
## Frente Q e novos da Frente AJ), inclusive em falha/SCRIPT ERROR,
## reload (morte/reinicio) e troca de cena (continuar/novo); kill
## no meio é recuperado pelo sidecar na rodada seguinte. Duas
## rodadas no mesmo user:// ao mesmo tempo continuam se atropelando.
##
## Uso (da raiz do projeto; prefixe HOME=$(mktemp -d) pra isolar):
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=bateria
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=bateria --completa=1
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=menu
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=audio
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=ajudar --prologo=inteiro
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=recusar --prologo=pular
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=restore
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=morte
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=reinicio
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=continuar
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=novo
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=dificuldade
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=ia
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=atmosfera
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=animacao
##   godot --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=kaick
##
## bateria (Frente AV): sequência curta determinística num processo
## só — menu, dificuldade, ia, atmosfera, animacao, kaick, audio —
## com PASS/FAIL por cenário, resumo no fim e exit coerente; entre
## cenários o estado preservado é restaurado (cada um parte do
## mesmo ponto de uma rodada avulsa). O playthrough inteiro e o
## restore são pesados e ficam fora da curta: --completa=1 soma os
## dois (respeita --escolha/--prologo). morte/reinicio/continuar/
## novo recarregam/trocam a cena e seguem comandos separados.
## continuar/novo se encerram sozinhos (a guarda confere a cena
## Gameplay e o save, restaura e sai com o exit do resultado);
## --quit-after continua aceito como segurança.
##
## Cenários da Frente AJ (dificuldade/ia/atmosfera/animacao/kaick):
## determinísticos, medem valores (não só presença de API).
## morte/reinicio usam marcador em user:// porque reload_current_scene
## recarrega ESTA cena (no jogo recarrega o gameplay; aqui a fase 2
## instancia o gameplay e confere o que o reload restauraria).

const Salvamento := preload("res://scripts/core/salvamento.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Prologo := preload("res://scripts/prologo.gd")
const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const Visual := preload("res://scripts/visual.gd")
const PersonagemScript := preload("res://scripts/personagem.gd")
const Capitulo1Script := preload("res://scripts/capitulo1.gd")
const Preservacao := preload("res://docs/ferramentas/qa_preservacao.gd")

const SAVE: String = "user://progresso.json"
const MARCADOR: String = "user://qa_frente_q_marcador.txt"
# Espelho do enum Etapa de gameplay.gd (valores gravados no save).
const E := {"PROLOGO": 0, "ESCOMBROS": 1, "PERTENCES": 2, "RADIO": 3,
	"RECOMPOR": 4, "PORTA": 5, "ATRAVESSAR": 6, "VOZ": 7,
	"RESGATE": 8, "MERCADO": 9, "FIM": 10, "ESCOLHA": 11, "ROTA": 12,
	"FAROL": 13, "SUPRIMENTOS": 14, "COOPERATIVO": 15, "DESPEDIDA": 16}

var _ok: int = 0
var _falha: int = 0
var _args: Dictionary = {}
# Frente AV: guarda de preservação (qa_preservacao.gd), filha da
# raiz — sobrevive a reload/troca de cena e restaura no fim.
var _guarda: Node = null


func _ready() -> void:
	Engine.time_scale = 10.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
			_args[p[0]] = p[1]
	var cenario: String = String(_args.get("cenario", "playthrough"))
	print("QA_Q cenario=", cenario, " args=", _args)
	# Preserva ANTES de qualquer cenário tocar em user:// (todos,
	# não só os da Frente AJ). Na fase 2 de morte/reinicio devolve
	# a guarda existente, com o snapshot original.
	_guarda = Preservacao.iniciar(get_tree(), "qa_playthrough:" + cenario)
	match cenario:
		"bateria":
			await _cenario_bateria()
		"dificuldade":
			await _cenario_dificuldade()
		"ia":
			await _cenario_ia()
		"atmosfera":
			await _cenario_atmosfera()
		"animacao":
			await _cenario_animacao()
		"kaick":
			await _cenario_kaick()
		"menu":
			await _cenario_menu()
		"audio":
			_cenario_audio()
		"continuar", "novo":
			await _cenario_troca_cena(cenario)
		"restore":
			await _cenario_restore()
		"morte":
			await _cenario_morte()
		"reinicio":
			await _cenario_reinicio()
		_:
			await _cenario_playthrough()
	if cenario in ["continuar", "novo"] \
			and bool(_guarda.call("troca_armada")):
		# A cena vai trocar e este harness é liberado no caminho:
		# quem confere a troca, restaura e encerra é a guarda.
		return
	if not is_inside_tree():
		return  # reload (morte/reinício) trocou a cena; fase 2 assume
	_guarda.call("encerrar")
	print("QA_Q RESULTADO: %d passaram, %d falharam" % [_ok, _falha])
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
func v(no: Object, prop: String) -> Variant:
	return no.get(prop)


func etapa(gp: Node) -> int:
	return int(gp.get("_etapa"))


func controle(gp: Node) -> bool:
	return bool((gp.get("_marley") as Node).get("controle_ativo"))


func marley(gp: Node) -> Node3D:
	return gp.get("_marley") as Node3D


func passo(gp: Node, segundos: float = 0.5) -> void:
	gp.call("_process", segundos)


func passos(gp: Node, n: int, segundos: float = 0.5) -> void:
	for i: int in n:
		passo(gp, segundos)


func teleportar(gp: Node, pos: Vector3) -> void:
	var m: Node3D = marley(gp)
	m.global_position = Vector3(pos.x, 0.1, pos.z)
	(m as CharacterBody3D).velocity = Vector3.ZERO


## Drena fila de falas/cutscene com passos manuais (teto = anti-trava).
func drenar(gp: Node, teto: int = 400) -> int:
	var n: int = 0
	while n < teto and (bool(gp.get("_em_cutscene"))
			or not (gp.get("_falas") as Array).is_empty()
			or bool(gp.get("_em_intervalo_fala"))):
		passo(gp)
		n += 1
	return n


func interagir_em(gp: Node, pos: Vector3) -> String:
	teleportar(gp, pos)
	gp.call("_atualizar_interacao")
	var id: String = String(gp.get("_interacao_atual"))
	gp.call("_interagir")
	return id


func novo_gameplay() -> Node:
	var cena: PackedScene = load("res://scenes/gameplay.tscn")
	var gp: Node = cena.instantiate()
	add_child(gp)
	await get_tree().process_frame
	gp.set_process(false)  # passos manuais determinísticos
	return gp


func liberar(gp: Node) -> void:
	remove_child(gp)
	gp.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func apagar_save() -> void:
	Salvamento.apagar(SAVE)


func ler_save() -> Dictionary:
	var r: Dictionary = Salvamento.carregar(SAVE, 1)
	return r.get("dados", {}) if bool(r.get("ok", false)) else {}


func gravar_marcador(texto: String) -> void:
	var f: FileAccess = FileAccess.open(MARCADOR, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


func ler_marcador() -> String:
	if not FileAccess.file_exists(MARCADOR):
		return ""
	var f: FileAccess = FileAccess.open(MARCADOR, FileAccess.READ)
	var t: String = f.get_as_text()
	f.close()
	return t


# ---------------------------------------------------------------- bateria
## Frente AV: sequência curta determinística num processo só, pra
## integração final rodar um comando e ler PASS/FAIL por cenário.
## Entre cenários restaura o estado preservado (arquivos+Config),
## então cada um parte do mesmo ponto de uma rodada avulsa — sem
## isso a dificuldade que o cenário dificuldade deixa (Difícil) ou
## a qualidade do atmosfera vazariam pros seguintes. Playthrough
## inteiro + restore são pesados: só com --completa=1. morte/
## reinicio/continuar/novo recarregam/trocam a cena do harness e
## não cabem num processo só: comandos separados (ver cabeçalho).
func _cenario_bateria() -> void:
	var lista: Array[String] = ["menu", "dificuldade", "ia",
		"atmosfera", "animacao", "kaick", "audio"]
	var completa: bool = String(_args.get("completa", "0")) == "1"
	if completa:
		lista.append("playthrough")
		lista.append("restore")
	print("QA_Q BATERIA inicio: ", ", ".join(lista),
		" (completa=", completa, ")")
	var resumo: Array[String] = []
	var cenarios_ok: int = 0
	for nome: String in lista:
		Engine.time_scale = 10.0
		get_tree().paused = false
		var ok_antes: int = _ok
		var falha_antes: int = _falha
		print("QA_Q BATERIA --- ", nome, " ---")
		match nome:
			"menu":
				await _cenario_menu()
			"dificuldade":
				await _cenario_dificuldade()
			"ia":
				await _cenario_ia()
			"atmosfera":
				await _cenario_atmosfera()
			"animacao":
				await _cenario_animacao()
			"kaick":
				await _cenario_kaick()
			"audio":
				_cenario_audio()
			"playthrough":
				await _cenario_playthrough()
			"restore":
				await _cenario_restore()
		Engine.time_scale = 10.0
		get_tree().paused = false
		_guarda.call("restaurar_estado")
		var passou: int = _ok - ok_antes
		var falhou: int = _falha - falha_antes
		# Cenário que aborta (SCRIPT ERROR) antes de qualquer ok()
		# não pode passar em silêncio: zero checks = FAIL, e a
		# falha entra no contador pra o exit sair coerente.
		var cenario_passou: bool = falhou == 0 and passou > 0
		if not cenario_passou and falhou == 0:
			_falha += 1
			falhou = 1
		if cenario_passou:
			cenarios_ok += 1
		var linha: String = "%s: %s (%d/%d)" % [nome,
			"PASS" if cenario_passou else "FAIL",
			passou, passou + falhou]
		resumo.append(linha)
		print("QA_Q BATERIA ", linha)
	print("QA_Q BATERIA RESUMO:")
	for linha: String in resumo:
		print("  ", linha)
	print("QA_Q BATERIA RESULTADO: ",
		"PASS" if cenarios_ok == lista.size() else "FAIL",
		" (", cenarios_ok, "/", lista.size(), " cenários)")

# ------------------------------------------------------------------ menu
func _cenario_menu() -> void:
	apagar_save()
	var cena: PackedScene = load("res://scenes/main.tscn")
	var menu: Node = cena.instantiate()
	add_child(menu)
	await get_tree().process_frame
	ok(not bool(menu.call("tem_progresso")), "menu sem save: sem progresso")
	ok(menu.get("_botao_continuar") == null,
		"menu sem save: sem botão Continuar")
	ok(menu.get("_botao_novo") != null and menu.get("_botao_opcoes") != null,
		"menu sem save: Novo jogo + Opções")
	# Qualidades 0..3 no menu (aplicar + nível/escala coerentes).
	var escalas: Array = [0.65, 0.85, 1.0]
	for q: int in 4:
		Config.qualidade = q
		Config.aplicar_qualidade()
		var nivel: int = Config.nivel_atual()
		ok(nivel >= 0 and nivel <= 2,
			"qualidade %d: nível efetivo %d" % [q, nivel])
		if q < 3:
			ok(absf(Config.escala_atual() - float(escalas[q])) < 0.001
				and absf(get_tree().root.scaling_3d_scale
					- float(escalas[q])) < 0.001,
				"qualidade %d: escala aplicada" % q)
	# Persistência das opções (arquivo temporário, não o do jogador).
	var caminho_real: String = Config.caminho_arquivo
	Config.caminho_arquivo = "user://qa_config.json"
	Config.qualidade = 2
	Config.volume = 0.5
	Config.salvar()
	Config.qualidade = 0
	Config.volume = 0.9
	Config.carregar()
	ok(Config.qualidade == 2 and absf(Config.volume - 0.5) < 0.001,
		"opções: roundtrip salvar/carregar")
	Config.caminho_arquivo = caminho_real
	Salvamento.apagar("user://qa_config.json")
	await liberar(menu)
	# Checkpoint em etapa avançada (ROTA=12, DESPEDIDA=16): Continuar
	# TEM que aparecer (regressão: menu rejeitava etapa > 10).
	for etapa_save: int in [E["ESCOLHA"], E["ROTA"], E["DESPEDIDA"],
			E["FIM"]]:
		Salvamento.salvar(SAVE, {"etapa": etapa_save,
			"posicao": [50.0, 0.1, 14.0], "objetivo": "CHEGAR AO FAROL"}, 1)
		var m2: Node = cena.instantiate()
		add_child(m2)
		await get_tree().process_frame
		ok(bool(m2.call("tem_progresso"))
			and m2.get("_botao_continuar") != null,
			"menu com save etapa %d: Continuar visível" % etapa_save)
		await liberar(m2)
	# Automática dinâmica: FPS baixo derruba escala/nível, folga sobe.
	Engine.time_scale = 1.0
	Config.qualidade = 3
	Config.set("_escala_auto", 0.85)
	Config.set("_nivel_auto", 1)
	Config.set("_tempo_avaliacao", 10.0)
	for i: int in 40:
		Config.call("_process", 0.1)  # ~10fps simulados
	ok(Config.escala_atual() < 0.7 and Config.nivel_atual() == 0,
		"automática: FPS baixo -> escala/nível caem (%.2f)"
		% Config.escala_atual())
	for i: int in 4000:
		Config.call("_process", 0.016)  # ~60fps simulados
	ok(Config.escala_atual() > 0.9,
		"automática: folga sustentada -> escala sobe (%.2f)"
		% Config.escala_atual())
	Engine.time_scale = 10.0
	Config.qualidade = 3
	Config.aplicar_qualidade()
	apagar_save()


# ----------------------------------------------------------------- áudio
func _cenario_audio() -> void:
	var pool: Node3D = Audio.criar_sons_espaciais()
	ok(pool != null, "pool espacial criado")
	if pool != null:
		ok((pool.get("_players") as Array).size() == 8,
			"pool espacial: 8 vozes (cast_shadow não aborta _init)")
		pool.free()
	var emissor: AudioStreamPlayer3D = Audio.criar_emissor_espacial(
		Audio.interagir_pegar(), -14.0, 20.0)
	ok(emissor != null, "emissor espacial criado (não retorna null)")
	if emissor != null:
		emissor.free()


# ------------------------------------------------------------ playthrough
## Dirige do pós-prólogo até a ESCOLHA. Retorna false se travar.
func ate_escolha(gp: Node) -> bool:
	var mundo: Node = gp.get("_mundo")
	ok(etapa(gp) == E["ESCOMBROS"], "pós-prólogo: ESCOMBROS")
	ok(controle(gp), "pós-prólogo: controle ativo")
	var id: String = interagir_em(gp, mundo.get("pos_spawn"))
	ok(id == "escombros" and etapa(gp) == E["PERTENCES"],
		"escombros empurrados -> PERTENCES")
	var itens: Dictionary = mundo.get("itens")
	for item: String in ["mochila", "faca", "garrafa"]:
		var pos: Vector3 = (itens[item] as Node3D).global_position
		id = interagir_em(gp, pos)
		# Faca/garrafa ficam a <1m uma da outra: o candidato pode ser
		# a vizinha da frente (o texto do botão corresponde ao item
		# pego — comportamento aceito, ver docs/qa.md).
		ok(id.begins_with("item:"), "pegou item perto de " + item
			+ " (" + id + ")")
	ok((gp.get("_pertences") as Dictionary).has_all(
		["mochila", "faca", "garrafa"]), "pertences: os 3 na mochila")
	ok(etapa(gp) == E["RADIO"], "pertences completos -> RADIO")
	# Foto opcional ainda coletável na etapa RADIO.
	id = interagir_em(gp, (itens["foto"] as Node3D).global_position)
	ok(id == "item:foto", "pegou foto opcional")
	# Rádio dispara por proximidade; Pular a cutscene -> recomposição.
	teleportar(gp, (mundo.get("radio") as Node3D).global_position)
	passo(gp)
	ok(bool(gp.get("_em_cutscene")), "rádio: cutscene tocando")
	gp.call("_interagir")  # Pular
	ok(etapa(gp) == E["RECOMPOR"] and bool(gp.get("_em_cutscene")),
		"pular rádio -> RECOMPOR (cutscene nova)")
	gp.call("_interagir")  # Pular recomposição
	ok(etapa(gp) == E["PORTA"] and controle(gp),
		"pular recomposição -> PORTA com controle")
	# Placa da Farolândia: objetivo + lanterna.
	teleportar(gp, Vector3(8.6, 0, 0.9))
	passo(gp)
	ok(bool(gp.get("_placa_feita")) and bool(gp.get("_lanterna_acesa")),
		"placa examinada: lanterna acesa")
	ok(String(gp.get("_objetivo_base")) == "CHEGAR AO FAROL",
		"placa: objetivo CHEGAR AO FAROL")
	drenar(gp)
	# Porta -> ponte -> atravessar -> voz.
	id = interagir_em(gp, (mundo.get("porta") as Node3D).global_position)
	ok(id == "porta" and bool(gp.get("_carregando_porta")),
		"porta pegada")
	id = interagir_em(gp, Vector3(11.9, 0, 6.0))
	ok(id == "ponte" and etapa(gp) == E["ATRAVESSAR"],
		"ponte apoiada -> ATRAVESSAR")
	teleportar(gp, Vector3(17.0, 0, 6.0))
	passo(gp)
	ok(etapa(gp) == E["VOZ"], "atravessou -> VOZ")
	drenar(gp)
	id = interagir_em(gp, mundo.get("pos_marta"))
	ok(id == "marta" and etapa(gp) == E["RESGATE"],
		"resgate iniciado -> RESGATE")
	drenar(gp, 600)
	ok(etapa(gp) == E["ESCOLHA"], "resgate drenado -> ESCOLHA")
	ok((gp.get("_escolha_ui") as Control).visible,
		"escolha moral: UI visível")
	ok(not controle(gp),
		"escolha moral: controle travado (modal, sem fugir da cena)")
	return etapa(gp) == E["ESCOLHA"]


## Da ESCOLHA (já decidida) até a tela final confirmada.
func ate_fim(gp: Node) -> void:
	ok(etapa(gp) == E["MERCADO"], "escolha decidida -> MERCADO")
	ok(controle(gp), "escolha decidida: controle devolvido")
	# Máscara no caminho (pickup) antes da área comercial.
	var id: String = interagir_em(gp, Vector3(25.2, 0, -4.6))
	ok(id == "pickup:mascara", "pegou máscara (pickup)")
	# Área comercial: gatilho x>27 acorda os 4.
	teleportar(gp, Vector3(28.0, 0, 0.0))
	passo(gp)
	ok(bool(gp.get("_contaminado_ativo")), "contaminados ativados")
	drenar(gp)
	# Sentado levanta: Marley na frente dele, lanterna acesa.
	teleportar(gp, Vector3(34.3, 0, 2.6))
	var levantou: bool = false
	for i: int in 900:
		await get_tree().physics_frame
		if i % 30 == 0:
			passo(gp, 0.1)
		if bool(gp.get("_primeiro_levantou")):
			levantou = true
			break
	ok(levantou, "primeiro contaminado levantou (visão/lanterna)")
	# Fuga pelo limite leste fecha o confronto -> ROTA.
	teleportar(gp, Vector3(49.0, 0, 8.0))
	passo(gp)
	ok(bool(gp.get("_confronto_fechado")), "confronto fechado por fuga")
	teleportar(gp, Vector3(50.5, 0, 14.0))
	passo(gp)
	ok(etapa(gp) == E["ROTA"], "limite leste -> ROTA")
	drenar(gp)
	# Puzzles da avenida.
	id = interagir_em(gp, Vector3(58.2, 0, 15.6))
	ok(id == "rota_viga", "viga pegada (escorrega)")
	drenar(gp)
	id = interagir_em(gp, Vector3(58.2, 0, 15.6))
	ok(id == "rota_viga", "viga firmada")
	teleportar(gp, Vector3(58.2, 0, 19.0))
	passo(gp)
	id = interagir_em(gp, Vector3(59.6, 0, 20.8))
	ok(id == "rota_carro", "carro empurrado")
	drenar(gp)
	for z: float in [21.5, 22.5, 23.5]:
		teleportar(gp, Vector3(59.0, 0, z))
		passo(gp)
	id = interagir_em(gp, Vector3(56.4, 0, 23.4))
	ok(id == "rota_corda", "corda segurada")
	drenar(gp)
	for z2: float in [29.0, 31.0, 31.5]:
		teleportar(gp, Vector3(59.0, 0, z2))
		passo(gp)
	id = interagir_em(gp, Vector3(59.0, 0, 31.4))
	ok(id == "rota_madeira", "madeira movida (fenda)")
	drenar(gp)
	teleportar(gp, Vector3(59.0, 0, 35.0))
	passo(gp)
	passos(gp, 4)  # concreto cai atrás (0,8s)
	ok((gp.get("_concreto_sem_volta") as Node3D).visible,
		"concreto sem-volta caiu")
	passos(gp, 12)  # viu o farol (5s) -> FAROL + tiros
	ok(etapa(gp) == E["FAROL"], "praça -> FAROL (tiros)")
	drenar(gp)
	id = interagir_em(gp, Vector3(60.5, 0, 34.5))
	ok(id == "rota_abrigo", "abrigo atrás do carro")
	ok((gp.get("_kaick") as Node3D).visible, "Kaick revelado")
	# Encontro: cutscene + timers (16s + 6s) -> SUPRIMENTOS.
	drenar(gp, 600)
	passos(gp, 60)
	drenar(gp, 600)
	ok(etapa(gp) == E["SUPRIMENTOS"], "encontro -> SUPRIMENTOS")
	ok(controle(gp),
		"SUPRIMENTOS: controle devolvido (sem soft-lock do encontro)")
	# Suprimentos: foto opcional + 3 itens.
	var sup: Dictionary = gp.get("_suprimentos")
	for sid: String in ["foto", "comida", "kit_medico", "agua"]:
		var pos: Vector3 = (sup[sid]["no"] as Node3D).global_position
		id = interagir_em(gp, pos)
		ok(id == "suprimento:" + sid, "suprimento " + sid)
		drenar(gp)
	ok(int(gp.get("_suprimentos_pegos")) >= 3, "3+ suprimentos pegos")
	id = interagir_em(gp, Vector3(66.8, 0, 33.0))
	ok(id == "rota_saida" and etapa(gp) == E["COOPERATIVO"],
		"saída cooperativa -> COOPERATIVO")
	passos(gp, 6)  # Kaick sustenta (2s)
	ok(bool(gp.get("_estrutura_aberta")), "estrutura aberta pelo Kaick")
	teleportar(gp, Vector3(68.5, 0, 33.0))
	passo(gp)
	id = interagir_em(gp, Vector3(66.8, 0, 33.0))
	ok(id == "rota_ajudar_kaick" and etapa(gp) == E["DESPEDIDA"],
		"ajudou Kaick -> DESPEDIDA")
	passos(gp, 22)  # câmera sobe (9s) -> tela final
	ok((gp.get("_tela_fim") as Control).visible, "tela final visível")
	gp.call("_confirmar_tela_fim")
	ok(etapa(gp) == E["FIM"], "tela confirmada -> FIM")
	var cap: RefCounted = gp.get("_capitulo1")
	ok(String(cap.call("etapa_id")) == "concluido",
		"capítulo concluído (desbloqueia Atalaia)")
	var dados: Dictionary = ler_save()
	ok(int(dados.get("etapa", -1)) == E["FIM"],
		"checkpoint final salvo (etapa FIM)")


func _cenario_playthrough() -> void:
	apagar_save()
	var escolha: String = String(_args.get("escolha", "ajudar"))
	var prologo: String = String(_args.get("prologo", "pular"))
	var gp: Node = await novo_gameplay()
	ok(etapa(gp) == E["PROLOGO"], "novo jogo: PRÓLOGO")
	if prologo == "inteiro":
		var t: float = 0.0
		var passos_vistos: int = 0
		while etapa(gp) == E["PROLOGO"] and t < 900.0:
			passo(gp)
			t += 0.5
			passos_vistos = maxi(passos_vistos, int(gp.get("_passo_i")))
		ok(etapa(gp) == E["ESCOMBROS"],
			"prólogo inteiro terminou (%.0fs simulados)" % t)
		ok(t > 300.0, "prólogo inteiro: duração de roteiro (>5min)")
		ok(passos_vistos >= 100,
			"prólogo inteiro: %d passos percorridos" % passos_vistos)
		print("  info duracao_total roteiro=", Prologo.duracao_total())
	else:
		gp.call("_interagir")  # Pular
		ok(etapa(gp) == E["ESCOMBROS"], "prólogo pulado -> ESCOMBROS")
	marley(gp).set_physics_process(false)
	# Qualidades dentro do gameplay (sinal -> otimização/HUD).
	for q: int in [0, 1, 2, 3]:
		Config.qualidade = q
		Config.aplicar_qualidade()
		await get_tree().process_frame
	ok(true, "qualidades 0..3 aplicadas no gameplay sem erro")
	Config.qualidade = 3
	Config.aplicar_qualidade()
	# Movimento real (física + analógico do HUD), não teleporte.
	teleportar(gp, Vector3(20.0, 0, 6.0))
	marley(gp).set_physics_process(true)
	var pos_antes: Vector3 = marley(gp).global_position
	marley(gp).set("direcao_analogico", Vector2(0, -1))
	for i: int in 180:
		await get_tree().physics_frame
	marley(gp).set("direcao_analogico", Vector2.ZERO)
	marley(gp).set_physics_process(false)
	var desloc: float = Vector2(
		marley(gp).global_position.x - pos_antes.x,
		marley(gp).global_position.z - pos_antes.z).length()
	ok(desloc > 0.5, "movimento real: Marley andou %.1fm" % desloc)
	teleportar(gp, (gp.get("_mundo") as Node).get("pos_spawn"))
	if not await ate_escolha(gp):
		await liberar(gp)
		return
	# Inventário antes da escolha (mochila: comida+kit; garrafa: água).
	var jog: RefCounted = gp.get("_jog")
	var inv: RefCounted = jog.get("inventario")
	var antes: Dictionary = {}
	for item: String in ["comida", "kit_medico", "agua"]:
		antes[item] = int(inv.call("quantidade", item))
	gp.call("_escolher_vizinha_ui", escolha)
	var cap: RefCounted = gp.get("_capitulo1")
	ok(String(cap.call("escolha_vizinha")) == escolha,
		"escolha registrada: " + escolha)
	if escolha == "ajudar":
		ok(int(inv.call("quantidade", "comida")) < int(antes["comida"])
			and int(inv.call("quantidade", "kit_medico"))
				< int(antes["kit_medico"]),
			"ajudar: custo saiu do inventário real")
	else:
		ok(int(inv.call("quantidade", "comida")) == int(antes["comida"])
			and int(inv.call("quantidade", "kit_medico"))
				== int(antes["kit_medico"]),
			"recusar: recursos ficaram com o Marley")
	await ate_fim(gp)
	# Pausa abre/fecha e salvar manual no FIM funciona.
	gp.call("_alternar_pausa")
	ok(get_tree().paused and (gp.get("_pausa") as Control).visible,
		"pausa abre")
	gp.call("_alternar_pausa")
	ok(not get_tree().paused, "pausa fecha")
	ok(bool(gp.call("_salvar_checkpoint", true)),
		"salvar manual (pausa) ok")
	await liberar(gp)
	apagar_save()


# ------------------------------------------------------- save/load/restore
## Sobe gameplay novo, pula prólogo, dirige até a escolha e decide.
func gameplay_ate_mercado(escolha: String) -> Node:
	apagar_save()
	var gp: Node = await novo_gameplay()
	gp.call("_interagir")
	marley(gp).set_physics_process(false)
	await ate_escolha(gp)
	gp.call("_escolher_vizinha_ui", escolha)
	return gp


func _cenario_restore() -> void:
	# 1) Restore na ESCOLHA: UI tem que voltar (senão soft-lock).
	var gp: Node = await gameplay_ate_mercado("ajudar")
	# volta um passo: recria save de ESCOLHA dirigindo de novo é caro;
	# usa o checkpoint que a escolha salvou? Não: ele já é MERCADO.
	# Então testa MERCADO aqui e ESCOLHA no bloco 2 via save manual.
	ok(etapa(gp) == E["MERCADO"], "restore base: MERCADO")
	teleportar(gp, Vector3(30.0, 0, 2.0))
	passo(gp)  # ativa contaminados
	ok(bool(gp.get("_contaminado_ativo")), "restore base: ativo")
	gp.call("_salvar_checkpoint")
	var pos_save: Vector3 = marley(gp).global_position
	await liberar(gp)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	ok(etapa(gp) == E["MERCADO"], "restore MERCADO: etapa")
	ok(marley(gp).global_position.distance_to(pos_save) < 0.6,
		"restore MERCADO: posição")
	ok(bool(gp.get("_contaminado_ativo")),
		"restore MERCADO: contaminados ativos")
	var cap: RefCounted = gp.get("_capitulo1")
	ok(String(cap.call("escolha_vizinha")) == "ajudar",
		"restore MERCADO: escolha persistiu")
	# Neutralizar todos sem "primeiro levantou" nesta sessão (faca
	# silenciosa / restore no meio): confronto tem que fechar.
	for no: Node in gp.get("_contaminados"):
		no.call("aplicar_dano", 9999.0, marley(gp).global_position)
	teleportar(gp, Vector3(50.5, 0, 14.0))
	passo(gp)
	passo(gp)
	ok(etapa(gp) == E["ROTA"],
		"restore MERCADO: neutralizados fecham confronto -> ROTA")
	await liberar(gp)

	# 2) ESCOLHA / RESGATE / RECOMPOR: saves manuais no meio da cena.
	apagar_save()
	gp = await novo_gameplay()
	gp.call("_interagir")
	marley(gp).set_physics_process(false)
	# dirige até PORTA e salva manual em RECOMPOR não é mais possível;
	# usa ate_escolha e salva na ESCOLHA antes de decidir:
	await ate_escolha(gp)
	gp.call("_salvar_checkpoint")
	await liberar(gp)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	ok(etapa(gp) == E["ESCOLHA"], "restore ESCOLHA: etapa")
	ok((gp.get("_escolha_ui") as Control).visible,
		"restore ESCOLHA: UI reaparece (sem soft-lock)")
	ok(not controle(gp), "restore ESCOLHA: modal")
	gp.call("_escolher_vizinha_ui", "recusar")
	ok(etapa(gp) == E["MERCADO"] and controle(gp),
		"restore ESCOLHA: recusar segue o jogo")
	await liberar(gp)
	apagar_save()

	# 3) PERTENCES: item já pego não pode ser pego de novo no restore.
	gp = await novo_gameplay()
	gp.call("_interagir")
	marley(gp).set_physics_process(false)
	var mundo: Node = gp.get("_mundo")
	interagir_em(gp, mundo.get("pos_spawn"))
	var itens: Dictionary = mundo.get("itens")
	interagir_em(gp, (itens["mochila"] as Node3D).global_position)
	gp.call("_salvar_checkpoint")
	await liberar(gp)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	var jog: RefCounted = gp.get("_jog")
	var inv: RefCounted = jog.get("inventario")
	var comida_antes: int = int(inv.call("quantidade", "comida"))
	var id: String = interagir_em(gp,
		((gp.get("_mundo") as Node).get("itens")["mochila"]
			as Node3D).global_position)
	ok(id != "item:mochila"
		and int(inv.call("quantidade", "comida")) == comida_antes,
		"restore PERTENCES: mochila não duplica")
	await liberar(gp)
	apagar_save()

	# 4) Save com HP zerado não pode restaurar Marley morto/zumbi.
	gp = await gameplay_ate_mercado("recusar")
	jog = gp.get("_jog")
	(jog.get("saude") as RefCounted).call("aplicar_dano", 9999.0, "qa")
	ok(bool(gp.get("_morte_tratada")), "dano letal: morte tratada")
	ok(not bool(gp.call("_salvar_checkpoint", true)),
		"morto: salvar checkpoint recusado")
	# Base real pra saves artesanais das etapas com cena/timer.
	var base: Dictionary = ler_save()
	await liberar(gp)

	# 5) Restore no meio de cena/timer (save manual): rearma ou trava?
	# [etapa gameplay, etapa_i capitulo1, eventos, extras, nome]
	var casos: Array = [
		[E["RECOMPOR"], 1, [], {}, "RECOMPOR"],
		[E["RESGATE"], 4, ["destrocos_retirados"], {}, "RESGATE"],
		[E["FAROL"], 15, [], {"kaick_ativo": true,
			"posicao": [60.5, 0.1, 34.5]}, "FAROL encontro"],
		[E["COOPERATIVO"], 17, ["marley_moveu_estrutura"],
			{"kaick_ativo": true, "estrutura_aberta": false,
			"suprimentos_pegos": 3,
			"posicao": [66.8, 0.1, 33.0]}, "COOPERATIVO"],
		[E["DESPEDIDA"], 19, [], {"kaick_ativo": true,
			"posicao": [68.5, 0.1, 33.0]}, "DESPEDIDA"],
	]
	for caso: Array in casos:
		var dados: Dictionary = base.duplicate(true)
		dados["etapa"] = caso[0]
		(dados["capitulo1"] as Dictionary)["etapa_i"] = caso[1]
		(dados["capitulo1"] as Dictionary)["eventos_feitos"] = caso[2]
		for k: String in caso[3]:
			dados[k] = caso[3][k]
		Salvamento.salvar(SAVE, dados, 1)
		gp = await novo_gameplay()
		marley(gp).set_physics_process(false)
		match String(caso[4]):
			"RECOMPOR":
				ok(etapa(gp) == E["PORTA"] and controle(gp),
					"restore RECOMPOR: fecha cena -> PORTA")
			"RESGATE":
				ok(etapa(gp) == E["ESCOLHA"]
					and (gp.get("_escolha_ui") as Control).visible,
					"restore RESGATE: -> ESCOLHA com UI")
			"FAROL encontro":
				drenar(gp, 600)
				passos(gp, 60)
				drenar(gp, 600)
				ok(etapa(gp) == E["SUPRIMENTOS"] and controle(gp),
					"restore FAROL encontro: retoma -> SUPRIMENTOS")
			"COOPERATIVO":
				ok(bool(gp.get("_estrutura_aberta")),
					"restore COOPERATIVO: estrutura aberta")
				teleportar(gp, Vector3(68.5, 0, 33.0))
				passo(gp)
				var id2: String = interagir_em(gp,
					Vector3(66.8, 0, 33.0))
				ok(id2 == "rota_ajudar_kaick"
					and etapa(gp) == E["DESPEDIDA"],
					"restore COOPERATIVO: ajuda Kaick -> DESPEDIDA")
			"DESPEDIDA":
				ok((gp.get("_tela_fim") as Control).visible,
					"restore DESPEDIDA: tela final reaparece")
				gp.call("_confirmar_tela_fim")
				ok(etapa(gp) == E["FIM"],
					"restore DESPEDIDA: confirmar -> FIM")
		await liberar(gp)
	apagar_save()


# ------------------------------------------------------------------ morte
func _cenario_morte() -> void:
	if ler_marcador() == "morte_fase2":
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(MARCADOR))
		# O reload aconteceu; instanciar o gameplay = o que o jogo faz.
		var gp: Node = await novo_gameplay()
		marley(gp).set_physics_process(false)
		ok(etapa(gp) == E["MERCADO"],
			"morte: reload restaurou checkpoint (MERCADO)")
		var jog: RefCounted = gp.get("_jog")
		ok(float((jog.get("saude") as RefCounted).call("hp")) > 0.0,
			"morte: HP restaurado > 0")
		ok(controle(gp), "morte: controle devolvido")
		await liberar(gp)
		apagar_save()
		return
	var gp2: Node = await gameplay_ate_mercado("ajudar")
	teleportar(gp2, Vector3(30.0, 0, 2.0))
	gp2.call("_salvar_checkpoint")
	gravar_marcador("morte_fase2")
	var jog2: RefCounted = gp2.get("_jog")
	(jog2.get("saude") as RefCounted).call("aplicar_dano", 9999.0, "qa")
	ok(bool(gp2.get("_morte_tratada")), "morte: tratada, fade+reload")
	print("QA_Q aguardando reload (tween 3,4s / time_scale 10)...")
	# Não quit: o tween chama reload_current_scene. Teto de segurança:
	var arvore: SceneTree = get_tree()
	await arvore.create_timer(8.0).timeout
	if is_inside_tree():
		ok(false, "morte: reload não aconteceu em 8s")


# ---------------------------------------------------------------- reinício
func _cenario_reinicio() -> void:
	if ler_marcador() == "reinicio_fase2":
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(MARCADOR))
		ok(ler_save().is_empty(), "reinício: checkpoint apagado")
		var gp: Node = await novo_gameplay()
		ok(etapa(gp) == E["PROLOGO"],
			"reinício: gameplay volta ao PRÓLOGO")
		await liberar(gp)
		return
	var gp2: Node = await gameplay_ate_mercado("ajudar")
	ok(not ler_save().is_empty(), "reinício: havia checkpoint")
	gravar_marcador("reinicio_fase2")
	# Botão real da pausa: "Reiniciar do zero".
	gp2.call("_alternar_pausa")
	var botao: Button = null
	for no: Node in (gp2.get("_pausa") as Node).find_children(
			"*", "Button", true, false):
		if (no as Button).text == "Reiniciar do zero":
			botao = no as Button
	ok(botao != null, "pausa: botão Reiniciar do zero existe")
	var arvore: SceneTree = get_tree()  # antes do reload tirar da árvore
	if botao != null:
		botao.pressed.emit()
	await arvore.create_timer(8.0).timeout
	if is_inside_tree():
		ok(false, "reinício: reload não aconteceu em 8s")


# ------------------------------------------------- menu -> gameplay real
## Pressiona Continuar / Novo jogo (com confirmação) de verdade: a
## cena troca pro gameplay e este harness é liberado no caminho.
## Quem confere a troca (cena Gameplay + estado do save), restaura
## o estado preservado e encerra com exit coerente é a guarda AV
## (qa_preservacao.gd: armar_troca) — sem depender de --quit-after.
func _cenario_troca_cena(cenario: String) -> void:
	Salvamento.salvar(SAVE, {"etapa": E["ROTA"],
		"posicao": [50.0, 0.1, 14.0], "objetivo": "CHEGAR AO FAROL",
		"pertences": {"mochila": true, "faca": true, "garrafa": true},
		"placa_feita": true, "lanterna_acesa": true}, 1)
	var cena: PackedScene = load("res://scenes/main.tscn")
	var menu: Node = cena.instantiate()
	add_child(menu)
	await get_tree().process_frame
	ok(bool(menu.call("tem_progresso")), "troca: menu vê o progresso")
	if cenario == "continuar":
		(menu.get("_botao_continuar") as Button).pressed.emit()
	else:
		(menu.get("_botao_novo") as Button).pressed.emit()
		await get_tree().process_frame
		ok((menu.get("_painel_confirmar") as Control).visible,
			"troca: novo jogo pede confirmação")
		ok(not ler_save().is_empty(),
			"troca: save intacto antes de confirmar")
		for no: Node in menu.find_children("*", "Button", true, false):
			if (no as Button).name == "BotaoApagarProgresso":
				(no as Button).pressed.emit()
	print("QA_Q troca de cena disparada: ", cenario)
	_guarda.call("armar_troca", cenario, _ok, _falha)

# ============================================== Frente AJ: cenários novos
## dificuldade (U) / ia profunda (AE) / atmosfera (Z) / animação
## microvida (AA) / Kaick acompanhamento (Y). Determinísticos:
## seeds fixas, passos manuais, valores medidos impressos em info.
## Save/Config preservados pela guarda AV (ver _ready).

func ctx_ia(pos_alvo: Vector3, extras: Dictionary = {}) -> Dictionary:
	var ctx: Dictionary = {"pos_alvo": pos_alvo, "alvo_presente": true,
		"alvo_agachado": false, "alvo_velocidade": 0.0,
		"alvo_iluminado": 0.0, "luz_ambiente": 0.6,
		"linha_visao_livre": true, "cobertura": 0.0, "obstaculos": []}
	for k: String in extras:
		ctx[k] = extras[k]
	return ctx


func rodar_ia(ia: RefCounted, segundos: float, ctx: Dictionary,
		dt: float = 0.05) -> void:
	var t: float = 0.0
	while t < segundos:
		ia.call("atualizar", dt, ctx)
		t += dt


# ---------------------------------------------------------- dificuldade
## Fácil/Normal/Difícil no gameplay REAL (Config -> contaminados,
## jogador, pickup): dano do golpe, percepção (visão/alerta +
## audição), radiação, munição encontrada e cura do kit medidos nos
## três perfis; save antigo sem o campo "dificuldade" carrega e quem
## manda é o Config (trocar no menu vale no checkpoint antigo).
func _cenario_dificuldade() -> void:
	var danos: Dictionary = {}
	var alertas: Dictionary = {}
	var ouviu: Dictionary = {}
	var radiacoes: Dictionary = {}
	var municoes: Dictionary = {}
	var hps: Dictionary = {}
	for nivel: int in [0, 1, 2]:
		apagar_save()
		Config.dificuldade = nivel
		var gp: Node = await novo_gameplay()
		gp.call("_interagir")  # pula o prólogo: _jog nasce no pós
		marley(gp).set_physics_process(false)
		var jog: RefCounted = gp.get("_jog")
		ok(int(jog.call("dificuldade")) == nivel,
			"dificuldade %d: jogador no perfil do Config" % nivel)
		var conts: Array = gp.get("_contaminados")
		ok(conts.size() == 4,
			"dificuldade %d: 4 contaminados montados" % nivel)
		# Contaminado 2 (patrulha, não o sentado): dano + percepção.
		var no: Node3D = conts[1] as Node3D
		var ia: RefCounted = no.get("ia")
		ok(int(ia.call("dificuldade")) == nivel,
			"dificuldade %d: IA do contaminado no perfil" % nivel)
		danos[nivel] = float(ia.call("dano_ataque"))
		var frente := Vector3(sin(no.rotation.y), 0.0, cos(no.rotation.y))
		var alvo: Vector3 = (ia.call("posicao") as Vector3) + frente * 12.0
		rodar_ia(ia, 0.4, ctx_ia(alvo, {"alvo_iluminado": 1.0,
			"alvo_velocidade": 1.4}))
		alertas[nivel] = float(ia.call("alerta"))
		# Audição: corrida a 10m (raio 11m) noutro indivíduo.
		var ia2: RefCounted = (conts[2] as Node).get("ia")
		var r: Dictionary = ia2.call("ouvir_ruido",
			(ia2.call("posicao") as Vector3) + Vector3(10, 0, 0),
			"corrida", 11.0)
		ouviu[nivel] = bool(r.get("ouviu", false))
		# Radiação ambiental do jogador real (10s a 0,6/s, sem máscara).
		jog.call("atualizar", 10.0, {"taxa_ambiental": 0.6})
		radiacoes[nivel] = float((jog.get("radiacao") as RefCounted)
			.call("nivel"))
		# Recursos: pickup real da pistola (base 8 balas).
		gp.call("_pegar_pickup", "pistola")
		var inv: RefCounted = jog.get("inventario")
		municoes[nivel] = int(inv.call("quantidade", "municao_9mm")) \
			+ int(inv.call("municao_no_pente", "pistola"))
		# Cura do kit real: HP 100 -> 20 -> kit.
		(jog.get("saude") as RefCounted).call("aplicar_dano", 80.0, "qa")
		inv.call("adicionar", "kit_medico", 1)
		jog.call("usar_kit_medico")
		hps[nivel] = float((jog.get("saude") as RefCounted).call("hp"))
		await liberar(gp)
	info("dano golpe F/N/D = %.2f/%.2f/%.2f" % [danos[0], danos[1],
		danos[2]])
	info("alerta 0,4s a 12m F/N/D = %.3f/%.3f/%.3f" % [alertas[0],
		alertas[1], alertas[2]])
	info("ouviu corrida 10m F/N/D = %s/%s/%s" % [ouviu[0], ouviu[1],
		ouviu[2]])
	info("radiação 10s F/N/D = %.2f/%.2f/%.2f" % [radiacoes[0],
		radiacoes[1], radiacoes[2]])
	info("munição pistola F/N/D = %d/%d/%d" % [municoes[0], municoes[1],
		municoes[2]])
	info("HP pós-kit F/N/D = %.2f/%.2f/%.2f" % [hps[0], hps[1], hps[2]])
	ok(float(danos[0]) < float(danos[1])
		and float(danos[1]) < float(danos[2])
		and absf(float(danos[2]) / float(danos[0]) - 1.45 / 0.65) < 0.01,
		"dano do contaminado escala Fácil<Normal<Difícil (0,65/1/1,45)")
	ok(float(alertas[0]) < float(alertas[1])
		and float(alertas[1]) < float(alertas[2])
		and float(alertas[2]) > float(alertas[0]) * 1.3,
		"percepção/alerta: Difícil nota muito antes do Fácil")
	ok(not bool(ouviu[0]) and bool(ouviu[2]),
		"audição: corrida a 10m o Fácil não ouve, o Difícil ouve")
	ok(absf(float(radiacoes[0]) - 3.6) < 0.05
		and absf(float(radiacoes[1]) - 6.0) < 0.05
		and absf(float(radiacoes[2]) - 9.0) < 0.05,
		"radiação ambiental escala 0,6/1,0/1,5")
	ok(int(municoes[0]) == 12 and int(municoes[1]) == 8
		and int(municoes[2]) == 5,
		"recursos: munição encontrada 12/8/5 (nunca zero)")
	ok(float(hps[0]) > float(hps[1]) and float(hps[1]) > float(hps[2]),
		"cura do kit escala Fácil>Normal>Difícil")
	# Save antigo (antes da Frente U): sem a chave "dificuldade".
	# Carrega igual e o perfil vigente é o do Config (Difícil aqui),
	# mesmo que o checkpoint tenha nascido noutro perfil.
	apagar_save()
	Config.dificuldade = 0
	var gp2: Node = await novo_gameplay()
	gp2.call("_interagir")  # pula o prólogo -> checkpoint ESCOMBROS
	marley(gp2).set_physics_process(false)
	gp2.call("_salvar_checkpoint")
	var dados: Dictionary = ler_save()
	ok(not dados.is_empty(), "save antigo: checkpoint base gerado")
	dados.erase("dificuldade")
	Salvamento.salvar(SAVE, dados, 1)
	await liberar(gp2)
	Config.dificuldade = 2
	gp2 = await novo_gameplay()
	marley(gp2).set_physics_process(false)
	ok(etapa(gp2) == E["ESCOMBROS"],
		"save sem campo dificuldade: carrega (ESCOMBROS)")
	ok(int((gp2.get("_jog") as RefCounted).call("dificuldade")) == 2,
		"save sem campo: perfil do Config manda no jogador")
	var ia3: RefCounted = ((gp2.get("_contaminados") as Array)[1]
		as Node).get("ia")
	ok(int(ia3.call("dificuldade")) == 2,
		"save sem campo: perfil do Config manda nos contaminados")
	await liberar(gp2)
	apagar_save()


# ------------------------------------------------------------------- ia
## IA profunda (AE) determinística: lanterna no rosto hesita (com
## controle de costas), tiro alerta o grupo COM atraso/escalonamento,
## busca vai à última posição vista (não à posição oculta) e o
## telegraph dura 0,45s medidos entre os sinais.
func _cenario_ia() -> void:
	# --- lanterna no rosto: mesmo indivíduo, feixe de frente x costas
	var avancos: Dictionary = {}
	var ofuscadas: Dictionary = {}
	for caso: String in ["rosto", "costas"]:
		var ia: RefCounted = ContaminadoIA.new({"seed": 51,
			"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
			"agressividade": 0.5})
		rodar_ia(ia, 2.5, ctx_ia(Vector3(0, 0, 7),
			{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
		var conta: Array = [0]
		ia.connect("ofuscado_lanterna",
			func() -> void: conta[0] = int(conta[0]) + 1)
		var dist0: float = (ia.call("posicao") as Vector3) \
			.distance_to(Vector3(0, 0, 7))
		var frente_alvo := Vector3(0, 0, -1) if caso == "rosto" \
			else Vector3(0, 0, 1)
		rodar_ia(ia, 0.6, ctx_ia(Vector3(0, 0, 7),
			{"alvo_iluminado": 1.0, "frente_alvo": frente_alvo}))
		avancos[caso] = dist0 - (ia.call("posicao") as Vector3) \
			.distance_to(Vector3(0, 0, 7))
		ofuscadas[caso] = int(conta[0])
	info("lanterna 0,6s: avanço rosto=%.2fm costas=%.2fm ofuscou=%d/%d"
		% [avancos["rosto"], avancos["costas"], ofuscadas["rosto"],
		ofuscadas["costas"]])
	ok(int(ofuscadas["rosto"]) == 1 and int(ofuscadas["costas"]) == 0,
		"lanterna no rosto ofusca; de costas, não")
	ok(float(avancos["rosto"]) < 0.9
		and float(avancos["rosto"]) < float(avancos["costas"]) * 0.7,
		"ofuscado hesita: avança bem menos que o controle")
	# --- tiro alerta o grupo com atraso (sem telepatia/sincronia)
	var grupo: RefCounted = GrupoAlerta.new()
	var atirado: RefCounted = ContaminadoIA.new({"seed": 21,
		"posicao": Vector3.ZERO, "agressividade": 0.6})
	var colegas: Array = []
	grupo.call("registrar", atirado)
	for i: int in 2:
		var colega: RefCounted = ContaminadoIA.new({"seed": 22 + i,
			"posicao": Vector3(12, 0, i * 3.0), "agressividade": 0.6})
		grupo.call("registrar", colega)
		colegas.append(colega)
	atirado.call("ouvir_ruido", Vector3(0, 0, 20), "tiro_pistola", 45.0)
	ok(float(atirado.call("alerta")) >= 0.65
		and int(grupo.call("pendentes")) >= 1,
		"tiro_pistola: quem ouviu alerta e grita pro grupo")
	ok(String((colegas[0] as RefCounted).call("estado_nome"))
			not in ["investigar", "suspeita"],
		"tiro: colega NÃO reage no mesmo instante (sem telepatia)")
	var reagiu_em: Array = [-1.0, -1.0]
	var t: float = 0.0
	while t < 4.0:
		grupo.call("atualizar", 0.05)
		for i: int in 2:
			var colega2: RefCounted = colegas[i]
			colega2.call("atualizar", 0.05, ctx_ia(Vector3(80, 0, 80),
				{"linha_visao_livre": false}))
			if float(reagiu_em[i]) < 0.0 and String(
					colega2.call("estado_nome")) in ["investigar",
					"suspeita"]:
				reagiu_em[i] = t
		t += 0.05
	info("tiro: colegas reagiram em %.2fs e %.2fs" % [reagiu_em[0],
		reagiu_em[1]])
	ok(float(reagiu_em[0]) > 0.3 and float(reagiu_em[1]) > 0.3,
		"tiro: grupo alerta COM atraso (>0,3s)")
	ok(float(reagiu_em[1]) >= float(reagiu_em[0]),
		"tiro: reação escalonada (ninguém em sincronia)")
	# --- busca: última posição vista, nunca a posição oculta real
	var ia_b: RefCounted = ContaminadoIA.new({"seed": 41,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.75})
	rodar_ia(ia_b, 2.5, ctx_ia(Vector3(0, 0, 8),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	ok(bool(ia_b.call("em_combate")), "busca: confirmou alvo antes")
	var ultima: Vector3 = ia_b.call("ultima_pos_conhecida")
	var oculta := Vector3(-20, 0, -20)
	var soma_ultima: float = 0.0
	var soma_oculta: float = 0.0
	var amostras: int = 0
	t = 0.0
	while t < 0.55:
		var saida: Dictionary = ia_b.call("atualizar", 0.05,
			ctx_ia(oculta, {"linha_visao_livre": false}))
		var vel: Vector3 = saida.get("velocidade_desejada",
			Vector3.ZERO)
		if vel.length() > 0.1:
			var pos: Vector3 = ia_b.call("posicao")
			soma_ultima += vel.normalized().dot(
				(ultima - pos).normalized())
			soma_oculta += vel.normalized().dot(
				(oculta - pos).normalized())
			amostras += 1
		t += 0.05
	info("busca: dot última=%.2f dot oculta=%.2f (%d amostras)"
		% [soma_ultima / maxi(amostras, 1),
		soma_oculta / maxi(amostras, 1), amostras])
	ok(amostras > 0 and soma_ultima / amostras > 0.5
		and soma_oculta / amostras < 0.0,
		"sem ver: vai à última posição, não à oculta (sem tracking)")
	ok((ia_b.call("posicao_prevista") as Vector3).distance_to(oculta)
			> 10.0,
		"posição prevista não é a posição real escondida")
	# Segue até entrar em BUSCAR: pontos ao redor da última posição.
	var viu_busca: bool = false
	var pontos: Array = []
	t = 0.0
	while t < 12.0 and String(ia_b.call("estado_nome")) not in [
			"perder_alvo", "repouso", "patrulha"]:
		ia_b.call("atualizar", 0.05, ctx_ia(oculta,
			{"linha_visao_livre": false}))
		if String(ia_b.call("estado_nome")) == "buscar":
			viu_busca = true
			if pontos.is_empty():
				pontos = ia_b.call("pontos_busca")
		t += 0.05
	var perto_ultima: bool = false
	var longe_oculta: bool = true
	for ponto: Vector3 in pontos:
		if ponto.distance_to(ultima) < 3.5:
			perto_ultima = true
		if ponto.distance_to(oculta) < 6.0:
			longe_oculta = false
	info("busca: %d pontos, estado final=%s" % [pontos.size(),
		String(ia_b.call("estado_nome"))])
	ok(viu_busca and perto_ultima and longe_oculta,
		"BUSCAR vasculha a última posição (pontos longe da oculta)")
	# --- telegraph de 0,45s entre ataque_iniciado e o golpe
	var ia_t: RefCounted = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8})
	var relogio: Array = [0.0]
	var tempos: Array = [-1.0, -1.0]
	ia_t.connect("ataque_iniciado", func() -> void:
		if float(tempos[0]) < 0.0:
			tempos[0] = float(relogio[0]))
	ia_t.connect("ataque_acertou", func(_dano: float) -> void:
		if float(tempos[1]) < 0.0:
			tempos[1] = float(relogio[0]))
	t = 0.0
	while t < 6.0 and float(tempos[1]) < 0.0:
		relogio[0] = t
		ia_t.call("atualizar", 0.01, ctx_ia(Vector3(0, 0, 1.2),
			{"alvo_iluminado": 1.0}))
		t += 0.01
	var telegraph: float = float(tempos[1]) - float(tempos[0])
	info("telegraph medido = %.3fs (início %.2f, golpe %.2f)"
		% [telegraph, tempos[0], tempos[1]])
	ok(float(tempos[0]) >= 0.0 and absf(telegraph - 0.45) <= 0.06,
		"telegraph dura 0,45s (dá pra reagir, sem golpe instantâneo)")
	# Integração: o contexto que o gameplay entrega hoje. Info, não
	# falha: sem frente_alvo/vel_alvo a IA deriva (feixe parcial),
	# mas a precisão da AE depende dessas chaves (docs/ia.md).
	apagar_save()
	var gp: Node = await novo_gameplay()
	marley(gp).set_physics_process(false)
	if gp.has_method("_contexto_contaminado"):
		var no0: Node = (gp.get("_contaminados") as Array)[0]
		var ctx_gp: Dictionary = gp.call("_contexto_contaminado", no0)
		info("ctx gameplay chaves=%s frente_alvo=%s vel_alvo=%s "
			% [str(ctx_gp.keys()), ctx_gp.has("frente_alvo"),
			ctx_gp.has("vel_alvo")]
			+ "esconderijos=%s" % ctx_gp.has("esconderijos"))
	await liberar(gp)
	apagar_save()


# ------------------------------------------------------------ atmosfera
## Perfil único (Z): menu/depois/antes x Baixa/Média/Alta — valores
## do perfil, aplicação em Environment/céu/luzes e glow DESLIGADO
## na Baixa; menu real confere o perfil "menu" e a troca de
## qualidade. O env do mundo/gameplay é só info: a integração do
## perfil em mundo.aplicar_era/_aplicar_grading_depois é linha da
## integração central (docs/cenario.md) — divergência aqui é
## registrada, não vira falha deste cenário.
func _cenario_atmosfera() -> void:
	var esperado: Dictionary = {
		"menu": {"saturacao": 0.93, "contraste": 1.05, "fog": true,
			"sol_energia": 1.12, "exposicao": 1.0},
		"depois": {"saturacao": 0.87, "contraste": 1.05, "fog": true,
			"sol_energia": 1.18, "exposicao": 1.0},
		"antes": {"saturacao": 0.94, "contraste": 1.0, "fog": false,
			"sol_energia": 0.3, "exposicao": 1.08},
	}
	for era: String in ["menu", "depois", "antes"]:
		var densidades: Array = []
		var glows: Array = []
		for nivel: int in [0, 1, 2]:
			var p: Dictionary = Visual.perfil_atmosfera(era, nivel)
			var env := Environment.new()
			var ceu := ProceduralSkyMaterial.new()
			var sol := DirectionalLight3D.new()
			var frio := DirectionalLight3D.new()
			var rebote := DirectionalLight3D.new()
			Visual.aplicar_atmosfera(env, ceu, era, nivel, sol, frio,
				rebote)
			densidades.append(env.fog_density)
			glows.append(env.glow_intensity)
			ok(env.glow_enabled == (nivel > 0),
				"atmosfera %s nível %d: glow %s" % [era, nivel,
				"ligado" if nivel > 0 else "DESLIGADO (Baixa)"])
			ok(absf(env.glow_intensity
					- float(p["glow_intensidade"])) < 0.001
				and absf(env.adjustment_saturation
					- float(esperado[era]["saturacao"])) < 0.001
				and absf(env.adjustment_contrast
					- float(esperado[era]["contraste"])) < 0.001
				and env.fog_enabled == bool(esperado[era]["fog"])
				and absf(env.fog_sky_affect - 0.42) < 0.001
				and absf(env.tonemap_white - 1.22) < 0.001
				and env.tonemap_mode == Environment.TONE_MAPPER_ACES
				and absf(env.tonemap_exposure
					- float(esperado[era]["exposicao"])) < 0.001,
				"atmosfera %s nível %d: grading/fog/ACES do perfil"
				% [era, nivel])
			ok(absf(sol.light_energy
					- float(esperado[era]["sol_energia"])) < 0.001
				and ceu.sky_top_color == (p["ceu_topo"] as Color)
				and ceu.sky_horizon_color
					== (p["ceu_horizonte"] as Color),
				"atmosfera %s nível %d: sol/céu do perfil"
				% [era, nivel])
			sol.free()
			frio.free()
			rebote.free()
		info("atmosfera %s: fog_densidade B/M/A=%.5f/%.5f/%.5f "
			% [era, densidades[0], densidades[1], densidades[2]]
			+ "glow=%.3f/%.3f/%.3f" % [glows[0], glows[1], glows[2]])
		ok(float(densidades[0]) > float(densidades[1])
			and float(densidades[1]) > float(densidades[2]),
			"atmosfera %s: fog mais denso na Baixa, ralo na Alta" % era)
		ok(float(glows[0]) == 0.0 and float(glows[1]) > 0.0
			and float(glows[2]) > float(glows[1]),
			"atmosfera %s: glow 0 na Baixa e sobe com a qualidade" % era)
	# Menu real: nasce no perfil "menu" e a qualidade troca o glow.
	apagar_save()
	Config.qualidade = 0
	Config.aplicar_qualidade()
	var cena: PackedScene = load("res://scenes/main.tscn")
	var menu: Node = cena.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var env_menu: Environment = menu.get("_env")
	ok(env_menu != null and not env_menu.glow_enabled,
		"menu real na Baixa: glow desligado")
	ok(env_menu != null
		and absf(env_menu.adjustment_saturation - 0.93) < 0.001
		and absf(env_menu.adjustment_contrast - 1.05) < 0.001
		and env_menu.fog_enabled,
		"menu real: perfil menu (sat 0,93/contraste 1,05/fog)")
	Config.qualidade = 2
	Config.aplicar_qualidade()
	await get_tree().process_frame
	ok(env_menu.glow_enabled
		and absf(env_menu.glow_intensity - 0.26) < 0.001,
		"menu real na Alta: glow ligado a 0,26")
	await liberar(menu)
	# Gameplay/mundo: info da integração (ver cabeçalho do cenário).
	var gp: Node = await novo_gameplay()
	marley(gp).set_physics_process(false)
	var mundo: Node = gp.get("_mundo")
	var env_mundo: Environment = mundo.get("_env") if mundo != null \
		else null
	if env_mundo != null:
		var p_depois: Dictionary = Visual.perfil_atmosfera("depois", 1)
		info("env mundo (prólogo/antes) sat=%.2f contraste=%.2f "
			% [env_mundo.adjustment_saturation,
			env_mundo.adjustment_contrast]
			+ "glow=%.2f fog=%s | perfil depois sat=%.2f glow(M)=%.2f"
			% [env_mundo.glow_intensity, env_mundo.fog_enabled,
			float(p_depois["saturacao"]),
			float(p_depois["glow_intensidade"])])
	await liberar(gp)
	apagar_save()


# ------------------------------------------------------------- animação
## Microvida/locomoção (AA) num corpo real (LOD longe): pose muda
## entre tempos no idle e na locomoção, pé sem deslizar (varredura
## do quadril x passo medido pela fase ≈ 1) e telegraph em taxa
## cheia mesmo com LOD de animação longe (idle amostra a ~20Hz).
func _pose_snapshot(corpo: Node) -> Dictionary:
	var esq: Skeleton3D = corpo.get("_esqueleto")
	var ossos: Dictionary = corpo.get("_ossos")
	var snap: Dictionary = {}
	if esq == null:
		return snap
	for nome: String in ["bacia", "tronco", "cabeca", "ombro_e",
			"ombro_d", "quadril_e", "quadril_d", "joelho_e",
			"joelho_d"]:
		if ossos.has(nome):
			snap[nome] = esq.get_bone_pose_rotation(int(ossos[nome]))
	return snap


func _pose_diff(a: Dictionary, b: Dictionary) -> float:
	# Ângulo via |dot|: q e -q são a MESMA rotação (o esqueleto pode
	# devolver o sinal trocado entre leituras) e angle_to contaria
	# isso como giro enorme — diff de pose tem que ser geométrico.
	var soma: float = 0.0
	for nome: String in a:
		if b.has(nome):
			# Normalizar antes: |q| float32 fica a ~1e-7 de 1 e
			# acos(1-eps) inventaria ~0,0007 rad por osso parado.
			var d: float = absf((a[nome] as Quaternion).normalized()
				.dot((b[nome] as Quaternion).normalized()))
			soma += 2.0 * acos(clampf(d, 0.0, 1.0))
	return soma


func _cenario_animacao() -> void:
	var corpo: Node3D = PersonagemScript.new()
	corpo.name = "QaAnimacao"
	add_child(corpo)
	corpo.call("montar", {"identidade": "qa_aj", "altura": 1.78,
		"pele": Color(0.6, 0.45, 0.35), "camisa": Color(0.3, 0.35, 0.4),
		"calca": Color(0.25, 0.25, 0.3), "cabelo": Color(0.1, 0.08, 0.06),
		"era": "depois", "perfil": "sobrevivente", "lod": "longe",
		"semente_anim": 123.0})
	corpo.set_process(false)  # passos manuais determinísticos
	var dt: float = 1.0 / 60.0
	# Idle vivo: pose em t e t+2s difere (respiração/peso/microvida),
	# mas sem salto (diff de microvida, não de gesto grande).
	corpo.set("velocidade_visual", 0.0)
	corpo.set("velocidade_local", Vector2.ZERO)
	for i: int in 30:
		corpo.call("_process", dt)
	var pose_idle0: Dictionary = _pose_snapshot(corpo)
	var mudancas_idle: int = 0
	var anterior: Dictionary = pose_idle0
	for i: int in 120:
		corpo.call("_process", dt)
		var atual: Dictionary = _pose_snapshot(corpo)
		if _pose_diff(anterior, atual) > 0.0005:
			mudancas_idle += 1
		anterior = atual
	var diff_idle: float = _pose_diff(pose_idle0, anterior)
	info("idle longe: diff 2s=%.4f rad, pose mudou em %d/120 passos"
		% [diff_idle, mudancas_idle])
	info("idle diag: lod_atual=%s intervalo=%.4f anim_nome=%s "
		% [String(corpo.get("lod_atual")),
		float(corpo.call("_intervalo_animacao")),
		String(corpo.get("_anim_nome"))]
		+ "process=%s" % corpo.is_processing())
	ok(diff_idle > 0.01,
		"idle vivo: pose muda entre tempos (microvida, não estátua)")
	ok(mudancas_idle < 72,
		"LOD longe: idle amostra pose abaixo da taxa cheia (~20Hz)")
	# Locomoção: pose muda muito entre tempos e o quadril balança.
	for velocidade: float in [1.45, 3.15]:
		corpo.set("velocidade_local", Vector2(0.0, velocidade))
		corpo.set("velocidade_visual", velocidade)
		for i: int in 60:  # assenta a velocidade suave
			corpo.call("_process", dt)
		var pose0: Dictionary = _pose_snapshot(corpo)
		var fase0: float = float(corpo.get("_fase"))
		var quad_min: float = 99.0
		var quad_max: float = -99.0
		var passos: int = 0
		# Um ciclo completo de passada (fase +2π) medindo o quadril.
		while float(corpo.get("_fase")) - fase0 < TAU and passos < 600:
			corpo.call("_process", dt)
			passos += 1
			var snap: Dictionary = _pose_snapshot(corpo)
			if snap.has("quadril_e"):
				var euler: Vector3 = (snap["quadril_e"]
					as Quaternion).get_euler()
				quad_min = minf(quad_min, euler.x)
				quad_max = maxf(quad_max, euler.x)
		var tempo_ciclo: float = passos * dt
		var passo_medido: float = velocidade * tempo_ciclo / 2.0
		var amp: float = (quad_max - quad_min) / 2.0
		var varredura: float = 2.0 * float(corpo.get("_l_perna")) \
			* sin(amp)
		var razao: float = varredura / maxf(passo_medido, 0.001)
		var diff_loco: float = _pose_diff(pose0,
			_pose_snapshot(corpo))
		info("locomoção %.2fm/s: ciclo=%.2fs passo=%.3fm amp=%.3f "
			% [velocidade, tempo_ciclo, passo_medido, amp]
			+ "varredura=%.3fm razão=%.3f diff_pose=%.3f"
			% [varredura, razao, diff_loco])
		ok(passos < 600 and amp > 0.15,
			"locomoção %.2fm/s: quadril balança (amp %.3f rad)"
			% [velocidade, amp])
		ok(razao > 0.8 and razao < 1.2,
			"pé sem deslizar a %.2fm/s: varredura/passo ≈ 1 (%.3f)"
			% [velocidade, razao])
	corpo.set("velocidade_local", Vector2.ZERO)
	corpo.set("velocidade_visual", 0.0)
	for i: int in 30:
		corpo.call("_process", dt)
	var snap_a: Dictionary = _pose_snapshot(corpo)
	var tempo_a: float = float(corpo.get("_tempo"))
	var snap_b: Dictionary = _pose_snapshot(corpo)
	var diff_parado: float = _pose_diff(snap_a, snap_b)
	info("snapshot consecutivo diff=%.6f tempo %.4f->%.4f" % [
		diff_parado, tempo_a, float(corpo.get("_tempo"))])
	ok(diff_parado == 0.0, "snapshot de pose é estável sem passo")
	# Telegraph full-rate em LOD longe: pose muda (quase) todo passo
	# e o relógio do telegraph chega a 0,45s no tempo certo.
	corpo.call("definir_lod_animacao", "longe")
	corpo.call("definir_estado_contaminado", "atacar", 1.0)
	ok(String(corpo.call("fase_ataque")) == "telegraph",
		"telegraph: fase inicial é telegraph")
	var mudancas_tele: int = 0
	anterior = _pose_snapshot(corpo)
	for i: int in 27:  # 27/60 = 0,45s
		corpo.call("_process", dt)
		var atual2: Dictionary = _pose_snapshot(corpo)
		if _pose_diff(anterior, atual2) > 0.0005:
			mudancas_tele += 1
		anterior = atual2
	info("telegraph longe: pose mudou em %d/27 passos, progresso=%.3f "
		% [mudancas_tele, float(corpo.call("progresso_telegraph"))]
		+ "fase=%s" % String(corpo.call("fase_ataque")))
	ok(mudancas_tele >= 24,
		"telegraph em taxa cheia mesmo em LOD longe (não espera 15Hz)")
	ok(float(corpo.call("progresso_telegraph")) > 0.95,
		"telegraph visual completa os 0,45s junto da IA")
	corpo.call("definir_estado_contaminado", "", 0.0)
	remove_child(corpo)
	corpo.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


# ---------------------------------------------------------------- kaick
## Acompanhamento (Y) compacto no gameplay real: acompanha sem
## colar, espera/explora com Marley parado e retoma, restore
## pós-Kaick (com e sem as chaves novas do save). Se a API da
## Frente Y não estiver no build, falha INFORMATIVA (sem travar):
## o qa_kaick.gd da própria frente cobre o steering em detalhe.
func _kaick_preparar(gp: Node) -> bool:
	# Mesmo atalho do qa_kaick: SUPRIMENTOS com Kaick já revelado.
	# _capitulo1/_kaick só nascem no pós-prólogo: pula primeiro.
	gp.call("_interagir")  # pula o prólogo
	marley(gp).set_physics_process(false)
	var cap: RefCounted = gp.get("_capitulo1")
	if cap == null or not cap.has_method("decidir_kaick"):
		return false
	var etapa_i: int = -1
	for i: int in Capitulo1Script.ETAPAS.size():
		if String(Capitulo1Script.ETAPAS[i]["id"]) \
				== "suprimentos_kaick":
			etapa_i = i
			break
	if etapa_i < 0:
		return false
	cap.call("carregar_estado", {"versao": 1, "etapa_i": etapa_i,
		"eventos_feitos": [], "objetivo": "", "escolha_vizinha": "ajudar",
		"flags": {}, "inventario": {"comida": 0, "kit_medico": 0,
		"agua": 0, "municao": 0, "documentos": 0},
		"contaminacao": 0.0, "kaick_estado": 3, "sem_volta": false,
		"concluido": false, "dinamicos_usados": {}})
	gp.call("_montar_fsm", E["SUPRIMENTOS"])
	gp.set("_kaick_ativo", true)
	(gp.get("_kaick") as Node3D).visible = true
	return true


func _kaick_dist(gp: Node) -> float:
	var kp: Vector3 = (gp.get("_kaick") as Node3D).global_position
	var mp: Vector3 = marley(gp).global_position
	return Vector2(kp.x - mp.x, kp.z - mp.z).length()


func _kaick_andar(gp: Node, destino: Vector3, velocidade: float,
		min_dist: Array) -> void:
	var dt: float = 1.0 / 30.0
	var t: float = 0.0
	while t < 30.0:
		var mp: Vector3 = marley(gp).global_position
		var delta: Vector3 = destino - mp
		delta.y = 0.0
		if delta.length() < 0.05:
			break
		var dir: Vector3 = delta.normalized()
		marley(gp).global_position = mp + dir * minf(
			velocidade * dt, delta.length())
		(marley(gp) as CharacterBody3D).velocity = dir * velocidade
		marley(gp).rotation.y = atan2(dir.x, dir.z)
		gp.call("_process", dt)
		min_dist[0] = minf(float(min_dist[0]), _kaick_dist(gp))
		t += dt
	(marley(gp) as CharacterBody3D).velocity = Vector3.ZERO


func _kaick_esperar(gp: Node, segundos: float, modos: Dictionary) -> void:
	var dt: float = 1.0 / 30.0
	(marley(gp) as CharacterBody3D).velocity = Vector3.ZERO
	for i: int in int(segundos / dt):
		gp.call("_process", dt)
		modos[String(gp.get("_kaick_modo"))] = true


func _cenario_kaick() -> void:
	apagar_save()
	var gp: Node = await novo_gameplay()
	# _kaick só nasce no pós-prólogo: API se confere depois de
	# preparar (que pula o prólogo), não no spawn.
	var tem_api: bool = gp.has_method("_atualizar_kaick") \
		and gp.get("_kaick_modo") != null
	var preparou: bool = tem_api and _kaick_preparar(gp) \
		and gp.get("_kaick") != null
	if not preparou:
		info("kaick diag: _atualizar_kaick=%s _kaick_modo=%s "
			% [gp.has_method("_atualizar_kaick"),
			str(gp.get("_kaick_modo"))]
			+ "_kaick=%s decidir_kaick=%s" % [gp.get("_kaick") != null,
			(gp.get("_capitulo1") as RefCounted) != null
			and (gp.get("_capitulo1") as RefCounted)
				.has_method("decidir_kaick")])
		ok(false, "kaick: API da Frente Y ausente/incompleta neste "
			+ "build (_atualizar_kaick/_kaick_modo/decidir_kaick) — "
			+ "cenário informativo, sem travar")
		await liberar(gp)
		apagar_save()
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Acompanha sem colar: Marley anda 7m, Kaick segue no slot.
	marley(gp).global_position = Vector3(54, 0, 33)
	(gp.get("_kaick") as Node3D).global_position = Vector3(52, 0, 33.8)
	gp.set("_kaick_vel", Vector3.ZERO)
	var min_dist: Array = [99.0]
	_kaick_andar(gp, Vector3(61, 0, 33), 1.45, min_dist)
	_kaick_esperar(gp, 2.5, {})
	info("kaick seguir: dist_final=%.2f min=%.2f modo=%s"
		% [_kaick_dist(gp), min_dist[0], String(gp.get("_kaick_modo"))])
	ok(_kaick_dist(gp) < 3.2, "kaick acompanha o Marley andando")
	ok(float(min_dist[0]) >= 0.9,
		"kaick sem colar: separação mínima respeitada")
	# Espera e retoma: Marley parado -> espera/explora; anda -> segue.
	var modos: Dictionary = {}
	_kaick_esperar(gp, 5.0, modos)
	info("kaick parado: modos=%s dist=%.2f" % [str(modos.keys()),
		_kaick_dist(gp)])
	ok(modos.has("esperando") or modos.has("explorando"),
		"kaick espera/explora com o Marley parado")
	min_dist[0] = 99.0
	_kaick_andar(gp, Vector3(54, 0, 33), 1.45, min_dist)
	_kaick_esperar(gp, 2.5, {})
	info("kaick retomada: dist_final=%.2f min=%.2f"
		% [_kaick_dist(gp), min_dist[0]])
	ok(_kaick_dist(gp) < 3.2 and float(min_dist[0]) >= 0.9,
		"kaick retoma o acompanhamento sem colar")
	# Restore pós-Kaick: checkpoint em SUPRIMENTOS volta com Kaick
	# ativo/visível ao lado do Marley e controle devolvido.
	gp.call("_salvar_checkpoint")
	await liberar(gp)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	info("kaick restore: etapa=%d dist=%.2f modo=%s" % [etapa(gp),
		_kaick_dist(gp), String(gp.get("_kaick_modo"))])
	ok(etapa(gp) == E["SUPRIMENTOS"] and bool(gp.get("_kaick_ativo"))
		and (gp.get("_kaick") as Node3D).visible,
		"restore pós-Kaick: etapa e Kaick ativo/visível")
	ok(_kaick_dist(gp) < 4.5 and controle(gp),
		"restore pós-Kaick: ao lado do Marley, com controle")
	# Save antigo sem kaick_pos/kaick_coop: restaura igual.
	var dados: Dictionary = ler_save()
	dados.erase("kaick_pos")
	dados.erase("kaick_coop")
	Salvamento.salvar(SAVE, dados, 1)
	await liberar(gp)
	gp = await novo_gameplay()
	marley(gp).set_physics_process(false)
	ok(etapa(gp) == E["SUPRIMENTOS"]
		and (gp.get("_kaick") as Node3D).visible
		and _kaick_dist(gp) < 4.5,
		"save antigo sem chaves do Kaick: restaura ao lado do Marley")
	await liberar(gp)
	apagar_save()
