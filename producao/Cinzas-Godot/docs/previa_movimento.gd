## Estudo de movimento. As poses são calculadas pelo mesmo controlador da casa.
extends SceneTree

const FPS = 30
var frame = 0
var folder = "user://previa/"

func _initialize():
    call_deferred("record")

func capture():
    await RenderingServer.frame_post_draw
    var image = root.get_texture().get_image()
    var result = image.save_jpg(folder+"%04d.jpg"%frame,.97)
    if result!=OK:
        printerr(error_string(result))
        quit(1)
    frame+=1

func record():
    if DisplayServer.get_name()=="headless":
        printerr("A gravação precisa de uma janela com renderização 3D.")
        quit(1)
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    var stage = Node3D.new()
    root.add_child(stage)
    var cam = Camera3D.new()
    cam.fov = 33.
    stage.add_child(cam)
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("1b222c")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("d9e3f1")
    env.ambient_light_energy = .57
    env.fog_enabled = true
    env.fog_density = .017
    env.fog_light_color = Color("303846")
    cam.environment = env
    for side in [1.,-1.]:
        var sun = DirectionalLight3D.new()
        sun.rotation_degrees = Vector3(-41.,119. if side>0 else -51.,0.)
        sun.shadow_enabled = side>0
        sun.directional_shadow_max_distance = 12.
        sun.shadow_bias = .027
        sun.shadow_normal_bias = .33
        sun.light_energy = 1.31 if side>0 else .84
        sun.light_color = Color("ffe7d1") if side>0 else Color("c7deff")
        stage.add_child(sun)
    var floor_node = MeshInstance3D.new()
    floor_node.mesh = PlaneMesh.new()
    floor_node.mesh.size = Vector2(170,170)
    var mat = ShaderMaterial.new()
    mat.shader = Shader.new()
    mat.shader.code = """
shader_type spatial;
varying vec2 pos;
void vertex(){pos=VERTEX.xz;}
void fragment(){
    vec2 d=abs(fract(pos+0.5)-0.5)/max(fwidth(pos),vec2(0.0001));
    float grid = 1.-smoothstep(0.2,1.1,min(d.x,d.y));
    ALBEDO = vec3(0.079,0.099,0.124) * (1.0+0.23*grid) * mix(1.,0.1,smoothstep(2.,10.,abs(pos.x)));
    ROUGHNESS=1.0;
    SPECULAR=0.;
}"""
    floor_node.material_override = mat
    stage.add_child(floor_node)
    var p = load("res://scripts/casa/marley.gd").new()
    stage.add_child(p)
    cam.make_current()
    p.set_physics_process(false)
    p.set_yaw(0.)
    for i in FPS*9:
        var t = float(i)/FPS
        var velocity = lerpf(p.PASSO,p.CORRIDA,smoothstep(3.15,3.78,t)*(1.-smoothstep(6.78,7.42,t)))
        velocity *= smoothstep(.32,.76,t)*(1.-smoothstep(8.,8.45,t))
        for k in 2:
            p.animate(velocity,1./60.)
            p.position.z-=p.speed/60.
        var a = -.86+.89*smoothstep(.3,2.86,t)+.74*smoothstep(5.6,8.7,t)
        cam.position = p.position+Vector3(4.15*cos(a),1.09,4.15*sin(a))
        cam.look_at(p.position+Vector3(0,.958,-.1))
        await capture()
    stage.free()
    var c = load("res://scenes/casa.tscn").instantiate()
    root.add_child(c)
    var startup_frames := 0
    while not c.startup_complete and startup_frames < 900:
        await process_frame
        startup_frames += 1
    if not c.startup_complete:
        printerr("A casa não terminou de carregar para a prévia.")
        quit(2)
        return
    c.set_process(false)
    c.cinema(c.SOFA)
    c.audio.stop()
    for i in FPS*4:
        c.direct(20.46+float(i)/FPS)
        c.ui.tick(1./FPS)
        await capture()
    c.leave()
    c.audio.stop()
    for i in FPS*6:
        c.sala.scene(2.7+float(i)/FPS,c.cam,c.ui)
        c.ui.tick(1./FPS)
        await capture()
    c.free()
    await create_timer(.3).timeout
    print("Quadros ",frame," em ",ProjectSettings.globalize_path(folder))
    quit()
