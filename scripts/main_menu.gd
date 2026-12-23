extends Node3D
## Menu vivo e limpo: Praça Tenente Domingues Fontes ao entardecer, com o
## farol destruído da Farolândia no centro da rotatória, blocos de 4
## pavimentos (tipo Conjunto Augusto Franco) e silhuetas urbanas atrás,
## luminárias acesas/piscando, árvores balançando, folhas/papéis/poeira no
## vento, pássaros, fumaça distante, nuvens andando e o feixe do farol
## varrendo a praça com volumetria (shader fresnel + poeira dentro do cone).
## Texturas 100% procedurais em código (albedo/normal/roughness por ruído
## seamless, sem asset binário), com cache em user://: a primeira abertura
## gera e salva (zstd, nome = hash dos parâmetros + versão); as seguintes
## só carregam — sem o congelamento de gerar ~118 texturas toda vez. Só título +
## "Continuar" (só com checkpoint válido) / "Novo jogo" / "Opções"
## (painel rolável 600×660 construído só ao abrir: sensibilidade, volume,
## dificuldade e qualidade com descrição do efeito real, legenda
## tamanho/fundo com prévia e vibração — tudo persistido via Config;
## novo jogo com progresso pede confirmação antes de apagar) e violino
## melancólico sintetizado + vento
## com rajadas + grilos baixinhos. Enquanto o jogador está no menu,
## os templates CC0 do gameplay pré-aquecem escalonados (1 passo a
## cada 0,32s após 0,9s; Frente AT) e sair mostra "Carregando…" por
## pelo menos 1 frame desenhado antes do build síncrono do gameplay.
## Desempenho iPhone 13: MultiMesh para
## janelas/grama/detalhes, grupos de qualidade (particulas/vegetacao_densa/
## decor_distante/sol/ambiente) respeitando Baixa/Média/Alta/Automática.
## Sombra por qualidade é do próprio menu (Frente BZ, sem instanciar a
## otimização do gameplay): Baixa sem passe de sombra, Média com sol
## curto/atlas menor/spot do farol sem sombra e detalhe fora do passe,
## Alta como sempre foi. Ver _aplicar_sombra_menu.

const C := preload("res://scripts/construtor.gd")
const Visual := preload("res://scripts/visual.gd")
const Audio := preload("res://scripts/audio_sintetico.gd")
const Salvamento := preload("res://scripts/core/salvamento.gd")

## Checkpoint da campanha — MESMO caminho/versão do gameplay.gd
## (CAMINHO_SAVE/VERSAO_SAVE): se um mudar, o outro muda junto, senão o
## menu oferece "Continuar" pra um save que o gameplay não retoma.
const CAMINHO_SAVE: String = "user://progresso.json"
const VERSAO_SAVE: int = 1

## Cache de texturas procedurais em disco. Subir a versão (ou mudar qualquer
## parâmetro de geração, que entra no hash do nome) invalida o cache antigo;
## diretórios de versões anteriores são apagados na primeira utilização.
const CACHE_TEX_VERSAO: int = 1
const CACHE_TEX_DIR: String = "user://cinzas_menu_tex_v1"
const CACHE_TEX_MAGIC: int = 0x31545A43  # "CZT1"
var _cache_disco_pronto: bool = false

## Centro da praça/rotatória (base do farol).
const PF := Vector3(5.0, 0.0, -13.0)
const CAM_BASE := Vector3(-9.2, 6.5, 16.6)
const CAM_ALVO := Vector3(7.6, 6.1, -12.0)

var _rng := RandomNumberGenerator.new()
var _tempo: float = 0.0
var _rajada: float = 0.5

var _camera: Camera3D
var _env: Environment
var _ceu_mat: ProceduralSkyMaterial
var _sol: DirectionalLight3D
var _frio: DirectionalLight3D
var _feixe: Node3D
var _spot_farol: SpotLight3D
var _brilho_farol: OmniLight3D
var _cones_feixe: Array = []  # [{mat: ShaderMaterial, base: float}]
var _lampada_farol_mat: StandardMaterial3D
var _glow_farol_mat: StandardMaterial3D

## Sombra do menu por qualidade (Frente BZ). Achado da BP: o menu não
## instancia a otimização do gameplay, então na Média ele pagava o
## mesmo passe de sombra da Alta (148 draws estimados) — distância/
## atlas do Config sozinhos não tiram caster nenhum do passe com a
## câmera fixa. Aqui é a versão leve e local disso, sem otimização
## inteira: catálogo de casters montado 1× no _ready (base já com
## _desligar_sombras_distantes aplicado) e reaplicação só na troca de
## qualidade — nada por frame, nenhuma alocação fora da troca.
## - Baixa: nenhum passe de sombra (sol e spot do farol desligados;
##   casters voltam à base, sem passe não custam nada).
## - Média: sol ligado e curto (a câmera é fixa e a praça/farol estão
##   a ~15–48m dela; o fundo já não projetava), atlas 1024, spot do
##   farol sem sombra (cone/pool intactos) e fora do passe o detalhe
##   (<1,4m, mesmo corte da Média na otimização), o médio distante
##   (1,4–2,6m a >38m da câmera base), partícula/Label3D e material
##   com alpha de verdade. Alpha-scissor (folhagem) continua
##   projetando: copa de árvore é a sombra que se vê na praça.
## - Alta: exatamente como hoje — base restaurada, distância/atlas
##   do Config (70m/2048) e sombra do spot do farol ligada.
## Atlas espelha SOMBRA_ATLAS de configuracoes.gd ([1024, 1024,
## 2048]); se a tabela de lá mudar, esta muda junto. A distância da
## Média é menor que a do Config (55m) de propósito: é o menu, com
## enquadramento conhecido, quem sabe até onde a sombra importa.
const SOMBRA_MENU_DISTANCIA: Array[float] = [40.0, 46.0, 70.0]
const SOMBRA_MENU_ATLAS: Array[int] = [1024, 1024, 2048]
const SOMBRA_MENU_CORTE_DETALHE: float = 1.4   # m, maior dimensão
const SOMBRA_MENU_CORTE_MEDIO: float = 2.6     # m, maior dimensão
const SOMBRA_MENU_DIST_MEDIO: float = 38.0     # m da câmera base
# [{no, base, tamanho, dist, detalhe}] — só quem projeta na base.
var _sombra_casters: Array = []
var _sombra_nivel_aplicado: int = -1

## Opções (Frente AL): painel preguiçoso — nada disto existe até o
## primeiro toque em "Opções"; depois é reutilizado (sincronizado com
## o Config vigente a cada abertura, sem reconstruir).
## Descrições curtas do efeito REAL: dificuldade espelha a tabela de
## sistemas/dificuldade.gd (Normal = 1,0× em tudo); qualidade espelha
## configuracoes.gd (escala 3D/sombra/glow/partículas/vegetação; a
## interface nunca é reduzida). Se uma tabela mudar, mudar aqui junto.
const DESC_DIFICULDADE: Array[String] = [
	"Dano dos contaminados 0,65×, percepção menor, radiação 0,6×, "
		+ "mais munição (1,5×) e cura mais forte. Vale ao iniciar ou continuar.",
	"Tudo em 1,0×: dano, percepção, radiação e recursos como foram "
		+ "balanceados. Vale ao iniciar ou continuar.",
	"Dano dos contaminados 1,45×, percepção maior, radiação 1,5×, "
		+ "menos munição (0,65×) e cura mais fraca. Vale ao iniciar ou continuar.",
]
const NOMES_QUALIDADE: Array[String] = ["Baixa", "Média", "Alta", "Automática"]
const DESC_QUALIDADE: Array[String] = [
	"Render 3D em 65%, sem sombra do sol nem brilho, menos partículas "
		+ "e vegetação. Mais leve e frio; a interface continua nítida.",
	"Render 3D em 85%, sombra reduzida e brilho ligados, "
		+ "partículas e vegetação reduzidas. O equilíbrio.",
	"Render 3D em 100%, sombras mais detalhadas, brilho, partículas "
		+ "e vegetação cheias. Mais bonito e mais pesado.",
	"Ajusta a resolução 3D sozinha (55–100%) pra segurar 60 fps; "
		+ "sombra, brilho e partículas acompanham. Recomendada.",
]
## Fonte da prévia = FONTES_LEGENDA da HUD (hud.gd); fundo/contorno
## idem, pra prévia ser o que a legenda do jogo vai mostrar.
const FONTES_PREVIA_LEGENDA: Array[int] = [24, 29, 35]
## Largura da lista rolável: painel 600 − margens 24×2 − barra de
## rolagem e respiro. Descrições quebram nesta largura.
const LARGURA_LISTA_OPCOES: float = 516.0

var _camada_ui: CanvasLayer
var _titulo_menu: Label
var _caixa_botoes: VBoxContainer
var _painel_opcoes: PanelContainer
var _rolagem_opcoes: ScrollContainer
var _lista_opcoes: VBoxContainer
var _slider_sensibilidade: HSlider
var _slider_volume: HSlider
var _valor_sensibilidade: Label
var _valor_volume: Label
var _botoes_dificuldade: Array[Button] = []
var _descricao_dificuldade: RichTextLabel
var _botoes_qualidade: Array[Button] = []
var _descricao_qualidade: RichTextLabel
var _botoes_legenda: Array[Button] = []
var _botao_legenda_fundo: Button
var _botao_vibracao: Button
var _botao_inverter_y: Button
var _botao_contraste: Button
var _botoes_hud_escala: Array[Button] = []
var _slider_brilho: HSlider
var _valor_brilho: Label
var _botao_limite_fps: Button
var _botao_restaurar: Button
var _botao_flash: Button
var _botao_direcao_som: Button
var _botao_canhoto: Button
var _slider_opacidade: HSlider
var _valor_opacidade: Label
var _slider_suavidade: HSlider
var _valor_suavidade: Label
var _ocioso_menu_s: float = 0.0
var _idade_save_s: int = -1
var _previa_legenda_painel: PanelContainer
var _previa_legenda_texto: RichTextLabel
var _estilos_seletor: Dictionary = {}
var _painel_confirmar: PanelContainer
var _confirmar_texto: Label
var _botao_continuar: Button
var _botao_novo: Button
var _botao_opcoes: Button
var _tem_progresso: bool = false
var _resumo_progresso: String = ""
var _saindo: bool = false  # trava clique duplo na troca de cena
var _clique: AudioStreamPlayer
var _vento_player: AudioStreamPlayer
var _botao_apagar: Button
var _botao_voltar_confirmar: Button
var _carregando: ColorRect  # véu "Carregando…" preguiçoso (só ao sair)

## Pré-aquecimento CC0 (Frentes AT+BH): enquanto o jogador está no
## menu, parseia os templates CC0 do gameplay um a um, escalonado,
## pra tirar esse custo do build síncrono da troca de cena (ver
## docs/menu-hud.md). Ordem = casa do prólogo primeiro (primeira
## tela do Novo jogo: sala, cozinha, quarto), rua/cap. 1 depois.
## São 27 das 45 chaves de assets/cenario_cc0.json (Frente BG): os
## 19 originais + eletro/objetos do prólogo e do início do cap. 1
## (geladeira, ventiladores, microondas, ar_split, botijao_gas,
## relogio_parede, comida_enlatada). As outras 18 chaves do
## catálogo (rua/obra/mercado tardio) só parseiam no 1º uso no
## gameplay, como antes (sem quebra); chave removida vira 1 aviso
## do construtor e fallback procedural. Conclui em ~9,5s de menu
## (0,9s de atraso + 27 passos a cada 0,32s).
## Main thread de propósito: o cache estático do construtor e a
## compressão ASTC no iOS não são seguros em outra thread, e começar
## o jogo no meio não pode disputar o cache com o build. Um passo é
## indivisível (parse de 1 GLB), então o escalonamento é por tempo:
## atraso inicial pra menu/violino assentarem + intervalo entre
## passos pra nenhum engasgo virar sequência. Se o jogador iniciar
## antes do fim, o aquecimento para (_saindo) e o gameplay parseia
## só o que falta — template quente é cache estático, sem duplicar.
const AQUECER_CC0_CHAVES: Array[String] = [
	# Sala do prólogo.
	"sofa", "tv_tubo", "ventilador_teto", "ventilador_coluna",
	"ar_split", "relogio_parede",
	# Cozinha do prólogo (botijão ao lado do fogão).
	"mesa_jantar", "cadeira_madeira", "fogao", "geladeira",
	"microondas", "botijao_gas",
	# Quarto e resto da casa; comida_enlatada fecha a casa e abre o
	# início do cap. 1 (despensa/prateleira do mercado).
	"cama_ferro", "estante", "armario", "mesinha", "luminaria_mesa",
	"planta_vaso", "cadeira_plastico", "comida_enlatada",
	# Rua/praça do cap. 1.
	"banco_praca", "luminaria_praca", "lixeira_metal", "hidrante",
	"tambor", "engradado", "carro_coberto",
]
const AQUECER_CC0_ATRASO: float = 0.9     # s até o 1º passo (catálogo)
const AQUECER_CC0_INTERVALO: float = 0.32  # s entre passos
var _aquecer_indice: int = -1  # -1 = catálogo pendente; >= size = fim
var _aquecer_espera: float = AQUECER_CC0_ATRASO
var _aquecer_lote: Array = [""]  # reutilizado: zero alocação por passo

# Vida ambiente animada no _process (listas pequenas, custo desprezível).
var _copas: Array = []       # [{no, fase, amp}]
var _nuvens: Array = []      # [{no, velocidade}]
var _passaros: Array = []    # [{no, centro, raio, altura, fase, velocidade, asa_e, asa_d}]
var _papeis: Array = []      # [{no, centro, raio, fase, velocidade}]
var _folhas_sistemas: Array = []  # [GPUParticles3D] p/ speed_scale na rajada
var _tv_materiais: Array = []     # [StandardMaterial3D] janelas com TV ligada
var _aviacao_mat: StandardMaterial3D
var _lampada_piscante_luz: OmniLight3D
var _lampada_piscante_mat: StandardMaterial3D
var _lampada_piscante_glow: StandardMaterial3D

# Caches de textura/material procedural e lotes de instâncias (MultiMesh).
var _cache_texturas: Dictionary = {}
var _cache_materiais: Dictionary = {}
var _inst: Dictionary = {}        # nome -> Array[Transform3D]
var _inst_cores: Dictionary = {}  # nome -> Array[Color]


func _ready() -> void:
	_rng.seed = 20261216
	_montar_ambiente()
	_montar_praca()
	_montar_farol()
	_montar_predios()
	_montar_vida()
	_fechar_instancias()
	_desligar_sombras_distantes()
	_catalogar_sombra_menu()
	_montar_ui()
	_montar_audio()
	Config.qualidade_mudou.connect(_ao_mudar_qualidade)
	Config.aplicar_qualidade()
	# Direto também: se o nível efetivo já era o vigente, o Config pode
	# não emitir qualidade_mudou (dedup) e a sombra do menu tem que
	# nascer no nível certo mesmo assim. O deferred cobre o
	# aplicar_qualidade adiado do boot do Config, que roda depois
	# deste _ready e reporia a distância genérica (55m) na Média.
	_aplicar_sombra_menu(Config.nivel_atual())
	call_deferred("_aplicar_sombra_menu", Config.nivel_atual())


# ============================================================ AMBIENTE/LUZ
func _montar_ambiente() -> void:
	# Atmosfera do perfil unico (visual.gd, Frente Z): menu = entardecer
	# pos-bomba da mesma familia do jogo (contraste 1,05, branco ACES
	# 1,22, glow softlight contido, fog de poeira com sky_affect 0,42
	# p/ predio distante nao virar borrao). Sem volumetria real: o
	# Mobile nao tem; profundidade vem de fog + feixe com shader.
	_ceu_mat = ProceduralSkyMaterial.new()
	var ceu := Sky.new()
	ceu.sky_material = _ceu_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = ceu
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = _env
	ambiente.add_to_group("ambiente")
	add_child(ambiente)

	# Sol baixo e quente da esquerda/frente (direcao aprovada: sombras
	# longas atravessando a praca) + preenchimento frio do ceu. Cor/
	# energia/rotacao vem do perfil; aqui so o que e do menu: sombra
	# ortogonal de passe unico (camera fixa) e grupo "sol" (qualidade
	# manda em shadow_enabled/distancia/atlas).
	_sol = DirectionalLight3D.new()
	_sol.name = "Sol"
	_sol.shadow_enabled = true
	_sol.directional_shadow_max_distance = 80.0
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sol.add_to_group("sol")
	add_child(_sol)
	_frio = DirectionalLight3D.new()
	_frio.name = "CeuFrio"
	_frio.shadow_enabled = false
	add_child(_frio)
	Visual.aplicar_atmosfera(_env, _ceu_mat, "menu", Visual.nivel(), _sol, _frio)

	_camera = Camera3D.new()
	_camera.name = "CameraMenu"
	_camera.position = CAM_BASE
	_camera.fov = 47.0
	_camera.far = 260.0
	add_child(_camera)
	_camera.look_at(CAM_ALVO, Vector3.UP)


func _ao_mudar_qualidade(nivel: int) -> void:
	# Glow/partículas/vegetação/decor já são tratados pelos grupos em
	# configuracoes.gd; aqui o perfil de atmosfera por nivel (glow fora
	# na Baixa, fog/blur por nivel — so na troca, nada por frame) e o
	# que e especifico do menu.
	if _env != null:
		Visual.aplicar_atmosfera(_env, _ceu_mat, "menu", nivel, _sol, _frio)
	_aplicar_sombra_menu(nivel)


