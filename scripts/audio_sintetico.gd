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


static func passaros_manha() -> AudioStreamWAV:
	# Pássaros de manhã de bairro: piados curtos espaçados sobre ar limpo.
	var total: int = TAXA * 8
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, rng.randf_range(-1.0, 1.0), 0.01)
		var soma: float = suave * 0.012
		for piado: int in 14:
			var inicio: float = float(piado) * 0.57 + 0.13 * sin(float(piado) * 2.7)
			var local: float = t - inicio
			if local >= 0.0 and local < 0.16:
				var f: float = 2900.0 + 700.0 * sin(local * 55.0 + float(piado))
				soma += 0.045 * sin(TAU * f * local) * sin(PI * local / 0.16)
		var ponta: float = clampf(minf(t, 8.0 - t) / 0.5, 0.0, 1.0)
		amostras[i] = soma * ponta
	return _wav(amostras, true)


static func explosao() -> AudioStreamWAV:
	# Clarão não tem som; o som chega depois: estrondo grave + vidro + poeira.
	var total: int = int(float(TAXA) * 4.5)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	var grave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var ruido: float = rng.randf_range(-1.0, 1.0)
		grave = lerpf(grave, ruido, 0.025)
		var onda: float = 0.0
		if t > 0.55:
			var u: float = t - 0.55
			onda = grave * 0.85 * exp(-u * 1.15) + 0.35 * sin(TAU * 38.0 * u) * exp(-u * 1.7)
			onda += ruido * 0.12 * exp(-u * 3.2)  # estilhaços
		amostras[i] = clampf(onda, -0.95, 0.95)
	return _wav(amostras, false)


static func apagao_zumbido() -> AudioStreamWAV:
	# Zumbido de ouvido + sons abafados de longe (o tempo enterrado).
	var total: int = TAXA * 6
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 111
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		suave = lerpf(suave, rng.randf_range(-1.0, 1.0), 0.004)
		var zumbido: float = 0.028 * sin(TAU * 3400.0 * t) * (0.6 + 0.4 * sin(TAU * 0.23 * t))
		var batida: float = 0.05 * pow(maxf(sin(PI * fmod(t, 1.15) / 1.15), 0.0), 6.0) * sin(TAU * 52.0 * t)
		var ponta: float = clampf(minf(t, 6.0 - t) / 0.8, 0.0, 1.0)
		amostras[i] = (zumbido + batida + suave * 0.03) * ponta
	return _wav(amostras, true)


static func sirene() -> AudioStreamWAV:
	var total: int = TAXA * 5
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var f: float = 720.0 + 260.0 * sin(TAU * 0.42 * t)
		var ponta: float = clampf(minf(t, 5.0 - t) / 0.7, 0.0, 1.0)
		amostras[i] = 0.07 * sin(TAU * f * t) * ponta
	return _wav(amostras, true)


static func radio_fragmento() -> AudioStreamWAV:
	# Voz picotada pelo chiado: sílabas sintéticas cortadas, sem fingir
	# dublagem — a legenda carrega o sentido, o som carrega a falha.
	var total: int = int(float(TAXA) * 7.0)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9090
	var suave: float = 0.0
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var ruido: float = rng.randf_range(-1.0, 1.0)
		suave = lerpf(suave, ruido, 0.35)
		# Janelas onde a voz "passa" — o resto é só chiado.
		var passa: float = 0.0
		for janela: Array in [[0.2, 0.75], [1.25, 1.7], [2.5, 3.15], [4.15, 4.6], [5.3, 6.05]]:
			if t >= float(janela[0]) and t <= float(janela[1]):
				passa = 1.0
		var voz: float = 0.16 * sin(TAU * (118.0 + 26.0 * sin(TAU * 3.1 * t)) * t)
		voz += 0.08 * sin(TAU * (236.0 + 40.0 * sin(TAU * 4.3 * t)) * t)
		amostras[i] = suave * 0.075 + voz * passa * (0.55 + 0.45 * sin(TAU * 11.0 * t))
	return _wav(amostras, false)


static func celular_vibra() -> AudioStreamWAV:
	var total: int = int(float(TAXA) * 0.9)
	var amostras := PackedFloat32Array()
	amostras.resize(total)
	for i: int in total:
		var t: float = float(i) / float(TAXA)
		var pulso: float = 1.0 if fmod(t, 0.45) < 0.28 else 0.0
		amostras[i] = 0.14 * sin(TAU * 165.0 * t) * pulso
	return _wav(amostras, false)


static func jantar() -> AudioStreamWAV:
	## Ambiente do jantar: talheres/pratos espaçados, TV distante abafada,
	## ventilador. Sem música — normalidade, como pede o roteiro.
	var dur: float = 9.0
	var n: int = int(TAXA * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var cliques: Array = []
	for i: int in range(26):
		cliques.append([rng.randf() * dur, rng.randf_range(2200.0, 4200.0), rng.randf_range(0.02, 0.07)])
	for i: int in range(n):
		var t: float = float(i) / TAXA
		var s: float = 0.012 * sin(TAU * 90.0 * t)  # ventilador/TV grave
		s += 0.008 * sin(TAU * 180.0 * t + sin(t * 2.0))
		for c: Array in cliques:
			var dt: float = t - float(c[0])
			if dt >= 0.0 and dt < 0.09:
				s += float(c[2]) * exp(-dt * 55.0) * sin(TAU * float(c[1]) * dt)
		var v: int = clampi(int(s * 32767.0), -32767, 32767)
		dados.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = TAXA
	stream.data = dados
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = n
	return stream
