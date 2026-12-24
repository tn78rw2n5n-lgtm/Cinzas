extends SceneTree
## SIMULAÇÃO DETERMINÍSTICA DO ENCONTRO — Cena 7 (Frente BF).
## Balanceamento medido, não sensação: roda a lógica REAL do jogo
## (contaminado_ia + grupo_alerta + estado_jogador + dificuldade +
## furtividade) headless, sem cena/física, com um bot de jogador
## competente e documentado, nas 3 dificuldades × estratégias.
##
## Uso:
##   godot --headless --path . --script res://scripts/ia/simulacao_encontro.gd
##   ... -- --runs=20 --dt=0.0333
##
## Premissas (todas explícitas; mudar aqui muda a conclusão):
## - Geometria/indivíduos = gameplay.CONTAMINADOS_AREA (posições,
##   seeds-base, agressividades, sentado, waypoints, frentes).
##   Plano aberto, linha de visão sempre livre, cobertura 0: é o
##   pior caso pra furtividade (o mapa real tem mercado/carros).
## - Marley entra a oeste (27.5, 1.0) — gatilho da Cena 7 é x>27 —
##   com máscara equipada (pickup antes da área) e faca. Na
##   estratégia pistola, assume-se que já pegou a pistola do balcão
##   (a ida até lá não é medida aqui) com a munição da dificuldade:
##   quantidade_recurso(8) = 12/8/5 no total (pente+reserva).
## - Luz ambiente 0.45 (área "mercado" do gameplay). Lanterna
##   ligada = alvo_iluminado 1.0; desligada = 0.0.
## - Velocidades do player.gd: andar 1.45, correr 3.15 (só após
##   1.25s segurando a direção — kite/esquiva NÃO correm
##   instantâneo; parar <0.6s pra golpear não zera a contagem,
##   como manter o analógico empurrado), agachado
##   1.45*0.55=0.80. Ferido (após 1º
##   golpe): 0.72x e NÃO corre (player.gd) — vale na simulação.
## - Área delimitada x[24,50] z[-12,12] (rua/prédios/canal): kite
##   em plano infinito não existe; encurralar é possível.
## - Reação humana: esquiva começa 0.25s após o telegraph e só
##   lê 75% dos golpes; faca erra 15% contra alvo em combate
##   (arco/movimento no celular); kite tem erro angular de até
##   ±20° renovado a cada 0.5s; velocidade efetiva 93% da máxima
##   (analógico/curvas). Jogador competente, não perfeito.
## - Bot faca: aproxima AGACHADO (furtivo) até 2.5m do alvo ou
##   ser confirmado; detectado, foca o ameaça de menor HP,
##   golpeia a 1.6m a cada 0.63s (cadência 0.48 + reação),
##   troca de alvo se ele recua/foge, ESQUIVA do telegraph
##   correndo pra longe do atacante por 0.5s e faz hit-and-run:
##   após cada golpe, corre pra longe do grupo até abrir 4m do
##   mais perto (máx. 2.0s) antes de voltar. Ferido não corre.
## - Bot pistola: kite — corre pra longe do grupo quando a ameaça
##   mais perto está a <7m (tangencial, pra não encurralar),
##   foca o ameaça ativa de menor HP (forçar recuo fecha o
##   confronto), atira a cada 0.85s mesmo reposicionando
##   (correndo: -0.20 no acerto).
##   Acerto probabilístico determinístico por seed da run:
##   p = clamp(0.92 - 0.012*dist - 0.08 se alvo perseguindo
##             - 0.25*tremor_total, 0.45, 0.95).
##   Sem munição, troca pra faca (registra que esgotou).
## - Bot fuga agachado: rota norte agachado (0.80 m/s) até x>48.5
##   (limite leste que fecha o confronto no gameplay); congela
##   agachado se suspeita/investigar chega a <6m (máx. 6s seguidos);
##   se confirmado (perseguir/atacar), levanta e corre pra leste
##   desviando dos contaminados (repulsão), não pelo meio deles.
## - Ruído de passo a cada 0.5s em movimento (tipo pela postura/
##   velocidade, concreto); tiro/faca pelo ruído real do inventário.
## - Fecha = regra do gameplay: escapou (x>48.5) OU todos
##   neutralizados OU (primeiro perseguiu E restantes==0, onde
##   restantes = perseguir/atacar/buscar/investigar/suspeita).
## - Contaminação: começa em 0 na entrada; ambiental 0.6/s da área
##   comercial (máscara corta 75%) + contato por golpe sofrido,
##   tudo via radiacao.gd com o multiplicador da dificuldade.
## - Sangramento ligado (gameplay chama receber_ataque(dano, true)):
##   dano reportado = golpes + sangramento drenado/projetado até
##   coagular (bot não usa bandagem no meio do confronto).
## - Variação entre runs: seed de cada indivíduo deslocada por run
##   (percepção/coragem/limiar de dor variam; agressividade e
##   posições são as do jogo) + RNG de mira do bot. Determinístico:
##   mesma entrada, mesma saída, sempre.

