extends Node
## Autoload "Config": opções persistidas (user://) + qualidade adaptativa.
## Qualidade: 0=Baixa, 1=Média, 2=Alta, 3=Automática. Tetos pensados pro
## iPhone 13 (A15, tela 2532x1170@60Hz): estabilidade/calor acima de beleza,
## sem deixar feio. Nunca crasha: só mexe em escala de render 3D, AA,
## sombras, glow, partículas e vegetação — nunca em gameplay/narrativa.
## A UI/legenda NUNCA é reduzida: scaling_3d só afeta o render 3D, o HUD
## (canvas) continua na resolução cheia em qualquer nível/escala.
##
## AUTOMÁTICA = resolução dinâmica + recursos por faixa de escala:
## mira FPS_ALVO_AUTO com histerese (desce rápido sob queda, sobe devagar
## com folga sustentada, passos pequenos pra não realocar buffer toda
## hora). A escala decide o nível de recursos (sombra/glow/partículas/
## vegetação): >=0,92 Alta, >=0,75 Média, senão Baixa. Níveis manuais têm
## escala fixa (previsível: quem escolheu Alta quer Alta).
##
## AA: MSAA 2x em todos os níveis manuais. No tile GPU do A15 o MSAA 2x é
## barato (resolve no tile) e segura a borda dos prédios/farol; FXAA é
## passe de tela cheia que borra textura/placa e não resolve cintilação
## especular — fica só como rede de segurança se a escala dinâmica cair
## abaixo de 0,6 (aí o MSAA sai e o FXAA entra). MSAA 4x não entra: dobra
## banda de memória pelo ganho pequeno em tela de celular.
##
## Upscaling: FSR1/FSR2 são Forward+-ONLY (docs oficiais + erro real do
## motor: "FSR1 is only available when using the Forward+ renderer").
## No Mobile o scaling_3d é bilinear por sampler de hardware — quase de
## graça no tile GPU. Não há sharpening pro bilinear no 4.3; a nitidez
## vem de MSAA 2x + anisotropia 4x + mipmap bias automático do motor
## (log2(escala) no Mobile, compensa o borrão do upscale). USAR_FSR fica
## false e o caminho FSR só existe pra um eventual build Forward+;
## ligar no Mobile só gera erro no log e cai pra bilinear.
##
## Anisotropia/mipmaps são ProjectSettings (valem na criação das
## texturas): rendering/textures/default_filters/anisotropic_filtering_level=2
## (4x; rua/calçada em ângulo rasante pede, 8x+ é banda jogada fora no
## celular) e texture_mipmap_bias=0.0 (negativo afia e cintila/custa
## banda; positivo borra). Estão no project.godot; mudar exige reiniciar.

signal qualidade_mudou(nivel: int)

const Salvamento := preload("res://scripts/core/salvamento.gd")
const Validacao := preload("res://scripts/core/validacao.gd")
const Eventos := preload("res://scripts/core/eventos.gd")

## Arquivo atual (JSON versionado + checksum + backup, via
## core/salvamento.gd). CAMINHO é o formato antigo (ConfigFile): só é
## lido pra migrar quem já tinha opções salvas; nunca mais é escrito.
const CAMINHO_NOVO: String = "user://configuracoes.json"
const CAMINHO: String = "user://configuracoes.cfg"
const VERSAO_CONFIG: int = 1

