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
##   animar_fade(alfa_alvo, duracao := 0.6) / animar_flash(duracao := 0.5)
##     (definir_fade/definir_flash continuam imediatos e vencem o tween)

## Separação apresentação/estado: a HUD só LÊ o que o gameplay manda
## (texto/objetivo/letterbox/fade) e emite sinais de toque; quem decide
## gameplay é o gameplay/diretor (inclusive os intervalos entre falas:
## aqui a legenda só entra/sai com fade quando mandam). A única escrita
## pra fora é direcao_analogico no Marley (é o controle, não decisão).
## Chamadas repetidas com o mesmo valor são no-op (o gameplay chama
## mostrar_interagir/definir_fade por frame) e o _process dorme
## quando nada está animando.

signal interagir_pressionado
signal pausa_pressionado

var marley: CharacterBody3D

const CORES_FALA: Dictionary = {
	"MARLEY": "#ffd98a", "AMARIC": "#ffb37a", "MARQUISE": "#f2a7c3",
	"JOSIAS": "#a8d8a8", "DONA MARTA": "#d8b8f0", "KAICK": "#8ad8ff",
}

var _objetivo_painel: PanelContainer
var _objetivo: Label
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
var _tween_fade: Tween
var _tween_flash: Tween
var _interagir_texto: String = ""
var _largura_objetivo: float = -1.0  # cache: medir fonte é caro e o texto muda pouco
var _ultimo_vetor: Vector2 = Vector2.ZERO
var _fade_alfa: float = 0.0
var _flash_alfa: float = 0.0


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
	_regex_fala = RegEx.new()
	_regex_fala.compile("(?s)^([A-ZÁÉÍÓÚÂÊÔÃÕÇ][A-ZÁÉÍÓÚÂÊÔÃÕÇ ]{1,23}):\\s+(.*)$")
	# Objetivo discreto com fundo (legível sobre céu claro e rua clara).
	_objetivo_painel = PanelContainer.new()
	_objetivo_painel.add_theme_stylebox_override("panel", _estilo(Color(0.02, 0.02, 0.03, 0.48), 10, Color(1, 0.85, 0.55, 0.35), 1))
	_objetivo_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objetivo_painel.modulate.a = 0.0
	add_child(_objetivo_painel)
	_objetivo = Label.new()
	_objetivo.add_theme_font_size_override("font_size", 24)
	_objetivo.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_objetivo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_objetivo.add_theme_constant_override("shadow_offset_x", 2)
	_objetivo.add_theme_constant_override("shadow_offset_y", 2)
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_legenda.add_theme_font_size_override("normal_font_size", 29)
	_legenda.add_theme_font_size_override("bold_font_size", 29)
	_legenda.add_theme_font_size_override("italics_font_size", 27)
	_legenda.add_theme_color_override("default_color", Color(0.97, 0.95, 0.91))
	_legenda.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_legenda.add_theme_constant_override("shadow_offset_x", 2)
	_legenda.add_theme_constant_override("shadow_offset_y", 2)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda_painel.add_child(_legenda)
	_montar_whatsapp()
	_montar_notificacao()
	# Botão interagir/pular: grande pro dedo, contraste alto.
	_botao_interagir = Button.new()
	_botao_interagir.text = "Interagir"
	_botao_interagir.custom_minimum_size = Vector2(248, 88)
	_botao_interagir.add_theme_font_size_override("font_size", 28)
	_botao_interagir.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	_botao_interagir.add_theme_stylebox_override("normal", _estilo(Color(0.05, 0.05, 0.06, 0.78), 16, Color(1.0, 0.8, 0.45, 0.85), 2))
	_botao_interagir.add_theme_stylebox_override("hover", _estilo(Color(0.12, 0.1, 0.07, 0.88), 16, Color(1.0, 0.85, 0.55, 1.0), 2))
	_botao_interagir.add_theme_stylebox_override("pressed", _estilo(Color(0.35, 0.24, 0.1, 0.92), 16, Color(1.0, 0.9, 0.65, 1.0), 2))
	_botao_interagir.visible = false
	_botao_interagir.pressed.connect(func() -> void: interagir_pressionado.emit())
	add_child(_botao_interagir)
	_pausa = Button.new()
	_pausa.text = "❚❚"
	_pausa.custom_minimum_size = Vector2(76, 64)
	_pausa.add_theme_font_size_override("font_size", 25)
	_pausa.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_pausa.add_theme_stylebox_override("normal", _estilo(Color(0.03, 0.03, 0.04, 0.55), 12, Color(1, 1, 1, 0.25), 1))
	_pausa.add_theme_stylebox_override("pressed", _estilo(Color(0.2, 0.16, 0.1, 0.85), 12, Color(1.0, 0.85, 0.55, 0.9), 1))
	_pausa.pressed.connect(func() -> void: pausa_pressionado.emit())
	add_child(_pausa)
	_analogico = Control.new()
	_analogico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_analogico.draw.connect(_desenhar_analogico)
	add_child(_analogico)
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
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_posicionar()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_posicionar)
	else:
		call_deferred("_ligar_viewport")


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