## Catálogo 1× dos casters do menu (ver SOMBRA_MENU_*): guarda a base
## (cast_shadow já com _desligar_sombras_distantes), a maior dimensão
## da AABB em escala de mundo e a distância à câmera base. Quem não
## projeta na base nem entra — Alta restaura a base, nunca inventa
## sombra nova. Roda no _ready, depois de praça/farol/prédios/vida;
## o que nasce depois (Opções, véu) é 2D e não projeta.
func _catalogar_sombra_menu() -> void:
	_sombra_casters.clear()
	for no: Node in find_children("*", "GeometryInstance3D", true, false):
		var gi := no as GeometryInstance3D
		if gi == null \
				or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var caixa: AABB = gi.custom_aabb \
			if gi.custom_aabb.size.length() > 0.001 else gi.get_aabb()
		var tamanho: float = 3.0  # sem AABB: trata como estrutura
		if caixa.size.length() > 0.001:
			var escala: Vector3 = gi.global_transform.basis.get_scale()
			tamanho = maxf(caixa.size.x * absf(escala.x),
				maxf(caixa.size.y * absf(escala.y),
					caixa.size.z * absf(escala.z)))
		var detalhe: bool = gi is GPUParticles3D or gi is Label3D
		if not detalhe:
			var mat := gi.material_override as BaseMaterial3D
			# Alpha de verdade projeta borrão caro; alpha-scissor/
			# hash escrevem depth e a sombra da folhagem vale.
			detalhe = mat != null and mat.transparency in [
				BaseMaterial3D.TRANSPARENCY_ALPHA,
				BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
		_sombra_casters.append({
			"no": gi, "base": gi.cast_shadow, "tamanho": tamanho,
			"dist": CAM_BASE.distance_to(gi.global_position),
			"detalhe": detalhe,
		})


## Aplica a sombra do menu do nível (0 Baixa, 1 Média, 2 Alta — a
## Automática chega resolvida pelo Config). Só na troca de qualidade:
## luzes/atlas sempre (o Config pode ter reposto os valores genéricos
## antes de emitir), casters só quando o nível muda. Feixe (cones,
## energia, alcance do spot), violino e praça não são tocados — na
## Média/Baixa o spot perde só a sombra, não o pool de luz.
func _aplicar_sombra_menu(nivel: int) -> void:
	nivel = clampi(nivel, 0, 2)
	RenderingServer.directional_shadow_atlas_set_size(
		SOMBRA_MENU_ATLAS[nivel], true)
	if _sol != null:
		# Na Baixa a distância fica a do Config (40m), mas sem sombra
		# ligada ela não gera passe nenhum.
		_sol.shadow_enabled = nivel > 0
		_sol.directional_shadow_max_distance = \
			SOMBRA_MENU_DISTANCIA[nivel]
	if _spot_farol != null:
		# Sombra do feixe varrendo é o luxo da Alta; Média/Baixa
		# mantêm o cone volumétrico e o pool sem o passe extra.
		_spot_farol.shadow_enabled = nivel >= 2
	if nivel == _sombra_nivel_aplicado:
		return
	_sombra_nivel_aplicado = nivel
	for entrada: Dictionary in _sombra_casters:
		var gi := entrada["no"] as GeometryInstance3D
		if gi == null or not is_instance_valid(gi):
			continue
		var projetar: bool = true
		if nivel == 1:
			var tamanho: float = float(entrada["tamanho"])
			projetar = not bool(entrada["detalhe"]) \
				and tamanho >= SOMBRA_MENU_CORTE_DETALHE \
				and not (tamanho < SOMBRA_MENU_CORTE_MEDIO
					and float(entrada["dist"]) > SOMBRA_MENU_DIST_MEDIO)
		# Baixa/Alta: base restaurada (na Baixa sem passe de sombra,
		# caster ligado não custa; voltar pra Alta é só religar luz).
		gi.cast_shadow = entrada["base"] if projetar \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Estado da sombra do menu pra QA/medição sem instrumentar a cena
## (mesmo espírito de aquecimento_cc0). Só aloca quando chamado.
func sombra_menu() -> Dictionary:
	var ligados: int = 0
	for entrada: Dictionary in _sombra_casters:
		var gi := entrada["no"] as GeometryInstance3D
		if gi != null and is_instance_valid(gi) \
				and gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			ligados += 1
	return {
		"nivel": _sombra_nivel_aplicado,
		"casters_total": _sombra_casters.size(),
		"casters_ligados": ligados,
		"sol_sombra": _sol.shadow_enabled if _sol != null else false,
		"sol_distancia": _sol.directional_shadow_max_distance \
			if _sol != null else 0.0,
		"spot_sombra": _spot_farol.shadow_enabled \
			if _spot_farol != null else false,
	}


# ================================================== TEXTURAS/MATERIAIS PBR
## Altura de ruído seamless (cinza 0..1) gerada na hora, sem asset.
## É a parte cara da geração (~90ms num 256² nesta VM): por isso albedo e
## normal compartilham a MESMA altura (antes cada um gerava a sua, idêntica)
## e o resultado final vai pro cache em disco.
func _altura_ruido(tamanho: int, frequencia: float, semente: int, oitavas: int = 4) -> Image:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = frequencia
	ruido.fractal_octaves = oitavas
	ruido.fractal_gain = 0.55
	ruido.seed = semente
	return ruido.get_seamless_image(tamanho, tamanho, false, false, true, 0.12)


# ------------------------------------------------- cache em disco (user://)
## Nome do arquivo = hash de TODOS os parâmetros de geração + versão:
## mudou cor/frequência/semente/tamanho/força, o nome muda e a textura é
## regenerada; o arquivo velho fica órfão até a troca de versão limpar.
func _caminho_cache(parametros: String) -> String:
	return CACHE_TEX_DIR + "/" + parametros.sha256_text().substr(0, 20) + ".czt"


func _preparar_cache_disco() -> void:
	if _cache_disco_pronto:
		return
	_cache_disco_pronto = true
	DirAccess.make_dir_recursive_absolute(CACHE_TEX_DIR)
	# Limpa caches de versões anteriores (prefixo exclusivo deste menu).
	var raiz := DirAccess.open("user://")
	if raiz == null:
		return
	for nome_dir: String in raiz.get_directories():
		if nome_dir.begins_with("cinzas_menu_tex_v") and "user://" + nome_dir != CACHE_TEX_DIR:
			var caminho_dir: String = "user://" + nome_dir
			for arquivo: String in DirAccess.get_files_at(caminho_dir):
				DirAccess.remove_absolute(caminho_dir + "/" + arquivo)
			DirAccess.remove_absolute(caminho_dir)


func _bytes_por_pixel(formato: Image.Format) -> int:
	match formato:
		Image.FORMAT_R8:
			return 1
		Image.FORMAT_RG8:
			return 2
		Image.FORMAT_RGB8:
			return 3
		_:
			return 4


## Carrega do cache se existir e conferir (magic/tamanho/formato/bytes).
## Qualquer divergência (arquivo truncado de um fechamento no meio da
## primeira geração, parâmetro mudado etc.) devolve null e quem chamou
## regenera e sobrescreve — nunca quebra o menu.
func _carregar_cache(parametros: String, tamanho: int, formato: Image.Format) -> ImageTexture:
	_preparar_cache_disco()
	var caminho: String = _caminho_cache(parametros)
	if not FileAccess.file_exists(caminho):
		return null
	var bruto: PackedByteArray = FileAccess.get_file_as_bytes(caminho)
	if bruto.size() < 21 or bruto.decode_u32(0) != CACHE_TEX_MAGIC:
		return null
	var esperado: int = tamanho * tamanho * _bytes_por_pixel(formato)
	if bruto.decode_u32(4) != tamanho or bruto.decode_u32(8) != tamanho \
			or bruto.decode_u32(12) != int(formato) or bruto.decode_u32(16) != esperado:
		return null
	var dados: PackedByteArray = bruto.slice(20).decompress(esperado, FileAccess.COMPRESSION_ZSTD)
	if dados.size() != esperado:
		return null
	var img: Image = Image.create_from_data(tamanho, tamanho, false, formato, dados)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Salva a imagem base (sem mipmaps, que são refeitos na carga) comprimida
## em zstd, via arquivo temporário + rename: se o app fechar no meio, o
## cache nunca fica com arquivo pela metade no nome final. Falha de escrita
## (sem espaço/permissão) é silenciosa: a textura gerada já está em uso.
func _salvar_cache(parametros: String, img: Image) -> void:
	_preparar_cache_disco()
	var dados: PackedByteArray = img.get_data()
	var cabecalho := PackedByteArray()
	cabecalho.resize(20)
	cabecalho.encode_u32(0, CACHE_TEX_MAGIC)
	cabecalho.encode_u32(4, img.get_width())
	cabecalho.encode_u32(8, img.get_height())
	cabecalho.encode_u32(12, int(img.get_format()))
	cabecalho.encode_u32(16, dados.size())
	var caminho: String = _caminho_cache(parametros)
	var temporario: String = caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_buffer(cabecalho)
	arquivo.store_buffer(dados.compress(FileAccess.COMPRESSION_ZSTD))
	arquivo.close()
	if DirAccess.rename_absolute(temporario, caminho) != OK:
		DirAccess.remove_absolute(temporario)


func _textura_de_imagem(parametros: String, img: Image) -> ImageTexture:
	_salvar_cache(parametros, img)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------- imagens procedurais
## Albedo em 3 tons a partir da altura (fórmula original, pixel a pixel).
func _img_albedo(altura: Image, cor_escura: Color, cor_media: Color, cor_clara: Color) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGB8)
	for y: int in tamanho:
		for x: int in tamanho:
			var v: float = altura.get_pixel(x, y).r
			var cor: Color
			if v < 0.55:
				cor = cor_escura.lerp(cor_media, smoothstep(0.08, 0.55, v))
			else:
				cor = cor_media.lerp(cor_clara, smoothstep(0.55, 0.96, v))
			img.set_pixel(x, y, cor)
	return img


## Normal RG8: o shader reconstrói o Z a partir de X/Y, então guardar o
## terceiro canal era 1/3 de memória à toa (conferido na captura: idêntica).
func _img_normal(altura: Image, forca: float) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RG8)
	for y: int in tamanho:
		for x: int in tamanho:
			var xl: float = altura.get_pixel((x - 1 + tamanho) % tamanho, y).r
			var xr: float = altura.get_pixel((x + 1) % tamanho, y).r
			var yu: float = altura.get_pixel(x, (y - 1 + tamanho) % tamanho).r
			var yd: float = altura.get_pixel(x, (y + 1) % tamanho).r
			var n := Vector3((xl - xr) * forca, (yd - yu) * forca, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, 0.0))
	return img


## Rugosidade R8 em meia resolução: o material só lê o canal vermelho e a
## variação é suave/baixa frequência — metade do tamanho com o dobro da
## frequência mantém o mesmo padrão (frequência × tamanho constante).
func _img_rugosidade(altura: Image, minimo: float, maximo: float) -> Image:
	var tamanho: int = altura.get_width()
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_R8)
	for y: int in tamanho:
		for x: int in tamanho:
			var v: float = lerpf(minimo, maximo, altura.get_pixel(x, y).r)
			img.set_pixel(x, y, Color(v, 0.0, 0.0))
	return img


## Material PBR procedural completo: albedo 3 tons + normal do mesmo ruído
## + roughness variando (ferrugem áspera, ferro liso etc.). Com cache em
## disco quente, nenhuma altura é gerada: as três texturas só carregam.
func _material(chave: String, cor_escura: Color, cor_media: Color, cor_clara: Color,
		frequencia: float, semente: int, uv: Vector2, rugosidade: float,
		metalico: float = 0.0, normal_forca: float = 1.4, tamanho: int = 128) -> StandardMaterial3D:
	if _cache_materiais.has(chave):
		return _cache_materiais[chave] as StandardMaterial3D
	var rug_min: float = clampf(rugosidade - 0.22, 0.05, 1.0)
	var rug_max: float = clampf(rugosidade + 0.12, 0.05, 1.0)
	var tam_rug: int = maxi(32, tamanho / 2)
	var param_albedo: String = "v%d|albedo|%d|%.6f|%d|%s|%s|%s" % [CACHE_TEX_VERSAO,
		tamanho, frequencia, semente, cor_escura.to_html(), cor_media.to_html(), cor_clara.to_html()]
	var param_normal: String = "v%d|normal|%d|%.6f|%d|%.4f" % [CACHE_TEX_VERSAO,
		tamanho, frequencia, semente, normal_forca]
	var param_rug: String = "v%d|rug|%d|%.6f|%d|%.4f|%.4f" % [CACHE_TEX_VERSAO,
		tam_rug, frequencia, semente, rug_min, rug_max]
	var tex_albedo: ImageTexture = _carregar_cache(param_albedo, tamanho, Image.FORMAT_RGB8)
	var tex_normal: ImageTexture = _carregar_cache(param_normal, tamanho, Image.FORMAT_RG8)
	if tex_albedo == null or tex_normal == null:
		var altura: Image = _altura_ruido(tamanho, frequencia, semente)
		if tex_albedo == null:
			tex_albedo = _textura_de_imagem(param_albedo,
				_img_albedo(altura, cor_escura, cor_media, cor_clara))
		if tex_normal == null:
			tex_normal = _textura_de_imagem(param_normal, _img_normal(altura, normal_forca))
	var tex_rug: ImageTexture = _carregar_cache(param_rug, tam_rug, Image.FORMAT_R8)
	if tex_rug == null:
		# Meia resolução, frequência dobrada em relação à original
		# (frequencia * 1.7 no tamanho cheio): mesmo padrão, 1/12 dos bytes.
		var altura_rug: Image = _altura_ruido(tam_rug, frequencia * 3.4, semente + 31)
		tex_rug = _textura_de_imagem(param_rug, _img_rugosidade(altura_rug, rug_min, rug_max))
	_cache_texturas[chave] = tex_albedo
	_cache_texturas[chave + "|normal"] = tex_normal
	_cache_texturas[chave + "|rug"] = tex_rug
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex_albedo
	m.normal_enabled = true
	m.normal_texture = tex_normal
	m.normal_scale = 0.85
	m.roughness = 1.0
	m.roughness_texture = tex_rug
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.metallic = metalico
	m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache_materiais[chave] = m
	return m


func _mat_simples(cor: Color, rugosidade: float = 0.92, metalico: float = 0.0, emissao: float = 0.0) -> StandardMaterial3D:
	return C.material(cor, rugosidade, metalico, emissao)


## Textura radial suave (halo de lâmpada/poeira brilhante), gerada em código.
## Gradiente macio: 64² com a mesma fórmula é visualmente igual ao 128².
func _tex_radial() -> ImageTexture:
	if _cache_texturas.has("radial"):
		return _cache_texturas["radial"] as ImageTexture
	var parametros: String = "v%d|radial|64" % CACHE_TEX_VERSAO
	var tex: ImageTexture = _carregar_cache(parametros, 64, Image.FORMAT_RGBA8)
	if tex == null:
		var tamanho: int = 64
		var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGBA8)
		for y: int in tamanho:
			for x: int in tamanho:
				var d: float = Vector2(float(x) / float(tamanho) - 0.5, float(y) / float(tamanho) - 0.5).length() * 2.0
				var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.4)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		tex = _textura_de_imagem(parametros, img)
	_cache_texturas["radial"] = tex
	return tex


