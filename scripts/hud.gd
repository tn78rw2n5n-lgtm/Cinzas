extends CanvasLayer
## HUD discreta e cinematográfica: objetivo (canto, com fundo), legenda de
## diálogo com nome de quem fala destacado, letterbox animado, fade/flash,
## botão de interagir/pular contextual, pausa, analógico virtual e painel
## de mensagens estilo WhatsApp. Sem setas gigantes nem marcadores
## brilhantes — o cenário guia.
##
## API usada pelo gameplay (inalterada):
##   definir_objetivo(texto), mostrar_legenda(texto) — "" esmaece a
##   legenda pra fora (fade ~0,15s) antes da próxima entrar; repetir
##   o mesmo texto não reinicia o fade,
##   mostrar_interagir(texto), definir_letterbox(ligado),
##   definir_fade(alfa), definir_flash(alfa)
##   sinais: interagir_pressionado, pausa_pressionado
##
## Legendas especiais reconhecidas em mostrar_legenda (sem mudar o texto
## nem o gameplay): "NOME · WhatsApp\nmensagem" (formato atual do
## prólogo), "NOME · digitando…\nmensagem" e "[WhatsApp] NOME: mensagem"
## abrem o painel e empilham a bolha (MARLEY = bolha minha, à direita);
## "[notificação] NOME: mensagem" vira banner de notificação no topo.
## A próxima legenda comum fecha o painel.
##
## API nova (opcional, pro gameplay chamar direto):
##   mostrar_whatsapp(nome_contato, mensagens := [], duracao := 0.0)
##     mensagens: Array de String "NOME: texto" ou Dictionary
##     {remetente: String, texto: String, minha: bool}.
##     duracao > 0 fecha sozinho depois desse tempo (s); 0 = manual.
##   adicionar_mensagem_whatsapp(remetente, texto, minha := false)
##   fechar_whatsapp() / whatsapp_aberto() -> bool
##   mostrar_notificacao(nome, texto, duracao := 4.0)
##   mostrar_aviso(texto, duracao := 3.2, sucesso := true)  # toast
##     genérico do sistema (ex.: checkpoint salvo/recusado) — sem a
##     marca do WhatsApp da notificação. Some sozinho; chamado com o
##     jogo pausado, aparece na hora e só expira depois de despausar.
##   animar_fade(alfa_alvo, duracao := 0.6) / animar_flash(duracao := 0.5)
##     (definir_fade/definir_flash continuam imediatos e vencem o tween)
##
## Sistemas (Frente K) — saúde/ferimento, contaminação, arma/munição e
## interação, discretos e SÓ por sinais (sem polling, sem alocação por
## frame; texto/barra só mudam quando o valor em balde muda):
##   ligar_sistemas(estado_jogador)  # conecta saude/radiacao/inventario
##     do sistemas/estado_jogador.gd e sincroniza uma vez; depois é
##     tudo evento (dano/cura/faixa/arma/disparo/recarga/item/máscara)
##   definir_saude(fracao 0..1, nivel)      # inteiro|machucado|grave|critico
##   definir_contaminacao(fracao 0..1, faixa)  # limpo|exposto|contaminado|critico
##   definir_arma(nome, no_pente, reserva)  # "" esconde; faca sem munição
##   definir_interacao(texto, combate := false)  # botão + cor de combate
## O painel de status some sozinho quando está tudo limpo e sem arma,
## e some no letterbox (cutscene) como o objetivo. A regeneração lenta
## da saúde não emite sinal (sistemas/saude.gd) — a barra acompanha no
## próximo evento (dano/cura/mudança de ferimento), nunca por frame.
##
## Acessibilidade (Frente AC):
##   aplicar_opcoes_legenda(tamanho 0..2, fundo)  # fonte/fundo na
##     hora, sem reiniciar; repetido é no-op. No montar() a HUD lê
##     Config.legenda_* (dinâmico) e ouve Config.legenda_mudou.
##   criar_painel_acessibilidade(incluir_dificuldade := true,
##     incluir_legenda := true, dificuldade_runtime := false)
##     -> VBoxContainer pronto pra pausa do gameplay ou Opções do
##     menu (seletores grandes pro dedo, foco/pressionado claros).
##     Trocar persiste via Config.definir_* e emite os sinais
##     dificuldade_mudou/opcoes_legenda_mudou/vibracao_mudou.
##     dificuldade_runtime só muda o texto honesto da nota: false =
##     "vale no próximo checkpoint", true = "vale já" (só passar
##     true com a linha de runtime do gameplay ligada — ver
##     docs/menu-hud.md). Vibração curta só em transição grave.
##
## Sobrevivência legível (Frente BT) — painel reutilizável pra pausa:
##   criar_painel_sobrevivencia() -> VBoxContainer
##     Barras finas de saúde/fome/sede/contaminação (número + cor) e
##     grade 2×3 de cartões grandes (ícone textual, nome, contagem,
##     efeito/tempo e motivo visível quando desabilitado). Toque
##     emite sobrevivencia_pressionado(id) com os ids que o gameplay
##     já usa: kit_medico/comida/agua/bandagem/fabricar_bandagem/
##     fabricar_kit. A HUD não decide nada: quem usa/fabrica é o
##     gameplay, que devolve o estado em atualizar_painel_sobrevivencia.
##   atualizar_painel_sobrevivencia(dados: Dictionary)
##     Chaves opcionais: saude/fome/sede/contaminacao (0..100),
##     itens {id: {quantidade, disponivel, motivo}}, aviso (String).
##     Chamar ao abrir a pausa e depois de cada uso/fabricação;
##     repetido com o mesmo estado é no-op (valores em balde inteiro).
##   motivo_falta(falta) -> String  # estático: {pano: 1} vira
##     "Falta pano ×1" (formato do falta de inventario.receitas()).

## Separação apresentação/estado: a HUD só LÊ o que o gameplay manda
## (texto/objetivo/letterbox/fade) e emite sinais de toque; quem decide
## gameplay é o gameplay/diretor (inclusive os intervalos entre falas:
## aqui a legenda só entra/sai com fade quando mandam). A única escrita
## pra fora é direcao_analogico no Marley (é o controle, não decisão).
## Chamadas repetidas com o mesmo valor são no-op (o gameplay chama
## mostrar_interagir/definir_fade por frame) e o _process dorme
## quando nada está animando.
##
## Ciclo de vida (Frente BA): a HUD nasce dormindo (sem _process/
## _unhandled_input antes do montar()), montar() repetido é no-op e
## sair da árvore cancela rolagem do WhatsApp, tweens e timers de
## fechar sozinho, desconecta viewport/Config/sistemas e zera o
## analógico — trocar de cena com o WhatsApp aberto não retoma
## função em objeto liberado nem vaza referência morta. Voltar pra
## árvore religa tudo e ressincroniza. API antes do montar() não
## quebra: objetivo/fade/flash/letterbox guardam o valor e o
## montar() aplica; legenda/WhatsApp/notificação/interação são
## ignorados até montar (o gameplay monta logo após o add_child).

signal interagir_pressionado
signal pausa_pressionado
## Acessibilidade (Frente AC): emitidos pelo painel de opções
## (criar_painel_acessibilidade) ao trocar dificuldade/legenda/
## vibração. Com o autoload Config presente a HUD também persiste
## via Config.definir_* (leitura dinâmica, sem referenciar o
## autoload — hud.gd continua carregando em harness --script).
signal dificuldade_mudou(nivel: int)
signal opcoes_legenda_mudou(tamanho: int, fundo: bool)
signal vibracao_mudou(ligada: bool)
signal tremor_mudou(reduzido: bool)
## Sobrevivência (Frente BT): toque num cartão do painel da pausa.
## O id é o mesmo que o gameplay já usa nos botões próprios dele.
signal sobrevivencia_pressionado(id: String)
## Micro-cutscene de inspecao: girar/devolver (pular = devolver).
signal inspecao_girar
signal inspecao_girar_esquerda
signal inspecao_devolver

## Fonte da legenda por tamanho (0 Pequena, 1 Normal, 2 Grande).
## Normal = 29 de sempre; Grande cabe em 1280×720 sem cobrir o
## botão de interação (ele sobe acima da legenda — testado).
const FONTES_LEGENDA: Array[int] = [24, 29, 35]
const NOMES_DIFICULDADE: Array[String] = ["Fácil", "Normal", "Difícil"]
const NOMES_LEGENDA: Array[String] = ["Pequena", "Normal", "Grande"]

## Sobrevivência (Frente BT): cartões da pausa na ordem de leitura
## (curar, comer/beber, fabricar). Ícone é glifo textual simples em
## chip colorido — sem emoji, sem textura nova. Efeito/tempo são os
## tempos graduais que o gameplay já anuncia nos avisos dele.
const CARTOES_SOBREVIVENCIA: Array[Dictionary] = [
	{"id": "kit_medico", "nome": "Kit médico", "icone": "✚",
		"efeito": "Cura e limpa · 12s", "cor": Color(0.72, 0.3, 0.24)},
	{"id": "bandagem", "nome": "Bandagem", "icone": "▬",
		"efeito": "Estanca o sangue", "cor": Color(0.78, 0.62, 0.42)},
	{"id": "comida", "nome": "Comer", "icone": "●",
		"efeito": "Mata a fome · 45s", "cor": Color(0.8, 0.52, 0.22)},
	{"id": "agua", "nome": "Beber água", "icone": "≈",
		"efeito": "Hidrata · 20s", "cor": Color(0.3, 0.55, 0.78)},
	{"id": "fabricar_bandagem", "nome": "Fazer bandagem",
		"icone": "▬+", "efeito": "Pano + álcool → 2",
		"cor": Color(0.55, 0.5, 0.38)},
	{"id": "fabricar_kit", "nome": "Fazer kit", "icone": "✚+",
		"efeito": "Completa com álcool", "cor": Color(0.6, 0.42, 0.36)},
]
## Nome bonito de item pra motivo de falta (ids do inventário).
const NOMES_ITENS: Dictionary = {
	"kit_medico": "kit médico", "comida": "comida", "agua": "água",
	"bandagem": "bandagem", "pano": "pano", "alcool": "álcool",
	"kit_incompleto": "kit incompleto", "mascara": "máscara",
}
## Barras do painel: chave em dados -> rótulo/cor. Saúde/fome/sede
## cheias são boas; contaminação cheia é ruim (cor inverte).
const BARRAS_SOBREVIVENCIA: Array[Dictionary] = [
	{"chave": "saude", "nome": "Saúde", "cor": Color(0.8, 0.52, 0.28)},
	{"chave": "fome", "nome": "Fome", "cor": Color(0.85, 0.6, 0.25)},
	{"chave": "sede", "nome": "Sede", "cor": Color(0.35, 0.62, 0.85)},
	{"chave": "contaminacao", "nome": "Contaminação",
		"cor": Color(0.62, 0.78, 0.38)},
]

var marley: CharacterBody3D

const CORES_FALA: Dictionary = {
	"MARLEY": "#ffd98a", "AMARIC": "#ffb37a", "MARQUISE": "#f2a7c3",
	"JOSIAS": "#a8d8a8", "DONA MARTA": "#d8b8f0", "KAICK": "#8ad8ff",
	"KAIQUE": "#8ad8ff", "MARTA": "#d8b8f0", "VIZINHA": "#d8b8f0",
	"DESCONHECIDO": "#8ad8ff", "JORNALISTA": "#b8c8d8",
	"JORNALISTA 2": "#a8b8c8",
}

var _objetivo_painel: PanelContainer
var _objetivo: RichTextLabel
var _objetivo_texto: String = ""
var _objetivo_alfa: float = 0.0
var _legenda_painel: PanelContainer
var _legenda: RichTextLabel
var _legenda_alfa: float = 0.0
# Fade da legenda: mostrar_legenda("") só baixa o alvo — o painel
# esmaece rápido e some ANTES da próxima fala entrar (o intervalo
# entre falas é do diretor/fila; aqui é só a saída/entrada suave).
var _legenda_alvo: float = 0.0
var _legenda_texto: String = ""
var _legenda_largura_texto: float = -1.0  # medida da fala atual (cache)
var _botao_interagir: Button
var _interagir_alfa: float = 0.0
var _pausa: Button
var _analogico: Control
var _barra_cima: ColorRect
var _barra_baixo: ColorRect
var _letterbox_t: float = 0.0
var _letterbox_alvo: float = 0.0
var _fade: ColorRect
var _flash: ColorRect
var _toque_id: int = -1
var _origem: Vector2 = Vector2.ZERO
var _atual: Vector2 = Vector2.ZERO
var _regex_fala: RegEx
# WhatsApp / notificação.
var _whats_painel: PanelContainer
var _whats_nome: Label
var _whats_status: Label
var _whats_avatar: Label
var _whats_lista: VBoxContainer
var _whats_rolagem: ScrollContainer
var _whats_t: float = 0.0
var _whats_alvo: float = 0.0
var _whats_fechar_em: float = -1.0
var _ultima_msg_whats: String = ""
var _notif_painel: PanelContainer
var _notif_nome: Label
var _notif_texto: Label
var _notif_t: float = 0.0
var _notif_alvo: float = 0.0
var _notif_fechar_em: float = -1.0
# Aviso genérico (toast de sistema, Frente U).
var _aviso_painel: PanelContainer
var _aviso_texto_rotulo: Label
var _aviso_t: float = 0.0
var _aviso_alvo: float = 0.0
var _aviso_fechar_em: float = -1.0
var _aviso_texto: String = ""
var _tween_fade: Tween
var _tween_flash: Tween
var _interagir_texto: String = ""
var _alfa_escrito: Dictionary = {}
var _cor_escrita: Dictionary = {}
var escritas_hud: int = 0


## Alfa so escreve quando muda >0,4% (ou assenta em 0/1):
## modulate identico por frame sujava o canvas a 60Hz mesmo
## com a HUD assentada (onda 6).
func _escrever_alfa(no: CanvasItem, alfa: float) -> void:
	if no == null:
		return
	var id_no: int = no.get_instance_id()
	var anterior: float = float(_alfa_escrito.get(id_no, -1.0))
	if absf(alfa - anterior) <= 0.004 \
			and alfa > 0.001 and alfa < 0.999:
		return
	# Onda 32: alfa assentado exato (0/1) nao paga
	# is_equal_approx a cada escrita.
	if alfa == anterior:
		escritas_evitadas32 += 1
		return
	if is_equal_approx(alfa, anterior):
		return
	_alfa_escrito[id_no] = alfa
	escritas_hud += 1
	no.modulate.a = alfa


func _escrever_cor(no: CanvasItem, cor: Color) -> void:
	if no == null:
		return
	var id_no: int = no.get_instance_id()
	var anterior: Color = _cor_escrita.get(id_no,
		Color(-1, -1, -1, -1))
	# Onda 32: cor assentada exata idem, sem os 4 absf.
	if cor == anterior:
		escritas_evitadas32 += 1
		return
	if absf(cor.r - anterior.r) <= 0.004 \
			and absf(cor.g - anterior.g) <= 0.004 \
			and absf(cor.b - anterior.b) <= 0.004 \
			and absf(cor.a - anterior.a) <= 0.004:
		return
	_cor_escrita[id_no] = cor
	escritas_hud += 1
	no.modulate = cor
var _interagir_combate: bool = false
var _estilo_interagir_normal: StyleBoxFlat
var _estilo_interagir_combate: StyleBoxFlat
# Status dos sistemas (Frente K): nós criados uma vez em montar(),
# atualizados só por sinal/chamada — nada é lido por frame.
var _status_painel: PanelContainer
var _status_alfa: float = 0.0
var _status_pulso: float = 0.0  # brilho breve ao tomar dano/sem munição
var _linha_ferimento: Label
var _barra_saude_fundo: ColorRect
var _barra_saude: ColorRect
var _linha_contam: Label
var _barra_contam_fundo: ColorRect
var _barra_contam: ColorRect
var _linha_arma: Label
var _saude_pct: int = 100
var _ferimento: String = "inteiro"
var _contam_pct: int = 0
var _contam_faixa: String = "limpo"
var _mascara: bool = false
var _arma: String = ""
var _arma_pente: int = 0
var _arma_reserva: int = 0
var _arma_estado: String = ""  # "" | "recarregando" | "sem_municao"
# Referências dos sistemas ligados (lidas só dentro dos handlers).
var _sis_saude: RefCounted
var _sis_radiacao: RefCounted
var _sis_inventario: RefCounted
# Acessibilidade (Frente AC): estado espelhado do Config (ou padrão
# sem Config); aplicado na legenda na hora, sem reiniciar.
var _legenda_tamanho: int = 1
var _legenda_fundo: bool = true
var _estilo_legenda_aplicado: bool = false
var _dificuldade_atual: int = 1
var _vibracao_ligada: bool = true
var _tremor_reduzido: bool = false
# Cor do nome de quem fala na legenda atual (contraste adaptativo).
var _legenda_cor_nome: Color = Color(1.0, 0.91, 0.69)
var _legenda_alfa_fundo: float = 0.62
var _vibracoes: int = 0  # disparos (leitura pra teste/debug)
# Painéis de opções já criados (pra sincronizar seleção entre eles);
# só tocado em evento de troca, nunca por frame.
var _seletores: Array[Dictionary] = []
var _estilo_opcao_normal: StyleBoxFlat
var _estilo_opcao_hover: StyleBoxFlat
var _estilo_opcao_pressionado: StyleBoxFlat
var _estilo_opcao_foco: StyleBoxFlat
var _largura_objetivo: float = -1.0  # cache: medir fonte é caro e o texto muda pouco
var _altura_objetivo: float = 0.0
var _largura_objetivo_medida: float = -1.0
var _ultimo_vetor: Vector2 = Vector2.ZERO
var _fade_alfa: float = 0.0
var _flash_alfa: float = 0.0
# Ciclo de vida (Frente BA): montada uma vez só; geração da rolagem
# invalida pedido pendente ao fechar/sair da árvore/nova mensagem;
# referências ligadas guardadas pra desconectar ao sair (sem
# depender de get_viewport()/get_tree() já fora da árvore).
var _montada: bool = false
var _rolagem_whats_geracao: int = 0
var _viewport_ligado: Viewport
var _config_ligado: Node
var _estilo_aviso_sucesso: StyleBoxFlat
var _estilo_aviso_erro: StyleBoxFlat
var _aviso_sucesso: bool = true
var _fila_notif: Array[Dictionary] = []
var _examinar: Label
var _examinar_texto: String = ""
var _examinar_alfa: float = 0.0
var _legenda_contraste: bool = false
var _hud_escala_idx: int = 1
var _interagir_ultimo_ms: int = -10000
var interagir_emitidos: int = 0
var _saude_exibida: float = 100.0
var _contam_exibida: float = 0.0
const ESCALAS_HUD: Array[float] = [0.9, 1.0, 1.15]
const MAX_BOLHAS_WHATS: int = 30
var _insp_painel: HBoxContainer
var _insp_botoes_girar: Array[Button] = []
var _insp_rotulo: Label
var _insp_texto: String = ""
var _insp_pode_girar_visto: bool = true  # perf onda 8
var _insp_alfa: float = 0.0
# Sobrevivência (Frente BT): painéis criados (sincronizados juntos,
# podados quando liberados) e último estado normalizado aplicado —
# atualizar repetido com o mesmo estado não toca em nó nenhum.
var _paineis_sobrevivencia: Array[Dictionary] = []
var _sobrevivencia_estado: Dictionary = {}
var _estilo_cartao_normal: StyleBoxFlat
var _estilo_cartao_hover: StyleBoxFlat
var _estilo_cartao_pressionado: StyleBoxFlat
var _estilo_cartao_foco: StyleBoxFlat
var _estilo_cartao_desabilitado: StyleBoxFlat
# Onda 500 (438-450)
var _objetivo_pulso: float = 0.0
var _direcao_rotulo: Label
var _direcao_fala: float = 0.0
var _direcao_ligada: bool = false
var _som_rotulo: Label
var _som_texto: String = ""
var _som_restante: float = 0.0
var _progresso_interagir: ProgressBar
var _progresso_fracao: float = -1.0
var _analogico_canhoto: bool = false
var _hud_opacidade: float = 1.0
var _whats_digitando: bool = false
var _whats_digitando_t: float = 0.0
var _whats_digitando_pontos: int = 0  # onda 5: anti-relayout
var _examinar_dist_m: float = -1.0
var _daltonismo: bool = false
var _modo_foco: bool = false


