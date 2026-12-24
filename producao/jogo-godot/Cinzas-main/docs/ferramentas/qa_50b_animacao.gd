extends Node3D
## QA numérico das 14 melhorias de animação da rodada 50b (headless,
## determinístico): virar com passos, degrau, respiração acoplada à
## passada, mastigação/goles/scroll sincronizados, compressão do
## abraço, passo de ajuste ao levantar, puxar cadeira, porta com
## peso, nega/afirma, encolher ombros, esfregar antebraço e apoio
## na parede. Uso:
##   godot --headless --path . res://docs/ferramentas/qa_50b_animacao.tscn
const PersonagemScript := preload("res://scripts/personagem.gd")
const PlayerScript := preload("res://scripts/player.gd")
const DT: float = 1.0 / 60.0

var falhas: int = 0

func _ok(nome: String, cond: bool, detalhe: String) -> void:
	print(("PASS " if cond else "FAIL ") + nome + " | " + detalhe)
	if not cond:
		falhas += 1

func _novo() -> Node3D:
	var p: Node3D = PersonagemScript.new()
	add_child(p)
	p.montar({"identidade": "marley", "altura": 1.9, "cavanhaque": true,
		"estilo_cabelo": "social", "idade": 0.12, "lod": "medio",
		"semente_anim": 42.0})
	p.set_process(false)
	(p.get("_rng") as RandomNumberGenerator).seed = 12345
	return p

func _osso(p: Node3D, nome: String) -> Vector3:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	return sk.get_bone_pose_rotation(int(ossos[nome])).get_euler()

func _quat(p: Node3D, nome: String) -> Quaternion:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	return sk.get_bone_pose_rotation(int(ossos[nome]))

func _raiz(p: Node3D) -> Vector3:
	return (p.get("_raiz") as Node3D).position

func _escala_tronco(p: Node3D) -> Vector3:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	return sk.get_bone_pose_scale(int(ossos["tronco"]))

func _aquecer(p: Node3D, frames: int = 60) -> void:
	for i: int in frames:
		p.call("_animar", DT)

