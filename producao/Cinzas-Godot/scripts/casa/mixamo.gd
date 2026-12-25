## Reprodutor de clipes Mixamo convertidos para o rig humano da casa.
## A biblioteca e carregada uma vez; a camada e aplicada depois da locomocao.
extends Node

const LIBRARY := "res://assets/casa/animacoes_mixamo.json"
const BONE_MAP := {
    "bacia": "Hips", "tronco": "Spine2", "cabeca": "Head",
    "ombro_e": "LeftArm", "cotovelo_e": "LeftForeArm", "pulso_e": "LeftHand",
    "ombro_d": "RightArm", "cotovelo_d": "RightForeArm", "pulso_d": "RightHand",
    "quadril_e": "LeftUpLeg", "joelho_e": "LeftLeg", "tornozelo_e": "LeftFoot",
    "quadril_d": "RightUpLeg", "joelho_d": "RightLeg", "tornozelo_d": "RightFoot",
    "polegar_e": "LeftHandThumb1", "polegar_e_meio": "LeftHandThumb2",
    "indicador_e": "LeftHandIndex1", "indicador_e_meio": "LeftHandIndex2",
    "medio_e": "LeftHandMiddle1", "medio_e_meio": "LeftHandMiddle2",
    "anelar_e": "LeftHandRing1", "anelar_e_meio": "LeftHandRing2",
    "mindinho_e": "LeftHandPinky1", "mindinho_e_meio": "LeftHandPinky2",
    "polegar_d": "RightHandThumb1", "polegar_d_meio": "RightHandThumb2",
    "indicador_d": "RightHandIndex1", "indicador_d_meio": "RightHandIndex2",
    "medio_d": "RightHandMiddle1", "medio_d_meio": "RightHandMiddle2",
    "anelar_d": "RightHandRing1", "anelar_d_meio": "RightHandRing2",
    "mindinho_d": "RightHandPinky1", "mindinho_d_meio": "RightHandPinky2"
}

var skeleton: Skeleton3D
var suffix := ""
var clips: Dictionary = {}
var compiled_clips: Dictionary = {}
var _source_clip_count := 0
var _released_source_clip_count := 0
var active_clip: Dictionary = {}
var active_name := ""
var elapsed := 0.0
var weight := 0.0
var target_weight := 0.0
var blend_seconds := 0.18
var hold_last := false
var previous_clip: Dictionary = {}
var previous_elapsed := 0.0
var transition_elapsed := 0.0
var transition_duration := 0.18
var _bone_indices: Dictionary = {}
var _last_root_offset := Vector3.ZERO
var _last_root_base := Vector3.ZERO
var _has_root_application := false

func setup(target: Skeleton3D) -> void:
    skeleton = target
    _bone_indices.clear()
    active_clip.clear()
    active_name = ""
    elapsed = 0.0
    weight = 0.0
    target_weight = 0.0
    previous_clip.clear()
    previous_elapsed = 0.0
    transition_elapsed = 0.0
    transition_duration = 0.18
    _last_root_offset = Vector3.ZERO
    _last_root_base = Vector3.ZERO
    _has_root_application = false
    if skeleton == null or skeleton.get_bone_count() == 0:
        push_error("Mixamo: esqueleto ausente ou sem ossos.")
        return
    suffix = skeleton.get_bone_name(0).trim_prefix("Root")
    for key in BONE_MAP:
        _bone_indices[key] = skeleton.find_bone(BONE_MAP[key] + suffix)
    await _load_library()

