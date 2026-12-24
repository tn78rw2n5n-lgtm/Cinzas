extends Node
## QA Frente AV — preservação/restauração de save+config pros harnesses.
##
## Problema: os cenários de QA apagam/criam checkpoint e mexem nas
## opções de verdade (é o que eles testam), mas rodam no mesmo
## user:// do jogador. Antes só os cenários novos da Frente AJ
## preservavam progresso.json+Config; os antigos da Frente Q (menu/
## audio/playthrough/restore/morte/reinicio/continuar/novo) e o
## qa_kaick comiam o save real de quem rodava.
##
## Uso (primeira linha do _ready do harness, antes de qualquer
## cenário tocar em user://):
##   const Preservacao := preload(
##       "res://docs/ferramentas/qa_preservacao.gd")
##   var _guarda: Node = Preservacao.iniciar(get_tree(), "meu_qa")
##   ... roda o cenário ...
##   _guarda.call("encerrar")  # restaura bytes+Config e se libera
##
## Como funciona:
## - Snapshot dos BYTES CRUS de progresso.json (+.bak/.tmp),
##   configuracoes.json (+.bak/.tmp), configuracoes.cfg (legado),
##   qa_config.json (+.bak/.tmp), marcador da Frente Q e dos
##   caminhos atuais do Config (caminho_arquivo/caminho_legado),
##   incluindo AUSÊNCIA (arquivo que não existia volta a não existir).
## - Snapshot do Config em memória inteiro (opções + estado interno
##   da Automática/cache de salvar): restaurar só o arquivo deixaria
##   o autoload com valores do cenário e o próximo salvar() do jogo
##   regravaria por cima do arquivo restaurado.
## - A guarda é filha da RAIZ da árvore, não da cena atual: sobrevive
##   a reload_current_scene (morte/reinicio — a fase 2 chama iniciar
##   de novo, recebe a MESMA guarda e o snapshot continua sendo o
##   original) e a change_scene_to_file (continuar/novo — a guarda
##   confere a troca, restaura e encerra; ver armar_troca).
## - Restauração mesmo em falha: encerrar() no caminho normal,
##   _exit_tree() se o processo encerrar sem encerrar (quit-after,
##   quit de emergência) e o chamador continua após SCRIPT ERROR no
##   cenário (erro aborta a função do cenário, não o _ready que
##   aguarda), então o encerrar() dele ainda roda.
## - Kill/crash (nem _exit_tree roda): o snapshot também vai pra um
##   sidecar em user://qa_preservacao_av/ (cópias cruas + manifesto).
##   Na próxima abertura de harness, sidecar presente é restaurado
##   antes de preservar de novo. (Não dá pra distinguir órfão de
##   rodada concorrente no mesmo user:// — OS.is_process_running
##   só enxerga processos filhos; rodada concorrente no mesmo HOME
##   é justamente o uso não suportado abaixo.)
##
## Limites honestos:
## - HOME isolado continua sendo a proteção de verdade e o
##   recomendado pra qualquer rodada de QA:
##     HOME=$(mktemp -d) godot --headless --path . \
##         res://docs/ferramentas/qa_playthrough.tscn -- --cenario=bateria
##   Com HOME próprio, user:// nasce vazio e nem o save nem as
##   opções reais entram na história. A preservação aqui é a rede
##   pra quem roda sem isolar.
## - Duas rodadas ao mesmo tempo no MESMO user:// continuam se
##   atropelando (uma apaga o checkpoint que a outra está testando);
##   preservação não é lock. Uma rodada por HOME, ou HOME por rodada.
## - O autoload Config carrega/migra as opções ANTES do _ready do
##   harness: se só existia o configuracoes.cfg legado, a migração
##   já criou o configuracoes.json quando o snapshot é tirado. O
##   snapshot preserva esse estado pós-migração (o .cfg volta byte a
##   byte); desfazer a migração em si não está ao alcance do harness.

const NOME_GUARDA: String = "QaPreservacaoAV"
const PASTA_SIDECAR: String = "user://qa_preservacao_av"
const MANIFESTO: String = PASTA_SIDECAR + "/manifesto.json"
const Salvamento := preload("res://scripts/core/salvamento.gd")

