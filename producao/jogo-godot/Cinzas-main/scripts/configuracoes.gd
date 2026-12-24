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
## vegetação) com BANDA DE HISTERESE (Frente AU, recomendação da AO):
## sobe pra Alta só com escala >=0,92 e só sai da Alta abaixo de 0,88
## (Média: sobe >=0,75, sai abaixo de 0,71). Sem a banda, escala
## pairando no limiar ligava/desligava sombra/glow/partícula e emitia
## qualidade_mudou em ciclo de poucos segundos. Níveis manuais têm
## escala fixa (previsível: quem escolheu Alta quer Alta) e não mudam.
##
## Sinais só quando o valor efetivo muda (Frente AU): aplicar_qualidade
## reaplica recursos sempre (cena nova precisa), mas qualidade_mudou só
## emite se o nível mudou OU se entrou ouvinte novo desde a última
## emissão — menu que volta do gameplay conecta e chama aplicar pra
## sincronizar atmosfera/sombra do farol, e precisa receber o nível
## atual mesmo sem mudança. definir_* repetido já era no-op.
##
## Extremos (Frente AU): valor fora de faixa/tipo errado em arquivo
## antigo/corrompido cai em clamp/padrão seguro via core/validacao.gd
## sem apagar as opções válidas (campo desconhecido de build futura é
## preservado na regravação); atribuição direta fora de faixa é
## limitada pelo setter (qualidade=99 nunca vira índice de array).
## salvar() repetido sem mudança é no-op: não reescreve nem rotaciona
## o backup (menu chama salvar ao fechar opções e a cada slider).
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
## Acessibilidade/dificuldade (Frente AC): setters abaixo persistem e
## emitem; atribuir a variável direto (menu antigo) continua valendo,
## só não emite — quem precisa reagir em runtime ouve estes sinais.
signal dificuldade_mudou(nivel: int)
signal legenda_mudou(tamanho: int, fundo: bool)
signal vibracao_mudou(ligada: bool)
signal tremor_mudou(reduzido: bool)
signal opcoes_extras_mudou

const Salvamento := preload("res://scripts/core/salvamento.gd")
const Validacao := preload("res://scripts/core/validacao.gd")
const Eventos := preload("res://scripts/core/eventos.gd")

## Arquivo atual (JSON versionado + checksum + backup, via
## core/salvamento.gd). CAMINHO é o formato antigo (ConfigFile): só é
## lido pra migrar quem já tinha opções salvas; nunca mais é escrito.
const CAMINHO_NOVO: String = "user://configuracoes.json"
const CAMINHO: String = "user://configuracoes.cfg"
const VERSAO_CONFIG: int = 1
## Chaves que esta build conhece; qualquer outra no arquivo é opção de
## build futura e é preservada na regravação (não apagar o que não
## entendemos — a versão do formato continua 1, campos são opcionais).
const CHAVES_CONHECIDAS: Array[String] = [
	"sensibilidade", "volume", "dificuldade", "qualidade", "mostrar_fps",
	"legenda_tamanho", "legenda_fundo", "vibracao", "reduzir_tremor",
	"inverter_camera_y", "legenda_contraste", "hud_escala", "brilho",
	"limite_fps",
	# Onda 500 (451-455): acessibilidade/controle novos.
	"reduzir_flash", "legenda_direcao_som", "analogico_canhoto",
	"hud_opacidade", "camera_suavidade",
]

## Alvo da Automática. 60 = suavidade primeiro (a escala cede antes do
## FPS); trocar pra 30 se o aparelho esquentar: a escala sobe e o jogo
## fica mais nítido, porém a 30fps. Manual Alta sempre pode ir a 60.
const FPS_ALVO_AUTO: float = 60.0
const USAR_FSR: bool = false  # Forward+-only; Mobile = bilinear
const ESCALA_MIN_AUTO: float = 0.55
const ESCALA_MAX_AUTO: float = 1.0
## Escala fixa dos níveis manuais [Baixa, Média, Alta].
const ESCALAS: Array[float] = [0.65, 0.85, 1.0]
## Banda de histerese da Automática (Frente AU): limiar de SUBIDA de
## nível é maior que o de DESCIDA. Banda de 0,04 > passo de subida
## (0,03): cruzar pra cima e oscilar um passo não derruba o nível.
const LIMIAR_SUBIR_MEDIA: float = 0.75
const LIMIAR_DESCER_MEDIA: float = 0.71
const LIMIAR_SUBIR_ALTA: float = 0.92
const LIMIAR_DESCER_ALTA: float = 0.88
## Ritmo da Automática: avalia a cada 0,5s; desce na primeira avaliação
## com FPS médio abaixo de FPS_DESCER_AUTO (passo proporcional à queda,
## 0,05–0,20 — estabilidade primeiro); sobe +0,03 só com folga
## sustentada (FPS acima de FPS_SUBIR_AUTO por 4 avaliações = 2s).
## Entre os dois limiares é zona morta: nada muda, folga zera.
const FPS_DESCER_AUTO: float = FPS_ALVO_AUTO - 4.0
const FPS_SUBIR_AUTO: float = FPS_ALVO_AUTO - 1.5
const INTERVALO_AVALIACAO_AUTO: float = 0.5
const AQUECIMENTO_AUTO: float = 3.0
const PASSO_SUBIR_AUTO: float = 0.03
const AVALIACOES_PARA_SUBIR: int = 4
## Amostra de delta limitada: hitch único de carregamento não despenca
## a escala — frame acima de DELTA_MAX_AMOSTRA reseta a janela de
## avaliação sem amostrar, e a pior amostra de cada janela sai da
## média. FPS real baixo sustentado continua descendo (delta 0,25 =
## 4fps, bem abaixo do limiar de descida).
const DELTA_MAX_AMOSTRA: float = 0.25
## Padrões seguros (também é o destino de NaN via setter/arquivo).
const PADRAO_SENSIBILIDADE: float = 0.005
const PADRAO_VOLUME: float = 0.8
## Atlas da sombra direcional por nível (RenderingServer, runtime).
## 2048 é o teto: acima disso o passe de sombra come banda/calor no A15
## sem ganho visível em tela de 6,1". Baixa nem liga a sombra do sol.
const SOMBRA_ATLAS: Array[int] = [1024, 1024, 2048]
const SOMBRA_DISTANCIA: Array[float] = [40.0, 55.0, 70.0]
const PARTICULAS_RATIO: Array[float] = [0.35, 0.7, 1.0]
const VEGETACAO_FRACAO: Array[float] = [0.35, 0.7, 1.0]

