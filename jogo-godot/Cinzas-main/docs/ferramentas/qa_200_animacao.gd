extends Node3D
## QA Frente 200 (animacao + rostos/corpos + interacoes da casa):
## asserts numericos de movimento/transicao/facial + capturas.
## Uso: godot --headless --path . res://docs/ferramentas/qa_200_animacao.tscn
## Capturas: xvfb-run godot --path . res://docs/ferramentas/qa_200_animacao.tscn -- --captura
const PersonagemScript := preload("res://scripts/personagem.gd")
const CorpoMint := preload("res://scripts/corpo_mint.gd")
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

func _rodar(p: Node3D, segundos: float) -> void:
	for i: int in int(segundos / DT):
		p.call("_animar", DT)

## Roda uma animacao do diretor e devolve [min,max] de um eixo de osso.
func _faixa_anim(p: Node3D, anim: String, osso: String, eixo: int,
		segundos: float) -> Array:
	p.call("tocar_animacao", anim)
	var mn: float = 99.0
	var mx: float = -99.0
	for i: int in int(segundos / DT):
		p.call("_animar", DT)
		var v: float = _osso(p, osso)[eixo]
		mn = minf(mn, v)
		mx = maxf(mx, v)
	p.call("parar_animacao")
	_rodar(p, 0.8)
	return [mn, mx]

func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--captura":
			_captura = true
	_interacoes()
	_natural()
	_facial()
	_corpos()
	if _captura:
		await _capturas()
	print("QA_200_ANIMACAO pass=%d fail=%d" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)