## Bases com trio principal/.bak/.tmp (formato core/salvamento.gd).
const BASES_TRIO: Array[String] = [
	"user://progresso.json",
	"user://configuracoes.json",
	"user://qa_config.json",
]
## Arquivos avulsos (sem trio): legado do Config e marcador Q.
const AVULSOS: Array[String] = [
	"user://configuracoes.cfg",
	"user://qa_frente_q_marcador.txt",
]
## Campos do Config no snapshot: opções + internos. Fora da lista só
## _ouvintes_ultima_emissao (refs a objetos; restaurado como [] pra
## forçar reemissão de sincronização no próximo aplicar_qualidade).
const CAMPOS_CONFIG: Array[String] = [
	"sensibilidade", "volume", "dificuldade", "qualidade",
	"mostrar_fps", "legenda_tamanho", "legenda_fundo", "vibracao",
	"caminho_arquivo", "caminho_legado",
	"_nivel_auto", "_escala_auto", "_tempo_avaliacao", "_soma_delta",
	"_amostras", "_maior_delta_amostra", "_avaliacoes_com_folga",
	"_qualidade_anterior", "_ultimo_nivel_emitido",
	"_ultimo_salvo", "_ultimo_caminho_salvo", "_dados_extras",
	"_caminho_versao_futura", "_avisou_versao_futura",
]

var _rotulo: String = ""
var _arquivos: Dictionary = {}  # caminho -> PackedByteArray ou null
var _config: Dictionary = {}
var _snapshot_pronto: bool = false
var _encerrado: bool = false
var _sidecar_proprio: bool = false
# Verificação de troca de cena (continuar/novo): a guarda sobrevive
# à troca e conclui o cenário que o harness não pode concluir.
var _troca_cenario: String = ""
var _troca_ok: int = 0
var _troca_falha: int = 0
var _troca_prazo_msec: int = 0
var _troca_frames_apos: int = 0
var _troca_cena_vista: String = ""


## Ponto de entrada. Se já existe guarda na raiz (reload de morte/
## reinicio), devolve a existente SEM tirar snapshot novo — o
## original é o que tem que voltar no fim da fase 2.
static func iniciar(arvore: SceneTree, rotulo: String) -> Node:
	var existente: Node = arvore.root.get_node_or_null(NOME_GUARDA)
	if existente != null:
		print("QA_PRESERVACAO guarda existente reaproveitada (",
			rotulo, "): snapshot original mantido")
		return existente
	var guarda: Node = (load(
		"res://docs/ferramentas/qa_preservacao.gd") as GDScript).new()
	guarda.name = NOME_GUARDA
	guarda.process_mode = Node.PROCESS_MODE_ALWAYS
	# Diferido sempre: no _ready da cena inicial a raiz está "busy
	# setting up children" e o add_child direto falha com ERROR
	# (a guarda ficava fora da árvore e sumia no primeiro reload
	# — medido em morte/reinicio). Entra no fim do frame, antes
	# de qualquer reload/troca; o snapshot abaixo é síncrono de
	# qualquer jeito, antes do cenário rodar.
	arvore.root.add_child.call_deferred(guarda)
	guarda.call("_comecar", arvore, rotulo)
	return guarda


func _comecar(arvore: SceneTree, rotulo: String) -> void:
	_rotulo = rotulo
	_recuperar_orfao(arvore)
	_tirar_snapshot(arvore)
	_gravar_sidecar()
	var presentes: int = 0
	for caminho: String in _arquivos:
		if _arquivos[caminho] != null:
			presentes += 1
	print("QA_PRESERVACAO snapshot (", rotulo, "): ", _arquivos.size(),
		" arquivos vigiados (", presentes, " presentes, ",
		_arquivos.size() - presentes, " ausentes) + Config em memória")


