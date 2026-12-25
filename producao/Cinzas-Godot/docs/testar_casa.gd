extends SceneTree
var c
var visual = DisplayServer.get_name()!="headless"
var p
var path = ProjectSettings.globalize_path("res://../Prologo/Previa/Godot").simplify_path()+"/"
var errors = 0

func _initialize():
    call_deferred("run")

func check(ok,label):
    if not ok:
        printerr("FALHA ",label)
        errors += 1
    else: print("OK ",label)

func walk(x,z,running=false):
    var highest = 0.
    var target = Vector3(x,0,z)
    for k in 260:
        var offset = target-p.position
        offset.y = 0.
        if offset.length()<.114: break
        var v = offset.rotated(Vector3.UP,-p.yaw).normalized()
        p.stick = Vector2(v.x,v.z)*(1.15 if running and offset.length()>.69 else 1.)
        highest = maxf(highest,p.speed)
        if visual and running and k==32: await snap("correndo")
        await physics_frame
    if running: check(highest>3.,"corrida pelo vão da copa")
    p.stick = Vector2.ZERO
    for k in 9: await physics_frame
    check(p.position.distance_to(target)<.2, "alvo "+str(target)+" posição "+str(p.position))

func snap(label):
    if not visual: return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg(path+"g-"+label+".jpg",.95)

