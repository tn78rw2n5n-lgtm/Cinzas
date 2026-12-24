"""Refine silhouettes and UVs on the high resolution reference mesh."""
import bpy,math,sys,random
from mathutils import Vector as V,Quaternion
from math import sin,cos,exp,pi
from pathlib import Path
root=Path(__file__).resolve().parents[1];out=root/'Art/Marley-v5'
bpy.ops.wm.open_mainfile(filepath=str(out/'Processo/Marley.blend'))
scene=bpy.context.scene;ob=bpy.data.objects['Marley'];me=ob.data;rig=ob.parent
def smooth(t):
    t=max(0,min(1,t));return t*t*(3-2*t)
def bell(d,w):return exp(-(d/w)**2)
def uv(x,y):return (x/1254,1-y/1254)
def uvmap(mesh,func):
    vals=[func(v.co) for v in mesh.vertices]
    col=mesh.color_attributes['Blend']
    for i,(_,_,b,c) in enumerate(vals):col.data[i].color=(b,c,0,1)
    for k in range(2):
        layer=mesh.uv_layers[['A','B'][k]]
        for loop in mesh.loops:layer.data[loop.index].uv=vals[loop.vertex_index][k]
def face_uv(co):
    x,y,z=co*1000;a=abs(x);f=-y-18
    h=(z-1667)*1.027
    front=uv(323+x*2.37*(1-.075*smooth((a-48)/29)),min(620,max(7,562-h*2.61)))
    back=uv(950+x*2.30,min(1240,max(634,1122-h*2.22)))
    sx=1001-2.28*(f-8)
    sy=max(8,min(615,543-h*2.46))
    side=uv(min(1210,max(695,sx)),sy) if x>0 else uv(max(28,min(588,1258-sx)),sy+627)
    cov=smooth((h+23)/48)
    if f<-4:return back,side,smooth((a-42)/26),smooth((h-3+2.8*sin(x*.6)+.13*(52-a))/38)
    return front,side,1-smooth((f-55)/33),cov
head=bpy.data.objects['Crânio, face e pescoço']
# Remove the collar intersection. Relax the jaw and profile, preserving the chin.
for v in head.data.vertices:
    x,y,z=v.co*1000;a=abs(x);h=z-1667
    neck=1-smooth((z-1641)/64)
    x*=1-.153*neck
    y+=neck*(14*smooth((-y-26)/30)-26*smooth((y-5)/34))
    y+=smooth((-y-101)/32)*(5*bell(h-76,9)*bell(x,16)+3.3*bell(h-35,5)*bell(x,19)-2*bell(h-43,6)*bell(x,14))
    y-=smooth((-y-90)/28)*bell(x,22)*(4*bell(h-55,10)+3*bell(h-27,9))
    y+=2*bell(h-109,4)*bell(a-34,14)*smooth((-y-88)/24)
    if z<1663:
        k=smooth((1663-z)/28)
        theta=math.atan2(x,-y-12)
        T=(z-1590)/65
        r=52-3*T+6*T*T+3*bell(abs(theta)-.70-.52*T,.20)
        x=x*(1-k)+k*r*sin(theta)
        y=y*(1-k)+k*(-12-8*T-r*cos(theta))
    nape=smooth((y+11)/46)
    k=bell(z-1684,52)*nape
    x*=1-.145*k
    y-=k*7
    y+=bell(z-1647,32)*nape*7
    y+=bell(z-1656,33)*smooth((-y-30)/36)*4
    v.co=V((x,y,z))*.001
uvmap(head.data,face_uv)
# Match the short hair at the nape to the scalp roughness.
m=head.data.materials[0];nt=m.node_tree
shader=nt.nodes['Principled BSDF']
mask=nt.nodes.new('ShaderNodeVertexColor');mask.layer_name='Raiz';mask.location=(15,-945)
rootmask=head.data.color_attributes.new(name='Raiz',type='FLOAT_COLOR',domain='POINT')
for v in head.data.vertices:
    x,y,z=v.co*1000
    t=smooth((z-1664)/38)*smooth((y+17)/32)
    rootmask.data[v.index].color=(.32*(1-t)+.04*t,)*3+(1,)
nt.links.new(mask.outputs[0],shader.inputs['Specular IOR Level'])
def smoothmesh(obj,n,strength):
    bpy.context.view_layer.objects.active=obj
    sm=obj.modifiers.new('Relaxar','SMOOTH');sm.iterations=n;sm.factor=strength
    bpy.ops.object.modifier_move_to_index(modifier=sm.name,index=0)
    bpy.ops.object.modifier_apply(modifier=sm.name)
