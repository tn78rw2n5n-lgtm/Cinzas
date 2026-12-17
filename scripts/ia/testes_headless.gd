extends SceneTree
## TESTES HEADLESS — IA + sistemas (Frente B). Determinístico (seeds).
## Rodar: godot --headless --path . --script res://scripts/ia/testes_headless.gd
## Sai com código 0 se tudo passar, 1 se algo falhar.

const Percepcao := preload("res://scripts/ia/percepcao.gd")
const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
const GrupoAlerta := preload("res://scripts/ia/grupo_alerta.gd")
const Saude := preload("res://scripts/sistemas/saude.gd")
const Radiacao := preload("res://scripts/sistemas/radiacao.gd")
const Inventario := preload("res://scripts/sistemas/inventario.gd")
const Interacao := preload("res://scripts/sistemas/interacao.gd")
const Furtividade := preload("res://scripts/sistemas/furtividade.gd")
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
const Capitulo1 := preload("res://scripts/capitulo1.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")
const Hud := preload("res://scripts/hud.gd")

var _passou: int = 0
var _falhou: int = 0


func _init() -> void:
	_teste_percepcao()
	_teste_ruido_investiga()
	_teste_alerta_grupo()
	_teste_busca_e_perda()
	_teste_ataque_e_recuo()
	_teste_desvio_obstaculo()
	_teste_saude()
	_teste_radiacao()
	_teste_inventario()
	_teste_interacao_furtividade()
	_teste_capitulo1_ligacao()
	_teste_determinismo()
	_teste_dificuldade()
	_teste_interacao_faca_garrafa()
	_teste_feedback_salvar()
	_teste_ia_profunda()
	print("TESTES IA+SISTEMAS: %d passaram, %d falharam" % [_passou, _falhou])
	quit(1 if _falhou > 0 else 0)


func _ok(condicao: bool, nome: String) -> void:
	if condicao:
		_passou += 1
		print("  ok  ", nome)
	else:
		_falhou += 1
		printerr("FALHOU  ", nome)


func _ctx(pos_alvo: Vector3, extras: Dictionary = {}) -> Dictionary:
	var ctx: Dictionary = {"pos_alvo": pos_alvo, "alvo_presente": true,
		"alvo_agachado": false, "alvo_velocidade": 0.0,
		"alvo_iluminado": 0.0, "luz_ambiente": 0.6,
		"linha_visao_livre": true, "cobertura": 0.0, "obstaculos": []}
	for k: String in extras:
		ctx[k] = extras[k]
	return ctx


func _rodar(ia: ContaminadoIA, segundos: float, ctx: Dictionary) -> void:
	var t: float = 0.0
	while t < segundos:
		ia.atualizar(0.05, ctx)
		t += 0.05


func _teste_percepcao() -> void:
	print("[percepção]")
	var p: Percepcao = Percepcao.new()
	var base: Dictionary = {"pos_olho": Vector3.ZERO,
		"frente": Vector3(0, 0, 1), "linha_visao_livre": true,
		"alvo_agachado": false, "alvo_velocidade": 1.4,
		"alvo_iluminado": 0.0, "luz_ambiente": 0.6, "cobertura": 0.0}
	var frente: Dictionary = base.duplicate()
	frente["pos_alvo"] = Vector3(0, 0, 8)
	_ok(bool(p.avaliar_visao(frente)["visivel"]), "vê alvo no cone a 8m")
	var costas: Dictionary = base.duplicate()
	costas["pos_alvo"] = Vector3(0, 0, -8)
	_ok(not bool(p.avaliar_visao(costas)["visivel"]), "não vê pelas costas")
	var longe: Dictionary = base.duplicate()
	longe["pos_alvo"] = Vector3(0, 0, 40)
	_ok(not bool(p.avaliar_visao(longe)["visivel"]), "não vê fora do alcance")
	var parede: Dictionary = base.duplicate()
	parede["pos_alvo"] = Vector3(0, 0, 8)
	parede["linha_visao_livre"] = false
	_ok(not bool(p.avaliar_visao(parede)["visivel"]), "parede quebra visão")
	# Agachado no escuro a 12m: força bem menor que em pé com lanterna.
	var discreto: Dictionary = base.duplicate()
	discreto["pos_alvo"] = Vector3(0, 0, 12)
	discreto["alvo_agachado"] = true
	discreto["alvo_velocidade"] = 0.0
	discreto["luz_ambiente"] = 0.12
	var exposto: Dictionary = base.duplicate()
	exposto["pos_alvo"] = Vector3(0, 0, 12)
	exposto["alvo_iluminado"] = 1.0
	exposto["alvo_velocidade"] = 3.1
	_ok(float(p.avaliar_visao(discreto)["forca"])
		< float(p.avaliar_visao(exposto)["forca"]) * 0.35,
		"agachado+escuro muito menos visível que lanterna+corrida")
	# IA confirma alvo exposto em poucos segundos; discreto, não.
	var ia1: ContaminadoIA = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(ia1, 3.0, _ctx(Vector3(0, 0, 9),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	_ok(ia1.em_combate(), "IA confirma alvo com lanterna a 9m")
	var ia2: ContaminadoIA = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(ia2, 3.0, _ctx(Vector3(0, 0, 14),
		{"alvo_agachado": true, "luz_ambiente": 0.12}))
	_ok(not ia2.em_combate(), "IA não confirma agachado no escuro a 14m")


func _teste_ruido_investiga() -> void:
	print("[ruído]")
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 21,
		"posicao": Vector3.ZERO, "agressividade": 0.6})
	# Passo agachado a 6m: raio 1,6m — não ouve.
	var r1: Dictionary = ia.ouvir_ruido(Vector3(0, 0, 6), "passo_agachado",
		Furtividade.raio_ruido("passo_agachado", true))
	_ok(not bool(r1["ouviu"]), "passo agachado a 6m não é ouvido")
	# Corrida a 6m: raio 11m — ouve e investiga o ponto.
	var r2: Dictionary = ia.ouvir_ruido(Vector3(0, 0, 6), "corrida",
		Furtividade.raio_ruido("corrida"))
	_ok(bool(r2["ouviu"]) and ia.estado_nome() == "investigar",
		"corrida a 6m atrai investigação")
	_rodar(ia, 6.0, _ctx(Vector3(60, 0, 60),
		{"linha_visao_livre": false}))
	_ok(ia.posicao().distance_to(Vector3(0, 0, 6)) < 3.0,
		"investigou até perto do ponto do ruído")


