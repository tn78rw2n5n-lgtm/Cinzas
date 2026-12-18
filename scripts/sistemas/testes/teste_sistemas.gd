extends SceneTree
## TESTES HEADLESS — sobrevivência profunda (Frente AF): sangramento,
## cura gradual, sintomas, crafting, peso, necessidades, dificuldade
## monotônica e compatibilidade de save. Determinístico, sem RNG.
## Rodar: godot --headless --path . -s res://scripts/sistemas/testes/teste_sistemas.gd

const Saude := preload("res://scripts/sistemas/saude.gd")
const Radiacao := preload("res://scripts/sistemas/radiacao.gd")
const Inventario := preload("res://scripts/sistemas/inventario.gd")
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
const Dificuldade := preload("res://scripts/sistemas/dificuldade.gd")
const Interacao := preload("res://scripts/sistemas/interacao.gd")
const Otimizacao := preload("res://scripts/otimizacao.gd")

var _passou: int = 0
var _falhou: int = 0


func _init() -> void:
	_teste_sangramento()
	_teste_cura_gradual()
	_teste_sintomas()
	_teste_crafting_e_peso()
	_teste_fachada_gradual()
	_teste_necessidades()
	_teste_dificuldade_monotonica()
	_teste_save_compatibilidade()
	_teste_extremos()
	_teste_interacao_contextual()
	_teste_sombras_externas()
	print("TESTE_SISTEMAS: %d passaram, %d falharam" % [_passou, _falhou])
	quit(0 if _falhou == 0 else 1)


func _ok(condicao: bool, nome: String) -> void:
	if condicao:
		_passou += 1
		print("  ok   ", nome)
	else:
		_falhou += 1
		printerr("  FALHA ", nome)


func _aprox(a: float, b: float, tol: float = 0.01) -> bool:
	return absf(a - b) <= tol


func _teste_sangramento() -> void:
	print("[sangramento]")
	var s: Saude = Saude.new()
	s.aplicar_dano(30.0, "teste")
	_ok(not s.sangrando(), "dano comum não sangra (padrão anterior)")
	s.aplicar_dano(10.0, "teste",
		{"sangramento_taxa": 0.5, "sangramento_s": 30.0})
	_ok(s.sangrando() and _aprox(s.hp(), 60.0), "ctx abre sangramento")
	for i: int in 10:
		s.atualizar(1.0)
	_ok(_aprox(s.hp(), 55.0), "drena 0,5 hp/s sem regenerar")
	_ok(s.estancar_sangramento() and not s.sangrando(),
		"bandagem/kit estanca")
	_ok(not s.estancar_sangramento(), "estancar sem sangrar é false")
	# Coagula sozinho depois da duração; HP perdido não volta.
	s.iniciar_sangramento(1.0, 5.0)
	for i: int in 10:
		s.atualizar(1.0)
	_ok(not s.sangrando() and _aprox(s.hp(), 50.0),
		"coagula após a duração, sem devolver HP")
	# Agravar soma até o teto.
	s.iniciar_sangramento(1.5, 10.0)
	s.iniciar_sangramento(1.5, 10.0)
	_ok(_aprox(s.taxa_sangramento(), Saude.SANGRAMENTO_TAXA_MAX),
		"agravar respeita o teto de taxa")
	s.estancar_sangramento()
	# Sangramento ignorado mata (e emite morreu uma vez).
	var mortes: Array[int] = [0]
	var s2: Saude = Saude.new(100.0, 3.0)
	s2.morreu.connect(func() -> void: mortes[0] += 1)
	s2.iniciar_sangramento(1.0, 30.0)
	for i: int in 10:
		s2.atualizar(1.0)
	_ok(s2.esta_morto() and mortes[0] == 1 and not s2.sangrando(),
		"sangrar até morrer emite morreu uma vez")