## Setters com clamp (Frente AU): atribuição direta de menu/slider ou
## código futuro nunca deixa valor fora de faixa em memória — o resto
## do arquivo (índice de array, escala, volume em dB) confia nisso.
## NaN cai no padrão (clampf(NAN) é NAN e envenena comparação pra
## sempre); INF limita na faixa.
var sensibilidade: float = PADRAO_SENSIBILIDADE:
	set(valor):
		sensibilidade = PADRAO_SENSIBILIDADE if is_nan(valor) \
			else clampf(valor, 0.001, 0.02)
var volume: float = PADRAO_VOLUME:
	set(valor):
		volume = PADRAO_VOLUME if is_nan(valor) else clampf(valor, 0.0, 1.0)
var dificuldade: int = 1:  # 0 Fácil, 1 Normal, 2 Difícil
	set(valor):
		dificuldade = clampi(valor, 0, 2)
var qualidade: int = 3:    # 0 Baixa, 1 Média, 2 Alta, 3 Automática
	set(valor):
		qualidade = clampi(valor, 0, 3)
var mostrar_fps: bool = false  # overlay de debug (otimizacao.gd lê)
## Legenda acessível (Frente AC): 0 Pequena, 1 Normal (padrão de
## sempre), 2 Grande; fundo = painel escuro atrás da fala (desligado
## = só texto com contorno/sombra, pra quem quer a tela mais limpa).
## Campos NOVOS e opcionais no JSON (versão continua 1): arquivo
## antigo sem eles carrega com estes padrões, arquivo novo lido por
## build antigo só ignora as chaves extras.
var legenda_tamanho: int = 1:
	set(valor):
		legenda_tamanho = clampi(valor, 0, 2)
var legenda_fundo: bool = true
## Vibração curta só em transição grave (ferido grave/contaminação
## crítica); desligável nas opções de acessibilidade.
var vibracao: bool = true
## Acessibilidade de movimento: reduz tremor de sintomas da camera
## e a respiracao do enquadramento cinematografico (camera_rig le
## daqui). Padrao desligado = apresentacao de sempre.
var reduzir_tremor: bool = false
## Opcoes extras (Frente D 200): inverter Y da camera, legenda de
## alto contraste, escala da interface (0/1/2 = 90/100/115%), brilho
## do grading (0,85-1,15, visual.gd le) e teto de FPS (60 padrao;
## 30 = bateria/calor, Automática mira o teto escolhido).
var inverter_camera_y: bool = false
var legenda_contraste: bool = false
var hud_escala: int = 1:
	set(valor):
		hud_escala = clampi(valor, 0, 2)
var brilho: float = 1.0:
	set(valor):
		brilho = 1.0 if is_nan(valor) else clampf(valor, 0.85, 1.15)
var limite_fps: int = 60:
	set(valor):
		limite_fps = 30 if valor <= 45 else 60
## Onda 500: flash da explosao limitado (fotossensibilidade),
## direcao/sons na legenda (acessibilidade auditiva), analogico
## canhoto, opacidade da HUD e suavidade do arraste da camera.
var reduzir_flash: bool = false
var legenda_direcao_som: bool = false
var analogico_canhoto: bool = false
var hud_opacidade: float = 1.0:
	set(valor):
		hud_opacidade = 1.0 if is_nan(valor) else clampf(valor, 0.55, 1.0)
var camera_suavidade: float = 1.0:
	set(valor):
		camera_suavidade = 1.0 if is_nan(valor) \
			else clampf(valor, 0.7, 1.4)
var _descidas_auto_recentes: Array[float] = []
var _teto_termico: float = 1.0
var _tempo_termico: float = 0.0