func _init() -> void:
	# Dorme até montar(): _process/_unhandled_input tocando nós que
	# ainda não existem era SCRIPT ERROR se a HUD entrasse na
	# árvore um frame antes do montar().
	set_process(false)
	set_process_unhandled_input(false)


func _notification(que: int) -> void:
	# App perde foco (ligacao, troca de app): o soltar do dedo nunca
	# chega e o Marley andava sozinho ao voltar. Solta o analogico.
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_soltar_analogico()


func _soltar_analogico() -> void:
	if _toque_id == -1:
		return
	_toque_id = -1
	_ultimo_vetor = Vector2.ZERO
	if is_instance_valid(marley):
		marley.set("direcao_analogico", Vector2.ZERO)
	if _analogico != null:
		_analogico.queue_redraw()


## Vetor do analogico: zona morta radial 12% (dedo parado nao anda)
## + curva 1,35 (precisao devagar, fundo continua 1,0 = correr pela
## regra de segurar 1,25s do player, intacta). Pura p/ QA.
static func vetor_analogico(bruto: Vector2) -> Vector2:
	var mag: float = bruto.length()
	if mag < 0.12:
		return Vector2.ZERO
	var t: float = clampf((mag - 0.12) / 0.88, 0.0, 1.0)
	return bruto.normalized() * pow(t, 1.35)


## Margens (esq, topo, dir, baixo) da safe area do aparelho
## convertidas pro canvas: notch/Dynamic Island nao cobre pausa,
## objetivo nem legenda no iPhone 13 horizontal. Pura p/ QA.
static func margens_de_safe_area(safe: Rect2, tam: Vector2,
		janela: Vector2) -> Vector4:
	if janela.x <= 0.0 or janela.y <= 0.0 or safe.size.x <= 0.0:
		return Vector4.ZERO
	var kx: float = tam.x / janela.x
	var ky: float = tam.y / janela.y
	return Vector4(maxf(safe.position.x * kx, 0.0),
		maxf(safe.position.y * ky, 0.0),
		maxf((janela.x - safe.end.x) * kx, 0.0),
		maxf((janela.y - safe.end.y) * ky, 0.0))


# Onda 19: safe area só muda com rotação/resize — cache
# pela chave (viewport + janela); _posicionar durante o
# letterbox chamava DisplayServer 2x por frame.
var _margens_cache: Vector4 = Vector4.ZERO
var _margens_chave: Vector4 = Vector4(-1, -1, -1, -1)
var margens_evitadas19: int = 0
# Onda 20: visible=false assentado nao reescreve por frame.
var escritas_evitadas20: int = 0
# Onda 21: cor assentada (objetivo/status) nao aloca.
var escritas_evitadas21: int = 0
# Onda 22: examinar/legenda/interagir apagados assentados
# nao consultam o cache de alfa por frame.
var escritas_evitadas22: int = 0
var escritas_evitadas23: int = 0
var escritas_evitadas24: int = 0
var escritas_evitadas25: int = 0
var escritas_evitadas26: int = 0
var escritas_evitadas27: int = 0
var escritas_evitadas28: int = 0
var escritas_evitadas29: int = 0
var escritas_evitadas30: int = 0
var escritas_evitadas31: int = 0
var escritas_evitadas32: int = 0
var escritas_evitadas33: int = 0
var escritas_evitadas34: int = 0
var escritas_evitadas35: int = 0
var _som_direcao_bucket: int = 0
# Onda 27: largura das barras por valor exibido exato
# — barra assentada nao paga multiplicacao/divisao e
# absf por frame com o fundo visivel.
var _larg_saude_exibida: float = -1.0
var _larg_saude_cache: float = 0.0
var _larg_contam_exibida: float = -1.0
var _larg_contam_cache: float = 0.0
# Onda 28: largura ja aplicada na barra — assentada nao
# paga absf(size.x - largura) por frame com fundo visivel.
var _larg_saude_aplicada: float = -1.0
var _larg_contam_aplicada: float = -1.0


func _margens() -> Vector4:
	var tam_vp: Vector2 = get_viewport().get_visible_rect().size
	var tam_janela := Vector2(DisplayServer.window_get_size())
	var chave := Vector4(tam_vp.x, tam_vp.y,
		tam_janela.x, tam_janela.y)
	if chave == _margens_chave:
		margens_evitadas19 += 1
		return _margens_cache
	_margens_chave = chave
	_margens_cache = margens_de_safe_area(
		Rect2(DisplayServer.get_display_safe_area()),
		tam_vp, tam_janela)
	return _margens_cache


func _enter_tree() -> void:
	if not _montada:
		return  # add_child antes do montar(): montar() liga tudo
	_ligar_viewport()
	_ligar_config()
	_conectar_sistemas()
	_sincronizar_sistemas()
	_acordar()  # retoma animação assentada pela metade; dorme se não há


func _exit_tree() -> void:
	# Troca de cena/saída com WhatsApp aberto: nada pendente pode
	# retomar depois — rolagem invalidada, timers cancelados,
	# tweens mortos assentando no estado final, conexões externas
	# desfeitas e analógico zerado (o soltar do dedo nunca chega).
	_rolagem_whats_geracao += 1
	_whats_fechar_em = -1.0
	_notif_fechar_em = -1.0
	_aviso_fechar_em = -1.0
	_cancelar_tweens()
	if _toque_id != -1:
		_toque_id = -1
		_ultimo_vetor = Vector2.ZERO
		if is_instance_valid(marley):
			marley.set("direcao_analogico", Vector2.ZERO)
	_desligar_viewport()
	_desligar_config()
	_desconectar_sistemas()
	set_process(false)


## Mata os tweens de fade/flash assentando a cor no alvo guardado:
## sair e voltar pra árvore não deixa véu preso no meio do caminho
## nem tween vivo apontando pra nó fora da cena.
func _cancelar_tweens() -> void:
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	_tween_fade = null
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	_tween_flash = null
	if _fade != null:
		_fade.color = Color(0, 0, 0, _fade_alfa)
	if _flash != null:
		_flash.color = Color(1.0, 0.98, 0.92, _flash_alfa)


func _estilo(fundo: Color, raio: int = 12, borda: Color = Color(0, 0, 0, 0), largura_borda: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.set_corner_radius_all(raio)
	if largura_borda > 0:
		s.set_border_width_all(largura_borda)
		s.border_color = borda
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	return s


func montar() -> void:
	if _montada:
		return  # repetido não duplica painéis nem conexões
	_regex_fala = RegEx.new()
	_regex_fala.compile("(?s)^([A-ZÁÉÍÓÚÂÊÔÃÕÇ][A-ZÁÉÍÓÚÂÊÔÃÕÇ0-9 ]{1,23}(?:\\([^)]*\\))?):\\s+(.*)$")
	# Objetivo discreto com fundo (legível sobre céu claro e rua clara).
	_objetivo_painel = PanelContainer.new()
	_objetivo_painel.add_theme_stylebox_override("panel", _estilo(Color(0.02, 0.02, 0.03, 0.48), 10, Color(1, 0.85, 0.55, 0.35), 1))
	_objetivo_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo_painel.modulate.a = 0.0
	add_child(_objetivo_painel)
	# RichTextLabel fit_content (como a legenda): o Label comum com
	# autowrap reporta altura mínima gigante (largura da maior
	# palavra) e o painel nascia esticado até o próximo relayout.
	_objetivo = RichTextLabel.new()
	_objetivo.bbcode_enabled = false
	_objetivo.fit_content = true
	_objetivo.scroll_active = false
	_objetivo.add_theme_font_size_override("normal_font_size", 24)
	_objetivo.add_theme_color_override("default_color", Color(0.95, 0.93, 0.88))
	_objetivo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_objetivo.add_theme_constant_override("shadow_offset_x", 2)
	_objetivo.add_theme_constant_override("shadow_offset_y", 2)
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo.text = _objetivo_texto  # objetivo definido antes do montar()
	_objetivo_painel.add_child(_objetivo)
	# Legenda cinematográfica: painel arredondado + nome colorido.
	_legenda_painel = PanelContainer.new()
	_legenda_painel.add_theme_stylebox_override("panel", _estilo(Color(0.0, 0.0, 0.0, 0.62), 14, Color(1, 1, 1, 0.14), 1))
	_legenda_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda_painel.visible = false
	add_child(_legenda_painel)
	_legenda = RichTextLabel.new()
	_legenda.bbcode_enabled = true
	_legenda.fit_content = true
	_legenda.scroll_active = false
	_legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legenda.add_theme_color_override("default_color", Color(0.97, 0.95, 0.91))
	_legenda.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_legenda.add_theme_constant_override("shadow_offset_x", 2)
	_legenda.add_theme_constant_override("shadow_offset_y", 2)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda_painel.add_child(_legenda)
	_aplicar_estilo_legenda()
	_montar_whatsapp()
	_montar_notificacao()
	_montar_aviso()
	# Botão interagir/pular: grande pro dedo, contraste alto.
	_botao_interagir = Button.new()
	_botao_interagir.text = "Interagir"
	_botao_interagir.custom_minimum_size = Vector2(248, 88)
	_botao_interagir.add_theme_font_size_override("font_size", 28)
	_botao_interagir.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	_estilo_interagir_normal = _estilo(Color(0.05, 0.05, 0.06, 0.78), 16, Color(1.0, 0.8, 0.45, 0.85), 2)
	_estilo_interagir_combate = _estilo(Color(0.10, 0.04, 0.03, 0.85), 16, Color(1.0, 0.45, 0.32, 0.95), 2)
	_botao_interagir.add_theme_stylebox_override("normal", _estilo_interagir_normal)
	_botao_interagir.add_theme_stylebox_override("hover", _estilo(Color(0.12, 0.1, 0.07, 0.88), 16, Color(1.0, 0.85, 0.55, 1.0), 2))
	_botao_interagir.add_theme_stylebox_override("pressed", _estilo(Color(0.35, 0.24, 0.1, 0.92), 16, Color(1.0, 0.9, 0.65, 1.0), 2))
	# Foco visível (controle/teclado e leitura do estado): borda clara
	# grossa, distinta do normal e do pressionado.
	_botao_interagir.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), 16, Color(1.0, 0.95, 0.8, 0.95), 3))
	_botao_interagir.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.9))
	_botao_interagir.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.82))
	_botao_interagir.visible = false
	_botao_interagir.pressed.connect(_ao_interagir)
	add_child(_botao_interagir)
	_pausa = Button.new()
	_pausa.text = "❚❚"
	# 84×72 no canvas 1280×720 ≈ 55×47pt no iPhone 13 horizontal:
	# acima do mínimo confortável de toque, sem virar marcador.
	_pausa.custom_minimum_size = Vector2(84, 72)
	_pausa.add_theme_font_size_override("font_size", 25)
	_pausa.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_pausa.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.9))
	_pausa.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.82))
	_pausa.add_theme_stylebox_override("normal", _estilo(Color(0.03, 0.03, 0.04, 0.55), 12, Color(1, 1, 1, 0.25), 1))
	_pausa.add_theme_stylebox_override("hover", _estilo(Color(0.1, 0.09, 0.07, 0.75), 12, Color(1.0, 0.85, 0.55, 0.7), 1))
	_pausa.add_theme_stylebox_override("pressed", _estilo(Color(0.2, 0.16, 0.1, 0.85), 12, Color(1.0, 0.85, 0.55, 0.9), 1))
	_pausa.add_theme_stylebox_override("focus", _estilo(Color(0, 0, 0, 0), 12, Color(1.0, 0.95, 0.8, 0.95), 3))
	_pausa.pressed.connect(func() -> void: pausa_pressionado.emit())
	add_child(_pausa)
	_analogico = Control.new()
	_analogico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_analogico.draw.connect(_desenhar_analogico)
	add_child(_analogico)
	_montar_status()
	# Examinar discreto (casa maior): texto pequeno sem fundo nem
	# marcador brilhante, some sozinho — so o nome do que da pra
	# tocar/examinar, no rodape acima da legenda.
	_examinar = Label.new()
	_examinar.name = "ExaminarDiscreto"
	_examinar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_examinar.add_theme_font_size_override("font_size", 22)
	_examinar.add_theme_color_override("font_color",
		Color(0.93, 0.90, 0.82))
	_examinar.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	_examinar.add_theme_constant_override("shadow_offset_x", 2)
	_examinar.add_theme_constant_override("shadow_offset_y", 2)
	_examinar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_examinar.modulate.a = 0.0
	add_child(_examinar)
	# Inspecao minima: nome + Girar/Devolver discretos (sem fundo
	# chamativo); gameplay liga/desliga via definir_inspecao.
	_insp_painel = HBoxContainer.new()
	_insp_painel.name = "PainelInspecao"
	_insp_painel.add_theme_constant_override("separation", 14)
	_insp_painel.modulate.a = 0.0
	_insp_painel.visible = false
	_insp_rotulo = Label.new()
	_insp_rotulo.add_theme_font_size_override("font_size", 24)
	_insp_rotulo.add_theme_color_override("font_color",
		Color(0.94, 0.91, 0.84))
	_insp_rotulo.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	_insp_rotulo.add_theme_constant_override("shadow_offset_x", 2)
	_insp_rotulo.add_theme_constant_override("shadow_offset_y", 2)
	_insp_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_insp_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insp_painel.add_child(_insp_rotulo)
	for def: Array in [["⟲", inspecao_girar_esquerda],
			["Girar", inspecao_girar],
			["Devolver", inspecao_devolver]]:
		var b := Button.new()
		b.text = String(def[0])
		b.custom_minimum_size = Vector2(150, 56)
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_stylebox_override("normal",
			_estilo(Color(0.04, 0.04, 0.05, 0.55), 12,
				Color(1, 1, 1, 0.30), 1))
		b.add_theme_stylebox_override("pressed",
			_estilo(Color(0.25, 0.19, 0.10, 0.8), 12,
				Color(1.0, 0.85, 0.55, 0.9), 2))
		b.pressed.connect((def[1] as Signal).emit)
		if String(def[0]) != "Devolver":
			_insp_botoes_girar.append(b)
		_insp_painel.add_child(b)
	add_child(_insp_painel)
	# 439/440: direcao da fala + som ambiente (acessibilidade
	# auditiva), discretos, sem fundo chamativo.
	_direcao_rotulo = Label.new()
	_direcao_rotulo.name = "DirecaoFala"
	_direcao_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_direcao_rotulo.add_theme_font_size_override("font_size", 22)
	_direcao_rotulo.add_theme_color_override("font_color",
		Color(0.95, 0.88, 0.70))
	_direcao_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_direcao_rotulo.visible = false
	add_child(_direcao_rotulo)
	_som_rotulo = Label.new()
	_som_rotulo.name = "SomAmbiente"
	_som_rotulo.add_theme_font_size_override("font_size", 21)
	_som_rotulo.add_theme_color_override("font_color",
		Color(0.85, 0.88, 0.92, 0.92))
	_som_rotulo.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	_som_rotulo.add_theme_constant_override("shadow_offset_x", 2)
	_som_rotulo.add_theme_constant_override("shadow_offset_y", 2)
	_som_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_som_rotulo.visible = false
	add_child(_som_rotulo)
	# 441: progresso de segurar (empurrar movel, abrir porta pesada).
	_progresso_interagir = ProgressBar.new()
	_progresso_interagir.name = "ProgressoInteragir"
	_progresso_interagir.min_value = 0.0
	_progresso_interagir.max_value = 1.0
	_progresso_interagir.show_percentage = false
	_progresso_interagir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progresso_interagir.visible = false
	add_child(_progresso_interagir)
	# Letterbox + fade/flash por cima de tudo (menos nada: são cinema).
	_barra_cima = ColorRect.new()
	_barra_cima.color = Color.BLACK
	_barra_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_barra_cima)
	_barra_baixo = ColorRect.new()
	_barra_baixo.color = Color.BLACK
	_barra_baixo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_barra_baixo)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, _fade_alfa)  # fade definido antes do montar()
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.92, _flash_alfa)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_ligar_config()
	# Só agora _posicionar/_process podem tocar os nós: chamadas
	# durante a montagem (ex.: status reaplicado) viram no-op e o
	# posicionamento final abaixo cobre tudo de uma vez.
	_montada = true
	set_process_unhandled_input(true)
	_posicionar()
	_ligar_viewport()  # fora da árvore, o _enter_tree liga depois
	_acordar()  # assenta estado prévio e dorme se já estiver tudo parado


