extends Node3D
## QA numerico da Frente A/200 (voz + casa a noite). Uso:
##   godot --headless --path . res://docs/ferramentas/qa_200_voz.tscn
## Mede f0 (autocorrelacao), duracao, RMS, pico, energia aguda,
## pausas/respiracao, canais, cache, toggle, inferencia e os sons
## da casa. Nao julga "parece humano" — isso e o ouvido no aparelho.
const Audio := preload("res://scripts/audio_sintetico.gd")

var falhas: int = 0
const FALA: String = "A gente precisa sair daqui antes que escureça de vez."


func _ok(nome: String, cond: bool, detalhe: String) -> void:
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1


func _pcm(stream: AudioStreamWAV) -> PackedFloat32Array:
	var dados: PackedByteArray = stream.data
	var n: int = dados.size() / 2
	var saida := PackedFloat32Array()
	saida.resize(n)
	for i: int in n:
		saida[i] = float(dados.decode_s16(i * 2)) / 32767.0
	return saida


func _rms_pico(amostras: PackedFloat32Array) -> Vector2:
	var soma: float = 0.0
	var pico: float = 0.0
	for v: float in amostras:
		soma += v * v
		pico = maxf(pico, absf(v))
	return Vector2(sqrt(soma / maxf(float(amostras.size()), 1.0)), pico)


## f0 por autocorrelacao num trecho central de 0,25 s (60..320 Hz).
func _f0(stream: AudioStreamWAV) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var taxa: float = float(stream.mix_rate)
	var inicio: int = int(float(x.size()) * 0.35)
	var janela: int = int(0.25 * taxa)
	var melhor_lag: int = 0
	var melhor: float = -1.0
	var lag_min: int = int(taxa / 320.0)
	var lag_max: int = int(taxa / 60.0)
	for lag: int in range(lag_min, lag_max):
		var soma: float = 0.0
		var energia: float = 0.0
		for i: int in range(0, janela, 2):
			var a: float = x[inicio + i]
			var b: float = x[inicio + i + lag]
			soma += a * b
			energia += a * a
		var corr: float = soma / maxf(energia, 0.000001)
		if corr > melhor:
			melhor = corr
			melhor_lag = lag
	return taxa / float(maxi(melhor_lag, 1))


## Fracao de energia aguda (diferenca entre amostras / energia).
func _agudo(stream: AudioStreamWAV) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var dif: float = 0.0
	var tot: float = 0.0
	for i: int in range(1, x.size()):
		var d: float = x[i] - x[i - 1]
		dif += d * d
		tot += x[i] * x[i]
	return dif / maxf(tot, 0.000001)


## RMS da janela [ini, fim] em segundos.
func _rms_janela(stream: AudioStreamWAV, ini: float, fim: float) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var a: int = clampi(int(ini * float(stream.mix_rate)), 0, x.size())
	var b: int = clampi(int(fim * float(stream.mix_rate)), a, x.size())
	if b <= a:
		return 0.0
	var soma: float = 0.0
	for i: int in range(a, b):
		soma += x[i] * x[i]
	return sqrt(soma / float(b - a))