func _teste_cura_gradual() -> void:
	print("[cura gradual]")
	var s: Saude = Saude.new(100.0, 20.0)
	_ok(s.aplicar_cura_gradual(45.0, 12.0, "kit_medico") > 0.0,
		"efeito gradual aceito")
	s.atualizar(1.0)
	_ok(s.hp() > 20.0 and s.hp() < 30.0,
		"kit não cura instantâneo total (1s = fração)")
	for i: int in 20:
		s.atualizar(1.0)
	_ok(_aprox(s.hp(), 65.0, 0.5) and s.cura_gradual_restante() == 0.0,
		"total entregue ao longo do tempo")
	# Dano forte interrompe comida, não o curativo de kit.
	var s2: Saude = Saude.new(100.0, 50.0)
	s2.aplicar_cura_gradual(18.0, 45.0, "comida")
	s2.aplicar_cura_gradual(45.0, 12.0, "kit_medico")
	var interrompidos: Array[String] = []
	s2.efeito_interrompido.connect(
		func(fonte: String) -> void: interrompidos.append(fonte))
	s2.aplicar_dano(15.0, "contaminado")
	_ok(interrompidos == ["comida"] and s2.efeitos_ativos().size() == 1,
		"golpe forte interrompe comida, kit continua")
	# Fila cheia recusa sem perder o efeito novo silenciosamente.
	var s3: Saude = Saude.new(100.0, 10.0)
	for i: int in Saude.EFEITOS_GRADUAIS_MAX:
		s3.aplicar_cura_gradual(1.0, 10.0, "comida")
	_ok(s3.aplicar_cura_gradual(1.0, 10.0, "comida") == 0.0,
		"fila de efeitos tem teto")


func _teste_sintomas() -> void:
	print("[sintomas de contaminação]")
	var rad: Radiacao = Radiacao.new()
	var limpo: Dictionary = rad.sintomas()
	_ok(float(limpo["mira_mult"]) == 1.0
		and float(limpo["velocidade_mult"]) == 1.0
		and float(limpo["tosse_intervalo_s"]) == 0.0,
		"limpo não cobra nada")
	rad.definir_nivel(60.0)
	var cont: Dictionary = rad.sintomas()
	_ok(float(cont["mira_mult"]) < 0.9
		and float(cont["velocidade_mult"]) < 1.0
		and float(cont["nausea"]) > 0.4
		and float(cont["tosse_intervalo_s"]) > 0.0,
		"contaminado: mira/ritmo caem, náusea e tosse aparecem")
	rad.definir_nivel(90.0)
	var crit: Dictionary = rad.sintomas()
	_ok(float(crit["mira_mult"]) < float(cont["mira_mult"])
		and float(crit["velocidade_mult"])
			< float(cont["velocidade_mult"]),
		"crítico é pior que contaminado (estágios monotônicos)")
	# Limpeza gradual compete com exposição.
	var rad2: Radiacao = Radiacao.new()
	rad2.definir_nivel(50.0)
	rad2.iniciar_limpeza_gradual(25.0, 10.0)
	for i: int in 10:
		rad2.atualizar(1.0, {"taxa_ambiental": 0.0})
	_ok(rad2.nivel() < 26.0 and rad2.limpeza_gradual_restante() == 0.0,
		"limpeza gradual remove ao longo do tempo")
	_ok(rad2.carga_acumulada() > 0.0, "carga acumulada registra exposição")


func _teste_crafting_e_peso() -> void:
	print("[crafting e peso]")
	var inv: Inventario = Inventario.new()
	_ok(not inv.pode_fabricar("bandagem"), "sem ingredientes não fabrica")
	inv.adicionar("pano", 2)
	inv.adicionar("alcool", 1)
	var r: Dictionary = inv.fabricar("bandagem")
	_ok(bool(r["aceito"]) and inv.quantidade("bandagem") == 2
		and inv.quantidade("pano") == 1
		and inv.quantidade("alcool") == 0,
		"pano+álcool → 2 bandagens, consumindo ingredientes")
	_ok(not bool(inv.fabricar("bandagem")["aceito"])
		and inv.quantidade("pano") == 1,
		"falha não consome ingrediente (atômico)")
	inv.adicionar("kit_incompleto", 1)
	inv.adicionar("alcool", 1)
	_ok(bool(inv.fabricar("kit_medico")["aceito"])
		and inv.quantidade("kit_medico") == 1,
		"kit incompleto+álcool → kit médico")
	_ok(not bool(inv.fabricar("receita_inexistente")["aceito"]),
		"receita desconhecida recusada")
	var receitas: Array = inv.receitas()
	_ok(receitas.size() == 2
		and (receitas[0] as Dictionary).has("pode_fabricar"),
		"receitas() expõe estado pra UI")
	# Peso: limite suave — pegar nunca bloqueia, ritmo cai.
	var inv2: Inventario = Inventario.new()
	_ok(inv2.velocidade_mult_carga() == 1.0 and not inv2.sobrecarregado(),
		"mochila leve não cobra ritmo")
	inv2.adicionar("espingarda")
	inv2.adicionar("agua", 3)
	inv2.adicionar("comida", 4)
	inv2.adicionar("kit_medico", 3)
	inv2.adicionar("alcool", 3)
	inv2.adicionar("pistola")
	inv2.adicionar("documentos", 20)
	_ok(inv2.peso_total_kg() > Inventario.CAPACIDADE_KG
		and inv2.sobrecarregado()
		and inv2.velocidade_mult_carga() < 1.0
		and inv2.velocidade_mult_carga()
			>= Inventario.SOBRECARGA_VELOCIDADE_MIN,
		"sobrecarga derruba ritmo até o piso, sem bloquear coleta")