smoothmesh(head,6,.69)
for sign in [-1,1]:
    arm=bpy.data.objects['Braço e mão '+str(sign)]
    def armuv(co):
        x,y,z=co*1000;x*=sign
        u=max(-1,min(1,(-y-47+58*smooth((z-917)/261))/54))
        t=smooth((x-249-22*smooth((1142-z)/235)+18*smooth((z-1204)/100))/25)
        v=max(8,min(1240,1198-(z-914)*2.31))
        a=uv(156+u*139,v);b=uv(465-u*136,v)
        if z<907:
            a=uv(780+u*143,min(1232,74+(913-z)*7))
            b=uv(1094-u*133,min(1230,90+(913-z)*6))
        return a,b,1-t,.55*smooth((abs(z-907)-5)/22)
    for v in arm.data.vertices:
        x,y,z=v.co*1000
        if z>1307:
            t=smooth((z-1307)/58)
            x=sign*(239+(abs(x)-239)*(1-.11*t))
            y*=1-.09*t
        if z<825:
            x+=sign*9*smooth((825-z)/81)
            y-=4*smooth((825-z)/81)
        v.co=V((x,y,z))*.001
    uvmap(arm.data,armuv)
    smoothmesh(arm,5,.5)
# Use the real profile and rear texture over the short cut. Break up the hairline.
me.uv_layers.new(name='A');me.uv_layers.new(name='B')
col=me.color_attributes.new(name='Blend',type='FLOAT_COLOR',domain='POINT')
def hairproj(co):
    x,y,z=co*1000;a=abs(x);f=-y-18;h=z-1667
    front=uv(321+x*2.06,max(32,477-h*1.92))
    back=uv(950+x*2.11,max(658,1093-h*1.82))
    sx=991-1.90*f;sy=max(35,472-h*1.89)
    side=uv(sx,sy) if x>0 else uv(1255-sx,sy+627)
    return (back if f<0 else front),side,smooth((a-26)/40),.78
for v in me.vertices:
    if v.index>=15438:break
    x,y,z=v.co*1000;f=-y-18
    k=smooth((y+48)/76)
    low=1-smooth((z-1725)/148)
    x*=1-.083*k
    y-=.16*k*(y+15)
    z-=k*low*(16+13*smooth((y-18)/42))
    fade=(1-smooth((z-1704)/67))*smooth((y+26)/53)
    y-=24*fade
    x*=1-.10*fade
    z+=3*sin(x*.14+y*.05)*smooth((z-1780)/79)
    v.co=V((x,y,z))*.001
# Use separate UV loops only on the scalp and strands. Keep shirt and denim unchanged.
uvmap(me,hairproj)
for i in [1,4]:
    mat=me.materials[i];nodes=mat.node_tree.nodes;link=mat.node_tree.links.new
    bs=nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.61
    bs.inputs['Specular IOR Level'].default_value=.13
    bs.location=(780,80);nodes['Material Output'].location=(1100,80)
    def add(k,x,y):
        n=nodes.new('ShaderNode'+k);n.location=(x,y);return n
    imgs=[]
    for j in range(2):
        uvn=add('UVMap',-790,880-315*j);uvn.uv_map=['A','B'][j]
        im=add('TexImage',-545,880-315*j);im.image=bpy.data.images['Cabeca.png']
        link(uvn.outputs[0],im.inputs[0]);imgs.append(im)
    attr=add('VertexColor',-175,380);attr.layer_name='Blend'
    mix=add('MixRGB',45,525);sep=add('SeparateColor',-125,235)
    link(attr.outputs[0],sep.inputs[0]);link(sep.outputs[0],mix.inputs[0])
    for j in range(2):link(imgs[j].outputs[0],mix.inputs[j+1])
    clamp=add('VectorMath',246,540);clamp.operation='MINIMUM';clamp.inputs[1].default_value=(.064,.044,.032)
    link(mix.outputs[0],clamp.inputs[0])
    use=add('MixRGB',475,310);use.inputs[0].default_value=.87
    link(bs.inputs['Base Color'].links[0].from_socket,use.inputs[1]);link(clamp.outputs[0],use.inputs[2])
    link(use.outputs[0],bs.inputs['Base Color'])
    if i==1:
        alpha=add('Math',340,-90);alpha.operation='MULTIPLY';alpha.inputs[1].default_value=.6
        link(bs.inputs['Alpha'].links[0].from_socket,alpha.inputs[0]);link(alpha.outputs[0],bs.inputs['Alpha'])
me.uv_layers.active_index=0;me.uv_layers[0].active_render=True
# Shift the shoulders and torso into a natural resting posture, smooth the fabric.
for v in me.vertices:
    x,y,z=v.co*1000;a=abs(x)
    if v.index<15438:continue
    if z>1285:
        if a>170:
            hem=bell(z-1321,48)*smooth((a-171)/32)
            x+=(1 if x>0 else -1)*(a-233)*.086*hem
            y*=1+.075*hem
        k=smooth((z-1330)/153)
        z+=k*(12*bell(a-162,59)-5*bell(a,83))
        if a>155:
            z+=12*bell(z-1320,43)*smooth((a-175)/69)
            x*=1-.038*bell(z-1320,79)
    if z<825 and a>210:
        x+=(1 if x>0 else -1)*9*smooth((825-z)/81)
        y-=4*smooth((825-z)/81)
    if z<790 and a<210:
        side=1 if x>0 else -1
        y+=side*27*smooth((803-z)/500)
        x+=side*14*smooth((625-z)/486)
    v.co=V((x,y,z))*.001
