extends Node3D
## QA Onda 500 frente animacao/rostos (itens 276-350): asserts
## numericos de movimento/transicao/facial/corpo + capturas.
## Uso: godot --headless --path . res://docs/ferramentas/qa_500_animacao.tscn
## Capturas: xvfb-run godot --path . res://docs/ferramentas/qa_500_animacao.tscn -- --captura
const PersonagemScript := preload("res://scripts/personagem.gd")
const CorpoMint := preload("res://scripts/corpo_mint.gd")
const PlayerScript := preload("res://scripts/player.gd")
const DT: float = 1.0 / 60.0

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false

func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)

func _novo(id: String = "marley", extra: Dictionary = {}) -> Node3D:
	var p: Node3D = PersonagemScript.new()
	add_child(p)
	var op: Dictionary = {"identidade": id, "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto",
		"semente_anim": 42.0}
	op.merge(extra, true)
	p.montar(op)
	p.set_process(false)
	(p.get("_rng") as RandomNumberGenerator).seed = 777
	return p

func _osso(p: Node3D, nome: String) -> Vector3:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	return sk.get_bone_pose_rotation(int(ossos[nome])).get_euler()

func _raiz(p: Node3D) -> Vector3:
	return (p.get("_raiz") as Node3D).position

func _peca(p: Node3D, nome: String) -> Node3D:
	return (p.get("_raiz") as Node3D).find_child(nome, true, false) as Node3D

func _rodar(p: Node3D, segundos: float) -> void:
	for i: int in int(segundos / DT):
		p.call("_animar", DT)

## [min,max,media] de um eixo de osso rodando com o estado atual.
func _faixa(p: Node3D, osso: String, eixo: int, segundos: float) -> Array:
	var mn: float = 99.0
	var mx: float = -99.0
	var soma: float = 0.0
	var n: int = int(segundos / DT)
	for i: int in n:
		p.call("_animar", DT)
		var v: float = _osso(p, osso)[eixo]
		mn = minf(mn, v)
		mx = maxf(mx, v)
		soma += v
	return [mn, mx, soma / maxf(float(n), 1.0)]

func _faixa_anim(p: Node3D, anim: String, osso: String, eixo: int,
		segundos: float) -> Array:
	p.call("tocar_animacao", anim)
	var f: Array = _faixa(p, osso, eixo, segundos)
	p.call("parar_animacao")
	_rodar(p, 0.8)
	return f

func _andar(p: Node3D, v: float) -> void:
	p.set("velocidade_local", Vector2(0, v))
	p.set("velocidade_visual", v)

