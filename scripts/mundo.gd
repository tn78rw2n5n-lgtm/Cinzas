extends Node3D
## Quarteirão da Farolândia destruída (Capítulo 1): casa do Marley no meio do
## quarteirão, vizinhas, rua com escombros/carros queimados/árvores caídas,
## placas das avenidas reais, vão na rua pra ponte de porta, casa da Dona
## Marta e fachada do Mercado Ultra. Limites SÓ físicos (prédio desabado,
## carros empilhados, muros, entulho) — zero parede invisível.
## Eixo: rua corre em X (z entre 2 e 10); casas ao sul (z negativo).

const C := preload("res://scripts/construtor.gd")

var porta: Node3D
var escombros_marta: Node3D
var escombros_spawn: Node3D
var itens: Dictionary = {}  # id -> Node3D (pertences na casa)
var pos_spawn: Vector3 = Vector3(0.0, 0.1, -11.0)
var pos_porta_inicial: Vector3 = Vector3(8.6, 0.0, -2.6)
var pos_vao: Vector3 = Vector3(14.0, 0.0, 6.0)
var pos_marta: Vector3 = Vector3(23.0, 0.0, -5.9)  # varanda, em frente à fachada
var pos_mercado: Vector3 = Vector3(39.0, 0.0, -6.0)

var _rng := RandomNumberGenerator.new()


func montar() -> void:
	_rng.seed = 1612
	_ambiente()
	_chao_e_rua()
	_casa_marley()
	_casas_vizinhas()
	_rua_e_limites()
	_vao()
	_casa_marta()
	_mercado_ultra()
	_placas_e_postes()


func _ambiente() -> void:
	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(0.32, 0.4, 0.52)
	ceu_mat.sky_horizon_color = Color(0.78, 0.66, 0.52)
	ceu_mat.ground_bottom_color = Color(0.16, 0.14, 0.12)
	ceu_mat.ground_horizon_color = Color(0.6, 0.52, 0.44)
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.62, 0.52)
	env.fog_density = 0.008
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.05
	var ambiente := WorldEnvironment.new()
	ambiente.environment = env
	add_child(ambiente)
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	sol.light_color = Color(1.0, 0.85, 0.66)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 70.0
	sol.add_to_group("sol")
	add_child(sol)


func _chao_e_rua() -> void:
	# Base do quarteirão e rua — divididas ao redor do vão (x 12,4..15,6,
	# z 1,2..10,8) pra cratera ser um buraco físico de verdade.
	var terra: Color = Color(0.36, 0.33, 0.29)
	C.caixa(self, "BaseOeste", Vector3(-10.5, -0.55, -2), Vector3(47.0, 1.1, 56), terra)
	C.caixa(self, "BaseLeste", Vector3(38.5, -0.55, -2), Vector3(47.0, 1.1, 56), terra)
	C.caixa(self, "BaseSulVao", Vector3(14, -0.55, -14.4), Vector3(2.0, 1.1, 31.2), terra)
	C.caixa(self, "BaseNorteVao", Vector3(14, -0.55, 18.4), Vector3(2.0, 1.1, 15.2), terra)
	var asfalto: Color = Color(0.17, 0.17, 0.18)
	C.caixa(self, "AsfaltoOeste", Vector3(-10.5, -0.04, 6), Vector3(47.0, 0.12, 8.4), asfalto)
	C.caixa(self, "AsfaltoLeste", Vector3(38.5, -0.04, 6), Vector3(47.0, 0.12, 8.4), asfalto)
	C.caixa(self, "CalcadaSulOeste", Vector3(-10.5, 0.03, 0.4), Vector3(47.0, 0.18, 3.0), Color(0.48, 0.46, 0.42))
	C.caixa(self, "CalcadaSulLeste", Vector3(38.5, 0.03, 0.4), Vector3(47.0, 0.18, 3.0), Color(0.48, 0.46, 0.42))
	C.caixa(self, "CalcadaNorteOeste", Vector3(-10.5, 0.03, 11.6), Vector3(47.0, 0.18, 3.0), Color(0.46, 0.44, 0.4))
	C.caixa(self, "CalcadaNorteLeste", Vector3(38.5, 0.03, 11.6), Vector3(47.0, 0.18, 3.0), Color(0.46, 0.44, 0.4))
	for i: int in 22:
		var px: float = -30.0 + float(i) * 4.2
		if px > 11.5 and px < 16.5:
			continue  # vão na rua
		C.caixa(self, "FaixaRua", Vector3(px, 0.03, 6.0), Vector3(2.0, 0.02, 0.22), Color(0.75, 0.72, 0.6), false)
	# Juntas da calçada e manchas de queimado.
	for i: int in 30:
		C.caixa(self, "Mancha", Vector3(_rng.randf_range(-28, 56), 0.035, _rng.randf_range(2.4, 9.6)),
			Vector3(_rng.randf_range(0.8, 2.6), 0.015, _rng.randf_range(0.6, 1.8)),
			Color(0.08, 0.08, 0.08), false, Vector3(0, _rng.randf_range(0, 180), 0))