func _montar_whatsapp() -> void:
	_whats_painel = PanelContainer.new()
	_whats_painel.add_theme_stylebox_override("panel", _estilo(Color(0.043, 0.078, 0.102, 0.96), 18, Color(1, 1, 1, 0.16), 1))
	_whats_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whats_painel.visible = false
	add_child(_whats_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whats_painel.add_child(coluna)
	# Cabeçalho: avatar com inicial + nome + "online".
	var cabecalho := HBoxContainer.new()
	cabecalho.add_theme_constant_override("separation", 10)
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(cabecalho)
	var avatar := PanelContainer.new()
	avatar.add_theme_stylebox_override("panel", _estilo(Color(0.0, 0.42, 0.36), 21))
	avatar.custom_minimum_size = Vector2(44, 44)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecalho.add_child(avatar)
	_whats_avatar = Label.new()
	_whats_avatar.text = "K"
	_whats_avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_whats_avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_whats_avatar.add_theme_font_size_override("font_size", 24)
	_whats_avatar.add_theme_color_override("font_color", Color.WHITE)
	_whats_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.add_child(_whats_avatar)
	var nome_coluna := VBoxContainer.new()
	nome_coluna.add_theme_constant_override("separation", 0)
	nome_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecalho.add_child(nome_coluna)
	_whats_nome = Label.new()
	_whats_nome.text = "Kaick"
	_whats_nome.add_theme_font_size_override("font_size", 25)
	_whats_nome.add_theme_color_override("font_color", Color(0.91, 0.93, 0.94))
	_whats_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nome_coluna.add_child(_whats_nome)
	_whats_status = Label.new()
	_whats_status.text = "online"
	_whats_status.add_theme_font_size_override("font_size", 17)
	_whats_status.add_theme_color_override("font_color", Color(0.35, 0.85, 0.55))
	_whats_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nome_coluna.add_child(_whats_status)
	_whats_rolagem = ScrollContainer.new()
	_whats_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_whats_rolagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whats_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(_whats_rolagem)
	_whats_lista = VBoxContainer.new()
	_whats_lista.add_theme_constant_override("separation", 7)
	_whats_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whats_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_whats_rolagem.add_child(_whats_lista)


func _montar_notificacao() -> void:
	_notif_painel = PanelContainer.new()
	_notif_painel.add_theme_stylebox_override("panel", _estilo(Color(0.08, 0.1, 0.12, 0.94), 16, Color(0.2, 0.85, 0.5, 0.55), 1))
	_notif_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notif_painel.visible = false
	add_child(_notif_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 1)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notif_painel.add_child(coluna)
	_notif_nome = Label.new()
	_notif_nome.add_theme_font_size_override("font_size", 20)
	_notif_nome.add_theme_color_override("font_color", Color(0.45, 0.95, 0.62))
	_notif_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_notif_nome)
	_notif_texto = Label.new()
	_notif_texto.add_theme_font_size_override("font_size", 24)
	_notif_texto.add_theme_color_override("font_color", Color(0.95, 0.96, 0.97))
	_notif_texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notif_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_notif_texto)


## Toast genérico no topo (checkpoint salvo/recusado etc.): painel
## discreto, sem marca de app — a notificação é do WhatsApp da
## história, isto é o sistema falando com o jogador.
func _montar_aviso() -> void:
	_aviso_painel = PanelContainer.new()
	_aviso_painel.name = "AvisoSistema"
	_aviso_painel.add_theme_stylebox_override("panel",
		_estilo(Color(0.04, 0.04, 0.05, 0.92), 14,
			Color(1.0, 0.8, 0.45, 0.7), 1))
	_aviso_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_painel.visible = false
	_aviso_painel.modulate.a = 0.0
	add_child(_aviso_painel)
	_aviso_texto_rotulo = Label.new()
	_aviso_texto_rotulo.add_theme_font_size_override("font_size", 24)
	_aviso_texto_rotulo.add_theme_color_override("font_color",
		Color(0.96, 0.94, 0.89))
	_aviso_texto_rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_texto_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_texto_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_painel.add_child(_aviso_texto_rotulo)


## Texto do resultado de salvar (puro/estático, testável headless —
## gameplay.gd não carrega em --script por causa do autoload Config).
## O jogador que toca "Salvar checkpoint" sempre fica sabendo o que
## houve: antes, a recusa no prólogo era silêncio total (Frente U).
static func texto_resultado_salvar(resultado: String,
		erro: int = 0) -> String:
	match resultado:
		"salvo":
			return "Checkpoint salvo."
		"prologo":
			return "Não salvou: durante o prólogo não há checkpoint. " \
				+ "Ele libera assim que o Marley acordar nos escombros."
		"morto":
			return "Não salvou: o Marley caiu — volta pro último checkpoint."
		"erro":
			return "Não salvou: erro ao gravar (código %d). Tenta de novo." % erro
	return ""


## Mostra o toast na hora (alfa cheio mesmo com o jogo pausado, quando
## o _process do HUD dorme) e agenda o sumiço pra depois de despausar.
## sucesso=false pinta a borda de vermelho (recusa/erro).
func mostrar_aviso(texto: String, duracao: float = 3.2,
		sucesso: bool = true) -> void:
	if _aviso_painel == null:
		return
	# Mesmo aviso já na tela: só renova o prazo, sem relayout nem
	# piscar o painel por baixo do jogador.
	if texto != "" and texto == _aviso_texto \
			and sucesso == _aviso_sucesso and _aviso_alvo > 0.5:
		_aviso_fechar_em = duracao
		_acordar()
		return
	_acordar()
	_aviso_texto = texto
	_aviso_sucesso = sucesso
	_aviso_texto_rotulo.text = texto
	# Estilos cacheados: toast repetido não aloca StyleBox novo.
	if _estilo_aviso_sucesso == null:
		_estilo_aviso_sucesso = _estilo(Color(0.04, 0.04, 0.05, 0.92),
			14, Color(1.0, 0.8, 0.45, 0.7), 1)
		_estilo_aviso_erro = _estilo(Color(0.04, 0.04, 0.05, 0.92),
			14, Color(1.0, 0.45, 0.32, 0.85), 1)
	_aviso_painel.add_theme_stylebox_override("panel",
		_estilo_aviso_sucesso if sucesso else _estilo_aviso_erro)
	_aviso_alvo = 1.0
	_aviso_t = 1.0
	_aviso_painel.visible = texto != ""
	_aviso_painel.modulate.a = 1.0 if texto != "" else 0.0
	_aviso_fechar_em = duracao if texto != "" else -1.0
	_posicionar()


## Texto do aviso vigente ("" = nenhum) — leitura pra teste/debug.
func aviso_texto() -> String:
	return _aviso_texto if _aviso_alvo > 0.5 else ""


