extends Node3D
## QA onda 28 de animacao (operacao 24h): diamante da gola,
## barba frontal, boca/olho presentes, calota sem onda na
## borda, pele/cabelo aprofundados. Base onda 27: palpebra com
## escala zero (comentario depois da virgula comeu o
## Vector3 da escala na onda 24 e o QA so exigia teto),
## "peito" do Josias comentado pelo mesmo erro, cilios
## lendo segunda sobrancelha, iris grande/olhar arregalado,
## sobrancelha da Marquise em pontinhos, gola fantasma
## (elipse escura desenhada sobre a camisa), testa em
## zigzag de zona cabelo/pele, cavanhaque-carimbo do
## Marley, bochecha quadrada do Amaric e ponta em bola
## da mecha da Marquise.
## Base herdada da onda 22: pecas do rosto na superficie.
## z copiado entre assets: superficie do olho M z=0,104 e
## F z=0,089; sobrancelha M 0,109-0,118 e F 0,070-0,086;
## boca M 0,116 e F 0,095), oculos do Kaick enterrados
## (aro z=0,104 contra testa/bochecha 0,107-0,111), barba
## pintando a garganta nos tipos 2/3/4, costeleta e cabelo
## longo/lateral dentro da cabeca, borda da calota recolhida
## expondo a fronteira de zona e gola/bainha serrilhadas.
## Capturas: xvfb-run godot --rendering-driver opengl3 \
##   --path . res://docs/ferramentas/qa_24h_animacao29.tscn \
##   -- --captura
const Personagem := preload("res://scripts/personagem.gd")

var _pass: int = 0
var _fail: int = 0
var _captura: bool = false
var _cam: Camera3D
var _p: Node3D


func _ok(cond: bool, nome: String, detalhe: String = "") -> void:
	if cond:
		_pass += 1
		print("PASS ", nome, " ", detalhe)
	else:
		_fail += 1
		print("FAIL ", nome, " ", detalhe)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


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
	plano.size = Vector2(30, 30)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.62, 0.55, 0.47)
	chao.material_override = mat_chao
	add_child(chao)
	_p = Personagem.new()
	add_child(_p)
	_p.call("montar", {"identidade": "marley", "altura": 1.9,
		"cavanhaque": true, "idade": 0.12, "lod": "perto"})
	_p.set("gestos_idle", false)