func _ready() -> void:
	_pivo()
	_degrau()
	_respiracao()
	_comer()
	_beber()
	_celular()
	_abraco()
	_levantar_sofa()
	_sentar_mesa()
	_porta()
	_nega_afirma()
	_encolhe_esfrega()
	_apoio_parede()
	print("QA_50B_ANIMACAO falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)

## 1) Virar no lugar: pernas alternam passos de pivô (não gira como
## pião de perna parada) e o player limita o yaw parado pra o passo
## acompanhar, sem virar lento.
func _pivo() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.set("taxa_curva", 3.0)
	var je_max: float = 0.0
	var jd_max: float = 0.0
	var dom_e: int = 0
	var dom_d: int = 0
	var salto: float = 0.0
	var ant: Quaternion = _quat(p, "quadril_e")
	for i: int in 240:
		p.call("_animar", DT)
		var je: float = _osso(p, "joelho_e").x
		var jd: float = _osso(p, "joelho_d").x
		je_max = maxf(je_max, je)
		jd_max = maxf(jd_max, jd)
		if je > jd + 0.15:
			dom_e += 1
		if jd > je + 0.15:
			dom_d += 1
		var q: Quaternion = _quat(p, "quadril_e")
		salto = maxf(salto, ant.angle_to(q) / DT)
		ant = q
	_ok("1 pivo passos alternados",
		je_max > 0.34 and jd_max > 0.34 and dom_e > 15 and dom_d > 15,
		"joelho_e_max=%.2f joelho_d_max=%.2f dom_e=%d dom_d=%d" % [
			je_max, jd_max, dom_e, dom_d])
	_ok("1 pivo sem salto", salto < 7.0, "vel_max_quadril=%.2f" % salto)
	p.queue_free()
	var pl: CharacterBody3D = PlayerScript.new()
	add_child(pl)
	pl.set_process(false)
	pl.set_physics_process(false)
	pl.set("ferido", false)
	pl.rotation.y = 0.0
	var pico_yaw: float = 0.0
	var frames_180: int = 0
	for i: int in 180:
		var antes: float = pl.rotation.y
		pl.call("_virar_para", Vector3(0, 0, -1), DT)
		pico_yaw = maxf(pico_yaw,
			absf(wrapf(pl.rotation.y - antes, -PI, PI)) / DT)
		if frames_180 == 0 and absf(wrapf(pl.rotation.y - PI, -PI, PI)) < 0.1:
			frames_180 = i
	_ok("1 player virada parado com passo (teto)",
		pico_yaw < 4.3 and frames_180 > 0 and frames_180 < 100,
		"pico_yaw=%.2f rad/s frames_180=%d" % [pico_yaw, frames_180])
	pl.queue_free()

## 2) Degrau: subir levanta o joelho da perna que lidera na medida
## da altura; descer alcança com a ponta e cede na absorção.
func _degrau() -> void:
	var p: Node3D = _novo()
	p.set("velocidade_local", Vector2(0, 1.45))
	_aquecer(p, 120)
	var base_je: float = 0.0
	var base_td: float = 0.0
	var base_raiz: float = 0.0
	for i: int in 120:
		p.call("_animar", DT)
		base_je += _osso(p, "joelho_e").x
		base_td += _osso(p, "tornozelo_d").x
		base_raiz += _raiz(p).y
	base_je /= 120.0
	base_td /= 120.0
	base_raiz /= 120.0
	p.call("avisar_degrau", 0.30)
	var sobe_je: float = 0.0
	var salto: float = 0.0
	var ant: Quaternion = _quat(p, "joelho_e")
	for i: int in 33:
		p.call("_animar", DT)
		sobe_je += _osso(p, "joelho_e").x
		var q: Quaternion = _quat(p, "joelho_e")
		salto = maxf(salto, ant.angle_to(q) / DT)
		ant = q
	sobe_je /= 33.0
	_ok("2 degrau subir levanta joelho",
		sobe_je > base_je + 0.20 and salto < 8.0,
		"joelho_e medio base=%.2f degrau=%.2f salto=%.2f" % [
			base_je, sobe_je, salto])
	for i: int in 90:
		p.call("_animar", DT)
	p.call("avisar_degrau", -0.22)
	var desce_td: float = 0.0
	var desce_raiz: float = 0.0
	for i: int in 33:
		p.call("_animar", DT)
		desce_td += _osso(p, "tornozelo_d").x
		desce_raiz += _raiz(p).y
	desce_td /= 33.0
	desce_raiz /= 33.0
	_ok("2 degrau descer ponta e cede",
		desce_td > base_td + 0.16 and desce_raiz < base_raiz - 0.010,
		"tornozelo_d medio base=%.2f desce=%.2f raiz base=%.3f desce=%.3f" % [
			base_td, desce_td, base_raiz, desce_raiz])
	p.queue_free()

## 3) Respiração: correndo acopla à passada (~1 respiração a cada
## 2 passos) e o peito expande mais de frente (torácica) no esforço
## do que no repouso (abdominal, mais largura).
func _respiracao() -> void:
	var p: Node3D = _novo()
	_aquecer(p, 120)
	var esc_rep: Vector3 = Vector3.ZERO
	var amp_x_rep: float = 0.0
	var amp_z_rep: float = 0.0
	var min_x: float = 9.0
	var max_x: float = -9.0
	var min_z: float = 9.0
	var max_z: float = -9.0
	for i: int in 600:
		p.call("_animar", DT)
		esc_rep = _escala_tronco(p)
		min_x = minf(min_x, esc_rep.x)
		max_x = maxf(max_x, esc_rep.x)
		min_z = minf(min_z, esc_rep.z)
		max_z = maxf(max_z, esc_rep.z)
	amp_x_rep = max_x - min_x
	amp_z_rep = max_z - min_z
	p.set("velocidade_local", Vector2(0, 3.15))
	p.set("velocidade_visual", 3.15)
	_aquecer(p, 300)
	var fase0: float = float(p.get("_fase"))
	var resp0: float = float(p.get("_resp_fase"))
	min_x = 9.0
	max_x = -9.0
	min_z = 9.0
	max_z = -9.0
	for i: int in 600:
		p.call("_animar", DT)
		var e: Vector3 = _escala_tronco(p)
		min_x = minf(min_x, e.x)
		max_x = maxf(max_x, e.x)
		min_z = minf(min_z, e.z)
		max_z = maxf(max_z, e.z)
	var razao: float = (float(p.get("_resp_fase")) - resp0) \
		/ maxf(float(p.get("_fase")) - fase0, 0.01)
	var amp_x_cor: float = max_x - min_x
	var amp_z_cor: float = max_z - min_z
	_ok("3 respiracao acopla passada", razao > 0.42 and razao < 0.62,
		"resp/passada=%.2f (alvo ~0.50)" % razao)
	_ok("3 respiracao toracica no esforco",
		amp_z_cor > amp_x_cor * 0.95 and amp_z_cor > amp_z_rep * 1.8,
		"repouso dx=%.3f dz=%.3f correr dx=%.3f dz=%.3f" % [
			amp_x_rep, amp_z_rep, amp_x_cor, amp_z_cor])
	p.queue_free()

## 4) Comer: mastigação lateral da mandíbula, pausa quando o garfo
## sobe (boca abre pra garfada, não mastiga no ar) e engole.
func _comer() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "comer")
	_aquecer(p, 240)
	var rot_max: float = 0.0
	var aber_garfada: float = 0.0
	var n_garfada: int = 0
	var aber_mastiga: float = 0.0
	var n_mastiga: int = 0
	var cab_antes: float = 0.0
	var engole_max: float = 0.0
	for i: int in 630:  # 2 loops
		p.call("_animar", DT)
		rot_max = maxf(rot_max, absf((p.get("_boca") as Node3D).rotation.z))
		var fase: float = fposmod(float(p.get("_anim_t"))
			/ float(p.get("_anim_dur")), 1.0)
		var pecas: Dictionary = p.get("_boca_pecas")
		var labio: Node3D = (pecas["LabioInferior"] as Array)[0]
		var aber: float = -labio.position.y * 100.0
		if fase > 0.30 and fase < 0.46:
			aber_garfada += aber
			n_garfada += 1
		if fase > 0.58 and fase < 0.92:
			aber_mastiga += aber
			n_mastiga += 1
		var cab: float = _osso(p, "cabeca").x
		if fase > 0.86 and fase < 0.99:
			engole_max = maxf(engole_max, cab - cab_antes)
		cab_antes = cab
	aber_garfada /= maxf(float(n_garfada), 1.0)
	aber_mastiga /= maxf(float(n_mastiga), 1.0)
	_ok("4 mastigacao lateral", rot_max > 0.045,
		"facial_rot_max=%.3f" % rot_max)
	_ok("4 mastiga entre garfadas",
		aber_garfada > aber_mastiga + 0.10,
		"abertura_garfada=%.2f abertura_mastiga=%.2f (garfada abre mais)" % [
			aber_garfada, aber_mastiga])
	p.queue_free()

