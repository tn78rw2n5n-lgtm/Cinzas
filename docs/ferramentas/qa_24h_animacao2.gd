extends Node3D
## QA Onda 2 animacao (24h): animacoes novas (escada, 10 objetos,
## celular, abraco, comer/beber, sentar banco), expressoes novas,
## assinatura caminhada/corrida por personagem, pe sem deslizar
## (velocidade do tornozelo no apoio com a raiz andando), transicao
## sem salto (delta maximo de junta/frame trocando de animacao),
## conversa/idle novos e dedos por objeto.
## Headless: godot --headless --fixed-fps 60 --path . \
##   res://docs/ferramentas/qa_24h_animacao2.tscn
## Capturas: xvfb-run godot --rendering-driver opengl3 --path . \
##   res://docs/ferramentas/qa_24h_animacao2.tscn -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D
var _esc: Skeleton3D

const NOVAS: Array = ["subir_escada", "descer_escada",
	"segurar_corrimao", "pegar_caderno", "folhear_caderno",
	"pegar_caixinha", "abrir_caixinha", "examinar_relogio",
	"apoiar_bancada", "pegar_retrato", "devolver_objeto",
	"abracar_forte", "soltar_abraco", "celular_uma_mao",
	"celular_duas_maos", "atender_celular", "guardar_celular",
	"comer_colher", "beber_garrafa", "sentar_banco",
	"levantar_banco", "acenar_cumprimento", "apertar_mao",
	"bater_porta", "cruzar_bracos", "mao_no_peito", "cobrir_rosto",
	"alongar_pescoco_mao"]
const EXPR_NOVAS: Array = ["nojo", "ternura", "orgulho", "culpa",
	"determinacao", "esperanca"]
const GESTOS_DIRETOR: Array = ["contar_dedos", "acalmar_palma",
	"mao_peito", "polegar_atras", "pergunta_palmas", "bater_mesa"]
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
		await _testar_assinatura()
		await _testar_pe_sem_deslizar()
		await _testar_transicao()
		await _testar_sentar_levantar()
		await _testar_conversa()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO2 pass=%d fail=%d" % [_pass, _fail])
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

func _reset() -> void:
	_p.call("parar_animacao")
	_p.set("velocidade_visual", 0.0)
	_p.set("sentado", false)
	_p.set("falando", false)
	_p.set("gesticulando", false)
	_p.call("definir_expressao", "neutro", 1.0)
	_p.position = Vector3.ZERO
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
				var di: int = _esc.find_bone(dn)
				if di >= 0:
					dedo_max = maxf(dedo_max, _esc \
						.get_bone_pose_rotation(di).get_euler().length())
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
	for nome: String in EXPR_NOVAS:
		var aceitou: bool = bool(_p.call("definir_expressao", nome, 1.0))
		await _frames(55)
		var dy: float = absf(sob.position.y - y0)
		var db: float = boca.scale.distance_to(b0)
		var dc: float = absf(_osso_euler("cabeca").x - cab0)
		_ok(aceitou and (dy > 0.0008 or db > 0.03 or dc > 0.02),
			"expressao " + nome,
			"dy=%.4f dboca=%.3f dcab=%.3f" % [dy, db, dc])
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
		for i: int in 130:
			await get_tree().process_frame
			desvio = maxf(desvio, _osso_pos("pulso_d").distance_to(antes))
			desvio = maxf(desvio, _osso_pos("cabeca").distance_to(cab_antes))
		_ok(desvio > 0.03, "gesto diretor " + nome,
			"desvio=%.3fm" % desvio)

func _testar_idle_novos() -> void:
	_p.set("gestos_idle", true)
	# Gestos idle 15..20 forcados pelo estado interno (o sorteio
	# em jogo usa o mesmo caminho).
	for g: int in [15, 16, 17, 18, 19, 20]:
		await _reset()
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

func _medir_marcha(id: String, vel: float) -> Dictionary:
	var q: Node3D = Personagem.new()
	q.position = Vector3(4, 0, 0)
	add_child(q)
	q.call("montar", {"identidade": id, "altura": 1.75, "lod": "perto"})
	q.set("velocidade_visual", vel)
	var esc_q: Skeleton3D = q.find_child("Esqueleto", true, false)
	var i_pulso: int = esc_q.find_bone("pulso_d")
	var i_pe: int = esc_q.find_bone("tornozelo_d")
	var i_tronco: int = esc_q.find_bone("tronco")
	var raiz_q: Node3D = q.find_child("CorpoMint", true, false)
	var pulso_lo: float = 9.0
	var pulso_hi: float = -9.0
	var pe_lo: float = 9.0
	var pe_hi: float = -9.0
	var cab_lo: float = 9.0
	var cab_hi: float = -9.0
	var tronco_soma: float = 0.0
	var n: int = 0
	for i: int in 260:
		await get_tree().process_frame
		if i < 70:
			continue
		var zp: float = esc_q.get_bone_global_pose(i_pulso).origin.z
		pulso_lo = minf(pulso_lo, zp)
		pulso_hi = maxf(pulso_hi, zp)
		var zpe: float = esc_q.get_bone_global_pose(i_pe).origin.z
		pe_lo = minf(pe_lo, zpe)
		pe_hi = maxf(pe_hi, zpe)
		var yc: float = raiz_q.position.y
		cab_lo = minf(cab_lo, yc)
		cab_hi = maxf(cab_hi, yc)
		tronco_soma += esc_q.get_bone_pose_rotation(i_tronco) \
			.get_euler().x
		n += 1
	var out: Dictionary = {"pulso": pulso_hi - pulso_lo,
		"passada": pe_hi - pe_lo, "bob": cab_hi - cab_lo,
		"tronco": tronco_soma / maxf(n, 1)}
	q.queue_free()
	await _frames(3)
	return out

