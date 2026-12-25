extends SceneTree

const Rig = preload("res://scripts/casa/rig.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if ok:
        print("OK ", label)
    else:
        printerr("FALHA ", label)
        failures += 1

func descends_from(rig, child: String, ancestor: String) -> bool:
    var current: int = rig.bone(child)
    var target: int = rig.bone(ancestor)
    while current >= 0:
        if current == target:
            return true
        current = rig.sk.get_bone_parent(current)
    return false

func run() -> void:
    var rig = Rig.new("Marley")
    check(rig.valid, "rig conclui inicialização e fica válido")
    if not rig.valid:
        rig.actor.free()
        quit(1)
        return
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
        check(rig.bone(name) == rig.sk.find_bone(name + rig.suffix),
            "índice em cache corresponde ao esqueleto: " + name)
    if failures > 0:
        quit(failures)
        return

    # Presença de nomes não basta: cada cadeia precisa pertencer à hierarquia
    # correta para que rotação e skinning se propaguem pelo corpo.
    for pair in [
        ["Hips", "Root"], ["Spine", "Hips"], ["Neck", "Spine"], ["Head", "Neck"],
        ["LeftArm", "Spine"], ["LeftForeArm", "LeftArm"], ["LeftHand", "LeftForeArm"],
        ["RightArm", "Spine"], ["RightForeArm", "RightArm"], ["RightHand", "RightForeArm"],
        ["LeftUpLeg", "Hips"], ["LeftLeg", "LeftUpLeg"], ["LeftFoot", "LeftLeg"],
        ["RightUpLeg", "Hips"], ["RightLeg", "RightUpLeg"], ["RightFoot", "RightLeg"]
    ]:
        check(descends_from(rig, pair[0], pair[1]),
            pair[0] + " pertence a cadeia de " + pair[1])

    # Blend shapes faciais: confirma canais e que os valores são limitados.
    check(rig.head != null and rig.eyes >= 0, "canal de piscada facial presente")
    check(rig.mouth >= 0, "canal de fala facial presente")
    check(rig.joy >= 0, "canal de sorriso facial presente")
    if rig.head != null and rig.eyes >= 0:
        rig.face(2.0, -1.0, 3.0)
        check(is_equal_approx(rig.head.get_blend_shape_value(rig.eyes), 1.0),
            "piscada facial limita valor ao intervalo")
        if rig.mouth >= 0:
            check(is_equal_approx(rig.head.get_blend_shape_value(rig.mouth), 0.0),
                "fala facial limita valor ao intervalo")
        if rig.joy >= 0:
            check(is_equal_approx(rig.head.get_blend_shape_value(rig.joy), 1.0),
                "sorriso facial limita valor ao intervalo")
        rig.face(0.0, 0.0, 0.0)

    # Uma rotação global igual à orientação de repouso deve produzir pose
    # identidade. Se o rest local for ignorado, estes testes detectam o desvio.
    var rest_joints := [
        "Hips", "Spine", "Neck", "Head",
        "LeftArm", "LeftForeArm", "RightArm", "RightForeArm",
        "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"
    ]
    for joint in rest_joints:
        var joint_id: int = rig.bone(joint)
        var rest_orientation: Basis = rig.world(joint).basis.orthonormalized()
        rig.turn(joint, rest_orientation)
        var pose_rotation: Quaternion = rig.sk.get_bone_pose_rotation(joint_id)
        check(pose_rotation.angle_to(Quaternion.IDENTITY) < 0.002,
            joint + " preserva a orientação original quando recebe o próprio rest")
        rig.sk.reset_bone_poses()

    # A lógica de IK trabalha no espaço local do ator. Girar ou mover o
    # Node3D não pode mudar as coordenadas anatômicas usadas pelo solver.
    check(rig.at_parent("Root").length() < 0.001,
        "osso Root coincide com a origem compensada do ator")
    var head_actor_local: Vector3 = rig.at("Head")
    var actor_transform: Transform3D = rig.actor.transform
    rig.actor.transform = Transform3D(Basis(Vector3.UP, 0.73) * rig.normalized_basis, Vector3(2.4, 1.1, -3.2))
    check(rig.at("Head").distance_to(head_actor_local) < 0.0001,
        "pose do osso permanece no espaço local após girar/transladar o ator")
    check(rig.point("Head").distance_to(head_actor_local) < 0.0001,
        "referência de repouso e pose atual usam o mesmo espaço local")
    check(rig.at_parent("Head").distance_to(rig.actor.position + (rig.actor.basis * rig.normalized_basis.inverse()) * head_actor_local) < 0.0001,
        "conversão para o espaço do pai do ator é explícita e correta")
    rig.actor.transform = actor_transform

    var hip_rest_position: Vector3 = rig.at("Hips")
    rig.hips(hip_rest_position)
    check(rig.at("Hips").distance_to(hip_rest_position) < 0.001,
        "IK do quadril preserva a posição neutra sem deslocamento")
    rig.sk.reset_bone_poses()

    # Testa os quatro membros com polo paralelo ao alvo. O solver deve criar
    # um plano de flexão alternativo sem colapsar cotovelos ou joelhos.
    for chain in [
        ["LeftUpLeg", "LeftLeg", "LeftFoot"],
        ["RightUpLeg", "RightLeg", "RightFoot"],
        ["LeftArm", "LeftForeArm", "LeftHand"],
        ["RightArm", "RightForeArm", "RightHand"]
    ]:
        var first: String = chain[0]
        var mid: String = chain[1]
        var tip: String = chain[2]
        var start: Vector3 = rig.at(first)
        var goal: Vector3 = rig.at(tip) + Vector3(0.025, 0.018, -0.022)
        var pole: Vector3 = (goal - start).normalized() * 2.0
        var upper_expected: float = Vector3(rig.point(mid)).distance_to(Vector3(rig.point(first)))
        var lower_expected: float = Vector3(rig.point(tip)).distance_to(Vector3(rig.point(mid)))
        rig.solve(first, mid, tip, goal, pole)
        var upper_actual: float = rig.at(mid).distance_to(rig.at(first))
        var lower_actual: float = rig.at(tip).distance_to(rig.at(mid))
        check(rig.at(mid).is_finite() and rig.at(tip).is_finite(),
            first + " mantém articulações finitas com polo degenerado")
        check(absf(upper_actual - upper_expected) < 0.004,
            first + " mantém o comprimento do segmento proximal")
        check(absf(lower_actual - lower_expected) < 0.004,
            first + " mantém o comprimento do segmento distal")
        rig.sk.reset_bone_poses()

    var shoulders: float = Vector3(rig.point("RightArm")).distance_to(Vector3(rig.point("LeftArm")))
    var pelvis: float = Vector3(rig.point("RightUpLeg")).distance_to(Vector3(rig.point("LeftUpLeg")))
    var head_pos: Vector3 = Vector3(rig.point("Head"))
    var hips_pos: Vector3 = Vector3(rig.point("Hips"))
    var head_height: float = head_pos.y-hips_pos.y
    print("Anatomia Marley | ombros %.3f m | quadril %.3f m | cabeca acima do quadril %.3f m" % [shoulders,pelvis,head_height])
    check(shoulders > pelvis and shoulders < 0.9, "largura dos ombros coerente com o quadril")
    check(pelvis > 0.10 and pelvis < 0.65, "largura do quadril dentro da escala humana")
    check(head_height > 0.35 and head_height < 1.15, "cabeca posicionada acima do quadril")

    for side in ["Left","Right"]:
        var arm_length: float = Vector3(rig.point(side+"Arm")).distance_to(Vector3(rig.point(side+"Hand")))
        var leg_length: float = Vector3(rig.point(side+"UpLeg")).distance_to(Vector3(rig.point(side+"Foot")))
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


    # Reconstroi a malha deformada em pose neutra usando os bind poses reais.
    # Isso encontra vertices que estejam longe do corpo mesmo quando o rig existe.
    var body_min := Vector3(INF, INF, INF)
    var body_max := Vector3(-INF, -INF, -INF)
    var body_vertices := 0
    for node in rig.actor.find_children("*", "MeshInstance3D", true, false):
        var mesh_node := node as MeshInstance3D
        if mesh_node.mesh == null or mesh_node.skin == null:
            continue
        # Matrizes de skin são invariantes durante esta auditoria de pose
        # neutra. Calculá-las por bind, fora do loop de vértices, evita
        # reconstruir a mesma transformação milhares de vezes.
        var skin_matrices: Array[Transform3D] = []
        for bind_index in mesh_node.skin.get_bind_count():
            var bone_index: int = mesh_node.skin.get_bind_bone(bind_index)
            if bone_index < 0 or bone_index >= rig.sk.get_bone_count():
                skin_matrices.append(Transform3D.IDENTITY)
            else:
                skin_matrices.append(
                    rig.sk.global_transform
                    * rig.sk.get_bone_global_pose(bone_index)
                    * mesh_node.skin.get_bind_pose(bind_index)
                )
        for surface in mesh_node.mesh.get_surface_count():
            var arrays: Array = mesh_node.mesh.surface_get_arrays(surface)
            var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var bone_indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
            if vertices.is_empty() or bone_indices.size() != vertices.size() * 4 or weights.size() != vertices.size() * 4:
                continue
            var surface_min := Vector3(INF, INF, INF)
            var surface_max := Vector3(-INF, -INF, -INF)
            for vertex_index in vertices.size():
                var skinned := Vector3.ZERO
                var total_weight := 0.0
                for influence in 4:
                    var offset := vertex_index * 4 + influence
                    var weight: float = weights[offset]
                    if weight <= 0.0:
                        continue
                    var bind_index: int = bone_indices[offset]
                    if bind_index < 0 or bind_index >= mesh_node.skin.get_bind_count():
                        continue
                    var bone_matrix: Transform3D = skin_matrices[bind_index]
                    skinned += (bone_matrix * vertices[vertex_index]) * weight
                    total_weight += weight
                if total_weight <= 0.0:
                    continue
                skinned /= total_weight
                if not skinned.is_finite():
                    check(false, mesh_node.name + " possui vertice deformado nao finito")
                    continue
                surface_min = surface_min.min(skinned)
                surface_max = surface_max.max(skinned)
                body_min = body_min.min(skinned)
                body_max = body_max.max(skinned)
                body_vertices += 1
            if surface_min.x != INF:
                var extent := surface_max - surface_min
                print("Malha ", mesh_node.name, " | caixa deformada ", extent)
                check(extent.x < 1.55 and extent.y < 2.25 and extent.z < 1.55,
                    mesh_node.name + " permanece em escala corporal, sem vertices explodidos")
    var body_extent := body_max - body_min
    print("Corpo deformado em repouso | vertices ", body_vertices, " | caixa ", body_extent,
        " | minimo ", body_min, " | maximo ", body_max)
    check(body_vertices > 100, "vertices de todas as malhas com skin foram avaliados")
    check(body_extent.y > 1.35 and body_extent.y < 2.25, "altura total da malha corporal coerente")
    check(body_extent.x > 0.25 and body_extent.x < 1.55, "largura total da malha corporal coerente")
    check(body_extent.z > 0.12 and body_extent.z < 1.55, "profundidade total da malha corporal coerente")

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
