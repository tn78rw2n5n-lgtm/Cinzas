## Layout da casa: copa, passagem ampliada e sala. Medidas em metros.
extends Node3D

const SALA_SHIFT = 1.76
const SALA_START = 4.4
const SALA_CENTER = 7.4
const SALA_END = 10.4
const CORREDOR_PORTA = Vector3(2.43,0.,4.32)
const FURNITURE_LAYOUT = [
    {"name":"Estante","position":Vector3(0,.34,5.37),"size":Vector3(2.48,.68,.72)},
    {"name":"TV","position":Vector3(0,1.08,5.42),"size":Vector3(1.93,.91,.61)},
    {"name":"Sofá","position":Vector3(0,.45,8.66),"size":Vector3(2.38,.9,1.09)},
    {"name":"Bancada","position":Vector3(0,.54,-2.1),"size":Vector3(4.24,1.08,.66)},
    {"name":"Geladeira","position":Vector3(2.29,.94,-1.33),"size":Vector3(.84,1.88,.82)},
    {"name":"Louceiro","position":Vector3(2.37,.53,.48),"size":Vector3(.68,1.06,2.71)},
    {"name":"Mesa","position":Vector3(0,.43,0),"size":Vector3(1.71,.86,1.11)},
    {"name":"Criado esquerdo","position":Vector3(-1.726,.68,9.91),"size":Vector3(.81,1.36,.65)},
    {"name":"Criado direito","position":Vector3(1.726,.68,9.91),"size":Vector3(.81,1.36,.65)}
]

var cinematic = false
var env: Environment
var layout_ready = false
var initialized := false
var clutter_removed = 0
var door_pivot: Node3D
var door_open = false
var door_tween: Tween
var room_reverb: AudioEffectReverb
var reverb_bus = -1
var dust: CPUParticles3D
var natural_light: DirectionalLight3D
var furniture_nodes: Array[Dictionary] = []
var room_groups: Array[Node3D] = []
var _last_room_visible: Variant = null
var _last_dust_active: Variant = null
var _reverb_zone := -1
var _reverb_update_clock := 0.0
var _reverb_target_wet := 0.12
var _reverb_target_size := 0.38
var _player: Node
static var _footstep_cache: Dictionary = {}

static func rug_height(pos: Vector3) -> float:
    var edge = minf(1.705-absf(pos.x),.795-absf(pos.z-7.51))
    return .021*smoothstep(-.08,.08,edge)

func _ready():
    set_process(false)
    # Deixa a primeira imagem da tela de carregamento ser apresentada antes
    # da construção procedural de malhas, colisões e iluminação.
    await get_tree().process_frame
    await get_tree().process_frame
    var wait_frames := 0
    while get_parent().get_node_or_null("Interior") == null and wait_frames < 900:
        await get_tree().process_frame
        wait_frames += 1
    if get_parent().get_node_or_null("Interior") == null:
        push_error("Layout: o interior não foi anexado pelo carregador.")
        initialized = true
        return
    await expand_layout()
    await get_tree().process_frame
    if not cinematic: collisions()
    await get_tree().process_frame
    lighting()
    build_door()
    setup_room_acoustics()
    build_dust()
    build_natural_light()
    await get_tree().process_frame
    await setup_mobile_lod()
    _player = get_parent().get_node_or_null("Marley")
    initialized = true
    set_process(true)

func _process(delta):
    # Acústica e visibilidade espacial só são necessárias durante exploração.
    # Vídeo, cutscenes e diálogo não devem pagar esse custo a cada frame.
    if _player == null or not _player.enabled:
        return
    update_room_acoustics(_player.global_position,delta)
    update_room_visibility(_player.global_position,true)

func door_is_near(point: Vector3, radius: float = 1.55) -> bool:
    return point.distance_to(CORREDOR_PORTA) <= radius

func toggle_door():
    if door_pivot == null: return
    door_open = not door_open
    if door_tween != null and door_tween.is_running(): door_tween.kill()
    door_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    door_tween.tween_property(door_pivot,"rotation:y",deg_to_rad(-94. if door_open else 0.),.62)
    door_tween.tween_callback(func():
        door_pivot.set_meta("state","aberta" if door_open else "fechada"))

