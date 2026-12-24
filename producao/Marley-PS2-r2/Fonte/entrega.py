"""Save portable model, measure it, and render a simple in-engine-scale costume screen."""
from pathlib import Path
import bpy,math,json,struct
from mathutils import Vector as V, Quaternion
from math import radians
base=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(base/'Marley.blend'))
sc=bpy.context.scene;cam=sc.camera;ob=bpy.data.objects['Marley'];rig=ob.parent
rig.hide_set(False);bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=ob
mesh=ob.data;mesh.calc_loop_triangles()
assert not mesh.validate(verbose=True)
assert len(rig.data.bones)==17
assert all(abs(sum(g.weight for g in v.groups)-1)<.0001 for v in mesh.vertices)
assert abs(ob.dimensions.z-1.9)<.001
info={'triangulos':len(mesh.loop_triangles),'altura_m':round(ob.dimensions.z,3),'ossos':len(rig.data.bones),'vertices':len(mesh.vertices),'mapas':{}}
for mat in mesh.materials:
    for node in mat.node_tree.nodes:
        if node.type=='TEX_IMAGE':
            assert node.image.packed_file
            info['mapas'][node.image.name]=list(node.image.size)
bpy.ops.export_scene.gltf(filepath=str(base/'Marley.glb'),export_format='GLB',use_selection=True,export_animations=False,export_yup=True)
with open(base/'Marley.glb','rb') as f:
    tag,ver,size,js,kind=struct.unpack('<4sIIII',f.read(20))
    gl=json.loads(f.read(js));assert tag==b'glTF' and ver==2 and len(gl['skins'])==1
    info['triangulos_glb']=sum(gl['accessors'][prim['indices']]['count']//3 for prim in gl['meshes'][0]['primitives'])
    assert info['triangulos']==info['triangulos_glb']
print('EXPORTADO',info,flush=True)
(base/'Conferencia.json').write_text(json.dumps(info,indent=2,ensure_ascii=False))
rig.hide_set(True)
def giro(b,axis,angle):
    bone=rig.pose.bones[b];m=bone.bone.matrix_local.to_3x3()
    bone.rotation_quaternion=Quaternion(m.inverted()@V(axis),radians(angle))
def shot(name):
    sc.render.filepath=str(base/'Previa'/(name+'.png'));bpy.ops.render.render(write_still=True)
giro('Cabeça',(1,0,-5),14)
# Forward in Blender is -Y in this file. Flexion therefore uses negative X.
giro('Peito',(0,0,1),-6)
giro('Braço.D',(1,0,0),6);giro('Antebraço.D',(-1,0,0),17)
giro('Braço.E',(1,0,0),-3);giro('Antebraço.E',(-1,0,0),7)
giro('Coxa.D',(1,0,0),-4);giro('Coxa.E',(1,0,0),4)
giro('Pé.D',(1,0,0),4);giro('Pé.E',(1,0,0),-4)
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
pose=bpy.data.meshes.new_from_object(ob.evaluated_get(dg),depsgraph=dg)
ob.hide_render=True
def copy(name,scale,x,z,degrees):
    actor=bpy.data.objects.new(name,pose);sc.collection.objects.link(actor)
    actor.scale=(scale,)*3;actor.location=(x,0,z)
    actor.rotation_euler.z=radians(degrees)
    return actor
cam.location=(0,-6,.98);cam.rotation_euler=(V((0,0,.97))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=2.78;sc.render.resolution_x=640;sc.render.resolution_y=480
right=copy('Em pé',1,.823,.004,-10)
left=copy('Detalhe',3.08,-.59,-3.915,40)
# Cool ambient fill, broad ochre key, thin rim. All colors are in the scene.
for l in sc.objects:
    if l.type=='LIGHT':
        if l.location.x<0:l.data.energy*=1.04;l.data.size=1.6
        elif l.location.y<0:l.data.energy*=.68;l.data.color=(.56,.78,1)
        else:l.data.energy*=1.33
sc.cycles.samples=8
shot('Marley-PS2')
# Save the two actual models in a separate scene for art review.
bpy.ops.object.select_all(action='DESELECT')
ob.hide_set(True);rig.hide_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Apresentacao.blend'),compress=True)