func _interacoes() -> void:
	var p: Node3D = _novo()
	var disp: Array = p.call("animacoes_disponiveis")
	for nome: String in ["examinar_quadro", "pegar_violao",
			"tocar_violao", "papagaio_mao", "reagir_chamado",
			"levantar_sofa_abertura", "inspecionar_objeto", "janela_apoiar",
			"pegar_xicara", "subir_escada_xicara", "beber_cafe_paisagem"]:
		_ok(nome in disp, "anim existe " + nome)
	_rodar(p, 0.5)
	# 1 Quadro: cabeca inclina pros dois lados (roll) e mao sobe.
	var f: Array = _faixa_anim(p, "examinar_quadro", "cabeca", 2, 4.2)
	_ok(float(f[1]) - float(f[0]) > 0.18, "1 quadro cabeca inclina",
		"roll %.3f..%.3f" % f)
	f = _faixa_anim(p, "examinar_quadro", "ombro_d", 0, 4.2)
	_ok(float(f[0]) < -0.75, "1 quadro mao endireita moldura",
		"ombro_d.x min=%.3f" % float(f[0]))
	# 2 Pegar violao: tronco inclina fundo e cotovelo esquerdo fecha.
	f = _faixa_anim(p, "pegar_violao", "tronco", 0, 2.6)
	_ok(float(f[1]) > 0.32, "2 pegar violao inclina", "max=%.3f" % float(f[1]))
	f = _faixa_anim(p, "pegar_violao", "cotovelo_e", 0, 2.6)
	_ok(float(f[0]) < -0.85, "2 violao acomoda no colo", "min=%.3f" % float(f[0]))
	# 3 Tocar violao: pulso varre, dedos dedilham em sequencia, pe bate.
	p.call("tocar_animacao", "tocar_violao")
	var pulso_mn: float = 99.0
	var pulso_mx: float = -99.0
	var dedo_var: float = 0.0
	var pe_mn: float = 99.0
	var pe_mx: float = -99.0
	for i: int in int(4.5 / DT):
		p.call("_animar", DT)
		pulso_mn = minf(pulso_mn, _osso(p, "pulso_d").x)
		pulso_mx = maxf(pulso_mx, _osso(p, "pulso_d").x)
		pe_mn = minf(pe_mn, _osso(p, "tornozelo_d").x)
		pe_mx = maxf(pe_mx, _osso(p, "tornozelo_d").x)
		dedo_var = maxf(dedo_var, absf(_osso(p, "indicador_d").z
			- _osso(p, "anelar_d").z))
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(pulso_mx - pulso_mn > 0.25, "3 violao pulso varre cordas",
		"%.3f..%.3f" % [pulso_mn, pulso_mx])
	_ok(dedo_var > 0.25, "3 violao dedilhado sequencial",
		"diff dedos=%.3f" % dedo_var)
	_ok(pe_mx - pe_mn > 0.18, "3 violao pe marca tempo",
		"%.3f..%.3f" % [pe_mn, pe_mx])
	# 4 Papagaio: estende, recua no susto, estende de novo.
	p.call("tocar_animacao", "papagaio_mao")
	var omb_serie: Array[float] = []
	for i: int in int(3.6 / DT):
		p.call("_animar", DT)
		omb_serie.append(_osso(p, "ombro_d").x)
	p.call("parar_animacao")
	_rodar(p, 0.8)
	var estende1: float = omb_serie[int(omb_serie.size() * 0.42)]
	var recuo: float = omb_serie[int(omb_serie.size() * 0.54)]
	var estende2: float = omb_serie[int(omb_serie.size() * 0.95)]
	_ok(estende1 < -0.65 and recuo > estende1 + 0.30
		and estende2 < -0.65, "4 papagaio estende/recua/reestende",
		"%.2f %.2f %.2f" % [estende1, recuo, estende2])
	# 2b Inspecao: alcanca, gira pulso (y varre), devolve e recua.
	p.call("tocar_animacao", "inspecionar_objeto")
	var pulso_y_mn: float = 99.0
	var pulso_y_mx: float = -99.0
	var omb_insp_mn: float = 99.0
	var omb_insp_fim: float = 0.0
	for i: int in int(4.6 / DT):
		p.call("_animar", DT)
		pulso_y_mn = minf(pulso_y_mn, _osso(p, "pulso_d").y)
		pulso_y_mx = maxf(pulso_y_mx, _osso(p, "pulso_d").y)
		omb_insp_mn = minf(omb_insp_mn, _osso(p, "ombro_d").x)
		omb_insp_fim = _osso(p, "ombro_d").x
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(pulso_y_mx - pulso_y_mn > 0.7 and omb_insp_mn < -0.75
		and omb_insp_fim > -0.35,
		"2 inspecao alcanca/gira/devolve",
		"pulso_y %.2f..%.2f ombro min=%.2f fim=%.2f"
		% [pulso_y_mn, pulso_y_mx, omb_insp_mn, omb_insp_fim])
	# 7b Janela + cafe: apoia/olha fora, pega xicara, sobe escada
	# nivelada, bebe olhando longe.
	f = _faixa_anim(p, "janela_apoiar", "cabeca", 1, 5.2)
	_ok(float(f[1]) - float(f[0]) > 0.35, "7 janela olha fora",
		"yaw %.3f..%.3f" % f)
	f = _faixa_anim(p, "pegar_xicara", "cotovelo_d", 0, 2.2)
	_ok(float(f[0]) < -0.95, "8 pegar xicara traz ao peito",
		"cotovelo min=%.3f" % float(f[0]))
	p.call("tocar_animacao", "subir_escada_xicara")
	var joelho_mx: float = -99.0
	var pulso_faixa: float = 0.0
	var pulso_mn2: float = 99.0
	var pulso_mx2: float = -99.0
	for i: int in int(3.8 / DT):
		p.call("_animar", DT)
		joelho_mx = maxf(joelho_mx, _osso(p, "joelho_e").x)
		pulso_mn2 = minf(pulso_mn2, _osso(p, "pulso_d").x)
		pulso_mx2 = maxf(pulso_mx2, _osso(p, "pulso_d").x)
	pulso_faixa = pulso_mx2 - pulso_mn2
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(joelho_mx > 0.95 and pulso_faixa < 0.35,
		"8 escada xicara nivelada",
		"joelho=%.3f pulso faixa=%.3f" % [joelho_mx, pulso_faixa])
	f = _faixa_anim(p, "beber_cafe_paisagem", "cotovelo_d", 0, 5.6)
	_ok(float(f[0]) < -1.45, "8 beber cafe gole",
		"cotovelo min=%.3f" % float(f[0]))
	f = _faixa_anim(p, "beber_cafe_paisagem", "cabeca", 1, 5.6)
	_ok(float(f[1]) - float(f[0]) > 0.30, "8 cafe olha paisagem",
		"yaw %.3f..%.3f" % f)
	# 5 Reagir chamado: cabeca vira pra voz (yaw grande).
	p.set("sentado", true)
	_rodar(p, 1.0)
	f = _faixa_anim(p, "reagir_chamado", "cabeca", 1, 1.5)
	_ok(float(f[1]) > 0.35, "5 reagir chamado vira cabeca",
		"yaw max=%.3f" % float(f[1]))
	# 6 Levantar sofa abertura: espreguica (ombro sobe) e raiz sobe.
	f = _faixa_anim(p, "levantar_sofa_abertura", "ombro_e", 0, 1.2)
	_ok(float(f[0]) < -1.35, "6 abertura espreguica", "min=%.3f" % float(f[0]))
	p.set("sentado", true)
	_rodar(p, 0.8)
	p.call("tocar_animacao", "levantar_sofa_abertura")
	var raiz_ini: float = _raiz(p).y
	_rodar(p, 3.4)
	_ok(_raiz(p).y > raiz_ini + 0.35 and not bool(p.get("sentado")),
		"6 abertura levanta do sofa",
		"raiz %.3f->%.3f sentado=%s" % [raiz_ini, _raiz(p).y, p.get("sentado")])
	p.call("parar_animacao")
	_rodar(p, 0.8)
	# 7 Explorando: cabeca varre yaw andando devagar.
	p.set("explorando", true)
	p.set("velocidade_local", Vector2(0, 0.7))
	p.set("velocidade_visual", 0.7)
	var yaw_mn: float = 99.0
	var yaw_mx: float = -99.0
	for i: int in int(14.0 / DT):
		p.call("_animar", DT)
		yaw_mn = minf(yaw_mn, _osso(p, "cabeca").y)
		yaw_mx = maxf(yaw_mx, _osso(p, "cabeca").y)
	p.set("explorando", false)
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	_rodar(p, 1.0)
	_ok(yaw_mx - yaw_mn > 0.35, "7 explorando olhar varre",
		"yaw %.3f..%.3f" % [yaw_mn, yaw_mx])
	# 8 Gestos de reacao do diretor.
	for gesto: String in ["reagir_susto", "reagir_ternura", "reagir_riso"]:
		var base_cot: float = _osso(p, "cotovelo_d").x
		p.set("gesto_pedido", gesto)
		var mn: float = 99.0
		for i: int in int(1.6 / DT):
			p.call("_animar", DT)
			mn = minf(mn, _osso(p, "cotovelo_d").x)
		_ok(mn < base_cot - 0.35, "8 gesto " + gesto,
			"cotovelo %.3f->%.3f" % [base_cot, mn])
		_rodar(p, 1.2)
	p.queue_free()

