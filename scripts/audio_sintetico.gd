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

const TAXA: int = 22050

const VERSAO_CACHE_DISCO: int = 1
const PASTA_CACHE_DISCO: String = "user://cache_audio"
## Teto do cache em disco. O catálogo antigo somava ~10MB; a cidade
## viva (8 loops de era/área + 13 eventos distantes) acrescenta ~6MB.
## 18MB nunca poda som legítimo, só segura arquivo obsoleto/órfão. Ao
## passar do teto, poda os mais antigos, sons de movimento primeiro
## (ressintetizam barato), até voltar a 90% do teto.
const TETO_CACHE_DISCO: int = 18 * 1024 * 1024
## Abaixo disso sintetizar é mais barato que abrir arquivo (o clique
## de UI tem 3KB e custa ~0,4ms): não vai pro disco.
const MINIMO_CACHE_DISCO: int = 8192
const _MAGIA_CACHE: String = "CZAU"
const _CABECALHO_CACHE: int = 48  # bytes fixos antes da chave + PCM

static var _cache: Dictionary = {}
static var _disco_bytes: int = -1  # -1 = ainda não escaneado nesta sessão
static var _disco_ok: bool = true  # false desliga o disco na sessão (sem spam de erro)
static var _pasta_pronta: bool = false


static func _cacheado(chave: String, fabrica: Callable) -> AudioStreamWAV:
	if _cache.has(chave):
		return _cache[chave] as AudioStreamWAV
	var stream: AudioStreamWAV = _ler_disco(chave)
	if stream == null:
		stream = fabrica.call()
		_gravar_disco(chave, stream)
	# Teto de cache: sons de movimento (passo_/esc_) são curtos e podem
	# ser ressintetizados; os longos (violino, ambientes) nunca saem,
	# ressintetizar 37s de violino no meio do jogo seria um engasgo.
	if _cache.size() >= 160:
		for antiga: String in _cache.keys():
			if antiga.begins_with("passo_") or antiga.begins_with("esc_"):
				_cache.erase(antiga)
				break
	_cache[chave] = stream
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
static func _fechar_loop(amostras: PackedFloat32Array, fade_s: float) -> PackedFloat32Array:
	var fade_n: int = int(fade_s * float(TAXA))
	var n: int = amostras.size() - fade_n
	var saida := PackedFloat32Array()
	saida.resize(n)
	for i: int in n:
		saida[i] = amostras[i]
	for i: int in fade_n:
		var peso: float = float(i) / float(fade_n)
		saida[i] = amostras[i] * peso + amostras[n + i] * (1.0 - peso)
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
	return _cacheado("vento", _vento_impl)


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
	return _cacheado("grilos", _grilos_impl)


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
	return _cacheado("tv_noticias", _tv_noticias_impl)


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
	return _cacheado("ambiente_sala", _ambiente_sala_impl)


static func _ambiente_sala_impl() -> AudioStreamWAV:
	# Noite na sala: ventilador, TV num programa qualquer (abafada) e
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
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		# Grilos: tremolo agudo bem baixinho, com pausas.
		var janela: float = clampf(sin(TAU * 0.14 * t + 1.0) * 2.2, 0.0, 1.0)
		var pulso: float = maxf(sin(TAU * 13.0 * t), 0.0)
		amostras[i] += 0.007 * janela * pulso * sin(TAU * 4300.0 * t)
	return _wav(_fechar_loop(amostras, fade), true)


static func jantar() -> AudioStreamWAV:
	return _cacheado("jantar", _jantar_impl)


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
	return _cacheado("tensao_baixa", _tensao_baixa_impl)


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
	return _cacheado("apagao_zumbido", _apagao_zumbido_impl)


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
	return _cacheado("passaros_manha", _passaros_manha_impl)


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
	return _cacheado("aviao_distante", _aviao_distante_impl)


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
	return _cacheado("risada_suave", _risada_suave_impl)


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
	return _cacheado("celular_vibra", _celular_vibra_impl)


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
	return _cacheado("celular_notificacao", _celular_notificacao_impl)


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
	return _cacheado("passos_casa", _passos_casa_impl)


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
	return _cacheado("chiado_radio", _chiado_radio_impl)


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
	return _cacheado("radio_fragmento", _radio_fragmento_impl)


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
## metal, piso (cerâmica/tapete de casa) e vegetacao. Qualquer outra
## cai em concreto. `variacao` 0..2 alterna o grão pra não repetir o
## mesmo passo em loop; tudo cacheado (repetir não ressintetiza).
const SUPERFICIES: Array[String] = ["asfalto", "concreto", "entulho",
	"terra", "madeira", "metal", "piso", "vegetacao"]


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
		"entulho", "terra", "vegetacao":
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
static func passo_superficie(superficie: String, variacao: int = 0) -> AudioStreamWAV:
	var sup: String = _normalizar_superficie(superficie)
	var var_n: int = clampi(variacao, 0, 2)
	return _cacheado("passo_%s_%d" % [sup, var_n],
		func() -> AudioStreamWAV: return _passo_superficie_impl(sup, var_n))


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
		"piso":  # cerâmica de casa/mercado: toque claro e curto
			_somar_impacto(amostras, 0.0, 0.22, 130.0, 44.0, 0.55, rng)
			_ping(amostras, 0.0, rng.randf_range(1500.0, 1900.0), 0.018, 60.0)
		"vegetacao":  # grama/mato: quase só arrasto
			_somar_impacto(amostras, 0.0, 0.13, 60.0, 18.0, 0.1, rng)
			_somar_arrasto(amostras, 0.0, 0.2, 0.10, 0.08, rng)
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
	return _cacheado("esc_%s_%s_%s_%d" % [tipo_n, evento_n, grupo, var_n],
		func() -> AudioStreamWAV:
			return _escalada_som_impl(tipo_n, evento_n, grupo, var_n))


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
	return _cacheado("clique", _clique_impl)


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
	return _cacheado("interagir_pegar", _interagir_pegar_impl)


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