## Alvo da Automática. 60 = suavidade primeiro (a escala cede antes do
## FPS); trocar pra 30 se o aparelho esquentar: a escala sobe e o jogo
## fica mais nítido, porém a 30fps. Manual Alta sempre pode ir a 60.
const FPS_ALVO_AUTO: float = 60.0
const USAR_FSR: bool = false  # Forward+-only; Mobile = bilinear
const ESCALA_MIN_AUTO: float = 0.55
const ESCALA_MAX_AUTO: float = 1.0
## Escala fixa dos níveis manuais [Baixa, Média, Alta].
const ESCALAS: Array[float] = [0.65, 0.85, 1.0]
## Atlas da sombra direcional por nível (RenderingServer, runtime).
## 2048 é o teto: acima disso o passe de sombra come banda/calor no A15
## sem ganho visível em tela de 6,1". Baixa nem liga a sombra do sol.
const SOMBRA_ATLAS: Array[int] = [1024, 1024, 2048]
const SOMBRA_DISTANCIA: Array[float] = [40.0, 55.0, 70.0]
const PARTICULAS_RATIO: Array[float] = [0.35, 0.7, 1.0]
const VEGETACAO_FRACAO: Array[float] = [0.35, 0.7, 1.0]

var sensibilidade: float = 0.005
var volume: float = 0.8
var dificuldade: int = 1  # 0 Fácil, 1 Normal, 2 Difícil
var qualidade: int = 3    # 0 Baixa, 1 Média, 2 Alta, 3 Automática
var mostrar_fps: bool = false  # overlay de debug (otimizacao.gd lê)

## Caminhos efetivos (variáveis, não const, pra teste poder redirecionar
## sem tocar no arquivo real do jogador).
var caminho_arquivo: String = CAMINHO_NOVO
var caminho_legado: String = CAMINHO

## Barramento tipado (core/eventos.gd) espelhando o sinal
## qualidade_mudou: quem preferir assinar com validação de tipos usa
## Config.eventos.assinar(&"qualidade_mudou", callable). O sinal
## continua sendo a API principal — nada muda pra quem já ouve ele.
var eventos: RefCounted = Eventos.new()

var _nivel_auto: int = 1
var _escala_auto: float = 0.85
var _tempo_avaliacao: float = 0.0
var _soma_delta: float = 0.0
var _amostras: int = 0
var _avaliacoes_com_folga: int = 0


func _init() -> void:
	eventos.definir_evento(&"qualidade_mudou", [TYPE_INT])


func _ready() -> void:
	carregar()
	aplicar_volume()
	# Teto de 60: a tela do iPhone 13 é 60Hz; renderizar acima só esquenta
	# (menu parado a 120fps em aparelho ProMotion futuro idem).
	Engine.max_fps = 60
	# Aplica a qualidade depois que a primeira cena existir.
	call_deferred("aplicar_qualidade")


func carregar() -> void:
	var resultado: Dictionary = Salvamento.carregar(caminho_arquivo, VERSAO_CONFIG)
	if bool(resultado["ok"]):
		_aplicar_dados(resultado["dados"])
		return
	# Sem arquivo novo válido: tenta o formato antigo (ConfigFile) e, se
	# existir, migra na hora pro formato novo — opções do jogador não se
	# perdem na troca de formato. Arquivo novo corrompido já caiu pro
	# backup dentro do Salvamento; se nem backup prestou, legado é a
	# última rede antes dos padrões.
	var cfg := ConfigFile.new()
	if cfg.load(caminho_legado) == OK:
		_aplicar_dados({
			"sensibilidade": cfg.get_value("opcoes", "sensibilidade", sensibilidade),
			"volume": cfg.get_value("opcoes", "volume", volume),
			"dificuldade": cfg.get_value("opcoes", "dificuldade", dificuldade),
			"qualidade": cfg.get_value("opcoes", "qualidade", qualidade),
			"mostrar_fps": cfg.get_value("opcoes", "mostrar_fps", mostrar_fps),
		})
		salvar()


## Aplica um Dictionary de opções com validação de tipo e faixa
## (core/validacao.gd): valor de tipo errado ou fora da faixa nunca
## quebra a leitura, cai no padrão/limite.
func _aplicar_dados(dados: Dictionary) -> void:
	sensibilidade = Validacao.numero(dados, "sensibilidade", sensibilidade, 0.001, 0.02)
	volume = Validacao.numero(dados, "volume", volume, 0.0, 1.0)
	dificuldade = Validacao.inteiro(dados, "dificuldade", dificuldade, 0, 2)
	qualidade = Validacao.inteiro(dados, "qualidade", qualidade, 0, 3)
	mostrar_fps = Validacao.booleano(dados, "mostrar_fps", mostrar_fps)