func _mat_halo(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = _tex_radial()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.no_depth_test = false
	return m


# ======================================================= GEOMETRIA BÁSICA
func _caixa(pai: Node, nome: String, pos: Vector3, tamanho: Vector3,
		material: Material, rot_graus: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = tamanho
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_graus
	pai.add_child(mi)
	return mi


func _cilindro(pai: Node, nome: String, pos: Vector3, raio_topo: float, raio_base: float,
		altura: float, material: Material, rot_graus: Vector3 = Vector3.ZERO,
		segmentos: int = 14) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = raio_topo
	mesh.bottom_radius = raio_base
	mesh.height = altura
	mesh.radial_segments = segmentos
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot_graus
	pai.add_child(mi)
	return mi


func _esfera(pai: Node, nome: String, pos: Vector3, raio: float, material: Material,
		escala: Vector3 = Vector3.ONE, segmentos: int = 14) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = raio
	mesh.height = raio * 2.0
	mesh.radial_segments = segmentos
	mesh.rings = maxi(6, segmentos * 2 / 3)
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = escala
	pai.add_child(mi)
	return mi


func _halo(pai: Node, pos: Vector3, tamanho: float, cor: Color) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(tamanho, tamanho)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = quad
	mi.material_override = _mat_halo(cor)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


# ==================================================== INSTÂNCIAS (1 draw)
func _instanciar(nome: String, transformacao: Transform3D, cor: Color = Color.WHITE, com_cor: bool = false) -> void:
	if not _inst.has(nome):
		_inst[nome] = []
		_inst_cores[nome] = []
	(_inst[nome] as Array).append(transformacao)
	if com_cor:
		(_inst_cores[nome] as Array).append(cor)


func _multimesh(nome: String, mesh: Mesh, material: Material, pontos: Array,
		cores: Array, faixa_visivel: float, grupo: String) -> void:
	if pontos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var usa_cores: bool = cores.size() == pontos.size() and cores.size() > 0
	mm.use_colors = usa_cores
	mm.mesh = mesh
	mm.instance_count = pontos.size()
	var minimo := Vector3(1e9, 1e9, 1e9)
	var maximo := Vector3(-1e9, -1e9, -1e9)
	for i: int in pontos.size():
		var t: Transform3D = pontos[i] as Transform3D
		mm.set_instance_transform(i, t)
		if usa_cores:
			mm.set_instance_color(i, cores[i] as Color)
		minimo = minimo.min(t.origin)
		maximo = maximo.max(t.origin)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = mm
	mmi.material_override = material
	var margem: float = mesh.get_aabb().size.length() * 2.0 + 1.0
	mmi.custom_aabb = AABB(minimo - Vector3.ONE * margem, (maximo - minimo) + Vector3.ONE * margem * 2.0)
	mmi.visibility_range_end = faixa_visivel
	mmi.visibility_range_end_margin = 10.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grupo != "":
		mmi.add_to_group(grupo)
	add_child(mmi)


func _caixa_unitaria() -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	return mesh


func _fechar_instancias() -> void:
	var unitaria: BoxMesh = _caixa_unitaria()
	# Janelas: vidro refletivo / acesa quente / acesa fria / quebrada / moldura.
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.16, 0.22, 0.3)
	vidro.metallic = 0.72
	vidro.roughness = 0.22
	_multimesh("JanelasVidro", unitaria, vidro, _inst.get("janela_vidro", []), [], 115.0, "")
	var acesa := StandardMaterial3D.new()
	acesa.albedo_color = Color(1.0, 0.72, 0.38)
	acesa.emission_enabled = true
	acesa.emission = Color(1.0, 0.66, 0.3)
	acesa.emission_energy_multiplier = 1.45
	acesa.roughness = 0.6
	_multimesh("JanelasAcesas", unitaria, acesa, _inst.get("janela_acesa", []), [], 115.0, "")
	var acesa_fria := StandardMaterial3D.new()
	acesa_fria.albedo_color = Color(0.78, 0.88, 1.0)
	acesa_fria.emission_enabled = true
	acesa_fria.emission = Color(0.66, 0.8, 1.0)
	acesa_fria.emission_energy_multiplier = 1.15
	_multimesh("JanelasAcesasFrias", unitaria, acesa_fria, _inst.get("janela_acesa_fria", []), [], 115.0, "")
	_multimesh("JanelasQuebradas", unitaria, _mat_simples(Color(0.05, 0.055, 0.07), 0.95),
		_inst.get("janela_quebrada", []), [], 115.0, "")
	_multimesh("MoldurasJanela", unitaria, _mat_simples(Color(0.5, 0.48, 0.44), 0.9),
		_inst.get("moldura", []), [], 115.0, "")
	# Detalhes de fachada e telhado.
	_multimesh("AparelhosAr", unitaria, _mat_simples(Color(0.66, 0.67, 0.66), 0.55, 0.35),
		_inst.get("ar_condicionado", []), [], 100.0, "")
	_multimesh("Sacadas", unitaria, _mat_simples(Color(0.55, 0.52, 0.47), 0.92),
		_inst.get("sacada", []), [], 100.0, "")
	_multimesh("ManchasFachada", unitaria, _mat_simples(Color(0.2, 0.17, 0.14), 0.98),
		_inst.get("mancha", []), [], 100.0, "")
	var antena_mesh := CylinderMesh.new()
	antena_mesh.top_radius = 0.02
	antena_mesh.bottom_radius = 0.035
	antena_mesh.height = 1.0
	antena_mesh.radial_segments = 5
	_multimesh("Antenas", antena_mesh, _mat_simples(Color(0.42, 0.43, 0.46), 0.45, 0.6),
		_inst.get("antena", []), [], 115.0, "")
	var roupa_mat := StandardMaterial3D.new()
	roupa_mat.vertex_color_use_as_albedo = true
	roupa_mat.roughness = 0.95
	_multimesh("RoupasVaral", unitaria, roupa_mat, _inst.get("roupa", []),
		_inst_cores.get("roupa", []), 95.0, "")
	# Praça/rua.
	var meio_fio_mat := StandardMaterial3D.new()
	meio_fio_mat.vertex_color_use_as_albedo = true
	meio_fio_mat.roughness = 0.92
	_multimesh("MeioFio", unitaria, meio_fio_mat, _inst.get("meio_fio", []),
		_inst_cores.get("meio_fio", []), 95.0, "")
	_multimesh("FaixasRua", unitaria, _mat_simples(Color(0.78, 0.76, 0.68), 0.9),
		_inst.get("faixa_rua", []), [], 95.0, "")
	_multimesh("JuntasCalcada", unitaria, _mat_simples(Color(0.24, 0.23, 0.21), 0.98),
		_inst.get("junta", []), [], 80.0, "")
	_multimesh("Rachaduras", unitaria, _mat_simples(Color(0.1, 0.095, 0.09), 1.0),
		_inst.get("rachadura", []), [], 80.0, "")
	_multimesh("FiosPoste", unitaria, _mat_simples(Color(0.07, 0.07, 0.08), 0.7),
		_inst.get("fio", []), [], 110.0, "")
	# Vegetação/detalhe de chão (reduz na Baixa/Média via grupo).
	var tufo := CylinderMesh.new()
	tufo.top_radius = 0.008
	tufo.bottom_radius = 0.07
	tufo.height = 0.34
	tufo.radial_segments = 5
	var grama_mat := StandardMaterial3D.new()
	grama_mat.vertex_color_use_as_albedo = true
	grama_mat.roughness = 1.0
	_multimesh("TufosGrama", tufo, grama_mat, _inst.get("grama", []),
		_inst_cores.get("grama", []), 70.0, "vegetacao_densa")
	var folha_mat := StandardMaterial3D.new()
	folha_mat.vertex_color_use_as_albedo = true
	folha_mat.roughness = 1.0
	_multimesh("FolhasChao", unitaria, folha_mat, _inst.get("folha_chao", []),
		_inst_cores.get("folha_chao", []), 70.0, "vegetacao_densa")
	var pedra_mat := StandardMaterial3D.new()
	pedra_mat.vertex_color_use_as_albedo = true
	pedra_mat.roughness = 0.98
	_multimesh("PedrasEntulho", unitaria, pedra_mat, _inst.get("pedra", []),
		_inst_cores.get("pedra", []), 80.0, "vegetacao_densa")
	_inst.clear()
	_inst_cores.clear()


func _desligar_sombras_distantes() -> void:
	# Sombra direcional é o custo fixo maior: prédios longe não projetam
	# (ninguém vê), o miolo da praça continua sombreado.
	var sem_sombra: Array = ["Assento", "Encosto", "PeBanco", "ApoioEncosto", "RipaCaida",
		"Gradil", "MontanteLanterna", "AnelRebite", "JanelaEscada", "LascaTopo", "FaixaAndar",
		"Rodape", "Platibanda", "CanoTelhado", "Degraus", "Marquise", "MuroCasa", "Portao",
		"Cruzeta", "Transformador", "Palma", "Galho", "Coco", "Entulho", "BasePoste", "Braco",
		"Chapeu", "GloboLuminaria", "VidroQuebrado", "PortaAberta", "LuzPortaria", "JanelaTV"]
	for no: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi == null:
			continue
		if mi.global_position.z < -30.0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		for prefixo: String in sem_sombra:
			if mi.name.begins_with(prefixo):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break


# ================================================================ A PRAÇA
func _montar_praca() -> void:
	var asfalto: StandardMaterial3D = _material("asfalto",
		Color(0.13, 0.13, 0.14), Color(0.2, 0.2, 0.21), Color(0.3, 0.29, 0.28),
		0.11, 41, Vector2(34.0, 34.0), 0.96, 0.0, 1.1, 256)
	var terra: StandardMaterial3D = _material("terra",
		Color(0.16, 0.13, 0.1), Color(0.26, 0.21, 0.16), Color(0.38, 0.31, 0.24),
		0.05, 43, Vector2(40.0, 40.0), 1.0, 0.0, 1.6, 256)
	var calcada: StandardMaterial3D = _material("calcada",
		Color(0.42, 0.4, 0.37), Color(0.58, 0.55, 0.5), Color(0.72, 0.69, 0.63),
		0.07, 47, Vector2(16.0, 16.0), 0.94, 0.0, 1.5, 256)
	var concreto: StandardMaterial3D = _material("concreto",
		Color(0.34, 0.33, 0.31), Color(0.5, 0.48, 0.45), Color(0.64, 0.62, 0.58),
		0.06, 53, Vector2(6.0, 6.0), 0.95, 0.0, 1.9)
	var grama: StandardMaterial3D = _material("grama",
		Color(0.07, 0.14, 0.05), Color(0.14, 0.24, 0.09), Color(0.28, 0.36, 0.14),
		0.13, 59, Vector2(18.0, 18.0), 1.0, 0.0, 1.2, 256)
	var pedra_passeio: StandardMaterial3D = _material("passeio",
		Color(0.3, 0.28, 0.26), Color(0.46, 0.43, 0.39), Color(0.6, 0.56, 0.5),
		0.09, 61, Vector2(9.0, 9.0), 0.93, 0.0, 1.7)

	# Solo distante + malha viária de asfalto em volta da rotatória.
	_caixa(self, "SoloDistante", Vector3(0, -0.62, -38), Vector3(260, 1, 190), terra)
	_caixa(self, "Asfalto", Vector3(2, -0.03, -16), Vector3(170, 0.1, 105), asfalto)
	# Calçadas das frentes dos prédios (atrás da praça).
	_caixa(self, "CalcadaFundo", Vector3(0, 0.05, -29.6), Vector3(130, 0.16, 3.4), calcada)

	# Ilha da praça em anéis: meio-fio -> calçada -> gramado -> passeio
	# interno de pedra ao redor do farol (discos sobrepostos).
	_cilindro(self, "IlhaMeioFio", PF + Vector3(0, 0.07, 0), 17.3, 17.5, 0.16, concreto, Vector3.ZERO, 56)
	_cilindro(self, "IlhaCalcada", PF + Vector3(0, 0.13, 0), 16.5, 16.6, 0.24, calcada, Vector3.ZERO, 56)
	_cilindro(self, "IlhaGrama", PF + Vector3(0, 0.19, 0), 14.7, 14.85, 0.34, grama, Vector3.ZERO, 56)
	_cilindro(self, "PasseioInterno", PF + Vector3(0, 0.25, 0), 6.3, 6.45, 0.44, pedra_passeio, Vector3.ZERO, 44)
	# Anel de pedra do passeio interno (juntas radiais).
	for i: int in 28:
		var ang: float = TAU * float(i) / 28.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 5.2, 0.475, sin(ang) * 5.2)
		_instanciar("junta", Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(2.1, 0.012, 0.05)), pos))

	# Meio-fio pintado (branco/amarelo gasto) e faixa tracejada da rotatória.
	for i: int in 64:
		var ang: float = TAU * float(i) / 64.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 17.35, 0.07, sin(ang) * 17.35)
		var cor: Color = Color(0.62, 0.6, 0.55) if i % 2 == 0 else Color(0.55, 0.44, 0.2)
		if _rng.randf() < 0.22:
			cor = cor.darkened(0.45)  # pintura comida pela explosão/tempo
		_instanciar("meio_fio",
			Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(0.3, 0.13, 1.55)), pos), cor, true)
	for i: int in 40:
		if i % 2 == 1:
			continue
		var ang: float = TAU * float(i) / 40.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 19.6, 0.035, sin(ang) * 19.6)
		_instanciar("faixa_rua",
			Transform3D(Basis(Vector3.UP, -ang).scaled(Vector3(0.16, 0.012, 2.4)), pos))
	# Faixas de pedestre atravessando até a praça (lado da câmera e fundo).
	for base_ang: float in [1.25, -1.85]:
		for k: int in 5:
			var r: float = 18.2 + float(k) * 0.85
			var pos: Vector3 = PF + Vector3(cos(base_ang) * r, 0.035, sin(base_ang) * r)
			_instanciar("faixa_rua",
				Transform3D(Basis(Vector3.UP, -base_ang).scaled(Vector3(2.6, 0.012, 0.45)), pos))

	# Caminhos radiais de calçada sobre o gramado (4 acessos).
	var angulos_caminho: Array = [0.55, 1.85, 3.35, 4.9]
	for ang_v: float in angulos_caminho:
		var dir := Vector3(cos(ang_v), 0, sin(ang_v))
		var centro: Vector3 = PF + dir * 11.4 + Vector3(0, 0.36, 0)
		_caixa(self, "CaminhoPraca", centro, Vector3(2.3, 0.1, 10.6), calcada,
			Vector3(0, -rad_to_deg(ang_v) + 90.0, 0))
		for k: int in 8:
			var pos: Vector3 = PF + dir * (7.0 + float(k) * 1.3) + Vector3(0, 0.415, 0)
			_instanciar("junta", Transform3D(
				Basis(Vector3.UP, -ang_v).scaled(Vector3(0.05, 0.012, 2.3)), pos))

	# Tufos de grama/mato no gramado (evitando caminhos e passeio).
	var cores_grama: Array = [Color(0.1, 0.22, 0.08), Color(0.16, 0.3, 0.1),
		Color(0.3, 0.36, 0.14), Color(0.22, 0.28, 0.1)]
	for i: int in 760:
		var ang: float = _rng.randf() * TAU
		var r: float = 6.7 + pow(_rng.randf(), 0.7) * 7.7
		var perto_caminho: bool = false
		for ang_c: float in angulos_caminho:
			if absf(wrapf(ang - ang_c, -PI, PI)) < 0.13:
				perto_caminho = true
		if perto_caminho:
			continue
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.48, sin(ang) * r)
		var s: float = _rng.randf_range(0.55, 1.25)
		_instanciar("grama", Transform3D(
			Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.5), s)), pos),
			cores_grama[_rng.randi() % cores_grama.size()] as Color, true)
	# Folhas secas acumuladas no chão + pedrinhas/entulho miúdo.
	var cores_folha: Array = [Color(0.5, 0.34, 0.14), Color(0.62, 0.42, 0.16),
		Color(0.42, 0.3, 0.16), Color(0.55, 0.46, 0.2)]
	for i: int in 240:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(3.4, 19.5)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.42 if r < 14.7 else 0.06, sin(ang) * r)
		_instanciar("folha_chao", Transform3D(
			Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, 0.0))
				.scaled(Vector3(0.17, 0.012, 0.12)), pos),
			cores_folha[_rng.randi() % cores_folha.size()] as Color, true)
	for i: int in 130:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(4.0, 21.0)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.45 if r < 14.7 else 0.09, sin(ang) * r)
		var s: float = _rng.randf_range(0.08, 0.34)
		_instanciar("pedra", Transform3D(
			Basis.from_euler(Vector3(_rng.randf() * 0.6, _rng.randf() * TAU, _rng.randf() * 0.6))
				.scaled(Vector3(s, s * 0.6, s * 0.85)), pos),
			Color(0.42, 0.4, 0.37).darkened(_rng.randf_range(0.0, 0.3)), true)
	# Rachaduras no asfalto/calçada (cadeias de segmentos escuros).
	for i: int in 30:
		var ang: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(7.0, 22.0)
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.43 if r < 14.7 else 0.045, sin(ang) * r)
		var dir_ang: float = _rng.randf() * TAU
		for k: int in _rng.randi_range(3, 7):
			dir_ang += _rng.randf_range(-0.55, 0.55)
			pos += Vector3(cos(dir_ang), 0, sin(dir_ang)) * 0.42
			_instanciar("rachadura", Transform3D(
				Basis(Vector3.UP, -dir_ang).scaled(Vector3(0.46, 0.012, 0.045)), pos))

	_montar_praca_cores()
	_montar_bancos_e_luminarias(calcada)
	_montar_arvores_praca()
	_montar_placa_praca(concreto)
	_montar_carro_queimado()
	_montar_postes_fios()
	# Poças refletindo o céu do entardecer (metal liso = espelho barato).
	var poca := StandardMaterial3D.new()
	poca.albedo_color = Color(0.24, 0.3, 0.42)
	poca.metallic = 0.9
	poca.roughness = 0.16
	_cilindro(self, "Poca", Vector3(-7.5, 0.045, 3.5), 1.9, 1.9, 0.03, poca, Vector3.ZERO, 24)
	_cilindro(self, "Poca", Vector3(15.5, 0.045, 1.0), 1.3, 1.3, 0.03, poca, Vector3.ZERO, 24)
	_cilindro(self, "Poca", PF + Vector3(-8.6, 0.43, 6.8), 1.05, 1.05, 0.03, poca, Vector3.ZERO, 24)
	# Cone de trânsito caído e placa de rua torta: detalhe de rua viva/morta.
	var cone_mat: StandardMaterial3D = _material("cone",
		Color(0.5, 0.2, 0.06), Color(0.72, 0.32, 0.1), Color(0.85, 0.45, 0.18),
		0.09, 67, Vector2(2.0, 2.0), 0.8)
	_cilindro(self, "ConeCaido", Vector3(-12.5, 0.16, 2.2), 0.05, 0.2, 0.62, cone_mat,
		Vector3(88, 0, 24), 12)
	_cilindro(self, "ConePe", Vector3(19.8, 0.33, -2.5), 0.05, 0.2, 0.62, cone_mat,
		Vector3(4, 0, -6), 12)


func _montar_praca_cores() -> void:
	# Praca das fotos do usuario: aneis concentricos amarelo/laranja/
	# vermelho ao redor da base do farol, caminhos azuis sinuosos sobre
	# o passeio de pedra, pergolado vermelho com banco, ciclovia
	# vermelha da avenida em primeiro plano e vegetacao densa ao redor
	# (mais volume/camadas sem poluir o menu limpo).
	var piso := C.Malha.new()
	# Disco de pedra maior sob os aneis (a praca real e pavimentada).
	piso.cilindro(PF + Vector3(0, 0.4, 0), 8.7, 8.85, 0.18,
		Color(0.55, 0.52, 0.47), 44)
	piso.anel(PF + Vector3(0, 0.5, 0), 4.35, 5.45, Color(0.66, 0.2, 0.13), 52, 0.22, _rng)
	piso.anel(PF + Vector3(0, 0.505, 0), 5.45, 6.55, Color(0.82, 0.42, 0.13), 52, 0.2, _rng)
	piso.anel(PF + Vector3(0, 0.51, 0), 6.55, 7.85, Color(0.88, 0.66, 0.16), 52, 0.2, _rng)
	piso.anel(PF + Vector3(0, 0.495, 0), 3.55, 4.35, Color(0.3, 0.29, 0.27), 44, 0.25, _rng)
	# Caminhos azuis sinuosos (fitas de quads seguindo curva suave).
	for cfg: Array in [[0.55, 1.0], [3.6, -1.0]]:
		var ang_base: float = float(cfg[0])
		var curva_sinal: float = float(cfg[1])
		var anterior_esq := Vector3.ZERO
		var anterior_dir := Vector3.ZERO
		for passo: int in 15:
			var t: float = float(passo) / 14.0
			var r: float = lerpf(7.6, 15.6, t)
			var ang: float = ang_base + sin(t * 2.6) * 0.16 * curva_sinal
			var centro_p: Vector3 = PF + Vector3(cos(ang) * r, 0.47, sin(ang) * r)
			var tangente := Vector3(-sin(ang), 0, cos(ang))
			var esq: Vector3 = centro_p - tangente * 0.85
			var dir_p: Vector3 = centro_p + tangente * 0.85
			if passo > 0:
				var cor_azul: Color = Color(0.24, 0.44, 0.62).darkened(
					_rng.randf() * 0.18)
				piso.quad(anterior_esq, anterior_dir, dir_p, esq, cor_azul)
			anterior_esq = esq
			anterior_dir = dir_p
	var piso_mi: MeshInstance3D = piso.fechar("PracaCores",
		C.material_vertice("calcada", 0.94))
	piso_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piso_mi)

	# Pergolado vermelho (fotos): pilares, vigas, ripas, banco e
	# bougainvillea por cima.
	var perg := C.Malha.new()
	var cor_vermelho := Color(0.58, 0.16, 0.12)
	var centro_perg: Vector3 = PF + Vector3(cos(2.72) * 11.6, 0.37, sin(2.72) * 11.6)
	var base_perg := Basis(Vector3.UP, -2.72 + PI * 0.5)
	for px: float in [-2.6, 0.0, 2.6]:
		for pz: float in [-1.5, 1.5]:
			var p_base: Vector3 = centro_perg + base_perg * Vector3(px, 0, pz)
			perg.viga(p_base, p_base + Vector3(0, 2.7, 0), 0.09, cor_vermelho, 7)
			perg.caixa(p_base + Vector3(0, 0.12, 0), Vector3(0.42, 0.24, 0.42),
				Color(0.5, 0.48, 0.44), base_perg)
	for pz2: float in [-1.5, 1.5]:
		perg.viga(centro_perg + base_perg * Vector3(-3.1, 2.78, pz2),
			centro_perg + base_perg * Vector3(3.1, 2.78, pz2), 0.08, cor_vermelho, 6)
	for ripa: int in 11:
		var rx: float = -3.0 + float(ripa) * 0.6
		perg.caixa(centro_perg + base_perg * Vector3(rx, 2.94, 0),
			Vector3(0.14, 0.09, 3.9), cor_vermelho.darkened(0.08), base_perg)
	# Banco de concreto sob o pergolado + mesa.
	perg.caixa(centro_perg + Vector3(0, 0.48, 0), Vector3(2.6, 0.14, 0.6),
		Color(0.56, 0.53, 0.48), base_perg)
	for lado_b: float in [-1.05, 1.05]:
		perg.caixa(centro_perg + base_perg * Vector3(lado_b, 0.22, 0),
			Vector3(0.24, 0.44, 0.55), Color(0.5, 0.47, 0.43), base_perg)
	# Bougainvillea: massas de folha/flor sobre as ripas.
	for k: int in 7:
		var pos_b: Vector3 = centro_perg + base_perg * Vector3(
			_rng.randf_range(-2.8, 2.8), 3.15 + _rng.randf() * 0.35,
			_rng.randf_range(-1.6, 1.6))
		var cor_b: Color = Color(0.62, 0.2, 0.34) if k % 2 == 0 else Color(0.18, 0.36, 0.15)
		perg.esfera(pos_b, _rng.randf_range(0.55, 0.95), cor_b,
			Vector3(1.25, 0.55, 1.1), 10, 7)
	add_child(perg.fechar("PergoladoVermelho", C.material_vertice("generico", 0.9)))

	# Ciclovia vermelha da avenida (primeiro plano, fotos da Murilo):
	# faixa, meio-fio e tracejado branco.
	var ciclovia := C.Malha.new()
	ciclovia.caixa(Vector3(2, 0.045, 14.9), Vector3(96, 0.05, 2.3),
		Color(0.52, 0.2, 0.16))
	ciclovia.caixa(Vector3(2, 0.09, 13.68), Vector3(96, 0.16, 0.22),
		Color(0.6, 0.58, 0.54))
	ciclovia.caixa(Vector3(2, 0.09, 16.12), Vector3(96, 0.16, 0.22),
		Color(0.6, 0.58, 0.54))
	for i: int in 22:
		ciclovia.caixa(Vector3(-42.0 + float(i) * 4.2, 0.085, 14.9),
			Vector3(1.7, 0.02, 0.16), Color(0.8, 0.78, 0.7))
	var cic_mi: MeshInstance3D = ciclovia.fechar("CicloviaAvenida",
		C.material_vertice("asfalto", 0.95))
	cic_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cic_mi)

	# Vegetacao densa ao redor: fileira de arvores atras da praca e nas
	# laterais + arbustos fundidos (1 draw) + morro verde ao fundo.
	for i: int in 13:
		var x: float = -40.0 + float(i) * 6.8 + _rng.randf_range(-1.2, 1.2)
		_arvore(Vector3(x, 0, -27.5 + _rng.randf_range(-1.6, 1.6)),
			"flamboyant" if i % 5 == 2 else "copa", _rng.randf_range(1.15, 1.5))
	for pos_lat: Array in [[-27.0, -8.0], [-30.0, 4.0], [33.0, -10.0], [36.0, 3.0]]:
		_arvore(Vector3(float(pos_lat[0]), 0, float(pos_lat[1])), "copa",
			_rng.randf_range(1.2, 1.45))
	var arbustos := C.Malha.new()
	for i: int in 90:
		var ang_a: float = _rng.randf() * TAU
		var r_a: float = _rng.randf_range(16.5, 21.5)
		var pos_a: Vector3 = PF + Vector3(cos(ang_a) * r_a, 0.32, sin(ang_a) * r_a)
		if pos_a.z > PF.z + 6.0:
			continue  # arbusto so no fundo/laterais, nao na frente da camera
		arbustos.esfera(pos_a, _rng.randf_range(0.5, 1.05),
			Color(0.55, 0.8, 0.5).darkened(_rng.randf() * 0.3),
			Vector3(1.2, 0.72, 1.1), 8, 6)
	for i: int in 40:
		var pos_a2 := Vector3(_rng.randf_range(-42, 44), 0.3, _rng.randf_range(-30.5, -25.5))
		arbustos.esfera(pos_a2, _rng.randf_range(0.6, 1.2),
			Color(0.52, 0.78, 0.48).darkened(_rng.randf() * 0.3),
			Vector3(1.25, 0.75, 1.1), 8, 6)
	add_child(arbustos.fechar("ArbustosPraca", C.material_vertice("folhagem", 0.98)))
	# Morro/mata ao fundo (camada de profundidade atras dos predios).
	var morro := C.Malha.new()
	for i: int in 7:
		morro.esfera(Vector3(-72.0 + float(i) * 24.0, -3.0, -96.0 - float(i % 2) * 10.0),
			26.0, Color(0.42, 0.62, 0.42), Vector3(1.15, 0.34, 0.6), 12, 8)
	var morro_mi: MeshInstance3D = morro.fechar("MorroFundo",
		C.material_vertice("folhagem", 1.0), false)
	morro_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(morro_mi)
	# Moldura de primeiro plano: copa grande a esquerda da camera e
	# coqueiro a direita (volume sem tapar o farol).
	_arvore(Vector3(-17.5, 0, 11.5), "copa", 1.55)
	_arvore(Vector3(27.5, 0, 10.5), "coqueiro", 1.3)


