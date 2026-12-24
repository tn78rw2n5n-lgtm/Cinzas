extends RefCounted
## Áudio 100% sintetizado em código (nenhum arquivo binário no repositório).
## Tema do menu: violino melancólico ORIGINAL (melodia própria em ré menor,
## vibrato + harmônicos + arco suave) sobre colchão de cordas discreto.
## Prólogo: TV de notícias (voz de jornal ininteligível, abafada), ambiente
## de sala/cozinha (ventilador, talheres, TV distante, grilos), celular,
## avião distante crescendo, explosão com atraso clarão→estrondo, zumbido
## de apagão, rádio picotado e frase curta de violino da recomposição.
## Custo contido pro iPhone 13: 22050 Hz, durações curtas, render aditivo
## por evento (sem varrer todos os eventos a cada amostra) e cache de
## streams (repetir um som não sintetiza de novo). Loops fecham com
## crossfade de cauda — sem estalo nem buraco de volume na emenda.
##
## Cidade viva (frente D): loops de ambiente por era/área (rua viva na
## era antes; vento/estalos/rangidos e silêncio na era depois) + eventos
## distantes agendados (cachorro, carro, bicicleta, crianças, pássaro,
## chapa solta, escombro) e um controlador (criar_ambiente_cidade) com
## crossfade sem clique, ducking sob diálogo e pré-aquecimento
## incremental (um som por passo, nunca a fila inteira num frame).
## Conversas/TV/crianças são sempre abafadas e ininteligíveis — presença
## de gente, sem fingir dublagem.
##
## Frente T: área "farol" nas duas eras (mar de verdade perto do farol:
## onda que incha/quebra/recolhe; depois = mar + vento com vales +
## corvo + fogo longe + chapa da torre), corvo só na era depois,
## rádio de vizinho só na era antes, guarda de era no tocar_evento
## manual (som de uma era nunca toca na outra), teto de vozes por
## qualidade (definir_qualidade nos dois controladores), emissor
## espacial localizado (fogo/mar/TV de janela soam de onde estão),
## passos de vidro/areia/água e metricas() de vozes/cache.
## Mapa completo e integração em docs/audio.md.
##
## Cache em disco (user://cache_audio): todos os sons daqui são
## determinísticos (sementes fixas; parâmetros — superfície, variação,
## tipo, evento — já vão na chave), então o PCM sintetizado uma vez é
## gravado e relido nas próximas aberturas em vez de ressintetizar
## (o violino do menu sozinho custava ~2s de CPU a cada abertura).
## Arquivo = cabeçalho validado (magia, versão, chave, taxa, formato,
## loop, tamanho e MD5 dos dados) + PCM 16 bits idêntico ao do stream
## — timbre, volume e emenda de loop não mudam. Qualquer divergência
## (corrompido, truncado, versão antiga) apaga o arquivo e regenera.
## ATENÇÃO: mudou qualquer parâmetro de síntese (nota, ganho, semente,
## duração, _wav/_finalizar/_fechar_loop), suba VERSAO_CACHE_DISCO —
## é ela (com chave e taxa) que invalida o que já está no aparelho.
##
## Frente AB: vocalização sintética provisória por personagem
## (Marley/Amaric/Marquise/Josias/Kaick/Marta/contaminado — sílabas,
## formantes e prosódia do texto da legenda, emoção opcional;
## estrutura pronta pra dublagem real trocar a fonte depois, sem
## fingir que isto é dublagem) + emissores localizados gerenciados
## de fogo/mar/TV de janela (fade de borda, teto 2/3/4 por
## qualidade, prioridade/proximidade, voz liberada longe). Cache de
## voz é só em memória; emissores usam chaves novas no disco —
## nenhum som existente mudou, VERSAO_CACHE_DISCO segue 1 e o
## violino do menu não foi tocado.
##
## Frente BE (mix/master medido): hierarquia de loudness aferida em
## RMS/pico por categoria (tabela em docs/audio.md) e corrigida só
## com ganho/envelope — tabela de dB das bases/eventos/emissores e
## trim de saída pós-cache (_com_trim) nos sons cuja síntese nasceu
## fora do lugar na mix (vento/grilos do menu inaudíveis sob o
## violino, piso/madeira fracos entre os passos, dano/respiração
## sumidos, chiado do rádio enterrado). O trim roda DEPOIS do
## _cacheado: a síntese e o PCM gravado em disco não mudam,
## VERSAO_CACHE_DISCO segue 1 e o cache do aparelho continua
## válido. Violino do menu: melodia, síntese e nível intactos
## (medido no lugar — quem estava errado era o acompanhamento).

const TAXA: int = 22050

const VERSAO_CACHE_DISCO: int = 1
const PASTA_CACHE_DISCO: String = "user://cache_audio"
## Teto do cache em disco. O catálogo antigo somava ~10MB; a cidade
## viva (10 loops de era/área + 15 eventos distantes) acrescenta
## ~7,5MB. 20MB nunca poda som legítimo, só segura arquivo
## obsoleto/órfão. Ao passar do teto, poda os mais antigos, sons de
## movimento primeiro (ressintetizam barato), até voltar a 90% do teto.
const TETO_CACHE_DISCO: int = 20 * 1024 * 1024
## Abaixo disso sintetizar é mais barato que abrir arquivo (o clique
## de UI tem 3KB e custa ~0,4ms): não vai pro disco.
const MINIMO_CACHE_DISCO: int = 8192
const _MAGIA_CACHE: String = "CZAU"
const _CABECALHO_CACHE: int = 48  # bytes fixos antes da chave + PCM

static var _cache: Dictionary = {}
static var _disco_bytes: int = -1  # -1 = ainda não escaneado nesta sessão
static var _disco_ok: bool = true  # false desliga o disco na sessão (sem spam de erro)
static var _pasta_pronta: bool = false


const _TETO_CACHE_BYTES: int = 24 * 1024 * 1024
static var _cache_ordem: Array[String] = []  # LRU do cache geral
static var _cache_bytes: int = 0


static func _cacheado(chave: String, fabrica: Callable) -> AudioStreamWAV:
	if _cache.has(chave):
		_cache_ordem.erase(chave)
		_cache_ordem.append(chave)
		return _cache[chave] as AudioStreamWAV
	var stream: AudioStreamWAV = _ler_disco(chave)
	if stream == null:
		stream = fabrica.call()
		_gravar_disco(chave, stream)
	return _inserir_cache(chave, stream)


## Insere no cache geral com teto LRU (main thread sempre:
## quem renderiza em worker entrega as amostras e quem chama
## isto e o deferred de conclusao).
static func _inserir_cache(chave: String,
		stream: AudioStreamWAV) -> AudioStreamWAV:
	if _cache.has(chave):
		return _cache[chave] as AudioStreamWAV
	_cache[chave] = stream
	_cache_ordem.append(chave)
	_cache_bytes += stream.data.size()
	# 24h: teto em BYTES com despejo LRU (antes o teto era so
	# contagem e so passo/esc saia: trilha+comodos+bases somavam
	# dezenas de MB de PCM residentes no iPhone). Violino do menu
	# e protegido (ressintetizar 37 s no meio do jogo = engasgo);
	# quem esta tocando segura a propria referencia, despejar do
	# cache nunca corta som em curso — so volta a sintetizar/ler
	# do disco na proxima vez.
	while (_cache_bytes > _TETO_CACHE_BYTES
			or _cache.size() > 160) and _cache_ordem.size() > 1:
		var vitima: String = ""
		for candidata: String in _cache_ordem:
			if candidata != chave \
					and candidata != "violino_menu":
				vitima = candidata
				break
		if vitima == "":
			break
		var velho := _cache.get(vitima) as AudioStreamWAV
		if velho != null:
			_cache_bytes -= velho.data.size()
		_cache.erase(vitima)
		_cache_ordem.erase(vitima)
	return stream


# ------------------------------------------------------- cache em disco
## Nome do arquivo: chave legível + hash de (chave, versão, taxa).
## A chave já carrega os parâmetros do som (ex.: passo_entulho_2,
## esc_medio_pouso_duro_0); versão/taxa no hash fazem arquivo de
## síntese antiga virar obsoleto detectável pelo nome.
static func _nome_arquivo_disco(chave: String) -> String:
	var hash_parametros: String = ("%s|v%d|%d" % [chave, VERSAO_CACHE_DISCO, TAXA]).md5_text()
	return "%s_%s.pcm" % [chave, hash_parametros.substr(0, 12)]


static func _caminho_disco(chave: String) -> String:
	return PASTA_CACHE_DISCO + "/" + _nome_arquivo_disco(chave)


static func _md5_dados(dados: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(dados)
	return ctx.finish()


static func _assegurar_pasta_disco() -> bool:
	if _pasta_pronta:
		return _disco_ok
	_pasta_pronta = true
	if not DirAccess.dir_exists_absolute(PASTA_CACHE_DISCO):
		if DirAccess.make_dir_recursive_absolute(PASTA_CACHE_DISCO) != OK:
			_disco_ok = false
	return _disco_ok


## Lê e valida o PCM gravado. Retorna null se não existe (primeira vez)
## ou se qualquer campo divergir — nesse caso apaga o arquivo pra
## regeneração gravar limpo por cima. Nunca devolve stream duvidoso:
## ou é byte a byte o que a síntese produziria, ou não é usado.
static func _ler_disco(chave: String) -> AudioStreamWAV:
	if not _disco_ok:
		return null
	var caminho: String = _caminho_disco(chave)
	if not FileAccess.file_exists(caminho):
		return null
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return null
	var bruto: PackedByteArray = arquivo.get_buffer(arquivo.get_length())
	arquivo.close()
	var stream: AudioStreamWAV = _decodificar_disco(chave, bruto)
	if stream == null:
		DirAccess.remove_absolute(caminho)
	return stream


static func _decodificar_disco(chave: String, bruto: PackedByteArray) -> AudioStreamWAV:
	if bruto.size() < _CABECALHO_CACHE:
		return null
	for i: int in 4:
		if bruto.decode_u8(i) != _MAGIA_CACHE.unicode_at(i):
			return null
	if bruto.decode_u32(4) != VERSAO_CACHE_DISCO:
		return null
	if bruto.decode_u32(8) != TAXA:
		return null
	if bruto.decode_u8(12) != AudioStreamWAV.FORMAT_16_BITS:
		return null
	if bruto.decode_u8(13) != 0:  # stereo: tudo aqui é mono
		return null
	var loop_modo: int = bruto.decode_u8(14)
	if loop_modo != AudioStreamWAV.LOOP_DISABLED \
			and loop_modo != AudioStreamWAV.LOOP_FORWARD:
		return null
	var loop_inicio: int = bruto.decode_u32(16)
	var loop_fim: int = bruto.decode_u32(20)
	var dados_len: int = bruto.decode_u32(24)
	var chave_len: int = bruto.decode_u32(28)
	# Tamanho exato: nem truncado nem com lixo no fim.
	if dados_len <= 0 or dados_len % 2 != 0:
		return null
	if bruto.size() != _CABECALHO_CACHE + chave_len + dados_len:
		return null
	var chave_gravada: String = bruto.slice(
		_CABECALHO_CACHE, _CABECALHO_CACHE + chave_len).get_string_from_utf8()
	if chave_gravada != chave:
		return null
	var amostras_n: int = dados_len / 2
	if loop_modo == AudioStreamWAV.LOOP_FORWARD \
			and (loop_inicio >= loop_fim or loop_fim > amostras_n):
		return null
	var dados: PackedByteArray = bruto.slice(_CABECALHO_CACHE + chave_len)
	if bruto.slice(32, 48) != _md5_dados(dados):
		return null
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA
	stream.stereo = false
	stream.data = dados
	if loop_modo == AudioStreamWAV.LOOP_FORWARD:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = loop_inicio
		stream.loop_end = loop_fim
	return stream


## Grava o stream recém-sintetizado (escrita em .tmp + rename: matar o
## app no meio não deixa arquivo pela metade no nome final; e se
## deixar, a validação da leitura regenera). Falha de IO só desliga o
## disco nesta sessão — o som já está sintetizado e toca igual.
static func _gravar_disco(chave: String, stream: AudioStreamWAV) -> void:
	if not _disco_ok or stream.data.size() < MINIMO_CACHE_DISCO:
		return
	if not _assegurar_pasta_disco():
		return
	if _disco_bytes < 0:
		_disco_bytes = _escanear_disco()
	var caminho: String = _caminho_disco(chave)
	var chave_bytes: PackedByteArray = chave.to_utf8_buffer()
	var cabecalho := PackedByteArray()
	cabecalho.resize(_CABECALHO_CACHE)
	for i: int in 4:
		cabecalho.encode_u8(i, _MAGIA_CACHE.unicode_at(i))
	cabecalho.encode_u32(4, VERSAO_CACHE_DISCO)
	cabecalho.encode_u32(8, TAXA)
	cabecalho.encode_u8(12, AudioStreamWAV.FORMAT_16_BITS)
	cabecalho.encode_u8(13, 1 if stream.stereo else 0)
	cabecalho.encode_u8(14, stream.loop_mode)
	cabecalho.encode_u32(16, stream.loop_begin)
	cabecalho.encode_u32(20, stream.loop_end)
	cabecalho.encode_u32(24, stream.data.size())
	cabecalho.encode_u32(28, chave_bytes.size())
	var md5: PackedByteArray = _md5_dados(stream.data)
	for i: int in 16:
		cabecalho.encode_u8(32 + i, md5[i])
	# Concatenação nativa (copiar PCM byte a byte em GDScript custaria
	# mais que a própria escrita em disco).
	var bruto: PackedByteArray = cabecalho + chave_bytes + stream.data
	var temporario: String = caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		_disco_ok = false
		return
	arquivo.store_buffer(bruto)
	arquivo.close()
	var tamanho_antigo: int = 0
	if FileAccess.file_exists(caminho):
		var antigo := FileAccess.open(caminho, FileAccess.READ)
		if antigo != null:
			tamanho_antigo = antigo.get_length()
			antigo.close()
	if DirAccess.rename_absolute(temporario, caminho) != OK:
		DirAccess.remove_absolute(caminho)
		if DirAccess.rename_absolute(temporario, caminho) != OK:
			DirAccess.remove_absolute(temporario)
			_disco_ok = false
			return
	_disco_bytes += bruto.size() - tamanho_antigo
	if _disco_bytes > TETO_CACHE_DISCO:
		_podar_disco(caminho)


## Soma o que há na pasta, apagando .tmp órfão (escrita interrompida)
## e .pcm obsoleto (nome não bate com chave+versão+taxa atuais — ex.:
## resto de uma versão anterior da síntese). Só roda na primeira
## gravação da sessão, nunca no caminho quente de leitura do menu.
static func _escanear_disco() -> int:
	var total: int = 0
	var pasta := DirAccess.open(PASTA_CACHE_DISCO)
	if pasta == null:
		return 0
	for nome: String in pasta.get_files():
		var caminho: String = PASTA_CACHE_DISCO + "/" + nome
		if nome.ends_with(".tmp"):
			DirAccess.remove_absolute(caminho)
			continue
		if not nome.ends_with(".pcm"):
			continue
		var chave: String = nome.get_basename()
		chave = chave.substr(0, chave.rfind("_"))
		if nome != _nome_arquivo_disco(chave):
			DirAccess.remove_absolute(caminho)
			continue
		var arquivo := FileAccess.open(caminho, FileAccess.READ)
		if arquivo != null:
			total += arquivo.get_length()
			arquivo.close()
	return total


## Poda até 90% do teto: sons de movimento mais antigos primeiro
## (baratos de ressintetizar), depois os demais mais antigos. Nunca
## apaga o arquivo recém-gravado que disparou a poda.
static func _podar_disco(proteger: String) -> void:
	var pasta := DirAccess.open(PASTA_CACHE_DISCO)
	if pasta == null:
		return
	var candidatos: Array = []
	for nome: String in pasta.get_files():
		if not nome.ends_with(".pcm"):
			continue
		var caminho: String = PASTA_CACHE_DISCO + "/" + nome
		if caminho == proteger:
			continue
		var arquivo := FileAccess.open(caminho, FileAccess.READ)
		var tamanho: int = arquivo.get_length() if arquivo != null else 0
		if arquivo != null:
			arquivo.close()
		candidatos.append({
			"caminho": caminho,
			"tamanho": tamanho,
			"modificado": FileAccess.get_modified_time(caminho),
			"movimento": nome.begins_with("passo_") or nome.begins_with("esc_"),
		})
	candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["movimento"] != b["movimento"]:
			return bool(a["movimento"])
		return int(a["modificado"]) < int(b["modificado"]))
	var alvo: int = TETO_CACHE_DISCO * 9 / 10
	for candidato: Dictionary in candidatos:
		if _disco_bytes <= alvo:
			break
		if DirAccess.remove_absolute(String(candidato["caminho"])) == OK:
			_disco_bytes -= int(candidato["tamanho"])


## Tamanho atual do cache em disco (bytes). Escaneia a pasta e, de
## quebra, limpa obsoleto/órfão como na primeira gravação.
static func tamanho_cache_disco() -> int:
	if not _assegurar_pasta_disco():
		return 0
	_disco_bytes = _escanear_disco()
	return _disco_bytes


## Apaga o cache em disco (o de memória fica; sons já carregados
## continuam tocando). Retorna quantos arquivos saíram. Útil pra um
## futuro "limpar cache" nas opções e pra teste.
static func limpar_cache_disco() -> int:
	if not _assegurar_pasta_disco():
		return 0
	var pasta := DirAccess.open(PASTA_CACHE_DISCO)
	if pasta == null:
		return 0
	var apagados: int = 0
	for nome: String in pasta.get_files():
		if nome.ends_with(".pcm") or nome.ends_with(".tmp"):
			if DirAccess.remove_absolute(PASTA_CACHE_DISCO + "/" + nome) == OK:
				apagados += 1
	_disco_bytes = 0
	return apagados


## Anti-estalo + limitador pros sons curtos de movimento: ataque de
## 3ms, cauda de 25ms até zero e pico limitado a 0,92 (sem clip duro
## do _wav). Todo som de passo/escalada passa por aqui.
static func _finalizar(amostras: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = amostras.size()
	var ataque_n: int = mini(n, int(0.003 * float(TAXA)))
	var cauda_n: int = mini(n, int(0.025 * float(TAXA)))
	var pico: float = 0.0
	for i: int in n:
		var ganho: float = 1.0
		if i < ataque_n:
			ganho = float(i) / float(maxi(ataque_n, 1))
		if i >= n - cauda_n:
			ganho *= float(n - 1 - i) / float(maxi(cauda_n, 1))
		amostras[i] *= ganho
		pico = maxf(pico, absf(amostras[i]))
	if pico > 0.92:
		var escala: float = 0.92 / pico
		for i: int in n:
			amostras[i] *= escala
	return _wav(amostras, false)


static func _wav(amostras: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i: int in amostras.size():
		var v: float = clampf(amostras[i], -1.0, 1.0)
		dados.encode_s16(i * 2, int(v * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA
	stream.stereo = false
	stream.data = dados
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = amostras.size()
	return stream


## Fecha um loop: `amostras` deve ter `fade_s` de sobra no fim; a cauda é
## misturada sobre o começo e cortada, então a emenda é contínua.
static func _fechar_loop(amostras: PackedFloat32Array, fade_s: float,
		potencia_igual: bool = false) -> PackedFloat32Array:
	var fade_n: int = int(fade_s * float(TAXA))
	var n: int = amostras.size() - fade_n
	var saida := PackedFloat32Array()
	saida.resize(n)
	for i: int in n:
		saida[i] = amostras[i]
	for i: int in fade_n:
		var peso: float = float(i) / float(fade_n)
		if potencia_igual:
			# 24h: crossfade linear de ruido nao-correlacionado
			# afunda -3 dB no meio da emenda (buraco audivel a
			# cada volta do loop); sin/cos mantem a potencia.
			saida[i] = amostras[i] * sin(peso * PI * 0.5) \
				+ amostras[n + i] * cos(peso * PI * 0.5)
		else:
			saida[i] = amostras[i] * peso \
				+ amostras[n + i] * (1.0 - peso)
	return saida


## Trim de saída da mix (Frente BE): ganho/envelope aplicado sobre
## uma CÓPIA do stream já cacheado — síntese, cache em memória e
## cache em disco (v1) ficam intactos, então nenhum som existente é
## invalidado. Teto de pico 0,92 no resultado (trim nunca cria
## clipping novo). fade_in/out pra pontas que nasciam/morriam fora
## de zero (rádio picotado); fechar_emenda encurta o loop pelo
## crossfade da cauda sobre a cabeça (mesmo desenho do
## _fechar_loop) pra emenda sem degrau (chiado, grilos, TV).
## Resultado cacheado por chave+parâmetros: repetir não recopia.
static var _cache_trim: Dictionary = {}
static var _cache_trim_ordem: Array[String] = []
const _TETO_CACHE_TRIM: int = 96
const _PICO_TETO_TRIM: float = 0.92


static func _com_trim(chave: String, stream: AudioStreamWAV,
		ganho_db: float, fade_in_s: float = 0.0,
		fade_out_s: float = 0.0,
		fechar_emenda: bool = false) -> AudioStreamWAV:
	if stream == null:
		return stream
	if is_zero_approx(ganho_db) and fade_in_s <= 0.0 \
			and fade_out_s <= 0.0 and not fechar_emenda:
		return stream
	var chave_trim: String = "%s|%.2f|%.3f|%.3f|%d" % [chave,
		ganho_db, fade_in_s, fade_out_s, 1 if fechar_emenda else 0]
	if _cache_trim.has(chave_trim):
		_cache_trim_ordem.erase(chave_trim)
		_cache_trim_ordem.append(chave_trim)
		return _cache_trim[chave_trim]
	var dados_orig: PackedByteArray = stream.data
	var n: int = dados_orig.size() / 2
	var pico: float = 0.0
	for i: int in n:
		pico = maxf(pico,
			absf(float(dados_orig.decode_s16(i * 2)) / 32767.0))
	var ganho: float = db_to_linear(ganho_db)
	if pico > 0.0 and pico * ganho > _PICO_TETO_TRIM:
		ganho = _PICO_TETO_TRIM / pico
	var emenda_n: int = int(0.08 * float(TAXA)) if fechar_emenda \
		and stream.loop_mode != AudioStreamWAV.LOOP_DISABLED else 0
	emenda_n = mini(emenda_n, n / 4)
	var total: int = n - emenda_n
	var fade_in_n: int = mini(total, int(fade_in_s * float(TAXA)))
	var fade_out_n: int = mini(total, int(fade_out_s * float(TAXA)))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var valor: float = float(dados_orig.decode_s16(i * 2)) \
			/ 32767.0
		if emenda_n > 0 and i < emenda_n:
			var peso: float = float(i) / float(emenda_n)
			var cauda: float = float(dados_orig.decode_s16(
				(total + i) * 2)) / 32767.0
			valor = valor * peso + cauda * (1.0 - peso)
		var envelope: float = 1.0
		if fade_in_n > 0 and i < fade_in_n:
			var w: float = float(i) / float(fade_in_n)
			envelope *= w * w * (3.0 - 2.0 * w)
		if fade_out_n > 0 and i >= total - fade_out_n:
			var w2: float = float(total - 1 - i) \
				/ float(fade_out_n)
			envelope *= w2 * w2 * (3.0 - 2.0 * w2)
		amostras[i] = valor * ganho * envelope
	var saida: AudioStreamWAV = _wav(amostras,
		stream.loop_mode != AudioStreamWAV.LOOP_DISABLED)
	_cache_trim[chave_trim] = saida
	_cache_trim_ordem.append(chave_trim)
	while _cache_trim_ordem.size() > _TETO_CACHE_TRIM:
		# LRU: sai o trim mais antigo, nao o cache inteiro. Quem
		# esta tocando segura a propria referencia.
		_cache_trim.erase(_cache_trim_ordem.pop_front())
	return saida


static func _freq(semitons_do_la4: float) -> float:
	return 440.0 * pow(2.0, semitons_do_la4 / 12.0)


## Ping metálico (talher, copo, vidro): parciais inarmônicos com decay.
static func _ping(amostras: PackedFloat32Array, inicio_s: float, freq: float, ganho: float, decay: float) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(float(TAXA) * minf(0.6, 4.0 / decay))
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		var env: float = ganho * exp(-t * decay)
		amostras[i] += env * (sin(TAU * freq * t) + 0.55 * sin(TAU * freq * 2.76 * t) + 0.22 * sin(TAU * freq * 5.4 * t))


## "Voz" de TV ininteligível somada às amostras: fundamental grave com
## prosódia lenta, sílabas recortadas por envelope pseudoaleatório
## (determinístico) e passa-baixa de um polo — `alfa` menor = mais abafada
## (TV atrás da parede), maior = TV na mesma sala. Sem fingir dublagem:
## o ritmo de jornal está lá, as palavras não.
static func _somar_voz_tv(amostras: PackedFloat32Array, ganho: float, alfa: float, fase: float) -> void:
	var filtrado: float = 0.0
	var fase_voz: float = 0.0
	var envelope: float = 0.0
	var passo_fase: float = TAU * 112.0 / float(TAXA)
	for i: int in amostras.size():
		if i % 64 == 0:
			# Frases de ~2,6s com respiro; sílabas ~4/s; prosódia lenta.
			var t: float = float(i) / float(TAXA)
			var ciclo: float = fmod(t + fase, 3.1)
			var frase: float = clampf(ciclo / 0.18, 0.0, 1.0) * clampf((2.65 - ciclo) / 0.25, 0.0, 1.0)
			var silaba: float = 0.55 + 0.45 * sin(TAU * 3.9 * t + fase * 7.0 + 1.3 * sin(TAU * 0.9 * t))
			envelope = ganho * frase * silaba * (0.75 + 0.25 * sin(TAU * 1.7 * t + fase * 3.0))
			passo_fase = TAU * (112.0 + 17.0 * sin(TAU * 0.31 * t + fase) + 8.0 * sin(TAU * 1.13 * t)) / float(TAXA)
		fase_voz += passo_fase
		var fonte: float = sin(fase_voz) + 0.62 * sin(fase_voz * 2.0) + 0.85 * sin(fase_voz * 4.0)
		filtrado = lerpf(filtrado, fonte, alfa)
		amostras[i] += filtrado * envelope


## Ventilador de teto: ruído filtrado com batida das pás (~6,5 Hz).
static func _somar_ventilador(amostras: PackedFloat32Array, ganho: float, rng: RandomNumberGenerator) -> void:
	var suave: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.045)
		var pas: float = 0.68 + 0.32 * sin(TAU * 6.5 * t)
		amostras[i] += suave * ganho * pas


## Geladeira: compressor liga/desliga em ciclo lento (clique do relé,
## zumbido 100/120 Hz + sopro filtrado enquanto ligado, silêncio de
## verdade desligado). É o som que faz a cozinha parecer viva à noite
## sem virar drone contínuo. `ciclo_s` dessincroniza loops vizinhos.
static func _somar_geladeira(amostras: PackedFloat32Array,
		ganho: float, ciclo_s: float, fase_s: float,
		rng: RandomNumberGenerator) -> void:
	var suave: float = 0.0
	var ligado_antes: bool = false
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		var ciclo: float = fmod(t + fase_s, ciclo_s)
		var ligado: bool = ciclo < ciclo_s * 0.62
		if ligado and not ligado_antes and i > 0:
			# Relé do compressor: clique seco curto.
			for j: int in mini(90, amostras.size() - i):
				amostras[i + j] += ganho * 0.55 * exp(-float(j) * 0.16) \
					* sin(TAU * 2400.0 * float(j) / float(TAXA))
		ligado_antes = ligado
		if not ligado:
			suave = lerpf(suave, 0.0, 0.01)
			continue
		# Entrada/saída do ciclo sem degrau (rampa de ~0,4 s).
		var rampa: float = clampf(minf(ciclo, ciclo_s * 0.62 - ciclo)
			/ 0.4, 0.0, 1.0)
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, 0.012)
		amostras[i] += ganho * rampa * (0.55 * sin(TAU * 100.0 * t)
			+ 0.30 * sin(TAU * 120.0 * t + 0.7)
			+ 0.16 * sin(TAU * 200.0 * t) + suave * 0.35)


## Relógio de parede: tic/tac alternado a 1 Hz (tom e ganho levemente
## diferentes), bem baixo — presença de casa quieta, some sob diálogo
## pelo ducking como o resto do ambiente.
static func _somar_relogio(amostras: PackedFloat32Array,
		ganho: float, fase_s: float) -> void:
	var total_s: float = float(amostras.size()) / float(TAXA)
	var k: int = 0
	var quando: float = fase_s
	while quando < total_s:
		var inicio: int = int(quando * float(TAXA))
		var freq: float = 2100.0 if k % 2 == 0 else 1750.0
		var g: float = ganho if k % 2 == 0 else ganho * 0.82
		for j: int in mini(int(0.03 * float(TAXA)),
				amostras.size() - inicio):
			var t: float = float(j) / float(TAXA)
			amostras[inicio + j] += g * exp(-t * 260.0) \
				* sin(TAU * freq * t)
		k += 1
		quando = fase_s + float(k) * 1.0


# ------------------------------------------------------------------ cordas
static func _render_cordas(notas: Array, acordes: Array, duracao: float, loop: bool, ganho_violino: float, ganho_colchao: float, troca_acorde: float) -> AudioStreamWAV:
	var total: int = int(duracao * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	# Violino nota a nota, só no trecho de cada nota (barato e igual).
	for nota: Array in notas:
		var inicio_s: float = float(nota[1])
		var dur: float = float(nota[2])
		var inicio: int = int(inicio_s * float(TAXA))
		var fim: int = mini(total, int((inicio_s + dur) * float(TAXA)))
		var fase: float = 0.0
		for i: int in range(inicio, fim):
			var t: float = float(i) / float(TAXA)
			var local: float = t - inicio_s
			var ataque: float = clampf(local / 0.45, 0.0, 1.0)
			var soltura: float = clampf((dur - local) / 0.7, 0.0, 1.0)
			var envelope: float = ataque * soltura * float(nota[3])
			var vibrato: float = 1.0 + 0.006 * clampf((local - 0.5) / 1.2, 0.0, 1.0) * sin(TAU * 5.4 * t)
			fase += TAU * _freq(float(nota[0])) * vibrato / float(TAXA)
			var seno: float = sin(fase)
			var cosseno: float = cos(fase)
			var seno2: float = 2.0 * seno * cosseno
			amostras[i] += envelope * ganho_violino * (seno + 0.45 * seno2 + 0.2 * seno * (3.0 - 4.0 * seno * seno) + 0.08 * 2.0 * seno2 * (cosseno * cosseno - seno * seno))
	# Colchão harmônico discreto com crossfade entre acordes.
	if ganho_colchao > 0.0 and not acordes.is_empty():
		for i: int in total:
			var t: float = float(i) / float(TAXA)
			var indice: int = int(t / troca_acorde) % acordes.size()
			var acorde: Array = acordes[indice]
			var dentro: float = fmod(t, troca_acorde)
			var fade: float = clampf(dentro / 1.5, 0.0, 1.0) * clampf((troca_acorde - dentro) / 1.5, 0.0, 1.0)
			for semi: float in acorde:
				amostras[i] += ganho_colchao * fade * sin(TAU * _freq(semi) * t)
	# Arco/vento quase inaudível pra dar ar à gravação + fade nas pontas.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var ruido_suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		ruido_suave = lerpf(ruido_suave, (rng.randf() * 2.0 - 1.0), 0.02)
		var ponta: float = clampf(minf(t, duracao - t) / 0.8, 0.0, 1.0)
		amostras[i] = (amostras[i] + ruido_suave * 0.006) * ponta
	return _wav(amostras, loop)


static func violino_menu() -> AudioStreamWAV:
	return _cacheado("violino_menu", _violino_menu_impl)


static func _violino_menu_impl() -> AudioStreamWAV:
	# Melodia original, lenta, frases com respiro (silêncio também é música).
	# Cada item: [semitons a partir de Lá4, início s, duração s, intensidade]
	# Ré menor: D4=-7, F4=-4, A4=0, C5=3, D5=5, E5=7, Bb4=1, G4=-2.
	var notas: Array = [
		[-7.0, 0.0, 2.6, 0.75], [-4.0, 2.7, 2.2, 0.7], [0.0, 5.0, 3.4, 0.85],
		[-4.0, 8.6, 2.0, 0.65], [-2.0, 10.7, 2.0, 0.7], [-7.0, 12.8, 3.6, 0.8],
		[3.0, 16.6, 2.4, 0.8], [5.0, 19.1, 2.8, 0.9], [3.0, 22.0, 2.0, 0.7],
		[1.0, 24.1, 2.4, 0.75], [0.0, 26.6, 3.8, 0.85], [-4.0, 30.6, 2.2, 0.65],
		[-7.0, 32.9, 4.6, 0.8],
	]
	# Colchão: Dm — Bb — F — A (graus graves, troca a cada ~9,4s).
	var acordes: Array = [
		[-19.0, -12.0, -7.0], [-15.0, -8.0, -4.0],
		[-16.0, -9.0, -4.0], [-12.0, -5.0, -1.0],
	]
	return _render_cordas(notas, acordes, 37.6, true, 0.34, 0.05, 9.4)


static func violino_recomposicao() -> AudioStreamWAV:
	return _cacheado("violino_recomposicao", _violino_recomposicao_impl)


static func _violino_recomposicao_impl() -> AudioStreamWAV:
	# Frase curta e própria pra recomposição (não é o loop do menu):
	# sobe com esforço, segura, e pousa — 16s, sem loop, colchão mínimo.
	var notas: Array = [
		[0.0, 0.0, 2.9, 0.68], [3.0, 3.1, 2.5, 0.74], [5.0, 5.8, 3.8, 0.86],
		[3.0, 9.8, 2.3, 0.62], [0.0, 12.3, 3.7, 0.7],
	]
	var acordes: Array = [[-19.0, -12.0], [-16.0, -9.0]]
	return _render_cordas(notas, acordes, 16.0, false, 0.32, 0.028, 8.0)


# ---------------------------------------------------------------- ambientes
static func vento() -> AudioStreamWAV:
	return _com_trim("vento", _cacheado("vento", _vento_impl), 14.0)


static func _vento_impl() -> AudioStreamWAV:
	var dur: float = 6.0
	var fade: float = 0.8
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.015)
		var rajada: float = 0.55 + 0.45 * sin(TAU * 0.11 * t) * sin(TAU * 0.043 * t + 1.7)
		amostras[i] = suave * 0.16 * rajada
	return _wav(_fechar_loop(amostras, fade), true)


static func grilos() -> AudioStreamWAV:
	return _com_trim("grilos", _cacheado("grilos", _grilos_impl), 16.0, 0.0, 0.0, true)


static func _grilos_impl() -> AudioStreamWAV:
	# Grilos do gramado ao entardecer (praça do menu): dois cantos
	# agudos em tremolo com janelas de frase, loop de 5s com fases
	# inteiras — a emenda é contínua, sem estalo. Mesma síntese que o
	# main_menu fazia localmente (amostras idênticas), agora com cache
	# em memória e em disco como os demais sons.
	var dur: float = 5.0
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var soma: float = 0.0
		# Grilo perto (frases longas) e grilo longe (frases curtas).
		var janela1: float = clampf(sin(TAU * 0.4 * t) * 2.4, 0.0, 1.0)
		var pulso1: float = maxf(sin(TAU * 18.0 * t), 0.0)
		soma += 0.05 * janela1 * pulso1 * sin(TAU * 4200.0 * t)
		var janela2: float = clampf(sin(TAU * 0.6 * t + 2.1) * 2.8, 0.0, 1.0)
		var pulso2: float = maxf(sin(TAU * 23.0 * t + 1.3), 0.0)
		soma += 0.028 * janela2 * pulso2 * sin(TAU * 5100.0 * t)
		amostras[i] = soma
	return _wav(amostras, true)


static func tv_noticias() -> AudioStreamWAV:
	return _com_trim("tv_noticias", _cacheado("tv_noticias", _tv_noticias_impl), -3.0, 0.0, 0.0, true)


static func _tv_noticias_impl() -> AudioStreamWAV:
	# Jornal na mesma sala: voz presente mas ininteligível, leve eco de
	# sala (cópia atrasada) e zumbido de fundo da TV. Loop de 10s.
	var dur: float = 10.0
	var fade: float = 0.7
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	_somar_voz_tv(amostras, 0.17, 0.2, 0.4)
	var atraso: int = int(0.09 * float(TAXA))
	for i: int in range(total - 1, atraso, -1):
		amostras[i] += amostras[i - atraso] * 0.16
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		amostras[i] += 0.004 * sin(TAU * 120.0 * t)
	return _wav(_fechar_loop(amostras, fade), true)


static func ambiente_sala() -> AudioStreamWAV:
	return _com_trim("ambiente_sala_v2", _cacheado("ambiente_sala_v2", _ambiente_sala_impl), 3.0)


static func _ambiente_sala_impl() -> AudioStreamWAV:
	# Noite na sala: ventilador, TV num programa qualquer (abafada),
	# geladeira ligando/desligando na cozinha, relógio de parede e
	# grilos lá fora. Normalidade — sem música. Loop de 9s.
	var dur: float = 9.0
	var fade: float = 0.8
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	_somar_ventilador(amostras, 0.055, rng)
	_somar_voz_tv(amostras, 0.05, 0.07, 1.9)
	_somar_geladeira(amostras, 0.020, 13.0, 4.0, rng)
	_somar_relogio(amostras, 0.012, 0.35)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		# Grilos: tremolo agudo bem baixinho, com pausas.
		var janela: float = clampf(sin(TAU * 0.14 * t + 1.0) * 2.2, 0.0, 1.0)
		var pulso: float = maxf(sin(TAU * 13.0 * t), 0.0)
		amostras[i] += 0.007 * janela * pulso * sin(TAU * 4300.0 * t)
	return _wav(_fechar_loop(amostras, fade), true)


static func jantar() -> AudioStreamWAV:
	return _com_trim("jantar_v2", _cacheado("jantar_v2", _jantar_impl), 4.0)


static func _jantar_impl() -> AudioStreamWAV:
	## Ambiente do jantar: talheres/pratos espaçados, copo, arrastar de
	## prato, TV distante atrás da parede, ventilador. Sem música —
	## normalidade, como pede o roteiro. Loop de 10s.
	var dur: float = 10.0
	var fade: float = 0.8
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31415
	_somar_ventilador(amostras, 0.04, rng)
	_somar_voz_tv(amostras, 0.042, 0.035, 2.6)  # TV na sala, atrás da parede
	_somar_geladeira(amostras, 0.016, 15.0, 9.0, rng)
	# Talheres: pings metálicos curtos, espaçados como gente comendo.
	for k: int in 30:
		var quando: float = rng.randf() * (dur + fade)
		_ping(amostras, quando, rng.randf_range(2300.0, 4300.0), rng.randf_range(0.012, 0.045), rng.randf_range(38.0, 70.0))
	# Copos pousando na mesa: ping mais grave e redondo.
	for k: int in 3:
		_ping(amostras, rng.randf() * (dur + fade), rng.randf_range(1150.0, 1450.0), 0.03, 22.0)
	# Garfo raspando o prato: ruído agudo curto.
	for k: int in 6:
		var inicio: int = int(rng.randf() * (dur + fade - 0.3) * float(TAXA))
		var suave: float = 0.0
		for j: int in int(0.22 * float(TAXA)):
			var t: float = float(j) / float(TAXA)
			suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.55)
			amostras[inicio + j] += suave * 0.016 * sin(PI * t / 0.22)
	return _wav(_fechar_loop(amostras, fade), true)


static func tensao_baixa() -> AudioStreamWAV:
	return _com_trim("tensao_baixa", _cacheado("tensao_baixa", _tensao_baixa_impl), 4.0)


static func _tensao_baixa_impl() -> AudioStreamWAV:
	# Tensão discreta dos momentos finais: sub grave com batimento lento,
	# quase mais sentido que ouvido. Loop de 12s.
	var dur: float = 12.0
	var fade: float = 1.0
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.008)
		var inchaco: float = 0.62 + 0.38 * sin(TAU * 0.07 * t - 1.2)
		amostras[i] = inchaco * (0.055 * sin(TAU * 41.2 * t) + 0.03 * sin(TAU * 61.7 * t + 0.4) + suave * 0.02)
	return _wav(_fechar_loop(amostras, fade), true)


static func apagao_zumbido() -> AudioStreamWAV:
	return _com_trim("apagao_zumbido", _cacheado("apagao_zumbido", _apagao_zumbido_impl), 4.0)


static func _apagao_zumbido_impl() -> AudioStreamWAV:
	# Depois do estrondo: zumbido de ouvido, coração, respiração curta e
	# estrondos abafados de longe. Loop de 7s.
	var dur: float = 7.0
	var fade: float = 0.9
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	var suave: float = 0.0
	var respiracao: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.004)
		respiracao = lerpf(respiracao, (rng.randf() * 2.0 - 1.0), 0.06)
		var zumbido: float = 0.024 * sin(TAU * 3650.0 * t) * (0.62 + 0.38 * sin(TAU * 0.19 * t))
		# Coração: tum-tum a cada ~1,05s.
		var ciclo: float = fmod(t, 1.05)
		var batida: float = 0.055 * exp(-ciclo * 14.0) * sin(TAU * 54.0 * t)
		batida += 0.04 * exp(-maxf(ciclo - 0.22, 0.0) * 16.0) * (1.0 if ciclo > 0.22 else 0.0) * sin(TAU * 50.0 * t)
		# Respiração presa: sobe e desce a cada ~3,4s.
		var folego: float = pow(maxf(sin(PI * fmod(t, 3.4) / 3.4), 0.0), 2.0)
		amostras[i] = zumbido + batida + respiracao * 0.02 * folego + suave * 0.035
	return _wav(_fechar_loop(amostras, fade), true)


static func passaros_manha() -> AudioStreamWAV:
	return _com_trim("passaros_manha", _cacheado("passaros_manha", _passaros_manha_impl), 4.0)


static func _passaros_manha_impl() -> AudioStreamWAV:
	# Pássaros de manhã de bairro: piados curtos espaçados sobre ar limpo.
	var dur: float = 8.0
	var fade: float = 0.6
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.01)
		var soma: float = suave * 0.012
		for piado: int in 15:
			var inicio: float = float(piado) * 0.57 + 0.13 * sin(float(piado) * 2.7)
			var local: float = t - inicio
			if local >= 0.0 and local < 0.16:
				var f: float = 2900.0 + 700.0 * sin(local * 55.0 + float(piado))
				soma += 0.045 * sin(TAU * f * local) * sin(PI * local / 0.16)
		amostras[i] = soma
	return _wav(_fechar_loop(amostras, fade), true)


# ------------------------------------------------------------------ eventos
static func aviao_distante() -> AudioStreamWAV:
	return _com_trim("aviao_distante", _cacheado("aviao_distante", _aviao_distante_impl), 2.0)


static func _aviao_distante_impl() -> AudioStreamWAV:
	# Som grave de avião muito longe, crescendo por 7s (quem corta é o
	# silêncio antes da explosão, não o fim do arquivo).
	var dur: float = 7.0
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 747
	var suave: float = 0.0
	var fase: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var cresce: float = pow(t / dur, 1.55)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.012)
		var f: float = lerpf(58.0, 47.0, t / dur)  # doppler discreto
		fase += TAU * f / float(TAXA)
		var motor: float = 0.5 * sin(fase) + 0.28 * sin(fase * 2.0) + 0.12 * sin(fase * 3.0)
		var tremida: float = 0.85 + 0.15 * sin(TAU * 0.6 * t)
		amostras[i] = cresce * tremida * (motor * 0.16 + suave * 0.13)
	return _wav(amostras, false)


static func explosao() -> AudioStreamWAV:
	return _cacheado("explosao", _explosao_impl)


static func _explosao_impl() -> AudioStreamWAV:
	# O clarão não tem som: 0,32s de silêncio, depois o estalo, o
	# estrondo grave que desce de tom, vidro estilhaçando atrasado,
	# a casa cedendo em baques e a poeira assentando. 5,2s.
	var dur: float = 5.2
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	var inicio_estrondo: float = 0.32
	# Estrondo: sub que desce 46→27 Hz + rumble filtrado longo.
	var grave: float = 0.0
	var fase_sub: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		if t < inicio_estrondo:
			continue
		var u: float = t - inicio_estrondo
		var ruido: float = (rng.randf() * 2.0 - 1.0)
		grave = lerpf(grave, ruido, 0.02)
		fase_sub += TAU * lerpf(46.0, 27.0, clampf(u / 2.2, 0.0, 1.0)) / float(TAXA)
		var ataque: float = clampf(u / 0.025, 0.0, 1.0)
		var onda: float = ataque * (0.62 * sin(fase_sub) * exp(-u * 1.05) + grave * 0.8 * exp(-u * 0.8))
		# Estalo inicial agudo (a onda de choque chegando).
		onda += (ruido - grave) * 0.42 * exp(-u * 16.0)
		# Segundo baque: a casa cedendo.
		if u > 0.55:
			var v: float = u - 0.55
			onda += 0.34 * sin(TAU * 34.0 * v) * exp(-v * 2.4) * clampf(v / 0.04, 0.0, 1.0)
		amostras[i] = onda
	# Vidro: dezenas de estilhaços atrasados em relação ao clarão.
	for k: int in 42:
		var quando: float = inicio_estrondo + 0.12 + pow(rng.randf(), 1.6) * 1.5
		_ping(amostras, quando, rng.randf_range(2700.0, 6300.0), rng.randf_range(0.012, 0.05), rng.randf_range(26.0, 55.0))
	# Escombros caindo: baques abafados espaçados na cauda.
	for k: int in 8:
		var inicio: int = int((inicio_estrondo + 0.8 + rng.randf() * 2.6) * float(TAXA))
		var suave: float = 0.0
		for j: int in int(0.28 * float(TAXA)):
			if inicio + j >= total:
				break
			var t: float = float(j) / float(TAXA)
			suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.03)
			amostras[inicio + j] += suave * 0.22 * exp(-t * 9.0)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		amostras[i] *= clampf((dur - t) / 0.7, 0.0, 1.0)
	return _wav(amostras, false)


static func tv_interferencia() -> AudioStreamWAV:
	return _cacheado("tv_interferencia", _tv_interferencia_impl)


static func _tv_interferencia_impl() -> AudioStreamWAV:
	# Interferência na transmissão: estática em rajadas, zumbido de rede
	# e um apito que desce — a imagem falha junto (diretor pisca a tela).
	var dur: float = 1.9
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var suave: float = 0.0
	var fase_apito: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var ruido: float = (rng.randf() * 2.0 - 1.0)
		suave = lerpf(suave, ruido, 0.3)
		# Rajadas com cortes secos (sinal caindo e voltando).
		var rajada: float = 1.0 if fmod(t * 2.7 + 0.4 * sin(t * 9.0), 1.0) < 0.62 else 0.12
		fase_apito += TAU * lerpf(1250.0, 320.0, t / dur) / float(TAXA)
		var ponta: float = clampf(minf(t, dur - t) / 0.12, 0.0, 1.0)
		amostras[i] = ponta * rajada * ((ruido - suave) * 0.11 + 0.035 * sin(TAU * 60.0 * t) + 0.02 * sin(fase_apito))
	return _wav(amostras, false)


static func risada_suave() -> AudioStreamWAV:
	return _com_trim("risada_suave", _cacheado("risada_suave", _risada_suave_impl), 2.0)


static func _risada_suave_impl() -> AudioStreamWAV:
	# Risada de mesa abafada: três vozes em pulsos de "há" fora de fase,
	# bem filtradas — presença, não caricatura. Tocar baixo.
	var dur: float = 1.7
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var vozes: Array = [[128.0, 0.0, 5.2], [164.0, 0.09, 5.9], [208.0, 0.17, 6.6]]
	var filtrado: float = 0.0
	var fases: Array = [0.0, 0.0, 0.0]
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var soma: float = 0.0
		for v: int in vozes.size():
			var voz: Array = vozes[v]
			var local: float = t - float(voz[1])
			if local < 0.0:
				continue
			var pulso: float = pow(maxf(sin(PI * fmod(local * float(voz[2]), 1.0)), 0.0), 1.6)
			var cai: float = exp(-local * 1.5) * clampf(local / 0.06, 0.0, 1.0)
			fases[v] = float(fases[v]) + TAU * float(voz[0]) * (1.0 - 0.05 * local) / float(TAXA)
			var f: float = float(fases[v])
			soma += pulso * cai * (sin(f) + 0.55 * sin(f * 2.0) + 0.8 * sin(f * 4.0))
		filtrado = lerpf(filtrado, soma + (rng.randf() * 2.0 - 1.0) * 0.12, 0.14)
		amostras[i] = filtrado * 0.11 * clampf(minf(t, dur - t) / 0.15, 0.0, 1.0)
	return _wav(amostras, false)


static func celular_vibra() -> AudioStreamWAV:
	return _com_trim("celular_vibra", _cacheado("celular_vibra", _celular_vibra_impl), -2.0)


static func _celular_vibra_impl() -> AudioStreamWAV:
	# Vibração sobre o sofá/mesa: motor grave + chocalho, dois pulsos.
	var dur: float = 0.95
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 222
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var pulso: float = 1.0 if fmod(t, 0.48) < 0.3 else 0.0
		pulso *= clampf(minf(fmod(t, 0.48), 0.3 - fmod(t, 0.48)) / 0.03, 0.0, 1.0)
		var chocalho: float = (rng.randf() * 2.0 - 1.0) * (0.5 + 0.5 * sin(TAU * 95.0 * t))
		amostras[i] = pulso * (0.13 * sin(TAU * 168.0 * t) + chocalho * 0.035)
	return _wav(amostras, false)


static func celular_notificacao() -> AudioStreamWAV:
	return _com_trim("celular_notificacao", _cacheado("celular_notificacao", _celular_notificacao_impl), 3.0)


static func _celular_notificacao_impl() -> AudioStreamWAV:
	# Dois blips curtos e macios (mensagem chegando), sem copiar app nenhum.
	var dur: float = 0.42
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var soma: float = 0.0
		if t < 0.16:
			soma += 0.11 * sin(TAU * 880.0 * t) * exp(-t * 22.0)
		if t >= 0.13:
			var u: float = t - 0.13
			soma += 0.11 * sin(TAU * 1318.0 * u) * exp(-u * 20.0)
		amostras[i] = soma
	return _wav(amostras, false)


static func celular_tecla() -> AudioStreamWAV:
	return _cacheado("celular_tecla", _celular_tecla_impl)


static func _celular_tecla_impl() -> AudioStreamWAV:
	# Digitando: três toques secos bem baixinhos.
	var dur: float = 0.3
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 333
	for toque: int in 3:
		var inicio: int = int((0.02 + float(toque) * 0.09) * float(TAXA))
		for j: int in int(0.03 * float(TAXA)):
			var t: float = float(j) / float(TAXA)
			amostras[inicio + j] += (rng.randf() * 2.0 - 1.0) * 0.05 * exp(-t * 160.0)
	return _wav(amostras, false)


static func passos_casa() -> AudioStreamWAV:
	return _com_trim("passos_casa", _cacheado("passos_casa", _passos_casa_impl), 4.0)


static func _passos_casa_impl() -> AudioStreamWAV:
	# Passos descalços/de meia no piso da casa: baque macio alternado.
	var dur: float = 2.6
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 444
	for passo_i: int in 5:
		var inicio: int = int((0.1 + float(passo_i) * 0.52) * float(TAXA))
		var ganho: float = 0.16 if passo_i % 2 == 0 else 0.13
		var suave: float = 0.0
		for j: int in int(0.18 * float(TAXA)):
			var t: float = float(j) / float(TAXA)
			suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.16)
			amostras[inicio + j] += ganho * exp(-t * 20.0) * (suave + 0.55 * sin(TAU * 88.0 * t))
	return _wav(amostras, false)


static func chiado_radio() -> AudioStreamWAV:
	return _com_trim("chiado_radio", _cacheado("chiado_radio", _chiado_radio_impl), 6.0, 0.0, 0.0, true)


static func _chiado_radio_impl() -> AudioStreamWAV:
	var dur: float = 3.0
	var fade: float = 0.4
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var ruido: float = (rng.randf() * 2.0 - 1.0)
		suave = lerpf(suave, ruido, 0.12)
		var corte: float = 0.72 + 0.28 * sin(TAU * 13.0 * t) * sin(TAU * 2.3 * t)
		amostras[i] = (ruido - suave * 0.7) * 0.05 * corte
	return _wav(_fechar_loop(amostras, fade), true)


static func radio_fragmento() -> AudioStreamWAV:
	return _com_trim("radio_fragmento", _cacheado("radio_fragmento", _radio_fragmento_impl), 3.0, 0.05, 0.25)


static func _radio_fragmento_impl() -> AudioStreamWAV:
	# Voz picotada pelo chiado: sílabas sintéticas cortadas, sem fingir
	# dublagem — a legenda carrega o sentido, o som carrega a falha.
	# Janelas onde a voz "passa" têm clique de squelch nas bordas.
	var dur: float = 7.0
	var total: int = int(dur * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var suave: float = 0.0
	var fase_radio: float = 0.0
	var janelas: Array = [[0.2, 0.78], [1.28, 1.72], [2.52, 3.18], [4.18, 4.62], [5.32, 6.08]]
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var ruido: float = (rng.randf() * 2.0 - 1.0)
		suave = lerpf(suave, ruido, 0.3)
		var passa: float = 0.0
		for janela: Array in janelas:
			var abre: float = float(janela[0])
			var fecha: float = float(janela[1])
			if t >= abre and t <= fecha:
				passa = clampf(minf(t - abre, fecha - t) / 0.05, 0.0, 1.0)
		var f0: float = 118.0 + 24.0 * sin(TAU * 2.6 * t) + 9.0 * sin(TAU * 5.1 * t)
		fase_radio += TAU * f0 / float(TAXA)
		var seno_r: float = sin(fase_radio)
		var voz: float = 0.15 * seno_r + 0.18 * seno_r * cos(fase_radio) + 0.11 * sin(fase_radio * 4.0)
		voz *= 0.6 + 0.4 * sin(TAU * 9.0 * t)
		amostras[i] = (ruido - suave * 0.6) * 0.055 * (1.0 - passa * 0.55) + voz * passa
	for janela: Array in janelas:
		for borda: float in [float(janela[0]), float(janela[1])]:
			var inicio: int = int(borda * float(TAXA))
			for j: int in int(0.025 * float(TAXA)):
				if inicio + j < total:
					var t: float = float(j) / float(TAXA)
					amostras[inicio + j] += (rng.randf() * 2.0 - 1.0) * 0.09 * exp(-t * 180.0)
	return _wav(amostras, false)


static func passo() -> AudioStreamWAV:
	# Legado (gameplay antigo): agora é o passo de concreto sem o
	# estalo inicial que a versão anterior tinha (primeira amostra
	# já nascia em ~0,09).
	return passo_superficie("concreto", 0)


# ------------------------------------------------- movimento: passo/escalada
## Superfícies reconhecidas pelo player (scripts/player.gd classifica
## pelo rótulo do colisor): asfalto, concreto, entulho, terra, madeira,
## metal, piso (cerâmica/tapete de casa), vegetacao, vidro (caco sob a
## sola — loja/mercado depois), areia (praia/obra) e agua (poça/canal
## raso: splash curto). Qualquer outra cai em concreto. `variacao`
## 0..2 alterna o grão pra não repetir o mesmo passo em loop; tudo
## cacheado (repetir não ressintetiza).
const SUPERFICIES: Array[String] = ["asfalto", "concreto", "entulho",
	"terra", "madeira", "metal", "piso", "vegetacao",
	"vidro", "areia", "agua", "tapete", "ceramica"]


static func _normalizar_superficie(superficie: String) -> String:
	return superficie if superficie in SUPERFICIES else "concreto"


## Grupo acústico da escalada: mão/pé em concreto/asfalto/piso soam
## parecido; agrupar limita o cache (3 tipos x 5 eventos x 4 grupos
## x 2 variações no pior caso, e só o que for usado é sintetizado).
static func _grupo_superficie(superficie: String) -> String:
	match _normalizar_superficie(superficie):
		"madeira":
			return "madeira"
		"metal":
			return "metal"
		"entulho", "terra", "vegetacao", "areia", "agua":
			return "solto"
		_:
			return "duro"


static func _semente(texto: String, variacao: int) -> int:
	var h: int = 2166136261 % 1000003
	for i: int in texto.length():
		h = (h * 16777619 + texto.unicode_at(i)) % 1000003
	return h + variacao * 7919


## Impacto curto somado às amostras: baque grave (seno que cai de tom)
## + ruído filtrado com decay. `alfa` baixo = abafado (terra/tecido),
## alto = seco/áspero (concreto/asfalto). Envelope nasce em zero.
static func _somar_impacto(amostras: PackedFloat32Array, inicio_s: float,
		ganho: float, freq: float, decay: float, alfa: float,
		rng: RandomNumberGenerator, dur_max_s: float = 0.45) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(float(TAXA) * minf(dur_max_s, 5.0 / decay))
	var suave: float = 0.0
	var fase: float = 0.0
	var ataque_n: float = 0.004 * float(TAXA)
	# Envelope exponencial iterativo (sem exp() por amostra: síntese
	# fria de um passo caía pra ~10ms no entulho, medido).
	var env: float = 1.0
	var env_passo: float = exp(-decay / float(TAXA))
	var passo_fase: float = TAU * freq / float(TAXA)
	for j: int in dur_n:
		var i: int = inicio + j
		env *= env_passo
		if i < 0 or i >= amostras.size():
			continue
		var ataque: float = clampf(float(j) / ataque_n, 0.0, 1.0)
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, alfa)
		fase += passo_fase * (1.0 - 0.35 * clampf(float(j) * decay * 0.4 / float(TAXA), 0.0, 1.0))
		amostras[i] += ganho * ataque * env * (suave * 0.85 + sin(fase) * 0.6)


## Arrasto/roupa: ruído sem o grave (passa-alta de um polo) com
## envelope que incha e murcha — tecido roçando, sola raspando, grama.
static func _somar_arrasto(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, alfa: float,
		rng: RandomNumberGenerator) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur_s * float(TAXA))
	var suave: float = 0.0
	var env: float = 0.0
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		if j % 16 == 0:  # envelope lento: recalcula a cada 16 amostras
			var u: float = float(j) / float(maxi(dur_n, 1))
			var seno_env: float = sin(PI * clampf(u, 0.0, 1.0))
			env = seno_env * seno_env
		var ruido: float = rng.randf() * 2.0 - 1.0
		suave = lerpf(suave, ruido, alfa)
		amostras[i] += ganho * env * (ruido - suave)


## Grãos soltos (entulho/terra/areia sob a sola): micro-impactos
## aleatórios espaçados, mais densos no começo do apoio.
static func _somar_graos(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, quantidade: int,
		rng: RandomNumberGenerator) -> void:
	for k: int in quantidade:
		var quando: float = inicio_s + dur_s * pow(rng.randf(), 1.6)
		_somar_impacto(amostras, quando, ganho * rng.randf_range(0.4, 1.0),
			rng.randf_range(300.0, 900.0), rng.randf_range(60.0, 120.0),
			rng.randf_range(0.35, 0.7), rng, 0.07)


## Respiração de esforço: ar filtrado que entra/sai sem voz — só o
## fôlego. `esforco` 0..1 alonga e aprofunda (grande > pequeno).
static func _somar_respiracao(amostras: PackedFloat32Array, inicio_s: float,
		esforco: float, rng: RandomNumberGenerator) -> void:
	var dur_s: float = lerpf(0.34, 0.72, esforco)
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur_s * float(TAXA))
	var suave: float = 0.0
	var env: float = 0.0
	var ganho_resp: float = lerpf(0.05, 0.11, esforco)
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		if j % 32 == 0:  # envelope do fôlego é lento: bloco de 32
			var u: float = float(j) / float(maxi(dur_n, 1))
			# Expira forte no primeiro terço, inspira curto no fim.
			env = pow(sin(PI * clampf(u * 1.35, 0.0, 1.0)), 1.5) \
				+ 0.45 * pow(sin(PI * clampf((u - 0.68) / 0.32, 0.0, 1.0)), 2.0)
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, 0.16)
		amostras[i] += ganho_resp * env * suave


## Passo de uma sola na superfície dada. Pico ~0,2-0,35: quem chama
## dosa volume por velocidade (player usa -17..-10 dB).
## Trim de mix por superfície (Frente BE): a síntese de cada
## material nasceu com RMS espalhado por ~6 dB (piso 0,022 contra
## areia 0,046 — o piso da casa sumia e a areia dominava). O trim
## pós-cache iguala o RMS percebido em ~0,036 mantendo o timbre e
## a ordem natural (areia/água ainda um fio acima pelo arrasto
## longo, vegetação abaixo no pico). Pico resultante ≤ 0,32.
const TRIM_PASSO_DB: Dictionary = {
	"asfalto": 0.2, "concreto": 1.0, "entulho": -0.3, "terra": -1.0,
	"madeira": 2.2, "metal": 2.0, "piso": 4.2, "vegetacao": 0.3,
	"vidro": 2.6, "areia": -2.1, "agua": -1.6,
	"tapete": -1.6, "ceramica": 3.6,
}


## Eco curto de cômodo: duas reflexões fracas (parede perto + parede
## longe) somadas ao passo — é o que separa "piso dentro de casa" de
## "calçada". Ganho baixo: presença, não catedral.
static func _eco_sala(amostras: PackedFloat32Array,
		atraso_s: float, ganho: float) -> void:
	for reflexao: Array in [[atraso_s, ganho], [atraso_s * 2.3, ganho * 0.45]]:
		var atraso: int = int(float(reflexao[0]) * float(TAXA))
		var g: float = float(reflexao[1])
		for i: int in range(amostras.size() - 1, atraso, -1):
			amostras[i] += amostras[i - atraso] * g


static func passo_superficie(superficie: String, variacao: int = 0) -> AudioStreamWAV:
	var sup: String = _normalizar_superficie(superficie)
	var var_n: int = clampi(variacao, 0, 2)
	# Casa (piso/tapete/ceramica) ganhou sintese nova: chave v2 pra o
	# cache em disco nao servir o passo velho; rua continua v1.
	var chave: String = "passo_%s_%d" % [sup, var_n]
	if sup in ["piso", "tapete", "ceramica"]:
		chave += "_v2"
	return _com_trim(chave, _cacheado(chave,
		func() -> AudioStreamWAV: return _passo_superficie_impl(sup, var_n)),
		float(TRIM_PASSO_DB.get(sup, 0.0)))


static func _passo_superficie_impl(sup: String, variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente(sup, variacao)
	var dur: float = 0.24
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	match sup:
		"asfalto":  # áspero e curto, grão fino
			_somar_impacto(amostras, 0.0, 0.30, 95.0, 34.0, 0.5, rng)
			_somar_graos(amostras, 0.0, 0.1, 0.05, 7, rng)
		"entulho":  # pedra/concreto quebrado mexendo sob o pé
			_somar_impacto(amostras, 0.0, 0.26, 80.0, 26.0, 0.4, rng)
			_somar_graos(amostras, 0.0, 0.17, 0.11, 16, rng)
		"terra":  # macio, abafado, sem agudo
			_somar_impacto(amostras, 0.0, 0.30, 68.0, 22.0, 0.12, rng)
			_somar_graos(amostras, 0.0, 0.12, 0.035, 8, rng)
		"madeira":  # batida oca de tábua/porta
			_somar_impacto(amostras, 0.0, 0.24, 165.0, 30.0, 0.22, rng)
			_somar_impacto(amostras, 0.012, 0.10, 330.0, 42.0, 0.3, rng)
		"metal":  # chapa/caçamba: ping grave + baque
			_somar_impacto(amostras, 0.0, 0.22, 110.0, 28.0, 0.45, rng)
			_ping(amostras, 0.0, rng.randf_range(620.0, 780.0), 0.05, 34.0)
		"piso":  # piso de casa: calcanhar + ponta + eco curto da sala
			_somar_impacto(amostras, 0.0, 0.20, 118.0, 40.0, 0.42, rng)
			_somar_impacto(amostras, 0.055, 0.10, 150.0, 52.0, 0.38, rng)
			_ping(amostras, 0.0, rng.randf_range(1300.0, 1650.0), 0.012, 55.0)
			_eco_sala(amostras, 0.045, 0.30)
		"ceramica":  # cerâmica fria (cozinha/banheiro): toque duro e claro
			_somar_impacto(amostras, 0.0, 0.20, 142.0, 50.0, 0.62, rng)
			_somar_impacto(amostras, 0.05, 0.09, 175.0, 58.0, 0.5, rng)
			_ping(amostras, 0.0, rng.randf_range(1900.0, 2400.0), 0.022, 70.0)
			_eco_sala(amostras, 0.038, 0.38)
		"tapete":  # tapete/quarto: baque macio, sem agudo, sem eco
			_somar_impacto(amostras, 0.0, 0.24, 72.0, 30.0, 0.10, rng)
			_somar_arrasto(amostras, 0.01, 0.07, 0.03, 0.06, rng)
		"vegetacao":  # grama/mato: quase só arrasto
			_somar_impacto(amostras, 0.0, 0.13, 60.0, 18.0, 0.1, rng)
			_somar_arrasto(amostras, 0.0, 0.2, 0.10, 0.08, rng)
		"vidro":  # caco trincando sob a sola: grãos agudos + ping fino
			_somar_impacto(amostras, 0.0, 0.20, 120.0, 40.0, 0.6, rng)
			_somar_graos(amostras, 0.0, 0.15, 0.09, 18, rng)
			_ping(amostras, 0.01, rng.randf_range(3400.0, 4600.0), 0.03, 70.0)
			_ping(amostras, 0.06, rng.randf_range(2600.0, 3600.0), 0.02, 80.0)
		"areia":  # afunda e arrasta, sem agudo nenhum
			_somar_impacto(amostras, 0.0, 0.24, 58.0, 18.0, 0.09, rng)
			_somar_arrasto(amostras, 0.0, 0.22, 0.09, 0.05, rng)
			_somar_graos(amostras, 0.0, 0.14, 0.025, 10, rng)
		"agua":  # splash curto: impacto abafado + gotas subindo
			_somar_impacto(amostras, 0.0, 0.26, 92.0, 24.0, 0.3, rng)
			_somar_arrasto(amostras, 0.02, 0.18, 0.12, 0.35, rng)
			_somar_gota(amostras, 0.09, 0.05, 980.0)
			_somar_gota(amostras, 0.15, 0.035, 1240.0)
		_:  # concreto/calçada: seco, definido
			_somar_impacto(amostras, 0.0, 0.30, 105.0, 38.0, 0.42, rng)
			_somar_graos(amostras, 0.0, 0.07, 0.04, 5, rng)
	return _finalizar(amostras)


## Som de um evento da escalada, sincronizado pelo player:
## evento = "maos" (palma apoia), "pe" (sola planta/raspa), "roupa"
## (tecido + mochila reagindo), "respiracao" (esforço) ou "pouso"
## (dois pés + absorção). tipo = pequeno|medio|grande escala ganho,
## duração e fôlego; superficie é a do obstáculo/topo.
static func escalada_som(tipo: String, evento: String,
		superficie: String = "concreto", variacao: int = 0) -> AudioStreamWAV:
	var tipo_n: String = tipo if tipo in ["pequeno", "medio", "grande"] else "medio"
	var evento_n: String = evento if evento in ["maos", "pe", "roupa", "respiracao", "pouso"] else "maos"
	var grupo: String = _grupo_superficie(superficie)
	var var_n: int = clampi(variacao, 0, 1)
	var chave: String = "esc_%s_%s_%s_%d" % [tipo_n, evento_n, grupo, var_n]
	# Trim de mix (Frente BE): respiração nascia ~7 dB abaixo das
	# mãos/roupa e sumia sob o ambiente; pouso já estava no lugar.
	var trim_db: float = {"maos": 1.5, "pe": 0.5, "roupa": 1.5,
		"respiracao": 5.0, "pouso": 0.0}[evento_n]
	return _com_trim(chave, _cacheado(chave,
		func() -> AudioStreamWAV:
			return _escalada_som_impl(tipo_n, evento_n, grupo, var_n)),
		trim_db)


static func _escalada_som_impl(tipo: String, evento: String,
		grupo: String, variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente(tipo + evento + grupo, variacao)
	var esforco: float = {"pequeno": 0.25, "medio": 0.55, "grande": 1.0}[tipo]
	var dur: float = 0.5
	match evento:
		"respiracao":
			dur = lerpf(0.42, 0.85, esforco)
		"pouso":
			dur = 0.55
		"roupa":
			dur = 0.45
		"pe":
			dur = lerpf(0.3, 0.5, esforco)
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	# Parâmetros do material do obstáculo: [freq baque, alfa ruído]
	var mat: Array = {"duro": [100.0, 0.42], "solto": [75.0, 0.3],
		"madeira": [160.0, 0.22], "metal": [115.0, 0.5]}[grupo]
	match evento:
		"maos":
			# Palma espalmada: baque macio + dedos arrastando ao fechar.
			_somar_impacto(amostras, 0.0, lerpf(0.16, 0.30, esforco),
				float(mat[0]), 30.0, float(mat[1]) * 0.7, rng)
			_somar_arrasto(amostras, 0.02, 0.16, 0.05, 0.1, rng)
			if grupo == "solto":
				_somar_graos(amostras, 0.0, 0.14, 0.07, 10, rng)
			elif grupo == "metal":
				_ping(amostras, 0.0, 540.0, 0.035, 30.0)
		"pe":
			# Sola raspa procurando apoio e planta com peso.
			_somar_arrasto(amostras, 0.0, lerpf(0.12, 0.26, esforco),
				0.07, 0.12, rng)
			_somar_impacto(amostras, lerpf(0.08, 0.18, esforco),
				lerpf(0.20, 0.32, esforco), float(mat[0]), 30.0,
				float(mat[1]), rng)
			if grupo == "solto":
				_somar_graos(amostras, 0.05, 0.2, 0.08, 12, rng)
		"roupa":
			# Camisa/calça roçando + mochila batendo nas costas.
			_somar_arrasto(amostras, 0.0, 0.34, lerpf(0.06, 0.11, esforco), 0.07, rng)
			_somar_impacto(amostras, 0.14, lerpf(0.05, 0.12, esforco),
				82.0, 20.0, 0.08, rng)
		"respiracao":
			_somar_respiracao(amostras, 0.0, esforco, rng)
			_somar_arrasto(amostras, 0.05, 0.3, 0.03, 0.07, rng)
		"pouso":
			# Dois pés quase juntos (o segundo absorve), roupa e fôlego.
			_somar_impacto(amostras, 0.0, lerpf(0.26, 0.44, esforco),
				float(mat[0]), 26.0, float(mat[1]), rng)
			_somar_impacto(amostras, 0.055, lerpf(0.18, 0.32, esforco),
				float(mat[0]) * 0.9, 24.0, float(mat[1]) * 0.85, rng)
			_somar_arrasto(amostras, 0.03, 0.3, 0.06, 0.07, rng)
			if grupo == "solto":
				_somar_graos(amostras, 0.0, 0.22, 0.09, 14, rng)
			elif grupo == "metal":
				_ping(amostras, 0.0, 480.0, 0.04, 26.0)
	return _finalizar(amostras)


## Pré-sintetiza os sons de movimento (chamar num momento calmo,
## ex.: deferred no _ready do player, atrás do fade de abertura)
## pra primeira pisada/escalada não pagar a síntese no meio do
## frame — síntese fria custa 3-11ms por som nesta VM (medido),
## o bastante pra engasgar um frame a 60fps no meio do jogo.
## Com o cache em disco, da segunda abertura em diante isto vira
## leitura de arquivo pequeno (~10-25KB por som), bem mais barato.
## Todas as superfícies (variações 0/1) + escalada médio completa
## + pouso/respiração do grande. Retorna quantos ficaram prontos.
static func preaquecer_movimento() -> int:
	var prontos: int = 0
	for sup: String in SUPERFICIES:
		passo_superficie(sup, 0)
		passo_superficie(sup, 1)
		prontos += 2
	for evento: String in ["maos", "pe", "roupa", "respiracao", "pouso"]:
		escalada_som("medio", evento, "concreto", 0)
		prontos += 1
	escalada_som("grande", "pouso", "concreto", 0)
	escalada_som("grande", "respiracao", "concreto", 0)
	return prontos + 2


static func contaminado() -> AudioStreamWAV:
	return _cacheado("contaminado", _contaminado_impl)


static func _contaminado_impl() -> AudioStreamWAV:
	# Respiração áspera + nota grave dissonante: suspense, sem grito genérico.
	var total: int = int(float(TAXA) * 2.6)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, (rng.randf() * 2.0 - 1.0), 0.08)
		var respira: float = pow(maxf(sin(PI * t / 2.6), 0.0), 2.0)
		var grave: float = 0.12 * sin(TAU * 55.0 * t) + 0.07 * sin(TAU * 58.3 * t)
		amostras[i] = (suave * 0.22 + grave) * respira
	return _wav(amostras, false)


static func clique() -> AudioStreamWAV:
	return _com_trim("clique", _cacheado("clique", _clique_impl), -4.0)


static func _clique_impl() -> AudioStreamWAV:
	var total: int = int(float(TAXA) * 0.07)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		amostras[i] = 0.18 * sin(TAU * 660.0 * t) * exp(-t * 60.0)
	return _wav(amostras, false)


static func sirene() -> AudioStreamWAV:
	return _cacheado("sirene", _sirene_impl)


static func _sirene_impl() -> AudioStreamWAV:
	var dur: float = 5.0
	var fade: float = 0.7
	var total: int = int((dur + fade) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var fase: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		fase += TAU * (720.0 + 260.0 * sin(TAU * 0.42 * t)) / float(TAXA)
		amostras[i] = 0.07 * sin(fase)
	return _wav(_fechar_loop(amostras, fade), true)


# ------------------------------------------- interação / combate / IA
## Sons curtos da integração (Frente H): pegar/empurrar/porta, faca,
## tiros (armas do inventário; escassez é do sistema, o som só existe),
## contaminado alertando/atacando/ferido e o Marley levando dano.
## Tudo ruído filtrado + corpo grave — respiração e impacto, nenhuma
## voz fingida. Determinísticos e cacheados como o resto.

static func _ruido_filtrado(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, alfa: float, semente: int,
		ataque_s: float = 0.01) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var inicio: int = int(inicio_s * float(TAXA))
	var total: int = int(dur_s * float(TAXA))
	var suave: float = 0.0
	for j: int in total:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, alfa)
		var env: float = minf(t / maxf(ataque_s, 0.001), 1.0) \
			* pow(1.0 - float(j) / float(maxi(total, 1)), 1.6)
		amostras[i] += suave * ganho * env


static func _corpo_grave(amostras: PackedFloat32Array, inicio_s: float,
		freq: float, ganho: float, decay: float) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var total: int = int(float(TAXA) * minf(0.8, 4.0 / decay))
	var fase: float = 0.0
	for j: int in total:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		# Pitch cai com o impacto (baque, não nota).
		fase += TAU * freq * exp(-t * 6.0) / float(TAXA)
		amostras[i] += ganho * sin(fase) * exp(-t * decay)


static func _novo(dur_s: float) -> PackedFloat32Array:
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur_s * float(TAXA)))
	return amostras


## Pegar item: tecido/ziper curto + toque surdo do objeto na mochila.
static func interagir_pegar() -> AudioStreamWAV:
	return _com_trim("interagir_pegar", _cacheado("interagir_pegar", _interagir_pegar_impl), 2.0)


static func _interagir_pegar_impl() -> AudioStreamWAV:
	var amostras := _novo(0.42)
	_ruido_filtrado(amostras, 0.0, 0.22, 0.20, 0.45, 4101, 0.03)
	_ruido_filtrado(amostras, 0.16, 0.10, 0.12, 0.7, 4102, 0.005)
	_corpo_grave(amostras, 0.20, 120.0, 0.16, 14.0)
	return _finalizar(amostras)


## Empurrar escombro/viga: arrasto grave com grãos caindo.
static func interagir_empurrar() -> AudioStreamWAV:
	return _cacheado("interagir_empurrar", _interagir_empurrar_impl)


static func _interagir_empurrar_impl() -> AudioStreamWAV:
	var amostras := _novo(1.1)
	_ruido_filtrado(amostras, 0.0, 0.85, 0.30, 0.06, 4201, 0.12)
	_ruido_filtrado(amostras, 0.35, 0.5, 0.14, 0.35, 4202, 0.08)
	_corpo_grave(amostras, 0.7, 64.0, 0.22, 7.0)
	return _finalizar(amostras)


## Porta de madeira carregada/apoiada: rangido + batida oca.
static func porta_madeira() -> AudioStreamWAV:
	return _cacheado("porta_madeira", _porta_madeira_impl)


static func _porta_madeira_impl() -> AudioStreamWAV:
	var amostras := _novo(0.9)
	var fase: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t < 0.55:
			fase += TAU * (190.0 + 90.0 * sin(TAU * 2.3 * t)) / float(TAXA)
			amostras[i] += 0.05 * sin(fase) * sin(PI * t / 0.55)
	_ruido_filtrado(amostras, 0.02, 0.4, 0.08, 0.2, 4301, 0.05)
	_corpo_grave(amostras, 0.58, 95.0, 0.30, 10.0)
	_ruido_filtrado(amostras, 0.58, 0.12, 0.16, 0.3, 4302, 0.004)
	return _finalizar(amostras)


## Louça da casa: prato/copo pousando + talher encostando. Variação
## 0..2 alterna o gesto pra interação repetida não virar carimbo.
static func louca_casa(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	var chave: String = "louca_casa_%d" % var_n
	return _com_trim(chave, _cacheado(chave,
		func() -> AudioStreamWAV: return _louca_casa_impl(var_n)), 1.0)


static func _louca_casa_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6100 + variacao * 137
	var amostras := _novo(0.7)
	# Prato pousando: ping cerâmico grave + baque curto da base.
	_ping(amostras, 0.0, rng.randf_range(980.0, 1180.0), 0.10, 26.0)
	_ping(amostras, 0.0, rng.randf_range(2300.0, 2700.0), 0.035, 40.0)
	_corpo_grave(amostras, 0.0, 210.0, 0.10, 30.0)
	# Talher encostando no prato, um instante depois.
	var quando: float = rng.randf_range(0.14, 0.3)
	_ping(amostras, quando, rng.randf_range(3200.0, 4100.0), 0.045, 60.0)
	_ping(amostras, quando + 0.05, rng.randf_range(2600.0, 3300.0), 0.03, 70.0)
	return _finalizar(amostras)


## Rangido de movel ao sentar/levantar (sofa da sala, cadeira da
## mesa): madeira/estrutura cedendo em stick-slip (freq varre e a
## amplitude pulsa irregular), tecido da almofada e baque macio do
## peso no fim (sentar) ou soltura no comeco (levantar). Variacao
## 0..2 muda altura/ritmo pra gesto repetido nao virar carimbo.
## Integracao: encenacao chama no inicio do sentar/levantar.
static func rangido_movel(sentar: bool = true,
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	var chave: String = "rangido_movel_%s_%d" % [
		"sentar" if sentar else "levantar", var_n]
	return _cacheado(chave, func() -> AudioStreamWAV:
		return _rangido_movel_impl(sentar, var_n))


static func _rangido_movel_impl(sentar: bool,
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + variacao * 211 + (0 if sentar else 57)
	var dur: float = 0.85
	var amostras := _novo(dur)
	var base: float = [150.0, 185.0, 128.0][variacao]
	var fase: float = 0.0
	var suave: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		var k: float = t / dur
		# Peso entra (sentar: envelope cresce) ou sai (levantar: cai).
		var peso: float = smoothstep(0.0, 0.75, k) if sentar \
			else 1.0 - smoothstep(0.15, 0.95, k)
		var freq: float = base * (1.0 + 0.35 * sin(TAU * 1.7 * t
			+ float(variacao)) + 0.5 * peso)
		fase += TAU * freq / float(TAXA)
		# Stick-slip: pulsos irregulares em vez de tom liso.
		var deslize: float = pow(0.5 + 0.5 * sin(TAU * 9.0 * t
			+ 2.0 * sin(TAU * 2.3 * t)), 3.0)
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, 0.06)
		amostras[i] += peso * (0.055 * deslize * sin(fase)
			+ 0.02 * deslize * sin(fase * 2.02)
			+ 0.018 * suave)  # tecido/almofada
	if sentar:
		_corpo_grave(amostras, 0.62, 78.0, 0.16, 9.0)
	else:
		_corpo_grave(amostras, 0.05, 88.0, 0.10, 11.0)
	_eco_sala(amostras, 0.05, 0.12)
	return _finalizar(amostras)


## Colher mexendo/raspando no prato ou xicara (jantar): 3-4 toques
## metalicos irregulares + raspada curta entre eles. Diferente da
## louca_casa (prato pousando): aqui e o gesto de comer/mexer.
## Variacao 0..2. Integracao: encenacao do jantar, gesto de comer.
static func colher_prato(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	var chave: String = "colher_prato_%d" % var_n
	return _cacheado(chave, func() -> AudioStreamWAV:
		return _colher_prato_impl(var_n))


static func _colher_prato_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 10300 + variacao * 173
	var amostras := _novo(1.1)
	var quando: float = 0.02
	for toque: int in 3 + (variacao % 2):
		_ping(amostras, quando, rng.randf_range(2900.0, 3900.0),
			rng.randf_range(0.03, 0.055), 55.0)
		_ping(amostras, quando + 0.015,
			rng.randf_range(1500.0, 1900.0), 0.02, 40.0)
		# Raspada da colher no fundo, entre um toque e outro.
		_ruido_filtrado(amostras, quando + 0.05, 0.16, 0.035,
			0.55, 10400 + variacao * 10 + toque, 0.03)
		quando += rng.randf_range(0.22, 0.34)
	_eco_sala(amostras, 0.04, 0.10)
	return _finalizar(amostras)


## Porta interna da casa (não a porta_madeira pesada de fora):
## maçaneta gira (clique metálico), dobradiça curta e batente macio
## ao fechar / respiro ao abrir. `abrir` troca o final.
static func porta_casa(abrir: bool = true) -> AudioStreamWAV:
	var chave: String = "porta_casa_abrir" if abrir else "porta_casa_fechar"
	return _com_trim(chave, _cacheado(chave,
		func() -> AudioStreamWAV: return _porta_casa_impl(abrir)), 1.5)


static func _porta_casa_impl(abrir: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7200 if abrir else 7300
	var amostras := _novo(0.85)
	# Maçaneta: dois cliques metálicos curtos.
	_ping(amostras, 0.0, 1750.0, 0.06, 90.0)
	_ping(amostras, 0.07, 1350.0, 0.05, 90.0)
	_ruido_filtrado(amostras, 0.0, 0.09, 0.05, 0.5, 7201, 0.004)
	# Folha girando: rangido discreto de dobradiça doméstica.
	var fase: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t > 0.1 and t < 0.55:
			fase += TAU * (320.0 + 60.0 * sin(TAU * 3.1 * t)) / float(TAXA)
			amostras[i] += 0.018 * sin(fase) * sin(PI * (t - 0.1) / 0.45)
	if abrir:
		# Ar do cômodo + folha encostando leve na parede.
		_ruido_filtrado(amostras, 0.12, 0.4, 0.035, 0.12, 7202, 0.05)
		_corpo_grave(amostras, 0.62, 120.0, 0.08, 16.0)
	else:
		# Batente + trinco encaixando.
		_corpo_grave(amostras, 0.56, 105.0, 0.22, 14.0)
		_ping(amostras, 0.58, 1500.0, 0.07, 80.0)
		_eco_sala(amostras, 0.04, 0.16)
	return _finalizar(amostras)


## Golpe de faca no ar: whoosh curto descendente (silencioso por design).
static func faca_golpe() -> AudioStreamWAV:
	return _com_trim("faca_golpe", _cacheado("faca_golpe", _faca_golpe_impl), 2.0)


static func _faca_golpe_impl() -> AudioStreamWAV:
	var amostras := _novo(0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var suave: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		var k: float = t / 0.28
		# Alfa varre de agudo pra grave: lâmina cortando o ar.
		suave = lerpf(suave, rng.randf() * 2.0 - 1.0, lerpf(0.85, 0.15, k))
		amostras[i] = suave * 0.22 * sin(PI * k)
	return _finalizar(amostras)


## Impacto em corpo (faca que acerta, empurrão): baque surdo sem gore.
static func impacto_corpo() -> AudioStreamWAV:
	return _cacheado("impacto_corpo", _impacto_corpo_impl)


static func _impacto_corpo_impl() -> AudioStreamWAV:
	var amostras := _novo(0.4)
	_corpo_grave(amostras, 0.0, 82.0, 0.42, 12.0)
	_ruido_filtrado(amostras, 0.0, 0.14, 0.18, 0.18, 4501, 0.004)
	return _finalizar(amostras)


## Tiro de pistola 9mm: estalo + corpo + eco curto de rua.
static func tiro_pistola() -> AudioStreamWAV:
	return _cacheado("tiro_pistola", _tiro_pistola_impl)


static func _tiro_pistola_impl() -> AudioStreamWAV:
	var amostras := _novo(0.85)
	_ruido_filtrado(amostras, 0.0, 0.09, 0.85, 0.9, 4601, 0.001)
	_corpo_grave(amostras, 0.0, 140.0, 0.5, 22.0)
	_ruido_filtrado(amostras, 0.16, 0.4, 0.10, 0.25, 4602, 0.01)
	_ruido_filtrado(amostras, 0.34, 0.35, 0.05, 0.18, 4603, 0.01)
	return _finalizar(amostras)


## Tiro de espingarda: mais grave, mais largo, eco mais longo.
static func tiro_espingarda() -> AudioStreamWAV:
	return _cacheado("tiro_espingarda", _tiro_espingarda_impl)


static func _tiro_espingarda_impl() -> AudioStreamWAV:
	var amostras := _novo(1.2)
	_ruido_filtrado(amostras, 0.0, 0.16, 0.9, 0.55, 4701, 0.001)
	_corpo_grave(amostras, 0.0, 88.0, 0.65, 14.0)
	_ruido_filtrado(amostras, 0.22, 0.6, 0.12, 0.2, 4702, 0.01)
	_ruido_filtrado(amostras, 0.5, 0.5, 0.06, 0.14, 4703, 0.01)
	return _finalizar(amostras)


## Recarga: cliques metálicos secos (pente/fora/dentro).
static func recarga_arma() -> AudioStreamWAV:
	return _com_trim("recarga_arma", _cacheado("recarga_arma", _recarga_arma_impl), 4.0)


static func _recarga_arma_impl() -> AudioStreamWAV:
	var amostras := _novo(1.5)
	_ping(amostras, 0.05, 2100.0, 0.10, 55.0)
	_ruido_filtrado(amostras, 0.3, 0.08, 0.10, 0.6, 4801, 0.003)
	_ping(amostras, 0.85, 1500.0, 0.12, 48.0)
	_corpo_grave(amostras, 1.15, 180.0, 0.14, 26.0)
	_ping(amostras, 1.15, 2600.0, 0.09, 60.0)
	return _finalizar(amostras)


## Contaminado percebeu algo: respiração presa + grunhido grave curto.
## Humano alterado, não monstro: sem grito, sem rugido de zumbi.
static func contaminado_alerta(variacao: int = 0) -> AudioStreamWAV:
	return _cacheado("contaminado_alerta_%d" % (variacao % 2),
		func() -> AudioStreamWAV: return _contaminado_alerta_impl(variacao % 2))


static func _contaminado_alerta_impl(variacao: int) -> AudioStreamWAV:
	var amostras := _novo(0.9)
	var base: float = 98.0 if variacao == 0 else 87.0
	_ruido_filtrado(amostras, 0.0, 0.35, 0.16, 0.12, 4901 + variacao, 0.08)
	var fase: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t > 0.3:
			var k: float = (t - 0.3) / 0.6
			fase += TAU * base * (1.0 + 0.18 * sin(PI * k)) / float(TAXA)
			amostras[i] += 0.13 * sin(fase) * sin(PI * k) \
				+ 0.05 * sin(fase * 2.02) * sin(PI * k)
	return _finalizar(amostras)


## Contaminado ataca (telegraph): avanço respirado + golpe no ar.
static func contaminado_ataque() -> AudioStreamWAV:
	return _com_trim("contaminado_ataque", _cacheado("contaminado_ataque", _contaminado_ataque_impl), 2.0)


static func _contaminado_ataque_impl() -> AudioStreamWAV:
	var amostras := _novo(0.75)
	_ruido_filtrado(amostras, 0.0, 0.4, 0.20, 0.14, 5001, 0.15)
	_ruido_filtrado(amostras, 0.42, 0.22, 0.26, 0.5, 5002, 0.02)
	_corpo_grave(amostras, 0.5, 74.0, 0.2, 11.0)
	return _finalizar(amostras)


## Contaminado ferido recuando: dor abafada, respiração quebrada.
static func contaminado_ferido() -> AudioStreamWAV:
	return _com_trim("contaminado_ferido", _cacheado("contaminado_ferido", _contaminado_ferido_impl), 3.0)


static func _contaminado_ferido_impl() -> AudioStreamWAV:
	var amostras := _novo(1.0)
	_ruido_filtrado(amostras, 0.0, 0.3, 0.22, 0.2, 5101, 0.02)
	_ruido_filtrado(amostras, 0.42, 0.45, 0.13, 0.1, 5102, 0.1)
	var fase: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t < 0.4:
			fase += TAU * 130.0 * exp(-t * 2.2) / float(TAXA)
			amostras[i] += 0.09 * sin(fase) * sin(PI * t / 0.4)
	return _finalizar(amostras)


## Marley leva dano: respiração cortada + tosse seca (sem voz fingida).
static func dano_marley() -> AudioStreamWAV:
	return _com_trim("dano_marley", _cacheado("dano_marley", _dano_marley_impl), 5.0)


static func _dano_marley_impl() -> AudioStreamWAV:
	var amostras := _novo(0.8)
	_ruido_filtrado(amostras, 0.0, 0.16, 0.30, 0.3, 5201, 0.008)
	_ruido_filtrado(amostras, 0.22, 0.13, 0.22, 0.24, 5202, 0.006)
	_ruido_filtrado(amostras, 0.45, 0.3, 0.10, 0.12, 5203, 0.06)
	return _finalizar(amostras)


## Clique da lanterna de peito (liga/desliga, mesmo som).
static func lanterna_clique() -> AudioStreamWAV:
	return _com_trim("lanterna_clique", _cacheado("lanterna_clique", _lanterna_clique_impl), 3.0)


static func _lanterna_clique_impl() -> AudioStreamWAV:
	var amostras := _novo(0.14)
	_ping(amostras, 0.0, 3200.0, 0.10, 80.0)
	_ruido_filtrado(amostras, 0.0, 0.03, 0.14, 0.8, 5301, 0.001)
	_ping(amostras, 0.055, 2100.0, 0.08, 70.0)
	return _finalizar(amostras)


## Checkpoint salvo: harmônico de corda discreto (ré, mesma família do
## violino do menu) — confirma sem virar fanfarra de videogame.
static func nota_checkpoint() -> AudioStreamWAV:
	return _com_trim("nota_checkpoint", _cacheado("nota_checkpoint", _nota_checkpoint_impl), 4.0)


static func _nota_checkpoint_impl() -> AudioStreamWAV:
	var amostras := _novo(1.6)
	var freq: float = _freq(-19.0)  # ré4 abaixo do lá4
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		var env: float = minf(t / 0.04, 1.0) * exp(-t * 2.4)
		amostras[i] = env * (0.10 * sin(TAU * freq * t)
			+ 0.045 * sin(TAU * freq * 2.0 * t)
			+ 0.018 * sin(TAU * freq * 3.01 * t))
	return _finalizar(amostras)


## Pré-aquece os sons de integração (1 chamada fora do caminho quente:
## fim do prólogo) pra nenhum golpe sintetizar no meio do confronto.
static func preaquecer_integracao() -> int:
	var sons: Array = [interagir_pegar(), interagir_empurrar(),
		porta_madeira(), faca_golpe(), impacto_corpo(), tiro_pistola(),
		tiro_espingarda(), recarga_arma(), contaminado_alerta(0),
		contaminado_alerta(1), contaminado_ataque(),
		contaminado_ferido(), dano_marley(), lanterna_clique(),
		nota_checkpoint(), louca_casa(0), louca_casa(1),
		porta_casa(true), porta_casa(false),
		rangido_movel(true, 0), rangido_movel(false, 0),
		colher_prato(0), colher_prato(1)]
	return sons.size()


# ------------------------------------------------------- cidade viva
## Peças de síntese do ambiente urbano. Tudo determinístico (semente
## fixa por som), mono 22050 Hz, render aditivo por janela pros
## eventos (pássaro/latido/rangido só custam no trecho deles) e
## envelope lento recalculado em bloco de 32 amostras nas camas.

## Normaliza o loop final pra um RMS alvo com teto de pico: é o que
## mantém o volume percebido consistente entre eras/áreas (o RMS da
## era depois é menor de propósito — silêncio com valor — e o dB do
## controlador compensa só parte disso).
static func _normalizar_rms(amostras: PackedFloat32Array, rms_alvo: float, pico_max: float) -> void:
	var soma: float = 0.0
	var pico: float = 0.0
	for i: int in amostras.size():
		soma += amostras[i] * amostras[i]
		pico = maxf(pico, absf(amostras[i]))
	if soma <= 0.0 or pico <= 0.0:
		return
	var rms: float = sqrt(soma / float(amostras.size()))
	var escala: float = minf(rms_alvo / rms, pico_max / pico)
	for i: int in amostras.size():
		amostras[i] *= escala


## Fecha um evento único (sem loop): ataque curto e cauda longa até
## zero — entrar/sair nunca estala, mesmo se o controlador cortar.
static func _fechar_evento(amostras: PackedFloat32Array, pico_alvo: float) -> AudioStreamWAV:
	var n: int = amostras.size()
	var ataque_n: int = mini(n, int(0.008 * float(TAXA)))
	var cauda_n: int = mini(n, int(0.09 * float(TAXA)))
	var pico: float = 0.0
	for i: int in n:
		var ganho: float = 1.0
		if i < ataque_n:
			ganho = float(i) / float(maxi(ataque_n, 1))
		if i >= n - cauda_n:
			ganho *= float(n - 1 - i) / float(maxi(cauda_n, 1))
		amostras[i] *= ganho
		pico = maxf(pico, absf(amostras[i]))
	if pico > 0.0:
		var escala: float = pico_alvo / pico
		for i: int in n:
			amostras[i] *= escala
	return _wav(amostras, false)


## Eco curto de rua (parede do outro lado): cópia atrasada e fraca.
## É o que vende "longe" no latido/carros sem precisar de reverb.
static func _eco(amostras: PackedFloat32Array, atraso_s: float, ganho: float) -> void:
	var atraso: int = int(atraso_s * float(TAXA))
	for i: int in range(amostras.size() - 1, atraso, -1):
		amostras[i] += amostras[i - atraso] * ganho


## Cama de vento: grave filtrado + banda média + chiado de folha
## (folha 0..1; era depois usa pouco — copa seca/poeira). Rajadas por
## dois LFOs incomensuráveis. `portao` >= 0 liga os vales longos de
## quase-silêncio da era depois (fase do portão).

static func _somar_cama_vento(amostras: PackedFloat32Array, ganho: float,
		folha: float, fase: float, rng: RandomNumberGenerator,
		portao: float = -1.0) -> void:
	var baixo: float = 0.0
	var medio: float = 0.0
	var rajada: float = 0.5
	var anterior: float = 0.0
	var primeiro: bool = true
	for i: int in range(0, amostras.size(), 2):
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			rajada = 0.42 + 0.58 * (0.5 + 0.5 * sin(TAU * 0.09 * t + fase)) \
				* (0.55 + 0.45 * sin(TAU * 0.037 * t + fase * 2.3))
			if portao >= 0.0:
				var vale: float = 0.5 + 0.5 * sin(TAU * 0.062 * t + portao) \
					* sin(TAU * 0.041 * t + portao * 1.7)
				rajada *= 0.16 + 0.84 * pow(vale, 1.6)
		var ruido: float = rng.randf() * 2.0 - 1.0
		baixo += (ruido - baixo) * 0.024
		medio += (ruido - medio) * 0.17
		var valor: float = ganho * rajada * (baixo * 1.15 + (medio - baixo) * 0.5
			+ (ruido - medio) * folha * 0.16 * rajada)
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += valor if primeiro else (anterior + valor) * 0.5
		anterior = valor
		primeiro = false

## Trânsito muito longe: ronco grave com inchaços lentos (carro que
## passa a duas quadras). Sem motor definido — é fundo de cidade.

static func _somar_transito_longe(amostras: PackedFloat32Array, ganho: float,
		fase: float, rng: RandomNumberGenerator) -> void:
	var grave: float = 0.0
	var inchaco: float = 0.4
	var anterior: float = 0.0
	for i: int in range(0, amostras.size(), 4):
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			inchaco = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TAU * 0.05 * t + fase), 2.0)
		grave += ((rng.randf() * 2.0 - 1.0) - grave) * 0.024
		var valor: float = grave * ganho * inchaco
		amostras[i] += valor
		for k: int in range(1, 4):
			if i + k < amostras.size():
				amostras[i + k] += anterior + (valor - anterior) * float(k) * 0.25
		anterior = valor

## Um canto de pássaro: sílabas com glide de frequência e envelope
## macio. tipo 0 = frase que sobe e desce, 1 = assobio descendente
## (o solitário da era depois), 2 = trinado curto.
static func _somar_passaro(amostras: PackedFloat32Array, inicio_s: float,
		ganho: float, f_base: float, silabas: int, tipo: int,
		rng: RandomNumberGenerator) -> void:
	var quando: float = inicio_s
	for s: int in silabas:
		var dur: float = rng.randf_range(0.07, 0.13) if tipo != 2 else rng.randf_range(0.035, 0.055)
		var inicio: int = int(quando * float(TAXA))
		var dur_n: int = int(dur * float(TAXA))
		var fase: float = 0.0
		var f0: float = f_base * rng.randf_range(0.94, 1.08)
		for j: int in dur_n:
			var i: int = inicio + j
			if i < 0 or i >= amostras.size():
				continue
			var u: float = float(j) / float(maxi(dur_n, 1))
			var glide: float = 1.0
			match tipo:
				0:
					glide = 1.0 + 0.28 * sin(PI * u) - 0.12 * u
				1:
					glide = 1.18 - 0.38 * u
				_:
					glide = 1.0 + 0.18 * sin(TAU * u)
			fase += TAU * f0 * glide / float(TAXA)
			var env: float = pow(sin(PI * u), 1.5)
			amostras[i] += ganho * env * (sin(fase) + 0.16 * sin(fase * 2.0))
		quando += dur + rng.randf_range(0.05, 0.13) * (0.5 if tipo == 2 else 1.0)


## Um latido: fundamental que cai de tom, harmônicos com formante e
## sopro. `abafado` 0..1 tira harmônico/sopro (cachorro atrás de
## muro/portão — é assim que ele entra nos loops; o evento agendado
## usa menos abafado e mais ganho).
static func _somar_latido(amostras: PackedFloat32Array, inicio_s: float,
		ganho: float, f_base: float, abafado: float,
		rng: RandomNumberGenerator) -> void:
	var dur: float = 0.3
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur * float(TAXA))
	var fase: float = 0.0
	var sopro: float = 0.0
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		var u: float = t / dur
		var f: float = f_base * (1.22 - 0.55 * pow(u, 0.7))
		fase += TAU * f / float(TAXA)
		sopro = lerpf(sopro, rng.randf() * 2.0 - 1.0, 0.3)
		var env: float = clampf(t / 0.012, 0.0, 1.0) * exp(-t * 11.0)
		var corpo: float = sin(fase) + 0.55 * (1.0 - abafado * 0.6) * sin(fase * 2.0) \
			+ 0.4 * (1.0 - abafado * 0.75) * sin(fase * 3.0) \
			+ 0.16 * (1.0 - abafado) * sin(fase * 4.7)
		amostras[i] += ganho * env * (corpo + sopro * 0.35 * (1.0 - abafado * 0.7))


## Voz humana abafada e ininteligível (vizinho no quintal, gente na
## rua): prosódia e ritmo de fala sem nenhuma palavra — passa-baixa
## forte (`alfa` pequeno) apaga a articulação. Nunca é dublagem.

static func _somar_voz_abafada(amostras: PackedFloat32Array, ganho: float,
		alfa: float, fase: float, f0: float, ritmo: float) -> void:
	var filtrado: float = 0.0
	var fase_voz: float = 0.0
	var envelope: float = 0.0
	var passo_fase: float = TAU * f0 / float(TAXA)
	var alfa2: float = 2.0 * alfa - alfa * alfa  # passo de 2 amostras
	var anterior: float = 0.0
	for i: int in range(0, amostras.size(), 2):
		if i % 64 == 0:
			var t: float = float(i) / float(TAXA)
			var ciclo: float = fmod(t + fase, 4.3)
			var frase: float = clampf(ciclo / 0.22, 0.0, 1.0) \
				* clampf((3.4 - ciclo) / 0.35, 0.0, 1.0)
			var silaba: float = 0.5 + 0.5 * sin(TAU * ritmo * t + fase * 9.0
				+ 1.6 * sin(TAU * 0.7 * t + fase))
			envelope = ganho * frase * silaba \
				* (0.72 + 0.28 * sin(TAU * 1.3 * t + fase * 4.0))
			passo_fase = TAU * f0 * (1.0 + 0.13 * sin(TAU * 0.27 * t + fase)
				+ 0.06 * sin(TAU * 1.7 * t)) / float(TAXA)
		fase_voz += passo_fase * 2.0
		var valor: float = 0.0
		if envelope > 0.0001 or absf(filtrado) > 0.0005:
			var fonte: float = sin(fase_voz) + 0.6 * sin(fase_voz * 2.0) \
				+ 0.8 * sin(fase_voz * 4.0) + 0.35 * sin(fase_voz * 6.0)
			filtrado += (fonte - filtrado) * alfa2
			valor = filtrado * envelope
		else:
			filtrado = 0.0
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += (anterior + valor) * 0.5
		anterior = valor

## TV/rádio de janela vizinha: voz abafada + vinhetinha de notas
## macias de vez em quando + zumbido de rede quase inaudível.
static func _somar_tv_janela(amostras: PackedFloat32Array, ganho: float, fase: float) -> void:
	_somar_voz_abafada(amostras, ganho, 0.05, fase, 118.0, 4.1)
	var dur_total: float = float(amostras.size()) / float(TAXA)
	var notas: Array = [659.0, 880.0, 740.0, 587.0]
	var quando: float = 1.3 + fase
	var indice: int = 0
	while quando < dur_total - 0.4:
		var inicio: int = int(quando * float(TAXA))
		var dur_n: int = int(0.34 * float(TAXA))
		var f: float = float(notas[indice % notas.size()])
		for j: int in dur_n:
			var i: int = inicio + j
			if i < 0 or i >= amostras.size():
				continue
			var t: float = float(j) / float(TAXA)
			var env: float = sin(PI * t / 0.34)
			amostras[i] += ganho * 0.5 * env * env \
				* (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t))
		quando += 0.42 if indice % 4 != 3 else 5.6
		indice += 1


## Crianças longe: vozes agudas em rajadas curtas e excitadas, bem
## abafadas — dá pra saber que são crianças brincando, não o que
## dizem. `inicio_s`/`dur_s` delimitam a rajada dentro do buffer.

static func _somar_criancas(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, rng: RandomNumberGenerator) -> void:
	var vozes: Array = [[330.0, 0.0, 5.6], [392.0, 0.7, 6.4], [294.0, 1.5, 5.1]]
	var filtrado: float = 0.0
	var fases: Array = [0.0, 0.0, 0.0]
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur_s * float(TAXA))
	var envelope: float = 0.0
	var anterior: float = 0.0
	for j: int in range(0, dur_n, 2):
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		if j % 32 == 0:
			var u: float = t / dur_s
			envelope = pow(sin(PI * clampf(u, 0.0, 1.0)), 1.4) \
				* (0.55 + 0.45 * sin(TAU * 0.9 * t + 1.0))
		var soma: float = 0.0
		for v: int in vozes.size():
			var voz: Array = vozes[v]
			var local: float = t - float(voz[1])
			if local < 0.0:
				continue
			var pulso: float = pow(maxf(sin(PI * fmod(local * float(voz[2]), 1.0)), 0.0), 2.0)
			var janela: float = clampf(local / 0.15, 0.0, 1.0) \
				* clampf((dur_s - float(voz[1]) - local) / 0.4, 0.0, 1.0)
			fases[v] = float(fases[v]) + TAU * float(voz[0]) \
				* (1.0 + 0.09 * sin(TAU * 2.2 * t + float(v))) * 2.0 / float(TAXA)
			var f: float = float(fases[v])
			soma += pulso * janela * (sin(f) + 0.45 * sin(f * 2.0) + 0.55 * sin(f * 3.0))
		filtrado += ((soma + (rng.randf() * 2.0 - 1.0) * 0.05) - filtrado) * 0.088
		var valor: float = filtrado * ganho * envelope
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += (anterior + valor) * 0.5
		anterior = valor

## Água do canal: ruído em banda média com borbulho lento e pingos
## ocasionais. Serve pras duas eras (o canal continua correndo).

static func _somar_agua(amostras: PackedFloat32Array, ganho: float,
		fase: float, rng: RandomNumberGenerator) -> void:
	var baixo: float = 0.0
	var medio: float = 0.0
	var borbulho: float = 0.6
	var anterior: float = 0.0
	for i: int in range(0, amostras.size(), 2):
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			borbulho = 0.62 + 0.38 * sin(TAU * 0.23 * t + fase) \
				* sin(TAU * 0.11 * t + fase * 3.1)
		var ruido: float = rng.randf() * 2.0 - 1.0
		baixo += (ruido - baixo) * 0.04
		medio += (ruido - medio) * 0.29
		var valor: float = ganho * borbulho * ((medio - baixo) * 0.9 + baixo * 0.35)
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += (anterior + valor) * 0.5
		anterior = valor

## Fogo/fumaça estalando: ronco grave baixo + estalos aleatórios
## (micro-rajadas com decay rápido), alguns maiores e abafados.
## `densidade` = estalos por segundo aprox.
static func _somar_estalos_fogo(amostras: PackedFloat32Array, ganho: float,
		densidade: float, rng: RandomNumberGenerator) -> void:
	var dur_total: float = float(amostras.size()) / float(TAXA)
	var ronco: float = 0.0
	var folego: float = 0.5
	var anterior: float = 0.0
	for i: int in range(0, amostras.size(), 4):
		if i % 64 == 0:
			var t: float = float(i) / float(TAXA)
			folego = 0.55 + 0.45 * sin(TAU * 0.07 * t + 0.8)
		ronco += ((rng.randf() * 2.0 - 1.0) - ronco) * 0.04
		var valor: float = ronco * ganho * 0.55 * folego
		amostras[i] += valor
		for k: int in range(1, 4):
			if i + k < amostras.size():
				amostras[i + k] += anterior + (valor - anterior) * float(k) * 0.25
		anterior = valor
	var quantidade: int = int(densidade * dur_total)
	for k: int in quantidade:
		var inicio: int = int(rng.randf() * dur_total * float(TAXA))
		var grande: bool = rng.randf() < 0.14
		var dur_n: int = int(rng.randf_range(0.004, 0.016) * float(TAXA)) \
			* (3 if grande else 1)
		var amp: float = ganho * rng.randf_range(0.25, 0.9) * (1.5 if grande else 1.0)
		var suave: float = 0.0
		var env: float = 1.0
		var env_passo: float = exp(-1.0 / maxf(float(dur_n) * 0.32, 1.0))
		for j: int in dur_n:
			var i: int = inicio + j
			env *= env_passo
			if i < 0 or i >= amostras.size():
				continue
			var ruido: float = rng.randf() * 2.0 - 1.0
			suave = lerpf(suave, ruido, 0.08 if grande else 0.45)
			amostras[i] += amp * env * (suave if grande else ruido - suave * 0.5)


## Rangido de estrutura/balanço: tom grave que desce com stick-slip
## (a amplitude "gruda e solta" em pulsos) + raspagem. É o som da
## casa/prédio assentando na era depois — e do balanço da quadra.
static func _somar_rangido(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, f_base: float,
		rng: RandomNumberGenerator) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur_s * float(TAXA))
	var fase: float = 0.0
	var raspagem: float = 0.0
	var taxa_pulso: float = rng.randf_range(6.5, 10.5)
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		var u: float = t / dur_s
		var f: float = f_base * (1.0 - 0.24 * u) * (1.0 + 0.05 * sin(TAU * 1.9 * t))
		fase += TAU * f / float(TAXA)
		raspagem = lerpf(raspagem, rng.randf() * 2.0 - 1.0, 0.18)
		var gruda: float = pow(0.5 + 0.5 * sin(TAU * taxa_pulso * t
			+ 1.8 * sin(TAU * 0.8 * t)), 3.0)
		var env: float = pow(sin(PI * clampf(u, 0.0, 1.0)), 1.3)
		var corpo: float = sin(fase) + 0.5 * sin(fase * 2.02) + 0.22 * sin(fase * 3.9)
		amostras[i] += ganho * env * (corpo * (0.35 + 0.65 * gruda)
			+ raspagem * 0.3 * gruda)


## Chapa/placa solta no vento: parciais inarmônicos graves com
## tremulação lenta desencontrada + sopro em banda. Incha e murcha.

static func _somar_chapa(amostras: PackedFloat32Array, inicio_s: float,
		dur_s: float, ganho: float, rng: RandomNumberGenerator) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur_s * float(TAXA))
	var parciais: Array = [[173.0, 0.11, 1.0], [261.0, 0.17, 0.7],
		[389.0, 0.23, 0.45], [527.0, 0.31, 0.28]]
	var sopro: float = 0.0
	var env: float = 0.0
	var tremulas: Array = [1.0, 1.0, 1.0, 1.0]
	var anterior: float = 0.0
	for j: int in range(0, dur_n, 2):
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		if j % 32 == 0:
			var u: float = t / dur_s
			env = pow(sin(PI * clampf(u, 0.0, 1.0)), 1.6) \
				* (0.6 + 0.4 * sin(TAU * 0.4 * t + 0.5))
			for p: int in parciais.size():
				tremulas[p] = 0.55 + 0.45 * sin(TAU * float(parciais[p][1]) * t
					+ float(parciais[p][0]) * 0.01)
		sopro += ((rng.randf() * 2.0 - 1.0) - sopro) * 0.1
		var soma: float = sopro * 0.35
		var dobra: float = 0.6 * sin(TAU * 0.3 * t)
		for p: int in parciais.size():
			soma += float(parciais[p][2]) * float(tremulas[p]) \
				* sin(TAU * float(parciais[p][0]) * t + dobra)
		var valor: float = ganho * env * soma
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += (anterior + valor) * 0.5
		anterior = valor

## Gota caindo em poça/lata: plim curto que sobe de tom.
static func _somar_gota(amostras: PackedFloat32Array, inicio_s: float,
		ganho: float, f_base: float) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(0.14 * float(TAXA))
	var fase: float = 0.0
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		fase += TAU * f_base * (1.0 + 1.1 * clampf(t / 0.05, 0.0, 1.0)) / float(TAXA)
		amostras[i] += ganho * sin(fase) * exp(-t * 42.0) \
			* clampf(t / 0.004, 0.0, 1.0)


## Mar perto do farol: onda longa que incha, quebra (espuma em banda
## média no crista) e recolhe, período ~7,3s com segundo swell
## desencontrado pra não virar metrônomo. `forca` 0..1: era depois o
## mar é o som mais vivo que restou, entra mais presente.
static func _somar_mar(amostras: PackedFloat32Array, ganho: float,
		forca: float, fase: float, rng: RandomNumberGenerator) -> void:
	var baixo: float = 0.0
	var medio: float = 0.0
	var swell: float = 0.4
	var espuma: float = 0.0
	var anterior: float = 0.0
	for i: int in range(0, amostras.size(), 2):
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			var ciclo: float = 0.5 + 0.5 * sin(TAU * 0.137 * t + fase)
			var ciclo2: float = 0.5 + 0.5 * sin(TAU * 0.091 * t + fase * 1.7)
			swell = pow(ciclo, 1.8) * (0.65 + 0.35 * ciclo2)
			# Espuma só no crista e um pouco depois (a quebra atrasa).
			espuma = pow(clampf((ciclo - 0.72) / 0.28, 0.0, 1.0), 1.5) \
				* (0.6 + 0.4 * ciclo2)
		var ruido: float = rng.randf() * 2.0 - 1.0
		baixo += (ruido - baixo) * 0.018
		medio += (ruido - medio) * 0.21
		var valor: float = ganho * (baixo * (0.55 + 1.15 * swell * forca)
			+ (medio - baixo) * (0.10 + 0.55 * espuma * forca)
			+ (ruido - medio) * 0.05 * espuma)
		amostras[i] += valor
		if i + 1 < amostras.size():
			amostras[i + 1] += (anterior + valor) * 0.5
		anterior = valor


## Grasno de corvo: rouco, grave, descendente, com sopro — 1 pulso
## por chamada. É o bicho da era depois (carniça sobre a cidade);
## nunca entra na era antes (guarda em evento_permitido).
static func _somar_corvo(amostras: PackedFloat32Array, inicio_s: float,
		ganho: float, f_base: float, rng: RandomNumberGenerator) -> void:
	var dur: float = 0.42
	var inicio: int = int(inicio_s * float(TAXA))
	var dur_n: int = int(dur * float(TAXA))
	var fase: float = 0.0
	var sopro: float = 0.0
	for j: int in dur_n:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var t: float = float(j) / float(TAXA)
		var u: float = t / dur
		var f: float = f_base * (1.14 - 0.42 * pow(u, 0.8))
		fase += TAU * f / float(TAXA)
		sopro = lerpf(sopro, rng.randf() * 2.0 - 1.0, 0.42)
		# Envelope com "gruda" (áspero) e cauda que morre rouca.
		var env: float = clampf(t / 0.02, 0.0, 1.0) * exp(-t * 5.2) \
			* (0.72 + 0.28 * sin(TAU * 31.0 * t))
		var corpo: float = sin(fase) + 0.62 * sin(fase * 2.0) \
			+ 0.48 * sin(fase * 3.03) + 0.24 * sin(fase * 4.7)
		amostras[i] += ganho * env * (corpo + sopro * 0.55)


## Rádio de vizinho (era antes): música abafada atrás da parede —
## acordeão/forró de longe sem melodia reconhecível (notas macias em
## ritmo de baião bem filtradas) + voz de locutor entre as músicas.
## Presença de casa habitada; some inteiro na era depois.
static func _somar_radio_vizinho(amostras: PackedFloat32Array,
		ganho: float, fase: float) -> void:
	_somar_voz_abafada(amostras, ganho * 0.55, 0.022, fase, 132.0, 4.4)
	var dur_total: float = float(amostras.size()) / float(TAXA)
	# Frase curta original em lá maior, repetida com respiro (rádio).
	var notas: Array = [440.0, 554.0, 659.0, 554.0, 494.0, 440.0,
		370.0, 440.0]
	var filtrado: float = 0.0
	var anterior: float = 0.0
	var quando: float = 0.6 + fase
	var indice: int = 0
	# Render por nota (janela curta), passa-baixa forte = atrás da parede.
	while quando < dur_total - 0.3:
		var inicio: int = int(quando * float(TAXA))
		var dur_n: int = int(0.30 * float(TAXA))
		var f: float = float(notas[indice % notas.size()])
		for j: int in range(0, dur_n, 2):
			var i: int = inicio + j
			if i < 0 or i >= amostras.size():
				continue
			var t: float = float(j) / float(TAXA)
			var env: float = pow(sin(PI * clampf(t / 0.30, 0.0, 1.0)), 1.4)
			var fonte: float = sin(TAU * f * t) \
				+ 0.4 * sin(TAU * f * 2.0 * t) + 0.18 * sin(TAU * f * 3.0 * t)
			filtrado += (fonte * env - filtrado) * 0.055
			var valor: float = filtrado * ganho
			amostras[i] += valor
			if i + 1 < amostras.size():
				amostras[i + 1] += (anterior + valor) * 0.5
			anterior = valor
		quando += 0.34 if indice % 8 != 7 else 3.1
		indice += 1


# ------------------------------------------- loops de era/área (bases)
## Cada base é um loop fechado com crossfade de cauda e RMS
## normalizado. O controlador mistura base + eventos agendados;
## quem chama direto pode usar stream_ambiente(antes, area).

static func _base_antes_rua() -> AudioStreamWAV:
	# Rua viva de bairro: vento nas árvores, trânsito a duas quadras,
	# pássaros, cachorro atrás do muro, vizinhos conversando sem dar
	# pra entender, TV de janela e crianças longe no fim do loop.
	var dur: float = 11.0
	var fade: float = 1.0
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	_somar_cama_vento(amostras, 0.10, 0.75, 0.7, rng)
	_somar_transito_longe(amostras, 0.055, 2.1, rng)
	_somar_voz_abafada(amostras, 0.075, 0.03, 0.4, 126.0, 3.7)
	_somar_voz_abafada(amostras, 0.055, 0.024, 2.6, 174.0, 4.3)
	_somar_tv_janela(amostras, 0.05, 1.2)
	_somar_passaro(amostras, 0.8, 0.055, 3200.0, 4, 0, rng)
	_somar_passaro(amostras, 3.4, 0.04, 2750.0, 3, 0, rng)
	_somar_passaro(amostras, 6.1, 0.06, 3550.0, 6, 2, rng)
	_somar_passaro(amostras, 9.7, 0.045, 3050.0, 3, 0, rng)
	_somar_latido(amostras, 4.6, 0.10, 372.0, 0.75, rng)
	_somar_latido(amostras, 5.15, 0.085, 372.0, 0.75, rng)
	_somar_criancas(amostras, 8.2, 2.8, 0.05, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.048, 0.5)
	return _wav(fechado, true)


static func _base_antes_casa() -> AudioStreamWAV:
	# Dentro de casa, a rua viva através da parede/janela: tudo mais
	# abafado e baixo — camada pra somar sob sala/jantar do prólogo
	# sem competir com TV e diálogo.
	var dur: float = 10.0
	var fade: float = 1.0
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4102
	_somar_cama_vento(amostras, 0.05, 0.22, 1.9, rng)
	_somar_transito_longe(amostras, 0.04, 0.6, rng)
	_somar_voz_abafada(amostras, 0.055, 0.016, 1.1, 132.0, 3.5)
	_somar_tv_janela(amostras, 0.035, 2.9)
	_somar_passaro(amostras, 2.2, 0.028, 3100.0, 3, 0, rng)
	_somar_passaro(amostras, 8.6, 0.024, 2850.0, 2, 0, rng)
	_somar_latido(amostras, 6.4, 0.05, 355.0, 0.9, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.038, 0.42)
	return _wav(fechado, true)


static func _base_antes_quadra() -> AudioStreamWAV:
	# Quadra/praça viva: crianças brincando, pássaros nas árvores,
	# cachorro solto, conversa de banco — menos trânsito que a rua.
	var dur: float = 11.0
	var fade: float = 1.0
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4103
	_somar_cama_vento(amostras, 0.09, 0.9, 2.8, rng)
	_somar_transito_longe(amostras, 0.03, 4.0, rng)
	_somar_criancas(amostras, 0.6, 4.2, 0.085, rng)
	_somar_criancas(amostras, 7.0, 3.4, 0.07, rng)
	_somar_voz_abafada(amostras, 0.05, 0.028, 3.3, 148.0, 3.9)
	_somar_passaro(amostras, 1.6, 0.06, 3350.0, 5, 0, rng)
	_somar_passaro(amostras, 5.2, 0.05, 2900.0, 4, 2, rng)
	_somar_passaro(amostras, 9.8, 0.055, 3150.0, 3, 0, rng)
	_somar_latido(amostras, 6.8, 0.11, 398.0, 0.55, rng)
	_somar_latido(amostras, 7.3, 0.09, 398.0, 0.55, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.048, 0.5)
	return _wav(fechado, true)


static func _base_depois_rua() -> AudioStreamWAV:
	# A mesma rua, morta: vento com vales de quase-silêncio, estalo
	# esparso de fogo longe, um rangido, uma chapa e UM pássaro
	# solitário por loop. Nada de gente, nada de trânsito.
	var dur: float = 13.0
	var fade: float = 1.2
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	_somar_cama_vento(amostras, 0.115, 0.14, 0.4, rng, 1.3)
	_somar_estalos_fogo(amostras, 0.045, 2.2, rng)
	_somar_chapa(amostras, 2.6, 3.4, 0.05, rng)
	_somar_rangido(amostras, 7.1, 2.4, 0.065, 96.0, rng)
	_somar_passaro(amostras, 10.4, 0.05, 2980.0, 2, 1, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.030, 0.45)
	return _wav(fechado, true)


static func _base_depois_casa() -> AudioStreamWAV:
	# Casa destruída por dentro: vento abafado com vales, assobio de
	# fresta nas rajadas, estrutura rangendo, goteira e estalo raro.
	var dur: float = 10.0
	var fade: float = 1.0
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4202
	_somar_cama_vento(amostras, 0.06, 0.06, 2.2, rng, 2.9)
	_somar_estalos_fogo(amostras, 0.028, 1.4, rng)
	# Assobio da fresta: tom fino que só aparece na rajada forte.
	var fase_assobio: float = 0.0
	var forca: float = 0.0
	for i: int in amostras.size():
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			forca = pow(maxf(sin(TAU * 0.062 * t + 2.9), 0.0), 3.0)
		fase_assobio += TAU * (612.0 + 38.0 * sin(TAU * 0.5 * float(i) / float(TAXA))) / float(TAXA)
		amostras[i] += 0.014 * forca * sin(fase_assobio)
	_somar_rangido(amostras, 3.8, 2.8, 0.07, 84.0, rng)
	_somar_rangido(amostras, 8.0, 1.9, 0.05, 104.0, rng)
	_somar_gota(amostras, 1.7, 0.05, 820.0)
	_somar_gota(amostras, 5.9, 0.04, 760.0)
	_somar_gota(amostras, 9.3, 0.045, 880.0)
	_somar_passaro(amostras, 7.6, 0.026, 3050.0, 2, 1, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.026, 0.42)
	return _wav(fechado, true)


static func _base_depois_mercado() -> AudioStreamWAV:
	# Mercado Ultra depois: fogo estalando entre as prateleiras,
	# chapa do telhado, goteira em lata, vento preso no galpão.
	var dur: float = 12.0
	var fade: float = 1.1
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4203
	_somar_cama_vento(amostras, 0.075, 0.08, 1.1, rng, 0.5)
	_somar_estalos_fogo(amostras, 0.115, 7.5, rng)
	_somar_chapa(amostras, 4.2, 3.8, 0.075, rng)
	_somar_rangido(amostras, 9.2, 2.4, 0.06, 90.0, rng)
	_somar_gota(amostras, 2.4, 0.055, 690.0)
	_somar_gota(amostras, 8.1, 0.05, 640.0)
	_somar_gota(amostras, 11.2, 0.045, 720.0)
	_somar_passaro(amostras, 6.7, 0.03, 2920.0, 2, 1, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.034, 0.48)
	return _wav(fechado, true)


static func _base_depois_canal() -> AudioStreamWAV:
	# Canal depois: a água continua, o resto não. Vento, um pássaro
	# ocasional e estalo muito esparso ao fundo.
	var dur: float = 12.0
	var fade: float = 1.1
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4204
	_somar_agua(amostras, 0.105, 0.9, rng)
	_somar_cama_vento(amostras, 0.08, 0.3, 3.4, rng, 4.1)
	_somar_estalos_fogo(amostras, 0.022, 1.1, rng)
	_somar_passaro(amostras, 3.9, 0.045, 3080.0, 2, 1, rng)
	_somar_passaro(amostras, 9.6, 0.038, 2820.0, 3, 0, rng)
	_somar_gota(amostras, 7.2, 0.04, 900.0)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.036, 0.45)
	return _wav(fechado, true)


static func _base_depois_quadra() -> AudioStreamWAV:
	# Quadra depois: o balanço rangendo sozinho no vento onde as
	# crianças estavam — o contraste é o som. Pássaro raro, chapa.
	var dur: float = 12.0
	var fade: float = 1.1
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4205
	_somar_cama_vento(amostras, 0.105, 0.35, 5.0, rng, 2.0)
	_somar_rangido(amostras, 1.8, 2.2, 0.075, 142.0, rng)
	_somar_rangido(amostras, 6.4, 2.2, 0.07, 138.0, rng)
	_somar_rangido(amostras, 9.6, 2.1, 0.065, 146.0, rng)
	_ping(amostras, 3.1, 1180.0, 0.02, 26.0)
	_ping(amostras, 7.7, 1090.0, 0.017, 26.0)
	_somar_estalos_fogo(amostras, 0.03, 1.6, rng)
	_somar_passaro(amostras, 8.2, 0.042, 2960.0, 2, 1, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.030, 0.45)
	return _wav(fechado, true)


static func _base_antes_farol() -> AudioStreamWAV:
	# Praça do farol antes: mar ao fundo, vento nas árvores, pássaros,
	# vizinhos e rádio de janela — a cidade viva com o mar atrás.
	var dur: float = 12.0
	var fade: float = 1.1
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4104
	_somar_mar(amostras, 0.085, 0.75, 0.9, rng)
	_somar_cama_vento(amostras, 0.08, 0.85, 1.6, rng)
	_somar_voz_abafada(amostras, 0.05, 0.026, 2.2, 140.0, 3.8)
	_somar_radio_vizinho(amostras, 0.05, 0.8)
	_somar_passaro(amostras, 1.4, 0.055, 3250.0, 4, 0, rng)
	_somar_passaro(amostras, 5.8, 0.045, 2900.0, 3, 0, rng)
	_somar_passaro(amostras, 10.2, 0.05, 3450.0, 5, 2, rng)
	_somar_latido(amostras, 8.4, 0.07, 380.0, 0.8, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.048, 0.5)
	return _wav(fechado, true)


static func _base_depois_farol() -> AudioStreamWAV:
	# Farol depois: o mar continua (é o som mais vivo que restou),
	# vento com vales de silêncio, UM corvo por loop, fogo estalando
	# longe e a chapa da torre rangendo. Nada de gente.
	var dur: float = 13.0
	var fade: float = 1.2
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4206
	_somar_mar(amostras, 0.11, 1.0, 2.4, rng)
	_somar_cama_vento(amostras, 0.10, 0.12, 0.8, rng, 3.6)
	_somar_estalos_fogo(amostras, 0.035, 1.8, rng)
	_somar_chapa(amostras, 5.2, 3.2, 0.045, rng)
	_somar_rangido(amostras, 10.0, 2.2, 0.05, 122.0, rng)
	_somar_corvo(amostras, 3.1, 0.16, 512.0, rng)
	_somar_corvo(amostras, 3.85, 0.12, 486.0, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.032, 0.45)
	return _wav(fechado, true)


# ------------------------------------------ eventos distantes (únicos)
## Sons de uma vez só que o controlador agenda com intervalos
## aleatórios por era/área. Pico normalizado por som; o volume de
## distância vem do dB da tabela de eventos (bem abaixo do diálogo).

static func cachorro_longe(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 1)
	return _cacheado("ev_cachorro_%d" % var_n,
		func() -> AudioStreamWAV: return _cachorro_longe_impl(var_n))


static func _cachorro_longe_impl(variacao: int) -> AudioStreamWAV:
	# Dois/três latidos de quintal com eco de rua. Tocar a ~-20 dB.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5100 + variacao * 37
	var dur: float = 1.9 if variacao == 0 else 2.4
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	var f: float = 368.0 if variacao == 0 else 424.0
	_somar_latido(amostras, 0.05, 0.5, f, 0.35, rng)
	_somar_latido(amostras, 0.58, 0.44, f * 1.03, 0.35, rng)
	if variacao == 1:
		_somar_latido(amostras, 1.28, 0.36, f * 0.97, 0.4, rng)
	_eco(amostras, 0.17, 0.16)
	return _fechar_evento(amostras, 0.55)


static func carro_passando_longe(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 1)
	return _cacheado("ev_carro_%d" % var_n,
		func() -> AudioStreamWAV: return _carro_passando_impl(var_n))


static func _carro_passando_impl(variacao: int) -> AudioStreamWAV:
	# Carro a uma quadra: aproxima, passa e some (envelope em sino),
	# motor grave com doppler discreto e chiado de pneu no asfalto.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5200 + variacao * 41
	var dur: float = 6.5
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	var f_motor: float = 92.0 if variacao == 0 else 74.0
	var fase: float = 0.0
	var pneu: float = 0.0
	var grave: float = 0.0
	var env: float = 0.0
	var doppler: float = 1.0
	for i: int in amostras.size():
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			var u: float = t / dur
			env = pow(sin(PI * clampf(u, 0.0, 1.0)), 1.7)
			doppler = lerpf(1.07, 0.93, smoothstep(0.38, 0.62, u))
		var ruido: float = rng.randf() * 2.0 - 1.0
		pneu = lerpf(pneu, ruido, 0.22)
		grave = lerpf(grave, ruido, 0.008)
		fase += TAU * f_motor * doppler / float(TAXA)
		var motor: float = 0.55 * sin(fase) + 0.3 * sin(fase * 2.0) \
			+ 0.14 * sin(fase * 3.0)
		amostras[i] = env * (motor * 0.34 + (ruido - pneu) * 0.13 + grave * 0.3)
	_eco(amostras, 0.21, 0.1)
	return _fechar_evento(amostras, 0.5)


static func bicicleta_longe() -> AudioStreamWAV:
	return _cacheado("ev_bicicleta", _bicicleta_longe_impl)


static func _bicicleta_longe_impl() -> AudioStreamWAV:
	# Bicicleta passando: corrente/catraca em tiques, pneu fino e a
	# campainha duas vezes no meio da passagem.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5300
	var dur: float = 4.5
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	var pneu: float = 0.0
	var env: float = 0.0
	for i: int in amostras.size():
		if i % 32 == 0:
			var t: float = float(i) / float(TAXA)
			env = pow(sin(PI * clampf(t / dur, 0.0, 1.0)), 1.5)
		var ruido: float = rng.randf() * 2.0 - 1.0
		pneu = lerpf(pneu, ruido, 0.3)
		amostras[i] = env * (ruido - pneu) * 0.05
	# Catraca: tiques regulares cuja força segue a passagem.
	var quando: float = 0.25
	while quando < dur - 0.2:
		var forca: float = pow(sin(PI * quando / dur), 1.5)
		var inicio: int = int(quando * float(TAXA))
		for j: int in int(0.012 * float(TAXA)):
			var t: float = float(j) / float(TAXA)
			amostras[inicio + j] += (rng.randf() * 2.0 - 1.0) \
				* 0.13 * forca * exp(-t * 320.0)
		quando += rng.randf_range(0.085, 0.115)
	_ping(amostras, 1.9, 2093.0, 0.14, 16.0)
	_ping(amostras, 2.32, 2093.0, 0.11, 16.0)
	return _fechar_evento(amostras, 0.42)


static func criancas_longe() -> AudioStreamWAV:
	return _cacheado("ev_criancas", _criancas_longe_impl)


static func _criancas_longe_impl() -> AudioStreamWAV:
	# Rajada de brincadeira a meia quadra, sobre ar de rua baixinho.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5400
	var dur: float = 5.0
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_cama_vento(amostras, 0.035, 0.6, 1.4, rng)
	_somar_criancas(amostras, 0.3, 4.3, 0.16, rng)
	_eco(amostras, 0.19, 0.12)
	return _fechar_evento(amostras, 0.45)


static func passaro_perto(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 1)
	return _cacheado("ev_passaro_perto_%d" % var_n,
		func() -> AudioStreamWAV: return _passaro_perto_impl(var_n))


static func _passaro_perto_impl(variacao: int) -> AudioStreamWAV:
	# Pássaro na árvore do quintal: frase clara sobre folha mexendo.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5500 + variacao * 53
	var dur: float = 2.3
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_cama_vento(amostras, 0.03, 0.9, 0.9, rng)
	if variacao == 0:
		_somar_passaro(amostras, 0.25, 0.34, 3380.0, 4, 0, rng)
		_somar_passaro(amostras, 1.35, 0.27, 3180.0, 3, 0, rng)
	else:
		_somar_passaro(amostras, 0.3, 0.3, 2860.0, 7, 2, rng)
		_somar_passaro(amostras, 1.5, 0.24, 3050.0, 2, 0, rng)
	return _fechar_evento(amostras, 0.45)


static func passaro_ocasional() -> AudioStreamWAV:
	return _cacheado("ev_passaro_ocasional", _passaro_ocasional_impl)


static func _passaro_ocasional_impl() -> AudioStreamWAV:
	# O pássaro da era depois: duas notas descendentes e silêncio.
	# Sozinho de propósito — não é coro, é sinal de que algo vive.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5600
	var dur: float = 2.8
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_cama_vento(amostras, 0.028, 0.12, 2.6, rng)
	_somar_passaro(amostras, 0.55, 0.26, 3010.0, 2, 1, rng)
	_eco(amostras, 0.23, 0.14)
	return _fechar_evento(amostras, 0.38)


static func rangido_estrutura(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 1)
	return _cacheado("ev_rangido_%d" % var_n,
		func() -> AudioStreamWAV: return _rangido_estrutura_impl(var_n))


static func _rangido_estrutura_impl(variacao: int) -> AudioStreamWAV:
	# A estrutura assenta: rangido longo e, no fim, poeira/grão
	# caindo. Tensão sem susto barato.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5700 + variacao * 61
	var dur: float = 3.4
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_rangido(amostras, 0.15, 2.5, 0.42, 88.0 if variacao == 0 else 117.0, rng)
	_somar_graos(amostras, 2.3, 0.8, 0.05, 14, rng)
	_eco(amostras, 0.16, 0.1)
	return _fechar_evento(amostras, 0.5)


static func chapa_solta() -> AudioStreamWAV:
	return _cacheado("ev_chapa", _chapa_solta_impl)


static func _chapa_solta_impl() -> AudioStreamWAV:
	# Placa/telha solta batendo no vento: tremulação metálica com
	# duas batidas secas quando a rajada pega.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5800
	var dur: float = 3.9
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_chapa(amostras, 0.1, 3.6, 0.34, rng)
	_ping(amostras, 1.45, 337.0, 0.1, 13.0)
	_ping(amostras, 2.7, 452.0, 0.08, 15.0)
	_eco(amostras, 0.18, 0.12)
	return _fechar_evento(amostras, 0.48)


static func escombro_caindo() -> AudioStreamWAV:
	return _cacheado("ev_escombro", _escombro_caindo_impl)


static func _escombro_caindo_impl() -> AudioStreamWAV:
	# Pedra/reboco despencando a alguns metros: grãos em cascata,
	# baques abafados e a poeira assentando no fim.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5900
	var dur: float = 2.5
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_graos(amostras, 0.1, 1.1, 0.09, 26, rng)
	_somar_impacto(amostras, 0.32, 0.3, 72.0, 24.0, 0.3, rng)
	_somar_impacto(amostras, 0.78, 0.22, 64.0, 20.0, 0.24, rng)
	_somar_arrasto(amostras, 1.1, 1.1, 0.05, 0.06, rng)
	_eco(amostras, 0.2, 0.13)
	return _fechar_evento(amostras, 0.5)


static func corvo_longe(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 1)
	return _cacheado("ev_corvo_%d" % var_n,
		func() -> AudioStreamWAV: return _corvo_longe_impl(var_n))


static func _corvo_longe_impl(variacao: int) -> AudioStreamWAV:
	# Dois/três grasnos sobre a rua morta, eco de prédio vazio.
	# Só era depois. Tocar a ~-21 dB: presença, não susto.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6000 + variacao * 67
	var dur: float = 2.6 if variacao == 0 else 3.4
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_cama_vento(amostras, 0.024, 0.1, 1.9, rng)
	var f: float = 528.0 if variacao == 0 else 472.0
	_somar_corvo(amostras, 0.35, 0.42, f, rng)
	_somar_corvo(amostras, 1.15, 0.34, f * 0.95, rng)
	if variacao == 1:
		_somar_corvo(amostras, 2.25, 0.26, f * 1.04, rng)
	_eco(amostras, 0.24, 0.15)
	return _fechar_evento(amostras, 0.5)


static func radio_vizinho() -> AudioStreamWAV:
	return _cacheado("ev_radio_vizinho", _radio_vizinho_impl)


static func _radio_vizinho_impl() -> AudioStreamWAV:
	# Uma janela com rádio ligado na rua viva: música abafada e
	# locutor entre frases, sobre ar de rua baixinho. Só era antes.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6100
	var dur: float = 6.0
	var amostras := PackedFloat32Array()
	amostras.resize(int(dur * float(TAXA)))
	_somar_cama_vento(amostras, 0.03, 0.6, 0.5, rng)
	_somar_radio_vizinho(amostras, 0.30, 0.3)
	_eco(amostras, 0.15, 0.08)
	return _fechar_evento(amostras, 0.42)


# ------------------------------------- mapa era/área + pré-aquecimento
## Áreas reconhecidas. Combinações sem loop próprio caem na mais
## próxima (mercado antes = rua; canal antes = quadra; praça antes =
## quadra, depois = rua — o menu mantém vento+grilos próprios).
const AREAS_AMBIENTE: Array[String] = ["casa", "rua", "quadra",
	"mercado", "canal", "praca", "farol"]


static func normalizar_area_ambiente(antes: bool, area: String) -> String:
	var a: String = area.to_lower()
	if antes:
		match a:
			"casa", "rua", "quadra", "farol":
				return a
			"praca":
				return "farol"  # praça do farol: mar atrás da cidade viva
			"canal":
				return "quadra"
			_:
				return "rua"
	match a:
		"casa", "rua", "quadra", "mercado", "canal", "farol":
			return a
		"praca":
			return "farol"
		_:
			return "rua"


static func chave_ambiente(antes: bool, area: String) -> String:
	return "amb_%s_%s" % ["antes" if antes else "depois",
		normalizar_area_ambiente(antes, area)]


## Loop base da era/área (cacheado em memória e disco).
static func stream_ambiente(antes: bool, area: String) -> AudioStreamWAV:
	match chave_ambiente(antes, area):
		"amb_antes_casa":
			return _cacheado("amb_antes_casa", _base_antes_casa)
		"amb_antes_quadra":
			return _cacheado("amb_antes_quadra", _base_antes_quadra)
		"amb_depois_casa":
			return _cacheado("amb_depois_casa", _base_depois_casa)
		"amb_depois_mercado":
			return _cacheado("amb_depois_mercado", _base_depois_mercado)
		"amb_depois_canal":
			return _cacheado("amb_depois_canal", _base_depois_canal)
		"amb_depois_quadra":
			return _cacheado("amb_depois_quadra", _base_depois_quadra)
		"amb_depois_rua":
			return _cacheado("amb_depois_rua", _base_depois_rua)
		"amb_antes_farol":
			return _cacheado("amb_antes_farol", _base_antes_farol)
		"amb_depois_farol":
			return _cacheado("amb_depois_farol", _base_depois_farol)
		_:
			return _cacheado("amb_antes_rua", _base_antes_rua)


## Volume recomendado da base (o RMS já vem normalizado por era;
## aqui é só o lugar dela na mixagem, abaixo do diálogo).
## Frente BE: +4 dB em tudo (+3 no farol depois, cujo corvo de
## loop já pica em 0,45). Medido: a base antes rua soava a
## RMS efetivo −42,4 dBFS, 20 dB abaixo da voz (−22,5) e 27 dB
## sob ducking — cidade viva inaudível no alto-falante; depois
## rua a −45,5 com vales a −55. Agora: antes ≈ −38,4 (16 dB
## abaixo da voz, −45 sob ducking), depois ≈ −41,5 com vales
## ≈ −51 — antes vivo, depois silêncio com vales, voz sempre
## por cima sem gritar. Casa segue contida (intensidade do
## gameplay 0,45/0,55 por cima disto).
static func volume_ambiente_db(antes: bool, area: String) -> float:
	match chave_ambiente(antes, area):
		"amb_antes_casa":
			return -16.5
		"amb_antes_quadra":
			return -12.5
		"amb_depois_casa":
			return -16.0
		"amb_depois_mercado":
			return -12.0
		"amb_depois_canal":
			return -13.0
		"amb_depois_quadra":
			return -11.5
		"amb_depois_rua":
			return -11.0
		"amb_antes_farol":
			return -12.0
		"amb_depois_farol":
			return -12.0
		_:
			return -12.0


## Eventos agendáveis da era/área:
## [nome, espera_min_s, espera_max_s, volume_db]. Na era depois os
## intervalos são longos de propósito — o silêncio entre eventos é
## parte do desenho, não falta de som.
## Frente BE: +1 a +3 dB por evento (medido: bicicleta/escombro/
## pássaro ocasional/corvo soavam a RMS −48..−51 dBFS, sob a base
## nova; carro e pássaro perto já estavam presentes, sobem pouco).
## Pico efetivo de qualquer evento ≤ ~0,064 — presença sobre a
## base, nunca susto nem competição com a voz (pico 0,31).
static func eventos_ambiente(antes: bool, area: String) -> Array:
	match chave_ambiente(antes, area):
		"amb_antes_casa":
			return [["passaro_perto", 14.0, 28.0, -22.0],
				["cachorro_longe", 25.0, 55.0, -21.0],
				["carro_passando_longe", 22.0, 48.0, -21.0]]
		"amb_antes_quadra":
			return [["passaro_perto", 7.0, 15.0, -18.0],
				["criancas_longe", 12.0, 26.0, -17.0],
				["cachorro_longe", 20.0, 45.0, -19.0],
				["bicicleta_longe", 28.0, 55.0, -19.0]]
		"amb_depois_casa":
			return [["rangido_estrutura", 18.0, 40.0, -19.0],
				["escombro_caindo", 35.0, 70.0, -21.0]]
		"amb_depois_mercado":
			return [["chapa_solta", 16.0, 34.0, -18.0],
				["rangido_estrutura", 22.0, 48.0, -19.0],
				["escombro_caindo", 26.0, 55.0, -19.0],
				["passaro_ocasional", 35.0, 70.0, -22.0]]
		"amb_depois_canal":
			return [["passaro_ocasional", 20.0, 45.0, -19.0],
				["rangido_estrutura", 30.0, 60.0, -20.0]]
		"amb_depois_quadra":
			return [["rangido_estrutura", 14.0, 30.0, -18.0],
				["passaro_ocasional", 22.0, 50.0, -20.0],
				["chapa_solta", 28.0, 55.0, -20.0],
				["corvo_longe", 36.0, 75.0, -20.0]]
		"amb_depois_rua":
			return [["rangido_estrutura", 15.0, 36.0, -18.0],
				["passaro_ocasional", 24.0, 55.0, -20.0],
				["chapa_solta", 20.0, 45.0, -19.0],
				["escombro_caindo", 28.0, 60.0, -19.0],
				["corvo_longe", 30.0, 65.0, -19.0]]
		"amb_antes_farol":
			return [["passaro_perto", 8.0, 18.0, -19.0],
				["radio_vizinho", 24.0, 48.0, -20.0],
				["cachorro_longe", 22.0, 48.0, -20.0],
				["criancas_longe", 28.0, 55.0, -19.0]]
		"amb_depois_farol":
			return [["corvo_longe", 22.0, 50.0, -18.0],
				["chapa_solta", 20.0, 44.0, -19.0],
				["rangido_estrutura", 26.0, 55.0, -20.0],
				["escombro_caindo", 34.0, 70.0, -20.0]]
		_:
			return [["passaro_perto", 8.0, 18.0, -19.0],
				["cachorro_longe", 16.0, 38.0, -19.0],
				["carro_passando_longe", 13.0, 30.0, -18.0],
				["bicicleta_longe", 34.0, 68.0, -18.0],
				["criancas_longe", 30.0, 58.0, -19.0],
				["radio_vizinho", 26.0, 52.0, -20.0]]


## Stream de um evento pelo nome (com ou sem sufixo de variação:
## "cachorro_longe", "cachorro_longe_1"). Nome desconhecido = null.
static func stream_evento_ambiente(nome: String) -> AudioStreamWAV:
	match nome:
		"cachorro_longe", "cachorro_longe_0":
			return cachorro_longe(0)
		"cachorro_longe_1":
			return cachorro_longe(1)
		"carro_passando_longe", "carro_passando_longe_0":
			return carro_passando_longe(0)
		"carro_passando_longe_1":
			return carro_passando_longe(1)
		"bicicleta_longe":
			return bicicleta_longe()
		"criancas_longe":
			return criancas_longe()
		"passaro_perto", "passaro_perto_0":
			return passaro_perto(0)
		"passaro_perto_1":
			return passaro_perto(1)
		"passaro_ocasional":
			return passaro_ocasional()
		"rangido_estrutura", "rangido_estrutura_0":
			return rangido_estrutura(0)
		"rangido_estrutura_1":
			return rangido_estrutura(1)
		"chapa_solta":
			return chapa_solta()
		"escombro_caindo":
			return escombro_caindo()
		"corvo_longe", "corvo_longe_0":
			return corvo_longe(0)
		"corvo_longe_1":
			return corvo_longe(1)
		"radio_vizinho":
			return radio_vizinho()
	return null


## Chaves de cache de um evento (todas as variações).
static func _chaves_evento(nome: String) -> Array[String]:
	match nome:
		"cachorro_longe":
			return ["ev_cachorro_0", "ev_cachorro_1"]
		"carro_passando_longe":
			return ["ev_carro_0", "ev_carro_1"]
		"bicicleta_longe":
			return ["ev_bicicleta"]
		"criancas_longe":
			return ["ev_criancas"]
		"passaro_perto":
			return ["ev_passaro_perto_0", "ev_passaro_perto_1"]
		"passaro_ocasional":
			return ["ev_passaro_ocasional"]
		"rangido_estrutura":
			return ["ev_rangido_0", "ev_rangido_1"]
		"chapa_solta":
			return ["ev_chapa"]
		"escombro_caindo":
			return ["ev_escombro"]
		"corvo_longe":
			return ["ev_corvo_0", "ev_corvo_1"]
		"radio_vizinho":
			return ["ev_radio_vizinho"]
	return []


static func _sintetizar_chave(chave: String) -> void:
	match chave:
		"amb_antes_rua":
			stream_ambiente(true, "rua")
		"amb_antes_casa":
			stream_ambiente(true, "casa")
		"amb_antes_quadra":
			stream_ambiente(true, "quadra")
		"amb_depois_rua":
			stream_ambiente(false, "rua")
		"amb_depois_casa":
			stream_ambiente(false, "casa")
		"amb_depois_mercado":
			stream_ambiente(false, "mercado")
		"amb_depois_canal":
			stream_ambiente(false, "canal")
		"amb_depois_quadra":
			stream_ambiente(false, "quadra")
		"ev_cachorro_0":
			cachorro_longe(0)
		"ev_cachorro_1":
			cachorro_longe(1)
		"ev_carro_0":
			carro_passando_longe(0)
		"ev_carro_1":
			carro_passando_longe(1)
		"ev_bicicleta":
			bicicleta_longe()
		"ev_criancas":
			criancas_longe()
		"ev_passaro_perto_0":
			passaro_perto(0)
		"ev_passaro_perto_1":
			passaro_perto(1)
		"ev_passaro_ocasional":
			passaro_ocasional()
		"ev_rangido_0":
			rangido_estrutura(0)
		"ev_rangido_1":
			rangido_estrutura(1)
		"ev_chapa":
			chapa_solta()
		"ev_escombro":
			escombro_caindo()
		"amb_antes_farol":
			stream_ambiente(true, "farol")
		"amb_depois_farol":
			stream_ambiente(false, "farol")
		"ev_corvo_0":
			corvo_longe(0)
		"ev_corvo_1":
			corvo_longe(1)
		"ev_radio_vizinho":
			radio_vizinho()


## A base da era/área já está em memória (tocar não sintetiza)?
static func ambiente_pronto(antes: bool, area: String) -> bool:
	return _cache.has(chave_ambiente(antes, area))


## Alguma variação do evento já está em memória?
static func evento_ambiente_pronto(nome: String) -> bool:
	var base: String = nome
	if base.ends_with("_0") or base.ends_with("_1"):
		base = base.substr(0, base.length() - 2)
	for chave: String in _chaves_evento(base):
		if _cache.has(chave):
			return true
	return false


static var _fila_preaquecer: Array[String] = []


static func _enfileirar_preaquecer(chave: String) -> void:
	if chave != "" and not _cache.has(chave) \
			and not _fila_preaquecer.has(chave):
		_fila_preaquecer.append(chave)


## Enfileira base + eventos da era/área pro pré-aquecimento (NÃO
## sintetiza nada agora). Retorna quantos sons faltam na fila.
## Chamar em momento calmo (menu, abertura do prólogo) e deixar o
## controlador — ou preaquecer_ambiente_passo() no _process — drenar
## um por vez: síntese fria de um loop custa dezenas de ms e não
## pode cair no meio de um frame de gameplay.
static func preaquecer_ambiente_cidade(antes: bool, area: String) -> int:
	_enfileirar_preaquecer(chave_ambiente(antes, area))
	for evento: Array in eventos_ambiente(antes, area):
		for chave: String in _chaves_evento(String(evento[0])):
			_enfileirar_preaquecer(chave)
	return _fila_preaquecer.size()


## Enfileira o catálogo inteiro da cidade viva (10 bases + 16
## eventos). Pra drenar durante o menu/prólogo, um passo por vez.
static func preaquecer_ambiente_tudo() -> int:
	for antes: bool in [true, false]:
		for area: String in AREAS_AMBIENTE:
			preaquecer_ambiente_cidade(antes, area)
	return _fila_preaquecer.size()


## Sintetiza (ou lê do cache em disco) NO MÁXIMO um som da fila e
## retorna quantos ainda faltam. Seguro chamar todo frame em momento
## calmo; o controlador já chama espaçado por padrão.
static func preaquecer_ambiente_passo() -> int:
	while not _fila_preaquecer.is_empty():
		var chave: String = _fila_preaquecer.pop_front()
		if _cache.has(chave):
			continue
		_sintetizar_chave(chave)
		break
	return _fila_preaquecer.size()


## Guarda de era: evento de gente/cidade viva só existe na era
## antes; corvo/rangido/chapa/escombro/pássaro solitário só na era
## depois. O controlador consulta isto no tocar_evento manual — a
## agenda já nasce da tabela da era, mas disparo manual (gatilho de
## cena) não pode vazar cachorro pra rua morta nem corvo pro prólogo.
const EVENTOS_ANTES: Array[String] = ["cachorro_longe",
	"carro_passando_longe", "bicicleta_longe", "criancas_longe",
	"passaro_perto", "radio_vizinho"]
const EVENTOS_DEPOIS: Array[String] = ["passaro_ocasional",
	"rangido_estrutura", "chapa_solta", "escombro_caindo",
	"corvo_longe"]


static func evento_permitido(antes: bool, nome: String) -> bool:
	var base: String = nome
	if base.ends_with("_0") or base.ends_with("_1"):
		base = base.substr(0, base.length() - 2)
	return base in (EVENTOS_ANTES if antes else EVENTOS_DEPOIS)


## Emissor espacial localizado: pra fonte que tem lugar no mundo —
## fogo no mercado, mar na direção da praia, TV/rádio numa janela,
## chapa num telhado. Atenuação inversa com teto de distância:
## aproximar revela, afastar some (sem custo de voz quando longe?
## não: a voz continua alocada — usar poucos, 2-4 por área, e
## parar()/queue_free ao trocar de era/área). Quem chama posiciona,
## dá play() e guarda a referência. Ex.:
##   var fogo = Audio.criar_emissor_espacial(
##       Audio.stream_ambiente(false, "mercado"), -14.0, 26.0)
##   fogo.position = pos_fogo; add_child(fogo); fogo.play()
static func criar_emissor_espacial(stream: AudioStream,
		volume_db: float = -14.0, alcance_m: float = 26.0,
		unidade_m: float = 3.0) -> AudioStreamPlayer3D:
	var emissor := AudioStreamPlayer3D.new()
	emissor.name = "EmissorAmbiente"
	emissor.stream = stream
	emissor.volume_db = volume_db
	emissor.attenuation_model = \
		AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	emissor.unit_size = maxf(unidade_m, 0.5)
	emissor.max_distance = maxf(alcance_m, unidade_m)
	emissor.max_db = 0.0
	return emissor


## Métricas pra log/QA: sons em memória, bytes de PCM segurados,
## fila de pré-aquecimento e tamanho conhecido do cache em disco
## (-1 = ainda não escaneado nesta sessão; tamanho_cache_disco()
## escaneia de verdade). Sem efeito colateral.
static func metricas() -> Dictionary:
	var bytes: int = 0
	for chave: String in _cache.keys():
		var stream := _cache[chave] as AudioStreamWAV
		if stream != null:
			bytes += stream.data.size()
	return {"sons_em_memoria": _cache.size(),
		"trims_em_memoria": _cache_trim.size(),
		"teto_cache_bytes": _TETO_CACHE_BYTES,
		"pcm_em_memoria_bytes": bytes,
		"fila_preaquecer": _fila_preaquecer.size(),
		"cache_disco_bytes_conhecido": _disco_bytes,
		"teto_cache_disco_bytes": TETO_CACHE_DISCO}


## Cria o controlador de ambiente da cidade (Node pra add_child).
## Uso: var amb = Audio.criar_ambiente_cidade(); add_child(amb)
##      amb.definir_era_area(true, "rua")   # era antes, na rua
##      amb.definir_dialogo(true)           # ducking sob a fala
##      amb.definir_era_area(false, "mercado")  # era depois
##      amb.silenciar(true)                 # respiro pré-explosão
static func criar_ambiente_cidade() -> Node:
	var controlador := AmbienteCidade.new()
	controlador.name = "AmbienteCidade"
	controlador._audio = load("res://scripts/audio_sintetico.gd")
	return controlador


## Controlador da cidade viva: 3 tocadores de base (crossfade de
## ganho em curva seno — sem clique e sem buraco no meio), pool de
## 3 eventos agendados, ducking sob diálogo, intensidade/silêncio
## suaves e pré-aquecimento espaçado. Trocar de era/área cancela a
## agenda e apaga os eventos tocando: som da era antes (cachorro,
## carro, crianças) NUNCA vaza pra era depois — se a base nova
## ainda não estiver sintetizada numa troca de era, a antiga apaga
## pra silêncio e a nova entra quando ficar pronta.
class AmbienteCidade extends Node:
	var _audio: GDScript
	## Drena a fila de pré-aquecimento sozinho (1 som a cada 0,22s).
	var preaquecer_automatico: bool = true

	var _pronto: bool = false
	var _tem_alvo: bool = false
	var _antes: bool = true
	var _area: String = "rua"
	var _fade_desejado: float = -1.0
	var _pendente: Dictionary = {}
	var _bases: Array = []
	var _tocando: Array = []
	var _agenda: Array = []
	var _dialogo: bool = false
	var _duck: float = 1.0
	var _duck_alvo: float = 1.0
	var _duck_espera: float = 0.0  # hold pos-fala: nao bombeia entre falas
	var _intensidade: float = 1.0
	var escritas_intensidade: int = 0  # QA perf onda 10
	var escritas_dialogo: int = 0  # QA perf onda 11
	var escritas_silencio: int = 0  # QA perf onda 11
	var escritas_qualidade: int = 0  # QA perf onda 12
	var escritas_era_area: int = 0  # QA perf onda 13
	var _dialogo_visto: bool = false
	var _duck_alvo_visto: float = 1.0
	var _master: float = 1.0
	var _silencio: bool = false
	var _silencio_fator: float = 1.0
	var _preaquecer_t: float = 0.0
	var _rng := RandomNumberGenerator.new()
	## Teto de vozes por qualidade (iPhone 13): bases são 3 tocadores
	## fixos (crossfade usa no máximo 2 audíveis); eventos simultâneos
	## é que escalam. Nível 0/1/2 = Baixa/Média/Alta do Config.
	var _nivel: int = 1
	var _teto_eventos: int = 2
	var _intervalo_preaquecer: float = 0.3
	var _eventos_tocados: int = 0
	var _eventos_recusados: int = 0
	var _ultimo_fator: float = -1.0  # evita escrever volume a toa

	func _ready() -> void:
		_rng.randomize()
		for i: int in 3:
			var base := AudioStreamPlayer.new()
			base.name = "Base%d" % i
			base.volume_db = -60.0
			add_child(base)
			_bases.append({"player": base, "chave": "", "ganho": 0.0,
				"alvo": 0.0, "db": -16.0, "velocidade": 0.4})
		for i: int in 3:
			var evento := AudioStreamPlayer.new()
			evento.name = "Evento%d" % i
			evento.volume_db = -60.0
			add_child(evento)
			evento.finished.connect(_ao_evento_terminar.bind(i))
			_tocando.append({"player": evento, "chave": "", "ganho": 0.0,
				"alvo": 0.0, "db": -20.0, "velocidade": 6.0})
		_pronto = true
		if _tem_alvo:
			_tentar_aplicar(_fade_desejado, false)

	## Liga/troca era+área com crossfade (fade_s < 0 = padrão: 2,8s
	## entre áreas, 4s entre eras). Pode chamar antes do add_child.
	func definir_era_area(antes: bool, area: String, fade_s: float = -1.0) -> void:
		var area_n: String = String(_audio.call(
			"normalizar_area_ambiente", antes, area))
		# 24h: repetir a mesma era/area (gameplay chama em toda
		# transicao de gatilho) nao reseta a agenda nem apaga
		# evento tocando — cidade nao recomeca do zero.
		# Onda 13: com pendente da MESMA era/area tambem
		# nao remonta (o _process aplica quando ficar
		# pronto); remontar a agenda a cada chamada
		# atrasava os eventos da cidade.
		if _tem_alvo and antes == _antes and area_n == _area:
			return
		# Perf (onda 13): so a troca de verdade conta
		# escrita; a assentada acima nao remonta agenda.
		escritas_era_area += 1
		var mudou_era: bool = _tem_alvo and antes != _antes
		var mudou_area: bool = _tem_alvo and area_n != _area
		_antes = antes
		_area = area_n
		_tem_alvo = true
		_fade_desejado = fade_s
		_audio.call("preaquecer_ambiente_cidade", antes, area_n)
		if mudou_era or mudou_area:
			_apagar_eventos(0.7)
		_remontar_agenda()
		if _pronto:
			_tentar_aplicar(fade_s, mudou_era)

	## Qualidade 0 Baixa / 1 Média / 2 Alta (ligar no sinal
	## Config.qualidade_mudou): eventos simultâneos 1/2/3 e
	## pré-aquecimento mais espaçado na Baixa (menos pico de CPU).
	## Rebaixar com eventos tocando apaga o excedente com fade.
	func definir_qualidade(nivel: int) -> void:
		# Perf (onda 12): qualidade assentada nao revarre
		# os slots nem reescreve teto/intervalo (sinal de
		# Config pode repetir na troca de cena).
		if clampi(nivel, 0, 2) == _nivel \
				and escritas_qualidade > 0:
			return
		escritas_qualidade += 1
		_nivel = clampi(nivel, 0, 2)
		_teto_eventos = [1, 2, 3][_nivel]
		_intervalo_preaquecer = [0.45, 0.3, 0.22][_nivel]
		var ativos: int = 0
		for slot: Dictionary in _tocando:
			if float(slot["alvo"]) > 0.0:
				ativos += 1
				if ativos > _teto_eventos:
					slot["alvo"] = 0.0
					slot["velocidade"] = 2.5

	## Ducking sob diálogo/legenda: ataque rápido, volta lenta.
	func definir_dialogo(ativo: bool, reducao_db: float = -7.0) -> void:
		var novo_alvo: float = db_to_linear(reducao_db) \
				if ativo else 1.0
		# Perf (onda 11): dialogo assentado nao rearma o
		# hold de saida (chamada repetida adiava a volta
		# do ambiente pra sempre) nem reescreve o alvo.
		if ativo == _dialogo_visto \
				and is_equal_approx(novo_alvo, _duck_alvo_visto) \
				and escritas_dialogo > 0:
			return
		_dialogo_visto = ativo
		_duck_alvo_visto = novo_alvo
		escritas_dialogo += 1
		_dialogo = ativo
		_duck_alvo = novo_alvo
		# Hold de 0,45 s ao sair da fala: o intervalo real entre falas
		# nao pode virar sobe-desce do ambiente (pumping). Nova fala
		# dentro do hold cancela a volta sem nenhum degrau.
		_duck_espera = 0.0 if ativo else 0.45

	## Intensidade geral 0..1 (ex.: 0,4 dentro de casa, 1 na rua).
	func definir_intensidade(valor: float) -> void:
		# Perf (onda 10): intensidade assentada (gameplay
		# chama por frame pos-bomba) nao reescreve.
		var nova_intensidade: float = clampf(valor, 0.0, 1.0)
		if is_equal_approx(nova_intensidade, _intensidade):
			return
		_intensidade = nova_intensidade
		escritas_intensidade += 1

	## Silêncio suave sem desligar o sistema (respiro pré-explosão,
	## corte pra preto). Volta com fade ao desligar.
	func silenciar(ativo: bool) -> void:
		# Perf (onda 11): silencio assentado nao reescreve.
		if ativo == _silencio and escritas_silencio > 0:
			return
		_silencio = ativo
		escritas_silencio += 1

	## Desliga tudo com fade e limpa agenda/pendência.
	func parar(fade_s: float = 1.2) -> void:
		_tem_alvo = false
		_pendente = {}
		_agenda = []
		for base: Dictionary in _bases:
			base["alvo"] = 0.0
			base["velocidade"] = 1.0 / maxf(fade_s, 0.1)
		_apagar_eventos(maxf(fade_s, 0.1))

	## Dispara um evento agora (ex.: cachorro ao passar no portão).
	## Retorna false se o pool/teto de qualidade estiver cheio, se o
	## nome não existir ou se o evento for da outra era (guarda de
	## era: cachorro/rádio nunca na rua morta, corvo nunca no prólogo).
	func tocar_evento(nome: String, volume_db: float = -20.0) -> bool:
		if not _pronto:
			return false
		if _tem_alvo and not bool(_audio.call(
				"evento_permitido", _antes, nome)):
			_eventos_recusados += 1
			return false
		var ativos: int = 0
		for slot_ativo: Dictionary in _tocando:
			if float(slot_ativo["alvo"]) > 0.0:
				ativos += 1
		if ativos >= _teto_eventos:
			_eventos_recusados += 1
			return false
		var stream: AudioStream = _audio.call("stream_evento_ambiente", nome)
		if stream == null:
			return false
		for slot: Dictionary in _tocando:
			if float(slot["alvo"]) > 0.0:
				continue
			var player := slot["player"] as AudioStreamPlayer
			player.stream = stream
			player.pitch_scale = _rng.randf_range(0.96, 1.04)
			player.volume_db = -60.0
			player.play()
			slot["chave"] = nome
			slot["ganho"] = 0.0
			slot["alvo"] = 1.0
			slot["db"] = volume_db
			slot["velocidade"] = 6.0
			_eventos_tocados += 1
			return true
		_eventos_recusados += 1
		return false

	func estado() -> Dictionary:
		var ganho_base: float = 0.0
		var chave_base: String = ""
		for base: Dictionary in _bases:
			if float(base["ganho"]) > ganho_base:
				ganho_base = float(base["ganho"])
				chave_base = String(base["chave"])
		var eventos_ativos: int = 0
		for slot: Dictionary in _tocando:
			if float(slot["alvo"]) > 0.0:
				eventos_ativos += 1
		return {"antes": _antes, "area": _area, "tem_alvo": _tem_alvo,
			"pendente": not _pendente.is_empty(), "dialogo": _dialogo,
			"duck": _duck, "silencio": _silencio,
			"chave_base": chave_base, "ganho_base": ganho_base,
			"agenda": _agenda.size(), "nivel": _nivel,
			"vozes_base": _bases.size(), "vozes_evento": _tocando.size(),
			"eventos_ativos": eventos_ativos,
			"teto_eventos": _teto_eventos,
			"eventos_tocados": _eventos_tocados,
			"eventos_recusados": _eventos_recusados}

	func _tentar_aplicar(fade_s: float, mudou_era: bool) -> void:
		var fade: float = fade_s
		if fade < 0.0:
			fade = 4.0 if mudou_era else 2.8
		if bool(_audio.call("ambiente_pronto", _antes, _area)):
			_pendente = {}
			_crossfade_para(fade)
		else:
			_pendente = {"antes": _antes, "area": _area, "fade": fade}
			if mudou_era:
				# Sem vazamento: a era antiga apaga pra silêncio
				# enquanto a nova sintetiza, em vez de continuar.
				for base: Dictionary in _bases:
					base["alvo"] = 0.0
					base["velocidade"] = 1.0 / maxf(fade * 0.5, 0.3)

	func _crossfade_para(fade_s: float) -> void:
		var chave: String = String(_audio.call(
			"chave_ambiente", _antes, _area))
		var db: float = float(_audio.call(
			"volume_ambiente_db", _antes, _area))
		var velocidade: float = 1.0 / maxf(fade_s, 0.1)
		var escolhido: Dictionary = {}
		for base: Dictionary in _bases:
			if String(base["chave"]) == chave:
				escolhido = base
		if escolhido.is_empty():
			var menor: float = 2.0
			for base: Dictionary in _bases:
				if float(base["ganho"]) < menor:
					menor = float(base["ganho"])
					escolhido = base
			var player := escolhido["player"] as AudioStreamPlayer
			player.stream = _audio.call("stream_ambiente", _antes, _area)
			player.pitch_scale = 1.0
			player.play()
			escolhido["chave"] = chave
		for base: Dictionary in _bases:
			base["velocidade"] = velocidade
			if base == escolhido:
				base["alvo"] = 1.0
				base["db"] = db
			else:
				base["alvo"] = 0.0

	func _remontar_agenda() -> void:
		_agenda = []
		if not _tem_alvo:
			return
		var eventos: Array = _audio.call("eventos_ambiente", _antes, _area)
		for evento: Array in eventos:
			var espera_min: float = float(evento[1])
			var espera_max: float = float(evento[2])
			_agenda.append({"nome": String(evento[0]),
				"min": espera_min, "max": espera_max,
				"db": float(evento[3]),
				# Primeira espera mais curta: a cidade acorda logo
				# ao entrar na área, sem disparar tudo de uma vez.
				"restante": maxf(4.0, _rng.randf_range(
					espera_min, espera_max) * 0.55)})

	func _apagar_eventos(fade_s: float) -> void:
		for slot: Dictionary in _tocando:
			if float(slot["alvo"]) > 0.0:
				slot["alvo"] = 0.0
				slot["velocidade"] = 1.0 / maxf(fade_s, 0.1)

	func _ao_evento_terminar(indice: int) -> void:
		if indice < 0 or indice >= _tocando.size():
			return
		var slot: Dictionary = _tocando[indice]
		slot["ganho"] = 0.0
		slot["alvo"] = 0.0
		slot["chave"] = ""

	func _process(delta: float) -> void:
		if not _pronto:
			return
		if preaquecer_automatico:
			_preaquecer_t -= delta
			if _preaquecer_t <= 0.0:
				_preaquecer_t = _intervalo_preaquecer
				_audio.call("preaquecer_ambiente_passo")
		if not _pendente.is_empty() and bool(_audio.call(
				"ambiente_pronto", _antes, _area)):
			var fade: float = float(_pendente.get("fade", 2.8))
			_pendente = {}
			_crossfade_para(fade)
		# Ducking em dominio dB (taxa constante percebida, sem o
		# tranco inicial da rampa linear): entra em ~0,3 s, volta em
		# ~1,2 s depois do hold. Silencio idem, sem clique.
		if _duck_espera > 0.0 and not _dialogo:
			_duck_espera -= delta
		else:
			var duck_db: float = linear_to_db(maxf(_duck, 0.001))
			var alvo_db: float = linear_to_db(maxf(_duck_alvo, 0.001))
			var taxa_db: float = 24.0 if alvo_db < duck_db else 6.0
			_duck = db_to_linear(move_toward(duck_db, alvo_db,
				taxa_db * delta))
		_master = move_toward(_master, _intensidade, 1.8 * delta)
		var alvo_silencio: float = 0.0 if _silencio else 1.0
		var taxa_silencio: float = 4.5 if _silencio else 1.8
		_silencio_fator = move_toward(_silencio_fator, alvo_silencio,
			taxa_silencio * delta)
		var fator: float = _duck * _master * _silencio_fator
		var fator_mudou: bool = absf(fator - _ultimo_fator) > 0.0005
		_ultimo_fator = fator
		for base: Dictionary in _bases:
			var ganho_antes: float = float(base["ganho"])
			var ganho: float = move_toward(ganho_antes,
				float(base["alvo"]), float(base["velocidade"]) * delta)
			base["ganho"] = ganho
			var player := base["player"] as AudioStreamPlayer
			if ganho <= 0.001 and float(base["alvo"]) <= 0.0:
				if player.playing:
					player.stop()
				base["chave"] = ""
				continue
			if not player.playing and ganho > 0.001:
				player.play()
			if fator_mudou or ganho != ganho_antes:
				var curva: float = sin(clampf(ganho, 0.0, 1.0) * PI * 0.5)
				player.volume_db = float(base["db"]) \
					+ linear_to_db(maxf(curva * fator, 0.0001))
		for slot: Dictionary in _tocando:
			var ganho_ev_antes: float = float(slot["ganho"])
			var ganho_ev: float = move_toward(ganho_ev_antes,
				float(slot["alvo"]), float(slot["velocidade"]) * delta)
			slot["ganho"] = ganho_ev
			var player_ev := slot["player"] as AudioStreamPlayer
			if ganho_ev <= 0.001 and float(slot["alvo"]) <= 0.0:
				if player_ev.playing:
					player_ev.stop()
				slot["chave"] = ""
				continue
			if fator_mudou or ganho_ev != ganho_ev_antes:
				player_ev.volume_db = float(slot["db"]) \
					+ linear_to_db(maxf(ganho_ev * fator, 0.0001))
		if not _tem_alvo or _silencio or _intensidade <= 0.02:
			return
		var indice_agenda: int = 0
		for item: Dictionary in _agenda:
			indice_agenda += 1
			item["restante"] = float(item["restante"]) - delta
			if float(item["restante"]) > 0.0:
				continue
			var nome: String = String(item["nome"])
			if _dialogo:
				# Evento nao pisa na fala e a volta e escalonada
				# por indice: sem rajada de cachorro+carro+crianca
				# no segundo em que a legenda sai.
				item["restante"] = 3.0 + float(indice_agenda) * 2.7 \
					+ _rng.randf_range(0.0, 2.0)
			elif not bool(_audio.call("evento_ambiente_pronto", nome)):
				_audio.call("preaquecer_ambiente_cidade", _antes, _area)
				item["restante"] = 2.0
			else:
				var variante: String = nome
				if nome in ["cachorro_longe", "carro_passando_longe",
						"passaro_perto", "rangido_estrutura",
						"corvo_longe"]:
					variante = "%s_%d" % [nome, _rng.randi_range(0, 1)]
				tocar_evento(variante, float(item["db"]))
				item["restante"] = _rng.randf_range(
					float(item["min"]), float(item["max"]))


## Pool de sons posicionais (AudioStreamPlayer3D): contaminado, tiro,
## impacto e interação soam DE ONDE acontecem, com atenuação inversa e
## teto de distância — longe some, perto assusta. 8 vozes físicas, sem
## alocar player por evento (iPhone 13); o teto audível escala com a
## qualidade (4/6/8) e prioridade protege o importante: tiro/alerta
## (prioridade alta) rouba a voz mais fraca/antiga, passo distante
## (baixa) é recusado em vez de cortar um tiro. Quem cria é o gameplay:
##   var sons := Audio.criar_sons_espaciais(); add_child(sons)
##   sons.tocar(Audio.tiro_pistola(), pos, -6.0, 40.0, 2)  # prioridade 2
##   sons.definir_qualidade(nivel)   # ligar no Config.qualidade_mudou
##   sons.definir_ducking(dialogo)   # -4 dB sob fala, volta suave
## Bus "Interior": reverb curto de comodo (sala/cozinha), wet baixo,
## compartilhado por emissores da casa e pelo pool espacial em modo
## interior. Criado 1x, idempotente; custo = 1 efeito de bus, nao
## por voz. Retorna o nome do bus (Master se algo falhar).
static func bus_interior() -> StringName:
	var indice: int = AudioServer.get_bus_index("Interior")
	if indice >= 0:
		return &"Interior"
	AudioServer.add_bus()
	indice = AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, "Interior")
	AudioServer.set_bus_send(indice, "Master")
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.35
	reverb.damping = 0.65
	reverb.spread = 0.6
	reverb.dry = 0.92
	reverb.wet = 0.16
	reverb.predelay_msec = 18.0
	AudioServer.add_bus_effect(indice, reverb)
	return &"Interior"


static func criar_sons_espaciais() -> Node3D:
	var pool := SonsEspaciais.new()
	pool.name = "SonsEspaciais"
	return pool


class SonsEspaciais extends Node3D:
	const VOZES: int = 8
	var _players: Array[AudioStreamPlayer3D] = []
	var _prioridades: Array[int] = []
	var _inicios_ms: Array[int] = []
	var _volumes_base: Array[float] = []
	var _nivel: int = 1
	var _teto: int = 6
	var _duck_db: float = 0.0
	var _duck_alvo_db: float = 0.0
	var _duck_espera: float = 0.0
	var _interior: bool = false
	var escritas_interior: int = 0  # QA perf onda 14
	var escritas_ducking: int = 0  # QA perf onda 14
	var escritas_qualidade_espacial: int = 0  # QA perf onda 15
	var _tocados: int = 0
	var _roubados: int = 0
	var _recusados: int = 0

	func _init() -> void:
		# Vozes nascem no _init: tocar() antes do add_child/_ready
		# funciona (posição vira local até entrar na árvore).
		for i: int in VOZES:
			var p := AudioStreamPlayer3D.new()
			p.name = "Voz%d" % i
			p.attenuation_model = \
				AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			p.unit_size = 2.2
			p.max_distance = 34.0
			p.max_db = 0.0
			add_child(p)
			_players.append(p)
			_prioridades.append(-1)
			_inicios_ms.append(0)
			_volumes_base.append(-8.0)
		set_process(false)  # 24h: sem duck em movimento, sem tick

	## Qualidade 0/1/2: teto de vozes simultâneas 4/6/8. Rebaixar
	## corta as vozes de menor prioridade acima do teto.
	func definir_qualidade(nivel: int) -> void:
		# Perf (onda 15): qualidade assentada nao varre as
		# 8 vozes nem ordena ativos (opcao reaplicada por
		# cena); so a troca de nivel corta voz acima do teto.
		if clampi(nivel, 0, 2) == _nivel \
				and escritas_qualidade_espacial > 0:
			return
		escritas_qualidade_espacial += 1
		_nivel = clampi(nivel, 0, 2)
		_teto = [4, 6, 8][_nivel]
		var ativos: Array[int] = []
		for i: int in _players.size():
			if _players[i].playing:
				ativos.append(i)
		if ativos.size() <= _teto:
			return
		ativos.sort_custom(func(a: int, b: int) -> bool:
			if _prioridades[a] != _prioridades[b]:
				return _prioridades[a] < _prioridades[b]
			return _inicios_ms[a] < _inicios_ms[b])
		for k: int in ativos.size() - _teto:
			_players[ativos[k]].stop()
			_prioridades[ativos[k]] = -1

	## Ducking sob diálogo: -4 dB nas vozes espaciais (tiro continua
	## audível, ambiente de combate recua). Ataque rápido, volta lenta.
	func definir_ducking(dialogo: bool) -> void:
		# Perf (onda 14): ducking assentado nao rearma a
		# espera nem acorda o tick (diretor chama por
		# fala; repetir o false adiava a volta do volume).
		var novo_alvo: float = -4.0 if dialogo else 0.0
		if is_equal_approx(novo_alvo, _duck_alvo_db) \
				and escritas_ducking > 0:
			return
		escritas_ducking += 1
		_duck_alvo_db = novo_alvo
		_duck_espera = 0.0 if dialogo else 0.4
		set_process(true)

	## Interior (casa): vozes espaciais passam pelo bus de reverb
	## curto de comodo; fora, Master direto. Troca de bus nao corta
	## som em curso. Quem chama: gameplay ao entrar/sair da casa.
	func definir_interior(interior: bool) -> void:
		# Perf (onda 14): interior assentado nao reescreve
		# o bus das 8 vozes nem relê o bus (gameplay chama
		# por area; so a troca de comodo escreve).
		if interior == _interior and escritas_interior > 0:
			return
		escritas_interior += 1
		_interior = interior
		var bus: StringName = &"Master"
		if interior:
			bus = load("res://scripts/audio_sintetico.gd") \
				.call("bus_interior")
		for p: AudioStreamPlayer3D in _players:
			p.bus = bus

	func _process(delta: float) -> void:
		if _duck_espera > 0.0 and _duck_alvo_db > _duck_db:
			_duck_espera -= delta
			return
		if is_equal_approx(_duck_db, _duck_alvo_db):
			return
		var taxa: float = 16.0 if _duck_alvo_db < _duck_db else 4.5
		_duck_db = move_toward(_duck_db, _duck_alvo_db, taxa * delta)
		for i: int in _players.size():
			if _players[i].playing:
				_players[i].volume_db = _volumes_base[i] + _duck_db
		if is_equal_approx(_duck_db, _duck_alvo_db):
			set_process(false)

	## Toca [param stream] na posição do mundo. prioridade: 0 fundo
	## (passo de NPC), 1 normal (interação/contaminado), 2 crítico
	## (tiro/alerta/dano). Sem voz livre dentro do teto, rouba a de
	## menor prioridade (desempate: mais antiga) se a nova for >=;
	## senão recusa. Retorna false sem stream ou recusado.
	func tocar(stream: AudioStream, posicao: Vector3,
			volume_db: float = -8.0, alcance_m: float = 34.0,
			prioridade: int = 1) -> bool:
		if stream == null or _players.is_empty():
			return false
		var ativos: int = 0
		var livre: int = -1
		var vitima: int = -1
		for i: int in _players.size():
			if not _players[i].playing:
				if livre < 0:
					livre = i
				continue
			ativos += 1
			if vitima < 0 or _prioridades[i] < _prioridades[vitima] \
					or (_prioridades[i] == _prioridades[vitima]
						and _inicios_ms[i] < _inicios_ms[vitima]):
				vitima = i
		var escolhido: int = -1
		if livre >= 0 and ativos < _teto:
			escolhido = livre
		elif vitima >= 0 and prioridade >= _prioridades[vitima]:
			escolhido = vitima
			_roubados += 1
		else:
			_recusados += 1
			return false
		var p: AudioStreamPlayer3D = _players[escolhido]
		p.global_position = posicao
		p.stream = stream
		_volumes_base[escolhido] = volume_db
		p.volume_db = volume_db + _duck_db
		p.max_distance = alcance_m
		p.pitch_scale = randf_range(0.97, 1.03)
		p.play()
		_prioridades[escolhido] = prioridade
		_inicios_ms[escolhido] = Time.get_ticks_msec()
		_tocados += 1
		return true

	func parar_todos() -> void:
		for i: int in _players.size():
			_players[i].stop()
			_prioridades[i] = -1

	func estado() -> Dictionary:
		var ativos: int = 0
		for p: AudioStreamPlayer3D in _players:
			if p.playing:
				ativos += 1
		return {"vozes": _players.size(), "ativos": ativos,
			"teto": _teto, "nivel": _nivel, "duck_db": _duck_db,
			"interior": _interior,
			"tocados": _tocados, "roubados": _roubados,
			"recusados": _recusados}


# ------------------------------------------------- vozes por personagem
## Frente AB: vocalização sintética provisória por personagem.
## HONESTIDADE: isto NÃO é dublagem nem fala inteligível — é uma
## vocalização prosódica (sílabas, formantes da vogal, ritmo e
## entonação derivados do texto da legenda) com timbre distinto por
## personagem, pra cena não ficar muda enquanto não há gravação.
## A estrutura é a mesma que a dublagem pt-BR real vai usar depois:
## tocar_voz(personagem, texto, duracao, emocao) troca a fonte
## (stream gravado por fala) sem mudar quem chama. Nenhuma voz imita
## ator real: são perfis paramétricos originais (f0, formantes,
## sopro, rouquidão, ritmo).
##
## Cache: fala é texto único, então o cache de voz é SÓ em memória
## (limitado, FIFO) — não entra no cache em disco v1, que continua
## válido e sem inchar com centenas de falas. Sons novos de emissor
## (fogo_local/mar_local/tv_janela_local) usam chaves novas no disco;
## nenhum som existente mudou de síntese, VERSAO_CACHE_DISCO segue 1.

## Perfis: f0 (Hz), formante (escala do trato vocal), rolamento
## (queda dos harmônicos: alto = encorpado/áspero, baixo = fino),
## sopro (ruído de ar), rouquidao (jitter + sub-harmônico), tremor
## (0..1, idoso/medo), ritmo (sílabas/s), faixa (variação de
## entonação), ganho_db (ajuste fino; RMS já é normalizado igual).
## Campos extras (Frente A/200): vibrato (profundidade 0..0.02) e
## vibrato_hz, jitter (ciclo a ciclo), shimmer (amplitude),
## respiracao (ar audivel nas pausas), pausa_mult, brilho (largura
## dos formantes: alto = voz aberta), peito (reforco ~180 Hz),
## nasal (formante ~250 Hz), ataque_mult (consoante seca/macia),
## dinamica (expoente do envelope: <1 comprime, broadcast).
const PERFIS_VOZ: Dictionary = {
	"marley": {"f0": 136.0, "formante": 1.0, "rolamento": 0.62,
		"sopro": 0.05, "rouquidao": 0.03, "tremor": 0.0,
		"ritmo": 4.4, "faixa": 0.10, "ganho_db": 0.0,
		"vibrato": 0.004, "vibrato_hz": 5.6, "jitter": 0.004,
		"shimmer": 0.03, "respiracao": 0.5, "pausa_mult": 1.0,
		"brilho": 1.0, "peito": 0.15, "nasal": 0.08,
		"ataque_mult": 1.0, "dinamica": 1.0},
	"amaric": {"f0": 90.0, "formante": 0.86, "rolamento": 0.72,
		"sopro": 0.03, "rouquidao": 0.05, "tremor": 0.0,
		"ritmo": 3.9, "faixa": 0.08, "ganho_db": 0.5,
		"vibrato": 0.003, "vibrato_hz": 4.9, "jitter": 0.005,
		"shimmer": 0.04, "respiracao": 0.45, "pausa_mult": 1.12,
		"brilho": 0.82, "peito": 0.55, "nasal": 0.12,
		"ataque_mult": 0.9, "dinamica": 0.95},
	"marquise": {"f0": 202.0, "formante": 1.13, "rolamento": 0.58,
		"sopro": 0.06, "rouquidao": 0.02, "tremor": 0.0,
		"ritmo": 4.3, "faixa": 0.12, "ganho_db": 0.0,
		"vibrato": 0.006, "vibrato_hz": 5.9, "jitter": 0.004,
		"shimmer": 0.035, "respiracao": 0.55, "pausa_mult": 0.98,
		"brilho": 1.12, "peito": 0.08, "nasal": 0.10,
		"ataque_mult": 0.95, "dinamica": 1.0},
	"josias": {"f0": 112.0, "formante": 0.96, "rolamento": 0.48,
		"sopro": 0.14, "rouquidao": 0.08, "tremor": 0.5,
		"ritmo": 3.4, "faixa": 0.07, "ganho_db": -0.5,
		"vibrato": 0.009, "vibrato_hz": 4.6, "jitter": 0.011,
		"shimmer": 0.09, "respiracao": 0.9, "pausa_mult": 1.35,
		"brilho": 0.78, "peito": 0.2, "nasal": 0.16,
		"ataque_mult": 0.75, "dinamica": 1.05},
	"kaick": {"f0": 154.0, "formante": 1.04, "rolamento": 0.68,
		"sopro": 0.04, "rouquidao": 0.02, "tremor": 0.0,
		"ritmo": 4.7, "faixa": 0.11, "ganho_db": 0.0,
		"vibrato": 0.003, "vibrato_hz": 5.8, "jitter": 0.003,
		"shimmer": 0.025, "respiracao": 0.4, "pausa_mult": 0.88,
		"brilho": 1.05, "peito": 0.12, "nasal": 0.14,
		"ataque_mult": 1.15, "dinamica": 0.98},
	"marta": {"f0": 168.0, "formante": 1.06, "rolamento": 0.54,
		"sopro": 0.10, "rouquidao": 0.05, "tremor": 0.25,
		"ritmo": 3.7, "faixa": 0.10, "ganho_db": -0.3,
		"vibrato": 0.007, "vibrato_hz": 5.1, "jitter": 0.008,
		"shimmer": 0.06, "respiracao": 0.8, "pausa_mult": 1.22,
		"brilho": 0.9, "peito": 0.14, "nasal": 0.18,
		"ataque_mult": 0.85, "dinamica": 1.02},
	"jornalista": {"f0": 162.0, "formante": 1.02, "rolamento": 0.60,
		"sopro": 0.02, "rouquidao": 0.01, "tremor": 0.0,
		"ritmo": 4.9, "faixa": 0.05, "ganho_db": -1.0,
		"vibrato": 0.0015, "vibrato_hz": 5.4, "jitter": 0.002,
		"shimmer": 0.015, "respiracao": 0.18, "pausa_mult": 0.92,
		"brilho": 1.08, "peito": 0.3, "nasal": 0.06,
		"ataque_mult": 1.1, "dinamica": 0.55},
	"jornalista2": {"f0": 208.0, "formante": 1.15, "rolamento": 0.56,
		"sopro": 0.025, "rouquidao": 0.01, "tremor": 0.0,
		"ritmo": 5.0, "faixa": 0.055, "ganho_db": -1.0,
		"vibrato": 0.002, "vibrato_hz": 5.7, "jitter": 0.002,
		"shimmer": 0.015, "respiracao": 0.18, "pausa_mult": 0.92,
		"brilho": 1.14, "peito": 0.1, "nasal": 0.06,
		"ataque_mult": 1.1, "dinamica": 0.55},
	"contaminado": {"f0": 74.0, "formante": 0.82, "rolamento": 0.78,
		"sopro": 0.22, "rouquidao": 0.62, "tremor": 0.8,
		"ritmo": 2.9, "faixa": 0.16, "ganho_db": 0.5,
		"vibrato": 0.012, "vibrato_hz": 3.8, "jitter": 0.02,
		"shimmer": 0.14, "respiracao": 1.0, "pausa_mult": 1.3,
		"brilho": 0.7, "peito": 0.4, "nasal": 0.2,
		"ataque_mult": 0.8, "dinamica": 1.1},
	# Ray: calmo demais pra situacao — faixa estreita, ritmo
	# medido, ataque limpo. Nao soa vilao; soa controlado (a
	# pista e o controle, nao a maldade na voz).
	"ray": {"f0": 118.0, "formante": 0.97, "rolamento": 0.60,
		"sopro": 0.035, "rouquidao": 0.02, "tremor": 0.0,
		"ritmo": 4.0, "faixa": 0.045, "ganho_db": -0.3,
		"vibrato": 0.002, "vibrato_hz": 5.2, "jitter": 0.003,
		"shimmer": 0.02, "respiracao": 0.35, "pausa_mult": 1.08,
		"brilho": 0.95, "peito": 0.22, "nasal": 0.07,
		"ataque_mult": 0.95, "dinamica": 0.8},
	# Crianca da rua/sacada: f0 alto, formantes curtos (trato
	# vocal pequeno), ritmo irregular e pausas curtas.
	"crianca": {"f0": 258.0, "formante": 1.28, "rolamento": 0.52,
		"sopro": 0.07, "rouquidao": 0.01, "tremor": 0.0,
		"ritmo": 4.6, "faixa": 0.17, "ganho_db": -1.0,
		"vibrato": 0.003, "vibrato_hz": 6.4, "jitter": 0.007,
		"shimmer": 0.05, "respiracao": 0.7, "pausa_mult": 0.82,
		"brilho": 1.18, "peito": 0.02, "nasal": 0.12,
		"ataque_mult": 0.9, "dinamica": 1.05},
	"padrao": {"f0": 124.0, "formante": 1.0, "rolamento": 0.60,
		"sopro": 0.05, "rouquidao": 0.03, "tremor": 0.0,
		"ritmo": 4.2, "faixa": 0.09, "ganho_db": 0.0,
		"vibrato": 0.004, "vibrato_hz": 5.5, "jitter": 0.005,
		"shimmer": 0.04, "respiracao": 0.5, "pausa_mult": 1.0,
		"brilho": 1.0, "peito": 0.15, "nasal": 0.1,
		"ataque_mult": 1.0, "dinamica": 1.0},
}

## Emocao modula: f0, ritmo, faixa, ganho, tremor, aspereza e
## (Frente A/200) sopro (mult), pausa (mult), final (contorno da
## ultima silaba), jitter (mult), ataque (consoante), respiracao.
## Desconhecida = neutro; "auto" infere do texto (emocao_inferida).
const EMOCOES_VOZ: Dictionary = {
	"neutro": {"f0": 1.0, "ritmo": 1.0, "faixa": 1.0, "ganho": 1.0,
		"tremor": 0.0, "aspereza": 0.0, "sopro": 1.0, "pausa": 1.0,
		"final": 1.0, "jitter": 1.0, "ataque": 1.0, "respiracao": 1.0},
	"medo": {"f0": 1.13, "ritmo": 1.18, "faixa": 1.35, "ganho": 0.92,
		"tremor": 0.6, "aspereza": 0.0, "sopro": 1.7, "pausa": 0.72,
		"final": 1.25, "jitter": 2.2, "ataque": 0.85, "respiracao": 1.8,
		"banda": 0.68},
	"tristeza": {"f0": 0.90, "ritmo": 0.82, "faixa": 0.55,
		"ganho": 0.90, "tremor": 0.15, "aspereza": -0.04,
		"sopro": 1.25, "pausa": 1.45, "final": 1.5, "jitter": 1.3,
		"ataque": 0.7, "respiracao": 1.4},
	"raiva": {"f0": 1.07, "ritmo": 1.12, "faixa": 1.20, "ganho": 1.12,
		"tremor": 0.1, "aspereza": 0.08, "sopro": 0.75, "pausa": 0.8,
		"final": 1.15, "jitter": 1.5, "ataque": 1.45, "respiracao": 0.8},
	"carinho": {"f0": 0.96, "ritmo": 0.88, "faixa": 0.72, "ganho": 0.88,
		"tremor": 0.0, "aspereza": -0.05, "sopro": 1.15, "pausa": 1.3,
		"final": 0.7, "jitter": 0.8, "ataque": 0.65, "respiracao": 1.1,
		"banda": 1.32},
	"cansaco": {"f0": 0.92, "ritmo": 0.78, "faixa": 0.48, "ganho": 0.86,
		"tremor": 0.2, "aspereza": 0.02, "sopro": 1.5, "pausa": 1.6,
		"final": 1.65, "jitter": 1.6, "ataque": 0.6, "respiracao": 2.0},
	"alegria": {"f0": 1.09, "ritmo": 1.10, "faixa": 1.30, "ganho": 1.05,
		"tremor": 0.0, "aspereza": -0.02, "sopro": 0.9, "pausa": 0.85,
		"final": 0.55, "jitter": 0.9, "ataque": 1.1, "respiracao": 0.9},
	"urgencia": {"f0": 1.11, "ritmo": 1.32, "faixa": 1.15, "ganho": 1.08,
		"tremor": 0.25, "aspereza": 0.04, "sopro": 1.3, "pausa": 0.55,
		"final": 1.1, "jitter": 1.7, "ataque": 1.35, "respiracao": 1.5},
	"surpresa": {"f0": 1.16, "ritmo": 1.06, "faixa": 1.45, "ganho": 1.02,
		"tremor": 0.15, "aspereza": 0.0, "sopro": 1.4, "pausa": 0.9,
		"final": 1.6, "jitter": 1.4, "ataque": 1.0, "respiracao": 1.6},
	# Sussurro: quase sem vozeamento — o ar moldado pelos
	# formantes carrega a fala (vozeamento baixo, sopro alto).
	"sussurro": {"f0": 1.05, "ritmo": 0.9, "faixa": 0.6, "ganho": 0.8,
		"tremor": 0.1, "aspereza": 0.0, "sopro": 3.2, "pausa": 1.15,
		"final": 0.9, "jitter": 1.2, "ataque": 0.8, "respiracao": 1.6,
		"banda": 1.45, "vozeamento": 0.10},
	# Choro contido: soluco quebra o envelope e o f0 em saltos
	# curtos e irregulares por cima da tristeza.
	"choro": {"f0": 1.04, "ritmo": 0.8, "faixa": 0.85, "ganho": 0.9,
		"tremor": 0.45, "aspereza": 0.02, "sopro": 1.9, "pausa": 1.55,
		"final": 1.45, "jitter": 2.0, "ataque": 0.6, "respiracao": 2.1,
		"banda": 0.85, "soluco": 0.85},
	# Falando e rindo: pulsos ritmicos de risada sobre a fala,
	# f0 quicando junto (nao e gargalhada solta, e a fala rindo).
	"rindo": {"f0": 1.10, "ritmo": 1.04, "faixa": 1.25, "ganho": 1.02,
		"tremor": 0.0, "aspereza": -0.02, "sopro": 1.35, "pausa": 0.95,
		"final": 0.7, "jitter": 1.1, "ataque": 0.9, "respiracao": 1.5,
		"banda": 1.15, "pulso_riso": 0.7},
	# Pensativo: ritmo lento, pausas longas no meio e final
	# suspenso (a frase nao pousa — ele ainda esta pensando).
	"pensativo": {"f0": 0.97, "ritmo": 0.8, "faixa": 0.6, "ganho": 0.9,
		"tremor": 0.05, "aspereza": -0.02, "sopro": 1.2, "pausa": 1.75,
		"final": 0.3, "jitter": 0.9, "ataque": 0.7, "respiracao": 1.5,
		"banda": 1.1},
	# Onda 4: emocoes das expressoes das ondas 2-3 com voz
	# propria — antes expr_ansiedade/determinacao/gratidao etc.
	# caiam no neutro e o rosto dizia uma coisa, a voz outra.
	# Ansiedade: rapido, agudo, pausas curtas, tremor contido.
	"ansiedade": {"f0": 1.08, "ritmo": 1.22, "faixa": 1.1,
		"ganho": 0.95, "tremor": 0.35, "aspereza": 0.0,
		"sopro": 1.45, "pausa": 0.62, "final": 1.3, "jitter": 1.9,
		"ataque": 0.95, "respiracao": 1.9, "banda": 0.8},
	# Panico: urgencia com medo — mais agudo, tremor e sopro.
	"panico": {"f0": 1.18, "ritmo": 1.35, "faixa": 1.4,
		"ganho": 1.02, "tremor": 0.7, "aspereza": 0.03,
		"sopro": 1.9, "pausa": 0.5, "final": 1.4, "jitter": 2.6,
		"ataque": 1.2, "respiracao": 2.2, "banda": 0.62},
	# Determinacao: firme, ritmo controlado, final que pousa.
	"determinacao": {"f0": 0.98, "ritmo": 0.94, "faixa": 0.85,
		"ganho": 1.02, "tremor": 0.0, "aspereza": 0.02,
		"sopro": 0.85, "pausa": 1.05, "final": 0.55, "jitter": 0.7,
		"ataque": 1.15, "respiracao": 0.85},
	# Esperanca: sobe no final, faixa aberta, leve.
	"esperanca": {"f0": 1.04, "ritmo": 0.96, "faixa": 1.15,
		"ganho": 0.96, "tremor": 0.05, "aspereza": -0.02,
		"sopro": 1.05, "pausa": 1.1, "final": 0.35, "jitter": 0.85,
		"ataque": 0.85, "respiracao": 1.05, "banda": 1.15},
	# Gratidao: quente e devagar, perto do carinho sem sussurrar.
	"gratidao": {"f0": 0.98, "ritmo": 0.9, "faixa": 0.8,
		"ganho": 0.92, "tremor": 0.05, "aspereza": -0.04,
		"sopro": 1.1, "pausa": 1.25, "final": 0.65, "jitter": 0.8,
		"ataque": 0.7, "respiracao": 1.1, "banda": 1.25},
	# Culpa: baixo, pausas longas, final que arrasta.
	"culpa": {"f0": 0.92, "ritmo": 0.84, "faixa": 0.6,
		"ganho": 0.88, "tremor": 0.2, "aspereza": -0.02,
		"sopro": 1.3, "pausa": 1.5, "final": 1.55, "jitter": 1.35,
		"ataque": 0.65, "respiracao": 1.45},
	# Frustracao: tenso e seco, ataque duro sem virar grito.
	"frustracao": {"f0": 1.02, "ritmo": 1.05, "faixa": 0.9,
		"ganho": 1.0, "tremor": 0.12, "aspereza": 0.06,
		"sopro": 0.8, "pausa": 0.85, "final": 1.0, "jitter": 1.3,
		"ataque": 1.35, "respiracao": 0.95},
	# Serenidade: lento, faixa estreita, respiracao calma.
	"serenidade": {"f0": 0.97, "ritmo": 0.86, "faixa": 0.62,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.15, "pausa": 1.35, "final": 0.75, "jitter": 0.65,
		"ataque": 0.62, "respiracao": 1.0, "banda": 1.2},
	# Curiosidade: pergunta na voz, final suspenso pra cima.
	"curiosidade": {"f0": 1.06, "ritmo": 1.0, "faixa": 1.2,
		"ganho": 0.97, "tremor": 0.0, "aspereza": -0.01,
		"sopro": 1.0, "pausa": 0.95, "final": 0.25, "jitter": 0.9,
		"ataque": 0.9, "respiracao": 1.0},
	# Nojo: aspereza e banda estreita, ritmo que recua.
	"nojo": {"f0": 0.96, "ritmo": 0.92, "faixa": 0.75,
		"ganho": 0.94, "tremor": 0.08, "aspereza": 0.09,
		"sopro": 0.9, "pausa": 1.0, "final": 1.1, "jitter": 1.1,
		"ataque": 1.05, "respiracao": 0.9, "banda": 0.7},
	# Onda 5: emocoes das expressoes da onda 4 com voz propria
	# (expr_saudade/desamparo/teimosia/impaciencia/duvida/
	# confianca/sono/frio nao caem mais no neutro/cansaco).
	# Saudade: quente e suspensa, final que nao pousa de vez.
	"saudade": {"f0": 0.95, "ritmo": 0.84, "faixa": 0.7,
		"ganho": 0.9, "tremor": 0.12, "aspereza": -0.03,
		"sopro": 1.3, "pausa": 1.45, "final": 0.45, "jitter": 1.05,
		"ataque": 0.62, "respiracao": 1.35, "banda": 1.18},
	# Desamparo: pequeno, soprado, pausas de quem nao sabe o que
	# fazer — abaixo da tristeza, sem soluco do choro.
	"desamparo": {"f0": 0.93, "ritmo": 0.78, "faixa": 0.45,
		"ganho": 0.84, "tremor": 0.3, "aspereza": -0.02,
		"sopro": 1.65, "pausa": 1.65, "final": 1.35, "jitter": 1.55,
		"ataque": 0.55, "respiracao": 1.8, "banda": 0.9},
	# Teimosia: curto e seco, ataque duro, final que bate a porta.
	"teimosia": {"f0": 0.99, "ritmo": 0.92, "faixa": 0.62,
		"ganho": 1.0, "tremor": 0.0, "aspereza": 0.05,
		"sopro": 0.78, "pausa": 0.9, "final": 0.5, "jitter": 0.75,
		"ataque": 1.4, "respiracao": 0.85},
	# Impaciencia: rapido, cortado, pausas curtas sem panico.
	"impaciencia": {"f0": 1.05, "ritmo": 1.24, "faixa": 0.95,
		"ganho": 0.98, "tremor": 0.08, "aspereza": 0.04,
		"sopro": 0.95, "pausa": 0.58, "final": 0.85, "jitter": 1.25,
		"ataque": 1.25, "respiracao": 1.15},
	# Duvida: hesita no meio, final suspenso de pergunta interna.
	"duvida": {"f0": 1.01, "ritmo": 0.86, "faixa": 0.85,
		"ganho": 0.93, "tremor": 0.06, "aspereza": -0.01,
		"sopro": 1.15, "pausa": 1.55, "final": 0.3, "jitter": 0.95,
		"ataque": 0.68, "respiracao": 1.25, "banda": 1.05},
	# Confianca: peito aberto, ritmo firme, final que assenta.
	"confianca": {"f0": 1.0, "ritmo": 0.97, "faixa": 0.95,
		"ganho": 1.03, "tremor": 0.0, "aspereza": -0.01,
		"sopro": 0.88, "pausa": 1.0, "final": 0.6, "jitter": 0.65,
		"ataque": 1.05, "respiracao": 0.9, "banda": 1.12},
	# Sono: mais lento e arrastado que o cansaco, final caindo.
	"sono": {"f0": 0.9, "ritmo": 0.72, "faixa": 0.4,
		"ganho": 0.84, "tremor": 0.12, "aspereza": -0.02,
		"sopro": 1.7, "pausa": 1.8, "final": 1.8, "jitter": 1.35,
		"ataque": 0.5, "respiracao": 2.2, "banda": 0.95},
	# Onda 6: emocoes das expressoes da onda 5 com voz propria
	# (carinho ja existia). Desespero: quebrado, sopro e tremor
	# altos, pausa longa — abaixo do panico, sem gritar.
	"desespero": {"f0": 0.94, "ritmo": 0.8, "faixa": 0.5,
		"ganho": 0.88, "tremor": 0.45, "aspereza": 0.02,
		"sopro": 1.75, "pausa": 1.7, "final": 1.5, "jitter": 1.7,
		"ataque": 0.5, "respiracao": 2.0, "banda": 0.92},
	# Coragem: peito aberto, ataque firme, final que assenta
	# mais alto que a determinacao (decisao, nao teimosia).
	"coragem": {"f0": 1.02, "ritmo": 0.98, "faixa": 1.05,
		"ganho": 1.06, "tremor": 0.0, "aspereza": 0.0,
		"sopro": 0.85, "pausa": 0.9, "final": 0.55, "jitter": 0.6,
		"ataque": 1.15, "respiracao": 0.85, "banda": 1.15},
	# Irritacao: contida e cortante, mais seca que a raiva.
	"irritacao": {"f0": 1.01, "ritmo": 1.08, "faixa": 0.8,
		"ganho": 0.99, "tremor": 0.05, "aspereza": 0.07,
		"sopro": 0.8, "pausa": 0.75, "final": 0.6, "jitter": 0.9,
		"ataque": 1.3, "respiracao": 0.9},
	# Alerta: tenso e contido, faixa larga sem virar urgencia.
	"alerta": {"f0": 1.06, "ritmo": 1.05, "faixa": 1.15,
		"ganho": 0.95, "tremor": 0.1, "aspereza": 0.01,
		"sopro": 0.95, "pausa": 1.1, "final": 0.7, "jitter": 1.0,
		"ataque": 1.0, "respiracao": 1.1, "banda": 1.1},
	# Calor: arrastado e soprado, ombros caidos na voz.
	"calor": {"f0": 0.94, "ritmo": 0.84, "faixa": 0.55,
		"ganho": 0.88, "tremor": 0.08, "aspereza": -0.02,
		"sopro": 1.55, "pausa": 1.4, "final": 1.3, "jitter": 1.2,
		"ataque": 0.55, "respiracao": 1.9, "banda": 0.98},
	# Fome: pequeno e lento, final caindo (corpo pedindo).
	"fome": {"f0": 0.93, "ritmo": 0.82, "faixa": 0.5,
		"ganho": 0.86, "tremor": 0.1, "aspereza": -0.02,
		"sopro": 1.4, "pausa": 1.45, "final": 1.4, "jitter": 1.25,
		"ataque": 0.55, "respiracao": 1.7, "banda": 0.95},
	# Sede: seco e raspado, aspereza alta, sopro curto.
	"sede": {"f0": 0.96, "ritmo": 0.86, "faixa": 0.55,
		"ganho": 0.88, "tremor": 0.12, "aspereza": 0.09,
		"sopro": 1.1, "pausa": 1.35, "final": 1.25, "jitter": 1.3,
		"ataque": 0.6, "respiracao": 1.5, "banda": 0.9},
	# Frio: tremor no corpo da voz, banda estreita, sopro curto.
	"frio": {"f0": 1.03, "ritmo": 0.94, "faixa": 0.68,
		"ganho": 0.92, "tremor": 0.55, "aspereza": 0.02,
		"sopro": 1.35, "pausa": 1.05, "final": 1.05, "jitter": 2.1,
		"ataque": 0.85, "respiracao": 1.6, "banda": 0.72},
	# Onda 7: emocoes das expressoes da onda 6 com voz
	# propria. Admiracao: olhar sobe na voz, faixa aberta,
	# final suspenso de quem esta vendo algo grande.
	"admiracao": {"f0": 1.07, "ritmo": 0.92, "faixa": 1.25,
		"ganho": 0.96, "tremor": 0.05, "aspereza": -0.02,
		"sopro": 1.2, "pausa": 1.2, "final": 0.35, "jitter": 0.85,
		"ataque": 0.75, "respiracao": 1.2, "banda": 1.18},
	# Desapontamento: ombros caem na voz, final que desce
	# e nao volta (abaixo da tristeza, sem choro).
	"desapontamento": {"f0": 0.93, "ritmo": 0.86, "faixa": 0.55,
		"ganho": 0.88, "tremor": 0.08, "aspereza": -0.02,
		"sopro": 1.3, "pausa": 1.4, "final": 1.55, "jitter": 1.1,
		"ataque": 0.6, "respiracao": 1.45, "banda": 0.98},
	# Empolgacao: quica no calcanhar — rapido, faixa larga,
	# ataque vivo sem virar urgencia.
	"empolgacao": {"f0": 1.1, "ritmo": 1.18, "faixa": 1.35,
		"ganho": 1.04, "tremor": 0.05, "aspereza": -0.01,
		"sopro": 1.05, "pausa": 0.75, "final": 0.6, "jitter": 1.0,
		"ataque": 1.15, "respiracao": 1.15, "banda": 1.12},
	# Constrangimento: olhar desvia na voz — baixo, pausas
	# de quem procura a palavra, final que some.
	"constrangimento": {"f0": 0.97, "ritmo": 0.88, "faixa": 0.6,
		"ganho": 0.86, "tremor": 0.12, "aspereza": -0.01,
		"sopro": 1.35, "pausa": 1.5, "final": 1.2, "jitter": 1.25,
		"ataque": 0.55, "respiracao": 1.5, "banda": 0.95},
	# Enjoo: recua na voz, aspereza e banda estreita,
	# ritmo que segura a respiracao.
	"enjoo": {"f0": 0.95, "ritmo": 0.84, "faixa": 0.6,
		"ganho": 0.88, "tremor": 0.18, "aspereza": 0.07,
		"sopro": 1.45, "pausa": 1.35, "final": 1.25, "jitter": 1.4,
		"ataque": 0.6, "respiracao": 1.9, "banda": 0.72},
	# Pressa: bate a ponta do pe — cortado, pausas curtas,
	# sem o tremor do panico.
	"pressa": {"f0": 1.05, "ritmo": 1.28, "faixa": 0.9,
		"ganho": 1.0, "tremor": 0.06, "aspereza": 0.03,
		"sopro": 1.1, "pausa": 0.55, "final": 0.85, "jitter": 1.15,
		"ataque": 1.25, "respiracao": 1.35},
	# Dor contida: tronco dobra tremendo — pequeno, soprado,
	# ataque que segura o gemido.
	"dor_contida": {"f0": 0.94, "ritmo": 0.82, "faixa": 0.5,
		"ganho": 0.86, "tremor": 0.4, "aspereza": 0.03,
		"sopro": 1.6, "pausa": 1.5, "final": 1.4, "jitter": 1.65,
		"ataque": 0.5, "respiracao": 1.95, "banda": 0.88},
	# Vigilia: varre o escuro — contido, faixa larga,
	# pausa de escuta entre as frases.
	"vigilia": {"f0": 1.0, "ritmo": 0.94, "faixa": 1.05,
		"ganho": 0.92, "tremor": 0.08, "aspereza": 0.0,
		"sopro": 1.15, "pausa": 1.45, "final": 0.65, "jitter": 0.95,
		"ataque": 0.85, "respiracao": 1.4, "banda": 1.05},
	# Onda 8: emocoes das expressoes da onda 7 com voz
	# propria. Melancolia: olhar longe, lento e soprado,
	# final que cai devagar sem choro.
	"melancolia": {"f0": 0.92, "ritmo": 0.8, "faixa": 0.5,
		"ganho": 0.86, "tremor": 0.07, "aspereza": -0.02,
		"sopro": 1.5, "pausa": 1.5, "final": 1.45, "jitter": 1.05,
		"ataque": 0.55, "respiracao": 1.7, "banda": 0.95},
	# Euforia: quica no calcanhar — mais rapido e largo
	# que a empolgacao, ataque vivo, final pra cima.
	"euforia": {"f0": 1.13, "ritmo": 1.24, "faixa": 1.45,
		"ganho": 1.07, "tremor": 0.06, "aspereza": -0.01,
		"sopro": 1.0, "pausa": 0.65, "final": 0.5, "jitter": 1.05,
		"ataque": 1.25, "respiracao": 1.1, "banda": 1.18},
	# Timidez: olhar desvia — baixo, soprado, pausas de
	# quem procura coragem, final que some.
	"timidez": {"f0": 0.98, "ritmo": 0.86, "faixa": 0.55,
		"ganho": 0.82, "tremor": 0.14, "aspereza": -0.01,
		"sopro": 1.45, "pausa": 1.55, "final": 1.3, "jitter": 1.3,
		"ataque": 0.5, "respiracao": 1.6, "banda": 0.92},
	# Preocupacao: tronco inclina — contido, tremor leve,
	# pausa de quem varre o problema.
	"preocupacao": {"f0": 1.0, "ritmo": 0.92, "faixa": 0.7,
		"ganho": 0.9, "tremor": 0.2, "aspereza": 0.01,
		"sopro": 1.3, "pausa": 1.35, "final": 1.1, "jitter": 1.35,
		"ataque": 0.7, "respiracao": 1.65, "banda": 1.0},
	# Assombro: recua de peito aberto — faixa larga,
	# ataque subito, final suspenso do susto.
	"assombro": {"f0": 1.12, "ritmo": 1.02, "faixa": 1.4,
		"ganho": 1.0, "tremor": 0.25, "aspereza": 0.02,
		"sopro": 1.25, "pausa": 1.1, "final": 0.45, "jitter": 1.4,
		"ataque": 1.3, "respiracao": 1.8, "banda": 1.15},
	# Resignacao: ombros caem — o mais lento e baixo,
	# final que desce e nao volta, sem desespero.
	"resignacao": {"f0": 0.9, "ritmo": 0.76, "faixa": 0.45,
		"ganho": 0.84, "tremor": 0.06, "aspereza": -0.02,
		"sopro": 1.55, "pausa": 1.6, "final": 1.6, "jitter": 1.0,
		"ataque": 0.5, "respiracao": 1.75, "banda": 0.94},
	# Saciedade: tronco solta — macio, lento, final
	# satisfeito que pousa.
	"saciedade": {"f0": 0.95, "ritmo": 0.84, "faixa": 0.6,
		"ganho": 0.9, "tremor": 0.04, "aspereza": -0.02,
		"sopro": 1.35, "pausa": 1.4, "final": 1.15, "jitter": 0.9,
		"ataque": 0.6, "respiracao": 1.55, "banda": 1.0},
	# Desdem: queixo sobe — seco, faixa estreita,
	# final cortado de quem vira as costas.
	"desdem": {"f0": 1.0, "ritmo": 0.95, "faixa": 0.5,
		"ganho": 0.92, "tremor": 0.03, "aspereza": 0.04,
		"sopro": 1.05, "pausa": 1.05, "final": 0.8, "jitter": 0.85,
		"ataque": 0.95, "respiracao": 1.15, "banda": 0.9},
	# Onda 9: emocoes das expressoes da onda 8 com voz
	# propria. Nostalgia: olhar longe quente, final
	# suspenso que nao pousa (acima da melancolia).
	"nostalgia": {"f0": 0.94, "ritmo": 0.82, "faixa": 0.58,
		"ganho": 0.88, "tremor": 0.06, "aspereza": -0.03,
		"sopro": 1.4, "pausa": 1.5, "final": 0.5, "jitter": 0.95,
		"ataque": 0.58, "respiracao": 1.55, "banda": 1.05},
	# Encanto: peito abre — faixa aberta macia, final
	# pra cima sem a pressa da euforia.
	"encanto": {"f0": 1.06, "ritmo": 0.94, "faixa": 1.22,
		"ganho": 0.96, "tremor": 0.03, "aspereza": -0.03,
		"sopro": 1.1, "pausa": 1.15, "final": 0.42, "jitter": 0.8,
		"ataque": 0.72, "respiracao": 1.15, "banda": 1.2},
	# Apreensao: tronco inclina varrendo — contido,
	# tremor maior que a preocupacao, pausa de escuta.
	"apreensao": {"f0": 1.03, "ritmo": 0.96, "faixa": 0.82,
		"ganho": 0.9, "tremor": 0.32, "aspereza": 0.01,
		"sopro": 1.4, "pausa": 1.3, "final": 0.95, "jitter": 1.55,
		"ataque": 0.78, "respiracao": 1.8, "banda": 0.95},
	# Contemplacao: ombros soltam, olhar alto — o mais
	# macio, pausa longa, final que flutua.
	"contemplacao": {"f0": 0.96, "ritmo": 0.8, "faixa": 0.55,
		"ganho": 0.86, "tremor": 0.02, "aspereza": -0.04,
		"sopro": 1.3, "pausa": 1.65, "final": 0.4, "jitter": 0.7,
		"ataque": 0.55, "respiracao": 1.5, "banda": 1.15},
	# Arrependimento: tronco e cabeca caem — baixo,
	# pausas de quem remoe, final que arrasta.
	"arrependimento": {"f0": 0.91, "ritmo": 0.8, "faixa": 0.52,
		"ganho": 0.86, "tremor": 0.14, "aspereza": -0.02,
		"sopro": 1.45, "pausa": 1.6, "final": 1.5, "jitter": 1.2,
		"ataque": 0.55, "respiracao": 1.7, "banda": 0.95},
	# Incredulidade: queixo sobe, cabeca inclina — faixa
	# larga de pergunta, final suspenso pra cima.
	"incredulidade": {"f0": 1.08, "ritmo": 0.98, "faixa": 1.3,
		"ganho": 0.98, "tremor": 0.08, "aspereza": 0.0,
		"sopro": 1.15, "pausa": 1.05, "final": 0.3, "jitter": 1.1,
		"ataque": 0.95, "respiracao": 1.3, "banda": 1.1},
	# Satisfacao: tronco solta — macio e assentado,
	# final que pousa satisfeito (acima da saciedade).
	"satisfacao": {"f0": 0.97, "ritmo": 0.88, "faixa": 0.68,
		"ganho": 0.92, "tremor": 0.02, "aspereza": -0.03,
		"sopro": 1.2, "pausa": 1.3, "final": 0.7, "jitter": 0.75,
		"ataque": 0.65, "respiracao": 1.35, "banda": 1.08},
	# Acolhimento: bracos abrem pra receber — quente,
	# perto do carinho com faixa mais aberta.
	"acolhimento": {"f0": 0.98, "ritmo": 0.9, "faixa": 0.85,
		"ganho": 0.92, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.15, "pausa": 1.25, "final": 0.6, "jitter": 0.7,
		"ataque": 0.68, "respiracao": 1.1, "banda": 1.25},
	# Onda 10: emocoes das expressoes da onda 9 com voz
	# propria. Entusiasmo: peito abre e raiz sobe — faixa
	# larga, ritmo vivo, final pra cima (acima do encanto).
	"entusiasmo": {"f0": 1.09, "ritmo": 1.04, "faixa": 1.35,
		"ganho": 0.98, "tremor": 0.02, "aspereza": -0.02,
		"sopro": 1.05, "pausa": 1.0, "final": 0.38, "jitter": 0.8,
		"ataque": 0.85, "respiracao": 1.2, "banda": 1.25},
	# Hesitacao: tronco cede de lado, mao no queixo —
	# contido, pausa longa de quem nao decide.
	"hesitacao": {"f0": 0.99, "ritmo": 0.86, "faixa": 0.62,
		"ganho": 0.88, "tremor": 0.12, "aspereza": 0.0,
		"sopro": 1.3, "pausa": 1.55, "final": 0.55, "jitter": 1.15,
		"ataque": 0.55, "respiracao": 1.5, "banda": 0.98},
	# Protecao: tronco avanca, bracos fazem cerca — firme
	# e perto, final que assenta sem gritar.
	"protecao": {"f0": 0.97, "ritmo": 0.92, "faixa": 0.7,
		"ganho": 0.94, "tremor": 0.04, "aspereza": 0.01,
		"sopro": 1.1, "pausa": 1.15, "final": 1.0, "jitter": 0.8,
		"ataque": 0.8, "respiracao": 1.25, "banda": 1.0},
	# Despedida: tronco cede, mao acena contida — baixo,
	# final que desce devagar (acima da resignacao).
	"despedida": {"f0": 0.93, "ritmo": 0.8, "faixa": 0.55,
		"ganho": 0.87, "tremor": 0.08, "aspereza": -0.03,
		"sopro": 1.45, "pausa": 1.55, "final": 1.35, "jitter": 0.95,
		"ataque": 0.55, "respiracao": 1.65, "banda": 1.02},
	# Reencontro: bracos abrem pra abracar — quente e
	# largo, final suspenso de quem ainda nao acredita.
	"reencontro": {"f0": 1.05, "ritmo": 0.96, "faixa": 1.28,
		"ganho": 0.97, "tremor": 0.1, "aspereza": -0.03,
		"sopro": 1.2, "pausa": 1.2, "final": 0.45, "jitter": 1.0,
		"ataque": 0.8, "respiracao": 1.45, "banda": 1.22},
	# Apetite: tronco inclina pro prato — macio e vivo,
	# final que pousa com vontade.
	"apetite": {"f0": 1.02, "ritmo": 0.95, "faixa": 0.88,
		"ganho": 0.93, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.25, "pausa": 1.1, "final": 0.65, "jitter": 0.75,
		"ataque": 0.7, "respiracao": 1.3, "banda": 1.15},
	# Descanso: ombros soltam, raiz desce — o mais lento
	# e macio, pausa longa (acima da contemplacao).
	"descanso": {"f0": 0.94, "ritmo": 0.78, "faixa": 0.5,
		"ganho": 0.85, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.4, "pausa": 1.7, "final": 0.85, "jitter": 0.65,
		"ataque": 0.5, "respiracao": 1.6, "banda": 1.1},
	# Pertencimento: bracos acolhem, maos se seguram —
	# quente e assentado, perto do acolhimento.
	"pertencimento": {"f0": 0.97, "ritmo": 0.87, "faixa": 0.78,
		"ganho": 0.91, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.2, "pausa": 1.35, "final": 0.7, "jitter": 0.7,
		"ataque": 0.62, "respiracao": 1.2, "banda": 1.2},
	# Onda 11: emocoes das expressoes da onda 10 com voz
	# propria. Aconchego: tronco acolhe, maos se seguram —
	# quente e perto, final que pousa (acima do carinho).
	"aconchego": {"f0": 0.96, "ritmo": 0.84, "faixa": 0.72,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.3, "pausa": 1.4, "final": 0.72, "jitter": 0.68,
		"ataque": 0.58, "respiracao": 1.3, "banda": 1.18},
	# Inquietacao: tronco cede de lado, cabeca varre —
	# contido e tremido, pausa de quem nao assenta.
	"inquietacao": {"f0": 1.02, "ritmo": 0.94, "faixa": 0.8,
		"ganho": 0.9, "tremor": 0.16, "aspereza": 0.01,
		"sopro": 1.25, "pausa": 1.3, "final": 0.5, "jitter": 1.25,
		"ataque": 0.62, "respiracao": 1.45, "banda": 1.0},
	# Devaneio: cabeca sobe de lado, ombros soltam — o
	# mais macio e suspenso, final que nao pousa.
	"devaneio": {"f0": 0.98, "ritmo": 0.8, "faixa": 0.62,
		"ganho": 0.87, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.45, "pausa": 1.6, "final": 0.42, "jitter": 0.62,
		"ataque": 0.5, "respiracao": 1.55, "banda": 1.12},
	# Cumplicidade: tronco avanca de lado, mao estende —
	# perto e vivo, final compartilhado que sobe leve.
	"cumplicidade": {"f0": 1.0, "ritmo": 0.92, "faixa": 0.9,
		"ganho": 0.92, "tremor": 0.02, "aspereza": -0.03,
		"sopro": 1.15, "pausa": 1.15, "final": 0.48, "jitter": 0.78,
		"ataque": 0.7, "respiracao": 1.25, "banda": 1.2},
	# Estranheza: cabeca inclina, mao no queixo — faixa
	# torta, pausa longa de quem nao reconhece.
	"estranheza": {"f0": 1.01, "ritmo": 0.88, "faixa": 0.95,
		"ganho": 0.9, "tremor": 0.08, "aspereza": 0.0,
		"sopro": 1.3, "pausa": 1.45, "final": 0.52, "jitter": 1.05,
		"ataque": 0.58, "respiracao": 1.4, "banda": 1.02},
	# Mansidao: ombros soltam pra tras, raiz desce —
	# lento e assentado, final que desce macio.
	"mansidao": {"f0": 0.94, "ritmo": 0.8, "faixa": 0.55,
		"ganho": 0.87, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.35, "pausa": 1.55, "final": 0.95, "jitter": 0.65,
		"ataque": 0.52, "respiracao": 1.5, "banda": 1.08},
	# Aperto no peito: tronco fecha, maos no peito —
	# contido e tremido, final que nao solta.
	"aperto_peito": {"f0": 0.97, "ritmo": 0.86, "faixa": 0.6,
		"ganho": 0.89, "tremor": 0.14, "aspereza": 0.01,
		"sopro": 1.4, "pausa": 1.5, "final": 0.6, "jitter": 1.1,
		"ataque": 0.55, "respiracao": 1.6, "banda": 0.98},
	# Leveza: peito abre, bracos abrem, raiz sobe —
	# claro e solto, final pra cima (acima da satisfacao).
	"leveza": {"f0": 1.04, "ritmo": 0.96, "faixa": 1.05,
		"ganho": 0.93, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.1, "pausa": 1.05, "final": 0.4, "jitter": 0.72,
		"ataque": 0.72, "respiracao": 1.3, "banda": 1.22},
	# Onda 12: emocoes das expressoes da onda 11 com voz
	# propria. Abrigo: tronco acolhe, maos se seguram —
	# quente e fechado, final que pousa dentro.
	"abrigo": {"f0": 0.95, "ritmo": 0.83, "faixa": 0.68,
		"ganho": 0.89, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.35, "pausa": 1.45, "final": 0.78, "jitter": 0.66,
		"ataque": 0.56, "respiracao": 1.35, "banda": 1.14},
	# Sobressalto: tronco recua, bracos abrem — ataque
	# seco, faixa larga, final que nao assenta.
	"sobressalto": {"f0": 1.08, "ritmo": 0.98, "faixa": 1.2,
		"ganho": 0.95, "tremor": 0.12, "aspereza": 0.02,
		"sopro": 1.3, "pausa": 1.25, "final": 0.45, "jitter": 1.3,
		"ataque": 0.9, "respiracao": 1.55, "banda": 1.05},
	# Sonolencia: tronco cede, cabeca cai — o mais lento
	# e pesado, pausa longa (acima do descanso).
	"sonolencia": {"f0": 0.92, "ritmo": 0.74, "faixa": 0.45,
		"ganho": 0.84, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.5, "pausa": 1.8, "final": 0.9, "jitter": 0.6,
		"ataque": 0.46, "respiracao": 1.65, "banda": 1.06},
	# Intimidade: tronco avanca de lado, mao estende —
	# perto e macio, final compartilhado suspenso.
	"intimidade": {"f0": 0.98, "ritmo": 0.86, "faixa": 0.75,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.3, "pausa": 1.35, "final": 0.5, "jitter": 0.66,
		"ataque": 0.58, "respiracao": 1.3, "banda": 1.18},
	# Pudor: olhar cai de lado, maos se seguram baixas —
	# contido e baixo, final que se esconde.
	"pudor": {"f0": 0.96, "ritmo": 0.85, "faixa": 0.58,
		"ganho": 0.86, "tremor": 0.05, "aspereza": -0.02,
		"sopro": 1.35, "pausa": 1.5, "final": 0.8, "jitter": 0.85,
		"ataque": 0.52, "respiracao": 1.45, "banda": 1.08},
	# Desvelo: tronco avanca cuidando, maos abertas —
	# quente e atento, final que pousa cuidando.
	"desvelo": {"f0": 0.99, "ritmo": 0.88, "faixa": 0.82,
		"ganho": 0.91, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.25, "pausa": 1.3, "final": 0.7, "jitter": 0.7,
		"ataque": 0.62, "respiracao": 1.3, "banda": 1.2},
	# Quietude: ombros soltam pra tras, raiz desce —
	# lento e assentado, final que desce macio.
	"quietude": {"f0": 0.94, "ritmo": 0.79, "faixa": 0.52,
		"ganho": 0.86, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.4, "pausa": 1.65, "final": 0.92, "jitter": 0.62,
		"ataque": 0.5, "respiracao": 1.55, "banda": 1.1},
	# Aguardo: tronco gira pra porta, cabeca vigia —
	# contido e suspenso, final que espera resposta.
	"aguardo": {"f0": 1.0, "ritmo": 0.87, "faixa": 0.7,
		"ganho": 0.89, "tremor": 0.06, "aspereza": -0.01,
		"sopro": 1.3, "pausa": 1.55, "final": 0.42, "jitter": 0.95,
		"ataque": 0.58, "respiracao": 1.5, "banda": 1.05},
	# Onda 13: emocoes das expressoes da onda 12 com voz
	# propria. Realizacao: peito abre, bracos abrem —
	# quente e firme, final que pousa orgulhoso.
	"realizacao": {"f0": 1.02, "ritmo": 0.9, "faixa": 0.95,
		"ganho": 0.93, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.2, "pausa": 1.25, "final": 0.72, "jitter": 0.68,
		"ataque": 0.66, "respiracao": 1.25, "banda": 1.22},
	# Desafogo: tronco solta, ombros caem — ar que sai,
	# final que desce aliviado.
	"desafogo": {"f0": 0.96, "ritmo": 0.84, "faixa": 0.72,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.45, "pausa": 1.4, "final": 0.85, "jitter": 0.64,
		"ataque": 0.54, "respiracao": 1.6, "banda": 1.15},
	# Empenho: tronco avanca focado, maos na tarefa —
	# firme e contido, final que nao larga.
	"empenho": {"f0": 0.99, "ritmo": 0.92, "faixa": 0.62,
		"ganho": 0.92, "tremor": 0.0, "aspereza": -0.01,
		"sopro": 1.15, "pausa": 1.15, "final": 0.66, "jitter": 0.6,
		"ataque": 0.7, "respiracao": 1.2, "banda": 1.12},
	# Distracao: tronco gira, cabeca vaga — longe e
	# macio, final que se perde de lado.
	"distracao": {"f0": 0.97, "ritmo": 0.82, "faixa": 0.66,
		"ganho": 0.87, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.35, "pausa": 1.6, "final": 0.48, "jitter": 0.8,
		"ataque": 0.5, "respiracao": 1.45, "banda": 1.1},
	# Perplexidade: cabeca rola, mao sobe confusa —
	# faixa larga, final que pergunta sem fechar.
	"perplexidade": {"f0": 1.04, "ritmo": 0.9, "faixa": 1.1,
		"ganho": 0.91, "tremor": 0.08, "aspereza": -0.01,
		"sopro": 1.3, "pausa": 1.45, "final": 0.4, "jitter": 1.05,
		"ataque": 0.62, "respiracao": 1.5, "banda": 1.08},
	# Zelo: tronco avanca cuidando, maos abertas —
	# quente e atento, final que guarda com cuidado.
	"zelo": {"f0": 0.98, "ritmo": 0.87, "faixa": 0.78,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.28, "pausa": 1.35, "final": 0.74, "jitter": 0.66,
		"ataque": 0.6, "respiracao": 1.32, "banda": 1.2},
	# Afobacao: tronco avanca, bracos abrem — rapido e
	# atropelado, final que nao espera.
	"afobacao": {"f0": 1.06, "ritmo": 1.08, "faixa": 1.0,
		"ganho": 0.94, "tremor": 0.1, "aspereza": 0.01,
		"sopro": 1.35, "pausa": 0.95, "final": 0.44, "jitter": 1.15,
		"ataque": 0.82, "respiracao": 1.6, "banda": 1.04},
	# Relaxamento: ombros soltam pra tras, raiz desce —
	# lento e solto, final que desce sem pressa.
	"relaxamento": {"f0": 0.94, "ritmo": 0.8, "faixa": 0.55,
		"ganho": 0.87, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.42, "pausa": 1.6, "final": 0.9, "jitter": 0.6,
		"ataque": 0.48, "respiracao": 1.58, "banda": 1.12},
	# Onda 14: emocoes das expressoes da onda 13 com voz
	# propria. Contentamento: peito abre, bracos abrem —
	# quente e leve, final que pousa contente.
	"contentamento": {"f0": 1.03, "ritmo": 0.9, "faixa": 0.9,
		"ganho": 0.92, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.22, "pausa": 1.3, "final": 0.78, "jitter": 0.66,
		"ataque": 0.62, "respiracao": 1.28, "banda": 1.2},
	# Sossego: ombros soltam, cabeca rola — lento e
	# assentado, final que desce sossegado.
	"sossego": {"f0": 0.93, "ritmo": 0.78, "faixa": 0.5,
		"ganho": 0.86, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.44, "pausa": 1.7, "final": 0.94, "jitter": 0.58,
		"ataque": 0.46, "respiracao": 1.6, "banda": 1.1},
	# Expectativa: tronco avanca, cabeca pra rua —
	# suspenso e atento, final que espera a resposta.
	"expectativa": {"f0": 1.02, "ritmo": 0.88, "faixa": 0.85,
		"ganho": 0.9, "tremor": 0.05, "aspereza": -0.01,
		"sopro": 1.3, "pausa": 1.5, "final": 0.42, "jitter": 0.92,
		"ataque": 0.6, "respiracao": 1.48, "banda": 1.08},
	# Cordialidade: tronco avanca, mao estende — quente
	# e aberto, final que cumprimenta pousando.
	"cordialidade": {"f0": 1.0, "ritmo": 0.9, "faixa": 0.8,
		"ganho": 0.91, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.24, "pausa": 1.28, "final": 0.72, "jitter": 0.64,
		"ataque": 0.64, "respiracao": 1.26, "banda": 1.18},
	# Atencao: cabeca vira escutando, mao na orelha —
	# contido e focado, final que nao larga o som.
	"atencao": {"f0": 0.99, "ritmo": 0.86, "faixa": 0.6,
		"ganho": 0.89, "tremor": 0.04, "aspereza": -0.01,
		"sopro": 1.28, "pausa": 1.45, "final": 0.5, "jitter": 0.85,
		"ataque": 0.58, "respiracao": 1.45, "banda": 1.06},
	# Receio: tronco recua, maos fecham no peito —
	# baixo e contido, final que se encolhe.
	"receio": {"f0": 0.97, "ritmo": 0.84, "faixa": 0.58,
		"ganho": 0.87, "tremor": 0.09, "aspereza": 0.0,
		"sopro": 1.38, "pausa": 1.5, "final": 0.62, "jitter": 1.0,
		"ataque": 0.52, "respiracao": 1.55, "banda": 1.04},
	# Descontracao: ombros soltam pra tras, raiz desce —
	# solto e leve, final que ri por dentro.
	"descontracao": {"f0": 0.98, "ritmo": 0.88, "faixa": 0.75,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.32, "pausa": 1.35, "final": 0.82, "jitter": 0.7,
		"ataque": 0.54, "respiracao": 1.4, "banda": 1.14},
	# Apreco: tronco avanca cuidando, maos abertas —
	# quente e grato, final que guarda com carinho.
	"apreco": {"f0": 0.99, "ritmo": 0.87, "faixa": 0.76,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.3, "pausa": 1.38, "final": 0.76, "jitter": 0.65,
		"ataque": 0.6, "respiracao": 1.34, "banda": 1.2},
	# Onda 15: emocoes das expressoes da onda 14 com voz
	# propria. Foco de estudo: tronco avanca pra pagina,
	# cabeca desce — contido e firme, final que nao solta.
	"foco_estudo": {"f0": 0.98, "ritmo": 0.84, "faixa": 0.55,
		"ganho": 0.88, "tremor": 0.0, "aspereza": -0.02,
		"sopro": 1.26, "pausa": 1.42, "final": 0.52, "jitter": 0.8,
		"ataque": 0.56, "respiracao": 1.42, "banda": 1.06},
	# Interesse: tronco avanca, cabeca vira — aberto e
	# curioso, final que pergunta querendo mais.
	"interesse": {"f0": 1.03, "ritmo": 0.92, "faixa": 0.92,
		"ganho": 0.91, "tremor": 0.0, "aspereza": -0.03,
		"sopro": 1.24, "pausa": 1.3, "final": 0.4, "jitter": 0.72,
		"ataque": 0.64, "respiracao": 1.3, "banda": 1.16},
	# Compreensao: peito abre, bracos abrem — quente e
	# assentado, final que pousa entendendo.
	"compreensao": {"f0": 1.0, "ritmo": 0.86, "faixa": 0.74,
		"ganho": 0.9, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.3, "pausa": 1.4, "final": 0.8, "jitter": 0.62,
		"ataque": 0.58, "respiracao": 1.36, "banda": 1.2},
	# Confusao de estudo: cabeca rola, mao na testa —
	# suspenso e torto, final que nao fecha a conta.
	"confusao_estudo": {"f0": 1.01, "ritmo": 0.86, "faixa": 0.88,
		"ganho": 0.89, "tremor": 0.07, "aspereza": -0.01,
		"sopro": 1.34, "pausa": 1.52, "final": 0.44, "jitter": 1.02,
		"ataque": 0.54, "respiracao": 1.5, "banda": 1.06},
	# Esforco mental: tronco avanca, cabeca desce —
	# apertado e lento, final que empurra a palavra.
	"esforco_mental": {"f0": 0.97, "ritmo": 0.8, "faixa": 0.52,
		"ganho": 0.88, "tremor": 0.06, "aspereza": 0.0,
		"sopro": 1.36, "pausa": 1.5, "final": 0.66, "jitter": 0.95,
		"ataque": 0.52, "respiracao": 1.52, "banda": 1.04},
	# Alivio de estudo: ombros soltam, cabeca cai — lento
	# e solto, final que desce aliviado.
	"alivio_estudo": {"f0": 0.94, "ritmo": 0.79, "faixa": 0.56,
		"ganho": 0.87, "tremor": 0.0, "aspereza": -0.04,
		"sopro": 1.44, "pausa": 1.62, "final": 0.92, "jitter": 0.58,
		"ataque": 0.47, "respiracao": 1.6, "banda": 1.12},
	# Espanto de estudo: tronco recua, bracos abrem —
	# alto e curto, final que abre sem fechar.
	"espanto_estudo": {"f0": 1.07, "ritmo": 0.94, "faixa": 1.05,
		"ganho": 0.93, "tremor": 0.08, "aspereza": -0.01,
		"sopro": 1.32, "pausa": 1.34, "final": 0.38, "jitter": 1.08,
		"ataque": 0.74, "respiracao": 1.54, "banda": 1.08},
	# Determinacao de estudo: tronco avanca firme, maos
	# fecham — firme e assentado, final que crava.
	"determinacao_estudo": {"f0": 0.99, "ritmo": 0.85, "faixa": 0.68,
		"ganho": 0.91, "tremor": 0.0, "aspereza": -0.02,
		"sopro": 1.27, "pausa": 1.36, "final": 0.84, "jitter": 0.7,
		"ataque": 0.66, "respiracao": 1.38, "banda": 1.14},
}

const _ALIASES_VOZ: Dictionary = {
	"kaique": "kaick", "desconhecido": "kaick",
	"vizinha": "marta", "dona marta": "marta", "dona_marta": "marta",
	"vo": "josias", "vô": "josias", "pai": "amaric", "mae": "marquise",
	"mãe": "marquise", "contaminados": "contaminado",
	"jornalista (tv)": "jornalista", "jornalista 2 (tv)": "jornalista2",
	"jornalista 2": "jornalista2", "ancora": "jornalista",
	"âncora": "jornalista", "tv": "jornalista",
	"criança": "crianca", "menino": "crianca",
	"menina": "crianca", "garoto": "crianca",
}

## Formantes (F1, F2, F3 em Hz) por vogal — valores clássicos de
## vogal adulta, escalados pelo perfil. É o que faz "a/e/i/o/u"
## soarem diferentes na vocalização.
const _FORMANTES: Dictionary = {
	97: [730.0, 1090.0, 2440.0],   # a
	101: [530.0, 1840.0, 2480.0],  # e
	105: [270.0, 2290.0, 3010.0],  # i
	111: [570.0, 840.0, 2410.0],   # o
	117: [300.0, 870.0, 2240.0],   # u
}

const _TETO_CACHE_VOZ: int = 24
## Teto tambem em bytes: 24 falas longas nao podem virar dezenas
## de MB no iPhone. Quem estoura despeja o LRU mais antigo.
const _TETO_CACHE_VOZ_BYTES: int = 6 * 1024 * 1024
static var _cache_voz: Dictionary = {}
static var _cache_voz_ordem: Array[String] = []  # LRU: uso promove
static var _cache_voz_hits: int = 0
static var _cache_voz_misses: int = 0
static var _cache_voz_bytes: int = 0
static var _sinteses_voz: int = 0
static var _tempo_sintese_voz_ms: int = 0
static var _tempo_sintese_voz_max_ms: int = 0
static var _fila_voz: Array = []  # pre-aquecimento incremental
## Dublagem/vocalizacao ligada? Padrao sim. Quem liga/desliga e a
## opcao do jogador (integracao chama definir_voz_ligada); desligada,
## tocar_voz recusa e voz_fala devolve null — legenda segue normal.
static var _voz_ligada: bool = true
## Gravacoes reais futuras: res://audio/vozes/<personagem>/<hash>.ogg
## (ver docs/vozes.md). Sem arquivo = sintese, sem custo repetido:
## o "nao existe" fica memorizado na sessao.
const PASTA_GRAVACOES_VOZ: String = "res://audio/vozes"
static var _gravacao_ausente: Dictionary = {}


## Nome qualquer -> chave de perfil ("Kaique" -> "kaick",
## "Vizinha" -> "marta"); "" se vazio, "padrao" se desconhecido.
static func normalizar_personagem_voz(nome: String) -> String:
	var chave: String = nome.strip_edges().to_lower()
	if chave == "":
		return ""
	if chave in PERFIS_VOZ:
		return chave
	if chave in _ALIASES_VOZ:
		return String(_ALIASES_VOZ[chave])
	return "padrao"


static func perfil_voz(personagem: String) -> Dictionary:
	var chave: String = normalizar_personagem_voz(personagem)
	if chave == "":
		chave = "padrao"
	return (PERFIS_VOZ[chave] as Dictionary).duplicate()


## Quem fala numa legenda do roteiro -> chave de perfil, ou "" pra
## não vocalizar (rubrica, WhatsApp, narração). TV/jornalista
## vocaliza com perfil broadcast (Frente A/200): a legenda
## "JORNALISTA (TV): ..." vira "jornalista", "JORNALISTA 2 (TV)"
## vira "jornalista2" — canal "tv" entra sozinho em voz_fala.
## "[rádio] AMARIC: ..." vocaliza como amaric (quem chama pode
## abafar com volume menor se quiser o efeito de rádio).
static func personagem_da_legenda(legenda: String) -> String:
	if "· WhatsApp" in legenda or "· digitando" in legenda \
			or legenda.begins_with("[WhatsApp]"):
		return ""
	var texto: String = legenda.strip_edges()
	if texto.begins_with("["):
		var fecha: int = texto.find("] ")
		if fecha < 0:
			return ""
		texto = texto.substr(fecha + 2).strip_edges()
	if not ":" in texto:
		return ""
	var falante: String = texto.split(":", true, 1)[0].strip_edges()
	# "MARLEY (sussurrando):" / "JORNALISTA 2 (TV):" — a rubrica
	# do falante nao pode apagar a voz da fala inteira.
	if "(" in falante:
		falante = falante.split("(", true, 1)[0].strip_edges()
	var chave: String = falante.to_lower()
	if "jornalista 2" in chave:
		return "jornalista2"
	if "jornalista" in chave or "(tv)" in chave or "tv" == chave:
		return "jornalista"
	if chave in PERFIS_VOZ:
		return chave
	if chave in _ALIASES_VOZ:
		return String(_ALIASES_VOZ[chave])
	return ""


## Texto falável da legenda: tira prefixo "NOME:", rubrica inicial
## "[rádio]" e rubricas entre colchetes no meio. O texto do roteiro
## não é alterado — isto é só leitura pra síntese.
static func texto_da_fala(legenda: String) -> String:
	var texto: String = legenda.strip_edges()
	if texto.begins_with("["):
		var fecha: int = texto.find("] ")
		if fecha >= 0:
			texto = texto.substr(fecha + 2).strip_edges()
	var personagem: String = personagem_da_legenda(legenda)
	if personagem != "" and ":" in texto:
		texto = texto.split(":", true, 1)[1].strip_edges()
	# Rubricas internas "[ri]", "[pausa]" e "(sussurrando)",
	# "(rindo)" nao sao faladas: a de parenteses vazava pra
	# sintese e o personagem dizia a rubrica em voz alta.
	var limpo: String = ""
	var dentro: int = 0
	for i: int in texto.length():
		var c: int = texto.unicode_at(i)
		if c == 91 or c == 40:  # [ (
			dentro += 1
		elif c == 93 or c == 41:  # ] )
			dentro = maxi(dentro - 1, 0)
		elif dentro == 0:
			limpo += String.chr(c)
	# Rubrica removida nao deixa espaco duplo no texto falavel
	# (hash da gravacao e silabas leem este texto).
	while "  " in limpo:
		limpo = limpo.replace("  ", " ")
	return limpo.strip_edges()



## Liga/desliga a vocalizacao (opcao "dublagem" do jogador).
static var _escritas_voz_ligada: int = 0  # QA perf onda 17
static func definir_voz_ligada(ligada: bool) -> void:
	# Perf (onda 17): opcao assentada nao conta escrita
	# (menu/pausa reaplicam por cena).
	if ligada == _voz_ligada and _escritas_voz_ligada > 0:
		return
	_escritas_voz_ligada += 1
	_voz_ligada = ligada


static func voz_ligada() -> bool:
	return _voz_ligada


## Emocao inferida do texto/momento quando a encenacao nao declara
## (expr_* continua mandando). Le o texto, nao reescreve nada:
## lexico pt-BR + pontuacao. Jornalista/TV fica neutro (broadcast
## nao chora no ar). Retorna chave de EMOCOES_VOZ.
const _LEXICO_EMOCAO: Dictionary = {
	"medo": ["socorro", "cuidado", "perigo", "meu deus", "que foi isso",
		"nao chega perto", "tá vindo", "ta vindo", "esconde", "foge"],
	"carinho": ["te amo", "meu filho", "minha filha", "querido",
		"querida", "vem cá", "vem ca", "fica comigo", "tô aqui",
		"to aqui", "calma, amor", "meu amor", "dorme bem"],
	"raiva": ["cala a boca", "idiota", "desgraça", "desgraca",
		"some daqui", "não acredito em você", "mentiroso", "covarde",
		"seu filho da"],
	"cansaco": ["cansado", "cansada", "exausto", "exausta",
		"não aguento mais", "nao aguento mais", "sem dormir",
		"preciso descansar", "minhas pernas"],
	"alegria": ["consegui", "conseguimos", "que bom", "graças a deus",
		"gracas a deus", "deu certo", "achei", "está vivo", "ta vivo",
		"tá vivo", "haha", "kkk", "[ri]", "[risada]"],
	"tristeza": ["morreu", "desculpa", "perdão", "perdao",
		"não deu tempo", "nao deu tempo", "foi embora", "adeus",
		"sinto muito", "chorando", "[chora]"],
	"urgencia": ["corre", "rápido", "rapido", "agora!", "vem logo",
		"anda logo", "sai daí", "sai dai", "vai, vai", "depressa",
		"antes que", "não temos tempo", "nao temos tempo"],
	"surpresa": ["o quê?!", "o que?!", "como assim", "não pode ser",
		"nao pode ser", "meu deus do céu", "inacreditável"],
	"sussurro": ["[sussurra]", "[sussurrando]", "fala baixo",
		"não faz barulho", "nao faz barulho", "shhh", "psiu"],
	"choro": ["[chora]", "[chorando]", "[soluça]", "não consigo parar",
		"me perdoa, por favor"],
	"rindo": ["[ri]", "[rindo]", "[risada]", "kkkk", "hahaha",
		"não acredito nisso, cara"],
	"pensativo": ["deixa eu pensar", "hm...", "hmm", "sei lá",
		"sei la", "talvez", "não sei bem", "nao sei bem"],
	# Onda 4: lexico das emocoes novas (fronteira de palavra e
	# negacao colada valem igual — ver emocao_inferida).
	"ansiedade": ["ansioso", "ansiosa", "nervoso", "nervosa",
		"não consigo esperar", "nao consigo esperar",
		"cadê ele", "cade ele", "demorando demais"],
	"determinacao": ["eu vou conseguir", "um passo de cada vez",
		"eu consigo", "não vou desistir", "nao vou desistir",
		"primeiro o kaick", "eu vou"],
	"gratidao": ["obrigado", "obrigada", "valeu, mano",
		"valeu mano", "de verdade, obrigado", "graças a você"],
	"esperanca": ["vai dar certo", "tem que ter", "tomara que",
		"a gente vai se ver", "vai ficar tudo bem",
		"estão vivos", "estao vivos"],
	"culpa": ["foi minha culpa", "minha culpa",
		"eu devia ter ficado", "devia ter ficado",
		"foi culpa minha"],
	"frustracao": ["que droga", "de novo isso", "não aguento isso",
		"nao aguento isso", "sempre a mesma coisa"],
	"serenidade": ["tá tudo bem", "ta tudo bem",
		"respira devagar", "fica calmo", "fica calma",
		"tudo bem agora"],
	"curiosidade": ["o que é isso", "o que e isso",
		"que barulho é esse", "que barulho e esse",
		"o que aconteceu aqui"],
	"panico": ["socorro!", "corre, corre", "eles tão vindo",
		"eles tao vindo", "não olha pra trás"],
	# Onda 5: lexico das emocoes da onda 4 (fronteira de palavra
	# e negacao colada valem igual — ver emocao_inferida).
	"saudade": ["saudade", "sinto falta", "que falta",
		"queria que ele tivesse aqui", "queria que ela tivesse aqui"],
	"desamparo": ["não sei o que fazer", "nao sei o que fazer",
		"não consigo sozinho", "nao consigo sozinho",
		"me ajuda, por favor", "não me deixa aqui"],
	"teimosia": ["não vou", "nao vou", "já disse que não",
		"ja disse que nao", "não adianta insistir",
		"nao adianta insistir"],
	"impaciencia": ["bora logo", "demora demais", "cadê você",
		"cade voce", "já era pra ter", "ja era pra ter"],
	"duvida": ["será que", "sera que", "não sei se",
		"nao sei se", "e se não der", "e se nao der"],
	"confianca": ["confia em mim", "deixa comigo",
		"eu dou conta", "tá comigo", "ta comigo"],
	"sono": ["sono", "quero dormir", "preciso dormir",
		"tô caindo de sono", "to caindo de sono"],
	"frio": ["tô com frio", "to com frio", "que frio",
		"tremendo de frio", "gelado aqui"],
	# Onda 6: lexico das emocoes da onda 5 (fronteira/negacao
	# valem igual). "não tenho coragem" nao vira coragem.
	"desespero": ["não tem saída", "nao tem saida",
		"acabou tudo", "não aguento ver isso",
		"nao aguento ver isso", "perdi todo mundo"],
	"coragem": ["vou mesmo assim", "pode vir",
		"não tenho medo de ir", "nao tenho medo de ir",
		"a gente consegue atravessar"],
	"irritacao": ["para com isso", "chega disso",
		"que saco", "não enche", "nao enche"],
	"alerta": ["fica atento", "fica atenta", "olho vivo",
		"não baixa a guarda", "nao baixa a guarda",
		"tem alguma coisa aqui"],
	"calor": ["tô com calor", "to com calor", "que calor",
		"calor demais", "suando demais"],
	"fome": ["tô com fome", "to com fome", "que fome",
		"fome demais", "barriga roncando"],
	"sede": ["tô com sede", "to com sede", "que sede",
		"sede demais", "garganta seca"],
	# Onda 7: lexico das emocoes da onda 6 (fronteira/
	# negacao valem igual). "sem pressa" nao vira pressa.
	"admiracao": ["que lindo", "olha isso", "nunca vi",
		"que vista", "impressionante"],
	"desapontamento": ["achei que ia dar", "não foi dessa vez",
		"nao foi dessa vez", "que pena", "era pra ter dado"],
	"empolgacao": ["bora, bora", "consegui, consegui",
		"a gente achou", "é isso, é isso", "vamos conseguir"],
	"constrangimento": ["foi mal, foi mal", "desculpa aí",
		"desculpa ai", "não era pra falar", "nao era pra falar"],
	"enjoo": ["que cheiro", "tô enjoado", "to enjoado",
		"tô enjoada", "to enjoada", "vou vomitar"],
	"pressa": ["tô com pressa", "to com pressa",
		"preciso ir agora", "tá tarde demais", "ta tarde demais"],
	"dor_contida": ["tá doendo", "ta doendo", "ai, meu",
		"segura a dor", "dói demais", "doi demais"],
	"vigilia": ["fica de olho", "de vigia", "não dorme",
		"nao dorme", "olho no escuro"],
	# Onda 8: lexico das emocoes da onda 7 (fronteira/
	# negacao valem igual). "sem preocupacao" nao vira
	# preocupacao; "anda logo" continua urgencia (gesto
	# anda_logo e do corpo, nao da voz).
	"melancolia": ["que saudade daqui", "era tão bom",
		"era tao bom", "não volta mais", "nao volta mais",
		"olhando a noite"],
	"euforia": ["a gente conseguiu", "é ele, é ele",
		"e ele, e ele", "não acredito, é você",
		"nao acredito, e voce"],
	"timidez": ["desculpa incomodar", "se não for pedir",
		"se nao for pedir", "posso só", "posso so"],
	"preocupacao": ["tô preocupado", "to preocupado",
		"tô preocupada", "to preocupada", "e se ele",
		"e se ela", "será que ele tá bem"],
	"assombro": ["que foi aquilo", "meu deus, olha",
		"não pode ser isso", "nao pode ser isso"],
	"resignacao": ["fazer o quê", "fazer o que",
		"é o que tem", "e o que tem", "não tem jeito",
		"nao tem jeito"],
	"saciedade": ["tô satisfeito", "to satisfeito",
		"tô satisfeita", "to satisfeita", "barriga cheia",
		"já comi demais", "ja comi demais"],
	"desdem": ["tanto faz pra mim", "problema seu",
		"não me importa mais", "nao me importa mais"],
	# Onda 9: lexico das emocoes da onda 8 (fronteira/
	# negacao valem igual). "sem nostalgia" nao vira
	# nostalgia; termos longos pra nao roubar fala alheia.
	"nostalgia": ["que nostalgia", "lembra quando a gente",
		"naquele tempo era", "a casa era cheia"],
	"encanto": ["que coisa linda", "olha que bonito",
		"nunca vi nada assim", "que noite bonita"],
	"apreensao": ["tô apreensivo", "to apreensivo",
		"tô apreensiva", "to apreensiva",
		"alguma coisa tá errada", "alguma coisa ta errada"],
	"contemplacao": ["olhando o farol", "só olhando a noite",
		"so olhando a noite", "que silêncio bom",
		"que silencio bom"],
	"arrependimento": ["me arrependo", "devia ter voltado",
		"foi mal ter ido", "não devia ter saído",
		"nao devia ter saido"],
	"incredulidade": ["não acredito que é você",
		"nao acredito que e voce", "é você mesmo",
		"e voce mesmo", "como pode ser"],
	"satisfacao": ["tô bem agora", "to bem agora",
		"valeu a pena", "foi bom demais"],
	"acolhimento": ["vem cá, fica", "vem ca, fica",
		"tá em casa aqui", "ta em casa aqui",
		"senta aqui comigo"],
	# Onda 10: lexico das emocoes da onda 9 (fronteira/
	# negacao valem igual). "sem entusiasmo" nao vira
	# entusiasmo; termos longos pra nao roubar fala alheia.
	"entusiasmo": ["tô empolgado demais", "to empolgado demais",
		"que alegria boa", "bora comemorar isso"],
	"hesitacao": ["não sei se vou", "nao sei se vou",
		"tô em dúvida aqui", "to em duvida aqui",
		"deixa eu pensar um pouco"],
	"protecao": ["fica atrás de mim", "fica atras de mim",
		"eu te protejo aqui", "não chega perto dela"],
	"despedida": ["vou sentir saudade daqui",
		"fica bem por aqui", "até um dia desses",
		"ate um dia desses"],
	"reencontro": ["te ver de novo aqui",
		"achei que tinha te perdido",
		"você tá vivo mesmo", "voce ta vivo mesmo"],
	"apetite": ["que cheiro bom de comida",
		"abriu meu apetite", "tô com vontade de comer",
		"to com vontade de comer"],
	"descanso": ["só descansar um pouco", "so descansar um pouco",
		"ombro soltou agora", "respirar e descansar"],
	"pertencimento": ["aqui é meu lugar", "aqui e meu lugar",
		"essa casa é minha", "essa casa e minha",
		"pertenço a esse lugar"],
	# Onda 11: lexico das emocoes da onda 10 (fronteira/
	# negacao valem igual). "sem aconchego" nao vira
	# aconchego; termos longos pra nao roubar fala alheia.
	"aconchego": ["que aconchego bom", "tô aconchegado aqui",
		"to aconchegado aqui", "fica aqui comigo um pouco"],
	"inquietacao": ["tô inquieto demais", "to inquieto demais",
		"não consigo ficar parado", "nao consigo ficar parado"],
	"devaneio": ["viajei aqui agora", "tava longe daqui agora",
		"olhando o céu da noite", "olhando o ceu da noite"],
	"cumplicidade": ["só entre a gente", "so entre a gente",
		"segredo nosso aqui", "tamo junto nisso"],
	"estranheza": ["que estranho isso aqui", "não reconheço esse lugar",
		"nao reconheco esse lugar", "tudo diferente aqui"],
	"mansidao": ["tô manso agora", "to manso agora",
		"sem pressa nenhuma agora", "calma que tá tudo bem"],
	"aperto_peito": ["aperto no peito aqui", "peito apertado demais",
		"falta ar aqui dentro"],
	"leveza": ["tô leve agora", "to leve agora",
		"peso saiu de mim", "respirando leve aqui"],
	# Onda 12: lexico das emocoes da onda 11 (fronteira/
	# negacao valem igual). "sem abrigo" nao vira abrigo;
	# termos longos pra nao roubar fala alheia.
	"abrigo": ["aqui tô abrigado", "aqui to abrigado",
		"abrigo seguro aqui", "fica abrigado aqui"],
	"sobressalto": ["que susto foi esse", "tomei um susto aqui",
		"quase pulei da cadeira"],
	"sonolencia": ["olhos pesados demais",
		"sonolência batendo aqui", "sonolencia batendo aqui",
		"sono batendo forte"],
	"intimidade": ["só a gente sabe disso", "so a gente sabe disso",
		"perto assim de você", "perto assim de voce"],
	"pudor": ["que vergonha de mim", "não consigo olhar pra ela",
		"nao consigo olhar pra ela", "vergonha do que eu fiz"],
	"desvelo": ["cuido de você aqui", "cuido de voce aqui",
		"deixa que eu cuido", "tô cuidando de tudo aqui"],
	"quietude": ["quietude boa aqui", "tudo quieto agora aqui",
		"silêncio bom demais", "silencio bom demais"],
	"aguardo": ["tô esperando ela voltar", "to esperando ela voltar",
		"aguardando aqui na porta", "esperando a resposta dela"],
	# Onda 13: lexico das emocoes da onda 12 (fronteira/
	# negacao valem igual). "sem relaxamento" nao vira
	# relaxamento; termos longos pra nao roubar fala.
	"realizacao": ["terminei e ficou bom",
		"fiz isso com as minhas mãos",
		"fiz isso com as minhas maos",
		"ficou pronto do meu jeito"],
	"desafogo": ["que alívio bom aqui", "que alivio bom aqui",
		"soltei o ar de vez", "peso caiu dos ombros"],
	"empenho": ["tô empenhado nisso aqui",
		"to empenhado nisso aqui",
		"foco total nessa tarefa",
		"caprichando em cada detalhe"],
	"distracao": ["viajei olhando pra longe",
		"tava distraído aqui agora",
		"tava distraido aqui agora",
		"perdi o fio da conversa"],
	"perplexidade": ["não entendi nada disso",
		"nao entendi nada disso",
		"que negócio é esse aqui",
		"que negocio e esse aqui",
		"fiquei perplexo com isso"],
	"zelo": ["cuidando com todo zelo",
		"com zelo em cada canto",
		"guardando isso com cuidado",
		"zelando por cada detalhe"],
	"afobacao": ["tô afobado demais aqui",
		"to afobado demais aqui",
		"fazendo tudo de uma vez",
		"correndo sem olhar direito"],
	"relaxamento": ["tô relaxado demais aqui",
		"to relaxado demais aqui",
		"ombros soltos de vez",
		"relaxando sem pressa nenhuma"],
	# Onda 14: lexico das emocoes da onda 13 (fronteira/
	# negacao valem igual). "sem sossego" nao vira
	# sossego; termos longos pra nao roubar fala.
	"contentamento": ["tô contente demais aqui",
		"to contente demais aqui",
		"contentamento bom demais",
		"feliz com isso aqui agora"],
	"sossego": ["sossego bom demais aqui",
		"tô sossegado demais aqui",
		"to sossegado demais aqui",
		"quieto e sossegado aqui"],
	"expectativa": ["na expectativa disso aqui",
		"esperando ansioso por isso",
		"expectativa grande demais aqui",
		"de olho esperando ela chegar"],
	"cordialidade": ["prazer em te ver aqui",
		"que bom te ver de novo",
		"seja bem-vindo aqui em casa",
		"seja bem vindo aqui em casa"],
	"atencao": ["prestando atenção nisso aqui",
		"prestando atencao nisso aqui",
		"ouvindo com atenção total",
		"ouvindo com atencao total"],
	"receio": ["tô com receio disso aqui",
		"to com receio disso aqui",
		"receio de voltar pra lá",
		"receio de voltar pra la"],
	"descontracao": ["tô descontraído demais aqui",
		"to descontraido demais aqui",
		"descontração boa demais aqui",
		"solto e descontraído aqui"],
	"apreco": ["tenho apreço por você aqui",
		"tenho apreco por voce aqui",
		"apreço grande por essa casa",
		"guardo isso com apreço"],
	# Onda 15: lexico das emocoes da onda 14 (fronteira/
	# negacao valem igual). Termos longos pra nao roubar
	# fala; "sem foco" nao vira foco de estudo.
	"foco_estudo": ["tô focado demais aqui",
		"to focado demais aqui",
		"concentrado nisso aqui agora",
		"foco total nisso aqui"],
	"interesse": ["tô interessado demais aqui",
		"to interessado demais aqui",
		"interesse grande nisso aqui",
		"quero saber mais disso aqui"],
	"compreensao": ["agora eu entendi isso aqui",
		"compreendi tudo isso aqui agora",
		"faz sentido isso aqui agora",
		"entendi o que você quis dizer"],
	"confusao_estudo": ["tô confuso demais aqui",
		"to confuso demais aqui",
		"confusão grande na minha cabeça",
		"não tô entendendo nada aqui"],
	"esforco_mental": ["pensando forte nisso aqui",
		"esforço mental grande demais aqui",
		"forçando a cabeça nisso aqui",
		"tentando lembrar disso aqui"],
	"alivio_estudo": ["que alívio bom demais aqui",
		"que alivio bom demais aqui",
		"tô aliviado demais aqui",
		"to aliviado demais aqui"],
	"espanto_estudo": ["tô espantado demais aqui",
		"to espantado demais aqui",
		"espanto grande demais aqui",
		"não acredito nisso aqui agora"],
	"determinacao_estudo": ["determinado a estudar isso aqui",
		"determinação no estudo de verdade",
		"vou estudar até entender isso",
		"firme no estudo até o fim"],
}


static func _eh_letra(c: int) -> bool:
	return (c >= 97 and c <= 122) or (c >= 224 and c <= 255)


const _TETO_CACHE_EMOCAO: int = 48
static var _cache_emocao: Dictionary = {}
static var _cache_emocao_hits: int = 0


static func cache_emocao_hits() -> int:
	return _cache_emocao_hits


static func cache_emocao_tamanho() -> int:
	return _cache_emocao.size()


static func emocao_inferida(texto: String) -> String:
	# Cache por texto exato (onda 7): pre-aquecer, tocar e
	# envelope resolvem a mesma fala; a inferencia e funcao
	# pura do texto, entao o cache nao muda resultado.
	if _cache_emocao.has(texto):
		_cache_emocao_hits += 1
		# Perf (onda 9): hit promove pra cauda (LRU) —
		# a fala repetida da cena atual nao e despejada
		# pela metade antiga so por ter nascido cedo.
		var guardada: String = String(_cache_emocao[texto])
		_cache_emocao.erase(texto)
		_cache_emocao[texto] = guardada
		return guardada
	var resultado: String = _emocao_inferida_sem_cache(texto)
	if _cache_emocao.size() >= _TETO_CACHE_EMOCAO:
		# Perf (onda 8): despeja a metade mais antiga, nao
		# o cache inteiro — a fala repetida da cena atual
		# continua acertando depois do teto.
		for chave: String in _cache_emocao.keys() \
				.slice(0, _TETO_CACHE_EMOCAO / 2):
			_cache_emocao.erase(chave)
	_cache_emocao[texto] = resultado
	return resultado


static func _emocao_inferida_sem_cache(texto: String) -> String:
	var personagem: String = personagem_da_legenda(texto)
	if personagem.begins_with("jornalista"):
		return "neutro"
	# Rubrica/parenteses sao removidos do texto falavel, entao a
	# emocao deles so existe no texto CRU: ler antes do lexico
	# (antes "[sussurra] vem ca" vocalizava neutro em volume cheio).
	var cru: String = texto.to_lower()
	for par: Array in [["[sussurra", "sussurro"],
			["(sussurrando)", "sussurro"],
			["[chora", "choro"], ["(chorando)", "choro"],
			["[soluça", "choro"], ["[ri]", "rindo"],
			["[rindo", "rindo"], ["(rindo)", "rindo"],
			["[risada", "rindo"], ["(gritando)", "urgencia"],
			["(tossindo)", "cansaco"], ["(gemendo)", "tristeza"],
			["(ansioso)", "ansiedade"], ["(ansiosa)", "ansiedade"],
			["(em pânico)", "panico"], ["(em panico)", "panico"],
			["(determinado)", "determinacao"],
			["(grato)", "gratidao"], ["(grata)", "gratidao"],
			["(culpado)", "culpa"], ["(frustrado)", "frustracao"],
			["(sereno)", "serenidade"], ["(curioso)", "curiosidade"],
			["(soluçando)", "choro"], ["(solucando)", "choro"],
			["(com saudade)", "saudade"],
			["(desamparado)", "desamparo"],
			["(desamparada)", "desamparo"],
			["(teimoso)", "teimosia"], ["(teimosa)", "teimosia"],
			["(impaciente)", "impaciencia"],
			["(em dúvida)", "duvida"], ["(em duvida)", "duvida"],
			["(confiante)", "confianca"],
			["(com sono)", "sono"], ["(sonolento)", "sono"],
			["(sonolenta)", "sono"], ["(bocejando)", "sono"],
			["(com frio)", "frio"],
			["(tremendo de frio)", "frio"],
			["(desesperado)", "desespero"],
			["(desesperada)", "desespero"],
			["(com coragem)", "coragem"],
			["(corajoso)", "coragem"], ["(corajosa)", "coragem"],
			["(irritado)", "irritacao"],
			["(irritada)", "irritacao"],
			["(em alerta)", "alerta"], ["(atento)", "alerta"],
			["(atenta)", "alerta"],
			["(com calor)", "calor"], ["(com fome)", "fome"],
			["(com sede)", "sede"],
			["(admirado)", "admiracao"],
			["(admirada)", "admiracao"],
			["(desapontado)", "desapontamento"],
			["(desapontada)", "desapontamento"],
			["(empolgado)", "empolgacao"],
			["(empolgada)", "empolgacao"],
			["(constrangido)", "constrangimento"],
			["(constrangida)", "constrangimento"],
			["(enjoado)", "enjoo"], ["(enjoada)", "enjoo"],
			["(com enjoo)", "enjoo"],
			["(com pressa)", "pressa"],
			["(apressado)", "pressa"],
			["(apressada)", "pressa"],
			["(com dor)", "dor_contida"],
			["(segurando a dor)", "dor_contida"],
			["(de vigília)", "vigilia"],
			["(de vigilia)", "vigilia"],
			["(vigiando)", "vigilia"],
			["(melancólico)", "melancolia"],
			["(melancolico)", "melancolia"],
			["(melancólica)", "melancolia"],
			["(eufórico)", "euforia"],
			["(euforico)", "euforia"],
			["(eufórica)", "euforia"],
			["(tímido)", "timidez"], ["(timido)", "timidez"],
			["(tímida)", "timidez"],
			["(preocupado)", "preocupacao"],
			["(preocupada)", "preocupacao"],
			["(assombrado)", "assombro"],
			["(assombrada)", "assombro"],
			["(resignado)", "resignacao"],
			["(resignada)", "resignacao"],
			["(satisfeito)", "saciedade"],
			["(satisfeita)", "saciedade"],
			["(com desdém)", "desdem"],
			["(com desdem)", "desdem"],
			["(nostálgico)", "nostalgia"],
			["(nostalgico)", "nostalgia"],
			["(nostálgica)", "nostalgia"],
			["(encantado)", "encanto"],
			["(encantada)", "encanto"],
			["(apreensivo)", "apreensao"],
			["(apreensiva)", "apreensao"],
			["(contemplando)", "contemplacao"],
			["(arrependido)", "arrependimento"],
			["(arrependida)", "arrependimento"],
			["(incrédulo)", "incredulidade"],
			["(incredulo)", "incredulidade"],
			["(incrédula)", "incredulidade"],
			["(com satisfação)", "satisfacao"],
			["(com satisfacao)", "satisfacao"],
			["(acolhedor)", "acolhimento"],
			["(acolhedora)", "acolhimento"],
			["(entusiasmado)", "entusiasmo"],
			["(entusiasmada)", "entusiasmo"],
			["(hesitante)", "hesitacao"],
			["(com hesitação)", "hesitacao"],
			["(protetor)", "protecao"],
			["(protetora)", "protecao"],
			["(se despedindo)", "despedida"],
			["(de despedida)", "despedida"],
			["(de reencontro)", "reencontro"],
			["(com apetite)", "apetite"],
			["(descansado)", "descanso"],
			["(descansada)", "descanso"],
			["(pertencente)", "pertencimento"],
			["(com pertencimento)", "pertencimento"],
			["(aconchegado)", "aconchego"],
			["(aconchegada)", "aconchego"],
			["(com aconchego)", "aconchego"],
			["(inquieto)", "inquietacao"],
			["(inquieta)", "inquietacao"],
			["(devaneando)", "devaneio"],
			["(em devaneio)", "devaneio"],
			["(cúmplice)", "cumplicidade"],
			["(cumplice)", "cumplicidade"],
			["(estranhando)", "estranheza"],
			["(com estranheza)", "estranheza"],
			["(manso)", "mansidao"],
			["(mansa)", "mansidao"],
			["(com aperto no peito)", "aperto_peito"],
			["(peito apertado)", "aperto_peito"],
			["(leve)", "leveza"],
			["(com leveza)", "leveza"],
			["(em abrigo)", "abrigo"],
			["(se abrigando)", "abrigo"],
			["(sobressalto)", "sobressalto"],
			["(com sobressalto)", "sobressalto"],
			["(com sonolência)", "sonolencia"],
			["(olhos pesados)", "sonolencia"],
			["(com intimidade)", "intimidade"],
			["(íntimo)", "intimidade"],
			["(com pudor)", "pudor"],
			["(pudor)", "pudor"],
			["(com desvelo)", "desvelo"],
			["(desvelado)", "desvelo"],
			["(em quietude)", "quietude"],
			["(com quietude)", "quietude"],
			["(em aguardo)", "aguardo"],
			["(aguardando)", "aguardo"],
			["(realizado)", "realizacao"],
			["(com realização)", "realizacao"],
			["(aliviado)", "desafogo"],
			["(com desafogo)", "desafogo"],
			["(empenhado)", "empenho"],
			["(com empenho)", "empenho"],
			["(distraído)", "distracao"],
			["(com distração)", "distracao"],
			["(perplexo)", "perplexidade"],
			["(com perplexidade)", "perplexidade"],
			["(zeloso)", "zelo"],
			["(com zelo)", "zelo"],
			["(afobado)", "afobacao"],
			["(com afobação)", "afobacao"],
			["(relaxado)", "relaxamento"],
			["(em relaxamento)", "relaxamento"],
			["(contente)", "contentamento"],
			["(com contentamento)", "contentamento"],
			["(sossegado)", "sossego"],
			["(em sossego)", "sossego"],
			["(na expectativa)", "expectativa"],
			["(com expectativa)", "expectativa"],
			["(cordial)", "cordialidade"],
			["(com cordialidade)", "cordialidade"],
			["(com atenção)", "atencao"],
			["(prestando atenção)", "atencao"],
			["(com receio)", "receio"],
			["(receoso)", "receio"],
			["(descontraído)", "descontracao"],
			["(com descontração)", "descontracao"],
			["(com apreço)", "apreco"],
			["(apreço)", "apreco"],
			["(focado no estudo)", "foco_estudo"],
			["(concentrado)", "foco_estudo"],
			["(interessado)", "interesse"],
			["(com interesse)", "interesse"],
			["(compreendendo)", "compreensao"],
			["(entendendo agora)", "compreensao"],
			["(confuso com)", "confusao_estudo"],
			["(com confusão)", "confusao_estudo"],
			["(esforço mental)", "esforco_mental"],
			["(pensando forte)", "esforco_mental"],
			["(alívio do estudo)", "alivio_estudo"],
			["(aliviado do estudo)", "alivio_estudo"],
			["(espantado)", "espanto_estudo"],
			["(com espanto)", "espanto_estudo"],
			["(determinado a estudar)", "determinacao_estudo"],
			["(determinação no estudo)", "determinacao_estudo"]]:
		if String(par[0]) in cru:
			return String(par[1])
	var fala: String = texto_da_fala(texto).to_lower()
	if fala == "":
		fala = texto.to_lower()
	var melhor: String = "neutro"
	var melhor_pontos: int = 0
	for emocao: String in _LEXICO_EMOCAO:
		var pontos: int = 0
		for termo: String in _LEXICO_EMOCAO[emocao]:
			# Negacao logo antes cancela o termo: "nao corre"
			# nao e urgencia, "nao tenho medo" nao e medo.
			var busca: int = 0
			while true:
				var achou: int = fala.find(termo, busca)
				if achou < 0:
					break
				# Fronteira de palavra: "corredor" nao e "corre",
				# "sonolento" nao e "sono" — substring crua dava
				# urgencia/cansaco em fala calma de exploracao.
				var antes_c: int = fala.unicode_at(achou - 1) \
					if achou > 0 else 32
				var fim: int = achou + termo.length()
				var depois_c: int = fala.unicode_at(fim) \
					if fim < fala.length() else 32
				if _eh_letra(antes_c) or _eh_letra(depois_c):
					busca = achou + 1
					continue
				# Negacao so cancela colada no termo ("nao corre");
				# "nao sei, corre!" continua urgencia.
				var antes: String = fala.substr(
					maxi(achou - 12, 0), mini(achou, 12)).strip_edges()
				if antes.ends_with("não") or antes.ends_with("nao") \
						or antes.ends_with("nunca") \
						or antes.ends_with("sem"):
					busca = achou + termo.length()
					continue
				pontos += 2
				break
		if pontos > melhor_pontos:
			melhor_pontos = pontos
			melhor = emocao
	if melhor_pontos > 0:
		return melhor
	# Sem lexico: pontuacao e caixa dao o tom.
	var letras: int = 0
	var maiusculas: int = 0
	for i: int in fala.length():
		var c: int = fala.unicode_at(i)
		if c >= 97 and c <= 122:
			letras += 1
	# (texto ja minusculo; caixa alta le da legenda crua)
	var crua: String = texto_da_fala(texto)
	var mai: int = 0
	var tot: int = 0
	for i: int in crua.length():
		var c: int = crua.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 192 and c <= 222):
			mai += 1
			tot += 1
		elif (c >= 97 and c <= 122) or (c >= 224 and c <= 254):
			tot += 1
	if tot >= 4 and float(mai) / float(tot) > 0.7:
		return "urgencia" if fala.ends_with("!") else "raiva"
	if fala.ends_with("?!") or fala.ends_with("!?"):
		return "surpresa"
	if fala.ends_with("…") or fala.ends_with("..."):
		return "tristeza"
	return "neutro"


## Intensidade da fala 0..1 lida da escrita: "!" repetido,
## caixa alta e palavras de reforco sobem; reticencias e frase
## curta e calma descem. Usada quando a emocao e "auto" (ganho
## e f0 acompanham sem trocar a emocao). Jornalista tem teto:
## broadcast nao grita.
static func intensidade_inferida(texto: String) -> float:
	var fala: String = texto_da_fala(texto)
	if fala == "":
		fala = texto
	var valor: float = 0.45
	valor += 0.13 * float(mini(fala.count("!"), 3))
	valor += 0.05 * float(mini(fala.count("?"), 2))
	if fala.ends_with("…") or fala.ends_with("..."):
		valor -= 0.14
	var letras: int = 0
	var mai: int = 0
	for i: int in fala.length():
		var c: int = fala.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 192 and c <= 222):
			letras += 1
			mai += 1
		elif (c >= 97 and c <= 122) or (c >= 224 and c <= 254):
			letras += 1
	if letras >= 4:
		valor += 0.32 * float(mai) / float(letras)
	var baixa: String = fala.to_lower()
	for reforco: String in ["muito", "demais", "por favor!",
			"agora", "nunca", "sempre"]:
		if reforco in baixa:
			valor += 0.04
	if personagem_da_legenda(texto).begins_with("jornalista"):
		valor = minf(valor, 0.55)
	return clampf(valor, 0.05, 1.0)


## Resolve a emocao pedida em [dict_inicio, dict_fim]: "medo"
## simples, "medo+tristeza" mistura os parametros (media),
## "neutro>medo" transiciona ao longo da fala. Desconhecida
## vira neutro. A encenacao declara; isto so interpreta.
static func _resolver_emocao(emocao: String) -> Array:
	var nome: String = emocao.to_lower().strip_edges()
	if ">" in nome:
		var partes: PackedStringArray = nome.split(">", false, 1)
		if partes.size() == 2 and partes[0] in EMOCOES_VOZ \
				and partes[1] in EMOCOES_VOZ:
			return [EMOCOES_VOZ[partes[0]], EMOCOES_VOZ[partes[1]]]
	if "+" in nome:
		var partes2: PackedStringArray = nome.split("+", false, 1)
		if partes2.size() == 2 and partes2[0] in EMOCOES_VOZ \
				and partes2[1] in EMOCOES_VOZ:
			var a: Dictionary = EMOCOES_VOZ[partes2[0]]
			var b: Dictionary = EMOCOES_VOZ[partes2[1]]
			var mistura: Dictionary = {}
			for chave: String in a:
				mistura[chave] = (float(a[chave])
					+ float(b.get(chave, a[chave]))) * 0.5
			for chave2: String in b:
				if chave2 not in mistura:
					mistura[chave2] = float(b[chave2]) * 0.5 \
						+ 0.5 * float(a.get(chave2, 1.0))
			return [mistura, {}]
	if nome in EMOCOES_VOZ:
		return [EMOCOES_VOZ[nome], {}]
	return [EMOCOES_VOZ["neutro"], {}]


## Estados fisicos da voz (nao sao emocao): ferido/doente/frio/
## sem_folego modulam ritmo, sopro, tremor e nasalidade por
## cima do perfil e da emocao. voz_fala_estado e o atalho.
const ESTADOS_VOZ: Dictionary = {
	"ferido": {"ritmo": 0.85, "sopro": 1.6, "tremor": 0.4,
		"ganho": 0.9, "pausa": 1.3, "respiracao": 1.7},
	"doente": {"ritmo": 0.9, "sopro": 1.3, "tremor": 0.1,
		"ganho": 0.92, "pausa": 1.15, "respiracao": 1.3,
		"nasal_extra": 0.22, "formante": 0.97},
	"frio": {"ritmo": 0.94, "sopro": 1.2, "tremor": 0.55,
		"ganho": 0.95, "pausa": 1.1, "respiracao": 1.4,
		"tremor_hz": 13.0},
	"sem_folego": {"ritmo": 0.88, "sopro": 1.8, "tremor": 0.2,
		"ganho": 0.94, "pausa": 1.55, "respiracao": 2.3},
}


## Caminho convencional da gravacao real de uma fala (docs/vozes.md):
## audio/vozes/<personagem>/<md5 do texto falavel, 12 hex>.ogg
## O hash e do texto SEM prefixo/rubrica: trocar a emocao nao muda o
## arquivo; trocar uma palavra da fala muda (e volta pra sintese ate
## regravar — nunca toca gravacao de outra fala).
static func caminho_gravacao_voz(personagem: String,
		texto: String) -> String:
	var chave: String = normalizar_personagem_voz(personagem)
	if chave == "":
		chave = personagem_da_legenda(texto)
	if chave == "":
		return ""
	var fala: String = texto_da_fala(texto)
	if fala == "":
		return ""
	return "%s/%s/%s.ogg" % [PASTA_GRAVACOES_VOZ, chave,
		fala.md5_text().substr(0, 12)]


## Stream gravado se existir no caminho convencional, senao null
## (quem chama cai pra sintese). So .ogg/.wav importados pelo Godot.
static func _gravacao_voz(personagem: String,
		texto: String) -> AudioStream:
	var caminho: String = caminho_gravacao_voz(personagem, texto)
	if caminho == "" or _gravacao_ausente.has(caminho):
		return null
	for ext: String in [".ogg", ".wav"]:
		var tentativa: String = caminho.trim_suffix(".ogg") + ext
		if ResourceLoader.exists(tentativa):
			var recurso: Resource = load(tentativa)
			if recurso is AudioStream:
				return recurso as AudioStream
	# Teto (onda 17): uma entrada por fala do jogo inteiro
	# crescia sem limite; despeja metade e o disco volta a
	# ser consultado 1x por fala despejada (barato, raro).
	if _gravacao_ausente.size() >= 512:
		for chave_aus: String in _gravacao_ausente.keys() \
				.slice(0, 256):
			_gravacao_ausente.erase(chave_aus)
	_gravacao_ausente[caminho] = true
	return null


## Canal da fala: "" (presenca), "radio" (bandpass + chiado),
## "tv" (presenca broadcast + compressao). Legenda decide sozinha
## quando canal nao vem: [radio] -> radio, jornalista -> tv.
static func canal_da_legenda(legenda: String,
		personagem: String = "") -> String:
	var texto: String = legenda.strip_edges().to_lower()
	if texto.begins_with("[rádio") or texto.begins_with("[radio"):
		return "radio"
	var chave: String = normalizar_personagem_voz(personagem)
	if chave == "":
		chave = personagem_da_legenda(legenda)
	if chave.begins_with("jornalista"):
		return "tv"
	return ""

## Stream da vocalização de uma fala. `duracao` é o tempo da
## legenda na tela (0 = estima pelo texto): a voz termina antes
## dela sair, nunca atropela o intervalo entre falas. Retorna null
## se não há o que vocalizar (texto sem vogal, ex.: "...").
## `qualidade` 0 Baixa sintetiza com menos harmônicos (mais barato);
## o volume percebido é o mesmo (RMS normalizado).
## `canal` "" decide pela legenda ([radio]/jornalista); "presenca"
## forca sem canal. `distancia_m` > 0 afasta: ganho cai e o agudo
## some (passa-baixa), sem renormar o RMS. emocao "auto" infere do
## texto. Gravacao real no caminho convencional vence a sintese.
static func _resolver_pedido_voz(personagem: String, texto: String,
		duracao: float, emocao: String, qualidade: int,
		canal: String, distancia_m: float,
		estado: String) -> Dictionary:
	if not _voz_ligada:
		return {}
	var chave_personagem: String = normalizar_personagem_voz(personagem)
	if chave_personagem == "":
		chave_personagem = personagem_da_legenda(texto)
		if chave_personagem == "":
			return {}
	var fala: String = texto_da_fala(texto)
	if fala == "":
		return {}
	var emocao_n: String = emocao.to_lower().strip_edges()
	# Intensidade da escrita SEMPRE (declarada ou inferida): o
	# gameplay resolve a emocao e passa explicita, entao limitar
	# ao "auto" fazia grito e sussurro sairem no mesmo ganho/tom.
	var intensidade: float = intensidade_inferida(texto)
	if emocao_n == "auto" or emocao_n == "":
		emocao_n = emocao_inferida(texto)
	elif emocao_n not in EMOCOES_VOZ and "+" not in emocao_n \
			and ">" not in emocao_n:
		emocao_n = "neutro"
	var estado_n: String = estado.to_lower().strip_edges()
	if estado_n not in ESTADOS_VOZ:
		estado_n = ""
	var canal_n: String = canal.to_lower()
	if canal_n == "":
		canal_n = canal_da_legenda(texto, chave_personagem)
	elif canal_n == "presenca":
		canal_n = ""
	elif canal_n not in ["radio", "tv", "parede", "telefone",
			"eco_rua"]:
		canal_n = ""
	var qualidade_n: int = clampi(qualidade, 0, 2)
	var duracao_q: float = snappedf(maxf(duracao, 0.0), 0.1)
	var distancia_q: float = snappedf(clampf(distancia_m, 0.0, 30.0), 1.0)
	var chave_cache: String = "voz|%s|%s|%.1f|%d|%s|%.0f|%s|%s|%.2f" % [
		chave_personagem, emocao_n, duracao_q, qualidade_n, canal_n,
		distancia_q, fala.md5_text(), estado_n, intensidade]
	return {"personagem": chave_personagem, "fala": fala,
		"emocao": emocao_n, "estado": estado_n, "canal": canal_n,
		"qualidade": qualidade_n, "duracao_q": duracao_q,
		"distancia_q": distancia_q, "intensidade": intensidade,
		"chave_cache": chave_cache}


## Insere no cache de voz com teto LRU (main thread sempre:
## quem renderiza em worker entrega amostras e o deferred de
## conclusao chama isto). Ja presente = mantem o existente.
static func _inserir_cache_voz(chave_cache: String,
		stream: AudioStreamWAV) -> AudioStreamWAV:
	if _cache_voz.has(chave_cache):
		return _cache_voz[chave_cache] as AudioStreamWAV
	_cache_voz[chave_cache] = stream
	_cache_voz_ordem.append(chave_cache)
	_cache_voz_bytes += stream.data.size()
	while _cache_voz_ordem.size() > _TETO_CACHE_VOZ \
			or _cache_voz_bytes > _TETO_CACHE_VOZ_BYTES:
		var antiga: String = _cache_voz_ordem.pop_front()
		var velho := _cache_voz.get(antiga) as AudioStreamWAV
		if velho != null:
			_cache_voz_bytes -= velho.data.size()
		_cache_voz.erase(antiga)
	return stream


static func voz_fala(personagem: String, texto: String,
		duracao: float = 0.0, emocao: String = "neutro",
		qualidade: int = 1, canal: String = "",
		distancia_m: float = 0.0,
		estado: String = "") -> AudioStreamWAV:
	var pedido: Dictionary = _resolver_pedido_voz(personagem, texto,
		duracao, emocao, qualidade, canal, distancia_m, estado)
	if pedido.is_empty():
		return null
	var gravada: AudioStream = _gravacao_voz(
		String(pedido["personagem"]), texto)
	if gravada is AudioStreamWAV:
		return gravada as AudioStreamWAV
	var chave_cache: String = String(pedido["chave_cache"])
	if _cache_voz.has(chave_cache):
		_cache_voz_hits += 1
		# LRU: quem toca de novo nao e despejado primeiro.
		_cache_voz_ordem.erase(chave_cache)
		_cache_voz_ordem.append(chave_cache)
		return _cache_voz[chave_cache] as AudioStreamWAV
	_cache_voz_misses += 1
	var t_sintese: int = Time.get_ticks_msec()
	# Duracao quantizada tambem na sintese: a chave do cache e o
	# PCM nascem do mesmo numero (repetir = mesmo stream).
	var stream: AudioStreamWAV = _voz_fala_impl(
		String(pedido["personagem"]), String(pedido["fala"]),
		float(pedido["duracao_q"]), String(pedido["emocao"]),
		int(pedido["qualidade"]), String(pedido["canal"]),
		float(pedido["distancia_q"]), String(pedido["estado"]),
		float(pedido["intensidade"]))
	_sinteses_voz += 1
	var ms_sintese: int = Time.get_ticks_msec() - t_sintese
	_tempo_sintese_voz_ms += ms_sintese
	_tempo_sintese_voz_max_ms = maxi(_tempo_sintese_voz_max_ms,
		ms_sintese)
	if stream == null:
		return null
	return _inserir_cache_voz(chave_cache, stream)


## A fala ja toca sem sintetizar? (cache ou gravacao real).
## Nao sintetiza, nao promove LRU: so consulta.
static func voz_pronta(personagem: String, texto: String,
		duracao: float = 0.0, emocao: String = "neutro",
		qualidade: int = 1, canal: String = "",
		distancia_m: float = 0.0, estado: String = "") -> bool:
	var pedido: Dictionary = _resolver_pedido_voz(personagem, texto,
		duracao, emocao, qualidade, canal, distancia_m, estado)
	if pedido.is_empty():
		return false
	if _cache_voz.has(String(pedido["chave_cache"])):
		return true
	return _gravacao_voz(String(pedido["personagem"]), texto) != null


## Pre-aquecimento ASSINCRONO de voz (onda 3): a sintese fria
## sincrona custava 124-177ms na main thread (medido na onda 2)
## no frame em que a legenda entra ou no intervalo. Aqui o
## render puro (amostras locais, semente fixa) roda no
## WorkerThreadPool, UM por vez pra nao disputar CPU com o
## jogo, e a insercao no cache volta pra main via deferred —
## mesmo desenho da trilha. PCM byte a byte igual ao sincrono.
## Retorna true se ja esta pronta ou foi agendada; false se a
## fala nao vocaliza (rubrica/WhatsApp/voz desligada) ou a fila
## estourou o teto. Quem toca antes de ficar pronta cai no
## caminho sincrono de sempre (nunca espera, nunca atrasa a
## legenda); a conclusao tardia nao duplica bytes no cache.
const _TETO_FILA_VOZ_ASYNC: int = 24
static var _fila_voz_async: Array = []  # pedidos aguardando worker
static var _voz_async_ativo: String = ""  # chave renderizando
static var _voz_async_tarefa: int = -1
static var _voz_async_encerrando: bool = false
static var _voz_async_agendadas: int = 0
static var _voz_async_concluidas: int = 0


static func preaquecer_voz_async(personagem: String, texto: String,
		duracao: float = 0.0, emocao: String = "neutro",
		qualidade: int = 1, canal: String = "",
		distancia_m: float = 0.0, estado: String = "") -> bool:
	var pedido: Dictionary = _resolver_pedido_voz(personagem, texto,
		duracao, emocao, qualidade, canal, distancia_m, estado)
	if pedido.is_empty():
		return false
	var chave: String = String(pedido["chave_cache"])
	if _cache_voz.has(chave) or _voz_async_ativo == chave:
		return true
	for i_pend: int in _fila_voz_async.size():
		if String(_fila_voz_async[i_pend]["chave_cache"]) == chave:
			# Onda 17: pedir de novo = virou a proxima fala
			# (intervalo pre-aquece a seguinte); promove pra
			# frente em vez de esperar atras de pedido velho.
			if i_pend > 0:
				var promovido: Dictionary = \
					_fila_voz_async[i_pend]
				_fila_voz_async.remove_at(i_pend)
				_fila_voz_async.push_front(promovido)
			return true
	if _gravacao_voz(String(pedido["personagem"]), texto) != null:
		return true
	if _fila_voz_async.size() >= _TETO_FILA_VOZ_ASYNC:
		# Fila cheia: o pedido novo (proxima fala) e mais
		# urgente que o fundo da fila (fala de daqui a pouco);
		# descarta o mais velho aguardando, nunca o ativo.
		_fila_voz_async.pop_front()
	_fila_voz_async.append(pedido)
	_voz_async_agendadas += 1
	_voz_async_encerrando = false
	_despachar_voz_async()
	return true


static func _despachar_voz_async() -> void:
	if _voz_async_ativo != "" or _fila_voz_async.is_empty():
		return
	var pedido: Dictionary = _fila_voz_async.pop_front()
	_voz_async_ativo = String(pedido["chave_cache"])
	_voz_async_tarefa = WorkerThreadPool.add_task(
		_render_voz_async.bind(pedido))


static func _render_voz_async(pedido: Dictionary) -> void:
	# Worker: so amostras locais. Nada de cache/disco/stream aqui.
	var amostras: PackedFloat32Array = _voz_fala_amostras(
		String(pedido["personagem"]), String(pedido["fala"]),
		float(pedido["duracao_q"]), String(pedido["emocao"]),
		int(pedido["qualidade"]), String(pedido["canal"]),
		float(pedido["distancia_q"]), String(pedido["estado"]),
		float(pedido["intensidade"]))
	# App encerrando com render em curso: sem arvore, nao ha
	# main pra receber a conclusao (erro de teardown no QA).
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null or arvore.root == null:
		return
	_concluir_voz_async.call_deferred(
		String(pedido["chave_cache"]), amostras)


static func _concluir_voz_async(chave_cache: String,
		amostras: PackedFloat32Array) -> void:
	_voz_async_ativo = ""
	_voz_async_tarefa = -1
	_voz_async_concluidas += 1
	if not amostras.is_empty() and not _cache_voz.has(chave_cache):
		_inserir_cache_voz(chave_cache, _wav(amostras, false))
	if not _voz_async_encerrando:
		_despachar_voz_async()


## Encerramento limpo: espera o render em curso (max ~200ms)
## e descarta a fila, em vez de deixar o worker chamando
## funcao de script ja descarregado no teardown (SCRIPT
## ERROR no quit do QA). Quem chama: VozDialogo._exit_tree.
static func aguardar_voz_async() -> void:
	_voz_async_encerrando = true
	_fila_voz_async.clear()
	if _voz_async_tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_voz_async_tarefa)
		_voz_async_tarefa = -1
		_voz_async_ativo = ""


## Pressao de memoria: despeja os LRU mais antigos do cache de
## voz ate liberar `fracao` dos bytes (1.0 = tudo). Quem esta
## tocando segura a propria referencia: despejar nunca corta a
## fala em curso, so volta a sintetizar na proxima vez.
static func liberar_memoria_voz(fracao: float = 0.5) -> int:
	var alvo: int = int(float(_cache_voz_bytes) \
		* clampf(fracao, 0.0, 1.0))
	var liberados: int = 0
	while liberados < alvo and not _cache_voz_ordem.is_empty():
		var antiga: String = _cache_voz_ordem.pop_front()
		var velho := _cache_voz.get(antiga) as AudioStreamWAV
		if velho != null:
			_cache_voz_bytes -= velho.data.size()
			liberados += velho.data.size()
		_cache_voz.erase(antiga)
	return liberados


## Pressao de memoria geral: voz + cache de sons (trilha e
## violino do menu protegidos: ressintetizar dezenas de
## segundos sob pressao e pior que o PCM residente; o resto
## volta do disco/sintese sob demanda).
static func liberar_memoria(fracao: float = 0.5) -> int:
	var liberados: int = liberar_memoria_voz(fracao)
	var alvo: int = int(float(_cache_bytes) \
		* clampf(fracao, 0.0, 1.0))
	var liberados_geral: int = 0
	while liberados_geral < alvo and _cache_ordem.size() > 1:
		var vitima: String = ""
		for candidata: String in _cache_ordem:
			if candidata != "violino_menu" \
					and not candidata.begins_with(
						"trilha_noite_cafe_"):
				vitima = candidata
				break
		if vitima == "":
			break
		var velho := _cache.get(vitima) as AudioStreamWAV
		if velho != null:
			_cache_bytes -= velho.data.size()
			liberados_geral += velho.data.size()
		_cache.erase(vitima)
		_cache_ordem.erase(vitima)
	return liberados + liberados_geral


## Atalho: fala com estado fisico (ferido/doente/frio/
## sem_folego) por cima de perfil+emocao.
static func voz_fala_estado(personagem: String, texto: String,
		estado: String, duracao: float = 0.0,
		emocao: String = "neutro") -> AudioStreamWAV:
	return voz_fala(personagem, texto, duracao, emocao, 1, "",
		0.0, estado)


## Pré-aquece uma fala no cache (sintetiza agora, toca depois sem
## custo). Chamar durante o intervalo entre legendas ou no
## carregamento da cena com as falas seguintes — a síntese fria de
## uma fala longa é o único custo relevante deste sistema.
static func preaquecer_voz(personagem: String, texto: String,
		duracao: float = 0.0, emocao: String = "neutro",
		qualidade: int = 1, canal: String = "",
		distancia_m: float = 0.0) -> bool:
	return voz_fala(personagem, texto, duracao, emocao,
		qualidade, canal, distancia_m) != null


## Pre-aquece as proximas falas de uma vez (ex.: as 3 legendas
## seguintes no intervalo/carregamento). Cada item: [personagem,
## texto, duracao, emocao] (emocao opcional, "auto" infere).
## Devolve quantas entraram no cache.
static func preaquecer_voz_lote(falas: Array,
		qualidade: int = 1) -> int:
	var prontas: int = 0
	for item: Variant in falas:
		if item is Array and (item as Array).size() >= 3:
			var linha: Array = item
			var emocao_item: String = String(linha[3]) \
				if linha.size() >= 4 else "auto"
			if preaquecer_voz(String(linha[0]), String(linha[1]),
					float(linha[2]), emocao_item, qualidade):
				prontas += 1
	return prontas


static func metricas_voz() -> Dictionary:
	return {"perfis": PERFIS_VOZ.size(),
		"emocoes": EMOCOES_VOZ.size(),
		"voz_ligada": _voz_ligada,
		"escritas_voz_ligada": _escritas_voz_ligada,
		"cache_voz_entradas": _cache_voz.size(),
		"cache_voz_bytes": _cache_voz_bytes,
		"cache_voz_hits": _cache_voz_hits,
		"cache_voz_misses": _cache_voz_misses,
		"teto_cache_voz": _TETO_CACHE_VOZ,
		"teto_cache_voz_bytes": _TETO_CACHE_VOZ_BYTES,
		"sinteses_voz": _sinteses_voz,
		"tempo_sintese_voz_ms_total": _tempo_sintese_voz_ms,
		"tempo_sintese_voz_ms_media": float(
			_tempo_sintese_voz_ms) / float(maxi(_sinteses_voz, 1)),
		"tempo_sintese_voz_ms_max": _tempo_sintese_voz_max_ms,
		"fila_voz_restante": _fila_voz.size(),
		"voz_async_pendentes": _fila_voz_async.size()
			+ (1 if _voz_async_ativo != "" else 0),
		"voz_async_agendadas": _voz_async_agendadas,
		"voz_async_concluidas": _voz_async_concluidas}


## Pre-aquecimento incremental de voz: enfileira as proximas
## falas e sintetiza UMA por passo (chamar 1x/frame no intervalo
## entre legendas ou no carregamento — nunca a fila inteira num
## frame so, que e onde o engasgo mora).
const _TETO_FILA_VOZ: int = 32


static func enfileirar_voz_lote(falas: Array) -> int:
	var enfileiradas: int = 0
	for item: Variant in falas:
		if _fila_voz.size() >= _TETO_FILA_VOZ:
			break
		if item is Array and (item as Array).size() >= 3:
			# Dedup: a mesma fala enfileirada 2x sintetizava 2x
			# (a segunda so batia no cache, mas ocupava o passo).
			var chave_fila: String = "%s|%s" % [String(item[0]),
				String(item[1]).md5_text()]
			var ja: bool = false
			for existente: Array in _fila_voz:
				if "%s|%s" % [String(existente[0]),
						String(existente[1]).md5_text()] == chave_fila:
					ja = true
					break
			if ja:
				continue
			_fila_voz.append(item)
			enfileiradas += 1
	return enfileiradas


static func preaquecer_voz_passo() -> int:
	if _fila_voz.is_empty():
		return 0
	var linha: Array = _fila_voz.pop_front()
	var emocao_item: String = String(linha[3]) \
		if linha.size() >= 4 else "auto"
	# Agenda no worker: o passo era sintese sincrona de
	# 124-177ms na main thread disfarcada de "incremental".
	preaquecer_voz_async(String(linha[0]), String(linha[1]),
		float(linha[2]), emocao_item)
	return _fila_voz.size()


## Vogal base (código de a/e/i/o/u) ou 0 se não é vogal.
static func _vogal_base(c: int) -> int:
	match c:
		97, 224, 225, 226, 227:  # a à á â ã
			return 97
		101, 232, 233, 234, 7869:  # e è é ê ẽ
			return 101
		105, 236, 237, 297:  # i ì í ĩ
			return 105
		111, 242, 243, 244, 245:  # o ò ó ô õ
			return 111
		117, 249, 250, 252, 361:  # u ù ú ü ũ
			return 117
	return 0


## Vogal escrita com til (ã/õ/ẽ/ĩ/ũ): nasalizada de verdade.
static func _vogal_nasal_escrita(c: int) -> bool:
	return c in [227, 245, 7869, 297, 361]


## Vogal com acento grafico (á é í ó ú â ê ô à): marca a tonica.
static func _vogal_acentuada(c: int) -> bool:
	return c in [224, 225, 226, 233, 234, 237, 243, 244, 250]


## Palavras-funcao atonas do pt-BR: comprimem no ritmo e nao
## recebem acento (de/a/o/que/pra...). E o que separa fala de
## leitura silaba a silaba.
const _PALAVRAS_FUNCAO: Array[String] = ["a", "o", "e", "de", "do",
	"da", "em", "no", "na", "que", "com", "sem", "por", "pra",
	"pro", "um", "uma", "ao", "à", "se", "me", "te", "lhe", "os",
	"as", "dos", "das", "nos", "nas", "pelo", "pela", "dum",
	"duma", "num", "numa"]


## Tipo de ataque consonantal antes da vogal: 0 vogal/aberto,
## 1 fricativa (s/f/v/z/x/j/ch), 2 plosiva (p/t/k/b/d/g/c/q),
## 3 nasal (m/n), 4 líquida (l/r). Só molda o ataque da sílaba.
static func _ataque_consoante(c: int) -> int:
	match c:
		115, 102, 118, 122, 120, 106:  # s f v z x j
			return 1
		112, 116, 107, 98, 100, 103, 99, 113:  # p t k b d g c q
			return 2
		109, 110:  # m n
			return 3
		108, 114:  # l r
			return 4
	return 0


## Quebra a fala em sílabas (grupos de vogal) com ataque, pausa
## depois e acento lexical aproximado do pt-BR: acento gráfico
## manda; palavra terminada em i/u/l/r/z/x/ão/õe é oxítona;
## o resto é paroxítona; palavra-função é átona e comprimida.
## Cada sílaba: [vogal, ataque, pausa_depois_s, acento 0..1,15,
## tipo_pausa (0 nenhuma, 1 vírgula, 2 ponto, 3 !/?, 4 retic.),
## caractere do ataque (1001 ch, 1002 lh, 1003 nh, 1004 rr/r
## inicial), vogal_final do ditongo (0 = monotongo), nasal,
## coda (0 nenhuma, 1 s, 3 m/n, 4 r), ênfase (palavra em caixa
## alta no meio da frase), palavra_funcao].
static func _silabas_da_fala(fala: String) -> Array:
	var texto: String = fala.to_lower()
	# Grito total (>70% caixa) nao e enfase de palavra: e grito.
	var letras_tot: int = 0
	var mai_tot: int = 0
	for i0: int in fala.length():
		var c0: int = fala.unicode_at(i0)
		if (c0 >= 65 and c0 <= 90) or (c0 >= 192 and c0 <= 222):
			letras_tot += 1
			mai_tot += 1
		elif (c0 >= 97 and c0 <= 122) or (c0 >= 224 and c0 <= 254):
			letras_tot += 1
	var grito_total: bool = letras_tot >= 4 \
		and float(mai_tot) / float(letras_tot) > 0.7
	var silabas: Array = []
	var palavra: Array[int] = []  # índices das sílabas da palavra
	var palavra_texto: String = ""
	var palavra_crua: String = ""
	var tonica_grafica: int = -1  # índice dentro da palavra
	var ataque_pendente: int = 0
	var caractere_pendente: int = 0
	var inicio_palavra: bool = true
	var i: int = 0
	while i < texto.length():
		var c: int = texto.unicode_at(i)
		var vogal: int = _vogal_base(c)
		if vogal != 0:
			# Grupo de vogais = uma sílaba; manda a forte e a
			# ultima vira destino do ditongo (pai: a->i).
			var escolhida: int = vogal
			var ultima_vogal: int = vogal
			var nasal: bool = _vogal_nasal_escrita(c)
			var acentuada: bool = _vogal_acentuada(c)
			var j: int = i
			while j < texto.length() \
					and _vogal_base(texto.unicode_at(j)) != 0:
				var cj: int = texto.unicode_at(j)
				var v: int = _vogal_base(cj)
				if v == 97 or v == 101 or v == 111:
					escolhida = v
				ultima_vogal = v
				nasal = nasal or _vogal_nasal_escrita(cj)
				acentuada = acentuada or _vogal_acentuada(cj)
				palavra_texto += String.chr(cj)
				palavra_crua += String.chr(fala.unicode_at(j)) \
					if j < fala.length() else ""
				j += 1
			var ditongo: int = ultima_vogal \
				if j - i >= 2 and ultima_vogal != escolhida else 0
			silabas.append([escolhida, ataque_pendente, 0.0, 0.72,
				0, caractere_pendente, ditongo, nasal, 0, false,
				false])
			if acentuada:
				tonica_grafica = palavra.size()
			palavra.append(silabas.size() - 1)
			ataque_pendente = 0
			caractere_pendente = 0
			inicio_palavra = false
			i = j
			continue
		var proximo: int = texto.unicode_at(i + 1) \
			if i + 1 < texto.length() else 0
		var proxima_vogal: bool = _vogal_base(proximo) != 0
		# Digrafos: ch/lh/nh sao um som so; rr vibra forte.
		if proximo == 104 and c in [99, 108, 110]:  # ch lh nh
			ataque_pendente = 1 if c == 99 else (4 if c == 108 else 3)
			caractere_pendente = 1001 if c == 99 \
				else (1002 if c == 108 else 1003)
			palavra_texto += String.chr(c) + "h"
			palavra_crua += String.chr(fala.unicode_at(i)) \
				if i < fala.length() else ""
			palavra_crua += String.chr(fala.unicode_at(i + 1)) \
				if i + 1 < fala.length() else ""
			inicio_palavra = false
			i += 2
			continue
		if c == 114 and proximo == 114:  # rr
			ataque_pendente = 4
			caractere_pendente = 1004
			palavra_texto += "rr"
			palavra_crua += "rr"
			inicio_palavra = false
			i += 2
			continue
		var ataque: int = _ataque_consoante(c)
		if ataque != 0 and proxima_vogal:
			# Onset: consoante antes de vogal ataca a silaba.
			ataque_pendente = ataque
			caractere_pendente = 1004 if c == 114 \
				and inicio_palavra else c
		elif ataque != 0 and not silabas.is_empty() \
				and not palavra.is_empty():
			# Coda: consoante fechando a silaba (bem/mas/mar).
			# m/n nasaliza a vogal; s sibila na cauda; r vibra
			# curto. Plosiva de coda (ritmo) quase nao soa: ignora.
			var ultima_s: Array = silabas[silabas.size() - 1]
			if c in [109, 110]:
				ultima_s[8] = 3
				ultima_s[7] = true
			elif c == 115:
				ultima_s[8] = 1
			elif c == 114:
				ultima_s[8] = 4
		if c >= 97 and c <= 122 or c >= 224 and c <= 254:
			palavra_texto += String.chr(c)
			palavra_crua += String.chr(fala.unicode_at(i)) \
				if i < fala.length() else ""
			inicio_palavra = false
		var pausa: float = 0.0
		var tipo_pausa: int = 0
		match c:
			44:  # ,
				pausa = 0.16
				tipo_pausa = 1
			59, 58:  # ; :
				pausa = 0.22
				tipo_pausa = 2
			46:  # .
				pausa = 0.30
				tipo_pausa = 2
			33, 63:  # ! ?
				pausa = 0.28
				tipo_pausa = 3
			8230:  # …
				pausa = 0.52
				tipo_pausa = 4
			8212, 8211:  # — –
				pausa = 0.20
				tipo_pausa = 1
			10:  # quebra de linha
				pausa = 0.24
				tipo_pausa = 2
		if pausa > 0.0 and not silabas.is_empty():
			var ultima: Array = silabas[silabas.size() - 1]
			if pausa >= float(ultima[2]):
				ultima[2] = pausa
				ultima[4] = tipo_pausa
		if c == 32 or pausa > 0.0:
			_fechar_palavra(silabas, palavra, palavra_texto,
				palavra_crua, tonica_grafica, grito_total)
			palavra.clear()
			palavra_texto = ""
			palavra_crua = ""
			tonica_grafica = -1
			inicio_palavra = true
			ataque_pendente = 0
			caractere_pendente = 0
		i += 1
	_fechar_palavra(silabas, palavra, palavra_texto, palavra_crua,
		tonica_grafica, grito_total)
	return silabas


## Fecha a palavra: resolve acento lexical, palavra-funcao e
## enfase (caixa alta parcial) nas silabas ja emitidas.
static func _fechar_palavra(silabas: Array, palavra: Array[int],
		texto_palavra: String, crua: String, tonica_grafica: int,
		grito_total: bool) -> void:
	if palavra.is_empty():
		return
	var funcao: bool = texto_palavra in _PALAVRAS_FUNCAO
	var enfase: bool = false
	if not grito_total and crua.length() >= 3:
		var mai: int = 0
		var tot: int = 0
		for i: int in crua.length():
			var c: int = crua.unicode_at(i)
			if (c >= 65 and c <= 90) or (c >= 192 and c <= 222):
				mai += 1
				tot += 1
			elif (c >= 97 and c <= 122) or (c >= 224 and c <= 254):
				tot += 1
		enfase = tot >= 3 and mai == tot
	var tonica: int = -1
	if funcao:
		tonica = -1
	elif tonica_grafica >= 0:
		tonica = tonica_grafica
	elif palavra.size() == 1:
		tonica = 0
	elif texto_palavra.ends_with("ão") \
			or texto_palavra.ends_with("õe") \
			or texto_palavra.ends_with("ã") \
			or texto_palavra.ends_with("õ"):
		tonica = palavra.size() - 1
	elif texto_palavra.length() > 0 and texto_palavra.unicode_at(
			texto_palavra.length() - 1) in [105, 117, 108, 114,
			122, 120]:  # i u l r z x: oxitona
		tonica = palavra.size() - 1
	else:
		tonica = palavra.size() - 2
	for pos: int in palavra.size():
		var silaba: Array = silabas[palavra[pos]]
		silaba[10] = funcao
		silaba[9] = enfase
		if funcao:
			silaba[3] = 0.5
		elif pos == tonica:
			silaba[3] = 1.15 if enfase else 1.0
		elif palavra.size() == 1:
			silaba[3] = 0.92
		else:
			silaba[3] = 0.68


static func _voz_fala_impl(personagem: String, fala: String,
		duracao: float, emocao: String,
		qualidade: int, canal: String = "",
		distancia_m: float = 0.0, estado: String = "",
		intensidade: float = 0.5) -> AudioStreamWAV:
	var amostras: PackedFloat32Array = _voz_fala_amostras(
		personagem, fala, duracao, emocao, qualidade, canal,
		distancia_m, estado, intensidade)
	return null if amostras.is_empty() else _wav(amostras, false)


## Render puro da voz: amostras locais, semente fixa, nenhum
## cache/disco/recurso — seguro no WorkerThreadPool (onda 3).
## Vazio = nada pra vocalizar (silabas vazias).
static func _voz_fala_amostras(personagem: String, fala: String,
		duracao: float, emocao: String,
		qualidade: int, canal: String = "",
		distancia_m: float = 0.0, estado: String = "",
		intensidade: float = 0.5) -> PackedFloat32Array:
	var perfil: Dictionary = PERFIS_VOZ[personagem]
	var resolvida: Array = _resolver_emocao(emocao)
	var emo: Dictionary = resolvida[0]
	var emo_fim: Dictionary = resolvida[1]
	var est: Dictionary = ESTADOS_VOZ.get(estado, {})
	var silabas: Array = _silabas_da_fala(fala)
	if silabas.is_empty():
		return PackedFloat32Array()
	# Grito escrito (CAIXA ALTA / "!") sobe intensidade e tom.
	var letras: int = 0
	var maiusculas: int = 0
	for i: int in fala.length():
		var c: int = fala.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 192 and c <= 222):
			letras += 1
			maiusculas += 1
		elif (c >= 97 and c <= 122) or (c >= 224 and c <= 254):
			letras += 1
	var grito: float = 1.0
	if letras >= 4 and float(maiusculas) / float(letras) > 0.7:
		grito = 1.28
	elif fala.ends_with("!"):
		grito = 1.12
	var fala_limpa: String = fala.strip_edges()
	var fala_baixa: String = fala_limpa.to_lower()
	var pergunta: bool = fala_limpa.ends_with("?")
	var exclamacao: bool = fala_limpa.ends_with("!")
	var reticencias: bool = fala_limpa.ends_with("…") \
		or fala_limpa.ends_with("...")
	# Pergunta QU- (quem/onde/como...) cai no final; sim/nao sobe.
	var pergunta_qu: bool = pergunta and (
		fala_baixa.begins_with("quem") or fala_baixa.begins_with("onde")
		or fala_baixa.begins_with("quando")
		or fala_baixa.begins_with("como")
		or fala_baixa.begins_with("por que")
		or fala_baixa.begins_with("porque")
		or fala_baixa.begins_with("qual")
		or fala_baixa.begins_with("quanto")
		or fala_baixa.begins_with("o que")
		or fala_baixa.begins_with("cadê")
		or fala_baixa.begins_with("cade"))
	var virgulas: int = fala.count(",")
	var ritmo: float = float(perfil["ritmo"]) * float(emo["ritmo"]) \
		* float(est.get("ritmo", 1.0))
	if not emo_fim.is_empty():
		ritmo *= sqrt(float(emo_fim["ritmo"]) / float(emo["ritmo"]))
	var pausa_mult: float = float(perfil.get("pausa_mult", 1.0)) \
		* float(emo.get("pausa", 1.0)) * float(est.get("pausa", 1.0))
	var pausas_total: float = 0.0
	for silaba: Array in silabas:
		pausas_total += float(silaba[2]) * pausa_mult
	# Pesos de duracao por silaba (acento/ritmo/alongamentos): o
	# natural soma os pesos — alongar o final nao trunca a ultima
	# silaba nem estoura o teto da legenda. Palavra-funcao
	# comprime; enfase alonga; ditongo/coda pesam um pouco mais.
	var pesos_silaba := PackedFloat32Array()
	pesos_silaba.resize(silabas.size())
	var soma_pesos: float = 0.0
	for indice_p: int in silabas.size():
		var silaba_p: Array = silabas[indice_p]
		var peso: float = (0.74 + 0.44 * float(silaba_p[3])) \
			* (1.0 + 0.07 * sin(float(indice_p) * 2.39
				+ float(silabas.size())))
		if bool(silaba_p[10]):
			peso *= 0.62
		if bool(silaba_p[9]):
			peso *= 1.18
		if int(silaba_p[6]) != 0:
			peso *= 1.12
		if int(silaba_p[8]) != 0:
			peso *= 1.08
		if float(silaba_p[2]) >= 0.2:
			peso *= 1.22
		if indice_p == silabas.size() - 1:
			peso *= 1.45 if reticencias else 1.28
			if pergunta and not pergunta_qu:
				peso *= 1.12
		pesos_silaba[indice_p] = peso
		soma_pesos += peso
	# Respiracao inicial: fala longa ou emocional comeca com o
	# folego entrando (dentro do tempo da legenda, nao fora).
	var emocao_nome: String = emocao.to_lower()
	var resp_inicial: float = 0.0
	if silabas.size() >= 9 or emocao_nome in ["medo", "tristeza",
			"choro", "pensativo", "cansaco", "sussurro"] \
			or estado == "sem_folego":
		resp_inicial = 0.16
	var natural: float = soma_pesos / ritmo + pausas_total \
		+ resp_inicial
	# A voz cabe na legenda com folga: termina ~8% antes dela sair
	# (intervalo entre falas é respiro, não é pra voz vazar nele).
	# Legenda longa pra fala curta não vira voz em câmera lenta:
	# no máximo estica 35% além do natural e acaba antes.
	var alvo: float = natural
	if duracao > 0.4:
		var teto: float = duracao * 0.92
		alvo = minf(maxf(natural, minf(teto, natural * 1.35)), teto) \
			if natural <= teto else teto
	alvo = clampf(alvo, 0.32, 8.0)
	var escala_tempo: float = alvo / maxf(natural, 0.01)
	var cauda: float = 0.16
	if duracao > 0.4:
		cauda = minf(cauda, maxf(duracao - alvo, 0.04))
	var total: int = int((alvo + cauda) * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente(personagem + fala, silabas.size())
	var f0_base: float = float(perfil["f0"]) * float(emo["f0"]) \
		* (1.0 + (grito - 1.0) * 0.45) \
		* (0.97 + 0.06 * intensidade)
	var faixa: float = float(perfil["faixa"]) * float(emo["faixa"])
	var rolamento: float = clampf(float(perfil["rolamento"]) \
		+ float(emo["aspereza"]), 0.3, 0.88)
	var sopro: float = float(perfil["sopro"]) \
		* float(emo.get("sopro", 1.0)) * float(est.get("sopro", 1.0))
	var rouquidao: float = float(perfil["rouquidao"])
	var tremor: float = clampf(float(perfil["tremor"]) \
		+ float(emo["tremor"]) + float(est.get("tremor", 0.0)),
		0.0, 1.2)
	var tremor_hz: float = float(est.get("tremor_hz", 11.0))
	var vibrato: float = float(perfil.get("vibrato", 0.004))
	var vibrato_hz: float = float(perfil.get("vibrato_hz", 5.5))
	var jitter_amt: float = float(perfil.get("jitter", 0.005)) \
		* float(emo.get("jitter", 1.0))
	var shimmer: float = float(perfil.get("shimmer", 0.04)) \
		* float(emo.get("jitter", 1.0))
	var respiracao: float = float(perfil.get("respiracao", 0.5)) \
		* float(emo.get("respiracao", 1.0)) \
		* float(est.get("respiracao", 1.0))
	var brilho: float = float(perfil.get("brilho", 1.0))
	var peito: float = float(perfil.get("peito", 0.15))
	var nasal_amt: float = float(perfil.get("nasal", 0.1)) \
		+ float(est.get("nasal_extra", 0.0))
	var ataque_mult: float = float(perfil.get("ataque_mult", 1.0)) \
		* float(emo.get("ataque", 1.0))
	var dinamica: float = float(perfil.get("dinamica", 1.0))
	var final_mult: float = float(emo.get("final", 1.0))
	var banda: float = float(emo.get("banda", 1.0))
	var vozeamento: float = float(emo.get("vozeamento", 1.0))
	var soluco: float = float(emo.get("soluco", 0.0))
	var pulso_riso: float = float(emo.get("pulso_riso", 0.0))
	# Presenca F4/F5 derivada do brilho do perfil (Marquise tem,
	# Amaric quase nao): e o "corte" da voz na mix.
	# 24h: presenca mais forte — com o tilt por frequencia a
	# Marquise ficou mais escura que o Amaric no proxy de agudo;
	# F4/F5 e o que separa voz aberta de voz de peito.
	var presenca: float = clampf(0.05 + 0.45 * (brilho - 0.7),
		0.02, 0.30)
	var escala_f: float = float(perfil["formante"]) \
		* float(est.get("formante", 1.0))
	# 24h: harmonicos por FREQUENCIA, nao por contagem. Com 9 fixos
	# o Amaric (90 Hz) parava em 810 Hz e F2/F3 nunca soavam — voz
	# grave virava ronco sem vogal. A wavetable e lookup: subir o
	# teto (Baixa 3,8k / Media 5,2k / Alta 6,5k) custa so montar a
	# tabela 1x por vogal, zero por amostra tocada.
	var teto_hz: float = [3800.0, 5200.0, 6500.0][qualidade]
	var harmonicos: int = clampi(int(teto_hz
		/ maxf(float(perfil["f0"]), 40.0)), 8, 48)
	var tabelas_vogal: Dictionary = {}  # wavetable por vogal+nasal
	var respiracoes: Array = []  # [inicio_s, dur_s, ganho] nas pausas
	if resp_inicial > 0.0:
		respiracoes.append([0.01, resp_inicial * escala_tempo,
			0.055 * respiracao])
	var jitter_estado: float = 0.0
	var contorno_anterior: float = 1.0  # 24h: f0 sem degrau
	var fase_nasal: float = 0.0
	var fase_palatal: float = 0.0
	var fase: float = 0.0
	var ruido_suave: float = 0.0
	var corpo_suave: float = 0.0
	var estado_ruido: int = 1234567
	var tempo: float = resp_inicial * escala_tempo
	var grupo_inicio: int = 0  # reset entoacional apos pausa longa
	var tabela_anterior: PackedFloat32Array = PackedFloat32Array()
	for indice: int in silabas.size():
		var silaba: Array = silabas[indice]
		var vogal: int = int(silaba[0])
		var ataque: int = int(silaba[1])
		var acento: float = float(silaba[3])
		var tipo_pausa_s: int = int(silaba[4])
		var caractere_ataque: int = int(silaba[5])
		var ditongo: int = int(silaba[6])
		var nasal_vogal: bool = bool(silaba[7])
		var coda: int = int(silaba[8])
		var enfase: bool = bool(silaba[9])
		var progresso: float = float(indice) \
			/ float(maxi(silabas.size() - 1, 1))
		# Transicao de emocao: parametros deslizam ao longo da fala.
		var f0_mult_s: float = 1.0
		var faixa_s: float = faixa
		var sopro_s: float = sopro
		var ataque_s: float = ataque_mult
		if not emo_fim.is_empty():
			var w: float = smoothstep(0.15, 0.9, progresso)
			f0_mult_s = lerpf(1.0, float(emo_fim["f0"])
				/ float(emo["f0"]), w)
			faixa_s = faixa * lerpf(1.0, float(emo_fim["faixa"])
				/ float(emo["faixa"]), w)
			sopro_s = sopro * lerpf(1.0,
				float(emo_fim.get("sopro", 1.0))
				/ float(emo.get("sopro", 1.0)), w)
			ataque_s = ataque_mult * lerpf(1.0,
				float(emo_fim.get("ataque", 1.0))
				/ float(emo.get("ataque", 1.0)), w)
		var dur_silaba: float = escala_tempo / ritmo \
			* pesos_silaba[indice]
		var inicio: int = int(tempo * float(TAXA))
		var fim: int = mini(total, int((tempo + dur_silaba) \
			* float(TAXA)))
		var tabela: PackedFloat32Array = _tabela_vogal_voz(vogal,
			nasal_vogal, tabelas_vogal, harmonicos, f0_base,
			rolamento, escala_f, brilho, banda, peito, nasal_amt,
			presenca, rouquidao)
		var tabela_ditongo: PackedFloat32Array = tabela
		if ditongo != 0:
			tabela_ditongo = _tabela_vogal_voz(ditongo, nasal_vogal,
				tabelas_vogal, harmonicos, f0_base, rolamento,
				escala_f, brilho, banda, peito, nasal_amt,
				presenca, rouquidao)
		# Entonação: declinação do grupo entoacional (reseta apos
		# pausa longa) + acento + enfase + final.
		var grupo_tam: int = maxi(silabas.size() - grupo_inicio, 1)
		var progresso_grupo: float = float(indice - grupo_inicio) \
			/ float(maxi(grupo_tam - 1, 1))
		var contorno: float = 1.0 + faixa_s * (0.55 - progresso_grupo) \
			+ faixa_s * 0.7 * (acento - 0.72)
		if enfase:
			contorno += faixa_s * 0.85
		if exclamacao:
			# Pico no comeco da frase, queda depois (nao so volume).
			contorno += faixa_s * 0.9 * exp(-progresso * 3.0)
		if virgulas >= 2 and tipo_pausa_s == 1 \
				and indice < silabas.size() - 1:
			# Enumeracao: item antes da virgula sobe (suspensivo),
			# so o ultimo pousa.
			contorno += faixa_s * 0.55
		if tipo_pausa_s == 4 and indice < silabas.size() - 1:
			# Hesitacao no meio: f0 suspenso, nao cai (ele vai
			# continuar — a pausa e pensamento, nao fim).
			contorno += faixa_s * 0.5
		if pergunta and not pergunta_qu \
				and indice >= silabas.size() - 2:
			# Subida em rampa nas 2 ultimas silabas, nao degrau.
			var rampa: float = 0.45 if indice == silabas.size() - 2 \
				else 1.15
			contorno += faixa_s * rampa * final_mult
		if indice == silabas.size() - 1 and not (pergunta
				and not pergunta_qu):
			var queda: float = -1.35 if reticencias else -0.9
			if pergunta_qu:
				queda = -1.1
			contorno += faixa_s * queda * final_mult
		var jitter: float = 1.0 + rouquidao * 0.05 \
			* (rng.randf() * 2.0 - 1.0)
		# Blocos de 16 amostras: envelope, f0 (tremor/rouquidão) e
		# ataque consonantal são lentos — recalcular por amostra
		# custava pow/sin à toa. Ruído por LCG local determinístico.
		var passo_fase: float = f0_base * f0_mult_s \
			* jitter / float(TAXA)
		# Piso do envelope: dentro da palavra a voz nao zera entre
		# silabas (era o "ba-ba-ba" robotico); antes de pausa e na
		# ultima silaba o piso cai pra frase pousar de verdade.
		var piso_env: float = 0.38
		if float(silaba[2]) >= 0.08:
			piso_env = 0.14
		if indice == silabas.size() - 1:
			piso_env = 0.05
		var env_atual: float = 0.0
		var i: int = inicio
		while i < fim:
			var bloco_fim: int = mini(fim, i + 16)
			var u: float = float(i - inicio) \
				/ float(maxi(fim - inicio, 1))
			var u_fim: float = float(bloco_fim - inicio) \
				/ float(maxi(fim - inicio, 1))
			var t: float = float(i) / float(TAXA)
			var env_alvo: float = piso_env + (1.0 - piso_env) \
				* pow(sin(PI * clampf(u_fim, 0.0, 1.0)),
				0.65 * dinamica)
			# Shimmer: amplitude respira ~10 Hz, fase continua
			# (o salto de fase por silaba virava clique ritmico).
			env_alvo *= 1.0 + shimmer * sin(TAU * 10.3 * t)
			if soluco > 0.0:
				# Soluco: quebra irregular do envelope ~3,7 Hz.
				var quebra: float = pow(maxf(sin(TAU * 3.7 * t
					+ 1.9 * sin(TAU * 0.9 * t)), 0.0), 3.0)
				env_alvo *= 1.0 - soluco * 0.6 * quebra
			if pulso_riso > 0.0:
				# Pulsos de risada sobre a fala ~5,5 Hz.
				env_alvo *= 1.0 + pulso_riso * 0.45 \
					* sin(TAU * 5.5 * t + float(indice))
			var env_passo: float = (env_alvo - env_atual) \
				/ float(maxi(bloco_fim - i, 1))
			# Jitter como processo lento (OU): passeio com retorno
			# ao centro, nao sorteio novo a cada 0,7 ms (aspereza).
			jitter_estado = clampf(jitter_estado * 0.82 \
				+ (rng.randf() * 2.0 - 1.0) * 0.22, -1.0, 1.0)
			# Vibrato tardio: entra depois de 35% da silaba tonica.
			var vib: float = vibrato * acento \
				* smoothstep(0.35, 1.0, u) \
				* sin(TAU * vibrato_hz * t)
			# Contorno desliza da silaba anterior nos primeiros
			# 45% (entonacao e curva, nao escada de degraus).
			var contorno_u: float = lerpf(contorno_anterior,
				contorno, smoothstep(0.0, 0.45, u))
			var passo_bloco: float = passo_fase * contorno_u \
				* (1.0 + tremor * 0.035 * sin(TAU * tremor_hz * t) \
				+ rouquidao * 0.02 * sin(TAU * 27.0 * t + 1.3) \
				+ jitter_estado * jitter_amt + vib)
			if soluco > 0.0:
				passo_bloco *= 1.0 + soluco * 0.05 \
					* pow(maxf(sin(TAU * 3.7 * t + 0.6), 0.0), 2.0)
			if pulso_riso > 0.0:
				passo_bloco *= 1.0 + pulso_riso * 0.03 \
					* sin(TAU * 5.5 * t)
			# Ataque consonantal: [escala da voz, ruido agudo,
			# ruido grave] — cada consoante tem cor propria.
			var escala_ataque: float = 1.0
			var ruido_agudo: float = 0.0
			var ruido_grave: float = 0.0
			# Duracao de consoante e absoluta (~90 ms de
			# fricativa), nao fracao da silaba: silaba longa
			# nao vira "ssss" de 180 ms.
			var dur_fric: float = minf(clampf(0.34 * ataque_s,
				0.14, 0.5), 0.09 / maxf(dur_silaba, 0.05))
			if ataque == 1 and u < dur_fric:  # fricativas
				var forma: float = sin(PI * u / dur_fric)
				match caractere_ataque:
					1001:  # ch /ʃ/: palatal, mais grave e cheio
						escala_ataque = 0.3
						ruido_grave = 0.34 * ataque_s * forma
						ruido_agudo = 0.10 * ataque_s * forma
					106, 103:  # j /ʒ/ vozeado
						escala_ataque = 0.55
						ruido_grave = 0.26 * ataque_s * forma
					122:  # z vozeado
						escala_ataque = 0.55
						ruido_agudo = 0.24 * ataque_s * forma
					118:  # v vozeado suave
						escala_ataque = 0.6
						ruido_agudo = 0.16 * ataque_s * forma
					102:  # f: sopro difuso
						escala_ataque = 0.35
						ruido_agudo = 0.18 * ataque_s * forma
						ruido_grave = 0.08 * ataque_s * forma
					_:  # s/x: sibilo agudo
						escala_ataque = 0.35
						ruido_agudo = 0.38 * ataque_s * forma
			elif ataque == 2:  # plosivas
				var sonora: bool = caractere_ataque in [98, 100, 103]
				var u_ocl: float = minf(0.10 if sonora else 0.16,
					0.055 / maxf(dur_silaba, 0.05))
				if u < u_ocl:
					# Oclusao: sonora tem barra de vozeamento
					# (f0 grave audivel), surda e silencio.
					escala_ataque = 0.24 if sonora else 0.04
				elif u < 0.30:  # estouro (VOT menor na sonora)
					ruido_agudo = (0.13 if sonora else 0.24) \
						* ataque_s * sin(PI * (u - 0.13) / 0.17)
				elif u < 0.46 and not sonora:  # aspiração
					ruido_agudo = 0.10 * sin(PI * (u - 0.30) / 0.16)
			elif ataque == 3 and u < 0.42:  # nasais m/n/nh
				escala_ataque = 0.55
			elif ataque == 4 and u < 0.55:  # liquidas l/lh/r/rr
				if caractere_ataque == 1004:
					# rr/r inicial: vibrante forte, oclusoes
					# profundas ~25 Hz.
					escala_ataque = 0.30 + 0.70 \
						* absf(sin(TAU * 25.0 * t))
				elif caractere_ataque == 114:
					escala_ataque = 0.62 + 0.38 * sin(TAU * 25.0 * t)
				elif caractere_ataque == 1002:  # lh palatal
					escala_ataque = 0.72
				else:  # l: deslize macio
					escala_ataque = 0.78
			# Coda no fim da silaba: m/n murmura, s sibila, r vibra.
			var coda_u: float = smoothstep(0.68, 0.95, u)
			if coda == 1:
				ruido_agudo += 0.30 * ataque_s * coda_u
				escala_ataque *= 1.0 - 0.55 * coda_u
			elif coda == 4:
				escala_ataque *= 1.0 - 0.35 * coda_u \
					* (0.5 + 0.5 * sin(TAU * 25.0 * t))
			elif coda == 3:
				escala_ataque *= 1.0 - 0.4 * coda_u
			# Mistura ditongo/coarticulacao do bloco.
			var peso_ditongo: float = pow(u, 1.3) \
				if ditongo != 0 else 0.0
			var peso_coart: float = 0.0
			if not tabela_anterior.is_empty() and u < 0.25:
				peso_coart = (1.0 - u / 0.25) * 0.55
			# Inclinacao espectral: ataque brilhante, fim escuro.
			var alfa_corpo: float = 1.0 - 0.45 * u
			# 24h: coeficientes do bloco fora do loop de amostras
			# (u e fixo no bloco; fmod/%/lerpf por amostra custava
			# ~metade da sintese — fala fria era hitch de ~190 ms
			# na VM). Timbre identico, so aritmetica mais barata.
			var coef_corpo: float = escala_ataque * vozeamento
			var coef_suave: float = sopro_s * 1.6 \
				+ (1.0 - vozeamento) * 0.85 + ruido_grave \
				- ruido_agudo
			var ganho_silaba: float = acento \
				* (1.12 if enfase else 1.0)
			var tem_nasal: bool = ataque == 3 and u < 0.42
			var ganho_nasal: float = 0.16 * sin(PI * u / 0.42) \
				if tem_nasal else 0.0
			var tem_palatal: bool = (tem_nasal
				and caractere_ataque == 1003) or (ataque == 4
				and caractere_ataque == 1002 and u < 0.55)
			var ganho_palatal: float = 0.0
			if tem_palatal:
				ganho_palatal = (0.05 * sin(PI * u / 0.42)
					if ataque == 3 else 0.045 * sin(PI * u / 0.55))
			var tem_coda_nasal: bool = coda == 3 and u > 0.6
			var passo_nasal: float = TAU * 250.0 * escala_f \
				/ float(TAXA)
			var passo_palatal: float = TAU * 2300.0 * escala_f \
				/ float(TAXA)
			for j: int in range(i, bloco_fim):
				env_atual += env_passo
				fase += passo_bloco
				if fase >= 2.0:
					fase -= 2.0
				var pos_tabela: float = fase * 256.0
				var indice_tabela: int = int(pos_tabela)
				var fracao_tabela: float = pos_tabela \
					- float(indice_tabela)
				var indice2: int = (indice_tabela + 1) & 511
				var corpo: float = tabela[indice_tabela] \
					+ (tabela[indice2] - tabela[indice_tabela]) \
					* fracao_tabela
				if peso_ditongo > 0.01:
					var corpo_d: float = tabela_ditongo[indice_tabela] \
						+ (tabela_ditongo[indice2]
						- tabela_ditongo[indice_tabela]) \
						* fracao_tabela
					corpo += (corpo_d - corpo) * peso_ditongo
				if peso_coart > 0.01:
					var corpo_a: float = tabela_anterior[indice_tabela] \
						+ (tabela_anterior[indice2]
						- tabela_anterior[indice_tabela]) \
						* fracao_tabela
					corpo += (corpo_a - corpo) * peso_coart
				corpo_suave += (corpo - corpo_suave) * alfa_corpo
				estado_ruido = (estado_ruido * 1103515245 + 12345) \
					& 0x7fffffff
				var ruido: float = float(estado_ruido) \
					* 9.3132257e-10 - 1.0
				ruido_suave += (ruido - ruido_suave) * 0.24
				var valor: float = corpo_suave * coef_corpo \
					+ ruido_suave * coef_suave \
					+ ruido * ruido_agudo
				if tem_nasal:
					fase_nasal += passo_nasal
					valor += ganho_nasal * sin(fase_nasal)
				if tem_palatal:
					fase_palatal += passo_palatal
					valor += ganho_palatal * sin(fase_palatal)
				if tem_coda_nasal:
					fase_nasal += passo_nasal
					valor += 0.15 * coda_u * sin(fase_nasal)
				amostras[j] += valor * env_atual * ganho_silaba
			i = bloco_fim
		contorno_anterior = contorno
		tabela_anterior = tabela_ditongo if ditongo != 0 else tabela
		# 24h: pausa escala igual a silaba. O sqrt antigo fazia a
		# fala comprimida (legenda curta) somar mais que o alvo e
		# vazar pro intervalo entre falas.
		var pausa_s: float = float(silaba[2]) * pausa_mult \
			* escala_tempo
		if pausa_s >= 0.26 and indice < silabas.size() - 1:
			# Respiracao sutil na pausa longa (nunca na ultima: a
			# cauda e silencio pra legenda sair limpa).
			respiracoes.append([tempo + dur_silaba + 0.03,
				minf(pausa_s - 0.05, 0.42), 0.05 * respiracao])
		if pausa_s >= 0.2:
			grupo_inicio = indice + 1
		tempo += dur_silaba + pausa_s
	# Suspiro final: tristeza/cansaco/carinho/choro/pensativo
	# soltam o ar na cauda em vez de silencio digital.
	var suspiro: bool = emocao_nome in ["tristeza", "cansaco",
		"carinho", "choro", "pensativo"] \
		or emocao_nome.begins_with("tristeza") \
		or emocao_nome.ends_with("tristeza")
	# Volume consistente entre personagens/emoções: RMS alvo fixo
	# com teto de pico; pontas em zero (entrar/sair sem clique).
	var ataque_n: int = mini(total, int(0.012 * float(TAXA)))
	var cauda_n: int = mini(total, int(0.07 * float(TAXA)))
	for i: int in total:
		var ganho_ponta: float = 1.0
		if i < ataque_n:
			ganho_ponta = float(i) / float(maxi(ataque_n, 1))
		if i >= total - cauda_n:
			ganho_ponta *= float(total - 1 - i) \
				/ float(maxi(cauda_n, 1))
		amostras[i] *= ganho_ponta
	# Ar das pausas/respiracao inicial: ruido filtrado com
	# envelope de folego, bem abaixo da voz.
	for resp: Array in respiracoes:
		var resp_inicio: int = int(float(resp[0]) * float(TAXA))
		var resp_n: int = int(float(resp[1]) * float(TAXA))
		var resp_suave: float = 0.0
		var resp_suave2: float = 0.0
		for j: int in resp_n:
			var i: int = resp_inicio + j
			if i < 0 or i >= amostras.size():
				continue
			estado_ruido = (estado_ruido * 1103515245 + 12345) \
				& 0x7fffffff
			var branco: float = float(estado_ruido) \
				/ 1073741824.0 - 1.0
			# Dois polos: respiro e ar grave de peito/garganta,
			# nao chiado agudo de um polo so.
			resp_suave = lerpf(resp_suave, branco, 0.16)
			resp_suave2 = lerpf(resp_suave2, resp_suave, 0.22)
			var u_resp: float = float(j) / float(maxi(resp_n, 1))
			amostras[i] += resp_suave2 * float(resp[2]) * 1.7 \
				* sin(PI * u_resp)
	if suspiro:
		var sus_inicio: int = maxi(int(tempo * float(TAXA)) - 400, 0)
		var sus_suave: float = 0.0
		var sus_suave2: float = 0.0
		for i: int in range(sus_inicio, amostras.size()):
			estado_ruido = (estado_ruido * 1103515245 + 12345) \
				& 0x7fffffff
			var branco2: float = float(estado_ruido) \
				/ 1073741824.0 - 1.0
			sus_suave = lerpf(sus_suave, branco2, 0.14)
			sus_suave2 = lerpf(sus_suave2, sus_suave, 0.22)
			var u_sus: float = float(i - sus_inicio) \
				/ float(maxi(amostras.size() - sus_inicio, 1))
			amostras[i] += sus_suave2 * 0.075 * respiracao \
				* sin(PI * clampf(u_sus, 0.0, 1.0))
	_normalizar_voz_ativa(amostras, 0.165 * float(emo["ganho"])
		* grito * float(est.get("ganho", 1.0))
		* (0.9 + 0.2 * intensidade), 0.88)
	_aplicar_canal_voz(amostras, canal, distancia_m)
	return amostras


## Normaliza pelo RMS ATIVO (janelas de 20 ms acima de 20% da
## janela mais forte): fala com pausa longa nao nasce mais alta
## que fala corrida so porque o silencio diluiu o RMS total.
static func _normalizar_voz_ativa(amostras: PackedFloat32Array,
		rms_alvo: float, pico_max: float) -> void:
	var passo: int = maxi(int(0.02 * float(TAXA)), 1)
	var maior: float = 0.0
	var pico: float = 0.0
	var janelas := PackedFloat32Array()
	var i: int = 0
	while i + passo <= amostras.size():
		var soma_j: float = 0.0
		for j: int in range(i, i + passo):
			soma_j += amostras[j] * amostras[j]
			pico = maxf(pico, absf(amostras[j]))
		var r: float = sqrt(soma_j / float(passo))
		janelas.append(r)
		maior = maxf(maior, r)
		i += passo
	if maior <= 0.0 or pico <= 0.0:
		return
	var soma: float = 0.0
	var n: int = 0
	for r: float in janelas:
		if r > maior * 0.2:
			soma += r * r
			n += 1
	if n == 0:
		return
	var rms: float = sqrt(soma / float(n))
	var escala: float = minf(rms_alvo / rms, pico_max / pico)
	for k: int in amostras.size():
		amostras[k] *= escala


## Wavetable de 2 ciclos da vogal (formantes F1-F3 + peito +
## nasal + presenca F4/F5; vogal nasal reforca o formante nasal
## e abre anti-formante ~500 Hz). Cacheada por vogal+nasal dentro
## da fala: por amostra vira lookup com interpolacao.
static func _tabela_vogal_voz(vogal: int, nasal: bool,
		cache: Dictionary, harmonicos: int, f0_base: float,
		rolamento: float, escala_f: float, brilho: float,
		banda: float, peito: float, nasal_amt: float,
		presenca: float, rouquidao: float) -> PackedFloat32Array:
	var chave: int = vogal + (1000 if nasal else 0)
	if cache.has(chave):
		return cache[chave]
	var formantes: Array = _FORMANTES[vogal]
	var amps := PackedFloat32Array()
	amps.resize(harmonicos)
	var soma_amps: float = 0.0
	for k: int in harmonicos:
		var freq_h: float = f0_base * float(k + 1)
		if freq_h > 6500.0:
			amps[k] = 0.0
			continue
			# Base plana baixa: com 0,22 o monte entre formantes
		# enchia e "a"/"i" diferiam so no papel.
		var molde: float = 0.10
		for f: int in 3:
			var centro: float = float(formantes[f]) * escala_f
			# 24h: banda mais estreita (90+0,12F; antes 130+0,22F
			# borrava F2/F3 num monte so e "a"/"i" soavam iguais).
			var largura: float = (90.0 + centro * 0.12) \
				* brilho * banda
			var dist: float = (freq_h - centro) / largura
			molde += [1.0, 0.85, 0.55][f] * exp(-dist * dist)
		var dist_peito: float = (freq_h - 180.0) / 170.0
		molde += peito * exp(-dist_peito * dist_peito)
		var nasal_total: float = nasal_amt * (2.6 if nasal else 1.0)
		var dist_nasal: float = (freq_h - 250.0 * escala_f) / 110.0
		molde += nasal_total * exp(-dist_nasal * dist_nasal)
		if nasal:
			# Anti-formante: o nariz rouba energia ~500 Hz.
			var dist_anti: float = (freq_h - 500.0 * escala_f) / 160.0
			molde *= 1.0 - 0.45 * exp(-dist_anti * dist_anti)
		var dist_f4: float = (freq_h - 3400.0 * escala_f) / 520.0
		var dist_f5: float = (freq_h - 4200.0 * escala_f) / 620.0
		# 24h: rolamento por FREQUENCIA (referencia 136 Hz), nao
		# por indice do harmonico. Por indice, voz grave (Amaric
		# 90 Hz) perdia F2/F3: 2700 Hz era o harmonico 30 e
		# 0,72^30 ~ 5e-5, enquanto Marquise chegava la no 13.
		# Tilt espectral real e por oitava/Hz, igual pra todos.
		# Presenca F4/F5 entra DEPOIS do tilt: dentro do molde
		# ela era multiplicada por ~1e-6 e nao existia no som.
		amps[k] = pow(rolamento,
			maxf(freq_h / 136.0 - 1.0, 0.0)) * molde \
			+ presenca * 0.18 * (exp(-dist_f4 * dist_f4)
				+ 0.6 * exp(-dist_f5 * dist_f5))
		soma_amps += amps[k]
	if soma_amps > 0.0:
		for k: int in harmonicos:
			amps[k] /= soma_amps
	var tabela := PackedFloat32Array()
	tabela.resize(512)
	for n: int in 512:
		var theta: float = TAU * 2.0 * float(n) / 512.0
		var seno_t: float = sin(theta)
		var dois_cos_t: float = 2.0 * cos(theta)
		var anterior_t: float = 0.0
		var atual_t: float = seno_t
		var soma_t: float = 0.0
		for k: int in harmonicos:
			if k == 0:
				atual_t = seno_t
			elif k == 1:
				atual_t = dois_cos_t * seno_t
				anterior_t = seno_t
			else:
				var proximo_t: float = dois_cos_t * atual_t \
					- anterior_t
				anterior_t = atual_t
				atual_t = proximo_t
			soma_t += amps[k] * atual_t
		if rouquidao > 0.04:
			soma_t += rouquidao * 0.35 * sin(theta * 0.5)
		tabela[n] = soma_t
	cache[chave] = tabela
	return tabela


## Canal/distancia pos-normalizacao (sem renormar RMS: radio/TV/
## longe tem nivel proprio). radio = bandpass ~400-2600 Hz +
## chiado + saturacao leve; tv = presenca (agudo realcado) +
## compressao suave; parede = passa-baixa forte (voz do outro
## comodo, sem chiado); telefone = bandpass estreito + compressao
## dura, limpo; eco_rua = longe com eco da rua (parede do outro
## lado devolve a voz); distancia = ganho 1/(1+0,16m) +
## passa-baixa que fecha com os metros. Pico sempre <= 0,88.
static func _aplicar_canal_voz(amostras: PackedFloat32Array,
		canal: String, distancia_m: float) -> void:
	if canal == "" and distancia_m <= 0.0:
		return
	var ganho: float = 1.0 / (1.0 + 0.16 * maxf(distancia_m, 0.0))
	var alfa_lp: float = 1.0
	if distancia_m > 0.0:
		# Ar nao abafa tanto a 10 m: quem cai e o ganho e a
		# razao direto/reverb; o agudo cede devagar (24h).
		alfa_lp = clampf(exp(-distancia_m / 26.0), 0.42, 1.0)
	if canal == "radio":
		alfa_lp = minf(alfa_lp, 0.42)
		ganho *= 0.92
	elif canal == "tv":
		ganho *= 0.9
	elif canal == "parede":
		alfa_lp = minf(alfa_lp, 0.10)
		ganho *= 0.78
	elif canal == "telefone":
		# Faixa telefonica real ~300-3400 Hz (antes o passa-baixa
		# fechava em ~1,7k e a voz sumia no aparelho).
		alfa_lp = minf(alfa_lp, 0.64)
		ganho *= 0.95
	elif canal == "eco_rua":
		alfa_lp = minf(alfa_lp, 0.35)
		ganho *= 0.72
	var lp: float = 0.0
	var lp2: float = 0.0
	var hp_estado: float = 0.0
	var estado: int = 987654321
	var pico: float = 0.0
	for i: int in amostras.size():
		var x: float = amostras[i]
		if canal == "tv":
			lp = lerpf(lp, x, 0.25)
			x = x + 0.38 * (x - lp)  # presenca broadcast
			x = x / (1.0 + 0.35 * absf(x)) * 1.18  # compressao
		if canal == "radio":
			hp_estado = lerpf(hp_estado, x, 0.055)
			x = x - hp_estado  # corta grave: alto-falante pequeno
			x = x / (1.0 + 0.5 * absf(x)) * 1.25  # saturacao leve
		if canal == "telefone":
			hp_estado = lerpf(hp_estado, x, 0.085)
			x = x - hp_estado  # corta grave do aparelho
			x = x / (1.0 + 0.55 * absf(x)) * 1.3  # compressao dura
		if alfa_lp < 1.0:
			lp2 = lerpf(lp2, x, alfa_lp)
			x = lp2
			if canal in ["radio", "telefone"]:
				# Dois polos: um so deixava o telefone mais
				# brilhante que a presenca (o corta-grave
				# infla a razao de agudo).
				lp = lerpf(lp, x, alfa_lp)
				x = lp
		if canal == "radio":
			estado = (estado * 1103515245 + 12345) & 0x7fffffff
			x += (float(estado) / 1073741824.0 - 1.0) * 0.006
		amostras[i] = x * ganho
		pico = maxf(pico, absf(amostras[i]))
	if canal == "eco_rua":
		# Eco de rua: copia atrasada e abafada (a fachada do
		# outro lado devolve a voz ~180 ms depois).
		var atraso: int = int(0.18 * float(TAXA))
		var eco_lp: float = 0.0
		for i: int in range(amostras.size() - 1, atraso, -1):
			eco_lp = lerpf(eco_lp, amostras[i - atraso], 0.3)
			amostras[i] += eco_lp * 0.22
			pico = maxf(pico, absf(amostras[i]))
	if pico > 0.88:
		var escala: float = 0.88 / pico
		for i: int in amostras.size():
			amostras[i] *= escala


## Controlador da voz de diálogo: 2 tocadores (crossfade curto ao
## interromper/trocar de fala — nunca clique, nunca duas vozes
## atropeladas), fade de entrada/saída, parada limpa e ducking
## opcional dos outros sistemas. Uma voz só, prioridade máxima:
## qualidade Baixa barateia a síntese das próximas falas e reduz os
## emissores localizados, mas NUNCA corta a fala tocando.
## Uso: var voz = Audio.criar_voz_dialogo(); add_child(voz)
##      voz.tocar_voz("marley", "Já vou!", 1.4)
##      voz.tocar_voz("", legenda_do_roteiro, duracao_legenda)
##      voz.parar_voz()          # fade limpo (pular cena etc.)
##      voz.definir_qualidade(nivel)
static func criar_voz_dialogo() -> Node:
	var controlador := VozDialogo.new()
	controlador.name = "VozDialogo"
	controlador._audio = load("res://scripts/audio_sintetico.gd")
	return controlador


class VozDialogo extends Node:
	signal fala_terminou(personagem: String)

	var _audio: GDScript
	## Volume base da voz (RMS do stream já é consistente entre
	## personagens; ganho_db do perfil entra por cima, ±0,5 dB).
	var volume_db: float = -6.0

	var _players: Array[AudioStreamPlayer] = []
	var _ganhos: Array[float] = [0.0, 0.0]
	var _alvos: Array[float] = [0.0, 0.0]
	var _velocidades: Array[float] = [30.0, 30.0]
	var _db_players: Array[float] = [-6.0, -6.0]
	var _atual: int = -1
	var _personagem: String = ""
	var _emocao: String = "neutro"
	var _nivel: int = 1
	var _tocando: bool = false
	var _ambiente_link: Node = null
	var _sons_link: Node = null
	var _gerenciar_ducking: bool = false
	var _duck_ativo: bool = false
	var _duck_hold_s: float = 0.0  # segura o duck apos a fala (anti-pumping)
	var _falas_tocadas: int = 0
	var _falas_recusadas: int = 0
	var escritas_qualidade_voz: int = 0  # QA perf onda 16

	func _exit_tree() -> void:
		if _audio != null:
			Callable(_audio, "aguardar_voz_async").call()

	func _init() -> void:
		# Tocadores nascem no _init (como SonsEspaciais): tocar
		# antes do add_child não quebra, só não soa fora da árvore.
		for i: int in 2:
			var player := AudioStreamPlayer.new()
			player.name = "Voz%d" % i
			player.volume_db = -60.0
			add_child(player)
			player.finished.connect(_ao_terminar.bind(i))
			_players.append(player)
		set_process(false)

	## Liga o ducking gerenciado pela voz: ao falar, ambiente
	## −7 dB e espacial −4 dB; ao terminar/parar, volta. Só ligue
	## se o gameplay NÃO já gerencia o ducking pela legenda (hoje
	## ele gerencia — nesse caso não ligue, pra não brigarem).
	func ligar_ducking(ambiente: Node = null, sons: Node = null,
			gerenciar: bool = true) -> void:
		_ambiente_link = ambiente
		_sons_link = sons
		_gerenciar_ducking = gerenciar

	## Qualidade 0/1/2: Baixa sintetiza as próximas falas com
	## menos harmônicos e reduz o teto de emissores localizados
	## (2/3/4). A fala em curso nunca é cortada nem trocada.
	func definir_qualidade(nivel: int) -> void:
		# Perf (onda 16): qualidade assentada nao reaplica
		# o teto de emissores (troca de opcao reaplicava).
		var novo_nivel: int = clampi(nivel, 0, 2)
		if novo_nivel == _nivel \
				and escritas_qualidade_voz > 0:
			return
		escritas_qualidade_voz += 1
		_nivel = novo_nivel
		if _audio != null:
			_audio.call("definir_qualidade_emissores", _nivel)

	## Vocaliza a fala. `personagem` vazio lê o falante da legenda
	## ("MARLEY: ..." -> marley; rubrica/WhatsApp/TV -> recusa).
	## `duracao` = tempo da legenda (0 estima). Fala nova interrompe
	## a anterior com crossfade de 70 ms — sem atropelo audível.
	## Retorna false se não há o que vocalizar.
	## canal "" decide pela legenda; distancia_m afasta a voz.
	## Gravacao real (audio/vozes/...) vence a sintese aqui tambem,
	## inclusive .ogg. Voz desligada na opcao = recusa limpa.
	func tocar_voz(personagem: String, texto: String,
			duracao: float = 0.0,
			emocao: String = "neutro", canal: String = "",
			distancia_m: float = 0.0) -> bool:
		if not bool(_audio.call("voz_ligada")):
			_falas_recusadas += 1
			return false
		var chave: String = String(_audio.call(
			"normalizar_personagem_voz", personagem))
		if chave == "":
			chave = String(_audio.call(
				"personagem_da_legenda", texto))
		if chave == "":
			_falas_recusadas += 1
			return false
		var stream: AudioStream = _audio.call("_gravacao_voz",
			chave, texto)
		if stream == null:
			stream = _audio.call("voz_fala", chave,
				texto, duracao, emocao, _nivel, canal, distancia_m)
		if stream == null:
			_falas_recusadas += 1
			return false
		var perfil: Dictionary = _audio.call("perfil_voz", chave)
		var proximo: int = 1 - _atual if _atual >= 0 else 0
		if _atual >= 0 and _alvos[_atual] > 0.0:
			_alvos[_atual] = 0.0
			_velocidades[_atual] = 1.0 / 0.07
		_atual = proximo
		_personagem = chave
		_emocao = emocao
		var player: AudioStreamPlayer = _players[proximo]
		player.stream = stream
		player.pitch_scale = 1.0
		_db_players[proximo] = volume_db \
			+ float(perfil.get("ganho_db", 0.0))
		_ganhos[proximo] = 0.0
		_alvos[proximo] = 1.0
		_velocidades[proximo] = 1.0 / 0.03
		player.volume_db = -60.0
		player.play()
		_tocando = true
		_duck_hold_s = 0.0
		_falas_tocadas += 1
		_definir_ducking(true)
		set_process(true)
		return true

	## Para a voz com fade (mínimo 30 ms: parar nunca estala).
	func parar_voz(fade_s: float = 0.12) -> void:
		if _atual < 0 or not _tocando:
			return
		_alvos[_atual] = 0.0
		_velocidades[_atual] = 1.0 / maxf(fade_s, 0.03)
		_tocando = false
		set_process(true)

	func estado() -> Dictionary:
		return {"tocando": _tocando, "personagem": _personagem,
			"emocao": _emocao, "nivel": _nivel,
			"ganho": _ganhos[_atual] if _atual >= 0 else 0.0,
			"ducking_gerenciado": _gerenciar_ducking,
			"duck_ativo": _duck_ativo,
			"duck_hold_s": _duck_hold_s,
			"falas_tocadas": _falas_tocadas,
			"falas_recusadas": _falas_recusadas}

	func _definir_ducking(ativo: bool) -> void:
		if not _gerenciar_ducking or ativo == _duck_ativo:
			return
		_duck_ativo = ativo
		if _ambiente_link != null and is_instance_valid(_ambiente_link) \
				and _ambiente_link.has_method("definir_dialogo"):
			_ambiente_link.call("definir_dialogo", ativo)
		if _sons_link != null and is_instance_valid(_sons_link) \
				and _sons_link.has_method("definir_ducking"):
			_sons_link.call("definir_ducking", ativo)

	func _ao_terminar(indice: int) -> void:
		if indice != _atual or not _tocando:
			return
		_tocando = false
		_alvos[indice] = 0.0
		_ganhos[indice] = 0.0
		# Hold anti-pumping: ambiente so volta 0,35 s depois da
		# fala — falas seguidas nao fazem o fundo "respirar".
		_duck_hold_s = 0.35
		set_process(true)
		fala_terminou.emit(_personagem)

	func _process(delta: float) -> void:
		if _duck_hold_s > 0.0 and not _tocando:
			_duck_hold_s -= delta
			if _duck_hold_s <= 0.0:
				_definir_ducking(false)
		# Só move dois ganhos: sem alocação, sem varrer nada.
		var ativo: bool = _duck_hold_s > 0.0
		for i: int in 2:
			if _ganhos[i] == _alvos[i]:
				continue
			ativo = true
			_ganhos[i] = move_toward(_ganhos[i], _alvos[i],
				_velocidades[i] * delta)
			var player: AudioStreamPlayer = _players[i]
			if _ganhos[i] <= 0.001 and _alvos[i] <= 0.0:
				if player.playing:
					player.stop()
				if i == _atual and not _tocando \
						and _duck_hold_s <= 0.0:
					_definir_ducking(false)
				continue
			# Equal-power: sqrt do ganho linear — crossfade de
			# interrupcao nao afunda -3 dB no meio da troca.
			player.volume_db = _db_players[i] \
				+ linear_to_db(maxf(sqrt(_ganhos[i]), 0.0001))
		if not ativo and not _tocando:
			set_process(false)


# --------------------------------- casa maior a noite (Frente A/200)
## Interacoes da casa exploravel a noite. API simples pra integracao
## ligar no gameplay (todas devolvem AudioStreamWAV cacheado; tocar
## num AudioStreamPlayer/3D e decisao de quem chama):
##   Audio.tocar_violao("acorde", "Am", variacao)   # ou "arpejo"
##   Audio.papagaio_reagir("aproximar")  # falar|susto|comida|assobio
##   Audio.passos_comodo("cozinha", variacao)
##   Audio.porta_garagem(true)
##   Audio.criar_emissor_localizado("quintal_noite", pos)
##   Audio.criar_emissor_localizado("tv_fundo", pos)
##   Audio.preaquecer_casa_noite()  # no carregamento da casa

## Acordes do violao tocavel (freq das cordas soltas/presadas, Hz).
const ACORDES_VIOLAO: Dictionary = {
	"Am": [110.0, 164.81, 220.0, 261.63, 329.63],
	"Em": [82.41, 123.47, 164.81, 196.0, 246.94, 329.63],
	"F": [87.31, 130.81, 174.61, 220.0, 261.63, 349.23],
	"C": [130.81, 164.81, 196.0, 261.63, 329.63],
	"G": [98.0, 123.47, 146.83, 196.0, 246.94, 392.0],
	"Dm": [146.83, 220.0, 293.66, 349.23],
	"E": [82.41, 123.47, 164.81, 207.65, 246.94, 329.63],
	"D": [146.83, 220.0, 293.66, 369.99],
	"A": [110.0, 164.81, 220.0, 277.18, 329.63],
}


## Uma corda de violao (Karplus-Strong): ruido curto recirculando
## com passa-baixa — ataque de unha/dedo e decay natural da corda.
static func _corda_violao(amostras: PackedFloat32Array,
		inicio_s: float, freq: float, ganho: float,
		rng: RandomNumberGenerator) -> void:
	# 24h: delay FRACIONARIO. Periodo inteiro desafinava a corda
	# aguda (329,63 Hz -> periodo 66 -> 334,1 Hz, +25 cents: o
	# violao soava desafinado sem ninguem saber por que). A
	# fracao interpola a leitura da linha de atraso.
	var periodo_f: float = float(TAXA) / freq
	# +1,5 amostra: a mistura do feedback adianta a fase;
	# medido por Goertzel, sem isso a corda aguda sai
	# ~+45 cents, com isso fica dentro de ~15 cents.
	var periodo: int = maxi(2, int(periodo_f + 1.5))
	# Fracao do periodo ideal (nao do periodo arredondado:
	# negativa viraria mistura instavel e PCM zerado/NaN).
	var fracao: float = periodo_f - floorf(periodo_f)
	var linha := PackedFloat32Array()
	linha.resize(periodo)
	var suave: float = 0.0
	# Excitacao: dedo no grave e mais macio que unha no agudo.
	var alfa_exc: float = lerpf(0.38, 0.62,
		clampf((freq - 80.0) / 320.0, 0.0, 1.0))
	for i: int in periodo:
		suave += (rng.randf() * 2.0 - 1.0 - suave) * alfa_exc
		linha[i] = suave
	var inicio: int = int(inicio_s * float(TAXA))
	var total: int = mini(amostras.size() - inicio,
		int(2.6 * float(TAXA)))
	var indice: int = 0
	# Decay mais lento no grave, mais rapido no agudo (corda real).
	var perda: float = lerpf(0.9985, 0.9962,
		clampf((freq - 80.0) / 320.0, 0.0, 1.0))
	var pico_ciclo: float = 1.0
	for j: int in total:
		var atual: float = linha[indice]
		var seguinte: int = indice + 1
		if seguinte >= periodo:
			seguinte = 0
		var proximo: float = linha[seguinte]
		# Feedback fracionario: mistura atual/proximo na
		# proporcao da fracao do periodo. Media fixa 0,5/0,5
		# travava o periodo em inteiro+0,5 (329,63 -> 331,6 Hz);
		# interpolar so a leitura nao muda a altura, so a fase.
		var leitura: float = atual
		linha[indice] = perda * (atual * (1.0 - fracao)
			+ proximo * fracao)
		amostras[inicio + j] += leitura * ganho
		pico_ciclo = maxf(pico_ciclo, absf(atual))
		indice = seguinte
		if indice == 0:
			# Corda morreu: para de renderizar silencio (a
			# aguda gastava 2,6 s de loop pra 0,8 s de som).
			if pico_ciclo * ganho < 0.0004 and j > periodo * 4:
				break
			pico_ciclo = 0.0


static func _violao_impl(acorde: String, arpejo: bool,
		variacao: int) -> AudioStreamWAV:
	var cordas: Array = ACORDES_VIOLAO[acorde]
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("violao" + acorde, variacao
		+ (10 if arpejo else 0))
	var amostras := _novo(3.2 if arpejo else 2.8)
	if arpejo:
		# Dedilhado: baixo, depois cordas subindo e voltando.
		var ordem: Array[int] = [0]
		for i: int in range(1, cordas.size()):
			ordem.append(i)
		for i: int in range(cordas.size() - 2, 0, -1):
			ordem.append(i)
		var quando: float = 0.0
		for passo: int in ordem.size():
			_corda_violao(amostras, quando,
				float(cordas[ordem[passo]]),
				0.20 if passo == 0 else 0.15, rng)
			quando += rng.randf_range(0.16, 0.21)
	else:
		# Rasgueado: cordas em sequencia rapida (28 ms), mao descendo.
		for i: int in cordas.size():
			_corda_violao(amostras, float(i) * 0.028
				+ rng.randf_range(0.0, 0.006), float(cordas[i]),
				0.17, rng)
	# Caixa do violao: ressonancia grave curta sob as cordas.
	_corpo_grave(amostras, 0.01, 104.0, 0.10, 5.0)
	_eco_sala(amostras, 0.05, 0.12)
	return _finalizar(amostras)


## Acorde rasgueado do violao da casa. acorde: Am/Em/F/C/G/Dm/E/D/A.
static func violao_acorde(acorde: String = "Am",
		variacao: int = 0) -> AudioStreamWAV:
	var acorde_n: String = acorde if acorde in ACORDES_VIOLAO else "Am"
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("violao_acorde_%s_%d_24he" % [acorde_n, var_n],
		func() -> AudioStreamWAV:
			return _violao_impl(acorde_n, false, var_n))


## Arpejo dedilhado do mesmo acorde (interagir de novo / segurar).
static func violao_arpejo(acorde: String = "Am",
		variacao: int = 0) -> AudioStreamWAV:
	var acorde_n: String = acorde if acorde in ACORDES_VIOLAO else "Am"
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("violao_arpejo_%s_%d_24he" % [acorde_n, var_n],
		func() -> AudioStreamWAV:
			return _violao_impl(acorde_n, true, var_n))


## API unica do violao tocavel: modo "acorde" ou "arpejo".
static func tocar_violao(modo: String = "acorde",
		acorde: String = "Am", variacao: int = 0) -> AudioStreamWAV:
	if modo == "arpejo":
		return violao_arpejo(acorde, variacao)
	return violao_acorde(acorde, variacao)


## Assobio/chamado do papagaio: glissando senoidal com harmonico
## e tremolo de garganta — nao e fala, e o bicho chamando atencao.
static func _chirp_papagaio(amostras: PackedFloat32Array,
		inicio_s: float, f_ini: float, f_fim: float, dur_s: float,
		ganho: float) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var total: int = int(dur_s * float(TAXA))
	var fase: float = 0.0
	for j: int in total:
		var i: int = inicio + j
		if i < 0 or i >= amostras.size():
			continue
		var u: float = float(j) / float(maxi(total, 1))
		var freq: float = lerpf(f_ini, f_fim, u * u)
		fase += TAU * freq / float(TAXA)
		var env: float = sin(PI * u) * (0.82
			+ 0.18 * sin(TAU * 31.0 * float(j) / float(TAXA)))
		amostras[i] += ganho * env * (sin(fase)
			+ 0.35 * sin(fase * 2.0) + 0.12 * sin(fase * 3.01))


static func _papagaio_impl(evento: String,
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("papagaio" + evento, variacao)
	var amostras := _novo(1.4)
	match evento:
		"assobio":
			# Fiu-fiu: sobe, segura, desce (chamando alguem).
			_chirp_papagaio(amostras, 0.0, 1750.0, 2650.0, 0.34, 0.16)
			_chirp_papagaio(amostras, 0.42, 2500.0, 1900.0, 0.30, 0.14)
		"susto":
			# Grito curto e aspero + batida de asa (ruido).
			_chirp_papagaio(amostras, 0.0, 3100.0, 1500.0, 0.22, 0.22)
			_chirp_papagaio(amostras, 0.26, 2900.0, 1700.0, 0.18, 0.18)
			_ruido_filtrado(amostras, 0.02, 0.35, 0.10, 0.6,
				9100 + variacao, 0.02)
		"comida":
			# Contente: cliques de bico + assobio baixinho.
			for k: int in 4:
				_ping(amostras, float(k) * 0.13
					+ rng.randf_range(0.0, 0.03),
					rng.randf_range(2100.0, 2600.0), 0.05, 90.0)
			_chirp_papagaio(amostras, 0.58, 1500.0, 2100.0, 0.26, 0.09)
		"falar":
			# Imitando gente: duas "silabas" roucas sem palavra.
			_chirp_papagaio(amostras, 0.0, 880.0, 1240.0, 0.20, 0.15)
			_chirp_papagaio(amostras, 0.26, 1180.0, 820.0, 0.26, 0.16)
			_ruido_filtrado(amostras, 0.0, 0.5, 0.035, 0.35,
				9200 + variacao, 0.03)
		_:  # aproximar: grasnido de curiosidade + assobio curto
			_chirp_papagaio(amostras, 0.0, 1350.0, 980.0, 0.18, 0.14)
			_chirp_papagaio(amostras, 0.30, 1900.0, 2400.0, 0.22, 0.12)
	return _finalizar(amostras)


## Papagaio reage: evento aproximar|falar|susto|comida|assobio.
static func papagaio_reagir(evento: String = "aproximar",
		variacao: int = 0) -> AudioStreamWAV:
	var evento_n: String = evento if evento in ["aproximar", "falar",
		"susto", "comida", "assobio"] else "aproximar"
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("papagaio_%s_%d" % [evento_n, var_n],
		func() -> AudioStreamWAV:
			return _papagaio_impl(evento_n, var_n))


## Assobio do papagaio (atalho de papagaio_reagir("assobio")).
static func papagaio_assobio(variacao: int = 0) -> AudioStreamWAV:
	return papagaio_reagir("assobio", variacao)


## Passo por comodo a noite: superficie + eco do comodo + ganho
## noturno (casa quieta: passo mais presente, sem exagero).
## sala|cozinha|quarto|banheiro|corredor|garagem|quintal|varanda.
const _COMODOS_PASSO: Dictionary = {
	"sala": ["piso", 0.05, 0.30, 0.0],
	"cozinha": ["ceramica", 0.04, 0.36, 1.0],
	"quarto": ["tapete", 0.0, 0.0, -2.0],
	"banheiro": ["ceramica", 0.032, 0.48, 0.5],
	"corredor": ["piso", 0.06, 0.24, -0.5],
	"garagem": ["concreto", 0.07, 0.34, 0.5],
	"quintal": ["vegetacao", 0.0, 0.0, -1.0],
	"varanda": ["madeira", 0.045, 0.18, 0.0],
}


static func passos_comodo(comodo: String,
		variacao: int = 0) -> AudioStreamWAV:
	var comodo_n: String = comodo.to_lower() \
		if comodo.to_lower() in _COMODOS_PASSO else "sala"
	var var_n: int = clampi(variacao, 0, 2)
	var chave: String = "passo_comodo_%s_%d" % [comodo_n, var_n]
	return _com_trim(chave, _cacheado(chave,
		func() -> AudioStreamWAV:
			return _passos_comodo_impl(comodo_n, var_n)),
		float(_COMODOS_PASSO[comodo_n][3]))


static func _passos_comodo_impl(comodo: String,
		variacao: int) -> AudioStreamWAV:
	var dados: Array = _COMODOS_PASSO[comodo]
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("comodo" + comodo, variacao)
	var amostras := _novo(0.42)
	match String(dados[0]):
		"ceramica":
			_somar_impacto(amostras, 0.0, 0.20, 142.0, 50.0, 0.62, rng)
			_ping(amostras, 0.0, rng.randf_range(1900.0, 2400.0),
				0.022, 70.0)
		"tapete":
			_somar_impacto(amostras, 0.0, 0.24, 72.0, 30.0, 0.10, rng)
			_somar_arrasto(amostras, 0.01, 0.07, 0.03, 0.06, rng)
		"madeira":
			_somar_impacto(amostras, 0.0, 0.24, 165.0, 30.0, 0.22, rng)
			# Tabua rangendo de vez em quando (variacao 2).
			if variacao == 2:
				var fase: float = 0.0
				for i: int in amostras.size():
					var t: float = float(i) / float(TAXA)
					if t > 0.05 and t < 0.3:
						fase += TAU * (240.0
							+ 70.0 * sin(TAU * 2.6 * t)) / float(TAXA)
						amostras[i] += 0.02 * sin(fase) \
							* sin(PI * (t - 0.05) / 0.25)
		"concreto":
			_somar_impacto(amostras, 0.0, 0.30, 105.0, 38.0, 0.42, rng)
			_somar_graos(amostras, 0.0, 0.07, 0.04, 5, rng)
		"vegetacao":
			_somar_impacto(amostras, 0.0, 0.13, 60.0, 18.0, 0.1, rng)
			_somar_arrasto(amostras, 0.0, 0.2, 0.10, 0.08, rng)
		_:  # piso
			_somar_impacto(amostras, 0.0, 0.20, 118.0, 40.0, 0.42, rng)
			_somar_impacto(amostras, 0.055, 0.10, 150.0, 52.0, 0.38, rng)
	if float(dados[2]) > 0.0:
		_eco_sala(amostras, float(dados[1]), float(dados[2]))
	return _finalizar(amostras)


## Portao/porta da garagem: chapa metalica subindo/descendo com
## roldana, rangido grave e batida final no batente.
static func porta_garagem(abrir: bool = true) -> AudioStreamWAV:
	var chave: String = "porta_garagem_abrir" if abrir \
		else "porta_garagem_fechar"
	return _cacheado(chave, func() -> AudioStreamWAV:
		return _porta_garagem_impl(abrir))


static func _porta_garagem_impl(abrir: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11400 if abrir else 11500
	var amostras := _novo(2.2)
	# Chapa vibrando enquanto desliza (ruido metalico modulado).
	var suave: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t > 0.15 and t < 1.75:
			var u: float = (t - 0.15) / 1.6
			suave = lerpf(suave, rng.randf() * 2.0 - 1.0, 0.3)
			var tremida: float = 0.6 + 0.4 * sin(TAU * 7.3 * t
				+ 1.8 * sin(TAU * 1.9 * t))
			amostras[i] += suave * 0.055 * tremida * sin(PI * u)
	# Roldanas: pings graves periodicos no trilho.
	for k: int in 6:
		_ping(amostras, 0.3 + float(k) * 0.24,
			rng.randf_range(420.0, 560.0), 0.035, 42.0)
	# Rangido da mola/estrutura.
	var fase: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		if t > 0.2 and t < 1.6:
			fase += TAU * (150.0 + 45.0 * sin(TAU * 1.4 * t)) \
				/ float(TAXA)
			amostras[i] += 0.022 * sin(fase) \
				* sin(PI * (t - 0.2) / 1.4)
	# Batida final: abrir encosta no teto, fechar bate no chao.
	_corpo_grave(amostras, 1.82, 82.0 if abrir else 64.0,
		0.30 if abrir else 0.42, 11.0)
	_ping(amostras, 1.84, 980.0, 0.05, 55.0)
	_eco_sala(amostras, 0.07, 0.3)
	return _finalizar(amostras)


## Ambiente noturno do quintal (loop): grilos em duas camadas,
## folhas ao vento e coruja distante de vez em quando.
static func ambiente_noite_quintal() -> AudioStreamWAV:
	return _cacheado("quintal_noite_loop_24h",
		_ambiente_noite_quintal_impl)


static func _ambiente_noite_quintal_impl() -> AudioStreamWAV:
	var dur: float = 12.0
	var fade: float = 1.2
	var amostras := _novo(dur + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12600
	# Grilos: pulsos agudos em coro (dois ritmos desencontrados).
	for camada: Array in [[4600.0, 13.0, 0.030, 0.0],
			[3900.0, 9.5, 0.022, 2.1]]:
		var fase: float = 0.0
		for i: int in amostras.size():
			var t: float = float(i) / float(TAXA)
			fase += TAU * float(camada[0]) / float(TAXA)
			var pulso: float = pow(maxf(sin(TAU * float(camada[1]) * t
				+ float(camada[3])), 0.0), 3.0)
			var onda: float = 0.55 + 0.45 * sin(TAU * 0.11 * t
				+ float(camada[3]) * 2.0)
			amostras[i] += float(camada[2]) * pulso * onda * sin(fase)
	# Folhas: ruido grave com inchaco lento do vento.
	var grave: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		grave = lerpf(grave, rng.randf() * 2.0 - 1.0, 0.02)
		amostras[i] += grave * 0.05 * (0.6
			+ 0.4 * sin(TAU * 0.07 * t + 0.8))
	# Coruja distante: duas notas graves e macias, uma vez no loop.
	for nota: Array in [[3.4, 392.0], [4.05, 349.0]]:
		var inicio: int = int(float(nota[0]) * float(TAXA))
		var total: int = int(0.42 * float(TAXA))
		var fase_c: float = 0.0
		for j: int in total:
			var u: float = float(j) / float(total)
			fase_c += TAU * float(nota[1]) * (1.0 - 0.06 * u) \
				/ float(TAXA)
			amostras[inicio + j] += 0.035 * sin(PI * u) * sin(fase_c)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade, true)
	_normalizar_rms(fechado, 0.04, 0.45)
	return _wav(fechado, true)


## TV ao fundo de outro comodo a noite (loop): jornal abafado pela
## parede, bem abaixo da TV da sala, vinheta ocasional surda.
static func tv_fundo_noite() -> AudioStreamWAV:
	return _cacheado("tv_fundo_noite_loop_24h", _tv_fundo_noite_impl)


static func _tv_fundo_noite_impl() -> AudioStreamWAV:
	var dur: float = 10.0
	var fade: float = 0.8
	var amostras := _novo(dur + fade)
	_somar_voz_tv(amostras, 0.10, 0.045, 2.7)
	# Vinheta surda no meio do loop (so o contorno melodico).
	for nota: Array in [[5.2, 523.0], [5.55, 659.0], [5.9, 784.0]]:
		_ping(amostras, float(nota[0]), float(nota[1]), 0.012, 14.0)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade, true)
	_normalizar_rms(fechado, 0.028, 0.4)
	return _wav(fechado, true)


## Pre-aquece os sons da casa a noite (carregamento da casa maior):
## violao, papagaio, passos dos comodos, garagem e loops.
static func preaquecer_casa_noite() -> int:
	var prontos: int = 0
	for acorde: String in ["Am", "F", "C", "G"]:
		if tocar_violao("acorde", acorde, 0) != null:
			prontos += 1
		if tocar_violao("arpejo", acorde, 0) != null:
			prontos += 1
	for evento: String in ["aproximar", "falar", "susto", "comida",
			"assobio"]:
		if papagaio_reagir(evento, 0) != null:
			prontos += 1
	for comodo: String in _COMODOS_PASSO:
		if passos_comodo(comodo, 0) != null:
			prontos += 1
	if porta_garagem(true) != null:
		prontos += 1
	if porta_garagem(false) != null:
		prontos += 1
	if ambiente_noite_quintal() != null:
		prontos += 1
	if tv_fundo_noite() != null:
		prontos += 1
	for material: String in ["papel", "madeira", "vidro"]:
		for acao: String in ["pegar", "girar", "devolver"]:
			if inspecao_som(acao, material, 0) != null:
				prontos += 1
	# Onda 19: palma do papagaio e conchas do móbile
	# da varanda (casa 18) nascem aquecidas.
	if palma_som(0) != null:
		prontos += 1
	if conchas_mobile(0) != null:
		prontos += 1
	# Onda 20: pendulo da sala e chaves do hall (casa 19).
	if pendulo_relogio(0) != null:
		prontos += 1
	if chaves_porta(0) != null:
		prontos += 1
	# Onda 21: vinil da sala e catavento da sacada
	# (casa 20) nascem aquecidos.
	if vinil_estalido(0) != null:
		prontos += 1
	if catavento_giro(0) != null:
		prontos += 1
	# Onda 22: bandeirinhas da sacada e torneira da
	# garagem (casa 21) nascem aquecidas.
	if bandeirinhas_vento(0) != null:
		prontos += 1
	if torneira_pingo(0) != null:
		prontos += 1
	# Onda 23: samambaia da varanda e caixa de correio do
	# quintal (casa 22) nascem aquecidas.
	if samambaia_folhas(0) != null:
		prontos += 1
	if correio_tampa(0) != null:
		prontos += 1
	# Onda 24: pendulo da parede sul e chaveiro do hall
	# (casa 23) nascem aquecidos.
	if pendulo_parede_sul(0) != null:
		prontos += 1
	if chaveiro_hall(0) != null:
		prontos += 1
	# Onda 25: mobile de conchas da sala e panelas
	# suspensas da cozinha (casa 24) nascem aquecidos.
	if mobile_conchas_sala(0) != null:
		prontos += 1
	if panelas_suspensas(0) != null:
		prontos += 1
	# Onda 26: xicaras penduradas, catavento central,
	# planta pendente e latas da garagem (casa 25).
	if xicaras_penduradas(0) != null:
		prontos += 1
	if catavento_central(0) != null:
		prontos += 1
	if planta_pendente(0) != null:
		prontos += 1
	if latas_prateleira_garagem(0) != null:
		prontos += 1
	# Onda 27: sino de vento, pendente da sala,
	# ferramentas do muro e frascos do banheiro (casa 26).
	if sino_vento_sacada(0) != null:
		prontos += 1
	if pendente_mesinha_sala(0) != null:
		prontos += 1
	if ferramentas_muro_quintal(0) != null:
		prontos += 1
	if frascos_prateleira_toalha(0) != null:
		prontos += 1
	# Onda 28: comedouro, casinha do cachorro, nicho de
	# vela e mobile de origami (casa 27).
	if comedouro_passaros(0) != null:
		prontos += 1
	if casinha_cachorro_varanda(0) != null:
		prontos += 1
	if nicho_vela_corredor(0) != null:
		prontos += 1
	if mobile_origami_quarto(0) != null:
		prontos += 1
	# Onda 29: piscina, aquario, globo e porta-chaves
	# (casa 28).
	if piscina_inflavel_quintal(0) != null:
		prontos += 1
	if aquario_cozinha(0) != null:
		prontos += 1
	if globo_estar_superior(0) != null:
		prontos += 1
	if porta_chaves_hall(0) != null:
		prontos += 1
	# Onda 31: pipa, pebolim, prancha e compressor
	# (casa 30).
	if pipa_quintal(0) != null:
		prontos += 1
	if pebolim_estar_superior(0) != null:
		prontos += 1
	if prancha_surf_quarto(0) != null:
		prontos += 1
	if compressor_garagem(0) != null:
		prontos += 1
	# Onda 32: rede da sacada, caixa de som do estar
	# superior e guarda-chuvas do hall (casa 31).
	if rede_sacada(0) != null:
		prontos += 1
	if caixa_som_estar_superior(0) != null:
		prontos += 1
	if guarda_chuvas_hall(0) != null:
		prontos += 1
	# Onda 33: mobile de avioezinhos, bicicleta da
	# garagem e planta pendente da sacada (casa 32).
	if mobile_avioes_quarto(0) != null:
		prontos += 1
	if bicicleta_garagem(0) != null:
		prontos += 1
	if planta_pendente_sacada(0) != null:
		prontos += 1
	# Onda 34: cadeira de balanco da sacada e varal de
	# fotos do quarto do Marley (casa 33).
	if balanco_sacada(0) != null:
		prontos += 1
	if varal_fotos_quarto(0) != null:
		prontos += 1
	# Onda 35: ventilador de pe do estar superior e
	# cafeteira da cozinha (casa 34).
	if ventilador_pe_estar(0) != null:
		prontos += 1
	if cafeteira_cozinha(0) != null:
		prontos += 1
	# Onda 30: telescopio, telefone fixo, cesta e
	# patins (casa 29).
	if telescopio_sacada(0) != null:
		prontos += 1
	if telefone_fixo_cozinha(0) != null:
		prontos += 1
	if cesta_basquete_quintal(0) != null:
		prontos += 1
	if patins_hall(0) != null:
		prontos += 1
	return prontos



## Rede de descanso da sacada oeste (casa 31, onda 32):
## corda range devagar no balanco, tecido ao fundo.
static func rede_sacada(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("rede_sacada_%d" % var_n,
		func() -> AudioStreamWAV:
			return _rede_sacada_impl(var_n))


static func _rede_sacada_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("rede_sacada", variacao)
	var amostras := _novo(1.2)
	for k: int in 3:
		_somar_arrasto(amostras,
			0.06 + float(k) * rng.randf_range(0.32, 0.42),
			0.28, 0.016, 0.5, rng)
		_ping(amostras, 0.12 + float(k)
			* rng.randf_range(0.32, 0.42),
			rng.randf_range(240.0, 340.0), 0.008, 45.0)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Caixa de som portatil do estar superior (casa 31,
## onda 32): chiado curto de standby, sem musica —
## nao vira evento de roteiro.
static func caixa_som_estar_superior(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("caixa_som_%d" % var_n,
		func() -> AudioStreamWAV:
			return _caixa_som_estar_superior_impl(var_n))


static func _caixa_som_estar_superior_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("caixa_som", variacao)
	var amostras := _novo(0.7)
	_somar_arrasto(amostras, 0.04, 0.45, 0.01, 0.85, rng)
	_ping(amostras, 0.08, rng.randf_range(90.0, 120.0),
		0.012, 35.0)
	_eco_sala(amostras, 0.02, 0.04)
	return _finalizar(amostras)


## Suporte de guarda-chuvas do hall (casa 31, onda 32):
## gota residual pinga no suporte, guarda-chuva encosta.
static func guarda_chuvas_hall(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("guarda_chuvas_%d" % var_n,
		func() -> AudioStreamWAV:
			return _guarda_chuvas_hall_impl(var_n))


static func _guarda_chuvas_hall_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("guarda_chuvas", variacao)
	var amostras := _novo(0.9)
	for k: int in 3:
		_ping(amostras, 0.06 + float(k)
			* rng.randf_range(0.22, 0.32),
			rng.randf_range(1500.0, 2100.0),
			rng.randf_range(0.008, 0.014), 70.0)
	_somar_arrasto(amostras, 0.3, 0.18, 0.008, 0.6, rng)
	_eco_sala(amostras, 0.025, 0.05)
	return _finalizar(amostras)


## Mobile de avioezinhos do quarto do Marley (casa 32,
## onda 33): gira devagar, fio e madeira tilintam leve.
static func mobile_avioes_quarto(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("mobile_avioes_%d" % var_n,
		func() -> AudioStreamWAV:
			return _mobile_avioes_quarto_impl(var_n))


static func _mobile_avioes_quarto_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("mobile_avioes", variacao)
	var amostras := _novo(1.0)
	for k: int in 3:
		_ping(amostras, 0.08 + float(k)
			* rng.randf_range(0.24, 0.34),
			rng.randf_range(1800.0, 2600.0),
			rng.randf_range(0.006, 0.010), 60.0)
	_somar_arrasto(amostras, 0.1, 0.5, 0.006, 0.7, rng)
	_eco_sala(amostras, 0.025, 0.04)
	return _finalizar(amostras)


## Bicicleta pendurada na garagem (casa 32, onda 33):
## corrente e aro tilintam raro no gancho, sem pedalar.
static func bicicleta_garagem(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("bicicleta_garagem_%d" % var_n,
		func() -> AudioStreamWAV:
			return _bicicleta_garagem_impl(var_n))


static func _bicicleta_garagem_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("bicicleta_garagem", variacao)
	var amostras := _novo(0.8)
	for k: int in 4:
		_ping(amostras, 0.05 + float(k)
			* rng.randf_range(0.10, 0.16),
			rng.randf_range(2400.0, 3400.0),
			rng.randf_range(0.005, 0.009), 55.0)
	_somar_arrasto(amostras, 0.2, 0.25, 0.008, 0.6, rng)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Planta pendente na grade da sacada (casa 32, onda
## 33): folhas caindo mexem no vento da noite.
static func planta_pendente_sacada(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("planta_sacada_%d" % var_n,
		func() -> AudioStreamWAV:
			return _planta_pendente_sacada_impl(var_n))


static func _planta_pendente_sacada_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("planta_sacada", variacao)
	var amostras := _novo(1.1)
	_somar_arrasto(amostras, 0.05, 0.7, 0.010, 0.75, rng)
	_somar_arrasto(amostras, 0.45, 0.4, 0.008, 0.85, rng)
	_eco_sala(amostras, 0.02, 0.03)
	return _finalizar(amostras)


## Cadeira de balanco da sacada (casa 33, onda 34):
## patins de madeira rangem baixo no vai-e-vem, sem
## ninguem sentado — vento empurrando devagar.
static func balanco_sacada(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("balanco_sacada_%d" % var_n,
		func() -> AudioStreamWAV:
			return _balanco_sacada_impl(var_n))


static func _balanco_sacada_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("balanco_sacada", variacao)
	var amostras := _novo(1.4)
	for k: int in 2:
		_ping(amostras, 0.10 + float(k)
			* rng.randf_range(0.55, 0.70),
			rng.randf_range(180.0, 260.0),
			rng.randf_range(0.010, 0.016), 14.0)
	_somar_arrasto(amostras, 0.08, 0.9, 0.006, 0.92, rng)
	_eco_sala(amostras, 0.02, 0.03)
	return _finalizar(amostras)


## Varal de fotos do quarto do Marley (casa 33, onda
## 34): papel das fotos e pregadores mexem no vento
## que entra pela janela.
static func varal_fotos_quarto(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("varal_fotos_%d" % var_n,
		func() -> AudioStreamWAV:
			return _varal_fotos_quarto_impl(var_n))


static func _varal_fotos_quarto_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("varal_fotos", variacao)
	var amostras := _novo(1.0)
	_somar_arrasto(amostras, 0.05, 0.55, 0.009, 0.55, rng)
	for k: int in 3:
		_ping(amostras, 0.15 + float(k)
			* rng.randf_range(0.18, 0.28),
			rng.randf_range(1400.0, 2000.0),
			rng.randf_range(0.004, 0.007), 70.0)
	_eco_sala(amostras, 0.025, 0.04)
	return _finalizar(amostras)


## Ventilador de pe do estar superior (casa 34, onda
## 35): motor zumbindo baixo e pas cortando o ar no
## vai-e-vem da oscilacao, sem virar ruido de fundo.
static func ventilador_pe_estar(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("ventilador_pe_%d" % var_n,
		func() -> AudioStreamWAV:
			return _ventilador_pe_estar_impl(var_n))


static func _ventilador_pe_estar_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("ventilador_pe", variacao)
	var amostras := _novo(1.3)
	for k: int in 3:
		_ping(amostras, 0.08 + float(k) * 0.36,
			rng.randf_range(95.0, 125.0),
			rng.randf_range(0.008, 0.012), 9.0)
	_somar_arrasto(amostras, 0.05, 1.0, 0.007, 0.88, rng)
	_eco_sala(amostras, 0.02, 0.03)
	return _finalizar(amostras)


## Cafeteira da mesa da cozinha (casa 34, onda 35):
## borbulha baixa da jarra e gota caindo no cafe,
## perto so — de longe a cozinha fica quieta.
static func cafeteira_cozinha(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("cafeteira_%d" % var_n,
		func() -> AudioStreamWAV:
			return _cafeteira_cozinha_impl(var_n))


static func _cafeteira_cozinha_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("cafeteira", variacao)
	var amostras := _novo(1.1)
	for k: int in 4:
		_ping(amostras, 0.10 + float(k)
			* rng.randf_range(0.20, 0.28),
			rng.randf_range(700.0, 1100.0),
			rng.randf_range(0.004, 0.007), 55.0)
	_somar_arrasto(amostras, 0.06, 0.7, 0.005, 0.62, rng)
	_eco_sala(amostras, 0.02, 0.03)
	return _finalizar(amostras)


## Micro-cutscene de inspecao (pegar foto, violao, papagaio,
## quadros): som suave por acao x material + ducking do ambiente.
## API pra integracao:
##   Audio.inspecao_som("pegar", "papel")     # foto/cartao
##   Audio.inspecao_som("girar", "madeira")   # quadro/violao
##   Audio.inspecao_som("devolver", "vidro")  # pousa de volta
##   var duck = Audio.criar_duck_inspecao(ambiente, sons)
##   add_child(duck); duck.entrar()  # ao abrir a inspecao
##   duck.sair()                     # ao fechar (hold anti-pumping)
## Violao inspecionado: inspecao_som("pegar","madeira") e, ao
## tocar, tocar_violao(...). Papagaio: papagaio_reagir("aproximar")
## ao abrir, "falar"/"assobio" durante, "susto" se devolver rapido.
const _MATERIAIS_INSPECAO: Dictionary = {
	# material: [freq toque, alfa ruido, ganho ping]
	"papel": [620.0, 0.55, 0.012],
	"foto": [620.0, 0.55, 0.012],
	"madeira": [210.0, 0.22, 0.03],
	"vidro": [2100.0, 0.65, 0.035],
	"quadro": [1500.0, 0.5, 0.03],
	"ceramica": [1250.0, 0.6, 0.04],
	"metal": [1750.0, 0.7, 0.045],
	"tecido": [140.0, 0.18, 0.0],
	"plastico": [840.0, 0.45, 0.025],
}


## Palma seca (onda 19): chamar o papagaio batendo palma
## — estalo curto de ruído filtrado + corpo grave breve,
## sem eco de sala grande. Cacheado por variação.
static func palma_som(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("palma_%d" % var_n,
		func() -> AudioStreamWAV:
			return _palma_som_impl(var_n))


static func _palma_som_impl(variacao: int) -> AudioStreamWAV:
	var amostras := _novo(0.28)
	_ruido_filtrado(amostras, 0.0, 0.09, 0.55, 0.55,
		13500 + variacao, 0.012)
	_corpo_grave(amostras, 0.0, 320.0 + variacao * 40.0,
		0.30, 42.0)
	_ruido_filtrado(amostras, 0.05, 0.10, 0.16, 0.4,
		13600 + variacao, 0.03)
	_eco_sala(amostras, 0.03, 0.10)
	return _finalizar(amostras)


## Conchas do móbile da varanda leste (casa 18, onda 19):
## tilintar irregular de conchas no vento da noite —
## pings agudos esparsos sobre ruído de tecido/vento leve.
static func conchas_mobile(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("conchas_mobile_%d" % var_n,
		func() -> AudioStreamWAV:
			return _conchas_mobile_impl(var_n))


static func _conchas_mobile_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("conchas", variacao)
	var amostras := _novo(2.4)
	_ruido_filtrado(amostras, 0.0, 2.2, 0.028, 0.25,
		13700 + variacao, 0.5)
	for k: int in 9:
		var t: float = rng.randf_range(0.05, 2.1)
		_ping(amostras, t, rng.randf_range(2400.0, 4600.0),
			rng.randf_range(0.03, 0.085), rng.randf_range(28.0, 55.0))
		if rng.randf() < 0.5:
			_ping(amostras, t + rng.randf_range(0.04, 0.11),
				rng.randf_range(3000.0, 5200.0), 0.04, 45.0)
	_eco_sala(amostras, 0.05, 0.16)
	return _finalizar(amostras)


## Pendulo do relogio da sala (casa 19, onda 20): tic-tac
## de madeira, dois estalos secos alternados. Cacheado.
static func pendulo_relogio(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("pendulo_relogio_%d" % var_n,
		func() -> AudioStreamWAV:
			return _pendulo_relogio_impl(var_n))


static func _pendulo_relogio_impl(variacao: int) -> AudioStreamWAV:
	var amostras := _novo(1.1)
	_ruido_filtrado(amostras, 0.02, 0.05, 0.30, 0.35,
		13800 + variacao, 0.008)
	_corpo_grave(amostras, 0.02, 900.0 + variacao * 60.0,
		0.10, 60.0)
	_ruido_filtrado(amostras, 0.55, 0.05, 0.24, 0.30,
		13810 + variacao, 0.008)
	_corpo_grave(amostras, 0.55, 760.0 + variacao * 50.0,
		0.08, 60.0)
	_eco_sala(amostras, 0.04, 0.08)
	return _finalizar(amostras)


## Chaves no porta-chaves do hall (casa 19, onda 20):
## tilintar metalico curto, como vento na porta. Cacheado.
static func chaves_porta(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("chaves_porta_%d" % var_n,
		func() -> AudioStreamWAV:
			return _chaves_porta_impl(var_n))


static func _chaves_porta_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("chaves_porta", variacao)
	var amostras := _novo(0.9)
	for k: int in 6:
		var t: float = rng.randf_range(0.02, 0.65)
		_ping(amostras, t, rng.randf_range(2800.0, 5200.0),
			rng.randf_range(0.03, 0.07),
			rng.randf_range(35.0, 60.0))
	_ruido_filtrado(amostras, 0.0, 0.5, 0.02, 0.4,
		13820 + variacao, 0.2)
	_eco_sala(amostras, 0.03, 0.10)
	return _finalizar(amostras)


## Estalido do vinil na prateleira da sala (casa 20,
## onda 21): chiado curto de agulha e estalos secos,
## como disco esquecido girando baixo. Cacheado.
static func vinil_estalido(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("vinil_estalido_%d" % var_n,
		func() -> AudioStreamWAV:
			return _vinil_estalido_impl(var_n))


static func _vinil_estalido_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("vinil_estalido", variacao)
	var amostras := _novo(1.6)
	_ruido_filtrado(amostras, 0.0, 1.5, 0.018, 0.55,
		13830 + variacao, 0.35)
	for k: int in 7:
		var t: float = rng.randf_range(0.03, 1.45)
		_ruido_filtrado(amostras, t, 0.012,
			rng.randf_range(0.05, 0.11), 0.7,
			13840 + variacao * 7 + k, 0.004)
	_eco_sala(amostras, 0.03, 0.08)
	return _finalizar(amostras)


## Catavento da grade da sacada (casa 20, onda 21):
## pas cortando o vento em rajada lenta, tique leve a
## cada volta. Cacheado.
static func catavento_giro(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("catavento_giro_%d" % var_n,
		func() -> AudioStreamWAV:
			return _catavento_giro_impl(var_n))


static func _catavento_giro_impl(variacao: int) -> AudioStreamWAV:
	var amostras := _novo(1.8)
	for volta: int in 4:
		var t0: float = 0.08 + float(volta) * 0.42
		_ruido_filtrado(amostras, t0, 0.30,
			0.035 + 0.012 * float(volta % 2), 0.30,
			13860 + variacao * 4 + volta, 0.10)
		_ping(amostras, t0 + 0.05, 1900.0 + variacao * 140.0,
			0.018, 42.0)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Bandeirinhas da grade da sacada (casa 21, onda 22):
## tecido tremulando em rajada lenta, estalos macios de
## pano no vento da noite. Cacheado por variacao.
static func bandeirinhas_vento(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("bandeirinhas_vento_%d" % var_n,
		func() -> AudioStreamWAV:
			return _bandeirinhas_vento_impl(var_n))


static func _bandeirinhas_vento_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("bandeirinhas", variacao)
	var amostras := _novo(1.9)
	for rajada: int in 3:
		var t0: float = 0.06 + float(rajada) * 0.58
		_ruido_filtrado(amostras, t0, 0.42,
			0.030 + 0.010 * float(rajada % 2), 0.35,
			13880 + variacao * 3 + rajada, 0.08)
		for k: int in 3:
			_ruido_filtrado(amostras,
				t0 + rng.randf_range(0.04, 0.36), 0.03,
				rng.randf_range(0.04, 0.08), 0.5,
				13890 + variacao * 9 + rajada * 3 + k, 0.01)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Torneira sob a mangueira da garagem (casa 21, onda
## 22): pingos esparsos em metal/concreto, registro
## antigo que nao fecha de vez. Cacheado por variacao.
static func torneira_pingo(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("torneira_pingo_%d" % var_n,
		func() -> AudioStreamWAV:
			return _torneira_pingo_impl(var_n))


static func _torneira_pingo_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("torneira_pingo", variacao)
	var amostras := _novo(1.7)
	for k: int in 4:
		var t: float = 0.08 + float(k) * rng.randf_range(0.32, 0.44)
		_ping(amostras, t, rng.randf_range(1500.0, 2100.0),
			rng.randf_range(0.05, 0.09), 55.0)
		_corpo_grave(amostras, t,
			rng.randf_range(420.0, 560.0), 0.05, 40.0)
	_ruido_filtrado(amostras, 0.0, 1.4, 0.012, 0.4,
		13910 + variacao, 0.3)
	_eco_sala(amostras, 0.03, 0.10)
	return _finalizar(amostras)


## Samambaia suspensa da varanda (casa 22, onda 23):
## folhas roçando no vento da noite, rajada lenta com
## farfalho macio. Cacheado por variacao.
static func samambaia_folhas(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("samambaia_folhas_%d" % var_n,
		func() -> AudioStreamWAV:
			return _samambaia_folhas_impl(var_n))


static func _samambaia_folhas_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("samambaia", variacao)
	var amostras := _novo(2.1)
	for rajada: int in 3:
		var t0: float = 0.08 + float(rajada) * 0.64
		_ruido_filtrado(amostras, t0, 0.5,
			0.024 + 0.008 * float(rajada % 2), 0.3,
			13940 + variacao * 3 + rajada, 0.1)
		for k: int in 4:
			_ruido_filtrado(amostras,
				t0 + rng.randf_range(0.05, 0.42), 0.025,
				rng.randf_range(0.03, 0.06), 0.55,
				13950 + variacao * 9 + rajada * 3 + k, 0.01)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Tampa da caixa de correio do muro do quintal (casa 22,
## onda 23): metal fino batendo no vento, jornal enrolado
## farfalhando junto. Cacheado por variacao.
static func correio_tampa(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("correio_tampa_%d" % var_n,
		func() -> AudioStreamWAV:
			return _correio_tampa_impl(var_n))


static func _correio_tampa_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("correio_tampa", variacao)
	var amostras := _novo(1.5)
	for k: int in 3:
		var t: float = 0.1 + float(k) * rng.randf_range(0.38, 0.5)
		_ping(amostras, t, rng.randf_range(900.0, 1300.0),
			rng.randf_range(0.04, 0.07), 48.0)
		_corpo_grave(amostras, t,
			rng.randf_range(300.0, 420.0), 0.04, 36.0)
		_ruido_filtrado(amostras, t + 0.03, 0.18, 0.02, 0.45,
			13980 + variacao * 3 + k, 0.05)
	_eco_sala(amostras, 0.03, 0.09)
	return _finalizar(amostras)


## Pendulo da parede sul da sala (casa 23, onda 24):
## tic-tac seco de madeira sobre o aparador, dois toques
## alternados graves. Cacheado por variacao.
static func pendulo_parede_sul(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("pendulo_parede_sul_%d" % var_n,
		func() -> AudioStreamWAV:
			return _pendulo_parede_sul_impl(var_n))


static func _pendulo_parede_sul_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("pendulo_sul", variacao)
	var amostras := _novo(1.6)
	for k: int in 3:
		var t: float = 0.1 + float(k) * 0.52
		var grave: bool = k % 2 == 0
		_ping(amostras, t,
			(720.0 if grave else 940.0)
				+ rng.randf_range(-40.0, 40.0),
			rng.randf_range(0.03, 0.045), 70.0)
		_corpo_grave(amostras, t,
			240.0 if grave else 300.0, 0.025, 44.0)
	_eco_sala(amostras, 0.03, 0.08)
	return _finalizar(amostras)


## Chaveiro do hall de entrada (casa 23, onda 24): quatro
## chaves penduradas tilintando leve no vento da porta.
## Cacheado por variacao.
static func chaveiro_hall(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("chaveiro_hall_%d" % var_n,
		func() -> AudioStreamWAV:
			return _chaveiro_hall_impl(var_n))


static func _chaveiro_hall_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("chaveiro_hall", variacao)
	var amostras := _novo(1.2)
	for k: int in 6:
		var t: float = 0.06 + float(k) \
			* rng.randf_range(0.09, 0.16)
		_ping(amostras, t,
			rng.randf_range(2600.0, 4200.0),
			rng.randf_range(0.018, 0.035), 90.0)
		_ruido_filtrado(amostras, t, 0.05, 0.012, 0.6,
			14010 + variacao * 7 + k, 0.01)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Mobile de conchas da janela norte da sala (casa 24,
## onda 25): conchas rocam leve na brisa, mais agudas e
## esparsas que as do mobile da varanda (casa 18).
static func mobile_conchas_sala(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("mobile_conchas_sala_%d" % var_n,
		func() -> AudioStreamWAV:
			return _mobile_conchas_sala_impl(var_n))


static func _mobile_conchas_sala_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("mobile_sala", variacao)
	var amostras := _novo(1.4)
	for k: int in 5:
		var t: float = 0.08 + float(k) \
			* rng.randf_range(0.16, 0.26)
		_ping(amostras, t,
			rng.randf_range(3200.0, 5200.0),
			rng.randf_range(0.015, 0.03), 95.0)
		_ruido_filtrado(amostras, t, 0.04, 0.010, 0.6,
			15210 + variacao * 7 + k, 0.01)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Panelas suspensas sobre a mesa da cozinha (casa 24,
## onda 25): metal leve tilintando raro no trilho.
static func panelas_suspensas(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("panelas_suspensas_%d" % var_n,
		func() -> AudioStreamWAV:
			return _panelas_suspensas_impl(var_n))


static func _panelas_suspensas_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("panelas", variacao)
	var amostras := _novo(1.1)
	for k: int in 3:
		var t: float = 0.06 + float(k) \
			* rng.randf_range(0.14, 0.24)
		_ping(amostras, t,
			rng.randf_range(1400.0, 2300.0),
			rng.randf_range(0.03, 0.05), 70.0)
		_corpo_grave(amostras, t,
			rng.randf_range(380.0, 520.0), 0.03, 40.0)
	_eco_sala(amostras, 0.03, 0.08)
	return _finalizar(amostras)


## Xicaras penduradas no trilho da cozinha (casa 25,
## onda 26): ceramica tilintando leve nos ganchos.
static func xicaras_penduradas(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("xicaras_penduradas_%d" % var_n,
		func() -> AudioStreamWAV:
			return _xicaras_penduradas_impl(var_n))


static func _xicaras_penduradas_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("xicaras_pend", variacao)
	var amostras := _novo(1.0)
	for k: int in 3:
		var t: float = 0.05 + float(k) \
			* rng.randf_range(0.12, 0.22)
		_ping(amostras, t,
			rng.randf_range(2100.0, 3200.0),
			rng.randf_range(0.02, 0.035), 80.0)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Catavento central da grade da sacada (casa 25, onda
## 26): giro mais lento e grave que o do canto leste
## (casa 20) — pas maiores, rajada longa.
static func catavento_central(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("catavento_central_%d" % var_n,
		func() -> AudioStreamWAV:
			return _catavento_central_impl(var_n))


static func _catavento_central_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("catavento_central", variacao)
	var amostras := _novo(1.6)
	for k: int in 6:
		var t: float = 0.06 + float(k) \
			* rng.randf_range(0.18, 0.26)
		_ruido_filtrado(amostras, t, 0.09, 0.016, 0.55,
			16310 + variacao * 7 + k, 0.01)
		_ping(amostras, t,
			rng.randf_range(700.0, 1100.0),
			rng.randf_range(0.008, 0.016), 60.0)
	return _finalizar(amostras)


## Planta pendente da prateleira suspensa do quarto
## superior (casa 25, onda 26): folhas rocam no ar
## parado do quarto, quase sussurro.
static func planta_pendente(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("planta_pendente_%d" % var_n,
		func() -> AudioStreamWAV:
			return _planta_pendente_impl(var_n))


static func _planta_pendente_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("planta_pendente", variacao)
	var amostras := _novo(1.3)
	for k: int in 4:
		var t: float = 0.08 + float(k) \
			* rng.randf_range(0.2, 0.32)
		_ruido_filtrado(amostras, t, 0.12, 0.012, 0.6,
			17120 + variacao * 7 + k, 0.01)
	_eco_sala(amostras, 0.02, 0.05)
	return _finalizar(amostras)


## Latas de tinta da prateleira alta da garagem (casa
## 25, onda 26): metal oco tilintando raro sobre o carro.
static func latas_prateleira_garagem(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("latas_garagem_%d" % var_n,
		func() -> AudioStreamWAV:
			return _latas_prateleira_garagem_impl(var_n))


static func _latas_prateleira_garagem_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("latas_garagem", variacao)
	var amostras := _novo(1.1)
	for k: int in 2:
		var t: float = 0.06 + float(k) \
			* rng.randf_range(0.16, 0.28)
		_ping(amostras, t,
			rng.randf_range(1100.0, 1700.0),
			rng.randf_range(0.025, 0.04), 55.0)
		_corpo_grave(amostras, t,
			rng.randf_range(300.0, 430.0), 0.025, 35.0)
	_eco_sala(amostras, 0.03, 0.08)
	return _finalizar(amostras)


## Sino de vento de cinco tubos da grade leste da sacada
## (casa 26, onda 27): tubos metalicos tilintam na brisa,
## mais agudo/curto que as conchas do mobile da sala.
static func sino_vento_sacada(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("sino_vento_%d" % var_n,
		func() -> AudioStreamWAV:
			return _sino_vento_sacada_impl(var_n))


static func _sino_vento_sacada_impl(variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("sino_vento", variacao)
	var amostras := _novo(1.4)
	for k: int in 5:
		var t: float = 0.04 + float(k) \
			* rng.randf_range(0.09, 0.17)
		_ping(amostras, t,
			rng.randf_range(1900.0, 3400.0),
			rng.randf_range(0.02, 0.034), 65.0)
	_eco_sala(amostras, 0.02, 0.05)
	return _finalizar(amostras)


## Pendente sobre a mesinha da sala (casa 26, onda 27):
## cupula balanca leve — zumbido grave curto + toque
## metalico fino do suporte, raro e discreto.
static func pendente_mesinha_sala(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("pendente_sala_%d" % var_n,
		func() -> AudioStreamWAV:
			return _pendente_mesinha_sala_impl(var_n))


static func _pendente_mesinha_sala_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("pendente_sala", variacao)
	var amostras := _novo(0.9)
	_corpo_grave(amostras, 0.05,
		rng.randf_range(110.0, 130.0), 0.02, 12.0)
	_ping(amostras, 0.18,
		rng.randf_range(2600.0, 3100.0), 0.012, 70.0)
	_eco_sala(amostras, 0.03, 0.07)
	return _finalizar(amostras)


## Pa e enxada encostadas no muro do quintal (casa 26,
## onda 27): metal oco raro contra o muro, grave.
static func ferramentas_muro_quintal(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("ferramentas_muro_%d" % var_n,
		func() -> AudioStreamWAV:
			return _ferramentas_muro_quintal_impl(var_n))


static func _ferramentas_muro_quintal_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("ferramentas_muro", variacao)
	var amostras := _novo(1.0)
	for k: int in 2:
		var t: float = 0.05 + float(k) \
			* rng.randf_range(0.14, 0.24)
		_ping(amostras, t,
			rng.randf_range(800.0, 1250.0),
			rng.randf_range(0.022, 0.036), 45.0)
		_corpo_grave(amostras, t,
			rng.randf_range(220.0, 320.0), 0.024, 30.0)
	_eco_sala(amostras, 0.03, 0.06)
	return _finalizar(amostras)


## Frascos da prateleira de toalhas do banheiro (casa
## 26, onda 27): vidro/plastico leve tilinta no azulejo.
static func frascos_prateleira_toalha(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("frascos_toalha_%d" % var_n,
		func() -> AudioStreamWAV:
			return _frascos_prateleira_toalha_impl(var_n))


static func _frascos_prateleira_toalha_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("frascos_toalha", variacao)
	var amostras := _novo(0.8)
	for k: int in 3:
		var t: float = 0.04 + float(k) \
			* rng.randf_range(0.08, 0.15)
		_ping(amostras, t,
			rng.randf_range(1700.0, 2600.0),
			rng.randf_range(0.016, 0.028), 75.0)
	_eco_sala(amostras, 0.02, 0.08)
	return _finalizar(amostras)



## Comedouro de passaros do quintal (casa 27, onda 28):
## bicadas curtas na bandeja de sementes + graos rolando,
## sem canto (noite: passarinho quieto, so o bico).
static func comedouro_passaros(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("comedouro_%d" % var_n,
		func() -> AudioStreamWAV:
			return _comedouro_passaros_impl(var_n))


static func _comedouro_passaros_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("comedouro", variacao)
	var amostras := _novo(1.1)
	for k: int in 4:
		var t: float = 0.05 + float(k) \
			* rng.randf_range(0.13, 0.24)
		_ping(amostras, t,
			rng.randf_range(2400.0, 3600.0),
			rng.randf_range(0.012, 0.022), 110.0)
	_somar_graos(amostras, 0.1, 0.7, 0.02, 10, rng)
	return _finalizar(amostras)


## Casinha do cachorro da varanda (casa 27, onda 28):
## tigela de metal tilinta raro contra o piso + arrasto
## curto de quem se ajeita la dentro, bem discreto.
static func casinha_cachorro_varanda(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("casinha_cachorro_%d" % var_n,
		func() -> AudioStreamWAV:
			return _casinha_cachorro_varanda_impl(var_n))


static func _casinha_cachorro_varanda_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("casinha_cachorro", variacao)
	var amostras := _novo(1.0)
	_somar_arrasto(amostras, 0.05, 0.45, 0.03, 0.22, rng)
	_ping(amostras, rng.randf_range(0.3, 0.55),
		rng.randf_range(1500.0, 2100.0), 0.02, 70.0)
	_eco_sala(amostras, 0.03, 0.06)
	return _finalizar(amostras)


## Nicho com vela do corredor (casa 27, onda 28): chama
## crepita baixinho — micro-estalos de ruido filtrado,
## sem zumbido de lampada (vela nao zumbe).
static func nicho_vela_corredor(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("nicho_vela_%d" % var_n,
		func() -> AudioStreamWAV:
			return _nicho_vela_corredor_impl(var_n))


static func _nicho_vela_corredor_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("nicho_vela", variacao)
	var amostras := _novo(1.2)
	for k: int in 6:
		_ruido_filtrado(amostras,
			0.06 + float(k) * rng.randf_range(0.12, 0.2),
			0.05, rng.randf_range(0.02, 0.04), 0.55,
			28100 + variacao * 10 + k, 0.004)
	_eco_sala(amostras, 0.025, 0.07)
	return _finalizar(amostras)


## Mobile de origami do quarto 3 (casa 27, onda 28):
## passaros de papel girando na brisa — farfalho leve
## de papel, mais seco/curto que as conchas da sala.
static func mobile_origami_quarto(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("mobile_origami_%d" % var_n,
		func() -> AudioStreamWAV:
			return _mobile_origami_quarto_impl(var_n))


static func _mobile_origami_quarto_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("mobile_origami", variacao)
	var amostras := _novo(1.3)
	for k: int in 3:
		_somar_arrasto(amostras,
			0.05 + float(k) * rng.randf_range(0.28, 0.4),
			0.3, 0.028, 0.5, rng)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Piscina inflavel do quintal leste (casa 28, onda 29):
## agua balanca contra o anel de vinil, sem splash de
## mergulho (noite, piscina parada so respira).
static func piscina_inflavel_quintal(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("piscina_inflavel_%d" % var_n,
		func() -> AudioStreamWAV:
			return _piscina_inflavel_quintal_impl(var_n))


static func _piscina_inflavel_quintal_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("piscina_inflavel", variacao)
	var amostras := _novo(1.4)
	for k: int in 3:
		_ruido_filtrado(amostras,
			0.05 + float(k) * rng.randf_range(0.32, 0.45),
			0.28, rng.randf_range(0.02, 0.035), 0.35,
			29100 + variacao * 10 + k, 0.06)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Aquario da cozinha (casa 28, onda 29): filtro
## borbulha baixinho na prateleira alta, bolhas curtas
## subindo — sem zumbido de motor continuo.
static func aquario_cozinha(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("aquario_%d" % var_n,
		func() -> AudioStreamWAV:
			return _aquario_cozinha_impl(var_n))


static func _aquario_cozinha_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("aquario", variacao)
	var amostras := _novo(1.2)
	for k: int in 7:
		_ping(amostras, 0.04 + float(k)
			* rng.randf_range(0.11, 0.17),
			rng.randf_range(700.0, 1300.0),
			rng.randf_range(0.008, 0.016), 90.0)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Globo terrestre do estar superior (casa 28, onda 29):
## eixo inclinado gira devagar — atrito seco curtinho
## do suporte, sem clique de catraca.
static func globo_estar_superior(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("globo_%d" % var_n,
		func() -> AudioStreamWAV:
			return _globo_estar_superior_impl(var_n))


static func _globo_estar_superior_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("globo", variacao)
	var amostras := _novo(1.1)
	for k: int in 2:
		_somar_arrasto(amostras,
			0.06 + float(k) * rng.randf_range(0.4, 0.55),
			0.32, 0.018, 0.6, rng)
	_eco_sala(amostras, 0.02, 0.05)
	return _finalizar(amostras)


## Porta-chaves do hall (casa 28, onda 29): chaves
## tilintam raro nos ganchos quando a casa respira,
## metal curto contra o quadro de madeira.
static func porta_chaves_hall(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("porta_chaves_%d" % var_n,
		func() -> AudioStreamWAV:
			return _porta_chaves_hall_impl(var_n))


static func _porta_chaves_hall_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("porta_chaves", variacao)
	var amostras := _novo(0.9)
	for k: int in 3:
		_ping(amostras, 0.05 + float(k)
			* rng.randf_range(0.14, 0.24),
			rng.randf_range(2600.0, 4200.0),
			rng.randf_range(0.01, 0.02), 120.0)
	_eco_sala(amostras, 0.025, 0.06)
	return _finalizar(amostras)


## Telescopio da sacada (casa 29, onda 30): tubo
## varre o ceu devagar no tripe — atrito seco do
## eixo, sem clique de trava.
static func telescopio_sacada(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("telescopio_%d" % var_n,
		func() -> AudioStreamWAV:
			return _telescopio_sacada_impl(var_n))


static func _telescopio_sacada_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("telescopio", variacao)
	var amostras := _novo(1.2)
	for k: int in 2:
		_somar_arrasto(amostras,
			0.06 + float(k) * rng.randf_range(0.45, 0.6),
			0.34, 0.016, 0.55, rng)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Telefone fixo da cozinha (casa 29, onda 30):
## toque curto e raro na parede sul — sino abafado,
## ninguem atende de verdade na exploracao.
static func telefone_fixo_cozinha(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("telefone_fixo_%d" % var_n,
		func() -> AudioStreamWAV:
			return _telefone_fixo_cozinha_impl(var_n))


static func _telefone_fixo_cozinha_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("telefone_fixo", variacao)
	var amostras := _novo(1.0)
	for k: int in 4:
		_ping(amostras, 0.05 + float(k) * 0.16,
			rng.randf_range(1350.0, 1500.0),
			rng.randf_range(0.012, 0.02), 70.0)
	_eco_sala(amostras, 0.025, 0.06)
	return _finalizar(amostras)


## Cesta de basquete do quintal (casa 29, onda 30):
## rede balanca no vento contra o aro, bola parada
## no chao — sem quique de jogo.
static func cesta_basquete_quintal(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("cesta_basquete_%d" % var_n,
		func() -> AudioStreamWAV:
			return _cesta_basquete_quintal_impl(var_n))


static func _cesta_basquete_quintal_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("cesta_basquete", variacao)
	var amostras := _novo(1.1)
	for k: int in 3:
		_somar_arrasto(amostras,
			0.05 + float(k) * rng.randf_range(0.3, 0.42),
			0.26, 0.02, 0.5, rng)
		_ping(amostras, 0.12 + float(k)
			* rng.randf_range(0.3, 0.42),
			rng.randf_range(1900.0, 2600.0),
			rng.randf_range(0.006, 0.012), 110.0)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Patins do hall (casa 29, onda 30): roda gira
## curta no piso quando a casa respira, capacete
## pendurado nao soa sozinho.
static func patins_hall(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("patins_%d" % var_n,
		func() -> AudioStreamWAV:
			return _patins_hall_impl(var_n))


static func _patins_hall_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("patins", variacao)
	var amostras := _novo(0.9)
	for k: int in 5:
		_ping(amostras, 0.05 + float(k)
			* rng.randf_range(0.1, 0.16),
			rng.randf_range(900.0, 1400.0),
			rng.randf_range(0.008, 0.015), 100.0)
	_eco_sala(amostras, 0.02, 0.06)
	return _finalizar(amostras)


## Pipa do quintal leste (casa 30, onda 31): rabiola
## de papel farfalha no vento, fio tenso ao fundo.
static func pipa_quintal(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("pipa_%d" % var_n,
		func() -> AudioStreamWAV:
			return _pipa_quintal_impl(var_n))


static func _pipa_quintal_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("pipa", variacao)
	var amostras := _novo(1.1)
	for k: int in 4:
		_somar_arrasto(amostras,
			0.05 + float(k) * rng.randf_range(0.2, 0.3),
			0.2, 0.028, 0.65, rng)
	_eco_sala(amostras, 0.03, 0.04)
	return _finalizar(amostras)


## Pebolim do estar superior (casa 30, onda 31): bola
## rola curta e bate no varao, ninguem jogando.
static func pebolim_estar_superior(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("pebolim_%d" % var_n,
		func() -> AudioStreamWAV:
			return _pebolim_estar_superior_impl(var_n))


static func _pebolim_estar_superior_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("pebolim", variacao)
	var amostras := _novo(0.9)
	for k: int in 5:
		_ping(amostras, 0.06 + float(k)
			* rng.randf_range(0.11, 0.17),
			rng.randf_range(700.0, 1050.0),
			rng.randf_range(0.008, 0.014), 90.0)
	_eco_sala(amostras, 0.025, 0.06)
	return _finalizar(amostras)


## Prancha de surf do quarto do Marley (casa 30, onda
## 31): fibra range encostada na parede leste.
static func prancha_surf_quarto(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("prancha_%d" % var_n,
		func() -> AudioStreamWAV:
			return _prancha_surf_quarto_impl(var_n))


static func _prancha_surf_quarto_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("prancha", variacao)
	var amostras := _novo(1.0)
	for k: int in 2:
		_somar_arrasto(amostras,
			0.08 + float(k) * rng.randf_range(0.4, 0.55),
			0.3, 0.014, 0.45, rng)
		_ping(amostras, 0.14 + float(k)
			* rng.randf_range(0.4, 0.55),
			rng.randf_range(320.0, 460.0), 0.01, 55.0)
	_eco_sala(amostras, 0.03, 0.05)
	return _finalizar(amostras)


## Compressor de ar da garagem (casa 30, onda 31):
## motor liga curto pra manter pressao e desliga —
## raro, nao vira loop de oficina.
static func compressor_garagem(
		variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("compressor_%d" % var_n,
		func() -> AudioStreamWAV:
			return _compressor_garagem_impl(var_n))


static func _compressor_garagem_impl(
		variacao: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("compressor", variacao)
	var amostras := _novo(1.3)
	for k: int in 6:
		_ping(amostras, 0.05 + float(k) * 0.16,
			rng.randf_range(110.0, 140.0),
			rng.randf_range(0.02, 0.03), 30.0)
	_somar_arrasto(amostras, 0.05, 0.95, 0.01, 0.35, rng)
	_eco_sala(amostras, 0.04, 0.07)
	return _finalizar(amostras)


static var leituras_evitadas35: int = 0


static func inspecao_som(acao: String, material: String = "papel",
		variacao: int = 0) -> AudioStreamWAV:
	# Onda 35: acao por match (o Array de membership
	# alocava a cada som de contato) e material com um
	# to_lower so (eram dois por chamada).
	leituras_evitadas35 += 1
	var acao_n: String = "pegar"
	match acao:
		"pegar", "girar", "devolver":
			acao_n = acao
	var material_minusculo: String = material.to_lower()
	var material_n: String = material_minusculo \
		if material_minusculo in _MATERIAIS_INSPECAO \
		else "papel"
	var var_n: int = clampi(variacao, 0, 2)
	var chave: String = "inspecao_%s_%s_%d" % [acao_n, material_n, var_n]
	return _cacheado(chave, func() -> AudioStreamWAV:
		return _inspecao_som_impl(acao_n, material_n, var_n))


static func _inspecao_som_impl(acao: String, material: String,
		variacao: int) -> AudioStreamWAV:
	var dados: Array = _MATERIAIS_INSPECAO[material]
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("insp" + acao + material, variacao)
	var amostras := _novo(0.9 if acao == "girar" else 0.65)
	match acao:
		"pegar":
			# Mao chega (tecido), dedos pegam, objeto descola da
			# superficie com toque do material.
			_ruido_filtrado(amostras, 0.0, 0.16, 0.045, 0.3,
				13100 + variacao, 0.05)
			_somar_impacto(amostras, 0.14, 0.10, float(dados[0]),
				46.0, float(dados[1]), rng)
			if float(dados[2]) > 0.0:
				_ping(amostras, 0.15, float(dados[0]) * 2.7,
					float(dados[2]), 60.0)
			_ruido_filtrado(amostras, 0.2, 0.22, 0.03, 0.25,
				13200 + variacao, 0.06)
		"girar":
			# Friccao suave continua enquanto gira na mao, com
			# micro-toques do material (vidro/metal cantam leve).
			_ruido_filtrado(amostras, 0.0, 0.8, 0.05,
				float(dados[1]) * 0.7, 13300 + variacao, 0.12)
			for k: int in 3:
				_ping(amostras, 0.18 + float(k) * 0.24
					+ rng.randf_range(0.0, 0.05),
					float(dados[0]) * rng.randf_range(2.2, 3.1),
					float(dados[2]) * 0.6, 70.0)
			_corpo_grave(amostras, 0.05, float(dados[0]) * 0.6,
				0.05, 18.0)
		_:  # devolver: pouso macio, sem batida seca
			_ruido_filtrado(amostras, 0.0, 0.18, 0.035, 0.28,
				13400 + variacao, 0.05)
			_corpo_grave(amostras, 0.2, float(dados[0]) * 0.55,
				0.16, 20.0)
			if float(dados[2]) > 0.0:
				_ping(amostras, 0.21, float(dados[0]) * 2.4,
					float(dados[2]) * 0.8, 52.0)
			_eco_sala(amostras, 0.04, 0.14)
	return _finalizar(amostras)


## Ducking da inspecao: ambiente/espacial abaixam enquanto o
## jogador olha o objeto de perto (mesmos ganchos do dialogo:
## definir_dialogo/definir_ducking). Sair tem hold de 0,4 s —
## abrir/fechar rapido nao faz o fundo bombear.
static func criar_duck_inspecao(ambiente: Node = null,
		sons: Node = null) -> Node:
	var duck := DuckInspecao.new()
	duck.name = "DuckInspecao"
	duck._ambiente = ambiente
	duck._sons = sons
	return duck


class DuckInspecao extends Node:
	var _ambiente: Node = null
	var _sons: Node = null
	var _dentro: bool = false
	var _hold_s: float = 0.0

	func entrar() -> void:
		_hold_s = 0.0
		if _dentro:
			return
		_dentro = true
		_aplicar(true)
		set_process(false)

	func sair() -> void:
		if not _dentro:
			return
		_hold_s = 0.4
		set_process(true)

	func estado() -> Dictionary:
		return {"dentro": _dentro, "hold_s": _hold_s}

	func _aplicar(ativo: bool) -> void:
		if _ambiente != null and is_instance_valid(_ambiente) \
				and _ambiente.has_method("definir_dialogo"):
			_ambiente.call("definir_dialogo", ativo)
		if _sons != null and is_instance_valid(_sons) \
				and _sons.has_method("definir_ducking"):
			_sons.call("definir_ducking", ativo)

	func _process(delta: float) -> void:
		if _hold_s <= 0.0:
			set_process(false)
			return
		_hold_s -= delta
		if _hold_s <= 0.0 and _dentro:
			_dentro = false
			_aplicar(false)
			set_process(false)

# ------------------------------------------- emissores localizados
## Fonte com lugar no mundo e ciclo de vida gerenciado: fogo no
## mercado, mar na direção da praia, TV numa janela da era antes.
## Atenuação inversa do AudioStreamPlayer3D + fade suave na borda
## do alcance (some sem estalo de corte) + orçamento de vozes:
## teto de emissores audíveis por qualidade (2/3/4), prioridade
## (fogo 1 > mar/TV 0) e proximidade decidem quem soa; quem perde
## apaga com fade e PARA (libera a voz de verdade, retoma de onde
## parou ao voltar). Reavaliação a cada 0,2 s, nunca por frame.
## Era é decisão de quem cria: TV só na era antes, fogo só depois
## (definir_ativo(false) apaga com fade ao trocar de era).
## dB base medidos na mix (Frente BE): fogo −13→−10 (a 3 m, com a
## atenuação inversa, RMS efetivo ≈ −48 dBFS e estalo picando
## ≈ 0,07 — presente ao lado do carro/mercado sem dominar);
## mar −11→−9 (da praça, 15–25 m do emissor, RMS ≈ −44, da ordem
## da base do farol depois, somando sem virar loop óbvio — o ciclo
## de onda é 7,3 s dentro de loop de 11 s); tv_janela −17→−14
## (a 5 m RMS ≈ −53, presença de janela, não de sala).
const TIPOS_EMISSOR: Dictionary = {
	"fogo": {"db": -10.0, "alcance": 24.0, "unidade": 2.5,
		"prioridade": 1},
	"mar": {"db": -9.0, "alcance": 70.0, "unidade": 9.0,
		"prioridade": 0},
	"tv_janela": {"db": -14.0, "alcance": 20.0, "unidade": 2.0,
		"prioridade": 0},
	# Casa (prologo): fonte com lugar no comodo, alcance curto pra
	# atravessar a casa sem vazar pra rua; prioridade 1 (geladeira/
	# TV/ventilador sao a assinatura da casa, nao fundo descartavel).
	"geladeira": {"db": -16.0, "alcance": 14.0, "unidade": 1.6,
		"prioridade": 1},
	"relogio": {"db": -20.0, "alcance": 9.0, "unidade": 1.2,
		"prioridade": 0},
	"ventilador": {"db": -15.0, "alcance": 13.0, "unidade": 1.8,
		"prioridade": 1},
	"tv_sala": {"db": -13.0, "alcance": 16.0, "unidade": 2.2,
		"prioridade": 1},
	# Chuva distante na telha: opcional por cena (so entra se quem
	# monta a casa criar o emissor); prioridade 0 = cede voz pra
	# assinatura da casa quando o orcamento aperta.
	"chuva_telha": {"db": -18.0, "alcance": 18.0, "unidade": 3.0,
		"prioridade": 0},
	# Casa maior a noite (Frente A/200): quintal (grilos/folhas/
	# coruja) e TV de outro comodo ao fundo.
	"quintal_noite": {"db": -15.0, "alcance": 26.0, "unidade": 4.0,
		"prioridade": 0},
	"tv_fundo": {"db": -17.0, "alcance": 15.0, "unidade": 2.0,
		"prioridade": 0},
	# Rua viva da sacada (onda 500): base da rua e copa da
	# arvore, alcance de bairro, prioridade baixa (cedem pra
	# assinatura da casa quando o orcamento aperta).
	"rua_noite": {"db": -16.0, "alcance": 34.0, "unidade": 6.0,
		"prioridade": 0},
	"arvore_rua": {"db": -15.0, "alcance": 22.0, "unidade": 4.0,
		"prioridade": 0},
	# Comodos da casa maior a noite: assinatura de cada comodo,
	# alcance curto, prioridade 1 (sao a casa, nao fundo).
	"cozinha_noite": {"db": -16.0, "alcance": 13.0, "unidade": 1.8,
		"prioridade": 1},
	"quarto_noite": {"db": -16.0, "alcance": 12.0, "unidade": 1.8,
		"prioridade": 1},
	"banheiro_noite": {"db": -17.0, "alcance": 10.0,
		"unidade": 1.4, "prioridade": 0},
	"garagem_noite": {"db": -16.0, "alcance": 14.0, "unidade": 2.2,
		"prioridade": 0},
	"sacada_noite": {"db": -14.0, "alcance": 20.0, "unidade": 3.5,
		"prioridade": 0},
}

## Tipos que moram dentro de casa: roteados pro bus Interior
## (reverb curto) e com oclusao por parede ligada.
const TIPOS_EMISSOR_CASA: Array[String] = ["geladeira", "relogio",
	"ventilador", "tv_sala", "chuva_telha", "tv_fundo",
	"cozinha_noite", "quarto_noite", "banheiro_noite",
	"garagem_noite"]

static var _emissores: Array = []  # WeakRef p/ EmissorLocalizado
static var _nivel_emissores: int = 1
static var _teto_emissores: int = 3
static var _ouvinte_manual: bool = false
static var _ouvinte_pos: Vector3 = Vector3.ZERO
static var _ultima_reavaliacao_ms: int = 0


## Loop de fogo localizado (estalos + ronco, sem vento/cidade).
static func fogo_local() -> AudioStreamWAV:
	return _cacheado("fogo_local", _fogo_local_impl)


static func _fogo_local_impl() -> AudioStreamWAV:
	var dur: float = 8.0
	var fade: float = 1.0
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	_somar_estalos_fogo(amostras, 0.16, 7.0, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.05, 0.5)
	return _wav(fechado, true)


## Loop de mar localizado (onda incha/quebra/recolhe, sem cidade).
static func mar_local() -> AudioStreamWAV:
	return _cacheado("mar_local", _mar_local_impl)


static func _mar_local_impl() -> AudioStreamWAV:
	var dur: float = 11.0
	var fade: float = 1.4
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7417
	_somar_mar(amostras, 0.13, 1.0, 1.1, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.055, 0.5)
	return _wav(fechado, true)


## Loop de TV de janela (voz abafada + vinheta, era antes).
static func tv_janela_local() -> AudioStreamWAV:
	return _cacheado("tv_janela_local", _tv_janela_local_impl)


static func _tv_janela_local_impl() -> AudioStreamWAV:
	var dur: float = 10.0
	var fade: float = 0.8
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	_somar_tv_janela(amostras, 0.09, 0.7)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.04, 0.45)
	return _wav(fechado, true)


## Loop localizado de geladeira (compressor em ciclo, ver
## _somar_geladeira): na cozinha ela liga, ronca e desliga.
static func geladeira_local() -> AudioStreamWAV:
	return _cacheado("geladeira_local", _geladeira_local_impl)


static func _geladeira_local_impl() -> AudioStreamWAV:
	var dur: float = 16.0
	var fade: float = 0.8
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8811
	_somar_geladeira(amostras, 0.16, 16.0, 1.5, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.035, 0.4)
	return _wav(fechado, true)


## Loop localizado de relogio de parede (tic/tac 1 Hz).
static func relogio_local() -> AudioStreamWAV:
	return _cacheado("relogio_local", _relogio_local_impl)


static func _relogio_local_impl() -> AudioStreamWAV:
	var amostras := PackedFloat32Array()
	amostras.resize(int(4.0 * float(TAXA)))
	_somar_relogio(amostras, 0.14, 0.25)
	_normalizar_rms(amostras, 0.02, 0.35)
	return _wav(amostras, true)


## Loop localizado de ventilador (pas + sopro, sem TV/grilos).
static func ventilador_local() -> AudioStreamWAV:
	return _cacheado("ventilador_local", _ventilador_local_impl)


static func _ventilador_local_impl() -> AudioStreamWAV:
	var dur: float = 7.0
	var fade: float = 0.8
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9917
	_somar_ventilador(amostras, 0.20, rng)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.04, 0.4)
	return _wav(fechado, true)


## TV na mesma sala (jornal presente, alfa alto = pouco abafada);
## atras da parede quem abafa e a oclusao do emissor, nao a sintese.
static func tv_sala_local() -> AudioStreamWAV:
	return _cacheado("tv_sala_local", _tv_sala_local_impl)


static func _tv_sala_local_impl() -> AudioStreamWAV:
	var dur: float = 10.0
	var fade: float = 0.8
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	_somar_voz_tv(amostras, 0.16, 0.16, 0.9)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.045, 0.45)
	return _wav(fechado, true)



## Loop de chuva distante na telha (ouvida de dentro de casa):
## cama de ruido grave filtrado com inchaco lento (rajada longe) +
## gotas esparsas batendo na telha (ping curto abafado). Sem trovao,
## sem chuva de rua: e telhado sobre a cabeca, presenca opcional.
## Integracao: mundo cria emissor "chuva_telha" sobre a casa na era
## antes quando a cena pede; sem criar, nada muda.
static func chuva_telha_local() -> AudioStreamWAV:
	return _cacheado("chuva_telha_local", _chuva_telha_impl)


static func _chuva_telha_impl() -> AudioStreamWAV:
	var dur: float = 12.0
	var fade: float = 1.2
	var amostras := PackedFloat32Array()
	amostras.resize(int((dur + fade) * float(TAXA)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12107
	var grave: float = 0.0
	var medio: float = 0.0
	for i: int in amostras.size():
		var t: float = float(i) / float(TAXA)
		var branco: float = rng.randf() * 2.0 - 1.0
		grave = lerpf(grave, branco, 0.012)   # ronco da telha
		medio = lerpf(medio, branco, 0.10)    # chiado da agua
		var rajada: float = 0.72 + 0.28 * sin(TAU * 0.07 * t + 1.3) \
			* sin(TAU * 0.023 * t)
		amostras[i] += rajada * (0.16 * grave + 0.045 * medio)
	# Gotas individuais: ~2,2/s, ping cerâmico abafado e curto.
	var total_s: float = float(amostras.size()) / float(TAXA)
	var quando: float = 0.3
	while quando < total_s - 0.2:
		_ping(amostras, quando, rng.randf_range(700.0, 1250.0),
			rng.randf_range(0.012, 0.03), 90.0)
		quando += rng.randf_range(0.18, 0.75)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade)
	_normalizar_rms(fechado, 0.032, 0.4)
	return _wav(fechado, true)


static func stream_emissor(tipo: String) -> AudioStreamWAV:
	match tipo:
		"fogo":
			return fogo_local()
		"mar":
			return mar_local()
		"tv_janela":
			return tv_janela_local()
		"geladeira":
			return geladeira_local()
		"relogio":
			return relogio_local()
		"ventilador":
			return ventilador_local()
		"tv_sala":
			return tv_sala_local()
		"chuva_telha":
			return chuva_telha_local()
		"quintal_noite":
			return ambiente_noite_quintal()
		"tv_fundo":
			return tv_fundo_noite()
		"rua_noite":
			return rua_noite_loop()
		"arvore_rua":
			return arvore_rua_loop()
		"cozinha_noite":
			return ambiente_comodo_noite("cozinha")
		"quarto_noite":
			return ambiente_comodo_noite("quarto")
		"banheiro_noite":
			return ambiente_comodo_noite("banheiro")
		"garagem_noite":
			return ambiente_comodo_noite("garagem")
		"sacada_noite":
			return ambiente_comodo_noite("sacada")
	return null


## Cria emissor localizado gerenciado. Quem chama faz add_child e
## posiciona (global_position depois do add_child se o pai se move);
## ele liga sozinho com fade quando entra na árvore e gerencia
## distância/orçamento dali em diante. `volume_db` 999 e
## `alcance_m` 0 usam o padrão do tipo.
static func criar_emissor_localizado(tipo: String,
		posicao: Vector3 = Vector3.ZERO,
		volume_db: float = 999.0,
		alcance_m: float = 0.0) -> AudioStreamPlayer3D:
	if not tipo in TIPOS_EMISSOR:
		return null
	var padrao: Dictionary = TIPOS_EMISSOR[tipo]
	var emissor := EmissorLocalizado.new()
	emissor.name = "Emissor_" + tipo
	emissor._audio = load("res://scripts/audio_sintetico.gd")
	emissor.tipo = tipo
	emissor.prioridade = int(padrao["prioridade"])
	emissor.alcance = alcance_m if alcance_m > 0.0 \
		else float(padrao["alcance"])
	emissor.db_base = volume_db if volume_db < 900.0 \
		else float(padrao["db"])
	emissor.stream = stream_emissor(tipo)
	emissor.attenuation_model = \
		AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	emissor.unit_size = float(padrao["unidade"])
	emissor.max_distance = emissor.alcance
	emissor.max_db = 0.0
	emissor.volume_db = -60.0
	emissor.position = posicao
	if tipo in TIPOS_EMISSOR_CASA:
		emissor.bus = bus_interior()
		emissor.set("_oclusao", true)
	return emissor


## Qualidade 0/1/2: teto de emissores audíveis 2/3/4. Rebaixar
## apaga o excedente de menor prioridade/mais longe com fade.
static func definir_qualidade_emissores(nivel: int) -> void:
	_nivel_emissores = clampi(nivel, 0, 2)
	_teto_emissores = [2, 3, 4][_nivel_emissores]
	_reavaliar_emissores(true)


## Ouvinte manual (cutscene com câmera própria, teste headless).
## manual=false volta pra câmera ativa da viewport.
static func definir_ouvinte_emissores(posicao: Vector3,
		manual: bool = true) -> void:
	_ouvinte_pos = posicao
	_ouvinte_manual = manual
	_reavaliar_emissores(true)


static func posicao_ouvinte_emissores(referencia: Node3D) -> Vector3:
	if _ouvinte_manual:
		return _ouvinte_pos
	if referencia != null and referencia.is_inside_tree():
		var camera: Camera3D = referencia.get_viewport() \
			.get_camera_3d()
		if camera != null:
			return camera.global_position
	return referencia.global_position if referencia != null \
		else Vector3.ZERO


static func estado_emissores() -> Dictionary:
	var vivos: int = 0
	var audiveis: int = 0
	for ref: WeakRef in _emissores:
		var emissor: Object = ref.get_ref()
		if emissor == null:
			continue
		vivos += 1
		if bool(emissor.get("_permitido")) \
				and bool(emissor.get("_ativo")):
			audiveis += 1
	return {"registrados": vivos, "permitidos": audiveis,
		"teto": _teto_emissores, "nivel": _nivel_emissores}


static func _registrar_emissor(emissor: Object) -> void:
	_emissores.append(weakref(emissor))
	_reavaliar_emissores(true)


static func _desregistrar_emissor(emissor: Object) -> void:
	for i: int in range(_emissores.size() - 1, -1, -1):
		var ref: WeakRef = _emissores[i]
		if ref.get_ref() == null or ref.get_ref() == emissor:
			_emissores.remove_at(i)
	_reavaliar_emissores(true)


## Decide quem pode soar: ativos dentro do alcance, ordenados por
## prioridade (maior primeiro) e distância (menor primeiro), até o
## teto da qualidade. Roda no máximo a cada 0,2 s (forcar ignora).
static func _reavaliar_emissores(forcar: bool = false) -> void:
	var agora: int = Time.get_ticks_msec()
	if not forcar and agora - _ultima_reavaliacao_ms < 200:
		return
	_ultima_reavaliacao_ms = agora
	# Distancia 1x por emissor (o comparador antigo chamava
	# distancia_ouvinte — com busca de camera — O(n log n) vezes).
	var candidatos: Array = []
	for i: int in range(_emissores.size() - 1, -1, -1):
		var emissor: Object = (_emissores[i] as WeakRef).get_ref()
		if emissor == null:
			_emissores.remove_at(i)
			continue
		var dist: float = float(emissor.call("distancia_ouvinte"))
		if bool(emissor.get("_ativo")) \
				and dist <= float(emissor.get("alcance")):
			candidatos.append([emissor, dist])
		else:
			emissor.set("_permitido", false)
	candidatos.sort_custom(func(a: Array, b: Array) -> bool:
		var pa: int = int((a[0] as Object).get("prioridade"))
		var pb: int = int((b[0] as Object).get("prioridade"))
		if pa != pb:
			return pa > pb
		return float(a[1]) < float(b[1]))
	for i: int in candidatos.size():
		(candidatos[i][0] as Object).set("_permitido",
			i < _teto_emissores)


class EmissorLocalizado extends AudioStreamPlayer3D:
	var _audio: GDScript
	var tipo: String = ""
	var prioridade: int = 0
	var alcance: float = 24.0
	var db_base: float = -14.0

	var _ativo: bool = true
	var _permitido: bool = true
	var _fator: float = 0.0
	var _alvo: float = 0.0
	var _timer: float = 0.0
	var _posicao_salva: float = 0.0
	var _oclusao: bool = false
	var _ocluido: float = 0.0  # 0 livre, 1 atras de parede (suavizado)
	var _ocluido_alvo: float = 0.0

	func _ready() -> void:
		# Oclusao escalonada por instancia: 8 emissores da casa
		# nao disparam 8 raios de fisica no mesmo frame.
		_timer = float(get_instance_id() % 13) * 0.012
		if _audio != null:
			_audio.call("_registrar_emissor", self)
		_atualizar_alvo()

	func _exit_tree() -> void:
		if _audio != null:
			_audio.call("_desregistrar_emissor", self)

	## Liga/desliga por era/área com fade; desligado para e libera
	## a voz depois do fade (não fica tocando mudo alocando voz).
	func definir_ativo(ativo: bool) -> void:
		_ativo = ativo
		if _audio != null:
			_audio.call("_reavaliar_emissores", true)
		_atualizar_alvo()

	func distancia_ouvinte() -> float:
		if _audio == null:
			return 0.0
		var ouvinte: Vector3 = _audio.call(
			"posicao_ouvinte_emissores", self)
		return global_position.distance_to(ouvinte)

	func estado_emissor() -> Dictionary:
		return {"tipo": tipo, "prioridade": prioridade,
			"alcance": alcance, "ativo": _ativo,
			"permitido": _permitido, "fator": _fator,
			"distancia": distancia_ouvinte(),
			"tocando": playing, "volume_db": volume_db,
			"ocluido": _ocluido}

	func _atualizar_alvo() -> void:
		if not _ativo or not _permitido:
			_alvo = 0.0
			return
		var fracao: float = distancia_ouvinte() \
			/ maxf(alcance, 0.1)
		# Fade de borda: cheio até 70% do alcance, zero no limite
		# (a atenuação inversa cuida do miolo; isto evita o corte
		# seco do max_distance e o pop ao entrar no alcance).
		_alvo = 1.0 - smoothstep(0.7, 1.0, fracao)

	## Oclusao: raio ouvinte->emissor na mascara do cenario; parede
	## no caminho abafa (cutoff do filtro de atenuacao desce e o
	## volume cai um pouco) — TV da sala ouvida da cozinha. 1 raio
	## por emissor a cada 0,15 s, so tipos da casa.
	func _avaliar_oclusao() -> void:
		if not _oclusao or _audio == null or not is_inside_tree():
			_ocluido_alvo = 0.0
			return
		var ouvinte: Vector3 = _audio.call(
			"posicao_ouvinte_emissores", self)
		var destino: Vector3 = global_position
		if ouvinte.distance_squared_to(destino) < 1.44:
			_ocluido_alvo = 0.0
			return
		var params := PhysicsRayQueryParameters3D.create(
			ouvinte, destino, 1)
		var batida: Dictionary = get_world_3d().direct_space_state \
			.intersect_ray(params)
		if batida.is_empty():
			_ocluido_alvo = 0.0
		else:
			var dist_batida: float = ouvinte.distance_to(
				batida["position"])
			_ocluido_alvo = 1.0 if dist_batida \
				< ouvinte.distance_to(destino) - 0.35 else 0.0

	func _process(delta: float) -> void:
		_timer -= delta
		if _timer <= 0.0:
			_timer = 0.15
			if _audio != null:
				_audio.call("_reavaliar_emissores", false)
			_atualizar_alvo()
			_avaliar_oclusao()
		if _ocluido != _ocluido_alvo:
			_ocluido = move_toward(_ocluido, _ocluido_alvo,
				2.2 * delta)
			attenuation_filter_cutoff_hz = lerpf(12000.0, 650.0,
				_ocluido)
			attenuation_filter_db = lerpf(-6.0, -26.0, _ocluido)
		if _fator == _alvo and _ocluido == _ocluido_alvo \
				and (_alvo > 0.0 or not playing):
			return
		# Entrada ~0,8 s, saída ~0,5 s: fade, nunca clique.
		var velocidade: float = 1.25 if _alvo > _fator else 2.0
		_fator = move_toward(_fator, _alvo, velocidade * delta)
		if _fator <= 0.001 and _alvo <= 0.0:
			if playing:
				_posicao_salva = get_playback_position()
				stop()
			volume_db = -60.0
			return
		if not playing and _alvo > 0.0:
			var retomar: float = _posicao_salva
			if stream != null and retomar >= stream.get_length():
				retomar = 0.0
			play(retomar)
		volume_db = db_base + linear_to_db(maxf(_fator, 0.0001)) \
			- 5.0 * _ocluido


# --------------------------------- onda 500: trilha noite/cafe
## Trilha leve da noite tranquila (janela/cafe/sacada): violao
## dedilhado e piano melancolico ORIGINAIS em la menor
## (Am-F-C-E), frases com respiro — silencio tambem e musica.
## Camadas separadas pra integracao cruzar (violao entra na
## casa, piano assume na janela) e controlador com ducking sob
## dialogo. Nenhuma melodia de outra obra; e composicao daqui.
## API: Audio.trilha_noite_cafe("violao"|"piano"|"completa")
##      Audio.criar_trilha_noite() -> Node (entrar/sair/camada)

## Uma nota de piano: harmonicos inarmonicos (corda rigida),
## martelo curto e decay que encurta no agudo. pedal=true
## alonga e soma ressonancia simpatica da oitava.
static func _somar_piano(amostras: PackedFloat32Array,
		inicio_s: float, freq: float, ganho: float,
		pedal: bool) -> void:
	var inicio: int = int(inicio_s * float(TAXA))
	var decay: float = lerpf(1.1, 3.2,
		clampf((freq - 110.0) / 660.0, 0.0, 1.0))
	if pedal:
		decay *= 0.55
	var total: int = mini(amostras.size() - inicio,
		int(float(TAXA) * minf(5.0, 4.5 / decay)))
	# 24h: passos/amplitudes precomputados e envelope recursivo
	# (antes: pow+sqrt+2 exp POR AMOSTRA por harmonico — a trilha
	# de piano fria custava segundos). Harmonicos por frequencia
	# ate ~7,5 kHz: nota grave ganha corpo, aguda nao aliasa.
	var inarmonico: float = 0.00035
	var n_harm: int = clampi(int(7500.0 / maxf(freq, 40.0)), 4, 10)
	var fases := PackedFloat32Array()
	var passos := PackedFloat32Array()
	var amps := PackedFloat32Array()
	fases.resize(n_harm)
	passos.resize(n_harm)
	amps.resize(n_harm)
	for k: int in n_harm:
		var ordem: float = float(k + 1)
		var fk: float = freq * ordem \
			* sqrt(1.0 + inarmonico * ordem * ordem)
		passos[k] = TAU * fk / float(TAXA)
		amps[k] = 1.0 / pow(ordem, 1.35)
	var estado: int = int(freq * 7919.0) & 0x7fffffff
	var env_decay: float = 1.0
	var passo_decay: float = exp(-decay / float(TAXA))
	var env_ataque: float = 1.0
	var passo_ataque: float = exp(-9.0 / float(TAXA))
	var env_pedal: float = 1.0
	var passo_pedal: float = exp(-decay * 0.7 / float(TAXA))
	var fase_pedal: float = 0.0
	var passo_fase_pedal: float = TAU * freq * 2.0 / float(TAXA)
	for j: int in total:
		var env: float = ganho * env_decay \
			* (0.72 + 0.28 * env_ataque)
		var soma: float = 0.0
		for k: int in n_harm:
			fases[k] += passos[k]
			soma += amps[k] * sin(fases[k])
		if pedal:
			# Corda simpatica da oitava vibrando por tabela.
			fase_pedal += passo_fase_pedal
			soma += 0.16 * sin(fase_pedal) * env_pedal \
				* minf(float(j) * 2.0 / float(TAXA), 1.0)
		if j < 220:
			# Martelo: transiente de feltro nos primeiros 10 ms.
			estado = (estado * 1103515245 + 12345) & 0x7fffffff
			soma += (float(estado) * 9.3132257e-10 - 1.0) \
				* 0.18 * (1.0 - float(j) / 220.0)
		amostras[inicio + j] += env * soma
		env_decay *= passo_decay
		env_ataque *= passo_ataque
		env_pedal *= passo_pedal


## Nota solta de piano (inspecao/teste): semitom a partir de La4.
static func nota_piano(semitom: float = 0.0,
		pedal: bool = true) -> AudioStreamWAV:
	var chave: String = "piano_nota_%d_%d_24h" % [int(semitom * 2.0),
		1 if pedal else 0]
	return _cacheado(chave, func() -> AudioStreamWAV:
		var amostras := _novo(3.6)
		_somar_piano(amostras, 0.0, _freq(semitom), 0.30, pedal)
		return _finalizar(amostras))


## Render do violao da trilha (20 s + fade de loop): dedilhado
## Am-F-C-E com frases que respiram (compassos pares mais
## vazios) e melodia esparsa nas cordas agudas.
static func _render_trilha_violao() -> PackedFloat32Array:
	var amostras := _novo(22.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20101
	var progressao: Array[String] = ["Am", "F", "C", "E"]
	# Melodia original (semitons rel. La4) por compasso, esparsa.
	var melodia: Array = [
		[[0.0, 0.0], [3.0, 1.65], [2.0, 3.1]],
		[[0.0, 0.55], [-2.0, 2.4]],
		[[3.0, 0.0], [7.0, 1.65], [3.0, 3.8]],
		[[2.0, 0.55], [0.0, 2.4], [-5.0, 3.8]],
	]
	for compasso: int in 4:
		var base_t: float = float(compasso) * 5.0
		var cordas: Array = ACORDES_VIOLAO[progressao[compasso]]
		var tempos: Array[float] = [0.0, 0.55, 1.1, 1.65, 2.4,
			3.1, 3.8]
		var ordem: Array[int] = [0, 2, 4, 3, 5, 4, 2]
		for passo: int in tempos.size():
			if compasso % 2 == 1 and passo in [3, 5]:
				continue  # respiro da frase
			var idx: int = mini(ordem[passo], cordas.size() - 1)
			_corda_violao(amostras, base_t + tempos[passo]
				+ rng.randf_range(0.0, 0.012),
				float(cordas[idx]),
				0.16 if passo == 0 else 0.115, rng)
		for nota: Array in melodia[compasso]:
			_corda_violao(amostras, base_t + float(nota[1]),
				_freq(float(nota[0])), 0.13, rng)
	_corpo_grave(amostras, 0.01, 104.0, 0.06, 5.0)
	return amostras


## Render do piano da trilha (20 s + fade): melodia melancolica
## original, notas longas com pedal sobre a mesma progressao.
static func _render_trilha_piano() -> PackedFloat32Array:
	var amostras := _novo(22.0)
	# [semitom rel. La4, inicio, ganho] — frase que pergunta e
	# responde sem pousar de vez (o E final deixa no ar).
	var notas: Array = [
		[-12.0, 0.0, 0.20], [0.0, 0.1, 0.24], [3.0, 1.7, 0.22],
		[2.0, 3.2, 0.20], [-17.0, 5.0, 0.18], [0.0, 5.6, 0.20],
		[-2.0, 7.4, 0.18], [-12.0, 10.0, 0.18], [3.0, 10.1, 0.22],
		[7.0, 11.7, 0.24], [3.0, 13.8, 0.19], [-16.0, 15.0, 0.18],
		[2.0, 15.6, 0.20], [0.0, 17.4, 0.19], [-5.0, 18.9, 0.17],
	]
	for nota: Array in notas:
		_somar_piano(amostras, float(nota[1]),
			_freq(float(nota[0])), float(nota[2]), true)
	return amostras


## Trilha da noite/cafe em camadas: "violao", "piano" ou
## "completa" (as duas somadas). Loop de 20 s, nivel baixo de
## fundo (RMS ~0,045): presenca, nao concerto.
static func trilha_noite_cafe(camada: String = "completa") \
		-> AudioStreamWAV:
	var camada_n: String = camada.to_lower()
	if camada_n not in ["violao", "piano", "completa"]:
		camada_n = "completa"
	return _cacheado("trilha_noite_cafe_" + camada_n + "_24he",
		func() -> AudioStreamWAV:
			var amostras: PackedFloat32Array
			if camada_n == "violao":
				amostras = _render_trilha_violao()
			elif camada_n == "piano":
				amostras = _render_trilha_piano()
			else:
				amostras = _render_trilha_violao()
				var piano: PackedFloat32Array = \
					_render_trilha_piano()
				for i: int in amostras.size():
					amostras[i] += piano[i] * 0.9
			var fechado: PackedFloat32Array = _fechar_loop(
				amostras, 2.0, true)
			_normalizar_rms(fechado, 0.045, 0.5)
			return _wav(fechado, true))


## Stinger curto de cena: "saudade" (foto/objeto: violao + piano
## pousando) ou "tensao" (janela/rua: grave + dissonancia leve).
static func stinger_noite(tipo: String = "saudade") \
		-> AudioStreamWAV:
	var tipo_n: String = tipo.to_lower()
	if tipo_n not in ["saudade", "tensao"]:
		tipo_n = "saudade"
	return _cacheado("stinger_noite_" + tipo_n + "_24he",
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = 20202 if tipo_n == "saudade" else 20303
			var amostras := _novo(4.2)
			if tipo_n == "saudade":
				var cordas: Array = ACORDES_VIOLAO["Am"]
				for passo: int in [0, 2, 4, 5]:
					_corda_violao(amostras, float(passo) * 0.22,
						float(cordas[mini(passo,
							cordas.size() - 1)]), 0.15, rng)
				_somar_piano(amostras, 0.9, _freq(7.0), 0.16, true)
				_somar_piano(amostras, 1.9, _freq(0.0), 0.14, true)
			else:
				_corda_violao(amostras, 0.0, 82.41, 0.20, rng)
				_somar_piano(amostras, 0.4, _freq(-6.0), 0.13, true)
				_somar_piano(amostras, 0.45, _freq(1.0), 0.10, true)
				_ruido_filtrado(amostras, 0.0, 2.6, 0.025, 0.05,
					20404, 0.8)
			return _finalizar(amostras))


## Harmonico natural do violao (dedo leve na 12a casa): sine
## quase puro uma oitava acima, decay longo e cristalino.
static func violao_harmonico(semitom: float = 0.0) \
		-> AudioStreamWAV:
	var chave: String = "violao_harmonico_%d" % int(semitom * 2.0)
	return _cacheado(chave, func() -> AudioStreamWAV:
		var amostras := _novo(2.8)
		var freq: float = _freq(semitom) * 2.0
		var fase: float = 0.0
		for i: int in amostras.size():
			var t: float = float(i) / float(TAXA)
			fase += TAU * freq / float(TAXA)
			amostras[i] = 0.22 * exp(-t * 1.5) * minf(t * 60.0, 1.0) \
				* (sin(fase) + 0.08 * sin(fase * 2.0))
		_ruido_filtrado(amostras, 0.0, 0.05, 0.05, 0.6, 20505, 0.002)
		return _finalizar(amostras))


## Violao abafado (palma na corda): batida ritmica seca, decay
## curtissimo — o gesto de quem marca o ritmo sem tocar.
static func violao_abafado(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("violao_abafado_%d" % var_n,
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("violao_abafado", var_n)
			var amostras := _novo(1.6)
			var cordas: Array = ACORDES_VIOLAO["Am"]
			for batida: int in 4:
				var quando: float = float(batida) * 0.38
				_corpo_grave(amostras, quando, 96.0, 0.16, 26.0)
				for i: int in cordas.size():
					# Corda morta: so o ataque, sem sustentacao.
					_ping(amostras, quando + float(i) * 0.012,
						float(cordas[i]) * 2.0,
						0.035, 60.0)
				_ruido_filtrado(amostras, quando, 0.07, 0.05,
					0.35, 20600 + batida + var_n * 10, 0.004)
			return _finalizar(amostras))


## Xicara de cafe: "pegar" (ceramica + liquido balancando),
## "pousar" (pires), "colher" (mexendo, tilintar circular).
static func cafe_som(acao: String = "pegar",
		variacao: int = 0) -> AudioStreamWAV:
	var acao_n: String = acao.to_lower()
	if acao_n not in ["pegar", "pousar", "colher"]:
		acao_n = "pegar"
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("cafe_%s_%d" % [acao_n, var_n],
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("cafe" + acao_n, var_n)
			var amostras := _novo(1.1)
			match acao_n:
				"pegar":
					_ruido_filtrado(amostras, 0.0, 0.14, 0.06,
						0.3, 20700 + var_n, 0.04)
					_ping(amostras, 0.13, 1560.0, 0.09, 55.0)
					# Liquido balancando dentro da xicara.
					_ruido_filtrado(amostras, 0.16, 0.4, 0.055,
						0.08, 20710 + var_n, 0.1)
					_corpo_grave(amostras, 0.13, 320.0, 0.09, 24.0)
				"pousar":
					_ping(amostras, 0.0, 1320.0, 0.07, 48.0)
					_ping(amostras, 0.05, 1980.0, 0.04, 60.0)
					_corpo_grave(amostras, 0.0, 280.0, 0.09, 20.0)
					_ruido_filtrado(amostras, 0.08, 0.3, 0.018,
						0.08, 20720 + var_n, 0.08)
				_:  # colher mexendo: tilintares em circulo
					for k: int in 5:
						_ping(amostras, float(k) * 0.17
							+ rng.randf_range(0.0, 0.03),
							rng.randf_range(2100.0, 2700.0),
							0.07, 75.0)
					_ruido_filtrado(amostras, 0.0, 0.85, 0.04,
						0.07, 20730 + var_n, 0.15)
			return _finalizar(amostras))


## Sorver o cafe: liquido subindo, gole e suspiro leve no fim —
## o som da pausa na janela.
static func cafe_sorver(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("cafe_sorver_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(1.5)
			var estado: int = 20800 + var_n * 131
			var suave: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				if t < 0.55:
					# Liquido: ruido grave subindo de tom.
					suave = lerpf(suave, branco,
						0.05 + 0.12 * t)
					amostras[i] += suave * 0.10 * sin(PI * t / 0.55)
				elif t < 0.8:
					# Gole: bolha grave curta.
					var u: float = (t - 0.55) / 0.25
					amostras[i] += 0.10 * sin(PI * u) \
						* sin(TAU * (180.0 - 60.0 * u) * t)
				elif t > 0.95:
					# Suspiro leve de satisfacao.
					suave = lerpf(suave, branco, 0.12)
					amostras[i] += suave * 0.035 \
						* sin(PI * (t - 0.95) / 0.5)
			_ping(amostras, 0.02, 1700.0, 0.03, 60.0)
			return _finalizar(amostras))


## Controlador da trilha noite/cafe: duas camadas (violao e
## piano) com crossfade, entrada/saida suaves e ducking sob
## dialogo (ataque rapido, retorno lento — nao bombeia).
## Uso: var trilha = Audio.criar_trilha_noite(); add_child(trilha)
##      trilha.entrar(); trilha.definir_peso_piano(0.8)
##      trilha.definir_dialogo(true)  # voz falando
##      trilha.sair()
## As duas camadas ja estao em memoria? entrar() com a trilha
## fria sintetiza 40 s de audio no frame da janela — preaquecer
## no carregamento da casa e conferir aqui antes de entrar.
static func trilha_pronta() -> bool:
	return _cache.has("trilha_noite_cafe_violao_24he") \
		and _cache.has("trilha_noite_cafe_piano_24he")


static var _trilha_async_pendente: bool = false


## Pre-aquece as camadas SEM travar a main thread: render puro
## (amostras locais, sementes fixas) no WorkerThreadPool e
## insercao no cache/disco de volta na main via deferred.
## Antes: call_deferred sincronico = segundos de hitch no
## carregamento (e a camada "completa" fria na janela do cafe).
## Disco quente resolve na hora, sem worker. PCM identico ao
## caminho sincronico (mesmas funcoes de render/fechamento).
static func preaquecer_trilha_async() -> bool:
	if trilha_pronta() or _trilha_async_pendente:
		return true
	for camada: String in ["violao", "piano"]:
		var chave: String = "trilha_noite_cafe_" + camada + "_24he"
		if not _cache.has(chave):
			var do_disco: AudioStreamWAV = _ler_disco(chave)
			if do_disco != null:
				_inserir_cache(chave, do_disco)
	if trilha_pronta():
		return true
	_trilha_async_pendente = true
	WorkerThreadPool.add_task(_render_trilha_async)
	return true


static func _render_trilha_async() -> void:
	# Worker: so amostras locais. Nada de cache/disco/stream aqui.
	var violao: PackedFloat32Array = _fechar_loop(
		_render_trilha_violao(), 2.0, true)
	_normalizar_rms(violao, 0.045, 0.5)
	var piano: PackedFloat32Array = _fechar_loop(
		_render_trilha_piano(), 2.0, true)
	_normalizar_rms(piano, 0.045, 0.5)
	_concluir_trilha_async.call_deferred(violao, piano)


static func _concluir_trilha_async(violao: PackedFloat32Array,
		piano: PackedFloat32Array) -> void:
	_trilha_async_pendente = false
	for par: Array in [["violao", violao], ["piano", piano]]:
		var chave: String = "trilha_noite_cafe_" + String(par[0]) \
			+ "_24he"
		if _cache.has(chave):
			continue
		var stream: AudioStreamWAV = _wav(par[1], true)
		_gravar_disco(chave, stream)
		_inserir_cache(chave, stream)


static func criar_trilha_noite() -> Node:
	var controlador := TrilhaNoite.new()
	controlador.name = "TrilhaNoite"
	controlador._audio = load("res://scripts/audio_sintetico.gd")
	return controlador


class TrilhaNoite extends Node:
	var _audio: GDScript
	var volume_db: float = -14.0
	var _players: Array[AudioStreamPlayer] = []
	var _peso_piano: float = 0.5
	var _peso_alvo: float = 0.5
	var _ganho: float = 0.0
	var _ganho_alvo: float = 0.0
	var _duck: float = 1.0
	var _dialogo: bool = false
	var _dentro: bool = false

	func _init() -> void:
		for i: int in 2:
			var player := AudioStreamPlayer.new()
			player.name = "Trilha%d" % i
			player.volume_db = -60.0
			add_child(player)
			_players.append(player)
		set_process(false)

	func entrar(peso_piano: float = 0.5) -> void:
		if _audio == null:
			return
		_peso_alvo = clampf(peso_piano, 0.0, 1.0)
		if not _dentro:
			_dentro = true
			_players[0].stream = _audio.call("trilha_noite_cafe",
				"violao")
			_players[1].stream = _audio.call("trilha_noite_cafe",
				"piano")
			_players[0].play()
			_players[1].play()
		_ganho_alvo = 1.0
		set_process(true)

	func sair() -> void:
		_ganho_alvo = 0.0
		set_process(true)

	var escritas_peso_piano: int = 0  # QA perf onda 12

	## 0 = so violao (casa), 1 = so piano (janela/cafe).
	func definir_peso_piano(peso: float) -> void:
		# Perf (onda 12): peso assentado nao acorda o
		# _process da trilha (diretor chama por fase).
		var novo_peso: float = clampf(peso, 0.0, 1.0)
		if is_equal_approx(novo_peso, _peso_alvo) \
				and is_equal_approx(novo_peso, _peso_piano) \
				and escritas_peso_piano > 0:
			return
		escritas_peso_piano += 1
		_peso_alvo = novo_peso
		set_process(true)

	var escritas_dialogo_trilha: int = 0  # QA perf onda 13

	## Ducking sob dialogo: -9 dB com ataque de ~80 ms e
	## retorno de ~1,2 s (assimetrico, sem pumping).
	func definir_dialogo(ativo: bool) -> void:
		# Perf (onda 13): dialogo assentado (duck ja no
		# alvo) nao acorda o _process da trilha.
		var duck_alvo: float = 0.35 if ativo else 1.0
		if ativo == _dialogo \
				and is_equal_approx(_duck, duck_alvo) \
				and escritas_dialogo_trilha > 0:
			return
		escritas_dialogo_trilha += 1
		_dialogo = ativo
		set_process(true)

	func estado() -> Dictionary:
		return {"dentro": _dentro, "ganho": _ganho,
			"peso_piano": _peso_piano, "duck": _duck,
			"dialogo": _dialogo,
			"db_violao": _players[0].volume_db,
			"db_piano": _players[1].volume_db}

	func _process(delta: float) -> void:
		_ganho = move_toward(_ganho, _ganho_alvo,
			delta / 1.6 if _ganho_alvo > _ganho else delta / 1.1)
		_peso_piano = move_toward(_peso_piano, _peso_alvo,
			delta / 2.2)
		var duck_alvo: float = 0.35 if _dialogo else 1.0
		_duck = move_toward(_duck, duck_alvo,
			delta / 0.08 if _dialogo else delta / 1.2)
		var base: float = _ganho * _duck
		var g_violao: float = base * sqrt(1.0 - _peso_piano)
		var g_piano: float = base * sqrt(_peso_piano)
		_players[0].volume_db = volume_db \
			+ linear_to_db(maxf(g_violao, 0.0001))
		_players[1].volume_db = volume_db \
			+ linear_to_db(maxf(g_piano, 0.0001))
		if _ganho <= 0.001 and _ganho_alvo <= 0.0 and _dentro:
			_dentro = false
			_players[0].stop()
			_players[1].stop()
			set_process(false)
		elif _ganho == _ganho_alvo and _peso_piano == _peso_alvo \
				and _duck == duck_alvo:
			set_process(false)


# --------------------------------- onda 500: rua viva da sacada
## Eventos da rua a noite vistos/ouvidos de cima (sacada/janela):
## moto e carro com Doppler, criancas com bola, cachorro perto
## com coleira, sininho, vizinhos conversando, torcida, onibus.
## Todos distantes e abafados — presenca de bairro vivo, sem
## fingir dialogo inteligivel. Loops rua_noite/arvore_rua viram
## emissores localizados (TIPOS_EMISSOR).

## Moto passando ao longe: motor que sobe de giro, Doppler na
## passagem (tom cai) e some na esquina.
static func moto_passando_longe(variacao: int = 0) \
		-> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("moto_longe_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(4.6)
			var fase: float = 0.0
			var suave: float = 0.0
			var estado: int = 30100 + var_n * 977
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				var u: float = t / 4.6
				# Giro sobe ate a passagem (u=0,45), Doppler
				# derruba o tom depois dela.
				var giro: float = 62.0 + 55.0 * smoothstep(
					0.0, 0.45, u) - 34.0 * smoothstep(0.45, 0.62, u)
				fase += TAU * giro / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				suave = lerpf(suave, branco, 0.18)
				var env: float = pow(sin(PI * clampf(u, 0.0, 1.0)),
					1.4)
				var motor: float = sin(fase) \
					+ 0.55 * sin(fase * 2.0) \
					+ 0.3 * sin(fase * 3.0) \
					+ 0.18 * sin(fase * 4.7)
				amostras[i] = env * (0.11 * motor
					+ 0.05 * suave)
			_eco(amostras, 0.16, 0.18)
			return _fechar_evento(amostras, 0.42))


## Carro freando ao longe: motor desacelera, freio chia agudo
## e o carro para (porta bate no fim, as vezes).
static func carro_freando_longe(variacao: int = 0) \
		-> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("carro_freio_longe_%d" % var_n,
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("carro_freio", var_n)
			var amostras := _novo(3.8)
			var fase: float = 0.0
			var suave: float = 0.0
			var estado: int = 30200 + var_n * 613
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				var u: float = clampf(t / 2.6, 0.0, 1.0)
				var giro: float = lerpf(88.0, 34.0, u * u)
				fase += TAU * giro / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				suave = lerpf(suave, branco, 0.1)
				var env: float = (1.0 - u * 0.75) \
					* minf(t * 3.0, 1.0)
				amostras[i] += env * (0.09 * sin(fase)
					+ 0.045 * sin(fase * 2.0) + 0.05 * suave)
				if t > 1.5 and t < 2.55:
					# Chiado do freio: seno agudo tremendo.
					var w: float = (t - 1.5) / 1.05
					amostras[i] += 0.028 * sin(PI * w) \
						* sin(TAU * (3400.0
							+ 260.0 * sin(TAU * 13.0 * t)) * t)
			if var_n != 1:
				_corpo_grave(amostras, 3.05, 74.0, 0.16, 16.0)
				_ping(amostras, 3.06, 720.0, 0.03, 50.0)
			_eco(amostras, 0.15, 0.16)
			return _fechar_evento(amostras, 0.4))


## Criancas brincando embaixo da sacada: vozes perto (menos
## abafadas que as de longe), bola quicando e risada curta.
static func criancas_sacada(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("criancas_sacada_%d" % var_n,
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("criancas_sacada", var_n)
			var amostras := _novo(5.0)
			_somar_criancas(amostras, 0.2, 4.4, 0.16, rng)
			# Bola quicando no asfalto: baque oco ritmado.
			var quando: float = 0.5
			while quando < 4.4:
				_corpo_grave(amostras, quando,
					rng.randf_range(150.0, 190.0), 0.13, 22.0)
				quando += rng.randf_range(0.55, 0.95)
			# Risada: chirps descendentes em rajada.
			for k: int in 4:
				_chirp_papagaio(amostras, 2.2 + float(k) * 0.16,
					1500.0 - float(k) * 90.0,
					1050.0 - float(k) * 70.0, 0.11, 0.05)
			_eco(amostras, 0.13, 0.14)
			return _fechar_evento(amostras, 0.45))


## Cachorro perto (quintal/rua embaixo): latido presente,
## sininho da coleira e patas arrastando entre latidos.
static func cachorro_perto(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("cachorro_perto_%d" % var_n,
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("cachorro_perto", var_n)
			var amostras := _novo(3.2)
			_somar_latido(amostras, 0.15, 0.34, 210.0, 0.15, rng)
			_somar_latido(amostras, 0.75, 0.30, 225.0, 0.15, rng)
			_somar_latido(amostras, 1.9, 0.26, 200.0, 0.25, rng)
			for k: int in 6:
				_ping(amostras, 0.4 + float(k) * 0.32
					+ rng.randf_range(0.0, 0.08),
					rng.randf_range(3200.0, 4200.0), 0.02, 90.0)
			_ruido_filtrado(amostras, 1.15, 0.5, 0.035, 0.25,
				30300 + var_n, 0.12)
			return _fechar_evento(amostras, 0.55))


## Sininho de bicicleta passando embaixo: dois toques, corrente
## e pneu no asfalto sumindo.
static func sininho_bicicleta(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("sininho_bicicleta_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(3.0)
			_ping(amostras, 0.35, 2630.0, 0.09, 38.0)
			_ping(amostras, 0.62, 2630.0, 0.08, 38.0)
			_ping(amostras, 1.7, 2480.0, 0.05, 42.0)
			var estado: int = 30400 + var_n * 389
			var suave: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				var u: float = t / 3.0
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				suave = lerpf(suave, branco, 0.3)
				var env: float = pow(sin(PI * clampf(u, 0.0, 1.0)),
					1.2)
				# Corrente: cliques ritmados sob o chiado do pneu.
				var clique: float = pow(maxf(sin(TAU * 7.0 * t),
					0.0), 8.0)
				amostras[i] += env * (0.035 * suave
					+ 0.03 * clique * branco)
			return _fechar_evento(amostras, 0.4))


## Vizinhos conversando na janela ao lado: duas vozes abafadas
## alternando turnos (uma fala, a outra responde, risada no
## meio) — ritmo de conversa, zero palavra inteligivel.
static func conversa_vizinhos(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("conversa_vizinhos_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(7.0)
			var vozes: Array = [[118.0, 0.0, 2.6], [186.0, 2.9, 1.7],
				[118.0, 4.9, 1.9]]
			for voz: Array in vozes:
				var trecho := _novo(float(voz[2]) + 0.3)
				_somar_voz_abafada(trecho, 0.16, 0.045,
					float(voz[1]) * 1.7 + float(var_n),
					float(voz[0]), 4.2)
				var inicio: int = int(float(voz[1]) * float(TAXA))
				for j: int in trecho.size():
					var i: int = inicio + j
					if i >= amostras.size():
						break
					var u: float = float(j) / float(trecho.size())
					amostras[i] += trecho[j] * sin(PI * clampf(
						u, 0.0, 1.0))
			_chirp_papagaio(amostras, 4.55, 1250.0, 900.0, 0.14, 0.04)
			_chirp_papagaio(amostras, 4.72, 1180.0, 860.0, 0.12, 0.035)
			_eco(amostras, 0.12, 0.12)
			return _fechar_evento(amostras, 0.42))


## Torcida de futebol na TV do vizinho: murmuro que incha,
## grito coletivo e apito longe — noite de jogo no bairro.
static func torcida_longe(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("torcida_longe_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(6.0)
			var estado: int = 30500 + var_n * 271
			var grave: float = 0.0
			var medio: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				grave = lerpf(grave, branco, 0.03)
				medio = lerpf(medio, branco, 0.14)
				# Murmuro base + inchaco do lance (2,2-4,2 s).
				var inchaco: float = 0.45 + 0.85 * exp(
					-pow((t - 3.2) / 0.85, 2.0))
				amostras[i] = inchaco * (0.13 * grave
					+ 0.05 * medio) * minf(t * 1.5, 1.0) \
					* minf((6.0 - t) * 1.2, 1.0)
			# Apito do juiz, longe e abafado.
			for apito: Array in [[1.4, 0.35], [4.6, 0.22]]:
				var inicio: int = int(float(apito[0]) * float(TAXA))
				var total: int = int(float(apito[1]) * float(TAXA))
				for j: int in total:
					var u: float = float(j) / float(total)
					amostras[inicio + j] += 0.03 * sin(PI * u) \
						* sin(TAU * 2200.0 * float(j) / float(TAXA)
							+ 2.4 * sin(TAU * 28.0
								* float(j) / float(TAXA)))
			return _fechar_evento(amostras, 0.42))


## Onibus ao longe: diesel grave, freio de ar (chiado longo) e
## porta pneumatica abrindo/fechando.
static func onibus_longe(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("onibus_longe_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(5.2)
			var fase: float = 0.0
			var suave: float = 0.0
			var estado: int = 30600 + var_n * 557
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				var u: float = clampf(t / 3.0, 0.0, 1.0)
				var giro: float = lerpf(52.0, 30.0, u)
				fase += TAU * giro / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				suave = lerpf(suave, branco, 0.07)
				var env: float = minf(t * 2.0, 1.0) \
					* (1.0 - 0.55 * smoothstep(3.4, 5.0, t))
				amostras[i] += env * (0.13 * sin(fase)
					+ 0.06 * sin(fase * 2.0) + 0.07 * suave)
			# Freio de ar: chiado que esvazia.
			_ruido_filtrado(amostras, 2.7, 0.9, 0.06, 0.55,
				30610 + var_n, 0.05)
			# Porta pneumatica: sopro + batida de borracha.
			_ruido_filtrado(amostras, 3.8, 0.45, 0.045, 0.4,
				30620 + var_n, 0.08)
			_corpo_grave(amostras, 4.3, 66.0, 0.14, 18.0)
			_eco(amostras, 0.17, 0.15)
			return _fechar_evento(amostras, 0.45))


## Loop da rua a noite (emissor "rua_noite"): transito de fundo,
## voz longe de vez em quando, grilos fracos e folha ao vento.
static func rua_noite_loop() -> AudioStreamWAV:
	return _cacheado("rua_noite_loop_24he", func() -> AudioStreamWAV:
		var amostras := _novo(14.8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 30700
		_somar_transito_longe(amostras, 0.10, 1.3, rng)
		_somar_cama_vento(amostras, 0.05, 0.5, 0.7, rng)
		# Cama constante de rua (rumble grave sem inchaco): os
		# swells comecam baixos e a cabeca do loop era um buraco
		# audivel a cada emenda (cabeca/meio 0,38-0,50).
		var rumble: float = 0.0
		for i_r: int in amostras.size():
			rumble = lerpf(rumble,
				rng.randf() * 2.0 - 1.0, 0.015)
			amostras[i_r] += rumble * 0.055
		var trecho := _novo(3.4)
		_somar_voz_abafada(trecho, 0.10, 0.035, 4.1, 126.0, 4.0)
		var inicio: int = int(6.0 * float(TAXA))
		for j: int in trecho.size():
			var u: float = float(j) / float(trecho.size())
			amostras[inicio + j] += trecho[j] * sin(PI * u)
		var fase_g: float = 0.0
		for i: int in amostras.size():
			var t: float = float(i) / float(TAXA)
			fase_g += TAU * 4300.0 / float(TAXA)
			var pulso: float = pow(maxf(sin(TAU * 11.0 * t), 0.0),
				3.0)
			amostras[i] += 0.012 * pulso * sin(fase_g) \
				* (0.6 + 0.4 * sin(TAU * 0.09 * t))
		var fechado: PackedFloat32Array = _fechar_loop(amostras, 1.4, true)
		_normalizar_rms(fechado, 0.038, 0.45)
		return _wav(fechado, true))


## Loop da arvore da rua (emissor "arvore_rua"): copa ao vento
## com rajadas, galho rangendo de vez em quando, grilo perto.
static func arvore_rua_loop() -> AudioStreamWAV:
	return _cacheado("arvore_rua_loop_24h", func() -> AudioStreamWAV:
		var amostras := _novo(12.8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 30800
		_somar_cama_vento(amostras, 0.11, 0.95, 2.2, rng)
		_somar_rangido(amostras, 4.2, 1.4, 0.05, 190.0, rng)
		_somar_rangido(amostras, 9.6, 1.1, 0.04, 160.0, rng)
		var fase_g: float = 0.0
		for i: int in amostras.size():
			var t: float = float(i) / float(TAXA)
			fase_g += TAU * 4700.0 / float(TAXA)
			var pulso: float = pow(maxf(sin(TAU * 12.5 * t + 1.0),
				0.0), 3.0)
			amostras[i] += 0.016 * pulso * sin(fase_g)
		var fechado: PackedFloat32Array = _fechar_loop(amostras, 1.2, true)
		_normalizar_rms(fechado, 0.04, 0.45)
		return _wav(fechado, true))


# --------------------------- onda 500: casa a noite por comodo
## Loop de ambiente noturno por comodo da casa maior: cada
## comodo tem assinatura propria (geladeira/gota na cozinha,
## ventilador/rua abafada no quarto, eco de azulejo no banheiro,
## zumbido de lampada na garagem, vento/grilos/rua na sacada).
## Viram emissores localizados "cozinha_noite" etc. (bus
## Interior + oclusao, menos sacada que e exterior).
## API: Audio.ambiente_comodo_noite("cozinha")
##      Audio.criar_emissor_localizado("cozinha_noite", pos)
const COMODOS_NOITE: Array[String] = ["cozinha", "quarto",
	"banheiro", "garagem", "sacada"]


static func ambiente_comodo_noite(comodo: String) -> AudioStreamWAV:
	var comodo_n: String = comodo.to_lower()
	if comodo_n not in COMODOS_NOITE:
		comodo_n = "quarto"
	return _cacheado("comodo_noite_" + comodo_n + "_24h",
		func() -> AudioStreamWAV:
			return _ambiente_comodo_noite_impl(comodo_n))


static func _ambiente_comodo_noite_impl(comodo: String) \
		-> AudioStreamWAV:
	var dur: float = 12.0
	var fade: float = 1.2
	var amostras := _novo(dur + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente("comodo_noite", comodo.length() * 17)
	match comodo:
		"cozinha":
			# Geladeira em ciclo + torneira pingando na pia +
			# relogio da sala ao fundo.
			_somar_geladeira(amostras, 0.15, 13.2, 1.0, rng)
			var quando: float = 1.3
			while quando < dur + fade - 0.4:
				_somar_gota(amostras, quando,
					rng.randf_range(0.05, 0.09),
					rng.randf_range(900.0, 1300.0))
				quando += rng.randf_range(1.6, 3.4)
			_somar_relogio(amostras, 0.05, 0.4)
		"quarto":
			# Ventilador + rua abafada pela janela fechada +
			# grilo do quintal vazando.
			_somar_ventilador(amostras, 0.16, rng)
			_somar_transito_longe(amostras, 0.05, 2.6, rng)
			var fase_g: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				fase_g += TAU * 4400.0 / float(TAXA)
				var pulso: float = pow(maxf(
					sin(TAU * 10.5 * t + 0.5), 0.0), 3.0)
				amostras[i] += 0.008 * pulso * sin(fase_g)
		"banheiro":
			# Gota com eco de azulejo + cano estalando +
			# exaustor grave continuo.
			var quando2: float = 0.8
			while quando2 < dur + fade - 0.4:
				_somar_gota(amostras, quando2, 0.11,
					rng.randf_range(1200.0, 1600.0))
				quando2 += rng.randf_range(1.1, 2.2)
			_eco_sala(amostras, 0.045, 0.42)
			var estado: int = 40100
			var suave: float = 0.0
			for i: int in amostras.size():
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				suave = lerpf(suave,
					float(estado) / 1073741824.0 - 1.0, 0.05)
				amostras[i] += suave * 0.045
			for k: int in 3:
				_ping(amostras, 2.4 + float(k) * 3.7,
					rng.randf_range(480.0, 640.0), 0.025, 34.0)
		"garagem":
			# Lampada fluorescente zumbindo + rua abafada pelo
			# portao + metal esfriando (ping grave ocasional).
			_somar_transito_longe(amostras, 0.06, 0.9, rng)
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				var ciclo: float = 0.75 + 0.25 * sin(
					TAU * 0.13 * t)
				amostras[i] += ciclo * (0.020 * sin(TAU * 120.0 * t)
					+ 0.008 * sin(TAU * 240.0 * t))
			for k: int in 4:
				_ping(amostras, 1.8 + float(k) * 2.9
					+ rng.randf_range(0.0, 0.6),
					rng.randf_range(300.0, 420.0), 0.02, 26.0)
			_eco_sala(amostras, 0.07, 0.3)
		_:  # sacada: vento, grilos e a rua viva de cima
			_somar_cama_vento(amostras, 0.08, 0.7, 1.9, rng)
			_somar_transito_longe(amostras, 0.07, 3.4, rng)
			var fase_g2: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				fase_g2 += TAU * 4550.0 / float(TAXA)
				var pulso2: float = pow(maxf(
					sin(TAU * 11.5 * t + 2.0), 0.0), 3.0)
				amostras[i] += 0.018 * pulso2 * sin(fase_g2)
			var trecho := _novo(2.8)
			_somar_voz_abafada(trecho, 0.09, 0.04, 1.2, 132.0, 4.1)
			var inicio: int = int(7.5 * float(TAXA))
			for j: int in trecho.size():
				var u: float = float(j) / float(trecho.size())
				amostras[inicio + j] += trecho[j] * sin(PI * u)
	var fechado: PackedFloat32Array = _fechar_loop(amostras, fade, true)
	_normalizar_rms(fechado, 0.036, 0.45)
	return _wav(fechado, true)


# --------------------------- onda 500: inspecao extra + TV/radio
## Micro-sons de inspecao alem de pegar/girar/devolver:
## foto_album (virar pagina), tocar_quadro (vidro+moldura),
## corda_solta_violao (corda desafinada ao encostar),
## grade_papagaio (bico na grade + asa).
static func inspecao_extra(tipo: String,
		variacao: int = 0) -> AudioStreamWAV:
	var tipo_n: String = tipo.to_lower()
	if tipo_n not in ["foto_album", "tocar_quadro",
			"corda_solta_violao", "grade_papagaio"]:
		tipo_n = "foto_album"
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("inspecao_extra_%s_%d" % [tipo_n, var_n],
		func() -> AudioStreamWAV:
			var rng := RandomNumberGenerator.new()
			rng.seed = _semente("insp_extra" + tipo_n, var_n)
			var amostras := _novo(1.2)
			match tipo_n:
				"foto_album":
					# Pagina virando: papel + plastico da foto.
					_ruido_filtrado(amostras, 0.0, 0.55, 0.13,
						0.5, 50100 + var_n, 0.18)
					_ruido_filtrado(amostras, 0.3, 0.4, 0.08,
						0.65, 50110 + var_n, 0.15)
					_corpo_grave(amostras, 0.62, 180.0, 0.09, 22.0)
				"tocar_quadro":
					# Dedo no vidro, depois na moldura de madeira.
					_ping(amostras, 0.05, 2350.0, 0.06, 58.0)
					_ruido_filtrado(amostras, 0.3, 0.25, 0.03,
						0.35, 50120 + var_n, 0.08)
					_corpo_grave(amostras, 0.55, 150.0, 0.12, 18.0)
					_ping(amostras, 0.56, 640.0, 0.03, 44.0)
				"corda_solta_violao":
					# Corda desafinada vibrando ao encostar no
					# violao encostado (pitch escorrega).
					var fase: float = 0.0
					for i: int in amostras.size():
						var t: float = float(i) / float(TAXA)
						var freq: float = 196.0 \
							* (1.0 - 0.06 * t) \
							* (1.0 + 0.01 * sin(TAU * 6.0 * t))
						fase += TAU * freq / float(TAXA)
						amostras[i] = 0.16 * exp(-t * 2.6) \
							* minf(t * 80.0, 1.0) \
							* (sin(fase) + 0.4 * sin(fase * 2.0)
								+ 0.15 * sin(fase * 3.02))
					_corpo_grave(amostras, 0.0, 104.0, 0.07, 9.0)
				_:  # grade_papagaio
					for k: int in 3:
						_ping(amostras, float(k) * 0.22
							+ rng.randf_range(0.0, 0.05),
							rng.randf_range(1900.0, 2600.0),
							0.05, 70.0)
					_ruido_filtrado(amostras, 0.55, 0.4, 0.06,
						0.45, 50130 + var_n, 0.1)
					_chirp_papagaio(amostras, 0.7, 1400.0,
						1050.0, 0.16, 0.07)
			return _finalizar(amostras))


## TV ligando: clique, estatica curta e o jornal entra abafado.
static func tv_ligar() -> AudioStreamWAV:
	return _cacheado("tv_ligar_500", func() -> AudioStreamWAV:
		var amostras := _novo(2.2)
		_ping(amostras, 0.0, 900.0, 0.08, 90.0)
		_ruido_filtrado(amostras, 0.08, 0.45, 0.09, 0.8, 50200,
			0.03)
		var trecho := _novo(1.6)
		_somar_voz_tv(trecho, 0.17, 0.15, 0.4)
		var inicio: int = int(0.55 * float(TAXA))
		for j: int in trecho.size():
			var i: int = inicio + j
			if i >= amostras.size():
				break
			amostras[i] += trecho[j] * minf(float(j)
				/ float(TAXA) * 2.5, 1.0)
		return _finalizar(amostras))


## TV desligando: clique, colapso de pitch do tubo e silencio.
static func tv_desligar() -> AudioStreamWAV:
	return _cacheado("tv_desligar_500", func() -> AudioStreamWAV:
		var amostras := _novo(1.1)
		_ping(amostras, 0.0, 760.0, 0.09, 95.0)
		var fase: float = 0.0
		for i: int in amostras.size():
			var t: float = float(i) / float(TAXA)
			if t < 0.55:
				var freq: float = 520.0 * exp(-t * 7.0) + 60.0
				fase += TAU * freq / float(TAXA)
				amostras[i] += 0.09 * exp(-t * 6.0) * sin(fase)
		_ruido_filtrado(amostras, 0.02, 0.18, 0.05, 0.7, 50210,
			0.01)
		return _finalizar(amostras))


## Trocar de canal: burst de estatica + vinheta do canal novo.
static func tv_trocar_canal(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("tv_trocar_canal_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(1.6)
			_ruido_filtrado(amostras, 0.0, 0.32, 0.11, 0.85,
				50220 + var_n, 0.015)
			var notas: Array = [[523.0, 0.42], [659.0, 0.62],
				[784.0, 0.82]]
			for nota: Array in notas:
				_ping(amostras, float(nota[1]), float(nota[0]),
					0.05, 16.0)
			var trecho := _novo(0.7)
			_somar_voz_tv(trecho, 0.14, 0.14, 2.1 + float(var_n))
			var inicio: int = int(0.95 * float(TAXA))
			for j: int in trecho.size():
				var i: int = inicio + j
				if i >= amostras.size():
					break
				amostras[i] += trecho[j] * minf(float(j)
					/ float(TAXA) * 4.0, 1.0)
			return _finalizar(amostras))


## Sintonizar o radio: chiado varrendo, fragmentos de musica e
## voz passando e a estacao pousando no fim.
static func radio_sintonizar(variacao: int = 0) -> AudioStreamWAV:
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("radio_sintonizar_%d" % var_n,
		func() -> AudioStreamWAV:
			var amostras := _novo(3.4)
			var estado: int = 50300 + var_n * 733
			var suave: float = 0.0
			for i: int in amostras.size():
				var t: float = float(i) / float(TAXA)
				estado = (estado * 1103515245 + 12345) & 0x7fffffff
				var branco: float = float(estado) / 1073741824.0 - 1.0
				# Chiado que abre e fecha conforme varre.
				var alfa: float = 0.25 + 0.55 * absf(sin(
					TAU * 0.55 * t))
				suave = lerpf(suave, branco, alfa)
				var env: float = minf(t * 4.0, 1.0) \
					* (1.0 - 0.75 * smoothstep(2.7, 3.3, t))
				amostras[i] += suave * 0.07 * env
			# Fragmento de musica passando (0,9 s) e de voz (1,9 s).
			for nota: Array in [[440.0, 0.9], [554.0, 1.12],
					[659.0, 1.34]]:
				_ping(amostras, float(nota[1]), float(nota[0]),
					0.045, 14.0)
			var trecho := _novo(0.8)
			_somar_voz_abafada(trecho, 0.15, 0.09, 0.8, 140.0, 4.6)
			var inicio: int = int(1.9 * float(TAXA))
			for j: int in trecho.size():
				var u: float = float(j) / float(trecho.size())
				amostras[inicio + j] += trecho[j] * sin(PI * u)
			# Estacao pousa: vinheta limpa no fim.
			_ping(amostras, 2.85, 880.0, 0.05, 12.0)
			_ping(amostras, 3.05, 1174.0, 0.045, 12.0)
			return _finalizar(amostras))


# --------------------------- onda 500: ducking por prioridade
## Mix por prioridade: voz (3) > inspecao (2) > trilha (1) >
## ambiente (0). Quem esta ativo abaixa quem esta abaixo, com
## ataque rapido e retorno lento por fonte. Fontes podem ser
## players (volume_db ajustado) ou so ganhos consultaveis.
## Uso: var mix = Audio.criar_duck_prioridades(); add_child(mix)
##      mix.registrar("trilha", 1, player_trilha, -14.0)
##      mix.definir_ativo("voz", true)
static func criar_duck_prioridades() -> Node:
	var controlador := DuckPrioridades.new()
	controlador.name = "DuckPrioridades"
	controlador._audio = load("res://scripts/audio_sintetico.gd")
	return controlador


class DuckPrioridades extends Node:
	var _audio: GDScript
	var escritas_ativo_duck: int = 0  # QA perf onda 16
	# nome -> {prioridade, ativo, ganho, player, db_base}
	var _fontes: Dictionary = {}

	func registrar(nome: String, prioridade: int,
			player: AudioStreamPlayer = null,
			db_base: float = 0.0) -> void:
		_fontes[nome] = {"prioridade": prioridade, "ativo": false,
			"ganho": 1.0, "player": player, "db_base": db_base}
		set_process(true)

	func definir_ativo(nome: String, ativo: bool) -> void:
		if nome not in _fontes:
			registrar(nome, 0)
		# Perf (onda 16): ativo assentado nao acorda o
		# controlador (chamada por frame do gameplay).
		if bool(_fontes[nome]["ativo"]) == ativo \
				and escritas_ativo_duck > 0:
			return
		escritas_ativo_duck += 1
		_fontes[nome]["ativo"] = ativo
		set_process(true)

	func ganho_de(nome: String) -> float:
		if nome not in _fontes:
			return 1.0
		return float(_fontes[nome]["ganho"])

	func estado() -> Dictionary:
		var saida: Dictionary = {}
		for nome: String in _fontes:
			saida[nome] = {"prioridade": _fontes[nome]["prioridade"],
				"ativo": _fontes[nome]["ativo"],
				"ganho": _fontes[nome]["ganho"]}
		return saida

	func _alvo_de(nome: String) -> float:
		var minha: int = int(_fontes[nome]["prioridade"])
		var alvo: float = 1.0
		for outro: String in _fontes:
			if outro == nome or not bool(_fontes[outro]["ativo"]):
				continue
			var diferenca: int = int(
				_fontes[outro]["prioridade"]) - minha
			if diferenca > 0:
				# Cada nivel acima abaixa ~7 dB (fator 0,45).
				alvo = minf(alvo, pow(0.45, float(diferenca)))
		return alvo

	func _process(delta: float) -> void:
		# 24h: maior prioridade ativa 1x por tick (antes _alvo_de
		# era O(n^2) com Dictionary por fonte por frame) e
		# volume_db so em quem realmente moveu.
		var maior_ativa: int = -100
		for nome_a: String in _fontes:
			var fonte_a: Dictionary = _fontes[nome_a]
			if bool(fonte_a["ativo"]):
				maior_ativa = maxi(maior_ativa,
					int(fonte_a["prioridade"]))
		var movendo: bool = false
		for nome: String in _fontes:
			var fonte: Dictionary = _fontes[nome]
			var diferenca: int = maior_ativa \
				- int(fonte["prioridade"])
			var alvo: float = pow(0.45, float(diferenca)) \
				if diferenca > 0 else 1.0
			var ganho: float = float(fonte["ganho"])
			if ganho == alvo:
				continue
			movendo = true
			# Ataque ~70 ms, retorno ~900 ms.
			var velocidade: float = delta / 0.07 \
				if alvo < ganho else delta / 0.9
			ganho = move_toward(ganho, alvo, velocidade)
			fonte["ganho"] = ganho
			var player: AudioStreamPlayer = fonte["player"]
			if player != null and is_instance_valid(player):
				player.volume_db = float(fonte["db_base"]) \
					+ linear_to_db(maxf(ganho, 0.0001))
		if not movendo:
			set_process(false)


## Pre-aquece o pacote da onda 500 (trilha, rua, comodos,
## inspecao extra, TV/radio) no carregamento da casa a noite.
static func preaquecer_500_voz() -> int:
	var prontos: int = 0
	# Sem "completa": o controlador cruza violao+piano; renderizar
	# a soma tambem era +0,9 MB e segundos de sintese a toa.
	for camada: String in ["violao", "piano"]:
		if trilha_noite_cafe(camada) != null:
			prontos += 1
	for tipo: String in ["saudade", "tensao"]:
		if stinger_noite(tipo) != null:
			prontos += 1
	if violao_harmonico(0.0) != null:
		prontos += 1
	if violao_abafado(0) != null:
		prontos += 1
	for acao: String in ["pegar", "pousar", "colher"]:
		if cafe_som(acao, 0) != null:
			prontos += 1
	if cafe_sorver(0) != null:
		prontos += 1
	if moto_passando_longe(0) != null:
		prontos += 1
	if carro_freando_longe(0) != null:
		prontos += 1
	if criancas_sacada(0) != null:
		prontos += 1
	if cachorro_perto(0) != null:
		prontos += 1
	if sininho_bicicleta(0) != null:
		prontos += 1
	if conversa_vizinhos(0) != null:
		prontos += 1
	if torcida_longe(0) != null:
		prontos += 1
	if onibus_longe(0) != null:
		prontos += 1
	if rua_noite_loop() != null:
		prontos += 1
	if arvore_rua_loop() != null:
		prontos += 1
	for comodo: String in COMODOS_NOITE:
		if ambiente_comodo_noite(comodo) != null:
			prontos += 1
	for tipo2: String in ["foto_album", "tocar_quadro",
			"corda_solta_violao", "grade_papagaio"]:
		if inspecao_extra(tipo2, 0) != null:
			prontos += 1
	if tv_ligar() != null:
		prontos += 1
	if tv_desligar() != null:
		prontos += 1
	if tv_trocar_canal(0) != null:
		prontos += 1
	if radio_sintonizar(0) != null:
		prontos += 1
	return prontos