const NOMES_DIFICULDADE: Array[String] = ["Fácil", "Normal", "Difícil"]
const NOMES_LEGENDA_TAMANHO: Array[String] = ["Pequena", "Normal", "Grande"]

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
var _soma_delta2: float = 0.0  # variancia p/ detectar jank
var _fxaa_ativo: bool = false
var _viewport_escala_aplicada: float = -1.0
var _viewport_aplicacoes: int = 0  # QA: reaplicar igual nao realoca
var _atlas_aplicado: int = -1
var _atlas_posicional_aplicado: int = -1
var _timer_salvar: Timer
var _amostras: int = 0
var _maior_delta_amostra: float = 0.0
var _avaliacoes_com_folga: int = 0
## Última qualidade vista por aplicar_qualidade/_process: entrar na
## Automática vindo de manual reinicia escala/nível no meio seguro
## (0,85/Média) em vez de retomar escala velha de outra cena/era;
## ficar na Automática entre cenas preserva a adaptação.
var _qualidade_anterior: int = -1
## Última emissão de qualidade_mudou (nível + conjunto de ouvintes):
## aplicar repetido sem mudança e sem ouvinte novo não emite.
var _ultimo_nivel_emitido: int = -1
var _ouvintes_ultima_emissao: Array = []
## Último payload gravado com sucesso (salvar repetido = no-op) e
## campos desconhecidos lidos do arquivo (preservados na regravação).
var _ultimo_salvo: Dictionary = {}
var _ultimo_caminho_salvo: String = ""
var _dados_extras: Dictionary = {}
## Arquivo de build mais nova (versão > VERSAO_CONFIG) recusado na
## leitura: salvar NÃO sobrescreve ele com formato velho (apagaria
## opções que esta build nem entende); opções valem em memória.
var _caminho_versao_futura: String = ""
var _avisou_versao_futura: bool = false


func _init() -> void:
	eventos.definir_evento(&"qualidade_mudou", [TYPE_INT])
	eventos.definir_evento(&"dificuldade_mudou", [TYPE_INT])
	eventos.definir_evento(&"legenda_mudou", [TYPE_INT, TYPE_BOOL])
	eventos.definir_evento(&"vibracao_mudou", [TYPE_BOOL])
	eventos.definir_evento(&"tremor_mudou", [TYPE_BOOL])
	eventos.definir_evento(&"opcoes_extras_mudou", [])


func _ready() -> void:
	carregar()
	aplicar_volume()
	# Teto de 60: a tela do iPhone 13 é 60Hz; renderizar acima só esquenta
	# (menu parado a 120fps em aparelho ProMotion futuro idem).
	Engine.max_fps = limite_fps
	# Aplica a qualidade depois que a primeira cena existir.
	call_deferred("aplicar_qualidade")


func carregar() -> void:
	var resultado: Dictionary = Salvamento.carregar(caminho_arquivo, VERSAO_CONFIG)
	if bool(resultado["ok"]):
		_aplicar_dados(resultado["dados"])
		# Arquivo principal íntegro e payload já normalizado = salvar
		# logo em seguida é no-op. Veio do backup (principal
		# corrompido): NÃO marca, pra próxima salvar reparar o
		# principal em vez de deixar o corrompido no lugar.
		if String(resultado["origem"]) == "principal" \
				and _mesmo_payload(_dados_para_salvar(), resultado["dados"]):
			_ultimo_salvo = _dados_para_salvar()
			_ultimo_caminho_salvo = caminho_arquivo
		return
	if String(resultado["erro"]).contains("maior que a suportada"):
		_caminho_versao_futura = caminho_arquivo
	# Sem arquivo novo válido: tenta o formato antigo (ConfigFile) e, se
	# existir, migra na hora pro formato novo — opções do jogador não se
	# perdem na troca de formato. Arquivo novo corrompido já caiu pro
	# backup dentro do Salvamento; se nem backup prestou, legado é a
	# última rede antes dos padrões (valores em memória ficam).
	var cfg := ConfigFile.new()
	if cfg.load(caminho_legado) == OK and cfg.has_section("opcoes"):
		var dados: Dictionary = {}
		for chave: String in cfg.get_section_keys("opcoes"):
			dados[chave] = cfg.get_value("opcoes", chave)
		_aplicar_dados(dados)
		salvar()


## Aplica um Dictionary de opções com validação de tipo e faixa
## (core/validacao.gd): valor de tipo errado ou fora da faixa nunca
## quebra a leitura, cai no padrão/limite — e campo válido vizinho
## não é apagado por campo inválido. Chave desconhecida é guardada
## em _dados_extras e regravada junto (build futura não perde opção
## ao passar por esta). Campo ausente mantém o valor atual (padrão
## no boot; opção já em memória numa recarga).
func _aplicar_dados(dados: Dictionary) -> void:
	sensibilidade = Validacao.numero(dados, "sensibilidade", sensibilidade, 0.001, 0.02)
	volume = Validacao.numero(dados, "volume", volume, 0.0, 1.0)
	dificuldade = Validacao.inteiro(dados, "dificuldade", dificuldade, 0, 2)
	qualidade = Validacao.inteiro(dados, "qualidade", qualidade, 0, 3)
	mostrar_fps = Validacao.booleano(dados, "mostrar_fps", mostrar_fps)
	legenda_tamanho = Validacao.inteiro(dados, "legenda_tamanho", legenda_tamanho, 0, 2)
	legenda_fundo = Validacao.booleano(dados, "legenda_fundo", legenda_fundo)
	vibracao = Validacao.booleano(dados, "vibracao", vibracao)
	reduzir_tremor = Validacao.booleano(dados, "reduzir_tremor", reduzir_tremor)
	inverter_camera_y = Validacao.booleano(dados, "inverter_camera_y", inverter_camera_y)
	legenda_contraste = Validacao.booleano(dados, "legenda_contraste", legenda_contraste)
	hud_escala = Validacao.inteiro(dados, "hud_escala", hud_escala, 0, 2)
	brilho = Validacao.numero(dados, "brilho", brilho, 0.85, 1.15)
	limite_fps = Validacao.inteiro(dados, "limite_fps", limite_fps, 30, 60)
	reduzir_flash = Validacao.booleano(dados, "reduzir_flash", reduzir_flash)
	legenda_direcao_som = Validacao.booleano(dados,
		"legenda_direcao_som", legenda_direcao_som)
	analogico_canhoto = Validacao.booleano(dados,
		"analogico_canhoto", analogico_canhoto)
	hud_opacidade = Validacao.numero(dados, "hud_opacidade",
		hud_opacidade, 0.55, 1.0)
	camera_suavidade = Validacao.numero(dados, "camera_suavidade",
		camera_suavidade, 0.7, 1.4)
	_dados_extras = {}
	for chave: Variant in dados.keys():
		if typeof(chave) == TYPE_STRING and not CHAVES_CONHECIDAS.has(chave):
			_dados_extras[chave] = dados[chave]


