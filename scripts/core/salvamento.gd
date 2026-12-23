extends RefCounted
## Salvamento confiável em disco (JSON com versão + checksum + backup).
##
## Uso típico:
##   const Salvamento := preload("res://scripts/core/salvamento.gd")
##   Salvamento.salvar("user://progresso.json", {"capitulo": 1}, 1)
##   var r: Dictionary = Salvamento.carregar("user://progresso.json")
##   if r["ok"]:
##       var dados: Dictionary = r["dados"]
##
## Garantias:
## - Escrita atômica: grava em "<caminho>.tmp", fecha, e só então renomeia
##   por cima do arquivo principal. Queda de energia no meio da escrita
##   nunca deixa o principal truncado.
## - Backup: antes de substituir, o principal anterior vira
##   "<caminho>.bak". Se o principal estiver corrompido na leitura
##   (checksum não bate, JSON inválido, versão futura), o backup é
##   tentado automaticamente.
## - Checksum SHA-256 do payload: corrupção silenciosa é detectada, não
##   vira "estado estranho" dentro do jogo.
## - Versão do formato dentro do envelope, com gancho de migração.
##
## Limites honestos: os dados precisam ser serializáveis em JSON
## (Dictionary/Array/String/números/bool/null; chaves String). Números
## inteiros voltam do JSON como float — quem lê deve converter com
## int()/float() ou usar core/validacao.gd. Não é criptografia: checksum
## detecta corrupção acidental, não adulteração deliberada.

## Versão padrão do envelope quando o chamador não informa a sua.
const VERSAO_ATUAL: int = 1

const Validacao := preload("res://scripts/core/validacao.gd")

const _SUFIXO_TMP: String = ".tmp"
const _SUFIXO_BAK: String = ".bak"
const _SUFIXO_BAK2: String = ".bak2"  # segunda geracao de backup
const _TETO_LEITURA_BYTES: int = 8 * 1024 * 1024


## Salva [param dados] em [param caminho] (ex.: "user://progresso.json").
## [param versao] é a versão do FORMATO dos dados do chamador (suba quando
## mudar o significado dos campos; migre na leitura). Retorna OK ou o
## primeiro Error encontrado; em erro, o arquivo anterior fica intacto.
static func salvar(caminho: String, dados: Dictionary, versao: int = VERSAO_ATUAL) -> Error:
	return salvar_com_metadados(caminho, dados, versao, {})


## Como salvar(), com metadados de apresentacao no envelope (fora do
## payload/checksum dos dados): rotulo do checkpoint, capitulo,
## tempo jogado, caminho da miniatura (thumbnail) etc. — pra tela de
## "continuar" listar saves sem desserializar o estado inteiro.
## Metadados nao-serializaveis ou gigantes sao recusados (mesma
## regra dos dados); teto de 32 chaves/4 KB de JSON.
static func salvar_com_metadados(caminho: String, dados: Dictionary,
		versao: int, metadados: Dictionary) -> Error:
	if caminho.is_empty() or versao <= 0:
		# Versão <= 0 seria recusada pela própria leitura: gravar um
		# save que nunca carrega é pior que recusar na escrita.
		return ERR_INVALID_PARAMETER
	# Recusa o que o JSON mutilaria em silencio (NaN/Inf viram null,
	# Vector3/Object viram string/lixo, chave nao-String some):
	# gravar save "ok" com dado trocado e pior que nao gravar.
	if not _serializavel(dados) or not _serializavel(metadados) \
			or metadados.size() > 32 \
			or JSON.stringify(metadados).length() > 4096:
		return ERR_INVALID_DATA
	var payload: String = JSON.stringify(dados)
	var envelope: Dictionary = {
		"versao": versao,
		"salvo_em": int(Time.get_unix_time_from_system()),
		"checksum": payload.sha256_text(),
		"dados": payload,
		"metadados": metadados,
	}
	var texto: String = JSON.stringify(envelope)
	# Pasta pai pode nao existir (user://saves/...): cria antes,
	# senao o primeiro save numa subpasta falha sem explicacao.
	var pasta: String = caminho.get_base_dir()
	if pasta != "" and not DirAccess.dir_exists_absolute(
			ProjectSettings.globalize_path(pasta)):
		var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(pasta))
		if erro_pasta != OK:
			return erro_pasta
	var caminho_tmp: String = caminho + _SUFIXO_TMP
	var arquivo: FileAccess = FileAccess.open(caminho_tmp, FileAccess.WRITE)
	if arquivo == null:
		return FileAccess.get_open_error()
	arquivo.store_string(texto)
	arquivo.flush()
	arquivo.close()
	return _substituir(caminho_tmp, caminho)