func _testar_assinatura() -> void:
	var andar: Dictionary = {}
	var correr: Dictionary = {}
	for id: String in ELENCO:
		andar[id] = await _medir_marcha(id, 1.4)
		print("assinatura andar ", id, " ", andar[id])
	for id: String in ELENCO:
		correr[id] = await _medir_marcha(id, 3.6)
		print("assinatura correr ", id, " ", correr[id])
	_ok(float(andar["kaick"]["pulso"]) > float(andar["josias"]["pulso"]) + 0.04,
		"assinatura andar pulso kaick>josias")
	_ok(float(andar["marquise"]["pulso"]) > float(andar["amaric"]["pulso"]) + 0.03,
		"assinatura andar pulso marquise>amaric")
	_ok(float(andar["josias"]["passada"]) < float(andar["marley"]["passada"]) - 0.03,
		"assinatura andar passada josias<marley",
		"josias=%.3f marley=%.3f" % [andar["josias"]["passada"],
			andar["marley"]["passada"]])
	_ok(float(andar["amaric"]["bob"]) < float(andar["kaick"]["bob"]),
		"assinatura andar bob amaric<kaick",
		"amaric=%.3f kaick=%.3f" % [andar["amaric"]["bob"],
			andar["kaick"]["bob"]])
	_ok(float(correr["kaick"]["tronco"]) > float(correr["josias"]["tronco"]) + 0.03,
		"assinatura correr tronco kaick>josias",
		"kaick=%.3f josias=%.3f" % [correr["kaick"]["tronco"],
			correr["josias"]["tronco"]])
	_ok(float(correr["marley"]["passada"]) > float(correr["josias"]["passada"]) + 0.05,
		"assinatura correr passada marley>josias")
	for id: String in ELENCO:
		_ok(float(andar[id]["pulso"]) > 0.08
			and float(correr[id]["passada"]) > float(andar[id]["passada"]),
			"marcha real " + id)

func _testar_pe_sem_deslizar() -> void:
	# Raiz anda de verdade (+Z); no apoio o tornozelo tem que ficar
	# quase parado no mundo. Mede |vz| medio do pe baixo (apoio).
	for vel: float in [1.4, 3.6]:
		await _reset()
		_p.set("velocidade_visual", vel)
		await _frames(80)
		var ant_e: Vector3 = _osso_pos("tornozelo_e") + _p.global_position
		var ant_d: Vector3 = _osso_pos("tornozelo_d") + _p.global_position
		var soma: float = 0.0
		var soma_sinal: float = 0.0
		var amostras: int = 0
		var pior: float = 0.0
		for i: int in 300:
			_p.position.z += vel / 60.0
			await get_tree().process_frame
			var pe_e: Vector3 = _osso_pos("tornozelo_e") + _p.global_position
			var pe_d: Vector3 = _osso_pos("tornozelo_d") + _p.global_position
			var fase: float = fmod(float(_p.get("fase_marcha")), TAU)
			var phi_e: float = fase
			var phi_d: float = fmod(fase + PI, TAU)
			for par: Array in [[pe_e, ant_e, phi_e], [pe_d, ant_d, phi_d]]:
				var atual: Vector3 = par[0]
				var ant: Vector3 = par[1]
				# Meio do apoio (contato 1,22, desprendimento 5,06):
				# fora das transicoes calcanhar/ponta.
				if float(par[2]) > 2.0 and float(par[2]) < 4.3:
					var vz: float = absf(atual.z - ant.z) * 60.0
					soma += vz
					soma_sinal += (atual.z - ant.z) * 60.0
					amostras += 1
					pior = maxf(pior, vz)
			ant_e = pe_e
			ant_d = pe_d
		var media: float = soma / maxf(amostras, 1)
		print("pe deslize vel=%.1f media=%.3f sinal=%.3f pior=%.3f amostras=%d"
			% [vel, media, soma_sinal / maxf(amostras, 1), pior, amostras])
		_ok(amostras > 40 and media < 0.30 * vel,
			"pe sem deslizar vel=%.1f" % vel,
			"media=%.3fm/s (%.0f%% da vel)" % [media, 100.0 * media / vel])
	_p.position = Vector3.ZERO
	_p.set("velocidade_visual", 0.0)

