## Layout da casa: copa, passagem ampliada e sala. Medidas em metros.
extends Node3D

const SALA_SHIFT = 1.76
const SALA_START = 4.4
const SALA_CENTER = 7.4
const SALA_END = 10.4

var cinematic = false
var env: Environment
var layout_ready = false
var clutter_removed = 0

static func rug_height(pos: Vector3) -> float:
    var edge = minf(1.705-absf(pos.x),.795-absf(pos.z-7.51))
    return .021*smoothstep(-.08,.08,edge)

func _ready():
    expand_layout()
    if not cinematic: collisions()
    lighting()

func expand_layout():
    var interior = get_parent().get_node_or_null("Interior")
    if interior == null:
        push_error("Layout: a cena Interior não foi encontrada.")
        return
    for group in interior.get_children():
        if not group.name.begins_with("Sala •"): continue
        if group.name == "Sala • estrutura":
            group.visible = false
        else:
            group.position.z += SALA_SHIFT
            reduce_clutter(group)
    build_expanded_architecture()
    layout_ready = true

func reduce_clutter(group: Node):
    var mesh_instance = group as MeshInstance3D
    if mesh_instance == null or mesh_instance.mesh == null: return
    var source: Mesh = mesh_instance.mesh
    var cleaned = ArrayMesh.new()
    var removed_here = 0
    for surface in source.get_surface_count():
        var material = source.surface_get_material(surface)
        var material_name = material.resource_name.to_lower() if material != null else ""
        var arrays = source.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var bounds = AABB(vertices[0],Vector3.ZERO)
        for vertex in vertices:
            bounds = bounds.expand(vertex)
        var center = bounds.get_center()
        var remove_surface = false

        # Os três enfeites pequenos do móvel da TV usam materiais exclusivos.
        if group.name == "Sala • estante e televisão" and material_name in ["areia","barro","linho"]:
            remove_surface = true

        # Retira folhagens decorativas redundantes, preservando TV, farol e móveis.
        if group.name == "Sala • estante e televisão":
            if center.x > .48 and center.x < 1.12 and center.y > .72 and center.z > 3.1 and center.z < 4.2 and bounds.size.y > .35:
                remove_surface = true
        elif group.name == "Sala • janela e abajur":
            if center.x > 1.25 and center.x < 2.2 and center.y > .72 and center.z > 7.4 and center.z < 8.8 and bounds.size.y > .35:
                remove_surface = true

        if remove_surface:
            clutter_removed += 1
            removed_here += 1
            continue
        cleaned.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
        var target = cleaned.get_surface_count()-1
        if material != null: cleaned.surface_set_material(target,material)
        cleaned.surface_set_name(target,source.surface_get_name(surface))
    if removed_here > 0:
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
    box(props,"Estante",0,.34,5.37,2.48,.68,.72)
    box(props,"TV",0,1.08,5.42,1.93,.91,.61)
    box(props,"Sofá",0,.45,8.66,2.38,.9,1.09)
    box(props,"Bancada",0,.54,-2.1,4.24,1.08,.66)
    box(props,"Geladeira",2.29,.94,-1.33,.84,1.88,.82)
    box(props,"Louceiro",2.37,.53,.48,.68,1.06,2.71)
    box(props,"Mesa",0,.43,0,1.71,.86,1.11)
    for side in [-1.,1.]:
        box(props,"Criado",side*1.726,.68,9.91,.81,1.36,.65)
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
    l.shadow_enabled = shadows or (title=="Bancada" and not OS.has_feature("mobile"))
    l.shadow_bias = .065
    l.shadow_normal_bias = .58
    l.shadow_opacity = .84
    add_child(l)
