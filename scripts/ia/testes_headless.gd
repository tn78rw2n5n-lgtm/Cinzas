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


func _rodar(ia: RefCounted, segundos: float, ctx: Dictionary) -> void:
	var t: float = 0.0
	while t < segundos:
		ia.atualizar(0.05, ctx)
		t += 0.05


func _teste_percepcao() -> void:
	print("[percepção]")
	var p: RefCounted = Percepcao.new()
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
	var ia1: RefCounted = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(ia1, 3.0, _ctx(Vector3(0, 0, 9),
		{"alvo_iluminado": 1.0, "alvo_velocidade": 1.4}))
	_ok(ia1.em_combate(), "IA confirma alvo com lanterna a 9m")
	var ia2: RefCounted = ContaminadoIA.new({"seed": 11,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.7})
	_rodar(ia2, 3.0, _ctx(Vector3(0, 0, 14),
		{"alvo_agachado": true, "luz_ambiente": 0.12}))
	_ok(not ia2.em_combate(), "IA não confirma agachado no escuro a 14m")


func _teste_ruido_investiga() -> void:
	print("[ruído]")
	var ia: RefCounted = ContaminadoIA.new({"seed": 21,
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
	var grupo: RefCounted = GrupoAlerta.new()
	var a: RefCounted = ContaminadoIA.new({"seed": 31,
		"posicao": Vector3.ZERO, "frente": Vector3(0, 0, 1),
		"agressividade": 0.8})
	var b: RefCounted = ContaminadoIA.new({"seed": 32,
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
	var ia: RefCounted = ContaminadoIA.new({"seed": 41,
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
	var ia: RefCounted = ContaminadoIA.new({"seed": 51,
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
	var ia: RefCounted = ContaminadoIA.new({"seed": 61,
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
	var s: RefCounted = Saude.new()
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
	var sem: RefCounted = Radiacao.new()
	var com: RefCounted = Radiacao.new()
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
	var inv: RefCounted = Inventario.new()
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
	var inter: RefCounted = Interacao.new()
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
	var cap: RefCounted = Capitulo1.new()
	cap.iniciar({"comida": 1, "kit_medico": 1, "agua": 1})
	var jog: RefCounted = cap.sistemas_jogador()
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
	for ia: RefCounted in encontro["contaminados"]:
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
		var ia: RefCounted = ContaminadoIA.new({"seed": 99,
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
