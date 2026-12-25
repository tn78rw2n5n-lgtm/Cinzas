extends CharacterBody3D

const Rig = preload("res://scripts/casa/rig.gd")
const Gait = preload("res://scripts/casa/passada.gd")
const House = preload("res://scripts/casa/ambiente.gd")
const Mixamo = preload("res://scripts/casa/mixamo.gd")
const PASSO = 1.45
const CORRIDA = 3.35
const FOOT_BONES = [&"LeftFoot", &"RightFoot"]
var rig
var tree: AnimationTree
var pivot: Node3D
var arm: SpringArm3D
var camera: Camera3D
var yaw = 0.
var pitch = -.19
var speed = 0.
var time = 0.
var stick = Vector2.ZERO
var enabled = false
var distance = 2.38
var rest_basis: Basis
var rest_height: float
var mixamo: Node
var giro = 0.
var footstep_player: AudioStreamPlayer3D
var footstep_streams: Dictionary = {}
var step_distance = 0.
var step_index = 0
var initialized := false
var initialization_failed := false
var mixamo_setup_ms := 0.0
var _foot_rest_inverse: Dictionary = {}

func _ready():
    set_physics_process(false)
    # A instância do rig e a auditoria de skin são adiadas até a tela
    # de carregamento estar visível.
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    var cast_wait_frames := 0
    while get_parent().get_node_or_null("Elenco") == null and cast_wait_frames < 900:
        await get_tree().process_frame
        cast_wait_frames += 1
    if get_parent().get_node_or_null("Elenco") == null:
        push_error("Marley: elenco não foi carregado.")
        initialization_failed = true
        initialized = true
        return
    var movement_path := "res://assets/casa/movimento.res"
    var movement_request := ResourceLoader.load_threaded_request(movement_path, "AnimationLibrary", true)
    if movement_request != OK and movement_request != ERR_BUSY:
        push_error("Marley: não foi possível solicitar a biblioteca de locomoção.")
        initialization_failed = true
        initialized = true
        return
    rig = Rig.new("Marley")
    add_child(rig.actor)
    if not rig.valid:
        push_error("Marley: rig inválido; personagem desativado para evitar pose corrompida.")
        hide()
        initialization_failed = true
        initialized = true
        set_physics_process(false)
        return
    rest_basis = rig.actor.basis
    rest_height = rig.actor.position.y
    for foot_bone in FOOT_BONES:
        if rig.original.has(foot_bone):
            _foot_rest_inverse[foot_bone] = rig.original[foot_bone].basis.inverse()
    mixamo = Mixamo.new()
    mixamo.name = "AnimacoesMixamo"
    rig.actor.add_child(mixamo)
    var mixamo_started := Time.get_ticks_usec()
    await mixamo.setup(rig.sk)
    mixamo_setup_ms = float(Time.get_ticks_usec()-mixamo_started)/1000.0
    var player = AnimationPlayer.new()
    player.name = "Locomocao"
    rig.actor.add_child(player)
    var movement_status := ResourceLoader.load_threaded_get_status(movement_path)
    while movement_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        await get_tree().process_frame
        movement_status = ResourceLoader.load_threaded_get_status(movement_path)
    if movement_status != ResourceLoader.THREAD_LOAD_LOADED:
        push_error("Marley: biblioteca de locomoção não foi carregada.")
        initialization_failed = true
        initialized = true
        hide()
        return
    var movement_library := ResourceLoader.load_threaded_get(movement_path) as AnimationLibrary
    if movement_library == null:
        push_error("Marley: biblioteca de locomoção inválida.")
        initialization_failed = true
        initialized = true
        hide()
        return
    player.add_animation_library("",movement_library)
    var space = AnimationNodeBlendSpace1D.new()
    space.min_space = 0.
    space.max_space = CORRIDA
    space.sync = true
    for item in [["Repouso",0.],["Andar",PASSO],["Correr",CORRIDA]]:
        var clip = AnimationNodeAnimation.new()
        clip.animation = item[0]
        space.add_blend_point(clip,item[1])
    tree = AnimationTree.new()
    tree.tree_root = space
    tree.anim_player = ^"../Locomocao"
    tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    rig.actor.add_child(tree)
    tree.active = true
    tree.advance(.001)
    pivot = Node3D.new()
    pivot.name = "Eixo"
    add_child(pivot)
    arm = SpringArm3D.new()
    arm.margin = .12
    arm.spring_length = distance
    arm.shape = SphereShape3D.new()
    arm.shape.radius = .16
    arm.add_excluded_object(get_rid())
    pivot.add_child(arm)
    camera = Camera3D.new()
    camera.near = .039
    camera.far = 45.
    camera.fov = 57.
    arm.add_child(camera)
    if DisplayServer.get_name()!="headless":
        footstep_player = AudioStreamPlayer3D.new()
        footstep_player.name = "Passos"
        footstep_player.max_distance = 12.
        footstep_player.unit_size = 1.2
        footstep_player.volume_db = -17.
        footstep_player.bus = "CasaAmbiencia"
        add_child(footstep_player)
    for surface in ["madeira","ceramica","tapete"]:
        footstep_streams[surface] = House.make_footstep_stream(surface)
    initialized = true
    set_physics_process(false)

