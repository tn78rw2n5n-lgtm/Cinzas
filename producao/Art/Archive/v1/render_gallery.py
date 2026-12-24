import bpy,sys,math
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=root/'Art/Characters'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
for name,x in [('Marley',-1.35),('Amaric',-.45),('Marquise',.45),('Josias',1.35)]:
 with bpy.data.libraries.load(str(out/(name+'.blend')),link=False)as(a,b):b.objects=a.objects
 for ob in b.objects:
  bpy.context.collection.objects.link(ob)
  if ob.parent is None:ob.location.x+=x
 bpy.ops.object.text_add(location=(x,-.28,-.12),rotation=(math.pi/2,0,0))
 text=bpy.context.object;text.data.body=name;text.data.align_x='CENTER';text.data.size=.115
 mat=bpy.data.materials.new('Label');mat.diffuse_color=(.8,.72,.53,1);text.data.materials.append(mat)
bpy.ops.mesh.primitive_plane_add(size=200);plane=bpy.context.object;plane.location.z=-.04
mat=bpy.data.materials.new('Fundo');mat.diffuse_color=(.055,.065,.08,1);mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.055,.065,.08,1);plane.data.materials.append(mat)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=True
scene.world.color=(.2,.2,.2)
for pos,power,size in [((1,-4,5),650,5),((-3,-1,3),400,4),((2,3,4),700,3)]:
 bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-6,2.5));camera=bpy.context.object;camera.rotation_euler=(Vector((0,0,1))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=3.7;scene.camera=camera
scene.render.resolution_x=1400;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.filepath=str(out/'Elenco.png')
scene.view_settings.view_transform='AgX';bpy.ops.wm.save_as_mainfile(filepath=str(out/'Elenco.blend'));bpy.ops.render.render(write_still=True)