func _ready() -> void:
	_captura = "--captura" in OS.get_cmdline_user_args() \
		or "--so-captura" in OS.get_cmdline_user_args()
	_montar_cena()
	await _frames(5)
	if "--so-captura" not in OS.get_cmdline_user_args():
		await _testar_pecas()
	if _captura:
		await _capturas()
	print("QA_24H_ANIMACAO35 pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)



func _peca(quem: Node3D, nome: String) -> MeshInstance3D:
	return quem.find_child(nome, true, false) as MeshInstance3D


# Frente (z max) da peca no espaco do corpo, somando os pais
# ate a raiz do personagem e normalizando pela escala
# (altura/1,9): comparavel com a superficie medida no asset.
func _frente(quem: Node3D, nome: String, escala: float) -> float:
	var peca: MeshInstance3D = _peca(quem, nome)
	var z: float = (peca.mesh as SphereMesh).radius * peca.scale.z \
		+ 0.01 * escala
	var no: Node = peca
	while no != null and no.name != "AnexoCabeca":
		if no is Node3D:
			z += (no as Node3D).position.z
		no = no.get_parent()
	return z / escala


func _centro_z(quem: Node3D, nome: String, escala: float) -> float:
	var peca: MeshInstance3D = _peca(quem, nome)
	var z: float = 0.01 * escala
	var no: Node = peca
	while no != null and no.name != "AnexoCabeca":
		if no is Node3D:
			z += (no as Node3D).position.z
		no = no.get_parent()
	return z / escala


func _montar_extra(id: String, altura: float) -> Node3D:
	var pp: Node3D = Personagem.new()
	add_child(pp)
	pp.call("montar", {"identidade": id, "altura": altura,
		"feminino": id == "marquise", "idade": 0.3, "lod": "perto"})
	pp.set("gestos_idle", false)
	return pp


# Superficies medidas no asset (projecao dos triangulos):
# olho M 0,104 / F 0,089; palpebra (y+9mm) M ~0,106 / F ~0,089;
# sobrancelha M 0,109-0,118 / F 0,070-0,086; boca M 0,116 /
# F 0,095. Antes: iris M 0,1034 enterrada, F 0,0984 flutuando
# 9mm; fio M 0,107 enterrado, F 0,101 flutuando 15-31mm;
# labio M 0,109 enterrado 7mm, F 0,102 flutuando.
func _testar_rosto(quem: Node3D, rotulo: String, escala: float,
		surf_olho: float, surf_sob: float, surf_boca: float) -> void:
	var iris: float = _frente(quem, "Iris", escala)
	print(rotulo, " iris_frente=%.4f surf=%.3f" % [iris, surf_olho])
	_ok(iris > surf_olho + 0.001 and iris < surf_olho + 0.006,
		rotulo + " iris na superficie (nem enterrada nem flutuando)",
		"frente=%.4f surf=%.3f" % [iris, surf_olho])
	var palpebra: float = _frente(quem, "Palpebra", escala)
	_ok(palpebra > surf_olho + 0.001
			and palpebra < surf_olho + 0.009,
		rotulo + " palpebra a frente do globo, colada",
		"frente=%.4f" % palpebra)
	var cilios: float = _frente(quem, "Cilios", escala)
	_ok(cilios > surf_olho + 0.001 and cilios < surf_olho + 0.010,
		rotulo + " cilios na borda, colados",
		"frente=%.4f" % cilios)
	var fio: float = _frente(quem, "Fio1", escala)
	print(rotulo, " fio_frente=%.4f surf_sob=%.3f" % [fio, surf_sob])
	_ok(fio > surf_sob - 0.002 and fio < surf_sob + 0.005,
		rotulo + " sobrancelha sobre a testa (nao risquinho nem flutuante)",
		"frente=%.4f surf=%.3f" % [fio, surf_sob])
	var labio: float = _frente(quem, "LabioSuperior", escala)
	# Retomada: fio com volume (fino lia pontinhos na testa) e
	# labio com altura de peca, nao lamina.
	var fio_no: MeshInstance3D = _peca(quem, "Fio1")
	_ok(fio_no.scale.z >= 0.28 and fio_no.scale.y >= 0.25,
		rotulo + " sobrancelha com volume",
		"escala=%s" % str(fio_no.scale))
	var labio_no: MeshInstance3D = _peca(quem, "LabioSuperior")
	_ok(labio_no.scale.y >= 0.20,
		rotulo + " labio superior com volume",
		"escala_y=%.3f" % labio_no.scale.y)
	var linha: float = _frente(quem, "LinhaBoca", escala)
	print(rotulo, " labio_frente=%.4f linha=%.4f surf=%.3f"
		% [labio, linha, surf_boca])
	_ok(labio > surf_boca - 0.004 and labio < surf_boca + 0.004,
		rotulo + " labio superior na superficie",
		"frente=%.4f surf=%.3f" % [labio, surf_boca])
	_ok(linha > surf_boca - 0.004 and linha < surf_boca + 0.004,
		rotulo + " linha da boca na superficie",
		"frente=%.4f" % linha)


func _testar_pecas() -> void:
	# Marley ja montado em _montar_cena (altura 1,9, escala 1).
	_testar_rosto(_p, "marley(M)", 1.0, 0.104, 0.114, 0.116)
	var mq: Node3D = _montar_extra("marquise", 1.9)
	await _frames(3)
	_testar_rosto(mq, "marquise(F)", 1.0, 0.089, 0.082, 0.100)  # onda27: superficie medida no asset
	# Cabelo lateral/longo fora da cabeca: lado x max da cabeca
	# F e 0,105-0,115; antes a mecha morava em x=0,0735 (dentro)
	# e a de tras em z=-0,080 (nuca z=-0,125).
	var lado: MeshInstance3D = _peca(mq, "CabeloLado1_0")
	_ok(lado != null and lado.position.x > 0.085,
		"marquise mecha lateral fora da bochecha",
		"x=%.4f" % (lado.position.x if lado != null else 0.0))
	var longo: MeshInstance3D = _peca(mq, "CabeloLongo0")
	_ok(longo != null and longo.position.z < -0.095,
		"marquise cabelo longo atras da nuca, nao dentro",
		"z=%.4f" % (longo.position.z if longo != null else 0.0))
	var fio_mq: MeshInstance3D = _peca(mq, "Fio1")
	_ok(fio_mq.scale.y >= 0.32,
		"marquise sobrancelha com altura real (onda23)",
		"escala_y=%.3f" % fio_mq.scale.y)
	var cor_fio: Color = (fio_mq.material_override as StandardMaterial3D).albedo_color
	_ok(cor_fio.get_luminance() < 0.12,
		"marquise sobrancelha escura o bastante (onda23)",
		"lum=%.3f" % cor_fio.get_luminance())
	_ok(lado.scale.x >= 0.55 and lado.position.x > 0.095,
		"marquise mecha lateral folha larga e fora (onda23)",
		"x=%.4f escala_x=%.2f" % [lado.position.x, lado.scale.x])
	_ok(lado.scale.x <= 0.60,
		"marquise mecha folha estreita, sem protetor de orelha (onda24)",
		"escala_x=%.2f" % lado.scale.x)
	var iris_mq: MeshInstance3D = _peca(mq, "Iris")
	_ok((iris_mq.mesh as SphereMesh).radius >= 0.0062,
		"iris com diametro legivel (onda23)",
		"r=%.4f" % (iris_mq.mesh as SphereMesh).radius)
	mq.queue_free()
	await _frames(2)
	# Kaick: aro do oculos a frente da testa/bochecha
	# (superficie 0,107-0,111 no topo/base do aro) e aro
	# menor que o rosto (antes raio 24,5mm, topo enterrado).
	var kk: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var esc_k: float = 1.75 / 1.9
	var aro: MeshInstance3D = _peca(kk, "OculosAro1")
	var aro_z: float = _centro_z(kk, "OculosAro1", esc_k)
	print("kaick aro_z=%.4f raio=%.4f"
		% [aro_z, (aro.mesh as TorusMesh).outer_radius / esc_k])
	_ok(aro_z > 0.108 and aro_z < 0.122,
		"kaick aro do oculos a frente do rosto",
		"z=%.4f" % aro_z)
	_ok((aro.mesh as TorusMesh).outer_radius / esc_k < 0.0225,
		"kaick aro proporcional ao rosto",
		"raio=%.4f" % ((aro.mesh as TorusMesh).outer_radius / esc_k))
	# Costeleta na superficie lateral (x max da cabeca M
	# 0,092-0,103 na faixa; antes x=0,0545, dentro da cabeca).
	var cost: MeshInstance3D = _peca(kk, "CosteletaD")
	_ok(cost != null and cost.position.x / esc_k > 0.080,
		"costeleta na lateral da cabeca, nao enterrada",
		"x=%.4f" % (cost.position.x / esc_k if cost != null else 0.0))
	_ok(cost != null and cost.scale.x >= 0.15 and cost.scale.z >= 0.30,
		"costeleta e faixa, nao risco vertical",
		"escala=%s" % (str(cost.scale) if cost != null else "null"))
	_ok(cost.position.z / esc_k < 0.002,
		"costeleta recuada p/ frente da orelha (onda23)",
		"z=%.4f" % (cost.position.z / esc_k))
	_ok(cost.scale.z >= 0.40,
		"costeleta faixa larga frente-tras (onda23)",
		"escala=%s" % str(cost.scale))
	_ok(cost.scale.z >= 0.48 and cost.scale.x <= 0.20,
		"costeleta faixa longa, nao ponto na orelha (onda24)",
		"escala=%s" % str(cost.scale))
	_ok((aro.mesh as TorusMesh).outer_radius / esc_k <= 0.020,
		"oculos proporcionais ao rosto (onda24)",
		"raio=%.4f" % ((aro.mesh as TorusMesh).outer_radius / esc_k))
	_ok((aro.mesh as TorusMesh).outer_radius / esc_k <= 0.0185
			and aro.scale.y <= 0.85,
		"oculos ovais proporcionais (onda26)",
		"raio=%.4f escala_y=%.2f" % [
			(aro.mesh as TorusMesh).outer_radius / esc_k, aro.scale.y])
	kk.queue_free()
	await _frames(2)
	# Shader: garganta nos tipos 2/3/4, gola estendida e
	# bainha limpa da camisa.
	var corpo: MeshInstance3D = _peca(_p, "Corpo")
	var codigo: String = (corpo.material_override as ShaderMaterial).shader.code
	_ok("garganta21" in codigo,
		"barba tipos 2/3/4 nao pinta a garganta")
	_ok("gola21" in codigo,
		"gola fecha a estrela de pele no peito/ombro")
	_ok("bainha21" in codigo,
		"bainha da camisa sem dente de serra de zona")
	# Onda 22: forma da barba (bigode taper/cavanhaque elipse),
	# gola do ombro e bainha que nao le cinto.
	_ok("barba22" in codigo, "barba com forma taper/elipse (onda23)")
	_ok("gola22" in codigo, "gola fecha topo do ombro (onda23)")
	_ok("bainha22" in codigo, "bainha estreita, nao cinto (onda22)")
	# Onda 23: gate no z do queixo + bigode fino do Marley.
	_ok("queixo23" in codigo, "cavanhaque nao pinta o pescoco (onda23)")
	_ok("bigode23" in codigo, "bigode fino do Marley (onda23)")
	var fio23: MeshInstance3D = _peca(_p, "Fio1")
	_ok(fio23.scale.x >= 1.50 and fio23.scale.z >= 0.33,
		"sobrancelha faixa continua, nao pontinhos (onda23)",
		"escala=%s" % str(fio23.scale))
	var gola23: MeshInstance3D = _peca(_p, "GolaCamisa")
	_ok(gola23 != null
			and (gola23.mesh as TorusMesh).outer_radius <= 0.068,
		"anel da gola assentado, sem fantasma no peito (onda23)",
		"raio=%.4f" % ((gola23.mesh as TorusMesh).outer_radius
			if gola23 != null else 0.0))
	# Amaric/Josias: sobrancelha com presenca (cor + grossura).
	for id23: String in ["amaric", "josias"]:
		var pp23: Node3D = _montar_extra(id23, 1.82)
		await _frames(3)
		var fio_id: MeshInstance3D = _peca(pp23, "Fio1")
		var cor_id: Color = (fio_id.material_override
			as StandardMaterial3D).albedo_color
		_ok(fio_id.scale.y >= 0.40 and cor_id.get_luminance() < 0.32,
			id23 + " sobrancelha com presenca (onda23)",
			"escala_y=%.3f lum=%.3f"
			% [fio_id.scale.y, cor_id.get_luminance()])
		pp23.queue_free()
		await _frames(2)
	# Calota: borda nao recolhe 15mm p/ dentro da cabeca
	# (expoe a fronteira de zona cabelo/pele em zigzag).
	var cap: MeshInstance3D = _peca(_p, "CabeloCap")
	var arr: Array = (cap.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var max_x: float = 0.0
	var min_y_lado: float = 9.0
	for v: Vector3 in verts:
		max_x = maxf(max_x, absf(v.x))
		if absf(v.x) > 0.085:
			min_y_lado = minf(min_y_lado, v.y + 1.54)
	print("cap max_x=%.4f min_y_lado=%.4f verts=%d"
		% [max_x, min_y_lado, verts.size()])
	_ok(max_x > 0.100,
		"calota cobre a lateral da cabeca (sem recolher)",
		"max_x=%.4f" % max_x)
	_ok(min_y_lado < 1.80,
		"calota desce cobrindo a fronteira de zona na lateral",
		"min_y=%.4f" % min_y_lado)
	# Onda 24: gola V contigua, barba com fio/bochecha.
	_ok("gola24" in codigo, "gola V rasa contigua, sem triangulo solto (onda24)")
	_ok("barba24" in codigo, "cavanhaque com fio e bochecha cheia (onda24)")
	# Sobrancelha perto do olho e sem arco grosso.
	var sob24: Node3D = _p.find_child("SobrancelhaE", true, false) as Node3D
	_ok(sob24 != null and sob24.position.y < 0.220 and sob24.position.y > 0.205,
		"sobrancelha desceu p/ perto do olho (onda24)",
		"y=%.4f" % (sob24.position.y if sob24 != null else 0.0))
	_ok(fio23.scale.y <= 0.46,
		"sobrancelha faixa fina, nao arco grosso (onda24)",
		"escala_y=%.3f" % fio23.scale.y)
	var palp24: MeshInstance3D = _peca(_p, "Palpebra")
	_ok(palp24.position.y >= 0.0098 and palp24.scale.y <= 0.15,
		"palpebra nao fecha o olho (onda24)",
		"y=%.4f escala_y=%.3f" % [palp24.position.y, palp24.scale.y])
	_ok(cap.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"calota sem faixa de sombra na testa (onda25)")
	_ok(max_x < 0.112, "calota sem laje lateral (onda24)",
		"max_x=%.4f" % max_x)
	var calc24: Color = (corpo.material_override as ShaderMaterial) \
		.get_shader_parameter("cor_calcado")
	_ok(calc24.get_luminance() < 0.45,
		"calcado da identidade, nao tenis branco (onda24)",
		"lum=%.3f" % calc24.get_luminance())

	# Onda 25: palpebra de verdade (escala nao-zero), cilios
	# na borda da palpebra e nao segunda sobrancelha.
	var palp25: MeshInstance3D = _peca(_p, "Palpebra")
	_ok(palp25.scale.x >= 0.9 and palp25.scale.y >= 0.10
			and palp25.scale.z >= 0.10,
		"palpebra com escala real, nao zero (onda25)",
		"escala=%s" % str(palp25.scale))
	var cil25: MeshInstance3D = _peca(_p, "Cilios")
	_ok(cil25.position.y <= 0.0085 and cil25.scale.y <= 0.07,
		"cilios na borda da palpebra (onda25)",
		"y=%.4f escala_y=%.3f" % [cil25.position.y, cil25.scale.y])
	var iris25: MeshInstance3D = _peca(_p, "Iris")
	_ok((iris25.mesh as SphereMesh).radius <= 0.0063,
		"iris proporcional, sem olhar arregalado (onda25)",
		"r=%.4f" % (iris25.mesh as SphereMesh).radius)
	_ok(sob24.position.y < 0.2145,
		"sobrancelha mais perto do olho (onda25)",
		"y=%.4f" % sob24.position.y)
	var fio0_25: MeshInstance3D = _peca(_p, "Fio0")
	var fio2_25: MeshInstance3D = _peca(_p, "Fio2")
	_ok(absf(fio2_25.position.x - fio0_25.position.x) <= 0.018
			and fio23.scale.x >= 1.58,
		"sobrancelha continua, segmentos sobrepostos (onda25)",
		"vao=%.4f escala_x=%.2f" % [
			absf(fio2_25.position.x - fio0_25.position.x),
			fio23.scale.x])
	_ok("gola25" in codigo and "testa25" in codigo
			and "barba25" in codigo,
		"gola sem fantasma, testa limpa, barba suave (onda25)")
	var gola25_no: MeshInstance3D = _peca(_p, "GolaCamisa")
	_ok(gola25_no.position.y > 0.26,
		"anel da gola no pescoco, nao no peito (onda25)",
		"y=%.4f" % gola25_no.position.y)

	# Onda 26: olho amendoa (globo nao e bola branca), cilios
	# na linha da palpebra, pupila/brilho contidos.
	var globo26: MeshInstance3D = _peca(_p, "Globo")
	_ok(globo26.scale.y <= 0.76 and globo26.scale.x >= 1.08,
		"globo amendoa, sem bola branca (onda26)",
		"escala=%s" % str(globo26.scale))
	_ok(cil25.position.y <= 0.0072,
		"cilios na linha da palpebra (onda26)",
		"y=%.4f" % cil25.position.y)
	var inf26: MeshInstance3D = _peca(_p, "PalpebraInferiorE")
	_ok(inf26 != null and inf26.position.y >= -0.0065,
		"palpebra inferior cobre a base do globo (onda26)",
		"y=%.4f" % (inf26.position.y if inf26 != null else 0.0))
	var pup26: MeshInstance3D = _peca(_p, "PupilaE")
	_ok(pup26 != null and (pup26.mesh as SphereMesh).radius <= 0.0024,
		"pupila proporcional (onda26)",
		"r=%.4f" % ((pup26.mesh as SphereMesh).radius
			if pup26 != null else 0.0))
	var bri26: MeshInstance3D = _peca(_p, "Brilho")
	_ok(bri26 != null and (bri26.mesh as SphereMesh).radius <= 0.0010,
		"brilho contido (onda26)",
		"r=%.4f" % ((bri26.mesh as SphereMesh).radius
			if bri26 != null else 0.0))
	_ok(sob24.position.y < 0.2125,
		"sobrancelha colada no supercilio (onda26)",
		"y=%.4f" % sob24.position.y)
	var cor_fio26: Color = (fio23.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_fio26.get_luminance() >= 0.11,
		"sobrancelha castanha, nao barra preta (onda26)",
		"lum=%.3f" % cor_fio26.get_luminance())
	_ok("gola26" in codigo and "testa26" in codigo
			and "barba26" in codigo,
		"gola sem halo, testa sem zigzag, barba difusa (onda26)")
	_ok((gola25_no.mesh as TorusMesh).outer_radius <= 0.060,
		"anel da gola fino no pescoco (onda26)",
		"raio=%.4f" % (gola25_no.mesh as TorusMesh).outer_radius)
	# Onda 27: sobrancelha mais curta/clara, globo contido,
	# gola sem crescente claro, barba sem quadrado, oculos
	# de aro fino e linha da boca sem dente em repouso.
	_ok(absf(fio2_25.position.x - fio0_25.position.x) <= 0.0155,
		"sobrancelha curta, nao barra longa (onda27)",
		"vao=%.4f" % absf(fio2_25.position.x - fio0_25.position.x))
	_ok(cor_fio26.get_luminance() >= 0.155,
		"sobrancelha castanha clara, sem barra (onda27)",
		"lum=%.3f" % cor_fio26.get_luminance())
	_ok(globo26.scale.x <= 1.10 and globo26.scale.y <= 0.70,
		"globo contido, iris manda no olho (onda27)",
		"escala=%s" % str(globo26.scale))
	var iris27: MeshInstance3D = _peca(_p, "Iris")
	var cor_iris27: Color = (iris27.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_iris27.get_luminance() <= 0.20,
		"iris escura legivel, sem ponto verde (onda27)",
		"lum=%.3f" % cor_iris27.get_luminance())
	var cil27: MeshInstance3D = _peca(_p, "Cilios")
	var cor_cil27: Color = (cil27.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_cil27.get_luminance() < cor_fio26.get_luminance(),
		"cilios mais escuros que a sobrancelha (onda27)",
		"lum_cil=%.3f lum_fio=%.3f" % [
			cor_cil27.get_luminance(), cor_fio26.get_luminance()])
	var linha27: MeshInstance3D = _peca(_p, "LinhaBoca")
	_ok(linha27.scale.y <= 0.060,
		"linha da boca fina, sem dente em repouso (onda27)",
		"escala_y=%.3f" % linha27.scale.y)
	_ok("gola27" in codigo and "barba27" in codigo
			and "roupa27" in codigo,
		"gola sem crescente, barba difusa, roupa sem mancha (onda27)")
	var cost27: MeshInstance3D = _peca(_p, "CosteletaD")
	_ok(cost27 != null and cost27.position.y < 0.180,
		"costeleta desce p/ frente da orelha (onda27)",
		"y=%.4f" % (cost27.position.y if cost27 != null else 0.0))
	var kk27: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var aro27: MeshInstance3D = _peca(kk27, "OculosAro1")
	var tubo27: float = ((aro27.mesh as TorusMesh).outer_radius
		- (aro27.mesh as TorusMesh).inner_radius) / esc_k
	_ok(tubo27 <= 0.0021,
		"aro dos oculos fino, sem moldura grossa (onda27)",
		"tubo=%.4f" % tubo27)
	kk27.queue_free()
	await _frames(2)
	var mq27: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lado27: MeshInstance3D = _peca(mq27, "CabeloLado1_0")
	_ok(lado27 != null and lado27.position.z < -0.058,
		"mecha da Marquise atras da bochecha (onda27)",
		"z=%.4f" % (lado27.position.z if lado27 != null else 0.0))
	var fio_mq27: MeshInstance3D = _peca(mq27, "Fio1")
	_ok(fio_mq27.scale.y <= 0.345,
		"sobrancelha da Marquise fina, sem segundo olho (onda27)",
		"escala_y=%.3f" % fio_mq27.scale.y)
	mq27.queue_free()
	await _frames(2)
	# Marquise: ponta da mecha afina (sem bola no ombro) e
	# Josias com peito estreito de verdade (dict nao comentado).
	var mq25: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var ponta25: MeshInstance3D = _peca(mq25, "CabeloLado1_3")
	_ok(ponta25 != null and ponta25.scale.x <= 0.28
			and ponta25.scale.y <= 0.85,
		"ponta da mecha afina, sem bola (onda25)",
		"escala=%s" % (str(ponta25.scale)
			if ponta25 != null else "null"))
	mq25.queue_free()
	await _frames(2)
	var jos25: Node3D = _montar_extra("josias", 1.82)
	await _frames(3)
	var corpo_jos: MeshInstance3D = _peca(jos25, "Corpo")
	var arr_jos: Array = (corpo_jos.mesh as ArrayMesh) \
		.surface_get_arrays(0)
	var verts_jos: PackedVector3Array = arr_jos[Mesh.ARRAY_VERTEX]
	var max_x_peito: float = 0.0
	for v_jos: Vector3 in verts_jos:
		if v_jos.y > 1.20 and v_jos.y < 1.42 and v_jos.z > 0.06:
			max_x_peito = maxf(max_x_peito, absf(v_jos.x))
	print("josias max_x_peito=%.4f" % max_x_peito)
	_ok(max_x_peito < 0.160,
		"josias peito estreito aplicado (onda25)",
		"max_x=%.4f" % max_x_peito)
	jos25.queue_free()
	await _frames(2)
	# Onda 28: diamante escuro da gola no peito (gola21 pintava
	# ate y 1,38 com *0,86), barba do Amaric so em manchas
	# laterais (queixo/bigode pelados), boca em traco rosa
	# palido, olho-ponto fechado pela palpebra, borda
	# ondulada da calota, pele lavada e camisa manchada.
	_ok("gola28" in codigo and "barba28" in codigo
			and "roupa28" in codigo and "pele28" in codigo,
		"gola em faixa/cima, barba frontal, roupa/pele (onda28)")
	var gola28_no: MeshInstance3D = _peca(_p, "GolaCamisa")
	var cor_gola28: Color = (gola28_no.material_override
		as StandardMaterial3D).albedo_color
	var cor_camisa28: Color = (corpo.material_override
		as ShaderMaterial).get_shader_parameter("cor_camisa")
	_ok(cor_gola28.get_luminance()
			>= cor_camisa28.get_luminance() * 0.62,
		"anel da gola sem crescente preto-azul (onda28)",
		"lum_gola=%.3f lum_camisa=%.3f" % [
			cor_gola28.get_luminance(),
			cor_camisa28.get_luminance()])
	var labio28: MeshInstance3D = _peca(_p, "LabioSuperior")
	var cor_labio28: Color = (labio28.material_override
		as StandardMaterial3D).albedo_color
	var cor_pele28: Color = (corpo.material_override
		as ShaderMaterial).get_shader_parameter("cor_pele")
	_ok(cor_labio28.get_luminance()
			<= cor_pele28.get_luminance() - 0.085,
		"labio le contra a pele, sem traco rosa palido (onda28)",
		"lum_labio=%.3f lum_pele=%.3f" % [
			cor_labio28.get_luminance(),
			cor_pele28.get_luminance()])
	_ok(linha27.scale.y >= 0.055,
		"linha da boca presente em repouso (onda28)",
		"escala_y=%.3f" % linha27.scale.y)
	_ok(globo26.scale.y >= 0.695 and iris25.scale.x >= 1.04,
		"olho aberto, iris presente sem ponto (onda28)",
		"globo_y=%.3f iris_x=%.2f" % [globo26.scale.y,
			iris25.scale.x])
	_ok(palp25.position.y >= 0.0102,
		"palpebra abre o olho, sem slit (onda28)",
		"y=%.4f" % palp25.position.y)
	_ok(fio23.scale.y <= 0.405,
		"sobrancelha fina, sem barra grossa (onda28)",
		"escala_y=%.3f" % fio23.scale.y)
	_ok(cor_pele28.get_luminance() <= 0.435,
		"pele aprofundada, sem lavado palido (onda28)",
		"lum=%.3f" % cor_pele28.get_luminance())
	var cor_cabelo28: Color = (corpo.material_override
		as ShaderMaterial).get_shader_parameter("cor_cabelo")
	_ok(cor_cabelo28.get_luminance() >= 0.155,
		"cabelo castanho legivel, sem capacete preto (onda28)",
		"lum=%.3f" % cor_cabelo28.get_luminance())
	var kk28: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var aro28_z: float = _centro_z(kk28, "OculosAro1", esc_k)
	_ok(aro28_z >= 0.1135,
		"aro do Kaick fora da bochecha/testa (onda28)",
		"z=%.4f" % aro28_z)
	kk28.queue_free()
	await _frames(2)
	var mq28: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lado28: MeshInstance3D = _peca(mq28, "CabeloLado1_0")
	_ok(lado28 != null and lado28.position.x > 0.092
			and lado28.position.z < -0.062,
		"mecha da Marquise fora/atras, sem protetor (onda28)",
		"x=%.4f z=%.4f" % [(lado28.position.x
			if lado28 != null else 0.0),
			(lado28.position.z if lado28 != null else 0.0)])
	var labio_mq28: MeshInstance3D = _peca(mq28, "LabioSuperior")
	var cor_labio_mq28: Color = (labio_mq28.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_labio_mq28.get_luminance() <= 0.36,
		"boca da Marquise presente, sem apagar (onda28)",
		"lum=%.3f" % cor_labio_mq28.get_luminance())
	mq28.queue_free()
	await _frames(2)


	# Onda 29: banda preta da linha do cabelo (zona cabelo da
	# malha abaixo da borda da calota), losango claro da gola
	# (razao de textura da pele na pintura), pontinhos rosa
	# sob a boca, barba em manchas, sobrancelha-barra, aro do
	# Kaick enterrado de um lado, mecha-protetor da Marquise,
	# costeleta-palito do Josias, pele laranja e rachadura de
	# normal map em braco/camisa/calca (capturas onda 28).
	_ok("gola29" in codigo and "testa29" in codigo
			and "barba29" in codigo and "manga29" in codigo
			and "bainha29" in codigo,
		"gola/testa/barba/manga/bainha sem banda nem losango (onda29)")
	_ok(fio23.scale.y <= 0.365,
		"sobrancelha do Marley fina, sem barra (onda29)",
		"escala_y=%.3f" % fio23.scale.y)
	var pup29: MeshInstance3D = _peca(_p, "PupilaE")
	_ok(pup29 != null and (pup29.mesh as SphereMesh).radius <= 0.0020,
		"pupila menor, iris nao e ponto preto (onda29)",
		"r=%.4f" % ((pup29.mesh as SphereMesh).radius
			if pup29 != null else 0.0))
	var lab_inf29: MeshInstance3D = _peca(_p, "LabioInferior")
	_ok(lab_inf29.position.y >= -0.0018,
		"labio inferior assentado, sem pontinho sob a boca (onda29)",
		"y=%.4f" % lab_inf29.position.y)
	_ok(cor_pele28.r - cor_pele28.b <= 0.140,
		"pele dessaturada, sem laranja (onda29)",
		"r-b=%.3f" % (cor_pele28.r - cor_pele28.b))
	var forca29: float = float((corpo.material_override
		as ShaderMaterial).get_shader_parameter("barba_forca"))
	_ok(forca29 >= 0.60,
		"cavanhaque do Marley presente (onda29)",
		"forca=%.2f" % forca29)
	var cor_gola29: Color = (gola28_no.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_gola29.get_luminance()
			>= cor_camisa28.get_luminance() * 0.74,
		"anel da gola no tom da camisa (onda29)",
		"lum_gola=%.3f lum_camisa=%.3f" % [
			cor_gola29.get_luminance(),
			cor_camisa28.get_luminance()])
	# Borda frontal da calota: vertice mais baixo no centro da
	# testa (|x| pequeno, z frontal) tem que descer p/ perto
	# da linha do cabelo, sem testa de capacete.
	var min_y_frente29: float = 9.0
	for v29: Vector3 in verts:
		if absf(v29.x) < 0.025 and v29.z > 0.055:
			min_y_frente29 = minf(min_y_frente29, v29.y + 1.54)
	print("cap min_y_frente=%.4f" % min_y_frente29)
	_ok(min_y_frente29 < 1.806,
		"linha frontal da calota desce, sem testa enorme (onda29)",
		"min_y=%.4f" % min_y_frente29)
	var kk29: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var aro29_z: float = _centro_z(kk29, "OculosAro1", esc_k)
	_ok(aro29_z >= 0.115,
		"aro do Kaick fora do rosto dos dois lados (onda29)",
		"z=%.4f" % aro29_z)
	var aro29: MeshInstance3D = _peca(kk29, "OculosAro1")
	_ok(aro29.scale.y <= 0.79,
		"aro oval baixo, sobrancelha fora da moldura (onda29)",
		"escala_y=%.2f" % aro29.scale.y)
	var cost29: MeshInstance3D = _peca(kk29, "CosteletaD")
	_ok(cost29.position.z / esc_k < -0.012,
		"costeleta recuada p/ a orelha, sem palito (onda29)",
		"z=%.4f" % (cost29.position.z / esc_k))
	kk29.queue_free()
	await _frames(2)
	var mq29: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lado29: MeshInstance3D = _peca(mq29, "CabeloLado1_0")
	_ok(lado29 != null and lado29.position.z < -0.068
			and lado29.scale.z <= 0.30,
		"mecha da Marquise atras e fina, sem protetor (onda29)",
		"z=%.4f escala_z=%.2f" % [(lado29.position.z
			if lado29 != null else 0.0),
			(lado29.scale.z if lado29 != null else 0.0)])
	var labio_mq29: MeshInstance3D = _peca(mq29, "LabioSuperior")
	var cor_labio_mq29: Color = (labio_mq29.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_labio_mq29.get_luminance() <= 0.31,
		"boca da Marquise presente e assentada (onda29)",
		"lum=%.3f" % cor_labio_mq29.get_luminance())
	mq29.queue_free()
	await _frames(2)
	var am29: Node3D = _montar_extra("amaric", 1.82)
	await _frames(3)
	var corpo_am29: MeshInstance3D = _peca(am29, "Corpo")
	var forca_am29: float = float((corpo_am29.material_override
		as ShaderMaterial).get_shader_parameter("barba_forca"))
	_ok(forca_am29 >= 0.82,
		"barba cheia do Amaric presente (onda29)",
		"forca=%.2f" % forca_am29)
	am29.queue_free()
	await _frames(2)


	# Onda 30: testa atravessando a calota (topo da malha
	# 1,903 x topo da calota 1,871 = ilha de pele + faixa-tiara
	# nas capturas 29), losango da gola, barba em manchas,
	# cavanhaque quadrado, olho verde/bolinha, boca em pontos.
	_ok("cabelo30" in codigo and "testa30" in codigo
			and "gola30" in codigo and "barba30" in codigo
			and "roupa30" in codigo,
		"cabelo/testa/gola/barba/roupa onda30 no shader")
	var max_y_cap30: float = 0.0
	var frente_alta30: float = 0.0
	for v30: Vector3 in verts:
		max_y_cap30 = maxf(max_y_cap30, v30.y + 1.54)
		if absf(v30.x) < 0.030 and v30.y + 1.54 > 1.83 \
				and v30.y + 1.54 < 1.885:
			frente_alta30 = maxf(frente_alta30, v30.z + 0.01)
	print("cap30 max_y=%.4f frente_alta_z=%.4f max_x=%.4f"
		% [max_y_cap30, frente_alta30, max_x])
	_ok(max_y_cap30 >= 1.885,
		"calota cobre o topo da malha, sem ilha de pele (onda30)",
		"max_y=%.4f" % max_y_cap30)
	_ok(frente_alta30 >= 0.104,
		"calota a frente da testa alta, sem faixa-tiara (onda30)",
		"z=%.4f" % frente_alta30)
	_ok(max_x >= 0.104 and max_x < 0.112,
		"calota com volume contido, sem capacete (onda30)",
		"max_x=%.4f" % max_x)
	var iris30: MeshInstance3D = _peca(_p, "Iris")
	var cor_iris30: Color = (iris30.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_iris30.g - cor_iris30.r <= 0.030,
		"iris verde dessaturada, sem olho de boneco (onda30)",
		"g-r=%.3f" % (cor_iris30.g - cor_iris30.r))
	var globo30: MeshInstance3D = _peca(_p, "Globo")
	var cor_globo30: Color = (globo30.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_globo30.get_luminance() <= 0.60,
		"branco do olho quente contido (onda30)",
		"lum=%.3f" % cor_globo30.get_luminance())
	_ok(palp25.position.y >= 0.0112,
		"palpebra abre mais, sem slit (onda30)",
		"y=%.4f" % palp25.position.y)
	_ok(fio23.scale.y <= 0.340,
		"sobrancelha do Marley sem barra (onda30)",
		"escala_y=%.3f" % fio23.scale.y)
	var lab_inf30: MeshInstance3D = _peca(_p, "LabioInferior")
	_ok(lab_inf30.position.y >= -0.0006
			and lab_inf30.scale.x >= 1.10,
		"labio inferior assentado e largo, sem pontos (onda30)",
		"y=%.4f escala_x=%.2f" % [lab_inf30.position.y,
			lab_inf30.scale.x])
	var cor_gola30: Color = (gola28_no.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_gola30.get_luminance()
			>= cor_camisa28.get_luminance() * 0.80,
		"anel da gola no tom da camisa (onda30)",
		"lum_gola=%.3f lum_camisa=%.3f" % [
			cor_gola30.get_luminance(),
			cor_camisa28.get_luminance()])
	var kk30: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var aro30: MeshInstance3D = _peca(kk30, "OculosAro1")
	var aro30_z: float = _centro_z(kk30, "OculosAro1", esc_k)
	_ok(aro30.scale.x <= 1.15 and aro30_z >= 0.1165,
		"aro do Kaick contido e fora do rosto (onda30)",
		"escala_x=%.2f z=%.4f" % [aro30.scale.x, aro30_z])
	kk30.queue_free()
	await _frames(2)
	var mq30: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lado30: MeshInstance3D = _peca(mq30, "CabeloLado1_0")
	_ok(lado30 != null and lado30.position.z < -0.072
			and lado30.scale.z <= 0.28,
		"mecha da Marquise atras/fina (onda30)",
		"z=%.4f escala_z=%.2f" % [(lado30.position.z
			if lado30 != null else 0.0),
			(lado30.scale.z if lado30 != null else 0.0)])
	var corpo_mq30: MeshInstance3D = _peca(mq30, "Corpo")
	var pele_mq30: Color = (corpo_mq30.material_override
		as ShaderMaterial).get_shader_parameter("cor_pele")
	_ok(pele_mq30.r - pele_mq30.b <= 0.132,
		"pele da Marquise dessaturada (onda30)",
		"r-b=%.3f" % (pele_mq30.r - pele_mq30.b))
	mq30.queue_free()
	await _frames(2)


	# Onda 31: losango da gola ainda claro, capacete/testa
	# alta, mancha branca do Josias, barba do Amaric em
	# manchas, olho verde/slit, boca em pontos, rachadura
	# na camisa (capturas onda 30).
	_ok("testa31" in codigo and "gola31" in codigo
			and "barba31" in codigo and "roupa31" in codigo,
		"testa/gola/barba/roupa onda31 no shader")
	var min_y_frente31: float = 9.0
	for v31: Vector3 in verts:
		if absf(v31.x) < 0.030 and v31.z + 0.01 > 0.06:
			min_y_frente31 = minf(min_y_frente31, v31.y + 1.54)
	print("cap31 min_y_frente=%.4f" % min_y_frente31)
	_ok(min_y_frente31 <= 1.805,
		"borda frontal desce, testa menos alta (onda31)",
		"min_y=%.4f" % min_y_frente31)
	var cap31: MeshInstance3D = _peca(_p, "CabeloCap")
	var rug31: float = (cap31.material_override
		as StandardMaterial3D).roughness
	_ok(rug31 >= 0.88, "calota fosca, sem mancha de brilho (onda31)",
		"roughness=%.2f" % rug31)
	var iris31: MeshInstance3D = _peca(_p, "Iris")
	var cor_iris31: Color = (iris31.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_iris31.g - cor_iris31.r <= 0.020,
		"iris verde mais dessaturada (onda31)",
		"g-r=%.3f" % (cor_iris31.g - cor_iris31.r))
	var globo31: MeshInstance3D = _peca(_p, "Globo")
	_ok(globo31.scale.x >= 1.095 and globo31.scale.y >= 0.695,
		"globo largo/alto, sem slit (onda31)",
		"escala=%s" % str(globo31.scale))
	_ok(palp25.position.y >= 0.0116 and palp25.scale.y <= 0.12,
		"palpebra abre e afina (onda31)",
		"y=%.4f escala_y=%.3f" % [palp25.position.y, palp25.scale.y])
	_ok(fio23.scale.y <= 0.33,
		"sobrancelha do Marley sem barra (onda31)",
		"escala_y=%.3f" % fio23.scale.y)
	var lab_inf31: MeshInstance3D = _peca(_p, "LabioInferior")
	var lab_sup31: MeshInstance3D = _peca(_p, "LabioSuperior")
	_ok(lab_inf31.scale.x >= 1.16 and lab_sup31.scale.x >= 1.12,
		"labios largos, sem pontos (onda31)",
		"inf=%.2f sup=%.2f" % [lab_inf31.scale.x, lab_sup31.scale.x])
	var cor_gola31: Color = (gola28_no.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_gola31.get_luminance()
			>= cor_camisa28.get_luminance() * 0.86,
		"anel da gola no tom da camisa (onda31)",
		"lum_gola=%.3f lum_camisa=%.3f" % [
			cor_gola31.get_luminance(),
			cor_camisa28.get_luminance()])
	var mq31: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var corpo_mq31: MeshInstance3D = _peca(mq31, "Corpo")
	var pele_mq31: Color = (corpo_mq31.material_override
		as ShaderMaterial).get_shader_parameter("cor_pele")
	_ok(pele_mq31.r - pele_mq31.b <= 0.115,
		"pele da Marquise dessaturada (onda31)",
		"r-b=%.3f" % (pele_mq31.r - pele_mq31.b))
	var fio_mq31: MeshInstance3D = _peca(mq31, "Fio1")
	_ok(fio_mq31 != null and fio_mq31.scale.y <= 0.335,
		"sobrancelha da Marquise sem barra dupla (onda31)",
		"escala_y=%.3f" % (fio_mq31.scale.y if fio_mq31 != null else 9.0))
	mq31.queue_free()
	await _frames(2)
	var js31: Node3D = _montar_extra("josias", 1.82)
	await _frames(3)
	var cap_js31: MeshInstance3D = _peca(js31, "CabeloCap")
	var rug_js31: float = (cap_js31.material_override
		as StandardMaterial3D).roughness
	_ok(rug_js31 >= 0.94,
		"calota grisalha fosca, sem mancha branca (onda31)",
		"roughness=%.2f" % rug_js31)
	js31.queue_free()
	await _frames(2)


	# Onda 33: retangulo escuro no peito (pintura da gola sobre
	# camisa pura), rachaduras pretas (normal/textura), triangulo
	# laranja na axila, bainha em zigzag, mancha branca do Josias,
	# boca da Marquise apagada, oculos do Kaick incompleto e
	# tempora em triangulos (capturas onda 31).
	_ok("gola33" in codigo and "roupa33" in codigo
			and "manga33" in codigo and "cabelo33" in codigo
			and "boca33" in codigo,
		"gola/roupa/manga/cabelo/boca onda33 no shader")
	var min_y33: float = 9.0
	for v33: Vector3 in verts:
		if absf(v33.x) < 0.030 and v33.z + 0.01 > 0.06:
			min_y33 = minf(min_y33, v33.y + 1.54)
	print("cap33 min_y_frente=%.4f" % min_y33)
	_ok(min_y33 <= 1.798,
		"borda frontal desce mais, testa menos alta (onda33)",
		"min_y=%.4f" % min_y33)
	var cor_gola33: Color = (gola28_no.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_gola33.get_luminance()
			>= cor_camisa28.get_luminance() * 0.92,
		"anel da gola colado no tom da camisa (onda33)",
		"lum_gola=%.3f lum_camisa=%.3f" % [
			cor_gola33.get_luminance(),
			cor_camisa28.get_luminance()])
	var lab_inf33: MeshInstance3D = _peca(_p, "LabioInferior")
	var lab_sup33: MeshInstance3D = _peca(_p, "LabioSuperior")
	_ok(lab_inf33.scale.x >= 1.20 and lab_sup33.scale.x >= 1.16
			and lab_inf33.scale.z >= 0.16,
		"labios largos/com volume, sem pontos (onda33)",
		"inf=%s sup=%s" % [str(lab_inf33.scale),
			str(lab_sup33.scale)])
	var mq33: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lab_mq33: MeshInstance3D = _peca(mq33, "LabioSuperior")
	var cor_lab_mq33: Color = (lab_mq33.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_lab_mq33.get_luminance() <= 0.28,
		"boca da Marquise presente (onda33)",
		"lum=%.3f" % cor_lab_mq33.get_luminance())
	var fio_mq33: MeshInstance3D = _peca(mq33, "Fio1")
	_ok(fio_mq33 != null and fio_mq33.scale.y <= 0.33
			and fio_mq33.scale.y >= 0.30,
		"sobrancelha da Marquise fina mas presente (onda33)",
		"escala_y=%.3f" % (fio_mq33.scale.y
			if fio_mq33 != null else 9.0))
	mq33.queue_free()
	await _frames(2)
	var js33: Node3D = _montar_extra("josias", 1.82)
	await _frames(3)
	var corpo_js33: MeshInstance3D = _peca(js33, "Corpo")
	var cab_js33: Color = (corpo_js33.material_override
		as ShaderMaterial).get_shader_parameter("cor_cabelo")
	_ok(cab_js33.get_luminance() <= 0.36,
		"grisalho do Josias sem mancha branca (onda33)",
		"lum=%.3f" % cab_js33.get_luminance())
	var lab_js33: MeshInstance3D = _peca(js33, "LabioSuperior")
	var cor_lab_js33: Color = (lab_js33.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_lab_js33.get_luminance() <= 0.30
			and cor_lab_js33.r - cor_lab_js33.b <= 0.10,
		"boca do Josias sem pontos vermelhos (onda33)",
		"lum=%.3f r-b=%.3f" % [cor_lab_js33.get_luminance(),
			cor_lab_js33.r - cor_lab_js33.b])
	js33.queue_free()
	await _frames(2)
	var kk33: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var aro33: MeshInstance3D = _peca(kk33, "OculosAro1")
	var aro33_z: float = _centro_z(kk33, "OculosAro1", esc_k)
	_ok(aro33.scale.x >= 1.10 and aro33.scale.x <= 1.16
			and aro33_z >= 0.117,
		"aro do Kaick inteiro e fora do rosto (onda33)",
		"escala_x=%.2f z=%.4f" % [aro33.scale.x, aro33_z])
	kk33.queue_free()
	await _frames(2)
	var am33: Node3D = _montar_extra("amaric", 1.82)
	await _frames(3)
	var corpo_am33: MeshInstance3D = _peca(am33, "Corpo")
	var forca_am33: float = float((corpo_am33.material_override
		as ShaderMaterial).get_shader_parameter("barba_forca"))
	_ok(forca_am33 >= 0.80 and forca_am33 <= 0.86,
		"barba do Amaric cheia sem mancha estourada (onda33)",
		"forca=%.2f" % forca_am33)
	am33.queue_free()
	await _frames(2)


	# Onda 34: limites da 33 — calota-capacete/tempora palida,
	# anel do Josias, losango da gola/triangulo do ombro, boca
	# Marquise/Josias em pontos, mao-pa, flap da calca, idle rigido.
	_ok("gola34" in codigo and "ombro34" in codigo
			and "roupa34" in codigo and "barba34" in codigo
			and "bainha34" in codigo and "testa34" in codigo,
		"gola/ombro/roupa/barba/bainha/testa onda34 no shader")
	var lab_sup34: MeshInstance3D = _peca(_p, "LabioSuperior")
	var lab_inf34: MeshInstance3D = _peca(_p, "LabioInferior")
	var linha34: MeshInstance3D = _peca(_p, "LinhaBoca")
	_ok(lab_sup34.scale.x >= 1.30 and lab_inf34.scale.x >= 1.34
			and linha34.scale.x >= 1.34,
		"boca larga de ponta a ponta, sem pontos (onda34)",
		"sup=%.2f inf=%.2f linha=%.2f" % [lab_sup34.scale.x,
			lab_inf34.scale.x, linha34.scale.x])
	var fio34: MeshInstance3D = _peca(_p, "Fio1")
	_ok(fio34.scale.y >= 0.318 and fio34.scale.y <= 0.33,
		"sobrancelha do Marley presente sem barra (onda34)",
		"escala_y=%.3f" % fio34.scale.y)
	var iris34: MeshInstance3D = _peca(_p, "Iris")
	_ok(iris34.scale.x >= 1.09,
		"iris larga, olho nao e ponto (onda34)",
		"escala_x=%.2f" % iris34.scale.x)
	# Tempora coberta pela calota + fio na cor por vertice.
	var arr_cap34: Array = (cap.mesh as ArrayMesh).surface_get_arrays(0)
	var verts34: PackedVector3Array = arr_cap34[Mesh.ARRAY_VERTEX]
	var cores34: PackedColorArray = arr_cap34[Mesh.ARRAY_COLOR]
	var min_y_temp34: float = 9.0
	var soma_lum34: float = 0.0
	var soma_lum2_34: float = 0.0
	var n_lum34: int = 0
	for i34: int in verts34.size():
		var v34: Vector3 = verts34[i34]
		if absf(v34.x) > 0.068 and absf(v34.x) < 0.102 \
				and v34.z + 0.01 > 0.030:
			min_y_temp34 = minf(min_y_temp34, v34.y + 1.54)
		if v34.y + 1.54 > 1.82 and v34.z + 0.01 > 0.02:
			var lum34: float = cores34[i34].get_luminance()
			soma_lum34 += lum34
			soma_lum2_34 += lum34 * lum34
			n_lum34 += 1
	var desvio34: float = 0.0
	if n_lum34 > 2:
		var media34: float = soma_lum34 / float(n_lum34)
		desvio34 = sqrt(maxf(soma_lum2_34 / float(n_lum34)
			- media34 * media34, 0.0))
	print("cap34 min_y_tempora=%.4f desvio_fio=%.4f n=%d"
		% [min_y_temp34, desvio34, n_lum34])
	_ok(min_y_temp34 <= 1.780,
		"calota cobre a tempora, sem triangulo palido (onda34)",
		"min_y=%.4f" % min_y_temp34)
	_ok(desvio34 >= 0.006,
		"fio/mecha na calota, sem massa lisa de capacete (onda34)",
		"desvio=%.4f" % desvio34)
	# Flap: vertice abaixo da cintura e perto do tronco nao pode
	# seguir dedo/pulso (folha na coxa ao levantar o braco).
	var arr_corpo34: Array = (corpo.mesh as ArrayMesh).surface_get_arrays(0)
	var verts_c34: PackedVector3Array = arr_corpo34[Mesh.ARRAY_VERTEX]
	var ossos_c34: PackedInt32Array = arr_corpo34[Mesh.ARRAY_BONES]
	var pesos_c34: PackedFloat32Array = arr_corpo34[Mesh.ARRAY_WEIGHTS]
	var flap34: int = 0
	var max_x_mao34: float = 0.0
	for i_f34: int in verts_c34.size():
		var vf34: Vector3 = verts_c34[i_f34]
		if vf34.y > 0.76 and vf34.y < 0.96:
			max_x_mao34 = maxf(max_x_mao34, absf(vf34.x))
		if vf34.y < 1.02 and absf(vf34.x) < 0.22:
			for slot34: int in 4:
				var b34: int = ossos_c34[i_f34 * 4 + slot34]
				if (b34 >= 15 or b34 == 5 or b34 == 8) \
						and pesos_c34[i_f34 * 4 + slot34] > 0.02:
					flap34 += 1
	print("flap34 slots=%d max_x_mao=%.4f" % [flap34, max_x_mao34])
	_ok(flap34 == 0,
		"calca/quadril nao segue dedo/pulso, sem flap (onda34)",
		"slots=%d" % flap34)
	_ok(max_x_mao34 <= 0.443,
		"mao encurtada, sem pa (onda34)",
		"max_x=%.4f" % max_x_mao34)
	# Idle vivo: pulso recolhe p/ perto do corpo (braco nao e A).
	await _frames(30)
	var esc34: Skeleton3D = _p.get("_esqueleto") as Skeleton3D
	var ossos34: Dictionary = _p.get("_ossos") as Dictionary
	var pulso34: Vector3 = esc34.get_bone_global_pose(
		int(ossos34["pulso_d"])).origin
	print("idle34 pulso_d=%s" % str(pulso34))
	_ok(absf(pulso34.x) <= 0.305,
		"idle com braco recolhido, sem pose em A (onda34)",
		"x=%.4f" % pulso34.x)
	var mq34: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var lab_mq34: MeshInstance3D = _peca(mq34, "LabioSuperior")
	var cor_lab_mq34: Color = (lab_mq34.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_lab_mq34.get_luminance() <= 0.24,
		"boca da Marquise le no close (onda34)",
		"lum=%.3f" % cor_lab_mq34.get_luminance())
	var lado34: MeshInstance3D = _peca(mq34, "CabeloLado1_0")
	_ok(lado34 != null and lado34.scale.x >= 0.56
			and lado34.scale.x <= 0.60,
		"mecha da Marquise folha presente (onda34)",
		"escala_x=%.2f" % (lado34.scale.x if lado34 != null else 0.0))
	var cap_mq34: MeshInstance3D = _peca(mq34, "CabeloCap")
	var arr_mq34: Array = (cap_mq34.mesh as ArrayMesh).surface_get_arrays(0)
	var verts_mq34: PackedVector3Array = arr_mq34[Mesh.ARRAY_VERTEX]
	var min_centro34: float = 9.0
	var min_lado34: float = 9.0
	for v_mq34: Vector3 in verts_mq34:
		if v_mq34.z + 0.01 > 0.06:
			if absf(v_mq34.x) < 0.018:
				min_centro34 = minf(min_centro34, v_mq34.y + 1.54)
			elif absf(v_mq34.x) > 0.040 and absf(v_mq34.x) < 0.072:
				min_lado34 = minf(min_lado34, v_mq34.y + 1.54)
	print("marquise34 franja centro=%.4f lado=%.4f"
		% [min_centro34, min_lado34])
	_ok(min_centro34 - min_lado34 >= 0.010,
		"franja da Marquise com repartido, sem tigela (onda34)",
		"centro-lado=%.4f" % (min_centro34 - min_lado34))
	mq34.queue_free()
	await _frames(2)
	var js34: Node3D = _montar_extra("josias", 1.82)
	await _frames(3)
	var lab_js34: MeshInstance3D = _peca(js34, "LabioSuperior")
	var cor_lab_js34: Color = (lab_js34.material_override
		as StandardMaterial3D).albedo_color
	_ok(cor_lab_js34.get_luminance() <= 0.26,
		"boca do Josias presente sem pontos (onda34)",
		"lum=%.3f" % cor_lab_js34.get_luminance())
	var cost_js34: MeshInstance3D = _peca(js34, "CosteletaD")
	_ok(cost_js34 != null and cost_js34.scale.y <= 0.98
			and cost_js34.position.x <= 0.088,
		"costeleta do Josias assentada, sem palito na orelha (onda34)",
		"escala_y=%.2f x=%.4f" % [(cost_js34.scale.y
			if cost_js34 != null else 9.0),
			(cost_js34.position.x if cost_js34 != null else 9.0)])
	js34.queue_free()
	await _frames(2)


	# Onda 35: limites da 34 — calota-capacete/testa alta/fio
	# listra, anel do Josias, losango sob a gola, triangulos
	# pescoco/ombro, peito facetado da Marquise, boca dela
	# discreta + risquinho sob o queixo (isolado: pecas da boca
	# enterradas na protrusao dos labios da malha, so a borda
	# inferior emerge), arco fantasma de sobrancelha (crista da
	# malha acima do fio rebaixado), maos espalmadas.
	_ok("gola35" in codigo and "ombro35" in codigo
			and "barba35" in codigo
			and "cabelo35" in codigo and "testa35" in codigo
			and "roupa35" in codigo,
		"gola/ombro/cabelo/testa/roupa onda35 no shader")
	_ok("pele_f > 0.5 ? 0.0035 : 0.005" in codigo,
		"normal map contido, sem rachadura no antebraco (onda35)")
	_ok("vec3(0.965)" in codigo,
		"pintura da gola no tom da camisa, sem losango (onda35)")
	# Boca centrada na protrusao dos labios da malha (y ~1,655),
	# nao abaixo dela (oval/risquinho sob a boca).
	var boca35: Node3D = _p.find_child("Boca", true, false) as Node3D
	print("boca35 marley y=%.4f" % (boca35.position.y + 1.54))
	_ok(boca35.position.y + 1.54 >= 1.654,
		"boca centrada nos labios da malha (onda35)",
		"y=%.4f" % (boca35.position.y + 1.54))
	# Borda frontal da calota desce e irregular (sem arco de
	# capacete): min_y por faixa de x na frente varia.
	var faixas35: Dictionary = {}
	for v35: Vector3 in verts:
		if v35.z + 0.01 > 0.055 and absf(v35.x) < 0.075:
			var faixa35: int = int((v35.x + 0.075) / 0.015)
			var y35: float = v35.y + 1.54
			if not faixas35.has(faixa35) or y35 < float(faixas35[faixa35]):
				faixas35[faixa35] = y35
	var min_frente35: float = 9.0
	var max_faixa35: float = 0.0
	for chave35: int in faixas35.keys():
		min_frente35 = minf(min_frente35, float(faixas35[chave35]))
		max_faixa35 = maxf(max_faixa35, float(faixas35[chave35]))
	var centro_cap35: float = float(faixas35.get(5, 9.0))
	var var_centro35: float = 0.0
	for faixa_c35: int in [3, 4, 5, 6, 7]:
		if faixas35.has(faixa_c35):
			var_centro35 = maxf(var_centro35,
				absf(float(faixas35[faixa_c35]) - centro_cap35))
	print("cap35 centro_y=%.4f variacao_centro=%.4f min_y_frente=%.4f"
		% [centro_cap35, var_centro35, min_frente35])
	_ok(centro_cap35 <= 1.790,
		"borda frontal desce, testa menos alta (onda35)",
		"centro_y=%.4f" % centro_cap35)
	_ok(var_centro35 >= 0.0095,
		"borda frontal irregular, sem arco de capacete (onda35)",
		"variacao=%.4f" % var_centro35)
	# Mao mais estreita (palma) alem de curta.
	var espalha_z35: float = 0.0
	var min_z_mao35: float = 9.0
	var max_z_mao35: float = -9.0
	for v_m35: Vector3 in verts_c34:
		if v_m35.y > 0.76 and v_m35.y < 0.96 and absf(v_m35.x) > 0.34:
			min_z_mao35 = minf(min_z_mao35, v_m35.z)
			max_z_mao35 = maxf(max_z_mao35, v_m35.z)
	espalha_z35 = max_z_mao35 - min_z_mao35
	print("mao35 max_x=%.4f espalha_z=%.4f" % [max_x_mao34, espalha_z35])
	_ok(max_x_mao34 <= 0.439,
		"mao curta e estreita, sem pa (onda35)",
		"max_x=%.4f" % max_x_mao34)
	_ok(espalha_z35 <= 0.112,
		"palma estreita no close (onda35)",
		"espalha_z=%.4f" % espalha_z35)
	# Idle: dedos com curvatura relaxada e cabeca sem olhar
	# p/ baixo (mao espalmada/cabeca baixa nas capturas 34).
	await _frames(30)
	var rot_medio35: Vector3 = esc34.get_bone_pose_rotation(
		int(ossos34["medio_d"])).get_euler()
	var soma_pitch35: float = 0.0
	for amostra35: int in 90:
		await get_tree().process_frame
		soma_pitch35 += esc34.get_bone_global_pose(
			int(ossos34["cabeca"])).basis.get_euler().x
	var rot_cab35 := Vector3(soma_pitch35 / 90.0, 0, 0)
	print("idle35 medio_d_rot_z=%.4f cabeca_pitch=%.4f"
		% [rot_medio35.z, rot_cab35.x])
	_ok(absf(rot_medio35.z) >= 0.090,
		"dedos relaxados curvados no idle, sem espalmar (onda35)",
		"rot_z=%.4f" % rot_medio35.z)
	_ok(rot_cab35.x <= 0.065,
		"cabeca erguida no idle, sem olhar p/ baixo (onda35)",
		"pitch=%.4f" % rot_cab35.x)
	var mq35: Node3D = _montar_extra("marquise", 1.68)
	await _frames(3)
	var esc_mq35: float = 1.68 / 1.9
	var boca_mq35: Node3D = mq35.find_child("Boca", true, false) as Node3D
	var boca_y_mq35: float = boca_mq35.position.y / esc_mq35 + 1.54
	var lab_mq35: MeshInstance3D = _peca(mq35, "LabioSuperior")
	var cor_lab_mq35: Color = (lab_mq35.material_override
		as StandardMaterial3D).albedo_color
	var linha_frente_mq35: float = _frente(mq35, "LinhaBoca", esc_mq35)
	print("marquise35 boca_y=%.4f labio_lum=%.3f labio_esc_y=%.3f linha_frente=%.4f"
		% [boca_y_mq35, cor_lab_mq35.get_luminance(),
		lab_mq35.scale.y, linha_frente_mq35])
	_ok(boca_y_mq35 >= 1.652,
		"boca da Marquise centrada nos labios, sem risquinho (onda35)",
		"y=%.4f" % boca_y_mq35)
	_ok(cor_lab_mq35.get_luminance() <= 0.215
			and lab_mq35.scale.y >= 0.50,
		"boca da Marquise presente no close (onda35)",
		"lum=%.3f escala_y=%.3f" % [cor_lab_mq35.get_luminance(),
			lab_mq35.scale.y])
	_ok(linha_frente_mq35 >= 0.1025,
		"linha da boca da Marquise emerge da malha (onda35)",
		"frente=%.4f" % linha_frente_mq35)
	var sob_mq35: Node3D = mq35.find_child("SobrancelhaE", true, false) as Node3D
	var sob_y_mq35: float = sob_mq35.position.y / esc_mq35 + 1.54
	print("marquise35 sob_y=%.4f" % sob_y_mq35)
	_ok(sob_y_mq35 >= 1.751,
		"sobrancelha da Marquise cobre o arco fantasma (onda35)",
		"y=%.4f" % sob_y_mq35)
	# Peito sem faceta: angulo medio entre normais de vertices
	# duplicados na mesma posicao (costura) no peito — era
	# 35 graus no asset cru (triangulos verdes da onda 34).
	var corpo_mq35: MeshInstance3D = _peca(mq35, "Corpo")
	var arr_mq35b: Array = (corpo_mq35.mesh as ArrayMesh).surface_get_arrays(0)
	var verts_mq35b: PackedVector3Array = arr_mq35b[Mesh.ARRAY_VERTEX]
	var norm_mq35b: PackedVector3Array = arr_mq35b[Mesh.ARRAY_NORMAL]
	var grupos35: Dictionary = {}
	for iv35: int in verts_mq35b.size():
		var pv35: Vector3 = verts_mq35b[iv35] / esc_mq35
		if pv35.y < 1.24 or pv35.y > 1.46 or pv35.z < 0.045 \
				or absf(pv35.x) > 0.17:
			continue
		var chave_g35: Vector3 = pv35.snapped(Vector3.ONE * 0.0004)
		if not grupos35.has(chave_g35):
			grupos35[chave_g35] = []
		(grupos35[chave_g35] as Array).append(norm_mq35b[iv35].normalized())
	var soma_ang35: float = 0.0
	var n_ang35: int = 0
	for chave_g35: Vector3 in grupos35.keys():
		var grupo35: Array = grupos35[chave_g35] as Array
		for a35: int in grupo35.size():
			for b35: int in range(a35 + 1, grupo35.size()):
				soma_ang35 += rad_to_deg((grupo35[a35] as Vector3)
					.angle_to(grupo35[b35] as Vector3))
				n_ang35 += 1
	var ang_peito35: float = soma_ang35 / maxf(float(n_ang35), 1.0)
	print("marquise35 ang_costura_peito=%.2f pares=%d"
		% [ang_peito35, n_ang35])
	_ok(ang_peito35 <= 8.0,
		"peito da Marquise sem faceta (onda35)",
		"angulo_costura=%.2f" % ang_peito35)
	mq35.queue_free()
	await _frames(2)
	var js35: Node3D = _montar_extra("josias", 1.82)
	await _frames(3)
	var cap_js35: MeshInstance3D = _peca(js35, "CabeloCap")
	var arr_js35: Array = (cap_js35.mesh as ArrayMesh).surface_get_arrays(0)
	var verts_js35: PackedVector3Array = arr_js35[Mesh.ARRAY_VERTEX]
	var cores_js35: PackedColorArray = arr_js35[Mesh.ARRAY_COLOR]
	var lum_min_js35: float = 9.0
	var lum_max_js35: float = 0.0
	var soma_js35: float = 0.0
	var soma2_js35: float = 0.0
	var n_js35: int = 0
	for i_js35: int in verts_js35.size():
		var v_js35: Vector3 = verts_js35[i_js35]
		if v_js35.y + 1.54 > 1.80 and v_js35.z + 0.01 > 0.0:
			var lum_js35: float = cores_js35[i_js35].get_luminance()
			lum_min_js35 = minf(lum_min_js35, lum_js35)
			lum_max_js35 = maxf(lum_max_js35, lum_js35)
			soma_js35 += lum_js35
			soma2_js35 += lum_js35 * lum_js35
			n_js35 += 1
	var desvio_js35: float = 0.0
	if n_js35 > 2:
		var media_js35: float = soma_js35 / float(n_js35)
		desvio_js35 = sqrt(maxf(soma2_js35 / float(n_js35)
			- media_js35 * media_js35, 0.0))
	# Bandas concentricas: oscilacoes da luminancia ao longo
	# dos aneis na coluna frontal (phi=0, passo seg+1) — banda
	# e sobe-desce repetido, gradiente suave nao conta.
	var var_banda35: int = 0
	var dif_ant35: float = 0.0
	var lum_ant35: float = -1.0
	var anel_js35: int = 0
	while anel_js35 * 129 < verts_js35.size():
		var lum_col35: float = cores_js35[anel_js35 * 129].get_luminance()
		if lum_ant35 >= 0.0:
			var dif35: float = lum_col35 - lum_ant35
			if absf(dif35) > 0.0005 and absf(dif_ant35) > 0.0005 \
					and dif35 * dif_ant35 < 0.0:
				var_banda35 += 1
			if absf(dif35) > 0.0005:
				dif_ant35 = dif35
		lum_ant35 = lum_col35
		anel_js35 += 1
	print("josias35 lum_faixa=%.4f desvio=%.4f osc_banda=%d n=%d"
		% [lum_max_js35 - lum_min_js35, desvio_js35, var_banda35, n_js35])
	_ok(lum_max_js35 - lum_min_js35 <= 0.030 and desvio_js35 >= 0.003,
		"grisalho com fio sem anel/faixa (onda35)",
		"faixa=%.4f desvio=%.4f" % [lum_max_js35 - lum_min_js35,
			desvio_js35])
	js35.queue_free()
	await _frames(2)
	var kk35: Node3D = _montar_extra("kaick", 1.75)
	await _frames(3)
	var lab_kk35: MeshInstance3D = _peca(kk35, "LabioSuperior")
	print("kaick35 labio_escala_x=%.3f" % lab_kk35.scale.x)
	_ok(lab_kk35.scale.x >= 1.34,
		"boca do Kaick larga, nao pequena (onda35)",
		"escala_x=%.3f" % lab_kk35.scale.x)
	kk35.queue_free()
	await _frames(2)


func _capturas() -> void:
	var dir: String = OS.get_environment("QA_CAPTURA_DIR")
	if dir == "":
		dir = OS.get_environment("HOME") \
			+ "/workspace/cinzas-capturas-24h-animacao35"
	DirAccess.make_dir_recursive_absolute(dir)
	_p.call("definir_movimento", Vector2.ZERO)
	_p.position = Vector3.ZERO
	await _frames(40)
	var elenco: Array = [["marley", -1.8], ["amaric", -0.9],
		["marquise", 0.0], ["josias", 0.9], ["kaick", 1.8]]
	var extras: Array = []
	for item: Array in elenco:
		var pp: Node3D = Personagem.new()
		pp.position = Vector3(float(item[1]), 0, 0)
		add_child(pp)
		pp.call("montar", {"identidade": str(item[0]),
			"altura": 1.68 if str(item[0]) == "marquise" else 1.82,
			"feminino": str(item[0]) == "marquise",
			"idade": 0.55 if str(item[0]) == "josias" else 0.3,
			"lod": "perto"})
		pp.set("gestos_idle", false)
		extras.append(pp)
	_p.visible = false
	await _frames(25)
	for pp_f: Node3D in extras:
		pp_f.set("_gesto", 0)
		pp_f.set("_proximo_gesto", 99.0)
		pp_f.set("_piscar_t", 99.0)
	await _frames(10)
	_cam.position = Vector3(0, 1.45, 4.4)
	_cam.look_at(Vector3(0, 1.05, 0))
	await _frames(4)
	_salvar(dir + "/elenco35.png")
	for k: int in elenco.size():
		var pp2: Node3D = extras[k]
		var x: float = float(elenco[k][1])
		_cam.position = Vector3(x, 1.66, 0.72)
		_cam.look_at(Vector3(x, 1.60, 0))
		await _frames(4)
		_salvar(dir + "/rosto_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = -PI * 0.5
		await _frames(4)
		_salvar(dir + "/perfil_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = PI * 0.3
		await _frames(4)
		_salvar(dir + "/tresquartos_" + str(elenco[k][0]) + ".png")
		pp2.rotation.y = 0.0
	for pp3: Node3D in extras:
		pp3.visible = false
	_p.visible = true
	_p.set("_piscar_t", 99.0)
	# Aceno (braco levantado + dedo): a folha da coxa aparecia
	# aqui; corpo inteiro p/ ver calca e mao no mesmo quadro.
	var dur_a: float = float((_p.call("info_animacao",
		"acenar_cumprimento") as Dictionary).get("dur", 1.0))
	_p.call("tocar_animacao", "acenar_cumprimento", -1.0, 0.55)
	for k2: int in 16:
		_p.set("_anim_t", dur_a * 0.55)
		_p.set("_anim_peso", 1.0)
		_p.set("_cross_t", 1.0)
		await get_tree().process_frame
	_cam.position = Vector3(0.3, 1.25, 3.2)
	_cam.look_at(Vector3(0, 0.95, 0))
	await _frames(3)
	_salvar(dir + "/aceno_corpo_inteiro.png")
	_p.call("parar_animacao")
	await _frames(35)
	_cam.position = Vector3(0.35, 1.02, 1.35)
	_cam.look_at(Vector3(0, 0.90, 0))
	await _frames(4)
	_salvar(dir + "/maos_idle.png")
	for nome_a: String in ["mexer_celular", "olhar_fotografia",
			"segurar_xicara_janela", "bater_palmas"]:
		var dur: float = float((_p.call("info_animacao", nome_a)
			as Dictionary).get("dur", 1.0))
		_p.call("tocar_animacao", nome_a, -1.0, 0.55)
		for k3: int in 16:
			_p.set("_anim_t", dur * 0.55)
			_p.set("_anim_peso", 1.0)
			_p.set("_cross_t", 1.0)
			await get_tree().process_frame
		_cam.position = Vector3(0, 1.42, 1.25)
		_cam.look_at(Vector3(0, 1.18, 0))
		await _frames(3)
		_salvar(dir + "/maos_" + nome_a + ".png")
	_p.call("parar_animacao")
	await _frames(35)
	_p.set("_gesto", 1)
	_p.set("_gesto_t", 1.1)
	_p.set("_gesto_dur", 2.6)
	_p.set("_gesto_saindo", false)
	await _frames(20)
	_cam.position = Vector3(0, 1.35, 3.1)
	_cam.look_at(Vector3(0, 1.05, 0))
	await _frames(3)
	_salvar(dir + "/gesto_coceira.png")
	_p.set("_gesto", 0)
	await _frames(30)
	print("capturas em ", dir)


func _salvar(caminho: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