func _load_library() -> void:
    if not clips.is_empty():
        return
    if not FileAccess.file_exists(LIBRARY):
        push_warning("Biblioteca Mixamo nao encontrada: " + LIBRARY)
        return
    var file := FileAccess.open(LIBRARY, FileAccess.READ)
    if file == null:
        push_warning("Nao foi possivel abrir a biblioteca Mixamo.")
        return
    var source_text: String = file.get_as_text()
    file.close()
    var parsed = JSON.parse_string(source_text)
    source_text = ""
    if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("clipes") or typeof(parsed["clipes"]) != TYPE_DICTIONARY:
        push_warning("Formato invalido em animacoes_mixamo.json.")
        return
    var processed_clips := 0
    var clip_keys: Array = parsed["clipes"].keys()
    _source_clip_count = clip_keys.size()
    _released_source_clip_count = 0
    for key in clip_keys:
        var clip: Variant = parsed["clipes"][key]
        var compiled: Dictionary = _validate_and_compile_clip(clip)
        if not compiled.is_empty():
            # Validação e conversão acontecem no mesmo percurso pelos quadros.
            # O catálogo público guarda apenas metadados leves.
            clips[key] = {
                "dur": compiled["dur"],
                "loop": compiled["loop"],
                "segura": compiled["segura"]
            }
            compiled_clips[key] = compiled
        else:
            push_warning("Clipe Mixamo ignorado por metadados/quadros invalidos: " + str(key))
        # O JSON completo pode conter dezenas de milhares de amostras.
        # Remove cada fonte assim que ela vira dados compilados para não
        # manter a biblioteca bruta inteira viva durante os yields.
        parsed["clipes"].erase(key)
        clip = null
        _released_source_clip_count += 1
        processed_clips += 1
        # Validação e conversão de cada clipe podem percorrer centenas de
        # amostras. Ceder entre clipes mantém a tela de carregamento responsiva.
        if processed_clips % 2 == 0:
            await get_tree().process_frame

func _finite_number(value: Variant) -> bool:
    var value_type := typeof(value)
    if value_type != TYPE_FLOAT and value_type != TYPE_INT:
        return false
    return not is_nan(float(value)) and not is_inf(float(value))

func _finite_vector(value: Variant, dimensions: int = 3) -> bool:
    if typeof(value) != TYPE_ARRAY or value.size() != dimensions:
        return false
    for component in value:
        if not _finite_number(component):
            return false
    return true

func _validate_and_compile_clip(clip: Variant) -> Dictionary:
    # Faz uma única passagem pelos dados: valida estrutura, fases, canais e
    # vetores enquanto converte as rotações Euler para Quaternion.
    if typeof(clip) != TYPE_DICTIONARY:
        return {}
    if not _finite_number(clip.get("dur", null)) or float(clip["dur"]) <= 0.0:
        return {}
    var frames = clip.get("quadros", null)
    if typeof(frames) != TYPE_ARRAY or frames.size() < 2:
        return {}
    var first_sample: Variant = frames[0]
    if typeof(first_sample) != TYPE_ARRAY or first_sample.size() != 3:
        return {}
    if typeof(first_sample[1]) != TYPE_DICTIONARY or first_sample[1].is_empty():
        return {}
    var expected_bones: Dictionary = first_sample[1].duplicate()
    var has_mapped_channel := false
    for key in expected_bones:
        if BONE_MAP.has(key):
            has_mapped_channel = true
            break
    if not has_mapped_channel:
        return {}

    var previous_phase := -1.0
    var compiled_frames: Array = []
    for sample in frames:
        if typeof(sample) != TYPE_ARRAY or sample.size() != 3:
            return {}
        if not _finite_number(sample[0]):
            return {}
        var phase := float(sample[0])
        if phase < 0.0 or phase > 1.0 or phase < previous_phase:
            return {}
        previous_phase = phase
        if typeof(sample[1]) != TYPE_DICTIONARY or not _finite_vector(sample[2]):
            return {}
        if sample[1].size() != expected_bones.size():
            return {}
        for expected_key in expected_bones:
            if not sample[1].has(expected_key):
                return {}
        var root: Array = sample[2]
        var root_vector := Vector3(root[0], root[1], root[2])
        if root_vector.length() > 2.0:
            return {}

        var compiled_pose: Dictionary = {}
        for bone_key in sample[1]:
            var angles_value: Variant = sample[1][bone_key]
            if not _finite_vector(angles_value):
                return {}
            if BONE_MAP.has(bone_key):
                var angles: Array = angles_value
                compiled_pose[bone_key] = Quaternion.from_euler(
                    Vector3(angles[0], angles[1], angles[2])).normalized()
        compiled_frames.append([phase, compiled_pose, root_vector])

    if absf(float(frames[0][0])) > 0.0001 or absf(float(frames[-1][0]) - 1.0) > 0.0001:
        return {}
    return {
        "dur": float(clip["dur"]),
        "loop": bool(clip.get("loop", false)),
        "segura": bool(clip.get("segura", false)),
        "quadros": compiled_frames
    }