## Carrega e valida o arquivo. Retorna sempre um Dictionary:
##   {"ok": bool, "dados": Dictionary, "versao": int,
##    "origem": "principal"|"backup"|"", "erro": String}
## Nunca lança erro de script por arquivo ausente/corrompido — "ok" false
## e "erro" explicando. Se a versão gravada for maior que
## [param versao_maxima], o arquivo é recusado (save de build mais nova).
## [param migrador] opcional: Callable(dados: Dictionary, versao: int)
## -> Dictionary, chamado quando a versão gravada difere da máxima.
static func carregar(caminho: String, versao_maxima: int = VERSAO_ATUAL,
		migrador: Callable = Callable()) -> Dictionary:
	var principal: Dictionary = _ler_validado(caminho, versao_maxima)
	if bool(principal["ok"]):
		principal["origem"] = "principal"
		return _aplicar_migracao(principal, versao_maxima, migrador)
	var backup: Dictionary = _ler_validado(caminho + _SUFIXO_BAK, versao_maxima)
	if bool(backup["ok"]):
		backup["origem"] = "backup"
		return _aplicar_migracao(backup, versao_maxima, migrador)
	var backup2: Dictionary = _ler_validado(caminho + _SUFIXO_BAK2, versao_maxima)
	if bool(backup2["ok"]):
		backup2["origem"] = "backup2"
		return _aplicar_migracao(backup2, versao_maxima, migrador)
	return {
		"ok": false,
		"dados": {},
		"versao": 0,
		"origem": "",
		"erro": "principal: %s; backup: %s; backup2: %s" % [principal["erro"], backup["erro"], backup2["erro"]],
		"salvo_em": 0,
		"metadados": {},
	}


## So os metadados do checkpoint (rotulo/capitulo/miniatura/versao/
## quando salvou), sem entregar o payload: pra listar saves na tela
## de continuar. Mesmo fallback pro backup do carregar().
## Retorna {"ok", "versao", "salvo_em", "metadados", "origem", "erro"}.
static func ler_metadados(caminho: String,
		versao_maxima: int = VERSAO_ATUAL) -> Dictionary:
	var r: Dictionary = carregar(caminho, versao_maxima)
	return {"ok": bool(r["ok"]), "versao": int(r["versao"]),
		"salvo_em": int(r.get("salvo_em", 0)),
		"metadados": r.get("metadados", {}),
		"origem": String(r["origem"]), "erro": String(r["erro"])}


## true se existe arquivo principal ou backup legível no caminho
## (existência física; não valida checksum — use carregar() pra isso).
static func existe(caminho: String) -> bool:
	return FileAccess.file_exists(caminho) \
		or FileAccess.file_exists(caminho + _SUFIXO_BAK) \
		or FileAccess.file_exists(caminho + _SUFIXO_BAK2)


## Info leve do save p/ tela de continuar/diagnostico: origem que
## carregaria, tamanho em bytes e idade (s) — sem entregar payload.
static func ler_info(caminho: String,
		versao_maxima: int = VERSAO_ATUAL) -> Dictionary:
	var meta: Dictionary = ler_metadados(caminho, versao_maxima)
	var sufixo: String = ""
	match String(meta["origem"]):
		"backup":
			sufixo = _SUFIXO_BAK
		"backup2":
			sufixo = _SUFIXO_BAK2
	var bytes: int = 0
	var alvo: String = caminho + sufixo
	if FileAccess.file_exists(alvo):
		var arq: FileAccess = FileAccess.open(alvo, FileAccess.READ)
		if arq != null:
			bytes = arq.get_length()
			arq.close()
	var salvo_em: int = int(meta.get("salvo_em", 0))
	return {"ok": bool(meta["ok"]), "origem": meta["origem"],
		"versao": int(meta["versao"]), "bytes": bytes,
		"idade_s": maxi(int(Time.get_unix_time_from_system())
			- salvo_em, 0) if salvo_em > 0 else -1,
		"metadados": meta.get("metadados", {})}


## 489: slots de save (1..3) sobre o mesmo envelope/backup:
## caminho_slot deriva o arquivo; listar_slots le metadados dos 3.
static func caminho_slot(base: String, slot: int) -> String:
	var n: int = clampi(slot, 1, 3)
	var ext: String = base.get_extension()
	var sem_ext: String = base.trim_suffix("." + ext) if ext != "" else base
	return sem_ext + "_slot%d" % n + ("." + ext if ext != "" else "")