## Golpe de faca no ar: whoosh curto descendente (silencioso por design).
static func faca_golpe() -> AudioStreamWAV:
	return _cacheado("faca_golpe", _faca_golpe_impl)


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
	return _cacheado("recarga_arma", _recarga_arma_impl)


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
	return _cacheado("contaminado_ataque", _contaminado_ataque_impl)


static func _contaminado_ataque_impl() -> AudioStreamWAV:
	var amostras := _novo(0.75)
	_ruido_filtrado(amostras, 0.0, 0.4, 0.20, 0.14, 5001, 0.15)
	_ruido_filtrado(amostras, 0.42, 0.22, 0.26, 0.5, 5002, 0.02)
	_corpo_grave(amostras, 0.5, 74.0, 0.2, 11.0)
	return _finalizar(amostras)


## Contaminado ferido recuando: dor abafada, respiração quebrada.
static func contaminado_ferido() -> AudioStreamWAV:
	return _cacheado("contaminado_ferido", _contaminado_ferido_impl)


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
	return _cacheado("dano_marley", _dano_marley_impl)


static func _dano_marley_impl() -> AudioStreamWAV:
	var amostras := _novo(0.8)
	_ruido_filtrado(amostras, 0.0, 0.16, 0.30, 0.3, 5201, 0.008)
	_ruido_filtrado(amostras, 0.22, 0.13, 0.22, 0.24, 5202, 0.006)
	_ruido_filtrado(amostras, 0.45, 0.3, 0.10, 0.12, 5203, 0.06)
	return _finalizar(amostras)


## Clique da lanterna de peito (liga/desliga, mesmo som).
static func lanterna_clique() -> AudioStreamWAV:
	return _cacheado("lanterna_clique", _lanterna_clique_impl)


static func _lanterna_clique_impl() -> AudioStreamWAV:
	var amostras := _novo(0.14)
	_ping(amostras, 0.0, 3200.0, 0.10, 80.0)
	_ruido_filtrado(amostras, 0.0, 0.03, 0.14, 0.8, 5301, 0.001)
	_ping(amostras, 0.055, 2100.0, 0.08, 70.0)
	return _finalizar(amostras)


## Checkpoint salvo: harmônico de corda discreto (ré, mesma família do
## violino do menu) — confirma sem virar fanfarra de videogame.
static func nota_checkpoint() -> AudioStreamWAV:
	return _cacheado("nota_checkpoint", _nota_checkpoint_impl)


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
		nota_checkpoint()]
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


# ------------------------------------- mapa era/área + pré-aquecimento
## Áreas reconhecidas. Combinações sem loop próprio caem na mais
## próxima (mercado antes = rua; canal antes = quadra; praça antes =
## quadra, depois = rua — o menu mantém vento+grilos próprios).
const AREAS_AMBIENTE: Array[String] = ["casa", "rua", "quadra",
	"mercado", "canal", "praca"]


static func normalizar_area_ambiente(antes: bool, area: String) -> String:
	var a: String = area.to_lower()
	if antes:
		match a:
			"casa", "rua", "quadra":
				return a
			"praca", "canal":
				return "quadra"
			_:
				return "rua"
	match a:
		"casa", "rua", "quadra", "mercado", "canal":
			return a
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
		_:
			return _cacheado("amb_antes_rua", _base_antes_rua)


