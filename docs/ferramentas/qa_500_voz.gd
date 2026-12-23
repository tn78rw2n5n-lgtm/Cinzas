extends Node3D
## QA numerico da Onda 2/500 frente voz/audio (itens 201-275).
## Uso: godot --headless --path . res://docs/ferramentas/qa_500_voz.tscn
## Mede prosodia/formantes/consoantes, emocoes novas, canais,
## trilha noite/cafe, rua viva, comodos, inspecao, TV/radio,
## ducking e cache/performance. Nao julga "parece humano" —
## sintese nao e dublagem; o ouvido no aparelho decide.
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


func _janela(stream: AudioStreamWAV, ini: float, fim: float) \
		-> PackedFloat32Array:
	var x: PackedFloat32Array = _pcm(stream)
	var a: int = clampi(int(ini * float(stream.mix_rate)), 0, x.size())
	var b: int = clampi(int(fim * float(stream.mix_rate)), a, x.size())
	return x.slice(a, b)


func _rms_janela(stream: AudioStreamWAV, ini: float, fim: float) -> float:
	return _rms_pico(_janela(stream, ini, fim)).x


func _agudo_amostras(x: PackedFloat32Array) -> float:
	var dif: float = 0.0
	var tot: float = 0.0
	for i: int in range(1, x.size()):
		var d: float = x[i] - x[i - 1]
		dif += d * d
		tot += x[i] * x[i]
	return dif / maxf(tot, 0.000001)


func _agudo(stream: AudioStreamWAV) -> float:
	return _agudo_amostras(_pcm(stream))


func _agudo_janela(stream: AudioStreamWAV, ini: float, fim: float) -> float:
	return _agudo_amostras(_janela(stream, ini, fim))


## f0 por autocorrelacao numa janela [ini, ini+dur] (50..400 Hz).
func _f0_janela(stream: AudioStreamWAV, ini: float, dur: float) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var taxa: float = float(stream.mix_rate)
	var inicio: int = clampi(int(ini * taxa), 0, maxi(x.size() - 2, 0))
	var janela: int = mini(int(dur * taxa), x.size() - inicio - 500)
	if janela < 200:
		return 0.0
	var melhor_lag: int = 0
	var melhor: float = -1.0
	for lag: int in range(int(taxa / 320.0), int(taxa / 55.0)):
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
	return taxa / float(maxi(melhor_lag, 1))


## Variancia do envelope (RMS em janelas de 50 ms): soluco e
## pulso de riso quebram o envelope, fala lisa nao.
func _var_envelope(stream: AudioStreamWAV) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var passo: int = int(0.05 * float(stream.mix_rate))
	var medias: Array[float] = []
	var i: int = 0
	while i + passo <= x.size():
		var soma: float = 0.0
		for j: int in range(i, i + passo):
			soma += x[j] * x[j]
		medias.append(sqrt(soma / float(passo)))
		i += passo
	if medias.size() < 3:
		return 0.0
	var media: float = 0.0
	for m: float in medias:
		media += m
	media /= float(medias.size())
	var var_sum: float = 0.0
	for m: float in medias:
		var_sum += (m - media) * (m - media)
	return sqrt(var_sum / float(medias.size())) / maxf(media, 0.0001)


## Autocorrelacao normalizada num atraso (eco de rua = 0,18 s).
func _corr_atraso(stream: AudioStreamWAV, atraso_s: float) -> float:
	var x: PackedFloat32Array = _pcm(stream)
	var atraso: int = int(atraso_s * float(stream.mix_rate))
	var soma: float = 0.0
	var energia: float = 0.0
	for i: int in range(atraso, x.size()):
		soma += x[i] * x[i - atraso]
		energia += x[i] * x[i]
	return soma / maxf(energia, 0.000001)


func _silabas(texto: String) -> Array:
	return Audio._silabas_da_fala(texto)


