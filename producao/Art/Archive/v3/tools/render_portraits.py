"""Frame each family member with matching key and rim lights."""
import bpy,sys
from mathutils import Vector
from pathlib import Path
out=Path(sys.argv[sys.argv.index('--')+1]).resolve()/'Art/Characters'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
for i,(name,h) in enumerate([('Marley',1.90),('Amaric',1.88),('Marquise',1.58),('Josias',1.70)]):
    with bpy.data.libraries.load(str(out/(name+'.blend')),link=False) as (a,b):b.objects=a.objects
    for ob in b.objects:
        bpy.context.collection.objects.link(ob)
        if not ob.parent:
            ob.location=((i-1.5)*.52,0,1.87-h)
            ob.rotation_euler.z=[.18,-.28,.28,-.19][i]
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.06,.071,.085,1)
for pos,power,size,color in [((-2,-3,4),345,3,(1,.84,.68)),((2,-2,2.2),120,3,(.64,.78,1)),((.3,1,3.3),198,2,(1,.87,.75))]:
    bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.color=color;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(Vector((0,0,1.63))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-6,1.75));camera=bpy.context.object
camera.rotation_euler=(Vector((0,0,1.674))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO';camera.data.ortho_scale=2.08;scene.camera=camera
scene.render.resolution_x=1800;scene.render.resolution_y=455;scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(out/'Rostos.png');scene.view_settings.view_transform='AgX';bpy.ops.render.render(write_still=True)
