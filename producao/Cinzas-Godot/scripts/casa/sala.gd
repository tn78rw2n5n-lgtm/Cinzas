## Encenação da sala, em metros. As duas poses usam a altura da almofada medida
## na malha do sofá. A versão reclinada usa o eixo longo do assento.
extends Node3D
const Rig = preload("res://scripts/casa/rig.gd")
const Gait = preload("res://scripts/casa/passada.gd")
const House = preload("res://scripts/casa/ambiente.gd")
const SIT = Vector3(0.,0.,8.393)
const REST = Vector3(-.44,0.,8.478)
var m
var q
var base: Node3D
var mother: Node3D
var phone = Node3D.new()
var page = []
var duration = 0.
var calls = 0.
var initialized := false
var initialization_failed := false
var _page_index := -1
var _chat_index := -1
var _last_scene_time := -INF
var _chat_indices: Array[int] = []
var _last_message_count := -1
var _walk_pose: Array[Transform3D] = []

func _ready():
    base = Node3D.new()
    mother = Node3D.new()
    add_child(base)
    add_child(mother)
    base.add_child(phone)
    # A cutscene começa depois do plantão. Distribui a instanciação dos
    # dois rigs por frames para não bloquear a primeira imagem da casa.
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    await get_tree().process_frame
    var cast_wait_frames := 0
    while get_parent().get_node_or_null("Elenco") == null and cast_wait_frames < 900:
        await get_tree().process_frame
        cast_wait_frames += 1
    if get_parent().get_node_or_null("Elenco") == null:
        push_error("Cutscene: elenco não foi carregado.")
        initialization_failed = true
        initialized = true
        return
    # O rig principal do Marley é preparado primeiro pelo gameplay.
    await get_tree().process_frame
    await get_tree().process_frame
    m = Rig.new("Marley")
    base.add_child(m.actor)
    await get_tree().process_frame
    q = Rig.new("Marquise")
    mother.add_child(q.actor)
    await get_tree().process_frame
    block(Vector3(.079,.154,.011),0.,"131b23",false)
    block(Vector3(.069,.135,.001),.006,"19343c",true)
    for i in 6:
        var mine = i%2==1
        block(Vector3(.041 if mine else .045,.012,.0005),.0068,"80c2a6" if mine else "8b9da5",true)
        phone.get_child(-1).position += Vector3(.008 if mine else -.007,.044-.017*i,0.)
    var text = FileAccess.get_file_as_string("res://docs/prologo-roteiro-usuario.md")
    var section = text.split("## CENA 3 —")[1].split("## CENA 4 —")[0]
    var chat = true
    duration = 1.
    for line in section.split("\n"):
        if line.begins_with("Marley sorri."):
            chat = false
            calls = duration
            duration += 2.63
        if ': "' not in line: continue
        var parts = line.split(': "',true,1)
        var msg = parts[1].trim_suffix('"')
        var length = clampf(.7+msg.length()*.056,1.36,3.45) if chat else clampf(1.09+msg.length()*.061,1.54,4.85)
        page.append([duration,duration+length,parts[0],msg,chat])
        if chat:
            _chat_indices.append(page.size()-1)
        duration += length+(.23 if chat else .37)
    duration += 1.35
    initialized = true

func block(size,z,tint,lit):
    var node = MeshInstance3D.new()
    node.mesh = BoxMesh.new()
    node.mesh.size = size
    node.position.z = z
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(tint)
    if lit: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    node.material_override = mat
    phone.add_child(node)

func voice(t):
    return .17+.53*abs(sin(t*10.1))+.215*sin(t*18.74)

func blink(t):
    return max(0.,1.-abs(fposmod(t,3.91)-2.61)*14.)

func sit(t,after,look,talk,smile):
    m.sk.reset_bone_poses()
    base.position = REST if after else SIT
    base.rotation.y = -PI*.5 if after else 0.
    var breath = sin(1.91*t)
    var lean = .648+.019*breath if after else .091+.015*breath
    var turn = .23+.421*look if after else -.075*look
    m.hips(Vector3(0,.622 if after else .663,0))
    m.offset("Hips",Vector3(.22 if after else .095,0,0))
    m.offset("Spine",Vector3(lean*.78,turn*.38,0))
    m.offset("Spine1",Vector3(lean,turn*.64,.015*sin(1.2*t)))
    m.offset("Neck",Vector3(lean*.5-.17*(1.-look),turn*.85,0.))
    m.offset("Head",Vector3(lerpf(-.332,.054 if after else -.084,look)+.023*breath+.03*talk,turn+.09*(1.-look),-.029))
    for s in [-1.,1.]:
        var id = "Left" if s<0 else "Right"
        if after:
            var bent = s>0
            var target = Vector3(s*.143,.653 if bent else .628,-.577 if bent else -.817)
            m.solve(id+"UpLeg",id+"Leg",id+"Foot",target,Vector3(s*.088,1,-.21))
            m.offset(id+"Foot",Vector3(.71 if bent else 1.12,s*.19,s*.035))
        else:
            var target = Vector3(s*.185,.158 if s>0 else .14,-.472 if s>0 else -.417)
            m.solve(id+"UpLeg",id+"Leg",id+"Foot",target,Vector3(.14*s,.2,-1.))
            m.offset(id+"Foot",Vector3(-.13 if s>0 else -.037,-.06*s,0.))
        var active = s<0. if after else s>0.
        if active:
            var h = Vector3(s*.148,1.016+.012*breath,-.368)
            if after: h = Vector3(-.157,1.046+.009*breath,-.173)
            h += look*Vector3(.021*s,-.078,-.028)
            m.solve(id+"Arm",id+"ForeArm",id+"Hand",h,Vector3(.64*s,-1.,.48))
            m.palm(id,Vector3(-s*.78,.26,-.47),Vector3(.43*s,1.,-.03),.29)
            var grip = m.at_parent(id+"HandMiddle1")
            phone.basis = Basis.from_euler(Vector3(-.38+.06*look,-s*.16,-s*.11))
            # Margem entre a polpa dos dedos e as duas faces do telefone.
            phone.position = grip+phone.basis*Vector3(-.01732*s,.027 if after else .02825,.0458)
            phone.basis *= Basis.from_euler(Vector3(-.068 if after else -.09,s*.245,-.03*s))
        else:
            var h = Vector3(s*.177,.766+.004*breath,-.282)
            if after: h = Vector3(.194,.84+.008*breath,-.075)
            m.solve(id+"Arm",id+"ForeArm",id+"Hand",h,Vector3(.75*s,-1.,.6))
            m.palm(id,Vector3(-.315*s,-.22,-1.),Vector3(-s,.5,.08),.31)
    m.face(blink(t),talk,smile)

