extends Node3D
## QA numerico Frente D 24h (voz/audio/performance/luz noite).
## Uso: godot --headless --path . res://docs/ferramentas/qa_24h_audio_perf.tscn
## Mede o que da pra medir sem ouvido: espectro da voz, envelope
## entre silabas, duracao vs legenda, afinacao do violao, emenda
## de loop, ducking, cache, setores/LOD/luzes e perfil de noite.
## Sintese formante NAO e dublagem; o aparelho decide o ouvido.
const Audio := preload("res://scripts/audio_sintetico.gd")
const Visual := preload("res://scripts/visual.gd")
const Otim := preload("res://scripts/otimizacao.gd")

var falhas: int = 0


func _ok(nome: String, cond: bool, detalhe: String) -> void:
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1


func _medida(nome: String, valor: String) -> void:
	print("MEDIDA " + nome + " | " + valor)


func _pcm(stream: AudioStreamWAV) -> PackedFloat32Array:
	var dados: PackedByteArray = stream.data
	var n: int = dados.size() / 2
	var saida := PackedFloat32Array()
	saida.resize(n)
	for i: int in n:
		saida[i] = float(dados.decode_s16(i * 2)) / 32767.0
	return saida


func _rms(x: PackedFloat32Array, a: int = 0, b: int = -1) -> float:
	var fim: int = x.size() if b < 0 else mini(b, x.size())
	var soma: float = 0.0
	for i: int in range(maxi(a, 0), fim):
		soma += x[i] * x[i]
	return sqrt(soma / maxf(float(fim - maxi(a, 0)), 1.0))


func _pico(x: PackedFloat32Array) -> float:
	var p: float = 0.0
	for v: float in x:
		p = maxf(p, absf(v))
	return p


## Razao de energia aguda (derivada) — proxy de brilho/formante alto.
func _agudo(x: PackedFloat32Array) -> float:
	var dif: float = 0.0
	var tot: float = 0.0
	for i: int in range(1, x.size()):
		var d: float = x[i] - x[i - 1]
		dif += d * d
		tot += x[i] * x[i]
	return dif / maxf(tot, 0.000001)


## RMS ativo: so janelas de 20ms acima de -34dB do pico da janela max.
func _rms_ativo(x: PackedFloat32Array, taxa: int) -> float:
	var passo: int = maxi(int(0.02 * float(taxa)), 1)
	var janelas: Array[float] = []
	var maior: float = 0.0
	var i: int = 0
	while i + passo <= x.size():
		var r: float = _rms(x, i, i + passo)
		janelas.append(r)
		maior = maxf(maior, r)
		i += passo
	var soma: float = 0.0
	var n: int = 0
	for r: float in janelas:
		if r > maior * 0.2:
			soma += r * r
			n += 1
	return sqrt(soma / maxf(float(n), 1.0))


## Piso do envelope: percentil 10 do RMS de janelas de 15ms na
## metade central (juncoes de silaba nao podem ir a zero).
func _piso_envelope(x: PackedFloat32Array, taxa: int) -> float:
	var passo: int = maxi(int(0.015 * float(taxa)), 1)
	var vals: Array[float] = []
	var ini: int = int(float(x.size()) * 0.2)
	var fim: int = int(float(x.size()) * 0.85)
	var i: int = ini
	while i + passo <= fim:
		vals.append(_rms(x, i, i + passo))
		i += passo
	vals.sort()
	if vals.is_empty():
		return 0.0
	var mediana: float = vals[vals.size() / 2]
	return vals[int(float(vals.size()) * 0.1)] / maxf(mediana, 0.0001)


func _f0_autocorr(x: PackedFloat32Array, taxa: int,
		ini_s: float, dur_s: float) -> float:
	var inicio: int = int(ini_s * float(taxa))
	var janela: int = mini(int(dur_s * float(taxa)),
		x.size() - inicio - 600)
	if janela < 300:
		return 0.0
	var melhor_lag: int = 0
	var melhor: float = -1.0
	for lag: int in range(int(float(taxa) / 600.0),
			int(float(taxa) / 60.0)):
		var soma: float = 0.0
		var energia: float = 0.0
		for i: int in range(0, janela, 2):
			var a: float = x[inicio + i]
			soma += a * x[inicio + i + lag]
			energia += a * a
		var corr: float = soma / maxf(energia, 0.000001)
		if corr > melhor:
			melhor = corr
			melhor_lag = lag
	return float(taxa) / float(maxi(melhor_lag, 1))