func build_door():
    door_pivot = Node3D.new()
    door_pivot.name = "PortaCorredor"
    door_pivot.position = CORREDOR_PORTA
    add_child(door_pivot)
    var body = StaticBody3D.new()
    body.name = "FolhaComColisao"
    door_pivot.add_child(body)
    var panel = MeshInstance3D.new()
    panel.name = "Folha"
    var slab = BoxMesh.new()
    slab.size = Vector3(1.0,2.12,.065)
    panel.mesh = slab
    panel.position = Vector3(-.5,1.06,0)
    var wood = StandardMaterial3D.new()
    wood.albedo_color = Color("64452f")
    wood.roughness = .84
    wood.metallic = .025
    panel.material_override = wood
    body.add_child(panel)
    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()
    shape.size = slab.size
    collision.shape = shape
    collision.position = panel.position
    body.add_child(collision)
    var handle_base = MeshInstance3D.new()
    handle_base.name = "MaçanetaBase"
    var base_mesh = SphereMesh.new()
    base_mesh.radius = .045
    base_mesh.height = .09
    handle_base.mesh = base_mesh
    handle_base.position = Vector3(-.89,1.02,-.052)
    var brass = StandardMaterial3D.new()
    brass.albedo_color = Color("b18a4e")
    brass.metallic = .72
    brass.roughness = .28
    handle_base.material_override = brass
    body.add_child(handle_base)
    var grip = MeshInstance3D.new()
    grip.name = "Maçaneta"
    var grip_mesh = SphereMesh.new()
    grip_mesh.radius = .052
    grip_mesh.height = .075
    grip.mesh = grip_mesh
    grip.position = Vector3(-.89,1.02,-.105)
    grip.material_override = brass
    body.add_child(grip)
    door_open = true
    door_pivot.rotation.y = deg_to_rad(-94.)
    door_pivot.set_meta("state","aberta")

func setup_room_acoustics():
    room_reverb = AudioEffectReverb.new()
    if DisplayServer.get_name()=="headless": return
    reverb_bus = AudioServer.get_bus_index("CasaAmbiencia")
    if reverb_bus < 0:
        reverb_bus = AudioServer.bus_count
        AudioServer.add_bus(reverb_bus)
        AudioServer.set_bus_name(reverb_bus,"CasaAmbiencia")
    AudioServer.set_bus_volume_db(reverb_bus,-3.5)
    room_reverb.room_size = .38
    room_reverb.damping = .72
    room_reverb.spread = 68.
    room_reverb.wet = .12
    room_reverb.dry = 1.
    if AudioServer.get_bus_effect_count(reverb_bus)==0:
        AudioServer.add_bus_effect(reverb_bus,room_reverb)
    else:
        var existing = AudioServer.get_bus_effect(reverb_bus,0)
        if existing is AudioEffectReverb: room_reverb = existing

func update_room_acoustics(point: Vector3,delta: float):
    if room_reverb == null or DisplayServer.get_name()=="headless": return
    var zone := 0 if point.z < 2.3 else (1 if point.z < 4.65 else 2)
    if zone != _reverb_zone:
        _reverb_zone = zone
        if zone == 0:
            _reverb_target_wet = .11
            _reverb_target_size = .32
        elif zone == 1:
            _reverb_target_wet = .2
            _reverb_target_size = .53
        else:
            _reverb_target_wet = .16
            _reverb_target_size = .43
    _reverb_update_clock += delta
    if _reverb_update_clock < .08:
        return
    var step := _reverb_update_clock
    _reverb_update_clock = 0.0
    var blend = 1.-exp(-2.8*step)
    room_reverb.wet = lerpf(room_reverb.wet,_reverb_target_wet,blend)
    room_reverb.room_size = lerpf(room_reverb.room_size,_reverb_target_size,blend)

func build_dust():
    dust = CPUParticles3D.new()
    dust.name = "PoeiraNaLuz"
    dust.amount = 14
    dust.lifetime = 5.2
    dust.preprocess = 2.
    dust.emitting = DisplayServer.get_name()!="headless"
    dust.position = Vector3(-1.52,1.75,7.18)
    dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    dust.emission_sphere_radius = .58
    dust.direction = Vector3(.35,.18,-.12)
    dust.spread = 52.
    dust.initial_velocity_min = .025
    dust.initial_velocity_max = .075
    dust.gravity = Vector3(0,.004,0)
    dust.scale_amount_min = .008
    dust.scale_amount_max = .018
    dust.color = Color(1.,.84,.62,.27)
    var particle = QuadMesh.new()
    particle.size = Vector2(.026,.026)
    var mat = StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color(1.,.86,.7,.28)
    mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    particle.material = mat
    dust.mesh = particle
    dust.visibility_aabb = AABB(Vector3(-1.3,-1.2,-1.3),Vector3(2.6,2.4,2.6))
    add_child(dust)