const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")
const Furtividade := preload("res://scripts/sistemas/furtividade.gd")

# Espelho de gameplay.CONTAMINADOS_AREA (só o que a IA usa).
const AREA: Array = [
	{"pos": Vector3(36.5, 0.0, 0.5), "rot": -0.8, "seed": 7101,
		"agressividade": 0.62, "sentado": true},
	{"pos": Vector3(36.0, 0.0, 3.2), "rot": -1.57, "seed": 7232,
		"agressividade": 0.72, "sentado": false,
		"waypoints": [Vector3(33.0, 0.0, 3.2), Vector3(39.0, 0.0, 3.2)]},
	{"pos": Vector3(41.0, 0.0, -1.5), "rot": 0.4, "seed": 7363,
		"agressividade": 0.48, "sentado": false,
		"waypoints": [Vector3(41.0, 0.0, -1.5), Vector3(44.0, 0.0, 2.0)]},
	{"pos": Vector3(45.5, 0.0, -3.0), "rot": -2.2, "seed": 7494,
		"agressividade": 0.84, "sentado": false}]
const ESCONDERIJOS: Array = [
	Vector3(33.0, 0.0, -6.0), Vector3(42.0, 0.0, -6.0),
	Vector3(36.6, 0.0, -8.6), Vector3(30.0, 0.0, 8.8),
	Vector3(25.2, 0.0, -4.6), Vector3(45.0, 0.0, 4.0)]
const ROTA_FUGA: Array = [Vector3(30.0, 0.0, 7.5),
	Vector3(38.0, 0.0, 8.5), Vector3(46.0, 0.0, 7.0),
	Vector3(49.5, 0.0, 4.0)]

const VEL_ANDAR: float = 1.45
const VEL_CORRER: float = 3.15
const VEL_AGACHADO: float = 0.80  # 1.45 * 0.55 (player.gd)
const LUZ_MERCADO: float = 0.45
const TAXA_AMBIENTAL: float = 0.6

var _runs: int = 20
var _trace: bool = false
var _filtro_estrategia: String = ""
var _filtro_nivel: int = -1
var _filtro_lanterna: int = -1
var _dt: float = 1.0 / 30.0
var _timeout_s: float = 240.0

# Estado de uma run (membros p/ callbacks de sinal).
var _jog: EstadoJogador
var _ias: Array = []
var _golpes_sofridos: int = 0
var _dano_golpes: float = 0.0
var _esquiva_ate_s: float = -1.0
var _esquiva_inicio_s: float = -1.0
var _esquiva_de: Vector3 = Vector3.ZERO
var _kite_ate_s: float = -1.0
var _rng_run: RandomNumberGenerator
var _erro_kite_rad: float = 0.0
var _erro_kite_ate_s: float = 0.0
var _tempo_run: float = 0.0


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			_runs = maxi(1, int(arg.trim_prefix("--runs=")))
		elif arg.begins_with("--estrategia="):
			_filtro_estrategia = arg.trim_prefix("--estrategia=")
		elif arg.begins_with("--nivel="):
			_filtro_nivel = int(arg.trim_prefix("--nivel="))
		elif arg.begins_with("--lanterna="):
			_filtro_lanterna = int(arg.trim_prefix("--lanterna="))
		elif arg == "--trace":
			_trace = true
		elif arg.begins_with("--dt="):
			_dt = clampf(float(arg.trim_prefix("--dt=")), 0.004, 0.1)
	print("SIMULACAO ENCONTRO CENA 7 — runs/celula=%d dt=%.4f timeout=%.0fs"
		% [_runs, _dt, _timeout_s])
	if _trace:
		print(_run(1, "faca", false, 0))
		quit(0)
		return
	if _filtro_estrategia == "":
		_sonda_deteccao()
	for nivel: int in 3:
		if _filtro_nivel >= 0 and nivel != _filtro_nivel:
			continue
		for estrategia: String in ["faca", "pistola", "fugir_agachado"]:
			if _filtro_estrategia != "" \
					and estrategia != _filtro_estrategia:
				continue
			for lanterna: bool in [false, true]:
				if _filtro_lanterna >= 0 \
						and int(lanterna) != _filtro_lanterna:
					continue
				_celula(nivel, estrategia, lanterna)
	quit(0)