func _teste_alerta_grupo() -> void:
	print("[grupo]")
	var grupo: GrupoAlerta = GrupoAlerta.new()
	var a: ContaminadoIA = ContaminadoIA.new({"seed": 31,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8})
	var b: ContaminadoIA = ContaminadoIA.new({"seed": 32,
		"posicao": Vector3(14, 0, -6), "frente": Vector3(0, 0, -1),
		"agressividade": 0.6})
	grupo.registrar(a)
	grupo.registrar(b)
	# A vê o Marley; B está de costas e longe.
	var t: float = 0.0
	while t < 4.0:
		grupo.atualizar(0.05)
		a.atualizar(0.05, _ctx(Vector3(0, 0, 7),
			{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
		b.atualizar(0.05, _ctx(Vector3(0, 0, 7),
			{"linha_visao_livre": false}))
		t += 0.05
	_ok(a.em_combate(), "quem viu entrou em combate")
	_ok(b.estado_nome() in ["investigar", "suspeita"],
		"colega recebeu alerta com atraso e investiga (sem telepatia)")


func _teste_busca_e_perda() -> void:
	print("[busca/perda]")
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 41,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.75})
	_rodar(ia, 2.5, _ctx(Vector3(0, 0, 8),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	_ok(ia.em_combate(), "confirmou alvo antes de perder")
	# Marley some atrás de cobertura e foge pra longe.
	var viu_busca: bool = false
	var t: float = 0.0
	while t < 30.0:
		ia.atualizar(0.05, _ctx(Vector3(80, 0, 80),
			{"linha_visao_livre": false}))
		if ia.estado_nome() == "buscar":
			viu_busca = true
		t += 0.05
	_ok(viu_busca, "perdeu de vista e foi buscar na última posição")
	_ok(ia.estado_nome() in ["perder_alvo", "repouso", "patrulha"],
		"desistiu da busca e voltou à rotina")


func _teste_ataque_e_recuo() -> void:
	print("[ataque/recuo]")
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8, "limiar_dor": 0.4})
	var golpes: Array = [0]
	ia.ataque_acertou.connect(func(_dano: float) -> void: golpes[0] += 1)
	_rodar(ia, 4.0, _ctx(Vector3(0, 0, 1.2),
		{"alvo_iluminado": 1.0}))
	_ok(int(golpes[0]) >= 1, "atacou em alcance (com telegraph)")
	# Dano pesado: HP cai abaixo do limiar -> recua ferido.
	var r: Dictionary = ia.aplicar_dano(70.0, Vector3(0, 0, 1.2))
	_ok(bool(r["recuou"]) and ia.estado_nome() == "recuar_ferido",
		"dor acima do limiar faz recuar")
	var r2: Dictionary = ia.aplicar_dano(999.0, Vector3(0, 0, 1.2))
	_ok(bool(r2["neutralizado"]) and not ia.esta_ativo(),
		"dano letal neutraliza")


func _teste_desvio_obstaculo() -> void:
	print("[steering]")
	# Carro (círculo) bem no caminho até o ruído: tem que contornar.
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 61,
		"posicao": Vector3(0, 0, 0), "frente": Vector3(0, 0, 1),
		"agressividade": 0.6})
	ia.ouvir_ruido(Vector3(0, 0, 12), "queda_objeto", 20.0)
	var ctx: Dictionary = _ctx(Vector3(80, 0, 80),
		{"linha_visao_livre": false,
		"obstaculos": [{"pos": Vector3(0, 0, 6), "raio": 1.6}]})
	var entrou_no_carro: bool = false
	var z_max: float = 0.0
	var t: float = 0.0
	while t < 14.0:
		ia.atualizar(0.05, ctx)
		var d: Vector3 = ia.posicao() - Vector3(0, 0, 6)
		d.y = 0.0
		if d.length() < 1.2:
			entrou_no_carro = true
		z_max = maxf(z_max, ia.posicao().z)
		t += 0.05
	_ok(not entrou_no_carro, "contornou o obstáculo sem atravessar")
	_ok(z_max > 9.0, "chegou do outro lado (não travou no canto)")


func _teste_saude() -> void:
	print("[saúde]")
	var s: Saude = Saude.new()
	s.aplicar_dano(60.0, "contaminado")
	_ok(s.nivel_ferimento() == "grave" and s.velocidade_mult() < 0.85,
		"ferimento grave manca")
	var hp_antes: float = s.hp()
	for i: int in 40:
		s.atualizar(0.5)  # 20s: regenera devagar, com teto
	_ok(s.hp() > hp_antes and s.hp() <= Saude.TETO_REGEN_SEM_KIT + 0.01,
		"regeneração lenta com teto sem kit")
	s.curar(45.0)
	_ok(s.hp() > Saude.TETO_REGEN_SEM_KIT, "kit cura acima do teto")


func _teste_radiacao() -> void:
	print("[radiação]")
	var sem: Radiacao = Radiacao.new()
	var com: Radiacao = Radiacao.new()
	for i: int in 100:
		sem.atualizar(0.1, {"taxa_ambiental": 0.6, "em_contato": false,
			"mascara_equipada": false})
		com.atualizar(0.1, {"taxa_ambiental": 0.6, "em_contato": false,
			"mascara_equipada": true})
	_ok(is_equal_approx(sem.nivel(), 6.0), "exposição ambiental acumula")
	_ok(com.nivel() < sem.nivel() * 0.3, "máscara corta exposição")
	sem.atualizar(2.0, {"taxa_ambiental": 0.0, "em_contato": true,
		"mascara_equipada": false})
	_ok(sem.nivel() > 13.0, "contato contamina rápido")
	sem.definir_nivel(80.0)
	_ok(sem.faixa() == "critico", "faixa crítica em 80")
	sem.limpar()
	_ok(sem.nivel() == 55.0 and sem.faixa() == "contaminado",
		"limpeza de kit reduz 25")


