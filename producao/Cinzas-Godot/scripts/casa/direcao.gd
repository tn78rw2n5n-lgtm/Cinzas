extends Node3D

enum { NOTICIAS, SOFA, EXPLORAR, JANTAR, VOLTAR, CELULAR, LIVRE }
const INICIO = 16.
const MESA = 334./12.
const FIM = 1187./12.
const SALA_SHIFT = 1.76
const EXPLORATION_POSE_RATE = 30.0
const CLIP = "Uma noite qualquer"
const RESOURCE_PATHS := [
    "res://assets/casa/interior.scn",
    "res://assets/casa/elenco.scn",
    "res://assets/casa/plantao.ogv",
    "res://assets/casa/casa.ogg",
    "res://assets/casa/noite.ogg"
]
var film: AnimationPlayer
@onready var player = $Marley
@onready var cam = $Diretor
@onready var audio = $Trilha
var takes: Array = []
var lines: Array = []
var sala = preload("res://scripts/casa/sala.gd").new()
var phase = NOTICIAS
var clock = 0.
var loop = 0.
var video: VideoStreamPlayer
var video_stream: VideoStream
var audio_casa: AudioStream
var audio_noite: AudioStream
var ui
var paused = false
var dragging = -1
var pad = -1
var origin = Vector2.ZERO
var lens = MeshInstance3D.new()
## Os planos de câmera e a animação do elenco são amostrados a 12 Hz.
## Não é necessário reavaliar AnimationPlayer 60 vezes por segundo.
var _last_pose_sample := -1
var _last_exploration_pose_sample := -1
var _last_camera_sample := -1
var _dialogue_cursor := -1
var _last_direct_time := -INF
var _pose_seek_count := 0
var _camera_update_count := 0
var _sofa_focus_locked := false
var startup_complete := false

func _ready():
    add_child(preload("res://scripts/casa/almofada.gd").new())
    add_child(sala)
    sala.hide()
    if AudioServer.get_bus_index("CasaAmbiencia")>=0: audio.bus = "CasaAmbiencia"
    player.stop()

    lens.mesh = QuadMesh.new()
    lens.mesh.size = Vector2(2.,2.)
    lens.position.z = -1.
    lens.material_override = ShaderMaterial.new()
    lens.material_override.shader = preload("res://scripts/casa/foco.gdshader")
    lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    cam.add_child(lens)
    lens.hide()

    var grade = ColorRect.new()
    grade.material = ShaderMaterial.new()
    grade.material.shader = preload("res://scripts/casa/acabamento.gdshader")
    grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $Interface.add_child(grade)
    grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui = preload("res://scripts/casa/interface.gd").new()
    $Interface.add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    video = VideoStreamPlayer.new()
    video.expand = true
    video.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $Interface.add_child(video)
    $Interface.move_child(video,0)
    video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    video.finished.connect(func():
        if phase == NOTICIAS: cinema(SOFA))

    # A cena principal agora sobe leve. Interior e elenco são pedidos em
    # background e anexados em etapas, com o véu já desenhado.
    ui.set_loading(true)
    await get_tree().process_frame
    # Solicita todos os recursos grandes juntos. A leitura e o parse rodam
    # em background enquanto a cena distribui sua preparação pelos frames.
    for resource_path in RESOURCE_PATHS:
        if not _request_resource_async(resource_path):
            _show_loading_error("Não foi possível solicitar um recurso: " + resource_path)
            return

    var interior_packed: PackedScene = await _wait_resource_async(RESOURCE_PATHS[0]) as PackedScene
    if interior_packed == null:
        _show_loading_error("Não foi possível carregar o interior da casa.")
        return
    var interior := interior_packed.instantiate()
    interior.name = "Interior"
    add_child(interior)
    await get_tree().process_frame

    var cast_packed: PackedScene = await _wait_resource_async(RESOURCE_PATHS[1]) as PackedScene
    if cast_packed == null:
        _show_loading_error("Não foi possível carregar o elenco da cutscene.")
        return
    var cast := cast_packed.instantiate()
    cast.name = "Elenco"
    add_child(cast)
    await get_tree().process_frame

    video_stream = await _wait_resource_async(RESOURCE_PATHS[2]) as VideoStream
    audio_casa = await _wait_resource_async(RESOURCE_PATHS[3]) as AudioStream
    audio_noite = await _wait_resource_async(RESOURCE_PATHS[4]) as AudioStream
    if video_stream == null or audio_casa == null or audio_noite == null:
        _show_loading_error("Um dos recursos de vídeo ou áudio não pôde ser carregado.")
        return
    video.stream = video_stream

    film = cast.get_node_or_null("AnimationPlayer") as AnimationPlayer
    if film == null:
        _show_loading_error("A animação principal do elenco não foi encontrada.")
        return
    takes = cast.get_meta("cameras", [])
    lines = cast.get_meta("falas", [])
    if takes.is_empty() or lines.is_empty() or film.get_animation(CLIP) == null:
        _show_loading_error("Os dados de animação, câmera ou diálogo da cutscene estão incompletos.")
        return

    film.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    film.play(CLIP)
    await offset_sofa_animation()
    film.seek(0.,true)

    var house = get_node_or_null("Ambiente")
    var readiness_frames := 0
    while ((house != null and not house.initialized) or not player.initialized or not sala.initialized) and readiness_frames < 900:
        await get_tree().process_frame
        readiness_frames += 1
    if house == null or not house.initialized or not player.initialized or not sala.initialized:
        _show_loading_error("A preparação da casa excedeu o tempo limite.")
        return
    if house == null or not house.layout_ready:
        _show_loading_error("O layout da casa não foi preparado.")
        return
    if player.initialization_failed or player.rig == null or not player.rig.valid:
        _show_loading_error("O rig ou a biblioteca de locomoção do Marley não passou pela validação.")
        return
    if sala.m == null or sala.q == null or not sala.m.valid or not sala.q.valid:
        _show_loading_error("Um dos rigs da cutscene não passou pela validação.")
        return
    ui.set_loading(false)

    var args = OS.get_cmdline_user_args()
    if "--casa" in args: explore(false)
    elif "--sofa" in args: leave()
    elif "--jantar" in args: cinema(JANTAR)
    else: opening()
    startup_complete = true