func _teste_fachada_gradual() -> void:
	print("[fachada: usos graduais distintos]")
	var jog: EstadoJogador = EstadoJogador.new()
	jog.saude.aplicar_dano(80.0, "teste")
	jog.inventario.adicionar("kit_medico", 1)
	var r: Dictionary = jog.usar_kit_medico_gradual()
	_ok(bool(r["aceito"]) and jog.saude.hp() == 20.0,
		"kit gradual não enche na hora")
	for i: int in 15:
		jog.atualizar(1.0, {"taxa_ambiental": 0.0})
	_ok(_aprox(jog.saude.hp(), 65.0, 0.5),
		"kit gradual entrega o total em ~12s")
	# Bandagem estanca sangramento vindo de ataque opt-in.
	var jog2: EstadoJogador = EstadoJogador.new()
	jog2.receber_ataque_contaminado(20.0, true)
	_ok(jog2.saude.sangrando(), "ataque com sangramento abre ferida")
	jog2.inventario.adicionar("bandagem", 1)
	var rb: Dictionary = jog2.usar_bandagem()
	_ok(bool(rb["aceito"]) and bool(rb["estancou_sangramento"])
		and not jog2.saude.sangrando(), "bandagem estanca")
	var jog3: EstadoJogador = EstadoJogador.new()
	jog3.receber_ataque_contaminado(20.0)
	_ok(not jog3.saude.sangrando(),
		"ataque sem opt-in não sangra (gameplay atual intacto)")
	jog3.inventario.adicionar("bandagem", 1)
	_ok(bool(jog3.usar_bandagem()["aceito"]) == false
		or jog3.saude.hp() < jog3.saude.hp_max,
		"bandagem sem ferimento não é desperdiçada à toa")
	var jog4: EstadoJogador = EstadoJogador.new()
	jog4.inventario.adicionar("bandagem", 1)
	_ok(not bool(jog4.usar_bandagem()["aceito"])
		and jog4.inventario.quantidade("bandagem") == 1,
		"inteiro e sem sangrar: recusa e não consome")
	# Comida lenta x água que limpa contaminação leve.
	var jog5: EstadoJogador = EstadoJogador.new()
	jog5.saude.aplicar_dano(50.0, "teste")
	jog5.radiacao.definir_nivel(40.0)
	jog5.inventario.adicionar("agua", 1)
	jog5.beber_agua_gradual()
	for i: int in 25:
		jog5.atualizar(1.0, {"taxa_ambiental": 0.0})
	_ok(jog5.radiacao.nivel() < 35.0 and jog5.saude.hp() > 54.0,
		"água cura pouco e limpa contaminação leve")
	# Multiplicadores combinados: inteiro/limpo/leve = tudo 1.
	var jog6: EstadoJogador = EstadoJogador.new()
	var m: Dictionary = jog6.multiplicadores()
	_ok(float(m["velocidade"]) == 1.0 and float(m["mira"]) == 1.0
		and float(m["tremor"]) == 0.0,
		"multiplicadores neutros sem motivo pra cobrar")
	jog6.saude.aplicar_dano(70.0, "teste")
	jog6.radiacao.definir_nivel(80.0)
	var m2: Dictionary = jog6.multiplicadores()
	_ok(float(m2["velocidade"]) < 0.75 and float(m2["mira"]) < 0.75,
		"ferido+contaminado: velocidade e mira caem juntas")