static func salvar_slot(base: String, slot: int, dados: Dictionary,
		versao: int = VERSAO_ATUAL,
		metadados: Dictionary = {}) -> Error:
	return salvar_com_metadados(caminho_slot(base, slot), dados,
		versao, metadados)


static func listar_slots(base: String,
		versao_maxima: int = VERSAO_ATUAL) -> Array:
	var lista: Array = []
	for slot: int in [1, 2, 3]:
		var info: Dictionary = ler_info(caminho_slot(base, slot),
			versao_maxima)
		info["slot"] = slot
		lista.append(info)
	return lista


## 490: reparo: principal corrompido + backup bom = backup volta a
## ser principal (sem esperar a proxima escrita rotacionar).
static func reparar(caminho: String,
		versao_maxima: int = VERSAO_ATUAL) -> Dictionary:
	if bool(_ler_validado(caminho, versao_maxima)["ok"]):
		return {"ok": true, "origem": "principal", "reparado": false}
	for sufixo: String in [_SUFIXO_BAK, _SUFIXO_BAK2]:
		if bool(_ler_validado(caminho + sufixo, versao_maxima)["ok"]):
			var erro: Error = DirAccess.copy_absolute(
				ProjectSettings.globalize_path(caminho + sufixo),
				ProjectSettings.globalize_path(caminho))
			return {"ok": erro == OK,
				"origem": "backup" if sufixo == _SUFIXO_BAK else "backup2",
				"reparado": erro == OK}
	return {"ok": false, "origem": "", "reparado": false}


## 491: exportar/importar save como texto (copiar/colar backup):
## o envelope inteiro viaja; importar valida checksum/versao
## antes de tocar o arquivo atual.
static func exportar_texto(caminho: String) -> String:
	if not FileAccess.file_exists(caminho):
		return ""
	var arq: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arq == null:
		return ""
	var texto: String = arq.get_as_text()
	arq.close()
	return Marshalls.utf8_to_base64(texto)


static func importar_texto(caminho: String, texto_b64: String,
		versao_maxima: int = VERSAO_ATUAL) -> Error:
	var texto: String = Marshalls.base64_to_utf8(texto_b64.strip_edges())
	if texto.is_empty():
		return ERR_INVALID_DATA
	var tmp: String = caminho + ".import_tmp"
	var arq: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if arq == null:
		return FileAccess.get_open_error()
	arq.store_string(texto)
	arq.close()
	if not bool(_ler_validado(tmp, versao_maxima)["ok"]):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(tmp))
		return ERR_INVALID_DATA
	return _substituir(tmp, caminho)


## Remove principal, backup e temporário (ex.: "apagar progresso").
## Retorna OK mesmo se nada existia.
static func apagar(caminho: String) -> Error:
	var resultado: Error = OK
	for alvo: String in [caminho, caminho + _SUFIXO_BAK, caminho + _SUFIXO_BAK2, caminho + _SUFIXO_TMP]:
		if FileAccess.file_exists(alvo):
			var erro: Error = DirAccess.remove_absolute(
				ProjectSettings.globalize_path(alvo))
			if erro != OK:
				resultado = erro
	return resultado


