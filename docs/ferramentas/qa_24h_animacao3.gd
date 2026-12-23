extends Node3D
## QA Onda 3 animacao/rostos (24h): animacoes novas da casa
## (pegar/colocar, janela, luz, higiene, emocao corporal, escada
## de lado/pesado, degrau, chao cruzado, porta/quadro/papagaio),
## expressoes novas com postura, gestos do diretor, idle 21-26,
## assinatura idle por personagem, escada aprofundada, maos
## (apontar com indicador estendido, pinca, palma), conversa/
## escuta/risada, transicao com limitador por junta e rosto
## ancorado (pecas recuadas/coladas, oculos alinhado).
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao3.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao3.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D

const NOVAS: Array = ["pegar_mochila_chao", "colocar_mochila_chao",
	"abrir_janela", "fechar_janela", "acender_luz", "apagar_luz",
	"encher_copo", "lavar_maos", "secar_maos", "pentear_cabelo",
	"escovar_dentes", "bocejar", "espirrar", "solucar", "rir_mesa",
	"chorar_contido", "consolar", "segurar_mao", "apontar_longe",
	"escutar_porta", "espiar_janela", "pegar_caixa_chao",
	"colocar_caixa_chao", "segurar_caixa", "sentar_degrau",
	"levantar_degrau", "descer_escada_lado", "subir_escada_pesado",
	"trancar_porta", "destrancar_porta", "pendurar_quadro",
	"alimentar_papagaio", "procurar_bolso", "sentar_chao_cruzado"]
const EXPR_NOVAS: Array = ["ansiedade", "panico", "luto",
	"gratidao", "frustracao", "curiosidade", "tedio", "serenidade"]
const GESTOS_DIRETOR: Array = ["silencio_dedo", "escuta_so",
	"respira_fundo", "segura_ai", "por_favor", "desculpa_maos",
	"olha_ali", "tanto_faz"]
const ELENCO: Array = ["marley", "amaric", "marquise", "josias",
	"kaick", "vizinha"]

func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)

func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_anims()
		await _testar_expressoes()
		await _testar_gestos_diretor()
		await _testar_idle_novos()
		await _testar_assinatura_idle()
		await _testar_escada()
		await _testar_maos()
		await _testar_conversa()
		await _testar_transicao()
		await _testar_rosto()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO3 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)

func _montar_cena() -> void:
	_cam = Camera3D.new()
	_cam.fov = 42.0
	add_child(_cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, -28, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.78, 0.71)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.81, 0.74)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(30, 16)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.62, 0.55, 0.47)
	chao.material_override = mat_chao
	add_child(chao)
	_p = Personagem.new()
	add_child(_p)
	_p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	_esc = _p.find_child("Esqueleto", true, false)