## 5) Beber em goles: pulso (copo) e cabeça oscilam juntos durante
## o contato, não uma pose congelada inclinada.
func _beber() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "beber")
	_aquecer(p, 240)
	var pulsos: Array[float] = []
	var cabecas: Array[float] = []
	for i: int in 680:  # 2 loops
		p.call("_animar", DT)
		var fase: float = fposmod(float(p.get("_anim_t"))
			/ float(p.get("_anim_dur")), 1.0)
		if fase > 0.34 and fase < 0.68:
			pulsos.append(_osso(p, "pulso_d").x)
			cabecas.append(_osso(p, "cabeca").x)
	var pmin: float = 9.0
	var pmax: float = -9.0
	var cmin: float = 9.0
	var cmax: float = -9.0
	for v: float in pulsos:
		pmin = minf(pmin, v)
		pmax = maxf(pmax, v)
	for v: float in cabecas:
		cmin = minf(cmin, v)
		cmax = maxf(cmax, v)
	# Correlação pulso×cabeça (copo inclina = cabeça acompanha).
	var mp: float = 0.0
	var mc: float = 0.0
	for i: int in pulsos.size():
		mp += pulsos[i]
		mc += cabecas[i]
	mp /= maxf(float(pulsos.size()), 1.0)
	mc /= maxf(float(cabecas.size()), 1.0)
	var cov: float = 0.0
	var vp: float = 0.0
	var vc: float = 0.0
	for i: int in pulsos.size():
		cov += (pulsos[i] - mp) * (cabecas[i] - mc)
		vp += (pulsos[i] - mp) * (pulsos[i] - mp)
		vc += (cabecas[i] - mc) * (cabecas[i] - mc)
	var corr: float = cov / maxf(sqrt(vp * vc), 0.0001)
	var reversoes: int = 0
	var dir_ant: int = 0
	for i: int in range(1, pulsos.size()):
		var d: float = pulsos[i] - pulsos[i - 1]
		var dir: int = 1 if d > 0.0012 else (-1 if d < -0.0012 else 0)
		if dir != 0 and dir_ant != 0 and dir != dir_ant:
			reversoes += 1
		if dir != 0:
			dir_ant = dir
	_ok("5 beber goles copo+cabeca",
		pmax - pmin > 0.10 and cmax - cmin > 0.05 and corr < -0.45
			and reversoes >= 10,
		"pulso_exc=%.2f cabeca_exc=%.2f corr=%.2f reversoes=%d" % [
			pmax - pmin, cmax - cmin, corr, reversoes])
	p.queue_free()

