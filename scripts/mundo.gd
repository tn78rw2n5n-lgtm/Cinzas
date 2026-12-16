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
var _tempo: float = 0.0
var _copas: Array = []       # copas que balançam com o vento
var _passaros: Array = []    # pássaros circulando longe
var _fogo_luz: OmniLight3D
var _agua_mat: StandardMaterial3D
var radio: Node3D
var _env: Environment
var _ceu_mat: ProceduralSkyMaterial
var _sol: DirectionalLight3D
var era_antes: bool = false


func montar() -> void:
	_rng.seed = 1612
	_ambiente()
	_chao_e_rua()
	_canais()
	_casa_marley()
	_casas_vizinhas()
	_rua_e_limites()
	_vao()
	_casa_marta()
	_mercado_ultra()
	_placas_e_postes()
	_planta_bairro()
	_vegetacao()
	_vida_ambiente()
	_era_antes_props()
	_radio_escombros()
	_aplicar_lod()


func _process(delta: float) -> void:
	_tempo += delta
	if era_antes:
		var vent: Node3D = get_node_or_null("VentiladorTeto") as Node3D
		if vent != null:
			vent.rotation.y += delta * 7.0
	# Vento nas copas (dessincronizado por índice).
	for i: int in _copas.size():
		var copa := _copas[i] as Node3D
		if copa != null:
			copa.rotation.z = 0.02 * sin(_tempo * 0.9 + float(i) * 1.7)
			copa.rotation.x = 0.015 * sin(_tempo * 0.7 + float(i) * 2.3)
	# Água dos canais escorrendo devagar (offset da textura procedural).
	if _agua_mat != null:
		_agua_mat.uv1_offset.x = _tempo * 0.015
	# Fogo do carro queimado tremulando.
	if _fogo_luz != null:
		_fogo_luz.light_energy = 1.5 + 0.55 * sin(_tempo * 11.0) + 0.3 * sin(_tempo * 23.7)
	# Pássaros longe, em círculo lento sobre o bairro.
	for i: int in _passaros.size():
		var ave := _passaros[i] as Node3D
		if ave != null:
			var ang: float = _tempo * 0.05 + float(i) * 2.1
			ave.position = Vector3(14.0 + cos(ang) * 42.0, 26.0 + sin(_tempo * 0.4 + float(i)) * 2.0, -2.0 + sin(ang) * 30.0)
			ave.rotation.y = -ang
			var asa_e := ave.get_child(0) as Node3D
			var asa_d := ave.get_child(1) as Node3D
			var bater: float = 0.55 * sin(_tempo * 6.0 + float(i) * 1.3)
			asa_e.rotation.z = bater
			asa_d.rotation.z = -bater


func _ambiente() -> void:
	_ceu_mat = ProceduralSkyMaterial.new()
	var ceu_mat: ProceduralSkyMaterial = _ceu_mat
	ceu_mat.sky_top_color = Color(0.32, 0.4, 0.52)
	ceu_mat.sky_horizon_color = Color(0.78, 0.66, 0.52)
	ceu_mat.ground_bottom_color = Color(0.16, 0.14, 0.12)
	ceu_mat.ground_horizon_color = Color(0.6, 0.52, 0.44)
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	_env = Environment.new()
	var env: Environment = _env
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
	_sol = DirectionalLight3D.new()
	var sol: DirectionalLight3D = _sol
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	sol.light_color = Color(1.0, 0.85, 0.66)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 70.0
	sol.add_to_group("sol")
	add_child(sol)


func _base(x0: float, x1: float, z0: float, z1: float, cor: Color) -> void:
	C.caixa(self, "Base", Vector3((x0 + x1) * 0.5, -0.55, (z0 + z1) * 0.5),
		Vector3(x1 - x0, 1.1, z1 - z0), cor, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.35)


