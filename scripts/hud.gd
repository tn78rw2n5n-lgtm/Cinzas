extends CanvasLayer
## HUD discreta: objetivo (canto), legenda de diálogo (embaixo), botão de
## interagir contextual, pausa e analógico virtual na metade esquerda.
## Sem setas gigantes nem marcadores brilhantes — o cenário guia.

signal interagir_pressionado
signal pausa_pressionado

var marley: CharacterBody3D

var _objetivo: Label
var _legenda_fundo: ColorRect
var _legenda: Label
var _botao_interagir: Button
var _analogico: Control
var _barra_cima: ColorRect
var _barra_baixo: ColorRect
var _fade: ColorRect
var _flash: ColorRect
var _toque_id: int = -1
var _origem: Vector2 = Vector2.ZERO
var _atual: Vector2 = Vector2.ZERO


func montar() -> void:
	_objetivo = Label.new()
	_objetivo.position = Vector2(28, 20)
	_objetivo.size = Vector2(760, 70)
	_objetivo.add_theme_font_size_override("font_size", 25)
	_objetivo.add_theme_color_override("font_color", Color(0.93, 0.91, 0.86))
	_objetivo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_objetivo.add_theme_constant_override("shadow_offset_x", 2)
	_objetivo.add_theme_constant_override("shadow_offset_y", 2)
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_objetivo)

	_legenda_fundo = ColorRect.new()
	_legenda_fundo.color = Color(0, 0, 0, 0.55)
	_legenda_fundo.visible = false
	add_child(_legenda_fundo)
	_legenda = Label.new()
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legenda.add_theme_font_size_override("font_size", 29)
	_legenda.add_theme_color_override("font_color", Color(0.96, 0.94, 0.9))
	_legenda.visible = false
	add_child(_legenda)

	_botao_interagir = Button.new()
	_botao_interagir.text = "Interagir"
	_botao_interagir.custom_minimum_size = Vector2(220, 84)
	_botao_interagir.add_theme_font_size_override("font_size", 28)
	_botao_interagir.visible = false
	_botao_interagir.pressed.connect(func() -> void: interagir_pressionado.emit())
	add_child(_botao_interagir)

	var pausa := Button.new()
	pausa.text = "❚❚"
	pausa.custom_minimum_size = Vector2(72, 64)
	pausa.add_theme_font_size_override("font_size", 26)
	pausa.pressed.connect(func() -> void: pausa_pressionado.emit())
	add_child(pausa)
	pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pausa.position = Vector2(-96, 20)

	# Letterbox de cutscene + fade/flash (prólogo, explosão, apagão).
	_barra_cima = ColorRect.new()
	_barra_cima.color = Color.BLACK
	_barra_cima.visible = false
	add_child(_barra_cima)
	_barra_baixo = ColorRect.new()
	_barra_baixo.color = Color.BLACK
	_barra_baixo.visible = false
	add_child(_barra_baixo)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_analogico = Control.new()
	_analogico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_analogico.draw.connect(_desenhar_analogico)
	add_child(_analogico)
	_posicionar()
	get_viewport().size_changed.connect(_posicionar)


func _posicionar() -> void:
	var tam: Vector2 = get_viewport().get_visible_rect().size
	_legenda_fundo.position = Vector2(tam.x * 0.14, tam.y - 168.0)
	_legenda_fundo.size = Vector2(tam.x * 0.72, 128.0)
	_legenda.position = Vector2(tam.x * 0.16, tam.y - 156.0)
	_legenda.size = Vector2(tam.x * 0.68, 108.0)
	_botao_interagir.position = Vector2(tam.x - 270.0, tam.y - 220.0)
	_analogico.size = tam
	var altura_barra: float = tam.y * 0.11
	_barra_cima.position = Vector2.ZERO
	_barra_cima.size = Vector2(tam.x, altura_barra)
	_barra_baixo.position = Vector2(0, tam.y - altura_barra)
	_barra_baixo.size = Vector2(tam.x, altura_barra)
	_fade.size = tam
	_flash.size = tam


func _desenhar_analogico() -> void:
	if _toque_id == -1:
		return
	_analogico.draw_circle(_origem, 74.0, Color(1, 1, 1, 0.10))
	_analogico.draw_arc(_origem, 74.0, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	_analogico.draw_circle(_atual, 34.0, Color(1, 1, 1, 0.30))


func definir_objetivo(texto: String) -> void:
	_objetivo.text = texto


func mostrar_legenda(texto: String) -> void:
	_legenda.text = texto
	_legenda.visible = texto != ""
	_legenda_fundo.visible = texto != ""


func mostrar_interagir(texto: String) -> void:
	_botao_interagir.text = texto
	_botao_interagir.visible = texto != ""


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
			if marley != null:
				marley.set("direcao_analogico", Vector2.ZERO)
			_analogico.queue_redraw()
	elif event is InputEventScreenDrag:
		var arrasto := event as InputEventScreenDrag
		if arrasto.index == _toque_id:
			_atual = _origem + (arrasto.position - _origem).limit_length(74.0)
			var vetor: Vector2 = (arrasto.position - _origem) / 70.0
			if marley != null:
				marley.set("direcao_analogico", vetor.limit_length(1.0))
			_analogico.queue_redraw()


func definir_letterbox(ligado: bool) -> void:
	_barra_cima.visible = ligado
	_barra_baixo.visible = ligado


func definir_fade(alfa: float) -> void:
	_fade.color = Color(0, 0, 0, clampf(alfa, 0.0, 1.0))


func definir_flash(alfa: float) -> void:
	_flash.color = Color(1.0, 0.98, 0.92, clampf(alfa, 0.0, 1.0))