## 6) Celular: polegar rola (varredura) e para pra ler; os olhos
## descem acompanhando o conteúdo entre rolagens.
func _celular() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "mexer_celular")
	_aquecer(p, 180)
	var pol_min: float = 9.0
	var pol_max: float = -9.0
	var pol_ant: float = _osso(p, "polegar_d").z
	var parados: int = 0
	var total: int = 720
	for i: int in total:
		p.call("_animar", DT)
		var pol: float = _osso(p, "polegar_d").z
		pol_min = minf(pol_min, pol)
		pol_max = maxf(pol_max, pol)
		if absf(pol - pol_ant) / DT < 0.08:
			parados += 1
		pol_ant = pol
	var frac_parado: float = float(parados) / float(total)
	_ok("6 celular scroll com pausa de leitura",
		pol_max - pol_min > 0.42 and frac_parado > 0.30
			and frac_parado < 0.92,
		"polegar_exc=%.2f frac_lendo=%.2f" % [
			pol_max - pol_min, frac_parado])
	p.queue_free()

## 7) Abraço: compressão do tronco nos apertos (escala cede) e
## ombros fecham junto, em ciclos — não só tapinha.
func _abraco() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "abracar")
	var esc_min: float = 9.0
	var esc_max: float = -9.0
	var omb_min: float = 9.0
	var omb_max: float = -9.0
	var escs: Array[float] = []
	var ombs: Array[float] = []
	for i: int in 360:
		p.call("_animar", DT)
		if i > 215:  # contato assentado (segura)
			var e: Vector3 = _escala_tronco(p)
			esc_min = minf(esc_min, e.x)
			esc_max = maxf(esc_max, e.x)
			var omb: float = absf(_osso(p, "ombro_e").z) \
				+ absf(_osso(p, "ombro_d").z)
			omb_min = minf(omb_min, omb)
			omb_max = maxf(omb_max, omb)
			escs.append(e.x)
			ombs.append(omb)
	var me: float = 0.0
	var mo: float = 0.0
	for i: int in escs.size():
		me += escs[i]
		mo += ombs[i]
	me /= maxf(float(escs.size()), 1.0)
	mo /= maxf(float(ombs.size()), 1.0)
	var cov7: float = 0.0
	var ve7: float = 0.0
	var vo7: float = 0.0
	for i: int in escs.size():
		cov7 += (escs[i] - me) * (ombs[i] - mo)
		ve7 += (escs[i] - me) * (escs[i] - me)
		vo7 += (ombs[i] - mo) * (ombs[i] - mo)
	var corr7: float = cov7 / maxf(sqrt(ve7 * vo7), 0.0001)
	_ok("7 abraco compressao tronco",
		esc_min < 0.990 and esc_max - esc_min > 0.030 and corr7 > 0.45,
		"escala_x min=%.3f exc=%.3f corr_aperto=%.2f" % [
			esc_min, esc_max - esc_min, corr7])
	_ok("7 abraco ombros fecham no aperto", omb_max - omb_min > 0.08,
		"ombro_z_soma exc=%.2f" % (omb_max - omb_min))
	p.queue_free()