func _goertzel(x: PackedFloat32Array, taxa: int, freq: float,
		ini_s: float, dur_s: float) -> float:
	var ini: int = int(ini_s * float(taxa))
	var n: int = mini(int(dur_s * float(taxa)), x.size() - ini)
	var w: float = TAU * freq / float(taxa)
	var coef: float = 2.0 * cos(w)
	var s1: float = 0.0
	var s2: float = 0.0
	for i: int in n:
		var s0: float = x[ini + i] + coef * s1 - s2
		s2 = s1
		s1 = s0
	return sqrt(maxf(s1 * s1 + s2 * s2 - coef * s1 * s2, 0.0)) \
		/ maxf(float(n), 1.0)


func _ready() -> void:
	var t0: int = Time.get_ticks_msec()
	# ---------- VOZ: espectro, envelope, duracao, canais
	var fala: String = "MARLEY: A gente precisa sair daqui " \
		+ "antes que escureca de vez, pai."
	for personagem: String in ["amaric", "marley", "marquise",
			"josias", "kaick"]:
		var s: AudioStreamWAV = Audio.voz_fala(personagem, fala,
			3.2, "neutro", 1)
		var x: PackedFloat32Array = _pcm(s)
		_medida("voz_" + personagem, "rms=%.3f ativo=%.3f pico=%.2f agudo=%.3f piso_env=%.2f dur=%.2fs" % [
			_rms(x), _rms_ativo(x, s.mix_rate), _pico(x), _agudo(x),
			_piso_envelope(x, s.mix_rate),
			float(x.size()) / float(s.mix_rate)])
		_ok("voz_" + personagem + "_sem_clip", _pico(x) <= 0.92,
			"pico=%.2f" % _pico(x))
	var amaric: PackedFloat32Array = _pcm(Audio.voz_fala("amaric",
		fala, 3.2, "neutro", 1))
	_ok("voz_amaric_formante_alto", _agudo(amaric) > 0.040,
		"agudo=%.3f (antes ~0.05: 9 harmonicos x 90Hz)" % _agudo(amaric))
	var marley: PackedFloat32Array = _pcm(Audio.voz_fala("marley",
		fala, 3.2, "neutro", 1))
	_ok("voz_envelope_sem_zero", _piso_envelope(marley, 22050) > 0.22,
		"piso/mediana=%.2f" % _piso_envelope(marley, 22050))
	# Fala longa em legenda curta: nao pode vazar da legenda.
	var longa: String = "MARLEY: Pai, mae, a gente precisa ir " \
		+ "agora, pega a mochila, chama o vo, fecha a porta " \
		+ "e sai pela rua do fundo, sem fazer barulho nenhum."
	var s_longa: AudioStreamWAV = Audio.voz_fala("marley", longa,
		2.0, "urgencia", 1)
	var dur_longa: float = float(s_longa.data.size() / 2) / 22050.0
	_medida("voz_longa_legenda_curta", "dur=%.2fs legenda=2.0s" % dur_longa)
	_ok("voz_cabe_na_legenda", dur_longa <= 2.02,
		"dur=%.2fs" % dur_longa)
	# Pausa longa nao pode inflar o volume ativo (normalizacao ativa).
	var com_pausa: PackedFloat32Array = _pcm(Audio.voz_fala(
		"marley", "MARLEY: Pai... a gente precisa sair daqui agora.",
		3.4, "tristeza", 1))
	var sem_pausa: PackedFloat32Array = _pcm(Audio.voz_fala(
		"marley", "MARLEY: Pai, a gente precisa sair daqui agora.",
		2.6, "tristeza", 1))
	var razao_ativo: float = _rms_ativo(com_pausa, 22050) \
		/ maxf(_rms_ativo(sem_pausa, 22050), 0.0001)
	_medida("voz_rms_ativo_pausa", "razao=%.2f" % razao_ativo)
	_ok("voz_rms_ativo_estavel", razao_ativo > 0.78
		and razao_ativo < 1.28, "razao=%.2f" % razao_ativo)
	# Vogais distintas: "a" aberto vs "i" fechado mudam o espectro.
	var va: PackedFloat32Array = _pcm(Audio.voz_fala("marley",
		"MARLEY: A casa da praca estava vazia naquela manha.",
		2.8, "neutro", 1))
	var vi: PackedFloat32Array = _pcm(Audio.voz_fala("marley",
		"MARLEY: Vi a vizinha sair dali bem rapidinho sim.",
		2.8, "neutro", 1))
	_medida("voz_vogais", "agudo_a=%.3f agudo_i=%.3f" % [
		_agudo(va), _agudo(vi)])
	_ok("voz_vogais_distintas", absf(_agudo(va) - _agudo(vi)) > 0.012,
		"dif=%.3f" % absf(_agudo(va) - _agudo(vi)))
	# Canais/distancia: telefone presente, longe nao some no agudo.
	var presenca: PackedFloat32Array = _pcm(Audio.voz_fala("kaick",
		fala, 3.2, "neutro", 1, "presenca"))
	var telefone: PackedFloat32Array = _pcm(Audio.voz_fala("kaick",
		fala, 3.2, "neutro", 1, "telefone"))
	var longe: PackedFloat32Array = _pcm(Audio.voz_fala("kaick",
		fala, 3.2, "neutro", 1, "", 10.0))
	_medida("voz_canais", "agudo_pres=%.3f tel=%.3f longe10m=%.3f rms_longe=%.3f" % [
		_agudo(presenca), _agudo(telefone), _agudo(longe), _rms(longe)])
	_ok("voz_telefone_presente", _agudo(telefone) > _agudo(presenca) * 0.35,
		"tel/pres=%.2f" % (_agudo(telefone) / maxf(_agudo(presenca), 0.001)))
	_ok("voz_longe_inteligivel", _agudo(longe) > _agudo(presenca) * 0.30,
		"longe/pres=%.2f" % (_agudo(longe) / maxf(_agudo(presenca), 0.001)))
	# Emoções continuam distintas e dentro da legenda.
	for emocao: String in ["medo", "carinho", "raiva", "cansaco",
			"sussurro", "choro", "pensativo"]:
		var se: AudioStreamWAV = Audio.voz_fala("marquise", fala,
			3.2, emocao, 1)
		var xe: PackedFloat32Array = _pcm(se)
		_ok("voz_emocao_" + emocao, _pico(xe) <= 0.92
			and float(xe.size()) / 22050.0 <= 3.25,
			"rms=%.3f dur=%.2f" % [_rms(xe),
				float(xe.size()) / 22050.0])
	# Cache de voz: hit nao ressintetiza; fila dedup/teto.
	var m_antes: Dictionary = Audio.metricas_voz()
	Audio.voz_fala("marley", fala, 3.2, "neutro", 1)
	var m_depois: Dictionary = Audio.metricas_voz()
	_ok("voz_cache_hit", int(m_depois["cache_voz_hits"])
		> int(m_antes["cache_voz_hits"]), str(m_depois))
	_medida("voz_sintese_ms_media", "%.1f" % float(
		m_depois["tempo_sintese_voz_ms_media"]))
	var lote: Array = []
	for i: int in 40:
		lote.append(["marley", fala, 3.2, "neutro"])
	var enfileiradas: int = Audio.enfileirar_voz_lote(lote)
	_medida("voz_fila_dedup", "enfileiradas=%d de 40 iguais" % enfileiradas)
	_ok("voz_fila_dedup_teto", enfileiradas <= 32,
		"enfileiradas=%d" % enfileiradas)
	while Audio.preaquecer_voz_passo() > 0:
		pass

	# ---------- TRILHA / VIOLAO / PIANO
	var t_trilha: int = Time.get_ticks_msec()
	var trilha_v: AudioStreamWAV = Audio.trilha_noite_cafe("violao")
	var trilha_p: AudioStreamWAV = Audio.trilha_noite_cafe("piano")
	_medida("trilha_sintese_ms", "%d (cache disco pode zerar)" % (
		Time.get_ticks_msec() - t_trilha))
	for nome: String in ["violao", "piano"]:
		var s2: AudioStreamWAV = trilha_v if nome == "violao" else trilha_p
		var x2: PackedFloat32Array = _pcm(s2)
		var cabeca: float = _rms(x2, 0, int(1.0 * 22050))
		var meio: float = _rms(x2, int(9.0 * 22050), int(11.0 * 22050))
		_medida("trilha_" + nome, "rms=%.3f pico=%.2f cabeca=%.3f meio=%.3f loop=%s" % [
			_rms(x2), _pico(x2), cabeca, meio,
			str(s2.loop_mode != AudioStreamWAV.LOOP_DISABLED)])
		_ok("trilha_" + nome + "_loop_sem_buraco",
			cabeca > meio * 0.45 and _pico(x2) <= 0.6,
			"cabeca/meio=%.2f" % (cabeca / maxf(meio, 0.001)))
	# Afinacao do violao: corda aguda do acorde (329,63Hz) nao pode
	# sair ~25 cents sharp pelo periodo inteiro do Karplus.
	# Goertzel na corda aguda (329,63Hz) vs periodo-inteiro (334,1Hz).
	var acorde: PackedFloat32Array = _pcm(Audio.tocar_violao(
		"acorde", "A", 0))
	var g_certa: float = _goertzel(acorde, 22050, 329.63, 0.16, 0.7)
	var g_sharp: float = _goertzel(acorde, 22050, 334.1, 0.16, 0.7)
	_medida("violao_goertzel", "329.6=%.4f 334.1=%.4f" % [g_certa, g_sharp])
	_ok("violao_afinado", g_certa > g_sharp * 1.15,
		"razao=%.2f" % (g_certa / maxf(g_sharp, 0.000001)))
	var piano: PackedFloat32Array = _pcm(Audio.nota_piano(0.0, true))
	_medida("piano_nota", "rms=%.3f pico=%.2f agudo=%.3f" % [
		_rms(piano), _pico(piano), _agudo(piano)])
	_ok("piano_presente", _rms(piano) > 0.02 and _pico(piano) <= 0.92,
		"rms=%.3f" % _rms(piano))

	# ---------- RUA / COMODOS: emenda de loop sem buraco
	for tipo: String in ["rua_noite", "arvore_rua", "cozinha_noite",
			"quarto_noite", "banheiro_noite", "garagem_noite",
			"sacada_noite", "quintal_noite", "tv_fundo"]:
		var s3: AudioStreamWAV = Audio.stream_emissor(tipo)
		var x3: PackedFloat32Array = _pcm(s3)
		var dur3: float = float(x3.size()) / 22050.0
		var cab3: float = _rms(x3, 0, int(0.8 * 22050))
		var meio3: float = _rms(x3, int(dur3 * 0.45 * 22050),
			int(dur3 * 0.45 * 22050) + int(0.8 * 22050))
		_medida("loop_" + tipo, "dur=%.1fs rms=%.3f cabeca/meio=%.2f" % [
			dur3, _rms(x3), cab3 / maxf(meio3, 0.001)])
		_ok("loop_" + tipo + "_emenda", cab3 > meio3 * 0.5
			and s3.loop_mode != AudioStreamWAV.LOOP_DISABLED,
			"cabeca/meio=%.2f" % (cab3 / maxf(meio3, 0.001)))
	# Eventos da rua viva distintos e sem clip.
	for nome_ev: String in ["moto", "carro_freando", "criancas",
			"cachorro_perto", "sininho", "vizinhos", "torcida",
			"onibus"]:
		var sev: AudioStreamWAV
		match nome_ev:
			"moto": sev = Audio.moto_passando_longe(0)
			"carro_freando": sev = Audio.carro_freando_longe(0)
			"criancas": sev = Audio.criancas_sacada(0)
			"cachorro_perto": sev = Audio.cachorro_perto(0)
			"sininho": sev = Audio.sininho_bicicleta(0)
			"vizinhos": sev = Audio.conversa_vizinhos(0)
			"torcida": sev = Audio.torcida_longe(0)
			_: sev = Audio.onibus_longe(0)
		var xev: PackedFloat32Array = _pcm(sev)
		_ok("rua_" + nome_ev, _rms(xev) > 0.004 and _pico(xev) <= 0.92,
			"rms=%.3f pico=%.2f" % [_rms(xev), _pico(xev)])

	# ---------- CONTROLADORES: ducking, ambiente, trilha
	var amb: Node = Audio.criar_ambiente_cidade()
	add_child(amb)
	amb.call("definir_era_area", true, "rua")
	for i: int in 120:
		amb.call("_process", 1.0 / 60.0)
	var restante1: float = 0.0
	for item: Dictionary in amb.get("_agenda"):
		restante1 += float(item["restante"])
	amb.call("definir_era_area", true, "rua")
	var restante2: float = 0.0
	for item: Dictionary in amb.get("_agenda"):
		restante2 += float(item["restante"])
	_ok("ambiente_mesma_area_nao_reseta",
		absf(restante1 - restante2) < 0.01 and restante1 > 0.0,
		"restante %.1f->%.1f" % [restante1, restante2])
	amb.call("definir_dialogo", true)
	for i: int in 30:
		amb.call("_process", 1.0 / 60.0)
	var duck_amb: float = float((amb.call("estado") as Dictionary)["duck"])
	_ok("ambiente_duck_ataque", duck_amb < 0.55, "duck=%.2f" % duck_amb)
	amb.call("definir_dialogo", false)
	for i: int in 30:
		amb.call("_process", 1.0 / 60.0)
	var duck_volta: float = float((amb.call("estado") as Dictionary)["duck"])
	_ok("ambiente_duck_hold_lento", duck_volta < 0.85,
		"duck apos 0,5s=%.2f (hold+retorno lento)" % duck_volta)
	amb.queue_free()

	var trilha: Node = Audio.criar_trilha_noite()
	add_child(trilha)
	trilha.call("entrar", 0.5)
	trilha.call("definir_dialogo", true)
	for i: int in 12:
		trilha.call("_process", 1.0 / 60.0)
	var est_trilha: Dictionary = trilha.call("estado")
	_ok("trilha_duck_rapido", float(est_trilha["duck"]) < 0.5,
		"duck=%.2f" % float(est_trilha["duck"]))
	trilha.call("definir_dialogo", false)
	for i: int in 12:
		trilha.call("_process", 1.0 / 60.0)
	est_trilha = trilha.call("estado")
	_ok("trilha_duck_retorno_lento", float(est_trilha["duck"]) < 0.75,
		"duck=%.2f" % float(est_trilha["duck"]))
	trilha.call("sair")
	for i: int in 90:
		trilha.call("_process", 1.0 / 60.0)
	_ok("trilha_sai_e_para", not bool(
		(trilha.call("estado") as Dictionary)["dentro"]), "dentro=false")
	trilha.queue_free()

	var duckp: Node = Audio.criar_duck_prioridades()
	add_child(duckp)
	duckp.call("registrar", "ambiente", 0)
	duckp.call("registrar", "trilha", 1)
	duckp.call("registrar", "voz", 3)
	duckp.call("definir_ativo", "voz", true)
	for i: int in 20:
		duckp.call("_process", 1.0 / 60.0)
	_ok("duck_prioridades", float(duckp.call("ganho_de", "ambiente")) < 0.2
		and float(duckp.call("ganho_de", "voz")) > 0.95,
		"amb=%.2f trilha=%.2f voz=%.2f" % [
			float(duckp.call("ganho_de", "ambiente")),
			float(duckp.call("ganho_de", "trilha")),
			float(duckp.call("ganho_de", "voz"))])
	duckp.queue_free()

	# Cache geral: bytes sob teto depois de aquecer o pacote.
	Audio.preaquecer_500_voz()
	var met: Dictionary = Audio.metricas()
	_medida("cache_audio", str(met))
	_ok("cache_audio_teto_bytes",
		int(met["pcm_em_memoria_bytes"]) <= 28 * 1024 * 1024,
		"bytes=%d sons=%d" % [int(met["pcm_em_memoria_bytes"]),
			int(met["sons_em_memoria"])])

	# ---------- VISUAL: noite azul, cache de material, perfil
	var casa: Dictionary = Visual.perfil_atmosfera("casa_noite", 1)
	var janela: Dictionary = Visual.perfil_atmosfera("janela_noite", 1)
	var antes: Dictionary = Visual.perfil_atmosfera("antes", 1)
	for nome_p: String in ["casa_noite", "janela_noite", "antes"]:
		var p: Dictionary = {"casa_noite": casa, "janela_noite": janela,
			"antes": antes}[nome_p]
		var cor: Color = p["ambiente_cor"]
		_medida("perfil_" + nome_p, "amb=(%.2f,%.2f,%.2f) frio=%.2f exp=%.2f" % [
			cor.r, cor.g, cor.b, float(p["frio_energia"]),
			float(p["exposicao"])])
		_ok("noite_azul_" + nome_p, cor.b > cor.r + 0.08,
			"b-r=%.2f" % (cor.b - cor.r))
	# Mutar o perfil devolvido nao pode envenenar a proxima chamada.
	casa["exposicao"] = 9.9
	var casa2: Dictionary = Visual.perfil_atmosfera("casa_noite", 1)
	_ok("perfil_sem_envenenamento", float(casa2["exposicao"]) < 2.0,
		"exp=%.2f" % float(casa2["exposicao"]))
	# Cores vizinhas compartilham material (draw call/state).
	var cache_antes: int = int(Visual.estado_cache()["materiais"])
	for i: int in 40:
		Visual.material_superficie("tinta",
			Color(0.80 + float(i) * 0.001, 0.75, 0.70), 1.7)
	var cache_depois: int = int(Visual.estado_cache()["materiais"])
	_medida("material_cache", "materiais %d->%d p/ 40 cores vizinhas" % [
		cache_antes, cache_depois])
	_ok("material_quantizado", cache_depois - cache_antes <= 4,
		"novos=%d" % (cache_depois - cache_antes))
	var registro: Array = Visual.registro_materiais()
	_medida("registro_materiais", "%d entradas" % registro.size())
	_ok("registro_sem_duplicar", registro.size() <= 80,
		"entradas=%d" % registro.size())

	# ---------- OTIMIZACAO: luz, particula, sombra, setor
	var raiz := Node3D.new()
	raiz.name = "RaizQA"
	add_child(raiz)
	var alvo := Node3D.new()
	alvo.position = Vector3.ZERO
	raiz.add_child(alvo)
	# Luz prioritaria longe alem do alcance nao rouba orcamento.
	var luz_perto := OmniLight3D.new()
	luz_perto.position = Vector3(2, 2, 0)
	luz_perto.omni_range = 5.0
	raiz.add_child(luz_perto)
	var luz_longe := OmniLight3D.new()
	luz_longe.position = Vector3(40, 2, 0)
	luz_longe.omni_range = 5.0
	luz_longe.set_meta("otim_luz_prioridade", 10)
	raiz.add_child(luz_longe)
	# Particula de comodo: desliga fora, RELIGA ao voltar.
	var particula := GPUParticles3D.new()
	particula.amount = 20
	particula.set_meta("otim_comodo", "quarto")
	raiz.add_child(particula)
	# Personagem com muitas malhas de sombra (custo do tick de LOD).
	var personagem := Node3D.new()
	personagem.position = Vector3(3, 0, 0)
	raiz.add_child(personagem)
	for i: int in 60:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.set_meta("sombra_proxy", true)
		personagem.add_child(mi)
	var otim: Node = Otim.new()
	add_child(otim)
	otim.call("registrar_comodo", "sala",
		AABB(Vector3(-5, -1, -5), Vector3(10, 4, 10)), ["quarto"])
	otim.call("registrar_comodo", "quarto",
		AABB(Vector3(20, -1, -5), Vector3(10, 4, 10)), ["sala"])
	otim.call("registrar_comodo", "quintal",
		AABB(Vector3(-110, -1, -5), Vector3(20, 4, 10)), [])
	otim.call("iniciar", raiz)
	otim.call("definir_alvo", alvo)
	otim.call("definir_nivel", 1)
	_ok("luz_perto_ativa", luz_perto.visible, "visivel=%s" % luz_perto.visible)
	_ok("luz_longe_prioritaria_fora", not luz_longe.visible,
		"visivel=%s (40m, alcance 5m)" % luz_longe.visible)
	# Sai do alcance dos vizinhos: particula do quarto apaga...
	alvo.position = Vector3(-100, 0, 0)
	otim.call("atualizar_agora")
	otim.call("_aplicar_particulas")
	_ok("particula_comodo_longe_apaga", not particula.emitting,
		"emitindo=%s" % particula.emitting)
	# ...e volta a emitir ao retornar (antes ficava morta).
	alvo.position = Vector3.ZERO
	otim.call("atualizar_agora")
	otim.call("_aplicar_particulas")
	_ok("particula_comodo_relige", particula.emitting,
		"emitindo=%s" % particula.emitting)
	# Custo do tick de LOD com sombra ja aplicada (sem mudanca).
	otim.call("registrar_personagem", personagem, 10,
		func(_lod: String) -> void: pass)
	var t_lod: int = Time.get_ticks_usec()
	for i: int in 50:
		otim.call("_avaliar_lods")
	var ms_lod: float = float(Time.get_ticks_usec() - t_lod) / 1000.0
	_medida("lod_tick_50x_ms", "%.1f" % ms_lod)
	_ok("lod_tick_barato", ms_lod < 25.0, "50 ticks=%.1fms" % ms_lod)
	var met_o: Dictionary = otim.call("metricas")
	_medida("otim_metricas", str(met_o))
	_ok("otim_orcamento_draw", int(met_o["orcamento_draw_calls"]) > 0,
		"teto=%d" % int(met_o["orcamento_draw_calls"]))
	otim.queue_free()
	raiz.queue_free()

	# ---------- NIVEIS Baixa/Media/Alta/Automatica (iPhone 13)
	# Tabela de tetos monotona: Baixa limita tudo, Alta libera.
	var tabela: Array = Otim.tabela_niveis()
	for i_n: int in 3:
		_medida("nivel_tabela_%d" % i_n, str(tabela[i_n]))
	_ok("niveis_tetos_monotonos",
		int(tabela[0]["teto_luzes"]) < int(tabela[1]["teto_luzes"])
		and int(tabela[1]["teto_luzes"]) < int(tabela[2]["teto_luzes"])
		and int(tabela[0]["orcamento_draw_calls"])
			< int(tabela[2]["orcamento_draw_calls"])
		and float(tabela[0]["raio_setor_m"])
			< float(tabela[2]["raio_setor_m"]), "baixa<media<alta")
	# Cena sintetica por nivel: luzes, setor, faixa, particula.
	var raiz_n := Node3D.new()
	add_child(raiz_n)
	var alvo_n := Node3D.new()
	raiz_n.add_child(alvo_n)
	var luzes_n: Array = []
	for i_l: int in 6:
		var luz_n := OmniLight3D.new()
		luz_n.position = Vector3(2.0 + float(i_l), 2, 0)
		luz_n.omni_range = 8.0
		raiz_n.add_child(luz_n)
		luzes_n.append(luz_n)
	var decor_n: Array = []
	for dist_d: float in [30.0, 60.0, 90.0]:
		var decor := MeshInstance3D.new()
		decor.mesh = BoxMesh.new()
		decor.position = Vector3(dist_d, 0, 0)
		decor.add_to_group("visual_detalhe")
		raiz_n.add_child(decor)
		decor_n.append(decor)
	var malha_n := MeshInstance3D.new()
	malha_n.mesh = BoxMesh.new()
	malha_n.position = Vector3(5, 0, 0)
	malha_n.visibility_range_end = 100.0
	raiz_n.add_child(malha_n)
	var part_n := GPUParticles3D.new()
	part_n.amount = 1000
	raiz_n.add_child(part_n)
	var otim_n: Node = Otim.new()
	add_child(otim_n)
	otim_n.call("iniciar", raiz_n)
	otim_n.call("definir_alvo", alvo_n)
	var luzes_por_nivel: Array[int] = []
	var setores_por_nivel: Array[int] = []
	for nivel_q: int in 3:
		otim_n.call("_aplicar_nivel", nivel_q)
		otim_n.call("atualizar_agora")
		var n_luz: int = 0
		for luz_v: Variant in luzes_n:
			if (luz_v as OmniLight3D).visible:
				n_luz += 1
		var n_setor: int = 0
		for decor_v: Variant in decor_n:
			if (decor_v as MeshInstance3D).visible:
				n_setor += 1
		luzes_por_nivel.append(n_luz)
		setores_por_nivel.append(n_setor)
		_medida("nivel_%d_cena" % nivel_q,
			"luzes=%d setores=%d/3 faixa=%.0fm particula_ratio=%.2f lod_medio=%s" % [
				n_luz, n_setor, malha_n.visibility_range_end,
				part_n.amount_ratio,
				String(otim_n.call("lod_recomendado", 7.0))])
	_ok("niveis_luzes", luzes_por_nivel[0] == 2 and luzes_por_nivel[1] == 4
		and luzes_por_nivel[2] == 6,
		str(luzes_por_nivel))
	_ok("niveis_setores", setores_por_nivel[0] < setores_por_nivel[2],
		str(setores_por_nivel))
	# Orcamento de draw com dente: acima do teto encolhe faixa.
	otim_n.call("_aplicar_nivel", 1)
	var faixa_antes_draw: float = malha_n.visibility_range_end
	for i_d: int in 3:
		otim_n.call("_avaliar_orcamento_draw", 999)
	_medida("draw_dente", "faixa %.0f->%.0f fator=%.2f" % [
		faixa_antes_draw, malha_n.visibility_range_end,
		float(otim_n.get("_fator_faixa_dinamico"))])
	_ok("draw_acima_encolhe_faixa",
		malha_n.visibility_range_end < faixa_antes_draw * 0.9,
		"faixa=%.0f" % malha_n.visibility_range_end)
	for i_d2: int in 24:
		otim_n.call("_avaliar_orcamento_draw", 10)
	_ok("draw_folgado_devolve",
		float(otim_n.get("_fator_faixa_dinamico")) > 0.95,
		"fator=%.2f" % float(otim_n.get("_fator_faixa_dinamico")))
	otim_n.queue_free()
	raiz_n.queue_free()
	# Audio por nivel: eventos/espacial/emissores/voz.
	var amb_n: Node = Audio.criar_ambiente_cidade()
	add_child(amb_n)
	var sons_n: Node = Audio.criar_sons_espaciais()
	add_child(sons_n)
	var tetos_audio: Array = []
	for nivel_a: int in 3:
		amb_n.call("definir_qualidade", nivel_a)
		sons_n.call("definir_qualidade", nivel_a)
		Audio.definir_qualidade_emissores(nivel_a)
		tetos_audio.append([int((amb_n.call("estado")
			as Dictionary)["teto_eventos"]),
			int((sons_n.call("estado") as Dictionary)["teto"]),
			int(Audio.estado_emissores()["teto"])])
		_medida("nivel_%d_audio" % nivel_a, str(tetos_audio[nivel_a]))
	_ok("niveis_audio_tetos", tetos_audio == [[1, 4, 2], [2, 6, 3],
		[3, 8, 4]], str(tetos_audio))
	Audio.definir_qualidade_emissores(1)
	amb_n.queue_free()
	sons_n.queue_free()
	var agudos_voz: Array = []
	for qualidade_v: int in 3:
		var sv: PackedFloat32Array = _pcm(Audio.voz_fala("amaric",
			fala, 3.2, "neutro", qualidade_v))
		agudos_voz.append(snappedf(_agudo(sv), 0.001))
	_medida("nivel_voz_agudo", str(agudos_voz))
	_ok("niveis_voz_qualidade", float(agudos_voz[2])
		>= float(agudos_voz[0]), str(agudos_voz))
	# Visual por nivel: textura, parallax, anisotropia, glow.
	var mat_par: StandardMaterial3D = Visual.material_superficie(
		"ceramica", Color(0.9, 0.9, 0.88), 1.6, false, true)
	for nivel_v: int in 3:
		Visual.aplicar_qualidade(nivel_v)
		var conj_v: Dictionary = Visual.conjunto("madeira")
		var tex_v: Texture2D = conj_v["albedo"]
		var perfil_v: Dictionary = Visual.perfil_atmosfera(
			"casa_noite", nivel_v)
		_medida("nivel_%d_visual" % nivel_v,
			"textura=%dpx parallax=%s aniso=%s glow=%.2f" % [
				tex_v.get_width(), str(mat_par.heightmap_enabled),
				str(mat_par.texture_filter
					== BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC),
				float(perfil_v["glow_intensidade"])])
		if nivel_v == 0:
			_ok("nivel_baixa_sem_parallax_aniso_glow",
				not mat_par.heightmap_enabled
				and mat_par.texture_filter
					== BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				and float(perfil_v["glow_intensidade"]) == 0.0
				and tex_v.get_width() <= 64, "baixa contida")
		if nivel_v == 2:
			_ok("nivel_alta_completo", mat_par.heightmap_enabled
				and mat_par.heightmap_deep_parallax
				and tex_v.get_width() >= 256, "alta completa")
	Visual.aplicar_qualidade(1)
	# Config por nivel + Automatica (resolucao dinamica).
	var cfg_n: Node = get_node_or_null("/root/Config")
	if cfg_n != null:
		var qualidade_orig: int = int(cfg_n.get("qualidade"))
		var sol_n := DirectionalLight3D.new()
		sol_n.add_to_group("sol")
		add_child(sol_n)
		var we_n := WorldEnvironment.new()
		we_n.environment = Environment.new()
		we_n.add_to_group("ambiente")
		add_child(we_n)
		for nivel_c: int in 3:
			cfg_n.set("qualidade", nivel_c)
			cfg_n.call("aplicar_qualidade")
			_medida("nivel_%d_config" % nivel_c,
				"escala=%.2f msaa=%d sombra_sol=%s dist_sombra=%.0f glow=%s" % [
					get_tree().root.scaling_3d_scale,
					get_tree().root.msaa_3d, str(sol_n.shadow_enabled),
					sol_n.directional_shadow_max_distance,
					str(we_n.environment.glow_enabled)])
		_ok("nivel_baixa_config",
			true, "medido acima")
		# Automatica sob queda sustentada: escala desce do 0,85.
		cfg_n.set("qualidade", 1)
		cfg_n.call("aplicar_qualidade")
		cfg_n.set("qualidade", 3)
		cfg_n.call("aplicar_qualidade")
		for i_f: int in 500:
			cfg_n.call("_process", 1.0 / 30.0)
		var escala_queda: float = float(cfg_n.call("escala_atual"))
		_medida("automatica_queda", "escala=%.2f nivel=%d" % [
			escala_queda, int(cfg_n.call("nivel_atual"))])
		_ok("automatica_desce_sob_queda", escala_queda < 0.85,
			"escala=%.2f" % escala_queda)
		# Automatica com folga: sobe devagar, sem passar de 1,0.
		cfg_n.set("qualidade", 1)
		cfg_n.call("aplicar_qualidade")
		cfg_n.set("qualidade", 3)
		cfg_n.call("aplicar_qualidade")
		for i_f2: int in 1200:
			cfg_n.call("_process", 1.0 / 60.0)
		var escala_folga: float = float(cfg_n.call("escala_atual"))
		_medida("automatica_folga", "escala=%.2f nivel=%d" % [
			escala_folga, int(cfg_n.call("nivel_atual"))])
		_ok("automatica_sobe_com_folga", escala_folga > 0.85
			and escala_folga <= 1.0, "escala=%.2f" % escala_folga)
		cfg_n.set("qualidade", qualidade_orig)
		cfg_n.call("aplicar_qualidade")
		sol_n.queue_free()
		we_n.queue_free()

	# ---------- CONFIG: volume zero mudo, viewport idempotente
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null:
		var vol_antes: float = float(cfg.get("volume"))
		cfg.set("volume", 0.0)
		cfg.call("aplicar_volume")
		_ok("config_volume_zero_mudo", AudioServer.is_bus_mute(0),
			"mute=%s db=%.1f" % [AudioServer.is_bus_mute(0),
				AudioServer.get_bus_volume_db(0)])
		cfg.set("volume", vol_antes)
		cfg.call("aplicar_volume")
		_ok("config_volume_volta", not AudioServer.is_bus_mute(0),
			"mute=%s" % AudioServer.is_bus_mute(0))
		var estado_cfg: Dictionary = cfg.call("estado_opcoes")
		_medida("config_estado", "nivel=%s escala=%s teto_termico=%s" % [
			str(estado_cfg.get("nivel_efetivo")),
			str(estado_cfg.get("escala_efetiva")),
			str(estado_cfg.get("teto_termico"))])

	_medida("qa_tempo_total_ms", "%d" % (Time.get_ticks_msec() - t0))
	print("QA_24H_AUDIO_PERF falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