func _parar(p: Node3D) -> void:
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	_rodar(p, 1.2)

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--captura":
			_captura = true
	_locomocao()
	_idle_npc()
	_interacoes()
	_gestos_dedos()
	_facial()
	_corpos()
	_player()
	if _captura:
		await _capturas()
	print("QA_500_ANIMACAO pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)

func _locomocao() -> void:
	var p: Node3D = _novo()
	_rodar(p, 0.5)
	# 276 base estreita correndo, larga andando.
	_andar(p, 1.45)
	_rodar(p, 1.5)
	var fe: Array = _faixa(p, "quadril_e", 2, 2.0)
	var fd: Array = _faixa(p, "quadril_d", 2, 2.0)
	var base_andar: float = float(fd[2]) - float(fe[2])
	_andar(p, 3.15)
	_rodar(p, 1.5)
	fe = _faixa(p, "quadril_e", 2, 2.0)
	fd = _faixa(p, "quadril_d", 2, 2.0)
	var base_correr: float = float(fd[2]) - float(fe[2])
	_ok(base_andar > base_correr + 0.05, "276 base passada",
		"andar=%.3f correr=%.3f" % [base_andar, base_correr])
	# 277 clearance: joelho do balanco dobra mais sem cansaco.
	_andar(p, 1.45)
	p.set("cansaco", 0.0)
	_rodar(p, 1.0)
	var j_sem: float = float(_faixa(p, "joelho_e", 0, 2.0)[1])
	p.set("cansaco", 1.0)
	_rodar(p, 2.0)
	var j_com: float = float(_faixa(p, "joelho_e", 0, 2.0)[1])
	p.set("cansaco", 0.0)
	_ok(j_sem > j_com + 0.02, "277 clearance ponta",
		"sem=%.3f cansado=%.3f" % [j_sem, j_com])
	# 278/279 tornozelo z e joelho y varrem na marcha.
	var f: Array = _faixa(p, "tornozelo_e", 2, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.09, "278 inversao calcanhar",
		"z %.3f..%.3f" % [f[0], f[1]])
	f = _faixa(p, "joelho_e", 1, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.07, "279 rotacao tibial",
		"y %.3f..%.3f" % [f[0], f[1]])
	# 280/281/284 bacia/tronco/cabeca rolam com lag (faixas vivas).
	f = _faixa(p, "bacia", 2, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.05, "280 queda pelvica lag",
		"z %.3f..%.3f" % [f[0], f[1]])
	f = _faixa(p, "tronco", 1, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.14, "281 toracica lag",
		"y %.3f..%.3f" % [f[0], f[1]])
	f = _faixa(p, "cabeca", 2, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.025, "284 cabeca contra-roll",
		"z %.3f..%.3f" % [f[0], f[1]])
	# 282/283 cotovelo z e pulso y/z acompanham o balanco.
	f = _faixa(p, "cotovelo_d", 2, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.04, "282 carrying angle",
		"z %.3f..%.3f" % [f[0], f[1]])
	f = _faixa(p, "pulso_d", 2, 2.0)
	var fpy: Array = _faixa(p, "pulso_d", 1, 2.0)
	_ok(float(f[1]) - float(f[0]) > 0.06
		and float(fpy[1]) - float(fpy[0]) > 0.04,
		"283 desvio pulso", "z=%.3f y=%.3f"
		% [float(f[1]) - float(f[0]), float(fpy[1]) - float(fpy[0])])
	_parar(p)
	# 285 antecipacao lateral: tronco contra-inclina no 1o frame.
	var tronco0: float = _osso(p, "tronco").z
	p.set("velocidade_local", Vector2(1.3, 0))
	p.set("velocidade_visual", 1.3)
	p.call("_animar", DT)
	var tronco_lat: float = _osso(p, "tronco").z
	_ok(tronco_lat > tronco0 + 0.03, "285 antecipacao lateral",
		"tronco z %.3f->%.3f" % [tronco0, tronco_lat])
	# 286 follow-through lateral ao parar de lado.
	_rodar(p, 1.8)
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	var raiz_mn: float = 99.0
	var raiz_mx: float = -99.0
	for i: int in int(1.2 / DT):
		p.call("_animar", DT)
		raiz_mn = minf(raiz_mn, _raiz(p).x)
		raiz_mx = maxf(raiz_mx, _raiz(p).x)
	_ok(raiz_mx - raiz_mn > 0.006, "286 follow-through lateral",
		"raiz x faixa=%.4f" % (raiz_mx - raiz_mn))
	# 287 recuo sustentado sobe a guarda.
	p.set("velocidade_local", Vector2(0, -1.2))
	p.set("velocidade_visual", 1.2)
	_rodar(p, 0.4)
	var guarda_cedo: float = _osso(p, "ombro_e").x
	_rodar(p, 2.6)
	var guarda_tarde: float = _osso(p, "ombro_e").x
	_ok(guarda_tarde < guarda_cedo - 0.08, "287 recuo guarda",
		"ombro_e %.3f->%.3f" % [guarda_cedo, guarda_tarde])
	_parar(p)
	# 288 agachado andando abre os joelhos.
	p.set("agachado", true)
	_andar(p, 0.8)
	_rodar(p, 1.5)
	var coxa_x: float = 0.0
	for i: int in int(2.0 / DT):
		p.call("_animar", DT)
		var sk288: Skeleton3D = p.get("_esqueleto")
		var ossos288: Dictionary = p.get("_ossos")
		var q288: Quaternion = sk288.get_bone_pose_rotation(
			int(ossos288["quadril_e"]))
		coxa_x += (q288 * Vector3(0, -1, 0)).x
	coxa_x /= int(2.0 / DT)
	_ok(coxa_x < -0.16, "288 agachado andando",
		"coxa_e dir x media=%.3f" % coxa_x)
	p.set("agachado", false)
	_parar(p)
	# 289 carregando contra-inclina por apoio.
	_andar(p, 1.45)
	_rodar(p, 1.2)
	var ty_sem: Array = _faixa(p, "tronco", 1, 2.0)
	p.set("carregando", true)
	_rodar(p, 1.2)
	var ty_com: Array = _faixa(p, "tronco", 1, 2.0)
	p.set("carregando", false)
	_ok(float(ty_com[1]) - float(ty_com[0])
		> float(ty_sem[1]) - float(ty_sem[0]) + 0.03,
		"289 carregando contra-inclina", "sem=%.3f com=%.3f"
		% [float(ty_sem[1]) - float(ty_sem[0]),
		float(ty_com[1]) - float(ty_com[0])])
	# 290 mancando mergulha o tronco (faixa z maior).
	p.set("mancando", false)
	_rodar(p, 1.2)
	var tz_sem: Array = _faixa(p, "tronco", 2, 2.0)
	p.set("mancando", true)
	_rodar(p, 1.2)
	var tz_com: Array = _faixa(p, "tronco", 2, 2.0)
	p.set("mancando", false)
	_ok(float(tz_com[1]) - float(tz_com[0])
		> float(tz_sem[1]) - float(tz_sem[0]) + 0.02,
		"290 mancando mergulho", "sem=%.3f com=%.3f"
		% [float(tz_sem[1]) - float(tz_sem[0]),
		float(tz_com[1]) - float(tz_com[0])])
	_parar(p)
	p.queue_free()

func _idle_npc() -> void:
	var p: Node3D = _novo()
	p.set("gestos_idle", false)
	_rodar(p, 0.5)
	# 291 ombro episodico sobe sozinho.
	var omb_mx: float = -99.0
	var omb_mn: float = 99.0
	for i: int in int(36.0 / DT):
		p.call("_animar", DT)
		omb_mx = maxf(omb_mx, _osso(p, "ombro_d").z)
		omb_mn = minf(omb_mn, _osso(p, "ombro_e").z)
	_ok(omb_mx > 0.16 or omb_mn < -0.16, "291 ombro episodico",
		"d max=%.3f e min=%.3f" % [omb_mx, omb_mn])
	# 292 calcanhar do pe livre levanta com o peso transferido.
	for i: int in 30:
		p.set("_apoio", 0.92)
		p.set("_apoio_alvo", 0.92)
		p.call("_animar", DT)
	_ok(_osso(p, "tornozelo_e").x > 0.14, "292 calcanhar livre",
		"tornozelo_e x=%.3f" % _osso(p, "tornozelo_e").x)
	p.set("_apoio", 0.0)
	p.set("_apoio_alvo", 0.0)
	# 293 joelho do apoio trava/destrava devagar.
	var f: Array = _faixa(p, "joelho_d", 0, 24.0)
	_ok(float(f[1]) - float(f[0]) > 0.025, "293 joelho trava/destrava",
		"x %.3f..%.3f" % [f[0], f[1]])
	# 294/295 sentado desliza e bate o calcanhar esquerdo.
	p.set("sentado", true)
	_rodar(p, 1.5)
	var rz_mn: float = 99.0
	var rz_mx: float = -99.0
	var tor_mn: float = 99.0
	var tor_mx: float = -99.0
	for i: int in int(34.0 / DT):
		p.call("_animar", DT)
		rz_mn = minf(rz_mn, _raiz(p).z)
		rz_mx = maxf(rz_mx, _raiz(p).z)
		tor_mn = minf(tor_mn, _osso(p, "tornozelo_e").x)
		tor_mx = maxf(tor_mx, _osso(p, "tornozelo_e").x)
	_ok(rz_mx - rz_mn > 0.025, "294 sentado desliza",
		"raiz z faixa=%.4f" % (rz_mx - rz_mn))
	_ok(tor_mx - tor_mn > 0.07, "295 calcanhar sentado",
		"tornozelo_e x faixa=%.3f" % (tor_mx - tor_mn))
	# 296 sentado conversando inclina p/ o interlocutor.
	_rodar(p, 1.0)
	var tronco_calado: float = float(_faixa(p, "tronco", 0, 2.0)[2])
	p.set("falando", true)
	_rodar(p, 1.5)
	var tronco_falando: float = float(_faixa(p, "tronco", 0, 2.0)[2])
	_ok(tronco_falando > tronco_calado + 0.05,
		"296 sentado conversando", "tronco x %.3f->%.3f"
		% [tronco_calado, tronco_falando])
	# 297 beat de pulso na tonica + 325 pronacao gesticulando.
	p.set("gesticulando", true)
	f = _faixa(p, "pulso_d", 0, 7.0)
	var fpy: Array = _faixa(p, "pulso_d", 1, 7.0)
	_ok(float(f[1]) - float(f[0]) > 0.10, "297 beat pulso",
		"pulso_d x faixa=%.3f" % (float(f[1]) - float(f[0])))
	_ok(float(fpy[1]) - float(fpy[0]) > 0.10, "325 pronacao pulso",
		"pulso_d y faixa=%.3f" % (float(fpy[1]) - float(fpy[0])))
	p.set("falando", false)
	p.set("gesticulando", false)
	p.set("sentado", false)
	_rodar(p, 1.0)
	# 298-305 anims de NPC vivo existem e movem o osso-chave.
	var disp: Array = p.call("animacoes_disponiveis")
	for nome: String in ["mexer_panela", "lavar_louca", "varrer_chao",
			"ler_livro", "acenar_rua", "passear_cachorro",
			"regar_planta", "dobrar_roupa"]:
		_ok(nome in disp, "anim existe " + nome)
	f = _faixa_anim(p, "mexer_panela", "pulso_d", 0, 3.2)
	_ok(float(f[1]) - float(f[0]) > 0.30, "298 mexer panela",
		"pulso x faixa=%.3f" % (float(f[1]) - float(f[0])))
	f = _faixa_anim(p, "lavar_louca", "ombro_d", 0, 3.6)
	_ok(float(f[1]) - float(f[0]) > 0.14, "299 lavar louca",
		"ombro x faixa=%.3f" % (float(f[1]) - float(f[0])))
	f = _faixa_anim(p, "varrer_chao", "tronco", 1, 2.8)
	_ok(float(f[1]) - float(f[0]) > 0.24, "300 varrer chao",
		"tronco y faixa=%.3f" % (float(f[1]) - float(f[0])))
	p.call("tocar_animacao", "ler_livro")
	var cab_mn: float = 99.0
	var cab_mx: float = -99.0
	for i: int in int(5.2 / DT):
		p.call("_animar", DT)
		cab_mn = minf(cab_mn, _osso(p, "cabeca").y)
		cab_mx = maxf(cab_mx, _osso(p, "cabeca").y)
	var raiz_ler: float = _raiz(p).y
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(cab_mx - cab_mn > 0.18 and raiz_ler < -0.30, "301 ler livro",
		"cabeca y faixa=%.3f raiz y=%.3f" % [cab_mx - cab_mn, raiz_ler])
	f = _faixa_anim(p, "acenar_rua", "ombro_d", 2, 2.6)
	_ok(float(f[1]) > 2.2, "302 acenar rua", "ombro_d z max=%.3f" % float(f[1]))
	f = _faixa_anim(p, "passear_cachorro", "cabeca", 0, 3.4)
	_ok(float(f[1]) > 0.24, "303 passear cachorro",
		"cabeca x max=%.3f" % float(f[1]))
	f = _faixa_anim(p, "regar_planta", "pulso_d", 0, 4.4)
	_ok(float(f[0]) < -0.40, "304 regar planta",
		"pulso_d x min=%.3f" % float(f[0]))
	f = _faixa_anim(p, "dobrar_roupa", "ombro_e", 1, 3.8)
	_ok(float(f[1]) - float(f[0]) > 0.20, "305 dobrar roupa",
		"ombro_e y faixa=%.3f" % (float(f[1]) - float(f[0])))
	p.queue_free()

func _interacoes() -> void:
	var p: Node3D = _novo()
	_rodar(p, 0.5)
	# 306 quadro: aproxima o rosto (raiz z) e limpa o vidro.
	p.call("tocar_animacao", "examinar_quadro")
	var rz_mx: float = -99.0
	var pul_mn: float = 99.0
	var pul_mx: float = -99.0
	for i: int in int(4.2 / DT):
		p.call("_animar", DT)
		rz_mx = maxf(rz_mx, _raiz(p).z)
		pul_mn = minf(pul_mn, _osso(p, "pulso_d").x)
		pul_mx = maxf(pul_mx, _osso(p, "pulso_d").x)
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(rz_mx > 0.075 and pul_mx - pul_mn > 0.25,
		"306 quadro aproxima/limpa", "raiz z max=%.3f pulso faixa=%.3f"
		% [rz_mx, pul_mx - pul_mn])
	# 307/308 inspecionar: mao livre apoia, dedos reposicionam.
	p.call("tocar_animacao", "inspecionar_objeto")
	var omb_e_mn: float = 99.0
	var dedo_mn: float = 99.0
	var dedo_mx: float = -99.0
	for i: int in int(4.6 / DT):
		p.call("_animar", DT)
		omb_e_mn = minf(omb_e_mn, _osso(p, "ombro_e").x)
		dedo_mn = minf(dedo_mn, _osso(p, "indicador_d").z)
		dedo_mx = maxf(dedo_mx, _osso(p, "indicador_d").z)
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(omb_e_mn < -0.55, "307 inspecionar apoia mao livre",
		"ombro_e x min=%.3f" % omb_e_mn)
	_ok(dedo_mx - dedo_mn > 0.12, "308 dedos reposicionam pegada",
		"indicador_d z faixa=%.3f" % (dedo_mx - dedo_mn))
	# 309 violao: tronco balanca e olhar desce na troca de acorde.
	var f: Array = _faixa_anim(p, "tocar_violao", "tronco", 2, 4.5)
	var fc: Array = _faixa_anim(p, "tocar_violao", "cabeca", 1, 4.5)
	_ok(float(f[1]) - float(f[0]) > 0.025 and float(fc[0]) < -0.12,
		"309 violao ritmo/acorde", "tronco z faixa=%.3f cabeca y min=%.3f"
		% [float(f[1]) - float(f[0]), float(fc[0])])
	# 310 papagaio: cabeca curiosa e mao livre sobe.
	f = _faixa_anim(p, "papagaio_mao", "cabeca", 2, 3.6)
	var fe2: Array = _faixa_anim(p, "papagaio_mao", "ombro_e", 0, 3.6)
	_ok(float(f[1]) > 0.07 and float(fe2[0]) < -0.22,
		"310 papagaio curioso", "cabeca z max=%.3f ombro_e min=%.3f"
		% [float(f[1]), float(fe2[0])])
	# 311 janela: mao espalma o vidro em episodio.
	f = _faixa_anim(p, "janela_apoiar", "ombro_d", 0, 16.0)
	_ok(float(f[1]) - float(f[0]) > 0.28, "311 janela vidro",
		"ombro_d x faixa=%.3f" % (float(f[1]) - float(f[0])))
	# 312 cafe: sopra antes do gole, duas maos em episodio.
	f = _faixa_anim(p, "beber_cafe_paisagem", "cabeca", 0, 5.6)
	var f2: Array = _faixa_anim(p, "beber_cafe_paisagem", "ombro_e", 0, 14.0)
	_ok(float(f[1]) > 0.10 and float(f2[1]) - float(f2[0]) > 0.18,
		"312 cafe sopra/duas maos", "cabeca x max=%.3f ombro_e faixa=%.3f"
		% [float(f[1]), float(f2[1]) - float(f2[0])])
	# 313 escada xicara: olhar alterna degrau/xicara.
	f = _faixa_anim(p, "subir_escada_xicara", "cabeca", 0, 3.8)
	_ok(float(f[1]) - float(f[0]) > 0.14, "313 escada olhar alterna",
		"cabeca x faixa=%.3f" % (float(f[1]) - float(f[0])))
	# 314 pegar xicara: mao livre apoia o fundo.
	f = _faixa_anim(p, "pegar_xicara", "ombro_e", 0, 2.2)
	_ok(float(f[0]) < -0.32, "314 xicara apoia fundo",
		"ombro_e x min=%.3f" % float(f[0]))
	# 315 explorando para p/ olhar baixo/alto.
	p.set("explorando", true)
	f = _faixa(p, "cabeca", 0, 34.0)
	p.set("explorando", false)
	_ok(float(f[1]) - float(f[0]) > 0.45, "315 explorando baixo/alto",
		"cabeca x faixa=%.3f" % (float(f[1]) - float(f[0])))
	p.queue_free()

func _gestos_dedos() -> void:
	var p: Node3D = _novo()
	p.set("gestos_idle", false)
	_rodar(p, 0.5)
	# 316-319 gestos idle novos (forcados p/ medir).
	var casos: Array = [[11, "ombro_d", 2, 0.40, "316 mao no rosto"],
		[13, "ombro_d", 0, 0.14, "318 mao no bolso"]]
	for caso: Array in casos:
		p.set("_gesto", int(caso[0]))
		p.set("_gesto_t", 0.0)
		p.set("_gesto_dur", 3.0)
		p.set("_gesto_espelho", false)
		p.set("_gesto_saindo", false)
		p.set("_gesto_amp_var", 1.1)
		p.set("_ind_gesto_amp", 1.0)
		var f: Array = _faixa(p, String(caso[1]), int(caso[2]), 1.6)
		var lim: float = float(caso[3])
		_ok((float(f[0]) < lim) if lim < 0.0 else (float(f[1]) > lim),
			String(caso[4]), "faixa %.3f..%.3f" % [f[0], f[1]])
		p.set("_gesto", 0)
		_rodar(p, 0.8)
	p.set("_gesto", 12)
	p.set("_gesto_t", 0.0)
	p.set("_gesto_dur", 3.0)
	p.set("_gesto_saindo", false)
	var f12: Array = _faixa(p, "cotovelo_d", 0, 1.6)
	_ok(float(f12[1]) - float(f12[0]) > 0.18, "317 esfregar maos",
		"cotovelo_d x faixa=%.3f" % (float(f12[1]) - float(f12[0])))
	p.set("_gesto", 0)
	_rodar(p, 0.8)
	p.set("_gesto", 14)
	p.set("_gesto_t", 0.0)
	p.set("_gesto_dur", 3.4)
	p.set("_gesto_espelho", false)
	p.set("_gesto_saindo", false)
	var f14: Array = _faixa(p, "cabeca", 2, 1.8)
	_ok(float(f14[1]) > 0.14, "319 alongar pescoco",
		"cabeca z max=%.3f" % float(f14[1]))
	p.set("_gesto", 0)
	_rodar(p, 0.8)
	# 320 gestos de comunicacao do diretor.
	p.set("gesto_pedido", "apontar")
	var f: Array = _faixa(p, "ombro_d", 0, 1.6)
	_ok(float(f[0]) < -1.0, "320 apontar", "ombro_d x min=%.3f" % float(f[0]))
	_rodar(p, 0.8)
	p.set("gesto_pedido", "vem_ca")
	f = _faixa(p, "cotovelo_d", 0, 1.6)
	_ok(float(f[1]) - float(f[0]) > 0.30, "320 vem_ca",
		"cotovelo_d x faixa=%.3f" % (float(f[1]) - float(f[0])))
	_rodar(p, 0.8)
	p.set("gesto_pedido", "espera")
	f = _faixa(p, "ombro_d", 0, 1.6)
	_ok(float(f[0]) < -0.65, "320 espera", "ombro_d x min=%.3f" % float(f[0]))
	_rodar(p, 0.8)
	# 321 polegar em oposicao ao fechar a mao.
	_rodar(p, 0.5)
	var pol_aberto: float = absf(_osso(p, "polegar_d").y)
	p.set("carregando", true)
	_rodar(p, 1.2)
	var pol_fechado: float = absf(_osso(p, "polegar_d").y)
	_ok(pol_fechado > pol_aberto + 0.10, "321 polegar oposicao",
		"y aberto=%.3f fechado=%.3f" % [pol_aberto, pol_fechado])
	# 322 soltar sequencial: mindinho ainda fechado quando o
	# indicador ja abriu.
	p.set("carregando", false)
	var diff_solta: float = 0.0
	for i: int in 20:
		p.call("_animar", DT)
		diff_solta = maxf(diff_solta,
			absf(_osso(p, "mindinho_d").z)
			- absf(_osso(p, "indicador_d").z))
	_ok(diff_solta > 0.04, "322 soltar sequencial",
		"diff mindinho-indicador=%.3f" % diff_solta)
	_rodar(p, 1.0)
	# 323 indicador aponta gesticulando.
	p.set("gesticulando", true)
	p.set("falando", true)
	f = _faixa(p, "indicador_d", 2, 14.0)
	_ok(float(f[1]) > -0.065, "323 indicador aponta",
		"indicador_d z max=%.3f" % float(f[1]))
	p.set("gesticulando", false)
	p.set("falando", false)
	# 324 dedos entrelacam sentado (varre o relogio interno).
	p.set("sentado", true)
	_rodar(p, 1.2)
	var ind_mn: float = 99.0
	var ind_mx: float = -99.0
	for i: int in 700:
		p.set("_tempo", float(i) * 0.045)
		p.call("_animar", DT)
		ind_mn = minf(ind_mn, _osso(p, "indicador_e").y)
		ind_mx = maxf(ind_mx, _osso(p, "indicador_e").y)
	_ok(ind_mx - ind_mn > 0.08, "324 dedos entrelacam",
		"indicador_e y faixa=%.3f" % (ind_mx - ind_mn))
	p.queue_free()

func _facial() -> void:
	var p: Node3D = _novo()
	_rodar(p, 0.5)
	# 326 fixacao suprime piscar (conta episodios em 14s).
	var pisc_neutro: int = _contar_piscar(p, 14.0)
	p.set("perfil", "contaminado")
	p.call("definir_estado_contaminado", "perseguir", 1.0)
	_rodar(p, 2.0)
	var pisc_fixo: int = _contar_piscar(p, 14.0)
	_ok(pisc_fixo < pisc_neutro, "326 piscar fixacao",
		"neutro=%d fixo=%d" % [pisc_neutro, pisc_fixo])
	p.set("perfil", "")
	p.call("definir_estado_contaminado", "", 0.0)
	p.call("definir_expressao", "neutro")
	_rodar(p, 1.5)
	# 327 olhar de quem pensa desvia na pausa da fala.
	p.set("falando", true)
	var f: Array = _faixa(p, "cabeca", 1, 22.0)
	p.set("falando", false)
	_ok(float(f[1]) - float(f[0]) > 0.34, "327 olhar pensa",
		"cabeca y faixa=%.3f" % (float(f[1]) - float(f[0])))
	_rodar(p, 0.8)
	# 328 sorriso: canto esquerdo sobe antes do direito.
	var canto_e: Node3D = _peca(p, "CantoBocaE")
	var canto_d: Node3D = _peca(p, "CantoBocaD")
	var ce0: float = canto_e.position.y
	var cd0: float = canto_d.position.y
	p.call("definir_expressao", "alegria", 1.0)
	_rodar(p, 0.30)
	var dy_e: float = canto_e.position.y - ce0
	var dy_d: float = canto_d.position.y - cd0
	_rodar(p, 1.5)
	_ok(dy_e > dy_d + 0.0004 and canto_e.position.y - ce0 > 0.002,
		"328 sorriso assimetrico temporal",
		"dy_e=%.4f dy_d=%.4f final=%.4f"
		% [dy_e, dy_d, canto_e.position.y - ce0])
	p.call("definir_expressao", "neutro")
	_rodar(p, 1.2)
	# 329 labio inferior pressiona na tensao.
	var labio: Node3D = _peca(p, "LabioInferior")
	var lab0: float = labio.position.y
	p.call("definir_expressao", "raiva", 1.0)
	_rodar(p, 1.5)
	_ok(labio.position.y - lab0 > 0.0020, "329 labio tensao",
		"dy=%.4f" % (labio.position.y - lab0))
	# 333 segmento interno da sobrancelha desce mais que o externo.
	var sob: Node3D = _peca(p, "SobrancelhaD")
	var fio0: Node3D = sob.find_child("Fio0", false, false) as Node3D
	var fio2: Node3D = sob.find_child("Fio2", false, false) as Node3D
	var base_fios: Array = p.get("_sobr_fios500")
	var base0: Vector3 = (base_fios[1][0] as Array)[1]
	var base2: Vector3 = (base_fios[1][2] as Array)[1]
	_ok((fio0.position.y - base0.y) < (fio2.position.y - base2.y) - 0.001,
		"333 sobrancelha segmentos", "interno dy=%.4f externo dy=%.4f"
		% [fio0.position.y - base0.y, fio2.position.y - base2.y])
	# 335 mandibula avanca na raiva, recua no medo.
	var boca: Node3D = _peca(p, "Boca")
	var boca_base: Vector3 = p.get("_boca_base")
	var z_raiva: float = boca.position.z - boca_base.z
	p.call("definir_expressao", "medo", 1.0)
	_rodar(p, 1.5)
	var z_medo: float = boca.position.z - boca_base.z
	_ok(z_raiva > 0.0012 and z_medo < z_raiva - 0.002,
		"335 mandibula avanca/recua", "raiva dz=%.4f medo dz=%.4f"
		% [z_raiva, z_medo])
	# 330 narinas dilatam no medo.
	var asa: Node3D = _peca(p, "AsaNarizD")
	var pecas500: Dictionary = p.get("_pecas_500")
	var asa_base: Vector3 = (pecas500["AsaNarizD"] as Array)[1]
	var asa_esc: Vector3 = (pecas500["AsaNarizD"] as Array)[2]
	_ok(asa.position.x - asa_base.x > 0.0007
		and asa.scale.x > asa_esc.x * 1.12, "330 narinas dilatam",
		"dx=%.4f escala=%.2fx" % [asa.position.x - asa_base.x,
		asa.scale.x / asa_esc.x])
	# 331 linhas da testa na surpresa.
	p.call("definir_expressao", "surpresa", 1.0)
	_rodar(p, 1.5)
	var linha: Node3D = _peca(p, "LinhaTestaD")
	var linha_esc: Vector3 = (pecas500["LinhaTestaD"] as Array)[2]
	_ok(linha.scale.y > linha_esc.y * 1.7, "331 testa surpresa",
		"escala y=%.2fx" % (linha.scale.y / linha_esc.y))
	p.call("definir_expressao", "neutro")
	_rodar(p, 1.2)
	# 332 palpebra segue o olhar p/ baixo com atraso.
	var palpebra: Node3D = _peca(p, "Palpebra")
	var pal0: float = palpebra.position.y
	p.call("olhar_para", Vector3(0, 0.1, 2.0))
	_rodar(p, 2.0)
	_ok(palpebra.position.y < pal0 - 0.0012, "332 palpebra segue olhar",
		"dy=%.4f" % (palpebra.position.y - pal0))
	p.call("limpar_olhar")
	_rodar(p, 1.0)
	# 334 bochecha da fala assimetrica.
	p.set("falando", true)
	var bo_e: Node3D = _peca(p, "BochechaE")
	var bo_d: Node3D = _peca(p, "BochechaD")
	var diff_mn: float = 99.0
	var diff_mx: float = -99.0
	for i: int in int(8.0 / DT):
		p.call("_animar", DT)
		var d: float = bo_e.position.y - bo_d.position.y
		diff_mn = minf(diff_mn, d)
		diff_mx = maxf(diff_mx, d)
	p.set("falando", false)
	_ok(diff_mx - diff_mn > 0.0004, "334 bochecha fala assimetrica",
		"diff faixa=%.5f" % (diff_mx - diff_mn))
	p.queue_free()

func _contar_piscar(p: Node3D, segundos: float) -> int:
	var n: int = 0
	var dentro: bool = false
	for i: int in int(segundos / DT):
		p.call("_animar", DT)
		var k: float = float(p.get("_piscar_k"))
		if k > 0.0 and not dentro:
			n += 1
			dentro = true
		elif k <= 0.0:
			dentro = false
	return n

func _morph_ponto(id: String, ponto: Vector3) -> Vector3:
	var op: Dictionary = {"identidade": id}
	var par: Dictionary = CorpoMint._identidade(op)
	var pos := PackedVector3Array([ponto])
	return CorpoMint._morph(pos, op, par, 1.0)[0]

func _corpos() -> void:
	# 336 supercilio projeta mais no Amaric que na Marquise.
	var sup_a: Vector3 = _morph_ponto("amaric", Vector3(0.034, 1.748, 0.09))
	var sup_m: Vector3 = _morph_ponto("marquise", Vector3(0.034, 1.748, 0.09))
	_ok(sup_a.z > sup_m.z + 0.0015, "336 supercilio identidade",
		"amaric z=%.4f marquise z=%.4f" % [sup_a.z, sup_m.z])
	# 337 sulco infraorbital mais fundo no Josias.
	var infra_j: Vector3 = _morph_ponto("josias", Vector3(0.034, 1.724, 0.09))
	var infra_k: Vector3 = _morph_ponto("kaick", Vector3(0.034, 1.724, 0.09))
	_ok(infra_j.z < infra_k.z - 0.0006, "337 sulco infraorbital",
		"josias z=%.4f kaick z=%.4f" % [infra_j.z, infra_k.z])
	# 338 proporcao labio sup/inf do Marley x Josias.
	var ls_m: Vector3 = _morph_ponto("marley", Vector3(0, 1.660, 0.09))
	var ls_j: Vector3 = _morph_ponto("josias", Vector3(0, 1.660, 0.09))
	var li_m: Vector3 = _morph_ponto("marley", Vector3(0, 1.644, 0.09))
	var li_j: Vector3 = _morph_ponto("josias", Vector3(0, 1.644, 0.09))
	_ok(ls_m.z > ls_j.z + 0.0005
		and (ls_m.z - li_m.z) > (ls_j.z - li_j.z) + 0.0004,
		"338 proporcao labios", "sup %.4f/%.4f inf %.4f/%.4f"
		% [ls_m.z, ls_j.z, li_m.z, li_j.z])
	# 339 queixo largo Amaric, estreito Marquise.
	var q_a: Vector3 = _morph_ponto("amaric", Vector3(0.04, 1.618, 0.05))
	var q_m: Vector3 = _morph_ponto("marquise", Vector3(0.04, 1.618, 0.05))
	_ok(q_a.x > q_m.x + 0.004, "339 largura queixo",
		"amaric x=%.4f marquise x=%.4f" % [q_a.x, q_m.x])
	# 340 slope da clavicula: ombro do Amaric sobe, Josias cai.
	var c_a: Vector3 = _morph_ponto("amaric", Vector3(0.12, 1.47, 0.0))
	var c_j: Vector3 = _morph_ponto("josias", Vector3(0.12, 1.47, 0.0))
	_ok(c_a.y > c_j.y + 0.004, "340 slope clavicula",
		"amaric y=%.4f josias y=%.4f" % [c_a.y, c_j.y])
	# Elenco montado p/ cabelo/pecas/shader.
	var corpos: Dictionary = {}
	for id: String in ["marley", "amaric", "marquise", "josias"]:
		var op: Dictionary = {"identidade": id, "altura": 1.75,
			"lod": "perto", "idade": 0.5,
			"feminino": id == "marquise", "barba": id in ["amaric", "josias"]}
		var r: Dictionary = CorpoMint.montar(op)
		var raiz: Node3D = r["raiz"]
		add_child(raiz)
		corpos[id] = raiz
	# 341 repartido: frente do cap pende p/ lados opostos.
	var media_marley: float = _cap_frente_media_x(corpos["marley"])
	var media_marquise: float = _cap_frente_media_x(corpos["marquise"])
	_ok(media_marquise < media_marley - 0.0015, "341 repartido assimetrico",
		"marley=%.4f marquise=%.4f" % [media_marley, media_marquise])
	# 342 costeleta do Amaric mais longa que a do Marley.
	var cost_a: Node3D = (corpos["amaric"] as Node3D).find_child(
		"CosteletaD", true, false) as Node3D
	var cost_m: Node3D = (corpos["marley"] as Node3D).find_child(
		"CosteletaD", true, false) as Node3D
	_ok(cost_a != null and cost_m != null
		and cost_a.scale.y > cost_m.scale.y + 0.3,
		"342 costeleta identidade", "amaric=%.2f marley=%.2f"
		% [cost_a.scale.y, cost_m.scale.y])
	# 343 pontas do cabelo da Marquise afinam.
	var lado0: Node3D = (corpos["marquise"] as Node3D).find_child(
		"CabeloLado0_0", true, false) as Node3D
	var lado2: Node3D = (corpos["marquise"] as Node3D).find_child(
		"CabeloLado0_2", true, false) as Node3D
	_ok(lado0 != null and lado2 != null
		and lado2.scale.x < lado0.scale.x - 0.08,
		"343 pontas marquise afinam", "topo=%.2f ponta=%.2f"
		% [lado0.scale.x, lado2.scale.x])
	# 344 rarefacao no topo do Josias (cor do vertice clareia).
	var lum: Array = _cap_luminancias(corpos["josias"])
	_ok(float(lum[0]) > float(lum[1]) + 0.015, "344 rarefacao topo",
		"topo=%.3f borda=%.3f" % [lum[0], lum[1]])
	# 345-348 shader da roupa/calcado + gola por identidade.
	var mat_marley: ShaderMaterial = _material_corpo(corpos["marley"])
	var mat_amaric: ShaderMaterial = _material_corpo(corpos["amaric"])
	var mat_marquise: ShaderMaterial = _material_corpo(corpos["marquise"])
	var codigo: String = mat_marley.shader.code
	_ok("bolso" in codigo and "costura_lat" in codigo
		and "barra_calca" in codigo, "345 calca bolso/costura/barra")
	_ok(int(mat_marley.get_shader_parameter("gola_tipo")) == 0
		and int(mat_amaric.get_shader_parameter("gola_tipo")) == 1
		and int(mat_marquise.get_shader_parameter("gola_tipo")) == 2
		and "v_gola" in codigo and "q_gola" in codigo,
		"346 gola identidade", "marley=%s amaric=%s marquise=%s"
		% [mat_marley.get_shader_parameter("gola_tipo"),
		mat_amaric.get_shader_parameter("gola_tipo"),
		mat_marquise.get_shader_parameter("gola_tipo")])
	_ok("dobra_cot" in codigo and "axila" in codigo,
		"347 dobra cotovelo/axila")
	_ok("cadarco" in codigo and "lingueta" in codigo,
		"348 cadarco/lingueta")
	for id: String in corpos.keys():
		(corpos[id] as Node3D).queue_free()

func _cap_mesh(raiz: Node3D) -> ArrayMesh:
	var cap: MeshInstance3D = raiz.find_child("CabeloCap", true, false) \
		as MeshInstance3D
	return cap.mesh as ArrayMesh if cap != null else null

func _cap_frente_media_x(raiz: Node3D) -> float:
	var malha: ArrayMesh = _cap_mesh(raiz)
	if malha == null:
		return 0.0
	var arrays: Array = malha.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var soma: float = 0.0
	var n: int = 0
	for v: Vector3 in verts:
		if v.z > 0.045 and v.y < 0.30:
			soma += v.x
			n += 1
	return soma / maxf(float(n), 1.0)

func _cap_luminancias(raiz: Node3D) -> Array:
	var malha: ArrayMesh = _cap_mesh(raiz)
	if malha == null:
		return [0.0, 0.0]
	var arrays: Array = malha.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cores: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var y_max: float = -99.0
	for v: Vector3 in verts:
		y_max = maxf(y_max, v.y)
	var soma_topo: float = 0.0
	var n_topo: int = 0
	var soma_borda: float = 0.0
	var n_borda: int = 0
	for i: int in verts.size():
		var lum: float = cores[i].get_luminance()
		if verts[i].y > y_max - 0.03:
			soma_topo += lum
			n_topo += 1
		elif verts[i].y < y_max - 0.16:
			soma_borda += lum
			n_borda += 1
	return [soma_topo / maxf(float(n_topo), 1.0),
		soma_borda / maxf(float(n_borda), 1.0)]

func _material_corpo(raiz: Node3D) -> ShaderMaterial:
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		if no is MeshInstance3D:
			var mi := no as MeshInstance3D
			if mi.material_override is ShaderMaterial:
				var mat_c := mi.material_override as ShaderMaterial
				if mat_c.shader != null and "cor_pele" in mat_c.shader.code:
					return mat_c
		for filho: Node in no.get_children():
			pilha.append(filho)
	return null

func _player() -> void:
	var corpo: Node3D = _novo()
	var jogador: CharacterBody3D = PlayerScript.new()
	add_child(jogador)
	jogador.set_process(false)
	jogador.set_physics_process(false)
	jogador.set("personagem", corpo)
	jogador.set("ferido", false)
	# 349 cansaco visual sobe correndo e recupera parado.
	for i: int in int(20.0 / DT):
		jogador.call("_atualizar_personagem", 3.15, DT)
	var cansaco_corrida: float = float(corpo.get("cansaco"))
	for i: int in int(20.0 / DT):
		jogador.call("_atualizar_personagem", 0.0, DT)
	var cansaco_parado: float = float(corpo.get("cansaco"))
	_ok(cansaco_corrida > 0.15 and cansaco_parado < cansaco_corrida - 0.1,
		"349 cansaco visual player", "corrida=%.3f parado=%.3f"
		% [cansaco_corrida, cansaco_parado])
	# 350 taxa de curva suavizada (salto de yaw nao vira pico).
	jogador.rotation.y = 0.0
	jogador.set("_yaw_anterior", 0.0)
	jogador.set("_taxa_curva_suave", 0.0)
	jogador.rotation.y = 0.30
	jogador.call("_atualizar_personagem", 0.0, DT)
	var taxa: float = absf(float(corpo.get("taxa_curva")))
	_ok(taxa > 0.5 and taxa < 0.30 / DT * 0.6,
		"350 taxa curva suavizada", "taxa=%.2f crua=%.2f"
		% [taxa, 0.30 / DT])
	jogador.queue_free()
	corpo.queue_free()

func _capturas() -> void:
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, -28, 0)
	sol.light_energy = 1.15
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.70, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.82, 0.78)
	env.ambient_light_energy = 0.85
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(24, 12)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.55, 0.52, 0.48)
	chao.material_override = mat_chao
	add_child(chao)
	var dir_saida: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-500-animacao"
	DirAccess.make_dir_recursive_absolute(dir_saida)
	var elenco: Array = [["marley", 1.9], ["amaric", 1.88],
		["marquise", 1.58], ["josias", 1.7], ["kaick", 1.75]]
	var corpos: Array = []
	var x: float = -2.2
	for item: Array in elenco:
		var p: Node3D = _novo(String(item[0]),
			{"altura": float(item[1]),
			"feminino": item[0] == "marquise",
			"barba": item[0] in ["amaric", "josias"]})
		p.position = Vector3(x, 0, 0)
		x += 1.1
		corpos.append(p)
	_rodar_todos(corpos, 1.0)
	await _foto(cam, Vector3(0, 1.45, 4.6), Vector3(0, 1.05, 0),
		dir_saida + "/elenco-frente.png")
	await _foto(cam, Vector3(2.6, 1.6, 2.2), Vector3(-2.2, 1.55, 0),
		dir_saida + "/marley-perfil.png")
	# Tarefas da casa/rua em poses do meio do loop.
	var tarefas: Array = ["mexer_panela", "lavar_louca", "varrer_chao",
		"acenar_rua", "regar_planta"]
	for i: int in corpos.size():
		(corpos[i] as Node3D).call("tocar_animacao", tarefas[i])
	_rodar_todos(corpos, 1.7)
	await _foto(cam, Vector3(0, 1.4, 4.8), Vector3(0, 1.0, 0),
		dir_saida + "/tarefas-casa-rua.png")
	# Close de rosto com expressao (Marley alegria, Amaric raiva).
	(corpos[0] as Node3D).call("parar_animacao")
	(corpos[1] as Node3D).call("parar_animacao")
	(corpos[0] as Node3D).call("definir_expressao", "alegria", 1.0)
	(corpos[1] as Node3D).call("definir_expressao", "raiva", 1.0)
	_rodar_todos(corpos, 1.6)
	await _foto(cam, Vector3(-2.2, 1.78, 0.82), Vector3(-2.2, 1.70, 0),
		dir_saida + "/rosto-marley-alegria.png")
	await _foto(cam, Vector3(-1.1, 1.76, 0.82), Vector3(-1.1, 1.68, 0),
		dir_saida + "/rosto-amaric-raiva.png")
	print("CAPTURAS em ", dir_saida)

func _rodar_todos(corpos: Array, segundos: float) -> void:
	for i: int in int(segundos / DT):
		for p: Variant in corpos:
			(p as Node3D).call("_animar", DT)

func _foto(cam: Camera3D, pos: Vector3, alvo: Vector3,
		caminho: String) -> void:
	cam.position = pos
	cam.look_at(alvo, Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
	print("CAPTURA ", caminho)