func _chao_e_rua() -> void:
	# Planta da Farolândia (reconhecível, sem copiar literalmente):
	# Av. Josino José de Almeida corre em X (rua principal do Capítulo 1);
	# Canal 3 (Av. Caçula Barreto) corta a oeste, Canal 4 (Josino/Adel
	# Nunes) ao norte, Canal 5 (Av. Dr. José Tomaz D'Ávila Nabuco) ao sul —
	# os três canais reais do Conjunto Augusto Franco. A base é segmentada
	# ao redor dos canais e do vão pra todos serem buracos físicos reais.
	var terra: Color = Color(0.38, 0.35, 0.3)
	C.caixa(self, "ChaoDistante", Vector3(14, -0.72, -1), Vector3(340, 0.2, 260), Color(0.36, 0.34, 0.3), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.25)
	# Oeste do Canal 3 (outro lado, inalcançável nesta área).
	_base(-40, -30, -40, 38, terra)
	# Faixas entre canais, divididas pelo vão da rua (x 13..15).
	for faixa: Array in [[-40.0, -25.5], [-21.5, 24.0], [28.0, 38.0]]:
		_base(-26, 13, faixa[0], faixa[1], terra)
		_base(15, 68, faixa[0], faixa[1], terra)
	_base(13, 15, -40, -25.5, terra)
	_base(13, 15, -21.5, 1.2, terra)
	_base(13, 15, 10.8, 24, terra)
	_base(13, 15, 28, 38, terra)
	# Asfalto rachado da Josino + calçadas com meio-fio.
	var asfalto: Color = Color(0.18, 0.18, 0.19)
	for trecho: Array in [[-40.0, -30.0], [-26.0, 13.0], [15.0, 68.0]]:
		var cx: float = (trecho[0] + trecho[1]) * 0.5
		var larg: float = trecho[1] - trecho[0]
		C.caixa(self, "AsfaltoJosino", Vector3(cx, -0.04, 6), Vector3(larg, 0.12, 8.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.8)
		C.caixa(self, "CalcadaSul", Vector3(cx, 0.03, 0.4), Vector3(larg, 0.18, 3.0), Color(0.5, 0.48, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.5)
		C.caixa(self, "CalcadaNorte", Vector3(cx, 0.03, 11.6), Vector3(larg, 0.18, 3.0), Color(0.48, 0.46, 0.42), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.5)
		C.caixa(self, "MeioFioSul", Vector3(cx, 0.09, 1.85), Vector3(larg, 0.2, 0.22), Color(0.62, 0.6, 0.56))
		C.caixa(self, "MeioFioNorte", Vector3(cx, 0.09, 10.15), Vector3(larg, 0.2, 0.22), Color(0.62, 0.6, 0.56))
	# Av. Murilo Dantas: avenida larga a leste, cruzando a Josino.
	C.caixa(self, "AsfaltoMurilo", Vector3(59, -0.04, 1.2), Vector3(8.4, 0.12, 45.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.8)
	C.caixa(self, "CanteiroMurilo", Vector3(59, 0.1, 1.2), Vector3(1.1, 0.24, 45.4), Color(0.34, 0.4, 0.24), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.4)
	# Avenidas dos canais (Caçula Barreto / Adel Nunes / José Tomaz) com
	# ciclovia — marca registrada dos canais do Augusto Franco.
	C.caixa(self, "AvCaculaBarreto", Vector3(-24.4, -0.03, -2), Vector3(3.2, 0.12, 62), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.8)
	C.caixa(self, "AvAdelNunes", Vector3(20, -0.03, 22.4), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.8)
	C.caixa(self, "AvJoseTomaz", Vector3(20, -0.03, -19.9), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.8)
	for cic: Array in [[20.0, 20.55, 92.0, 0.0], [20.0, -18.05, 92.0, 0.0]]:
		C.caixa(self, "Ciclovia", Vector3(cic[0], 0.035, cic[1]), Vector3(cic[2], 0.03, 1.1), Color(0.5, 0.2, 0.16), false)
	C.caixa(self, "CicloviaCanal3", Vector3(-22.55, 0.035, -2), Vector3(1.1, 0.03, 62), Color(0.5, 0.2, 0.16), false)
	# Faixas desbotadas da Josino e da Murilo.
	for i: int in 24:
		var px: float = -34.0 + float(i) * 4.2
		if (px > 11.5 and px < 16.5) or (px > -31.0 and px < -25.0):
			continue
		C.caixa(self, "FaixaRua", Vector3(px, 0.03, 6.0), Vector3(2.0, 0.02, 0.22), Color(0.72, 0.69, 0.57), false)
	for i: int in 10:
		C.caixa(self, "FaixaMurilo", Vector3(59, 0.03, -19.0 + float(i) * 4.2), Vector3(0.22, 0.02, 2.0), Color(0.72, 0.69, 0.57), false)
	# Juntas da calçada, manchas de queimado e rachaduras.
	for i: int in 34:
		C.caixa(self, "Mancha", Vector3(_rng.randf_range(-24, 64), 0.035, _rng.randf_range(2.4, 9.6)),
			Vector3(_rng.randf_range(0.8, 2.6), 0.015, _rng.randf_range(0.6, 1.8)),
			Color(0.08, 0.08, 0.08), false, Vector3(0, _rng.randf_range(0, 180), 0))
	for i: int in 26:
		C.caixa(self, "Rachadura", Vector3(_rng.randf_range(-24, 64), 0.032, _rng.randf_range(2.2, 9.8)),
			Vector3(_rng.randf_range(1.2, 3.4), 0.012, 0.07), Color(0.05, 0.05, 0.05), false,
			Vector3(0, _rng.randf_range(0, 180), 0))
	for i: int in 40:
		var jx: float = -24.0 + float(i) * 2.2
		C.caixa(self, "JuntaCalcada", Vector3(jx, 0.125, 0.4), Vector3(0.06, 0.012, 2.9), Color(0.3, 0.29, 0.26), false)
		C.caixa(self, "JuntaCalcadaN", Vector3(jx, 0.125, 11.6), Vector3(0.06, 0.012, 2.9), Color(0.3, 0.29, 0.26), false)


func _parede(nome: String, pos: Vector3, tam: Vector3, cor: Color, rot: Vector3 = Vector3.ZERO) -> void:
	# Parede com textura procedural (reboco sujo) — sem asset binário.
	C.caixa(self, nome, pos, tam, cor, true, rot, 0.95, 0.0, 0.0, 0.12)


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
	C.caixa(self, "Sofa", Vector3(-2.9, 0.42, -9.2), Vector3(2.1, 0.75, 0.9), Color(0.32, 0.36, 0.42), true, Vector3(0, 12, 3), 0.98, 0.0, 0.0, 0.8)
	C.caixa(self, "TVQuebrada", Vector3(-2.7, 0.5, -7.7), Vector3(1.25, 0.75, 0.08), Color(0.06, 0.07, 0.09), true, Vector3(72, 8, 0), 0.25, 0.2)
	C.caixa(self, "MesaCozinha", Vector3(3.1, 0.45, -13.4), Vector3(1.5, 0.09, 0.95), Color(0.45, 0.32, 0.2), true, Vector3(0, -9, 5), 0.85, 0.0, 0.0, 0.45)
	C.caixa(self, "GeladeiraCaida", Vector3(3.9, 0.42, -12.2), Vector3(0.75, 0.8, 1.7), Color(0.7, 0.72, 0.7), true, Vector3(0, 14, 0), 0.4, 0.3)
	C.caixa(self, "Cama", Vector3(-3.1, 0.35, -13.9), Vector3(1.5, 0.55, 2.1), Color(0.5, 0.46, 0.52), true, Vector3(0, 4, -2), 0.98, 0.0, 0.0, 0.7)
	C.caixa(self, "GuardaRoupa", Vector3(-4.0, 1.05, -11.6), Vector3(0.7, 2.1, 1.6), Color(0.4, 0.28, 0.18), true, Vector3(0, 0, 3), 0.85, 0.0, 0.0, 0.45)
	# Escombros onde Marley acorda (removidos na sequência de abertura).
	escombros_spawn = Node3D.new()
	escombros_spawn.name = "EscombrosSpawn"
	add_child(escombros_spawn)
	for i: int in 7:
		C.caixa(escombros_spawn, "Pedaco", Vector3(_rng.randf_range(-0.9, 0.9), 0.18 + float(i) * 0.05, -11.0 + _rng.randf_range(-0.7, 0.7)),
			Vector3(_rng.randf_range(0.5, 1.2), 0.32, _rng.randf_range(0.4, 0.9)),
			Color(0.5, 0.47, 0.42).darkened(_rng.randf_range(0, 0.3)), false,
			Vector3(_rng.randf_range(-16, 16), _rng.randf_range(0, 180), _rng.randf_range(-12, 12)))
	_decoracao_casa()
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
	# LIMITE SUL: muros dos quintais atrás das casas, com abertura no beco
	# da Rua Agenor Machado (x 29,5..33,5) que desce pro Canal 5.
	C.caixa(self, "MuroSulOeste", Vector3(-0.5, 1.1, -16.6), Vector3(60, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.45)
	C.caixa(self, "MuroSulLeste", Vector3(50, 1.1, -16.6), Vector3(33, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.45)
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
	C.cilindro(self, "PostePlaca2", Vector3(54.2, 1.5, 10.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 6), 8, 0.5)
	C.placa(self, "Av. Murilo Dantas", Vector3(54.2, 2.8, 10.6), 180.0, 80)
	C.cilindro(self, "PostePlaca3", Vector3(-22.2, 1.5, 1.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "Av. Caçula Barreto · Canal 3", Vector3(-22.2, 2.85, 1.6), 0.0, 64)
	C.cilindro(self, "PostePlaca4", Vector3(31.5, 1.5, -18.2), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, -5), 8, 0.5)
	C.placa(self, "Canal 5", Vector3(31.5, 2.8, -18.2), 180.0, 88)
	C.cilindro(self, "PostePlaca5", Vector3(4.0, 1.5, 20.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "Canal 4", Vector3(4.0, 2.8, 20.6), 180.0, 88)
	for px: float in [-12.0, 2.0, 24.0, 38.0]:
		C.cilindro(self, "Poste", Vector3(px, 3.1, 11.2), 0.09, 0.12, 6.2, Color(0.42, 0.4, 0.38), true,
			Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-6, 6)), 10)
		C.caixa(self, "BracoPoste", Vector3(px + 0.7, 6.0, 10.6), Vector3(1.6, 0.09, 0.09), Color(0.35, 0.35, 0.36), false)


# ================================================================ CANAIS
## Canais 3, 4 e 5 do Conjunto Augusto Franco: leito fundo com água suja,
## taludes de concreto, mureta/ciclovia nas margens, pontes (uma quebrada
## bloqueando, uma íntegra longe) e a caçamba como travessia-puzzle do
## Canal 5. Cair dentro tem rampa de entulho pra sair — sem travar.
func _canais() -> void:
	_agua_mat = StandardMaterial3D.new()
	_agua_mat.albedo_color = Color(0.16, 0.26, 0.24, 0.88)
	_agua_mat.albedo_texture = C.textura_ruido(0.9, 0.3)
	_agua_mat.uv1_scale = Vector3(6.0, 1.5, 1.0)
	_agua_mat.roughness = 0.18
	_agua_mat.metallic = 0.35
	_agua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Canal 5 (sul, horizontal z -25,5..-21,5) e Canal 4 (norte, z 24..28).
	_canal_horizontal(-23.5, "Canal5")
	_canal_horizontal(26.0, "Canal4")
	# Canal 3 (oeste, vertical x -30..-26).
	_canal_vertical(-28.0, "Canal3")
	_pontes_e_cacamba()
	_lixo_nos_canais()


func _canal_horizontal(zc: float, nome: String) -> void:
	var concreto: Color = Color(0.52, 0.5, 0.46)
	C.caixa(self, nome + "Leito", Vector3(14, -2.15, zc), Vector3(108, 0.3, 4.4), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.5)
	var agua := MeshInstance3D.new()
	agua.name = nome + "Agua"
	var malha_agua := BoxMesh.new()
	malha_agua.size = Vector3(108, 0.08, 3.1)
	agua.mesh = malha_agua
	agua.material_override = _agua_mat
	agua.position = Vector3(14, -1.78, zc)
	add_child(agua)
	for lado: float in [-1.0, 1.0]:
		# Talude inclinado em trechos (aberturas nas rampas/travessias pra
		# não bloquear a saída) + mureta de proteção quebrada em trechos.
		for seg: int in 20:
			var sx: float = -37.0 + float(seg) * 5.4
			if absf(sx + 8.0) < 3.4 or absf(sx - 38.0) < 3.4 or absf(sx - 31.5) < 3.4 or absf(sx - 59.0) < 5.0:
				continue
			C.caixa(self, nome + "Talude", Vector3(sx, -1.0, zc + lado * 1.95), Vector3(5.4, 0.28, 1.7), concreto, true, Vector3(lado * 38.0, 0, 0), 0.95, 0.0, 0.0, 0.45)
		for i: int in 18:
			var mx: float = -36.0 + float(i) * 5.6
			if _rng.randf() < 0.22:
				continue  # trecho de mureta derrubado pela explosão
			if absf(mx - 31.5) < 3.2 or absf(mx - 59.0) < 4.6 or absf(mx + 8.0) < 2.6 or absf(mx - 38.0) < 2.6:
				continue  # abertura nas travessias (caçamba/pontes)
			C.caixa(self, nome + "Mureta", Vector3(mx, 0.32, zc + lado * 2.25), Vector3(5.2, 0.64, 0.22), concreto.darkened(0.08), true, Vector3(0, 0, _rng.randf_range(-2, 2)), 0.95, 0.0, 0.0, 0.45)
	# Rampas de entulho pra sair se cair (duas por canal).
	for rx: float in [-8.0, 38.0]:
		C.caixa(self, nome + "RampaSaida", Vector3(rx, -0.66, zc + 0.3), Vector3(2.4, 0.25, 7.2), Color(0.42, 0.38, 0.33), true, Vector3(15, 0, 0))


func _canal_vertical(xc: float, nome: String) -> void:
	var concreto: Color = Color(0.52, 0.5, 0.46)
	C.caixa(self, nome + "Leito", Vector3(xc, -2.15, -1), Vector3(4.4, 0.3, 78), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.5)
	var agua := MeshInstance3D.new()
	agua.name = nome + "Agua"
	var malha_agua := BoxMesh.new()
	malha_agua.size = Vector3(3.1, 0.08, 78)
	agua.mesh = malha_agua
	agua.material_override = _agua_mat
	agua.position = Vector3(xc, -1.78, -1)
	add_child(agua)
	for lado: float in [-1.0, 1.0]:
		C.caixa(self, nome + "Talude", Vector3(xc + lado * 1.95, -1.0, -1), Vector3(1.7, 0.28, 78), concreto, true, Vector3(0, 0, -lado * 38.0), 0.95, 0.0, 0.0, 0.45)
		for i: int in 13:
			var mz: float = -34.0 + float(i) * 5.6
			if _rng.randf() < 0.22 or absf(mz - 6.0) < 4.6:
				continue  # abertura na ponte da Josino
			C.caixa(self, nome + "Mureta", Vector3(xc + lado * 2.25, 0.32, mz), Vector3(0.22, 0.64, 5.2), concreto.darkened(0.08), true, Vector3(_rng.randf_range(-2, 2), 0, 0), 0.95, 0.0, 0.0, 0.45)
	C.caixa(self, nome + "RampaSaida", Vector3(xc + 0.4, -1.0, 14.0), Vector3(4.6, 0.25, 2.4), Color(0.42, 0.38, 0.33), true, Vector3(0, 0, 23))


func _pontes_e_cacamba() -> void:
	var concreto: Color = Color(0.55, 0.53, 0.49)
	# Ponte do Canal 3 na Josino: QUEBRADA no meio — bloqueio físico do oeste.
	C.caixa(self, "PonteCanal3Oeste", Vector3(-31.6, -0.06, 6), Vector3(3.4, 0.35, 8.4), concreto, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.45)
	C.caixa(self, "PonteCanal3Caida", Vector3(-28.2, -1.25, 6), Vector3(4.6, 0.32, 7.6), concreto.darkened(0.15), true, Vector3(0, 4, -13), 0.95, 0.0, 0.0, 0.45)
	_entulho(Vector3(-28, -1.6, 6), 10, 1.8)
	# Ponte do Canal 4 na Murilo: íntegra, mas o norte está soterrado.
	C.caixa(self, "PonteCanal4", Vector3(59, -0.06, 26), Vector3(8.4, 0.35, 5.2), concreto, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.45)
	C.caixa(self, "PredioDesabadoNorte", Vector3(59, 2.4, 32.5), Vector3(11, 4.8, 6), Color(0.44, 0.41, 0.38), true, Vector3(-5, 7, 4), 0.95, 0.0, 0.0, 0.45)
	_entulho(Vector3(59, 0, 29.6), 14, 2.6)
	# Ponte do Canal 5 na Murilo: quebrada (sul fechado por ali).
	C.caixa(self, "PonteCanal5Caida", Vector3(59, -1.3, -23.5), Vector3(7.6, 0.32, 4.8), concreto.darkened(0.15), true, Vector3(11, -3, 0), 0.95, 0.0, 0.0, 0.45)
	# CAÇAMBA atravessada no Canal 5 (beco da Agenor Machado): a travessia
	# opcional pra Praça Acrísio Garcez. Tampa de entulho nivelada por cima.
	var cacamba := Node3D.new()
	cacamba.name = "CacambaCanal5"
	cacamba.position = Vector3(31.5, 0, -23.5)
	add_child(cacamba)
	C.caixa(cacamba, "CacambaCorpo", Vector3(0, -0.85, 0), Vector3(2.3, 1.5, 5.6), Color(0.62, 0.42, 0.14), true, Vector3.ZERO, 0.6, 0.55, 0.0, 0.6)
	C.caixa(cacamba, "CacambaTampaEntulho", Vector3(0, -0.04, 0), Vector3(2.15, 0.14, 5.7), Color(0.45, 0.41, 0.36), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.5)
	for lado: float in [-1.0, 1.0]:
		C.caixa(cacamba, "CacambaBorda", Vector3(lado * 1.12, 0.16, 0), Vector3(0.1, 0.42, 5.6), Color(0.55, 0.36, 0.12), true, Vector3.ZERO, 0.6, 0.55)
	# Rampinhas de terra nas duas margens da caçamba.
	C.caixa(self, "RampaCacambaNorte", Vector3(31.5, -0.16, -20.7), Vector3(2.2, 0.3, 1.4), Color(0.44, 0.4, 0.35), true, Vector3(9, 0, 0))
	C.caixa(self, "RampaCacambaSul", Vector3(31.5, -0.16, -26.3), Vector3(2.2, 0.3, 1.4), Color(0.44, 0.4, 0.35), true, Vector3(-9, 0, 0))


func _lixo_nos_canais() -> void:
	# Pneus, sacos e restos boiando/encalhados — narrativa ambiental.
	for i: int in 16:
		var no_canal5: bool = i % 2 == 0
		var pos: Vector3 = Vector3(_rng.randf_range(-24, 62), -1.68, -23.5 + _rng.randf_range(-1.2, 1.2)) if no_canal5 else Vector3(_rng.randf_range(-24, 62), -1.68, 26.0 + _rng.randf_range(-1.2, 1.2))
		C.cilindro(self, "PneuCanal", pos, 0.3, 0.3, 0.18, Color(0.06, 0.06, 0.06), false, Vector3(90, 0, _rng.randf_range(0, 180)), 14)
	for i: int in 12:
		var sx: float = _rng.randf_range(-24, 62)
		if absf(sx - 31.5) < 2.0:
			sx += 4.0  # não bloquear a entrada da caçamba
		C.caixa(self, "SacoLixo", Vector3(sx, 0.22, -20.9 + _rng.randf_range(-0.4, 0.4)),
			Vector3(0.55, 0.45, 0.5), Color(0.1, 0.1, 0.12), true, Vector3(0, _rng.randf_range(0, 180), 6))


# ================================================================ PLANTA
## O bairro sobre a planta: conjuntos de blocos de 4 pavimentos (Augusto
## Franco), casas diversificadas, comércio da Josino/Murilo, escola, posto
## de saúde, praças, UNIT e o farol ao longe. Perto do epicentro (casa do
## Marley) destruição pesada; longe, casas mais inteiras.
func _planta_bairro() -> void:
	# Fileira sul: mais casas dos dois lados (longe = mais inteiras).
	_casa_vizinha(-34.5, Color(0.6, 0.66, 0.62), 0.15)
	_casa_vizinha(50.5, Color(0.7, 0.62, 0.5), 0.3)
	_casa_sobrado(-14.8, -11.0, Color(0.66, 0.58, 0.5), 0.85)
	_casa_sobrado(45.8, -11.0, Color(0.58, 0.62, 0.66), 0.45)
	# Blocos do Conjunto Augusto Franco (4 pavimentos, 2 aptos por andar).
	_bloco_conjunto(Vector3(-35, 0, 17.5), 0.0, Color(0.72, 0.64, 0.52), 0.25)
	_bloco_conjunto(Vector3(49, 0, 17.5), 0.0, Color(0.66, 0.6, 0.55), 0.4)
	_bloco_conjunto(Vector3(-35, 0, -12.5), 0.0, Color(0.68, 0.58, 0.5), 0.55)
	_bloco_conjunto(Vector3(64, 0, -12.5), 90.0, Color(0.7, 0.62, 0.54), 0.2)
	_bloco_conjunto(Vector3(64, 0, 14.0), 90.0, Color(0.64, 0.6, 0.58), 0.35)
	# Comércio e equipamentos na fileira norte (sobre os prédios existentes).
	_loja(4.0, "FARMÁCIA", Color(0.16, 0.45, 0.3))
	_loja(15.0, "PADARIA", Color(0.62, 0.4, 0.16))
	_loja(26.0, "POSTO DE SAÚDE", Color(0.2, 0.42, 0.62))
	_loja(-7.0, "ESCOLA", Color(0.55, 0.3, 0.18))
	_loja(37.0, "MERCEARIA", Color(0.45, 0.45, 0.2))
	# Quadra da escola atrás do prédio norte (alambrado torto, traves).
	_quadra(Vector3(-7, 0, 19.2))
	# Praça Acrísio Garcez ao sul do Canal 5 (chega pela caçamba).
	_praca(Vector3(31.5, 0, -31.5), "Praça Acrísio Garcez")
	# Praça do Triângulo (Augusto Franco), a oeste, vista do Canal 3.
	_praca(Vector3(-35, 0, 4.0), "Praça do Triângulo")
	# UNIT (Universidade Tiradentes) a leste da Murilo — marco do bairro.
	_unit()
	# Farol antigo ao longe, nordeste, na Praça Tenente Domingues Fontes.
	_farol_distante(Vector3(63, 0, 33))
	# Silhuetas de fundo (decorativo distante, some na qualidade Baixa).
	for i: int in 10:
		var bx: float = -38.0 + float(i) * 11.5
		var alt: float = _rng.randf_range(9.0, 20.0)
		var fundo: Node3D = C.caixa(self, "SilhuetaFundo", Vector3(bx, alt * 0.5, 36.5), Vector3(9, alt, 7),
			Color(0.45, 0.44, 0.46).darkened(_rng.randf_range(0, 0.2)), false)
		fundo.add_to_group("decor_distante")
	for i: int in 6:
		var alt2: float = _rng.randf_range(8.0, 16.0)
		var fundo2: Node3D = C.caixa(self, "SilhuetaFundoSul", Vector3(-30.0 + float(i) * 16.0, alt2 * 0.5, -38.5), Vector3(10, alt2, 7),
			Color(0.46, 0.45, 0.47).darkened(_rng.randf_range(0, 0.2)), false)
		fundo2.add_to_group("decor_distante")


func _casa_sobrado(x: float, z: float, cor: Color, destruida: float) -> void:
	# Sobrado de 2 pavimentos com varanda, telhado de duas águas e portão.
	var corpo: Node3D = C.caixa(self, "Sobrado", Vector3(x, 3.0, z), Vector3(7.4, 6.0, 7.4), cor, true,
		Vector3(0, 0, destruida * 2.2), 0.95, 0.0, 0.0, 0.4)
	C.telhado(self, "TelhadoSobrado", Vector3(x, 6.0 - destruida * 1.1, z), 8.2, 1.7, 8.2,
		Color(0.56, 0.32, 0.23), true, Vector3(destruida * 7.0, 0, destruida * 4.0))
	# Varanda com guarda-corpo.
	C.caixa(self, "VarandaLaje", Vector3(x, 3.05, z + 4.3), Vector3(6.4, 0.18, 1.4), cor.darkened(0.1))
	C.caixa(self, "VarandaGrade", Vector3(x, 3.6, z + 4.95), Vector3(6.4, 0.9, 0.07), Color(0.3, 0.3, 0.32), true, Vector3.ZERO, 0.5, 0.5)
	for px: float in [-2.9, 2.9]:
		C.cilindro(self, "PilarVaranda", Vector3(x + px, 1.5, z + 4.85), 0.11, 0.11, 3.0, cor.darkened(0.05), true, Vector3.ZERO, 10)
	C.caixa(self, "PortaSobrado", Vector3(x - 1.8, 1.05, z + 3.74), Vector3(0.95, 2.1, 0.08), Color(0.32, 0.2, 0.13), false)
	for janela: Array in [[-2.2, 1.9], [1.9, 1.9], [-2.2, 4.7], [0.0, 4.7], [2.2, 4.7]]:
		C.caixa(self, "JanelaSobrado", Vector3(x + janela[0], janela[1], z + 3.74), Vector3(1.15, 1.15, 0.06),
			Color(0.15, 0.19, 0.23) if destruida > 0.4 else Color(0.45, 0.58, 0.64), false, Vector3.ZERO, 0.2, 0.3)
	# Portão de grade na frente.
	C.caixa(self, "PortaoSobrado", Vector3(x + 1.6, 1.0, z + 5.6), Vector3(2.6, 2.0, 0.07), Color(0.28, 0.28, 0.3), true, Vector3(0, destruida * 24.0, 0), 0.5, 0.6)
	if destruida > 0.5:
		_entulho(Vector3(x, 0, z + 5.2), 10, 2.4)


func _bloco_conjunto(pos: Vector3, rot_y: float, cor: Color, destruido: float) -> void:
	# Bloco típico do Augusto Franco: 4 pavimentos, janelas em grade,
	# caixa de escada, telhado de laje (sem caixa d'água aparente).
	var bloco := Node3D.new()
	bloco.name = "BlocoAugustoFranco"
	bloco.position = pos
	bloco.rotation_degrees = Vector3(0, rot_y, destruido * 1.2)
	add_child(bloco)
	C.caixa(bloco, "BlocoCorpo", Vector3(0, 6.0, 0), Vector3(16, 12, 8), cor, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.4)
	C.caixa(bloco, "BlocoLaje", Vector3(0, 12.25, 0), Vector3(16.6, 0.5, 8.6), Color(0.48, 0.44, 0.4), true, Vector3(destruido * 3.0, 0, 0))
	C.caixa(bloco, "CaixaEscada", Vector3(0, 6.0, 4.6), Vector3(3.2, 12, 1.6), cor.darkened(0.12))
	var malha_janela := BoxMesh.new()
	malha_janela.size = Vector3(1.3, 1.4, 0.06)
	var janelas_vivas: Array = []
	var janelas_quebradas: Array = []
	for andar: int in 4:
		for janela: int in 6:
			var jx: float = -6.6 + float(janela) * 2.65
			var jy: float = 1.9 + float(andar) * 2.9
			var quebrada: bool = _rng.randf() < destruido * 0.8
			var destino: Array = janelas_quebradas if quebrada else janelas_vivas
			destino.append(Transform3D(Basis.IDENTITY, Vector3(jx, jy, 4.04)))
			janelas_quebradas.append(Transform3D(Basis.IDENTITY, Vector3(jx, jy, -4.04)))
	C.multimesh(bloco, "JanelasBloco", malha_janela, Color(0.42, 0.55, 0.62), janelas_vivas, 75.0)
	C.multimesh(bloco, "JanelasBlocoQuebradas", malha_janela, Color(0.1, 0.12, 0.15), janelas_quebradas, 75.0)
	# Varais e antenas (vida de conjunto), alguns caídos.
	for i: int in 3:
		C.cilindro(bloco, "Antena", Vector3(_rng.randf_range(-7, 7), 13.4, _rng.randf_range(-3, 3)), 0.02, 0.03, 1.9,
			Color(0.5, 0.5, 0.52), false, Vector3(_rng.randf_range(-14, 14), 0, _rng.randf_range(-14, 14)), 6, 0.5)
	if destruido > 0.35:
		_entulho(pos + Vector3(0, 0, 6.2).rotated(Vector3.UP, deg_to_rad(rot_y)), 12, 3.0)


func _loja(x: float, nome: String, cor_letreiro: Color) -> void:
	# Fachada comercial na fileira norte: letreiro, toldo, vitrine, porta.
	C.placa(self, nome, Vector3(x, 3.6, 14.9), 180.0, 92, Color(0.95, 0.93, 0.88), cor_letreiro)
	C.caixa(self, "ToldoLoja", Vector3(x, 2.95, 14.35), Vector3(5.6, 0.1, 1.3), cor_letreiro.darkened(0.15), true, Vector3(-16, 0, 0))
	C.caixa(self, "VitrineLoja", Vector3(x - 1.4, 1.35, 14.92), Vector3(2.6, 2.3, 0.06), Color(0.45, 0.58, 0.62, 0.3), false, Vector3.ZERO, 0.15, 0.3)
	C.caixa(self, "PortaLoja", Vector3(x + 1.7, 1.1, 14.92), Vector3(1.1, 2.2, 0.08), Color(0.25, 0.25, 0.28), false, Vector3.ZERO, 0.4, 0.5)
	_entulho(Vector3(x, 0, 13.6), 5, 1.8)


func _quadra(centro: Vector3) -> void:
	C.caixa(self, "QuadraPiso", centro + Vector3(0, 0.04, 0), Vector3(13, 0.1, 6.4), Color(0.36, 0.42, 0.38), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.5)
	C.caixa(self, "QuadraLinha", centro + Vector3(0, 0.1, 0), Vector3(0.14, 0.02, 6.0), Color(0.85, 0.85, 0.8), false)
	for lado: float in [-1.0, 1.0]:
		C.cilindro(self, "Trave", centro + Vector3(lado * 6.2, 1.0, -1.4), 0.05, 0.05, 2.0, Color(0.8, 0.8, 0.8), true, Vector3.ZERO, 8, 0.4)
		C.cilindro(self, "Trave", centro + Vector3(lado * 6.2, 1.0, 1.4), 0.05, 0.05, 2.0, Color(0.8, 0.8, 0.8), true, Vector3.ZERO, 8, 0.4)
		C.cilindro(self, "Travesao", centro + Vector3(lado * 6.2, 2.0, 0), 0.05, 0.05, 2.9, Color(0.8, 0.8, 0.8), false, Vector3(90, 0, 0), 8, 0.4)
	# Alambrado torto em volta (físico, com buraco de entrada).
	for i: int in 8:
		var ax: float = centro.x - 6.5 + float(i) * 1.85
		if i == 4:
			continue
		C.caixa(self, "Alambrado", Vector3(ax, 1.1, centro.z + 3.3), Vector3(1.8, 2.2, 0.05), Color(0.55, 0.58, 0.6, 0.35), true, Vector3(_rng.randf_range(-5, 5), 0, 0), 0.4, 0.6)


func _praca(centro: Vector3, nome: String) -> void:
	C.caixa(self, "PracaPiso", centro + Vector3(0, 0.05, 0), Vector3(17, 0.12, 10), Color(0.55, 0.52, 0.46), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.45)
	C.cilindro(self, "PostePraca", centro + Vector3(-7.6, 1.5, 4.2), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, nome, centro + Vector3(-7.6, 2.85, 4.2), 0.0, 64)
	for i: int in 4:
		var bx: float = centro.x - 6.0 + float(i) * 4.0
		C.caixa(self, "BancoPraca", Vector3(bx, 0.45, centro.z + 2.6), Vector3(1.9, 0.12, 0.55), Color(0.42, 0.3, 0.2), true, Vector3(0, _rng.randf_range(-8, 8), 0))
		C.caixa(self, "BancoPracaPes", Vector3(bx, 0.2, centro.z + 2.6), Vector3(1.7, 0.4, 0.45), Color(0.5, 0.48, 0.44))
	# Academia ao ar livre / parque infantil simples, enferrujados.
	C.cilindro(self, "BarraExercicio", centro + Vector3(5.5, 1.1, -2.5), 0.04, 0.04, 2.2, Color(0.45, 0.3, 0.2), true, Vector3(0, 0, 90), 8, 0.5)
	C.caixa(self, "Escorregador", centro + Vector3(-5.5, 0.7, -2.8), Vector3(0.6, 0.1, 2.6), Color(0.6, 0.35, 0.18), true, Vector3(-28, 12, 0), 0.5, 0.4)


func _unit() -> void:
	# Campus da Unit na Murilo: bloco largo com letreiro, pilotis e vidro.
	var pos := Vector3(64, 0, 2.0)
	C.caixa(self, "UnitBloco", pos + Vector3(0, 5.0, 0), Vector3(7, 10, 20), Color(0.74, 0.7, 0.64), true, Vector3.ZERO, 0.9, 0.0, 0.0, 0.35)
	for andar: int in 3:
		C.caixa(self, "UnitVidro", pos + Vector3(-3.54, 2.6 + float(andar) * 3.0, 0), Vector3(0.08, 1.9, 18.5),
			Color(0.3, 0.45, 0.55) if andar > 0 else Color(0.14, 0.18, 0.22), false, Vector3.ZERO, 0.18, 0.4)
	C.placa(self, "UNIT", pos + Vector3(-3.7, 9.2, 0), -90.0, 170, Color(0.95, 0.95, 0.95), Color(0.1, 0.25, 0.55))
	_entulho(pos + Vector3(-5.5, 0, 0), 10, 2.4)


func _farol_distante(pos: Vector3) -> void:
	# Farol antigo (1888, ferro, faixas preto/branco, ~35m) destruído ao
	# longe — marco visual da Farolândia, na Praça Tenente Domingues Fontes.
	var farol := Node3D.new()
	farol.name = "FarolDistante"
	farol.position = pos
	farol.rotation_degrees = Vector3(2.5, 0, 4.0)
	farol.add_to_group("decor_distante")
	add_child(farol)
	for i: int in 7:
		var raio: float = lerpf(2.6, 1.1, float(i) / 6.0)
		var cor: Color = Color(0.12, 0.12, 0.13) if i % 2 == 0 else Color(0.82, 0.8, 0.76)
		C.cilindro(farol, "FaixaFarol", Vector3(0, 2.4 + float(i) * 4.4, 0), raio * 0.92, raio, 4.4, cor, false, Vector3.ZERO, 8, 0.6)
	C.cilindro(farol, "LanternaFarol", Vector3(0.7, 33.6, 0), 1.0, 1.25, 2.6, Color(0.16, 0.16, 0.18), false, Vector3(0, 0, 9), 8, 0.5)
	C.placa(self, "Praça Tenente Domingues Fontes", pos + Vector3(-4.5, 2.6, -3.5), 180.0, 56)


# ================================================================ VEGETAÇÃO
func _vegetacao() -> void:
	# Árvores do bairro por espécie; perto da casa do Marley (epicentro),
	# queimadas/sem folhas; longe, vivas. Copas balançam no _process.
	_mangueira(Vector3(-6.2, 0, -4.6), false)
	_mangueira(Vector3(17.8, 0, -4.8), true)
	_mangueira(Vector3(27.6, 0, -5.2), true)
	_mangueira(Vector3(-19.5, 0, -18.6), true)
	_mangueira(Vector3(44.0, 0, -18.6), false)
	_mangueira(Vector3(24.5, 0, -31.0), true)
	_mangueira(Vector3(38.5, 0, -32.0), true)
	_coqueiro(Vector3(8.5, 0, 12.6), false)
	_coqueiro(Vector3(-12.5, 0, 12.6), true)
	_coqueiro(Vector3(52.5, 0, 12.6), true)
	_coqueiro(Vector3(56.5, 0, -14.0), true)
	_coqueiro(Vector3(-21.5, 0, -14.5), false)
	_flamboyant(Vector3(20.5, 0, 12.8), true)
	_flamboyant(Vector3(-35.0, 0, -2.0), true)
	_amendoeira(Vector3(34.5, 0, -3.4), false)
	_amendoeira(Vector3(-2.5, 0, 12.7), false)
	_amendoeira(Vector3(46.5, 0, 12.7), true)
	# Margens dos canais: mato alto e arbustos em MultiMesh.
	_mato_multimesh()
	_grama_multimesh()
	_pedras_multimesh()


func _copa(pai: Node3D, pos: Vector3, raio: float, cor: Color, escala: Vector3 = Vector3.ONE) -> void:
	var copa := Node3D.new()
	copa.position = pos
	pai.add_child(copa)
	C.esfera(copa, "Copa", Vector3.ZERO, raio, cor, escala, false, 0.98)
	_copas.append(copa)


func _mangueira(pos: Vector3, viva: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	var cor_tronco: Color = Color(0.32, 0.23, 0.15) if viva else Color(0.12, 0.1, 0.09)
	C.cilindro(arvore, "TroncoMangueira", Vector3(0, 1.6, 0), 0.2, 0.34, 3.2, cor_tronco, true, Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4)), 10)
	for i: int in 3:
		C.cilindro(arvore, "Galho", Vector3(_rng.randf_range(-0.7, 0.7), 3.3, _rng.randf_range(-0.7, 0.7)), 0.06, 0.12, 1.8, cor_tronco, false,
			Vector3(_rng.randf_range(-38, 38), 0, _rng.randf_range(-38, 38)), 8)
	if viva:
		for i: int in 4:
			_copa(arvore, Vector3(_rng.randf_range(-1.3, 1.3), 4.3 + _rng.randf_range(0, 0.9), _rng.randf_range(-1.3, 1.3)),
				_rng.randf_range(1.5, 2.1), Color(0.16, 0.34, 0.13).darkened(_rng.randf_range(0, 0.25)), Vector3(1.15, 0.72, 1.15))


func _coqueiro(pos: Vector3, vivo: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	var cor_tronco: Color = Color(0.45, 0.38, 0.3) if vivo else Color(0.16, 0.13, 0.11)
	var curva: float = _rng.randf_range(-1.2, 1.2)
	for i: int in 4:
		var t: float = float(i) / 3.0
		C.cilindro(arvore, "TroncoCoqueiro", Vector3(curva * t * t, 1.1 + float(i) * 1.9, 0), 0.13, 0.17, 2.1, cor_tronco, i == 0,
			Vector3(0, 0, -curva * 9.0 * t), 9)
	if vivo:
		var topo := Vector3(curva, 8.3, 0)
		for i: int in 7:
			var ang: float = TAU * float(i) / 7.0
			var folha := Node3D.new()
			folha.position = topo
			folha.rotation = Vector3(0, ang, 0)
			arvore.add_child(folha)
			C.caixa(folha, "FolhaCoqueiro", Vector3(1.25, -0.35, 0), Vector3(2.7, 0.05, 0.42),
				Color(0.2, 0.42, 0.16).darkened(_rng.randf_range(0, 0.2)), false, Vector3(0, 0, -24))
			_copas.append(folha)
		for i: int in 3:
			C.esfera(arvore, "Coco", topo + Vector3(_rng.randf_range(-0.25, 0.25), -0.3, _rng.randf_range(-0.25, 0.25)), 0.13, Color(0.35, 0.42, 0.18))


func _flamboyant(pos: Vector3, vivo: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	C.cilindro(arvore, "TroncoFlamboyant", Vector3(0, 1.4, 0), 0.16, 0.3, 2.8, Color(0.34, 0.25, 0.17), true, Vector3(3, 0, -4), 10)
	if vivo:
		for i: int in 5:
			_copa(arvore, Vector3(_rng.randf_range(-1.9, 1.9), 3.6 + _rng.randf_range(0, 0.5), _rng.randf_range(-1.4, 1.4)),
				_rng.randf_range(1.2, 1.7), Color(0.55, 0.2, 0.1) if i % 2 == 0 else Color(0.22, 0.38, 0.15), Vector3(1.25, 0.5, 1.1))


func _amendoeira(pos: Vector3, viva: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	var cor_tronco: Color = Color(0.36, 0.27, 0.18) if viva else Color(0.13, 0.11, 0.1)
	C.cilindro(arvore, "TroncoAmendoeira", Vector3(0, 1.9, 0), 0.13, 0.22, 3.8, cor_tronco, true, Vector3.ZERO, 10)
	if viva:
		for i: int in 3:
			_copa(arvore, Vector3(0, 3.6 + float(i) * 0.85, 0), 1.7 - float(i) * 0.32,
				Color(0.24, 0.4, 0.16).darkened(float(i) * 0.06), Vector3(1.15, 0.42, 1.15))


func _mato_multimesh() -> void:
	# Mato das margens dos canais e lotes vagos (um draw call).
	var malha := SphereMesh.new()
	malha.radius = 0.42
	malha.height = 0.84
	malha.radial_segments = 8
	malha.rings = 5
	var pontos: Array = []
	for i: int in 260:
		var margem: int = i % 3
		var pos: Vector3
		if margem == 0:
			pos = Vector3(_rng.randf_range(-24, 64), 0.22, -20.6 + _rng.randf_range(-0.5, 0.5))
		elif margem == 1:
			pos = Vector3(_rng.randf_range(-24, 64), 0.22, 23.1 + _rng.randf_range(-0.5, 0.5))
		else:
			pos = Vector3(-25.2 + _rng.randf_range(-0.5, 0.5), 0.22, _rng.randf_range(-20, 22))
		var esc: float = _rng.randf_range(0.7, 1.7)
		pontos.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(esc, esc * 0.75, esc)), pos))
	C.multimesh(self, "MatoCanais", malha, Color(0.26, 0.38, 0.18), pontos, 60.0)


func _grama_multimesh() -> void:
	# Tufos de grama/mato seco nos lotes, praças e calçadas quebradas.
	var malha := BoxMesh.new()
	malha.size = Vector3(0.07, 0.34, 0.07)
	var pontos: Array = []
	for i: int in 900:
		var zona: int = i % 4
		var pos: Vector3
		if zona == 0:
			pos = Vector3(_rng.randf_range(-24, 64), 0.2, _rng.randf_range(-19.5, -17.5))
		elif zona == 1:
			pos = Vector3(_rng.randf_range(23, 40), 0.2, _rng.randf_range(-35.5, -27.5))
		elif zona == 2:
			pos = Vector3(_rng.randf_range(-24, 64), 0.2, _rng.randf_range(12.8, 14.2))
		else:
			pos = Vector3(_rng.randf_range(-24, 64), 0.2, _rng.randf_range(-6.4, -5.2))
		var esc: float = _rng.randf_range(0.7, 1.6)
		pontos.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(0, TAU), _rng.randf_range(-0.25, 0.25))).scaled(Vector3.ONE * esc), pos))
	C.multimesh(self, "Grama", malha, Color(0.32, 0.4, 0.18), pontos, 42.0)