## Painel de status discreto (canto superior direito, sob a pausa):
## ferimento + barrinha fina, contaminação + barrinha fina, arma e
## munição em texto. Linhas nascem escondidas e só aparecem quando o
## estado pede — inteiro/limpo/sem arma = nenhum painel na tela.
func _montar_status() -> void:
	_status_painel = PanelContainer.new()
	_status_painel.name = "StatusSistemas"
	_status_painel.add_theme_stylebox_override("panel",
		_estilo(Color(0.02, 0.02, 0.03, 0.55), 10, Color(1, 1, 1, 0.16), 1))
	_status_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_painel.modulate.a = 0.0
	_status_painel.visible = false
	add_child(_status_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_painel.add_child(coluna)
	_linha_ferimento = _rotulo_status(21)
	_linha_ferimento.visible = false
	coluna.add_child(_linha_ferimento)
	_barra_saude_fundo = _barra_status(coluna, Color(0.75, 0.55, 0.3, 0.9))
	_barra_saude = _barra_saude_fundo.get_child(0) as ColorRect
	_barra_saude_fundo.visible = false
	_linha_contam = _rotulo_status(21)
	_linha_contam.visible = false
	coluna.add_child(_linha_contam)
	_barra_contam_fundo = _barra_status(coluna, Color(0.62, 0.78, 0.38, 0.9))
	_barra_contam = _barra_contam_fundo.get_child(0) as ColorRect
	_barra_contam_fundo.visible = false
	_linha_arma = _rotulo_status(24)
	_linha_arma.visible = false
	coluna.add_child(_linha_arma)
	# Estado que chegou antes do montar() (ligar_sistemas cedo)
	# é aplicado agora, sem perder evento.
	if _ferimento != "inteiro":
		var pct_s: int = _saude_pct
		_saude_pct = -1
		definir_saude(float(pct_s) / 100.0, _ferimento)
	if _contam_faixa != "limpo":
		_atualizar_linha_contam()
	if _arma != "":
		_atualizar_linha_arma()


func _rotulo_status(tamanho: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(0.93, 0.91, 0.86))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size = Vector2(172, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Barrinha fina de largura fixa (172px): o preenchimento é um
## ColorRect filho cuja largura só muda quando o % muda (evento).
func _barra_status(coluna: VBoxContainer, cor: Color) -> ColorRect:
	var fundo := ColorRect.new()
	fundo.color = Color(1, 1, 1, 0.14)
	fundo.custom_minimum_size = Vector2(172, 6)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = cor
	fill.size = Vector2(172, 6)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(fill)
	coluna.add_child(fundo)
	return fundo


func _ligar_viewport() -> void:
	if not _montada or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	if _viewport_ligado != viewport:
		_desligar_viewport()
		_viewport_ligado = viewport
	if not viewport.size_changed.is_connected(_posicionar):
		viewport.size_changed.connect(_posicionar)
	_posicionar()


func _desligar_viewport() -> void:
	if is_instance_valid(_viewport_ligado) \
			and _viewport_ligado.size_changed.is_connected(_posicionar):
		_viewport_ligado.size_changed.disconnect(_posicionar)
	_viewport_ligado = null


func _altura_letterbox(tam: Vector2) -> float:
	# Suaviza a entrada/saída das barras (ease nas pontas).
	var t: float = _letterbox_t * _letterbox_t * (3.0 - 2.0 * _letterbox_t)
	return tam.y * 0.11 * t


func _posicionar() -> void:
	# Durante o montar() e fora da árvore é no-op: o montar()/_enter_tree
	# posicionam tudo de uma vez quando os nós e o viewport existem.
	if not _montada or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var tam: Vector2 = viewport.get_visible_rect().size
	var barra: float = _altura_letterbox(tam)
	var mg: Vector4 = _margens()  # safe area (notch) esq/topo/dir/baixo
	var esc: float = ESCALAS_HUD[_hud_escala_idx]
	_barra_cima.position = Vector2.ZERO
	_barra_cima.size = Vector2(tam.x, barra)
	_barra_baixo.position = Vector2(0, tam.y - barra)
	_barra_baixo.size = Vector2(tam.x, barra)
	_fade.position = Vector2.ZERO
	_fade.size = tam
	_flash.position = Vector2.ZERO
	_flash.size = tam
	_analogico.size = tam
	# Objetivo abaixo da barra de cima (não some atrás do letterbox).
	_objetivo_painel.position = Vector2(22.0 + mg.x, barra + 16.0 + mg.y)
	if _largura_objetivo < 0.0:
		_largura_objetivo = _largura_texto(_objetivo_texto, 24)
	var largura_obj: float = clampf(_largura_objetivo, 0.0, tam.x * 0.54)
	# Altura medida na largura final (cache): sem isto, o mínimo do
	# Label com autowrap é calculado na largura da maior palavra e o
	# painel nasce altíssimo até o próximo _posicionar.
	# Onda 31: largura exata assentada nao paga approx
	# a cada _posicionar (resize/fala chamam de novo).
	if largura_obj == _largura_objetivo_medida:
		escritas_evitadas31 += 1
	elif not is_equal_approx(largura_obj,
			_largura_objetivo_medida):
		_largura_objetivo_medida = largura_obj
		_altura_objetivo = _objetivo.get_theme_font("normal_font") \
			.get_multiline_string_size(_objetivo_texto,
				HORIZONTAL_ALIGNMENT_LEFT, maxf(largura_obj, 1.0), 24).y \
			if _objetivo_texto != "" else 0.0
	# Texto que cabe numa linha não precisa de autowrap — e com
	# autowrap ligado o mínimo de altura do RichTextLabel explode
	# (medido: 986px pra uma linha). Só quebra quando passa do teto.
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_OFF \
		if _largura_objetivo <= tam.x * 0.54 \
		else TextServer.AUTOWRAP_WORD_SMART
	_objetivo.custom_minimum_size = Vector2(largura_obj, _altura_objetivo)
	# Largura real antes do reset: o mínimo do texto com autowrap é
	# calculado na largura atual (nasce ~0) e o painel esticava.
	_objetivo.size = Vector2(largura_obj, _altura_objetivo)
	_objetivo_painel.size = Vector2(largura_obj + 32.0,
		_altura_objetivo + 20.0)
	_objetivo_painel.reset_size()
	var pausa_tam: Vector2 = _pausa.get_combined_minimum_size().max(Vector2(84, 72) * esc)
	_pausa.size = pausa_tam
	# Em cutscene a pausa vai pra esquerda (objetivo some e o painel de
	# mensagens ocupa a direita).
	var pausa_x: float = 22.0 + mg.x if _letterbox_alvo > 0.5 else tam.x - 22.0 - mg.z - pausa_tam.x
	_pausa.position = Vector2(pausa_x, barra + 16.0 + mg.y)
	# Status sob a pausa, alinhado à direita (longe do objetivo e do
	# analógico; em cutscene ele some pelo fade, como o objetivo).
	if _status_painel != null:
		_status_painel.reset_size()
		_status_painel.position = Vector2(
			tam.x - 22.0 - mg.z - _status_painel.size.x,
			barra + 16.0 + mg.y + pausa_tam.y + 10.0)
	# Legenda acima da barra de baixo: o painel encolhe pra largura
	# da fala (fala curta nao vira caixa de 74% da tela cobrindo o
	# rosto/corpo no close da casa); fala longa mantem o teto de
	# cinema e quebra em linhas como antes.
	var teto_legenda: float = minf(tam.x * 0.74, 1020.0)
	var largura_legenda: float = teto_legenda
	if _legenda_largura_texto > 0.0:
		largura_legenda = clampf(_legenda_largura_texto + 72.0,
			minf(340.0, teto_legenda), teto_legenda)
	_legenda.custom_minimum_size.x = largura_legenda - 36.0
	_legenda_painel.reset_size()
	var legenda_y: float = tam.y - barra - 18.0 - mg.w - _legenda_painel.size.y
	_legenda_painel.position = Vector2((tam.x - _legenda_painel.size.x) * 0.5, legenda_y)
	# Interagir/pular: canto inferior direito, acima da legenda se houver.
	# Usa o tamanho mínimo real (tema pode crescer o botão além de 88px).
	var btn_tam: Vector2 = _botao_interagir.get_combined_minimum_size().max(Vector2(248, 88) * esc)
	var interagir_y: float = tam.y - barra - 20.0 - mg.w - btn_tam.y
	if _legenda_painel.visible:
		interagir_y = minf(interagir_y, legenda_y - 14.0 - btn_tam.y)
	_botao_interagir.size = btn_tam
	_botao_interagir.position = Vector2(tam.x - 26.0 - mg.z - btn_tam.x, interagir_y)
	# WhatsApp: painel à direita, entre as barras, com respiro pro botão.
	var whats_largura: float = minf(392.0, tam.x * 0.36)
	var whats_altura: float = maxf(240.0, tam.y - barra * 2.0 - 168.0)
	var deslize: float = (1.0 - _whats_t) * (whats_largura + 48.0)
	_whats_painel.size = Vector2(whats_largura, whats_altura)
	_whats_painel.position = Vector2(tam.x - whats_largura - 24.0 - mg.z + deslize, barra + 16.0 + mg.y)
	# Notificação: banner no topo, desliza pra baixo.
	var notif_largura: float = minf(560.0, tam.x * 0.58)
	_notif_painel.size = Vector2(notif_largura, 86)
	_notif_painel.position = Vector2((tam.x - notif_largura) * 0.5, barra + 14.0 - (1.0 - _notif_t) * 120.0)
	# Aviso: topo central, abaixo da notificação quando as duas vivem.
	if _aviso_painel != null:
		var aviso_largura: float = minf(640.0, tam.x * 0.66)
		_aviso_texto_rotulo.custom_minimum_size.x = aviso_largura - 32.0
		_aviso_painel.reset_size()
		var aviso_y: float = barra + 14.0
		if _notif_painel.visible and _notif_t > 0.01:
			aviso_y += 96.0
		# Objetivo longo à esquerda: o toast desce pra não cobrir o
		# texto dele (Frente BT; sem objetivo, fica no topo).
		if _objetivo_texto != "" and _letterbox_alvo < 0.5:
			aviso_y = maxf(aviso_y,
				barra + 16.0 + _altura_objetivo + 30.0)
		_aviso_painel.position = Vector2(
			(tam.x - _aviso_painel.size.x) * 0.5,
			aviso_y - (1.0 - _aviso_t) * 60.0)
	if _insp_painel != null:
		var insp_tam: Vector2 = _insp_painel.get_combined_minimum_size()
		_insp_painel.size = insp_tam
		# Acima da legenda do exame (antes os dois nasciam na mesma
		# linha do rodape e Girar/Devolver cobriam o texto).
		var insp_y: float = tam.y - barra - 20.0 - mg.w - insp_tam.y
		if _legenda_painel.visible:
			insp_y = minf(insp_y, legenda_y - 14.0 - insp_tam.y)
		_insp_painel.position = Vector2((tam.x - insp_tam.x) * 0.5,
			insp_y)
	if _examinar != null:
		_examinar.size = Vector2(minf(520.0, tam.x * 0.5), 34.0)
		var ex_y: float = tam.y - barra - 24.0 - mg.w - 34.0
		if _legenda_painel.visible:
			ex_y = minf(ex_y, legenda_y - 44.0)
		_examinar.position = Vector2(
			(tam.x - _examinar.size.x) * 0.5, ex_y)
	if _direcao_rotulo != null:
		_direcao_rotulo.size = Vector2(220, 30)
		_direcao_rotulo.position = Vector2((tam.x - 220.0) * 0.5,
			legenda_y - 34.0)
	if _som_rotulo != null:
		_som_rotulo.position = Vector2(22.0 + mg.x,
			barra + 16.0 + mg.y + _altura_objetivo + 44.0)
		_som_rotulo.size = Vector2(minf(460.0, tam.x * 0.4), 30)
	if _progresso_interagir != null:
		_progresso_interagir.size = Vector2(btn_tam.x, 10)
		_progresso_interagir.position = Vector2(
			_botao_interagir.position.x,
			_botao_interagir.position.y + btn_tam.y + 6.0)
	_analogico.queue_redraw()


func _largura_texto(texto: String, fonte: int) -> float:
	if texto == "":
		return 0.0
	var f: Font = _objetivo.get_theme_font("normal_font")
	return f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x


## Reativa o _process (dorme quando tudo assentou: sem animação,
## sem timer, sem fade pendente — zero custo por frame parado).
func _acordar() -> void:
	if _montada:
		set_process(true)


func _process(delta: float) -> void:
	if not _montada:
		set_process(false)
		return
	var sujo: bool = false
	# 438: pulso discreto do objetivo novo (brilho, nao escala).
	if _objetivo_pulso > 0.0:
		_objetivo_pulso = maxf(_objetivo_pulso - delta * 1.4, 0.0)
	else:
		# Onda 25: pulso do objetivo zerado (repouso, o
		# caso comum) nao paga maxf por frame.
		escritas_evitadas25 += 1
	# 440: som ambiente expira sozinho.
	if _som_restante > 0.0:
		_som_restante -= delta
		if _som_restante <= 0.0 and _som_rotulo != null:
			_som_rotulo.visible = false
			_som_texto = ""
	# 446: digitando animado (pontos ciclam, sem timer novo).
	if _whats_digitando and _whats_status != null:
		_whats_digitando_t += delta
		var pontos: int = 1 + int(_whats_digitando_t * 2.5) % 3
		# Onda 5: texto identico por frame forcava relayout do
		# rotulo; so escreve quando o numero de pontos muda.
		if pontos != _whats_digitando_pontos:
			_whats_digitando_pontos = pontos
			_whats_status.text = "digitando" + ".".repeat(pontos)
	# Onda 29: letterbox assentado exato (sem cutscene,
	# o caso comum) nao paga is_equal_approx por frame.
	if _letterbox_t == _letterbox_alvo:
		escritas_evitadas29 += 1
	elif not is_equal_approx(_letterbox_t, _letterbox_alvo):
		_letterbox_t = move_toward(_letterbox_t, _letterbox_alvo, delta * 1.7)
		sujo = true
	# Onda 29: whats assentado exato idem (sem conversa
	# aberta nao paga is_equal_approx por frame).
	if _whats_t == _whats_alvo:
		escritas_evitadas29 += 1
	elif not is_equal_approx(_whats_t, _whats_alvo):
		_whats_t = move_toward(_whats_t, _whats_alvo, delta * 3.2)
		if _whats_painel.visible != (_whats_t > 0.01):
			_whats_painel.visible = _whats_t > 0.01
			escritas_hud += 1
		sujo = true
	# Onda 29: notificacao assentada exata idem.
	if _notif_t == _notif_alvo:
		escritas_evitadas29 += 1
	elif not is_equal_approx(_notif_t, _notif_alvo):
		_notif_t = move_toward(_notif_t, _notif_alvo, delta * 3.6)
		if _notif_painel.visible != (_notif_t > 0.01):
			_notif_painel.visible = _notif_t > 0.01
			escritas_hud += 1
		sujo = true
	if _whats_fechar_em > 0.0:
		_whats_fechar_em -= delta
		if _whats_fechar_em <= 0.0:
			fechar_whatsapp()
	if _notif_fechar_em > 0.0:
		_notif_fechar_em -= delta
		if _notif_fechar_em <= 0.0:
			_notif_alvo = 0.0
			if not _fila_notif.is_empty():
				var prox: Dictionary = _fila_notif.pop_front()
				_notif_nome.text = String(prox["nome"])
				_notif_texto.text = String(prox["texto"])
				_notif_alvo = 1.0
				_notif_painel.visible = true
				_notif_fechar_em = float(prox["duracao"])
	# Examinar entra/sai suave; some no letterbox (cutscene manda).
	var ex_alvo: float = 1.0 if (_examinar_texto != ""
		and _letterbox_alvo < 0.5) else 0.0
	if _examinar_alfa == ex_alvo:
		# Onda 24: alfa do examinar assentado nao paga
		# move_toward por frame.
		escritas_evitadas24 += 1
	else:
		_examinar_alfa = move_toward(_examinar_alfa, ex_alvo, delta * 4.0)
	if _examinar != null:
		if _examinar_alfa <= 0.0 and ex_alvo <= 0.0 \
				and _examinar.modulate.a <= 0.001:
			escritas_evitadas22 += 1
		else:
			# 447: longe = mais discreto (perto le, longe
			# so sugere).
			var fator_dist: float = 1.0 \
				if _examinar_dist_m < 0.0 else clampf(
					1.15 - _examinar_dist_m * 0.16, 0.35, 1.0)
			_escrever_alfa(_examinar, _examinar_alfa
				* fator_dist * _hud_opacidade)
	var insp_alvo: float = 1.0 if _insp_texto != "" else 0.0
	if _insp_alfa == insp_alvo:
		# Onda 23: alfa da inspecao assentado nao paga
		# move_toward por frame.
		escritas_evitadas23 += 1
	else:
		_insp_alfa = move_toward(_insp_alfa, insp_alvo,
			delta * 3.5)
	if _insp_painel != null:
		if _insp_alfa <= 0.0 and insp_alvo <= 0.0 \
				and not _insp_painel.visible:
			# Onda 23: painel de inspecao apagado e
			# escondido assentado nao consulta o cache
			# de alfa por frame.
			escritas_evitadas23 += 1
		else:
			_escrever_alfa(_insp_painel, _insp_alfa)
		if insp_alvo <= 0.0 and _insp_alfa <= 0.01:
			if _insp_painel.visible:
				_insp_painel.visible = false
			else:
				escritas_evitadas20 += 1
	# Barras de status deslizam pro valor (dano/cura nao teleporta a
	# barrinha); numero continua exato e imediato.
	if _saude_exibida == float(_saude_pct) \
			and _contam_exibida == float(_contam_pct):
		# Onda 23: barras assentadas no valor real nao
		# pagam dois move_toward por frame.
		escritas_evitadas23 += 1
	else:
		_saude_exibida = move_toward(_saude_exibida,
			float(_saude_pct), delta * 55.0)
		_contam_exibida = move_toward(_contam_exibida,
			float(_contam_pct), delta * 55.0)
	# Barra so redimensiona quando anda >0,5px (onda 6).
	if _barra_saude != null and _barra_saude_fundo.visible:
		var largura_s: float
		if _saude_exibida == _larg_saude_exibida:
			largura_s = _larg_saude_cache
			escritas_evitadas27 += 1
		else:
			_larg_saude_exibida = _saude_exibida
			_larg_saude_cache = 172.0 * _saude_exibida / 100.0
			largura_s = _larg_saude_cache
		if largura_s == _larg_saude_aplicada:
			escritas_evitadas28 += 1
		elif absf(_barra_saude.size.x - largura_s) > 0.5:
			_barra_saude.size.x = largura_s
			_larg_saude_aplicada = largura_s
			escritas_hud += 1
		else:
			_larg_saude_aplicada = largura_s
	if _barra_contam != null and _barra_contam_fundo.visible:
		var largura_c: float
		if _contam_exibida == _larg_contam_exibida:
			largura_c = _larg_contam_cache
			escritas_evitadas27 += 1
		else:
			_larg_contam_exibida = _contam_exibida
			_larg_contam_cache = 172.0 * _contam_exibida / 100.0
			largura_c = _larg_contam_cache
		if largura_c == _larg_contam_aplicada:
			escritas_evitadas28 += 1
		elif absf(_barra_contam.size.x - largura_c) > 0.5:
			_barra_contam.size.x = largura_c
			_larg_contam_aplicada = largura_c
			escritas_hud += 1
		else:
			_larg_contam_aplicada = largura_c
	# Onda 30: aviso assentado exato (sem aviso, o
	# caso comum) nao paga is_equal_approx por frame
	# — era o ultimo fade sem o guarda da onda 29.
	if _aviso_t == _aviso_alvo:
		escritas_evitadas30 += 1
	elif not is_equal_approx(_aviso_t, _aviso_alvo):
		_aviso_t = move_toward(_aviso_t, _aviso_alvo, delta * 3.6)
		if _aviso_painel != null:
			_aviso_painel.visible = _aviso_t > 0.01
			_escrever_alfa(_aviso_painel, _aviso_t)
		sujo = true
	if _aviso_fechar_em > 0.0:
		_aviso_fechar_em -= delta
		if _aviso_fechar_em <= 0.0:
			_aviso_alvo = 0.0
			_aviso_texto = ""
	# Objetivo some no letterbox (cutscene) e volta depois, sem perder texto.
	var objetivo_alvo: float = 1.0 if (_objetivo_texto != "" and _letterbox_alvo < 0.5 and not _modo_foco) else 0.0
	if _objetivo_alfa == objetivo_alvo:
		# Onda 24: alfa do objetivo assentado nao paga
		# move_toward por frame.
		escritas_evitadas24 += 1
	else:
		_objetivo_alfa = move_toward(_objetivo_alfa, objetivo_alvo, delta * 3.0)
	if _objetivo_alfa <= 0.0 and objetivo_alvo <= 0.0 \
			and _objetivo_pulso <= 0.0 \
			and _objetivo_painel.modulate.a <= 0.001:
		# Onda 21: objetivo apagado assentado nao monta
		# Color nem consulta o cache de cor por frame.
		escritas_evitadas21 += 1
	else:
		_escrever_cor(_objetivo_painel,
			Color(1.0 + _objetivo_pulso * 0.35,
				1.0 + _objetivo_pulso * 0.22, 1.0,
				_objetivo_alfa * _hud_opacidade))
	# Entra em ~0,2s, sai em ~0,15s; só esconde de vez no fim do fade.
	if _legenda_alfa == _legenda_alvo:
		# Onda 24: alfa da legenda assentado (sem fala, o
		# caso comum) nao paga ternario+move_toward/frame.
		escritas_evitadas24 += 1
	else:
		var velocidade_legenda: float = 5.0 if _legenda_alvo > _legenda_alfa else 7.0
		_legenda_alfa = move_toward(_legenda_alfa, _legenda_alvo, delta * velocidade_legenda)
	if _legenda_alfa <= 0.0 and _legenda_alvo <= 0.0 \
			and not _legenda_painel.visible:
		escritas_evitadas22 += 1
	else:
		_escrever_alfa(_legenda_painel, _legenda_alfa)
	if _legenda_alvo <= 0.0 and _legenda_alfa <= 0.01 and _legenda_painel.visible:
		_legenda_painel.visible = false
		_posicionar()
	var interagir_alvo: float = 1.0 if _botao_interagir.visible else 0.0
	if _interagir_alfa == interagir_alvo:
		# Onda 25: alfa do interagir assentado nao paga
		# ternario + move_toward por frame.
		escritas_evitadas25 += 1
	else:
		_interagir_alfa = move_toward(_interagir_alfa, interagir_alvo, delta * 6.0)
	if _interagir_alfa <= 0.0 \
			and not _botao_interagir.visible:
		escritas_evitadas22 += 1
	else:
		_escrever_alfa(_botao_interagir,
			_interagir_alfa * _hud_opacidade)
	if _pausa != null:
		# Perf (onda 7): alfa/visivel assentados nao
		# reescrevem o canvas todo frame.
		_escrever_alfa(_pausa, (0.0 if _modo_foco else 1.0)
			* _hud_opacidade)
		if _pausa.visible == _modo_foco:
			_pausa.visible = not _modo_foco
			escritas_hud += 1
	# Status dos sistemas: fade pelo estado guardado (sem ler sistema
	# nenhum aqui) + pulso breve de dano. Some no letterbox.
	var status_alvo: float = 1.0 if (_letterbox_alvo < 0.5 and not _modo_foco
		and (_ferimento != "inteiro" or _contam_faixa != "limpo"
			or _arma != "")) else 0.0
	# Onda 26: status assentado (inteiro/limpo/sem arma,
	# o caso comum da casa) nao paga maxf+move_toward
	# por frame — eram os ultimos dois sem guarda.
	if _status_pulso > 0.0:
		_status_pulso = maxf(_status_pulso - delta * 2.2, 0.0)
	else:
		escritas_evitadas26 += 1
	if _status_alfa == status_alvo:
		escritas_evitadas26 += 1
	else:
		_status_alfa = move_toward(_status_alfa, status_alvo,
			delta * 3.5)
	if _status_painel != null:
		var status_visivel: bool = _status_alfa > 0.01 \
			or status_alvo > 0.0
		if _status_painel.visible != status_visivel:
			_status_painel.visible = status_visivel
			escritas_hud += 1
		if _status_alfa <= 0.0 and status_alvo <= 0.0 \
				and _status_pulso <= 0.0:
			# Onda 21: idem status apagado assentado.
			escritas_evitadas21 += 1
		else:
			_escrever_cor(_status_painel,
				Color(1.0 + _status_pulso * 0.4,
					1.0 + _status_pulso * 0.05,
					1.0 - _status_pulso * 0.3,
					_status_alfa * _hud_opacidade))
	if sujo:
		_posicionar()
	# Assentou tudo? Dorme até a próxima chamada da API/toque.
	# Onda 30: exato primeiro (or curto-circuita) —
	# assentado nao paga os 11 is_equal_approx/frame.
	if (_letterbox_t == _letterbox_alvo or is_equal_approx(_letterbox_t, _letterbox_alvo)) \
			and (_whats_t == _whats_alvo or is_equal_approx(_whats_t, _whats_alvo)) \
			and (_notif_t == _notif_alvo or is_equal_approx(_notif_t, _notif_alvo)) \
			and _whats_fechar_em <= 0.0 and _notif_fechar_em <= 0.0 \
			and (_aviso_t == _aviso_alvo or is_equal_approx(_aviso_t, _aviso_alvo)) \
			and _aviso_fechar_em <= 0.0 \
			and (_objetivo_alfa == objetivo_alvo or is_equal_approx(_objetivo_alfa, objetivo_alvo)) \
			and (_legenda_alfa == _legenda_alvo or is_equal_approx(_legenda_alfa, _legenda_alvo)) \
			and (_status_alfa == status_alvo or is_equal_approx(_status_alfa, status_alvo)) \
			and _status_pulso <= 0.0 \
			and (_examinar_alfa == ex_alvo or is_equal_approx(_examinar_alfa, ex_alvo)) \
			and (_insp_alfa == insp_alvo or is_equal_approx(_insp_alfa, insp_alvo)) \
			and (_saude_exibida == float(_saude_pct) or is_equal_approx(_saude_exibida, float(_saude_pct))) \
			and (_contam_exibida == float(_contam_pct) or is_equal_approx(_contam_exibida, float(_contam_pct))) \
			and _objetivo_pulso <= 0.0 and _som_restante <= 0.0 \
			and not _whats_digitando \
			and (_interagir_alfa == (1.0 if _botao_interagir.visible else 0.0) or is_equal_approx(_interagir_alfa, 1.0 if _botao_interagir.visible else 0.0)):
		escritas_evitadas30 += 1
		set_process(false)


func _desenhar_analogico() -> void:
	if not _montada or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var tam: Vector2 = viewport.get_visible_rect().size
	if _toque_id == -1:
		# Dica discreta de onde o analógico nasce (some em cutscene e
		# quando a legenda ocupa o rodapé).
		if _letterbox_alvo > 0.5 or _legenda_painel.visible:
			return
		var centro := Vector2(tam.x - 126.0 if _analogico_canhoto \
			else 126.0, tam.y - _altura_letterbox(tam) - 126.0)
		_analogico.draw_circle(centro, 66.0, Color(1, 1, 1, 0.05))
		_analogico.draw_arc(centro, 66.0, 0.0, TAU, 44, Color(1, 1, 1, 0.20), 2.0)
		_analogico.draw_circle(centro, 27.0, Color(1, 1, 1, 0.14))
		return
	_analogico.draw_circle(_origem, 74.0, Color(1, 1, 1, 0.10))
	_analogico.draw_arc(_origem, 74.0, 0.0, TAU, 44, Color(1, 1, 1, 0.38), 2.5)
	_analogico.draw_circle(_atual, 34.0, Color(1, 1, 1, 0.32))
	_analogico.draw_arc(_atual, 34.0, 0.0, TAU, 36, Color(1, 0.88, 0.6, 0.55), 2.0)


func definir_objetivo(texto: String) -> void:
	if texto == _objetivo_texto:
		return
	# Perf (onda 13): so a mudanca de verdade conta
	# escrita; o objetivo assentado nao acorda nem conta.
	escritas_hud += 1
	_objetivo_texto = texto
	_objetivo_pulso = 1.0 if texto != "" else 0.0
	_largura_objetivo = -1.0
	_largura_objetivo_medida = -1.0
	if _objetivo != null:
		_objetivo.text = texto  # antes do montar() só guarda; montar aplica
	_acordar()
	if texto != "":
		_objetivo_alfa = maxf(_objetivo_alfa, 0.35)  # entra rápido, sem piscar
	_posicionar()


func _escapar_bbcode(texto: String) -> String:
	return texto.replace("[", "[lb]")


func _esconder_legenda() -> void:
	# Saída com fade rápido: o painel continua visível esmaecendo e
	# some no _process; a próxima fala só entra depois do intervalo.
	_legenda_texto = ""
	_legenda_alvo = 0.0
	# Onda 17: a seta de direcao de quem fala nao fica
	# acesa no intervalo/fim/pular apontando pra ninguem.
	if _direcao_rotulo != null and _direcao_rotulo.visible:
		_direcao_rotulo.visible = false
		escritas_hud += 1


func mostrar_legenda(texto: String) -> void:
	if not _montada:
		return  # sem painel/regex ainda; não guarda pra não bloquear a fala igual depois
	# Mesma legenda de novo (ex.: chamada por frame) não reinicia o
	# fade nem troca o texto por baixo do jogador.
	if texto != "" and texto == _legenda_texto:
		return
	# Perf (onda 8): limpar legenda ja limpa nao reposiciona
	# nem suja o canvas (gameplay chama "" por frame).
	if texto == "" and _legenda_texto == "":
		return
	_acordar()
	# Formato atual do prólogo: "KAICK · WhatsApp\nmensagem" (e a variante
	# "MARLEY · digitando…\nmensagem").
	var quebra: int = texto.find("\n")
	if quebra > 0:
		var cabecalho: String = texto.substr(0, quebra)
		if cabecalho.ends_with("· WhatsApp") or cabecalho.contains("· digitando"):
			var nome_w: String = cabecalho.split("·")[0].strip_edges()
			var msg_w: String = texto.substr(quebra + 1).strip_edges()
			if nome_w + "|" + msg_w != _ultima_msg_whats:
				_ultima_msg_whats = nome_w + "|" + msg_w
				adicionar_mensagem_whatsapp(nome_w, msg_w, nome_w == "MARLEY")
			definir_whats_digitando(cabecalho.contains("digitando"))
			_whats_fechar_em = 6.0
			_esconder_legenda()
			_legenda_texto = texto
			_posicionar()
			return
	if texto.begins_with("[WhatsApp]"):
		var resto: String = texto.trim_prefix("[WhatsApp]").strip_edges()
		var m: RegExMatch = _regex_fala.search(resto)
		if m != null:
			var nome: String = m.get_string(1)
			var msg: String = m.get_string(2)
			if nome + "|" + msg != _ultima_msg_whats:
				_ultima_msg_whats = nome + "|" + msg
				adicionar_mensagem_whatsapp(nome, msg, nome == "MARLEY")
			_whats_fechar_em = 6.0  # some sozinho se a cena seguir sem fala
			_esconder_legenda()
			_legenda_texto = texto
			_posicionar()
			return
	if texto.begins_with("[notificação]") or texto.begins_with("[notificacao]"):
		var resto_n: String = texto.substr(texto.find("]") + 1).strip_edges()
		var mn: RegExMatch = _regex_fala.search(resto_n)
		if mn != null:
			mostrar_notificacao(mn.get_string(1), mn.get_string(2))
			_esconder_legenda()
			_legenda_texto = texto
			_posicionar()
			return
	if texto != "" and _whats_alvo > 0.5:
		fechar_whatsapp()
	if texto == "":
		_esconder_legenda()
		_legenda_texto = texto
		_posicionar()
		return
	# "[radio] AMARIC: ..." e "JORNALISTA (TV): ..." tambem sao
	# fala com falante: a regex antiga nao aceitava prefixo de
	# rubrica nem parenteses e a legenda caia no formato generico
	# (radio lia como narracao em italico, sem cor de quem fala).
	var prefixo: String = ""
	var resto_fala: String = texto
	if resto_fala.begins_with("["):
		var fecha: int = resto_fala.find("] ")
		if fecha > 0:
			prefixo = resto_fala.substr(0, fecha + 1)
			resto_fala = resto_fala.substr(fecha + 2).strip_edges()
	var m2: RegExMatch = _regex_fala.search(resto_fala)
	var texto_puro: String = texto
	if m2 != null:
		var nome2: String = m2.get_string(1).strip_edges()
		var nome_base: String = nome2.split("(", true, 1)[0] \
			.strip_edges() if "(" in nome2 else nome2
		var cor: String = String(CORES_FALA.get(nome_base, "#ffe9b0"))
		_legenda_cor_nome = Color.html(cor)
		var cabeca: String = (prefixo + " ") if prefixo != "" else ""
		_legenda.text = "[center]%s[color=%s][b]%s[/b][/color]  %s[/center]" % [_escapar_bbcode(cabeca), cor, nome2, _escapar_bbcode(m2.get_string(2))]
		texto_puro = cabeca + nome2 + "  " + m2.get_string(2)
	elif texto.begins_with("["):
		_legenda_cor_nome = Color.html("#d8d0be")
		# Rubrica de cena: itálico, tom mais baixo que a fala.
		_legenda.text = "[center][i][color=#d8d0be]%s[/color][/i][/center]" % _escapar_bbcode(texto)
	else:
		_legenda.text = "[center]%s[/center]" % _escapar_bbcode(texto)
	# Medida 1x por fala (fonte do tamanho acessivel atual): o
	# _posicionar usa o cache, nunca mede por frame.
	# Fala com quebra mede a MAIOR linha (antes media o texto todo
	# numa linha so e o painel nascia largo demais p/ fala quebrada).
	_legenda_largura_texto = 0.0
	for linha: String in texto_puro.split("\n"):
		_legenda_largura_texto = maxf(_legenda_largura_texto,
			_legenda.get_theme_font("normal_font").get_string_size(
				linha, HORIZONTAL_ALIGNMENT_LEFT, -1,
				FONTES_LEGENDA[_legenda_tamanho]).x)
	# Contraste adaptativo por fala (so apresentacao; texto intacto).
	var alfa_novo: float = alfa_fundo_legenda(_legenda_cor_nome,
		texto_puro.length())
	# Onda 31: alfa de fundo exato (mesma fala/comprimento)
	# nao paga approx nem reaplica estilo.
	if alfa_novo == _legenda_alfa_fundo:
		escritas_evitadas31 += 1
	elif not is_equal_approx(alfa_novo, _legenda_alfa_fundo):
		_legenda_alfa_fundo = alfa_novo
		_aplicar_estilo_legenda()
	_legenda_texto = texto
	_legenda_alvo = 1.0
	_legenda_alfa = minf(_legenda_alfa, 0.15)  # entra esmaecendo, sem salto
	_escrever_alfa(_legenda_painel, _legenda_alfa)
	_legenda_painel.visible = true
	_posicionar()


## Anti toque-duplo: dois toques em <350ms emitiam interagir 2x
## (abrir+fechar porta, pegar+usar). O segundo e ignorado.
func _ao_interagir() -> void:
	var agora: int = Time.get_ticks_msec()
	if agora - _interagir_ultimo_ms < 350:
		return
	_interagir_ultimo_ms = agora
	interagir_emitidos += 1
	interagir_pressionado.emit()


## Examinar/tocar discreto da casa maior: "" esconde. Sem botao,
## sem brilho — quem confirma e o botao de interagir de sempre.
func definir_examinar(texto: String) -> void:
	if texto == _examinar_texto:
		return
	escritas_hud += 1  # QA perf onda 11
	_examinar_texto = texto
	if _examinar != null:
		_examinar.text = texto
	_acordar()
	_posicionar()


func examinar_texto() -> String:
	return _examinar_texto


## HUD minimo de inspecao: nome do objeto + Girar/Devolver.
## "" esconde (devolver/pular). Sinais inspecao_girar/devolver.
func definir_inspecao(texto: String,
		pode_girar: bool = true) -> void:
	# Girar so na fase examinar: durante pegar/devolver o botao
	# era decoracao clicavel que nao fazia nada.
	# Perf (onda 8): estado assentado nao reescreve os
	# botoes (disabled/modulate sujam o canvas).
	if pode_girar != _insp_pode_girar_visto:
		_insp_pode_girar_visto = pode_girar
		escritas_hud += 1
		for b: Button in _insp_botoes_girar:
			b.disabled = not pode_girar
			b.modulate.a = 1.0 if pode_girar else 0.45
	if texto == _insp_texto:
		return
	_insp_texto = texto
	if _insp_rotulo != null:
		_insp_rotulo.text = texto
	if _insp_painel != null and texto != "":
		_insp_painel.visible = true
	_acordar()
	_posicionar()


func mostrar_interagir(texto: String) -> void:
	definir_interacao(texto, _interagir_combate and texto != "")


## Interação contextual: mesmo botão do mostrar_interagir, com cor de
## combate quando o botão vira golpear/atirar (leitura instantânea
## sem marcador novo na tela). Troca de estilo só quando muda.
func definir_interacao(texto: String, combate: bool = false) -> void:
	if _botao_interagir == null:
		return  # antes do montar(); o gameplay chama por frame e reaplica
	if texto == _interagir_texto and combate == _interagir_combate:
		return  # gameplay chama por frame: sem relayout à toa
	escritas_hud += 1  # QA perf onda 13: so a mudanca conta
	_interagir_texto = texto
	if combate != _interagir_combate:
		_interagir_combate = combate
		_botao_interagir.add_theme_stylebox_override("normal",
			_estilo_interagir_combate if combate
			else _estilo_interagir_normal)
	_botao_interagir.text = texto
	_botao_interagir.visible = texto != ""
	if texto != "":
		_interagir_alfa = maxf(_interagir_alfa, 0.3)
	_acordar()
	_posicionar()


# ======================================================== ACESSIBILIDADE
## Autoload Config sem referenciar o identificador (hud.gd carrega
## em harness --script, onde autoload não existe): busca dinâmica na
## raiz da árvore, só em montar()/troca de opção — nunca por frame.
func _config() -> Node:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null or arvore.root == null:
		return null
	return arvore.root.get_node_or_null("Config")


## Lê as opções vigentes do Config e ouve trocas futuras (menu de
## opções, pausa): legenda muda na hora, sem reiniciar. Sem Config
## (harness), ficam os padrões/espelho local.
func _ligar_config() -> void:
	var cfg: Node = _config()
	if cfg == null:
		return
	if _config_ligado != cfg:
		_desligar_config()
		_config_ligado = cfg
	_dificuldade_atual = clampi(int(cfg.get("dificuldade")), 0, 2)
	_vibracao_ligada = bool(cfg.get("vibracao"))
	_tremor_reduzido = bool(cfg.get("reduzir_tremor"))
	aplicar_opcoes_legenda(int(cfg.get("legenda_tamanho")),
		bool(cfg.get("legenda_fundo")))
	if "legenda_contraste" in cfg:
		aplicar_opcoes_extras(bool(cfg.get("legenda_contraste")),
			int(cfg.get("hud_escala")))
		_ao_opcoes_extras_config()
	if not cfg.is_connected("legenda_mudou", aplicar_opcoes_legenda):
		cfg.connect("legenda_mudou", aplicar_opcoes_legenda)
	if not cfg.is_connected("dificuldade_mudou", _ao_dificuldade_config):
		cfg.connect("dificuldade_mudou", _ao_dificuldade_config)
	if not cfg.is_connected("vibracao_mudou", definir_vibracao_ligada):
		cfg.connect("vibracao_mudou", definir_vibracao_ligada)
	if cfg.has_signal("opcoes_extras_mudou") \
			and not cfg.is_connected("opcoes_extras_mudou",
				_ao_opcoes_extras_config):
		cfg.connect("opcoes_extras_mudou", _ao_opcoes_extras_config)
	if cfg.has_signal("tremor_mudou") \
			and not cfg.is_connected("tremor_mudou",
				definir_tremor_reduzido):
		cfg.connect("tremor_mudou", definir_tremor_reduzido)


## Saiu da árvore: o autoload vive entre cenas, a HUD não — sem
## desconectar, troca de opção chamaria HUD fora da cena (e a
## conexão seguraria referência pra cena que já foi). Voltar pra
## árvore religa e relê o vigente em _ligar_config().
func _desligar_config() -> void:
	if is_instance_valid(_config_ligado):
		var pares: Array = [
			["legenda_mudou", aplicar_opcoes_legenda],
			["dificuldade_mudou", _ao_dificuldade_config],
			["vibracao_mudou", definir_vibracao_ligada],
			["tremor_mudou", definir_tremor_reduzido],
			["opcoes_extras_mudou", _ao_opcoes_extras_config],
		]
		for par: Array in pares:
			if _config_ligado.is_connected(String(par[0]), par[1]):
				_config_ligado.disconnect(String(par[0]), par[1])
	_config_ligado = null


func _ao_dificuldade_config(nivel: int) -> void:
	_dificuldade_atual = clampi(nivel, 0, 2)
	_sincronizar_seletores()


## Tamanho/fundo da legenda aplicados já (fonte, painel, contorno e
## relayout — o botão de interação sobe acima da legenda maior).
## Repetido é no-op. Antes do montar() só guarda; montar aplica.
func aplicar_opcoes_legenda(tamanho: int, fundo: bool) -> void:
	tamanho = clampi(tamanho, 0, 2)
	if tamanho == _legenda_tamanho and fundo == _legenda_fundo \
			and _estilo_legenda_aplicado:
		return
	_legenda_tamanho = tamanho
	_legenda_fundo = fundo
	_aplicar_estilo_legenda()
	if _legenda != null and _legenda_texto != "":
		var m: RegExMatch = _regex_fala.search(_legenda_texto) \
			if _regex_fala != null else null
		var puro: String = (m.get_string(1) + "  " + m.get_string(2)) \
			if m != null else _legenda_texto
		_legenda_largura_texto = _legenda.get_theme_font("normal_font") \
			.get_string_size(puro, HORIZONTAL_ALIGNMENT_LEFT, -1,
				FONTES_LEGENDA[_legenda_tamanho]).x
	_sincronizar_seletores()
	if _legenda_painel != null:
		_posicionar()


## Alto contraste + escala da interface (opcoes extras): fonte da
## legenda/objetivo e alvo de toque acompanham; repetido = no-op.
func aplicar_opcoes_extras(contraste: bool, escala_idx: int) -> void:
	escala_idx = clampi(escala_idx, 0, 2)
	if contraste == _legenda_contraste \
			and escala_idx == _hud_escala_idx:
		return
	_legenda_contraste = contraste
	_hud_escala_idx = escala_idx
	_aplicar_estilo_legenda()
	if _objetivo != null:
		_objetivo.add_theme_font_size_override("normal_font_size",
			int(round(24.0 * ESCALAS_HUD[_hud_escala_idx])))
		_largura_objetivo = -1.0
		_largura_objetivo_medida = -1.0
	if _legenda_painel != null:
		_posicionar()


func _ao_opcoes_extras_config() -> void:
	var cfg: Node = _config()
	if cfg != null and "legenda_contraste" in cfg:
		aplicar_opcoes_extras(bool(cfg.get("legenda_contraste")),
			int(cfg.get("hud_escala")))
	if cfg != null and "legenda_direcao_som" in cfg:
		_direcao_ligada = bool(cfg.get("legenda_direcao_som"))
		_analogico_canhoto = bool(cfg.get("analogico_canhoto"))
		_hud_opacidade = clampf(float(cfg.get("hud_opacidade")),
			0.55, 1.0)
		if _direcao_rotulo != null and not _direcao_ligada:
			_direcao_rotulo.visible = false
		_acordar()
		_posicionar()


## Alfa do fundo da legenda pra contraste garantido: nome em cor
## escura/apagada (rubrica, tons frios) pede fundo mais fechado;
## amarelo claro le sobre fundo mais leve, que cobre menos a cena.
## Fala longa ganha +0,06 (mais area de texto sobre fundo variado).
## Pura/estatica pra QA numerico.
static func alfa_fundo_legenda(cor_nome: Color,
		comprimento_texto: int) -> float:
	var lum: float = 0.2126 * cor_nome.r + 0.7152 * cor_nome.g \
		+ 0.0722 * cor_nome.b
	var alfa: float = clampf(1.02 - 0.45 * lum, 0.62, 0.88)
	if comprimento_texto > 90:
		alfa = minf(alfa + 0.06, 0.90)
	return alfa


func _aplicar_estilo_legenda() -> void:
	if _legenda == null or _legenda_painel == null:
		return
	var fonte: int = int(round(float(FONTES_LEGENDA[_legenda_tamanho]) * ESCALAS_HUD[_hud_escala_idx]))
	_legenda.add_theme_font_size_override("normal_font_size", fonte)
	_legenda.add_theme_font_size_override("bold_font_size", fonte)
	_legenda.add_theme_font_size_override("italics_font_size", fonte - 2)
	# Sem fundo, o contorno segura a leitura sobre rua/céu claro;
	# com fundo ele só reforça de leve (painel já dá o contraste).
	_legenda.add_theme_constant_override("outline_size",
		8 if _legenda_contraste else (4 if _legenda_fundo else 10))
	_legenda.add_theme_color_override("font_outline_color",
		Color(0, 0, 0, 0.9))
	var alfa_fundo: float = maxf(_legenda_alfa_fundo, 0.92) \
		if _legenda_contraste else _legenda_alfa_fundo
	_legenda_painel.add_theme_stylebox_override("panel",
		_estilo(Color(0.0, 0.0, 0.0, alfa_fundo), 14,
			Color(1, 1, 1, 0.14), 1)
		if _legenda_fundo
		else _estilo(Color(0, 0, 0, 0), 14))
	_estilo_legenda_aplicado = true


func legenda_tamanho() -> int:
	return _legenda_tamanho


func legenda_fundo_ligado() -> bool:
	return _legenda_fundo


func dificuldade_selecionada() -> int:
	return _dificuldade_atual


func definir_vibracao_ligada(ligada: bool) -> void:
	# Perf (onda 15): assentado nao sincroniza seletores
	# nem conta escrita; so a mudanca conta.
	if ligada == _vibracao_ligada and escritas_hud > 0:
		return
	escritas_hud += 1
	_vibracao_ligada = ligada
	_sincronizar_seletores()


func definir_tremor_reduzido(reduzido: bool) -> void:
	# Perf (onda 15): assentado nao sincroniza seletores
	# nem conta escrita; so a mudanca conta.
	if reduzido == _tremor_reduzido and escritas_hud > 0:
		return
	escritas_hud += 1
	_tremor_reduzido = reduzido
	_sincronizar_seletores()


func tremor_reduzido() -> bool:
	return _tremor_reduzido


func vibracoes_disparadas() -> int:
	return _vibracoes


## Vibração curta e rara: só transição pra ferido grave/crítico ou
## contaminação crítica (handlers de sinal), nunca por dano comum
## nem por frame. Sem suporte no aparelho = no-op do motor.
func _vibrar_transicao_grave() -> void:
	if not _vibracao_ligada or not is_inside_tree():
		return
	_vibracoes += 1
	Input.vibrate_handheld(60)


## Painel de opções pronto pra encaixar na pausa (gameplay) ou nas
## Opções (menu): seletores de 64px de altura pro dedo, seleção/
## foco/pressionado bem distintos, nota honesta sobre quando a
## dificuldade vale. Trocar aplica+persist via Config (se houver)
## e emite os sinais da HUD. PROCESS_MODE_ALWAYS: funciona com o
## jogo pausado mesmo se o pai não for ALWAYS.
func criar_painel_acessibilidade(incluir_dificuldade: bool = true,
		incluir_legenda: bool = true,
		dificuldade_runtime: bool = false) -> VBoxContainer:
	# Estado inicial vem do Config vigente (menu pode ter trocado).
	var cfg: Node = _config()
	if cfg != null:
		_dificuldade_atual = clampi(int(cfg.get("dificuldade")), 0, 2)
		_vibracao_ligada = bool(cfg.get("vibracao"))
		_tremor_reduzido = bool(cfg.get("reduzir_tremor"))
		if _legenda == null:
			_legenda_tamanho = clampi(int(cfg.get("legenda_tamanho")), 0, 2)
			_legenda_fundo = bool(cfg.get("legenda_fundo"))
		else:
			aplicar_opcoes_legenda(int(cfg.get("legenda_tamanho")),
				bool(cfg.get("legenda_fundo")))
	var painel := VBoxContainer.new()
	painel.name = "PainelAcessibilidade"
	painel.process_mode = Node.PROCESS_MODE_ALWAYS
	painel.add_theme_constant_override("separation", 10)
	var registro: Dictionary = {"dif": [], "leg": [],
		"fundo": null, "vibracao": null, "tremor": null}
	if incluir_dificuldade:
		painel.add_child(_rotulo_opcao("Dificuldade"))
		var linha_dif := HBoxContainer.new()
		linha_dif.add_theme_constant_override("separation", 10)
		painel.add_child(linha_dif)
		var grupo_dif := ButtonGroup.new()
		for i: int in NOMES_DIFICULDADE.size():
			var botao: Button = _botao_opcao(NOMES_DIFICULDADE[i])
			botao.button_group = grupo_dif
			botao.pressed.connect(_ao_escolher_dificuldade.bind(i))
			linha_dif.add_child(botao)
			(registro["dif"] as Array).append(botao)
		var nota := Label.new()
		nota.text = "Vale já e fica salvo." if dificuldade_runtime \
			else "Salvo · vale no próximo checkpoint."
		nota.add_theme_font_size_override("font_size", 20)
		nota.add_theme_color_override("font_color",
			Color(0.82, 0.79, 0.72, 0.9))
		nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nota.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_child(nota)
	if incluir_legenda:
		painel.add_child(_rotulo_opcao("Legenda"))
		var linha_leg := HBoxContainer.new()
		linha_leg.add_theme_constant_override("separation", 10)
		painel.add_child(linha_leg)
		var grupo_leg := ButtonGroup.new()
		for i: int in NOMES_LEGENDA.size():
			var botao_leg: Button = _botao_opcao(NOMES_LEGENDA[i])
			botao_leg.button_group = grupo_leg
			botao_leg.pressed.connect(_ao_escolher_legenda.bind(i))
			linha_leg.add_child(botao_leg)
			(registro["leg"] as Array).append(botao_leg)
		var botao_fundo: Button = _botao_opcao("")
		botao_fundo.pressed.connect(_ao_alternar_fundo_legenda)
		painel.add_child(botao_fundo)
		registro["fundo"] = botao_fundo
		var botao_vib: Button = _botao_opcao("")
		botao_vib.pressed.connect(_ao_alternar_vibracao)
		painel.add_child(botao_vib)
		registro["vibracao"] = botao_vib
		var botao_tremor: Button = _botao_opcao("")
		botao_tremor.pressed.connect(_ao_alternar_tremor)
		painel.add_child(botao_tremor)
		registro["tremor"] = botao_tremor
	_seletores.append(registro)
	_sincronizar_seletores()
	return painel


func _rotulo_opcao(texto: String) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", 24)
	rotulo.add_theme_color_override("font_color", Color(0.93, 0.91, 0.86))
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rotulo


## Botão-seletor: 64px de altura (≈42pt no iPhone 13 horizontal),
## selecionado = âmbar cheio com borda grossa, foco = borda clara
## grossa — estados distinguíveis sem depender só de cor fina.
func _botao_opcao(texto: String) -> Button:
	if _estilo_opcao_normal == null:
		_estilo_opcao_normal = _estilo(
			Color(0.05, 0.05, 0.06, 0.78), 14, Color(1, 1, 1, 0.28), 1)
		_estilo_opcao_hover = _estilo(
			Color(0.12, 0.1, 0.07, 0.88), 14, Color(1.0, 0.85, 0.55, 0.8), 2)
		_estilo_opcao_pressionado = _estilo(
			Color(0.38, 0.26, 0.1, 0.95), 14, Color(1.0, 0.82, 0.42, 1.0), 3)
		_estilo_opcao_foco = _estilo(
			Color(0, 0, 0, 0), 14, Color(1.0, 0.95, 0.8, 0.95), 3)
	var botao := Button.new()
	botao.text = texto
	botao.toggle_mode = true
	botao.focus_mode = Control.FOCUS_ALL
	botao.custom_minimum_size = Vector2(124, 64)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.add_theme_font_size_override("font_size", 25)
	botao.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	botao.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.9))
	botao.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.86))
	botao.add_theme_color_override("font_focus_color", Color(1.0, 0.97, 0.9))
	botao.add_theme_stylebox_override("normal", _estilo_opcao_normal)
	botao.add_theme_stylebox_override("hover", _estilo_opcao_hover)
	botao.add_theme_stylebox_override("pressed", _estilo_opcao_pressionado)
	botao.add_theme_stylebox_override("focus", _estilo_opcao_foco)
	return botao


