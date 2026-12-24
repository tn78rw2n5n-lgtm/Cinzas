import bpy,sys,math
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=root/'Art/Characters'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for name,x,angle in [('Marley',-1.20,10),('Amaric',-.4,-6),('Marquise',.4,9),('Josias',1.2,-12)]:
    with bpy.data.libraries.load(str(out/(name+'.blend')),link=False) as (a,b):b.objects=a.objects
    for ob in b.objects:
        bpy.context.collection.objects.link(ob)
        if ob.parent is None:
            ob.location.x+=x;ob.rotation_euler.z=math.radians(angle)
bpy.ops.mesh.primitive_plane_add(size=200);plane=bpy.context.object
mat=bpy.data.materials.new('Fundo');mat.use_nodes=True
mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.064,.074,.084,1);plane.data.materials.append(mat)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=True
for pos,power,size,c in [((-3,-3,4),400,3,(1,.86,.73)),((3,-3,2),145,4,(.63,.77,1)),((0,2,3),380,3,(1,.89,.78))]:
    bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.color=c;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-7,2.1));cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,.965))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=3.36;scene.camera=cam
scene.render.resolution_x=1584;scene.render.resolution_y=1024;scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(out/'Elenco.png');scene.view_settings.view_transform='AgX'
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        view=area.spaces.active;view.shading.type='MATERIAL';view.overlay.show_overlays=False
        view.region_3d.view_perspective='CAMERA';view.region_3d.view_camera_zoom=7
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Elenco.blend'),compress=True)
bpy.ops.render.render(write_still=True)
