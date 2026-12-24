extends Node3D
## QA numérico de animação (headless, determinístico): chama _animar
## com delta fixo e mede a pose aplicada no esqueleto — deslize do pé
## em apoio, sinais de bacia/tronco, continuidade de junta, velocidade
## nos keyframes de loop, repetição mecânica da conversa e variedade
## de gestos idle. Uso:
##   godot --headless --path . res://docs/ferramentas/qa_animacao_real.tscn
const PersonagemScript := preload("res://scripts/personagem.gd")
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
	var idx: int = int(ossos[nome])
	return sk.get_bone_pose_rotation(idx).get_euler()

func _quat(p: Node3D, nome: String) -> Quaternion:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	return sk.get_bone_pose_rotation(int(ossos[nome]))

func _vel_angular(a: Quaternion, b: Quaternion) -> float:
	return a.angle_to(b) / DT

func _pe_mundo(p: Node3D, nome: String) -> Vector3:
	var sk: Skeleton3D = p.get("_esqueleto")
	var ossos: Dictionary = p.get("_ossos")
	var idx: int = int(ossos[nome])
	return sk.global_transform * sk.get_bone_global_pose(idx).origin

func _ready() -> void:
	_marcha(1.45, "andar")
	_marcha(3.15, "correr")
	_parada()
	_transicoes()
	_loop_comer()
	_conversa()
	_idle_variedade()
	_acoes()
	_api()
	print("QA_ANIMACAO_REAL falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)

## Marcha em velocidade constante: pé em apoio deve ficar parado no
## mundo (velocidade ~0); bacia gira com a perna da frente, tronco
## contra-gira, peso desloca pro lado do apoio.
func _marcha(v: float, rotulo: String) -> void:
	var p: Node3D = _novo()
	p.set("velocidade_local", Vector2(0, v))
	p.set("velocidade_visual", v)
	var deslize_soma: float = 0.0
	var deslize_pico: float = 0.0
	var amostras: int = 0
	var pe_ant: Vector3 = Vector3.ZERO
	var sinal_bacia: float = 0.0
	var sinal_tronco: float = 0.0
	var sinal_raiz_x: float = 0.0
	var bob_min: float = 9.0
	var bob_max: float = -9.0
	var salto_max: float = 0.0
	var bins: Array = []
	for b: int in 12:
		bins.append([0.0, 0])
	var quad_ant: Vector3 = Vector3.ZERO
	for i: int in 600:
		p.position.z += v * DT
		p.call("_animar", DT)
		var fase: float = float(p.get("_fase"))
		var pe: Vector3 = _pe_mundo(p, "tornozelo_e")
		var quad: Vector3 = _osso(p, "quadril_e")
		if i > 120:
			salto_max = maxf(salto_max, (quad - quad_ant).length() / DT)
			var raiz: Node3D = p.get("_raiz")
			bob_min = minf(bob_min, raiz.position.y)
			bob_max = maxf(bob_max, raiz.position.y)
			# Pe plano no chao: fase [2,0, 4,2]. Nas bordas do apoio o
			# tornozelo viaja sobre calcanhar/ponta legitimamente.
			var f: float = fposmod(fase, TAU)
			if i > 121:
				var vz_bin: float = (pe.z - pe_ant.z) / DT
				var bi: int = clampi(int(f / TAU * 12.0), 0, 11)
				bins[bi][0] = float(bins[bi][0]) + vz_bin
				bins[bi][1] = int(bins[bi][1]) + 1
			if f > 2.0 and f < 4.2:
				var vz: float = absf(pe.z - pe_ant.z) / DT
				deslize_soma += vz
				deslize_pico = maxf(deslize_pico, vz)
				amostras += 1
			# Perna esquerda à frente (fase~PI/2): bacia yaw>0 (quadril
			# esquerdo à frente), tronco yaw<0 (ombro direito à frente),
			# raiz x<0 (peso sobre a esquerda, lado -X).
			if absf(f - 1.22) < 0.06:
				sinal_bacia = _osso(p, "bacia").y
				sinal_tronco = _osso(p, "tronco").y
				sinal_raiz_x = (p.get("_raiz") as Node3D).position.x
		pe_ant = pe
		quad_ant = quad
	var deslize_medio: float = deslize_soma / maxf(float(amostras), 1.0)
	var perfil: String = ""
	for b: int in 12:
		var media_bin: float = float(bins[b][0]) \
			/ maxf(float(bins[b][1]), 1.0)
		perfil += " %.2f" % media_bin
	print("  perfil vz do pe por fase (mundo, ideal apoio~0):", perfil)
	_ok(rotulo + " pe sem deslizar (medio)", deslize_medio < 0.18 * v,
		"deslize_medio=%.3f m/s (v=%.2f, %.0f%%)" % [deslize_medio, v,
			100.0 * deslize_medio / v])
	_ok(rotulo + " pe sem deslizar (pico)", deslize_pico < 0.40 * v,
		"deslize_pico=%.3f m/s (%.0f%% de v)" % [deslize_pico,
			100.0 * deslize_pico / v])
	_ok(rotulo + " bacia gira com perna da frente", sinal_bacia > 0.02,
		"bacia_yaw=%.3f rad" % sinal_bacia)
	_ok(rotulo + " tronco contra-gira", sinal_tronco < -0.03,
		"tronco_yaw=%.3f rad" % sinal_tronco)
	_ok(rotulo + " peso sobre pe de apoio", sinal_raiz_x < -0.006,
		"raiz_x=%.3f m" % sinal_raiz_x)
	_ok(rotulo + " balanco vertical", bob_max - bob_min > 0.018,
		"excursao=%.3f m" % (bob_max - bob_min))
	_ok(rotulo + " junta sem salto", salto_max < 9.0,
		"vel_max_quadril=%.2f rad/s" % salto_max)
	p.queue_free()

## Parada: soltar o analógico no meio da passada não congela a perna
## aberta — os pés assentam juntos e a pose chega ao idle sem salto.
func _parada() -> void:
	var p: Node3D = _novo()
	p.set("velocidade_local", Vector2(0, 1.45))
	for i: int in 240:
		p.position.z += 1.45 * DT
		p.call("_animar", DT)
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	var salto: float = 0.0
	var salto_frame: int = -1
	var ant_e: Quaternion = _quat(p, "quadril_e")
	var ant_d: Quaternion = _quat(p, "quadril_d")
	var fim_e: float = 0.0
	var fim_d: float = 0.0
	for i: int in 180:
		p.call("_animar", DT)
		var qe: Quaternion = _quat(p, "quadril_e")
		var qd: Quaternion = _quat(p, "quadril_d")
		var vel_parada: float = maxf(_vel_angular(ant_e, qe),
			_vel_angular(ant_d, qd))
		if vel_parada > salto:
			salto = vel_parada
			salto_frame = i
		ant_e = qe
		ant_d = qd
		fim_e = _osso(p, "quadril_e").x
		fim_d = _osso(p, "quadril_d").x
	_ok("parada sem salto de junta", salto < 6.0,
		"vel_max=%.2f rad/s frame=%d" % [salto, salto_frame])
	_ok("parada pes assentam", absf(fim_e) < 0.16 and absf(fim_d) < 0.16,
		"quadril_e.x=%.3f quadril_d.x=%.3f" % [fim_e, fim_d])
	p.queue_free()

## Transições do diretor: nenhuma junta teleporta ao trocar de ação
## nem ao parar no meio.
func _transicoes() -> void:
	var p: Node3D = _novo()
	var nomes: Array = ["sentar_sofa", "levantar_sofa", "sentar_mesa",
		"levantar_mesa", "deitar_cama", "levantar_cama", "abracar",
		"mexer_celular", "comer", "beber"]
	var salto_global: float = 0.0
	var pior: String = ""
	for i: int in 60:  # aquece: sai do rest pose pro idle
		p.call("_animar", DT)
	for nome: String in nomes:
		p.call("tocar_animacao", nome)
		var ant: Dictionary = {}
		for osso: String in ["ombro_e", "ombro_d", "cotovelo_d",
				"quadril_e", "tronco", "cabeca"]:
			ant[osso] = _quat(p, osso)
		var raiz_ant: Vector3 = (p.get("_raiz") as Node3D).position
		for i: int in 240:
			p.call("_animar", DT)
			for osso: String in ant.keys():
				var atual: Quaternion = _quat(p, osso)
				var vel: float = _vel_angular(ant[osso] as Quaternion, atual)
				if vel > salto_global:
					salto_global = vel
					pior = nome + "/" + osso + " frame=" + str(i)
				ant[osso] = atual
			var raiz: Vector3 = (p.get("_raiz") as Node3D).position
			var vel_raiz: float = (raiz - raiz_ant).length() / DT
			if vel_raiz > 1.6:
				salto_global = maxf(salto_global, vel_raiz * 4.0)
				pior = nome + "/raiz"
			raiz_ant = raiz
		p.call("parar_animacao")
		for i: int in 90:
			p.call("_animar", DT)
	_ok("transicoes sem teleporte", salto_global < 7.5,
		"vel_max=%.2f rad/s em %s" % [salto_global, pior])
	p.queue_free()

## Loop de comer: a mão não pode parar em cada keyframe (quintic por
## trecho zera a velocidade em todo quadro-chave = robô pulsando).
func _loop_comer() -> void:
	var p: Node3D = _novo()
	p.call("tocar_animacao", "comer")
	for i: int in 120:
		p.call("_animar", DT)
	var velocidades: Array[float] = []
	var ant: float = _osso(p, "cotovelo_d").x
	for i: int in 189:  # um loop de 3,15s
		p.call("_animar", DT)
		var atual: float = _osso(p, "cotovelo_d").x
		velocidades.append(absf(atual - ant) / DT)
		ant = atual
	velocidades.sort()
	var mediana: float = velocidades[velocidades.size() / 2]
	var p90: float = velocidades[int(float(velocidades.size()) * 0.9)]
	var lentas: int = 0
	for vv: float in velocidades:
		if vv < 0.10 * p90:
			lentas += 1
	var frac_lenta: float = float(lentas) / float(velocidades.size())
	_ok("comer mao nao para nos keyframes",
		mediana > 0.30 * p90 and frac_lenta < 0.16,
		"vel_mediana=%.3f vel_p90=%.3f frac_quase_parada=%.2f" % [mediana,
			p90, frac_lenta])
	p.queue_free()

## Conversa: gestos por eventos (frases/pausas), não seno de período
## fixo — intervalos entre picos variam e há pausas de verdade.
func _conversa() -> void:
	var p: Node3D = _novo()
	p.set("falando", true)
	p.set("gesticulando", true)
	for i: int in 120:
		p.call("_animar", DT)
	var serie: Array[float] = []
	for i: int in 720:  # 12s
		p.call("_animar", DT)
		serie.append(_osso(p, "ombro_d").x)
	var picos: Array[int] = []
	for i: int in range(2, serie.size() - 2):
		if serie[i] < serie[i - 1] and serie[i] <= serie[i + 1] \
				and serie[i] < -0.72:
			if picos.is_empty() or i - picos[picos.size() - 1] > 18:
				picos.append(i)
	var intervalos: Array[float] = []
	for i: int in range(1, picos.size()):
		intervalos.append(float(picos[i] - picos[i - 1]) * DT)
	var media: float = 0.0
	for v: float in intervalos:
		media += v
	media /= maxf(float(intervalos.size()), 1.0)
	var variancia: float = 0.0
	for v: float in intervalos:
		variancia += (v - media) * (v - media)
	var desvio: float = sqrt(variancia / maxf(float(intervalos.size()), 1.0))
	_ok("conversa sem metronomo", intervalos.size() >= 3 and desvio > 0.16,
		"picos=%d intervalo_medio=%.2fs desvio=%.2fs" % [picos.size(),
			media, desvio])
	p.queue_free()

## Idle: em 90s simulados aparecem vários gestos distintos, sem o
## mesmo gesto repetido em sequência imediata o tempo todo.
func _idle_variedade() -> void:
	var p: Node3D = _novo()
	var vistos: Dictionary = {}
	var sequencia: Array[int] = []
	var ultimo: int = 0
	for i: int in 5400:
		p.call("_animar", DT)
		var g: int = int(p.get("_gesto"))
		if g > 0 and ultimo == 0:
			vistos[g] = true
			sequencia.append(g)
		ultimo = g
	var repetidos: int = 0
	for i: int in range(1, sequencia.size()):
		if sequencia[i] == sequencia[i - 1]:
			repetidos += 1
	_ok("idle gestos variados", vistos.size() >= 5,
		"tipos=%d total=%d sequencia=%s" % [vistos.size(),
			sequencia.size(), str(sequencia)])
	_ok("idle sem repetir em sequencia", repetidos == 0,
		"repeticoes_imediatas=%d" % repetidos)
	p.queue_free()

## Ações com leitura própria: celular duas mãos + cabeça baixa,
## abraço braços abertos, sentar apoio de mãos (mão atrás do tronco
## empurrando o assento durante a descida).
func _acoes() -> void:
	var p: Node3D = _novo()
	p.call("tocar_animacao", "mexer_celular")
	var cab: float = 0.0
	var cot_e: float = 0.0
	var cot_d: float = 0.0
	for i: int in 240:
		p.call("_animar", DT)
		cab = maxf(cab, _osso(p, "cabeca").x)
		cot_e = minf(cot_e, _osso(p, "cotovelo_e").x)
		cot_d = minf(cot_d, _osso(p, "cotovelo_d").x)
	_ok("celular duas maos e olhar baixo",
		cab > 0.25 and cot_e < -0.9 and cot_d < -0.9,
		"cabeca=%.2f cot_e=%.2f cot_d=%.2f" % [cab, cot_e, cot_d])
	p.call("parar_animacao")
	for i: int in 90:
		p.call("_animar", DT)
	p.call("tocar_animacao", "abracar")
	var abertura_max: float = 0.0
	for i: int in 200:
		p.call("_animar", DT)
		abertura_max = maxf(abertura_max,
			absf(_osso(p, "ombro_e").z) + absf(_osso(p, "ombro_d").z))
	_ok("abracar abre os bracos", abertura_max > 0.75,
		"abertura_z_soma=%.2f rad" % abertura_max)
	p.call("parar_animacao")
	for i: int in 90:
		p.call("_animar", DT)
	p.call("tocar_animacao", "sentar_sofa")
	var apoio_max: float = -9.0
	for i: int in 102:  # 1,7s
		p.call("_animar", DT)
		apoio_max = maxf(apoio_max, _osso(p, "ombro_e").x)
	_ok("sentar sofa apoia as maos", apoio_max > 0.42,
		"ombro_e.x_max=%.2f rad (mao atras empurrando)" % apoio_max)
	p.queue_free()


## API existente intacta + escalada sem salto entre quadros.
func _api() -> void:
	var p: Node3D = _novo()
	var anims: Array = p.call("animacoes_disponiveis")
	_ok("api animacoes disponiveis", anims.size() >= 39,
		"total=%d" % anims.size())
	_ok("api nome invalido retorna false",
		p.call("tocar_animacao", "nao_existe") == false, "")
	for tipo: String in ["pequeno", "medio", "grande"]:
		var salto: float = 0.0
		var ant: Quaternion = _quat(p, "ombro_d")
		for i: int in 121:
			p.call("definir_escalada", tipo, float(i) / 120.0)
			p.call("_animar", DT)
			var atual: Quaternion = _quat(p, "ombro_d")
			if i > 2 and i < 118:
				salto = maxf(salto, _vel_angular(ant, atual))
			ant = atual
		_ok("escalada " + tipo + " continua", salto < 9.0,
			"vel_max_ombro=%.2f rad/s" % salto)
	p.queue_free()