func _parede(nome: String, pos: Vector3, tam: Vector3, cor: Color, rot: Vector3 = Vector3.ZERO) -> void:
	C.caixa(self, nome, pos, tam, cor, true, rot)


func _casa_marley() -> void:
	# Casa no MEIO do quarteirão (x=0), frente pra rua (+Z), destruída:
	# telhado desabado pra dentro, paredes rachadas, interior explorável.
	var parede: Color = Color(0.72, 0.62, 0.48)
	var parede_int: Color = Color(0.8, 0.74, 0.64)
	# Paredes laterais e fundo (altura 3,1m), frente com vão de porta/janela.
	_parede("CasaParedeE", Vector3(-4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaParedeD", Vector3(4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaFundo", Vector3(0, 1.55, -15), Vector3(9.3, 3.1, 0.3), parede)
	_parede("CasaFrenteE", Vector3(-3.1, 1.55, -7), Vector3(2.8, 3.1, 0.3), parede)
	_parede("CasaFrenteD", Vector3(3.2, 1.55, -7), Vector3(2.6, 3.1, 0.3), parede)
	_parede("CasaVerga", Vector3(0.1, 2.75, -7), Vector3(3.6, 0.7, 0.3), parede)
	# Janela quebrada na frente (vidro estilhaçado sem colisão fina).
	C.caixa(self, "JanelaQuebrada", Vector3(-3.1, 1.8, -6.82), Vector3(1.4, 1.1, 0.04), Color(0.5, 0.62, 0.68, 0.35), false, Vector3.ZERO, 0.15, 0.3)
	# Divisórias internas com vãos (quarto/cozinha).
	_parede("Divisoria1", Vector3(-1.2, 1.4, -12.6), Vector3(0.22, 2.8, 4.8), parede_int)
	_parede("Divisoria2", Vector3(2.2, 1.4, -11.4), Vector3(4.4, 2.8, 0.22), parede_int)
	# Laje/telhado desabado inclinado sobre a sala (sem atravessar: tem colisão).
	C.caixa(self, "LajeCaida", Vector3(-1.6, 2.5, -9.4), Vector3(5.6, 0.22, 4.2), Color(0.55, 0.36, 0.28), true, Vector3(13, 0, -7))
	C.caixa(self, "TelhaCaida", Vector3(2.8, 0.35, -8.6), Vector3(2.6, 0.16, 2.0), Color(0.6, 0.34, 0.24), true, Vector3(-6, 18, 4))
	# Móveis tombados/quebrados.
	C.caixa(self, "Sofa", Vector3(-2.9, 0.42, -9.2), Vector3(2.1, 0.75, 0.9), Color(0.32, 0.36, 0.42), true, Vector3(0, 12, 3))
	C.caixa(self, "TVQuebrada", Vector3(-2.7, 0.5, -7.7), Vector3(1.25, 0.75, 0.08), Color(0.06, 0.07, 0.09), true, Vector3(72, 8, 0), 0.25, 0.2)
	C.caixa(self, "MesaCozinha", Vector3(3.1, 0.45, -13.4), Vector3(1.5, 0.09, 0.95), Color(0.45, 0.32, 0.2), true, Vector3(0, -9, 5))
	C.caixa(self, "GeladeiraCaida", Vector3(3.9, 0.42, -12.2), Vector3(0.75, 0.8, 1.7), Color(0.7, 0.72, 0.7), true, Vector3(0, 14, 0), 0.4, 0.3)
	C.caixa(self, "Cama", Vector3(-3.1, 0.35, -13.9), Vector3(1.5, 0.55, 2.1), Color(0.5, 0.46, 0.52), true, Vector3(0, 4, -2))
	C.caixa(self, "GuardaRoupa", Vector3(-4.0, 1.05, -11.6), Vector3(0.7, 2.1, 1.6), Color(0.4, 0.28, 0.18), true, Vector3(0, 0, 3))
	# Escombros onde Marley acorda (removidos na sequência de abertura).
	escombros_spawn = Node3D.new()
	escombros_spawn.name = "EscombrosSpawn"
	add_child(escombros_spawn)
	for i: int in 7:
		C.caixa(escombros_spawn, "Pedaco", Vector3(_rng.randf_range(-0.9, 0.9), 0.18 + float(i) * 0.05, -11.0 + _rng.randf_range(-0.7, 0.7)),
			Vector3(_rng.randf_range(0.5, 1.2), 0.32, _rng.randf_range(0.4, 0.9)),
			Color(0.5, 0.47, 0.42).darkened(_rng.randf_range(0, 0.3)), false,
			Vector3(_rng.randf_range(-16, 16), _rng.randf_range(0, 180), _rng.randf_range(-12, 12)))
	# Luz de preenchimento do interior (frestas da laje caída).
	var luz_casa := OmniLight3D.new()
	luz_casa.position = Vector3(0, 2.4, -10.5)
	luz_casa.light_color = Color(1.0, 0.85, 0.66)
	luz_casa.light_energy = 0.85
	luz_casa.omni_range = 9.0
	add_child(luz_casa)
	# Entulho espalhado no interior.
	_entulho(Vector3(0, 0, -10.5), 16, 3.6)
	# Pertences SEM marcador: objetos reais nos cômodos.
	itens["mochila"] = _item_mochila(Vector3(-3.0, 0.72, -13.8))
	itens["faca"] = _item_faca(Vector3(3.0, 0.56, -13.3))
	itens["garrafa"] = _item_garrafa(Vector3(3.55, 0.56, -13.6))
	itens["foto"] = _item_foto(Vector3(-2.4, 0.86, -9.0))


func _item_mochila(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	C.caixa(raiz, "Mochila", Vector3.ZERO, Vector3(0.42, 0.55, 0.26), Color(0.2, 0.3, 0.22), false, Vector3(-12, 20, 0))
	C.caixa(raiz, "BolsoMochila", Vector3(0, -0.08, 0.16), Vector3(0.3, 0.28, 0.08), Color(0.16, 0.24, 0.18), false, Vector3(-12, 20, 0))
	return raiz


func _item_faca(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation_degrees = Vector3(0, 35, 0)
	add_child(raiz)
	C.caixa(raiz, "Lamina", Vector3(0.1, 0, 0), Vector3(0.24, 0.015, 0.045), Color(0.75, 0.78, 0.8), false, Vector3.ZERO, 0.25, 0.85)
	C.cilindro(raiz, "Cabo", Vector3(-0.08, 0, 0), 0.02, 0.02, 0.13, Color(0.16, 0.12, 0.09), false, Vector3(0, 0, 90), 10)
	return raiz


func _item_garrafa(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	C.cilindro(raiz, "Garrafa", Vector3(0, 0.11, 0), 0.045, 0.055, 0.24, Color(0.25, 0.5, 0.65, 0.75), false, Vector3.ZERO, 12, 0.2)
	C.cilindro(raiz, "Tampa", Vector3(0, 0.26, 0), 0.025, 0.025, 0.05, Color(0.15, 0.3, 0.7), false, Vector3.ZERO, 10)
	return raiz


func _item_foto(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation_degrees = Vector3(-68, -14, 0)
	add_child(raiz)
	C.caixa(raiz, "FotoFamilia", Vector3.ZERO, Vector3(0.24, 0.18, 0.012), Color(0.85, 0.8, 0.68), false)
	return raiz


func _entulho(centro: Vector3, quantidade: int, raio: float) -> void:
	for i: int in quantidade:
		var tam: float = _rng.randf_range(0.3, 1.1)
		C.caixa(self, "Entulho", centro + Vector3(_rng.randf_range(-raio, raio), tam * 0.2, _rng.randf_range(-raio * 0.7, raio * 0.7)),
			Vector3(tam, tam * 0.5, tam * 0.75),
			Color(0.45, 0.42, 0.38).darkened(_rng.randf_range(0, 0.4)), true,
			Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-9, 9)))


func _casa_vizinha(x: float, cor: Color, destruida: float) -> void:
	# Casa simples com porta, janelas, telhado; destruida 0..1 inclina/derruba.
	var inclina: float = destruida * 3.5
	C.caixa(self, "CasaVizinha", Vector3(x, 1.6, -11), Vector3(7.6, 3.2, 7.6), cor, true, Vector3(0, 0, inclina))
	C.caixa(self, "Telhado", Vector3(x, 3.55 - destruida * 0.9, -11), Vector3(8.2, 0.35, 8.2),
		Color(0.58, 0.33, 0.24), true, Vector3(destruida * 10.0, 0, inclina * 1.6))
	C.caixa(self, "PortaCasa", Vector3(x - 1.6, 1.05, -7.15), Vector3(0.95, 2.1, 0.08), Color(0.35, 0.22, 0.14), false)
	for lado: float in [-2.4, 1.8]:
		C.caixa(self, "JanelaCasa", Vector3(x + lado, 1.9, -7.16), Vector3(1.15, 1.05, 0.06),
			Color(0.16, 0.2, 0.24) if destruida > 0.4 else Color(0.45, 0.58, 0.64), false, Vector3.ZERO, 0.2, 0.3)
	if destruida > 0.5:
		_entulho(Vector3(x, 0, -6.2), 10, 2.6)


func _casas_vizinhas() -> void:
	_casa_vizinha(-10.5, Color(0.55, 0.65, 0.6), 0.35)
	_casa_vizinha(10.5, Color(0.68, 0.55, 0.42), 0.75)  # porta solta encostada aqui
	_casa_vizinha(-20.0, Color(0.62, 0.5, 0.55), 0.9)
	# Lado norte da rua: fachadas/lojas fechadas e prédio baixo.
	for i: int in 6:
		var x: float = -18.0 + float(i) * 11.0
		var alt: float = _rng.randf_range(4.5, 8.0)
		C.caixa(self, "PredioNorte", Vector3(x, alt * 0.5, 18.5), Vector3(9.5, alt, 7),
			Color(0.52, 0.48, 0.44).darkened(_rng.randf_range(0, 0.25)), true,
			Vector3(0, 0, _rng.randf_range(-1.5, 1.5)))
		for j: int in 4:
			C.caixa(self, "JanelaPredio", Vector3(x - 3.3 + float(j) * 2.2, _rng.randf_range(1.8, alt - 0.8), 14.95),
				Vector3(1.2, 1.3, 0.06), Color(0.14, 0.17, 0.2), false, Vector3.ZERO, 0.2, 0.3)
	# Porta de madeira solta (a futura ponte), encostada na casa vizinha.
	porta = Node3D.new()
	porta.name = "PortaMadeira"
	porta.position = pos_porta_inicial
	porta.rotation_degrees = Vector3(-14, 8, 0)
	add_child(porta)
	C.caixa(porta, "FolhaPorta", Vector3(0, 1.3, 0), Vector3(1.05, 2.6, 0.07), Color(0.42, 0.28, 0.17), false, Vector3.ZERO, 0.85)
	for i: int in 3:
		C.caixa(porta, "TravePorta", Vector3(0, 0.45 + float(i) * 0.85, 0.055), Vector3(0.95, 0.12, 0.03), Color(0.34, 0.21, 0.13), false)
	C.esfera(porta, "Macaneta", Vector3(0.4, 1.25, 0.09), 0.045, Color(0.6, 0.55, 0.4), Vector3.ONE, false, 0.35)


func _carro(pos: Vector3, rot_y: float, cor: Color, queimado: bool) -> void:
	var carro := Node3D.new()
	carro.position = pos
	carro.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(carro)
	var corpo_cor: Color = Color(0.09, 0.09, 0.1) if queimado else cor
	C.caixa(carro, "Carroceria", Vector3(0, 0.55, 0), Vector3(4.1, 0.75, 1.75), corpo_cor, true, Vector3.ZERO, 0.55, 0.45)
	C.caixa(carro, "Cabine", Vector3(-0.15, 1.12, 0), Vector3(2.1, 0.62, 1.6),
		Color(0.07, 0.08, 0.1) if queimado else Color(0.2, 0.28, 0.34), true, Vector3.ZERO, 0.25, 0.4)
	for sx: float in [-1.35, 1.35]:
		for sz: float in [-0.82, 0.82]:
			C.cilindro(carro, "Roda", Vector3(sx, 0.34, sz), 0.34, 0.34, 0.24, Color(0.05, 0.05, 0.05), false, Vector3(90, 0, 0), 16)
	if queimado:
		_entulho(pos + Vector3(0, 0, 1.6), 5, 1.6)


func _arvore_caida(pos: Vector3, rot_y: float) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	arvore.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(arvore)
	C.cilindro(arvore, "TroncoCaido", Vector3(0, 0.32, 0), 0.16, 0.26, 5.2, Color(0.3, 0.21, 0.14), true, Vector3(0, 0, 88), 10)
	for i: int in 4:
		C.esfera(arvore, "CopaSeca", Vector3(2.4 + _rng.randf_range(-0.7, 0.9), 0.7 + _rng.randf_range(0, 0.6), _rng.randf_range(-0.9, 0.9)),
			_rng.randf_range(0.8, 1.25), Color(0.3, 0.34, 0.18).darkened(_rng.randf_range(0, 0.3)), Vector3(1, 0.75, 1), true)


func _arvore_em_pe(pos: Vector3, viva: bool) -> void:
	C.cilindro(self, "Tronco", pos + Vector3(0, 1.7, 0), 0.14, 0.24, 3.4, Color(0.32, 0.23, 0.15), true, Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3)), 10)
	var cor_copa: Color = Color(0.2, 0.38, 0.16) if viva else Color(0.36, 0.32, 0.18)
	for i: int in 3:
		C.esfera(self, "Copa", pos + Vector3(_rng.randf_range(-0.8, 0.8), 3.9 + float(i) * 0.55, _rng.randf_range(-0.8, 0.8)),
			_rng.randf_range(1.1, 1.6), cor_copa.darkened(_rng.randf_range(0, 0.25)), Vector3(1, 0.8, 1), false)


func _rua_e_limites() -> void:
	_carro(Vector3(-7, 0, 4.2), 14.0, Color(0.5, 0.16, 0.14), true)
	_carro(Vector3(4.5, 0, 8.6), -96.0, Color(0.2, 0.3, 0.45), true)
	_carro(Vector3(19.5, 0, 3.4), 172.0, Color(0.6, 0.6, 0.58), false)
	_carro(Vector3(30, 0, 8.8), 38.0, Color(0.14, 0.2, 0.18), true)
	_arvore_caida(Vector3(-3.5, 0, 1.2), 24.0)
	_arvore_caida(Vector3(26.5, 0, 1.0), -38.0)
	_arvore_em_pe(Vector3(-6.2, 0, -4.6), false)
	_arvore_em_pe(Vector3(17.8, 0, -4.8), true)
	_arvore_em_pe(Vector3(34.5, 0, -3.4), false)
	_entulho(Vector3(-12, 0, 6), 12, 2.4)
	_entulho(Vector3(21, 0, 7.5), 9, 2.0)
	_entulho(Vector3(35, 0, 5), 10, 2.2)
	# LIMITE OESTE: prédio desabado soterrando a rua (físico, visível).
	C.caixa(self, "PredioDesabadoOeste", Vector3(-17.5, 2.2, 6), Vector3(6.5, 4.4, 11), Color(0.42, 0.39, 0.36), true, Vector3(4, 9, -6))
	_entulho(Vector3(-15.5, 0, 6), 16, 2.8)
	# LIMITE LESTE depois do mercado: carros empilhados + entulho.
	_carro(Vector3(47, 0, 4.5), 88.0, Color(0.3, 0.3, 0.32), true)
	_carro(Vector3(47.4, 1.15, 7.6), 96.0, Color(0.4, 0.2, 0.16), true)
	_entulho(Vector3(46.5, 0, 6), 14, 2.6)
	# LIMITE SUL: muros dos quintais atrás das casas.
	C.caixa(self, "MuroSul", Vector3(8, 1.1, -16.6), Vector3(74, 2.2, 0.35), Color(0.58, 0.52, 0.44), true)
	# Beco entre casa do Marley e vizinha oeste bloqueado por laje caída.
	C.caixa(self, "LajeBeco", Vector3(-6.4, 1.0, -8.5), Vector3(2.6, 2.0, 3.4), Color(0.5, 0.45, 0.4), true, Vector3(8, 14, -10))
	# Pessoa caída na calçada (narrativa ambiental, coberta).
	var corpo := Node3D.new()
	corpo.position = Vector3(6.8, 0.16, 0.6)
	corpo.rotation_degrees = Vector3(0, 38, 0)
	add_child(corpo)
	C.capsula(corpo, "CorpoCoberto", Vector3.ZERO, 0.24, 1.65, Color(0.4, 0.38, 0.36), Vector3(0, 0, 90))


func _vao() -> void:
	# Vão/vala na rua: cratera real (fundo 1,7m abaixo), bordas quebradas.
	# Sem a porta-ponte não atravessa; cair lá dentro tem rampa de entulho
	# pra voltar (sem travar o jogador).
	C.caixa(self, "FundoVala", Vector3(14, -1.85, 6), Vector3(2.4, 0.3, 9.6), Color(0.22, 0.19, 0.16))
	C.caixa(self, "ParedeValaOeste", Vector3(12.9, -0.85, 6), Vector3(0.25, 1.9, 9.6), Color(0.3, 0.26, 0.21))
	C.caixa(self, "ParedeValaLeste", Vector3(15.1, -0.85, 6), Vector3(0.25, 1.9, 9.6), Color(0.3, 0.26, 0.21))
	# Tampa visual do asfalto sobre a vala removida: bordas rachadas.
	for lado: float in [-1.0, 1.0]:
		C.caixa(self, "BordaVala", Vector3(14.0 + lado * 1.18, 0.02, 6), Vector3(0.5, 0.16, 9.6), Color(0.2, 0.19, 0.18), true, Vector3(0, 0, lado * 7.0))
	# Rampa de entulho dentro da vala (saída se cair) no canto sul.
	C.caixa(self, "RampaVala", Vector3(13.2, -0.95, 2.2), Vector3(1.7, 0.25, 2.4), Color(0.4, 0.36, 0.31), true, Vector3(-32, 0, 0))
	# Água suja no fundo.
	C.caixa(self, "AguaVala", Vector3(14.3, -1.66, 7.2), Vector3(2.2, 0.06, 4.6), Color(0.16, 0.24, 0.24, 0.85), false, Vector3.ZERO, 0.12, 0.1)


func _casa_marta() -> void:
	# Casa da Dona Marta (x=23), parcialmente desabada; ela está presa sob
	# uma viga/escombros na varanda — resgate em cutscene simples.
	_casa_vizinha(23.0, Color(0.7, 0.6, 0.5), 0.55)
	escombros_marta = Node3D.new()
	escombros_marta.name = "EscombrosMarta"
	escombros_marta.position = pos_marta
	add_child(escombros_marta)
	C.caixa(escombros_marta, "Viga", Vector3(0, 0.55, 0.3), Vector3(3.0, 0.24, 0.3), Color(0.36, 0.24, 0.15), true, Vector3(0, -16, 9))
	for i: int in 8:
		var tam: float = _rng.randf_range(0.35, 0.85)
		C.caixa(escombros_marta, "Pedaco", Vector3(_rng.randf_range(-1.2, 1.2), tam * 0.24, _rng.randf_range(-0.5, 0.9)),
			Vector3(tam, tam * 0.55, tam * 0.8), Color(0.52, 0.46, 0.4).darkened(_rng.randf_range(0, 0.3)), true,
			Vector3(_rng.randf_range(-14, 14), _rng.randf_range(0, 180), _rng.randf_range(-10, 10)))
	_arvore_em_pe(Vector3(27.6, 0, -5.2), true)


func _mercado_ultra() -> void:
	# Fachada do Mercado Ultra (primeiro grande destino): letreiro, vitrines
	# quebradas, porta de enrolar torta, carrinhos tombados.
	var fachada: Color = Color(0.62, 0.58, 0.52)
	C.caixa(self, "MercadoParedeE", Vector3(34.2, 2.4, -11), Vector3(0.4, 4.8, 10), fachada)
	C.caixa(self, "MercadoParedeD", Vector3(43.8, 2.4, -11), Vector3(0.4, 4.8, 10), fachada)
	C.caixa(self, "MercadoFundo", Vector3(39, 2.4, -16), Vector3(10, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoFrenteE", Vector3(35.4, 2.4, -6), Vector3(2.8, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoFrenteD", Vector3(42.6, 2.4, -6), Vector3(2.8, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoVerga", Vector3(39, 4.1, -6), Vector3(4.6, 1.4, 0.4), fachada)
	C.caixa(self, "MercadoTelhado", Vector3(39, 5.0, -11), Vector3(10.4, 0.3, 10.6), Color(0.4, 0.38, 0.36), true, Vector3(2.5, 0, -1.5))
	# Letreiro grande.
	C.placa(self, "MERCADO ULTRA", Vector3(39, 4.15, -5.72), 0.0, 150, Color(1.0, 0.85, 0.3), Color(0.62, 0.14, 0.12))
	# Vitrines quebradas e porta de enrolar meio aberta/torta.
	for lado: float in [-1.0, 1.0]:
		C.caixa(self, "Vitrine", Vector3(39.0 + lado * 3.55, 1.5, -5.78), Vector3(2.4, 2.6, 0.06), Color(0.45, 0.58, 0.62, 0.32), false, Vector3.ZERO, 0.15, 0.3)
	C.caixa(self, "PortaEnrolar", Vector3(39, 2.55, -5.85), Vector3(4.3, 1.7, 0.09), Color(0.55, 0.57, 0.6), true, Vector3(0, 0, 2.5), 0.45, 0.6)
	# Interior escuro visível: prateleiras tombadas.
	for i: int in 3:
		C.caixa(self, "Prateleira", Vector3(36.6 + float(i) * 2.4, 0.8, -10.5), Vector3(1.9, 1.6, 0.5),
			Color(0.42, 0.4, 0.38), true, Vector3(_rng.randf_range(-7, 7), _rng.randf_range(-12, 12), _rng.randf_range(-5, 5)))
	var luz_mercado := OmniLight3D.new()
	luz_mercado.position = Vector3(39, 3.6, -10.5)
	luz_mercado.light_color = Color(0.9, 0.92, 0.95)
	luz_mercado.light_energy = 0.7
	luz_mercado.omni_range = 11.0
	add_child(luz_mercado)
	# Carrinhos de mercado tombados na calçada.
	for i: int in 2:
		var cx: float = 36.8 + float(i) * 4.4
		C.caixa(self, "Carrinho", Vector3(cx, 0.42, -3.6), Vector3(0.95, 0.7, 0.6), Color(0.6, 0.62, 0.65), true,
			Vector3(0, _rng.randf_range(0, 180), 78), 0.4, 0.7)


func _placas_e_postes() -> void:
	# Placas das avenidas reais da Farolândia + postes tortos com fios caídos.
	C.cilindro(self, "PostePlaca", Vector3(-5.6, 1.5, 1.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "Av. Josino José de Almeida", Vector3(-5.6, 2.85, 1.6), 0.0, 72)
	C.cilindro(self, "PostePlaca2", Vector3(18.6, 1.5, 10.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 6), 8, 0.5)
	C.placa(self, "Av. Murilo Dantas", Vector3(18.6, 2.8, 10.6), 180.0, 80)
	for px: float in [-12.0, 2.0, 24.0, 38.0]:
		C.cilindro(self, "Poste", Vector3(px, 3.1, 11.2), 0.09, 0.12, 6.2, Color(0.42, 0.4, 0.38), true,
			Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-6, 6)), 10)
		C.caixa(self, "BracoPoste", Vector3(px + 0.7, 6.0, 10.6), Vector3(1.6, 0.09, 0.09), Color(0.35, 0.35, 0.36), false)