## Sidecar de rodada que morreu sem restaurar (kill/crash): devolve
## os bytes originais antes de qualquer cenário novo tocar neles.
func _recuperar_orfao(arvore: SceneTree) -> void:
	if not FileAccess.file_exists(MANIFESTO):
		return
	var manifesto: Dictionary = _ler_manifesto()
	if manifesto.is_empty():
		print("QA_PRESERVACAO AVISO: sidecar ilegível em ",
			PASTA_SIDECAR, " (ignorado; confira manualmente)")
		return
	_arquivos = _arquivos_do_manifesto(manifesto)
	_config = (manifesto.get("config", {}) as Dictionary).duplicate(true)
	_snapshot_pronto = true
	print("QA_PRESERVACAO recuperando snapshot órfão de '",
		String(manifesto.get("rotulo", "?")),
		"' (rodada anterior não restaurou)")
	_restaurar(arvore, true)
	_apagar_sidecar()
	_arquivos.clear()
	_config.clear()
	_snapshot_pronto = false


func _tirar_snapshot(arvore: SceneTree) -> void:
	_arquivos.clear()
	var caminhos: Array[String] = []
	for base: String in BASES_TRIO:
		for sufixo: String in ["", ".bak", ".tmp"]:
			caminhos.append(base + sufixo)
	for avulso: String in AVULSOS:
		caminhos.append(avulso)
	var config_no: Node = _no_config(arvore)
	if config_no != null:
		# Caminhos efetivos do Config (teste pode ter redirecionado).
		var atual: String = String(config_no.get("caminho_arquivo"))
		for sufixo: String in ["", ".bak", ".tmp"]:
			if not caminhos.has(atual + sufixo):
				caminhos.append(atual + sufixo)
		var legado: String = String(config_no.get("caminho_legado"))
		if not caminhos.has(legado):
			caminhos.append(legado)
		_config.clear()
		for campo: String in CAMPOS_CONFIG:
			_config[campo] = _duplicar(config_no.get(campo))
	for caminho: String in caminhos:
		_arquivos[caminho] = FileAccess.get_file_as_bytes(caminho) \
			if FileAccess.file_exists(caminho) else null
	_snapshot_pronto = true


## Restaura arquivos+Config mantendo a guarda armada (bateria entre
## cenários: cada cenário parte do estado original, como rodando
## sozinho). Não apaga o sidecar nem encerra.
func restaurar_estado() -> void:
	if _snapshot_pronto and not _encerrado:
		_restaurar(get_tree(), true)


## Restauração final + limpeza do sidecar + libera a guarda.
## Idempotente: _exit_tree depois disto é no-op.
func encerrar() -> void:
	if _encerrado:
		return
	_encerrado = true
	if _snapshot_pronto:
		_restaurar(get_tree(), true)
		print("QA_PRESERVACAO restaurado (", _rotulo,
			"): save/config de volta ao estado anterior à rodada")
	if _sidecar_proprio:
		_apagar_sidecar()
		_sidecar_proprio = false
	# Cenário síncrono (audio) pode encerrar antes do add_child
	# diferido entrar: queue_free vale dentro e fora da árvore
	# (free() direto aqui daria "object is locked", pois encerrar
	# é chamado via call()).
	queue_free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _snapshot_pronto \
			and not _encerrado:
		# Guarda liberada sem encerrar/_exit_tree (ex.: teardown de
		# cena que a levou junto): o sidecar fica pra recuperação
		# na próxima abertura do harness.
		print("QA_PRESERVACAO AVISO: guarda liberada sem restaurar (",
			_rotulo, "); sidecar mantido pra recuperação")


func _exit_tree() -> void:
	# Processo encerrando sem encerrar() (quit-after, quit de
	# emergência, troca de cena que nunca concluiu): última chance.
	if _encerrado or not _snapshot_pronto:
		return
	_encerrado = true
	if _troca_cenario != "":
		print("QA_Q RESULTADO (troca ", _troca_cenario,
			", encerrado de fora): ", _troca_ok, " passaram, ",
			_troca_falha, " falharam")
	_restaurar(get_tree(), false)
	print("QA_PRESERVACAO restaurado no encerramento (", _rotulo, ")")
	if _sidecar_proprio:
		_apagar_sidecar()
		_sidecar_proprio = false