func _pedras_multimesh() -> void:
	# Pedras/cacos espalhados (detalhe barato, some de longe).
	var malha := BoxMesh.new()
	malha.size = Vector3(0.32, 0.2, 0.26)
	var pontos: Array = []
	for i: int in 420:
		var pos := Vector3(_rng.randf_range(-25, 65), 0.08, _rng.randf_range(-19, 22))
		if pos.z > 1.8 and pos.z < 10.2 and pos.x > 12.4 and pos.x < 15.6:
			continue  # não flutuar sobre o vão
		var esc: float = _rng.randf_range(0.5, 1.8)
		pontos.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0, TAU), _rng.randf_range(-0.4, 0.4))).scaled(Vector3.ONE * esc), pos))
	C.multimesh(self, "Pedras", malha, Color(0.44, 0.41, 0.37), pontos, 48.0)


# ================================================================ VIDA
func _vida_ambiente() -> void:
	# Fogo e fumaça no carro queimado da Josino + poeira suspensa.
	_fogo(Vector3(30, 0.7, 8.8))
	_fogo(Vector3(-7, 0.7, 4.2))
	_poeira()
	# Pássaros longe (silhuetas simples com asas que batem).
	for i: int in 5:
		var ave := Node3D.new()
		ave.name = "Passaro"
		add_child(ave)
		for lado: float in [-1.0, 1.0]:
			var asa := Node3D.new()
			ave.add_child(asa)
			C.caixa(asa, "Asa", Vector3(lado * 0.55, 0, 0), Vector3(1.1, 0.03, 0.3), Color(0.1, 0.1, 0.12), false)
		_passaros.append(ave)
	# Fios caídos entre postes (linhas tortas de caixas finas).
	for par: Array in [[-12.0, 2.0], [2.0, 24.0], [24.0, 38.0]]:
		var x0: float = par[0]
		var x1: float = par[1]
		for s: int in 8:
			var t0: float = float(s) / 8.0
			var t1: float = float(s + 1) / 8.0
			var y0: float = 5.9 - sin(t0 * PI) * 0.85
			var y1: float = 5.9 - sin(t1 * PI) * 0.85
			var meio := Vector3(lerpf(x0, x1, (t0 + t1) * 0.5), (y0 + y1) * 0.5, 11.2)
			var comp: float = Vector2(x1 - x0, 0).length() / 8.0
			C.caixa(self, "FioPoste", meio, Vector3(comp + 0.05, 0.03, 0.03), Color(0.08, 0.08, 0.09), false,
				Vector3(0, 0, rad_to_deg(atan2(y1 - y0, (x1 - x0) / 8.0))))
	# Pessoas caídas cobertas (narrativa ambiental, sem gore).
	for pos: Vector3 in [Vector3(-9.5, 0.16, 0.8), Vector3(20.5, 0.16, 11.4), Vector3(52.0, 0.16, 0.6), Vector3(31.5, 0.16, -18.6)]:
		var corpo := Node3D.new()
		corpo.position = pos
		corpo.rotation_degrees = Vector3(0, _rng.randf_range(0, 180), 0)
		add_child(corpo)
		C.capsula(corpo, "CorpoCoberto", Vector3.ZERO, 0.24, 1.65, Color(0.42, 0.4, 0.38), Vector3(0, 0, 90))