func run():
    if visual: DirAccess.make_dir_recursive_absolute(path)
    c = load("res://scenes/casa.tscn").instantiate()
    root.add_child(c)
    current_scene = c
    p = c.player
    var startup_frames := 0
    while (not c.get_node("Ambiente").initialized or not p.initialized or not c.sala.initialized or not c.startup_complete) and startup_frames < 900:
        await process_frame
        startup_frames += 1
    await process_frame
    check(startup_frames > 0, "inicialização pesada distribuída após os primeiros frames")
    check(c.ui != null and not c.ui.loading, "véu de carregamento removido apenas após a preparação")
    check(not p.initialization_failed, "rig e biblioteca de locomoção do Marley preparados")
    check(not c.sala.initialization_failed, "dependências da cutscene foram carregadas")
    check(c.phase==c.NOTICIAS and c.video.is_playing(),"plantão")
    check(c.video.stream != null and c.audio_casa != null and c.audio_noite != null,
        "vídeo e trilhas foram carregados em background")
    check(c.film != null and not c.takes.is_empty() and not c.lines.is_empty(),
        "animação, câmeras e falas do elenco foram preparados")
    check(c.get_node("Ambiente").layout_ready,"layout ampliado inicializado")
    check(not c.get_node("Interior/Sala • estrutura").visible,"estrutura antiga da sala substituída")
    check(absf(c.get_node("Interior/Sala • sofá e tapete").position.z-1.76)<.01,"mobiliário da sala deslocado 1,76 m")
    check(c.get_node_or_null("Ambiente/ArquiteturaAmpliada")!=null,"corredor e paredes novas presentes")
    check(c.get_node("Ambiente").clutter_removed>=1,"decoração redundante removida")
    var inactive_reverb_zone: int = c.get_node("Ambiente")._reverb_zone
    c.get_node("Ambiente")._process(0.2)
    check(c.get_node("Ambiente")._reverb_zone == inactive_reverb_zone,
        "ambiente não recalcula acústica enquanto o jogador está inativo")
    var house = c.get_node("Ambiente")
    check(house.get_node_or_null("PortaCorredor/FolhaComColisao/Maçaneta")!=null,"maçaneta física presente")
    check(house.door_open,"porta começa aberta para circulação")
    house.toggle_door()
    check(not house.door_open,"interação fecha a porta")
    house.toggle_door()
    check(house.door_open,"interação reabre a porta")
    var clearance = house.validate_clearance()
    check(clearance.door_fits and clearance.furniture_clear,"folga entre porta, corredor e mobiliário")
    check(clearance.corridor_width>clearance.door_width,"corredor mantém margem lateral")
    if visual: check(house.room_reverb!=null and house.reverb_bus>=0,"ônibus de reverberação preparado")
    else: check(house.reverb_bus==-1,"áudio isolado no runner headless")
    check(house.dust!=null and house.natural_light!=null,"poeira e luz natural criadas")
    check(house.room_groups.size()>0,"grupos da sala preparados para oclusão")
    house.update_room_visibility(Vector3(0,0,-1.2),true)
    check(not house.room_groups[0].visible,"sala oculta quando o jogador está na copa")
    house.update_room_visibility(Vector3(0,0,5.2),true)
    check(house.room_groups[0].visible,"sala reaparece na passagem")
    check(load("res://docs/perfilar_casa.gd")!=null,"perfilador de desempenho pode ser carregado")
    check(p._foot_rest_inverse.size()==2,"bases inversas dos pés pré-calculadas para a passada")
    check(p.footstep_streams.size()==3,"três superfícies sonoras preparadas")
    check(p.footstep_streams["madeira"].data.size()>0 and p.footstep_streams["ceramica"].data.size()>0 and p.footstep_streams["tapete"].data.size()>0,"amostras de passos geradas")
    check(p.arm.shape is SphereShape3D and p.arm.margin>=.1,"câmera com colisão e margem segura")

    if visual:
        await create_timer(2.).timeout
        await snap("plantao")
    c.cinema(c.SOFA)
    check(c.phase==c.SOFA and c.cam.current,"sofá")
    var seeks_before_cached_frame: int = c._pose_seek_count
    var camera_before_cached_frame: int = c._camera_update_count
    c.direct(c.INICIO + .02)
    check(c._pose_seek_count == seeks_before_cached_frame,
        "AnimationPlayer não repete seek dentro da mesma amostra de 12 Hz")
    check(c._camera_update_count == camera_before_cached_frame,
        "diretor não reatribui a mesma câmera dentro da amostra")
    c.clock = 21.2
    await create_timer(.55).timeout
    await snap("sentado")
    c.clock = 27.73
    for k in 12: await physics_frame
    var exploration_seeks_before: int = c._pose_seek_count
    for frame in 6: await process_frame
    check(c._pose_seek_count - exploration_seeks_before <= 5,
        "animação de fundo não executa seek em todos os frames renderizados")
    check(c.phase==c.EXPLORAR and p.camera.current,"entrada no controle")
    check(not c.get_node("Elenco/Marley").visible,"apenas um Marley")
    c.pause_game()
    check(not p.is_physics_processing(),"pausa")
    c.pause_game()
    await create_timer(.66).timeout
    await snap("casa")
    await walk(1.81,7.11)
    await walk(1.82,1.62,true)
    await walk(-1.45,1.58)
    await walk(-1.5,.88)
    check(c.nearby()=="Sentar para jantar","ação na mesa")
    if errors: quit(2);return
    c.act()
    await process_frame
    check(c.phase==c.JANTAR and not p.visible,"jantar")
    c.clock = 33.8
    await process_frame
    await process_frame
    check(c.ui.who=="JOSIAS","sincronismo")
    await create_timer(.52).timeout
    await snap("jantar")
    c.clock = 98.91
    for k in 8: await physics_frame
    check(c.phase==c.VOLTAR,"saída do jantar")
    await walk(-1.45,1.64)
    await walk(1.74,1.65)
    await walk(1.84,6.2)
    await walk(.26,7.38)
    check(c.nearby()=="Pegar o celular no sofá","ação no sofá")
    if errors: quit(3);return
    c.act()
    await process_frame
    check(c.phase==c.CELULAR and c.sala.visible and not p.visible,"retorno ao sofá")
    c.clock = 6.78
    await create_timer(.65).timeout
    await snap("celular")
    check(c.ui.messages.size()>0,"mensagens do roteiro")
    c.clock = c.sala.calls-.1
    await create_timer(3.34).timeout
    check(c.sala.mother.visible,"chegada da Marquise")
    await snap("mae")
    c.clock = c.sala.duration-.025
    for k in 10: await process_frame
    check(c.phase==c.LIVRE and p.camera.current and p.enabled,"controle após conversa")
    c.audio.stop()
    c.video.stop()
    await create_timer(.28).timeout
    c.queue_free()
    await process_frame
    await create_timer(.3).timeout
    print("Fim do percurso. Falhas ",errors)
    quit(errors)