func _ao_escolher_dificuldade(nivel: int) -> void:
	if nivel == _dificuldade_atual:
		_sincronizar_seletores()
		return
	_dificuldade_atual = nivel
	dificuldade_mudou.emit(nivel)
	var cfg: Node = _config()
	if cfg != null:
		cfg.call("definir_dificuldade", nivel)  # persiste + sinal
	_sincronizar_seletores()


func _ao_escolher_legenda(tamanho: int) -> void:
	if tamanho == _legenda_tamanho:
		_sincronizar_seletores()
		return
	aplicar_opcoes_legenda(tamanho, _legenda_fundo)
	opcoes_legenda_mudou.emit(_legenda_tamanho, _legenda_fundo)
	var cfg: Node = _config()
	if cfg != null:
		cfg.call("definir_legenda", _legenda_tamanho, _legenda_fundo)


func _ao_alternar_fundo_legenda() -> void:
	aplicar_opcoes_legenda(_legenda_tamanho, not _legenda_fundo)
	opcoes_legenda_mudou.emit(_legenda_tamanho, _legenda_fundo)
	var cfg: Node = _config()
	if cfg != null:
		cfg.call("definir_legenda", _legenda_tamanho, _legenda_fundo)


func _ao_alternar_tremor() -> void:
	definir_tremor_reduzido(not _tremor_reduzido)
	tremor_mudou.emit(_tremor_reduzido)
	var cfg: Node = _config()
	if cfg != null and cfg.has_method("definir_reduzir_tremor"):
		cfg.call("definir_reduzir_tremor", _tremor_reduzido)