func _teste_inventario() -> void:
	print("[inventário/armas]")
	var inv: Inventario = Inventario.new()
	inv.adicionar("pistola")
	inv.adicionar("municao_9mm", 10)
	_ok(not bool(inv.atirar()["disparou"]), "pente vazio não atira")
	_ok(bool(inv.recarregar()["iniciou"]), "recarga inicia")
	inv.atualizar(2.0)
	_ok(inv.municao_no_pente() == 8 and inv.municao_reserva() == 2,
		"recarga enche pente de 8 e consome reserva")
	var tiro: Dictionary = inv.atirar()
	_ok(bool(tiro["disparou"]) and float(tiro["ruido_raio_m"]) == 45.0,
		"tiro de pistola faz ruído de 45m")
	inv.adicionar("faca")
	inv.atualizar(1.0)
	_ok(inv.equipar("faca") and float(inv.atirar()["ruido_raio_m"]) < 3.0,
		"faca é silenciosa")
	_ok(inv.adicionar("comida", 99) == 4, "teto de mochila limita comida")
	inv.adicionar("mascara")
	_ok(inv.equipar_mascara(true) and inv.mascara_equipada(),
		"máscara equipa")


func _teste_interacao_furtividade() -> void:
	print("[interação/furtividade]")
	var inter: Interacao = Interacao.new()
	inter.registrar("longe", Vector3(0, 0, 5), {"texto": "Longe"})
	inter.registrar("perto", Vector3(0, 0, 1.2),
		{"texto": "Pegar", "prioridade": 1, "uso_unico": true,
		"dados": {"item": "kit_medico"}})
	var cand: Dictionary = inter.melhor_candidato(Vector3.ZERO,
		Vector3(0, 0, 1))
	_ok(String(cand.get("id", "")) == "perto",
		"candidato é o próximo/prioritário ao alcance")
	_ok(bool(inter.interagir("perto")["aceito"])
		and not inter.registrado("perto"), "uso único sai do registro")
	_ok(Furtividade.raio_ruido("passo", true, "vidro")
		> Furtividade.raio_ruido("passo", true, "grama"),
		"vidro denuncia mais que grama")
	_ok(Furtividade.visibilidade(true, 0.1, 0.8, 0.0)
		< Furtividade.visibilidade(false, 1.0, 0.0, 3.1) * 0.2,
		"agachado+escuro+cobertura some")
	var cob: float = Furtividade.cobertura_segmento(Vector3.ZERO,
		Vector3(0, 0, 10), [{"pos": Vector3(0, 0, 5), "raio": 1.5}])
	_ok(cob > 0.7, "carro no meio = cobertura alta")


func _teste_capitulo1_ligacao() -> void:
	print("[capítulo 1]")
	_ok(Capitulo1.validar_dados().is_empty(), "dados do capítulo íntegros")
	var cap: Capitulo1 = Capitulo1.new()
	cap.iniciar({"comida": 1, "kit_medico": 1, "agua": 1})
	var jog: EstadoJogador = cap.sistemas_jogador()
	_ok(jog.inventario.quantidade("kit_medico") == 1,
		"sistemas semeados com inventário do capítulo")
	# Anda as 20 etapas pelos eventos (escolha moral inclusa).
	var guard: int = 0
	while cap.etapa_id() not in ["concluido", "contaminados_encontro"] \
			and guard < 60:
		guard += 1
		if cap.etapa_id() == "vizinha_escolha":
			cap.escolher_vizinha("ajudar")
		else:
			cap.registrar_evento(cap.proximo_evento())
	_ok(cap.etapa_id() == "contaminados_encontro",
		"chegou ao encontro sem quebrar etapas")
	_ok(jog.inventario.quantidade("kit_medico") == 0,
		"escolha AJUDAR tirou o kit do inventário real")
	# Encontro: 4 contaminados, primeiro sentado; Marley chega perto
	# com lanterna -> levanta (evento avança sozinho).
	var encontro: Dictionary = cap.criar_encontro_contaminados(
		[Vector3(0, 0, 6), Vector3(8, 0, 10), Vector3(-8, 0, 12),
		Vector3(4, 0, 16)], 7000)
	_ok((encontro["contaminados"] as Array).size() == 4,
		"encontro cria 4 contaminados")
	_ok(bool(encontro["contaminados"][0].esta_sentado()),
		"primeiro nasce sentado (roteiro Cena 7)")
	var t: float = 0.0
	while t < 4.0:
		cap.atualizar_ia(0.05, _ctx(Vector3(0, 0, 9.5),
			{"alvo_iluminado": 1.0, "alvo_velocidade": 1.2}))
		t += 0.05
	_ok(cap.proximo_evento() == "confronto_resolvido",
		"levantou descontrolado -> evento registrado pela IA")
	# Neutraliza todos -> confronto resolvido avança a etapa sozinho.
	for ia: ContaminadoIA in encontro["contaminados"]:
		ia.aplicar_dano(999.0, Vector3(0, 0, 9.5))
	_ok(cap.etapa_id() == "contaminados_pos",
		"confronto resolvido avança pra pós-confronto")
	# Resto do capítulo até concluir.
	guard = 0
	while cap.etapa_id() != "concluido" and guard < 60:
		guard += 1
		cap.registrar_evento(cap.proximo_evento(),
			{"restantes": 0, "escapou": false})
	_ok(cap.etapa_id() == "concluido", "20 etapas até concluir")


