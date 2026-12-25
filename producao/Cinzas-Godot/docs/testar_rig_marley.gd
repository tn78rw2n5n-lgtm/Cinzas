extends SceneTree

const Rig = preload("res://scripts/casa/rig.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if ok:
        print("OK ", label)
    else:
        printerr("FALHA ", label)
        failures += 1

func run() -> void:
    var rig = Rig.new("Marley")
    root.add_child(rig.actor)
    var required := [
        "Root", "Hips", "Spine", "Neck", "Head",
        "LeftArm", "LeftForeArm", "LeftHand",
        "RightArm", "RightForeArm", "RightHand",
        "LeftUpLeg", "LeftLeg", "LeftFoot",
        "RightUpLeg", "RightLeg", "RightFoot"
    ]
    for name in required:
        check(rig.bone(name) >= 0, "osso estrutural " + name)
    if failures > 0:
        quit(failures)
        return

    var shoulders: float = (rig.point("RightArm") as Vector3).distance_to(rig.point("LeftArm") as Vector3)
    var pelvis: float = (rig.point("RightUpLeg") as Vector3).distance_to(rig.point("LeftUpLeg") as Vector3)
    var head_pos: Vector3 = rig.point("Head")
    var hips_pos: Vector3 = rig.point("Hips")
    var head_height: float = head_pos.y-hips_pos.y
    print("Anatomia Marley | ombros %.3f m | quadril %.3f m | cabeca acima do quadril %.3f m" % [shoulders,pelvis,head_height])
    check(shoulders > pelvis and shoulders < 0.9, "largura dos ombros coerente com o quadril")
    check(pelvis > 0.10 and pelvis < 0.65, "largura do quadril dentro da escala humana")
    check(head_height > 0.35 and head_height < 1.15, "cabeca posicionada acima do quadril")

    for side in ["Left","Right"]:
        var arm_length: float = (rig.point(side+"Arm") as Vector3).distance_to(rig.point(side+"Hand") as Vector3)
        var leg_length: float = (rig.point(side+"UpLeg") as Vector3).distance_to(rig.point(side+"Foot") as Vector3)
        print(side, " | braco %.3f m | perna %.3f m" % [arm_length,leg_length])
        check(arm_length > 0.35 and arm_length < 1.05, side+" braco com comprimento plausivel")
        check(leg_length > 0.55 and leg_length < 1.35, side+" perna com comprimento plausivel")

    var skinned_meshes := 0
    var total_surfaces := 0
    for node in rig.actor.find_children("*","MeshInstance3D",true,false):
        var mesh_node := node as MeshInstance3D
        if mesh_node.mesh == null:
            continue
        total_surfaces += mesh_node.mesh.get_surface_count()
        if mesh_node.skin == null:
            continue
        skinned_meshes += 1
        for bind_index in mesh_node.skin.get_bind_count():
            var bone_index := mesh_node.skin.get_bind_bone(bind_index)
            check(bone_index >= 0 and bone_index < rig.sk.get_bone_count(),
                mesh_node.name+" skin bind "+str(bind_index)+" aponta para osso existente")
        for surface in mesh_node.mesh.get_surface_count():
            var arrays := mesh_node.mesh.surface_get_arrays(surface)
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
            check(indices.size() == weights.size() and indices.size() % 4 == 0,
                mesh_node.name+" possui pesos e indices de skin alinhados")
            var valid_influences := true
            var normalized_weights := true
            for i in range(0, weights.size(), 4):
                var sum := 0.0
                for j in 4:
                    if weights[i+j] > 0.0:
                        if indices[i+j] < 0 or indices[i+j] >= mesh_node.skin.get_bind_count():
                            valid_influences = false
                        sum += weights[i+j]
                if sum > 0.0 and absf(sum-1.0) >= 0.025:
                    normalized_weights = false
            check(valid_influences, mesh_node.name+" influencias apontam para binds validos")
            check(normalized_weights, mesh_node.name+" pesos de skin normalizados")

    check(skinned_meshes >= 3, "malhas corporais com skin carregadas")
    check(total_surfaces >= skinned_meshes, "superficies de malha carregadas")
    check(rig.head != null and rig.eyes >= 0, "malha facial e blend shape de palpebras encontrados")
    if rig.head != null:
        print("Face | mesh ",rig.head.name," | olhos/blink blend shape ",rig.eyes,
            " | conversa ",rig.mouth," | sorriso ",rig.joy)
    print("QA rig Marley concluido | malhas com skin ",skinned_meshes," | falhas ",failures)
    rig.actor.queue_free()
    quit(0 if failures == 0 else 1)

func _initialize() -> void:
    call_deferred("run")
