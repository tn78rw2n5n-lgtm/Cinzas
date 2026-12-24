## Conversão offline em Godot 4.3 após Prologo/Fonte/casa.py.
## Os binários intermediários não são necessários na execução do jogo.
extends SceneTree

const TMP = "res://.godot/preparo/"
const DIR = "res://assets/casa/"
const NAMES = ["Marley","Amaric","Marquise","Josias"]

func _initialize():
    call_deferred("build")

func read_name(f):
    return f.get_buffer(f.get_32()).get_string_from_utf8()

func pack(node, path):
    var result = PackedScene.new()
    for child in node.find_children("*","",true,false):
        # O Godot já cria o simulador de ossos internamente a cada instanciação.
        child.owner = null if child is PhysicalBoneSimulator3D else node
    var err = result.pack(node)
    assert(err == OK)
    err = ResourceSaver.save(result, DIR+path+".scn", ResourceSaver.FLAG_COMPRESS)
    assert(err == OK)
    print("Salvo ",path)

func texture(im):
    if max(im.get_width(),im.get_height())>1024:
        var f = 1024.0/max(im.get_width(), im.get_height())
        im.resize(roundi(im.get_width()*f),roundi(im.get_height()*f),Image.INTERPOLATE_LANCZOS)
    if im.detect_alpha()==Image.ALPHA_NONE: im.convert(Image.FORMAT_RGB8)
    im.generate_mipmaps()
    return ImageTexture.create_from_image(im)

func house():
    var f = FileAccess.open(TMP+"Casa.bin",FileAccess.READ)
    var signature = f.get_32()
    assert(signature==2412)
    var mats = {}
    for i in f.get_32():
        var key = read_name(f)
        var mat = StandardMaterial3D.new()
        mat.resource_name = key
        mat.roughness = 0.89
        mat.metallic_specular = 0.24
        mat.albedo_color = Color(f.get_float(),f.get_float(),f.get_float(),f.get_float()).linear_to_srgb()
        var light = Color(f.get_float(),f.get_float(),f.get_float())
        var path = read_name(f)
        if path:
            mat.albedo_texture = texture(Image.load_from_file(ProjectSettings.globalize_path(TMP+"mapas/"+path)))
            mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        if light.v>0.0:
            mat.emission_enabled = true
            mat.emission = light.linear_to_srgb()
            mat.emission_texture = mat.albedo_texture
        if key=="telaTV":
            mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            mat.emission_enabled = false
        if key.begins_with("potted") or key in ["Bordado","Tapete","telaTV","linho","luz"]:
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mats[key] = mat
    var home = Node3D.new()
    home.name = "Casa"
    for group in f.get_32():
        var item = MeshInstance3D.new()
        item.name = read_name(f)
        var mesh = ArrayMesh.new()
        for s in f.get_32():
            var key = read_name(f)
            var count = f.get_32()
            var buf = f.get_buffer(count*32).to_float32_array()
            var xyz = PackedVector3Array()
            var nor = PackedVector3Array()
            var uv = PackedVector2Array()
            for k in range(0,buf.size(),8):
                xyz.append(Vector3(buf[k],buf[k+1],buf[k+2]))
                nor.append(Vector3(buf[k+3],buf[k+4],buf[k+5]))
                uv.append(Vector2(buf[k+6],buf[k+7]))
            var a = []
            a.resize(Mesh.ARRAY_MAX)
            a[Mesh.ARRAY_VERTEX] = xyz
            a[Mesh.ARRAY_NORMAL] = nor
            a[Mesh.ARRAY_TEX_UV] = uv
            a[Mesh.ARRAY_INDEX] = f.get_buffer(f.get_32()*4).to_int32_array()
            mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
            mesh.surface_set_material(s,mats[key])
        item.mesh = mesh
        home.add_child(item)
    pack(home,"interior")
    home.free()

func build():
    if not "--elenco" in OS.get_cmdline_user_args(): house()
    var doc = GLTFDocument.new()
    var state = GLTFState.new()
    var err = doc.append_from_file(ProjectSettings.globalize_path(TMP+"familia.glb"),state)
    assert(err==OK)
    var obj = doc.generate_scene(state,12)
    obj.name = "Elenco"
    root.add_child(obj)
    var player = obj.get_node("AnimationPlayer")
    var anim = player.get_animation(player.get_animation_list()[0])
    # Acompanhamos a nova posição do sofá, sem mudar as poses dos ossos.
    var offset = Vector3(-8,0,5.64)
    obj.get_node("Marley").position += offset
    for tr in anim.get_track_count():
        if str(anim.track_get_path(tr))!="Marley" or anim.track_get_type(tr)!=Animation.TYPE_POSITION_3D: continue
        for k in anim.track_get_key_count(tr):
            var v = anim.track_get_key_value(tr,k)
            if v.x>4: anim.track_set_key_value(tr,k,v+offset)
    for mat in state.get_materials():
        mat.roughness = .87
        mat.metallic_specular = .2
        if mat.albedo_texture: mat.albedo_texture = texture(mat.albedo_texture.get_image())
        if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
            mat.cull_mode = BaseMaterial3D.CULL_DISABLED
            mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
            mat.alpha_scissor_threshold = .36
    var data = JSON.parse_string(FileAccess.get_file_as_string(TMP+"direcao.json"))
    obj.set_meta("falas",data.falas)
    obj.set_meta("cameras",data.cameras)
    # Um só arquivo por personagem, compartilhado no filme e na exploração.
    for name_actor in NAMES:
        var actor = obj.get_node(name_actor)
        var idx = actor.get_index()
        obj.remove_child(actor)
        pack(actor,name_actor)
        actor.free()
        var packed = load(DIR+name_actor+".scn")
        var linked = packed.instantiate()
        obj.add_child(linked)
        obj.move_child(linked,idx)
        linked.owner = obj
    var result = PackedScene.new()
    err = result.pack(obj)
    assert(err==OK)
    err = ResourceSaver.save(result,DIR+"elenco.scn",ResourceSaver.FLAG_COMPRESS)
    assert(err==OK)
    print("Elenco pronto, ",anim.get_track_count()," trilhas e ", data.cameras.size()," quadros")
    obj.free()
    quit()

