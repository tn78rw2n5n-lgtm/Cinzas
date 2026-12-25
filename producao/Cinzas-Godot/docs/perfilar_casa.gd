extends SceneTree

const SAMPLE_COUNT = 240

func _initialize():
    call_deferred("run")

func _report_phase(house: Node, phase_name: String, csv: FileAccess) -> void:
    var values := PackedFloat32Array()
    for frame in SAMPLE_COUNT:
        var start := Time.get_ticks_usec()
        await process_frame
        values.append(float(Time.get_ticks_usec()-start)/1000.0)
    var ordered := values.duplicate()
    ordered.sort()
    var total := 0.0
    for value in values:
        total += value
    var average_ms := total / float(values.size())
    var p95_ms := ordered[mini(ordered.size()-1, ceili(ordered.size()*.95))]
    var max_ms := ordered[-1]
    var report := {
        "phase": phase_name,
        "samples": values.size(),
        "average_frame_ms": snappedf(average_ms,.01),
        "p95_frame_ms": snappedf(p95_ms,.01),
        "max_frame_ms": snappedf(max_ms,.01),
        "average_fps": snappedf(1000.0/maxf(average_ms,.001),.1)
    }
    print("PERFIL_CASA ",JSON.stringify(report))
    if csv != null:
        for i in values.size():
            csv.store_line("%s,%d,%.3f" % [phase_name,i,values[i]])

func run():
    var load_started := Time.get_ticks_usec()
    var scene: PackedScene = load("res://scenes/casa.tscn")
    var resource_load_ms := float(Time.get_ticks_usec()-load_started)/1000.0
    if scene == null:
        printerr("Não foi possível carregar a casa.")
        quit(2)
        return

    var instantiate_started := Time.get_ticks_usec()
    var house = scene.instantiate()
    var instantiate_ms := float(Time.get_ticks_usec()-instantiate_started)/1000.0
    root.add_child(house)
    var startup_started := Time.get_ticks_usec()
    var startup_frames := 0
    while (not house.get_node("Ambiente").initialized
            or not house.player.initialized
            or not house.sala.initialized
            or not house.startup_complete) and startup_frames < 900:
        await process_frame
        startup_frames += 1
    await process_frame
    var staged_ready_ms := float(Time.get_ticks_usec()-startup_started)/1000.0
    var load_report := {
        "resource_load_ms": snappedf(resource_load_ms,.1),
        "scene_instantiate_ms": snappedf(instantiate_ms,.1),
        "staged_setup_ms": snappedf(staged_ready_ms,.1),
        "staged_frames": startup_frames,
        "mixamo_setup_ms": snappedf(house.player.mixamo_setup_ms,.1),
        "ready": house.get_node("Ambiente").initialized and house.player.initialized and house.sala.initialized and house.startup_complete
    }
    print("PERFIL_CARREGAMENTO ",JSON.stringify(load_report))
    if not load_report.ready:
        printerr("A casa não concluiu a inicialização dentro do limite do perfil.")
        quit(3)
        return

    var csv := FileAccess.open("user://perfil_casa.csv",FileAccess.WRITE)
    if csv != null:
        csv.store_line("phase,frame,frame_ms")

    house.explore(false)
    await process_frame
    var exploration_seek_start: int = house._pose_seek_count
    await _report_phase(house,"exploracao",csv)
    print("PERFIL_AMOSTRAGEM ",JSON.stringify({
        "phase":"exploracao",
        "rendered_frames":SAMPLE_COUNT,
        "background_animation_seeks":house._pose_seek_count-exploration_seek_start,
        "target_pose_rate_hz":30
    }))

    house.cinema(house.SOFA)
    await process_frame
    await _report_phase(house,"cutscene_sofa",csv)

    house.cinema(house.JANTAR)
    await process_frame
    await _report_phase(house,"cutscene_jantar",csv)

    house.leave()
    await process_frame
    await _report_phase(house,"cutscene_celular",csv)

    if csv != null:
        csv.close()
    var memory_mb := float(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576.0
    var objects := Performance.get_monitor(Performance.OBJECT_COUNT)
    var render_objects := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
    var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
    print("PERFIL_RECURSOS ",JSON.stringify({
        "static_memory_mb":snappedf(memory_mb,.1),
        "objects":objects,
        "render_objects_last_frame":render_objects,
        "primitives_last_frame":primitives
    }))
    house.audio.stop()
    house.video.stop()
    house.queue_free()
    await process_frame
    quit(0)
