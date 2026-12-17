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
	var fsm: RefCounted = MaquinaEstados.new()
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


func _testar_eventos() -> void:
	print("[eventos]")
	var bus: RefCounted = Eventos.new()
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
	var pool: RefCounted = Pool.new(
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