func _natural() -> void:
	var p: Node3D = _novo()
	_rodar(p, 0.6)
	# 9 Antecipacao arranque: raiz abaixa/recua antes da marcha.
	var raiz0: Vector3 = _raiz(p)
	p.set("velocidade_local", Vector2(0, 1.45))
	p.set("velocidade_visual", 1.45)
	var dip: float = 0.0
	for i: int in int(0.45 / DT):
		p.call("_animar", DT)
		dip = minf(dip, _raiz(p).y - raiz0.y)
	_ok(dip < -0.006, "9 arranque antecipacao abaixa", "dip=%.4f" % dip)
	# Marcha fina durante andar (15/16/18/20/21).
	_rodar(p, 2.0)
	var quad_y: float = 0.0
	var torn_z: float = 0.0
	var cot_y: float = 0.0
	var cab_pitch_mn: float = 99.0
	var cab_pitch_mx: float = -99.0
	for i: int in int(3.0 / DT):
		p.call("_animar", DT)
		quad_y = maxf(quad_y, absf(_osso(p, "quadril_e").y))
		torn_z = maxf(torn_z, absf(_osso(p, "tornozelo_e").z))
		cot_y = maxf(cot_y, absf(_osso(p, "cotovelo_e").y))
		cab_pitch_mn = minf(cab_pitch_mn, _osso(p, "cabeca").x)
		cab_pitch_mx = maxf(cab_pitch_mx, _osso(p, "cabeca").x)
	_ok(quad_y > 0.07, "15 rotacao interna quadril", "max=%.3f" % quad_y)
	_ok(torn_z > 0.03, "16 pronacao pe", "max=%.3f" % torn_z)
	_ok(cot_y > 0.05, "18 pronacao antebraco", "max=%.3f" % cot_y)
	_ok(cab_pitch_mx - cab_pitch_mn > 0.04, "20 cabeca contra-bob",
		"pitch %.3f..%.3f" % [cab_pitch_mn, cab_pitch_mx])
	# 10 Parada follow-through: tronco passa e volta (troca de sinal).
	p.set("velocidade_local", Vector2(0, 3.15))
	p.set("velocidade_visual", 3.15)
	_rodar(p, 2.5)
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	var tronco_mx: float = -99.0
	var tronco_mn: float = 99.0
	for i: int in int(1.6 / DT):
		p.call("_animar", DT)
		tronco_mx = maxf(tronco_mx, _osso(p, "tronco").x)
		tronco_mn = minf(tronco_mn, _osso(p, "tronco").x)
	_ok(tronco_mx - tronco_mn > 0.10, "10 parada follow-through",
		"tronco %.3f..%.3f" % [tronco_mn, tronco_mx])
	_rodar(p, 1.0)
	# 11 Pouso em camadas: joelho pico antes do tronco.
	p.call("avisar_pouso", 1.4)
	var t_joelho: float = 0.0
	var t_tronco: float = 0.0
	var joelho_mx: float = -99.0
	var tronco_mx2: float = -99.0
	for i: int in int(0.9 / DT):
		p.call("_animar", DT)
		var t: float = float(i) * DT
		if _osso(p, "joelho_e").x > joelho_mx:
			joelho_mx = _osso(p, "joelho_e").x
			t_joelho = t
		if _osso(p, "tronco").x > tronco_mx2:
			tronco_mx2 = _osso(p, "tronco").x
			t_tronco = t
	_ok(joelho_mx > 0.30 and t_joelho < t_tronco,
		"11 pouso camadas joelho antes tronco",
		"joelho %.3f@%.2fs tronco %.3f@%.2fs" % [joelho_mx, t_joelho,
			tronco_mx2, t_tronco])
	# 12 Queda no ar: bracos abrem, perna busca chao.
	p.set("queda_visual", -6.0)
	_rodar(p, 0.4)
	_ok(absf(_osso(p, "ombro_e").z) > 0.55
		and _osso(p, "quadril_e").x < -0.20,
		"12 queda pose no ar", "ombro_e.z=%.3f quadril_e.x=%.3f"
		% [_osso(p, "ombro_e").z, _osso(p, "quadril_e").x])
	p.set("queda_visual", 0.0)
	_rodar(p, 0.6)
	# 13 Degrau contrapeso: bracos abrem e cabeca olha degrau.
	var omb0: float = absf(_osso(p, "ombro_d").z)
	p.call("avisar_degrau", 0.22)
	var omb_mx: float = 0.0
	var cab_mx: float = -99.0
	for i: int in int(0.65 / DT):
		p.call("_animar", DT)
		omb_mx = maxf(omb_mx, absf(_osso(p, "ombro_d").z))
		cab_mx = maxf(cab_mx, _osso(p, "cabeca").x)
	_ok(omb_mx > omb0 + 0.10 and cab_mx > 0.08,
		"13 degrau contrapeso/olhar", "ombro %.3f->%.3f cabeca=%.3f"
		% [omb0, omb_mx, cab_mx])
	# 14 Virada: cabeca lidera (yaw cabeca > tronco no inicio).
	p.set("velocidade_local", Vector2(0, 1.45))
	p.set("velocidade_visual", 1.45)
	_rodar(p, 1.5)
	p.set("taxa_curva", 2.2)
	_rodar(p, 0.18)
	var cab_yaw: float = _osso(p, "cabeca").y
	var tro_yaw: float = _osso(p, "tronco").y
	_ok(cab_yaw > tro_yaw + 0.03, "14 virada cabeca lidera",
		"cabeca=%.3f tronco=%.3f" % [cab_yaw, tro_yaw])
	p.set("taxa_curva", 0.0)
	# 21 Olhar chao correndo: pitch maior que andando.
	p.set("velocidade_local", Vector2(0, 3.15))
	p.set("velocidade_visual", 3.15)
	_rodar(p, 2.0)
	var pitch_corrida: float = _osso(p, "cabeca").x
	p.set("velocidade_local", Vector2.ZERO)
	p.set("velocidade_visual", 0.0)
	_rodar(p, 1.5)
	_ok(pitch_corrida > _osso(p, "cabeca").x + 0.02,
		"21 olhar chao correndo", "pitch corrida=%.3f parado=%.3f"
		% [pitch_corrida, _osso(p, "cabeca").x])
	# 22 Escuta: aceno episodico ouvindo (olhar ativo, sem falar).
	p.call("olhar_para", p.global_position + Vector3(0, 1.5, 2.0))
	var nod_mx: float = -99.0
	var nod_mn: float = 99.0
	for i: int in int(12.0 / DT):
		p.call("_animar", DT)
		nod_mx = maxf(nod_mx, _osso(p, "cabeca").x)
		nod_mn = minf(nod_mn, _osso(p, "cabeca").x)
	p.call("limpar_olhar")
	_ok(nod_mx - nod_mn > 0.05, "22 escuta backchannel",
		"pitch %.3f..%.3f" % [nod_mn, nod_mx])
	# 23+24 Fala: gesto prepara + respiracao de frase (ombro sobe).
	var omb_pre: float = _osso(p, "ombro_d").x
	p.set("falando", true)
	p.set("gesticulando", true)
	var omb_mn: float = 99.0
	for i: int in int(0.5 / DT):
		p.call("_animar", DT)
		omb_mn = minf(omb_mn, _osso(p, "ombro_d").x)
	_ok(omb_mn < omb_pre - 0.10, "23 gesto prepara fala",
		"ombro_d %.3f->%.3f" % [omb_pre, omb_mn])
	var viu_pausa: bool = false
	var omb_z_pausa: float = 0.0
	for i: int in int(14.0 / DT):
		p.call("_animar", DT)
		if bool(p.get("_fala_em_pausa")):
			viu_pausa = true
			omb_z_pausa = maxf(omb_z_pausa, absf(_osso(p, "ombro_d").z))
	p.set("falando", false)
	p.set("gesticulando", false)
	_rodar(p, 1.0)
	_ok(viu_pausa and omb_z_pausa > 0.03, "24 respiracao de frase",
		"pausa=%s ombro_z=%.3f" % [viu_pausa, omb_z_pausa])
	# 25 Micro-passo idle / 26 sentado cruza / 27 tamborila.
	p.set("_micro_passo_t", 0.01)
	var quad_mn: float = 99.0
	for i: int in int(1.2 / DT):
		p.call("_animar", DT)
		quad_mn = minf(quad_mn, _osso(p, "quadril_e").x)
	_ok(quad_mn < -0.15, "25 micro-passo idle", "quadril_e min=%.3f" % quad_mn)
	p.set("sentado", true)
	_rodar(p, 1.2)
	p.set("_cruza_t", 0.01)
	p.set("_cruza_k", 0.0)
	_rodar(p, 0.3)
	# cruza_k alterna p/ 1 mas sem suavizacao: mede tornozelo z.
	_ok(absf(_osso(p, "tornozelo_e").z) > 0.08,
		"26 sentado cruza tornozelos", "tornozelo_e.z=%.3f"
		% _osso(p, "tornozelo_e").z)
	var tamb: float = 0.0
	for i: int in int(20.0 / DT):
		p.call("_animar", DT)
		tamb = maxf(tamb, absf(_osso(p, "indicador_d").z
			- _osso(p, "mindinho_d").z))
	_ok(tamb > 0.12, "27 tamborila coxa", "diff dedos=%.3f" % tamb)
	p.set("sentado", false)
	_rodar(p, 1.0)
	# 28 Comer cabeca encontra garfo / 29 beber mao livre / 30 celular.
	var f: Array = _faixa_anim(p, "comer", "cabeca", 0, 4.0)
	_ok(float(f[1]) - float(f[0]) > 0.08, "28 comer cabeca encontra garfo",
		"pitch %.3f..%.3f" % f)
	f = _faixa_anim(p, "beber", "ombro_e", 0, 3.0)
	_ok(float(f[0]) < -0.18, "29 beber mao livre apoia",
		"ombro_e min=%.3f" % float(f[0]))
	p.call("tocar_animacao", "mexer_celular")
	p.set("_cel_t", 0.01)
	p.set("_cel_duas", 0.0)
	_rodar(p, 1.5)
	var omb_e_cel: float = _osso(p, "ombro_e").x
	p.call("parar_animacao")
	_rodar(p, 0.8)
	_ok(omb_e_cel < -0.55, "30 celular duas maos alterna",
		"ombro_e=%.3f" % omb_e_cel)
	# Abraco sway.
	f = _faixa_anim(p, "abracar", "tronco", 2, 5.0)
	_ok(float(f[1]) - float(f[0]) > 0.03, "abraco sway conjunto",
		"roll %.3f..%.3f" % f)
	p.queue_free()