func _ao_alternar_vibracao() -> void:
	definir_vibracao_ligada(not _vibracao_ligada)
	vibracao_mudou.emit(_vibracao_ligada)
	var cfg: Node = _config()
	if cfg != null:
		cfg.call("definir_vibracao", _vibracao_ligada)


## Reflete o estado vigente em todos os painéis criados (sem emitir
## sinal: set_pressed_no_signal) e poda painel já liberado.
func _sincronizar_seletores() -> void:
	var vivos: Array[Dictionary] = []
	for registro: Dictionary in _seletores:
		# Variant sem tipo: painel liberado (troca de cena) guarda
		# referência freed — atribuir a Button tipado já quebra
		# antes do is_instance_valid poder podar.
		var dif: Array = registro["dif"]
		var leg: Array = registro["leg"]
		var fundo: Variant = registro["fundo"]
		var vib: Variant = registro["vibracao"]
		var tremor_btn: Variant = registro.get("tremor")
		var algum_vivo: bool = false
		for i: int in dif.size():
			var b: Variant = dif[i]
			if is_instance_valid(b):
				algum_vivo = true
				b.set_pressed_no_signal(i == _dificuldade_atual)
		for i: int in leg.size():
			var b_leg: Variant = leg[i]
			if is_instance_valid(b_leg):
				algum_vivo = true
				b_leg.set_pressed_no_signal(i == _legenda_tamanho)
		if is_instance_valid(fundo):
			algum_vivo = true
			fundo.set_pressed_no_signal(_legenda_fundo)
			var texto_fundo: String = "Fundo da legenda: " \
				+ ("ligado" if _legenda_fundo else "desligado")
			if fundo.text != texto_fundo:
				fundo.text = texto_fundo
		if is_instance_valid(vib):
			algum_vivo = true
			vib.set_pressed_no_signal(_vibracao_ligada)
			var texto_vib: String = "Vibração de dano: " \
				+ ("ligada" if _vibracao_ligada else "desligada")
			if vib.text != texto_vib:
				vib.text = texto_vib
		if is_instance_valid(tremor_btn):
			algum_vivo = true
			tremor_btn.set_pressed_no_signal(_tremor_reduzido)
			var texto_tremor: String = "Reduzir tremor da câmera: " \
				+ ("ligado" if _tremor_reduzido else "desligado")
			if tremor_btn.text != texto_tremor:
				tremor_btn.text = texto_tremor
		if algum_vivo:
			vivos.append(registro)
	_seletores = vivos


# ======================================================== SOBREVIVÊNCIA
## Painel legível pra pausa (Frente BT): o corpo em barras finas com
## número (saúde/fome/sede/contaminação) e os usos/crafting em
## cartões grandes — ícone textual, nome, contagem, efeito/tempo e,
## desabilitado, o motivo escrito no próprio cartão (o jogador não
## precisa tocar pra descobrir por que não dá). A HUD só apresenta:
## toque emite sobrevivencia_pressionado(id) e o gameplay usa/
## fabrica e devolve o estado em atualizar_painel_sobrevivencia().
## PROCESS_MODE_ALWAYS: funciona com o jogo pausado mesmo se o pai
## não for ALWAYS (mesmo desenho do painel de acessibilidade).
func criar_painel_sobrevivencia() -> VBoxContainer:
	var painel := VBoxContainer.new()
	painel.name = "PainelSobrevivencia"
	painel.process_mode = Node.PROCESS_MODE_ALWAYS
	painel.add_theme_constant_override("separation", 10)
	painel.add_child(_rotulo_opcao("Sobrevivência"))
	var registro: Dictionary = {"barras": {}, "cartoes": {},
		"aviso": null}
	# Corpo: uma barra fina por necessidade, número à direita.
	for def: Dictionary in BARRAS_SOBREVIVENCIA:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		painel.add_child(linha)
		var nome := Label.new()
		nome.text = String(def["nome"])
		nome.custom_minimum_size = Vector2(148, 0)
		nome.add_theme_font_size_override("font_size", 21)
		nome.add_theme_color_override("font_color",
			Color(0.88, 0.85, 0.79))
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(nome)
		var barra := ProgressBar.new()
		barra.min_value = 0.0
		barra.max_value = 100.0
		barra.value = 0.0
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(0, 10)
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fundo_barra := StyleBoxFlat.new()
		fundo_barra.bg_color = Color(1, 1, 1, 0.13)
		fundo_barra.set_corner_radius_all(5)
		var fill_barra := StyleBoxFlat.new()
		fill_barra.bg_color = def["cor"]
		fill_barra.set_corner_radius_all(5)
		barra.add_theme_stylebox_override("background", fundo_barra)
		barra.add_theme_stylebox_override("fill", fill_barra)
		linha.add_child(barra)
		var valor := Label.new()
		valor.text = "—"
		valor.custom_minimum_size = Vector2(52, 0)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		valor.add_theme_font_size_override("font_size", 21)
		valor.add_theme_color_override("font_color",
			Color(0.95, 0.93, 0.88))
		valor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(valor)
		(registro["barras"] as Dictionary)[String(def["chave"])] = {
			"barra": barra, "valor": valor, "fill": fill_barra,
			"cor": def["cor"]}
	# Grade 2×3: 2×207+10 = 424, a largura útil da pausa rolável.
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	painel.add_child(grade)
	for def: Dictionary in CARTOES_SOBREVIVENCIA:
		grade.add_child(_criar_cartao_sobrevivencia(def, registro))
	# Resultado do último uso/fabricação (ou estado do corpo): linha
	# reservada, pra grade não pular quando o texto entra/sai.
	var aviso := Label.new()
	aviso.name = "AvisoSobrevivencia"
	aviso.text = ""
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size = Vector2(0, 26)
	aviso.add_theme_font_size_override("font_size", 21)
	aviso.add_theme_color_override("font_color",
		Color(0.9, 0.88, 0.82))
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(aviso)
	registro["aviso"] = aviso
	_paineis_sobrevivencia.append(registro)
	# Painel novo já nasce no último estado conhecido (pausa
	# remontada não volta pro "—" se o gameplay já atualizou).
	if not _sobrevivencia_estado.is_empty():
		var estado: Dictionary = _sobrevivencia_estado
		_sobrevivencia_estado = {}
		atualizar_painel_sobrevivencia(estado)
	return painel


## Cartão de uso/crafting: botão grande (207×120 ≈ 79pt de altura no
## iPhone 13 horizontal) com o conteúdo em rótulos por cima — nome
## e contagem na primeira linha, efeito/tempo na segunda, motivo
## na terceira (reservada: habilitado não encolhe o cartão).
func _criar_cartao_sobrevivencia(def: Dictionary,
		registro: Dictionary) -> Button:
	if _estilo_cartao_normal == null:
		_estilo_cartao_normal = _estilo(
			Color(0.05, 0.05, 0.06, 0.78), 14, Color(1, 1, 1, 0.28), 1)
		_estilo_cartao_hover = _estilo(
			Color(0.12, 0.1, 0.07, 0.88), 14, Color(1.0, 0.85, 0.55, 0.8), 2)
		_estilo_cartao_pressionado = _estilo(
			Color(0.38, 0.26, 0.1, 0.95), 14, Color(1.0, 0.82, 0.42, 1.0), 3)
		_estilo_cartao_foco = _estilo(
			Color(0, 0, 0, 0), 14, Color(1.0, 0.95, 0.8, 0.95), 3)
		_estilo_cartao_desabilitado = _estilo(
			Color(0.03, 0.03, 0.04, 0.55), 14, Color(1, 1, 1, 0.12), 1)
	var id: String = String(def["id"])
	var botao := Button.new()
	botao.name = "Cartao_" + id
	botao.custom_minimum_size = Vector2(207, 120)
	botao.focus_mode = Control.FOCUS_ALL
	botao.add_theme_stylebox_override("normal", _estilo_cartao_normal)
	botao.add_theme_stylebox_override("hover", _estilo_cartao_hover)
	botao.add_theme_stylebox_override("pressed",
		_estilo_cartao_pressionado)
	botao.add_theme_stylebox_override("focus", _estilo_cartao_foco)
	botao.add_theme_stylebox_override("disabled",
		_estilo_cartao_desabilitado)
	botao.disabled = true  # até o gameplay dizer o estado real
	botao.pressed.connect(
		func() -> void: sobrevivencia_pressionado.emit(id))
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 10.0
	caixa.offset_right = -10.0
	caixa.offset_top = 9.0
	caixa.offset_bottom = -9.0
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 2)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botao.add_child(caixa)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	topo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(topo)
	var chip := PanelContainer.new()
	var estilo_chip := StyleBoxFlat.new()
	estilo_chip.bg_color = def["cor"]
	estilo_chip.set_corner_radius_all(8)
	chip.add_theme_stylebox_override("panel", estilo_chip)
	chip.custom_minimum_size = Vector2(30, 30)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(chip)
	var icone := Label.new()
	icone.text = String(def["icone"])
	icone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icone.add_theme_font_size_override("font_size", 21)
	icone.add_theme_color_override("font_color", Color.WHITE)
	icone.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.55))
	icone.add_theme_constant_override("shadow_offset_x", 1)
	icone.add_theme_constant_override("shadow_offset_y", 1)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(icone)
	var nome := Label.new()
	nome.text = String(def["nome"])
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.add_theme_font_size_override("font_size", 19)
	nome.add_theme_constant_override("outline_size", 3)
	nome.add_theme_color_override("font_outline_color",
		Color(0.96, 0.94, 0.89, 0.35))
	nome.add_theme_color_override("font_color", Color(0.96, 0.94, 0.89))
	nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(nome)
	var contagem := Label.new()
	contagem.text = ""
	contagem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contagem.add_theme_font_size_override("font_size", 22)
	contagem.add_theme_color_override("font_color",
		Color(1.0, 0.85, 0.55))
	contagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(contagem)
	var efeito := Label.new()
	efeito.text = String(def["efeito"])
	efeito.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	efeito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	efeito.add_theme_font_size_override("font_size", 18)
	efeito.add_theme_color_override("font_color",
		Color(0.8, 0.77, 0.7))
	efeito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(efeito)
	var motivo := Label.new()
	motivo.text = "Indisponível"
	motivo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	motivo.custom_minimum_size = Vector2(0, 23)
	motivo.add_theme_font_size_override("font_size", 18)
	motivo.add_theme_color_override("font_color",
		Color(1.0, 0.62, 0.5))
	motivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(motivo)
	(registro["cartoes"] as Dictionary)[id] = {
		"botao": botao, "caixa": caixa,
		"contagem": contagem, "motivo": motivo}
	return botao


