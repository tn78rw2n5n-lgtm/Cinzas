## Espaço anatômico do ator em metros com a frente em -Z e o chão em Y=0.
extends RefCounted
var actor: Node3D
var sk: Skeleton3D
var head: MeshInstance3D
var suffix: String
var original: Dictionary = {}
var bone_indices: Dictionary = {}
var valid := false
var normalized_basis: Basis = Basis.IDENTITY
var eyes = -1
var mouth = -1
var joy = -1

## As malhas/skins importadas são imutáveis durante a execução. A validação
## completa dos pesos custa O(vertices × influências) e pode ser reutilizada
## entre instâncias do mesmo personagem (Marley aparece em gameplay e cutscene).
static var _skin_validation_cache: Dictionary = {}
const MAX_RUNTIME_SKIN_SAMPLES := 256

func _init(who: String):
    var packed: PackedScene = load("res://assets/casa/"+who+".scn") as PackedScene
    if packed == null:
        push_error("Rig " + who + ": cena do personagem nao pode ser carregada.")
        actor = Node3D.new()
        return
    actor = packed.instantiate() as Node3D
    if actor == null:
        push_error("Rig " + who + ": a cena nao possui um ator Node3D valido.")
        actor = Node3D.new()
        return
    sk = actor.get_node_or_null("Skeleton3D") as Skeleton3D
    if sk == null or sk.get_bone_count() == 0:
        push_error("Rig " + who + ": Skeleton3D ausente ou vazio.")
        return
    suffix = sk.get_bone_name(0).trim_prefix("Root")
    # Resolve os nomes uma única vez. O solver consulta os mesmos ossos
    # repetidamente em cada atualização de pose; find_bone em toda chamada
    # adicionava trabalho evitável no caminho quente de animação/IK.
    bone_indices.clear()
    for bone_index in sk.get_bone_count():
        var normalized_name := sk.get_bone_name(bone_index).trim_suffix(suffix)
        bone_indices[normalized_name] = bone_index
    sk.reset_bone_poses()
    # Normaliza a orientacao usando os eixos do esqueleto em espaco do ator.
    # A posicao do Root precisa ser compensada no mesmo espaco local; misturar
    # coordenadas globais e locais desloca a malha em relacao ao corpo/cabeca.
    var root_id: int = bone("Root")
    var hips_id: int = bone("Hips")
    var left_arm_id: int = bone("LeftArm")
    var right_arm_id: int = bone("RightArm")
    if root_id < 0 or hips_id < 0 or left_arm_id < 0 or right_arm_id < 0:
        push_error("Rig " + str(who) + ": ossos estruturais ausentes (Root/Hips/arms).")
        return
    var required_chains := [
        ["Hips", "Root"], ["Spine", "Hips"], ["Neck", "Spine"], ["Head", "Neck"],
        ["LeftArm", "Spine"], ["LeftForeArm", "LeftArm"], ["LeftHand", "LeftForeArm"],
        ["RightArm", "Spine"], ["RightForeArm", "RightArm"], ["RightHand", "RightForeArm"],
        ["LeftUpLeg", "Hips"], ["LeftLeg", "LeftUpLeg"], ["LeftFoot", "LeftLeg"],
        ["RightUpLeg", "Hips"], ["RightLeg", "RightUpLeg"], ["RightFoot", "RightLeg"]
    ]
    for chain in required_chains:
        var child: String = chain[0]
        var ancestor: String = chain[1]
        if not _descends_from(child, ancestor):
            push_error("Rig " + str(who) + ": hierarquia invalida entre " + child + " e " + ancestor + ".")
            return
    var root_rest: Transform3D = sk.get_bone_global_rest(root_id)
    var hips_rest: Transform3D = sk.get_bone_global_rest(hips_id)
    var left_rest: Transform3D = sk.get_bone_global_rest(left_arm_id)
    var right_rest: Transform3D = sk.get_bone_global_rest(right_arm_id)
    var actor_basis := actor.basis
    var up := (actor_basis * sk.transform.basis * (hips_rest.origin-root_rest.origin)).normalized()
    var right := (actor_basis * sk.transform.basis * (right_rest.origin-left_rest.origin)).normalized()
    if up.length_squared() < 0.99 or right.length_squared() < 0.99 or absf(right.dot(up)) > 0.35:
        push_error("Rig " + str(who) + ": eixos anatomicos invalidos no esqueleto.")
        return
    var source_basis := Basis(right,up,right.cross(up)).orthonormalized()
    actor.basis = source_basis.inverse() * actor_basis
    var root_in_actor: Vector3 = (sk.transform * root_rest).origin
    actor.position = -(actor.basis * root_in_actor)
    # O basis normalizado carrega a escala do modelo (mm -> m) e a correção
    # de orientação. Guardamos sem a translação para o IK não depender do yaw.
    normalized_basis = actor.basis
    for i in sk.get_bone_count():
        original[sk.get_bone_name(i).trim_suffix(suffix)] = normalized_basis * sk.transform * sk.get_bone_global_rest(i)
    for node in actor.find_children("*","MeshInstance3D",true,false):
        if node.name.begins_with("Celular"): node.hide()
        if node.skin!=null:
            node.custom_aabb = AABB(Vector3(-155.,-142.,-250.),Vector3(310.,284.,325.))
        if node.get_blend_shape_count()>0:
            for k in node.get_blend_shape_count(): node.set_blend_shape_value(k,0.)
            if node.find_blend_shape_by_name("Pálpebras")>=0:
                head = node
                eyes = node.find_blend_shape_by_name("Pálpebras")
                mouth = node.find_blend_shape_by_name("Conversa")
                joy = node.find_blend_shape_by_name("Sorriso")
    if head == null or eyes < 0 or mouth < 0 or joy < 0:
        push_error("Rig " + str(who) + ": blend shapes essenciais do rosto ausentes.")
        return
    if not _validate_skinning(who):
        return
    # Só libera o personagem depois de concluir toda a configuração estrutural.
    valid = true