## Sonda de detecção: 1 contaminado (agressividade do sentado,
## seed dele) encarando o Marley parado em frente, a distâncias
## fixas. Tempo até alerta confirmar (perseguir). Isola percepção
## de geometria de patrulha.
func _sonda_deteccao() -> void:
	print("\n-- SONDA DETECCAO (tempo ate confirmar, Marley em frente) --")
	var modos: Array = [
		{"nome": "em pe andando", "agachado": false, "vel": 1.45},
		{"nome": "agachado andando", "agachado": true, "vel": 0.80},
		{"nome": "agachado parado", "agachado": true, "vel": 0.0}]
	for nivel: int in 3:
		for modo: Dictionary in modos:
			for lanterna: bool in [false, true]:
				var tempos: Array = []
				for dist: float in [5.0, 10.0, 15.0]:
					tempos.append(_sonda_um(nivel, modo, lanterna, dist))
				print("  %-7s %-17s lanterna=%-3s  5m=%s 10m=%s 15m=%s" % [
					Dificuldade.nome(nivel), modo["nome"],
					"on" if lanterna else "off",
					_fmt_t(tempos[0]), _fmt_t(tempos[1]),
					_fmt_t(tempos[2])])


func _sonda_um(nivel: int, modo: Dictionary, lanterna: bool,
		dist: float) -> float:
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 7101,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.62, "dificuldade": nivel})
	var pos_alvo := Vector3(0, 0, dist)
	var t: float = 0.0
	while t < 30.0:
		ia.atualizar(_dt, {"pos_alvo": pos_alvo, "alvo_presente": true,
			"alvo_agachado": bool(modo["agachado"]),
			"alvo_velocidade": float(modo["vel"]),
			"vel_alvo": Vector3(0, 0, -float(modo["vel"])),
			"frente_alvo": Vector3(0, 0, -1),
			"alvo_iluminado": 1.0 if lanterna else 0.0,
			"luz_ambiente": LUZ_MERCADO, "linha_visao_livre": true,
			"cobertura": 0.0, "obstaculos": []})
		t += _dt
		if ia.estado() == ContaminadoIA.Estado.PERSEGUIR \
				or ia.estado() == ContaminadoIA.Estado.ATACAR:
			return t
		# Não deixa ele andar pra cima e mudar a distância da sonda.
		ia.definir_posicao(Vector3.ZERO)
	return -1.0


func _fmt_t(t: float) -> String:
	return ">30s" if t < 0.0 else "%.1fs" % t