# Renderable guide strands follow the scalp flow. The scalp cards stay as a game proxy.
rng=random.Random(415)
curve=bpy.data.curves.new('Mechas','CURVE');curve.dimensions='3D';curve.bevel_depth=.00027;curve.bevel_resolution=0
hair=bpy.data.objects.new('Fios • detalhe de render',curve);bpy.context.collection.objects.link(hair)
hair.parent=rig;hair.parent_type='BONE';hair.parent_bone='Head';bpy.context.view_layer.update()
hair.matrix_world.identity();hair.matrix_world=V((0,0,0)).to_track_quat('Z','Y').to_matrix().to_4x4()
for color in [(.018,.011,.008,1),(.037,.022,.014,1),(.070,.042,.024,1)]:
    mat=bpy.data.materials.new('Fio escuro');mat.use_nodes=True
    shader=mat.node_tree.nodes['Principled BSDF'];shader.inputs['Base Color'].default_value=color
    shader.inputs['Roughness'].default_value=.54;shader.inputs['Specular IOR Level'].default_value=.18
    curve.materials.append(mat)
k=96*23
for count,size in [(220,11),(102,6),(106,13)]:
    for strand in range(count):
        row=[me.vertices[k+3*j+1].co.copy() for j in range(size)]
        k+=3*size
        for repeat in range(8):
            path=curve.splines.new('POLY');path.points.add(size-1);path.material_index=rng.choice([0,0,0,1,1,2])
            d=rng.uniform(-.0038,.0038);curl=rng.uniform(0,.002);e=rng.uniform(.0006,.004)
            for j,c in enumerate(row):
                t=j/(size-1);n=(c-V((0,-.023,1.785))).normalized()
                v=(row[min(size-1,j+1)]-row[max(0,j-1)]).normalized()
                pt=c+v.cross(n)*(d+curl*sin(6*t+d*1300))+n*(.001+e*sin(t*pi))+v*.003*t
                path.points[j].co=(*pt,1);path.points[j].radius=.28+.72*(1-t**3)
assert k==15438

# Load the existing motions as separate actions for deformation checks.
with bpy.data.libraries.load(str(root/'Art/Animations/Marley.blend'),link=False) as (src,dst):
    dst.actions=src.actions
for act in dst.actions:act.use_fake_user=True
rig.animation_data_create()
scene.render.fps=30
# Keep the floor contact from the source motion under the new boot shape.
import numpy as np
R=rig.pose.bones['Pelvis'].bone.matrix_local.to_3x3().inverted()@V((0,0,1))
for name in ['Sentar','Sentado','Conversa','Repouso','Caminhar']:
    act=bpy.data.actions['Marley_'+name]
    rig.animation_data.action=act
    fs=[f for f in act.fcurves if f.data_path.endswith('Pelvis"].location')]
    assert len(fs)==3
    positions=np.empty(3*len(me.vertices),dtype=np.float32)
    delta=[]
    for key in fs[0].keyframe_points:
        scene.frame_set(int(key.co.x))
        ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        ev.data.vertices.foreach_get('co',positions)
        delta.append(float(positions[2::3].min()))
    for fc in fs:
        for key,amt in zip(fc.keyframe_points,delta):
            dz=amt*R[fc.array_index]
            key.co.y-=dz;key.handle_left.y-=dz;key.handle_right.y-=dz
        fc.update()
    print('AJUSTE',name,min(delta),max(delta),flush=True)
rig.animation_data.action=None
for bone in rig.pose.bones:bone.matrix_basis.identity();bone.location=(0,0,0);bone.rotation_quaternion=(1,0,0,0)
scene.frame_set(1)

def cam(target,width,w,h,angle=0):
    camera=scene.camera
    camera.location=V(target)+V((sin(angle)*5,-cos(angle)*5,.025))
    camera.rotation_euler=(V(target)-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.ortho_scale=width;scene.render.resolution_x=w;scene.render.resolution_y=h
def render(name,samples=5):
    scene.render.filepath=str(out/(name+'.png'));scene.cycles.samples=samples
    bpy.ops.render.render(write_still=True)
cam((0,0,1.354),1.22,880,1220,.35)
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=ob
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Marley.blend'),compress=True)
def lineup(angles,d):
    for i,t in enumerate(angles):
        x=(i-(len(angles)-1)*.5)*d
        for orig in list(rig.children):
            world=orig.matrix_world.copy();obj=orig.copy();obj.parent=None;obj.matrix_world=world;obj.modifiers.clear()
            for md in orig.modifiers:
                if md.type=='SOLIDIFY':obj.modifiers.new('Espessura','SOLIDIFY').thickness=md.thickness
            bpy.context.collection.objects.link(obj);obj.location.x=x;obj.rotation_euler.z=math.radians(t);obj.hide_render=False
            orig.hide_render=True
lineup([0,90,180,-90],.312)
cam((0,0,1.738),1.25,1380,450)
render('Perfis',8)
bpy.ops.wm.open_mainfile(filepath=str(out/'Marley.blend'));scene=bpy.context.scene;rig=bpy.data.objects['Marley'].parent
lineup([0,78,180],.70)
cam((0,0,.95),2.15,1210,1160)
render('Corpo',7)