func _facial() -> void:
	var p: Node3D = _novo()
	_rodar(p, 0.6)
	var pecas: Dictionary = p.get("_pecas_200")
	for nome: String in ["BochechaE", "BochechaD", "SulcoNariz",
			"PomoAdao", "PalpebraInferiorE", "PupilaE"]:
		_ok(pecas.has(nome), "peca facial " + nome)
	var bochecha: Node3D = (pecas["BochechaE"] as Array)[0]
	var palpebra_inf: Node3D = (pecas["PalpebraInferiorE"] as Array)[0]
	var sulco: Node3D = (pecas["SulcoNariz"] as Array)[0]
	var pupila: Node3D = (pecas["PupilaE"] as Array)[0]
	var pomo: Node3D = (pecas["PomoAdao"] as Array)[0]
	var b0: float = bochecha.position.y
	var pi0: float = palpebra_inf.position.y
	p.call("definir_expressao", "alegria", 1.0)
	_rodar(p, 1.2)
	_ok(bochecha.position.y > b0 + 0.0015
		and palpebra_inf.position.y > pi0 + 0.001,
		"31/32 Duchenne bochecha+palpebra inferior",
		"bochecha dy=%.4f palpebra dy=%.4f"
		% [bochecha.position.y - b0, palpebra_inf.position.y - pi0])
	p.call("definir_expressao", "raiva", 1.0)
	var esc0: float = sulco.scale.y
	_rodar(p, 1.2)
	_ok(sulco.scale.y > esc0 * 1.25, "33 nariz franze",
		"sulco escala %.4f->%.4f" % [esc0, sulco.scale.y])
	p.call("definir_expressao", "medo", 1.0)
	var pup0: float = pupila.scale.x
	_rodar(p, 1.2)
	_ok(pupila.scale.x > pup0 * 1.15, "38 pupila dilata medo",
		"%.4f->%.4f" % [pup0, pupila.scale.x])
	# 35 Sobrancelha obliqua tristeza: rotacao muda vs neutro.
	p.call("definir_expressao", "neutro", 1.0)
	_rodar(p, 1.2)
	var sob: Node3D = (p.get("_raiz") as Node3D).find_child(
		"SobrancelhaE", true, false)
	var rot0: float = sob.rotation.z
	p.call("definir_expressao", "tristeza", 1.0)
	_rodar(p, 1.5)
	_ok(absf(sob.rotation.z - rot0) > 0.10,
		"35 sobrancelha obliqua tristeza",
		"rot %.3f->%.3f" % [rot0, sob.rotation.z])
	# 34 Queixo treme: boca dy oscila na tristeza.
	var boca: Node3D = p.get("_boca")
	var dy_mn: float = 99.0
	var dy_mx: float = -99.0
	for i: int in int(2.0 / DT):
		p.call("_animar", DT)
		dy_mn = minf(dy_mn, boca.position.y)
		dy_mx = maxf(dy_mx, boca.position.y)
	_ok(dy_mx - dy_mn > 0.0003, "34 queixo treme",
		"boca dy faixa=%.5f" % (dy_mx - dy_mn))
	p.call("definir_expressao", "neutro", 1.0)
	_rodar(p, 1.0)
	# 37 Convergencia: alvo perto gira olhos pra dentro.
	var olhos: Array = p.get("_olhos")
	p.call("olhar_para", p.global_position + Vector3(0, 1.6, 0.45))
	_rodar(p, 0.8)
	var rot_e: float = (olhos[0] as Node3D).rotation.y
	var rot_d: float = (olhos[1] as Node3D).rotation.y
	p.call("limpar_olhar")
	_ok(rot_e - rot_d > 0.10, "37 convergencia olhar perto",
		"olhoE.y=%.3f olhoD.y=%.3f" % [rot_e, rot_d])
	# 36 Bell: piscar rola globo pra cima.
	p.set("_piscar_t", -1.0)
	p.set("_piscar_k", 0.05)
	var bell_mn: float = 99.0
	for i: int in int(0.6 / DT):
		p.call("_animar", DT)
		bell_mn = minf(bell_mn, (olhos[0] as Node3D).rotation.x)
	_ok(bell_mn < -0.15, "36 Bell piscar", "olho rot.x min=%.3f" % bell_mn)
	# 48 Pomo sobe ao engolir (beber, fim do gole).
	var pomo0: float = pomo.position.y
	p.call("tocar_animacao", "beber")
	var pomo_mx: float = pomo0
	for i: int in int(4.0 / DT):
		p.call("_animar", DT)
		pomo_mx = maxf(pomo_mx, pomo.position.y)
	p.call("parar_animacao")
	_ok(pomo_mx > pomo0 + 0.002, "48 pomo sobe engolir",
		"dy=%.4f" % (pomo_mx - pomo0))
	p.queue_free()