## 8) Levantar do sofá: passo de ajuste ao ficar em pé (um pé
## procura equilíbrio) em vez de nascer plantado simétrico.
func _levantar_sofa() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "levantar_sofa")
	var quad_e_fim_min: float = 9.0
	var quad_e_fim_max: float = -9.0
	var assimetria_max: float = 0.0
	for i: int in 150:
		p.call("_animar", DT)
		var fase: float = float(p.get("_anim_t")) \
			/ float(p.get("_anim_dur"))
		if fase > 0.72 and fase < 1.0:
			quad_e_fim_min = minf(quad_e_fim_min, _osso(p, "quadril_e").x)
			quad_e_fim_max = maxf(quad_e_fim_max, _osso(p, "quadril_e").x)
			assimetria_max = maxf(assimetria_max, absf(
				_osso(p, "quadril_e").x - _osso(p, "quadril_d").x))
	_ok("8 levantar sofa passo de ajuste",
		assimetria_max > 0.16
			and quad_e_fim_max - quad_e_fim_min > 0.14,
		"assimetria_quadril=%.2f excursao_e=%.2f" % [
			assimetria_max, quad_e_fim_max - quad_e_fim_min])
	p.queue_free()

## 9) Sentar à mesa: puxa/acomoda a cadeira (mão procura atrás no
## início) e desliza pra perto da mesa no fim.
func _sentar_mesa() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "sentar_mesa")
	var mao_atras_max: float = -9.0
	var raiz_z_ini: float = 0.0
	var raiz_z_fim: float = -9.0
	for i: int in 130:
		p.call("_animar", DT)
		var fase: float = float(p.get("_anim_t")) \
			/ float(p.get("_anim_dur"))
		if fase < 0.30:
			mao_atras_max = maxf(mao_atras_max, _osso(p, "ombro_d").x)
		if fase > 0.55 and fase < 0.65:
			raiz_z_ini = _raiz(p).z
		if fase > 0.85 and fase < 1.0:
			raiz_z_fim = maxf(raiz_z_fim, _raiz(p).z)
	_ok("9 sentar mesa puxa cadeira", mao_atras_max > 0.62,
		"ombro_d.x_max_inicio=%.2f" % mao_atras_max)
	_ok("9 sentar mesa acomoda perto", raiz_z_fim > -0.065,
		"raiz_z meio=%.3f fim=%.3f" % [raiz_z_ini, raiz_z_fim])
	p.queue_free()

## 10) Porta com peso: tensão antes de ceder e recuo do corpo
## quando ela abre (raiz volta), mão acompanha o arco.
func _porta() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.call("tocar_animacao", "abrir_porta")
	var raiz_z_contato: float = 0.0
	var raiz_z_min_pos: float = 9.0
	var pulso_y_exc_min: float = 9.0
	var pulso_y_exc_max: float = -9.0
	var tronco_tensao: float = 0.0
	for i: int in 150:
		p.call("_animar", DT)
		var fase: float = float(p.get("_anim_t")) \
			/ float(p.get("_anim_dur"))
		if fase > 0.40 and fase < 0.50:
			raiz_z_contato = _raiz(p).z
			tronco_tensao = maxf(tronco_tensao, _osso(p, "tronco").x)
		if fase > 0.52 and fase < 0.72:
			raiz_z_min_pos = minf(raiz_z_min_pos, _raiz(p).z)
		if fase > 0.30:
			pulso_y_exc_min = minf(pulso_y_exc_min, _osso(p, "pulso_d").y)
			pulso_y_exc_max = maxf(pulso_y_exc_max, _osso(p, "pulso_d").y)
	_ok("10 porta recuo ao ceder",
		raiz_z_min_pos < raiz_z_contato - 0.025,
		"raiz_z contato=%.3f min_pos=%.3f" % [
			raiz_z_contato, raiz_z_min_pos])
	_ok("10 porta mao no arco da macaneta",
		pulso_y_exc_max - pulso_y_exc_min > 0.55 and tronco_tensao > 0.17,
		"pulso_d.y exc=%.2f tronco_tensao=%.2f" % [
			pulso_y_exc_max - pulso_y_exc_min, tronco_tensao])
	p.queue_free()