func start(pos,ang):
    yaw = ang
    pitch = -.195
    transform = Transform3D(Basis.IDENTITY,pos)
    velocity = Vector3.ZERO
    set_yaw(ang)
    speed = 0.
    time = 0.
    step_distance = 0.
    step_index = 0
    if mixamo != null:
        mixamo.stop_clip(0.12)
    enabled = true
    view()
    show()
    camera.make_current()
    set_physics_process(true)

func stop():
    hide()
    enabled = false
    stick = Vector2.ZERO
    set_physics_process(false)

func set_yaw(angle):
    giro = angle
    rig.actor.basis = Basis(Vector3.UP,angle)*rest_basis

func view():
    pivot.rotation = Vector3(pitch,yaw,0.)
    pivot.position = Vector3(0,1.47,0)+Basis(Vector3.UP,yaw)*Vector3(.23,0,0)
    arm.spring_length = distance

func look_by(delta):
    yaw = wrapf(yaw-delta.x,-PI,PI)
    pitch = clampf(pitch-delta.y,-.86,.48)
    view()

func _physics_process(dt):
    if not enabled: return
    var input = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
        int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
    input += Input.get_vector("ui_left","ui_right","ui_up","ui_down") + stick
    var pad = Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
    if pad.length()>.17: look_by(pad*dt*2.1)
    var analog = Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
    if analog.length()>.18: input += analog
    var run = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0,JOY_BUTTON_LEFT_SHOULDER) or stick.length()>1.04
    # Poses retidas (por exemplo, sentado) cedem quando o jogador volta a andar.
    if mixamo != null and mixamo.is_playing() and not mixamo.is_action_active() and input.length() > 0.08:
        mixamo.stop_clip(0.24)
    var action_locked: bool = mixamo != null and mixamo.is_action_active()
    if action_locked:
        input = Vector2.ZERO
        run = false
    var v = Basis(Vector3.UP,yaw)*Vector3(input.x,0,input.y).limit_length()
    var aim = v*(CORRIDA if run else PASSO)

    if v.length()>.07:
        var goal = atan2(-v.x,-v.z)
        var current = giro
        set_yaw(rotate_toward(current,goal,dt*7.4))
        aim *= clampf(cos(angle_difference(giro,goal))+.09,0.,1.)
    var planar = Vector3(velocity.x,0.,velocity.z).move_toward(aim,dt*(8.3 if v.length()>.1 else 12.))
    velocity = Vector3(planar.x,-.5,planar.z)
    move_and_slide()
    # Tapete da sala. A cápsula continua sobre o piso para não prender na borda.
    rig.actor.position.y = rest_height + House.rug_height(position)
    var actual = get_real_velocity()
    var actual_speed = Vector2(actual.x,actual.z).length()
    update_footsteps(actual_speed,dt)
    animate(actual_speed,dt)
    # Ao encostar a câmera numa parede, evita mostrar o interior da cabeça.
    rig.actor.visible = arm.get_hit_length()>.51
    camera.fov = lerpf(camera.fov,57.+3.*max(0.,speed-PASSO),1.-exp(-5.*dt))


func update_footsteps(actual_speed: float,dt: float):
    if actual_speed < .42:
        step_distance = 0.
        return
    step_distance += actual_speed*dt
    var threshold = 1.08 if actual_speed > 2.15 else .79
    if step_distance < threshold: return
    step_distance = fposmod(step_distance,threshold)
    var surface = "madeira"
    if position.z > 7.05:
        surface = "tapete"
    elif position.z < 2.45:
        surface = "ceramica"
    if DisplayServer.get_name()!="headless":
        footstep_player.stream = footstep_streams[surface]
        footstep_player.pitch_scale = .94 if step_index%2==0 else 1.035
        footstep_player.play()
    step_index += 1

func animate(measured,dt):
    speed = move_toward(speed,clampf(measured,0.,CORRIDA),dt*9.4)
    time += dt
    var step = lerp(Gait.WALK,Gait.RUN,clampf((speed-PASSO)/(CORRIDA-PASSO),0.,1.))
    pose_at(speed,dt*max(.28,speed/step))
    if mixamo != null:
        mixamo.advance(dt)
    var blink = fposmod(time+1.,3.72)
    if DisplayServer.get_name()!="headless":
        rig.face(max(0.,1.-abs(blink-.073)*14.),0.)

func pose_at(rate,delta):
    tree.set("parameters/blend_position",rate)
    tree.advance(delta)
    # A interpolação das rotações pode alongar a passada verticalmente.
    # Projeta a sola após o blend e desloca o quadril sem esticar os ossos.
    var lift = 0.
    var ground = rig.actor.position.y-rest_height
    for key in FOOT_BONES:
        var foot = rig.world(key)
        var rotation_delta = foot.basis * _foot_rest_inverse[key]
        var depth = Gait.sole_projection(rotation_delta.y.y,-rotation_delta.z.y)
        lift = maxf(lift,ground + depth - foot.origin.y)
    if lift>0.: rig.hips(rig.at("Hips")+Vector3.UP*lift)


## API para o diretor: ex. play_mixamo("beber_cafe_mixamo").
## A camada Mixamo entra depois da locomocao e sai em crossfade.
func play_mixamo(clip_name: String, blend: float = 0.18) -> bool:
    if mixamo == null:
        return false
    return mixamo.play_clip(clip_name, blend)

func stop_mixamo(blend: float = 0.2) -> void:
    if mixamo != null:
        mixamo.stop_clip(blend)

func mixamo_disponiveis() -> PackedStringArray:
    if mixamo == null:
        return PackedStringArray()
    return mixamo.available_clips()
