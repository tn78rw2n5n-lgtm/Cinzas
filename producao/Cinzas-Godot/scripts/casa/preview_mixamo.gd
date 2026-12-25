extends Node3D

const Rig = preload("res://scripts/casa/rig.gd")
const Mixamo = preload("res://scripts/casa/mixamo.gd")

var rig
var animation_layer: Node
var camera: Camera3D
var label: Label
var clips := PackedStringArray()
var index := 0
var clock := 0.0
var segment_length := 4.5

func _ready() -> void:
    rig = Rig.new("Marley")
    add_child(rig.actor)
    if not rig.valid:
        push_error("Preview Mixamo: rig do Marley invalido; auditoria visual cancelada.")
        set_process(false)
        return

    animation_layer = Mixamo.new()
    animation_layer.name = "AnimacoesMixamo"
    rig.actor.add_child(animation_layer)
    animation_layer.setup(rig.sk)
    clips = animation_layer.available_clips()

    var floor := MeshInstance3D.new()
    var floor_mesh := PlaneMesh.new()
    floor_mesh.size = Vector2(6.0, 6.0)
    floor.mesh = floor_mesh
    floor.position.y = -0.018
    var floor_material := StandardMaterial3D.new()
    floor_material.albedo_color = Color(0.075, 0.085, 0.10)
    floor_material.roughness = 0.92
    floor.material_override = floor_material
    add_child(floor)

    var light := DirectionalLight3D.new()
    light.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-28.0), 0.0)
    light.light_energy = 1.25
    add_child(light)

    var fill := OmniLight3D.new()
    fill.position = Vector3(-2.0, 2.4, 1.4)
    fill.light_energy = 0.55
    fill.omni_range = 7.0
    add_child(fill)

    camera = Camera3D.new()
    camera.position = Vector3(0.0, 1.48, 3.65)
    camera.fov = 38.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 1.02, 0.0))
    camera.make_current()

    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_COLOR
    environment.environment.background_color = Color(0.035, 0.045, 0.06)
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color(0.52, 0.57, 0.66)
    environment.environment.ambient_light_energy = 0.72
    add_child(environment)

    var canvas := CanvasLayer.new()
    add_child(canvas)
    label = Label.new()
    label.position = Vector2(24.0, 20.0)
    label.add_theme_font_size_override("font_size", 23)
    label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.98))
    label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    canvas.add_child(label)

    if clips.is_empty():
        label.text = "Nenhuma animacao Mixamo valida foi encontrada."
        return
    _play_current()

func _process(delta: float) -> void:
    if clips.is_empty():
        return
    clock += delta
    animation_layer.advance(delta)
    if clock >= segment_length:
        _next(1)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_RIGHT or event.keycode == KEY_SPACE:
            _next(1)
        elif event.keycode == KEY_LEFT:
            _next(-1)
    elif event is InputEventScreenTouch and event.pressed:
        _next(1)

func _next(direction: int) -> void:
    if clips.is_empty():
        return
    index = posmod(index + direction, clips.size())
    _play_current()

func _play_current() -> void:
    clock = 0.0
    rig.sk.reset_bone_poses()
    var clip_name := clips[index]
    var clip: Dictionary = animation_layer.clips[clip_name]
    segment_length = maxf(2.5, minf(float(clip["dur"]), 6.0))
    animation_layer.play_clip(clip_name, 0.16)
    label.text = "%02d / %02d    %s\n%.2f s    |    Ossos animados: %d\nToque para avancar  •  Setas para navegar" % [
        index + 1, clips.size(), clip_name, float(clip["dur"]), clip["quadros"][0][1].size()
    ]