func _teste_determinismo() -> void:
	print("[determinismo]")
	var tracos: Array = []
	for rodada: int in 2:
		var ia: ContaminadoIA = ContaminadoIA.new({"seed": 99,
			"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1)})
		var traco: String = ""
		var t: float = 0.0
		while t < 12.0:
			var alvo: Vector3 = Vector3(sin(t * 0.7) * 4.0, 0, 9)
			ia.atualizar(0.05, _ctx(alvo,
				{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4,
				"linha_visao_livre": t < 5.0}))
			traco += "%s:%.2f,%.2f;" % [ia.estado_nome(),
				ia.posicao().x, ia.posicao().z]
			t += 0.05
		tracos.append(traco)
	_ok(tracos[0] == tracos[1], "mesma seed = mesma simulação")
	# LOD de IA por distância.
	_ok(ContaminadoIA.intervalo_tick(5.0) == 0.0
		and ContaminadoIA.intervalo_tick(50.0) == 0.5,
		"LOD: perto pensa sempre, longe a cada 0,5s")
	# FSM do core na IA (Frente O): histórico registra as transições e
	# o grafo declarado cobre o caminho repouso->...->perseguir.
	var ia_fsm: ContaminadoIA = ContaminadoIA.new({"seed": 7,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1)})
	_rodar(ia_fsm, 3.0, _ctx(Vector3(0, 0, 6),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.2}))
	_ok(ia_fsm.historico_estados().size() >= 2
		and ia_fsm.historico_estados().back() == ia_fsm.estado(),
		"FSM: histórico termina no estado atual")
	# Grupo espelha alertas no barramento tipado (core/eventos).
	var grupo_ev: GrupoAlerta = GrupoAlerta.new()
	var emissor: ContaminadoIA = ContaminadoIA.new({"seed": 41,
		"posicao": Vector3.ZERO})
	var ouvinte: ContaminadoIA = ContaminadoIA.new({"seed": 42,
		"posicao": Vector3(3, 0, 0)})
	grupo_ev.registrar(emissor)
	grupo_ev.registrar(ouvinte)
	var ouvidos: Array[String] = []
	grupo_ev.eventos.assinar(GrupoAlerta.EV_ALERTA_EMITIDO,
		func(_o: Variant, _p: Vector3, tipo: String) -> void:
			ouvidos.append(tipo))
	grupo_ev.emitir_alerta(emissor, Vector3.ZERO, "dano")
	_ok(ouvidos == ["dano"], "grupo: eventos espelha alerta_emitido")
	_ok(grupo_ev.eventos.emitir(GrupoAlerta.EV_ALERTA_EMITIDO,
		[emissor, "não é vetor", "dano"]) == -1,
		"grupo: eventos valida tipo do argumento")
	_ok(grupo_ev.posicoes_membros(emissor) == [Vector3(3, 0, 0)],
		"grupo: posicoes_membros exclui quem pede")
	# Capítulo: etapa como enum tipado acompanha etapa_id().
	var cap_ev: Capitulo1 = Capitulo1.new()
	_ok(cap_ev.etapa_enum() == Capitulo1.Etapa.NAO_INICIADO,
		"capítulo: etapa_enum antes de iniciar")
	cap_ev.iniciar({})
	_ok(cap_ev.etapa_enum() == Capitulo1.Etapa.ESCOMBROS_SAIDA
		and cap_ev.etapa_id() == "escombros_saida",
		"capítulo: etapa_enum acompanha etapa_id")