func _fogo(pos: Vector3) -> void:
	var chamas := GPUParticles3D.new()
	chamas.name = "Fogo"
	chamas.position = pos
	chamas.amount = 42
	chamas.lifetime = 0.85
	chamas.add_to_group("particulas")
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 16.0
	mat.initial_velocity_min = 1.1
	mat.initial_velocity_max = 2.0
	mat.gravity = Vector3(0.35, 0.6, 0)
	mat.scale_min = 0.5
	mat.scale_max = 1.1
	mat.color = Color(1.0, 0.45, 0.12, 0.85)
	chamas.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.16
	malha.height = 0.32
	malha.radial_segments = 8
	malha.rings = 5
	var mat_malha := StandardMaterial3D.new()
	mat_malha.albedo_color = Color(1.0, 0.5, 0.15, 0.8)
	mat_malha.emission_enabled = true
	mat_malha.emission = Color(1.0, 0.42, 0.1)
	mat_malha.emission_energy_multiplier = 2.2
	mat_malha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_malha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material = mat_malha
	chamas.draw_pass_1 = malha
	chamas.visibility_range_end = 55.0
	add_child(chamas)
	# Fumaça subindo e derivando com o vento.
	var fumaca := GPUParticles3D.new()
	fumaca.name = "Fumaca"
	fumaca.position = pos + Vector3(0, 0.8, 0)
	fumaca.amount = 26
	fumaca.lifetime = 3.4
	fumaca.add_to_group("particulas")
	var mat_f := ParticleProcessMaterial.new()
	mat_f.direction = Vector3(0.25, 1, 0)
	mat_f.spread = 12.0
	mat_f.initial_velocity_min = 0.9
	mat_f.initial_velocity_max = 1.5
	mat_f.gravity = Vector3(0.5, 0.35, 0)
	mat_f.scale_min = 1.4
	mat_f.scale_max = 3.2
	mat_f.color = Color(0.16, 0.15, 0.15, 0.34)
	fumaca.process_material = mat_f
	var malha_f := SphereMesh.new()
	malha_f.radius = 0.4
	malha_f.height = 0.8
	malha_f.radial_segments = 8
	malha_f.rings = 5
	var mat_mf := StandardMaterial3D.new()
	mat_mf.albedo_color = Color(0.16, 0.15, 0.15, 0.34)
	mat_mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha_f.material = mat_mf
	fumaca.draw_pass_1 = malha_f
	fumaca.visibility_range_end = 80.0
	add_child(fumaca)
	if _fogo_luz == null:
		_fogo_luz = OmniLight3D.new()
		_fogo_luz.position = pos + Vector3(0, 0.7, 0)
		_fogo_luz.light_color = Color(1.0, 0.5, 0.2)
		_fogo_luz.light_energy = 1.6
		_fogo_luz.omni_range = 7.0
		add_child(_fogo_luz)


