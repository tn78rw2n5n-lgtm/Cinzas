extends Node3D
## Quarteirão da Farolândia destruída (Capítulo 1): casa do Marley no meio do
## quarteirão, vizinhas, rua com escombros/carros queimados/árvores caídas,
## placas das avenidas reais, vão na rua pra ponte de porta, casa da Dona
## Marta e fachada do Mercado Ultra. Limites SÓ físicos (prédio desabado,
## carros empilhados, muros, entulho) — zero parede invisível.
## Eixo: rua corre em X (z entre 2 e 10); casas ao sul (z negativo).

const C := preload("res://scripts/construtor.gd")
const Visual := preload("res://scripts/visual.gd")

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
var _luz_casa: OmniLight3D
var _luz_tv: OmniLight3D
var _ventilador: Node3D
var _roupas_varal: Array = []  # roupas balançando no varal (antes)
var _pombos: Array = []        # pombos bicando na rua/praça (depois)
var _bandeira: Node3D          # bandeira rasgada da escola (depois)
var _casas_era: Array = []     # transform antes/depois (vizinhas, farol)
var _janelas_era: Array = []   # material antes/depois das janelas vizinhas
var _lotes: Dictionary = {}    # nome -> {transforms, cores} p/ MultiMesh
var _luz_fria: DirectionalLight3D    # preenchimento frio do ceu (GI fake)
var _luz_rebote: DirectionalLight3D  # rebote quente do chao (color bleeding)
var _exposicao_atual: float = 1.0    # transicao interno/externo suave
var _probe_casa: ReflectionProbe
var _probe_mercado: ReflectionProbe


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
	_muros_frente()
	_detalhes_rua()
	_planta_bairro()
	_vegetacao()
	_vida_ambiente()
	_era_antes_props()
	_era_depois_props()
	_limites_perimetro()
	_fechar_lotes()
	_radio_escombros()
	_decals_e_contato()
	_feixes_e_poeira()
	_probes_reflexo()
	_chao_planar()
	_aplicar_lod()
	_fundir_estaticos()
	# Qualidade (frente E) manda nos niveis; aqui so reagimos ao sinal
	# p/ parallax/feixes sem tocar em configuracoes.gd.
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_signal("qualidade_mudou"):
		cfg.connect("qualidade_mudou", _ao_mudar_qualidade_visual)
		_ao_mudar_qualidade_visual(Visual.nivel())


func _process(delta: float) -> void:
	_tempo += delta
	if era_antes and _ventilador != null:
		_ventilador.rotation.y += delta * 7.0
		# Roupas do varal e luz da TV respirando (noite viva do prólogo).
		for i: int in _roupas_varal.size():
			var roupa := _roupas_varal[i] as Node3D
			if roupa != null:
				roupa.rotation.x = 0.09 * sin(_tempo * 1.6 + float(i) * 1.3)
		if _luz_tv != null:
			_luz_tv.light_energy = 0.34 + 0.07 * sin(_tempo * 9.0) + 0.05 * sin(_tempo * 23.0)
	else:
		# Pombos bicando (depois) e bandeira rasgada no vento.
		for i: int in _pombos.size():
			var pombo := _pombos[i] as Node3D
			if pombo != null:
				pombo.rotation.x = 0.32 * maxf(0.0, sin(_tempo * 2.6 + float(i) * 2.4))
		if _bandeira != null:
			_bandeira.rotation.y = 0.16 * sin(_tempo * 2.2)
			_bandeira.rotation.z = 0.07 * sin(_tempo * 3.1)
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
	_atualizar_exposicao(delta)


func _ambiente() -> void:
	# GI indireta equivalente (Mobile nao tem SDFGI/VoxelGI/SSAO/fog
	# volumetrico): ceu procedural como IBL (ambient + reflexo), sol
	# quente com sombra PCF, preenchimento frio do ceu, rebote quente
	# do chao (color bleeding aproximado), fog de profundidade+altura,
	# ACES + grading dessaturado pos-apocaliptico e bloom moderado.
	_ceu_mat = ProceduralSkyMaterial.new()
	var ceu_mat: ProceduralSkyMaterial = _ceu_mat
	ceu_mat.sky_top_color = Color(0.3, 0.4, 0.54)
	ceu_mat.sky_horizon_color = Color(0.8, 0.67, 0.5)
	ceu_mat.sky_curve = 0.11
	ceu_mat.sky_energy_multiplier = 1.05
	ceu_mat.ground_bottom_color = Color(0.15, 0.13, 0.11)
	ceu_mat.ground_horizon_color = Color(0.58, 0.5, 0.42)
	ceu_mat.ground_curve = 0.07
	ceu_mat.sun_angle_max = 16.0
	ceu_mat.sun_curve = 0.07
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	ceu.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	_env = Environment.new()
	var env: Environment = _env
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.58
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.63, 0.52)
	env.fog_light_energy = 0.95
	env.fog_sun_scatter = 0.32
	env.fog_density = 0.0068
	env.fog_sky_affect = 0.55
	env.fog_height = 7.0
	env.fog_height_density = 0.01
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	# Branco mais alto = rolloff de highlight mais suave (pele/ceu nao
	# estouram no ACES); glow contido p/ nao lavar rosto em close.
	env.tonemap_white = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_strength = 0.65
	env.glow_bloom = 0.03
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.80
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = env
	ambiente.add_to_group("ambiente")  # qualidade liga/desliga o glow
	add_child(ambiente)
	_sol = DirectionalLight3D.new()
	var sol: DirectionalLight3D = _sol
	sol.name = "Sol"
	sol.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	sol.light_color = Color(1.0, 0.84, 0.64)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 70.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_blend_splits = true
	sol.directional_shadow_split_1 = 0.14
	sol.shadow_bias = 0.05
	sol.shadow_normal_bias = 1.2
	sol.shadow_blur = 1.1
	sol.add_to_group("sol")
	add_child(sol)
	# Preenchimento frio (ceu oposto ao sol), sem sombra.
	_luz_fria = DirectionalLight3D.new()
	_luz_fria.name = "CeuFrio"
	_luz_fria.rotation_degrees = Vector3(-42.0, 132.0, 0.0)
	_luz_fria.light_color = Color(0.45, 0.58, 0.85)
	_luz_fria.light_energy = 0.22
	_luz_fria.shadow_enabled = false
	add_child(_luz_fria)
	# Rebote quente do asfalto/terra (color bleeding): luz fraca vindo
	# de baixo, tinge fachadas sombreadas de ocre como GI faria.
	_luz_rebote = DirectionalLight3D.new()
	_luz_rebote.name = "ReboteChao"
	_luz_rebote.rotation_degrees = Vector3(58.0, -24.0, 0.0)
	_luz_rebote.light_color = Color(0.85, 0.62, 0.42)
	_luz_rebote.light_energy = 0.16
	_luz_rebote.shadow_enabled = false
	add_child(_luz_rebote)