func _validate_skinning(who: String) -> bool:
    if bool(_skin_validation_cache.get(who, false)):
        return true
    var skinned_meshes := 0
    for node in actor.find_children("*", "MeshInstance3D", true, false):
        var mesh_node := node as MeshInstance3D
        if mesh_node.skin == null:
            continue
        if mesh_node.mesh == null:
            push_error("Rig " + who + ": " + mesh_node.name + " tem Skin sem Mesh.")
            return false
        skinned_meshes += 1
        for bind_index in mesh_node.skin.get_bind_count():
            var bone_index: int = mesh_node.skin.get_bind_bone(bind_index)
            if bone_index < 0 or bone_index >= sk.get_bone_count():
                push_error("Rig " + who + ": bind invalido em " + mesh_node.name + ".")
                return false
        for surface in mesh_node.mesh.get_surface_count():
            var arrays: Array = mesh_node.mesh.surface_get_arrays(surface)
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
            if indices.size() != weights.size() or indices.size() % 4 != 0 or weights.is_empty():
                push_error("Rig " + who + ": pesos de skin inconsistentes em " + mesh_node.name + ".")
                return false
            # O jogo precisa de uma validação rápida no arranque. A auditoria
            # exaustiva de todos os vértices continua em docs/testar_rig_marley.gd;
            # aqui amostramos pontos distribuídos pela superfície para não
            # percorrer centenas de milhares de influências na tela de loading.
            var vertex_count := weights.size() >> 2
            var sample_count := mini(vertex_count, MAX_RUNTIME_SKIN_SAMPLES)
            for sample_index in sample_count:
                var vertex_offset := int(round(
                    float(sample_index) * float(vertex_count - 1)
                    / float(maxi(1, sample_count - 1))
                )) * 4
                var total := 0.0
                for influence in 4:
                    var offset := vertex_offset + influence
                    var weight: float = weights[offset]
                    if is_nan(weight) or is_inf(weight) or weight < 0.0:
                        push_error("Rig " + who + ": peso nao finito/negativo em " + mesh_node.name + ".")
                        return false
                    if weight > 0.0:
                        var bind_index: int = indices[offset]
                        if bind_index < 0 or bind_index >= mesh_node.skin.get_bind_count():
                            push_error("Rig " + who + ": influencia aponta para bind inexistente em " + mesh_node.name + ".")
                            return false
                        total += weight
                if total > 0.0 and absf(total - 1.0) > 0.025:
                    push_error("Rig " + who + ": pesos nao normalizados em " + mesh_node.name + ".")
                    return false
    if skinned_meshes < 3:
        push_error("Rig " + who + ": menos de tres malhas com skin foram encontradas.")
        return false
    _skin_validation_cache[who] = true
    return true

