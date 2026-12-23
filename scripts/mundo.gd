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
	_casa_grande_24h()
	_curadoria_inspecionaveis_24h()
	_casa_rua_24h_onda2()
	_casa_rua_24h_onda3()
	_casa_rua_24h_onda4()
	_casa_rua_24h_onda5()
	_casa_rua_24h_onda6()
	_casa_rua_24h_onda7()
	_casa_rua_24h_onda8()
	_casa_rua_24h_onda9()
	_casa_rua_24h_onda10()
	_casa_rua_24h_onda11()
	_casa_rua_24h_onda12()
	_casa_rua_24h_onda13()
	_casa_rua_24h_onda14()
	_casa_rua_24h_onda16()
	_casa_rua_24h_onda17()
	_probes_reflexo()
	_chao_planar()
	_aplicar_lod()
	_fundir_estaticos()
	_fundir_geometria()
	_fundir_interior_bw()
	_otimizacao_onda7()
	_otimizacao_onda8()
	_otimizacao_onda9()
	_otimizacao_onda10()
	_otimizacao_onda11()
	_otimizacao_onda12()
	_fusao_onda13()
	_fusao_onda14()
	_fusao_onda16()
	_fusao_onda17()
	_superficies_acusticas()
	# Qualidade (frente E) manda nos niveis; aqui so reagimos ao sinal
	# p/ parallax/feixes sem tocar em configuracoes.gd.
	_conectar_qualidade()
	_ao_mudar_qualidade_visual(Visual.nivel())


func _process(delta: float) -> void:
	_tempo += delta
	# Onda 10: roupas/TV/pombos/bandeira alternam metade por
	# quadro (tempo absoluto, sem deriva — ver fim do _process).
	if era_antes and _ventilador != null:
		_ventilador.rotation.y += delta * 7.0
		if _quadro_ondas == 0:
			# Roupas do varal e luz da TV (noite viva do prólogo).
			for i: int in _roupas_varal.size():
				var roupa := _roupas_varal[i] as Node3D
				if roupa != null:
					roupa.rotation.x = 0.09 * sin(_tempo * 1.6 + float(i) * 1.3)
			if _luz_tv != null:
				_luz_tv.light_energy = 0.25 + 0.05 * sin(_tempo * 9.0) + 0.035 * sin(_tempo * 23.0)
	elif _quadro_ondas == 0:
		# Pombos bicando (depois) e bandeira rasgada no vento.
		for i: int in _pombos.size():
			var pombo := _pombos[i] as Node3D
			if pombo != null:
				pombo.rotation.x = 0.32 * maxf(0.0, sin(_tempo * 2.6 + float(i) * 2.4))
		if _bandeira != null:
			_bandeira.rotation.y = 0.16 * sin(_tempo * 2.2)
			_bandeira.rotation.z = 0.07 * sin(_tempo * 3.1)
	# Vento nas copas (dessincronizado por índice). Onda 8:
	# metade das copas por quadro, alternando — o angulo usa o
	# tempo absoluto, entao nao ha deriva nem salto visivel, e
	# o custo de CPU do vento cai pela metade por quadro.
	_quadro_copas = 1 - _quadro_copas
	for i: int in range(_quadro_copas, _copas.size(), 2):
		var copa := _copas[i] as Node3D
		if copa != null:
			copa.rotation.z = 0.02 * sin(_tempo * 0.9 + float(i) * 1.7)
			copa.rotation.x = 0.015 * sin(_tempo * 0.7 + float(i) * 2.3)
	# Onda 10: agua/fogo/passaros na outra metade do quadro.
	if _quadro_ondas == 1:
		# Água dos canais (offset da textura procedural).
		if _agua_mat != null:
			_agua_mat.uv1_offset.x = _tempo * 0.015
		# Fogo do carro queimado tremulando.
		if _fogo_luz != null:
			_fogo_luz.light_energy = 1.5 + 0.55 * sin(_tempo * 11.0) + 0.3 * sin(_tempo * 23.7)
	# Pássaros longe, em círculo lento sobre o bairro.
	for i: int in range(_quadro_ondas, _passaros.size(), 2):
		var dados_ave: Array = _passaros[i]
		var ave := dados_ave[0] as Node3D
		if ave != null:
			var ang: float = _tempo * 0.05 + float(i) * 2.1
			ave.position = Vector3(14.0 + cos(ang) * 42.0, 26.0 + sin(_tempo * 0.4 + float(i)) * 2.0, -2.0 + sin(ang) * 30.0)
			ave.rotation.y = -ang
			var bater: float = 0.55 * sin(_tempo * 6.0 + float(i) * 1.3)
			(dados_ave[1] as Node3D).rotation.z = bater
			(dados_ave[2] as Node3D).rotation.z = -bater
	# Onda 12: exposicao/vida alternam metade por quadro com
	# delta dobrado — o timer/lerp da exposicao e os
	# integradores da vida (vizinho/cachorro) preservam o
	# ritmo; o resto da vida usa tempo absoluto, sem deriva.
	# Portas/papagaio seguem todo quadro (interacao).
	if _quadro_ondas == 0:
		_atualizar_exposicao(delta * 2.0)
	else:
		_atualizar_vida(delta * 2.0)
	_atualizar_portas_casa(delta)
	_atualizar_papagaio(delta)
	# Onda 11: rua_viva/casa_500 alternam metade por quadro
	# com delta dobrado — os integradores (trafego, disco,
	# entrega, onibus, feixe) preservam a velocidade e as
	# partes de tempo absoluto nao derivam.
	if _quadro_ondas == 0:
		_atualizar_rua_viva(delta * 2.0)
	else:
		_atualizar_casa_500(delta * 2.0)
	# Onda 9-16: updates das ondas 2-16 alternam metade
	# por quadro (todos usam tempo absoluto, sem deriva) —
	# metade do custo de CPU dessas animacoes por quadro.
	_quadro_ondas = 1 - _quadro_ondas
	if _quadro_ondas == 0:
		_atualizar_onda2(delta)
		_atualizar_onda4(delta)
		_atualizar_onda6(delta)
		_atualizar_onda10(delta)
		_atualizar_onda12(delta)
		_atualizar_onda13(delta)
	else:
		_atualizar_onda3(delta)
		_atualizar_onda5(delta)
		_atualizar_onda7(delta)
		_atualizar_onda8(delta)
		_atualizar_onda9(delta)
		_atualizar_onda11(delta)
		_atualizar_onda14(delta)
		_atualizar_onda16(delta)
		_atualizar_onda17(delta)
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
	# 24h casa grande: parede oeste recua p/ x=-6,5 (sala e quarto
	# do Marley ganham 2m de largura); leste ganha vao largo
	# (z-8,75..-7,45) p/ o hall da escada nova na ala leste.
	_parede("CasaParedeE", Vector3(-6.5, 1.55, -11), Vector3(0.3, 3.1, 8.0), parede)
	_parede("CasaParedeD", Vector3(4.5, 1.55, -11.475), Vector3(0.3, 3.1, 5.45), parede)
	_parede("CasaParedeDPortaVerga", Vector3(4.5, 2.6, -14.6), Vector3(0.3, 1.0, 0.8), parede)
	_parede("CasaParedeDNorte", Vector3(4.5, 1.55, -7.225), Vector3(0.3, 3.1, 0.45), parede)
	_parede("CasaParedeDVerga", Vector3(4.5, 2.65, -8.1), Vector3(0.3, 0.9, 1.3), parede)
	# Fundo com vão de porta pro corredor sul do anexo (rodada 200:
	# quarto dos pais/banheiro/quarto 3 atrás; a folha que abre é
	# PortaCorredorSul, a antiga PortaBanheiro falsa saiu). No
	# depois o vão é só um buraco a mais na casa destruída.
	_parede("CasaFundoE", Vector3(-3.775, 1.55, -15), Vector3(5.75, 3.1, 0.3), parede)
	_parede("CasaFundoD", Vector3(2.0, 1.55, -15), Vector3(4.0, 3.1, 0.3), parede)  # 24h: termina na face oeste da parede leste (vao da garagem)
	_parede("CasaFundoVerga", Vector3(-0.45, 2.6, -15), Vector3(0.9, 1.0, 0.3), parede)
	_parede("CasaFrenteE", Vector3(-4.1, 1.55, -7), Vector3(4.8, 3.1, 0.3), parede)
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
	C.caixa(self, "GuardaRoupa", Vector3(-6.0, 1.05, -11.6), Vector3(0.7, 2.1, 1.6), Color(0.4, 0.28, 0.18), true, Vector3(0, 0, 3), 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "PortaGuardaAberta", Vector3(-5.62, 1.0, -12.48),
		Vector3(0.04, 1.9, 0.72), Color(0.44, 0.31, 0.2), false,
		Vector3(0, -38, 2), 0.85, 0.0, 0.0, 0.0, "madeira")
	C.caixa(self, "RoupaGuardaCaindo", Vector3(-5.6, 0.55, -11.9),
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
	# 24h: o muro sul passava POR DENTRO do anexo (z=-16,6 cortava
	# quarto dos pais/banheiro/quarto 3). Agora abre no lote da
	# casa (x-7..7); o fundo do lote fecha em z=-18,55 (camada 24h).
	C.caixa(self, "MuroSulOeste", Vector3(-18.75, 1.1, -16.6), Vector3(23.5, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
	C.caixa(self, "MuroSulMeio", Vector3(18.25, 1.1, -16.6), Vector3(22.5, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
	C.caixa(self, "MuroSulLeste", Vector3(50, 1.1, -16.6), Vector3(33, 2.2, 0.35), Color(0.58, 0.52, 0.44), true, Vector3.ZERO, 0.95, 0.0, 0.0, 0.0, "reboco")
	# Beco entre casa do Marley e vizinha oeste bloqueado por laje caída.
	# 24h: LajeBeco saiu daqui (o beco oeste virou sala ampliada);
	# o entulho dela foi p/ o quintal da frente, fora da rota.
	C.caixa(self, "LajeBeco", Vector3(-5.9, 0.55, -4.3), Vector3(1.7, 1.1, 2.2), Color(0.5, 0.45, 0.4), true, Vector3(8, 14, -10))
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
	telhado_casa_malha.telhado_quatro_aguas(Vector3(-1.0, 6.02, -11),
		11.3, 8.1, 1.65, Color(0.58, 0.32, 0.21), Color(0.68, 0.4, 0.27), 0.55)
	# Calha na frente + condutor na esquina (casa brasileira).
	telhado_casa_malha.viga(Vector3(-7.15, 5.84, -6.42),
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
	# 24h: laje inteira x-6,5..4,5 SEM vao de escada (a escada
	# saiu da sala p/ a ala leste): estar superior ganha o piso
	# todo e ninguem cai em vao nenhum.
	C.caixa(self, "LajeSegundoAndar", Vector3(-1.0, 3.06, -11),
		Vector3(11.0, 0.14, 8.2), Color(0.6, 0.47, 0.33), true,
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
	C.caixa(self, "PisoCasa", Vector3(-1.0, 0.03, -11), Vector3(10.9, 0.07, 7.9), Color(0.72, 0.65, 0.55), true, Vector3.ZERO, 0.55, 0.0, 0.0, 0.0, "ceramica")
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
	# 24h: recua 0,18m p/ oeste — o gabinete cunhava com o carro
	# e selava a passagem p/ a garagem (QA fisica mediu).
	pia_cozinha.position = Vector3(-0.18, 0, 0)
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
	_plano_imagem(self, "PosterQuarto", Vector3(-6.3, 2.0, -14.18), Vector2(0.8, 1.1),
		Vector3(0, 90, 0), "poster")
	var violao := C.Malha.new()
	violao.esfera(Vector3(-6.05, 0.36, -10.42), 0.3, Color(0.58, 0.38, 0.21),
		Vector3(0.78, 1.05, 0.34), 16, 10)
	violao.esfera(Vector3(-6.05, 0.62, -10.42), 0.21, Color(0.6, 0.4, 0.22),
		Vector3(0.82, 0.95, 0.36), 16, 10)
	violao.cilindro(Vector3(-5.99, 0.58, -10.42), 0.075, 0.075, 0.03,
		Color(0.12, 0.08, 0.05), 14, Basis(Vector3.BACK, PI * 0.5))
	violao.caixa(Vector3(-6.02, 0.94, -10.42), Vector3(0.07, 0.52, 0.045),
		Color(0.36, 0.24, 0.15), Basis(Vector3.BACK, 0.1))
	violao.caixa(Vector3(-5.97, 1.24, -10.42), Vector3(0.09, 0.16, 0.05),
		Color(0.3, 0.2, 0.13), Basis(Vector3.BACK, 0.28))
	violao.caixa(Vector3(-5.98, 0.3, -10.42), Vector3(0.03, 0.16, 0.02),
		Color(0.2, 0.14, 0.09))
	# 24h: violao decorativo duplicado removido da cena (o
	# inspecionavel ViolaoSala e o unico, no canto de leitura).
	var violao_mi: MeshInstance3D = violao.fechar("Violao",
		C.material_vertice("madeira", 0.7))
	violao_mi.set_meta("otim_isento", true)
	violao_mi.visible = false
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
	C.modelo_cc0(self, "armario", "AparadorSala", Vector3(-6.0, 0.02, -8.02),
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
	C.caixa(self, "RodapeOeste", Vector3(-6.32, 0.13, -11), Vector3(0.05, 0.14, 7.8), cor_rodape, false)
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
	_janela_lateral(Vector3(-6.34, 2.05, -13.1), 90.0)
	# --- Sanca do forro (so-antes, junto do forro) na sala/quarto.
	var sanca := Node3D.new()
	sanca.name = "SancaForro"
	_antes(sanca)
	add_child(sanca)
	var cor_sanca := Color(0.84, 0.8, 0.72)
	C.caixa(sanca, "SancaFrente", Vector3(-1.0, 2.94, -7.28), Vector3(10.7, 0.12, 0.14), cor_sanca, false)
	C.caixa(sanca, "SancaFundo", Vector3(-1.0, 2.94, -14.72), Vector3(10.7, 0.12, 0.14), cor_sanca, false)
	C.caixa(sanca, "SancaOeste", Vector3(-6.28, 2.94, -11), Vector3(0.14, 0.12, 7.6), cor_sanca, false)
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
	for pos_tom: Vector3 in [Vector3(-6.33, 0.35, -8.6), Vector3(4.33, 0.35, -12.2),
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
	for trecho: Array in [[-6.6, -0.75], [1.05, 6.6]]:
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
	guarda_roupa_antes.position = Vector3(-6.02, 0.0, -11.6)
	raiz.add_child(guarda_roupa_antes)
	_texturizar_movel(guarda_roupa_antes, "madeira")
	_colisao_antes("ColisaoGuardaRoupaAntes", Vector3(-6.02, 1.05, -11.6),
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
	Visual.decal(depois, "rachadura", Vector3(-6.33, 1.8, -12.6), Vector3(0, 90, 0), Vector2(2.0, 2.2), 0.75, 30.0)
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
	contato.append([Vector3(-6.0, 0.085, -11), Vector2(1.3, 7.8), 0.0])
	contato.append([Vector3(4.0, 0.085, -11), Vector2(1.3, 7.8), 0.0])
	# Sob os moveis da casa (ancora sofa/mesa/cama/geladeira no piso).
	contato.append([Vector3(-2.9, 0.085, -9.2), Vector2(2.7, 1.5), 0.0])
	# Casa (frente casa): movel encostado na parede ganha pe de
	# sombra — sem isso, na Media/Baixa (sem sombra omni) o
	# guarda-roupa/rack flutuavam sobre o piso claro.
	contato.append([Vector3(-6.0, 0.085, -11.6), Vector2(1.15, 1.95), 0.0])
	contato.append([Vector3(-2.7, 0.085, -7.9), Vector2(2.0, 0.85), 0.0])
	contato.append([Vector3(-6.0, 0.085, -8.02), Vector2(0.95, 1.45), 0.0])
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
		elif plano == "xy":
			pts.append(centro + Vector3(cos(ang) * raio, sin(ang) * raio, 0))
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
			[Vector3(-6.29, 0.085, -11), Vector3(0.012, 0.05, 7.8)],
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
	a.caixa(Vector3(-6.02, 2.28, -12.05), Vector3(0.55, 0.36, 0.7),
		Color(0.66, 0.52, 0.36), Basis(Vector3.UP, 0.04))
	a.caixa(Vector3(-6.02, 2.465, -12.05), Vector3(0.56, 0.012, 0.09),
		Color(0.78, 0.7, 0.55), Basis(Vector3.UP, 0.04))
	a.caixa(Vector3(-6.05, 2.24, -11.25), Vector3(0.48, 0.28, 0.55),
		Color(0.6, 0.47, 0.33), Basis(Vector3.UP, -0.07))
	a.caixa(Vector3(-3.98, 2.56, -12.02), Vector3(0.5, 0.18, 0.68),
		Color(0.42, 0.28, 0.18), Basis(Vector3.UP, 0.1))
	_vida_viga(a, [Vector3(-6.08, 2.65, -12.02), Vector3(-6.08, 2.73, -12.02),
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
		rot_fechada: float, sentido: float, cor: Color,
		angulo_abertura: float = 102.0) -> Node3D:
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
		"aberta": rot_fechada + sentido * deg_to_rad(angulo_abertura),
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
	_parede("AnexoOeste", Vector3(-6.5, 1.55, -16.7),
		Vector3(0.3, 3.1, 3.7), parede)
	_parede("AnexoSul", Vector3(-1.0, 1.55, -18.4),
		Vector3(11.3, 3.1, 0.3), parede)
	# 24h: vao de porta p/ garagem (z-15,9..-15,0) na faixa norte.
	_parede("AnexoLesteQuarto3", Vector3(4.5, 1.55, -17.225),
		Vector3(0.3, 3.1, 2.65), parede)
	_parede("AnexoLestePortaVerga", Vector3(4.5, 2.6, -15.45),
		Vector3(0.3, 1.0, 0.9), parede)
	# Painel fixo sul do vao largo, SEM colisao: com colisao, o
	# canto dele cunhava com o fundo e selava a passagem da
	# capsula p/ a garagem (QA fisica mediu; a folha e a metade
	# norte e e ela que bloqueia quando fechada).
	C.caixa(self, "AnexoLestePainelFixo", Vector3(4.5, 1.55, -15.6),
		Vector3(0.3, 3.1, 0.6), parede, false)
	_parede("GaragemLeste", Vector3(6.6, 1.55, -15.4),
		Vector3(0.3, 3.1, 6.3), parede)
	# Sul da garagem com vão do portão de enrolar (x4,9..6,3).
	_parede("GaragemSulE", Vector3(4.7, 1.55, -18.4),
		Vector3(0.4, 3.1, 0.3), parede)
	_parede("GaragemSulD", Vector3(6.45, 1.55, -18.4),
		Vector3(0.3, 3.1, 0.3), parede)
	_parede("GaragemSulVerga", Vector3(5.6, 2.75, -18.4),
		Vector3(1.4, 0.7, 0.3), parede)
	# 24h: norte da garagem virou a ala da escada (z-13,15..-7);
	# a divisoria garagem/hall com porta esta em _casa_grande_24h.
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
	C.caixa(self, "PisoQuarto2", Vector3(-3.7, 0.03, -16.7),
		Vector3(5.6, 0.07, 3.4), Color(0.62, 0.48, 0.34), true,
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
	s.caixa(Vector3(-3.7, 1.55, -18.235), Vector3(5.4, 3.1, 0.025),
		Color(0.62, 0.72, 0.6))
	s.caixa(Vector3(2.7, 1.55, -18.235), Vector3(3.4, 3.1, 0.025),
		Color(0.6, 0.68, 0.78))
	s.caixa(Vector3(-3.7, 0.45, -18.22), Vector3(5.4, 0.06, 0.02),
		Color(0.5, 0.62, 0.5))
	s.caixa(Vector3(2.7, 0.45, -18.22), Vector3(3.4, 0.06, 0.02),
		Color(0.48, 0.58, 0.7))

	# ---------- 9) Forro + telhado do anexo/garagem (antes) ------
	var forro_anexo: Node3D = C.caixa(self, "ForroAnexoAntes",
		Vector3(0.05, 3.04, -16.7), Vector3(13.3, 0.09, 3.6),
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
	telha_anexo.telhado_duas_aguas(Vector3(-1.0, 3.1, -16.7), 11.3, 3.7,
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
	# 24h: abre pro norte (pro sul, a folha tapava a porta do
	# quarto dos pais — QA fisica mediu o bloqueio).
	_porta_casa("PortaCorredorSul", Vector3(-0.9, 0, -15.0), 0.88,
		0.0, -1.0, Color(0.68, 0.64, 0.56))
	_porta_casa("PortaQuarto2", Vector3(-0.9, 0, -15.2), 0.88,
		PI * 0.5, 1.0, madeira)
	# 24h: dobradica norte, abre pra dentro do quarto 3 encostada
	# na parede norte (dobradica sul cruzava corredor ou quarto).
	_porta_casa("PortaQuarto3", Vector3(0.9, 0, -15.2), 0.88,
		PI * 0.5, -1.0, madeira)
	# 24h: dobradica no lado leste, abre pro corredor encostada
	# na divisoria leste (pra dentro ou dobradica oeste, a folha
	# cunhava com a pia e selava o banheiro — QA fisica mediu).
	_porta_casa("PortaBanheiroNovo", Vector3(0.44, 0, -17.1), 0.86,
		PI, 1.0, Color(0.72, 0.76, 0.74))
	# 24h: porta quarto3/cozinha->garagem na parede leste
	# (x=4,5, vao largo z-15,9..-14,2).
	# (Pela ala, a escada ocupa o vao — QA fisica mediu.)
	# Folha abre 168 graus encostada na parede leste da cozinha
	# (dobradica sul cunhava com fundo/estante — QA fisica).
	_porta_casa("PortaGaragem", Vector3(4.5, 0, -14.2), 1.1,
		PI * 0.5, 1.0, Color(0.45, 0.5, 0.52), 168.0)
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
	a.caixa(Vector3(-6.08, 1.05, -15.95), Vector3(0.58, 2.1, 1.55),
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
	_colisao_antes("ColisaoGuardaRoupa2", Vector3(-6.08, 1.05, -15.95),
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
	a.caixa(Vector3(2.35, 0.55, -15.35), Vector3(1.3, 1.1, 0.34),
		madeira_esc)
	for prateleira: int in 2:
		for i_livro: int in 7:
			a.caixa(Vector3(1.92 + float(i_livro) * 0.13,
				0.42 + float(prateleira) * 0.52, -15.29),
				Vector3(0.09, 0.34, 0.22),
				[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
				Color(0.35, 0.55, 0.4), Color(0.8, 0.65, 0.3)][
				(i_livro + prateleira) % 4])
	a.caixa(Vector3(2.35, 0.09, -16.6), Vector3(1.7, 0.03, 1.15),
		Color(0.42, 0.5, 0.62))
	_colisao_antes("ColisaoCama3", Vector3(3.87, 0.4, -17.2),
		Vector3(0.9, 0.8, 2.1))
	_colisao_antes("ColisaoEscrivaninha3", Vector3(1.5, 0.4, -17.85),
		Vector3(1.2, 0.8, 0.65))
	_colisao_antes("ColisaoEstante3", Vector3(2.3, 0.55, -15.35),
		Vector3(1.2, 1.1, 0.38))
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
	# 24h: colisao da pia recuada (a caixa cheia cunhava com o
	# batente oeste e selava a porta do banheiro p/ a capsula).
	_colisao_antes("ColisaoPiaBanheiro", Vector3(0.56, 0.45, -17.52),
		Vector3(0.44, 0.9, 0.44))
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
	carro_garagem.position = Vector3(5.8, 0.02, -16.6)
	carro_garagem.rotation_degrees = Vector3(0, 90, 0)
	carro_garagem.scale = Vector3.ONE * 0.82
	_antes(carro_garagem)
	add_child(carro_garagem)
	var carro_queimado: Node3D = C.modelo_carro(Color(0.62, 0.2, 0.18),
		true, 0.9, 77, true)
	carro_queimado.name = "CarroGaragemDepois"
	carro_queimado.position = Vector3(5.8, 0.02, -16.6)
	carro_queimado.rotation_degrees = Vector3(0, 93, 1.5)
	carro_queimado.scale = Vector3.ONE * 0.82
	_depois(carro_queimado)
	add_child(carro_queimado)
	# Prateleira de ferramentas, pneu reserva, galão, caixa, escada.
	a.caixa(Vector3(4.82, 0.9, -13.85), Vector3(0.34, 1.8, 0.95),
		Color(0.45, 0.48, 0.5))
	for i_prat_g: int in 3:
		a.caixa(Vector3(4.82, 0.45 + float(i_prat_g) * 0.55, -13.85),
			Vector3(0.38, 0.04, 0.99), madeira)
		a.caixa(Vector3(4.82, 0.62 + float(i_prat_g) * 0.55, -14.0),
			Vector3(0.26, 0.3, 0.34),
			[Color(0.7, 0.5, 0.3), Color(0.4, 0.55, 0.65),
			Color(0.75, 0.7, 0.6)][i_prat_g])
	# 24h: sem colisao propria — a caixa cheia selava a faixa
	# norte da garagem entre parede, carro e bancada (QA fisica);
	# a prateleira e rasa e encostada na parede oeste.
	a.cilindro(Vector3(6.25, 0.34, -13.75), 0.33, 0.33, 0.22,
		Color(0.08, 0.08, 0.09), 18, eixo_x)
	a.cilindro(Vector3(6.25, 0.34, -13.75), 0.16, 0.16, 0.24,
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
		a.viga(Vector3(6.3, 0.05, -14.15 + lado_esc * 0.2),
			Vector3(6.42, 2.3, -14.15 + lado_esc * 0.2),
			0.025, Color(0.75, 0.76, 0.78), 7)
	for i_degrau: int in 6:
		var ty: float = 0.35 + float(i_degrau) * 0.34
		a.viga(Vector3(6.3 + ty * 0.052, ty, -13.05),
			Vector3(6.3 + ty * 0.052, ty, -12.65),
			0.018, Color(0.7, 0.71, 0.73), 6)
	a.viga(Vector3(4.78, 0.05, -14.55), Vector3(4.7, 1.35, -14.48),
		0.016, madeira, 6)
	a.caixa(Vector3(4.79, 0.12, -14.56), Vector3(0.07, 0.24, 0.16),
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
	violao.position = Vector3(-5.55, -0.04, -10.35)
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
	_quadro_examinavel("QuadroPaisagemSala", Vector3(-6.32, 1.92, -9.85),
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
			retrato.position = Vector3(4.08, 0.86, -9.55)
			retrato.rotation_degrees = Vector3(-8, 28, 0)
			_antes(retrato)
		else:
			retrato.position = Vector3(3.95, 0.1, -9.35)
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
	s.caixa(Vector3(-6.28, 2.52, -14.52), Vector3(0.03, 0.09, 0.14),
		Color(0.9, 0.88, 0.78), Basis(Vector3.RIGHT, 0.5))
	s.caixa(Vector3(-6.28, 2.52, -13.84), Vector3(0.03, 0.09, 0.14),
		Color(0.9, 0.88, 0.78), Basis(Vector3.RIGHT, -0.5))
	a.caixa(Vector3(-6.26, 1.5, -13.82), Vector3(0.02, 0.22, 0.18),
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
	_janela_noite(a, d, Vector3(-6.3, 2.05, -13.1),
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

	# ---------- Escada: SAIU da sala (24h) -------------------------
	# A escada antiga (0,88m, colada na parede leste, degrau de
	# 0,20m) travava o 2o andar. A nova mora na ala leste
	# (hall proprio, 1,30m de largura, patamar no meio) e nasce
	# em _casa_grande_24h. A sala leste virou respiro/hall.

	# ---------- Paredes do 2º andar --------------------------------
	# Base quebrada nas duas eras (depois é o que resta); parte alta
	# só-antes. Frente com porta da sacada + janela ampla.
	for seg: Array in [
			[Vector3(-6.5, 3.55, -11), Vector3(0.3, 0.85, 8.0)],
			[Vector3(4.5, 3.55, -9.725), Vector3(0.3, 0.85, 5.45)],
			[Vector3(4.5, 3.55, -14.175), Vector3(0.3, 0.85, 1.65)],
			[Vector3(-1.0, 3.55, -15), Vector3(11.3, 0.85, 0.3)],
			[Vector3(-3.75, 3.55, -7), Vector3(5.5, 0.85, 0.3)],
			[Vector3(3.4, 3.55, -7), Vector3(2.2, 0.85, 0.3)]]:
		_parede("SegundoAndarBase", seg[0], seg[1], parede)
	var raiz_alto := Node3D.new()
	raiz_alto.name = "SegundoAndarAntes"
	_antes(raiz_alto)
	add_child(raiz_alto)
	for seg_alto: Array in [
			[Vector3(-6.5, 4.98, -11), Vector3(0.3, 2.05, 8.0)],
			[Vector3(4.5, 4.98, -9.725), Vector3(0.3, 2.05, 5.45)],
			[Vector3(4.5, 4.98, -14.175), Vector3(0.3, 2.05, 1.65)],
			[Vector3(4.5, 5.62, -12.9), Vector3(0.3, 0.76, 0.9)],
			[Vector3(-1.0, 4.98, -15), Vector3(11.3, 2.05, 0.3)],
			# Frente: esquerda da porta, entre porta/janela, direita.
			[Vector3(-3.75, 4.98, -7), Vector3(5.5, 2.05, 0.3)],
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
		Vector3(-1.0, 5.98, -11), Vector3(11.2, 0.09, 8.2),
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
	_janela_noite(a, d, Vector3(-6.34, 4.85, -11),
		Basis(Vector3.UP, PI * 0.5), 1.1, 1.05, Color(0.58, 0.52, 0.46))
	_janela_noite(a, d, Vector3(4.34, 4.85, -13.2),
		Basis(Vector3.UP, -PI * 0.5), 1.1, 1.05, Color(0.58, 0.52, 0.46))
	_janela_noite(a, d, Vector3(-2.2, 4.85, -14.84), Basis.IDENTITY,
		1.1, 1.05, Color(0.55, 0.6, 0.55))

	# ---------- Sacada frontal --------------------------------------
	C.caixa(self, "LajeSacada", Vector3(-2.05, 3.06, -6.42),
		Vector3(8.9, 0.14, 1.16), Color(0.66, 0.62, 0.56), true,
		Vector3.ZERO, 0.85, 0.0, 0.0, 0.0, "concreto")
	for pilar_x: float in [-6.3, -3.45, 2.25]:
		C.caixa(self, "PilarSacada", Vector3(pilar_x, 1.5, -5.98),
			Vector3(0.24, 3.0, 0.24), parede, true, Vector3.ZERO,
			0.94, 0.0, 0.0, 0.0, "tinta")
	# Grade da sacada (antes) + corrimão de madeira.
	for i_grade_s: int in 37:
		var gx_s: float = -6.4 + float(i_grade_s) * 0.24
		a.viga(Vector3(gx_s, 3.16, -5.92), Vector3(gx_s, 4.08, -5.92),
			0.013, Color(0.22, 0.23, 0.25), 5)
	_vida_viga(a, [Vector3(-6.45, 4.12, -5.92), Vector3(2.35, 4.12, -5.92)],
		0.035, madeira, 7)
	for lado_sac: float in [-6.45, 2.35]:
		for i_grade_l: int in 4:
			var gz_s: float = -6.85 + float(i_grade_l) * 0.3
			a.viga(Vector3(lado_sac, 3.16, gz_s),
				Vector3(lado_sac, 4.08, gz_s), 0.013,
				Color(0.22, 0.23, 0.25), 5)
		_vida_viga(a, [Vector3(lado_sac, 4.12, -6.95),
			Vector3(lado_sac, 4.12, -5.92)], 0.035, madeira, 7)
	# Colisão invisível? Não: grade com colisão fina nas duas eras
	# (depois resta a mureta quebrada, ninguém cai da laje).
	_colisao_antes("ColisaoGradeSacada", Vector3(-2.05, 3.65, -5.92),
		Vector3(8.9, 1.05, 0.1))
	s.caixa(Vector3(-2.05, 3.32, -5.92), Vector3(8.9, 0.38, 0.12),
		Color(0.78, 0.72, 0.63))
	var corpo_mureta := StaticBody3D.new()
	corpo_mureta.name = "ColisaoMuretaSacada"
	corpo_mureta.position = Vector3(-2.05, 3.5, -5.92)
	var forma_mureta := BoxShape3D.new()
	forma_mureta.size = Vector3(8.9, 0.75, 0.12)
	var cs_mureta := CollisionShape3D.new()
	cs_mureta.shape = forma_mureta
	corpo_mureta.add_child(cs_mureta)
	add_child(corpo_mureta)
	# Porta da sacada que abre + tapete e cadeiras de varanda.
	# 24h: abre pra dentro do estar (pra sacada, a folha tapava
	# a passagem oeste da sacada estreita — QA fisica mediu).
	_porta_casa("PortaSacada", Vector3(-0.98, 3.13, -7.0), 0.86,
		0.0, 1.0, madeira)
	a.caixa(Vector3(-2.6, 3.16, -6.45), Vector3(4.6, 0.03, 0.85),
		Color(0.52, 0.44, 0.38))
	for cadeira_x: float in [-5.4, -2.5, 1.55]:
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
	a.caixa(Vector3(-5.7, 3.42, -12.6), Vector3(0.8, 0.55, 0.8),
		Color(0.55, 0.42, 0.34), Basis(Vector3.UP, 0.5))
	a.caixa(Vector3(-5.85, 3.8, -12.85), Vector3(0.8, 0.6, 0.2),
		Color(0.5, 0.38, 0.31), Basis(Vector3.UP, 0.5))
	a.cilindro(Vector3(-6.05, 3.16, -11.7), 0.15, 0.18, 0.05,
		Color(0.3, 0.28, 0.27), 14)
	a.cilindro(Vector3(-6.05, 3.9, -11.7), 0.016, 0.016, 1.45,
		Color(0.45, 0.4, 0.34), 8)
	a.cilindro(Vector3(-6.05, 4.72, -11.7), 0.16, 0.22, 0.28,
		Color(1.0, 0.86, 0.64), 16, Basis.IDENTITY, false)
	_luz_omni(Vector3(-6.0, 4.6, -11.65), Color(1.0, 0.8, 0.55),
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
	a.caixa(Vector3(-5.9, 3.42, -14.4), Vector3(0.65, 0.55, 0.65),
		Color(0.66, 0.52, 0.36), Basis(Vector3.UP, 0.12))
	a.caixa(Vector3(-5.85, 3.92, -14.42), Vector3(0.55, 0.45, 0.55),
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
	if velocidade < 0.0:
		moto.rotation_degrees = Vector3(0, 180, 0)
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
		pos + Vector3(0.6 * signf(velocidade), 0.82, 0),
		Vector3(signf(velocidade), -0.1, 0),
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
	_colisao_antes("Colisao500PlantaSala", Vector3(-6.02, 0.55, -10.95),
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
	var vitrola := _no500("VitrolaSala", Vector3(-6.0, 1.18, -8.02))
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
	var rede := _no500("RedeSala", Vector3(-5.2, 1.05, -5.55))  # 24h: rede na varanda, fora da circulacao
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
	var planta := _no500("PlantaSala500", Vector3(-6.02, 0, -10.95))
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
	a.quad_gradiente(Vector3(-6.32, 0.85, -12.75),
		Vector3(-6.32, 0.85, -11.85), Vector3(-6.32, 1.55, -11.85),
		Vector3(-6.32, 1.55, -12.75), Color(0.98, 0.85, 0.62),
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
	a.caixa_chanfrada(Vector3(-4.8, 0.42, -15.5),
		Vector3(1.25, 0.16, 0.42), Color(0.58, 0.66, 0.58), 0.05)
	for px_banco: float in [-5.32, -4.28]:
		a.caixa(Vector3(px_banco, 0.18, -15.5),
			Vector3(0.09, 0.36, 0.36), madeira_esc)
	t.cortina(Vector3(-1.08, 1.35, -16.55), 0.44, 1.05,
		Color(0.72, 0.62, 0.55), Basis(Vector3.UP, PI * 0.5), 6)
	for lado_ch2: float in [-1.0, 1.0]:
		t.caixa_chanfrada(Vector3(-3.35 + lado_ch2 * 0.13, 0.1, -16.55),
			Vector3(0.1, 0.03, 0.27), Color(0.72, 0.5, 0.42), 0.014,
			Basis(Vector3.UP, lado_ch2 * 0.12))
	_colisao_antes("Colisao500BancoPais", Vector3(-4.8, 0.3, -15.5),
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
	# ---------- 394) Passadeira/balizadores: escada nova (24h) ----
	# A passadeira antiga seguia a escada colada na parede; a nova
	# (ala leste) tem passadeira e balizadores em _casa_grande_24h.
	# ---------- 395) Escrivaninha do 2º andar junto à janela ------
	# 24h: escrivaninha encostada na parede leste do estar, LONGE
	# da janela ampla (antes tapava a chegada do cafe).
	var mesa2 := _no500("EscrivaninhaSuperior500",
		Vector3(3.85, 3.13, -9.6))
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
		Vector3(3.85, 3.55, -9.6), Vector3(1.3, 0.85, 0.6))


func _casa_500_garagem_quintal(a: C.Malha, s: C.Malha, d: C.Malha,
		t: C.Malha, madeira: Color, madeira_esc: Color,
		metal: Color, eixo_z: Basis, eixo_x: Basis) -> void:
	# ---------- 396) Suporte de bicicleta, bomba e capacete -------
	a.viga(Vector3(4.72, 0.05, -14.9), Vector3(4.72, 1.15, -14.9),
		0.025, metal, 7)
	a.viga(Vector3(4.72, 1.15, -14.9), Vector3(4.95, 1.15, -14.9),
		0.02, metal, 6)
	a.cilindro(Vector3(4.78, 0.35, -14.58), 0.035, 0.045, 0.7,
		Color(0.75, 0.35, 0.28), 12)
	a.tubo_curvo([Vector3(4.78, 0.68, -14.58),
		Vector3(4.9, 0.5, -14.7), Vector3(4.85, 0.18, -14.62)],
		0.009, Color(0.15, 0.15, 0.16), 5, 10)
	a.esfera(Vector3(4.92, 1.28, -14.9), 0.14,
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
		if mi.mesh == null \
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
			# Onda 16: nao_fundir do ancestral manda aqui tambem
			# (esta passada fundia prop encenavel marcado, e o
			# no animado esvaziava e era podado depois). So
			# nao_fundir: otim_isento sozinho segue fundindo
			# aqui como antes (medido: respeitar os dois custava
			# +39 draws de malha de era ja fundida).
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or (ancestral.has_meta("nao_fundir") \
						and bool(ancestral.get_meta("nao_fundir"))):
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
	C.modelo_cc0(self, "tambor", "TamborBeco", Vector3(5.95, 0.02, -3.55),  # 24h: quintal (beco virou ala da escada)
		Vector3(0, 30, 0), Vector3.ONE,
		{"cor": meio, "colisao": Vector3(0.6, 0.9, 0.6),
		"fallback_tam": Vector3(0.63, 0.93, 0.64),
		"fallback_cor": Color(0.25, 0.38, 0.55)})
	C.modelo_cc0(self, "tambor", "TamborDeitado", Vector3(5.85, 0.33, -4.65),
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
		Vector3(4.95, 0.1, -17.95), Vector3(90, 0, 20), Vector3.ONE,  # 24h: garagem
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


# ================================================================
# CASA GRANDE 24h (Frente B): planta nova espaçosa, escada na ala
# leste, 2º andar caprichado, texturas CC0 e curadoria dos 10
# inspecionáveis. Âncoras do roteiro INTACTAS (sofá -2,9/-9,2,
# mesa 3,1/-13,4, spawn 0/-11, janela ampla 1,4/4,7/-7): a casa
# cresceu em volta delas — oeste x-6,5, ala leste x4,5..6,5.
# Planta térreo: sala ampla oeste (estar TV + canto de leitura),
# hall/escada leste, cozinha SE, quarto Marley SW, corredor sul,
# quarto dos pais SW-fundo, banheiro, quarto 3 SE-fundo, garagem
# leste-fundo, quintal da frente largo + varanda/sacada.
# 2º andar: estar superior norte (janela ampla/sacada), leitura
# oeste, escritório leste, quarto superior sul, chegada da escada
# SE. Noite azul (casa do Joel): azul das janelas + práticos
# quentes curtos, sem banho quente genérico.
# ================================================================
var _mat_cc0_cache: Dictionary = {}


## Material PBR com textura fotográfica CC0 (Poly Haven, ver
## docs/atualizacoes-24h-casa.md): difusa + normal OpenGL +
## rugosidade, 512px, tint por cor. Sem import (load null) cai
## no material procedural equivalente — nunca quebra a cena.
var _tex_cc0_cache: Dictionary = {}


## Textura CC0: JPG importado se existir; senao decodifica o
## .jpg.b64.txt (snapshot de publicacao so aceita texto — o JPG
## binario nao viaja, o base64 sim). Null = fallback procedural.
func _textura_cc0(base: String) -> Texture2D:
	if _tex_cc0_cache.has(base):
		return _tex_cc0_cache[base]
	var tex: Texture2D = load(
		"res://assets/texturas_cc0/%s.jpg" % base) as Texture2D
	if tex == null:
		var caminho: String = \
			"res://assets/texturas_cc0/%s.jpg.b64.txt" % base
		if FileAccess.file_exists(caminho):
			var b64: String = FileAccess.get_file_as_string(caminho) \
				.replace("\n", "").replace("\r", "")
			var bytes: PackedByteArray = \
				Marshalls.base64_to_raw(b64)
			var img := Image.new()
			if img.load_jpg_from_buffer(bytes) == OK:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	_tex_cc0_cache[base] = tex
	return tex


func _material_cc0(nome: String, cor: Color, escala_uv: Vector2,
		forca_normal: float = 0.35) -> StandardMaterial3D:
	var chave: String = "%s|%s|%s" % [nome, cor.to_html(), str(escala_uv)]
	if _mat_cc0_cache.has(chave):
		return _mat_cc0_cache[chave]
	var diff: Texture2D = _textura_cc0(nome + "_diff")
	if diff == null:
		var reserva: StandardMaterial3D = Visual.material_superficie(
			"tinta", cor, escala_uv.x)
		_mat_cc0_cache[chave] = reserva
		return reserva
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = diff
	m.normal_enabled = true
	m.normal_texture = _textura_cc0(nome + "_nor")
	m.normal_scale = forca_normal
	m.roughness = 0.92
	m.roughness_texture = _textura_cc0(nome + "_rough")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.texture_filter = \
		BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(escala_uv.x, escala_uv.y, 1.0)
	_mat_cc0_cache[chave] = m
	return m


## Caixa com material CC0 + colisão opcional (mesma convenção do
## construtor: raiz Node3D com MeshInstance3D + CollisionShape3D).
func _caixa_cc0(pai: Node, nome: String, pos: Vector3, tam: Vector3,
		mat: Material, colisao: bool = true,
		rot_graus: Vector3 = Vector3.ZERO) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = nome
	raiz.set_meta("rotulo", nome)
	raiz.position = pos
	raiz.rotation_degrees = rot_graus
	pai.add_child(raiz)
	var mi := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tam
	mi.mesh = malha
	mi.material_override = mat
	raiz.add_child(mi)
	if colisao:
		var corpo := StaticBody3D.new()
		corpo.name = nome + "Colisao"
		var cs := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = tam
		cs.shape = forma
		corpo.add_child(cs)
		raiz.add_child(corpo)
	return raiz


## Rampa de colisão invisível sobre um lance de escada: a cápsula
## desliza suave pelos focinhos dos degraus (35°) em vez de cunhar
## no espelho — subida/descida sem tranco, pé rente ao degrau.
func _rampa_colisao(nome: String, x: float, largura: float,
		z1: float, y1: float, z2: float, y2: float) -> void:
	var dz: float = z1 - z2
	var dy: float = y2 - y1
	var comprimento: float = sqrt(dz * dz + dy * dy)
	var angulo: float = atan2(dy, dz)
	var normal := Vector3(0, cos(angulo), -sin(angulo))
	var centro := Vector3(x, (y1 + y2) * 0.5, (z1 + z2) * 0.5) \
		+ normal * (0.015 - 0.05)
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.position = centro
	corpo.rotation_degrees = Vector3(rad_to_deg(angulo), 0, 0)
	var cs := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(largura, 0.1, comprimento)
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)


func _casa_grande_24h() -> void:
	var parede := Color(0.84, 0.78, 0.68)
	var parede_int := Color(0.88, 0.83, 0.75)
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var mat_parede: Material = _material_cc0("parede_plaster",
		Color(0.92, 0.87, 0.78), Vector2(2.6, 1.4), 0.22)
	var mat_parede_int: Material = _material_cc0("parede_plaster",
		Color(0.96, 0.92, 0.85), Vector2(2.6, 1.4), 0.16)
	var mat_piso: Material = _material_cc0("piso_laminado",
		Color(0.94, 0.9, 0.86), Vector2(5.0, 4.0), 0.3)
	var mat_madeira: Material = _material_cc0("madeira_mesa",
		Color(0.9, 0.82, 0.74), Vector2(1.4, 1.4), 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois

	# ---------- Textura CC0 nas superfícies grandes existentes ---
	# Paredes/pisos/laje ganham plaster/laminado fotográfico; o
	# material é compartilhado (cache) p/ a fusão continuar barata.
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if rotulo.begins_with("CasaParede") or rotulo.begins_with("CasaFundo") \
				or rotulo.begins_with("CasaFrente") \
				or rotulo.begins_with("Anexo") \
				or rotulo.begins_with("Garagem") \
				or rotulo.begins_with("SegundoAndar"):
			mi.material_override = mat_parede
		elif rotulo.begins_with("Divisoria") \
				or rotulo.begins_with("Banheiro"):
			mi.material_override = mat_parede_int
		elif rotulo in ["PisoCasa", "PisoQuarto2", "PisoQuarto3",
				"LajeSegundoAndar"]:
			mi.material_override = mat_piso

	# ---------- Ala leste: hall + escada (x4,5..6,5, z-13,15..-7)
	# Piso do hall (laminado CC0) rente ao piso da sala (topo 0,065).
	_caixa_cc0(self, "PisoHallEscada", Vector3(5.5, 0.03, -10.05),
		Vector3(2.0, 0.07, 6.2), mat_piso)
	# Parede leste da ala, dois andares, com janelas azuis (antes).
	_caixa_cc0(self, "AlaEscadaLeste", Vector3(6.5, 3.05, -10.05),
		Vector3(0.3, 6.1, 6.2), mat_parede)
	# Frente da ala (z=-7) com vão de janela; depois, buraco.
	_caixa_cc0(self, "AlaEscadaFrenteE", Vector3(4.85, 3.05, -7),
		Vector3(0.7, 6.1, 0.3), mat_parede)
	_caixa_cc0(self, "AlaEscadaFrenteD", Vector3(6.15, 3.05, -7),
		Vector3(0.7, 6.1, 0.3), mat_parede)
	_caixa_cc0(self, "AlaEscadaFrenteBaixo", Vector3(5.5, 0.55, -7),
		Vector3(0.6, 1.1, 0.3), mat_parede)
	_caixa_cc0(self, "AlaEscadaFrenteVerga", Vector3(5.5, 4.05, -7),
		Vector3(0.6, 4.1, 0.3), mat_parede)
	# Divisória ala/garagem (z=-13,55) fechada: o acesso à
	# garagem é pelo quarto 3 (PortaGaragem em x=4,5).
	_caixa_cc0(self, "AlaEscadaSul", Vector3(5.5, 1.55, -13.55),
		Vector3(2.0, 3.1, 0.3), mat_parede)
	# Forro da ala (antes) + telha por cima; depois, aberto/ruína.
	var forro_ala: Node3D = C.caixa(self, "ForroAlaEscadaAntes",
		Vector3(5.5, 6.02, -10.05), Vector3(2.3, 0.09, 6.5),
		Color(0.86, 0.83, 0.77), false)
	_antes(forro_ala)
	var telha_ala := C.Malha.new()
	telha_ala.telhado_duas_aguas(Vector3(5.5, 6.06, -10.05), 2.5, 6.6,
		0.55, Color(0.58, 0.32, 0.21), Color(0.68, 0.4, 0.27), 0.5)
	var telha_ala_mi: MeshInstance3D = telha_ala.fechar(
		"TelhadoAlaEscadaAntes", C.material_vertice("telha", 0.92))
	telha_ala_mi.set_meta("otim_isento", true)
	_antes(telha_ala_mi)
	add_child(telha_ala_mi)
	# Janelas da ala: frente (rua) + leste alta (azul da noite).
	_janela_noite(a, d, Vector3(5.5, 1.6, -7.02), Basis.IDENTITY,
		0.6, 1.0, Color(0.55, 0.6, 0.52))
	_janela_noite(a, d, Vector3(6.34, 4.6, -9.6),
		Basis(Vector3.UP, -PI * 0.5), 1.1, 1.2, Color(0.5, 0.56, 0.62))
	_janela_noite(a, d, Vector3(6.34, 2.1, -11.8),
		Basis(Vector3.UP, -PI * 0.5), 0.8, 0.9, Color(0.55, 0.6, 0.52))

	# ---------- Escada nova: larga, longe da parede, com patamar --
	# 18 espelhos de 0,170m (step-up do player aguenta 0,36),
	# piso de 0,24m, largura 1,30m centrada em x=5,52 (folga de
	# ~0,22m p/ cada parede + corrimão). Sobe da sala (z=-7,60)
	# pro fundo; patamar de 0,95m no meio (y=1,60); chega no 2º
	# andar em z=-13,2 e sai pelo vão oeste (x=4,5) pro estar.
	# Bolso de entrada de 0,9m entre a parede da frente e o
	# primeiro degrau: a cápsula (0,68m) entra, vira e sobe.
	var esc_x: float = 5.52
	var esc_larg: float = 1.3
	var piso_y: float = 0.065
	var espelho: float = (3.13 - piso_y) / 18.0
	var degrau_z: float = -8.05
	for lance: int in 2:
		for i: int in 9:
			var topo: float = piso_y + float(lance * 9 + i + 1) * espelho
			var centro_z: float = degrau_z - 0.12 - float(i) * 0.24
			# Bloco sólido (espelho fechado): colisão exata do
			# volume, sem fresta p/ cápsula cunhar.
			_caixa_cc0(self, "DegrauEscadaNova",
				Vector3(esc_x, topo * 0.5, centro_z),
				Vector3(esc_larg, topo, 0.25), mat_madeira)
			# Passadeira de tecido + balizador quente a cada 3.
			s.caixa(Vector3(esc_x, topo + 0.008, centro_z),
				Vector3(0.72, 0.016, 0.22), Color(0.5, 0.34, 0.3))
			if i % 3 == 1:
				a.caixa(Vector3(esc_x - esc_larg * 0.5 - 0.04,
					topo + 0.14, centro_z), Vector3(0.03, 0.09, 0.14),
					Color(1.0, 0.82, 0.55))
		degrau_z -= 9.0 * 0.24
		if lance == 0:
			# Patamar (descanso de verdade, dá p/ parar e virar).
			var patamar_topo: float = piso_y + 9.0 * espelho
			_caixa_cc0(self, "PatamarEscadaNova",
				Vector3(esc_x, patamar_topo * 0.5, degrau_z - 0.475),
				Vector3(esc_larg + 0.34, patamar_topo, 0.96),
				mat_madeira)
			s.caixa(Vector3(esc_x, patamar_topo + 0.008, degrau_z - 0.475),
				Vector3(0.9, 0.016, 0.8), Color(0.5, 0.34, 0.3))
			degrau_z -= 0.95
	# Rampas de colisão dos dois lances (deslize suave, QA sobe
	# e desce sem cunhar no espelho do segundo lance).
	_rampa_colisao("RampaEscadaNova1", esc_x, esc_larg - 0.16,
		-7.81, piso_y, -10.02, piso_y + 9.0 * espelho + 0.02)
	_rampa_colisao("RampaEscadaNova2", esc_x, esc_larg - 0.16,
		-10.915, piso_y + 9.0 * espelho,
		-13.36, piso_y + 19.0 * espelho + 0.03)
	# Corrimão de madeira dos dois lados + balaústres (antes);
	# depois, um trecho caído no hall.
	for lado: float in [-1.0, 1.0]:
		var cx: float = esc_x + lado * (esc_larg * 0.5 + 0.05)
		_vida_viga(a, [Vector3(cx, 1.0, -7.9),
			Vector3(cx, 2.55, -10.3), Vector3(cx, 2.55, -11.25),
			Vector3(cx, 4.08, -13.3)], 0.032, madeira, 7)
		for i_bal: int in 12:
			var bz: float = -8.15 - float(i_bal) * 0.44
			var by: float = 0.35 + float(i_bal) * 0.235
			if bz < -10.2 and bz > -11.35:
				by = 1.6
			a.viga(Vector3(cx, by, bz), Vector3(cx, by + 0.82, bz),
				0.015, madeira_esc, 6)
		a.cilindro(Vector3(cx, 0.55, -7.88), 0.05, 0.06, 1.1,
			madeira_esc, 10)
		a.esfera(Vector3(cx, 1.14, -7.88), 0.065, madeira,
			Vector3.ONE, 12, 9)
	d.viga(Vector3(4.95, 0.12, -8.3), Vector3(5.3, 0.12, -10.2),
		0.03, Color(0.42, 0.34, 0.26), 6)
	# Guarda-corpo da chegada no 2º andar (vão oeste da ala):
	# mureta + grade só onde não é a saída (sul do vão).
	a.caixa(Vector3(4.62, 3.55, -13.42), Vector3(0.08, 0.85, 0.26),
		Color(0.82, 0.78, 0.7))
	# Luz do hall: azul da janela leste + prático quente no patamar.
	_luz_omni(Vector3(5.9, 3.4, -10.4), Color(0.45, 0.62, 0.95),
		0.5, 5.0, 1.6, 1, "LuzAzulHallEscada")
	_luz_omni(Vector3(5.0, 2.6, -10.8), Color(1.0, 0.82, 0.58),
		0.45, 3.6, 1.7, 1, "LuzPatamarEscada")
	a.cilindro(Vector3(4.72, 2.62, -10.8), 0.05, 0.09, 0.14,
		Color(1.0, 0.87, 0.64), 12)
	# Console do hall (sala leste) sob o retrato da família.
	a.caixa(Vector3(4.08, 0.78, -9.55), Vector3(0.42, 0.05, 1.1),
		madeira)
	for pz_cons: float in [-10.0, -9.1]:
		a.caixa(Vector3(4.08, 0.39, pz_cons), Vector3(0.36, 0.78, 0.06),
			madeira_esc)
	_colisao_antes("ColisaoConsoleHall", Vector3(4.08, 0.42, -9.55),
		Vector3(0.44, 0.84, 1.14))
	# Tapete do hall + cabideiro com chapéu (respiro, sem poluir).
	s.caixa(Vector3(3.4, 0.075, -8.6), Vector3(1.7, 0.025, 1.15),
		Color(0.42, 0.36, 0.4))
	a.cilindro(Vector3(4.15, 0.9, -10.75), 0.035, 0.045, 1.8,
		madeira_esc, 8)
	a.cilindro(Vector3(4.15, 1.86, -10.75), 0.17, 0.18, 0.03,
		Color(0.72, 0.6, 0.42), 14)
	a.cilindro(Vector3(4.15, 1.93, -10.75), 0.1, 0.11, 0.12,
		Color(0.68, 0.56, 0.4), 12)
	_colisao_antes("ColisaoCabideiroHall", Vector3(4.15, 0.9, -10.75),
		Vector3(0.24, 1.8, 0.24))

	# ---------- Sala oeste: canto de leitura espaçoso --------------
	# Poltrona + mesinha + abajur + tapete redondo; violão
	# inspecionável ao lado, quadro na parede, planta no canto.
	s.cilindro(Vector3(-5.25, 0.075, -9.55), 1.05, 1.05, 0.025,
		Color(0.46, 0.38, 0.36), 24)
	a.caixa(Vector3(-5.35, 0.42, -9.55), Vector3(0.82, 0.5, 0.85),
		Color(0.5, 0.4, 0.32), Basis(Vector3.UP, -0.5))
	a.caixa(Vector3(-5.62, 0.78, -9.82), Vector3(0.82, 0.62, 0.2),
		Color(0.46, 0.36, 0.29), Basis(Vector3.UP, -0.5))
	a.esfera(Vector3(-5.3, 0.68, -9.5), 0.2, Color(0.72, 0.52, 0.38),
		Vector3(1.0, 0.8, 0.6), 12, 8)
	_colisao_antes("ColisaoPoltronaLeitura", Vector3(-5.35, 0.45, -9.55),
		Vector3(0.95, 0.9, 0.95))
	a.cilindro(Vector3(-4.55, 0.55, -10.25), 0.26, 0.26, 0.04,
		madeira, 16)
	a.cilindro(Vector3(-4.55, 0.27, -10.25), 0.03, 0.045, 0.52,
		madeira_esc, 8)
	a.livro(Vector3(-4.55, 0.6, -10.25), Vector3(0.26, 0.045, 0.19),
		Color(0.35, 0.5, 0.62), Basis(Vector3.UP, 0.4)
		* Basis(Vector3.RIGHT, PI * 0.5))
	a.cilindro(Vector3(-6.05, 0.16, -9.0), 0.14, 0.17, 0.05,
		Color(0.3, 0.28, 0.27), 12)
	a.cilindro(Vector3(-6.05, 0.9, -9.0), 0.015, 0.015, 1.45,
		Color(0.45, 0.4, 0.34), 8)
	a.cilindro(Vector3(-6.05, 1.68, -9.0), 0.15, 0.21, 0.27,
		Color(1.0, 0.86, 0.64), 14, Basis.IDENTITY, false)
	_luz_omni(Vector3(-6.0, 1.6, -9.0), Color(1.0, 0.8, 0.55),
		0.5, 3.6, 1.7, 1, "LuzLeituraSala")
	# Janela oeste da sala (azul) + feixe frio no canto de leitura.
	_janela_noite(a, d, Vector3(-6.34, 1.95, -8.3),
		Basis(Vector3.UP, PI * 0.5), 1.15, 1.15, Color(0.52, 0.58, 0.5))
	_luz_omni(Vector3(-5.9, 1.95, -8.3), Color(0.45, 0.62, 0.95),
		0.4, 4.2, 1.6, 1, "LuzAzulSalaOeste")
	# Depois: poltrona tombada e entulho no canto (ruína coerente).
	d.caixa(Vector3(-5.3, 0.35, -9.6), Vector3(0.82, 0.5, 0.85),
		Color(0.4, 0.36, 0.33), Basis(Vector3.UP, 0.7)
		* Basis(Vector3.BACK, 0.5))

	# ---------- Quartos com respiro (oeste) -----------------------
	# Quarto Marley: tapete grande + banco aos pés da cama longe
	# da rota da porta; quarto dos pais: poltrona oeste + tapete.
	s.caixa(Vector3(-4.6, 0.075, -13.6), Vector3(2.6, 0.025, 2.2),
		Color(0.4, 0.44, 0.52))
	a.caixa(Vector3(-5.75, 0.42, -14.35), Vector3(0.75, 0.5, 0.8),
		Color(0.48, 0.42, 0.36), Basis(Vector3.UP, 0.6))
	a.caixa(Vector3(-6.0, 0.76, -14.6), Vector3(0.75, 0.6, 0.18),
		Color(0.44, 0.38, 0.32), Basis(Vector3.UP, 0.6))
	_colisao_antes("ColisaoPoltronaPais", Vector3(-5.75, 0.45, -14.35),
		Vector3(0.9, 0.9, 0.9))
	s.caixa(Vector3(-4.9, 0.075, -16.9), Vector3(2.8, 0.025, 2.3),
		Color(0.44, 0.5, 0.44))
	_luz_omni(Vector3(-5.6, 1.9, -16.6), Color(0.45, 0.62, 0.95),
		0.35, 4.0, 1.6, 1, "LuzAzulQuartoPaisOeste")
	_janela_noite(a, d, Vector3(-6.34, 1.95, -16.7),
		Basis(Vector3.UP, PI * 0.5), 1.1, 1.1, Color(0.55, 0.62, 0.52))

	# ---------- 2º ANDAR caprichado --------------------------------
	# Quarto superior sul (z-15..-12,55, x-6,5..0,4): divisória
	# com vão de porta largo (x-0,5..0,4), cama de casal, criado,
	# guarda-roupa, tapete, janela sul azul + abajur prático.
	_caixa_cc0(self, "DivisoriaQuartoSuperior",
		Vector3(-3.55, 4.55, -12.55), Vector3(5.9, 2.85, 0.18),
		mat_parede_int)
	_caixa_cc0(self, "DivisoriaQuartoSuperiorVerga",
		Vector3(-0.05, 5.62, -12.55), Vector3(0.9, 0.76, 0.18),
		mat_parede_int)
	_caixa_cc0(self, "DivisoriaQuartoSuperiorLeste",
		Vector3(0.4, 4.55, -13.78), Vector3(0.18, 2.85, 2.45),
		mat_parede_int)
	# Cama de casal encostada no fundo, cabeceira sul.
	a.caixa(Vector3(-3.4, 3.42, -14.05), Vector3(1.6, 0.34, 1.75),
		madeira_esc)
	a.caixa(Vector3(-3.4, 3.66, -14.05), Vector3(1.52, 0.2, 1.68),
		Color(0.82, 0.84, 0.88))
	a.caixa(Vector3(-3.4, 3.72, -13.72), Vector3(1.54, 0.1, 1.05),
		Color(0.42, 0.52, 0.66))
	a.caixa(Vector3(-3.4, 4.05, -14.88), Vector3(1.64, 0.95, 0.1),
		madeira)
	for lado_trav: float in [-1.0, 1.0]:
		a.esfera(Vector3(-3.4 + lado_trav * 0.4, 3.8, -14.62), 0.26,
			Color(0.92, 0.9, 0.86), Vector3(1.15, 0.42, 0.75), 12, 8)
	_colisao_antes("ColisaoCamaSuperior", Vector3(-3.4, 3.55, -14.05),
		Vector3(1.66, 0.85, 1.85))
	a.caixa(Vector3(-2.25, 3.42, -14.62), Vector3(0.5, 0.55, 0.42),
		madeira)
	a.cilindro(Vector3(-2.25, 3.82, -14.62), 0.03, 0.045, 0.24,
		Color(0.4, 0.36, 0.3), 8)
	a.cilindro(Vector3(-2.25, 4.02, -14.62), 0.1, 0.14, 0.17,
		Color(1.0, 0.86, 0.64), 12, Basis.IDENTITY, false)
	_luz_omni(Vector3(-2.25, 4.05, -14.55), Color(1.0, 0.8, 0.55),
		0.5, 3.4, 1.7, 1, "LuzAbajurQuartoSuperior")
	_colisao_antes("ColisaoCriadoSuperior", Vector3(-2.25, 3.42, -14.62),
		Vector3(0.54, 0.6, 0.46))
	# Guarda-roupa oeste + tapete + espelho.
	a.caixa(Vector3(-6.05, 4.18, -13.6), Vector3(0.62, 2.1, 1.7),
		madeira)
	a.caixa(Vector3(-5.72, 4.18, -13.6), Vector3(0.03, 1.9, 0.04),
		madeira_esc)
	_colisao_antes("ColisaoGuardaSuperior", Vector3(-6.05, 4.18, -13.6),
		Vector3(0.68, 2.1, 1.76))
	s.caixa(Vector3(-3.4, 3.145, -13.3), Vector3(2.7, 0.025, 1.9),
		Color(0.48, 0.4, 0.44))
	a.caixa(Vector3(-1.15, 4.35, -14.8), Vector3(0.62, 1.5, 0.05),
		Color(0.66, 0.76, 0.84))
	a.caixa(Vector3(-1.15, 5.13, -14.8), Vector3(0.68, 0.06, 0.07),
		madeira_esc)
	_janela_noite(a, d, Vector3(-5.2, 4.85, -14.84), Basis.IDENTITY,
		1.15, 1.1, Color(0.52, 0.58, 0.54))
	_luz_omni(Vector3(-5.2, 4.85, -14.2), Color(0.45, 0.62, 0.95),
		0.4, 4.2, 1.6, 1, "LuzAzulQuartoSuperior")
	# Estar superior: tapete grande sob o sofá, banco sob a janela
	# ampla (sentar vendo a Farolândia), planta e quadro oeste.
	s.caixa(Vector3(-1.6, 3.145, -8.9), Vector3(3.6, 0.025, 2.5),
		Color(0.44, 0.38, 0.42))
	a.caixa(Vector3(1.4, 3.38, -7.55), Vector3(1.9, 0.12, 0.45),
		madeira)
	for px_banco_j: float in [0.6, 2.2]:
		a.caixa(Vector3(px_banco_j, 3.25, -7.55), Vector3(0.09, 0.24, 0.4),
			madeira_esc)
	a.esfera(Vector3(0.85, 3.52, -7.55), 0.19, Color(0.72, 0.52, 0.38),
		Vector3(1.2, 0.45, 0.8), 12, 8)
	_colisao_antes("ColisaoBancoJanela", Vector3(1.4, 3.32, -7.55),
		Vector3(1.94, 0.42, 0.5))
	a.cilindro(Vector3(-6.0, 3.38, -7.6), 0.24, 0.18, 0.5,
		Color(0.62, 0.38, 0.28), 14)
	a.esfera(Vector3(-6.0, 4.05, -7.6), 0.42, Color(0.24, 0.46, 0.28),
		Vector3(1.0, 1.15, 1.0), 14, 10)
	_colisao_antes("ColisaoPlantaSuperior", Vector3(-6.0, 3.5, -7.6),
		Vector3(0.55, 0.8, 0.55))
	# Vista: feixe azul reforçado da janela ampla + lua no vidro.
	_luz_omni(Vector3(1.4, 4.7, -8.15), Color(0.45, 0.62, 0.95),
		0.55, 5.2, 1.55, 1, "LuzAzulJanelaAmpla")
	# Sacada: rede de descanso oeste + vasos (respiro, vista).
	for i_fio_s: int in 7:
		var fz_s: float = -0.36 + float(i_fio_s) * 0.12
		a.tubo_curvo([Vector3(-6.25, 4.15, -6.45 + fz_s * 0.3),
			Vector3(-5.5, 3.72, -6.45 + fz_s),
			Vector3(-4.75, 4.15, -6.45 + fz_s * 0.3)],
			0.011, Color(0.82, 0.74, 0.6), 5, 12)
	for vaso_x: float in [-3.9, 2.0]:
		a.cilindro(Vector3(vaso_x, 3.32, -6.15), 0.17, 0.13, 0.36,
			Color(0.62, 0.38, 0.28), 12)
		a.esfera(Vector3(vaso_x, 3.68, -6.15), 0.24,
			Color(0.26, 0.48, 0.3), Vector3.ONE, 12, 9)
	# Depois no 2º andar: cama quebrada e divisória rachada.
	d.caixa(Vector3(-3.4, 3.4, -14.05), Vector3(1.55, 0.4, 1.7),
		Color(0.42, 0.4, 0.38), Basis(Vector3.UP, 0.12)
		* Basis(Vector3.BACK, 0.08))

	# ---------- Quintal da frente largo + fundo do lote -----------
	# Fecha o fundo do lote (z=-18,55) atrás do anexo/garagem,
	# com portão de serviço leste; quintal da frente ganha banco
	# e caminho largo até a varanda (sem poluir a rota).
	_caixa_cc0(self, "MuroFundoLote", Vector3(-1.0, 1.1, -18.55),
		Vector3(11.3, 2.2, 0.3), mat_parede)
	_caixa_cc0(self, "MuroFundoLoteGaragem", Vector3(5.55, 1.1, -18.55),
		Vector3(2.1, 2.2, 0.3), mat_parede)
	s.caixa(Vector3(-1.08, 0.075, -4.9), Vector3(1.9, 0.03, 4.1),
		Color(0.6, 0.57, 0.52))
	a.caixa(Vector3(-5.6, 0.48, -3.6), Vector3(1.7, 0.09, 0.45),
		madeira)
	a.caixa(Vector3(-5.6, 0.82, -3.82), Vector3(1.7, 0.55, 0.07),
		madeira)
	for px_banco_q: float in [-6.3, -4.9]:
		a.caixa(Vector3(px_banco_q, 0.24, -3.6), Vector3(0.09, 0.48, 0.4),
			madeira_esc)
	_colisao_antes("ColisaoBancoQuintal", Vector3(-5.6, 0.45, -3.65),
		Vector3(1.76, 0.9, 0.55))
	_luz_omni(Vector3(-5.6, 2.2, -4.6), Color(0.5, 0.66, 0.98),
		0.35, 4.5, 1.6, 1, "LuzAzulQuintal")

	# Fecha as malhas da camada por era (1 draw por era).
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaGrande24hAntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaGrande24hAntes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 55.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaGrande24hSempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.visibility_range_end = 55.0
	mi_s.visibility_range_end_margin = 6.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaGrande24hDepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaGrande24hDepois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 55.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)


## Curadoria 24h: só 10 inspecionáveis bem feitos, um por cômodo.
## Todo o resto sai do grupo (prompt some) mas continua como
## decoração quando não polui; portas abrem por proximidade e
## nunca foram "examinar". Lista: violão (sala), retrato (hall),
## cuco (cozinha), caderno (quarto Marley), caixinha (pais),
## mural (quarto 3), bancada (garagem), papagaio (varanda),
## janela ampla (2º andar), xícara (sacada).
func _curadoria_inspecionaveis_24h() -> void:
	var manter: Array[String] = [
		"ViolaoSala", "FotoFamiliaPortaRetratoAntes",
		"RelogioCucoCozinha", "CadernoDesenho500", "PortaJoias500",
		"MuralCortica500", "BancadaGaragem500", "PapagaioVaranda",
		"JanelaAmplaSegundoAndar", "XicaraCafeSacada",
	]
	for no: Node in get_tree().get_nodes_in_group("inspecionaveis_casa"):
		if String(no.name) not in manter:
			no.remove_from_group("inspecionaveis_casa")
			if no.has_meta("texto_exame"):
				no.remove_meta("texto_exame")


# ================================================================
# ONDA 2 CASA/2º ANDAR/RUA 24h: aprofunda a casa grande sem
# mexer nas âncoras do roteiro nem nos 10 inspecionáveis.
# 2º andar caprichado (escritório/leitura/quarto superior),
# sacada com colisões laterais e vista composta (janelas acesas
# do norte, lua, farol longe), rua viva animada (bola quicando
# entre as crianças, rabo do cachorro, moto contrária, poça de
# farol sob os veículos), texturas CC0 novas em mais superfícies
# (docs/atualizacoes-24h-casa2.md) e física auditada no QA.
# Detalhe miúdo em malhas fundidas por era; luzes novas curtas,
# sem sombra, azul da noite + práticos quentes pontuais.
# ================================================================
var _onda2: Dictionary = {}


func _casa_rua_24h_onda2() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes (janelas/lua/luzinhas)

	# ---------- Texturas CC0 em mais superfícies ------------------
	# Rótulo -> [textura, tint, repetições/m, força do normal].
	# UV escala pela dimensão real da caixa (BoxMesh 0..1/face);
	# material em cache por escala, fusão continua barata. O
	# _chao_planar roda depois e ignora material sem triplanar.
	var superficies: Dictionary = {
		"AsfaltoJosino": ["asfalto_rua", Color(0.82, 0.86, 0.94), 0.32, 0.3],
		"AsfaltoMurilo": ["asfalto_rua", Color(0.82, 0.86, 0.94), 0.32, 0.3],
		"AvCaculaBarreto": ["asfalto_rua", Color(0.8, 0.84, 0.92), 0.32, 0.3],
		"AvAdelNunes": ["asfalto_rua", Color(0.8, 0.84, 0.92), 0.32, 0.3],
		"AvJoseTomaz": ["asfalto_rua", Color(0.8, 0.84, 0.92), 0.32, 0.3],
		"SarjetaSul": ["asfalto_rua", Color(0.5, 0.54, 0.62), 0.4, 0.25],
		"SarjetaNorte": ["asfalto_rua", Color(0.5, 0.54, 0.62), 0.4, 0.25],
		"CalcadaSul": ["concreto_calcada", Color(1.0, 0.98, 0.94), 0.45, 0.3],
		"CalcadaNorte": ["concreto_calcada", Color(0.97, 0.95, 0.91), 0.45, 0.3],
		"MeioFioSul": ["concreto_calcada", Color(1.0, 1.0, 0.98), 0.6, 0.2],
		"MeioFioNorte": ["concreto_calcada", Color(1.0, 1.0, 0.98), 0.6, 0.2],
		"LajeSacada": ["concreto_calcada", Color(0.95, 0.93, 0.9), 0.5, 0.3],
		"PisoGaragem": ["concreto_calcada", Color(0.72, 0.74, 0.78), 0.5, 0.35],
		"PisoCorredorSul": ["azulejo_interior", Color(0.96, 0.94, 0.88), 0.7, 0.2],
		"PisoBanheiro": ["azulejo_interior", Color(0.72, 0.9, 0.98), 0.8, 0.2],
		"AzulejoBanheiroSul": ["azulejo_interior", Color(0.78, 0.94, 1.0), 0.8, 0.2],
		"AzulejoBanheiroOeste": ["azulejo_interior", Color(0.74, 0.9, 0.98), 0.8, 0.2],
		"AzulejoCozinha": ["azulejo_interior", Color(0.92, 1.0, 0.94), 0.8, 0.2],
		"PilarSacada": ["parede_plaster", Color(0.94, 0.89, 0.8), 0.5, 0.18],
		"MuroSulOeste": ["parede_plaster", Color(0.88, 0.82, 0.72), 0.4, 0.22],
		"MuroSulMeio": ["parede_plaster", Color(0.88, 0.82, 0.72), 0.4, 0.22],
		"MuroSulLeste": ["parede_plaster", Color(0.88, 0.82, 0.72), 0.4, 0.22],
	}
	var aplicadas: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if not superficies.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var cfg: Array = superficies[rotulo]
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		var dims: Array = [tam.x, tam.y, tam.z]
		dims.sort()
		var rep: float = float(cfg[2])
		var escala := Vector2(
			maxf(float(dims[2]) * rep, 0.4),
			maxf(float(dims[1]) * rep, 0.4))
		mi.material_override = _material_cc0(String(cfg[0]),
			cfg[1] as Color, escala, float(cfg[3]))
		aplicadas += 1
	_onda2["superficies_cc0"] = aplicadas

	# ---------- 2º ANDAR: escritório leste caprichado -------------
	# Escrivaninha existente em (3,85/3,13/-9,6); cadeira com
	# colisão, luminária acesa, prateleira, mapa e tapete.
	s.caixa(Vector3(3.55, 3.145, -9.6), Vector3(1.7, 0.025, 1.5),
		Color(0.4, 0.46, 0.52))
	a.caixa(Vector3(3.3, 3.58, -9.6), Vector3(0.52, 0.07, 0.5),
		Color(0.3, 0.34, 0.4))
	a.caixa(Vector3(3.06, 3.95, -9.6), Vector3(0.07, 0.72, 0.5),
		Color(0.27, 0.31, 0.37))
	a.cilindro(Vector3(3.3, 3.38, -9.6), 0.03, 0.03, 0.36, metal, 8)
	for pe_cad: Vector3 in [Vector3(3.12, 3.2, -9.8),
			Vector3(3.12, 3.2, -9.4), Vector3(3.48, 3.2, -9.8),
			Vector3(3.48, 3.2, -9.4)]:
		a.viga(Vector3(3.3, 3.24, -9.6), pe_cad, 0.018, metal, 6)
	_colisao_antes("ColisaoCadeiraEscritorio",
		Vector3(3.3, 3.55, -9.6), Vector3(0.58, 0.9, 0.56))
	# Luminária de mesa articulada acesa (prático quente curto).
	a.cilindro(Vector3(4.28, 3.9, -9.82), 0.07, 0.09, 0.04,
		Color(0.25, 0.26, 0.28), 12)
	a.viga(Vector3(4.28, 3.92, -9.82), Vector3(4.12, 4.28, -9.78),
		0.014, metal, 6)
	a.cilindro(Vector3(4.06, 4.3, -9.76), 0.05, 0.09, 0.13,
		Color(1.0, 0.86, 0.62), 12,
		Basis(Vector3.BACK, 0.7), false)
	_luz_omni(Vector3(4.0, 4.25, -9.7), Color(1.0, 0.8, 0.55),
		0.45, 3.2, 1.7, 1, "LuzLuminariaEscritorio")
	# Prateleira na parede leste com livros e caixa de arquivo.
	a.caixa(Vector3(4.28, 4.85, -9.6), Vector3(0.3, 0.045, 1.5),
		madeira)
	for i_liv_e: int in 7:
		a.caixa(Vector3(4.28, 5.05, -10.15 + float(i_liv_e) * 0.13),
			Vector3(0.2, 0.36, 0.09),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.35, 0.55, 0.4), Color(0.8, 0.65, 0.3)][i_liv_e % 4])
	a.caixa(Vector3(4.28, 5.02, -8.98), Vector3(0.26, 0.3, 0.34),
		Color(0.66, 0.56, 0.42))
	# Mapa emoldurado na parede leste (vista de quem sobe).
	a.caixa(Vector3(4.33, 4.7, -11.3), Vector3(0.04, 0.95, 1.35),
		madeira_esc)
	a.caixa(Vector3(4.3, 4.7, -11.3), Vector3(0.03, 0.85, 1.25),
		Color(0.78, 0.8, 0.72))
	a.caixa(Vector3(4.28, 4.55, -11.55), Vector3(0.02, 0.3, 0.55),
		Color(0.45, 0.62, 0.72))
	a.caixa(Vector3(4.28, 4.88, -11.05), Vector3(0.02, 0.22, 0.4),
		Color(0.55, 0.68, 0.48))
	# Lixeira com papel amassado ao lado da mesa.
	a.cilindro(Vector3(3.95, 3.3, -8.75), 0.15, 0.12, 0.34, metal, 12)
	a.esfera(Vector3(3.78, 3.18, -8.55), 0.055,
		Color(0.9, 0.89, 0.85), Vector3.ONE, 9, 7)
	_colisao_antes("ColisaoLixeiraEscritorio",
		Vector3(3.95, 3.3, -8.75), Vector3(0.32, 0.36, 0.32))

	# ---------- 2º ANDAR: leitura oeste com física ----------------
	# Poltrona superior existia sem colisão (atravessava); agora
	# bloqueia, com mesinha, manta e livro ao lado.
	_colisao_antes("ColisaoPoltronaSuperior",
		Vector3(-5.7, 3.55, -12.6), Vector3(0.95, 0.9, 0.95))
	a.caixa(Vector3(-5.55, 3.78, -12.45), Vector3(0.55, 0.05, 0.5),
		Color(0.68, 0.42, 0.34), Basis(Vector3.UP, 0.5))
	a.cilindro(Vector3(-4.85, 3.62, -12.15), 0.24, 0.24, 0.04,
		madeira, 16)
	a.cilindro(Vector3(-4.85, 3.38, -12.15), 0.028, 0.04, 0.46,
		madeira_esc, 8)
	a.livro(Vector3(-4.85, 3.67, -12.15), Vector3(0.24, 0.04, 0.17),
		Color(0.55, 0.35, 0.3),
		Basis(Vector3.UP, -0.4) * Basis(Vector3.RIGHT, PI * 0.5))
	_colisao_antes("ColisaoMesinhaLeituraSuperior",
		Vector3(-4.85, 3.4, -12.15), Vector3(0.5, 0.55, 0.5))
	# Estar: quadro grande na divisória + relógio de parede.
	a.caixa(Vector3(-2.6, 4.75, -12.42), Vector3(1.5, 0.95, 0.05),
		madeira_esc)
	a.caixa(Vector3(-2.6, 4.75, -12.39), Vector3(1.38, 0.83, 0.03),
		Color(0.5, 0.62, 0.72))
	a.esfera(Vector3(-3.05, 4.95, -12.36), 0.13,
		Color(0.95, 0.85, 0.6), Vector3(1, 1, 0.25), 12, 9)
	a.caixa(Vector3(-2.6, 4.42, -12.36), Vector3(1.38, 0.2, 0.02),
		Color(0.36, 0.5, 0.42))
	a.cilindro(Vector3(0.9, 5.05, -12.42), 0.21, 0.21, 0.045,
		Color(0.92, 0.9, 0.85), 20, Basis(Vector3.RIGHT, PI * 0.5))
	a.viga(Vector3(0.9, 5.05, -12.38), Vector3(0.9, 5.19, -12.38),
		0.012, Color(0.2, 0.2, 0.22), 5)
	a.viga(Vector3(0.9, 5.05, -12.38), Vector3(1.02, 4.98, -12.38),
		0.012, Color(0.2, 0.2, 0.22), 5)
	# Rodapé do estar superior (acabamento, sem poluir a rota).
	for rodape: Array in [
			[Vector3(-6.32, 3.2, -9.8), Vector3(0.05, 0.14, 5.4)],
			[Vector3(4.32, 3.2, -9.8), Vector3(0.05, 0.14, 5.4)],
			[Vector3(-3.0, 3.2, -12.42), Vector3(6.6, 0.14, 0.05)]]:
		a.caixa(rodape[0], rodape[1], Color(0.8, 0.76, 0.68))
	# Chegada da escada: tapete, quadro e colisão da mureta sul.
	s.caixa(Vector3(3.6, 3.145, -12.9), Vector3(1.6, 0.025, 1.1),
		Color(0.5, 0.4, 0.38))
	a.caixa(Vector3(4.33, 4.65, -12.15), Vector3(0.04, 0.8, 0.62),
		madeira_esc)
	a.caixa(Vector3(4.3, 4.65, -12.15), Vector3(0.03, 0.7, 0.52),
		Color(0.72, 0.6, 0.48))
	_colisao_antes("ColisaoMuretaChegadaEscada",
		Vector3(4.62, 3.55, -13.42), Vector3(0.12, 0.9, 0.3))

	# ---------- Quarto superior: cortina, criado, banco -----------
	for i_prega_q: int in 6:
		a.caixa(Vector3(-5.72 + float(i_prega_q) * 0.21, 4.82, -14.72),
			Vector3(0.13, 1.35, 0.05),
			Color(0.58, 0.52, 0.6).darkened(0.05 * float(i_prega_q % 2)))
	a.viga(Vector3(-5.9, 5.55, -14.7), Vector3(-4.5, 5.55, -14.7),
		0.016, metal, 6)
	# Criado do outro lado da cama com livro e copo d'água.
	a.caixa(Vector3(-4.55, 3.42, -14.62), Vector3(0.5, 0.55, 0.42),
		madeira)
	a.livro(Vector3(-4.55, 3.73, -14.62), Vector3(0.26, 0.04, 0.19),
		Color(0.35, 0.5, 0.62),
		Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI * 0.5))
	a.cilindro(Vector3(-4.38, 3.76, -14.5), 0.035, 0.03, 0.1,
		Color(0.75, 0.85, 0.92), 12)
	_colisao_antes("ColisaoCriadoSuperiorOeste",
		Vector3(-4.55, 3.42, -14.62), Vector3(0.54, 0.6, 0.46))
	# Banco pé de cama com roupa dobrada (longe da porta).
	a.caixa(Vector3(-3.4, 3.42, -12.98), Vector3(1.3, 0.09, 0.38),
		madeira)
	for px_banco_q: float in [-3.95, -2.85]:
		a.caixa(Vector3(px_banco_q, 3.27, -12.98),
			Vector3(0.08, 0.26, 0.34), madeira_esc)
	a.caixa(Vector3(-3.75, 3.53, -12.98), Vector3(0.45, 0.13, 0.32),
		Color(0.72, 0.76, 0.8))
	a.caixa(Vector3(-3.05, 3.52, -12.98), Vector3(0.4, 0.11, 0.3),
		Color(0.8, 0.68, 0.55))
	_colisao_antes("ColisaoBancoPeCamaSuperior",
		Vector3(-3.4, 3.38, -12.98), Vector3(1.36, 0.5, 0.44))
	# Puxadores do guarda-roupa superior.
	for pz_pux: float in [-13.85, -13.35]:
		a.viga(Vector3(-5.7, 4.05, pz_pux), Vector3(-5.7, 4.35, pz_pux),
			0.014, metal, 6)

	# ---------- SACADA: física lateral + deck + jardineiras -------
	# Grade lateral existia só visual: dava para cair pelo lado.
	_colisao_antes("ColisaoGradeSacadaOeste",
		Vector3(-6.45, 3.65, -6.42), Vector3(0.1, 1.05, 1.1))
	_colisao_antes("ColisaoGradeSacadaLeste",
		Vector3(2.35, 3.65, -6.42), Vector3(0.1, 1.05, 1.1))
	for cadeira_x: float in [-5.4, -2.5, 1.55]:
		_colisao_antes("ColisaoCadeiraSacada",
			Vector3(cadeira_x, 3.55, -6.6), Vector3(0.56, 0.85, 0.56))
	_colisao_antes("ColisaoMesinhaSacada",
		Vector3(0.55, 3.42, -6.5), Vector3(0.62, 0.6, 0.62))
	for vaso_x: float in [-3.9, 2.0]:
		_colisao_antes("ColisaoVasoSacada",
			Vector3(vaso_x, 3.45, -6.15), Vector3(0.42, 0.65, 0.42))
	# Deck de madeira CC0 sobre a laje (placas, sem colisão nova:
	# topo 3,145 = piso do estar, sem degrau na porta).
	var mat_deck: Material = _material_cc0("madeira_mesa",
		Color(1.0, 0.95, 0.88), Vector2(2.2, 0.8), 0.25)
	for i_deck: int in 5:
		_caixa_cc0(self, "DeckSacada",
			Vector3(-5.6 + float(i_deck) * 1.78, 3.13, -6.42),
			Vector3(1.72, 0.03, 1.05), mat_deck, false)
	# Jardineiras na grade com flores (cor na vista de fora/dentro).
	for jard_x: float in [-4.6, -1.2, 1.9]:
		a.caixa(Vector3(jard_x, 3.98, -5.82), Vector3(0.85, 0.2, 0.24),
			Color(0.62, 0.38, 0.28))
		for i_flor: int in 5:
			var fx: float = jard_x - 0.32 + float(i_flor) * 0.16
			a.esfera(Vector3(fx, 4.16, -5.82), 0.085,
				Color(0.26, 0.48, 0.3), Vector3.ONE, 9, 7)
			a.esfera(Vector3(fx + 0.04, 4.24, -5.8), 0.04,
				[Color(0.85, 0.45, 0.5), Color(0.9, 0.7, 0.35),
				Color(0.8, 0.5, 0.75)][i_flor % 3],
				Vector3.ONE, 8, 6)
	# Cordão de luzinhas da sacada (emissivo, respira no update).
	for i_luz_s: int in 13:
		var tt_s: float = float(i_luz_s) / 12.0
		var pos_luz_s := Vector3(lerpf(-6.2, 2.1, tt_s),
			4.32 - 0.16 * sin(tt_s * PI * 3.0), -5.95)
		e.esfera(pos_luz_s, 0.032, Color(1.0, 0.84, 0.55),
			Vector3.ONE, 8, 6)
		if i_luz_s < 12:
			var tt2_s: float = float(i_luz_s + 1) / 12.0
			a.viga(pos_luz_s + Vector3(0, 0.03, 0),
				Vector3(lerpf(-6.2, 2.1, tt2_s),
				4.35 - 0.16 * sin(tt2_s * PI * 3.0), -5.95),
				0.006, Color(0.2, 0.2, 0.22), 4)
	_luz_omni(Vector3(-2.0, 4.25, -6.3), Color(1.0, 0.82, 0.55),
		0.4, 4.2, 1.7, 1, "LuzCordaoSacada")

	# ---------- VISTA da janela/sacada: norte aceso + lua ---------
	# Janelas acesas dos prédios do norte (antes): quente, fria e
	# TV azul — a Farolândia viva que o café observa. Fachada em
	# z=14,95; placas emissivas rente a ela, sem colisão.
	var rng_vista := RandomNumberGenerator.new()
	rng_vista.seed = 2407
	var janelas_acesas: int = 0
	for i_predio: int in 6:
		var px_predio: float = -18.0 + float(i_predio) * 11.0
		for andar_v: int in 2:
			for j_v: int in 4:
				if rng_vista.randf() < 0.45:
					continue
				var cor_jan: Color = [Color(1.0, 0.8, 0.52),
					Color(0.85, 0.9, 1.0), Color(0.55, 0.72, 1.0),
					Color(1.0, 0.72, 0.45)][rng_vista.randi() % 4]
				e.caixa(Vector3(px_predio - 3.3 + float(j_v) * 2.2,
					2.6 + float(andar_v) * 2.3, 14.9),
					Vector3(1.05, 1.15, 0.05), cor_jan)
				janelas_acesas += 1
		# Caixa d'água e antena no telhado (silhueta sergipana).
		s.cilindro(Vector3(px_predio - 3.2, 8.6, 18.0), 0.85, 0.85,
			1.1, Color(0.45, 0.47, 0.5), 14)
		s.viga(Vector3(px_predio + 3.4, 8.1, 18.2),
			Vector3(px_predio + 3.4, 10.6, 18.2), 0.03, metal, 5)
		s.viga(Vector3(px_predio + 2.9, 10.2, 18.2),
			Vector3(px_predio + 3.9, 10.2, 18.2), 0.018, metal, 4)
	_onda2["janelas_acesas_norte"] = janelas_acesas
	# Lua cheia longe a nordeste + estrelas (só antes, emissivo).
	e.esfera(Vector3(42, 36, 58), 2.1, Color(0.94, 0.96, 1.0),
		Vector3(1, 1, 0.35), 20, 14)
	for i_estrela: int in 70:
		var ang_e: float = rng_vista.randf_range(-0.9, 1.1)
		var alt_e: float = rng_vista.randf_range(18.0, 52.0)
		e.esfera(Vector3(sin(ang_e) * 95.0, alt_e,
			cos(ang_e) * 95.0), rng_vista.randf_range(0.09, 0.2),
			Color(0.9, 0.93, 1.0), Vector3.ONE, 6, 5)
	# Azul da rua em frente à casa (poste norte, curto).
	_luz_omni(Vector3(2.0, 5.2, 10.6), Color(0.62, 0.74, 1.0),
		0.55, 10.0, 1.5, 1, "LuzAzulPosteRua")

	# ---------- RUA VIVA animada ----------------------------------
	# Bola quicando entre as crianças (refs p/ o update).
	var bola: Node = find_child("BolaCriancas", true, false)
	if bola is Node3D:
		_onda2["bola"] = bola
	# Rabo do cachorro de passeio (pivô novo, balança no update).
	var cao_passeio: Node = find_child("CachorroPasseio", true, false)
	if cao_passeio is Node3D:
		_onda2["cao_passeio"] = cao_passeio
		var rabo := Node3D.new()
		rabo.name = "RaboCaoPasseio"
		rabo.position = Vector3(0, 0.42, -0.3)
		(cao_passeio as Node3D).add_child(rabo)
		C.cilindro(rabo, "RaboCao", Vector3(0, 0.1, -0.09),
			0.022, 0.03, 0.26, Color(0.68, 0.51, 0.35), false,
			Vector3(48, 0, 0), 8)
		_onda2["rabo_cao_passeio"] = rabo
	# Moto no sentido contrário (faixa norte) + casal na calçada.
	_moto_rua(Vector3(-14, 0.02, 7.5), -8.5)
	_vizinho(true, {"identidade": "vizinha_sacola", "altura": 1.62,
		"feminino": true, "pele": Color(0.66, 0.48, 0.36),
		"camisa": Color(0.75, 0.55, 0.65),
		"calca": Color(0.4, 0.42, 0.55),
		"cabelo": Color(0.16, 0.11, 0.08), "estilo_cabelo": "cacheado",
		"idade": 0.35}, Vector3(-16.0, 0.12, 11.0), 90.0, "passeando",
		[Vector3(18.0, 0.12, 11.0), Vector3(-16.0, 0.12, 11.0)],
		1.05, true)
	# Amarelinha de giz na calçada sul (brincadeira das crianças).
	for i_am: int in 5:
		var az: float = -0.55 + float(i_am) * 0.42
		var largura_am: float = 0.42 if i_am % 2 == 0 else 0.84
		a.caixa(Vector3(-3.4, 0.135, az), Vector3(largura_am, 0.012, 0.05),
			Color(0.92, 0.9, 0.82))
		a.caixa(Vector3(-3.4 - largura_am * 0.5, 0.135, az + 0.21),
			Vector3(0.05, 0.012, 0.42), Color(0.92, 0.9, 0.82))
		a.caixa(Vector3(-3.4 + largura_am * 0.5, 0.135, az + 0.21),
			Vector3(0.05, 0.012, 0.42), Color(0.92, 0.9, 0.82))
	# Poça de luz do farol sob cada veículo em movimento.
	var mat_poca := StandardMaterial3D.new()
	mat_poca.albedo_color = Color(1.0, 0.92, 0.72, 0.16)
	mat_poca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_poca.no_depth_test = false
	for veiculo: Dictionary in _trafego_rua:
		var no_v := veiculo["no"] as Node3D
		if no_v == null:
			continue
		var poca := MeshInstance3D.new()
		poca.name = "PocaFarolVeiculo"
		var plano := PlaneMesh.new()
		plano.size = Vector2(5.2, 2.0)
		poca.mesh = plano
		poca.material_override = mat_poca
		poca.position = Vector3(3.4, 0.045, 0)
		poca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no_v.add_child(poca)

	# ---------- QUINTAL da frente: caminho, canteiro, física ------
	# Placas de concreto CC0 do portão (x0,15) à varanda.
	var mat_placa: Material = _material_cc0("concreto_calcada",
		Color(1.0, 0.98, 0.94), Vector2(0.8, 0.8), 0.3)
	for i_placa: int in 6:
		var tt_p: float = float(i_placa) / 5.0
		_caixa_cc0(self, "PlacaCaminhoQuintal",
			Vector3(lerpf(0.15, -1.05, tt_p), 0.085,
			lerpf(-3.35, -6.55, tt_p)),
			Vector3(0.95, 0.05, 0.62), mat_placa, false,
			Vector3(0, 10.0, 0))
	# Canteiro de flores junto ao muro oeste do quintal.
	s.caixa(Vector3(-6.05, 0.16, -4.9), Vector3(0.55, 0.32, 2.6),
		Color(0.4, 0.3, 0.22))
	for i_flor_q: int in 9:
		var fz_q: float = -6.0 + float(i_flor_q) * 0.28
		a.esfera(Vector3(-6.05, 0.48, fz_q), 0.14,
			Color(0.25, 0.47, 0.29), Vector3.ONE, 9, 7)
		a.esfera(Vector3(-6.0, 0.58, fz_q + 0.06), 0.055,
			[Color(0.86, 0.42, 0.48), Color(0.92, 0.72, 0.34),
			Color(0.82, 0.55, 0.78)][i_flor_q % 3], Vector3.ONE, 8, 6)
	_colisao_antes("ColisaoCanteiroQuintal",
		Vector3(-6.05, 0.3, -4.9), Vector3(0.6, 0.6, 2.65))
	# Mangueira enrolada + torneira na parede da frente.
	for i_volta: int in 3:
		_vida_anel(a, Vector3(2.9, 1.05, -6.8),
			0.3 - float(i_volta) * 0.045,
			Color(0.3, 0.52, 0.38), "xy", 0.028)
	a.cilindro(Vector3(2.45, 0.55, -6.82), 0.035, 0.035, 0.22,
		metal, 8, Basis(Vector3.RIGHT, PI * 0.5))
	a.cilindro(Vector3(2.45, 0.66, -6.82), 0.07, 0.07, 0.04,
		Color(0.75, 0.3, 0.26), 10)
	# Colisões do que já existia sem física no quintal.
	_colisao_antes("ColisaoMesaPlasticaQuintal",
		Vector3(0.9, 0.45, -4.2), Vector3(1.15, 0.9, 1.15))
	_colisao_antes("ColisaoHortaQuintal",
		Vector3(2.35, 0.3, -3.55), Vector3(1.55, 0.6, 0.68))
	_colisao_antes("ColisaoCasinhaCachorro",
		Vector3(3.35, 0.4, -3.7), Vector3(0.95, 0.8, 0.95))

	# ---------- GARAGEM: painel, pneu, óleo, portão, luz ----------
	# Painel de ferramentas na parede leste (longe da faixa norte
	# de passagem: z-17,6..-16,2, sobre o carro encostado).
	a.caixa(Vector3(6.42, 1.75, -16.9), Vector3(0.05, 1.1, 1.5),
		Color(0.55, 0.42, 0.3))
	for i_ferr: int in 6:
		var fz_f: float = -17.5 + float(i_ferr) * 0.24
		a.caixa(Vector3(6.37, 1.8, fz_f), Vector3(0.04, 0.42, 0.07),
			[Color(0.75, 0.3, 0.26), Color(0.6, 0.62, 0.65),
			Color(0.35, 0.5, 0.7)][i_ferr % 3])
		a.cilindro(Vector3(6.37, 1.52, fz_f), 0.035, 0.035, 0.16,
			madeira_esc, 8)
	# Prateleira alta com caixas/latas (acima da cabeça, sem
	# colisão: não sela a faixa de passagem).
	a.caixa(Vector3(6.25, 2.45, -14.6), Vector3(0.45, 0.05, 1.7),
		madeira)
	for i_caixa_g: int in 3:
		a.caixa(Vector3(6.25, 2.68, -15.15 + float(i_caixa_g) * 0.55),
			Vector3(0.4, 0.42, 0.48),
			Color(0.66, 0.55, 0.4).darkened(0.07 * float(i_caixa_g)))
	# Pneu encostado na parede sul com colisão + mancha de óleo.
	a.cilindro(Vector3(4.85, 0.34, -18.05), 0.34, 0.34, 0.22,
		Color(0.09, 0.09, 0.1), 18, Basis(Vector3.RIGHT, PI * 0.5))
	a.cilindro(Vector3(4.85, 0.34, -18.05), 0.17, 0.17, 0.24,
		Color(0.5, 0.51, 0.53), 14, Basis(Vector3.RIGHT, PI * 0.5))
	_colisao_antes("ColisaoPneuGaragem",
		Vector3(4.85, 0.36, -18.05), Vector3(0.72, 0.72, 0.3))
	s.cilindro(Vector3(5.7, 0.075, -16.4), 0.55, 0.62, 0.015,
		Color(0.07, 0.07, 0.08), 18)
	# Portão de enrolar (sul): ripas horizontais por dentro.
	for i_ripa: int in 7:
		s.caixa(Vector3(5.6, 0.28 + float(i_ripa) * 0.3, -18.32),
			Vector3(1.38, 0.24, 0.05),
			Color(0.55, 0.57, 0.6).darkened(0.04 * float(i_ripa % 2)))
	s.caixa(Vector3(5.6, 0.16, -18.3), Vector3(0.5, 0.07, 0.07),
		metal)
	# Extintor na parede + luz fria curta do teto da garagem.
	a.cilindro(Vector3(4.72, 1.15, -13.85), 0.075, 0.075, 0.42,
		Color(0.8, 0.22, 0.18), 12)
	a.cilindro(Vector3(4.72, 1.42, -13.85), 0.025, 0.025, 0.12,
		metal, 8)
	_luz_omni(Vector3(5.55, 2.75, -15.6), Color(0.78, 0.86, 1.0),
		0.5, 4.6, 1.6, 1, "LuzFriaGaragem")
	# Depois na garagem/quintal: pneu caído e canteiro seco.
	d.cilindro(Vector3(5.1, 0.13, -17.6), 0.34, 0.34, 0.22,
		Color(0.1, 0.1, 0.1), 16)
	d.caixa(Vector3(-6.0, 0.2, -4.9), Vector3(0.55, 0.4, 2.4),
		Color(0.42, 0.38, 0.32), Basis(Vector3.UP, 0.05))

	# Fecha as malhas da camada por era (1 draw por era + emissivo).
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda2AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda2Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 60.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda2Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 95.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda2DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda2Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 60.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("VistaNoiteOnda2Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 160.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda2["mat_emissivo"] = mat_emissivo


## Animação da onda 2 (só antes): bola quicando entre as crianças,
## cachorro de passeio balançando com o rabo, luzinhas respirando.
func _atualizar_onda2(_delta: float) -> void:
	if not era_antes or _onda2.is_empty():
		return
	var t: float = _tempo
	var bola := _onda2.get("bola") as Node3D
	if bola != null and is_instance_valid(bola):
		var vai: float = 0.5 + 0.5 * sin(t * 0.85)
		bola.position = Vector3(lerpf(-4.6, 3.2, vai),
			0.24 + 0.55 * absf(sin(t * 2.55)), 0.55)
		bola.rotation.z = -t * 2.2
	var cao := _onda2.get("cao_passeio") as Node3D
	if cao != null and is_instance_valid(cao):
		cao.position.y = 0.02 * absf(sin(t * 6.0))
		cao.rotation.z = 0.05 * sin(t * 6.0)
	var rabo := _onda2.get("rabo_cao_passeio") as Node3D
	if rabo != null and is_instance_valid(rabo):
		rabo.rotation.y = 0.55 * sin(t * 9.0)
	var mat_e := _onda2.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.06 * sin(t * 2.3)


## ================================================================
## ONDA 3 CASA/RUA/FÍSICA (operação 24h, docs/atualizacoes-24h-casa3.md)
## Aprofunda sem repetir as ondas 1-2: 3 texturas CC0 novas (telha
## de barro, tijolo vermelho, grama — só .b64.txt no repo, o loader
## decodifica), marquise da varanda, móveis de parede com física
## auditada nos cômodos que ainda tinham parede vazia, 2º andar e
## sacada com acabamento, quintal/garagem com respiro, rua viva com
## banco/canteiros/banca/pombos e noite azul reforçada (práticos
## curtos sem sombra, nada de banho quente genérico). Detalhe miúdo
## em 4 malhas fundidas por era; colisão só onde o corpo encosta e
## fora das rotas (QA com player real). Roteiro/falas intactos,
## âncoras preservadas, continuam exatamente 10 inspecionáveis.
var _onda3: Dictionary = {}


func _casa_rua_24h_onda3() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes (tachões/lâmpadas)
	var colisoes: int = 0

	# ---------- Texturas CC0 novas em superfícies existentes ------
	# Rótulo -> [textura, tint, repetições/m, força do normal], mesmo
	# esquema da onda 2 (UV pela dimensão real, material em cache).
	var superficies: Dictionary = {
		"PisoCozinha": ["azulejo_interior", Color(0.94, 0.96, 0.92), 0.7, 0.2],
		"PisoMercado": ["concreto_calcada", Color(0.9, 0.9, 0.88), 0.5, 0.25],
		"MuroFundoLote": ["tijolo_vermelho", Color(0.82, 0.78, 0.74), 0.45, 0.35],
		"MuroFundoLoteGaragem": ["tijolo_vermelho", Color(0.8, 0.76, 0.72), 0.45, 0.35],
		"LajeCaida": ["concreto_calcada", Color(0.62, 0.62, 0.64), 0.5, 0.35],
		"ParedeValaOeste": ["concreto_calcada", Color(0.55, 0.54, 0.52), 0.5, 0.3],
		"ParedeValaLeste": ["concreto_calcada", Color(0.55, 0.54, 0.52), 0.5, 0.3],
		"LajeBeco": ["concreto_calcada", Color(0.7, 0.68, 0.66), 0.5, 0.3],
	}
	var aplicadas: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if not superficies.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var cfg: Array = superficies[rotulo]
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		var dims: Array = [tam.x, tam.y, tam.z]
		dims.sort()
		var rep: float = float(cfg[2])
		var escala := Vector2(
			maxf(float(dims[2]) * rep, 0.4),
			maxf(float(dims[1]) * rep, 0.4))
		mi.material_override = _material_cc0(String(cfg[0]),
			cfg[1] as Color, escala, float(cfg[3]))
		aplicadas += 1
	_onda3["superficies_cc0"] = aplicadas

	var mat_telha: Material = _material_cc0("telha_barro",
		Color(1.0, 0.96, 0.92), Vector2(3.2, 1.6), 0.4)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.95, 0.9, 0.86), Vector2(2.4, 1.0), 0.35)
	var mat_grama: Material = _material_cc0("grama_quintal",
		Color(0.9, 0.95, 0.88), Vector2(1.6, 1.6), 0.25)
	var mat_madeira: Material = _material_cc0("madeira_mesa",
		Color(0.95, 0.88, 0.8), Vector2(1.8, 0.9), 0.3)
	var mat_concreto: Material = _material_cc0("concreto_calcada",
		Color(0.98, 0.96, 0.92), Vector2(1.2, 1.2), 0.3)
	var mat_azulejo: Material = _material_cc0("azulejo_interior",
		Color(0.8, 0.94, 1.0), Vector2(1.4, 1.4), 0.2)
	var mat_plaster: Material = _material_cc0("parede_plaster",
		Color(0.94, 0.9, 0.82), Vector2(1.2, 2.2), 0.18)

	# ---------- Marquise de telha da varanda (vista da sacada) ----
	# 3 placas inclinadas de telha de barro CC0 sobre a varanda
	# térrea; quem toma café na sacada vê telha de verdade embaixo,
	# não laje lisa. Alta (y~2,95), sem colisão nova no caminho.
	for i_mq: int in 3:
		_caixa_cc0(self, "MarquiseTelhaVaranda",
			Vector3(-3.6 + float(i_mq) * 2.35, 2.98, -6.28),
			Vector3(2.3, 0.07, 1.55), mat_telha, false,
			Vector3(13, 0, 0))
	s.viga(Vector3(-4.85, 2.8, -5.58), Vector3(2.35, 2.8, -5.58),
		0.045, metal, 7)  # calha da marquise
	s.viga(Vector3(2.35, 2.8, -5.58), Vector3(2.35, 0.15, -5.58),
		0.035, metal, 6)  # condutor
	# Pilares da marquise em plaster CC0, fora do caminho de placas
	# (diagonal portão->porta) e da rota do quintal; com colisão.
	for px_pilar: float in [-4.55, 1.95]:
		_caixa_cc0(self, "PilarMarquiseVaranda",
			Vector3(px_pilar, 1.42, -5.72),
			Vector3(0.24, 2.84, 0.24), mat_plaster, true)
		colisoes += 1
		a.caixa(Vector3(px_pilar, 2.72, -5.72),
			Vector3(0.34, 0.12, 0.34), madeira_esc)  # capitel
	# Depois: placa de telha caída no quintal, longe da rota.
	d.caixa(Vector3(-3.4, 0.1, -6.1), Vector3(1.5, 0.08, 1.0),
		Color(0.5, 0.34, 0.26), Basis(Vector3.UP, 0.4)
		* Basis(Vector3.BACK, 0.12))

	# ---------- TÉRREO: parede vazia ganha móvel com física -------
	# Baú de madeira CC0 na parede oeste da sala (sul do canto de
	# leitura), com manta e livros; colisão própria.
	_caixa_cc0(self, "BauSalaOeste", Vector3(-6.02, 0.34, -11.65),
		Vector3(0.62, 0.62, 1.5), mat_madeira, true)
	colisoes += 1
	a.caixa(Vector3(-6.02, 0.68, -11.95), Vector3(0.5, 0.07, 0.7),
		Color(0.62, 0.42, 0.36))
	a.livro(Vector3(-6.02, 0.7, -11.3), Vector3(0.26, 0.05, 0.2),
		Color(0.35, 0.5, 0.62),
		Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI * 0.5))
	# Estante baixa no fundo do hall da escada (parede leste, sob o
	# segundo lance): livros e caixa; não estreita o bolso da escada.
	_caixa_cc0(self, "EstanteBaixaHall", Vector3(6.18, 0.45, -12.35),
		Vector3(0.42, 0.9, 1.5), mat_madeira, true)
	colisoes += 1
	for i_liv_h: int in 6:
		a.caixa(Vector3(6.14, 1.08, -12.85 + float(i_liv_h) * 0.14),
			Vector3(0.24, 0.34, 0.1),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.35, 0.55, 0.4)][i_liv_h % 3])
	a.caixa(Vector3(6.16, 1.05, -11.85), Vector3(0.34, 0.28, 0.4),
		Color(0.66, 0.56, 0.42))
	# Quadro no fundo do hall + azul curto da janela da frente da ala.
	a.caixa(Vector3(5.5, 1.85, -13.36), Vector3(0.85, 0.65, 0.05),
		madeira_esc)
	a.caixa(Vector3(5.5, 1.85, -13.33), Vector3(0.75, 0.55, 0.03),
		Color(0.55, 0.66, 0.72))
	_luz_omni(Vector3(5.5, 1.9, -7.7), Color(0.45, 0.62, 0.95),
		0.35, 3.6, 1.7, 1, "LuzAzulHallTerreo")
	# Soleiras de madeira CC0 nas portas (flat, sem degrau novo).
	for soleira: Array in [
			[Vector3(4.5, 0.075, -8.1), Vector3(0.34, 0.03, 1.3)],
			[Vector3(-0.05, 3.15, -12.55), Vector3(0.9, 0.03, 0.34)],
			[Vector3(4.5, 0.075, -14.75), Vector3(0.34, 0.03, 1.1)]]:
		_caixa_cc0(self, "SoleiraMadeiraPorta", soleira[0],
			soleira[1], mat_madeira, false)
	# Banco alto da cozinha encostado na parede sul + fruteira.
	a.cilindro(Vector3(0.95, 0.62, -14.85), 0.19, 0.19, 0.06,
		madeira, 14)
	for pe_banco: Vector3 in [Vector3(0.82, 0.3, -14.98),
			Vector3(1.08, 0.3, -14.98), Vector3(0.82, 0.3, -14.72),
			Vector3(1.08, 0.3, -14.72)]:
		a.viga(Vector3(0.95, 0.58, -14.85), pe_banco, 0.018,
			madeira_esc, 6)
	_colisao_antes("ColisaoBancoAltoCozinha",
		Vector3(0.95, 0.35, -14.85), Vector3(0.44, 0.7, 0.44))
	colisoes += 1
	a.cilindro(Vector3(1.75, 0.95, -14.9), 0.2, 0.12, 0.1,
		Color(0.72, 0.5, 0.34), 14)
	for i_fruta: int in 5:
		a.esfera(Vector3(1.68 + float(i_fruta % 3) * 0.09, 1.03,
			-14.96 + float(i_fruta / 3) * 0.1), 0.045,
			[Color(0.9, 0.55, 0.25), Color(0.75, 0.3, 0.28),
			Color(0.95, 0.8, 0.35)][i_fruta % 3], Vector3.ONE, 9, 7)
	# Banheiro: espelho com luz fria curta (prático, sem sombra).
	a.caixa(Vector3(0.0, 1.72, -18.32), Vector3(0.72, 0.95, 0.05),
		Color(0.78, 0.86, 0.92))
	a.caixa(Vector3(0.0, 2.26, -18.3), Vector3(0.6, 0.05, 0.07),
		Color(0.9, 0.94, 1.0))
	_luz_omni(Vector3(0.0, 2.1, -17.95), Color(0.78, 0.88, 1.0),
		0.3, 2.6, 1.7, 1, "LuzEspelhoBanheiro")
	# Quartos: prateleira alta do Marley, quadro dos pais, caixa do
	# quarto 3 com colisão no canto sul (fora das rotas de porta).
	a.caixa(Vector3(-6.28, 2.05, -13.2), Vector3(0.26, 0.045, 1.3),
		madeira)
	for i_obj_q: int in 4:
		a.caixa(Vector3(-6.28, 2.22, -13.62 + float(i_obj_q) * 0.28),
			Vector3(0.18, 0.3, 0.2),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.8, 0.65, 0.3), Color(0.35, 0.55, 0.4)][i_obj_q])
	a.caixa(Vector3(-4.9, 2.0, -18.32), Vector3(1.15, 0.7, 0.05),
		madeira_esc)
	a.caixa(Vector3(-4.9, 2.0, -18.29), Vector3(1.03, 0.58, 0.03),
		Color(0.72, 0.62, 0.5))
	a.caixa(Vector3(3.95, 0.28, -17.95), Vector3(0.75, 0.5, 0.6),
		Color(0.5, 0.58, 0.62))
	a.esfera(Vector3(3.8, 0.6, -17.95), 0.14,
		Color(0.85, 0.5, 0.3), Vector3.ONE, 12, 9)
	_colisao_antes("ColisaoCaixaBrinquedosQuarto3",
		Vector3(3.95, 0.3, -17.95), Vector3(0.8, 0.6, 0.65))
	colisoes += 1
	# Corredor sul: dois quadros de família + rodapé (flat).
	for qx_corr: float in [-0.85, 0.85]:
		a.caixa(Vector3(qx_corr, 1.75, -15.42),
			Vector3(0.55, 0.7, 0.05), madeira_esc)
		a.caixa(Vector3(qx_corr, 1.75, -15.39),
			Vector3(0.45, 0.6, 0.03), Color(0.76, 0.68, 0.56))
	s.caixa(Vector3(0, 0.14, -15.44), Vector3(3.4, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))
	# Azul da sala pela janela da frente (reforço curto, Joel).
	_luz_omni(Vector3(-4.2, 2.1, -7.85), Color(0.45, 0.62, 0.95),
		0.3, 4.0, 1.7, 1, "LuzAzulSalaFrente")

	# ---------- 2º ANDAR e SACADA: acabamento com física ----------
	# Baú do estar superior na parede oeste (entre leitura e planta).
	_caixa_cc0(self, "BauEstarSuperior", Vector3(-6.05, 3.47, -10.85),
		Vector3(0.6, 0.62, 1.45), mat_madeira, true)
	colisoes += 1
	a.caixa(Vector3(-6.05, 3.82, -11.1), Vector3(0.48, 0.08, 0.75),
		Color(0.58, 0.5, 0.62))
	a.livro(Vector3(-6.05, 3.84, -10.5), Vector3(0.26, 0.05, 0.2),
		Color(0.55, 0.35, 0.3),
		Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, PI * 0.5))
	# Estante baixa na parede leste do estar, ao norte da planta da
	# chegada (a 1ª posição, junto à saída da escada, selava o vão
	# de 0,55 m p/ a cápsula — medido no QA, movida p/ cá).
	_caixa_cc0(self, "EstanteBaixaEstarSuperior",
		Vector3(4.15, 3.55, -10.55), Vector3(0.5, 0.85, 0.85),
		mat_madeira, true)
	colisoes += 1
	for i_liv_s: int in 5:
		a.caixa(Vector3(4.12, 4.14, -10.85 + float(i_liv_s) * 0.15),
			Vector3(0.26, 0.32, 0.1),
			[Color(0.3, 0.45, 0.62), Color(0.62, 0.3, 0.26),
			Color(0.35, 0.55, 0.4)][i_liv_s % 3])
	# Luminária de arco da leitura superior (prático quente curto).
	a.viga(Vector3(-6.15, 3.15, -13.35), Vector3(-6.15, 4.85, -13.35),
		0.02, metal, 6)
	a.viga(Vector3(-6.15, 4.85, -13.35), Vector3(-5.75, 4.95, -12.95),
		0.016, metal, 6)
	a.cilindro(Vector3(-5.72, 4.88, -12.92), 0.06, 0.13, 0.16,
		Color(1.0, 0.86, 0.62), 12, Basis(Vector3.BACK, 0.5), false)
	_luz_omni(Vector3(-5.7, 4.8, -12.9), Color(1.0, 0.8, 0.55),
		0.35, 3.0, 1.7, 1, "LuzArcoLeituraSuperior")
	# Cortinas laterais pregueadas da janela ampla (centro livre p/
	# a vista do café) + peitoril de madeira CC0 com ervas.
	for lado_cort: float in [-1.0, 1.0]:
		for i_prega_j: int in 4:
			a.caixa(Vector3(1.4 + lado_cort * (1.02
				+ float(i_prega_j) * 0.11), 4.72, -7.18),
				Vector3(0.09, 1.85, 0.06),
				Color(0.52, 0.56, 0.64).darkened(
					0.06 * float(i_prega_j % 2)))
	_caixa_cc0(self, "PeitorilJanelaAmpla",
		Vector3(1.4, 3.98, -7.12), Vector3(2.3, 0.06, 0.3),
		mat_madeira, false)
	for vx_erva: float in [0.65, 2.15]:
		a.cilindro(Vector3(vx_erva, 4.08, -7.12), 0.07, 0.055, 0.13,
			Color(0.62, 0.38, 0.28), 10)
		a.esfera(Vector3(vx_erva, 4.24, -7.12), 0.09,
			Color(0.28, 0.5, 0.3), Vector3.ONE, 9, 7)
	# Corrimão de madeira CC0 sobre a grade da sacada + postes.
	_caixa_cc0(self, "CorrimaoSacada", Vector3(-2.05, 4.2, -5.86),
		Vector3(8.9, 0.07, 0.16), mat_madeira, false)
	for i_poste_s: int in 7:
		a.cilindro(Vector3(-6.2 + float(i_poste_s) * 1.38, 3.68, -5.86),
			0.03, 0.03, 1.0, madeira_esc, 8)
	# Jardim vertical na parede da sacada (treliça + plantas, flat).
	for i_trel: int in 5:
		a.viga(Vector3(-4.7 + float(i_trel) * 0.35, 3.5, -6.92),
			Vector3(-4.7 + float(i_trel) * 0.35, 5.0, -6.92),
			0.014, madeira_esc, 5)
	for i_planta_v: int in 8:
		a.esfera(Vector3(-4.62 + float(i_planta_v % 4) * 0.36,
			3.85 + float(i_planta_v / 4) * 0.75, -6.86), 0.13,
			Color(0.26, 0.48, 0.3).darkened(0.05 * float(i_planta_v % 3)),
			Vector3.ONE, 9, 7)
	# Tapete da sacada + almofadas de chão (baixo, sem travar rota).
	s.caixa(Vector3(-1.6, 3.16, -6.42), Vector3(3.4, 0.025, 0.9),
		Color(0.55, 0.44, 0.4))
	for alm_x: float in [-3.1, -0.4]:
		a.caixa(Vector3(alm_x, 3.26, -6.75), Vector3(0.55, 0.16, 0.5),
			Color(0.68, 0.5, 0.4), Basis(Vector3.UP, 0.2))
	# Azul de lua sobre a sacada (a vista continua azul, não quente).
	_luz_omni(Vector3(-2.0, 5.4, -5.0), Color(0.5, 0.66, 1.0),
		0.4, 6.5, 1.6, 1, "LuzAzulLuaSacada")
	# Quarto superior: escrivaninha leste + cadeira + espelho.
	_caixa_cc0(self, "EscrivaninhaQuartoSuperior",
		Vector3(-0.02, 3.5, -14.55), Vector3(0.95, 0.06, 0.55),
		mat_madeira, false)
	for pe_esc: Vector3 in [Vector3(-0.42, 3.3, -14.78),
			Vector3(0.38, 3.3, -14.78), Vector3(-0.42, 3.3, -14.32),
			Vector3(0.38, 3.3, -14.32)]:
		a.caixa(pe_esc, Vector3(0.06, 0.36, 0.06), madeira_esc)
	_colisao_antes("ColisaoEscrivaninhaQuartoSuperior",
		Vector3(-0.02, 3.45, -14.55), Vector3(1.0, 0.75, 0.6))
	colisoes += 1
	a.livro(Vector3(-0.15, 3.57, -14.55), Vector3(0.28, 0.04, 0.2),
		Color(0.35, 0.5, 0.62),
		Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI * 0.5))
	a.caixa(Vector3(-1.85, 4.25, -12.68), Vector3(0.62, 1.55, 0.05),
		Color(0.78, 0.86, 0.92))
	a.caixa(Vector3(-1.85, 5.06, -12.68), Vector3(0.7, 0.07, 0.07),
		madeira_esc)
	# Corrimão da parede leste da escada + quadro do patamar.
	s.viga(Vector3(6.3, 1.05, -7.95), Vector3(6.3, 2.6, -10.35),
		0.028, madeira, 7)
	s.viga(Vector3(6.3, 2.6, -11.15), Vector3(6.3, 4.15, -13.25),
		0.028, madeira, 7)
	a.caixa(Vector3(6.34, 2.75, -10.69), Vector3(0.05, 0.7, 0.95),
		madeira_esc)
	a.caixa(Vector3(6.31, 2.75, -10.69), Vector3(0.03, 0.6, 0.85),
		Color(0.6, 0.68, 0.6))
	# Planta da chegada do 2º andar com colisão (canto leste).
	a.cilindro(Vector3(4.12, 3.38, -11.55), 0.2, 0.15, 0.48,
		Color(0.62, 0.38, 0.28), 12)
	a.esfera(Vector3(4.12, 4.05, -11.55), 0.36,
		Color(0.24, 0.46, 0.28), Vector3(1.0, 1.15, 1.0), 12, 9)
	_colisao_antes("ColisaoPlantaChegadaSuperior",
		Vector3(4.12, 3.55, -11.55), Vector3(0.48, 0.85, 0.48))
	colisoes += 1
	# Depois no 2º andar: baú quebrado e corrimão caído na sacada.
	d.caixa(Vector3(-6.0, 3.35, -10.85), Vector3(0.6, 0.45, 1.4),
		Color(0.42, 0.36, 0.3), Basis(Vector3.UP, 0.15)
		* Basis(Vector3.BACK, 0.2))
	d.viga(Vector3(-4.5, 3.22, -6.1), Vector3(-1.8, 3.2, -6.35),
		0.035, madeira_esc, 6)

	# ---------- QUINTAL e GARAGEM com respiro ---------------------
	# Grama fotográfica CC0 em placas fora do caminho de placas.
	for placa_g: Array in [
			[Vector3(-4.6, 0.06, -5.3), Vector3(2.6, 0.05, 1.5)],
			[Vector3(-4.6, 0.06, -3.55), Vector3(2.2, 0.05, 0.9)],
			[Vector3(2.9, 0.06, -6.25), Vector3(2.4, 0.05, 1.1)],
			[Vector3(3.6, 0.06, -3.3), Vector3(1.6, 0.05, 0.8)],
			[Vector3(-2.9, 0.06, -3.35), Vector3(1.9, 0.05, 0.85)],
			[Vector3(1.9, 0.06, -3.25), Vector3(1.3, 0.05, 0.7)]]:
		_caixa_cc0(self, "GramaQuintal", placa_g[0], placa_g[1],
			mat_grama, false)
	# Rodapé de tijolo CC0 na fachada + pilares do portão.
	for trecho_t: Array in [
			[Vector3(-4.3, 0.32, -6.82), Vector3(4.2, 0.55, 0.1)],
			[Vector3(2.9, 0.32, -6.82), Vector3(3.0, 0.55, 0.1)]]:
		_caixa_cc0(self, "RodapeTijoloFachada", trecho_t[0],
			trecho_t[1], mat_tijolo, false)
	for px_portao: float in [-0.78, 1.08]:
		_caixa_cc0(self, "PilarTijoloPortao",
			Vector3(px_portao, 0.85, -2.9),
			Vector3(0.34, 1.7, 0.34), mat_tijolo, false)
		a.esfera(Vector3(px_portao, 1.78, -2.9), 0.13,
			Color(0.85, 0.82, 0.76), Vector3.ONE, 10, 8)
	# Bica de azulejo CC0 na parede da frente + tanque de pedra.
	_caixa_cc0(self, "BicaAzulejoQuintal",
		Vector3(-2.35, 1.15, -6.86), Vector3(0.85, 1.15, 0.09),
		mat_azulejo, false)
	a.cilindro(Vector3(-2.35, 1.28, -6.72), 0.03, 0.03, 0.24,
		metal, 8, Basis(Vector3.RIGHT, PI * 0.5))
	s.caixa(Vector3(-2.35, 0.32, -6.55), Vector3(0.95, 0.6, 0.55),
		Color(0.55, 0.56, 0.58))
	_colisao_antes("ColisaoTanqueBicaQuintal",
		Vector3(-2.35, 0.35, -6.55), Vector3(1.0, 0.7, 0.6))
	colisoes += 1
	# Banco de jardim de madeira CC0 no leste do quintal.
	_caixa_cc0(self, "BancoJardimQuintal",
		Vector3(2.85, 0.48, -5.75), Vector3(1.6, 0.08, 0.45),
		mat_madeira, false)
	a.caixa(Vector3(2.85, 0.82, -5.98), Vector3(1.6, 0.5, 0.07),
		madeira, Basis(Vector3.RIGHT, -0.12))
	for pe_bj: float in [2.2, 3.5]:
		a.caixa(Vector3(pe_bj, 0.24, -5.75), Vector3(0.09, 0.48, 0.42),
			madeira_esc)
	_colisao_antes("ColisaoBancoJardimQuintal",
		Vector3(2.85, 0.45, -5.8), Vector3(1.66, 0.9, 0.55))
	colisoes += 1
	# Pergolado sobre o banco oeste do quintal + trepadeira.
	for px_perg: float in [-6.25, -4.95]:
		a.viga(Vector3(px_perg, 0.0, -3.95), Vector3(px_perg, 2.45, -3.95),
			0.045, madeira_esc, 7)
	for i_viga_perg: int in 5:
		a.viga(Vector3(-6.4, 2.48, -4.05 + float(i_viga_perg) * 0.28),
			Vector3(-4.8, 2.48, -4.05 + float(i_viga_perg) * 0.28),
			0.03, madeira, 6)
	for i_trep: int in 7:
		a.esfera(Vector3(-6.25 + float(i_trep % 4) * 0.42, 2.56,
			-3.95 + float(i_trep / 4) * 0.5), 0.17,
			Color(0.26, 0.48, 0.3).darkened(0.05 * float(i_trep % 3)),
			Vector3(1.2, 0.55, 1.0), 9, 7)
	# Lua azul sobre o quintal (curta, sem sombra).
	_luz_omni(Vector3(-3.5, 4.6, -1.8), Color(0.5, 0.66, 1.0),
		0.35, 7.0, 1.6, 1, "LuzAzulLuaQuintal")
	# Garagem: armário alto sul, escada encostada, demarcação do piso.
	_caixa_cc0(self, "ArmarioAltoGaragem",
		Vector3(6.18, 1.05, -17.85), Vector3(0.5, 2.1, 0.75),
		mat_madeira, true)
	colisoes += 1
	for i_degrau_esc: int in 6:
		a.viga(Vector3(4.68, 0.35 + float(i_degrau_esc) * 0.32,
			-17.75 + float(i_degrau_esc) * 0.055),
			Vector3(4.68, 0.35 + float(i_degrau_esc) * 0.32,
			-17.25 + float(i_degrau_esc) * 0.055), 0.022, metal, 6)
	for lado_esc: float in [-17.78, -17.22]:
		a.viga(Vector3(4.68, 0.1, lado_esc), Vector3(4.62, 2.25,
			lado_esc + 0.3), 0.026, metal, 6)
	_colisao_antes("ColisaoEscadaGaragem",
		Vector3(4.68, 1.0, -17.5), Vector3(0.3, 2.0, 0.7))
	colisoes += 1
	s.caixa(Vector3(5.55, 0.075, -14.55), Vector3(1.7, 0.02, 0.14),
		Color(0.85, 0.72, 0.3))
	s.caixa(Vector3(6.05, 0.075, -14.3), Vector3(0.85, 0.025, 0.6),
		Color(0.16, 0.16, 0.18))
	# Depois: banco do quintal quebrado e grama seca.
	d.caixa(Vector3(2.85, 0.3, -5.8), Vector3(1.5, 0.08, 0.45),
		Color(0.45, 0.38, 0.3), Basis(Vector3.UP, 0.2)
		* Basis(Vector3.BACK, 0.18))
	d.caixa(Vector3(-4.6, 0.09, -5.3), Vector3(2.4, 0.05, 1.3),
		Color(0.55, 0.5, 0.36), Basis(Vector3.UP, 0.06))

	# ---------- RUA VIVA: banco, canteiros, banca, pombos ---------
	# Banco da calçada norte em madeira CC0 (fora da faixa de passeio).
	_caixa_cc0(self, "BancoCalcadaNorte",
		Vector3(-6.0, 0.58, 12.42), Vector3(1.9, 0.09, 0.5),
		mat_madeira, false)
	a.caixa(Vector3(-6.0, 0.95, 12.68), Vector3(1.9, 0.55, 0.07),
		madeira, Basis(Vector3.RIGHT, 0.12))
	for pe_bc: float in [-6.8, -5.2]:
		a.caixa(Vector3(pe_bc, 0.3, 12.42), Vector3(0.1, 0.55, 0.46),
			madeira_esc)
	_colisao_antes("ColisaoBancoCalcadaNorte",
		Vector3(-6.0, 0.55, 12.45), Vector3(1.96, 1.1, 0.6))
	colisoes += 1
	# Canteiros de árvore da calçada norte: grama CC0 + borda tijolo.
	for cx_cant: float in [-12.0, 0.0, 12.0]:
		_caixa_cc0(self, "CanteiroArvoreNorte",
			Vector3(cx_cant, 0.2, 12.45), Vector3(1.7, 0.22, 1.1),
			mat_grama, false)
		_caixa_cc0(self, "BordaTijoloCanteiro",
			Vector3(cx_cant, 0.24, 11.88), Vector3(1.8, 0.3, 0.14),
			mat_tijolo, false)
		a.esfera(Vector3(cx_cant - 0.45, 0.45, 12.45), 0.2,
			Color(0.26, 0.48, 0.3), Vector3.ONE, 9, 7)
		a.esfera(Vector3(cx_cant + 0.45, 0.45, 12.45), 0.17,
			Color(0.3, 0.52, 0.32), Vector3.ONE, 9, 7)
		_colisao_antes("ColisaoCanteiroArvoreNorte",
			Vector3(cx_cant, 0.3, 12.45), Vector3(1.8, 0.6, 1.2))
		colisoes += 1
	# Lixeira da rua + segundo poste azul a oeste (rua azulada).
	a.cilindro(Vector3(3.4, 0.55, 12.35), 0.26, 0.22, 0.85,
		Color(0.3, 0.5, 0.42), 14)
	a.cilindro(Vector3(3.4, 1.0, 12.35), 0.28, 0.28, 0.06,
		Color(0.24, 0.4, 0.34), 14)
	_colisao_antes("ColisaoLixeiraRua",
		Vector3(3.4, 0.5, 12.35), Vector3(0.56, 1.0, 0.56))
	colisoes += 1
	_luz_omni(Vector3(-14.0, 5.2, 10.6), Color(0.62, 0.74, 1.0),
		0.5, 9.5, 1.5, 1, "LuzAzulPosteRuaOeste")
	# Tachões refletivos emissivos no eixo da Josino.
	for i_tachao: int in 11:
		e.esfera(Vector3(-15.0 + float(i_tachao) * 3.0, 0.06, 6.0),
			0.055, Color(1.0, 0.85, 0.5), Vector3(1, 0.55, 1), 8, 6)
	# Paraciclo em U na calçada sul (leste da rota das crianças).
	for px_par: float in [7.3, 7.9]:
		a.viga(Vector3(px_par, 0.12, 0.15), Vector3(px_par, 0.85, 0.15),
			0.028, metal, 7)
	a.viga(Vector3(7.3, 0.85, 0.15), Vector3(7.9, 0.85, 0.15),
		0.028, metal, 7)
	_colisao_antes("ColisaoParacicloRua",
		Vector3(7.6, 0.45, 0.15), Vector3(0.75, 0.9, 0.2))
	colisoes += 1
	# Banca de jornal da calçada norte com revistas coloridas.
	a.caixa(Vector3(14.5, 0.75, 12.45), Vector3(1.7, 1.5, 0.8),
		Color(0.4, 0.48, 0.55))
	a.caixa(Vector3(14.5, 1.62, 12.4), Vector3(1.9, 0.08, 1.0),
		Color(0.75, 0.42, 0.3), Basis(Vector3.RIGHT, 0.1))
	for i_rev: int in 6:
		a.caixa(Vector3(13.9 + float(i_rev) * 0.24, 1.05, 12.02),
			Vector3(0.2, 0.42, 0.03),
			[Color(0.85, 0.45, 0.4), Color(0.4, 0.6, 0.85),
			Color(0.9, 0.75, 0.35), Color(0.45, 0.75, 0.5)][i_rev % 4])
	_colisao_antes("ColisaoBancaJornalRua",
		Vector3(14.5, 0.8, 12.45), Vector3(1.76, 1.6, 0.9))
	colisoes += 1
	# Vizinha regando as plantas da casa oeste (rotina curta).
	_vizinho(true, {"identidade": "vizinha_regando", "altura": 1.6,
		"feminino": true, "pele": Color(0.72, 0.54, 0.4),
		"camisa": Color(0.45, 0.62, 0.55),
		"calca": Color(0.55, 0.45, 0.38),
		"cabelo": Color(0.3, 0.2, 0.14), "estilo_cabelo": "preso",
		"idade": 0.55}, Vector3(-10.6, 0.12, -1.6), 180.0,
		"passeando",
		[Vector3(-9.2, 0.12, -1.6), Vector3(-10.6, 0.12, -1.6)],
		0.55, true)
	# Pombos bicando na calçada norte (nós animados no update).
	var pombos: Array = []
	for i_pombo: int in 3:
		var pombo := Node3D.new()
		pombo.name = "PomboCalcadaNorte"
		pombo.position = Vector3(-3.0 + float(i_pombo) * 0.8,
			0.14, 11.15 + float(i_pombo % 2) * 0.35)
		_antes(pombo)
		add_child(pombo)
		C.esfera(pombo, "CorpoPombo", Vector3(0, 0.1, 0), 0.11,
			Color(0.62, 0.64, 0.68), Vector3(1.0, 0.85, 1.35),
			false, 0.95, "", 12)
		C.esfera(pombo, "CabecaPombo", Vector3(0, 0.2, 0.13), 0.055,
			Color(0.5, 0.55, 0.62), Vector3.ONE, false, 0.95, "", 10)
		C.caixa(pombo, "CaudaPombo", Vector3(0, 0.12, -0.17),
			Vector3(0.09, 0.02, 0.14), Color(0.45, 0.47, 0.52),
			false, Vector3(-18, 0, 0))
		pombos.append(pombo)
	_onda3["pombos"] = pombos
	_onda3["anim_ref"] = pombos[0]
	# Fio de lâmpadas entre postes da rua (emissivo, catenária simples).
	for i_lamp_r: int in 13:
		var tt_r: float = float(i_lamp_r) / 12.0
		var pos_lamp := Vector3(lerpf(-16.0, 16.0, tt_r),
			5.35 - 0.55 * sin(tt_r * PI), 10.85)
		e.esfera(pos_lamp, 0.05, Color(1.0, 0.84, 0.55),
			Vector3.ONE, 8, 6)
		if i_lamp_r < 12:
			var tt2_r: float = float(i_lamp_r + 1) / 12.0
			a.viga(pos_lamp + Vector3(0, 0.06, 0),
				Vector3(lerpf(-16.0, 16.0, tt2_r),
				5.41 - 0.55 * sin(tt2_r * PI), 10.85),
				0.008, Color(0.2, 0.2, 0.22), 4)
	# Poças com reflexo azul no asfalto (planos translúcidos).
	var mat_poca_azul := StandardMaterial3D.new()
	mat_poca_azul.albedo_color = Color(0.55, 0.7, 1.0, 0.18)
	mat_poca_azul.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poca_azul.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for poca_pos: Vector3 in [Vector3(-7.5, 0.035, 4.6),
			Vector3(2.5, 0.035, 7.6), Vector3(11.0, 0.035, 4.2)]:
		var poca := MeshInstance3D.new()
		poca.name = "PocaReflexoAzulRua"
		var plano_poca := PlaneMesh.new()
		plano_poca.size = Vector2(2.6, 1.3)
		poca.mesh = plano_poca
		poca.material_override = mat_poca_azul
		poca.position = poca_pos
		poca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_antes(poca)
		add_child(poca)
	# Carro estacionado na faixa norte (modelo do kit, com colisão).
	var carro_est: Node3D = C.modelo_carro(Color(0.35, 0.5, 0.68),
		false, 0.05, 77, true)
	carro_est.name = "CarroEstacionadoNorte"
	carro_est.position = Vector3(19.5, 0.02, 9.1)
	_antes(carro_est)
	add_child(carro_est)
	# Rampas de meio-fio em concreto CC0 (acessibilidade, step suave).
	for rx_rampa: float in [-5.0, 5.0]:
		_caixa_cc0(self, "RampaMeioFioSul",
			Vector3(rx_rampa, 0.05, 1.95), Vector3(1.1, 0.09, 0.55),
			mat_concreto, false, Vector3(9, 0, 0))
		_caixa_cc0(self, "RampaMeioFioNorte",
			Vector3(rx_rampa, 0.05, 10.05), Vector3(1.1, 0.09, 0.55),
			mat_concreto, false, Vector3(-9, 0, 0))
	# Depois na rua: banco quebrado, lixeira tombada, canteiro seco.
	d.caixa(Vector3(-6.0, 0.35, 12.45), Vector3(1.8, 0.09, 0.5),
		Color(0.45, 0.4, 0.34), Basis(Vector3.UP, 0.12)
		* Basis(Vector3.BACK, 0.15))
	d.cilindro(Vector3(3.7, 0.28, 12.2), 0.26, 0.22, 0.85,
		Color(0.36, 0.42, 0.4), 12, Basis(Vector3.BACK, PI * 0.5))
	d.caixa(Vector3(0.0, 0.24, 12.45), Vector3(1.6, 0.2, 1.0),
		Color(0.55, 0.5, 0.38), Basis(Vector3.UP, 0.05))

	_onda3["colisoes_novas"] = colisoes

	# Fecha as malhas da camada por era (1 draw por era + emissivo).
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda3AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda3Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 60.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda3Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 95.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda3DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda3Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 60.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.32
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("RuaNoiteOnda3Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 120.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda3["mat_emissivo"] = mat_emissivo


## Animação da onda 3 (só antes): pombos bicando/andando em
## passinhos na calçada norte e emissivo da rua respirando.
func _atualizar_onda3(_delta: float) -> void:
	if not era_antes or _onda3.is_empty():
		return
	var t: float = _tempo
	var pombos: Array = _onda3.get("pombos", [])
	for i: int in pombos.size():
		var pombo := pombos[i] as Node3D
		if pombo == null or not is_instance_valid(pombo):
			continue
		var fase: float = t * 0.45 + float(i) * 2.1
		pombo.position.x = -3.0 + float(i) * 0.8 \
			+ 0.55 * sin(fase)
		pombo.position.z = 11.15 + float(i % 2) * 0.35 \
			+ 0.22 * sin(fase * 1.7 + 1.0)
		pombo.rotation.y = 0.9 * cos(fase)
		pombo.rotation.x = 0.3 * maxf(0.0, sin(t * 3.1
			+ float(i) * 1.9))
	var mat_e := _onda3.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.32 + 0.05 * sin(t * 2.7)


## ================================================================
## ONDA 4 CASA/RUA/FÍSICA (operação 24h,
## docs/atualizacoes-24h-casa4.md)
## Aprofunda sem repetir as ondas 1-3: 3 texturas CC0 novas
## (pedra de calçada, granito, tapete de tecido — só .b64.txt no
## repo, o loader decodifica), móveis de parede com física
## auditada nos cômodos que ainda tinham parede vazia, 2º andar
## e sacada com acabamento, quintal/garagem com respiro, rua
## viva com ponto de ônibus/carrinho de pipoca/árvores nos
## canteiros e noite azul reforçada (práticos curtos sem sombra,
## nada de banho quente genérico). Detalhe miúdo em 4 malhas
## fundidas por era; colisão só onde o corpo encosta e fora das
## rotas (QA com player real). Roteiro/falas intactos, âncoras
## preservadas, continuam exatamente 10 inspecionáveis.
var _onda4: Dictionary = {}


func _casa_rua_24h_onda4() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes (placas/lâmpadas)
	var colisoes: int = 0
	var empurroes: Array = []

	# ---------- Texturas CC0 novas em superfícies existentes ------
	# Rótulo -> [textura, tint, repetições/m, força do normal],
	# mesmo esquema das ondas 2-3 (UV pela dimensão real).
	var superficies: Dictionary = {
		"PeitorilJanela": ["granito_bancada",
			Color(0.92, 0.92, 0.94), 0.9, 0.15],
		"PilarSacada": ["pedra_calcada",
			Color(0.88, 0.86, 0.82), 0.55, 0.3],
		"MuroFrenteMarley": ["pedra_calcada",
			Color(0.8, 0.78, 0.74), 0.4, 0.3],
	}
	var aplicadas: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if not superficies.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var cfg: Array = superficies[rotulo]
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		var dims: Array = [tam.x, tam.y, tam.z]
		dims.sort()
		var rep: float = float(cfg[2])
		var escala := Vector2(
			maxf(float(dims[2]) * rep, 0.4),
			maxf(float(dims[1]) * rep, 0.4))
		mi.material_override = _material_cc0(String(cfg[0]),
			cfg[1] as Color, escala, float(cfg[3]))
		aplicadas += 1
	_onda4["superficies_cc0"] = aplicadas

	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.95, 0.93, 0.9), Vector2(1.6, 1.6), 0.3)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.96, 0.96, 0.98), Vector2(1.4, 1.4), 0.15)
	var mat_tapete: Material = _material_cc0("tapete_tecido",
		Color(0.72, 0.62, 0.58), Vector2(2.2, 1.6), 0.2)
	var mat_tapete_azul: Material = _material_cc0("tapete_tecido",
		Color(0.5, 0.62, 0.85), Vector2(2.2, 1.6), 0.2)
	var mat_madeira: Material = _material_cc0("madeira_mesa",
		Color(0.95, 0.88, 0.8), Vector2(1.8, 0.9), 0.3)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.95, 0.9, 0.86), Vector2(2.0, 0.9), 0.35)
	var mat_telha: Material = _material_cc0("telha_barro",
		Color(1.0, 0.96, 0.92), Vector2(2.6, 1.3), 0.4)

	# ---------- TÉRREO: parede vazia ganha móvel com física -------
	# Estante alta no quarto do Marley (parede oeste, norte da
	# cama): livros, troféu e caixa; colisão própria.
	_caixa_cc0(self, "EstanteQuartoMarley",
		Vector3(-6.18, 1.0, -12.9), Vector3(0.45, 2.0, 1.1),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["estante_quarto_marley",
		Vector3(-5.35, 0.2, -12.9), Vector2(-1, 0), "x", -5.8, 1])
	for i_liv_m: int in 6:
		a.caixa(Vector3(-6.14, 1.72, -13.28 + float(i_liv_m) * 0.15),
			Vector3(0.26, 0.34, 0.1),
			[Color(0.62, 0.3, 0.26), Color(0.3, 0.45, 0.62),
			Color(0.35, 0.55, 0.4)][i_liv_m % 3])
	a.cilindro(Vector3(-6.16, 2.14, -12.62), 0.05, 0.08, 0.22,
		Color(0.85, 0.7, 0.35), 12)  # troféu
	a.caixa(Vector3(-6.16, 2.1, -13.18), Vector3(0.32, 0.2, 0.4),
		Color(0.66, 0.56, 0.42))
	# Sapateira da entrada na parede da frente da sala (leste da
	# porta, longe da rota do hall): 3 pares de sapato em cima.
	_caixa_cc0(self, "SapateiraEntradaSala",
		Vector3(2.6, 0.32, -7.28), Vector3(1.15, 0.55, 0.36),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["sapateira_entrada",
		Vector3(2.6, 0.2, -8.25), Vector2(0, 1), "z", -7.65, -1])
	for i_sap: int in 3:
		for lado_sap: float in [-0.07, 0.07]:
			a.caixa(Vector3(2.28 + float(i_sap) * 0.32 + lado_sap,
				0.66, -7.28), Vector3(0.1, 0.09, 0.27),
				[Color(0.85, 0.85, 0.88), Color(0.35, 0.35, 0.4),
				Color(0.62, 0.3, 0.26)][i_sap])
	# Quadro grande na parede da frente da sala + azul curto.
	a.caixa(Vector3(-1.8, 1.95, -6.88), Vector3(1.15, 0.8, 0.05),
		madeira_esc)
	a.caixa(Vector3(-1.8, 1.95, -6.85), Vector3(1.03, 0.68, 0.03),
		Color(0.55, 0.68, 0.62))
	a.esfera(Vector3(-2.05, 2.12, -6.83), 0.11,
		Color(0.95, 0.85, 0.6), Vector3(1, 1, 0.25), 12, 9)
	# Planta alta no canto sudeste da sala, com colisão.
	a.cilindro(Vector3(4.05, 0.28, -12.15), 0.26, 0.2, 0.56,
		Color(0.62, 0.38, 0.28), 14)
	a.viga(Vector3(4.05, 0.55, -12.15), Vector3(4.05, 1.35, -12.15),
		0.03, madeira_esc, 7)
	for i_folha_s: int in 5:
		a.esfera(Vector3(4.05 + 0.22 * cos(float(i_folha_s) * 1.26),
			1.5 + 0.12 * float(i_folha_s % 2),
			-12.15 + 0.22 * sin(float(i_folha_s) * 1.26)), 0.24,
			Color(0.24, 0.46, 0.28).darkened(
				0.05 * float(i_folha_s % 3)), Vector3.ONE, 11, 8)
	_colisao_antes("ColisaoPlantaSalaSE",
		Vector3(4.05, 0.45, -12.15), Vector3(0.52, 0.9, 0.52))
	colisoes += 1
	empurroes.append(["planta_sala_se",
		Vector3(3.3, 0.2, -12.15), Vector2(1, 0), "x", 3.65, -1])
	# Carrinho auxiliar da cozinha (parede leste, norte da mesa)
	# com tampo de granito CC0, potes e rodinhas; colisão.
	_caixa_cc0(self, "TampoGranitoCarrinhoCozinha",
		Vector3(4.15, 0.88, -12.75), Vector3(0.5, 0.05, 0.85),
		mat_granito, false)
	a.caixa(Vector3(4.15, 0.45, -12.75), Vector3(0.44, 0.8, 0.78),
		Color(0.72, 0.74, 0.76))
	for i_pote_c: int in 3:
		a.cilindro(Vector3(4.15, 1.0, -13.0 + float(i_pote_c) * 0.25),
			0.06, 0.06, 0.18,
			[Color(0.85, 0.6, 0.3), Color(0.6, 0.75, 0.45),
			Color(0.8, 0.45, 0.4)][i_pote_c], 10)
	_colisao_antes("ColisaoCarrinhoCozinha",
		Vector3(4.15, 0.45, -12.75), Vector3(0.52, 0.9, 0.88))
	colisoes += 1
	empurroes.append(["carrinho_cozinha",
		Vector3(3.35, 0.2, -12.75), Vector2(1, 0), "x", 3.7, -1])
	# Prateleira de temperos na parede sul da cozinha (flat).
	a.caixa(Vector3(2.6, 1.62, -15.36), Vector3(1.1, 0.045, 0.2),
		madeira)
	for i_temp: int in 6:
		a.cilindro(Vector3(2.18 + float(i_temp) * 0.17, 1.74, -15.36),
			0.04, 0.04, 0.16,
			[Color(0.85, 0.6, 0.3), Color(0.6, 0.75, 0.45),
			Color(0.8, 0.45, 0.4)][i_temp % 3], 9)
	# Banheiro: toalheiro com 2 toalhas na parede sul (flat).
	a.viga(Vector3(0.62, 1.45, -18.34), Vector3(1.18, 1.45, -18.34),
		0.016, metal, 6)
	for i_toalha: int in 2:
		a.caixa(Vector3(0.76 + float(i_toalha) * 0.28, 1.12, -18.32),
			Vector3(0.24, 0.62, 0.04),
			[Color(0.75, 0.82, 0.88), Color(0.88, 0.78, 0.66)][i_toalha])
	# Quarto dos pais: quadro na parede oeste + tapete de tecido
	# CC0 sobre o tapete existente (rente, sem degrau novo).
	a.caixa(Vector3(-6.36, 1.9, -16.2), Vector3(0.05, 0.7, 0.95),
		madeira_esc)
	a.caixa(Vector3(-6.33, 1.9, -16.2), Vector3(0.03, 0.58, 0.83),
		Color(0.66, 0.6, 0.52))
	_caixa_cc0(self, "TapeteTecidoQuartoPais",
		Vector3(-4.9, 0.095, -16.9), Vector3(2.6, 0.02, 2.1),
		mat_tapete, false)
	# Tapete de tecido CC0 na sala da TV (sob o sofá, rente).
	_caixa_cc0(self, "TapeteTecidoSalaTV",
		Vector3(-2.9, 0.085, -10.35), Vector3(3.2, 0.02, 2.0),
		mat_tapete, false)
	# Passadeira de tecido no corredor sul (rente ao piso).
	_caixa_cc0(self, "PassadeiraTecidoCorredor",
		Vector3(0.0, 0.085, -16.35), Vector3(2.6, 0.02, 0.85),
		mat_tapete_azul, false)
	# Estante de brinquedos/livros no quarto 3 (parede leste),
	# longe da porta da garagem; colisão própria.
	_caixa_cc0(self, "EstanteQuarto3",
		Vector3(4.18, 0.85, -16.4), Vector3(0.45, 1.7, 1.2),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["estante_quarto3",
		Vector3(3.4, 0.2, -16.4), Vector2(1, 0), "x", 3.8, -1])
	for i_brinq: int in 5:
		a.caixa(Vector3(4.14, 1.85, -16.82 + float(i_brinq) * 0.21),
			Vector3(0.26, 0.3, 0.16),
			[Color(0.85, 0.5, 0.3), Color(0.4, 0.65, 0.85),
			Color(0.9, 0.75, 0.35)][i_brinq % 3])
	# Espelho de corpo inteiro no hall térreo (parede oeste, flat).
	a.caixa(Vector3(4.63, 1.55, -11.8), Vector3(0.05, 1.7, 0.62),
		madeira_esc)
	a.caixa(Vector3(4.66, 1.55, -11.8), Vector3(0.03, 1.58, 0.5),
		Color(0.78, 0.86, 0.92))
	# Fita antiderrapante escura no focinho de cada degrau da
	# escada nova (duas eras, rente ao degrau).
	var espelho_esc: float = (3.13 - 0.065) / 18.0
	var fita_z: float = -8.05
	for lance_f: int in 2:
		for i_fita: int in 9:
			var topo_f: float = 0.065 \
				+ float(lance_f * 9 + i_fita + 1) * espelho_esc
			s.caixa(Vector3(5.52, topo_f + 0.012,
				fita_z - 0.035 - float(i_fita) * 0.24),
				Vector3(1.14, 0.014, 0.05), Color(0.2, 0.2, 0.22))
		fita_z -= 9.0 * 0.24 + 0.95
	# Rodapé da sala (oeste e frente, flat, duas eras).
	s.caixa(Vector3(-6.32, 0.14, -9.8), Vector3(0.05, 0.14, 5.2),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(-2.6, 0.14, -7.18), Vector3(7.4, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))

	# ---------- 2º ANDAR e SACADA: acabamento com física ---------
	# Estante alta do estar superior (parede oeste, entre a
	# planta e o baú da onda 3); colisão própria.
	_caixa_cc0(self, "EstanteEstarSuperiorOeste",
		Vector3(-6.18, 4.13, -9.3), Vector3(0.45, 2.0, 1.1),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["estante_estar_oeste",
		Vector3(-5.4, 3.25, -9.3), Vector2(-1, 0), "x", -5.85, 1])
	for i_liv_eo: int in 6:
		a.caixa(Vector3(-6.14, 4.85, -9.68 + float(i_liv_eo) * 0.15),
			Vector3(0.26, 0.34, 0.1),
			[Color(0.3, 0.45, 0.62), Color(0.62, 0.3, 0.26),
			Color(0.8, 0.65, 0.3)][i_liv_eo % 3])
	a.cilindro(Vector3(-6.16, 5.27, -9.55), 0.09, 0.07, 0.26,
		Color(0.45, 0.6, 0.68), 12)  # vaso no topo
	# Estante baixa encostada na divisória do estar (sul), longe
	# da leitura e da rota da janela; colisão própria. A 1ª
	# posição (x=-0,7) selava o vão da porta do quarto superior
	# p/ a cápsula — medido no QA, movida p/ oeste (x=-1,15).
	_caixa_cc0(self, "EstanteDivisoriaEstarSuperior",
		Vector3(-1.15, 3.55, -12.22), Vector3(1.3, 0.85, 0.45),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["estante_divisoria_estar",
		Vector3(-1.15, 3.25, -11.3), Vector2(0, -1), "z", -11.95, 1])
	for i_liv_de: int in 5:
		a.caixa(Vector3(-1.57 + float(i_liv_de) * 0.21, 4.14, -12.22),
			Vector3(0.16, 0.32, 0.26),
			[Color(0.62, 0.3, 0.26), Color(0.35, 0.55, 0.4),
			Color(0.3, 0.45, 0.62)][i_liv_de % 3])
	# Arquivo baixo do escritório na parede norte (leste da
	# janela ampla, fora da rota do café); colisão própria.
	_caixa_cc0(self, "ArquivoEscritorioSuperior",
		Vector3(3.65, 3.55, -7.32), Vector3(1.1, 0.85, 0.45),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["arquivo_escritorio",
		Vector3(3.35, 3.25, -8.3), Vector2(0, 1), "z", -7.8, -1])
	for i_pasta: int in 4:
		a.caixa(Vector3(3.32 + float(i_pasta) * 0.22, 4.14, -7.32),
			Vector3(0.17, 0.32, 0.3),
			[Color(0.75, 0.7, 0.6), Color(0.55, 0.65, 0.75),
			Color(0.7, 0.55, 0.45)][i_pasta % 3])
	# Quadro na parede oeste do estar + azul curto da janela
	# oeste (noite azul, prático nenhum aqui).
	a.caixa(Vector3(-6.36, 4.8, -11.9), Vector3(0.05, 0.75, 1.0),
		madeira_esc)
	a.caixa(Vector3(-6.33, 4.8, -11.9), Vector3(0.03, 0.63, 0.88),
		Color(0.5, 0.62, 0.72))
	_luz_omni(Vector3(-5.85, 4.85, -9.3), Color(0.45, 0.62, 0.95),
		0.32, 4.0, 1.7, 1, "LuzAzulEstarSuperiorOeste")
	# Tapetes de tecido CC0 no estar e no quarto superior
	# (sobre os existentes, rentes, sem degrau novo).
	_caixa_cc0(self, "TapeteTecidoEstarSuperior",
		Vector3(-1.6, 3.165, -8.9), Vector3(3.4, 0.02, 2.3),
		mat_tapete_azul, false)
	_caixa_cc0(self, "TapeteTecidoQuartoSuperior",
		Vector3(-3.4, 3.165, -13.15), Vector3(2.5, 0.02, 1.7),
		mat_tapete, false)
	# Cabeceira estofada de tecido CC0 no quarto superior.
	_caixa_cc0(self, "CabeceiraTecidoQuartoSuperior",
		Vector3(-3.4, 4.08, -14.8), Vector3(1.58, 0.85, 0.09),
		mat_tapete_azul, false)
	for i_botao: int in 6:
		a.esfera(Vector3(-4.0 + float(i_botao % 3) * 0.6,
			3.9 + float(i_botao / 3) * 0.36, -14.74), 0.025,
			Color(0.3, 0.38, 0.55), Vector3.ONE, 8, 6)
	# Luminária de mesa na escrivaninha do quarto superior
	# (prático quente curto, sem sombra).
	a.cilindro(Vector3(0.28, 3.6, -14.68), 0.05, 0.07, 0.05,
		metal, 10)
	a.viga(Vector3(0.28, 3.62, -14.68), Vector3(0.16, 3.95, -14.6),
		0.014, metal, 6)
	a.cilindro(Vector3(0.14, 3.98, -14.58), 0.05, 0.1, 0.14,
		Color(1.0, 0.86, 0.62), 12, Basis(Vector3.BACK, 0.5), false)
	_luz_omni(Vector3(0.1, 3.95, -14.5), Color(1.0, 0.8, 0.55),
		0.32, 2.6, 1.7, 1, "LuzLuminariaQuartoSuperior")
	# Balizadores azuis emissivos no patamar da escada (flat).
	for bz_bal: float in [-10.35, -10.69, -11.03]:
		e.caixa(Vector3(6.32, 2.05, bz_bal),
			Vector3(0.04, 0.09, 0.16), Color(0.55, 0.72, 1.0))
	# Quadro na parede leste da ala (chegada do 2º andar, flat).
	a.caixa(Vector3(6.34, 4.7, -9.0), Vector3(0.05, 0.7, 0.9),
		madeira_esc)
	a.caixa(Vector3(6.31, 4.7, -9.0), Vector3(0.03, 0.58, 0.78),
		Color(0.66, 0.6, 0.5))
	# Vasos suspensos com flores na grade da sacada (flat).
	for vx_susp: float in [-5.6, -2.9, 0.2]:
		a.viga(Vector3(vx_susp, 4.55, -5.9),
			Vector3(vx_susp, 4.28, -5.9), 0.008, metal, 4)
		a.cilindro(Vector3(vx_susp, 4.18, -5.9), 0.13, 0.09, 0.2,
			Color(0.62, 0.38, 0.28), 12)
		a.esfera(Vector3(vx_susp, 4.36, -5.9), 0.14,
			Color(0.26, 0.48, 0.3), Vector3.ONE, 10, 8)
		for i_flor_s: int in 3:
			a.esfera(Vector3(vx_susp - 0.08 + float(i_flor_s) * 0.08,
				4.46, -5.86), 0.035,
				[Color(0.85, 0.45, 0.5), Color(0.9, 0.7, 0.35),
				Color(0.85, 0.6, 0.75)][i_flor_s], Vector3.ONE, 8, 6)
	# Depois no 2º andar: estante do estar tombada e tapete
	# enrolado encostado na divisória.
	d.caixa(Vector3(-6.0, 3.42, -9.3), Vector3(0.45, 0.55, 1.1),
		Color(0.42, 0.36, 0.3), Basis(Vector3.UP, 0.1)
		* Basis(Vector3.BACK, 0.22))
	d.cilindro(Vector3(-1.15, 3.32, -12.25), 0.17, 0.17, 1.5,
		Color(0.5, 0.44, 0.4), 12, Basis(Vector3.BACK, PI * 0.5))

	# ---------- QUINTAL e GARAGEM com respiro --------------------
	# Floreira de tijolo CC0 na parede da frente (leste), com
	# flores; colisão própria, fora do caminho de placas.
	_caixa_cc0(self, "FloreiraTijoloQuintal",
		Vector3(3.95, 0.32, -6.6), Vector3(1.15, 0.55, 0.5),
		mat_tijolo, true)
	colisoes += 1
	empurroes.append(["floreira_quintal",
		Vector3(4.15, 0.2, -5.35), Vector2(0, -1), "z", -6.2, 1])
	for i_flor_q: int in 6:
		a.esfera(Vector3(3.52 + float(i_flor_q) * 0.17, 0.72, -6.6),
			0.11, Color(0.26, 0.48, 0.3), Vector3.ONE, 10, 8)
		a.esfera(Vector3(3.56 + float(i_flor_q) * 0.17, 0.82, -6.58),
			0.04, [Color(0.85, 0.45, 0.5), Color(0.9, 0.75, 0.35),
			Color(0.85, 0.6, 0.75)][i_flor_q % 3], Vector3.ONE, 8, 6)
	# Faixa de pedra CC0 na varanda + placas de pedra no caminho
	# lateral leste do quintal (rentes, sem colisão nova).
	for i_pedra_v: int in 3:
		_caixa_cc0(self, "PedraVarandaQuintal",
			Vector3(-3.4 + float(i_pedra_v) * 2.4, 0.075, -6.35),
			Vector3(2.3, 0.035, 0.85), mat_pedra, false)
	for pz_pedra: float in [-5.5, -4.4, -3.3]:
		_caixa_cc0(self, "PedraCaminhoLateralQuintal",
			Vector3(4.95, 0.065, pz_pedra),
			Vector3(0.95, 0.035, 0.95), mat_pedra, false)
	# Rede de descanso no quintal (fios em catenária simples,
	# sem colisão: é tecido, o corpo passa por baixo/ao lado).
	for i_fio_r: int in 7:
		var fz_r: float = -0.3 + float(i_fio_r) * 0.1
		a.tubo_curvo([Vector3(-4.55, 1.55, -3.15 + fz_r * 0.3),
			Vector3(-3.85, 1.12, -3.15 + fz_r),
			Vector3(-3.15, 1.55, -3.15 + fz_r * 0.3)],
			0.011, Color(0.82, 0.74, 0.6), 5, 12)
	a.viga(Vector3(-4.55, 0.0, -3.15), Vector3(-4.55, 1.62, -3.15),
		0.04, madeira_esc, 7)
	a.viga(Vector3(-3.15, 0.0, -3.15), Vector3(-3.15, 1.62, -3.15),
		0.04, madeira_esc, 7)
	# Cata-vento colorido no quintal (nó animado no update).
	var catavento := Node3D.new()
	catavento.name = "CataventoQuintal"
	catavento.position = Vector3(-6.05, 0.0, -5.15)
	_antes(catavento)
	add_child(catavento)
	C.cilindro(catavento, "MastroCatavento", Vector3(0, 0.95, 0),
		0.025, 0.035, 1.9, madeira_esc, false, Vector3.ZERO, 8)
	var rotor := Node3D.new()
	rotor.name = "RotorCatavento"
	rotor.position = Vector3(0, 1.95, 0.06)
	catavento.add_child(rotor)
	for i_pa: int in 6:
		var ang_pa: float = float(i_pa) * TAU / 6.0
		C.caixa(rotor, "PaCatavento",
			Vector3(cos(ang_pa) * 0.19, sin(ang_pa) * 0.19, 0),
			Vector3(0.3, 0.13, 0.02),
			[Color(0.85, 0.45, 0.4), Color(0.9, 0.75, 0.35),
			Color(0.4, 0.65, 0.85)][i_pa % 3], false,
			Vector3(0, 0, rad_to_deg(ang_pa) + 24.0))
	_onda4["rotor_catavento"] = rotor
	_onda4["anim_ref"] = rotor
	# Campainha emissiva no pilar do portão + azul curto do
	# portão (a entrada continua azul, não quente).
	e.caixa(Vector3(1.08, 1.45, -2.7), Vector3(0.09, 0.14, 0.04),
		Color(0.7, 0.85, 1.0))
	_luz_omni(Vector3(0.15, 2.5, -2.2), Color(0.5, 0.66, 1.0),
		0.32, 4.5, 1.6, 1, "LuzAzulPortaoQuintal")
	# Bicicleta encostada no muro leste do quintal (quadro de
	# vigas + rodas em anel), com colisão fina própria.
	for roda_z: float in [-5.25, -3.95]:
		_vida_anel(a, Vector3(6.12, 0.36, roda_z), 0.34,
			Color(0.16, 0.16, 0.18), "yz", 0.02)
	a.viga(Vector3(6.12, 0.36, -5.25), Vector3(6.12, 0.92, -4.85),
		0.02, Color(0.62, 0.3, 0.26), 6)
	a.viga(Vector3(6.12, 0.92, -4.85), Vector3(6.12, 0.95, -4.15),
		0.02, Color(0.62, 0.3, 0.26), 6)
	a.viga(Vector3(6.12, 0.95, -4.15), Vector3(6.12, 0.36, -3.95),
		0.02, Color(0.62, 0.3, 0.26), 6)
	a.viga(Vector3(6.12, 0.92, -4.85), Vector3(6.12, 0.42, -4.6),
		0.02, Color(0.62, 0.3, 0.26), 6)
	a.caixa(Vector3(6.12, 1.0, -4.9), Vector3(0.09, 0.05, 0.26),
		Color(0.25, 0.2, 0.18))  # selim
	a.viga(Vector3(6.0, 1.05, -4.08), Vector3(6.24, 1.05, -4.08),
		0.016, metal, 6)  # guidão
	_colisao_antes("ColisaoBicicletaQuintal",
		Vector3(6.08, 0.55, -4.6), Vector3(0.4, 1.1, 1.75))
	colisoes += 1
	empurroes.append(["bicicleta_quintal",
		Vector3(5.25, 0.2, -4.6), Vector2(1, 0), "x", 5.75, -1])
	# Garagem: painel de ferramentas na parede leste (flat) +
	# prateleira alta na parede sul com caixas (flat).
	a.caixa(Vector3(6.36, 1.55, -16.2), Vector3(0.05, 1.1, 1.3),
		Color(0.55, 0.48, 0.4))
	for i_ferr: int in 6:
		a.caixa(Vector3(6.32, 1.35 + float(i_ferr % 2) * 0.42,
			-16.68 + float(i_ferr / 2) * 0.42),
			Vector3(0.04, 0.3, 0.07),
			[Color(0.7, 0.72, 0.75), Color(0.85, 0.5, 0.3),
			Color(0.4, 0.6, 0.8)][i_ferr % 3])
	a.caixa(Vector3(5.55, 2.15, -18.3), Vector3(1.7, 0.05, 0.4),
		madeira)
	for i_caixa_g: int in 3:
		a.caixa(Vector3(5.05 + float(i_caixa_g) * 0.52, 2.38, -18.3),
			Vector3(0.44, 0.4, 0.36),
			[Color(0.66, 0.56, 0.42), Color(0.55, 0.62, 0.68),
			Color(0.72, 0.62, 0.5)][i_caixa_g])
	# Soleira de granito CC0 da garagem (rente, sem degrau).
	_caixa_cc0(self, "SoleiraGranitoGaragem",
		Vector3(5.55, 0.075, -13.95), Vector3(1.9, 0.035, 0.5),
		mat_granito, false)
	# Azul curto da garagem (janela alta, sem banho quente).
	_luz_omni(Vector3(6.0, 2.5, -15.6), Color(0.45, 0.62, 0.95),
		0.3, 4.2, 1.7, 1, "LuzAzulGaragem")
	# Depois no quintal/garagem: bicicleta tombada, floreira
	# quebrada e cata-vento caído.
	d.viga(Vector3(5.7, 0.12, -5.2), Vector3(6.15, 0.12, -4.0),
		0.02, Color(0.45, 0.3, 0.27), 6)
	d.caixa(Vector3(3.95, 0.22, -6.55), Vector3(1.05, 0.35, 0.45),
		Color(0.5, 0.36, 0.3), Basis(Vector3.UP, 0.12)
		* Basis(Vector3.BACK, 0.18))
	d.viga(Vector3(-6.05, 0.1, -5.15), Vector3(-5.5, 0.1, -4.7),
		0.025, madeira_esc, 6)

	# ---------- RUA VIVA: ponto, pipoca, árvores, vizinhos -------
	# Ponto de ônibus na calçada norte (oeste): cobertura de
	# telha CC0 em 4 postes, banco de madeira com colisão e
	# placa emissiva azul (sem texto: nomes vêm do usuário).
	_caixa_cc0(self, "CoberturaPontoOnibus",
		Vector3(-15.5, 2.62, 12.5), Vector3(3.4, 0.07, 1.5),
		mat_telha, false, Vector3(10, 0, 0))
	for poste_p: Vector3 in [Vector3(-17.0, 1.3, 12.05),
			Vector3(-14.0, 1.3, 12.05), Vector3(-17.0, 1.3, 12.95),
			Vector3(-14.0, 1.3, 12.95)]:
		a.cilindro(poste_p, 0.04, 0.04, 2.6, metal, 8)
	_caixa_cc0(self, "BancoPontoOnibus",
		Vector3(-15.5, 0.58, 12.62), Vector3(2.6, 0.09, 0.45),
		mat_madeira, false)
	a.caixa(Vector3(-15.5, 0.95, 12.86), Vector3(2.6, 0.5, 0.07),
		madeira, Basis(Vector3.RIGHT, 0.12))
	_colisao_antes("ColisaoBancoPontoOnibus",
		Vector3(-15.5, 0.55, 12.62), Vector3(2.66, 1.1, 0.6))
	colisoes += 1
	empurroes.append(["banco_ponto_onibus",
		Vector3(-15.5, 0.2, 11.45), Vector2(0, 1), "z", 12.2, -1])
	e.caixa(Vector3(-13.75, 2.35, 12.5), Vector3(0.06, 0.55, 0.8),
		Color(0.45, 0.65, 1.0))
	# Vizinho esperando sentado no ponto de ônibus.
	_vizinho(true, {"identidade": "vizinho_ponto_onibus",
		"altura": 1.72, "feminino": false,
		"pele": Color(0.62, 0.46, 0.34),
		"camisa": Color(0.62, 0.45, 0.3),
		"calca": Color(0.32, 0.34, 0.4),
		"cabelo": Color(0.15, 0.12, 0.1),
		"estilo_cabelo": "curto", "idade": 0.45},
		Vector3(-16.1, 0.12, 12.62), 180.0, "sentado", [], 0.0, true)
	# Carrinho de pipoca na calçada sul (leste da rota das
	# crianças): vidro, pipoca amarela, toldo e rodas.
	a.caixa(Vector3(10.5, 0.62, 0.35), Vector3(1.15, 0.85, 0.65),
		Color(0.78, 0.3, 0.28))
	a.caixa(Vector3(10.5, 1.32, 0.35), Vector3(1.05, 0.55, 0.58),
		Color(0.82, 0.9, 0.94))
	a.caixa(Vector3(10.5, 1.18, 0.35), Vector3(0.95, 0.28, 0.5),
		Color(0.95, 0.85, 0.55))  # pipoca
	a.caixa(Vector3(10.5, 1.78, 0.35), Vector3(1.35, 0.06, 0.85),
		Color(0.85, 0.45, 0.4), Basis(Vector3.RIGHT, 0.08))
	for roda_p: Vector3 in [Vector3(10.05, 0.22, 0.35),
			Vector3(10.95, 0.22, 0.35)]:
		a.cilindro(roda_p, 0.22, 0.22, 0.06,
			Color(0.2, 0.2, 0.22), 14, Basis(Vector3.BACK, PI * 0.5))
	_colisao_antes("ColisaoCarrinhoPipoca",
		Vector3(10.5, 0.7, 0.35), Vector3(1.25, 1.4, 0.75))
	colisoes += 1
	empurroes.append(["carrinho_pipoca",
		Vector3(10.5, 0.2, 1.35), Vector2(0, -1), "z", 0.85, 1])
	# Vaporzinho do carrinho de pipoca (partículas só-antes).
	var vapor := _particulas_esfera(self, "VaporPipocaRua",
		Vector3(10.5, 1.95, 0.35), 10, 1.6, 14.0,
		Color(0.9, 0.92, 0.96, 0.35), 0.05, 8,
		Vector3(0, 1, 0), 18.0, 0.12, 0.3,
		Vector3(0, 0.25, 0), 0.6, 1.6)
	_antes(vapor)
	# Bicicleta estacionada no paraciclo da calçada sul.
	for roda_b: float in [7.25, 7.95]:
		_vida_anel(a, Vector3(roda_b, 0.36, 0.42), 0.34,
			Color(0.16, 0.16, 0.18), "xy", 0.02)
	a.viga(Vector3(7.25, 0.36, 0.42), Vector3(7.55, 0.9, 0.42),
		0.02, Color(0.35, 0.55, 0.68), 6)
	a.viga(Vector3(7.55, 0.9, 0.42), Vector3(7.88, 0.92, 0.42),
		0.02, Color(0.35, 0.55, 0.68), 6)
	a.viga(Vector3(7.88, 0.92, 0.42), Vector3(7.95, 0.36, 0.42),
		0.02, Color(0.35, 0.55, 0.68), 6)
	# Árvores de verdade nos 3 canteiros da calçada norte
	# (tronco + copa; a colisão do canteiro já bloqueia).
	for cx_arv: float in [-12.0, 0.0, 12.0]:
		s.viga(Vector3(cx_arv, 0.25, 12.45),
			Vector3(cx_arv + 0.12, 2.5, 12.4), 0.11,
			Color(0.38, 0.28, 0.2), 8)
		a.esfera(Vector3(cx_arv + 0.15, 3.25, 12.4), 1.15,
			Color(0.2, 0.42, 0.24), Vector3(1.15, 0.85, 1.0), 14, 10)
		a.esfera(Vector3(cx_arv - 0.65, 2.85, 12.55), 0.75,
			Color(0.24, 0.48, 0.28), Vector3.ONE, 12, 9)
		a.esfera(Vector3(cx_arv + 0.85, 2.95, 12.3), 0.7,
			Color(0.22, 0.45, 0.26), Vector3.ONE, 12, 9)
	# Jardineiras de tijolo na calçada sul (oeste e leste, fora
	# da faixa de passeio), com colisão baixa.
	for jx_rua: float in [-14.0, 14.0]:
		_caixa_cc0(self, "JardineiraCalcadaSul",
			Vector3(jx_rua, 0.32, 0.32), Vector3(1.6, 0.5, 0.55),
			mat_tijolo, true)
		colisoes += 1
		for i_flor_r: int in 5:
			a.esfera(Vector3(jx_rua - 0.56 + float(i_flor_r) * 0.28,
				0.68, 0.32), 0.13, Color(0.26, 0.48, 0.3),
				Vector3.ONE, 10, 8)
			a.esfera(Vector3(jx_rua - 0.52 + float(i_flor_r) * 0.28,
				0.78, 0.34), 0.04,
				[Color(0.85, 0.45, 0.5), Color(0.9, 0.75, 0.35),
				Color(0.85, 0.6, 0.75)][i_flor_r % 3],
				Vector3.ONE, 8, 6)
	# Poste azul a leste (poste + braço + luminária emissiva +
	# luz curta sem sombra): a rua continua azul dos dois lados.
	a.cilindro(Vector3(16.8, 2.6, 11.9), 0.07, 0.09, 5.2, metal, 10)
	a.viga(Vector3(16.8, 5.15, 11.9), Vector3(16.8, 5.35, 10.9),
		0.035, metal, 7)
	e.caixa(Vector3(16.8, 5.32, 10.82), Vector3(0.22, 0.09, 0.42),
		Color(0.72, 0.84, 1.0))
	_colisao_antes("ColisaoPosteRuaLeste",
		Vector3(16.8, 1.4, 11.9), Vector3(0.3, 2.8, 0.3))
	colisoes += 1
	_luz_omni(Vector3(16.8, 5.2, 10.6), Color(0.62, 0.74, 1.0),
		0.5, 9.5, 1.5, 1, "LuzAzulPosteRuaLeste")
	# Trecho de pedra CC0 na calçada sul em frente à casa
	# (rente ao concreto, sem degrau) + soleira de granito do
	# portão.
	_caixa_cc0(self, "PedraCalcadaSulFrenteCasa",
		Vector3(0.15, 0.135, 0.95), Vector3(3.6, 0.03, 1.5),
		mat_pedra, false)
	_caixa_cc0(self, "SoleiraGranitoPortao",
		Vector3(0.15, 0.09, -2.9), Vector3(1.7, 0.04, 0.55),
		mat_granito, false)
	# Vizinha varrendo a calçada sul a oeste (rotina curta).
	_vizinho(true, {"identidade": "vizinha_varrendo_rua",
		"altura": 1.58, "feminino": true,
		"pele": Color(0.66, 0.5, 0.38),
		"camisa": Color(0.72, 0.55, 0.35),
		"calca": Color(0.45, 0.42, 0.5),
		"cabelo": Color(0.25, 0.18, 0.12),
		"estilo_cabelo": "preso", "idade": 0.6},
		Vector3(-11.5, 0.12, 0.85), 95.0, "varrer", [], 0.0, true)
	# Poça com reflexo azul na calçada sul (plano translúcido).
	var mat_poca := StandardMaterial3D.new()
	mat_poca.albedo_color = Color(0.55, 0.7, 1.0, 0.18)
	mat_poca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var poca_sul := MeshInstance3D.new()
	poca_sul.name = "PocaReflexoAzulCalcadaSul"
	var plano_poca := PlaneMesh.new()
	plano_poca.size = Vector2(2.2, 1.0)
	poca_sul.mesh = plano_poca
	poca_sul.material_override = mat_poca
	poca_sul.position = Vector3(-6.5, 0.145, 1.0)
	poca_sul.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_antes(poca_sul)
	add_child(poca_sul)
	# Depois na rua: cobertura do ponto quebrada, carrinho de
	# pipoca tombado e copa caída no canteiro central.
	d.caixa(Vector3(-15.5, 2.3, 12.55), Vector3(3.2, 0.07, 1.4),
		Color(0.5, 0.36, 0.28), Basis(Vector3.RIGHT, 0.35)
		* Basis(Vector3.BACK, 0.1))
	d.caixa(Vector3(10.5, 0.55, 0.5), Vector3(1.15, 0.85, 0.65),
		Color(0.5, 0.36, 0.34), Basis(Vector3.UP, 0.2)
		* Basis(Vector3.BACK, 0.45))
	d.esfera(Vector3(0.4, 0.55, 12.3), 0.95,
		Color(0.36, 0.42, 0.3), Vector3(1.2, 0.55, 1.0), 12, 9)

	_onda4["colisoes_novas"] = colisoes
	_onda4["empurroes"] = empurroes

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesmo padrão das ondas 2-3.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda4AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda4Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 60.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda4Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 95.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda4DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda4Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 60.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.32
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda4Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 120.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda4["mat_emissivo"] = mat_emissivo


## Animação da onda 4 (só antes): cata-vento do quintal girando
## com rajadas e emissivo da camada respirando devagar.
func _atualizar_onda4(_delta: float) -> void:
	if not era_antes or _onda4.is_empty():
		return
	var t: float = _tempo
	var rotor := _onda4.get("rotor_catavento") as Node3D
	if rotor != null and is_instance_valid(rotor):
		rotor.rotation.z = t * (2.6 + 1.1 * sin(t * 0.7))
	var mat_e := _onda4.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.32 + 0.05 * sin(t * 2.1 + 1.0)


## ================================================================
## ONDA 5 CASA/RUA/FÍSICA (operação 24h,
## docs/atualizacoes-24h-casa5.md)
## Aprofunda sem repetir as ondas 1-4: 3 texturas CC0 novas
## (couro, mármore, veludo — só .b64.txt no repo, o loader
## decodifica), sala com puff de couro e mesinha de mármore,
## corredor sul com azul de janela, 2º andar com chaise de couro
## e almofadas de veludo no banco da janela ampla, quintal com
## fonte e churrasqueira, garagem com compressor e LED azul na
## bancada, rua viva com banco de mármore, totem-relógio, gato
## no muro, bandeirinhas e faixa de pedestres. Detalhe miúdo em
## 4 malhas fundidas por era; colisão só onde o corpo encosta e
## fora das rotas (QA com player real). Roteiro/falas intactos,
## âncoras preservadas, continuam exatamente 10 inspecionáveis.
var _onda5: Dictionary = {}


func _casa_rua_24h_onda5() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes (relógio/LED/arandelas)
	var colisoes: int = 0
	var empurroes: Array = []

	# ---------- Texturas CC0 novas em superfícies existentes ------
	var superficies: Dictionary = {
		"SofaAntes": ["couro_sofa", Color(0.85, 0.72, 0.6), 1.1, 0.25],
		"TampoBancada": ["marmore_bancada",
			Color(0.95, 0.95, 0.97), 1.0, 0.12],
		"CortinaJanelaAmpla": ["veludo_cortina",
			Color(0.55, 0.62, 0.9), 1.4, 0.2],
		"MesinhaSofa": ["marmore_bancada",
			Color(0.92, 0.92, 0.94), 1.2, 0.12],
	}
	var aplicadas: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if not superficies.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var cfg: Array = superficies[rotulo]
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		var dims: Array = [tam.x, tam.y, tam.z]
		dims.sort()
		var rep: float = float(cfg[2])
		var escala := Vector2(
			maxf(float(dims[2]) * rep, 0.4),
			maxf(float(dims[1]) * rep, 0.4))
		mi.material_override = _material_cc0(String(cfg[0]),
			cfg[1] as Color, escala, float(cfg[3]))
		aplicadas += 1
	_onda5["superficies_cc0"] = aplicadas

	var mat_couro: Material = _material_cc0("couro_sofa",
		Color(0.9, 0.78, 0.66), Vector2(1.6, 1.6), 0.25)
	var mat_couro_azul: Material = _material_cc0("couro_sofa",
		Color(0.5, 0.62, 0.88), Vector2(1.6, 1.6), 0.25)
	var mat_marmore: Material = _material_cc0("marmore_bancada",
		Color(0.97, 0.97, 0.99), Vector2(1.3, 1.3), 0.12)
	var mat_veludo: Material = _material_cc0("veludo_cortina",
		Color(0.62, 0.5, 0.85), Vector2(1.8, 1.8), 0.2)
	var mat_veludo_azul: Material = _material_cc0("veludo_cortina",
		Color(0.5, 0.64, 0.95), Vector2(1.8, 1.8), 0.2)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.95, 0.9, 0.86), Vector2(2.0, 0.9), 0.35)
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.95, 0.93, 0.9), Vector2(1.6, 1.6), 0.3)
	var mat_madeira: Material = _material_cc0("madeira_mesa",
		Color(0.95, 0.88, 0.8), Vector2(1.8, 0.9), 0.3)

	# ---------- TÉRREO: sala espaçosa ganha assento e apoio -------
	# Puff de couro CC0 junto à parede da frente (oeste), com
	# almofada de veludo em cima; colisão própria, fora da rota
	# sala->hall (que passa a leste, z=-8,15).
	_caixa_cc0(self, "PuffCouroSala",
		Vector3(-4.6, 0.3, -7.85), Vector3(0.66, 0.52, 0.66),
		mat_couro, true)
	colisoes += 1
	empurroes.append(["puff_couro_sala",
		Vector3(-4.6, 0.2, -8.85), Vector2(0, 1), "z", -8.35, -1])
	_caixa_cc0(self, "AlmofadaVeludoPuff",
		Vector3(-4.6, 0.62, -7.85), Vector3(0.52, 0.13, 0.52),
		mat_veludo, false)
	# Mesinha lateral de mármore CC0 na área livre a leste do sofá, com livro
	# e xícara decorativa; colisão própria.
	_caixa_cc0(self, "TampoMarmoreMesinhaSala",
		Vector3(0.9, 0.56, -8.5), Vector3(0.56, 0.05, 0.56),
		mat_marmore, false)
	a.cilindro(Vector3(0.9, 0.27, -8.5), 0.035, 0.05, 0.54,
		metal, 10)
	a.cilindro(Vector3(0.9, 0.03, -8.5), 0.2, 0.22, 0.05,
		metal, 14)
	a.livro(Vector3(0.82, 0.61, -8.58), Vector3(0.24, 0.04, 0.17),
		Color(0.35, 0.5, 0.62), Basis(Vector3.UP, 0.4))
	a.cilindro(Vector3(1.05, 0.63, -8.35), 0.04, 0.032, 0.08,
		Color(0.92, 0.9, 0.86), 12)
	_colisao_antes("ColisaoMesinhaMarmoreSala",
		Vector3(0.9, 0.45, -8.5), Vector3(0.6, 0.9, 0.6))
	colisoes += 1
	empurroes.append(["mesinha_marmore_sala",
		Vector3(0.9, 0.2, -9.45), Vector2(0, 1), "z", -9.0, -1])
	# Painel de veludo CC0 na parede oeste da sala (norte da
	# leitura), flat: cor e textura sem comer espaço.
	_caixa_cc0(self, "PainelVeludoSalaOeste",
		Vector3(-6.4, 1.85, -8.15), Vector3(0.06, 1.55, 1.05),
		mat_veludo_azul, false)
	a.caixa(Vector3(-6.42, 2.66, -8.15), Vector3(0.05, 0.07, 1.15),
		madeira_esc)
	a.caixa(Vector3(-6.42, 1.04, -8.15), Vector3(0.05, 0.07, 1.15),
		madeira_esc)
	# Suporte de panelas suspenso sobre a mesa da cozinha
	# (alto, flat): aro de metal + 4 panelas penduradas.
	_vida_anel(a, Vector3(3.1, 2.32, -13.4), 0.42, metal, "xz", 0.018)
	for i_panela: int in 4:
		var ang_p: float = float(i_panela) * TAU / 4.0 + 0.4
		var px_p: float = 3.1 + cos(ang_p) * 0.42
		var pz_p: float = -13.4 + sin(ang_p) * 0.42
		a.viga(Vector3(px_p, 2.32, pz_p), Vector3(px_p, 2.12, pz_p),
			0.008, metal, 4)
		a.cilindro(Vector3(px_p, 2.02, pz_p), 0.11, 0.09, 0.16,
			[Color(0.72, 0.74, 0.76), Color(0.62, 0.35, 0.3),
			Color(0.4, 0.55, 0.68), Color(0.75, 0.68, 0.55)][i_panela], 14)
	a.viga(Vector3(3.1, 2.32, -13.4), Vector3(3.1, 2.85, -13.4),
		0.012, metal, 5)
	# Corredor sul: arandelas azuis emissivas + azul curto de
	# janela (noite azul, nenhum banho quente no corredor).
	for ax_ar: float in [-0.95, 0.95]:
		e.caixa(Vector3(ax_ar, 2.15, -16.62),
			Vector3(0.3, 0.09, 0.05), Color(0.6, 0.76, 1.0))
	_luz_omni(Vector3(0.0, 2.25, -16.35), Color(0.45, 0.62, 0.95),
		0.3, 3.4, 1.7, 1, "LuzAzulCorredorSul")
	# Passadeira de tecido no bolso do hall da escada (rente).
	_caixa_cc0(self, "PassadeiraHallEscada",
		Vector3(5.52, 0.08, -7.62), Vector3(1.08, 0.02, 0.78),
		_material_cc0("tapete_tecido", Color(0.55, 0.66, 0.9),
			Vector2(1.6, 1.2), 0.2), false)
	# Rodapé da cozinha (parede leste) e do quarto do Marley
	# (parede oeste), flat, duas eras.
	s.caixa(Vector3(4.42, 0.14, -13.6), Vector3(0.05, 0.14, 3.4),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(-6.42, 0.14, -13.6), Vector3(0.05, 0.14, 3.2),
		Color(0.8, 0.76, 0.68))
	# Prateleira do banheiro com 3 frascos (parede leste, flat).
	a.caixa(Vector3(1.42, 1.72, -17.6), Vector3(0.2, 0.04, 0.85),
		madeira)
	for i_frasco: int in 3:
		a.cilindro(Vector3(1.42, 1.85, -17.85 + float(i_frasco) * 0.26),
			0.045, 0.045, 0.2,
			[Color(0.55, 0.75, 0.85), Color(0.9, 0.8, 0.6),
			Color(0.65, 0.85, 0.65)][i_frasco], 10)

	# ---------- 2º ANDAR: chaise, veludo e mármore ---------------
	# Chaise de couro azul CC0 encostada na parede oeste do
	# estar (norte da estante da onda 4), encosto inclinado e
	# almofada de veludo; colisão própria, fora da rota da
	# janela (que passa pelo centro, x=0,45).
	_caixa_cc0(self, "ChaiseCouroEstarSuperior",
		Vector3(-5.92, 3.42, -7.95), Vector3(0.92, 0.52, 1.55),
		mat_couro_azul, true)
	colisoes += 1
	empurroes.append(["chaise_estar_superior",
		Vector3(-4.85, 3.25, -7.95), Vector2(-1, 0), "x", -5.35, 1])
	_caixa_cc0(self, "EncostoChaiseEstarSuperior",
		Vector3(-5.92, 3.85, -8.62), Vector3(0.92, 0.75, 0.16),
		mat_couro_azul, false, Vector3(-14, 0, 0))
	_caixa_cc0(self, "AlmofadaVeludoChaise",
		Vector3(-5.92, 3.76, -8.35), Vector3(0.55, 0.14, 0.45),
		mat_veludo, false)
	# Almofadas de veludo no banco sob a janela ampla (flat,
	# sobre o banco existente): o canto do café ganha tecido.
	for ax_alm: float in [0.78, 2.02]:
		_caixa_cc0(self, "AlmofadaVeludoBancoJanela",
			Vector3(ax_alm, 3.66, -8.32), Vector3(0.52, 0.15, 0.42),
			mat_veludo_azul, false)
	# Tampo de mármore CC0 sobre a mesinha da leitura superior.
	_caixa_cc0(self, "TampoMarmoreLeituraSuperior",
		Vector3(-4.85, 3.665, -12.15), Vector3(0.54, 0.035, 0.54),
		mat_marmore, false)
	# Painel de veludo na parede norte do escritório, acima do
	# arquivo da onda 4 (flat).
	_caixa_cc0(self, "PainelVeludoEscritorioSuperior",
		Vector3(3.85, 4.85, -7.14), Vector3(1.25, 1.05, 0.06),
		mat_veludo, false)
	# Arandela azul + azul curto no quarto superior (janela sul
	# tinge o quarto; prático quente continua sendo o abajur).
	e.caixa(Vector3(-5.9, 4.95, -13.2), Vector3(0.05, 0.3, 0.09),
		Color(0.6, 0.76, 1.0))
	_luz_omni(Vector3(-5.7, 4.85, -13.2), Color(0.45, 0.62, 0.95),
		0.28, 3.0, 1.7, 1, "LuzAzulQuartoSuperior")
	# Rodapé do quarto superior (parede oeste e divisória).
	s.caixa(Vector3(-6.42, 3.2, -13.9), Vector3(0.05, 0.14, 2.6),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(-3.4, 3.2, -12.66), Vector3(5.6, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))
	# Depois no 2º andar: chaise tombada e almofada caída.
	d.caixa(Vector3(-5.85, 3.4, -7.95), Vector3(0.92, 0.5, 1.5),
		Color(0.42, 0.46, 0.55), Basis(Vector3.UP, 0.14)
		* Basis(Vector3.BACK, 0.3))
	d.caixa(Vector3(1.4, 3.22, -8.1), Vector3(0.52, 0.13, 0.42),
		Color(0.45, 0.42, 0.5), Basis(Vector3.UP, 0.5))

	# ---------- QUINTAL e GARAGEM --------------------------------
	# Fonte de pedra CC0 com bacia de mármore no quintal oeste
	# (longe da rede e do caminho de placas), água azulada e
	# azul curto; colisão própria.
	_caixa_cc0(self, "BaseFonteQuintal",
		Vector3(-5.6, 0.22, -4.55), Vector3(0.95, 0.44, 0.95),
		mat_pedra, true)
	colisoes += 1
	empurroes.append(["fonte_quintal",
		Vector3(-4.65, 0.2, -4.55), Vector2(-1, 0), "x", -5.05, 1])
	_caixa_cc0(self, "BaciaMarmoreFonteQuintal",
		Vector3(-5.6, 0.52, -4.55), Vector3(1.05, 0.12, 1.05),
		mat_marmore, false)
	a.cilindro(Vector3(-5.6, 0.72, -4.55), 0.09, 0.13, 0.34,
		Color(0.82, 0.8, 0.76), 12)
	a.cilindro(Vector3(-5.6, 0.58, -4.55), 0.42, 0.42, 0.03,
		Color(0.45, 0.62, 0.85), 18)  # água
	a.esfera(Vector3(-5.6, 0.95, -4.55), 0.07,
		Color(0.7, 0.82, 0.95), Vector3(1, 1.4, 1), 10, 8)
	_luz_omni(Vector3(-5.6, 1.25, -4.55), Color(0.5, 0.66, 1.0),
		0.3, 3.6, 1.7, 1, "LuzAzulFonteQuintal")
	# Churrasqueira de tijolo CC0 junto ao muro da frente
	# (leste, longe do portão e da bicicleta), grelha e
	# chaminé; colisão própria.
	_caixa_cc0(self, "ChurrasqueiraTijoloQuintal",
		Vector3(5.85, 0.55, -2.2), Vector3(0.95, 1.1, 0.62),
		mat_tijolo, true)
	colisoes += 1
	empurroes.append(["churrasqueira_quintal",
		Vector3(5.85, 0.2, -3.3), Vector2(0, 1), "z", -2.8, -1])
	a.caixa(Vector3(5.85, 0.82, -2.52), Vector3(0.7, 0.42, 0.05),
		Color(0.18, 0.16, 0.15))  # boca
	for i_grelha: int in 5:
		a.viga(Vector3(5.58 + float(i_grelha) * 0.135, 0.68, -2.56),
			Vector3(5.58 + float(i_grelha) * 0.135, 0.68, -2.34),
			0.008, metal, 4)
	a.cilindro(Vector3(5.85, 1.42, -2.2), 0.14, 0.2, 0.65,
		Color(0.62, 0.42, 0.34), 12)  # chaminé
	# Fumaça fina da churrasqueira (partículas só-antes).
	var fumaca := _particulas_esfera(self, "FumacaChurrasqueira",
		Vector3(5.85, 1.85, -2.2), 8, 2.2, 14.0,
		Color(0.85, 0.87, 0.92, 0.3), 0.05, 8,
		Vector3(0, 1, 0), 14.0, 0.1, 0.24,
		Vector3(0.04, 0.3, 0), 0.5, 1.7)
	_antes(fumaca)
	# Garagem: compressor de ar no canto sudeste (sob a
	# prateleira alta, fora da faixa norte), mangueira enrolada
	# e LED azul emissivo sob a prateleira da bancada.
	a.cilindro(Vector3(6.02, 0.42, -17.95), 0.26, 0.26, 0.62,
		Color(0.68, 0.32, 0.28), 16, Basis(Vector3.RIGHT, PI * 0.5))
	a.caixa(Vector3(6.02, 0.78, -17.95), Vector3(0.34, 0.2, 0.5),
		metal)
	_vida_anel(a, Vector3(5.68, 0.55, -17.95), 0.17,
		Color(0.25, 0.4, 0.62), "yz", 0.022)
	_colisao_antes("ColisaoCompressorGaragem",
		Vector3(6.0, 0.45, -17.95), Vector3(0.62, 0.92, 0.72))
	colisoes += 1
	empurroes.append(["compressor_garagem",
		Vector3(5.15, 0.2, -17.95), Vector2(1, 0), "x", 5.6, -1])
	e.caixa(Vector3(6.3, 1.62, -14.3), Vector3(0.04, 0.05, 1.15),
		Color(0.6, 0.78, 1.0))  # LED azul da bancada
	# Depois no quintal/garagem: fonte seca e churrasqueira
	# rachada (bloco caído ao lado).
	d.cilindro(Vector3(-5.6, 0.6, -4.55), 0.4, 0.4, 0.04,
		Color(0.5, 0.47, 0.42), 16)
	d.caixa(Vector3(5.35, 0.18, -2.75), Vector3(0.5, 0.32, 0.4),
		Color(0.5, 0.38, 0.32), Basis(Vector3.UP, 0.4)
		* Basis(Vector3.BACK, 0.2))

	# ---------- RUA VIVA: banco, relógio, gato, festa ------------
	# Banco de mármore CC0 na calçada sul (oeste, fora da faixa
	# de passeio z=1,05), com vizinha sentada olhando a rua.
	_caixa_cc0(self, "BancoMarmoreCalcadaSul",
		Vector3(-8.8, 0.48, 0.35), Vector3(1.85, 0.14, 0.52),
		mat_marmore, false)
	for pe_banco: float in [-9.55, -8.05]:
		_caixa_cc0(self, "PeBancoMarmoreCalcadaSul",
			Vector3(pe_banco, 0.22, 0.35), Vector3(0.18, 0.42, 0.46),
			mat_pedra, false)
	_colisao_antes("ColisaoBancoMarmoreCalcadaSul",
		Vector3(-8.8, 0.4, 0.35), Vector3(1.9, 0.82, 0.58))
	colisoes += 1
	empurroes.append(["banco_marmore_calcada_sul",
		Vector3(-8.8, 0.25, 1.45), Vector2(0, -1), "z", 0.95, 1])
	_vizinho(true, {"identidade": "vizinha_banco_marmore",
		"altura": 1.62, "feminino": true,
		"pele": Color(0.58, 0.44, 0.34),
		"camisa": Color(0.45, 0.62, 0.55),
		"calca": Color(0.4, 0.38, 0.45),
		"cabelo": Color(0.2, 0.14, 0.1),
		"estilo_cabelo": "preso", "idade": 0.5},
		Vector3(-9.15, 0.14, 0.35), 0.0, "sentado", [], 0.0, true)
	# Totem-relógio na calçada norte (leste): poste de madeira
	# CC0, caixa do relógio com mostrador emissivo azul e azul
	# curto; colisão própria, fora da faixa de passeio.
	_caixa_cc0(self, "PosteTotemRelogioRua",
		Vector3(8.5, 1.6, 12.55), Vector3(0.16, 3.2, 0.16),
		mat_madeira, true)
	colisoes += 1
	empurroes.append(["totem_relogio_rua",
		Vector3(8.5, 0.25, 11.45), Vector2(0, 1), "z", 12.15, -1])
	a.caixa(Vector3(8.5, 3.35, 12.55), Vector3(0.72, 0.72, 0.18),
		madeira_esc)
	e.cilindro(Vector3(8.5, 3.35, 12.44), 0.27, 0.27, 0.04,
		Color(0.78, 0.88, 1.0), 20, Basis(Vector3.RIGHT, PI * 0.5))
	a.viga(Vector3(8.5, 3.35, 12.41), Vector3(8.5, 3.52, 12.41),
		0.016, Color(0.16, 0.2, 0.3), 5)  # ponteiro hora
	a.viga(Vector3(8.5, 3.35, 12.41), Vector3(8.66, 3.42, 12.41),
		0.012, Color(0.16, 0.2, 0.3), 5)  # ponteiro minuto
	_luz_omni(Vector3(8.5, 3.3, 11.9), Color(0.62, 0.74, 1.0),
		0.42, 6.5, 1.6, 1, "LuzAzulTotemRelogioRua")
	# Gato sentado no muro da frente (oeste do portão), rabo
	# balançando no update; sem colisão (está sobre o muro).
	var gato := Node3D.new()
	gato.name = "GatoMuroFrente"
	gato.position = Vector3(-3.5, 1.32, -2.9)
	_antes(gato)
	add_child(gato)
	C.esfera(gato, "CorpoGato", Vector3(0, 0.16, 0), 0.16,
		Color(0.32, 0.3, 0.32), Vector3(1.15, 0.95, 0.85), false,
		0.95, "", 14)
	C.esfera(gato, "CabecaGato", Vector3(0.16, 0.34, 0), 0.105,
		Color(0.36, 0.34, 0.36), Vector3.ONE, false, 0.95, "", 14)
	for orelha_z: float in [-0.06, 0.06]:
		C.caixa(gato, "OrelhaGato", Vector3(0.14, 0.46, orelha_z),
			Vector3(0.05, 0.09, 0.04), Color(0.3, 0.28, 0.3),
			false, Vector3(0, 0, -12))
	var rabo_gato := Node3D.new()
	rabo_gato.name = "RaboGato"
	rabo_gato.position = Vector3(-0.17, 0.1, 0)
	gato.add_child(rabo_gato)
	C.cilindro(rabo_gato, "RaboGatoMalha", Vector3(-0.14, 0.08, 0),
		0.018, 0.028, 0.34, Color(0.32, 0.3, 0.32), false,
		Vector3(0, 0, 62), 8)
	_onda5["rabo_gato"] = rabo_gato
	_onda5["anim_ref"] = rabo_gato
	# Bandeirinhas coloridas sobre a calçada norte (fio em
	# catenária + 15 triângulos, flat, só antes).
	var cores_festa: Array = [Color(0.85, 0.45, 0.4),
		Color(0.9, 0.75, 0.35), Color(0.4, 0.65, 0.85),
		Color(0.45, 0.75, 0.5), Color(0.85, 0.6, 0.75)]
	var pts_fio: Array = []
	for i_fio: int in 16:
		var fx: float = -6.0 + float(i_fio) * 0.8
		var fy: float = 3.35 - 0.55 * sin(PI * float(i_fio) / 15.0)
		pts_fio.append(Vector3(fx, fy, 12.15))
	_vida_viga(a, pts_fio, 0.008, Color(0.25, 0.25, 0.28), 4)
	for i_band: int in 15:
		var p0: Vector3 = pts_fio[i_band]
		var p1: Vector3 = pts_fio[i_band + 1]
		var meio: Vector3 = (p0 + p1) * 0.5 + Vector3(0, -0.3, 0)
		a.tri(p0 + Vector3(0.06, -0.01, 0),
			p1 + Vector3(-0.06, -0.01, 0), meio,
			cores_festa[i_band % 5])
	# Faixa de pedestres (zebra) no asfalto em frente ao portão,
	# rente ao asfalto, sem colisão: o tráfego passa por cima.
	for i_zebra: int in 6:
		s.caixa(Vector3(0.15, 0.145, 2.6 + float(i_zebra) * 1.25),
			Vector3(2.4, 0.012, 0.55), Color(0.82, 0.84, 0.86))
	# Vizinho passeando na calçada sul leste (ida e volta longe
	# do carrinho de pipoca, que fica em x=10,5).
	_vizinho(true, {"identidade": "vizinho_passeio_calcada_sul",
		"altura": 1.78, "feminino": false,
		"pele": Color(0.5, 0.38, 0.28),
		"camisa": Color(0.7, 0.55, 0.35),
		"calca": Color(0.35, 0.4, 0.5),
		"cabelo": Color(0.12, 0.1, 0.08),
		"estilo_cabelo": "curto", "idade": 0.35},
		Vector3(13.0, 0.12, 1.05), 90.0, "passeando",
		[Vector3(18.5, 0.12, 1.05), Vector3(13.0, 0.12, 1.05)],
		0.0, true)
	# Depois na rua: banco de mármore quebrado, totem caído e
	# bandeirinhas no chão da calçada norte.
	d.caixa(Vector3(-8.8, 0.3, 0.45), Vector3(1.7, 0.14, 0.52),
		Color(0.62, 0.6, 0.58), Basis(Vector3.UP, 0.16)
		* Basis(Vector3.BACK, 0.22))
	d.caixa(Vector3(8.9, 0.25, 12.4), Vector3(0.7, 0.7, 0.18),
		Color(0.45, 0.38, 0.32), Basis(Vector3.UP, 0.3)
		* Basis(Vector3.RIGHT, 1.2))
	for i_band_d: int in 5:
		d.caixa(Vector3(-4.5 + float(i_band_d) * 1.6, 0.16, 12.1),
			Vector3(0.34, 0.015, 0.26),
			cores_festa[i_band_d % 5], Basis(Vector3.UP,
				0.4 * float(i_band_d)))

	_onda5["colisoes_novas"] = colisoes
	_onda5["empurroes"] = empurroes

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesmo padrão das ondas 2-4.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda5AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda5Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 60.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda5Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 95.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda5DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda5Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 60.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.32
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda5Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 120.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda5["mat_emissivo"] = mat_emissivo


## Animação da onda 5 (só antes): rabo do gato no muro
## balançando e emissivo da camada respirando devagar.
func _atualizar_onda5(_delta: float) -> void:
	if not era_antes or _onda5.is_empty():
		return
	var t: float = _tempo
	var rabo := _onda5.get("rabo_gato") as Node3D
	if rabo != null and is_instance_valid(rabo):
		rabo.rotation.y = 0.55 * sin(t * 1.9)
		rabo.rotation.z = 0.18 * sin(t * 3.1 + 0.7)
	var mat_e := _onda5.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.32 + 0.05 * sin(t * 2.4 + 0.5)


## ================================================================
## ONDA 6 CASA/RUA/FÍSICA (operação 24h,
## docs/atualizacoes-24h-casa6.md)
## Aprofunda sem repetir as ondas 1-5: 3 texturas CC0 novas
## (chapa de metal, jeans, deck de madeira — só .b64.txt no
## repo), baú jeans na sala, puff jeans no estar
## superior, banco de deck no quintal com vizinho sentado,
## caixa de ferramentas de metal na garagem, paraciclo e
## lixeira de metal nas calçadas, cata-vento girando no
## quintal. Detalhe miúdo em 4 malhas fundidas por era;
## colisão só onde o corpo encosta e fora das rotas (QA com
## player real). Roteiro/falas intactos, âncoras preservadas,
## continuam exatamente 10 inspecionáveis.
var _onda6: Dictionary = {}


func _casa_rua_24h_onda6() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []

	# ---------- Texturas CC0 novas em superfícies existentes ------
	var superficies: Dictionary = {
		"DeckSacada": ["deck_madeira",
			Color(0.95, 0.88, 0.8), 1.2, 0.3],
		"PortaoGaragemAntes": ["metal_chapa",
			Color(0.8, 0.84, 0.9), 1.4, 0.2],
	}
	var aplicadas: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if not superficies.has(rotulo) or not (mi.mesh is BoxMesh):
			continue
		var cfg: Array = superficies[rotulo]
		var tam: Vector3 = (mi.mesh as BoxMesh).size
		var dims: Array = [tam.x, tam.y, tam.z]
		dims.sort()
		var rep: float = float(cfg[2])
		var escala := Vector2(
			maxf(float(dims[2]) * rep, 0.4),
			maxf(float(dims[1]) * rep, 0.4))
		mi.material_override = _material_cc0(String(cfg[0]),
			cfg[1] as Color, escala, float(cfg[3]))
		aplicadas += 1
	_onda6["superficies_cc0"] = aplicadas

	var mat_metal: Material = _material_cc0("metal_chapa",
		Color(0.82, 0.86, 0.92), Vector2(1.5, 1.5), 0.2)
	var mat_metal_azul: Material = _material_cc0("metal_chapa",
		Color(0.5, 0.64, 0.92), Vector2(1.5, 1.5), 0.2)
	var mat_jeans: Material = _material_cc0("jeans_tecido",
		Color(0.85, 0.9, 1.0), Vector2(1.8, 1.8), 0.25)
	var mat_jeans_claro: Material = _material_cc0("jeans_tecido",
		Color(1.05, 1.08, 1.12), Vector2(1.8, 1.8), 0.25)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)

	# ---------- TÉRREO: jeans e deck sem estreitar rota ----------
	# Baú jeans junto à parede norte da sala (leste, fora da
	# rota sala->hall que passa em z=-8,15), tampa de deck e colisão alta
	# (a cápsula subia num baú de 0,52 m — QA onda 6).
	_caixa_cc0(self, "BauJeansSala",
		Vector3(2.2, 0.32, -7.55), Vector3(0.9, 0.52, 0.9),
		mat_jeans, false)
	_colisao_antes("ColisaoBauJeansSala",
		Vector3(2.2, 0.45, -7.55), Vector3(0.94, 0.9, 0.94))
	colisoes += 1
	empurroes.append(["bau_jeans_sala",
		Vector3(2.2, 0.2, -8.65), Vector2(0, 1), "z", -8.15, -1])
	_caixa_cc0(self, "TampaDeckBauSala",
		Vector3(2.2, 0.61, -7.55), Vector3(0.96, 0.06, 0.96),
		mat_deck, false)
	a.caixa(Vector3(2.2, 0.45, -7.08), Vector3(0.04, 0.1, 0.22),
		metal)  # fecho do baú
	# Cortina jeans na parede oeste do quarto (flat + varão).
	_caixa_cc0(self, "CortinaJeansQuartoMarley",
		Vector3(-6.4, 1.82, -12.15), Vector3(0.06, 1.42, 1.0),
		mat_jeans_claro, false)
	a.viga(Vector3(-6.36, 2.58, -12.72), Vector3(-6.36, 2.58, -11.58),
		0.014, metal, 6)
	# Tapete jeans rente no quarto do Marley (sem degrau novo).
	_caixa_cc0(self, "TapeteJeansQuartoMarley",
		Vector3(-4.7, 0.075, -13.7), Vector3(1.7, 0.02, 1.15),
		mat_jeans, false)
	# Prateleira alta de deck no corredor sul com 3 caixas
	# (alta e flat, sobre as arandelas azuis da onda 5).
	_caixa_cc0(self, "PrateleiraDeckCorredorSul",
		Vector3(0.0, 2.52, -16.55), Vector3(1.9, 0.05, 0.3),
		mat_deck, false)
	for i_cx: int in 3:
		a.caixa(Vector3(-0.62 + float(i_cx) * 0.62, 2.72, -16.55),
			Vector3(0.5, 0.34, 0.26),
			[Color(0.62, 0.5, 0.38), Color(0.45, 0.58, 0.68),
			Color(0.68, 0.55, 0.45)][i_cx])
	# Espelho do banheiro com brilho azul de janela (flat) e
	# toalha jeans pendurada ao lado da prateleira da onda 5.
	e.caixa(Vector3(1.44, 1.78, -16.55), Vector3(0.04, 0.72, 0.55),
		Color(0.62, 0.78, 1.0))
	a.caixa(Vector3(1.42, 2.16, -16.55), Vector3(0.05, 0.05, 0.63),
		madeira_esc)
	_caixa_cc0(self, "ToalhaJeansBanheiro",
		Vector3(1.42, 1.28, -17.05), Vector3(0.05, 0.62, 0.34),
		mat_jeans_claro, false)
	# Relógio de parede de metal na cozinha (parede leste, flat,
	# acima do rodapé da onda 5).
	_caixa_cc0(self, "RelogioMetalCozinha",
		Vector3(4.42, 2.35, -12.4), Vector3(0.05, 0.44, 0.44),
		mat_metal, false)
	e.cilindro(Vector3(4.38, 2.35, -12.4), 0.16, 0.16, 0.03,
		Color(0.8, 0.9, 1.0), 18, Basis(Vector3.BACK, PI * 0.5))
	a.viga(Vector3(4.36, 2.35, -12.4), Vector3(4.36, 2.46, -12.4),
		0.01, Color(0.16, 0.2, 0.3), 5)
	a.viga(Vector3(4.36, 2.35, -12.4), Vector3(4.36, 2.4, -12.3),
		0.008, Color(0.16, 0.2, 0.3), 5)
	# Rodapé da sala (parede norte) e do corredor sul, flat.
	s.caixa(Vector3(-2.2, 0.14, -7.08), Vector3(6.4, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(0.0, 0.14, -16.68), Vector3(3.4, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))

	# ---------- 2º ANDAR: puff jeans e colcha --------------------
	# Puff jeans no canto nordeste do estar superior (sul do
	# arquivo, longe da rota da janela ampla), colisão própria.
	_caixa_cc0(self, "PuffJeansEstarSuperior",
		Vector3(3.85, 3.4, -7.95), Vector3(0.62, 0.5, 0.62),
		mat_jeans, false)
	_colisao_antes("ColisaoPuffJeansEstar",
		Vector3(3.85, 3.6, -7.95), Vector3(0.66, 0.95, 0.66))
	colisoes += 1
	empurroes.append(["puff_jeans_estar",
		Vector3(3.85, 3.25, -9.0), Vector2(0, 1), "z", -8.45, -1])
	_caixa_cc0(self, "AlmofadaJeansPuffEstar",
		Vector3(3.85, 3.71, -7.95), Vector3(0.5, 0.12, 0.5),
		mat_jeans_claro, false)
	# Colcha jeans dobrada sobre o banco ao pé da cama superior
	# (flat, sobre o banco existente).
	_caixa_cc0(self, "ColchaJeansBancoPeCama",
		Vector3(-3.4, 3.63, -12.98), Vector3(1.2, 0.07, 0.34),
		mat_jeans, false)
	# Painel de deck na parede oeste do quarto superior (flat,
	# norte da arandela azul da onda 5).
	_caixa_cc0(self, "PainelDeckQuartoSuperior",
		Vector3(-6.42, 4.75, -15.35), Vector3(0.06, 1.25, 0.95),
		mat_deck, false)
	a.caixa(Vector3(-6.44, 5.42, -15.35), Vector3(0.05, 0.07, 1.05),
		madeira_esc)
	a.caixa(Vector3(-6.44, 4.08, -15.35), Vector3(0.05, 0.07, 1.05),
		madeira_esc)
	# Depois no 2º andar: puff jeans tombado no estar.
	d.caixa(Vector3(3.8, 3.38, -7.9), Vector3(0.62, 0.48, 0.62),
		Color(0.4, 0.46, 0.58), Basis(Vector3.UP, 0.35)
		* Basis(Vector3.BACK, 0.4))

	# ---------- QUINTAL e GARAGEM --------------------------------
	# Banco de deck CC0 junto ao muro da frente (oeste do
	# portão, longe do caminho de placas), vizinho sentado
	# olhando a rua, azul curto e colisão própria.
	_caixa_cc0(self, "BancoDeckQuintal",
		Vector3(-3.4, 0.46, -3.35), Vector3(1.7, 0.1, 0.5),
		mat_deck, false)
	for pe_bq: float in [-4.05, -2.75]:
		_caixa_cc0(self, "PeMetalBancoDeckQuintal",
			Vector3(pe_bq, 0.22, -3.35), Vector3(0.12, 0.4, 0.44),
			mat_metal, false)
	_colisao_antes("ColisaoBancoDeckQuintal",
		Vector3(-3.4, 0.4, -3.35), Vector3(1.76, 0.82, 0.56))
	colisoes += 1
	empurroes.append(["banco_deck_quintal",
		Vector3(-2.9, 0.2, -4.45), Vector2(0, 1), "z", -3.85, -1])
	_vizinho(true, {"identidade": "vizinho_banco_deck_quintal",
		"altura": 1.74, "feminino": false,
		"pele": Color(0.62, 0.48, 0.38),
		"camisa": Color(0.55, 0.45, 0.7),
		"calca": Color(0.38, 0.42, 0.5),
		"cabelo": Color(0.3, 0.22, 0.16),
		"estilo_cabelo": "curto", "idade": 0.45},
		Vector3(-3.75, 0.14, -3.35), 0.0, "sentado", [], 0.0, true)
	_luz_omni(Vector3(-3.4, 1.7, -3.7), Color(0.5, 0.66, 1.0),
		0.28, 3.2, 1.7, 1, "LuzAzulBancoDeckQuintal")
	# Plataforma de deck rente no quintal oeste (sem colisão,
	# fora do caminho de placas e da fonte da onda 5).
	_caixa_cc0(self, "PlataformaDeckQuintal",
		Vector3(-1.9, 0.06, -5.15), Vector3(1.7, 0.035, 1.15),
		mat_deck, false)
	# Cata-vento de metal no quintal (poste + rotor girando no
	# update, só antes), sem colisão.
	a.cilindro(Vector3(-4.85, 0.85, -6.15), 0.025, 0.035, 1.7,
		metal, 8)
	var rotor := Node3D.new()
	rotor.name = "RotorCataVentoQuintal"
	rotor.position = Vector3(-4.85, 1.78, -6.15)
	_antes(rotor)
	add_child(rotor)
	for i_pa: int in 4:
		var pa := MeshInstance3D.new()
		pa.name = "PaCataVento"
		var malha_pa := BoxMesh.new()
		malha_pa.size = Vector3(0.3, 0.13, 0.015)
		pa.mesh = malha_pa
		pa.material_override = mat_metal_azul
		var ang_pa: float = float(i_pa) * PI * 0.5
		pa.position = Vector3(cos(ang_pa) * 0.17,
			sin(ang_pa) * 0.17, 0.03)
		pa.rotation.z = ang_pa + 0.5
		rotor.add_child(pa)
	_onda6["rotor_catavento"] = rotor
	_onda6["anim_ref"] = rotor
	# Caixa de ferramentas de metal azul na garagem (parede
	# leste, norte da bancada, fora da faixa norte z=-14,35).
	_caixa_cc0(self, "CaixaFerramentasMetalGaragem",
		Vector3(6.0, 0.38, -13.65), Vector3(0.55, 0.62, 0.72),
		mat_metal_azul, false)
	_colisao_antes("ColisaoCaixaFerramentasGaragem",
		Vector3(6.0, 0.45, -13.65), Vector3(0.62, 0.95, 0.82))
	colisoes += 1
	empurroes.append(["caixa_ferramentas_garagem",
		Vector3(5.0, 0.2, -13.65), Vector2(1, 0), "x", 5.4, -1])
	a.caixa(Vector3(6.0, 0.72, -13.65), Vector3(0.59, 0.06, 0.76),
		metal)  # tampa
	_vida_anel(a, Vector3(6.0, 0.82, -13.65), 0.14, metal, "xz", 0.014)
	# Caixa de correio de metal no muro da frente (leste do
	# portão, flat) com número emissivo azul.
	_caixa_cc0(self, "CaixaCorreioMetalMuro",
		Vector3(2.3, 1.12, -2.78), Vector3(0.42, 0.3, 0.14),
		mat_metal, false)
	e.caixa(Vector3(2.3, 1.12, -2.7), Vector3(0.2, 0.12, 0.02),
		Color(0.65, 0.8, 1.0))
	# Depois no quintal/garagem: banco de deck quebrado e caixa
	# de ferramentas amassada.
	d.caixa(Vector3(-3.4, 0.28, -3.3), Vector3(1.6, 0.1, 0.5),
		Color(0.5, 0.42, 0.34), Basis(Vector3.UP, 0.12)
		* Basis(Vector3.BACK, 0.24))
	d.caixa(Vector3(5.95, 0.3, -13.6), Vector3(0.52, 0.5, 0.7),
		Color(0.42, 0.48, 0.58), Basis(Vector3.UP, 0.3))

	# ---------- RUA VIVA: paraciclo, lixeira, jeans --------------
	# Paraciclo de metal na calçada sul leste (fora da faixa de
	# passeio z=0,9), 3 arcos e colisão própria.
	for i_arco: int in 3:
		_vida_anel(a, Vector3(7.15 + float(i_arco) * 0.45, 0.42, 0.32),
			0.34, metal, "yz", 0.024)
	_colisao_antes("ColisaoParacicloCalcadaSul",
		Vector3(7.6, 0.4, 0.32), Vector3(1.35, 0.82, 0.5))
	colisoes += 1
	empurroes.append(["paraciclo_calcada_sul",
		Vector3(7.6, 0.25, 1.5), Vector2(0, -1), "z", 0.8, 1])
	# Bicicleta encostada no paraciclo (quadro + 2 rodas, flat).
	_vida_anel(a, Vector3(7.25, 0.34, 0.55), 0.3,
		Color(0.2, 0.2, 0.22), "xy", 0.018)
	_vida_anel(a, Vector3(7.95, 0.34, 0.55), 0.3,
		Color(0.2, 0.2, 0.22), "xy", 0.018)
	a.viga(Vector3(7.25, 0.34, 0.55), Vector3(7.6, 0.72, 0.55),
		0.02, Color(0.65, 0.35, 0.3), 6)
	a.viga(Vector3(7.95, 0.34, 0.55), Vector3(7.6, 0.72, 0.55),
		0.02, Color(0.65, 0.35, 0.3), 6)
	a.viga(Vector3(7.6, 0.72, 0.55), Vector3(7.88, 0.85, 0.55),
		0.016, metal, 6)
	# Lixeira de metal na calçada norte oeste (fora da faixa
	# z=11,1), tampa, azul curto e colisão própria.
	_caixa_cc0(self, "LixeiraMetalCalcadaNorte",
		Vector3(-7.5, 0.42, 12.5), Vector3(0.52, 0.78, 0.52),
		mat_metal, true)
	colisoes += 1
	empurroes.append(["lixeira_calcada_norte",
		Vector3(-7.5, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	a.cilindro(Vector3(-7.5, 0.86, 12.5), 0.3, 0.34, 0.1,
		Color(0.35, 0.5, 0.42), 14)  # tampa verde
	e.caixa(Vector3(-7.5, 0.62, 12.22), Vector3(0.3, 0.08, 0.03),
		Color(0.65, 0.8, 1.0))  # faixa refletiva azul
	_luz_omni(Vector3(-7.5, 2.1, 12.1), Color(0.62, 0.74, 1.0),
		0.34, 4.2, 1.6, 1, "LuzAzulLixeiraCalcadaNorte")
	# Vizinha de jeans passeando na calçada norte oeste (ida e
	# volta longe da vizinha da sacola, que cruza a calçada).
	_vizinho(true, {"identidade": "vizinha_jeans_calcada_norte",
		"altura": 1.66, "feminino": true,
		"pele": Color(0.7, 0.54, 0.42),
		"camisa": Color(0.85, 0.8, 0.7),
		"calca": Color(0.3, 0.42, 0.68),
		"cabelo": Color(0.16, 0.12, 0.09),
		"estilo_cabelo": "longo", "idade": 0.3},
		Vector3(-12.5, 0.12, 11.55), 90.0, "passeando",
		[Vector3(-8.6, 0.12, 11.55), Vector3(-12.5, 0.12, 11.55)],
		0.0, true)
	# Depois na rua: lixeira tombada e paraciclo entortado.
	d.caixa(Vector3(-7.35, 0.28, 12.35), Vector3(0.52, 0.78, 0.52),
		Color(0.5, 0.52, 0.54), Basis(Vector3.UP, 0.4)
		* Basis(Vector3.BACK, 1.25))
	d.caixa(Vector3(7.6, 0.22, 0.4), Vector3(1.3, 0.08, 0.4),
		Color(0.48, 0.48, 0.5), Basis(Vector3.UP, 0.18)
		* Basis(Vector3.RIGHT, 0.3))

	_onda6["colisoes_novas"] = colisoes
	_onda6["empurroes"] = empurroes

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesmo padrão das ondas 2-5.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda6AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda6Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 60.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda6Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 95.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda6DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda6Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 60.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.32
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda6Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 120.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda6["mat_emissivo"] = mat_emissivo


## Animação da onda 6 (só antes): cata-vento do quintal girando
## com o vento da noite e emissivo da camada respirando.
func _atualizar_onda6(_delta: float) -> void:
	if not era_antes or _onda6.is_empty():
		return
	var t: float = _tempo
	var rotor := _onda6.get("rotor_catavento") as Node3D
	if rotor != null and is_instance_valid(rotor):
		rotor.rotation.z = t * (2.2 + 0.9 * sin(t * 0.6))
	var mat_e := _onda6.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.32 + 0.05 * sin(t * 2.7 + 1.2)


## Onda 7 casa/rua (24h): detalhe saturou nas ondas 1-6
## (315 meshes visiveis na caixa da casa, 63 omnis, medido no
## harness) — esta onda e otimizacao primeiro: ZERO luz nova,
## detalhe novo so fundido/flat reusando texturas CC0 ja no
## repo, e uma passada pos-fusao (_otimizacao_onda7) que
## aperta faixa/sombra e deduplica material/malha identicos.
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda7: Dictionary = {}


func _casa_rua_24h_onda7() -> void:
	var madeira := Color(0.52, 0.38, 0.24)
	var madeira_esc := Color(0.42, 0.3, 0.19)
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Reusa texturas das ondas 1-6 (nenhum asset novo: a onda
	# e de otimizacao, nao de download).
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.9, 0.9, 0.92), Vector2(1.3, 1.3), 0.3)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)
	var mat_metal_azul: Material = _material_cc0("metal_chapa",
		Color(0.5, 0.64, 0.92), Vector2(1.5, 1.5), 0.2)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.92, 0.85, 0.8), Vector2(1.4, 1.4), 0.3)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Rodape da parede leste da sala e da divisoria do hall
	# (flat, duas eras — completa os rodapes das ondas 5/6).
	s.caixa(Vector3(4.42, 0.14, -9.6), Vector3(0.05, 0.14, 4.6),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(-0.9, 0.14, -11.32), Vector3(4.4, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))
	# Quadro pequeno de deck na parede norte da sala (oeste,
	# flat) com faixa emissiva azul de vidro refletindo a noite.
	_caixa_cc0(self, "QuadroDeckSalaOeste",
		Vector3(-4.6, 1.95, -7.1), Vector3(0.85, 0.62, 0.05),
		mat_deck, false)
	e.caixa(Vector3(-4.6, 1.95, -7.06), Vector3(0.68, 0.45, 0.02),
		Color(0.5, 0.66, 0.95))
	# Prateleira alta de deck no quarto 3 (parede sul, flat,
	# acima da estante da onda 4) com 2 caixas.
	_caixa_cc0(self, "PrateleiraDeckQuarto3",
		Vector3(3.4, 2.45, -16.55), Vector3(1.1, 0.05, 0.3),
		mat_deck, false)
	a.caixa(Vector3(3.15, 2.63, -16.55), Vector3(0.42, 0.3, 0.26),
		Color(0.55, 0.62, 0.7))
	a.caixa(Vector3(3.68, 2.6, -16.55), Vector3(0.38, 0.24, 0.26),
		Color(0.68, 0.55, 0.45))
	# Ganchos de metal atras da porta do banheiro (flat) com
	# toalha de rosto azul pendurada.
	for i_gancho: int in 3:
		a.viga(Vector3(0.55 + float(i_gancho) * 0.22, 1.72, -16.6),
			Vector3(0.55 + float(i_gancho) * 0.22, 1.66, -16.48),
			0.012, metal, 5)
	a.caixa(Vector3(0.77, 1.38, -16.52), Vector3(0.34, 0.5, 0.04),
		Color(0.45, 0.6, 0.85))
	# 2o andar: rodapés do estar (norte) e do corredor superior
	# (flat, duas eras) + painel de tijolo aparente no escritorio
	# (parede leste, flat, norte do arquivo da onda 4).
	s.caixa(Vector3(0.4, 3.29, -7.1), Vector3(7.6, 0.14, 0.05),
		Color(0.8, 0.76, 0.68))
	s.caixa(Vector3(-1.2, 3.29, -12.62), Vector3(0.05, 0.14, 3.4),
		Color(0.8, 0.76, 0.68))
	_caixa_cc0(self, "PainelTijoloEscritorioSuperior",
		Vector3(4.42, 4.85, -10.6), Vector3(0.06, 1.5, 1.3),
		mat_tijolo, false)
	# Mobile de conchas na sacada (animado no update, so antes,
	# sem colisao e sem luz nova): aro + 4 conchas penduradas.
	var mobile := Node3D.new()
	mobile.name = "MobileConchasSacada"
	mobile.position = Vector3(1.9, 5.35, -6.55)
	_antes(mobile)
	add_child(mobile)
	for i_concha: int in 4:
		var ang_c: float = float(i_concha) * PI * 0.5
		var concha := MeshInstance3D.new()
		concha.name = "ConchaMobile"
		var malha_c := BoxMesh.new()
		malha_c.size = Vector3(0.09, 0.14, 0.03)
		concha.mesh = malha_c
		concha.material_override = C.material(
			Color(0.92, 0.85, 0.75), 0.6)
		concha.position = Vector3(cos(ang_c) * 0.22,
			-0.32 - 0.05 * float(i_concha % 2), sin(ang_c) * 0.22)
		concha.rotation.y = -ang_c
		concha.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mobile.add_child(concha)
	_onda7["mobile_sacada"] = mobile
	_onda7["anim_ref"] = mobile
	a.viga(Vector3(1.9, 5.85, -6.55), Vector3(1.9, 5.38, -6.55),
		0.008, metal, 5)  # fio do mobile ate o forro da sacada
	# Depois na casa: quadro de deck caido no chao da sala.
	d.caixa(Vector3(-4.45, 0.1, -7.7), Vector3(0.85, 0.06, 0.62),
		Color(0.5, 0.42, 0.34), Basis(Vector3.UP, 0.4))

	# ---------- QUINTAL/GARAGEM ----------------------------------
	# Vaso grande de pedra junto ao muro da frente (leste do
	# portao, longe do caminho de placas e do banco de deck da
	# onda 6), planta, azul refletido so no emissivo (sem luz
	# nova) e colisao alta — empurrao no QA.
	_caixa_cc0(self, "VasoPedraQuintal",
		Vector3(1.8, 0.48, -3.35), Vector3(0.62, 0.95, 0.62),
		mat_pedra, false)
	_colisao_antes("ColisaoVasoPedraQuintal",
		Vector3(1.8, 0.6, -3.35), Vector3(0.68, 1.2, 0.68))
	colisoes += 1
	empurroes.append(["vaso_pedra_quintal",
		Vector3(1.8, 0.2, -4.5), Vector2(0, 1), "z", -3.9, -1])
	a.esfera(Vector3(1.8, 1.16, -3.35), 0.34, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(1.62, 1.32, -3.48), 0.2, Color(0.36, 0.55, 0.34),
		Vector3.ONE, 8, 5)
	e.caixa(Vector3(1.8, 0.72, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))  # faixa azul no vaso
	# Painel de deck na parede oeste da garagem (flat, sobre a
	# faixa de passagem do carro — alto, nao estreita nada).
	_caixa_cc0(self, "PainelDeckGaragemOeste",
		Vector3(4.62, 2.2, -16.2), Vector3(0.06, 1.1, 1.6),
		mat_deck, false)
	# Depois: vaso de pedra quebrado no quintal.
	d.caixa(Vector3(1.85, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.55, 0.53, 0.5), Basis(Vector3.UP, 0.3)
		* Basis(Vector3.BACK, 0.35))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de pedra na calcada sul (oeste, fora da faixa
	# z=0,9, longe do banco de marmore da onda 5 em x=-8,8).
	_caixa_cc0(self, "FloreiraPedraCalcadaSul",
		Vector3(-4.5, 0.4, 0.3), Vector3(1.3, 0.72, 0.55),
		mat_pedra, false)
	_colisao_antes("ColisaoFloreiraCalcadaSul",
		Vector3(-4.5, 0.45, 0.3), Vector3(1.36, 0.92, 0.62))
	colisoes += 1
	empurroes.append(["floreira_calcada_sul",
		Vector3(-4.5, 0.25, 1.5), Vector2(0, -1), "z", 0.85, 1])
	for i_planta_s: int in 3:
		a.esfera(Vector3(-4.95 + float(i_planta_s) * 0.45, 0.88, 0.3),
			0.24, folha, Vector3(1.0, 0.75, 1.0), 8, 5)
	e.caixa(Vector3(-4.5, 0.58, 0.6), Vector3(0.7, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Floreira de metal azul na calcada norte (leste, fora da
	# faixa z=11,1, oeste do totem-relogio da onda 5 em x=8,5).
	_caixa_cc0(self, "FloreiraMetalCalcadaNorte",
		Vector3(5.8, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_metal_azul, false)
	_colisao_antes("ColisaoFloreiraCalcadaNorte",
		Vector3(5.8, 0.45, 12.5), Vector3(1.36, 0.92, 0.62))
	colisoes += 1
	empurroes.append(["floreira_calcada_norte",
		Vector3(5.8, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_n: int in 3:
		a.esfera(Vector3(5.35 + float(i_planta_n) * 0.45, 0.88, 12.5),
			0.24, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(5.8, 0.58, 12.2), Vector3(0.7, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Depois na rua: floreiras secas/quebradas nos mesmos lugares.
	d.caixa(Vector3(-4.5, 0.3, 0.32), Vector3(1.25, 0.55, 0.52),
		Color(0.52, 0.5, 0.48), Basis(Vector3.UP, 0.12))
	d.caixa(Vector3(5.85, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.45, 0.5, 0.58), Basis(Vector3.UP, -0.18)
		* Basis(Vector3.BACK, 0.2))

	_onda7["colisoes_novas"] = colisoes
	_onda7["empurroes"] = empurroes
	_onda7["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesmo padrao das ondas 2-6, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda7AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda7Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 55.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda7Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 70.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda7DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda7Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 55.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda7Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 90.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda7["mat_emissivo"] = mat_emissivo


## Animacao da onda 7 (so antes): mobile de conchas da sacada
## girando devagar no vento e emissivo da camada respirando.
func _atualizar_onda7(_delta: float) -> void:
	if not era_antes or _onda7.is_empty():
		return
	var t: float = _tempo
	var mobile := _onda7.get("mobile_sacada") as Node3D
	if mobile != null and is_instance_valid(mobile):
		mobile.rotation.y = t * 0.45 + 0.3 * sin(t * 0.7)
		mobile.rotation.z = 0.04 * sin(t * 1.1)
	var mat_e := _onda7.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.4 + 0.6)


## Zona da onda 7 (casa ampliada de verdade: ala leste e
## garagem entram; a _zona_bw antiga parava em x=5,4).
func _zona_onda7(pos: Vector3) -> String:
	if pos.x > 48.0 and pos.z > 18.0:
		return "praca"
	if pos.x >= -7.2 and pos.x <= 7.8:
		if pos.z >= -19.8 and pos.z <= -6.4:
			return "casa"
		if pos.z > -6.4 and pos.z <= -1.2:
			return "quintal"
	if pos.x >= 32.0 and pos.x <= 46.0 and pos.z >= -16.3 \
			and pos.z <= -5.6:
		return "mercado_dentro"
	return "rua"


## Teto de faixa por zona x tamanho (maior eixo da AABB
## mundial). Interior nao precisa desenhar do outro lado do
## bairro; estrutura grande fica p/ silhueta da casa/rua.
func _teto_faixa_onda7(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 26.0 if tamanho < 1.1 else \
				(34.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 30.0 if tamanho < 1.1 else \
				(42.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0  # farol/praca intocados
		_:
			return 40.0 if tamanho < 1.1 else \
				(64.0 if tamanho < 2.6 else 115.0)


## Assinatura completa de um StandardMaterial3D p/ dedup:
## so funde o que e identico em tudo que o shader le.
## Emissivo/transparente/animado fica fora (retorna "").
func _assinatura_material_onda7(m: StandardMaterial3D) -> String:
	if m.emission_enabled or m.transparency != \
			BaseMaterial3D.TRANSPARENCY_DISABLED:
		return ""
	var tex := func(t: Texture2D) -> String:
		return str(t.get_instance_id()) if t != null else "-"
	return "|".join([
		m.albedo_color.to_html(), tex.call(m.albedo_texture),
		str(m.roughness), tex.call(m.roughness_texture),
		str(m.roughness_texture_channel), str(m.metallic),
		tex.call(m.metallic_texture), str(m.metallic_texture_channel),
		str(m.normal_enabled), tex.call(m.normal_texture),
		str(m.normal_scale), str(m.ao_enabled),
		tex.call(m.ao_texture), str(m.ao_light_affect),
		str(m.heightmap_enabled), tex.call(m.heightmap_texture),
		str(m.heightmap_scale), str(m.uv1_scale), str(m.uv1_offset),
		str(m.uv1_triplanar), str(m.uv1_triplanar_sharpness),
		str(m.texture_filter), str(m.texture_repeat),
		str(m.shading_mode), str(m.vertex_color_use_as_albedo),
		str(m.vertex_color_is_srgb), str(m.cull_mode),
		str(m.diffuse_mode), str(m.specular_mode),
		str(m.disable_fog), str(m.proximity_fade_enabled),
		str(m.distance_fade_mode), str(m.grow),
		str(m.refraction_enabled), str(m.clearcoat_enabled),
		str(m.anisotropy_enabled), str(m.rim_enabled),
		str(m.subsurf_scatter_enabled), str(m.backlight_enabled),
		str(m.billboard_mode), str(m.particles_anim_h_frames),
		str(m.fixed_size), str(m.point_size), str(m.use_point_size),
		str(m.depth_draw_mode), str(m.no_depth_test),
	])


## Assinatura de primitiva p/ dedup de malha: _caixa_cc0 e
## afins criam BoxMesh novo por caixa (o construtor ja
## cacheia as dele). So primitiva sem material proprio.
func _assinatura_malha_onda7(mesh: Mesh) -> String:
	if mesh == null or mesh.get_surface_count() != 1:
		return ""
	if mesh.surface_get_material(0) != null:
		return ""
	if mesh is BoxMesh:
		var b := mesh as BoxMesh
		return "box|%s|%d,%d,%d" % [str(b.size),
			b.subdivide_width, b.subdivide_height, b.subdivide_depth]
	if mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		return "cil|%.4f,%.4f,%.4f,%d,%d,%s,%s" % [c.top_radius,
			c.bottom_radius, c.height, c.radial_segments, c.rings,
			str(c.cap_top), str(c.cap_bottom)]
	if mesh is SphereMesh:
		var sp := mesh as SphereMesh
		return "esf|%.4f,%.4f,%d,%d,%s" % [sp.radius, sp.height,
			sp.radial_segments, sp.rings, str(sp.is_hemisphere)]
	if mesh is CapsuleMesh:
		var cp := mesh as CapsuleMesh
		return "cap|%.4f,%.4f,%d,%d" % [cp.radius, cp.height,
			cp.radial_segments, cp.rings]
	if mesh is QuadMesh:
		var q := mesh as QuadMesh
		return "quad|%s|%d,%d|%d" % [str(q.size),
			q.subdivide_width, q.subdivide_depth, q.orientation]
	if mesh is PlaneMesh:
		var pl := mesh as PlaneMesh
		return "plane|%s|%d,%d|%d" % [str(pl.size),
			pl.subdivide_width, pl.subdivide_depth, pl.orientation]
	if mesh is PrismMesh:
		var pr := mesh as PrismMesh
		return "prism|%s|%.3f" % [str(pr.size), pr.left_to_right]
	if mesh is TorusMesh:
		var to := mesh as TorusMesh
		return "torus|%.4f,%.4f,%d,%d" % [to.inner_radius,
			to.outer_radius, to.rings, to.ring_segments]
	return ""


## Passada de otimizacao da onda 7, DEPOIS das fusoes
## (estaticos/geometria/interior BW): o que sobrou na arvore
## e o que desenha de verdade. Base medida no harness antes
## desta passada: 973 meshes visiveis no mundo (315 na caixa
## da casa), 503 projetando sombra, 63 omnis visiveis sem
## distance_fade, 508 materiais override unicos. Aqui:
## 1) faixa apertada por zona x tamanho (interior some longe);
## 2) sombra desligada de interior (exceto raio do plafon da
##    sala, que projeta de proposito), peca fina/flat e miudo;
## 3) material identico deduplicado (menos troca de estado);
## 4) primitiva identica deduplicada (menos recurso/VRAM);
## 5) omni/spot com distance_fade casado com o orcamento da
##    otimizacao (alcance+18): some suave antes do corte duro;
## 6) Label3D e particulas com faixa por zona.
## Fora: personagem/vizinho/cachorro/itens/loot/porta/radio/
## animados (mesma exclusao das fusoes) e a praca do farol.
## Nada muda de lugar, colisao ou cor: so faixa/sombra/recurso.
func _otimizacao_onda7() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var sombras_desligadas: int = 0
	var materiais_dedup: int = 0
	var malhas_dedup: int = 0
	var mats_por_assinatura: Dictionary = {}
	var malhas_por_assinatura: Dictionary = {}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		# 1) Faixa por zona x tamanho (so aperta, nunca alarga;
		# sem faixa = desenha sempre, ganha o teto da zona).
		var teto: float = _teto_faixa_onda7(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			mi.visibility_range_end_margin = clampf(
				teto * 0.12, 2.0, 6.0)
			faixas_apertadas += 1
		# 2) Sombra: interior nao alimenta o passe do sol (o
		# contato assado + plafon seguram); flat/miudo nao projeta
		# nada legivel e custava redesenho no atlas.
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var perto_plafon: bool = zona == "casa" \
				and centro.distance_to(plafon_sala) < 5.5 \
				and tamanho >= 0.35
			if (zona in ["casa", "mercado_dentro"] \
					and not perto_plafon) \
					or (fino < 0.045 and tamanho < 3.0) \
					or tamanho < 1.15 \
					or (mi.visibility_range_end > 0.0 \
						and mi.visibility_range_end <= 34.0 \
						and tamanho < 1.6):
				mi.cast_shadow = \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sombras_desligadas += 1
		# 3) Material identico -> mesma instancia.
		if mi.material_override is StandardMaterial3D:
			var assinatura_m: String = _assinatura_material_onda7(
				mi.material_override as StandardMaterial3D)
			if assinatura_m != "":
				if mats_por_assinatura.has(assinatura_m):
					var canonico: Material = \
						mats_por_assinatura[assinatura_m]
					if canonico != mi.material_override:
						mi.material_override = canonico
						materiais_dedup += 1
				else:
					mats_por_assinatura[assinatura_m] = \
						mi.material_override
		# 4) Primitiva identica -> mesma malha.
		var assinatura_g: String = _assinatura_malha_onda7(mi.mesh)
		if assinatura_g != "":
			if malhas_por_assinatura.has(assinatura_g):
				var canonica: Mesh = \
					malhas_por_assinatura[assinatura_g]
				if canonica != mi.mesh:
					mi.mesh = canonica
					malhas_dedup += 1
			else:
				malhas_por_assinatura[assinatura_g] = mi.mesh
	# MultiMesh: mesma faixa/sombra pela AABB do lote.
	var mm_faixas: int = 0
	var mm_sombras: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda7(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mmi.visibility_range_end_margin = clampf(
				teto_mm * 0.12, 2.0, 6.0)
			mm_faixas += 1
		if mmi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and (zona_mm in ["casa", "mercado_dentro"] \
					or tamanho_mm < 1.15):
			mmi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm_sombras += 1
	# 5) Luzes posicionais: fade casado com o corte da
	# otimizacao (alcance+18) — comeca em alcance+9 e apaga
	# em alcance+17, um metro antes do corte duro dela.
	var luzes_fade: int = 0
	for no_luz: Node in find_children("*", "Light3D", true, false):
		if no_luz is DirectionalLight3D:
			continue
		var luz := no_luz as Light3D
		var alcance: float = 30.0
		if luz is OmniLight3D:
			alcance = (luz as OmniLight3D).omni_range
		elif luz is SpotLight3D:
			alcance = (luz as SpotLight3D).spot_range
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = alcance + 9.0
		luz.distance_fade_length = 8.0
		luz.distance_fade_shadow = alcance + 6.0
		luzes_fade += 1
	# 6) Rotulos e particulas: faixa por zona (placa da rua
	# continua legivel de longe; rotulo de interior some cedo).
	var rotulos_apertados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		var teto_rot: float = 30.0 if _zona_onda7(
			rotulo.global_position) in ["casa", "mercado_dentro"] \
			else 60.0
		if rotulo.visibility_range_end <= 0.0 \
				or rotulo.visibility_range_end > teto_rot:
			rotulo.visibility_range_end = teto_rot
			rotulo.visibility_range_end_margin = 6.0
			rotulos_apertados += 1
	var particulas_apertadas: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		var zona_part: String = _zona_onda7(
			particulas.global_position)
		if zona_part == "praca":
			continue
		var teto_part: float = 30.0 if zona_part in \
			["casa", "mercado_dentro", "quintal"] else 55.0
		if particulas.visibility_range_end <= 0.0 \
				or particulas.visibility_range_end > teto_part:
			particulas.visibility_range_end = teto_part
			particulas.visibility_range_end_margin = 6.0
			particulas_apertadas += 1
	_onda7["otim_faixas_apertadas"] = faixas_apertadas
	_onda7["otim_sombras_desligadas"] = sombras_desligadas
	_onda7["otim_materiais_dedup"] = materiais_dedup
	_onda7["otim_malhas_dedup"] = malhas_dedup
	_onda7["otim_multimesh_faixas"] = mm_faixas
	_onda7["otim_multimesh_sombras"] = mm_sombras
	_onda7["otim_luzes_fade"] = luzes_fade
	_onda7["otim_rotulos_apertados"] = rotulos_apertados
	_onda7["otim_particulas_apertadas"] = particulas_apertadas


## Onda 8 casa/rua (24h): continuacao da onda 7 — otimizacao
## primeiro, detalhe novo so fundido/flat reusando texturas CC0
## ja no repo (marmore/granito/veludo/couro/metal/pedra/deck),
## ZERO luz nova e nenhum asset novo. A passada pos-fusao
## (_otimizacao_onda8, depois da onda 7) aperta a faixa mais um
## degrau, desliga sombra de peca <1,4 m, deduplica material de
## superficie de ArrayMesh (a onda 7 so deduplicou o override),
## desliga GI onde nao ha GI no Mobile, poda Node3D vazio que
## sobrou das fusoes e limita particula/decal/audio. O vento
## das copas passa a atualizar metade por quadro (ver _process).
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda8: Dictionary = {}
var _quadro_copas: int = 0


func _casa_rua_24h_onda8() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	var mat_marmore: Material = _material_cc0("marmore_bancada",
		Color(0.95, 0.94, 0.92), Vector2(1.2, 1.2), 0.25)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.9, 0.88, 0.86), Vector2(1.3, 1.3), 0.25)
	var mat_veludo: Material = _material_cc0("veludo_cortina",
		Color(0.62, 0.5, 0.72), Vector2(1.2, 1.2), 0.15)
	var mat_couro: Material = _material_cc0("couro_sofa",
		Color(0.72, 0.55, 0.42), Vector2(1.2, 1.2), 0.2)
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.9, 0.9, 0.92), Vector2(1.3, 1.3), 0.3)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)
	var mat_metal_azul: Material = _material_cc0("metal_chapa",
		Color(0.5, 0.64, 0.92), Vector2(1.5, 1.5), 0.2)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de marmore na parede leste da sala (flat, alto)
	# com miolo emissivo azul de vidro refletindo a noite.
	_caixa_cc0(self, "QuadroMarmoreSalaLeste",
		Vector3(4.4, 2.05, -8.3), Vector3(0.05, 0.75, 0.95),
		mat_marmore, false)
	e.caixa(Vector3(4.36, 2.05, -8.3), Vector3(0.02, 0.55, 0.75),
		Color(0.5, 0.66, 0.95))
	# Prateleira de granito na cozinha (parede leste, sul do
	# relogio da onda 6) com 2 potes fundidos.
	_caixa_cc0(self, "PrateleiraGranitoCozinha",
		Vector3(4.28, 1.95, -14.9), Vector3(0.28, 0.05, 1.1),
		mat_granito, false)
	a.cilindro(Vector3(4.28, 2.1, -15.15), 0.09, 0.1, 0.24,
		Color(0.75, 0.6, 0.45), 8)
	a.cilindro(Vector3(4.28, 2.08, -14.68), 0.08, 0.09, 0.2,
		Color(0.5, 0.62, 0.7), 8)
	# Painel de couro no quarto 3 (parede sul, oeste da
	# prateleira da onda 7, flat) com faixa emissiva azul.
	_caixa_cc0(self, "PainelCouroQuarto3",
		Vector3(2.2, 1.8, -16.6), Vector3(0.9, 1.1, 0.05),
		mat_couro, false)
	e.caixa(Vector3(2.2, 2.28, -16.56), Vector3(0.7, 0.05, 0.02),
		Color(0.6, 0.76, 1.0))
	# Prateleira de granito do banheiro sobre os ganchos da
	# onda 7, com 3 frascos fundidos.
	_caixa_cc0(self, "PrateleiraGranitoBanheiro",
		Vector3(0.77, 2.05, -16.62), Vector3(0.8, 0.05, 0.24),
		mat_granito, false)
	for i_frasco: int in 3:
		a.cilindro(Vector3(0.55 + float(i_frasco) * 0.22, 2.19,
			-16.62), 0.045, 0.05, 0.22,
			Color(0.55 + 0.12 * float(i_frasco), 0.65, 0.8), 7)
	# 2o andar: painel de veludo no corredor superior (flat,
	# sobre o rodape da onda 7) e tapete de couro rente no
	# estar (oeste, fora da rota da janela ampla e da sacada).
	_caixa_cc0(self, "PainelVeludoCorredorSuperior",
		Vector3(-1.14, 4.7, -12.6), Vector3(0.05, 1.1, 1.4),
		mat_veludo, false)
	_caixa_cc0(self, "TapeteCouroEstarSuperior",
		Vector3(-2.6, 3.17, -9.6), Vector3(2.4, 0.025, 1.5),
		mat_couro, false)
	e.caixa(Vector3(-2.6, 3.19, -9.6), Vector3(1.8, 0.012, 0.08),
		Color(0.45, 0.6, 0.9))  # faixa azul costurada no tapete
	# Prateleira alta de metal na garagem (parede oeste, norte
	# do painel de deck da onda 7) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraMetalGaragem",
		Vector3(4.78, 2.75, -14.6), Vector3(0.3, 0.05, 1.2),
		mat_metal_azul, false)
	a.caixa(Vector3(4.78, 2.93, -14.88), Vector3(0.24, 0.3, 0.44),
		Color(0.6, 0.55, 0.45))
	a.caixa(Vector3(4.78, 2.9, -14.34), Vector3(0.24, 0.24, 0.4),
		Color(0.5, 0.6, 0.68))
	# Sino de vento na sacada (leste do mobile da onda 7,
	# animado no update, so antes, sem colisao e sem luz nova):
	# 3 sininhos pendurados balancando como pendulo.
	var sino := Node3D.new()
	sino.name = "SinoVentoSacada"
	sino.position = Vector3(2.35, 5.5, -6.55)
	_antes(sino)
	add_child(sino)
	for i_sino: int in 3:
		var sininho := MeshInstance3D.new()
		sininho.name = "SininhoSacada"
		var malha_s := BoxMesh.new()
		malha_s.size = Vector3(0.07, 0.16, 0.07)
		sininho.mesh = malha_s
		sininho.material_override = C.material(
			Color(0.85, 0.72, 0.45), 0.35)
		sininho.position = Vector3(
			(float(i_sino) - 1.0) * 0.13,
			-0.42 - 0.06 * float(i_sino % 2), 0.0)
		sininho.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sino.add_child(sininho)
	_onda8["sino_sacada"] = sino
	_onda8["anim_ref"] = sino
	a.viga(Vector3(2.35, 5.85, -6.55), Vector3(2.35, 5.52, -6.55),
		0.008, metal, 5)  # fio do sino ate o forro da sacada
	# Depois na casa: quadro de marmore caido e tapete enrolado.
	d.caixa(Vector3(4.1, 0.08, -8.15), Vector3(0.75, 0.06, 0.95),
		Color(0.68, 0.66, 0.62), Basis(Vector3.UP, -0.35))
	d.cilindro(Vector3(-2.6, 3.32, -9.6), 0.14, 0.14, 1.9,
		Color(0.55, 0.44, 0.36), 8, Basis(Vector3.BACK, PI * 0.5))

	# ---------- QUINTAL ------------------------------------------
	# Cachepo de metal azul junto ao muro oeste (longe do banco
	# de deck e do vizinho sentado da onda 6, fora da rota do
	# portao), planta, faixa azul emissiva e colisao alta.
	_caixa_cc0(self, "CachepoMetalQuintal",
		Vector3(-5.55, 0.45, -4.3), Vector3(0.62, 0.9, 0.62),
		mat_metal_azul, false)
	_colisao_antes("ColisaoCachepoMetalQuintal",
		Vector3(-5.55, 0.58, -4.3), Vector3(0.68, 1.16, 0.68))
	colisoes += 1
	empurroes.append(["cachepo_metal_quintal",
		Vector3(-5.55, 0.2, -5.45), Vector2(0, 1), "z", -4.95, -1])
	a.esfera(Vector3(-5.55, 1.1, -4.3), 0.33, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(-5.72, 1.26, -4.42), 0.19,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(-5.55, 0.68, -3.97), Vector3(0.3, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Depois: cachepo amassado no quintal.
	d.caixa(Vector3(-5.5, 0.26, -4.25), Vector3(0.6, 0.48, 0.6),
		Color(0.45, 0.52, 0.6), Basis(Vector3.UP, -0.25)
		* Basis(Vector3.BACK, 0.3))

	# ---------- RUA: banco/floreira fora da faixa de passeio -----
	# Banco de pedra com assento de deck na calcada norte
	# (oeste, fora da faixa z=11,1, entre a lixeira da onda 6
	# e a floreira da onda 7), almofadas e colisao — empurrao.
	_caixa_cc0(self, "BancoPedraCalcadaNorte",
		Vector3(-3.5, 0.42, 12.5), Vector3(1.5, 0.78, 0.55),
		mat_pedra, false)
	_caixa_cc0(self, "AssentoDeckBancoNorte",
		Vector3(-3.5, 0.84, 12.5), Vector3(1.56, 0.07, 0.6),
		mat_deck, false)
	_colisao_antes("ColisaoBancoPedraCalcadaNorte",
		Vector3(-3.5, 0.48, 12.5), Vector3(1.56, 0.96, 0.62))
	colisoes += 1
	empurroes.append(["banco_pedra_calcada_norte",
		Vector3(-3.5, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	a.caixa(Vector3(-3.85, 0.93, 12.5), Vector3(0.55, 0.1, 0.45),
		Color(0.55, 0.45, 0.62))
	a.caixa(Vector3(-3.18, 0.93, 12.5), Vector3(0.55, 0.1, 0.45),
		Color(0.45, 0.58, 0.7))
	e.caixa(Vector3(-3.5, 0.6, 12.2), Vector3(0.8, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Floreira de metal azul na calcada sul (centro-leste, fora
	# da faixa z=0,9, oeste do paraciclo da onda 6), 3 plantas,
	# faixa azul emissiva e colisao — empurrao no QA.
	_caixa_cc0(self, "FloreiraMetalCalcadaSul",
		Vector3(2.8, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_metal_azul, false)
	_colisao_antes("ColisaoFloreiraMetalCalcadaSul",
		Vector3(2.8, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_metal_calcada_sul",
		Vector3(2.8, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_f: int in 3:
		a.esfera(Vector3(2.4 + float(i_planta_f) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(2.8, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Depois na rua: banco quebrado e floreira tombada.
	d.caixa(Vector3(-3.45, 0.3, 12.45), Vector3(1.45, 0.55, 0.52),
		Color(0.52, 0.5, 0.48), Basis(Vector3.UP, 0.14))
	d.caixa(Vector3(2.85, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.45, 0.5, 0.58), Basis(Vector3.UP, -0.2)
		* Basis(Vector3.BACK, 0.22))

	_onda8["colisoes_novas"] = colisoes
	_onda8["empurroes"] = empurroes
	_onda8["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesmo padrao das ondas 2-7, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda8AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda8Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 50.0
	mi_a.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda8Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 65.0
	mi_s.visibility_range_end_margin = 8.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda8DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda8Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 50.0
	mi_d.visibility_range_end_margin = 6.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda8Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 85.0
	mi_e.visibility_range_end_margin = 10.0
	raiz_a.add_child(mi_e)
	_onda8["mat_emissivo"] = mat_emissivo


## Animacao da onda 8 (so antes): sino de vento da sacada em
## pendulo e emissivo da camada respirando (fase propria).
func _atualizar_onda8(_delta: float) -> void:
	if not era_antes or _onda8.is_empty():
		return
	var t: float = _tempo
	var sino := _onda8.get("sino_sacada") as Node3D
	if sino != null and is_instance_valid(sino):
		sino.rotation.z = 0.14 * sin(t * 1.7 + 0.8)
		sino.rotation.x = 0.05 * sin(t * 1.3)
	var mat_e := _onda8.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.1 + 2.2)


## Teto de faixa da onda 8: um degrau abaixo da onda 7 no
## miudo/medio (estrutura e praca intocadas — silhueta fica).
func _teto_faixa_onda8(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 22.0 if tamanho < 1.1 else \
				(30.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 26.0 if tamanho < 1.1 else \
				(38.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0
		_:
			return 34.0 if tamanho < 1.1 else \
				(56.0 if tamanho < 2.6 else 115.0)


## Passada de otimizacao da onda 8, DEPOIS da onda 7:
## 1) faixa mais um degrau no miudo/medio (so aperta);
## 2) sombra desligada de peca <1,4 m e flat <6 cm (exceto
##    raio do plafon da sala, que projeta de proposito);
## 3) material de superficie de ArrayMesh identico -> mesma
##    instancia (a onda 7 so deduplicou material_override;
##    malha fundida guarda o material na superficie);
## 4) GI desligado em interior/miudo (Mobile nao tem SDFGI/
##    VoxelGI e nao ha lightmap na cena — era so custo de
##    estado; se um dia houver bake, estrutura grande mantem);
## 5) sombra dupla-face de peca grossa -> face simples;
## 6) lod_bias mais cedo em miudo (quem tem LOD troca antes);
## 7) MultiMesh com a mesma faixa/sombra/GI pela AABB;
## 8) decal com faixa por zona, particula com fixed_fps 30,
##    rotulo sem no_depth_test, audio 3D com teto de alcance;
## 9) poda de Node3D puro vazio (sobra das fusoes: raiz sem
##    filho, sem script, sem grupo e sem nome de ancora) —
##    menos no p/ arvore percorrer todo quadro.
## Fora: mesma exclusao das fusoes/onda 7 e a praca do farol.
## Nada muda de lugar, colisao ou cor.
func _otimizacao_onda8() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var sombras_desligadas: int = 0
	var superficies_dedup: int = 0
	var gi_desligados: int = 0
	var sombra_dupla_simplificada: int = 0
	var lod_antecipados: int = 0
	var mats_superficie: Dictionary = {}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		var teto: float = _teto_faixa_onda8(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			mi.visibility_range_end_margin = clampf(
				teto * 0.12, 2.0, 6.0)
			faixas_apertadas += 1
		var perto_plafon: bool = zona == "casa" \
			and centro.distance_to(plafon_sala) < 5.5 \
			and tamanho >= 0.35
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and not perto_plafon and zona != "praca" \
				and (tamanho < 1.4 \
					or (fino < 0.06 and tamanho < 3.5)):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombras_desligadas += 1
		elif mi.cast_shadow == \
				GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED \
				and fino >= 0.04 and tamanho >= 0.5:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			sombra_dupla_simplificada += 1
		if mi.gi_mode != GeometryInstance3D.GI_MODE_DISABLED \
				and zona != "praca" \
				and (zona in ["casa", "mercado_dentro", "quintal"] \
					or tamanho < 2.6):
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			gi_desligados += 1
		# LOD mais cedo no miudo (modelo importado com LOD
		# troca antes; malha sem LOD ignora o bias).
		if tamanho < 1.4 and zona != "praca" and mi.lod_bias > 0.55:
			mi.lod_bias = 0.55
			lod_antecipados += 1
		# Material de superficie (so ArrayMesh sem override:
		# com override a superficie nem e lida pelo shader).
		if mi.material_override == null and mi.mesh is ArrayMesh:
			var am := mi.mesh as ArrayMesh
			for si: int in am.get_surface_count():
				var sm := am.surface_get_material(si) \
					as StandardMaterial3D
				if sm == null:
					continue
				var assinatura: String = \
					_assinatura_material_onda7(sm)
				if assinatura == "":
					continue
				if mats_superficie.has(assinatura):
					var canonico: Material = \
						mats_superficie[assinatura]
					if canonico != sm:
						am.surface_set_material(si, canonico)
						superficies_dedup += 1
				else:
					mats_superficie[assinatura] = sm
	# MultiMesh: mesma faixa/sombra/GI pela AABB do lote.
	var mm_faixas: int = 0
	var mm_sombras: int = 0
	var mm_gi: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda8(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mmi.visibility_range_end_margin = clampf(
				teto_mm * 0.12, 2.0, 6.0)
			mm_faixas += 1
		if mmi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and zona_mm != "praca" and tamanho_mm < 1.4:
			mmi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm_sombras += 1
		if mmi.gi_mode != GeometryInstance3D.GI_MODE_DISABLED \
				and zona_mm != "praca" \
				and (zona_mm in ["casa", "mercado_dentro", "quintal"] \
					or tamanho_mm < 2.6):
			mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mm_gi += 1
	# Decal/particula/rotulo/audio: teto barato por zona.
	var decals_apertados: int = 0
	for no_dec: Node in find_children("*", "Decal", true, false):
		var decal := no_dec as Decal
		var teto_dec: float = 30.0 if _zona_onda7(
			decal.global_position) in ["casa", "mercado_dentro",
			"quintal"] else 55.0
		if decal.visibility_range_end <= 0.0 \
				or decal.visibility_range_end > teto_dec:
			decal.visibility_range_end = teto_dec
			decal.visibility_range_end_margin = 6.0
			decals_apertados += 1
	var particulas_limitadas: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		if particulas.fixed_fps <= 0:
			particulas.fixed_fps = 30
			particulas_limitadas += 1
	var rotulos_ajustados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		if rotulo.no_depth_test:
			rotulo.no_depth_test = false
			rotulos_ajustados += 1
	var audios_limitados: int = 0
	for no_audio: Node in find_children("*", "AudioStreamPlayer3D",
			true, false):
		var audio := no_audio as AudioStreamPlayer3D
		if audio.max_distance <= 0.0 or audio.max_distance > 45.0:
			audio.max_distance = 45.0
			audios_limitados += 1
	# Poda de Node3D puro vazio (sobra das fusoes). Grupo,
	# script, filho ou nome de ancora/spawn/ponto protege —
	# e tambem qualquer no guardado em lista/dicionario do
	# mundo (copas fundidas em MultiMesh ficam vazias mas o
	# _process ainda gira o no; podar = cast de objeto livre).
	var referenciados: Dictionary = {}
	for lista_ref: Array in [_copas, _casas_era, _janelas_era,
			_portas_casa, _trafego_rua, _vento_itens, _vizinhos,
			_aves_paradas, _roupas_varal, _pombos, _passaros]:
		for item_ref: Variant in lista_ref:
			if item_ref is Node:
				referenciados[item_ref] = true
			elif item_ref is Dictionary:
				for chave_ref: String in ["no", "pivo"]:
					if (item_ref as Dictionary).get(chave_ref) is Node:
						referenciados[item_ref[chave_ref]] = true
			elif item_ref is Array:
				for sub_ref: Variant in item_ref:
					if sub_ref is Node:
						referenciados[sub_ref] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				referenciados[valor_ref] = true
	if _feixe_farol != null:
		referenciados[_feixe_farol] = true
	var nos_podados: int = 0
	var candidatos: Array = []
	for no_vazio: Node in find_children("*", "Node3D", true, false):
		if no_vazio.get_class() != "Node3D" \
				or no_vazio.get_child_count() > 0 \
				or no_vazio.get_script() != null \
				or not no_vazio.get_groups().is_empty() \
				or referenciados.has(no_vazio) \
				or fora.call(no_vazio):
			continue
		var nome_vazio: String = String(no_vazio.name).to_lower()
		if "ancora" in nome_vazio or "spawn" in nome_vazio \
				or "ponto" in nome_vazio or "marker" in nome_vazio:
			continue
		candidatos.append(no_vazio)
	for no_poda: Node in candidatos:
		if is_instance_valid(no_poda) and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.queue_free()
			nos_podados += 1
	_onda8["otim_faixas_apertadas"] = faixas_apertadas
	_onda8["otim_sombras_desligadas"] = sombras_desligadas
	_onda8["otim_superficies_dedup"] = superficies_dedup
	_onda8["otim_gi_desligados"] = gi_desligados
	_onda8["otim_sombra_dupla_simplificada"] = \
		sombra_dupla_simplificada
	_onda8["otim_lod_antecipados"] = lod_antecipados
	_onda8["otim_multimesh_faixas"] = mm_faixas
	_onda8["otim_multimesh_sombras"] = mm_sombras
	_onda8["otim_multimesh_gi"] = mm_gi
	_onda8["otim_decals_apertados"] = decals_apertados
	_onda8["otim_particulas_fixed_fps"] = particulas_limitadas
	_onda8["otim_rotulos_depth"] = rotulos_ajustados
	_onda8["otim_audios_max_distancia"] = audios_limitados
	_onda8["otim_nos_vazios_podados"] = nos_podados
	_onda8["otim_copas_metade_quadro"] = _copas.size()


## Onda 9 casa/rua (24h): continuacao da onda 8 — otimizacao
## primeiro, detalhe novo so fundido/flat reusando materiais
## CC0 ja cacheados pelas ondas 6-8 (mesmos parametros =
## mesma instancia, zero material novo), ZERO luz nova e
## nenhum asset novo. A passada pos-fusao
## (_otimizacao_onda9, depois da onda 8) desliga o GI fora
## da praca do farol (Mobile nao tem SDFGI/VoxelGI e nao ha
## lightmap: era so custo de estado), aperta faixa/margem
## de histerese mais um degrau, desliga sombra de peca
## <1,8 m, antecipa LOD do medio e poda o vazio que sobrou.
## Os updates das ondas 2-9 passam a alternar metade por
## quadro (tempo absoluto, sem deriva — ver _process).
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda9: Dictionary = {}
var _quadro_ondas: int = 0


func _casa_rua_24h_onda9() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-8: _material_cc0 devolve
	# a instancia cacheada, nenhum material novo entra.
	var mat_jeans: Material = _material_cc0("jeans_tecido",
		Color(0.85, 0.9, 1.0), Vector2(1.8, 1.8), 0.25)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)
	var mat_couro: Material = _material_cc0("couro_sofa",
		Color(0.72, 0.55, 0.42), Vector2(1.2, 1.2), 0.2)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.9, 0.88, 0.86), Vector2(1.3, 1.3), 0.25)
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.9, 0.9, 0.92), Vector2(1.3, 1.3), 0.3)
	var mat_metal_azul: Material = _material_cc0("metal_chapa",
		Color(0.5, 0.64, 0.92), Vector2(1.5, 1.5), 0.2)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de jeans na parede leste da sala, sul do quadro
	# de marmore da onda 8 (flat, alto) com faixa emissiva.
	_caixa_cc0(self, "QuadroJeansSalaLeste",
		Vector3(4.4, 2.0, -10.25), Vector3(0.05, 0.72, 0.92),
		mat_jeans, false)
	e.caixa(Vector3(4.36, 2.0, -10.25), Vector3(0.02, 0.5, 0.7),
		Color(0.5, 0.66, 0.95))
	# Prateleira de deck na cozinha (parede leste, entre o
	# relogio da onda 6 e a prateleira de granito da onda 8,
	# alta p/ nao encostar na cabeca) com 2 potes fundidos.
	_caixa_cc0(self, "PrateleiraDeckCozinha",
		Vector3(4.28, 2.15, -13.7), Vector3(0.28, 0.05, 1.0),
		mat_deck, false)
	a.cilindro(Vector3(4.28, 2.29, -13.95), 0.08, 0.09, 0.22,
		Color(0.7, 0.58, 0.44), 8)
	a.cilindro(Vector3(4.28, 2.27, -13.45), 0.07, 0.08, 0.18,
		Color(0.5, 0.62, 0.7), 8)
	# Painel de couro na parede oeste do quarto superior
	# (flat, norte do painel de deck da onda 6) com faixa azul.
	_caixa_cc0(self, "PainelCouroQuartoSuperior",
		Vector3(-6.42, 4.7, -13.9), Vector3(0.05, 1.1, 1.2),
		mat_couro, false)
	e.caixa(Vector3(-6.38, 5.12, -13.9), Vector3(0.02, 0.05, 0.95),
		Color(0.6, 0.76, 1.0))
	# Painel de granito na parede sul da garagem (flat, alto,
	# oeste do armario alto) com faixa emissiva azul.
	_caixa_cc0(self, "PainelGranitoGaragemSul",
		Vector3(5.45, 2.05, -18.36), Vector3(1.25, 0.9, 0.05),
		mat_granito, false)
	e.caixa(Vector3(5.45, 2.38, -18.32), Vector3(0.95, 0.05, 0.02),
		Color(0.6, 0.76, 1.0))
	# Prateleira de metal no hall da escada (parede leste da
	# ala, alta sobre a estante baixa) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraMetalHallEscada",
		Vector3(6.3, 2.6, -11.8), Vector3(0.24, 0.05, 1.1),
		mat_metal_azul, false)
	a.caixa(Vector3(6.3, 2.78, -12.05), Vector3(0.2, 0.3, 0.42),
		Color(0.6, 0.55, 0.45))
	a.caixa(Vector3(6.3, 2.75, -11.55), Vector3(0.2, 0.24, 0.38),
		Color(0.5, 0.6, 0.68))
	# Pingente de vidro na sacada oeste (animado no update,
	# so antes, sem colisao e sem luz nova): 3 prismas azuis
	# girando devagar, longe do mobile/sino das ondas 7/8.
	var pingente := Node3D.new()
	pingente.name = "PingenteVidroSacada"
	pingente.position = Vector3(-3.8, 5.45, -6.55)
	_antes(pingente)
	add_child(pingente)
	for i_ping: int in 3:
		var prisma := MeshInstance3D.new()
		prisma.name = "PrismaPingenteSacada"
		var malha_p := BoxMesh.new()
		malha_p.size = Vector3(0.06, 0.2, 0.06)
		prisma.mesh = malha_p
		prisma.material_override = C.material(
			Color(0.55, 0.72, 0.98), 0.2)
		var ang_p: float = float(i_ping) * TAU / 3.0
		prisma.position = Vector3(cos(ang_p) * 0.16,
			-0.4 - 0.07 * float(i_ping % 2), sin(ang_p) * 0.16)
		prisma.rotation.y = -ang_p
		prisma.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pingente.add_child(prisma)
	_onda9["pingente_sacada"] = pingente
	_onda9["anim_ref"] = pingente
	a.viga(Vector3(-3.8, 5.85, -6.55), Vector3(-3.8, 5.48, -6.55),
		0.008, metal, 5)  # fio do pingente ate o forro
	# Depois na casa: quadro de jeans caido no chao da sala.
	d.caixa(Vector3(4.05, 0.08, -10.1), Vector3(0.72, 0.06, 0.92),
		Color(0.42, 0.48, 0.6), Basis(Vector3.UP, 0.3))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de deck junto ao muro da frente leste (leste do
	# vaso de pedra da onda 7, longe do caminho de placas e
	# do portao), planta, faixa azul e colisao alta.
	_caixa_cc0(self, "VasoDeckQuintal",
		Vector3(3.7, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_deck, false)
	_colisao_antes("ColisaoVasoDeckQuintal",
		Vector3(3.7, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_deck_quintal",
		Vector3(4.85, 0.2, -3.35), Vector2(-1, 0), "x", 4.25, 1])
	a.esfera(Vector3(3.7, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(3.54, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(3.7, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Depois: vaso de deck quebrado no quintal.
	d.caixa(Vector3(3.75, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.5, 0.44, 0.36), Basis(Vector3.UP, 0.28)
		* Basis(Vector3.BACK, 0.32))

	# ---------- RUA: floreira/banco fora da faixa de passeio ----
	# Floreira de deck na calcada sul (centro-oeste, fora da
	# faixa z=0,9, entre a floreira de pedra da onda 7 e a de
	# metal da onda 8), 3 plantas, faixa azul e colisao.
	_caixa_cc0(self, "FloreiraDeckCalcadaSul",
		Vector3(-1.4, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_deck, false)
	_colisao_antes("ColisaoFloreiraDeckCalcadaSul",
		Vector3(-1.4, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_deck_calcada_sul",
		Vector3(-1.4, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_d: int in 3:
		a.esfera(Vector3(-1.8 + float(i_planta_d) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-1.4, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Banco de pedra com assento de deck na calcada norte
	# leste (fora da faixa z=11,1, entre o totem da onda 5 e
	# o canteiro de arvore), almofadas, faixa azul e colisao.
	_caixa_cc0(self, "BancoPedraCalcadaNorteLeste",
		Vector3(10.15, 0.42, 12.5), Vector3(1.5, 0.78, 0.55),
		mat_pedra, false)
	_caixa_cc0(self, "AssentoDeckBancoNorteLeste",
		Vector3(10.15, 0.84, 12.5), Vector3(1.56, 0.07, 0.6),
		mat_deck, false)
	_colisao_antes("ColisaoBancoPedraCalcadaNorteLeste",
		Vector3(10.15, 0.48, 12.5), Vector3(1.56, 0.96, 0.62))
	colisoes += 1
	empurroes.append(["banco_pedra_calcada_norte_leste",
		Vector3(10.15, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	a.caixa(Vector3(9.8, 0.93, 12.5), Vector3(0.55, 0.1, 0.45),
		Color(0.5, 0.6, 0.72))
	a.caixa(Vector3(10.48, 0.93, 12.5), Vector3(0.55, 0.1, 0.45),
		Color(0.58, 0.5, 0.66))
	e.caixa(Vector3(10.15, 0.6, 12.2), Vector3(0.8, 0.06, 0.03),
		Color(0.6, 0.76, 1.0))
	# Depois na rua: floreira tombada e banco quebrado.
	d.caixa(Vector3(-1.35, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.52, 0.47, 0.4), Basis(Vector3.UP, -0.18)
		* Basis(Vector3.BACK, 0.24))
	d.caixa(Vector3(10.2, 0.3, 12.45), Vector3(1.45, 0.55, 0.52),
		Color(0.52, 0.5, 0.48), Basis(Vector3.UP, -0.13))

	_onda9["colisoes_novas"] = colisoes
	_onda9["empurroes"] = empurroes
	_onda9["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), faixa mais curta que a da onda 8, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda9AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda9Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 46.0
	mi_a.visibility_range_end_margin = 5.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda9Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 60.0
	mi_s.visibility_range_end_margin = 7.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda9DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda9Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 46.0
	mi_d.visibility_range_end_margin = 5.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda9Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 80.0
	mi_e.visibility_range_end_margin = 9.0
	raiz_a.add_child(mi_e)
	_onda9["mat_emissivo"] = mat_emissivo


## Animacao da onda 9 (so antes): pingente de vidro da sacada
## girando devagar e emissivo da camada respirando (fase
## propria). Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda9(_delta: float) -> void:
	if not era_antes or _onda9.is_empty():
		return
	var t: float = _tempo
	var pingente := _onda9.get("pingente_sacada") as Node3D
	if pingente != null and is_instance_valid(pingente):
		pingente.rotation.y = t * 0.55 + 0.25 * sin(t * 0.6)
		pingente.rotation.z = 0.05 * sin(t * 1.2 + 0.4)
	var mat_e := _onda9.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.3 + 1.4)


## Teto de faixa da onda 9: um degrau abaixo da onda 8 no
## miudo/medio (estrutura e praca intocadas — silhueta fica).
func _teto_faixa_onda9(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 20.0 if tamanho < 1.1 else \
				(28.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 24.0 if tamanho < 1.1 else \
				(35.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0
		_:
			return 31.0 if tamanho < 1.1 else \
				(52.0 if tamanho < 2.6 else 115.0)


## Passada de otimizacao da onda 9, DEPOIS da onda 8:
## 1) faixa mais um degrau no miudo/medio (so aperta) e
##    margem de histerese menor (clamp 6% da faixa, 1,2-3 m:
##    o pop-in nao muda, o desenho alem da faixa encolhe);
## 2) sombra desligada de peca <1,8 m e flat <9 cm (exceto
##    raio do plafon da sala e a praca do farol);
## 3) GI desligado em tudo fora da praca (a onda 8 manteve a
##    estrutura grande da rua; sem SDFGI/VoxelGI no Mobile e
##    sem lightmap, era so estado — a praca mantem p/ bake
##    futuro do farol);
## 4) lod_bias: miudo 0,45, medio 0,7 (quem tem LOD troca
##    antes; malha sem LOD ignora);
## 5) MultiMesh com a mesma faixa/margem/GI pela AABB;
## 6) rotulo/particula com faixa mais curta e audio 3D com
##    teto por zona (interior 32 m, rua 42 m);
## 7) poda de Node3D puro vazio que sobrou das fusoes do
##    detalhe novo (mesma protecao da onda 8).
## Fora: mesma exclusao das fusoes/ondas 7-8 e a praca.
## Nada muda de lugar, colisao ou cor.
func _otimizacao_onda9() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var margens_apertadas: int = 0
	var sombras_desligadas: int = 0
	var gi_desligados: int = 0
	var lod_antecipados: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		var teto: float = _teto_faixa_onda9(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			faixas_apertadas += 1
		if zona != "praca" and mi.visibility_range_end > 0.0:
			var margem: float = clampf(
				mi.visibility_range_end * 0.06, 1.2, 3.0)
			if mi.visibility_range_end_margin > margem:
				mi.visibility_range_end_margin = margem
				margens_apertadas += 1
		var perto_plafon: bool = zona == "casa" \
			and centro.distance_to(plafon_sala) < 5.5 \
			and tamanho >= 0.35
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and not perto_plafon and zona != "praca" \
				and (tamanho < 1.8 \
					or (fino < 0.09 and tamanho < 4.0)):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombras_desligadas += 1
		if mi.gi_mode != GeometryInstance3D.GI_MODE_DISABLED \
				and zona != "praca":
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			gi_desligados += 1
		var lod_alvo: float = 0.45 if tamanho < 1.4 else \
			(0.7 if tamanho < 2.6 else 1.0)
		if zona != "praca" and mi.lod_bias > lod_alvo:
			mi.lod_bias = lod_alvo
			lod_antecipados += 1
	# MultiMesh: mesma faixa/margem/GI pela AABB do lote.
	var mm_faixas: int = 0
	var mm_margens: int = 0
	var mm_gi: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda9(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mm_faixas += 1
		if zona_mm != "praca" and mmi.visibility_range_end > 0.0:
			var margem_mm: float = clampf(
				mmi.visibility_range_end * 0.06, 1.2, 3.0)
			if mmi.visibility_range_end_margin > margem_mm:
				mmi.visibility_range_end_margin = margem_mm
				mm_margens += 1
		if mmi.gi_mode != GeometryInstance3D.GI_MODE_DISABLED \
				and zona_mm != "praca":
			mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mm_gi += 1
	# Rotulo/particula/audio: faixa/teto mais curto por zona.
	var rotulos_apertados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		var teto_rot: float = 24.0 if _zona_onda7(
			rotulo.global_position) in ["casa", "mercado_dentro"] \
			else 48.0
		if rotulo.visibility_range_end <= 0.0 \
				or rotulo.visibility_range_end > teto_rot:
			rotulo.visibility_range_end = teto_rot
			rotulo.visibility_range_end_margin = 3.0
			rotulos_apertados += 1
	var particulas_apertadas: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		var zona_part: String = _zona_onda7(
			particulas.global_position)
		if zona_part == "praca":
			continue
		var teto_part: float = 26.0 if zona_part in \
			["casa", "mercado_dentro", "quintal"] else 48.0
		if particulas.visibility_range_end <= 0.0 \
				or particulas.visibility_range_end > teto_part:
			particulas.visibility_range_end = teto_part
			particulas.visibility_range_end_margin = 3.0
			particulas_apertadas += 1
	var audios_limitados: int = 0
	for no_audio: Node in find_children("*", "AudioStreamPlayer3D",
			true, false):
		var audio := no_audio as AudioStreamPlayer3D
		var teto_audio: float = 32.0 if _zona_onda7(
			audio.global_position) in ["casa", "mercado_dentro",
			"quintal"] else 42.0
		if audio.max_distance <= 0.0 \
				or audio.max_distance > teto_audio:
			audio.max_distance = teto_audio
			audios_limitados += 1
	# Poda de Node3D puro vazio (sobra das fusoes do detalhe
	# novo), com a mesma protecao da onda 8 + _onda9.
	var referenciados: Dictionary = {}
	for lista_ref: Array in [_copas, _casas_era, _janelas_era,
			_portas_casa, _trafego_rua, _vento_itens, _vizinhos,
			_aves_paradas, _roupas_varal, _pombos, _passaros]:
		for item_ref: Variant in lista_ref:
			if item_ref is Node:
				referenciados[item_ref] = true
			elif item_ref is Dictionary:
				for chave_ref: String in ["no", "pivo"]:
					if (item_ref as Dictionary).get(chave_ref) is Node:
						referenciados[item_ref[chave_ref]] = true
			elif item_ref is Array:
				for sub_ref: Variant in item_ref:
					if sub_ref is Node:
						referenciados[sub_ref] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_onda9, _cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				referenciados[valor_ref] = true
	if _feixe_farol != null:
		referenciados[_feixe_farol] = true
	var nos_podados: int = 0
	var candidatos: Array = []
	for no_vazio: Node in find_children("*", "Node3D", true, false):
		if no_vazio.get_class() != "Node3D" \
				or no_vazio.get_child_count() > 0 \
				or no_vazio.get_script() != null \
				or not no_vazio.get_groups().is_empty() \
				or referenciados.has(no_vazio) \
				or fora.call(no_vazio):
			continue
		var nome_vazio: String = String(no_vazio.name).to_lower()
		if "ancora" in nome_vazio or "spawn" in nome_vazio \
				or "ponto" in nome_vazio or "marker" in nome_vazio:
			continue
		candidatos.append(no_vazio)
	for no_poda: Node in candidatos:
		if is_instance_valid(no_poda) and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.queue_free()
			nos_podados += 1
	_onda9["otim_faixas_apertadas"] = faixas_apertadas
	_onda9["otim_margens_apertadas"] = margens_apertadas
	_onda9["otim_sombras_desligadas"] = sombras_desligadas
	_onda9["otim_gi_desligados"] = gi_desligados
	_onda9["otim_lod_antecipados"] = lod_antecipados
	_onda9["otim_multimesh_faixas"] = mm_faixas
	_onda9["otim_multimesh_margens"] = mm_margens
	_onda9["otim_multimesh_gi"] = mm_gi
	_onda9["otim_rotulos_apertados"] = rotulos_apertados
	_onda9["otim_particulas_apertadas"] = particulas_apertadas
	_onda9["otim_audios_max_distancia"] = audios_limitados
	_onda9["otim_nos_vazios_podados"] = nos_podados
	_onda9["otim_updates_metade_quadro"] = 8

## Onda 10 casa/rua (24h): continuacao da onda 9 — otimizacao
## primeiro, detalhe novo so fundido/flat reusando materiais
## CC0 ja cacheados pelas ondas 6-9 (mesmos parametros =
## mesma instancia, zero material CC0 novo), ZERO luz nova e
## nenhum asset novo. A passada pos-fusao
## (_otimizacao_onda10, depois da onda 9) aperta faixa/margem
## mais um degrau, desliga sombra de peca <2,2 m, antecipa
## LOD, aproxima o distance_fade das luzes posicionais
## (comeca a apagar mais cedo quando longe), baixa
## particula p/ fixed_fps 24 e poda o vazio que sobrou.
## Roupas/pombos/passaros/TV/fogo/agua do _process passam a
## alternar metade por quadro (tempo absoluto, sem deriva).
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda10: Dictionary = {}


func _casa_rua_24h_onda10() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-9: _material_cc0 devolve
	# a instancia cacheada, nenhum material CC0 novo entra.
	var mat_veludo: Material = _material_cc0("veludo_cortina",
		Color(0.62, 0.5, 0.72), Vector2(1.2, 1.2), 0.15)
	var mat_marmore: Material = _material_cc0("marmore_bancada",
		Color(0.95, 0.94, 0.92), Vector2(1.2, 1.2), 0.25)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.9, 0.88, 0.86), Vector2(1.3, 1.3), 0.25)
	var mat_jeans: Material = _material_cc0("jeans_tecido",
		Color(0.85, 0.9, 1.0), Vector2(1.8, 1.8), 0.25)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de veludo na parede leste, entre o quadro de
	# jeans da onda 9 e a cozinha (flat, alto) + faixa azul.
	_caixa_cc0(self, "QuadroVeludoSalaLeste",
		Vector3(4.4, 2.0, -12.05), Vector3(0.05, 0.72, 0.92),
		mat_veludo, false)
	e.caixa(Vector3(4.36, 2.0, -12.05), Vector3(0.02, 0.5, 0.7),
		Color(0.62, 0.55, 0.95))
	# Prateleira de marmore na cozinha (parede leste, sul da
	# prateleira de granito da onda 8, alta) com 2 potes.
	_caixa_cc0(self, "PrateleiraMarmoreCozinha",
		Vector3(4.28, 2.05, -16.15), Vector3(0.28, 0.05, 1.0),
		mat_marmore, false)
	a.cilindro(Vector3(4.28, 2.19, -16.4), 0.08, 0.09, 0.22,
		Color(0.72, 0.6, 0.46), 8)
	a.cilindro(Vector3(4.28, 2.17, -15.9), 0.07, 0.08, 0.18,
		Color(0.52, 0.64, 0.72), 8)
	# Painel de veludo na parede oeste do quarto superior
	# (flat, norte do painel de couro da onda 9) + faixa azul.
	_caixa_cc0(self, "PainelVeludoQuartoSuperior",
		Vector3(-6.42, 4.7, -12.15), Vector3(0.05, 1.1, 1.2),
		mat_veludo, false)
	e.caixa(Vector3(-6.38, 5.12, -12.15), Vector3(0.02, 0.05, 0.95),
		Color(0.62, 0.55, 0.95))
	# Painel de jeans na parede oeste da garagem (flat, sul
	# do painel de deck da onda 7) com faixa emissiva azul.
	_caixa_cc0(self, "PainelJeansGaragemOeste",
		Vector3(4.62, 2.1, -17.85), Vector3(0.06, 1.05, 1.15),
		mat_jeans, false)
	e.caixa(Vector3(4.66, 2.45, -17.85), Vector3(0.02, 0.05, 0.9),
		Color(0.5, 0.66, 0.95))
	# Prateleira de deck no hall da escada (parede leste da
	# ala, sul da prateleira de metal da onda 9, alta sobre
	# a rota da escada) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraDeckHallEscada",
		Vector3(6.3, 2.6, -13.65), Vector3(0.24, 0.05, 1.1),
		mat_deck, false)
	a.caixa(Vector3(6.3, 2.78, -13.9), Vector3(0.2, 0.3, 0.42),
		Color(0.62, 0.57, 0.47))
	a.caixa(Vector3(6.3, 2.75, -13.4), Vector3(0.2, 0.24, 0.38),
		Color(0.52, 0.62, 0.7))
	# Girandola da sacada (animada no update, so antes, sem
	# colisao e sem luz nova): 4 pas girando no vento, longe
	# do mobile/sino/pingente das ondas 7-9 e da janela ampla.
	var girandola := Node3D.new()
	girandola.name = "GirandolaSacada"
	girandola.position = Vector3(-1.65, 5.35, -6.55)
	_antes(girandola)
	add_child(girandola)
	for i_pa: int in 4:
		var pa := MeshInstance3D.new()
		pa.name = "PaGirandolaSacada"
		var malha_pa := BoxMesh.new()
		malha_pa.size = Vector3(0.05, 0.34, 0.02)
		pa.mesh = malha_pa
		pa.material_override = C.material(
			Color(0.72, 0.62, 0.9), 0.25)
		var ang_pa: float = float(i_pa) * TAU / 4.0
		pa.position = Vector3(cos(ang_pa) * 0.17,
			sin(ang_pa) * 0.17, 0.0)
		pa.rotation.z = ang_pa + 0.5
		pa.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		girandola.add_child(pa)
	_onda10["girandola_sacada"] = girandola
	_onda10["anim_ref"] = girandola
	a.viga(Vector3(-1.65, 5.85, -6.55), Vector3(-1.65, 5.4, -6.55),
		0.008, metal, 5)  # fio da girandola ate o forro
	# Depois na casa: quadro de veludo caido no chao.
	d.caixa(Vector3(4.05, 0.08, -11.9), Vector3(0.72, 0.06, 0.92),
		Color(0.45, 0.4, 0.55), Basis(Vector3.UP, -0.25))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de granito junto ao muro da frente oeste (oeste do
	# caminho do portao, longe dos vasos das ondas 7/9),
	# planta, faixa azul e colisao alta.
	_caixa_cc0(self, "VasoGranitoQuintal",
		Vector3(-3.4, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_granito, false)
	_colisao_antes("ColisaoVasoGranitoQuintal",
		Vector3(-3.4, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_granito_quintal",
		Vector3(-3.4, 0.2, -4.6), Vector2(0, 1), "z", -3.9, -1])
	a.esfera(Vector3(-3.4, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(-3.56, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(-3.4, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.62, 0.55, 0.95))
	# Depois: vaso de granito quebrado no quintal.
	d.caixa(Vector3(-3.35, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.52, 0.5, 0.48), Basis(Vector3.UP, -0.3)
		* Basis(Vector3.BACK, 0.3))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de granito na calcada sul (leste, fora da
	# faixa z=0,9, leste da floreira de metal da onda 8),
	# 3 plantas, faixa azul e colisao.
	_caixa_cc0(self, "FloreiraGranitoCalcadaSul",
		Vector3(5.9, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_granito, false)
	_colisao_antes("ColisaoFloreiraGranitoCalcadaSul",
		Vector3(5.9, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_granito_calcada_sul",
		Vector3(5.9, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_g: int in 3:
		a.esfera(Vector3(5.5 + float(i_planta_g) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(5.9, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.62, 0.55, 0.95))
	# Floreira de marmore na calcada norte (centro, fora da
	# faixa z=11,1, entre o banco da onda 8 e a floreira de
	# metal da onda 7), 3 plantas, faixa azul e colisao.
	_caixa_cc0(self, "FloreiraMarmoreCalcadaNorte",
		Vector3(1.2, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_marmore, false)
	_colisao_antes("ColisaoFloreiraMarmoreCalcadaNorte",
		Vector3(1.2, 0.45, 12.5), Vector3(1.36, 0.92, 0.61))
	colisoes += 1
	empurroes.append(["floreira_marmore_calcada_norte",
		Vector3(1.2, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_m: int in 3:
		a.esfera(Vector3(0.8 + float(i_planta_m) * 0.4, 0.88, 12.5),
			0.23, Color(0.36, 0.54, 0.38), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(1.2, 0.58, 12.2), Vector3(0.65, 0.06, 0.03),
		Color(0.62, 0.55, 0.95))
	# Depois na rua: floreiras tombadas.
	d.caixa(Vector3(5.95, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.54, 0.52, 0.5), Basis(Vector3.UP, 0.16)
		* Basis(Vector3.BACK, 0.22))
	d.caixa(Vector3(1.25, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.55, 0.53, 0.51), Basis(Vector3.UP, -0.14)
		* Basis(Vector3.BACK, -0.2))

	_onda10["colisoes_novas"] = colisoes
	_onda10["empurroes"] = empurroes
	_onda10["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), faixa mais curta que a da onda 9, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda10AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda10Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 42.0
	mi_a.visibility_range_end_margin = 4.0
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda10Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 54.0
	mi_s.visibility_range_end_margin = 6.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda10DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda10Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 42.0
	mi_d.visibility_range_end_margin = 4.0
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda10Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 72.0
	mi_e.visibility_range_end_margin = 7.0
	raiz_a.add_child(mi_e)
	_onda10["mat_emissivo"] = mat_emissivo


## Animacao da onda 10 (so antes): girandola da sacada
## girando no vento e emissivo da camada respirando (fase
## propria). Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda10(_delta: float) -> void:
	if not era_antes or _onda10.is_empty():
		return
	var t: float = _tempo
	var girandola := _onda10.get("girandola_sacada") as Node3D
	if girandola != null and is_instance_valid(girandola):
		girandola.rotation.z = t * 1.9 + 0.35 * sin(t * 0.8)
		girandola.rotation.y = 0.18 * sin(t * 0.6 + 0.7)
	var mat_e := _onda10.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.5 + 2.1)


## Teto de faixa da onda 10: um degrau abaixo da onda 9 no
## miudo/medio (estrutura e praca intocadas — silhueta fica).
func _teto_faixa_onda10(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 18.0 if tamanho < 1.1 else \
				(25.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 22.0 if tamanho < 1.1 else \
				(32.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0
		_:
			return 28.0 if tamanho < 1.1 else \
				(48.0 if tamanho < 2.6 else 115.0)


## Passada de otimizacao da onda 10, DEPOIS da onda 9:
## 1) faixa mais um degrau no miudo/medio (so aperta) e
##    margem de histerese menor (clamp 4% da faixa, 1-2,4 m:
##    o pop-in nao muda, o desenho alem da faixa encolhe);
## 2) sombra desligada de peca <2,2 m e flat <12 cm (exceto
##    raio do plafon da sala e a praca do farol);
## 3) lod_bias: miudo 0,35, medio 0,6, grande <4 m 0,85
##    (quem tem LOD troca antes; malha sem LOD ignora);
## 4) MultiMesh com a mesma faixa/margem pela AABB;
## 5) luz posicional: distance_fade comeca alcance+5 (era
##    +9), comprimento 6 (era 8), sombra some em alcance+3
##    (era +6) — luz longe apaga mais cedo, perto nao muda;
## 6) rotulo/particula com faixa mais curta, particula com
##    fixed_fps 24 (era 30) e audio 3D com teto por zona
##    (interior 28 m, rua 38 m);
## 7) poda de Node3D puro vazio que sobrou das fusoes do
##    detalhe novo (mesma protecao da onda 9 + _onda10).
## Fora: mesma exclusao das fusoes/ondas 7-9 e a praca.
## Nada muda de lugar, colisao ou cor.
func _otimizacao_onda10() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var margens_apertadas: int = 0
	var sombras_desligadas: int = 0
	var lod_antecipados: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		var teto: float = _teto_faixa_onda10(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			faixas_apertadas += 1
		if zona != "praca" and mi.visibility_range_end > 0.0:
			var margem: float = clampf(
				mi.visibility_range_end * 0.04, 1.0, 2.4)
			if mi.visibility_range_end_margin > margem:
				mi.visibility_range_end_margin = margem
				margens_apertadas += 1
		var perto_plafon: bool = zona == "casa" \
			and centro.distance_to(plafon_sala) < 5.5 \
			and tamanho >= 0.35
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and not perto_plafon and zona != "praca" \
				and (tamanho < 2.2 \
					or (fino < 0.12 and tamanho < 4.5)):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombras_desligadas += 1
		var lod_alvo: float = 0.35 if tamanho < 1.4 else \
			(0.6 if tamanho < 2.6 else \
			(0.85 if tamanho < 4.0 else 1.0))
		if zona != "praca" and mi.lod_bias > lod_alvo:
			mi.lod_bias = lod_alvo
			lod_antecipados += 1
	# MultiMesh: mesma faixa/margem pela AABB do lote.
	var mm_faixas: int = 0
	var mm_margens: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda10(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mm_faixas += 1
		if zona_mm != "praca" and mmi.visibility_range_end > 0.0:
			var margem_mm: float = clampf(
				mmi.visibility_range_end * 0.04, 1.0, 2.4)
			if mmi.visibility_range_end_margin > margem_mm:
				mmi.visibility_range_end_margin = margem_mm
				mm_margens += 1
	# Luz posicional: fade mais cedo (so aperta, praca fora).
	var luzes_fade_apertadas: int = 0
	for no_luz: Node in find_children("*", "Light3D", true, false):
		if no_luz is DirectionalLight3D:
			continue
		var luz := no_luz as Light3D
		if _zona_onda7(luz.global_position) == "praca":
			continue
		var alcance: float = 0.0
		if luz is OmniLight3D:
			alcance = (luz as OmniLight3D).omni_range
		elif luz is SpotLight3D:
			alcance = (luz as SpotLight3D).spot_range
		if alcance <= 0.0 or not luz.distance_fade_enabled:
			continue
		var mudou: bool = false
		if luz.distance_fade_begin > alcance + 5.0:
			luz.distance_fade_begin = alcance + 5.0
			mudou = true
		if luz.distance_fade_length > 6.0:
			luz.distance_fade_length = 6.0
			mudou = true
		if luz.distance_fade_shadow > alcance + 3.0:
			luz.distance_fade_shadow = alcance + 3.0
			mudou = true
		if mudou:
			luzes_fade_apertadas += 1
	# Rotulo/particula/audio: faixa/teto mais curto por zona.
	var rotulos_apertados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		var teto_rot: float = 20.0 if _zona_onda7(
			rotulo.global_position) in ["casa", "mercado_dentro"] \
			else 42.0
		if rotulo.visibility_range_end <= 0.0 \
				or rotulo.visibility_range_end > teto_rot:
			rotulo.visibility_range_end = teto_rot
			rotulo.visibility_range_end_margin = 2.5
			rotulos_apertados += 1
	var particulas_apertadas: int = 0
	var particulas_fixed_fps: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		var zona_part: String = _zona_onda7(
			particulas.global_position)
		if zona_part == "praca":
			continue
		var teto_part: float = 22.0 if zona_part in \
			["casa", "mercado_dentro", "quintal"] else 42.0
		if particulas.visibility_range_end <= 0.0 \
				or particulas.visibility_range_end > teto_part:
			particulas.visibility_range_end = teto_part
			particulas.visibility_range_end_margin = 2.5
			particulas_apertadas += 1
		if particulas.fixed_fps > 24:
			particulas.fixed_fps = 24
			particulas_fixed_fps += 1
	var audios_limitados: int = 0
	for no_audio: Node in find_children("*", "AudioStreamPlayer3D",
			true, false):
		var audio := no_audio as AudioStreamPlayer3D
		var teto_audio: float = 28.0 if _zona_onda7(
			audio.global_position) in ["casa", "mercado_dentro",
			"quintal"] else 38.0
		if audio.max_distance <= 0.0 \
				or audio.max_distance > teto_audio:
			audio.max_distance = teto_audio
			audios_limitados += 1
	# Poda de Node3D puro vazio (sobra das fusoes do detalhe
	# novo), com a mesma protecao da onda 9 + _onda10.
	var referenciados: Dictionary = {}
	for lista_ref: Array in [_copas, _casas_era, _janelas_era,
			_portas_casa, _trafego_rua, _vento_itens, _vizinhos,
			_aves_paradas, _roupas_varal, _pombos, _passaros]:
		for item_ref: Variant in lista_ref:
			if item_ref is Node:
				referenciados[item_ref] = true
			elif item_ref is Dictionary:
				for chave_ref: String in ["no", "pivo"]:
					if (item_ref as Dictionary).get(chave_ref) is Node:
						referenciados[item_ref[chave_ref]] = true
			elif item_ref is Array:
				for sub_ref: Variant in item_ref:
					if sub_ref is Node:
						referenciados[sub_ref] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_onda9, _onda10, _cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				referenciados[valor_ref] = true
	if _feixe_farol != null:
		referenciados[_feixe_farol] = true
	var nos_podados: int = 0
	var candidatos: Array = []
	for no_vazio: Node in find_children("*", "Node3D", true, false):
		if no_vazio.get_class() != "Node3D" \
				or no_vazio.get_child_count() > 0 \
				or no_vazio.get_script() != null \
				or not no_vazio.get_groups().is_empty() \
				or referenciados.has(no_vazio) \
				or fora.call(no_vazio):
			continue
		var nome_vazio: String = String(no_vazio.name).to_lower()
		if "ancora" in nome_vazio or "spawn" in nome_vazio \
				or "ponto" in nome_vazio or "marker" in nome_vazio:
			continue
		candidatos.append(no_vazio)
	for no_poda: Node in candidatos:
		if is_instance_valid(no_poda) and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.queue_free()
			nos_podados += 1
	_onda10["otim_faixas_apertadas"] = faixas_apertadas
	_onda10["otim_margens_apertadas"] = margens_apertadas
	_onda10["otim_sombras_desligadas"] = sombras_desligadas
	_onda10["otim_lod_antecipados"] = lod_antecipados
	_onda10["otim_multimesh_faixas"] = mm_faixas
	_onda10["otim_multimesh_margens"] = mm_margens
	_onda10["otim_luzes_fade_apertadas"] = luzes_fade_apertadas
	_onda10["otim_rotulos_apertados"] = rotulos_apertados
	_onda10["otim_particulas_apertadas"] = particulas_apertadas
	_onda10["otim_particulas_fixed_fps_24"] = particulas_fixed_fps
	_onda10["otim_audios_max_distancia"] = audios_limitados
	_onda10["otim_nos_vazios_podados"] = nos_podados
	_onda10["otim_updates_metade_quadro"] = 9

## ================================================================
## ONDA 11 (24h, casa/rua/otimizacao): otimizacao primeiro,
## detalhe novo so fundido/flat reusando materiais CC0 ja
## cacheados pelas ondas 6-10 (mesmos parametros = mesma
## instancia, zero material CC0 novo), ZERO luz nova e
## nenhum asset novo. A passada pos-fusao
## (_otimizacao_onda11, depois da onda 10) aperta faixa/margem
## mais um degrau, desliga sombra de peca <2,5 m, antecipa
## LOD, aproxima o distance_fade das luzes posicionais,
## baixa particula p/ fixed_fps 20 + amount x0,85 e
## poda o vazio que sobrou. _atualizar_casa_500 e
## _atualizar_rua_viva do _process passam a alternar metade
## por quadro com delta dobrado (integradores preservam a
## velocidade; partes de tempo absoluto nao derivam).
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda11: Dictionary = {}


func _casa_rua_24h_onda11() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-10: _material_cc0 devolve
	# a instancia cacheada, nenhum material CC0 novo entra.
	var mat_couro: Material = _material_cc0("couro_sofa",
		Color(0.72, 0.55, 0.42), Vector2(1.2, 1.2), 0.2)
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.9, 0.9, 0.92), Vector2(1.3, 1.3), 0.3)
	var mat_marmore: Material = _material_cc0("marmore_bancada",
		Color(0.95, 0.94, 0.92), Vector2(1.2, 1.2), 0.25)
	var mat_metal_azul: Material = _material_cc0("metal_chapa",
		Color(0.5, 0.64, 0.92), Vector2(1.5, 1.5), 0.2)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.92, 0.85, 0.8), Vector2(1.4, 1.4), 0.3)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de couro na parede leste da sala, no vao entre o
	# quadro de marmore da onda 8 e o de jeans da onda 9
	# (flat, alto) + faixa emissiva ambar.
	_caixa_cc0(self, "QuadroCouroSalaLeste",
		Vector3(4.4, 2.0, -9.27), Vector3(0.05, 0.72, 0.8),
		mat_couro, false)
	e.caixa(Vector3(4.36, 2.0, -9.27), Vector3(0.02, 0.5, 0.6),
		Color(0.95, 0.72, 0.42))
	# Prateleira de pedra na cozinha (parede leste, sul da
	# prateleira de marmore da onda 10, alta) com 2 potes.
	_caixa_cc0(self, "PrateleiraPedraCozinha",
		Vector3(4.28, 2.05, -17.3), Vector3(0.28, 0.05, 1.0),
		mat_pedra, false)
	a.cilindro(Vector3(4.28, 2.19, -17.55), 0.08, 0.09, 0.22,
		Color(0.66, 0.58, 0.48), 8)
	a.cilindro(Vector3(4.28, 2.17, -17.05), 0.07, 0.08, 0.18,
		Color(0.58, 0.66, 0.6), 8)
	# Painel de metal azul na parede leste do escritorio
	# superior (flat, norte do painel de tijolo da onda 7)
	# com faixa emissiva ambar.
	_caixa_cc0(self, "PainelMetalEscritorioSuperior",
		Vector3(4.42, 4.85, -9.15), Vector3(0.06, 1.1, 1.1),
		mat_metal_azul, false)
	e.caixa(Vector3(4.38, 5.22, -9.15), Vector3(0.02, 0.05, 0.85),
		Color(0.95, 0.72, 0.42))
	# Painel de tijolo na parede sul da garagem (flat, leste
	# do painel de granito da onda 9) com faixa ambar.
	_caixa_cc0(self, "PainelTijoloGaragemSul",
		Vector3(6.12, 2.05, -18.36), Vector3(0.62, 0.9, 0.05),
		mat_tijolo, false)
	e.caixa(Vector3(6.12, 2.38, -18.32), Vector3(0.45, 0.05, 0.02),
		Color(0.95, 0.72, 0.42))
	# Prateleira de marmore no hall da escada (parede leste
	# da ala, no vao entre as prateleiras das ondas 9 e 10,
	# alta sobre a rota) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraMarmoreHallEscada",
		Vector3(6.3, 2.6, -12.72), Vector3(0.24, 0.05, 0.7),
		mat_marmore, false)
	a.caixa(Vector3(6.3, 2.77, -12.88), Vector3(0.2, 0.28, 0.3),
		Color(0.6, 0.55, 0.46))
	a.caixa(Vector3(6.3, 2.74, -12.55), Vector3(0.2, 0.22, 0.26),
		Color(0.55, 0.6, 0.68))
	# Catavento na ponta oeste da sacada (animado no update,
	# so antes, sem colisao e sem luz nova): 4 pas girando
	# no vento, longe do mobile/sino/pingente/girandola das
	# ondas 7-10 e da janela ampla.
	var catavento := Node3D.new()
	catavento.name = "CataventoSacada"
	catavento.position = Vector3(-5.6, 5.35, -6.55)
	_antes(catavento)
	add_child(catavento)
	for i_pa: int in 4:
		var pa := MeshInstance3D.new()
		pa.name = "PaCataventoSacada"
		var malha_pa := BoxMesh.new()
		malha_pa.size = Vector3(0.05, 0.32, 0.02)
		pa.mesh = malha_pa
		pa.material_override = C.material(
			Color(0.9, 0.7, 0.42), 0.25)
		var ang_pa: float = float(i_pa) * TAU / 4.0 + 0.4
		pa.position = Vector3(cos(ang_pa) * 0.16,
			sin(ang_pa) * 0.16, 0.0)
		pa.rotation.z = ang_pa - 0.5
		pa.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		catavento.add_child(pa)
	_onda11["catavento_sacada"] = catavento
	_onda11["anim_ref"] = catavento
	a.viga(Vector3(-5.6, 5.85, -6.55), Vector3(-5.6, 5.4, -6.55),
		0.008, metal, 5)  # fio do catavento ate o forro
	# Depois na casa: quadro de couro caido no chao.
	d.caixa(Vector3(4.05, 0.08, -9.15), Vector3(0.72, 0.06, 0.8),
		Color(0.5, 0.42, 0.36), Basis(Vector3.UP, 0.22))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de tijolo junto ao muro da frente leste (leste do
	# vaso de deck da onda 9, longe do caminho do portao),
	# planta, faixa ambar e colisao alta.
	_caixa_cc0(self, "VasoTijoloQuintal",
		Vector3(5.6, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_tijolo, false)
	_colisao_antes("ColisaoVasoTijoloQuintal",
		Vector3(5.6, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_tijolo_quintal",
		Vector3(4.7, 0.2, -3.35), Vector2(1, 0), "x", 5.05, -1])
	a.esfera(Vector3(5.6, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(5.44, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(5.6, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois: vaso de tijolo quebrado no quintal.
	d.caixa(Vector3(5.65, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.55, 0.45, 0.4), Basis(Vector3.UP, 0.3)
		* Basis(Vector3.BACK, -0.3))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de pedra na calcada sul (leste, fora da faixa
	# z=0,9, leste da floreira de granito da onda 10),
	# 3 plantas, faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraPedraCalcadaSul",
		Vector3(8.8, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_pedra, false)
	_colisao_antes("ColisaoFloreiraPedraCalcadaSul",
		Vector3(8.8, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_pedra_calcada_sul",
		Vector3(8.8, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_p: int in 3:
		a.esfera(Vector3(8.4 + float(i_planta_p) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(8.8, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Floreira de tijolo na calcada norte (oeste, fora da
	# faixa z=11,1, oeste do vaso da onda 7), 3 plantas,
	# faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraTijoloCalcadaNorte",
		Vector3(-10.5, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_tijolo, false)
	_colisao_antes("ColisaoFloreiraTijoloCalcadaNorte",
		Vector3(-10.5, 0.45, 12.5), Vector3(1.36, 0.92, 0.61))
	colisoes += 1
	empurroes.append(["floreira_tijolo_calcada_norte",
		Vector3(-10.5, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_t: int in 3:
		a.esfera(Vector3(-10.9 + float(i_planta_t) * 0.4, 0.88, 12.5),
			0.23, Color(0.36, 0.54, 0.38), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-10.5, 0.58, 12.2), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois na rua: floreiras tombadas.
	d.caixa(Vector3(8.85, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.54, 0.52, 0.5), Basis(Vector3.UP, -0.16)
		* Basis(Vector3.BACK, -0.22))
	d.caixa(Vector3(-10.45, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.56, 0.48, 0.42), Basis(Vector3.UP, 0.14)
		* Basis(Vector3.BACK, 0.2))

	_onda11["colisoes_novas"] = colisoes
	_onda11["empurroes"] = empurroes
	_onda11["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), faixa mais curta que a da onda 10, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda11AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda11Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 38.0
	mi_a.visibility_range_end_margin = 3.5
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda11Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 50.0
	mi_s.visibility_range_end_margin = 5.0
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda11DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda11Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 38.0
	mi_d.visibility_range_end_margin = 3.5
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda11Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 66.0
	mi_e.visibility_range_end_margin = 6.0
	raiz_a.add_child(mi_e)
	_onda11["mat_emissivo"] = mat_emissivo


## Animacao da onda 11 (so antes): catavento da sacada
## girando no vento e emissivo da camada respirando (fase
## propria). Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda11(_delta: float) -> void:
	if not era_antes or _onda11.is_empty():
		return
	var t: float = _tempo
	var catavento := _onda11.get("catavento_sacada") as Node3D
	if catavento != null and is_instance_valid(catavento):
		catavento.rotation.z = -t * 2.3 + 0.3 * sin(t * 0.9 + 1.2)
		catavento.rotation.y = 0.2 * sin(t * 0.55 + 2.0)
	var mat_e := _onda11.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.6 + 4.2)


## Teto de faixa da onda 11: um degrau abaixo da onda 10 no
## miudo/medio (estrutura e praca intocadas — silhueta fica).
func _teto_faixa_onda11(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 16.0 if tamanho < 1.1 else \
				(23.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 20.0 if tamanho < 1.1 else \
				(29.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0
		_:
			return 25.0 if tamanho < 1.1 else \
				(44.0 if tamanho < 2.6 else 115.0)


## Passada de otimizacao da onda 11, DEPOIS da onda 10:
## 1) faixa mais um degrau no miudo/medio (so aperta) e
##    margem de histerese menor (clamp 3,5% da faixa, 0,9-2,0 m:
##    o pop-in nao muda, o desenho alem da faixa encolhe);
## 2) sombra desligada de peca <2,5 m e flat <14 cm (exceto
##    raio do plafon da sala e a praca do farol);
## 3) lod_bias: miudo 0,3, medio 0,55, grande <4 m 0,8
##    (quem tem LOD troca antes; malha sem LOD ignora);
## 4) MultiMesh com a mesma faixa/margem pela AABB;
## 5) luz posicional: distance_fade comeca alcance+4 (era
##    +5), comprimento 5 (era 6), sombra some em alcance+2,5
##    (era +3) — luz longe apaga mais cedo, perto nao muda;
## 6) rotulo/particula com faixa mais curta, particula com
##    fixed_fps 20 (era 24), amount x0,85
##    (15% menos particula viva) e audio 3D com teto por zona
##    (interior 26 m, rua 35 m);
## 7) poda de Node3D puro vazio que sobrou das fusoes do
##    detalhe novo (mesma protecao da onda 10 + _onda11).
## Fora: mesma exclusao das fusoes/ondas 7-10 e a praca.
## Nada muda de lugar, colisao ou cor.
func _otimizacao_onda11() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var margens_apertadas: int = 0
	var sombras_desligadas: int = 0
	var lod_antecipados: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		var teto: float = _teto_faixa_onda11(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			faixas_apertadas += 1
		if zona != "praca" and mi.visibility_range_end > 0.0:
			var margem: float = clampf(
				mi.visibility_range_end * 0.035, 0.9, 2.0)
			if mi.visibility_range_end_margin > margem:
				mi.visibility_range_end_margin = margem
				margens_apertadas += 1
		var perto_plafon: bool = zona == "casa" \
			and centro.distance_to(plafon_sala) < 5.5 \
			and tamanho >= 0.35
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and not perto_plafon and zona != "praca" \
				and (tamanho < 2.5 \
					or (fino < 0.14 and tamanho < 5.0)):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombras_desligadas += 1
		var lod_alvo: float = 0.3 if tamanho < 1.4 else \
			(0.55 if tamanho < 2.6 else \
			(0.8 if tamanho < 4.0 else 1.0))
		if zona != "praca" and mi.lod_bias > lod_alvo:
			mi.lod_bias = lod_alvo
			lod_antecipados += 1
	# MultiMesh: mesma faixa/margem pela AABB do lote.
	var mm_faixas: int = 0
	var mm_margens: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda11(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mm_faixas += 1
		if zona_mm != "praca" and mmi.visibility_range_end > 0.0:
			var margem_mm: float = clampf(
				mmi.visibility_range_end * 0.035, 0.9, 2.0)
			if mmi.visibility_range_end_margin > margem_mm:
				mmi.visibility_range_end_margin = margem_mm
				mm_margens += 1
	# Luz posicional: fade mais cedo (so aperta, praca fora).
	var luzes_fade_apertadas: int = 0
	for no_luz: Node in find_children("*", "Light3D", true, false):
		if no_luz is DirectionalLight3D:
			continue
		var luz := no_luz as Light3D
		if _zona_onda7(luz.global_position) == "praca":
			continue
		var alcance: float = 0.0
		if luz is OmniLight3D:
			alcance = (luz as OmniLight3D).omni_range
		elif luz is SpotLight3D:
			alcance = (luz as SpotLight3D).spot_range
		if alcance <= 0.0 or not luz.distance_fade_enabled:
			continue
		var mudou: bool = false
		if luz.distance_fade_begin > alcance + 4.0:
			luz.distance_fade_begin = alcance + 4.0
			mudou = true
		if luz.distance_fade_length > 5.0:
			luz.distance_fade_length = 5.0
			mudou = true
		if luz.distance_fade_shadow > alcance + 2.5:
			luz.distance_fade_shadow = alcance + 2.5
			mudou = true
		if mudou:
			luzes_fade_apertadas += 1
	# Rotulo/particula/audio: faixa/teto mais curto por zona.
	var rotulos_apertados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		var teto_rot: float = 18.0 if _zona_onda7(
			rotulo.global_position) in ["casa", "mercado_dentro"] \
			else 38.0
		if rotulo.visibility_range_end <= 0.0 \
				or rotulo.visibility_range_end > teto_rot:
			rotulo.visibility_range_end = teto_rot
			rotulo.visibility_range_end_margin = 2.2
			rotulos_apertados += 1
	var particulas_apertadas: int = 0
	var particulas_fixed_fps: int = 0
	var particulas_amount: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		var zona_part: String = _zona_onda7(
			particulas.global_position)
		if zona_part == "praca":
			continue
		var teto_part: float = 20.0 if zona_part in \
			["casa", "mercado_dentro", "quintal"] else 35.0
		if particulas.visibility_range_end <= 0.0 \
				or particulas.visibility_range_end > teto_part:
			particulas.visibility_range_end = teto_part
			particulas.visibility_range_end_margin = 2.2
			particulas_apertadas += 1
		if particulas.fixed_fps > 20:
			particulas.fixed_fps = 20
			particulas_fixed_fps += 1
		if particulas.amount >= 8:
			particulas.amount = int(
				float(particulas.amount) * 0.85)
			particulas_amount += 1
	var audios_limitados: int = 0
	for no_audio: Node in find_children("*", "AudioStreamPlayer3D",
			true, false):
		var audio := no_audio as AudioStreamPlayer3D
		var teto_audio: float = 26.0 if _zona_onda7(
			audio.global_position) in ["casa", "mercado_dentro",
			"quintal"] else 35.0
		if audio.max_distance <= 0.0 \
				or audio.max_distance > teto_audio:
			audio.max_distance = teto_audio
			audios_limitados += 1
	# Poda de Node3D puro vazio (sobra das fusoes do detalhe
	# novo), com a mesma protecao da onda 10 + _onda11.
	var referenciados: Dictionary = {}
	for lista_ref: Array in [_copas, _casas_era, _janelas_era,
			_portas_casa, _trafego_rua, _vento_itens, _vizinhos,
			_aves_paradas, _roupas_varal, _pombos, _passaros]:
		for item_ref: Variant in lista_ref:
			if item_ref is Node:
				referenciados[item_ref] = true
			elif item_ref is Dictionary:
				for chave_ref: String in ["no", "pivo"]:
					if (item_ref as Dictionary).get(chave_ref) is Node:
						referenciados[item_ref[chave_ref]] = true
			elif item_ref is Array:
				for sub_ref: Variant in item_ref:
					if sub_ref is Node:
						referenciados[sub_ref] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_onda9, _onda10, _onda11, _cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				referenciados[valor_ref] = true
	if _feixe_farol != null:
		referenciados[_feixe_farol] = true
	var nos_podados: int = 0
	var candidatos: Array = []
	for no_vazio: Node in find_children("*", "Node3D", true, false):
		if no_vazio.get_class() != "Node3D" \
				or no_vazio.get_child_count() > 0 \
				or no_vazio.get_script() != null \
				or not no_vazio.get_groups().is_empty() \
				or referenciados.has(no_vazio) \
				or fora.call(no_vazio):
			continue
		var nome_vazio: String = String(no_vazio.name).to_lower()
		if "ancora" in nome_vazio or "spawn" in nome_vazio \
				or "ponto" in nome_vazio or "marker" in nome_vazio:
			continue
		candidatos.append(no_vazio)
	for no_poda: Node in candidatos:
		if is_instance_valid(no_poda) and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.queue_free()
			nos_podados += 1
	_onda11["otim_faixas_apertadas"] = faixas_apertadas
	_onda11["otim_margens_apertadas"] = margens_apertadas
	_onda11["otim_sombras_desligadas"] = sombras_desligadas
	_onda11["otim_lod_antecipados"] = lod_antecipados
	_onda11["otim_multimesh_faixas"] = mm_faixas
	_onda11["otim_multimesh_margens"] = mm_margens
	_onda11["otim_luzes_fade_apertadas"] = luzes_fade_apertadas
	_onda11["otim_rotulos_apertados"] = rotulos_apertados
	_onda11["otim_particulas_apertadas"] = particulas_apertadas
	_onda11["otim_particulas_fixed_fps_20"] = particulas_fixed_fps
	_onda11["otim_particulas_amount"] = particulas_amount
	_onda11["otim_audios_max_distancia"] = audios_limitados
	_onda11["otim_nos_vazios_podados"] = nos_podados
	_onda11["otim_updates_metade_quadro"] = 12

## ================================================================
## ONDA 12 (24h, casa/rua/otimizacao): otimizacao primeiro,
## detalhe novo so fundido/flat reusando materiais CC0 ja
## cacheados pelas ondas 6-11 (mesmos parametros = mesma
## instancia, zero material CC0 novo), ZERO luz nova e
## nenhum asset novo. A passada pos-fusao
## (_otimizacao_onda12, depois da onda 11) aperta faixa/margem
## mais um degrau, desliga sombra de peca <2,7 m, antecipa
## LOD, aproxima o distance_fade das luzes posicionais,
## baixa particula p/ fixed_fps 18 + amount x0,9 e
## poda o vazio que sobrou. _atualizar_exposicao e
## _atualizar_vida do _process passam a alternar metade
## por quadro com delta dobrado (timer/lerp e integradores
## preservam o ritmo; tempo absoluto nao deriva).
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda12: Dictionary = {}


func _casa_rua_24h_onda12() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var s := C.Malha.new()  # duas eras
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-11: _material_cc0 devolve
	# a instancia cacheada, nenhum material CC0 novo entra.
	var mat_jeans: Material = _material_cc0("jeans_tecido",
		Color(0.85, 0.9, 1.0), Vector2(1.8, 1.8), 0.25)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.9, 0.88, 0.86), Vector2(1.3, 1.3), 0.25)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de jeans na parede leste da sala, no vao entre o
	# quadro de jeans da onda 9 e o de veludo da onda 10
	# (flat, alto) + faixa emissiva ambar.
	_caixa_cc0(self, "QuadroJeansSalaLesteSul",
		Vector3(4.4, 2.0, -11.15), Vector3(0.05, 0.72, 0.7),
		mat_jeans, false)
	e.caixa(Vector3(4.36, 2.0, -11.15), Vector3(0.02, 0.5, 0.52),
		Color(0.95, 0.72, 0.42))
	# Painel de deck na parede leste do escritorio superior
	# (flat, norte do painel de metal da onda 11) com faixa
	# emissiva ambar.
	_caixa_cc0(self, "PainelDeckEscritorioSuperior",
		Vector3(4.42, 4.85, -7.95), Vector3(0.06, 1.1, 0.9),
		mat_deck, false)
	e.caixa(Vector3(4.38, 5.22, -7.95), Vector3(0.02, 0.05, 0.7),
		Color(0.95, 0.72, 0.42))
	# Prateleira de granito no hall da escada (parede leste
	# da ala, norte da prateleira de metal da onda 9, alta
	# sobre a rota) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraGranitoHallEscada",
		Vector3(6.3, 2.6, -10.85), Vector3(0.24, 0.05, 0.7),
		mat_granito, false)
	a.caixa(Vector3(6.3, 2.77, -11.0), Vector3(0.2, 0.28, 0.26),
		Color(0.62, 0.56, 0.47))
	a.caixa(Vector3(6.3, 2.74, -10.68), Vector3(0.2, 0.22, 0.24),
		Color(0.56, 0.61, 0.66))
	# Painel de jeans na parede sul da garagem (flat, oeste
	# do painel de granito da onda 9) com faixa ambar.
	_caixa_cc0(self, "PainelJeansGaragemSul",
		Vector3(4.55, 2.05, -18.36), Vector3(0.5, 0.9, 0.05),
		mat_jeans, false)
	e.caixa(Vector3(4.55, 2.38, -18.32), Vector3(0.36, 0.05, 0.02),
		Color(0.95, 0.72, 0.42))
	# Espiral de vento na sacada (animada no update, so
	# antes, sem colisao e sem luz nova): 3 pecas em espiral
	# girando no vento, entre o pingente e a girandola das
	# ondas 9-10 e longe da janela ampla.
	var espiral := Node3D.new()
	espiral.name = "EspiralVentoSacada"
	espiral.position = Vector3(-2.7, 5.3, -6.55)
	_antes(espiral)
	add_child(espiral)
	for i_peca: int in 3:
		var peca := MeshInstance3D.new()
		peca.name = "PecaEspiralVentoSacada"
		var malha_peca := BoxMesh.new()
		malha_peca.size = Vector3(0.26, 0.05, 0.02)
		peca.mesh = malha_peca
		peca.material_override = C.material(
			Color(0.62, 0.78, 0.9), 0.25)
		var ang_peca: float = float(i_peca) * TAU / 3.0
		peca.position = Vector3(cos(ang_peca) * 0.13,
			-0.14 + float(i_peca) * 0.14, sin(ang_peca) * 0.13)
		peca.rotation.y = -ang_peca
		peca.rotation.z = 0.35
		peca.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		espiral.add_child(peca)
	_onda12["espiral_sacada"] = espiral
	_onda12["anim_ref"] = espiral
	a.viga(Vector3(-2.7, 5.85, -6.55), Vector3(-2.7, 5.45, -6.55),
		0.008, metal, 5)  # fio da espiral ate o forro
	# Depois na casa: quadro de jeans caido no chao.
	d.caixa(Vector3(4.05, 0.08, -11.05), Vector3(0.7, 0.06, 0.72),
		Color(0.44, 0.48, 0.55), Basis(Vector3.UP, -0.18))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de deck junto ao muro da frente (entre o vaso de
	# pedra da onda 7 e o de deck da onda 9, longe do portao),
	# planta, faixa ambar e colisao alta.
	_caixa_cc0(self, "VasoDeckQuintalCentro",
		Vector3(2.75, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_deck, false)
	_colisao_antes("ColisaoVasoDeckQuintalCentro",
		Vector3(2.75, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_deck_quintal_centro",
		Vector3(2.75, 0.2, -4.5), Vector2(0, 1), "z", -3.9, -1])
	a.esfera(Vector3(2.75, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(2.91, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(2.75, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois: vaso de deck quebrado no quintal.
	d.caixa(Vector3(2.8, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.52, 0.46, 0.4), Basis(Vector3.UP, -0.26)
		* Basis(Vector3.BACK, 0.28))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de jeans na calcada sul (leste, fora da faixa
	# z=0,9, leste da floreira de pedra da onda 11), 3 plantas,
	# faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraJeansCalcadaSul",
		Vector3(11.8, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_jeans, false)
	_colisao_antes("ColisaoFloreiraJeansCalcadaSul",
		Vector3(11.8, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_jeans_calcada_sul",
		Vector3(11.8, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_j: int in 3:
		a.esfera(Vector3(11.4 + float(i_planta_j) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(11.8, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Floreira de deck na calcada norte (leste, fora da faixa
	# z=11,1, entre a floreira de metal da onda 7 e o banco
	# de pedra da onda 9), 3 plantas, faixa
	# ambar e colisao.
	_caixa_cc0(self, "FloreiraDeckCalcadaNorte",
		Vector3(8.0, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_deck, false)
	_colisao_antes("ColisaoFloreiraDeckCalcadaNorte",
		Vector3(8.0, 0.45, 12.5), Vector3(1.36, 0.92, 0.61))
	colisoes += 1
	empurroes.append(["floreira_deck_calcada_norte",
		Vector3(8.0, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_d: int in 3:
		a.esfera(Vector3(7.6 + float(i_planta_d) * 0.4, 0.88, 12.5),
			0.23, Color(0.36, 0.54, 0.38), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(8.0, 0.58, 12.2), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois na rua: floreiras tombadas.
	d.caixa(Vector3(11.85, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.46, 0.5, 0.56), Basis(Vector3.UP, 0.15)
		* Basis(Vector3.BACK, 0.2))
	d.caixa(Vector3(8.05, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.55, 0.49, 0.42), Basis(Vector3.UP, -0.13)
		* Basis(Vector3.BACK, -0.19))

	_onda12["colisoes_novas"] = colisoes
	_onda12["empurroes"] = empurroes
	_onda12["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), faixa mais curta que a da onda 11, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda12AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda12Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 36.0
	mi_a.visibility_range_end_margin = 3.2
	raiz_a.add_child(mi_a)
	var mi_s: MeshInstance3D = s.fechar("CasaRuaOnda12Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 48.0
	mi_s.visibility_range_end_margin = 4.5
	add_child(mi_s)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda12DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda12Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 36.0
	mi_d.visibility_range_end_margin = 3.2
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda12Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 62.0
	mi_e.visibility_range_end_margin = 5.5
	raiz_a.add_child(mi_e)
	_onda12["mat_emissivo"] = mat_emissivo


## Animacao da onda 12 (so antes): espiral de vento da
## sacada girando e emissivo da camada respirando (fase
## propria). Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda12(_delta: float) -> void:
	if not era_antes or _onda12.is_empty():
		return
	var t: float = _tempo
	var espiral := _onda12.get("espiral_sacada") as Node3D
	if espiral != null and is_instance_valid(espiral):
		espiral.rotation.y = t * 1.9 + 0.4 * sin(t * 0.8 + 0.7)
		espiral.rotation.z = 0.08 * sin(t * 1.1 + 1.9)
	var mat_e := _onda12.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 2.9 + 2.4)


## Teto de faixa da onda 12: um degrau abaixo da onda 11 no
## miudo/medio (estrutura e praca intocadas — silhueta fica).
func _teto_faixa_onda12(zona: String, tamanho: float) -> float:
	match zona:
		"casa", "mercado_dentro":
			return 15.0 if tamanho < 1.1 else \
				(22.0 if tamanho < 2.6 else 70.0)
		"quintal":
			return 19.0 if tamanho < 1.1 else \
				(28.0 if tamanho < 2.6 else 70.0)
		"praca":
			return 0.0
		_:
			return 24.0 if tamanho < 1.1 else \
				(42.0 if tamanho < 2.6 else 115.0)


## Passada de otimizacao da onda 12, DEPOIS da onda 11:
## 1) faixa mais um degrau no miudo/medio (so aperta) e
##    margem de histerese menor (clamp 3,2% da faixa, 0,8-1,8 m:
##    o pop-in nao muda, o desenho alem da faixa encolhe);
## 2) sombra desligada de peca <2,7 m e flat <16 cm (exceto
##    raio do plafon da sala e a praca do farol);
## 3) lod_bias: miudo 0,28, medio 0,5, grande <4 m 0,75
##    (quem tem LOD troca antes; malha sem LOD ignora);
## 4) MultiMesh com a mesma faixa/margem pela AABB;
## 5) luz posicional: distance_fade comeca alcance+3,5 (era
##    +4), comprimento 4,5 (era 5), sombra some em alcance+2,2
##    (era +2,5) — luz longe apaga mais cedo, perto nao muda;
## 6) rotulo/particula com faixa mais curta, particula com
##    fixed_fps 18 (era 20), amount x0,9
##    (10% menos particula viva) e audio 3D com teto por zona
##    (interior 24 m, rua 33 m);
## 7) poda de Node3D puro vazio que sobrou das fusoes do
##    detalhe novo (mesma protecao da onda 11 + _onda12).
## Fora: mesma exclusao das fusoes/ondas 7-11 e a praca.
## Nada muda de lugar, colisao ou cor.
func _otimizacao_onda12() -> void:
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
	for id_l: String in loot_sobrevivencia.keys():
		if loot_sobrevivencia[id_l] is Node:
			excluidos[loot_sobrevivencia[id_l]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	if _cachorro.get("no") is Node:
		excluidos[_cachorro["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral):
				return true
			if ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	var plafon_sala := Vector3(-1.8, 2.55, -9.2)
	var faixas_apertadas: int = 0
	var margens_apertadas: int = 0
	var sombras_desligadas: int = 0
	var lod_antecipados: int = 0
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or fora.call(mi):
			continue
		var caixa_mundo: AABB = mi.global_transform * mi.mesh.get_aabb()
		var centro: Vector3 = caixa_mundo.get_center()
		var zona: String = _zona_onda7(centro)
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var fino: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		var teto: float = _teto_faixa_onda12(zona, tamanho)
		if teto > 0.0 and (mi.visibility_range_end <= 0.0 \
				or mi.visibility_range_end > teto):
			mi.visibility_range_end = teto
			faixas_apertadas += 1
		if zona != "praca" and mi.visibility_range_end > 0.0:
			var margem: float = clampf(
				mi.visibility_range_end * 0.032, 0.8, 1.8)
			if mi.visibility_range_end_margin > margem:
				mi.visibility_range_end_margin = margem
				margens_apertadas += 1
		var perto_plafon: bool = zona == "casa" \
			and centro.distance_to(plafon_sala) < 5.0 \
			and tamanho >= 0.35
		if mi.cast_shadow != \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				and not perto_plafon and zona != "praca" \
				and (tamanho < 2.7 \
					or (fino < 0.16 and tamanho < 5.5)):
			mi.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sombras_desligadas += 1
		var lod_alvo: float = 0.28 if tamanho < 1.4 else \
			(0.5 if tamanho < 2.6 else \
			(0.75 if tamanho < 4.0 else 1.0))
		if zona != "praca" and mi.lod_bias > lod_alvo:
			mi.lod_bias = lod_alvo
			lod_antecipados += 1
	# MultiMesh: mesma faixa/margem pela AABB do lote.
	var mm_faixas: int = 0
	var mm_margens: int = 0
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if fora.call(mmi):
			continue
		var caixa_mm: AABB = mmi.global_transform * mmi.get_aabb()
		var zona_mm: String = _zona_onda7(caixa_mm.get_center())
		var tamanho_mm: float = maxf(caixa_mm.size.x,
			maxf(caixa_mm.size.y, caixa_mm.size.z))
		var teto_mm: float = _teto_faixa_onda12(zona_mm, tamanho_mm)
		if teto_mm > 0.0 and (mmi.visibility_range_end <= 0.0 \
				or mmi.visibility_range_end > teto_mm):
			mmi.visibility_range_end = teto_mm
			mm_faixas += 1
		if zona_mm != "praca" and mmi.visibility_range_end > 0.0:
			var margem_mm: float = clampf(
				mmi.visibility_range_end * 0.032, 0.8, 1.8)
			if mmi.visibility_range_end_margin > margem_mm:
				mmi.visibility_range_end_margin = margem_mm
				mm_margens += 1
	# Luz posicional: fade mais cedo (so aperta, praca fora).
	var luzes_fade_apertadas: int = 0
	for no_luz: Node in find_children("*", "Light3D", true, false):
		if no_luz is DirectionalLight3D:
			continue
		var luz := no_luz as Light3D
		if _zona_onda7(luz.global_position) == "praca":
			continue
		var alcance: float = 0.0
		if luz is OmniLight3D:
			alcance = (luz as OmniLight3D).omni_range
		elif luz is SpotLight3D:
			alcance = (luz as SpotLight3D).spot_range
		if alcance <= 0.0 or not luz.distance_fade_enabled:
			continue
		var mudou: bool = false
		if luz.distance_fade_begin > alcance + 3.5:
			luz.distance_fade_begin = alcance + 3.5
			mudou = true
		if luz.distance_fade_length > 4.5:
			luz.distance_fade_length = 4.5
			mudou = true
		if luz.distance_fade_shadow > alcance + 2.2:
			luz.distance_fade_shadow = alcance + 2.2
			mudou = true
		if mudou:
			luzes_fade_apertadas += 1
	# Rotulo/particula/audio: faixa/teto mais curto por zona.
	var rotulos_apertados: int = 0
	for no_rot: Node in find_children("*", "Label3D", true, false):
		var rotulo := no_rot as Label3D
		var teto_rot: float = 17.0 if _zona_onda7(
			rotulo.global_position) in ["casa", "mercado_dentro"] \
			else 36.0
		if rotulo.visibility_range_end <= 0.0 \
				or rotulo.visibility_range_end > teto_rot:
			rotulo.visibility_range_end = teto_rot
			rotulo.visibility_range_end_margin = 2.0
			rotulos_apertados += 1
	var particulas_apertadas: int = 0
	var particulas_fixed_fps: int = 0
	var particulas_amount: int = 0
	for no_part: Node in find_children("*", "GPUParticles3D",
			true, false):
		var particulas := no_part as GPUParticles3D
		var zona_part: String = _zona_onda7(
			particulas.global_position)
		if zona_part == "praca":
			continue
		var teto_part: float = 19.0 if zona_part in \
			["casa", "mercado_dentro", "quintal"] else 33.0
		if particulas.visibility_range_end <= 0.0 \
				or particulas.visibility_range_end > teto_part:
			particulas.visibility_range_end = teto_part
			particulas.visibility_range_end_margin = 2.0
			particulas_apertadas += 1
		if particulas.fixed_fps > 18:
			particulas.fixed_fps = 18
			particulas_fixed_fps += 1
		if particulas.amount >= 8:
			particulas.amount = int(
				float(particulas.amount) * 0.9)
			particulas_amount += 1
	var audios_limitados: int = 0
	for no_audio: Node in find_children("*", "AudioStreamPlayer3D",
			true, false):
		var audio := no_audio as AudioStreamPlayer3D
		var teto_audio: float = 24.0 if _zona_onda7(
			audio.global_position) in ["casa", "mercado_dentro",
			"quintal"] else 33.0
		if audio.max_distance <= 0.0 \
				or audio.max_distance > teto_audio:
			audio.max_distance = teto_audio
			audios_limitados += 1
	# Poda de Node3D puro vazio (sobra das fusoes do detalhe
	# novo), com a mesma protecao da onda 11 + _onda12.
	var referenciados: Dictionary = {}
	for lista_ref: Array in [_copas, _casas_era, _janelas_era,
			_portas_casa, _trafego_rua, _vento_itens, _vizinhos,
			_aves_paradas, _roupas_varal, _pombos, _passaros]:
		for item_ref: Variant in lista_ref:
			if item_ref is Node:
				referenciados[item_ref] = true
			elif item_ref is Dictionary:
				for chave_ref: String in ["no", "pivo"]:
					if (item_ref as Dictionary).get(chave_ref) is Node:
						referenciados[item_ref[chave_ref]] = true
			elif item_ref is Array:
				for sub_ref: Variant in item_ref:
					if sub_ref is Node:
						referenciados[sub_ref] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_onda9, _onda10, _onda11, _onda12, _cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				referenciados[valor_ref] = true
	if _feixe_farol != null:
		referenciados[_feixe_farol] = true
	var nos_podados: int = 0
	var candidatos: Array = []
	for no_vazio: Node in find_children("*", "Node3D", true, false):
		if no_vazio.get_class() != "Node3D" \
				or no_vazio.get_child_count() > 0 \
				or no_vazio.get_script() != null \
				or not no_vazio.get_groups().is_empty() \
				or referenciados.has(no_vazio) \
				or fora.call(no_vazio):
			continue
		var nome_vazio: String = String(no_vazio.name).to_lower()
		if "ancora" in nome_vazio or "spawn" in nome_vazio \
				or "ponto" in nome_vazio or "marker" in nome_vazio:
			continue
		candidatos.append(no_vazio)
	for no_poda: Node in candidatos:
		if is_instance_valid(no_poda) and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.queue_free()
			nos_podados += 1
	_onda12["otim_faixas_apertadas"] = faixas_apertadas
	_onda12["otim_margens_apertadas"] = margens_apertadas
	_onda12["otim_sombras_desligadas"] = sombras_desligadas
	_onda12["otim_lod_antecipados"] = lod_antecipados
	_onda12["otim_multimesh_faixas"] = mm_faixas
	_onda12["otim_multimesh_margens"] = mm_margens
	_onda12["otim_luzes_fade_apertadas"] = luzes_fade_apertadas
	_onda12["otim_rotulos_apertados"] = rotulos_apertados
	_onda12["otim_particulas_apertadas"] = particulas_apertadas
	_onda12["otim_particulas_fixed_fps_18"] = particulas_fixed_fps
	_onda12["otim_particulas_amount"] = particulas_amount
	_onda12["otim_audios_max_distancia"] = audios_limitados
	_onda12["otim_nos_vazios_podados"] = nos_podados
	_onda12["otim_updates_metade_quadro"] = 15


## ================================================================
## ONDA 13 casa/rua (operacao 24h): fusao/detalhe.
## A onda 12 registrou que apertar faixa/margem rende cada vez
## menos e arrisca pop; esta onda NAO aperta faixa nenhuma.
## Em vez disso: (1) detalhe novo fundido/flat reusando materiais
## CC0 ja cacheados pelas ondas 6-12 (couro, marmore, pedra,
## tijolo; mesmos parametros = mesma instancia), zero luz nova;
## (2) uma passada de fusao pos-otimizacao (_fusao_onda13) que
## funde o que as fusoes anteriores deixaram: peca pequena
## estatica de superficie unica agrupada por assinatura (ou pelo
## material exato quando a assinatura nao cobre, ex. emissivo
## opaco), era, comodo/celula, faixa exata, sombra, GI e
## tangente; MultiMesh de mesma malha/material/faixa fundidos
## num lote so; malha vazia (0 superficies, sobra das camadas
## "sempre" das ondas) podada. Exclusoes iguais as das
## fusoes/ondas 7-12 + referencias animadas das ondas 2-13.
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda13: Dictionary = {}


func _casa_rua_24h_onda13() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-12: _material_cc0 devolve
	# a instancia cacheada, nenhum material CC0 novo entra.
	var mat_couro: Material = _material_cc0("couro_sofa",
		Color(0.72, 0.55, 0.42), Vector2(1.2, 1.2), 0.2)
	var mat_marmore: Material = _material_cc0("marmore_bancada",
		Color(0.95, 0.94, 0.92), Vector2(1.2, 1.2), 0.25)
	var mat_pedra: Material = _material_cc0("pedra_calcada",
		Color(0.9, 0.9, 0.92), Vector2(1.3, 1.3), 0.3)
	var mat_tijolo: Material = _material_cc0("tijolo_vermelho",
		Color(0.92, 0.85, 0.8), Vector2(1.4, 1.4), 0.3)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Quadro de couro na parede leste da sala, no vao norte do
	# quadro de couro da onda 11 (flat, alto) + faixa ambar.
	_caixa_cc0(self, "QuadroCouroSalaLesteNorte",
		Vector3(4.4, 2.0, -8.35), Vector3(0.05, 0.72, 0.6),
		mat_couro, false)
	e.caixa(Vector3(4.36, 2.0, -8.35), Vector3(0.02, 0.5, 0.44),
		Color(0.95, 0.72, 0.42))
	# Painel de marmore na parede oeste do quarto superior
	# (flat, entre os paineis de couro/veludo das ondas 9-10).
	_caixa_cc0(self, "PainelMarmoreQuartoSuperior",
		Vector3(-6.42, 4.7, -13.02), Vector3(0.05, 1.1, 0.5),
		mat_marmore, false)
	e.caixa(Vector3(-6.38, 5.12, -13.02), Vector3(0.02, 0.05, 0.38),
		Color(0.95, 0.72, 0.42))
	# Prateleira de pedra na cozinha (parede leste, entre as
	# prateleiras de marmore/granito, alta sobre a rota) com
	# 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraPedraCozinhaCentro",
		Vector3(4.28, 2.1, -15.5), Vector3(0.28, 0.05, 0.7),
		mat_pedra, false)
	a.caixa(Vector3(4.28, 2.27, -15.65), Vector3(0.2, 0.28, 0.26),
		Color(0.62, 0.56, 0.47))
	a.caixa(Vector3(4.28, 2.24, -15.33), Vector3(0.2, 0.22, 0.24),
		Color(0.56, 0.61, 0.66))
	# Painel de tijolo na parede leste do hall da escada
	# (flat, sul da prateleira de granito da onda 12, alto).
	_caixa_cc0(self, "PainelTijoloHallEscada",
		Vector3(6.42, 2.05, -9.9), Vector3(0.05, 0.9, 0.7),
		mat_tijolo, false)
	e.caixa(Vector3(6.38, 2.38, -9.9), Vector3(0.02, 0.05, 0.54),
		Color(0.95, 0.72, 0.42))
	# Helice de vento na sacada (animada no update, so antes,
	# sem colisao e sem luz nova): 4 pas girando no vento,
	# entre o catavento e o pingente das ondas 9/11 e longe
	# da janela ampla.
	var helice := Node3D.new()
	helice.name = "HeliceVentoSacada"
	helice.position = Vector3(-4.7, 5.32, -6.55)
	_antes(helice)
	add_child(helice)
	for i_pa: int in 4:
		var pa := MeshInstance3D.new()
		pa.name = "PaHeliceVentoSacada"
		var malha_pa := BoxMesh.new()
		malha_pa.size = Vector3(0.3, 0.07, 0.02)
		pa.mesh = malha_pa
		pa.material_override = C.material(
			Color(0.85, 0.68, 0.45), 0.3)
		var ang_pa: float = float(i_pa) * TAU / 4.0
		pa.position = Vector3(cos(ang_pa) * 0.16,
			sin(ang_pa) * 0.16, 0.0)
		pa.rotation.z = ang_pa + 0.4
		pa.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		helice.add_child(pa)
	_onda13["helice_sacada"] = helice
	_onda13["anim_ref"] = helice
	a.viga(Vector3(-4.7, 5.85, -6.55), Vector3(-4.7, 5.36, -6.55),
		0.008, metal, 5)  # fio da helice ate o forro
	# Depois na casa: quadro de couro caido no chao.
	d.caixa(Vector3(4.05, 0.08, -8.3), Vector3(0.6, 0.06, 0.62),
		Color(0.52, 0.44, 0.38), Basis(Vector3.UP, 0.16))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de pedra junto ao muro da frente (entre o vaso de
	# deck da onda 9 e o de tijolo da onda 11, longe do
	# portao), planta, faixa ambar e colisao alta.
	_caixa_cc0(self, "VasoPedraQuintalLeste",
		Vector3(4.65, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_pedra, false)
	_colisao_antes("ColisaoVasoPedraQuintalLeste",
		Vector3(4.65, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_pedra_quintal_leste",
		Vector3(4.65, 0.2, -4.5), Vector2(0, 1), "z", -3.9, -1])
	a.esfera(Vector3(4.65, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(4.81, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(4.65, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois: vaso de pedra quebrado no quintal.
	d.caixa(Vector3(4.7, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.55, 0.54, 0.5), Basis(Vector3.UP, 0.24)
		* Basis(Vector3.BACK, -0.26))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de marmore na calcada sul (oeste, fora da faixa
	# z=0,9, entre o banco de marmore e a floreira de pedra
	# da onda 11), 3 plantas, faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraMarmoreCalcadaSul",
		Vector3(-7.0, 0.4, 0.22), Vector3(1.2, 0.72, 0.5),
		mat_marmore, false)
	_colisao_antes("ColisaoFloreiraMarmoreCalcadaSul",
		Vector3(-7.0, 0.45, 0.22), Vector3(1.26, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_marmore_calcada_sul",
		Vector3(-7.0, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_m: int in 3:
		a.esfera(Vector3(-7.4 + float(i_planta_m) * 0.4, 0.88, 0.22),
			0.23, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-7.0, 0.58, 0.5), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Floreira de couro na calcada norte (oeste, fora da faixa
	# z=11,1, entre a floreira de tijolo da onda 11 e o banco
	# da calcada norte), 3 plantas, faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraCouroCalcadaNorte",
		Vector3(-8.2, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_couro, false)
	_colisao_antes("ColisaoFloreiraCouroCalcadaNorte",
		Vector3(-8.2, 0.45, 12.5), Vector3(1.36, 0.92, 0.61))
	colisoes += 1
	empurroes.append(["floreira_couro_calcada_norte",
		Vector3(-8.2, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_c: int in 3:
		a.esfera(Vector3(-8.6 + float(i_planta_c) * 0.4, 0.88, 12.5),
			0.23, Color(0.36, 0.54, 0.38), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-8.2, 0.58, 12.2), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois na rua: floreiras tombadas.
	d.caixa(Vector3(-6.95, 0.28, 0.28), Vector3(1.15, 0.5, 0.5),
		Color(0.8, 0.79, 0.76), Basis(Vector3.UP, -0.14)
		* Basis(Vector3.BACK, -0.2))
	d.caixa(Vector3(-8.15, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.58, 0.47, 0.38), Basis(Vector3.UP, 0.12)
		* Basis(Vector3.BACK, 0.18))

	_onda13["colisoes_novas"] = colisoes
	_onda13["empurroes"] = empurroes
	_onda13["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesma faixa da onda 12, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda13AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda13Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 36.0
	mi_a.visibility_range_end_margin = 3.2
	raiz_a.add_child(mi_a)
	# Camada "sempre" vazia nesta onda: nao cria malha de
	# 0 superficies (a fusao da onda 13 poda as das ondas
	# anteriores; aqui ja nasce sem).
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda13DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda13Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 36.0
	mi_d.visibility_range_end_margin = 3.2
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda13Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 62.0
	mi_e.visibility_range_end_margin = 5.5
	raiz_a.add_child(mi_e)
	_onda13["mat_emissivo"] = mat_emissivo


## Animacao da onda 13 (so antes): helice de vento da sacada
## girando no plano da fachada e emissivo da camada
## respirando (fase propria). Tempo absoluto: alternar
## quadro nao deriva.
func _atualizar_onda13(_delta: float) -> void:
	if not era_antes or _onda13.is_empty():
		return
	var t: float = _tempo
	var helice := _onda13.get("helice_sacada") as Node3D
	if helice != null and is_instance_valid(helice):
		helice.rotation.z = t * 2.3 + 0.35 * sin(t * 0.9 + 1.3)
		helice.rotation.y = 0.06 * sin(t * 1.2 + 0.5)
	var mat_e := _onda13.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 3.1 + 0.9)


## Passada de fusao da onda 13, DEPOIS da otimizacao da onda
## 12 (faixas ja finais; nenhuma faixa e apertada aqui):
## 1) peca pequena (<2,6 m) estatica de superficie unica que
##    escapou das fusoes anteriores funde por assinatura de
##    material (albedo assado em cor de vertice) ou, quando a
##    assinatura nao cobre (emissivo opaco), pelo material
##    exato — sempre dentro da mesma era, comodo (interior/
##    quintal/mercado) ou celula de 12 m (rua), faixa exata,
##    sombra, GI e tangente. Grupo minimo 2 (como a BW),
##    teto de vertices
##    por grupo; a faixa do fundido ganha a folga do centroide
##    (mesma regra da fusao BW) p/ a peca da borda nao sumir
##    antes da hora. Nada muda de lugar, colisao ou cor.
## 2) MultiMesh de mesma malha/material/faixa/sombra/GI/era/
##    celula fundem num lote so (instancias somadas, cores
##    preservadas) — menos draws sem mudar instancia nenhuma.
## 3) Malha vazia (0 superficies) sem referencia e podada.
## Fora: mesma exclusao das fusoes/ondas 7-12, praca do
## farol, inspecionaveis, animados e referencias das ondas.
func _fusao_onda13() -> void:
	var excluidos: Dictionary = {}
	for lista: Array in [_roupas_varal, _pombos, _vento_itens]:
		for n: Variant in lista:
			if n is Node:
				excluidos[n] = true
	for dados_ave: Array in _passaros:
		if dados_ave[0] is Node:
			excluidos[dados_ave[0]] = true
	for n2: Node in [_bandeira, _ventilador, porta, radio,
			_feixe_farol]:
		if n2 != null:
			excluidos[n2] = true
	for entrada: Dictionary in _casas_era:
		excluidos[entrada["no"]] = true
	for entrada_j: Dictionary in _janelas_era:
		excluidos[entrada_j["no"]] = true
	for vizinho: Dictionary in _vizinhos:
		if vizinho.get("no") is Node:
			excluidos[vizinho["no"]] = true
	for ave_parada: Dictionary in _aves_paradas:
		if ave_parada.get("no") is Node:
			excluidos[ave_parada["no"]] = true
	for dict_ref: Dictionary in [_papagaio, _anim500, _onda2,
			_onda3, _onda4, _onda5, _onda6, _onda7, _onda8,
			_onda9, _onda10, _onda11, _onda12, _onda13, _onda16,
			_cachorro, itens, loot_sobrevivencia]:
		for valor_ref: Variant in dict_ref.values():
			if valor_ref is Node:
				excluidos[valor_ref] = true
	# Era do no pelo ancestral (-1 nenhuma, 0 depois, 1 antes)
	# ou -2 se fora da fusao (excluido/animado/personagem).
	var era_de := func(no: Node) -> int:
		var era: int = -1
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe") \
					or ancestral.is_in_group(
						"inspecionaveis_casa"):
				return -2
			if ancestral.has_meta("nao_fundir") \
					and bool(ancestral.get_meta("nao_fundir")):
				return -2
			if ancestral.has_meta("otim_isento") \
					and bool(ancestral.get_meta("otim_isento")):
				return -2
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return -2
			if ancestral.is_in_group("era_antes"):
				era = 1
			elif ancestral.is_in_group("era_depois") \
					or _rotulo(ancestral) in NOMES_DESTRUICAO:
				era = 0
			ancestral = ancestral.get_parent()
		return era

	# 3) Poda de malha vazia (0 superficies) sem referencia:
	# nao desenha nada, so ocupa no/draw vazio na arvore.
	var malhas_vazias_podadas: int = 0
	for no_vazio: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_vazio := no_vazio as MeshInstance3D
		if mi_vazio.mesh != null \
				and mi_vazio.mesh.get_surface_count() > 0:
			continue
		if mi_vazio.get_child_count() > 0 \
				or excluidos.has(mi_vazio) \
				or mi_vazio.is_in_group("inspecionaveis_casa"):
			continue
		mi_vazio.get_parent().remove_child(mi_vazio)
		mi_vazio.free()
		malhas_vazias_podadas += 1

	# 1) Fusao de peca pequena escapada das fusoes anteriores.
	var grupos: Dictionary = {}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or mi.material_override == null \
				or mi.mesh.get_surface_count() != 1 \
				or mi.skin != null or mi.get_child_count() > 0 \
				or mi.visibility_range_begin > 0.0 \
				or mi.visibility_range_end <= 0.0:
			continue
		# Material efetivo: override, override de superficie ou
		# material da superficie (peca sem override escapava).
		var mat_efetivo: Material = mi.material_override
		if mat_efetivo == null:
			mat_efetivo = mi.get_surface_override_material(0)
		if mat_efetivo == null:
			mat_efetivo = mi.mesh.surface_get_material(0)
		if mat_efetivo == null or mat_efetivo == _agua_mat \
				or mat_efetivo == _janela_tv_mat \
				or mat_efetivo == _janela_vela_mat:
			continue
		if mi.global_transform.basis.determinant() <= 0.0:
			continue
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if rotulo in ["TVLigada", "TelaTV", "VigaPuzzle",
				"CordaCanal4", "AlambradoRota", "TabuaCapo"] \
				or rotulo.begins_with("Agua"):
			continue
		var era: int = era_de.call(mi)
		if era == -2:
			continue
		# Invisivel so entra se for a era antes (monta escondida).
		if not mi.visible and era != 1:
			continue
		var pos: Vector3 = mi.global_position
		if _zona_onda7(pos) == "praca":
			continue
		var caixa_mundo: AABB = mi.global_transform \
			* mi.mesh.get_aabb()
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		if tamanho >= 2.6:
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if posicoes == null or posicoes.is_empty() \
				or posicoes.size() > 8000:
			continue
		var assinatura: Dictionary = C.assinatura_fusao(
			mat_efetivo)
		var chave_mat: String
		var material_fusao: Material
		var cor_mult := Color.WHITE
		var uv_mult := Vector2.ONE
		var uv_add := Vector2.ZERO
		if not assinatura.is_empty():
			chave_mat = "sig:" + String(assinatura["chave"])
			material_fusao = assinatura["material"]
			cor_mult = assinatura["cor"]
			uv_mult = assinatura["uv_mult"]
			uv_add = assinatura["uv_add"]
			# Cor de vertice que o material original ignorava
			# nao pode tingir o fundido (mesma regra da BW).
			var sm_orig := mat_efetivo as StandardMaterial3D
			if sm_orig != null \
					and not sm_orig.vertex_color_use_as_albedo \
					and arrays[Mesh.ARRAY_COLOR] != null:
				arrays = arrays.duplicate()
				arrays[Mesh.ARRAY_COLOR] = null
		else:
			# Assinatura nao cobre (emissivo/heightmap/billboard/
			# alpha): so funde emissivo OPACO pelo material
			# exato — alpha mudaria a ordem de desenho.
			var sm_exato := mat_efetivo as StandardMaterial3D
			if sm_exato == null or not sm_exato.emission_enabled \
					or sm_exato.transparency != \
					BaseMaterial3D.TRANSPARENCY_DISABLED \
					or sm_exato.billboard_mode != \
					BaseMaterial3D.BILLBOARD_DISABLED:
				continue
			chave_mat = "mat:%d" % mat_efetivo.get_instance_id()
			material_fusao = mat_efetivo
		var tang_orig: Variant = arrays[Mesh.ARRAY_TANGENT]
		var com_tangente: bool = tang_orig != null \
			and (tang_orig as PackedFloat32Array).size() >= 4
		var comodo: String = _comodo_bw(pos)
		var celula: String = comodo
		if comodo.begins_with("rua_"):
			celula = "rua_%d_%d" % [floori(pos.x / 12.0),
				floori(pos.z / 12.0)]
		var grupos_mi: String = ""
		for g: String in ["visual_detalhe", "visual_vento",
				"decor_distante", "vegetacao_densa"]:
			if mi.is_in_group(g):
				grupos_mi += g + ";"
		var chave: String = "%d|%s|%s|%.1f|%d|%d|%s|%d" % [
			era, celula, chave_mat, mi.visibility_range_end,
			int(mi.cast_shadow), int(mi.gi_mode), grupos_mi,
			1 if com_tangente else 0]
		if not grupos.has(chave):
			grupos[chave] = {"era": era, "celula": celula,
				"itens": [], "material": material_fusao,
				"faixa": mi.visibility_range_end,
				"sombra": mi.cast_shadow, "gi": mi.gi_mode,
				"grupos": grupos_mi, "rotulo": rotulo,
				"verts": 0, "com_tangente": com_tangente,
				"lod_min": mi.lod_bias,
				"margem_max": mi.visibility_range_end_margin}
		(grupos[chave]["itens"] as Array).append(
			{"arrays": arrays, "transform": mi.global_transform,
			"cor": cor_mult, "uv_mult": uv_mult,
			"uv_add": uv_add, "mi": mi})
		grupos[chave]["verts"] = int(grupos[chave]["verts"]) \
			+ posicoes.size()
		grupos[chave]["lod_min"] = minf(
			float(grupos[chave]["lod_min"]), mi.lod_bias)
		grupos[chave]["margem_max"] = maxf(
			float(grupos[chave]["margem_max"]),
			mi.visibility_range_end_margin)

	var pecas_fundidas: int = 0
	var grupos_fundidos: int = 0
	var remover: Dictionary = {}
	for chave_g: String in grupos.keys():
		var grupo: Dictionary = grupos[chave_g]
		var itens_g: Array = grupo["itens"]
		if itens_g.size() < 2 or int(grupo["verts"]) > 120000:
			continue
		var era_g: int = int(grupo["era"])
		var pai: Node = self if era_g < 0 \
			else _raiz_fusao_era(era_g == 1)
		var centroide := Vector3.ZERO
		for item_c: Dictionary in itens_g:
			centroide += (item_c["transform"] as Transform3D).origin
		centroide /= float(itens_g.size())
		var dist_max: float = 0.0
		for item_c2: Dictionary in itens_g:
			dist_max = maxf(dist_max, centroide.distance_to(
				(item_c2["transform"] as Transform3D).origin))
		var faixa_extra: float = clampf(dist_max, 1.5, 3.0) \
			if not String(grupo["celula"]).begins_with("rua_") \
			else clampf(dist_max, 2.0, 5.0)
		var pai_global: Transform3D = (pai as Node3D).global_transform \
			if pai is Node3D else Transform3D.IDENTITY
		var inv_origem: Transform3D = (pai_global * Transform3D(
			Basis.IDENTITY, centroide)).affine_inverse()
		var malha_fundida := C.Malha.new()
		for item: Dictionary in itens_g:
			malha_fundida.absorver(item["arrays"],
				inv_origem * (item["transform"] as Transform3D),
				item["cor"], bool(grupo["com_tangente"]),
				item["uv_mult"], item["uv_add"])
			remover[item["mi"]] = true
		if malha_fundida.tris() == 0:
			continue
		var mi_fundido: MeshInstance3D = malha_fundida.fechar(
			"FundidoOnda13_" + String(grupo["celula"]) + "_" \
			+ String(grupo["rotulo"]), grupo["material"], false)
		mi_fundido.set_meta("otim_fundido_geo", true)
		mi_fundido.set_meta("nao_fundir", true)
		mi_fundido.position = centroide
		var faixa_base: float = float(grupo["faixa"])
		if faixa_base >= 100.0:
			faixa_extra = 0.0
		mi_fundido.visibility_range_end = faixa_base + faixa_extra
		mi_fundido.visibility_range_end_margin = maxf(
			float(grupo["margem_max"]),
			clampf((faixa_base + faixa_extra) * 0.1, 2.0, 4.0))
		mi_fundido.cast_shadow = int(grupo["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		mi_fundido.gi_mode = int(grupo["gi"]) \
			as GeometryInstance3D.GIMode
		mi_fundido.lod_bias = float(grupo["lod_min"])
		mi_fundido.custom_aabb = AABB(
			malha_fundida.caixa_min - Vector3.ONE * 0.05,
			(malha_fundida.caixa_max - malha_fundida.caixa_min)
			+ Vector3.ONE * 0.1)
		for g2: String in String(grupo["grupos"]).split(";", false):
			mi_fundido.add_to_group(g2)
		pai.add_child(mi_fundido)
		pecas_fundidas += itens_g.size()
		grupos_fundidos += 1
	for no_remover: Variant in remover.keys():
		if is_instance_valid(no_remover) \
				and (no_remover as Node).get_parent() != null:
			(no_remover as Node).get_parent().remove_child(no_remover)
			(no_remover as Node).free()

	# 2) Fusao de MultiMesh de mesma malha/material/faixa.
	var grupos_mm: Dictionary = {}
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null \
				or mmi.multimesh.instance_count <= 0 \
				or mmi.get_child_count() > 0 \
				or mmi.visibility_range_begin > 0.0:
			continue
		var era_mm: int = era_de.call(mmi)
		if era_mm == -2:
			continue
		if not mmi.visible and era_mm != 1:
			continue
		var pos_mm: Vector3 = mmi.global_position
		if _zona_onda7(pos_mm) == "praca":
			continue
		var mat_mm: Material = mmi.material_override
		if mat_mm == null \
				and mmi.multimesh.mesh.get_surface_count() > 0:
			mat_mm = mmi.multimesh.mesh.surface_get_material(0)
		var chave_mm: String = "%d|%d|%d|%.1f|%d|%d|%d,%d|%d|%d" % [
			era_mm, mmi.multimesh.mesh.get_instance_id(),
			mat_mm.get_instance_id() if mat_mm != null else 0,
			mmi.visibility_range_end, int(mmi.cast_shadow),
			int(mmi.gi_mode), floori(pos_mm.x / 16.0),
			floori(pos_mm.z / 16.0),
			1 if mmi.multimesh.use_colors else 0,
			int(mmi.multimesh.transform_format)]
		if not grupos_mm.has(chave_mm):
			grupos_mm[chave_mm] = {"era": era_mm, "itens": [],
				"faixa": mmi.visibility_range_end,
				"sombra": mmi.cast_shadow, "gi": mmi.gi_mode,
				"instancias": 0,
				"margem_max": mmi.visibility_range_end_margin,
				"lod_min": mmi.lod_bias}
		(grupos_mm[chave_mm]["itens"] as Array).append(mmi)
		grupos_mm[chave_mm]["instancias"] = \
			int(grupos_mm[chave_mm]["instancias"]) \
			+ mmi.multimesh.instance_count
		grupos_mm[chave_mm]["margem_max"] = maxf(
			float(grupos_mm[chave_mm]["margem_max"]),
			mmi.visibility_range_end_margin)
		grupos_mm[chave_mm]["lod_min"] = minf(
			float(grupos_mm[chave_mm]["lod_min"]), mmi.lod_bias)

	var mm_fundidos: int = 0
	var mm_grupos: int = 0
	var mm_instancias: int = 0
	for chave_mm_g: String in grupos_mm.keys():
		var grupo_mm: Dictionary = grupos_mm[chave_mm_g]
		var itens_mm: Array = grupo_mm["itens"]
		var total_inst: int = int(grupo_mm["instancias"])
		if itens_mm.size() < 2 or total_inst > 4000:
			continue
		var primeiro := itens_mm[0] as MultiMeshInstance3D
		var centroide_mm := Vector3.ZERO
		for mmi_c: MultiMeshInstance3D in itens_mm:
			centroide_mm += mmi_c.global_position
		centroide_mm /= float(itens_mm.size())
		var mm_novo := MultiMesh.new()
		mm_novo.transform_format = primeiro.multimesh.transform_format
		mm_novo.use_colors = primeiro.multimesh.use_colors
		mm_novo.mesh = primeiro.multimesh.mesh
		mm_novo.instance_count = total_inst
		var idx_inst: int = 0
		var min_aabb := Vector3(1e9, 1e9, 1e9)
		var max_aabb := Vector3(-1e9, -1e9, -1e9)
		var tam_malha: Vector3 = primeiro.multimesh.mesh \
			.get_aabb().size
		for mmi_f: MultiMeshInstance3D in itens_mm:
			for i_inst: int in mmi_f.multimesh.instance_count:
				var t_inst: Transform3D = mmi_f.global_transform \
					* mmi_f.multimesh.get_instance_transform(i_inst)
				var rel := Transform3D(t_inst.basis,
					t_inst.origin - centroide_mm)
				mm_novo.set_instance_transform(idx_inst, rel)
				if mm_novo.use_colors:
					mm_novo.set_instance_color(idx_inst,
						mmi_f.multimesh.get_instance_color(i_inst))
				var margem_inst: float = tam_malha.length() \
					* rel.basis.get_scale().length()
				min_aabb = min_aabb.min(rel.origin
					- Vector3.ONE * margem_inst)
				max_aabb = max_aabb.max(rel.origin
					+ Vector3.ONE * margem_inst)
				idx_inst += 1
		var era_mm_g: int = int(grupo_mm["era"])
		var pai_mm: Node = self if era_mm_g < 0 \
			else _raiz_fusao_era(era_mm_g == 1)
		var mmi_novo := MultiMeshInstance3D.new()
		mmi_novo.name = "FundidoMMOnda13"
		mmi_novo.set_meta("rotulo", mmi_novo.name)
		mmi_novo.set_meta("nao_fundir", true)
		mmi_novo.multimesh = mm_novo
		mmi_novo.material_override = primeiro.material_override
		mmi_novo.position = centroide_mm
		mmi_novo.custom_aabb = AABB(min_aabb, max_aabb - min_aabb)
		mmi_novo.visibility_range_end = float(grupo_mm["faixa"])
		mmi_novo.visibility_range_end_margin = \
			float(grupo_mm["margem_max"])
		mmi_novo.cast_shadow = int(grupo_mm["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		mmi_novo.gi_mode = int(grupo_mm["gi"]) \
			as GeometryInstance3D.GIMode
		mmi_novo.lod_bias = float(grupo_mm["lod_min"])
		pai_mm.add_child(mmi_novo)
		for mmi_r: MultiMeshInstance3D in itens_mm:
			mmi_r.get_parent().remove_child(mmi_r)
			mmi_r.free()
		mm_fundidos += itens_mm.size()
		mm_grupos += 1
		mm_instancias += total_inst

	_onda13["fusao_pecas_fundidas"] = pecas_fundidas
	_onda13["fusao_grupos"] = grupos_fundidos
	_onda13["fusao_multimesh_fundidos"] = mm_fundidos
	_onda13["fusao_multimesh_grupos"] = mm_grupos
	_onda13["fusao_multimesh_instancias"] = mm_instancias
	_onda13["fusao_malhas_vazias_podadas"] = malhas_vazias_podadas


## ================================================================
## ONDA 14 casa/rua (operacao 24h): fusao/detalhe.
## Diagnostico da base (onda 13 pronta): a fusao de peca pequena
## (<2,6 m) e a de MultiMesh em celula de 16 m ja renderam o que
## rendiam; sobraram (1) materiais StandardMaterial3D duplicados
## com parametros identicos, (2) malhas primitivas duplicadas
## (mesma classe/parametros/material), (3) peca plana grande
## (2,6-8 m, espessura <=0,4 m) fora do teto de tamanho da
## fusao da onda 13, (4) MultiMesh iguais separados so pela
## fronteira da celula de 16 m e (5) Node3D folha auto-nomeado
## vazio (pai cuja peca fundiu). Esta onda NAO aperta faixa
## nenhuma: _fusao_onda14 (depois de _fusao_onda13) dedupe
## material/malha identicos, funde a plana grande e o MultiMesh
## em celula de 32 m e poda o vazio auto-nomeado. O detalhe novo
## segue fundido/flat reusando materiais CC0 ja cacheados pelas
## ondas 6-12 (veludo, granito, deck, jeans; mesmos parametros =
## mesma instancia), zero luz nova e nenhum asset novo.
## Roteiro/ancoras intactos; continuam 10 inspecionaveis.
var _onda14: Dictionary = {}


func _casa_rua_24h_onda14() -> void:
	var metal := Color(0.45, 0.46, 0.48)
	var folha := Color(0.3, 0.48, 0.3)
	var a := C.Malha.new()  # só-antes
	var d := C.Malha.new()  # só-depois
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-12: _material_cc0 devolve
	# a instancia cacheada, nenhum material CC0 novo entra.
	var mat_veludo: Material = _material_cc0("veludo_cortina",
		Color(0.62, 0.5, 0.72), Vector2(1.2, 1.2), 0.15)
	var mat_granito: Material = _material_cc0("granito_bancada",
		Color(0.9, 0.88, 0.86), Vector2(1.3, 1.3), 0.25)
	var mat_deck: Material = _material_cc0("deck_madeira",
		Color(0.98, 0.9, 0.82), Vector2(1.4, 1.4), 0.3)
	var mat_jeans: Material = _material_cc0("jeans_tecido",
		Color(0.85, 0.9, 1.0), Vector2(1.8, 1.8), 0.25)

	# ---------- CASA: flat/fundido, rota livre -------------------
	# Painel estreito de veludo na parede oeste do quarto
	# superior, no vao entre o painel de couro da onda 9 e o
	# de deck da onda 6 (flat, alto) + faixa ambar.
	_caixa_cc0(self, "PainelVeludoQuartoSuperiorEstreito",
		Vector3(-6.42, 4.7, -14.68), Vector3(0.05, 1.1, 0.35),
		mat_veludo, false)
	e.caixa(Vector3(-6.38, 5.12, -14.68), Vector3(0.02, 0.05, 0.26),
		Color(0.95, 0.72, 0.42))
	# Prateleira curta de granito na cozinha (parede leste, no
	# vao entre as prateleiras de marmore/pedra, alta sobre a
	# rota) com 2 caixas fundidas.
	_caixa_cc0(self, "PrateleiraGranitoCozinhaCurta",
		Vector3(4.28, 2.08, -16.72), Vector3(0.28, 0.05, 0.3),
		mat_granito, false)
	a.caixa(Vector3(4.28, 2.23, -16.79), Vector3(0.18, 0.24, 0.13),
		Color(0.62, 0.56, 0.47))
	a.caixa(Vector3(4.28, 2.2, -16.64), Vector3(0.18, 0.18, 0.12),
		Color(0.56, 0.61, 0.66))
	# Painel de deck na parede oeste da garagem, no vao entre
	# os paineis de deck/jeans das ondas 6/10 (flat, alto).
	_caixa_cc0(self, "PainelDeckGaragemOesteCentro",
		Vector3(4.62, 2.12, -17.08), Vector3(0.06, 1.05, 0.5),
		mat_deck, false)
	e.caixa(Vector3(4.66, 2.45, -17.08), Vector3(0.02, 0.05, 0.38),
		Color(0.95, 0.72, 0.42))
	# Leque de vento na sacada (animado no update, so antes,
	# sem colisao e sem luz nova): 3 pas em leque girando no
	# vento, entre a girandola da onda 10 e a janela ampla.
	var leque := Node3D.new()
	leque.name = "LequeVentoSacada"
	leque.position = Vector3(-0.65, 5.32, -6.55)
	_antes(leque)
	add_child(leque)
	for i_pa: int in 3:
		var pa := MeshInstance3D.new()
		pa.name = "PaLequeVentoSacada"
		var malha_pa := BoxMesh.new()
		malha_pa.size = Vector3(0.34, 0.06, 0.02)
		pa.mesh = malha_pa
		pa.material_override = C.material(
			Color(0.78, 0.62, 0.85), 0.3)
		var ang_pa: float = float(i_pa) * TAU / 3.0
		pa.position = Vector3(cos(ang_pa) * 0.15,
			sin(ang_pa) * 0.15, 0.0)
		pa.rotation.z = ang_pa - 0.35
		pa.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leque.add_child(pa)
	_onda14["leque_sacada"] = leque
	_onda14["anim_ref"] = leque
	a.viga(Vector3(-0.65, 5.85, -6.55), Vector3(-0.65, 5.36, -6.55),
		0.008, metal, 5)  # fio do leque ate o forro
	# Depois na casa: painel de veludo caido no chao.
	d.caixa(Vector3(-6.05, 0.08, -14.65), Vector3(0.4, 0.06, 0.55),
		Color(0.44, 0.38, 0.48), Basis(Vector3.UP, -0.14))

	# ---------- QUINTAL ------------------------------------------
	# Vaso de jeans junto ao muro da frente (oeste, entre o
	# banco de deck e o vaso de pedra, longe do portao),
	# planta, faixa ambar e colisao alta.
	_caixa_cc0(self, "VasoJeansQuintalOeste",
		Vector3(-2.35, 0.42, -3.35), Vector3(0.62, 0.84, 0.62),
		mat_jeans, false)
	_colisao_antes("ColisaoVasoJeansQuintalOeste",
		Vector3(-2.35, 0.55, -3.35), Vector3(0.68, 1.1, 0.68))
	colisoes += 1
	empurroes.append(["vaso_jeans_quintal_oeste",
		Vector3(-2.35, 0.2, -4.5), Vector2(0, 1), "z", -3.9, -1])
	a.esfera(Vector3(-2.35, 1.02, -3.35), 0.32, folha,
		Vector3(1.0, 0.8, 1.0), 10, 6)
	a.esfera(Vector3(-2.19, 1.18, -3.46), 0.18,
		Color(0.36, 0.55, 0.34), Vector3.ONE, 8, 5)
	e.caixa(Vector3(-2.35, 0.62, -3.02), Vector3(0.3, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois: vaso de jeans quebrado no quintal.
	d.caixa(Vector3(-2.3, 0.24, -3.3), Vector3(0.6, 0.45, 0.6),
		Color(0.42, 0.47, 0.55), Basis(Vector3.UP, -0.22)
		* Basis(Vector3.BACK, 0.24))

	# ---------- RUA: floreiras fora da faixa de passeio ----------
	# Floreira de veludo na calcada sul (oeste, fora da faixa
	# z=0,9, entre a floreira de marmore da onda 13 e a de
	# pedra da onda 7), 3 plantas, faixa ambar e colisao.
	_caixa_cc0(self, "FloreiraVeludoCalcadaSul",
		Vector3(-5.75, 0.4, 0.22), Vector3(1.0, 0.72, 0.5),
		mat_veludo, false)
	_colisao_antes("ColisaoFloreiraVeludoCalcadaSul",
		Vector3(-5.75, 0.45, 0.22), Vector3(1.06, 0.92, 0.56))
	colisoes += 1
	empurroes.append(["floreira_veludo_calcada_sul",
		Vector3(-5.75, 0.25, 1.35), Vector2(0, -1), "z", 0.78, 1])
	for i_planta_v: int in 3:
		a.esfera(Vector3(-6.05 + float(i_planta_v) * 0.3, 0.88, 0.22),
			0.21, Color(0.34, 0.52, 0.36), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-5.75, 0.58, 0.5), Vector3(0.55, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Floreira de granito na calcada norte (oeste, fora da
	# faixa z=11,1, entre a floreira de couro da onda 13 e o
	# banco de pedra da onda 9), 3 plantas e colisao.
	_caixa_cc0(self, "FloreiraGranitoCalcadaNorte",
		Vector3(-5.9, 0.4, 12.5), Vector3(1.3, 0.72, 0.55),
		mat_granito, false)
	_colisao_antes("ColisaoFloreiraGranitoCalcadaNorte",
		Vector3(-5.9, 0.45, 12.5), Vector3(1.36, 0.92, 0.61))
	colisoes += 1
	empurroes.append(["floreira_granito_calcada_norte",
		Vector3(-5.9, 0.25, 11.35), Vector2(0, 1), "z", 12.05, -1])
	for i_planta_g: int in 3:
		a.esfera(Vector3(-6.3 + float(i_planta_g) * 0.4, 0.88, 12.5),
			0.23, Color(0.36, 0.54, 0.38), Vector3(1.0, 0.75, 1.0),
			8, 5)
	e.caixa(Vector3(-5.9, 0.58, 12.2), Vector3(0.65, 0.06, 0.03),
		Color(0.95, 0.72, 0.42))
	# Depois na rua: floreiras tombadas.
	d.caixa(Vector3(-5.7, 0.28, 0.28), Vector3(0.95, 0.5, 0.5),
		Color(0.5, 0.42, 0.55), Basis(Vector3.UP, 0.15)
		* Basis(Vector3.BACK, 0.2))
	d.caixa(Vector3(-5.85, 0.28, 12.45), Vector3(1.25, 0.5, 0.52),
		Color(0.72, 0.7, 0.67), Basis(Vector3.UP, -0.12)
		* Basis(Vector3.BACK, -0.18))

	_onda14["colisoes_novas"] = colisoes
	_onda14["empurroes"] = empurroes
	_onda14["luzes_novas"] = 0

	# Fecha as malhas da camada por era (1 draw por era +
	# emissivo), mesma faixa da onda 13, sem sombra e sem a
	# malha "sempre" vazia.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaRuaOnda14AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaRuaOnda14Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 36.0
	mi_a.visibility_range_end_margin = 3.2
	raiz_a.add_child(mi_a)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaRuaOnda14DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaRuaOnda14Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 36.0
	mi_d.visibility_range_end_margin = 3.2
	raiz_d.add_child(mi_d)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaRuaOnda14Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 62.0
	mi_e.visibility_range_end_margin = 5.5
	raiz_a.add_child(mi_e)
	_onda14["mat_emissivo"] = mat_emissivo


## Animacao da onda 14 (so antes): leque de vento da sacada
## girando no plano da fachada e emissivo da camada
## respirando (fase propria). Tempo absoluto: alternar
## quadro nao deriva.
func _atualizar_onda14(_delta: float) -> void:
	if not era_antes or _onda14.is_empty():
		return
	var t: float = _tempo
	var leque := _onda14.get("leque_sacada") as Node3D
	if leque != null and is_instance_valid(leque):
		leque.rotation.z = t * 2.0 + 0.3 * sin(t * 1.1 + 2.2)
		leque.rotation.y = 0.05 * sin(t * 1.4 + 1.1)
	var mat_e := _onda14.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 3.3 + 1.7)


## Passada de fusao/dedupe da onda 14, DEPOIS da fusao da
## onda 13 (faixas ja finais; nenhuma faixa e apertada aqui):
## 1) material StandardMaterial3D duplicado (todas as
##    propriedades de armazenamento iguais, recurso/textura
##    identicos por instancia, sem meta) vira uma instancia
##    canonica so no override e no override de superficie —
##    menos troca de estado, visual identico. Fora: material
##    referenciado (ondas 2-14, agua/TV/vela, cache CC0) e
##    peca excluida/animada/personagem/inspecionavel.
## 2) malha primitiva e forma de colisao duplicadas (mesma
##    classe e parametros) viram um recurso canonico so —
##    menos memoria, geometria/colisao identicas. No dedupe
##    (1-2) meta de fusao (otim_isento/nao_fundir) nao bloqueia:
##    trocar recurso identico nao muda desenho nem fisica;
##    personagem/inspecionavel/referencia animada seguem fora.
## 3) peca plana grande (2,6-8 m, espessura <=0,4 m) estatica
##    de superficie unica que ficou fora do teto da onda 13
##    funde por assinatura (ou emissivo opaco pelo material
##    exato), mesma era, comodo/celula de 12 m, faixa exata,
##    sombra, GI e tangente; grupo minimo 2, teto de vertices
##    e de extensao do grupo (AABB contido). Nada muda de
##    lugar, colisao ou cor.
## 4) MultiMesh de mesma malha/material/faixa/sombra/GI/era
##    separados so pela celula de 16 m fundem em celula de
##    32 m (instancias somadas, cores preservadas).
## 5) Node3D folha auto-nomeado (@Node3D@), sem script nem
##    referencia, so com meta rotulo e grupo de era/decor, e
##    podado (pai vazio cuja peca fundiu nas passadas).
## Fora: mesma exclusao das fusoes/ondas 7-13 + referencias
## animadas das ondas 2-14, copas, trafego, portas e efeitos;
## praca do farol e inspecionaveis nao sao tocados.
func _fusao_onda14() -> void:
	# Referencias vivas do mundo, coletadas recursivamente
	# (array/dicionario aninhado: pombos da onda 3, vento,
	# vizinhos...): no referenciado nao funde nem poda, e
	# material referenciado nao entra no dedupe (alguem pode
	# animar/ajustar essa instancia: emissivo que respira,
	# agua, janela de TV/vela, cache CC0).
	var excluidos: Dictionary = {}
	var mats_referenciados: Dictionary = {}
	var pilha: Array = [_roupas_varal, _pombos, _vento_itens,
		_copas, _efeitos_cena, _passaros, _trafego_rua,
		_portas_casa, _emissores_localizados, _casas_era,
		_janelas_era, _vizinhos, _aves_paradas, _papagaio,
		_anim500, _onda2, _onda3, _onda4, _onda5, _onda6,
		_onda7, _onda8, _onda9, _onda10, _onda11, _onda12,
		_onda13, _onda14, _onda16, _cachorro, itens,
		loot_sobrevivencia,
		_bandeira, _ventilador, porta, radio, _feixe_farol,
		_marley_no, _agua_mat, _janela_tv_mat, _janela_vela_mat,
		_mat_fundido, _mat_cc0_cache]
	while not pilha.is_empty():
		var valor_pilha: Variant = pilha.pop_back()
		if valor_pilha is Node:
			excluidos[valor_pilha] = true
		elif valor_pilha is Material:
			mats_referenciados[valor_pilha] = true
		elif valor_pilha is Array:
			pilha.append_array(valor_pilha)
		elif valor_pilha is Dictionary:
			for sub_valor: Variant in \
					(valor_pilha as Dictionary).values():
				pilha.append(sub_valor)
	# Era do no pelo ancestral (-1 nenhuma, 0 depois, 1 antes)
	# ou -2 se fora da fusao (excluido/animado/personagem).
	var era_de := func(no: Node) -> int:
		var era: int = -1
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe") \
					or ancestral.is_in_group(
						"inspecionaveis_casa"):
				return -2
			if ancestral.has_meta("nao_fundir") \
					and bool(ancestral.get_meta("nao_fundir")):
				return -2
			if ancestral.has_meta("otim_isento") \
					and bool(ancestral.get_meta("otim_isento")):
				return -2
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return -2
			if ancestral.is_in_group("era_antes"):
				era = 1
			elif ancestral.is_in_group("era_depois") \
					or _rotulo(ancestral) in NOMES_DESTRUICAO:
				era = 0
			ancestral = ancestral.get_parent()
		return era
	# Exclusao leve p/ dedupe: meta de fusao nao bloqueia troca
	# de recurso identico; referencia/personagem/inspecionavel sim.
	var era_de_leve := func(no: Node) -> int:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe") \
					or ancestral.is_in_group(
						"inspecionaveis_casa"):
				return -2
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return -2
			ancestral = ancestral.get_parent()
		return 0
	# Chave de identidade de recurso: classe + todas as
	# propriedades de armazenamento; recurso aninhado so
	# conta se for a mesma instancia. "" = nao dedupe.
	var chave_recurso := func(recurso: Resource) -> String:
		if recurso == null or not recurso.get_meta_list().is_empty():
			return ""
		var chave: String = recurso.get_class()
		for prop: Dictionary in recurso.get_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_STORAGE == 0:
				continue
			var nome_prop: String = String(prop["name"])
			if nome_prop in ["resource_name", "resource_path",
					"resource_local_to_scene", "resource_scene_unique_id"]:
				continue
			var valor: Variant = recurso.get(nome_prop)
			if valor is Resource:
				chave += "|" + nome_prop + "@" \
					+ str((valor as Resource).get_instance_id())
			elif valor is Object:
				return ""
			else:
				chave += "|" + nome_prop + "=" + var_to_str(valor)
		return chave

	# 1) Dedupe de material duplicado (override + superficie).
	var canonico_mat: Dictionary = {}
	var mapa_mat: Dictionary = {}
	var mats_trocados: int = 0
	var mats_eliminados: Dictionary = {}
	for no_mat: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_mat := no_mat as MeshInstance3D
		if era_de_leve.call(mi_mat) == -2:
			continue
		var candidatos: Array = []
		if mi_mat.material_override != null:
			candidatos.append([-1, mi_mat.material_override])
		for si_mat: int in mi_mat.get_surface_override_material_count():
			var so_mat: Material = \
				mi_mat.get_surface_override_material(si_mat)
			if so_mat != null:
				candidatos.append([si_mat, so_mat])
		for cand: Array in candidatos:
			var mat_cand := cand[1] as Material
			if not (mat_cand is StandardMaterial3D) \
					or mats_referenciados.has(mat_cand):
				continue
			if mapa_mat.has(mat_cand):
				var destino: Material = mapa_mat[mat_cand]
				if destino != mat_cand:
					if int(cand[0]) < 0:
						mi_mat.material_override = destino
					else:
						mi_mat.set_surface_override_material(
							int(cand[0]), destino)
					mats_trocados += 1
					mats_eliminados[mat_cand] = true
				continue
			var chave_mat: String = chave_recurso.call(mat_cand)
			if chave_mat == "":
				mapa_mat[mat_cand] = mat_cand
				continue
			if canonico_mat.has(chave_mat):
				var canonico: Material = canonico_mat[chave_mat]
				mapa_mat[mat_cand] = canonico
				if int(cand[0]) < 0:
					mi_mat.material_override = canonico
				else:
					mi_mat.set_surface_override_material(
						int(cand[0]), canonico)
				mats_trocados += 1
				mats_eliminados[mat_cand] = true
			else:
				canonico_mat[chave_mat] = mat_cand
				mapa_mat[mat_cand] = mat_cand

	# 2) Dedupe de malha primitiva duplicada.
	var canonico_malha: Dictionary = {}
	var mapa_malha: Dictionary = {}
	var malhas_trocadas: int = 0
	var malhas_eliminadas: Dictionary = {}
	for no_malha: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_malha := no_malha as MeshInstance3D
		if mi_malha.mesh == null or mi_malha.skin != null \
				or not (mi_malha.mesh is PrimitiveMesh) \
				or era_de_leve.call(mi_malha) == -2:
			continue
		var malha_cand: Mesh = mi_malha.mesh
		if mapa_malha.has(malha_cand):
			var destino_malha: Mesh = mapa_malha[malha_cand]
			if destino_malha != malha_cand:
				mi_malha.mesh = destino_malha
				malhas_trocadas += 1
				malhas_eliminadas[malha_cand] = true
			continue
		var chave_malha: String = chave_recurso.call(malha_cand)
		if chave_malha == "":
			mapa_malha[malha_cand] = malha_cand
			continue
		if canonico_malha.has(chave_malha):
			var canonica: Mesh = canonico_malha[chave_malha]
			mapa_malha[malha_cand] = canonica
			mi_malha.mesh = canonica
			malhas_trocadas += 1
			malhas_eliminadas[malha_cand] = true
		else:
			canonico_malha[chave_malha] = malha_cand
			mapa_malha[malha_cand] = malha_cand

	# 2b) Dedupe de forma de colisao duplicada (mesma classe
	# e parametros: tamanho, margem, bias — colisao identica,
	# transform fica no no).
	var canonico_forma: Dictionary = {}
	var mapa_forma: Dictionary = {}
	var formas_trocadas: int = 0
	var formas_eliminadas: Dictionary = {}
	for no_forma: Node in find_children("*", "CollisionShape3D",
			true, false):
		var cs_forma := no_forma as CollisionShape3D
		if cs_forma.shape == null \
				or era_de_leve.call(cs_forma) == -2:
			continue
		var forma_cand: Shape3D = cs_forma.shape
		if mapa_forma.has(forma_cand):
			var destino_forma: Shape3D = mapa_forma[forma_cand]
			if destino_forma != forma_cand:
				cs_forma.shape = destino_forma
				formas_trocadas += 1
				formas_eliminadas[forma_cand] = true
			continue
		var chave_forma: String = chave_recurso.call(forma_cand)
		if chave_forma == "":
			mapa_forma[forma_cand] = forma_cand
			continue
		if canonico_forma.has(chave_forma):
			var canonica_forma: Shape3D = canonico_forma[chave_forma]
			mapa_forma[forma_cand] = canonica_forma
			cs_forma.shape = canonica_forma
			formas_trocadas += 1
			formas_eliminadas[forma_cand] = true
		else:
			canonico_forma[chave_forma] = forma_cand
			mapa_forma[forma_cand] = forma_cand

	# 3) Fusao de peca plana grande (2,6-8 m, espessura
	# <=0,4 m) que ficou fora do teto da onda 13.
	var grupos: Dictionary = {}
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null \
				or mi.mesh.get_surface_count() != 1 \
				or mi.skin != null or mi.get_child_count() > 0 \
				or mi.visibility_range_begin > 0.0 \
				or mi.visibility_range_end <= 0.0:
			continue
		var mat_efetivo: Material = mi.material_override
		if mat_efetivo == null:
			mat_efetivo = mi.get_surface_override_material(0)
		if mat_efetivo == null:
			mat_efetivo = mi.mesh.surface_get_material(0)
		if mat_efetivo == null or mat_efetivo == _agua_mat \
				or mat_efetivo == _janela_tv_mat \
				or mat_efetivo == _janela_vela_mat:
			continue
		if mi.global_transform.basis.determinant() <= 0.0:
			continue
		var rotulo: String = _rotulo(mi.get_parent())
		if rotulo == "":
			rotulo = _rotulo(mi)
		if rotulo in ["TVLigada", "TelaTV", "VigaPuzzle",
				"CordaCanal4", "AlambradoRota", "TabuaCapo"] \
				or rotulo.begins_with("Agua"):
			continue
		var era: int = era_de.call(mi)
		if era == -2:
			continue
		if not mi.visible and era != 1:
			continue
		var pos: Vector3 = mi.global_position
		if _zona_onda7(pos) == "praca":
			continue
		var caixa_mundo: AABB = mi.global_transform \
			* mi.mesh.get_aabb()
		var tamanho: float = maxf(caixa_mundo.size.x,
			maxf(caixa_mundo.size.y, caixa_mundo.size.z))
		var espessura: float = minf(caixa_mundo.size.x,
			minf(caixa_mundo.size.y, caixa_mundo.size.z))
		if tamanho < 2.6 or tamanho >= 8.0 or espessura > 0.4:
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if posicoes == null or posicoes.is_empty() \
				or posicoes.size() > 8000:
			continue
		var assinatura: Dictionary = C.assinatura_fusao(
			mat_efetivo)
		var chave_mat_f: String
		var material_fusao: Material
		var cor_mult := Color.WHITE
		var uv_mult := Vector2.ONE
		var uv_add := Vector2.ZERO
		if not assinatura.is_empty():
			chave_mat_f = "sig:" + String(assinatura["chave"])
			material_fusao = assinatura["material"]
			cor_mult = assinatura["cor"]
			uv_mult = assinatura["uv_mult"]
			uv_add = assinatura["uv_add"]
			var sm_orig := mat_efetivo as StandardMaterial3D
			if sm_orig != null \
					and not sm_orig.vertex_color_use_as_albedo \
					and arrays[Mesh.ARRAY_COLOR] != null:
				arrays = arrays.duplicate()
				arrays[Mesh.ARRAY_COLOR] = null
		else:
			var sm_exato := mat_efetivo as StandardMaterial3D
			if sm_exato == null or not sm_exato.emission_enabled \
					or sm_exato.transparency != \
						BaseMaterial3D.TRANSPARENCY_DISABLED \
					or sm_exato.billboard_mode != \
						BaseMaterial3D.BILLBOARD_DISABLED:
				continue
			chave_mat_f = "mat:%d" % mat_efetivo.get_instance_id()
			material_fusao = mat_efetivo
		var tang_orig: Variant = arrays[Mesh.ARRAY_TANGENT]
		var com_tangente: bool = tang_orig != null \
			and (tang_orig as PackedFloat32Array).size() >= 4
		var comodo: String = _comodo_bw(pos)
		var celula: String = comodo
		if comodo.begins_with("rua_"):
			celula = "rua_%d_%d" % [floori(pos.x / 12.0),
				floori(pos.z / 12.0)]
		var grupos_mi: String = ""
		for g: String in ["visual_detalhe", "visual_vento",
				"decor_distante", "vegetacao_densa"]:
			if mi.is_in_group(g):
				grupos_mi += g + ";"
		var chave: String = "%d|%s|%s|%.1f|%d|%d|%s|%d" % [
			era, celula, chave_mat_f, mi.visibility_range_end,
			int(mi.cast_shadow), int(mi.gi_mode), grupos_mi,
			1 if com_tangente else 0]
		if not grupos.has(chave):
			grupos[chave] = {"era": era, "celula": celula,
				"itens": [], "material": material_fusao,
				"faixa": mi.visibility_range_end,
				"sombra": mi.cast_shadow, "gi": mi.gi_mode,
				"grupos": grupos_mi, "rotulo": rotulo,
				"verts": 0, "com_tangente": com_tangente,
				"lod_min": mi.lod_bias,
				"margem_max": mi.visibility_range_end_margin,
				"caixa": caixa_mundo}
		(grupos[chave]["itens"] as Array).append(
			{"arrays": arrays, "transform": mi.global_transform,
			"cor": cor_mult, "uv_mult": uv_mult,
			"uv_add": uv_add, "mi": mi})
		grupos[chave]["verts"] = int(grupos[chave]["verts"]) \
			+ posicoes.size()
		grupos[chave]["lod_min"] = minf(
			float(grupos[chave]["lod_min"]), mi.lod_bias)
		grupos[chave]["margem_max"] = maxf(
			float(grupos[chave]["margem_max"]),
			mi.visibility_range_end_margin)
		grupos[chave]["caixa"] = \
			(grupos[chave]["caixa"] as AABB).merge(caixa_mundo)

	var pecas_fundidas: int = 0
	var grupos_fundidos: int = 0
	var remover: Dictionary = {}
	for chave_g: String in grupos.keys():
		var grupo: Dictionary = grupos[chave_g]
		var itens_g: Array = grupo["itens"]
		if itens_g.size() < 2 or int(grupo["verts"]) > 120000:
			continue
		# AABB do grupo contido: plana grande nao vira desenho
		# de quarteirao inteiro.
		var caixa_grupo: AABB = grupo["caixa"]
		if maxf(caixa_grupo.size.x, maxf(caixa_grupo.size.y,
				caixa_grupo.size.z)) > 16.0:
			continue
		var era_g: int = int(grupo["era"])
		var pai: Node = self if era_g < 0 \
			else _raiz_fusao_era(era_g == 1)
		var centroide := Vector3.ZERO
		for item_c: Dictionary in itens_g:
			centroide += (item_c["transform"] as Transform3D).origin
		centroide /= float(itens_g.size())
		var dist_max: float = 0.0
		for item_c2: Dictionary in itens_g:
			dist_max = maxf(dist_max, centroide.distance_to(
				(item_c2["transform"] as Transform3D).origin))
		var faixa_extra: float = clampf(dist_max, 1.5, 3.0) \
			if not String(grupo["celula"]).begins_with("rua_") \
			else clampf(dist_max, 2.0, 5.0)
		var pai_global: Transform3D = (pai as Node3D).global_transform \
			if pai is Node3D else Transform3D.IDENTITY
		var inv_origem: Transform3D = (pai_global * Transform3D(
			Basis.IDENTITY, centroide)).affine_inverse()
		var malha_fundida := C.Malha.new()
		for item: Dictionary in itens_g:
			malha_fundida.absorver(item["arrays"],
				inv_origem * (item["transform"] as Transform3D),
				item["cor"], bool(grupo["com_tangente"]),
				item["uv_mult"], item["uv_add"])
			remover[item["mi"]] = true
		if malha_fundida.tris() == 0:
			continue
		var mi_fundido: MeshInstance3D = malha_fundida.fechar(
			"FundidoOnda14_" + String(grupo["celula"]) + "_" \
			+ String(grupo["rotulo"]), grupo["material"], false)
		mi_fundido.set_meta("otim_fundido_geo", true)
		mi_fundido.set_meta("nao_fundir", true)
		mi_fundido.position = centroide
		var faixa_base: float = float(grupo["faixa"])
		if faixa_base >= 100.0:
			faixa_extra = 0.0
		mi_fundido.visibility_range_end = faixa_base + faixa_extra
		mi_fundido.visibility_range_end_margin = maxf(
			float(grupo["margem_max"]),
			clampf((faixa_base + faixa_extra) * 0.1, 2.0, 4.0))
		mi_fundido.cast_shadow = int(grupo["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		mi_fundido.gi_mode = int(grupo["gi"]) \
			as GeometryInstance3D.GIMode
		mi_fundido.lod_bias = float(grupo["lod_min"])
		mi_fundido.custom_aabb = AABB(
			malha_fundida.caixa_min - Vector3.ONE * 0.05,
			(malha_fundida.caixa_max - malha_fundida.caixa_min)
			+ Vector3.ONE * 0.1)
		for g2: String in String(grupo["grupos"]).split(";", false):
			mi_fundido.add_to_group(g2)
		pai.add_child(mi_fundido)
		pecas_fundidas += itens_g.size()
		grupos_fundidos += 1
	for no_remover: Variant in remover.keys():
		if is_instance_valid(no_remover) \
				and (no_remover as Node).get_parent() != null:
			(no_remover as Node).get_parent().remove_child(no_remover)
			(no_remover as Node).free()

	# 4) Fusao de MultiMesh em celula de 32 m (a de 16 m da
	# onda 13 ja fundiu o que cabia nela).
	var grupos_mm: Dictionary = {}
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null \
				or mmi.multimesh.instance_count <= 0 \
				or mmi.get_child_count() > 0 \
				or mmi.visibility_range_begin > 0.0:
			continue
		var era_mm: int = era_de.call(mmi)
		if era_mm == -2:
			continue
		if not mmi.visible and era_mm != 1:
			continue
		var pos_mm: Vector3 = mmi.global_position
		if _zona_onda7(pos_mm) == "praca":
			continue
		var mat_mm: Material = mmi.material_override
		if mat_mm == null \
				and mmi.multimesh.mesh.get_surface_count() > 0:
			mat_mm = mmi.multimesh.mesh.surface_get_material(0)
		var chave_mm: String = "%d|%d|%d|%.1f|%d|%d|%d,%d|%d|%d" % [
			era_mm, mmi.multimesh.mesh.get_instance_id(),
			mat_mm.get_instance_id() if mat_mm != null else 0,
			mmi.visibility_range_end, int(mmi.cast_shadow),
			int(mmi.gi_mode), floori(pos_mm.x / 32.0),
			floori(pos_mm.z / 32.0),
			1 if mmi.multimesh.use_colors else 0,
			int(mmi.multimesh.transform_format)]
		if not grupos_mm.has(chave_mm):
			grupos_mm[chave_mm] = {"era": era_mm, "itens": [],
				"faixa": mmi.visibility_range_end,
				"sombra": mmi.cast_shadow, "gi": mmi.gi_mode,
				"instancias": 0,
				"margem_max": mmi.visibility_range_end_margin,
				"lod_min": mmi.lod_bias}
		(grupos_mm[chave_mm]["itens"] as Array).append(mmi)
		grupos_mm[chave_mm]["instancias"] = \
			int(grupos_mm[chave_mm]["instancias"]) \
			+ mmi.multimesh.instance_count
		grupos_mm[chave_mm]["margem_max"] = maxf(
			float(grupos_mm[chave_mm]["margem_max"]),
			mmi.visibility_range_end_margin)
		grupos_mm[chave_mm]["lod_min"] = minf(
			float(grupos_mm[chave_mm]["lod_min"]), mmi.lod_bias)

	var mm_fundidos: int = 0
	var mm_grupos: int = 0
	var mm_instancias: int = 0
	for chave_mm_g: String in grupos_mm.keys():
		var grupo_mm: Dictionary = grupos_mm[chave_mm_g]
		var itens_mm: Array = grupo_mm["itens"]
		var total_inst: int = int(grupo_mm["instancias"])
		if itens_mm.size() < 2 or total_inst > 4000:
			continue
		var primeiro := itens_mm[0] as MultiMeshInstance3D
		var centroide_mm := Vector3.ZERO
		for mmi_c: MultiMeshInstance3D in itens_mm:
			centroide_mm += mmi_c.global_position
		centroide_mm /= float(itens_mm.size())
		var mm_novo := MultiMesh.new()
		mm_novo.transform_format = primeiro.multimesh.transform_format
		mm_novo.use_colors = primeiro.multimesh.use_colors
		mm_novo.mesh = primeiro.multimesh.mesh
		mm_novo.instance_count = total_inst
		var idx_inst: int = 0
		var min_aabb := Vector3(1e9, 1e9, 1e9)
		var max_aabb := Vector3(-1e9, -1e9, -1e9)
		var tam_malha: Vector3 = primeiro.multimesh.mesh \
			.get_aabb().size
		for mmi_f: MultiMeshInstance3D in itens_mm:
			for i_inst: int in mmi_f.multimesh.instance_count:
				var t_inst: Transform3D = mmi_f.global_transform \
					* mmi_f.multimesh.get_instance_transform(i_inst)
				var rel := Transform3D(t_inst.basis,
					t_inst.origin - centroide_mm)
				mm_novo.set_instance_transform(idx_inst, rel)
				if mm_novo.use_colors:
					mm_novo.set_instance_color(idx_inst,
						mmi_f.multimesh.get_instance_color(i_inst))
				var margem_inst: float = tam_malha.length() \
					* rel.basis.get_scale().length()
				min_aabb = min_aabb.min(rel.origin
					- Vector3.ONE * margem_inst)
				max_aabb = max_aabb.max(rel.origin
					+ Vector3.ONE * margem_inst)
				idx_inst += 1
		var era_mm_g: int = int(grupo_mm["era"])
		var pai_mm: Node = self if era_mm_g < 0 \
			else _raiz_fusao_era(era_mm_g == 1)
		var mmi_novo := MultiMeshInstance3D.new()
		mmi_novo.name = "FundidoMMOnda14"
		mmi_novo.set_meta("rotulo", mmi_novo.name)
		mmi_novo.set_meta("nao_fundir", true)
		mmi_novo.multimesh = mm_novo
		mmi_novo.material_override = primeiro.material_override
		mmi_novo.position = centroide_mm
		mmi_novo.custom_aabb = AABB(min_aabb, max_aabb - min_aabb)
		mmi_novo.visibility_range_end = float(grupo_mm["faixa"])
		mmi_novo.visibility_range_end_margin = \
			float(grupo_mm["margem_max"])
		mmi_novo.cast_shadow = int(grupo_mm["sombra"]) \
			as GeometryInstance3D.ShadowCastingSetting
		mmi_novo.gi_mode = int(grupo_mm["gi"]) \
			as GeometryInstance3D.GIMode
		mmi_novo.lod_bias = float(grupo_mm["lod_min"])
		pai_mm.add_child(mmi_novo)
		for mmi_r: MultiMeshInstance3D in itens_mm:
			mmi_r.get_parent().remove_child(mmi_r)
			mmi_r.free()
		mm_fundidos += itens_mm.size()
		mm_grupos += 1
		mm_instancias += total_inst

	# 5) Poda de Node3D folha auto-nomeado vazio (pai cuja
	# peca fundiu): sem script, grupo, meta ou referencia —
	# ninguem busca "@Node3D@N" por nome. Repete ate o pai
	# do podado tambem esvaziar (teto de 4 passadas).
	var vazios_podados: int = 0
	for _passada: int in 4:
		var podou: int = 0
		for no_vazio: Node in find_children("*", "Node3D",
				true, false):
			if no_vazio.get_class() != "Node3D" \
					or no_vazio.get_child_count() > 0 \
					or no_vazio.get_script() != null \
					or not String(no_vazio.name).begins_with(
						"@Node3D@") \
					or excluidos.has(no_vazio) \
					or no_vazio.get_parent() == null:
				continue
			# So meta rotulo (interno do mundo) e grupo de
			# era/decor: nenhum dos dois segura no vazio.
			var meta_ok: bool = true
			for meta_vazio: StringName in no_vazio.get_meta_list():
				if meta_vazio != &"rotulo":
					meta_ok = false
			var grupo_ok: bool = true
			for grupo_vazio: StringName in no_vazio.get_groups():
				if grupo_vazio not in [&"era_antes", &"era_depois",
						&"decor_distante"]:
					grupo_ok = false
			if not meta_ok or not grupo_ok:
				continue
			no_vazio.get_parent().remove_child(no_vazio)
			no_vazio.free()
			podou += 1
		vazios_podados += podou
		if podou == 0:
			break

	_onda14["dedupe_materiais_trocados"] = mats_trocados
	_onda14["dedupe_materiais_eliminados"] = mats_eliminados.size()
	_onda14["dedupe_malhas_trocadas"] = malhas_trocadas
	_onda14["dedupe_malhas_eliminadas"] = malhas_eliminadas.size()
	_onda14["dedupe_formas_trocadas"] = formas_trocadas
	_onda14["dedupe_formas_eliminadas"] = formas_eliminadas.size()
	_onda14["fusao_planas_fundidas"] = pecas_fundidas
	_onda14["fusao_planas_grupos"] = grupos_fundidos
	_onda14["fusao_multimesh_fundidos"] = mm_fundidos
	_onda14["fusao_multimesh_grupos"] = mm_grupos
	_onda14["fusao_multimesh_instancias"] = mm_instancias
	_onda14["vazios_podados"] = vazios_podados

## Onda 16 casa (24h): encenacao Mixamo + polimento. O diretor
## (gameplay) ja toca sentar_rindo/sentado_conversando (mesa/sofa),
## sentar/levantar_cadeira, pegar_chao/pegar_objeto e virar_180;
## esta onda da o cenario fisico que esses clipes pressupõem:
## almofada nas 4 cadeiras da mesa (assento do modelo CC0 medido
## no GLB: topo 0,47 m; com a almofada vai a 0,50 m, quadril do
## clipe de mesa a 0,53 m + SENTADO_Y do diretor), ancoras
## Marker3D com altura/clipe por lugar, objetos de chao na altura
## de contato dos clipes de pegar (caixa da varanda topo 0,28 m =
## contato do levantar_objeto; sacola/mochila/livros p/
## pegar_chao/juntar_objetos), controle/manta no sofa (assento
## medido 0,51 m) e focinho contrastante nos 18 degraus +
## patamar (leitura da escada na noite azul, rota do QA).
## Otimizacao em _fusao_onda16 (depois da onda 14), sem apertar
## faixa de peca legivel: dedupe de ArrayMesh identica, faixa
## angular so p/ peca minuscula subpixel, poda de vazio nomeado
## auditado. Zero luz nova, nenhum asset novo, materiais CC0
## cacheados das ondas 6-14. Roteiro/ancoras intactos
## (sofa -2,9/-9,2, mesa 3,1/-13,4, janela ampla 1,4/4,7/-7);
## continuam exatamente 10 inspecionaveis.
var _onda16: Dictionary = {}


func _casa_rua_24h_onda16() -> void:
	var a := C.Malha.new()  # só-antes
	var d := C.Malha.new()  # só-depois
	var s := C.Malha.new()  # duas eras (escada)
	var e := C.Malha.new()  # emissivo só-antes
	var colisoes: int = 0
	var empurroes: Array = []
	# Mesmos parametros das ondas 6-14: instancia cacheada.
	# Prop encenavel nao funde: sem isto as fusoes anteriores
	# (estatico/geometria/interior) comem a malha do prop e o
	# no animado fica vazio e e podado (aba da caixa, QA).
	# Prop encenavel em 1 malha local (1 draw, move com o no):
	# nao_fundir p/ as fusoes nao dissolverem a peca.
	var fechar_prop := func(pai_prop: Node3D, malha_prop: C.Malha,
			nome_prop: String) -> MeshInstance3D:
		var mi_prop: MeshInstance3D = malha_prop.fechar(nome_prop,
			C.material_vertice("generico", 0.85), false)
		mi_prop.set_meta("nao_fundir", true)
		mi_prop.set_meta("otim_isento", true)
		mi_prop.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_prop.visibility_range_end = 36.0
		mi_prop.visibility_range_end_margin = 3.2
		pai_prop.add_child(mi_prop)
		return mi_prop
	var mat_veludo: Material = _material_cc0("veludo_cortina",
		Color(0.62, 0.5, 0.72), Vector2(1.2, 1.2), 0.15)

	# ---------- MESA: almofadas + tapete + ancoras --------------
	# Cadeiras reais da mesa posta (mesmos lugares dos atores):
	# NO Marley, NE Amaric, SO Josias, SE livre/Marquise.
	var lugares_mesa: Array = [
		["NO", Vector3(2.3, 0, -12.55), 180.0, "marley"],
		["NE", Vector3(3.32, 0, -12.52), 180.0, "amaric"],
		["SO", Vector3(2.35, 0, -14.25), 0.0, "josias"],
		["SE", Vector3(3.32, 0, -14.18), 0.0, ""],
	]
	var ancoras: Array = []
	var almofadas: Array = []
	for lugar: Array in lugares_mesa:
		var pos_cad: Vector3 = lugar[1]
		# Almofada de assento: topo 0,50 m (assento 0,47 + 0,03).
		_caixa_cc0(self, "AlmofadaCadeiraMesa" + String(lugar[0]),
			pos_cad + Vector3(0, 0.485, 0),
			Vector3(0.38, 0.035, 0.42), mat_veludo, false)
		almofadas.append(pos_cad + Vector3(0, 0.5025, 0))
		# Amarras no encosto (lado oposto a mesa) + costura.
		var lado_encosto: float = 1.0 if pos_cad.z > -13.4 else -1.0
		for lado_am: float in [-1.0, 1.0]:
			a.viga(pos_cad + Vector3(lado_am * 0.14, 0.49,
					lado_encosto * 0.21),
				pos_cad + Vector3(lado_am * 0.16, 0.42,
					lado_encosto * 0.27), 0.008,
				Color(0.5, 0.38, 0.5), 5)
		for lado_cost: float in [-1.0, 1.0]:
			a.caixa(pos_cad + Vector3(0, 0.504, lado_cost * 0.16),
				Vector3(0.32, 0.004, 0.015), Color(0.55, 0.42, 0.62))
		# Ancora do lugar: posicao do ator sentado, giro p/ mesa,
		# altura do assento e clipe que o diretor toca ali.
		var ancora := Marker3D.new()
		ancora.name = "AncoraMesa" + String(lugar[0])
		ancora.position = pos_cad
		ancora.rotation_degrees.y = float(lugar[2])
		ancora.set_meta("altura_assento", 0.50)
		ancora.set_meta("clipe", "sentado_conversando_mesa_mixamo")
		ancora.set_meta("clipe_transicao", "sentar_cadeira_mixamo")
		ancora.set_meta("pessoa", String(lugar[3]))
		_antes(ancora)
		add_child(ancora)
		ancoras.append(ancora)
	# Tapete sob a mesa (define a area da janta, pes das
	# cadeiras e marcas de arrastar) + borda.
	a.caixa(Vector3(3.1, 0.04, -13.4), Vector3(2.7, 0.025, 2.3),
		Color(0.46, 0.34, 0.3))
	a.caixa(Vector3(3.1, 0.054, -13.4), Vector3(2.5, 0.004, 2.1),
		Color(0.54, 0.42, 0.34))
	for lugar2: Array in lugares_mesa:
		var pos_arr: Vector3 = lugar2[1]
		a.caixa(pos_arr + Vector3(0, 0.057, 0),
			Vector3(0.46, 0.003, 0.52), Color(0.4, 0.3, 0.26))
	# Depois: almofada caida no chao da cozinha, tapete torto.
	d.caixa(Vector3(2.05, 0.1, -12.35), Vector3(0.38, 0.05, 0.42),
		Color(0.44, 0.36, 0.48), Basis(Vector3.UP, 0.5)
		* Basis(Vector3.BACK, 0.12))
	d.caixa(Vector3(3.0, 0.05, -13.35), Vector3(2.5, 0.02, 2.1),
		Color(0.4, 0.34, 0.3), Basis(Vector3.UP, 0.06))

	# ---------- SOFA: ancoras + manta + controle ----------------
	# Assento medido no GLB (escala 0,88): topo 0,50-0,52 m.
	for dados_sofa: Array in [
			["Marley", Vector3(-2.6, 0, -9.3), "marley"],
			["Oeste", Vector3(-3.45, 0, -9.3), ""]]:
		var ancora_sofa := Marker3D.new()
		ancora_sofa.name = "AncoraSofa" + String(dados_sofa[0])
		ancora_sofa.position = dados_sofa[1]
		ancora_sofa.set_meta("altura_assento", 0.51)
		ancora_sofa.set_meta("clipe",
			"sentado_conversando_sofa_mixamo")
		ancora_sofa.set_meta("pessoa", String(dados_sofa[2]))
		_antes(ancora_sofa)
		add_child(ancora_sofa)
		ancoras.append(ancora_sofa)
	# Manta dobrada sobre o braco leste (topo do braco 0,89 m)
	# com aba pendurada e franja.
	a.caixa(Vector3(-1.96, 0.905, -9.05), Vector3(0.36, 0.035, 0.58),
		Color(0.62, 0.42, 0.34))
	a.caixa(Vector3(-1.76, 0.72, -9.05), Vector3(0.03, 0.36, 0.54),
		Color(0.58, 0.39, 0.31))
	for i_franja: int in 6:
		a.viga(Vector3(-1.76, 0.55, -9.28 + float(i_franja) * 0.09),
			Vector3(-1.76, 0.47, -9.28 + float(i_franja) * 0.09),
			0.006, Color(0.72, 0.55, 0.42), 4)
	# Controle remoto no assento leste (pegar_objeto: altura
	# media, ao lado de quem senta) + botoes.
	a.caixa(Vector3(-2.08, 0.525, -9.02), Vector3(0.055, 0.025, 0.17),
		Color(0.12, 0.12, 0.14), Basis(Vector3.UP, 0.35))
	for i_bot: int in 3:
		a.cilindro(Vector3(-2.09 + float(i_bot) * 0.012, 0.54,
				-9.06 + float(i_bot) * 0.035), 0.008, 0.008, 0.006,
			Color(0.65, 0.3, 0.25) if i_bot == 0
				else Color(0.4, 0.42, 0.46), 8)
	# Depois: manta arrastada e controle no tapete.
	d.caixa(Vector3(-1.85, 0.16, -8.75), Vector3(0.5, 0.06, 0.7),
		Color(0.42, 0.32, 0.28), Basis(Vector3.UP, -0.4))
	d.caixa(Vector3(-2.2, 0.1, -8.55), Vector3(0.055, 0.025, 0.17),
		Color(0.16, 0.16, 0.17), Basis(Vector3.UP, 1.1))

	# ---------- OBJETOS DE CHAO (pegar/juntar/levantar) ---------
	# Caixa de papelao baixa na varanda leste: topo 0,28 m =
	# contato das duas maos do levantar_objeto_mixamo; aba
	# animada no vento (anim_ref). Colisao + empurrao no QA.
	var caixa_varanda := Node3D.new()
	caixa_varanda.name = "CaixaPapelaoVaranda"
	caixa_varanda.position = Vector3(3.1, 0, -5.85)
	caixa_varanda.set_meta("nao_fundir", true)
	caixa_varanda.set_meta("otim_isento", true)
	caixa_varanda.set_meta("altura_contato", 0.28)
	caixa_varanda.set_meta("clipe", "levantar_objeto_mixamo")
	_antes(caixa_varanda)
	add_child(caixa_varanda)
	var malha_caixa := C.Malha.new()
	malha_caixa.caixa(Vector3(0, 0.14, 0), Vector3(0.55, 0.28, 0.42),
		Color(0.66, 0.52, 0.36))
	malha_caixa.caixa(Vector3(0, 0.285, 0), Vector3(0.56, 0.012, 0.09),
		Color(0.55, 0.44, 0.32))
	malha_caixa.caixa(Vector3(0, 0.16, 0.215),
		Vector3(0.2, 0.12, 0.005), Color(0.88, 0.86, 0.8))
	fechar_prop.call(caixa_varanda, malha_caixa, "CaixaVarandaMalha")
	var aba := Node3D.new()
	aba.name = "AbaCaixaVaranda"
	aba.set_meta("nao_fundir", true)
	aba.set_meta("otim_isento", true)
	aba.position = Vector3(-0.275, 0.28, 0)
	caixa_varanda.add_child(aba)
	var malha_aba := C.Malha.new()
	malha_aba.caixa(Vector3(-0.11, 0.01, 0), Vector3(0.22, 0.012, 0.4),
		Color(0.62, 0.49, 0.34))
	fechar_prop.call(aba, malha_aba, "AbaCaixaMalha")
	aba.rotation.z = 0.45
	_onda16["caixa_varanda"] = caixa_varanda
	_onda16["anim_ref"] = aba
	_colisao_antes("ColisaoCaixaVaranda", Vector3(3.1, 0.25, -5.85),
		Vector3(0.6, 0.5, 0.47))
	colisoes += 1
	empurroes.append(["caixa_varanda", Vector3(3.1, 0.2, -4.85),
		Vector2(0, -1), "z", -5.45, 1])
	# Depois: caixa amassada na varanda.
	d.caixa(Vector3(3.05, 0.13, -5.8), Vector3(0.55, 0.24, 0.42),
		Color(0.5, 0.42, 0.34), Basis(Vector3.UP, 0.3)
		* Basis(Vector3.BACK, 0.1))

	# Sacola de mercado no chao a oeste da mesa (perto de quem
	# serve em pe): alca, itens aparecendo, colisao baixa.
	var sacola := Node3D.new()
	sacola.name = "SacolaMercadoChao"
	sacola.position = Vector3(1.35, 0, -13.9)
	sacola.rotation_degrees.y = 18.0
	sacola.set_meta("nao_fundir", true)
	sacola.set_meta("otim_isento", true)
	sacola.set_meta("clipe", "pegar_chao_mixamo")
	_antes(sacola)
	add_child(sacola)
	var malha_sacola := C.Malha.new()
	malha_sacola.caixa(Vector3(0, 0.19, 0), Vector3(0.34, 0.38, 0.26),
		Color(0.85, 0.8, 0.68))
	malha_sacola.caixa(Vector3(0, 0.3, 0.135),
		Vector3(0.3, 0.08, 0.01), Color(0.35, 0.55, 0.4))
	for lado_alca_s: float in [-1.0, 1.0]:
		malha_sacola.viga(Vector3(lado_alca_s * 0.09, 0.37, 0),
			Vector3(lado_alca_s * 0.05, 0.52, 0), 0.012,
			Color(0.78, 0.72, 0.6), 6)
	malha_sacola.cilindro(Vector3(-0.07, 0.44, 0.03), 0.035, 0.04,
		0.22, Color(0.4, 0.55, 0.45), 10,
		Basis(Vector3.RIGHT, deg_to_rad(6.0))
		* Basis(Vector3.BACK, deg_to_rad(-8.0)))
	malha_sacola.caixa(Vector3(0.08, 0.42, -0.03),
		Vector3(0.12, 0.14, 0.1), Color(0.75, 0.45, 0.3),
		Basis(Vector3.UP, deg_to_rad(12.0))
		* Basis(Vector3.BACK, deg_to_rad(4.0)))
	fechar_prop.call(sacola, malha_sacola, "SacolaChaoMalha")
	_onda16["sacola_chao"] = sacola
	_colisao_antes("ColisaoSacolaChao", Vector3(1.35, 0.22, -13.9),
		Vector3(0.4, 0.44, 0.32))
	colisoes += 1
	empurroes.append(["sacola_chao", Vector3(0.55, 0.2, -13.9),
		Vector2(1, 0), "x", 1.0, -1])
	d.caixa(Vector3(1.4, 0.12, -13.85), Vector3(0.34, 0.2, 0.26),
		Color(0.55, 0.5, 0.42), Basis(Vector3.UP, 0.7)
		* Basis(Vector3.BACK, 0.35))

	# Mochila no chao do hall (oeste do cabideiro, fora da rota
	# da escada): corpo, bolso, alcas; colisao + empurrao.
	var mochila := Node3D.new()
	mochila.name = "MochilaChaoHall"
	mochila.position = Vector3(3.5, 0, -10.65)
	mochila.rotation_degrees.y = -24.0
	mochila.set_meta("nao_fundir", true)
	mochila.set_meta("otim_isento", true)
	mochila.set_meta("clipe", "pegar_chao_mixamo")
	_antes(mochila)
	add_child(mochila)
	var malha_mochila := C.Malha.new()
	malha_mochila.caixa(Vector3(0, 0.24, 0), Vector3(0.36, 0.48, 0.24),
		Color(0.3, 0.38, 0.34),
		Basis(Vector3.RIGHT, deg_to_rad(-8.0)))
	malha_mochila.caixa(Vector3(0, 0.18, 0.15),
		Vector3(0.26, 0.26, 0.07), Color(0.25, 0.32, 0.29))
	for lado_alca_m: float in [-1.0, 1.0]:
		malha_mochila.viga(Vector3(lado_alca_m * 0.1, 0.3, -0.13),
			Vector3(lado_alca_m * 0.08, 0.55, -0.16), 0.018,
			Color(0.2, 0.26, 0.23), 6)
	fechar_prop.call(mochila, malha_mochila, "MochilaHallMalha")
	_onda16["mochila_hall"] = mochila
	_colisao_antes("ColisaoMochilaHall", Vector3(3.5, 0.26, -10.65),
		Vector3(0.44, 0.52, 0.34))
	colisoes += 1
	empurroes.append(["mochila_hall", Vector3(2.65, 0.2, -10.65),
		Vector2(1, 0), "x", 3.15, -1])
	d.caixa(Vector3(3.55, 0.14, -10.6), Vector3(0.36, 0.26, 0.24),
		Color(0.32, 0.36, 0.32), Basis(Vector3.UP, 0.9)
		* Basis(Vector3.RIGHT, 0.4))

	# Livros + oculos no chao do canto de leitura (juntar_
	# objetos: pecas baixas agrupadas), longe do violao.
	a.livro(Vector3(-4.85, 0.1, -10.72), Vector3(0.3, 0.045, 0.22),
		Color(0.5, 0.3, 0.35), Basis(Vector3.UP, 0.4)
		* Basis(Vector3.RIGHT, PI * 0.5))
	a.livro(Vector3(-4.82, 0.145, -10.7), Vector3(0.26, 0.04, 0.2),
		Color(0.3, 0.45, 0.55), Basis(Vector3.UP, -0.2)
		* Basis(Vector3.RIGHT, PI * 0.5))
	a.livro(Vector3(-4.45, 0.09, -10.85), Vector3(0.28, 0.04, 0.21),
		Color(0.62, 0.5, 0.3), Basis(Vector3.UP, 1.0)
		* Basis(Vector3.RIGHT, PI * 0.5))
	for lado_oc: float in [-1.0, 1.0]:
		a.cilindro(Vector3(-4.62 + lado_oc * 0.045, 0.09, -10.45),
			0.032, 0.032, 0.006, Color(0.2, 0.2, 0.22), 12,
			Basis(Vector3.RIGHT, PI * 0.5), false)
	d.caixa(Vector3(-4.8, 0.09, -10.7), Vector3(0.3, 0.05, 0.22),
		Color(0.42, 0.36, 0.32), Basis(Vector3.UP, 0.8))

	# ---------- ESCADA: focinhos + patamar ----------------------
	# Faixa clara no focinho de cada degrau (laterais da
	# passadeira) nas duas eras: o degrau se le no escuro e a
	# rota sala->hall->escada->patamar->topo ganha referencia.
	var esc_x: float = 5.52
	var piso_y: float = 0.065
	var espelho: float = (3.13 - piso_y) / 18.0
	var degrau_z: float = -8.05
	var focinhos: int = 0
	for lance: int in 2:
		for i_deg: int in 9:
			var topo: float = piso_y \
				+ float(lance * 9 + i_deg + 1) * espelho
			var centro_z: float = degrau_z - 0.12 \
				- float(i_deg) * 0.24
			for lado_foc: float in [-1.0, 1.0]:
				s.caixa(Vector3(esc_x + lado_foc * 0.5,
						topo + 0.004, centro_z + 0.1),
					Vector3(0.28, 0.008, 0.045),
					Color(0.78, 0.66, 0.5))
				focinhos += 1
		degrau_z -= 9.0 * 0.24
		if lance == 0:
			var patamar_topo: float = piso_y + 9.0 * espelho
			for lado_pat: float in [-1.0, 1.0]:
				s.caixa(Vector3(esc_x + lado_pat * 0.58,
						patamar_topo + 0.004, degrau_z + 0.02),
					Vector3(0.4, 0.008, 0.045),
					Color(0.78, 0.66, 0.5))
				focinhos += 1
			degrau_z -= 0.95
	# Guia emissiva ambar na parede oeste do patamar (antes) e
	# ancora do patamar p/ virar_180 (giro no descanso).
	e.caixa(Vector3(4.68, 1.78, -10.7), Vector3(0.03, 0.04, 0.9),
		Color(0.95, 0.72, 0.42))
	var ancora_patamar := Marker3D.new()
	ancora_patamar.name = "AncoraPatamarEscada"
	ancora_patamar.position = Vector3(5.52, 1.6, -10.7)
	ancora_patamar.set_meta("clipe", "virar_180_mixamo")
	_antes(ancora_patamar)
	add_child(ancora_patamar)
	ancoras.append(ancora_patamar)

	_onda16["ancoras"] = ancoras
	_onda16["almofadas_mesa_topo"] = almofadas
	_onda16["focinhos_escada"] = focinhos
	_onda16["colisoes_novas"] = colisoes
	_onda16["empurroes"] = empurroes
	_onda16["luzes_novas"] = 0

	# Fecha as malhas por era (1 draw por era + sempre +
	# emissivo), mesma faixa da onda 14, sem sombra.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaOnda16AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaOnda16Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 36.0
	mi_a.visibility_range_end_margin = 3.2
	raiz_a.add_child(mi_a)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaOnda16DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaOnda16Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 36.0
	mi_d.visibility_range_end_margin = 3.2
	raiz_d.add_child(mi_d)
	var mi_s: MeshInstance3D = s.fechar("CasaOnda16Sempre",
		mat_vida, false)
	mi_s.set_meta("otim_isento", true)
	mi_s.set_meta("nao_fundir", true)
	mi_s.visibility_range_end = 36.0
	mi_s.visibility_range_end_margin = 3.2
	add_child(mi_s)
	var mat_emissivo := StandardMaterial3D.new()
	mat_emissivo.vertex_color_use_as_albedo = true
	mat_emissivo.emission_enabled = true
	mat_emissivo.emission = Color(1, 1, 1)
	mat_emissivo.emission_energy_multiplier = 0.3
	mat_emissivo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi_e: MeshInstance3D = e.fechar("CasaOnda16Emissivo",
		mat_emissivo, false)
	mi_e.set_meta("otim_isento", true)
	mi_e.set_meta("nao_fundir", true)
	mi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_e.visibility_range_end = 62.0
	mi_e.visibility_range_end_margin = 5.5
	raiz_a.add_child(mi_e)
	_onda16["mat_emissivo"] = mat_emissivo


## Animacao da onda 16 (so antes): aba da caixa da varanda
## balancando no vento e guia emissiva do patamar respirando.
## Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda16(_delta: float) -> void:
	if not era_antes or _onda16.is_empty():
		return
	var t: float = _tempo
	var aba := _onda16.get("anim_ref") as Node3D
	if aba != null and is_instance_valid(aba):
		aba.rotation.z = 0.45 + 0.17 * sin(t * 1.7 + 0.6) \
			+ 0.06 * sin(t * 4.3)
	var mat_e := _onda16.get("mat_emissivo") as StandardMaterial3D
	if mat_e != null:
		mat_e.emission_energy_multiplier = \
			0.3 + 0.045 * sin(t * 3.1 + 2.4)


## Passada de otimizacao da onda 16, DEPOIS da fusao da
## onda 14 (diagnostico da base no harness: 17 grupos de
## ArrayMesh identica com 32 instancias excedentes, 140 pecas
## minusculas visiveis com faixa >30 m — fio de 2 cm desenhado
## a 48 m — e vazios nomeados sem meta/grupo/referencia):
## 1) ArrayMesh duplicada (mesmas superficies, arrays iguais
##    confirmados, mesmo material de superficie) vira uma
##    instancia canonica: menos memoria, desenho identico.
## 2) Faixa angular de peca minuscula: tam < 0,30 m e faixa
##    > 36 m, sem emissivo/transparencia/sombra, faixa cai p/
##    tam*200 (clamp 18-36 m) com margem de 15% e fade SELF —
##    o limiar angular e o mesmo que a peca de 0,24 m ja tinha
##    a 48 m; abaixo disso e subpixel com fade, sem pop seco.
## 3) Node3D folha nomeado vazio (sem filho/script/grupo, so
##    meta rotulo ou nenhuma, sem referencia viva) podado —
##    pai cuja peca fundiu nas passadas anteriores.
## 4) extra_cull_margin nas malhas com shader de tecido
##    (deslocamento de vertice no vento nao pode sumir no
##    frustum por AABB justo).
## Fora: mesma exclusao das ondas 13-14 (referencia viva
## coletada recursivamente, personagem, inspecionavel, feixe).
func _fusao_onda16() -> void:
	var excluidos: Dictionary = {}
	var pilha: Array = [_roupas_varal, _pombos, _vento_itens,
		_copas, _efeitos_cena, _passaros, _trafego_rua,
		_portas_casa, _emissores_localizados, _casas_era,
		_janelas_era, _vizinhos, _aves_paradas, _papagaio,
		_anim500, _onda2, _onda3, _onda4, _onda5, _onda6,
		_onda7, _onda8, _onda9, _onda10, _onda11, _onda12,
		_onda13, _onda14, _onda16, _cachorro, itens,
		loot_sobrevivencia, _bandeira, _ventilador, porta,
		radio, _feixe_farol, _marley_no, escombros_spawn,
		escombros_marta, _probe_casa, _probe_mercado,
		_luz_casa, _luz_tv, _fogo_luz]
	while not pilha.is_empty():
		var valor_pilha: Variant = pilha.pop_back()
		if valor_pilha is Node:
			excluidos[valor_pilha] = true
		elif valor_pilha is Array:
			pilha.append_array(valor_pilha)
		elif valor_pilha is Dictionary:
			for sub_valor: Variant in \
					(valor_pilha as Dictionary).values():
				pilha.append(sub_valor)
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe") \
					or ancestral.is_in_group(
						"inspecionaveis_casa"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false

	# 1) Dedupe de ArrayMesh identica.
	var canonico_am: Dictionary = {}
	var mapa_am: Dictionary = {}
	var am_trocadas: int = 0
	var am_eliminadas: Dictionary = {}
	var am_vertices: int = 0
	for no_am: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_am := no_am as MeshInstance3D
		if mi_am.mesh == null or mi_am.skin != null \
				or not (mi_am.mesh is ArrayMesh) \
				or fora.call(mi_am):
			continue
		var am := mi_am.mesh as ArrayMesh
		if mapa_am.has(am):
			var destino_am: ArrayMesh = mapa_am[am]
			if destino_am != am:
				mi_am.mesh = destino_am
				am_trocadas += 1
				am_eliminadas[am] = true
			continue
		if not am.get_meta_list().is_empty() \
				or am.get_blend_shape_count() > 0:
			mapa_am[am] = am
			continue
		var chave_am: String = "%s|%s|%s|%d" % [str(am.get_aabb()),
			str(am.custom_aabb), str(am.lightmap_size_hint),
			am.shadow_mesh.get_instance_id()
				if am.shadow_mesh != null else 0]
		for si_am: int in am.get_surface_count():
			var mat_surf: Material = am.surface_get_material(si_am)
			chave_am += "|%d/%d/%d/%d" % [
				am.surface_get_primitive_type(si_am),
				am.surface_get_array_len(si_am),
				am.surface_get_format(si_am),
				mat_surf.get_instance_id()
					if mat_surf != null else 0]
		if canonico_am.has(chave_am):
			var canonica_am: ArrayMesh = canonico_am[chave_am]
			var iguais: bool = canonica_am.get_surface_count() \
				== am.get_surface_count()
			if iguais:
				for si_eq: int in am.get_surface_count():
					if canonica_am.surface_get_arrays(si_eq) \
							!= am.surface_get_arrays(si_eq):
						iguais = false
						break
			if iguais:
				mapa_am[am] = canonica_am
				mi_am.mesh = canonica_am
				am_trocadas += 1
				am_eliminadas[am] = true
				for si_v: int in am.get_surface_count():
					am_vertices += am.surface_get_array_len(si_v)
			else:
				mapa_am[am] = am
		else:
			canonico_am[chave_am] = am
			mapa_am[am] = am

	# 2) Faixa angular de peca minuscula + 4) margem do tecido.
	var faixa_ajustadas: int = 0
	var faixa_antes_soma: float = 0.0
	var faixa_depois_soma: float = 0.0
	var margem_tecido: int = 0
	for no_fx: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_fx := no_fx as MeshInstance3D
		if mi_fx.material_override is ShaderMaterial \
				and mi_fx.extra_cull_margin < 0.06:
			mi_fx.extra_cull_margin = 0.06
			margem_tecido += 1
		if mi_fx.mesh == null \
				or mi_fx.visibility_range_end <= 36.0 \
				or mi_fx.cast_shadow != \
					GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				or fora.call(mi_fx):
			continue
		var tam_fx: float = mi_fx.get_aabb().size.length() \
			* mi_fx.global_transform.basis.get_scale().length() \
			/ sqrt(3.0)
		if tam_fx >= 0.3:
			continue
		var mat_fx: Material = mi_fx.material_override
		if mat_fx == null and mi_fx.mesh.get_surface_count() > 0:
			mat_fx = mi_fx.get_surface_override_material(0)
		if mat_fx == null and mi_fx.mesh.get_surface_count() > 0:
			mat_fx = mi_fx.mesh.surface_get_material(0)
		var std_fx := mat_fx as StandardMaterial3D
		if std_fx != null and (std_fx.emission_enabled \
				or std_fx.transparency \
					!= BaseMaterial3D.TRANSPARENCY_DISABLED):
			continue
		if mat_fx is ShaderMaterial:
			continue
		var nova_faixa: float = clampf(tam_fx * 200.0, 18.0, 36.0)
		if nova_faixa >= mi_fx.visibility_range_end - 2.0:
			continue
		faixa_antes_soma += mi_fx.visibility_range_end
		mi_fx.visibility_range_end = nova_faixa
		mi_fx.visibility_range_end_margin = nova_faixa * 0.15
		mi_fx.visibility_range_fade_mode = \
			GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		faixa_depois_soma += nova_faixa
		faixa_ajustadas += 1

	# 3) Poda de Node3D folha nomeado vazio sem referencia.
	var vazios_podados: int = 0
	var candidatos_vazio: Array = []
	for no_vz: Node in find_children("*", "Node3D", true, false):
		# fora() protege peca de personagem/vizinho (Olho/Boca
		# vazios apos fusao do rosto), ave/pombo e inspecionavel;
		# nome guardado protege raiz procurada por nome.
		if no_vz.get_class() != "Node3D" \
				or no_vz.get_child_count() > 0 \
				or no_vz.get_script() != null \
				or excluidos.has(no_vz) \
				or fora.call(no_vz) \
				or String(no_vz.name) in ["ProbeCasa",
					"ProbeMercado", "EscombrosSpawn",
					"EscombrosMarta", "Orelhao"] \
				or not no_vz.get_groups().is_empty() \
				or String(no_vz.name).begins_with("@"):
			continue
		var metas_vz: Array = no_vz.get_meta_list()
		if not metas_vz.is_empty() and metas_vz != [&"rotulo"]:
			continue
		candidatos_vazio.append(no_vz)
	for no_poda: Node in candidatos_vazio:
		if is_instance_valid(no_poda) \
				and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.free()
			vazios_podados += 1

	_onda16["dedupe_arraymesh_trocadas"] = am_trocadas
	_onda16["dedupe_arraymesh_eliminadas"] = am_eliminadas.size()
	_onda16["dedupe_arraymesh_vertices"] = am_vertices
	_onda16["faixa_menoscula_ajustadas"] = faixa_ajustadas
	_onda16["faixa_menoscula_antes_media"] = faixa_antes_soma \
		/ maxf(1.0, float(faixa_ajustadas))
	_onda16["faixa_menoscula_depois_media"] = faixa_depois_soma \
		/ maxf(1.0, float(faixa_ajustadas))
	_onda16["margem_tecido"] = margem_tecido
	_onda16["vazios_nomeados_podados"] = vazios_podados

## Onda 17 casa (24h): polimento visual / otimizacao / espaco.
## Espaco: a casa ganha leitura de circulacao e respiro sem
## poluir rota — passadeira definindo o caminho sala->hall,
## espelho alto no hall da escada (amplia o vao estreito),
## quadros subindo a parede leste da escada, runner na mesa
## posta, pedras no caminho porta->portao do quintal e
## sapateira organizada na varanda oeste; placa de boas-vindas
## balancando junto a porta. Tudo flat/fundido por era, zero
## luz nova, nenhum asset novo, 1 colisao nova fora das rotas.
## Otimizacao em _fusao_onda17 (depois da onda 16), so o que o
## diagnostico da base mediu: dedupe pos-onda16 (props novos
## surgiram depois da passada da onda 14), merge de MultiMesh
## de mesma assinatura com centros proximos (<8 m — os grupos
## distantes ficam separados de proposito, cull por celula),
## poda de vazio folha so-grupo-era nao referenciado (rosto de
## vizinho/animado fora) e alcance dos plafons de cozinha/
## quarto apertado p/ a luz morar no comodo (energia +9%
## compensa o miolo; volume de influencia -31%). Roteiro e
## ancoras intactos; continuam exatamente 10 inspecionaveis.
var _onda17: Dictionary = {}


func _casa_rua_24h_onda17() -> void:
	var a := C.Malha.new()  # só-antes
	var d := C.Malha.new()  # só-depois
	var colisoes: int = 0
	var empurroes: Array = []

	# ---------- SALA: passadeira da circulacao ------------------
	# Define o caminho sala->vao do hall (z=-10,35) sem mover
	# movel nenhum: faixa de tecido com borda e listras, rente
	# ao piso (topo 0,085 m, sem colisao, step livre).
	a.caixa(Vector3(2.3, 0.072, -10.35), Vector3(4.2, 0.025, 0.95),
		Color(0.54, 0.44, 0.5))
	a.caixa(Vector3(2.3, 0.086, -10.35), Vector3(4.0, 0.004, 0.78),
		Color(0.62, 0.52, 0.56))
	for i_listra: int in 7:
		a.caixa(Vector3(0.55 + float(i_listra) * 0.58, 0.089, -10.35),
			Vector3(0.07, 0.003, 0.78), Color(0.76, 0.64, 0.48))
	# Depois: passadeira torta e empoeirada, ponta enrolada.
	d.caixa(Vector3(2.2, 0.07, -10.3), Vector3(4.0, 0.02, 0.9),
		Color(0.42, 0.38, 0.38), Basis(Vector3.UP, 0.05))
	d.cilindro(Vector3(4.15, 0.12, -10.25), 0.07, 0.07, 0.85,
		Color(0.4, 0.36, 0.36), 10, Basis(Vector3.RIGHT, PI * 0.5))

	# ---------- HALL: espelho alto na parede oeste --------------
	# Vao estreito da ala (x4,65..6,35): espelho rente a parede
	# oeste amplia o hall e devolve o azul da janela leste.
	# Vidro emissivo leve com faixa diagonal de reflexo.
	a.caixa(Vector3(4.68, 1.55, -9.35), Vector3(0.05, 1.7, 0.72),
		Color(0.42, 0.3, 0.2))
	a.caixa(Vector3(4.7, 1.55, -9.35), Vector3(0.03, 1.58, 0.6),
		Color(0.36, 0.46, 0.56))
	a.caixa(Vector3(4.72, 1.62, -9.35), Vector3(0.012, 1.15, 0.07),
		Color(0.5, 0.6, 0.7), Basis(Vector3.RIGHT, 0.45))
	a.caixa(Vector3(4.72, 1.3, -9.18), Vector3(0.012, 0.7, 0.035),
		Color(0.46, 0.56, 0.66), Basis(Vector3.RIGHT, 0.45))
	# Depois: espelho rachado, moldura torta.
	d.caixa(Vector3(4.68, 1.5, -9.35), Vector3(0.05, 1.7, 0.72),
		Color(0.36, 0.28, 0.22), Basis(Vector3.RIGHT, 0.06))
	d.caixa(Vector3(4.7, 1.5, -9.35), Vector3(0.03, 1.58, 0.6),
		Color(0.34, 0.38, 0.4), Basis(Vector3.RIGHT, 0.06))
	for i_rach: int in 4:
		d.viga(Vector3(4.73, 1.85 - float(i_rach) * 0.22, -9.5),
			Vector3(4.73, 1.6 - float(i_rach) * 0.18, -9.18),
			0.005, Color(0.75, 0.78, 0.8), 4)

	# ---------- ESCADA: quadros subindo a parede leste ----------
	# Acompanham os lances (parede x=6,35, rente, fora da rota
	# de 1,30 m): foto de familia generica + passe-partout.
	for dados_quadro: Array in [
			[Vector3(6.32, 2.05, -8.7), Color(0.62, 0.5, 0.38)],
			[Vector3(6.32, 3.65, -12.7), Color(0.42, 0.52, 0.58)]]:
		var pos_q: Vector3 = dados_quadro[0]
		a.caixa(pos_q, Vector3(0.04, 0.58, 0.45),
			Color(0.4, 0.29, 0.19))
		a.caixa(pos_q + Vector3(-0.025, 0, 0), Vector3(0.012, 0.5, 0.37),
			Color(0.9, 0.88, 0.82))
		a.caixa(pos_q + Vector3(-0.032, 0, 0), Vector3(0.012, 0.4, 0.29),
			dados_quadro[1])
	# Depois: um torto na parede, um caido encostado no hall.
	d.caixa(Vector3(6.32, 2.0, -8.7), Vector3(0.04, 0.58, 0.45),
		Color(0.36, 0.28, 0.2), Basis(Vector3.RIGHT, 0.14))
	d.caixa(Vector3(4.74, 0.32, -9.3), Vector3(0.04, 0.58, 0.45),
		Color(0.38, 0.3, 0.22), Basis(Vector3.BACK, -0.18))

	# ---------- MESA: runner com pontas caidas ------------------
	# Tampo medido ~0,75 m (pratos a 0,77): runner rente sob a
	# mesa posta, pontas penduradas e franja nas extremidades.
	a.caixa(Vector3(3.1, 0.756, -13.4), Vector3(2.3, 0.012, 0.44),
		Color(0.68, 0.58, 0.44))
	a.caixa(Vector3(3.1, 0.764, -13.4), Vector3(2.3, 0.004, 0.3),
		Color(0.6, 0.34, 0.3))
	for lado_runner: float in [-1.0, 1.0]:
		a.caixa(Vector3(3.1 + lado_runner * 1.16, 0.59, -13.4),
			Vector3(0.012, 0.34, 0.44), Color(0.64, 0.54, 0.41))
		for i_franja_r: int in 5:
			a.viga(Vector3(3.1 + lado_runner * 1.16, 0.42,
					-13.56 + float(i_franja_r) * 0.08),
				Vector3(3.1 + lado_runner * 1.16, 0.35,
					-13.56 + float(i_franja_r) * 0.08),
				0.005, Color(0.74, 0.64, 0.5), 4)
	# Depois: runner no chao da cozinha, amassado.
	d.caixa(Vector3(2.6, 0.09, -12.7), Vector3(1.4, 0.04, 0.44),
		Color(0.5, 0.44, 0.38), Basis(Vector3.UP, 0.6))

	# ---------- QUINTAL: pedras porta->portao -------------------
	# Caminho de pedras achatadas da porta da frente (x-1,08)
	# ao portao (x0,15): leitura de entrada, step livre.
	var pedras: int = 0
	for i_pedra: int in 5:
		var t_pedra: float = float(i_pedra) / 4.0
		var pos_pedra := Vector3(
			lerpf(-0.85, 0.05, t_pedra)
				+ (0.12 if i_pedra % 2 == 0 else -0.12),
			0.028, lerpf(-6.3, -3.55, t_pedra))
		a.cilindro(pos_pedra, 0.34, 0.37, 0.055,
			Color(0.62, 0.6, 0.56).darkened(0.04 * float(i_pedra % 3)),
			12)
		pedras += 1
	# Depois: duas pedras deslocadas e uma rachada.
	d.cilindro(Vector3(-0.6, 0.05, -5.6), 0.34, 0.37, 0.055,
		Color(0.52, 0.5, 0.47), 12, Basis(Vector3.RIGHT, 0.16))
	d.caixa(Vector3(0.25, 0.05, -4.1), Vector3(0.5, 0.06, 0.42),
		Color(0.5, 0.48, 0.45), Basis(Vector3.UP, 0.5))
	_onda17["pedras_quintal"] = pedras

	# ---------- VARANDA OESTE: sapateira organizada -------------
	# Contra a parede da frente (x-5,35, longe da porta): corpo
	# com prateleira e pares de sapato alinhados. Colisao +
	# empurrao no QA; depois, tombada.
	a.caixa(Vector3(-5.35, 0.28, -6.62), Vector3(1.0, 0.5, 0.34),
		Color(0.5, 0.37, 0.25))
	a.caixa(Vector3(-5.35, 0.54, -6.62), Vector3(1.04, 0.04, 0.38),
		Color(0.56, 0.42, 0.29))
	a.caixa(Vector3(-5.35, 0.3, -6.44), Vector3(0.92, 0.03, 0.03),
		Color(0.44, 0.32, 0.21))
	var cores_sapato: Array = [Color(0.3, 0.24, 0.2),
		Color(0.55, 0.3, 0.26), Color(0.28, 0.34, 0.44)]
	for i_par: int in 3:
		for lado_sap: float in [-1.0, 1.0]:
			a.caixa(Vector3(-5.68 + float(i_par) * 0.33
					+ lado_sap * 0.055, 0.6, -6.62),
				Vector3(0.09, 0.08, 0.26), cores_sapato[i_par])
			a.caixa(Vector3(-5.68 + float(i_par) * 0.33
					+ lado_sap * 0.055, 0.12, -6.58),
				Vector3(0.09, 0.08, 0.26),
				(cores_sapato[i_par] as Color).darkened(0.15))
	_colisao_antes("ColisaoSapateiraVaranda",
		Vector3(-5.35, 0.32, -6.62), Vector3(1.04, 0.64, 0.38))
	colisoes += 1
	empurroes.append(["sapateira_varanda", Vector3(-5.35, 0.2, -5.85),
		Vector2(0, -1), "z", -6.3, 1])
	d.caixa(Vector3(-5.3, 0.2, -6.45), Vector3(1.0, 0.4, 0.34),
		Color(0.44, 0.35, 0.27), Basis(Vector3.UP, 0.35)
		* Basis(Vector3.RIGHT, 0.3))

	# ---------- PORTA: placa de boas-vindas animada -------------
	# Pendurada junto a porta da frente, balanca no vento da
	# noite (anim_ref). Prop em 1 malha local, nao funde.
	var placa := Node3D.new()
	placa.name = "PlacaBoasVindas"
	placa.position = Vector3(-0.28, 1.78, -6.8)
	placa.set_meta("nao_fundir", true)
	placa.set_meta("otim_isento", true)
	_antes(placa)
	add_child(placa)
	var malha_placa := C.Malha.new()
	malha_placa.viga(Vector3(0, 0, 0), Vector3(-0.16, -0.16, 0),
		0.006, Color(0.6, 0.52, 0.4), 5)
	malha_placa.viga(Vector3(0, 0, 0), Vector3(0.16, -0.16, 0),
		0.006, Color(0.6, 0.52, 0.4), 5)
	malha_placa.caixa(Vector3(0, -0.3, 0), Vector3(0.44, 0.27, 0.03),
		Color(0.58, 0.42, 0.28))
	malha_placa.caixa(Vector3(0, -0.3, 0.018), Vector3(0.38, 0.21, 0.006),
		Color(0.85, 0.78, 0.64))
	malha_placa.caixa(Vector3(0, -0.26, 0.024), Vector3(0.26, 0.035, 0.004),
		Color(0.45, 0.3, 0.22))
	malha_placa.caixa(Vector3(0, -0.35, 0.024), Vector3(0.18, 0.03, 0.004),
		Color(0.5, 0.36, 0.26))
	var mi_placa: MeshInstance3D = malha_placa.fechar("PlacaMalha",
		C.material_vertice("generico", 0.85), false)
	mi_placa.set_meta("nao_fundir", true)
	mi_placa.set_meta("otim_isento", true)
	mi_placa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_placa.visibility_range_end = 36.0
	mi_placa.visibility_range_end_margin = 3.2
	placa.add_child(mi_placa)
	_onda17["placa_porta"] = placa
	_onda17["anim_ref"] = placa
	# Depois: placa caida na varanda.
	d.caixa(Vector3(-0.35, 0.09, -6.45), Vector3(0.44, 0.04, 0.27),
		Color(0.5, 0.4, 0.3), Basis(Vector3.UP, 0.7))

	_onda17["colisoes_novas"] = colisoes
	_onda17["empurroes"] = empurroes
	_onda17["luzes_novas"] = 0

	# Fecha as malhas por era (1 draw por era),
	# mesma faixa das ondas 14-16, sem sombra projetada.
	var mat_vida: Material = C.material_vertice("generico", 0.85)
	var raiz_a := Node3D.new()
	raiz_a.name = "CasaOnda17AntesRaiz"
	_antes(raiz_a)
	add_child(raiz_a)
	var mi_a: MeshInstance3D = a.fechar("CasaOnda17Antes",
		mat_vida, false)
	mi_a.set_meta("otim_isento", true)
	mi_a.set_meta("nao_fundir", true)
	mi_a.visibility_range_end = 36.0
	mi_a.visibility_range_end_margin = 3.2
	raiz_a.add_child(mi_a)
	var raiz_d := Node3D.new()
	raiz_d.name = "CasaOnda17DepoisRaiz"
	_depois(raiz_d)
	add_child(raiz_d)
	var mi_d: MeshInstance3D = d.fechar("CasaOnda17Depois",
		mat_vida, false)
	mi_d.set_meta("otim_isento", true)
	mi_d.set_meta("nao_fundir", true)
	mi_d.visibility_range_end = 36.0
	mi_d.visibility_range_end_margin = 3.2
	raiz_d.add_child(mi_d)


## Animacao da onda 17 (so antes): placa da porta balancando
## no vento. Tempo absoluto: alternar quadro nao deriva.
func _atualizar_onda17(_delta: float) -> void:
	if not era_antes or _onda17.is_empty():
		return
	var placa := _onda17.get("anim_ref") as Node3D
	if placa != null and is_instance_valid(placa):
		placa.rotation.z = 0.07 * sin(_tempo * 1.9 + 1.2) \
			+ 0.025 * sin(_tempo * 4.7)
		placa.rotation.x = 0.03 * sin(_tempo * 1.3 + 0.4)


## Passada de otimizacao da onda 17, DEPOIS da onda 16. O
## diagnostico da base mediu: material de superficie dentro
## de ArrayMesh sem duplicado, transparencia ociosa zero,
## faixa/sombra de peca interior ja apertadas — o que sobrou
## de verdade foi (1) duplicado surgido depois da passada da
## onda 14 (props/almofadas/colisoes da onda 16), (2)
## MultiMesh de mesma assinatura com centros proximos na
## sacada/canteiro (os grupos distantes sao celula de cull de
## proposito e ficam), (3) vazio folha so-grupo-era sem
## referencia (rosto de vizinho e animado protegidos pelo
## fora()/excluidos) e (4) plafon de cozinha/quarto com
## alcance vazando p/ o comodo vizinho. Exclusoes iguais as
## das ondas 13-16, agora incluindo _onda17.
func _fusao_onda17() -> void:
	var excluidos: Dictionary = {}
	var mats_referenciados: Dictionary = {}
	var pilha: Array = [_roupas_varal, _pombos, _vento_itens,
		_copas, _efeitos_cena, _passaros, _trafego_rua,
		_portas_casa, _emissores_localizados, _casas_era,
		_janelas_era, _vizinhos, _aves_paradas, _papagaio,
		_anim500, _onda2, _onda3, _onda4, _onda5, _onda6,
		_onda7, _onda8, _onda9, _onda10, _onda11, _onda12,
		_onda13, _onda14, _onda16, _onda17, _cachorro, itens,
		loot_sobrevivencia,
		_bandeira, _ventilador, porta, radio, _feixe_farol,
		_marley_no, _agua_mat, _janela_tv_mat, _janela_vela_mat,
		_mat_fundido, _mat_cc0_cache, escombros_spawn,
		escombros_marta, _probe_casa, _probe_mercado,
		_luz_casa, _luz_tv, _fogo_luz]
	while not pilha.is_empty():
		var valor_pilha: Variant = pilha.pop_back()
		if valor_pilha is Node:
			excluidos[valor_pilha] = true
		elif valor_pilha is Material:
			mats_referenciados[valor_pilha] = true
		elif valor_pilha is Array:
			pilha.append_array(valor_pilha)
		elif valor_pilha is Dictionary:
			for sub_valor: Variant in \
					(valor_pilha as Dictionary).values():
				pilha.append(sub_valor)
	var fora := func(no: Node) -> bool:
		var ancestral: Node = no
		while ancestral != null and ancestral != self:
			if excluidos.has(ancestral) \
					or ancestral.is_in_group("personagem") \
					or ancestral.is_in_group("visual_feixe") \
					or ancestral.is_in_group(
						"inspecionaveis_casa"):
				return true
			var script: Script = ancestral.get_script() as Script
			if script != null and (script.resource_path.ends_with(
					"personagem.gd") or script.resource_path.ends_with(
					"corpo_humano.gd") or script.resource_path.ends_with(
					"corpo_mint.gd")):
				return true
			ancestral = ancestral.get_parent()
		return false
	# Chave de identidade de recurso (mesma da onda 14).
	var chave_recurso := func(recurso: Resource) -> String:
		if recurso == null or not recurso.get_meta_list().is_empty():
			return ""
		var chave: String = recurso.get_class()
		for prop: Dictionary in recurso.get_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_STORAGE == 0:
				continue
			var nome_prop: String = String(prop["name"])
			if nome_prop in ["resource_name", "resource_path",
					"resource_local_to_scene",
					"resource_scene_unique_id"]:
				continue
			var valor: Variant = recurso.get(nome_prop)
			if valor is Resource:
				chave += "|" + nome_prop + "@" \
					+ str((valor as Resource).get_instance_id())
			elif valor is Object:
				return ""
			else:
				chave += "|" + nome_prop + "=" + var_to_str(valor)
		return chave

	# 1a) Dedupe de material duplicado (override + superficie).
	var canonico_mat: Dictionary = {}
	var mapa_mat: Dictionary = {}
	var mats_trocados: int = 0
	var mats_eliminados: Dictionary = {}
	for no_mat: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_mat := no_mat as MeshInstance3D
		if fora.call(mi_mat):
			continue
		var candidatos: Array = []
		if mi_mat.material_override != null:
			candidatos.append([-1, mi_mat.material_override])
		for si_mat: int in mi_mat.get_surface_override_material_count():
			var so_mat: Material = \
				mi_mat.get_surface_override_material(si_mat)
			if so_mat != null:
				candidatos.append([si_mat, so_mat])
		for cand: Array in candidatos:
			var mat_cand := cand[1] as Material
			if not (mat_cand is StandardMaterial3D) \
					or mats_referenciados.has(mat_cand):
				continue
			if mapa_mat.has(mat_cand):
				var destino: Material = mapa_mat[mat_cand]
				if destino != mat_cand:
					if int(cand[0]) < 0:
						mi_mat.material_override = destino
					else:
						mi_mat.set_surface_override_material(
							int(cand[0]), destino)
					mats_trocados += 1
					mats_eliminados[mat_cand] = true
				continue
			var chave_mat: String = chave_recurso.call(mat_cand)
			if chave_mat == "":
				mapa_mat[mat_cand] = mat_cand
				continue
			if canonico_mat.has(chave_mat):
				var canonico: Material = canonico_mat[chave_mat]
				mapa_mat[mat_cand] = canonico
				if int(cand[0]) < 0:
					mi_mat.material_override = canonico
				else:
					mi_mat.set_surface_override_material(
						int(cand[0]), canonico)
				mats_trocados += 1
				mats_eliminados[mat_cand] = true
			else:
				canonico_mat[chave_mat] = mat_cand
				mapa_mat[mat_cand] = mat_cand

	# 1b) Dedupe de malha primitiva duplicada.
	var canonico_malha: Dictionary = {}
	var mapa_malha: Dictionary = {}
	var malhas_trocadas: int = 0
	var malhas_eliminadas: Dictionary = {}
	for no_malha: Node in find_children("*", "MeshInstance3D",
			true, false):
		var mi_malha := no_malha as MeshInstance3D
		if mi_malha.mesh == null or mi_malha.skin != null \
				or not (mi_malha.mesh is PrimitiveMesh) \
				or fora.call(mi_malha):
			continue
		var malha_cand: Mesh = mi_malha.mesh
		if mapa_malha.has(malha_cand):
			var destino_malha: Mesh = mapa_malha[malha_cand]
			if destino_malha != malha_cand:
				mi_malha.mesh = destino_malha
				malhas_trocadas += 1
				malhas_eliminadas[malha_cand] = true
			continue
		var chave_malha: String = chave_recurso.call(malha_cand)
		if chave_malha == "":
			mapa_malha[malha_cand] = malha_cand
			continue
		if canonico_malha.has(chave_malha):
			var canonica: Mesh = canonico_malha[chave_malha]
			mapa_malha[malha_cand] = canonica
			mi_malha.mesh = canonica
			malhas_trocadas += 1
			malhas_eliminadas[malha_cand] = true
		else:
			canonico_malha[chave_malha] = malha_cand
			mapa_malha[malha_cand] = malha_cand

	# 1c) Dedupe de forma de colisao duplicada.
	var canonico_forma: Dictionary = {}
	var mapa_forma: Dictionary = {}
	var formas_trocadas: int = 0
	var formas_eliminadas: Dictionary = {}
	for no_forma: Node in find_children("*", "CollisionShape3D",
			true, false):
		var cs_forma := no_forma as CollisionShape3D
		if cs_forma.shape == null or fora.call(cs_forma):
			continue
		var forma_cand: Shape3D = cs_forma.shape
		if mapa_forma.has(forma_cand):
			var destino_forma: Shape3D = mapa_forma[forma_cand]
			if destino_forma != forma_cand:
				cs_forma.shape = destino_forma
				formas_trocadas += 1
				formas_eliminadas[forma_cand] = true
			continue
		var chave_forma: String = chave_recurso.call(forma_cand)
		if chave_forma == "":
			mapa_forma[forma_cand] = forma_cand
			continue
		if canonico_forma.has(chave_forma):
			var canonica_forma: Shape3D = canonico_forma[chave_forma]
			mapa_forma[forma_cand] = canonica_forma
			cs_forma.shape = canonica_forma
			formas_trocadas += 1
			formas_eliminadas[forma_cand] = true
		else:
			canonico_forma[chave_forma] = forma_cand
			mapa_forma[forma_cand] = forma_cand

	# 2) Merge de MultiMesh de mesma assinatura e centros
	# proximos (<8 m): mesmo desenho, menos draws/nos, AABB
	# continua local (sacada/canteiro). Grupo distante fica.
	var grupos_mm: Dictionary = {}
	for no_mm: Node in find_children("*", "MultiMeshInstance3D",
			true, false):
		var mmi := no_mm as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null \
				or mmi.multimesh.transform_format \
					!= MultiMesh.TRANSFORM_3D \
				or fora.call(mmi):
			continue
		var era_mm: int = -1
		var anc_mm: Node = mmi
		while anc_mm != null and anc_mm != self:
			if anc_mm.is_in_group("era_antes"):
				era_mm = 1
			elif anc_mm.is_in_group("era_depois") \
					or _rotulo(anc_mm) in NOMES_DESTRUICAO:
				era_mm = 0
			anc_mm = anc_mm.get_parent()
		var chave_mm: String = "%d|%d|%d|%.2f|%.2f|%d|%d|%d|%d|%d" % [
			era_mm, mmi.multimesh.mesh.get_instance_id(),
			mmi.material_override.get_instance_id() \
				if mmi.material_override != null else 0,
			mmi.visibility_range_end,
			mmi.visibility_range_end_margin,
			mmi.visibility_range_fade_mode, mmi.cast_shadow,
			mmi.gi_mode, mmi.layers,
			1 if mmi.multimesh.use_colors else 0]
		if not grupos_mm.has(chave_mm):
			grupos_mm[chave_mm] = []
		(grupos_mm[chave_mm] as Array).append(mmi)
	var mm_fundidos: int = 0
	var mm_grupos_fundidos: int = 0
	var mm_instancias: int = 0
	for chave_g: String in grupos_mm.keys():
		var lista_mm: Array = grupos_mm[chave_g]
		if lista_mm.size() < 2:
			continue
		# Agrupa por proximidade de centro (greedy <8 m).
		var restantes: Array = lista_mm.duplicate()
		while restantes.size() > 1:
			var semente: MultiMeshInstance3D = restantes.pop_back()
			var cluster: Array = [semente]
			var i_rest: int = restantes.size() - 1
			while i_rest >= 0:
				var outro: MultiMeshInstance3D = restantes[i_rest]
				if outro.global_position.distance_to(
						semente.global_position) < 8.0:
					cluster.append(outro)
					restantes.remove_at(i_rest)
				i_rest -= 1
			if cluster.size() < 2:
				continue
			# Destino: o de mais instancias.
			var destino_mm: MultiMeshInstance3D = cluster[0]
			for mmi_c: MultiMeshInstance3D in cluster:
				if mmi_c.multimesh.instance_count \
						> destino_mm.multimesh.instance_count:
					destino_mm = mmi_c
			var total_inst: int = 0
			for mmi_t: MultiMeshInstance3D in cluster:
				total_inst += mmi_t.multimesh.instance_count
			var novo_mm := MultiMesh.new()
			novo_mm.transform_format = MultiMesh.TRANSFORM_3D
			novo_mm.use_colors = destino_mm.multimesh.use_colors
			novo_mm.mesh = destino_mm.multimesh.mesh
			novo_mm.instance_count = total_inst
			var inv_destino: Transform3D = \
				destino_mm.global_transform.affine_inverse()
			var idx_inst: int = 0
			var aabb_mm := AABB()
			var primeiro_aabb: bool = true
			for mmi_f: MultiMeshInstance3D in cluster:
				for i_inst: int in mmi_f.multimesh.instance_count:
					var tr_inst: Transform3D = inv_destino \
						* mmi_f.global_transform \
						* mmi_f.multimesh.get_instance_transform(
							i_inst)
					novo_mm.set_instance_transform(idx_inst, tr_inst)
					if novo_mm.use_colors:
						novo_mm.set_instance_color(idx_inst,
							mmi_f.multimesh.get_instance_color(i_inst))
					if primeiro_aabb:
						aabb_mm = AABB(tr_inst.origin, Vector3.ZERO)
						primeiro_aabb = false
					else:
						aabb_mm = aabb_mm.expand(tr_inst.origin)
					idx_inst += 1
			novo_mm.custom_aabb = aabb_mm.grow(
				novo_mm.mesh.get_aabb().size.length() * 0.5 + 0.1)
			destino_mm.multimesh = novo_mm
			for mmi_r: MultiMeshInstance3D in cluster:
				if mmi_r != destino_mm:
					mmi_r.get_parent().remove_child(mmi_r)
					mmi_r.free()
					mm_fundidos += 1
			mm_grupos_fundidos += 1
			mm_instancias += total_inst

	# 3) Poda de vazio folha so-grupo-era sem referencia.
	var vazios_podados: int = 0
	var candidatos_vazio: Array = []
	for no_vz: Node in find_children("*", "Node3D", true, false):
		if no_vz.get_class() != "Node3D" \
				or no_vz.get_child_count() > 0 \
				or no_vz.get_script() != null \
				or excluidos.has(no_vz) \
				or fora.call(no_vz) \
				or String(no_vz.name) in ["ProbeCasa",
					"ProbeMercado", "EscombrosSpawn",
					"EscombrosMarta", "Orelhao"] \
				or not no_vz.get_meta_list().is_empty():
			continue
		var so_era: bool = true
		for grupo_vz: StringName in no_vz.get_groups():
			if String(grupo_vz) not in ["era_antes", "era_depois"]:
				so_era = false
				break
		if so_era:
			candidatos_vazio.append(no_vz)
	for no_poda: Node in candidatos_vazio:
		if is_instance_valid(no_poda) \
				and no_poda.get_parent() != null:
			no_poda.get_parent().remove_child(no_poda)
			no_poda.free()
			vazios_podados += 1

	# 4) Plafon de cozinha/quarto: alcance 5,2 -> 4,6 m com
	# energia +9% (miolo do comodo igual, vazamento p/ o
	# vizinho menor, volume de influencia -31%). Plafon da
	# sala (sombra) e praticos fracos/azuis ficam como estao.
	var plafons_ajustados: int = 0
	for no_luz: Node in find_children("*", "OmniLight3D",
			true, false):
		var omni := no_luz as OmniLight3D
		var pos_luz: Vector3 = omni.global_position
		if omni.shadow_enabled \
				or omni.omni_range < 5.19 or omni.omni_range > 5.21 \
				or omni.light_energy < 0.9 \
				or pos_luz.x < -6.5 or pos_luz.x > 4.5 \
				or pos_luz.z < -15.0 or pos_luz.z > -7.0 \
				or pos_luz.y < 2.0 or pos_luz.y > 3.0:
			continue
		omni.omni_range = 4.6
		omni.light_energy *= 1.09
		plafons_ajustados += 1
	# Respiro central da casa: alcance 9 -> 7 m (nao vaza p/
	# a rua; energia segue a de aplicar_era).
	var respiro_ajustado: int = 0
	if _luz_casa != null and _luz_casa.omni_range > 7.0:
		_luz_casa.omni_range = 7.0
		respiro_ajustado = 1

	_onda17["dedupe_materiais_trocados"] = mats_trocados
	_onda17["dedupe_materiais_eliminados"] = mats_eliminados.size()
	_onda17["dedupe_malhas_trocadas"] = malhas_trocadas
	_onda17["dedupe_malhas_eliminadas"] = malhas_eliminadas.size()
	_onda17["dedupe_formas_trocadas"] = formas_trocadas
	_onda17["dedupe_formas_eliminadas"] = formas_eliminadas.size()
	_onda17["multimesh_fundidos"] = mm_fundidos
	_onda17["multimesh_grupos"] = mm_grupos_fundidos
	_onda17["multimesh_instancias"] = mm_instancias
	_onda17["vazios_era_podados"] = vazios_podados
	_onda17["plafons_ajustados"] = plafons_ajustados
	_onda17["respiro_ajustado"] = respiro_ajustado
