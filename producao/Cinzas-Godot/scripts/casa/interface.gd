extends Control
var messages = []
var who = ""
var caption = ""
var goal = ""
var action = ""
var paused = false
var loading = false
var detail = 0.
var elapsed = 0.
var veil = 0.
var life = 1.
var _redraw_accumulator := 0.0
var touch = OS.has_feature("mobile")
const AMBER = Color("f2c78b")
const WHITE = Color("fff6e4")
const INK = Color(.025,.035,.038,.84)

func _ready():
    mouse_filter = MOUSE_FILTER_IGNORE

func clear():
    messages = []
    goal = ""
    caption = ""
    who = ""
    action = ""
    elapsed = 0.
    detail = 0.
    queue_redraw()

func fade(seconds):
    life = seconds
    veil = life
    _redraw_accumulator = 0.0
    queue_redraw()

func set_dialogue(new_who: String, new_caption: String, new_messages: Array = []) -> void:
    if who == new_who and caption == new_caption and messages == new_messages:
        return
    who = new_who
    caption = new_caption
    messages = new_messages
    queue_redraw()

func set_goal(value: String) -> void:
    if goal == value:
        return
    goal = value
    queue_redraw()

func set_loading(value: bool) -> void:
    if loading == value:
        return
    loading = value
    queue_redraw()

func set_action(value: String) -> void:
    if action == value:
        return
    action = value
    queue_redraw()

func set_detail(seconds: float) -> void:
    detail = maxf(0.0, seconds)
    queue_redraw()

func tick(dt):
    var previous_elapsed := elapsed
    var animated := veil > 0.0 or detail > 0.0
    elapsed += dt
    detail = maxf(0.0, detail - dt)
    veil = maxf(0.0, veil - dt)
    if animated:
        _redraw_accumulator += dt
        if _redraw_accumulator >= 1.0 / 30.0:
            _redraw_accumulator = fposmod(_redraw_accumulator, 1.0 / 30.0)
            queue_redraw()
    elif goal != "" and previous_elapsed < 10.0 and elapsed >= 10.0:
        queue_redraw()

func write(s,x,y,pt,tint,center=false,bold=false):
    var f = ThemeDB.fallback_font
    if bold: f = get_theme_font("bold_font","RichTextLabel")
    if center: x -= f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x*.5
    var at = Vector2(round(x),round(y))
    draw_string_outline(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,5,Color(0,0,0,.62))
    draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,tint)

func _draw():
    var w = size.x
    var h = size.y
    if goal=="" and not loading:
        draw_rect(Rect2(0,0,w,16),Color.BLACK)
        draw_rect(Rect2(0,h-16,w,16),Color.BLACK)
    if goal!="":
        if elapsed<10. or action=="":
            draw_rect(Rect2(37,36,3,49),AMBER)
            write("ARACAJU   /   SERGIPE",55,51,14,AMBER,false,true)
            write(goal,54,80,22,WHITE)
        if elapsed<7. and not touch and action=="":
            write("WASD   mover      Mouse   olhar      Shift   correr      Esc   pausa",40,h-33,16,WHITE)
        if touch: write("Ⅱ",w-53,50,25,WHITE)
        if action!="":
            var text = ("Toque" if touch else ("A" if Input.get_connected_joypads().size() else "E"))
            var width = ThemeDB.fallback_font.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
            draw_rect(Rect2(w-width-124,h-93,width+86,55),INK)
            write(text,w-width-92,h-59,16,AMBER,true,true)
            write(action,w-width-55,h-59,20,WHITE)
        if detail>0.:
            write("Miniatura do Farol de Sergipe",w*.5,h-119,23,WHITE,true)
    elif caption!="":
        var rows = caption.split("\n")
        var y = h-61-33*(rows.size()-1)
        write(who,w*.5,y-34,17,AMBER,true,true)
        for row in rows:
            write(row,w*.5,y,27,WHITE,true,true)
            y+=33.
    if not messages.is_empty():
        var mx = 38.
        var count = min(5,messages.size())
        draw_rect(Rect2(mx,55,396,63+count*54),Color(.038,.069,.078,.916))
        draw_rect(Rect2(mx,55,4,49),AMBER)
        write("KAICK",mx+25,87,17,WHITE,false,true)
        write("mensagens",mx+261,87,15,AMBER)
        for i in count:
            var row = messages[messages.size()-count+i]
            var mine = row[0]=="MARLEY"
            var pt = 16 if row[1].length()<36 else 14
            var wide = ThemeDB.fallback_font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+28
            var left = mx+396-wide-16 if mine else mx+17
            draw_rect(Rect2(left,111+54*i,wide,39),Color("18554d") if mine else Color("2a383e"))
            write(row[1],left+14,136+54*i,pt,WHITE)
    if veil>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,veil/life))
    if paused or loading:
        draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.017,.023,.91))
        write("Carregando…" if loading else "Pausa",w*.5,h*.45,34,WHITE,true,true)
        if paused:
            write("Toque para voltar" if touch else "Esc   continuar      M   reiniciar prólogo",w*.5,h*.55,18,AMBER,true)
            if not touch: write("Tab   pular cena      F6   sofá      F7   jantar      F8   prólogo",w*.5,h*.62,17,WHITE,true)