func _restaurar(arvore: SceneTree, aplicar: bool) -> void:
	for caminho: String in _arquivos:
		var bytes: Variant = _arquivos[caminho]
		if bytes == null:
			if FileAccess.file_exists(caminho):
				DirAccess.remove_absolute(
					ProjectSettings.globalize_path(caminho))
		else:
			_escrever_bytes(caminho, bytes as PackedByteArray)
			# Conferência: restaurar errado em silêncio é pior que
			# não restaurar (o jogador confiaria num save trocado).
			if FileAccess.get_file_as_bytes(caminho) != bytes:
				print("QA_PRESERVACAO AVISO: ", caminho,
					" não voltou byte a byte")
	var config_no: Node = _no_config(arvore)
	if config_no == null or _config.is_empty():
		return
	for campo: String in _config:
		config_no.set(campo, _duplicar(_config[campo]))
	if config_no.get("_ouvintes_ultima_emissao") != null:
		config_no.set("_ouvintes_ultima_emissao", [])
	if aplicar:
		if config_no.has_method("aplicar_volume"):
			config_no.call("aplicar_volume")
		if config_no.has_method("aplicar_qualidade"):
			config_no.call("aplicar_qualidade")


# ------------------------------------------------------- troca de cena
## continuar/novo: o harness aperta o botão e a cena troca pro
## gameplay (ele é liberado no caminho, sem poder imprimir resultado
## nem restaurar). A guarda espera a cena Gameplay assentar, confere
## o estado do save que a troca devia produzir, imprime o RESULTADO,
## restaura o estado original e encerra com exit coerente — sem
## depender de --quit-after (que continua valendo como segurança:
## se ele disparar antes, _exit_tree restaura do mesmo jeito).
func armar_troca(cenario: String, ok_count: int, falha_count: int) -> void:
	_troca_cenario = cenario
	_troca_ok = ok_count
	_troca_falha = falha_count
	_troca_prazo_msec = Time.get_ticks_msec() + 300000
	_troca_frames_apos = 0
	_troca_cena_vista = ""
	# O harness roda com time_scale 10 pros passos manuais; com a
	# cena trocada quem processa é o gameplay de verdade, e a 10x
	# cada frame real custa uma eternidade no headless. Troca se
	# confere em tempo real.
	Engine.time_scale = 1.0


func troca_armada() -> bool:
	return _troca_cenario != ""


func _process(_delta: float) -> void:
	if _troca_cenario == "" or _encerrado:
		return
	var cena: Node = get_tree().current_scene
	var nome_cena: String = cena.name if cena != null else "<null>"
	if nome_cena != _troca_cena_vista:
		_troca_cena_vista = nome_cena
		print("QA_PRESERVACAO troca ", _troca_cenario,
			": cena atual = ", nome_cena)
	if cena != null and cena.name == "Gameplay":
		_troca_frames_apos += 1
		# Build+restore do gameplay são síncronos no _ready: cena
		# Gameplay no ar por alguns frames já prova a troca e o
		# checkpoint retomado. Poucos frames de propósito — cada
		# frame real do gameplay no headless é caro (mundo/IA/áudio
		# simulando), esperar dezenas vira minutos sob contenção.
		if _troca_frames_apos >= 5:
			_concluir_troca(true)
	elif Time.get_ticks_msec() > _troca_prazo_msec:
		_concluir_troca(false)