func _ligar_viewport() -> void:
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_posicionar):
		get_viewport().size_changed.connect(_posicionar)
	_posicionar()


func _altura_letterbox(tam: Vector2) -> float:
	# Suaviza a entrada/saída das barras (ease nas pontas).
	var t: float = _letterbox_t * _letterbox_t * (3.0 - 2.0 * _letterbox_t)
	return tam.y * 0.11 * t


func _posicionar() -> void:
	if _objetivo_painel == null or get_viewport() == null:
		return
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var barra: float = _altura_letterbox(tam)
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
	_objetivo_painel.position = Vector2(22, barra + 16.0)
	if _largura_objetivo < 0.0:
		_largura_objetivo = _largura_texto(_objetivo_texto, 24)
	_objetivo.custom_minimum_size.x = clampf(_largura_objetivo, 0.0, tam.x * 0.54)
	_objetivo_painel.reset_size()
	var pausa_tam: Vector2 = _pausa.get_combined_minimum_size().max(Vector2(76, 64))
	_pausa.size = pausa_tam
	# Em cutscene a pausa vai pra esquerda (objetivo some e o painel de
	# mensagens ocupa a direita).
	var pausa_x: float = 22.0 if _letterbox_alvo > 0.5 else tam.x - 22.0 - pausa_tam.x
	_pausa.position = Vector2(pausa_x, barra + 16.0)
	# Legenda acima da barra de baixo, largura de cinema.
	var largura_legenda: float = minf(tam.x * 0.74, 1020.0)
	_legenda.custom_minimum_size.x = largura_legenda - 36.0
	_legenda_painel.reset_size()
	var legenda_y: float = tam.y - barra - 18.0 - _legenda_painel.size.y
	_legenda_painel.position = Vector2((tam.x - _legenda_painel.size.x) * 0.5, legenda_y)
	# Interagir/pular: canto inferior direito, acima da legenda se houver.
	# Usa o tamanho mínimo real (tema pode crescer o botão além de 88px).
	var btn_tam: Vector2 = _botao_interagir.get_combined_minimum_size().max(Vector2(248, 88))
	var interagir_y: float = tam.y - barra - 20.0 - btn_tam.y
	if _legenda_painel.visible:
		interagir_y = minf(interagir_y, legenda_y - 14.0 - btn_tam.y)
	_botao_interagir.size = btn_tam
	_botao_interagir.position = Vector2(tam.x - 26.0 - btn_tam.x, interagir_y)
	# WhatsApp: painel à direita, entre as barras, com respiro pro botão.
	var whats_largura: float = minf(392.0, tam.x * 0.36)
	var whats_altura: float = maxf(240.0, tam.y - barra * 2.0 - 168.0)
	var deslize: float = (1.0 - _whats_t) * (whats_largura + 48.0)
	_whats_painel.size = Vector2(whats_largura, whats_altura)
	_whats_painel.position = Vector2(tam.x - whats_largura - 24.0 + deslize, barra + 16.0)
	# Notificação: banner no topo, desliza pra baixo.
	var notif_largura: float = minf(560.0, tam.x * 0.58)
	_notif_painel.size = Vector2(notif_largura, 86)
	_notif_painel.position = Vector2((tam.x - notif_largura) * 0.5, barra + 14.0 - (1.0 - _notif_t) * 120.0)
	_analogico.queue_redraw()


func _largura_texto(texto: String, fonte: int) -> float:
	if texto == "":
		return 0.0
	var f: Font = _objetivo.get_theme_font("font")
	return f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x


## Reativa o _process (dorme quando tudo assentou: sem animação,
## sem timer, sem fade pendente — zero custo por frame parado).
func _acordar() -> void:
	set_process(true)