func _request_resource_async(path: String) -> bool:
    var request_error := ResourceLoader.load_threaded_request(path, "", true)
    if request_error != OK and request_error != ERR_BUSY:
        push_error("Falha ao solicitar recurso em background: " + path)
        return false
    return true

func _wait_resource_async(path: String) -> Resource:
    var status := ResourceLoader.load_threaded_get_status(path)
    while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        await get_tree().process_frame
        status = ResourceLoader.load_threaded_get_status(path)
    if status != ResourceLoader.THREAD_LOAD_LOADED:
        push_error("Recurso não foi carregado em background: " + path)
        return null
    return ResourceLoader.load_threaded_get(path)

func _show_loading_error(message: String) -> void:
    push_error(message)
    if ui != null:
        ui.set_loading(false)
        ui.set_dialogue("ERRO", message)
    set_process(false)

func offset_sofa_animation():
    var animation = film.get_animation(CLIP)
    for track in animation.get_track_count():
        if animation.track_get_type(track) == Animation.TYPE_POSITION_3D and str(animation.track_get_path(track)).contains("Marley"):
            for key in animation.track_get_key_count(track):
                if animation.track_get_key_time(track,key) > 11.83: continue
                var value: Vector3 = animation.track_get_key_value(track,key)
                value.z += SALA_SHIFT
                animation.track_set_key_value(track,key,value)
        # Processa pequenos lotes: mantém a tela responsiva sem criar
        # uma troca de frame para cada faixa da animação importada.
        if track % 8 == 7:
            await get_tree().process_frame

func opening():
    lens.hide()
    sala.hide()
    phase = NOTICIAS
    player.stop()
    cam.make_current()
    audio.stop()
    ui.clear()
    clock = 0.
    video.show()
    video.play()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func cinema(which):
    phase = which
    $Elenco.show()
    video.stop()
    video.hide()
    player.stop()
    cam.make_current()
    ui.clear()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    clock = INICIO if which == SOFA else MESA
    _last_pose_sample = -1
    _last_camera_sample = -1
    _dialogue_cursor = -1
    _last_direct_time = -INF
    _sofa_focus_locked = false
    marley_at_table(which==JANTAR)
    sala.visible = which==SOFA
    direct(clock)
    audio.stream = audio_casa
    audio.volume_db = 0.
    if DisplayServer.get_name()!="headless": audio.play(clock-INICIO)
    ui.fade(.31)