## Estado novo do painel (evento: abrir a pausa, usar, fabricar —
## nunca por frame). Chaves ausentes mantêm o valor anterior;
## repetido com o mesmo estado normalizado é no-op total.
##   dados = {saude: 72, fome: 40, sede: 18, contaminacao: 30,
##     itens: {kit_medico: {quantidade: 1, disponivel: true},
##             fabricar_kit: {disponivel: false,
##                            motivo: "Falta álcool ×1"}},
##     aviso: "Kit aplicado — cura e limpa ao longo de 12s."}
## disponivel ausente = quantidade > 0; motivo ausente num cartão
## desabilitado vira "Nada na mochila." (uso) — nunca silêncio.
func atualizar_painel_sobrevivencia(dados: Dictionary) -> void:
	var estado: Dictionary = _sobrevivencia_estado.duplicate(true)
	for def: Dictionary in BARRAS_SOBREVIVENCIA:
		var chave: String = String(def["chave"])
		if dados.has(chave):
			estado[chave] = clampi(
				int(round(float(dados[chave]))), 0, 100)
	if dados.has("aviso"):
		estado["aviso"] = String(dados["aviso"])
	var itens: Dictionary = estado.get("itens", {})
	if dados.get("itens") is Dictionary:
		for id: String in dados["itens"]:
			var bruto: Variant = dados["itens"][id]
			if not (bruto is Dictionary):
				continue
			var qtd: int = maxi(int(bruto.get("quantidade", 0)), 0)
			var disponivel: bool = bool(bruto.get(
				"disponivel", qtd > 0))
			var motivo: String = String(bruto.get("motivo", ""))
			if not disponivel and motivo == "":
				motivo = "Faltam ingredientes." \
					if id.begins_with("fabricar") \
					else "Nada na mochila."
			itens[id] = {"quantidade": qtd,
				"disponivel": disponivel, "motivo": motivo}
	estado["itens"] = itens
	if estado == _sobrevivencia_estado:
		return  # mesmo estado: nenhum nó tocado
	_sobrevivencia_estado = estado
	var vivos: Array[Dictionary] = []
	for registro: Dictionary in _paineis_sobrevivencia:
		if _aplicar_estado_sobrevivencia(registro, estado):
			vivos.append(registro)
	_paineis_sobrevivencia = vivos


## Aplica o estado num painel; false = painel liberado (podar).
## Texto/cor só mudam quando o valor muda (balde inteiro).
func _aplicar_estado_sobrevivencia(registro: Dictionary,
		estado: Dictionary) -> bool:
	var algum_vivo: bool = false
	var barras: Dictionary = registro["barras"]
	for chave: String in barras:
		var refs: Dictionary = barras[chave]
		var barra: Variant = refs["barra"]
		if not is_instance_valid(barra):
			continue
		algum_vivo = true
		if not estado.has(chave):
			continue
		var pct: int = int(estado[chave])
		if int(barra.value) != pct:
			barra.value = pct
		var rotulo: Variant = refs["valor"]
		var texto: String = "%d" % pct
		if is_instance_valid(rotulo) and rotulo.text != texto:
			rotulo.text = texto
		# Alerta sem depender só de cor fina: número avermelha junto.
		var alerta: bool = pct >= 60 if chave == "contaminacao" \
			else pct < 25
		var cor: Color = Color(0.88, 0.36, 0.26) if alerta \
			else refs["cor"]
		var fill: StyleBoxFlat = refs["fill"]
		if fill.bg_color != cor:
			fill.bg_color = cor
		if is_instance_valid(rotulo):
			var cor_numero: Color = Color(1.0, 0.62, 0.5) \
				if alerta else Color(0.95, 0.93, 0.88)
			if rotulo.get_theme_color("font_color") != cor_numero:
				rotulo.add_theme_color_override(
					"font_color", cor_numero)
	var itens: Dictionary = estado.get("itens", {})
	var cartoes: Dictionary = registro["cartoes"]
	for id: String in cartoes:
		var refs_c: Dictionary = cartoes[id]
		var botao: Variant = refs_c["botao"]
		if not is_instance_valid(botao):
			continue
		algum_vivo = true
		if not itens.has(id):
			continue
		var item: Dictionary = itens[id]
		var disponivel: bool = bool(item["disponivel"])
		if botao.disabled == disponivel:
			botao.disabled = not disponivel
		var caixa: Variant = refs_c["caixa"]
		if is_instance_valid(caixa):
			# Desabilitado esmaece o conteúdo inteiro, mas o motivo
			# continua legível (0,62, não some).
			var alfa: float = 1.0 if disponivel else 0.62
			# Onda 31: alfa exato (1,0/0,62) assentado nao
			# paga approx por item de fabricacao.
			if caixa.modulate.a == alfa:
				escritas_evitadas31 += 1
			elif not is_equal_approx(caixa.modulate.a, alfa):
				caixa.modulate.a = alfa
		var contagem: Variant = refs_c["contagem"]
		if is_instance_valid(contagem):
			# Fabricar não tem contagem própria (o efeito já diz o
			# rendimento); uso mostra "×n" mesmo zerado.
			var texto_qtd: String = "" \
				if id.begins_with("fabricar") \
				else "×%d" % int(item["quantidade"])
			if contagem.text != texto_qtd:
				contagem.text = texto_qtd
		var motivo: Variant = refs_c["motivo"]
		if is_instance_valid(motivo):
			var texto_motivo: String = "" if disponivel \
				else String(item["motivo"])
			if motivo.text != texto_motivo:
				motivo.text = texto_motivo
	var aviso: Variant = registro["aviso"]
	if is_instance_valid(aviso):
		algum_vivo = true
		var texto_aviso: String = String(estado.get("aviso", ""))
		if aviso.text != texto_aviso:
			aviso.text = texto_aviso
	return algum_vivo


## "Falta pano ×1 e álcool ×2" a partir do falta de
## inventario.receitas()/fabricar() ({item: quanto falta}).
## Puro/estático, testável headless; {} vira "".
static func motivo_falta(falta: Dictionary) -> String:
	var partes: Array[String] = []
	for item: String in falta:
		var qtd: int = int(falta[item])
		if qtd > 0:
			partes.append("%s ×%d" % [
				String(NOMES_ITENS.get(item, item)), qtd])
	if partes.is_empty():
		return ""
	return "Falta " + " e ".join(partes) + "."


# ============================================================ SISTEMAS
## Saúde/ferimento: linha só aparece machucado pra cima; a barrinha
## acompanha a fração em % inteiro (balde: chamada repetida com o
## mesmo valor é no-op, sem montar texto à toa).
func definir_saude(fracao: float, nivel: String) -> void:
	var pct: int = clampi(int(round(clampf(fracao, 0.0, 1.0) * 100.0)), 0, 100)
	if pct == _saude_pct and nivel == _ferimento:
		return
	# Perf (onda 16): so a mudanca conta escrita (o dedup
	# acima ja segurava; agora o QA mede a escrita real).
	escritas_hud += 1
	_saude_pct = pct
	_ferimento = nivel
	if _linha_ferimento == null:
		return  # antes do montar(): _montar_status reaplica
	var mostrar: bool = nivel != "inteiro"
	_linha_ferimento.visible = mostrar
	_barra_saude_fundo.visible = mostrar
	if mostrar:
		# Número junto do nome: "Ferido · 62%" se lê sem estimar a
		# barrinha (Frente BT).
		_linha_ferimento.text = "%s · %d%%" % [{
			"machucado": "Machucado", "grave": "Ferido",
			"critico": "Ferido grave"}.get(nivel, "Machucado"), pct]
		_barra_saude.size.x = 172.0 * float(pct) / 100.0
		_barra_saude.color = (Color(0.95, 0.55, 0.10, 0.95) \
			if nivel == "critico" else Color(0.20, 0.55, 0.95, 0.9)) \
			if _daltonismo else (Color(0.85, 0.3, 0.22, 0.95) \
			if nivel == "critico" else Color(0.8, 0.52, 0.28, 0.9))
	_acordar()
	_posicionar()


## Contaminação: linha só fora do limpo; máscara equipada aparece
## junto (o jogador sabe por que a faixa parou de subir).
func definir_contaminacao(fracao: float, faixa: String) -> void:
	var pct: int = clampi(int(round(clampf(fracao, 0.0, 1.0) * 100.0)), 0, 100)
	if pct == _contam_pct and faixa == _contam_faixa:
		return
	escritas_hud += 1  # QA perf onda 16: so a mudanca
	# Pulso breve só quando a faixa PIORA pra contaminado/crítico
	# (mesma leitura do pulso de dano; tick de % não pulsa).
	var ordem: Dictionary = {"limpo": 0, "exposto": 1,
		"contaminado": 2, "critico": 3}
	if int(ordem.get(faixa, 0)) > int(ordem.get(_contam_faixa, 0)) \
			and int(ordem.get(faixa, 0)) >= 2:
		_status_pulso = 1.0
		_acordar()
	_contam_pct = pct
	_contam_faixa = faixa
	_atualizar_linha_contam()


func _atualizar_linha_contam() -> void:
	if _linha_contam == null:
		return
	var mostrar: bool = _contam_faixa != "limpo"
	_linha_contam.visible = mostrar
	_barra_contam_fundo.visible = mostrar
	if mostrar:
		_linha_contam.text = "%s · %d%%" % [{
			"exposto": "Exposto à radiação",
			"contaminado": "Contaminado",
			"critico": "Contaminação crítica"}.get(_contam_faixa, "Exposto"),
			_contam_pct] + (" · máscara" if _mascara else "")
		_barra_contam.size.x = 172.0 * float(_contam_pct) / 100.0
		_barra_contam.color = (Color(0.95, 0.55, 0.10, 0.95) \
			if _contam_faixa == "critico" \
			else Color(0.85, 0.75, 0.15, 0.9)) if _daltonismo \
			else (Color(0.85, 0.45, 0.25, 0.95) \
			if _contam_faixa == "critico" \
			else Color(0.62, 0.78, 0.38, 0.9))
	_acordar()
	_posicionar()


## Arma/munição: "Pistola  6 / 12", faca só o nome, recarga e pente
## vazio viram estado do texto (sem ícone piscando). "" esconde.
func definir_arma(nome: String, no_pente: int = 0, reserva: int = 0) -> void:
	if nome == _arma and no_pente == _arma_pente \
			and reserva == _arma_reserva and _arma_estado == "":
		return
	escritas_hud += 1  # QA perf onda 16: so a mudanca
	_arma = nome
	_arma_pente = no_pente
	_arma_reserva = reserva
	_arma_estado = ""
	_atualizar_linha_arma()


func _atualizar_linha_arma() -> void:
	if _linha_arma == null:
		return
	_linha_arma.visible = _arma != ""
	if _arma != "":
		var bonito: String = _arma.capitalize()
		if _arma_estado == "recarregando":
			_linha_arma.text = bonito + " · recarregando…"
		elif _arma == "faca":
			_linha_arma.text = bonito
		elif _arma_estado == "sem_municao" or _arma_pente <= 0:
			_linha_arma.text = "%s  0 / %d" % [bonito, _arma_reserva]
		else:
			_linha_arma.text = "%s  %d / %d" % [bonito, _arma_pente, _arma_reserva]
		_linha_arma.add_theme_color_override("font_color",
			Color(1.0, 0.62, 0.5) if (_arma != "faca" and _arma_pente <= 0)
			else Color(0.93, 0.91, 0.86))
	_acordar()
	_posicionar()


## Liga nos sinais do estado_jogador (sistemas/estado_jogador.gd):
## sincroniza uma vez e depois só reage a evento — nenhum sistema é
## lido por frame. Religar troca as conexões sem duplicar.
func ligar_sistemas(estado_jogador: RefCounted) -> void:
	if estado_jogador == null:
		return
	_desligar_sistemas()
	_sis_saude = estado_jogador.get("saude")
	_sis_radiacao = estado_jogador.get("radiacao")
	_sis_inventario = estado_jogador.get("inventario")
	_conectar_sistemas()
	_sincronizar_sistemas()


func _pares_sistemas() -> Array:
	return [
		[_sis_saude, "ferimento_mudou", _ao_ferimento_mudou],
		[_sis_saude, "dano_recebido", _ao_dano_recebido],
		[_sis_saude, "curado", _ao_curado],
		[_sis_radiacao, "nivel_mudou", _ao_contam_nivel],
		[_sis_radiacao, "faixa_mudou", _ao_contam_faixa],
		[_sis_inventario, "arma_trocada", _ao_arma_trocada],
		[_sis_inventario, "disparou", _ao_disparou],
		[_sis_inventario, "sem_municao", _ao_sem_municao],
		[_sis_inventario, "recarga_iniciada", _ao_recarga_iniciada],
		[_sis_inventario, "recarga_concluida", _ao_recarga_concluida],
		[_sis_inventario, "item_mudou", _ao_item_mudou],
		[_sis_inventario, "mascara_mudou", _ao_mascara_mudou],
	]


## Conecta sem duplicar (religar/_enter_tree repetido é no-op).
## nivel_mudou dispara a cada tick de exposição: o handler só age
## quando o % inteiro ou a faixa mudam (balde, sem texto).
func _conectar_sistemas() -> void:
	for par: Array in _pares_sistemas():
		var fonte: RefCounted = par[0]
		if fonte != null and not fonte.is_connected(String(par[1]), par[2]):
			fonte.connect(String(par[1]), par[2])


## Desconecta mantendo as referências: sair da árvore não pode
## deixar sinal de sistema chamando HUD fora da cena; voltar
## religa (_conectar_sistemas) e ressincroniza o que mudou fora.
func _desconectar_sistemas() -> void:
	for par: Array in _pares_sistemas():
		var fonte: RefCounted = par[0]
		if fonte != null and fonte.is_connected(String(par[1]), par[2]):
			fonte.disconnect(String(par[1]), par[2])


func _desligar_sistemas() -> void:
	_desconectar_sistemas()
	_sis_saude = null
	_sis_radiacao = null
	_sis_inventario = null


## Leitura única do estado vigente (ligar e voltar pra árvore);
## valores iguais caem no no-op de balde dos definir_*.
func _sincronizar_sistemas() -> void:
	if _sis_saude != null:
		definir_saude(float(_sis_saude.call("fracao")),
			String(_sis_saude.call("nivel_ferimento")))
	if _sis_radiacao != null:
		definir_contaminacao(float(_sis_radiacao.call("nivel")) / 100.0,
			String(_sis_radiacao.call("faixa")))
	if _sis_inventario != null:
		var mascara: bool = bool(_sis_inventario.call("mascara_equipada"))
		if mascara != _mascara:
			_mascara = mascara
			_atualizar_linha_contam()
		_ao_arma_trocada(String(_sis_inventario.call("arma_equipada")))


func _ao_ferimento_mudou(nivel: String) -> void:
	# Transição pra grave/crítico: pulso + vibração curta (rara).
	if nivel != _ferimento and (nivel == "grave" or nivel == "critico"):
		_status_pulso = 1.0
		_acordar()
		_vibrar_transicao_grave()
	if _sis_saude != null:
		definir_saude(float(_sis_saude.call("fracao")), nivel)


func _ao_dano_recebido(_quantidade: float, _fonte: String) -> void:
	_status_pulso = 1.0
	_acordar()
	if _sis_saude != null:
		definir_saude(float(_sis_saude.call("fracao")),
			String(_sis_saude.call("nivel_ferimento")))


func _ao_curado(_quantidade: float) -> void:
	if _sis_saude != null:
		definir_saude(float(_sis_saude.call("fracao")),
			String(_sis_saude.call("nivel_ferimento")))


func _ao_contam_nivel(nivel: float, faixa: String) -> void:
	definir_contaminacao(nivel / 100.0, faixa)


func _ao_contam_faixa(faixa: String, _efeito: String) -> void:
	if faixa == "critico" and _contam_faixa != "critico":
		_vibrar_transicao_grave()
	definir_contaminacao(float(_contam_pct) / 100.0, faixa)


func _ao_arma_trocada(arma: String) -> void:
	if _sis_inventario == null or arma == "":
		definir_arma(arma)
		return
	definir_arma(arma, int(_sis_inventario.call("municao_no_pente", arma)),
		int(_sis_inventario.call("municao_reserva", arma)))


func _ao_disparou(arma: String, municao_restante: int) -> void:
	var reserva: int = int(_sis_inventario.call("municao_reserva", arma)) \
		if _sis_inventario != null else _arma_reserva
	definir_arma(arma, municao_restante, reserva)


func _ao_sem_municao(arma: String) -> void:
	_status_pulso = 1.0
	_arma = arma
	_arma_pente = 0
	_arma_estado = "sem_municao"
	_atualizar_linha_arma()


func _ao_recarga_iniciada(arma: String, _duracao: float) -> void:
	_arma = arma
	_arma_estado = "recarregando"
	_atualizar_linha_arma()


func _ao_recarga_concluida(arma: String, no_pente: int) -> void:
	var reserva: int = int(_sis_inventario.call("municao_reserva", arma)) \
		if _sis_inventario != null else _arma_reserva
	definir_arma(arma, no_pente, reserva)


func _ao_item_mudou(item: String, _quantidade: int) -> void:
	# Só munição da arma equipada interessa pro painel (reserva).
	if _arma == "" or _arma == "faca" or _sis_inventario == null:
		return
	if not item.begins_with("municao_"):
		return
	definir_arma(_arma, _arma_pente,
		int(_sis_inventario.call("municao_reserva", _arma)))


func _ao_mascara_mudou(equipada: bool) -> void:
	if equipada == _mascara:
		return
	_mascara = equipada
	_atualizar_linha_contam()


# ============================================================ WHATSAPP
func mostrar_whatsapp(nome_contato: String, mensagens: Array = [], duracao: float = 0.0) -> void:
	if not _montada:
		return
	_acordar()
	_rolagem_whats_geracao += 1  # rolagem da conversa anterior não vale mais
	_definir_contato(nome_contato)
	for filho: Node in _whats_lista.get_children():
		filho.queue_free()
	_ultima_msg_whats = ""
	_whats_alvo = 1.0
	_whats_painel.visible = true
	for item: Variant in mensagens:
		if item is Dictionary:
			var d: Dictionary = item as Dictionary
			adicionar_mensagem_whatsapp(String(d.get("remetente", nome_contato)), String(d.get("texto", "")), bool(d.get("minha", false)))
		else:
			var m: RegExMatch = _regex_fala.search(String(item))
			if m != null:
				adicionar_mensagem_whatsapp(m.get_string(1), m.get_string(2), m.get_string(1) == "MARLEY")
			else:
				adicionar_mensagem_whatsapp(nome_contato, String(item), false)
	_whats_fechar_em = duracao if duracao > 0.0 else -1.0
	_posicionar()


func _definir_contato(nome: String) -> void:
	# "KAICK" da legenda vira "Kaick" no cabeçalho.
	var bonito: String = nome.capitalize()
	_whats_nome.text = bonito
	_whats_avatar.text = bonito.substr(0, 1).to_upper()


