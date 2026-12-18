extends SceneTree
## Testes headless do núcleo (scripts/core/) + configuracoes.gd.
## Rodar: godot --headless --path . -s res://scripts/core/testes/teste_core.gd
## Sai com código 0 se tudo passar, 1 se qualquer checagem falhar.
## Usa só arquivos em user://teste_core/ (não toca nas opções reais).

const MaquinaEstados := preload("res://scripts/core/maquina_estados.gd")
const Eventos := preload("res://scripts/core/eventos.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Validacao := preload("res://scripts/core/validacao.gd")
const Configuracoes := preload("res://scripts/configuracoes.gd")

const PASTA: String = "user://teste_core"

var _passou: int = 0
var _falhou: int = 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	_testar_maquina_estados()
	_testar_eventos()
	_testar_salvamento()
	_testar_pool()
	_testar_validacao()
	_testar_configuracoes()
	_testar_extremos()
	print("TESTE_CORE: %d passaram, %d falharam" % [_passou, _falhou])
	quit(0 if _falhou == 0 else 1)


func _checar(condicao: bool, nome: String) -> void:
	if condicao:
		_passou += 1
		print("  ok   ", nome)
	else:
		_falhou += 1
		printerr("  FALHA ", nome)


func _testar_maquina_estados() -> void:
	print("[maquina_estados]")
	var fsm: MaquinaEstados = MaquinaEstados.new()
	var ordem: Array[String] = []
	_checar(fsm.registrar_estado(0, "porta",
		func(_de: int, _para: int, _ctx: Dictionary) -> void: ordem.append("entrou_porta"),
		func(_de: int, _para: int, _ctx: Dictionary) -> void: ordem.append("saiu_porta")),
		"registra estado")
	_checar(not fsm.registrar_estado(0, "dup"), "registro duplicado recusado")
	fsm.registrar_estado(1, "voz",
		func(_de: int, _para: int, _ctx: Dictionary) -> void: ordem.append("entrou_voz"))
	fsm.registrar_estado(2, "fim")
	_checar(fsm.permitir(0, 1, func(_de: int, _para: int, ctx: Dictionary) -> bool:
		return bool(ctx.get("abriu", false))), "declara transição com guarda")
	fsm.permitir(1, 2)
	_checar(not fsm.permitir(0, 99), "transição pra estado desconhecido recusada")
	_checar(not fsm.ir_para(1), "ir_para antes de iniciar recusado")
	_checar(fsm.iniciar(0), "iniciar")
	_checar(not fsm.iniciar(1), "iniciar duas vezes recusado")
	_checar(fsm.atual() == 0 and fsm.nome_atual() == "porta", "estado atual/nome")
	var recusas: Array[String] = []
	fsm.transicao_recusada.connect(
		func(_de: int, _para: int, motivo: String) -> void: recusas.append(motivo))
	_checar(not fsm.pode_ir(1), "pode_ir false quando guarda veta")
	_checar(not fsm.ir_para(1), "guarda veta transição")
	_checar(fsm.atual() == 0, "estado não muda quando vetado")
	_checar(not fsm.ir_para(2, {"abriu": true}), "transição não declarada recusada (estrito)")
	_checar(recusas.size() == 2, "sinal transicao_recusada com motivo")
	_checar(fsm.ir_para(1, {"abriu": true}), "transição válida com guarda liberando")
	_checar(ordem == ["entrou_porta", "saiu_porta", "entrou_voz"],
		"ordem ao_sair -> ao_entrar")
	_checar(fsm.historico() == [0, 1], "histórico")
	_checar(not fsm.ir_para(1), "autotransição não declarada recusada")
	_checar(fsm.ir_para(2), "segunda transição declarada")
	fsm.definir_estrito(false)
	_checar(fsm.ir_para(0), "modo livre permite transição não declarada")
	_checar(fsm.tempo_no_estado() >= 0.0, "tempo_no_estado")
	# Solta explicitamente o objeto e os Callables capturados pelo teste.
	var conexoes_fsm: Array = fsm.transicao_recusada.get_connections()
	if not conexoes_fsm.is_empty():
		fsm.transicao_recusada.disconnect(conexoes_fsm[0]["callable"])
	fsm = null
	ordem.clear()
	recusas.clear()


func _testar_eventos() -> void:
	print("[eventos]")
	var bus: Eventos = Eventos.new()
	_checar(bus.definir_evento(&"dano", [TYPE_INT, TYPE_STRING]), "define evento tipado")
	_checar(not bus.definir_evento(&"dano", []), "redefinir evento recusado")
	var recebidos: Array = []
	var ouvinte := func(valor: int, fonte: String) -> void:
		recebidos.append([valor, fonte])
	_checar(bus.assinar(&"dano", ouvinte), "assina")
	_checar(not bus.assinar(&"dano", ouvinte), "assinatura duplicada ignorada")
	_checar(not bus.assinar(&"inexistente", ouvinte), "assinar evento não definido recusado")
	_checar(bus.emitir(&"dano", [7, "queda"]) == 1, "emite e conta ouvintes")
	_checar(recebidos == [[7, "queda"]], "argumentos chegam certos")
	_checar(bus.emitir(&"dano", ["sete", "queda"]) == -1, "tipo errado recusado (-1)")
	_checar(bus.emitir(&"dano", [7]) == -1, "quantidade errada recusada (-1)")
	_checar(bus.emitir(&"inexistente", []) == -1, "evento não definido recusado (-1)")
	_checar(recebidos.size() == 1, "emissão inválida não chama ninguém")
	bus.definir_evento(&"escala", [TYPE_FLOAT])
	var escalas: Array = []
	bus.assinar(&"escala", func(v: float) -> void: escalas.append(v))
	_checar(bus.emitir(&"escala", [1]) == 1 and escalas == [1.0],
		"int aceito onde espera float")
	_checar(bus.assinantes(&"dano") == 1, "contagem de assinantes")
	_checar(bus.desassinar(&"dano", ouvinte), "desassina")
	_checar(bus.emitir(&"dano", [1, "x"]) == 0, "sem ouvintes retorna 0")
	bus.limpar()
	_checar(bus.assinantes(&"escala") == 0, "limpar remove ouvintes")
	# O barramento guarda Callables; limpa e solta tudo ao fim do teste.
	ouvinte = Callable()
	recebidos.clear()
	escalas.clear()
	bus = null


func _testar_salvamento() -> void:
	print("[salvamento]")
	var caminho: String = PASTA + "/save.json"
	Salvamento.apagar(caminho)
	_checar(not Salvamento.existe(caminho), "não existe antes de salvar")
	_checar(not bool(Salvamento.carregar(caminho)["ok"]),
		"carregar ausente retorna ok=false sem crash")
	_checar(Salvamento.salvar(caminho, {"capitulo": 1, "nome": "Marley"}, 1) == OK,
		"salva")
	var r: Dictionary = Salvamento.carregar(caminho)
	_checar(bool(r["ok"]) and r["origem"] == "principal", "roundtrip origem principal")
	_checar(int(r["dados"]["capitulo"]) == 1 and r["dados"]["nome"] == "Marley",
		"roundtrip dados")
	# Segundo save gera backup do primeiro.
	Salvamento.salvar(caminho, {"capitulo": 2}, 1)
	_checar(FileAccess.file_exists(caminho + ".bak"), "backup criado no 2o save")
	# Corrompe o principal: checksum tem que detectar e cair pro backup.
	var f: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	var texto: String = f.get_as_text()
	f.close()
	var fw: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	fw.store_string(texto.replace("capitulo", "capitula"))
	fw.close()
	r = Salvamento.carregar(caminho)
	_checar(bool(r["ok"]) and r["origem"] == "backup"
		and int(r["dados"]["capitulo"]) == 1,
		"corrupção detectada, backup usado")
	# Corrompe também o backup: ok=false, sem crash.
	var fb: FileAccess = FileAccess.open(caminho + ".bak", FileAccess.WRITE)
	fb.store_string("lixo que não é json")
	fb.close()
	_checar(not bool(Salvamento.carregar(caminho)["ok"]),
		"principal+backup corrompidos => ok=false")
	# Versão futura é recusada; migração roda quando versão difere.
	Salvamento.apagar(caminho)
	Salvamento.salvar(caminho, {"v": 1}, 1)
	_checar(not bool(Salvamento.carregar(caminho, 0)["ok"]),
		"versão maior que a suportada recusada")
	r = Salvamento.carregar(caminho, 2,
		func(dados: Dictionary, versao: int) -> Dictionary:
			return {"v": int(dados["v"]) + 10, "de_versao": versao})
	_checar(bool(r["ok"]) and int(r["dados"]["v"]) == 11
		and int(r["dados"]["de_versao"]) == 1, "migrador aplicado")
	Salvamento.apagar(caminho)
	_checar(not Salvamento.existe(caminho), "apagar remove tudo")


func _testar_pool() -> void:
	print("[pool]")
	var contador: Array[int] = [0]
	var pool: Pool = Pool.new(
		func() -> RefCounted:
			contador[0] += 1
			return RefCounted.new(),
		Callable(), Callable(), 2)
	var a: Variant = pool.pegar()
	var b: Variant = pool.pegar()
	_checar(a != b and pool.em_uso() == 2, "pega objetos distintos")
	_checar(pool.devolver(a), "devolve")
	_checar(not pool.devolver(a), "devolução dupla recusada")
	_checar(not pool.devolver(RefCounted.new()), "objeto estranho recusado")
	_checar(not pool.devolver(null), "devolver null recusado")
	var c: Variant = pool.pegar()
	_checar(c == a, "reusa o devolvido em vez de criar")
	_checar(int(pool.estatisticas()["reusos"]) == 1, "estatística de reusos")
	pool.devolver(b)
	pool.devolver(c)
	_checar(pool.disponiveis() == 2, "livres guardados")
	# Capacidade 2: terceiro devolvido é descartado.
	var d: Variant = pool.pegar()
	var e: Variant = pool.pegar()
	var g: Variant = pool.pegar()
	pool.devolver(d)
	pool.devolver(e)
	pool.devolver(g)
	_checar(pool.disponiveis() == 2
		and int(pool.estatisticas()["descartados"]) == 1,
		"excedente da capacidade descartado")
	pool.esvaziar()
	_checar(pool.disponiveis() == 0, "esvaziar descarta livres")
	pool.preaquecer(5)
	_checar(pool.disponiveis() == 2, "preaquecer respeita capacidade")
	pool.esvaziar()  # não deixar os objetos pré-aquecidos vivos ao sair do teste
	pool = null  # a fábrica é Callable e pode manter o escopo do teste vivo


func _testar_validacao() -> void:
	print("[validacao]")
	var dados: Dictionary = {"volume": 2.5, "qualidade": "alta", "fps": true, "nome": 42}
	_checar(Validacao.numero(dados, "volume", 0.8, 0.0, 1.0) == 1.0,
		"numero limita à faixa")
	_checar(Validacao.numero(dados, "ausente", 0.8, 0.0, 1.0) == 0.8,
		"numero ausente usa padrão")
	_checar(Validacao.inteiro(dados, "qualidade", 3, 0, 3) == 3,
		"inteiro com tipo errado usa padrão")
	_checar(Validacao.inteiro({"q": 2.0}, "q", 3, 0, 3) == 2,
		"inteiro aceita float do JSON")
	_checar(Validacao.booleano(dados, "fps", false) == true, "booleano válido")
	_checar(Validacao.booleano({"fps": 1}, "fps", false) == false,
		"booleano não aceita int")
	_checar(Validacao.texto(dados, "nome", "padrao") == "padrao",
		"texto com tipo errado usa padrão")
	var no: Node = Node.new()
	no.name = "Filho"
	var pai: Node = Node.new()
	pai.add_child(no)
	_checar(Validacao.filho(pai, &"Filho") == no, "filho encontra")
	_checar(Validacao.filho(pai, &"NaoExiste") == null, "filho ausente retorna null")
	_checar(Validacao.no_valido(no), "no_valido true")
	no.queue_free()
	_checar(not Validacao.no_valido(no), "no_valido false na fila de liberação")
	pai.free()
	# Leitores novos (Frente O): vetor3/dicionario/lista/propriedade.
	_checar(Validacao.vetor3({"p": Vector3(1, 2, 3)}, "p",
		Vector3.ZERO) == Vector3(1, 2, 3), "vetor3 válido")
	_checar(Validacao.vetor3({"p": "longe"}, "p", Vector3(9, 0, 0))
		== Vector3(9, 0, 0), "vetor3 tipo errado usa padrão")
	_checar(Validacao.dicionario({"s": {"hp": 5}}, "s") == {"hp": 5},
		"dicionario válido")
	_checar(Validacao.dicionario({"s": 7}, "s").is_empty(),
		"dicionario tipo errado retorna {}")
	_checar(Validacao.lista({"e": ["a"]}, "e") == ["a"], "lista válida")
	_checar(Validacao.lista({"e": "a"}, "e").is_empty(),
		"lista tipo errado retorna []")
	var alvo: Node3D = Node3D.new()
	alvo.set_meta("x", 1)
	_checar(Validacao.propriedade_bool(alvo, &"visible", false),
		"propriedade_bool lê bool real")
	_checar(not Validacao.propriedade_bool(alvo, &"nao_existe", false),
		"propriedade_bool ausente usa padrão")
	_checar(Validacao.propriedade_objeto(alvo, &"nao_existe") == null,
		"propriedade_objeto ausente retorna null")
	alvo.free()


func _testar_configuracoes() -> void:
	print("[configuracoes]")
	var caminho_novo: String = PASTA + "/config.json"
	var caminho_legado: String = PASTA + "/config.cfg"
	Salvamento.apagar(caminho_novo)
	if FileAccess.file_exists(caminho_legado):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_legado))
	# Roundtrip pelo formato novo.
	var cfg: Node = Configuracoes.new()
	cfg.caminho_arquivo = caminho_novo
	cfg.caminho_legado = caminho_legado
	cfg.carregar()
	_checar(cfg.qualidade == 3 and is_equal_approx(cfg.volume, 0.8),
		"sem arquivo usa padrões")
	cfg.volume = 0.35
	cfg.qualidade = 2
	cfg.dificuldade = 0
	cfg.mostrar_fps = true
	cfg.salvar()
	_checar(FileAccess.file_exists(caminho_novo), "salvar cria arquivo novo")
	var cfg2: Node = Configuracoes.new()
	cfg2.caminho_arquivo = caminho_novo
	cfg2.caminho_legado = caminho_legado
	cfg2.carregar()
	_checar(is_equal_approx(cfg2.volume, 0.35) and cfg2.qualidade == 2
		and cfg2.dificuldade == 0 and cfg2.mostrar_fps,
		"roundtrip carrega o que salvou")
	_checar(cfg2.nivel_atual() == 2 and is_equal_approx(cfg2.escala_atual(), 1.0),
		"API nivel_atual/escala_atual intacta")
	# Valores fora da faixa/tipo errado no arquivo não quebram a leitura.
	Salvamento.salvar(caminho_novo,
		{"volume": 9.0, "qualidade": "alta", "sensibilidade": -1.0}, 1)
	var cfg3: Node = Configuracoes.new()
	cfg3.caminho_arquivo = caminho_novo
	cfg3.caminho_legado = caminho_legado
	cfg3.carregar()
	_checar(cfg3.volume == 1.0 and cfg3.qualidade == 3
		and is_equal_approx(cfg3.sensibilidade, 0.001),
		"valores inválidos limitados/padrão")
	# Migração do formato antigo (ConfigFile) pro novo.
	Salvamento.apagar(caminho_novo)
	var legado := ConfigFile.new()
	legado.set_value("opcoes", "volume", 0.5)
	legado.set_value("opcoes", "qualidade", 1)
	legado.save(caminho_legado)
	var cfg4: Node = Configuracoes.new()
	cfg4.caminho_arquivo = caminho_novo
	cfg4.caminho_legado = caminho_legado
	cfg4.carregar()
	_checar(is_equal_approx(cfg4.volume, 0.5) and cfg4.qualidade == 1,
		"migra opções do formato antigo")
	_checar(FileAccess.file_exists(caminho_novo),
		"migração grava no formato novo")
	# Barramento tipado espelhando qualidade_mudou existe e valida.
	_checar(cfg4.eventos.tem_evento(&"qualidade_mudou"),
		"eventos. qualidade_mudou definido")
	_checar(cfg4.eventos.emitir(&"qualidade_mudou", ["alta"]) == -1,
		"eventos valida tipo do nível")
	for instancia: Node in [cfg, cfg2, cfg3, cfg4]:
		instancia.free()
	Salvamento.apagar(caminho_novo)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_legado))