func _ready() -> void:
	# ---- 201-210. Fonetica pt-BR
	var pai: AudioStreamWAV = Audio.voz_fala("marley", "Pai, pai, pai.", 0.0)
	var pa: AudioStreamWAV = Audio.voz_fala("marley", "Pá, pá, pá.", 0.0)
	_ok("201 ditongo desliza formante", pai.data != pa.data
		and int(_silabas("pai")[0][6]) == 105,
		"ditongo_i=%d agudo_fim pai=%.3f pa=%.3f" % [
			int(_silabas("pai")[0][6]),
			_agudo_janela(pai, pai.get_length() * 0.6,
				pai.get_length() * 0.9),
			_agudo_janela(pa, pa.get_length() * 0.6,
				pa.get_length() * 0.9)])
	var mao: AudioStreamWAV = Audio.voz_fala("marley", "Mão, mão.", 0.0)
	var mau: AudioStreamWAV = Audio.voz_fala("marley", "Mau, mau.", 0.0)
	_ok("202 vogal nasal", bool(_silabas("mão")[0][7])
		and mao.data != mau.data, "nasal=true pcm distinto")
	var cha: AudioStreamWAV = Audio.voz_fala("marley", "Cha cha cha.", 0.0)
	var sa: AudioStreamWAV = Audio.voz_fala("marley", "Sa sa sa.", 0.0)
	_ok("203 ch mais grave que s", _agudo(cha) < _agudo(sa),
		"agudo cha=%.3f sa=%.3f" % [_agudo(cha), _agudo(sa)])
	_ok("204 lh/nh digrafos",
		int(_silabas("olha")[1][5]) == 1002
		and int(_silabas("manhã")[1][5]) == 1003
		and Audio.voz_fala("marley", "Olha isso.", 0.0).data
			!= Audio.voz_fala("marley", "Ola isso.", 0.0).data,
		"lh=1002 nh=1003")
	_ok("205 rr vibrante forte",
		int(_silabas("carro")[1][5]) == 1004
		and Audio.voz_fala("marley", "O carro chegou.", 0.0).data
			!= Audio.voz_fala("marley", "O caro chegou.", 0.0).data,
		"rr=1004 pcm distinto")
	var ba: AudioStreamWAV = Audio.voz_fala("marley", "Ba ba ba.", 0.0)
	var pa2: AudioStreamWAV = Audio.voz_fala("marley", "Pa pa pa.", 0.0)
	_ok("206 plosiva sonora tem barra de vozeamento",
		_rms_janela(ba, 0.005, 0.05) > _rms_janela(pa2, 0.005, 0.05),
		"rms_inicio ba=%.4f pa=%.4f" % [_rms_janela(ba, 0.005, 0.05),
			_rms_janela(pa2, 0.005, 0.05)])
	var va: AudioStreamWAV = Audio.voz_fala("marley", "Va va va.", 0.0)
	var fa: AudioStreamWAV = Audio.voz_fala("marley", "Fa fa fa.", 0.0)
	_ok("207 fricativa sonora vozeada",
		_rms_janela(va, 0.01, 0.09) > _rms_janela(fa, 0.01, 0.09),
		"rms_inicio va=%.4f fa=%.4f" % [_rms_janela(va, 0.01, 0.09),
			_rms_janela(fa, 0.01, 0.09)])
	_ok("208 coda nasal", int(_silabas("bem")[0][8]) == 3
		and bool(_silabas("bem")[0][7])
		and Audio.voz_fala("marley", "Bem, bem.", 0.0).data
			!= Audio.voz_fala("marley", "Bê, bê.", 0.0).data,
		"coda_m=3 nasaliza")
	var mas: AudioStreamWAV = Audio.voz_fala("marley", "Mas mas mas.", 0.0)
	var ma: AudioStreamWAV = Audio.voz_fala("marley", "Má má má.", 0.0)
	_ok("209 coda s sibila na cauda",
		int(_silabas("mas")[0][8]) == 1 and mas.data != ma.data
		and _agudo(mas) > _agudo(ma),
		"agudo mas=%.3f ma=%.3f" % [_agudo(mas), _agudo(ma)])
	_ok("210 coda r", int(_silabas("mar")[0][8]) == 4
		and Audio.voz_fala("marley", "O mar, o mar.", 0.0).data
			!= Audio.voz_fala("marley", "O má, o má.", 0.0).data,
		"coda_r=4")

	# ---- 211-218. Prosodia
	var sofa: Array = _silabas("sofá")
	var mesa: Array = _silabas("mesa")
	var papel: Array = _silabas("papel")
	_ok("211 acento lexical",
		float(sofa[1][3]) == 1.0 and float(mesa[0][3]) == 1.0
		and float(papel[1][3]) == 1.0,
		"sofa=oxitona grafica mesa=paroxitona papel=oxitona l")
	var funcao: AudioStreamWAV = Audio.voz_fala("marley",
		"De a o que pra pro.", 0.0)
	var cheias: AudioStreamWAV = Audio.voz_fala("marley",
		"Pá pá pá pá pá pá.", 0.0)
	_ok("212 palavra-funcao comprime",
		funcao.get_length() < cheias.get_length() * 0.85,
		"funcao=%.2fs cheias=%.2fs" % [funcao.get_length(),
			cheias.get_length()])
	var alternada: AudioStreamWAV = Audio.voz_fala("marley",
		"A i a i a i a i.", 0.0)
	var x_alt: PackedFloat32Array = _pcm(alternada)
	var max_delta: float = 0.0
	for i: int in range(1, x_alt.size()):
		max_delta = maxf(max_delta, absf(x_alt[i] - x_alt[i - 1]))
	_ok("213 coarticulacao sem degrau", max_delta < 0.30,
		"max_delta=%.3f" % max_delta)
	var frase_grupo: AudioStreamWAV = Audio.voz_fala("marley",
		"A gente vai pra casa agora mesmo, depois a gente conversa "
		+ "com calma sobre tudo isso.", 0.0)
	var dur_g: float = frase_grupo.get_length()
	var f0_antes: float = _f0_janela(frase_grupo, dur_g * 0.34, 0.22)
	var f0_depois: float = _f0_janela(frase_grupo, dur_g * 0.56, 0.22)
	_ok("214 reset entoacional apos pausa", f0_depois >= f0_antes * 0.92,
		"f0 antes_virgula=%.0f depois=%.0f" % [f0_antes, f0_depois])
	var enfase: AudioStreamWAV = Audio.voz_fala("marley",
		"Isso é MUITO importante pra gente.", 0.0)
	var sem_enfase: AudioStreamWAV = Audio.voz_fala("marley",
		"Isso é muito importante pra gente.", 0.0)
	_ok("215 enfase caixa parcial", enfase.data != sem_enfase.data
		and enfase.get_length() > sem_enfase.get_length(),
		"enfase=%.2fs normal=%.2fs" % [enfase.get_length(),
			sem_enfase.get_length()])
	var hesita: AudioStreamWAV = Audio.voz_fala("marley",
		"Eu acho que… talvez dê pra ir.", 0.0)
	var virgula: AudioStreamWAV = Audio.voz_fala("marley",
		"Eu acho que, talvez dê pra ir.", 0.0)
	_ok("216 hesitacao reticencias meio",
		hesita.get_length() > virgula.get_length() + 0.15,
		"hesita=%.2fs virgula=%.2fs" % [hesita.get_length(),
			virgula.get_length()])
	var perg_qu: AudioStreamWAV = Audio.voz_fala("marley",
		"Onde você estava ontem à noite?", 0.0)
	var perg_sn: AudioStreamWAV = Audio.voz_fala("marley",
		"Você estava em casa ontem à noite?", 0.0)
	var f0_qu: float = _f0_janela(perg_qu,
		perg_qu.get_length() - 0.72, 0.25)
	var f0_sn: float = _f0_janela(perg_sn,
		perg_sn.get_length() - 0.72, 0.25)
	_ok("217 pergunta QU cai, sim/nao sobe", f0_sn > f0_qu,
		"f0_final qu=%.0f simnao=%.0f" % [f0_qu, f0_sn])
	var lista: AudioStreamWAV = Audio.voz_fala("marley",
		"Compra arroz, feijão, café e açúcar.", 0.0)
	var sem_lista: AudioStreamWAV = Audio.voz_fala("marley",
		"Compra arroz feijão café e açúcar.", 0.0)
	_ok("218 enumeracao suspensiva", lista.data != sem_lista.data
		and lista.get_length() > sem_lista.get_length(),
		"lista=%.2fs sem=%.2fs" % [lista.get_length(),
			sem_lista.get_length()])

	# ---- 219-226. Emocoes novas, respiracao, formantes
	var sussurro: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"sussurro")
	var neutro: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0)
	_ok("219 sussurro sem vozeamento", _agudo(sussurro) > _agudo(neutro)
		and _rms_pico(_pcm(sussurro)).y <= 0.88,
		"agudo sussurro=%.3f neutro=%.3f" % [_agudo(sussurro),
			_agudo(neutro)])
	var choro: AudioStreamWAV = Audio.voz_fala("marquise", FALA, 0.0,
		"choro")
	var tristeza: AudioStreamWAV = Audio.voz_fala("marquise", FALA, 0.0,
		"tristeza")
	_ok("220 choro soluca envelope",
		_var_envelope(choro) > _var_envelope(tristeza),
		"var choro=%.3f tristeza=%.3f" % [_var_envelope(choro),
			_var_envelope(tristeza)])
	var rindo: AudioStreamWAV = Audio.voz_fala("kaick", FALA, 0.0,
		"rindo")
	var alegria: AudioStreamWAV = Audio.voz_fala("kaick", FALA, 0.0,
		"alegria")
	_ok("221 rindo pulsa envelope",
		_var_envelope(rindo) > _var_envelope(alegria)
		and rindo.data != alegria.data,
		"var rindo=%.3f alegria=%.3f" % [_var_envelope(rindo),
			_var_envelope(alegria)])
	var pensativo: AudioStreamWAV = Audio.voz_fala("marley",
		"Deixa eu pensar um pouco nisso, tá?", 0.0, "pensativo")
	var pens_neutro: AudioStreamWAV = Audio.voz_fala("marley",
		"Deixa eu pensar um pouco nisso, tá?", 0.0)
	_ok("222 pensativo lento com pausas",
		pensativo.get_length() > pens_neutro.get_length() * 1.12,
		"pensativo=%.2fs neutro=%.2fs" % [pensativo.get_length(),
			pens_neutro.get_length()])
	var longa: AudioStreamWAV = Audio.voz_fala("marley", FALA, 3.4)
	var curta: AudioStreamWAV = Audio.voz_fala("marley", "Já vou.", 3.4)
	# Folego audivel e macio antes da primeira silaba: RMS
	# presente, abaixo da voz e sem o agudo da articulacao.
	_ok("223 respiracao inicial fala longa",
		_rms_janela(longa, 0.02, 0.15) > 0.015
		and _rms_janela(longa, 0.02, 0.15)
			< _rms_janela(longa, 0.35, 0.8)
		and _agudo_janela(longa, 0.02, 0.15)
			< _agudo_janela(curta, 0.02, 0.15)
		and longa.get_length() <= 3.4,
		"rms_folego=%.4f rms_voz=%.4f dur=%.2f" % [
			_rms_janela(longa, 0.02, 0.15),
			_rms_janela(longa, 0.35, 0.8), longa.get_length()])
	var suspiro: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"tristeza")
	_ok("224 suspiro final",
		_rms_janela(suspiro, suspiro.get_length() - 0.13,
			suspiro.get_length())
		> _rms_janela(neutro, neutro.get_length() - 0.13,
			neutro.get_length()),
		"rms_cauda tristeza=%.4f neutro=%.4f" % [
			_rms_janela(suspiro, suspiro.get_length() - 0.13,
				suspiro.get_length()),
			_rms_janela(neutro, neutro.get_length() - 0.13,
				neutro.get_length())])
	var marquise_v: AudioStreamWAV = Audio.voz_fala("marquise", FALA, 3.4)
	var amaric_v: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4)
	var medo_v: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"medo")
	var carinho_v: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"carinho")
	_ok("225 presenca F4/F5 e banda por emocao",
		_agudo(marquise_v) > _agudo(amaric_v)
		and medo_v.data != carinho_v.data,
		"agudo marquise=%.3f amaric=%.3f medo=%.3f carinho=%.3f" % [
			_agudo(marquise_v), _agudo(amaric_v), _agudo(medo_v),
			_agudo(carinho_v)])
	var vogal_longa: AudioStreamWAV = Audio.voz_fala("marquise",
		"Áááá.", 0.0)
	var dur_vl: float = vogal_longa.get_length()
	_ok("226 inclinacao espectral intra-silaba",
		_agudo_janela(vogal_longa, dur_vl * 0.12, dur_vl * 0.38)
		>= _agudo_janela(vogal_longa, dur_vl * 0.62, dur_vl * 0.9),
		"agudo inicio=%.3f fim=%.3f" % [
			_agudo_janela(vogal_longa, dur_vl * 0.12, dur_vl * 0.38),
			_agudo_janela(vogal_longa, dur_vl * 0.62, dur_vl * 0.9)])

	# ---- 227-236. Personagens, inferencia, canais
	var ray: AudioStreamWAV = Audio.voz_fala("ray", FALA, 3.4)
	_ok("227 perfil Ray controlado",
		Audio.personagem_da_legenda("RAY: Calma.") == "ray"
		and float(Audio.perfil_voz("ray")["faixa"])
			< float(Audio.perfil_voz("marley")["faixa"])
		and _rms_pico(_pcm(ray)).y <= 0.88,
		"f0=%.0f faixa=%.3f" % [
			_f0_janela(ray, ray.get_length() * 0.35, 0.25),
			float(Audio.perfil_voz("ray")["faixa"])])
	var crianca: AudioStreamWAV = Audio.voz_fala("crianca",
		"Mãe, olha o cachorro ali!", 0.0)
	_ok("228 perfil crianca",
		_f0_janela(crianca, crianca.get_length() * 0.3, 0.2) > 200.0,
		"f0=%.0f" % _f0_janela(crianca,
			crianca.get_length() * 0.3, 0.2))
	_ok("229 inferencia respeita negacao",
		Audio.emocao_inferida("MARLEY: Não corre, fica aqui comigo.")
			!= "urgencia"
		and Audio.emocao_inferida("MARLEY: Não é perigo, calma.")
			!= "medo"
		and Audio.emocao_inferida("KAICK: Corre, rápido!") == "urgencia",
		"nao corre!=urgencia, corre=urgencia")
	_ok("230 intensidade inferida",
		Audio.intensidade_inferida("MARLEY: Corre!!!")
			> Audio.intensidade_inferida("MARLEY: corre.")
		and Audio.intensidade_inferida(
			"JORNALISTA (TV): CORRE!!!") <= 0.55,
		"grito=%.2f calmo=%.2f tv=%.2f" % [
			Audio.intensidade_inferida("MARLEY: Corre!!!"),
			Audio.intensidade_inferida("MARLEY: corre."),
			Audio.intensidade_inferida("JORNALISTA (TV): CORRE!!!")])
	var dur_medo: float = medo_v.get_length()
	var dur_tristeza: float = Audio.voz_fala("marley", FALA, 0.0,
		"tristeza").get_length()
	var blend: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"medo+tristeza")
	_ok("231 blend de emocoes",
		blend.get_length() > minf(dur_medo, dur_tristeza)
		and blend.get_length() < maxf(dur_medo, dur_tristeza),
		"medo=%.2f blend=%.2f tristeza=%.2f" % [dur_medo,
			blend.get_length(), dur_tristeza])
	var transicao: AudioStreamWAV = Audio.voz_fala("marley", FALA, 0.0,
		"neutro>medo")
	var f0_ini_t: float = _f0_janela(transicao,
		transicao.get_length() * 0.12, 0.2)
	var f0_fim_t: float = _f0_janela(transicao,
		transicao.get_length() * 0.78, 0.2)
	_ok("232 transicao de emocao", transicao.data != neutro.data
		and f0_fim_t > f0_ini_t * 0.98,
		"f0 inicio=%.0f fim=%.0f" % [f0_ini_t, f0_fim_t])
	var estados: Dictionary = {}
	for estado: String in ["ferido", "doente", "frio", "sem_folego"]:
		estados[estado] = Audio.voz_fala_estado("marley", FALA, estado)
	var estados_distintos: bool = true
	for a: String in estados:
		for b: String in estados:
			if a < b and (estados[a] as AudioStreamWAV).data \
					== (estados[b] as AudioStreamWAV).data:
				estados_distintos = false
	_ok("233 estados fisicos da voz", estados_distintos
		and (estados["sem_folego"] as AudioStreamWAV).get_length()
			> neutro.get_length(),
		"4 estados distintos, sem_folego=%.2fs neutro=%.2fs" % [
			(estados["sem_folego"] as AudioStreamWAV).get_length(),
			neutro.get_length()])
	var presenca: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "presenca")
	var parede: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "parede")
	_ok("234 canal parede", _agudo(parede) < _agudo(presenca) * 0.55
		and _rms_pico(_pcm(parede)).x < _rms_pico(_pcm(presenca)).x,
		"agudo parede=%.3f presenca=%.3f" % [_agudo(parede),
			_agudo(presenca)])
	var telefone: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "telefone")
	var radio: AudioStreamWAV = Audio.voz_fala("amaric", FALA, 3.4,
		"neutro", 1, "radio")
	_ok("235 canal telefone limpo",
		_agudo(telefone) > _agudo(parede)
		and _agudo(telefone) < _agudo(presenca),
		"agudo telefone=%.3f radio=%.3f" % [_agudo(telefone),
			_agudo(radio)])
	var eco_rua: AudioStreamWAV = Audio.voz_fala("kaick",
		"Marley, vem cá!", 0.0, "neutro", 1, "eco_rua")
	var sem_eco: AudioStreamWAV = Audio.voz_fala("kaick",
		"Marley, vem cá!", 0.0, "neutro", 1, "presenca")
	# Eco = copia atrasada 180 ms: autocorrelacao nesse atraso
	# sobe no canal eco_rua contra a presenca.
	var corr_eco: float = _corr_atraso(eco_rua, 0.18)
	var corr_sem: float = _corr_atraso(sem_eco, 0.18)
	_ok("236 canal eco de rua", corr_eco > corr_sem + 0.03,
		"corr180ms eco=%.3f sem=%.3f" % [corr_eco, corr_sem])

	# ---- 237-247. Trilha noite/cafe
	var trilha_v: AudioStreamWAV = Audio.trilha_noite_cafe("violao")
	var trilha_p: AudioStreamWAV = Audio.trilha_noite_cafe("piano")
	var trilha_c: AudioStreamWAV = Audio.trilha_noite_cafe("completa")
	for par: Array in [["237 trilha violao", trilha_v],
			["239 trilha piano", trilha_p],
			["240 trilha completa", trilha_c]]:
		var stream: AudioStreamWAV = par[1]
		var x: PackedFloat32Array = _pcm(stream)
		_ok(String(par[0]), stream.loop_mode
			!= AudioStreamWAV.LOOP_DISABLED
			and stream.get_length() > 18.0
			and _rms_pico(x).x > 0.02 and _rms_pico(x).y <= 0.55
			and absf(x[x.size() - 1] - x[0]) < 0.08,
			"dur=%.1f rms=%.3f pico=%.3f emenda=%.3f" % [
				stream.get_length(), _rms_pico(x).x, _rms_pico(x).y,
				absf(x[x.size() - 1] - x[0])])
	_ok("240 camadas distintas", trilha_v.data != trilha_p.data
		and trilha_c.data != trilha_v.data, "violao!=piano!=completa")
	var piano_pedal: AudioStreamWAV = Audio.nota_piano(0.0, true)
	var piano_seco: AudioStreamWAV = Audio.nota_piano(0.0, false)
	_ok("238 piano timbre e pedal",
		_rms_janela(piano_pedal, 1.8, 2.6)
			> _rms_janela(piano_seco, 1.8, 2.6)
		and _rms_pico(_pcm(piano_pedal)).x > 0.02,
		"rms_cauda pedal=%.4f seco=%.4f" % [
			_rms_janela(piano_pedal, 1.8, 2.6),
			_rms_janela(piano_seco, 1.8, 2.6)])
	var saudade: AudioStreamWAV = Audio.stinger_noite("saudade")
	var tensao: AudioStreamWAV = Audio.stinger_noite("tensao")
	_ok("241 stingers saudade/tensao", saudade.data != tensao.data
		and _rms_pico(_pcm(saudade)).x > 0.015
		and _rms_pico(_pcm(tensao)).x > 0.01
		and _rms_pico(_pcm(saudade)).y <= 0.95,
		"rms saudade=%.3f tensao=%.3f" % [_rms_pico(_pcm(saudade)).x,
			_rms_pico(_pcm(tensao)).x])
	var harmonico: AudioStreamWAV = Audio.violao_harmonico(0.0)
	_ok("242 violao harmonico", _agudo(harmonico) > 0.05
		and _rms_janela(harmonico, 1.4, 2.2) > 0.003,
		"agudo=%.3f rms_cauda=%.4f" % [_agudo(harmonico),
			_rms_janela(harmonico, 1.4, 2.2)])
	var abafado: AudioStreamWAV = Audio.violao_abafado(0)
	var acorde: AudioStreamWAV = Audio.tocar_violao("acorde", "Am", 0)
	_ok("243 violao abafado decay curto",
		_rms_janela(abafado, 1.25, 1.55)
			< _rms_janela(acorde, 1.25, 1.55),
		"rms_cauda abafado=%.4f acorde=%.4f" % [
			_rms_janela(abafado, 1.25, 1.55),
			_rms_janela(acorde, 1.25, 1.55)])
	var trilha: Node = Audio.criar_trilha_noite()
	add_child(trilha)
	trilha.call("entrar", 0.2)
	for k: int in 40:
		trilha.call("_process", 0.1)
	var estado_trilha: Dictionary = trilha.call("estado")
	_ok("244 controlador trilha crossfade",
		bool(estado_trilha["dentro"])
		and float(estado_trilha["ganho"]) > 0.9
		and float(estado_trilha["db_violao"])
			> float(estado_trilha["db_piano"]),
		"ganho=%.2f db_v=%.1f db_p=%.1f" % [
			float(estado_trilha["ganho"]),
			float(estado_trilha["db_violao"]),
			float(estado_trilha["db_piano"])])
	trilha.call("definir_dialogo", true)
	for k: int in 5:
		trilha.call("_process", 0.05)
	var duck_rapido: float = float(
		(trilha.call("estado") as Dictionary)["duck"])
	trilha.call("definir_dialogo", false)
	for k: int in 5:
		trilha.call("_process", 0.05)
	var duck_retorno: float = float(
		(trilha.call("estado") as Dictionary)["duck"])
	_ok("245 ducking trilha assimetrico", duck_rapido < 0.55
		and duck_retorno > duck_rapido and duck_retorno < 0.95,
		"duck ataque=%.2f retorno=%.2f" % [duck_rapido, duck_retorno])
	trilha.call("sair")
	for k: int in 30:
		trilha.call("_process", 0.1)
	_ok("244b trilha sai e para",
		not bool((trilha.call("estado") as Dictionary)["dentro"]),
		"dentro=false apos sair")
	var cafe_dados: Dictionary = {}
	for acao: String in ["pegar", "pousar", "colher"]:
		var stream: AudioStreamWAV = Audio.cafe_som(acao, 0)
		cafe_dados[acao] = stream.data
		_ok("246 cafe " + acao, _rms_pico(_pcm(stream)).x > 0.008
			and _rms_pico(_pcm(stream)).y <= 0.95,
			"rms=%.3f" % _rms_pico(_pcm(stream)).x)
	_ok("246 cafe acoes distintas",
		cafe_dados["pegar"] != cafe_dados["pousar"]
		and cafe_dados["pousar"] != cafe_dados["colher"], "3 acoes")
	var sorver: AudioStreamWAV = Audio.cafe_sorver(0)
	_ok("247 cafe sorver", _rms_pico(_pcm(sorver)).x > 0.008
		and sorver.get_length() > 1.2,
		"dur=%.2f rms=%.3f" % [sorver.get_length(),
			_rms_pico(_pcm(sorver)).x])

	# ---- 248-257. Rua viva
	var moto: AudioStreamWAV = Audio.moto_passando_longe(0)
	var f0_moto_ini: float = _f0_janela(moto, 1.5, 0.3)
	var f0_moto_fim: float = _f0_janela(moto, 3.1, 0.3)
	_ok("248 moto Doppler", _rms_pico(_pcm(moto)).x > 0.01
		and f0_moto_ini > f0_moto_fim,
		"f0 passagem=%.0f depois=%.0f rms=%.3f" % [f0_moto_ini,
			f0_moto_fim, _rms_pico(_pcm(moto)).x])
	var freio: AudioStreamWAV = Audio.carro_freando_longe(0)
	_ok("249 carro freando chiado",
		_agudo_janela(freio, 1.6, 2.4) > _agudo_janela(freio, 0.2, 1.0)
		and _rms_pico(_pcm(freio)).y <= 0.95,
		"agudo freio=%.3f motor=%.3f" % [
			_agudo_janela(freio, 1.6, 2.4),
			_agudo_janela(freio, 0.2, 1.0)])
	var criancas: AudioStreamWAV = Audio.criancas_sacada(0)
	_ok("250 criancas sacada com bola",
		_rms_pico(_pcm(criancas)).x > 0.01
		and criancas.data != Audio.criancas_longe().data,
		"rms=%.3f dur=%.1f" % [_rms_pico(_pcm(criancas)).x,
			criancas.get_length()])
	var cachorro: AudioStreamWAV = Audio.cachorro_perto(0)
	_ok("251 cachorro perto coleira",
		_rms_pico(_pcm(cachorro)).x
			> _rms_pico(_pcm(Audio.cachorro_longe(0))).x * 0.8
		and cachorro.data != Audio.cachorro_longe(0).data,
		"rms perto=%.3f longe=%.3f" % [_rms_pico(_pcm(cachorro)).x,
			_rms_pico(_pcm(Audio.cachorro_longe(0))).x])
	var sininho: AudioStreamWAV = Audio.sininho_bicicleta(0)
	_ok("252 sininho bicicleta", _agudo(sininho) > 0.08
		and _rms_pico(_pcm(sininho)).x > 0.008,
		"agudo=%.3f rms=%.3f" % [_agudo(sininho),
			_rms_pico(_pcm(sininho)).x])
	var conversa: AudioStreamWAV = Audio.conversa_vizinhos(0)
	_ok("253 conversa vizinhos turnos",
		_rms_janela(conversa, 0.4, 2.2) > 0.008
		and _rms_janela(conversa, 3.2, 4.4) > 0.008
		and conversa.get_length() > 6.0,
		"rms turno1=%.3f turno2=%.3f" % [
			_rms_janela(conversa, 0.4, 2.2),
			_rms_janela(conversa, 3.2, 4.4)])
	var torcida: AudioStreamWAV = Audio.torcida_longe(0)
	_ok("254 torcida longe incha",
		_rms_janela(torcida, 2.7, 3.7) > _rms_janela(torcida, 0.2, 1.0),
		"rms lance=%.3f murmuro=%.3f" % [
			_rms_janela(torcida, 2.7, 3.7),
			_rms_janela(torcida, 0.2, 1.0)])
	var onibus: AudioStreamWAV = Audio.onibus_longe(0)
	_ok("255 onibus freio de ar",
		_agudo_janela(onibus, 2.8, 3.5) > _agudo_janela(onibus, 0.4, 1.4)
		and _rms_pico(_pcm(onibus)).x > 0.01,
		"agudo freio_ar=%.3f diesel=%.3f" % [
			_agudo_janela(onibus, 2.8, 3.5),
			_agudo_janela(onibus, 0.4, 1.4)])
	var rua: AudioStreamWAV = Audio.rua_noite_loop()
	var arvore: AudioStreamWAV = Audio.arvore_rua_loop()
	_ok("256 rua noite loop", rua.loop_mode
		!= AudioStreamWAV.LOOP_DISABLED and rua.get_length() > 12.0
		and _rms_pico(_pcm(rua)).x > 0.015,
		"dur=%.1f rms=%.3f" % [rua.get_length(),
			_rms_pico(_pcm(rua)).x])
	var emissor_rua: AudioStreamPlayer3D = \
		Audio.criar_emissor_localizado("rua_noite", Vector3(0, 3, -18))
	var emissor_arvore: AudioStreamPlayer3D = \
		Audio.criar_emissor_localizado("arvore_rua", Vector3(6, 4, -10))
	_ok("257 arvore loop + emissores rua", arvore.loop_mode
		!= AudioStreamWAV.LOOP_DISABLED
		and emissor_rua != null and emissor_arvore != null,
		"arvore dur=%.1f emissores criados" % arvore.get_length())
	add_child(emissor_rua)
	add_child(emissor_arvore)

	# ---- 258-262. Comodos a noite
	var comodo_dados: Dictionary = {}
	var numero: int = 258
	for comodo: String in Audio.COMODOS_NOITE:
		var stream: AudioStreamWAV = Audio.ambiente_comodo_noite(comodo)
		comodo_dados[comodo] = stream.data
		var emissor: AudioStreamPlayer3D = \
			Audio.criar_emissor_localizado(comodo + "_noite",
				Vector3(2, 1.5, 0))
		_ok("%d comodo %s noite" % [numero, comodo],
			stream.loop_mode != AudioStreamWAV.LOOP_DISABLED
			and _rms_pico(_pcm(stream)).x > 0.015
			and _rms_pico(_pcm(stream)).y <= 0.55
			and emissor != null,
			"rms=%.3f pico=%.3f emissor=%s bus=%s" % [
				_rms_pico(_pcm(stream)).x, _rms_pico(_pcm(stream)).y,
				comodo + "_noite", String(emissor.bus)])
		add_child(emissor)
		numero += 1
	var comodos_distintos: bool = true
	for a: String in comodo_dados:
		for b: String in comodo_dados:
			if a < b and comodo_dados[a] == comodo_dados[b]:
				comodos_distintos = false
	_ok("258-262 comodos distintos", comodos_distintos, "5 comodos")

	# ---- 263-270. Inspecao extra + TV/radio
	numero = 263
	for tipo: String in ["foto_album", "tocar_quadro",
			"corda_solta_violao", "grade_papagaio"]:
		var stream: AudioStreamWAV = Audio.inspecao_extra(tipo, 0)
		_ok("%d inspecao %s" % [numero, tipo],
			_rms_pico(_pcm(stream)).x > 0.008
			and _rms_pico(_pcm(stream)).y <= 0.95,
			"rms=%.3f pico=%.3f" % [_rms_pico(_pcm(stream)).x,
				_rms_pico(_pcm(stream)).y])
		numero += 1
	var tv_on: AudioStreamWAV = Audio.tv_ligar()
	var tv_off: AudioStreamWAV = Audio.tv_desligar()
	var tv_canal: AudioStreamWAV = Audio.tv_trocar_canal(0)
	var sintonia: AudioStreamWAV = Audio.radio_sintonizar(0)
	_ok("267 tv ligar", _rms_janela(tv_on, 1.0, 1.9) > 0.01
		and tv_on.data != tv_off.data,
		"rms jornal=%.3f" % _rms_janela(tv_on, 1.0, 1.9))
	_ok("268 tv desligar colapsa",
		_rms_janela(tv_off, 0.7, 1.05) < _rms_janela(tv_off, 0.0, 0.3),
		"rms inicio=%.3f fim=%.3f" % [_rms_janela(tv_off, 0.0, 0.3),
			_rms_janela(tv_off, 0.7, 1.05)])
	_ok("269 tv trocar canal", _agudo_janela(tv_canal, 0.0, 0.3)
		> _agudo_janela(tv_canal, 0.45, 0.9),
		"agudo estatica=%.3f vinheta=%.3f" % [
			_agudo_janela(tv_canal, 0.0, 0.3),
			_agudo_janela(tv_canal, 0.45, 0.9)])
	_ok("270 radio sintonizar", sintonia.get_length() > 3.0
		and _rms_pico(_pcm(sintonia)).x > 0.01
		and sintonia.data != tv_canal.data,
		"dur=%.1f rms=%.3f" % [sintonia.get_length(),
			_rms_pico(_pcm(sintonia)).x])

	# ---- 271. Ducking por prioridade
	var mix: Node = Audio.criar_duck_prioridades()
	add_child(mix)
	mix.call("registrar", "ambiente", 0)
	mix.call("registrar", "trilha", 1)
	mix.call("registrar", "inspecao", 2)
	mix.call("registrar", "voz", 3)
	mix.call("definir_ativo", "voz", true)
	for k: int in 10:
		mix.call("_process", 0.05)
	_ok("271 ducking prioridades voz manda",
		float(mix.call("ganho_de", "ambiente")) < 0.15
		and float(mix.call("ganho_de", "trilha")) < 0.3
		and float(mix.call("ganho_de", "voz")) == 1.0,
		"ambiente=%.2f trilha=%.2f voz=%.2f" % [
			float(mix.call("ganho_de", "ambiente")),
			float(mix.call("ganho_de", "trilha")),
			float(mix.call("ganho_de", "voz"))])
	mix.call("definir_ativo", "voz", false)
	mix.call("_process", 0.1)
	var retorno_lento: float = float(mix.call("ganho_de", "ambiente"))
	for k: int in 40:
		mix.call("_process", 0.1)
	_ok("271 ducking retorno lento",
		retorno_lento < 0.5
		and float(mix.call("ganho_de", "ambiente")) > 0.95,
		"apos 0,1s=%.2f apos 4s=%.2f" % [retorno_lento,
			float(mix.call("ganho_de", "ambiente"))])

	# ---- 272-275. Cache/performance
	for k: int in 30:
		Audio.voz_fala("marley",
			"Frase numero %d pra encher o cache de voz da cena." % k,
			2.5)
	var metricas: Dictionary = Audio.metricas_voz()
	_ok("272 cache voz teto entradas e bytes",
		int(metricas["cache_voz_entradas"])
			<= int(metricas["teto_cache_voz"])
		and int(metricas["cache_voz_bytes"])
			<= int(metricas["teto_cache_voz_bytes"]),
		"entradas=%d bytes=%d teto_bytes=%d" % [
			int(metricas["cache_voz_entradas"]),
			int(metricas["cache_voz_bytes"]),
			int(metricas["teto_cache_voz_bytes"])])
	var trim_a: AudioStreamWAV = Audio.passos_comodo("sala", 0)
	for comodo2: String in ["cozinha", "quarto", "banheiro",
			"corredor", "garagem", "quintal", "varanda"]:
		Audio.passos_comodo(comodo2, 1)
	_ok("272 cache trim LRU nao limpa tudo",
		Audio.passos_comodo("sala", 0) == trim_a,
		"mesma instancia apos outros trims")
	var enfileiradas: int = Audio.enfileirar_voz_lote([
		["marley", "MARLEY: Já vou descer!", 1.4, "auto"],
		["marquise", "MARQUISE: O jantar tá pronto.", 1.8, "auto"],
		["kaick", "KAICK: Corre, rápido!", 1.2, "auto"]])
	var restantes: int = Audio.preaquecer_voz_passo()
	_ok("273 preaquecer voz incremental", enfileiradas == 3
		and restantes == 2
		and int(Audio.metricas_voz()["fila_voz_restante"]) == 2,
		"enfileiradas=%d restantes=%d" % [enfileiradas, restantes])
	Audio.preaquecer_voz_passo()
	Audio.preaquecer_voz_passo()
	metricas = Audio.metricas_voz()
	_ok("274 metricas tempo de sintese",
		int(metricas["sinteses_voz"]) > 0
		and float(metricas["tempo_sintese_voz_ms_media"]) >= 0.0
		and float(metricas["tempo_sintese_voz_ms_media"]) < 450.0,
		"sinteses=%d media=%.1fms" % [
			int(metricas["sinteses_voz"]),
			float(metricas["tempo_sintese_voz_ms_media"])])
	var t0: int = Time.get_ticks_msec()
	var prontos: int = Audio.preaquecer_500_voz()
	var ms_pacote: int = Time.get_ticks_msec() - t0
	_ok("275 preaquecer pacote 500", prontos >= 30,
		"%d sons em %d ms (cache quente)" % [prontos, ms_pacote])

	print("QA_500_VOZ falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