func salvar() -> void:
	# Escrita atômica + backup + checksum (core/salvamento.gd). Falha de
	# disco não pode derrubar o jogo: avisa e segue com o valor em memória.
	var erro: Error = Salvamento.salvar(caminho_arquivo, {
		"sensibilidade": sensibilidade,
		"volume": volume,
		"dificuldade": dificuldade,
		"qualidade": qualidade,
		"mostrar_fps": mostrar_fps,
	}, VERSAO_CONFIG)
	if erro != OK:
		push_warning("Config: não conseguiu salvar opções (erro %d)" % erro)


func aplicar_volume() -> void:
	var db: float = -60.0
	if volume > 0.01:
		db = linear_to_db(volume)
	AudioServer.set_bus_volume_db(0, db)


func _nivel_efetivo() -> int:
	if qualidade == 3:
		return _nivel_auto
	return qualidade


## Nível realmente em uso (0 Baixa, 1 Média, 2 Alta) — resolve a Automática.
func nivel_atual() -> int:
	return _nivel_efetivo()


## Escala 3D realmente em uso (manual fixa ou dinâmica da Automática).
func escala_atual() -> float:
	if qualidade == 3:
		return _escala_auto
	return ESCALAS[clampi(qualidade, 0, 2)]


func aplicar_qualidade() -> void:
	var nivel: int = _nivel_efetivo()
	var escala: float = escala_atual()
	var raiz: Viewport = get_tree().root
	raiz.scaling_3d_scale = escala
	# FSR1 só na faixa onde compensa (ver cabeçalho); resto bilinear.
	if USAR_FSR and escala >= 0.7 and escala < 0.98:
		raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	else:
		raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	# Rede de segurança: escala muito baixa troca MSAA por FXAA.
	if escala < 0.6:
		raiz.msaa_3d = Viewport.MSAA_DISABLED
		raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		raiz.msaa_3d = Viewport.MSAA_2X
		raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	# Atlas de sombra em runtime (não exige reiniciar): Baixa/Média 1024
	# corta o passe de sombra pela metade em banda; Alta 2048.
	RenderingServer.directional_shadow_atlas_set_size(SOMBRA_ATLAS[nivel], true)
	# Atlas posicional (spot do farol no menu): 1024 basta, 2048 é luxo.
	# Atlas posicional 1024 (o padrão mobile é 2048; só o spot do farol
	# usa, e só na Alta). Quadrantes são ProjectSettings, não runtime.
	RenderingServer.viewport_set_positional_shadow_atlas_size(
		raiz.get_viewport_rid(), 1024, true)
	for no: Node in get_tree().get_nodes_in_group("sol"):
		var luz := no as DirectionalLight3D
		if luz != null:
			luz.shadow_enabled = nivel > 0
			# Sombra direcional é o custo fixo maior no mobile: distância
			# menor na Média mantém o miolo da rua sombreado sem pagar o
			# mapa inteiro do bairro.
			luz.directional_shadow_max_distance = SOMBRA_DISTANCIA[nivel]
			# PSSM 4 splits (padrão) = 4 passes de sombra; 2 splits cobre
			# rua+mercado com o mesmo atlas e metade dos passes. Ortogonal
			# (menu, câmera fixa) é escolha da cena: não mexe.
			if luz.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS:
				luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# Glow (bloom) é passe de tela cheia: fora na Baixa, dentro no resto.
	# O WorldEnvironment do mundo/menu entra no grupo "ambiente".
	for no: Node in get_tree().get_nodes_in_group("ambiente"):
		var we := no as WorldEnvironment
		if we != null and we.environment != null:
			we.environment.glow_enabled = nivel > 0
	for no: Node in get_tree().get_nodes_in_group("particulas"):
		var p := no as GPUParticles3D
		if p != null:
			p.amount_ratio = PARTICULAS_RATIO[nivel]
	# Vegetação densa (MultiMesh): reduz instâncias visíveis na Baixa/Média
	# sem recriar geometria. Decorativo distante some só na Baixa.
	for no: Node in get_tree().get_nodes_in_group("vegetacao_densa"):
		var mmi := no as MultiMeshInstance3D
		if mmi != null and mmi.multimesh != null:
			var total: int = mmi.multimesh.instance_count
			var fracao: float = VEGETACAO_FRACAO[nivel]
			mmi.multimesh.visible_instance_count = int(float(total) * fracao)
	for no: Node in get_tree().get_nodes_in_group("decor_distante"):
		var n3 := no as Node3D
		if n3 != null:
			n3.visible = nivel > 0
	qualidade_mudou.emit(nivel)
	eventos.emitir(&"qualidade_mudou", [nivel])