func _teste_necessidades() -> void:
	print("[necessidades opt-in]")
	var jog: EstadoJogador = EstadoJogador.new()
	for i: int in 60:
		jog.atualizar(60.0, {"taxa_ambiental": 0.0})
	_ok(jog.fome() == 100.0 and jog.sede() == 100.0,
		"desligadas por padrão: nada decai (padrão anterior)")
	jog.ativar_necessidades(true)
	for i: int in 30:
		jog.atualizar(60.0, {"taxa_ambiental": 0.0})
	_ok(jog.sede() < jog.fome() and jog.sede() < 45.0,
		"sede cai mais rápido que fome")
	jog.inventario.adicionar("agua", 1)
	jog.beber_agua()
	_ok(jog.sede() > 85.0, "beber repõe hidratação")


func _teste_dificuldade_monotonica() -> void:
	print("[dificuldade monotônica nos efeitos novos]")
	for eixo: String in ["sangramento", "sintomas", "necessidades"]:
		_ok(Dificuldade.mult(eixo, 0) < 1.0
			and Dificuldade.mult(eixo, 1) == 1.0
			and Dificuldade.mult(eixo, 2) > 1.0,
			"eixo %s: Fácil < Normal=1 < Difícil" % eixo)
	# Sangramento do mesmo golpe: Fácil drena menos, Difícil mais.
	var taxas: Dictionary = {}
	for nivel: int in [0, 1, 2]:
		var jog: EstadoJogador = EstadoJogador.new()
		jog.aplicar_dificuldade(nivel)
		jog.receber_ataque_contaminado(20.0, true)
		taxas[nivel] = jog.saude.taxa_sangramento()
	_ok(float(taxas[0]) < float(taxas[1])
		and float(taxas[1]) < float(taxas[2]),
		"taxa de sangramento escala com a dificuldade")
	# Sintomas no mesmo nível de contaminação.
	var miras: Dictionary = {}
	for nivel: int in [0, 1, 2]:
		var rad: Radiacao = Radiacao.new()
		rad.definir_dificuldade(nivel)
		rad.definir_nivel(60.0)
		miras[nivel] = float(rad.sintomas()["mira_mult"])
	_ok(float(miras[0]) > float(miras[1])
		and float(miras[1]) > float(miras[2])
		and _aprox(float(miras[1]), 0.85),
		"sintomas: Fácil amortece, Normal é a base, Difícil aperta")
	# Cura gradual total escala como a instantânea (eixo cura).
	var totais: Dictionary = {}
	for nivel: int in [0, 2]:
		var jog: EstadoJogador = EstadoJogador.new()
		jog.aplicar_dificuldade(nivel)
		jog.saude.aplicar_dano(90.0, "teste")
		jog.inventario.adicionar("kit_medico", 1)
		totais[nivel] = float(jog.usar_kit_medico_gradual()["cura_total"])
	_ok(float(totais[0]) > 45.0 and float(totais[2]) < 45.0,
		"total gradual escala com o eixo cura")


