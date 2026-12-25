extends SceneTree

const Rig = preload("res://scripts/casa/rig.gd")
const Mixamo = preload("res://scripts/casa/mixamo.gd")

var errors := 0

func _initialize() -> void:
    call_deferred("run")

func check(condition: bool, label: String) -> void:
    if condition:
        print("OK ", label)
    else:
        printerr("FALHA ", label)
        errors += 1

func _capture_pose(layer: Node, skeleton: Skeleton3D) -> Dictionary:
    var pose := {}
    for bone_key in layer._bone_indices:
        var index: int = int(layer._bone_indices[bone_key])
        if index >= 0:
            pose[bone_key] = skeleton.get_bone_pose_rotation(index)
    return pose

func _check_pose(layer: Node, skeleton: Skeleton3D, clip_name: String, first_pose: Dictionary) -> void:
    var moved := false
    for bone_key in layer._bone_indices:
        var index: int = int(layer._bone_indices[bone_key])
        if index < 0:
            continue
        var rotation: Quaternion = skeleton.get_bone_pose_rotation(index)
        check(is_finite(rotation.x) and is_finite(rotation.y) and is_finite(rotation.z) and is_finite(rotation.w),
            "rotacao finita em " + clip_name + " / " + bone_key)
        if first_pose.has(bone_key) and absf(first_pose[bone_key].dot(rotation)) < 0.99995:
            moved = true
    check(moved, "pose muda durante a animacao: " + clip_name)