func _corpos() -> void:
	var elenco: Array = [
		["marley", {"identidade": "marley", "altura": 1.9, "lod": "perto"}],
		["amaric", {"identidade": "amaric", "altura": 1.88, "largura": 1.28,
			"volume": 1.3, "idade": 0.55, "lod": "perto"}],
		["marquise", {"identidade": "marquise", "altura": 1.58,
			"feminino": true, "largura": 1.14, "volume": 1.16,
			"idade": 0.5, "lod": "perto"}],
		["josias", {"identidade": "josias", "altura": 1.7, "largura": 0.82,
			"volume": 0.84, "idade": 0.92, "lod": "perto"}],
		["kaick", {"identidade": "kaick", "altura": 1.75, "lod": "perto"}],
		["vizinha", {"identidade": "vizinha", "altura": 1.62,
			"feminino": true, "idade": 0.62, "lod": "perto"}],
	]
	for item: Array in elenco:
		var r: Dictionary = CorpoMint.montar(item[1])
		var raiz: Node3D = r["raiz"]
		add_child(raiz)
		var pecas_ok: bool = true
		for nome: String in ["BochechaE", "SulcoNariz", "AnelIrisE",
				"SombraOrbitaE", "CupidoE", "FiltroLabio", "FioSolto0"]:
			if raiz.find_child(nome, true, false) == null:
				pecas_ok = false
		_ok(pecas_ok, "39-46 pecas rosto " + str(item[0]))
		# Unha polegar maior que mindinho.
		var unha_p: Node3D = raiz.find_child("UnhaPolegarD", true, false)
		var unha_m: Node3D = raiz.find_child("UnhaMindinhoD", true, false)
		_ok(unha_p != null and unha_m != null
			and unha_p.scale.x > unha_m.scale.x * 1.3,
			"49 unha proporcional " + str(item[0]),
			"polegar=%.3f mindinho=%.3f" % [unha_p.scale.x, unha_m.scale.x])
		raiz.queue_free()
	# Shader: marcadores das melhorias presentes no material.
	var r2: Dictionary = CorpoMint.montar(
		{"identidade": "amaric", "altura": 1.88, "lod": "perto"})
	var raiz2: Node3D = r2["raiz"]
	add_child(raiz2)
	var corpo: MeshInstance3D = raiz2.find_child("Corpo", true, false)
	var mat: ShaderMaterial = corpo.material_override
	var codigo: String = mat.shader.code
	for marcador: String in ["poro", "sarda", "olheira", "zona_t",
			"fio_dir", "gris_queixo", "rib_gola", "bainha_manga",
			"sola", "costura_ombro"]:
		_ok(marcador in codigo, "shader 200 " + marcador)
	raiz2.queue_free()