func _base(x0: float, x1: float, z0: float, z1: float, cor: Color) -> void:
	C.caixa(self, "Base", Vector3((x0 + x1) * 0.5, -0.55, (z0 + z1) * 0.5),
		Vector3(x1 - x0, 1.1, z1 - z0), cor, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")


func _chao_e_rua() -> void:
	# Planta da Farolândia (reconhecível, sem copiar literalmente):
	# Av. Josino José de Almeida corre em X (rua principal do Capítulo 1);
	# Canal 3 (Av. Caçula Barreto) corta a oeste, Canal 4 (Josino/Adel
	# Nunes) ao norte, Canal 5 (Av. Dr. José Tomaz D'Ávila Nabuco) ao sul —
	# os três canais reais do Conjunto Augusto Franco. A base é segmentada
	# ao redor dos canais e do vão pra todos serem buracos físicos reais.
	var terra: Color = Color(0.38, 0.35, 0.3)
	C.caixa(self, "ChaoDistante", Vector3(14, -0.72, -1), Vector3(340, 0.2, 260), Color(0.36, 0.34, 0.3), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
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
		C.caixa(self, "AsfaltoJosino", Vector3(cx, -0.04, 6), Vector3(larg, 0.12, 8.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
		C.caixa(self, "CalcadaSul", Vector3(cx, 0.03, 0.4), Vector3(larg, 0.18, 3.0), Color(0.5, 0.48, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
		C.caixa(self, "CalcadaNorte", Vector3(cx, 0.03, 11.6), Vector3(larg, 0.18, 3.0), Color(0.48, 0.46, 0.42), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
		# Meio-fio só visual e rente à calçada: com colisão e topo a
		# 0,19m ele virava degrau de 17cm que travava a cápsula.
		C.caixa(self, "MeioFioSul", Vector3(cx, 0.05, 1.85), Vector3(larg, 0.18, 0.22), Color(0.62, 0.6, 0.56), false, Vector3.ZERO, 0.92, 0.0, 0.0, 0.0, "concreto")
		C.caixa(self, "MeioFioNorte", Vector3(cx, 0.05, 10.15), Vector3(larg, 0.18, 0.22), Color(0.62, 0.6, 0.56), false, Vector3.ZERO, 0.92, 0.0, 0.0, 0.0, "concreto")
	# Av. Murilo Dantas: avenida larga a leste, cruzando a Josino.
	C.caixa(self, "AsfaltoMurilo", Vector3(59, -0.04, 1.2), Vector3(8.4, 0.12, 45.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "CanteiroMurilo", Vector3(59, 0.1, 1.2), Vector3(1.1, 0.24, 45.4), Color(0.34, 0.4, 0.24), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	# Avenidas dos canais (Caçula Barreto / Adel Nunes / José Tomaz) com
	# ciclovia — marca registrada dos canais do Augusto Franco.
	C.caixa(self, "AvCaculaBarreto", Vector3(-24.4, -0.03, -2), Vector3(3.2, 0.12, 62), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "AvAdelNunes", Vector3(20, -0.03, 22.4), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "AvJoseTomaz", Vector3(20, -0.03, -19.9), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	for cic: Array in [[20.0, 20.55, 92.0, 0.0], [20.0, -18.05, 92.0, 0.0]]:
		C.caixa(self, "Ciclovia", Vector3(cic[0], 0.035, cic[1]), Vector3(cic[2], 0.03, 1.1), Color(0.5, 0.2, 0.16), false)
	C.caixa(self, "CicloviaCanal3", Vector3(-22.55, 0.035, -2), Vector3(1.1, 0.03, 62), Color(0.5, 0.2, 0.16), false)
	# Faixas desbotadas da Josino e da Murilo (MultiMesh: 1 draw call,
	# fora do grupo de vegetação pra não sumirem na qualidade Baixa).
	var malha_faixa := BoxMesh.new()
	malha_faixa.size = Vector3(2.0, 0.02, 0.22)
	var faixas: Array = []
	for i: int in 24:
		var px: float = -34.0 + float(i) * 4.2
		if (px > 11.5 and px < 16.5) or (px > -31.0 and px < -25.0):
			continue
		faixas.append(Transform3D(Basis.IDENTITY, Vector3(px, 0.03, 6.0)))
	for i: int in 10:
		faixas.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(59, 0.03, -19.0 + float(i) * 4.2)))
	C.multimesh(self, "FaixasRua", malha_faixa, Color(0.72, 0.69, 0.57), faixas, 70.0, "")
	# Manchas de queimado e rachaduras (mesma sequência de RNG de antes,
	# só muda o desenho: 2 MultiMesh em vez de 60 meshes).
	var malha_mancha := BoxMesh.new()
	malha_mancha.size = Vector3(1.0, 0.015, 1.0)
	var manchas: Array = []
	for i: int in 34:
		var pos_m := Vector3(_rng.randf_range(-24, 64), 0.035, _rng.randf_range(2.4, 9.6))
		var esc_m := Vector3(_rng.randf_range(0.8, 2.6), 1.0, _rng.randf_range(0.6, 1.8))
		manchas.append(Transform3D(Basis(Vector3.UP, deg_to_rad(_rng.randf_range(0, 180))).scaled(esc_m), pos_m))
	_depois(C.multimesh(self, "ManchasRua", malha_mancha, Color(0.08, 0.08, 0.08), manchas, 42.0, ""))
	var rachaduras: Array = []
	for i: int in 26:
		var pos_r := Vector3(_rng.randf_range(-24, 64), 0.032, _rng.randf_range(2.2, 9.8))
		var esc_r := Vector3(_rng.randf_range(1.2, 3.4), 0.8, 0.07)
		rachaduras.append(Transform3D(Basis(Vector3.UP, deg_to_rad(_rng.randf_range(0, 180))).scaled(esc_r), pos_r))
	_depois(C.multimesh(self, "RachadurasRua", malha_mancha, Color(0.05, 0.05, 0.05), rachaduras, 42.0, ""))
	# Juntas das calçadas (80 meshes -> 1 MultiMesh).
	var malha_junta := BoxMesh.new()
	malha_junta.size = Vector3(0.06, 0.012, 2.9)
	var juntas: Array = []
	for i: int in 40:
		var jx: float = -24.0 + float(i) * 2.2
		juntas.append(Transform3D(Basis.IDENTITY, Vector3(jx, 0.125, 0.4)))
		juntas.append(Transform3D(Basis.IDENTITY, Vector3(jx, 0.125, 11.6)))
	C.multimesh(self, "JuntasCalcada", malha_junta, Color(0.3, 0.29, 0.26), juntas, 42.0, "")


func _parede(nome: String, pos: Vector3, tam: Vector3, cor: Color, rot: Vector3 = Vector3.ZERO) -> void:
	# Parede com textura procedural (reboco sujo) — sem asset binário.
	C.caixa(self, nome, pos, tam, cor, true, rot, 0.95, 0.0, 0.0, 0.0, "reboco")


func _casa_marley() -> void:
	# Casa no MEIO do quarteirão (x=0), frente pra rua (+Z), destruída:
	# telhado desabado pra dentro, paredes rachadas, interior explorável.
	var parede: Color = Color(0.76, 0.68, 0.55)
	var parede_int: Color = Color(0.86, 0.82, 0.74)
	# Paredes laterais e fundo (altura 3,1m), frente com vão de porta/janela.
	_parede("CasaParedeE", Vector3(-4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaParedeD", Vector3(4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaFundo", Vector3(0, 1.55, -15), Vector3(9.3, 3.1, 0.3), parede)
	_parede("CasaFrenteE", Vector3(-3.1, 1.55, -7), Vector3(2.8, 3.1, 0.3), parede)
	_parede("CasaFrenteD", Vector3(3.2, 1.55, -7), Vector3(2.6, 3.1, 0.3), parede)
	_parede("CasaVerga", Vector3(0.1, 2.75, -7), Vector3(3.6, 0.7, 0.3), parede)
	# Janela quebrada na frente (vidro estilhaçado sem colisão fina).
	C.caixa(self, "JanelaQuebrada", Vector3(-3.1, 1.8, -6.82), Vector3(1.4, 1.1, 0.04), Color(0.5, 0.62, 0.68, 0.35), false, Vector3.ZERO, 0.15, 0.3, 0.0, 0.0, "vidro")
	# Divisórias internas com vãos (quarto/cozinha).
	_parede("Divisoria1", Vector3(-1.2, 1.4, -12.6), Vector3(0.22, 2.8, 4.8), parede_int)
	_parede("Divisoria2", Vector3(2.2, 1.4, -11.4), Vector3(4.4, 2.8, 0.22), parede_int)
	# Laje/telhado desabado inclinado sobre a sala (sem atravessar: tem colisão).
	C.caixa(self, "LajeCaida", Vector3(-1.6, 2.98, -9.4), Vector3(5.6, 0.22, 4.2), Color(0.52, 0.46, 0.4), true, Vector3(10, 0, -5), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "TelhaCaida", Vector3(2.8, 0.35, -8.6), Vector3(2.6, 0.16, 2.0), Color(0.6, 0.34, 0.24), true, Vector3(-6, 18, 4), 0.95, 0.0, 0.0, 0.0, "telha")
	# Móveis tombados/quebrados.
	C.caixa(self, "Sofa", Vector3(-2.9, 0.42, -9.2), Vector3(2.1, 0.75, 0.9), Color(0.32, 0.36, 0.42), true, Vector3(0, 12, 3), 0.98, 0.0, 0.0, 0.0, "tecido")
	C.caixa(self, "TVQuebrada", Vector3(-2.7, 0.5, -7.7), Vector3(1.25, 0.75, 0.08), Color(0.06, 0.07, 0.09), true, Vector3(72, 8, 0), 0.25, 0.2)
	C.caixa(self, "MesaCozinha", Vector3(3.1, 0.68, -13.4), Vector3(1.5, 0.09, 0.95), Color(0.45, 0.32, 0.2), true, Vector3(0, -9, 5), 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "GeladeiraCaida", Vector3(3.9, 0.42, -12.2), Vector3(0.75, 0.8, 1.7), Color(0.85, 0.86, 0.84), true, Vector3(0, 14, 0), 0.4, 0.3, 0.0, 0.0, "metal_ferrugem")
	C.caixa(self, "Cama", Vector3(-3.55, 0.35, -13.9), Vector3(1.5, 0.55, 2.1), Color(0.5, 0.46, 0.52), true, Vector3(0, 4, -2), 0.98, 0.0, 0.0, 0.7)
	C.caixa(self, "GuardaRoupa", Vector3(-4.0, 1.05, -11.6), Vector3(0.7, 2.1, 1.6), Color(0.4, 0.28, 0.18), true, Vector3(0, 0, 3), 0.85, 0.0, 0.0, 0.0, "madeira")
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
	# Luz de preenchimento do interior (frestas da laje caída depois;
	# na era antes vira só um respiro quente, as lâmpadas mandam).
	_luz_casa = OmniLight3D.new()
	_luz_casa.position = Vector3(0, 2.4, -10.5)
	_luz_casa.light_color = Color(1.0, 0.85, 0.66)
	_luz_casa.light_energy = 0.85
	_luz_casa.omni_range = 9.0
	add_child(_luz_casa)
	_entulho_casa()
	# Pertences SEM marcador: objetos reais nos cômodos.
	itens["mochila"] = _item_mochila(Vector3(-3.0, 0.72, -13.8))
	itens["faca"] = _item_faca(Vector3(3.0, 0.8, -13.3))
	itens["garrafa"] = _item_garrafa(Vector3(3.55, 0.8, -13.6))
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
	# Visual em lote MultiMesh (1 draw call pra ~180 pedaços), colisão
	# separada por pedaço. Mesma sequência de RNG da versão antiga.
	for i: int in quantidade:
		var tam: float = _rng.randf_range(0.3, 1.1)
		var pos: Vector3 = centro + Vector3(_rng.randf_range(-raio, raio), tam * 0.2, _rng.randf_range(-raio * 0.7, raio * 0.7))
		var tamanho := Vector3(tam, tam * 0.5, tam * 0.75)
		var cor: Color = Color(0.45, 0.42, 0.38).darkened(_rng.randf_range(0, 0.4))
		var rot := Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-9, 9))
		_peca_lote("EntulhoLote", pos, tamanho, rot, cor)
		_colisao_caixa("Entulho", pos, tamanho, rot)


func _casa_vizinha(x: float, cor: Color, destruida: float) -> void:
	# Casa simples com porta, janelas, telhado; destruida 0..1 inclina/derruba.
	var inclina: float = destruida * 3.5
	var corpo_casa: Node3D = C.caixa(self, "CasaVizinha", Vector3(x, 1.6, -11), Vector3(7.6, 3.2, 7.6), cor, true, Vector3(0, 0, inclina), 0.95, 0.0, 0.0, 0.0, "reboco")
	_casas_era.append({"no": corpo_casa, "pos_antes": Vector3(x, 1.6, -11), "rot_antes": Vector3.ZERO,
		"pos_depois": Vector3(x, 1.6, -11), "rot_depois": Vector3(0, 0, inclina)})
	var telhado_casa: Node3D = C.telhado(self, "Telhado", Vector3(x, 3.2 - destruida * 0.9, -11), 8.2, 1.35, 8.2,
		Color(0.58, 0.33, 0.24), true, Vector3(destruida * 10.0, 0, inclina * 1.6))
	_casas_era.append({"no": telhado_casa, "pos_antes": Vector3(x, 3.2, -11), "rot_antes": Vector3.ZERO,
		"pos_depois": Vector3(x, 3.2 - destruida * 0.9, -11), "rot_depois": Vector3(destruida * 10.0, 0, inclina * 1.6)})
	C.caixa(self, "PortaCasa", Vector3(x - 1.6, 1.05, -7.15), Vector3(0.95, 2.1, 0.08), Color(0.35, 0.22, 0.14), false)
	for lado: float in [-2.4, 1.8]:
		var janela: Node3D = C.caixa(self, "JanelaCasa", Vector3(x + lado, 1.9, -7.16), Vector3(1.15, 1.05, 0.06),
			Color(0.16, 0.2, 0.24) if destruida > 0.4 else Color(0.45, 0.58, 0.64), false, Vector3.ZERO, 0.2, 0.3)
		_janelas_era.append({"no": janela.get_child(0) as MeshInstance3D,
			"mat_antes": C.material(Color(1.0, 0.8, 0.5), 0.4, 0.0, 0.9),
			"mat_depois": (janela.get_child(0) as MeshInstance3D).material_override})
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
			Vector3(0, 0, _rng.randf_range(-1.5, 1.5)), 0.95, 0.0, 0.0, 0.0, "reboco")
		var janelas_predio: Array = []
		for j: int in 4:
			janelas_predio.append(Transform3D(Basis.IDENTITY, Vector3(x - 3.3 + float(j) * 2.2, _rng.randf_range(1.8, alt - 0.8), 14.95)))
		var malha_janela_predio := BoxMesh.new()
		malha_janela_predio.size = Vector3(1.2, 1.3, 0.06)
		C.multimesh(self, "JanelasPredioNorte", malha_janela_predio, Color(0.14, 0.17, 0.2), janelas_predio, 80.0, "")
	# Porta de madeira solta (a futura ponte), encostada na casa vizinha.
	porta = Node3D.new()
	porta.name = "PortaMadeira"
	porta.position = pos_porta_inicial
	porta.rotation_degrees = Vector3(-14, 8, 0)
	add_child(porta)
	C.caixa(porta, "FolhaPorta", Vector3(0, 1.3, 0), Vector3(1.05, 2.6, 0.07), Color(0.42, 0.28, 0.17), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	for i: int in 3:
		C.caixa(porta, "TravePorta", Vector3(0, 0.45 + float(i) * 0.85, 0.055), Vector3(0.95, 0.12, 0.03), Color(0.34, 0.21, 0.13), false, Vector3.ZERO, 0.9, 0.0, 0.0, 0.0, "madeira")
	C.esfera(porta, "Macaneta", Vector3(0.4, 1.25, 0.09), 0.045, Color(0.6, 0.55, 0.4), Vector3.ONE, false, 0.35)


func _carro(pos: Vector3, rot_y: float, cor: Color, queimado: bool) -> void:
	var carro := Node3D.new()
	carro.position = pos
	carro.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(carro)
	var corpo_cor: Color = Color(0.09, 0.09, 0.1) if queimado else cor
	C.caixa(carro, "Carroceria", Vector3(0, 0.55, 0), Vector3(4.1, 0.75, 1.75), corpo_cor.lightened(0.3) if queimado else corpo_cor, true, Vector3.ZERO, 0.55, 0.45, 0.0, 0.0, "metal_ferrugem")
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
	C.cilindro(arvore, "TroncoCaido", Vector3(0, 0.32, 0), 0.16, 0.26, 5.2, Color(0.3, 0.21, 0.14), true, Vector3(0, 0, 88), 10, 0.95, "tronco")
	for i: int in 4:
		C.esfera(arvore, "CopaSeca", Vector3(2.4 + _rng.randf_range(-0.7, 0.9), 0.7 + _rng.randf_range(0, 0.6), _rng.randf_range(-0.9, 0.9)),
			_rng.randf_range(0.8, 1.25), Color(0.42, 0.44, 0.28).darkened(_rng.randf_range(0, 0.3)), Vector3(1, 0.75, 1), true, 0.98, "folhagem")


func _arvore_em_pe(pos: Vector3, viva: bool) -> void:
	C.cilindro(self, "Tronco", pos + Vector3(0, 1.7, 0), 0.14, 0.24, 3.4, Color(0.32, 0.23, 0.15), true, Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3)), 10, 0.95, "tronco")
	var cor_copa: Color = Color(0.2, 0.38, 0.16) if viva else Color(0.36, 0.32, 0.18)
	for i: int in 3:
		C.esfera(self, "Copa", pos + Vector3(_rng.randf_range(-0.8, 0.8), 3.9 + float(i) * 0.55, _rng.randf_range(-0.8, 0.8)),
			_rng.randf_range(1.1, 1.6), cor_copa.lerp(Color.WHITE, 0.3).darkened(_rng.randf_range(0, 0.25)), Vector3(1, 0.8, 1), false, 0.98, "folhagem")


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
	C.caixa(self, "PredioDesabadoOeste", Vector3(-17.5, 2.2, 6), Vector3(6.5, 4.4, 13.6), Color(0.42, 0.39, 0.36), true, Vector3(4, 9, -6), 0.95, 0.0, 0.0, 0.0, "concreto")
	_entulho(Vector3(-15.5, 0, 6), 16, 2.8)
	# Selos de entulho nas calçadas (antes dava pra contornar o prédio
	# pelas pontas; o quintal das casas continua aberto até o Canal 3).
	C.caixa(self, "Entulho", Vector3(-16.8, 0.85, 0.1), Vector3(3.4, 1.7, 2.6), Color(0.44, 0.41, 0.37), true, Vector3(5, 12, -4))
	C.caixa(self, "Entulho", Vector3(-16.8, 0.85, 12.1), Vector3(3.4, 1.7, 2.6), Color(0.44, 0.41, 0.37), true, Vector3(-4, -9, 5))
	# LIMITE LESTE depois do mercado: carros empilhados + entulho.
	_carro(Vector3(47, 0, 4.5), 88.0, Color(0.3, 0.3, 0.32), true)
	_carro(Vector3(47.4, 1.15, 7.6), 96.0, Color(0.4, 0.2, 0.16), true)
	_entulho(Vector3(46.5, 0, 6), 14, 2.6)
	# LIMITE SUL: muros dos quintais atrás das casas, com abertura no beco
	# da Rua Agenor Machado (x 29,5..33,5) que desce pro Canal 5.
	C.caixa(self, "MuroSulOeste", Vector3(-0.5, 1.1, -16.6), Vector3(60, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
	C.caixa(self, "MuroSulLeste", Vector3(50, 1.1, -16.6), Vector3(33, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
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
		# Borda rachada só visual: com colisão ela virava degrau atravessado
		# nas duas pontas da porta-ponte.
		C.caixa(self, "BordaVala", Vector3(14.0 + lado * 1.18, 0.02, 6), Vector3(0.5, 0.16, 9.6), Color(0.2, 0.19, 0.18), false, Vector3(0, 0, lado * 7.0))
	# Rampa de entulho dentro da vala (saída se cair): sobe do fundo
	# (z=3,6, y=-1,5) até a calçada sul (z=0,8, y=0,05), inclinação ~28°.
	# A antiga subia pro meio da vala e não saía — softlock medido.
	C.rampa(self, "RampaVala", Vector3(14.0, -1.72, 2.35), 1.9, 2.9, 2.0, Color(0.42, 0.38, 0.33), 0.0)
	C.caixa(self, "EntulhoVala", Vector3(14.0, -1.45, 8.9), Vector3(1.7, 0.55, 1.6), Color(0.4, 0.37, 0.32), true, Vector3(6, 14, 0))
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
	var fachada: Color = Color(0.56, 0.52, 0.47)
	C.caixa(self, "MercadoParedeE", Vector3(34.2, 2.4, -11), Vector3(0.4, 4.8, 10), fachada)
	C.caixa(self, "MercadoParedeD", Vector3(43.8, 2.4, -11), Vector3(0.4, 4.8, 10), fachada)
	C.caixa(self, "MercadoFundo", Vector3(39, 2.4, -16), Vector3(10, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoFrenteE", Vector3(35.4, 2.4, -6), Vector3(2.8, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoFrenteD", Vector3(42.6, 2.4, -6), Vector3(2.8, 4.8, 0.4), fachada)
	C.caixa(self, "MercadoVerga", Vector3(39, 4.1, -6), Vector3(4.6, 1.4, 0.4), fachada)
	C.caixa(self, "MercadoTelhado", Vector3(39, 5.0, -11), Vector3(10.4, 0.3, 10.6), Color(0.38, 0.38, 0.4), true, Vector3(2.5, 0, -1.5), 0.9, 0.2, 0.0, 0.0, "metal_ferrugem")
	# Letreiro grande.
	C.placa(self, "MERCADO ULTRA", Vector3(39, 4.15, -5.72), 0.0, 150, Color(1.0, 0.85, 0.3), Color(0.62, 0.14, 0.12))
	# Vitrines quebradas e porta de enrolar meio aberta/torta.
	for lado: float in [-1.0, 1.0]:
		C.caixa(self, "Vitrine", Vector3(39.0 + lado * 3.55, 1.5, -5.78), Vector3(2.4, 2.6, 0.06), Color(0.32, 0.42, 0.48, 0.24), false, Vector3.ZERO, 0.15, 0.3, 0.0, 0.0, "vidro")
	C.caixa(self, "PortaEnrolar", Vector3(39, 2.88, -5.85), Vector3(4.3, 1.65, 0.09), Color(0.55, 0.57, 0.6), true, Vector3(0, 0, 2.5), 0.45, 0.6, 0.0, 0.0, "metal_ferrugem")
	# Interior escuro visível: prateleiras tombadas.
	for i: int in 3:
		C.caixa(self, "Prateleira", Vector3(36.6 + float(i) * 2.4, 0.8, -10.5), Vector3(1.9, 1.6, 0.5),
			Color(0.42, 0.4, 0.38), true, Vector3(_rng.randf_range(-7, 7), _rng.randf_range(-12, 12), _rng.randf_range(-5, 5)))
	# Interior explorável: piso, balcão, freezer tombado, produtos caídos.
	C.caixa(self, "PisoMercado", Vector3(39, 0.04, -11), Vector3(9.4, 0.09, 9.6), Color(0.58, 0.57, 0.54), true, Vector3.ZERO, 0.5, 0.0, 0.0, 0.0, "ceramica")
	C.caixa(self, "BalcaoMercado", Vector3(36.2, 0.55, -7.6), Vector3(2.6, 1.1, 0.8), Color(0.7, 0.73, 0.76), true, Vector3(0, 4, 0), 0.5, 0.4, 0.0, 0.0, "metal_ferrugem")
	C.caixa(self, "CaixaRegistradora", Vector3(35.7, 1.28, -7.6), Vector3(0.45, 0.35, 0.4), Color(0.2, 0.2, 0.22), false, Vector3(0, 18, 6), 0.5, 0.4)
	C.caixa(self, "FreezerTombado", Vector3(42.3, 0.45, -9.2), Vector3(1.9, 0.85, 0.9), Color(0.88, 0.9, 0.9), true, Vector3(0, -14, 4), 0.4, 0.35, 0.0, 0.0, "metal_ferrugem")
	for i: int in 8:
		C.caixa(self, "ProdutoCaido", Vector3(37.4 + float(i % 4) * 0.85, 0.16, -8.9 - float(i / 4) * 1.3),
			Vector3(0.32, 0.22, 0.24), [Color(0.75, 0.55, 0.25), Color(0.5, 0.65, 0.4), Color(0.7, 0.35, 0.3), Color(0.4, 0.55, 0.75)][i % 4],
			false, Vector3(0, float(i) * 39.0, 0))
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
	C.placa(self, "Av. Dr. José Tomaz · Canal 5", Vector3(31.5, 2.8, -18.2), 180.0, 52)
	C.cilindro(self, "PostePlaca5", Vector3(4.0, 1.5, 20.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "Av. Adel Nunes · Canal 4", Vector3(4.0, 2.8, 20.6), 180.0, 56)
	for px: float in [-12.0, 2.0, 24.0, 38.0]:
		C.cilindro(self, "Poste", Vector3(px, 3.1, 11.2), 0.09, 0.12, 6.2, Color(0.42, 0.4, 0.38), true,
			Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-6, 6)), 10)
		C.caixa(self, "BracoPoste", Vector3(px + 0.7, 6.0, 10.6), Vector3(1.6, 0.09, 0.09), Color(0.35, 0.35, 0.36), false)
		# Luminária acesa na noite do prólogo (emissiva, sem custo de luz).
		var luminaria: Node3D = C.esfera(self, "LuminariaPoste", Vector3(px + 1.42, 5.88, 10.6), 0.17, Color(1.0, 0.82, 0.52), Vector3(1.25, 0.62, 1), false, 0.5)
		(luminaria.get_child(0) as MeshInstance3D).material_override = C.material(Color(1.0, 0.82, 0.52), 0.5, 0.0, 1.8)
		_antes(luminaria)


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
	_agua_mat.roughness = 0.16
	_agua_mat.metallic = 0.25
	_agua_mat.metallic_specular = 0.7
	var conj_agua: Dictionary = Visual.conjunto("generico")
	_agua_mat.normal_enabled = true
	_agua_mat.normal_texture = conj_agua["normal"]
	_agua_mat.normal_scale = 0.45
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
	C.caixa(self, nome + "Leito", Vector3(14, -2.15, zc), Vector3(108, 0.3, 4.4), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "pedra")
	var agua := MeshInstance3D.new()
	agua.name = nome + "Agua"
	var malha_agua := BoxMesh.new()
	malha_agua.size = Vector3(108, 0.08, 3.1)
	agua.mesh = malha_agua
	agua.material_override = _agua_mat
	agua.position = Vector3(14, -1.78, zc)
	add_child(agua)
	# Margem de saída das rampas: Canal 5 sai pro norte (lado do bairro),
	# Canal 4 sai pro sul (idem). Mureta/talude abrem SÓ nesse lado nas
	# rampas; caçamba (x=31,5) e ponte da Murilo (x=59) abrem dos dois.
	var lado_saida: float = 1.0 if zc < 0.0 else -1.0
	for lado: float in [-1.0, 1.0]:
		for seg: int in 20:
			var sx: float = -37.0 + float(seg) * 5.4
			var na_rampa: bool = lado == lado_saida and (absf(sx + 8.0) < 3.4 or absf(sx - 38.0) < 3.4)
			if na_rampa or absf(sx - 31.5) < 3.4 or absf(sx - 59.0) < 5.0:
				continue
			_peca_lote("TaludeLote", Vector3(sx, -1.0, zc + lado * 1.95), Vector3(5.4, 0.28, 1.7), Vector3(-lado * 38.0, 0, 0), concreto)
			_colisao_caixa(nome + "Talude", Vector3(sx, -1.0, zc + lado * 1.95), Vector3(5.4, 0.28, 1.7), Vector3(-lado * 38.0, 0, 0))
		for i: int in 18:
			var mx: float = -36.0 + float(i) * 5.6
			if _rng.randf() < 0.22:
				continue  # trecho de mureta derrubado pela explosão
			var abertura_rampa: bool = lado == lado_saida and (absf(mx + 8.0) < 2.6 or absf(mx - 38.0) < 2.6)
			if absf(mx - 31.5) < 3.2 or absf(mx - 59.0) < 4.6 or abertura_rampa:
				continue  # abertura nas travessias (caçamba/pontes/rampas)
			var giro_mureta: float = _rng.randf_range(-2, 2)
			_peca_lote("MuretaLote", Vector3(mx, 0.32, zc + lado * 2.25), Vector3(5.2, 0.64, 0.22), Vector3(0, 0, giro_mureta), concreto.darkened(0.08))
			_colisao_caixa(nome + "Mureta", Vector3(mx, 0.32, zc + lado * 2.25), Vector3(5.2, 0.64, 0.22), Vector3(0, 0, giro_mureta))
	# Rampas de entulho pra sair se cair (duas por canal): sobem do leito
	# (y=-2) até a margem do bairro em ~24°. A versão antiga era uma laje
	# flutuando com a ponta baixa enterrada na margem — do leito não dava
	# pra subir nela (softlock medido no harness).
	for rx: float in [-8.0, 38.0]:
		# Cunha: pé no leito (y=-2), topo na margem do bairro (y=0,1).
		C.rampa(self, nome + "RampaSaida", Vector3(rx, -2.02, zc + lado_saida * 0.95), 2.6, 3.6, 2.7,
			Color(0.42, 0.38, 0.33), 180.0 if lado_saida > 0.0 else 0.0)


func _canal_vertical(xc: float, nome: String) -> void:
	var concreto: Color = Color(0.52, 0.5, 0.46)
	C.caixa(self, nome + "Leito", Vector3(xc, -2.15, -1), Vector3(4.4, 0.3, 78), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "pedra")
	var agua := MeshInstance3D.new()
	agua.name = nome + "Agua"
	var malha_agua := BoxMesh.new()
	malha_agua.size = Vector3(3.1, 0.08, 78)
	agua.mesh = malha_agua
	agua.material_override = _agua_mat
	agua.position = Vector3(xc, -1.78, -1)
	add_child(agua)
	for lado: float in [-1.0, 1.0]:
		_peca_lote("TaludeLote", Vector3(xc + lado * 1.95, -1.0, -1), Vector3(1.7, 0.28, 78), Vector3(0, 0, lado * 38.0), concreto)
		_colisao_caixa(nome + "Talude", Vector3(xc + lado * 1.95, -1.0, -1), Vector3(1.7, 0.28, 78), Vector3(0, 0, lado * 38.0))
		for i: int in 13:
			var mz: float = -34.0 + float(i) * 5.6
			if _rng.randf() < 0.22 or absf(mz - 6.0) < 4.6:
				continue  # abertura na ponte da Josino
			if lado > 0.0 and absf(mz - 14.0) < 2.6:
				continue  # abertura na rampa de saída (margem leste)
			var giro_mureta_v: float = _rng.randf_range(-2, 2)
			_peca_lote("MuretaLote", Vector3(xc + lado * 2.25, 0.32, mz), Vector3(0.22, 0.64, 5.2), Vector3(giro_mureta_v, 0, 0), concreto.darkened(0.08))
			_colisao_caixa(nome + "Mureta", Vector3(xc + lado * 2.25, 0.32, mz), Vector3(0.22, 0.64, 5.2), Vector3(giro_mureta_v, 0, 0))
	# Rampa de saída pro leste (bairro), do leito à margem em ~24°.
	C.rampa(self, nome + "RampaSaida", Vector3(xc + 1.3, -2.02, 14.0), 2.8, 3.6, 3.25,
		Color(0.42, 0.38, 0.33), -90.0)


func _pontes_e_cacamba() -> void:
	var concreto: Color = Color(0.55, 0.53, 0.49)
	# Ponte do Canal 3 na Josino: QUEBRADA no meio — bloqueio físico do oeste.
	C.caixa(self, "PonteCanal3Oeste", Vector3(-31.6, -0.06, 6), Vector3(3.4, 0.35, 8.4), concreto, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "PonteCanal3Caida", Vector3(-28.2, -1.25, 6), Vector3(4.6, 0.32, 7.6), concreto.darkened(0.15), true, Vector3(0, 4, -13), 0.95, 0.0, 0.0, 0.0, "concreto")
	_entulho(Vector3(-28, -1.6, 6), 10, 1.8)
	# Ponte do Canal 4 na Murilo: íntegra, mas o norte está soterrado.
	C.caixa(self, "PonteCanal4", Vector3(59, -0.06, 26), Vector3(8.4, 0.35, 5.2), concreto, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "PredioDesabadoNorte", Vector3(59, 2.4, 32.5), Vector3(11, 4.8, 6), Color(0.44, 0.41, 0.38), true, Vector3(-5, 7, 4), 0.95, 0.0, 0.0, 0.0, "concreto")
	_entulho(Vector3(59, 0, 29.6), 14, 2.6)
	# Ponte do Canal 5 na Murilo: quebrada (sul fechado por ali).
	C.caixa(self, "PonteCanal5Caida", Vector3(59, -1.3, -23.5), Vector3(7.6, 0.32, 4.8), concreto.darkened(0.15), true, Vector3(11, -3, 0), 0.95, 0.0, 0.0, 0.0, "concreto")
	# Pontes inteiras na era antes (depois estão caídas, acima).
	var pontes_antes := Node3D.new()
	pontes_antes.name = "PontesAntes"
	add_child(pontes_antes)
	_antes(pontes_antes)
	C.caixa(pontes_antes, "PonteCanal3Antes", Vector3(-28, -0.06, 6), Vector3(4.6, 0.35, 8.4), concreto, false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(pontes_antes, "PonteCanal5Antes", Vector3(59, -0.06, -23.5), Vector3(8.4, 0.35, 5.2), concreto, false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "concreto")
	for lado_p: float in [-1.0, 1.0]:
		C.caixa(pontes_antes, "GuardaPonteAntes", Vector3(-28, 0.45, 6.0 + lado_p * 4.0), Vector3(4.6, 0.65, 0.18), concreto.darkened(0.08), false)
		C.caixa(pontes_antes, "GuardaPonteAntes", Vector3(59.0 + lado_p * 4.0, 0.45, -23.5), Vector3(0.18, 0.65, 5.2), concreto.darkened(0.08), false)
	# Guarda-corpo quebrado da ponte íntegra do Canal 4.
	for lado_g: float in [-1.0, 1.0]:
		C.caixa(self, "GuardaPonteCanal4", Vector3(59.0 + lado_g * 4.0, 0.4, 26), Vector3(0.18, 0.6, 5.2), concreto.darkened(0.1), true, Vector3(0, 0, lado_g * 3.0))
	# Cano de esgoto saindo do talude do Canal 5 + escada de manutenção.
	C.cilindro(self, "CanoEsgoto", Vector3(8.0, -0.9, -21.9), 0.34, 0.34, 1.1, Color(0.5, 0.48, 0.44), false, Vector3(90, 0, 0), 14, 0.8)
	C.caixa(self, "FioAguaEsgoto", Vector3(8.0, -1.45, -22.35), Vector3(0.3, 0.75, 0.08), Color(0.35, 0.45, 0.42, 0.7), false, Vector3.ZERO, 0.2, 0.1)
	for i: int in 5:
		C.cilindro(self, "DegrauEscadaCanal", Vector3(12.5, -1.7 + float(i) * 0.42, -21.62), 0.025, 0.025, 0.55, Color(0.55, 0.4, 0.28), false, Vector3(0, 0, 90), 8, 0.5)
	# CAÇAMBA atravessada no Canal 5 (beco da Agenor Machado): a travessia
	# opcional pra Praça Acrísio Garcez. Tampa de entulho nivelada por cima.
	var cacamba := Node3D.new()
	cacamba.name = "CacambaCanal5"
	cacamba.position = Vector3(31.5, 0, -23.5)
	add_child(cacamba)
	C.caixa(cacamba, "CacambaCorpo", Vector3(0, -0.85, 0), Vector3(2.3, 1.5, 5.6), Color(0.8, 0.55, 0.3), true, Vector3.ZERO, 0.6, 0.55, 0.0, 0.0, "metal_ferrugem")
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
	_bloco_conjunto(Vector3(-38.8, 0, 17.5), 0.0, Color(0.72, 0.64, 0.52), 0.25)
	_bloco_conjunto(Vector3(49, 0, 17.5), 0.0, Color(0.66, 0.6, 0.55), 0.4)
	_bloco_conjunto(Vector3(-38.8, 0, -12.5), 0.0, Color(0.68, 0.58, 0.5), 0.55)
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
	_praca(Vector3(-36.5, 0, 4.0), "Praça do Triângulo", 12.0)
	# UNIT (Universidade Tiradentes) a leste da Murilo — marco do bairro.
	_unit()
	# Farol antigo ao longe, nordeste, na Praça Tenente Domingues Fontes.
	_farol_distante(Vector3(63, 0, 33))
	# Silhuetas de fundo (decorativo distante, some na qualidade Baixa).
	for i: int in 10:
		var bx: float = -38.0 + float(i) * 11.5
		var alt: float = _rng.randf_range(9.0, 20.0)
		var fundo: Node3D = C.caixa(self, "SilhuetaFundo", Vector3(bx, alt * 0.5, 36.5), Vector3(9, alt, 7),
			Color(0.45, 0.44, 0.46).darkened(_rng.randf_range(0, 0.2)), false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.3)
		fundo.add_to_group("decor_distante")
	for i: int in 6:
		var alt2: float = _rng.randf_range(8.0, 16.0)
		var fundo2: Node3D = C.caixa(self, "SilhuetaFundoSul", Vector3(-30.0 + float(i) * 16.0, alt2 * 0.5, -38.5), Vector3(10, alt2, 7),
			Color(0.46, 0.45, 0.47).darkened(_rng.randf_range(0, 0.2)), false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.3)
		fundo2.add_to_group("decor_distante")


func _casa_sobrado(x: float, z: float, cor: Color, destruida: float) -> void:
	# Sobrado de 2 pavimentos com varanda, telhado de duas águas e portão.
	var corpo: Node3D = C.caixa(self, "Sobrado", Vector3(x, 3.0, z), Vector3(7.4, 6.0, 7.4), cor, true,
		Vector3(0, 0, destruida * 2.2), 0.95, 0.0, 0.0, 0.0, "reboco")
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
	C.caixa(bloco, "BlocoCorpo", Vector3(0, 6.0, 0), Vector3(16, 12, 8), cor, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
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
	C.multimesh(bloco, "JanelasBloco", malha_janela, Color(0.42, 0.55, 0.62), janelas_vivas, 75.0, "")
	C.multimesh(bloco, "JanelasBlocoQuebradas", malha_janela, Color(0.1, 0.12, 0.15), janelas_quebradas, 75.0, "")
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
	C.caixa(self, "VitrineLoja", Vector3(x - 1.4, 1.35, 14.92), Vector3(2.6, 2.3, 0.06), Color(0.45, 0.58, 0.62, 0.3), false, Vector3.ZERO, 0.15, 0.3, 0.0, 0.0, "vidro")
	C.caixa(self, "PortaLoja", Vector3(x + 1.7, 1.1, 14.92), Vector3(1.1, 2.2, 0.08), Color(0.25, 0.25, 0.28), false, Vector3.ZERO, 0.4, 0.5)
	_entulho(Vector3(x, 0, 13.6), 5, 1.8)


func _quadra(centro: Vector3) -> void:
	C.caixa(self, "QuadraPiso", centro + Vector3(0, 0.04, 0), Vector3(13, 0.1, 6.4), Color(0.36, 0.42, 0.38), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "concreto")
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


func _praca(centro: Vector3, nome: String, largura: float = 17.0) -> void:
	C.caixa(self, "PracaPiso", centro + Vector3(0, 0.05, 0), Vector3(largura, 0.12, 10), Color(0.55, 0.52, 0.46), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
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
	C.caixa(self, "UnitBloco", pos + Vector3(0, 5.0, 0), Vector3(7, 10, 20), Color(0.74, 0.7, 0.64), true, Vector3.ZERO, 0.9, 0.0, 0.0, 0.0, "reboco")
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
	_casas_era.append({"no": farol, "pos_antes": pos, "rot_antes": Vector3.ZERO,
		"pos_depois": pos, "rot_depois": Vector3(2.5, 0, 4.0)})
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
	_vegetacao_extra()


func _copa(pai: Node3D, pos: Vector3, raio: float, cor: Color, escala: Vector3 = Vector3.ONE) -> void:
	var copa := Node3D.new()
	copa.name = "CopaRaiz"
	copa.set_meta("rotulo", "Copa")
	copa.position = pos
	pai.add_child(copa)
	# Malha irregular deslocada (~150 tris, cor de vertice base->topo)
	# em vez da esfera 18x12 (~470 tris, silhueta de bola). Unitária e
	# escalada aqui: _fundir_estaticos junta as copas em MultiMesh com
	# cor por instancia e o vento do shader (fase por posicao) assume
	# o balanco que era rotacao no _process.
	var mi := MeshInstance3D.new()
	mi.name = "Copa"
	mi.set_meta("rotulo", "Copa")
	mi.mesh = Visual.malha_copa(_rng.randi())
	mi.scale = escala * raio
	mi.rotation.y = _rng.randf_range(0.0, TAU)
	# Sem normal map: a malha procedural nao tem tangentes (normal
	# map escurecia a copa inteira) e o relevo vem da cor de vertice.
	mi.material_override = Visual.material_vento(
		"folhagem", cor.lerp(Color.WHITE, 0.25), 0.03, 1.0, 3.4, 0.0, null, false)
	mi.add_to_group("visual_vento")
	copa.add_child(mi)
	_copas.append(copa)


func _mangueira(pos: Vector3, viva: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	var cor_tronco: Color = Color(0.32, 0.23, 0.15) if viva else Color(0.12, 0.1, 0.09)
	C.cilindro(arvore, "TroncoMangueira", Vector3(0, 1.6, 0), 0.2, 0.34, 3.2, cor_tronco, true, Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4)), 10, 0.95, "tronco")
	for i: int in 3:
		C.cilindro(arvore, "Galho", Vector3(_rng.randf_range(-0.7, 0.7), 3.3, _rng.randf_range(-0.7, 0.7)), 0.06, 0.12, 1.8, cor_tronco, false,
			Vector3(_rng.randf_range(-38, 38), 0, _rng.randf_range(-38, 38)), 8)
	if viva:
		for i: int in 4:
			_copa(arvore, Vector3(_rng.randf_range(-1.3, 1.3), 4.3 + _rng.randf_range(0, 0.9), _rng.randf_range(-1.3, 1.3)),
				_rng.randf_range(1.5, 2.1), Color(0.16, 0.34, 0.13).darkened(_rng.randf_range(0, 0.25)), Vector3(1.15, 0.72, 1.15))
	else:
		# Queimada perto do epicentro: galhos finos carbonizados, sem copa.
		for i: int in 4:
			C.cilindro(arvore, "Galho", Vector3(_rng.randf_range(-0.9, 0.9), 3.9, _rng.randf_range(-0.9, 0.9)), 0.02, 0.06, 1.6, cor_tronco, false,
				Vector3(_rng.randf_range(-55, 55), 0, _rng.randf_range(-55, 55)), 6)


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
	else:
		# Coqueiro queimado: palhas secas penduradas, marrons.
		var topo_morto := Vector3(curva, 8.1, 0)
		for i: int in 5:
			var folha_morta := Node3D.new()
			folha_morta.position = topo_morto
			folha_morta.rotation = Vector3(0, TAU * float(i) / 5.0 + 0.4, 0)
			arvore.add_child(folha_morta)
			C.caixa(folha_morta, "FolhaCoqueiro", Vector3(0.85, -0.75, 0), Vector3(1.9, 0.04, 0.3),
				Color(0.32, 0.24, 0.14).darkened(_rng.randf_range(0, 0.3)), false, Vector3(0, 0, -52))


func _flamboyant(pos: Vector3, vivo: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	C.cilindro(arvore, "TroncoFlamboyant", Vector3(0, 1.4, 0), 0.16, 0.3, 2.8, Color(0.34, 0.25, 0.17), true, Vector3(3, 0, -4), 10, 0.95, "tronco")
	if vivo:
		for i: int in 5:
			_copa(arvore, Vector3(_rng.randf_range(-1.9, 1.9), 3.6 + _rng.randf_range(0, 0.5), _rng.randf_range(-1.4, 1.4)),
				_rng.randf_range(1.2, 1.7), Color(0.55, 0.2, 0.1) if i % 2 == 0 else Color(0.22, 0.38, 0.15), Vector3(1.25, 0.5, 1.1))
	else:
		for i: int in 4:
			C.cilindro(arvore, "Galho", Vector3(_rng.randf_range(-1.2, 1.2), 3.4, _rng.randf_range(-0.8, 0.8)), 0.02, 0.07, 1.9, Color(0.14, 0.11, 0.09), false,
				Vector3(_rng.randf_range(-60, 60), 0, _rng.randf_range(-60, 60)), 6)


func _amendoeira(pos: Vector3, viva: bool) -> void:
	var arvore := Node3D.new()
	arvore.position = pos
	add_child(arvore)
	var cor_tronco: Color = Color(0.36, 0.27, 0.18) if viva else Color(0.13, 0.11, 0.1)
	C.cilindro(arvore, "TroncoAmendoeira", Vector3(0, 1.9, 0), 0.13, 0.22, 3.8, cor_tronco, true, Vector3.ZERO, 10, 0.95, "tronco")
	if viva:
		for i: int in 3:
			_copa(arvore, Vector3(0, 3.6 + float(i) * 0.85, 0), 1.7 - float(i) * 0.32,
				Color(0.24, 0.4, 0.16).darkened(float(i) * 0.06), Vector3(1.15, 0.42, 1.15))
	else:
		# Amendoeira queimada: andares de galhos nus carbonizados.
		for i: int in 3:
			for j: int in 3:
				C.cilindro(arvore, "Galho", Vector3(_rng.randf_range(-0.7, 0.7), 3.5 + float(i) * 0.8, _rng.randf_range(-0.7, 0.7)),
					0.015, 0.05, 1.5 - float(i) * 0.25, cor_tronco, false,
					Vector3(_rng.randf_range(-65, 65), 0, _rng.randf_range(-65, 65)), 6)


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
	var mmi_mato: MultiMeshInstance3D = C.multimesh(self, "MatoCanais", malha, Color(0.26, 0.38, 0.18), pontos, 60.0,
		"vegetacao_densa", [], Visual.material_vento("folhagem", Color(0.3, 0.42, 0.22), 0.035, 0.7, 3.2))
	mmi_mato.add_to_group("visual_vento")


func _grama_multimesh() -> void:
	# Tufos de grama 3D (planos cruzados alpha-scissor com laminas
	# procedurais + vento) nos lotes, pracas e calcadas quebradas.
	var malha: ArrayMesh = Visual.malha_grama(0.55, 0.36)
	var pontos: Array = []
	var cores_grama: Array = []
	for i: int in 1500:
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
		var esc: float = _rng.randf_range(0.6, 1.25)
		pontos.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * esc), pos - Vector3(0, 0.2, 0)))
		cores_grama.append(Color(1, 1, 1).lerp(Color(1.15, 1.02, 0.72), _rng.randf()))
	var mmi_grama: MultiMeshInstance3D = C.multimesh(self, "Grama", malha, Color.WHITE, pontos, 42.0,
		"vegetacao_densa", cores_grama,
		Visual.material_vento("folhagem", Color.WHITE, 0.055, 0.44, 1.0, 0.42, Visual.textura_grama(), false))
	mmi_grama.add_to_group("visual_vento")


func _pedras_multimesh() -> void:
	# Pedras subdivididas/deslocadas (tessellation nao existe no Mobile;
	# a forma vem da malha + normal/parallax do material).
	var malha: ArrayMesh = Visual.malha_rocha(0.3, 4242)
	var pontos: Array = []
	for i: int in 300:
		var pos := Vector3(_rng.randf_range(-25, 65), 0.08, _rng.randf_range(-19, 22))
		if pos.z > 1.8 and pos.z < 10.2 and pos.x > 12.4 and pos.x < 15.6:
			continue  # não flutuar sobre o vão
		var esc: float = _rng.randf_range(0.5, 1.8)
		pontos.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0, TAU), _rng.randf_range(-0.4, 0.4))).scaled(Vector3.ONE * esc), pos))
	C.multimesh(self, "Pedras", malha, Color(0.44, 0.41, 0.37), pontos, 48.0,
		"vegetacao_densa", [], Visual.material_superficie("pedra", Color(0.44, 0.41, 0.37), 1.6))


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
	# Fios entre postes com catenária (MultiMesh, vale pras duas eras:
	# antes íntegros, depois caídos pelo mesmo desenho).
	var fios: Array = []
	for par: Array in [[-12.0, 2.0], [2.0, 24.0], [24.0, 38.0]]:
		var x0: float = par[0]
		var x1: float = par[1]
		for seg: int in 8:
			var t0: float = float(seg) / 8.0
			var t1: float = float(seg + 1) / 8.0
			var y0: float = 5.9 - sin(t0 * PI) * 0.85
			var y1: float = 5.9 - sin(t1 * PI) * 0.85
			var meio := Vector3(lerpf(x0, x1, (t0 + t1) * 0.5), (y0 + y1) * 0.5, 11.2)
			var comp: float = (x1 - x0) / 8.0
			var ang: float = atan2(y1 - y0, comp)
			fios.append(Transform3D(Basis(Vector3.BACK, ang).scaled(Vector3(comp + 0.05, 1.0, 1.0)), meio))
	var malha_fio := BoxMesh.new()
	malha_fio.size = Vector3(1.0, 0.03, 0.03)
	C.multimesh(self, "FiosPoste", malha_fio, Color(0.08, 0.08, 0.09), fios, 70.0, "")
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
		_fogo_luz.name = "LuzFogo"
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
	poeira.visibility_range_end = 65.0
	add_child(poeira)


# ================================================================ LOD
func _aplicar_lod() -> void:
	# Distância de desenho por tipo: detalhe pequeno some cedo, prédios e
	# marcos ficam. Protege FPS/calor no iPhone 13 sem esvaziar a rua.
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.is_in_group("visual_detalhe") or mi.is_in_group("visual_feixe"):
			continue  # faixa propria definida na criacao (frente D)
		var nome: String = _rotulo(mi.get_parent())
		# Tamanho real aproximado: detalhe pequeno some cedo de verdade.
		# (Antes quase tudo caía no padrão de 130m e o bairro inteiro,
		# que tem ~110m, desenhava sempre: ~1.150 meshes por frame.)
		var tamanho: float = 3.0
		if mi.mesh != null:
			var escala: Vector3 = mi.global_transform.basis.get_scale()
			var caixa_local: Vector3 = mi.mesh.get_aabb().size
			tamanho = maxf(caixa_local.x * escala.x, maxf(caixa_local.y * escala.y, caixa_local.z * escala.z))
		if nome in ["FioPoste", "SacoLixo", "PneuCanal", "CacoCasa", "CacoVidro", "ProdutoCaido", "LivroEstante", "ColunaJornal"]:
			mi.visibility_range_end = 38.0
		elif nome in ["Entulho", "Pedaco", "JanelaCasa", "JanelaPredio", "JanelaSobrado", "Copa", "FolhaCoqueiro", "Antena", "BancoPraca",
				"Quadro", "FotoQuadro", "FotoCorredor", "Prato", "Xicara", "RoupaVaral", "Pombo", "CorpoPombo", "TampaBueiro", "LixeiraRua", "Placa"]:
			mi.visibility_range_end = 62.0
		elif nome in ["SilhuetaFundo", "SilhuetaFundoSul", "FaixaFarol", "LanternaFarol"]:
			mi.visibility_range_end = 190.0
		elif tamanho < 1.1:
			mi.visibility_range_end = 48.0
		elif tamanho < 2.6:
			mi.visibility_range_end = 80.0
		else:
			mi.visibility_range_end = 130.0
		mi.visibility_range_end_margin = 6.0
		# Sombra só de objeto grande/estrutural: o passe de sombra do sol
		# redesenhava cada livro/prato/caco do bairro.
		if tamanho < 0.85:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for no: Node in find_children("*", "Label3D", true, false):
		var rotulo := no as Label3D
		if rotulo.visibility_range_end <= 0.0:
			rotulo.visibility_range_end = 95.0
			rotulo.visibility_range_end_margin = 8.0


# ================================================================ ERAS
## A mesma casa/bairro em duas eras: "antes" (prólogo — cidade normal,
## céu azul, varal, TV ligada, jornal na mesa) e "depois" (destruída).
## Troca por visibilidade de grupos/nomes + céu/luz/neblina. Colisões dos
## escombros só valem depois; no prólogo ninguém anda livre (cutscene).
const NOMES_DESTRUICAO: Array[String] = [
	"Entulho", "Pedaco", "Fogo", "Fumaca", "LuzFogo",
	"CorpoCoberto", "LajeCaida", "TelhaCaida", "JanelaQuebrada",
	"TVQuebrada", "EscombrosSpawn", "EscombrosMarta", "Poeira",
	"SacoLixo", "PneuCanal", "LajeBeco", "PredioDesabadoOeste",
	"PredioDesabadoNorte", "PonteCanal3Caida", "PonteCanal5Caida",
	"Carroceria", "Cabine", "Roda", "TroncoCaido", "CopaSeca",
	"Carrinho", "Pedras", "PortaEnrolar", "Vitrine", "Passaro",
	"Sofa", "MesaCozinha", "GeladeiraCaida", "Cama", "GuardaRoupa",
	"CacoCasa", "PlantaSala",
]


## Liga/desliga um nó de era por inteiro: visibilidade E colisão E
## partículas. Só `visible=false` deixava 37 colisores invisíveis ativos
## na era antes (parede invisível no prólogo) — medido no harness.
func _definir_era_no(no: Node, visivel: bool) -> void:
	if no is Node3D:
		(no as Node3D).visible = visivel
	if no is CollisionShape3D:
		(no as CollisionShape3D).disabled = not visivel
	if no is GPUParticles3D:
		(no as GPUParticles3D).emitting = visivel
	for filho: Node in no.find_children("*", "", true, false):
		if filho is CollisionShape3D:
			(filho as CollisionShape3D).disabled = not visivel
		elif filho is GPUParticles3D:
			(filho as GPUParticles3D).emitting = visivel


func _rotulo(no: Node) -> String:
	if no != null and no.has_meta("rotulo"):
		return String(no.get_meta("rotulo"))
	return no.name if no != null else ""


func aplicar_era(antes: bool) -> void:
	era_antes = antes
	for no: Node in find_children("*", "", true, false):
		if no.is_in_group("era_antes"):
			_definir_era_no(no, antes)
		elif no.is_in_group("era_depois") or _rotulo(no) in NOMES_DESTRUICAO:
			_definir_era_no(no, not antes)
	for id: String in itens.keys():
		_definir_era_no(itens[id] as Node3D, not antes)
	if porta != null:
		_definir_era_no(porta, not antes)
	if radio != null:
		_definir_era_no(radio, not antes)
	# Vizinhas/farol: retos antes, tortos depois (mesmo nó, outro transform).
	for entrada: Dictionary in _casas_era:
		var no_era := entrada["no"] as Node3D
		if no_era != null:
			no_era.position = entrada["pos_antes"] if antes else entrada["pos_depois"]
			no_era.rotation_degrees = entrada["rot_antes"] if antes else entrada["rot_depois"]
	for entrada_j: Dictionary in _janelas_era:
		var mi := entrada_j["no"] as MeshInstance3D
		if mi != null:
			mi.material_override = entrada_j["mat_antes"] if antes else entrada_j["mat_depois"]
	# Ventilador reto girando antes; torto e parado depois.
	if _ventilador != null:
		_ventilador.rotation.x = 0.0 if antes else deg_to_rad(7.0)
		_ventilador.rotation.z = 0.0 if antes else deg_to_rad(4.0)
	if _luz_casa != null:
		_luz_casa.light_energy = 0.35 if antes else 0.85
	if _env != null:
		_env.fog_enabled = not antes
		_env.ambient_light_energy = 0.78 if antes else 0.58
		# Antes: noite viva mas ja cinematografica (nao saturada de
		# jogo mobile); depois: dessaturado pos-apocaliptico.
		_env.adjustment_saturation = 0.96 if antes else 0.80
		_env.adjustment_contrast = 1.03 if antes else 1.06
	_exposicao_atual = 1.0
	if _luz_fria != null:
		_luz_fria.light_energy = 0.3 if antes else 0.22  # luar frio no prologo
	if _luz_rebote != null:
		_luz_rebote.light_energy = 0.0 if antes else 0.16
	if _probe_casa != null:
		_probe_casa.intensity = 0.25 if antes else 0.55
	if _probe_mercado != null:
		_probe_mercado.intensity = 0.25 if antes else 0.5
	if _ceu_mat != null:
		# Prólogo é uma noite qualquer: céu azul-escuro, luz quente de casa.
		_ceu_mat.sky_top_color = Color(0.04, 0.07, 0.16) if antes else Color(0.3, 0.4, 0.54)
		_ceu_mat.sky_horizon_color = Color(0.16, 0.2, 0.34) if antes else Color(0.8, 0.67, 0.5)
	if _sol != null:
		_sol.light_energy = 0.42 if antes else 1.25
		_sol.light_color = Color(0.65, 0.75, 1.0) if antes else Color(1.0, 0.84, 0.64)
		_sol.rotation_degrees = Vector3(-52.0, -25.0, 0.0) if antes else Vector3(-38.0, -30.0, 0.0)


func _antes(raiz: Node3D) -> Node3D:
	raiz.add_to_group("era_antes")
	raiz.visible = false
	return raiz


## Marca um nó como só-depois (quebrado/queimado). Nasce visível porque o
## mundo monta na era depois; aplicar_era(true) esconde e desliga colisão.
func _depois(raiz: Node3D) -> Node3D:
	raiz.add_to_group("era_depois")
	return raiz


func _era_antes_props() -> void:
	# Telhado inteiro da casa do Marley + calha.
	_antes(C.telhado(self, "TelhadoCasaAntes", Vector3(0, 3.1, -11), 9.9, 1.6, 8.7, Color(0.6, 0.34, 0.24), false))
	# TV ligada na sala (tela emissiva de noticiário) sobre o rack.
	var tv: Node3D = _antes(Node3D.new())
	tv.name = "TVLigada"
	tv.position = Vector3(-2.7, 0.0, -7.9)
	add_child(tv)
	C.caixa(tv, "RackTV", Vector3(0, 0.28, 0), Vector3(1.7, 0.55, 0.45), Color(0.4, 0.28, 0.18), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(tv, "PortaRackTV", Vector3(-0.42, 0.28, -0.24), Vector3(0.78, 0.42, 0.03), Color(0.34, 0.23, 0.15), false)
	C.caixa(tv, "PortaRackTV2", Vector3(0.42, 0.28, -0.24), Vector3(0.78, 0.42, 0.03), Color(0.34, 0.23, 0.15), false)
	# A tela encara o sofá (-Z): tarja/manchete NESSA face (antes ficavam
	# atrás da tela, invisíveis pra câmera do prólogo).
	C.caixa(tv, "MolduraTV", Vector3(0, 1.08, -0.04), Vector3(1.45, 0.9, 0.07), Color(0.07, 0.07, 0.09), false, Vector3.ZERO, 0.35, 0.3)
	C.caixa(tv, "TelaTV", Vector3(0, 1.08, -0.085), Vector3(1.35, 0.8, 0.03), Color(0.22, 0.42, 0.72), false, Vector3.ZERO, 0.2, 0.0, 1.5)
	C.esfera(tv, "ApresentadorTV", Vector3(-0.38, 1.22, -0.11), 0.13, Color(0.85, 0.68, 0.55), Vector3(1, 1.15, 0.3), false, 0.6)
	C.caixa(tv, "TernoApresentador", Vector3(-0.38, 0.98, -0.11), Vector3(0.34, 0.3, 0.03), Color(0.12, 0.14, 0.24), false, Vector3.ZERO, 0.6, 0.0, 0.35)
	C.caixa(tv, "MapaTV", Vector3(0.36, 1.24, -0.105), Vector3(0.52, 0.42, 0.02), Color(0.3, 0.62, 0.42), false, Vector3.ZERO, 0.6, 0.0, 0.7)
	C.caixa(tv, "TarjaJornalTV", Vector3(0, 0.76, -0.105), Vector3(1.35, 0.17, 0.02), Color(0.78, 0.14, 0.11), false, Vector3.ZERO, 0.4, 0.0, 0.9)
	C.texto_3d(tv, "ULTIMATO: PRAZO TERMINA HOJE", Vector3(0, 0.76, -0.13), Vector3(0, 180, 0), 64, 0.00132, Color(1, 0.98, 0.94), 30.0)
	C.texto_3d(tv, "AO VIVO", Vector3(0.5, 1.42, -0.13), Vector3(0, 180, 0), 64, 0.0015, Color(1, 0.85, 0.8), 30.0)
	# Luz azulada da TV na sala escura (respira no _process).
	_luz_tv = OmniLight3D.new()
	_luz_tv.position = Vector3(-2.7, 1.15, -8.6)
	_luz_tv.light_color = Color(0.55, 0.68, 1.0)
	_luz_tv.light_energy = 0.36
	_luz_tv.omni_range = 5.0
	_antes(_luz_tv)
	add_child(_luz_tv)
	# Jornal impresso na mesa da cozinha (manchete da guerra).
	var jornal: Node3D = _antes(Node3D.new())
	jornal.name = "JornalMesa"
	jornal.position = Vector3(3.05, 0.76, -13.35)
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
	manchete.visibility_range_end = 16.0
	jornal.add_child(manchete)
	for i: int in 4:
		C.caixa(jornal, "ColunaJornal", Vector3(-0.2 + float(i) * 0.135, 0.012, 0.13), Vector3(0.1, 0.006, 0.16), Color(0.45, 0.46, 0.48), false)
	C.caixa(jornal, "FotoJornal", Vector3(0.17, 0.012, -0.1), Vector3(0.24, 0.006, 0.17), Color(0.35, 0.42, 0.5), false)
	# Varal com roupas no quintal da frente (vida normal do bairro).
	var varal: Node3D = _antes(Node3D.new())
	varal.name = "Varal"
	varal.position = Vector3(-3.4, 0, -4.7)
	add_child(varal)
	for lado: float in [-1.6, 1.6]:
		C.cilindro(varal, "PosteVaral", Vector3(lado, 0.95, 0), 0.035, 0.035, 1.9, Color(0.4, 0.3, 0.2), false, Vector3.ZERO, 8)
	C.caixa(varal, "CordaVaral", Vector3(0, 1.88, 0), Vector3(3.2, 0.02, 0.02), Color(0.2, 0.2, 0.2), false)
	var cores_roupa: Array[Color] = [Color(0.75, 0.3, 0.28), Color(0.3, 0.5, 0.75), Color(0.9, 0.85, 0.7), Color(0.35, 0.6, 0.35), Color(0.85, 0.6, 0.25)]
	for i: int in 5:
		var roupa: Node3D = C.caixa(varal, "RoupaVaral", Vector3(-1.25 + float(i) * 0.62, 1.5, 0), Vector3(0.48, 0.72, 0.03), cores_roupa[i], false, Vector3(2, 0, 1), 0.98, 0.0, 0.0, 0.7)
		_roupas_varal.append(roupa)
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
	# Vão da frente é x -1,7..1,9: parede + porta cobrem tudo, sem fresta.
	C.caixa(frente_antes, "ParedeFrenteAntes", Vector3(0.72, 1.2, -7), Vector3(2.36, 2.4, 0.28), Color(0.72, 0.62, 0.48), false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.5)
	C.caixa(frente_antes, "PortaCasaAntes", Vector3(-1.08, 1.05, -6.98), Vector3(1.24, 2.1, 0.09), Color(0.38, 0.24, 0.15), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.esfera(frente_antes, "MacanetaCasa", Vector3(-0.58, 1.05, -6.9), 0.04, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	C.caixa(frente_antes, "JanelaFrenteAntes", Vector3(0.72, 1.75, -6.84), Vector3(1.25, 1.05, 0.05), Color(1.0, 0.8, 0.5, 0.55), false, Vector3.ZERO, 0.15, 0.3, 0.55)
	C.caixa(frente_antes, "JanelaEsqAntes", Vector3(-3.1, 1.8, -6.84), Vector3(1.4, 1.1, 0.05), Color(1.0, 0.8, 0.5, 0.5), false, Vector3.ZERO, 0.15, 0.3, 0.5)
	C.caixa(frente_antes, "MolduraJanelaEsq", Vector3(-3.1, 1.8, -6.87), Vector3(1.52, 1.22, 0.04), Color(0.85, 0.82, 0.76), false)
	# Portão fechado no muro da frente + bicicleta encostada na parede.
	C.caixa(frente_antes, "PortaoMarleyAntes", Vector3(0.15, 0.72, -2.9), Vector3(1.78, 1.35, 0.05),
		Color(0.34, 0.34, 0.36, 0.6), false, Vector3.ZERO, 0.5, 0.6)
	for i: int in 2:
		C.cilindro(frente_antes, "RodaBicicleta", Vector3(3.68 + float(i) * 0.72, 0.36, -6.52), 0.34, 0.34, 0.045, Color(0.1, 0.1, 0.11), false, Vector3(90, 0, 0), 18, 0.6)
	C.caixa(frente_antes, "QuadroBicicletaAntes", Vector3(4.04, 0.58, -6.52), Vector3(0.78, 0.05, 0.05), Color(0.55, 0.22, 0.2), false, Vector3(0, 0, 6), 0.5, 0.5)
	C.caixa(frente_antes, "CaixaCorreioAntes", Vector3(1.35, 0.92, -2.72), Vector3(0.34, 0.3, 0.5), Color(0.62, 0.34, 0.22), false, Vector3.ZERO, 0.55, 0.4)
	C.cilindro(frente_antes, "PosteCorreioAntes", Vector3(1.35, 0.38, -2.78), 0.035, 0.035, 0.8, Color(0.4, 0.32, 0.22), false, Vector3.ZERO, 8)
	# Luz quente de casa à noite (sala + cozinha).
	for pos_luz: Vector3 in [Vector3(-1.8, 2.5, -9.2), Vector3(3.0, 2.5, -13.2), Vector3(-0.95, 2.45, -6.2), Vector3(-2.9, 2.3, -13.2)]:
		var luz_noite := OmniLight3D.new()
		luz_noite.position = pos_luz
		luz_noite.light_color = Color(1.0, 0.82, 0.6)
		luz_noite.light_energy = 1.2
		luz_noite.omni_range = 7.5
		luz_noite.omni_attenuation = 1.15
		_antes(luz_noite)
		add_child(luz_noite)
	# Mesa de jantar posta (antes): travessa, pratos, cadeiras.
	var jantar: Node3D = _antes(Node3D.new())
	jantar.name = "MesaPosta"
	add_child(jantar)
	C.cilindro(jantar, "Travessa", Vector3(3.1, 0.8, -13.4), 0.26, 0.2, 0.09, Color(0.85, 0.83, 0.78), false, Vector3.ZERO, 18, 0.35)
	C.esfera(jantar, "ComidaTravessa", Vector3(3.1, 0.86, -13.4), 0.2, Color(0.75, 0.62, 0.4), Vector3(1.1, 0.45, 1.1), false, 0.9)
	for pos_prato: Vector3 in [Vector3(2.55, 0.77, -13.0), Vector3(3.6, 0.77, -13.05), Vector3(2.6, 0.77, -13.85), Vector3(3.65, 0.77, -13.8)]:
		C.cilindro(jantar, "Prato", pos_prato, 0.14, 0.1, 0.03, Color(0.9, 0.89, 0.85), false, Vector3.ZERO, 16, 0.3)
	for pos_cadeira: Vector3 in [Vector3(2.3, 0, -12.55), Vector3(3.9, 0, -12.6), Vector3(2.35, 0, -14.25), Vector3(3.95, 0, -14.2)]:
		C.caixa(jantar, "CadeiraMesa", pos_cadeira + Vector3(0, 0.44, 0), Vector3(0.46, 0.08, 0.46), Color(0.42, 0.3, 0.2), false)
		var lado_encosto: float = -0.2 if pos_cadeira.z < -13.4 else 0.2
		C.caixa(jantar, "EncostoCadeira", pos_cadeira + Vector3(0, 0.78, lado_encosto), Vector3(0.46, 0.62, 0.06), Color(0.42, 0.3, 0.2), false)
		for px: float in [-0.18, 0.18]:
			for pz: float in [-0.18, 0.18]:
				C.cilindro(jantar, "PeCadeira", pos_cadeira + Vector3(px, 0.22, pz), 0.025, 0.025, 0.44, Color(0.36, 0.25, 0.16), false, Vector3.ZERO, 8)
	# Janelas acesas nas vizinhas: bairro vivo na noite do prólogo.
	var acesas: Node3D = _antes(Node3D.new())
	acesas.name = "JanelasAcesas"
	add_child(acesas)
	for pos_janela: Vector3 in [Vector3(-12.2, 1.8, -6.8), Vector3(-8.8, 1.8, -6.8), Vector3(8.8, 1.8, -6.8), Vector3(12.2, 1.8, -6.8), Vector3(-21.7, 1.8, -6.8), Vector3(21.3, 1.8, -6.8)]:
		C.caixa(acesas, "JanelaAcesa", pos_janela, Vector3(1.1, 1.1, 0.06), Color(1.0, 0.78, 0.45), false, Vector3.ZERO, 0.4, 0.0, 1.4)
	# Árvores verdes extras perto da casa (antes da queimada).
	for pos: Vector3 in [Vector3(-6.2, 0, -4.6), Vector3(8.5, 0, 12.6), Vector3(-2.5, 0, 12.7), Vector3(34.5, 0, -3.4), Vector3(44.0, 0, -18.6), Vector3(-21.5, 0, -14.5)]:
		var copa_extra: Node3D = _antes(Node3D.new())
		copa_extra.position = pos + Vector3(0, 4.1, 0)
		add_child(copa_extra)
		C.esfera(copa_extra, "CopaVerdeAntes", Vector3.ZERO, 1.7, Color(0.18, 0.38, 0.15), Vector3(1.15, 0.78, 1.15), false, 0.98)
		C.esfera(copa_extra, "CopaVerdeAntes2", Vector3(0.9, 0.5, 0.4), 1.15, Color(0.22, 0.42, 0.17), Vector3.ONE, false, 0.98)
	_moveis_antes()
	_mercado_antes()


func _decoracao_casa() -> void:
	# Interior decorado e texturizado (vale pras duas eras; depois da
	# bomba continua lá, sujo e torto pelo contexto).
	# Piso de cerâmica com textura + tapete da sala.
	C.caixa(self, "PisoCasa", Vector3(0, 0.03, -11), Vector3(8.9, 0.07, 7.9), Color(0.62, 0.55, 0.46), true, Vector3.ZERO, 0.55, 0.0, 0.0, 0.0, "ceramica")
	C.caixa(self, "TapeteSala", Vector3(-2.7, 0.09, -8.8), Vector3(2.6, 0.03, 1.8), Color(0.45, 0.25, 0.28), false, Vector3(0, 3, 0), 0.99, 0.0, 0.0, 0.8)
	# Quadros na parede da sala (um é a foto da família emoldurada).
	for i: int in 3:
		var qx: float = -3.6 + float(i) * 1.15
		C.caixa(self, "Quadro", Vector3(qx, 2.05, -14.8), Vector3(0.85, 0.65, 0.05), Color(0.35, 0.24, 0.15), false)
		C.caixa(self, "FotoQuadro", Vector3(qx, 2.05, -14.76), Vector3(0.7, 0.5, 0.02),
			[Color(0.55, 0.65, 0.7), Color(0.8, 0.72, 0.58), Color(0.5, 0.62, 0.45)][i], false, Vector3.ZERO, 0.6)
	# Cortina da janela da frente.
	C.caixa(self, "Cortina", Vector3(-3.85, 1.85, -7.24), Vector3(0.55, 1.5, 0.06), Color(0.78, 0.7, 0.58), false, Vector3(0, 0, 2), 0.99, 0.0, 0.0, 0.7)
	C.caixa(self, "Cortina2", Vector3(-2.35, 1.85, -7.24), Vector3(0.55, 1.5, 0.06), Color(0.78, 0.7, 0.58), false, Vector3(0, 0, -3), 0.99, 0.0, 0.0, 0.7)
	C.cilindro(self, "VaralCortina", Vector3(-3.1, 2.68, -7.24), 0.02, 0.02, 2.1, Color(0.45, 0.4, 0.35), false, Vector3(0, 0, 90), 8, 0.5)
	for i: int in 6:
		C.caixa(self, "PregaCortina", Vector3(-4.02 + float(i) * 0.37, 1.85, -7.2), Vector3(0.09, 1.48, 0.03), Color(0.68, 0.6, 0.48), false, Vector3(0, 0, 1.5), 0.99)
	# Cozinha: armário, fogão, pia, xícaras, panela.
	C.caixa(self, "ArmarioCozinha", Vector3(4.05, 2.05, -13.6), Vector3(0.55, 0.95, 2.2), Color(0.72, 0.68, 0.6), true, Vector3.ZERO, 0.8, 0.0, 0.0, 0.4)
	C.caixa(self, "Fogao", Vector3(3.95, 0.45, -11.9), Vector3(0.7, 0.9, 0.75), Color(0.78, 0.78, 0.8), true, Vector3.ZERO, 0.4, 0.4)
	C.caixa(self, "PiaCozinha", Vector3(3.95, 0.48, -14.3), Vector3(0.75, 0.95, 1.1), Color(0.6, 0.62, 0.64), true, Vector3.ZERO, 0.35, 0.5)
	C.cilindro(self, "Panela", Vector3(3.9, 0.98, -11.9), 0.14, 0.12, 0.16, Color(0.55, 0.57, 0.6), false, Vector3.ZERO, 14, 0.35)
	for i: int in 3:
		C.cilindro(self, "Xicara", Vector3(2.75 + float(i) * 0.32, 0.56, -13.05), 0.045, 0.035, 0.09,
			[Color(0.8, 0.35, 0.3), Color(0.3, 0.5, 0.75), Color(0.9, 0.85, 0.75)][i], false, Vector3.ZERO, 10, 0.4)
	# Quarto: escrivaninha, cadeira, abajur, pôster, violão encostado.
	C.caixa(self, "Escrivaninha", Vector3(-3.4, 0.42, -12.2), Vector3(1.4, 0.08, 0.7), Color(0.45, 0.32, 0.2), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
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
	vent.rotation_degrees = Vector3(7, 0, 4)  # torto depois; reto e girando antes
	add_child(vent)
	_ventilador = vent
	C.cilindro(vent, "MotorVentilador", Vector3.ZERO, 0.16, 0.16, 0.22, Color(0.5, 0.5, 0.52), false, Vector3.ZERO, 12, 0.5)
	for i: int in 3:
		C.caixa(vent, "PaVentilador", Vector3(cos(float(i) * TAU / 3.0) * 0.55, -0.06, sin(float(i) * TAU / 3.0) * 0.55),
			Vector3(0.95, 0.03, 0.24), Color(0.62, 0.6, 0.58), false, Vector3(0, -rad_to_deg(float(i) * TAU / 3.0), 0))
	_decoracao_casa_extra()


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


# ================================================================ EXTRAS
## Entulho do interior CURADO nos cantos: o sorteio antigo espalhava
## caixas com colisão sobre o spawn e os vãos das divisórias, travando
## a saída da casa. Pilhas nos cantos + cacos baixos sem colisão.
func _entulho_casa() -> void:
	var pilhas: Array = [
		[Vector3(-4.0, 0, -7.9), 0.9], [Vector3(4.0, 0, -10.7), 0.8],
		[Vector3(4.05, 0, -12.8), 0.7], [Vector3(-1.75, 0, -14.45), 0.65],
		[Vector3(-4.05, 0, -10.6), 0.6],
	]
	for pilha: Array in pilhas:
		var centro: Vector3 = pilha[0]
		var esc: float = pilha[1]
		for i: int in 3:
			var tam: float = esc * (0.85 - float(i) * 0.2)
			C.caixa(self, "Entulho", centro + Vector3(float(i % 2) * 0.28 - 0.14, tam * 0.22 + float(i) * 0.16, float(i) * 0.12 - 0.1),
				Vector3(tam, tam * 0.5, tam * 0.78), Color(0.48, 0.44, 0.4).darkened(float(i) * 0.12), true,
				Vector3(float(i) * 5.0 - 5.0, float(i) * 47.0, float(i) * 3.0 - 3.0))
	# Cacos e poeira de reboco no piso (visual, pisa por cima).
	for pos: Vector3 in [Vector3(-1.8, 0.09, -8.6), Vector3(1.6, 0.09, -9.8), Vector3(-2.6, 0.09, -12.4),
			Vector3(2.2, 0.09, -12.6), Vector3(0.4, 0.09, -7.6), Vector3(-3.4, 0.09, -10.2)]:
		C.caixa(self, "CacoCasa", pos, Vector3(0.55, 0.05, 0.4), Color(0.55, 0.5, 0.44), false, Vector3(0, pos.x * 40.0, 0))


## Decoração que vale pras duas eras (a casa era vivida; depois da bomba
## continua lá, suja pelo contexto). Versões íntegras/quebradas de móveis
## grandes ficam em _era_antes_props/_era_depois_props.
func _decoracao_casa_extra() -> void:
	# Sala: foto grande da família na divisória (de frente pro sofá).
	C.caixa(self, "QuadroFamilia", Vector3(1.7, 2.02, -11.26), Vector3(1.15, 0.85, 0.05), Color(0.32, 0.22, 0.14), false)
	C.caixa(self, "FotoFamiliaGrande", Vector3(1.7, 2.02, -11.22), Vector3(1.0, 0.7, 0.02), Color(0.72, 0.66, 0.55), false, Vector3.ZERO, 0.55)
	for i: int in 4:
		var fx: float = 1.38 + float(i) * 0.22
		C.esfera(self, "CabecaFoto", Vector3(fx, 2.08, -11.2), 0.07, [Color(0.62, 0.45, 0.34), Color(0.55, 0.4, 0.3), Color(0.68, 0.5, 0.38), Color(0.5, 0.37, 0.28)][i], Vector3(1, 1.15, 0.35), false, 0.7)
		C.caixa(self, "CorpoFoto", Vector3(fx, 1.86, -11.2), Vector3(0.15, 0.24, 0.015),
			[Color(0.3, 0.42, 0.6), Color(0.7, 0.35, 0.3), Color(0.35, 0.55, 0.38), Color(0.75, 0.68, 0.5)][i], false)
	# Relógio de parede + estante de livros na parede leste da sala.
	C.cilindro(self, "RelogioParede", Vector3(4.3, 2.25, -9.0), 0.26, 0.26, 0.05, Color(0.88, 0.86, 0.8), false, Vector3(0, 0, 90), 20, 0.5)
	C.caixa(self, "PonteiroRelogio", Vector3(4.26, 2.32, -9.0), Vector3(0.02, 0.17, 0.03), Color(0.1, 0.1, 0.1), false, Vector3(24, 0, 0))
	C.caixa(self, "EstanteLivros", Vector3(4.12, 0.95, -8.35), Vector3(0.42, 1.9, 1.1), Color(0.42, 0.3, 0.19), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	var cores_livro: Array[Color] = [Color(0.65, 0.3, 0.25), Color(0.25, 0.42, 0.65), Color(0.3, 0.55, 0.35), Color(0.8, 0.62, 0.3), Color(0.5, 0.35, 0.6), Color(0.75, 0.72, 0.65)]
	for prateleira: int in 3:
		for i: int in 6:
			C.caixa(self, "LivroEstante", Vector3(3.94, 0.42 + float(prateleira) * 0.58, -8.78 + float(i) * 0.16),
				Vector3(0.2, 0.34, 0.09), cores_livro[(i + prateleira * 2) % 6], false, Vector3(0, 0, float(i % 3) - 1.0))
	# Corredor: tapete, fotos na divisória e porta do banheiro ao fundo.
	C.caixa(self, "TapeteCorredor", Vector3(-0.45, 0.09, -12.6), Vector3(1.0, 0.03, 2.7), Color(0.4, 0.32, 0.42), false, Vector3.ZERO, 0.99, 0.0, 0.0, 0.8)
	for i: int in 2:
		var fz: float = -12.1 - float(i) * 1.15
		C.caixa(self, "FotoCorredor", Vector3(-1.06, 1.95, fz), Vector3(0.04, 0.52, 0.42), Color(0.35, 0.24, 0.15), false)
		C.caixa(self, "FotoCorredorImg", Vector3(-1.03, 1.95, fz), Vector3(0.02, 0.42, 0.33),
			[Color(0.6, 0.68, 0.62), Color(0.78, 0.7, 0.55)][i], false, Vector3.ZERO, 0.55)
	C.caixa(self, "PortaBanheiro", Vector3(-0.45, 1.05, -14.8), Vector3(0.82, 2.1, 0.07), Color(0.68, 0.64, 0.56), false, Vector3.ZERO, 0.8, 0.0, 0.0, 0.4)
	C.esfera(self, "MacanetaBanheiro", Vector3(-0.16, 1.05, -14.72), 0.035, Color(0.62, 0.58, 0.45), Vector3.ONE, false, 0.35)
	# Cozinha: bocas do fogão, forno, torneira, escorredor, calendário.
	for bx: float in [-0.16, 0.16]:
		for bz: float in [-0.17, 0.17]:
			C.cilindro(self, "BocaFogao", Vector3(3.95 + bx, 0.92, -11.9 + bz), 0.09, 0.09, 0.025, Color(0.08, 0.08, 0.09), false, Vector3.ZERO, 14, 0.6)
	C.caixa(self, "VidroForno", Vector3(3.58, 0.42, -11.9), Vector3(0.03, 0.5, 0.58), Color(0.12, 0.14, 0.17), false, Vector3.ZERO, 0.2, 0.4)
	C.cilindro(self, "TorneiraPia", Vector3(4.18, 1.12, -14.3), 0.025, 0.025, 0.3, Color(0.7, 0.72, 0.75), false, Vector3.ZERO, 8, 0.3)
	C.cilindro(self, "BicaPia", Vector3(4.02, 1.26, -14.3), 0.02, 0.02, 0.32, Color(0.7, 0.72, 0.75), false, Vector3(0, 0, 90), 8, 0.3)
	for i: int in 3:
		C.cilindro(self, "PratoEscorredor", Vector3(3.8, 1.08, -14.62 + float(i) * 0.13), 0.13, 0.13, 0.02, Color(0.88, 0.87, 0.83), false, Vector3(78, 0, 0), 16, 0.35)
	C.caixa(self, "CalendarioCozinha", Vector3(2.7, 1.95, -14.82), Vector3(0.55, 0.75, 0.03), Color(0.9, 0.88, 0.82), false)
	C.texto_3d(self, "DEZEMBRO", Vector3(2.7, 2.18, -14.79), Vector3.ZERO, 56, 0.0016, Color(0.65, 0.18, 0.14), 18.0)
	for i: int in 4:
		C.caixa(self, "LinhaCalendario", Vector3(2.7, 1.92 - float(i) * 0.13, -14.8), Vector3(0.44, 0.045, 0.012), Color(0.55, 0.58, 0.62), false)
	C.cilindro(self, "LixeiraCozinha", Vector3(2.45, 0.26, -14.45), 0.17, 0.14, 0.52, Color(0.35, 0.5, 0.55), true, Vector3.ZERO, 12, 0.6)
	C.caixa(self, "PanoPrato", Vector3(3.56, 0.78, -12.32), Vector3(0.03, 0.42, 0.3), Color(0.82, 0.78, 0.68), false, Vector3(0, 0, 3), 0.99)
	# Quarto: criado-mudo, livros/caderno na escrivaninha, tapete, espelho.
	C.caixa(self, "CriadoMudo", Vector3(-1.7, 0.3, -14.45), Vector3(0.55, 0.6, 0.45), Color(0.44, 0.31, 0.2), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "LivroCriado", Vector3(-1.7, 0.64, -14.45), Vector3(0.3, 0.05, 0.22), Color(0.3, 0.42, 0.62), false, Vector3(0, 14, 0))
	C.caixa(self, "CadernoEscrivaninha", Vector3(-3.35, 0.49, -12.2), Vector3(0.42, 0.03, 0.3), Color(0.9, 0.88, 0.82), false, Vector3(0, -8, 0))
	C.caixa(self, "LivroEscrivaninha", Vector3(-3.75, 0.52, -12.05), Vector3(0.3, 0.09, 0.22), Color(0.62, 0.3, 0.26), false, Vector3(0, 20, 0))
	C.caixa(self, "TapeteQuarto", Vector3(-2.6, 0.09, -12.3), Vector3(1.7, 0.03, 1.15), Color(0.32, 0.42, 0.5), false, Vector3(0, -2, 0), 0.99, 0.0, 0.0, 0.8)
	C.caixa(self, "EspelhoQuarto", Vector3(-1.34, 1.75, -11.15), Vector3(0.04, 1.25, 0.62), Color(0.62, 0.72, 0.78), false, Vector3.ZERO, 0.12, 0.6)
	C.caixa(self, "PosterQuarto2", Vector3(-1.34, 2.0, -13.7), Vector3(0.04, 1.05, 0.8), Color(0.72, 0.45, 0.2), false, Vector3(0, 0, -2), 0.9)
	C.caixa(self, "RoupaCadeira", Vector3(-3.3, 0.78, -11.62), Vector3(0.44, 0.5, 0.07), Color(0.35, 0.5, 0.72), false, Vector3(4, 0, 2), 0.99, 0.0, 0.0, 0.7)
	# Rodapés da sala e soleira da porta da frente.
	C.caixa(self, "RodapeSala", Vector3(0, 0.14, -7.22), Vector3(8.8, 0.16, 0.05), Color(0.5, 0.42, 0.34), false)
	C.caixa(self, "SoleiraPorta", Vector3(0.1, 0.08, -7.0), Vector3(2.2, 0.05, 0.5), Color(0.55, 0.5, 0.44), false)


## Muros baixos de frente das casas (z=-2,9) com portões: a porta de
## madeira fica encostada no muro da vizinha, não flutuando na calçada.
func _muros_frente() -> void:
	var cor_muro: Color = Color(0.66, 0.58, 0.48)
	var trechos: Array = [
		[-4.6, -0.75], [1.05, 4.6],            # casa do Marley (portão x -0,75..1,05)
		[-14.2, -11.2], [-9.8, -6.8],          # vizinha oeste
		[6.8, 14.2],                            # vizinha leste (porta encostada)
		[19.4, 22.25], [23.75, 26.6],          # Dona Marta (vão x=23)
		[-23.8, -20.7], [-19.3, -16.2],        # casa do fundo oeste
	]
	for trecho: Array in trechos:
		var x0: float = trecho[0]
		var x1: float = trecho[1]
		C.caixa(self, "MuroFrente", Vector3((x0 + x1) * 0.5, 0.52, -2.9), Vector3(x1 - x0, 1.05, 0.18), cor_muro, true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
		C.caixa(self, "GradeMuro", Vector3((x0 + x1) * 0.5, 1.22, -2.9), Vector3(x1 - x0, 0.34, 0.04), Color(0.3, 0.3, 0.32, 0.45), false, Vector3.ZERO, 0.5, 0.5)
	# Portões de grade abertos/tortos depois (o do Marley tem versão antes).
	for pos_portao: Array in [[-10.5, -52.0], [23.0, 38.0]]:
		var px: float = pos_portao[0]
		var giro: float = pos_portao[1]
		C.caixa(self, "PortaoGrade", Vector3(px - 0.62, 0.72, -3.35), Vector3(1.25, 1.35, 0.05),
			Color(0.32, 0.32, 0.34, 0.55), true, Vector3(0, giro, 2), 0.5, 0.6)


## Detalhes de rua do bairro: ponto de ônibus, faixas de pedestre,
## bueiros, lixeiras, hidrante, orelhão, placas e bandeira da escola.
func _detalhes_rua() -> void:
	# Ponto de ônibus na calçada norte (cobertura torta depois da bomba).
	var ponto := Node3D.new()
	ponto.name = "PontoOnibus"
	ponto.position = Vector3(-1.5, 0, 12.15)
	add_child(ponto)
	for lado: float in [-1.7, 1.7]:
		C.cilindro(ponto, "PostePonto", Vector3(lado, 1.25, 0.55), 0.05, 0.05, 2.5, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.caixa(ponto, "CoberturaPonto", Vector3(0, 2.58, 0.1), Vector3(4.0, 0.09, 1.5), Color(0.3, 0.45, 0.55), true, Vector3(-5, 0, 3), 0.6, 0.3)
	C.caixa(ponto, "BancoPonto", Vector3(0, 0.48, 0.5), Vector3(3.2, 0.09, 0.45), Color(0.45, 0.34, 0.22), true)
	C.cilindro(self, "PostePlacaOnibus", Vector3(1.4, 1.4, 11.0), 0.045, 0.045, 2.8, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "ÔNIBUS", Vector3(1.4, 2.65, 11.0), 180.0, 72, Color(0.95, 0.93, 0.88), Color(0.14, 0.32, 0.55))
	# Faixas de pedestre (frente do mercado e da escola) em MultiMesh.
	var malha_listra := BoxMesh.new()
	malha_listra.size = Vector3(0.55, 0.02, 6.8)
	var listras: Array = []
	for i: int in 5:
		listras.append(Transform3D(Basis.IDENTITY, Vector3(36.6 + float(i) * 1.2, 0.035, 6.0)))
		listras.append(Transform3D(Basis.IDENTITY, Vector3(-9.4 + float(i) * 1.2, 0.035, 6.0)))
	C.multimesh(self, "FaixasPedestre", malha_listra, Color(0.78, 0.76, 0.68), listras, 65.0, "")
	# Bueiros, lombada, meio-fio amarelo (visual, sem travar o passo).
	for pos_bueiro: Vector3 in [Vector3(-9, 0.03, 3.2), Vector3(9, 0.03, 8.8), Vector3(24, 0.03, 3.0), Vector3(44, 0.03, 8.6)]:
		C.cilindro(self, "TampaBueiro", pos_bueiro, 0.42, 0.42, 0.04, Color(0.28, 0.28, 0.3), false, Vector3.ZERO, 16, 0.6)
	C.caixa(self, "Lombada", Vector3(27.5, 0.05, 6.0), Vector3(0.7, 0.1, 7.6), Color(0.35, 0.33, 0.3), false, Vector3.ZERO, 0.95, 0.0, 0.0, 0.6)
	for trecho_amarelo: Array in [[34.5, 43.5], [-11.0, -3.0]]:
		var ax0: float = trecho_amarelo[0]
		var ax1: float = trecho_amarelo[1]
		C.caixa(self, "MeioFioAmarelo", Vector3((ax0 + ax1) * 0.5, 0.2, 1.85), Vector3(ax1 - ax0, 0.03, 0.24), Color(0.78, 0.62, 0.16), false)
	# Lixeiras, hidrante e orelhão (marcos de rua brasileira).
	for pos_lixeira: Vector3 in [Vector3(6.2, 0, 1.15), Vector3(33.2, 0, 1.15), Vector3(-13.5, 0, 11.0)]:
		C.cilindro(self, "LixeiraRua", pos_lixeira + Vector3(0, 0.42, 0), 0.26, 0.22, 0.84, Color(0.25, 0.45, 0.35), true, Vector3.ZERO, 12, 0.7)
	C.cilindro(self, "Hidrante", Vector3(17.6, 0.32, 0.95), 0.16, 0.2, 0.64, Color(0.72, 0.2, 0.16), true, Vector3.ZERO, 12, 0.55)
	C.esfera(self, "TopoHidrante", Vector3(17.6, 0.68, 0.95), 0.15, Color(0.78, 0.24, 0.18), Vector3(1, 0.8, 1), false, 0.55)
	C.cilindro(self, "PosteOrelhao", Vector3(20.8, 0.75, 11.7), 0.06, 0.06, 1.5, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.esfera(self, "Orelhao", Vector3(20.8, 1.72, 11.7), 0.42, Color(0.75, 0.45, 0.16), Vector3(1, 1.15, 0.72), false, 0.55)
	# Placas do beco da Agenor Machado e de advertência do Canal 5.
	C.cilindro(self, "PostePlacaBeco", Vector3(29.9, 1.5, -16.1), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, "Rua Agenor Machado", Vector3(29.9, 2.85, -16.1), 0.0, 60)
	C.cilindro(self, "PostePlacaCanal", Vector3(28.6, 1.3, -20.3), 0.045, 0.045, 2.6, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 4), 8, 0.5)
	C.placa(self, "Canal 5 · perigo", Vector3(28.6, 2.45, -20.3), 0.0, 56, Color(0.95, 0.9, 0.8), Color(0.62, 0.16, 0.12))
	# Bandeira da escola: inteira antes, rasgada balançando depois.
	C.cilindro(self, "MastroBandeira", Vector3(-12.8, 3.0, 13.7), 0.04, 0.05, 6.0, Color(0.55, 0.56, 0.58), true, Vector3.ZERO, 8, 0.45)
	_bandeira = Node3D.new()
	_bandeira.name = "BandeiraRasgada"
	_bandeira.position = Vector3(-12.8, 5.55, 13.7)
	add_child(_bandeira)
	_depois(_bandeira)
	C.caixa(_bandeira, "PanoBandeira", Vector3(0.62, 0, 0), Vector3(1.25, 0.72, 0.03), Color(0.2, 0.5, 0.28), false, Vector3(0, 0, -4), 0.98)
	C.caixa(_bandeira, "LosangoBandeira", Vector3(0.55, 0.02, 0.025), Vector3(0.55, 0.4, 0.015), Color(0.85, 0.72, 0.2), false, Vector3(0, 0, 45), 0.98)
	C.caixa(_bandeira, "TiraRasgada", Vector3(1.18, -0.42, 0), Vector3(0.34, 0.5, 0.025), Color(0.18, 0.44, 0.25), false, Vector3(0, 0, 14), 0.98)
	# Pombos bicando (vida depois da bomba, sem gore).
	for pos_pombo: Vector3 in [Vector3(30.2, 0.14, -29.5), Vector3(33.4, 0.14, -30.8), Vector3(12.5, 0.26, 0.7),
			Vector3(41.5, 0.26, 0.8), Vector3(-35.5, 0.14, 3.2), Vector3(24.8, 0.26, 11.5)]:
		var pombo := Node3D.new()
		pombo.name = "Pombo"
		pombo.position = pos_pombo
		pombo.rotation.y = pos_pombo.x * 0.7
		add_child(pombo)
		_depois(pombo)
		C.esfera(pombo, "CorpoPombo", Vector3(0, 0.1, 0.05), 0.13, Color(0.55, 0.56, 0.6), Vector3(0.85, 0.8, 1.25), false, 0.95)
		C.esfera(pombo, "CabecaPombo", Vector3(0, 0.2, -0.13), 0.07, Color(0.4, 0.45, 0.52), Vector3.ONE, false, 0.95)
		_pombos.append(pombo)


## Limite físico do perímetro jogável: aterros de terra/entulho atrás dos
## prédios e canais. Sem isso dava pra andar até a borda da base e cair
## no vazio (não há respawn). Físico e visível — zero parede invisível.
func _limites_perimetro() -> void:
	var terra: Color = Color(0.4, 0.36, 0.3)
	C.caixa(self, "AterroLimiteNorte", Vector3(14, 0, 38.6), Vector3(112, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteSul", Vector3(14, 0, -40.6), Vector3(112, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteOeste", Vector3(-40.6, 0, -1), Vector3(2.4, 5.0, 82), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteLeste", Vector3(68.6, 0, -1), Vector3(2.4, 5.0, 82), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	# Topo irregular de entulho pra não ler como parede lisa.
	for i: int in 14:
		var bx: float = -36.0 + float(i) * 7.6
		C.caixa(self, "EntulhoAterro", Vector3(bx, 2.75, 38.6), Vector3(3.4, 1.1, 2.0), terra.darkened(0.14), false, Vector3(0, float(i) * 23.0, 3))
		C.caixa(self, "EntulhoAterro", Vector3(bx + 3.0, 2.75, -40.6), Vector3(3.4, 1.1, 2.0), terra.darkened(0.1), false, Vector3(0, float(i) * 31.0, -3))


## Versões quebradas/queimadas dos objetos da casa e do quintal (depois):
## mesmos lugares dos íntegros do prólogo, coerência entre as eras.
func _era_depois_props() -> void:
	var raiz := Node3D.new()
	raiz.name = "CasaDepoisProps"
	add_child(raiz)
	_depois(raiz)
	# Fuligem no teto/parede da cozinha e rachaduras na sala.
	C.caixa(raiz, "FuligemCozinha", Vector3(3.4, 2.72, -13.2), Vector3(2.2, 0.5, 2.6), Color(0.05, 0.05, 0.05, 0.55), false)
	C.caixa(raiz, "FuligemParede", Vector3(4.32, 1.9, -12.6), Vector3(0.04, 1.7, 1.8), Color(0.06, 0.06, 0.06, 0.5), false)
	for i: int in 3:
		C.caixa(raiz, "RachaduraParede", Vector3(-2.4 + float(i) * 0.5, 2.2 - float(i) * 0.42, -7.18),
			Vector3(0.05, 0.85, 0.03), Color(0.16, 0.14, 0.12), false, Vector3(0, 0, 18.0 - float(i) * 14.0))
	# Quadro da família caído no chão da sala, vidro estilhaçado.
	C.caixa(raiz, "QuadroCaido", Vector3(1.55, 0.12, -10.55), Vector3(1.15, 0.06, 0.85), Color(0.3, 0.2, 0.13), false, Vector3(4, 24, 0))
	C.caixa(raiz, "FotoQuadroCaido", Vector3(1.55, 0.16, -10.55), Vector3(1.0, 0.02, 0.7), Color(0.62, 0.56, 0.46), false, Vector3(4, 24, 0))
	for i: int in 5:
		C.caixa(raiz, "CacoVidro", Vector3(1.1 + float(i) * 0.24, 0.1, -10.05 + float(i % 2) * 0.3),
			Vector3(0.16, 0.015, 0.11), Color(0.6, 0.72, 0.78, 0.5), false, Vector3(0, float(i) * 37.0, 0), 0.15, 0.3)
	# Cadeira da cozinha tombada + pratos quebrados no piso.
	C.caixa(raiz, "CadeiraTombada", Vector3(2.35, 0.24, -12.35), Vector3(0.46, 0.08, 0.46), Color(0.42, 0.3, 0.2), false, Vector3(0, 30, 82))
	C.caixa(raiz, "EncostoTombado", Vector3(2.18, 0.3, -12.5), Vector3(0.46, 0.62, 0.06), Color(0.42, 0.3, 0.2), false, Vector3(0, 30, 82))
	for i: int in 4:
		C.cilindro(raiz, "PratoQuebrado", Vector3(2.7 + float(i) * 0.34, 0.1, -12.75 + float(i % 2) * 0.28),
			0.11, 0.09, 0.02, Color(0.82, 0.8, 0.75), false, Vector3(6, 0, float(i) * 9.0), 10, 0.4)
	# Cortina queimada (metade preta) e planta murcha no vaso.
	C.caixa(raiz, "CortinaQueimada", Vector3(-3.1, 1.55, -7.2), Vector3(1.15, 0.95, 0.05), Color(0.1, 0.09, 0.08), false, Vector3(0, 0, 5), 0.99)
	C.esfera(raiz, "PlantaMurcha", Vector3(0.9, 0.68, -7.7), 0.34, Color(0.32, 0.28, 0.16), Vector3(1.05, 0.55, 1.05), false, 0.99)
	# Rack da TV quebrado onde a TV caiu.
	C.caixa(raiz, "RackQuebrado", Vector3(-2.72, 0.22, -7.95), Vector3(1.65, 0.42, 0.44), Color(0.34, 0.24, 0.16), true, Vector3(3, -7, 5), 0.9, 0.0, 0.0, 0.45)
	# Jornal queimado na mesa (o íntegro é do prólogo).
	C.caixa(raiz, "JornalQueimado", Vector3(3.02, 0.53, -13.32), Vector3(0.55, 0.02, 0.4), Color(0.14, 0.12, 0.1), false, Vector3(0, -14, 2))
	# Quintal: varal caído com roupa suja, bicicleta tombada, correio torto.
	C.cilindro(raiz, "PosteVaralCaido", Vector3(-4.6, 0.16, -4.75), 0.035, 0.035, 1.9, Color(0.3, 0.22, 0.15), false, Vector3(0, 18, 88), 8)
	C.cilindro(raiz, "PosteVaralPe", Vector3(-1.85, 0.8, -4.7), 0.035, 0.035, 1.7, Color(0.3, 0.22, 0.15), false, Vector3(0, 0, 13), 8)
	for i: int in 3:
		C.caixa(raiz, "RoupaSujaChao", Vector3(-3.9 + float(i) * 0.75, 0.1, -4.45 + float(i % 2) * 0.35),
			Vector3(0.5, 0.06, 0.62), [Color(0.5, 0.3, 0.28), Color(0.4, 0.45, 0.55), Color(0.62, 0.58, 0.48)][i], false, Vector3(0, float(i) * 41.0, 0), 0.99)
	C.cilindro(raiz, "RodaBicicletaCaida", Vector3(3.75, 0.36, -6.35), 0.34, 0.34, 0.05, Color(0.12, 0.12, 0.13), false, Vector3(78, 24, 0), 18, 0.6)
	C.cilindro(raiz, "RodaBicicletaCaida2", Vector3(4.35, 0.3, -6.1), 0.34, 0.34, 0.05, Color(0.12, 0.12, 0.13), false, Vector3(84, -12, 0), 18, 0.6)
	C.caixa(raiz, "QuadroBicicleta", Vector3(4.05, 0.34, -6.22), Vector3(0.75, 0.05, 0.05), Color(0.5, 0.2, 0.18), false, Vector3(0, -24, 8), 0.5, 0.5)
	C.caixa(raiz, "CaixaCorreioTorta", Vector3(1.35, 0.78, -2.72), Vector3(0.34, 0.3, 0.5), Color(0.55, 0.3, 0.2), false, Vector3(9, 14, 12), 0.6, 0.4)
	C.cilindro(raiz, "PosteCorreio", Vector3(1.35, 0.32, -2.78), 0.035, 0.035, 0.7, Color(0.35, 0.28, 0.2), false, Vector3(0, 0, 10), 8)
	# Portão do Marley aberto e torto depois da bomba.
	C.caixa(raiz, "PortaoMarleyAberto", Vector3(1.28, 0.72, -3.62), Vector3(1.7, 1.35, 0.05),
		Color(0.32, 0.32, 0.34, 0.55), true, Vector3(0, 74, 3), 0.5, 0.6)


## Móveis íntegros do prólogo nos MESMOS lugares dos quebrados de depois
## (sofá/mesa/geladeira/cama/guarda-roupa), pra casa não nascer destruída
## na noite anterior. Sem colisão: no prólogo ninguém anda livre.
func _moveis_antes() -> void:
	var raiz := Node3D.new()
	raiz.name = "MoveisAntes"
	add_child(raiz)
	_antes(raiz)
	# Sofá reto com braços, almofadas e manta (Marley deita nele).
	C.caixa(raiz, "SofaAntes", Vector3(-2.9, 0.25, -9.2), Vector3(2.1, 0.5, 0.92), Color(0.43, 0.51, 0.61), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "tecido")
	C.caixa(raiz, "EncostoSofa", Vector3(-2.9, 0.68, -9.58), Vector3(2.1, 0.62, 0.24), Color(0.4, 0.48, 0.58), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "tecido")
	for lado: float in [-1.0, 1.0]:
		C.caixa(raiz, "BracoSofa", Vector3(-2.9 + lado * 1.02, 0.5, -9.2), Vector3(0.26, 0.5, 0.92), Color(0.4, 0.48, 0.58), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "tecido")
	for i: int in 2:
		C.caixa(raiz, "AlmofadaSofa", Vector3(-3.42 + float(i) * 1.04, 0.58, -9.38), Vector3(0.5, 0.42, 0.16),
			[Color(0.72, 0.45, 0.3), Color(0.45, 0.58, 0.5)][i], false, Vector3(-8, 0, float(i) * 6.0 - 3.0), 0.99)
	C.caixa(raiz, "MantaSofa", Vector3(-2.15, 0.54, -9.05), Vector3(0.62, 0.07, 0.8), Color(0.62, 0.35, 0.32), false, Vector3(0, 8, 0), 0.99, 0.0, 0.0, 0.7)
	C.caixa(raiz, "TapeteLimpo", Vector3(-2.7, 0.115, -8.8), Vector3(2.45, 0.02, 1.65), Color(0.55, 0.3, 0.33), false, Vector3.ZERO, 0.99, 0.0, 0.0, 0.8)
	C.esfera(raiz, "PlantaVerdeAntes", Vector3(0.9, 0.88, -7.7), 0.44, Color(0.2, 0.44, 0.18), Vector3(1, 0.88, 1), false, 0.98)
	# Mesa da cozinha nivelada com pernas (a posta/jornal apoiam nela).
	C.caixa(raiz, "MesaCozinhaAntes", Vector3(3.1, 0.71, -13.4), Vector3(1.5, 0.08, 0.95), Color(0.5, 0.36, 0.22), false, Vector3.ZERO, 0.8, 0.0, 0.0, 0.45)
	for px: float in [-0.66, 0.66]:
		for pz: float in [-0.38, 0.38]:
			C.cilindro(raiz, "PeMesa", Vector3(3.1 + px, 0.35, -13.4 + pz), 0.035, 0.035, 0.7, Color(0.42, 0.3, 0.19), false, Vector3.ZERO, 8)
	# Geladeira em pé com ímãs, foto e recado.
	C.caixa(raiz, "GeladeiraAntes", Vector3(4.02, 0.92, -12.55), Vector3(0.72, 1.84, 0.68), Color(0.82, 0.83, 0.8), false, Vector3.ZERO, 0.35, 0.25)
	C.caixa(raiz, "PortaFreezer", Vector3(3.65, 1.48, -12.55), Vector3(0.03, 0.62, 0.6), Color(0.76, 0.77, 0.74), false, Vector3.ZERO, 0.35, 0.25)
	for i: int in 5:
		C.cilindro(raiz, "ImaGeladeira", Vector3(3.63, 1.15 + float(i % 3) * 0.22, -12.78 + float(i) * 0.13), 0.028, 0.028, 0.02,
			[Color(0.8, 0.3, 0.25), Color(0.3, 0.55, 0.8), Color(0.9, 0.75, 0.25), Color(0.35, 0.65, 0.4), Color(0.7, 0.4, 0.65)][i], false, Vector3(0, 0, 90), 10, 0.4)
	C.caixa(raiz, "RecadoGeladeira", Vector3(3.63, 1.08, -12.68), Vector3(0.02, 0.24, 0.3), Color(0.92, 0.9, 0.8), false, Vector3(0, 0, 3))
	C.texto_3d(raiz, "volto já\n— pai", Vector3(3.6, 1.08, -12.68), Vector3(0, -90, 0), 48, 0.0013, Color(0.2, 0.25, 0.45), 14.0)
	# Fogão com chama azul e panela no fogo.
	var chama: Node3D = C.cilindro(raiz, "ChamaFogao", Vector3(3.79, 0.95, -12.07), 0.085, 0.1, 0.045, Color(0.3, 0.55, 1.0), false, Vector3.ZERO, 14, 0.4)
	(chama.get_child(0) as MeshInstance3D).material_override = C.material(Color(0.3, 0.55, 1.0), 0.4, 0.0, 1.6)
	# Cama arrumada com cobertor e travesseiro; mochila encostada.
	C.caixa(raiz, "CamaAntes", Vector3(-3.55, 0.32, -13.9), Vector3(1.5, 0.5, 2.1), Color(0.55, 0.5, 0.58), false, Vector3.ZERO, 0.98, 0.0, 0.0, 0.7)
	C.caixa(raiz, "CobertorCama", Vector3(-3.55, 0.6, -14.25), Vector3(1.44, 0.09, 1.35), Color(0.3, 0.45, 0.62), false, Vector3(0, 2, 0), 0.99, 0.0, 0.0, 0.7)
	C.caixa(raiz, "TravesseiroCama", Vector3(-3.55, 0.62, -13.18), Vector3(0.78, 0.16, 0.45), Color(0.9, 0.88, 0.82), false, Vector3(-6, 0, 0), 0.99)
	C.caixa(raiz, "MochilaAntes", Vector3(-2.05, 0.3, -13.35), Vector3(0.42, 0.55, 0.26), Color(0.22, 0.34, 0.25), false, Vector3(-10, -24, 0))
	# Guarda-roupa reto com portas e puxadores.
	C.caixa(raiz, "GuardaRoupaAntes", Vector3(-4.02, 1.05, -11.6), Vector3(0.68, 2.1, 1.6), Color(0.46, 0.32, 0.2), false, Vector3.ZERO, 0.82, 0.0, 0.0, 0.45)
	for i: int in 2:
		C.caixa(raiz, "PortaGuardaRoupa", Vector3(-3.66, 1.05, -12.0 + float(i) * 0.8), Vector3(0.03, 1.92, 0.74), Color(0.42, 0.29, 0.18), false)
		C.cilindro(raiz, "PuxadorGuarda", Vector3(-3.62, 1.05, -11.68 + float(i) * 0.16), 0.018, 0.018, 0.22, Color(0.62, 0.58, 0.45), false, Vector3.ZERO, 8, 0.4)
	# Abajur aceso do quarto (emissivo; a luz do cômodo já existe).
	var abajur: Node3D = C.cilindro(raiz, "AbajurAceso", Vector3(-3.9, 0.66, -12.3), 0.12, 0.16, 0.3, Color(1.0, 0.8, 0.5), false, Vector3.ZERO, 12, 0.8)
	(abajur.get_child(0) as MeshInstance3D).material_override = C.material(Color(1.0, 0.8, 0.5), 0.8, 0.0, 1.1)
	# Luz vazando embaixo da porta do banheiro.
	C.caixa(raiz, "LuzBanheiro", Vector3(-0.45, 0.1, -14.74), Vector3(0.78, 0.035, 0.05), Color(1.0, 0.82, 0.52), false, Vector3.ZERO, 0.6, 0.0, 1.2)
	# Carros estacionados na rua (a rua não nasce vazia).
	for dados: Array in [[Vector3(-13.5, 0, 3.4), 4.0, Color(0.62, 0.3, 0.26)], [Vector3(24.5, 0, 8.7), 178.0, Color(0.35, 0.45, 0.6)], [Vector3(44.5, 0, 3.4), -3.0, Color(0.72, 0.7, 0.66)]]:
		var carro_e := Node3D.new()
		carro_e.position = dados[0]
		carro_e.rotation_degrees = Vector3(0, dados[1], 0)
		raiz.add_child(carro_e)
		C.caixa(carro_e, "CarroEstacionado", Vector3(0, 0.55, 0), Vector3(4.1, 0.75, 1.75), dados[2], false, Vector3.ZERO, 0.35, 0.55, 0.0, 0.3)
		C.caixa(carro_e, "CabineEstacionado", Vector3(-0.15, 1.12, 0), Vector3(2.1, 0.62, 1.6), Color(0.3, 0.45, 0.55), false, Vector3.ZERO, 0.18, 0.4)
		for sx: float in [-1.35, 1.35]:
			for sz: float in [-0.82, 0.82]:
				C.cilindro(carro_e, "RodaEstacionado", Vector3(sx, 0.34, sz), 0.34, 0.34, 0.24, Color(0.06, 0.06, 0.06), false, Vector3(90, 0, 0), 16)
	# Bandeira inteira da escola.
	C.caixa(raiz, "BandeiraAntes", Vector3(-12.14, 5.55, 13.7), Vector3(1.32, 0.78, 0.03), Color(0.18, 0.52, 0.3), false, Vector3(0, 0, -2), 0.98)
	C.caixa(raiz, "LosangoBandeiraAntes", Vector3(-12.2, 5.57, 13.73), Vector3(0.58, 0.42, 0.015), Color(0.88, 0.74, 0.2), false, Vector3(0, 0, 45), 0.98)


## Mercado Ultra funcionando na noite do prólogo: vitrine inteira, porta
## de enrolar aberta, cartazes de preço e carrinhos enfileirados.
func _mercado_antes() -> void:
	var raiz := Node3D.new()
	raiz.name = "MercadoAntes"
	add_child(raiz)
	_antes(raiz)
	for lado: float in [-1.0, 1.0]:
		C.caixa(raiz, "VitrineInteira", Vector3(39.0 + lado * 3.55, 1.5, -5.8), Vector3(2.4, 2.6, 0.05), Color(0.85, 0.9, 0.92, 0.32), false, Vector3.ZERO, 0.12, 0.3, 0.35)
	C.caixa(raiz, "PortaEnrolarAberta", Vector3(39, 3.32, -5.85), Vector3(4.3, 0.35, 0.09), Color(0.6, 0.62, 0.65), false, Vector3.ZERO, 0.45, 0.6)
	C.caixa(raiz, "InteriorAceso", Vector3(39, 2.2, -12.5), Vector3(8.6, 4.2, 0.2), Color(1.0, 0.94, 0.8), false, Vector3.ZERO, 0.8, 0.0, 0.55)
	for i: int in 3:
		var cx: float = 34.85 + float(i) * 1.05
		C.caixa(raiz, "CartazPreco", Vector3(cx, 1.85, -5.72), Vector3(0.85, 1.1, 0.03), Color(0.95, 0.85, 0.3), false, Vector3(0, 0, float(i) * 2.0 - 2.0))
		C.texto_3d(raiz, ["OFERTA\nARROZ 5kg", "OFERTA\nFEIJÃO 1kg", "OFERTA\nCAFÉ 500g"][i], Vector3(cx, 1.85, -5.69), Vector3.ZERO, 56, 0.0018, Color(0.62, 0.14, 0.1), 34.0)
	for i: int in 3:
		C.caixa(raiz, "CarrinhoFileira", Vector3(42.6, 0.5, -4.6 + float(i) * 0.85), Vector3(0.95, 0.72, 0.6), Color(0.65, 0.67, 0.7), false, Vector3.ZERO, 0.4, 0.7)


## Vegetação/mundo vivo extra em MultiMesh (RNG próprio pra não deslocar
## o sorteio do resto do bairro). Grupo vegetacao_densa: a qualidade
## adaptativa reduz a contagem na Baixa/Média.
func _vegetacao_extra() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# Arbustos nas praças, lotes e canteiro da Murilo.
	var malha_arbusto := SphereMesh.new()
	malha_arbusto.radius = 0.5
	malha_arbusto.height = 1.0
	malha_arbusto.radial_segments = 8
	malha_arbusto.rings = 5
	var arbustos: Array = []
	for i: int in 130:
		var zona: int = i % 4
		var pos: Vector3
		if zona == 0:
			pos = Vector3(rng.randf_range(24, 39), 0.32, rng.randf_range(-35.5, -27.5))
		elif zona == 1:
			pos = Vector3(rng.randf_range(-42, -28), 0.32, rng.randf_range(-0.5, 8.5))
		elif zona == 2:
			pos = Vector3(59.0 + rng.randf_range(-0.35, 0.35), 0.34, rng.randf_range(-19, 21))
		else:
			pos = Vector3(rng.randf_range(-24, 64), 0.32, rng.randf_range(-19.3, -17.8))
		var esc: float = rng.randf_range(0.6, 1.5)
		arbustos.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(esc, esc * 0.72, esc)), pos))
	var mmi_arb: MultiMeshInstance3D = C.multimesh(self, "Arbustos", malha_arbusto, Color(0.24, 0.4, 0.18), arbustos, 58.0,
		"vegetacao_densa", [], Visual.material_vento("folhagem", Color(0.28, 0.44, 0.2), 0.03, 0.8, 3.2))
	mmi_arb.add_to_group("visual_vento")
	# Folhas secas acumuladas nas calçadas e no meio-fio.
	var malha_folha := BoxMesh.new()
	malha_folha.size = Vector3(0.22, 0.02, 0.16)
	var folhas: Array = []
	for i: int in 520:
		var lado_rua: float = 0.7 if i % 2 == 0 else 11.3
		var pos_f := Vector3(rng.randf_range(-25, 65), 0.14, lado_rua + rng.randf_range(-0.9, 0.9))
		var esc_f: float = rng.randf_range(0.45, 1.05)
		folhas.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * esc_f), pos_f))
	var mmi_folhas: MultiMeshInstance3D = C.multimesh(self, "FolhasSecas", malha_folha, Color(0.47, 0.37, 0.21), folhas, 40.0,
		"vegetacao_densa", [], Visual.material_vento("tecido", Color(0.62, 0.48, 0.27), 0.012, 0.03, 1.0, 0.0, null, false))
	mmi_folhas.add_to_group("visual_vento")
	# Flores caídas dos flamboyants (tapete vermelho no chão).
	var flores: Array = []
	for centro_flor: Vector3 in [Vector3(20.5, 0.15, 12.8), Vector3(-35.0, 0.15, -2.0)]:
		for i: int in 90:
			var pos_fl: Vector3 = centro_flor + Vector3(rng.randf_range(-2.6, 2.6), 0, rng.randf_range(-2.0, 2.0))
			flores.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), pos_fl))
	C.multimesh(self, "FloresFlamboyant", malha_folha, Color(0.72, 0.26, 0.14), flores, 44.0,
		"vegetacao_densa", [], Visual.material_superficie("tecido", Color(0.78, 0.3, 0.16), 1.0))
	# Trepadeira subindo o muro sul dos quintais.
	var trepadeira: Array = []
	for i: int in 110:
		var pos_t := Vector3(rng.randf_range(-28, 28), rng.randf_range(0.4, 2.0), -16.38)
		if pos_t.x > 29.0:
			continue
		var esc_t: float = rng.randf_range(0.5, 1.1)
		trepadeira.append(Transform3D(Basis.IDENTITY.scaled(Vector3(esc_t, esc_t, 0.35)), pos_t))
	var mmi_trep: MultiMeshInstance3D = C.multimesh(self, "TrepadeiraMuro", malha_arbusto, Color(0.22, 0.38, 0.17), trepadeira, 52.0,
		"vegetacao_densa", [], Visual.material_vento("folhagem", Color(0.26, 0.4, 0.2), 0.02, 0.8, 2.6))
	mmi_trep.add_to_group("visual_vento")


## Peças repetidas com colisão (entulho, mureta, talude): visual junta
## num MultiMesh por lote com cor por instância; a colisão continua
## sendo caixa por peça (física fiel, desenho barato).
func _peca_lote(lote: String, pos: Vector3, tamanho: Vector3, rot_graus: Vector3, cor: Color) -> void:
	if not _lotes.has(lote):
		_lotes[lote] = {"transforms": [], "cores": []}
	var base: Basis = Basis.from_euler(Vector3(deg_to_rad(rot_graus.x), deg_to_rad(rot_graus.y), deg_to_rad(rot_graus.z)))
	(_lotes[lote]["transforms"] as Array).append(Transform3D(base.scaled(tamanho), pos))
	(_lotes[lote]["cores"] as Array).append(cor)


func _colisao_caixa(nome: String, pos: Vector3, tamanho: Vector3, rot_graus: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.set_meta("rotulo", nome)
	corpo.position = pos
	corpo.rotation_degrees = rot_graus
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)


func _fechar_lotes() -> void:
	var malha_unidade := BoxMesh.new()
	malha_unidade.size = Vector3.ONE
	for lote: String in _lotes.keys():
		var transforms: Array = _lotes[lote]["transforms"]
		var cores: Array = _lotes[lote]["cores"]
		if transforms.is_empty():
			continue
		var faixa: float = 62.0 if lote == "EntulhoLote" else 95.0
		var mmi: MultiMeshInstance3D = C.multimesh(self, lote, malha_unidade, Color.WHITE, transforms, faixa, "", cores)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if lote == "EntulhoLote":
			_depois(mmi)
	_lotes.clear()


## Qualidade mudou: parallax fora na Baixa, feixes so Media/Alta.
## (AA/upscaling/resolucao sao da frente E em configuracoes.gd.)
func _ao_mudar_qualidade_visual(nivel: int) -> void:
	Visual.aplicar_qualidade(nivel)
	for no: Node in get_tree().get_nodes_in_group("visual_feixe"):
		var n3 := no as Node3D
		if n3 != null and not era_antes:
			n3.visible = nivel > 0
	# Probe custa amostra de cubemap por pixel nos objetos dentro do
	# alcance: na Baixa o ambiente do ceu segura sozinho.
	if _probe_casa != null:
		_probe_casa.visible = nivel > 0
	if _probe_mercado != null:
		_probe_mercado.visible = nivel > 0


## Exposicao adaptativa interno/externo (GI fake): entrar na casa ou no
## mercado levanta a exposicao devagar, como o olho se adaptando; sair
## volta. So visual, nao toca em gameplay/camera.
func _atualizar_exposicao(delta: float) -> void:
	if _env == null:
		return
	var alvo: float = 1.0
	if not era_antes:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var p: Vector3 = cam.global_position
			var na_casa: bool = p.x > -4.7 and p.x < 4.7 and p.z > -15.3 and p.z < -6.6 and p.y < 3.6
			var no_mercado: bool = p.x > 33.8 and p.x < 44.2 and p.z > -16.3 and p.z < -5.6 and p.y < 5.2
			if na_casa or no_mercado:
				alvo = 1.12
	_exposicao_atual = lerpf(_exposicao_atual, alvo, clampf(delta * 1.8, 0.0, 1.0))
	_env.tonemap_exposure = _exposicao_atual


# ================================================================ VISUAL D
## Decals procedurais (planos sem colisor, fora do caminho fisico) +
## sombras de contato/AO de canto em lote. Destruicao so na era depois;
## umidade/grafite valem pras duas eras. Grupo visual_detalhe p/ a
## frente E aplicar visibility ranges/auditar.
func _decals_e_contato() -> void:
	var sempre := Node3D.new()
	sempre.name = "DecalsSempre"
	add_child(sempre)
	var depois: Node3D = _depois(Node3D.new())
	depois.name = "DecalsDepois"
	add_child(depois)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777001
	# --- sempre: umidade na base das paredes, grafite, ferrugem antiga
	for x: float in [-3.4, 3.4, 10.5, 23.0]:
		Visual.decal(sempre, "umidade", Vector3(x, 0.55, -6.83), Vector3.ZERO, Vector2(2.6, 1.1), 0.8)
	Visual.decal(sempre, "umidade", Vector3(35.4, 0.7, -5.78), Vector3.ZERO, Vector2(3.0, 1.4), 0.85)
	Visual.decal(sempre, "umidade", Vector3(42.6, 0.7, -5.78), Vector3.ZERO, Vector2(3.0, 1.4), 0.85)
	Visual.decal(sempre, "grafite", Vector3(-8.0, 1.15, -16.4), Vector3.ZERO, Vector2(4.2, 1.7), 0.9, 55.0)
	Visual.decal(sempre, "grafite", Vector3(18.0, 1.1, -16.4), Vector3.ZERO, Vector2(3.6, 1.6), 0.85, 55.0)
	Visual.decal(sempre, "grafite", Vector3(49.0, 1.6, 13.42), Vector3(0, 180, 0), Vector2(5.0, 2.2), 0.8, 60.0)
	for i: int in 6:
		Visual.decal(sempre, "umidade", Vector3(-20.0 + float(i) * 13.0, 0.34, -21.1), Vector3.ZERO, Vector2(6.5, 0.68), 0.7, 55.0)
	Visual.decal(sempre, "ferrugem", Vector3(39.0, 3.1, -5.78), Vector3.ZERO, Vector2(1.4, 2.2), 0.75)
	Visual.decal(sempre, "ferrugem", Vector3(31.5, 0.1, -20.55), Vector3(-90, 0, 0), Vector2(2.6, 1.6), 0.8)
	# --- depois: fuligem, impacto, descascado, oleo, pneu, rachadura
	Visual.decal(depois, "fuligem", Vector3(-3.1, 2.75, -6.83), Vector3.ZERO, Vector2(2.4, 1.5), 0.95)
	Visual.decal(depois, "fuligem", Vector3(39.0, 3.6, -5.78), Vector3.ZERO, Vector2(5.5, 1.8), 0.8)
	Visual.decal(depois, "impacto", Vector3(1.8, 1.9, -6.83), Vector3.ZERO, Vector2(1.5, 1.5), 0.9)
	Visual.decal(depois, "impacto", Vector3(42.4, 2.4, -5.78), Vector3.ZERO, Vector2(1.8, 1.8), 0.85)
	Visual.decal(depois, "descascado", Vector3(-10.5, 1.7, -7.14), Vector3.ZERO, Vector2(3.4, 2.4), 0.9)
	Visual.decal(depois, "descascado", Vector3(23.0, 1.8, -7.14), Vector3.ZERO, Vector2(3.0, 2.6), 0.85)
	Visual.decal(depois, "rachadura", Vector3(0.2, 1.9, -7.16), Vector3.ZERO, Vector2(2.2, 2.6), 0.9)
	Visual.decal(depois, "rachadura", Vector3(39.0, 0.1, -8.6), Vector3(-90, 24, 0), Vector2(3.2, 3.2), 0.85)
	Visual.decal(depois, "mancha", Vector3(0.4, 0.09, -10.2), Vector3(-90, 40, 0), Vector2(3.4, 2.6), 0.8, 34.0)
	Visual.decal(depois, "fuligem", Vector3(3.6, 2.5, -14.8), Vector3.ZERO, Vector2(2.6, 1.4), 0.85, 30.0)
	for pos_carro: Vector3 in [Vector3(-7, 0.045, 4.2), Vector3(4.5, 0.045, 8.6), Vector3(30, 0.045, 8.8), Vector3(47, 0.045, 6.0)]:
		Visual.decal(depois, "oleo", pos_carro, Vector3(-90, rng.randf_range(0, 180), 0), Vector2(4.6, 3.0), 0.95)
		Visual.decal(depois, "fuligem", pos_carro + Vector3(0, 0.012, 0), Vector3(-90, rng.randf_range(0, 180), 0), Vector2(5.6, 3.8), 0.7)
	# Marcas de pneu (frenagem/arrasto) ao longo da Josino.
	for dados: Array in [[-2.0, 4.6, 88.0], [8.0, 7.4, 92.0], [21.0, 5.2, 86.0], [33.0, 7.8, 95.0], [44.0, 5.6, 90.0]]:
		Visual.decal(depois, "pneu", Vector3(dados[0], 0.045, dados[1]), Vector3(-90, dados[2], 0), Vector2(1.1, 7.5), 0.75, 52.0)
	# Rachaduras e manchas espalhadas (semeadas, sem repeticao obvia:
	# rotacao/escala/intensidade variam por instancia).
	for i: int in 26:
		var px: float = rng.randf_range(-24, 62)
		if px > 12.2 and px < 15.8:
			continue
		var tipo: String = "rachadura" if i % 2 == 0 else "mancha"
		Visual.decal(depois, tipo, Vector3(px, 0.045, rng.randf_range(2.6, 9.4)),
			Vector3(-90, rng.randf_range(0, 360), 0),
			Vector2(rng.randf_range(1.6, 3.6), rng.randf_range(1.6, 3.6)), rng.randf_range(0.5, 0.9), 46.0)
	for i: int in 14:
		Visual.decal(depois, "mancha", Vector3(rng.randf_range(-24, 62), 0.145, rng.randf_range(-1.2, 1.6)),
			Vector3(-90, rng.randf_range(0, 360), 0), Vector2(1.8, 1.4), 0.65, 42.0)
	# --- sombras de contato (AO falso): carros, casas, mercado, postes,
	# arvores, entulho, cantos internos. 1 draw call, sem colisor.
	var contato: Array = []
	for dados: Array in [[Vector3(-7, 0.04, 4.2), 14.0], [Vector3(4.5, 0.04, 8.6), -96.0],
			[Vector3(19.5, 0.04, 3.4), 172.0], [Vector3(30, 0.04, 8.8), 38.0], [Vector3(47, 0.04, 6.0), 90.0]]:
		contato.append([dados[0], Vector2(5.2, 2.9), dados[1]])
	for x: float in [-20.0, -10.5, 0.0, 10.5, 23.0]:
		contato.append([Vector3(x, 0.05, -6.4), Vector2(8.6, 1.7), 0.0])
	contato.append([Vector3(39, 0.05, -5.3), Vector2(11.0, 1.9), 0.0])
	contato.append([Vector3(31.5, 0.05, -20.4), Vector2(3.6, 1.8), 0.0])
	for px: float in [-12.0, 2.0, 24.0, 38.0]:
		contato.append([Vector3(px, 0.145, 11.2), Vector2(1.1, 1.1), 0.0])
	for pos_arv: Vector3 in [Vector3(-6.2, 0.05, -4.6), Vector3(17.8, 0.05, -4.8), Vector3(27.6, 0.05, -5.2),
			Vector3(20.5, 0.145, 12.8), Vector3(-2.5, 0.145, 12.7), Vector3(46.5, 0.145, 12.7)]:
		contato.append([pos_arv, Vector2(2.6, 2.6), 0.0])
	for pos_ent: Vector3 in [Vector3(-12, 0.04, 6), Vector3(21, 0.04, 7.5), Vector3(35, 0.04, 5), Vector3(-15.5, 0.04, 6)]:
		contato.append([pos_ent, Vector2(4.4, 3.4), 20.0])
	# Cantos internos da casa e do mercado (oclusao de canto).
	contato.append([Vector3(0, 0.085, -14.5), Vector2(8.8, 1.3), 0.0])
	contato.append([Vector3(-4.0, 0.085, -11), Vector2(1.3, 7.8), 0.0])
	contato.append([Vector3(4.0, 0.085, -11), Vector2(1.3, 7.8), 0.0])
	contato.append([Vector3(39, 0.1, -15.4), Vector2(9.4, 1.5), 0.0])
	contato.append([Vector3(39, 0.1, -6.7), Vector2(9.4, 1.4), 0.0])
	Visual.sombras_contato(self, "SombrasContato", contato, 0.8)
	# Detritos decorativos sem colisor e fora do caminho (calcadas,
	# margens, frente das vitrines): papeis e cacos de vidro.
	var malha_papel := BoxMesh.new()
	malha_papel.size = Vector3(0.3, 0.012, 0.42)
	var papeis: Array = []
	var cores_papel: Array = []
	for i: int in 170:
		var lado: float = 0.6 if i % 2 == 0 else 11.4
		papeis.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)),
			Vector3(rng.randf_range(-24, 62), 0.135, lado + rng.randf_range(-1.0, 1.0))))
		cores_papel.append(Color(0.85, 0.82, 0.74).darkened(rng.randf_range(0, 0.45)))
	var mmi_papeis: MultiMeshInstance3D = C.multimesh(depois, "PapeisRua", malha_papel, Color.WHITE,
		papeis, 40.0, "visual_detalhe", cores_papel)
	mmi_papeis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var malha_caco := BoxMesh.new()
	malha_caco.size = Vector3(0.16, 0.015, 0.11)
	var cacos: Array = []
	for i: int in 130:
		var centro: Vector3 = Vector3(39, 0.06, -4.9) if i % 2 == 0 else Vector3(-3.1, 0.06, -6.1)
		cacos.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)),
			centro + Vector3(rng.randf_range(-2.6, 2.6), 0, rng.randf_range(-0.7, 0.7))))
	var mmi_cacos: MultiMeshInstance3D = C.multimesh(depois, "CacosVidro", malha_caco, Color(0.55, 0.68, 0.72),
		cacos, 36.0, "visual_detalhe", [], Visual.material_vidro(Color(0.55, 0.68, 0.72, 0.55)))
	mmi_cacos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Feixes de luz por shader (volumetria fake; fog volumetrico nao existe
## no Mobile) + poeira suspensa dentro deles. So era depois (sol entrando
## pelas frestas); grupo visual_feixe + particulas p/ qualidade.
func _feixes_e_poeira() -> void:
	var raiz: Node3D = _depois(Node3D.new())
	raiz.name = "FeixesDepois"
	add_child(raiz)
	# Direcao de viagem da luz do sol (depois): -Z do transform do sol.
	var dir_sol: Vector3 = -_sol.transform.basis.z.normalized()
	Visual.feixe(raiz, Vector3(-3.1, 1.95, -6.75), dir_sol, 4.6, 1.5, 0.9)
	Visual.feixe(raiz, Vector3(0.6, 3.0, -8.4), dir_sol, 4.2, 2.2, 0.75)
	Visual.feixe(raiz, Vector3(39.0, 3.1, -5.8), dir_sol, 6.5, 3.6, 0.85)
	Visual.feixe(raiz, Vector3(35.6, 2.4, -5.8), dir_sol, 5.0, 2.0, 0.6)
	Visual.feixe(raiz, Vector3(14.0, 5.5, 2.0), dir_sol, 8.0, 3.2, 0.4)
	_poeira_feixe(raiz, Vector3(-1.2, 1.5, -8.6), Vector3(2.6, 1.3, 1.8), 130)
	_poeira_feixe(raiz, Vector3(39.5, 1.8, -8.2), Vector3(2.4, 1.6, 2.2), 150)


func _poeira_feixe(pai: Node, pos: Vector3, extents: Vector3, quantidade: int) -> void:
	var poeira := GPUParticles3D.new()
	poeira.name = "PoeiraFeixe"
	poeira.position = pos
	poeira.amount = quantidade
	poeira.lifetime = 7.0
	poeira.add_to_group("particulas")
	poeira.add_to_group("visual_feixe")
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = extents
	mat.direction = Vector3(0.4, -0.12, 0.3)
	mat.spread = 30.0
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.22
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.5
	mat.scale_max = 1.3
	mat.color = Color(1.0, 0.88, 0.68, 0.5)
	poeira.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.02
	malha.height = 0.04
	malha.radial_segments = 6
	malha.rings = 4
	var mat_m := StandardMaterial3D.new()
	mat_m.albedo_color = Color(1.0, 0.88, 0.68, 0.5)
	mat_m.emission_enabled = true
	mat_m.emission = Color(1.0, 0.82, 0.58)
	mat_m.emission_energy_multiplier = 0.7
	mat_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material = mat_m
	poeira.draw_pass_1 = malha
	poeira.visibility_range_end = 40.0
	pai.add_child(poeira)


## ReflectionProbes estaticos (suportados no Mobile, ate 8/malha):
## reflexo coerente + ambient local = transicao interno/externo de GI.
## Captura unica ao montar (era depois); no prologo a intensidade cai.
func _probes_reflexo() -> void:
	_probe_casa = ReflectionProbe.new()
	_probe_casa.name = "ProbeCasa"
	_probe_casa.position = Vector3(0, 1.7, -11)
	_probe_casa.size = Vector3(9.2, 3.4, 8.2)
	_probe_casa.origin_offset = Vector3.ZERO
	_probe_casa.box_projection = true
	_probe_casa.intensity = 0.55
	_probe_casa.max_distance = 14.0
	_probe_casa.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe_casa.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe_casa.ambient_color = Color(0.42, 0.36, 0.3)
	add_child(_probe_casa)
	_probe_mercado = ReflectionProbe.new()
	_probe_mercado.name = "ProbeMercado"
	_probe_mercado.position = Vector3(39, 2.4, -11)
	_probe_mercado.size = Vector3(10.2, 4.8, 10.2)
	_probe_mercado.box_projection = true
	_probe_mercado.intensity = 0.5
	_probe_mercado.max_distance = 16.0
	_probe_mercado.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe_mercado.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe_mercado.ambient_color = Color(0.36, 0.38, 0.4)
	add_child(_probe_mercado)


# ================================================================ FUSÃO B
## Chão/asfalto/calçada/base são as maiores superfícies da tela e
## pagavam triplanar (albedo+normal+ORM x 3 planos = 9 amostras/pixel).
## Caixa alinhada aos eixos não precisa: UV planar com densidade igual
## nos dois eixos (escala pela dimensão real) dá o mesmo desenho no
## topo por 1/3 das amostras. Parede/prédio continuam triplanar (perto
## do jogador, silhueta importa). Lados finos (meio-fio) esticam um
## pouco na vertical — 18cm rente ao chão, não se percebe.
func _chao_planar() -> void:
	var tipos: Dictionary = {
		"ChaoDistante": "terra", "Base": "terra", "CanteiroMurilo": "terra",
		"AsfaltoJosino": "asfalto", "AsfaltoMurilo": "asfalto",
		"AvCaculaBarreto": "asfalto", "AvAdelNunes": "asfalto",
		"AvJoseTomaz": "asfalto", "CalcadaSul": "calcada",
		"CalcadaNorte": "calcada", "MeioFioSul": "concreto",
		"MeioFioNorte": "concreto", "LajeCaida": "concreto",
	}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if not tipos.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var mat := mi.material_override as StandardMaterial3D
		if mat == null or not mat.uv1_triplanar:
			continue
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		# 0,72 repetições/m = mesma densidade do triplanar anterior.
		mi.material_override = Visual.material_superficie(
			String(tipos[rotulo]), mat.albedo_color,
			snappedf(maxf(tam.x * 0.72, 0.5), 0.5), false, false, 1.0,
			snappedf(maxf(tam.z * 0.72, 0.5), 0.5))


## Funde MeshInstances estáticos repetidos em MultiMesh (1 draw call
## por grupo/célula de 24m em vez de 1 por peça): copas, galhos,
## troncos de coqueiro, folhas, decals, livros, rodas, placas etc.
## Seguro por construção:
## - colisão não é tocada (shape é irmão da malha; só o desenho funde);
## - era: só funde dentro do mesmo pai de era (era_antes/era_depois);
##   descendente de nome de destruição sem pai de era não funde;
## - animado/referenciado fora: copas balançam pelo shader de vento
##   (fase por posição), o resto animado (varal, pombos, bandeira,
##   ventilador, pássaros, porta-ponte, rádio, itens, casas/farol que
##   mudam de transform entre eras, janelas que trocam de material,
##   TV do prólogo) é excluído por ancestral;
## - otim_isento respeitado; grupos visual_detalhe/visual_vento/
##   decor_distante, faixa de visibilidade e cast_shadow preservados
##   (entram na chave do grupo) p/ otimizacao.gd auditar igual;
## - célula de 24m + origem no centroide: frustum, visibility_range e
##   setor/interior do otimizacao continuam locais (lote do bairro
##   inteiro nunca sairia de tela nem do modo interior).
var _fundidos_total: int = 0
var _fundidos_grupos: int = 0


func _fundir_estaticos() -> void:
	var excluidos: Dictionary = {}
	for lista: Array in [_roupas_varal, _pombos, _passaros]:
		for n: Variant in lista:
			if n is Node:
				excluidos[n] = true
	for n2: Node in [_bandeira, _ventilador, porta, radio]:
		if n2 != null:
			excluidos[n2] = true
	for id: String in itens.keys():
		if itens[id] is Node:
			excluidos[itens[id]] = true
	for entrada: Dictionary in _casas_era:
		excluidos[entrada["no"]] = true
	for entrada_j: Dictionary in _janelas_era:
		excluidos[entrada_j["no"]] = true
	var copas_set: Dictionary = {}
	for n3: Variant in _copas:
		if n3 is Node:
			copas_set[n3] = true

	var grupos: Dictionary = {}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.material_override == null:
			continue
		if mi.mesh.get_surface_count() != 1 or mi.visibility_range_begin > 0.0:
			continue
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		# Ancestrais: exclusões, era, isento, feixe.
		var pai_fusao: Node = self
		var topo_era: Node = null
		var fora: bool = mi.is_in_group("visual_feixe")
		var ancestral: Node = mi
		while ancestral != null and ancestral != self and not fora:
			if excluidos.has(ancestral):
				fora = true
			elif copas_set.has(ancestral) and rotulo not in ["Copa", "FolhaCoqueiro"]:
				fora = true
			elif ancestral.has_meta("otim_isento") and bool(ancestral.get_meta("otim_isento")):
				fora = true
			elif _rotulo(ancestral) in ["TVLigada", "TelaTV"]:
				fora = true
			if ancestral.is_in_group("era_antes") or ancestral.is_in_group("era_depois") \
					or _rotulo(ancestral) in NOMES_DESTRUICAO:
				topo_era = ancestral  # o mais alto abaixo do mundo manda
			ancestral = ancestral.get_parent()
		if fora:
			continue
		if topo_era != null:
			if topo_era.is_in_group("era_antes") or topo_era.is_in_group("era_depois"):
				pai_fusao = topo_era
			else:
				continue  # destruição sem pai de era: não atravessa eras
		var dados: Dictionary = _assinatura_fusao(mi, rotulo)
		if dados.is_empty():
			continue
		var pos_g: Vector3 = mi.global_position
		var celula: String = "%d,%d" % [floori(pos_g.x / 24.0), floori(pos_g.z / 24.0)]
		var grupos_mi: String = ""
		for g: String in ["visual_detalhe", "visual_vento", "decor_distante"]:
			if mi.is_in_group(g):
				grupos_mi += g + ";"
		var chave: String = "%d|%s|%s|%s|%.0f|%d|%s" % [
			pai_fusao.get_instance_id(), celula, dados["malha"],
			dados["material"], mi.visibility_range_end,
			int(mi.cast_shadow), grupos_mi]
		if not grupos.has(chave):
			grupos[chave] = {"pai": pai_fusao, "itens": [], "dados": dados,
				"faixa": mi.visibility_range_end, "sombra": mi.cast_shadow,
				"grupos": grupos_mi, "rotulo": rotulo}
		(grupos[chave]["itens"] as Array).append(
			{"mi": mi, "transform": dados["transform"], "cor": dados["cor"]})

	for chave: String in grupos.keys():
		var grupo: Dictionary = grupos[chave]
		var itens_g: Array = grupo["itens"]
		var minimo: int = 2 if String(grupo["rotulo"]) in ["Copa"] \
			or String(grupo["dados"]["malha"]).begins_with("quad") else 3
		if itens_g.size() < minimo:
			continue
		var pai: Node = grupo["pai"]
		var pai_inv: Transform3D = (pai as Node3D).global_transform.affine_inverse() \
			if pai is Node3D else Transform3D.IDENTITY
		var centroide := Vector3.ZERO
		var locais: Array = []
		for item: Dictionary in itens_g:
			var t_local: Transform3D = pai_inv * (item["transform"] as Transform3D)
			locais.append(t_local)
			centroide += t_local.origin
		centroide /= float(itens_g.size())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var usa_cor: bool = String(grupo["dados"]["categoria"]) == "cor"
		mm.use_colors = usa_cor
		mm.mesh = grupo["dados"]["mesh_unidade"]
		mm.instance_count = itens_g.size()
		var minimo_aabb := Vector3(1e9, 1e9, 1e9)
		var maximo_aabb := Vector3(-1e9, -1e9, -1e9)
		for i: int in itens_g.size():
			var t2: Transform3D = locais[i]
			var rel := Transform3D(t2.basis, t2.origin - centroide)
			mm.set_instance_transform(i, rel)
			if usa_cor:
				mm.set_instance_color(i, itens_g[i]["cor"])
			var margem: float = rel.basis.get_scale().length()
			minimo_aabb = minimo_aabb.min(rel.origin - Vector3.ONE * margem)
			maximo_aabb = maximo_aabb.max(rel.origin + Vector3.ONE * margem)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Fundido_" + String(grupo["rotulo"])
		mmi.set_meta("rotulo", mmi.name)
		mmi.multimesh = mm
		mmi.material_override = grupo["dados"]["material_fusao"]
		mmi.position = centroide
		mmi.custom_aabb = AABB(minimo_aabb, maximo_aabb - minimo_aabb)
		mmi.visibility_range_end = float(grupo["faixa"])
		if mmi.visibility_range_end > 0.0:
			mmi.visibility_range_end_margin = 6.0
		mmi.cast_shadow = int(grupo["sombra"]) as GeometryInstance3D.ShadowCastingSetting
		for g2: String in String(grupo["grupos"]).split(";", false):
			mmi.add_to_group(g2)
		pai.add_child(mmi)
		for item2: Dictionary in itens_g:
			var mi2 := item2["mi"] as MeshInstance3D
			mi2.get_parent().remove_child(mi2)
			mi2.free()
		_fundidos_total += itens_g.size()
		_fundidos_grupos += 1


## Assinatura de fusão de uma malha: {} = não funde. Malha unitária +
## escala no transform só onde a textura não depende do tamanho
## (material liso, decal, copa); material texturizado exige a mesma
## caixa/cilindro exatos (UV/triplanar locais não mudam).
func _assinatura_fusao(mi: MeshInstance3D, rotulo: String) -> Dictionary:
	var mat: Material = mi.material_override
	var categoria: String = ""
	var cor := Color.WHITE
	var mat_sig: String = ""
	var mat_fusao: Material = mat
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if sm.emission_enabled or sm.heightmap_enabled:
			return {}
		var eh_decal: bool = mi.is_in_group("visual_detalhe") and mi.mesh is QuadMesh
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and not eh_decal:
			return {}
		var liso: bool = sm.albedo_texture == null and not sm.normal_enabled \
			and sm.roughness_texture == null and sm.metallic_texture == null \
			and not sm.ao_enabled and sm.albedo_color.a >= 0.99
		if liso:
			categoria = "cor"
			cor = sm.albedo_color
			mat_sig = "plano|%.2f|%.2f|%d|%d|%.2f" % [sm.roughness, sm.metallic,
				int(sm.cull_mode), int(sm.shading_mode), sm.metallic_specular]
			var dup := sm.duplicate() as StandardMaterial3D
			dup.albedo_color = Color.WHITE
			dup.vertex_color_use_as_albedo = true
			mat_fusao = dup
		else:
			categoria = "fixo"
			mat_sig = "mat|%d" % mat.get_instance_id()
	elif mat is ShaderMaterial and rotulo == "Copa":
		var sh := mat as ShaderMaterial
		categoria = "cor"
		cor = sh.get_shader_parameter("tint")
		mat_sig = "vento|%.3f|%.2f|%.2f|%.2f" % [
			float(sh.get_shader_parameter("forca_vento")),
			float(sh.get_shader_parameter("altura_ref")),
			float(sh.get_shader_parameter("escala_uv")),
			float(sh.get_shader_parameter("alpha_corte"))]
		var dup2 := sh.duplicate() as ShaderMaterial
		dup2.set_shader_parameter("tint", Color.WHITE)
		mat_fusao = dup2
	else:
		return {}

	var transform: Transform3D = mi.global_transform
	var mesh_unidade: Mesh
	var malha_sig: String
	if mi.mesh is BoxMesh:
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		if categoria == "cor":
			var caixa := BoxMesh.new()
			caixa.size = Vector3.ONE
			mesh_unidade = caixa
			malha_sig = "box_unit"
			transform.basis = transform.basis * Basis.from_scale(tam)
		else:
			mesh_unidade = mi.mesh
			malha_sig = "box|%.2f,%.2f,%.2f" % [tam.x, tam.y, tam.z]
	elif mi.mesh is QuadMesh:
		var tam_q: Vector2 = (mi.mesh as QuadMesh).size
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		mesh_unidade = quad
		malha_sig = "quad_unit"
		transform.basis = transform.basis * Basis.from_scale(Vector3(tam_q.x, tam_q.y, 1.0))
	elif mi.mesh is CylinderMesh:
		var cil := mi.mesh as CylinderMesh
		mesh_unidade = mi.mesh
		malha_sig = "cil|%.3f|%.3f|%.2f|%d" % [cil.top_radius, cil.bottom_radius,
			cil.height, cil.radial_segments]
	elif mi.mesh is SphereMesh and categoria == "cor":
		var esf := mi.mesh as SphereMesh
		var esfera := SphereMesh.new()
		esfera.radius = 0.5
		esfera.height = 1.0
		esfera.radial_segments = 16
		esfera.rings = 10
		mesh_unidade = esfera
		malha_sig = "esf_unit"
		transform.basis = transform.basis * Basis.from_scale(
			Vector3(esf.radius * 2.0, esf.height, esf.radius * 2.0))
	elif mi.mesh is ArrayMesh and rotulo == "Copa":
		mesh_unidade = mi.mesh
		malha_sig = "copa|%d" % mi.mesh.get_instance_id()
	else:
		return {}
	return {"malha": malha_sig, "material": mat_sig, "categoria": categoria,
		"cor": cor, "transform": transform, "mesh_unidade": mesh_unidade,
		"material_fusao": mat_fusao}
