def cameras():
    for j,(t,n,eye,at,lens,move) in enumerate(cortes):
        f1=frame(t)
        f2=frame(cortes[j+1][0] if j+1<len(cortes) else fim)-1
        cam=bpy.data.cameras.new(n);cam.lens=lens;cam.clip_start=.022;cam.clip_end=120
        cam.dof.use_dof=True;cam.dof.aperture_fstop=3.7
        o=bpy.data.objects.new('%02d  %s'%(j+1,n),cam);luz.objects.link(o)
        for f,k in [(f1,0),(f2,1)]:
            e=v(eye)+v(move)*k
            if t<16:e.x+=21
            a=v(at)
            if t<16:a.x+=21
            o.location=e
            o.rotation_euler=(a-e).to_track_quat('-Z','Y').to_euler()
            o.keyframe_insert('location',frame=f);o.keyframe_insert('rotation_euler',frame=f)
            cam.dof.focus_distance=(a-e).length
            cam.dof.keyframe_insert('focus_distance',frame=f)
        c.timeline_markers.new(n,frame=f1).camera=o
        if j==0:c.camera=o
cameras()
c.frame_set(frame(29))
for tela in bpy.data.screens:
    for area in tela.areas:
        if area.type=='VIEW_3D':
            s=area.spaces.active;s.overlay.show_overlays=False
            s.region_3d.view_perspective='CAMERA';s.region_3d.view_camera_zoom=6
            s.shading.type='SOLID';s.shading.color_type='TEXTURE'
            s.shading.show_cavity=True
for a,b,k,txt in falas:
    c.timeline_markers.new(nomes[k]+' • '+txt.replace('\n',' ')[:38],frame=frame(a))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(p/'Uma-noite-qualquer.blend'),compress=False)