func _ready() -> void:
	# ---- 1-9. Identidade por personagem (f0 distinto, sem clipping)
	var personagens: Array[String] = ["marley", "amaric", "marquise",
		"josias", "kaick", "marta", "jornalista", "jornalista2",
		"contaminado"]
	var f0s: Dictionary = {}
	for nome: String in personagens:
		var stream: AudioStreamWAV = Audio.voz_fala(nome, FALA, 3.4)
		var rp: Vector2 = _rms_pico(_pcm(stream))
		f0s[nome] = _f0(stream)
		_ok("perfil " + nome, stream != null and rp.y <= 0.88
			and rp.x > 0.05 and rp.x < 0.30,
			"f0=%.0fHz perfil=%.0f dur=%.2fs rms=%.3f pico=%.3f" % [
				f0s[nome], float(Audio.perfil_voz(nome)["f0"]),
				stream.get_length(), rp.x, rp.y])
	_ok("f0 amaric<marley<kaick<marquise",
		f0s["amaric"] < f0s["marley"] and f0s["marley"] < f0s["kaick"]
		and f0s["kaick"] < f0s["marquise"]
		and f0s["contaminado"] < f0s["amaric"]
		and f0s["jornalista"] < f0s["jornalista2"],
		str(f0s))

	# ---- TV vocaliza, WhatsApp nao, radio abafa
	_ok("personagem TV", Audio.personagem_da_legenda(
		"JORNALISTA (TV): Boa noite.") == "jornalista"
		and Audio.personagem_da_legenda(
			"JORNALISTA 2 (TV): Moradores relatam.") == "jornalista2"
		and Audio.personagem_da_legenda(
			"KAICK · WhatsApp: oi") == ""
		and Audio.canal_da_legenda("[rádio] AMARIC: Marley?") == "radio"
		and Audio.canal_da_legenda("JORNALISTA (TV): Boa noite.") == "tv",
		"tv=jornalista tv2=jornalista2 whatsapp='' radio=radio")
	var tv: AudioStreamWAV = Audio.voz_fala("",
		"JORNALISTA (TV): Boa noite. Interrompemos nossa programação.", 3.6)
	var whats: AudioStreamWAV = Audio.voz_fala("",
		"KAICK · WhatsApp: cheguei em casa", 2.0)
	_ok("TV vocaliza / WhatsApp nao", tv != null and whats == null,
		"tv_dur=%.2f whatsapp=%s" % [tv.get_length(), str(whats)])
	var presenca: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "presenca")
	var radio: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "radio")
	var longe: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "presenca", 12.0)
	_ok("radio abafado (menos agudo)", _agudo(radio) < _agudo(presenca) * 0.6,
		"agudo presenca=%.3f radio=%.3f" % [_agudo(presenca), _agudo(radio)])
	_ok("distancia abaixa e abafa",
		_rms_pico(_pcm(longe)).x < _rms_pico(_pcm(presenca)).x * 0.55
		and _agudo(longe) < _agudo(presenca),
		"rms perto=%.3f longe12m=%.3f" % [_rms_pico(_pcm(presenca)).x,
			_rms_pico(_pcm(longe)).x])

	# ---- 10-16. Emocoes distintas (duracao/f0/rms)
	var emocoes: Array[String] = ["neutro", "medo", "carinho", "raiva",
		"cansaco", "alegria", "tristeza", "urgencia", "surpresa"]
	var dur_emo: Dictionary = {}
	var dados_emo: Dictionary = {}
	for emocao: String in emocoes:
		var stream: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
			emocao)
		dur_emo[emocao] = stream.get_length()
		dados_emo[emocao] = stream.data
		_ok("emocao " + emocao, _rms_pico(_pcm(stream)).y <= 0.88,
			"dur=%.2fs f0=%.0f rms=%.3f" % [stream.get_length(),
				_f0(stream), _rms_pico(_pcm(stream)).x])
	_ok("ritmo emocao (urgencia<neutro<cansaco)",
		dur_emo["urgencia"] < dur_emo["neutro"]
		and dur_emo["neutro"] < dur_emo["cansaco"]
		and dur_emo["medo"] < dur_emo["tristeza"],
		str(dur_emo))
	var distintos: bool = true
	for a: String in emocoes:
		for b: String in emocoes:
			if a < b and dados_emo[a] == dados_emo[b]:
				distintos = false
	_ok("emocoes audivelmente distintas (PCM)", distintos, "9 emocoes")

	# ---- 17. Inferencia do texto
	var casos: Dictionary = {
		"MARLEY: Socorro, cuidado, ele tá vindo!": "medo",
		"MARQUISE: Vem cá, meu filho, fica comigo.": "carinho",
		"MARLEY: Cala a boca, seu covarde!": "raiva",
		"JOSIAS: Tô cansado, preciso descansar um pouco.": "cansaco",
		"KAICK: Consegui! Deu certo, graças a Deus!": "alegria",
		"MARLEY: Sinto muito... ela foi embora.": "tristeza",
		"KAICK: Corre, rápido, sai daí agora!": "urgencia",
		"JORNALISTA (TV): Socorro, corre!": "neutro",
		"MARLEY: A gente vai pela avenida.": "neutro",
	}
	var inferencia_ok: bool = true
	var detalhe_inf: String = ""
	for legenda: String in casos:
		var obtida: String = Audio.emocao_inferida(legenda)
		if obtida != casos[legenda]:
			inferencia_ok = false
			detalhe_inf += "%s->%s " % [legenda.substr(0, 18), obtida]
	_ok("inferencia de emocao", inferencia_ok,
		detalhe_inf if detalhe_inf != "" else "9/9 casos")

	# ---- 18-22. Pontuacao, pausas, respiracao, intervalo da legenda
	var afirmacao: AudioStreamWAV = Audio.voz_fala("marley",
		"Você vai ficar aqui comigo.", 0.0)
	var pergunta: AudioStreamWAV = Audio.voz_fala("marley",
		"Você vai ficar aqui comigo?", 0.0)
	_ok("pergunta != afirmacao (PCM/dur)",
		pergunta.data != afirmacao.data
		and pergunta.get_length() >= afirmacao.get_length(),
		"afirm=%.2f perg=%.2f" % [afirmacao.get_length(),
			pergunta.get_length()])
	var retic: AudioStreamWAV = Audio.voz_fala("marley",
		"Eu não sei se consigo voltar…", 0.0)
	var ponto: AudioStreamWAV = Audio.voz_fala("marley",
		"Eu não sei se consigo voltar.", 0.0)
	_ok("reticencias alonga o final",
		retic.get_length() > ponto.get_length() * 1.05,
		"ponto=%.2f retic=%.2f" % [ponto.get_length(),
			retic.get_length()])
	var com_pausa: AudioStreamWAV = Audio.voz_fala("josias",
		"Espera um pouco, meu filho, já te conto.",
		0.0, "cansaco")
	var sem_pausa: AudioStreamWAV = Audio.voz_fala("josias",
		"Espera um pouco meu filho já te conto.",
		0.0, "cansaco")
	_ok("pausas alongam (josias/cansaco)",
		com_pausa.get_length() > sem_pausa.get_length() + 0.25,
		"com=%.2f sem=%.2f" % [com_pausa.get_length(),
			sem_pausa.get_length()])
	# Respiracao: energia na pausa apos a virgula > silencio digital.
	# Janela mais quieta do miolo = pausa com respiracao (nao zero
	# digital, bem abaixo da voz).
	var rms_pausa: float = 9.0
	var passo_janela: float = 0.1
	var t_janela: float = com_pausa.get_length() * 0.15
	while t_janela < com_pausa.get_length() * 0.8:
		rms_pausa = minf(rms_pausa,
			_rms_janela(com_pausa, t_janela, t_janela + 0.3))
		t_janela += passo_janela
	_ok("respiracao audivel sutil na pausa",
		rms_pausa > 0.0015 and rms_pausa < 0.06,
		"rms_janela_pausa=%.4f" % rms_pausa)
	# Intervalo aprovado: voz termina antes da legenda sair.
	for dur_legenda: float in [1.2, 2.5, 4.0, 7.0]:
		var stream: AudioStreamWAV = Audio.voz_fala("marquise",
			"MARQUISE: " + FALA, dur_legenda)
		_ok("voz cabe na legenda %.1fs" % dur_legenda,
			stream.get_length() <= dur_legenda + 0.001,
			"voz=%.2fs" % stream.get_length())

	# ---- 23-32. Humanizacao mensuravel (PCM muda com os parametros)
	var base: AudioStreamWAV = Audio.voz_fala("marley",
		"Passa a farinha pra sua mãe, por favor.", 0.0)
	_ok("consoantes/vogais geram PCM nao-silencio",
		_rms_pico(_pcm(base)).x > 0.06,
		"rms=%.3f agudo=%.3f" % [_rms_pico(_pcm(base)).x, _agudo(base)])
	var fricativa: AudioStreamWAV = Audio.voz_fala("kaick",
		"Sai daí, sai, sai!", 0.0, "urgencia")
	_ok("fricativa urgente tem agudo", _agudo(fricativa) > _agudo(base),
		"agudo fric=%.3f base=%.3f" % [_agudo(fricativa), _agudo(base)])

	# ---- 36-40. Ducking hold, cache LRU, toggle, gravacao, lote
	var voz: Node = Audio.criar_voz_dialogo()
	add_child(voz)
	voz.call("ligar_ducking", null, null, true)
	_ok("tocar_voz TV", bool(voz.call("tocar_voz", "",
		"JORNALISTA (TV): Boa noite.", 2.5)), "broadcast toca")
	voz.call("_ao_terminar", int(voz.get("_atual")))
	var estado: Dictionary = voz.call("estado")
	_ok("ducking hold anti-pumping",
		float(estado["duck_hold_s"]) > 0.3,
		"hold=%.2fs" % float(estado["duck_hold_s"]))
	voz.call("_process", 0.5)
	estado = voz.call("estado")
	_ok("ducking solta apos hold", float(estado["duck_hold_s"]) <= 0.0,
		"hold=%.2f" % float(estado["duck_hold_s"]))
	Audio.voz_fala("marley", "Frase de cache pra medir hit.", 2.0)
	var antes: Dictionary = Audio.metricas_voz()
	Audio.voz_fala("marley", "Frase de cache pra medir hit.", 2.0)
	var depois: Dictionary = Audio.metricas_voz()
	_ok("cache LRU hit", int(depois["cache_voz_hits"])
		> int(antes["cache_voz_hits"]),
		"hits %d->%d entradas=%d bytes=%d" % [
			int(antes["cache_voz_hits"]), int(depois["cache_voz_hits"]),
			int(depois["cache_voz_entradas"]),
			int(depois["cache_voz_bytes"])])
	_ok("preaquecer lote", Audio.preaquecer_voz_lote([
		["marley", "MARLEY: Já vou!", 1.4, "auto"],
		["kaick", "KAICK: Corre!", 1.2],
		["", "JORNALISTA (TV): Boa noite.", 2.0]]) == 3, "3 falas")
	var caminho: String = Audio.caminho_gravacao_voz("marley",
		"MARLEY: Já vou!")
	_ok("convencao gravacao real",
		caminho.begins_with("res://audio/vozes/marley/")
		and caminho.ends_with(".ogg")
		and caminho == Audio.caminho_gravacao_voz("marley", "Já vou!"),
		caminho)
	Audio.definir_voz_ligada(false)
	var desligada: bool = Audio.voz_fala("marley", "Já vou!", 1.4) == null \
		and not bool(voz.call("tocar_voz", "marley", "Já vou!", 1.4))
	Audio.definir_voz_ligada(true)
	_ok("dublagem on/off", desligada and Audio.voz_ligada(),
		"off recusa, on volta")
	# Performance: sintese fria de fala longa.
	var t0: int = Time.get_ticks_msec()
	Audio.voz_fala("josias",
		"Naquele tempo a gente pescava no rio todo domingo de manhã cedo.",
		5.0, "carinho")
	var ms: int = Time.get_ticks_msec() - t0
	_ok("sintese fria rapida", ms < 450, "%d ms" % ms)

	# ---- 41-50. Casa maior a noite
	var acorde: AudioStreamWAV = Audio.tocar_violao("acorde", "Am", 0)
	var arpejo: AudioStreamWAV = Audio.tocar_violao("arpejo", "Am", 0)
	var acorde_g: AudioStreamWAV = Audio.tocar_violao("acorde", "G", 0)
	_ok("violao acorde", acorde.get_length() > 2.0
		and _rms_pico(_pcm(acorde)).x > 0.02
		and _rms_pico(_pcm(acorde)).y <= 0.95
		and acorde.data != acorde_g.data,
		"dur=%.2f rms=%.3f pico=%.3f" % [acorde.get_length(),
			_rms_pico(_pcm(acorde)).x, _rms_pico(_pcm(acorde)).y])
	_ok("violao arpejo != acorde", arpejo.data != acorde.data
		and arpejo.get_length() >= acorde.get_length(),
		"arpejo=%.2fs acorde=%.2fs" % [arpejo.get_length(),
			acorde.get_length()])
	var eventos: Array[String] = ["aproximar", "falar", "susto",
		"comida", "assobio"]
	var papagaio_dados: Dictionary = {}
	for evento: String in eventos:
		var stream: AudioStreamWAV = Audio.papagaio_reagir(evento, 0)
		papagaio_dados[evento] = stream.data
		_ok("papagaio " + evento, _rms_pico(_pcm(stream)).x > 0.01
			and _rms_pico(_pcm(stream)).y <= 0.95,
			"dur=%.2f rms=%.3f" % [stream.get_length(),
				_rms_pico(_pcm(stream)).x])
	var papagaio_distinto: bool = true
	for a: String in eventos:
		for b: String in eventos:
			if a < b and papagaio_dados[a] == papagaio_dados[b]:
				papagaio_distinto = false
	_ok("papagaio reacoes distintas", papagaio_distinto, "5 eventos")
	_ok("papagaio assobio atalho",
		Audio.papagaio_assobio(0).data == papagaio_dados["assobio"],
		"mesmo stream cacheado")
	var comodos: Array[String] = ["sala", "cozinha", "quarto",
		"banheiro", "corredor", "garagem", "quintal", "varanda"]
	var passo_dados: Dictionary = {}
	for comodo: String in comodos:
		var stream: AudioStreamWAV = Audio.passos_comodo(comodo, 1)
		passo_dados[comodo] = stream.data
		_ok("passo " + comodo, _rms_pico(_pcm(stream)).x > 0.01,
			"rms=%.3f agudo=%.3f" % [_rms_pico(_pcm(stream)).x,
				_agudo(stream)])
	_ok("passo cozinha != quarto",
		passo_dados["cozinha"] != passo_dados["quarto"]
		and _agudo(Audio.passos_comodo("cozinha", 1))
			> _agudo(Audio.passos_comodo("quarto", 1)),
		"ceramica mais aguda que tapete")
	var garagem_abre: AudioStreamWAV = Audio.porta_garagem(true)
	var garagem_fecha: AudioStreamWAV = Audio.porta_garagem(false)
	_ok("porta garagem", garagem_abre.get_length() > 1.8
		and garagem_abre.data != garagem_fecha.data
		and _rms_pico(_pcm(garagem_fecha)).y <= 0.95,
		"dur=%.2f rms=%.3f" % [garagem_abre.get_length(),
			_rms_pico(_pcm(garagem_abre)).x])
	var quintal: AudioStreamWAV = Audio.ambiente_noite_quintal()
	_ok("quintal noite loop", quintal.loop_mode
		!= AudioStreamWAV.LOOP_DISABLED
		and quintal.get_length() > 10.0
		and _rms_pico(_pcm(quintal)).x > 0.01
		and _rms_pico(_pcm(quintal)).y < 0.6,
		"dur=%.1f rms=%.3f pico=%.3f" % [quintal.get_length(),
			_rms_pico(_pcm(quintal)).x, _rms_pico(_pcm(quintal)).y])
	var tv_fundo: AudioStreamWAV = Audio.tv_fundo_noite()
	_ok("tv fundo noite loop abafado", tv_fundo.loop_mode
		!= AudioStreamWAV.LOOP_DISABLED
		and _rms_pico(_pcm(tv_fundo)).x
			< _rms_pico(_pcm(Audio.tv_sala_local())).x
		and _agudo(tv_fundo) < _agudo(Audio.tv_sala_local()),
		"rms fundo=%.3f sala=%.3f" % [_rms_pico(_pcm(tv_fundo)).x,
			_rms_pico(_pcm(Audio.tv_sala_local())).x])
	var emissor_q: AudioStreamPlayer3D = Audio.criar_emissor_localizado(
		"quintal_noite", Vector3(0, 2, 0))
	var emissor_tv: AudioStreamPlayer3D = Audio.criar_emissor_localizado(
		"tv_fundo", Vector3(3, 1.5, 0))
	_ok("emissores casa noite", emissor_q != null and emissor_tv != null
		and emissor_tv.bus == Audio.bus_interior(),
		"quintal_noite + tv_fundo (bus interior)")
	add_child(emissor_q)
	add_child(emissor_tv)
	_ok("preaquecer casa noite", Audio.preaquecer_casa_noite() >= 20,
		"%d sons" % Audio.preaquecer_casa_noite())

	# Inspecao: pegar/girar/devolver por material + ducking.
	var insp_dados: Dictionary = {}
	for material: String in ["papel", "madeira", "vidro", "metal"]:
		for acao: String in ["pegar", "girar", "devolver"]:
			var stream: AudioStreamWAV = Audio.inspecao_som(acao,
				material, 0)
			insp_dados[acao + "/" + material] = stream.data
			_ok("inspecao " + acao + " " + material,
				_rms_pico(_pcm(stream)).x > 0.005
				and _rms_pico(_pcm(stream)).y <= 0.95,
				"rms=%.3f pico=%.3f" % [_rms_pico(_pcm(stream)).x,
					_rms_pico(_pcm(stream)).y])
	_ok("inspecao materiais/acoes distintos",
		insp_dados["pegar/papel"] != insp_dados["pegar/vidro"]
		and insp_dados["pegar/madeira"] != insp_dados["girar/madeira"]
		and insp_dados["girar/madeira"]
			!= insp_dados["devolver/madeira"],
		"papel!=vidro, pegar!=girar!=devolver")
	var duck: Node = Audio.criar_duck_inspecao(null, null)
	add_child(duck)
	duck.call("entrar")
	var dentro: bool = bool((duck.call("estado") as Dictionary)["dentro"])
	duck.call("sair")
	var hold: float = float((duck.call("estado") as Dictionary)["hold_s"])
	duck.call("_process", 0.5)
	var fora: bool = not bool(
		(duck.call("estado") as Dictionary)["dentro"])
	_ok("ducking inspecao entrar/hold/sair", dentro and hold > 0.3
		and fora, "dentro=%s hold=%.2f fora=%s" % [str(dentro),
			hold, str(fora)])

	print("QA_200_VOZ falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
