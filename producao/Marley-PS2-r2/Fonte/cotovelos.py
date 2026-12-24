"""Side-by-side test. Angles are extra degrees of forward flexion from rest."""
import bpy, bmesh, sys, math, json
from pathlib import Path
from mathutils import Vector as V, Quaternion
base=Path(__file__).resolve().parents[1]
old='--antes' in sys.argv
source=(base.parent/'Marley-PS2' if old else base)/'Marley.blend'
bpy.ops.wm.open_mainfile(filepath=str(source))
sc=bpy.context.scene;camera=sc.camera
ob=bpy.data.objects['Marley'];rig=ob.parent
rig.hide_set(False)
def turn(b,deg):
    bone=rig.pose.bones[b];rot=bone.bone.matrix_local.to_3x3()
    bone.rotation_quaternion=Quaternion(rot.inverted()@V((-1,0,0)),math.radians(deg))
def freeze(flex,theta,offset,side='E',complete=False,top=1.407):
    turn('Antebraço.'+side,flex)
    bpy.context.view_layer.update()
    deps=bpy.context.evaluated_depsgraph_get()
    ev=ob.evaluated_get(deps)
    data=bpy.data.meshes.new_from_object(ev,depsgraph=deps)
    if not complete:
        group={g.index for g in ob.vertex_groups if g.name in ('Mão.'+side,'Antebraço.'+side,'Braço.'+side)}
        keep={v.index for v in ob.data.vertices if any(w.group in group for w in v.groups)}
        # The top rim is a camera crop. Keep just the isolated arm and sleeve.
        bm=bmesh.new();bm.from_mesh(data)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index not in keep or v.co.z>top],context='VERTS')
        bm.to_mesh(data);bm.free()
    obj=bpy.data.objects.new('Teste '+str(flex),data)
    sc.collection.objects.link(obj);obj.rotation_euler.z=math.radians(theta)
    obj.location.x=offset
    return obj
for flex in [-24,0,25,45,75,95]:
    turn('Antebraço.D',flex);bpy.context.view_layer.update()
    bones=rig.pose.bones;up=bones['Braço.D'];lo=bones['Antebraço.D']
    v=lo.tail-lo.head
    print('TESTE',flex,'inclinação no perfil',round(math.degrees(math.atan2(-v.y,-v.z)),1),'avanço da mão em mm',round(-v.y*1000,1),flush=True)
turn('Antebraço.D',0)
freeze(0,0,-.804)
freeze(0,90,-.276)
freeze(28,90,-.08)
freeze(75,90,.25)
ob.hide_render=True
camera.location=(.02,-5,1.035);camera.rotation_euler=(V((.02,0,1.035))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.ortho_scale=1.43;sc.render.resolution_x=1110;sc.render.resolution_y=515;sc.cycles.samples=5
sc.render.filepath=str(base/'Previa'/('Antes.png' if old else 'Bracos.png'))
bpy.ops.render.render(write_still=True)