func marley_at_table(value):
    for obj in $Elenco.get_children():
        if obj is Node3D and "Marley" in str(obj.name): obj.visible = value

func pose(t):
    film.seek(clampf(t-INICIO,0.,FIM-INICIO),true)
    _pose_seek_count += 1
    _last_pose_sample = floori((t-INICIO)*12.+.0001)

func direct(t):
    # A fonte de câmera tem 12 amostras/s. Reavaliar o AnimationPlayer e
    # reatribuir a mesma câmera em cada frame repetia trabalho sem alterar
    # a pose; só fazemos o seek e o corte quando a amostra muda.
    var i = clampi(floori((t-INICIO)*12.+.0001),0,takes.size()-1)
    if i != _last_pose_sample:
        pose(INICIO+i/12.)
    if i != _last_camera_sample:
        var shot = takes[i]
        # Na cena do sofá, sala.intro dirige a câmera continuamente.
        # Aplicar também o take importado sobrescrevia a mesma câmera duas vezes.
        if phase != SOFA:
            cam.position = Vector3(shot[0],shot[1],shot[2] + (SALA_SHIFT if i < 142 else 0.))
            cam.look_at(cam.position+Vector3(shot[3],shot[4],shot[5]))
            cam.fov = rad_to_deg(2.*atan(10.125/shot[6]))
            _camera_update_count += 1
        lens.visible = not OS.has_feature("mobile")
        lens.material_override.set_shader_parameter("foco",shot[7])
        _last_camera_sample = i
    if phase==SOFA:
        sala.intro(t,cam)
        if t>=20.2 and not _sofa_focus_locked:
            lens.material_override.set_shader_parameter("foco",2.)
            _sofa_focus_locked = true

    if t < _last_direct_time:
        _dialogue_cursor = -1
    while _dialogue_cursor + 1 < lines.size() and lines[_dialogue_cursor + 1][0] <= t:
        _dialogue_cursor += 1
    var who := ""
    var caption := ""
    if _dialogue_cursor >= 0:
        var row: Array = lines[_dialogue_cursor]
        if t < row[1]:
            who = str(row[2]).to_upper()
            caption = str(row[3])
    ui.set_dialogue(who, caption)
    _last_direct_time = t

func explore(after):
    lens.hide()
    video.stop()
    video.hide()
    phase = VOLTAR if after else EXPLORAR
    sala.hide()
    $Elenco.show()
    marley_at_table(false)
    clock = 0.
    loop = 57. if after else 13.
    _last_exploration_pose_sample = floori(loop * EXPLORATION_POSE_RATE)
    pose(INICIO + float(_last_exploration_pose_sample) / EXPLORATION_POSE_RATE)
    audio.stream = audio_noite
    audio.stream.loop = true
    audio.volume_db = -17.
    if DisplayServer.get_name()!="headless": audio.play(8.)
    ui.clear()
    ui.set_goal("Volte ao sofá" if after else "Junte-se à família na copa")
    if after: player.start(Vector3(-1.53,.01,1.21),-2.03)
    else: player.start(Vector3(.04,.01,7.69),-.38)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    ui.fade(.44)

func nearby():
    var p = player.position
    var house_environment = get_node_or_null("Ambiente")
    if house_environment != null and house_environment.door_is_near(p):
        return "Fechar a porta" if house_environment.door_open else "Abrir a porta"
    if phase in [EXPLORAR,LIVRE] and p.z<1.75 and p.z> -1.53 and p.x<.36:
        return "Sentar para jantar"
    if phase in [VOLTAR,LIVRE] and p.z>6.79 and abs(p.x)<1.66:
        return "Pegar o celular no sofá"
    if p.z>5.58 and p.z<6.83 and abs(p.x+.73)<.83:
        return "Examinar o farol"
    return ""

