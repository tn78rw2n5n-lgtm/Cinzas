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

const TAXA: int = 22050

static var _cache: Dictionary = {}


static func _cacheado(chave: String, fabrica: Callable) -> AudioStreamWAV:
	if _cache.has(chave):
		return _cache[chave] as AudioStreamWAV
	var stream: AudioStreamWAV = fabrica.call()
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