func _valid_clip(clip: Variant) -> bool:
    return not _validate_and_compile_clip(clip).is_empty()

func _compile_clip(source: Dictionary) -> Dictionary:
    # Mantém a API usada pelos testes e pela ferramenta de prévia.
    return _validate_and_compile_clip(source)

func _safe_blend(value: float) -> float:
    if is_nan(value) or is_inf(value):
        return 0.18
    return maxf(0.01, value)

func play_clip(clip_name: String, blend: float = 0.18) -> bool:
    if skeleton == null or skeleton.get_bone_count() == 0:
        push_warning("Mixamo: nao ha esqueleto valido para reproduzir clipes.")
        return false
    if not clips.has(clip_name):
        push_warning("Clipe Mixamo inexistente ou invalido: " + clip_name)
        return false
    if not active_clip.is_empty() and weight > 0.001:
        previous_clip = active_clip
        previous_elapsed = elapsed
        transition_elapsed = 0.0
        transition_duration = _safe_blend(blend)
    else:
        previous_clip.clear()
        transition_elapsed = transition_duration
    active_clip = compiled_clips[clip_name]
    active_name = clip_name
    elapsed = 0.0
    blend_seconds = _safe_blend(blend)
    hold_last = bool(active_clip.get("segura", false))
    target_weight = 1.0
    return true

func stop_clip(blend: float = 0.2) -> void:
    blend_seconds = _safe_blend(blend)
    target_weight = 0.0

func is_playing() -> bool:
    return not active_clip.is_empty() and (weight > 0.001 or target_weight > 0.0)

func is_action_active() -> bool:
    if active_clip.is_empty():
        return false
    if bool(active_clip.get("loop", false)):
        return weight > 0.001 or target_weight > 0.0
    return elapsed < float(active_clip["dur"]) and (weight > 0.001 or target_weight > 0.0)

func available_clips() -> PackedStringArray:
    var result := PackedStringArray()
    for key in clips:
        result.append(key)
    result.sort()
    return result

func mapped_bone_count() -> int:
    var count := 0
    for key in _bone_indices:
        if int(_bone_indices[key]) >= 0:
            count += 1
    return count