## Payload completo pra gravar: extras preservados + opções atuais
## (conhecidas sobrescrevem qualquer extra de mesmo nome).
func _dados_para_salvar() -> Dictionary:
	var dados: Dictionary = _dados_extras.duplicate(true)
	dados["sensibilidade"] = sensibilidade
	dados["volume"] = volume
	dados["dificuldade"] = dificuldade
	dados["qualidade"] = qualidade
	dados["mostrar_fps"] = mostrar_fps
	dados["legenda_tamanho"] = legenda_tamanho
	dados["legenda_fundo"] = legenda_fundo
	dados["vibracao"] = vibracao
	dados["reduzir_tremor"] = reduzir_tremor
	dados["inverter_camera_y"] = inverter_camera_y
	dados["legenda_contraste"] = legenda_contraste
	dados["hud_escala"] = hud_escala
	dados["brilho"] = brilho
	dados["limite_fps"] = limite_fps
	dados["reduzir_flash"] = reduzir_flash
	dados["legenda_direcao_som"] = legenda_direcao_som
	dados["analogico_canhoto"] = analogico_canhoto
	dados["hud_opacidade"] = hud_opacidade
	dados["camera_suavidade"] = camera_suavidade
	return dados


## Compara payloads pelo JSON canônico (chaves ordenadas, número
## integral normalizado): int 2 e float 2.0 vindos do JSON não podem
## parecer mudança.
func _mesmo_payload(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(_normalizar(a), "", true) \
		== JSON.stringify(_normalizar(b), "", true)


func _normalizar(valor: Variant) -> Variant:
	if typeof(valor) == TYPE_DICTIONARY:
		var saida: Dictionary = {}
		for chave: Variant in valor.keys():
			saida[chave] = _normalizar(valor[chave])
		return saida
	if typeof(valor) == TYPE_ARRAY:
		var lista: Array = []
		for item: Variant in valor:
			lista.append(_normalizar(item))
		return lista
	if typeof(valor) == TYPE_FLOAT and is_finite(valor) \
			and absf(valor) < 9007199254740992.0 \
			and is_equal_approx(valor, roundf(valor)):
		return int(valor)
	return valor


func salvar() -> void:
	if _caminho_versao_futura == caminho_arquivo \
			and FileAccess.file_exists(caminho_arquivo):
		if not _avisou_versao_futura:
			_avisou_versao_futura = true
			push_warning("Config: arquivo de versão futura preservado, "
				+ "opções não serão gravadas nesta build")
		return
	var dados: Dictionary = _dados_para_salvar()
	# Repetido sem mudança = no-op (não reescreve, não rotaciona o
	# backup bom pra fora). Arquivo apagado por fora volta a gravar;
	# caminho trocado (teste) grava no novo.
	if _ultimo_caminho_salvo == caminho_arquivo \
			and _mesmo_payload(dados, _ultimo_salvo) \
			and FileAccess.file_exists(caminho_arquivo):
		return
	# Escrita atômica + backup + checksum (core/salvamento.gd). Falha de
	# disco não pode derrubar o jogo: avisa e segue com o valor em memória
	# (cache não atualiza: próxima salvar tenta de novo).
	var erro: Error = Salvamento.salvar(caminho_arquivo, dados, VERSAO_CONFIG)
	if erro != OK:
		push_warning("Config: não conseguiu salvar opções (erro %d)" % erro)
		return
	_ultimo_salvo = dados
	_ultimo_caminho_salvo = caminho_arquivo


## Troca a dificuldade, persiste e avisa quem ouve (gameplay pode
## aplicar em runtime: _jog.aplicar_dificuldade + ia.definir_
## dificuldade dos contaminados — linhas exatas em docs/menu-hud.md).
## Sem ouvinte, vale no próximo checkpoint/continuar, como sempre.
## Valor repetido é no-op: nem salva nem emite.
func definir_dificuldade(nivel: int) -> void:
	nivel = clampi(nivel, 0, 2)
	if nivel == dificuldade:
		return
	dificuldade = nivel
	salvar()
	dificuldade_mudou.emit(nivel)
	eventos.emitir(&"dificuldade_mudou", [nivel])


## Legenda acessível: persiste e avisa; a HUD aplica na hora (fonte/
## fundo) sem reiniciar. Repetido = no-op.
func definir_legenda(tamanho: int, fundo: bool) -> void:
	tamanho = clampi(tamanho, 0, 2)
	if tamanho == legenda_tamanho and fundo == legenda_fundo:
		return
	legenda_tamanho = tamanho
	legenda_fundo = fundo
	salvar()
	legenda_mudou.emit(tamanho, fundo)
	eventos.emitir(&"legenda_mudou", [tamanho, fundo])


func definir_vibracao(ligada: bool) -> void:
	if ligada == vibracao:
		return
	vibracao = ligada
	salvar()
	vibracao_mudou.emit(ligada)
	eventos.emitir(&"vibracao_mudou", [ligada])


## Reduzir tremor de camera: persiste e avisa; camera_rig le o valor
## a cada frame (troca vale na hora, sem reiniciar). Repetido = no-op.
func definir_reduzir_tremor(reduzido: bool) -> void:
	if reduzido == reduzir_tremor:
		return
	reduzir_tremor = reduzido
	salvar()
	tremor_mudou.emit(reduzido)
	eventos.emitir(&"tremor_mudou", [reduzido])


## Opcoes extras: persistem e avisam (HUD/camera/visual leem na
## hora). Repetido = no-op, como as demais definir_*.
func definir_inverter_camera_y(inverter: bool) -> void:
	if inverter == inverter_camera_y:
		return
	inverter_camera_y = inverter
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_legenda_contraste(alto: bool) -> void:
	if alto == legenda_contraste:
		return
	legenda_contraste = alto
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_hud_escala(nivel: int) -> void:
	nivel = clampi(nivel, 0, 2)
	if nivel == hud_escala:
		return
	hud_escala = nivel
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_brilho(valor: float) -> void:
	valor = clampf(valor, 0.85, 1.15) if is_finite(valor) else 1.0
	if is_equal_approx(valor, brilho):
		return
	brilho = valor
	salvar_agendado()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


## Teto de FPS 30/60: vale ja (respeitando economia de tela) e a
## Automatica passa a mirar o teto (30 = escala sobe, calor desce).
func definir_limite_fps(fps: int) -> void:
	fps = 30 if fps <= 45 else 60
	if fps == limite_fps:
		return
	limite_fps = fps
	Engine.max_fps = mini(limite_fps, 30) if _economia_tela else limite_fps
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


## Volta todas as opcoes ao padrao (qualidade Automática inclusa),
## persiste uma vez e avisa todos os ouvintes.
func restaurar_padroes() -> void:
	sensibilidade = PADRAO_SENSIBILIDADE
	volume = PADRAO_VOLUME
	dificuldade = 1
	qualidade = 3
	legenda_tamanho = 1
	legenda_fundo = true
	vibracao = true
	reduzir_tremor = false
	inverter_camera_y = false
	legenda_contraste = false
	hud_escala = 1
	brilho = 1.0
	limite_fps = 60
	reduzir_flash = false
	legenda_direcao_som = false
	analogico_canhoto = false
	hud_opacidade = 1.0
	camera_suavidade = 1.0
	Engine.max_fps = mini(limite_fps, 30) if _economia_tela else limite_fps
	aplicar_volume()
	aplicar_qualidade()
	salvar()
	dificuldade_mudou.emit(dificuldade)
	legenda_mudou.emit(legenda_tamanho, legenda_fundo)
	vibracao_mudou.emit(vibracao)
	tremor_mudou.emit(reduzir_tremor)
	opcoes_extras_mudou.emit()


## 451-455: setters persistidos das opcoes novas (repetido=no-op).
func definir_reduzir_flash(reduzir: bool) -> void:
	if reduzir == reduzir_flash:
		return
	reduzir_flash = reduzir
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_legenda_direcao_som(ligado: bool) -> void:
	if ligado == legenda_direcao_som:
		return
	legenda_direcao_som = ligado
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_analogico_canhoto(canhoto: bool) -> void:
	if canhoto == analogico_canhoto:
		return
	analogico_canhoto = canhoto
	salvar()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_hud_opacidade(valor: float) -> void:
	valor = clampf(valor, 0.55, 1.0) if is_finite(valor) else 1.0
	if is_equal_approx(valor, hud_opacidade):
		return
	hud_opacidade = valor
	salvar_agendado()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


func definir_camera_suavidade(valor: float) -> void:
	valor = clampf(valor, 0.7, 1.4) if is_finite(valor) else 1.0
	if is_equal_approx(valor, camera_suavidade):
		return
	camera_suavidade = valor
	salvar_agendado()
	opcoes_extras_mudou.emit()
	eventos.emitir(&"opcoes_extras_mudou", [])


## 456: teto termico da Automatica: 3 descidas de escala em 60s =
## aparelho esquentando; teto cai pra 0,90 por 90s (nao fica
## subindo/desendo cozinhando o A15) e depois libera sozinho.
func teto_termico() -> float:
	return _teto_termico


func _registrar_descida_auto() -> void:
	var agora: float = Time.get_ticks_msec() / 1000.0
	_descidas_auto_recentes.append(agora)
	_descidas_auto_recentes = _descidas_auto_recentes.filter(
		func(t: float) -> bool: return agora - t < 60.0)
	if _descidas_auto_recentes.size() >= 3:
		_teto_termico = 0.90
		_tempo_termico = 90.0
		_escala_auto = minf(_escala_auto, _teto_termico)


## 457: economia por ociosidade: menu/pausa parado ha X s cai pra
## 30fps; qualquer interacao (definir_ociosidade(0)) restaura.
## Quem alimenta e o menu (timer dele); aqui so a politica.
var _ocioso_s: float = 0.0
func definir_ociosidade(segundos: float) -> bool:
	_ocioso_s = maxf(segundos, 0.0)
	var quer: bool = _ocioso_s >= 20.0
	if quer == _economia_tela:
		return _economia_tela
	definir_economia_tela(quer, 30)
	return _economia_tela


## 458: exportar/importar opcoes como texto JSON (backup/troca de
## aparelho sem nuvem). Importar valida campo a campo como o load.
func exportar_opcoes() -> String:
	return JSON.stringify(_dados_para_salvar())


func importar_opcoes(texto: String) -> bool:
	var json := JSON.new()
	if json.parse(texto) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	_aplicar_dados(json.data)
	Engine.max_fps = mini(limite_fps, 30) if _economia_tela else limite_fps
	aplicar_volume()
	aplicar_qualidade()
	salvar()
	legenda_mudou.emit(legenda_tamanho, legenda_fundo)
	opcoes_extras_mudou.emit()
	return true


## 459: perfis de acessibilidade de um toque (nao apaga o resto):
## leitura = legenda grande+contraste+direcao; movimento = tremor
## reduzido+flash reduzido+camera suave; padrao = so desfaz os dois.
func aplicar_perfil_acessibilidade(perfil: String) -> bool:
	match perfil:
		"leitura":
			legenda_tamanho = 2
			legenda_fundo = true
			legenda_contraste = true
			legenda_direcao_som = true
		"movimento":
			reduzir_tremor = true
			reduzir_flash = true
			camera_suavidade = 1.3
		"padrao":
			legenda_tamanho = 1
			legenda_contraste = false
			legenda_direcao_som = false
			reduzir_tremor = false
			reduzir_flash = false
			camera_suavidade = 1.0
		_:
			return false
	salvar()
	legenda_mudou.emit(legenda_tamanho, legenda_fundo)
	tremor_mudou.emit(reduzir_tremor)
	opcoes_extras_mudou.emit()
	return true


## 460: estado completo das opcoes p/ QA/suporte (sem efeito).
func estado_opcoes() -> Dictionary:
	var d: Dictionary = _dados_para_salvar()
	d["nivel_efetivo"] = nivel_atual()
	d["escala_efetiva"] = escala_atual()
	d["teto_termico"] = _teto_termico
	d["economia_tela"] = _economia_tela
	d["viewport_aplicacoes"] = _viewport_aplicacoes
	d["volume_mudo"] = AudioServer.is_bus_mute(0)
	return d


## Salvar coalescido p/ sliders: arrastar sensibilidade/volume/
## brilho gerava uma escrita atomica+backup por passo do slider.
## Agenda 0,4 s apos a ultima chamada; fechar opcoes chama salvar()
## direto e garante. Fora da arvore, salva na hora.
func salvar_agendado() -> void:
	if not is_inside_tree():
		salvar()
		return
	if _timer_salvar == null:
		_timer_salvar = Timer.new()
		_timer_salvar.one_shot = true
		_timer_salvar.process_mode = Node.PROCESS_MODE_ALWAYS
		_timer_salvar.timeout.connect(salvar)
		add_child(_timer_salvar)
	_timer_salvar.start(0.4)


## Vibracao curta por evento de gameplay (pisada/impacto/grave), com
## cooldown proprio por tipo pra pisada nao virar vibracao continua e
## impacto repetido nao empilhar. Respeita a opcao `vibracao`.
## Retorna true se disparou. Integracao: player chama
## Config.vibrar_evento("pisada") no contato do pe e
## Config.vibrar_evento("impacto") em queda/golpe recebido.
const _VIBRACAO_EVENTO: Dictionary = {
	"pisada": [12, 180], "impacto": [45, 400], "grave": [70, 600]}
var _vibracao_ultima_ms: Dictionary = {}
var vibracoes_evento: int = 0  # disparos (QA/debug)


func vibrar_evento(tipo: String) -> bool:
	if not vibracao or not _VIBRACAO_EVENTO.has(tipo):
		return false
	var agora: int = Time.get_ticks_msec()
	var def: Array = _VIBRACAO_EVENTO[tipo]
	if agora - int(_vibracao_ultima_ms.get(tipo, -100000)) < int(def[1]):
		return false
	_vibracao_ultima_ms[tipo] = agora
	vibracoes_evento += 1
	Input.vibrate_handheld(int(def[0]))
	return true


## Economia de tela parada (pausa/menu sobre o mundo): teto de FPS
## menor enquanto nada se move de verdade — menos calor/bateria sem
## tocar em qualidade/escala. Desligar restaura os 60 de sempre.
## Integracao: gameplay/menu chamam ao abrir/fechar pausa e opcoes.
var _economia_tela: bool = false


func definir_economia_tela(ativa: bool, fps: int = 30) -> void:
	if ativa == _economia_tela and (not ativa
			or Engine.max_fps == clampi(fps, 15, 60)):
		return
	_economia_tela = ativa
	Engine.max_fps = mini(clampi(fps, 15, 60), limite_fps) if ativa else limite_fps


func economia_tela_ativa() -> bool:
	return _economia_tela


func aplicar_volume() -> void:
	# Taper continuo ate o silencio: sem o degrau de -40 -> -60 dB
	# que o limiar antigo fazia no fim do slider. 24h: zero e
	# MUDO de verdade (mute do bus), nao -60 dB vazando no fone
	# em quarto silencioso.
	if volume <= 0.001:
		AudioServer.set_bus_mute(0, true)
		AudioServer.set_bus_volume_db(0, -60.0)
		return
	AudioServer.set_bus_mute(0, false)
	var db: float = clampf(linear_to_db(volume), -60.0, 0.0)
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


## Entrar na Automática (vindo de manual) reinicia no meio seguro;
## permanecer nela entre cenas preserva escala/nível adaptados.
func _sincronizar_modo() -> void:
	if qualidade == 3 and _qualidade_anterior != 3:
		_nivel_auto = 1
		_escala_auto = 0.85
		_tempo_avaliacao = 0.0
		_soma_delta = 0.0
		_soma_delta2 = 0.0
		_amostras = 0
		_maior_delta_amostra = 0.0
		_avaliacoes_com_folga = 0
	_qualidade_anterior = qualidade


## Escala/modo/AA do viewport (compartilhado entre aplicar completo e
## ajuste fino de escala da Automática). Só render 3D: HUD/legenda
## (canvas) nunca é reduzido.
func _aplicar_viewport(escala: float) -> void:
	# 24h: mesma escala = no-op. aplicar_qualidade e chamado em
	# troca de cena/menu; reescrever scaling_3d_scale igual pode
	# realocar o buffer 3D a toa no meio da transicao.
	if is_equal_approx(escala, _viewport_escala_aplicada) \
			and is_equal_approx(get_tree().root.scaling_3d_scale,
				escala):
		return
	_viewport_escala_aplicada = escala
	_viewport_aplicacoes += 1
	var raiz: Viewport = get_tree().root
	raiz.scaling_3d_scale = escala
	# Mipmap bias acompanha a escala: upscale borra, bias negativo
	# moderado devolve detalhe de rua/parede sem cintilar (teto -0,35).
	raiz.texture_mipmap_bias = clampf(log(escala) / log(2.0) * 0.5, -0.35, 0.0)
	# FSR1 só na faixa onde compensa (ver cabeçalho); resto bilinear.
	if USAR_FSR and escala >= 0.7 and escala < 0.98:
		raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	else:
		raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	# Rede de segurança: escala muito baixa troca MSAA por FXAA.
	# Histerese 0,58/0,62: escala pairando em 0,60 nao alterna
	# MSAA<->FXAA (realoca buffers e muda a borda) a cada avaliacao.
	if escala < 0.58:
		_fxaa_ativo = true
	elif escala > 0.62:
		_fxaa_ativo = false
	if _fxaa_ativo:
		raiz.msaa_3d = Viewport.MSAA_DISABLED
		raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	else:
		raiz.msaa_3d = Viewport.MSAA_2X
		raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


func aplicar_qualidade() -> void:
	# _process so existe pra Automática: manual = zero custo/frame.
	# Quem troca qualidade chama aplicar_qualidade (menu/boot), que
	# religa/desliga aqui; _process tambem se desliga sozinho se a
	# qualidade mudar por fora sem passar por aqui.
	set_process(qualidade == 3)
	_sincronizar_modo()
	var nivel: int = _nivel_efetivo()
	var escala: float = escala_atual()
	var raiz: Viewport = get_tree().root
	_aplicar_viewport(escala)
	# Atlas de sombra em runtime (não exige reiniciar): Baixa/Média 1024
	# corta o passe de sombra pela metade em banda; Alta 2048.
	if _atlas_aplicado != SOMBRA_ATLAS[nivel]:
		_atlas_aplicado = SOMBRA_ATLAS[nivel]
		RenderingServer.directional_shadow_atlas_set_size(_atlas_aplicado, true)
	# Atlas posicional 1024 (o padrão mobile é 2048; só o spot do
	# farol usa, e só na Alta) — so quando muda, nao a cada aplicar.
	if _atlas_posicional_aplicado != 1024:
		_atlas_posicional_aplicado = 1024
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
			# Arredonda e mantem pelo menos 1: lote de 2 plantas
			# na Baixa nao some inteiro por truncamento.
			mmi.multimesh.visible_instance_count = clampi(
				int(round(float(total) * fracao)),
				1 if total > 0 else 0, total)
	for no: Node in get_tree().get_nodes_in_group("decor_distante"):
		var n3 := no as Node3D
		if n3 != null:
			n3.visible = nivel > 0
	_emitir_qualidade_se_mudou(nivel)


## Emite qualidade_mudou só se o nível efetivo mudou ou entrou ouvinte
## novo desde a última emissão (sincronização de cena nova, ex. menu
## voltando do gameplay). Recursos acima já foram reaplicados sempre;
## o que se evita é reauditoria/spam nos ouvintes (otimização/menu).
func _emitir_qualidade_se_mudou(nivel: int) -> void:
	var ouvintes: Array = []
	for conexao: Dictionary in qualidade_mudou.get_connections():
		ouvintes.append(conexao["callable"])
	var ouvinte_novo: bool = ouvintes.size() != _ouvintes_ultima_emissao.size()
	if not ouvinte_novo:
		for ouvinte: Variant in ouvintes:
			if not _ouvintes_ultima_emissao.has(ouvinte):
				ouvinte_novo = true
				break
	if nivel == _ultimo_nivel_emitido and not ouvinte_novo:
		return
	_ultimo_nivel_emitido = nivel
	_ouvintes_ultima_emissao = ouvintes
	qualidade_mudou.emit(nivel)
	eventos.emitir(&"qualidade_mudou", [nivel])


## Nível de recursos pra escala, com banda de histerese em relação ao
## nível atual: subir exige cruzar o limiar alto, descer exige cair
## abaixo do limiar baixo. Queda grande atravessa bandas de uma vez
## (Alta -> Baixa direto se a escala despencar).
func _nivel_da_escala(escala: float, nivel_referencia: int) -> int:
	if escala >= LIMIAR_SUBIR_ALTA:
		return 2
	if nivel_referencia >= 2 and escala >= LIMIAR_DESCER_ALTA:
		return 2
	if escala >= LIMIAR_SUBIR_MEDIA:
		return 1
	if nivel_referencia >= 1 and escala >= LIMIAR_DESCER_MEDIA:
		return 1
	return 0


func _process(delta: float) -> void:
	if qualidade != 3:
		_qualidade_anterior = qualidade
		set_process(false)
		return
	_sincronizar_modo()
	# Automática: avalia a cada 0,5s pelo delta real (Engine FPS é
	# suavizado demais pra reagir). Ignora os primeiros segundos de cena
	# (build/spawn) pra não despencar a escala por hitch de carregamento.
	# Delta desscalado: FPS é tempo de parede — com time_scale != 1 o
	# delta do _process vem multiplicado e derrubaria a escala à toa.
	# Delta quebrado (NaN/INF/negativo) é ignorado, não envenena a soma.
	if not is_finite(delta) or delta <= 0.0:
		return
	var delta_real: float = delta / maxf(Engine.time_scale, 0.001)
	if delta_real > DELTA_MAX_AMOSTRA:
		# Hitch de carregamento/build, não custo de render: reseta a
		# janela em vez de despencar a escala por um frame só.
		_soma_delta = 0.0
		_soma_delta2 = 0.0
		_amostras = 0
		_maior_delta_amostra = 0.0
		_avaliacoes_com_folga = 0
		return
	# Teto no aquecimento: somar delta pequeno num float gigante por
	# horas perde precisão à toa; passado o aquecimento, tanto faz.
	_tempo_avaliacao = minf(_tempo_avaliacao + delta_real, AQUECIMENTO_AUTO + 1.0)
	if _tempo_avaliacao < AQUECIMENTO_AUTO:
		return
	_soma_delta += delta_real
	_soma_delta2 += delta_real * delta_real
	_amostras += 1
	_maior_delta_amostra = maxf(_maior_delta_amostra, delta_real)
	if _soma_delta < INTERVALO_AVALIACAO_AUTO:
		return
	# Pior amostra fora da média: um frame travado de 200ms no meio de
	# 60fps não é queda sustentada. Queda sustentada quase não muda
	# (tirar 1 de N amostras iguais mantém o FPS médio).
	var fps_medio: float
	if _amostras >= 3:
		fps_medio = float(_amostras - 1) \
			/ maxf(_soma_delta - _maior_delta_amostra, 0.001)
	else:
		fps_medio = float(_amostras) / maxf(_soma_delta, 0.001)
	var _soma_delta_janela: float = _soma_delta
	var _soma_delta2_janela: float = _soma_delta2
	var _amostras_janela: int = _amostras
	_soma_delta = 0.0
	_soma_delta2 = 0.0
	_amostras = 0
	_maior_delta_amostra = 0.0
	var escala_antes: float = _escala_auto
	# Jank: media boa com variancia alta = engasgos visiveis (frame
	# de 8ms + frame de 25ms). Coeficiente de variacao > 0,55 desce
	# um passo curto mesmo com FPS medio no alvo.
	var media_delta: float = _soma_delta_janela / maxf(float(_amostras_janela), 1.0)
	var var_delta: float = maxf(_soma_delta2_janela / maxf(float(_amostras_janela), 1.0) - media_delta * media_delta, 0.0)
	var cv: float = sqrt(var_delta) / maxf(media_delta, 0.0001)
	var alvo_fps: float = float(limite_fps)
	# 24h: limite de 30 fps e escolha de bateria/calor — a
	# Automatica nao pode gastar a folga subindo pra Alta com
	# escala 1,0 (sombra 70 m + glow + particula cheia a 30 fps
	# esquenta igual). Teto: escala 0,92, recursos ate Media.
	var escala_max_auto: float = 0.92 if limite_fps <= 30 \
		else ESCALA_MAX_AUTO
	if fps_medio < alvo_fps - 4.0 or (cv > 0.55 and fps_medio < alvo_fps + 2.0):
		var queda: float = clampf((alvo_fps - fps_medio) / alvo_fps, 0.03, 0.2)
		if cv > 0.55 and fps_medio >= alvo_fps - 4.0:
			queda = 0.03
		# Quantiza em 0,01: passo arbitrario realocava o buffer 3D
		# por diferenca invisivel; grade de 1% e o menor util.
		_escala_auto = snappedf(clampf(_escala_auto - queda, ESCALA_MIN_AUTO, escala_max_auto), 0.01)
		_avaliacoes_com_folga = 0
	elif fps_medio > alvo_fps - 1.5 and cv <= 0.55:
		# No teto do vsync não dá pra saber a folga: sobe devagar, só com
		# folga sustentada (4 avaliações = 2s), passo pequeno.
		_avaliacoes_com_folga += 1
		if _avaliacoes_com_folga >= AVALIACOES_PARA_SUBIR:
			_escala_auto = snappedf(clampf(_escala_auto + PASSO_SUBIR_AUTO,
				ESCALA_MIN_AUTO, escala_max_auto), 0.01)
			_avaliacoes_com_folga = 0
	else:
		_avaliacoes_com_folga = 0
	if _escala_auto < escala_antes - 0.005:
		_registrar_descida_auto()
	if _tempo_termico > 0.0:
		_tempo_termico -= INTERVALO_AVALIACAO_AUTO
		if _tempo_termico <= 0.0:
			_teto_termico = 1.0
			_descidas_auto_recentes.clear()
	_escala_auto = minf(_escala_auto, _teto_termico)
	if absf(_escala_auto - escala_antes) < 0.005:
		return
	var nivel_novo: int = _nivel_da_escala(_escala_auto, _nivel_auto)
	if limite_fps <= 30:
		nivel_novo = mini(nivel_novo, 1)
	if nivel_novo != _nivel_auto:
		_nivel_auto = nivel_novo
		aplicar_qualidade()  # recursos + escala + sinal pros ouvintes
	else:
		# Só escala: aplica direto sem reemitir qualidade_mudou (evita
		# reauditoria de cena a cada ajuste fino).
		_aplicar_viewport(_escala_auto)