func _celula(nivel: int, estrategia: String, lanterna: bool) -> void:
	var fecha_vivo: int = 0
	var morreu: int = 0
	var timeouts: int = 0
	var detectado: int = 0
	var soma_det: float = 0.0
	var soma_dano: float = 0.0
	var soma_golpes: float = 0.0
	var soma_tiros: float = 0.0
	var soma_contam: float = 0.0
	var soma_neutr: float = 0.0
	var soma_hp: float = 0.0
	var soma_tempo_fecha: float = 0.0
	var esgotou: int = 0
	var dano_max: float = 0.0
	for r: int in _runs:
		var res: Dictionary = _run(nivel, estrategia, lanterna, r)
		if bool(res["morreu"]):
			morreu += 1
		elif bool(res["fechou"]):
			fecha_vivo += 1
			soma_tempo_fecha += float(res["tempo"])
		else:
			timeouts += 1
		if float(res["tempo_deteccao"]) >= 0.0:
			detectado += 1
			soma_det += float(res["tempo_deteccao"])
		soma_dano += float(res["dano_total"])
		dano_max = maxf(dano_max, float(res["dano_total"]))
		soma_golpes += float(res["golpes"])
		soma_tiros += float(res["tiros"])
		soma_contam += float(res["contaminacao"])
		soma_neutr += float(res["neutralizados"])
		soma_hp += float(res["hp_final"])
		if bool(res["esgotou_municao"]):
			esgotou += 1
	var n: float = float(_runs)
	print(("\n%-7s %-15s lanterna=%-3s | fecha vivo %3.0f%% morreu %3.0f%% "
		+ "timeout %3.0f%% | detectado %3.0f%% t_det %s | dano medio "
		+ "%.1f (max %.0f) golpes %.1f | tiros %.1f esgotou %3.0f%% | "
		+ "contam %.1f | neutr %.1f hp_final %.0f | t_fecha %s") % [
		Dificuldade.nome(nivel), estrategia,
		"on" if lanterna else "off",
		100.0 * fecha_vivo / n, 100.0 * morreu / n,
		100.0 * timeouts / n, 100.0 * detectado / n,
		("%.1fs" % (soma_det / detectado)) if detectado > 0 else "nunca",
		soma_dano / n, dano_max, soma_golpes / n, soma_tiros / n,
		100.0 * esgotou / n, soma_contam / n, soma_neutr / n,
		soma_hp / n,
		("%.0fs" % (soma_tempo_fecha / fecha_vivo))
			if fecha_vivo > 0 else "-"])