func _nivel_da_escala(escala: float) -> int:
	if escala >= 0.92:
		return 2
	if escala >= 0.75:
		return 1
	return 0


func _process(delta: float) -> void:
	if qualidade != 3:
		return
	# Automática: avalia a cada 0,5s pelo delta real (Engine FPS é
	# suavizado demais pra reagir). Ignora os primeiros segundos de cena
	# (build/spawn) pra não despencar a escala por hitch de carregamento.
	# Delta desscalado: FPS é tempo de parede — com time_scale != 1 o
	# delta do _process vem multiplicado e derrubaria a escala à toa.
	var delta_real: float = delta / maxf(Engine.time_scale, 0.001)
	_tempo_avaliacao += delta_real
	if _tempo_avaliacao < 3.0:
		return
	_soma_delta += delta_real
	_amostras += 1
	if _soma_delta < 0.5:
		return
	var fps_medio: float = float(_amostras) / maxf(_soma_delta, 0.001)
	_soma_delta = 0.0
	_amostras = 0
	var escala_antes: float = _escala_auto
	if fps_medio < FPS_ALVO_AUTO - 4.0:
		# Desce rápido (protege FPS/calor): passo proporcional à queda.
		var queda: float = clampf((FPS_ALVO_AUTO - fps_medio) / FPS_ALVO_AUTO, 0.05, 0.2)
		_escala_auto = clampf(_escala_auto - queda, ESCALA_MIN_AUTO, ESCALA_MAX_AUTO)
		_avaliacoes_com_folga = 0
	elif fps_medio > FPS_ALVO_AUTO - 1.5:
		# No teto do vsync não dá pra saber a folga: sobe devagar, só com
		# folga sustentada (4 avaliações = 2s), passo pequeno.
		_avaliacoes_com_folga += 1
		if _avaliacoes_com_folga >= 4:
			_escala_auto = clampf(_escala_auto + 0.03, ESCALA_MIN_AUTO, ESCALA_MAX_AUTO)
			_avaliacoes_com_folga = 0
	else:
		_avaliacoes_com_folga = 0
	if absf(_escala_auto - escala_antes) < 0.005:
		return
	var nivel_novo: int = _nivel_da_escala(_escala_auto)
	if nivel_novo != _nivel_auto:
		_nivel_auto = nivel_novo
		aplicar_qualidade()  # recursos + escala + sinal pros ouvintes
	else:
		# Só escala: aplica direto sem reemitir qualidade_mudou (evita
		# reauditoria de cena a cada ajuste fino).
		var raiz: Viewport = get_tree().root
		raiz.scaling_3d_scale = _escala_auto
		if USAR_FSR and _escala_auto >= 0.7 and _escala_auto < 0.98:
			raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		else:
			raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		if _escala_auto < 0.6:
			raiz.msaa_3d = Viewport.MSAA_DISABLED
			raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		elif raiz.msaa_3d == Viewport.MSAA_DISABLED:
			raiz.msaa_3d = Viewport.MSAA_2X
			raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