func act():
    if paused or ui == null or ui.loading or not player.initialized: return
    if phase in [NOTICIAS,SOFA]: explore(false)
    elif phase==JANTAR: explore(true)
    elif phase==CELULAR: free_play()
    elif nearby() in ["Abrir a porta","Fechar a porta"]:
        var house_environment = get_node_or_null("Ambiente")
        if house_environment != null: house_environment.toggle_door()
    elif nearby()=="Sentar para jantar": cinema(JANTAR)
    elif nearby()=="Pegar o celular no sofá": leave()
    elif nearby()=="Examinar o farol":
        ui.set_detail(4.)
        # O farol e uma miniatura: Marley se abaixa para examiná-lo.
        player.play_mixamo("pegar_objeto_mixamo", 0.22)

func leave():
    phase = CELULAR
    video.hide()
    video.stop()
    cam.make_current()
    player.stop()
    $Elenco.hide()
    sala.show()
    ui.clear()
    ui.fade(.38)
    clock = 0.
    if (not audio.playing or audio.stream != audio_noite) and DisplayServer.get_name()!="headless":
        audio.stream = audio_noite
        audio.stream.loop = true
        audio.volume_db = -17.
        audio.play()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    sala.scene(0.,cam,ui)

func free_play():
    explore(false)
    phase = LIVRE
    ui.set_goal("Explore a casa")

func _process(dt):
    if paused: return
    clock += dt
    ui.tick(dt)
    if phase in [SOFA,JANTAR]:
        if phase==SOFA and clock>=MESA-.08: explore(false)
        elif phase==JANTAR and clock>=FIM: explore(true)
        else: direct(clock)
    elif phase==CELULAR:
        if clock>=sala.duration: free_play()
        else: sala.scene(clock,cam,ui)
    elif phase in [EXPLORAR,VOLTAR,LIVRE]:
        loop += dt
        if loop > 82.7:
            loop = 13.
            _last_exploration_pose_sample = -1
        # A animação do elenco de fundo não precisa de um seek por frame
        # renderizado. Atualizamos em amostras de 30 Hz; o rig controlado
        # pelo jogador continua na cadência física normal.
        var pose_sample := floori(loop * EXPLORATION_POSE_RATE)
        if pose_sample != _last_exploration_pose_sample:
            _last_exploration_pose_sample = pose_sample
            pose(INICIO + float(pose_sample) / EXPLORATION_POSE_RATE)
        ui.set_action(nearby())

func pause_game():
    paused = not paused
    ui.paused = paused
    video.paused = paused
    audio.stream_paused = paused
    var walking = phase in [EXPLORAR,VOLTAR,LIVRE]
    player.set_physics_process(walking and not paused)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if walking and not paused else Input.MOUSE_MODE_VISIBLE
    ui.queue_redraw()

func _unhandled_input(e):
    if ui == null or ui.loading or not player.initialized:
        return
    if (e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed() and not e.is_echo():
        var key = e.keycode if e is InputEventKey else KEY_NONE
        var button = e.button_index if e is InputEventJoypadButton else -1
        if key==KEY_ESCAPE or button==JOY_BUTTON_START: pause_game()
        elif paused and key==KEY_M:
            pause_game()
            opening()
        elif not paused:
            if key==KEY_F6: leave()
            elif key==KEY_F7: cinema(JANTAR)
            elif key==KEY_F8: opening()
            elif key==KEY_TAB or button==JOY_BUTTON_A or (key in [KEY_E,KEY_ENTER] and player.enabled): act()
    if e is InputEventMouseMotion and player.enabled and not paused:
        player.look_by(e.relative*.0026)
    if e is InputEventMouseButton and e.pressed and player.enabled:
        if e.button_index==MOUSE_BUTTON_WHEEL_UP: player.distance=max(1.07,player.distance-.21)
        if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: player.distance=min(3.15,player.distance+.21)
        player.view()
    if e is InputEventScreenTouch and e.device!=-1:
        if e.pressed:
            var area = e.position/ui.size
            if area.y<.14 and area.x>.86 or paused: pause_game()
            elif area.x>.76 and area.y>.72: act()
            elif area.x<.45:
                pad = e.index
                origin = e.position
            else: dragging = e.index
        else:
            if pad==e.index:
                pad = -1
                player.stick = Vector2.ZERO
            if dragging==e.index: dragging = -1
    elif e is InputEventScreenDrag and player.enabled and not paused:
        if e.index==pad: player.stick = ((e.position-origin)/83.).limit_length(1.15)
        if e.index==dragging: player.look_by(e.relative*.005)

func _exit_tree():
    audio.stop()
    video.stop()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