func _run(nivel: int, estrategia: String, lanterna: bool,
		run_i: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	_rng_run = rng
	rng.seed = 100003 + run_i * 7919 + nivel * 104729 \
		+ estrategia.hash() % 10007 + (1 if lanterna else 0)
	_jog = EstadoJogador.new()
	_jog.aplicar_dificuldade(nivel)
	_jog.inventario.adicionar("mascara", 1)
	_jog.inventario.equipar_mascara(true)
	_jog.inventario.adicionar("faca", 1)
	var modo: String = estrategia
	if estrategia == "pistola":
		_jog.inventario.adicionar("pistola", 1)
		_jog.inventario.adicionar("municao_9mm",
			Dificuldade.quantidade_recurso(8, nivel))
		_jog.inventario.equipar("pistola")
		_jog.inventario.recarregar()
		_jog.inventario.atualizar(2.0)  # já recarregada na entrada
	else:
		_jog.inventario.equipar("faca")

	var grupo: GrupoAlerta = GrupoAlerta.new()
	_ias = []
	for def: Dictionary in AREA:
		var rot: float = float(def["rot"])
		var params: Dictionary = {
			"seed": int(def["seed"]) + run_i * 7919,
			"posicao": def["pos"], "dificuldade": nivel,
			"agressividade": float(def["agressividade"]),
			"sentado": bool(def["sentado"]),
			"frente": Vector3(sin(rot), 0.0, cos(rot))}
		if def.has("waypoints"):
			params["waypoints"] = def["waypoints"]
		var ia: ContaminadoIA = ContaminadoIA.new(params)
		grupo.registrar(ia)
		ia.ataque_acertou.connect(_ao_ataque_acertou)
		ia.ataque_iniciado.connect(_ao_ataque_iniciado.bind(ia))
		_ias.append(ia)
	_jog.ruido_emitido.connect(_ao_ruido)

	var pos := Vector3(27.5, 0.0, 1.0)
	var frente := Vector3(1, 0, 0)
	var vel := Vector3.ZERO
	_golpes_sofridos = 0
	_dano_golpes = 0.0
	_esquiva_ate_s = -1.0
	_esquiva_inicio_s = -1.0
	_kite_ate_s = -1.0
	_erro_kite_rad = 0.0
	_erro_kite_ate_s = 0.0
	_tempo_run = 0.0
	var primeiro_levantou: bool = false
	var tempo_deteccao: float = -1.0
	var tiros: int = 0
	var esgotou: bool = false
	var sangramento_drenado: float = 0.0
	var cooldown_acao: float = 0.0
	var ruido_passo_t: float = 0.0
	var rota_i: int = 0
	var congelado_s: float = 0.0
	var correndo_ha_s: float = 0.0
	var sem_correr_s: float = 0.0
	var fugindo_correndo: bool = false
	var fechou: bool = false

	while _tempo_run < _timeout_s:
		_tempo_run += _dt
		cooldown_acao = maxf(cooldown_acao - _dt, 0.0)
		var ferido: bool = _golpes_sofridos > 0
		var mult_ferido: float = 0.72 if ferido else 1.0
		var agachado: bool = false
		var desejo := Vector3.ZERO
		var velocidade: float = VEL_ANDAR * mult_ferido
		var quer_correr: bool = false

		_pos_bot_cache = pos
		# --- decisão do bot por estratégia ---
		if modo == "fugir_agachado":
			var confirmado: bool = _algum_estado(
				[ContaminadoIA.Estado.PERSEGUIR,
					ContaminadoIA.Estado.ATACAR])
			if confirmado:
				fugindo_correndo = true
			if fugindo_correndo:
				# Levanta e corre pra leste (ferido não corre).
				quer_correr = true
				var alvo_fuga := Vector3(49.5, 0.0, pos.z * 0.6)
				desejo = (alvo_fuga - pos).normalized() * 2.0
				for ia_f: ContaminadoIA in _ias:
					if not ia_f.esta_ativo():
						continue
					var d_f: float = ia_f.posicao().distance_to(pos)
					if d_f < 5.0 and d_f > 0.05:
						desejo += (pos - ia_f.posicao()).normalized() \
							* (5.0 - d_f) * 0.9
				velocidade = VEL_ANDAR * mult_ferido
			else:
				agachado = true
				velocidade = VEL_AGACHADO * mult_ferido
				var perto_suspeito: bool = false
				for ia: ContaminadoIA in _ias:
					if ia.estado() in [ContaminadoIA.Estado.SUSPEITA,
							ContaminadoIA.Estado.INVESTIGAR] \
							and ia.posicao().distance_to(pos) < 6.0:
						perto_suspeito = true
				if perto_suspeito and congelado_s < 6.0:
					congelado_s += _dt
					desejo = Vector3.ZERO
				else:
					congelado_s = 0.0
					while rota_i < ROTA_FUGA.size() - 1 \
							and pos.distance_to(ROTA_FUGA[rota_i]) < 1.2:
						rota_i += 1
					desejo = ROTA_FUGA[rota_i] - pos
		else:
			# Faca detectado: alvo é quem persegue/ataca (menor HP
			# entre eles), não ferido longe investigando — senão o
			# bot apanha de quem está colado mirando outro.
			var alvo: ContaminadoIA = _alvo_bot(modo)
			if modo == "faca" and _algum_estado(
					[ContaminadoIA.Estado.PERSEGUIR,
						ContaminadoIA.Estado.ATACAR]):
				alvo = _alvo_combate()
			if alvo == null:
				# Só recuando/perdendo alvo: afasta e espera fechar.
				var perto: ContaminadoIA = _mais_perto_ativo(pos)
				if perto != null \
						and perto.posicao().distance_to(pos) < 7.0:
					desejo = pos - perto.posicao()
			elif modo == "pistola":
				var dist: float = alvo.posicao().distance_to(pos)
				frente = (alvo.posicao() - pos).normalized()
				var perto_p: ContaminadoIA = _mais_perto_ativo(pos)
				var dist_perto: float = perto_p.posicao() \
					.distance_to(pos) if perto_p != null else 99.0
				if dist_perto < 7.0:
					# Kite correndo: afasta do grupo com tangente
					# (não corre reto pra parede que não existe aqui,
					# mas também não se encurrala no limite leste).
					desejo = _direcao_kite(pos)
					quer_correr = true
				elif dist > 11.0:
					desejo = alvo.posicao() - pos
					quer_correr = true
				if cooldown_acao <= 0.0 and dist <= 25.0:
					if _jog.inventario.municao_no_pente() <= 0:
						if _jog.inventario.municao_reserva() > 0:
							_jog.inventario.recarregar()
							cooldown_acao = 1.7
						else:
							esgotou = true
							modo = "faca"
							_jog.inventario.equipar("faca")
					else:
						var tiro: Dictionary = _jog.atirar(pos)
						if bool(tiro.get("disparou", false)):
							tiros += 1
							cooldown_acao = 0.85
							var p: float = clampf(0.92 - 0.012 * dist
								- (0.08 if alvo.estado()
									== ContaminadoIA.Estado.PERSEGUIR
									else 0.0)
								- (0.20 if quer_correr and correndo_ha_s >= 1.25 else 0.0)
								- 0.25 * _jog.tremor_total(), 0.45, 0.95)
							if rng.randf() < p:
								alvo.aplicar_dano(
									float(tiro["dano"]), pos)
			else:  # faca
				var dist_f: float = alvo.posicao().distance_to(pos)
				frente = (alvo.posicao() - pos).normalized()
				var perto_f: ContaminadoIA = _mais_perto_ativo(pos)
				var dist_perto_f: float = perto_f.posicao() \
					.distance_to(pos) if perto_f != null else 99.0
				if _tempo_run < _kite_ate_s and dist_perto_f < 4.0:
					# Hit-and-run: abriu espaço antes de voltar.
					desejo = _direcao_kite(pos)
					quer_correr = true
				elif dist_f > 1.6:
					desejo = alvo.posicao() - pos
					if not _algum_estado(
							[ContaminadoIA.Estado.PERSEGUIR,
								ContaminadoIA.Estado.ATACAR]) \
							and dist_f > 2.5:
						# Aproximação furtiva agachado.
						agachado = true
						velocidade = VEL_AGACHADO * mult_ferido
					elif dist_f < 6.0:
						# Detectado: fecha correndo.
						quer_correr = true
				var colado: ContaminadoIA = _mais_perto_ativo(pos)
				if colado != null and colado.posicao() \
						.distance_to(pos) <= 1.9 \
						and cooldown_acao <= 0.0:
					# Golpeia quem está no alcance, mesmo
					# recuando/esquivando (botão é separado do
					# analógico no jogo real).
					var golpe: Dictionary = _jog.atirar(pos)
					if bool(golpe.get("disparou", false)):
						cooldown_acao = 0.63
						_kite_ate_s = _tempo_run + 2.0
						var errou: bool = colado.estado() in [
							ContaminadoIA.Estado.PERSEGUIR,
							ContaminadoIA.Estado.ATACAR] \
							and _rng_run.randf() < 0.15
						if not errou:
							colado.aplicar_dano(
								float(golpe["dano"]), pos)
			# Esquiva do telegraph vence a decisão (leu o golpe).
			if _tempo_run >= _esquiva_inicio_s \
					and _tempo_run < _esquiva_ate_s:
				# Longe do atacante E do grupo (não esquiva pra
				# dentro do segundo atacante).
				desejo = (pos - _esquiva_de) \
					+ (pos - _centroide_ameacas()) * 0.7
				quer_correr = true
				velocidade = VEL_ANDAR * mult_ferido

		# Corrida do player.gd: 1.25s segurando a direção; ferido
		# ou agachado nunca corre. Soltar/andar zera a contagem.
		if quer_correr and desejo.length() > 0.05 and not ferido \
				and not agachado:
			sem_correr_s = 0.0
			correndo_ha_s += _dt
			if correndo_ha_s >= 1.25:
				velocidade = VEL_CORRER * mult_ferido
		else:
			sem_correr_s += _dt
			if sem_correr_s > 0.6 or ferido or agachado:
				correndo_ha_s = 0.0
		# --- movimento do Marley ---
		vel = Vector3.ZERO
		if desejo.length() > 0.05:
			vel = desejo.normalized() * velocidade * 0.93
			if modo == "fugir_agachado":
				frente = desejo.normalized()
			pos += vel * _dt
			pos.x = clampf(pos.x, 24.0, 50.0)
			pos.z = clampf(pos.z, -12.0, 12.0)
		ruido_passo_t -= _dt
		if vel.length() > 0.15 and ruido_passo_t <= 0.0:
			ruido_passo_t = 0.5
			var tipo: String = Furtividade.tipo_ruido_movimento(
				vel.length(), agachado, vel.length() > 2.2)
			if tipo != "":
				_jog.emitir_ruido(pos, tipo, agachado, "concreto")

		# --- mundo: grupo + IAs + sistemas do jogador ---
		grupo.atualizar(_dt)
		var ctx: Dictionary = {"pos_alvo": pos, "alvo_presente": true,
			"alvo_agachado": agachado, "alvo_velocidade": vel.length(),
			"vel_alvo": vel, "frente_alvo": frente,
			"alvo_iluminado": 1.0 if lanterna else 0.0,
			"luz_ambiente": LUZ_MERCADO, "linha_visao_livre": true,
			"cobertura": 0.0, "obstaculos": [],
			"esconderijos": ESCONDERIJOS}
		for ia: ContaminadoIA in _ias:
			ia.atualizar(_dt, ctx)
		var hp_antes: float = _jog.saude.hp()
		var sangrando: bool = _jog.saude.sangrando()
		_jog.saude.atualizar(_dt)
		_jog.inventario.atualizar(_dt)
		if sangrando:
			sangramento_drenado += maxf(hp_antes - _jog.saude.hp(), 0.0)
		_jog.radiacao.atualizar(_dt, {"taxa_ambiental": TAXA_AMBIENTAL,
			"em_contato": false,
			"mascara_equipada": _jog.inventario.mascara_equipada()})

		if not primeiro_levantou and _algum_estado(
				[ContaminadoIA.Estado.PERSEGUIR,
					ContaminadoIA.Estado.ATACAR]):
			primeiro_levantou = true
			tempo_deteccao = _tempo_run
		if _trace and int(_tempo_run) != int(_tempo_run - _dt):
			var est: Array = []
			for ia_t: ContaminadoIA in _ias:
				est.append("%s hp%.0f (%.1f,%.1f)" % [ia_t.estado_nome(),
					ia_t.hp(), ia_t.posicao().x, ia_t.posicao().z])
			print("t=%.0f pos=(%.1f,%.1f) hp=%.0f golpes=%d | %s" % [
				_tempo_run, pos.x, pos.z, _jog.saude.hp(),
				_golpes_sofridos, " | ".join(est)])
		if _jog.saude.esta_morto():
			break
		if _confronto_fechado(pos, primeiro_levantou):
			fechou = true
			break

	# Sangramento ainda aberto ao fechar conta até coagular.
	var salvo: Dictionary = _jog.saude.salvar()
	var sangramento_restante: float = float(salvo["sangramento_taxa"]) \
		* float(salvo["sangramento_restante_s"])
	var neutr: int = 0
	for ia_n: ContaminadoIA in _ias:
		if ia_n.estado() == ContaminadoIA.Estado.NEUTRALIZADO:
			neutr += 1
	return {"fechou": fechou, "morreu": _jog.saude.esta_morto(),
		"neutralizados": neutr,
		"tempo": _tempo_run, "tempo_deteccao": tempo_deteccao,
		"dano_total": _dano_golpes + sangramento_drenado
			+ sangramento_restante,
		"golpes": _golpes_sofridos, "tiros": tiros,
		"esgotou_municao": esgotou,
		"contaminacao": _jog.radiacao.nivel(),
		"hp_final": _jog.saude.hp()}


func _algum_estado(estados: Array) -> bool:
	for ia: ContaminadoIA in _ias:
		if ia.estado() in estados:
			return true
	return false


## Alvo do bot: ameaça ativa (não neutralizado/fugindo/recuando/
## perdendo). Faca = mais perto; pistola = menor HP (força recuo).
func _alvo_bot(modo: String) -> ContaminadoIA:
	var melhor: ContaminadoIA = null
	var melhor_chave: float = 1e9
	for ia: ContaminadoIA in _ias:
		if ia.estado() in [ContaminadoIA.Estado.NEUTRALIZADO,
				ContaminadoIA.Estado.FUGINDO,
				ContaminadoIA.Estado.RECUAR_FERIDO,
				ContaminadoIA.Estado.PERDER_ALVO]:
			continue
		var chave: float = ia.hp() if modo == "pistola" \
			else ia.posicao().distance_to(_pos_bot_cache)
		if chave < melhor_chave:
			melhor_chave = chave
			melhor = ia
	return melhor


var _pos_bot_cache: Vector3 = Vector3(27.5, 0.0, 1.0)


## Menor HP entre quem está perseguindo/atacando agora.
func _alvo_combate() -> ContaminadoIA:
	var melhor: ContaminadoIA = null
	var melhor_hp: float = 1e9
	for ia: ContaminadoIA in _ias:
		if ia.estado() in [ContaminadoIA.Estado.PERSEGUIR,
				ContaminadoIA.Estado.ATACAR] and ia.hp() < melhor_hp:
			melhor_hp = ia.hp()
			melhor = ia
	return melhor


func _mais_perto_ativo(pos: Vector3) -> ContaminadoIA:
	var melhor: ContaminadoIA = null
	var melhor_dist: float = 1e9
	for ia: ContaminadoIA in _ias:
		if not ia.esta_ativo():
			continue
		var d: float = ia.posicao().distance_to(pos)
		if d < melhor_dist:
			melhor_dist = d
			melhor = ia
	return melhor


## Kite tangencial: afasta do grupo sem se encurralar na parede
## (tangente pro centro da área). Correr reto pra oeste = canto.
func _direcao_kite(pos: Vector3) -> Vector3:
	var fora: Vector3 = pos - _centroide_ameacas()
	fora.y = 0.0
	fora = fora.normalized() if fora.length() > 0.05 else Vector3(-1, 0, 0)
	var tangente := Vector3(-fora.z, 0.0, fora.x)
	if tangente.dot(Vector3(37.0, 0.0, 0.0) - pos) < 0.0:
		tangente = -tangente
	if _tempo_run >= _erro_kite_ate_s and _rng_run != null:
		_erro_kite_ate_s = _tempo_run + 0.5
		_erro_kite_rad = _rng_run.randf_range(-0.35, 0.35)
	return (fora * 0.8 + tangente * 1.2).rotated(
		Vector3.UP, _erro_kite_rad)


func _centroide_ameacas() -> Vector3:
	var soma := Vector3.ZERO
	var n: int = 0
	for ia: ContaminadoIA in _ias:
		if ia.esta_ativo() and ia.estado() \
				!= ContaminadoIA.Estado.FUGINDO:
			soma += ia.posicao()
			n += 1
	return soma / float(n) if n > 0 else Vector3(40, 0, 0)


## Regra de fechamento do gameplay (MERCADO -> confronto_resolvido).
func _confronto_fechado(pos: Vector3, primeiro_levantou: bool) -> bool:
	if pos.x > 48.5:
		return true
	var neutralizados: int = 0
	var restantes: int = 0
	for ia: ContaminadoIA in _ias:
		if ia.estado() == ContaminadoIA.Estado.NEUTRALIZADO:
			neutralizados += 1
		elif ia.estado() in [ContaminadoIA.Estado.PERSEGUIR,
				ContaminadoIA.Estado.ATACAR, ContaminadoIA.Estado.BUSCAR,
				ContaminadoIA.Estado.INVESTIGAR,
				ContaminadoIA.Estado.SUSPEITA]:
			restantes += 1
	if neutralizados >= _ias.size():
		return true
	return primeiro_levantou and restantes == 0


func _ao_ataque_acertou(dano: float) -> void:
	_golpes_sofridos += 1
	_dano_golpes += dano
	_jog.receber_ataque_contaminado(dano, true)


func _ao_ataque_iniciado(ia: ContaminadoIA) -> void:
	if _rng_run != null and _rng_run.randf() >= 0.75:
		return  # não leu esse telegraph (câmera/dedo)
	_esquiva_inicio_s = _tempo_run + 0.25  # reação humana
	_esquiva_ate_s = _tempo_run + 0.75
	_esquiva_de = ia.posicao()


func _ao_ruido(posicao: Vector3, tipo: String, raio_m: float) -> void:
	for ia: ContaminadoIA in _ias:
		ia.ouvir_ruido(posicao, tipo, raio_m)