func _osso_pos(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO

func _osso_euler(nome: String) -> Vector3:
	var i: int = _esc.find_bone(nome)
	return _esc.get_bone_pose_rotation(i).get_euler() if i >= 0 \
		else Vector3.ZERO

func _dedo(nome: String) -> float:
	var i: int = _esc.find_bone(nome)
	return absf(_esc.get_bone_pose_rotation(i).get_euler().z) \
		if i >= 0 else 0.0

func _reset() -> void:
	_p.call("parar_animacao")
	_p.set("velocidade_visual", 0.0)
	_p.set("velocidade_local", Vector2.ZERO)
	_p.set("inclinacao_terreno", Vector2.ZERO)
	_p.set("sentado", false)
	_p.set("falando", false)
	_p.set("rindo", false)
	_p.set("gesticulando", false)
	_p.call("definir_expressao", "neutro", 1.0)
	_p.call("limpar_olhar")
	_p.position = Vector3.ZERO
	_p.rotation = Vector3.ZERO
	await _frames(35)

func _testar_anims() -> void:
	var disponiveis: Array = _p.call("animacoes_disponiveis")
	for nome: String in NOVAS:
		_ok(nome in disponiveis, "nova registrada " + nome)
		var tocou: bool = bool(_p.call("tocar_animacao", nome))
		var amostras: Dictionary = {"pulso_d": [], "pulso_e": [],
			"cabeca": [], "tornozelo_d": []}
		var dedo_max: float = 0.0
		for i: int in 170:
			await get_tree().process_frame
			if i % 8 == 0:
				for bn: String in amostras.keys():
					(amostras[bn] as Array).append(_osso_pos(bn))
			for dn: String in ["indicador_d", "medio_d",
					"indicador_e", "medio_e", "polegar_d"]:
				dedo_max = maxf(dedo_max, _dedo(dn))
		var var_max: float = 0.0
		for bn: String in amostras.keys():
			var lista: Array = amostras[bn]
			var lo: Vector3 = lista[0]
			var hi: Vector3 = lista[0]
			for a: Vector3 in lista:
				lo = lo.min(a)
				hi = hi.max(a)
			var_max = maxf(var_max, (hi - lo).length())
		_ok(tocou and var_max > 0.035, "nova move " + nome,
			"desvio=%.3fm" % var_max)
		_ok(dedo_max > 0.08, "nova dedos " + nome,
			"dedo=%.2frad" % dedo_max)
		await _reset()

func _testar_expressoes() -> void:
	var sob: Node3D = _p.find_child("SobrancelhaE", true, false)
	var boca: Node3D = _p.find_child("Boca", true, false)
	await _reset()
	var y0: float = sob.position.y
	var b0: Vector3 = boca.scale
	var cab0: float = _osso_euler("cabeca").x
	var tronco0: float = _osso_euler("tronco").x
	for nome: String in EXPR_NOVAS:
		var aceitou: bool = bool(_p.call("definir_expressao", nome, 1.0))
		await _frames(60)
		var dy: float = absf(sob.position.y - y0)
		var db: float = boca.scale.distance_to(b0)
		var dc: float = absf(_osso_euler("cabeca").x - cab0)
		var dt: float = absf(_osso_euler("tronco").x - tronco0)
		_ok(aceitou and (dy > 0.0008 or db > 0.03 or dc > 0.02),
			"expressao " + nome,
			"dy=%.4f dboca=%.3f dcab=%.3f" % [dy, db, dc])
		_ok(dt > 0.012 or dc > 0.035, "postura " + nome,
			"dtronco=%.3f dcab=%.3f" % [dt, dc])
		_p.call("definir_expressao", "neutro", 1.0)
		await _frames(45)

func _testar_gestos_diretor() -> void:
	_p.set("gestos_idle", false)
	for nome: String in GESTOS_DIRETOR:
		await _reset()
		var antes: Vector3 = _osso_pos("pulso_d")
		var cab_antes: Vector3 = _osso_pos("cabeca")
		_p.set("gesto_pedido", nome)
		var desvio: float = 0.0
		for i: int in 140:
			await get_tree().process_frame
			desvio = maxf(desvio, _osso_pos("pulso_d").distance_to(antes))
			desvio = maxf(desvio, _osso_pos("cabeca").distance_to(cab_antes))
		_ok(desvio > 0.03, "gesto diretor " + nome,
			"desvio=%.3fm" % desvio)
	_p.set("gestos_idle", true)

func _testar_idle_novos() -> void:
	_p.set("gestos_idle", true)
	for g: int in [21, 22, 23, 24, 25, 26]:
		await _reset()
		if g in [21, 22, 26]:
			_p.set("sentado", true)
			await _frames(70)
		var antes: Vector3 = _osso_pos("pulso_d")
		var cab_antes: Vector3 = _osso_pos("cabeca")
		var pe_antes: Vector3 = _osso_pos("tornozelo_e")
		_p.set("_gesto", g)
		_p.set("_gesto_t", 0.0)
		_p.set("_gesto_dur", 3.2)
		_p.set("_gesto_saindo", false)
		_p.set("_gesto_espelho", false)
		var desvio: float = 0.0
		for i: int in 150:
			await get_tree().process_frame
			desvio = maxf(desvio, _osso_pos("pulso_d").distance_to(antes))
			desvio = maxf(desvio, _osso_pos("cabeca").distance_to(cab_antes))
			desvio = maxf(desvio, _osso_pos("tornozelo_e").distance_to(pe_antes))
		_ok(desvio > 0.03, "idle novo %d" % g, "desvio=%.3fm" % desvio)
		_p.set("_gesto", 0)
		_p.set("_gesto_peso", 0.0)
		_p.set("sentado", false)

func _medir_idle(id: String) -> Dictionary:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": id, "altura": 1.75, "lod": "perto"})
	q.set("gestos_idle", false)
	# Olhar travado: sem isto o vagueio aleatorio do olhar
	# polui a media de pitch da cabeca (ruido entre execucoes).
	q.set("_olhar_t", 999.0)
	q.set("_olhar_alvo", Vector2.ZERO)
	q.set("_olhar_atual", Vector2.ZERO)
	var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
	var raiz_q: Node3D = q.find_child("CorpoMint", true, false)
	var i_cab: int = esc_q.find_bone("cabeca")
	var i_tronco: int = esc_q.find_bone("tronco")
	var i_pulso: int = esc_q.find_bone("pulso_d")
	var i_pulso_e: int = esc_q.find_bone("pulso_e")
	var cab_soma: float = 0.0
	var tronco_soma: float = 0.0
	var raiz_lo: float = 9.0
	var raiz_hi: float = -9.0
	var pulso_y_max: float = -9.0
	var pulso_e_y_max: float = -9.0
	var n: int = 0
	for i: int in 540:
		await get_tree().process_frame
		if i < 60:
			continue
		cab_soma += esc_q.get_bone_pose_rotation(i_cab).get_euler().x
		tronco_soma += esc_q.get_bone_pose_rotation(i_tronco) \
			.get_euler().x
		raiz_lo = minf(raiz_lo, raiz_q.position.y)
		raiz_hi = maxf(raiz_hi, raiz_q.position.y)
		pulso_y_max = maxf(pulso_y_max,
			esc_q.get_bone_global_pose(i_pulso).origin.y)
		pulso_e_y_max = maxf(pulso_e_y_max,
			esc_q.get_bone_global_pose(i_pulso_e).origin.y)
		n += 1
	var out: Dictionary = {"cabeca": cab_soma / maxf(n, 1),
		"tronco": tronco_soma / maxf(n, 1),
		"raiz_var": raiz_hi - raiz_lo,
		"pulso_y": pulso_y_max, "pulso_e_y": pulso_e_y_max}
	q.queue_free()
	await _frames(3)
	return out

func _testar_assinatura_idle() -> void:
	var m: Dictionary = {}
	for id: String in ELENCO:
		m[id] = await _medir_idle(id)
		print("assinatura idle ", id, " ", m[id])
	_ok(float(m["josias"]["tronco"]) > float(m["kaick"]["tronco"]) + 0.02,
		"idle tronco josias>kaick",
		"josias=%.3f kaick=%.3f" % [m["josias"]["tronco"],
			m["kaick"]["tronco"]])
	_ok(float(m["kaick"]["raiz_var"]) > float(m["amaric"]["raiz_var"]) + 0.004,
		"idle bounce kaick>amaric",
		"kaick=%.3f amaric=%.3f" % [m["kaick"]["raiz_var"],
			m["amaric"]["raiz_var"]])
	_ok(float(m["marquise"]["pulso_e_y"]) > float(m["vizinha"]["pulso_e_y"]) + 0.05,
		"idle mao cabelo marquise>vizinha",
		"marquise=%.3f vizinha=%.3f" % [m["marquise"]["pulso_e_y"],
			m["vizinha"]["pulso_e_y"]])
	_ok(float(m["vizinha"]["cabeca"]) > float(m["amaric"]["cabeca"]) + 0.015,
		"idle cabeca vizinha>amaric",
		"vizinha=%.3f amaric=%.3f" % [m["vizinha"]["cabeca"],
			m["amaric"]["cabeca"]])

func _testar_escada() -> void:
	# Subindo com inclinacao + degraus avisados: joelho lidera,
	# mao direita procura corrimao, tronco transfere peso.
	await _reset()
	_p.set("velocidade_visual", 1.05)
	_p.set("inclinacao_terreno", Vector2(0.55, 0.0))
	var joelho_max: float = 0.0
	var pulso_x_max: float = -9.0
	var tronco_roll_var: float = 0.0
	var roll_lo: float = 9.0
	var roll_hi: float = -9.0
	for i: int in 360:
		if i % 30 == 0:
			_p.call("avisar_degrau", 0.17)
		await get_tree().process_frame
		joelho_max = maxf(joelho_max, _osso_euler("joelho_e").x)
		joelho_max = maxf(joelho_max, _osso_euler("joelho_d").x)
		pulso_x_max = maxf(pulso_x_max, _osso_pos("pulso_d").x)
		var roll: float = _osso_euler("tronco").z
		roll_lo = minf(roll_lo, roll)
		roll_hi = maxf(roll_hi, roll)
	tronco_roll_var = roll_hi - roll_lo
	print("escada sobe joelho=%.2f pulso_x=%.3f roll_var=%.3f"
		% [joelho_max, pulso_x_max, tronco_roll_var])
	_ok(joelho_max > 0.9, "escada sobe joelho", "%.2f" % joelho_max)
	_ok(pulso_x_max > 0.30, "escada corrimao mao lateral",
		"pulso_x=%.3f" % pulso_x_max)
	_ok(tronco_roll_var > 0.04, "escada transfere peso tronco",
		"roll_var=%.3f" % tronco_roll_var)
	# Descendo: ponta alcanca (tornozelo), bracos abrem equilibrio.
	await _reset()
	_p.set("velocidade_visual", 1.0)
	_p.set("inclinacao_terreno", Vector2(-0.55, 0.0))
	var tornozelo_max: float = 0.0
	var abertura_max: float = 0.0
	for i: int in 360:
		if i % 30 == 0:
			_p.call("avisar_degrau", -0.17)
		await get_tree().process_frame
		tornozelo_max = maxf(tornozelo_max, _osso_euler("tornozelo_e").x)
		tornozelo_max = maxf(tornozelo_max, _osso_euler("tornozelo_d").x)
		abertura_max = maxf(abertura_max,
			_osso_pos("pulso_d").x - _osso_pos("pulso_e").x)
	print("escada desce tornozelo=%.2f abertura=%.3f"
		% [tornozelo_max, abertura_max])
	_ok(tornozelo_max > 0.45, "escada desce ponta alcanca",
		"%.2f" % tornozelo_max)
	_ok(abertura_max > 0.62, "escada desce bracos equilibrio",
		"abertura=%.3f" % abertura_max)
	_p.set("inclinacao_terreno", Vector2.ZERO)
	_p.set("velocidade_visual", 0.0)

func _testar_maos() -> void:
	# Apontar: indicador estendido, medio/anelar fechados.
	await _reset()
	_p.call("tocar_animacao", "apontar_longe")
	await _frames(150)
	var ind: float = _dedo("indicador_d")
	var med: float = _dedo("medio_d")
	print("apontar indicador=%.3f medio=%.3f" % [ind, med])
	_ok(med > ind + 0.18, "apontar indicador estendido",
		"ind=%.3f med=%.3f" % [ind, med])
	# Acender luz: indicador aperta o interruptor.
	await _reset()
	_p.call("tocar_animacao", "acender_luz")
	var ind_max: float = 0.0
	var med_max: float = 0.0
	for i: int in 150:
		await get_tree().process_frame
		ind_max = maxf(ind_max, _dedo("indicador_d"))
		med_max = maxf(med_max, _dedo("medio_d"))
	_ok(med_max > 0.15, "acender luz dedos", "med=%.3f" % med_max)
	# Segurar mao: polegar alisa (oscila) segurando.
	await _reset()
	_p.call("tocar_animacao", "segurar_mao")
	await _frames(120)
	var pol_lo: float = 9.0
	var pol_hi: float = -9.0
	for i: int in 180:
		await get_tree().process_frame
		var pol: float = _dedo("polegar_d")
		pol_lo = minf(pol_lo, pol)
		pol_hi = maxf(pol_hi, pol)
	print("segurar mao polegar var=%.3f" % (pol_hi - pol_lo))
	_ok(pol_hi - pol_lo > 0.03, "segurar mao polegar alisa",
		"var=%.3f" % (pol_hi - pol_lo))
	# Lavar maos: dedos das duas maos alternam.
	await _reset()
	_p.call("tocar_animacao", "lavar_maos")
	var dif_lo: float = 9.0
	var dif_hi: float = -9.0
	for i: int in 220:
		await get_tree().process_frame
		var dif: float = _dedo("indicador_d") - _dedo("indicador_e")
		dif_lo = minf(dif_lo, dif)
		dif_hi = maxf(dif_hi, dif)
	print("lavar maos dif dedos var=%.3f" % (dif_hi - dif_lo))
	_ok(dif_hi - dif_lo > 0.08, "lavar maos dedos alternam",
		"var=%.3f" % (dif_hi - dif_lo))
	# Pegar caixa: raiz desce no contato e joelho dobra (peso).
	await _reset()
	var raiz0: float = (_p.find_child("CorpoMint", true, false)
		as Node3D).position.y
	_p.call("tocar_animacao", "pegar_caixa_chao")
	var raiz_min: float = raiz0
	var joelho_max: float = 0.0
	for i: int in 200:
		await get_tree().process_frame
		raiz_min = minf(raiz_min, (_p.find_child("CorpoMint",
			true, false) as Node3D).position.y)
		joelho_max = maxf(joelho_max, _osso_euler("joelho_e").x)
		joelho_max = maxf(joelho_max, _osso_euler("joelho_d").x)
	print("pegar caixa raiz_min=%.3f joelho=%.2f" % [raiz_min, joelho_max])
	_ok(raiz_min < raiz0 - 0.18 and joelho_max > 0.7,
		"pegar caixa peso no corpo",
		"raiz=%.3f joelho=%.2f" % [raiz_min, joelho_max])
	# Sentar degrau liga sentado; levantar degrau desliga.
	await _reset()
	_p.call("tocar_animacao", "sentar_degrau")
	await _frames(220)
	_ok(bool(_p.get("sentado")), "sentar degrau liga sentado")
	_p.call("tocar_animacao", "levantar_degrau")
	await _frames(30)
	_ok(not bool(_p.get("sentado")), "levantar degrau desliga sentado")

func _testar_conversa() -> void:
	await _reset()
	_p.set("falando", true)
	_p.set("gesticulando", true)
	var posicoes: Dictionary = {}
	var pulso_ini: Vector3 = _osso_pos("pulso_d")
	var desvio: float = 0.0
	for i: int in 480:
		await get_tree().process_frame
		if i % 6 == 0:
			var p: Vector3 = _osso_pos("pulso_d")
			posicoes["%d,%d,%d" % [int(p.x * 14), int(p.y * 14),
				int(p.z * 14)]] = true
			desvio = maxf(desvio, p.distance_to(pulso_ini))
	_ok(desvio > 0.10 and posicoes.size() >= 10,
		"conversa gestos variados",
		"desvio=%.3f posicoes=%d" % [desvio, posicoes.size()])
	_p.set("falando", false)
	_p.set("gesticulando", false)
	# Escuta: olhar p/ frente, cabeca faz backchannel (pitch varia).
	await _reset()
	_p.call("olhar_para", Vector3(0, 1.6, 2.0))
	var pitch_lo: float = 9.0
	var pitch_hi: float = -9.0
	for i: int in 420:
		await get_tree().process_frame
		if i < 60:
			continue
		var pitch: float = _osso_euler("cabeca").x
		pitch_lo = minf(pitch_lo, pitch)
		pitch_hi = maxf(pitch_hi, pitch)
	print("escuta pitch var=%.3f" % (pitch_hi - pitch_lo))
	_ok(pitch_hi - pitch_lo > 0.035, "escuta backchannel cabeca",
		"var=%.3f" % (pitch_hi - pitch_lo))
	_p.call("limpar_olhar")
	# Risada: ombros tremem em rajadas.
	await _reset()
	_p.set("rindo", true)
	var omb_lo: float = 9.0
	var omb_hi: float = -9.0
	for i: int in 300:
		await get_tree().process_frame
		if i < 40:
			continue
		var oy: float = _osso_pos("pulso_e").y
		omb_lo = minf(omb_lo, oy)
		omb_hi = maxf(omb_hi, oy)
	print("risada pulso_e y var=%.3f" % (omb_hi - omb_lo))
	_ok(omb_hi - omb_lo > 0.03, "risada ombros rajada",
		"var=%.3f" % (omb_hi - omb_lo))
	_p.set("rindo", false)

func _testar_transicao() -> void:
	var pares: Array = [["espreguicar", "sentar_degrau"],
		["sentar_degrau", "levantar_degrau"],
		["levantar_degrau", "cobrir_rosto"],
		["cobrir_rosto", "descer_escada_lado"],
		["segurar_caixa", "sentar_chao_cruzado"],
		["chorar_contido", "rir_mesa"]]
	for par: Array in pares:
		await _reset()
		_p.call("tocar_animacao", par[0])
		await _frames(100)
		_p.call("tocar_animacao", par[1])
		var ant: Dictionary = {}
		for jn: String in ["ombro_d", "ombro_e", "quadril_e",
				"tronco", "cabeca", "cotovelo_d", "pulso_d"]:
			ant[jn] = _esc.get_bone_pose_rotation(_esc.find_bone(jn))
		var salto: float = 0.0
		var salto_cab: float = 0.0
		for i: int in 120:
			await get_tree().process_frame
			for jn: String in ant.keys():
				var atual: Quaternion = _esc.get_bone_pose_rotation(
					_esc.find_bone(jn))
				var ang: float = (ant[jn] as Quaternion).angle_to(atual)
				salto = maxf(salto, ang)
				if jn == "cabeca":
					salto_cab = maxf(salto_cab, ang)
				ant[jn] = atual
		_ok(salto < 0.30, "transicao %s->%s" % [par[0], par[1]],
			"salto_max=%.3frad/frame" % salto)
		_ok(salto_cab < 0.22, "transicao cabeca suave %s->%s"
			% [par[0], par[1]], "salto_cab=%.3f" % salto_cab)

func _peca(q: Node3D, nome: String) -> Node3D:
	return q.find_child(nome, true, false) as Node3D

func _testar_rosto() -> void:
	# Kaick: ponte dos oculos alinhada aos aros, haste ate a orelha.
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": "kaick", "altura": 1.75,
		"lod": "perto"})
	await _frames(10)
	var aro: Node3D = _peca(q, "OculosAro1")
	var ponte: Node3D = _peca(q, "OculosPonte")
	var haste: Node3D = _peca(q, "OculosHaste1")
	if aro != null and ponte != null and haste != null:
		var dz: float = absf(ponte.position.z - aro.position.z)
		print("oculos ponte dz=%.4f haste x=%.4f z=%.4f"
			% [dz, haste.position.x, haste.position.z])
		_ok(dz < 0.004, "oculos ponte alinhada aro", "dz=%.4f" % dz)
		_ok(absf(haste.position.x) < 0.075,
			"oculos haste junto a cabeca",
			"x=%.4f" % haste.position.x)
	else:
		_ok(false, "oculos pecas existem")
	# Sobrancelha/labio/palpebra colados (z local contido).
	var fio: Node3D = _peca(q, "Fio1")
	var labio: Node3D = _peca(q, "LabioSuperior")
	var palpebra: Node3D = _peca(q, "Palpebra")
	if fio != null:
		print("sobrancelha fio z=%.4f escala_z=%.3f"
			% [fio.position.z, fio.scale.z])
		_ok(fio.position.z < -0.005 and fio.scale.z < 0.27,
			"sobrancelha colada", "z=%.4f" % fio.position.z)
	if labio != null:
		print("labio superior z=%.4f" % labio.position.z)
		_ok(labio.position.z < -0.0075, "labio colado",
			"z=%.4f" % labio.position.z)
	if palpebra != null:
		print("palpebra z=%.4f" % palpebra.position.z)
		_ok(palpebra.position.z < 0.014, "palpebra colada",
			"z=%.4f" % palpebra.position.z)
	var costeleta: Node3D = _peca(q, "CosteletaD")
	if costeleta != null:
		print("costeleta x=%.4f z=%.4f"
			% [costeleta.position.x, costeleta.position.z])
		_ok(absf(costeleta.position.x) < 0.080,
			"costeleta junto a cabeca",
			"x=%.4f" % costeleta.position.x)
	q.queue_free()
	await _frames(3)
	# Marquise: cabelo comprido lateral nao flutua longe do rosto.
	var r: Node3D = Personagem.new()
	r.position = Vector3(4, 0, 0)
	add_child(r)
	r.call("montar", {"identidade": "marquise", "altura": 1.68,
		"lod": "perto"})
	await _frames(10)
	var x_max: float = 0.0
	for lado_c: int in 2:
		for j: int in 3:
			var mecha: Node3D = _peca(r, "CabeloLado%d_%d" % [lado_c, j])
			if mecha != null:
				x_max = maxf(x_max, absf(mecha.position.x))
	print("marquise cabelo lado x_max=%.4f" % x_max)
	_ok(x_max > 0.05 and x_max < 0.098,
		"cabelo comprido lateral ancorado", "x_max=%.4f" % x_max)
	r.queue_free()
	await _frames(3)

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao3"
	DirAccess.make_dir_recursive_absolute(dir)
	# Rosto frente + perfil do elenco primeiro (pecas flutuando
	# foi a queixa); render por software e lento, lista enxuta.
	var elenco: Array = []
	for idx: int in ELENCO.size():
		var q: Node3D = Personagem.new()
		q.position = Vector3(-2.5 + float(idx) * 1.0, 0, 0)
		add_child(q)
		q.call("montar", {"identidade": ELENCO[idx],
			"altura": 1.75, "lod": "perto"})
		elenco.append(q)
	await _frames(40)
	_cam.position = Vector3(0.4, 1.62, 3.4)
	_cam.look_at(Vector3(0, 1.45, 0))
	await _salvar(dir, "elenco_frente")
	for q: Node3D in elenco:
		q.rotation.y = PI * 0.5
	await _frames(40)
	_cam.position = Vector3(0.4, 1.62, 3.4)
	_cam.look_at(Vector3(0, 1.45, 0))
	await _salvar(dir, "elenco_perfil")
	for q: Node3D in elenco:
		q.queue_free()
	for nome: String in EXPR_NOVAS:
		await _reset()
		_p.call("definir_expressao", nome, 1.0)
		await _frames(55)
		_cam.position = Vector3(0.06, 1.78, 0.58)
		_cam.look_at(Vector3(0, 1.72, 0.02))
		await _salvar(dir, "expr_" + nome)
	for nome: String in ["apontar_longe", "consolar",
			"descer_escada_lado", "sentar_degrau",
			"sentar_chao_cruzado", "lavar_maos", "bocejar"]:
		await _reset()
		_p.call("tocar_animacao", nome)
		for t: int in 2:
			await _frames(30)
			_cam.position = Vector3(0.85, 1.55, 2.0)
			_cam.look_at(Vector3(0, 1.05, 0))
			await _salvar(dir, "%s_t%d" % [nome, t])

func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
