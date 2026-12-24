extends SceneTree
const Rig = preload("res://scripts/casa/rig.gd")
const Gait = preload("res://scripts/casa/passada.gd")
var lib = AnimationLibrary.new()
func _initialize(): call_deferred("run")
func run():
    var r = Rig.new("Marley")
    root.add_child(r.actor)
    for clip in ["Repouso","Andar","Correr"]:
        var anim = Animation.new()
        anim.length = 1.
        anim.loop_mode = Animation.LOOP_LINEAR
        var bones = []
        for i in r.sk.get_bone_count():
            var n = r.sk.get_bone_name(i)
            if n.begins_with("Celular"): continue
            var tr = anim.add_track(Animation.TYPE_ROTATION_3D)
            bones.append(i)
            anim.track_set_path(tr,NodePath("Skeleton3D:"+str(n)))
        var pelvis = anim.add_track(Animation.TYPE_POSITION_3D)
        anim.track_set_path(pelvis,NodePath("Skeleton3D:Hips"))
        for sample in 65:
            var t = sample/64.
            Gait.build(r,clip,t)
            for k in bones.size():
                anim.rotation_track_insert_key(k,t,r.sk.get_bone_pose_rotation(bones[k]).normalized())
            anim.position_track_insert_key(pelvis,t,r.sk.get_bone_pose_position(r.bone("Hips")))
        lib.add_animation(clip,anim)
    var err = ResourceSaver.save(lib,"res://assets/casa/movimento.res",ResourceSaver.FLAG_COMPRESS)
    print("Animações novas ",lib.get_animation_list()," ",error_string(err))
    r.actor.free()
    quit(err)