func build_natural_light():
    natural_light = DirectionalLight3D.new()
    natural_light.name = "LuzNaturalJanela"
    natural_light.rotation_degrees = Vector3(-34.,-128.,0.)
    natural_light.light_color = Color("b7c9df")
    natural_light.light_energy = .23
    natural_light.light_indirect_energy = .52
    natural_light.shadow_enabled = not OS.has_feature("mobile")
    natural_light.directional_shadow_max_distance = 18.
    natural_light.light_angular_distance = 1.8
    add_child(natural_light)

func setup_mobile_lod():
    var interior = get_parent().get_node_or_null("Interior")
    if interior == null: return
    var mobile = OS.has_feature("mobile")
    var range_end = 17. if mobile else 25.
    for group in interior.get_children():
        if not group.name.begins_with("Sala •"): continue
        for node in group.find_children("*","GeometryInstance3D",true,false):
            var mesh = node as GeometryInstance3D
            if mesh == null: continue
            mesh.visibility_range_end = range_end
            mesh.visibility_range_end_margin = 2.
            mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not mobile else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        await get_tree().process_frame

func update_room_visibility(point: Vector3,player_active: bool):
    var living_room = point.z > 4.25
    var show_sala = not player_active or point.z > -.85
    if _last_room_visible == null or _last_room_visible != show_sala:
        for group in room_groups:
            if is_instance_valid(group) and group.visible != show_sala:
                group.visible = show_sala
        _last_room_visible = show_sala
    if dust != null and (_last_dust_active == null or _last_dust_active != living_room):
        dust.emitting = living_room
        _last_dust_active = living_room

func validate_clearance() -> Dictionary:
    var minimum_gap = 1.15
    var door_clear = 1.0
    var furniture_clear = true
    for item in FURNITURE_LAYOUT:
        var pos: Vector3 = item.position
        var size: Vector3 = item.size
        var overlaps_corridor_z = pos.z+size.z*.5 > 3.1 and pos.z-size.z*.5 < 4.4
        var overlaps_corridor_x = pos.x+size.x*.5 > 1.285 and pos.x-size.x*.5 < 2.435
        if overlaps_corridor_z and overlaps_corridor_x:
            furniture_clear = false
    return {"corridor_width":minimum_gap,"door_width":door_clear,"furniture_clear":furniture_clear,"door_fits":door_clear < minimum_gap}

static func make_footstep_stream(surface: String) -> AudioStreamWAV:
    if _footstep_cache.has(surface):
        return _footstep_cache[surface] as AudioStreamWAV
    var stream = AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = 22050
    stream.stereo = false
    var count = 4096
    var data = PackedByteArray()
    data.resize(count*2)
    var rng = RandomNumberGenerator.new()
    rng.randomize()
    for i in count:
        var t = float(i)/float(count)
        var envelope = pow(1.-t,3.2)
        var noise = rng.randf_range(-1.,1.)
        var thump = sin(TAU*float(i)/float(count)*7.)*exp(-t*15.)
        var tone = .35 if surface=="madeira" else .16
        if surface=="tapete": tone = .08
        var sample = clampf((noise*tone+thump*.38)*envelope,-1.,1.)
        data.encode_s16(i*2,int(sample*6200.))
    stream.data = data
    _footstep_cache[surface] = stream
    return stream

func expand_layout():
    var interior = get_parent().get_node_or_null("Interior")
    if interior == null:
        push_error("Layout: a cena Interior não foi encontrada.")
        return
    room_groups.clear()
    for group in interior.get_children():
        if not group.name.begins_with("Sala •"): continue
        if group.name == "Sala • estrutura":
            group.visible = false
        else:
            group.position.z += SALA_SHIFT
            room_groups.append(group)
            reduce_clutter(group)
            await get_tree().process_frame
    build_expanded_architecture()
    layout_ready = true