## Move o .tmp já fechado para o destino, preservando o anterior como
## .bak. Se algo falhar no meio, tenta restaurar o backup.
static func _substituir(caminho_tmp: String, caminho: String) -> Error:
	var destino: String = ProjectSettings.globalize_path(caminho)
	var origem: String = ProjectSettings.globalize_path(caminho_tmp)
	var backup: String = ProjectSettings.globalize_path(caminho + _SUFIXO_BAK)
	if FileAccess.file_exists(caminho):
		# Só vira backup quem ainda é um save íntegro (envelope +
		# checksum, sem teto de versão): se o principal já estava
		# corrompido, rotacionar por cima destruiria o backup BOM
		# que era a última cópia legível. Corrompido é descartado e
		# o backup anterior sobrevive a esta escrita.
		if bool(_ler_validado(caminho, 1000000)["ok"]):
			# Rotacao de geracoes: .bak vira .bak2 antes de o
			# principal virar .bak (duas copias boas sobrevivem a
			# duas escritas ruins seguidas).
			var backup2: String = ProjectSettings.globalize_path(
				caminho + _SUFIXO_BAK2)
			if FileAccess.file_exists(caminho + _SUFIXO_BAK) \
					and bool(_ler_validado(
						caminho + _SUFIXO_BAK, 1000000)["ok"]):
				if FileAccess.file_exists(caminho + _SUFIXO_BAK2):
					DirAccess.remove_absolute(backup2)
				DirAccess.rename_absolute(backup, backup2)
			elif FileAccess.file_exists(caminho + _SUFIXO_BAK):
				DirAccess.remove_absolute(backup)
			var erro_bak: Error = DirAccess.rename_absolute(destino, backup)
			if erro_bak != OK:
				DirAccess.remove_absolute(origem)
				return erro_bak
		else:
			DirAccess.remove_absolute(destino)
	var erro: Error = DirAccess.rename_absolute(origem, destino)
	if erro != OK:
		# Tenta devolver o backup ao lugar pra não ficar sem save nenhum.
		if FileAccess.file_exists(caminho + _SUFIXO_BAK) \
				and not FileAccess.file_exists(caminho):
			DirAccess.rename_absolute(backup, destino)
		DirAccess.remove_absolute(origem)
	return erro


## Lê um arquivo e valida envelope + checksum + versão.
static func _falha(motivo: String) -> Dictionary:
	return {"ok": false, "dados": {}, "versao": 0, "origem": "",
		"erro": motivo, "salvo_em": 0, "metadados": {}}


static func _ler_validado(caminho: String, versao_maxima: int) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return _falha("arquivo ausente")
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return _falha("não abriu (erro %d)" % FileAccess.get_open_error())
	# Arquivo gigante nao e save nosso: nao carrega pra memoria.
	var tamanho: int = arquivo.get_length()
	if tamanho > _TETO_LEITURA_BYTES:
		arquivo.close()
		return _falha("arquivo grande demais (%d bytes)" % tamanho)
	var texto: String = arquivo.get_as_text()
	arquivo.close()
	var envelope: Variant = _parse_json(texto)
	if typeof(envelope) != TYPE_DICTIONARY:
		return _falha("envelope não é JSON válido")
	var env: Dictionary = envelope
	var versao: int = Validacao.inteiro(env, "versao", 0,
		-1000000, 1000000)
	if versao <= 0:
		return _falha("versão ausente ou inválida")
	if versao > versao_maxima:
		return _falha("versão %d maior que a suportada %d" % [versao, versao_maxima])
	var payload: String = Validacao.texto(env, "dados", "")
	var checksum: String = Validacao.texto(env, "checksum", "")
	if payload.is_empty() or checksum.is_empty():
		return _falha("payload ou checksum ausente")
	if payload.sha256_text() != checksum:
		return _falha("checksum não confere (arquivo corrompido)")
	var dados: Variant = _parse_json(payload)
	if typeof(dados) != TYPE_DICTIONARY:
		return _falha("payload não é um Dictionary")
	var meta: Variant = env.get("metadados", {})
	return {"ok": true, "dados": dados, "versao": versao, "origem": "",
		"erro": "", "salvo_em": Validacao.inteiro(env, "salvo_em", 0,
			0, 4102444800),
		"metadados": meta if typeof(meta) == TYPE_DICTIONARY else {}}


static func _aplicar_migracao(resultado: Dictionary, versao_maxima: int,
		migrador: Callable) -> Dictionary:
	if migrador.is_valid() and int(resultado["versao"]) != versao_maxima:
		var migrado: Variant = migrador.call(resultado["dados"], int(resultado["versao"]))
		if typeof(migrado) == TYPE_DICTIONARY:
			resultado["dados"] = migrado
	return resultado


## true se o valor sobrevive ao JSON sem mutilacao: Dictionary com
## chaves String, Array, String, bool, null, int e float finito.
static func _serializavel(valor: Variant) -> bool:
	match typeof(valor):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(float(valor))
		TYPE_ARRAY:
			for item: Variant in valor:
				if not _serializavel(item):
					return false
			return true
		TYPE_DICTIONARY:
			for chave: Variant in valor.keys():
				if typeof(chave) != TYPE_STRING \
						or not _serializavel(valor[chave]):
					return false
			return true
	return false


## JSON.parse_string() imprime ERROR no log pra arquivo corrompido —
## aqui corrupção é caso esperado (cai pro backup), não erro de motor.
static func _parse_json(texto: String) -> Variant:
	var json := JSON.new()
	if json.parse(texto) != OK:
		return null
	return json.data