func _montar_bancos_e_luminarias(_calcada: StandardMaterial3D) -> void:
	var madeira: StandardMaterial3D = _material("madeira_banco",
		Color(0.24, 0.15, 0.09), Color(0.4, 0.27, 0.16), Color(0.55, 0.39, 0.24),
		0.16, 71, Vector2(2.5, 1.0), 0.88, 0.0, 1.2)
	var ferro: StandardMaterial3D = _material("ferro_verde",
		Color(0.05, 0.09, 0.07), Color(0.1, 0.17, 0.13), Color(0.2, 0.26, 0.2),
		0.1, 73, Vector2(2.0, 2.0), 0.55, 0.55, 1.0)
	# Bancos em volta do passeio interno, olhando pro farol (um quebrado).
	for i: int in 6:
		var ang: float = 0.28 + TAU * float(i) / 6.0
		var pos: Vector3 = PF + Vector3(cos(ang) * 7.9, 0.37, sin(ang) * 7.9)
		var banco := Node3D.new()
		banco.name = "BancoPraca"
		banco.position = pos
		banco.rotation_degrees = Vector3(0, -rad_to_deg(ang) - 90.0, 0)
		add_child(banco)
		var quebrado: bool = i == 2
		if quebrado:
			banco.rotation_degrees.z = 5.0
		for k: int in 3:
			if quebrado and k == 1:
				# Ripado caído no gramado ao lado.
				_caixa(self, "RipaCaida", pos + Vector3(0.7, 0.05, 0.9),
					Vector3(1.9, 0.06, 0.16), madeira, Vector3(0, 32, 3))
				continue
			_caixa(banco, "Assento", Vector3(0, 0.46, -0.18 + float(k) * 0.18),
				Vector3(1.95, 0.06, 0.15), madeira)
		for k: int in 2:
			_caixa(banco, "Encosto", Vector3(0, 0.78 + float(k) * 0.24, 0.3 + float(k) * 0.05),
				Vector3(1.95, 0.15, 0.05), madeira, Vector3(-12, 0, 0))
		for lado: float in [-0.85, 0.85]:
			_caixa(banco, "PeBanco", Vector3(lado, 0.23, 0.0), Vector3(0.08, 0.46, 0.55), ferro)
			_caixa(banco, "ApoioEncosto", Vector3(lado, 0.62, 0.3), Vector3(0.07, 0.75, 0.07),
				ferro, Vector3(-12, 0, 0))

	# Luminárias da praça: poste de ferro, braço curvo, globo aceso quente.
	# Só 3 têm OmniLight de verdade (custo mobile); as outras são emissivas
	# com halo — e uma pisca, defeito pós-bomba.
	var angulos: Array = [0.15, 1.2, 2.25, 3.3, 4.35, 5.4]
	for idx: int in angulos.size():
		var ang: float = float(angulos[idx])
		var pos: Vector3 = PF + Vector3(cos(ang) * 13.9, 0.37, sin(ang) * 13.9)
		var poste := Node3D.new()
		poste.name = "LuminariaPraca"
		poste.position = pos
		poste.rotation_degrees = Vector3(0, -rad_to_deg(ang) + 90.0, 0)
		if idx == 4:
			poste.rotation_degrees.z = 4.5  # poste entortado pela onda de choque
		add_child(poste)
		_cilindro(poste, "BasePoste", Vector3(0, 0.3, 0), 0.16, 0.24, 0.6, ferro, Vector3.ZERO, 10)
		_cilindro(poste, "Poste", Vector3(0, 2.5, 0), 0.055, 0.085, 4.4, ferro, Vector3.ZERO, 10)
		_cilindro(poste, "Braco", Vector3(0, 4.82, -0.55), 0.04, 0.04, 1.35, ferro,
			Vector3(78, 0, 0), 8)
		_cilindro(poste, "Chapeu", Vector3(0, 5.06, -1.18), 0.08, 0.34, 0.22, ferro,
			Vector3.ZERO, 12)
		var piscante: bool = idx == 1
		var bulbo_mat := StandardMaterial3D.new()
		bulbo_mat.albedo_color = Color(1.0, 0.82, 0.55)
		bulbo_mat.emission_enabled = true
		bulbo_mat.emission = Color(1.0, 0.74, 0.42)
		bulbo_mat.emission_energy_multiplier = 2.6
		_esfera(poste, "GloboLuminaria", Vector3(0, 4.88, -1.18), 0.17, bulbo_mat,
			Vector3(1, 1.15, 1), 12)
		var halo_mi: MeshInstance3D = _halo(poste, Vector3(0, 4.88, -1.18), 2.1,
			Color(1.0, 0.76, 0.45, 0.42))
		if piscante:
			_lampada_piscante_mat = bulbo_mat
			_lampada_piscante_glow = halo_mi.material_override as StandardMaterial3D
		if idx in [0, 1, 5]:
			var luz := OmniLight3D.new()
			luz.name = "LuzLuminaria"
			luz.position = Vector3(0, 4.8, -1.18)
			luz.light_color = Color(1.0, 0.74, 0.45)
			luz.light_energy = 0.95
			luz.omni_range = 12.0
			luz.omni_attenuation = 1.15
			poste.add_child(luz)
			if piscante:
				_lampada_piscante_luz = luz


func _montar_arvores_praca() -> void:
	# Árvores da praça: copas vivas balançando, coqueiros, duas mortas
	# (galhos secos) — a praça sobreviveu, mas não inteira.
	var posicoes: Array = [
		[0.85, 11.6, "copa"], [2.35, 12.2, "coqueiro"], [2.5, 11.2, "copa"],
		[3.05, 12.6, "morta"], [3.85, 11.4, "copa"], [4.55, 12.3, "coqueiro"],
		[5.25, 11.5, "copa"], [5.95, 12.5, "copa"], [2.05, 10.4, "morta"],
	]
	for item: Array in posicoes:
		var ang: float = float(item[0])
		var r: float = float(item[1])
		var tipo: String = String(item[2])
		var pos: Vector3 = PF + Vector3(cos(ang) * r, 0.36, sin(ang) * r)
		_arvore(pos, tipo, _rng.randf_range(0.8, 1.05))
	# Moldura lateral fora da ilha (primeiro plano, sem tapar o farol).
	_arvore(Vector3(-19.5, 0.0, -3.0), "copa", 1.35)
	_arvore(Vector3(28.5, 0.0, 1.5), "coqueiro", 1.15)
	_arvore(Vector3(-24.0, 0.0, -20.0), "morta", 1.1)


func _arvore(pos: Vector3, tipo: String, escala: float) -> void:
	# Modelo profissional do construtor: tronco com galhos + copa de
	# cards de folhas (vento no shader). Copa registrada p/ balanco.
	var modelo: Dictionary = C.modelo_arvore(tipo, _rng.randi_range(1, 99999),
		tipo != "morta", escala)
	var arvore := modelo["raiz"] as Node3D
	arvore.position = pos
	arvore.rotation_degrees = Vector3(0, _rng.randf_range(0, 360), 0)
	add_child(arvore)
	_copas.append({"no": modelo["copa"], "fase": _rng.randf() * TAU,
		"amp": 0.04 if tipo == "coqueiro" else 0.026})


func _montar_placa_praca(concreto: StandardMaterial3D) -> void:
	# Placa da praça no acesso da câmera, levemente torta.
	var pos := Vector3(-8.8, 0.0, 5.2)
	for lado: float in [-1.25, 1.25]:
		_cilindro(self, "PePlaca", pos + Vector3(lado * cos(deg_to_rad(-16.0)), 0.65,
			-lado * sin(deg_to_rad(-16.0))), 0.045, 0.045, 1.3,
			_mat_simples(Color(0.3, 0.32, 0.34), 0.45, 0.6), Vector3(0, 0, 2.5), 8)
	C.placa(self, String(C.NOMES["praca_farol"]), pos + Vector3(0, 1.5, 0), -16.0, 54,
		Color(0.93, 0.9, 0.82), Color(0.1, 0.22, 0.3))
	_caixa(self, "BasePlaca", pos + Vector3(0, 0.1, 0), Vector3(3.6, 0.2, 0.7), concreto,
		Vector3(0, -16, 0))


func _montar_carro_queimado() -> void:
	# Carros modelo do construtor: queimado na rotatoria (historia sem
	# texto) + hatch inteiro abandonado do outro lado (volume/primeiro
	# plano), roda solta encostada no meio-fio.
	var carro: Node3D = C.modelo_carro(Color(0.4, 0.4, 0.42), true, 0.85, 41)
	carro.position = Vector3(23.5, 0.02, -3.5)
	carro.rotation_degrees = Vector3(0, -38, 1.5)
	add_child(carro)
	var carro2: Node3D = C.modelo_carro(Color(0.62, 0.63, 0.65), false, 0.55, 42)
	carro2.position = Vector3(-19.5, 0.02, 8.5)
	carro2.rotation_degrees = Vector3(0, 168, 0)
	add_child(carro2)
	var pneu: StandardMaterial3D = _mat_simples(Color(0.05, 0.05, 0.055), 0.95)
	_cilindro(self, "RodaSolta", Vector3(20.6, 0.34, 0.8), 0.34, 0.34, 0.24, pneu,
		Vector3(90, 20, 0), 14)


func _montar_postes_fios() -> void:
	# Postes de energia atrás da praça com fios em catenária; um caído
	# arrastando o fio baixo sobre a rua.
	var poste_mat: StandardMaterial3D = _material("poste_concreto",
		Color(0.3, 0.3, 0.3), Color(0.46, 0.46, 0.45), Color(0.6, 0.6, 0.58),
		0.08, 101, Vector2(1.5, 4.0), 0.95, 0.0, 1.4)
	var xs: Array = [-30.0, -14.0, 2.0, 18.0, 34.0]
	var topos: Array = []
	for idx: int in xs.size():
		var x: float = float(xs[idx])
		var inclinacao: float = 7.0 if idx == 3 else _rng.randf_range(-1.2, 1.2)
		var poste := Node3D.new()
		poste.name = "PosteEnergia"
		poste.position = Vector3(x, 0, -27.6)
		poste.rotation_degrees = Vector3(0, 0, inclinacao)
		add_child(poste)
		_cilindro(poste, "Poste", Vector3(0, 3.6, 0), 0.11, 0.16, 7.2, poste_mat, Vector3.ZERO, 10)
		_caixa(poste, "Cruzeta", Vector3(0, 6.85, 0), Vector3(1.7, 0.12, 0.12), poste_mat)
		if idx == 1:
			_cilindro(poste, "Transformador", Vector3(0.55, 6.0, 0), 0.42, 0.42, 1.1,
				_mat_simples(Color(0.32, 0.36, 0.38), 0.5, 0.55), Vector3.ZERO, 12)
		topos.append(Vector3(x - sin(deg_to_rad(inclinacao)) * 6.85,
			cos(deg_to_rad(inclinacao)) * 6.85, -27.6))
	for idx: int in topos.size() - 1:
		var a: Vector3 = topos[idx] as Vector3
		var b: Vector3 = topos[idx + 1] as Vector3
		for fio_z: float in [-0.7, 0.0, 0.7]:
			var queda: float = 1.5 if idx == 2 else 0.85
			for seg: int in 9:
				var t0: float = float(seg) / 9.0
				var t1: float = float(seg + 1) / 9.0
				var p0: Vector3 = a.lerp(b, t0) + Vector3(0, -sin(t0 * PI) * queda, fio_z)
				var p1: Vector3 = a.lerp(b, t1) + Vector3(0, -sin(t1 * PI) * queda, fio_z)
				var meio: Vector3 = (p0 + p1) * 0.5
				var comp: float = p0.distance_to(p1)
				var ang_z: float = atan2(p1.y - p0.y, p1.x - p0.x)
				_instanciar("fio", Transform3D(
					Basis(Vector3.BACK, ang_z).scaled(Vector3(comp + 0.04, 0.028, 0.028)), meio))


# ============================================================ O FAROL
func _montar_farol() -> void:
	# Farol REAL das fotos do usuario (01:09): trelica metalica preta/
	# branca sobre pernas, tambor cilindrico branco elevado, coluna
	# central, galeria e cupula branca — modelo fundido do construtor
	# (5 draws). Destruido: inclinacao leve + contraventos faltando.
	# Feixe/vento/violino aprovados intactos.
	var modelo: Dictionary = C.modelo_farol(17.5, 0.42, 7)
	var farol := modelo["raiz"] as Node3D
	farol.position = PF + Vector3(0, 0.47, 0)
	farol.rotation_degrees = Vector3(0.8, 12.0, -1.5)
	add_child(farol)
	_lampada_farol_mat = modelo["lampada_mat"] as StandardMaterial3D
	var altura_lanterna: float = float(modelo["altura_lanterna"])
	var halo_mi: MeshInstance3D = _halo(farol, Vector3(0, altura_lanterna, 0), 4.6,
		Color(1.0, 0.85, 0.58, 0.36))
	_glow_farol_mat = halo_mi.material_override as StandardMaterial3D

	# Trecho de trelica caido no gramado + escombros ao redor da base.
	var trecho := C.Malha.new()
	var cor_trecho := Color(0.12, 0.12, 0.13)
	for i: int in 4:
		var ang_t: float = TAU * float(i) / 4.0
		trecho.viga(Vector3(cos(ang_t) * 0.85, 0, sin(ang_t) * 0.85),
			Vector3(cos(ang_t) * 0.6, 3.4, sin(ang_t) * 0.6), 0.06, cor_trecho, 6)
		var ang_t2: float = TAU * float(i + 1) / 4.0
		trecho.viga(Vector3(cos(ang_t) * 0.85, 0.1, sin(ang_t) * 0.85),
			Vector3(cos(ang_t2) * 0.62, 3.3, sin(ang_t2) * 0.62), 0.035, cor_trecho, 5)
	var trecho_mi: MeshInstance3D = trecho.fechar("TrechoTrelicaCaido",
		C.material_vertice("metal_ferrugem", 0.55, 0.5))
	trecho_mi.position = PF + Vector3(7.6, 0.75, 5.2)
	trecho_mi.rotation_degrees = Vector3(84, 28, 0)
	add_child(trecho_mi)
	for k: int in 26:
		var ang_e: float = _rng.randf() * TAU
		var r_e: float = _rng.randf_range(4.2, 10.5)
		var tam: float = _rng.randf_range(0.3, 1.15)
		_instanciar("pedra", Transform3D(
			Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-16, 16)),
				_rng.randf() * TAU, deg_to_rad(_rng.randf_range(-12, 12))))
				.scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
			PF + Vector3(cos(ang_e) * r_e, 0.42 + tam * 0.16, sin(ang_e) * r_e)),
			Color(0.5, 0.48, 0.45).darkened(_rng.randf_range(0.0, 0.35)), true)

	_montar_feixe(altura_lanterna - 1.15)