func _process(delta: float) -> void:
	var sujo: bool = false
	if not is_equal_approx(_letterbox_t, _letterbox_alvo):
		_letterbox_t = move_toward(_letterbox_t, _letterbox_alvo, delta * 1.7)
		sujo = true
	if not is_equal_approx(_whats_t, _whats_alvo):
		_whats_t = move_toward(_whats_t, _whats_alvo, delta * 3.2)
		_whats_painel.visible = _whats_t > 0.01
		sujo = true
	if not is_equal_approx(_notif_t, _notif_alvo):
		_notif_t = move_toward(_notif_t, _notif_alvo, delta * 3.6)
		_notif_painel.visible = _notif_t > 0.01
		sujo = true
	if _whats_fechar_em > 0.0:
		_whats_fechar_em -= delta
		if _whats_fechar_em <= 0.0:
			fechar_whatsapp()
	if _notif_fechar_em > 0.0:
		_notif_fechar_em -= delta
		if _notif_fechar_em <= 0.0:
			_notif_alvo = 0.0
	# Objetivo some no letterbox (cutscene) e volta depois, sem perder texto.
	var objetivo_alvo: float = 1.0 if (_objetivo_texto != "" and _letterbox_alvo < 0.5) else 0.0
	_objetivo_alfa = move_toward(_objetivo_alfa, objetivo_alvo, delta * 3.0)
	_objetivo_painel.modulate.a = _objetivo_alfa
	# Entra em ~0,2s, sai em ~0,15s; só esconde de vez no fim do fade.
	var velocidade_legenda: float = 5.0 if _legenda_alvo > _legenda_alfa else 7.0
	_legenda_alfa = move_toward(_legenda_alfa, _legenda_alvo, delta * velocidade_legenda)
	_legenda_painel.modulate.a = _legenda_alfa
	if _legenda_alvo <= 0.0 and _legenda_alfa <= 0.01 and _legenda_painel.visible:
		_legenda_painel.visible = false
		_posicionar()
	_interagir_alfa = move_toward(_interagir_alfa, 1.0 if _botao_interagir.visible else 0.0, delta * 6.0)
	_botao_interagir.modulate.a = _interagir_alfa
	if sujo:
		_posicionar()
	# Assentou tudo? Dorme até a próxima chamada da API/toque.
	if is_equal_approx(_letterbox_t, _letterbox_alvo) \
			and is_equal_approx(_whats_t, _whats_alvo) \
			and is_equal_approx(_notif_t, _notif_alvo) \
			and _whats_fechar_em <= 0.0 and _notif_fechar_em <= 0.0 \
			and is_equal_approx(_objetivo_alfa, objetivo_alvo) \
			and is_equal_approx(_legenda_alfa, _legenda_alvo) \
			and is_equal_approx(_interagir_alfa, 1.0 if _botao_interagir.visible else 0.0):
		set_process(false)


func _desenhar_analogico() -> void:
	if get_viewport() == null:
		return
	var tam: Vector2 = get_viewport().get_visible_rect().size
	if _toque_id == -1:
		# Dica discreta de onde o analógico nasce (some em cutscene e
		# quando a legenda ocupa o rodapé).
		if _letterbox_alvo > 0.5 or _legenda_painel.visible:
			return
		var centro := Vector2(126.0, tam.y - _altura_letterbox(tam) - 126.0)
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
	_objetivo_texto = texto
	_largura_objetivo = -1.0
	_objetivo.text = texto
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


func mostrar_legenda(texto: String) -> void:
	# Mesma legenda de novo (ex.: chamada por frame) não reinicia o
	# fade nem troca o texto por baixo do jogador.
	if texto != "" and texto == _legenda_texto:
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
			_whats_status.text = "digitando…" if cabecalho.contains("digitando") else "online"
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
	var m2: RegExMatch = _regex_fala.search(texto)
	if m2 != null:
		var nome2: String = m2.get_string(1)
		var cor: String = String(CORES_FALA.get(nome2, "#ffe9b0"))
		_legenda.text = "[center][color=%s][b]%s[/b][/color]  %s[/center]" % [cor, nome2, _escapar_bbcode(m2.get_string(2))]
	elif texto.begins_with("["):
		# Rubrica de cena: itálico, tom mais baixo que a fala.
		_legenda.text = "[center][i][color=#d8d0be]%s[/color][/i][/center]" % _escapar_bbcode(texto)
	else:
		_legenda.text = "[center]%s[/center]" % _escapar_bbcode(texto)
	_legenda_texto = texto
	_legenda_alvo = 1.0
	_legenda_alfa = minf(_legenda_alfa, 0.15)  # entra esmaecendo, sem salto
	_legenda_painel.modulate.a = _legenda_alfa
	_legenda_painel.visible = true
	_posicionar()