func _descends_from(child: String, ancestor: String) -> bool:
    var current: int = bone(child)
    var target: int = bone(ancestor)
    while current >= 0:
        if current == target:
            return true
        current = sk.get_bone_parent(current)
    return false

func bone(key: String) -> int:
    if sk == null:
        return -1
    return int(bone_indices.get(key, -1))
func bind(key: String) -> Transform3D:
    var id: int = bone(key)
    if id < 0:
        push_error("Rig: osso inexistente ao consultar bind: " + key)
        return Transform3D.IDENTITY
    return normalized_basis * sk.transform * sk.get_bone_global_rest(id)
func point(key: String) -> Vector3:
    if not original.has(key):
        push_error("Rig: ponto anatômico inexistente: " + key)
        return Vector3.ZERO
    var rest: Transform3D = original[key]
    return rest.origin
func world(key: String) -> Transform3D:
    var id: int = bone(key)
    if id < 0:
        push_error("Rig: osso inexistente ao consultar pose: " + key)
        return Transform3D.IDENTITY
    return normalized_basis * sk.transform * sk.get_bone_global_pose(id)
## Posição em espaço local do ator, usada pelo solver e pelos ciclos.
func at(key: String) -> Vector3:
    return world(key).origin

## Posição no espaço do pai do ator, para objetos irmãos como o celular.
func at_parent(key: String) -> Vector3:
    return actor.position + (actor.basis * normalized_basis.inverse()) * at(key)
func parent(key: String) -> Transform3D:
    var id: int = bone(key)
    if id < 0:
        push_error("Rig: osso inexistente ao consultar pai: " + key)
        return Transform3D.IDENTITY
    var parent_id: int = sk.get_bone_parent(id)
    if parent_id < 0:
        push_error("Rig: o osso " + key + " não possui pai.")
        return Transform3D.IDENTITY
    return normalized_basis * sk.transform * sk.get_bone_global_pose(parent_id)
func turn(key: String, orientation: Basis) -> void:
    var id: int = bone(key)
    if id < 0:
        push_error("Rig: não é possível girar o osso inexistente " + key)
        return
    # A pose é aplicada depois do transform de repouso do próprio osso.
    # Converter apenas pelo pai ignora a orientação local do rest e inclina
    # braços/pernas em eixos diferentes dos usados pelo modelo importado.
    var rest_frame: Transform3D = parent(key) * sk.get_bone_rest(id)
    var local: Basis = rest_frame.basis.orthonormalized().inverse() * orientation.orthonormalized()
    sk.set_bone_pose_rotation(id, local.orthonormalized().get_rotation_quaternion())
func offset(key: String, angles: Vector3) -> void:
    turn(key,Basis.from_euler(angles)*original[key].basis.orthonormalized())
