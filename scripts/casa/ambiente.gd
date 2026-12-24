## A geometria renderizada fica em interior.scn. As formas simples deixam
## os vãos livres, sem colisões com frisos, puxadores e objetos da mesa.
extends Node3D

var cinematic = false
var env: Environment

static func rug_height(pos: Vector3) -> float:
    var edge = minf(1.705-absf(pos.x),.795-absf(pos.z-5.75))
    return .021*smoothstep(-.08,.08,edge)

func _ready():
    if not cinematic: collisions()
    lighting()

func collisions():
    var walls = StaticBody3D.new()
    walls.name = "Arquitetura"
    add_child(walls)
    box(walls,"Piso",0,-.08,3.08,5.55,.16,11.28)
    box(walls,"Teto",0,3.09,3.08,5.55,.16,11.28)
    for side in [-1.,1.]:
        box(walls,"Lateral",side*2.72,1.5,3.1,.18,3.,11.18)
    box(walls,"Fundo",0,1.5,-2.46,5.5,3.,.18)
    box(walls,"Janela",0,1.5,8.66,5.5,3.,.18)
    box(walls,"Divisória",-.69,1.5,3.1,3.96,3.,.44)
    box(walls,"Batente",2.56,1.5,3.1,.26,3.,.44)
    box(walls,"Verga",1.86,2.62,3.1,1.16,.765,.44)
    var props = StaticBody3D.new()
    props.name = "Mobília"
    add_child(props)
    box(props,"Estante",0,.34,3.61,2.48,.68,.72)
    box(props,"TV",0,1.08,3.66,1.93,.91,.61)
    box(props,"Sofá",0,.45,6.9,2.38,.9,1.09)
    box(props,"Bancada",0,.54,-2.1,4.24,1.08,.66)
    box(props,"Geladeira",2.29,.94,-1.33,.84,1.88,.82)
    box(props,"Louceiro",2.37,.53,.48,.68,1.06,2.71)
    box(props,"Aparador",-2.38,.57,1.94,.57,1.14,1.39)
    box(props,"Mesa",0,.43,0,1.71,.86,1.11)
    for side in [-1.,1.]:
        box(props,"Criado",side*1.726,.68,8.15,.81,1.36,.65)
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
    lamp("Televisor",Vector3(-.08,1.24,4.25),"8cd7ff",1.25,3.7)
    lamp("Abajur",Vector3(1.59,1.35,7.76),"ffa25d",2.02,3.44)
    lamp("Pendente da sala",Vector3(-.42,2.27,5.72),"ffdda8",1.24,4.18,true)
    lamp("Corredor",Vector3(1.68,2.15,3.42),"ffd8a3",.41,2.64)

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