## 11) Nega/afirma: cabeça oscila em yaw (nega, amplitude caindo)
## ou pitch (afirma, dois acenos), sem girar o tronco junto.
func _nega_afirma() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.set("gesto_pedido", "nega")
	var yaw_min: float = 9.0
	var yaw_max: float = -9.0
	var tronco_yaw_max: float = 0.0
	for i: int in 130:
		p.call("_animar", DT)
		yaw_min = minf(yaw_min, _osso(p, "cabeca").y)
		yaw_max = maxf(yaw_max, _osso(p, "cabeca").y)
		tronco_yaw_max = maxf(tronco_yaw_max, absf(_osso(p, "tronco").y))
	_ok("11 nega cabeca", yaw_max - yaw_min > 0.42
		and tronco_yaw_max < 0.16,
		"cabeca_yaw_exc=%.2f tronco_yaw_max=%.2f" % [
			yaw_max - yaw_min, tronco_yaw_max])
	_aquecer(p, 90)
	p.set("gesto_pedido", "afirma")
	var pitch_min: float = 9.0
	var pitch_max: float = -9.0
	var picos: int = 0
	var ant: float = 0.0
	var subindo: bool = false
	for i: int in 130:
		p.call("_animar", DT)
		var pitch: float = _osso(p, "cabeca").x
		pitch_min = minf(pitch_min, pitch)
		pitch_max = maxf(pitch_max, pitch)
		if pitch > ant + 0.004:
			subindo = true
		elif subindo and pitch < ant - 0.004:
			picos += 1
			subindo = false
		ant = pitch
	_ok("11 afirma cabeca dois acenos",
		pitch_max - pitch_min > 0.16 and picos >= 2,
		"cabeca_pitch_exc=%.2f picos=%d" % [pitch_max - pitch_min, picos])
	p.queue_free()

## 12/13) Idle novos: encolher ombros (ombros sobem/abrem, cabeça
## afunda) e esfregar antebraço (mão varre o outro braço).
func _encolhe_esfrega() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.set("_gesto", 9)
	p.set("_gesto_t", 0.0)
	p.set("_gesto_dur", 2.6)
	p.set("_gesto_saindo", false)
	p.set("_gesto_espelho", false)
	var omb_z_max: float = 0.0
	var cab_min: float = 9.0
	for i: int in 156:
		p.call("_animar", DT)
		omb_z_max = maxf(omb_z_max, absf(_osso(p, "ombro_e").z)
			+ absf(_osso(p, "ombro_d").z))
		cab_min = minf(cab_min, _osso(p, "cabeca").x)
	_ok("12 encolher ombros idle", omb_z_max > 0.55,
		"ombro_z_soma_max=%.2f cabeca_pitch_min=%.2f" % [
			omb_z_max, cab_min])
	p.set("_gesto", 10)
	p.set("_gesto_t", 0.0)
	p.set("_gesto_dur", 3.4)
	p.set("_gesto_saindo", false)
	p.set("_gesto_peso", 0.0)
	var cot_min: float = 9.0
	var cot_max: float = -9.0
	for i: int in 204:
		p.call("_animar", DT)
		var cot: float = _osso(p, "cotovelo_d").x
		cot_min = minf(cot_min, cot)
		cot_max = maxf(cot_max, cot)
	_ok("13 esfregar antebraco idle", cot_max - cot_min > 0.45,
		"cotovelo_d exc=%.2f" % (cot_max - cot_min))
	p.queue_free()

## 14) Apoio na parede/mesa ao parar: braço estende pro lado do
## apoio, tronco inclina pra ele e o peso transfere (raiz desloca).
func _apoio_parede() -> void:
	var p: Node3D = _novo()
	_aquecer(p)
	p.set("gesto_pedido", "apoia_parede_d")
	var omb_z_max: float = 0.0
	var tronco_roll_max: float = 0.0
	var raiz_x_max: float = 0.0
	for i: int in 150:
		p.call("_animar", DT)
		omb_z_max = maxf(omb_z_max, _osso(p, "ombro_d").z)
		tronco_roll_max = maxf(tronco_roll_max, _osso(p, "tronco").z)
		raiz_x_max = maxf(raiz_x_max, _raiz(p).x)
	_ok("14 apoia parede braco+tronco+peso",
		omb_z_max > 0.85 and tronco_roll_max > 0.07
			and raiz_x_max > 0.025,
		"ombro_d.z_max=%.2f tronco_roll=%.2f raiz_x=%.3f" % [
			omb_z_max, tronco_roll_max, raiz_x_max])
	p.queue_free()