func hips(target: Vector3) -> void:
    var id: int = bone("Hips")
    if id < 0:
        push_error("Rig: osso Hips ausente; deslocamento de quadril cancelado.")
        return
    # Godot espera a posição de pose no espaço do pai do osso. O frame já
    # está em coordenadas locais do ator; não aplicar o rest duas vezes.
    sk.set_bone_pose_position(id, parent("Hips").affine_inverse() * target)
func aim(key: String, child: String, direction: Vector3) -> void:
    var current_direction: Vector3 = at(child) - at(key)
    if current_direction.length_squared() < 0.000001 or direction.length_squared() < 0.000001:
        push_error("Rig: direção degenerada ao orientar " + key + " para " + child)
        return
    var base: Basis = world(key).basis.orthonormalized()
    var change := Quaternion(current_direction.normalized(), direction.normalized())
    turn(key, Basis(change) * base)
func solve(first: String, mid: String, tip: String, goal: Vector3, pole: Vector3) -> void:
    # Triângulo de comprimentos fixos. O polo mantém o joelho ou cotovelo
    # no mesmo plano de flexão, inclusive junto ao limite de extensão.
    var a: float = point(mid).distance_to(point(first))
    var b: float = point(tip).distance_to(point(mid))
    if a < 0.001 or b < 0.001:
        push_error("Rig: segmento degenerado na cadeia " + first + " / " + mid + " / " + tip)
        return
    var ray: Vector3 = goal - at(first)
    if ray.length_squared() < 0.000001:
        push_error("Rig: alvo coincide com a origem da cadeia " + first)
        return
    var min_reach: float = absf(a-b) + 0.001
    var max_reach: float = a+b-0.001
    if max_reach <= min_reach:
        push_error("Rig: alcance inválido na cadeia " + first + " / " + tip)
        return
    var dist: float = clampf(ray.length(), min_reach, max_reach)
    var axis: Vector3 = ray.normalized()
    var along: float = (a*a-b*b+dist*dist)/(2.*dist)
    var bend: float = sqrt(maxf(0.,a*a-along*along))
    var bend_axis: Vector3 = pole.slide(axis)
    if bend_axis.length_squared() < 0.0001:
        var fallback: Vector3 = Vector3.RIGHT if absf(axis.dot(Vector3.RIGHT)) < 0.9 else Vector3.UP
        bend_axis = fallback.slide(axis)
    bend_axis = bend_axis.normalized()
    var next: Vector3 = axis*along + bend_axis*bend
    aim(first,mid,next)
    aim(mid,tip,axis*dist-next)
func palm(side: String, line: Vector3, thumb: Vector3, curl: float) -> void:
    var key = side+"Hand"
    var dir = line.normalized()
    aim(key,key+"Middle1",dir)
    var span = (at(key+"Index1")-at(key+"Pinky1")).slide(dir).normalized()
    var angle = span.signed_angle_to(thumb.slide(dir).normalized(),dir)
    turn(key,Basis(dir,angle)*world(key).basis.orthonormalized())
    var local_axis = (point(key+"Index1")-point(key+"Pinky1")).normalized()
    var sign_side = -1. if side=="Left" else 1.
    for f in ["Index","Middle","Ring","Pinky"]:
        for j in [1,2,3]:
            var id = key+f+str(j)
            var k = bone(id)
            if k<0: continue
            var axis = (original[id].basis.inverse()*local_axis).normalized()
            var angle_digit = [.0,.66,.95,.56][j]*sign_side*curl
            # A rotação de pose é relativa ao rest; multiplicar novamente a
            # rotação de repouso duplicava a orientação dos dedos importados.
            sk.set_bone_pose_rotation(k,Quaternion(axis,angle_digit).normalized())
func face(blink: float, talk: float, smile: float = 0.) -> void:
    if head:
        head.set_blend_shape_value(eyes,clampf(blink,0.,1.))
        if mouth>=0: head.set_blend_shape_value(mouth,clampf(talk,0.,1.))
        if joy>=0: head.set_blend_shape_value(joy,clampf(smile,0.,1.))