func advance(delta: float) -> void:
    if skeleton == null or active_clip.is_empty():
        return
    if is_nan(delta) or is_inf(delta) or delta <= 0.0:
        return
    var step := minf(delta, 0.25)
    weight = move_toward(weight, target_weight, step / blend_seconds)
    var duration := maxf(0.001, float(active_clip["dur"]))
    elapsed += step
    if bool(active_clip.get("loop", false)):
        elapsed = fposmod(elapsed, duration)
    elif elapsed >= duration:
        elapsed = duration
        if not hold_last:
            target_weight = 0.0
    if weight <= 0.0001 and target_weight == 0.0:
        _apply_root_offset(Vector3.ZERO)
        active_clip.clear()
        previous_clip.clear()
        active_name = ""
        elapsed = 0.0
        weight = 0.0
        return

    var incoming := _sample_clip(active_clip, elapsed)
    var incoming_pose: Dictionary = incoming[0]
    var incoming_root: Vector3 = incoming[1]
    var transition := 1.0
    var outgoing_pose: Dictionary = {}
    var outgoing_root := Vector3.ZERO
    if not previous_clip.is_empty():
        var previous_duration := maxf(0.001, float(previous_clip["dur"]))
        previous_elapsed += step
        if bool(previous_clip.get("loop", false)):
            previous_elapsed = fposmod(previous_elapsed, previous_duration)
        else:
            previous_elapsed = minf(previous_elapsed, previous_duration)
        transition_elapsed += step
        transition = clampf(transition_elapsed / transition_duration, 0.0, 1.0)
        var outgoing := _sample_clip(previous_clip, previous_elapsed)
        outgoing_pose = outgoing[0]
        outgoing_root = outgoing[1]
        if transition >= 1.0:
            previous_clip.clear()
            outgoing_pose.clear()
            outgoing_root = Vector3.ZERO

    for key in BONE_MAP:
        var index: int = int(_bone_indices.get(key, -1))
        if index < 0:
            continue
        var current: Quaternion = skeleton.get_bone_pose_rotation(index)
        var has_incoming := incoming_pose.has(key)
        var has_outgoing := outgoing_pose.has(key)
        if not has_incoming and not has_outgoing:
            continue
        var target: Quaternion = current
        if has_outgoing and has_incoming:
            target = outgoing_pose[key].slerp(incoming_pose[key], transition)
        elif has_outgoing:
            # Canais exclusivos do clipe anterior retornam a pose-base.
            target = current.slerp(outgoing_pose[key], 1.0 - transition)
        elif has_incoming:
            # Canais exclusivos do novo clipe entram a partir da pose-base.
            target = current.slerp(incoming_pose[key], transition)
        skeleton.set_bone_pose_rotation(index, current.slerp(target, weight).normalized())

    var root_offset := outgoing_root.lerp(incoming_root, transition) if not outgoing_pose.is_empty() else incoming_root
    _apply_root_offset(root_offset * weight)

func _sample_clip(clip: Dictionary, clip_time: float) -> Array:
    var duration := maxf(0.001, float(clip["dur"]))
    var phase := clampf(clip_time / duration, 0.0, 1.0)
    var pair := _find_frames(clip["quadros"], phase)
    var a: Array = pair[0]
    var b: Array = pair[1]
    var amount: float = pair[2]
    var pose_a: Dictionary = a[1]
    var pose_b: Dictionary = b[1]
    var sampled_pose := {}
    for key in pose_a:
        var qa: Quaternion = pose_a[key]
        var qb: Quaternion = pose_b.get(key, qa)
        sampled_pose[key] = qa.slerp(qb, amount).normalized()
    var root_a: Vector3 = a[2]
    var root_b: Vector3 = b[2]
    var sampled_root := root_a.lerp(root_b, amount)
    return [sampled_pose, sampled_root]

## Substitui o deslocamento aplicado no tick anterior em vez de acumulá-lo.
## Assim a camada Mixamo pode coexistir com a pose procedural sem deriva.
func _apply_root_offset(root_offset: Vector3) -> void:
    var hips: int = int(_bone_indices.get("bacia", -1))
    if hips < 0:
        _last_root_offset = Vector3.ZERO
        return
    var current_position := skeleton.get_bone_pose_position(hips)
    var base_position := current_position
    if _has_root_application and current_position.distance_to(_last_root_base + _last_root_offset) < 0.0001:
        base_position = current_position - _last_root_offset
    skeleton.set_bone_pose_position(hips, base_position + root_offset)
    _last_root_base = base_position
    _last_root_offset = root_offset
    _has_root_application = true

func _find_frames(frames: Array, phase: float) -> Array:
    # Os quadros são validados em ordem crescente. Busca binária reduz a
    # procura do par temporal de O(n) para O(log n), inclusive em clipes longos.
    var low := 1
    var high := frames.size() - 1
    while low < high:
        var middle := (low + high) >> 1
        if float(frames[middle][0]) < phase:
            low = middle + 1
        else:
            high = middle
    var right := low
    var left := right - 1
    var start := float(frames[left][0])
    var finish := float(frames[right][0])
    var amount := 0.0 if is_equal_approx(start, finish) else clampf((phase - start) / (finish - start), 0.0, 1.0)
    return [frames[left], frames[right], amount]