func _poeira() -> void:
	# Poeira suspensa no ar do bairro (cinematográfico, barato).
	var poeira := GPUParticles3D.new()
	poeira.name = "Poeira"
	poeira.position = Vector3(14, 2.2, 2)
	poeira.amount = 220
	poeira.lifetime = 6.0
	poeira.add_to_group("particulas")
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(34, 2.4, 16)
	mat.direction = Vector3(1, -0.08, 0.2)
	mat.spread = 24.0
	mat.initial_velocity_min = 0.25
	mat.initial_velocity_max = 0.7
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.35
	mat.scale_max = 0.9
	mat.color = Color(0.85, 0.76, 0.62, 0.28)
	poeira.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.035
	malha.height = 0.07
	malha.radial_segments = 6
	malha.rings = 4
	var mat_m := StandardMaterial3D.new()
	mat_m.albedo_color = Color(0.85, 0.76, 0.62, 0.28)
	mat_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material = mat_m
	poeira.draw_pass_1 = malha
	add_child(poeira)


# ================================================================ LOD
func _aplicar_lod() -> void:
	# Distância de desenho por tipo: detalhe pequeno some cedo, prédios e
	# marcos ficam. Protege FPS/calor no iPhone 13 sem esvaziar a rua.
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var nome: String = mi.get_parent().name if mi.get_parent() != null else ""
		if nome in ["Mancha", "Rachadura", "JuntaCalcada", "JuntaCalcadaN", "FaixaRua", "FaixaMurilo", "FioPoste", "SacoLixo", "PneuCanal"]:
			mi.visibility_range_end = 38.0
		elif nome in ["Entulho", "Pedaco", "JanelaCasa", "JanelaPredio", "JanelaBloco", "JanelaBlocoTras", "JanelaSobrado", "Copa", "FolhaCoqueiro", "Antena", "BancoPraca"]:
			mi.visibility_range_end = 62.0
		elif nome in ["SilhuetaFundo", "SilhuetaFundoSul", "FaixaFarol", "LanternaFarol"]:
			mi.visibility_range_end = 190.0
		else:
			mi.visibility_range_end = 130.0
		mi.visibility_range_end_margin = 6.0


