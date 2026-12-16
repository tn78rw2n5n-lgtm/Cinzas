extends RefCounted
## Áudio 100% sintetizado em código (nenhum arquivo binário no repositório).
## Tema do menu: violino melancólico ORIGINAL (melodia própria em ré menor,
## vibrato + harmônicos + arco suave) sobre colchão de cordas/piano discreto.
## Também: vento, chiado de rádio, passo, som do contaminado e clique de UI.

const TAXA: int = 22050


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


static func _freq(semitons_do_la4: float) -> float:
	return 440.0 * pow(2.0, semitons_do_la4 / 12.0)


static func violino_menu() -> AudioStreamWAV:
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
	# Colchão harmônico discreto: Dm — Bb — F — A (graus graves, troca a cada ~9,4s)
	var acordes: Array = [
		[-19.0, -12.0, -7.0], [-15.0, -8.0, -4.0],
		[-16.0, -9.0, -4.0], [-12.0, -5.0, -1.0],
	]
	var duracao: float = 37.6
	var total: int = int(duracao * float(TAXA))
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var ruido_suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var soma: float = 0.0
		# Violino: fundamental + harmônicos, vibrato que entra depois do ataque.
		for nota: Array in notas:
			var inicio: float = float(nota[1])
			var dur: float = float(nota[2])
			if t < inicio or t > inicio + dur:
				continue
			var local: float = t - inicio
			var ataque: float = clampf(local / 0.45, 0.0, 1.0)
			var soltura: float = clampf((dur - local) / 0.7, 0.0, 1.0)
			var envelope: float = ataque * soltura * float(nota[3])
			var vibrato: float = 1.0 + 0.006 * clampf((local - 0.5) / 1.2, 0.0, 1.0) * sin(TAU * 5.4 * t)
			var f: float = _freq(float(nota[0])) * vibrato
			var fase: float = TAU * f * local
			soma += envelope * 0.34 * (sin(fase) + 0.45 * sin(fase * 2.0) + 0.2 * sin(fase * 3.0) + 0.08 * sin(fase * 4.0))
		# Colchão: senoides graves com crossfade entre acordes.
		var indice: int = int(t / 9.4) % 4
		var acorde: Array = acordes[indice]
		var fade: float = clampf(fmod(t, 9.4) / 1.5, 0.0, 1.0) * clampf((9.4 - fmod(t, 9.4)) / 1.5, 0.0, 1.0)
		for semi: float in acorde:
			soma += 0.05 * fade * sin(TAU * _freq(semi) * t)
		# Arco/vento quase inaudível pra dar ar à gravação.
		ruido_suave = lerpf(ruido_suave, rng.randf_range(-1.0, 1.0), 0.02)
		soma += ruido_suave * 0.006
		# Fade nas pontas pro loop não estalar.
		var ponta: float = clampf(minf(t, duracao - t) / 0.8, 0.0, 1.0)
		amostras[i] = soma * ponta
	return _wav(amostras, true)


static func vento() -> AudioStreamWAV:
	var total: int = TAXA * 6
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, rng.randf_range(-1.0, 1.0), 0.015)
		var rajada: float = 0.55 + 0.45 * sin(TAU * 0.11 * t) * sin(TAU * 0.043 * t + 1.7)
		var ponta: float = clampf(minf(t, 6.0 - t) / 0.6, 0.0, 1.0)
		amostras[i] = suave * 0.16 * rajada * ponta
	return _wav(amostras, true)


static func chiado_radio() -> AudioStreamWAV:
	var total: int = TAXA * 3
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var corte: float = 0.7 + 0.3 * sin(TAU * 13.0 * t)
		amostras[i] = rng.randf_range(-1.0, 1.0) * 0.05 * corte
	return _wav(amostras, true)


static func passo() -> AudioStreamWAV:
	var total: int = int(float(TAXA) * 0.16)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, rng.randf_range(-1.0, 1.0), 0.25)
		amostras[i] = suave * 0.35 * exp(-t * 26.0)
	return _wav(amostras, false)


static func contaminado() -> AudioStreamWAV:
	# Respiração áspera + nota grave dissonante: suspense, sem grito genérico.
	var total: int = int(float(TAXA) * 2.6)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, rng.randf_range(-1.0, 1.0), 0.08)
		var respira: float = pow(maxf(sin(PI * t / 2.6), 0.0), 2.0)
		var grave: float = 0.12 * sin(TAU * 55.0 * t) + 0.07 * sin(TAU * 58.3 * t)
		amostras[i] = (suave * 0.22 + grave) * respira
	return _wav(amostras, false)


static func clique() -> AudioStreamWAV:
	var total: int = int(float(TAXA) * 0.07)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		amostras[i] = 0.18 * sin(TAU * 660.0 * t) * exp(-t * 60.0)
	return _wav(amostras, false)