func intro(t,cam):
    mother.hide()
    var look = smoothstep(20.42,21.26,t)*(1.-smoothstep(25.9,27.3,t))
    sit(t,false,look,voice(t) if t>=23.5 and t<24.5 else 0.,.075)
    if t>=20.2:
        var reverse = t>=24.6
        cam.position = Vector3(.985,1.365,6.84) if reverse else Vector3(-1.12+.04*(t-20.),1.383,6.77)
        cam.look_at(Vector3(0.,1.106,8.312))
        cam.fov = 29.2 if reverse else 31.4

func approach(t):
    var src = Vector3(1.827,0,5.404)
    var end = Vector3(1.22,0,7.362)
    var stride = smoothstep(0.,2.6,t)
    mother.position = src.lerp(end,stride)
    mother.position.y = House.rug_height(mother.position)
    mother.rotation.y = 2.87-1.03*smoothstep(1.64,2.66,t)
    var settle = smoothstep(1.98,2.6,t)
    if settle<1.:
        var step = Gait.WALK*q.point("Hips").y/.989207
        Gait.build(q,"Andar",stride*src.distance_to(end)/step)
    if settle<=0.: return
    _walk_pose.clear()
    if settle<1.:
        for k in q.sk.get_bone_count():
            _walk_pose.append(q.sk.get_bone_pose(k))
    Gait.build(q,"Repouso",t*.237)
    for k in _walk_pose.size():
        q.sk.set_bone_pose(k,_walk_pose[k].interpolate_with(q.sk.get_bone_pose(k),settle))

func scene(t,cam,ui):
    # O relógio da cutscene é crescente. Mantemos cursores para não percorrer
    # toda a transcrição e reconstruir as mensagens em cada frame.
    if t < _last_scene_time:
        _page_index = -1
        _chat_index = -1
        _last_message_count = -1
    _last_scene_time = t
    while _page_index + 1 < page.size() and page[_page_index + 1][0] <= t:
        _page_index += 1
    var active := _page_index
    var who := page[active][2] if active >= 0 else ""
    var caption := ""
    if active >= 0:
        var line: Array = page[active]
        if not line[4] and t < line[1]:
            who = line[2]
            caption = line[3]

    if t < calls + .23:
        while _chat_index + 1 < _chat_indices.size() and page[_chat_indices[_chat_index + 1]][0] <= t:
            _chat_index += 1
    else:
        _chat_index = _chat_indices.size() - 1
    var message_count := _chat_index + 1 if t < calls + .23 else 0
    if message_count != _last_message_count:
        var messages: Array = []
        for message_index in message_count:
            var message: Array = page[_chat_indices[message_index]]
            messages.append([message[2], message[3]])
        ui.set_dialogue(who, caption, messages)
        _last_message_count = message_count
    else:
        ui.set_dialogue(who, caption, ui.messages)

    var turn = smoothstep(calls+.55,calls+1.62,t)
    var smile = smoothstep(calls-1.2,calls,t)*(1.-smoothstep(calls+1.64,calls+3.3,t))
    sit(t,true,turn,voice(t) if who=="MARLEY" else 0.,.6*smile)
    mother.visible = t>=calls
    if mother.visible:
        approach(t-calls)
        q.offset("Head",Vector3(-.124+.016*sin(t*2.4),.235*turn,.042*sin(.95*t)))
        q.face(blink(t+.75),voice(t) if who=="MARQUISE" else 0.,.13)
    if t<calls:
        cam.position = Vector3(1.11-.47*(t/calls),1.515,6.452)
        cam.look_at(Vector3(-.195,1.01,8.43))
        cam.fov = 33.6
    elif t<calls+2.59 or (active>=0 and page[active][4]):
        cam.position = Vector3(-1.88,1.74,9.70)
        cam.look_at(Vector3(.53,1.016,7.38))
        cam.fov = 38.
    elif who=="MARQUISE":
        cam.position = Vector3(-.18,1.32,8.31)
        cam.look_at(mother.position+Vector3(0,1.28,0))
        cam.fov = 28.
    else:
        cam.position = Vector3(.42,1.333,7.25)
        cam.look_at(Vector3(-.65,1.188,8.453))
        cam.fov = 29.