# ================================================================ ERAS
## A mesma casa/bairro em duas eras: "antes" (prólogo — cidade normal,
## céu azul, varal, TV ligada, jornal na mesa) e "depois" (destruída).
## Troca por visibilidade de grupos/nomes + céu/luz/neblina. Colisões dos
## escombros só valem depois; no prólogo ninguém anda livre (cutscene).
const NOMES_DESTRUICAO: Array[String] = [
	"Entulho", "Pedaco", "Mancha", "Rachadura", "Fogo", "Fumaca",
	"CorpoCoberto", "LajeCaida", "TelhaCaida", "JanelaQuebrada",
	"TVQuebrada", "EscombrosSpawn", "EscombrosMarta", "Poeira",
	"SacoLixo", "PneuCanal", "LajeBeco", "PredioDesabadoOeste",
	"PredioDesabadoNorte", "PonteCanal3Caida", "PonteCanal5Caida",
	"Carroceria", "Cabine", "Roda", "TroncoCaido", "CopaSeca",
	"FioPoste", "Carrinho", "Pedras", "PortaEnrolar", "Vitrine",
]


func aplicar_era(antes: bool) -> void:
	era_antes = antes
	for no: Node in find_children("*", "", true, false):
		if no.is_in_group("era_antes"):
			(no as Node3D).visible = antes
		elif no.name in NOMES_DESTRUICAO:
			(no as Node3D).visible = not antes
	for id: String in itens.keys():
		(itens[id] as Node3D).visible = not antes
	if porta != null:
		porta.visible = not antes
	if radio != null:
		radio.visible = not antes
	if _env != null:
		_env.fog_enabled = not antes
		_env.ambient_light_energy = 0.5 if antes else 0.7
		_env.adjustment_saturation = 1.02 if antes else 0.85
	if _ceu_mat != null:
		# Prólogo é uma noite qualquer: céu azul-escuro, luz quente de casa.
		_ceu_mat.sky_top_color = Color(0.04, 0.07, 0.16) if antes else Color(0.32, 0.4, 0.52)
		_ceu_mat.sky_horizon_color = Color(0.16, 0.2, 0.34) if antes else Color(0.78, 0.66, 0.52)
	if _sol != null:
		_sol.light_energy = 0.32 if antes else 1.25
		_sol.light_color = Color(0.65, 0.75, 1.0) if antes else Color(1.0, 0.85, 0.66)
		_sol.rotation_degrees = Vector3(-52.0, -25.0, 0.0) if antes else Vector3(-38.0, -30.0, 0.0)