func reduce_clutter(group: Node):
    # Só duas malhas contêm os adornos redundantes que a limpeza remove.
    # Evita copiar todas as superfícies de cada grupo da casa na inicialização.
    if group.name not in ["Sala • estante e televisão", "Sala • janela e abajur"]:
        return
    var mesh_instance = group as MeshInstance3D
    if mesh_instance == null or mesh_instance.mesh == null: return
    var source: Mesh = mesh_instance.mesh
    var remove_surfaces: Dictionary = {}
    for surface in source.get_surface_count():
        var material = source.surface_get_material(surface)
        var material_name = material.resource_name.to_lower() if material != null else ""
        if group.name == "Sala • estante e televisão" and material_name in ["areia","barro","linho"]:
            remove_surfaces[surface] = true
            continue
        var arrays = source.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        if vertices.is_empty():
            continue
        var bounds = AABB(vertices[0],Vector3.ZERO)
        for vertex in vertices:
            bounds = bounds.expand(vertex)
        var center = bounds.get_center()
        if group.name == "Sala • estante e televisão":
            if center.x > .48 and center.x < 1.12 and center.y > .72 and center.z > 3.1 and center.z < 4.2 and bounds.size.y > .35:
                remove_surfaces[surface] = true
        elif center.x > 1.25 and center.x < 2.2 and center.y > .72 and center.z > 7.4 and center.z < 8.8 and bounds.size.y > .35:
            remove_surfaces[surface] = true
    if remove_surfaces.is_empty():
        return
    var cleaned := ArrayMesh.new()
    for surface in source.get_surface_count():
        if remove_surfaces.has(surface):
            clutter_removed += 1
            continue
        var arrays = source.surface_get_arrays(surface)
        cleaned.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
        var target = cleaned.get_surface_count()-1
        var material = source.surface_get_material(surface)
        if material != null:
            cleaned.surface_set_material(target,material)
        cleaned.surface_set_name(target,source.surface_get_name(surface))
    mesh_instance.mesh = cleaned

func build_expanded_architecture():
    var architecture = Node3D.new()
    architecture.name = "ArquiteturaAmpliada"
    add_child(architecture)
    var body = StaticBody3D.new()
    body.name = "Colisoes"
    architecture.add_child(body)

    var plaster = StandardMaterial3D.new()
    plaster.albedo_color = Color("d5cdbf")
    plaster.roughness = .94
    var ceiling = StandardMaterial3D.new()
    ceiling.albedo_color = Color("e5dfd3")
    ceiling.roughness = .98
    var floor = StandardMaterial3D.new()
    floor.albedo_color = Color("9b8064")
    floor.roughness = .9
    var wood = StandardMaterial3D.new()
    wood.albedo_color = Color("67452f")
    wood.roughness = .78

    # Extensão do piso e do teto para que a sala não termine antes da nova parede.
    architecture_box(architecture, body, "Piso da sala ampliada", Vector3(0,-.08,9.5), Vector3(5.5,.16,1.95), floor)
    architecture_box(architecture, body, "Teto da sala ampliada", Vector3(0,3.08,9.5), Vector3(5.5,.16,1.95), ceiling)

    # Corredor de 1,30 m entre os dois vãos. A largura livre permanece em 1,27 m.
    architecture_box(architecture, body, "Parede esquerda do corredor", Vector3(1.225,1.5,3.75), Vector3(.12,3.,1.3), plaster)
    architecture_box(architecture, body, "Parede direita do corredor", Vector3(2.495,1.5,3.75), Vector3(.12,3.,1.3), plaster)
    architecture_box(architecture, body, "Teto do corredor", Vector3(1.86,3.02,3.75), Vector3(1.27,.12,1.3), ceiling, false)

    # A sala foi deslocada 1,76 m; sua entrada é refeita com um vão alinhado ao corredor.
    architecture_box(architecture, body, "Lateral esquerda da sala", Vector3(-2.72,1.5,SALA_CENTER), Vector3(.18,3.,6.), plaster)
    architecture_box(architecture, body, "Lateral direita da sala", Vector3(2.72,1.5,SALA_CENTER), Vector3(.18,3.,6.), plaster)
    architecture_box(architecture, body, "Parede do fundo da sala", Vector3(0,1.5,SALA_END), Vector3(5.5,3.,.18), plaster)
    architecture_box(architecture, body, "Parede de entrada esquerda", Vector3(-.7475,1.5,SALA_START), Vector3(3.945,3.,.18), plaster)
    architecture_box(architecture, body, "Parede de entrada direita", Vector3(2.6075,1.5,SALA_START), Vector3(.225,3.,.18), plaster)
    architecture_box(architecture, body, "Verga da entrada da sala", Vector3(1.86,2.62,SALA_START), Vector3(1.27,.76,.18), plaster)

    # Batentes internos discretos: o corredor fica legível sem acrescentar mobiliário.
    architecture_box(architecture, body, "Batente interno esquerdo", Vector3(1.27,1.12,4.29), Vector3(.07,2.24,.08), wood, false)
    architecture_box(architecture, body, "Batente interno direito", Vector3(2.45,1.12,4.29), Vector3(.07,2.24,.08), wood, false)
    architecture_box(architecture, body, "Travessa superior interna", Vector3(1.86,2.22,4.29), Vector3(1.25,.07,.08), wood, false)