## Volume recomendado da base (o RMS já vem normalizado por era;
## aqui é só o lugar dela na mixagem, abaixo do diálogo).
static func volume_ambiente_db(antes: bool, area: String) -> float:
	match chave_ambiente(antes, area):
		"amb_antes_casa":
			return -21.0
		"amb_antes_quadra":
			return -16.5
		"amb_depois_casa":
			return -20.0
		"amb_depois_mercado":
			return -16.0
		"amb_depois_canal":
			return -17.0
		"amb_depois_quadra":
			return -15.5
		"amb_depois_rua":
			return -15.0
		_:
			return -16.0


## Eventos agendáveis da era/área:
## [nome, espera_min_s, espera_max_s, volume_db]. Na era depois os
## intervalos são longos de propósito — o silêncio entre eventos é
## parte do desenho, não falta de som.
static func eventos_ambiente(antes: bool, area: String) -> Array:
	match chave_ambiente(antes, area):
		"amb_antes_casa":
			return [["passaro_perto", 14.0, 28.0, -24.0],
				["cachorro_longe", 25.0, 55.0, -23.0],
				["carro_passando_longe", 22.0, 48.0, -23.0]]
		"amb_antes_quadra":
			return [["passaro_perto", 7.0, 15.0, -20.0],
				["criancas_longe", 12.0, 26.0, -20.0],
				["cachorro_longe", 20.0, 45.0, -21.0],
				["bicicleta_longe", 28.0, 55.0, -22.0]]
		"amb_depois_casa":
			return [["rangido_estrutura", 18.0, 40.0, -21.0],
				["escombro_caindo", 35.0, 70.0, -24.0]]
		"amb_depois_mercado":
			return [["chapa_solta", 16.0, 34.0, -20.0],
				["rangido_estrutura", 22.0, 48.0, -21.0],
				["escombro_caindo", 26.0, 55.0, -22.0],
				["passaro_ocasional", 35.0, 70.0, -25.0]]
		"amb_depois_canal":
			return [["passaro_ocasional", 20.0, 45.0, -22.0],
				["rangido_estrutura", 30.0, 60.0, -23.0]]
		"amb_depois_quadra":
			return [["rangido_estrutura", 14.0, 30.0, -20.0],
				["passaro_ocasional", 22.0, 50.0, -23.0],
				["chapa_solta", 28.0, 55.0, -22.0]]
		"amb_depois_rua":
			return [["rangido_estrutura", 15.0, 36.0, -20.0],
				["passaro_ocasional", 24.0, 55.0, -23.0],
				["chapa_solta", 20.0, 45.0, -21.0],
				["escombro_caindo", 28.0, 60.0, -22.0]]
		_:
			return [["passaro_perto", 8.0, 18.0, -21.0],
				["cachorro_longe", 16.0, 38.0, -20.0],
				["carro_passando_longe", 13.0, 30.0, -19.0],
				["bicicleta_longe", 34.0, 68.0, -21.0],
				["criancas_longe", 30.0, 58.0, -22.0]]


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