func adicionar_mensagem_whatsapp(remetente: String, texto: String, minha: bool = false) -> void:
	if not _montada:
		return
	_acordar()
	if _whats_alvo < 0.5:
		_whats_alvo = 1.0
		_whats_painel.visible = true
		if not minha:
			_definir_contato(remetente)
	elif not minha and _whats_nome.text == "":
		_definir_contato(remetente)
	var bolha := PanelContainer.new()
	bolha.add_theme_stylebox_override("panel", _estilo(Color(0.0, 0.36, 0.30) if minha else Color(0.12, 0.17, 0.20), 12))
	bolha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bolha.size_flags_horizontal = Control.SIZE_SHRINK_END if minha else Control.SIZE_SHRINK_BEGIN
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", 23)
	rotulo.add_theme_color_override("font_color", Color(0.93, 0.95, 0.96))
	rotulo.custom_minimum_size.x = clampf(float(texto.length()) * 13.5, 72.0, 252.0)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bolha.add_child(rotulo)
	_whats_lista.add_child(bolha)
	# Teto de bolhas: conversa longa nao acumula centenas de
	# controles (layout/memoria); as mais velhas saem.
	while _whats_lista.get_child_count() > MAX_BOLHAS_WHATS:
		var velha: Node = _whats_lista.get_child(0)
		_whats_lista.remove_child(velha)
		velha.queue_free()
	_pedir_rolagem_whatsapp()
	_posicionar()


## Rola pro fim depois do layout da bolha nova (deferred + 1 frame,
## mesmo tempo de antes). Sem await na HUD: o pedido viaja numa
## lambda que só captura weakref+geração — se a cena for liberada
## no meio, a lambda acorda, não acha a HUD e morre em silêncio
## (antes: call_deferred+await retomava fora da árvore e
## get_tree() nulo virava SCRIPT ERROR). Geração nova (mensagem
## seguinte, fechar, sair da árvore) invalida pedido velho, então
## rajada de mensagens rola uma vez só, pela última.
func _pedir_rolagem_whatsapp() -> void:
	if not _montada or not is_inside_tree():
		return
	_rolagem_whats_geracao += 1
	var geracao: int = _rolagem_whats_geracao
	var fraca: WeakRef = weakref(self)
	var agendar := func() -> void:
		var hud: Variant = fraca.get_ref()
		if hud != null:
			hud.call("_ligar_rolagem_whatsapp", geracao)
	agendar.call_deferred()


func _ligar_rolagem_whatsapp(geracao: int) -> void:
	if geracao != _rolagem_whats_geracao or not is_inside_tree() \
			or _whats_rolagem == null:
		return
	var arvore: SceneTree = get_tree()
	if arvore == null:
		return
	var fraca: WeakRef = weakref(self)
	var rolar := func() -> void:
		var hud: Variant = fraca.get_ref()
		if hud != null:
			hud.call("_aplicar_rolagem_whatsapp", geracao)
	arvore.process_frame.connect(rolar, CONNECT_ONE_SHOT)


func _aplicar_rolagem_whatsapp(geracao: int) -> void:
	if geracao != _rolagem_whats_geracao or not is_inside_tree() \
			or not is_instance_valid(_whats_rolagem):
		return
	var barra_v: VScrollBar = _whats_rolagem.get_v_scroll_bar()
	if barra_v != null:
		_whats_rolagem.scroll_vertical = int(barra_v.max_value)


func fechar_whatsapp() -> void:
	_rolagem_whats_geracao += 1  # cancela rolagem pendente
	_ultima_msg_whats = ""
	if _whats_alvo <= 0.0 and _whats_fechar_em < 0.0:
		return  # já fechado: repetido não acorda a HUD assentada
	_whats_alvo = 0.0
	_whats_fechar_em = -1.0
	_acordar()


func whatsapp_aberto() -> bool:
	return _whats_alvo > 0.5


func mostrar_notificacao(nome: String, texto: String,
		duracao: float = 4.0, prioridade: int = 0) -> void:
	if not _montada:
		return
	_acordar()
	# 445: dedup (mesmo texto nao entra 2x) + fila por prioridade
	# (checkpoint/importante fura a fila do trivial, teto 3 fica).
	if _notif_alvo > 0.5 and _notif_texto.text == texto:
		return
	for item_fila: Dictionary in _fila_notif:
		if String(item_fila["texto"]) == texto:
			return
	if _notif_alvo > 0.5:
		if _fila_notif.size() < 3:
			var entrada: Dictionary = {
				"nome": "WhatsApp · " + nome.capitalize(),
				"texto": texto, "duracao": duracao,
				"prioridade": prioridade}
			var pos_ins: int = _fila_notif.size()
			for i: int in _fila_notif.size():
				if prioridade > int(_fila_notif[i].get(
						"prioridade", 0)):
					pos_ins = i
					break
			_fila_notif.insert(pos_ins, entrada)
		return
	_notif_nome.text = "WhatsApp · " + nome.capitalize()
	_notif_texto.text = texto
	_notif_alvo = 1.0
	_notif_painel.visible = true
	_notif_fechar_em = duracao
	_posicionar()


func _unhandled_input(event: InputEvent) -> void:
	if not _montada or not is_inside_tree():
		return
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return
	var metade: float = viewport.get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		var no_lado_analogico: bool = toque.position.x > metade \
			if _analogico_canhoto else toque.position.x < metade
		if toque.pressed and no_lado_analogico and _toque_id == -1:
			_toque_id = toque.index
			_origem = toque.position
			_atual = toque.position
			_analogico.queue_redraw()
		elif (not toque.pressed or toque.canceled) \
				and toque.index == _toque_id:
			_soltar_analogico()
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if arrasto.index == _toque_id:
			# Origem flutuante: dedo alem do raio arrasta a base junto
			# (sem travar no teto nem perder a direcao ao girar).
			var desloc: Vector2 = arrasto.position - _origem
			if desloc.length() > 74.0:
				_origem = arrasto.position - desloc.limit_length(74.0)
				desloc = arrasto.position - _origem
			_atual = _origem + desloc.limit_length(74.0)
			var vetor: Vector2 = vetor_analogico(
				(desloc / 70.0).limit_length(1.0))
			if is_instance_valid(marley) and vetor.distance_squared_to(_ultimo_vetor) > 0.000001:
				_ultimo_vetor = vetor
				marley.set("direcao_analogico", vetor)
			_analogico.queue_redraw()


func definir_letterbox(ligado: bool) -> void:
	var alvo: float = 1.0 if ligado else 0.0
	# Onda 33: letterbox assentado exato (0/1) nao
	# paga os 2 is_equal_approx do repetido.
	if alvo == _letterbox_alvo and _letterbox_t == alvo:
		escritas_evitadas33 += 1
		return
	if is_equal_approx(alvo, _letterbox_alvo) \
			and is_equal_approx(_letterbox_t, alvo):
		return  # repetido assentado não acorda a HUD
	# Perf (onda 12): so a mudanca de verdade conta
	# escrita; o assentado acima nao acorda nem conta.
	escritas_hud += 1
	_letterbox_alvo = alvo
	_acordar()


func definir_fade(alfa: float) -> void:
	alfa = clampf(alfa, 0.0, 1.0)
	# Onda 33: fade assentado exato idem, sem approx.
	if alfa == _fade_alfa and (_tween_fade == null \
			or not _tween_fade.is_valid()):
		escritas_evitadas33 += 1
		return
	if is_equal_approx(alfa, _fade_alfa) \
			and (_tween_fade == null or not _tween_fade.is_valid()):
		return
	escritas_hud += 1  # QA perf onda 12
	_fade_alfa = alfa
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	_tween_fade = null
	if _fade != null:  # antes do montar() só guarda; montar aplica
		_fade.color = Color(0, 0, 0, alfa)


func definir_flash(alfa: float) -> void:
	alfa = clampf(alfa, 0.0, 1.0)
	# Onda 33: flash assentado exato idem, sem approx.
	if alfa == _flash_alfa and (_tween_flash == null \
			or not _tween_flash.is_valid()):
		escritas_evitadas33 += 1
		return
	if is_equal_approx(alfa, _flash_alfa) \
			and (_tween_flash == null or not _tween_flash.is_valid()):
		return
	escritas_hud += 1  # QA perf onda 12
	_flash_alfa = alfa
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	_tween_flash = null
	if _flash != null:  # antes do montar() só guarda; montar aplica
		_flash.color = Color(1.0, 0.98, 0.92, alfa)


func animar_fade(alfa_alvo: float, duracao: float = 0.6) -> void:
	alfa_alvo = clampf(alfa_alvo, 0.0, 1.0)
	# Repetido pro mesmo alvo (tween a caminho ou já assentado) é
	# no-op: não reinicia a animação por baixo do jogador.
	# Onda 35: alvo exato assentado nao paga os
	# 2 is_equal_approx do repetido.
	if alfa_alvo == _fade_alfa and (_fade == null \
			or (_tween_fade != null and _tween_fade.is_valid()) \
			or _fade.color.a == alfa_alvo):
		escritas_evitadas35 += 1
		return
	if is_equal_approx(alfa_alvo, _fade_alfa) and (_fade == null \
			or (_tween_fade != null and _tween_fade.is_valid()) \
			or is_equal_approx(_fade.color.a, alfa_alvo)):
		return
	_fade_alfa = alfa_alvo
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	_tween_fade = null
	if _fade == null:
		return  # antes do montar(): montar nasce no alfa guardado
	if not is_inside_tree():
		_fade.color = Color(0, 0, 0, _fade_alfa)  # fora da árvore assenta já, sem tween pendente
		return
	_tween_fade = create_tween()
	_tween_fade.tween_property(_fade, "color:a", _fade_alfa, maxf(duracao, 0.01))


func animar_flash(duracao: float = 0.5) -> void:
	# Flash repetido é evento novo (outra explosão): reinicia de
	# propósito, diferente do fade. Antes do montar()/fora da
	# árvore não há o que piscar — assenta em zero, sem tween.
	if _flash == null or not is_inside_tree():
		_flash_alfa = 0.0
		if _flash != null:
			_flash.color = Color(1.0, 0.98, 0.92, 0.0)
		return
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	# 451: reduzir flash limita o pico (explosao sem estrobo).
	var cfg_f: Node = _config()
	var pico: float = 0.35 if cfg_f != null \
		and "reduzir_flash" in cfg_f \
		and bool(cfg_f.get("reduzir_flash")) else 1.0
	_flash.color = Color(1.0, 0.98, 0.92, pico)
	_flash_alfa = 0.0
	_tween_flash = create_tween()
	_tween_flash.tween_property(_flash, "color:a", 0.0,
		maxf(duracao, 0.01) * (1.6 if pico < 1.0 else 1.0))


## 439: direcao de quem fala (-1 esquerda, 0 frente, 1 direita),
## so aparece com a opcao de acessibilidade ligada (Config).
func definir_direcao_fala(direcao: float) -> void:
	var nova: float = clampf(direcao, -1.0, 1.0)
	# Onda 35: direcao exata repetida nao paga
	# signf/absf nem reescreve o rotulo.
	if nova == _direcao_fala and _direcao_rotulo != null \
			and _direcao_rotulo.visible == (_direcao_ligada \
				and _legenda_alvo > 0.5) \
			and escritas_hud > 0:
		escritas_evitadas35 += 1
		return
	# Perf (onda 9): direcao assentada nao reescreve o
	# rotulo nem suja o canvas (chamada por fala/frame).
	if _direcao_rotulo != null \
			and signf(nova) == signf(_direcao_fala) \
			and (absf(nova) > 0.33) == (absf(_direcao_fala) > 0.33) \
			and _direcao_rotulo.visible == (_direcao_ligada \
				and _legenda_alvo > 0.5):
		_direcao_fala = nova
		return
	_direcao_fala = nova
	if _direcao_rotulo == null:
		return
	escritas_hud += 1
	_direcao_rotulo.text = "◀" if _direcao_fala < -0.33 else \
		("▶" if _direcao_fala > 0.33 else "●")
	_direcao_rotulo.visible = _direcao_ligada \
		and _legenda_alvo > 0.5
	_posicionar()


## 440: som ambiente legendado ([porta rangendo a esquerda]) com
## direcao opcional; expira sozinho, nao rouba a legenda de fala.
func mostrar_som_ambiente(texto: String, direcao: float = 0.0,
		duracao: float = 2.8) -> void:
	if _som_rotulo == null or texto == "":
		return
	var bucket: int = -1 if direcao < -0.33 else \
		(1 if direcao > 0.33 else 0)
	# Onda 35: mesmo som/direcao assentado renova o
	# expira sem montar a string do rotulo de novo
	# (bucket guardado da escrita anterior).
	if texto == _som_texto and texto != "" \
			and bucket == _som_direcao_bucket \
			and _som_rotulo.visible == _direcao_ligada:
		escritas_evitadas35 += 1
		_som_restante = maxf(duracao, 0.5)
		return
	var seta: String = "◀ " if bucket < 0 else \
		("▶ " if bucket > 0 else "")
	# Perf (onda 10): mesmo som assentado nao reescreve
	# o rotulo nem reposiciona; so renova o expira.
	if texto == _som_texto \
			and _som_rotulo.visible == _direcao_ligada \
			and _som_rotulo.text == seta + "[" + texto + "]":
		_som_direcao_bucket = bucket
		_som_restante = maxf(duracao, 0.5)
		return
	escritas_hud += 1
	_som_direcao_bucket = bucket
	_som_texto = texto
	_som_rotulo.text = seta + "[" + texto + "]"
	_som_rotulo.visible = _direcao_ligada
	_som_restante = maxf(duracao, 0.5)
	_acordar()
	_posicionar()


## 441: progresso de acao segurada 0..1 (-1 esconde).
func definir_interacao_progresso(fracao: float) -> void:
	# Perf (onda 10): progresso assentado nao reescreve
	# a barra nem reposiciona (chamada por frame).
	# Onda 34: fracao exata repetida nao paga approx.
	if _progresso_interagir != null \
			and (fracao == _progresso_fracao
				or is_equal_approx(fracao,
					_progresso_fracao)) \
			and _progresso_interagir.visible == (fracao >= 0.0
				and _botao_interagir.visible):
		if fracao == _progresso_fracao:
			escritas_evitadas34 += 1
		return
	_progresso_fracao = fracao
	if _progresso_interagir == null:
		return
	escritas_hud += 1
	_progresso_interagir.visible = fracao >= 0.0 \
		and _botao_interagir.visible
	_progresso_interagir.value = clampf(fracao, 0.0, 1.0)
	_posicionar()


## 442: analogico canhoto (lado direito; camera vai pro esquerdo).
func definir_analogico_canhoto(canhoto: bool) -> void:
	# Perf (onda 14): canhoto assentado nao solta o
	# analogico nem redesenha (opcao reaplicada por cena
	# derrubava o dedo no meio do arraste).
	if canhoto == _analogico_canhoto and escritas_hud > 0:
		return
	_analogico_canhoto = canhoto
	escritas_hud += 1
	_soltar_analogico()
	if _analogico != null:
		_analogico.queue_redraw()


## 443: opacidade geral da HUD (objetivo/status/botoes/examinar);
## legenda nao entra (leitura nao se sacrifica).
func definir_hud_opacidade(valor: float) -> void:
	# Perf (onda 11): opacidade assentada nao acorda.
	var nova_opacidade: float = clampf(valor, 0.55, 1.0)
	# Onda 34: opacidade exata repetida idem.
	if (nova_opacidade == _hud_opacidade
				or is_equal_approx(nova_opacidade,
					_hud_opacidade)) \
			and escritas_hud > 0:
		if nova_opacidade == _hud_opacidade:
			escritas_evitadas34 += 1
		return
	_hud_opacidade = nova_opacidade
	escritas_hud += 1
	_acordar()


## 444: tempo minimo de leitura de uma fala (diretor usa p/ nao
## cortar legenda curta demais; nao muda texto nem intervalo).
static func tempo_minimo_legenda(texto: String) -> float:
	var limpo: String = texto.strip_edges()
	return clampf(0.9 + float(limpo.length()) / 17.0, 1.2, 7.0)


## 446: estado digitando do WhatsApp (pontos animados no _process).
func definir_whats_digitando(digitando: bool) -> void:
	# Perf (onda 14): digitando assentado nao reseta o
	# relogio/pontos nem reescreve o status (legenda
	# reaplica por fala; os pontos nunca avancavam).
	if digitando == _whats_digitando and escritas_hud > 0:
		return
	_whats_digitando = digitando
	escritas_hud += 1
	_whats_digitando_t = 0.0
	_whats_digitando_pontos = 0  # forca a 1a escrita (onda 5)
	if _whats_status != null and not digitando:
		_whats_status.text = "online"
	_acordar()


## 447: examinar com distancia (formata e esmaece longe).
func definir_examinar_distancia(texto: String, distancia_m: float) -> void:
	# Perf (onda 11): mesmo texto e mesma distancia
	# exibida (0,1 m) nao reescrevem nem acordam a HUD
	# (exploracao chama por scan andando devagar).
	var dist_exibida: float = snappedf(
		maxf(distancia_m, 0.0), 0.1)
	if texto != "" and distancia_m >= 0.0 \
			and _examinar_texto == "%s · %.1fm" % [texto,
				dist_exibida]:
		_examinar_dist_m = distancia_m
		return
	_examinar_dist_m = distancia_m
	if texto == "":
		definir_examinar("")
		return
	definir_examinar("%s · %.1fm" % [texto,
		maxf(distancia_m, 0.0)] if distancia_m >= 0.0 else texto)
	_acordar()


## 449: paleta daltonismo das barras (azul/laranja/amarelo, nao
## vermelho-verde) reaplicando o estado atual.
func definir_modo_daltonismo(ligado: bool) -> void:
	# Perf (onda 14): daltonismo assentado nao reaplica
	# saude/contaminacao (opcao reaplicada por cena).
	if ligado == _daltonismo and escritas_hud > 0:
		return
	_daltonismo = ligado
	escritas_hud += 1
	var pct_s: int = _saude_pct
	_saude_pct = -1
	definir_saude(float(maxi(pct_s, 0)) / 100.0, _ferimento)
	_atualizar_linha_contam()


## 450: modo foco (inspecao/janela do cafe): objetivo, status e
## pausa somem; legenda e interagir ficam.
func definir_modo_foco(ativo: bool) -> void:
	# Perf (onda 11): modo foco assentado nao acorda
	# (inspecao/janela chamam por cena/frame).
	if ativo == _modo_foco and escritas_hud > 0:
		return
	_modo_foco = ativo
	escritas_hud += 1
	_acordar()
