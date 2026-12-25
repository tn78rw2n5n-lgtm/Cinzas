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

func run() -> void:
    var rig = Rig.new("Marley")
    root.add_child(rig.actor)
    var animation_layer = Mixamo.new()
    animation_layer.name = "TesteMixamo"
    rig.actor.add_child(animation_layer)
    animation_layer.setup(rig.sk)

    var clips := animation_layer.available_clips()
    check(clips.size() >= 20, "biblioteca carregou pelo menos 20 clipes validos")
    check(not clips.has("sentado_conversando_sofa_mixamo"), "clipe sem duracao/quadros foi isolado")
    check(animation_layer.mapped_bone_count() >= 15, "mapa encontrou os ossos principais do rig")

    for clip_name in clips:
        var started := animation_layer.play_clip(clip_name, 0.05)
        check(started, "iniciar " + clip_name)
        animation_layer.advance(0.06)
        check(animation_layer.is_playing(), "peso de animacao ativo: " + clip_name)
        animation_layer.stop_clip(0.01)
        animation_layer.advance(0.02)
        check(not animation_layer.is_playing(), "crossfade de saida: " + clip_name)
        rig.sk.reset_bone_poses()

    animation_layer.play_clip("este_clipe_nao_existe", 0.05)
    check(not animation_layer.is_playing(), "nome inexistente nao inicia animacao")

    print("QA Mixamo concluido. Clipes validos: ", clips.size(), " | falhas: ", errors)
    rig.actor.free()
    quit(0 if errors == 0 else 1)