func _shader_feixe() -> Shader:
	# Volumetria convincente sem custo de Forward+: cone aditivo com fade
	# axial (forte na lâmpada, some longe), fade de borda por fresnel
	# (silhueta macia) e fade perto da câmera (sem estourar a tela quando
	# o feixe varre por cima dela).
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.88, 0.62, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.16;
uniform float comprimento = 38.0;
varying float axial;
varying vec2 uv_local;
void vertex() {
	axial = clamp(VERTEX.y / comprimento + 0.5, 0.0, 1.0);
	uv_local = UV;
}
void fragment() {
	// Silhueta macia e larga (pow 1.55, nao 2.3): o volume le como
	// poeira iluminada, nao como faixa branca dura no centro do cone.
	float fresnel = abs(dot(normalize(NORMAL), normalize(VIEW)));
	// Piso de 0.22: olhando ao longo do eixo (feixe vindo pra camera)
	// o fresnel zera e o cone sumia; o piso mantem o volume legivel
	// sem rim duro (a queda axial/estria amacia a silhueta).
	float borda = 0.22 + 0.78 * pow(fresnel, 1.35);
	// Queda axial mais longa + teto junto a lampada (sem disco quente
	// estourado na origem) e estrias lentas de poeira quebrando a
	// superficie lisa (43.98 = 7 ciclos exatos: sem emenda no UV).
	float queda = pow(axial, 1.45) * (1.0 - 0.3 * smoothstep(0.9, 1.0, axial));
	float estria = 0.94 + 0.12 * sin(uv_local.x * 43.98 + axial * 9.0 - TIME * 0.3)
		* sin(axial * 22.0 + TIME * 0.2);
	float perto = smoothstep(1.5, 10.0, length(VERTEX));
	ALBEDO = cor.rgb;
	ALPHA = intensidade * borda * queda * estria * perto;
}
"""
	return shader


func _montar_feixe(altura_torre: float) -> void:
	# Feixe girando: 2 cones aninhados com shader + SpotLight de verdade
	# varrendo praça/prédios + poeira brilhando dentro do cone.
	_feixe = Node3D.new()
	_feixe.name = "FeixeFarol"
	_feixe.position = PF + Vector3(0.55, 0.47 + altura_torre + 1.15, 0.0)
	_feixe.rotation_degrees = Vector3(0, 38.0, 0)
	add_child(_feixe)
	var shader: Shader = _shader_feixe()
	var comprimento: float = 38.0
	var cones: Array = [
		[0.34, 5.2, 0.09],   # externo, largo e tênue
		[0.2, 2.9, 0.13],    # núcleo mais denso
	]
	for dados: Array in cones:
		var cone := CylinderMesh.new()
		cone.top_radius = float(dados[0])
		cone.bottom_radius = float(dados[1])
		cone.height = comprimento
		cone.radial_segments = 24
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("intensidade", float(dados[2]))
		mat.set_shader_parameter("comprimento", comprimento)
		var mi := MeshInstance3D.new()
		mi.name = "ConeFeixe"
		mi.mesh = cone
		mi.material_override = mat
		# Topo estreito (+Y local) encostado na lâmpada, boca larga longe,
		# inclinado levemente pra baixo: varre o chão da praça.
		mi.position = Vector3(0, 0, -comprimento * 0.5)
		mi.rotation_degrees = Vector3(83.5, 0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_feixe.add_child(mi)
		_cones_feixe.append({"mat": mat, "base": float(dados[2])})
	_spot_farol = SpotLight3D.new()
	_spot_farol.name = "SpotFarol"
	_spot_farol.light_color = Color(1.0, 0.88, 0.66)
	_spot_farol.light_energy = 2.75
	_spot_farol.spot_range = 58.0
	_spot_farol.spot_angle = 11.5
	_spot_farol.spot_attenuation = 1.0
	_spot_farol.shadow_enabled = true
	_spot_farol.rotation_degrees = Vector3(-6.5, 0, 0)
	_feixe.add_child(_spot_farol)
	_brilho_farol = OmniLight3D.new()
	_brilho_farol.name = "BrilhoLanterna"
	_brilho_farol.light_color = Color(1.0, 0.86, 0.6)
	_brilho_farol.light_energy = 1.3
	_brilho_farol.omni_range = 9.0
	_brilho_farol.omni_attenuation = 1.1
	_feixe.add_child(_brilho_farol)
	# Poeira dentro do feixe (coords locais: gira junto com o cone).
	var poeira := GPUParticles3D.new()
	poeira.name = "PoeiraFeixe"
	poeira.amount = 110
	poeira.lifetime = 4.5
	poeira.local_coords = true
	poeira.position = Vector3(0, -0.8, -15.0)
	poeira.visibility_aabb = AABB(Vector3(-8, -8, -24), Vector3(16, 16, 48))
	var processo := ParticleProcessMaterial.new()
	processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	processo.emission_box_extents = Vector3(2.0, 2.0, 14.0)
	processo.direction = Vector3(0.15, -0.05, -1.0)
	processo.spread = 14.0
	processo.initial_velocity_min = 0.25
	processo.initial_velocity_max = 0.8
	processo.gravity = Vector3(0.06, -0.05, 0.0)
	processo.scale_min = 0.5
	processo.scale_max = 1.4
	processo.color = Color(1.0, 0.9, 0.68, 0.55)
	poeira.process_material = processo
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	var mat_poeira := StandardMaterial3D.new()
	mat_poeira.albedo_color = Color(1.0, 0.9, 0.68, 0.62)
	mat_poeira.albedo_texture = _tex_radial()
	mat_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poeira.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_poeira.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_poeira.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_poeira.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat_poeira
	poeira.draw_pass_1 = quad
	poeira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	poeira.add_to_group("particulas")
	_feixe.add_child(poeira)


# ============================================================ OS PRÉDIOS
func _montar_predios() -> void:
	# Camada da frente: casas/comércio baixos do outro lado da rotatória.
	_casa_baixa(Vector3(-26, 0, -33), 4.0, Color(0.72, 0.62, 0.48), 0.15)
	_casa_baixa(Vector3(-15.5, 0, -33.5), -3.0, Color(0.55, 0.64, 0.6), 0.3)
	_casa_baixa(Vector3(24, 0, -33), -5.0, Color(0.7, 0.55, 0.46), 0.55)
	_casa_baixa(Vector3(34.5, 0, -33.5), 3.0, Color(0.62, 0.6, 0.52), 0.2)
	# Blocos de 4 pavimentos tipo Conjunto Augusto Franco atrás do farol
	# (sem caixa d'água aparente, como o usuário mandou): fachada texturizada
	# desbotada, janelas em grade (vidro/acesas/quebradas), sacadas, ar-
	# condicionado, varais com roupa, antenas, caixa de escada, platibanda.
	_bloco(Vector3(-37, 0, -44), 5.0, Color(0.62, 0.54, 0.44), 0.25)
	_bloco(Vector3(-19.5, 0, -45), -2.0, Color(0.42, 0.58, 0.5), 0.12)
	_bloco(Vector3(-2, 0, -44.5), 1.5, Color(0.68, 0.5, 0.44), 0.3)
	_bloco(Vector3(15.5, 0, -45), -3.5, Color(0.48, 0.56, 0.66), 0.62)  # o mais atingido
	_bloco(Vector3(33, 0, -44), 4.0, Color(0.72, 0.6, 0.38), 0.18)
	# Moldura lateral: blocos nas pontas, de frente pra praça.
	_bloco(Vector3(-36, 0, -17), 74.0, Color(0.64, 0.56, 0.48), 0.35)
	_bloco(Vector3(40, 0, -19), -70.0, Color(0.56, 0.6, 0.56), 0.22)
	# Silhuetas urbanas ao fundo: torres mais altas e escuras, janelas
	# esparsas acesas, antenas e luz de aviação piscando na mais alta.
	_torre(Vector3(-32, 0, -63), 19.0, 20.0, false)
	_torre(Vector3(-9, 0, -66), 26.0, 22.0, true)
	_torre(Vector3(14, 0, -64), 21.0, 19.0, false)
	_torre(Vector3(36, 0, -66), 29.0, 23.0, false)
	_torre(Vector3(-52, 0, -58), 16.0, 17.0, false)
	_torre(Vector3(55, 0, -60), 18.0, 18.0, false)
	# Torres altas das fotos flanqueando a praca: branco/azul a direita,
	# verde/branco atras, bege a esquerda (mais volume e escala real).
	_torre(Vector3(41, 0, -41), 34.0, 17.0, false,
		Color(0.78, 0.79, 0.78), Color(0.13, 0.3, 0.52))
	_torre(Vector3(24, 0, -56), 30.0, 21.0, false,
		Color(0.8, 0.81, 0.79), Color(0.16, 0.44, 0.3))
	_torre(Vector3(-41, 0, -40), 29.0, 16.0, false,
		Color(0.72, 0.68, 0.6), Color(0.42, 0.4, 0.36))


func _janela_mundo(base: Basis, origem: Vector3, local: Vector3, escala: Vector3,
		tipo: String, rot_local_y: float = 0.0) -> void:
	var basis_local: Basis = Basis(Vector3.UP, rot_local_y).scaled(escala)
	_instanciar(tipo, Transform3D(base * basis_local, origem + base * local))


func _bloco(pos: Vector3, rot_y: float, cor: Color, dano: float) -> void:
	var largura: float = 16.0
	var altura: float = 12.0
	var profundidade: float = 8.0
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	if dano > 0.5:
		base = Basis.from_euler(Vector3(0.012, deg_to_rad(rot_y), 0.02))
	var bloco := Node3D.new()
	bloco.name = "BlocoAugustoFranco"
	bloco.position = pos
	bloco.basis = base
	add_child(bloco)
	# Fachada a ~45m da câmera: 128² com frequência dobrada mantém o mesmo
	# padrão do 256² (frequência × tamanho constante) por 1/4 dos bytes.
	var fachada: StandardMaterial3D = _material("fachada_" + cor.to_html(false),
		cor.darkened(0.2), cor.darkened(0.06), cor.lightened(0.08),
		0.06, 120 + int(cor.r * 97.0), Vector2(3.2, 2.4), 0.94, 0.0, 0.75, 128)
	var laje_mat: StandardMaterial3D = _material("laje",
		Color(0.3, 0.28, 0.26), Color(0.46, 0.43, 0.4), Color(0.6, 0.57, 0.52),
		0.06, 131, Vector2(4.0, 4.0), 0.96, 0.0, 1.6)
	_caixa(bloco, "Corpo", Vector3(0, altura * 0.5, 0),
		Vector3(largura, altura, profundidade), fachada)
	# Faixas horizontais entre pavimentos + rodapé escuro de fuligem/terra.
	for andar: int in 4:
		_janela_mundo(base, pos, Vector3(0, 0.25 + float(andar) * 2.95, profundidade * 0.5 + 0.03),
			Vector3(largura + 0.06, 0.2, 0.08), "sacada")
	_caixa(bloco, "Rodape", Vector3(0, 0.45, profundidade * 0.5 + 0.02),
		Vector3(largura + 0.04, 0.9, 0.06), _mat_simples(cor.darkened(0.42), 0.97))
	# Laje com platibanda (SEM caixa d'água) + caixa de escada + canos.
	_caixa(bloco, "Laje", Vector3(0, altura + 0.22, 0),
		Vector3(largura + 0.7, 0.45, profundidade + 0.7), laje_mat,
		Vector3(dano * 2.2, 0, dano * 1.4))
	for lado: float in [-1.0, 1.0]:
		_janela_mundo(base, pos, Vector3(lado * (largura * 0.5 + 0.2), altura + 0.75, 0),
			Vector3(0.24, 0.65, profundidade + 0.5), "sacada")
		_janela_mundo(base, pos, Vector3(0, altura + 0.75, lado * (profundidade * 0.5 + 0.2)),
			Vector3(largura + 0.5, 0.65, 0.24), "sacada")
	_caixa(bloco, "CaixaEscada", Vector3(-largura * 0.28, altura + 1.05, -0.6),
		Vector3(3.4, 2.1, 3.2), fachada)
	_caixa(bloco, "PortaEscada", Vector3(-largura * 0.28, altura + 0.85, 1.04),
		Vector3(0.95, 1.7, 0.07), _mat_simples(Color(0.16, 0.17, 0.19), 0.6, 0.4))
	for k: int in 3:
		_janela_mundo(base, pos,
			Vector3(_rng.randf_range(-6.5, 6.5), altura + 0.95, _rng.randf_range(-3.0, 3.0)),
			Vector3(2.6, 1.0, 2.6), "antena")
	# Antenas de TV nos telhados (algumas tombadas).
	for k: int in 5:
		var local := Vector3(_rng.randf_range(-7.2, 7.2), altura + 1.15, _rng.randf_range(-3.2, 3.2))
		var tomba: float = _rng.randf_range(0.5, 1.0) if _rng.randf() < dano else 0.0
		var basis_ant: Basis = Basis.from_euler(Vector3(tomba * 0.9, _rng.randf() * TAU, tomba * 0.5)) \
			.scaled(Vector3(1.0, _rng.randf_range(1.7, 2.6), 1.0))
		_instanciar("antena", Transform3D(base * basis_ant, pos + base * local))
		# Travessas da antena.
		for t: int in 2:
			var local_t: Vector3 = local + Vector3(0, 0.55 + float(t) * 0.5, 0)
			_janela_mundo(base, pos, local_t, Vector3(0.85 - float(t) * 0.25, 0.03, 0.03),
				"fio", _rng.randf() * PI)
	# Entrada do bloco: vão escuro, marquise, degraus, luzinha de portaria.
	_caixa(bloco, "Entrada", Vector3(0, 1.25, profundidade * 0.5 + 0.04),
		Vector3(1.9, 2.5, 0.1), _mat_simples(Color(0.07, 0.07, 0.08), 0.95))
	_janela_mundo(base, pos, Vector3(0, 2.72, profundidade * 0.5 + 0.55),
		Vector3(2.7, 0.14, 1.15), "sacada")
	_janela_mundo(base, pos, Vector3(0, 0.14, profundidade * 0.5 + 0.7),
		Vector3(2.4, 0.28, 1.3), "sacada")
	var portaria := StandardMaterial3D.new()
	portaria.albedo_color = Color(1.0, 0.8, 0.5)
	portaria.emission_enabled = true
	portaria.emission = Color(1.0, 0.72, 0.4)
	portaria.emission_energy_multiplier = 2.0 if dano < 0.5 else 0.25
	_esfera(bloco, "LuzPortaria", Vector3(1.35, 2.45, profundidade * 0.5 + 0.18), 0.09,
		portaria, Vector3.ONE, 10)

	# Janelas da fachada (grade 6x4) + laterais esparsas.
	var cores_roupa: Array = [Color(0.75, 0.72, 0.68), Color(0.5, 0.62, 0.78),
		Color(0.78, 0.45, 0.4), Color(0.55, 0.7, 0.5), Color(0.85, 0.75, 0.45)]
	for andar: int in 4:
		for janela: int in 6:
			var jx: float = -6.6 + float(janela) * 2.65
			var jy: float = 1.95 + float(andar) * 2.95
			var jz: float = profundidade * 0.5
			_janela_mundo(base, pos, Vector3(jx, jy, jz + 0.025),
				Vector3(1.44, 1.64, 0.05), "moldura")
			var sorte: float = _rng.randf()
			var tipo: String
			if sorte < dano * 0.75:
				tipo = "janela_quebrada"
			elif sorte < dano * 0.75 + 0.1:
				tipo = "janela_acesa"
			elif sorte < dano * 0.75 + 0.135:
				tipo = "janela_acesa_fria"
			else:
				tipo = "janela_vidro"
			_janela_mundo(base, pos, Vector3(jx, jy, jz + 0.06),
				Vector3(1.26, 1.46, 0.06), tipo)
			# Mancha de infiltração escorrendo sob algumas janelas.
			if _rng.randf() < 0.3:
				_janela_mundo(base, pos, Vector3(jx + _rng.randf_range(-0.2, 0.2),
					jy - 1.15, jz + 0.035), Vector3(0.55, 0.95, 0.03), "mancha")
			# Ar-condicionado pingando / sacada com varal em alguns apartamentos.
			if _rng.randf() < 0.34:
				_janela_mundo(base, pos, Vector3(jx + 0.55, jy - 1.02, jz + 0.2),
					Vector3(0.78, 0.56, 0.34), "ar_condicionado")
			if andar > 0 and _rng.randf() < 0.3:
				_janela_mundo(base, pos, Vector3(jx, jy - 0.85, jz + 0.42),
					Vector3(1.7, 0.1, 0.85), "sacada")
				_janela_mundo(base, pos, Vector3(jx, jy - 0.42, jz + 0.82),
					Vector3(1.7, 0.07, 0.06), "sacada")
				for lado_s: float in [-0.82, 0.82]:
					_janela_mundo(base, pos, Vector3(jx + lado_s, jy - 0.42, jz + 0.45),
						Vector3(0.06, 0.07, 0.8), "sacada")
				if _rng.randf() < 0.55:
					for peca: int in _rng.randi_range(2, 4):
						var local_r := Vector3(jx - 0.55 + float(peca) * 0.38,
							jy - 0.62, jz + 0.8)
						_instanciar("roupa", Transform3D(
							base * Basis(Vector3.UP, _rng.randf_range(-0.14, 0.14))
								.scaled(Vector3(0.34, _rng.randf_range(0.4, 0.62), 0.03)),
							pos + base * local_r),
							cores_roupa[_rng.randi() % cores_roupa.size()] as Color, true)
	# Janelas laterais (vistas de esguelha nos blocos da moldura).
	for lado: float in [-1.0, 1.0]:
		for andar: int in 4:
			for janela: int in 3:
				var lz: float = -2.6 + float(janela) * 2.6
				var ly: float = 1.95 + float(andar) * 2.95
				var tipo2: String = "janela_quebrada" if _rng.randf() < dano * 0.7 \
					else ("janela_acesa" if _rng.randf() < 0.14 else "janela_vidro")
				_janela_mundo(base, pos, Vector3(lado * (largura * 0.5 + 0.05), ly, lz),
					Vector3(1.15, 1.4, 0.06), tipo2, PI * 0.5)
	# Dano: fuligem subindo da base, laje de canto caída e entulho na frente.
	if dano > 0.35:
		for k: int in 7:
			_janela_mundo(base, pos,
				Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(1.2, 4.6),
					profundidade * 0.5 + 0.04),
				Vector3(_rng.randf_range(1.2, 2.6), _rng.randf_range(2.0, 4.2), 0.04), "mancha")
		var frente: Vector3 = pos + base * Vector3(2.5, 0, profundidade * 0.5 + 3.2)
		_caixa(self, "LajeCaida", frente + Vector3(0, 0.55, 0), Vector3(4.6, 0.32, 3.2),
			laje_mat, Vector3(9, rot_y + 14.0, 6))
		for k: int in 16:
			var tam: float = _rng.randf_range(0.35, 1.3)
			var local_e := Vector3(_rng.randf_range(-7.5, 7.5), tam * 0.2,
				profundidade * 0.5 + _rng.randf_range(0.8, 4.6))
			_instanciar("pedra", Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-18, 18)),
					_rng.randf() * TAU, deg_to_rad(_rng.randf_range(-14, 14))))
					.scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
				pos + base * local_e),
				Color(0.48, 0.45, 0.42).darkened(_rng.randf_range(0.0, 0.35)), true)
	# Uma janela com TV ligada cintilando (vida teimosa dentro do bloco).
	if dano < 0.4:
		var tv_mat := StandardMaterial3D.new()
		tv_mat.albedo_color = Color(0.62, 0.76, 0.95)
		tv_mat.emission_enabled = true
		tv_mat.emission = Color(0.55, 0.72, 1.0)
		tv_mat.emission_energy_multiplier = 1.4
		var local_tv := Vector3(-6.6 + float(_rng.randi() % 6) * 2.65,
			1.95 + float(_rng.randi_range(1, 3)) * 2.95, profundidade * 0.5 + 0.09)
		_caixa(bloco, "JanelaTV", local_tv, Vector3(1.1, 1.3, 0.05), tv_mat)
		_tv_materiais.append(tv_mat)


func _torre(pos: Vector3, altura: float, largura: float, com_aviacao: bool,
		cor_base: Color = Color(0.24, 0.27, 0.34), cor_faixa: Color = Color(0.16, 0.3, 0.48)) -> void:
	var profundidade: float = 12.0
	var rot_y: float = _rng.randf_range(-4.0, 4.0)
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	var torre := Node3D.new()
	torre.name = "TorreFundo"
	torre.position = pos
	torre.basis = base
	add_child(torre)
	var tom: float = _rng.randf_range(0.0, 0.05)
	var corpo_cor: Color = cor_base.lightened(tom)
	# Torre de fundo a ~65-85m: idem fachada, 128²/frequência dobrada.
	var fachada: StandardMaterial3D = _material("torre_" + str(int(pos.x)),
		corpo_cor.darkened(0.35), corpo_cor, corpo_cor.lightened(0.16),
		0.08, 140 + int(pos.x), Vector2(3.0, 4.0), 0.92, 0.0, 1.1, 128)
	_caixa(torre, "CorpoTorre", Vector3(0, altura * 0.5, 0),
		Vector3(largura, altura, profundidade), fachada)
	_caixa(torre, "TopoTorre", Vector3(0, altura + 0.5, 0),
		Vector3(largura * 0.55, 1.0, profundidade * 0.6), fachada)
	# Faixas verticais de cor (torres branco/azul e verde/branco das
	# fotos) + fileiras de sacada: volume na fachada sem custo alto.
	var faixa_mat: StandardMaterial3D = _material("faixa_" + cor_faixa.to_html(false),
		cor_faixa.darkened(0.25), cor_faixa, cor_faixa.lightened(0.12),
		0.07, 145, Vector2(1.2, 5.0), 0.9, 0.0, 0.9, 128)
	for fx: float in [-0.36, 0.0, 0.36]:
		_caixa(torre, "FaixaTorre", Vector3(fx * largura, altura * 0.5,
			profundidade * 0.5 + 0.06), Vector3(largura * 0.17, altura, 0.14), faixa_mat)
	for andar_f: int in int(altura / 3.0):
		_janela_mundo(base, pos, Vector3(0, 1.05 + float(andar_f) * 3.0,
			profundidade * 0.5 + 0.28), Vector3(largura * 0.92, 0.14, 0.55), "sacada")
	# Grade de janelas esparsa: maioria escura, algumas acesas (gente ficou).
	var andares: int = int(altura / 3.0)
	var colunas: int = int(largura / 2.4)
	for andar: int in andares:
		for janela: int in colunas:
			var jx: float = -largura * 0.5 + 1.4 + float(janela) * 2.4
			var jy: float = 2.0 + float(andar) * 3.0
			var sorte: float = _rng.randf()
			var tipo: String = "janela_quebrada"
			if sorte < 0.09:
				tipo = "janela_acesa"
			elif sorte < 0.13:
				tipo = "janela_acesa_fria"
			elif sorte < 0.45:
				tipo = "janela_vidro"
			_janela_mundo(base, pos, Vector3(jx, jy, profundidade * 0.5 + 0.05),
				Vector3(1.35, 1.6, 0.06), tipo)
	for k: int in 4:
		var local := Vector3(_rng.randf_range(-largura * 0.4, largura * 0.4),
			altura + 1.6, _rng.randf_range(-3.5, 3.5))
		_instanciar("antena", Transform3D(
			base * Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))
				.scaled(Vector3(1.4, _rng.randf_range(2.4, 3.6), 1.4)),
			pos + base * local))
	if com_aviacao:
		_aviacao_mat = StandardMaterial3D.new()
		_aviacao_mat.albedo_color = Color(1.0, 0.16, 0.12)
		_aviacao_mat.emission_enabled = true
		_aviacao_mat.emission = Color(1.0, 0.12, 0.08)
		_aviacao_mat.emission_energy_multiplier = 2.6
		_esfera(torre, "LuzAviacao", Vector3(0, altura + 2.6, 0), 0.22, _aviacao_mat,
			Vector3.ONE, 10)
		_cilindro(torre, "MastroAviacao", Vector3(0, altura + 1.7, 0), 0.04, 0.05, 1.7,
			_mat_simples(Color(0.3, 0.31, 0.34), 0.5, 0.5), Vector3.ZERO, 6)


func _casa_baixa(pos: Vector3, rot_y: float, cor: Color, dano: float) -> void:
	var base := Basis(Vector3.UP, deg_to_rad(rot_y))
	var casa := Node3D.new()
	casa.name = "CasaBaixa"
	casa.position = pos
	casa.basis = base
	add_child(casa)
	var parede: StandardMaterial3D = _material("casa_" + cor.to_html(false),
		cor.darkened(0.32), cor, cor.lightened(0.12),
		0.055, 150 + int(cor.g * 89.0), Vector2(2.6, 1.6), 0.94, 0.0, 1.3)
	var telha: StandardMaterial3D = _material("telha",
		Color(0.22, 0.11, 0.08), Color(0.4, 0.21, 0.14), Color(0.55, 0.33, 0.22),
		0.17, 157, Vector2(5.0, 3.0), 0.9, 0.0, 1.7)
	_caixa(casa, "CorpoCasa", Vector3(0, 2.1, 0), Vector3(9.0, 4.2, 7.0), parede)
	# Telhado ceramico de 4 aguas com beiral/cumeeira (kit do construtor).
	var telhado_malha := C.Malha.new()
	telhado_malha.telhado_quatro_aguas(Vector3(0, 4.2, 0), 9.0, 7.0, 2.1,
		Color(0.52, 0.27, 0.17), Color(0.62, 0.34, 0.22), 0.6)
	var telhado_mi: MeshInstance3D = telhado_malha.fechar("TelhadoCasa",
		C.material_vertice("telha", 0.92))
	telhado_mi.rotation_degrees = Vector3(0, 0, dano * 2.5)
	casa.add_child(telhado_mi)
	_caixa(casa, "PortaCasa", Vector3(-2.4, 1.15, 3.54), Vector3(1.05, 2.3, 0.08),
		_mat_simples(Color(0.2, 0.14, 0.1), 0.8))
	for jx: float in [0.6, 3.1]:
		var tipo: String = "janela_quebrada" if _rng.randf() < dano + 0.25 \
			else ("janela_acesa" if _rng.randf() < 0.35 else "janela_vidro")
		_janela_mundo(base, pos, Vector3(jx, 2.2, 3.54), Vector3(1.5, 1.5, 0.06), tipo)
		_janela_mundo(base, pos, Vector3(jx, 2.2, 3.52), Vector3(1.68, 1.68, 0.04), "moldura")
	# Grade/muro baixo na frente, portão torto.
	_janela_mundo(base, pos, Vector3(-2.8, 0.55, 5.2), Vector3(3.6, 1.1, 0.18), "sacada")
	_janela_mundo(base, pos, Vector3(3.1, 0.55, 5.2), Vector3(2.8, 1.1, 0.18), "sacada")
	_janela_mundo(base, pos, Vector3(0.35, 0.6, 5.35), Vector3(1.5, 1.2, 0.06), "mancha", -0.49)
	if dano > 0.45:
		_janela_mundo(base, pos, Vector3(1.8, 2.6, 3.56), Vector3(3.4, 3.6, 0.04), "mancha")
		for k: int in 8:
			var tam: float = _rng.randf_range(0.3, 0.9)
			var local_c := Vector3(_rng.randf_range(-4.0, 4.0), tam * 0.2,
				_rng.randf_range(4.2, 6.0))
			_instanciar("pedra", Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(_rng.randf_range(-16, 16)),
					_rng.randf() * TAU, 0.0)).scaled(Vector3(tam, tam * 0.45, tam * 0.8)),
				pos + base * local_c),
				cor.darkened(_rng.randf_range(0.1, 0.4)), true)


# ============================================================ VIDA/VENTO
func _rampa_alpha(cor: Color, alfa_pico: float) -> GradientTexture1D:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
	gradiente.add_point(0.25, Color(cor.r, cor.g, cor.b, alfa_pico))
	gradiente.add_point(0.7, Color(cor.r, cor.g, cor.b, alfa_pico * 0.55))
	gradiente.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	var tex := GradientTexture1D.new()
	tex.gradient = gradiente
	return tex


func _particulas(nome: String, pos: Vector3, quantidade: int, vida: float,
		processo: ParticleProcessMaterial, malha: Mesh, decor: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.position = pos
	p.amount = quantidade
	p.lifetime = vida
	p.process_material = processo
	p.draw_pass_1 = malha
	p.visibility_aabb = AABB(Vector3(-45, -12, -45), Vector3(90, 34, 90))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_to_group("particulas")
	if decor:
		p.add_to_group("decor_distante")
	add_child(p)
	return p


func _quad_particula(tamanho: Vector2, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = tamanho
	quad.material = material
	return quad


func _montar_vida() -> void:
	# --- Folhas voando no vento (dois tons), velocidade segue a rajada.
	for cfg: Array in [[150, Color(0.46, 0.33, 0.14)], [90, Color(0.31, 0.31, 0.13)]]:
		var processo := ParticleProcessMaterial.new()
		processo.direction = Vector3(1.0, -0.1, 0.3)
		processo.spread = 28.0
		processo.initial_velocity_min = 2.4
		processo.initial_velocity_max = 5.2
		processo.gravity = Vector3(0.5, -0.62, 0.1)
		processo.scale_min = 0.7
		processo.scale_max = 1.6
		processo.angular_velocity_min = -220.0
		processo.angular_velocity_max = 220.0
		processo.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		processo.emission_box_extents = Vector3(3.0, 4.0, 15.0)
		processo.color = cfg[1] as Color
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cfg[1] as Color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var folhas: GPUParticles3D = _particulas("FolhasVento", Vector3(-19, 4.6, -6),
			int(cfg[0]), 7.5, processo, _quad_particula(Vector2(0.14, 0.1), mat))
		_folhas_sistemas.append(folhas)
	# --- Poeira suspensa atravessando a praça na luz do entardecer.
	var proc_poeira := ParticleProcessMaterial.new()
	proc_poeira.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_poeira.emission_box_extents = Vector3(24, 3.2, 14)
	proc_poeira.direction = Vector3(1, -0.06, 0.22)
	proc_poeira.spread = 22.0
	proc_poeira.initial_velocity_min = 0.35
	proc_poeira.initial_velocity_max = 1.0
	proc_poeira.gravity = Vector3.ZERO
	proc_poeira.scale_min = 0.4
	proc_poeira.scale_max = 1.1
	proc_poeira.color_ramp = _rampa_alpha(Color(0.92, 0.8, 0.62), 0.32)
	var mat_poeira := StandardMaterial3D.new()
	mat_poeira.albedo_color = Color(0.92, 0.8, 0.62, 0.32)
	mat_poeira.albedo_texture = _tex_radial()
	mat_poeira.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_poeira.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_poeira.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_poeira.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_poeira.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("PoeiraPraca", PF + Vector3(-4, 2.6, 2), 200, 6.5, proc_poeira,
		_quad_particula(Vector2(0.1, 0.1), mat_poeira))
	# --- Vaga-lumes/poeira brilhante sobre o gramado (parcimônia).
	var proc_vaga := ParticleProcessMaterial.new()
	proc_vaga.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_vaga.emission_box_extents = Vector3(13, 1.1, 13)
	proc_vaga.direction = Vector3(0.4, 0.25, 0.2)
	proc_vaga.spread = 60.0
	proc_vaga.initial_velocity_min = 0.12
	proc_vaga.initial_velocity_max = 0.4
	proc_vaga.gravity = Vector3(0, 0.05, 0)
	proc_vaga.scale_min = 0.6
	proc_vaga.scale_max = 1.2
	proc_vaga.color_ramp = _rampa_alpha(Color(0.78, 0.95, 0.45), 0.75)
	var mat_vaga := StandardMaterial3D.new()
	mat_vaga.albedo_color = Color(0.78, 0.95, 0.45, 0.8)
	mat_vaga.albedo_texture = _tex_radial()
	mat_vaga.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_vaga.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_vaga.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_vaga.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat_vaga.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("VagaLumes", PF + Vector3(0, 1.15, 0), 42, 5.0, proc_vaga,
		_quad_particula(Vector2(0.13, 0.13), mat_vaga), true)
	# --- Fumaça distante: bloco atingido, torre ao fundo e motor do carro.
	_fumaca(Vector3(15.5, 12.9, -42.5), 1.5, 40)
	_fumaca(Vector3(-30, 20.5, -63), 2.2, 26)
	_fumaca(Vector3(25.2, 1.25, -4.6), 0.45, 16)
	# --- Papéis rodando no chão da praça, levantados pela rajada.
	var papel_mat := StandardMaterial3D.new()
	papel_mat.albedo_color = Color(0.7, 0.68, 0.62)
	papel_mat.roughness = 0.95
	papel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k: int in 9:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, 0.42)
		quad.material = papel_mat
		var mi := MeshInstance3D.new()
		mi.name = "PapelVento"
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_papeis.append({"no": mi,
			"centro": PF + Vector3(_rng.randf_range(-11, 10), 0, _rng.randf_range(-4, 19)),
			"raio": _rng.randf_range(0.7, 2.4), "fase": _rng.randf() * TAU,
			"velocidade": _rng.randf_range(0.7, 1.5)})
	_montar_ceu_vivo()
	_montar_passaros()


func _fumaca(pos: Vector3, escala: float, quantidade: int) -> void:
	var processo := ParticleProcessMaterial.new()
	processo.direction = Vector3(0.32, 1, 0.05)
	processo.spread = 13.0
	processo.initial_velocity_min = 1.0 * escala
	processo.initial_velocity_max = 1.8 * escala
	processo.gravity = Vector3(0.55, 0.42, 0.0)
	processo.scale_min = 1.3 * escala
	processo.scale_max = 3.4 * escala
	processo.color_ramp = _rampa_alpha(Color(0.15, 0.14, 0.14), 0.38)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.14, 0.14, 0.38)
	mat.albedo_texture = _tex_radial()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_particulas("FumacaDistante", pos, quantidade, 5.5, processo,
		_quad_particula(Vector2(1.5, 1.5), mat), true)


func _montar_ceu_vivo() -> void:
	# Nuvens baixas do entardecer andando devagar (grupos de esferas
	# achatadas translúcidas, barriga escura e topo dourado pelo material).
	var nuvem_mat := StandardMaterial3D.new()
	nuvem_mat.albedo_color = Color(0.32, 0.27, 0.34, 0.42)
	nuvem_mat.albedo_texture = _tex_radial()
	nuvem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nuvem_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nuvem_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	nuvem_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var nuvem_clara := StandardMaterial3D.new()
	nuvem_clara.albedo_color = Color(0.7, 0.48, 0.38, 0.3)
	nuvem_clara.albedo_texture = _tex_radial()
	nuvem_clara.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nuvem_clara.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nuvem_clara.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	nuvem_clara.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for k: int in 9:
		var nuvem := Node3D.new()
		nuvem.name = "Nuvem"
		nuvem.position = Vector3(_rng.randf_range(-85, 85), _rng.randf_range(37, 54),
			_rng.randf_range(-128, -98))
		nuvem.add_to_group("decor_distante")
		add_child(nuvem)
		for j: int in _rng.randi_range(3, 5):
			var quad := QuadMesh.new()
			quad.size = Vector2(_rng.randf_range(20.0, 34.0), _rng.randf_range(4.5, 7.5))
			quad.material = nuvem_clara if j % 2 == 0 else nuvem_mat
			var mi := MeshInstance3D.new()
			mi.name = "MassaNuvem"
			mi.mesh = quad
			mi.position = Vector3(float(j) * _rng.randf_range(5.0, 8.0) - 10.0,
				_rng.randf_range(-1.2, 1.2), _rng.randf_range(-2.0, 2.0))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nuvem.add_child(mi)
		_nuvens.append({"no": nuvem, "velocidade": _rng.randf_range(0.35, 0.8)})
	# Lua pálida subindo + primeiras estrelas (entardecer virando noite).
	var lua_mat := StandardMaterial3D.new()
	lua_mat.albedo_color = Color(0.9, 0.92, 0.95, 0.92)
	lua_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var lua: MeshInstance3D = _esfera(self, "Lua", Vector3(-33, 39, -118), 3.1, lua_mat,
		Vector3(1, 1, 0.25), 24)
	lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lua.add_to_group("decor_distante")
	_halo(self, Vector3(-33, 39, -117), 11.0, Color(0.75, 0.82, 0.95, 0.1)) \
		.add_to_group("decor_distante")
	var estrela_mat := StandardMaterial3D.new()
	estrela_mat.albedo_color = Color(0.9, 0.93, 1.0, 0.42)
	estrela_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	estrela_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	estrela_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	estrela_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for k: int in 70:
		var s: float = _rng.randf_range(0.1, 0.26)
		_instanciar("estrela", Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)),
			Vector3(_rng.randf_range(-110, 110), _rng.randf_range(38, 95),
				_rng.randf_range(-135, -120))))
	_multimesh("Estrelas", _caixa_unitaria(), estrela_mat, _inst.get("estrela", []),
		[], 260.0, "decor_distante")
	_inst.erase("estrela")


func _montar_passaros() -> void:
	# Dois bandos em círculo lento sobre a praça/prédios (silhuetas).
	var ave_mat: StandardMaterial3D = _mat_simples(Color(0.08, 0.08, 0.1), 1.0)
	for k: int in 9:
		var ave := Node3D.new()
		ave.name = "Passaro"
		ave.add_to_group("decor_distante")
		add_child(ave)
		_caixa(ave, "CorpoAve", Vector3.ZERO, Vector3(0.16, 0.13, 0.55), ave_mat)
		var asas: Array = []
		for lado: float in [-1.0, 1.0]:
			var asa := Node3D.new()
			ave.add_child(asa)
			_caixa(asa, "Asa", Vector3(lado * 0.52, 0, 0), Vector3(1.05, 0.03, 0.32), ave_mat)
			asas.append(asa)
		var bando: int = 0 if k < 5 else 1
		_passaros.append({"no": ave,
			"centro": Vector3(2.0, 0, -22.0) if bando == 0 else Vector3(-18.0, 0, -40.0),
			"raio": 26.0 + float(k % 5) * 2.2 if bando == 0 else 34.0 + float(k) * 1.8,
			"altura": 24.0 + float(k % 4) * 1.6 if bando == 0 else 31.0 + float(k) * 0.9,
			"fase": float(k) * 1.37, "velocidade": 0.055 if bando == 0 else -0.042,
			"asa_e": asas[0], "asa_d": asas[1]})


# ================================================================ ÁUDIO
func _montar_audio() -> void:
	var violino := AudioStreamPlayer.new()
	violino.name = "ViolinoMenu"
	violino.stream = Audio.violino_menu()
	violino.volume_db = -7.0
	add_child(violino)
	violino.play()
	_vento_player = AudioStreamPlayer.new()
	_vento_player.name = "VentoPraca"
	_vento_player.stream = Audio.vento()
	_vento_player.volume_db = -13.0
	add_child(_vento_player)
	_vento_player.play()
	var grilos := AudioStreamPlayer.new()
	grilos.name = "GrilosPraca"
	grilos.stream = Audio.grilos()
	grilos.volume_db = -27.0
	add_child(grilos)
	grilos.play()
	_clique = AudioStreamPlayer.new()
	_clique.stream = Audio.clique()
	add_child(_clique)
	# Pré-aquece o ambiente da cidade viva enquanto o jogador está no
	# menu: controlador sem alvo (silencioso) só drena a fila de
	# síntese 1 som a cada 0,22s — prólogo e pós-bomba nascem prontos.
	var preaquecer: Node = Audio.criar_ambiente_cidade()
	preaquecer.name = "PreaquecerAmbienteCidade"
	add_child(preaquecer)
	Audio.preaquecer_ambiente_cidade(true, "casa")
	Audio.preaquecer_ambiente_cidade(false, "casa")
	Audio.preaquecer_ambiente_cidade(false, "rua")




# ================================================================ UI LIMPA
func _rotulo(texto: String, tamanho: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(0.94, 0.92, 0.87))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _botao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(340, 68)
	b.add_theme_font_size_override("font_size", 30)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.05, 0.06, 0.62)
	estilo.border_color = Color(0.85, 0.8, 0.7, 0.5)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(6)
	b.add_theme_stylebox_override("normal", estilo)
	var estilo_foco := estilo.duplicate() as StyleBoxFlat
	estilo_foco.bg_color = Color(0.22, 0.2, 0.16, 0.8)
	b.add_theme_stylebox_override("hover", estilo_foco)
	b.add_theme_stylebox_override("pressed", estilo_foco)
	b.add_theme_stylebox_override("focus", estilo_foco)
	return b


## Checkpoint válido = o mesmo critério do gameplay._ler_checkpoint
## (envelope/checksum do salvamento + etapa pós-prólogo + posição):
## save corrompido/incompleto NÃO oferece Continuar — o Novo jogo
## apaga e recomeça limpo. Leitura uma vez, na montagem do menu.
func _detectar_progresso() -> void:
	_tem_progresso = false
	_resumo_progresso = ""
	var r: Dictionary = Salvamento.carregar(CAMINHO_SAVE, VERSAO_SAVE)
	if not bool(r.get("ok", false)):
		return
	var dados: Dictionary = r["dados"]
	var etapa: int = int(dados.get("etapa", 0))
	var pos: Variant = dados.get("posicao", [])
	# Mesmo critério do gameplay (_ler_checkpoint): enum Etapa vai de
	# ESCOMBROS=1 a DESPEDIDA=16 (FIM=10 no meio, valores novos no
	# fim). Rejeitar >10 escondia o Continuar de ESCOLHA em diante e
	# o "Novo jogo" retomava o save sem pedir confirmação (QA Q).
	if etapa <= 0 or etapa > 16 or typeof(pos) != TYPE_ARRAY \
			or (pos as Array).size() != 3:
		return
	_tem_progresso = true
	var objetivo: String = String(dados.get("objetivo", "")).strip_edges()
	if objetivo.length() > 44:
		objetivo = objetivo.substr(0, 43) + "…"
	_resumo_progresso = "Capítulo 1" \
		+ (" · " + objetivo if objetivo != "" else "")
	# 483: idade do checkpoint no resumo (continuar sabendo de
	# quando e), via metadados sem reler payload.
	var info_save: Dictionary = Salvamento.ler_info(
		CAMINHO_SAVE, VERSAO_SAVE)
	_idade_save_s = int(info_save.get("idade_s", -1))
	if _idade_save_s >= 0:
		_resumo_progresso += " · " + texto_idade_save(_idade_save_s)


func tem_progresso() -> bool:
	return _tem_progresso


func resumo_progresso() -> String:
	return _resumo_progresso


## 483: idade legivel do save (pura p/ QA).
static func texto_idade_save(segundos: int) -> String:
	if segundos < 90:
		return "salvo agora"
	if segundos < 3600:
		return "salvo há %d min" % maxi(segundos / 60, 1)
	if segundos < 86400:
		return "salvo há %d h" % maxi(segundos / 3600, 1)
	return "salvo há %d d" % maxi(segundos / 86400, 1)


func _montar_ui() -> void:
	_detectar_progresso()
	_camada_ui = CanvasLayer.new()
	add_child(_camada_ui)
	_titulo_menu = _rotulo("CINZAS DE ARACAJU", 58)
	_titulo_menu.name = "TituloMenu"
	_titulo_menu.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_titulo_menu.position = Vector2(-330, 56)
	_titulo_menu.size = Vector2(660, 84)
	_titulo_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_camada_ui.add_child(_titulo_menu)

	_caixa_botoes = VBoxContainer.new()
	_caixa_botoes.name = "CaixaBotoesMenu"
	_caixa_botoes.set_anchors_preset(Control.PRESET_CENTER)
	# Com Continuar são 3 botões + resumo: sobe a caixa pra não
	# empurrar o último botão pra fora do quadro no celular.
	_caixa_botoes.position = Vector2(-170, -6 if _tem_progresso else 60)
	_caixa_botoes.add_theme_constant_override("separation", 18)
	_camada_ui.add_child(_caixa_botoes)
	if _tem_progresso:
		_botao_continuar = _botao("Continuar")
		_botao_continuar.name = "BotaoContinuar"
		_botao_continuar.pressed.connect(_continuar)
		_caixa_botoes.add_child(_botao_continuar)
	_botao_novo = _botao("Novo jogo")
	_botao_novo.name = "BotaoNovoJogo"
	_botao_novo.pressed.connect(_pedir_novo_jogo)
	_caixa_botoes.add_child(_botao_novo)
	_botao_opcoes = _botao("Opções")
	_botao_opcoes.name = "BotaoOpcoes"
	_botao_opcoes.pressed.connect(_abrir_opcoes)
	_caixa_botoes.add_child(_botao_opcoes)
	if _tem_progresso:
		var resumo: Label = _rotulo(_resumo_progresso, 19)
		resumo.name = "ResumoProgresso"
		resumo.custom_minimum_size = Vector2(340, 28)
		resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		resumo.add_theme_color_override("font_color",
			Color(0.82, 0.79, 0.72, 0.75))
		_caixa_botoes.add_child(resumo)
	# Foco inicial no caminho seguro (Continuar, senão Novo jogo).
	(_botao_continuar if _tem_progresso else _botao_novo).grab_focus()
	_montar_confirmacao(_camada_ui)
	# Opções NÃO são construídas aqui: o painel só nasce no primeiro
	# toque em "Opções" (_abrir_opcoes -> _montar_opcoes). Menu limpo
	# e abertura sem custo de montar ~30 controles à toa.


## Esc/voltar do sistema fecha o painel aberto (opções ou
## confirmação) sem perder alteração nenhuma — tudo já foi salvo
## na troca; fechar só devolve o foco pro botão de origem.
func _unhandled_input(event: InputEvent) -> void:
	_ocioso_menu_s = 0.0
	if Config.has_method("definir_ociosidade"):
		Config.definir_ociosidade(0.0)
	if _saindo:
		return
	# 487: atalhos 1/2/3 (teclado/controle sem navegar foco).
	if event is InputEventKey and (event as InputEventKey).pressed \
			and not opcoes_abertas():
		match (event as InputEventKey).keycode:
			KEY_1:
				if _tem_progresso:
					_continuar()
				return
			KEY_2:
				_pedir_novo_jogo()
				return
			KEY_3:
				_abrir_opcoes()
				return
	if not event.is_action_pressed("ui_cancel"):
		return
	if _painel_opcoes != null and _painel_opcoes.visible:
		_fechar_opcoes()
		get_viewport().set_input_as_handled()
	elif _painel_confirmar != null and _painel_confirmar.visible:
		_clique.play()
		_painel_confirmar.visible = false
		_botao_novo.grab_focus()
		get_viewport().set_input_as_handled()


func opcoes_abertas() -> bool:
	return _painel_opcoes != null and _painel_opcoes.visible


func _abrir_opcoes() -> void:
	if _saindo:
		return
	if _clique != null:
		_clique.play()
	if _painel_opcoes == null:
		_montar_opcoes()
	_sincronizar_opcoes()
	var tam_painel: Vector2 = tamanho_painel_opcoes(
		get_viewport().get_visible_rect().size)
	_painel_opcoes.custom_minimum_size = tam_painel
	_painel_opcoes.size = tam_painel
	_painel_opcoes.position = -tam_painel * 0.5
	_painel_opcoes.visible = true
	# Opcoes abertas = tela quase parada: 30fps economiza calor/
	# bateria sem apagar o farol vivo atras do painel.
	Config.definir_economia_tela(true, 30)
	# Título/botões somem atrás do painel: nada clicável/focável
	# escondido, e a praça continua visível em volta.
	_titulo_menu.visible = false
	_caixa_botoes.visible = false
	_rolagem_opcoes.scroll_vertical = 0
	_slider_sensibilidade.grab_focus()


func _fechar_opcoes() -> void:
	if _painel_opcoes == null or not _painel_opcoes.visible:
		return
	if _clique != null:
		_clique.play()
	# Garantia final: cada troca já persistiu na hora; este salvar
	# cobre ajuste por teclado/controle sem soltar o slider.
	Config.salvar()
	_ocioso_menu_s = 0.0
	Config.definir_economia_tela(false)
	_painel_opcoes.visible = false
	_titulo_menu.visible = true
	_caixa_botoes.visible = true
	_botao_opcoes.grab_focus()


## Painel de Opções rolável (600×660: cabe em 1280×720 com 30px de
## respiro em cima/embaixo). Título e Voltar fixos fora da rolagem —
## voltar está sempre alcançável sem rolar até o fim. Seletores
## próprios chamando Config (a instância da HUD sem montar() roda
## _process/_unhandled_input sobre nós nulos — ver docs/menu-hud.md),
## no mesmo padrão visual do painel da pausa: 64px de altura pro
## dedo, selecionado âmbar com borda grossa, foco borda clara grossa.
func _montar_opcoes() -> void:
	_painel_opcoes = PanelContainer.new()
	_painel_opcoes.name = "PainelOpcoes"
	_painel_opcoes.set_anchors_preset(Control.PRESET_CENTER)
	_painel_opcoes.position = Vector2(-300, -330)
	_painel_opcoes.custom_minimum_size = Vector2(600, 660)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.border_color = Color(0.85, 0.8, 0.7, 0.35)
	fundo.set_border_width_all(1)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(24.0)
	_painel_opcoes.add_theme_stylebox_override("panel", fundo)
	_painel_opcoes.visible = false
	_camada_ui.add_child(_painel_opcoes)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 14)
	_painel_opcoes.add_child(raiz)

	var cabecalho := HBoxContainer.new()
	cabecalho.add_theme_constant_override("separation", 12)
	raiz.add_child(cabecalho)
	var titulo_opcoes: Label = _rotulo("Opções", 36)
	titulo_opcoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(titulo_opcoes)
	var dica: Label = _rotulo("role para ver tudo", 19)
	dica.name = "DicaRolagemOpcoes"
	dica.add_theme_color_override("font_color", Color(0.82, 0.79, 0.72, 0.8))
	dica.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecalho.add_child(dica)

	_rolagem_opcoes = ScrollContainer.new()
	_rolagem_opcoes.name = "RolagemOpcoes"
	_rolagem_opcoes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem_opcoes.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem_opcoes.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	# Foco de teclado/controle rola a lista até o controle focado.
	_rolagem_opcoes.follow_focus = true
	raiz.add_child(_rolagem_opcoes)

	_lista_opcoes = VBoxContainer.new()
	_lista_opcoes.name = "ListaOpcoes"
	_lista_opcoes.custom_minimum_size = Vector2(LARGURA_LISTA_OPCOES, 0)
	# Sem EXPAND: a lista fica nos 516 e sobra respiro pra barra de
	# rolagem não cobrir a borda direita dos controles.
	_lista_opcoes.size_flags_horizontal = Control.SIZE_FILL
	_lista_opcoes.add_theme_constant_override("separation", 12)
	_rolagem_opcoes.add_child(_lista_opcoes)

	# Sensibilidade / volume: valor em % ao lado do rótulo, slider
	# alto (56px) pro dedo, aplicado e salvo na hora da troca.
	_valor_sensibilidade = _linha_rotulo_valor("Sensibilidade da câmera",
		"ValorSensibilidade")
	_slider_sensibilidade = _slider_opcoes("SliderSensibilidade",
		0.0015, 0.012, 0.0005)
	_slider_sensibilidade.value_changed.connect(_ao_mudar_sensibilidade)
	_lista_opcoes.add_child(_slider_sensibilidade)

	_valor_volume = _linha_rotulo_valor("Volume", "ValorVolume")
	_slider_volume = _slider_opcoes("SliderVolume", 0.0, 1.0, 0.05)
	_slider_volume.value_changed.connect(_ao_mudar_volume)
	_lista_opcoes.add_child(_slider_volume)

	# Dificuldade: seletor + descrição do efeito real do nível.
	_lista_opcoes.add_child(_rotulo_opcao("Dificuldade"))
	_botoes_dificuldade = _linha_seletores("BotaoDificuldade",
		Config.NOMES_DIFICULDADE, _ao_escolher_dificuldade)
	_descricao_dificuldade = _rotulo_descricao("DescricaoDificuldade")
	_lista_opcoes.add_child(_descricao_dificuldade)

	# Qualidade: seletor + descrição honesta do que cada nível faz.
	_lista_opcoes.add_child(_rotulo_opcao("Qualidade gráfica"))
	_botoes_qualidade = _linha_seletores("BotaoQualidade",
		NOMES_QUALIDADE, _ao_escolher_qualidade, 20)
	_descricao_qualidade = _rotulo_descricao("DescricaoQualidade")
	_lista_opcoes.add_child(_descricao_qualidade)

	var separador := HSeparator.new()
	separador.add_theme_constant_override("separation", 8)
	_lista_opcoes.add_child(separador)
	_lista_opcoes.add_child(_rotulo("Acessibilidade", 30))

	# Legenda: tamanho + fundo, com prévia viva do resultado.
	_lista_opcoes.add_child(_rotulo_opcao("Legenda"))
	_botoes_legenda = _linha_seletores("BotaoLegenda",
		Config.NOMES_LEGENDA_TAMANHO, _ao_escolher_legenda)
	_botao_legenda_fundo = _botao_seletor("", 24)
	_botao_legenda_fundo.name = "BotaoLegendaFundo"
	_botao_legenda_fundo.pressed.connect(_ao_alternar_legenda_fundo)
	_lista_opcoes.add_child(_botao_legenda_fundo)
	var previa_rotulo: RichTextLabel = _rotulo_descricao(
		"PreviaLegendaRotulo")
	previa_rotulo.text = "Prévia da legenda:"
	_lista_opcoes.add_child(previa_rotulo)
	_previa_legenda_painel = PanelContainer.new()
	_previa_legenda_painel.name = "PreviaLegenda"
	_previa_legenda_painel.custom_minimum_size = Vector2(
		LARGURA_LISTA_OPCOES, 92)
	_previa_legenda_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista_opcoes.add_child(_previa_legenda_painel)
	# RichTextLabel fit_content (como a legenda da HUD): Label comum
	# com autowrap reporta altura mínima gigante e estica a lista.
	_previa_legenda_texto = RichTextLabel.new()
	_previa_legenda_texto.name = "PreviaLegendaTexto"
	_previa_legenda_texto.bbcode_enabled = true
	_previa_legenda_texto.text = \
		"[center]Marley · Precisamos chegar ao farol.[/center]"
	_previa_legenda_texto.fit_content = true
	_previa_legenda_texto.scroll_active = false
	_previa_legenda_texto.size_flags_vertical = \
		Control.SIZE_SHRINK_CENTER
	_previa_legenda_texto.add_theme_color_override("default_color",
		Color(0.96, 0.94, 0.89))
	_previa_legenda_texto.add_theme_color_override("font_outline_color",
		Color(0, 0, 0, 0.9))
	_previa_legenda_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previa_legenda_painel.add_child(_previa_legenda_texto)

	# Vibração: liga/desliga + quando ela realmente acontece.
	_botao_vibracao = _botao_seletor("", 24)
	_botao_vibracao.name = "BotaoVibracao"
	_botao_vibracao.pressed.connect(_ao_alternar_vibracao)
	_lista_opcoes.add_child(_botao_vibracao)
	var desc_vibracao: RichTextLabel = _rotulo_descricao(
		"DescricaoVibracao")
	desc_vibracao.text = "Só vibra em ferimento grave ou " \
		+ "contaminação crítica — dano comum não vibra."
	_lista_opcoes.add_child(desc_vibracao)

	# Extras (Frente D 200): camera/legenda/interface/brilho/FPS.
	_botao_inverter_y = _botao_seletor("", 24)
	_botao_inverter_y.name = "BotaoInverterCameraY"
	_botao_inverter_y.pressed.connect(_ao_alternar_inverter_y)
	_lista_opcoes.add_child(_botao_inverter_y)
	_botao_contraste = _botao_seletor("", 24)
	_botao_contraste.name = "BotaoLegendaContraste"
	_botao_contraste.pressed.connect(_ao_alternar_contraste)
	_lista_opcoes.add_child(_botao_contraste)
	_lista_opcoes.add_child(_rotulo_opcao("Tamanho da interface"))
	_botoes_hud_escala = _linha_seletores("BotaoHudEscala",
		["Pequena", "Normal", "Grande"], _ao_escolher_hud_escala)
	_valor_brilho = _linha_rotulo_valor("Brilho", "ValorBrilho")
	_slider_brilho = _slider_opcoes("SliderBrilho", 0.85, 1.15, 0.01)
	_slider_brilho.value_changed.connect(_ao_mudar_brilho)
	_lista_opcoes.add_child(_slider_brilho)
	_botao_limite_fps = _botao_seletor("", 24)
	_botao_limite_fps.name = "BotaoLimiteFps"
	_botao_limite_fps.pressed.connect(_ao_alternar_limite_fps)
	_lista_opcoes.add_child(_botao_limite_fps)
	var desc_fps: RichTextLabel = _rotulo_descricao("DescricaoFps")
	desc_fps.text = "30 fps esquenta menos e gasta menos bateria; " \
		+ "a qualidade Automática sobe a resolução pra compensar."
	_lista_opcoes.add_child(desc_fps)
	_botao_restaurar = _botao_seletor("Restaurar padrões", 24)
	_botao_restaurar.name = "BotaoRestaurarPadroes"
	_botao_restaurar.toggle_mode = false
	_botao_restaurar.pressed.connect(_ao_restaurar_padroes)
	_lista_opcoes.add_child(_botao_restaurar)
	# 482: opcoes novas (flash/direcao/canhoto/opacidade/suavidade).
	_botao_flash = _botao_seletor("", 24)
	_botao_flash.name = "BotaoReduzirFlash"
	_botao_flash.pressed.connect(_ao_alternar_flash)
	_lista_opcoes.add_child(_botao_flash)
	_botao_direcao_som = _botao_seletor("", 24)
	_botao_direcao_som.name = "BotaoDirecaoSom"
	_botao_direcao_som.pressed.connect(_ao_alternar_direcao_som)
	_lista_opcoes.add_child(_botao_direcao_som)
	_botao_canhoto = _botao_seletor("", 24)
	_botao_canhoto.name = "BotaoAnalogicoCanhoto"
	_botao_canhoto.pressed.connect(_ao_alternar_canhoto)
	_lista_opcoes.add_child(_botao_canhoto)
	_valor_opacidade = _linha_rotulo_valor("Opacidade da interface",
		"ValorOpacidadeHud")
	_slider_opacidade = _slider_opcoes("SliderOpacidadeHud",
		0.55, 1.0, 0.05)
	_slider_opacidade.value_changed.connect(_ao_mudar_opacidade)
	_lista_opcoes.add_child(_slider_opacidade)
	_valor_suavidade = _linha_rotulo_valor("Suavidade da câmera",
		"ValorSuavidadeCamera")
	_slider_suavidade = _slider_opcoes("SliderSuavidadeCamera",
		0.7, 1.4, 0.05)
	_slider_suavidade.value_changed.connect(_ao_mudar_suavidade)
	_lista_opcoes.add_child(_slider_suavidade)
	# Respiro no fim: o último texto não encosta na borda da rolagem.
	var respiro := Control.new()
	respiro.name = "RespiroFimOpcoes"
	respiro.custom_minimum_size = Vector2(0, 6)
	respiro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista_opcoes.add_child(respiro)

	var voltar: Button = _botao("Voltar")
	voltar.name = "BotaoVoltarOpcoes"
	voltar.custom_minimum_size = Vector2(552, 64)
	voltar.pressed.connect(_fechar_opcoes)
	raiz.add_child(voltar)


## Rótulo à esquerda + valor (%) à direita; devolve o rótulo do valor.
func _linha_rotulo_valor(texto: String, nome_valor: String) -> Label:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	_lista_opcoes.add_child(linha)
	var rotulo: Label = _rotulo_opcao(texto)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(rotulo)
	var valor: Label = _rotulo_opcao("")
	valor.name = nome_valor
	valor.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	linha.add_child(valor)
	return valor


func _rotulo_opcao(texto: String) -> Label:
	var rotulo: Label = _rotulo(texto, 24)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rotulo


## Descrição curta sob um seletor: quebra na largura da lista e não
## rouba toque da rolagem. RichTextLabel fit_content, não Label com
## autowrap: o Label reporta altura mínima gigante (medido: lista de
## 1784px e botões esticados) — mesmo motivo da HUD usar RichText.
func _rotulo_descricao(nome: String) -> RichTextLabel:
	var rotulo := RichTextLabel.new()
	rotulo.name = nome
	rotulo.bbcode_enabled = false
	rotulo.fit_content = true
	rotulo.scroll_active = false
	rotulo.add_theme_font_size_override("normal_font_size", 20)
	rotulo.add_theme_color_override("default_color",
		Color(0.82, 0.79, 0.72, 0.92))
	rotulo.custom_minimum_size = Vector2(LARGURA_LISTA_OPCOES, 0)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rotulo


func _slider_opcoes(nome: String, minimo: float, maximo: float,
		passo: float) -> HSlider:
	var slider := HSlider.new()
	slider.name = nome
	slider.min_value = minimo
	slider.max_value = maximo
	slider.step = passo
	slider.custom_minimum_size = Vector2(LARGURA_LISTA_OPCOES, 56)
	slider.focus_mode = Control.FOCUS_ALL
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(0.16, 0.15, 0.14, 0.9)
	trilho.set_corner_radius_all(6)
	trilho.set_content_margin_all(7.0)
	slider.add_theme_stylebox_override("slider", trilho)
	var preenchido := StyleBoxFlat.new()
	preenchido.bg_color = Color(0.85, 0.62, 0.28, 0.95)
	preenchido.set_corner_radius_all(6)
	preenchido.set_content_margin_all(7.0)
	slider.add_theme_stylebox_override("grabber_area", preenchido)
	slider.add_theme_stylebox_override("grabber_area_highlight",
		preenchido)
	var foco := StyleBoxFlat.new()
	foco.bg_color = Color(0, 0, 0, 0)
	foco.border_color = Color(1.0, 0.95, 0.8, 0.95)
	foco.set_border_width_all(3)
	foco.set_corner_radius_all(8)
	slider.add_theme_stylebox_override("focus", foco)
	return slider


## Botão-seletor no padrão do painel da pausa (hud.gd): 64px de
## altura (≈42pt no iPhone 13 horizontal), selecionado âmbar cheio
## com borda grossa, foco borda clara grossa — estados distinguíveis
## sem depender só de cor fina. Estilos criados uma vez e reusados.
func _botao_seletor(texto: String, fonte: int = 25) -> Button:
	if _estilos_seletor.is_empty():
		_estilos_seletor = {
			"normal": _estilo_seletor(Color(0.05, 0.05, 0.06, 0.78),
				Color(1, 1, 1, 0.28), 1),
			"hover": _estilo_seletor(Color(0.12, 0.1, 0.07, 0.88),
				Color(1.0, 0.85, 0.55, 0.8), 2),
			"pressed": _estilo_seletor(Color(0.38, 0.26, 0.1, 0.95),
				Color(1.0, 0.82, 0.42, 1.0), 3),
			"focus": _estilo_seletor(Color(0, 0, 0, 0),
				Color(1.0, 0.95, 0.8, 0.95), 3),
		}
	var botao := Button.new()
	botao.text = texto
	botao.toggle_mode = true
	botao.focus_mode = Control.FOCUS_ALL
	# 110 de mínimo (a HUD usa 124): 4 seletores de qualidade lado a
	# lado precisam caber nos 516 da lista; expandindo, cada um fica
	# com ~121 de largura real e 64 de altura.
	botao.custom_minimum_size = Vector2(110, 64)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.add_theme_font_size_override("font_size", fonte)
	botao.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	botao.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.9))
	botao.add_theme_color_override("font_pressed_color",
		Color(1.0, 0.96, 0.86))
	botao.add_theme_color_override("font_focus_color", Color(1.0, 0.97, 0.9))
	for estado: String in _estilos_seletor:
		botao.add_theme_stylebox_override(estado,
			_estilos_seletor[estado] as StyleBoxFlat)
	return botao


func _estilo_seletor(fundo_cor: Color, borda_cor: Color,
		borda: int) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo_cor
	estilo.border_color = borda_cor
	estilo.set_border_width_all(borda)
	estilo.set_corner_radius_all(14)
	return estilo


## Linha de seletores mutuamente exclusivos; devolve os botões na
## ordem dos nomes. O handler recebe o índice escolhido.
func _linha_seletores(prefixo_nome: String, nomes: Array,
		handler: Callable, fonte: int = 25) -> Array[Button]:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	_lista_opcoes.add_child(linha)
	var grupo := ButtonGroup.new()
	var botoes: Array[Button] = []
	for i: int in nomes.size():
		var botao: Button = _botao_seletor(String(nomes[i]), fonte)
		botao.name = prefixo_nome + str(i)
		botao.button_group = grupo
		botao.pressed.connect(handler.bind(i))
		linha.add_child(botao)
		botoes.append(botao)
	return botoes


## Reflete o Config vigente em todos os controles, sem emitir sinal
## (abrir o painel nunca reescreve opção nenhuma).
func _sincronizar_opcoes() -> void:
	_slider_sensibilidade.set_value_no_signal(Config.sensibilidade)
	_valor_sensibilidade.text = _texto_sensibilidade(Config.sensibilidade)
	_slider_volume.set_value_no_signal(Config.volume)
	_valor_volume.text = _texto_volume(Config.volume)
	for i: int in _botoes_dificuldade.size():
		_botoes_dificuldade[i].set_pressed_no_signal(
			i == Config.dificuldade)
	_descricao_dificuldade.text = DESC_DIFICULDADE[
		clampi(Config.dificuldade, 0, 2)]
	for i: int in _botoes_qualidade.size():
		_botoes_qualidade[i].set_pressed_no_signal(i == Config.qualidade)
	_descricao_qualidade.text = DESC_QUALIDADE[
		clampi(Config.qualidade, 0, 3)]
	for i: int in _botoes_legenda.size():
		_botoes_legenda[i].set_pressed_no_signal(
			i == Config.legenda_tamanho)
	_botao_legenda_fundo.set_pressed_no_signal(Config.legenda_fundo)
	_botao_legenda_fundo.text = "Fundo da legenda: " \
		+ ("ligado" if Config.legenda_fundo else "desligado")
	_botao_vibracao.set_pressed_no_signal(Config.vibracao)
	_botao_vibracao.text = "Vibração de dano: " \
		+ ("ligada" if Config.vibracao else "desligada")
	if _botao_inverter_y != null:
		_botao_inverter_y.set_pressed_no_signal(
			Config.inverter_camera_y)
		_botao_inverter_y.text = "Inverter câmera vertical: " \
			+ ("ligado" if Config.inverter_camera_y else "desligado")
		_botao_contraste.set_pressed_no_signal(
			Config.legenda_contraste)
		_botao_contraste.text = "Legenda alto contraste: " \
			+ ("ligado" if Config.legenda_contraste else "desligado")
		for i: int in _botoes_hud_escala.size():
			_botoes_hud_escala[i].set_pressed_no_signal(
				i == Config.hud_escala)
		_slider_brilho.set_value_no_signal(Config.brilho)
		_valor_brilho.text = "%d%%" % int(round(Config.brilho * 100.0))
		_botao_limite_fps.set_pressed_no_signal(Config.limite_fps == 30)
		_botao_limite_fps.text = "Limite de fps: %d" % Config.limite_fps
	if _botao_flash != null:
		_botao_flash.set_pressed_no_signal(Config.reduzir_flash)
		_botao_flash.text = "Reduzir flash: " \
			+ ("ligado" if Config.reduzir_flash else "desligado")
		_botao_direcao_som.set_pressed_no_signal(
			Config.legenda_direcao_som)
		_botao_direcao_som.text = "Direção e sons na legenda: " \
			+ ("ligado" if Config.legenda_direcao_som else "desligado")
		_botao_canhoto.set_pressed_no_signal(
			Config.analogico_canhoto)
		_botao_canhoto.text = "Analógico canhoto: " \
			+ ("ligado" if Config.analogico_canhoto else "desligado")
		_slider_opacidade.set_value_no_signal(Config.hud_opacidade)
		_valor_opacidade.text = "%d%%" % int(round(
			Config.hud_opacidade * 100.0))
		_slider_suavidade.set_value_no_signal(
			Config.camera_suavidade)
		_valor_suavidade.text = "%d%%" % int(round(
			Config.camera_suavidade * 100.0))
	_atualizar_previa_legenda()


## Prévia espelha a legenda da HUD: mesma fonte por tamanho, mesmo
## fundo escuro ou, sem fundo, contorno grosso pra ler sobre céu/rua.
func _atualizar_previa_legenda() -> void:
	var tamanho: int = clampi(Config.legenda_tamanho, 0, 2)
	_previa_legenda_texto.add_theme_font_size_override(
		"normal_font_size", FONTES_PREVIA_LEGENDA[tamanho])
	_previa_legenda_texto.add_theme_constant_override("outline_size",
		8 if Config.legenda_contraste else (4 if Config.legenda_fundo else 10))
	_previa_legenda_texto.text = "[center]%sMarley · Precisamos chegar ao farol.[/center]" % \
		("◀ " if Config.legenda_direcao_som else "")
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0, 0, 0, 0.92 if Config.legenda_contraste else 0.62) if Config.legenda_fundo \
		else Color(0, 0, 0, 0)
	if Config.legenda_fundo:
		estilo.border_color = Color(1, 1, 1, 0.14)
		estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(14)
	estilo.set_content_margin_all(16.0)
	_previa_legenda_painel.add_theme_stylebox_override("panel", estilo)


func _texto_sensibilidade(valor: float) -> String:
	var fracao: float = (valor - 0.0015) / (0.012 - 0.0015)
	return "%d%%" % int(round(clampf(fracao, 0.0, 1.0) * 100.0))


func _texto_volume(valor: float) -> String:
	return "%d%%" % int(round(clampf(valor, 0.0, 1.0) * 100.0))


func _ao_mudar_sensibilidade(valor: float) -> void:
	Config.sensibilidade = valor
	_valor_sensibilidade.text = _texto_sensibilidade(valor)
	Config.salvar_agendado()


func _ao_mudar_volume(valor: float) -> void:
	Config.volume = valor
	Config.aplicar_volume()  # violino/vento respondem na hora
	_valor_volume.text = _texto_volume(valor)
	Config.salvar_agendado()


func _ao_escolher_dificuldade(nivel: int) -> void:
	_clique.play()
	Config.definir_dificuldade(nivel)  # persiste + emite sinal
	_sincronizar_opcoes()


func _ao_escolher_qualidade(nivel: int) -> void:
	_clique.play()
	if nivel != Config.qualidade:
		Config.qualidade = nivel
		Config.salvar()
		Config.aplicar_qualidade()  # menu responde na hora
		# Direto também: Média -> Automática (efetivo Média) não emite
		# qualidade_mudou (dedup do Config), mas o aplicar repôs a
		# distância genérica do sol — a sombra do menu reaplica já.
		_aplicar_sombra_menu(Config.nivel_atual())
	_sincronizar_opcoes()


func _ao_escolher_legenda(tamanho: int) -> void:
	_clique.play()
	Config.definir_legenda(tamanho, Config.legenda_fundo)
	_sincronizar_opcoes()


func _ao_alternar_legenda_fundo() -> void:
	_clique.play()
	Config.definir_legenda(Config.legenda_tamanho,
		not Config.legenda_fundo)
	_sincronizar_opcoes()


func _ao_alternar_vibracao() -> void:
	_clique.play()
	Config.definir_vibracao(not Config.vibracao)
	_sincronizar_opcoes()
	if Config.vibracao:
		# Confirmação tátil curta ao ligar (mesma duração do alerta
		# de dano grave); sem suporte no aparelho é no-op do motor.
		Input.vibrate_handheld(60)


## Confirmação de apagar progresso: painel no mesmo estilo das
## Opções, foco inicial no "Voltar" (o caminho seguro) — apagar é
## irreversível e nunca acontece por toque distraído.
func _ao_alternar_inverter_y() -> void:
	_clique.play()
	Config.definir_inverter_camera_y(not Config.inverter_camera_y)
	_sincronizar_opcoes()


func _ao_alternar_contraste() -> void:
	_clique.play()
	Config.definir_legenda_contraste(not Config.legenda_contraste)
	_sincronizar_opcoes()


func _ao_escolher_hud_escala(nivel: int) -> void:
	_clique.play()
	Config.definir_hud_escala(nivel)
	_sincronizar_opcoes()


func _ao_mudar_brilho(valor: float) -> void:
	Config.definir_brilho(valor)  # salva coalescido (debounce)
	_valor_brilho.text = "%d%%" % int(round(valor * 100.0))


func _ao_alternar_limite_fps() -> void:
	_clique.play()
	Config.definir_limite_fps(60 if Config.limite_fps == 30 else 30)
	_sincronizar_opcoes()


func _ao_restaurar_padroes() -> void:
	_clique.play()
	Config.restaurar_padroes()
	_aplicar_sombra_menu(Config.nivel_atual())
	_sincronizar_opcoes()


func _ao_alternar_flash() -> void:
	_clique.play()
	Config.definir_reduzir_flash(not Config.reduzir_flash)
	_sincronizar_opcoes()


func _ao_alternar_direcao_som() -> void:
	_clique.play()
	Config.definir_legenda_direcao_som(
		not Config.legenda_direcao_som)
	_sincronizar_opcoes()


func _ao_alternar_canhoto() -> void:
	_clique.play()
	Config.definir_analogico_canhoto(not Config.analogico_canhoto)
	_sincronizar_opcoes()


func _ao_mudar_opacidade(valor: float) -> void:
	Config.definir_hud_opacidade(valor)
	_valor_opacidade.text = "%d%%" % int(round(valor * 100.0))


func _ao_mudar_suavidade(valor: float) -> void:
	Config.definir_camera_suavidade(valor)
	_valor_suavidade.text = "%d%%" % int(round(valor * 100.0))


## Tamanho do painel de opcoes p/ janela dada: 600x660 no padrao,
## encolhe com respiro em janela baixa/estreita (nunca fora da
## tela). Pura p/ QA.
static func tamanho_painel_opcoes(tam: Vector2) -> Vector2:
	return Vector2(minf(600.0, maxf(tam.x - 32.0, 320.0)),
		minf(660.0, maxf(tam.y - 32.0, 360.0)))


func _montar_confirmacao(camada: CanvasLayer) -> void:
	_painel_confirmar = PanelContainer.new()
	_painel_confirmar.name = "PainelConfirmarNovoJogo"
	_painel_confirmar.set_anchors_preset(Control.PRESET_CENTER)
	_painel_confirmar.position = Vector2(-300, -190)
	_painel_confirmar.custom_minimum_size = Vector2(600, 380)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.04, 0.05, 0.94)
	fundo.border_color = Color(0.85, 0.55, 0.4, 0.55)
	fundo.set_border_width_all(1)
	fundo.set_corner_radius_all(10)
	fundo.set_content_margin_all(30.0)
	_painel_confirmar.add_theme_stylebox_override("panel", fundo)
	_painel_confirmar.visible = false
	camada.add_child(_painel_confirmar)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 18)
	_painel_confirmar.add_child(lista)
	lista.add_child(_rotulo("Apagar o progresso?", 34))
	_confirmar_texto = _rotulo(
		"O checkpoint atual será apagado e a campanha recomeça "
		+ "do prólogo. Isso não pode ser desfeito.", 23)
	_confirmar_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmar_texto.custom_minimum_size = Vector2(540, 76)
	lista.add_child(_confirmar_texto)
	_botao_apagar = _botao("Apagar e recomeçar")
	_botao_apagar.name = "BotaoApagarProgresso"
	_botao_apagar.custom_minimum_size = Vector2(540, 64)
	_botao_apagar.add_theme_color_override("font_color", Color(1.0, 0.72, 0.6))
	_botao_apagar.pressed.connect(_confirmar_novo_jogo)
	lista.add_child(_botao_apagar)
	_botao_voltar_confirmar = _botao("Voltar")
	_botao_voltar_confirmar.name = "BotaoVoltarConfirmacao"
	_botao_voltar_confirmar.custom_minimum_size = Vector2(540, 64)
	_botao_voltar_confirmar.pressed.connect(func() -> void:
		if _saindo:
			return
		_clique.play()
		_painel_confirmar.visible = false
		_botao_novo.grab_focus())
	lista.add_child(_botao_voltar_confirmar)
	_painel_confirmar.set_meta("botao_voltar", _botao_voltar_confirmar)


func _travar_botoes() -> void:
	# _saindo também para o pré-aquecimento CC0 e fecha as outras
	# portas (opções/ui_cancel/voltar da confirmação): a partir daqui
	# o único caminho é a troca de cena, sem duplo toque.
	_saindo = true
	for b: Button in [_botao_continuar, _botao_novo, _botao_opcoes,
			_botao_apagar, _botao_voltar_confirmar]:
		if b != null:
			b.disabled = true


## Véu discreto de carregamento: escurece a praça e mostra só
## "Carregando…" — sem barra de progresso falsa (o build do gameplay
## é síncrono e não reporta progresso real). Preguiçoso: só nasce na
## saída, menu assentado não carrega nó a mais. Bloqueia toque.
func _mostrar_carregando() -> void:
	if _carregando == null:
		_carregando = ColorRect.new()
		_carregando.name = "Carregando"
		_carregando.color = Color(0.03, 0.03, 0.04, 0.62)
		_carregando.set_anchors_preset(Control.PRESET_FULL_RECT)
		_carregando.mouse_filter = Control.MOUSE_FILTER_STOP
		var texto: Label = _rotulo("Carregando…", 30)
		texto.name = "TextoCarregando"
		texto.set_anchors_preset(Control.PRESET_CENTER)
		texto.position = Vector2(-200, 120)
		texto.size = Vector2(400, 48)
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_carregando.add_child(texto)
		_camada_ui.add_child(_carregando)
	var rotulo_carregando: Label = _carregando.get_node_or_null(
		"TextoCarregando") as Label
	if rotulo_carregando != null:
		var aq: Dictionary = aquecimento_cc0()
		rotulo_carregando.text = "Carregando…" if bool(aq["concluido"]) \
			else "Carregando… (preparando a casa %d%%)" % int(
				100.0 * float(aq["modelos"])
				/ maxf(float(aq["total"]), 1.0))
	_carregando.visible = true


## Saída única pro gameplay: trava tudo, mostra "Carregando…" e só
## troca de cena depois de ele ter sido DESENHADO (2 frames de
## processo: o 1º monta o véu no layout, o 2º garante um desenho
## com ele visível antes do build síncrono congelar a tela). Sem
## isso o toque parecia ignorado até o gameplay aparecer.
func _ir_para_jogo() -> void:
	_travar_botoes()
	if _painel_confirmar != null:
		_painel_confirmar.visible = false
	_mostrar_carregando()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/gameplay.tscn")


## Continuar: o gameplay retoma do checkpoint ao abrir (save válido
## já foi conferido aqui com o mesmo critério dele).
func _continuar() -> void:
	if _saindo:
		return
	_clique.play()
	_ir_para_jogo()


## Novo jogo: sem progresso vai direto; com progresso, confirma antes.
func _pedir_novo_jogo() -> void:
	if _saindo:
		return
	_clique.play()
	if not _tem_progresso:
		_ir_para_jogo()
		return
	_painel_confirmar.visible = true
	(_painel_confirmar.get_meta("botao_voltar") as Button).grab_focus()


## Só aqui o progresso é apagado — depois da confirmação explícita.
## Se apagar falhar, NÃO inicia (senão o gameplay retomaria o save
## velho fingindo que é jogo novo): avisa no próprio painel.
func _confirmar_novo_jogo() -> void:
	if _saindo:
		return
	_clique.play()
	var erro: Error = Salvamento.apagar(CAMINHO_SAVE)
	if erro != OK:
		_confirmar_texto.text = "Não consegui apagar o progresso " \
			+ "(erro %d). Tente de novo." % erro
		return
	_tem_progresso = false
	_resumo_progresso = ""
	_ir_para_jogo()


## Um passo do pré-aquecimento CC0, chamado do _process com o
## cronômetro vencido. Passo -1 = só o catálogo (cc0_stats carrega
## o JSON de ~7,8MB sem parsear modelo: separa o maior custo único
## do primeiro template e, se o catálogo faltar ou já estiver todo
## quente, encerra sem disparar avisos à toa). O atalho de "tudo
## quente" compara com o tamanho do CATÁLOGO (45), não com o da
## lista (27): templates quentes de chaves fora da lista não provam
## que as da lista aqueceram (Frente BH). Depois, 1 modelo por
## passo via cc0_aquecer([chave]) — chave já quente custa ~0.
## Sem alocação: lote reutilizado, nenhum Dictionary/Array novo.
func _passo_aquecimento_cc0() -> void:
	if _aquecer_indice < 0:
		var stats: Dictionary = C.cc0_stats()
		var catalogo: int = int(stats.get("catalogo", 0))
		if catalogo <= 0 or int(stats.get("templates", 0)) >= catalogo:
			_aquecer_indice = AQUECER_CC0_CHAVES.size()
		else:
			_aquecer_indice = 0
		return
	if _aquecer_indice >= AQUECER_CC0_CHAVES.size():
		return
	_aquecer_lote[0] = AQUECER_CC0_CHAVES[_aquecer_indice]
	_aquecer_indice += 1
	C.cc0_aquecer(_aquecer_lote)


## Estado do pré-aquecimento p/ QA/medição (aloca só quando chamado).
func aquecimento_cc0() -> Dictionary:
	return {
		"catalogo": _aquecer_indice >= 0,
		"modelos": clampi(_aquecer_indice, 0, AQUECER_CC0_CHAVES.size()),
		"total": AQUECER_CC0_CHAVES.size(),
		"concluido": _aquecer_indice >= AQUECER_CC0_CHAVES.size(),
	}


## Compatibilidade: nome antigo do botão único do menu.
func _iniciar() -> void:
	if _tem_progresso:
		_continuar()
	else:
		_pedir_novo_jogo()


# ============================================================ ANIMAÇÃO
func _notification(que: int) -> void:
	# 486: app sem foco nao anima o menu (bateria/calor); volta so.
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_process(false)
	elif que == NOTIFICATION_APPLICATION_FOCUS_IN and not _saindo:
		set_process(true)


func _process(delta: float) -> void:
	_tempo += delta
	# 485: menu parado 20s cai pra economia (farol continua vivo
	# a 30fps); qualquer toque/tecla restaura na hora.
	_ocioso_menu_s += delta
	if _ocioso_menu_s >= 20.0 and not opcoes_abertas():
		Config.definir_ociosidade(_ocioso_menu_s)
	# Rajada de vento: respiração lenta com picos — manda nas folhas,
	# copas, papéis e no volume do vento (tudo sincronizado).
	_rajada = clampf(0.52 + 0.3 * sin(_tempo * 0.43) * sin(_tempo * 0.17 + 1.9)
		+ 0.18 * sin(_tempo * 1.31 + 0.6), 0.08, 1.0)
	for sistema: GPUParticles3D in _folhas_sistemas:
		sistema.speed_scale = 0.65 + _rajada * 0.85
	if _vento_player != null:
		_vento_player.volume_db = lerpf(-16.5, -10.0, _rajada)

	# Feixe girando devagar, com cintilação de lâmpada velha e uma falha
	# breve a cada ~17s (o farol está destruído, mas teimoso).
	if _feixe != null:
		_feixe.rotate_y(delta * 0.2)
		var cintila: float = 0.94 + 0.06 * sin(_tempo * 23.0) * sin(_tempo * 7.3)
		var ciclo_falha: float = fmod(_tempo, 17.0)
		if ciclo_falha > 16.55 and ciclo_falha < 16.8:
			cintila *= 0.35
		if _spot_farol != null:
			_spot_farol.light_energy = 2.75 * cintila
		if _brilho_farol != null:
			_brilho_farol.light_energy = 1.3 * cintila
		if _lampada_farol_mat != null:
			_lampada_farol_mat.emission_energy_multiplier = 3.0 * cintila
		if _glow_farol_mat != null:
			_glow_farol_mat.albedo_color.a = 0.4 * cintila
		for dados: Dictionary in _cones_feixe:
			(dados["mat"] as ShaderMaterial).set_shader_parameter(
				"intensidade", float(dados["base"]) * cintila)

	# Deriva lenta de câmera: menu vivo, farol sempre no quadro.
	if _camera != null:
		# Reduzir tremor tambem acalma a deriva do menu (25%).
		var deriva: float = 0.25 if Config.reduzir_tremor else 1.0
		_camera.position = CAM_BASE + Vector3(
			sin(_tempo * 0.07) * 1.7,
			sin(_tempo * 0.11) * 0.38,
			sin(_tempo * 0.05 + 1.2) * 0.9) * deriva
		_camera.look_at(CAM_ALVO + Vector3(sin(_tempo * 0.06) * 0.7,
			sin(_tempo * 0.09) * 0.3, 0), Vector3.UP)

	# Copas balançando dessincronizadas, mais forte na rajada.
	for dados: Dictionary in _copas:
		var copa := dados["no"] as Node3D
		if copa == null:
			continue
		var fase: float = float(dados["fase"])
		var amp: float = float(dados["amp"]) * (0.45 + _rajada)
		copa.rotation.z = amp * sin(_tempo * 0.95 + fase)
		copa.rotation.x = amp * 0.7 * sin(_tempo * 0.73 + fase * 1.7)

	# Nuvens andando com o vento, reciclando nas bordas.
	for dados: Dictionary in _nuvens:
		var nuvem := dados["no"] as Node3D
		if nuvem == null:
			continue
		nuvem.position.x += float(dados["velocidade"]) * delta * (0.6 + _rajada)
		if nuvem.position.x > 105.0:
			nuvem.position.x = -105.0

	# Pássaros em círculo, asas batendo (planeio de vez em quando).
	for dados: Dictionary in _passaros:
		var ave := dados["no"] as Node3D
		if ave == null or not ave.visible:
			continue
		var ang: float = _tempo * float(dados["velocidade"]) + float(dados["fase"])
		var centro: Vector3 = dados["centro"] as Vector3
		var raio: float = float(dados["raio"])
		ave.position = Vector3(centro.x + cos(ang) * raio,
			float(dados["altura"]) + sin(_tempo * 0.5 + float(dados["fase"])) * 1.4,
			centro.z + sin(ang) * raio * 0.72)
		ave.rotation.y = -ang + (0.0 if float(dados["velocidade"]) > 0.0 else PI)
		var planeio: float = clampf(sin(_tempo * 0.34 + float(dados["fase"]) * 2.0) * 1.6, 0.0, 1.0)
		var bater: float = lerpf(0.08, 0.62, planeio) * sin(_tempo * 6.2 + float(dados["fase"]) * 3.0)
		(dados["asa_e"] as Node3D).rotation.z = bater
		(dados["asa_d"] as Node3D).rotation.z = -bater

	# Papéis rodando e quicando no chão conforme a rajada.
	for dados: Dictionary in _papeis:
		var papel := dados["no"] as MeshInstance3D
		if papel == null:
			continue
		var fase: float = float(dados["fase"])
		var ang: float = _tempo * float(dados["velocidade"]) * (0.5 + _rajada) + fase
		var centro: Vector3 = dados["centro"] as Vector3
		var raio: float = float(dados["raio"])
		var altura: float = 0.48 + _rajada * (0.55 + 0.5 * sin(_tempo * 2.3 + fase * 2.0))
		papel.position = Vector3(centro.x + cos(ang) * raio + _tempo * 0.0,
			maxf(0.47, altura), centro.z + sin(ang) * raio)
		papel.rotation = Vector3(_tempo * 1.7 + fase, ang, _tempo * 1.15 + fase)

	# Luminária piscante (defeito intermitente, não estroboscópio).
	if _lampada_piscante_luz != null:
		var bruto: float = sin(floor(_tempo * 11.0) * 12.9898) * 43758.5453
		var sorte: float = bruto - floor(bruto)
		var fator: float = 0.12 if sorte < 0.14 else (0.55 if sorte < 0.24 else 1.0)
		_lampada_piscante_luz.light_energy = 0.95 * fator
		if _lampada_piscante_mat != null:
			_lampada_piscante_mat.emission_energy_multiplier = 2.6 * fator
		if _lampada_piscante_glow != null:
			_lampada_piscante_glow.albedo_color.a = 0.42 * fator

	# TVs ligadas cintilando + luz de aviação pulsando ao fundo.
	for i: int in _tv_materiais.size():
		var tv := _tv_materiais[i] as StandardMaterial3D
		if tv != null:
			tv.emission_energy_multiplier = 1.25 + 0.45 * sin(_tempo * 9.0 + float(i) * 2.7) \
				* sin(_tempo * 3.1 + float(i))
	if _aviacao_mat != null:
		var pulso: float = pow(maxf(sin(_tempo * 1.9), 0.0), 6.0)
		_aviacao_mat.emission_energy_multiplier = 0.25 + 3.2 * pulso

	# Pré-aquecimento CC0 escalonado (Frente AT): no fim do frame,
	# depois da animação já atualizada; 1 passo a cada intervalo e
	# nada depois de concluído ou ao sair (_saindo) — menu assentado
	# só paga a comparação de dois inteiros/floats, sem alocação.
	# 488: aquecimento pausa com opcoes abertas (painel parado nao
	# disputa frame com parse de modelo) e retoma ao fechar.
	if not _saindo and not opcoes_abertas() \
			and _aquecer_indice < AQUECER_CC0_CHAVES.size():
		_aquecer_espera -= delta
		if _aquecer_espera <= 0.0:
			_aquecer_espera = AQUECER_CC0_INTERVALO
			_passo_aquecimento_cc0()