func run() -> void:
    var rig = Rig.new("Marley")
    root.add_child(rig.actor)
    var animation_layer = Mixamo.new()
    animation_layer.name = "TesteMixamo"
    rig.actor.add_child(animation_layer)
    await animation_layer.setup(rig.sk)

    var clips := animation_layer.available_clips()
    check(clips.size() == 22, "22 clipes validos carregados")
    check(not clips.has("sentado_conversando_sofa_mixamo"), "clipe sem duracao/quadros foi isolado")
    var missing_bones := PackedStringArray()
    for bone_key in animation_layer._bone_indices:
        if int(animation_layer._bone_indices[bone_key]) < 0:
            missing_bones.append(bone_key)
    print("Canais mapeados: ", animation_layer.mapped_bone_count(), "/", animation_layer._bone_indices.size())
    print("Canais ausentes no rig: ", missing_bones)
    check(animation_layer.mapped_bone_count() >= 20, "mapa encontrou os ossos essenciais do rig")
    check(not animation_layer.clips[clips[0]].has("quadros"),
        "catálogo mantém metadados leves sem duplicar amostras brutas")
    check(animation_layer._released_source_clip_count == animation_layer._source_clip_count,
        "fontes JSON são liberadas progressivamente após a compilação")
    var preview_scene: PackedScene = load("res://scenes/preview_mixamo.tscn")
    check(preview_scene != null, "cena de auditoria visual pode ser carregada")

    # O validador deve rejeitar dados incompletos sem indexar arrays inválidos.
    var reference_clip: Dictionary = {
        "dur": 1.0,
        "loop": false,
        "segura": false,
        "quadros": [
            [0.0, {"bacia": [0.0, 0.0, 0.0]}, [0.0, 0.0, 0.0]],
            [1.0, {"bacia": [0.2, 0.1, -0.1]}, [0.1, 0.2, -0.1]]
        ]
    }
    check(animation_layer._valid_clip(reference_clip),
        "clipe de referência válido é aceito")
    check(not animation_layer._valid_clip({"dur": 1.0, "quadros": [[0.0], [1.0, {}, [0.0, 0.0, 0.0]]]}),
        "quadro malformado e recusado sem excecao")
    var reference_frames: Array = animation_layer.compiled_clips[clips[0]]["quadros"]
    for phase in [0.0, 0.01, 0.1, 0.25, 0.5, 0.75, 0.99, 1.0]:
        var sampled_pair: Array = animation_layer._find_frames(reference_frames, phase)
        var expected_right := 1
        while expected_right < reference_frames.size() - 1 and float(reference_frames[expected_right][0]) < phase:
            expected_right += 1
        var expected_left := expected_right - 1
        check(is_equal_approx(float(sampled_pair[0][0]), float(reference_frames[expected_left][0]))
            and is_equal_approx(float(sampled_pair[1][0]), float(reference_frames[expected_right][0])),
            "busca binária preserva o par temporal em fase " + str(phase))

    var compiled_reference: Dictionary = animation_layer._compile_clip(reference_clip)
    check(compiled_reference["quadros"].size() == reference_clip["quadros"].size(),
        "compilacao preserva todos os quadros do clipe")
    var compiled_frame: Array = compiled_reference["quadros"][0]
    check(compiled_frame[1] is Dictionary and compiled_frame[2] is Vector3,
        "quadros compilados armazenam quaternions e raiz vetorial")
    for phase in [0.0, 0.13, 0.37, 0.61, 0.88, 1.0]:
        var compiled_sample: Array = animation_layer._sample_clip(
            compiled_reference, phase * float(compiled_reference["dur"]))
        var raw_pair: Array = animation_layer._find_frames(reference_clip["quadros"], phase)
        var raw_a: Array = raw_pair[0]
        var raw_b: Array = raw_pair[1]
        var raw_amount: float = raw_pair[2]
        var angles_a: Array = raw_a[1]["bacia"]
        var angles_b: Array = raw_b[1]["bacia"]
        var expected_rotation := Quaternion.from_euler(
            Vector3(angles_a[0], angles_a[1], angles_a[2])).slerp(
            Quaternion.from_euler(Vector3(angles_b[0], angles_b[1], angles_b[2])), raw_amount).normalized()
        var actual_rotation: Quaternion = compiled_sample[0]["bacia"]
        var expected_root := Vector3(raw_a[2][0], raw_a[2][1], raw_a[2][2]).lerp(
            Vector3(raw_b[2][0], raw_b[2][1], raw_b[2][2]), raw_amount)
        check(absf(expected_rotation.dot(actual_rotation)) > 0.99999,
            "quaternion precompilado preserva a pose em fase " + str(phase))
        var actual_root: Vector3 = compiled_sample[1]
        check(actual_root.distance_to(expected_root) < 0.00001,
            "raiz pré-compilada preserva a interpolação em fase " + str(phase))

    var bad_phase: Dictionary = reference_clip.duplicate(true)
    bad_phase["quadros"][0][0] = 0.1
    check(not animation_layer._valid_clip(bad_phase), "clipe sem amostra inicial em zero e recusado")
    var bad_channels: Dictionary = reference_clip.duplicate(true)
    bad_channels["quadros"][1][1].erase("bacia")
    check(not animation_layer._valid_clip(bad_channels), "clipe com canais inconsistentes e recusado")
    var bad_root: Dictionary = reference_clip.duplicate(true)
    bad_root["quadros"][1][2][1] = 9.0
    check(not animation_layer._valid_clip(bad_root), "deslocamento de raiz fora do envelope e recusado")

    # A composicao precisa substituir o offset anterior e respeitar uma
    # nova base caso a locomocao procedural escreva outra pose entre os ticks.
    var hips_index: int = int(animation_layer._bone_indices["bacia"])
    var hips_baseline: Vector3 = rig.sk.get_bone_pose_position(hips_index)
    var composer_base := hips_baseline + Vector3(0.11, 0.03, -0.04)
    rig.sk.set_bone_pose_position(hips_index, composer_base)
    animation_layer._apply_root_offset(Vector3(0.2, 0.0, 0.0))
    check(rig.sk.get_bone_pose_position(hips_index).distance_to(composer_base + Vector3(0.2, 0.0, 0.0)) < 0.0001,
        "camada aplica primeiro deslocamento sobre a base")
    animation_layer._apply_root_offset(Vector3(0.3, 0.0, 0.0))
    check(rig.sk.get_bone_pose_position(hips_index).distance_to(composer_base + Vector3(0.3, 0.0, 0.0)) < 0.0001,
        "novo deslocamento substitui o anterior sem acumular")
    var procedural_base := composer_base + Vector3(-0.02, 0.08, 0.01)
    rig.sk.set_bone_pose_position(hips_index, procedural_base)
    animation_layer._apply_root_offset(Vector3(0.4, 0.0, 0.0))
    check(rig.sk.get_bone_pose_position(hips_index).distance_to(procedural_base + Vector3(0.4, 0.0, 0.0)) < 0.0001,
        "camada reconhece nova base da locomocao")
    animation_layer._apply_root_offset(Vector3.ZERO)
    check(rig.sk.get_bone_pose_position(hips_index).distance_to(procedural_base) < 0.0001,
        "remocao do offset preserva a base procedural")
    rig.sk.reset_bone_poses()
    hips_baseline = rig.sk.get_bone_pose_position(hips_index)

    # A raiz e uma camada aditiva substituivel, nao um deslocamento acumulado
    # a cada frame. Reproduz e interrompe um clipe longo para detectar deriva.
    check(animation_layer.play_clip("sentar_assento_mixamo", 0.08), "iniciar teste de deslocamento de raiz")
    var maximum_root_delta := 0.0
    for frame in 180:
        animation_layer.advance(1.0 / 60.0)
        var current_delta: float = rig.sk.get_bone_pose_position(hips_index).distance_to(hips_baseline)
        maximum_root_delta = maxf(maximum_root_delta, current_delta)
    print("Raiz Mixamo | maior deslocamento observado ", maximum_root_delta)
    check(maximum_root_delta < 1.0, "deslocamento de raiz nao acumula centenas de vezes")
    animation_layer.stop_clip(0.08)
    for frame in 24:
        animation_layer.advance(1.0 / 60.0)
    check(not animation_layer.is_playing(), "camada Mixamo termina o crossfade")
    check(rig.sk.get_bone_pose_position(hips_index).distance_to(hips_baseline) < 0.002,
        "quadril retorna a base depois de interromper a camada")
    rig.sk.reset_bone_poses()

    # Trocar diretamente entre duas ações ativas deve interpolar a pose
    # anterior para a nova sem um salto de articulação ou de quadril.
    check(animation_layer.play_clip("sentar_rindo_mesa_mixamo", 0.12),
        "iniciar ação de origem para teste de transição")
    for frame in 24:
        animation_layer.advance(1.0 / 60.0)
    var transition_pose := _capture_pose(animation_layer, rig.sk)
    var transition_hips: Vector3 = rig.sk.get_bone_pose_position(hips_index)
    check(animation_layer.play_clip("beber_cafe_mixamo", 0.18),
        "solicitar segunda ação durante a primeira")
    animation_layer.advance(1.0 / 240.0)
    var largest_transition_angle := 0.0
    for bone_key in transition_pose:
        var index: int = int(animation_layer._bone_indices[bone_key])
        var current: Quaternion = rig.sk.get_bone_pose_rotation(index)
        largest_transition_angle = maxf(largest_transition_angle,
            transition_pose[bone_key].angle_to(current))
    var transition_root_delta := rig.sk.get_bone_pose_position(hips_index).distance_to(transition_hips)
    print("Transição Mixamo | maior salto angular ", largest_transition_angle,
        " | deslocamento da raiz ", transition_root_delta)
    check(largest_transition_angle < 0.12,
        "troca de clipe preserva continuidade angular no primeiro tick")
    check(transition_root_delta < 0.05,
        "troca de clipe preserva continuidade do quadril")
    for frame in 48:
        animation_layer.advance(1.0 / 60.0)
    check(animation_layer.previous_clip.is_empty(),
        "clipe anterior e liberado ao concluir o crossfade")
    animation_layer.stop_clip(0.08)
    for frame in 24:
        animation_layer.advance(1.0 / 60.0)
    rig.sk.reset_bone_poses()

    # Ações podem ter conjuntos diferentes de canais. Canais que existem
    # apenas na ação de saída precisam retornar gradualmente à pose-base.
    check(animation_layer.play_clip("sentar_rindo_mesa_mixamo", 0.12),
        "iniciar clipe completo antes de transição parcial")
    for frame in 24:
        rig.sk.reset_bone_poses()
        animation_layer.advance(1.0 / 60.0)
    var left_arm_index: int = int(animation_layer._bone_indices["ombro_e"])
    var outgoing_left_angle: float = rig.sk.get_bone_pose_rotation(left_arm_index).get_angle()
    check(outgoing_left_angle > 0.05, "clipe de origem anima o ombro esquerdo")
    check(animation_layer.play_clip("juntar_objetos_mixamo", 0.18),
        "iniciar clipe com conjunto parcial de canais")
    for frame in 6:
        rig.sk.reset_bone_poses()
        animation_layer.advance(1.0 / 60.0)
    var middle_left_angle: float = rig.sk.get_bone_pose_rotation(left_arm_index).get_angle()
    check(middle_left_angle < outgoing_left_angle and middle_left_angle > 0.01,
        "canal exclusivo da ação anterior diminui durante a transição")
    for frame in 12:
        rig.sk.reset_bone_poses()
        animation_layer.advance(1.0 / 60.0)
    check(rig.sk.get_bone_pose_rotation(left_arm_index).get_angle() < 0.01,
        "canal exclusivo da ação anterior retorna à pose-base")
    animation_layer.stop_clip(0.08)
    for frame in 24:
        rig.sk.reset_bone_poses()
        animation_layer.advance(1.0 / 60.0)
    rig.sk.reset_bone_poses()

    for clip_name in clips:
        check(animation_layer.play_clip(clip_name, 0.08), "iniciar " + clip_name)
        var clip: Dictionary = animation_layer.clips[clip_name]
        var duration := float(clip["dur"])
        var elapsed := 0.0
        var first_pose := {}
        var captured := false
        while elapsed < duration:
            var step := minf(1.0 / 30.0, duration - elapsed)
            animation_layer.advance(step)
            elapsed += step
            if not captured and elapsed >= duration * 0.25:
                first_pose = _capture_pose(animation_layer, rig.sk)
                captured = true
        _check_pose(animation_layer, rig.sk, clip_name, first_pose)

        var loops := bool(clip.get("loop", false))
        var holds := bool(clip.get("segura", false))
        if loops:
            check(animation_layer.is_playing(), "loop continua visivel: " + clip_name)
            check(animation_layer.is_action_active(), "loop continua bloqueando movimento: " + clip_name)
            animation_layer.stop_clip(0.08)
            animation_layer.advance(0.1)
        elif holds:
            check(animation_layer.is_playing(), "pose final continua visivel: " + clip_name)
            check(not animation_layer.is_action_active(), "pose retida libera movimento: " + clip_name)
            animation_layer.stop_clip(0.08)
            animation_layer.advance(0.1)
        else:
            check(not animation_layer.is_action_active(), "acao unica libera movimento: " + clip_name)
            animation_layer.advance(0.1)
            check(not animation_layer.is_playing(), "crossfade da acao termina: " + clip_name)
        rig.sk.reset_bone_poses()

    check(not animation_layer.play_clip("este_clipe_nao_existe", 0.05),
        "nome inexistente e recusado")
    check(animation_layer.play_clip("beber_cafe_mixamo", 0.12),
        "iniciar clipe antes de reconfigurar o esqueleto")
    animation_layer.advance(0.05)
    var elapsed_before_invalid_delta := animation_layer.elapsed
    animation_layer.advance(INF)
    check(is_equal_approx(animation_layer.elapsed, elapsed_before_invalid_delta),
        "delta infinito e ignorado sem corromper o relogio")
    animation_layer.setup(rig.sk)
    check(not animation_layer.is_playing() and animation_layer.active_clip.is_empty(),
        "setup reinicia clipe ativo ao trocar ou reconfigurar o rig")
    check(animation_layer.weight == 0.0 and animation_layer.target_weight == 0.0,
        "setup reinicia pesos de mistura")
    check(animation_layer.previous_clip.is_empty() and not animation_layer._has_root_application,
        "setup limpa transicao anterior e estado do deslocamento da raiz")
    check(animation_layer.play_clip("beber_cafe_mixamo", INF),
        "clipe aceita fallback seguro para duracao de mistura invalida")
    check(is_equal_approx(animation_layer.blend_seconds, 0.18),
        "duracao de mistura infinita usa valor padrao finito")
    animation_layer.advance(10.0)
    check(is_equal_approx(animation_layer.elapsed, 0.25),
        "salto de frame e limitado para proteger a amostragem")
    animation_layer.stop_clip(0.08)
    animation_layer.advance(0.1)

    print("QA Mixamo concluido. Clipes validos: ", clips.size(), " | falhas: ", errors)
    quit(0 if errors == 0 else 1)