## Enfileira o catálogo inteiro da cidade viva (8 bases + 13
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
	var _intensidade: float = 1.0
	var _master: float = 1.0
	var _silencio: bool = false
	var _silencio_fator: float = 1.0
	var _preaquecer_t: float = 0.0
	var _rng := RandomNumberGenerator.new()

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

	## Ducking sob diálogo/legenda: ataque rápido, volta lenta.
	func definir_dialogo(ativo: bool, reducao_db: float = -7.0) -> void:
		_dialogo = ativo
		_duck_alvo = db_to_linear(reducao_db) if ativo else 1.0

	## Intensidade geral 0..1 (ex.: 0,4 dentro de casa, 1 na rua).
	func definir_intensidade(valor: float) -> void:
		_intensidade = clampf(valor, 0.0, 1.0)

	## Silêncio suave sem desligar o sistema (respiro pré-explosão,
	## corte pra preto). Volta com fade ao desligar.
	func silenciar(ativo: bool) -> void:
		_silencio = ativo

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
	## Retorna false se o pool estiver cheio ou o nome não existir.
	func tocar_evento(nome: String, volume_db: float = -20.0) -> bool:
		if not _pronto:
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
			return true
		return false

	func estado() -> Dictionary:
		var ganho_base: float = 0.0
		var chave_base: String = ""
		for base: Dictionary in _bases:
			if float(base["ganho"]) > ganho_base:
				ganho_base = float(base["ganho"])
				chave_base = String(base["chave"])
		return {"antes": _antes, "area": _area, "tem_alvo": _tem_alvo,
			"pendente": not _pendente.is_empty(), "dialogo": _dialogo,
			"duck": _duck, "silencio": _silencio,
			"chave_base": chave_base, "ganho_base": ganho_base,
			"agenda": _agenda.size()}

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
				_preaquecer_t = 0.22
				_audio.call("preaquecer_ambiente_passo")
		if not _pendente.is_empty() and bool(_audio.call(
				"ambiente_pronto", _antes, _area)):
			var fade: float = float(_pendente.get("fade", 2.8))
			_pendente = {}
			_crossfade_para(fade)
		# Fatores suaves: ducking entra rápido e sai devagar;
		# silêncio fecha em ~0,25s sem clique e reabre devagar.
		var taxa_duck: float = 5.0 if _duck_alvo < _duck else 1.6
		_duck = move_toward(_duck, _duck_alvo, taxa_duck * delta)
		_master = move_toward(_master, _intensidade, 1.8 * delta)
		var alvo_silencio: float = 0.0 if _silencio else 1.0
		var taxa_silencio: float = 4.5 if _silencio else 1.8
		_silencio_fator = move_toward(_silencio_fator, alvo_silencio,
			taxa_silencio * delta)
		var fator: float = _duck * _master * _silencio_fator
		for base: Dictionary in _bases:
			var ganho: float = move_toward(float(base["ganho"]),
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
			var curva: float = sin(clampf(ganho, 0.0, 1.0) * PI * 0.5)
			player.volume_db = float(base["db"]) \
				+ linear_to_db(maxf(curva * fator, 0.0001))
		for slot: Dictionary in _tocando:
			var ganho_ev: float = move_toward(float(slot["ganho"]),
				float(slot["alvo"]), float(slot["velocidade"]) * delta)
			slot["ganho"] = ganho_ev
			var player_ev := slot["player"] as AudioStreamPlayer
			if ganho_ev <= 0.001 and float(slot["alvo"]) <= 0.0:
				if player_ev.playing:
					player_ev.stop()
				slot["chave"] = ""
				continue
			player_ev.volume_db = float(slot["db"]) \
				+ linear_to_db(maxf(ganho_ev * fator, 0.0001))
		if not _tem_alvo or _silencio or _intensidade <= 0.02:
			return
		for item: Dictionary in _agenda:
			item["restante"] = float(item["restante"]) - delta
			if float(item["restante"]) > 0.0:
				continue
			var nome: String = String(item["nome"])
			if _dialogo:
				# Evento não pisa na fala: espera o diálogo acabar.
				item["restante"] = _rng.randf_range(3.0, 6.0)
			elif not bool(_audio.call("evento_ambiente_pronto", nome)):
				_audio.call("preaquecer_ambiente_cidade", _antes, _area)
				item["restante"] = 2.0
			else:
				var variante: String = nome
				if nome in ["cachorro_longe", "carro_passando_longe",
						"passaro_perto", "rangido_estrutura"]:
					variante = "%s_%d" % [nome, _rng.randi_range(0, 1)]
				tocar_evento(variante, float(item["db"]))
				item["restante"] = _rng.randf_range(
					float(item["min"]), float(item["max"]))


## Pool de sons posicionais (AudioStreamPlayer3D): contaminado, tiro,
## impacto e interação soam DE ONDE acontecem, com atenuação inversa e
## teto de distância — longe some, perto assusta. 8 vozes em rodízio,
## sem alocar player por evento (iPhone 13). Quem cria é o gameplay:
##   var sons := Audio.criar_sons_espaciais(); add_child(sons)
##   sons.call("tocar", Audio.contaminado_alerta(), pos, -8.0)
static func criar_sons_espaciais() -> Node3D:
	var pool := SonsEspaciais.new()
	pool.name = "SonsEspaciais"
	return pool


class SonsEspaciais extends Node3D:
	const VOZES: int = 8
	var _players: Array[AudioStreamPlayer3D] = []
	var _proximo: int = 0
	var _tocados: int = 0

	func _ready() -> void:
		for i: int in VOZES:
			var p := AudioStreamPlayer3D.new()
			p.name = "Voz%d" % i
			p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			p.unit_size = 2.2
			p.max_distance = 34.0
			p.max_db = 0.0
			add_child(p)
			_players.append(p)

	## Toca [param stream] na posição do mundo. Retorna false sem stream.
	func tocar(stream: AudioStream, posicao: Vector3,
			volume_db: float = -8.0, alcance_m: float = 34.0) -> bool:
		if stream == null or _players.is_empty():
			return false
		var p: AudioStreamPlayer3D = _players[_proximo]
		_proximo = (_proximo + 1) % _players.size()
		p.global_position = posicao
		p.stream = stream
		p.volume_db = volume_db
		p.max_distance = alcance_m
		p.pitch_scale = randf_range(0.97, 1.03)
		p.play()
		_tocados += 1
		return true

	func parar_todos() -> void:
		for p: AudioStreamPlayer3D in _players:
			p.stop()

	func estado() -> Dictionary:
		var ativos: int = 0
		for p: AudioStreamPlayer3D in _players:
			if p.playing:
				ativos += 1
		return {"vozes": _players.size(), "ativos": ativos,
			"tocados": _tocados}