func architecture_box(parent: Node3D, body: StaticBody3D, title: String, point: Vector3, dimensions: Vector3, material: Material, solid: bool = true):
    var visual = MeshInstance3D.new()
    visual.name = title
    var mesh = BoxMesh.new()
    mesh.size = dimensions
    visual.mesh = mesh
    visual.position = point
    visual.material_override = material
    parent.add_child(visual)
    if solid:
        var collider = CollisionShape3D.new()
        collider.name = title
        var shape = BoxShape3D.new()
        shape.size = dimensions
        collider.shape = shape
        collider.position = point
        body.add_child(collider)

func collisions():
    var walls = StaticBody3D.new()
    walls.name = "Arquitetura"
    add_child(walls)
    box(walls,"Piso",0,-.08,3.9,5.55,.16,13.2)
    box(walls,"Teto",0,3.09,3.9,5.55,.16,13.2)
    for side in [-1.,1.]:
        box(walls,"Lateral",side*2.72,1.5,3.9,.18,3.,13.18)
    box(walls,"Fundo",0,1.5,-2.46,5.5,3.,.18)
    box(walls,"Frente da sala",0,1.5,SALA_END,5.5,3.,.18)
    box(walls,"Divisória",-.69,1.5,3.1,3.96,3.,.44)
    box(walls,"Batente",2.56,1.5,3.1,.26,3.,.44)
    box(walls,"Verga",1.86,2.62,3.1,1.16,.765,.44)

    var props = StaticBody3D.new()
    props.name = "Mobília"
    add_child(props)
    furniture_nodes.clear()
    for item in FURNITURE_LAYOUT:
        var point: Vector3 = item.position
        var size: Vector3 = item.size
        box(props,item.name,point.x,point.y,point.z,size.x,size.y,size.z)
        furniture_nodes.append({"name":item.name,"position":point,"size":size})
    for side in [-1.,1.]:
        box(props,"Cadeira",side*1.076,.51,0,.53,1.02,.54)
        box(props,"Cadeira",0,.51,side*.76,.54,1.02,.53)

func lighting():
    env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("152737")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c3cce4")
    env.ambient_light_energy = .225
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.06
    env.tonemap_white = 4.
    if not cinematic:
        var world = WorldEnvironment.new()
        world.environment = env
        add_child(world)
    lamp("Pendente da copa",Vector3(.1,2.01,.14),"ffd5a3",2.4,3.64,true)
    lamp("Luar da copa",Vector3(-2.25,1.89,.04),"86c4ff",.98,3.72)
    lamp("Bancada",Vector3(.33,1.87,-1.54),"ffdfad",.74,3.32)
    lamp("Reflexo do corredor",Vector3(-.72,1.82,2.1),"ffdda2",.66,3.34)
    lamp("Televisor",Vector3(-.08,1.24,6.01),"8cd7ff",1.05,3.7)
    lamp("Abajur",Vector3(1.59,1.35,9.52),"ffa25d",1.72,3.44)
    lamp("Pendente da sala",Vector3(-.42,2.27,7.48),"ffdda8",1.12,4.18,true)
    lamp("Corredor",Vector3(1.86,2.15,3.75),"ffd8a3",.48,2.64)

func box(body,title,x,y,z,w,h,d):
    var collider = CollisionShape3D.new()
    collider.name = title
    collider.position = Vector3(x,y,z)
    collider.shape = BoxShape3D.new()
    collider.shape.size = Vector3(w,h,d)
    body.add_child(collider,true)

func lamp(title,point,shade,energy,radius,shadows=false):
    var l = OmniLight3D.new()
    l.name = title
    l.position = point
    l.light_color = Color(shade)
    l.light_energy = energy
    l.light_specular = .25
    l.omni_range = radius
    l.omni_attenuation = 1.28
    l.shadow_enabled = (shadows or title=="Bancada") and not OS.has_feature("mobile")
    l.shadow_bias = .065
    l.shadow_normal_bias = .58
    l.shadow_opacity = .84
    add_child(l)
