"""Inspect the saved mesh, skin and selected Blender actions on the authored rig."""
import bpy,bmesh,sys,math
from math import sin,cos
from mathutils import Vector as V
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'Art/Marley-v5'
bpy.ops.wm.open_mainfile(filepath=str(out/'Marley.blend'));scene=bpy.context.scene;rig=bpy.data.objects['Marley'].parent
def cam(target,width,w,h,angle=0):
    camera=scene.camera
    camera.location=V(target)+V((sin(angle)*5,-cos(angle)*5,.025))
    camera.rotation_euler=(V(target)-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.ortho_scale=width;scene.render.resolution_x=w;scene.render.resolution_y=h
def render(name,samples=5):
    scene.render.filepath=str(out/(name+'.png'));scene.cycles.samples=samples
    bpy.ops.render.render(write_still=True)
def check(obj):
    m=obj.data
    bm=bmesh.new();bm.from_mesh(m)
    remain=set(bm.verts);sizes=[]
    while remain:
        stack=[remain.pop()];size=1
        while stack:
            v=stack.pop()
            for e in v.link_edges:
                q=e.other_vert(v)
                if q in remain:remain.remove(q);size+=1;stack.append(q)
        sizes.append(size)
    print('COMPONENTS',obj.name,sorted(sizes,reverse=True)[:12],sum(not e.is_manifold for e in bm.edges),flush=True);bm.free()
for obj in rig.children:
    if obj.type=='MESH':
        if obj.name.startswith(('Braço','Crânio')):check(obj)
        for m in obj.data.materials:
            for n in m.node_tree.nodes:
                if n.type=='TEX_IMAGE':assert n.image and n.image.packed_file
print('ACTIONS',len(bpy.data.actions),len(rig.data.bones),flush=True)
rig.animation_data_create()
for i,(name,f,turn) in enumerate([('Repouso',18,.41),('Caminhar',4,1.1),('Correr',6,1.42),('Sentado',1,.92)]):
    rig.animation_data.action=bpy.data.actions['Marley_'+name];scene.frame_set(f)
    deps=bpy.context.evaluated_depsgraph_get();deps.update()
    for part in rig.children:
        ev=part.evaluated_get(deps)
        if part.type=='CURVE':continue
        mesh=bpy.data.meshes.new_from_object(ev,depsgraph=deps)
        if part.name=='Marley':print('FEET',name,round(min(v.co.z for v in mesh.vertices),4),flush=True)
        obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
        obj.rotation_euler.z=turn;obj.location.x=(i-1.5)*1.04-.14
for orig in rig.children:orig.hide_render=True
cam((0,0,.937),4.39,1580,765)
bpy.ops.mesh.primitive_plane_add(size=100)
ground=bpy.data.materials.new('Chão');ground.use_nodes=True
ground.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.048,.061,.069,1)
bpy.context.object.data.materials.append(ground)
render('Movimento',4)
clay=bpy.data.materials.new('Argila');clay.use_nodes=True
clay.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.33,.32,.30,1)
for obj in scene.objects:
    if not obj.hide_render and obj.type=='MESH':
        for idx,m in enumerate(obj.data.materials):
            if m.name not in ['Chão','Marley | Hair']:obj.data.materials[idx]=clay
render('Forma',4)