# ---------------------------------------------------------- Frente U
## Dificuldade com efeito real: perfil, dano, percepção, radiação,
## cura/recursos e compatibilidade com save antigo (sem o campo).
func _teste_dificuldade() -> void:
	print("[dificuldade]")
	# Normal é o balanceamento original: tudo 1.0.
	var normal_ok: bool = true
	for eixo: String in Dificuldade.perfil(Dificuldade.NORMAL):
		normal_ok = normal_ok and is_equal_approx(
			float(Dificuldade.perfil(Dificuldade.NORMAL)[eixo]), 1.0)
	_ok(normal_ok, "Normal = 1.0 em todos os eixos")
	_ok(Dificuldade.normalizar(-5) == 0
		and Dificuldade.normalizar(99) == 2
		and Dificuldade.nome(0) == "Fácil"
		and Dificuldade.nome(2) == "Difícil",
		"nível fora da faixa cai no limite")
	# Monotonia: Fácil alivia, Difícil aperta, em cada eixo de ameaça.
	var mono: bool = true
	for eixo: String in ["dano_contaminado", "percepcao_visao",
			"percepcao_audicao", "alerta", "radiacao"]:
		mono = mono and Dificuldade.mult(eixo, 0) < 1.0 \
			and Dificuldade.mult(eixo, 2) > 1.0
	_ok(mono, "ameaça: Fácil < Normal < Difícil")
	# Recursos divisíveis (munição da pistola 8 / suprimento 6).
	_ok(Dificuldade.quantidade_recurso(8, 0) == 12
		and Dificuldade.quantidade_recurso(8, 1) == 8
		and Dificuldade.quantidade_recurso(8, 2) == 5
		and Dificuldade.quantidade_recurso(6, 0) == 9
		and Dificuldade.quantidade_recurso(6, 2) == 4
		and Dificuldade.quantidade_recurso(1, 2) == 1,
		"munição encontrada escala (nunca zero)")
	# Dano do golpe: mesma seed/agressividade, só o perfil muda.
	var danos: Dictionary = {}
	for nivel: int in [0, 1, 2]:
		var ia: ContaminadoIA = ContaminadoIA.new({"seed": 7,
			"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
			"agressividade": 0.6, "dificuldade": nivel})
		var capturado: Array[float] = []
		ia.ataque_acertou.connect(
			func(d: float) -> void: capturado.append(d))
		var t: float = 0.0
		while capturado.is_empty() and t < 6.0:
			ia.atualizar(0.05, _ctx(Vector3(0, 0, 1.3),
				{"alvo_iluminado": 1.0}))
			t += 0.05
		danos[nivel] = capturado[0] if not capturado.is_empty() else -1.0
	# Base 12 desde a Frente BF (simulação do encontro: 14 matava
	# em ~6 golpes com sangramento; ver docs/ia.md).
	_ok(is_equal_approx(float(danos[1]), 12.0 * 1.1),
		"dano Normal = base calibrada (13,2)")
	_ok(float(danos[0]) < float(danos[1])
		and float(danos[2]) > float(danos[1])
		and is_equal_approx(float(danos[2]) / float(danos[0]),
			1.45 / 0.65),
		"dano do contaminado escala Fácil/Difícil")
	# Percepção: alerta enche bem mais rápido no Difícil (visão+alerta)
	# e corrida a 10m só é ouvida no Difícil (audição).
	var alertas: Dictionary = {}
	for nivel: int in [0, 2]:
		var ia2: ContaminadoIA = ContaminadoIA.new({"seed": 11,
			"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
			"agressividade": 0.7, "dificuldade": nivel})
		_rodar(ia2, 0.4, _ctx(Vector3(0, 0, 12),
			{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
		alertas[nivel] = ia2.alerta()
	_ok(float(alertas[2]) > float(alertas[0]) * 2.0,
		"percepção/alerta: Difícil nota muito antes do Fácil")
	var ia_facil: ContaminadoIA = ContaminadoIA.new({"seed": 21,
		"posicao": Vector3.ZERO, "dificuldade": 0})
	var ia_dificil: ContaminadoIA = ContaminadoIA.new({"seed": 21,
		"posicao": Vector3.ZERO, "dificuldade": 2})
	_ok(not bool(ia_facil.ouvir_ruido(Vector3(0, 0, 10), "corrida",
			11.0)["ouviu"])
		and bool(ia_dificil.ouvir_ruido(Vector3(0, 0, 10), "corrida",
			11.0)["ouviu"]),
		"audição: corrida a 10m só o Difícil ouve")
	# Trocar em runtime substitui (não acumula) o perfil.
	ia_facil.definir_dificuldade(2)
	_ok(ia_facil.dificuldade() == 2
		and is_equal_approx(ia_facil.dano_ataque(),
			ia_dificil.dano_ataque()),
		"definir_dificuldade em runtime substitui o perfil")
	# Radiação: exposição e recuperação pelo perfil.
	var niveis: Dictionary = {}
	for nivel: int in [0, 1, 2]:
		var rad: Radiacao = Radiacao.new()
		rad.definir_dificuldade(nivel)
		rad.atualizar(10.0, {"taxa_ambiental": 0.6})
		niveis[nivel] = rad.nivel()
	_ok(is_equal_approx(float(niveis[0]), 3.6)
		and is_equal_approx(float(niveis[1]), 6.0)
		and is_equal_approx(float(niveis[2]), 9.0),
		"radiação ambiental escala 0,6/1,0/1,5")
	var rad_rec: Radiacao = Radiacao.new()
	rad_rec.definir_dificuldade(0)
	rad_rec.definir_nivel(50.0)
	rad_rec.atualizar(10.0, {"taxa_ambiental": 0.0})
	_ok(rad_rec.nivel() < 48.5, "Fácil recupera radiação mais rápido")
	# Cura do kit pelo perfil + save antigo sem campo de dificuldade.
	var hps: Dictionary = {}
	for nivel: int in [0, 2]:
		var jog: EstadoJogador = EstadoJogador.new()
		jog.aplicar_dificuldade(nivel)
		jog.saude.aplicar_dano(80.0, "teste")
		jog.inventario.adicionar("kit_medico", 1)
		jog.usar_kit_medico()
		hps[nivel] = jog.saude.hp()
	_ok(is_equal_approx(float(hps[0]), 80.75)
		and is_equal_approx(float(hps[2]), 53.75),
		"cura do kit escala Fácil/Difícil")
	var jog_save: EstadoJogador = EstadoJogador.new()
	jog_save.aplicar_dificuldade(2)
	var salvo: Dictionary = jog_save.salvar()
	_ok(int(salvo["versao"]) == 1 and not salvo.has("dificuldade"),
		"save do jogador mantém formato (versão 1, sem campo novo)")
	var jog_antigo: EstadoJogador = EstadoJogador.new()
	jog_antigo.aplicar_dificuldade(2)
	var carregou: bool = jog_antigo.carregar({"versao": 1,
		"saude": {"hp": 70.0, "hp_max": 100.0},
		"radiacao": {"nivel": 30.0}, "inventario": {}})
	_ok(carregou and is_equal_approx(jog_antigo.saude.hp(), 70.0)
		and jog_antigo.dificuldade() == 2,
		"save antigo carrega e mantém o perfil das opções")


## Faca (3,0;0,8;-13,3) e garrafa (3,55;0,8;-13,6) no mesmo balcão
## (mundo.gd): o botão tem que oferecer o item certo.
func _registro_faca_garrafa() -> Interacao:
	var inter: Interacao = Interacao.new()
	inter.registrar("item:faca", Vector3(3.0, 0.8, -13.3),
		{"raio_m": 1.7, "prioridade": 2, "texto": "Pegar a faca"})
	inter.registrar("item:garrafa", Vector3(3.55, 0.8, -13.6),
		{"raio_m": 1.7, "prioridade": 2, "texto": "Pegar a garrafa"})
	return inter


func _teste_interacao_faca_garrafa() -> void:
	print("[interação faca/garrafa]")
	var norte: Vector3 = Vector3(0, 0, -1)
	# De frente pra faca: faca. De frente pra garrafa: garrafa.
	_ok(String(_registro_faca_garrafa().melhor_candidato(
			Vector3(3.0, 0, -12.1), norte).get("id", "")) == "item:faca",
		"olhando a faca, candidato é a faca")
	_ok(String(_registro_faca_garrafa().melhor_candidato(
			Vector3(3.55, 0, -12.4), norte).get("id", ""))
			== "item:garrafa",
		"olhando a garrafa, candidato é a garrafa")
	# De costas pros dois: nenhum botão (não pega o que não vê).
	_ok(_registro_faca_garrafa().melhor_candidato(
			Vector3(3.27, 0, -12.2), Vector3(0, 0, 1)).is_empty(),
		"de costas, nenhum candidato")
	# Altura do balcão não encurta o alcance: 1,6m no plano entra
	# (em 3D seriam 1,79m e o raio de 1,7m excluía).
	_ok(String(_registro_faca_garrafa().melhor_candidato(
			Vector3(3.0, 0, -11.7), norte).get("id", "")) == "item:faca",
		"alcance é horizontal (balcão não rouba o item)")
	# Histerese: passo miúdo pro lado não pisca o botão; chegar na
	# garrafa troca.
	var inter: Interacao = _registro_faca_garrafa()
	inter.melhor_candidato(Vector3(3.0, 0, -12.1), norte)
	_ok(String(inter.melhor_candidato(Vector3(3.55, 0, -12.4),
			norte).get("id", "")) == "item:faca",
		"histerese segura o candidato no passo miúdo")
	_ok(String(inter.melhor_candidato(Vector3(3.55, 0, -12.9),
			norte).get("id", "")) == "item:garrafa",
		"chegar na garrafa troca o candidato")
	# Prefixo: interagível de outra etapa não rouba os pertences.
	var inter2: Interacao = _registro_faca_garrafa()
	inter2.registrar("escombros", Vector3(3.0, 0.1, -12.3),
		{"raio_m": 2.2, "prioridade": 3,
			"texto": "Empurrar os escombros"})
	_ok(String(inter2.melhor_candidato(Vector3(3.0, 0, -12.1),
			norte).get("id", "")) == "escombros",
		"sem filtro, prioridade maior vence (comportamento antigo)")
	_ok(String(inter2.melhor_candidato(Vector3(3.0, 0, -12.1),
			norte, "item:").get("id", "")) == "item:faca",
		"com prefixo item:, pertences não são roubados")


## Feedback ao salvar: texto de cada resultado + toast do HUD.
func _teste_feedback_salvar() -> void:
	print("[feedback salvar]")
	_ok(Hud.texto_resultado_salvar("salvo") == "Checkpoint salvo.",
		"salvo confirma")
	_ok(Hud.texto_resultado_salvar("prologo").contains("prólogo")
		and Hud.texto_resultado_salvar("prologo").contains("Não salvou"),
		"recusa no prólogo explica o porquê")
	_ok(Hud.texto_resultado_salvar("morto").contains("Não salvou")
		and Hud.texto_resultado_salvar("erro", 7).contains("7"),
		"morto/erro também avisam")
	var hud: Hud = Hud.new()
	root.add_child(hud)
	hud.montar()
	hud.mostrar_aviso(Hud.texto_resultado_salvar("prologo"), 3.2, false)
	_ok(hud.aviso_texto().contains("prólogo")
		and hud.get_node("AvisoSistema").visible,
		"toast do HUD mostra a recusa na hora")
	hud.queue_free()


# ---------------------------------------------------------- Frente AE
## IA profunda: busca inteligente, comunicação com erro/atraso,
## reação contextual, furtividade sem tracking perfeito.
func _teste_ia_profunda() -> void:
	print("[ia profunda: furtividade]")
	# Quebrou a linha de visão: persegue a última posição, NUNCA a
	# posição real oculta (antes: dot +0,43 pra posição escondida).
	var ia: ContaminadoIA = ContaminadoIA.new({"seed": 41,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.75})
	_rodar(ia, 2.5, _ctx(Vector3(0, 0, 8),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	var ultima: Vector3 = ia.ultima_pos_conhecida()
	var real_oculta := Vector3(-20, 0, -20)
	var soma_real: float = 0.0
	var soma_ultima: float = 0.0
	var amostras: int = 0
	var t: float = 0.0
	while t < 0.55:
		var saida: Dictionary = ia.atualizar(0.05, _ctx(real_oculta,
			{"linha_visao_livre": false}))
		var vel: Vector3 = saida["velocidade_desejada"]
		if vel.length() > 0.1:
			soma_real += vel.normalized().dot(
				(real_oculta - ia.posicao()).normalized())
			soma_ultima += vel.normalized().dot(
				(ultima - ia.posicao()).normalized())
			amostras += 1
		t += 0.05
	_ok(amostras > 0 and soma_ultima / amostras > 0.5
		and soma_real / amostras < 0.0,
		"sem ver: vai pra última posição, não pra posição oculta")
	_ok(ia.posicao_prevista().distance_to(real_oculta) > 10.0,
		"posição prevista não é a posição real escondida")
	# Agachado, parado e no escuro: some; andando no mesmo lugar, nota.
	var parado: ContaminadoIA = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(parado, 5.0, _ctx(Vector3(0, 0, 7),
		{"alvo_agachado": true, "luz_ambiente": 0.12}))
	_ok(parado.alerta() == 0.0 and not parado.em_combate(),
		"agachado+parado+escuro a 7m não é notado")
	var andando: ContaminadoIA = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(andando, 5.0, _ctx(Vector3(0, 0, 7),
		{"alvo_agachado": true, "luz_ambiente": 0.12,
		"alvo_velocidade": 1.0}))
	_ok(andando.alerta() > 0.3,
		"agachado andando no escuro levanta suspeita")

	print("[ia profunda: busca inteligente]")
	# Foge correndo +X, quebra visão: busca inclui ponto previsto na
	# direção da fuga + esconderijo fornecido, visita e desiste.
	var ib: ContaminadoIA = ContaminadoIA.new({"seed": 43,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.75})
	var alvo: Vector3 = Vector3(0, 0, 8)
	t = 0.0
	while t < 2.0:
		alvo += Vector3(3.15, 0, 0) * 0.05
		ib.atualizar(0.05, _ctx(alvo, {"alvo_iluminado": 1.0,
			"alvo_velocidade": 3.15, "vel_alvo": Vector3(3.15, 0, 0)}))
		t += 0.05
	var ultima_b: Vector3 = ib.ultima_pos_conhecida()
	var esconderijo: Vector3 = ultima_b + Vector3(2.0, 0, 3.0)
	var pontos_vistos: Array[Vector3] = []
	var frustracao_desistencia: Array[float] = []
	ib.desistiu_busca.connect(func(f: float) -> void:
		frustracao_desistencia.append(f))
	var min_esconderijo: float = 999.0
	t = 0.0
	while t < 25.0 and ib.estado_nome() not in ["perder_alvo",
			"repouso", "patrulha"]:
		ib.atualizar(0.05, _ctx(Vector3(80, 0, 80),
			{"linha_visao_livre": false,
			"esconderijos": [esconderijo, Vector3(-30, 0, -30)]}))
		if ib.estado_nome() == "buscar":
			if pontos_vistos.is_empty():
				pontos_vistos = ib.pontos_busca()
			min_esconderijo = minf(min_esconderijo,
				ib.posicao().distance_to(esconderijo))
		t += 0.05
	var tem_previsto: bool = false
	var tem_esconderijo: bool = false
	var sem_duplicado: bool = pontos_vistos.size() <= 5
	for i: int in pontos_vistos.size():
		if pontos_vistos[i].x > ultima_b.x + 3.0:
			tem_previsto = true
		if pontos_vistos[i].distance_to(esconderijo) < 0.1:
			tem_esconderijo = true
		for j: int in range(i + 1, pontos_vistos.size()):
			if pontos_vistos[i].distance_to(pontos_vistos[j]) < 1.3:
				sem_duplicado = false
	_ok(tem_previsto, "busca vasculha ponto previsto na direção da fuga")
	_ok(tem_esconderijo and min_esconderijo < 1.6,
		"busca vasculha esconderijo fornecido via contexto")
	_ok(sem_duplicado, "pontos de busca sem duplicado/loop (máx. 5)")
	_ok(not frustracao_desistencia.is_empty()
		and frustracao_desistencia[0] > 0.3,
		"desiste por frustração contextual (sinal com valor)")
	# Ruído durante a busca redireciona pros arredores do ruído.
	var ic: ContaminadoIA = ContaminadoIA.new({"seed": 44,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.75})
	_rodar(ic, 2.5, _ctx(Vector3(0, 0, 8),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	t = 0.0
	while t < 8.0 and ic.estado_nome() != "buscar":
		ic.atualizar(0.05, _ctx(Vector3(80, 0, 80),
			{"linha_visao_livre": false}))
		t += 0.05
	ic.ouvir_ruido(Vector3(-9, 0, 8), "corrida", 11.0)
	var redirecionou: bool = false
	for ponto: Vector3 in ic.pontos_busca():
		if ponto.distance_to(Vector3(-9, 0, 8)) < 6.5:
			redirecionou = true
	_ok(ic.estado_nome() == "buscar" and redirecionou,
		"ruído redireciona a busca sem telepatia")

	print("[ia profunda: comunicação]")
	# Tiro de verdade (tipo do estado_jogador) alerta e chama o grupo.
	var grupo: GrupoAlerta = GrupoAlerta.new()
	var atirado: ContaminadoIA = ContaminadoIA.new({"seed": 21,
		"posicao": Vector3.ZERO, "agressividade": 0.6})
	var colega: ContaminadoIA = ContaminadoIA.new({"seed": 22,
		"posicao": Vector3(10, 0, 0), "agressividade": 0.6})
	grupo.registrar(atirado)
	grupo.registrar(colega)
	atirado.ouvir_ruido(Vector3(0, 0, 20), "tiro_pistola", 45.0)
	_ok(atirado.alerta() >= 0.65 and grupo.pendentes() >= 1,
		"tiro_pistola: alerta alto + grito pro grupo")
	# Alcance do grito: 50m não ouve confirmação, ouve tiro repassado.
	var grupo_longe: GrupoAlerta = GrupoAlerta.new()
	var emissor: ContaminadoIA = ContaminadoIA.new({"seed": 31,
		"posicao": Vector3.ZERO, "coragem": 0.9})
	var longe: ContaminadoIA = ContaminadoIA.new({"seed": 32,
		"posicao": Vector3(50, 0, 0), "coragem": 0.9})
	grupo_longe.registrar(emissor)
	grupo_longe.registrar(longe)
	_ok(grupo_longe.emitir_alerta(emissor, Vector3(0, 0, 7),
			"alvo_confirmado") == 0
		and grupo_longe.emitir_alerta(emissor, Vector3(0, 0, 7),
			"tiro") == 1,
		"grito tem alcance: 50m não ouve confirmação, ouve tiro")
	# Erro de posição: cada um investiga um ponto diferente no anel.
	var r1: ContaminadoIA = ContaminadoIA.new({"seed": 71,
		"posicao": Vector3(10, 0, 0), "coragem": 0.9})
	var r2: ContaminadoIA = ContaminadoIA.new({"seed": 72,
		"posicao": Vector3(-10, 0, 0), "coragem": 0.9})
	r1.receber_alerta_grupo(Vector3(0, 0, 7), "alvo_confirmado", 0.55, 2.0)
	r2.receber_alerta_grupo(Vector3(0, 0, 7), "alvo_confirmado", 0.55, 2.0)
	var erro1: float = r1.ponto_interesse().distance_to(Vector3(0, 0, 7))
	_ok(erro1 >= 0.6 and erro1 <= 2.05
		and r1.ponto_interesse().distance_to(r2.ponto_interesse()) > 0.3,
		"alerta chega com erro: pontos diferentes, sem enxame perfeito")
	# Atraso + escalonamento: ninguém reage no mesmo instante.
	var grupo_esc: GrupoAlerta = GrupoAlerta.new()
	var grita: ContaminadoIA = ContaminadoIA.new({"seed": 81,
		"posicao": Vector3.ZERO, "coragem": 0.9})
	grupo_esc.registrar(grita)
	var ouvintes: Array[ContaminadoIA] = []
	for i: int in 3:
		var o: ContaminadoIA = ContaminadoIA.new({"seed": 82 + i,
			"posicao": Vector3(12, 0, i * 2.0), "coragem": 0.9})
		grupo_esc.registrar(o)
		ouvintes.append(o)
	grupo_esc.emitir_alerta(grita, Vector3(0, 0, 7), "alvo_confirmado")
	var reagiu_em: Array[float] = [-1.0, -1.0, -1.0]
	t = 0.0
	while t < 4.0:
		grupo_esc.atualizar(0.05)
		for i: int in 3:
			ouvintes[i].atualizar(0.05, _ctx(Vector3(80, 0, 80),
				{"linha_visao_livre": false}))
			if reagiu_em[i] < 0.0 \
					and ouvintes[i].estado_nome() == "investigar":
				reagiu_em[i] = t
		t += 0.05
	_ok(reagiu_em[0] > 0.5 and reagiu_em[2] - reagiu_em[0] >= 0.2,
		"alerta com atraso e reação escalonada (sem sincronia)")
	# Covarde chamado pelo grupo hesita em suspeita antes de ir.
	var covarde: ContaminadoIA = ContaminadoIA.new({"seed": 91,
		"posicao": Vector3.ZERO, "coragem": 0.1})
	covarde.receber_alerta_grupo(Vector3(0, 0, 9), "alvo_confirmado",
		0.55, 1.0)
	var estado_inicial: String = covarde.estado_nome()
	_rodar(covarde, 2.5, _ctx(Vector3(80, 0, 80),
		{"linha_visao_livre": false}))
	_ok(estado_inicial == "suspeita"
		and covarde.estado_nome() == "investigar",
		"covarde hesita (suspeita) antes de investigar o grito")
	# Ferido recuando grita e chama os próximos.
	var grupo_ferido: GrupoAlerta = GrupoAlerta.new()
	var ferido: ContaminadoIA = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8, "limiar_dor": 0.4, "coragem": 0.9})
	var socorro: ContaminadoIA = ContaminadoIA.new({"seed": 52,
		"posicao": Vector3(8, 0, -4), "coragem": 0.9})
	grupo_ferido.registrar(ferido)
	grupo_ferido.registrar(socorro)
	var gritos: Array[String] = []
	ferido.gritou_alerta.connect(func(tipo: String, _p: Vector3) -> void:
		gritos.append(tipo))
	ferido.aplicar_dano(70.0, Vector3(0, 0, 1.2))
	_ok(ferido.estado_nome() == "recuar_ferido"
		and grupo_ferido.pendentes() >= 1 and not gritos.is_empty(),
		"ferido recuando grita e chama os próximos")
	t = 0.0
	while t < 3.0:
		grupo_ferido.atualizar(0.05)
		socorro.atualizar(0.05, _ctx(Vector3(80, 0, 80),
			{"linha_visao_livre": false}))
		t += 0.05
	_ok(socorro.estado_nome() == "investigar",
		"colega vem investigar o grito do ferido (com atraso)")

	print("[ia profunda: reação contextual]")
	# Lanterna no rosto: ofusca, avança devagar, cooldown anti-stunlock.
	var ie: ContaminadoIA = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.5})
	_rodar(ie, 2.5, _ctx(Vector3(0, 0, 7),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	var ofuscadas: Array[int] = [0]
	ie.ofuscado_lanterna.connect(func() -> void: ofuscadas[0] += 1)
	var dist0: float = ie.posicao().distance_to(Vector3(0, 0, 7))
	_rodar(ie, 0.6, _ctx(Vector3(0, 0, 7),
		{"alvo_iluminado": 1.0, "frente_alvo": Vector3(0, 0, -1)}))
	_ok(ofuscadas[0] == 1
		and dist0 - ie.posicao().distance_to(Vector3(0, 0, 7)) < 0.9,
		"lanterna no rosto: hesita/protege e avança devagar")
	_rodar(ie, 2.4, _ctx(Vector3(0, 0, 7),
		{"alvo_iluminado": 1.0, "frente_alvo": Vector3(0, 0, -1)}))
	_ok(ofuscadas[0] == 1, "cooldown impede stunlock de lanterna")
	# Lanterna apontada pra longe não ofusca.
	var ie2: ContaminadoIA = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.5})
	_rodar(ie2, 2.5, _ctx(Vector3(0, 0, 7),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	var ofuscadas2: Array[int] = [0]
	ie2.ofuscado_lanterna.connect(func() -> void: ofuscadas2[0] += 1)
	_rodar(ie2, 0.6, _ctx(Vector3(0, 0, 7),
		{"alvo_iluminado": 1.0, "frente_alvo": Vector3(0, 0, 1)}))
	_ok(ofuscadas2[0] == 0, "lanterna de costas não ofusca")
	# Barulho alto perto assusta (congela), depois investiga.
	var ig: ContaminadoIA = ContaminadoIA.new({"seed": 61,
		"posicao": Vector3.ZERO, "agressividade": 0.5})
	var sustos: Array[int] = [0]
	ig.assustado.connect(func(_p: Vector3) -> void: sustos[0] += 1)
	ig.ouvir_ruido(Vector3(0, 0, 3), "grito", 16.0)
	var pos_g0: Vector3 = ig.posicao()
	_rodar(ig, 0.35, _ctx(Vector3(60, 0, 60),
		{"linha_visao_livre": false}))
	_ok(sustos[0] == 1 and ig.posicao().distance_to(pos_g0) < 0.05,
		"grito a 3m assusta: congela encarando")
	_rodar(ig, 2.0, _ctx(Vector3(60, 0, 60),
		{"linha_visao_livre": false}))
	_ok(ig.posicao().distance_to(pos_g0) > 0.5,
		"depois do susto, investiga o barulho")
	# Ferido grave: covarde foge de vez; corajoso fica errático.
	var foge: ContaminadoIA = ContaminadoIA.new({"seed": 101,
		"posicao": Vector3.ZERO, "agressividade": 0.5,
		"coragem": 0.2, "limiar_dor": 0.4})
	foge.aplicar_dano(90.0, Vector3(0, 0, 2))
	_ok(foge.estado_nome() == "fugindo",
		"ferido grave covarde foge em vez de recuar pra pensar")
	var erratico: ContaminadoIA = ContaminadoIA.new({"seed": 102,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.9, "coragem": 0.95, "limiar_dor": 0.05})
	_rodar(erratico, 2.5, _ctx(Vector3(0, 0, 8),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	erratico.aplicar_dano(82.0, Vector3(0, 0, 8))
	var vel_min: float = 99.0
	var vel_max: float = 0.0
	t = 0.0
	while t < 2.0:
		var saida_e: Dictionary = erratico.atualizar(0.05,
			_ctx(Vector3(0, 0, 14), {"alvo_iluminado": 1.0,
			"alvo_velocidade": 1.4}))
		var v_e: float = (saida_e["velocidade_desejada"] as Vector3).length()
		if v_e > 0.1:
			vel_min = minf(vel_min, v_e)
			vel_max = maxf(vel_max, v_e)
		t += 0.05
	_ok(erratico.estado_nome() == "perseguir"
		and vel_max - vel_min > 0.2 and vel_max <= 3.21,
		"ferido grave corajoso: arrancos erráticos sob o teto 3,2")
	# Indivíduo varia por seed mesmo com a mesma agressividade.
	var coragens: Dictionary = {}
	for seed_i: int in [1, 2, 3, 4, 5]:
		var ind: ContaminadoIA = ContaminadoIA.new({"seed": seed_i,
			"posicao": Vector3.ZERO, "agressividade": 0.6})
		coragens[seed_i] = ind.coragem
	var distintas: int = 0
	for seed_i: int in coragens:
		for seed_j: int in coragens:
			if seed_j > seed_i \
					and absf(float(coragens[seed_i])
						- float(coragens[seed_j])) > 0.01:
				distintas += 1
	_ok(distintas >= 5, "coragem varia por seed (indivíduo, não clone)")
	# Golpe erra quem saiu da frente durante o telegraph.
	var golpe: ContaminadoIA = ContaminadoIA.new({"seed": 51,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8})
	var golpes: Array[int] = [0]
	golpe.ataque_acertou.connect(func(_d: float) -> void: golpes[0] += 1)
	t = 0.0
	while t < 4.0 and golpe.estado_nome() != "atacar":
		golpe.atualizar(0.05, _ctx(Vector3(0, 0, 1.2),
			{"alvo_iluminado": 1.0}))
		t += 0.05
	# Marley sai pra trás dele, fora da direção do golpe.
	_rodar(golpe, 1.0, _ctx(golpe.posicao() + Vector3(0, 0, -1.4),
		{"linha_visao_livre": false}))
	_ok(golpes[0] == 0, "golpe erra quem saiu da frente (sem homing)")
	# LOD distante mantido/ampliado.
	_ok(ContaminadoIA.intervalo_tick(80.0) == 1.0
		and ContaminadoIA.intervalo_tick(50.0) == 0.5,
		"LOD: 50m pensa a 0,5s, 80m a 1s")