func _concluir_troca(trocou: bool) -> void:
	var cenario: String = _troca_cenario
	_troca_cenario = ""
	if trocou:
		_troca_ok += 1
		print("  ok  troca ", cenario, ": cena Gameplay no ar")
	else:
		_troca_falha += 1
		print("  FALHOU  troca ", cenario,
			": cena não virou Gameplay em 300s")
	if trocou and cenario == "continuar":
		var r: Dictionary = Salvamento.carregar(
			"user://progresso.json", 1)
		var etapa: int = int((r.get("dados", {}) as Dictionary)
			.get("etapa", -1)) if bool(r.get("ok", false)) else -1
		if etapa == 12:  # ROTA, o checkpoint que o cenário gravou
			_troca_ok += 1
			print("  ok  troca continuar: checkpoint ROTA retomado")
		else:
			_troca_falha += 1
			print("  FALHOU  troca continuar: save etapa=", etapa,
				" (esperado ROTA=12)")
	elif trocou and cenario == "novo":
		if not FileAccess.file_exists("user://progresso.json"):
			_troca_ok += 1
			print("  ok  troca novo: progresso apagado, jogo novo")
		else:
			_troca_falha += 1
			print("  FALHOU  troca novo: progresso continua existindo")
	print("QA_Q RESULTADO: ", _troca_ok, " passaram, ", _troca_falha,
		" falharam")
	var codigo: int = 1 if _troca_falha > 0 else 0
	encerrar()
	get_tree().quit(codigo)


# -------------------------------------------------------------- sidecar
func _gravar_sidecar() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(PASTA_SIDECAR))
	var mapa: Dictionary = {}
	var indice: int = 0
	for caminho: String in _arquivos:
		if _arquivos[caminho] == null:
			mapa[caminho] = null
		else:
			var copia: String = "copia_%d.bin" % indice
			indice += 1
			_escrever_bytes(PASTA_SIDECAR + "/" + copia,
				_arquivos[caminho] as PackedByteArray)
			mapa[caminho] = copia
	var manifesto_novo: Dictionary = {
		"pid": OS.get_process_id(),
		"rotulo": _rotulo,
		"arquivos": mapa,
		"config": _config,
	}
	# Manifesto por último (via .tmp+rename): sidecar sem manifesto é
	# escrita interrompida e a recuperação o ignora, em vez de
	# restaurar um snapshot pela metade.
	var tmp: String = MANIFESTO + ".tmp"
	_escrever_bytes(tmp, JSON.stringify(manifesto_novo).to_utf8_buffer())
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(MANIFESTO))
	_sidecar_proprio = true


func _ler_manifesto() -> Dictionary:
	if not FileAccess.file_exists(MANIFESTO):
		return {}
	var texto: String = FileAccess.get_file_as_string(MANIFESTO)
	var dados: Variant = JSON.parse_string(texto)
	return dados as Dictionary if typeof(dados) == TYPE_DICTIONARY else {}


func _arquivos_do_manifesto(manifesto: Dictionary) -> Dictionary:
	var arquivos: Dictionary = {}
	var mapa: Dictionary = manifesto.get("arquivos", {})
	for caminho: String in mapa:
		var copia: Variant = mapa[caminho]
		if copia == null:
			arquivos[caminho] = null
		else:
			var caminho_copia: String = PASTA_SIDECAR + "/" \
				+ String(copia)
			arquivos[caminho] = FileAccess.get_file_as_bytes(
				caminho_copia) \
				if FileAccess.file_exists(caminho_copia) else null
	return arquivos


func _apagar_sidecar() -> void:
	var pasta: DirAccess = DirAccess.open(PASTA_SIDECAR)
	if pasta == null:
		return
	for nome: String in pasta.get_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(
			PASTA_SIDECAR + "/" + nome))
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(PASTA_SIDECAR))


# ------------------------------------------------------------ utilidades
func _no_config(arvore: SceneTree) -> Node:
	if arvore == null or arvore.root == null:
		return null
	return arvore.root.get_node_or_null("Config")


func _duplicar(valor: Variant) -> Variant:
	if typeof(valor) == TYPE_DICTIONARY:
		return (valor as Dictionary).duplicate(true)
	if typeof(valor) == TYPE_ARRAY:
		return (valor as Array).duplicate(true)
	return valor


func _escrever_bytes(caminho: String, bytes: PackedByteArray) -> void:
	var pasta: String = caminho.get_base_dir()
	if pasta != "" and pasta != "user://":
		DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(pasta))
	var f: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		print("QA_PRESERVACAO AVISO: não abriu ", caminho,
			" pra escrever (erro ", FileAccess.get_open_error(), ")")
		return
	f.store_buffer(bytes)
	f.close()
