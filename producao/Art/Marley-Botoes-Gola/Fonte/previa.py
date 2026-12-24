import bpy,sys,math
from pathlib import Path
from mathutils import Vector, Matrix
args=sys.argv[sys.argv.index('--')+1:]
pasta=Path(args[0])
pasta.mkdir(exist_ok=True,parents=True)
if args[1].endswith('.glb'):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(Path(args.pop(1)).resolve()),disable_bone_shape=True)
c=bpy.context.scene
c.world=bpy.data.worlds.new('Estúdio')
c.world.color=(.10,.11,.13)
c.render.engine='CYCLES'
c.cycles.samples=4
c.cycles.use_denoising=True
c.render.resolution_percentage=100
c.view_settings.view_transform='AgX'
c.view_settings.look='AgX - Medium High Contrast'
def mirar(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for x,y,z,w,t in [(-3,-4,4,320,3.5),(2.5,-2,2,85,2.8),(1,1.8,3.2,170,2)]:
    bpy.ops.object.light_add(type='AREA',location=(x,y,z))
    light=bpy.context.object
    light.data.energy=w
    light.data.size=t
    mirar(light,(0,0,1.3))
bpy.ops.object.camera_add()
cam=c.camera=bpy.context.object
cam.data.type='ORTHO'
rig=next(o for o in c.objects if o.type=='ARMATURE')
def girar(nome,eixo,graus):
    osso=rig.pose.bones[nome]
    mundo=rig.matrix_world@osso.matrix
    p=Matrix.Translation(mundo.translation)
    rot=Matrix.Rotation(math.radians(graus),4,eixo)
    osso.matrix=rig.matrix_world.inverted()@p@rot@p.inverted()@mundo
    bpy.context.view_layer.update()

for nome in args[1:]:
    k,graus=nome.split('_')
    z,d,rx,ry={'rosto':(1.765,.39,610,620),'busto':(1.64,.652,720,795),'gola':(1.551,.43,760,462),'botoes':(1.494,.249,716,466),
        'corpo':(.953,2.03,910,1080),'jogo':(.95,2.73,640,480),
        'pose':(.951,2.07,710,950),'retrato':(1.715,.477,696,688),
        'detalhe':(1.69,.644,640,480),'marley':(1.57,.83,800,918),'torso':(1.401,1.13,780,986)}[k]
    c.cycles.samples=16 if k in ('retrato','rosto','busto','gola','botoes','marley','torso') else 5
    if k in ('pose','marley','torso'):
        for lado,sinal in [('Left',1),('Right',-1)]:
            girar(lado+'Arm','Y',(56 if k=='pose' else 62)*sinal)
            girar(lado+'ForeArm','X',(-36 if sinal==1 else -17) if k=='pose' else -8)
        girar('Head','Z',-10 if k=='pose' else 5)
    a=math.radians(float(graus))
    cam.location=(4*math.sin(a),-4*math.cos(a),z+.07)
    mirar(cam,(0,0,z))
    cam.data.ortho_scale=d
    c.render.resolution_x,c.render.resolution_y=rx,ry
    c.render.filepath=str(pasta/(nome+'.png'))
    bpy.ops.render.render(write_still=True)
    if k in ('pose','marley','torso'):
        for osso in rig.pose.bones:
            osso.matrix_basis=Matrix.Identity(4)
        bpy.context.view_layer.update()