func _antes(raiz: Node3D) -> Node3D:
	raiz.add_to_group("era_antes")
	raiz.visible = false
	return raiz


func _era_antes_props() -> void:
	# Telhado inteiro da casa do Marley + calha.
	_antes(C.telhado(self, "TelhadoCasaAntes", Vector3(0, 3.1, -11), 9.9, 1.6, 8.7, Color(0.6, 0.34, 0.24), false))
	# TV ligada na sala (tela emissiva de noticiário) sobre o rack.
	var tv: Node3D = _antes(Node3D.new())
	tv.name = "TVLigada"
	tv.position = Vector3(-2.7, 0.0, -7.9)
	add_child(tv)
	C.caixa(tv, "RackTV", Vector3(0, 0.28, 0), Vector3(1.7, 0.55, 0.45), Color(0.4, 0.28, 0.18), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.45)
	C.caixa(tv, "TelaTV", Vector3(0, 1.05, -0.05), Vector3(1.35, 0.8, 0.06), Color(0.25, 0.45, 0.7), false, Vector3.ZERO, 0.2, 0.0, 1.4)
	C.caixa(tv, "TarjaJornalTV", Vector3(0, 0.78, -0.01), Vector3(1.35, 0.16, 0.02), Color(0.75, 0.15, 0.12), false, Vector3.ZERO, 0.4, 0.0, 0.8)
	# Jornal impresso na mesa da cozinha (manchete da guerra).
	var jornal: Node3D = _antes(Node3D.new())
	jornal.name = "JornalMesa"
	jornal.position = Vector3(3.05, 0.52, -13.35)
	jornal.rotation_degrees = Vector3(0, -18, 0)
	add_child(jornal)
	C.caixa(jornal, "FolhaJornal", Vector3.ZERO, Vector3(0.62, 0.015, 0.44), Color(0.88, 0.86, 0.8), false)
	var manchete := Label3D.new()
	manchete.text = "GUERRA\nBRASIL × EUA:\nULTIMATO VENCE HOJE"
	manchete.font_size = 64
	manchete.pixel_size = 0.0016
	manchete.modulate = Color(0.08, 0.08, 0.1)
	manchete.position = Vector3(0, 0.02, 0)
	manchete.rotation_degrees = Vector3(-90, 0, 0)
	jornal.add_child(manchete)
	# Varal com roupas no quintal da frente (vida normal do bairro).
	var varal: Node3D = _antes(Node3D.new())
	varal.name = "Varal"
	varal.position = Vector3(-6.8, 0, -4.2)
	add_child(varal)
	for lado: float in [-1.6, 1.6]:
		C.cilindro(varal, "PosteVaral", Vector3(lado, 0.95, 0), 0.035, 0.035, 1.9, Color(0.4, 0.3, 0.2), false, Vector3.ZERO, 8)
	C.caixa(varal, "CordaVaral", Vector3(0, 1.88, 0), Vector3(3.2, 0.02, 0.02), Color(0.2, 0.2, 0.2), false)
	var cores_roupa: Array[Color] = [Color(0.75, 0.3, 0.28), Color(0.3, 0.5, 0.75), Color(0.9, 0.85, 0.7), Color(0.35, 0.6, 0.35), Color(0.85, 0.6, 0.25)]
	for i: int in 5:
		C.caixa(varal, "RoupaVaral", Vector3(-1.25 + float(i) * 0.62, 1.5, 0), Vector3(0.48, 0.72, 0.03), cores_roupa[i], false, Vector3(2, 0, 1), 0.98, 0.0, 0.0, 0.7)
	# Carro inteiro estacionado na frente da casa.
	var carro: Node3D = _antes(Node3D.new())
	carro.name = "CarroFamilia"
	carro.position = Vector3(1.5, 0, 3.2)
	add_child(carro)
	C.caixa(carro, "CarroceriaAntes", Vector3(0, 0.55, 0), Vector3(4.1, 0.75, 1.75), Color(0.55, 0.58, 0.62), false, Vector3.ZERO, 0.35, 0.6)
	C.caixa(carro, "CabineAntes", Vector3(-0.15, 1.12, 0), Vector3(2.1, 0.62, 1.6), Color(0.3, 0.45, 0.55), false, Vector3.ZERO, 0.18, 0.4)
	for sx: float in [-1.35, 1.35]:
		for sz: float in [-0.82, 0.82]:
			C.cilindro(carro, "RodaAntes", Vector3(sx, 0.34, sz), 0.34, 0.34, 0.24, Color(0.06, 0.06, 0.06), false, Vector3(90, 0, 0), 16)
	# Frente da casa inteira: porta fechada + janela com vidro (o vão
	# aberto só existe depois da bomba).
	var frente_antes: Node3D = _antes(Node3D.new())
	frente_antes.name = "FrenteCasaAntes"
	add_child(frente_antes)
	C.caixa(frente_antes, "ParedeFrenteAntes", Vector3(0.95, 1.2, -7), Vector3(1.9, 2.4, 0.28), Color(0.72, 0.62, 0.48), false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.5)
	C.caixa(frente_antes, "PortaCasaAntes", Vector3(-0.95, 1.05, -6.98), Vector3(0.95, 2.1, 0.09), Color(0.38, 0.24, 0.15), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.45)
	C.esfera(frente_antes, "MacanetaCasa", Vector3(-0.58, 1.05, -6.9), 0.04, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	C.caixa(frente_antes, "JanelaFrenteAntes", Vector3(0.95, 1.75, -6.84), Vector3(1.25, 1.05, 0.05), Color(0.55, 0.68, 0.75, 0.4), false, Vector3.ZERO, 0.15, 0.3)
	# Luz quente de casa à noite (sala + cozinha).
	for pos_luz: Vector3 in [Vector3(-1.8, 2.5, -9.2), Vector3(3.0, 2.5, -13.2), Vector3(-0.95, 2.45, -6.2)]:
		var luz_noite := OmniLight3D.new()
		luz_noite.position = pos_luz
		luz_noite.light_color = Color(1.0, 0.78, 0.52)
		luz_noite.light_energy = 0.85
		luz_noite.omni_range = 8.5
		_antes(luz_noite)
		add_child(luz_noite)
	# Mesa de jantar posta (antes): travessa, pratos, cadeiras.
	var jantar: Node3D = _antes(Node3D.new())
	jantar.name = "MesaPosta"
	add_child(jantar)
	C.cilindro(jantar, "Travessa", Vector3(3.1, 0.56, -13.4), 0.26, 0.2, 0.09, Color(0.85, 0.83, 0.78), false, Vector3.ZERO, 18, 0.35)
	C.esfera(jantar, "ComidaTravessa", Vector3(3.1, 0.62, -13.4), 0.2, Color(0.75, 0.62, 0.4), Vector3(1.1, 0.45, 1.1), false, 0.9)
	for pos_prato: Vector3 in [Vector3(2.55, 0.53, -13.0), Vector3(3.6, 0.53, -13.05), Vector3(2.6, 0.53, -13.85), Vector3(3.65, 0.53, -13.8)]:
		C.cilindro(jantar, "Prato", pos_prato, 0.14, 0.1, 0.03, Color(0.9, 0.89, 0.85), false, Vector3.ZERO, 16, 0.3)
	for pos_cadeira: Vector3 in [Vector3(2.3, 0, -12.55), Vector3(3.9, 0, -12.6), Vector3(2.35, 0, -14.25), Vector3(3.95, 0, -14.2)]:
		C.caixa(jantar, "CadeiraMesa", pos_cadeira + Vector3(0, 0.28, 0), Vector3(0.46, 0.08, 0.46), Color(0.42, 0.3, 0.2), false)
		C.caixa(jantar, "EncostoCadeira", pos_cadeira + Vector3(0, 0.62, -0.2), Vector3(0.46, 0.62, 0.06), Color(0.42, 0.3, 0.2), false)
	# Janelas acesas nas vizinhas: bairro vivo na noite do prólogo.
	var acesas: Node3D = _antes(Node3D.new())
	acesas.name = "JanelasAcesas"
	add_child(acesas)
	for pos_janela: Vector3 in [Vector3(-12.2, 1.8, -6.8), Vector3(-8.8, 1.8, -6.8), Vector3(8.8, 1.8, -6.8), Vector3(12.2, 1.8, -6.8), Vector3(-21.7, 1.8, -6.8), Vector3(21.3, 1.8, -6.8)]:
		C.caixa(acesas, "JanelaAcesa", pos_janela, Vector3(1.1, 1.1, 0.06), Color(1.0, 0.78, 0.45), false, Vector3.ZERO, 0.4, 0.0, 1.4)
	# Árvores verdes extras perto da casa (antes da queimada).
	for pos: Vector3 in [Vector3(-6.2, 0, -4.6), Vector3(8.5, 0, 12.6), Vector3(-2.5, 0, 12.7), Vector3(34.5, 0, -3.4)]:
		var copa_extra: Node3D = _antes(Node3D.new())
		copa_extra.position = pos + Vector3(0, 4.1, 0)
		add_child(copa_extra)
		C.esfera(copa_extra, "CopaVerdeAntes", Vector3.ZERO, 1.7, Color(0.18, 0.38, 0.15), Vector3(1.15, 0.78, 1.15), false, 0.98)
		C.esfera(copa_extra, "CopaVerdeAntes2", Vector3(0.9, 0.5, 0.4), 1.15, Color(0.22, 0.42, 0.17), Vector3.ONE, false, 0.98)


func _decoracao_casa() -> void:
	# Interior decorado e texturizado (vale pras duas eras; depois da
	# bomba continua lá, sujo e torto pelo contexto).
	# Piso de cerâmica com textura + tapete da sala.
	C.caixa(self, "PisoCasa", Vector3(0, 0.03, -11), Vector3(8.9, 0.07, 7.9), Color(0.62, 0.55, 0.46), true, Vector3.ZERO, 0.55, 0.0, 0.0, 0.9)
	C.caixa(self, "TapeteSala", Vector3(-2.7, 0.09, -8.8), Vector3(2.6, 0.03, 1.8), Color(0.45, 0.25, 0.28), false, Vector3(0, 3, 0), 0.99, 0.0, 0.0, 0.8)
	# Quadros na parede da sala (um é a foto da família emoldurada).
	for i: int in 3:
		var qx: float = -3.6 + float(i) * 1.15
		C.caixa(self, "Quadro", Vector3(qx, 2.05, -14.8), Vector3(0.85, 0.65, 0.05), Color(0.35, 0.24, 0.15), false)
		C.caixa(self, "FotoQuadro", Vector3(qx, 2.05, -14.76), Vector3(0.7, 0.5, 0.02),
			[Color(0.55, 0.65, 0.7), Color(0.8, 0.72, 0.58), Color(0.5, 0.62, 0.45)][i], false, Vector3.ZERO, 0.6)
	# Cortina da janela da frente.
	C.caixa(self, "Cortina", Vector3(-3.85, 1.85, -6.78), Vector3(0.55, 1.5, 0.06), Color(0.78, 0.7, 0.58), false, Vector3(0, 0, 2), 0.99, 0.0, 0.0, 0.7)
	C.caixa(self, "Cortina2", Vector3(-2.35, 1.85, -6.78), Vector3(0.55, 1.5, 0.06), Color(0.78, 0.7, 0.58), false, Vector3(0, 0, -3), 0.99, 0.0, 0.0, 0.7)
	# Cozinha: armário, fogão, pia, xícaras, panela.
	C.caixa(self, "ArmarioCozinha", Vector3(4.05, 2.05, -13.6), Vector3(0.55, 0.95, 2.2), Color(0.72, 0.68, 0.6), true, Vector3.ZERO, 0.8, 0.0, 0.0, 0.4)
	C.caixa(self, "Fogao", Vector3(3.95, 0.45, -11.9), Vector3(0.7, 0.9, 0.75), Color(0.78, 0.78, 0.8), true, Vector3.ZERO, 0.4, 0.4)
	C.caixa(self, "PiaCozinha", Vector3(3.95, 0.48, -14.3), Vector3(0.75, 0.95, 1.1), Color(0.6, 0.62, 0.64), true, Vector3.ZERO, 0.35, 0.5)
	C.cilindro(self, "Panela", Vector3(3.9, 0.98, -11.9), 0.14, 0.12, 0.16, Color(0.55, 0.57, 0.6), false, Vector3.ZERO, 14, 0.35)
	for i: int in 3:
		C.cilindro(self, "Xicara", Vector3(2.75 + float(i) * 0.32, 0.56, -13.05), 0.045, 0.035, 0.09,
			[Color(0.8, 0.35, 0.3), Color(0.3, 0.5, 0.75), Color(0.9, 0.85, 0.75)][i], false, Vector3.ZERO, 10, 0.4)
	# Quarto: escrivaninha, cadeira, abajur, pôster, violão encostado.
	C.caixa(self, "Escrivaninha", Vector3(-3.4, 0.42, -12.2), Vector3(1.4, 0.08, 0.7), Color(0.45, 0.32, 0.2), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.45)
	C.caixa(self, "Cadeira", Vector3(-3.3, 0.3, -11.55), Vector3(0.48, 0.6, 0.48), Color(0.35, 0.26, 0.18), true)
	C.cilindro(self, "Abajur", Vector3(-3.9, 0.62, -12.3), 0.11, 0.15, 0.3, Color(0.85, 0.7, 0.45), false, Vector3.ZERO, 12, 0.9)
	C.caixa(self, "PosterQuarto", Vector3(-4.3, 2.0, -13.8), Vector3(0.04, 1.1, 0.8), Color(0.2, 0.3, 0.5), false, Vector3(0, 0, 1.5), 0.9)
	C.esfera(self, "Violao", Vector3(-4.05, 0.42, -10.4), 0.3, Color(0.55, 0.36, 0.2), Vector3(0.75, 1.1, 0.32), false, 0.7)
	# Planta no canto da sala + ventilador de teto parado/torto.
	C.cilindro(self, "VasoPlanta", Vector3(0.9, 0.24, -7.7), 0.2, 0.15, 0.48, Color(0.6, 0.32, 0.2), true, Vector3.ZERO, 12)
	C.esfera(self, "PlantaSala", Vector3(0.9, 0.85, -7.7), 0.42, Color(0.2, 0.4, 0.18), Vector3(1, 0.85, 1), false, 0.98)
	var vent := Node3D.new()
	vent.name = "VentiladorTeto"
	vent.position = Vector3(-1.5, 2.95, -10.5)
	vent.rotation_degrees = Vector3(7, 0, 4)
	add_child(vent)
	C.cilindro(vent, "MotorVentilador", Vector3.ZERO, 0.16, 0.16, 0.22, Color(0.5, 0.5, 0.52), false, Vector3.ZERO, 12, 0.5)
	for i: int in 3:
		C.caixa(vent, "PaVentilador", Vector3(cos(float(i) * TAU / 3.0) * 0.55, -0.06, sin(float(i) * TAU / 3.0) * 0.55),
			Vector3(0.95, 0.03, 0.24), Color(0.62, 0.6, 0.58), false, Vector3(0, -rad_to_deg(float(i) * TAU / 3.0), 0))


func _radio_escombros() -> void:
	# Rádio de pilha no meio dos escombros da sala (o do Amaric fragmentado).
	radio = Node3D.new()
	radio.name = "RadioEscombros"
	radio.position = Vector3(1.35, 0.32, -9.6)
	radio.rotation_degrees = Vector3(-8, 32, 5)
	add_child(radio)
	C.caixa(radio, "CorpoRadio", Vector3.ZERO, Vector3(0.42, 0.24, 0.14), Color(0.16, 0.16, 0.18), false, Vector3.ZERO, 0.6)
	C.cilindro(radio, "AltoFalante", Vector3(-0.1, 0, 0.08), 0.075, 0.075, 0.03, Color(0.3, 0.3, 0.32), false, Vector3(90, 0, 0), 16, 0.8)
	C.cilindro(radio, "BotaoRadio", Vector3(0.13, 0.04, 0.08), 0.035, 0.035, 0.04, Color(0.65, 0.6, 0.5), false, Vector3(90, 0, 0), 12, 0.5)
	C.cilindro(radio, "AntenaRadio", Vector3(0.28, 0.34, 0), 0.006, 0.009, 0.62, Color(0.7, 0.72, 0.75), false, Vector3(0, 0, -32), 6, 0.35)
	C.caixa(radio, "LuzRadio", Vector3(0.16, -0.07, 0.075), Vector3(0.035, 0.035, 0.015), Color(0.9, 0.25, 0.15), false, Vector3.ZERO, 0.4, 0.0, 1.6)
