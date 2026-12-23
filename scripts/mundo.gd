extends Node3D
## Quarteirão da Farolândia destruída (Capítulo 1): casa do Marley no meio do
## quarteirão, vizinhas, rua com escombros/carros queimados/árvores caídas,
## placas das avenidas reais, vão na rua pra ponte de porta, casa da Dona
## Marta e fachada do Mercado Ultra. Limites SÓ físicos (prédio desabado,
## carros empilhados, muros, entulho) — zero parede invisível.
## Eixo: rua corre em X (z entre 2 e 10); casas ao sul (z negativo).

const C := preload("res://scripts/construtor.gd")
const MesaPostaFamilia := preload("res://scenes/mesa_posta_familia.tscn")
const LuzReboteFamilia := preload("res://scenes/luz_rebote_familia.tscn")
const ArmarioCozinhaScene := preload("res://scenes/armario_cozinha.tscn")
const PrateleiraCozinhaScene := preload("res://scenes/prateleira_cozinha.tscn")
const UtensiliosFogaoScene := preload("res://scenes/utensilios_fogao.tscn")
const PiaCozinhaScene := preload("res://scenes/pia_cozinha.tscn")
const CortinaSalaScene := preload("res://scenes/cortina_sala.tscn")
const MolduraFotoScene := preload("res://scenes/moldura_foto.tscn")
const TapeteSalaScene := preload("res://scenes/tapete_sala.tscn")
const CamaQuartoAntesScene := preload("res://scenes/cama_quarto_antes.tscn")
const AcessoriosSofaAntesScene := preload("res://scenes/acessorios_sofa_antes.tscn")
const MesaCabeceiraAntesScene := preload("res://scenes/mesa_cabeceira_antes.tscn")
const GuardaRoupaAntesScene := preload("res://scenes/guarda_roupa_antes.tscn")
const MochilaQuartoAntesScene := preload("res://scenes/mochila_quarto_antes.tscn")
const Visual := preload("res://scripts/visual.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const TecidoCasa := preload("res://scripts/tecido.gd")

var porta: Node3D
var escombros_marta: Node3D
var escombros_spawn: Node3D
var itens: Dictionary = {}  # id -> Node3D (pertences na casa)
## Loot de sobrevivência (Frente AK): id -> Node3D, grupo
## "loot_sobrevivencia", meta pickup_id/item/quantidade/
## texto_interacao prontas p/ a frente de integração registrar o
## pickup no gameplay (padrão pickup:<id> de lá). Fora de `itens`
## de propósito: pertences têm fluxo próprio (etapa PERTENCES).
var loot_sobrevivencia: Dictionary = {}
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
var _exposicao_alvo: float = 1.0
var _exposicao_timer: float = 0.0
var _probe_casa: ReflectionProbe
var _probe_mercado: ReflectionProbe
var _efeitos_cena_para: Node  # otimizacao ja usada p/ efeitos (dedup)
var _efeitos_cena: Array = []  # GPUParticles3D de criar_efeito (Frente V)
var _emissores_localizados: Array = []  # [{no, era}] fogo/mar/TV (Frente AK)
## Casa ampliada (rodada 200): portas que abrem por proximidade do
## Marley (nó irmão "Marley") ou via alternar_porta_casa(nome);
## papagaio da varanda com pivôs animados no _process (só antes).
var _portas_casa: Array = []  # [{nome,pivo,fechada,aberta,alvo,manual}]
var _marley_no: Node3D
var _papagaio: Dictionary = {}  # corpo/cabeca/asa_e/asa_d/cauda
var _trafego_rua: Array = []  # [{no, velocidade, faixa_z}] so-antes
var _feixe_farol: Node3D  # feixe girando do farol (so-antes)
## Onda 2 casa (itens 351-425): malhas fundidas por era + tecido,
## nós animados da rua/casa e materiais emissivos que respiram.
var _m500a: C.Malha
var _m500s: C.Malha
var _m500d: C.Malha
var _m500t: C.Malha  # tecido antes (cortina/tapete/manta)
var _m500td: C.Malha  # tecido depois (rasgado/empoeirado)
var _anim500: Dictionary = {}


## OmniLight padrão do mundo (antes: bloco de 7 linhas copiado em 8
## lugares). `era`: 0 = duas eras, 1 = só antes, 2 = só depois.
func _luz_omni(pos: Vector3, cor: Color, energia: float, alcance: float,
		atenuacao: float = 1.0, era: int = 0, nome: String = "") -> OmniLight3D:
	var luz := OmniLight3D.new()
	if nome != "":
		luz.name = nome
	luz.position = pos
	luz.light_color = cor
	luz.light_energy = energia
	luz.omni_range = alcance
	luz.omni_attenuation = atenuacao
	if era == 1:
		_antes(luz)
	elif era == 2:
		_depois(luz)
	add_child(luz)
	return luz


## Partículas de esfera macia (fogo/fumaça/poeira): antes o mesmo
## bloco de ~25 linhas existia 5 vezes com valores diferentes.
## Retorna o nó já adicionado a `pai`; quem chama ajusta o resto
## (emissão em caixa, grupo de era) quando foge do padrão.
func _particulas_esfera(pai: Node, nome: String, pos: Vector3, quantidade: int,
		vida: float, faixa: float, cor: Color, raio: float, segmentos: int,
		direcao: Vector3, spread: float, vel_min: float, vel_max: float,
		gravidade: Vector3, escala_min: float, escala_max: float,
		emissao: float = 0.0) -> GPUParticles3D:
	var particulas := GPUParticles3D.new()
	particulas.name = nome
	particulas.position = pos
	particulas.amount = quantidade
	particulas.lifetime = vida
	particulas.add_to_group("particulas")
	var mat := ParticleProcessMaterial.new()
	mat.direction = direcao
	mat.spread = spread
	mat.initial_velocity_min = vel_min
	mat.initial_velocity_max = vel_max
	mat.gravity = gravidade
	mat.scale_min = escala_min
	mat.scale_max = escala_max
	mat.color = cor
	particulas.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = segmentos
	malha.rings = maxi(2, segmentos * 2 / 3)
	var mat_malha := StandardMaterial3D.new()
	mat_malha.albedo_color = cor
	if emissao > 0.0:
		mat_malha.emission_enabled = true
		mat_malha.emission = Color(cor.r, cor.g, cor.b)
		mat_malha.emission_energy_multiplier = emissao
	mat_malha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_malha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material = mat_malha
	particulas.draw_pass_1 = malha
	particulas.visibility_range_end = faixa
	pai.add_child(particulas)
	return particulas


## Aplica materiais PBR procedurais às peças das cenas de quarto.
## As texturas são cacheadas em Visual; cada malha recebe só o tipo
## correspondente (madeira, tecido, cerâmica ou metal).
func _texturizar_movel(no: Node, tipo_raiz: String = "") -> void:
	for filho: Node in no.get_children():
		if filho is MeshInstance3D:
			var mi := filho as MeshInstance3D
			var nome: String = String(filho.name).to_lower()
			var tipo: String = tipo_raiz
			# Raiz do "granito" (frente casa): a cor da cena era
			# descartada e todo movel ganhava madeira BRANCA
			# salpicada (guarda-roupa nogueira virava pedra clara).
			# Agora a cor autoral da cena manda; so a textura PBR
			# entra por cima. Sem material na cena, cai no padrao.
			var cor: Color = Color.WHITE
			var tem_cor: bool = false
			# surface_material_override/0 das cenas .tscn NAO e
			# material_override nem material da malha: sem ler
			# aqui, armario da cozinha/cabeceira da cama perdiam
			# a cor autoral e viravam branco chapado (print).
			var mat_cena: Material = mi.get_surface_override_material(0)
			if mat_cena == null:
				mat_cena = mi.material_override
			if mat_cena == null and mi.mesh != null \
					and mi.mesh.get_surface_count() > 0:
				mat_cena = mi.mesh.surface_get_material(0)
			if mat_cena is StandardMaterial3D:
				cor = (mat_cena as StandardMaterial3D).albedo_color
				tem_cor = true
			if "puxador" in nome or "fivela" in nome or "handle" in nome:
				tipo = "metal_pintado"
				if not tem_cor:
					cor = Color(0.72, 0.62, 0.43)
			elif "abajur" in nome or "cupula" in nome or "lampada" in nome:
				tipo = "ceramica"
				if not tem_cor:
					cor = Color(0.9, 0.78, 0.58)
			elif "mochila" in String(no.name).to_lower() or "bolso" in nome or "alca" in nome or "costura" in nome:
				tipo = "tecido"
				if not tem_cor:
					cor = Color(0.34, 0.43, 0.32)
			elif "colchao" in nome or "colcha" in nome or "travesseiro" in nome or "dobra" in nome or "queda" in nome:
				tipo = "tecido"
				if not tem_cor:
					cor = Color(0.72, 0.75, 0.78)
			elif tipo == "":
				tipo = "madeira"
				if not tem_cor:
					cor = Color(0.58, 0.39, 0.25)
			if tipo != "":
				# UV larga no movel: 1,6 repeticoes comprimia o
				# veio em listra fina salpicada na porta.
				var escala_uv: float = 0.9 if tipo == "madeira" else 1.3
				mi.material_override = Visual.material_superficie(
					tipo, cor, escala_uv, false, false, 0.9)
		_texturizar_movel(filho, tipo_raiz)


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
	_avenida_detalhes()
	_muros_frente()
	_detalhes_rua()
	_planta_bairro()
	_rota_capitulo1()
	_loot_sobrevivencia()
	_vegetacao()
	_vida_ambiente()
	_era_antes_props()
	_era_depois_props()
	_vida_cidade()
	_modelos_cc0_rua()
	_cc0_novos_bv()
	_limites_perimetro()
	_entulho_detalhado(Vector3(10.5, 0, -4.6), 2.0, 1101)
	_entulho_detalhado(Vector3(-20.0, 0, -5.7), 2.0, 1102)
	_entulho_detalhado(Vector3(44.9, 0, -4.1), 1.8, 1103)
	_entulho_detalhado(Vector3(46.2, 0, 6.2), 2.4, 1104)
	_entulho_detalhado(Vector3(-15.8, 0, 6.0), 2.6, 1105)
	_fechar_lotes()
	_radio_escombros()
	_decals_e_contato()
	_feixes_e_poeira()
	_casa_vida_50b()
	_casa_ampliada_200()
	_casa_segundo_andar_200()
	_casa_500()
	_probes_reflexo()
	_chao_planar()
	_aplicar_lod()
	_fundir_estaticos()
	_fundir_geometria()
	_fundir_interior_bw()
	_superficies_acusticas()
	# Qualidade (frente E) manda nos niveis; aqui so reagimos ao sinal
	# p/ parallax/feixes sem tocar em configuracoes.gd.
	_conectar_qualidade()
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
			_luz_tv.light_energy = 0.25 + 0.05 * sin(_tempo * 9.0) + 0.035 * sin(_tempo * 23.0)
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
		var dados_ave: Array = _passaros[i]
		var ave := dados_ave[0] as Node3D
		if ave != null:
			var ang: float = _tempo * 0.05 + float(i) * 2.1
			ave.position = Vector3(14.0 + cos(ang) * 42.0, 26.0 + sin(_tempo * 0.4 + float(i)) * 2.0, -2.0 + sin(ang) * 30.0)
			ave.rotation.y = -ang
			var bater: float = 0.55 * sin(_tempo * 6.0 + float(i) * 1.3)
			(dados_ave[1] as Node3D).rotation.z = bater
			(dados_ave[2] as Node3D).rotation.z = -bater
	_atualizar_exposicao(delta)
	_atualizar_vida(delta)
	_atualizar_portas_casa(delta)
	_atualizar_papagaio(delta)
	_atualizar_rua_viva(delta)
	_atualizar_casa_500(delta)
	# LOD dos vizinhos + efeitos de cena: registra/cria quando a
	# otimizacao do gameplay existir (irma do mundo, nasce depois do
	# montar); checagem barata 2x/s ate os dois ligarem.
	if _lod_vizinhos_para == null or _efeitos_cena_para == null:
		_lod_checagem_t -= delta
		if _lod_checagem_t <= 0.0:
			_lod_checagem_t = 0.5
			var pai: Node = get_parent()
			if pai != null:
				var otim_irma: Node = pai.get_node_or_null("Otimizacao")
				registrar_vizinhos_lod(otim_irma)
				_criar_efeitos_cena(otim_irma)


func _ambiente() -> void:
	# GI indireta equivalente (Mobile nao tem SDFGI/VoxelGI/SSAO/fog
	# volumetrico): ceu procedural como IBL (ambient + reflexo), sol
	# quente com sombra PCF, preenchimento frio do ceu, rebote quente
	# do chao (color bleeding aproximado). Estrutura/modo/distancia de
	# sombra/grupos moram aqui; TODOS os valores de atmosfera (ceu,
	# fog, ACES, glow, grading, energia/cor das 3 luzes) vem do perfil
	# unico da Frente Z (visual.aplicar_atmosfera) — menu/antes/depois
	# sao o mesmo filme. Nenhuma luz nova: sol + frio + rebote de sempre.
	_ceu_mat = ProceduralSkyMaterial.new()
	var ceu_mat: ProceduralSkyMaterial = _ceu_mat
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	ceu.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	_env = Environment.new()
	var env: Environment = _env
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = env
	ambiente.add_to_group("ambiente")  # qualidade liga/desliga o glow
	add_child(ambiente)
	_sol = DirectionalLight3D.new()
	var sol: DirectionalLight3D = _sol
	sol.name = "Sol"
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 70.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_blend_splits = true
	sol.directional_shadow_split_1 = 0.14
	sol.add_to_group("sol")
	add_child(sol)
	# Preenchimento frio (ceu oposto ao sol), sem sombra.
	_luz_fria = DirectionalLight3D.new()
	_luz_fria.name = "CeuFrio"
	_luz_fria.shadow_enabled = false
	add_child(_luz_fria)
	# Rebote quente do asfalto/terra (color bleeding): luz fraca vindo
	# de baixo, tinge fachadas sombreadas de ocre como GI faria.
	_luz_rebote = DirectionalLight3D.new()
	_luz_rebote.name = "ReboteChao"
	_luz_rebote.shadow_enabled = false
	add_child(_luz_rebote)
	# Mundo monta na era depois; aplicar_era reaplica o perfil da era
	# e _ao_mudar_qualidade_visual reaplica na troca de qualidade.
	Visual.aplicar_atmosfera(env, ceu_mat, "depois", Visual.nivel(),
		sol, _luz_fria, _luz_rebote)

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
	# Bolsao NE da praca do farol (Frente AR): chao ate as faces
	# recuadas dos aterros (norte z=40,4 / leste x=70,4) e o canto
	# sudeste sobre o fim soterrado do Canal 4.
	_base(42, 72.8, 28, 42.8, terra)
	_base(68, 72.8, 21.5, 28, terra)
	# Asfalto rachado da Josino + calçadas com meio-fio.
	var asfalto: Color = Color(0.23, 0.23, 0.24)
	for trecho: Array in [[-40.0, -30.0], [-26.0, 13.0], [15.0, 68.0]]:
		var cx: float = (trecho[0] + trecho[1]) * 0.5
		var larg: float = trecho[1] - trecho[0]
		C.caixa(self, "AsfaltoJosino", Vector3(cx, -0.04, 6), Vector3(larg, 0.12, 8.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
		C.caixa(self, "CalcadaSul", Vector3(cx, 0.03, 0.4), Vector3(larg, 0.18, 3.0), Color(0.5, 0.48, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
		C.caixa(self, "CalcadaNorte", Vector3(cx, 0.03, 11.6), Vector3(larg, 0.18, 3.0), Color(0.48, 0.46, 0.42), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
		# Meio-fio só visual e rente à calçada: com colisão e topo a
		# 0,19m ele virava degrau de 17cm que travava a cápsula.
		C.caixa(self, "MeioFioSul", Vector3(cx, 0.05, 1.85), Vector3(larg, 0.18, 0.22), Color(0.9, 0.88, 0.84), false, Vector3.ZERO, 0.92, 0.0, 0.0, 0.0, "meio_fio")
		C.caixa(self, "MeioFioNorte", Vector3(cx, 0.05, 10.15), Vector3(larg, 0.18, 0.22), Color(0.9, 0.88, 0.84), false, Vector3.ZERO, 0.92, 0.0, 0.0, 0.0, "meio_fio")
		# Sarjeta: faixa de asfalto escuro/oleoso rente ao meio-fio.
		C.caixa(self, "SarjetaSul", Vector3(cx, 0.028, 2.25), Vector3(larg, 0.025, 0.55), Color(0.16, 0.16, 0.17), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "asfalto_remendado")
		C.caixa(self, "SarjetaNorte", Vector3(cx, 0.028, 9.75), Vector3(larg, 0.025, 0.55), Color(0.16, 0.16, 0.17), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "asfalto_remendado")
	# Av. Murilo Dantas: avenida larga a leste, cruzando a Josino.
	C.caixa(self, "AsfaltoMurilo", Vector3(59, -0.04, 1.2), Vector3(8.4, 0.12, 45.4), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "CanteiroMurilo", Vector3(59, 0.1, 1.2), Vector3(1.1, 0.24, 45.4), Color(0.34, 0.4, 0.24), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	# Avenidas dos canais (Caçula Barreto / Adel Nunes / José Tomaz) com
	# ciclovia — marca registrada dos canais do Augusto Franco.
	C.caixa(self, "AvCaculaBarreto", Vector3(-24.4, -0.03, -2), Vector3(3.2, 0.12, 62), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "AvAdelNunes", Vector3(20, -0.03, 22.4), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	C.caixa(self, "AvJoseTomaz", Vector3(20, -0.03, -19.9), Vector3(92, 0.12, 3.2), asfalto, true, Vector3.ZERO, 0.96, 0.0, 0.0, 0.0, "asfalto")
	for cic: Array in [[20.0, 20.55, 92.0, 0.0], [20.0, -18.05, 92.0, 0.0]]:
		C.caixa(self, "Ciclovia", Vector3(cic[0], 0.035, cic[1]), Vector3(cic[2], 0.03, 1.1), Color(1.0, 0.98, 0.96), false, Vector3.ZERO, 0.9, 0.0, 0.0, 0.0, "ciclovia")
	C.caixa(self, "CicloviaCanal3", Vector3(-22.55, 0.035, -2), Vector3(1.1, 0.03, 62), Color(1.0, 0.98, 0.96), false, Vector3.ZERO, 0.9, 0.0, 0.0, 0.0, "ciclovia")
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
	# Remendos retangulares de asfalto novo (fundidos, 1 draw) com junta
	# de betume nas bordas; alinhados a rua como remendo de prefeitura.
	var rng_rua := RandomNumberGenerator.new()
	rng_rua.seed = 90210
	var remendos := C.Malha.new()
	for i: int in 16:
		var rx: float = rng_rua.randf_range(-23, 62)
		if rx > 11.5 and rx < 16.5:
			continue
		var rz: float = rng_rua.randf_range(3.0, 9.0)
		var rcomp: float = rng_rua.randf_range(2.2, 4.6)
		var rlarg: float = rng_rua.randf_range(1.2, 2.2)
		remendos.caixa(Vector3(rx, 0.032, rz), Vector3(rcomp, 0.028, rlarg),
			Color(0.32, 0.32, 0.34).darkened(rng_rua.randf_range(0, 0.25)))
		for borda: float in [-1.0, 1.0]:
			remendos.caixa(Vector3(rx, 0.048, rz + borda * rlarg * 0.5),
				Vector3(rcomp, 0.012, 0.09), Color(0.07, 0.07, 0.08))
			remendos.caixa(Vector3(rx + borda * rcomp * 0.5, 0.048, rz),
				Vector3(0.09, 0.012, rlarg), Color(0.07, 0.07, 0.08))
	for i: int in 6:
		var rz2: float = rng_rua.randf_range(-16, 20)
		remendos.caixa(Vector3(rng_rua.randf_range(56.5, 61.5), 0.032, rz2),
			Vector3(rng_rua.randf_range(1.4, 2.4), 0.028, rng_rua.randf_range(2.4, 4.2)),
			Color(0.32, 0.32, 0.34).darkened(rng_rua.randf_range(0, 0.25)))
	var remendos_mi: MeshInstance3D = remendos.fechar("RemendosAsfalto",
		C.material_vertice("asfalto_remendado", 0.92), false)
	remendos_mi.set_meta("otim_isento", true)
	remendos_mi.visibility_range_end = 75.0
	remendos_mi.visibility_range_end_margin = 8.0
	add_child(remendos_mi)
	# Juntas de dilatacao do meio-fio a cada ~3m (1 MultiMesh).
	var malha_junta_mf := BoxMesh.new()
	malha_junta_mf.size = Vector3(0.05, 0.19, 0.24)
	var juntas_mf: Array = []
	for i: int in 30:
		var jx2: float = -24.0 + float(i) * 3.0
		if jx2 > 12.5 and jx2 < 15.5:
			continue
		juntas_mf.append(Transform3D(Basis.IDENTITY, Vector3(jx2, 0.05, 1.85)))
		juntas_mf.append(Transform3D(Basis.IDENTITY, Vector3(jx2, 0.05, 10.15)))
	C.multimesh(self, "JuntasMeioFio", malha_junta_mf, Color(0.36, 0.35, 0.32), juntas_mf, 48.0, "")


func _parede(nome: String, pos: Vector3, tam: Vector3, cor: Color, rot: Vector3 = Vector3.ZERO) -> void:
	# Parede pintada lisa (tinta): variacao quase invisivel, sem o
	# salpico tipo granito que o usuario apontou nos prints. Dano da
	# era depois entra por decal (fuligem/rachadura), nao pela textura.
	C.caixa(self, nome, pos, tam, cor, true, rot, 0.94, 0.0, 0.0, 0.0, "tinta")


func _casa_marley() -> void:
	# Casa no MEIO do quarteirão (x=0), frente pra rua (+Z), destruída:
	# telhado desabado pra dentro, paredes rachadas, interior explorável.
	# Areia quente um tom abaixo do branco (frente casa): a 0,93 a
	# divisoria estourava chapada sob o plafon e comia a sombra;
	# assim a pintura lisa segura gradiente e a foto/movel destaca.
	var parede: Color = Color(0.84, 0.78, 0.68)
	var parede_int: Color = Color(0.87, 0.82, 0.74)
	# Paredes laterais e fundo (altura 3,1m), frente com vão de porta/janela.
	_parede("CasaParedeE", Vector3(-4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaParedeD", Vector3(4.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	# Fundo com vão de porta pro corredor sul do anexo (rodada 200:
	# quarto dos pais/banheiro/quarto 3 atrás; a folha que abre é
	# PortaCorredorSul, a antiga PortaBanheiro falsa saiu). No
	# depois o vão é só um buraco a mais na casa destruída.
	_parede("CasaFundoE", Vector3(-2.775, 1.55, -15), Vector3(3.75, 3.1, 0.3), parede)
	_parede("CasaFundoD", Vector3(2.325, 1.55, -15), Vector3(4.65, 3.1, 0.3), parede)
	_parede("CasaFundoVerga", Vector3(-0.45, 2.6, -15), Vector3(0.9, 1.0, 0.3), parede)
	_parede("CasaFrenteE", Vector3(-3.1, 1.55, -7), Vector3(2.8, 3.1, 0.3), parede)
	_parede("CasaFrenteD", Vector3(3.2, 1.55, -7), Vector3(2.6, 3.1, 0.3), parede)
	_parede("CasaVerga", Vector3(0.1, 2.75, -7), Vector3(3.6, 0.7, 0.3), parede)
	# Janela quebrada na frente (vidro estilhaçado sem colisão fina).
	C.caixa(self, "JanelaQuebrada", Vector3(-3.1, 1.8, -6.82), Vector3(1.4, 1.1, 0.04), Color(0.5, 0.62, 0.68, 0.35), false, Vector3.ZERO, 0.15, 0.3, 0.0, 0.0, "vidro")
	# Divisórias internas com vãos (quarto/cozinha). Frente BD: a
	# Divisoria1 era contínua (z -15..-10,2) e o único acesso ao
	# quarto era a fresta de 0,5m entre o braço do sofá e a divisória
	# — cápsula de 0,68m não passava e a mochila (raio 1,7m) ficava
	# inalcançável a pé (scan BFS). Agora há vão de porta de 1,15m
	# (z -11,35..-10,2) com batente; o trecho sul guarda fotos/
	# espelho/poster nos mesmos lugares de antes.
	_parede("Divisoria1", Vector3(-1.2, 1.4, -13.175), Vector3(0.22, 2.8, 3.65), parede_int)
	_parede("Divisoria1Norte", Vector3(-1.2, 1.4, -10.12), Vector3(0.22, 2.8, 0.16), parede_int)
	_parede("Divisoria2", Vector3(2.2, 1.4, -11.4), Vector3(4.4, 2.8, 0.22), parede_int)
	# Batente da porta do quarto + verga sobre o vão.
	var batente := C.Malha.new()
	var cor_batente := Color(0.55, 0.42, 0.29)
	batente.caixa(Vector3(-1.2, 1.05, -11.35), Vector3(0.3, 2.1, 0.09), cor_batente)
	batente.caixa(Vector3(-1.2, 2.16, -10.78), Vector3(0.3, 0.12, 1.24), cor_batente)
	var batente_mi: MeshInstance3D = batente.fechar("BatenteQuarto",
		C.material_vertice("madeira", 0.85))
	batente_mi.set_meta("otim_isento", true)
	add_child(batente_mi)
	# Laje/telhado desabado inclinado sobre a sala (sem atravessar: tem colisão).
	C.caixa(self, "LajeCaida", Vector3(-1.6, 2.98, -9.4), Vector3(5.6, 0.22, 4.2), Color(0.52, 0.46, 0.4), true, Vector3(10, 0, -5), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "TelhaCaida", Vector3(2.8, 0.35, -8.6), Vector3(2.6, 0.16, 2.0), Color(0.6, 0.34, 0.24), true, Vector3(-6, 18, 4), 0.95, 0.0, 0.0, 0.0, "telha")
	# Móveis tombados/quebrados: modelos CC0 profissionais (mesmos das
	# versões íntegras da era antes, com tint de poeira/cinza e tombo).
	# Nomes Sofa/MesaCozinha/Cama/TVQuebrada seguem em NOMES_DESTRUICAO.
	C.modelo_cc0(self, "sofa", "Sofa", Vector3(-2.9, 0.03, -9.2),
		Vector3(0, 10, 2), Vector3(0.79, 0.88, 0.85),
		{"cor": Color(0.74, 0.71, 0.68), "colisao": Vector3(2.6, 0.95, 0.85),
		"fallback_tam": Vector3(2.66, 0.85, 1.06),
		"fallback_cor": Color(0.32, 0.36, 0.42)})
	C.modelo_cc0(self, "tv_tubo", "TVQuebrada", Vector3(-2.7, 0.3, -7.75),
		Vector3(66, 14, 8), Vector3.ONE * 1.7,
		{"cor": Color(0.7, 0.69, 0.67), "colisao": Vector3(0.4, 0.42, 0.35),
		"fallback_tam": Vector3(0.4, 0.42, 0.35),
		"fallback_cor": Color(0.06, 0.07, 0.09)})
	C.modelo_cc0(self, "mesa_jantar", "MesaCozinha", Vector3(3.1, 0.02, -13.4),
		Vector3(2, -9, 4), Vector3(0.66, 0.85, 0.66),
		{"cor": Color(0.76, 0.72, 0.68), "colisao": Vector3(2.2, 0.85, 1.35),
		"fallback_tam": Vector3(2.26, 0.88, 1.39),
		"fallback_cor": Color(0.45, 0.32, 0.2)})
	# Cadeiras da cozinha depois: uma torta, uma caída de costas.
	# (A torta saiu de cima da geladeira caída: 2,35/-12,62 era o
	# lugar onde o corpo dela agora deita.)
	C.modelo_cc0(self, "cadeira_madeira", "CadeiraCozinhaTorta",
		Vector3(1.55, 0.02, -12.9), Vector3(0, 168, 6), Vector3.ONE,
		{"cor": Color(0.74, 0.71, 0.68), "colisao": Vector3(0.42, 0.9, 0.5),
		"fallback_tam": Vector3(0.43, 0.96, 0.54),
		"fallback_cor": Color(0.5, 0.36, 0.22)})
	C.modelo_cc0(self, "cadeira_madeira", "CadeiraCozinhaCaida",
		Vector3(3.35, 0.26, -14.05), Vector3(84, 12, 0), Vector3.ONE,
		{"cor": Color(0.72, 0.69, 0.66),
		"fallback_tam": Vector3(0.43, 0.96, 0.54),
		"fallback_cor": Color(0.5, 0.36, 0.22)})
	# Geladeira caída (sem CC0 de geladeira no catálogo). Frente BD:
	# ela deitava ao longo de Z e invadia fogão e mesa ao mesmo
	# tempo (1,7m não cabe no vão de 0,68m entre os dois). Agora
	# caiu de costas pra cozinha, como a frente -X dela manda:
	# comprimento em X, topo encostado na parede leste, porta do
	# freezer fechada, porta principal ARRANCADA (a folha está no
	# chão em _era_depois_props) mostrando a cavidade com
	# prateleiras e potes, borracha de vedação, dobradiças, pés e
	# poça do degelo na ponta oeste. Sem bloquear a rota: sobra a
	# faixa norte (divisória) e o corredor oeste da mesa.
	var geladeira := Node3D.new()
	geladeira.name = "GeladeiraCaida"
	geladeira.set_meta("rotulo", "GeladeiraCaida")
	geladeira.position = Vector3(3.38, 0.37, -12.58)
	geladeira.rotation_degrees = Vector3(0, -4, 0)
	add_child(geladeira)
	C.caixa(geladeira, "CorpoGeladeiraCaida", Vector3.ZERO,
		Vector3(1.72, 0.7, 0.7), Color(0.8, 0.8, 0.78), true,
		Vector3.ZERO, 0.42, 0.25, 0.0, 0.0, "metal_ferrugem")
	var gel_detalhe := C.Malha.new()
	var cor_porta_gel := Color(0.84, 0.84, 0.82)
	# Porta do freezer (ponta leste) + friso + puxador.
	gel_detalhe.caixa(Vector3(0.56, 0.365, 0), Vector3(0.56, 0.03, 0.62), cor_porta_gel)
	gel_detalhe.caixa(Vector3(0.26, 0.37, 0), Vector3(0.035, 0.035, 0.62),
		Color(0.5, 0.51, 0.5))
	gel_detalhe.viga(Vector3(0.34, 0.42, -0.14), Vector3(0.34, 0.42, 0.14),
		0.016, Color(0.62, 0.63, 0.62), 8)
	# Cavidade da porta arrancada: fundo escuro, vedação, prateleiras.
	gel_detalhe.caixa(Vector3(-0.3, 0.355, 0), Vector3(1.02, 0.025, 0.58),
		Color(0.32, 0.34, 0.33))
	for lado_ved: float in [-1.0, 1.0]:
		gel_detalhe.caixa(Vector3(-0.3, 0.375, lado_ved * 0.3),
			Vector3(1.06, 0.03, 0.045), Color(0.55, 0.56, 0.54))
		gel_detalhe.caixa(Vector3(-0.3 + lado_ved * 0.53, 0.375, 0),
			Vector3(0.045, 0.03, 0.6), Color(0.55, 0.56, 0.54))
	for i: int in 3:
		gel_detalhe.caixa(Vector3(-0.62 + float(i) * 0.32, 0.385, 0),
			Vector3(0.025, 0.035, 0.54), Color(0.68, 0.7, 0.68))
	# Potes/garrafa tombados dentro da cavidade (sem marca).
	gel_detalhe.cilindro(Vector3(-0.55, 0.42, -0.14), 0.055, 0.055, 0.16,
		Color(0.72, 0.5, 0.3), 10, Basis(Vector3.BACK, PI * 0.5))
	gel_detalhe.cilindro(Vector3(-0.18, 0.42, 0.13), 0.045, 0.045, 0.2,
		Color(0.4, 0.55, 0.45), 10, Basis(Vector3.BACK, PI * 0.5))
	gel_detalhe.caixa(Vector3(-0.38, 0.41, 0.16), Vector3(0.16, 0.07, 0.12),
		Color(0.78, 0.72, 0.55), Basis(Vector3.UP, 0.4))
	# Dobradiças expostas + pés na ponta oeste (base da geladeira).
	for dz_dob: float in [-0.24, 0.24]:
		gel_detalhe.caixa(Vector3(0.24, 0.39, dz_dob), Vector3(0.07, 0.04, 0.07),
			Color(0.45, 0.46, 0.45))
		gel_detalhe.cilindro(Vector3(-0.88, -0.18, dz_dob), 0.035, 0.04, 0.09,
			Color(0.2, 0.2, 0.21), 8, Basis(Vector3.BACK, PI * 0.5))
	var gel_mi: MeshInstance3D = gel_detalhe.fechar("DetalheGeladeiraCaida",
		C.material_vertice("generico", 0.45, 0.2))
	gel_mi.set_meta("otim_isento", true)
	geladeira.add_child(gel_mi)
	C.caixa(self, "PocaDegelo", Vector3(2.28, 0.085, -12.28),
		Vector3(0.85, 0.015, 0.62), Color(0.3, 0.36, 0.38, 0.8), false,
		Vector3(0, 18, 0), 0.12, 0.2)
	C.caixa(self, "PocaDegelo2", Vector3(2.62, 0.085, -12.95),
		Vector3(0.5, 0.015, 0.4), Color(0.3, 0.36, 0.38, 0.65), false,
		Vector3(0, -24, 0), 0.12, 0.2)
	# Cama de ferro CC0 enferrujada + colchão sujo torto por cima.
	C.modelo_cc0(self, "cama_ferro", "Cama", Vector3(-3.55, 0.02, -13.9),
		Vector3(0, 3, -1), Vector3(1.35, 0.92, 1.0),
		{"cor": Color(0.8, 0.74, 0.7), "colisao": Vector3(0.9, 0.75, 2.0),
		"fallback_tam": Vector3(0.9, 1.16, 2.0),
		"fallback_cor": Color(0.5, 0.46, 0.52)})
	C.caixa(self, "ColchaoSujo", Vector3(-3.55, 0.52, -13.85),
		Vector3(1.18, 0.2, 1.9), Color(0.58, 0.54, 0.48), false,
		Vector3(1, 5, -2), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(self, "LencolCaido", Vector3(-2.92, 0.34, -13.4),
		Vector3(0.05, 0.5, 0.9), Color(0.66, 0.62, 0.55), false,
		Vector3(0, 4, 3), 0.99, 0.0, 0.0, 0.0, "tecido")
	# Guarda-roupa torto com porta aberta e roupa caindo.
	C.caixa(self, "GuardaRoupa", Vector3(-4.0, 1.05, -11.6), Vector3(0.7, 2.1, 1.6), Color(0.4, 0.28, 0.18), true, Vector3(0, 0, 3), 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "PortaGuardaAberta", Vector3(-3.62, 1.0, -12.48),
		Vector3(0.04, 1.9, 0.72), Color(0.44, 0.31, 0.2), false,
		Vector3(0, -38, 2), 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "RoupaGuardaCaindo", Vector3(-3.6, 0.55, -11.9),
		Vector3(0.08, 0.85, 0.4), Color(0.42, 0.48, 0.58), false,
		Vector3(0, 6, 4), 0.99, 0.0, 0.0, 0.0, "tecido")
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
	_luz_casa = _luz_omni(Vector3(0, 2.4, -10.5), Color(1.0, 0.91, 0.8), 0.7, 9.0)
	_entulho_casa()
	# Pertences SEM marcador: objetos reais nos cômodos.
	itens["mochila"] = _item_mochila(Vector3(-3.05, 0.66, -13.8))
	itens["faca"] = _item_faca(Vector3(3.0, 0.8, -13.3))
	itens["garrafa"] = _item_garrafa(Vector3(3.55, 0.8, -13.6))
	itens["foto"] = _item_foto(Vector3(-2.35, 0.52, -9.02))


func _item_mochila(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	C.caixa(raiz, "Mochila", Vector3.ZERO, Vector3(0.42, 0.55, 0.26), Color(0.2, 0.3, 0.22), false, Vector3(-12, 20, 0))
	C.caixa(raiz, "BolsoMochila", Vector3(0, -0.08, 0.16), Vector3(0.3, 0.28, 0.08), Color(0.16, 0.24, 0.18), false, Vector3(-12, 20, 0))
	C.caixa(raiz, "FechoMochila", Vector3(0, 0.2, 0.14), Vector3(0.34, 0.07, 0.03), Color(0.13, 0.19, 0.15), false, Vector3(-12, 20, 0))
	for lado_alca_i: float in [-1.0, 1.0]:
		C.caixa(raiz, "AlcaMochila", Vector3(lado_alca_i * 0.11, 0.05, -0.16),
			Vector3(0.07, 0.42, 0.03), Color(0.14, 0.21, 0.16), false,
			Vector3(-6, 20, lado_alca_i * 4.0))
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


## Loot de sobrevivência (Frente AK): fonte no mundo dos ingredientes
## de crafting da Frente AF (pano+alcool -> bandagem,
## kit_incompleto+alcool -> kit_medico). Pontos plausíveis FORA do
## caminho crítico (casa/mercado/avenida), visual simples e
## reconhecível, SEM colisão (nunca trava rota), só era depois.
## Interação/pickup é do gameplay: cada raiz vai no grupo
## "loot_sobrevivencia" e em loot_sobrevivencia[id], com meta
## pickup_id/item/quantidade/texto_interacao pronta p/ registrar
## como pickup:<id> (mesmo padrão dos pickups de lá) e esconder ao
## pegar. Coordenadas/ids documentados em docs/cenario.md (AK).
## otim_isento na raiz: a fusão de estáticos não dissolve o item.
func _loot_sobrevivencia() -> void:
	# [id, item, posição (base do objeto), giro_y, texto]
	var definicoes: Array = [
		["pano_casa", "pano", Vector3(-3.35, 0.78, -12.15), 18.0,
			"Pegar pano limpo"],
		["alcool_casa", "alcool", Vector3(3.95, 0.97, -14.72), 0.0,
			"Pegar álcool"],
		["pano_mercado", "pano", Vector3(41.4, 1.62, -10.5), -24.0,
			"Pegar pano limpo"],
		["alcool_mercado", "alcool", Vector3(36.6, 1.62, -10.5), 0.0,
			"Pegar álcool"],
		["kit_incompleto_mercado", "kit_incompleto",
			Vector3(42.3, 0.92, -9.2), -14.0,
			"Pegar kit incompleto"],
		["alcool_farmacia", "alcool", Vector3(5.9, 0.03, 13.55), 0.0,
			"Pegar álcool"],
		["kit_incompleto_posto", "kit_incompleto",
			Vector3(27.9, 0.03, 13.55), 32.0,
			"Pegar kit incompleto"],
		["pano_avenida", "pano", Vector3(21.6, 0.13, -4.35), -38.0,
			"Pegar pano limpo"],
	]
	for definicao: Array in definicoes:
		var id: String = String(definicao[0])
		var item: String = String(definicao[1])
		var raiz := Node3D.new()
		raiz.name = "Loot_" + id
		raiz.position = definicao[2]
		raiz.rotation_degrees = Vector3(0, float(definicao[3]), 0)
		raiz.set_meta("otim_isento", true)
		raiz.set_meta("pickup_id", id)
		raiz.set_meta("item", item)
		raiz.set_meta("quantidade", 1)
		raiz.set_meta("texto_interacao", String(definicao[4]))
		raiz.add_to_group("loot_sobrevivencia")
		_depois(raiz)
		add_child(raiz)
		match item:
			"pano":
				# Pilha de panos dobrados com faixa azul: lê de longe
				# como tecido limpo, não como entulho.
				for camada: int in 3:
					C.caixa(raiz, "PanoDobrado",
						Vector3(0, 0.025 + float(camada) * 0.045, 0),
						Vector3(0.34, 0.045, 0.26),
						Color(0.88, 0.87, 0.82).darkened(
							float(camada) * 0.05),
						false, Vector3(0, float(camada) * 7.0, 0),
						0.99, 0.0, 0.0, 0.0, "tecido")
				C.caixa(raiz, "FaixaPano", Vector3(0, 0.145, 0),
					Vector3(0.35, 0.02, 0.07), Color(0.25, 0.45, 0.7),
					false, Vector3(0, 14, 0))
			"alcool":
				# Frasco de álcool: corpo translúcido azulado, rótulo
				# branco e tampa azul (distinto da garrafa de água).
				C.cilindro(raiz, "FrascoAlcool", Vector3(0, 0.13, 0),
					0.055, 0.065, 0.26, Color(0.55, 0.75, 0.85, 0.8),
					false, Vector3.ZERO, 12, 0.18)
				C.cilindro(raiz, "RotuloAlcool", Vector3(0, 0.12, 0),
					0.067, 0.067, 0.11, Color(0.93, 0.92, 0.88),
					false, Vector3.ZERO, 12, 0.7)
				C.cilindro(raiz, "TampaAlcool", Vector3(0, 0.29, 0),
					0.032, 0.032, 0.06, Color(0.15, 0.3, 0.75),
					false, Vector3.ZERO, 10, 0.45)
			"kit_incompleto":
				# Caixa de primeiros socorros ABERTA e com vão vazio:
				# cruz vermelha lê "kit", tampa aberta + slot escuro
				# lê "incompleto" (o completo do gameplay é fechado).
				C.caixa(raiz, "CaixaKitIncompleto",
					Vector3(0, 0.09, 0), Vector3(0.42, 0.18, 0.32),
					Color(0.85, 0.84, 0.8), false)
				C.caixa(raiz, "VaoKitIncompleto",
					Vector3(0.08, 0.185, 0), Vector3(0.2, 0.02, 0.24),
					Color(0.16, 0.15, 0.14), false)
				C.caixa(raiz, "CruzKitIncompletoH",
					Vector3(-0.11, 0.185, 0), Vector3(0.16, 0.02, 0.055),
					Color(0.72, 0.16, 0.14), false)
				C.caixa(raiz, "CruzKitIncompletoV",
					Vector3(-0.11, 0.185, 0), Vector3(0.055, 0.02, 0.16),
					Color(0.72, 0.16, 0.14), false)
				C.caixa(raiz, "TampaKitIncompleto",
					Vector3(0, 0.24, -0.24), Vector3(0.42, 0.03, 0.32),
					Color(0.8, 0.79, 0.75), false,
					Vector3(-58, 0, 0))
		loot_sobrevivencia[id] = raiz


func _entulho(centro: Vector3, quantidade: int, raio: float) -> void:
	# Visual em lote MultiMesh (1 draw call pra ~180 pedaços), colisão
	# separada por pedaço. Mesma sequência de RNG da versão antiga.
	for i: int in quantidade:
		var tam: float = _rng.randf_range(0.3, 1.1)
		var pos: Vector3 = centro + Vector3(_rng.randf_range(-raio, raio), tam * 0.2, _rng.randf_range(-raio * 0.7, raio * 0.7))
		var tamanho := Vector3(tam, tam * 0.5, tam * 0.75)
		var sorteio: float = _rng.randf()
		var cor: Color = Color(0.45, 0.42, 0.38).darkened(_rng.randf_range(0, 0.4))
		if sorteio < 0.3:
			cor = Color(0.58, 0.3, 0.2).darkened(_rng.randf_range(0, 0.35))  # tijolo
		elif sorteio < 0.45:
			cor = Color(0.6, 0.36, 0.24).darkened(_rng.randf_range(0, 0.3))  # telha
		var rot := Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 180), _rng.randf_range(-9, 9))
		_peca_lote("EntulhoLote", pos, tamanho, rot, cor)
		_colisao_caixa("Entulho", pos, tamanho, rot)


func _casa_vizinha(x: float, cor: Color, destruida: float) -> void:
	# Casa sergipana do kit (frente R): fachada/varanda ou platibanda/
	# grade/portao/telha ceramica fundidos em 5 draws, estilo e cor de
	# detalhe variando por casa. Era antes: reta e vidro aceso; depois:
	# leve inclinacao, vidro escuro, fuligem/rachadura do modelo.
	var estilos: Dictionary = {
		-34.5: ["platibanda", Color(0.2, 0.42, 0.4), "64"],
		-20.0: ["grade", Color(0.42, 0.26, 0.34), "96"],
		-10.5: ["varanda", Color(0.16, 0.38, 0.34), "142"],
		10.5: ["platibanda", Color(0.5, 0.3, 0.18), "158"],
		23.0: ["varanda", Color(0.55, 0.36, 0.2), "231"],
		50.5: ["varanda", Color(0.24, 0.36, 0.52), "310"],
	}
	var cfg: Array = estilos.get(x, ["varanda", cor.darkened(0.3), ""])
	var modelo: Dictionary = C.modelo_casa_sergipana({
		"cor": cor,
		"cor_detalhe": cfg[1],
		"estilo": cfg[0],
		"destruida": destruida,
		"semente": int(absf(x) * 37.0) + 11,
		"numero": cfg[2],
		# vizinha leste: muro continuo (a porta-ponte encosta nela)
		"portao": x != 10.5,
		"portao_aberto_depois": x in [-20.0, -10.5, 23.0],
	})
	var casa := modelo["raiz"] as Node3D
	casa.position = Vector3(x, 0, -11)
	add_child(casa)
	_casas_era.append({"no": casa, "pos_antes": Vector3(x, 0, -11),
		"rot_antes": Vector3.ZERO,
		"pos_depois": Vector3(x, -destruida * 0.1, -11),
		"rot_depois": Vector3(destruida * 0.8, 0, destruida * 1.7)})
	var vidro := modelo["vidro"] as MeshInstance3D
	if vidro != null:
		_janelas_era.append({"no": vidro,
			"mat_antes": C.material(Color(1.0, 0.8, 0.5), 0.4, 0.0, 0.9),
			"mat_depois": vidro.material_override})
	if destruida > 0.5:
		_entulho(Vector3(x, 0, -6.2), 10, 2.6)


func _casas_vizinhas() -> void:
	_casa_vizinha(-10.5, Color(0.55, 0.65, 0.6), 0.35)
	_casa_vizinha(10.5, Color(0.68, 0.55, 0.42), 0.75)  # porta solta encostada aqui
	_casa_vizinha(-20.0, Color(0.62, 0.5, 0.55), 0.9)
	# Lado norte da rua: fachadas/lojas fechadas e prédio baixo.
	var fachadas_norte: Array = [C.Malha.new(), C.Malha.new()]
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
		# Fachada sergipana do predio baixo: platibanda com pingadeira,
		# faixa, marquise sobre a loja, grade nas janelas do terreo,
		# splits e condutor — tudo fundido na malha unica do norte.
		var cor_predio: Color = Color(0.52, 0.48, 0.44)
		fachadas_norte[0 if i < 3 else 1].caixa(Vector3(x, alt + 0.32, 15.05), Vector3(9.5, 0.64, 0.22),
			cor_predio.darkened(0.08))
		fachadas_norte[0 if i < 3 else 1].caixa(Vector3(x, alt + 0.68, 15.02), Vector3(9.7, 0.09, 0.36),
			cor_predio.darkened(0.3))
		fachadas_norte[0 if i < 3 else 1].caixa(Vector3(x, 3.25, 14.96), Vector3(9.5, 0.24, 0.12),
			cor_predio.darkened(0.22))
		fachadas_norte[0 if i < 3 else 1].caixa(Vector3(x, 0.26, 14.98), Vector3(9.5, 0.52, 0.1),
			Color(0.34, 0.37, 0.4))
		fachadas_norte[0 if i < 3 else 1].caixa(Vector3(x, 2.98, 14.55), Vector3(8.6, 0.1, 0.95),
			Color(0.46, 0.42, 0.38), Basis(Vector3.RIGHT, 0.1))
		for j2: int in 4:
			var jx2: float = x - 3.3 + float(j2) * 2.2
			fachadas_norte[0 if i < 3 else 1].caixa(Vector3(jx2, 1.75, 14.96), Vector3(1.34, 1.44, 0.08),
				Color(0.86, 0.84, 0.78))
			for barra_n: int in 4:
				fachadas_norte[0 if i < 3 else 1].viga(
					Vector3(jx2 - 0.45 + float(barra_n) * 0.3, 1.12, 14.88),
					Vector3(jx2 - 0.45 + float(barra_n) * 0.3, 2.38, 14.88),
					0.015, Color(0.16, 0.17, 0.19), 4)
		for ac_n: int in 2:
			var acx: float = x - 2.4 + float(ac_n) * 4.8
			fachadas_norte[0 if i < 3 else 1].caixa(Vector3(acx, alt - 1.1, 14.78),
				Vector3(0.82, 0.56, 0.34), Color(0.8, 0.81, 0.8))
			fachadas_norte[0 if i < 3 else 1].viga(Vector3(acx + 0.44, alt - 1.2, 14.9),
				Vector3(acx + 0.44, 0.4, 14.92), 0.026, Color(0.72, 0.71, 0.68), 5)
		fachadas_norte[0 if i < 3 else 1].viga(Vector3(x - 4.6, alt - 0.1, 14.92),
			Vector3(x + 4.6, alt - 0.1, 14.92), 0.06, Color(0.55, 0.56, 0.57), 6)
		fachadas_norte[0 if i < 3 else 1].viga(Vector3(x + 4.55, alt - 0.1, 14.92),
			Vector3(x + 4.55, 0.15, 14.95), 0.042, Color(0.5, 0.51, 0.52), 6)
	for zona_fn: int in 2:
		var fachada_norte_mi: MeshInstance3D = fachadas_norte[zona_fn].fechar(
			"FachadaNorte", C.material_vertice("generico", 0.9))
		fachada_norte_mi.set_meta("otim_isento", true)
		fachada_norte_mi.visibility_range_end = 105.0
		fachada_norte_mi.visibility_range_end_margin = 8.0
		add_child(fachada_norte_mi)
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
	# Modelo detalhado do construtor (perfil, vidro, rodas com calota);
	# colisao em caixa fiel ao volume.
	var carro: Node3D = C.modelo_carro(cor, queimado, 0.7 if queimado else 0.35,
		_rng.randi_range(1, 99999), true)
	carro.position = pos
	carro.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(carro)
	if queimado:
		_entulho(pos + Vector3(0, 0, 1.6), 5, 1.6)


func _arvore_caida(pos: Vector3, rot_y: float) -> void:
	# Arvore morta do kit tombada (tronco + galhos recursivos), era depois.
	var modelo: Dictionary = C.modelo_arvore("morta",
		_rng.randi_range(1, 99999), false, 1.0)
	var arvore := modelo["raiz"] as Node3D
	arvore.position = pos + Vector3(0, 0.3, 0)
	arvore.rotation_degrees = Vector3(0, rot_y, 83.0)
	_depois(arvore)
	add_child(arvore)
	for no_arv: Node in arvore.find_children("*", "MeshInstance3D", true, false):
		(no_arv as MeshInstance3D).set_meta("otim_isento", true)
		(no_arv as MeshInstance3D).visibility_range_end = 85.0
		(no_arv as MeshInstance3D).visibility_range_end_margin = 8.0
	_colisao_caixa("TroncoCaido", pos + Vector3(0, 0.35, 0),
		Vector3(5.4, 0.7, 0.8), Vector3(0, -rot_y, 0))
	_entulho(pos + Vector3(0, 0, 0.8), 5, 1.4)


func _arvore_em_pe(pos: Vector3, viva: bool) -> void:
	_arvore_modelo("copa" if viva else "morta", pos, viva, 1.0)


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
	# Fundo molhado (AguaVala por cima): passo/pouso aqui é água.
	var fundo_vala: Node3D = C.caixa(self, "FundoVala", Vector3(14, -1.85, 6), Vector3(2.4, 0.3, 9.6), Color(0.22, 0.19, 0.16))
	fundo_vala.set_meta("superficie", "agua")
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


## Colisão em caixa sob um pai de era (a de _colisao_caixa nasce na
## raiz do mundo e não desligaria na era antes).
func _colisao_em(pai: Node, nome: String, pos: Vector3,
		tamanho: Vector3, rot_graus: Vector3 = Vector3.ZERO) -> void:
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
	pai.add_child(corpo)


func _ponto_local(centro: Vector3, base: Basis, p: Vector3) -> Vector3:
	return centro + base * p


## Gôndola de mercado desenhada numa Malha só (Frente BD): antes era
## um bloco sólido de 1,9x1,6x0,5. Estrutura de verdade — laterais,
## painel central, 4 prateleiras dos dois lados, testeira — e
## produtos SEM marca (caixa/lata/garrafa com faixa de rótulo lisa).
## `depois`: fileiras com buracos, peças tombadas e poeira no tint;
## `antes`: fileiras cheias e alinhadas. Topo a 1,60m (o loot de
## sobrevivência apoia a 1,62m). Colisão é caixa fiel separada.
func _gondola_na_malha(malha: C.Malha, centro: Vector3, rot_y: float,
		depois: bool, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	var poeira: float = 0.72 if depois else 1.0
	var cor_estrutura := Color(0.62, 0.64, 0.66) * poeira
	var cor_painel := Color(0.5, 0.52, 0.55) * poeira
	var cores_produto: Array[Color] = [
		Color(0.78, 0.55, 0.25), Color(0.5, 0.65, 0.4),
		Color(0.72, 0.36, 0.3), Color(0.4, 0.55, 0.75),
		Color(0.85, 0.78, 0.6), Color(0.6, 0.42, 0.62)]
	# Laterais, painel central, base e testeira.
	for lado: float in [-1.0, 1.0]:
		malha.caixa(_ponto_local(centro, base, Vector3(lado * 0.92, 0.8, 0)),
			Vector3(0.06, 1.6, 0.5), cor_estrutura, base)
	malha.caixa(_ponto_local(centro, base, Vector3(0, 0.86, 0)), Vector3(1.8, 1.44, 0.05),
		cor_painel, base)
	malha.caixa(_ponto_local(centro, base, Vector3(0, 0.07, 0)), Vector3(1.9, 0.14, 0.52),
		cor_estrutura.darkened(0.15), base)
	malha.caixa(_ponto_local(centro, base, Vector3(0, 1.585, 0)), Vector3(1.9, 0.05, 0.52),
		cor_estrutura, base)
	# Prateleiras + produtos dos dois lados.
	for nivel: int in 4:
		var y_prat: float = 0.16 + float(nivel) * 0.38
		for lado_z: float in [-1.0, 1.0]:
			malha.caixa(_ponto_local(centro, base, Vector3(0, y_prat, lado_z * 0.14)),
				Vector3(1.8, 0.035, 0.26), cor_estrutura, base)
			malha.caixa(_ponto_local(centro, base, Vector3(0, y_prat + 0.035, lado_z * 0.265)),
				Vector3(1.8, 0.05, 0.02), cor_painel, base)
			var x: float = -0.8
			while x < 0.78:
				var largura: float = rng.randf_range(0.13, 0.22)
				var cor: Color = cores_produto[rng.randi() % cores_produto.size()] * poeira
				var falta: bool = depois and rng.randf() < 0.42
				if not falta:
					var altura: float = rng.randf_range(0.2, 0.3)
					var pos_p := Vector3(x + largura * 0.5,
						y_prat + 0.02 + altura * 0.5, lado_z * 0.15)
					var tipo: int = rng.randi() % 3
					if tipo == 0:
						malha.caixa(_ponto_local(centro, base, pos_p),
							Vector3(largura, altura, 0.16), cor, base)
						malha.caixa(_ponto_local(centro, base, pos_p + Vector3(0, altura * 0.12,
							lado_z * 0.085)), Vector3(largura * 0.92,
							altura * 0.34, 0.012),
							Color(0.92, 0.9, 0.84) * poeira, base)
					elif tipo == 1:
						malha.cilindro(_ponto_local(centro, base, pos_p), largura * 0.36,
							largura * 0.36, altura, cor, 10, base)
						malha.cilindro(_ponto_local(centro, base, pos_p), largura * 0.375,
							largura * 0.375, altura * 0.4,
							Color(0.92, 0.9, 0.84) * poeira, 10, base)
					else:
						malha.cilindro(_ponto_local(centro, base, pos_p - Vector3(0, altura * 0.12, 0)),
							largura * 0.34, largura * 0.4, altura * 0.76, cor, 10, base)
						malha.cilindro(_ponto_local(centro, base, pos_p + Vector3(0, altura * 0.4, 0)),
							0.022, 0.03, altura * 0.24, cor.darkened(0.25), 8, base)
				x += largura + rng.randf_range(0.015, 0.05)
	# Depois: uma caixa tombada no topo e poeira acumulada nas bordas.
	if depois:
		malha.caixa(_ponto_local(centro, base, Vector3(-0.55, 1.68, 0.05)),
			Vector3(0.34, 0.16, 0.24), Color(0.55, 0.46, 0.34),
			base * Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.18))


## Carrinho de mercado aramado numa Malha (cesto trapezoidal de
## barras, alça, chassi e rodinhas). `tombo_z` deita o conjunto.
func _carrinho_na_malha(malha: C.Malha, centro: Vector3, rot_y: float,
		tombo_z: float, poeira: float) -> void:
	var base := Basis(Vector3.UP, deg_to_rad(rot_y)) \
		* Basis(Vector3.BACK, deg_to_rad(tombo_z))
	var cor := Color(0.62, 0.64, 0.67) * poeira
	var p := func(v: Vector3) -> Vector3:
		return centro + base * v
	# Cesto: fundo menor que a boca, barras verticais e aros.
	for nivel: int in 3:
		var t: float = float(nivel) / 2.0
		var y: float = 0.08 + t * 0.42
		var hx: float = lerpf(0.34, 0.46, t)
		var hz: float = lerpf(0.2, 0.29, t)
		for lado: float in [-1.0, 1.0]:
			malha.viga(p.call(Vector3(-hx, y, lado * hz)),
				p.call(Vector3(hx, y, lado * hz)), 0.012, cor, 5)
			malha.viga(p.call(Vector3(lado * hx, y, -hz)),
				p.call(Vector3(lado * hx, y, hz)), 0.012, cor, 5)
	for i: int in 7:
		var x: float = -0.42 + float(i) * 0.14
		for lado: float in [-1.0, 1.0]:
			malha.viga(p.call(Vector3(x * 0.78, 0.08, lado * 0.2)),
				p.call(Vector3(x, 0.5, lado * 0.29)), 0.009, cor, 5)
	for i: int in 5:
		var z: float = -0.24 + float(i) * 0.12
		for lado: float in [-1.0, 1.0]:
			malha.viga(p.call(Vector3(lado * 0.34, 0.08, z * 0.82)),
				p.call(Vector3(lado * 0.46, 0.5, z)), 0.009, cor, 5)
	# Alça, chassi e rodinhas.
	malha.viga(p.call(Vector3(-0.52, 0.56, -0.24)),
		p.call(Vector3(-0.52, 0.56, 0.24)), 0.02, Color(0.62, 0.2, 0.16) * poeira, 7)
	for lado: float in [-1.0, 1.0]:
		malha.viga(p.call(Vector3(-0.46, 0.5, lado * 0.24)),
			p.call(Vector3(-0.52, 0.56, lado * 0.24)), 0.012, cor, 5)
		malha.viga(p.call(Vector3(-0.3, 0.04, lado * 0.2)),
			p.call(Vector3(0.34, 0.04, lado * 0.2)), 0.014, cor, 5)
		for x_roda: float in [-0.28, 0.32]:
			malha.cilindro(p.call(Vector3(x_roda, -0.03, lado * 0.2)),
				0.055, 0.055, 0.035, Color(0.14, 0.14, 0.15) * poeira, 10,
				base * Basis(Vector3.RIGHT, PI * 0.5))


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
	C.placa(self, String(C.NOMES["mercado"]), Vector3(39, 4.15, -5.72), 0.0, 150, Color(1.0, 0.85, 0.3), Color(0.62, 0.14, 0.12))
	# Vitrines quebradas e porta de enrolar meio aberta/torta.
	for lado: float in [-1.0, 1.0]:
		C.caixa(self, "Vitrine", Vector3(39.0 + lado * 3.55, 1.5, -5.78), Vector3(2.4, 2.6, 0.06), Color(0.32, 0.42, 0.48, 0.24), false, Vector3.ZERO, 0.15, 0.3, 0.0, 0.0, "vidro")
	# Porta de enrolar CC0 meio descida e torta (Frente BV, no
	# lugar da caixa procedural): lâminas de verdade escaladas pro
	# vão de 4,2m, borda inferior a ~2,0m — passa por baixo em pé.
	# Nome em NOMES_DESTRUICAO: some no antes (lá ela está enrolada
	# aberta, em _mercado_antes). Colisão em unidade do modelo.
	C.modelo_cc0(self, "porta_enrolar", "PortaEnrolar",
		Vector3(39, 2.02, -6.02), Vector3(0, 0, 2.0),
		Vector3(3.9, 0.68, 1.0),
		{"cor": Color(0.72, 0.7, 0.67), "lod": 85.0,
		"colisao": Vector3(1.08, 2.4, 0.2),
		"fallback_tam": Vector3(1.08, 2.4, 0.3),
		"fallback_cor": Color(0.55, 0.57, 0.6)})
	# Interior explorável: piso nas duas eras; o resto é só-depois
	# (Frente BD: gôndolas/balcão/freezer tombados NÃO tinham tag de
	# era e apareciam dentro do mercado funcionando do prólogo).
	C.caixa(self, "PisoMercado", Vector3(39, 0.04, -11), Vector3(9.4, 0.09, 9.6), Color(0.58, 0.57, 0.54), true, Vector3.ZERO, 0.5, 0.0, 0.0, 0.0, "ceramica")
	var interior_depois := Node3D.new()
	interior_depois.name = "MercadoDepoisInterior"
	add_child(interior_depois)
	_depois(interior_depois)
	# Tudo que é detalhe funde numa Malha só (1 draw): gôndolas com
	# produtos, balcão, registradora, freezer, produtos caídos,
	# cacos e poeira. Colisão fiel em caixas separadas, sem mesh.
	var malha_mercado := C.Malha.new()
	var giros_gondola: Array[float] = [-7.0, 3.0, 9.0]
	for i: int in 3:
		var centro_g := Vector3(36.6 + float(i) * 2.4, 0.02, -10.5)
		_gondola_na_malha(malha_mercado, centro_g, giros_gondola[i], true, 7100 + i)
		_colisao_em(interior_depois, "Prateleira",
			centro_g + Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 0.52),
			Vector3(0, giros_gondola[i], 0))
	# Balcão (tampo a 1,10m: a pistola do gameplay apoia a 1,16m em
	# 36,6/-7,5, trecho central do tampo livre de propósito).
	var base_balcao := Basis(Vector3.UP, deg_to_rad(4.0))
	var centro_balcao := Vector3(36.2, 0, -7.6)
	var cor_balcao := Color(0.58, 0.6, 0.62)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(0, 0.52, 0)),
		Vector3(2.6, 1.04, 0.8), cor_balcao, base_balcao)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(0, 1.07, 0)),
		Vector3(2.72, 0.06, 0.9), Color(0.42, 0.4, 0.38), base_balcao)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(0, 0.1, 0.41)),
		Vector3(2.6, 0.2, 0.03), cor_balcao.darkened(0.25), base_balcao)
	# Vitrine frontal: moldura + prateleira interna com potes.
	for lado_v: float in [-1.0, 1.0]:
		malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao,
			Vector3(lado_v * 0.85, 0.62, 0.415)), Vector3(0.05, 0.62, 0.03),
			Color(0.35, 0.36, 0.38), base_balcao)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(0, 0.93, 0.415)),
		Vector3(1.75, 0.05, 0.03), Color(0.35, 0.36, 0.38), base_balcao)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(0, 0.55, 0.3)),
		Vector3(1.7, 0.03, 0.22), cor_balcao.darkened(0.1), base_balcao)
	for i: int in 4:
		malha_mercado.cilindro(_ponto_local(centro_balcao, base_balcao,
			Vector3(-0.6 + float(i) * 0.4, 0.66, 0.3)), 0.07, 0.07, 0.18,
			[Color(0.72, 0.45, 0.3), Color(0.5, 0.62, 0.42),
			Color(0.75, 0.65, 0.4), Color(0.55, 0.4, 0.55)][i] * 0.75, 10, base_balcao)
	# Gaveta do caixa aberta e vazia (saqueado), ponta leste do balcão.
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(1.02, 0.86, 0.52)),
		Vector3(0.5, 0.05, 0.42), Color(0.3, 0.3, 0.32), base_balcao)
	malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao, Vector3(1.02, 0.92, 0.72)),
		Vector3(0.5, 0.16, 0.03), Color(0.34, 0.34, 0.36), base_balcao)
	for lado_g: float in [-1.0, 1.0]:
		malha_mercado.caixa(_ponto_local(centro_balcao, base_balcao,
			Vector3(1.02 + lado_g * 0.24, 0.92, 0.52)), Vector3(0.03, 0.16, 0.42),
			Color(0.34, 0.34, 0.36), base_balcao)
	_colisao_em(interior_depois, "BalcaoMercado",
		centro_balcao + Vector3(0, 0.55, 0), Vector3(2.65, 1.1, 0.85),
		Vector3(0, 4, 0))
	# Registradora tombada: corpo, display, teclas e gaveta entreaberta.
	var base_reg := Basis(Vector3.UP, deg_to_rad(18.0)) * Basis(Vector3.BACK, deg_to_rad(6.0))
	var centro_reg := Vector3(35.7, 1.1, -7.6)
	malha_mercado.caixa(_ponto_local(centro_reg, base_reg, Vector3(0, 0.14, 0)),
		Vector3(0.45, 0.28, 0.4), Color(0.2, 0.2, 0.22), base_reg)
	malha_mercado.caixa(_ponto_local(centro_reg, base_reg, Vector3(0, 0.34, -0.1)),
		Vector3(0.34, 0.16, 0.05), Color(0.16, 0.2, 0.18), base_reg)
	for linha: int in 3:
		for tecla: int in 5:
			malha_mercado.caixa(_ponto_local(centro_reg, base_reg,
				Vector3(-0.14 + float(tecla) * 0.07, 0.29 - float(linha) * 0.035,
				0.08 + float(linha) * 0.055)), Vector3(0.05, 0.02, 0.04),
				Color(0.55, 0.55, 0.52), base_reg)
	malha_mercado.caixa(_ponto_local(centro_reg, base_reg, Vector3(0, 0.05, 0.3)),
		Vector3(0.4, 0.09, 0.24), Color(0.26, 0.26, 0.28), base_reg)
	# Freezer horizontal tombado: corpo, tampa de vidro aberta,
	# interior escuro com gelo e poça (kit incompleto apoia no topo
	# fechado a 0,92m — a tampa aberta fica na metade norte).
	var base_freezer := Basis(Vector3.UP, deg_to_rad(-14.0))
	var centro_freezer := Vector3(42.3, 0, -9.2)
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(0, 0.44, 0)),
		Vector3(1.9, 0.88, 0.9), Color(0.72, 0.74, 0.74), base_freezer)
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(0, 0.89, 0.22)),
		Vector3(1.78, 0.04, 0.42), Color(0.78, 0.8, 0.8), base_freezer)
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(0, 0.87, -0.22)),
		Vector3(1.7, 0.05, 0.4), Color(0.3, 0.36, 0.38), base_freezer)
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(-0.4, 0.92, -0.22)),
		Vector3(0.7, 0.06, 0.3), Color(0.82, 0.88, 0.9), base_freezer)
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(0, 1.12, -0.52)),
		Vector3(1.78, 0.04, 0.44), Color(0.55, 0.62, 0.66),
		base_freezer * Basis(Vector3.RIGHT, deg_to_rad(-52.0)))
	malha_mercado.caixa(_ponto_local(centro_freezer, base_freezer, Vector3(0, 0.18, 0.46)),
		Vector3(1.7, 0.22, 0.03), Color(0.4, 0.42, 0.44), base_freezer)
	_colisao_em(interior_depois, "FreezerTombado",
		centro_freezer + Vector3(0, 0.45, 0), Vector3(1.9, 0.9, 0.92),
		Vector3(0, -14, 0))
	# Produtos caídos (caixa/lata/garrafa sem marca, sem colisão:
	# pisa por cima, nunca trava a rota), cacos da vitrine e poeira.
	var rng_mercado := RandomNumberGenerator.new()
	rng_mercado.seed = 7201
	for i: int in 14:
		var pos_prod := Vector3(36.9 + float(i % 5) * 0.95 + rng_mercado.randf_range(-0.2, 0.2),
			0.14, -8.75 - float(i / 5) * 1.15 + rng_mercado.randf_range(-0.25, 0.25))
		var cor_prod: Color = [Color(0.75, 0.55, 0.25), Color(0.5, 0.65, 0.4),
			Color(0.7, 0.35, 0.3), Color(0.4, 0.55, 0.75)][i % 4] * 0.8
		var giro_prod := Basis(Vector3.UP, rng_mercado.randf() * TAU)
		if i % 3 == 0:
			malha_mercado.cilindro(pos_prod, 0.055, 0.055, 0.24, cor_prod, 10,
				giro_prod * Basis(Vector3.BACK, PI * 0.5))
		elif i % 3 == 1:
			malha_mercado.caixa(pos_prod, Vector3(0.3, 0.2, 0.22), cor_prod,
				giro_prod * Basis(Vector3.RIGHT, rng_mercado.randf_range(-0.3, 0.3)))
			malha_mercado.caixa(pos_prod + Vector3(0, 0.105, 0),
				Vector3(0.26, 0.015, 0.18), Color(0.88, 0.86, 0.8), giro_prod)
		else:
			malha_mercado.cilindro(pos_prod + Vector3(0, 0.02, 0), 0.04, 0.055,
				0.3, cor_prod, 10, giro_prod * Basis(Vector3.BACK, PI * 0.5))
	for i: int in 10:
		malha_mercado.caixa(Vector3(37.2 + rng_mercado.randf() * 3.6, 0.1,
			-6.6 - rng_mercado.randf() * 1.1), Vector3(0.2, 0.015, 0.14),
			Color(0.55, 0.65, 0.7), Basis(Vector3.UP, rng_mercado.randf() * TAU))
	for pos_poeira: Vector3 in [Vector3(36.4, 0.095, -9.4), Vector3(39.2, 0.095, -12.6),
			Vector3(42.0, 0.095, -11.2), Vector3(38.2, 0.095, -14.6)]:
		malha_mercado.cilindro(pos_poeira, 0.85, 1.05, 0.025,
			Color(0.52, 0.48, 0.42), 14)
	# Caixa de papelão amassada e saco rasgado num canto (fora da rota).
	malha_mercado.caixa(Vector3(34.9, 0.24, -13.9), Vector3(0.72, 0.46, 0.58),
		Color(0.58, 0.47, 0.33), Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.1))
	malha_mercado.caixa(Vector3(34.82, 0.5, -13.85), Vector3(0.6, 0.03, 0.44),
		Color(0.64, 0.52, 0.37), Basis(Vector3.UP, 0.15) * Basis(Vector3.RIGHT, -0.5))
	malha_mercado.cilindro(Vector3(43.1, 0.16, -13.6), 0.22, 0.34, 0.3,
		Color(0.8, 0.76, 0.66), 12)
	malha_mercado.cilindro(Vector3(42.75, 0.1, -13.35), 0.3, 0.42, 0.06,
		Color(0.9, 0.88, 0.8), 12)
	var mercado_mi: MeshInstance3D = malha_mercado.fechar("InteriorMercadoDepois",
		C.material_vertice("generico", 0.72, 0.12))
	mercado_mi.set_meta("otim_isento", true)
	mercado_mi.visibility_range_end = 40.0  # Frente BW: interior atras de parede
	mercado_mi.visibility_range_end_margin = 5.0
	interior_depois.add_child(mercado_mi)
	# Vidro da vitrine do balcão (transparente: draw próprio).
	C.caixa(interior_depois, "VitrineBalcao",
		_ponto_local(centro_balcao, base_balcao, Vector3(0, 0.62, 0.42)),
		Vector3(1.7, 0.6, 0.02), Color(0.5, 0.62, 0.68, 0.28), false,
		Vector3(0, 4, 0), 0.15, 0.3, 0.0, 0.0, "vidro")
	_luz_omni(Vector3(39, 3.6, -10.5), Color(0.9, 0.92, 0.95), 0.7, 11.0)
	# Carrinhos de mercado tombados na calçada: cesto aramado de
	# verdade (antes: caixa lisa), 1 draw pros dois, colisão fiel.
	var malha_carrinhos := C.Malha.new()
	for i: int in 2:
		var cx: float = 36.8 + float(i) * 4.4
		var giro_carrinho: float = [24.0, 158.0][i]
		_carrinho_na_malha(malha_carrinhos, Vector3(cx, 0.34, -3.6),
			giro_carrinho, 78.0, 0.72)
		_colisao_em(interior_depois, "Carrinho", Vector3(cx, 0.36, -3.6),
			Vector3(0.95, 0.7, 0.62), Vector3(0, giro_carrinho, 0))
	var carrinhos_mi: MeshInstance3D = malha_carrinhos.fechar("CarrinhosTombados",
		C.material_vertice("metal_ferrugem", 0.5, 0.55))
	carrinhos_mi.set_meta("otim_isento", true)
	carrinhos_mi.visibility_range_end = 40.0  # Frente BW
	carrinhos_mi.visibility_range_end_margin = 5.0
	interior_depois.add_child(carrinhos_mi)


func _placas_e_postes() -> void:
	# Placas das avenidas reais da Farolândia + postes tortos com fios caídos.
	C.cilindro(self, "PostePlaca", Vector3(-5.6, 1.5, 1.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, String(C.NOMES["avenida_principal"]), Vector3(-5.6, 2.85, 1.6), 0.0, 72)
	C.cilindro(self, "PostePlaca2", Vector3(54.2, 1.5, 10.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 6), 8, 0.5)
	C.placa(self, String(C.NOMES["avenida_leste"]), Vector3(54.2, 2.8, 10.6), 180.0, 80)
	C.cilindro(self, "PostePlaca3", Vector3(-22.2, 1.5, 1.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, String(C.NOMES["canal_3"]), Vector3(-22.2, 2.85, 1.6), 0.0, 64)
	C.cilindro(self, "PostePlaca4", Vector3(31.5, 1.5, -18.2), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, -5), 8, 0.5)
	C.placa(self, String(C.NOMES["canal_5"]), Vector3(31.5, 2.8, -18.2), 180.0, 52)
	C.cilindro(self, "PostePlaca5", Vector3(4.0, 1.5, 20.6), 0.05, 0.05, 3.0, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, String(C.NOMES["canal_4"]), Vector3(4.0, 2.8, 20.6), 180.0, 56)
	# Postes/luminarias sao do kit fundido em _avenida_detalhes; aqui
	# so a luz quente de verdade na noite do prologo (poca na rua pros
	# vizinhos/cachorro lerem, so era antes).
	for px: float in [-12.0, 2.0, 26.0, 38.0]:
		_luz_omni(Vector3(px, 6.7, 9.3), Color(1.0, 0.86, 0.64),
			0.6, 11.0, 1.25, 1)


# ================================================================ AVENIDA
## Avenida larga sergipana: ciclovia vermelha PBR, postes de concreto
## do kit (fundidos), fiacao completa em catenaria — 3 fases + neutro
## nas cruzetas, cabo telefonico mais baixo, ramais aereos pras casas/
## lojas — e um fio caido na era depois. Fotos do usuario.
func _catenaria(malha: C.Malha, a: Vector3, b: Vector3, queda: float,
		cor: Color, raio: float = 0.022, segmentos: int = 10) -> void:
	var anterior := Vector3.ZERO
	for seg: int in segmentos + 1:
		var t: float = float(seg) / float(segmentos)
		var p: Vector3 = a.lerp(b, t) + Vector3(0, -sin(t * PI) * queda, 0)
		if seg > 0:
			malha.viga(anterior, p, raio, cor, 4)
		anterior = p


func _avenida_detalhes() -> void:
	# Ciclovia vermelha PBR (material proprio) nas duas avenidas +
	# tracejado branco gasto.
	var ciclovia := C.Malha.new()
	ciclovia.caixa(Vector3(14, 0.045, 9.55), Vector3(104, 0.05, 1.15),
		Color(1.0, 0.98, 0.96))
	ciclovia.caixa(Vector3(63.1, 0.045, 2), Vector3(1.15, 0.05, 52),
		Color(1.0, 0.98, 0.96))
	var ciclovia_mi: MeshInstance3D = ciclovia.fechar("CicloviaAvenida",
		C.material_vertice("ciclovia", 0.9), false)
	ciclovia_mi.set_meta("otim_isento", true)
	ciclovia_mi.visibility_range_end = 110.0
	ciclovia_mi.visibility_range_end_margin = 8.0
	add_child(ciclovia_mi)
	var tracejado := C.Malha.new()
	for i: int in 24:
		tracejado.caixa(Vector3(-34.0 + float(i) * 4.2, 0.085, 9.55),
			Vector3(1.6, 0.02, 0.15), Color(0.92, 0.9, 0.84))
	for i: int in 12:
		tracejado.caixa(Vector3(63.1, 0.085, -20.0 + float(i) * 4.2),
			Vector3(0.15, 0.02, 1.6), Color(0.92, 0.9, 0.84))
	# Simbolo de bicicleta pintado (simplificado: duas rodas + quadro)
	# a cada ~17m na ciclovia principal.
	for bx: float in [-18.0, 6.0, 30.0, 52.0]:
		for roda: float in [-0.32, 0.32]:
			tracejado.anel(Vector3(bx + roda, 0.088, 9.55), 0.13, 0.19,
				Color(0.92, 0.9, 0.84), 14, 0.0)
		tracejado.caixa(Vector3(bx, 0.088, 9.55), Vector3(0.55, 0.012, 0.07),
			Color(0.92, 0.9, 0.84), Basis(Vector3.UP, 0.5))
	var tracejado_mi: MeshInstance3D = tracejado.fechar("TracejadoCiclovia",
		C.material_vertice("faixa_pintura", 0.9), false)
	tracejado_mi.set_meta("otim_isento", true)
	tracejado_mi.visibility_range_end = 80.0
	tracejado_mi.visibility_range_end_margin = 8.0
	add_child(tracejado_mi)

	# Postes de concreto do kit fundidos por zona (oeste/leste/Murilo)
	# p/ o frustum cortar a metade fora de tela: 3 malhas por zona.
	var malhas_poste: Array = []
	var fiacoes: Array = []
	for zona_i: int in 3:
		malhas_poste.append({"concreto": C.Malha.new(),
			"detalhe": C.Malha.new(), "vidro": C.Malha.new()})
		fiacoes.append(C.Malha.new())
	var cor_fio := Color(0.07, 0.07, 0.08)
	var postes_x: Array = [-24.0, -12.0, 2.0, 14.0, 26.0, 38.0, 50.0]
	for px: float in postes_x:
		C.poste_na_malha(malhas_poste[0 if px < 14.0 else 1], Vector3(px, 0, 11.2), {
			"rot_y": 180.0, "semente": int(px * 13.0) + 40,
			"transformador": px in [-12.0, 26.0],
			"luminaria": px in [-12.0, 2.0, 14.0, 26.0, 38.0]})
		_colisao_caixa("Poste", Vector3(px, 3.4, 11.2),
			Vector3(0.36, 6.8, 0.36), Vector3.ZERO)
	# Fiacao da avenida principal: fases na cruzeta alta, neutro na
	# baixa, telefonico abaixo com flecha maior.
	for i: int in postes_x.size() - 1:
		var xa: float = postes_x[i]
		var xb: float = postes_x[i + 1]
		var fiacao: C.Malha = fiacoes[0 if xa < 14.0 else 1]
		for fio_x: float in [-0.82, 0.0, 0.82]:
			_catenaria(fiacao, Vector3(xa + fio_x, 7.27, 11.2),
				Vector3(xb + fio_x, 7.27, 11.2), 0.85, cor_fio)
		_catenaria(fiacao, Vector3(xa - 0.66, 6.37, 11.2),
			Vector3(xb - 0.66, 6.37, 11.2), 0.95, cor_fio, 0.018)
		_catenaria(fiacao, Vector3(xa, 5.55, 11.48),
			Vector3(xb, 5.55, 11.48), 1.25, Color(0.1, 0.1, 0.11), 0.03)
	# Ramais aereos: postes -> lojas do norte e casas do sul.
	for ramal: Array in [[-12.0, Vector3(-10.5, 3.5, -6.9)],
			[2.0, Vector3(3.4, 3.5, -6.9)],
			[24.0, Vector3(23.0, 3.5, -6.9)],
			[38.0, Vector3(39.0, 4.3, -5.9)],
			[-12.0, Vector3(-7.0, 4.4, 14.9)],
			[14.0, Vector3(15.0, 4.4, 14.9)],
			[38.0, Vector3(37.0, 4.4, 14.9)]]:
		_catenaria(fiacoes[0 if float(ramal[0]) < 14.0 else 1],
			Vector3(float(ramal[0]), 6.1, 11.2),
			ramal[1], 1.1, cor_fio, 0.018, 12)
	# Avenida do farol (Murilo): postes no canteiro oeste + fiacao.
	var postes_z: Array = [-16.0, -4.0, 8.0, 20.0]
	for pz: float in postes_z:
		C.poste_na_malha(malhas_poste[2], Vector3(54.6, 0, pz), {
			"rot_y": 90.0, "semente": int(pz * 17.0) + 90,
			"transformador": pz == 8.0, "luminaria": true})
		_colisao_caixa("Poste", Vector3(54.6, 3.4, pz),
			Vector3(0.36, 6.8, 0.36), Vector3.ZERO)
	for i: int in postes_z.size() - 1:
		var za: float = postes_z[i]
		var zb: float = postes_z[i + 1]
		for fio_z: float in [-0.82, 0.0, 0.82]:
			_catenaria(fiacoes[2], Vector3(54.6, 7.27, za + fio_z),
				Vector3(54.6, 7.27, zb + fio_z), 0.85, cor_fio)
		_catenaria(fiacoes[2], Vector3(54.88, 5.55, za),
			Vector3(54.88, 5.55, zb), 1.25, Color(0.1, 0.1, 0.11), 0.03)
	for zona_f: int in 3:
		var fiacao_mi: MeshInstance3D = fiacoes[zona_f].fechar("FiacaoAvenida",
			C.material_vertice("generico", 0.7), false)
		fiacao_mi.set_meta("otim_isento", true)
		fiacao_mi.visibility_range_end = 130.0
		fiacao_mi.visibility_range_end_margin = 10.0
		add_child(fiacao_mi)
	# Fio caido da era depois: fase despencando do poste x=14 ate o
	# asfalto + enrolado no chao (antes a fiacao esta inteira).
	var fio_caido := C.Malha.new()
	_catenaria(fio_caido, Vector3(14.82, 7.27, 11.2),
		Vector3(19.5, 0.06, 8.6), 1.6, cor_fio, 0.024, 14)
	for volta: int in 22:
		var t_v: float = float(volta) / 22.0
		var ang_v: float = t_v * TAU * 2.6
		var raio_v: float = lerpf(0.85, 0.25, t_v)
		var p_v := Vector3(19.5 + cos(ang_v) * raio_v, 0.05,
			8.6 + sin(ang_v) * raio_v * 0.7)
		var t_v2: float = float(volta + 1) / 22.0
		var ang_v2: float = t_v2 * TAU * 2.6
		var raio_v2: float = lerpf(0.85, 0.25, t_v2)
		fio_caido.viga(p_v, Vector3(19.5 + cos(ang_v2) * raio_v2, 0.05,
			8.6 + sin(ang_v2) * raio_v2 * 0.7), 0.024, cor_fio, 4)
	var fio_caido_mi: MeshInstance3D = fio_caido.fechar("FioCaido",
		C.material_vertice("generico", 0.7), false)
	fio_caido_mi.set_meta("otim_isento", true)
	fio_caido_mi.visibility_range_end = 70.0
	fio_caido_mi.visibility_range_end_margin = 8.0
	_depois(fio_caido_mi)
	add_child(fio_caido_mi)
	# Fecha as malhas dos postes (concreto/detalhe/vidro).
	var camadas_poste: Array = [
		["concreto", "PostesConcreto", C.material_vertice("concreto", 0.94)],
		["detalhe", "PostesDetalhe", C.material_vertice("generico", 0.7, 0.3)],
		["vidro", "PostesVidro", C.material_vertice("generico", 0.3, 0.2)],
	]
	for zona_p: int in 3:
		for camada_p: Array in camadas_poste:
			var mi_p: MeshInstance3D = (malhas_poste[zona_p][camada_p[0]] as C.Malha).fechar(
				String(camada_p[1]), camada_p[2], camada_p[0] == "concreto")
			mi_p.set_meta("otim_isento", true)
			mi_p.visibility_range_end = 125.0
			mi_p.visibility_range_end_margin = 10.0
			add_child(mi_p)

	# Balizadores flexiveis laranja da ciclovia (retos antes; alguns
	# tombados depois) + tachoes refletivos.
	var bal_antes := C.Malha.new()
	var bal_depois := C.Malha.new()
	var rng_bal := RandomNumberGenerator.new()
	rng_bal.seed = 5150
	for i: int in 13:
		var bx2: float = -22.0 + float(i) * 6.4
		if bx2 > 11.5 and bx2 < 16.5:
			continue
		for malha_bal: C.Malha in [bal_antes, bal_depois]:
			malha_bal.cilindro(Vector3(bx2, 0.05, 8.88), 0.09, 0.11, 0.1,
				Color(0.14, 0.14, 0.15), 9)
		var tombado: bool = rng_bal.randf() < 0.35
		bal_antes.viga(Vector3(bx2, 0.08, 8.88), Vector3(bx2, 0.82, 8.88),
			0.045, Color(0.85, 0.42, 0.12), 7)
		bal_antes.viga(Vector3(bx2, 0.6, 8.88), Vector3(bx2, 0.74, 8.88),
			0.05, Color(0.92, 0.9, 0.85), 7)
		if tombado:
			var ponta_t := Vector3(bx2 + rng_bal.randf_range(-0.5, 0.5), 0.1,
				8.88 + rng_bal.randf_range(-0.45, 0.45))
			bal_depois.viga(Vector3(bx2, 0.08, 8.88), ponta_t,
				0.045, Color(0.78, 0.38, 0.11), 7)
		else:
			bal_depois.viga(Vector3(bx2, 0.08, 8.88), Vector3(bx2, 0.82, 8.88),
				0.045, Color(0.82, 0.4, 0.12), 7)
			bal_depois.viga(Vector3(bx2, 0.6, 8.88), Vector3(bx2, 0.74, 8.88),
				0.05, Color(0.88, 0.86, 0.8), 7)
	var bal_antes_mi: MeshInstance3D = bal_antes.fechar("BalizadoresAntes",
		C.material_vertice("generico", 0.6), false)
	bal_antes_mi.set_meta("otim_isento", true)
	bal_antes_mi.visibility_range_end = 62.0
	bal_antes_mi.visibility_range_end_margin = 6.0
	_antes(bal_antes_mi)
	add_child(bal_antes_mi)
	var bal_depois_mi: MeshInstance3D = bal_depois.fechar("BalizadoresDepois",
		C.material_vertice("generico", 0.65), false)
	bal_depois_mi.set_meta("otim_isento", true)
	bal_depois_mi.visibility_range_end = 62.0
	bal_depois_mi.visibility_range_end_margin = 6.0
	_depois(bal_depois_mi)
	add_child(bal_depois_mi)
	var malha_tachao := BoxMesh.new()
	malha_tachao.size = Vector3(0.14, 0.05, 0.1)
	var tachoes: Array = []
	for i: int in 24:
		tachoes.append(Transform3D(Basis.IDENTITY,
			Vector3(-32.0 + float(i) * 4.2, 0.09, 8.98)))
	for i: int in 12:
		tachoes.append(Transform3D(Basis(Vector3.UP, PI * 0.5),
			Vector3(62.55, 0.09, -20.0 + float(i) * 4.2)))
	C.multimesh(self, "TachoesCiclovia", malha_tachao,
		Color(0.85, 0.68, 0.16), tachoes, 48.0, "")
	# Placas do cruzamento (nomes parametrizaveis em C.NOMES).
	C.placa(self, String(C.NOMES["avenida_principal"]),
		Vector3(54.2, 2.15, 10.6), 90.0, 64)
	C.placa(self, String(C.NOMES["farol"]) + " ->",
		Vector3(53.4, 2.5, 12.6), 180.0, 64,
		Color(0.95, 0.93, 0.85), Color(0.1, 0.3, 0.42))
	C.cilindro(self, "PostePlacaFarolDir", Vector3(53.4, 1.25, 12.6),
		0.05, 0.05, 2.5, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)


# ================================================================ ROTA CAP. 1
## Rota do Capitulo 1 (roteiro do usuario): placa do bairro -> avenida
## -> puzzles fisicos -> Canal 4 -> passagem estreita -> praca do
## Farol. Props construidos SEM quebrar a sequencia atual (o limite
## leste de carros empilhados continua fechando o trecho ate a
## integracao liberar): tudo fisico, passagens >= 1,2m, zero parede
## invisivel. O eixo sul (Canal 5 + cacamba) segue como rota opcional.
func _rota_capitulo1() -> void:
	# Cena 2: placa turistica caida do bairro (objetivo: chegar ao Farol).
	var placa_caida := Node3D.new()
	placa_caida.name = "PlacaBairroCaida"
	placa_caida.position = Vector3(8.6, 0.32, 0.9)
	placa_caida.rotation_degrees = Vector3(-72, 18, 4)
	add_child(placa_caida)
	C.caixa(placa_caida, "PainelPlaca", Vector3.ZERO, Vector3(2.6, 1.7, 0.09),
		Color(0.1, 0.3, 0.42), true, Vector3.ZERO, 0.6, 0.25)
	C.texto_3d(placa_caida, String(C.NOMES["bairro"]), Vector3(0, 0.42, 0.07),
		Vector3.ZERO, 120, 0.0035, Color(0.95, 0.93, 0.85), 55.0)
	C.texto_3d(placa_caida, "FAROL  ->", Vector3(0, -0.38, 0.07),
		Vector3.ZERO, 84, 0.003, Color(0.95, 0.8, 0.3), 55.0)
	C.cilindro(self, "PostePlacaQuebrado", Vector3(7.6, 0.55, 0.55),
		0.05, 0.06, 1.15, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 9), 8, 0.5)

	# Puzzle VIGA: viga de concreto atravessada na avenida do farol,
	# apoiada em entulho — passagem por baixo agachado: fundo a 1,275m
	# (centro 1,55 - meia altura 0,275; capsula agachada tem 1,22m).
	var viga := C.Malha.new()
	viga.caixa(Vector3(58.2, 1.55, 17.0), Vector3(7.6, 0.55, 0.6),
		Color(0.5, 0.48, 0.44), Basis(Vector3.UP, 0.1))
	for k: int in 7:
		viga.viga(Vector3(55.2 + float(k) * 1.0, 1.28, 17.0),
			Vector3(55.2 + float(k) * 1.0, 0.85, 17.0), 0.025,
			Color(0.45, 0.3, 0.2), 5)
	var viga_mi: MeshInstance3D = viga.fechar("VigaPuzzle",
		C.material_vertice("concreto", 0.95))
	viga_mi.set_meta("otim_isento", true)
	add_child(viga_mi)
	C.caixa(self, "ApoioVigaOeste", Vector3(54.9, 0.65, 17.0), Vector3(1.7, 1.3, 1.6),
		Color(0.46, 0.43, 0.39), true, Vector3(4, 12, -3), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "ApoioVigaLeste", Vector3(61.6, 0.8, 17.0), Vector3(1.9, 1.6, 1.7),
		Color(0.46, 0.43, 0.39), true, Vector3(-3, -9, 5), 0.95, 0.0, 0.0, 0.0, "concreto")
	var corpo_viga := StaticBody3D.new()
	corpo_viga.name = "ColisaoViga"
	var forma_viga := BoxShape3D.new()
	forma_viga.size = Vector3(7.6, 0.55, 0.6)
	var cs_viga := CollisionShape3D.new()
	cs_viga.shape = forma_viga
	cs_viga.position = Vector3(58.2, 1.55, 17.0)
	cs_viga.rotation_degrees = Vector3(0, -5.7, 0)
	corpo_viga.add_child(cs_viga)
	add_child(corpo_viga)

	# Puzzle CARRO: hatch atravessado bloqueando, janela aberta e tabua
	# sobre o capo como travessia (passagem lateral de 1,3m tambem).
	_carro(Vector3(59.6, 0, 20.8), 96.0, Color(0.55, 0.58, 0.6), false)
	C.caixa(self, "TabuaCapo", Vector3(58.2, 0.98, 20.8), Vector3(2.9, 0.07, 0.55),
		Color(0.5, 0.38, 0.25), true, Vector3(0, 4, -7), 0.9, 0.0, 0.0, 0.0, "madeira")
	_entulho(Vector3(62.6, 0, 20.8), 8, 1.3)

	# Puzzle CORDA: poste caido sobre o Canal 4 ao lado da ponte, com
	# corda de apoio e tabuas — travessia alternativa visivel.
	var corda := C.Malha.new()
	corda.viga(Vector3(56.4, 0.35, 23.6), Vector3(56.4, 0.35, 28.4), 0.14,
		Color(0.42, 0.4, 0.38), 9)
	for k: int in 8:
		var pz: float = 23.9 + float(k) * 0.62
		corda.caixa(Vector3(56.4, 0.52, pz), Vector3(0.85, 0.06, 0.5),
			Color(0.52, 0.4, 0.27), Basis(Vector3.UP, _rng.randf_range(-0.08, 0.08)))
	for lado_c: float in [-0.42, 0.42]:
		var anterior_c := Vector3.ZERO
		for seg: int in 9:
			var t: float = float(seg) / 8.0
			var p_c := Vector3(56.4 + lado_c, 1.35 - sin(t * PI) * 0.3,
				lerpf(23.6, 28.4, t))
			if seg > 0:
				corda.viga(anterior_c, p_c, 0.028, Color(0.55, 0.45, 0.3), 5)
			anterior_c = p_c
	for pz2: float in [23.6, 28.4]:
		corda.viga(Vector3(56.0, 0.0, pz2), Vector3(56.0, 1.35, pz2), 0.05,
			Color(0.4, 0.3, 0.2), 6)
		corda.viga(Vector3(56.8, 0.0, pz2), Vector3(56.8, 1.35, pz2), 0.05,
			Color(0.4, 0.3, 0.2), 6)
	var corda_mi: MeshInstance3D = corda.fechar("CordaCanal4",
		C.material_vertice("madeira", 0.92))
	corda_mi.set_meta("otim_isento", true)
	add_child(corda_mi)
	C.caixa(self, "TabuasCordaColisao", Vector3(56.4, 0.5, 26.0),
		Vector3(0.9, 0.12, 5.0), Color(0.5, 0.4, 0.28), true)

	# Ultimo obstaculo antes da praca: alambrado tombado + escombros.
	# A abertura fica ALINHADA a fenda do predio desabado (x~59, entre
	# as metades 55,6 e 62,4): antes ela era o segmento i==3 (x~61,2)
	# e desembocava na face sul do predio (z~29,27), enquanto o
	# segmento i==2 (x=59) selava a boca sul da fenda — puzzle
	# alambrado -> passagem estreita impossivel a pe (bug Frente X).
	# Agora i==2 e a abertura (vao ~57,9..60,1) e i==3 fecha a face
	# do predio: sem atalho novo, laterais seguem geometria real.
	for i: int in 5:
		if i == 2:
			continue  # abertura de passagem, alinhada a fenda (x=59)
		var ax: float = 54.6 + float(i) * 2.2
		C.caixa(self, "AlambradoRota", Vector3(ax, 0.95, 29.6),
			Vector3(2.15, 1.9, 0.05), Color(0.55, 0.58, 0.6, 0.4), true,
			Vector3(_rng.randf_range(-7, 7), 0, _rng.randf_range(-4, 4)), 0.4, 0.6)
		C.cilindro(self, "PosteAlambrado", Vector3(ax - 1.05, 0.95, 29.6),
			0.04, 0.04, 1.9, Color(0.45, 0.46, 0.48), true, Vector3.ZERO, 7, 0.5)
	_entulho(Vector3(56.5, 0, 30.6), 10, 1.8)
	_entulho(Vector3(62.5, 0, 30.4), 8, 1.5)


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
	# Leito sob a lâmina d'água: pisar no canal é passo de água.
	var leito_h: Node3D = C.caixa(self, nome + "Leito", Vector3(14, -2.15, zc), Vector3(108, 0.3, 4.4), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "pedra")
	leito_h.set_meta("superficie", "agua")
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
	var leito_v: Node3D = C.caixa(self, nome + "Leito", Vector3(xc, -2.15, -1), Vector3(4.4, 0.3, 78), Color(0.24, 0.22, 0.19), true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "pedra")
	leito_v.set_meta("superficie", "agua")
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
	# Predio desabado com PASSAGEM ESTREITA no meio (fenda fisica de
	# ~1,3m entre as duas metades — puzzle do Capitulo 1, sem parede
	# invisivel: da pra ver a praca do farol pela fresta). Giro Y das
	# metades e pequeno de proposito (1,5/-1,5): com 7/-6 a fenda era
	# cunha que fechava de 1,60m na boca sul pra 0,37m na saida norte
	# e a capsula do Marley (0,68m) nao atravessava a pe (medido AK).
	# O tombo visual segue nos giros X/Z. Vao medido (raio y=1,0):
	# 1,30m na boca sul (z=29,6) estreitando ate 1,07m (z=34,0).
	# Profundidade 4,8 e centro z=31,9 tambem sao de proposito: com
	# 6m/32,5 a face norte (z=35,5) + a perna sudoeste do farol
	# (x~59, z~35,6) selavam a saida pra praca (BFS de capsula AK);
	# agora sai desviando da perna visivel, como gente faria.
	C.caixa(self, "PredioDesabadoNorte", Vector3(55.5, 2.4, 31.9), Vector3(5.6, 4.8, 4.8), Color(0.44, 0.41, 0.38), true, Vector3(-5, 1.5, 4), 0.95, 0.0, 0.0, 0.0, "concreto")
	# Frente AR: metade leste estreitada (x59,7..62,5; antes ate
	# 65,3) — a caixa antiga cobria o centro da praca/farol (63,33),
	# o carro de cobertura e selava a faixa sul. A face oeste
	# (x=59,7) e o giro Y nao mudam: fenda da AK intacta. A massa
	# que saiu vira laje caida baixa a sudeste, fora do centro.
	C.caixa(self, "PredioDesabadoNorte", Vector3(61.1, 2.2, 31.9), Vector3(2.8, 4.4, 4.8), Color(0.42, 0.39, 0.36), true, Vector3(4, -1.5, -5), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "LajeCaidaPraca", Vector3(63.6, 0.55, 29.9), Vector3(1.8, 1.1, 1.7), Color(0.44, 0.41, 0.38), true, Vector3(7, -9, -6), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "LajePassagem", Vector3(59, 3.1, 31.9), Vector3(2.6, 0.35, 4.6), Color(0.47, 0.44, 0.4), true, Vector3(2, 3, -4), 0.95, 0.0, 0.0, 0.0, "concreto")
	# Entulho emoldurando a boca, nao dentro dela: pilha no eixo
	# (antes centro 59,29,6) punha peca de ate ~0,5m bem na entrada.
	_entulho(Vector3(56.6, 0, 29.8), 7, 1.4)
	_entulho(Vector3(61.4, 0, 29.8), 7, 1.4)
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
	_praca(Vector3(31.5, 0, -31.5), String(C.NOMES["praca_sul"]))
	# Praça do Triângulo (Augusto Franco), a oeste, vista do Canal 3.
	_praca(Vector3(-36.5, 0, 4.0), String(C.NOMES["praca_oeste"]), 12.0)
	# UNIT (Universidade Tiradentes) a leste da Murilo — marco do bairro.
	_unit()
	# Farol antigo ao longe, nordeste, na Praça Tenente Domingues Fontes.
	_farol_distante(Vector3(63, 0, 33))
	# Silhuetas de fundo (decorativo distante, some na qualidade Baixa).
	for i: int in 10:
		var bx: float = -38.0 + float(i) * 11.5
		var alt: float = _rng.randf_range(9.0, 20.0)
		# Frente AR: z=44,5 atras dos aterros (norte z=37,4 e bolsao
		# da praca z=40,4); em 36,5 as silhuetas caiam dentro da praca.
		var fundo: Node3D = C.caixa(self, "SilhuetaFundo", Vector3(bx, alt * 0.5, 44.5), Vector3(9, alt, 7),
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
	var telha_sobrado := C.Malha.new()
	var parede_sobrado := C.Malha.new()
	telha_sobrado.telhado_duas_aguas(Vector3(x, 6.0 - destruida * 1.1, z),
		7.4, 7.4, 1.7, Color(0.56, 0.32, 0.23), Color(0.66, 0.4, 0.27),
		0.55, parede_sobrado, cor)
	var telha_sobrado_mi: MeshInstance3D = telha_sobrado.fechar(
		"TelhadoSobrado", C.material_vertice("telha", 0.92))
	telha_sobrado_mi.set_meta("otim_isento", true)
	telha_sobrado_mi.visibility_range_end = 150.0
	telha_sobrado_mi.visibility_range_end_margin = 8.0
	add_child(telha_sobrado_mi)
	var parede_sobrado_mi: MeshInstance3D = parede_sobrado.fechar(
		"OitaoSobrado", C.material_vertice("reboco", 0.94))
	parede_sobrado_mi.set_meta("otim_isento", true)
	parede_sobrado_mi.visibility_range_end = 150.0
	parede_sobrado_mi.visibility_range_end_margin = 8.0
	add_child(parede_sobrado_mi)
	_colisao_caixa("ColisaoTelhadoSobrado", Vector3(x, 6.4 - destruida * 1.1, z),
		Vector3(8.2, 0.5, 8.2), Vector3.ZERO)
	# Varanda com guarda-corpo.
	C.caixa(self, "VarandaLaje", Vector3(x, 3.05, z + 4.3), Vector3(6.4, 0.18, 1.4), cor.darkened(0.1))
	var grade_sobrado := C.Malha.new()
	grade_sobrado.viga(Vector3(x - 3.2, 4.05, z + 4.95),
		Vector3(x + 3.2, 4.05, z + 4.95), 0.028, Color(0.16, 0.17, 0.19), 5)
	for barra_s: int in 33:
		var bx_s: float = x - 3.2 + float(barra_s) * 0.2
		grade_sobrado.viga(Vector3(bx_s, 3.14, z + 4.95),
			Vector3(bx_s, 4.05, z + 4.95), 0.013, Color(0.16, 0.17, 0.19), 4)
	for janela_s: Array in [[-2.2, 1.9], [1.9, 1.9], [-2.2, 4.7], [0.0, 4.7], [2.2, 4.7]]:
		grade_sobrado.caixa(Vector3(x + janela_s[0], janela_s[1], z + 3.72),
			Vector3(1.38, 1.38, 0.08), Color(0.88, 0.86, 0.8))
		for barra_js: int in 4:
			grade_sobrado.viga(
				Vector3(x + janela_s[0] - 0.42 + float(barra_js) * 0.28,
					janela_s[1] - 0.55, z + 3.82),
				Vector3(x + janela_s[0] - 0.42 + float(barra_js) * 0.28,
					janela_s[1] + 0.55, z + 3.82), 0.014, Color(0.16, 0.17, 0.19), 4)
	if destruida > 0.35:
		grade_sobrado.quad_gradiente(Vector3(x - 3.7, 6.0, z + 3.73),
			Vector3(x + 3.7, 6.0, z + 3.73), Vector3(x + 3.7, 2.4, z + 3.73),
			Vector3(x - 3.7, 2.4, z + 3.73), Color(0.1, 0.1, 0.1),
			Color(0.1, 0.1, 0.1), cor, cor)
	var grade_sobrado_mi: MeshInstance3D = grade_sobrado.fechar(
		"GradeSobrado", C.material_vertice("generico", 0.6, 0.4), false)
	grade_sobrado_mi.set_meta("otim_isento", true)
	grade_sobrado_mi.visibility_range_end = 95.0
	grade_sobrado_mi.visibility_range_end_margin = 8.0
	add_child(grade_sobrado_mi)
	_colisao_caixa("VarandaGrade", Vector3(x, 3.6, z + 4.95),
		Vector3(6.4, 0.9, 0.08), Vector3.ZERO)
	for px: float in [-2.9, 2.9]:
		C.cilindro(self, "PilarVaranda", Vector3(x + px, 1.5, z + 4.85), 0.11, 0.11, 3.0, cor.darkened(0.05), true, Vector3.ZERO, 10)
	C.caixa(self, "PortaSobrado", Vector3(x - 1.8, 1.05, z + 3.74), Vector3(0.95, 2.1, 0.08), Color(0.32, 0.2, 0.13), false)
	for janela: Array in [[-2.2, 1.9], [1.9, 1.9], [-2.2, 4.7], [0.0, 4.7], [2.2, 4.7]]:
		C.caixa(self, "JanelaSobrado", Vector3(x + janela[0], janela[1], z + 3.74), Vector3(1.15, 1.15, 0.06),
			Color(0.15, 0.19, 0.23) if destruida > 0.4 else Color(0.45, 0.58, 0.64), false, Vector3.ZERO, 0.2, 0.3)
	# Portao de grade na frente (folha com barras, torta depois).
	var portao_sobrado := C.Malha.new()
	var dobradica_s := Vector3(x + 0.3, 0, z + 5.6)
	var ponta_s: Vector3 = dobradica_s + Vector3(
		cos(deg_to_rad(destruida * 55.0)), 0,
		sin(deg_to_rad(destruida * 55.0))) * 2.6
	C._folha_portao(portao_sobrado, dobradica_s, ponta_s, Color(0.18, 0.19, 0.21))
	var portao_sobrado_mi: MeshInstance3D = portao_sobrado.fechar(
		"PortaoSobrado", C.material_vertice("generico", 0.5, 0.5), false)
	portao_sobrado_mi.set_meta("otim_isento", true)
	portao_sobrado_mi.visibility_range_end = 85.0
	portao_sobrado_mi.visibility_range_end_margin = 8.0
	add_child(portao_sobrado_mi)
	_colisao_caixa("PortaoSobradoColisao", (dobradica_s + ponta_s) * 0.5
		+ Vector3(0, 0.8, 0), Vector3(2.6, 1.6, 0.1),
		Vector3(0, -destruida * 55.0, 0))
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
	# Faixas verticais branco/azul ou verde/branco (predios das fotos),
	# alternando pelo quarteirao; fileiras de sacada na fachada.
	var cor_faixa: Color = Color(0.1, 0.24, 0.42) if int(absf(pos.x)) % 2 == 0 \
		else Color(0.1, 0.34, 0.22)
	for fx: float in [-5.3, 0.0, 5.3]:
		C.caixa(bloco, "FaixaBloco", Vector3(fx, 6.0, 4.06), Vector3(2.5, 12, 0.14),
			cor_faixa, false, Vector3.ZERO, 0.92, 0.0, 0.0, 0.0, "reboco")
	for andar_s: int in 4:
		C.caixa(bloco, "SacadaBloco", Vector3(0, 1.05 + float(andar_s) * 2.9, 4.35),
			Vector3(15.2, 0.16, 0.7), cor.darkened(0.18), false)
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
	# Detalhe fundido do bloco: platibanda/pingadeira, grade no terreo,
	# splits, calha/condutor e varais entre sacadas.
	var detalhe_bloco := C.Malha.new()
	detalhe_bloco.caixa(Vector3(0, 12.85, 4.05), Vector3(16.2, 0.7, 0.22),
		cor.darkened(0.06))
	detalhe_bloco.caixa(Vector3(0, 13.24, 4.02), Vector3(16.4, 0.09, 0.38),
		cor.darkened(0.28))
	detalhe_bloco.caixa(Vector3(0, 0.26, 4.06), Vector3(16.0, 0.52, 0.1),
		Color(0.34, 0.37, 0.4))
	for janela_b: int in 6:
		var jx_b: float = -6.6 + float(janela_b) * 2.65
		for barra_b: int in 4:
			detalhe_bloco.viga(Vector3(jx_b - 0.45 + float(barra_b) * 0.3, 1.25, 4.14),
				Vector3(jx_b - 0.45 + float(barra_b) * 0.3, 2.55, 4.14),
				0.014, Color(0.16, 0.17, 0.19), 4)
	for andar_b: int in 4:
		for ac_b: int in 2:
			var acx_b: float = -4.0 + float(ac_b) * 8.0 + float(andar_b % 2) * 1.3
			detalhe_bloco.caixa(Vector3(acx_b, 1.35 + float(andar_b) * 2.9, 4.32),
				Vector3(0.8, 0.54, 0.32), Color(0.8, 0.81, 0.8))
	for varal_b: int in 3:
		var y_varal: float = 3.4 + float(varal_b) * 2.9
		detalhe_bloco.viga(Vector3(-6.5, y_varal, 4.75),
			Vector3(6.5, y_varal, 4.75), 0.012, Color(0.75, 0.74, 0.7), 4)
	detalhe_bloco.viga(Vector3(-7.9, 12.3, 4.18), Vector3(7.9, 12.3, 4.18),
		0.06, Color(0.55, 0.56, 0.57), 6)
	detalhe_bloco.viga(Vector3(7.85, 12.3, 4.18), Vector3(7.85, 0.15, 4.2),
		0.042, Color(0.5, 0.51, 0.52), 6)
	if destruido > 0.3:
		detalhe_bloco.quad_gradiente(Vector3(-8.0, 12.4, 4.09),
			Vector3(8.0, 12.4, 4.09), Vector3(8.0, 7.5, 4.09),
			Vector3(-8.0, 7.5, 4.09), Color(0.12, 0.12, 0.12),
			Color(0.12, 0.12, 0.12), cor, cor)
	var detalhe_bloco_mi: MeshInstance3D = detalhe_bloco.fechar(
		"BlocoDetalhe", C.material_vertice("generico", 0.88), false)
	detalhe_bloco_mi.set_meta("otim_isento", true)
	detalhe_bloco_mi.visibility_range_end = 130.0
	detalhe_bloco_mi.visibility_range_end_margin = 10.0
	bloco.add_child(detalhe_bloco_mi)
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
	# Grade de enrolar meio descida/torta + calha da marquise.
	var grade_loja := C.Malha.new()
	for lamina: int in 7:
		grade_loja.caixa(Vector3(x + 1.7, 2.62 - float(lamina) * 0.17, 14.86),
			Vector3(1.3, 0.13, 0.04), Color(0.5, 0.52, 0.55).darkened(
				float(lamina) * 0.03), Basis(Vector3.BACK, 0.03))
	grade_loja.viga(Vector3(x - 4.3, 3.12, 14.6), Vector3(x + 4.3, 3.12, 14.6),
		0.055, Color(0.55, 0.56, 0.57), 6)
	grade_loja.viga(Vector3(x + 4.25, 3.12, 14.6), Vector3(x + 4.25, 0.15, 14.85),
		0.04, Color(0.5, 0.51, 0.52), 6)
	var grade_loja_mi: MeshInstance3D = grade_loja.fechar("GradeLoja",
		C.material_vertice("metal_ferrugem", 0.55, 0.5), false)
	grade_loja_mi.set_meta("otim_isento", true)
	grade_loja_mi.visibility_range_end = 80.0
	grade_loja_mi.visibility_range_end_margin = 8.0
	add_child(grade_loja_mi)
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
		C.modelo_cc0(self, "banco_praca", "BancoPraca",
			Vector3(bx, 0.11, centro.z + 2.6),
			Vector3(0, 180.0 + _rng.randf_range(-8, 8), 0),
			Vector3(1.55, 1.0, 1.05),
			{"cor": Color(0.88, 0.84, 0.8),
			"colisao": Vector3(1.1, 0.85, 0.48),
			"fallback_tam": Vector3(1.16, 0.89, 0.5),
			"fallback_cor": Color(0.42, 0.3, 0.2)})
	for lado_lum: float in [-1.0, 1.0]:
		C.modelo_cc0(self, "luminaria_praca", "LuminariaPraca",
			centro + Vector3(lado_lum * (largura * 0.5 - 1.2), 0.11, -3.4),
			Vector3(0, lado_lum * 20.0, 0), Vector3.ONE * 1.12,
			{"cor": Color(0.9, 0.9, 0.92), "emissao": 0.5,
			"colisao": Vector3(0.3, 3.6, 0.3),
			"fallback_tam": Vector3(0.7, 3.87, 0.39),
			"fallback_cor": Color(0.12, 0.14, 0.13)})
	# Caminho de pedra portuguesa + meio-fio da praca + ixora + ipe.
	var caminho_praca := C.Malha.new()
	caminho_praca.caixa(centro + Vector3(0, 0.12, 0),
		Vector3(largura, 0.03, 1.9), Color(1.0, 0.99, 0.97))
	caminho_praca.caixa(centro + Vector3(0, 0.12, 0),
		Vector3(1.9, 0.03, 10.0), Color(1.0, 0.99, 0.97))
	var caminho_mi: MeshInstance3D = caminho_praca.fechar("PracaCaminhoPedra",
		C.material_vertice("pedra_portuguesa", 0.92), false)
	caminho_mi.set_meta("otim_isento", true)
	caminho_mi.visibility_range_end = 95.0
	caminho_mi.visibility_range_end_margin = 8.0
	add_child(caminho_mi)
	for i: int in 4:
		var pos_ix2: Vector3 = centro + Vector3(-6.0 + float(i) * 4.0, 0.12, -4.3)
		var arbusto2: Dictionary = C.modelo_arbusto("ixora",
			int(centro.x) + i * 47, _rng.randf_range(1.0, 1.35))
		var arbusto2_no := arbusto2["raiz"] as Node3D
		arbusto2_no.position = pos_ix2
		add_child(arbusto2_no)
		_copas.append(arbusto2["copa"])
	_arvore_modelo("ipe", centro + Vector3(largura * 0.5 - 2.2, 0, 3.6),
		true, 1.0)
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
	C.placa(self, String(C.NOMES["universidade"]), pos + Vector3(-3.7, 9.2, 0), -90.0, 170, Color(0.95, 0.95, 0.95), Color(0.1, 0.25, 0.55))
	_entulho(pos + Vector3(-5.5, 0, 0), 10, 2.4)


func _praca_livre(p: Vector3) -> bool:
	# Recorte fisico da praca do farol (Frente AR): o disco antigo
	# (r=13,5 em 63,33) vazava pro Canal 4 ao sul, pros aterros ao
	# norte/leste e pra dentro do predio desabado. Pavimento/aneis so
	# existem onde ha chao do bolsao NE (faces x<=70,4 / z<=40,4,
	# margem norte do canal z>=28,4) e fora das metades do predio.
	if p.z < 28.55 or p.x > 70.25 or p.z > 40.25:
		return false
	if p.x > 52.6 and p.x < 58.4 and p.z > 29.4 and p.z < 34.4:
		return false  # metade oeste do predio desabado
	if p.x > 59.6 and p.x < 62.6 and p.z > 29.4 and p.z < 34.4:
		return false  # metade leste (estreitada na Frente AR)
	return true


func _anel_praca(malha: C.Malha, centro: Vector3, r_int: float,
		r_ext: float, cor: Color, segmentos: int, desgaste: float) -> void:
	# Mesmo desenho/desgaste do Malha.anel (mesma sequencia de RNG),
	# mas cada segmento so entra se o ponto medio esta no recorte
	# fisico da praca — anel nao flutua sobre canal nem some no aterro.
	for i: int in segmentos:
		var a0: float = TAU * float(i) / float(segmentos)
		var a1: float = TAU * float(i + 1) / float(segmentos)
		var c: Color = cor.darkened(_rng.randf() * desgaste)
		if _rng.randf() < 0.1:
			c = c.lerp(Color(0.45, 0.42, 0.38), 0.55)
		var am: float = (a0 + a1) * 0.5
		var rm: float = (r_int + r_ext) * 0.5
		if not _praca_livre(centro + Vector3(cos(am) * rm, 0, sin(am) * rm)):
			continue
		var p0: Vector3 = centro + Vector3(cos(a0) * r_int, 0, sin(a0) * r_int)
		var p1: Vector3 = centro + Vector3(cos(a1) * r_int, 0, sin(a1) * r_int)
		var p2: Vector3 = centro + Vector3(cos(a1) * r_ext, 0, sin(a1) * r_ext)
		var p3: Vector3 = centro + Vector3(cos(a0) * r_ext, 0, sin(a0) * r_ext)
		malha.quad(p0, p1, p2, p3, c)


func _farol_distante(pos: Vector3) -> void:
	# DESTINO do Capitulo 1: farol trelicado real (30m) na praca com
	# aneis coloridos, caminhos azuis, pergolado vermelho, bancos,
	# luminarias e vegetacao densa — como nas fotos do usuario.
	# Era antes: inteiro; depois: inclinado e com contraventos faltando.
	# Frente AR: base em escala XZ 0,60 (altura segue 30m). Com a
	# base cheia do modelo (plinto r=6,26, pernas r=5,3) o farol
	# engolia o centro da praca, o carro de cobertura, os
	# suprimentos e o ponto do Kaick, e vazava pros aterros/canal;
	# esbelto como o trelicado real, plinto r=3,76 e pernas r=3,18
	# cabem no bolsao e da pra circular a base.
	var modelo: Dictionary = C.modelo_farol(30.0, 0.38, 17, true)
	var farol := modelo["raiz"] as Node3D
	farol.position = pos
	farol.scale = Vector3(0.6, 1.0, 0.6)
	farol.rotation_degrees = Vector3(1.6, 0, 2.6)
	add_child(farol)
	_casas_era.append({"no": farol, "pos_antes": pos, "rot_antes": Vector3.ZERO,
		"pos_depois": pos, "rot_depois": Vector3(1.6, 0, 2.6)})
	for no: Node in farol.find_children("*", "MeshInstance3D", true, false):
		(no as MeshInstance3D).visibility_range_end = 210.0
		(no as MeshInstance3D).visibility_range_end_margin = 10.0
	# Praca pavimentada com aneis/caminhos (fundido, 1 draw), recortada
	# pelo bolsao fisico: plataforma retangular em 3 faixas (sem cobrir
	# a fenda nem o predio) + disco/aneis so onde ha chao. Frente BD
	# (adendo BK): o piso visual era plataforma de 0,20m SEM colisao
	# sobre o chao fisico y=0 — pes enterrados 0,19-0,22m na praca
	# inteira. Agora topo a 0,02m e aneis/caminhos a 0,03-0,05m
	# (degraus de 5mm entre camadas: legiveis, sem z-fight, pe no
	# chao); props da praca assentam a 0,02m, nao mais 0,20m.
	var piso := C.Malha.new()
	piso.caixa(Vector3(66.5, 0.01, 34.4), Vector3(7.8, 0.02, 12.0),
		Color(0.54, 0.51, 0.46))  # faixa leste x62,6..70,4
	piso.caixa(Vector3(61.2, 0.01, 37.4), Vector3(18.4, 0.02, 6.0),
		Color(0.54, 0.51, 0.46))  # faixa norte z34,4..40,4
	piso.caixa(Vector3(50.3, 0.01, 34.4), Vector3(4.6, 0.02, 12.0),
		Color(0.54, 0.51, 0.46))  # faixa oeste x48..52,6
	for i: int in 40:
		var a0: float = TAU * float(i) / 40.0
		var a1: float = TAU * float(i + 1) / 40.0
		var am: float = (a0 + a1) * 0.5
		if not _praca_livre(pos + Vector3(cos(am) * 5.4, 0, sin(am) * 5.4)):
			continue
		piso.quad(pos + Vector3(0, 0.025, 0), pos + Vector3(0, 0.025, 0),
			pos + Vector3(cos(a1) * 10.8, 0.025, sin(a1) * 10.8),
			pos + Vector3(cos(a0) * 10.8, 0.025, sin(a0) * 10.8),
			Color(0.56, 0.53, 0.48))
	_anel_praca(piso, pos + Vector3(0, 0.032, 0), 4.6, 5.9,
		Color(0.66, 0.2, 0.13), 48, 0.22)
	_anel_praca(piso, pos + Vector3(0, 0.037, 0), 5.9, 7.2,
		Color(0.82, 0.42, 0.13), 48, 0.2)
	_anel_praca(piso, pos + Vector3(0, 0.042, 0), 7.2, 8.6,
		Color(0.88, 0.66, 0.16), 48, 0.2)
	for cfg: Array in [[2.35, 1.0], [5.1, -1.0]]:
		var ang_base: float = float(cfg[0])
		var anterior_esq := Vector3.ZERO
		var anterior_dir := Vector3.ZERO
		for passo: int in 13:
			var t: float = float(passo) / 12.0
			var r: float = lerpf(7.4, 10.6, t)
			var ang: float = ang_base + sin(t * 2.4) * 0.15 * float(cfg[1])
			var centro_p: Vector3 = pos + Vector3(cos(ang) * r, 0.047, sin(ang) * r)
			var tangente := Vector3(-sin(ang), 0, cos(ang))
			var esq: Vector3 = centro_p - tangente * 1.1
			var dir_p: Vector3 = centro_p + tangente * 1.1
			if passo > 0:
				var cor_caminho: Color = Color(0.24, 0.44, 0.62) \
					.darkened(_rng.randf() * 0.18)
				if _praca_livre(centro_p):
					piso.quad(anterior_esq, anterior_dir, dir_p, esq,
						cor_caminho)
			anterior_esq = esq
			anterior_dir = dir_p
	var piso_mi: MeshInstance3D = piso.fechar("PracaFarolCores",
		C.material_vertice("calcada", 0.94), false)
	piso_mi.set_meta("otim_isento", true)
	add_child(piso_mi)
	# Pergolado vermelho + bancos + luminarias da praca. Posicoes
	# explicitas dentro do bolsao (antes: aneis r=12..13 que caiam
	# no aterro, no canal e dentro do predio desabado).
	var perg := C.Malha.new()
	var centro_perg: Vector3 = pos + Vector3(-11.8, 0.02, 3.6)
	var base_perg := Basis(Vector3.UP, 0.6)
	for px: float in [-2.6, 0.0, 2.6]:
		for pz: float in [-1.5, 1.5]:
			var p_base: Vector3 = centro_perg + base_perg * Vector3(px, 0, pz)
			perg.viga(p_base, p_base + Vector3(0, 2.7, 0), 0.09,
				Color(0.58, 0.16, 0.12), 7)
	for ripa: int in 11:
		perg.caixa(centro_perg + base_perg * Vector3(-3.0 + float(ripa) * 0.6, 2.9, 0),
			Vector3(0.14, 0.09, 3.9), Color(0.54, 0.15, 0.11), base_perg)
	for k: int in 6:
		var pos_b: Vector3 = centro_perg + base_perg * Vector3(
			_rng.randf_range(-2.8, 2.8), 3.1, _rng.randf_range(-1.6, 1.6))
		perg.esfera(pos_b, _rng.randf_range(0.55, 0.9),
			Color(0.85, 0.45, 0.55) if k % 2 == 0 else Color(0.55, 0.8, 0.5),
			Vector3(1.25, 0.55, 1.1), 10, 7)
	for dados_b: Array in [[-9.8, 0.5], [-2.0, 6.3], [4.8, 5.6],
			[6.6, -1.5], [-11.5, -1.8]]:
		var ang_b: float = atan2(float(dados_b[1]), float(dados_b[0]))
		var pos_banco: Vector3 = pos + Vector3(float(dados_b[0]), 0.02,
			float(dados_b[1]))
		var base_b := Basis(Vector3.UP, -ang_b - PI * 0.5)
		perg.caixa(pos_banco + Vector3(0, 0.46, 0), Vector3(1.95, 0.09, 0.55),
			Color(0.45, 0.32, 0.2), base_b)
		perg.caixa(pos_banco + base_b * Vector3(0, 0.85, 0.3), Vector3(1.95, 0.5, 0.07),
			Color(0.42, 0.3, 0.19), base_b)
		for lado_b: float in [-0.85, 0.85]:
			perg.caixa(pos_banco + base_b * Vector3(lado_b, 0.22, 0),
				Vector3(0.09, 0.44, 0.55), Color(0.14, 0.2, 0.16), base_b)
	var perg_mi: MeshInstance3D = perg.fechar("PergoladoBancosFarol",
		C.material_vertice("generico", 0.9))
	perg_mi.set_meta("otim_isento", true)
	add_child(perg_mi)
	for dados_l: Array in [[-11.0, 2.0], [-6.0, 7.0], [1.5, 7.0],
			[7.0, 3.5], [7.0, -4.0]]:
		var pos_l: Vector3 = pos + Vector3(float(dados_l[0]), 0.02,
			float(dados_l[1]))
		C.modelo_cc0(self, "luminaria_praca", "LuminariaPracaFarol",
			pos_l, Vector3(0, -rad_to_deg(atan2(float(dados_l[1]),
				float(dados_l[0]))), 0), Vector3.ONE * 1.15,
			{"cor": Color(0.92, 0.92, 0.94), "emissao": 0.45,
			"colisao": Vector3(0.3, 3.6, 0.3),
			"fallback_tam": Vector3(0.7, 3.87, 0.39),
			"fallback_cor": Color(0.12, 0.18, 0.14)})
	# Bancos CC0 de frente pro farol (alem dos do pergolado).
	for dados_banco: Array in [[Vector3(-10.5, 0.02, 6.8), 135.0],
			[Vector3(6.2, 0.02, 6.4), -45.0]]:
		C.modelo_cc0(self, "banco_praca", "BancoPracaFarol",
			pos + (dados_banco[0] as Vector3),
			Vector3(0, float(dados_banco[1]), 0), Vector3(1.55, 1.0, 1.05),
			{"cor": Color(0.9, 0.86, 0.82),
			"colisao": Vector3(1.1, 0.85, 0.48),
			"fallback_tam": Vector3(1.16, 0.89, 0.5),
			"fallback_cor": Color(0.42, 0.3, 0.2)})
	# --- Praca profunda (frente R): pedra portuguesa, quiosque, parque
	# infantil, academia ao ar livre, bicicletario, canteiros de ixora,
	# mastro e placa informativa. Fundido em 2 malhas + era depois.
	# Frente AR: cada peca reposicionada pra dentro do bolsao fisico
	# (quiosque/parque/academia/bicicletario/mastro estavam no canal
	# ou dentro dos aterros).
	var anel_pedra := C.Malha.new()
	_anel_praca(anel_pedra, pos + Vector3(0, 0.047, 0), 8.6, 10.8,
		Color(1.0, 0.99, 0.97), 56, 0.05)
	var anel_pedra_mi: MeshInstance3D = anel_pedra.fechar("PracaPedraPortuguesa",
		C.material_vertice("pedra_portuguesa", 0.92), false)
	anel_pedra_mi.set_meta("otim_isento", true)
	anel_pedra_mi.visibility_range_end = 105.0
	anel_pedra_mi.visibility_range_end_margin = 8.0
	add_child(anel_pedra_mi)
	var praca_det := C.Malha.new()
	var praca_telha := C.Malha.new()
	var praca_depois := C.Malha.new()
	var cor_madeira_p := Color(0.42, 0.3, 0.19)
	var cor_metal_p := Color(0.18, 0.3, 0.24)
	# Quiosque (oeste da praca, margem norte do Canal 4): pilares,
	# balcao, grade, telha.
	var q := pos + Vector3(-12.5, 0.02, -3.8)
	for qx: float in [-1.7, 1.7]:
		for qz: float in [-1.3, 1.3]:
			praca_det.cilindro(q + Vector3(qx, 1.35, qz), 0.09, 0.11, 2.7,
				cor_madeira_p, 8)
	praca_det.caixa(q + Vector3(0, 0.55, 0), Vector3(3.9, 1.1, 3.1),
		Color(0.72, 0.66, 0.56))
	praca_det.caixa(q + Vector3(0, 1.14, 0), Vector3(4.15, 0.09, 3.35),
		Color(0.5, 0.42, 0.32))
	for barra_q: int in 9:
		praca_det.viga(q + Vector3(-1.8 + float(barra_q) * 0.45, 1.18, 1.56),
			q + Vector3(-1.8 + float(barra_q) * 0.45, 2.55, 1.56),
			0.016, Color(0.2, 0.21, 0.23), 4)
	praca_telha.telhado_quatro_aguas(q + Vector3(0, 2.72, 0), 4.3, 3.5, 1.05,
		Color(0.58, 0.33, 0.22), Color(0.68, 0.42, 0.28), 0.5)
	_colisao_caixa("QuiosquePraca", q + Vector3(0, 1.2, 0),
		Vector3(4.0, 2.4, 3.2), Vector3.ZERO)
	# fuligem do quiosque na era depois
	praca_depois.quad_gradiente(q + Vector3(-1.95, 2.6, 1.58),
		q + Vector3(1.95, 2.6, 1.58), q + Vector3(1.95, 1.15, 1.58),
		q + Vector3(-1.95, 1.15, 1.58), Color(0.08, 0.08, 0.08),
		Color(0.08, 0.08, 0.08), Color(0.45, 0.4, 0.34), Color(0.45, 0.4, 0.34))
	# Parque infantil (sudeste, faixa sul da praca): balanco, gangorra,
	# escorregador.
	var pq := pos + Vector3(5.2, 0.02, -6.4)
	for lado_bq: float in [-1.9, 1.9]:
		praca_det.viga(pq + Vector3(lado_bq, 0, -0.75),
			pq + Vector3(lado_bq, 2.5, 0), 0.05, cor_metal_p, 6)
		praca_det.viga(pq + Vector3(lado_bq, 0, 0.75),
			pq + Vector3(lado_bq, 2.5, 0), 0.05, cor_metal_p, 6)
		_colisao_caixa("BalancoPraca", pq + Vector3(lado_bq, 1.1, 0),
			Vector3(0.18, 2.2, 1.4), Vector3.ZERO)
	praca_det.viga(pq + Vector3(-2.1, 2.5, 0), pq + Vector3(2.1, 2.5, 0),
		0.045, cor_metal_p, 6)
	for balanco_i: int in 2:
		var bx_q: float = -0.95 + float(balanco_i) * 1.9
		if balanco_i == 0:
			# balanco inteiro nas duas eras
			for corda: float in [-0.24, 0.24]:
				praca_det.viga(pq + Vector3(bx_q + corda, 2.5, 0),
					pq + Vector3(bx_q + corda, 0.62, 0), 0.012,
					Color(0.3, 0.3, 0.32), 4)
			praca_det.caixa(pq + Vector3(bx_q, 0.58, 0), Vector3(0.58, 0.05, 0.3),
				Color(0.62, 0.2, 0.16))
		else:
			# segundo balanco: inteiro antes (malha da praca), caido depois
			for corda2: float in [-0.24, 0.24]:
				praca_depois.viga(pq + Vector3(bx_q + corda2, 2.5, 0),
					pq + Vector3(bx_q + corda2 + 0.3, 1.5, 0.25), 0.012,
					Color(0.3, 0.3, 0.32), 4)
			praca_depois.caixa(pq + Vector3(bx_q + 0.35, 0.12, 0.55),
				Vector3(0.58, 0.05, 0.3), Color(0.5, 0.18, 0.14),
				Basis(Vector3.UP, 0.7))
	praca_det.caixa(pq + Vector3(0, 0.55, 2.6), Vector3(3.0, 0.08, 0.32),
		Color(0.2, 0.42, 0.55), Basis(Vector3.BACK, 0.14))
	praca_det.cilindro(pq + Vector3(0, 0.3, 2.6), 0.16, 0.2, 0.6,
		cor_metal_p, 9)
	praca_det.caixa(pq + Vector3(-3.4, 0.75, 1.8), Vector3(0.62, 0.08, 2.7),
		Color(0.78, 0.55, 0.16), Basis(Vector3.RIGHT, -0.5))
	for degrau_e: int in 4:
		praca_det.caixa(pq + Vector3(-3.4, 0.3 + float(degrau_e) * 0.34, 3.35),
			Vector3(0.62, 0.05, 0.24), cor_metal_p)
	# Academia ao ar livre (faixa norte): barras paralelas, prancha,
	# barra fixa.
	var ac := pos + Vector3(-7.5, 0.02, 6.3)
	for lado_ac: float in [-0.32, 0.32]:
		praca_det.viga(ac + Vector3(-1.1, 1.05, lado_ac),
			ac + Vector3(1.1, 1.05, lado_ac), 0.032, cor_metal_p, 6)
		for pe_ac: float in [-1.0, 1.0]:
			praca_det.viga(ac + Vector3(pe_ac, 0, lado_ac),
				ac + Vector3(pe_ac, 1.05, lado_ac), 0.028, cor_metal_p, 5)
	praca_det.caixa(ac + Vector3(2.6, 0.42, 0), Vector3(1.9, 0.08, 0.55),
		Color(0.3, 0.34, 0.38), Basis(Vector3.BACK, 0.22))
	for lado_bf: float in [-0.85, 0.85]:
		praca_det.viga(ac + Vector3(4.6 + lado_bf, 0, 0),
			ac + Vector3(4.6 + lado_bf, 2.35, 0), 0.04, cor_metal_p, 6)
	praca_det.viga(ac + Vector3(3.65, 2.35, 0), ac + Vector3(5.55, 2.35, 0),
		0.028, cor_metal_p, 6)
	# Bicicletario: arcos de tubo junto a faixa norte.
	var bc := pos + Vector3(4.2, 0.02, 6.6)
	for arco: int in 4:
		var ax_bc: float = float(arco) * 0.85
		var anterior_bc := Vector3.ZERO
		for seg_bc: int in 7:
			var t_bc: float = float(seg_bc) / 6.0
			var p_bc: Vector3 = bc + Vector3(ax_bc, sin(t_bc * PI) * 0.72,
				-cos(t_bc * PI) * 0.42)
			if seg_bc > 0:
				praca_det.viga(anterior_bc, p_bc, 0.028,
					Color(0.45, 0.47, 0.5), 5)
			anterior_bc = p_bc
	# Bebedouro (canto noroeste) + mastro (canto nordeste, pano so na
	# era antes).
	var beb := pos + Vector3(-12.2, 0.02, 6.6)
	praca_det.caixa(beb + Vector3(0, 0.5, 0), Vector3(0.55, 1.0, 0.55),
		Color(0.62, 0.64, 0.62))
	praca_det.cilindro(beb + Vector3(0, 1.06, 0), 0.2, 0.24, 0.12,
		Color(0.55, 0.57, 0.58), 12)
	praca_det.viga(beb + Vector3(0, 1.12, 0), beb + Vector3(0, 1.3, 0.12),
		0.025, Color(0.5, 0.52, 0.54), 5)
	var mastro := pos + Vector3(6.4, 0.02, 5.2)
	praca_det.cilindro(mastro + Vector3(0, 3.6, 0), 0.035, 0.055, 7.2,
		Color(0.6, 0.61, 0.63), 8)
	praca_det.esfera(mastro + Vector3(0, 7.28, 0), 0.09,
		Color(0.75, 0.65, 0.3), Vector3.ONE, 8, 6)
	_colisao_caixa("MastroPraca", mastro + Vector3(0, 1.5, 0),
		Vector3(0.2, 3.0, 0.2), Vector3.ZERO)
	var pano := C.Malha.new()
	pano.caixa(mastro + Vector3(0.85, 6.55, 0), Vector3(1.7, 1.05, 0.03),
		Color(0.16, 0.45, 0.3))
	pano.caixa(mastro + Vector3(0.85, 6.55, 0.025), Vector3(0.85, 0.6, 0.015),
		Color(0.85, 0.72, 0.2), Basis(Vector3.BACK, PI * 0.25))
	var pano_mi: MeshInstance3D = pano.fechar("BandeiraPracaAntes",
		C.material_vertice("tecido", 0.95), false)
	pano_mi.set_meta("otim_isento", true)
	pano_mi.visibility_range_end = 110.0
	pano_mi.visibility_range_end_margin = 8.0
	_antes(pano_mi)
	add_child(pano_mi)
	# Canteiros de ixora nas bordas do bolsao + placa informativa.
	for dados_ix: Array in [[-11.0, 1.8], [-13.2, 5.8], [-4.5, 6.9],
			[-1.5, 6.9], [6.8, 2.8], [6.9, -1.2], [-13.5, -1.5],
			[2.8, 6.9]]:
		var pos_ix: Vector3 = pos + Vector3(float(dados_ix[0]), 0.04,
			float(dados_ix[1]))
		var arbusto: Dictionary = C.modelo_arbusto("ixora",
			700 + int(pos_ix.x) * 31, _rng.randf_range(1.15, 1.5))
		var arbusto_no := arbusto["raiz"] as Node3D
		arbusto_no.position = pos_ix
		add_child(arbusto_no)
		_copas.append(arbusto["copa"])
	C.texto_3d(self, "QUIOSQUE", q + Vector3(0, 2.35, 1.62),
		Vector3.ZERO, 72, 0.003, Color(0.95, 0.85, 0.5), 45.0)
	var praca_det_mi: MeshInstance3D = praca_det.fechar("PracaFarolDetalhe",
		C.material_vertice("generico", 0.85))
	praca_det_mi.set_meta("otim_isento", true)
	praca_det_mi.visibility_range_end = 100.0
	praca_det_mi.visibility_range_end_margin = 8.0
	add_child(praca_det_mi)
	var praca_telha_mi: MeshInstance3D = praca_telha.fechar("QuiosqueTelha",
		C.material_vertice("telha", 0.92))
	praca_telha_mi.set_meta("otim_isento", true)
	praca_telha_mi.visibility_range_end = 100.0
	praca_telha_mi.visibility_range_end_margin = 8.0
	add_child(praca_telha_mi)
	var praca_depois_mi: MeshInstance3D = praca_depois.fechar("PracaFarolDepois",
		C.material_vertice("generico", 0.9), false)
	praca_depois_mi.set_meta("otim_isento", true)
	praca_depois_mi.visibility_range_end = 90.0
	praca_depois_mi.visibility_range_end_margin = 8.0
	_depois(praca_depois_mi)
	add_child(praca_depois_mi)

	# Saida leste da praca (Puzzle 7 cooperativo): muro de escombros
	# fisico na linha x=66,8 com portao z31,3..34,7 — exatamente o
	# vao que a estrutura pesada do gameplay fecha (66,8,33) e abre
	# deslizando pra leste (69,0,33). Antes nao havia muro: dava pra
	# contornar a estrutura pelas pontas e a "saida" desembocava
	# dentro do aterro leste. Agora fechada sela de verdade e aberta
	# atravessa pro bolsao leste (x67,2..70,4), fechado pelo aterro.
	C.caixa(self, "MuroEscombroSaidaSul", Vector3(66.8, 1.1, 29.85),
		Vector3(0.7, 2.2, 2.9), Color(0.44, 0.41, 0.38), true,
		Vector3(2, 0, -3), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "MuroEscombroSaidaNorte", Vector3(66.8, 1.1, 37.55),
		Vector3(0.7, 2.2, 5.7), Color(0.42, 0.39, 0.36), true,
		Vector3(-2, 0, 3), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "PilarPortaoSaidaSul", Vector3(66.8, 1.5, 31.15),
		Vector3(0.9, 3.0, 0.5), Color(0.47, 0.44, 0.4), true,
		Vector3(0, 0, -4), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "PilarPortaoSaidaNorte", Vector3(66.8, 1.5, 34.85),
		Vector3(0.9, 3.0, 0.5), Color(0.47, 0.44, 0.4), true,
		Vector3(0, 0, 4), 0.95, 0.0, 0.0, 0.0, "concreto")
	C.caixa(self, "VigaPortaoSaida", Vector3(66.8, 3.05, 33.0),
		Vector3(0.6, 0.4, 4.2), Color(0.45, 0.42, 0.39), true,
		Vector3(3, 0, 0), 0.95, 0.0, 0.0, 0.0, "concreto")

	# Vegetacao da praca: arvores/palmeiras nos cantos do bolsao
	# (antes: anel r=15,5 que plantava no aterro/canal/avenida).
	for dados_a: Array in [[-14.2, 6.8, "flamboyant"], [7.0, 6.7, "ipe"],
			[-14.5, -4.4, "copa"]]:
		_arvore_modelo(String(dados_a[2]),
			pos + Vector3(float(dados_a[0]), 0, float(dados_a[1])), true,
			_rng.randf_range(1.05, 1.35))
	for pos_palm: Vector3 in [pos + Vector3(-15.1, 0, 0.2),
			pos + Vector3(6.9, 0, -8.1), pos + Vector3(-5.8, 0, 7.0)]:
		_arvore_modelo("palmeira", pos_palm, true, 0.92)
	C.placa(self, String(C.NOMES["praca_farol"]), pos + Vector3(-8.5, 2.4, -4.2), 180.0, 56)
	C.cilindro(self, "PostePlacaFarol", pos + Vector3(-8.5, 1.2, -4.2),
		0.05, 0.05, 2.4, Color(0.4, 0.42, 0.45), true, Vector3.ZERO, 8, 0.5)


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
	# Especies do bairro (frente R): ipe florido na avenida, palmeira
	# imperial no canteiro da Murilo, cajueiro de copa larga, bananeira
	# de quintal/margem e ixora florida junto aos muros.
	_arvore_modelo("ipe", Vector3(11.0, 0, 12.75), true, 1.05)
	_arvore_modelo("ipe", Vector3(41.5, 0, 12.75), true, 0.95)
	_arvore_modelo("ipe", Vector3(-16.5, 0, -4.9), false, 1.0)
	for pz_palm: float in [-10.0, 2.0, 14.0]:
		_arvore_modelo("palmeira", Vector3(59.0, 0.22, pz_palm), true, 0.85)
	_arvore_modelo("cajueiro", Vector3(26.0, 0, -34.5), true, 1.15)
	_arvore_modelo("cajueiro", Vector3(-38.0, 0, 10.5), true, 1.05)
	for pos_ban: Vector3 in [Vector3(-7.6, 0, -17.6), Vector3(25.9, 0, -14.6),
			Vector3(35.5, 0, -18.7), Vector3(-24.8, 0, -9.0)]:
		_arvore_modelo("bananeira", pos_ban, true, 1.0)
	for pos_ix3: Vector3 in [Vector3(-13.6, 0, -3.7), Vector3(13.9, 0, -3.7),
			Vector3(19.8, 0, -3.7), Vector3(33.0, 0, -4.3),
			Vector3(45.2, 0, -4.3), Vector3(-3.9, 0, -3.7)]:
		var arbusto3: Dictionary = C.modelo_arbusto("ixora",
			int(pos_ix3.x * 29.0) + 300, _rng.randf_range(0.95, 1.3))
		var arbusto3_no := arbusto3["raiz"] as Node3D
		arbusto3_no.position = pos_ix3
		add_child(arbusto3_no)
		_copas.append(arbusto3["copa"])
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


func _arvore_modelo(tipo: String, pos: Vector3, viva: bool, escala: float) -> void:
	var modelo: Dictionary = C.modelo_arvore(tipo, _rng.randi_range(1, 99999),
		viva, escala)
	var arvore := modelo["raiz"] as Node3D
	arvore.position = pos
	arvore.rotation_degrees = Vector3(0, _rng.randf_range(0, 360), 0)
	add_child(arvore)
	for no_arv: Node in arvore.find_children("*", "MeshInstance3D", true, false):
		var mi_arv := no_arv as MeshInstance3D
		mi_arv.set_meta("otim_isento", true)
		mi_arv.visibility_range_end = 62.0 if _rotulo(mi_arv) == "Copa" else 98.0
		mi_arv.visibility_range_end_margin = 8.0
	_copas.append(modelo["copa"])
	# Colisao do tronco (fisica fiel, copa nao bloqueia).
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoTronco"
	var forma := CylinderShape3D.new()
	forma.radius = 0.34 * escala
	forma.height = 3.2 * escala
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = Vector3(0, 1.6 * escala, 0)
	corpo.add_child(cs)
	arvore.add_child(corpo)


func _mangueira(pos: Vector3, viva: bool) -> void:
	_arvore_modelo("copa" if viva else "morta", pos, viva, 1.12)


func _coqueiro(pos: Vector3, vivo: bool) -> void:
	_arvore_modelo("coqueiro", pos, vivo, 1.0)


func _flamboyant(pos: Vector3, vivo: bool) -> void:
	_arvore_modelo("flamboyant" if vivo else "morta", pos, vivo, 1.05)


func _amendoeira(pos: Vector3, viva: bool) -> void:
	_arvore_modelo("copa" if viva else "morta", pos, viva, 0.95)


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
	_emissores_audio_localizados()
	_poeira()
	# Pássaros longe (silhuetas simples com asas que batem).
	for i: int in 5:
		var ave := Node3D.new()
		ave.name = "Passaro"
		add_child(ave)
		var asas: Array[Node3D] = []
		for lado: float in [-1.0, 1.0]:
			var asa := Node3D.new()
			ave.add_child(asa)
			C.caixa(asa, "Asa", Vector3(lado * 0.55, 0, 0), Vector3(1.1, 0.03, 0.3), Color(0.1, 0.1, 0.12), false)
			asas.append(asa)
		_passaros.append([ave, asas[0], asas[1]])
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


## Emissores localizados gerenciados (Frente AB, ligados na AK):
## fonte com lugar no mundo, atenuação inversa + fade de borda +
## orçamento de vozes do próprio áudio (teto 2/3/4 por qualidade,
## aplicado em _ao_mudar_qualidade_visual). Criação é API estática
## do audio_sintetico — não precisa do nó que o gameplay monta, por
## isso nasce aqui no montar (síntese dos loops sai do caminho de
## gameplay; cache em disco da 2ª abertura). Era via definir_ativo
## em aplicar_era: fogo só depois, TV só antes, mar nas duas.
## Posições: fogo nos mesmos pontos visuais do _fogo/efeitos de cena
## (carro queimado da Josino e prateleiras do mercado), mar na
## direção da praia a partir da praça do farol, TV na janela da
## vizinha oeste (fachada z~-7, audível da calçada/casa).
func _emissores_audio_localizados() -> void:
	var definicoes: Array = [
		# [nome, tipo, posição, era]
		["EmissorFogoCarro", "fogo", Vector3(30, 0.7, 8.8), "depois"],
		["EmissorFogoMercado", "fogo", Vector3(37.8, 0.7, -10.2),
			"depois"],
		["EmissorMarFarol", "mar", Vector3(78, 1.0, 42), "ambas"],
		["EmissorTVJanela", "tv_janela", Vector3(-10.5, 1.8, -6.9),
			"antes"],
		# Casa (era antes): geladeira/relogio/ventilador/TV localizados,
		# com oclusao por parede no emissor (TV abafada da cozinha).
		["EmissorGeladeira", "geladeira", Vector3(3.4, 1.0, -13.6), "antes"],
		["EmissorRelogio", "relogio", Vector3(-1.2, 2.0, -14.6), "antes"],
		["EmissorVentilador", "ventilador", Vector3(-2.7, 1.6, -10.2), "antes"],
		["EmissorTVSala", "tv_sala", Vector3(-4.2, 1.1, -8.8), "antes"],
		# Chuva distante na telha sobre a casa (50b): prioridade
		# baixa no pool, cede voz a geladeira/TV/ventilador.
		["EmissorChuvaTelha", "chuva_telha",
			Vector3(0.0, 3.4, -11.5), "antes"],
	]
	for definicao: Array in definicoes:
		var emissor: AudioStreamPlayer3D = \
			Audio.criar_emissor_localizado(String(definicao[1]),
				definicao[2])
		if emissor == null:
			continue
		emissor.name = String(definicao[0])
		emissor.set_meta("emissor_tipo", String(definicao[1]))
		emissor.set_meta("emissor_era", String(definicao[3]))
		add_child(emissor)
		_emissores_localizados.append(
			{"no": emissor, "era": String(definicao[3])})
		# Mundo monta na era depois: TV já nasce desligada (fade
		# nem começa); aplicar_era mantém a verdade daí em diante.
		if String(definicao[3]) == "antes":
			emissor.call("definir_ativo", false)


func _fogo(pos: Vector3) -> void:
	var chamas: GPUParticles3D = _particulas_esfera(self, "Fogo", pos, 42, 0.85, 55.0,
		Color(1.0, 0.5, 0.15, 0.8), 0.16, 8, Vector3(0, 1, 0), 16.0,
		1.1, 2.0, Vector3(0.35, 0.6, 0), 0.5, 1.1, 2.2)
	# Cores exatas de antes do helper (processo/emissão mais quentes).
	(chamas.process_material as ParticleProcessMaterial).color = Color(1.0, 0.45, 0.12, 0.85)
	(((chamas.draw_pass_1 as SphereMesh).material) as StandardMaterial3D).emission = Color(1.0, 0.42, 0.1)
	# Fumaça subindo e derivando com o vento.
	_particulas_esfera(self, "Fumaca", pos + Vector3(0, 0.8, 0), 26, 3.4, 80.0,
		Color(0.16, 0.15, 0.15, 0.34), 0.4, 8, Vector3(0.25, 1, 0), 12.0,
		0.9, 1.5, Vector3(0.5, 0.35, 0), 1.4, 3.2)
	if _fogo_luz == null:
		_fogo_luz = _luz_omni(pos + Vector3(0, 0.7, 0), Color(1.0, 0.5, 0.2),
			1.6, 7.0, 1.0, 0, "LuzFogo")


func _poeira() -> void:
	# Poeira suspensa no ar do bairro (cinematográfico, barato).
	# Esfera 5x3 em vez de 6x4: grão de 3,5cm não mostra faceta.
	# Amount 170 (era 220): abre orçamento pros efeitos de cena da
	# Frente V (fogo/fumaça do mercado + cinzas) sem o fator global
	# da otimizacao diluir todo mundo na Baixa/Média — medido em
	# docs/audio.md.
	# Print 00:53: bolhas brancas enormes dentro da casa — a caixa
	# do bairro atravessa a sala. Grao fino, quase invisivel.
	var poeira: GPUParticles3D = _particulas_esfera(self, "Poeira",
		Vector3(14, 2.2, 2), 70, 6.0, 28.0, Color(0.85, 0.76, 0.62, 0.09),
		0.011, 5, Vector3(1, -0.08, 0.2), 24.0, 0.25, 0.7, Vector3.ZERO,
		0.4, 0.8)
	var mat := poeira.process_material as ParticleProcessMaterial
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(34, 1.6, 16)


## Lajes acústicas finas (Frente V): onde o visual já diz a superfície
## mas o colisor debaixo dizia outra coisa, o passo agora ouve certo.
## Cacos de vidro (MultiMesh sem colisão) ganham laje de 4cm com meta
## "superficie"="vidro" nos dois focos de caco do _decals_e_contato —
## só era depois (antes não há caco; aplicar_era desliga a colisão).
## Areia de obra parada na calçada norte da Josino: laje arenosa nas
## duas eras (obra existia antes; depois ninguém recolheu). Água não
## precisa de laje: leitos dos canais e fundo da vala já levam a meta
## direto no colisor. O player lê a meta antes do rótulo.
func _superficies_acusticas() -> void:
	for centro_caco: Vector3 in [Vector3(39, 0, -4.9),
			Vector3(-3.1, 0, -6.1)]:
		var laje_vidro: Node3D = C.caixa(self, "CacosVidroChao",
			centro_caco + Vector3(0, 0.02, 0), Vector3(5.4, 0.04, 1.6),
			Color(0.55, 0.68, 0.72, 0.35), true, Vector3.ZERO,
			0.15, 0.3, 0.0, 0.0, "vidro")
		laje_vidro.set_meta("superficie", "vidro")
		_depois(laje_vidro)
	var laje_areia: Node3D = C.caixa(self, "AreiaObra",
		Vector3(21, 0.15, 11.4), Vector3(3.4, 0.06, 1.9),
		Color(0.76, 0.66, 0.47), true, Vector3.ZERO,
		0.98, 0.0, 0.0, 0.5)
	laje_areia.set_meta("superficie", "areia")
	# Monte baixo ao lado da laje (visual; quem pisa é a laje).
	var monte: Node3D = C.esfera(self, "MonteAreia",
		Vector3(22.9, 0.1, 12.35), 0.85, Color(0.74, 0.64, 0.45),
		Vector3(1.15, 0.32, 0.8), false, 0.98, "", 12)
	monte.set_meta("superficie", "areia")


## Efeitos de cena da Frente V via otimizacao.criar_efeito (orçamento
## de partículas/setor/qualidade já resolvidos lá): fogo + fumaça no
## mercado (prateleiras e porta de enrolar) e cinzas caindo sobre a
## Josino em três trechos. Só era depois — raiz _depois, aplicar_era
## liga/desliga visibilidade e emitting junto. Amounts abaixo do
## padrão do tipo de propósito: o total da cena já encosta no teto
## na Baixa/Média e o fator global diluiria poeira/feixe aprovados
## (contas em docs/audio.md). Chamado pelo poll do _process quando a
## otimizacao irmã aparece; dedup por instância. Retorna quantos.
func _criar_efeitos_cena(otim: Node) -> int:
	if otim == null or not otim.has_method("criar_efeito"):
		return 0
	if _efeitos_cena_para == otim:
		return _efeitos_cena.size()
	_efeitos_cena_para = otim
	var raiz: Node3D = _depois(Node3D.new())
	raiz.name = "EfeitosCenaDepois"
	add_child(raiz)
	# [tipo, posição, amount] — mercado x34..44,z-16..-6; rua z~6.
	var definicoes: Array = [
		["fogo", Vector3(37.8, 0.45, -10.2), 44],
		["fumaca", Vector3(37.8, 1.15, -10.2), 30],
		["fumaca", Vector3(41.6, 1.9, -6.5), 22],
		["cinzas", Vector3(-6, 3.6, 6), 22],
		["cinzas", Vector3(16, 3.6, 6), 22],
		["cinzas", Vector3(38, 3.6, 6), 22],
	]
	for definicao: Array in definicoes:
		var emissor := Node3D.new()
		emissor.name = "Emissor_" + String(definicao[0])
		emissor.position = definicao[1]
		raiz.add_child(emissor)
		var efeito := otim.call("criar_efeito",
			String(definicao[0]), emissor) as GPUParticles3D
		if efeito == null:
			continue
		efeito.amount = int(definicao[2])
		_efeitos_cena.append(efeito)
	# Nasce na era corrente (gameplay cria a otimizacao e já entra no
	# prólogo): antes = raiz escondida e nada emitindo.
	raiz.visible = not era_antes
	for efeito_cena: GPUParticles3D in _efeitos_cena:
		efeito_cena.emitting = not era_antes
	# Amount mudou depois do registro: reaplica o orçamento global
	# (sem reauditar a cena inteira no meio do prólogo).
	if otim.has_method("reaplicar_orcamento_particulas"):
		otim.call("reaplicar_orcamento_particulas")
	return _efeitos_cena.size()


# ================================================================ LOD
func _aplicar_lod() -> void:
	# Distância de desenho por tipo: detalhe pequeno some cedo, prédios e
	# marcos ficam. Protege FPS/calor no iPhone 13 sem esvaziar a rua.
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.is_in_group("visual_detalhe") or mi.is_in_group("visual_feixe"):
			continue  # faixa propria definida na criacao (frente D)
		if mi.has_meta("otim_isento") and bool(mi.get_meta("otim_isento")) \
				and mi.visibility_range_end > 0.0:
			continue  # LOD explicito do modelo fundido (frente R)
		# Frente BW: CC0 tem faixa explicita (opcao lod do
		# modelo_cc0, meta otim_isento na RAIZ) que esta passada
		# sobrescrevia com 48/80/130 — miudo de interior desenhava
		# do outro lado do bairro. Agora vale o menor entre a
		# faixa explicita e a tabela por comodo x tamanho da raiz:
		# miudo some longe, eletro grande fica. Sombra de CC0 de
		# interior desliga (sol nao le dentro de casa/mercado; o
		# contato ja vem do AO assado) — so desliga, nunca religa.
		var raiz_cc0: Node3D = _raiz_cc0(mi)
		if raiz_cc0 != null:
			var zona_cc0: String = _zona_bw(raiz_cc0.global_position)
			if zona_cc0 != "praca":
				var tam_cc0: float = _tam_raiz_cc0(raiz_cc0)
				var teto_cc0: float = 130.0
				if zona_cc0 == "casa":
					teto_cc0 = 24.0 if tam_cc0 < 0.65 else \
						(30.0 if tam_cc0 < 1.3 else 34.0)
				elif zona_cc0 == "quintal":
					teto_cc0 = 28.0 if tam_cc0 < 0.65 else \
						(34.0 if tam_cc0 < 1.3 else 44.0)
				elif zona_cc0 == "mercado_dentro":
					teto_cc0 = 28.0 if tam_cc0 < 0.65 else \
						(32.0 if tam_cc0 < 1.3 else \
						(44.0 if tam_cc0 < 2.6 else 85.0))
				else:  # rua/mercado frente: dressing some, marco fica
					teto_cc0 = 32.0 if tam_cc0 < 0.65 else \
						(44.0 if tam_cc0 < 1.3 else 130.0)
				var faixa_cc0: float = teto_cc0
				if mi.visibility_range_end > 0.0:
					faixa_cc0 = minf(mi.visibility_range_end, teto_cc0)
				mi.visibility_range_end = faixa_cc0
				mi.visibility_range_end_margin = clampf(
					faixa_cc0 * 0.1, 2.0, 4.0)
				if zona_cc0 == "casa" or (zona_cc0 == "mercado_dentro" \
						and tam_cc0 < 2.6):
					mi.cast_shadow = \
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				elif tam_cc0 < 0.85:
					mi.cast_shadow = \
						GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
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
				"Quadro", "FotoQuadro", "FotoCorredor", "Prato", "Xicara", "RoupaVaral", "Pombo", "CorpoPombo", "TampaBueiro", "LixeiraRua", "Placa",
				"ArbustoModelo", "PisoTatil", "TachaoCiclovia"]:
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
	"CacoCasa", "PlantaSala", "CadeiraCozinhaTorta",
	"CadeiraCozinhaCaida", "ColchaoSujo", "LencolCaido",
	"PortaGuardaAberta", "RoupaGuardaCaindo", "PocaDegelo", "PocaDegelo2",
	"CarroCobertoDepois", "CadeiraPlasticoCaida",
	"CadeiraPlasticoSuja",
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
	# Uma passada só, herdando a decisão do ancestral de era mais
	# próximo (antes: cada nó de era varria a própria subárvore com
	# find_children — O(n²), 23–102ms por troca nesta VM). Semântica
	# idêntica: raiz de era liga/desliga visible; colisão/partícula
	# seguem a era do ancestral mais próximo.
	var pilha: Array = [[self, -1]]  # [nó, visível herdado: -1 nenhum]
	while not pilha.is_empty():
		var item: Array = pilha.pop_back()
		var no: Node = item[0]
		var herdado: int = int(item[1])
		if no != self:
			if no.is_in_group("era_antes"):
				herdado = 1 if antes else 0
				if no is Node3D:
					(no as Node3D).visible = antes
			elif no.is_in_group("era_depois") or _rotulo(no) in NOMES_DESTRUICAO:
				herdado = 0 if antes else 1
				if no is Node3D:
					(no as Node3D).visible = not antes
			if herdado >= 0:
				if no is CollisionShape3D:
					(no as CollisionShape3D).disabled = herdado == 0
				elif no is GPUParticles3D:
					(no as GPUParticles3D).emitting = herdado == 1
		var filhos: Array[Node] = no.get_children()
		for i: int in range(filhos.size() - 1, -1, -1):
			pilha.append([filhos[i], herdado])
	for id: String in itens.keys():
		_definir_era_no(itens[id] as Node3D, not antes)
	if porta != null:
		_definir_era_no(porta, not antes)
	if radio != null:
		_definir_era_no(radio, not antes)
	# Efeitos de cena (Frente V): a passada acima já herdou o emitting
	# da raiz era_depois; reafirma porque o setor da otimizacao pode
	# ter mexido no emitting entre uma troca de era e outra.
	for efeito_cena: GPUParticles3D in _efeitos_cena:
		if is_instance_valid(efeito_cena):
			efeito_cena.emitting = not antes
	# Cachorro recomeca a rotina no territorio da era (sem atravessar
	# o mapa na troca): antes no quintal/calcada, depois na rua.
	if not _cachorro.is_empty():
		var pontos_cao: Array = _cachorro["pontos_antes"] if antes else _cachorro["pontos_depois"]
		(_cachorro["no"] as Node3D).global_position = pontos_cao[0]
		_cachorro["idx"] = 1
		_cachorro["espera"] = 0.0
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
		# Antes: so respiro (0,22) — a 0,40 esta omni central
		# duplicava os plafons e lavava o gradiente da parede.
		_luz_casa.light_energy = 0.15 if antes else 0.7
	# Atmosfera da era pelo perfil unico (Frente Z): ceu/fog/ACES/
	# glow/grading e as 3 luzes existentes; exposicao do perfil
	# (antes 1,08 / depois 1,0) vira o ponto de partida do adaptativo.
	Visual.aplicar_atmosfera(_env, _ceu_mat,
		"antes" if antes else "depois", Visual.nivel(),
		_sol, _luz_fria, _luz_rebote)
	_exposicao_atual = 1.08 if antes else 1.0
	_exposicao_alvo = _exposicao_atual
	if _probe_casa != null:
		_probe_casa.intensity = 0.25 if antes else 0.55
	if _probe_mercado != null:
		_probe_mercado.intensity = 0.25 if antes else 0.5
	# Emissores localizados por era: fogo so depois, TV so antes,
	# mar nas duas (definir_ativo apaga com fade e libera a voz).
	for entrada_e: Dictionary in _emissores_localizados:
		var emissor_e: Node = entrada_e["no"]
		if is_instance_valid(emissor_e) \
				and emissor_e.has_method("definir_ativo"):
			var era_e: String = String(entrada_e["era"])
			emissor_e.call("definir_ativo",
				era_e == "ambas" or (era_e == "antes") == antes)


func _antes(raiz: Node3D) -> Node3D:
	raiz.add_to_group("era_antes")
	raiz.visible = false
	return raiz


## Marca um nó como só-depois (quebrado/queimado). Nasce visível porque o
## mundo monta na era depois; aplicar_era(true) esconde e desliga colisão.
func _depois(raiz: Node3D) -> Node3D:
	raiz.add_to_group("era_depois")
	return raiz


## Colisao de movel so-antes (cama/guarda-roupa/rack/mesa de
## cabeceira): aplicar_era desliga junto com a era, sem parede
## invisivel no depois.
func _colisao_antes(nome: String, pos: Vector3, tamanho: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.set_meta("rotulo", nome)
	corpo.position = pos
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	_antes(corpo)
	add_child(corpo)


func _era_antes_props() -> void:
	# Telhado inteiro da casa do Marley + calha.
	var telhado_casa_malha := C.Malha.new()
	# Rodada 200: telhado sobre o SEGUNDO andar (y=6,02).
	telhado_casa_malha.telhado_quatro_aguas(Vector3(0, 6.02, -11),
		9.3, 8.1, 1.65, Color(0.58, 0.32, 0.21), Color(0.68, 0.4, 0.27), 0.55)
	# Calha na frente + condutor na esquina (casa brasileira).
	telhado_casa_malha.viga(Vector3(-5.15, 5.84, -6.42),
		Vector3(5.15, 5.84, -6.42), 0.07, Color(0.55, 0.56, 0.57), 6)
	telhado_casa_malha.viga(Vector3(4.95, 5.84, -6.42),
		Vector3(4.95, 0.15, -6.75), 0.045, Color(0.5, 0.51, 0.52), 6)
	var telhado_casa_antes: MeshInstance3D = telhado_casa_malha.fechar(
		"TelhadoCasaAntes", C.material_vertice("telha", 0.92))
	telhado_casa_antes.set_meta("otim_isento", true)
	add_child(telhado_casa_antes)
	_antes(telhado_casa_antes)
	# Laje do segundo andar (rodada 200): piso de madeira com
	# colisao nas duas eras (depois e a laje da ruina), vao da
	# escada na faixa leste da sala (x3,5..4,6, z-11,35..-7,35).
	C.caixa(self, "LajeSegundoAndar", Vector3(-0.55, 3.06, -11),
		Vector3(8.1, 0.14, 8.2), Color(0.6, 0.47, 0.33), true,
		Vector3.ZERO, 0.72, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "LajeSegundoAndarSul", Vector3(4.05, 3.06, -13.22),
		Vector3(1.1, 0.14, 3.76), Color(0.6, 0.47, 0.33), true,
		Vector3.ZERO, 0.72, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "LajeSegundoAndarNorte", Vector3(4.05, 3.06, -7.12),
		Vector3(1.1, 0.14, 0.46), Color(0.6, 0.47, 0.33), true,
		Vector3.ZERO, 0.72, 0.0, 0.0, 0.0, "madeira")
	# TV ligada na sala (tela emissiva de noticiário) sobre o rack.
	var tv: Node3D = _antes(Node3D.new())
	tv.name = "TVLigada"
	tv.position = Vector3(-2.7, 0.0, -7.9)
	add_child(tv)
	C.caixa(tv, "RackTV", Vector3(0, 0.3, 0), Vector3(1.7, 0.52, 0.45), Color(0.46, 0.33, 0.21), true, Vector3.ZERO, 0.82, 0.0, 0.0, 0.0, "madeira")
	C.caixa(tv, "TampoRackTV", Vector3(0, 0.575, 0), Vector3(1.78, 0.04, 0.5), Color(0.52, 0.38, 0.24), false, Vector3.ZERO, 0.75, 0.0, 0.0, 0.0, "madeira")
	for lado_rack: float in [-1.0, 1.0]:
		C.caixa(tv, "PortaRackTV", Vector3(lado_rack * 0.54, 0.3, -0.235), Vector3(0.56, 0.42, 0.03), Color(0.4, 0.28, 0.18), false, Vector3.ZERO, 0.82, 0.0, 0.0, 0.0, "madeira")
		C.cilindro(tv, "PuxadorRackTV", Vector3(lado_rack * 0.3, 0.3, -0.27), 0.012, 0.012, 0.16, Color(0.62, 0.58, 0.45), false, Vector3.ZERO, 8, 0.4)
		for pz_rack: float in [-0.17, 0.17]:
			C.cilindro(tv, "PeRackTV", Vector3(lado_rack * 0.78, 0.03, pz_rack), 0.025, 0.02, 0.07, Color(0.3, 0.2, 0.13), false, Vector3.ZERO, 8)
	# Nicho central aberto com aparelho e luzinha de standby.
	C.caixa(tv, "NichoRackTV", Vector3(0, 0.3, -0.225), Vector3(0.44, 0.42, 0.02), Color(0.16, 0.12, 0.09), false)
	C.caixa(tv, "AparelhoTV", Vector3(0, 0.24, -0.19), Vector3(0.38, 0.11, 0.3), Color(0.1, 0.1, 0.12), false, Vector3.ZERO, 0.45, 0.3)
	C.caixa(tv, "LuzStandbyTV", Vector3(0.14, 0.24, -0.35), Vector3(0.03, 0.02, 0.01), Color(0.9, 0.25, 0.15), false, Vector3.ZERO, 0.4, 0.0, 1.6)
	C.caixa(tv, "ControleRemoto", Vector3(0.58, 0.61, -0.08), Vector3(0.05, 0.025, 0.17), Color(0.12, 0.12, 0.14), false, Vector3(0, 24, 0), 0.5)
	# A tela encara o sofá (-Z): tarja/manchete NESSA face (antes ficavam
	# atrás da tela, invisíveis pra câmera do prólogo).
	C.caixa(tv, "MolduraTV", Vector3(0, 1.08, -0.04), Vector3(1.45, 0.9, 0.07), Color(0.07, 0.07, 0.09), false, Vector3.ZERO, 0.35, 0.3)
	C.caixa(tv, "PeTV", Vector3(0, 0.61, -0.02), Vector3(0.55, 0.035, 0.24), Color(0.09, 0.09, 0.11), false, Vector3.ZERO, 0.4, 0.3)
	C.caixa(tv, "PescocoTV", Vector3(0, 0.68, -0.02), Vector3(0.12, 0.12, 0.05), Color(0.09, 0.09, 0.11), false, Vector3.ZERO, 0.4, 0.3)
	# Tela desenhada (estudio + mapa + apresentador de terno); a tarja
	# e os textos abaixo continuam por cima, legiveis como antes.
	_plano_imagem(tv, "TelaTV", Vector3(0, 1.08, -0.09), Vector2(1.35, 0.8),
		Vector3(0, 180, 0), "", Visual.material_tela_tv())
	C.caixa(tv, "TarjaJornalTV", Vector3(0, 0.76, -0.105), Vector3(1.35, 0.17, 0.02), Color(0.78, 0.14, 0.11), false, Vector3.ZERO, 0.4, 0.0, 0.9)
	C.texto_3d(tv, "ULTIMATO: PRAZO TERMINA HOJE", Vector3(0, 0.76, -0.13), Vector3(0, 180, 0), 64, 0.00132, Color(1, 0.98, 0.94), 30.0)
	C.texto_3d(tv, "AO VIVO", Vector3(0.5, 1.42, -0.13), Vector3(0, 180, 0), 64, 0.0015, Color(1, 0.85, 0.8), 30.0)
	# Luz azulada da TV na sala escura (respira no _process).
	_luz_tv = _luz_omni(Vector3(-2.7, 1.15, -8.6), Color(0.55, 0.68, 1.0),
		0.25, 4.2, 1.3, 1)
	# Rebote quente muito suave para os planos da família: a TV continua
	# sendo a fonte azul principal; estas luzes só evitam rostos sem volume
	# nos planos médios. Sem sombra, exclusivas da era antes. (Frente
	# casa: mais fracas/curtas — somadas ao plafon+fill da familia,
	# achatavam a parede; o fill de rosto mora em luz_rebote_familia.)
	_luz_omni(Vector3(-0.7, 2.55, -9.65), Color(1.0, 0.82, 0.66),
		0.1, 4.6, 1.5, 1, "ReboteSalaAntes")
	_luz_omni(Vector3(2.75, 2.45, -13.0), Color(1.0, 0.86, 0.72),
		0.08, 3.8, 1.6, 1, "ReboteJantarAntes")
	# Jornal impresso na mesa da cozinha (manchete da guerra).
	var jornal: Node3D = _antes(Node3D.new())
	jornal.name = "JornalMesa"
	jornal.position = Vector3(2.64, 0.762, -13.38)
	jornal.rotation_degrees = Vector3(0, -18, 0)
	add_child(jornal)
	C.caixa(jornal, "FolhaJornal", Vector3.ZERO, Vector3(0.62, 0.015, 0.44), Color(0.88, 0.86, 0.8), false)
	var manchete := Label3D.new()
	manchete.text = "GUERRA\nBRASIL × EUA:\nULTIMATO VENCE HOJE"
	manchete.font_size = 64
	manchete.pixel_size = 0.00102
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
	C.caixa(frente_antes, "ParedeFrenteAntes", Vector3(0.72, 1.2, -7), Vector3(2.36, 2.4, 0.28), Color(0.84, 0.78, 0.67), false, Vector3.ZERO, 0.94, 0.0, 0.0, 0.0, "tinta")
	C.caixa(frente_antes, "PortaCasaAntes", Vector3(-1.08, 1.05, -6.98), Vector3(1.24, 2.1, 0.09), Color(0.38, 0.24, 0.15), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	# Fecha o vao acima da folha (2,10..2,40 vazava pra rua) e
	# da batente/molduras/ferragens dos dois lados da porta.
	C.caixa(frente_antes, "ParedeSobrePorta", Vector3(-1.08, 2.25, -7), Vector3(1.24, 0.3, 0.28), Color(0.84, 0.78, 0.67), false, Vector3.ZERO, 0.94, 0.0, 0.0, 0.0, "tinta")
	for lado_bat: float in [-1.0, 1.0]:
		C.caixa(frente_antes, "BatentePortaFrente", Vector3(-1.08 + lado_bat * 0.66, 1.08, -7), Vector3(0.1, 2.16, 0.34), Color(0.5, 0.37, 0.24), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(frente_antes, "BatentePortaFrenteTopo", Vector3(-1.08, 2.16, -7), Vector3(1.42, 0.1, 0.34), Color(0.5, 0.37, 0.24), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	for mz: float in [-7.06, -6.9]:
		C.caixa(frente_antes, "MolduraPortaFrente", Vector3(-1.08, 1.42, mz), Vector3(0.92, 0.95, 0.03), Color(0.43, 0.28, 0.17), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
		C.caixa(frente_antes, "MolduraPortaFrenteBaixa", Vector3(-1.08, 0.52, mz), Vector3(0.92, 0.72, 0.03), Color(0.43, 0.28, 0.17), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.esfera(frente_antes, "MacanetaCasa", Vector3(-0.58, 1.05, -6.9), 0.04, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	C.esfera(frente_antes, "MacanetaCasaDentro", Vector3(-0.58, 1.05, -7.08), 0.04, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	C.cilindro(frente_antes, "OlhoMagico", Vector3(-1.08, 1.62, -6.92), 0.018, 0.018, 0.03, Color(0.55, 0.48, 0.32), false, Vector3(90, 0, 0), 10, 0.35)
	C.caixa(frente_antes, "FechaduraPorta", Vector3(-0.58, 0.92, -7.06), Vector3(0.07, 0.16, 0.025), Color(0.6, 0.55, 0.42), false, Vector3.ZERO, 0.4, 0.6)
	for hy: float in [0.35, 1.05, 1.78]:
		C.cilindro(frente_antes, "DobradicaPortaFrente", Vector3(-1.68, hy, -7.05), 0.02, 0.02, 0.14, Color(0.5, 0.47, 0.4), false, Vector3.ZERO, 8, 0.4)
	C.caixa(frente_antes, "JanelaFrenteAntes", Vector3(0.72, 1.75, -6.84), Vector3(1.25, 1.05, 0.05), Color(1.0, 0.8, 0.5, 0.55), false, Vector3.ZERO, 0.15, 0.3, 0.38)
	C.caixa(frente_antes, "JanelaEsqAntes", Vector3(-3.1, 1.8, -6.84), Vector3(1.4, 1.1, 0.05), Color(1.0, 0.8, 0.5, 0.5), false, Vector3.ZERO, 0.15, 0.3, 0.34)
	# Caixilhos em cruz + peitoris: sem eles o vidro emissivo
	# lia placa amarela colada na parede.
	for janela_f: Array in [[0.72, 1.75, 1.25, 1.05], [-3.1, 1.8, 1.4, 1.1]]:
		var jx: float = janela_f[0]
		var jy: float = janela_f[1]
		var jw: float = janela_f[2]
		var jh: float = janela_f[3]
		for lado_j: float in [-1.0, 1.0]:
			C.caixa(frente_antes, "CaixilhoJanela", Vector3(jx + lado_j * (jw * 0.5 + 0.03), jy, -6.85), Vector3(0.07, jh + 0.12, 0.09), Color(0.82, 0.79, 0.72), false)
			C.caixa(frente_antes, "CaixilhoJanela", Vector3(jx, jy + lado_j * (jh * 0.5 + 0.03), -6.85), Vector3(jw + 0.12, 0.07, 0.09), Color(0.82, 0.79, 0.72), false)
		C.caixa(frente_antes, "TravessaJanela", Vector3(jx, jy, -6.83), Vector3(0.045, jh, 0.06), Color(0.78, 0.75, 0.68), false)
		C.caixa(frente_antes, "TravessaJanela", Vector3(jx, jy, -6.83), Vector3(jw, 0.045, 0.06), Color(0.78, 0.75, 0.68), false)
		C.caixa(frente_antes, "PeitorilJanela", Vector3(jx, jy - jh * 0.5 - 0.09, -6.8), Vector3(jw + 0.24, 0.06, 0.22), Color(0.8, 0.76, 0.68), false)
	# Feixe sutil da luz da rua entrando pela janela da sala.
	Visual.feixe(frente_antes, Vector3(-3.05, 1.95, -7.2),
		Vector3(0.32, -0.52, -1.0), 2.7, 1.05, 0.32,
		Color(1.0, 0.82, 0.55, 0.1))
	# Portão fechado no muro da frente + bicicleta encostada na parede.
	# Portao de grade de verdade em _exterior_imediato (a placa
	# translucida antiga lia vidro fume no muro).
	for i: int in 2:
		C.cilindro(frente_antes, "RodaBicicleta", Vector3(3.68 + float(i) * 0.72, 0.36, -6.52), 0.34, 0.34, 0.045, Color(0.1, 0.1, 0.11), false, Vector3(90, 0, 0), 18, 0.6)
	C.caixa(frente_antes, "QuadroBicicletaAntes", Vector3(4.04, 0.58, -6.52), Vector3(0.78, 0.05, 0.05), Color(0.55, 0.22, 0.2), false, Vector3(0, 0, 6), 0.5, 0.5)
	C.caixa(frente_antes, "CaixaCorreioAntes", Vector3(1.35, 0.92, -2.72), Vector3(0.34, 0.3, 0.5), Color(0.62, 0.34, 0.22), false, Vector3.ZERO, 0.55, 0.4)
	C.cilindro(frente_antes, "PosteCorreioAntes", Vector3(1.35, 0.38, -2.78), 0.035, 0.035, 0.8, Color(0.4, 0.32, 0.22), false, Vector3.ZERO, 8)
	# Luz quente de casa a noite (frente casa): o plafon e a luz-
	# chave de cada comodo — quente, com queda de verdade
	# (atenuacao 1,6, alcance 5,2) pra parede ter gradiente e o
	# canto escurecer, em vez do banho chapado de antes (ambiente
	# 0,78 + 10 omnis sem sombra). O plafon da sala projeta
	# sombra suave (sofa/movel na parede/piso); quem orca e a
	# otimizacao (TETO_SOMBRAS_LUZ: so na Alta, 1 posicional) —
	# na Media/Baixa o contato assado segura o volume.
	var indice_plafon: int = 0
	for pos_luz: Vector3 in [Vector3(-1.8, 2.55, -9.2), Vector3(3.0, 2.55, -13.2), Vector3(-2.9, 2.4, -13.2)]:
		# Cozinha um fio mais fraca: o plafon fica a ~0,9m do
		# armario suspenso e estourava as portas em branco chapado.
		var plafon: OmniLight3D = _luz_omni(pos_luz, Color(1.0, 0.88, 0.72),
			0.95 if indice_plafon == 1 else 1.15, 5.2, 1.6, 1,
			"PlafonSala" if indice_plafon == 0 else "")
		if indice_plafon == 0:
			plafon.shadow_enabled = true
			plafon.shadow_blur = 1.6
			plafon.shadow_opacity = 0.55
			plafon.shadow_bias = 0.06
		indice_plafon += 1
		C.cilindro(frente_antes, "PlafonCasa", pos_luz + Vector3(0, 0.3, 0), 0.17, 0.23, 0.11,
			Color(1.0, 0.9, 0.72), false, Vector3.ZERO, 16, 0.7)
		C.definir_material(frente_antes.get_child(frente_antes.get_child_count() - 1),
			C.material(Color(1.0, 0.9, 0.72), 0.7, 0.0, 0.9))
	# Luz da varanda (fora de casa, nao vaza pra dentro com forca).
	_luz_omni(Vector3(-0.95, 2.45, -6.2), Color(1.0, 0.87, 0.68), 0.5, 5.0, 1.4, 1)
	# Preenchimento de pele/olhos agora e uma cena propria:
	# os dois rebotes acompanham a era antes e podem ser ajustados no editor.
	var luz_rebote_familia: Node3D = LuzReboteFamilia.instantiate() as Node3D
	luz_rebote_familia.name = "LuzReboteFamilia"
	_antes(luz_rebote_familia)
	add_child(luz_rebote_familia)
	# Mesa de jantar posta (antes): travessa, pratos, cadeiras.
	var jantar: Node3D = _antes(Node3D.new())
	jantar.name = "MesaPosta"
	add_child(jantar)
	# Conjunto de jantar agora e uma cena editavel independente.
	var mesa_post_scene: Node3D = MesaPostaFamilia.instantiate() as Node3D
	mesa_post_scene.name = "DetalhesMesaPosta"
	jantar.add_child(mesa_post_scene)
	var centro_mesa: Node = mesa_post_scene.get_node_or_null("CentroMesa")
	if centro_mesa is MeshInstance3D:
		(centro_mesa as MeshInstance3D).material_override = \
			Visual.material_superficie("chita", Color.WHITE, 1.7)
	# Lugares da mesa: oeste (Marquise/Marley, Josias) e cabeceiras
	# norte/sul (Amaric, Marquise) — cadeiras de madeira CC0 nos
	# mesmos lugares dos atores (norte encara -Z, sul encara +Z).
	for pos_cadeira: Vector3 in [Vector3(2.3, 0, -12.55), Vector3(3.32, 0, -12.52), Vector3(2.35, 0, -14.25), Vector3(3.32, 0, -14.18)]:
		var encara_sul: bool = pos_cadeira.z < -13.4
		C.modelo_cc0(jantar, "cadeira_madeira", "CadeiraMesa",
			pos_cadeira + Vector3(0, 0.02, 0),
			Vector3(0, 0 if encara_sul else 180, 0), Vector3.ONE,
			# Tint madeira clara: ~branco lia cadeira de plastico.
			{"cor": Color(0.82, 0.72, 0.6), "colisao": Vector3(0.42, 0.9, 0.5),
			"fallback_tam": Vector3(0.43, 0.96, 0.54),
			"fallback_cor": Color(0.5, 0.36, 0.22)})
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


## Plano com imagem procedural (quadro/foto/poster/tela). QuadMesh
## tem UV 0..1 cheia; a face do BoxMesh cortava/espelhava a imagem
## (apresentador sumia da TV, familia virava borrao no quadro).
func _plano_imagem(pai: Node, nome: String, pos: Vector3, tamanho: Vector2,
		rot_graus: Vector3, tipo: String = "", mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.set_meta("rotulo", nome)
	mi.mesh = Visual.quad_unitario()
	mi.material_override = mat if mat != null else Visual.material_quadro(tipo)
	mi.position = pos
	mi.rotation_degrees = rot_graus
	mi.scale = Vector3(tamanho.x, tamanho.y, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


func _decoracao_casa() -> void:
	# Interior decorado e texturizado (vale pras duas eras; depois da
	# bomba continua lá, sujo e torto pelo contexto).
	# Piso de cerâmica com textura + tapete da sala.
	C.caixa(self, "PisoCasa", Vector3(0, 0.03, -11), Vector3(8.9, 0.07, 7.9), Color(0.72, 0.65, 0.55), true, Vector3.ZERO, 0.55, 0.0, 0.0, 0.0, "ceramica")
	var tapete_sala: Node3D = TapeteSalaScene.instantiate() as Node3D
	tapete_sala.name = "TapeteSala"
	tapete_sala.position = Vector3(-2.7, 0, -8.8)
	tapete_sala.rotation_degrees.y = 3.0
	# So-depois: no antes quem cobre o piso e o TapeteLimpo;
	# os dois juntos viravam tapete rosa duplo em degrau.
	_depois(tapete_sala)
	add_child(tapete_sala)
	# Quadros na parede da sala (um é a foto da família emoldurada).
	for i: int in 3:
		var qx: float = -3.6 + float(i) * 1.15
		var moldura_foto: Node3D = MolduraFotoScene.instantiate() as Node3D
		moldura_foto.name = "QuadroFamilia_%d" % i
		moldura_foto.position = Vector3(qx, 2.05, -14.8)
		add_child(moldura_foto)
		_plano_imagem(self, "FotoQuadro", Vector3(qx, 2.05, -14.76), Vector2(0.68, 0.48),
			Vector3.ZERO, ["praia", "familia", "farol"][i])
	# Cortina da janela da frente: só-antes (depois resta a queimada
	# de _era_depois_props; as duas juntas viravam painel duplicado).
	# Pregas estreitas e alternadas pra ler tecido, não tábua.
	var cortina_antes: Node3D = CortinaSalaScene.instantiate() as Node3D
	cortina_antes.name = "CortinaAntes"
	_antes(cortina_antes)
	add_child(cortina_antes)
	# Cozinha: armario com portas, fogao branco de 4 bocas, pia com
	# cuba, xicaras e panela sobre a boca (a chama do antes fica nela).
	# Armário encurtado na Frente BV (termina em z=-12,86) pra abrir
	# o topo da geladeira pro micro-ondas, sem invadir o eletro.
	var armario_cozinha: Node3D = ArmarioCozinhaScene.instantiate() as Node3D
	armario_cozinha.name = "ArmarioCozinha"
	add_child(armario_cozinha)
	# Melamina lisa com leve variacao (tinta), cor da cena preservada:
	# sem textura o armario lia bloco bege chapado contra a parede.
	_texturizar_movel(armario_cozinha, "tinta")
	# Fogao branco CC0 (frente -X pra cozinha), limpo antes e
	# empoeirado depois; panela/chaleira/chama apoiam no tampo dele.
	_antes(C.modelo_cc0(self, "fogao", "FogaoAntes",
		Vector3(4.0, 0.02, -11.9), Vector3(0, -90, 0),
		Vector3(1.22, 1.02, 1.22),
		{"cor": Color(1.02, 1.0, 0.98), "colisao": Vector3(0.5, 0.86, 0.62),
		"fallback_tam": Vector3(0.5, 0.86, 0.65),
		"fallback_cor": Color(0.9, 0.9, 0.87)}))
	_depois(C.modelo_cc0(self, "fogao", "FogaoDepois",
		Vector3(4.0, 0.02, -11.9), Vector3(0, -88, 1.5),
		Vector3(1.22, 1.02, 1.22),
		{"cor": Color(0.74, 0.71, 0.67), "colisao": Vector3(0.5, 0.86, 0.62),
		"fallback_tam": Vector3(0.5, 0.86, 0.65),
		"fallback_cor": Color(0.72, 0.71, 0.68)}))
	var pia_cozinha: Node3D = PiaCozinhaScene.instantiate() as Node3D
	pia_cozinha.name = "PiaCozinha"
	add_child(pia_cozinha)
	var utensilios_fogao: Node3D = UtensiliosFogaoScene.instantiate() as Node3D
	utensilios_fogao.name = "UtensiliosFogao"
	add_child(utensilios_fogao)
	# Prateleira da cozinha com xícaras e potes (Frente BD: as
	# xícaras ficavam a 0,56m, enterradas dentro da mesa de 0,75m).
	var prateleira_cozinha: Node3D = PrateleiraCozinhaScene.instantiate() as Node3D
	prateleira_cozinha.name = "PrateleiraCozinha"
	prateleira_cozinha.set_meta("otim_isento", true)
	add_child(prateleira_cozinha)
	# Quarto: escrivaninha, cadeira, abajur, pôster, violão encostado.
	C.caixa(self, "Escrivaninha", Vector3(-3.4, 0.74, -12.2), Vector3(1.4, 0.06, 0.7), Color(0.52, 0.38, 0.24), true, Vector3.ZERO, 0.82, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "GaveteiroEscrivaninha", Vector3(-3.82, 0.37, -12.2), Vector3(0.5, 0.68, 0.62), Color(0.48, 0.34, 0.21), true, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	for i: int in 3:
		C.caixa(self, "GavetaEscrivaninha", Vector3(-3.82, 0.58 - float(i) * 0.21, -11.875), Vector3(0.42, 0.16, 0.025), Color(0.52, 0.38, 0.24), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
		C.cilindro(self, "PuxadorGaveta", Vector3(-3.82, 0.58 - float(i) * 0.21, -11.85), 0.012, 0.012, 0.16, Color(0.6, 0.56, 0.44), false, Vector3(0, 0, 90), 8, 0.4)
	for px_esc: float in [-2.82]:
		for pz_esc: float in [-12.45, -11.95]:
			C.cilindro(self, "PeEscrivaninha", Vector3(px_esc, 0.36, pz_esc), 0.03, 0.025, 0.72, Color(0.44, 0.31, 0.2), false, Vector3.ZERO, 8)
	C.modelo_cc0(self, "cadeira_madeira", "CadeiraQuarto",
		Vector3(-3.3, 0.02, -11.52), Vector3(0, 180, 0), Vector3.ONE,
		{"cor": Color(0.88, 0.82, 0.76), "colisao": Vector3(0.42, 0.9, 0.5),
		"fallback_tam": Vector3(0.43, 0.96, 0.54),
		"fallback_cor": Color(0.46, 0.33, 0.21)})
	# Luminária articulada CC0 na escrivaninha (acesa no antes pelo
	# emissivo do bulbo; depois é só o objeto empoeirado pelo contexto).
	_antes(C.modelo_cc0(self, "luminaria_mesa", "LuminariaMesaAntes",
		Vector3(-3.88, 0.77, -12.38), Vector3(0, 125, 0),
		Vector3.ONE * 0.55,
		{"cor": Color(0.95, 0.92, 0.9), "emissao": 0.9, "sombra": false,
		"fallback_tam": Vector3(0.2, 0.89, 0.61),
		"fallback_cor": Color(0.8, 0.4, 0.15)}))
	_depois(C.modelo_cc0(self, "luminaria_mesa", "LuminariaMesaDepois",
		Vector3(-3.88, 0.77, -12.38), Vector3(0, 118, 4),
		Vector3.ONE * 0.55,
		{"cor": Color(0.72, 0.69, 0.65), "sombra": false,
		"fallback_tam": Vector3(0.2, 0.89, 0.61),
		"fallback_cor": Color(0.6, 0.42, 0.3)}))
	# Abajur da escrivaninha: par antes aceso/depois apagado no
	# canto oeste (a luminaria CC0 some dentro do tampo).
	for antes_ab: bool in [true, false]:
		var abajur_esc := Node3D.new()
		abajur_esc.name = "AbajurEscrivaninhaAntes" if antes_ab else "AbajurEscrivaninhaDepois"
		abajur_esc.position = Vector3(-3.94, 0.77, -12.44)
		if antes_ab:
			_antes(abajur_esc)
		else:
			_depois(abajur_esc)
		add_child(abajur_esc)
		C.cilindro(abajur_esc, "BaseAbajurEsc", Vector3(0, 0.025, 0), 0.07, 0.085, 0.05,
			Color(0.35, 0.3, 0.26), false, Vector3.ZERO, 12, 0.5)
		C.cilindro(abajur_esc, "HasteAbajurEsc", Vector3(0, 0.17, 0), 0.014, 0.014, 0.26,
			Color(0.45, 0.38, 0.28), false, Vector3.ZERO, 8, 0.4)
		var cupula_esc: Node3D = C.cilindro(abajur_esc, "CupulaAbajurEsc",
			Vector3(0, 0.36, 0), 0.085, 0.125, 0.17,
			Color(0.9, 0.78, 0.58) if antes_ab else Color(0.62, 0.56, 0.48),
			false, Vector3.ZERO, 14, 0.9)
		if antes_ab:
			C.definir_material(cupula_esc,
				C.material(Color(0.95, 0.8, 0.55), 0.9, 0.0, 0.55))
	_luz_omni(Vector3(-3.9, 1.18, -12.4), Color(1.0, 0.82, 0.58),
		0.22, 2.2, 1.7, 1, "LuzAbajurEscrivaninha")
	_plano_imagem(self, "PosterQuarto", Vector3(-4.3, 2.0, -14.18), Vector2(0.8, 1.1),
		Vector3(0, 90, 0), "poster")
	var violao := C.Malha.new()
	violao.esfera(Vector3(-4.05, 0.36, -10.42), 0.3, Color(0.58, 0.38, 0.21),
		Vector3(0.78, 1.05, 0.34), 16, 10)
	violao.esfera(Vector3(-4.05, 0.62, -10.42), 0.21, Color(0.6, 0.4, 0.22),
		Vector3(0.82, 0.95, 0.36), 16, 10)
	violao.cilindro(Vector3(-3.99, 0.58, -10.42), 0.075, 0.075, 0.03,
		Color(0.12, 0.08, 0.05), 14, Basis(Vector3.BACK, PI * 0.5))
	violao.caixa(Vector3(-4.02, 0.94, -10.42), Vector3(0.07, 0.52, 0.045),
		Color(0.36, 0.24, 0.15), Basis(Vector3.BACK, 0.1))
	violao.caixa(Vector3(-3.97, 1.24, -10.42), Vector3(0.09, 0.16, 0.05),
		Color(0.3, 0.2, 0.13), Basis(Vector3.BACK, 0.28))
	violao.caixa(Vector3(-3.98, 0.3, -10.42), Vector3(0.03, 0.16, 0.02),
		Color(0.2, 0.14, 0.09))
	var violao_mi: MeshInstance3D = violao.fechar("Violao",
		C.material_vertice("madeira", 0.7))
	violao_mi.set_meta("otim_isento", true)
	add_child(violao_mi)
	# Planta no canto da sala + ventilador de teto parado/torto.
	# Planta de vaso CC0: depois murcha/empoeirada e torta (o nome
	# PlantaSala ja esta em NOMES_DESTRUICAO); antes, viva, em
	# _moveis_antes no mesmo lugar.
	C.modelo_cc0(self, "planta_vaso", "PlantaSala", Vector3(0.9, 0.02, -7.7),
		Vector3(3, 20, 5), Vector3.ONE * 1.18,
		{"cor": Color(0.66, 0.6, 0.46), "colisao": Vector3(0.42, 0.5, 0.42),
		"fallback_tam": Vector3(0.69, 0.83, 0.66),
		"fallback_cor": Color(0.35, 0.42, 0.25)})
	# Ventilador de teto CC0 (Frente BV): origem no teto, pendura
	# 0,52m — pás a ~2,52m, acima da cápsula. Mesmo nó nas duas
	# eras: _process gira no antes, aplicar_era entorta no depois.
	var vent: Node3D = C.modelo_cc0(self, "ventilador_teto",
		"VentiladorTeto", Vector3(-1.5, 3.03, -10.5),
		Vector3(7, 0, 4), Vector3.ONE * 0.95,
		{"cor": Color(0.92, 0.9, 0.87), "sombra": false, "lod": 42.0,
		"fallback_tam": Vector3(1.39, 0.49, 1.39),
		"fallback_cor": Color(0.62, 0.6, 0.58)})
	_ventilador = vent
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
	# (Frente BD: saíram as pilhas de 4,05/-12,8 — dentro da
	# geladeira caída — e -1,75/-14,45 — dentro do criado-mudo.)
	var pilhas: Array = [
		[Vector3(-4.0, 0, -7.9), 0.9], [Vector3(4.0, 0, -10.7), 0.8],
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
	# Sala: foto grande da família na divisória (de frente pro sofá),
	# só-antes — depois ela é o quadro caído no chão da sala.
	var quadro_antes := Node3D.new()
	quadro_antes.name = "QuadroFamiliaAntes"
	add_child(quadro_antes)
	_antes(quadro_antes)
	C.caixa(quadro_antes, "QuadroFamilia", Vector3(1.7, 2.02, -11.26), Vector3(1.15, 0.85, 0.05), Color(0.32, 0.22, 0.14), false)
	C.caixa(quadro_antes, "PassePartoutFamilia", Vector3(1.7, 2.02, -11.232), Vector3(1.04, 0.74, 0.015), Color(0.92, 0.9, 0.84), false)
	_plano_imagem(quadro_antes, "FotoFamiliaGrande", Vector3(1.7, 2.02, -11.22), Vector2(0.96, 0.66),
		Vector3.ZERO, "familia")
	# Depois: só o prego e a marca clara onde o quadro estava.
	var marca_quadro := Node3D.new()
	marca_quadro.name = "MarcaQuadroDepois"
	add_child(marca_quadro)
	_depois(marca_quadro)
	C.caixa(marca_quadro, "MarcaClaraQuadro", Vector3(1.7, 2.02, -11.275),
		Vector3(1.12, 0.82, 0.012), Color(0.96, 0.94, 0.89, 0.5), false)
	C.cilindro(marca_quadro, "PregoQuadro", Vector3(1.7, 2.42, -11.24),
		0.008, 0.008, 0.07, Color(0.4, 0.4, 0.42), false,
		Vector3(90, 0, 0), 6, 0.4)
	# Relógio de parede + estante de livros na parede leste da sala.
	var relogio := C.Malha.new()
	var centro_relogio := Vector3(4.3, 2.25, -9.0)
	var base_relogio := Basis(Vector3.BACK, PI * 0.5)
	relogio.cilindro(centro_relogio, 0.27, 0.27, 0.055,
		Color(0.3, 0.24, 0.18), 24, base_relogio)
	relogio.cilindro(centro_relogio + Vector3(-0.032, 0, 0), 0.24, 0.24, 0.02,
		Color(0.93, 0.91, 0.85), 24, base_relogio)
	for hora: int in 12:
		var ang: float = float(hora) * TAU / 12.0
		var dir_marca := Vector3(0, cos(ang), sin(ang))
		relogio.caixa(centro_relogio + Vector3(-0.045, 0, 0) + dir_marca * 0.2,
			Vector3(0.012, 0.045 if hora % 3 == 0 else 0.028, 0.016),
			Color(0.12, 0.12, 0.13), Basis(Vector3.RIGHT, -ang))
	# 19h07: a hora em que a casa parou (jantar do prólogo).
	for ponteiro: Array in [[0.13, 0.028, 19.12], [0.19, 0.02, 1.4]]:
		var ang_p: float = float(ponteiro[2]) * TAU / 12.0
		var dir_p := Vector3(0, cos(ang_p), sin(ang_p))
		relogio.caixa(centro_relogio + Vector3(-0.05, 0, 0)
			+ dir_p * float(ponteiro[0]) * 0.5,
			Vector3(0.012, float(ponteiro[0]), float(ponteiro[1])),
			Color(0.1, 0.1, 0.11), Basis(Vector3.RIGHT, -ang_p))
	relogio.cilindro(centro_relogio + Vector3(-0.055, 0, 0), 0.022, 0.022, 0.02,
		Color(0.62, 0.2, 0.16), 10, base_relogio)
	var relogio_mi: MeshInstance3D = relogio.fechar("RelogioParede",
		C.material_vertice("generico", 0.5))
	relogio_mi.set_meta("otim_isento", true)
	add_child(relogio_mi)
	# Estante na divisoria da sala (rodada 200: a faixa leste virou escada).
	C.modelo_cc0(self, "estante", "EstanteLivros", Vector3(0.3, 0.02, -11.02),
		Vector3.ZERO, Vector3(0.92, 0.92, 0.78),
		{"cor": Color(0.92, 0.88, 0.84), "colisao": Vector3(1.3, 2.0, 0.55),
		"fallback_tam": Vector3(1.37, 2.06, 0.58),
		"fallback_cor": Color(0.42, 0.3, 0.19)})
	# Aparador CC0 na parede oeste da sala + mesinha no canto do sofá.
	C.modelo_cc0(self, "armario", "AparadorSala", Vector3(-4.0, 0.02, -8.02),
		Vector3(0, 90, 0), Vector3.ONE,
		# Tint quente: a textura CC0 e branca desgastada e lia
		# granito claro ao lado da TV; tingida le movel de madeira.
		{"cor": Color(0.58, 0.44, 0.33), "colisao": Vector3(1.15, 1.15, 0.6),
		"fallback_tam": Vector3(1.19, 1.18, 0.62),
		"fallback_cor": Color(0.8, 0.76, 0.68)})
	# Mesinha atras do braco leste do sofa, tint madeira: no lugar
	# antigo (-1,45/-9,35, tint quase branco sobre textura rosa)
	# virava o objeto rosa gigante em primeiro plano do print 23:45.
	C.modelo_cc0(self, "mesinha", "MesinhaSofa", Vector3(-1.32, 0.02, -10.18),
		Vector3(0, -12, 0), Vector3.ONE * 0.85,
		{"cor": Color(0.66, 0.50, 0.36), "colisao": Vector3(0.46, 0.46, 0.38),
		"fallback_tam": Vector3(0.55, 0.55, 0.45),
		"fallback_cor": Color(0.5, 0.37, 0.24)})
	C.caixa(self, "LivroMesinha", Vector3(-1.32, 0.495, -10.18),
		Vector3(0.3, 0.045, 0.22), Color(0.24, 0.38, 0.3), false,
		Vector3(0, -24, 0))
	C.caixa(self, "PaginasLivroMesinha", Vector3(-1.315, 0.495, -10.18),
		Vector3(0.285, 0.032, 0.205), Color(0.9, 0.87, 0.78), false,
		Vector3(0, -24, 0))
	var cores_livro: Array[Color] = [Color(0.65, 0.3, 0.25), Color(0.25, 0.42, 0.65), Color(0.3, 0.55, 0.35), Color(0.8, 0.62, 0.3), Color(0.5, 0.35, 0.6), Color(0.75, 0.72, 0.65)]
	for prateleira: int in 3:
		for i: int in 6:
			C.caixa(self, "LivroEstante", Vector3(-0.18 + float(i) * 0.17, 0.36 + float(prateleira) * 0.54, -10.82),
				Vector3(0.09, 0.34, 0.2), cores_livro[(i + prateleira * 2) % 6], false, Vector3(0, 0, float(i % 3) - 1.0))
	# Corredor: tapete, fotos na divisória e porta do banheiro ao fundo.
	C.caixa(self, "TapeteCorredor", Vector3(-0.45, 0.09, -12.6), Vector3(1.0, 0.03, 2.7), Color(0.4, 0.32, 0.42), false, Vector3.ZERO, 0.99, 0.0, 0.0, 0.0, "tecido")
	for i: int in 2:
		var fz: float = -12.1 - float(i) * 1.15
		C.caixa(self, "FotoCorredor", Vector3(-1.06, 1.95, fz), Vector3(0.04, 0.52, 0.42), Color(0.35, 0.24, 0.15), false)
		_plano_imagem(self, "FotoCorredorImg", Vector3(-1.03, 1.95, fz), Vector2(0.33, 0.42),
			Vector3(0, 90, 0), ["retrato", "campo"][i])
	# Folha falsa do banheiro removida (rodada 200): aqui agora é a
	# porta real do corredor sul (PortaCorredorSul, abre de verdade);
	# o banheiro de verdade fica no fim do corredor do anexo.
	# Cozinha: torneira, escorredor, calendário (bocas/forno são do
	# modelo CC0 do fogão).
	# (Torneira e a da cena PiaCozinha; a procedural duplicava
	# uma segunda bica preta/prata sobre a cuba.)
	for i: int in 3:
		C.cilindro(self, "PratoEscorredor", Vector3(3.8, 1.08, -14.62 + float(i) * 0.13), 0.13, 0.13, 0.02, Color(0.88, 0.87, 0.83), false, Vector3(78, 0, 0), 16, 0.35)
	C.caixa(self, "CalendarioCozinha", Vector3(2.7, 1.95, -14.82), Vector3(0.55, 0.75, 0.03), Color(0.9, 0.88, 0.82), false)
	C.texto_3d(self, "DEZEMBRO", Vector3(2.7, 2.18, -14.79), Vector3.ZERO, 56, 0.0016, Color(0.65, 0.18, 0.14), 18.0)
	for i: int in 4:
		C.caixa(self, "LinhaCalendario", Vector3(2.7, 1.92 - float(i) * 0.13, -14.8), Vector3(0.44, 0.045, 0.012), Color(0.55, 0.58, 0.62), false)
	C.cilindro(self, "LixeiraCozinha", Vector3(1.15, 0.26, -14.55), 0.17, 0.14, 0.52, Color(0.44, 0.55, 0.56), true, Vector3.ZERO, 12, 0.6)
	C.cilindro(self, "TampaLixeira", Vector3(1.15, 0.535, -14.55), 0.175, 0.175, 0.035, Color(0.38, 0.48, 0.5), false, Vector3.ZERO, 12, 0.55)
	var pano_prato: Node3D = C.caixa(self, "PanoPrato", Vector3(3.56, 0.56, -11.95), Vector3(0.025, 0.34, 0.22), Color.WHITE, false, Vector3(0, 0, 3))
	C.definir_material(pano_prato,
		Visual.material_superficie("chita", Color.WHITE, 1.4))
	C.caixa(self, "BarraPanoPrato", Vector3(3.545, 0.44, -11.95), Vector3(0.012, 0.05, 0.22), Color(0.68, 0.34, 0.3), false)
	# Quarto: criado-mudo, livros/caderno na escrivaninha, tapete, espelho.
	_depois(C.modelo_cc0(self, "mesinha", "CriadoMudo", Vector3(-1.7, 0.02, -14.45),
		Vector3.ZERO, Vector3(1.0, 1.08, 1.0),
		{"cor": Color(0.9, 0.86, 0.82), "colisao": Vector3(0.52, 0.55, 0.42),
		"fallback_tam": Vector3(0.55, 0.55, 0.45),
		"fallback_cor": Color(0.44, 0.31, 0.2)}))
	# Livro na frente do criado-mudo: o fundo do tampo é do boombox
	# CC0 (Frente BV, em _cc0_novos_bv).
	# Livro no tampo certo de cada era (mesa de cabeceira antes
	# a 0,76m; criado-mudo depois a ~0,60m).
	_antes(C.caixa(self, "LivroCriadoAntes", Vector3(-1.78, 0.785, -14.55), Vector3(0.3, 0.05, 0.22), Color(0.3, 0.42, 0.62), false, Vector3(0, 14, 0)))
	_depois(C.caixa(self, "LivroCriado", Vector3(-1.7, 0.63, -14.32), Vector3(0.3, 0.05, 0.22), Color(0.3, 0.42, 0.62), false, Vector3(0, 14, 0)))
	C.caixa(self, "CadernoEscrivaninha", Vector3(-3.3, 0.79, -12.2), Vector3(0.42, 0.03, 0.3), Color(0.92, 0.9, 0.84), false, Vector3(0, -8, 0))
	C.caixa(self, "LivroEscrivaninha", Vector3(-3.68, 0.82, -12.02), Vector3(0.3, 0.09, 0.22), Color(0.62, 0.3, 0.26), false, Vector3(0, 20, 0))
	C.caixa(self, "TapeteQuarto", Vector3(-2.6, 0.09, -12.3), Vector3(1.7, 0.03, 1.15), Color(0.36, 0.46, 0.54), false, Vector3(0, -2, 0), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(self, "EspelhoQuarto", Vector3(-1.34, 1.75, -11.78), Vector3(0.04, 1.25, 0.62), Color(0.62, 0.72, 0.78), false, Vector3.ZERO, 0.12, 0.6)
	_plano_imagem(self, "PosterQuarto2", Vector3(-1.34, 2.0, -13.7), Vector2(0.8, 1.05),
		Vector3(0, -90, 0), "farol")
	C.caixa(self, "RoupaCadeira", Vector3(-3.3, 0.98, -11.4), Vector3(0.4, 0.05, 0.16), Color(0.24, 0.32, 0.48), false, Vector3(0, 3, 0), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(self, "PernaCalcaCadeira", Vector3(-3.41, 0.72, -11.33), Vector3(0.16, 0.52, 0.035), Color(0.26, 0.35, 0.52), false, Vector3(3, 2, 1), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(self, "PernaCalcaCadeira2", Vector3(-3.2, 0.76, -11.47), Vector3(0.16, 0.44, 0.035), Color(0.22, 0.3, 0.45), false, Vector3(-3, -2, -1), 0.99, 0.0, 0.0, 0.0, "tecido")
	# Porta-retrato da família, caneca e carregador na escrivaninha
	# (o celular do Marley carrega aqui; loot pano apoia a oeste).
	C.caixa(self, "PortaRetrato", Vector3(-2.95, 0.88, -12.42),
		Vector3(0.2, 0.26, 0.025), Color(0.35, 0.24, 0.15), false,
		Vector3(-8, -18, 0))
	_plano_imagem(self, "FotoPortaRetrato", Vector3(-2.935, 0.88, -12.375),
		Vector2(0.16, 0.21), Vector3(-8, -18, 0), "familia")
	C.cilindro(self, "CanecaEscrivaninha", Vector3(-3.05, 0.825, -12.05),
		0.045, 0.04, 0.11, Color(0.72, 0.32, 0.26), false, Vector3.ZERO, 12, 0.4)
	var cabo := C.Malha.new()
	cabo.caixa(Vector3(-3.62, 0.8, -12.48), Vector3(0.07, 0.05, 0.05),
		Color(0.9, 0.9, 0.88))
	cabo.viga(Vector3(-3.62, 0.79, -12.45), Vector3(-3.45, 0.775, -12.3),
		0.008, Color(0.88, 0.88, 0.86), 5)
	cabo.viga(Vector3(-3.45, 0.775, -12.3), Vector3(-3.28, 0.775, -12.38),
		0.008, Color(0.88, 0.88, 0.86), 5)
	var cabo_mi: MeshInstance3D = cabo.fechar("CarregadorEscrivaninha",
		C.material_vertice("generico", 0.6))
	cabo_mi.set_meta("otim_isento", true)
	add_child(cabo_mi)
	# Rodapes de madeira clara em todos os comodos + soleira da porta.
	var cor_rodape := Color(0.78, 0.7, 0.58)
	# Rodape partido nos vaos: inteiro, ele atravessava a porta
	# da frente e a do banheiro como uma regua no chao.
	C.caixa(self, "RodapeSalaE", Vector3(-3.05, 0.13, -7.22), Vector3(2.7, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeSalaD", Vector3(3.15, 0.13, -7.22), Vector3(2.5, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeFundoE", Vector3(-2.65, 0.13, -14.82), Vector3(3.5, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeFundoD", Vector3(2.2, 0.13, -14.82), Vector3(4.4, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeOeste", Vector3(-4.32, 0.13, -11), Vector3(0.05, 0.14, 7.8), cor_rodape, false)
	C.caixa(self, "RodapeLeste", Vector3(4.32, 0.13, -11), Vector3(0.05, 0.14, 7.8), cor_rodape, false)
	C.caixa(self, "RodapeDivisoriaSala", Vector3(2.2, 0.13, -11.27), Vector3(4.4, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeDivisoriaCozinha", Vector3(2.2, 0.13, -11.53), Vector3(4.4, 0.14, 0.05), cor_rodape, false)
	C.caixa(self, "RodapeCorredor", Vector3(-1.06, 0.13, -13.2), Vector3(0.05, 0.14, 3.0), cor_rodape, false)
	C.caixa(self, "RodapeQuarto", Vector3(-1.34, 0.13, -13.4), Vector3(0.05, 0.14, 2.6), cor_rodape, false)
	C.caixa(self, "SoleiraPorta", Vector3(0.1, 0.08, -7.0), Vector3(2.2, 0.05, 0.5), Color(0.55, 0.5, 0.44), false)
	_casa_detalhes_br()


## Detalhes de casa brasileira vivida (frente casa): azulejo da
## cozinha, filtro de barro, garrafa termica, copos americanos,
## banheiro/corredor com batente e toalha, janelas laterais,
## sanca, interruptores e o exterior imediato (caminho, canteiro,
## capacho, numero, grade do portao). Era marcada item a item;
## o que e estrutura vale pras duas eras, o resto so-antes.
func _casa_detalhes_br() -> void:
	# --- Cozinha: faixa de azulejo atras da pia/fogao (parede leste).
	var azulejo: Node3D = C.caixa(self, "AzulejoCozinha",
		Vector3(4.335, 1.27, -13.15), Vector3(0.03, 0.64, 3.3),
		Color.WHITE, false)
	C.definir_material(azulejo, Visual.material_superficie(
		"azulejo", Color.WHITE, 4.1, false, false, 1.0, 0.8))
	# Filtro de barro sobre a pia (antes; depois vira caco no chao).
	var filtro := Node3D.new()
	filtro.name = "FiltroBarro"
	filtro.position = Vector3(3.7, 0.965, -13.86)
	_antes(filtro)
	add_child(filtro)
	C.cilindro(filtro, "BaseFiltro", Vector3(0, 0.09, 0), 0.095, 0.115, 0.18,
		Color(0.68, 0.42, 0.28), false, Vector3.ZERO, 16, 0.92, "ceramica")
	C.cilindro(filtro, "CinturaFiltro", Vector3(0, 0.2, 0), 0.115, 0.095, 0.05,
		Color(0.6, 0.36, 0.23), false, Vector3.ZERO, 16, 0.92, "ceramica")
	C.cilindro(filtro, "CorpoFiltro", Vector3(0, 0.31, 0), 0.1, 0.115, 0.18,
		Color(0.7, 0.44, 0.29), false, Vector3.ZERO, 16, 0.92, "ceramica")
	C.cilindro(filtro, "TampaFiltro", Vector3(0, 0.42, 0), 0.075, 0.105, 0.045,
		Color(0.62, 0.38, 0.24), false, Vector3.ZERO, 16, 0.92, "ceramica")
	C.cilindro(filtro, "TorneirinhaFiltro", Vector3(-0.13, 0.07, 0), 0.016, 0.016, 0.07,
		Color(0.85, 0.82, 0.75), false, Vector3(0, 0, 90), 8, 0.5)
	C.cilindro(filtro, "CopoFiltro", Vector3(-0.2, 0.035, 0.05), 0.032, 0.027, 0.07,
		Color(0.78, 0.86, 0.9, 0.5), false, Vector3.ZERO, 12, 0.15)
	# Garrafa termica + copos americanos na outra ponta da pia.
	var termica := Node3D.new()
	termica.name = "GarrafaTermica"
	termica.position = Vector3(4.14, 0.965, -14.7)
	_antes(termica)
	add_child(termica)
	C.cilindro(termica, "CorpoTermica", Vector3(0, 0.14, 0), 0.055, 0.062, 0.28,
		Color(0.72, 0.3, 0.24), false, Vector3.ZERO, 14, 0.45)
	C.cilindro(termica, "TampaTermica", Vector3(0, 0.3, 0), 0.045, 0.055, 0.06,
		Color(0.88, 0.85, 0.8), false, Vector3.ZERO, 14, 0.5)
	C.cilindro(termica, "FaixaTermica", Vector3(0, 0.2, 0), 0.063, 0.063, 0.035,
		Color(0.9, 0.87, 0.8), false, Vector3.ZERO, 14, 0.5)
	for i_copo: int in 2:
		C.cilindro(termica, "CopoAmericano",
			Vector3(-0.16 - float(i_copo) * 0.11, 0.045, 0.06 - float(i_copo) * 0.13),
			0.034, 0.028, 0.09, Color(0.8, 0.87, 0.9, 0.5), false,
			Vector3.ZERO, 12, 0.15)
	# Piso da cozinha um tom mais frio + soleira na divisoria.
	C.caixa(self, "PisoCozinha", Vector3(2.85, 0.072, -13.25),
		Vector3(3.0, 0.016, 3.4), Color(0.66, 0.64, 0.58), false,
		Vector3.ZERO, 0.5, 0.0, 0.0, 0.0, "ceramica")
	C.caixa(self, "SoleiraCozinha", Vector3(2.85, 0.082, -11.42),
		Vector3(3.0, 0.02, 0.14), Color(0.52, 0.47, 0.4), false)
	# --- Banheiro/corredor: batente, moldura, dobradicas, toalha,
	# chinelos e tapete com faixa (a porta em si ja existia).
	var banheiro := Node3D.new()
	banheiro.name = "DetalhesBanheiro"
	add_child(banheiro)
	for lado_b: float in [-1.0, 1.0]:
		C.caixa(banheiro, "BatenteBanheiro", Vector3(-0.45 + lado_b * 0.46, 1.06, -14.78),
			Vector3(0.09, 2.12, 0.12), Color(0.6, 0.5, 0.38), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(banheiro, "BatenteBanheiroTopo", Vector3(-0.45, 2.14, -14.78),
		Vector3(1.0, 0.09, 0.12), Color(0.6, 0.5, 0.38), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	# Molduras da folha falsa removidas (rodada 200): flutuariam no
	# vão da porta real do corredor sul.
	for hy_b: float in [0.4, 1.7]:
		C.cilindro(banheiro, "DobradicaBanheiro", Vector3(-0.85, hy_b, -14.74),
			0.018, 0.018, 0.12, Color(0.52, 0.5, 0.44), false, Vector3.ZERO, 8, 0.4)
	C.caixa(banheiro, "SoleiraBanheiro", Vector3(-0.45, 0.075, -14.72),
		Vector3(0.92, 0.03, 0.2), Color(0.55, 0.5, 0.44), false)
	# Toalha de rosto no gancho ao lado da porta (so-antes limpa).
	var toalha := Node3D.new()
	toalha.name = "ToalhaBanheiro"
	toalha.position = Vector3(0.28, 0, -14.8)
	_antes(toalha)
	add_child(toalha)
	C.cilindro(toalha, "GanchoToalha", Vector3(0, 1.62, 0.05), 0.014, 0.014, 0.1,
		Color(0.62, 0.6, 0.55), false, Vector3(90, 0, 0), 8, 0.4)
	C.caixa(toalha, "ToalhaRosto", Vector3(0, 1.28, 0.07), Vector3(0.34, 0.62, 0.035),
		Color(0.42, 0.58, 0.62), false, Vector3(2, 0, 1), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(toalha, "BarraToalha", Vector3(0, 1.02, 0.09), Vector3(0.34, 0.06, 0.012),
		Color(0.88, 0.85, 0.76), false, Vector3(2, 0, 1))
	# Par de chinelos na porta do banheiro + faixa do tapete.
	for lado_ch: float in [-1.0, 1.0]:
		C.caixa(banheiro, "ChineloBanheiro", Vector3(-0.45 + lado_ch * 0.13, 0.085, -14.42),
			Vector3(0.11, 0.03, 0.29), Color(0.25, 0.42, 0.62), false,
			Vector3(0, lado_ch * 7.0, 0), 0.9)
		C.caixa(banheiro, "TiraChinelo", Vector3(-0.45 + lado_ch * 0.13, 0.11, -14.47),
			Vector3(0.09, 0.025, 0.05), Color(0.85, 0.83, 0.78), false,
			Vector3(0, lado_ch * 7.0, 0), 0.9)
	for lado_f: float in [-1.0, 1.0]:
		C.caixa(banheiro, "FaixaTapeteCorredor", Vector3(-0.45 + lado_f * 0.4, 0.108, -12.6),
			Vector3(0.07, 0.008, 2.55), Color(0.62, 0.46, 0.34), false)
	# --- Janelas laterais basculantes: cozinha (leste) e quarto
	# (oeste). Antes vidro quente com grade; depois escura quebrada.
	_janela_lateral(Vector3(4.34, 2.0, -11.95), -90.0)
	_janela_lateral(Vector3(-4.34, 2.05, -13.1), 90.0)
	# --- Sanca do forro (so-antes, junto do forro) na sala/quarto.
	var sanca := Node3D.new()
	sanca.name = "SancaForro"
	_antes(sanca)
	add_child(sanca)
	var cor_sanca := Color(0.84, 0.8, 0.72)
	C.caixa(sanca, "SancaFrente", Vector3(0, 2.94, -7.28), Vector3(8.7, 0.12, 0.14), cor_sanca, false)
	C.caixa(sanca, "SancaFundo", Vector3(0, 2.94, -14.72), Vector3(8.7, 0.12, 0.14), cor_sanca, false)
	C.caixa(sanca, "SancaOeste", Vector3(-4.28, 2.94, -11), Vector3(0.14, 0.12, 7.6), cor_sanca, false)
	C.caixa(sanca, "SancaLeste", Vector3(4.28, 2.94, -11), Vector3(0.14, 0.12, 7.6), cor_sanca, false)
	# --- Interruptores e tomadas (malha unica, duas eras).
	var eletrica := C.Malha.new()
	var cor_placa := Color(0.9, 0.88, 0.82)
	# O interruptor da sala (-0,28/-7,2) fica na parede so-antes:
	# mora na malha antes de _casa_vida_50b, senao flutua no vao depois.
	for pos_int: Vector3 in [Vector3(-1.05, 1.25, -10.05),
			Vector3(0.25, 1.25, -11.26), Vector3(0.08, 1.25, -14.8)]:
		eletrica.caixa(pos_int, Vector3(0.09, 0.13, 0.025), cor_placa)
		eletrica.caixa(pos_int + Vector3(0, 0, 0.016), Vector3(0.035, 0.055, 0.012),
			Color(0.75, 0.72, 0.66))
	for pos_tom: Vector3 in [Vector3(-4.33, 0.35, -8.6), Vector3(4.33, 0.35, -12.2),
			Vector3(-1.32, 0.35, -12.9), Vector3(1.2, 0.35, -11.26)]:
		var giro_tom: Basis = Basis(Vector3.UP, PI * 0.5) \
			if absf(pos_tom.x) > 4.0 or pos_tom.x < -1.0 else Basis.IDENTITY
		eletrica.caixa(pos_tom, Vector3(0.09, 0.13, 0.025), cor_placa, giro_tom)
	var eletrica_mi: MeshInstance3D = eletrica.fechar("InterruptoresTomadas",
		C.material_vertice("generico", 0.55))
	eletrica_mi.set_meta("otim_isento", true)
	add_child(eletrica_mi)
	# --- Quarto: tenis sob a cama + cabideiro atras da porta.
	var quarto_extra := Node3D.new()
	quarto_extra.name = "DetalhesQuarto"
	_antes(quarto_extra)
	add_child(quarto_extra)
	for lado_t: float in [-1.0, 1.0]:
		C.caixa(quarto_extra, "TenisQuarto", Vector3(-2.72 + lado_t * 0.14, 0.11, -12.78),
			Vector3(0.12, 0.09, 0.31), Color(0.78, 0.76, 0.72), false,
			Vector3(0, lado_t * 10.0, 0), 0.9)
		C.caixa(quarto_extra, "SolaTenis", Vector3(-2.72 + lado_t * 0.14, 0.075, -12.78),
			Vector3(0.13, 0.03, 0.32), Color(0.85, 0.3, 0.22), false,
			Vector3(0, lado_t * 10.0, 0), 0.9)
		C.caixa(quarto_extra, "CadarcoTenis", Vector3(-2.72 + lado_t * 0.14, 0.16, -12.82),
			Vector3(0.08, 0.02, 0.14), Color(0.9, 0.88, 0.84), false,
			Vector3(0, lado_t * 10.0, 0), 0.95)
	for i_gancho: int in 3:
		C.cilindro(quarto_extra, "GanchoCabideiro",
			Vector3(-1.3, 1.78, -12.5 + float(i_gancho) * 0.34),
			0.013, 0.013, 0.09, Color(0.55, 0.42, 0.28), false,
			Vector3(0, 0, 90), 8, 0.5)
	C.caixa(quarto_extra, "CamisaCabideiro", Vector3(-1.34, 1.38, -12.16),
		Vector3(0.04, 0.72, 0.44), Color(0.55, 0.62, 0.55), false,
		Vector3(0, 0, 2), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(quarto_extra, "BoneCabideiro", Vector3(-1.36, 1.74, -12.84),
		Vector3(0.05, 0.09, 0.24), Color(0.2, 0.28, 0.45), false,
		Vector3(0, 0, -4), 0.95)
	_exterior_imediato()


## Janela basculante lateral com grade: par antes/depois no mesmo
## lugar (vidro quente x vao escuro com caco).
func _janela_lateral(centro: Vector3, giro_y: float) -> void:
	for antes_j: bool in [true, false]:
		var raiz := Node3D.new()
		raiz.name = "JanelaLateralAntes" if antes_j else "JanelaLateralDepois"
		raiz.position = centro
		raiz.rotation_degrees.y = giro_y
		if antes_j:
			_antes(raiz)
		else:
			_depois(raiz)
		add_child(raiz)
		var cor_moldura := Color(0.8, 0.77, 0.7) if antes_j else Color(0.55, 0.52, 0.47)
		for lado_j: float in [-1.0, 1.0]:
			C.caixa(raiz, "MolduraJanelaLateral", Vector3(lado_j * 0.48, 0, 0),
				Vector3(0.07, 0.86, 0.1), cor_moldura, false)
			C.caixa(raiz, "MolduraJanelaLateral", Vector3(0, lado_j * 0.43, 0),
				Vector3(1.03, 0.07, 0.1), cor_moldura, false)
		C.caixa(raiz, "PeitorilJanelaLateral", Vector3(0, -0.5, 0.06),
			Vector3(1.16, 0.06, 0.24), cor_moldura, false)
		if antes_j:
			C.caixa(raiz, "VidroJanelaLateral", Vector3(0, 0, -0.01),
				Vector3(0.9, 0.8, 0.03), Color(1.0, 0.82, 0.55, 0.5), false,
				Vector3.ZERO, 0.15, 0.3, 0.32)
			for i_lam: int in 4:
				C.caixa(raiz, "LamelaBasculante", Vector3(0, -0.3 + float(i_lam) * 0.2, 0.03),
					Vector3(0.88, 0.1, 0.015), Color(0.88, 0.84, 0.72, 0.42), false,
					Vector3(38, 0, 0), 0.3)
		else:
			C.caixa(raiz, "VaoJanelaLateral", Vector3(0, 0, -0.02),
				Vector3(0.9, 0.8, 0.03), Color(0.08, 0.08, 0.09), false)
			C.caixa(raiz, "CacoJanelaLateral", Vector3(-0.24, -0.28, 0.01),
				Vector3(0.4, 0.24, 0.015), Color(0.5, 0.62, 0.66, 0.5), false,
				Vector3(0, 0, 18), 0.15, 0.3)
		for i_grade: int in 5:
			C.cilindro(raiz, "GradeJanelaLateral",
				Vector3(-0.36 + float(i_grade) * 0.18, 0, 0.07),
				0.011, 0.011, 0.84, Color(0.22, 0.23, 0.25), false,
				Vector3.ZERO, 6, 0.5)


## Exterior imediato da casa: caminho de cimento porta->portao,
## canteiros com plantas de quintal, capacho, numero da casa,
## luminaria da varanda e grade de verdade no portao (antes).
func _exterior_imediato() -> void:
	var ext := Node3D.new()
	ext.name = "ExteriorImediato"
	add_child(ext)
	# Caminho de cimento com juntas (duas eras; depois so sujo).
	C.caixa(ext, "CaminhoQuintal", Vector3(-0.35, 0.045, -4.95),
		Vector3(1.5, 0.09, 4.3), Color(0.62, 0.59, 0.53), true,
		Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "calcada")
	for i_junta: int in 5:
		C.caixa(ext, "JuntaCaminho", Vector3(-0.35, 0.095, -6.7 + float(i_junta) * 0.88),
			Vector3(1.5, 0.012, 0.045), Color(0.42, 0.4, 0.36), false)
	# Capacho + chinelos na porta (antes).
	var porta_ext := Node3D.new()
	porta_ext.name = "PortaExteriorAntes"
	_antes(porta_ext)
	add_child(porta_ext)
	C.caixa(porta_ext, "Capacho", Vector3(-1.08, 0.1, -6.55),
		Vector3(0.95, 0.03, 0.55), Color(0.45, 0.36, 0.26), false,
		Vector3(0, 2, 0), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(porta_ext, "FaixaCapacho", Vector3(-1.08, 0.118, -6.55),
		Vector3(0.8, 0.008, 0.1), Color(0.68, 0.34, 0.26), false, Vector3(0, 2, 0))
	for lado_ch2: float in [-1.0, 1.0]:
		C.caixa(porta_ext, "ChineloPorta", Vector3(-0.35 + lado_ch2 * 0.13, 0.105, -6.5),
			Vector3(0.11, 0.03, 0.29), Color(0.3, 0.5, 0.35), false,
			Vector3(0, lado_ch2 * -9.0, 0), 0.9)
	# Numero da casa + luminaria da varanda (fixture da luz que ja
	# existia solta) na parede da frente.
	C.caixa(porta_ext, "PlacaNumero", Vector3(-0.18, 2.05, -6.82),
		Vector3(0.34, 0.24, 0.03), Color(0.16, 0.3, 0.5), false, Vector3.ZERO, 0.4, 0.2)
	C.texto_3d(porta_ext, "214", Vector3(-0.18, 2.05, -6.79), Vector3.ZERO,
		72, 0.0022, Color(0.95, 0.93, 0.88), 20.0)
	C.caixa(porta_ext, "SuporteLuminariaVaranda", Vector3(-0.95, 2.52, -6.78),
		Vector3(0.08, 0.16, 0.08), Color(0.2, 0.2, 0.22), false, Vector3.ZERO, 0.5, 0.5)
	C.cilindro(porta_ext, "CupulaVaranda", Vector3(-0.95, 2.44, -6.68),
		0.05, 0.13, 0.12, Color(0.25, 0.35, 0.32), false, Vector3.ZERO, 14, 0.5)
	C.esfera(porta_ext, "LampadaVaranda", Vector3(-0.95, 2.36, -6.68), 0.045,
		Color(1.0, 0.85, 0.6), Vector3.ONE, false, 0.4)
	C.definir_material(porta_ext.get_child(porta_ext.get_child_count() - 1),
		C.material(Color(1.0, 0.85, 0.6), 0.4, 0.0, 1.4))
	# Canteiros laterais com espada-de-sao-jorge e comigo-ninguem-
	# pode (antes verdes; depois secas no mesmo canteiro).
	for lado_cant: float in [-1.0, 1.0]:
		var cx: float = -0.35 + lado_cant * 2.35
		C.caixa(ext, "CanteiroQuintal", Vector3(cx, 0.14, -5.1),
			Vector3(2.6, 0.28, 3.4), Color(0.42, 0.34, 0.26), true,
			Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
		C.caixa(ext, "MuretaCanteiro", Vector3(cx - lado_cant * 1.32, 0.18, -5.1),
			Vector3(0.12, 0.36, 3.4), Color(0.6, 0.53, 0.44), true,
			Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
		for i_planta: int in 7:
			var px: float = cx + sin(float(i_planta) * 2.7 + lado_cant) * 0.95
			var pz: float = -6.35 + float(i_planta) * 0.42
			for antes_p: bool in [true, false]:
				var planta := Node3D.new()
				planta.name = "PlantaCanteiroAntes" if antes_p else "PlantaCanteiroDepois"
				planta.position = Vector3(px, 0.28, pz)
				if antes_p:
					_antes(planta)
				else:
					_depois(planta)
				add_child(planta)
				var cor_folha := Color(0.2, 0.42, 0.24) if antes_p else Color(0.45, 0.42, 0.28)
				if i_planta % 2 == 0:
					# Espada-de-sao-jorge: laminas verticais.
					for i_lam2: int in 5:
						var ang_l: float = float(i_lam2) * TAU / 5.0
						C.caixa(planta, "EspadaSaoJorge",
							Vector3(cos(ang_l) * 0.07, 0.3, sin(ang_l) * 0.07),
							Vector3(0.045, 0.62, 0.012),
							cor_folha.lightened(0.08 * float(i_lam2 % 2)), false,
							Vector3(sin(ang_l) * 9.0, -rad_to_deg(ang_l), cos(ang_l) * 9.0),
							0.95, 0.0, 0.0, 0.0, "folhagem")
				else:
					# Comigo-ninguem-pode: folhas largas em leque.
					for i_folha: int in 5:
						var ang_f: float = float(i_folha) * TAU / 5.0 + 0.4
						var folha_comigo: Node3D = C.esfera(planta, "FolhaComigo",
							Vector3(cos(ang_f) * 0.14, 0.36 + 0.06 * float(i_folha % 2), sin(ang_f) * 0.14),
							0.13, cor_folha.lightened(0.06 * float(i_folha % 3)),
							Vector3(1.15, 0.22, 0.62), false, 0.95, "folhagem")
						folha_comigo.rotation_degrees = Vector3(
							sin(ang_f) * 26.0, -rad_to_deg(ang_f), cos(ang_f) * 26.0)
					C.cilindro(planta, "CauleComigo", Vector3(0, 0.16, 0),
						0.025, 0.035, 0.34, cor_folha.darkened(0.25), false,
						Vector3.ZERO, 8, 0.95)
	# Grade do portao (antes): barras de verdade no lugar da placa
	# translucida que lia vidro fumê no muro.
	var portao := Node3D.new()
	portao.name = "PortaoGradeAntes"
	_antes(portao)
	add_child(portao)
	var grade := C.Malha.new()
	var cor_grade := Color(0.18, 0.19, 0.21)
	for i_barra: int in 13:
		var bx: float = -0.72 + float(i_barra) * 0.145
		grade.viga(Vector3(bx, 0.12, -2.9), Vector3(bx, 1.42, -2.9), 0.014, cor_grade, 5)
	for hy_g: float in [0.22, 0.82, 1.38]:
		grade.viga(Vector3(-0.75, hy_g, -2.9), Vector3(1.02, hy_g, -2.9), 0.02, cor_grade, 5)
	var grade_mi: MeshInstance3D = grade.fechar("GradePortao",
		C.material_vertice("metal_pintado", 0.5, 0.4))
	grade_mi.set_meta("otim_isento", true)
	portao.add_child(grade_mi)
	C.caixa(portao, "TrincoPortao", Vector3(0.92, 0.95, -2.84),
		Vector3(0.16, 0.05, 0.05), Color(0.55, 0.52, 0.45), false, Vector3.ZERO, 0.4, 0.6)
	_colisao_antes("ColisaoPortaoAntes", Vector3(0.15, 0.75, -2.9),
		Vector3(1.8, 1.5, 0.12))
	# Torneira do quintal + balde (area de servico, duas eras).
	C.cilindro(ext, "TorneiraQuintal", Vector3(-4.28, 0.75, -5.2),
		0.025, 0.025, 0.5, Color(0.6, 0.62, 0.64), false, Vector3.ZERO, 8, 0.4)
	C.cilindro(ext, "BicaQuintal", Vector3(-4.12, 0.98, -5.2),
		0.02, 0.02, 0.34, Color(0.6, 0.62, 0.64), false, Vector3(0, 0, 90), 8, 0.4)
	C.cilindro(ext, "BaldeQuintal", Vector3(-3.95, 0.17, -5.2),
		0.17, 0.13, 0.34, Color(0.3, 0.45, 0.6), true, Vector3.ZERO, 14, 0.6)


## Muros baixos de frente das casas (z=-2,9) com portões: a porta de
## madeira fica encostada no muro da vizinha, não flutuando na calçada.
func _muros_frente() -> void:
	# Muro+grade da casa do Marley (as vizinhas tem o conjunto integrado
	# no modelo_casa_sergipana). Vao do portao x -0,75..1,05 preservado.
	var cor_muro: Color = Color(0.66, 0.58, 0.48)
	var malha_muro := C.Malha.new()
	for trecho: Array in [[-4.6, -0.75], [1.05, 4.6]]:
		var x0: float = trecho[0]
		var x1: float = trecho[1]
		malha_muro.caixa(Vector3((x0 + x1) * 0.5, 0.52, -2.9),
			Vector3(x1 - x0, 1.04, 0.18), cor_muro)
		malha_muro.caixa(Vector3((x0 + x1) * 0.5, 1.08, -2.9),
			Vector3(x1 - x0, 0.09, 0.26), cor_muro.darkened(0.18))
		malha_muro.viga(Vector3(x0, 1.52, -2.9), Vector3(x1, 1.52, -2.9),
			0.022, Color(0.16, 0.17, 0.19), 4)
		var n_barras: int = maxi(2, int((x1 - x0) / 0.15))
		for b_m: int in n_barras + 1:
			var bx_m: float = x0 + (x1 - x0) * float(b_m) / float(n_barras)
			malha_muro.viga(Vector3(bx_m, 1.1, -2.9), Vector3(bx_m, 1.52, -2.9),
				0.013, Color(0.16, 0.17, 0.19), 4)
		_colisao_caixa("MuroFrente", Vector3((x0 + x1) * 0.5, 0.75, -2.9),
			Vector3(x1 - x0, 1.5, 0.2), Vector3.ZERO)
	for lado_p: float in [-1.0, 1.0]:
		var px_p: float = 0.15 + lado_p * 1.07
		malha_muro.caixa(Vector3(px_p, 0.85, -2.9), Vector3(0.34, 1.7, 0.34),
			cor_muro.darkened(0.1))
		malha_muro.caixa(Vector3(px_p, 1.76, -2.9), Vector3(0.46, 0.12, 0.46),
			cor_muro.darkened(0.22))
	var muro_mi: MeshInstance3D = malha_muro.fechar("MuroFrenteMarley",
		C.material_vertice("reboco", 0.94))
	muro_mi.set_meta("otim_isento", true)
	muro_mi.visibility_range_end = 95.0
	muro_mi.visibility_range_end_margin = 8.0
	add_child(muro_mi)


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
	C.placa(self, String(C.NOMES["ponto_onibus"]), Vector3(1.4, 2.65, 11.0), 180.0, 72, Color(0.95, 0.93, 0.88), Color(0.14, 0.32, 0.55))
	# Faixas de pedestre (frente do mercado e da escola) em MultiMesh.
	var malha_listra := BoxMesh.new()
	malha_listra.size = Vector3(0.55, 0.02, 6.8)
	var listras: Array = []
	for i: int in 5:
		listras.append(Transform3D(Basis.IDENTITY, Vector3(36.6 + float(i) * 1.2, 0.035, 6.0)))
		listras.append(Transform3D(Basis.IDENTITY, Vector3(-9.4 + float(i) * 1.2, 0.035, 6.0)))
	C.multimesh(self, "FaixasPedestre", malha_listra, Color.WHITE, listras, 65.0, "", [], Visual.material_superficie("faixa_pintura", Color(0.92, 0.9, 0.84), 1.6))
	# Bueiros com tampa ranhurada + bocas de lobo na sarjeta, lombada,
	# meio-fio amarelo (visual, sem travar o passo). Fundido: 1 draw.
	var malha_bueiro := C.Malha.new()
	for pos_bueiro: Vector3 in [Vector3(-9, 0.03, 3.2), Vector3(9, 0.03, 8.8), Vector3(24, 0.03, 3.0), Vector3(44, 0.03, 8.6), Vector3(57.2, 0.03, -8.0), Vector3(60.8, 0.03, 14.0)]:
		malha_bueiro.cilindro(pos_bueiro, 0.42, 0.44, 0.045, Color(0.26, 0.26, 0.28), 14)
		malha_bueiro.anel(pos_bueiro + Vector3(0, 0.028, 0), 0.3, 0.4,
			Color(0.34, 0.34, 0.36), 14, 0.0)
		for ranhura: int in 5:
			malha_bueiro.caixa(pos_bueiro + Vector3(-0.24 + float(ranhura) * 0.12, 0.03, 0),
				Vector3(0.05, 0.012, 0.52), Color(0.12, 0.12, 0.13))
	for pos_boca: Vector3 in [Vector3(-14, 0, 2.0), Vector3(18, 0, 2.0), Vector3(33, 0, 10.0), Vector3(52, 0, 2.0)]:
		# boca de lobo: abertura escura sob o meio-fio + grade de barras
		malha_bueiro.caixa(pos_boca + Vector3(0, 0.16, 0), Vector3(1.1, 0.3, 0.3),
			Color(0.05, 0.05, 0.06))
		for barra_b: int in 6:
			malha_bueiro.viga(pos_boca + Vector3(-0.45 + float(barra_b) * 0.18, 0.03, -0.12),
				pos_boca + Vector3(-0.45 + float(barra_b) * 0.18, 0.3, -0.12),
				0.018, Color(0.3, 0.3, 0.32), 4)
	var bueiro_mi: MeshInstance3D = malha_bueiro.fechar("BueirosRua",
		C.material_vertice("metal_ferrugem", 0.6, 0.5), false)
	bueiro_mi.set_meta("otim_isento", true)
	bueiro_mi.visibility_range_end = 55.0
	bueiro_mi.visibility_range_end_margin = 6.0
	add_child(bueiro_mi)
	# Piso tatil amarelo (pontos) no ponto de onibus e travessias +
	# rampas de acessibilidade nas esquinas das faixas.
	var malha_tatil := C.Malha.new()
	for centro_tatil: Vector3 in [Vector3(-1.5, 0.13, 10.9), Vector3(39, 0.13, 1.5),
			Vector3(-7, 0.13, 1.5), Vector3(39, 0.13, 10.5)]:
		malha_tatil.caixa(centro_tatil, Vector3(2.4, 0.025, 0.4),
			Color(0.82, 0.62, 0.14))
		for px_t: int in 6:
			for pz_t: int in 2:
				malha_tatil.cilindro(centro_tatil + Vector3(
					-0.9 + float(px_t) * 0.36, 0.025, -0.1 + float(pz_t) * 0.2),
					0.035, 0.045, 0.03, Color(0.88, 0.68, 0.18), 6)
	var tatil_mi: MeshInstance3D = malha_tatil.fechar("PisoTatil",
		C.material_vertice("generico", 0.85), false)
	tatil_mi.set_meta("otim_isento", true)
	tatil_mi.visibility_range_end = 48.0
	tatil_mi.visibility_range_end_margin = 6.0
	add_child(tatil_mi)
	for pos_rampa: Array in [[Vector3(39, 0, 1.7), 0.0], [Vector3(-7, 0, 1.7), 0.0],
			[Vector3(39, 0, 10.3), 180.0]]:
		C.rampa(self, "RampaEsquina", pos_rampa[0], 1.6, 0.85, 0.14,
			Color(0.54, 0.52, 0.48), float(pos_rampa[1]))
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
	C.placa(self, String(C.NOMES["beco_sul"]), Vector3(29.9, 2.85, -16.1), 0.0, 60)
	C.cilindro(self, "PostePlacaCanal", Vector3(28.6, 1.3, -20.3), 0.045, 0.045, 2.6, Color(0.4, 0.42, 0.45), true, Vector3(0, 0, 4), 8, 0.5)
	C.placa(self, String(C.NOMES["perigo_canal_5"]), Vector3(28.6, 2.45, -20.3), 0.0, 56, Color(0.95, 0.9, 0.8), Color(0.62, 0.16, 0.12))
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
	# Frente AR — bolsao NE da praca do farol: os aterros norte/leste
	# recuam so no trecho da praca (faces z=40,4 / x=70,4) com degraus
	# de escombro fechando os cantos. Antes as faces z=37,4/x=67,4
	# cortavam a praca: suprimentos/foto dentro do aterro norte e a
	# estrutura cooperativa aberta dentro do aterro leste. O bolsao
	# continua fechado por geometria fisica — sem fuga do mapa.
	C.caixa(self, "AterroLimiteNorte", Vector3(1, 0, 38.6), Vector3(86, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroPracaNorte", Vector3(57.4, 0, 41.6), Vector3(30.8, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroDegrauNoroeste", Vector3(43.2, 0, 40.1), Vector3(2.4, 5.0, 5.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteSul", Vector3(14, 0, -40.6), Vector3(112, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteOeste", Vector3(-40.6, 0, -1), Vector3(2.4, 5.0, 82), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroLimiteLeste", Vector3(68.6, 0, -9), Vector3(2.4, 5.0, 66), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroPracaLeste", Vector3(71.6, 0, 32.4), Vector3(2.4, 5.0, 20.8), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	C.caixa(self, "AterroDegrauSudeste", Vector3(70.1, 0, 23.2), Vector3(5.4, 5.0, 2.4), terra, true, Vector3.ZERO, 0.98, 0.0, 0.0, 0.0, "terra")
	# Topo irregular de entulho pra não ler como parede lisa.
	for i: int in 14:
		var bx: float = -36.0 + float(i) * 7.6
		var z_topo: float = 41.6 if bx > 44.0 else 38.6
		C.caixa(self, "EntulhoAterro", Vector3(bx, 2.75, z_topo), Vector3(3.4, 1.1, 2.0), terra.darkened(0.14), false, Vector3(0, float(i) * 23.0, 3))
		C.caixa(self, "EntulhoAterro", Vector3(bx + 3.0, 2.75, -40.6), Vector3(3.4, 1.1, 2.0), terra.darkened(0.1), false, Vector3(0, float(i) * 31.0, -3))


## Versões quebradas/queimadas dos objetos da casa e do quintal (depois):
## mesmos lugares dos íntegros do prólogo, coerência entre as eras.
func _era_depois_props() -> void:
	var raiz := Node3D.new()
	raiz.name = "CasaDepoisProps"
	add_child(raiz)
	_depois(raiz)
	# Luz de preenchimento interior (Mobile): rebote frio da abertura da sala
	# e rebote quente fraco da cozinha. Sem sombras e com alcance curto,
	# para recuperar leitura de rosto/roupa sem iluminar a rua nem pesar no iPhone.
	_luz_omni(Vector3(-0.75, 2.35, -8.45), Color(0.62, 0.74, 0.92),
		0.22, 5.4, 1.35, 2, "ReboteFrioSala")
	_luz_omni(Vector3(2.65, 2.05, -13.05), Color(1.0, 0.76, 0.58),
		0.14, 4.2, 1.45, 2, "ReboteQuenteCozinha")
	# Fuligem no teto/parede da cozinha e rachaduras na sala.
	for mancha: Array in [[Vector3(3.6, 2.78, -12.6), Vector3(1.7, 0.34, 1.6), 0.34],
			[Vector3(3.1, 2.82, -13.9), Vector3(1.4, 0.26, 1.3), 0.26],
			[Vector3(4.32, 2.15, -12.3), Vector3(0.04, 1.15, 1.3), 0.3],
			[Vector3(4.32, 1.55, -13.4), Vector3(0.04, 0.8, 1.0), 0.2]]:
		C.caixa(raiz, "FuligemCozinha", mancha[0], mancha[1],
			Color(0.06, 0.06, 0.06, float(mancha[2])), false)
	for i: int in 3:
		C.caixa(raiz, "RachaduraParede", Vector3(-2.4 + float(i) * 0.5, 2.2 - float(i) * 0.42, -7.18),
			Vector3(0.05, 0.85, 0.03), Color(0.16, 0.14, 0.12), false, Vector3(0, 0, 18.0 - float(i) * 14.0))
	# Quadro da família caído no chão da sala, vidro estilhaçado.
	C.caixa(raiz, "QuadroCaido", Vector3(1.55, 0.12, -10.55), Vector3(1.15, 0.06, 0.85), Color(0.3, 0.2, 0.13), false, Vector3(4, 24, 0))
	_plano_imagem(raiz, "FotoQuadroCaido", Vector3(1.55, 0.16, -10.55), Vector2(1.0, 0.7),
		Vector3(-90, 0, 24), "", Visual.material_imagem(Visual.textura_quadro("familia"), 0.02, 0.7))
	for i: int in 5:
		C.caixa(raiz, "CacoVidro", Vector3(1.1 + float(i) * 0.24, 0.1, -10.05 + float(i % 2) * 0.3),
			Vector3(0.16, 0.015, 0.11), Color(0.6, 0.72, 0.78, 0.5), false, Vector3(0, float(i) * 37.0, 0), 0.15, 0.3)
	# Pratos quebrados no piso a oeste da mesa (as cadeiras torta/
	# caída são os modelos CC0; a caixa "tombada" duplicava as duas
	# e os pratos ficavam embaixo da geladeira caída).
	for i: int in 4:
		C.cilindro(raiz, "PratoQuebrado", Vector3(1.72 + float(i) * 0.3, 0.1, -13.25 + float(i % 2) * 0.3),
			0.11, 0.09, 0.02, Color(0.82, 0.8, 0.75), false, Vector3(6, 0, float(i) * 9.0), 10, 0.4)
	# Cortina queimada (metade preta) e planta murcha no vaso.
	C.caixa(raiz, "CortinaQueimada", Vector3(-3.1, 1.55, -7.2), Vector3(1.15, 0.95, 0.05), Color(0.1, 0.09, 0.08), false, Vector3(0, 0, 5), 0.99)
	C.esfera(raiz, "PlantaMurcha", Vector3(0.9, 0.68, -7.7), 0.34, Color(0.32, 0.28, 0.16), Vector3(1.05, 0.55, 1.05), false, 0.99)
	# Almofada do sofa no chao, cobertor arrastado e porta da geladeira
	# arrancada: o depois continua sendo a mesma casa.
	var almofada_caida: Node3D = C.esfera(raiz, "AlmofadaCaida", Vector3(-1.72, 0.16, -8.62), 0.27,
		Color(0.6, 0.42, 0.28), Vector3(1.0, 0.5, 0.9), false, 0.99, "tecido", 12)
	almofada_caida.rotation_degrees = Vector3(18, 40, 8)
	C.caixa(raiz, "CobertorChao", Vector3(-2.45, 0.12, -13.15), Vector3(0.95, 0.09, 0.8), Color(0.28, 0.4, 0.54), false, Vector3(3, 28, -2), 0.99, 0.0, 0.0, 0.0, "tecido")
	C.caixa(raiz, "PortaGeladeiraCaida", Vector3(1.82, 0.13, -12.78), Vector3(0.62, 0.06, 0.95), Color(0.8, 0.8, 0.77), false, Vector3(4, -32, 0), 0.45, 0.2)
	C.caixa(raiz, "PortaGuardaAberta", Vector3(-3.5, 1.02, -10.72), Vector3(0.04, 1.9, 0.72), Color(0.44, 0.31, 0.2), false, Vector3(0, 52, 3), 0.88, 0.0, 0.0, 0.0, "madeira")
	# Rack da TV quebrado onde a TV caiu.
	C.caixa(raiz, "RackQuebrado", Vector3(-2.72, 0.22, -7.95), Vector3(1.65, 0.42, 0.44), Color(0.34, 0.24, 0.16), true, Vector3(3, -7, 5), 0.9, 0.0, 0.0, 0.45)
	# Jornal queimado na mesa (o íntegro é do prólogo).
	C.caixa(raiz, "JornalQueimado", Vector3(2.72, 0.79, -13.68), Vector3(0.55, 0.02, 0.4), Color(0.14, 0.12, 0.1), false, Vector3(0, -14, 2))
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
	# Poeira assentada nos tampos (depois): filme fino translúcido
	# sobre mesinha, criado-mudo, escrivaninha, estante e armário —
	# sem colisão e sem cobrir os pertences/loot que apoiam neles.
	var poeira_malha := C.Malha.new()
	for poeira_tampo: Array in [
			[Vector3(-1.45, 0.545, -9.35), Vector3(0.52, 0.012, 0.42)],
			[Vector3(-1.7, 0.62, -14.45), Vector3(0.5, 0.012, 0.4)],
			[Vector3(-3.55, 0.775, -12.42), Vector3(0.7, 0.012, 0.4)],
			[Vector3(4.08, 1.925, -8.35), Vector3(0.42, 0.012, 1.2)],
			[Vector3(4.05, 2.53, -13.78), Vector3(0.5, 0.012, 1.8)],
			[Vector3(3.95, 0.97, -13.82), Vector3(0.7, 0.012, 0.18)]]:
		poeira_malha.caixa(poeira_tampo[0], poeira_tampo[1],
			Color(0.72, 0.68, 0.6, 0.42))
	var mat_poeira: StandardMaterial3D = C.material_vertice(
		"generico", 0.98).duplicate() as StandardMaterial3D
	mat_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var poeira_mi: MeshInstance3D = poeira_malha.fechar("PoeiraTampos", mat_poeira)
	poeira_mi.set_meta("otim_isento", true)
	poeira_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(poeira_mi)
	# Detalhe depois numa Malha só (1 draw): vidro do relógio
	# rachado (mesmo 19h07 do antes), antenas da TV, gaveta do
	# guarda-roupa e porta do quarto arrancada.
	var detalhe_depois := C.Malha.new()
	for i: int in 4:
		var ang_r: float = 0.6 + float(i) * 1.35
		var dir_r := Vector3(0, cos(ang_r), sin(ang_r))
		detalhe_depois.viga(Vector3(4.235, 2.25, -9.0),
			Vector3(4.235, 2.25, -9.0) + dir_r * 0.2, 0.004,
			Color(0.85, 0.88, 0.9), 4)
	# Antenas tortas da TV de tubo caída.
	detalhe_depois.viga(Vector3(-2.72, 0.82, -7.8), Vector3(-3.15, 1.45, -7.62),
		0.008, Color(0.62, 0.64, 0.66), 5)
	detalhe_depois.viga(Vector3(-3.15, 1.45, -7.62), Vector3(-3.02, 1.62, -7.55),
		0.007, Color(0.62, 0.64, 0.66), 5)
	detalhe_depois.viga(Vector3(-2.72, 0.82, -7.8), Vector3(-2.3, 1.38, -7.95),
		0.008, Color(0.58, 0.6, 0.62), 5)
	# Travesseiro sujo no pé da cama de ferro (os limpos são do antes).
	var travesseiro_sujo: Node3D = C.esfera(raiz, "TravesseiroSujo",
		Vector3(-3.85, 0.68, -13.05), 0.28, Color(0.62, 0.58, 0.5),
		Vector3(1.05, 0.42, 0.75), false, 0.99, "tecido", 12)
	travesseiro_sujo.rotation_degrees = Vector3(8, 24, -6)
	# Gaveta do guarda-roupa aberta com roupa dobrada.
	detalhe_depois.caixa(Vector3(-3.42, 0.32, -11.15), Vector3(0.5, 0.04, 0.72),
		Color(0.44, 0.31, 0.2))
	detalhe_depois.caixa(Vector3(-3.18, 0.42, -11.15), Vector3(0.04, 0.24, 0.72),
		Color(0.48, 0.34, 0.22))
	for lado_gav: float in [-1.0, 1.0]:
		detalhe_depois.caixa(Vector3(-3.42, 0.42, -11.15 + lado_gav * 0.35),
			Vector3(0.5, 0.24, 0.035), Color(0.44, 0.31, 0.2))
	detalhe_depois.caixa(Vector3(-3.44, 0.42, -11.28), Vector3(0.4, 0.14, 0.3),
		Color(0.5, 0.56, 0.66))
	detalhe_depois.caixa(Vector3(-3.44, 0.42, -10.98), Vector3(0.4, 0.14, 0.26),
		Color(0.68, 0.6, 0.48))
	# Porta do quarto arrancada e encostada na divisória (fora da
	# rota da faixa livre x -2,5..-1,3, sem colisão própria: a
	# divisória atrás dela já colide).
	detalhe_depois.caixa(Vector3(-1.52, 0.95, -12.3),
		Vector3(0.05, 1.9, 0.82), Color(0.5, 0.36, 0.23),
		Basis(Vector3.BACK, deg_to_rad(-7.0)))
	detalhe_depois.esfera(Vector3(-1.62, 1.02, -11.98), 0.035,
		Color(0.6, 0.55, 0.42), Vector3.ONE, 10, 8)
	var detalhe_mi: MeshInstance3D = detalhe_depois.fechar(
		"DetalheCasaDepois", C.material_vertice("generico", 0.7, 0.15))
	detalhe_mi.set_meta("otim_isento", true)
	raiz.add_child(detalhe_mi)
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
	# Sofa CC0 integro (o mesmo do depois, limpo e reto): Marley deita
	# nele, Amaric senta — assento ~0,45m como o procedural antigo.
	C.modelo_cc0(raiz, "sofa", "SofaAntes", Vector3(-2.9, 0.02, -9.2),
		Vector3.ZERO, Vector3(0.79, 0.88, 0.85),
		# Tint quente/marrom: com tint ~branco o console
		# porta-copos do modelo lia caixa ROSA no meio da sala.
		{"cor": Color(0.84, 0.72, 0.62), "colisao": Vector3(2.6, 0.95, 0.85),
		"fallback_tam": Vector3(2.66, 0.85, 1.06),
		"fallback_cor": Color(0.42, 0.5, 0.6)})
	var acessorios_sofa: Node3D = AcessoriosSofaAntesScene.instantiate() as Node3D
	acessorios_sofa.name = "AcessoriosSofaAntes"
	acessorios_sofa.position = Vector3(-2.9, 0.02, -9.2)
	raiz.add_child(acessorios_sofa)
	C.caixa(raiz, "TapeteLimpo", Vector3(-2.7, 0.082, -8.8), Vector3(2.55, 0.025, 1.75), Color(0.44, 0.25, 0.23), false, Vector3.ZERO, 0.99, 0.0, 0.0, 0.0, "tecido")
	for lado_tap: float in [-1.0, 1.0]:
		C.caixa(raiz, "BordaTapeteLimpo", Vector3(-2.7 + lado_tap * 1.16, 0.097, -8.8), Vector3(0.09, 0.008, 1.6), Color(0.62, 0.44, 0.3), false)
		C.caixa(raiz, "BordaTapeteLimpo", Vector3(-2.7, 0.097, -8.8 + lado_tap * 0.78), Vector3(2.4, 0.008, 0.09), Color(0.62, 0.44, 0.3), false)
	C.modelo_cc0(raiz, "planta_vaso", "PlantaVerdeAntes",
		Vector3(0.9, 0.02, -7.7), Vector3(0, 20, 0), Vector3.ONE * 1.18,
		{"cor": Color(1.02, 1.05, 0.98),
		"fallback_tam": Vector3(0.69, 0.83, 0.66),
		"fallback_cor": Color(0.2, 0.44, 0.18)})
	# Mesa de jantar CC0 com toalha xadrez (a posta/jornal apoiam no
	# tampo a 0,75m, mesmo lugar da mesa procedural antiga).
	C.modelo_cc0(raiz, "mesa_jantar", "MesaCozinhaAntes",
		Vector3(3.1, 0.02, -13.4), Vector3.ZERO, Vector3(0.66, 0.85, 0.66),
		{"cor": Color(1.02, 1.0, 0.97), "colisao": Vector3(2.2, 0.85, 1.35),
		"fallback_tam": Vector3(2.26, 0.88, 1.39),
		"fallback_cor": Color(0.56, 0.41, 0.26)})
	# Geladeira duplex CC0 em pé (Frente BV, substitui a procedural:
	# dobradiça/gaxeta/puxador de verdade, freezer embaixo). Frente
	# +Z do modelo girada pra -X (pra cozinha); 0,65m de largura,
	# topo a 1,87m — o micro-ondas apoia nele. Ímãs/foto/recado
	# seguem por cima, na face nova (x=3,60). Sem colisão como os
	# outros móveis do antes (prólogo encenado); a caída do depois
	# mantém a colisão dela.
	C.modelo_cc0(raiz, "geladeira", "GeladeiraAntes",
		Vector3(3.97, 0.02, -12.55), Vector3(0, -90, 0),
		Vector3(1.08, 1.0, 0.95),
		{"cor": Color(1.0, 0.99, 0.97), "lod": 42.0,
		"colisao": Vector3(0.68, 1.87, 0.76),
		"fallback_tam": Vector3(0.65, 1.85, 0.73),
		"fallback_cor": Color(0.88, 0.88, 0.85)})
	_plano_imagem(raiz, "FotoGeladeira", Vector3(3.595, 1.52, -12.72), Vector2(0.26, 0.2),
		Vector3(0, -90, 0), "familia")
	for i: int in 5:
		C.cilindro(raiz, "ImaGeladeira", Vector3(3.595, 1.15 + float(i % 3) * 0.22, -12.78 + float(i) * 0.13), 0.028, 0.028, 0.02,
			[Color(0.8, 0.3, 0.25), Color(0.3, 0.55, 0.8), Color(0.9, 0.75, 0.25), Color(0.35, 0.65, 0.4), Color(0.7, 0.4, 0.65)][i], false, Vector3(0, 0, 90), 10, 0.4)
	C.caixa(raiz, "RecadoGeladeira", Vector3(3.595, 1.08, -12.68), Vector3(0.02, 0.24, 0.3), Color(0.92, 0.9, 0.8), false, Vector3(0, 0, 3))
	C.texto_3d(raiz, "volto já\n— pai", Vector3(3.565, 1.08, -12.68), Vector3(0, -90, 0), 48, 0.0013, Color(0.2, 0.25, 0.45), 14.0)
	# Fogão com chama azul e panela no fogo.
	var chama: Node3D = C.cilindro(raiz, "ChamaFogao", Vector3(3.82, 0.905, -12.05), 0.085, 0.1, 0.045, Color(0.3, 0.55, 1.0), false, Vector3.ZERO, 14, 0.4)
	(chama.get_child(0) as MeshInstance3D).material_override = C.material(Color(0.3, 0.55, 1.0), 0.4, 0.0, 1.6)
	# Cama íntegra da era antes: cena reutilizável com estrado,
	# cabeceira ripada, colchão, colcha, dobra de lençol e travesseiros.
	var cama_antes: Node3D = CamaQuartoAntesScene.instantiate() as Node3D
	cama_antes.name = "CamaAntes"
	cama_antes.position = Vector3(-3.55, 0.0, -13.9)
	raiz.add_child(cama_antes)
	_texturizar_movel(cama_antes, "madeira")
	_colisao_antes("ColisaoCamaAntes", Vector3(-3.55, 0.36, -13.9),
		Vector3(1.46, 0.72, 2.06))
	# Mochila de lona com bolsos, alças e fivelas, apoiada junto à cama.
	var mochila_antes: Node3D = MochilaQuartoAntesScene.instantiate() as Node3D
	mochila_antes.name = "MochilaAntes"
	mochila_antes.position = Vector3(-2.05, 0.3, -13.35)
	mochila_antes.rotation_degrees = Vector3(-10, -24, 0)
	raiz.add_child(mochila_antes)
	_texturizar_movel(mochila_antes, "tecido")
	# Porta do quarto aberta encostada na divisória (depois: arrancada;
	# semiaberta ela tapava o plano QUARTO_GERAL do prólogo).
	var porta_quarto := Node3D.new()
	porta_quarto.name = "PortaQuartoAntes"
	porta_quarto.position = Vector3(-1.2, 0, -11.35)
	porta_quarto.rotation_degrees = Vector3(0, -168, 0)  # aberta, encostada na divisória
	raiz.add_child(porta_quarto)
	C.caixa(porta_quarto, "FolhaPortaQuarto", Vector3(0, 1.02, 0.55),
		Vector3(0.045, 2.04, 1.06), Color(0.56, 0.41, 0.27), false,
		Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(porta_quarto, "MolduraPortaQuarto", Vector3(-0.035, 1.35, 0.55),
		Vector3(0.02, 0.95, 0.8), Color(0.5, 0.36, 0.23), false)
	C.caixa(porta_quarto, "MolduraPortaQuartoBaixa", Vector3(-0.035, 0.5, 0.55),
		Vector3(0.02, 0.6, 0.8), Color(0.5, 0.36, 0.23), false)
	C.esfera(porta_quarto, "MacanetaPortaQuarto", Vector3(-0.07, 1.02, 0.98),
		0.035, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	# Guarda-roupa de madeira com duas folhas, molduras e puxadores metálicos.
	var guarda_roupa_antes: Node3D = GuardaRoupaAntesScene.instantiate() as Node3D
	guarda_roupa_antes.name = "GuardaRoupaAntes"
	guarda_roupa_antes.position = Vector3(-4.02, 0.0, -11.6)
	raiz.add_child(guarda_roupa_antes)
	_texturizar_movel(guarda_roupa_antes, "madeira")
	_colisao_antes("ColisaoGuardaRoupaAntes", Vector3(-4.02, 1.05, -11.6),
		Vector3(0.72, 2.1, 1.64))
	# Mesa de cabeceira completa ao lado da cama (antes ela nascia
	# DENTRO da escrivaninha, com o abajur furando o tampo). Ocupa
	# o lugar do criado-mudo CC0, que vira so-depois; gaveta
	# encarando o quarto (+Z) e abajur com luz quente propria.
	var mesa_cabeceira: Node3D = MesaCabeceiraAntesScene.instantiate() as Node3D
	mesa_cabeceira.name = "MesaCabeceiraAntes"
	mesa_cabeceira.position = Vector3(-1.72, 0.0, -14.42)
	mesa_cabeceira.rotation_degrees.y = 180.0
	raiz.add_child(mesa_cabeceira)
	_texturizar_movel(mesa_cabeceira, "madeira")
	_colisao_antes("ColisaoMesaCabeceira", Vector3(-1.72, 0.38, -14.42),
		Vector3(0.72, 0.76, 0.62))
	_luz_omni(Vector3(-1.74, 1.22, -14.4), Color(1.0, 0.8, 0.55),
		0.32, 2.7, 1.7, 1, "LuzAbajurQuarto")
	# Copo d'agua + despertador no tampo da mesa de cabeceira.
	C.cilindro(raiz, "CopoAguaCabeceira", Vector3(-1.48, 0.82, -14.28),
		0.035, 0.03, 0.1, Color(0.75, 0.85, 0.9, 0.55), false, Vector3.ZERO, 12, 0.15)
	C.caixa(raiz, "Despertador", Vector3(-1.95, 0.815, -14.3),
		Vector3(0.13, 0.09, 0.05), Color(0.12, 0.12, 0.14), false, Vector3(0, -18, 0), 0.45)
	C.caixa(raiz, "MostradorDespertador", Vector3(-1.945, 0.815, -14.272),
		Vector3(0.1, 0.055, 0.012), Color(0.95, 0.45, 0.2), false, Vector3(0, -18, 0), 0.4, 0.0, 1.1)
	# Luz vazando embaixo da porta do banheiro.
	C.caixa(raiz, "LuzBanheiro", Vector3(-0.45, 0.085, -14.74), Vector3(0.78, 0.022, 0.05), Color(1.0, 0.8, 0.5), false, Vector3.ZERO, 0.6, 0.0, 0.65)
	# Carros estacionados na rua (a rua não nasce vazia): hatch do kit
	# + um sob lona CC0 em frente a casa vizinha oeste.
	for dados: Array in [[Vector3(24.5, 0, 8.7), 178.0, Color(0.35, 0.45, 0.6)], [Vector3(44.5, 0, 3.4), -3.0, Color(0.72, 0.7, 0.66)]]:
		var carro_e: Node3D = C.modelo_carro(dados[2], false, 0.0,
			int(dados[0].x), false)
		carro_e.position = dados[0]
		carro_e.rotation_degrees = Vector3(0, dados[1], 0)
		raiz.add_child(carro_e)
	C.modelo_cc0(raiz, "carro_coberto", "CarroCobertoAntes",
		Vector3(-13.5, 0.02, 3.55), Vector3(0, 88, 0), Vector3.ONE,
		{"cor": Color(0.96, 0.97, 1.0), "colisao": Vector3(1.75, 1.35, 4.3),
		"fallback_tam": Vector3(1.79, 1.41, 4.38),
		"fallback_cor": Color(0.35, 0.37, 0.4)})
	# Cadeiras de plastico no quintal da frente (antes, limpas).
	C.modelo_cc0(raiz, "cadeira_plastico", "CadeiraPlasticoQuintal1",
		Vector3(-2.7, 0.02, -3.85), Vector3(0, 158, 0), Vector3.ONE,
		{"cor": Color(1.0, 1.0, 1.0),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.92, 0.92, 0.9)})
	C.modelo_cc0(raiz, "cadeira_plastico", "CadeiraPlasticoQuintal2",
		Vector3(-1.75, 0.02, -4.15), Vector3(0, 196, 0), Vector3.ONE,
		{"cor": Color(0.85, 0.92, 1.05),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.85, 0.9, 0.95)})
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
	# Interior funcionando (Frente BD: substitui a parede branca
	# "InteriorAceso" que tapava a loja e deixava as gôndolas
	# tombadas do depois visíveis no prólogo): mesmas gôndolas nos
	# mesmos lugares, retas e cheias, balcão limpo, freezer fechado
	# e luminárias de teto — tudo numa Malha só (1 draw).
	var malha_antes := C.Malha.new()
	for i: int in 3:
		_gondola_na_malha(malha_antes, Vector3(36.6 + float(i) * 2.4, 0.02, -10.5),
			0.0, false, 7100 + i)
	var base_balcao_a := Basis.IDENTITY
	var centro_balcao_a := Vector3(36.2, 0, -7.6)
	malha_antes.caixa(_ponto_local(centro_balcao_a, base_balcao_a, Vector3(0, 0.52, 0)),
		Vector3(2.6, 1.04, 0.8), Color(0.78, 0.8, 0.82), base_balcao_a)
	malha_antes.caixa(_ponto_local(centro_balcao_a, base_balcao_a, Vector3(0, 1.07, 0)),
		Vector3(2.72, 0.06, 0.9), Color(0.55, 0.5, 0.44), base_balcao_a)
	malha_antes.caixa(_ponto_local(centro_balcao_a, base_balcao_a, Vector3(0, 0.93, 0.415)),
		Vector3(1.75, 0.05, 0.03), Color(0.45, 0.46, 0.48), base_balcao_a)
	for i: int in 4:
		malha_antes.cilindro(_ponto_local(centro_balcao_a, base_balcao_a,
			Vector3(-0.6 + float(i) * 0.4, 0.66, 0.3)), 0.07, 0.07, 0.18,
			[Color(0.72, 0.45, 0.3), Color(0.5, 0.62, 0.42),
			Color(0.75, 0.65, 0.4), Color(0.55, 0.4, 0.55)][i], 10, base_balcao_a)
	# Registradora fechada e freezer em pé com tampa de vidro.
	malha_antes.caixa(Vector3(35.7, 1.24, -7.6), Vector3(0.45, 0.28, 0.4),
		Color(0.24, 0.24, 0.26))
	malha_antes.caixa(Vector3(35.7, 1.44, -7.72), Vector3(0.34, 0.16, 0.05),
		Color(0.35, 0.55, 0.45))
	malha_antes.caixa(Vector3(42.3, 0.44, -9.2), Vector3(1.9, 0.88, 0.9),
		Color(0.9, 0.91, 0.91))
	malha_antes.caixa(Vector3(42.3, 0.9, -9.2), Vector3(1.78, 0.04, 0.8),
		Color(0.72, 0.8, 0.84))
	malha_antes.caixa(Vector3(42.3, 0.2, -8.73), Vector3(1.7, 0.24, 0.03),
		Color(0.55, 0.62, 0.68))
	# Caixas de reposição no fundo + placa de corredor sem marca.
	for i: int in 3:
		malha_antes.caixa(Vector3(36.2 + float(i) * 0.85, 0.26, -14.9),
			Vector3(0.78, 0.5, 0.6), Color(0.66, 0.54, 0.38),
			Basis(Vector3.UP, float(i) * 0.12 - 0.1))
	malha_antes.caixa(Vector3(39, 2.45, -10.5), Vector3(2.6, 0.42, 0.05),
		Color(0.85, 0.72, 0.3))
	var mercado_antes_mi: MeshInstance3D = malha_antes.fechar("InteriorMercadoAntes",
		C.material_vertice("generico", 0.65, 0.1))
	mercado_antes_mi.set_meta("otim_isento", true)
	mercado_antes_mi.visibility_range_end = 40.0  # Frente BW
	mercado_antes_mi.visibility_range_end_margin = 5.0
	raiz.add_child(mercado_antes_mi)
	# Luminárias de teto acesas (malha emissiva única).
	var malha_luz := C.Malha.new()
	for i: int in 3:
		malha_luz.caixa(Vector3(36.6 + float(i) * 2.4, 4.35, -10.5),
			Vector3(1.7, 0.07, 0.32), Color(1.0, 0.97, 0.88))
	var luz_mi: MeshInstance3D = malha_luz.fechar("LuminariasMercadoAntes",
		C.material(Color(1.0, 0.97, 0.88), 0.6, 0.0, 1.3))
	luz_mi.set_meta("otim_isento", true)
	raiz.add_child(luz_mi)
	for i: int in 3:
		var cx: float = 34.85 + float(i) * 1.05
		C.caixa(raiz, "CartazPreco", Vector3(cx, 1.85, -5.72), Vector3(0.85, 1.1, 0.03), Color(0.95, 0.85, 0.3), false, Vector3(0, 0, float(i) * 2.0 - 2.0))
		C.texto_3d(raiz, ["OFERTA\nARROZ 5kg", "OFERTA\nFEIJÃO 1kg", "OFERTA\nCAFÉ 500g"][i], Vector3(cx, 1.85, -5.69), Vector3.ZERO, 56, 0.0018, Color(0.62, 0.14, 0.1), 34.0)
	# Carrinhos enfileirados aramados (1 draw).
	var malha_fileira := C.Malha.new()
	for i: int in 3:
		_carrinho_na_malha(malha_fileira, Vector3(42.6, 0.12, -4.6 + float(i) * 0.85),
			90.0, 0.0, 1.0)
	var fileira_mi: MeshInstance3D = malha_fileira.fechar("CarrinhosFileira",
		C.material_vertice("metal_ferrugem", 0.45, 0.55))
	fileira_mi.set_meta("otim_isento", true)
	raiz.add_child(fileira_mi)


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


## Escombro detalhado de um ponto de destruicao (frente R): tijolos,
## telhas curvas, vergalhoes tortos, viga de madeira e monte de poeira
## fundidos em 1 draw, era depois, com colisao baixa fiel ao monte.
func _entulho_detalhado(centro: Vector3, raio: float, semente: int) -> void:
	var rng_e := RandomNumberGenerator.new()
	rng_e.seed = semente
	var malha_e := C.Malha.new()
	# monte de poeira/entulho miudo (cone achatado)
	malha_e.cilindro(centro + Vector3(0, 0.16, 0), raio * 0.35, raio * 0.95,
		0.34, Color(0.5, 0.46, 0.4), 14)
	for i: int in 46:
		var ang_e: float = rng_e.randf() * TAU
		var dist_e: float = pow(rng_e.randf(), 0.6) * raio
		var pos_e: Vector3 = centro + Vector3(cos(ang_e) * dist_e,
			0.32 * (1.0 - dist_e / raio) + 0.06, sin(ang_e) * dist_e * 0.75)
		var base_e := Basis.from_euler(Vector3(
			rng_e.randf_range(-0.4, 0.4), rng_e.randf() * TAU,
			rng_e.randf_range(-0.4, 0.4)))
		var sorteio_e: float = rng_e.randf()
		if sorteio_e < 0.42:
			malha_e.caixa(pos_e, Vector3(0.24, 0.09, 0.12),
				Color(0.58, 0.3, 0.2).darkened(rng_e.randf_range(0, 0.35)), base_e)
		elif sorteio_e < 0.68:
			malha_e.caixa(pos_e, Vector3(0.3, 0.035, 0.22),
				Color(0.6, 0.36, 0.24).darkened(rng_e.randf_range(0, 0.3)), base_e)
		elif sorteio_e < 0.88:
			var tam_e: float = rng_e.randf_range(0.25, 0.6)
			malha_e.caixa(pos_e, Vector3(tam_e, tam_e * 0.55, tam_e * 0.75),
				Color(0.5, 0.47, 0.42).darkened(rng_e.randf_range(0, 0.35)), base_e)
		else:
			malha_e.viga(pos_e, pos_e + Vector3(rng_e.randf_range(-0.5, 0.5),
				rng_e.randf_range(0.15, 0.55), rng_e.randf_range(-0.5, 0.5)),
				0.016, Color(0.42, 0.28, 0.18), 4)
	for viga_e: int in 3:
		var pos_v: Vector3 = centro + Vector3(rng_e.randf_range(-raio, raio) * 0.6,
			0.22, rng_e.randf_range(-raio, raio) * 0.45)
		malha_e.caixa(pos_v, Vector3(rng_e.randf_range(1.6, 2.6), 0.14, 0.18),
			Color(0.36, 0.25, 0.16), Basis(Vector3.UP, rng_e.randf() * TAU)
			* Basis(Vector3.BACK, rng_e.randf_range(-0.16, 0.16)))
	var mi_e: MeshInstance3D = malha_e.fechar("EntulhoDetalhado",
		C.material_vertice("pedra", 0.96))
	mi_e.set_meta("otim_isento", true)
	mi_e.visibility_range_end = 68.0
	mi_e.visibility_range_end_margin = 8.0
	_depois(mi_e)
	add_child(mi_e)
	var corpo_e := _depois(Node3D.new())
	corpo_e.name = "ColisaoEntulhoDetalhado"
	add_child(corpo_e)
	var corpo_sb := StaticBody3D.new()
	var forma_e := CylinderShape3D.new()
	forma_e.radius = raio * 0.8
	forma_e.height = 0.55
	var cs_e := CollisionShape3D.new()
	cs_e.shape = forma_e
	cs_e.position = centro + Vector3(0, 0.27, 0)
	corpo_sb.add_child(cs_e)
	corpo_e.add_child(corpo_sb)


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
func _conectar_qualidade() -> void:
	if not is_inside_tree():
		return
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_signal("qualidade_mudou") \
			and not cfg.is_connected("qualidade_mudou",
				_ao_mudar_qualidade_visual):
		cfg.connect("qualidade_mudou", _ao_mudar_qualidade_visual)


func _enter_tree() -> void:
	# Reconecta ao voltar pra arvore (montar() pode ter rodado fora
	# dela ou o no ter saido/voltado entre cenas).
	_conectar_qualidade()


func _exit_tree() -> void:
	# Fora da arvore o mundo nao recebe qualidade_mudou: sem isso o
	# sinal chamava get_tree() num no orfao e gerava SCRIPT ERROR
	# (adendo AV, reproduziu 2x).
	var cfg: Node = get_node_or_null("/root/Config")
	if cfg != null and cfg.has_signal("qualidade_mudou") \
			and cfg.is_connected("qualidade_mudou",
				_ao_mudar_qualidade_visual):
		cfg.disconnect("qualidade_mudou", _ao_mudar_qualidade_visual)


func _ao_mudar_qualidade_visual(nivel: int) -> void:
	_nivel_vida = nivel
	if not is_inside_tree():
		return
	Visual.aplicar_qualidade(nivel)
	# Atmosfera por qualidade (Frente Z): glow/fog/blur do perfil da
	# era corrente. A exposicao adaptativa em curso e preservada (o
	# perfil so define o ponto de partida na troca de era).
	if _env != null:
		Visual.aplicar_atmosfera(_env, _ceu_mat,
			"antes" if era_antes else "depois", nivel,
			_sol, _luz_fria, _luz_rebote)
		_env.tonemap_exposure = _exposicao_atual
	# Teto de emissores localizados audiveis: 2/3/4 (Frente AB).
	Audio.definir_qualidade_emissores(nivel)
	for no: Node in get_tree().get_nodes_in_group("visual_feixe"):
		var n3 := no as Node3D
		if n3 != null:
			# Vale pras duas eras (feixe/poeira da janela do antes
			# tambem somem na Baixa); a era continua mandando na
			# visibilidade da raiz pai e no emitting das particulas.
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
	# Alvo (dentro/fora) recalculado 10x/s; o lerp segue por frame.
	_exposicao_timer -= delta
	if _exposicao_timer <= 0.0:
		_exposicao_timer = 0.1
		_exposicao_alvo = 1.08 if era_antes else 1.0
		if not era_antes:
			var cam: Camera3D = get_viewport().get_camera_3d()
			if cam != null:
				var p: Vector3 = cam.global_position
				var na_casa: bool = p.x > -4.7 and p.x < 4.7 and p.z > -15.3 and p.z < -6.6 and p.y < 3.6
				var no_mercado: bool = p.x > 33.8 and p.x < 44.2 and p.z > -16.3 and p.z < -5.6 and p.y < 5.2
				if na_casa or no_mercado:
					_exposicao_alvo = 1.12
	_exposicao_atual = lerpf(_exposicao_atual, _exposicao_alvo, clampf(delta * 1.8, 0.0, 1.0))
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
	# Interior depois: fuligem/rachadura/descascado nas paredes lisas
	# (o dano mora no decal, a tinta continua lisa onde nao queimou).
	Visual.decal(depois, "fuligem", Vector3(3.2, 2.1, -14.82), Vector3.ZERO, Vector2(2.6, 1.9), 0.7, 30.0)
	Visual.decal(depois, "rachadura", Vector3(-2.6, 1.9, -14.82), Vector3.ZERO, Vector2(1.9, 2.4), 0.8, 30.0)
	Visual.decal(depois, "descascado", Vector3(0.6, 1.7, -11.26), Vector3.ZERO, Vector2(2.2, 1.8), 0.75, 30.0)
	Visual.decal(depois, "fuligem", Vector3(4.33, 2.0, -12.4), Vector3(0, -90, 0), Vector2(2.2, 1.8), 0.65, 30.0)
	Visual.decal(depois, "rachadura", Vector3(-4.33, 1.8, -12.6), Vector3(0, 90, 0), Vector2(2.0, 2.2), 0.75, 30.0)
	Visual.decal(depois, "umidade", Vector3(-1.8, 0.45, -14.82), Vector3.ZERO, Vector2(3.0, 0.9), 0.7, 30.0)
	for pos_carro: Vector3 in [Vector3(-7, 0.045, 4.2), Vector3(4.5, 0.045, 8.6), Vector3(30, 0.045, 8.8), Vector3(47, 0.045, 6.0)]:
		Visual.decal(depois, "oleo", pos_carro, Vector3(-90, rng.randf_range(0, 180), 0), Vector2(4.6, 3.0), 0.95)
		Visual.decal(depois, "fuligem", pos_carro + Vector3(0, 0.012, 0), Vector3(-90, rng.randf_range(0, 180), 0), Vector2(5.6, 3.8), 0.7)
	# Cinza assentada na rua/calcada/praca (veu claro da era depois).
	for i: int in 13:
		var px_c: float = rng.randf_range(-24, 62)
		if px_c > 12.2 and px_c < 15.8:
			continue
		Visual.decal(depois, "cinza", Vector3(px_c, 0.05, rng.randf_range(2.4, 9.6)),
			Vector3(-90, rng.randf_range(0, 360), 0),
			Vector2(rng.randf_range(2.4, 5.0), rng.randf_range(1.8, 3.4)),
			0.65 if i % 2 == 0 else 0.8, 46.0)
	for i: int in 5:
		Visual.decal(depois, "cinza",
			Vector3(rng.randf_range(-22, 60), 0.145, rng.randf_range(-0.8, 1.4)),
			Vector3(-90, rng.randf_range(0, 360), 0), Vector2(2.6, 1.6), 0.7, 42.0)
	for pos_cinza_praca: Vector3 in [Vector3(58, 0.26, 28), Vector3(68, 0.26, 38),
			Vector3(65, 0.26, 35.5)]:
		Visual.decal(depois, "cinza", pos_cinza_praca,
			Vector3(-90, rng.randf_range(0, 360), 0), Vector2(5.5, 4.0), 0.55, 55.0)
	# Fuligem nas fachadas das lojas do norte.
	for x_loja: float in [-7.0, 4.0, 15.0, 26.0, 37.0]:
		Visual.decal(depois, "fuligem", Vector3(x_loja, 3.4, 14.9),
			Vector3(0, 180, 0), Vector2(4.6, 1.7), 0.65, 55.0)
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
	# Sob os moveis da casa (ancora sofa/mesa/cama/geladeira no piso).
	contato.append([Vector3(-2.9, 0.085, -9.2), Vector2(2.7, 1.5), 0.0])
	# Casa (frente casa): movel encostado na parede ganha pe de
	# sombra — sem isso, na Media/Baixa (sem sombra omni) o
	# guarda-roupa/rack flutuavam sobre o piso claro.
	contato.append([Vector3(-4.0, 0.085, -11.6), Vector2(1.15, 1.95), 0.0])
	contato.append([Vector3(-2.7, 0.085, -7.9), Vector2(2.0, 0.85), 0.0])
	contato.append([Vector3(-4.0, 0.085, -8.02), Vector2(0.95, 1.45), 0.0])
	contato.append([Vector3(-3.4, 0.085, -12.2), Vector2(1.6, 0.95), 0.0])
	contato.append([Vector3(3.1, 0.085, -13.4), Vector2(2.0, 1.4), 0.0])
	contato.append([Vector3(-3.55, 0.085, -13.9), Vector2(2.0, 2.6), 0.0])
	contato.append([Vector3(3.95, 0.085, -12.55), Vector2(1.3, 1.2), 0.0])
	# Eletros/movel que faltavam (frente casa 50b): fogao, pia,
	# estante, lixeira e, no quintal, maquina de lavar e botijao —
	# sem o pe de sombra eles flutuavam na Media/Baixa.
	contato.append([Vector3(4.0, 0.085, -11.9), Vector2(1.0, 1.0), 0.0])
	contato.append([Vector3(3.95, 0.085, -14.3), Vector2(1.15, 1.55), 0.0])
	contato.append([Vector3(4.08, 0.085, -8.35), Vector2(0.85, 1.55), 0.0])
	contato.append([Vector3(1.15, 0.085, -14.55), Vector2(0.5, 0.5), 0.0])
	contato.append([Vector3(-3.9, 0.055, -6.45), Vector2(0.75, 0.95), 0.0])
	contato.append([Vector3(2.45, 0.055, -6.55), Vector2(0.62, 0.62), 0.0])
	contato.append([Vector3(39, 0.1, -15.4), Vector2(9.4, 1.5), 0.0])
	contato.append([Vector3(39, 0.1, -6.7), Vector2(9.4, 1.4), 0.0])
	contato.append([Vector3(50.5, 0.26, 29.2), Vector2(5.2, 4.2), 0.0])
	contato.append([Vector3(68.2, 0.26, 26.6), Vector2(5.4, 3.4), 0.0])
	contato.append([Vector3(63, 0.24, 33), Vector2(9.0, 9.0), 0.0])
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
	_poeira_feixe(raiz, Vector3(-1.2, 1.5, -8.6), Vector3(2.6, 1.3, 1.8), 55)
	_poeira_feixe(raiz, Vector3(39.5, 1.8, -8.2), Vector3(2.4, 1.6, 2.2), 65)


func _poeira_feixe(pai: Node, pos: Vector3, extents: Vector3, quantidade: int) -> GPUParticles3D:
	var poeira: GPUParticles3D = _particulas_esfera(pai, "PoeiraFeixe", pos,
		quantidade, 7.0, 40.0, Color(1.0, 0.88, 0.68, 0.16), 0.008, 5,
		Vector3(0.4, -0.12, 0.3), 30.0, 0.05, 0.22, Vector3.ZERO, 0.5, 1.0, 0.22)
	poeira.add_to_group("visual_feixe")
	(((poeira.draw_pass_1 as SphereMesh).material) as StandardMaterial3D).emission = Color(1.0, 0.82, 0.58)
	var mat := poeira.process_material as ParticleProcessMaterial
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = extents
	return poeira


## Polilinha de vigas finas (corrente, cabide, rabisco, arco do fone).
func _vida_viga(m: C.Malha, pts: Array, raio: float, cor: Color,
		lados: int = 5) -> void:
	for i: int in pts.size() - 1:
		m.viga(pts[i], pts[i + 1], raio, cor, lados)


## Anel fino de vigas: plano "xz" (horizontal, oculos) ou "yz"
## (vertical encarando -X, sol do desenho na geladeira).
func _vida_anel(m: C.Malha, centro: Vector3, raio: float, cor: Color,
		plano: String, espessura: float = 0.005) -> void:
	var pts: Array = []
	for i: int in 13:
		var ang: float = float(i) * TAU / 12.0
		if plano == "yz":
			pts.append(centro + Vector3(0, sin(ang) * raio, cos(ang) * raio))
		else:
			pts.append(centro + Vector3(cos(ang) * raio, 0, sin(ang) * raio))
	_vida_viga(m, pts, espessura, cor, 4)


## Quad de reflexo diagonal (vidro/TV/espelho), material cacheado.
func _quad_reflexo(pai: Node, nome: String, pos: Vector3,
		tamanho: Vector2, base: Basis, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.set_meta("rotulo", nome)
	mi.mesh = Visual.quad_unitario()
	mi.material_override = Visual.material_reflexo(cor)
	mi.transform = Transform3D(
		base.scaled(Vector3(tamanho.x, tamanho.y, 1.0)), pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 30.0
	mi.visibility_range_end_margin = 5.0
	pai.add_child(mi)


## Casa vivida, rodada 50b: 13 detalhes novos sem repetir as 77
## atualizacoes anteriores. Tudo fundido em 3 malhas (antes/sempre/
## depois) + poeira do feixe + 4 quads de reflexo = ~8 draws novos,
## sem colisor, sem sombra projetada, material de vertice cacheado.
## Era depois guarda a continuidade (o mesmo objeto caido/ressecado).
func _casa_vida_50b() -> void:
	var a := C.Malha.new()  # so-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # so-depois
	var eixo_z := Basis(Vector3.RIGHT, PI * 0.5)
	var eixo_x := Basis(Vector3.BACK, PI * 0.5)

	# 1) Desgaste de uso: rodape encardido na base + riscos claros,
	# canto vivo lascado, marca de mao junto ao interruptor e halo
	# polido ao redor das macanetas (porta da frente e banheiro).
	var cor_encardido := Color(0.44, 0.39, 0.33)
	for faixa: Array in [
			[Vector3(-3.05, 0.085, -7.252), Vector3(2.7, 0.05, 0.012)],
			[Vector3(3.15, 0.085, -7.252), Vector3(2.5, 0.05, 0.012)],
			[Vector3(-2.65, 0.085, -14.79), Vector3(3.5, 0.05, 0.012)],
			[Vector3(2.2, 0.085, -14.79), Vector3(4.4, 0.05, 0.012)],
			[Vector3(-4.29, 0.085, -11), Vector3(0.012, 0.05, 7.8)],
			[Vector3(4.29, 0.085, -11), Vector3(0.012, 0.05, 7.8)],
			[Vector3(2.2, 0.085, -11.24), Vector3(4.4, 0.05, 0.012)],
			[Vector3(2.2, 0.085, -11.56), Vector3(4.4, 0.05, 0.012)],
			[Vector3(-1.03, 0.085, -13.2), Vector3(0.012, 0.05, 3.0)],
			[Vector3(-1.37, 0.085, -13.4), Vector3(0.012, 0.05, 2.6)]]:
		s.caixa(faixa[0], faixa[1], cor_encardido)
	# Riscos so sobre os trechos permanentes do rodape da frente
	# (o vao x -1,7..1,9 nao tem rodape nem parede no depois).
	var xs_risco: Array[float] = [-4.1, -3.3, -2.5, -1.95, 2.2, 3.0, 3.8, 4.25]
	for i_risco: int in xs_risco.size():
		s.caixa(Vector3(xs_risco[i_risco],
			0.125 + 0.02 * float(i_risco % 3), -7.253),
			Vector3(0.17, 0.012, 0.008), Color(0.88, 0.84, 0.74),
			Basis(Vector3.BACK, 0.07 if i_risco % 2 == 0 else -0.05))
	s.caixa(Vector3(-1.08, 0.9, -11.33), Vector3(0.03, 0.7, 0.03),
		Color(0.9, 0.86, 0.76))
	s.caixa(Vector3(-1.71, 0.75, -7.16), Vector3(0.035, 0.8, 0.035),
		Color(0.9, 0.86, 0.76))
	# Marca de mao junto ao interruptor: a parede ali e so-antes,
	# entao a marca mora na malha antes (nao flutua no vao depois).
	a.caixa(Vector3(-0.08, 1.14, -7.155), Vector3(0.11, 0.15, 0.008),
		Color(0.81, 0.76, 0.67))
	a.caixa(Vector3(-0.28, 1.25, -7.2), Vector3(0.09, 0.13, 0.025),
		Color(0.9, 0.88, 0.82))
	a.caixa(Vector3(-0.28, 1.25, -7.184), Vector3(0.035, 0.055, 0.012),
		Color(0.75, 0.72, 0.66))
	s.cilindro(Vector3(-0.16, 1.05, -14.758), 0.09, 0.09, 0.012,
		Color(0.52, 0.46, 0.38), 14, eixo_z)
	a.cilindro(Vector3(-0.58, 1.05, -7.032), 0.115, 0.115, 0.012,
		Color(0.3, 0.19, 0.11), 16, eixo_z)
	a.cilindro(Vector3(-0.58, 1.05, -7.04), 0.07, 0.07, 0.012,
		Color(0.37, 0.25, 0.15), 14, eixo_z)

	# 2) Vidros vivos da sala (antes): sujeira na borda inferior e
	# escorrido nas janelas da frente; reflexo/poeira entram abaixo.
	var cor_sujeira := Color(0.55, 0.48, 0.36)
	a.caixa(Vector3(-3.1, 1.32, -6.872), Vector3(1.36, 0.09, 0.012), cor_sujeira)
	a.caixa(Vector3(0.72, 1.28, -6.872), Vector3(1.2, 0.08, 0.012), cor_sujeira)
	for cx_suj: float in [-3.72, -2.48]:
		a.caixa(Vector3(cx_suj, 1.45, -6.872), Vector3(0.16, 0.34, 0.012),
			cor_sujeira.lightened(0.08))
	a.caixa(Vector3(-2.7, 1.78, -6.872), Vector3(0.05, 0.68, 0.01),
		cor_sujeira.lightened(0.12))

	# 4) Geladeira: desenho de crianca (casa/sol/grama em rabisco) e
	# lista de compras com ima, somando aos imas/foto/recado que ja
	# existiam. Depois: o desenho caido e chamuscado no piso.
	a.caixa(Vector3(3.59, 0.82, -12.32), Vector3(0.015, 0.34, 0.42),
		Color(0.94, 0.92, 0.86), Basis(Vector3.RIGHT, 0.05))
	var xd: float = 3.578
	_vida_viga(a, [Vector3(xd, 0.72, -12.4), Vector3(xd, 0.72, -12.24),
		Vector3(xd, 0.86, -12.24), Vector3(xd, 0.86, -12.4),
		Vector3(xd, 0.72, -12.4)], 0.006, Color(0.2, 0.35, 0.75), 4)
	_vida_viga(a, [Vector3(xd, 0.86, -12.43), Vector3(xd, 0.95, -12.32),
		Vector3(xd, 0.86, -12.21)], 0.006, Color(0.78, 0.25, 0.2), 4)
	_vida_anel(a, Vector3(xd, 0.93, -12.47), 0.032,
		Color(0.9, 0.72, 0.2), "yz", 0.006)
	_vida_viga(a, [Vector3(xd, 0.68, -12.5), Vector3(xd, 0.68, -12.14)],
		0.006, Color(0.3, 0.6, 0.3), 4)
	a.caixa(Vector3(3.59, 1.38, -12.88), Vector3(0.015, 0.3, 0.17),
		Color(0.93, 0.91, 0.84), Basis(Vector3.RIGHT, -0.04))
	for i_linha: int in 5:
		a.caixa(Vector3(3.58, 1.47 - float(i_linha) * 0.045, -12.88),
			Vector3(0.008, 0.012, 0.12), Color(0.45, 0.48, 0.55))
	a.cilindro(Vector3(3.575, 1.55, -12.88), 0.025, 0.025, 0.02,
		Color(0.78, 0.25, 0.2), 10, eixo_x)
	d.caixa(Vector3(2.95, 0.095, -12.15), Vector3(0.4, 0.012, 0.32),
		Color(0.62, 0.55, 0.45), Basis(Vector3.UP, 0.5))
	d.caixa(Vector3(2.98, 0.103, -12.18), Vector3(0.24, 0.008, 0.18),
		Color(0.3, 0.27, 0.24), Basis(Vector3.UP, 0.5))

	# 5) Fogao: luva termica pendurada, forma de pizza encostada no
	# azulejo e colher de pau apoiada na panela. Depois: luva no chao.
	a.esfera(Vector3(3.66, 0.6, -11.66), 0.11, Color(0.68, 0.3, 0.24),
		Vector3(0.35, 1.25, 0.85), 12, 8)
	a.cilindro(Vector3(3.66, 0.76, -11.66), 0.055, 0.06, 0.07,
		Color(0.88, 0.84, 0.74), 10)
	a.cilindro(Vector3(4.28, 1.08, -11.72), 0.17, 0.17, 0.02,
		Color(0.72, 0.73, 0.74), 18, Basis(Vector3.BACK, PI * 0.5 - 0.18))
	a.cilindro(Vector3(4.27, 1.08, -11.72), 0.13, 0.13, 0.026,
		Color(0.66, 0.67, 0.68), 18, Basis(Vector3.BACK, PI * 0.5 - 0.18))
	a.viga(Vector3(3.96, 1.13, -11.91), Vector3(3.79, 0.99, -12.01),
		0.012, Color(0.72, 0.55, 0.36), 6)
	a.esfera(Vector3(3.97, 1.14, -11.9), 0.035, Color(0.72, 0.55, 0.36),
		Vector3(1.0, 0.35, 0.7), 10, 6)
	d.esfera(Vector3(3.45, 0.1, -11.55), 0.11, Color(0.5, 0.36, 0.3),
		Vector3(1.2, 0.3, 0.85), 12, 8)

	# 6) Pia: detergente, esponja de duas faces e palha de aco na
	# borda sul do tampo. Depois: esponja ressecada dentro da cuba.
	a.cilindro(Vector3(3.66, 1.06, -14.78), 0.035, 0.04, 0.19,
		Color(0.25, 0.62, 0.35), 12)
	a.cilindro(Vector3(3.66, 1.18, -14.78), 0.014, 0.02, 0.05,
		Color(0.25, 0.62, 0.35), 8)
	a.cilindro(Vector3(3.66, 1.225, -14.78), 0.006, 0.014, 0.04,
		Color(0.78, 0.25, 0.2), 8)
	a.caixa(Vector3(3.622, 1.06, -14.78), Vector3(0.012, 0.09, 0.05),
		Color(0.92, 0.9, 0.82))
	a.caixa(Vector3(3.84, 0.985, -14.8), Vector3(0.13, 0.045, 0.09),
		Color(0.88, 0.72, 0.25), Basis(Vector3.UP, 0.3))
	a.caixa(Vector3(3.84, 1.012, -14.8), Vector3(0.125, 0.012, 0.085),
		Color(0.3, 0.55, 0.32), Basis(Vector3.UP, 0.3))
	a.esfera(Vector3(4.22, 0.99, -14.78), 0.04, Color(0.55, 0.56, 0.58),
		Vector3.ONE * Vector3(1.0, 0.65, 1.0), 8, 5)
	d.caixa(Vector3(3.9, 0.96, -14.42), Vector3(0.12, 0.035, 0.085),
		Color(0.62, 0.55, 0.38), Basis(Vector3.UP, -0.4))

	# 7) Guarda-roupa: caixas de papelao e mala sobre ele e cabides
	# vazios no cabideiro. Depois: uma caixa caida no chao do quarto.
	a.caixa(Vector3(-4.02, 2.28, -12.05), Vector3(0.55, 0.36, 0.7),
		Color(0.66, 0.52, 0.36), Basis(Vector3.UP, 0.04))
	a.caixa(Vector3(-4.02, 2.465, -12.05), Vector3(0.56, 0.012, 0.09),
		Color(0.78, 0.7, 0.55), Basis(Vector3.UP, 0.04))
	a.caixa(Vector3(-4.05, 2.24, -11.25), Vector3(0.48, 0.28, 0.55),
		Color(0.6, 0.47, 0.33), Basis(Vector3.UP, -0.07))
	a.caixa(Vector3(-3.98, 2.56, -12.02), Vector3(0.5, 0.18, 0.68),
		Color(0.42, 0.28, 0.18), Basis(Vector3.UP, 0.1))
	_vida_viga(a, [Vector3(-4.08, 2.65, -12.02), Vector3(-4.08, 2.73, -12.02),
		Vector3(-3.88, 2.73, -12.02), Vector3(-3.88, 2.65, -12.02)],
		0.014, Color(0.3, 0.2, 0.13), 6)
	for fecho_z: float in [-12.28, -11.76]:
		a.caixa(Vector3(-3.72, 2.56, fecho_z), Vector3(0.03, 0.07, 0.06),
			Color(0.72, 0.6, 0.35))
	for cab: Array in [[-11.82, 0.006, Color(0.6, 0.62, 0.64)],
			[-12.5, 0.014, Color(0.55, 0.42, 0.28)]]:
		var cz: float = cab[0]
		_vida_viga(a, [Vector3(-1.32, 1.8, cz), Vector3(-1.32, 1.69, cz),
			Vector3(-1.32, 1.57, cz - 0.19)], cab[1], cab[2], 5)
		_vida_viga(a, [Vector3(-1.32, 1.69, cz),
			Vector3(-1.32, 1.57, cz + 0.19)], cab[1], cab[2], 5)
		_vida_viga(a, [Vector3(-1.32, 1.57, cz - 0.19),
			Vector3(-1.32, 1.57, cz + 0.19)], cab[1], cab[2], 5)
	d.caixa(Vector3(-3.3, 0.16, -10.95), Vector3(0.55, 0.32, 0.65),
		Color(0.55, 0.46, 0.34),
		Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.12))
	d.caixa(Vector3(-3.05, 0.3, -11.2), Vector3(0.4, 0.015, 0.3),
		Color(0.6, 0.5, 0.37),
		Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, -0.7))

	# 8) Escrivaninha (duas eras): espiral do caderno, caneta, borracha
	# e fone de ouvido deitado ao lado do porta-retrato.
	var pts_espiral: Array = []
	for i_esp: int in 9:
		pts_espiral.append(Vector3(-3.51 + (0.012 if i_esp % 2 == 0 else -0.012),
			0.805, -12.34 + float(i_esp) * 0.035))
	_vida_viga(s, pts_espiral, 0.004, Color(0.62, 0.63, 0.65), 4)
	s.viga(Vector3(-3.42, 0.815, -12.12), Vector3(-3.26, 0.815, -12.24),
		0.009, Color(0.15, 0.3, 0.75), 6, 0.004)
	s.caixa(Vector3(-3.12, 0.795, -12.32), Vector3(0.05, 0.018, 0.025),
		Color(0.85, 0.65, 0.62), Basis(Vector3.UP, 0.4))
	var pts_fone: Array = []
	for i_fone: int in 9:
		var ang_f: float = float(i_fone) * PI / 8.0
		pts_fone.append(Vector3(-2.86 + cos(ang_f) * 0.09, 0.81,
			-12.14 + sin(ang_f) * 0.075))
	_vida_viga(s, pts_fone, 0.008, Color(0.12, 0.12, 0.14), 5)
	for concha_x: float in [-2.95, -2.77]:
		s.cilindro(Vector3(concha_x, 0.795, -12.14), 0.045, 0.045, 0.03,
			Color(0.12, 0.12, 0.14), 12)
		s.cilindro(Vector3(concha_x, 0.813, -12.14), 0.036, 0.036, 0.012,
			Color(0.28, 0.28, 0.33), 12)

	# 9) Sala (antes): revista dobrada com oculos de leitura no rack
	# e almofada caida amassada encostada no sofa (vinco + botao).
	a.caixa(Vector3(-3.28, 0.605, -7.88), Vector3(0.24, 0.012, 0.32),
		Color(0.75, 0.35, 0.2), Basis(Vector3.UP, 0.32))
	a.caixa(Vector3(-3.28, 0.613, -7.88), Vector3(0.22, 0.006, 0.3),
		Color(0.92, 0.9, 0.84), Basis(Vector3.UP, 0.32))
	a.caixa(Vector3(-3.36, 0.63, -7.97), Vector3(0.22, 0.008, 0.15),
		Color(0.8, 0.42, 0.24),
		Basis(Vector3.UP, 0.32) * Basis(Vector3.RIGHT, -0.38))
	a.caixa(Vector3(-3.22, 0.618, -7.8), Vector3(0.16, 0.006, 0.05),
		Color(0.95, 0.93, 0.88), Basis(Vector3.UP, 0.32))
	_vida_anel(a, Vector3(-3.34, 0.63, -7.84), 0.028,
		Color(0.2, 0.15, 0.12), "xz", 0.004)
	_vida_anel(a, Vector3(-3.26, 0.63, -7.9), 0.028,
		Color(0.2, 0.15, 0.12), "xz", 0.004)
	_vida_viga(a, [Vector3(-3.31, 0.63, -7.86), Vector3(-3.29, 0.63, -7.88)],
		0.004, Color(0.2, 0.15, 0.12), 4)
	a.caixa(Vector3(-3.55, 0.24, -8.6), Vector3(0.46, 0.42, 0.14),
		Color(0.62, 0.38, 0.28), Basis(Vector3.RIGHT, -0.32))
	a.caixa(Vector3(-3.55, 0.27, -8.515), Vector3(0.4, 0.03, 0.02),
		Color(0.47, 0.27, 0.19),
		Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, 0.5))
	a.esfera(Vector3(-3.55, 0.25, -8.51), 0.03, Color(0.5, 0.3, 0.22),
		Vector3(1.0, 1.0, 0.4), 10, 6)

	# 10) Espelho do quarto: moldura de madeira, mancha na borda,
	# prateleirinha com frasco e pente (reflexo entra como quad).
	var cor_moldura := Color(0.4, 0.28, 0.17)
	for mz: float in [-12.11, -11.45]:
		s.caixa(Vector3(-1.31, 1.75, mz), Vector3(0.035, 1.34, 0.05), cor_moldura)
	for my: float in [2.42, 1.08]:
		s.caixa(Vector3(-1.31, my, -11.78), Vector3(0.035, 0.05, 0.71), cor_moldura)
	s.caixa(Vector3(-1.315, 1.2, -11.6), Vector3(0.012, 0.14, 0.3),
		Color(0.45, 0.5, 0.48))
	s.caixa(Vector3(-1.24, 1.04, -11.78), Vector3(0.16, 0.03, 0.6), cor_moldura)
	s.cilindro(Vector3(-1.24, 1.1, -11.95), 0.025, 0.03, 0.09,
		Color(0.72, 0.5, 0.25), 10)
	s.caixa(Vector3(-1.24, 1.065, -11.62), Vector3(0.03, 0.015, 0.16),
		Color(0.2, 0.18, 0.2), Basis(Vector3.UP, 0.2))

	# 11) Porta da frente (antes): corrente de seguranca com placas
	# e ferrolho extra no topo, por dentro.
	var cor_aco := Color(0.62, 0.63, 0.65)
	a.caixa(Vector3(-0.42, 1.38, -7.16), Vector3(0.05, 0.14, 0.02), cor_aco)
	a.caixa(Vector3(-0.64, 1.38, -7.035), Vector3(0.13, 0.05, 0.015), cor_aco)
	var pts_corrente: Array = []
	for i_elo: int in 8:
		var t_elo: float = float(i_elo) / 7.0
		pts_corrente.append(Vector3(lerpf(-0.44, -0.6, t_elo),
			1.38 - sin(t_elo * PI) * 0.05, lerpf(-7.14, -7.05, t_elo)))
	_vida_viga(a, pts_corrente, 0.008, cor_aco, 5)
	a.caixa(Vector3(-0.58, 1.92, -7.04), Vector3(0.16, 0.035, 0.02), cor_aco)
	a.cilindro(Vector3(-0.5, 1.92, -7.05), 0.014, 0.014, 0.05, cor_aco, 8, eixo_z)

	# 12) Infiltracao sutil no forro (antes): aneis concentricos sobre
	# a cozinha, escorrido na parede do fundo, bolha de tinta e uma
	# mancha menor no quarto.
	for anel_inf: Array in [[0.42, 2.99, Color(0.78, 0.68, 0.52)],
			[0.3, 2.986, Color(0.72, 0.6, 0.44)],
			[0.18, 2.982, Color(0.66, 0.52, 0.36)],
			[0.07, 2.978, Color(0.58, 0.44, 0.3)]]:
		a.cilindro(Vector3(3.55, anel_inf[1], -14.35), anel_inf[0],
			anel_inf[0], 0.008, anel_inf[2], 20)
	a.caixa(Vector3(3.55, 2.55, -14.845), Vector3(0.14, 0.85, 0.012),
		Color(0.74, 0.64, 0.5))
	a.caixa(Vector3(3.48, 2.3, -14.84), Vector3(0.035, 1.3, 0.01),
		Color(0.7, 0.6, 0.46))
	a.esfera(Vector3(3.3, 2.97, -14.1), 0.09, Color(0.84, 0.78, 0.66),
		Vector3(1.0, 0.25, 1.0), 12, 6)
	a.cilindro(Vector3(-3.8, 2.99, -14.5), 0.25, 0.25, 0.008,
		Color(0.76, 0.66, 0.5), 16)
	a.cilindro(Vector3(-3.8, 2.986, -14.5), 0.14, 0.14, 0.008,
		Color(0.68, 0.56, 0.4), 14)

	# 13) Rede de dormir no quintal (antes): tecido listrado com
	# barriga entre gancho na parede e poste de madeira; o poste
	# fica nas duas eras, a rede some depois da bomba.
	s.cilindro(Vector3(3.95, 0.85, -4.15), 0.05, 0.06, 1.7,
		Color(0.45, 0.33, 0.22), 10)
	s.caixa(Vector3(3.95, 1.62, -4.15), Vector3(0.2, 0.05, 0.05),
		Color(0.4, 0.29, 0.19))
	a.caixa(Vector3(4.32, 1.62, -6.82), Vector3(0.06, 0.12, 0.06), cor_aco)
	var rede_a := Vector3(4.26, 1.56, -6.76)
	var rede_b := Vector3(3.95, 1.54, -4.24)
	var dir_rede: Vector3 = (rede_b - rede_a).normalized()
	var perp_rede: Vector3 = Vector3.UP.cross(dir_rede).normalized()
	var cores_rede: Array[Color] = [Color(0.78, 0.62, 0.4),
		Color(0.62, 0.32, 0.24), Color(0.35, 0.5, 0.55), Color(0.78, 0.62, 0.4)]
	var grade_rede: Array = []
	for i_rede: int in 11:
		var t_rede: float = float(i_rede) / 10.0
		var centro_rede: Vector3 = rede_a.lerp(rede_b, t_rede)
		centro_rede.y -= sin(t_rede * PI) * 0.52
		var linha: Array = []
		for j_rede: int in 5:
			var u_rede: float = float(j_rede) / 4.0 - 0.5
			var p_rede: Vector3 = centro_rede + perp_rede * (u_rede * 0.95)
			p_rede.y += (absf(u_rede) * 2.0) * (absf(u_rede) * 2.0) * 0.16 \
				* sin(t_rede * PI)
			linha.append(p_rede)
		grade_rede.append(linha)
	for i_rede2: int in 10:
		for j_rede2: int in 4:
			a.quad(grade_rede[i_rede2][j_rede2], grade_rede[i_rede2 + 1][j_rede2],
				grade_rede[i_rede2 + 1][j_rede2 + 1],
				grade_rede[i_rede2][j_rede2 + 1], cores_rede[j_rede2])
	for j_corda: int in 5:
		a.viga(rede_a, grade_rede[1][j_corda], 0.008,
			Color(0.85, 0.8, 0.68), 4)
		a.viga(rede_b, grade_rede[9][j_corda], 0.008,
			Color(0.85, 0.8, 0.68), 4)

	# Fecha as 3 malhas nas raizes de era (sem sombra, faixa curta).
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_antes := Node3D.new()
	raiz_antes.name = "VidaCasa50bAntesRaiz"
	_antes(raiz_antes)
	add_child(raiz_antes)
	var mi_antes: MeshInstance3D = a.fechar("VidaCasa50bAntes", mat_vida, false)
	mi_antes.set_meta("otim_isento", true)
	mi_antes.set_meta("nao_fundir", true)
	mi_antes.visibility_range_end = 48.0
	mi_antes.visibility_range_end_margin = 6.0
	raiz_antes.add_child(mi_antes)
	var mi_sempre: MeshInstance3D = s.fechar("VidaCasa50bSempre", mat_vida, false)
	mi_sempre.set_meta("otim_isento", true)
	mi_sempre.visibility_range_end = 48.0
	mi_sempre.visibility_range_end_margin = 6.0
	add_child(mi_sempre)
	var raiz_depois := Node3D.new()
	raiz_depois.name = "VidaCasa50bDepoisRaiz"
	_depois(raiz_depois)
	add_child(raiz_depois)
	var mi_depois: MeshInstance3D = d.fechar("VidaCasa50bDepois", mat_vida, false)
	mi_depois.set_meta("otim_isento", true)
	mi_depois.set_meta("nao_fundir", true)
	mi_depois.visibility_range_end = 48.0
	mi_depois.visibility_range_end_margin = 6.0
	raiz_depois.add_child(mi_depois)

	# 2 cont.) Poeira suspensa no feixe da janela da sala e reflexos
	# diagonais nos vidros, na tela da TV e no espelho do quarto.
	var poeira_janela: GPUParticles3D = _poeira_feixe(raiz_antes,
		Vector3(-2.75, 1.45, -8.15), Vector3(0.85, 0.65, 1.0), 80)
	poeira_janela.name = "PoeiraJanelaSala"
	_quad_reflexo(raiz_antes, "ReflexoJanelaSala", Vector3(-3.35, 1.85, -6.88),
		Vector2(0.55, 1.25), Basis(Vector3.BACK, 0.42),
		Color(0.85, 0.9, 1.0, 0.1))
	_quad_reflexo(raiz_antes, "ReflexoJanelaFrente", Vector3(0.5, 1.8, -6.88),
		Vector2(0.5, 1.15), Basis(Vector3.BACK, 0.42),
		Color(0.85, 0.9, 1.0, 0.1))
	_quad_reflexo(raiz_antes, "ReflexoTelaTV", Vector3(-3.05, 1.12, -8.02),
		Vector2(0.5, 0.95), Basis(Vector3.BACK, 0.42),
		Color(0.9, 0.95, 1.0, 0.07))
	_quad_reflexo(self, "ReflexoEspelhoQuarto", Vector3(-1.305, 1.78, -11.85),
		Vector2(0.28, 1.15),
		Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, 0.32),
		Color(0.9, 0.97, 1.0, 0.13))


## ================================================================
## RODADA 200 — CASA AMPLIADA (frente C): a casa do prólogo vira
## casa maior e explorável ANTES da explosão, à noite: anexo sul
## com quarto dos pais, corredor, banheiro de verdade e quarto 3,
## garagem lateral leste com carro e portão de enrolar, portas que
## abrem, papagaio na varanda, violão e quadros examináveis.
## Depois: mesma planta destruída (folhas caídas, carro queimado,
## gaiola vazia) sem selar rota nenhuma. Detalhe miúdo vai em 3
## malhas fundidas por era (antes/sempre/depois, ~3 draws); parede
## e piso são caixas com colisão que a fusão geométrica junta.
## Itens numerados em docs/atualizacoes-200-casa.md.
## ================================================================

func _marcar_isento(no: Node) -> void:
	no.set_meta("otim_isento", true)
	for filho: Node in no.get_children():
		_marcar_isento(filho)


## Porta que abre de verdade: pivô na dobradiça, folha com colisão
## girando junto, batente/maçaneta/moldura. Abre por proximidade do
## Marley (só era antes) ou via alternar_porta_casa(nome) — gancho
## pra frente de integração ligar no botão de interagir.
func _porta_casa(nome: String, dobradica: Vector3, largura: float,
		rot_fechada: float, sentido: float, cor: Color) -> Node3D:
	var pivo := Node3D.new()
	pivo.name = nome
	pivo.position = dobradica
	pivo.rotation.y = rot_fechada
	pivo.set_meta("interacao", "porta")
	pivo.set_meta("texto_interacao", "Abrir/fechar porta")
	_meta_inspecao(pivo, nome, "porta", "", false)
	pivo.add_to_group("interativos_casa")
	_antes(pivo)
	add_child(pivo)
	C.caixa(pivo, "Folha" + nome, Vector3(largura * 0.5, 1.03, 0),
		Vector3(largura, 2.06, 0.045), cor, true, Vector3.ZERO,
		0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(pivo, "Moldura" + nome, Vector3(largura * 0.5, 1.42, 0.035),
		Vector3(largura - 0.24, 0.92, 0.02), cor.darkened(0.12), false)
	C.caixa(pivo, "MolduraBaixa" + nome, Vector3(largura * 0.5, 0.5, 0.035),
		Vector3(largura - 0.24, 0.68, 0.02), cor.darkened(0.12), false)
	C.esfera(pivo, "Macaneta" + nome, Vector3(largura - 0.09, 1.02, 0.07),
		0.035, Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	C.esfera(pivo, "MacanetaDentro" + nome,
		Vector3(largura - 0.09, 1.02, -0.07), 0.035,
		Color(0.65, 0.58, 0.42), Vector3.ONE, false, 0.35)
	for hy: float in [0.35, 1.05, 1.75]:
		C.cilindro(pivo, "Dobradica" + nome, Vector3(0.01, hy, 0),
			0.016, 0.016, 0.11, Color(0.52, 0.5, 0.44), false,
			Vector3.ZERO, 8, 0.4)
	_marcar_isento(pivo)
	_portas_casa.append({"nome": nome, "pivo": pivo,
		"fechada": rot_fechada,
		"aberta": rot_fechada + sentido * deg_to_rad(102.0),
		"alvo": rot_fechada, "manual": -1})
	return pivo


## Gancho público pra integração: alterna a porta pelo nome e trava
## no estado manual até a próxima chamada (proximidade não briga).
func alternar_porta_casa(nome: String) -> bool:
	for porta_d: Dictionary in _portas_casa:
		if String(porta_d["nome"]) == nome:
			var aberta: bool = absf(float(porta_d["alvo"])
				- float(porta_d["aberta"])) < 0.01
			porta_d["manual"] = 0 if aberta else 1
			porta_d["alvo"] = porta_d["fechada"] if aberta \
				else porta_d["aberta"]
			return true
	return false


func _atualizar_portas_casa(delta: float) -> void:
	if _portas_casa.is_empty():
		return
	if _marley_no == null or not is_instance_valid(_marley_no):
		var pai: Node = get_parent()
		_marley_no = pai.get_node_or_null("Marley") as Node3D \
			if pai != null else null
	for porta_d: Dictionary in _portas_casa:
		var pivo := porta_d["pivo"] as Node3D
		if pivo == null or not is_instance_valid(pivo):
			continue
		if int(porta_d["manual"]) < 0:
			var perto: bool = false
			if era_antes and _marley_no != null:
				var d: Vector3 = _marley_no.global_position \
					- pivo.global_position
				perto = d.length() < 1.9
			porta_d["alvo"] = porta_d["aberta"] if perto \
				else porta_d["fechada"]
		var alvo: float = float(porta_d["alvo"])
		pivo.rotation.y = move_toward(pivo.rotation.y, alvo,
			delta * 2.6)


## Papagaio vivo na gaiola da varanda: cabeça que olha pros lados
## com pausas, asa que abre em rajada curta, cauda que balança e
## corpo que respira/balança no poleiro. Só era antes.
func _atualizar_papagaio(delta: float) -> void:
	if _papagaio.is_empty() or not era_antes:
		return
	var cabeca := _papagaio.get("cabeca") as Node3D
	if cabeca == null or not is_instance_valid(cabeca):
		return
	var t: float = _tempo
	# Olhar com pausas: seno achatado (fica parado, vira rápido).
	var olhar: float = sin(t * 0.7) + 0.35 * sin(t * 1.9)
	cabeca.rotation.y = clampf(olhar, -1.0, 1.0) * 0.75
	cabeca.rotation.z = 0.16 * sin(t * 2.3) \
		+ 0.1 * maxf(0.0, sin(t * 0.45))  # inclina curiosa
	cabeca.position.y = 0.16 + 0.008 * sin(t * 5.2)  # bob de ave
	var rajada: float = pow(maxf(0.0, sin(t * 0.32 + 1.2)), 18.0)
	for lado: String in ["asa_e", "asa_d"]:
		var asa := _papagaio.get(lado) as Node3D
		if asa != null:
			var sinal: float = 1.0 if lado == "asa_e" else -1.0
			asa.rotation.z = sinal * (0.06 + rajada
				* (0.55 + 0.4 * sin(t * 26.0)))
	var cauda := _papagaio.get("cauda") as Node3D
	if cauda != null:
		cauda.rotation.x = 0.35 + 0.09 * sin(t * 1.7) \
			+ rajada * 0.25
	var corpo := _papagaio.get("corpo") as Node3D
	if corpo != null:
		corpo.rotation.z = 0.03 * sin(t * 1.1)
		corpo.position.y = 0.02 * sin(t * 2.2)


## Meta padrão de inspeção (micro-cutscene da frente de integração):
## nome de exibição, tipo, texto e transform original pra devolver
## o objeto ao lugar depois de examinar. Grupo inspecionaveis_casa.
func _meta_inspecao(no: Node3D, nome_exibicao: String, tipo: String,
		texto: String, pode_pegar: bool = true) -> void:
	no.set_meta("nome_exibicao", nome_exibicao)
	no.set_meta("tipo_inspecao", tipo)
	no.set_meta("texto_exame", texto)
	no.set_meta("pode_pegar", pode_pegar)
	no.set_meta("posicao_original", no.position)
	no.set_meta("rotacao_original", no.rotation)
	no.set_meta("escala_original", no.scale)
	no.add_to_group("inspecionaveis_casa")


## Quadro examinável: nó com meta de interação (a frente de
## integração mostra texto_exame; aqui é só descrição do objeto,
## nenhuma fala do roteiro). Antes reto, depois torto/empoeirado.
func _quadro_examinavel(nome: String, pos: Vector3, rot_y: float,
		tam: Vector2, cor_moldura: Color, cor_ceu: Color,
		cor_terra: Color, texto: String) -> void:
	for antes_q: bool in [true, false]:
		var raiz := Node3D.new()
		raiz.name = nome + ("Antes" if antes_q else "Depois")
		raiz.position = pos
		raiz.rotation_degrees = Vector3(0, rot_y, 0 if antes_q else 5)
		raiz.set_meta("interacao", "quadro")
		raiz.set_meta("texto_interacao", "Examinar quadro")
		_meta_inspecao(raiz, nome, "quadro", texto, false)
		raiz.add_to_group("interativos_casa")
		if antes_q:
			_antes(raiz)
		else:
			_depois(raiz)
		add_child(raiz)
		var tinta: float = 1.0 if antes_q else 0.68
		C.caixa(raiz, "Moldura", Vector3.ZERO,
			Vector3(tam.x, tam.y, 0.045),
			cor_moldura * tinta, false, Vector3.ZERO, 0.7)
		C.caixa(raiz, "CeuQuadro", Vector3(0, tam.y * 0.14, 0.028),
			Vector3(tam.x - 0.1, tam.y * 0.6, 0.012),
			cor_ceu * tinta, false)
		C.caixa(raiz, "TerraQuadro", Vector3(0, -tam.y * 0.3, 0.028),
			Vector3(tam.x - 0.1, tam.y * 0.28, 0.012),
			cor_terra * tinta, false)
		C.esfera(raiz, "SolQuadro",
			Vector3(tam.x * 0.24, tam.y * 0.26, 0.035), 0.045,
			Color(0.95, 0.8, 0.45) * tinta,
			Vector3(1, 1, 0.3), false, 0.9)


## Janela nova com noite lá fora (antes): caixilho, vidro azul
## escuro, lua e estrelas, grade por fora, cortina pregueada por
## dentro com varão. `base` gira o conjunto (local +Z = interior).
## Depois: vidro quebrado (cacos) e cortina rasgada na malha d.
func _janela_noite(a: C.Malha, d: C.Malha, centro: Vector3,
		base: Basis, largura: float, altura: float,
		cor_cortina: Color) -> void:
	var cor_caix := Color(0.82, 0.79, 0.72)
	for lado: float in [-1.0, 1.0]:
		a.caixa(centro + base * Vector3(lado * (largura * 0.5 + 0.03),
			0, 0.02), Vector3(0.07, altura + 0.12, 0.1), cor_caix, base)
		a.caixa(centro + base * Vector3(0,
			lado * (altura * 0.5 + 0.03), 0.02),
			Vector3(largura + 0.12, 0.07, 0.1), cor_caix, base)
	a.caixa(centro + base * Vector3(0, 0, 0.02),
		Vector3(0.045, altura, 0.06), cor_caix.darkened(0.06), base)
	a.caixa(centro + base * Vector3(0, -altura * 0.5 - 0.09, 0.06),
		Vector3(largura + 0.24, 0.06, 0.22),
		Color(0.8, 0.76, 0.68), base)  # peitoril
	# Noite lá fora: vidro azul profundo, lua, estrelas, reflexo.
	a.caixa(centro + base * Vector3(0, 0, -0.03),
		Vector3(largura, altura, 0.03), Color(0.05, 0.09, 0.19), base)
	a.esfera(centro + base * Vector3(largura * 0.3, altura * 0.3, -0.01),
		0.07, Color(0.92, 0.94, 0.9), Vector3(1, 1, 0.25), 12, 8)
	for i_estrela: int in 7:
		var ex: float = -largura * 0.42 + float(i_estrela) \
			* largura * 0.13
		var ey: float = altura * (0.18 + 0.09 * float(i_estrela % 3))
		a.caixa(centro + base * Vector3(ex, ey, -0.012),
			Vector3(0.016, 0.016, 0.008), Color(0.85, 0.9, 1.0), base)
	a.caixa(centro + base * Vector3(-largura * 0.22, 0.05, 0.0),
		Vector3(0.09, altura * 0.85, 0.008), Color(0.3, 0.42, 0.58),
		base * Basis(Vector3.BACK, 0.35))  # reflexo diagonal
	# Grade por fora (barras verticais).
	for i_grade: int in 5:
		var gx: float = -largura * 0.4 + float(i_grade) * largura * 0.2
		a.viga(centro + base * Vector3(gx, -altura * 0.5, -0.09),
			centro + base * Vector3(gx, altura * 0.5, -0.09),
			0.012, Color(0.2, 0.21, 0.23), 5)
	# Cortina pregueada por dentro, aberta nas laterais + varão.
	a.viga(centro + base * Vector3(-largura * 0.62, altura * 0.5 + 0.14,
		0.14), centro + base * Vector3(largura * 0.62,
		altura * 0.5 + 0.14, 0.14), 0.016, Color(0.45, 0.36, 0.26), 6)
	for lado_c: float in [-1.0, 1.0]:
		a.esfera(centro + base * Vector3(lado_c * largura * 0.64,
			altura * 0.5 + 0.14, 0.14), 0.032, Color(0.5, 0.4, 0.28),
			Vector3.ONE, 10, 7)
		for i_prega: int in 4:
			var px: float = lado_c * (largura * 0.5 - 0.05
				- float(i_prega) * 0.075)
			a.caixa(centro + base * Vector3(px, -0.04,
				0.13 + 0.02 * float(i_prega % 2)),
				Vector3(0.07, altura + 0.18, 0.03),
				cor_cortina.darkened(0.07 * float(i_prega % 2)), base)
	# Depois: vão escuro com cacos e farrapo de cortina.
	d.caixa(centro + base * Vector3(0, 0, -0.03),
		Vector3(largura, altura, 0.03), Color(0.08, 0.08, 0.09), base)
	for i_caco: int in 4:
		d.caixa(centro + base * Vector3(-largura * 0.35
			+ float(i_caco) * largura * 0.22, -altura * 0.42, 0.0),
			Vector3(0.09, 0.16, 0.01), Color(0.45, 0.55, 0.6),
			base * Basis(Vector3.BACK, 0.3 * float(i_caco % 2) - 0.15))
	d.caixa(centro + base * Vector3(largura * 0.42, altura * 0.18, 0.1),
		Vector3(0.16, altura * 0.6, 0.025), Color(0.3, 0.26, 0.22),
		base * Basis(Vector3.BACK, 0.12))


func _casa_ampliada_200() -> void:
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var eixo_z := Basis(Vector3.RIGHT, PI * 0.5)
	var eixo_x := Basis(Vector3.BACK, PI * 0.5)
	var parede := Color(0.84, 0.78, 0.68)
	var parede_int := Color(0.87, 0.82, 0.74)
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)

	# ---------- 1) Anexo sul: paredes com colisão (duas eras) ----
	# Planta: quarto2 x-4,5..-0,9 | corredor/banheiro x-0,9..0,9 |
	# quarto3 x0,9..4,5 | garagem x4,5..6,6 (z-18,4..-12,4).
	_parede("AnexoOeste", Vector3(-4.5, 1.55, -16.7),
		Vector3(0.3, 3.1, 3.7), parede)
	_parede("AnexoSul", Vector3(0, 1.55, -18.4),
		Vector3(9.3, 3.1, 0.3), parede)
	_parede("AnexoLesteQuarto3", Vector3(4.5, 1.55, -16.7),
		Vector3(0.3, 3.1, 3.7), parede)
	_parede("GaragemLeste", Vector3(6.6, 1.55, -15.4),
		Vector3(0.3, 3.1, 6.3), parede)
	# Sul da garagem com vão do portão de enrolar (x4,9..6,3).
	_parede("GaragemSulE", Vector3(4.7, 1.55, -18.4),
		Vector3(0.4, 3.1, 0.3), parede)
	_parede("GaragemSulD", Vector3(6.45, 1.55, -18.4),
		Vector3(0.3, 3.1, 0.3), parede)
	_parede("GaragemSulVerga", Vector3(5.6, 2.75, -18.4),
		Vector3(1.4, 0.7, 0.3), parede)
	# Norte da garagem com vão da porta pro beco lateral.
	_parede("GaragemNorteE", Vector3(4.825, 1.55, -12.4),
		Vector3(0.65, 3.1, 0.3), parede)
	_parede("GaragemNorteD", Vector3(6.325, 1.55, -12.4),
		Vector3(0.55, 3.1, 0.3), parede)
	_parede("GaragemNorteVerga", Vector3(5.6, 2.6, -12.4),
		Vector3(0.9, 1.0, 0.3), parede)
	# Divisórias do anexo com vãos de porta (z-16,1..-15,2).
	for div_x: float in [-0.9, 0.9]:
		_parede("AnexoDivisoria", Vector3(div_x, 1.4, -17.25),
			Vector3(0.22, 2.8, 2.3), parede_int)
		_parede("AnexoDivisoriaNorte", Vector3(div_x, 1.4, -15.1),
			Vector3(0.22, 2.8, 0.2), parede_int)
		_parede("AnexoDivisoriaVerga", Vector3(div_x, 2.45, -15.65),
			Vector3(0.22, 0.7, 0.9), parede_int)
	# Parede do banheiro (z-17,1) com vão central.
	_parede("BanheiroParedeE", Vector3(-0.675, 1.4, -17.1),
		Vector3(0.45, 2.8, 0.22), parede_int)
	_parede("BanheiroParedeD", Vector3(0.675, 1.4, -17.1),
		Vector3(0.45, 2.8, 0.22), parede_int)
	_parede("BanheiroVerga", Vector3(0, 2.45, -17.1),
		Vector3(0.9, 0.7, 0.22), parede_int)

	# ---------- 12) Pisos por cômodo (PBR sem salpico) -----------
	C.caixa(self, "PisoQuarto2", Vector3(-2.7, 0.03, -16.7),
		Vector3(3.6, 0.07, 3.4), Color(0.62, 0.48, 0.34), true,
		Vector3.ZERO, 0.7, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "PisoQuarto3", Vector3(2.7, 0.03, -16.7),
		Vector3(3.6, 0.07, 3.4), Color(0.66, 0.52, 0.38), true,
		Vector3.ZERO, 0.7, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "PisoCorredorSul", Vector3(0, 0.03, -16.05),
		Vector3(1.8, 0.07, 2.1), Color(0.72, 0.65, 0.55), true,
		Vector3.ZERO, 0.55, 0.0, 0.0, 0.0, "ceramica")
	C.caixa(self, "PisoBanheiro", Vector3(0, 0.035, -17.75),
		Vector3(1.8, 0.07, 1.3), Color(0.62, 0.72, 0.74), true,
		Vector3.ZERO, 0.4, 0.0, 0.0, 0.0, "azulejo")
	C.caixa(self, "PisoGaragem", Vector3(5.55, 0.03, -15.4),
		Vector3(2.1, 0.07, 6.0), Color(0.58, 0.56, 0.52), true,
		Vector3.ZERO, 0.9, 0.0, 0.0, 0.0, "concreto")
	# Azulejo do banheiro nas paredes sul/oeste (altura do box).
	C.caixa(self, "AzulejoBanheiroSul", Vector3(0, 1.05, -18.235),
		Vector3(1.7, 2.1, 0.03), Color(0.68, 0.8, 0.8), false,
		Vector3.ZERO, 0.35, 0.0, 0.0, 0.0, "azulejo")
	C.caixa(self, "AzulejoBanheiroOeste", Vector3(-0.785, 1.05, -17.75),
		Vector3(0.03, 2.1, 1.2), Color(0.64, 0.77, 0.78), false,
		Vector3.ZERO, 0.35, 0.0, 0.0, 0.0, "azulejo")

	# ---------- 46) Tinta com identidade por quarto --------------
	# Faixa de cor na parede do fundo de cada quarto (verde suave
	# dos pais, azul suave do quarto 3), tinta lisa sem salpico.
	s.caixa(Vector3(-2.7, 1.55, -18.235), Vector3(3.4, 3.1, 0.025),
		Color(0.62, 0.72, 0.6))
	s.caixa(Vector3(2.7, 1.55, -18.235), Vector3(3.4, 3.1, 0.025),
		Color(0.6, 0.68, 0.78))
	s.caixa(Vector3(-2.7, 0.45, -18.22), Vector3(3.4, 0.06, 0.02),
		Color(0.5, 0.62, 0.5))
	s.caixa(Vector3(2.7, 0.45, -18.22), Vector3(3.4, 0.06, 0.02),
		Color(0.48, 0.58, 0.7))

	# ---------- 9) Forro + telhado do anexo/garagem (antes) ------
	var forro_anexo: Node3D = C.caixa(self, "ForroAnexoAntes",
		Vector3(1.05, 3.04, -16.7), Vector3(11.3, 0.09, 3.6),
		Color(0.88, 0.85, 0.79), false)
	C.definir_material(forro_anexo, Visual.material_superficie(
		"tinta", Color(0.88, 0.85, 0.79), 0.5))
	_antes(forro_anexo)
	var forro_garagem: Node3D = C.caixa(self, "ForroGaragemAntes",
		Vector3(5.55, 3.04, -13.95), Vector3(2.3, 0.09, 3.1),
		Color(0.84, 0.82, 0.76), false)
	C.definir_material(forro_garagem, Visual.material_superficie(
		"tinta", Color(0.84, 0.82, 0.76), 0.5))
	_antes(forro_garagem)
	var telha_anexo := C.Malha.new()
	telha_anexo.telhado_duas_aguas(Vector3(0, 3.1, -16.7), 9.3, 3.7,
		1.15, Color(0.58, 0.32, 0.21), Color(0.68, 0.4, 0.27), 0.5)
	telha_anexo.telhado_duas_aguas(Vector3(5.55, 3.1, -15.4), 2.4, 6.3,
		0.8, Color(0.56, 0.31, 0.2), Color(0.66, 0.39, 0.26), 0.45)
	var telha_mi: MeshInstance3D = telha_anexo.fechar(
		"TelhadoAnexoAntes", C.material_vertice("telha", 0.92))
	telha_mi.set_meta("otim_isento", true)
	_antes(telha_mi)
	add_child(telha_mi)
	# Depois: laje caída sobre o quarto 3 e telhas no chão da garagem.
	d.caixa(Vector3(2.6, 2.85, -16.9), Vector3(3.4, 0.18, 2.6),
		Color(0.52, 0.46, 0.4), Basis(Vector3.RIGHT, 0.14)
		* Basis(Vector3.BACK, -0.06))
	for i_telha: int in 6:
		d.caixa(Vector3(5.0 + 0.22 * float(i_telha % 3), 0.12,
			-13.4 - 0.5 * float(i_telha / 3)),
			Vector3(0.42, 0.06, 0.34), Color(0.55, 0.33, 0.23),
			Basis(Vector3.UP, 0.4 * float(i_telha)))

	# ---------- 11) Luz quente noturna por cômodo novo -----------
	# Clima da noite (correcao 01:11): nada de banho quente generico
	# — pontos praticos (abajur/luminaria/espelho) quentes e curtos,
	# corredor/garagem frios, e o azul da noite entrando da janela.
	for luz_d: Array in [
			[Vector3(-3.82, 1.05, -17.95), Color(1.0, 0.8, 0.55),
				0.9, 4.2, "LuzAbajurQuarto2"],
			[Vector3(1.08, 1.2, -18.0), Color(1.0, 0.82, 0.58),
				0.9, 4.0, "LuzLuminariaQuarto3"],
			[Vector3(0.48, 2.0, -17.45), Color(0.92, 0.95, 1.0),
				0.75, 3.4, "LuzEspelhoBanheiro"],
			[Vector3(0, 2.5, -16.05), Color(0.62, 0.74, 0.95),
				0.42, 3.6, "PlafonCorredorSul"],
			[Vector3(5.55, 2.5, -15.2), Color(0.8, 0.88, 1.0),
				0.55, 5.2, "PlafonGaragem"],
			[Vector3(-2.7, 1.9, -17.85), Color(0.45, 0.62, 0.95),
				0.55, 4.2, "LuzNoiteQuarto2"],
			[Vector3(2.7, 1.9, -17.85), Color(0.45, 0.62, 0.95),
				0.55, 4.2, "LuzNoiteQuarto3"]]:
		_luz_omni(luz_d[0], luz_d[1], luz_d[2], luz_d[3], 1.7, 1,
			luz_d[4])
	for plafon_pos: Vector3 in [Vector3(0, 2.5, -16.05),
			Vector3(5.55, 2.5, -15.2)]:
		a.cilindro(plafon_pos + Vector3(0, 0.42, 0), 0.16, 0.22, 0.11,
			Color(0.9, 0.92, 0.95), 14)
		a.cilindro(plafon_pos + Vector3(0, 0.52, 0), 0.03, 0.03, 0.12,
			Color(0.5, 0.48, 0.45), 8)

	# ---------- 10) Janelas novas com noite lá fora --------------
	_janela_noite(a, d, Vector3(-2.7, 1.85, -18.26), Basis.IDENTITY,
		1.3, 1.15, Color(0.55, 0.62, 0.52))
	_janela_noite(a, d, Vector3(2.7, 1.85, -18.26), Basis.IDENTITY,
		1.3, 1.15, Color(0.5, 0.58, 0.7))
	_janela_noite(a, d, Vector3(-0.42, 2.15, -18.26), Basis.IDENTITY,
		0.62, 0.55, Color(0.8, 0.84, 0.82))
	_janela_noite(a, d, Vector3(6.44, 2.0, -14.2),
		Basis(Vector3.UP, -PI * 0.5), 0.8, 0.7, Color(0.7, 0.66, 0.58))

	# ---------- 13-15) Portas que abrem --------------------------
	_porta_casa("PortaCorredorSul", Vector3(-0.9, 0, -15.0), 0.88,
		0.0, 1.0, Color(0.68, 0.64, 0.56))
	_porta_casa("PortaQuarto2", Vector3(-0.9, 0, -15.2), 0.88,
		PI * 0.5, 1.0, madeira)
	_porta_casa("PortaQuarto3", Vector3(0.9, 0, -16.1), 0.88,
		-PI * 0.5, -1.0, madeira)
	_porta_casa("PortaBanheiroNovo", Vector3(-0.44, 0, -17.1), 0.86,
		0.0, 1.0, Color(0.72, 0.76, 0.74))
	_porta_casa("PortaGaragem", Vector3(5.16, 0, -12.4), 0.88,
		0.0, 1.0, Color(0.45, 0.5, 0.52))
	# Batentes dos vãos novos (sempre) + folhas caídas no depois.
	for bat: Array in [
			[Vector3(-0.9, 1.05, -15.65), Vector3(0.3, 2.1, 0.09)],
			[Vector3(0.9, 1.05, -15.65), Vector3(0.3, 2.1, 0.09)]]:
		s.caixa(bat[0] + Vector3(0, 0, -0.5), bat[1], madeira_esc)
		s.caixa(bat[0] + Vector3(0, 0, 0.5), bat[1], madeira_esc)
	d.caixa(Vector3(-0.2, 0.1, -15.9), Vector3(0.86, 0.05, 2.0),
		Color(0.5, 0.42, 0.34), Basis(Vector3.UP, 0.35))
	d.caixa(Vector3(1.7, 0.1, -16.3), Vector3(0.86, 0.05, 2.0),
		Color(0.44, 0.34, 0.24), Basis(Vector3.UP, -0.5))
	d.caixa(Vector3(5.9, 0.1, -13.2), Vector3(0.86, 0.05, 2.0),
		Color(0.4, 0.42, 0.44), Basis(Vector3.UP, 0.9))

	# ---------- 2) Quarto dos pais --------------------------------
	# Cama de casal, cabeceira sul, colcha, dois travesseiros.
	a.caixa(Vector3(-2.7, 0.28, -17.2), Vector3(1.55, 0.32, 2.05),
		madeira_esc)
	a.caixa(Vector3(-2.7, 0.52, -17.2), Vector3(1.48, 0.2, 1.98),
		Color(0.9, 0.88, 0.84))
	a.caixa(Vector3(-2.7, 0.6, -16.95), Vector3(1.52, 0.1, 1.45),
		Color(0.55, 0.64, 0.55))
	a.caixa(Vector3(-2.7, 0.66, -16.35), Vector3(1.52, 0.06, 0.3),
		Color(0.72, 0.6, 0.42))
	a.caixa(Vector3(-2.7, 0.85, -18.18), Vector3(1.6, 1.15, 0.09),
		madeira)
	for lado_trav: float in [-1.0, 1.0]:
		a.esfera(Vector3(-2.7 + lado_trav * 0.38, 0.68, -17.85),
			0.3, Color(0.93, 0.91, 0.87), Vector3(1.05, 0.42, 0.72),
			12, 8)
		# Criados-mudos com abajur e livro/copo.
		var cx_criado: float = -2.7 + lado_trav * 1.12
		a.caixa(Vector3(cx_criado, 0.3, -17.95),
			Vector3(0.48, 0.6, 0.42), madeira)
		a.caixa(Vector3(cx_criado, 0.42, -17.73),
			Vector3(0.38, 0.16, 0.02), madeira_esc)
		a.cilindro(Vector3(cx_criado, 0.68, -18.02), 0.05, 0.07,
			0.16, Color(0.45, 0.38, 0.3), 10)
		a.cilindro(Vector3(cx_criado, 0.84, -18.02), 0.11, 0.15,
			0.17, Color(1.0, 0.88, 0.68), 12)
	a.caixa(Vector3(-3.82, 0.63, -17.82), Vector3(0.24, 0.04, 0.17),
		Color(0.5, 0.3, 0.35), Basis(Vector3.UP, 0.3))
	a.cilindro(Vector3(-1.55, 0.66, -17.85), 0.035, 0.03, 0.1,
		Color(0.75, 0.85, 0.9), 10)
	# Guarda-roupa na parede oeste, tapete, espelho com moldura.
	a.caixa(Vector3(-4.08, 1.05, -15.95), Vector3(0.58, 2.1, 1.55),
		madeira)
	for lado_porta: float in [-1.0, 1.0]:
		a.caixa(Vector3(-3.78, 1.05, -15.95 + lado_porta * 0.39),
			Vector3(0.03, 1.9, 0.7), madeira_esc)
		a.viga(Vector3(-3.75, 0.9, -15.95 + lado_porta * 0.08),
			Vector3(-3.75, 1.2, -15.95 + lado_porta * 0.08),
			0.014, Color(0.65, 0.58, 0.42), 6)
	a.caixa(Vector3(-2.45, 0.085, -16.15), Vector3(2.2, 0.03, 1.1),
		Color(0.52, 0.42, 0.38))
	a.caixa(Vector3(-2.45, 0.102, -16.15), Vector3(2.0, 0.008, 0.9),
		Color(0.62, 0.52, 0.44))
	a.caixa(Vector3(-1.03, 1.7, -17.9), Vector3(0.04, 1.3, 0.55),
		Color(0.62, 0.72, 0.78))
	a.caixa(Vector3(-1.05, 2.38, -17.9), Vector3(0.05, 0.06, 0.63),
		madeira_esc)
	a.caixa(Vector3(-1.05, 1.02, -17.9), Vector3(0.05, 0.06, 0.63),
		madeira_esc)
	_colisao_antes("ColisaoCamaCasal", Vector3(-2.7, 0.4, -17.2),
		Vector3(1.6, 0.8, 2.1))
	_colisao_antes("ColisaoGuardaRoupa2", Vector3(-4.08, 1.05, -15.95),
		Vector3(0.62, 2.1, 1.6))
	_colisao_antes("ColisaoCriados2", Vector3(-2.7, 0.3, -17.95),
		Vector3(2.8, 0.6, 0.45))
	# Depois: colchão torto, cabeceira caída, guarda-roupa aberto.
	d.caixa(Vector3(-2.75, 0.45, -17.15), Vector3(1.5, 0.22, 2.0),
		Color(0.58, 0.54, 0.48), Basis(Vector3.UP, 0.09)
		* Basis(Vector3.BACK, 0.05))
	d.caixa(Vector3(-2.5, 0.35, -16.2), Vector3(1.55, 0.08, 1.0),
		Color(0.46, 0.4, 0.34), Basis(Vector3.RIGHT, -0.5))
	d.caixa(Vector3(-3.7, 0.9, -15.3), Vector3(0.04, 1.8, 0.7),
		Color(0.4, 0.3, 0.2), Basis(Vector3.UP, -0.7))
	d.caixa(Vector3(-3.9, 0.5, -16.4), Vector3(0.5, 0.7, 0.4),
		Color(0.5, 0.46, 0.5), Basis(Vector3.UP, 0.4))

	# ---------- 3) Quarto 3 (hóspedes/estudo) ---------------------
	a.caixa(Vector3(3.82, 0.28, -17.2), Vector3(0.98, 0.32, 2.05),
		madeira)
	a.caixa(Vector3(3.82, 0.52, -17.2), Vector3(0.92, 0.2, 1.98),
		Color(0.9, 0.88, 0.84))
	a.caixa(Vector3(3.82, 0.6, -16.9), Vector3(0.96, 0.1, 1.4),
		Color(0.45, 0.55, 0.7))
	a.esfera(Vector3(3.82, 0.68, -17.88), 0.28,
		Color(0.93, 0.91, 0.87), Vector3(1.15, 0.42, 0.75), 12, 8)
	a.caixa(Vector3(3.82, 0.8, -18.18), Vector3(1.02, 1.05, 0.09),
		madeira_esc)
	# Escrivaninha + cadeira + luminária + cadernos (parede oeste).
	a.caixa(Vector3(1.5, 0.74, -17.85), Vector3(1.15, 0.06, 0.6),
		madeira)
	for px_esc: float in [1.02, 1.98]:
		for pz_esc: float in [-18.08, -17.62]:
			a.cilindro(Vector3(px_esc, 0.37, pz_esc), 0.028, 0.024,
				0.72, madeira_esc, 8)
	a.caixa(Vector3(1.35, 0.79, -17.85), Vector3(0.4, 0.03, 0.3),
		Color(0.92, 0.9, 0.84), Basis(Vector3.UP, -0.12))
	a.caixa(Vector3(1.78, 0.8, -17.98), Vector3(0.26, 0.07, 0.2),
		Color(0.35, 0.5, 0.65), Basis(Vector3.UP, 0.25))
	a.cilindro(Vector3(1.08, 0.83, -18.05), 0.05, 0.07, 0.12,
		Color(0.3, 0.32, 0.36), 10)
	a.cilindro(Vector3(1.08, 0.98, -18.05), 0.1, 0.14, 0.15,
		Color(1.0, 0.88, 0.68), 12)
	a.caixa(Vector3(1.55, 0.46, -17.15), Vector3(0.44, 0.05, 0.42),
		madeira)
	a.caixa(Vector3(1.55, 0.78, -16.96), Vector3(0.44, 0.6, 0.05),
		madeira)
	for px_cad: float in [1.38, 1.72]:
		for pz_cad: float in [-17.3, -17.0]:
			a.cilindro(Vector3(px_cad, 0.23, pz_cad), 0.022, 0.02,
				0.46, madeira_esc, 7)
	# Estante baixa na parede norte com livros e caixa organizadora.
	a.caixa(Vector3(2.35, 0.55, -15.48), Vector3(1.3, 1.1, 0.34),
		madeira_esc)
	for prateleira: int in 2:
		for i_livro: int in 7:
			a.caixa(Vector3(1.92 + float(i_livro) * 0.13,
				0.42 + float(prateleira) * 0.52, -15.42),
				Vector3(0.09, 0.34, 0.22),
				[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
				Color(0.35, 0.55, 0.4), Color(0.8, 0.65, 0.3)][
				(i_livro + prateleira) % 4])
	a.caixa(Vector3(2.35, 0.09, -16.6), Vector3(1.7, 0.03, 1.15),
		Color(0.42, 0.5, 0.62))
	_colisao_antes("ColisaoCama3", Vector3(3.82, 0.4, -17.2),
		Vector3(1.02, 0.8, 2.1))
	_colisao_antes("ColisaoEscrivaninha3", Vector3(1.5, 0.4, -17.85),
		Vector3(1.2, 0.8, 0.65))
	_colisao_antes("ColisaoEstante3", Vector3(2.35, 0.55, -15.48),
		Vector3(1.34, 1.1, 0.38))
	d.caixa(Vector3(3.75, 0.4, -17.1), Vector3(0.95, 0.22, 2.0),
		Color(0.56, 0.52, 0.47), Basis(Vector3.UP, -0.12))
	d.caixa(Vector3(2.1, 0.16, -16.2), Vector3(1.1, 0.3, 0.5),
		Color(0.46, 0.38, 0.3), Basis(Vector3.UP, 0.6))
	for i_livro_d: int in 5:
		d.caixa(Vector3(1.9 + float(i_livro_d) * 0.24, 0.1, -15.9),
			Vector3(0.2, 0.05, 0.3), Color(0.5, 0.42, 0.38),
			Basis(Vector3.UP, 0.5 * float(i_livro_d)))

	# ---------- 4+37+38) Banheiro de verdade ----------------------
	# Vaso sanitário (caixa acoplada, assento, base).
	a.caixa(Vector3(-0.48, 0.78, -18.12), Vector3(0.44, 0.5, 0.16),
		Color(0.92, 0.92, 0.9))
	a.cilindro(Vector3(-0.48, 0.32, -17.88), 0.13, 0.17, 0.42,
		Color(0.92, 0.92, 0.9), 14)
	a.cilindro(Vector3(-0.48, 0.56, -17.85), 0.21, 0.19, 0.09,
		Color(0.88, 0.9, 0.9), 16)
	a.cilindro(Vector3(-0.48, 0.62, -17.85), 0.17, 0.17, 0.03,
		Color(0.55, 0.68, 0.72), 16)
	a.cilindro(Vector3(-0.48, 1.06, -18.12), 0.035, 0.035, 0.03,
		Color(0.7, 0.72, 0.74), 10)
	a.cilindro(Vector3(-0.16, 0.95, -18.16), 0.055, 0.055, 0.11,
		Color(0.95, 0.94, 0.92), 12, eixo_x)  # papel higiênico
	# Pia com cuba, torneira, espelho com faixa de luz quente.
	a.caixa(Vector3(0.48, 0.45, -17.48), Vector3(0.56, 0.85, 0.44),
		Color(0.85, 0.84, 0.8))
	a.caixa(Vector3(0.48, 0.9, -17.48), Vector3(0.62, 0.07, 0.5),
		Color(0.93, 0.93, 0.91))
	a.cilindro(Vector3(0.48, 0.92, -17.48), 0.17, 0.13, 0.07,
		Color(0.82, 0.86, 0.87), 16)
	a.viga(Vector3(0.48, 0.94, -17.66), Vector3(0.48, 1.08, -17.66),
		0.016, Color(0.72, 0.74, 0.76), 8)
	a.viga(Vector3(0.48, 1.08, -17.66), Vector3(0.48, 1.06, -17.52),
		0.014, Color(0.72, 0.74, 0.76), 8)
	a.caixa(Vector3(0.48, 1.62, -17.24), Vector3(0.56, 0.85, 0.035),
		Color(0.66, 0.76, 0.8))
	a.caixa(Vector3(0.48, 2.1, -17.22), Vector3(0.6, 0.05, 0.05),
		Color(1.0, 0.88, 0.68))
	a.caixa(Vector3(0.48, 2.08, -17.2), Vector3(0.5, 0.03, 0.02),
		Color(1.0, 0.95, 0.82))
	# Prateleirinha com escovas, pasta, copo e frasco.
	a.caixa(Vector3(0.48, 1.14, -17.3), Vector3(0.52, 0.03, 0.14),
		Color(0.75, 0.82, 0.84))
	for i_escova: int in 3:
		a.viga(Vector3(0.34 + float(i_escova) * 0.07, 1.16, -17.3),
			Vector3(0.34 + float(i_escova) * 0.07, 1.3, -17.3),
			0.008, [Color(0.3, 0.5, 0.85), Color(0.85, 0.35, 0.3),
			Color(0.35, 0.7, 0.45)][i_escova], 5)
	a.cilindro(Vector3(0.62, 1.2, -17.3), 0.03, 0.035, 0.09,
		Color(0.85, 0.6, 0.3), 10)
	# Box do chuveiro: vidro, chuveiro elétrico, registro, ralo.
	a.caixa(Vector3(0.42, 1.15, -17.78), Vector3(0.72, 2.05, 0.03),
		Color(0.62, 0.76, 0.8))
	a.caixa(Vector3(0.07, 1.15, -17.98), Vector3(0.03, 2.05, 0.42),
		Color(0.58, 0.72, 0.77))
	a.caixa(Vector3(0.42, 2.2, -17.78), Vector3(0.76, 0.05, 0.06),
		Color(0.7, 0.72, 0.74))
	a.cilindro(Vector3(0.45, 2.02, -18.12), 0.09, 0.11, 0.16,
		Color(0.9, 0.9, 0.88), 14)
	a.cilindro(Vector3(0.45, 1.9, -18.12), 0.1, 0.085, 0.05,
		Color(0.75, 0.77, 0.78), 14)
	a.viga(Vector3(0.45, 2.12, -18.2), Vector3(0.45, 2.12, -18.12),
		0.018, Color(0.7, 0.72, 0.74), 8)
	a.cilindro(Vector3(0.45, 1.25, -18.18), 0.045, 0.045, 0.05,
		Color(0.72, 0.74, 0.76), 12, eixo_z)
	a.cilindro(Vector3(0.42, 0.085, -17.95), 0.055, 0.055, 0.015,
		Color(0.6, 0.62, 0.64), 12)
	a.caixa(Vector3(0.1, 0.09, -17.55), Vector3(0.5, 0.025, 0.34),
		Color(0.45, 0.62, 0.66))  # tapete de borracha
	_colisao_antes("ColisaoVaso", Vector3(-0.48, 0.45, -17.95),
		Vector3(0.48, 0.9, 0.62))
	_colisao_antes("ColisaoPiaBanheiro", Vector3(0.48, 0.45, -17.48),
		Vector3(0.6, 0.9, 0.48))
	_colisao_antes("ColisaoBox", Vector3(0.42, 1.1, -17.98),
		Vector3(0.72, 2.2, 0.44))
	# Depois: vaso trincado, espelho rachado, vidro do box no chão.
	d.cilindro(Vector3(-0.48, 0.35, -17.9), 0.16, 0.18, 0.45,
		Color(0.68, 0.66, 0.62), 12)
	d.caixa(Vector3(-0.3, 0.12, -17.6), Vector3(0.34, 0.06, 0.4),
		Color(0.7, 0.68, 0.64), Basis(Vector3.UP, 0.5))
	d.caixa(Vector3(0.48, 1.6, -17.24), Vector3(0.54, 0.8, 0.03),
		Color(0.42, 0.48, 0.5))
	d.caixa(Vector3(0.35, 0.1, -17.8), Vector3(0.55, 0.03, 0.4),
		Color(0.5, 0.6, 0.62), Basis(Vector3.UP, -0.3))

	# ---------- 5+39) Corredor sul --------------------------------
	a.caixa(Vector3(0, 0.09, -16.05), Vector3(0.95, 0.03, 1.9),
		Color(0.48, 0.36, 0.4))
	a.caixa(Vector3(-0.4, 0.108, -16.05), Vector3(0.07, 0.008, 1.8),
		Color(0.66, 0.52, 0.38))
	a.caixa(Vector3(0.4, 0.108, -16.05), Vector3(0.07, 0.008, 1.8),
		Color(0.66, 0.52, 0.38))
	# Roupeiro embutido na parede leste, sul da porta do quarto 3.
	a.caixa(Vector3(0.62, 1.1, -16.72), Vector3(0.44, 2.2, 0.72),
		Color(0.88, 0.85, 0.78))
	for i_prat: int in 3:
		a.caixa(Vector3(0.39, 0.75 + float(i_prat) * 0.55, -16.72),
			Vector3(0.02, 0.03, 0.62), madeira)
		a.caixa(Vector3(0.42, 0.9 + float(i_prat) * 0.55, -16.72),
			Vector3(0.06, 0.24, 0.5),
			[Color(0.7, 0.78, 0.85), Color(0.85, 0.75, 0.62),
			Color(0.65, 0.75, 0.65)][i_prat])
	_colisao_antes("ColisaoRoupeiro", Vector3(0.62, 1.1, -16.72),
		Vector3(0.48, 2.2, 0.76))

	# ---------- 6-8) Garagem lateral leste ------------------------
	# Portão de enrolar CC0 (Poly Haven rollershutter_door) no vão
	# sul + rampa pra rua do fundo; depois amassado/meio aberto.
	_cc0_era(true, "porta_enrolar", "PortaoGaragemAntes",
		Vector3(5.6, 0.02, -18.42), Vector3(0, 180, 0),
		Vector3(1.35, 0.98, 1.0),
		{"cor": Color(0.85, 0.86, 0.84), "lod": 55.0,
		"colisao": Vector3(1.45, 2.35, 0.18),
		"fallback_tam": Vector3(1.45, 2.35, 0.3),
		"fallback_cor": Color(0.72, 0.73, 0.74)})
	_cc0_era(false, "porta_enrolar", "PortaoGaragemDepois",
		Vector3(5.6, 0.55, -18.42), Vector3(2, 176, 3),
		Vector3(1.35, 0.8, 1.0),
		{"cor": Color(0.66, 0.63, 0.6), "lod": 55.0,
		"fallback_tam": Vector3(1.45, 1.9, 0.3),
		"fallback_cor": Color(0.55, 0.54, 0.52)})
	s.caixa(Vector3(5.6, 0.04, -19.0), Vector3(1.9, 0.08, 1.2),
		Color(0.6, 0.58, 0.54))  # rampa/soleira da garagem
	# Carro hatch da família na garagem (antes limpo, depois queimado).
	var carro_garagem: Node3D = C.modelo_carro(Color(0.62, 0.2, 0.18),
		false, 0.0, 77, true)
	carro_garagem.name = "CarroGaragemAntes"
	carro_garagem.position = Vector3(5.55, 0.02, -15.95)
	carro_garagem.rotation_degrees = Vector3(0, 90, 0)
	carro_garagem.scale = Vector3.ONE * 0.92
	_antes(carro_garagem)
	add_child(carro_garagem)
	var carro_queimado: Node3D = C.modelo_carro(Color(0.62, 0.2, 0.18),
		true, 0.9, 77, true)
	carro_queimado.name = "CarroGaragemDepois"
	carro_queimado.position = Vector3(5.55, 0.02, -15.95)
	carro_queimado.rotation_degrees = Vector3(0, 93, 1.5)
	carro_queimado.scale = Vector3.ONE * 0.92
	_depois(carro_queimado)
	add_child(carro_queimado)
	# Prateleira de ferramentas, pneu reserva, galão, caixa, escada.
	a.caixa(Vector3(4.82, 0.9, -13.05), Vector3(0.34, 1.8, 0.95),
		Color(0.45, 0.48, 0.5))
	for i_prat_g: int in 3:
		a.caixa(Vector3(4.82, 0.45 + float(i_prat_g) * 0.55, -13.05),
			Vector3(0.38, 0.04, 0.99), madeira)
		a.caixa(Vector3(4.82, 0.62 + float(i_prat_g) * 0.55, -13.2),
			Vector3(0.26, 0.3, 0.34),
			[Color(0.7, 0.5, 0.3), Color(0.4, 0.55, 0.65),
			Color(0.75, 0.7, 0.6)][i_prat_g])
	_colisao_antes("ColisaoPrateleiraGaragem",
		Vector3(4.82, 0.9, -13.05), Vector3(0.4, 1.8, 1.0))
	a.cilindro(Vector3(6.25, 0.34, -13.1), 0.33, 0.33, 0.22,
		Color(0.08, 0.08, 0.09), 18, eixo_x)
	a.cilindro(Vector3(6.25, 0.34, -13.1), 0.16, 0.16, 0.24,
		Color(0.6, 0.61, 0.63), 14, eixo_x)
	a.caixa(Vector3(6.2, 0.26, -17.9), Vector3(0.34, 0.5, 0.2),
		Color(0.72, 0.3, 0.22))
	a.caixa(Vector3(6.2, 0.55, -17.9), Vector3(0.2, 0.08, 0.12),
		Color(0.6, 0.25, 0.18))
	a.caixa(Vector3(4.85, 0.24, -17.85), Vector3(0.46, 0.42, 0.62),
		Color(0.66, 0.52, 0.36), Basis(Vector3.UP, 0.08))
	# Painel de ferramentas na parede leste: martelo, chave, serrote.
	a.caixa(Vector3(6.42, 1.55, -14.6), Vector3(0.04, 0.9, 1.1),
		Color(0.55, 0.44, 0.32))
	a.viga(Vector3(6.38, 1.35, -14.95), Vector3(6.38, 1.75, -14.95),
		0.016, madeira, 6)
	a.caixa(Vector3(6.38, 1.8, -14.95), Vector3(0.05, 0.09, 0.16),
		Color(0.55, 0.56, 0.58))
	a.viga(Vector3(6.38, 1.4, -14.6), Vector3(6.38, 1.72, -14.6),
		0.012, Color(0.7, 0.71, 0.73), 6)
	a.caixa(Vector3(6.38, 1.55, -14.25), Vector3(0.03, 0.16, 0.5),
		Color(0.72, 0.73, 0.75), Basis(Vector3.RIGHT, 0.15))
	# Escada encostada + vassoura no canto norte.
	for lado_esc: float in [-1.0, 1.0]:
		a.viga(Vector3(6.3, 0.05, -12.85 + lado_esc * 0.2),
			Vector3(6.42, 2.3, -12.85 + lado_esc * 0.2),
			0.025, Color(0.75, 0.76, 0.78), 7)
	for i_degrau: int in 6:
		var ty: float = 0.35 + float(i_degrau) * 0.34
		a.viga(Vector3(6.3 + ty * 0.052, ty, -13.05),
			Vector3(6.3 + ty * 0.052, ty, -12.65),
			0.018, Color(0.7, 0.71, 0.73), 6)
	a.viga(Vector3(4.78, 0.05, -12.75), Vector3(4.7, 1.35, -12.68),
		0.016, madeira, 6)
	a.caixa(Vector3(4.79, 0.12, -12.76), Vector3(0.07, 0.24, 0.16),
		Color(0.8, 0.68, 0.4), Basis(Vector3.BACK, 0.1))
	d.caixa(Vector3(5.0, 0.25, -13.3), Vector3(0.4, 0.45, 0.9),
		Color(0.42, 0.4, 0.38), Basis(Vector3.UP, 0.7)
		* Basis(Vector3.BACK, 0.4))
	d.cilindro(Vector3(6.2, 0.12, -14.3), 0.33, 0.33, 0.2,
		Color(0.12, 0.11, 0.11), 16)

	# ---------- 16-17) Papagaio na varanda ------------------------
	var gaiola := Node3D.new()
	gaiola.name = "PapagaioVaranda"
	gaiola.position = Vector3(2.05, 1.62, -6.38)
	gaiola.set_meta("interacao", "papagaio")
	gaiola.set_meta("texto_interacao", "Olhar o papagaio")
	gaiola.set_meta("som_interacao", "papagaio_assobio")
	_meta_inspecao(gaiola, "Papagaio da varanda", "animal",
		"Um papagaio-verdadeiro na gaiola da varanda, "
		+ "olhando pra rua e assobiando de vez em quando.", false)
	gaiola.add_to_group("interativos_casa")
	_antes(gaiola)
	add_child(gaiola)
	var malha_gaiola := C.Malha.new()
	var cor_grade_g := Color(0.35, 0.37, 0.4)
	malha_gaiola.viga(Vector3(0, 0.62, -0.42), Vector3(0, 0.62, 0.0),
		0.02, Color(0.3, 0.28, 0.26), 6)  # suporte na parede
	malha_gaiola.viga(Vector3(0, 0.62, 0), Vector3(0, 0.42, 0),
		0.01, cor_grade_g, 5)
	for i_barra_g: int in 14:
		var ang_g: float = TAU * float(i_barra_g) / 14.0
		malha_gaiola.viga(Vector3(cos(ang_g) * 0.27, -0.32,
			sin(ang_g) * 0.27), Vector3(cos(ang_g) * 0.27, 0.3,
			sin(ang_g) * 0.27), 0.006, cor_grade_g, 4)
	for anel_y: float in [-0.32, -0.05, 0.3]:
		_vida_anel(malha_gaiola, Vector3(0, anel_y, 0), 0.27,
			cor_grade_g, "xz", 0.007)
	malha_gaiola.cilindro(Vector3(0, -0.36, 0), 0.29, 0.26, 0.07,
		Color(0.55, 0.42, 0.3), 16)
	malha_gaiola.cilindro(Vector3(0, 0.38, 0), 0.05, 0.27, 0.16,
		cor_grade_g, 14, Basis.IDENTITY, false)
	malha_gaiola.viga(Vector3(-0.24, -0.08, 0), Vector3(0.24, -0.08, 0),
		0.016, madeira, 7)  # poleiro
	malha_gaiola.cilindro(Vector3(0.2, -0.22, 0.14), 0.055, 0.04, 0.06,
		Color(0.75, 0.35, 0.28), 10)  # comedouro
	malha_gaiola.cilindro(Vector3(-0.2, -0.22, 0.14), 0.055, 0.04, 0.06,
		Color(0.35, 0.55, 0.75), 10)  # bebedouro
	var gaiola_mi: MeshInstance3D = malha_gaiola.fechar("GaiolaPapagaio",
		C.material_vertice("metal_pintado", 0.55, 0.4), false)
	gaiola.add_child(gaiola_mi)
	# O papagaio: corpo verde, peito amarelo, testa azul, bico curvo.
	var corpo_p := Node3D.new()
	corpo_p.name = "PapagaioCorpo"
	corpo_p.position = Vector3(0, -0.08, 0)
	gaiola.add_child(corpo_p)
	C.esfera(corpo_p, "CorpoPapagaio", Vector3(0, 0.1, 0), 0.085,
		Color(0.25, 0.62, 0.3), Vector3(0.85, 1.25, 0.95), false, 0.95)
	C.esfera(corpo_p, "PeitoPapagaio", Vector3(0, 0.07, 0.055), 0.062,
		Color(0.85, 0.78, 0.3), Vector3(0.8, 1.15, 0.6), false, 0.95)
	for lado_pe: float in [-1.0, 1.0]:
		C.cilindro(corpo_p, "PePapagaio",
			Vector3(lado_pe * 0.035, -0.01, 0.01), 0.008, 0.008, 0.05,
			Color(0.45, 0.42, 0.4), false, Vector3.ZERO, 6, 0.8)
	var cabeca_p := Node3D.new()
	cabeca_p.name = "PapagaioCabeca"
	cabeca_p.position = Vector3(0, 0.16, 0.02)
	corpo_p.add_child(cabeca_p)
	C.esfera(cabeca_p, "CabecaPapagaio", Vector3(0, 0.045, 0), 0.058,
		Color(0.3, 0.68, 0.34), Vector3(0.95, 1.0, 1.0), false, 0.95)
	C.esfera(cabeca_p, "TestaPapagaio", Vector3(0, 0.075, 0.038), 0.04,
		Color(0.25, 0.45, 0.85), Vector3(0.9, 0.7, 0.6), false, 0.95)
	C.cilindro(cabeca_p, "BicoPapagaio", Vector3(0, 0.03, 0.075),
		0.008, 0.026, 0.07, Color(0.35, 0.33, 0.32), false,
		Vector3(115, 0, 0), 9, 0.6)
	for lado_olho: float in [-1.0, 1.0]:
		C.esfera(cabeca_p, "OlhoPapagaio",
			Vector3(lado_olho * 0.042, 0.06, 0.038), 0.011,
			Color(0.08, 0.08, 0.09), Vector3.ONE, false, 0.35)
		C.esfera(cabeca_p, "AnelOlhoPapagaio",
			Vector3(lado_olho * 0.045, 0.06, 0.034), 0.017,
			Color(0.92, 0.9, 0.85), Vector3(0.5, 1, 1), false, 0.9)
	var asas_p: Dictionary = {}
	for lado_asa: float in [-1.0, 1.0]:
		var asa := Node3D.new()
		asa.name = "PapagaioAsa" + ("E" if lado_asa < 0 else "D")
		asa.position = Vector3(lado_asa * 0.055, 0.16, -0.01)
		corpo_p.add_child(asa)
		C.caixa(asa, "AsaPapagaio",
			Vector3(lado_asa * 0.045, -0.07, -0.03),
			Vector3(0.035, 0.17, 0.1), Color(0.2, 0.55, 0.42), false,
			Vector3(18, 0, lado_asa * 8), 0.95)
		asas_p["asa_e" if lado_asa < 0 else "asa_d"] = asa
	var cauda_p := Node3D.new()
	cauda_p.name = "PapagaioCauda"
	cauda_p.position = Vector3(0, 0.02, -0.06)
	cauda_p.rotation.x = 0.35
	corpo_p.add_child(cauda_p)
	C.caixa(cauda_p, "CaudaPapagaio", Vector3(0, -0.11, -0.03),
		Vector3(0.055, 0.24, 0.018), Color(0.22, 0.5, 0.55), false,
		Vector3.ZERO, 0.95)
	_marcar_isento(gaiola)
	_papagaio = {"corpo": corpo_p, "cabeca": cabeca_p,
		"asa_e": asas_p["asa_e"], "asa_d": asas_p["asa_d"],
		"cauda": cauda_p}
	# Depois: gaiola vazia tombada no quintal, portinha aberta.
	d.cilindro(Vector3(2.3, 0.3, -5.9), 0.28, 0.28, 0.62,
		Color(0.4, 0.4, 0.42), 12, Basis(Vector3.BACK, PI * 0.5))
	d.caixa(Vector3(2.62, 0.28, -5.62), Vector3(0.2, 0.26, 0.02),
		Color(0.45, 0.46, 0.48), Basis(Vector3.UP, 0.8))
	d.cilindro(Vector3(2.05, 0.08, -5.55), 0.055, 0.04, 0.06,
		Color(0.6, 0.35, 0.3), 10)

	# ---------- 18) Violão encostado na sala -----------------------
	var violao := Node3D.new()
	violao.name = "ViolaoSala"
	violao.position = Vector3(2.5, -0.04, -11.08)
	violao.rotation_degrees = Vector3(-13, -8, 0)
	violao.set_meta("interacao", "violao")
	violao.set_meta("texto_interacao", "Pegar o violão")
	violao.set_meta("som_interacao", "violao_acorde")
	_meta_inspecao(violao, "Violão da sala", "instrumento",
		"Violão de nylon bem cuidado, encostado na parede da sala.")
	violao.add_to_group("interativos_casa")
	_antes(violao)
	add_child(violao)
	var malha_violao := C.Malha.new()
	malha_violao.lathe([Vector2(0.001, 0.0), Vector2(0.17, 0.02),
		Vector2(0.205, 0.14), Vector2(0.16, 0.3), Vector2(0.185, 0.42),
		Vector2(0.15, 0.52), Vector2(0.05, 0.56)],
		Color(0.72, 0.52, 0.3), 20)
	malha_violao.cilindro(Vector3(0, 0.38, 0.012), 0.052, 0.052, 0.02,
		Color(0.12, 0.09, 0.07), 16, eixo_z)  # boca
	malha_violao.cilindro(Vector3(0, 0.38, 0.008), 0.066, 0.066, 0.012,
		Color(0.45, 0.3, 0.18), 16, eixo_z)  # roseta
	malha_violao.caixa(Vector3(0, 0.16, 0.014), Vector3(0.16, 0.035, 0.02),
		Color(0.25, 0.16, 0.1))  # cavalete
	malha_violao.caixa(Vector3(0, 0.78, -0.01), Vector3(0.055, 0.46, 0.03),
		Color(0.4, 0.28, 0.17))  # braço
	malha_violao.caixa(Vector3(0, 1.06, -0.01), Vector3(0.07, 0.14, 0.028),
		Color(0.32, 0.21, 0.13))  # mão
	for i_corda: int in 6:
		var cx_corda: float = -0.02 + float(i_corda) * 0.008
		malha_violao.viga(Vector3(cx_corda, 0.17, 0.03),
			Vector3(cx_corda * 0.7, 1.1, 0.012), 0.0016,
			Color(0.85, 0.84, 0.8), 4)
	for i_traste: int in 5:
		malha_violao.caixa(Vector3(0, 0.62 + float(i_traste) * 0.09,
			0.008), Vector3(0.055, 0.006, 0.006),
			Color(0.7, 0.71, 0.73))
	var violao_mi: MeshInstance3D = malha_violao.fechar("CorpoViolao",
		C.material_vertice("madeira", 0.55), false)
	violao_mi.scale = Vector3(1.0, 1.0, 0.42)
	violao.add_child(violao_mi)
	_marcar_isento(violao)
	# Depois: violão quebrado no chão da sala, cordas soltas.
	d.caixa(Vector3(2.45, 0.1, -10.75), Vector3(0.4, 0.07, 0.55),
		Color(0.5, 0.38, 0.26), Basis(Vector3.UP, 0.5))
	d.caixa(Vector3(2.75, 0.09, -10.45), Vector3(0.06, 0.04, 0.5),
		Color(0.36, 0.26, 0.17), Basis(Vector3.UP, -0.4))
	d.viga(Vector3(2.4, 0.14, -10.8), Vector3(2.85, 0.12, -10.3),
		0.003, Color(0.7, 0.7, 0.68), 4)

	# ---------- 19) Quadros examináveis ----------------------------
	_quadro_examinavel("QuadroPaisagemSala", Vector3(-4.32, 1.92, -9.85),
		90.0, Vector2(0.95, 0.7), Color(0.55, 0.42, 0.22),
		Color(0.55, 0.72, 0.85), Color(0.35, 0.55, 0.4),
		"Paisagem pintada à mão: o mar da Atalaia num fim de tarde.")
	_quadro_examinavel("QuadroQuarto2", Vector3(-1.02, 1.9, -17.35),
		-90.0, Vector2(0.8, 0.62), madeira_esc,
		Color(0.85, 0.72, 0.55), Color(0.5, 0.42, 0.35),
		"Foto antiga emoldurada do casal, ainda jovens.")
	_quadro_examinavel("QuadroCorredorSul", Vector3(-0.79, 1.85, -16.65),
		90.0, Vector2(0.55, 0.72), Color(0.4, 0.3, 0.2),
		Color(0.7, 0.8, 0.88), Color(0.45, 0.6, 0.45),
		"Desenho da casa feito a lápis, com o farol ao fundo.")

	# ---------- 19b) Foto da família em porta-retrato ---------------
	# Inspecionável na mesinha do sofá: moldura, passe-partout, foto
	# com a família na praia (silhuetas), vidro com reflexo e pé de
	# apoio. Depois: caído no chão, vidro trincado.
	for antes_f: bool in [true, false]:
		var retrato := Node3D.new()
		retrato.name = "FotoFamiliaPortaRetrato" \
			+ ("Antes" if antes_f else "Depois")
		if antes_f:
			retrato.position = Vector3(-1.14, 0.62, -10.34)
			retrato.rotation_degrees = Vector3(-8, 28, 0)
			_antes(retrato)
		else:
			retrato.position = Vector3(-1.05, 0.1, -10.05)
			retrato.rotation_degrees = Vector3(-82, 40, 6)
			_depois(retrato)
		retrato.set_meta("interacao", "foto")
		retrato.set_meta("texto_interacao", "Examinar foto")
		_meta_inspecao(retrato, "Foto da família", "foto",
			"A família inteira na praia, num fim de tarde de verão. "
			+ "Todo mundo rindo pra câmera.")
		add_child(retrato)
		var tinta_f: float = 1.0 if antes_f else 0.7
		C.caixa(retrato, "MolduraRetrato", Vector3.ZERO,
			Vector3(0.3, 0.24, 0.025), Color(0.42, 0.3, 0.19) * tinta_f,
			false, Vector3.ZERO, 0.6)
		C.caixa(retrato, "PassePartoutRetrato", Vector3(0, 0, 0.014),
			Vector3(0.26, 0.2, 0.008), Color(0.93, 0.91, 0.85) * tinta_f,
			false)
		C.caixa(retrato, "FotoCeu", Vector3(0, 0.045, 0.02),
			Vector3(0.23, 0.1, 0.006), Color(0.6, 0.78, 0.9) * tinta_f,
			false)
		C.caixa(retrato, "FotoAreia", Vector3(0, -0.055, 0.02),
			Vector3(0.23, 0.09, 0.006), Color(0.9, 0.82, 0.62) * tinta_f,
			false)
		C.caixa(retrato, "FotoMar", Vector3(0, -0.005, 0.021),
			Vector3(0.23, 0.035, 0.006), Color(0.3, 0.62, 0.72) * tinta_f,
			false)
		for i_pessoa: int in 4:
			var px_pessoa: float = -0.075 + float(i_pessoa) * 0.05
			var alt_pessoa: float = [0.085, 0.075, 0.095, 0.065][i_pessoa]
			C.esfera(retrato, "CabecaFoto",
				Vector3(px_pessoa, -0.01 + alt_pessoa, 0.026), 0.016,
				Color(0.72, 0.55, 0.42) * tinta_f,
				Vector3(1, 1.1, 0.4), false, 0.9)
			C.caixa(retrato, "CorpoFoto",
				Vector3(px_pessoa, -0.045 + alt_pessoa * 0.5, 0.026),
				Vector3(0.032, alt_pessoa, 0.008),
				[Color(0.75, 0.4, 0.35), Color(0.35, 0.5, 0.75),
				Color(0.4, 0.65, 0.45), Color(0.85, 0.7, 0.35)][
				i_pessoa] * tinta_f, false)
		C.caixa(retrato, "VidroRetrato", Vector3(-0.05, 0.02, 0.03),
			Vector3(0.05, 0.2, 0.004),
			Color(0.85, 0.92, 1.0, 0.35) if antes_f
			else Color(0.6, 0.65, 0.68), false, Vector3(0, 0, 24), 0.15)
		if not antes_f:
			_vida_viga(d, [Vector3(-1.12, 0.13, -10.12),
				Vector3(-1.02, 0.13, -10.02), Vector3(-0.95, 0.13, -10.1)],
				0.004, Color(0.75, 0.8, 0.82), 4)
		C.caixa(retrato, "PeRetrato", Vector3(0, -0.06, -0.06),
			Vector3(0.16, 0.16, 0.015), Color(0.35, 0.25, 0.16) * tinta_f,
			false, Vector3(38, 0, 0), 0.8)
		_marcar_isento(retrato)

	# ---------- 20) Chaveiro atrás da porta da frente --------------
	a.caixa(Vector3(-1.98, 1.58, -7.17), Vector3(0.34, 0.2, 0.025),
		madeira)
	for i_gancho: int in 3:
		var gx_chave: float = -2.1 + float(i_gancho) * 0.12
		a.viga(Vector3(gx_chave, 1.56, -7.15),
			Vector3(gx_chave, 1.52, -7.1), 0.008,
			Color(0.65, 0.58, 0.42), 5)
		_vida_anel(a, Vector3(gx_chave, 1.46, -7.11), 0.028,
			Color(0.72, 0.73, 0.75), "xz", 0.005)
		a.caixa(Vector3(gx_chave + 0.02, 1.36, -7.11),
			Vector3(0.025, 0.11, 0.008), Color(0.78, 0.7, 0.45),
			Basis(Vector3.BACK, 0.15))
	a.caixa(Vector3(-1.86, 1.38, -7.11), Vector3(0.05, 0.09, 0.02),
		Color(0.3, 0.45, 0.7))  # chaveiro de borracha

	# ---------- 21) Abajur de pé da sala + poço de luz --------------
	a.cilindro(Vector3(2.95, 0.05, -7.6), 0.16, 0.19, 0.05,
		Color(0.3, 0.28, 0.27), 14)
	a.cilindro(Vector3(2.95, 0.8, -7.6), 0.018, 0.018, 1.5,
		Color(0.45, 0.4, 0.34), 8)
	a.cilindro(Vector3(2.95, 1.62, -7.6), 0.17, 0.23, 0.3,
		Color(1.0, 0.87, 0.66), 16, Basis.IDENTITY, false)
	a.esfera(Vector3(2.95, 1.55, -7.6), 0.05, Color(1.0, 0.93, 0.78),
		Vector3.ONE, 10, 7)
	a.quad_gradiente(Vector3(4.32, 2.3, -8.15), Vector3(4.32, 2.3, -7.05),
		Vector3(4.32, 0.9, -7.05), Vector3(4.32, 0.9, -8.15),
		Color(0.92, 0.8, 0.6), Color(0.92, 0.8, 0.6),
		Color(0.86, 0.79, 0.68), Color(0.86, 0.79, 0.68))
	_colisao_antes("ColisaoAbajurPe", Vector3(2.95, 0.8, -7.6),
		Vector3(0.36, 1.6, 0.36))
	d.cilindro(Vector3(3.6, 0.14, -7.85), 0.17, 0.23, 0.3,
		Color(0.62, 0.56, 0.48), 12, Basis(Vector3.BACK, PI * 0.5))

	# ---------- 22) Manta com franjas no braço do sofá --------------
	a.caixa(Vector3(-1.68, 0.74, -9.2), Vector3(0.34, 0.07, 0.85),
		Color(0.68, 0.42, 0.3))
	a.caixa(Vector3(-1.52, 0.48, -9.2), Vector3(0.05, 0.5, 0.85),
		Color(0.62, 0.38, 0.27))
	a.caixa(Vector3(-1.84, 0.55, -9.2), Vector3(0.05, 0.34, 0.85),
		Color(0.64, 0.4, 0.29))
	for i_franja: int in 7:
		a.viga(Vector3(-1.52, 0.24, -9.56 + float(i_franja) * 0.12),
			Vector3(-1.5, 0.13, -9.56 + float(i_franja) * 0.12),
			0.006, Color(0.85, 0.72, 0.55), 4)
	a.caixa(Vector3(-1.68, 0.79, -9.2), Vector3(0.36, 0.02, 0.2),
		Color(0.85, 0.72, 0.5))

	# ---------- 23) Estante da sala: lombadas + vaso ----------------
	for i_lombada: int in 8:
		a.caixa(Vector3(-0.2 + float(i_lombada) * 0.13, 1.62, -10.82),
			Vector3(0.085, 0.36, 0.2),
			[Color(0.6, 0.32, 0.28), Color(0.32, 0.48, 0.62),
			Color(0.38, 0.58, 0.42), Color(0.82, 0.68, 0.34)][
			i_lombada % 4])
	a.cilindro(Vector3(0.3, 2.22, -11.02), 0.07, 0.1, 0.2,
		Color(0.62, 0.38, 0.28), 12)
	a.esfera(Vector3(0.3, 2.42, -11.02), 0.14, Color(0.3, 0.52, 0.3),
		Vector3(1.15, 0.8, 1.15), 10, 7)

	# ---------- 24) Rack da TV: streaming + cabos -------------------
	a.caixa(Vector3(-2.25, 0.62, -7.95), Vector3(0.2, 0.035, 0.14),
		Color(0.12, 0.12, 0.14))
	a.caixa(Vector3(-2.18, 0.625, -8.03), Vector3(0.025, 0.015, 0.01),
		Color(0.4, 0.85, 0.5))
	_vida_viga(a, [Vector3(-2.5, 0.72, -7.72), Vector3(-2.48, 0.4, -7.7),
		Vector3(-2.55, 0.12, -7.68), Vector3(-2.3, 0.09, -7.66)],
		0.011, Color(0.1, 0.1, 0.11), 5)
	_vida_viga(a, [Vector3(-2.95, 0.72, -7.72), Vector3(-3.0, 0.35, -7.7),
		Vector3(-2.9, 0.1, -7.67)], 0.009, Color(0.16, 0.16, 0.18), 5)

	# ---------- 25) Cortina da sala: abraçadeiras -------------------
	for lado_abr: float in [-1.0, 1.0]:
		var cx_abr: float = -3.1 + lado_abr * 0.82
		a.viga(Vector3(cx_abr, 1.45, -7.28),
			Vector3(cx_abr + lado_abr * 0.12, 1.38, -7.22),
			0.02, Color(0.62, 0.45, 0.28), 6)
		a.esfera(Vector3(cx_abr + lado_abr * 0.14, 1.36, -7.21),
			0.035, Color(0.72, 0.55, 0.32), Vector3.ONE, 10, 7)
		a.viga(Vector3(cx_abr + lado_abr * 0.14, 1.33, -7.21),
			Vector3(cx_abr + lado_abr * 0.16, 1.2, -7.2),
			0.01, Color(0.72, 0.55, 0.32), 5)

	# ---------- 26) Franjas do tapete da sala -----------------------
	for lado_franja: float in [-1.0, 1.0]:
		for i_fr: int in 9:
			var fx: float = -3.75 + float(i_fr) * 0.26
			a.viga(Vector3(fx, 0.1, -8.8 + lado_franja * 0.9),
				Vector3(fx + 0.02, 0.095, -8.8 + lado_franja * 1.02),
				0.006, Color(0.78, 0.64, 0.48), 4)

	# ---------- 27) Fruteira na mesa da cozinha ---------------------
	a.cilindro(Vector3(2.55, 0.8, -13.15), 0.2, 0.11, 0.1,
		Color(0.62, 0.4, 0.26), 16, Basis.IDENTITY, false)
	for fruta: Array in [
			[Vector3(2.45, 0.9, -13.2), Color(0.95, 0.6, 0.2)],
			[Vector3(2.64, 0.9, -13.08), Color(0.9, 0.35, 0.25)],
			[Vector3(2.55, 0.97, -13.16), Color(0.95, 0.75, 0.3)],
			[Vector3(2.62, 0.88, -13.26), Color(0.55, 0.75, 0.35)]]:
		a.esfera(fruta[0], 0.055, fruta[1], Vector3.ONE, 12, 9)
	_vida_viga(a, [Vector3(2.4, 0.92, -13.05), Vector3(2.52, 1.0, -13.1),
		Vector3(2.66, 0.94, -13.02)], 0.022, Color(0.95, 0.82, 0.3), 7)

	# ---------- 28) Chaleira na boca do fogão -----------------------
	a.cilindro(Vector3(3.98, 0.99, -11.78), 0.085, 0.105, 0.17,
		Color(0.72, 0.73, 0.75), 16)
	a.cilindro(Vector3(3.98, 1.1, -11.78), 0.05, 0.07, 0.05,
		Color(0.62, 0.63, 0.65), 12)
	a.viga(Vector3(3.9, 1.02, -11.7), Vector3(3.8, 1.12, -11.62),
		0.018, Color(0.7, 0.71, 0.73), 7)
	_vida_viga(a, [Vector3(4.06, 1.04, -11.85), Vector3(4.12, 1.2, -11.88),
		Vector3(3.98, 1.26, -11.8)], 0.013, Color(0.2, 0.19, 0.18), 6)
	d.cilindro(Vector3(3.3, 0.14, -11.7), 0.085, 0.105, 0.17,
		Color(0.5, 0.49, 0.48), 12, Basis(Vector3.BACK, PI * 0.5))

	# ---------- 29) Potes de mantimento na bancada ------------------
	for pote: Array in [
			[Vector2(4.12, -13.55), Color(0.88, 0.84, 0.74),
				Color(0.72, 0.35, 0.28)],
			[Vector2(4.14, -13.28), Color(0.8, 0.72, 0.6),
				Color(0.35, 0.55, 0.4)],
			[Vector2(4.1, -13.02), Color(0.92, 0.9, 0.86),
				Color(0.4, 0.55, 0.75)]]:
		var pp: Vector2 = pote[0]
		a.cilindro(Vector3(pp.x, 1.08, pp.y), 0.075, 0.08, 0.24,
			pote[1], 14)
		a.cilindro(Vector3(pp.x, 1.22, pp.y), 0.082, 0.082, 0.04,
			pote[2], 14)
		a.caixa(Vector3(pp.x - 0.078, 1.08, pp.y),
			Vector3(0.012, 0.1, 0.09), Color(0.94, 0.92, 0.86))

	# ---------- 30) Escorredor de talheres + copos virados ----------
	a.cilindro(Vector3(3.55, 1.02, -14.55), 0.055, 0.048, 0.13,
		Color(0.68, 0.7, 0.72), 12, Basis.IDENTITY, false)
	for i_talher: int in 4:
		a.viga(Vector3(3.53 + float(i_talher % 2) * 0.04, 1.06,
			-14.58 + float(i_talher / 2) * 0.05),
			Vector3(3.52 + float(i_talher % 2) * 0.05, 1.24,
			-14.6 + float(i_talher / 2) * 0.06), 0.007,
			Color(0.78, 0.79, 0.81), 5)
	for i_copo_v: int in 2:
		a.cilindro(Vector3(3.42, 1.01, -14.72 + float(i_copo_v) * 0.14),
			0.032, 0.038, 0.09, Color(0.78, 0.86, 0.9), 12)

	# ---------- 31) Bainha caída da toalha da mesa posta ------------
	a.caixa(Vector3(2.18, 0.58, -13.4), Vector3(0.03, 0.34, 1.25),
		Color(0.88, 0.84, 0.76))
	a.caixa(Vector3(2.18, 0.44, -13.4), Vector3(0.035, 0.06, 1.25),
		Color(0.72, 0.35, 0.3))
	a.caixa(Vector3(4.02, 0.58, -13.4), Vector3(0.03, 0.34, 1.25),
		Color(0.88, 0.84, 0.76))
	a.caixa(Vector3(4.02, 0.44, -13.4), Vector3(0.035, 0.06, 1.25),
		Color(0.72, 0.35, 0.3))

	# ---------- 32) Lixeira com pedal e saco virado -----------------
	a.caixa(Vector3(1.15, 0.56, -14.55), Vector3(0.3, 0.06, 0.3),
		Color(0.9, 0.9, 0.88))
	a.caixa(Vector3(1.15, 0.08, -14.32), Vector3(0.16, 0.035, 0.1),
		Color(0.4, 0.46, 0.47))

	# ---------- 33) Colcha dobrada + travesseiro amassado -----------
	a.caixa(Vector3(-3.55, 0.72, -13.05), Vector3(1.15, 0.09, 0.42),
		Color(0.5, 0.6, 0.68))
	a.caixa(Vector3(-3.55, 0.78, -13.05), Vector3(1.15, 0.03, 0.14),
		Color(0.82, 0.75, 0.6))
	a.esfera(Vector3(-3.3, 0.7, -14.35), 0.27,
		Color(0.9, 0.88, 0.84), Vector3(1.1, 0.45, 0.75), 12, 8)
	a.esfera(Vector3(-3.85, 0.68, -14.5), 0.24,
		Color(0.86, 0.84, 0.8), Vector3(1.0, 0.4, 0.7), 12, 8)

	# ---------- 34) Poster com fita e canto descolado ---------------
	s.caixa(Vector3(-4.28, 2.52, -14.52), Vector3(0.03, 0.09, 0.14),
		Color(0.9, 0.88, 0.78), Basis(Vector3.RIGHT, 0.5))
	s.caixa(Vector3(-4.28, 2.52, -13.84), Vector3(0.03, 0.09, 0.14),
		Color(0.9, 0.88, 0.78), Basis(Vector3.RIGHT, -0.5))
	a.caixa(Vector3(-4.26, 1.5, -13.82), Vector3(0.02, 0.22, 0.18),
		Color(0.82, 0.8, 0.76), Basis(Vector3.UP, -0.45))

	# ---------- 35) Mochila: bolso com garrafa + chaveiro -----------
	a.cilindro(Vector3(-1.88, 0.52, -13.18), 0.04, 0.045, 0.2,
		Color(0.3, 0.55, 0.75), 10)
	a.cilindro(Vector3(-1.88, 0.64, -13.18), 0.018, 0.018, 0.04,
		Color(0.2, 0.35, 0.55), 8)
	_vida_anel(a, Vector3(-2.18, 0.62, -13.42), 0.03,
		Color(0.72, 0.73, 0.75), "xz", 0.005)
	a.caixa(Vector3(-2.18, 0.52, -13.42), Vector3(0.045, 0.12, 0.015),
		Color(0.85, 0.5, 0.25), Basis(Vector3.BACK, 0.2))

	# ---------- 36) Cortina curta xadrez do quarto do Marley --------
	_janela_noite(a, d, Vector3(-4.3, 2.05, -13.1),
		Basis(Vector3.UP, PI * 0.5), 0.85, 0.8, Color(0.62, 0.42, 0.38))

	# ---------- 40) Banco de madeira no quintal ---------------------
	a.caixa(Vector3(-3.1, 0.46, -4.6), Vector3(1.5, 0.07, 0.42),
		madeira)
	a.caixa(Vector3(-3.1, 0.82, -4.82), Vector3(1.5, 0.09, 0.05),
		madeira)
	a.caixa(Vector3(-3.1, 0.62, -4.82), Vector3(1.5, 0.07, 0.05),
		madeira_esc)
	for lado_banco: float in [-1.0, 1.0]:
		a.caixa(Vector3(-3.1 + lado_banco * 0.65, 0.23, -4.6),
			Vector3(0.09, 0.46, 0.4), madeira_esc)
		a.caixa(Vector3(-3.1 + lado_banco * 0.65, 0.55, -4.82),
			Vector3(0.09, 0.85, 0.06), madeira_esc)
	a.esfera(Vector3(-3.45, 0.54, -4.6), 0.2, Color(0.65, 0.45, 0.35),
		Vector3(1.1, 0.4, 0.9), 12, 8)
	_colisao_antes("ColisaoBancoQuintal", Vector3(-3.1, 0.45, -4.65),
		Vector3(1.55, 0.9, 0.5))
	d.caixa(Vector3(-3.05, 0.22, -4.55), Vector3(1.45, 0.07, 0.4),
		Color(0.45, 0.36, 0.28), Basis(Vector3.UP, 0.18)
		* Basis(Vector3.BACK, 0.22))

	# ---------- 41) Samambaia pendurada na varanda ------------------
	a.viga(Vector3(-2.3, 2.75, -6.82), Vector3(-2.3, 2.42, -6.62),
		0.01, Color(0.4, 0.38, 0.36), 5)
	a.cilindro(Vector3(-2.3, 2.34, -6.6), 0.16, 0.11, 0.18,
		Color(0.62, 0.4, 0.28), 14, Basis.IDENTITY, false)
	for i_folha_s: int in 9:
		var ang_s: float = TAU * float(i_folha_s) / 9.0
		_vida_viga(a, [Vector3(-2.3, 2.44, -6.6),
			Vector3(-2.3 + cos(ang_s) * 0.24, 2.5,
				-6.6 + sin(ang_s) * 0.24),
			Vector3(-2.3 + cos(ang_s) * 0.34, 2.28,
				-6.6 + sin(ang_s) * 0.34)], 0.016,
			Color(0.28, 0.52, 0.3).lightened(0.05 * float(i_folha_s % 3)),
			5)
	d.cilindro(Vector3(-2.25, 0.1, -6.35), 0.16, 0.11, 0.18,
		Color(0.5, 0.38, 0.3), 12, Basis(Vector3.BACK, PI * 0.5))

	# ---------- 42) Torneira do quintal: registro + poça ------------
	s.cilindro(Vector3(-4.28, 1.08, -5.2), 0.05, 0.05, 0.035,
		Color(0.72, 0.35, 0.28), 10, eixo_x)
	a.cilindro(Vector3(-3.95, 0.075, -5.2), 0.3, 0.34, 0.012,
		Color(0.35, 0.45, 0.5), 16)
	a.cilindro(Vector3(-3.7, 0.073, -5.05), 0.16, 0.19, 0.01,
		Color(0.38, 0.48, 0.52), 14)

	# ---------- 43) Portão: cadeado, corrente, cartas ---------------
	a.caixa(Vector3(0.92, 0.82, -2.82), Vector3(0.09, 0.12, 0.045),
		Color(0.72, 0.62, 0.35))
	_vida_anel(a, Vector3(0.92, 0.92, -2.82), 0.045,
		Color(0.62, 0.63, 0.65), "xz", 0.01)
	_vida_viga(a, [Vector3(0.78, 0.95, -2.84), Vector3(0.92, 0.86, -2.82),
		Vector3(1.04, 0.95, -2.84)], 0.012, Color(0.55, 0.56, 0.58), 5)
	a.caixa(Vector3(1.35, 1.12, -2.68), Vector3(0.26, 0.03, 0.16),
		Color(0.93, 0.91, 0.85), Basis(Vector3.RIGHT, -0.35))
	a.caixa(Vector3(1.3, 1.1, -2.7), Vector3(0.2, 0.025, 0.13),
		Color(0.88, 0.85, 0.78), Basis(Vector3.RIGHT, -0.2))

	# ---------- 44) Barra de pintura na fachada ---------------------
	s.caixa(Vector3(-3.1, 0.42, -6.83), Vector3(2.75, 0.72, 0.03),
		Color(0.45, 0.58, 0.55))
	s.caixa(Vector3(3.2, 0.42, -6.83), Vector3(2.55, 0.72, 0.03),
		Color(0.45, 0.58, 0.55))
	s.caixa(Vector3(0.72, 0.42, -6.83), Vector3(2.3, 0.72, 0.03),
		Color(0.45, 0.58, 0.55))
	s.caixa(Vector3(0, 0.8, -6.82), Vector3(9.2, 0.05, 0.03),
		Color(0.38, 0.5, 0.47))

	# ---------- 45) Tanque de lavar no fundo da garagem -------------
	a.caixa(Vector3(6.15, 0.45, -16.9), Vector3(0.55, 0.85, 0.7),
		Color(0.78, 0.77, 0.74))
	a.caixa(Vector3(6.15, 0.9, -16.9), Vector3(0.48, 0.08, 0.62),
		Color(0.62, 0.72, 0.76))
	a.viga(Vector3(6.38, 1.25, -16.9), Vector3(6.38, 1.05, -16.9),
		0.016, Color(0.7, 0.71, 0.73), 7)
	a.viga(Vector3(6.38, 1.05, -16.9), Vector3(6.22, 1.02, -16.9),
		0.014, Color(0.7, 0.71, 0.73), 7)
	a.cilindro(Vector3(5.75, 0.18, -16.55), 0.16, 0.13, 0.32,
		Color(0.35, 0.5, 0.7), 14, Basis.IDENTITY, false)
	_colisao_antes("ColisaoTanque", Vector3(6.15, 0.45, -16.9),
		Vector3(0.58, 0.9, 0.74))

	# ---------- 47) Sombra de contato dos móveis novos --------------
	var cor_contato := Color(0.32, 0.29, 0.25)
	for contato: Array in [
			[Vector3(-2.7, 0.072, -17.2), Vector3(1.75, 0.012, 2.25)],
			[Vector3(3.82, 0.072, -17.2), Vector3(1.18, 0.012, 2.25)],
			[Vector3(-4.08, 0.072, -15.95), Vector3(0.78, 0.012, 1.75)],
			[Vector3(1.5, 0.072, -17.85), Vector3(1.35, 0.012, 0.8)],
			[Vector3(2.35, 0.072, -15.48), Vector3(1.5, 0.012, 0.54)],
			[Vector3(-0.48, 0.078, -17.95), Vector3(0.62, 0.012, 0.78)],
			[Vector3(5.55, 0.072, -15.95), Vector3(1.95, 0.012, 4.1)],
			[Vector3(2.95, 0.072, -7.6), Vector3(0.55, 0.012, 0.55)],
			[Vector3(-3.1, 0.072, -4.65), Vector3(1.7, 0.012, 0.7)]]:
		a.caixa(contato[0], contato[1], cor_contato)

	# ---------- 48) Desgaste sutil do anexo -------------------------
	for faixa_r: Array in [
			[Vector3(-2.7, 0.13, -18.23), Vector3(3.4, 0.14, 0.04)],
			[Vector3(2.7, 0.13, -18.23), Vector3(3.4, 0.14, 0.04)],
			[Vector3(-4.33, 0.13, -16.7), Vector3(0.04, 0.14, 3.3)],
			[Vector3(4.33, 0.13, -16.7), Vector3(0.04, 0.14, 3.3)],
			[Vector3(6.43, 0.13, -15.4), Vector3(0.04, 0.14, 5.9)]]:
		s.caixa(faixa_r[0], faixa_r[1], Color(0.55, 0.48, 0.4))
		s.caixa(faixa_r[0] + Vector3(0, -0.045, 0),
			Vector3(faixa_r[1].x, 0.05, faixa_r[1].z),
			Color(0.44, 0.39, 0.33))
	# Marca de mão junto às maçanetas novas + trinca fina no corredor.
	a.caixa(Vector3(-0.78, 1.05, -15.32), Vector3(0.02, 0.16, 0.12),
		Color(0.8, 0.75, 0.66))
	a.caixa(Vector3(0.78, 1.05, -15.95), Vector3(0.02, 0.16, 0.12),
		Color(0.8, 0.75, 0.66))
	_vida_viga(s, [Vector3(-0.79, 2.6, -16.9), Vector3(-0.79, 2.3, -16.82),
		Vector3(-0.79, 2.05, -16.9), Vector3(-0.79, 1.85, -16.84)],
		0.005, Color(0.6, 0.55, 0.48), 4)
	# Entulho curado do anexo depois (cantos, fora das portas).
	for pilha: Array in [
			[Vector2(-4.0, -18.0)], [Vector2(4.0, -15.6)],
			[Vector2(-3.9, -15.6)], [Vector2(1.35, -18.0)]]:
		var pp2: Vector2 = pilha[0]
		d.caixa(Vector3(pp2.x, 0.22, pp2.y), Vector3(0.7, 0.4, 0.6),
			Color(0.52, 0.48, 0.43), Basis(Vector3.UP, pp2.x))
		d.caixa(Vector3(pp2.x + 0.15, 0.48, pp2.y - 0.1),
			Vector3(0.45, 0.25, 0.4), Color(0.47, 0.43, 0.39),
			Basis(Vector3.UP, -pp2.x * 0.7))

	# Fecha as 3 malhas fundidas por era (sem sombra, faixa curta).
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_antes := Node3D.new()
	raiz_antes.name = "Casa200AntesRaiz"
	_antes(raiz_antes)
	add_child(raiz_antes)
	var mi_antes: MeshInstance3D = a.fechar("Casa200Antes", mat_vida,
		false)
	mi_antes.set_meta("otim_isento", true)
	mi_antes.set_meta("nao_fundir", true)
	mi_antes.visibility_range_end = 48.0
	mi_antes.visibility_range_end_margin = 6.0
	raiz_antes.add_child(mi_antes)
	var mi_sempre: MeshInstance3D = s.fechar("Casa200Sempre", mat_vida,
		false)
	mi_sempre.set_meta("otim_isento", true)
	mi_sempre.visibility_range_end = 48.0
	mi_sempre.visibility_range_end_margin = 6.0
	add_child(mi_sempre)
	var raiz_depois := Node3D.new()
	raiz_depois.name = "Casa200DepoisRaiz"
	_depois(raiz_depois)
	add_child(raiz_depois)
	var mi_depois: MeshInstance3D = d.fechar("Casa200Depois", mat_vida,
		false)
	mi_depois.set_meta("otim_isento", true)
	mi_depois.set_meta("nao_fundir", true)
	mi_depois.visibility_range_end = 48.0
	mi_depois.visibility_range_end_margin = 6.0
	raiz_depois.add_child(mi_depois)

## Tráfego da rua viva + feixe do farol (só era antes): carros e
## moto passam na Josino com farol aceso; o feixe do farol gira
## devagar sobre o bairro. Sem colisão (rua é cenário à noite).
func _atualizar_rua_viva(delta: float) -> void:
	if not era_antes:
		return
	for veiculo: Dictionary in _trafego_rua:
		var no := veiculo["no"] as Node3D
		if no == null or not is_instance_valid(no):
			continue
		no.position.x += float(veiculo["velocidade"]) * delta
		if no.position.x > 62.0:
			no.position.x = -30.0
		elif no.position.x < -30.0:
			no.position.x = 62.0
	if _feixe_farol != null and is_instance_valid(_feixe_farol):
		_feixe_farol.rotation.y += delta * 0.22


## ================================================================
## SEGUNDO ANDAR + SACADA + RUA VIVA (rodada 200, ampliação 01:09):
## escada interna na faixa leste da sala, estar superior com sacada
## frontal e janela ampla vendo a Farolândia de cima (farol longe
## com feixe girando), crianças brincando, pessoa com cachorro e
## tráfego noturno. Luz: noite azulada pelas janelas + pontos
## práticos quentes (abajur), contraste íntimo — sem banho quente.
## Depois: paredes do 2º andar quebradas baixas, sacada sem grade.
## ================================================================
func _casa_segundo_andar_200() -> void:
	var a := C.Malha.new()
	var s := C.Malha.new()
	var d := C.Malha.new()
	var parede := Color(0.84, 0.78, 0.68)
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)

	# ---------- Escada interna (sala leste, sobe pro sul) ----------
	# 15 degraus de madeira com colisão, espelho fechado, corrimão.
	for i_degrau: int in 15:
		var dz: float = -7.85 - float(i_degrau) * 0.24
		var dy: float = 0.1 + float(i_degrau) * 0.2
		C.caixa(self, "DegrauEscada", Vector3(3.95, dy, dz),
			Vector3(0.88, 0.09, 0.27), Color(0.58, 0.44, 0.3), true,
			Vector3.ZERO, 0.75, 0.0, 0.0, 0.0, "madeira")
		s.caixa(Vector3(3.95, dy - 0.1, dz + 0.1),
			Vector3(0.88, 0.12, 0.04), madeira_esc)
	# Viga lateral inclinada + armário embaixo da escada.
	s.caixa(Vector3(3.52, 1.42, -9.55), Vector3(0.05, 0.17, 4.1),
		madeira, Basis(Vector3.RIGHT, -0.69))
	a.caixa(Vector3(3.95, 0.75, -10.85), Vector3(0.8, 1.5, 0.06),
		Color(0.8, 0.76, 0.68))
	a.esfera(Vector3(3.68, 0.75, -10.8), 0.03,
		Color(0.65, 0.58, 0.42), Vector3.ONE, 10, 7)
	# Corrimão com balaústres (antes); depois quebrado no chão.
	_vida_viga(a, [Vector3(3.52, 1.05, -7.7), Vector3(3.52, 2.0, -9.5),
		Vector3(3.52, 3.95, -11.35)], 0.03, madeira, 7)
	for i_balaustre: int in 8:
		var bz: float = -7.95 - float(i_balaustre) * 0.46
		var by: float = 0.35 + float(i_balaustre) * 0.38
		a.viga(Vector3(3.52, by, bz), Vector3(3.52, by + 0.85, bz),
			0.016, madeira_esc, 6)
	a.cilindro(Vector3(3.52, 0.55, -7.68), 0.045, 0.055, 1.1,
		madeira_esc, 10)
	a.esfera(Vector3(3.52, 1.14, -7.68), 0.06, madeira,
		Vector3.ONE, 12, 9)
	# Guarda-corpo do vão no 2º andar (antes).
	_vida_viga(a, [Vector3(3.52, 4.05, -11.35),
		Vector3(3.52, 4.05, -7.5)], 0.03, madeira, 7)
	for i_guarda: int in 9:
		a.viga(Vector3(3.52, 3.15, -11.2 + float(i_guarda) * 0.45),
			Vector3(3.52, 4.05, -11.2 + float(i_guarda) * 0.45),
			0.015, madeira_esc, 6)
	d.viga(Vector3(3.2, 0.12, -8.6), Vector3(3.45, 0.12, -10.4),
		0.03, Color(0.42, 0.34, 0.26), 6)
	d.caixa(Vector3(3.95, 0.35, -10.6), Vector3(0.7, 0.5, 0.5),
		Color(0.5, 0.46, 0.42), Basis(Vector3.UP, 0.4))

	# ---------- Paredes do 2º andar --------------------------------
	# Base quebrada nas duas eras (depois é o que resta); parte alta
	# só-antes. Frente com porta da sacada + janela ampla.
	for seg: Array in [
			[Vector3(-4.5, 3.55, -11), Vector3(0.3, 0.85, 8.0)],
			[Vector3(4.5, 3.55, -11), Vector3(0.3, 0.85, 8.0)],
			[Vector3(0, 3.55, -15), Vector3(9.3, 0.85, 0.3)],
			[Vector3(-2.75, 3.55, -7), Vector3(3.5, 0.85, 0.3)],
			[Vector3(3.4, 3.55, -7), Vector3(2.2, 0.85, 0.3)]]:
		_parede("SegundoAndarBase", seg[0], seg[1], parede)
	var raiz_alto := Node3D.new()
	raiz_alto.name = "SegundoAndarAntes"
	_antes(raiz_alto)
	add_child(raiz_alto)
	for seg_alto: Array in [
			[Vector3(-4.5, 4.98, -11), Vector3(0.3, 2.05, 8.0)],
			[Vector3(4.5, 4.98, -11), Vector3(0.3, 2.05, 8.0)],
			[Vector3(0, 4.98, -15), Vector3(9.3, 2.05, 0.3)],
			# Frente: esquerda da porta, entre porta/janela, direita.
			[Vector3(-2.75, 4.98, -7), Vector3(3.5, 2.05, 0.3)],
			[Vector3(0.2, 4.98, -7), Vector3(0.6, 2.05, 0.3)],
			[Vector3(3.4, 4.98, -7), Vector3(2.2, 2.05, 0.3)],
			# Verga/peitoril da janela ampla (x0,5..2,3, y3,95..5,45).
			[Vector3(1.4, 5.72, -7), Vector3(1.8, 0.56, 0.3)],
			[Vector3(1.4, 3.72, -7), Vector3(1.8, 0.5, 0.3)],
			# Verga da porta da sacada (x-1,0..-0,1).
			[Vector3(-0.55, 5.62, -7), Vector3(0.9, 0.76, 0.3)]]:
		var seg_no: Node3D = C.caixa(raiz_alto, "ParedeSegundoAndar",
			seg_alto[0], seg_alto[1], parede, true, Vector3.ZERO,
			0.94, 0.0, 0.0, 0.0, "tinta")
		seg_no.set_meta("otim_isento", true)
	# Forro do 2º andar (antes) sob o telhado novo.
	var forro2: Node3D = C.caixa(raiz_alto, "ForroSegundoAndar",
		Vector3(0, 5.98, -11), Vector3(9.2, 0.09, 8.2),
		Color(0.86, 0.83, 0.77), false)
	C.definir_material(forro2, Visual.material_superficie(
		"tinta", Color(0.86, 0.83, 0.77), 2.2))
	forro2.set_meta("otim_isento", true)
	# Janela ampla: caixilho, vidro transparente pra ver a rua/noite,
	# cortina lateral aberta. Nó nomeado p/ encenação do café.
	var janela_ampla := Node3D.new()
	janela_ampla.name = "JanelaAmplaSegundoAndar"
	janela_ampla.position = Vector3(1.4, 4.7, -7)
	janela_ampla.set_meta("interacao", "janela")
	janela_ampla.set_meta("texto_interacao", "Olhar a Farolândia")
	_meta_inspecao(janela_ampla, "Janela do segundo andar", "janela",
		"A Farolândia à noite, a rua viva lá embaixo e o farol "
		+ "bem longe, varrendo a escuridão com o feixe.", false)
	_antes(janela_ampla)
	add_child(janela_ampla)
	var cor_caix2 := Color(0.82, 0.79, 0.72)
	for lado_j2: float in [-1.0, 1.0]:
		C.caixa(janela_ampla, "CaixilhoJanelaAmpla",
			Vector3(lado_j2 * 0.92, 0, 0), Vector3(0.08, 1.6, 0.1),
			cor_caix2, false)
		C.caixa(janela_ampla, "CaixilhoJanelaAmpla",
			Vector3(0, lado_j2 * 0.78, 0), Vector3(1.9, 0.08, 0.1),
			cor_caix2, false)
	C.caixa(janela_ampla, "TravessaJanelaAmpla", Vector3.ZERO,
		Vector3(0.05, 1.5, 0.06), cor_caix2.darkened(0.06), false)
	C.caixa(janela_ampla, "VidroJanelaAmpla", Vector3(0, 0, -0.02),
		Vector3(1.8, 1.5, 0.02), Color(0.55, 0.7, 0.95, 0.16), false,
		Vector3.ZERO, 0.12, 0.3)
	C.caixa(janela_ampla, "PeitorilJanelaAmpla", Vector3(0, -0.85, 0.08),
		Vector3(2.05, 0.06, 0.26), Color(0.8, 0.76, 0.68), false)
	for lado_cort2: float in [-1.0, 1.0]:
		for i_prega2: int in 3:
			C.caixa(janela_ampla, "CortinaJanelaAmpla",
				Vector3(lado_cort2 * (0.98 + float(i_prega2) * 0.07),
					0.02, 0.16), Vector3(0.07, 1.72, 0.035),
				Color(0.62, 0.55, 0.48).darkened(
					0.06 * float(i_prega2)), false)
	_marcar_isento(janela_ampla)
	# Janelas laterais/fundo do 2º andar com noite lá fora.
	_janela_noite(a, d, Vector3(-4.34, 4.85, -11),
		Basis(Vector3.UP, PI * 0.5), 1.1, 1.05, Color(0.58, 0.52, 0.46))
	_janela_noite(a, d, Vector3(4.34, 4.85, -13.2),
		Basis(Vector3.UP, -PI * 0.5), 1.1, 1.05, Color(0.58, 0.52, 0.46))
	_janela_noite(a, d, Vector3(-2.2, 4.85, -14.84), Basis.IDENTITY,
		1.1, 1.05, Color(0.55, 0.6, 0.55))

	# ---------- Sacada frontal --------------------------------------
	C.caixa(self, "LajeSacada", Vector3(-0.6, 3.06, -6.42),
		Vector3(6.0, 0.14, 1.16), Color(0.66, 0.62, 0.56), true,
		Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "concreto")
	for pilar_x: float in [-3.45, 2.25]:
		C.caixa(self, "PilarSacada", Vector3(pilar_x, 1.5, -5.98),
			Vector3(0.24, 3.0, 0.24), parede, true, Vector3.ZERO,
			0.94, 0.0, 0.0, 0.0, "tinta")
	# Grade da sacada (antes) + corrimão de madeira.
	for i_grade_s: int in 25:
		var gx_s: float = -3.5 + float(i_grade_s) * 0.24
		a.viga(Vector3(gx_s, 3.16, -5.92), Vector3(gx_s, 4.08, -5.92),
			0.013, Color(0.22, 0.23, 0.25), 5)
	_vida_viga(a, [Vector3(-3.55, 4.12, -5.92), Vector3(2.35, 4.12, -5.92)],
		0.035, madeira, 7)
	for lado_sac: float in [-3.55, 2.35]:
		for i_grade_l: int in 4:
			var gz_s: float = -6.85 + float(i_grade_l) * 0.3
			a.viga(Vector3(lado_sac, 3.16, gz_s),
				Vector3(lado_sac, 4.08, gz_s), 0.013,
				Color(0.22, 0.23, 0.25), 5)
		_vida_viga(a, [Vector3(lado_sac, 4.12, -6.95),
			Vector3(lado_sac, 4.12, -5.92)], 0.035, madeira, 7)
	# Colisão invisível? Não: grade com colisão fina nas duas eras
	# (depois resta a mureta quebrada, ninguém cai da laje).
	_colisao_antes("ColisaoGradeSacada", Vector3(-0.6, 3.65, -5.92),
		Vector3(6.0, 1.05, 0.1))
	s.caixa(Vector3(-0.6, 3.32, -5.92), Vector3(6.0, 0.38, 0.12),
		Color(0.78, 0.72, 0.63))
	var corpo_mureta := StaticBody3D.new()
	corpo_mureta.name = "ColisaoMuretaSacada"
	corpo_mureta.position = Vector3(-0.6, 3.5, -5.92)
	var forma_mureta := BoxShape3D.new()
	forma_mureta.size = Vector3(6.0, 0.75, 0.12)
	var cs_mureta := CollisionShape3D.new()
	cs_mureta.shape = forma_mureta
	corpo_mureta.add_child(cs_mureta)
	add_child(corpo_mureta)
	# Porta da sacada que abre + tapete e cadeiras de varanda.
	_porta_casa("PortaSacada", Vector3(-0.98, 3.13, -7.0), 0.86,
		0.0, -1.0, madeira)
	a.caixa(Vector3(-0.6, 3.16, -6.45), Vector3(2.6, 0.03, 0.85),
		Color(0.52, 0.44, 0.38))
	for cadeira_x: float in [-2.5, 1.55]:
		a.caixa(Vector3(cadeira_x, 3.55, -6.55),
			Vector3(0.52, 0.06, 0.48), madeira)
		a.caixa(Vector3(cadeira_x, 3.95, -6.78),
			Vector3(0.52, 0.75, 0.05), madeira)
		for px_cad_s: float in [-0.22, 0.22]:
			for pz_cad_s: float in [-0.2, 0.2]:
				a.cilindro(Vector3(cadeira_x + px_cad_s, 3.33,
					-6.55 + pz_cad_s), 0.022, 0.02, 0.44,
					madeira_esc, 7)
	# Mesinha da sacada + xícara de café (nó p/ encenação pós-janta).
	a.cilindro(Vector3(0.55, 3.45, -6.5), 0.3, 0.3, 0.04, madeira, 16)
	a.cilindro(Vector3(0.55, 3.28, -6.5), 0.035, 0.05, 0.32,
		madeira_esc, 10)
	var xicara := Node3D.new()
	xicara.name = "XicaraCafeSacada"
	xicara.position = Vector3(0.48, 3.5, -6.45)
	xicara.set_meta("interacao", "xicara_cafe")
	xicara.set_meta("texto_interacao", "Pegar a xícara de café")
	_meta_inspecao(xicara, "Xícara de café", "xicara",
		"Café ainda quente, soltando um fio de vapor na noite fria.")
	_antes(xicara)
	add_child(xicara)
	C.cilindro(xicara, "PiresXicara", Vector3(0, 0.008, 0), 0.055,
		0.04, 0.014, Color(0.93, 0.92, 0.9), 16, Vector3.ZERO, 0.35)
	C.cilindro(xicara, "CorpoXicara", Vector3(0, 0.045, 0), 0.042,
		0.032, 0.06, Color(0.95, 0.94, 0.92), 16, Vector3.ZERO, 0.35)
	C.cilindro(xicara, "CafeXicara", Vector3(0, 0.072, 0), 0.038,
		0.038, 0.008, Color(0.16, 0.09, 0.05), 16, Vector3.ZERO, 0.25)
	_vida_anel_xicara(xicara)
	_marcar_isento(xicara)
	# Vapor do café (partículas suaves, só antes).
	var vapor: GPUParticles3D = _particulas_esfera(xicara,
		"VaporCafe", Vector3(0, 0.1, 0), 10, 1.6, 12.0,
		Color(0.9, 0.93, 1.0, 0.16), 0.016, 8, Vector3(0, 0.12, 0),
		0.25, 0.05, 0.1, Vector3(0, 0.05, 0), 1.0, 2.2)
	vapor.emitting = false  # aplicar_era liga na era antes

	# ---------- Estar superior ---------------------------------------
	# Sofá pequeno virado pra sacada, mesa de centro, tapete,
	# estante baixa, abajur prático quente e o azul da janela ampla.
	a.caixa(Vector3(-1.6, 3.42, -9.3), Vector3(1.9, 0.55, 0.85),
		Color(0.42, 0.48, 0.55))
	a.caixa(Vector3(-1.6, 3.78, -9.62), Vector3(1.9, 0.55, 0.22),
		Color(0.38, 0.44, 0.51))
	for lado_braco: float in [-1.0, 1.0]:
		a.caixa(Vector3(-1.6 + lado_braco * 0.98, 3.62, -9.3),
			Vector3(0.22, 0.75, 0.85), Color(0.4, 0.46, 0.53))
	a.esfera(Vector3(-2.05, 3.72, -9.45), 0.24, Color(0.72, 0.52, 0.38),
		Vector3(1.0, 0.85, 0.55), 12, 8)
	a.caixa(Vector3(-1.6, 3.16, -8.35), Vector3(2.4, 0.03, 1.5),
		Color(0.5, 0.42, 0.46))
	a.caixa(Vector3(-1.6, 3.48, -8.35), Vector3(1.05, 0.06, 0.55),
		madeira)
	for px_mesa2: float in [-2.05, -1.15]:
		for pz_mesa2: float in [-8.55, -8.15]:
			a.cilindro(Vector3(px_mesa2, 3.3, pz_mesa2), 0.025, 0.022,
				0.34, madeira_esc, 7)
	a.caixa(Vector3(-1.75, 3.54, -8.4), Vector3(0.3, 0.045, 0.22),
		Color(0.35, 0.5, 0.62), Basis(Vector3.UP, 0.3))
	_colisao_antes("ColisaoSofaSuperior", Vector3(-1.6, 3.5, -9.3),
		Vector3(2.15, 0.85, 0.95))
	# Canto de leitura: poltrona + abajur de pé prático.
	a.caixa(Vector3(-3.7, 3.42, -12.6), Vector3(0.8, 0.55, 0.8),
		Color(0.55, 0.42, 0.34), Basis(Vector3.UP, 0.5))
	a.caixa(Vector3(-3.85, 3.8, -12.85), Vector3(0.8, 0.6, 0.2),
		Color(0.5, 0.38, 0.31), Basis(Vector3.UP, 0.5))
	a.cilindro(Vector3(-4.05, 3.16, -11.7), 0.15, 0.18, 0.05,
		Color(0.3, 0.28, 0.27), 14)
	a.cilindro(Vector3(-4.05, 3.9, -11.7), 0.016, 0.016, 1.45,
		Color(0.45, 0.4, 0.34), 8)
	a.cilindro(Vector3(-4.05, 4.72, -11.7), 0.16, 0.22, 0.28,
		Color(1.0, 0.86, 0.64), 16, Basis.IDENTITY, false)
	_luz_omni(Vector3(-4.0, 4.6, -11.65), Color(1.0, 0.8, 0.55),
		0.6, 3.8, 1.7, 1, "LuzAbajurSuperior")
	# Azul da noite entrando pela janela ampla e pela sacada.
	_luz_omni(Vector3(1.2, 4.8, -7.7), Color(0.45, 0.62, 0.95),
		0.45, 4.5, 1.6, 1, "LuzNoiteSacada")
	_luz_omni(Vector3(-0.6, 4.4, -6.2), Color(0.5, 0.66, 0.98),
		0.35, 4.0, 1.6, 1, "LuzNoiteVaranda")
	var feixe_azul: Node3D = Visual.feixe(raiz_alto,
		Vector3(1.4, 4.9, -7.1), Vector3(-0.25, -0.55, -1.0),
		3.2, 1.5, 0.3, Color(0.55, 0.72, 1.0, 0.1))
	feixe_azul.name = "FeixeAzulJanelaAmpla"
	# Estante baixa + caixas de mudança no fundo do estar.
	a.caixa(Vector3(2.6, 3.68, -14.55), Vector3(1.6, 1.1, 0.36),
		madeira_esc)
	for i_livro2: int in 8:
		a.caixa(Vector3(2.0 + float(i_livro2) * 0.15, 3.85, -14.48),
			Vector3(0.1, 0.36, 0.24),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.35, 0.55, 0.4), Color(0.8, 0.65, 0.3)][i_livro2 % 4])
	a.caixa(Vector3(-3.8, 3.42, -14.4), Vector3(0.65, 0.55, 0.65),
		Color(0.66, 0.52, 0.36), Basis(Vector3.UP, 0.12))
	a.caixa(Vector3(-3.75, 3.92, -14.42), Vector3(0.55, 0.45, 0.55),
		Color(0.6, 0.47, 0.33), Basis(Vector3.UP, -0.08))
	_colisao_antes("ColisaoEstanteSuperior", Vector3(2.6, 3.68, -14.55),
		Vector3(1.65, 1.1, 0.4))
	# Depois: estar destruído, entulho na laje, sacada sem cadeiras.
	d.caixa(Vector3(-1.7, 3.4, -9.2), Vector3(1.85, 0.5, 0.85),
		Color(0.36, 0.38, 0.4), Basis(Vector3.UP, 0.14)
		* Basis(Vector3.BACK, 0.06))
	d.caixa(Vector3(0.8, 3.35, -12.5), Vector3(1.1, 0.45, 0.9),
		Color(0.52, 0.48, 0.43), Basis(Vector3.UP, 0.5))
	d.caixa(Vector3(-2.8, 3.32, -13.8), Vector3(0.9, 0.4, 0.8),
		Color(0.47, 0.43, 0.39), Basis(Vector3.UP, -0.35))
	d.caixa(Vector3(1.6, 3.3, -6.45), Vector3(0.55, 0.35, 0.5),
		Color(0.5, 0.46, 0.42), Basis(Vector3.UP, 0.7))

	# ---------- Farol longe com feixe girando (antes) ---------------
	var luz_farol := Node3D.new()
	luz_farol.name = "LuzFarolAntes"
	luz_farol.position = Vector3(63, 29.2, 33)
	_antes(luz_farol)
	add_child(luz_farol)
	C.esfera(luz_farol, "LampadaFarol", Vector3.ZERO, 0.55,
		Color(1.0, 0.95, 0.8), Vector3.ONE, false, 0.3)
	(luz_farol.get_child(0).get_child(0) as MeshInstance3D) \
		.material_override = C.material(Color(1.0, 0.95, 0.8),
			0.3, 0.0, 2.2)
	_feixe_farol = Visual.feixe(luz_farol, Vector3(63, 29.2, 33),
		Vector3(-1.0, -0.12, -0.35), 55.0, 4.5, 0.5,
		Color(1.0, 0.94, 0.78, 0.13))
	_feixe_farol.name = "FeixeFarol"
	var feixe_oposto: Node3D = Visual.feixe(_feixe_farol,
		Vector3(63, 29.2, 33), Vector3(1.0, -0.12, 0.35),
		55.0, 4.5, 0.5, Color(1.0, 0.94, 0.78, 0.13))
	feixe_oposto.name = "FeixeFarolOposto"
	_marcar_isento(luz_farol)

	# ---------- Rua viva: crianças, cachorro, tráfego ---------------
	_vizinho(true, {"identidade": "crianca_bola", "altura": 1.28,
		"pele": Color(0.62, 0.45, 0.34),
		"camisa": Color(0.85, 0.45, 0.25),
		"calca": Color(0.3, 0.4, 0.65),
		"cabelo": Color(0.1, 0.08, 0.06), "estilo_cabelo": "curto",
		"idade": 0.05}, Vector3(-6.0, 0.12, 0.7), 90.0, "passeando",
		[Vector3(5.0, 0.12, 0.7), Vector3(-6.0, 0.12, 0.7)], 1.7, true)
	_vizinho(true, {"identidade": "crianca_correndo", "altura": 1.18,
		"feminino": true, "pele": Color(0.72, 0.54, 0.42),
		"camisa": Color(0.45, 0.75, 0.5),
		"calca": Color(0.75, 0.5, 0.65),
		"cabelo": Color(0.14, 0.1, 0.07), "estilo_cabelo": "cacheado",
		"idade": 0.04}, Vector3(4.0, 0.12, 0.35), -90.0, "passeando",
		[Vector3(-5.0, 0.12, 0.35), Vector3(4.0, 0.12, 0.35)], 1.85, true)
	var bola := Node3D.new()
	bola.name = "BolaCriancas"
	bola.position = Vector3(-1.5, 0.24, 0.55)
	_antes(bola)
	add_child(bola)
	C.esfera(bola, "BolaRua", Vector3.ZERO, 0.13,
		Color(0.88, 0.88, 0.86), Vector3.ONE, false, 0.6)
	C.caixa(bola, "FaixaBola", Vector3.ZERO, Vector3(0.27, 0.07, 0.27),
		Color(0.75, 0.3, 0.25), false)
	_marcar_isento(bola)
	var passeador: Node3D = _vizinho(true,
		{"identidade": "vizinho_cachorro", "altura": 1.74,
		"pele": Color(0.58, 0.42, 0.32),
		"camisa": Color(0.4, 0.5, 0.7), "calca": Color(0.32, 0.34, 0.4),
		"cabelo": Color(0.12, 0.1, 0.08), "estilo_cabelo": "curto",
		"idade": 0.3}, Vector3(14.0, 0.12, 0.95), -90.0, "passeando",
		[Vector3(-12.0, 0.12, 0.95), Vector3(14.0, 0.12, 0.95)],
		1.15, true)
	passeador.name = "PessoaComCachorro"
	var cao_passeio := Node3D.new()
	cao_passeio.name = "CachorroPasseio"
	cao_passeio.position = Vector3(0.55, 0, 0.55)
	passeador.add_child(cao_passeio)
	C.esfera(cao_passeio, "CorpoCaoPasseio", Vector3(0, 0.34, 0), 0.2,
		Color(0.72, 0.55, 0.38), Vector3(0.75, 0.8, 1.5), false, 0.95)
	C.esfera(cao_passeio, "CabecaCaoPasseio", Vector3(0, 0.48, 0.32),
		0.13, Color(0.75, 0.58, 0.4), Vector3.ONE, false, 0.95)
	C.caixa(cao_passeio, "FocinhoCaoPasseio", Vector3(0, 0.43, 0.46),
		Vector3(0.13, 0.1, 0.16), Color(0.68, 0.5, 0.35), false)
	for lado_orelha: float in [-1.0, 1.0]:
		C.caixa(cao_passeio, "OrelhaCaoPasseio",
			Vector3(lado_orelha * 0.1, 0.58, 0.28),
			Vector3(0.05, 0.14, 0.08), Color(0.55, 0.4, 0.28), false,
			Vector3(0, 0, lado_orelha * 18))
	for px_cao: float in [-0.11, 0.11]:
		for pz_cao: float in [-0.2, 0.2]:
			C.cilindro(cao_passeio, "PernaCaoPasseio",
				Vector3(px_cao, 0.14, pz_cao), 0.032, 0.028, 0.28,
				Color(0.68, 0.51, 0.35), false, Vector3.ZERO, 8)
	C.cilindro(cao_passeio, "ColeiraCaoPasseio", Vector3(0, 0.46, 0.24),
		0.115, 0.115, 0.045, Color(0.75, 0.28, 0.24), false,
		Vector3(72, 0, 0), 12)
	_vida_viga_mundo(passeador, Vector3(0.32, 0.85, 0.25),
		Vector3(0.55, 0.5, 0.78))
	_marcar_isento(cao_passeio)
	# Tráfego: dois carros e uma moto com farol (procedural do kit).
	_veiculo_rua("CarroPassando1", Color(0.35, 0.5, 0.72),
		Vector3(-18, 0.02, 4.1), 0.0, 7.5)
	_veiculo_rua("CarroPassando2", Color(0.82, 0.8, 0.76),
		Vector3(26, 0.02, 7.9), 180.0, -6.5)
	_moto_rua(Vector3(8, 0.02, 5.2), 9.5)

	# Fecha as malhas do 2º andar por era.
	var mat_vida2: Material = C.material_vertice("generico", 0.85)
	var raiz_antes2 := Node3D.new()
	raiz_antes2.name = "Casa200AndarAntesRaiz"
	_antes(raiz_antes2)
	add_child(raiz_antes2)
	var mi_antes2: MeshInstance3D = a.fechar("Casa200AndarAntes",
		mat_vida2, false)
	mi_antes2.set_meta("otim_isento", true)
	mi_antes2.set_meta("nao_fundir", true)
	mi_antes2.visibility_range_end = 55.0
	mi_antes2.visibility_range_end_margin = 6.0
	raiz_antes2.add_child(mi_antes2)
	var mi_sempre2: MeshInstance3D = s.fechar("Casa200AndarSempre",
		mat_vida2, false)
	mi_sempre2.set_meta("otim_isento", true)
	mi_sempre2.visibility_range_end = 55.0
	mi_sempre2.visibility_range_end_margin = 6.0
	add_child(mi_sempre2)
	var raiz_depois2 := Node3D.new()
	raiz_depois2.name = "Casa200AndarDepoisRaiz"
	_depois(raiz_depois2)
	add_child(raiz_depois2)
	var mi_depois2: MeshInstance3D = d.fechar("Casa200AndarDepois",
		mat_vida2, false)
	mi_depois2.set_meta("otim_isento", true)
	mi_depois2.set_meta("nao_fundir", true)
	mi_depois2.visibility_range_end = 55.0
	mi_depois2.visibility_range_end_margin = 6.0
	raiz_depois2.add_child(mi_depois2)


## Alça da xícara (anel fino vertical).
func _vida_anel_xicara(xicara: Node3D) -> void:
	var malha_alca := C.Malha.new()
	_vida_anel(malha_alca, Vector3(0.052, 0.045, 0), 0.022,
		Color(0.95, 0.94, 0.92), "yz", 0.006)
	var alca_mi: MeshInstance3D = malha_alca.fechar("AlcaXicara",
		C.material_vertice("ceramica", 0.35), false)
	xicara.add_child(alca_mi)


## Guia do cachorro: viga fina entre mão e coleira, no espaço do nó.
func _vida_viga_mundo(pai: Node3D, de: Vector3, ate: Vector3) -> void:
	var malha_guia := C.Malha.new()
	malha_guia.viga(de, ate, 0.008, Color(0.6, 0.3, 0.28), 5)
	var guia_mi: MeshInstance3D = malha_guia.fechar("GuiaCachorro",
		C.material_vertice("generico", 0.8), false)
	pai.add_child(guia_mi)


## Carro passando na rua à noite: modelo do kit + faróis acesos.
func _veiculo_rua(nome: String, cor: Color, pos: Vector3,
		rot_y: float, velocidade: float) -> void:
	var carro: Node3D = C.modelo_carro(cor, false, 0.0,
		int(absf(pos.x)) + 31, false)
	carro.name = nome
	carro.position = pos
	carro.rotation_degrees = Vector3(0, rot_y, 0)
	carro.set_meta("interacao", "veiculo_rua")
	_antes(carro)
	add_child(carro)
	for lado_farol: float in [-1.0, 1.0]:
		var farol_no: Node3D = C.caixa(carro, "FarolCarroRua",
			Vector3(2.06, 0.62, lado_farol * 0.58),
			Vector3(0.06, 0.14, 0.3), Color(1.0, 0.94, 0.78), false,
			Vector3.ZERO, 0.3)
		(farol_no.get_child(0) as MeshInstance3D).material_override = \
			C.material(Color(1.0, 0.94, 0.78), 0.3, 0.0, 2.4)
		C.caixa(carro, "LanternaCarroRua",
			Vector3(-2.06, 0.66, lado_farol * 0.6),
			Vector3(0.06, 0.12, 0.28), Color(0.85, 0.2, 0.16), false,
			Vector3.ZERO, 0.3, 0.0, 1.2)
	var feixe_farol_carro: Node3D = Visual.feixe(carro,
		pos + Vector3(2.1 * signf(velocidade), 0.62, 0),
		Vector3(signf(velocidade), -0.08, 0), 5.5, 1.1, 0.4,
		Color(1.0, 0.92, 0.72, 0.12))
	feixe_farol_carro.name = "FeixeFarolCarro"
	_marcar_isento(carro)
	_trafego_rua.append({"no": carro, "velocidade": velocidade})


## Moto passando: rodas, tanque, piloto de capacete, farol aceso.
func _moto_rua(pos: Vector3, velocidade: float) -> void:
	var moto := Node3D.new()
	moto.name = "MotoPassando"
	moto.position = pos
	moto.set_meta("interacao", "veiculo_rua")
	_antes(moto)
	add_child(moto)
	var malha_moto := C.Malha.new()
	var eixo_roda := Basis(Vector3.RIGHT, PI * 0.5)
	for rx_moto: float in [-0.62, 0.62]:
		malha_moto.cilindro(Vector3(rx_moto, 0.32, 0), 0.32, 0.32, 0.09,
			Color(0.07, 0.07, 0.08), 18, eixo_roda)
		malha_moto.cilindro(Vector3(rx_moto, 0.32, 0), 0.13, 0.13, 0.1,
			Color(0.62, 0.63, 0.65), 12, eixo_roda)
	malha_moto.caixa(Vector3(0.05, 0.62, 0), Vector3(0.85, 0.22, 0.24),
		Color(0.72, 0.25, 0.2), Basis(Vector3.BACK, -0.1))
	malha_moto.caixa(Vector3(-0.32, 0.72, 0), Vector3(0.5, 0.09, 0.26),
		Color(0.12, 0.12, 0.13))
	malha_moto.viga(Vector3(0.62, 0.32, 0), Vector3(0.42, 0.95, 0),
		0.03, Color(0.55, 0.56, 0.58), 7)
	malha_moto.viga(Vector3(0.42, 0.95, -0.28), Vector3(0.42, 0.95, 0.28),
		0.022, Color(0.4, 0.41, 0.43), 7)
	malha_moto.cilindro(Vector3(0.52, 0.82, 0), 0.09, 0.1, 0.1,
		Color(1.0, 0.94, 0.78), 14, Basis(Vector3.BACK, PI * 0.5))
	malha_moto.caixa(Vector3(-0.68, 0.62, 0), Vector3(0.06, 0.1, 0.16),
		Color(0.85, 0.2, 0.16))
	# Piloto: tronco inclinado, braços no guidão, capacete.
	malha_moto.caixa(Vector3(-0.05, 1.05, 0), Vector3(0.34, 0.55, 0.3),
		Color(0.3, 0.42, 0.62), Basis(Vector3.BACK, -0.35))
	malha_moto.esfera(Vector3(0.18, 1.42, 0), 0.15,
		Color(0.85, 0.82, 0.78), Vector3.ONE, 14, 10)
	malha_moto.caixa(Vector3(0.3, 1.4, 0), Vector3(0.1, 0.09, 0.2),
		Color(0.2, 0.28, 0.38))
	for lado_braco_m: float in [-1.0, 1.0]:
		malha_moto.viga(Vector3(0.05, 1.22, lado_braco_m * 0.18),
			Vector3(0.42, 0.95, lado_braco_m * 0.26), 0.05,
			Color(0.3, 0.42, 0.62), 7)
		malha_moto.viga(Vector3(-0.18, 0.78, lado_braco_m * 0.16),
			Vector3(0.12, 0.48, lado_braco_m * 0.2), 0.06,
			Color(0.26, 0.28, 0.34), 7)
	var moto_mi: MeshInstance3D = malha_moto.fechar("CorpoMoto",
		C.material_vertice("metal_pintado", 0.45, 0.4), false)
	moto.add_child(moto_mi)
	var feixe_moto: Node3D = Visual.feixe(moto,
		pos + Vector3(0.6, 0.82, 0), Vector3(1.0, -0.1, 0),
		4.5, 0.8, 0.4, Color(1.0, 0.92, 0.72, 0.12))
	feixe_moto.name = "FeixeFarolMoto"
	_marcar_isento(moto)
	_trafego_rua.append({"no": moto, "velocidade": velocidade})

## ================================================================
## ONDA 2 CASA/CENÁRIO — itens 351-425 (docs/atualizacoes-500-casa.md)
## Aprofunda a casa de 2 andares à noite sem repetir 129+50: luz
## azul de janela com feixe/spot, práticos curtos sem sombra,
## tecido com shader próprio, objetos inspecionáveis novos, rua
## viva com ônibus/skate/entrega e colisões auditadas. Detalhe
## miúdo vai em 5 malhas fundidas por era (antes/sempre/depois +
## tecido antes/depois), sem sombra projetada e faixa curta.
## Roteiro/falas intactos; textos de exame são descrição de objeto.
func _no500(nome: String, pos: Vector3, era: int = 1) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	no.position = pos
	if era == 1:
		_antes(no)
	elif era == 2:
		_depois(no)
	add_child(no)
	return no


func _insp500(no: Node3D, item: int, nome_exibicao: String,
		tipo: String, texto: String, pode_pegar: bool = false) -> void:
	no.set_meta("item_500", item)
	no.set_meta("interacao", tipo)
	no.set_meta("texto_interacao", "Examinar " + nome_exibicao.to_lower())
	_meta_inspecao(no, nome_exibicao, tipo, texto, pode_pegar)
	no.add_to_group("interativos_casa")
	no.add_to_group("casa_500")


func _luz500(pos: Vector3, cor: Color, energia: float,
		alcance: float, nome: String) -> OmniLight3D:
	# Prático curto e sem sombra: orçamento do iPhone 13 (item 425).
	var luz: OmniLight3D = _luz_omni(pos, cor, energia,
		minf(alcance, 4.5), 1.8, 1, nome)
	luz.shadow_enabled = false
	luz.add_to_group("luzes_500")
	return luz


func _spot500(pos: Vector3, rot_graus: Vector3, cor: Color,
		energia: float, alcance: float, angulo: float,
		nome: String) -> SpotLight3D:
	var spot := SpotLight3D.new()
	spot.name = nome
	spot.position = pos
	spot.rotation_degrees = rot_graus
	spot.light_color = cor
	spot.light_energy = energia
	spot.spot_range = minf(alcance, 7.0)
	spot.spot_angle = angulo
	spot.spot_attenuation = 1.6
	spot.shadow_enabled = false
	_antes(spot)
	add_child(spot)
	spot.add_to_group("luzes_500")
	return spot


func _fechar500(malha: C.Malha, nome: String, era: int,
		faixa: float, material: Material) -> MeshInstance3D:
	var raiz := Node3D.new()
	raiz.name = nome + "Raiz"
	if era == 1:
		_antes(raiz)
	elif era == 2:
		_depois(raiz)
	add_child(raiz)
	var mi: MeshInstance3D = malha.fechar(nome, material, false)
	mi.set_meta("otim_isento", true)
	mi.set_meta("nao_fundir", true)
	mi.visibility_range_end = faixa
	mi.visibility_range_end_margin = 6.0
	raiz.add_child(mi)
	return mi


func _casa_500() -> void:
	_m500a = C.Malha.new()
	_m500s = C.Malha.new()
	_m500d = C.Malha.new()
	_m500t = C.Malha.new()
	_m500td = C.Malha.new()
	var a: C.Malha = _m500a
	var s: C.Malha = _m500s
	var d: C.Malha = _m500d
	var t: C.Malha = _m500t
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.4, 0.29, 0.18)
	var metal := Color(0.55, 0.57, 0.6)
	var eixo_z := Basis(Vector3.RIGHT, PI * 0.5)
	var eixo_x := Basis(Vector3.BACK, PI * 0.5)

	# ---------- 351) Feixe azul da janela da sala -----------------
	# Spot azul frio entrando pela janela da frente + volume de
	# feixe com poeira implícita: o azul manda, o prático é curto.
	_spot500(Vector3(-3.1, 2.05, -6.75), Vector3(-34, 8, 0),
		Color(0.45, 0.62, 0.98), 1.6, 6.5, 34.0, "SpotAzulJanelaSala")
	var raiz_feixe := _no500("FeixesAzul500", Vector3.ZERO)
	var feixe_sala: Node3D = Visual.feixe(raiz_feixe,
		Vector3(-3.1, 2.0, -6.9), Vector3(0.18, -0.52, -1.0),
		3.4, 1.25, 0.35, Color(0.5, 0.68, 1.0, 0.15))
	feixe_sala.name = "FeixeAzulJanelaSala"
	# ---------- 352) Feixe azul da janela do quarto do Marley -----
	_spot500(Vector3(-4.25, 2.0, -13.4), Vector3(-30, -88, 0),
		Color(0.45, 0.62, 0.98), 0.95, 5.5, 30.0,
		"SpotAzulJanelaQuarto")
	var feixe_quarto: Node3D = Visual.feixe(raiz_feixe,
		Vector3(-4.3, 1.95, -13.4), Vector3(1.0, -0.5, 0.12),
		2.8, 1.0, 0.3, Color(0.5, 0.68, 1.0, 0.09))
	feixe_quarto.name = "FeixeAzulJanelaQuarto"
	_marcar_isento(raiz_feixe)

	# ---------- 353) Prático do fogão: coifa com luz quente -------
	a.caixa(Vector3(4.18, 1.72, -11.9), Vector3(0.34, 0.07, 0.78),
		Color(0.78, 0.79, 0.8))
	a.caixa(Vector3(4.3, 2.15, -11.9), Vector3(0.2, 0.8, 0.42),
		Color(0.72, 0.73, 0.75))
	a.caixa(Vector3(4.05, 1.68, -11.9), Vector3(0.06, 0.02, 0.6),
		Color(1.0, 0.85, 0.6))
	_luz500(Vector3(3.85, 1.55, -11.9), Color(1.0, 0.8, 0.55),
		0.55, 3.2, "LuzPraticaFogao")
	# ---------- 354) Arandela quente da sacada --------------------
	a.caixa(Vector3(-2.9, 4.85, -6.82), Vector3(0.16, 0.3, 0.07),
		Color(0.3, 0.29, 0.28))
	a.cilindro(Vector3(-2.9, 4.9, -6.68), 0.09, 0.13, 0.18,
		Color(1.0, 0.86, 0.62), 14)
	_luz500(Vector3(-2.9, 4.85, -6.45), Color(1.0, 0.8, 0.55),
		0.5, 3.6, "LuzArandelaSacada")
	# ---------- 355) Arandela fria do quintal ---------------------
	a.caixa(Vector3(3.9, 2.35, -6.82), Vector3(0.14, 0.26, 0.07),
		Color(0.28, 0.3, 0.33))
	a.esfera(Vector3(3.9, 2.38, -6.66), 0.085,
		Color(0.82, 0.9, 1.0), Vector3.ONE, 12, 9)
	_luz500(Vector3(3.9, 2.35, -6.35), Color(0.62, 0.76, 1.0),
		0.45, 4.2, "LuzArandelaQuintal")

	# ---------- 356) Cornija do 2º andar e do anexo ---------------
	for cornija: Array in [
			[Vector3(0, 5.9, -7.22), Vector3(9.0, 0.14, 0.1)],
			[Vector3(0, 5.9, -14.78), Vector3(9.0, 0.14, 0.1)],
			[Vector3(-4.28, 5.9, -11), Vector3(0.1, 0.14, 7.8)],
			[Vector3(4.28, 5.9, -11), Vector3(0.1, 0.14, 7.8)],
			[Vector3(-2.7, 2.96, -18.2), Vector3(3.4, 0.12, 0.09)],
			[Vector3(2.7, 2.96, -18.2), Vector3(3.4, 0.12, 0.09)],
			[Vector3(0, 2.96, -17.0), Vector3(1.7, 0.12, 0.09)]]:
		a.caixa(cornija[0], cornija[1], Color(0.9, 0.87, 0.8))
	# ---------- 357) Vigas aparentes do forro da sala -------------
	for vz: float in [-8.2, -9.6, -11.0]:
		a.caixa(Vector3(-0.6, 2.92, vz), Vector3(7.4, 0.16, 0.18),
			madeira_esc)
	d.caixa(Vector3(-1.4, 0.32, -9.4), Vector3(4.6, 0.18, 0.2),
		Color(0.42, 0.34, 0.26), Basis(Vector3.UP, 0.35)
		* Basis(Vector3.BACK, 0.08))
	# ---------- 358) Tábua corrida da sala (antes) ----------------
	for i_tabua: int in 14:
		var tx: float = -4.05 + float(i_tabua) * 0.62
		var tom_tabua: Color = Color(0.6, 0.46, 0.32).darkened(
			0.05 * float(i_tabua % 3))
		a.caixa(Vector3(tx, 0.082, -9.35), Vector3(0.58, 0.025, 4.5),
			tom_tabua)
		a.caixa(Vector3(tx, 0.096, -8.1 - 0.7 * float(i_tabua % 4)),
			Vector3(0.58, 0.004, 0.03), madeira_esc)
	# ---------- 359) Passadeira da entrada (tecido) ---------------
	t.caixa(Vector3(-1.08, 0.1, -6.15), Vector3(1.05, 0.025, 1.5),
		Color(0.55, 0.36, 0.3))
	t.caixa(Vector3(-1.08, 0.116, -6.15), Vector3(0.88, 0.006, 1.32),
		Color(0.68, 0.5, 0.38))
	for franja_x: float in [-1.5, -1.08, -0.66]:
		t.caixa(Vector3(franja_x, 0.1, -5.36), Vector3(0.03, 0.012, 0.09),
			Color(0.8, 0.7, 0.55))
	# ---------- 360) Voil pregueado da janela da sala -------------
	t.cortina(Vector3(-3.1, 1.78, -6.68), 1.5, 1.35,
		Color(0.88, 0.9, 0.94), Basis.IDENTITY, 11)
	# ---------- 361) Blackout pregueado do quarto dos pais --------
	t.cortina(Vector3(-2.7, 1.8, -18.08), 1.55, 1.5,
		Color(0.42, 0.52, 0.44), Basis.IDENTITY, 9)
	# ---------- 362) Persiana veneziana da cozinha ----------------
	for i_lamina: int in 11:
		a.caixa(Vector3(1.55, 2.42 - float(i_lamina) * 0.105, -14.8),
			Vector3(1.15, 0.085, 0.015), Color(0.82, 0.8, 0.74),
			Basis(Vector3.RIGHT, 0.62))
	for corda_x: float in [1.08, 2.02]:
		a.viga(Vector3(corda_x, 2.52, -14.78),
			Vector3(corda_x, 1.28, -14.78), 0.006,
			Color(0.7, 0.66, 0.58), 5)
	a.caixa(Vector3(1.55, 2.56, -14.8), Vector3(1.25, 0.09, 0.07),
		Color(0.75, 0.73, 0.68))
	# ---------- 363) Condensação no vidro da sala -----------------
	a.quad_gradiente(Vector3(-3.72, 1.28, -6.79),
		Vector3(-2.48, 1.28, -6.79), Vector3(-2.48, 1.62, -6.79),
		Vector3(-3.72, 1.62, -6.79), Color(0.75, 0.85, 0.95),
		Color(0.75, 0.85, 0.95), Color(0.35, 0.48, 0.66),
		Color(0.35, 0.48, 0.66))
	for i_gota: int in 9:
		a.esfera(Vector3(-3.6 + 0.14 * float(i_gota),
			1.36 + 0.05 * float(i_gota % 3), -6.775), 0.011,
			Color(0.85, 0.92, 1.0), Vector3(1, 1.5, 0.4), 8, 6)
	# ---------- 364) Lambris de meia parede da sala ---------------
	for i_painel: int in 5:
		var px_painel: float = -3.9 + float(i_painel) * 1.55
		if px_painel > -1.9 and px_painel < -0.2:
			continue  # vão da porta da frente
		s.caixa(Vector3(px_painel, 0.52, -7.2),
			Vector3(1.38, 0.92, 0.04), madeira)
		s.caixa(Vector3(px_painel, 0.52, -7.17),
			Vector3(1.18, 0.72, 0.02), madeira.darkened(0.1))
	# Moldura em dois trechos: nunca atravessa o vão da porta.
	s.caixa(Vector3(-3.05, 1.02, -7.19), Vector3(2.7, 0.07, 0.06),
		madeira_esc)
	s.caixa(Vector3(1.85, 1.02, -7.19), Vector3(4.7, 0.07, 0.06),
		madeira_esc)
	# ---------- 365) Forro ripado e viga do 2º andar --------------
	for i_ripa: int in 16:
		a.caixa(Vector3(-4.0 + float(i_ripa) * 0.53, 5.92, -11),
			Vector3(0.09, 0.05, 7.9), Color(0.68, 0.55, 0.4))
	a.caixa(Vector3(0, 5.78, -11), Vector3(0.22, 0.24, 8.0),
		madeira_esc)
	_casa_500_sala_cozinha(a, s, d, t, madeira, madeira_esc, metal,
		eixo_z, eixo_x)
	_casa_500_quartos(a, s, d, t, madeira, madeira_esc, metal,
		eixo_z, eixo_x)
	_casa_500_garagem_quintal(a, s, d, t, madeira, madeira_esc,
		metal, eixo_z, eixo_x)
	_casa_500_rua(a, s, d, t, madeira, madeira_esc, metal,
		eixo_z, eixo_x)
	# Continuidade no depois: o que a onda pôs na casa aparece
	# caído/quebrado nos mesmos lugares, sem selar rota.
	d.caixa(Vector3(-2.7, 0.18, -8.5), Vector3(0.95, 0.09, 0.12),
		Color(0.3, 0.3, 0.32), Basis(Vector3.UP, 0.7))
	d.caixa(Vector3(1.55, 0.14, -10.5), Vector3(2.2, 0.07, 0.85),
		Color(0.55, 0.48, 0.38), Basis(Vector3.UP, -0.25))
	d.caixa(Vector3(2.7, 3.28, -16.7), Vector3(0.5, 0.06, 0.5),
		Color(0.5, 0.46, 0.42), Basis(Vector3.UP, 0.9))
	d.caixa(Vector3(6.1, 0.2, -14.4), Vector3(0.55, 0.12, 1.5),
		Color(0.44, 0.36, 0.28), Basis(Vector3.UP, 0.35)
		* Basis(Vector3.BACK, 0.1))
	d.caixa(Vector3(0.9, 0.16, -4.2), Vector3(1.0, 0.06, 1.0),
		Color(0.62, 0.6, 0.56), Basis(Vector3.UP, 0.5)
		* Basis(Vector3.RIGHT, 0.12))
	d.caixa(Vector3(3.35, 0.3, -3.65), Vector3(0.9, 0.55, 0.75),
		Color(0.46, 0.38, 0.3), Basis(Vector3.UP, -0.4)
		* Basis(Vector3.BACK, 0.22))
	for i_entulho500: int in 8:
		d.caixa(Vector3(-3.4 + 0.85 * float(i_entulho500),
			0.14, -7.65 - 0.3 * float(i_entulho500 % 2)),
			Vector3(0.42, 0.16, 0.3), Color(0.52, 0.48, 0.43),
			Basis(Vector3.UP, 0.45 * float(i_entulho500)))
	_m500td.cortina(Vector3(-3.55, 1.55, -6.7), 0.55, 1.15,
		Color(0.5, 0.5, 0.48), Basis.IDENTITY, 5)
	_m500td.cortina(Vector3(-2.15, 1.6, -18.08), 0.6, 1.25,
		Color(0.36, 0.42, 0.38), Basis.IDENTITY, 5)
	_m500td.caixa(Vector3(-1.08, 0.1, -6.1), Vector3(1.0, 0.025, 1.35),
		Color(0.42, 0.34, 0.3), Basis(Vector3.UP, 0.14))
	_m500td.caixa_chanfrada(Vector3(-2.45, 0.16, -8.35),
		Vector3(0.48, 0.14, 0.42), Color(0.48, 0.4, 0.36), 0.05,
		Basis(Vector3.UP, 0.6))
	# ---------- 421) Registro de inspecionáveis da onda -----------
	# Cada nó novo carrega item_500 + meta completa (grupo casa_500);
	# a contagem é auditada no QA, sem inventar fala do roteiro.
	# ---------- 422) Colisões novas (auditadas por raycast) -------
	_colisao_antes("Colisao500PlantaSala", Vector3(2.55, 0.55, -7.75),
		Vector3(0.62, 1.1, 0.62))
	_colisao_antes("Colisao500BancadaGaragem",
		Vector3(6.18, 0.5, -14.3), Vector3(0.62, 1.0, 1.7))
	_colisao_antes("Colisao500Churrasqueira",
		Vector3(-3.85, 0.6, -3.55), Vector3(0.95, 1.2, 0.7))
	_colisao_antes("Colisao500CasinhaCachorro",
		Vector3(3.35, 0.42, -3.7), Vector3(1.05, 0.84, 0.85))
	_colisao_antes("Colisao500MesaQuintal",
		Vector3(0.9, 0.42, -4.2), Vector3(1.05, 0.84, 1.05))
	# ---------- 423/424) Faixas, fusão e materiais ----------------
	# 5 malhas fundidas (antes/sempre/depois/tecido antes/depois),
	# sem sombra, faixa curta dentro e maior só na rua (malha s).
	_fechar500(a, "Casa500Antes", 1, 42.0,
		C.material_vertice("generico", 0.85))
	_fechar500(s, "Casa500Sempre", 0, 70.0,
		C.material_vertice("generico", 0.88))
	_fechar500(d, "Casa500Depois", 2, 42.0,
		C.material_vertice("generico", 0.95))
	_fechar500(t, "Casa500TecidoAntes", 1, 38.0,
		TecidoCasa.material_casa({"vento": 0.55, "topo_y": 2.5,
			"base_y": 0.0, "escala": 110.0, "semente": 3.1,
			"translucidez": 0.35}))
	_fechar500(_m500td, "Casa500TecidoDepois", 2, 38.0,
		TecidoCasa.material_casa({"vento": 0.15, "topo_y": 2.5,
			"base_y": 0.0, "escala": 90.0, "semente": 5.7,
			"rugosidade": 0.98}))
	# ---------- 425) Orçamento de luzes novas ---------------------
	# Todas em luzes_500: sem sombra, alcance curto (spot azul é a
	# única longa, ângulo fechado) — conferido no QA.


func _casa_500_sala_cozinha(a: C.Malha, s: C.Malha, d: C.Malha,
		t: C.Malha, madeira: Color, madeira_esc: Color,
		metal: Color, eixo_z: Basis, eixo_x: Basis) -> void:
	# ---------- 366) Relógio cuco com pêndulo (cozinha) -----------
	var cuco := _no500("RelogioCucoCozinha", Vector3(1.55, 2.02, -14.8))
	_insp500(cuco, 366, "Relógio cuco", "relogio",
		"Madeira escura, telhadinho e o pêndulo marcando a noite.")
	C.caixa(cuco, "CorpoCuco", Vector3.ZERO, Vector3(0.34, 0.44, 0.14),
		madeira_esc, false, Vector3.ZERO, 0.8, 0, 0, 0, "madeira")
	C.cilindro(cuco, "MostradorCuco", Vector3(0, 0.05, 0.08),
		0.11, 0.11, 0.03, Color(0.93, 0.9, 0.82), false,
		Vector3(90, 0, 0), 18, 0.5)
	C.caixa(cuco, "TelhadoCuco", Vector3(0, 0.3, 0),
		Vector3(0.46, 0.05, 0.2), madeira, false, Vector3(0, 0, 0))
	var pendulo := Node3D.new()
	pendulo.name = "PenduloCuco"
	pendulo.position = Vector3(0, -0.22, 0.03)
	cuco.add_child(pendulo)
	C.cilindro(pendulo, "HastePendulo", Vector3(0, -0.16, 0),
		0.008, 0.008, 0.32, metal, false, Vector3.ZERO, 6, 0.4)
	C.cilindro(pendulo, "PesoPendulo", Vector3(0, -0.36, 0),
		0.045, 0.045, 0.025, Color(0.72, 0.6, 0.35), false,
		Vector3(90, 0, 0), 14, 0.35)
	_anim500["pendulo"] = pendulo
	_marcar_isento(cuco)
	# ---------- 367) Vitrola com disco girando --------------------
	var vitrola := _no500("VitrolaSala", Vector3(-4.0, 1.18, -8.02))
	_insp500(vitrola, 367, "Vitrola da sala", "vitrola",
		"Disco girando baixinho, agulha no sulco, capa encostada.")
	C.caixa(vitrola, "CaixaVitrola", Vector3.ZERO,
		Vector3(0.46, 0.09, 0.38), madeira, false, Vector3(0, 90, 0),
		0.7, 0, 0, 0, "madeira")
	var disco := Node3D.new()
	disco.name = "DiscoVitrola"
	disco.position = Vector3(0, 0.055, 0)
	vitrola.add_child(disco)
	C.cilindro(disco, "Vinil", Vector3.ZERO, 0.155, 0.155, 0.008,
		Color(0.08, 0.08, 0.09), false, Vector3.ZERO, 28, 0.35)
	C.cilindro(disco, "RotuloVinil", Vector3(0, 0.006, 0),
		0.05, 0.05, 0.004, Color(0.75, 0.35, 0.25), false,
		Vector3.ZERO, 18, 0.6)
	_anim500["disco"] = disco
	a.viga(Vector3(-4.14, 1.28, -8.18), Vector3(-4.02, 1.25, -8.05),
		0.012, metal, 6)
	a.caixa(Vector3(-4.22, 1.38, -7.78), Vector3(0.03, 0.34, 0.34),
		Color(0.35, 0.45, 0.62), Basis(Vector3.BACK, -0.16))
	_marcar_isento(vitrola)
	# ---------- 368) Pendente sobre a mesa da cozinha -------------
	a.viga(Vector3(3.1, 2.95, -13.4), Vector3(3.1, 2.18, -13.4),
		0.008, Color(0.2, 0.2, 0.21), 5)
	a.cilindro(Vector3(3.1, 2.08, -13.4), 0.07, 0.24, 0.2,
		Color(0.32, 0.42, 0.4), 18, Basis.IDENTITY, false)
	a.esfera(Vector3(3.1, 1.99, -13.4), 0.045,
		Color(1.0, 0.88, 0.66), Vector3.ONE, 12, 9)
	# ---------- 369) Almofadas do sofá com botão e costura --------
	for i_alm: int in 3:
		var alm_pos := Vector3(-3.55 + float(i_alm) * 0.68, 0.78, -9.48)
		t.caixa_chanfrada(alm_pos, Vector3(0.5, 0.46, 0.16),
			[Color(0.72, 0.5, 0.34), Color(0.45, 0.58, 0.52),
			Color(0.62, 0.42, 0.48)][i_alm], 0.06,
			Basis(Vector3.RIGHT, -0.18) * Basis(Vector3.UP, 0.06))
		t.esfera(alm_pos + Vector3(0, 0, 0.085), 0.022,
			Color(0.35, 0.28, 0.22), Vector3(1, 1, 0.4), 8, 6)
	# ---------- 370) Rede de descanso na sala ---------------------
	var rede := _no500("RedeSala", Vector3(1.55, 1.05, -10.55))
	_insp500(rede, 370, "Rede da sala", "rede",
		"Rede de algodão entre a divisória e o pilar, balançando leve.")
	var malha_rede := C.Malha.new()
	for i_fio: int in 9:
		var fz: float = -0.42 + float(i_fio) * 0.105
		malha_rede.tubo_curvo([Vector3(-1.25, 0.42, fz * 0.25),
			Vector3(-0.6, -0.05, fz), Vector3(0.0, -0.16, fz),
			Vector3(0.6, -0.05, fz), Vector3(1.25, 0.42, fz * 0.25)],
			0.012, Color(0.82, 0.74, 0.6), 5, 16)
	for i_trama: int in 7:
		var fx: float = -0.9 + float(i_trama) * 0.3
		var fy: float = -0.02 - 0.13 * cos(fx * 1.5)
		malha_rede.viga(Vector3(fx, fy, -0.44), Vector3(fx, fy, 0.44),
			0.007, Color(0.72, 0.62, 0.48), 4)
	var rede_mi: MeshInstance3D = malha_rede.fechar("TecidoRedeSala",
		TecidoCasa.material_casa({"vento": 0.25, "topo_y": 1.6,
			"base_y": 0.8, "escala": 70.0, "semente": 1.4}), false)
	rede_mi.visibility_range_end = 34.0
	rede.add_child(rede_mi)
	a.viga(Vector3(0.28, 1.5, -10.55), Vector3(0.32, 1.5, -10.55),
		0.02, metal, 6)
	_anim500["rede"] = rede
	_marcar_isento(rede)
	# ---------- 371) Bandeja, revistas e óculos na mesa de centro -
	a.caixa_chanfrada(Vector3(-2.75, 0.56, -8.55),
		Vector3(0.52, 0.035, 0.36), madeira_esc, 0.015)
	a.livro(Vector3(-2.86, 0.6, -8.58), Vector3(0.3, 0.025, 0.22),
		Color(0.7, 0.4, 0.3), Basis(Vector3.UP, 0.3)
		* Basis(Vector3.RIGHT, PI * 0.5))
	a.livro(Vector3(-2.84, 0.628, -8.56), Vector3(0.28, 0.02, 0.2),
		Color(0.35, 0.5, 0.65), Basis(Vector3.UP, -0.15)
		* Basis(Vector3.RIGHT, PI * 0.5))
	for aro_x: float in [-2.62, -2.52]:
		a.viga(Vector3(aro_x - 0.035, 0.585, -8.42),
			Vector3(aro_x + 0.035, 0.585, -8.42), 0.004,
			Color(0.25, 0.22, 0.2), 4)
	# ---------- 372) Soundbar, LED e cabos da TV ------------------
	a.caixa_chanfrada(Vector3(-2.7, 0.64, -7.68),
		Vector3(0.95, 0.07, 0.09), Color(0.12, 0.12, 0.14), 0.02)
	a.esfera(Vector3(-2.28, 0.64, -7.63), 0.008,
		Color(0.4, 0.9, 0.5), Vector3.ONE, 8, 6)
	a.tubo_curvo([Vector3(-2.35, 0.62, -7.72),
		Vector3(-2.2, 0.35, -7.8), Vector3(-2.3, 0.1, -7.7)],
		0.011, Color(0.1, 0.1, 0.11), 5, 12)
	a.tubo_curvo([Vector3(-3.05, 0.62, -7.72),
		Vector3(-3.2, 0.3, -7.85), Vector3(-3.1, 0.08, -7.75)],
		0.009, Color(0.16, 0.15, 0.16), 5, 12)
	# ---------- 373) Costela-de-adão no canto da sala -------------
	var planta := _no500("PlantaSala500", Vector3(2.55, 0, -7.75))
	_insp500(planta, 373, "Costela-de-adão", "planta",
		"Folhas largas viradas pra janela, terra ainda úmida.")
	C.cilindro(planta, "VasoPlantaSala", Vector3(0, 0.26, 0),
		0.24, 0.18, 0.52, Color(0.62, 0.38, 0.28), false,
		Vector3.ZERO, 16, 0.85, "ceramica")
	var malha_planta := C.Malha.new()
	for i_folha: int in 9:
		var ang_f: float = TAU * float(i_folha) / 9.0 + 0.4
		var base_f := Vector3(0, 0.55, 0)
		var dir_f := Vector3(cos(ang_f) * 0.75,
			0.75 + 0.18 * float(i_folha % 3), sin(ang_f) * 0.75)
		malha_planta.viga(base_f, base_f + dir_f * 0.45, 0.014,
			Color(0.3, 0.48, 0.3), 5)
		malha_planta.folha_planta(base_f + dir_f * 0.45, dir_f,
			0.52, 0.34, Color(0.24, 0.52, 0.3), 0.3)
	var planta_mi: MeshInstance3D = malha_planta.fechar(
		"FolhasPlantaSala", C.material_vertice("folhagem", 0.9), false)
	planta_mi.visibility_range_end = 34.0
	planta.add_child(planta_mi)
	_marcar_isento(planta)
	d.caixa(Vector3(2.55, 0.16, -7.75), Vector3(0.44, 0.3, 0.44),
		Color(0.5, 0.4, 0.34), Basis(Vector3.UP, 0.5)
		* Basis(Vector3.BACK, 0.4))
	# ---------- 374) Adega de garrafas e taças (cozinha) ----------
	var adega := _no500("AdegaCozinha500", Vector3(0.75, 1.62, -14.72))
	_insp500(adega, 374, "Garrafas da cozinha", "adega",
		"Garrafas sem rótulo e taças penduradas de cabeça pra baixo.")
	var malha_adega := C.Malha.new()
	malha_adega.caixa(Vector3(0, -0.03, 0), Vector3(0.95, 0.05, 0.3),
		madeira_esc)
	for i_gar: int in 4:
		malha_adega.garrafa(Vector3(-0.34 + float(i_gar) * 0.2, 0.0, 0),
			0.34, 0.045,
			[Color(0.2, 0.38, 0.26), Color(0.42, 0.3, 0.16),
			Color(0.55, 0.62, 0.5), Color(0.3, 0.22, 0.3)][i_gar])
	for i_taca: int in 3:
		var tx_taca: float = -0.25 + float(i_taca) * 0.25
		malha_adega.cilindro(Vector3(tx_taca, -0.16, 0.02),
			0.055, 0.02, 0.11, Color(0.8, 0.88, 0.92), 12)
		malha_adega.viga(Vector3(tx_taca, -0.1, 0.02),
			Vector3(tx_taca, -0.04, 0.02), 0.005,
			Color(0.8, 0.88, 0.92), 5)
	var adega_mi: MeshInstance3D = malha_adega.fechar("AdegaMalha",
		C.material_vertice("generico", 0.4), false)
	adega_mi.visibility_range_end = 30.0
	adega.add_child(adega_mi)
	_marcar_isento(adega)
	# ---------- 375) Panela de pressão e frigideira ---------------
	a.cilindro(Vector3(3.82, 0.98, -11.68), 0.11, 0.115, 0.17,
		Color(0.72, 0.73, 0.75), 16)
	a.cilindro(Vector3(3.82, 1.085, -11.68), 0.115, 0.1, 0.04,
		Color(0.62, 0.63, 0.65), 16)
	a.viga(Vector3(3.82, 1.02, -11.68), Vector3(3.55, 1.06, -11.68),
		0.014, Color(0.15, 0.15, 0.16), 6)
	a.cilindro(Vector3(4.3, 1.45, -12.35), 0.14, 0.13, 0.035,
		Color(0.18, 0.18, 0.2), 18, eixo_x)
	a.viga(Vector3(4.3, 1.58, -12.35), Vector3(4.3, 1.82, -12.35),
		0.013, Color(0.15, 0.15, 0.16), 6)
	# ---------- 376) Filtro acoplado, copo e escova na pia --------
	a.cilindro(Vector3(3.45, 1.02, -14.68), 0.05, 0.055, 0.16,
		Color(0.85, 0.87, 0.88), 12)
	a.garrafa(Vector3(3.62, 0.92, -14.55), 0.2, 0.035,
		Color(0.35, 0.65, 0.45), Color(0.9, 0.85, 0.3), 12)
	a.caixa(Vector3(3.3, 0.94, -14.5), Vector3(0.14, 0.035, 0.06),
		Color(0.9, 0.75, 0.3), Basis(Vector3.UP, 0.4))
	# ---------- 377) Tábua, facas no ímã e rolo de massa ----------
	a.caixa_chanfrada(Vector3(2.15, 0.94, -14.62),
		Vector3(0.44, 0.03, 0.3), Color(0.72, 0.58, 0.4), 0.01)
	a.caixa(Vector3(2.7, 1.5, -14.8), Vector3(0.7, 0.05, 0.03),
		metal)
	for i_faca: int in 4:
		var fx_faca: float = 2.45 + float(i_faca) * 0.17
		a.caixa(Vector3(fx_faca, 1.32, -14.78),
			Vector3(0.035, 0.3, 0.012), Color(0.78, 0.8, 0.82))
		a.caixa(Vector3(fx_faca, 1.52, -14.78),
			Vector3(0.04, 0.11, 0.025), madeira_esc)
	a.cilindro(Vector3(1.85, 0.96, -14.6), 0.035, 0.035, 0.42,
		Color(0.76, 0.62, 0.44), 12, eixo_x)
	# ---------- 378) Despensa aberta na divisória -----------------
	a.caixa(Vector3(1.15, 1.68, -11.68), Vector3(1.15, 0.045, 0.3),
		madeira)
	a.caixa(Vector3(1.15, 2.08, -11.68), Vector3(1.15, 0.045, 0.3),
		madeira)
	for i_pote: int in 5:
		a.garrafa(Vector3(0.72 + float(i_pote) * 0.22, 1.7, -11.68),
			0.26, 0.055,
			[Color(0.85, 0.78, 0.6), Color(0.7, 0.5, 0.32),
			Color(0.6, 0.68, 0.55), Color(0.8, 0.62, 0.42),
			Color(0.66, 0.58, 0.48)][i_pote],
			Color(0.55, 0.35, 0.25), 12)
	for i_caixa_d: int in 3:
		a.caixa(Vector3(0.82 + float(i_caixa_d) * 0.34, 2.24, -11.68),
			Vector3(0.28, 0.26, 0.24),
			[Color(0.75, 0.55, 0.35), Color(0.5, 0.62, 0.7),
			Color(0.68, 0.6, 0.45)][i_caixa_d])
	# ---------- 379) Garrafão de água com suporte -----------------
	a.cilindro(Vector3(0.55, 0.42, -14.35), 0.17, 0.19, 0.84,
		Color(0.82, 0.8, 0.76), 16)
	a.garrafa(Vector3(0.55, 0.84, -14.35), 0.48, 0.155,
		Color(0.55, 0.72, 0.85), Color(0.3, 0.5, 0.75), 16)
	a.caixa(Vector3(0.42, 0.72, -14.18), Vector3(0.05, 0.09, 0.05),
		Color(0.35, 0.55, 0.85))
	a.caixa(Vector3(0.68, 0.72, -14.18), Vector3(0.05, 0.09, 0.05),
		Color(0.85, 0.4, 0.35))
	_colisao_antes("Colisao500GarrafaAgua", Vector3(0.55, 0.6, -14.35),
		Vector3(0.42, 1.2, 0.42))
	# ---------- 380) Avental pendurado (tecido balançando) --------
	t.cortina(Vector3(3.52, 1.25, -11.55), 0.42, 0.72,
		Color(0.62, 0.42, 0.36), Basis(Vector3.UP, PI * 0.5), 5)
	a.viga(Vector3(3.52, 1.66, -11.55), Vector3(3.52, 1.74, -11.55),
		0.01, metal, 5)
	d.caixa(Vector3(3.4, 0.12, -11.7), Vector3(0.4, 0.04, 0.55),
		Color(0.45, 0.36, 0.32), Basis(Vector3.UP, 0.6))


func _casa_500_quartos(a: C.Malha, s: C.Malha, d: C.Malha,
		t: C.Malha, madeira: Color, madeira_esc: Color,
		metal: Color, eixo_z: Basis, eixo_x: Basis) -> void:
	# ---------- 381) Caderno de desenho e lápis de cor ------------
	var desenho := _no500("CadernoDesenho500",
		Vector3(-3.25, 0.8, -12.15))
	_insp500(desenho, 381, "Caderno de desenho", "caderno",
		"Desenho do farol a lápis de cor, página ainda aberta.", true)
	C.caixa(desenho, "PaginaDesenho", Vector3.ZERO,
		Vector3(0.4, 0.012, 0.3), Color(0.94, 0.92, 0.86), false,
		Vector3(0, -8, 0), 0.9)
	C.caixa(desenho, "DesenhoFarol", Vector3(0.02, 0.009, 0),
		Vector3(0.2, 0.004, 0.2), Color(0.55, 0.68, 0.85), false,
		Vector3(0, -8, 0), 0.9)
	for i_lapis: int in 5:
		C.cilindro(desenho, "LapisCor",
			Vector3(-0.28, 0.012, -0.1 + float(i_lapis) * 0.045),
			0.006, 0.006, 0.16,
			[Color(0.85, 0.3, 0.25), Color(0.3, 0.5, 0.85),
			Color(0.35, 0.7, 0.4), Color(0.95, 0.8, 0.3),
			Color(0.6, 0.4, 0.75)][i_lapis], false,
			Vector3(0, 0, 90), 6, 0.7)
	_marcar_isento(desenho)
	# ---------- 382) Luz prática da escrivaninha do Marley --------
	_luz500(Vector3(-3.75, 1.12, -12.3), Color(1.0, 0.82, 0.58),
		0.5, 3.0, "LuzPraticaEscrivaninha")
	a.quad_gradiente(Vector3(-4.32, 0.85, -12.75),
		Vector3(-4.32, 0.85, -11.85), Vector3(-4.32, 1.55, -11.85),
		Vector3(-4.32, 1.55, -12.75), Color(0.98, 0.85, 0.62),
		Color(0.98, 0.85, 0.62), Color(0.55, 0.48, 0.4),
		Color(0.55, 0.48, 0.4))
	# ---------- 383) Prateleira do quarto: troféu, bola, livros ---
	a.caixa(Vector3(-2.15, 1.95, -14.78), Vector3(1.25, 0.045, 0.26),
		madeira)
	a.cilindro(Vector3(-2.62, 2.08, -14.78), 0.055, 0.035, 0.16,
		Color(0.85, 0.68, 0.3), 12)
	a.cilindro(Vector3(-2.62, 1.99, -14.78), 0.05, 0.06, 0.035,
		madeira_esc, 12)
	a.esfera(Vector3(-2.32, 2.06, -14.78), 0.085,
		Color(0.9, 0.88, 0.85), Vector3.ONE, 14, 10)
	for i_livro_q: int in 4:
		a.livro(Vector3(-2.05 + float(i_livro_q) * 0.11, 2.12, -14.78),
			Vector3(0.24, 0.3, 0.07),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.35, 0.55, 0.4), Color(0.8, 0.65, 0.3)][i_livro_q],
			Basis(Vector3.UP, PI * 0.5))
	# ---------- 384) Chinelos, meias e livro no chão do quarto ----
	for lado_ch: float in [-1.0, 1.0]:
		t.caixa_chanfrada(Vector3(-2.75 + lado_ch * 0.14, 0.11, -12.85),
			Vector3(0.11, 0.035, 0.3), Color(0.35, 0.5, 0.72), 0.015,
			Basis(Vector3.UP, lado_ch * 0.18))
		t.viga(Vector3(-2.75 + lado_ch * 0.14 - 0.05, 0.14, -12.78),
			Vector3(-2.75 + lado_ch * 0.14 + 0.05, 0.14, -12.78),
			0.012, Color(0.3, 0.44, 0.65), 5)
	t.esfera(Vector3(-2.45, 0.12, -12.6), 0.055,
		Color(0.88, 0.86, 0.82), Vector3(1, 0.55, 1.3), 10, 7)
	a.livro(Vector3(-2.3, 0.115, -13.05), Vector3(0.26, 0.04, 0.19),
		Color(0.45, 0.35, 0.6), Basis(Vector3.UP, 0.5)
		* Basis(Vector3.RIGHT, PI * 0.5))
	# ---------- 385) Espelho e adesivos no guarda-roupa -----------
	a.caixa(Vector3(-1.38, 1.45, -13.15), Vector3(0.03, 1.35, 0.52),
		Color(0.66, 0.76, 0.84))
	a.caixa(Vector3(-1.4, 2.16, -13.15), Vector3(0.04, 0.06, 0.6),
		madeira_esc)
	for i_adesivo: int in 4:
		a.esfera(Vector3(-1.36, 1.15 + 0.28 * float(i_adesivo),
			-13.32 + 0.11 * float(i_adesivo % 2)), 0.032,
			[Color(0.9, 0.55, 0.3), Color(0.4, 0.7, 0.85),
			Color(0.95, 0.85, 0.35), Color(0.55, 0.8, 0.5)][i_adesivo],
			Vector3(0.25, 1, 1), 10, 7)
	# ---------- 386) Banco pé de cama, robe e chinelos (pais) -----
	a.caixa_chanfrada(Vector3(-2.7, 0.42, -15.85),
		Vector3(1.25, 0.16, 0.42), Color(0.58, 0.66, 0.58), 0.05)
	for px_banco: float in [-3.22, -2.18]:
		a.caixa(Vector3(px_banco, 0.18, -15.85),
			Vector3(0.09, 0.36, 0.36), madeira_esc)
	t.cortina(Vector3(-1.08, 1.35, -16.55), 0.44, 1.05,
		Color(0.72, 0.62, 0.55), Basis(Vector3.UP, PI * 0.5), 6)
	for lado_ch2: float in [-1.0, 1.0]:
		t.caixa_chanfrada(Vector3(-3.35 + lado_ch2 * 0.13, 0.1, -16.55),
			Vector3(0.1, 0.03, 0.27), Color(0.72, 0.5, 0.42), 0.014,
			Basis(Vector3.UP, lado_ch2 * 0.12))
	_colisao_antes("Colisao500BancoPais", Vector3(-2.7, 0.3, -15.85),
		Vector3(1.3, 0.6, 0.46))
	# ---------- 387) Porta-joias e relógio no criado --------------
	var joias := _no500("PortaJoias500", Vector3(-1.58, 0.63, -18.0))
	_insp500(joias, 387, "Caixinha de madeira", "caixinha",
		"Caixinha com tampa entalhada e um relógio de pulso ao lado.",
		true)
	C.caixa(joias, "CaixaJoias", Vector3.ZERO,
		Vector3(0.24, 0.09, 0.17), madeira_esc, false,
		Vector3(0, 14, 0), 0.65, 0, 0, 0, "madeira")
	C.caixa(joias, "TampaJoias", Vector3(0, 0.055, 0),
		Vector3(0.25, 0.025, 0.18), madeira, false,
		Vector3(0, 14, 0), 0.6, 0, 0, 0, "madeira")
	C.cilindro(joias, "RelogioPulso", Vector3(0.24, 0.01, 0.05),
		0.035, 0.035, 0.015, Color(0.85, 0.83, 0.8), false,
		Vector3.ZERO, 16, 0.3)
	_marcar_isento(joias)
	# ---------- 388) Móbile girando e caixa de brinquedos ---------
	var mobile := _no500("MobileQuarto3", Vector3(2.7, 2.78, -16.7))
	_insp500(mobile, 388, "Móbile do quarto", "mobile",
		"Estrelinhas e lua de feltro girando devagar no teto.")
	C.cilindro(mobile, "FioMobile", Vector3(0, 0.14, 0),
		0.004, 0.004, 0.28, Color(0.7, 0.66, 0.58), false,
		Vector3.ZERO, 5, 0.8)
	var giro_mobile := Node3D.new()
	giro_mobile.name = "GiroMobile"
	mobile.add_child(giro_mobile)
	for i_mob: int in 5:
		var ang_m: float = TAU * float(i_mob) / 5.0
		var pos_m := Vector3(cos(ang_m) * 0.24, -0.22, sin(ang_m) * 0.24)
		C.cilindro(giro_mobile, "FioEstrela",
			Vector3(pos_m.x, -0.1, pos_m.z), 0.003, 0.003, 0.24,
			Color(0.7, 0.66, 0.58), false, Vector3.ZERO, 4, 0.8)
		C.esfera(giro_mobile, "EstrelaMobile", pos_m, 0.045,
			[Color(0.95, 0.82, 0.4), Color(0.55, 0.7, 0.9),
			Color(0.9, 0.6, 0.55), Color(0.6, 0.85, 0.6),
			Color(0.85, 0.75, 0.95)][i_mob],
			Vector3(1, 1, 0.35), false, 0.9)
	_anim500["mobile"] = giro_mobile
	_marcar_isento(mobile)
	a.caixa(Vector3(3.95, 0.26, -15.75), Vector3(0.62, 0.52, 0.48),
		Color(0.45, 0.6, 0.72))
	for i_bloco: int in 6:
		a.caixa(Vector3(3.78 + 0.17 * float(i_bloco % 3),
			0.58 + 0.13 * float(i_bloco / 3),
			-15.82 + 0.14 * float(i_bloco % 2)),
			Vector3(0.13, 0.13, 0.13),
			[Color(0.85, 0.4, 0.32), Color(0.95, 0.8, 0.35),
			Color(0.4, 0.65, 0.85), Color(0.45, 0.75, 0.5),
			Color(0.75, 0.55, 0.85), Color(0.9, 0.65, 0.4)][i_bloco],
			Basis(Vector3.UP, 0.3 * float(i_bloco)))
	# ---------- 389) Mural de cortiça do quarto 3 -----------------
	var mural := _no500("MuralCortica500", Vector3(1.55, 1.85, -15.28))
	_insp500(mural, 389, "Mural de cortiça", "mural",
		"Desenhos, fotos e bilhetes presos com alfinetes coloridos.")
	C.caixa(mural, "Cortica", Vector3.ZERO, Vector3(0.95, 0.7, 0.035),
		Color(0.72, 0.55, 0.38), false, Vector3.ZERO, 0.95)
	for i_papel: int in 6:
		C.caixa(mural, "PapelMural",
			Vector3(-0.32 + 0.32 * float(i_papel % 3),
				0.16 - 0.34 * float(i_papel / 3), 0.03),
			Vector3(0.24, 0.28, 0.008),
			[Color(0.94, 0.92, 0.86), Color(0.85, 0.9, 0.95),
			Color(0.95, 0.88, 0.78)][i_papel % 3], false,
			Vector3(0, 0, float(i_papel % 3) - 1.0), 0.9)
		C.esfera(mural, "Alfinete",
			Vector3(-0.32 + 0.32 * float(i_papel % 3),
				0.28 - 0.34 * float(i_papel / 3), 0.045), 0.012,
			Color(0.85, 0.3, 0.28), Vector3.ONE, false, 0.5)
	_marcar_isento(mural)
	# ---------- 390) Toalhas na argola e cesto de roupa -----------
	t.cortina(Vector3(-0.78, 1.28, -17.55), 0.34, 0.62,
		Color(0.82, 0.86, 0.84), Basis(Vector3.UP, PI * 0.5), 6)
	a.viga(Vector3(-0.8, 1.62, -17.55), Vector3(-0.72, 1.62, -17.55),
		0.01, metal, 6)
	a.cilindro(Vector3(-0.55, 0.3, -16.45), 0.24, 0.2, 0.6,
		Color(0.62, 0.55, 0.45), 14, Basis.IDENTITY, false)
	t.esfera(Vector3(-0.55, 0.62, -16.45), 0.19,
		Color(0.7, 0.75, 0.8), Vector3(1, 0.45, 1), 12, 8)
	# ---------- 391) Box: prateleira, papel e lixeira inox --------
	a.caixa(Vector3(0.68, 1.55, -18.18), Vector3(0.42, 0.03, 0.16),
		Color(0.85, 0.87, 0.88))
	for i_frasco: int in 3:
		a.garrafa(Vector3(0.55 + float(i_frasco) * 0.14, 1.57, -18.18),
			0.24, 0.04,
			[Color(0.55, 0.75, 0.85), Color(0.9, 0.85, 0.75),
			Color(0.65, 0.8, 0.6)][i_frasco], Color.WHITE, 12)
	a.cilindro(Vector3(-0.78, 0.78, -17.85), 0.055, 0.055, 0.11,
		Color(0.95, 0.94, 0.92), 14, eixo_x)
	a.cilindro(Vector3(-0.62, 0.24, -18.05), 0.13, 0.11, 0.48,
		metal, 14)
	# ---------- 392) Cabideiro do corredor sul --------------------
	a.caixa(Vector3(0.78, 1.72, -15.65), Vector3(0.05, 0.14, 0.95),
		madeira_esc)
	for i_gancho: int in 4:
		var gz_gancho: float = -16.0 + float(i_gancho) * 0.24
		a.tubo_curvo([Vector3(0.76, 1.7, gz_gancho),
			Vector3(0.66, 1.68, gz_gancho),
			Vector3(0.64, 1.78, gz_gancho)], 0.009, metal, 5, 8)
	t.cortina(Vector3(0.66, 1.28, -15.9), 0.36, 0.68,
		Color(0.45, 0.55, 0.68), Basis(Vector3.UP, PI * 0.5), 5)
	a.cilindro(Vector3(0.66, 1.74, -15.42), 0.16, 0.17, 0.03,
		Color(0.82, 0.72, 0.52), 16)
	a.cilindro(Vector3(0.66, 1.82, -15.42), 0.1, 0.11, 0.13,
		Color(0.78, 0.68, 0.48), 14)
	# ---------- 393) Arandela do corredor sul ---------------------
	a.caixa(Vector3(-0.78, 2.25, -16.05), Vector3(0.06, 0.22, 0.14),
		Color(0.32, 0.3, 0.28))
	a.cilindro(Vector3(-0.68, 2.3, -16.05), 0.07, 0.11, 0.15,
		Color(1.0, 0.87, 0.64), 14, Basis.IDENTITY, false)
	# ---------- 394) Passadeira da escada e balizadores -----------
	for i_degrau500: int in 15:
		var dz500: float = -7.85 - float(i_degrau500) * 0.24
		var dy500: float = 0.1 + float(i_degrau500) * 0.2
		t.caixa(Vector3(3.95, dy500 + 0.055, dz500),
			Vector3(0.52, 0.018, 0.24), Color(0.58, 0.4, 0.36))
		if i_degrau500 % 3 == 0:
			a.caixa(Vector3(3.56, dy500 + 0.16, dz500),
				Vector3(0.025, 0.07, 0.12), Color(1.0, 0.85, 0.58))
	# ---------- 395) Escrivaninha do 2º andar junto à janela ------
	var mesa2 := _no500("EscrivaninhaSuperior500",
		Vector3(1.45, 3.13, -7.85))
	_insp500(mesa2, 395, "Mesa junto à janela", "mesa",
		"Notebook fechado, caneca e a Farolândia acesa lá fora.")
	C.caixa(mesa2, "TampoMesaSuperior", Vector3(0, 0.74, 0),
		Vector3(1.25, 0.05, 0.55), madeira, true, Vector3.ZERO,
		0.75, 0, 0, 0, "madeira")
	for px_m2: float in [-0.55, 0.55]:
		for pz_m2: float in [-0.2, 0.2]:
			C.cilindro(mesa2, "PeMesaSuperior",
				Vector3(px_m2, 0.37, pz_m2), 0.025, 0.022, 0.72,
				madeira_esc, false, Vector3.ZERO, 8, 0.8)
	C.caixa(mesa2, "NotebookFechado", Vector3(-0.15, 0.785, 0),
		Vector3(0.36, 0.025, 0.25), Color(0.32, 0.34, 0.38), false,
		Vector3(0, -8, 0), 0.45, 0.4)
	C.cilindro(mesa2, "CanecaMesaSuperior", Vector3(0.38, 0.82, 0.1),
		0.04, 0.035, 0.1, Color(0.75, 0.4, 0.32), false,
		Vector3.ZERO, 14, 0.4)
	_marcar_isento(mesa2)
	_colisao_antes("Colisao500MesaSuperior",
		Vector3(1.45, 3.55, -7.85), Vector3(1.3, 0.85, 0.6))


func _casa_500_garagem_quintal(a: C.Malha, s: C.Malha, d: C.Malha,
		t: C.Malha, madeira: Color, madeira_esc: Color,
		metal: Color, eixo_z: Basis, eixo_x: Basis) -> void:
	# ---------- 396) Suporte de bicicleta, bomba e capacete -------
	a.viga(Vector3(4.72, 0.05, -13.1), Vector3(4.72, 1.15, -13.1),
		0.025, metal, 7)
	a.viga(Vector3(4.72, 1.15, -13.1), Vector3(4.95, 1.15, -13.1),
		0.02, metal, 6)
	a.cilindro(Vector3(4.78, 0.35, -12.78), 0.035, 0.045, 0.7,
		Color(0.75, 0.35, 0.28), 12)
	a.tubo_curvo([Vector3(4.78, 0.68, -12.78),
		Vector3(4.9, 0.5, -12.9), Vector3(4.85, 0.18, -12.82)],
		0.009, Color(0.15, 0.15, 0.16), 5, 10)
	a.esfera(Vector3(4.92, 1.28, -13.1), 0.14,
		Color(0.3, 0.5, 0.75), Vector3(1, 0.72, 1.15), 14, 10)
	# ---------- 397) Bancada de trabalho com morsa e luminária ----
	var bancada := _no500("BancadaGaragem500", Vector3(6.18, 0, -14.3))
	_insp500(bancada, 397, "Bancada da garagem", "bancada",
		"Morsa, madeira cortada e a luminária acesa sobre o trabalho.")
	C.caixa(bancada, "TampoBancada", Vector3(0, 0.92, 0),
		Vector3(0.58, 0.07, 1.7), madeira, true, Vector3.ZERO,
		0.8, 0, 0, 0, "madeira")
	for pz_banc: float in [-0.75, 0.75]:
		C.caixa(bancada, "PeBancada", Vector3(0, 0.45, pz_banc),
			Vector3(0.5, 0.9, 0.09), madeira_esc, false)
	C.caixa(bancada, "Morsa", Vector3(-0.18, 1.03, -0.55),
		Vector3(0.22, 0.16, 0.3), Color(0.3, 0.42, 0.55), false,
		Vector3.ZERO, 0.45, 0.5)
	C.caixa(bancada, "MadeiraMorsa", Vector3(-0.18, 1.14, -0.55),
		Vector3(0.07, 0.09, 0.7), Color(0.76, 0.62, 0.44), false)
	_marcar_isento(bancada)
	a.viga(Vector3(6.38, 1.55, -15.0), Vector3(6.15, 1.35, -14.75),
		0.014, metal, 6)
	a.cilindro(Vector3(6.1, 1.32, -14.7), 0.05, 0.11, 0.14,
		Color(0.85, 0.9, 0.95), 14, Basis(Vector3.BACK, 0.5), false)
	_luz500(Vector3(6.0, 1.3, -14.65), Color(0.82, 0.9, 1.0),
		0.5, 3.0, "LuzBancadaGaragem")
	# ---------- 398) Caixa de ferramentas aberta ------------------
	a.caixa(Vector3(5.0, 0.18, -16.6), Vector3(0.52, 0.3, 0.3),
		Color(0.72, 0.3, 0.25))
	a.caixa(Vector3(5.0, 0.42, -16.82), Vector3(0.52, 0.26, 0.04),
		Color(0.65, 0.27, 0.22), Basis(Vector3.RIGHT, -0.5))
	for i_chave: int in 4:
		a.viga(Vector3(4.85 + float(i_chave) * 0.1, 0.36, -16.6),
			Vector3(4.82 + float(i_chave) * 0.11, 0.52, -16.58),
			0.011, metal, 5)
	# ---------- 399) Ventilador de pé oscilando na garagem --------
	var vent := _no500("VentiladorGaragem500", Vector3(4.95, 0, -17.7))
	_insp500(vent, 399, "Ventilador da garagem", "ventilador",
		"Ventilador de pé oscilando, grade vibrando de leve.")
	C.cilindro(vent, "BaseVentilador", Vector3(0, 0.04, 0),
		0.24, 0.27, 0.08, Color(0.35, 0.37, 0.4), 16,
		Vector3.ZERO, 0.6)
	C.cilindro(vent, "HasteVentilador", Vector3(0, 0.65, 0),
		0.025, 0.025, 1.2, metal, false, Vector3.ZERO, 8, 0.4)
	var cabeca_vent := Node3D.new()
	cabeca_vent.name = "CabecaVentiladorGaragem"
	cabeca_vent.position = Vector3(0, 1.32, 0)
	vent.add_child(cabeca_vent)
	var malha_vent := C.Malha.new()
	malha_vent.cilindro(Vector3(0, 0, -0.05), 0.09, 0.11, 0.2,
		Color(0.4, 0.42, 0.45), 12, eixo_z)
	for i_pa: int in 3:
		var ang_pa: float = TAU * float(i_pa) / 3.0
		malha_vent.esfera(Vector3(cos(ang_pa) * 0.16,
			sin(ang_pa) * 0.16, 0.03), 0.13,
			Color(0.75, 0.78, 0.8), Vector3(1, 0.72, 0.18), 12, 8)
	malha_vent.grade(Vector3(0, 0, 0.09), 0.58, 0.58,
		Color(0.6, 0.62, 0.64), Basis.IDENTITY, 0.07)
	var vent_mi: MeshInstance3D = malha_vent.fechar(
		"GradeVentilador", C.material_vertice("metal_pintado", 0.5),
		false)
	vent_mi.visibility_range_end = 30.0
	cabeca_vent.add_child(vent_mi)
	_anim500["ventilador_pe"] = cabeca_vent
	_marcar_isento(vent)
	# ---------- 400) Latas de tinta, rolo e bandeja ---------------
	for i_lata: int in 4:
		a.cilindro(Vector3(6.3, 0.16, -17.35 + float(i_lata) * 0.34),
			0.11, 0.11, 0.32,
			[Color(0.85, 0.82, 0.78), Color(0.55, 0.68, 0.6),
			Color(0.62, 0.7, 0.82), Color(0.88, 0.8, 0.66)][i_lata], 14)
		a.cilindro(Vector3(6.3, 0.33, -17.35 + float(i_lata) * 0.34),
			0.115, 0.115, 0.025, metal, 14)
	a.cilindro(Vector3(6.05, 0.12, -16.15), 0.045, 0.045, 0.26,
		Color(0.9, 0.88, 0.84), 12, eixo_x)
	a.caixa(Vector3(6.05, 0.05, -15.85), Vector3(0.34, 0.06, 0.42),
		Color(0.4, 0.42, 0.45))
	# ---------- 401) Churrasqueira de tijolo no quintal -----------
	var churras := _no500("ChurrasqueiraQuintal500",
		Vector3(-3.85, 0, -3.55))
	_insp500(churras, 401, "Churrasqueira do quintal",
		"churrasqueira", "Tijolo, grelha limpa e carvão esperando.")
	C.caixa(churras, "CorpoChurrasqueira", Vector3(0, 0.5, 0),
		Vector3(0.9, 1.0, 0.62), Color(0.62, 0.36, 0.28), true,
		Vector3.ZERO, 0.95, 0, 0, 0, "reboco")
	C.caixa(churras, "BocaChurrasqueira", Vector3(0, 0.72, 0.2),
		Vector3(0.62, 0.42, 0.3), Color(0.16, 0.14, 0.13), false)
	C.caixa(churras, "ChamineChurrasqueira", Vector3(0, 1.35, -0.08),
		Vector3(0.42, 0.75, 0.42), Color(0.58, 0.34, 0.27), false,
		Vector3.ZERO, 0.95, 0, 0, 0, "reboco")
	var malha_churras := C.Malha.new()
	malha_churras.grade(Vector3(0, 0.62, 0.3), 0.6, 0.34,
		Color(0.35, 0.35, 0.37), Basis(Vector3.RIGHT, PI * 0.5), 0.07)
	for i_carvao: int in 7:
		malha_churras.esfera(Vector3(-0.22 + 0.08 * float(i_carvao % 4),
			0.55, 0.18 + 0.09 * float(i_carvao / 4)), 0.045,
			Color(0.12, 0.11, 0.11), Vector3(1, 0.7, 1), 8, 6)
	var churras_mi: MeshInstance3D = malha_churras.fechar(
		"GrelhaCarvao", C.material_vertice("generico", 0.9), false)
	churras.add_child(churras_mi)
	_marcar_isento(churras)
	d.caixa(Vector3(-3.8, 0.25, -3.5), Vector3(0.8, 0.45, 0.55),
		Color(0.45, 0.36, 0.32), Basis(Vector3.UP, 0.4))
	# ---------- 402) Mesa plástica, cadeiras e guarda-sol fechado -
	a.cilindro(Vector3(0.9, 0.72, -4.2), 0.52, 0.52, 0.045,
		Color(0.9, 0.89, 0.86), 20)
	a.cilindro(Vector3(0.9, 0.36, -4.2), 0.05, 0.07, 0.7,
		Color(0.85, 0.84, 0.81), 12)
	for ang_cad: float in [0.4, 2.5, 4.4]:
		var pos_cad := Vector3(0.9 + cos(ang_cad) * 0.82, 0,
			-4.2 + sin(ang_cad) * 0.82)
		a.caixa(pos_cad + Vector3(0, 0.45, 0),
			Vector3(0.46, 0.05, 0.44), Color(0.88, 0.87, 0.84),
			Basis(Vector3.UP, -ang_cad))
		a.caixa(pos_cad + Vector3(cos(ang_cad) * 0.22, 0.72,
			sin(ang_cad) * 0.22), Vector3(0.46, 0.55, 0.05),
			Color(0.86, 0.85, 0.82), Basis(Vector3.UP, -ang_cad + PI * 0.5))
	a.cilindro(Vector3(1.75, 0.85, -4.85), 0.035, 0.05, 1.7,
		Color(0.45, 0.62, 0.55), 10, Basis(Vector3.BACK, 0.1))
	a.cilindro(Vector3(1.68, 1.45, -4.85), 0.05, 0.16, 0.85,
		Color(0.5, 0.68, 0.6), 12, Basis(Vector3.BACK, 0.1), false)
	# ---------- 403) Bandeirinhas e luzinhas do quintal -----------
	a.tubo_curvo([Vector3(-3.9, 2.55, -6.6), Vector3(-1.2, 2.25, -5.2),
		Vector3(1.4, 2.3, -4.6), Vector3(3.9, 2.6, -6.4)],
		0.008, Color(0.2, 0.2, 0.21), 4, 24)
	var mat_luzinha := StandardMaterial3D.new()
	mat_luzinha.albedo_color = Color(1.0, 0.85, 0.55)
	mat_luzinha.emission_enabled = true
	mat_luzinha.emission = Color(1.0, 0.8, 0.45)
	mat_luzinha.emission_energy_multiplier = 1.6
	_anim500["luzinhas_mat"] = mat_luzinha
	var malha_luzinhas := C.Malha.new()
	var malha_bandeirinhas := C.Malha.new()
	for i_luzinha: int in 13:
		var tt: float = float(i_luzinha) / 12.0
		var pos_luzinha := Vector3(lerpf(-3.7, 3.7, tt),
			2.52 - 0.32 * sin(PI * tt), lerpf(-6.45, -6.3, tt)
			+ 1.55 * sin(PI * tt))
		malha_luzinhas.esfera(pos_luzinha, 0.032,
			Color(1.0, 0.86, 0.58), Vector3.ONE, 10, 8)
		if i_luzinha < 12:
			malha_bandeirinhas.tri(pos_luzinha + Vector3(0.1, 0.02, 0),
				pos_luzinha + Vector3(0.34, 0.0, 0.05),
				pos_luzinha + Vector3(0.22, -0.24, 0.02),
				[Color(0.85, 0.4, 0.35), Color(0.95, 0.82, 0.4),
				Color(0.45, 0.7, 0.85), Color(0.55, 0.8, 0.55)][i_luzinha % 4])
	var raiz_luzinhas := _no500("LuzinhasQuintal500", Vector3.ZERO)
	var luzinhas_mi: MeshInstance3D = malha_luzinhas.fechar(
		"BulbosLuzinhas", mat_luzinha, false)
	luzinhas_mi.visibility_range_end = 40.0
	raiz_luzinhas.add_child(luzinhas_mi)
	var bandeirinhas_mi: MeshInstance3D = malha_bandeirinhas.fechar(
		"BandeirinhasQuintal",
		TecidoCasa.material_casa({"vento": 0.7, "topo_y": 2.6,
			"base_y": 2.0, "escala": 60.0, "semente": 2.2}), false)
	bandeirinhas_mi.visibility_range_end = 40.0
	raiz_luzinhas.add_child(bandeirinhas_mi)
	_marcar_isento(raiz_luzinhas)
	# ---------- 404) Horta com alface, tomate e regador -----------
	s.caixa(Vector3(2.35, 0.18, -3.55), Vector3(1.5, 0.36, 0.62),
		madeira_esc)
	s.caixa(Vector3(2.35, 0.38, -3.55), Vector3(1.4, 0.06, 0.52),
		Color(0.32, 0.24, 0.18))
	for i_muda: int in 6:
		var pos_muda := Vector3(1.85 + 0.2 * float(i_muda), 0.42, -3.55)
		for i_folha_h: int in 5:
			var ang_h: float = TAU * float(i_folha_h) / 5.0
			a.folha_planta(pos_muda,
				Vector3(cos(ang_h) * 0.8, 0.55, sin(ang_h) * 0.8),
				0.2, 0.13, Color(0.4, 0.68, 0.38), 0.25)
	a.viga(Vector3(2.95, 0.4, -3.55), Vector3(2.95, 1.05, -3.55),
		0.014, madeira, 6)
	for i_tomate: int in 4:
		a.esfera(Vector3(2.88 + 0.06 * float(i_tomate % 2),
			0.72 + 0.13 * float(i_tomate / 2),
			-3.48 + 0.1 * float(i_tomate % 2)), 0.038,
			Color(0.82, 0.28, 0.22), Vector3.ONE, 10, 8)
	a.cilindro(Vector3(1.45, 0.16, -3.35), 0.11, 0.13, 0.3,
		Color(0.4, 0.62, 0.5), 14)
	a.tubo_curvo([Vector3(1.45, 0.28, -3.35), Vector3(1.28, 0.34, -3.3),
		Vector3(1.18, 0.24, -3.28)], 0.016, Color(0.36, 0.56, 0.45),
		6, 8)
	# ---------- 405) Casinha e cachorro dormindo ------------------
	var casinha := _no500("CasinhaCachorro500", Vector3(3.35, 0, -3.7))
	_insp500(casinha, 405, "Casinha do cachorro", "casinha",
		"Casinha de madeira, tigela cheia e o cachorro dormindo.")
	C.caixa(casinha, "CorpoCasinha", Vector3(0, 0.38, 0),
		Vector3(0.95, 0.76, 0.8), madeira, true, Vector3.ZERO,
		0.85, 0, 0, 0, "madeira")
	C.caixa(casinha, "PortaCasinha", Vector3(0, 0.34, 0.41),
		Vector3(0.44, 0.56, 0.04), Color(0.18, 0.15, 0.12), false)
	C.telhado(casinha, "TelhadoCasinha", Vector3(0, 0.76, 0),
		1.1, 0.34, 0.95, Color(0.6, 0.34, 0.24), false)
	C.cilindro(casinha, "TigelaCachorro", Vector3(-0.75, 0.06, 0.45),
		0.14, 0.1, 0.11, Color(0.75, 0.35, 0.3), 16,
		Vector3.ZERO, 0.5)
	var cao_dorme := Node3D.new()
	cao_dorme.name = "CachorroDormindo500"
	cao_dorme.position = Vector3(0.05, 0.14, 0.55)
	casinha.add_child(cao_dorme)
	C.esfera(cao_dorme, "CorpoCaoDorme", Vector3.ZERO, 0.24,
		Color(0.72, 0.55, 0.38), Vector3(1.15, 0.55, 0.85), false, 0.95)
	C.esfera(cao_dorme, "CabecaCaoDorme", Vector3(0.28, 0.02, 0.08),
		0.13, Color(0.75, 0.58, 0.4), Vector3.ONE, false, 0.95)
	var cauda_cao := Node3D.new()
	cauda_cao.name = "CaudaCaoDorme"
	cauda_cao.position = Vector3(-0.27, 0.05, 0)
	cao_dorme.add_child(cauda_cao)
	C.cilindro(cauda_cao, "Cauda", Vector3(-0.12, 0, 0),
		0.025, 0.035, 0.26, Color(0.66, 0.5, 0.34), false,
		Vector3(0, 0, 78), 8, 0.95)
	_anim500["cao_dorme"] = cao_dorme
	_anim500["cauda_cao"] = cauda_cao
	_marcar_isento(casinha)
	# ---------- 406) Gato no muro da frente -----------------------
	var gato := _no500("GatoMuro500", Vector3(-2.35, 1.28, -2.9))
	_insp500(gato, 406, "Gato no muro", "gato",
		"Gato sentado no muro, cauda balançando, olhando a rua.")
	C.esfera(gato, "CorpoGato", Vector3(0, 0.2, 0), 0.17,
		Color(0.42, 0.4, 0.42), Vector3(0.8, 1.05, 0.85), false, 0.95)
	var cabeca_gato := Node3D.new()
	cabeca_gato.name = "CabecaGato500"
	cabeca_gato.position = Vector3(0, 0.46, 0.03)
	gato.add_child(cabeca_gato)
	C.esfera(cabeca_gato, "CabecaGato", Vector3.ZERO, 0.105,
		Color(0.46, 0.44, 0.46), Vector3.ONE, false, 0.95)
	for lado_orelha_g: float in [-1.0, 1.0]:
		C.cilindro(cabeca_gato, "OrelhaGato",
			Vector3(lado_orelha_g * 0.065, 0.1, 0),
			0.005, 0.04, 0.09, Color(0.42, 0.4, 0.42), false,
			Vector3(0, 0, lado_orelha_g * -14), 8, 0.95)
	for lado_pata_g: float in [-1.0, 1.0]:
		C.cilindro(gato, "PataGato",
			Vector3(lado_pata_g * 0.08, 0.1, 0.13),
			0.032, 0.036, 0.22, Color(0.44, 0.42, 0.44), false,
			Vector3.ZERO, 8, 0.95)
	var cauda_gato := Node3D.new()
	cauda_gato.name = "CaudaGato500"
	cauda_gato.position = Vector3(0.14, 0.1, -0.05)
	gato.add_child(cauda_gato)
	C.cilindro(cauda_gato, "CaudaGato", Vector3(0.05, -0.14, 0),
		0.02, 0.028, 0.34, Color(0.4, 0.38, 0.4), false,
		Vector3(0, 0, 16), 8, 0.95)
	_anim500["gato_cabeca"] = cabeca_gato
	_anim500["gato_cauda"] = cauda_gato
	_marcar_isento(gato)
	# ---------- 407) Sino de vento da varanda ---------------------
	var sino := _no500("SinoVento500", Vector3(-3.65, 2.72, -6.55))
	_insp500(sino, 407, "Sino de vento", "sino",
		"Tubinhos de metal balançando na brisa da noite.")
	sino.set_meta("som_interacao", "sino_vento")
	C.cilindro(sino, "FioSino", Vector3(0, 0.12, 0),
		0.004, 0.004, 0.24, Color(0.4, 0.36, 0.3), false,
		Vector3.ZERO, 5, 0.8)
	C.cilindro(sino, "DiscoSino", Vector3.ZERO, 0.09, 0.09, 0.025,
		madeira_esc, false, Vector3.ZERO, 14, 0.8)
	for i_tubo_sino: int in 5:
		var ang_sino: float = TAU * float(i_tubo_sino) / 5.0
		C.cilindro(sino, "TuboSino",
			Vector3(cos(ang_sino) * 0.065,
				-0.16 - 0.02 * float(i_tubo_sino % 3),
				sin(ang_sino) * 0.065),
			0.011, 0.011, 0.26 + 0.03 * float(i_tubo_sino % 3),
			metal, false, Vector3.ZERO, 8, 0.35)
	_anim500["sino"] = sino
	_marcar_isento(sino)
	# ---------- 408) Campainha e interfone da fachada -------------
	a.caixa(Vector3(-0.28, 1.5, -6.8), Vector3(0.11, 0.2, 0.05),
		Color(0.82, 0.82, 0.8))
	a.esfera(Vector3(-0.28, 1.55, -6.76), 0.018,
		Color(0.85, 0.35, 0.3), Vector3(1, 1, 0.5), 10, 8)
	a.caixa(Vector3(-0.28, 1.38, -6.765), Vector3(0.07, 0.05, 0.012),
		Color(0.35, 0.38, 0.42))
	# ---------- 409) Jardineira da janela e trepadeira ------------
	a.caixa(Vector3(-3.1, 1.12, -6.62), Vector3(1.35, 0.2, 0.26),
		Color(0.6, 0.36, 0.27))
	for i_flor_j: int in 8:
		var pos_flor := Vector3(-3.65 + float(i_flor_j) * 0.16,
			1.28, -6.62)
		a.esfera(pos_flor, 0.07, Color(0.3, 0.52, 0.32),
			Vector3(1, 0.7, 1), 10, 7)
		a.esfera(pos_flor + Vector3(0.03, 0.07, 0.04), 0.032,
			[Color(0.9, 0.45, 0.5), Color(0.95, 0.8, 0.4),
			Color(0.85, 0.55, 0.75)][i_flor_j % 3],
			Vector3.ONE, 8, 6)
	for i_trep: int in 7:
		var pos_trep := Vector3(-4.32, 0.45 + float(i_trep) * 0.34,
			-6.55 + 0.12 * sin(float(i_trep) * 1.7))
		a.folha_planta(pos_trep, Vector3(0.35, 0.8, 0.45),
			0.34, 0.2, Color(0.28, 0.5, 0.3), 0.18)
	# ---------- 410) Vasos de ervas no peitoril da sacada ---------
	for i_erva: int in 4:
		var pos_erva := Vector3(0.85 + float(i_erva) * 0.42, 3.98, -6.78)
		a.cilindro(pos_erva, 0.09, 0.07, 0.16,
			Color(0.64, 0.4, 0.3), 12)
		for i_folha_e: int in 4:
			var ang_e: float = TAU * float(i_folha_e) / 4.0 \
				+ float(i_erva)
			a.folha_planta(pos_erva + Vector3(0, 0.09, 0),
				Vector3(cos(ang_e) * 0.6, 0.85, sin(ang_e) * 0.6),
				0.2, 0.1, Color(0.38, 0.64, 0.36), 0.2)
	a.cilindro(Vector3(2.62, 4.0, -6.78), 0.06, 0.075, 0.18,
		Color(0.45, 0.62, 0.55), 12)


func _casa_500_rua(a: C.Malha, s: C.Malha, d: C.Malha,
		t: C.Malha, madeira: Color, madeira_esc: Color,
		metal: Color, eixo_z: Basis, eixo_x: Basis) -> void:
	# ---------- 411) Senhor lendo jornal no banco da calçada ------
	_vizinho(true, {"identidade": "senhor_jornal_500",
		"altura": 1.7, "pele": Color(0.66, 0.5, 0.4),
		"camisa": Color(0.82, 0.8, 0.74), "calca": Color(0.38, 0.36, 0.34),
		"cabelo": Color(0.75, 0.74, 0.72), "estilo_cabelo": "curto",
		"idade": 0.85}, Vector3(-8.6, 0.12, 0.55), 8.0, "sentado",
		[], 0.0, true)
	a.caixa(Vector3(-8.6, 0.42, 0.55), Vector3(1.7, 0.08, 0.5),
		madeira)
	for px_banco_r: float in [-9.3, -7.9]:
		a.caixa(Vector3(px_banco_r, 0.2, 0.55),
			Vector3(0.09, 0.4, 0.46), madeira_esc)
	a.caixa(Vector3(-8.6, 1.02, 0.86), Vector3(0.58, 0.42, 0.015),
		Color(0.9, 0.88, 0.82), Basis(Vector3.RIGHT, -0.35))
	# ---------- 412) Adolescente de skate na calçada --------------
	var skate := _no500("SkateRua500", Vector3(-4.0, 0.12, 1.15))
	skate.set_meta("item_500", 412)
	skate.add_to_group("casa_500")
	C.caixa(skate, "PranchaSkate", Vector3(0, 0.09, 0),
		Vector3(0.82, 0.03, 0.22), Color(0.75, 0.45, 0.3), false,
		Vector3.ZERO, 0.7)
	for px_roda_sk: float in [-0.28, 0.28]:
		for pz_roda_sk: float in [-0.09, 0.09]:
			C.cilindro(skate, "RodaSkate",
				Vector3(px_roda_sk, 0.04, pz_roda_sk),
				0.035, 0.035, 0.03, Color(0.9, 0.88, 0.84), false,
				Vector3(90, 0, 0), 10, 0.6)
	C.capsula(skate, "PernaSkate1", Vector3(-0.12, 0.48, 0),
		0.07, 0.72, Color(0.3, 0.34, 0.48), Vector3(0, 0, 8))
	C.capsula(skate, "PernaSkate2", Vector3(0.22, 0.42, 0.1),
		0.07, 0.66, Color(0.3, 0.34, 0.48), Vector3(18, 0, -24))
	C.capsula(skate, "TroncoSkate", Vector3(0.02, 1.12, 0),
		0.16, 0.62, Color(0.85, 0.6, 0.3), Vector3(0, 0, -6))
	C.esfera(skate, "CabecaSkate", Vector3(0.08, 1.62, 0), 0.13,
		Color(0.62, 0.45, 0.34), Vector3.ONE, false, 0.8)
	C.cilindro(skate, "BoneSkate", Vector3(0.08, 1.72, 0),
		0.135, 0.14, 0.07, Color(0.3, 0.42, 0.68), false,
		Vector3.ZERO, 14, 0.9)
	_anim500["skate"] = skate
	_marcar_isento(skate)
	# ---------- 413) Entregador de bicicleta com caixa térmica ----
	var entrega := _no500("EntregaBike500", Vector3(16.0, 0.02, 3.1))
	entrega.set_meta("item_500", 413)
	entrega.add_to_group("casa_500")
	var malha_entrega := C.Malha.new()
	for rx_ent: float in [-0.55, 0.55]:
		malha_entrega.cilindro(Vector3(rx_ent, 0.34, 0),
			0.34, 0.34, 0.035, Color(0.1, 0.1, 0.11), 20, eixo_z)
		for i_raio_ent: int in 6:
			var ang_raio: float = TAU * float(i_raio_ent) / 6.0
			malha_entrega.viga(Vector3(rx_ent, 0.34, 0),
				Vector3(rx_ent + cos(ang_raio) * 0.32,
					0.34 + sin(ang_raio) * 0.32, 0),
				0.006, metal, 4)
	malha_entrega.viga(Vector3(-0.55, 0.34, 0), Vector3(-0.05, 0.72, 0),
		0.022, Color(0.72, 0.3, 0.25), 6)
	malha_entrega.viga(Vector3(-0.05, 0.72, 0), Vector3(0.42, 0.78, 0),
		0.022, Color(0.72, 0.3, 0.25), 6)
	malha_entrega.viga(Vector3(0.42, 0.78, 0), Vector3(0.55, 0.34, 0),
		0.02, Color(0.72, 0.3, 0.25), 6)
	malha_entrega.caixa(Vector3(-0.62, 0.78, 0),
		Vector3(0.46, 0.46, 0.46), Color(0.85, 0.42, 0.25))
	malha_entrega.caixa(Vector3(-0.62, 0.78, 0.24),
		Vector3(0.4, 0.4, 0.02), Color(0.92, 0.9, 0.86))
	malha_entrega.caixa(Vector3(-0.05, 1.12, 0),
		Vector3(0.34, 0.58, 0.3), Color(0.85, 0.42, 0.25),
		Basis(Vector3.BACK, -0.3))
	malha_entrega.esfera(Vector3(0.14, 1.52, 0), 0.14,
		Color(0.58, 0.42, 0.32), Vector3.ONE, 12, 9)
	malha_entrega.cilindro(Vector3(0.14, 1.62, 0), 0.145, 0.15, 0.08,
		Color(0.85, 0.42, 0.25), 14)
	var entrega_mi: MeshInstance3D = malha_entrega.fechar(
		"BikeEntrega", C.material_vertice("metal_pintado", 0.55), false)
	entrega_mi.visibility_range_end = 62.0
	entrega.add_child(entrega_mi)
	_anim500["entrega"] = entrega
	_marcar_isento(entrega)
	# ---------- 414) Ônibus noturno com janelas acesas -------------
	var onibus := _no500("OnibusRua500", Vector3(-34.0, 0.02, 7.6))
	onibus.rotation_degrees = Vector3(0, 180, 0)
	onibus.set_meta("item_500", 414)
	onibus.add_to_group("casa_500")
	var malha_onibus := C.Malha.new()
	malha_onibus.caixa_chanfrada(Vector3(0, 1.55, 0),
		Vector3(10.5, 2.5, 2.5), Color(0.82, 0.8, 0.74), 0.16)
	malha_onibus.caixa(Vector3(0, 0.95, 1.26), Vector3(10.3, 0.55, 0.04),
		Color(0.3, 0.5, 0.68))
	for i_janela_on: int in 8:
		malha_onibus.caixa(Vector3(-4.2 + float(i_janela_on) * 1.15,
			2.05, 1.27), Vector3(0.92, 0.78, 0.03),
			Color(1.0, 0.86, 0.6))
		if i_janela_on % 2 == 0:
			malha_onibus.esfera(Vector3(-4.2 + float(i_janela_on) * 1.15,
				1.95, 1.29), 0.13, Color(0.3, 0.28, 0.3),
				Vector3(1, 1.25, 0.3), 10, 8)
	for rx_onibus: float in [-3.6, 3.6]:
		for rz_onibus: float in [-1.15, 1.15]:
			malha_onibus.cilindro(Vector3(rx_onibus, 0.48, rz_onibus),
				0.48, 0.48, 0.3, Color(0.08, 0.08, 0.09), 18, eixo_z)
	malha_onibus.caixa(Vector3(5.28, 1.0, -0.75),
		Vector3(0.06, 0.28, 0.5), Color(1.0, 0.94, 0.78))
	malha_onibus.caixa(Vector3(5.28, 1.0, 0.75),
		Vector3(0.06, 0.28, 0.5), Color(1.0, 0.94, 0.78))
	malha_onibus.caixa(Vector3(-5.28, 1.15, 0),
		Vector3(0.06, 0.3, 1.7), Color(0.85, 0.25, 0.2))
	var onibus_mi: MeshInstance3D = malha_onibus.fechar(
		"CorpoOnibus", C.material_vertice("metal_pintado", 0.45), false)
	onibus_mi.visibility_range_end = 95.0
	onibus.add_child(onibus_mi)
	_anim500["onibus"] = onibus
	_marcar_isento(onibus)
	# ---------- 415) Janela da vizinha com TV azul tremulando -----
	var mat_tv_vizinha := StandardMaterial3D.new()
	mat_tv_vizinha.albedo_color = Color(0.55, 0.7, 1.0)
	mat_tv_vizinha.emission_enabled = true
	mat_tv_vizinha.emission = Color(0.5, 0.68, 1.0)
	mat_tv_vizinha.emission_energy_multiplier = 1.1
	_anim500["tv_vizinha_mat"] = mat_tv_vizinha
	var janela_tv := _no500("JanelaTVVizinha500",
		Vector3(8.8, 1.82, -6.74))
	C.caixa(janela_tv, "VidroTVVizinha", Vector3.ZERO,
		Vector3(1.02, 1.02, 0.04), Color(0.55, 0.7, 1.0), false)
	(janela_tv.get_child(0).get_child(0) as MeshInstance3D) \
		.material_override = mat_tv_vizinha
	_marcar_isento(janela_tv)
	# ---------- 416) Halo do poste, poça com reflexo e mariposas -
	s.cilindro(Vector3(6.2, 0.055, 1.35), 0.85, 0.95, 0.018,
		Color(0.32, 0.42, 0.55), 20)
	s.quad_gradiente(Vector3(5.75, 0.07, 1.05), Vector3(6.65, 0.07, 1.05),
		Vector3(6.65, 0.07, 1.7), Vector3(5.75, 0.07, 1.7),
		Color(0.95, 0.82, 0.55), Color(0.95, 0.82, 0.55),
		Color(0.35, 0.45, 0.6), Color(0.35, 0.45, 0.6))
	var mariposas: GPUParticles3D = _particulas_esfera(self,
		"MariposasPoste500", Vector3(6.2, 4.55, 1.9), 14, 2.6, 30.0,
		Color(0.92, 0.88, 0.75, 0.75), 0.018, 6,
		Vector3(0.25, 0.1, 0.2), 55.0, 0.12, 0.3,
		Vector3(0, -0.02, 0), 0.8, 1.4)
	_antes(mariposas)
	mariposas.emitting = false
	# ---------- 417) Luz vermelha do topo do farol piscando -------
	var mat_topo_farol := StandardMaterial3D.new()
	mat_topo_farol.albedo_color = Color(0.95, 0.25, 0.2)
	mat_topo_farol.emission_enabled = true
	mat_topo_farol.emission = Color(0.95, 0.22, 0.18)
	mat_topo_farol.emission_energy_multiplier = 2.0
	_anim500["topo_farol_mat"] = mat_topo_farol
	var topo_farol := _no500("LuzTopoFarol500",
		Vector3(63, 31.6, 33))
	C.esfera(topo_farol, "BulboTopoFarol", Vector3.ZERO, 0.34,
		Color(0.95, 0.25, 0.2), Vector3.ONE, false, 0.4)
	(topo_farol.get_child(0).get_child(0) as MeshInstance3D) \
		.material_override = mat_topo_farol
	_marcar_isento(topo_farol)
	# ---------- 418) Lua crescente e faixa de estrelas ------------
	var malha_ceu := C.Malha.new()
	malha_ceu.esfera(Vector3(-38, 34, 52), 1.65,
		Color(0.94, 0.95, 0.9), Vector3(1, 1, 0.18), 20, 14)
	malha_ceu.esfera(Vector3(-37.35, 34.35, 52.12), 1.42,
		Color(0.07, 0.1, 0.2), Vector3(1, 1, 0.18), 20, 14)
	var rng_ceu := RandomNumberGenerator.new()
	rng_ceu.seed = 500425
	for i_estrela500: int in 130:
		var ex500: float = rng_ceu.randf_range(-70.0, 85.0)
		var ey500: float = rng_ceu.randf_range(24.0, 52.0)
		var ez500: float = rng_ceu.randf_range(38.0, 75.0)
		var brilho500: float = rng_ceu.randf_range(0.55, 1.0)
		malha_ceu.caixa(Vector3(ex500, ey500, ez500),
			Vector3.ONE * rng_ceu.randf_range(0.07, 0.16),
			Color(brilho500, brilho500, brilho500 * 1.05))
	for i_via: int in 46:
		var tt_via: float = float(i_via) / 45.0
		malha_ceu.esfera(Vector3(lerpf(-55.0, 70.0, tt_via),
			30.0 + 13.0 * tt_via + rng_ceu.randf_range(-1.6, 1.6),
			58.0 + rng_ceu.randf_range(-3.0, 3.0)),
			rng_ceu.randf_range(0.35, 0.8),
			Color(0.62, 0.7, 0.88), Vector3(1.6, 0.55, 0.2), 8, 6)
	var raiz_ceu := _no500("CeuNoite500", Vector3.ZERO)
	var ceu_mi: MeshInstance3D = malha_ceu.fechar("LuaEstrelas500",
		C.material(Color.WHITE, 1.0, 0.0, 0.85), false)
	# material() com emissão usa a cor do material, não do vértice:
	# troca por vértice emissivo simples via material_vertice.
	ceu_mi.material_override = C.material_vertice("generico", 1.0)
	ceu_mi.visibility_range_end = 220.0
	raiz_ceu.add_child(ceu_mi)
	_marcar_isento(raiz_ceu)
	# ---------- 419) Pipa presa no fio do poste -------------------
	var pipa := _no500("PipaFio500", Vector3(11.8, 5.6, 1.9))
	pipa.set_meta("item_500", 419)
	pipa.add_to_group("casa_500")
	var malha_pipa := C.Malha.new()
	malha_pipa.tri(Vector3(0, 0.42, 0), Vector3(-0.3, 0, 0),
		Vector3(0.3, 0, 0), Color(0.85, 0.4, 0.32))
	malha_pipa.tri(Vector3(-0.3, 0, 0), Vector3(0, -0.5, 0),
		Vector3(0.3, 0, 0), Color(0.95, 0.82, 0.4))
	malha_pipa.tubo_curvo([Vector3(0, -0.5, 0), Vector3(0.16, -0.85, 0.05),
		Vector3(-0.1, -1.2, 0), Vector3(0.12, -1.55, -0.04)],
		0.008, Color(0.9, 0.88, 0.84), 4, 12)
	for i_laco: int in 4:
		malha_pipa.caixa(Vector3(0.05 - 0.06 * float(i_laco % 2),
			-0.72 - 0.26 * float(i_laco), 0),
			Vector3(0.14, 0.05, 0.015),
			[Color(0.45, 0.7, 0.85), Color(0.9, 0.55, 0.6)][i_laco % 2],
			Basis(Vector3.BACK, 0.5))
	var pipa_mi: MeshInstance3D = malha_pipa.fechar("PipaMalha",
		TecidoCasa.material_casa({"vento": 0.9, "topo_y": 6.1,
			"base_y": 5.0, "escala": 50.0, "semente": 4.4}), false)
	pipa_mi.visibility_range_end = 55.0
	pipa.add_child(pipa_mi)
	a.tubo_curvo([Vector3(11.8, 6.05, 1.9), Vector3(10.6, 5.7, 1.9),
		Vector3(9.4, 5.95, 1.9)], 0.006, Color(0.85, 0.84, 0.8), 4, 10)
	_anim500["pipa"] = pipa
	_marcar_isento(pipa)
	# ---------- 420) Cachorro farejando a calçada -----------------
	var cao_rua := _no500("CachorroRua500", Vector3(-13.5, 0.12, 0.75))
	cao_rua.set_meta("item_500", 420)
	cao_rua.add_to_group("casa_500")
	C.esfera(cao_rua, "CorpoCaoRua", Vector3(0, 0.36, 0), 0.21,
		Color(0.55, 0.42, 0.3), Vector3(1.45, 0.82, 0.78), false, 0.95)
	var cabeca_cao_rua := Node3D.new()
	cabeca_cao_rua.name = "CabecaCaoRua500"
	cabeca_cao_rua.position = Vector3(0.34, 0.42, 0)
	cao_rua.add_child(cabeca_cao_rua)
	C.esfera(cabeca_cao_rua, "CabecaCaoRua", Vector3.ZERO, 0.13,
		Color(0.58, 0.45, 0.32), Vector3.ONE, false, 0.95)
	C.caixa(cabeca_cao_rua, "FocinhoCaoRua", Vector3(0.15, -0.05, 0),
		Vector3(0.17, 0.1, 0.12), Color(0.5, 0.38, 0.27), false)
	for lado_orelha_cr: float in [-1.0, 1.0]:
		C.caixa(cabeca_cao_rua, "OrelhaCaoRua",
			Vector3(-0.03, 0.1, lado_orelha_cr * 0.1),
			Vector3(0.06, 0.15, 0.05), Color(0.42, 0.32, 0.23),
			false, Vector3(lado_orelha_cr * 16, 0, 0))
	for px_cao_r: float in [-0.2, 0.2]:
		for pz_cao_r: float in [-0.11, 0.11]:
			C.cilindro(cao_rua, "PernaCaoRua",
				Vector3(px_cao_r, 0.15, pz_cao_r), 0.033, 0.028, 0.3,
				Color(0.52, 0.4, 0.29), false, Vector3.ZERO, 8, 0.95)
	var cauda_cao_rua := Node3D.new()
	cauda_cao_rua.name = "CaudaCaoRua500"
	cauda_cao_rua.position = Vector3(-0.32, 0.44, 0)
	cao_rua.add_child(cauda_cao_rua)
	C.cilindro(cauda_cao_rua, "CaudaCaoRua", Vector3(-0.13, 0.07, 0),
		0.02, 0.03, 0.3, Color(0.5, 0.38, 0.27), false,
		Vector3(0, 0, 62), 8, 0.95)
	_anim500["cao_rua"] = cao_rua
	_anim500["cao_rua_cabeca"] = cabeca_cao_rua
	_anim500["cao_rua_cauda"] = cauda_cao_rua
	_marcar_isento(cao_rua)


## Animação da onda 500 (só era antes): pêndulo, disco, rede,
## móbile, ventilador, sino, gato, cachorros, skate, entrega,
## ônibus, pipa e emissões que respiram. Barato: senos e wraps.
func _atualizar_casa_500(delta: float) -> void:
	if _anim500.is_empty() or not era_antes:
		return
	var t: float = _tempo
	var pendulo := _anim500.get("pendulo") as Node3D
	if pendulo != null:
		pendulo.rotation.z = 0.32 * sin(t * 3.4)
	var disco := _anim500.get("disco") as Node3D
	if disco != null:
		disco.rotation.y += delta * 3.6
	var rede := _anim500.get("rede") as Node3D
	if rede != null:
		rede.rotation.x = 0.045 * sin(t * 0.9)
		rede.position.y = 1.05 + 0.015 * sin(t * 1.8)
	var mobile := _anim500.get("mobile") as Node3D
	if mobile != null:
		mobile.rotation.y += delta * 0.45
	var vent := _anim500.get("ventilador_pe") as Node3D
	if vent != null:
		vent.rotation.y = 0.65 * sin(t * 0.7)
	var sino := _anim500.get("sino") as Node3D
	if sino != null:
		sino.rotation.z = 0.09 * sin(t * 1.6)
		sino.rotation.x = 0.06 * sin(t * 2.1 + 1.0)
	var gato_cabeca := _anim500.get("gato_cabeca") as Node3D
	if gato_cabeca != null:
		gato_cabeca.rotation.y = 0.55 * sin(t * 0.42)
	var gato_cauda := _anim500.get("gato_cauda") as Node3D
	if gato_cauda != null:
		gato_cauda.rotation.x = 0.35 * sin(t * 1.9)
	var cao_dorme := _anim500.get("cao_dorme") as Node3D
	if cao_dorme != null:
		cao_dorme.scale.y = 1.0 + 0.045 * sin(t * 1.7)
	var cauda_cao := _anim500.get("cauda_cao") as Node3D
	if cauda_cao != null:
		cauda_cao.rotation.y = 0.3 * maxf(0.0, sin(t * 0.8)) \
			* sin(t * 7.0)
	var skate := _anim500.get("skate") as Node3D
	if skate != null:
		skate.position.x = -4.0 + 7.5 * sin(t * 0.32)
		skate.rotation.y = 0.0 if cos(t * 0.32) >= 0.0 else PI
		skate.position.y = 0.12 + 0.02 * absf(sin(t * 3.2))
	var entrega := _anim500.get("entrega") as Node3D
	if entrega != null:
		entrega.position.x -= delta * 4.6
		if entrega.position.x < -42.0:
			entrega.position.x = 42.0
	var onibus := _anim500.get("onibus") as Node3D
	if onibus != null:
		onibus.position.x += delta * 6.8
		if onibus.position.x > 58.0:
			onibus.position.x = -58.0
	var pipa := _anim500.get("pipa") as Node3D
	if pipa != null:
		pipa.rotation.z = 0.16 * sin(t * 1.25)
		pipa.rotation.x = 0.1 * sin(t * 1.7 + 0.6)
	var cao_rua := _anim500.get("cao_rua") as Node3D
	if cao_rua != null:
		cao_rua.position.x = -13.5 + 3.2 * sin(t * 0.21)
		cao_rua.rotation.y = 0.0 if cos(t * 0.21) >= 0.0 else PI
	var cao_cabeca := _anim500.get("cao_rua_cabeca") as Node3D
	if cao_cabeca != null:
		cao_cabeca.rotation.z = -0.38 + 0.16 * sin(t * 2.6)
	var cao_cauda := _anim500.get("cao_rua_cauda") as Node3D
	if cao_cauda != null:
		cao_cauda.rotation.y = 0.5 * sin(t * 6.5)
	var mat_luzinhas := _anim500.get("luzinhas_mat") \
		as StandardMaterial3D
	if mat_luzinhas != null:
		mat_luzinhas.emission_energy_multiplier = 1.45 \
			+ 0.35 * sin(t * 2.3)
	var mat_tv := _anim500.get("tv_vizinha_mat") as StandardMaterial3D
	if mat_tv != null:
		mat_tv.emission_energy_multiplier = 1.0 \
			+ 0.28 * sin(t * 9.0) + 0.18 * sin(t * 23.0)
	var mat_topo := _anim500.get("topo_farol_mat") \
		as StandardMaterial3D
	if mat_topo != null:
		mat_topo.emission_energy_multiplier = 2.2 \
			if sin(t * 1.9) > 0.55 else 0.12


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
		"CalcadaNorte": "calcada", "MeioFioSul": "meio_fio",
		"MeioFioNorte": "meio_fio", "LajeCaida": "concreto",
		"Ciclovia": "ciclovia", "CicloviaCanal3": "ciclovia",
		"SarjetaSul": "asfalto_remendado", "SarjetaNorte": "asfalto_remendado",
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
## Assinatura de fusão sem duplicar material/malha por peça: antes
## cada MeshInstance candidato ganhava duplicate() + BoxMesh novo,
## mesmo quando o grupo nem atingia o mínimo pra fundir.
var _cache_fusao_mat: Dictionary = {}
var _cache_fusao_malha: Dictionary = {}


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
			if not _cache_fusao_mat.has(mat_sig):
				var dup := sm.duplicate() as StandardMaterial3D
				dup.albedo_color = Color.WHITE
				dup.vertex_color_use_as_albedo = true
				_cache_fusao_mat[mat_sig] = dup
			mat_fusao = _cache_fusao_mat[mat_sig]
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
		var chave_vento: String = "vento_dup|" + mat_sig
		if not _cache_fusao_mat.has(chave_vento):
			var dup2 := sh.duplicate() as ShaderMaterial
			dup2.set_shader_parameter("tint", Color.WHITE)
			_cache_fusao_mat[chave_vento] = dup2
		mat_fusao = _cache_fusao_mat[chave_vento]
	else:
		return {}

	var transform: Transform3D = mi.global_transform
	var mesh_unidade: Mesh
	var malha_sig: String
	if mi.mesh is BoxMesh:
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		if categoria == "cor":
			if not _cache_fusao_malha.has("box_unit"):
				var caixa := BoxMesh.new()
				caixa.size = Vector3.ONE
				_cache_fusao_malha["box_unit"] = caixa
			mesh_unidade = _cache_fusao_malha["box_unit"]
			malha_sig = "box_unit"
			transform.basis = transform.basis * Basis.from_scale(tam)
		else:
			mesh_unidade = mi.mesh
			malha_sig = "box|%.2f,%.2f,%.2f" % [tam.x, tam.y, tam.z]
	elif mi.mesh is QuadMesh:
		var tam_q: Vector2 = (mi.mesh as QuadMesh).size
		mesh_unidade = Visual.quad_unitario()
		malha_sig = "quad_unit"
		transform.basis = transform.basis * Basis.from_scale(Vector3(tam_q.x, tam_q.y, 1.0))
	elif mi.mesh is CylinderMesh:
		var cil := mi.mesh as CylinderMesh
		mesh_unidade = mi.mesh
		malha_sig = "cil|%.3f|%.3f|%.2f|%d" % [cil.top_radius, cil.bottom_radius,
			cil.height, cil.radial_segments]
	elif mi.mesh is SphereMesh and categoria == "cor":
		var esf := mi.mesh as SphereMesh
		if not _cache_fusao_malha.has("esf_unit"):
			var esfera := SphereMesh.new()
			esfera.radius = 0.5
			esfera.height = 1.0
			esfera.radial_segments = 16
			esfera.rings = 10
			_cache_fusao_malha["esf_unit"] = esfera
		mesh_unidade = _cache_fusao_malha["esf_unit"]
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


## Fusão geométrica por zona/material (Frente W): o que o MultiMesh de
## _fundir_estaticos não alcança — malha única por peça (copa/tronco de
## árvore por semente, camada de casa/bloco/mercado, lataria de carro,
## prop CC0) — vira 1 MeshInstance por célula de 20m × material ×
## faixa × sombra × grupos, com a geometria assada no lugar (volume,
## cor, UV, normal e tangente idênticos; albedo/tint vai pra cor de
## vértice via C.assinatura_fusao). Draws do cenário profundo caem
## sem tirar volume: a geometria é a mesma, só a submissão junta
## (tris contados sobem um pouco pela AABB da célula no frustum —
## medido em docs/otimizacao-medicoes.md, Frente W). Seguro por construção, igual ao _fundir_estaticos:
## - colisão não é tocada (shape é irmão; só o desenho funde);
## - era: peça de era (grupo ou nome de destruição) funde sob raiz
##   própria da mesma era (aplicar_era liga/desliga junto; colisão
##   fica nos nós originais); casa/farol que mudam de transform
##   entre eras (_casas_era) fundem dentro do próprio nó
##   (geometria relativa, inclinação da era continua valendo);
## - animado/referenciado fora: varal, pombos, pássaros, bandeira,
##   ventilador, porta-ponte, rádio, itens, vizinhos/cachorro/aves,
##   papéis no vento, TV, vidro que troca de material entre eras,
##   água (offset animado), janelas TV/vela e puzzles da rota
##   (viga/corda/alambrado) são excluídos por ancestral/rótulo;
## - faixa de visibilidade, cast_shadow e grupos (visual_detalhe/
##   visual_vento/decor_distante/vegetacao_densa) entram na chave e
##   são preservados no nó fundido, p/ otimizacao auditar igual.
##   Faixa entra em bandas (mínimo da banda) e ganha folga até a
##   peça mais longe do centroide (teto 7m; sem isso peça na borda
##   sumiria antes da faixa dela); meta otim_tamanho guarda a
##   classe de tamanho da peça (corte de sombra da otimizacao
##   continua por peça, não pela célula). MultiMesh pequeno
##   (<=320 instâncias) é absorvido na mesma chave em duas fases;
##   lote grande continua instanciado + chunking.
## - copa fundida perde a micro-rotação do _process (±0,02 rad) e a
##   fase/peso do vento no shader passam a ser da célula — balanço
##   continua, dessincronizado por zona em vez de por árvore.
const CELULA_FUSAO_GEO: float = 20.0
var _fundidos_geo_total: int = 0
var _fundidos_geo_grupos: int = 0


var _raiz_fusao_antes: Node3D
var _raiz_fusao_depois: Node3D


## Raiz de era da fusão geométrica: peças de era (grupo era_antes/
## era_depois ou nome de destruição) fundem sob uma raiz própria da
## mesma era — aplicar_era liga/desliga a raiz fundida junto, e a
## colisão continua nos nós originais (que seguem existindo).
func _raiz_fusao_era(antes: bool) -> Node3D:
	if antes:
		if _raiz_fusao_antes == null:
			_raiz_fusao_antes = Node3D.new()
			_raiz_fusao_antes.name = "FundidoGeoEraAntes"
			_raiz_fusao_antes.add_to_group("era_antes")
			_raiz_fusao_antes.visible = false  # mundo monta no depois
			add_child(_raiz_fusao_antes)
		return _raiz_fusao_antes
	if _raiz_fusao_depois == null:
		_raiz_fusao_depois = Node3D.new()
		_raiz_fusao_depois.name = "FundidoGeoEraDepois"
		_raiz_fusao_depois.add_to_group("era_depois")
		add_child(_raiz_fusao_depois)
	return _raiz_fusao_depois


## Banda de faixa de visibilidade da fusão: sem isso cada faixa
## explícita (62/68/76/85/88/92...) vira um nó fundido próprio e a
## fusão fragmenta. Vale o mínimo da banda; a folga de meia célula
## devolve a diferença na prática (peça some no máximo ~10m antes).
func _banda_faixa(faixa: float) -> float:
	if faixa <= 40.0:
		return 38.0
	if faixa <= 55.0:
		return 48.0
	if faixa <= 70.0:
		return 62.0
	if faixa <= 90.0:
		return 76.0
	if faixa <= 110.0:
		return 92.0
	if faixa <= 140.0:
		return 110.0
	return 150.0


func _fundir_geometria() -> void:
	var excluidos: Dictionary = {}
	for lista: Array in [_roupas_varal, _pombos, _vento_itens]:
		for n: Variant in lista:
			if n is Node:
				excluidos[n] = true
	for dados_ave: Array in _passaros:
		if dados_ave[0] is Node:
			excluidos[dados_ave[0]] = true
	for n2: Node in [_bandeira, _ventilador, porta, radio]:
		if n2 != null:
			excluidos[n2] = true
	for id: String in itens.keys():
		if itens[id] is Node:
			excluidos[itens[id]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var casas_era_set: Dictionary = {}
	for entrada: Dictionary in _casas_era:
		casas_era_set[entrada["no"]] = true
	var janelas_era_set: Dictionary = {}
	for entrada_j: Dictionary in _janelas_era:
		janelas_era_set[entrada_j["no"]] = true

	# Pai de fusão de um nó: {} = fora (animado/personagem/excluído);
	# {pai, local} — local=true só casa/farol de era (geometria
	# relativa ao nó, sem célula); era/destruição vai pra raiz de era
	# da fusão e funde por célula igual ao resto do bairro.
	var pai_de := func(no: Node) -> Dictionary:
		var pai_fusao: Node = self
		var local: bool = false
		var era: int = -1  # -1 nenhuma, 0 depois, 1 antes
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) or janelas_era_set.has(ancestral):
				return {}
			# Malha fundida de era (50b/200): ja e 1 draw; absorver
			# apagava o no e quebrava a troca de era/QA.
			if ancestral.has_meta("nao_fundir") \
					and bool(ancestral.get_meta("nao_fundir")):
				return {}
			if ancestral.is_in_group("personagem"):
				return {}
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with("corpo_mint.gd")):
				return {}
			if casas_era_set.has(ancestral):
				pai_fusao = ancestral
				local = true
			if ancestral.is_in_group("era_antes"):
				era = 1
			elif ancestral.is_in_group("era_depois") \
					or _rotulo(ancestral) in NOMES_DESTRUICAO:
				era = 0
			ancestral = ancestral.get_parent()
		if not local and era >= 0:
			pai_fusao = _raiz_fusao_era(era == 1)
		return {"pai": pai_fusao, "local": local}

	var grupos: Dictionary = {}
	# Chave do grupo de um item (peça ou instância).
	var chave_de := func(pai_fusao: Node, local: bool,
			pos_global: Vector3, assinatura: Dictionary, faixa: float,
			sombra: GeometryInstance3D.ShadowCastingSetting,
			grupos_str: String, classe_tam: int,
			com_tangente: bool) -> String:
		var celula: String = "local"
		if not local:
			celula = "%d,%d" % [floori(pos_global.x / CELULA_FUSAO_GEO),
				floori(pos_global.z / CELULA_FUSAO_GEO)]
		return "%d|%s|%s|%.0f|%d|%s|%d|%d" % [
			pai_fusao.get_instance_id(), celula, assinatura["chave"],
			faixa, int(sombra), grupos_str, classe_tam,
			1 if com_tangente else 0]
	# Registra um item no grupo da sua chave.
	var registrar := func(pai_fusao: Node, local: bool,
			pos_global: Vector3, assinatura: Dictionary, faixa: float,
			sombra: GeometryInstance3D.ShadowCastingSetting,
			grupos_str: String, classe_tam: int, com_tangente: bool,
			rotulo: String, item: Dictionary, verts: int) -> void:
		var celula: String = "local"
		if not local:
			celula = "%d,%d" % [floori(pos_global.x / CELULA_FUSAO_GEO),
				floori(pos_global.z / CELULA_FUSAO_GEO)]
		var chave: String = chave_de.call(pai_fusao, local, pos_global,
			assinatura, faixa, sombra, grupos_str, classe_tam,
			com_tangente)
		if not grupos.has(chave):
			grupos[chave] = {"pai": pai_fusao, "local": local,
				"celula": celula, "itens": [], "assinatura": assinatura,
				"faixa": faixa, "sombra": sombra, "grupos": grupos_str,
				"classe_tam": classe_tam, "com_tangente": com_tangente,
				"rotulo": rotulo, "verts": 0, "remover": {}}
		(grupos[chave]["itens"] as Array).append(item)
		grupos[chave]["verts"] = int(grupos[chave]["verts"]) + verts
		if item.has("remover"):
			(grupos[chave]["remover"] as Dictionary)[item["remover"]] = true

	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.material_override == null \
				or mi.mesh.get_surface_count() != 1 \
				or (mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh) \
					.get_blend_shape_count() > 0) \
				or mi.skin != null \
				or not mi.visible or mi.visibility_range_begin > 0.0 \
				or mi.get_child_count() > 0 \
				or mi.is_in_group("visual_feixe"):
			continue
		if mi.material_override == _agua_mat \
				or mi.material_override == _janela_tv_mat \
				or mi.material_override == _janela_vela_mat:
			continue
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if rotulo in ["TVLigada", "TelaTV", "VigaPuzzle", "CordaCanal4",
				"AlambradoRota", "TabuaCapo"] \
				or rotulo.begins_with("Agua"):
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if posicoes == null or posicoes.is_empty() \
				or posicoes.size() > 24000:
			continue  # peça gigante sozinha já é 1 draw; não duplica
		var destino: Dictionary = pai_de.call(mi)
		if destino.is_empty():
			continue
		var assinatura: Dictionary = C.assinatura_fusao(mi.material_override)
		if assinatura.is_empty():
			continue
		var tangentes_orig: Variant = arrays[Mesh.ARRAY_TANGENT]
		var com_tangente: bool = tangentes_orig != null \
			and (tangentes_orig as PackedFloat32Array).size() >= 4
		var escala: Vector3 = mi.global_transform.basis.get_scale()
		var caixa_tam: Vector3 = mi.mesh.get_aabb().size
		var tamanho: float = maxf(caixa_tam.x * absf(escala.x),
			maxf(caixa_tam.y * absf(escala.y), caixa_tam.z * absf(escala.z)))
		var classe_tam: int = 0 if tamanho < 0.85 else (1 if tamanho < 1.4 else 2)
		var faixa: float = mi.visibility_range_end
		if faixa <= 0.0:
			# Mesmos padrões da otimizacao por tamanho de peça.
			faixa = [48.0, 80.0, 130.0][classe_tam]
		var grupos_mi: String = ""
		for g: String in ["visual_detalhe", "visual_vento",
				"decor_distante", "vegetacao_densa"]:
			if mi.is_in_group(g):
				grupos_mi += g + ";"
		registrar.call(destino["pai"], destino["local"],
			mi.global_position, assinatura, _banda_faixa(faixa),
			mi.cast_shadow, grupos_mi, classe_tam, com_tangente, rotulo,
			{"arrays": arrays, "transform": mi.global_transform,
				"assinatura": assinatura, "remover": mi},
			posicoes.size())

	# MultiMesh pequeno (lote de janela/sacada/caco, Fundido_* do
	# _fundir_estaticos) também entra: instância vira geometria na
	# mesma chave e some um draw por lote. Lote grande (grama/mato/
	# pedras) continua instanciado + chunking da otimizacao — expandir
	# 1.500 tufos trocaria draw call por memória de vértice.
	for no_mm: Node in find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null \
				or mmi.material_override == null \
				or mmi.multimesh.mesh.get_surface_count() != 1 \
				or not mmi.visible or mmi.visibility_range_begin > 0.0 \
				or mmi.get_child_count() > 0:
			continue
		var mm: MultiMesh = mmi.multimesh
		if mm.instance_count == 0 or mm.instance_count > 320:
			continue
		var arrays_mm: Array = mm.mesh.surface_get_arrays(0)
		var posicoes_mm: PackedVector3Array = arrays_mm[Mesh.ARRAY_VERTEX]
		if posicoes_mm == null or posicoes_mm.is_empty() \
				or posicoes_mm.size() * mm.instance_count > 70000:
			continue
		# Driver dummy (headless) não retém transform de instância:
		# tudo na origem = não absorve (no aparelho/opengl absorve).
		var origens_variadas: bool = false
		for i: int in mm.instance_count:
			if mm.get_instance_transform(i).origin.length_squared() > 0.01:
				origens_variadas = true
				break
		if not origens_variadas and mm.instance_count > 1:
			continue
		var destino_mm: Dictionary = pai_de.call(mmi)
		if destino_mm.is_empty():
			continue
		var assinatura_mm: Dictionary = C.assinatura_fusao(
			mmi.material_override)
		if assinatura_mm.is_empty():
			continue
		var tangentes_mm: Variant = arrays_mm[Mesh.ARRAY_TANGENT]
		var com_tangente_mm: bool = tangentes_mm != null \
			and (tangentes_mm as PackedFloat32Array).size() >= 4
		var caixa_mm: Vector3 = mm.mesh.get_aabb().size
		var tamanho_mm: float = maxf(caixa_mm.x,
			maxf(caixa_mm.y, caixa_mm.z))
		var classe_mm: int = 0 if tamanho_mm < 0.85 \
			else (1 if tamanho_mm < 1.4 else 2)
		var faixa_mm: float = mmi.visibility_range_end
		if faixa_mm <= 0.0:
			faixa_mm = [48.0, 80.0, 130.0][classe_mm]
		var grupos_mm: String = ""
		for g_mm: String in ["visual_detalhe", "visual_vento",
				"decor_distante", "vegetacao_densa"]:
			if mmi.is_in_group(g_mm):
				grupos_mm += g_mm + ";"
		# Aceitação em duas fases: o lote só é absorvido se TODOS os
		# grupos das instâncias dele forem fundir (>=2 itens e teto
		# de vértices, contando o que já está registrado) — remover
		# lote com instância em grupo não fundido apagaria geometria.
		var cor_base: Color = assinatura_mm["cor"]
		var itens_mm: Array = []
		var contagem_chave: Dictionary = {}
		for i2: int in mm.instance_count:
			var t_inst: Transform3D = mmi.global_transform \
				* mm.get_instance_transform(i2)
			var assinatura_inst: Dictionary = assinatura_mm.duplicate()
			if mm.use_colors:
				var cor_inst: Color = mm.get_instance_color(i2)
				assinatura_inst["cor"] = Color(
					cor_base.r * cor_inst.r, cor_base.g * cor_inst.g,
					cor_base.b * cor_inst.b, cor_base.a * cor_inst.a)
			var chave_inst: String = chave_de.call(destino_mm["pai"],
				destino_mm["local"], t_inst.origin, assinatura_inst,
				_banda_faixa(faixa_mm), mmi.cast_shadow, grupos_mm,
				classe_mm, com_tangente_mm)
			contagem_chave[chave_inst] = \
				int(contagem_chave.get(chave_inst, 0)) + 1
			itens_mm.append([t_inst, assinatura_inst])
		var absorver_mm: bool = true
		for chave_mm: String in contagem_chave.keys():
			var itens_existentes: int = 0
			var verts_existentes: int = 0
			if grupos.has(chave_mm):
				itens_existentes = (grupos[chave_mm]["itens"]
					as Array).size()
				verts_existentes = int(grupos[chave_mm]["verts"])
			if itens_existentes + int(contagem_chave[chave_mm]) < 2 \
					or verts_existentes + int(contagem_chave[chave_mm]) \
					* posicoes_mm.size() > 180000:
				absorver_mm = false
				break
		if not absorver_mm:
			continue
		for item_mm: Array in itens_mm:
			registrar.call(destino_mm["pai"], destino_mm["local"],
				(item_mm[0] as Transform3D).origin, item_mm[1],
				_banda_faixa(faixa_mm), mmi.cast_shadow, grupos_mm,
				classe_mm, com_tangente_mm, _rotulo(mmi),
				{"arrays": arrays_mm, "transform": item_mm[0],
					"assinatura": item_mm[1], "remover": mmi},
				posicoes_mm.size())

	for chave: String in grupos.keys():
		var grupo: Dictionary = grupos[chave]
		var itens_g: Array = grupo["itens"]
		if itens_g.size() < 2 or int(grupo["verts"]) > 180000:
			continue
		var pai: Node = grupo["pai"]
		# Origem do nó fundido: centroide das peças (faixa de
		# visibilidade mede daqui; folga = distância à peça mais
		# longe, teto 7m) ou o próprio pai local (casa/farol de era).
		var origem_local := Vector3.ZERO
		var faixa_extra: float = 0.0
		if not bool(grupo["local"]):
			var centroide := Vector2.ZERO
			for item_c: Dictionary in itens_g:
				var origem_c: Vector3 = (item_c["transform"]
					as Transform3D).origin
				centroide += Vector2(origem_c.x, origem_c.z)
			centroide /= float(itens_g.size())
			origem_local = Vector3(centroide.x, 0.0, centroide.y)
			var dist_max: float = 0.0
			for item_c2: Dictionary in itens_g:
				var origem_c2: Vector3 = (item_c2["transform"]
					as Transform3D).origin
				dist_max = maxf(dist_max, centroide.distance_to(
					Vector2(origem_c2.x, origem_c2.z)))
			faixa_extra = clampf(dist_max, 2.0, 7.0)
		var pai_global: Transform3D = (pai as Node3D).global_transform \
			if pai is Node3D else Transform3D.IDENTITY
		var inv_origem: Transform3D = (pai_global * Transform3D(
			Basis.IDENTITY, origem_local)).affine_inverse()
		var malha_fundida := C.Malha.new()
		for item: Dictionary in itens_g:
			# Cor/UV assados são da peça (mesma chave, albedo próprio).
			malha_fundida.absorver(item["arrays"],
				inv_origem * (item["transform"] as Transform3D),
				item["assinatura"]["cor"], bool(grupo["com_tangente"]),
				item["assinatura"]["uv_mult"],
				item["assinatura"]["uv_add"])
		if malha_fundida.tris() == 0:
			continue
		var mi_fundido: MeshInstance3D = malha_fundida.fechar(
			"FundidoGeo_" + String(grupo["rotulo"]),
			grupo["assinatura"]["material"])
		mi_fundido.set_meta("otim_fundido_geo", true)
		mi_fundido.set_meta("otim_tamanho",
			[0.8, 1.2, 2.0][int(grupo["classe_tam"])])
		mi_fundido.position = origem_local
		var faixa_base: float = float(grupo["faixa"])
		if faixa_base >= 100.0:
			faixa_extra = 0.0  # marco longe: folga não muda nada
		var faixa_fundida: float = faixa_base + faixa_extra
		mi_fundido.visibility_range_end = faixa_fundida
		mi_fundido.visibility_range_end_margin = \
			maxf(6.0, faixa_fundida * 0.1)
		mi_fundido.set_meta("otim_faixa_base", faixa_base)
		mi_fundido.set_meta("otim_faixa_extra", faixa_extra)
		mi_fundido.cast_shadow = int(grupo["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		var margem_aabb: float = 0.35 if "visual_vento" in \
			String(grupo["grupos"]) else 0.05
		mi_fundido.custom_aabb = AABB(
			malha_fundida.caixa_min - Vector3.ONE * margem_aabb,
			(malha_fundida.caixa_max - malha_fundida.caixa_min)
			+ Vector3.ONE * margem_aabb * 2.0)
		for g2: String in String(grupo["grupos"]).split(";", false):
			mi_fundido.add_to_group(g2)
		pai.add_child(mi_fundido)
		var remover_entrada: Dictionary = {}
		for item_r: Dictionary in itens_g:
			if item_r.has("remover"):
				remover_entrada[item_r["remover"]] = true
		# Sem tipo: o mesmo lote pode estar em 2 grupos fundidos e
		# já ter sido liberado pelo primeiro.
		for no_remover: Variant in remover_entrada.keys():
			if is_instance_valid(no_remover) \
					and (no_remover as Node).get_parent() != null:
				(no_remover as Node).get_parent().remove_child(no_remover)
				(no_remover as Node).free()
		_fundidos_geo_total += itens_g.size()
		_fundidos_geo_grupos += 1


## Zona grossa p/ faixa/sombra de CC0 (Frente BW): casa e mercado
## por dentro sao interior (sombra do sol nao le, faixa curta);
## quintal e a area de servico/fachada; praca fica como estava.
func _zona_bw(pos: Vector3) -> String:
	if pos.x > 48.0 and pos.z > 18.0:
		return "praca"
	if pos.x >= -5.4 and pos.x <= 5.4:
		if pos.z >= -16.0 and pos.z <= -7.0:
			return "casa"
		if pos.z > -7.0 and pos.z <= -1.2:
			return "quintal"
	if pos.x >= 32.0 and pos.x <= 46.0 and pos.z >= -16.3 \
			and pos.z <= -5.6:
		return "mercado_dentro"
	return "rua"


## Comodo/celula da fusao BW: AABB do fundido fica no comodo (o
## frustum nao arrasta tris do quarto pra cozinha) e a faixa mede
## do centroide do comodo, nao do bairro.
func _comodo_bw(pos: Vector3) -> String:
	if pos.x >= -5.4 and pos.x <= 5.4:
		if pos.z < -11.3 and pos.z >= -16.0:
			if pos.x < -1.3:
				return "quarto"
			return "cozinha" if pos.x >= 0.8 else "corredor_casa"
		if pos.z >= -11.3 and pos.z <= -7.0:
			return "sala"
		if pos.z > -7.0 and pos.z <= -1.2:
			return "quintal"
		if pos.z > -1.2 and pos.z <= 3.5:
			return "fachada_casa"
	if pos.x >= 32.0 and pos.x <= 46.0:
		if pos.z >= -16.3 and pos.z <= -5.6:
			return "mercado_dentro"
		if pos.z > -5.6 and pos.z <= 3.5:
			return "mercado_frente"
	return "rua_%d_%d" % [floori(pos.x / 16.0), floori(pos.z / 16.0)]


## Raiz CC0 ancestral (meta cc0 do modelo_cc0) ou null.
func _raiz_cc0(no: Node) -> Node3D:
	var atual: Node = no
	while atual != null and atual != self:
		if atual.has_meta("cc0"):
			return atual as Node3D
		atual = atual.get_parent()
	return null


var _tam_cc0_cache: Dictionary = {}


## Maior eixo da AABB mundial da raiz CC0 (cache por instancia):
## faixa/sombra valem pelo objeto inteiro, nao pela portinha dele.
func _tam_raiz_cc0(raiz: Node3D) -> float:
	var id_raiz: int = raiz.get_instance_id()
	if _tam_cc0_cache.has(id_raiz):
		return float(_tam_cc0_cache[id_raiz])
	var caixa := AABB()
	var primeiro: bool = true
	for sub: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := sub as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: AABB = mi.global_transform * mi.mesh.get_aabb()
		caixa = a if primeiro else caixa.merge(a)
		primeiro = false
	var tam: float = 1.0
	if not primeiro:
		tam = maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	_tam_cc0_cache[id_raiz] = tam
	return tam


## Banda de faixa da fusao BW (mais fina que a da W no curto:
## interior vive entre 26 e 55m e banda grossa devolvia o ganho).
func _banda_faixa_bw(faixa: float) -> float:
	if faixa <= 25.0:
		return 24.0
	if faixa <= 29.0:
		return 28.0
	if faixa <= 33.0:
		return 32.0
	if faixa <= 39.0:
		return 38.0
	if faixa <= 46.0:
		return 44.0
	if faixa <= 55.0:
		return 52.0
	if faixa <= 70.0:
		return 66.0
	if faixa <= 90.0:
		return 85.0
	if faixa <= 115.0:
		return 108.0
	if faixa <= 140.0:
		return 132.0
	return 150.0


## Fusao do dressing estatico que a Frente W nao alcanca (Frente
## BW): CC0 nasce com material por superficie (surface override,
## 1-5 superficies por modelo) e a W exige material_override +
## superficie unica, entao nenhum CC0 fundia; dressing da era
## antes nasce visible=false e a W pula invisivel. Aqui funde por
## comodo x era x material (assinatura_fusao: textura por
## identidade, tint assado na cor de vertice) x banda de faixa x
## sombra x tangente, geometria identica assada no lugar — draw
## cai, volume/tris perto nao mudam, tris longe caem pela faixa
## curta do _aplicar_lod. Seguro igual a W:
## - colisao nao e tocada (shape e irmao; raiz CC0/era continua
##   existindo com nome/meta/colisao, so o desenho funde);
## - era: peca de era funde sob a raiz de era da W (aplicar_era
##   liga/desliga junto), peca das duas eras funde sob o mundo;
## - fora: animado/referenciado (ventilador, varal, pombos,
##   passaros, bandeira, porta, radio, itens, loot, vizinhos,
##   cachorro, aves, vento, casas/janelas de era, escombros de
##   spawn/Marta), personagem, feixe, agua/TV/vela, emissivo e
##   transparente (assinatura vazia), skin/blendshape, espelho
##   (determinante negativo inverte winding) e a praca do farol
##   (intocada de proposito);
## - peca so sai se TODAS as superficies dela fundirem (senao
##   duplicava geometria); grupo de 1 superficie nao funde;
## - faixa/sombra/grupos preservados no fundido com os metas da
##   W (otim_fundido_geo/otim_tamanho/otim_faixa_base/extra), pra
##   otimizacao auditar igual. Estrutura grande (>2,6m fora de
##   CC0) nao entra: parede fundida arrastaria tris pelo frustum.
var _fundidos_bw_total: int = 0
var _fundidos_bw_grupos: int = 0


func _fundir_interior_bw() -> void:
	var excluidos: Dictionary = {}
	for lista: Array in [_roupas_varal, _pombos, _vento_itens]:
		for n: Variant in lista:
			if n is Node:
				excluidos[n] = true
	for dados_ave: Array in _passaros:
		if dados_ave[0] is Node:
			excluidos[dados_ave[0]] = true
	for n2: Node in [_bandeira, _ventilador, porta, radio,
			escombros_spawn, escombros_marta]:
		if n2 != null:
			excluidos[n2] = true
	for id: String in itens.keys():
		if itens[id] is Node:
			excluidos[itens[id]] = true
	for id_loot: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_loot] is Node:
			excluidos[loot_sobrevivencia[id_loot]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	for entrada: Dictionary in _casas_era:
		excluidos[entrada["no"]] = true
	for entrada_j: Dictionary in _janelas_era:
		excluidos[entrada_j["no"]] = true

	var grupos: Dictionary = {}
	var superficies_por_mi: Dictionary = {}  # mi -> [chave do grupo]
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.skin != null \
				or mi.visibility_range_begin > 0.0 \
				or mi.get_child_count() > 0 \
				or mi.is_in_group("visual_feixe") \
				or (mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh) \
					.get_blend_shape_count() > 0):
			continue
		if mi.material_override == _agua_mat \
				or mi.material_override == _janela_tv_mat \
				or mi.material_override == _janela_vela_mat:
			continue
		var pos: Vector3 = mi.global_position
		if _zona_bw(pos) == "praca":
			continue
		var escala: Vector3 = mi.global_transform.basis.get_scale()
		var caixa_tam: Vector3 = mi.mesh.get_aabb().size
		var tamanho: float = maxf(caixa_tam.x * absf(escala.x),
			maxf(caixa_tam.y * absf(escala.y),
				caixa_tam.z * absf(escala.z)))
		var comodo: String = _comodo_bw(pos)
		var eh_cc0: bool = _raiz_cc0(mi) != null
		if not eh_cc0 and (tamanho >= 2.6 or comodo.begins_with("rua_") \
				or comodo in ["fachada_casa", "mercado_frente"]):
			continue  # fora de CC0, so dressing de interior/quintal
		if mi.global_transform.basis.determinant() <= 0.0:
			continue
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if rotulo in ["TVLigada", "TelaTV", "VigaPuzzle", "CordaCanal4",
				"AlambradoRota", "TabuaCapo"] \
				or rotulo.begins_with("Agua"):
			continue
		# Era/excluido pelo ancestral (mesma leitura da W).
		var era: int = -1  # -1 nenhuma, 0 depois, 1 antes
		var fora: bool = false
		var ancestral: Node = mi
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem"):
				fora = true
				break
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with("corpo_mint.gd")):
				fora = true
				break
			if ancestral.is_in_group("era_antes"):
				era = 1
			elif ancestral.is_in_group("era_depois") \
					or _rotulo(ancestral) in NOMES_DESTRUICAO:
				era = 0
			ancestral = ancestral.get_parent()
		if fora:
			continue
		# Invisivel so entra se for a era antes (monta escondida);
		# invisivel sem era e peca desligada por outro dono.
		if not mi.visible and era != 1:
			continue
		var faixa: float = mi.visibility_range_end
		if faixa <= 0.0:
			faixa = 48.0 if tamanho < 1.1 else \
				(80.0 if tamanho < 2.6 else 130.0)
		var grupos_mi: String = ""
		for g: String in ["visual_detalhe", "visual_vento",
				"decor_distante", "vegetacao_densa"]:
			if mi.is_in_group(g):
				grupos_mi += g + ";"
		# Todas as superficies precisam fundir, senao a peca fica.
		var itens_mi: Array = []
		var verts_mi: int = 0
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override
			if mat == null:
				mat = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var assinatura: Dictionary = C.assinatura_fusao(mat)
			if assinatura.is_empty():
				itens_mi.clear()
				break
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if posicoes == null or posicoes.is_empty():
				itens_mi.clear()
				break
			# Cor de vertice que o material original ignorava nao
			# pode tingir o fundido (absorver multiplica a cor).
			if mat is StandardMaterial3D and not (mat as StandardMaterial3D) \
					.vertex_color_use_as_albedo \
					and arrays[Mesh.ARRAY_COLOR] != null:
				arrays = arrays.duplicate()
				arrays[Mesh.ARRAY_COLOR] = null
			var tang_orig: Variant = arrays[Mesh.ARRAY_TANGENT]
			var com_tangente: bool = tang_orig != null \
				and (tang_orig as PackedFloat32Array).size() >= 4
			verts_mi += posicoes.size()
			itens_mi.append({"arrays": arrays, "assinatura": assinatura,
				"com_tangente": com_tangente, "verts": posicoes.size()})
		if itens_mi.is_empty() or verts_mi > 30000:
			continue
		var pai_fusao: Node = self if era < 0 \
			else _raiz_fusao_era(era == 1)
		var chaves_mi: Array = []
		for item: Dictionary in itens_mi:
			var chave: String = "%d|%s|%s|%.0f|%d|%s|%d" % [
				pai_fusao.get_instance_id(), comodo,
				item["assinatura"]["chave"], _banda_faixa_bw(faixa),
				int(mi.cast_shadow), grupos_mi,
				1 if bool(item["com_tangente"]) else 0]
			if not grupos.has(chave):
				grupos[chave] = {"pai": pai_fusao, "comodo": comodo,
					"itens": [], "assinatura": item["assinatura"],
					"faixa": _banda_faixa_bw(faixa),
					"sombra": mi.cast_shadow, "grupos": grupos_mi,
					"rotulo": rotulo, "verts": 0, "tam_max": 0.0,
					"com_tangente": item["com_tangente"]}
			(grupos[chave]["itens"] as Array).append(
				{"arrays": item["arrays"],
				"transform": mi.global_transform,
				"assinatura": item["assinatura"],
				"verts": item["verts"], "mi": mi})
			grupos[chave]["verts"] = int(grupos[chave]["verts"]) \
				+ int(item["verts"])
			grupos[chave]["tam_max"] = maxf(
				float(grupos[chave]["tam_max"]), tamanho)
			chaves_mi.append(chave)
		superficies_por_mi[mi] = chaves_mi

	# Grupo funde com >=2 superficies e teto de vertices; peca com
	# superficie em grupo que nao funde sai inteira (sem duplicar
	# geometria) e isso pode derrubar o grupo vizinho: itera.
	var fundem: Dictionary = {}
	var mudou: bool = true
	while mudou:
		mudou = false
		for chave_g: String in grupos.keys():
			var grupo_g: Dictionary = grupos[chave_g]
			var deve: bool = (grupo_g["itens"] as Array).size() >= 2 \
				and int(grupo_g["verts"]) <= 150000
			if deve != bool(fundem.get(chave_g, false)):
				fundem[chave_g] = deve
				mudou = true
		for mi_chave: Variant in superficies_por_mi.keys():
			var completa: bool = true
			for chave_s: String in superficies_por_mi[mi_chave]:
				if not bool(fundem.get(chave_s, false)):
					completa = false
					break
			if completa:
				continue
			# Tira as superficies desta peca de todos os grupos.
			for chave_s2: String in superficies_por_mi[mi_chave]:
				var itens_g: Array = grupos[chave_s2]["itens"]
				for i: int in range(itens_g.size() - 1, -1, -1):
					if itens_g[i]["mi"] == mi_chave:
						grupos[chave_s2]["verts"] = \
							int(grupos[chave_s2]["verts"]) \
							- int(itens_g[i]["verts"])
						itens_g.remove_at(i)
						mudou = true
			superficies_por_mi.erase(mi_chave)

	var remover: Dictionary = {}
	for chave: String in grupos.keys():
		if not bool(fundem.get(chave, false)):
			continue
		var grupo: Dictionary = grupos[chave]
		var itens_g2: Array = grupo["itens"]
		var pai: Node = grupo["pai"]
		var centroide := Vector3.ZERO
		for item_c: Dictionary in itens_g2:
			centroide += (item_c["transform"] as Transform3D).origin
		centroide /= float(itens_g2.size())
		var dist_max: float = 0.0
		for item_c2: Dictionary in itens_g2:
			dist_max = maxf(dist_max, centroide.distance_to(
				(item_c2["transform"] as Transform3D).origin))
		var faixa_extra: float = clampf(dist_max, 1.5, 3.0) \
			if not String(grupo["comodo"]).begins_with("rua_") \
			else clampf(dist_max, 2.0, 5.0)
		var pai_global: Transform3D = (pai as Node3D).global_transform \
			if pai is Node3D else Transform3D.IDENTITY
		var inv_origem: Transform3D = (pai_global * Transform3D(
			Basis.IDENTITY, centroide)).affine_inverse()
		var malha_fundida := C.Malha.new()
		for item: Dictionary in itens_g2:
			malha_fundida.absorver(item["arrays"],
				inv_origem * (item["transform"] as Transform3D),
				item["assinatura"]["cor"],
				bool(grupo["com_tangente"]),
				item["assinatura"]["uv_mult"],
				item["assinatura"]["uv_add"])
			remover[item["mi"]] = true
		if malha_fundida.tris() == 0:
			continue
		var mi_fundido: MeshInstance3D = malha_fundida.fechar(
			"FundidoBW_" + String(grupo["comodo"]) + "_" \
				+ String(grupo["rotulo"]),
			grupo["assinatura"]["material"])
		mi_fundido.set_meta("otim_fundido_geo", true)
		var tam_max: float = float(grupo["tam_max"])
		mi_fundido.set_meta("otim_tamanho",
			0.8 if tam_max < 0.85 else (1.2 if tam_max < 1.4 else 2.0))
		mi_fundido.position = centroide
		var faixa_base: float = float(grupo["faixa"])
		if faixa_base >= 100.0:
			faixa_extra = 0.0
		var faixa_fundida: float = faixa_base + faixa_extra
		mi_fundido.visibility_range_end = faixa_fundida
		mi_fundido.visibility_range_end_margin = \
			clampf(faixa_fundida * 0.1, 2.0, 4.0)
		mi_fundido.set_meta("otim_faixa_base", faixa_base)
		mi_fundido.set_meta("otim_faixa_extra", faixa_extra)
		mi_fundido.cast_shadow = int(grupo["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		var margem_aabb: float = 0.35 if "visual_vento" in \
			String(grupo["grupos"]) else 0.05
		mi_fundido.custom_aabb = AABB(
			malha_fundida.caixa_min - Vector3.ONE * margem_aabb,
			(malha_fundida.caixa_max - malha_fundida.caixa_min)
			+ Vector3.ONE * margem_aabb * 2.0)
		for g2: String in String(grupo["grupos"]).split(";", false):
			mi_fundido.add_to_group(g2)
		pai.add_child(mi_fundido)
		_fundidos_bw_total += itens_g2.size()
		_fundidos_bw_grupos += 1
	for no_remover: Variant in remover.keys():
		if is_instance_valid(no_remover) \
				and (no_remover as Node).get_parent() != null:
			(no_remover as Node).get_parent().remove_child(no_remover)
			(no_remover as Node).free()



# ================================================================ CIDADE VIVA
## Farolandia habitada (antes) e tensa (depois): vizinhos com rotina
## simples usando a API publica de personagem.gd (nascem "longe",
## ~4,5 mil tris cada, e sao REGISTRADOS no LOD de personagem da
## otimizacao — antes eram ~31k tris da era visivel fora do sistema/
## orcamento; perto sobem p/ distante/medio, longe o orcamento
## rebaixa; so uma era visivel por vez), cachorro caramelo, passaros
## no fio, papeis/folhas no vento, janelas acesas com TV piscando,
## fumaca distante e placas do bairro. Orcamento: NPC extra some na
## qualidade Baixa e todo mundo desliga processo/visivel alem de 60m.
## Ninguem bloqueia a sequencia: sem colisor, fora dos pontos-chave
## (spawn, porta-ponte, resgate da Marta, entrada do mercado).

const Personagem := preload("res://scripts/personagem.gd")

var _vizinhos: Array = []
var _cachorro: Dictionary = {}
var _vento_itens: Array = []  # papeis (depois) e folhas (antes)
var _aves_paradas: Array = []
var _janela_tv_mat: StandardMaterial3D
var _janela_vela_mat: StandardMaterial3D
var _nivel_vida: int = 1
var _lod_vizinhos_para: Node  # otimizacao ja registrada (dedup)
var _lod_checagem_t: float = 0.0


func _vida_cidade() -> void:
	# --- era antes: bairro habitado na noite do prologo ---
	_vizinho(true, {"identidade": "vizinho_conversa", "altura": 1.72, "pele": Color(0.62, 0.45, 0.34),
		"camisa": Color(0.72, 0.6, 0.34), "calca": Color(0.3, 0.32, 0.4),
		"cabelo": Color(0.1, 0.08, 0.06), "estilo_cabelo": "curto", "idade": 0.4},
		Vector3(10.1, 0, -3.5), 78.0, "conversa", [], 0.0, false)
	_vizinho(true, {"identidade": "vizinha_conversa", "altura": 1.62, "feminino": true, "pele": Color(0.7, 0.52, 0.4),
		"camisa": Color(0.62, 0.3, 0.36), "calca": Color(0.36, 0.3, 0.42),
		"cabelo": Color(0.16, 0.1, 0.07), "estilo_cabelo": "comprido", "idade": 0.3},
		Vector3(10.95, 0, -3.35), -102.0, "conversa", [], 0.0, false)
	var varredor: Node3D = _vizinho(true, {"identidade": "vizinho_varredor", "altura": 1.68, "pele": Color(0.5, 0.37, 0.28),
		"camisa": Color(0.4, 0.52, 0.44), "calca": Color(0.42, 0.36, 0.3),
		"cabelo": Color(0.5, 0.48, 0.45), "estilo_cabelo": "grisalho", "idade": 0.75},
		Vector3(-10.5, 0, -4.7), 12.0, "varrer", [], 0.0, false)
	C.cilindro(varredor, "CaboVassoura", Vector3(0.34, 0.62, 0.3), 0.018, 0.018, 1.25,
		Color(0.55, 0.42, 0.28), false, Vector3(38, 0, -14), 8)
	C.caixa(varredor, "CerdasVassoura", Vector3(0.44, 0.07, 0.68), Vector3(0.3, 0.13, 0.09),
		Color(0.72, 0.6, 0.34), false, Vector3(0, 0, -8))
	# Radio de pilha na varanda do varredor (som: ver relatorio p/ audio).
	var radio_vizinho := Node3D.new()
	radio_vizinho.name = "RadioVizinho"
	radio_vizinho.position = Vector3(-11.7, 0.52, -5.3)
	radio_vizinho.rotation_degrees = Vector3(0, 24, 0)
	_antes(radio_vizinho)
	add_child(radio_vizinho)
	C.caixa(radio_vizinho, "BanquinhoRadio", Vector3(0, -0.26, 0), Vector3(0.5, 0.52, 0.4), Color(0.5, 0.38, 0.26), false, Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(radio_vizinho, "CorpoRadioVizinho", Vector3.ZERO, Vector3(0.4, 0.23, 0.13), Color(0.62, 0.3, 0.22), false, Vector3.ZERO, 0.55)
	C.cilindro(radio_vizinho, "AltoFalanteVizinho", Vector3(-0.1, 0, 0.075), 0.07, 0.07, 0.025, Color(0.2, 0.18, 0.16), false, Vector3(90, 0, 0), 14, 0.8)
	C.cilindro(radio_vizinho, "AntenaRadioVizinho", Vector3(0.26, 0.32, 0), 0.005, 0.008, 0.58, Color(0.7, 0.72, 0.75), false, Vector3(0, 0, -30), 6, 0.35)
	var regadora: Node3D = _vizinho(true, {"identidade": "vizinha_regadora", "altura": 1.6, "feminino": true, "pele": Color(0.58, 0.42, 0.32),
		"camisa": Color(0.34, 0.55, 0.5), "calca": Color(0.5, 0.42, 0.34),
		"cabelo": Color(0.3, 0.2, 0.13), "estilo_cabelo": "coque", "idade": 0.55},
		Vector3(20.6, 0, -4.1), -24.0, "regando", [], 0.0, true)
	C.cilindro(regadora, "Regador", Vector3(0.38, 0.42, 0.22), 0.09, 0.11, 0.24, Color(0.3, 0.5, 0.62), false, Vector3.ZERO, 12, 0.5)
	C.cilindro(regadora, "BicoRegador", Vector3(0.38, 0.36, 0.42), 0.018, 0.03, 0.3, Color(0.3, 0.5, 0.62), false, Vector3(58, 0, 0), 8, 0.5)
	var comprador: Node3D = _vizinho(true, {"identidade": "vizinho_comprador", "altura": 1.78, "pele": Color(0.66, 0.5, 0.38),
		"camisa": Color(0.78, 0.72, 0.6), "calca": Color(0.28, 0.3, 0.38),
		"cabelo": Color(0.09, 0.07, 0.05), "estilo_cabelo": "social", "idade": 0.25},
		Vector3(-15.0, 0.12, 11.5), 90.0, "carregando",
		[Vector3(17.0, 0.12, 11.5), Vector3(-15.0, 0.12, 11.5)], 1.18, true)
	for lado_sacola: float in [-1.0, 1.0]:
		C.caixa(comprador, "SacolaMercado", Vector3(lado_sacola * 0.34, 0.42, 0.05),
			Vector3(0.24, 0.42, 0.16), Color(0.88, 0.84, 0.72), false, Vector3(0, lado_sacola * 6.0, lado_sacola * 3.0), 0.9)
	_vizinho(true, {"identidade": "vizinha_passeando", "altura": 1.66, "feminino": true, "pele": Color(0.74, 0.57, 0.44),
		"camisa": Color(0.85, 0.55, 0.3), "calca": Color(0.32, 0.36, 0.48),
		"cabelo": Color(0.12, 0.09, 0.07), "estilo_cabelo": "cacheado", "idade": 0.2},
		Vector3(18.0, 0.12, 0.7), -90.0, "passeando",
		[Vector3(-14.0, 0.12, 0.7), Vector3(18.0, 0.12, 0.7)], 1.05, true)
	_vizinho(true, {"identidade": "vizinho_vitrine", "altura": 1.74, "pele": Color(0.55, 0.4, 0.3),
		"camisa": Color(0.3, 0.42, 0.62), "calca": Color(0.24, 0.26, 0.32),
		"cabelo": Color(0.1, 0.08, 0.06), "estilo_cabelo": "curto", "idade": 0.35},
		Vector3(36.4, 0, -4.35), 180.0, "vitrine",
		[Vector3(40.6, 0, -4.35), Vector3(36.4, 0, -4.35)], 0.85, true)
	# --- era depois: poucos sobreviventes, tensos e longe do caminho ---
	_vizinho(false, {"identidade": "sobrevivente_sentado", "altura": 1.7, "pele": Color(0.6, 0.45, 0.34),
		"camisa": Color(0.42, 0.4, 0.36), "calca": Color(0.3, 0.3, 0.3),
		"cabelo": Color(0.14, 0.11, 0.09), "estilo_cabelo": "curto", "idade": 0.45},
		Vector3(-1.9, 0.02, 12.62), 182.0, "sentado", [], 0.0, false)
	_vizinho(false, {"identidade": "sobrevivente_procurando", "altura": 1.64, "feminino": true, "pele": Color(0.64, 0.47, 0.36),
		"camisa": Color(0.5, 0.36, 0.32), "calca": Color(0.34, 0.32, 0.3),
		"cabelo": Color(0.2, 0.14, 0.1), "estilo_cabelo": "coque", "idade": 0.4},
		Vector3(19.8, 0, 8.75), -38.0, "procurando", [], 0.0, false)
	var mancando: Node3D = _vizinho(false, {"identidade": "sobrevivente_mancando", "altura": 1.8, "pele": Color(0.52, 0.39, 0.3),
		"camisa": Color(0.36, 0.4, 0.34), "calca": Color(0.28, 0.28, 0.26),
		"cabelo": Color(0.1, 0.08, 0.06), "estilo_cabelo": "social", "idade": 0.3},
		Vector3(51.0, 0.12, 0.8), -90.0, "mancando",
		[Vector3(43.5, 0.12, 0.8), Vector3(51.0, 0.12, 0.8)], 0.62, true)
	mancando.call("anexar_mochila")
	_vizinho(false, {"identidade": "sobrevivente_parada", "altura": 1.58, "feminino": true, "pele": Color(0.68, 0.52, 0.4),
		"camisa": Color(0.44, 0.38, 0.44), "calca": Color(0.3, 0.28, 0.3),
		"cabelo": Color(0.42, 0.4, 0.38), "estilo_cabelo": "grisalho", "idade": 0.8},
		Vector3(27.6, 0, -17.4), 168.0, "parado", [], 0.0, true)
	_montar_cachorro()
	_janelas_e_placas_vida()
	_aves_e_vento_vida()
	# Fumaca: churrasco de vizinho antes; colunas distantes depois.
	_coluna_fumaca(Vector3(-13.2, 3.5, -9.5), Color(0.75, 0.73, 0.7, 0.16), 12, 0.8, true)
	_coluna_fumaca(Vector3(-25.0, 5.0, -31.0), Color(0.2, 0.19, 0.18, 0.2), 18, 2.6, false)
	_coluna_fumaca(Vector3(53.0, 6.0, -29.0), Color(0.22, 0.2, 0.19, 0.18), 16, 3.0, false)


## Funde primitivas estáticas de um grupo animado (olho, boca, cabeça
## do cachorro, perna) numa malha só com cor por vértice: 1 draw call
## por grupo em vez de 1 por peça, preservando o pivô que anima
## (piscar, boca, trote). Cidade viva: NPC 11->5, cachorro 20->7.
var _mat_fundido: StandardMaterial3D

func _fundir_grupo(pai: Node3D, alvos: Array) -> void:
	if alvos.is_empty():
		return
	if _mat_fundido == null:
		_mat_fundido = StandardMaterial3D.new()
		_mat_fundido.vertex_color_use_as_albedo = true
		_mat_fundido.roughness = 0.9
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cores := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for alvo_v: Variant in alvos:
		var alvo: Node = alvo_v as Node
		if alvo == null:
			continue
		var mis: Array = []
		if alvo is MeshInstance3D:
			mis.append(alvo)
		mis.append_array(alvo.find_children("*", "MeshInstance3D", true, false))
		for mi_v: Variant in mis:
			var mi: MeshInstance3D = mi_v as MeshInstance3D
			if mi.mesh == null:
				continue
			# Transform relativo pai -> mi pela cadeia local.
			var rel := Transform3D.IDENTITY
			var cadeia: Array = []
			var atual: Node = mi
			while atual != null and atual != pai:
				cadeia.append(atual)
				atual = atual.get_parent()
			for ci: int in range(cadeia.size() - 1, -1, -1):
				rel = rel * (cadeia[ci] as Node3D).transform
			var cor_base := Color.WHITE
			var mat: Material = mi.material_override
			if mat is StandardMaterial3D:
				cor_base = (mat as StandardMaterial3D).albedo_color
			for sup: int in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(sup)
				var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] \
					if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
				var pc: PackedColorArray = arr[Mesh.ARRAY_COLOR] \
					if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
				var pu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] \
					if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
				var pi: PackedInt32Array = arr[Mesh.ARRAY_INDEX] \
					if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var base_i: int = verts.size()
				var nb: Basis = rel.basis.orthonormalized()
				for vi: int in pv.size():
					verts.append(rel * pv[vi])
					norms.append((nb * pn[vi]).normalized()
						if vi < pn.size() else Vector3.UP)
					cores.append(cor_base * pc[vi] if vi < pc.size()
						else cor_base)
					uvs.append(pu[vi] if vi < pu.size() else Vector2.ZERO)
				if pi.is_empty():
					for vi2: int in pv.size():
						idx.append(base_i + vi2)
				else:
					for ii: int in pi.size():
						idx.append(base_i + pi[ii])
	if verts.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var fundida := MeshInstance3D.new()
	fundida.name = "Fundido"
	fundida.mesh = malha
	fundida.material_override = _mat_fundido
	fundida.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(fundida)
	for alvo_v2: Variant in alvos:
		(alvo_v2 as Node).queue_free()


func _fundir_rosto_npc(no: Node3D) -> void:
	var anexo: Node = no.find_child("CabecaAnexo", true, false)
	if anexo == null:
		return
	for grupo: String in ["OlhoE", "OlhoD", "Boca"]:
		var g: Node = anexo.find_child(grupo, false, false)
		if g != null:
			_fundir_grupo(g as Node3D, g.get_children())
	var sobr: Array = []
	for nome_s: String in ["SobrancelhaE", "SobrancelhaD"]:
		var sn: Node = anexo.find_child(nome_s, false, false)
		if sn != null:
			sobr.append(sn)
	_fundir_grupo(anexo as Node3D, sobr)

func _vizinho(era_antes_viz: bool, opcoes: Dictionary, pos: Vector3, rot_y: float,
		rotina: String, pontos: Array, velocidade: float, extra: bool) -> Node3D:
	var no: Node3D = Personagem.new()
	# Identidade explicita (cache de malha estavel, nunca casa com
	# heuristica do elenco) tambem vira o nome do no.
	no.name = str(opcoes.get("identidade", "Vizinho_" + rotina))
	no.set_meta("otim_isento", true)
	no.position = pos
	no.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(no)
	var op: Dictionary = opcoes.duplicate()
	op["lod"] = "longe"
	op["sujeira"] = 0.1 if era_antes_viz else 0.78
	# Perfil p/ LOD de animacao automatico + materiais do pool
	# (NPC temporario de fundo: obter/devolver no personagem).
	op["perfil"] = "vizinho" if era_antes_viz else "sobrevivente"
	op["temporario"] = true
	no.call("montar", op)
	_fundir_rosto_npc(no)
	for malha_npc: Node in no.find_children("*", "MeshInstance3D", true, false):
		(malha_npc as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(malha_npc as MeshInstance3D).visibility_range_end = 62.0
		(malha_npc as MeshInstance3D).visibility_range_end_margin = 6.0
	if era_antes_viz:
		_antes(no)
	else:
		_depois(no)
	no.set_process(false)
	_vizinhos.append({"no": no, "antes": era_antes_viz, "rotina": rotina,
		"pontos": pontos, "idx": 0, "espera": 0.0, "velocidade": velocidade,
		"extra": extra, "fase": float(_vizinhos.size()) * 1.73, "rot_base": rot_y})
	return no


## Registra vizinhos/sobreviventes no LOD de personagem da
## otimizacao (prioridade baixa: elenco/Marta ganham o orcamento
## primeiro; sobrevivente pos-bomba um tico acima do vizinho de
## antes). Oculto por era nao conta nem troca (otimizacao pula).
## Chamado sozinho quando o no "Otimizacao" aparece como irmao do
## mundo (gameplay monta nessa ordem); integracao pode chamar na
## mao — dedup por instancia da otimizacao. Retorna quantos.
func registrar_vizinhos_lod(otim: Node) -> int:
	if otim == null or not otim.has_method("registrar_personagem"):
		return 0
	if _lod_vizinhos_para == otim:
		return _vizinhos.size()
	_lod_vizinhos_para = otim
	for viz: Dictionary in _vizinhos:
		var no: Node3D = viz["no"]
		otim.call("registrar_personagem", no,
			20 if bool(viz["antes"]) else 30,
			Callable(self, "_trocar_lod_vizinho").bind(no))
	return _vizinhos.size()


## Troca de LOD pedida pela otimizacao: reconstrói a malha e
## reaplica o que a reconstrucao perde (faixa de visibilidade e,
## em longe/distante, o rosto fundido de 1 draw call; em medio/
## perto o rosto fica inteiro p/ expressao/sobrancelha). Sombra
## quem reaplica e a otimizacao logo apos o callback.
func _trocar_lod_vizinho(lod: String, no: Node3D) -> void:
	if not is_instance_valid(no) or not no.has_method("definir_lod"):
		return
	if str(no.get("lod_atual")) == lod:
		return
	no.call("definir_lod", lod)
	if lod == "longe" or lod == "distante":
		_fundir_rosto_npc(no)
	for malha_npc: Node in no.find_children("*", "MeshInstance3D", true, false):
		(malha_npc as MeshInstance3D).visibility_range_end = 62.0
		(malha_npc as MeshInstance3D).visibility_range_end_margin = 6.0


func _montar_cachorro() -> void:
	# Vira-lata caramelo: corpo/peito/cabeca/focinho/orelhas, pernas com
	# pivo (trote), rabo que abana, coleira vermelha. Mesmo cao nas
	# duas eras: antes passeia farejando, depois procura comida.
	var raiz := Node3D.new()
	raiz.name = "CachorroCaramelo"
	raiz.set_meta("otim_isento", true)
	add_child(raiz)
	var corpo := Node3D.new()
	corpo.name = "CorpoCachorro"
	raiz.add_child(corpo)
	var caramelo := Color(0.74, 0.52, 0.31)
	var caramelo_esc := Color(0.6, 0.4, 0.24)
	var creme := Color(0.9, 0.8, 0.64)
	C.capsula(corpo, "TroncoCachorro", Vector3(0, 0.44, 0), 0.155, 0.66, caramelo, Vector3(90, 0, 0), 0.95, 12)
	C.esfera(corpo, "PeitoCachorro", Vector3(0, 0.42, 0.24), 0.16, creme, Vector3(0.92, 1.0, 1.05), false, 0.95, "", 12)
	C.esfera(corpo, "QuadrilCachorro", Vector3(0, 0.46, -0.26), 0.155, caramelo, Vector3(0.95, 1.0, 1.0), false, 0.95, "", 12)
	var cabeca := Node3D.new()
	cabeca.name = "CabecaCachorro"
	cabeca.position = Vector3(0, 0.56, 0.34)
	corpo.add_child(cabeca)
	C.esfera(cabeca, "CranioCachorro", Vector3(0, 0.04, 0.03), 0.135, caramelo, Vector3(0.92, 0.95, 1.0), false, 0.95, "", 14)
	C.esfera(cabeca, "FocinhoCachorro", Vector3(0, -0.015, 0.17), 0.085, creme, Vector3(0.78, 0.68, 1.25), false, 0.95, "", 12)
	C.esfera(cabeca, "NarizCachorro", Vector3(0, 0.005, 0.27), 0.032, Color(0.12, 0.1, 0.1), Vector3(1.1, 0.8, 0.8), false, 0.45, "", 10)
	for lado: float in [-1.0, 1.0]:
		C.esfera(cabeca, "OlhoCachorro", Vector3(lado * 0.062, 0.07, 0.125), 0.02, Color(0.1, 0.08, 0.07), Vector3.ONE, false, 0.3, "", 8)
		var orelha: Node3D = C.esfera(cabeca, "OrelhaCachorro", Vector3(lado * 0.105, 0.1, -0.01), 0.075,
			caramelo_esc, Vector3(0.42, 1.05, 0.72), false, 0.95, "", 10)
		orelha.rotation_degrees = Vector3(6, 0, lado * 18.0)
	C.cilindro(corpo, "ColeiraCachorro", Vector3(0, 0.52, 0.3), 0.125, 0.125, 0.05,
		Color(0.72, 0.22, 0.18), false, Vector3(72, 0, 0), 14, 0.7)
	var pernas: Array = []
	for pos_perna: Vector3 in [Vector3(-0.1, 0.38, 0.24), Vector3(0.1, 0.38, 0.24),
			Vector3(-0.1, 0.38, -0.27), Vector3(0.1, 0.38, -0.27)]:
		var pivo := Node3D.new()
		pivo.position = pos_perna
		corpo.add_child(pivo)
		C.capsula(pivo, "PernaCachorro", Vector3(0, -0.17, 0), 0.042, 0.36, caramelo, Vector3.ZERO, 0.95, 10)
		C.esfera(pivo, "PataCachorro", Vector3(0, -0.355, 0.025), 0.05, creme, Vector3(0.9, 0.55, 1.25), false, 0.95, "", 10)
		pernas.append(pivo)
	var rabo := Node3D.new()
	rabo.name = "RaboCachorro"
	rabo.position = Vector3(0, 0.52, -0.38)
	corpo.add_child(rabo)
	C.capsula(rabo, "CaudaCachorro", Vector3(0, 0.13, -0.1), 0.035, 0.38, caramelo_esc, Vector3(-38, 0, 0), 0.95, 10)
	# Fusão por grupo animado: corpo/cabeça/pernas/rabo = 7 draws.
	_fundir_grupo(corpo, [corpo.get_node("TroncoCachorro"),
		corpo.get_node("PeitoCachorro"), corpo.get_node("QuadrilCachorro"),
		corpo.get_node("ColeiraCachorro")])
	_fundir_grupo(cabeca, cabeca.get_children())
	for pivo_f: Node3D in pernas:
		_fundir_grupo(pivo_f, pivo_f.get_children())
	_fundir_grupo(rabo, rabo.get_children())
	for malha_cao: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		(malha_cao as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(malha_cao as MeshInstance3D).visibility_range_end = 62.0
		(malha_cao as MeshInstance3D).visibility_range_end_margin = 6.0
	_cachorro = {"no": raiz, "corpo": corpo, "cabeca": cabeca, "pernas": pernas,
		"rabo": rabo, "idx": 0, "espera": 0.0, "fase_passo": 0.0,
		"pontos_antes": [Vector3(-6.5, 0.12, -1.7), Vector3(6.0, 0.12, -1.7),
			Vector3(6.0, 0.12, 0.75), Vector3(-6.5, 0.12, 0.75)],
		"pontos_depois": [Vector3(16.2, 0, 2.6), Vector3(20.2, 0, 4.6),
			Vector3(18.4, 0, 8.6), Vector3(15.8, 0, 5.2)]}
	raiz.position = Vector3(-6.5, 0.12, -1.7)


func _janelas_e_placas_vida() -> void:
	# Janelas acesas das vizinhas e dos predios do norte (antes), com
	# moldura e cruzeta; uma com TV azul piscando, outra com cortina.
	var raiz_antes: Node3D = _antes(Node3D.new())
	raiz_antes.name = "JanelasVivasAntes"
	add_child(raiz_antes)
	var mat_quente: StandardMaterial3D = C.material(Color(1.0, 0.8, 0.52), 0.4, 0.0, 1.15)
	var mat_fraca: StandardMaterial3D = C.material(Color(0.95, 0.74, 0.48), 0.4, 0.0, 0.7)
	_janela_tv_mat = C.material(Color(0.55, 0.72, 1.0), 0.4, 0.0, 0.9).duplicate() as StandardMaterial3D
	var posicoes: Array = [
		[Vector3(-22.7, 1.8, -7.12), mat_quente], [Vector3(-17.3, 1.8, -7.12), mat_fraca],
		[Vector3(-13.2, 1.8, -7.12), mat_fraca], [Vector3(-7.8, 1.8, -7.12), mat_quente],
		[Vector3(7.8, 1.8, -7.12), mat_fraca], [Vector3(13.2, 1.8, -7.12), _janela_tv_mat],
		[Vector3(20.8, 1.8, -7.12), mat_quente],
	]
	for dados: Array in posicoes:
		var pos: Vector3 = dados[0]
		C.caixa(raiz_antes, "MolduraJanelaViva", pos + Vector3(0, 0, -0.02), Vector3(1.24, 1.24, 0.05), Color(0.85, 0.82, 0.76), false)
		var vidro: Node3D = C.caixa(raiz_antes, "JanelaViva", pos, Vector3(1.1, 1.1, 0.04), Color.WHITE, false)
		C.definir_material(vidro, dados[1])
		C.caixa(raiz_antes, "CruzetaJanelaViva", pos + Vector3(0, 0, 0.03), Vector3(0.05, 1.1, 0.02), Color(0.8, 0.78, 0.72), false)
		C.caixa(raiz_antes, "CruzetaHJanelaViva", pos + Vector3(0, 0, 0.03), Vector3(1.1, 0.05, 0.02), Color(0.8, 0.78, 0.72), false)
	# Cortina metade fechada numa janela + silhueta passando (estatica).
	C.caixa(raiz_antes, "CortinaJanelaViva", Vector3(-7.52, 1.8, -7.06), Vector3(0.5, 1.08, 0.02), Color(0.78, 0.68, 0.55), false)
	# Predios do norte: algumas janelas acesas (a rua nao dorme cedo).
	for i: int in 8:
		var px: float = -20.5 + float(i) * 8.3
		var py: float = 2.4 + float(i % 2) * 1.7
		var vidro_n: Node3D = C.caixa(raiz_antes, "JanelaPredioAcesa", Vector3(px, py, 14.92), Vector3(1.15, 1.25, 0.05), Color.WHITE, false)
		C.definir_material(vidro_n, mat_quente if i % 3 == 0 else mat_fraca)
	# Depois: uma unica vela acesa na casa da Marta (tensao silenciosa).
	var raiz_depois: Node3D = _depois(Node3D.new())
	raiz_depois.name = "VelaDepois"
	add_child(raiz_depois)
	_janela_vela_mat = C.material(Color(1.0, 0.72, 0.4), 0.4, 0.0, 0.8).duplicate() as StandardMaterial3D
	var vela: Node3D = C.caixa(raiz_depois, "JanelaVela", Vector3(25.2, 1.8, -7.12), Vector3(1.1, 1.1, 0.04), Color.WHITE, false)
	C.definir_material(vela, _janela_vela_mat)
	C.caixa(raiz_depois, "CortinaVela", Vector3(25.48, 1.8, -7.06), Vector3(0.52, 1.08, 0.02), Color(0.3, 0.26, 0.24), false)
	# Placas que dizem onde estamos: avenida e conjunto.
	C.cilindro(self, "PostePlacaJosino", Vector3(16.8, 1.5, 11.0), 0.05, 0.05, 3.0, Color(0.42, 0.44, 0.46), true, Vector3.ZERO, 8, 0.5)
	C.placa(self, String(C.NOMES["avenida_principal"]), Vector3(16.8, 2.85, 11.0), 180.0, 54)
	C.placa(self, "Conj. Augusto Franco · Farolândia", Vector3(-6.0, 1.65, -16.35), 0.0, 52,
		Color(0.95, 0.93, 0.86), Color(0.16, 0.38, 0.34))


func _aves_e_vento_vida() -> void:
	# Passaros dormindo no fio (antes) e um corvo no muro (depois).
	var raiz_antes: Node3D = _antes(Node3D.new())
	raiz_antes.name = "AvesFioAntes"
	raiz_antes.set_meta("otim_isento", true)
	add_child(raiz_antes)
	for i: int in 6:
		var px: float = -9.0 + float(i) * 1.15 + float(i % 2) * 0.4
		var t_fio: float = (px + 12.0) / 14.0
		var py: float = 5.9 - sin(t_fio * PI) * 0.85 + 0.1
		var ave: Node3D = _ave_parada(raiz_antes, Vector3(px, py, 11.2), Color(0.16, 0.16, 0.2), 0.85)
		_aves_paradas.append({"no": ave, "antes": true, "fase": float(i) * 2.3, "y": py})
	var raiz_depois: Node3D = _depois(Node3D.new())
	raiz_depois.name = "CorvoDepois"
	raiz_depois.set_meta("otim_isento", true)
	add_child(raiz_depois)
	var corvo: Node3D = _ave_parada(raiz_depois, Vector3(6.9, 1.32, -2.9), Color(0.08, 0.08, 0.1), 1.35)
	_aves_paradas.append({"no": corvo, "antes": false, "fase": 4.1, "y": 1.32})
	# Papeis voando na rua destruida (depois) e folhas caindo da
	# arvore da frente (antes): mesmo sistema, orcamento minimo.
	var rng_v := RandomNumberGenerator.new()
	rng_v.seed = 90210
	for i: int in 7:
		var papel: Node3D = C.caixa(raiz_depois, "PapelVoando", Vector3.ZERO,
			Vector3(0.3, 0.012, 0.42), Color(0.86, 0.83, 0.75).darkened(rng_v.randf_range(0.0, 0.3)), false)
		_vento_itens.append({"no": papel, "antes": false,
			"centro": Vector3(rng_v.randf_range(-8, 34), rng_v.randf_range(0.5, 2.2), rng_v.randf_range(1.0, 9.0)),
			"raio": rng_v.randf_range(0.8, 2.2), "fase": rng_v.randf_range(0, TAU),
			"vel": rng_v.randf_range(0.5, 0.95)})
	for i: int in 10:
		var folha: Node3D = C.caixa(raiz_antes, "FolhaCaindo", Vector3.ZERO,
			Vector3(0.16, 0.01, 0.12), Color(0.55, 0.48, 0.24).darkened(rng_v.randf_range(0.0, 0.25)), false)
		_vento_itens.append({"no": folha, "antes": true,
			"centro": Vector3(-6.2 + rng_v.randf_range(-1.6, 1.6), rng_v.randf_range(0.4, 3.4), -4.6 + rng_v.randf_range(-1.4, 1.4)),
			"raio": rng_v.randf_range(0.3, 0.9), "fase": rng_v.randf_range(0, TAU),
			"vel": rng_v.randf_range(0.35, 0.6)})


func _ave_parada(pai: Node, pos: Vector3, cor: Color, escala: float) -> Node3D:
	var ave := Node3D.new()
	ave.name = "AveParada"
	ave.position = pos
	ave.scale = Vector3.ONE * escala
	pai.add_child(ave)
	C.esfera(ave, "CorpoAve", Vector3(0, 0.09, 0), 0.11, cor, Vector3(0.85, 0.9, 1.3), false, 0.95, "", 10)
	C.esfera(ave, "CabecaAve", Vector3(0, 0.19, 0.11), 0.065, cor, Vector3.ONE, false, 0.95, "", 10)
	C.cilindro(ave, "BicoAve", Vector3(0, 0.185, 0.2), 0.004, 0.016, 0.07, Color(0.2, 0.18, 0.16), false, Vector3(90, 0, 0), 6, 0.6)
	C.caixa(ave, "CaudaAve", Vector3(0, 0.05, -0.19), Vector3(0.09, 0.02, 0.16), cor, false, Vector3(-24, 0, 0))
	return ave


func _coluna_fumaca(pos: Vector3, cor: Color, quantidade: int, escala: float, era_antes_fum: bool) -> void:
	var fumaca: GPUParticles3D = _particulas_esfera(self, "ColunaFumaca", pos,
		quantidade, 6.5, 95.0, cor, 0.55, 8, Vector3(0.32, 1, 0.08), 10.0,
		0.55 * escala, 0.95 * escala, Vector3(0.28, 0.32, 0),
		1.2 * escala, 2.6 * escala)
	var mat := fumaca.process_material as ParticleProcessMaterial
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.emission_sphere_radius = 0.7 * escala
	if era_antes_fum:
		_antes(fumaca)
	else:
		_depois(fumaca)


## set() de propriedade só quando o valor muda (antes: 2-3 set() por
## NPC por frame, com lookup por String, mesmo parado na rotina).
func _flag_vizinho(viz: Dictionary, nome: String, valor: Variant) -> void:
	var chave: String = "flag_" + nome
	if viz.get(chave) != valor:
		viz[chave] = valor
		(viz["no"] as Node3D).set(nome, valor)


## Rotinas da cidade viva, chamadas do _process do mundo. Custo: poucas
## dezenas de nos; NPC longe/desligado nao processa nem desenha.
func _atualizar_vida(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var pos_cam: Vector3 = cam.global_position if cam != null else Vector3(0, 2, -11)
	for viz: Dictionary in _vizinhos:
		var no: Node3D = viz["no"]
		var ativo: bool = bool(viz["antes"]) == era_antes \
			and not (bool(viz["extra"]) and _nivel_vida == 0) \
			and no.global_position.distance_squared_to(pos_cam) < 3844.0
		if no.visible != ativo:
			no.visible = ativo
		if bool(viz.get("ativo", false)) != ativo:
			viz["ativo"] = ativo
			no.set_process(ativo)
		if not ativo:
			continue
		var rotina: String = viz["rotina"]
		var fase: float = viz["fase"]
		match rotina:
			"conversa":
				var minha_vez: bool = sin(_tempo * 0.45 + fase) > -0.2
				_flag_vizinho(viz, "falando", minha_vez)
				_flag_vizinho(viz, "gesticulando", minha_vez and sin(_tempo * 1.3 + fase) > 0.1)
				no.rotation.y = deg_to_rad(float(viz["rot_base"])) + sin(_tempo * 0.5 + fase) * 0.06
			"varrer":
				_flag_vizinho(viz, "gesticulando", true)
				_flag_vizinho(viz, "curvado", true)
				no.rotation.y = deg_to_rad(float(viz["rot_base"])) + sin(_tempo * 1.15 + fase) * 0.22
			"regando":
				_flag_vizinho(viz, "gesticulando", sin(_tempo * 0.7 + fase) > 0.0)
				no.rotation.y = deg_to_rad(float(viz["rot_base"])) + sin(_tempo * 0.4 + fase) * 0.3
			"sentado":
				_flag_vizinho(viz, "sentado", true)
				_flag_vizinho(viz, "curvado", true)
				_flag_vizinho(viz, "gestos_idle", true)
			"procurando":
				var ciclo: float = fmod(_tempo + fase * 3.0, 11.0)
				_flag_vizinho(viz, "agachado", ciclo < 7.0)
				_flag_vizinho(viz, "curvado", ciclo < 7.0)
				_flag_vizinho(viz, "olhar_desvio", Vector2(sin(_tempo * 0.6 + fase) * 0.7, -0.2) if ciclo >= 7.0 else Vector2(0, 0.5))
			"parado":
				_flag_vizinho(viz, "olhar_desvio", Vector2(sin(_tempo * 0.23 + fase) * 0.85, 0.05))
			_:
				_mover_vizinho(viz, delta)
	_atualizar_cachorro(delta, pos_cam)
	# Papeis/folhas no vento.
	for item: Dictionary in _vento_itens:
		var no_v: Node3D = item["no"]
		if bool(item["antes"]) != era_antes:
			continue
		var centro: Vector3 = item["centro"]
		if centro.distance_squared_to(pos_cam) > 4900.0:
			continue  # papel/folha a 70m+: invisível, não atualiza
		var ang: float = _tempo * float(item["vel"]) + float(item["fase"])
		if era_antes:
			# Folha cai devagar balancando e renasce no topo da copa.
			var queda: float = fmod(_tempo * 0.22 * float(item["vel"]) + float(item["fase"]), 3.2)
			no_v.position = centro + Vector3(sin(ang * 2.0) * float(item["raio"]), 1.6 - queda, cos(ang * 1.6) * float(item["raio"]) * 0.6)
		else:
			var deriva: float = fmod(_tempo * 0.55 + float(item["fase"]) * 6.0, 46.0) - 10.0
			no_v.position = Vector3(centro.x + deriva * 0.35 + sin(ang) * float(item["raio"]),
				centro.y + sin(ang * 1.7) * 0.55, centro.z + cos(ang) * float(item["raio"]))
		no_v.rotation = Vector3(ang * 1.9, ang * 1.3, ang * 2.4)
	# Aves paradas: ajeitam-se no fio / corvo pula e olha em volta.
	for ave_d: Dictionary in _aves_paradas:
		if bool(ave_d["antes"]) != era_antes:
			continue
		var ave: Node3D = ave_d["no"]
		if ave.global_position.distance_squared_to(pos_cam) > 4900.0:
			continue
		var fase_a: float = ave_d["fase"]
		if era_antes:
			ave.rotation.y = sin(_tempo * 0.31 + fase_a) * 0.5
			ave.position.y = float(ave_d["y"]) + maxf(0.0, sin(_tempo * 0.9 + fase_a * 3.0)) * 0.012
		else:
			ave.rotation.y = sin(_tempo * 0.53 + fase_a) * 1.1
			ave.position.y = float(ave_d["y"]) + pow(maxf(0.0, sin(_tempo * 0.42 + fase_a)), 8.0) * 0.16
	# TV da vizinha piscando / vela tremulando.
	if era_antes and _janela_tv_mat != null:
		_janela_tv_mat.emission_energy_multiplier = 0.85 + 0.22 * sin(_tempo * 7.3) + 0.13 * sin(_tempo * 19.0)
	if not era_antes and _janela_vela_mat != null:
		_janela_vela_mat.emission_energy_multiplier = 0.72 + 0.16 * sin(_tempo * 9.1) + 0.09 * sin(_tempo * 23.7)


func _mover_vizinho(viz: Dictionary, delta: float) -> void:
	var no: Node3D = viz["no"]
	var pontos: Array = viz["pontos"]
	if pontos.is_empty():
		return
	if float(viz["espera"]) > 0.0:
		viz["espera"] = float(viz["espera"]) - delta
		_flag_vizinho(viz, "velocidade_visual", 0.0)
		if String(viz["rotina"]) == "vitrine":
			_flag_vizinho(viz, "olhar_desvio", Vector2(sin(_tempo * 0.4 + float(viz["fase"])) * 0.5, 0.1))
		return
	var alvo: Vector3 = pontos[int(viz["idx"]) % pontos.size()]
	var delta_pos: Vector3 = alvo - no.global_position
	delta_pos.y = 0.0
	var dist: float = delta_pos.length()
	var velocidade: float = float(viz["velocidade"])
	if dist < 0.25:
		viz["idx"] = int(viz["idx"]) + 1
		viz["espera"] = _rng.randf_range(2.5, 6.0) if String(viz["rotina"]) == "vitrine" else _rng.randf_range(0.4, 1.6)
		_flag_vizinho(viz, "velocidade_visual", 0.0)
		return
	var dir: Vector3 = delta_pos / dist
	no.global_position += dir * minf(velocidade * delta, dist)
	var rot_alvo: float = atan2(dir.x, dir.z)
	no.rotation.y = lerp_angle(no.rotation.y, rot_alvo, clampf(delta * 3.2, 0.0, 1.0))
	_flag_vizinho(viz, "velocidade_visual", velocidade)
	_flag_vizinho(viz, "mancando", String(viz["rotina"]) == "mancando")
	_flag_vizinho(viz, "carregando", String(viz["rotina"]) in ["carregando", "mancando"])


func _atualizar_cachorro(delta: float, pos_cam: Vector3) -> void:
	if _cachorro.is_empty():
		return
	var raiz: Node3D = _cachorro["no"]
	var perto: bool = raiz.global_position.distance_squared_to(pos_cam) < 3844.0
	raiz.visible = perto
	if not perto:
		return
	var pontos: Array = _cachorro["pontos_antes"] if era_antes else _cachorro["pontos_depois"]
	var corpo: Node3D = _cachorro["corpo"]
	var cabeca: Node3D = _cachorro["cabeca"]
	var rabo: Node3D = _cachorro["rabo"]
	# Rabo: abana feliz antes, baixo e lento depois.
	var amp_rabo: float = 0.55 if era_antes else 0.18
	rabo.rotation.y = sin(_tempo * (7.0 if era_antes else 3.2)) * amp_rabo
	rabo.rotation.x = 0.0 if era_antes else 0.55
	if float(_cachorro["espera"]) > 0.0:
		_cachorro["espera"] = float(_cachorro["espera"]) - delta
		# Farejando o chao.
		cabeca.rotation.x = lerpf(cabeca.rotation.x, 0.62, clampf(delta * 4.0, 0.0, 1.0))
		corpo.position.y = 0.0
		for pivo: Node3D in _cachorro["pernas"]:
			pivo.rotation.x = lerpf(pivo.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		return
	cabeca.rotation.x = lerpf(cabeca.rotation.x, -0.05 + sin(_tempo * 2.1) * 0.05, clampf(delta * 4.0, 0.0, 1.0))
	var alvo: Vector3 = pontos[int(_cachorro["idx"]) % pontos.size()]
	var delta_pos: Vector3 = alvo - raiz.global_position
	delta_pos.y = 0.0
	var dist: float = delta_pos.length()
	if dist < 0.3:
		_cachorro["idx"] = int(_cachorro["idx"]) + 1
		_cachorro["espera"] = _rng.randf_range(1.6, 3.4) if era_antes else _rng.randf_range(2.6, 5.0)
		return
	var velocidade: float = 1.55 if era_antes else 1.05
	var dir: Vector3 = delta_pos / dist
	raiz.global_position += dir * minf(velocidade * delta, dist)
	raiz.global_position.y = lerpf(raiz.global_position.y, alvo.y, clampf(delta * 3.0, 0.0, 1.0))
	raiz.rotation.y = lerp_angle(raiz.rotation.y, atan2(dir.x, dir.z), clampf(delta * 4.0, 0.0, 1.0))
	_cachorro["fase_passo"] = float(_cachorro["fase_passo"]) + delta * velocidade * 5.2
	var fase_p: float = _cachorro["fase_passo"]
	corpo.position.y = absf(sin(fase_p)) * 0.028
	corpo.rotation.z = sin(fase_p) * 0.03
	var pernas: Array = _cachorro["pernas"]
	for i: int in pernas.size():
		var diagonal: float = 0.0 if i in [0, 3] else PI
		(pernas[i] as Node3D).rotation.x = sin(fase_p + diagonal) * 0.62


## Props CC0 de rua/mercado/quintal (frente J): cadeira de plastico,
## engradado, tambor, lixeira, hidrante e o carro sob lona empoeirado
## da era depois. Posicoes fora dos caminhos jogaveis (calcada, frente
## do mercado, beco lateral) com colisao fiel ao volume — nada de
## parede invisivel nem prop atravessavel no meio da rota.
func _modelos_cc0_rua() -> void:
	var poeira := Color(0.68, 0.64, 0.6)
	var meio := Color(0.85, 0.83, 0.8)
	# Quintal da casa depois: uma cadeira em pe suja, outra tombada
	# (as limpas da era antes ficam em _moveis_antes).
	C.modelo_cc0(self, "cadeira_plastico", "CadeiraPlasticoSuja",
		Vector3(-3.15, 0.02, -4.05), Vector3(0, 172, 3), Vector3.ONE,
		{"cor": poeira, "colisao": Vector3(0.58, 0.85, 0.58),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.75, 0.74, 0.7)})
	C.modelo_cc0(self, "cadeira_plastico", "CadeiraPlasticoCaida",
		Vector3(-1.85, 0.3, -3.8), Vector3(0, 35, 92), Vector3.ONE,
		{"cor": poeira,
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.72, 0.71, 0.67)})
	# Carro sob lona depois: o mesmo do antes, coberto de cinza.
	C.modelo_cc0(self, "carro_coberto", "CarroCobertoDepois",
		Vector3(-13.5, 0.02, 3.55), Vector3(0, 91, 1), Vector3.ONE,
		{"cor": Color(0.62, 0.6, 0.58),
		"colisao": Vector3(1.75, 1.35, 4.3),
		"fallback_tam": Vector3(1.79, 1.41, 4.38),
		"fallback_cor": Color(0.32, 0.33, 0.35)})
	# Frente do mercado: engradados empilhados + cadeiras de plastico
	# (vale pras duas eras; tint meio-termo).
	for dados_eng: Array in [
			[Vector3(34.55, 0.02, -5.15), 8.0],
			[Vector3(34.6, 0.32, -5.12), -7.0],
			[Vector3(35.05, 0.02, -5.3), 22.0],
			[Vector3(43.35, 0.02, -5.2), -14.0]]:
		C.modelo_cc0(self, "engradado", "EngradadoMercado",
			dados_eng[0], Vector3(0, float(dados_eng[1]), 0),
			Vector3.ONE * 1.15,
			{"cor": meio, "colisao": Vector3(0.3, 0.26, 0.41),
			"fallback_tam": Vector3(0.3, 0.26, 0.41),
			"fallback_cor": Color(0.62, 0.2, 0.16)})
	C.modelo_cc0(self, "cadeira_plastico", "CadeiraPlasticoMercado1",
		Vector3(35.35, 0.02, -4.35), Vector3(0, 168, 0), Vector3.ONE,
		{"cor": meio, "colisao": Vector3(0.58, 0.85, 0.58),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.9, 0.9, 0.88)})
	C.modelo_cc0(self, "cadeira_plastico", "CadeiraPlasticoMercado2",
		Vector3(42.75, 0.02, -4.5), Vector3(0, 196, 0), Vector3.ONE,
		{"cor": Color(0.8, 0.86, 0.95),
		"colisao": Vector3(0.58, 0.85, 0.58),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.82, 0.88, 0.94)})
	# Varanda da Dona Marta: cadeira de plastico da conversa.
	C.modelo_cc0(self, "cadeira_plastico", "CadeiraPlasticoMarta",
		Vector3(20.55, 0.02, -4.55), Vector3(0, 142, 0), Vector3.ONE,
		{"cor": meio, "colisao": Vector3(0.58, 0.85, 0.58),
		"fallback_tam": Vector3(0.64, 0.88, 0.63),
		"fallback_cor": Color(0.9, 0.9, 0.88)})
	# Tambores: beco lateral da casa, fundo do mercado.
	C.modelo_cc0(self, "tambor", "TamborBeco", Vector3(5.65, 0.02, -8.6),
		Vector3(0, 30, 0), Vector3.ONE,
		{"cor": meio, "colisao": Vector3(0.6, 0.9, 0.6),
		"fallback_tam": Vector3(0.63, 0.93, 0.64),
		"fallback_cor": Color(0.25, 0.38, 0.55)})
	C.modelo_cc0(self, "tambor", "TamborDeitado", Vector3(5.55, 0.33, -10.3),
		Vector3(90, 0, 18), Vector3.ONE,
		{"cor": poeira, "colisao": Vector3(0.6, 0.9, 0.6),
		"fallback_tam": Vector3(0.63, 0.93, 0.64),
		"fallback_cor": Color(0.28, 0.36, 0.48)})
	C.modelo_cc0(self, "tambor", "TamborMercado", Vector3(44.55, 0.02, -7.4),
		Vector3(0, -20, 0), Vector3.ONE,
		{"cor": meio, "colisao": Vector3(0.6, 0.9, 0.6),
		"fallback_tam": Vector3(0.63, 0.93, 0.64),
		"fallback_cor": Color(0.25, 0.38, 0.55)})
	# Lixeiras de metal enferrujadas (calcada, mercado, praca do farol).
	for pos_lix: Vector3 in [Vector3(7.6, 0.02, 0.75),
			Vector3(33.15, 0.02, -3.15), Vector3(56.5, 0.2, 25.5)]:
		C.modelo_cc0(self, "lixeira_metal", "LixeiraMetal", pos_lix,
			Vector3(0, pos_lix.x * 7.0, 0), Vector3.ONE,
			{"cor": meio, "colisao": Vector3(0.55, 0.9, 0.55),
			"fallback_tam": Vector3(0.77, 0.91, 0.55),
			"fallback_cor": Color(0.45, 0.42, 0.4)})
	# Hidrantes de esquina (vala e avenida do farol).
	for pos_hid: Vector3 in [Vector3(11.75, 0.02, 0.55),
			Vector3(57.1, 0.02, 13.8)]:
		C.modelo_cc0(self, "hidrante", "Hidrante", pos_hid,
			Vector3(0, pos_hid.x * 11.0, 0), Vector3.ONE,
			{"cor": meio, "colisao": Vector3(0.3, 0.78, 0.34),
			"fallback_tam": Vector3(0.27, 0.8, 0.32),
			"fallback_cor": Color(0.62, 0.24, 0.18)})


## CC0 de uma era só (par antes limpo × depois empoeirado/tombado
## no mesmo lugar, padrão do fogão): a raiz entra no grupo da era,
## aplicar_era liga/desliga visível e colisão. Nunca os dois
## visíveis ao mesmo tempo.
func _cc0_era(antes: bool, chave: String, nome: String, pos: Vector3,
		rot_graus: Vector3, escala: Vector3,
		opcoes: Dictionary = {}) -> Node3D:
	var no: Node3D = C.modelo_cc0(self, chave, nome, pos, rot_graus,
		escala, opcoes)
	return _antes(no) if antes else _depois(no)


## Modelos CC0 novos do catálogo BG colocados na cena (Frente BV).
## Casa brasileira vivida no antes, mesma casa empoeirada/tombada
## no depois; rua/mercado com dressing fora do caminho. Escala/
## origem/tint da tabela da Frente BG; colisão fiel só onde o
## objeto bloqueia de verdade (parede/tampo/miúdo sem colisão,
## pra não criar parede invisível nem travar rota). LOD curto no
## interior/quintal: de longe quem lê é a fachada, não o eletro.
## Geladeira do antes, ventilador de teto e porta de enrolar do
## mercado substituem os procedurais nos lugares deles (acima).
func _cc0_novos_bv() -> void:
	var limpo := Color(1.0, 0.99, 0.97)
	var poeira := Color(0.72, 0.69, 0.65)
	var poeira_rua := Color(0.68, 0.64, 0.6)
	var meio := Color(0.85, 0.83, 0.8)
	# --- Cozinha: micro-ondas sobre a geladeira (clássico BR);
	# depois ele caiu no chão ao norte dela, fora da faixa de
	# passagem oeste da mesa.
	_cc0_era(true, "microondas", "MicroondasAntes",
		Vector3(3.97, 1.87, -12.55), Vector3(0, -90, 0),
		Vector3.ONE * 0.92,
		{"cor": limpo, "sombra": false, "lod": 34.0,
		"fallback_tam": Vector3(0.51, 0.3, 0.49),
		"fallback_cor": Color(0.88, 0.88, 0.86)})
	_cc0_era(false, "microondas", "MicroondasDepois",
		Vector3(2.25, 0.02, -11.9), Vector3(0, -64, 3),
		Vector3.ONE * 0.92,
		{"cor": poeira, "sombra": false, "lod": 34.0,
		"fallback_tam": Vector3(0.51, 0.3, 0.49),
		"fallback_cor": Color(0.7, 0.69, 0.67)})
	# --- Quarto: ventilador de coluna encarando a cama; depois
	# tombado ao longo da divisória (sem colisão: é baixo).
	_cc0_era(true, "ventilador_coluna", "VentiladorColunaAntes",
		Vector3(-1.65, 0.02, -12.55), Vector3(0, -90, 0), Vector3.ONE,
		{"cor": limpo, "lod": 34.0,
		"colisao": Vector3(0.42, 1.22, 0.41),
		"fallback_tam": Vector3(0.42, 1.22, 0.41),
		"fallback_cor": Color(0.88, 0.88, 0.86)})
	_cc0_era(false, "ventilador_coluna", "VentiladorColunaDepois",
		Vector3(-1.7, 0.22, -12.35), Vector3(0, -78, 90), Vector3.ONE,
		{"cor": poeira, "lod": 34.0,
		"fallback_tam": Vector3(0.42, 1.22, 0.41),
		"fallback_cor": Color(0.7, 0.69, 0.67)})
	# --- Quarto: split alto na parede do fundo (base y=0 do
	# modelo, x deslocado) + condensadora no quintal do fundo,
	# do outro lado da mesma parede. Depois: poeira e leve tombo,
	# presos no lugar como ficam.
	_cc0_era(true, "ar_split", "ArSplitAntes",
		Vector3(-2.15, 2.32, -14.7), Vector3.ZERO, Vector3.ONE,
		{"cor": limpo, "sombra": false, "lod": 34.0,
		"fallback_tam": Vector3(0.9, 0.29, 0.25),
		"fallback_cor": Color(0.9, 0.9, 0.88)})
	_cc0_era(false, "ar_split", "ArSplitDepois",
		Vector3(-2.15, 2.32, -14.7), Vector3(0, 0, 2.5), Vector3.ONE,
		{"cor": poeira, "sombra": false, "lod": 34.0,
		"fallback_tam": Vector3(0.9, 0.29, 0.25),
		"fallback_cor": Color(0.72, 0.71, 0.69)})
	# Condensadora na parede oeste (rodada 200: o fundo virou anexo).
	_cc0_era(true, "ar_condensadora", "ArCondensadoraAntes",
		Vector3(-4.92, 0.02, -13.2), Vector3(0, -90, 0), Vector3.ONE,
		{"cor": meio, "lod": 45.0,
		"colisao": Vector3(0.81, 0.61, 0.44),
		"fallback_tam": Vector3(0.81, 0.61, 0.44),
		"fallback_cor": Color(0.82, 0.83, 0.82)})
	_cc0_era(false, "ar_condensadora", "ArCondensadoraDepois",
		Vector3(-4.92, 0.02, -13.2), Vector3(0, -94, 1.5), Vector3.ONE,
		{"cor": poeira_rua, "lod": 45.0,
		"colisao": Vector3(0.81, 0.61, 0.44),
		"fallback_tam": Vector3(0.81, 0.61, 0.44),
		"fallback_cor": Color(0.68, 0.68, 0.66)})
	# --- Quarto: relógio de parede na divisória (o da sala segue
	# o procedural das 19h07) e boombox no criado-mudo. Depois:
	# relógio torto no prego, boombox empoeirado no mesmo tampo.
	_cc0_era(true, "relogio_parede", "RelogioQuartoAntes",
		Vector3(-1.325, 2.3, -12.75), Vector3(0, -90, 0),
		Vector3.ONE * 1.1,
		{"cor": limpo, "sombra": false, "lod": 30.0,
		"fallback_tam": Vector3(0.32, 0.32, 0.05),
		"fallback_cor": Color(0.85, 0.83, 0.78)})
	_cc0_era(false, "relogio_parede", "RelogioQuartoDepois",
		Vector3(-1.325, 2.3, -12.75), Vector3(0, -90, 7),
		Vector3.ONE * 1.1,
		{"cor": poeira, "sombra": false, "lod": 30.0,
		"fallback_tam": Vector3(0.32, 0.32, 0.05),
		"fallback_cor": Color(0.7, 0.68, 0.64)})
	_cc0_era(true, "boombox", "BoomboxAntes",
		Vector3(-4.02, 2.18, -11.6), Vector3(0, 90, 0),
		Vector3.ONE * 0.65,
		{"cor": limpo, "sombra": false, "lod": 30.0,
		"fallback_tam": Vector3(0.72, 0.47, 0.19),
		"fallback_cor": Color(0.25, 0.25, 0.28)})
	_cc0_era(false, "boombox", "BoomboxDepois",
		Vector3(-1.7, 0.62, -14.56), Vector3(0, 9, 2),
		Vector3.ONE * 0.65,
		{"cor": poeira, "sombra": false, "lod": 30.0,
		"fallback_tam": Vector3(0.72, 0.47, 0.19),
		"fallback_cor": Color(0.4, 0.39, 0.38)})
	# --- Quintal da frente (área de serviço): máquina de lavar
	# encostada na parede oeste, mangueira no suporte ao lado,
	# galão e banquinho perto do varal, botijão encostado na
	# parede leste. Depois: tudo empoeirado, miúdo tombado,
	# máquina e botijão fora da rota porta->portão (x~0).
	_cc0_era(true, "maquina_lavar", "MaquinaLavarAntes",
		Vector3(-3.9, 0.02, -6.45), Vector3(0, 4, 0),
		Vector3(1.35, 1.05, 0.95),
		{"cor": limpo, "lod": 40.0, "colisao": Vector3(0.44, 0.87, 0.71),
		"fallback_tam": Vector3(0.44, 0.87, 0.71),
		"fallback_cor": Color(0.88, 0.88, 0.86)})
	_cc0_era(false, "maquina_lavar", "MaquinaLavarDepois",
		Vector3(-3.9, 0.02, -6.45), Vector3(0, 11, 1.5),
		Vector3(1.35, 1.05, 0.95),
		{"cor": poeira, "lod": 40.0,
		"colisao": Vector3(0.44, 0.87, 0.71),
		"fallback_tam": Vector3(0.44, 0.87, 0.71),
		"fallback_cor": Color(0.7, 0.69, 0.67)})
	_cc0_era(true, "mangueira_parede", "MangueiraAntes",
		Vector3(-2.6, 0.95, -6.84), Vector3.ZERO, Vector3.ONE,
		{"cor": Color(0.9, 0.95, 0.9), "sombra": false, "lod": 36.0,
		"fallback_tam": Vector3(0.47, 0.55, 0.25),
		"fallback_cor": Color(0.3, 0.5, 0.32)})
	_cc0_era(false, "mangueira_parede", "MangueiraDepois",
		Vector3(-2.6, 0.95, -6.84), Vector3(0, 0, -6), Vector3.ONE,
		{"cor": poeira, "sombra": false, "lod": 36.0,
		"fallback_tam": Vector3(0.47, 0.55, 0.25),
		"fallback_cor": Color(0.42, 0.5, 0.4)})
	_cc0_era(true, "galao_plastico", "GalaoPlasticoAntes",
		Vector3(-3.35, 0.02, -5.95), Vector3(0, 20, 0), Vector3.ONE,
		{"cor": Color(0.75, 0.85, 1.05), "lod": 32.0,
		"fallback_tam": Vector3(0.17, 0.27, 0.13),
		"fallback_cor": Color(0.55, 0.7, 0.9)})
	_cc0_era(false, "galao_plastico", "GalaoPlasticoDepois",
		Vector3(-3.3, 0.09, -5.9), Vector3(0, -30, 90), Vector3.ONE,
		{"cor": poeira, "lod": 32.0,
		"fallback_tam": Vector3(0.17, 0.27, 0.13),
		"fallback_cor": Color(0.6, 0.65, 0.7)})
	_cc0_era(true, "banquinho", "BanquinhoAntes",
		Vector3(-0.95, 0.02, -4.55), Vector3(0, 30, 0), Vector3.ONE,
		{"cor": Color(0.4, 0.55, 0.85), "lod": 36.0,
		"fallback_tam": Vector3(0.34, 0.44, 0.34),
		"fallback_cor": Color(0.3, 0.45, 0.8)})
	_cc0_era(false, "banquinho", "BanquinhoDepois",
		Vector3(-0.85, 0.18, -4.45), Vector3(0, 40, 92), Vector3.ONE,
		{"cor": Color(0.42, 0.48, 0.62), "lod": 36.0,
		"fallback_tam": Vector3(0.34, 0.44, 0.34),
		"fallback_cor": Color(0.45, 0.52, 0.68)})
	_cc0_era(true, "botijao_gas", "BotijaoAntes",
		Vector3(2.45, 0.02, -6.55), Vector3(0, 15, 0), Vector3.ONE,
		{"cor": Color(0.92, 0.68, 0.48), "lod": 40.0,
		"colisao": Vector3(0.4, 0.64, 0.4),
		"fallback_tam": Vector3(0.41, 0.64, 0.41),
		"fallback_cor": Color(0.85, 0.45, 0.18)})
	_cc0_era(false, "botijao_gas", "BotijaoDepois",
		Vector3(2.85, 0.23, -6.62), Vector3(0, 25, 90), Vector3.ONE,
		{"cor": Color(0.85, 0.62, 0.45), "lod": 40.0,
		"fallback_tam": Vector3(0.41, 0.64, 0.41),
		"fallback_cor": Color(0.72, 0.45, 0.28)})
	# --- Fachada/muro da casa: parabólica no suporte da parede
	# leste (prato pra rua, costas nunca expostas; depois pendurada
	# torta) e padrão de medidores encostado no muro da frente.
	_cc0_era(true, "parabolica", "ParabolicaAntes",
		Vector3(3.85, 1.85, -6.82), Vector3.ZERO, Vector3.ONE * 0.85,
		{"cor": Color(0.98, 0.98, 0.96), "lod": 55.0,
		"fallback_tam": Vector3(0.7, 1.23, 0.95),
		"fallback_cor": Color(0.85, 0.85, 0.84)})
	_cc0_era(false, "parabolica", "ParabolicaDepois",
		Vector3(3.85, 1.85, -6.82), Vector3(0, -8, 12),
		Vector3.ONE * 0.85,
		{"cor": poeira_rua, "lod": 55.0,
		"fallback_tam": Vector3(0.7, 1.23, 0.95),
		"fallback_cor": Color(0.7, 0.69, 0.67)})
	_cc0_era(true, "caixa_medidor", "CaixaMedidorAntes",
		Vector3(-2.3, 0.02, -2.75), Vector3.ZERO, Vector3.ONE * 0.75,
		{"cor": meio, "lod": 50.0,
		"colisao": Vector3(1.4, 1.8, 0.37),
		"fallback_tam": Vector3(1.4, 1.8, 0.37),
		"fallback_cor": Color(0.6, 0.62, 0.62)})
	_cc0_era(false, "caixa_medidor", "CaixaMedidorDepois",
		Vector3(-2.3, 0.02, -2.75), Vector3(0, 0, 1.5),
		Vector3.ONE * 0.75,
		{"cor": poeira_rua, "lod": 50.0,
		"colisao": Vector3(1.4, 1.8, 0.37),
		"fallback_tam": Vector3(1.4, 1.8, 0.37),
		"fallback_cor": Color(0.58, 0.58, 0.56)})
	# --- Rua: poste com transformador no beco sul (a avenida já
	# tem os do kit com fiação; este alimenta as casas do fundo,
	# fora da rota do Canal 5) e quadro elétrico na calçada norte.
	# Nas duas eras, tint meio-termo: poste/quadro sobrevivem.
	C.modelo_cc0(self, "poste_transformador", "PosteTransformadorBeco",
		Vector3(34.2, 0, -19.2), Vector3.ZERO, Vector3.ONE,
		{"cor": Color(0.6, 0.57, 0.52), "lod": 130.0,
		"colisao": Vector3(0.36, 7.0, 0.36),
		"fallback_tam": Vector3(1.5, 7.04, 0.72),
		"fallback_cor": Color(0.55, 0.52, 0.48)})
	C.modelo_cc0(self, "caixa_utilidade", "CaixaUtilidadeRua",
		Vector3(27.3, 0.02, 11.35), Vector3(0, 180, 0), Vector3.ONE,
		{"cor": meio, "lod": 70.0,
		"colisao": Vector3(0.52, 1.12, 0.43),
		"fallback_tam": Vector3(0.52, 1.12, 0.43),
		"fallback_cor": Color(0.3, 0.42, 0.62)})
	# --- Dressing do depois, fora do caminho (miúdo baixo sem
	# colisão: pisa por cima, nunca trava): barreira reforçando o
	# limite leste sem selar a faixa sul, pneus, sacos e caixas.
	_cc0_era(false, "barreira_concreto", "BarreiraConcreto",
		Vector3(45.8, 0.02, 1.2), Vector3(0, 12, 0), Vector3.ONE,
		{"cor": poeira_rua, "lod": 75.0,
		"colisao": Vector3(1.55, 0.83, 0.64),
		"fallback_tam": Vector3(1.55, 0.83, 0.64),
		"fallback_cor": Color(0.62, 0.6, 0.56)})
	_cc0_era(false, "pneu_velho", "PneuVelhoRua",
		Vector3(-5.2, 0.31, 2.25), Vector3(-10, 25, 0), Vector3.ONE,
		{"cor": Color(0.38, 0.37, 0.36), "lod": 55.0,
		"fallback_tam": Vector3(0.6, 0.6, 0.17),
		"fallback_cor": Color(0.12, 0.12, 0.13)})
	_cc0_era(false, "pneu_velho", "PneuVelhoBeco",
		Vector3(5.95, 0.1, -12.9), Vector3(90, 0, 20), Vector3.ONE,
		{"cor": Color(0.38, 0.37, 0.36), "lod": 45.0,
		"fallback_tam": Vector3(0.6, 0.6, 0.17),
		"fallback_cor": Color(0.12, 0.12, 0.13)})
	_cc0_era(false, "saco_lixo", "SacoLixoMercado",
		Vector3(33.6, 0.02, -4.9), Vector3(0, 35, 0), Vector3.ONE,
		{"cor": poeira_rua, "lod": 50.0,
		"fallback_tam": Vector3(0.53, 0.58, 0.46),
		"fallback_cor": Color(0.14, 0.14, 0.16)})
	_cc0_era(false, "saco_lixo", "SacoLixoRua",
		Vector3(-6.3, 0.02, 0.85), Vector3(0, -20, 0), Vector3.ONE,
		{"cor": poeira_rua, "lod": 50.0,
		"fallback_tam": Vector3(0.53, 0.58, 0.46),
		"fallback_cor": Color(0.14, 0.14, 0.16)})
	# Sacos de cimento empilhados no canto leste do mercado,
	# lateral com texto virada pra parede (sem texto estrangeiro
	# legível pra rua).
	_cc0_era(false, "saco_cimento", "SacoCimento1",
		Vector3(44.7, 0.02, -5.6), Vector3(0, 150, 0), Vector3.ONE,
		{"cor": Color(0.72, 0.68, 0.62), "lod": 50.0,
		"fallback_tam": Vector3(0.46, 0.18, 0.7),
		"fallback_cor": Color(0.62, 0.58, 0.52)})
	_cc0_era(false, "saco_cimento", "SacoCimento2",
		Vector3(44.62, 0.2, -5.55), Vector3(0, 132, 0), Vector3.ONE,
		{"cor": Color(0.7, 0.66, 0.6), "lod": 50.0,
		"fallback_tam": Vector3(0.46, 0.18, 0.7),
		"fallback_cor": Color(0.6, 0.56, 0.5)})
	_cc0_era(false, "caixa_papelao", "CaixaPapelaoMercado1",
		Vector3(34.2, 0.02, -4.15), Vector3(0, 20, 0), Vector3.ONE,
		{"cor": poeira_rua, "lod": 50.0,
		"fallback_tam": Vector3(0.39, 0.34, 0.52),
		"fallback_cor": Color(0.62, 0.5, 0.36)})
	_cc0_era(false, "caixa_papelao", "CaixaPapelaoMercado2",
		Vector3(43.9, 0.02, -3.7), Vector3(0, -35, 0), Vector3.ONE,
		{"cor": poeira_rua, "lod": 50.0,
		"fallback_tam": Vector3(0.39, 0.34, 0.52),
		"fallback_cor": Color(0.6, 0.48, 0.35)})
	# --- Mercado: gerador trazido depois da bomba no canto do
	# fundo (com galão de combustível ao lado) e fileira de latas
	# no topo da gôndola central nas duas eras — rótulo virado pro
	# painel, sem texto estrangeiro pra o corredor.
	_cc0_era(false, "gerador", "GeradorMercado",
		Vector3(35.0, 0.1, -14.85), Vector3(0, 18, 0), Vector3.ONE,
		{"cor": Color(0.78, 0.72, 0.6), "lod": 55.0,
		"colisao": Vector3(0.82, 0.58, 0.56),
		"fallback_tam": Vector3(0.82, 0.58, 0.56),
		"fallback_cor": Color(0.8, 0.62, 0.2)})
	_cc0_era(false, "galao_combustivel", "GalaoCombustivelGerador",
		Vector3(35.78, 0.1, -14.95), Vector3(0, -25, 0), Vector3.ONE,
		{"cor": Color(0.7, 0.72, 0.62), "lod": 45.0,
		"fallback_tam": Vector3(0.36, 0.5, 0.17),
		"fallback_cor": Color(0.35, 0.45, 0.3)})
	_cc0_era(true, "comida_enlatada", "ComidaEnlatadaAntes",
		Vector3(39.45, 1.61, -10.5), Vector3(0, 180, 0),
		Vector3.ONE * 0.9,
		{"cor": Color(0.95, 0.94, 0.92), "sombra": false, "lod": 45.0,
		"fallback_tam": Vector3(0.52, 0.24, 0.11),
		"fallback_cor": Color(0.7, 0.55, 0.35)})
	_cc0_era(false, "comida_enlatada", "ComidaEnlatadaDepois",
		Vector3(39.45, 1.61, -10.5), Vector3(0, 174, 2),
		Vector3.ONE * 0.9,
		{"cor": poeira, "sombra": false, "lod": 45.0,
		"fallback_tam": Vector3(0.52, 0.24, 0.11),
		"fallback_cor": Color(0.62, 0.52, 0.38)})