func mostrar_interagir(texto: String) -> void:
	if texto == _interagir_texto:
		return  # gameplay chama por frame: sem relayout à toa
	_interagir_texto = texto
	_botao_interagir.text = texto
	_botao_interagir.visible = texto != ""
	if texto != "":
		_interagir_alfa = maxf(_interagir_alfa, 0.3)
	_acordar()
	_posicionar()


# ============================================================ WHATSAPP
func mostrar_whatsapp(nome_contato: String, mensagens: Array = [], duracao: float = 0.0) -> void:
	_acordar()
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
	call_deferred("_rolar_whatsapp")
	_posicionar()


func _rolar_whatsapp() -> void:
	await get_tree().process_frame
	var barra_v: VScrollBar = _whats_rolagem.get_v_scroll_bar()
	_whats_rolagem.scroll_vertical = int(barra_v.max_value)


func fechar_whatsapp() -> void:
	_acordar()
	_whats_alvo = 0.0
	_whats_fechar_em = -1.0
	_ultima_msg_whats = ""


func whatsapp_aberto() -> bool:
	return _whats_alvo > 0.5


func mostrar_notificacao(nome: String, texto: String, duracao: float = 4.0) -> void:
	_acordar()
	_notif_nome.text = "WhatsApp · " + nome.capitalize()
	_notif_texto.text = texto
	_notif_alvo = 1.0
	_notif_painel.visible = true
	_notif_fechar_em = duracao
	_posicionar()


func _unhandled_input(event: InputEvent) -> void:
	var metade: float = get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		if toque.pressed and toque.position.x < metade and _toque_id == -1:
			_toque_id = toque.index
			_origem = toque.position
			_atual = toque.position
			_analogico.queue_redraw()
		elif not toque.pressed and toque.index == _toque_id:
			_toque_id = -1
			_ultimo_vetor = Vector2.ZERO
			if marley != null:
				marley.set("direcao_analogico", Vector2.ZERO)
			_analogico.queue_redraw()
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if arrasto.index == _toque_id:
			_atual = _origem + (arrasto.position - _origem).limit_length(74.0)
			var vetor: Vector2 = ((arrasto.position - _origem) / 70.0).limit_length(1.0)
			if marley != null and vetor.distance_squared_to(_ultimo_vetor) > 0.000001:
				_ultimo_vetor = vetor
				marley.set("direcao_analogico", vetor)
			_analogico.queue_redraw()


func definir_letterbox(ligado: bool) -> void:
	_letterbox_alvo = 1.0 if ligado else 0.0
	_acordar()


func definir_fade(alfa: float) -> void:
	alfa = clampf(alfa, 0.0, 1.0)
	if is_equal_approx(alfa, _fade_alfa) \
			and (_tween_fade == null or not _tween_fade.is_valid()):
		return
	_fade_alfa = alfa
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	_fade.color = Color(0, 0, 0, alfa)


func definir_flash(alfa: float) -> void:
	alfa = clampf(alfa, 0.0, 1.0)
	if is_equal_approx(alfa, _flash_alfa) \
			and (_tween_flash == null or not _tween_flash.is_valid()):
		return
	_flash_alfa = alfa
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	_flash.color = Color(1.0, 0.98, 0.92, alfa)


func animar_fade(alfa_alvo: float, duracao: float = 0.6) -> void:
	if _tween_fade != null and _tween_fade.is_valid():
		_tween_fade.kill()
	_tween_fade = create_tween()
	_fade_alfa = clampf(alfa_alvo, 0.0, 1.0)
	_tween_fade.tween_property(_fade, "color:a", _fade_alfa, maxf(duracao, 0.01))


func animar_flash(duracao: float = 0.5) -> void:
	if _tween_flash != null and _tween_flash.is_valid():
		_tween_flash.kill()
	_flash.color = Color(1.0, 0.98, 0.92, 1.0)
	_flash_alfa = 0.0
	_tween_flash = create_tween()
	_tween_flash.tween_property(_flash, "color:a", 0.0, maxf(duracao, 0.01))