## Extremos (Frente AF): save truncado/tipos errados/backup bom
## preservado, abuso de pool/eventos/FSM, NaN na validação.
func _testar_extremos() -> void:
	print("[extremos]")
	var caminho: String = PASTA + "/extremo.json"
	Salvamento.apagar(caminho)
	# Arquivo truncado no meio do JSON: cai pro backup, sem crash.
	Salvamento.salvar(caminho, {"v": 1}, 1)
	Salvamento.salvar(caminho, {"v": 2}, 1)
	var f: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	var texto: String = f.get_as_text()
	f.close()
	var fw: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	fw.store_string(texto.substr(0, texto.length() / 2))
	fw.close()
	var r: Dictionary = Salvamento.carregar(caminho)
	_checar(bool(r["ok"]) and r["origem"] == "backup"
		and int(r["dados"]["v"]) == 1,
		"principal truncado cai pro backup")
	# Salvar por cima do principal corrompido NÃO destrói o backup bom.
	Salvamento.salvar(caminho, {"v": 3}, 1)
	r = Salvamento.carregar(caminho)
	_checar(bool(r["ok"]) and int(r["dados"]["v"]) == 3,
		"save novo sobre principal corrompido grava")
	var fb: FileAccess = FileAccess.open(caminho + ".bak", FileAccess.READ)
	var texto_bak: String = fb.get_as_text()
	fb.close()
	_checar(texto_bak.contains("checksum"),
		"backup anterior preservado (não virou o arquivo corrompido)")
	# Envelopes com tipos errados: tudo recusa sem crash.
	for lixo: String in ["", "null", "[]", "42", "\"texto\"",
			"{\"versao\": \"um\", \"dados\": \"{}\", \"checksum\": \"x\"}",
			"{\"versao\": 1, \"dados\": {\"v\": 1}, \"checksum\": \"x\"}",
			"{\"versao\": -3, \"dados\": \"{}\", \"checksum\": \"x\"}"]:
		var fl: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
		fl.store_string(lixo)
		fl.close()
		Salvamento.apagar(caminho + ".bak")
		_checar(not bool(Salvamento.carregar(caminho)["ok"]),
			"envelope inválido recusado: %s" % lixo.substr(0, 24))
	# Payload que não é Dictionary mesmo com checksum certo.
	var payload: String = "[1,2,3]"
	var envelope: String = JSON.stringify({"versao": 1,
		"checksum": payload.sha256_text(), "dados": payload})
	var fp: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	fp.store_string(envelope)
	fp.close()
	_checar(not bool(Salvamento.carregar(caminho)["ok"]),
		"payload não-Dictionary recusado")
	# Versão futura no principal com backup válido: usa o backup.
	Salvamento.apagar(caminho)
	Salvamento.salvar(caminho, {"v": 1}, 1)
	Salvamento.salvar(caminho, {"v": 99}, 99)
	r = Salvamento.carregar(caminho, 1)
	_checar(bool(r["ok"]) and r["origem"] == "backup"
		and int(r["dados"]["v"]) == 1,
		"versão futura cai pro backup suportado")
	# Salvar com versão inválida/caminho impossível: erro, sem crash,
	# e o save anterior fica intacto.
	_checar(Salvamento.salvar(caminho, {"v": 5}, 0)
		== ERR_INVALID_PARAMETER, "salvar versão 0 recusado")
	_checar(Salvamento.salvar(PASTA + "/sem/pasta/save.json",
		{"v": 5}, 1) != OK, "salvar em pasta inexistente retorna erro")
	_checar(Salvamento.salvar("", {"v": 5}, 1) == ERR_INVALID_PARAMETER,
		"salvar caminho vazio recusado")
	# .tmp órfão nunca é tratado como save.
	Salvamento.apagar(caminho)
	var ft: FileAccess = FileAccess.open(caminho + ".tmp", FileAccess.WRITE)
	ft.store_string(envelope)
	ft.close()
	_checar(not Salvamento.existe(caminho)
		and not bool(Salvamento.carregar(caminho)["ok"]),
		"temporário órfão ignorado")
	Salvamento.apagar(caminho)
	# Migrador que devolve lixo mantém os dados originais.
	Salvamento.salvar(caminho, {"v": 7}, 1)
	r = Salvamento.carregar(caminho, 2,
		func(_d: Dictionary, _v: int) -> Variant: return "lixo")
	_checar(bool(r["ok"]) and int(r["dados"]["v"]) == 7,
		"migrador inválido não perde os dados")
	Salvamento.apagar(caminho)

	# Validação: NaN/INF/faixa invertida/objeto liberado.
	_checar(Validacao.numero({"x": NAN}, "x", 0.8, 0.0, 1.0) == 0.8,
		"numero NaN cai no padrão")
	_checar(Validacao.numero({"x": INF}, "x", 0.8, 0.0, 1.0) == 1.0,
		"numero INF limita no teto")
	_checar(Validacao.numero({"x": 0.5}, "x", 0.8, 1.0, 0.0) == 0.5,
		"numero com faixa invertida não quebra")
	_checar(Validacao.inteiro({"x": 1e30}, "x", 3, 0, 10) == 10,
		"inteiro gigante limita antes de converter")
	_checar(Validacao.inteiro({"x": NAN}, "x", 3, 0, 10) == 3,
		"inteiro NaN cai no padrão")
	_checar(Validacao.delta_seguro(NAN) == 0.0
		and Validacao.delta_seguro(-1.0) == 0.0
		and Validacao.delta_seguro(0.016) == 0.016,
		"delta_seguro saneia frame quebrado")
	var morto: Node = Node.new()
	morto.free()
	_checar(not Validacao.propriedade_bool(morto, &"visible", false)
		and Validacao.propriedade_objeto(morto, &"visible") == null,
		"propriedade_* em objeto liberado usa padrão")

	# Eventos sob abuso: esquema lixo, ouvinte que se desassina,
	# ouvinte novo durante emissão, recursão, ouvinte liberado.
	var bus: Eventos = Eventos.new()
	_checar(not bus.definir_evento(&"lixo", [999])
		and not bus.definir_evento(&"lixo2", ["int"])
		and not bus.definir_evento(&"lixo3", [-1]),
		"esquema de tipos inválido recusado na declaração")
	bus.definir_evento(&"ping", [])
	var contagem: Array[int] = [0]
	var suporte: Array = [Callable()]
	suporte[0] = func() -> void:
		contagem[0] += 1
		bus.desassinar(&"ping", suporte[0])
	bus.assinar(&"ping", suporte[0])
	bus.emitir(&"ping", [])
	bus.emitir(&"ping", [])
	_checar(contagem[0] == 1, "ouvinte que se desassina roda uma vez")
	var tardio: Array[int] = [0]
	var assina_tardio: Callable = func() -> void:
		bus.assinar(&"ping", func() -> void: tardio[0] += 1)
	bus.assinar(&"ping", assina_tardio)
	bus.emitir(&"ping", [])
	_checar(tardio[0] == 0,
		"ouvinte assinado durante emissão espera a próxima")
	bus.limpar()
	var recursao: Array[int] = [0]
	var recursivo: Callable
	recursivo = func() -> void:
		recursao[0] += 1
		bus.emitir(&"ping", [])
	bus.assinar(&"ping", recursivo)
	bus.emitir(&"ping", [])
	_checar(recursao[0] == Eventos.PROFUNDIDADE_MAX,
		"emissão recursiva para no teto, sem stack overflow")
	bus.limpar()
	var no_ouvinte: Node = Node.new()
	bus.assinar(&"ping", Callable(no_ouvinte, "queue_free"))
	no_ouvinte.free()
	_checar(bus.emitir(&"ping", []) == 0 and bus.assinantes(&"ping") == 0,
		"ouvinte liberado é descartado na emissão")

	# Pool sob abuso: capacidade 0, preaquecer negativo, objeto
	# liberado guardado, fábrica devolvendo a mesma instância.
	var pool0: Pool = Pool.new(func() -> RefCounted: return RefCounted.new(),
		Callable(), Callable(), 0)
	var obj0: Variant = pool0.pegar()
	_checar(pool0.devolver(obj0) and pool0.disponiveis() == 0,
		"capacidade 0 descarta na devolução")
	pool0.preaquecer(-5)
	_checar(pool0.disponiveis() == 0, "preaquecer negativo é no-op")
	var criados_no: Array[int] = [0]
	var pool_no: Pool = Pool.new(
		func() -> Node:
			criados_no[0] += 1
			return Node.new(),
		Callable(), Callable(), 4)
	var no1: Variant = pool_no.pegar()
	pool_no.devolver(no1)
	(no1 as Node).free()
	var no2: Variant = pool_no.pegar()
	_checar(no2 != null and is_instance_valid(no2) and criados_no[0] == 2,
		"livre liberado por fora não é reentregue")
	pool_no.devolver(no2)
	pool_no.esvaziar()
	(no2 as Node).free()
	var unico: RefCounted = RefCounted.new()
	var pool_dup: Pool = Pool.new(func() -> RefCounted: return unico)
	var primeiro: Variant = pool_dup.pegar()
	_checar(primeiro == unico and pool_dup.pegar() == null,
		"fábrica devolvendo instância em uso é recusada")

	# FSM sob abuso: id sentinela, guarda não-bool, histórico limitado,
	# transição encadeada de dentro do ao_entrar.
	var fsm: MaquinaEstados = MaquinaEstados.new()
	_checar(not fsm.registrar_estado(MaquinaEstados.SEM_ESTADO, "nulo"),
		"registrar SEM_ESTADO recusado")
	fsm.registrar_estado(0, "a")
	fsm.registrar_estado(1, "b")
	fsm.permitir(0, 1, func(_d: int, _p: int, _c: Dictionary) -> Variant:
		return "sim")
	fsm.iniciar(0)
	_checar(not fsm.ir_para(1), "guarda não-bool veta (só true libera)")
	fsm.permitir(0, 1)
	fsm.permitir(1, 0)
	for i: int in 40:
		fsm.ir_para(1 if fsm.atual() == 0 else 0)
	_checar(fsm.historico().size() == 32, "histórico limitado a 32")
	var fsm2: MaquinaEstados = MaquinaEstados.new()
	fsm2.registrar_estado(0, "inicio")
	fsm2.registrar_estado(1, "meio",
		func(_d: int, _p: int, _c: Dictionary) -> void: fsm2.ir_para(2))
	fsm2.registrar_estado(2, "fim")
	fsm2.permitir(0, 1)
	fsm2.permitir(1, 2)
	fsm2.iniciar(0)
	_checar(fsm2.ir_para(1) and fsm2.atual() == 2,
		"transição encadeada no ao_entrar termina no estado certo")