func _teste_save_compatibilidade() -> void:
	print("[save: antigo legível, novo tolerante]")
	# Save antigo exato (sem nenhum campo da Frente AF).
	var jog: EstadoJogador = EstadoJogador.new()
	var ok_antigo: bool = jog.carregar({"versao": 1,
		"saude": {"hp": 70.0, "hp_max": 100.0},
		"radiacao": {"nivel": 30.0},
		"inventario": {"itens": {"comida": 2}}})
	_ok(ok_antigo and jog.saude.hp() == 70.0
		and not jog.saude.sangrando()
		and not jog.necessidades_ativas()
		and jog.inventario.quantidade("comida") == 2,
		"save antigo carrega com padrões novos zerados")
	# Roundtrip novo preserva sangramento/efeito/necessidades.
	var jog2: EstadoJogador = EstadoJogador.new()
	jog2.ativar_necessidades(true)
	jog2.saude.aplicar_dano(40.0, "teste",
		{"sangramento_taxa": 0.4, "sangramento_s": 20.0})
	jog2.inventario.adicionar("bandagem", 2)
	var salvo: Dictionary = jog2.salvar()
	_ok(int(salvo["versao"]) == 1, "versão do formato continua 1")
	var jog3: EstadoJogador = EstadoJogador.new()
	_ok(jog3.carregar(salvo) and jog3.saude.sangrando()
		and jog3.necessidades_ativas()
		and jog3.inventario.quantidade("bandagem") == 2,
		"roundtrip novo preserva estado da Frente AF")
	# Lixo nos campos novos não crasha nem inventa estado impossível.
	var jog4: EstadoJogador = EstadoJogador.new()
	var ok_lixo: bool = jog4.carregar({"versao": 1,
		"saude": {"hp": "muito", "sangramento_taxa": 999.0,
			"sangramento_restante_s": "sempre",
			"efeitos": [{"restante": "x"}, 42,
				{"restante": 5.0, "taxa": 1.0, "fonte": "comida"}]},
		"radiacao": {"nivel": "alto", "carga": -5.0},
		"inventario": {"itens": {"comida": -3, "agua": 999,
				"kit_medico": "dois"},
			"possui_arma": {"pistola": true},
			"no_pente": {"pistola": 999},
			"equipada": "espingarda",
			"mascara_equipada": true},
		"necessidades": {"ativas": "sim", "fome": 500.0}})
	_ok(ok_lixo and jog4.saude.hp() == 100.0
		and not jog4.saude.sangrando()
		and jog4.saude.efeitos_ativos().size() == 1
		and jog4.inventario.quantidade("comida") == 0
		and jog4.inventario.quantidade("agua") == 3
		and jog4.inventario.municao_no_pente("pistola") == 8
		and jog4.inventario.arma_equipada() == ""
		and not jog4.inventario.mascara_equipada()
		and jog4.fome() == 100.0,
		"tipos errados/valores impossíveis saneados sem crash")
	_ok(not jog4.carregar({"versao": 2}), "versão futura recusada")
	_ok(not jog4.carregar({"versao": "um"}), "versão com tipo errado recusada")


func _teste_extremos() -> void:
	print("[extremos]")
	var s: Saude = Saude.new()
	s.aplicar_dano(NAN, "teste")
	s.curar(INF)
	s.atualizar(NAN)
	s.atualizar(-5.0)
	_ok(s.hp() == 100.0, "NaN/INF/delta negativo não envenenam HP")
	var rad: Radiacao = Radiacao.new()
	rad.definir_nivel(NAN)
	rad.atualizar(-1.0, {"taxa_ambiental": 10.0})
	rad.limpar(NAN)
	_ok(rad.nivel() == 0.0, "NaN/delta negativo não contaminam")
	var inv: Inventario = Inventario.new()
	_ok(inv.adicionar("", 5) == 0 and inv.remover("comida", -1) == 0
		and inv.adicionar("comida", -2) == 0,
		"item vazio/quantidade negativa recusados")
	inv.adicionar("pistola")
	inv.adicionar("municao_9mm", 8)
	inv.recarregar()
	inv.atualizar(NAN)
	_ok(inv.recarregando(), "delta NaN não conclui recarga")
	inv.atualizar(2.0)
	_ok(inv.municao_no_pente() == 8, "recarga conclui com delta válido")



