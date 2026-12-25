extends SceneTree

const SAMPLE_COUNT = 360
var samples := PackedFloat32Array()

func _initialize():
    call_deferred("run")

func run():
    var scene: PackedScene = load("res://scenes/casa.tscn")
    if scene == null:
        printerr("Não foi possível carregar a casa.")
        quit(2)
        return
    var house = scene.instantiate()
    root.add_child(house)
    await process_frame
    house.explore(false)
    await process_frame
    samples.clear()
    for frame in SAMPLE_COUNT:
        var start = Time.get_ticks_usec()
        await process_frame
        var elapsed_ms = float(Time.get_ticks_usec()-start)/1000.
        samples.append(elapsed_ms)
    samples.sort()
    var total = 0.
    for value in samples: total += value
    var average_ms = total/float(samples.size())
    var p95_ms = samples[mini(samples.size()-1,ceili(samples.size()*.95))]
    var max_ms = samples[-1]
    var fps = 1000./maxf(average_ms,.001)
    var memory_mb = float(Performance.get_monitor(Performance.MEMORY_STATIC))/1048576.
    var objects = Performance.get_monitor(Performance.OBJECT_COUNT)
    var render_objects = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
    var primitives = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
    var report = {
        "samples":samples.size(),
        "average_frame_ms":snappedf(average_ms,.01),
        "p95_frame_ms":snappedf(p95_ms,.01),
        "max_frame_ms":snappedf(max_ms,.01),
        "average_fps":snappedf(fps,.1),
        "static_memory_mb":snappedf(memory_mb,.1),
        "objects":objects,
        "render_objects_last_frame":render_objects,
        "primitives_last_frame":primitives
    }
    print("PERFIL_CASA ",JSON.stringify(report))
    var file = FileAccess.open("user://perfil_casa.csv",FileAccess.WRITE)
    if file != null:
        file.store_line("frame_ms")
        for value in samples: file.store_line(str(snappedf(value,.001)))
        file.close()
    house.audio.stop()
    house.video.stop()
    house.queue_free()
    quit(0)