func _testar_transicao() -> void:
	# Troca brusca entre poses distantes: nenhuma junta pode saltar.
	var pares: Array = [["espreguicar", "sentar_mesa"],
		["sentar_mesa", "correr"], ["correr", "cobrir_rosto"],
		["cobrir_rosto", "subir_escada"], ["abracar_forte", "mancar"]]
	for par: Array in pares:
		await _reset()
		_p.call("tocar_animacao", par[0])
		await _frames(90)
		_p.call("tocar_animacao", par[1])
		var ant: Dictionary = {}
		for jn: String in ["ombro_d", "ombro_e", "quadril_e",
				"tronco", "cabeca", "cotovelo_d"]:
			ant[jn] = _esc.get_bone_pose_rotation(_esc.find_bone(jn))
		var salto: float = 0.0
		for i: int in 110:
			await get_tree().process_frame
			for jn: String in ant.keys():
				var atual: Quaternion = _esc.get_bone_pose_rotation(
					_esc.find_bone(jn))
				salto = maxf(salto, (ant[jn] as Quaternion).angle_to(atual))
				ant[jn] = atual
		_ok(salto < 0.30, "transicao %s->%s" % [par[0], par[1]],
			"salto_max=%.3frad/frame" % salto)

func _testar_sentar_levantar() -> void:
	await _reset()
	_p.set("sentado", true)
	await _frames(90)
	var tronco_sent: float = _osso_euler("tronco").x
	_p.set("sentado", false)
	var tronco_max: float = tronco_sent
	var pulso_ini: Vector3 = _osso_pos("pulso_d")
	var pulso_desvio: float = 0.0
	for i: int in 90:
		await get_tree().process_frame
		tronco_max = maxf(tronco_max, _osso_euler("tronco").x)
		pulso_desvio = maxf(pulso_desvio,
			_osso_pos("pulso_d").distance_to(pulso_ini))
	_ok(tronco_max > tronco_sent + 0.05,
		"levantar inclina tronco antes de subir",
		"sent=%.3f max=%.3f pulso=%.3f" % [tronco_sent, tronco_max,
			pulso_desvio])
	# Escada por degraus avisados (API que o player ja usa).
	await _reset()
	_p.set("velocidade_visual", 1.1)
	_p.set("inclinacao_terreno", Vector2(0.55, 0.0))
	var joelho_max: float = 0.0
	for i: int in 240:
		if i % 28 == 0:
			_p.call("avisar_degrau", 0.17)
		await get_tree().process_frame
		joelho_max = maxf(joelho_max, _osso_euler("joelho_e").x)
		joelho_max = maxf(joelho_max, _osso_euler("joelho_d").x)
	_ok(joelho_max > 0.85, "escada degraus joelho levanta",
		"joelho_max=%.2frad" % joelho_max)
	_p.set("inclinacao_terreno", Vector2.ZERO)
	_p.set("velocidade_visual", 0.0)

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

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-24h-animacao2"
	DirAccess.make_dir_recursive_absolute(dir)
	for nome: String in ["subir_escada", "descer_escada",
			"abracar_forte", "celular_duas_maos", "pegar_caderno",
			"abrir_caixinha", "comer_colher", "apertar_mao"]:
		await _reset()
		_p.call("tocar_animacao", nome)
		for t: int in 3:
			await _frames(26)
			_cam.position = Vector3(0.85, 1.55, 2.0)
			_cam.look_at(Vector3(0, 1.05, 0))
			await _salvar(dir, "%s_t%d" % [nome, t])
	for nome: String in EXPR_NOVAS:
		await _reset()
		_p.call("definir_expressao", nome, 1.0)
		await _frames(50)
		_cam.position = Vector3(0.06, 1.78, 0.58)
		_cam.look_at(Vector3(0, 1.72, 0.02))
		await _salvar(dir, "expr_" + nome)
	# Assinatura lado a lado andando (tempos diferentes).
	var elenco: Array = []
	for idx: int in ELENCO.size():
		var q: Node3D = Personagem.new()
		q.position = Vector3(-2.5 + float(idx) * 1.0, 0, 0)
		add_child(q)
		q.call("montar", {"identidade": ELENCO[idx],
			"altura": 1.75, "lod": "perto"})
		q.set("velocidade_visual", 1.4)
		elenco.append(q)
	for t: int in 3:
		await _frames(18)
		_cam.position = Vector3(0.4, 1.5, 4.6)
		_cam.look_at(Vector3(0, 1.0, 0))
		await _salvar(dir, "assinatura_t%d" % t)
	for q: Node3D in elenco:
		q.queue_free()

func _salvar(dir: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + nome + ".png")
	print("CAPTURA ", nome)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