func _teste_interacao_contextual() -> void:
	print("[interação contextual]")
	var inter: Interacao = Interacao.new()
	inter.registrar("item:faca", Vector3(-0.5, 0.0, 1.0),
		{"raio_m": 1.7, "prioridade": 2, "texto": "Pegar faca"})
	inter.registrar("item:garrafa", Vector3(0.5, 0.0, 1.0),
		{"raio_m": 1.7, "prioridade": 2, "texto": "Pegar garrafa"})
	inter.registrar("escombros", Vector3(0.0, 0.0, 0.6),
		{"raio_m": 2.2, "prioridade": 99, "texto": "Empurrar escombros"})
	var frente_esquerda := Vector3(-0.5, 0.0, 1.0).normalized()
	var cand: Dictionary = inter.melhor_candidato(
		Vector3.ZERO, frente_esquerda, "item:")
	_ok(String(cand.get("id", "")) == "item:faca",
		"prefixo impede outra etapa de roubar a interação")
	var frente_direita := Vector3(0.5, 0.0, 1.0).normalized()
	cand = inter.melhor_candidato(Vector3.ZERO, frente_direita, "item:")
	_ok(String(cand.get("id", "")) == "item:garrafa",
		"virar o olhar troca o item mesmo com histerese")
	cand = inter.melhor_candidato(Vector3.ZERO, Vector3(0, 0, -1), "item:")
	_ok(cand.is_empty(), "objeto atrás e fora do alcance de contato não aparece")
	_ok(inter.candidato_atual() == "",
		"perder alcance limpa a identidade do candidato anterior")

	var balcao: Interacao = Interacao.new()
	balcao.registrar("item:balcao", Vector3(0.0, 0.85, 1.4),
		{"raio_m": 1.5, "prioridade": 1, "texto": "Pegar"})
	cand = balcao.melhor_candidato(Vector3.ZERO,
		Vector3(0, 0, 1), "item:")
	_ok(String(cand.get("id", "")) == "item:balcao"
		and _aprox(float(cand.get("distancia", -1.0)), 1.4),
		"alcance horizontal inclui item sobre balcão sem penalizar altura")

	var contato: Interacao = Interacao.new()
	contato.registrar("item:atras", Vector3(0.0, 0.0, -0.3),
		{"raio_m": 1.0, "prioridade": 1, "texto": "Pegar"})
	cand = contato.melhor_candidato(Vector3.ZERO, Vector3(0, 0, 1), "item:")
	_ok(String(cand.get("id", "")) == "item:atras",
		"contato imediato permite pegar objeto praticamente encostado")

	var bloqueado: Interacao = Interacao.new()
	bloqueado.registrar("item:bloqueado", Vector3(0, 0, 0.5),
		{"raio_m": 1.0, "habilitado": false})
	_ok(bloqueado.melhor_candidato(Vector3.ZERO,
		Vector3(0, 0, 1), "item:").is_empty(),
		"interação desabilitada não vira candidata")

	var unico: Interacao = Interacao.new()
	unico.registrar("item:unico", Vector3(0, 0, 0.5),
		{"raio_m": 1.0, "uso_unico": true, "texto": "Pegar"})
	var resultado: Dictionary = unico.interagir("item:unico")
	_ok(bool(resultado.get("aceito", false))
		and not unico.registrado("item:unico"),
		"uso único remove o objeto depois da interação")
	_ok(not bool(unico.interagir("item:unico").get("aceito", false)),
		"objeto removido não pode ser coletado duas vezes")


func _teste_sombras_externas() -> void:
	print("[otimizacao: sombras externas]")
	var raiz := Node3D.new()
	root.add_child(raiz)
	var camera := Camera3D.new()
	raiz.add_child(camera)
	var malha := MeshInstance3D.new()
	malha.mesh = BoxMesh.new()
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	raiz.add_child(malha)
	var otim := Otimizacao.new()
	raiz.add_child(otim)
	otim.definir_sombras_externas(true)
	otim.definir_alvo(camera)
	otim.iniciar(raiz)
	otim._aplicar_nivel(1)
	_ok(malha.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		"modo externo preserva sombras da cena")
	otim.free()
	raiz.free()

	var raiz_padrao := Node3D.new()
	root.add_child(raiz_padrao)
	var camera_padrao := Camera3D.new()
	raiz_padrao.add_child(camera_padrao)
	var detalhe := MeshInstance3D.new()
	detalhe.mesh = BoxMesh.new()
	detalhe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	raiz_padrao.add_child(detalhe)
	var otim_padrao := Otimizacao.new()
	raiz_padrao.add_child(otim_padrao)
	otim_padrao.definir_alvo(camera_padrao)
	otim_padrao.iniciar(raiz_padrao)
	otim_padrao._aplicar_nivel(1)
	_ok(detalhe.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"modo padrão continua aplicando corte de sombras")
	otim_padrao.free()
	raiz_padrao.free()