func _capturas() -> void:
	var dir: String = OS.get_environment("HOME") \
		+ "/workspace/cinzas-capturas-200-animacao"
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, -28, 0)
	sol.light_energy = 1.2
	sol.shadow_enabled = true
	add_child(sol)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.70, 0.66)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.81, 0.75)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.environment = env
	add_child(amb)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(16, 10)
	chao.mesh = plano
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(0.55, 0.50, 0.44)
	chao.material_override = mat_chao
	add_child(chao)
	# Elenco close (rostos 200).
	var elenco: Array = ["marley", "amaric", "marquise", "josias",
		"kaick", "vizinha"]
	var x: float = 0.0
	for id: String in elenco:
		var pp: Node3D = _novo(id, {"altura": 1.75})
		pp.position = Vector3(x, 0, 0)
		pp.set_process(true)
		x += 0.85
	await _frames(12)
	cam.position = Vector3(2.1, 1.62, 3.6)
	cam.look_at(Vector3(2.1, 1.52, 0))
	await _salvar(dir + "/elenco-rostos-200.png")
	cam.position = Vector3(0, 1.78, 0.85)
	cam.look_at(Vector3(0, 1.66, 0))
	await _salvar(dir + "/marley-close-200.png")
	# Interacoes do Marley (quadro/violao/papagaio).
	var marley: Node3D = get_child(get_child_count() - 6)
	for par: Array in [["examinar_quadro", 2.4], ["tocar_violao", 1.2],
			["papagaio_mao", 3.2]]:
		marley.call("tocar_animacao", par[0])
		await _frames(int(float(par[1]) * 30.0))
		cam.position = Vector3(0.55, 1.45, 2.3)
		cam.look_at(Vector3(0, 1.05, 0))
		await _salvar(dir + "/marley-" + str(par[0]) + ".png")
		marley.call("parar_animacao")
		await _frames(25)
	print("CAPTURAS_200 em ", dir)

func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame

func _salvar(caminho: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(caminho)
	print("CAPTURA ", caminho, " ", img.get_size())
