"""Profile sheet and feet checks for actual exported character motion."""
import bpy,sys,math
from mathutils import Vector
from pathlib import Path
root=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=root/'Art/Animations'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
for i,(clip,frame) in enumerate([('Repouso',23),('Caminhar',1),('Caminhar',7),('Correr',4),('Sentar',14),('Sentado',1)]):
    with bpy.data.libraries.load(str(out/'Marley.blend'),link=False) as (a,b):
        b.objects=a.objects;b.actions=['Marley_'+clip]
    for ob in b.objects:
        bpy.context.collection.objects.link(ob)
        if ob.type=='MESH':body=ob;rig=ob.parent
    rig.animation_data.action=b.actions[0];bpy.context.scene.frame_set(frame)
    deps=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(deps)
    frozen=bpy.data.meshes.new_from_object(ev,depsgraph=deps)
    obj=bpy.data.objects.new(clip,frozen);bpy.context.collection.objects.link(obj)
    for ob in b.objects:ob.hide_render=True
    obj.rotation_euler.z=math.radians(18 if i==0 else 70)
    obj.location.x=(i-2.5)*1.14-.14
    print('Marley',clip,frame,'ground offset',round(min(v.co.z for v in frozen.vertices),4),flush=True)
bpy.ops.mesh.primitive_plane_add(size=200);plane=bpy.context.object
mat=bpy.data.materials.new('Fundo');mat.use_nodes=True
mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.064,.074,.084,1);plane.data.materials.append(mat)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=7;scene.cycles.use_denoising=True
for pos,power,size,c in [((-3,-3,4),400,3,(1,.86,.73)),((3,-3,2),145,4,(.63,.77,1)),((0,2,3),380,3,(1,.89,.78))]:
    bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.color=c;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-7,1.58));cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,.965))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=7.65;scene.camera=cam
scene.render.resolution_x=2080;scene.render.resolution_y=630;scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(out/'Marley-poses.png');scene.view_settings.view_transform='AgX'
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        view=area.spaces.active;view.shading.type='MATERIAL';view.overlay.show_overlays=False
        view.region_3d.view_perspective='CAMERA';view.region_3d.view_camera_zoom=7

bpy.ops.render.render(write_still=True)
