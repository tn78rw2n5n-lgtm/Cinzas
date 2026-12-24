"""Marley, étude of silhouette, skin and deformation. Run with Blender 4.5."""
import bpy,bmesh,math,json,sys,random
from mathutils import Vector as V, kdtree
from math import sin,cos,exp,pi
from pathlib import Path
root=Path(__file__).resolve().parents[1];out=root/'Art/Marley-v5'
bpy.ops.wm.open_mainfile(filepath=str(root/'Art/EstudoPele/Marley.blend'))
scene=bpy.context.scene;ob=bpy.data.objects['Marley'];me=ob.data;rig=ob.parent
p=json.loads((root/'UnityPrototype/Assets/Resources/Characters/Marley.json').read_text())['parts']
parts=[(p['Arm.'+s],p['Hand.'+s],p['Leg.'+s],p['Shoe.'+s]) for s in ['-1','1']]
S=1.0485
def smooth(t):
    t=max(0,min(1,t));return t*t*(3-2*t)
def bell(d,w):return exp(-(d/w)**2)
def uv(x,y):return (x/1254,1-y/1254)
def frame(x,y,z):
    # Rib cage above pelvis; weight shifts gently forward at the neck, chin and sternum.
    k=smooth((z-1230)/355)
    return V((x,y-18*k,z+33*k-33*smooth((z-1615)/285)))*.001
def form(x,y,z,idx):
    a=abs(x);s=1 if x>0 else -1
    if idx<p['Shirt']:
        if idx<p['Face']:
            t=smooth((z-1520)/193)
            y+=10-10*t
            x*=1.13+.21*(1-t)
            y*=1.18
            tendon=bell(a-17-36*t,9)*bell(z-1610,70)*smooth((-y+20)/40)
            x+=s*tendon*4;y-=4*tendon+4*bell(x,10)*bell(z-1604,16)*smooth(-y/15)
        elif idx<p['Ears']:
            h=(z/S-1558)/1.036;f=(-y/S-13)/1.036
            x*=1-.055*bell(h-53,31)+.022*bell(h-89,13)
            y-=smooth(f/43)*(3*bell(a-46,22)*bell(h-85,18)+3.6*bell(a,27)*bell(h-8,10)
                +2.4*bell(a-33,16)*bell(h-125,7)-3*bell(a-33,18)*bell(h-110,8)
                +2*bell(a-31,12)*bell(h-110,3)+2*bell(a,18)*bell(h-38,4))
            if y>0:y+=12*smooth(y/61)*bell(h-83,51)
        elif idx>=p['Hair']:
            y+=5*smooth(y/61)
        return frame(x,y,z)
    if idx<p['Arm.-1']:
        # Sloping clavicles, less geometrical taper, fabric clear of the hips.
        t=smooth((z-1210)/270)
        z+=7*t-16*smooth((a-115)/108)*t
        x*=.978+.09*bell(z-1130,148)+.022*bell(z-973,92)
        y*=.91+.20*bell(z-988,110)
        y+=10*bell(z-1370,129)-13*bell(z-1150,104)
        y+=smooth(y/36)*(10*bell(a-87,51)*bell(z-1408,103)-7*bell(x,25)*bell(z-1388,127))
        y-=smooth(-y/34)*(10*bell(a-98,68)*bell(z-1380,53)-6*bell(x,21)*bell(z-1378,90))
        z+=6*sin(x*.02)*bell(z-955,92)
        return frame(x,y,z)
    arm,hand,leg,shoe=parts[0 if idx<p['Arm.1'] else 1]
    if idx<leg:
        if z<980:
            d=916-z
            # Metacarpal arch, relaxed finger curl, base of the thumb.
            if idx>=hand:
                v=-y-48
                t=smooth((d-85)/90)
                a-=t*(10+10*smooth((30-v)/58))
                a+=2.6*bell(d-96,15)*smooth((a-273)/10)*cos((v-11)*.275)
                y+=4*smooth((v-24)/30)*smooth((d-40)/72)
                z-=d*.072
                if v>30:a-=5*smooth((v-30)/19)*bell(d-92,29)
            a+=2*bell(z-923,21)*smooth((a-273)/14)
        elif z<1327:
            theta=math.atan2(a-262,-y+4)
            t=bell(z-1121,70)
            r=6*bell(theta-.72, .49)*t+5*bell(theta+1.14,.68)*t+6*bell(z-1183,18)*smooth((y-21)/21)
            a+=r*sin(theta);y-=r*cos(theta)
            y-=6*bell(z-1286,42)*smooth(-y/45)
        if z>1220:
            # Deltoid rounds the sleeve. Let the outer seam drop toward the bicep.
            k=smooth((z-1330)/167)
            a-=k*(13+8*smooth((a-233)/58))
            z+=k*(9-18*smooth((a-155)/120))
            z+=bell(z-1322,37)*(13-13*smooth((a-213)/88))
            y*=1-.13*k
        return frame(s*a,y,z)
    if idx<shoe:
        hip=smooth((z-666)/222)
        a+=hip*a*.075
        y+=hip*(14*bell(z-855,90)-12*bell(z-988,61))
        y*=1-.08*smooth((z-895)/85)
        # Knee cap forward, calf further back. Add fabric ease around the ankles.
        y+=12*bell(z-345,102)-13*bell(z-531,87)
        a+=(a-115)*(.19*bell(z-133,83)+.09*bell(z-623,154))
        y+=smooth(y/50)*19*bell(z-127,67)
        y-=smooth(-y/46)*14*bell(z-118,70)
        z-=16*bell(z-98,34)
        return frame(s*a,y,z)
    # Heel cup, toe roll, shoes slightly turned out.
    a+=(a-122)*(.045-.11*smooth((z-70)/43))
    y*=1.04
    z+=9*smooth((-y-114)/85)**2
    return frame(s*a,y,z)
# Preserve source indices while moving the skeleton with the silhouette.
for v in me.vertices:v.co=form(*(q*1000 for q in v.co),v.index)
rig.hide_set(False);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
for b in rig.data.edit_bones:
    label=b.name.split('.')[0];side=0 if b.name.endswith('.L') else 1
    i=parts[side][1] if label not in ('Thigh','Shin','Foot','UpperArm','Forearm','Pelvis','Spine','Head') else parts[side][0] if label in ('UpperArm','Forearm') else p['Face'] if label=='Head' else p['Shirt'] if label=='Spine' else parts[side][2]
    b.head=form(*(q*1000 for q in b.head),i);b.tail=form(*(q*1000 for q in b.tail),i)
bpy.ops.object.mode_set(mode='OBJECT');rig.hide_set(True)
def atlas(label,path,amount):
    m=me.materials[6].copy();m.name=label;nt=m.node_tree;nodes=nt.nodes;link=nt.links.new
    im=bpy.data.images.load(str(out/path));im.pack()
    def put(t,x,y):
        n=nodes.new('ShaderNode'+t);n.location=(x,y);return n
    fields=[]
    for i in range(2):
        coord=put('UVMap',-1580,950-330*i);coord.uv_map=['A','B'][i]
        tex=put('TexImage',-1340,950-330*i);tex.image=im;link(coord.outputs[0],tex.inputs[0]);fields.append(tex.outputs[0])
    paint=put('VertexColor',-990,500);paint.layer_name='Blend'
    sep=put('SeparateColor',-765,510);link(paint.outputs[0],sep.inputs[0])
    mix=put('MixRGB',-532,820);link(sep.outputs[0],mix.inputs[0]);link(fields[0],mix.inputs[1]);link(fields[1],mix.inputs[2])
    skin=put('MixRGB',-180,705);link(sep.outputs[1],skin.inputs[0]);link(paint.outputs[1],skin.inputs[1]);link(mix.outputs[0],skin.inputs[2])
    # Neutral base under the jaw and between the texture projections.
    for l in list(skin.inputs[1].links):nt.links.remove(l)
    skin.inputs[1].default_value=(.39,.191,.11,1)
    base=next(n for n in nodes if n.label=='Albedo da pele')
    link(skin.outputs[0],base.inputs[1]);base.inputs[0].default_value=amount
    bump=next(n for n in nodes if n.type=='BUMP');bump.inputs['Strength'].default_value=.18
    return m
face=atlas('Marley • rosto, perfis e nuca','Cabeca.png',.23)
arms=atlas('Marley • braço, antebraço e mão','Membros.png',.31)
def maphead(co,ear=False):
    x,y,z=co*1000
    # Invert the height curve for the reference image landmarks.
    q=z
    for _ in range(5):q=z-33*smooth((q-1230)/355)+33*smooth((q-1615)/285)
    f=(-y-18)/S;h=(q/S-1558)/1.036
    a=abs(x)
    if ear:
        u=(f-10)/18;v=(h-100)/31
        pos=uv(998-45*u,331-69*v) if x>0 else uv(264+45*u,957-69*v)
        return pos,pos,0,1
    front=uv(323+x*2.37*(1-.075*smooth((a-48)/29)),min(620,max(7,562-h*2.61)))
    back=uv(950+x*2.38,min(1245,max(632,1122-h*2.21)))
    # At both cheeks mix toward the corresponding profile before reaching the ear.
    fy=545-h*2.44
    sx=1006-2.54*(f-6)
    if f<2:sx=1016-2.32*(f-2)
    if h<38:fy-=smooth((44-h)/48)*smooth((62-f)/60)*50
    sy=max(8,min(615,fy))
    side=uv(min(1221,max(695,sx)),sy) if x>0 else uv(max(28,min(588,1258-sx)),sy+627)
    blend=1-smooth((f-43)/32)
    cov=smooth((h+15)/22) if f>42 else smooth((h+45)/43)
    if f<0:
        return back,side,smooth((a-35)/27),smooth((h+55)/58)
    return front,side,blend,cov
def maparm(co,s):
    x,y,z=co*1000;x*=s
    u=max(-1,min(1,(-y-47+58*smooth((z-917)/261))/50))
    v=max(8,min(1240,1198-(z-914)*2.31))
    t=smooth((x-249-22*smooth((1142-z)/235)+18*smooth((z-1204)/100))/25)
    factor=smooth((z-873)/52)
    return uv(156+u*139,v) if z>=906 else uv(780+u*143,min(1232,74+(913-z)*8)),uv(465-u*136,v) if z>=906 else uv(1094-u*133,min(1230,90+(913-z)*7)),1-t,.72*(.62+.38*factor)
def attach(mesh,mat,title,convert):
    obj=bpy.data.objects.new(title,mesh);bpy.context.collection.objects.link(obj)
    mesh.materials.clear();mesh.materials.append(mat)
    mesh.uv_layers.new(name='A');mesh.uv_layers.new(name='B')
    color=mesh.color_attributes.new(name='Blend',type='FLOAT_COLOR',domain='POINT')
    vals=[convert(v.co) for v in mesh.vertices]
    for i,(_,_,b,c) in enumerate(vals):color.data[i].color=(b,c,0,1)
    for k,layer in enumerate(mesh.uv_layers):
        for loop in mesh.loops:layer.data[loop.index].uv=vals[loop.vertex_index][k]
    for poly in mesh.polygons:poly.use_smooth=True
    for g in ob.vertex_groups:obj.vertex_groups.new(name=g.name)
    obj.parent=rig;obj.modifiers.new('Esqueleto','ARMATURE').object=rig
    return obj
remove=set(range(p['Hair']))
def sculpt(first,last,mat,title,detail,fn,sign=0):
    ids=sorted(list(first));idx={j:i for i,j in enumerate(ids)}
    tree=kdtree.KDTree(len(ids))
    for i in ids:tree.insert(me.vertices[i].co,i)
    tree.balance()
    mesh=bpy.data.meshes.new(title)
    mesh.from_pydata([me.vertices[i].co for i in ids],[],[tuple(idx[i] for i in f.vertices) for f in me.polygons if f.vertices[0] in first])
    mesh.update()
    obj=bpy.data.objects.new(title,mesh);bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
    mesh.remesh_voxel_size=detail;bpy.ops.object.voxel_remesh()
    sm=obj.modifiers.new('Transições','SMOOTH');sm.iterations=4;sm.factor=.59
    dec=obj.modifiers.new('Densidade','DECIMATE');dec.ratio=.22 if sign else .30
    bpy.ops.object.convert(target='MESH');mesh=obj.data.copy();bpy.data.objects.remove(obj,do_unlink=True)
    obj=attach(mesh,mat,title,fn)
    for v in mesh.vertices:
        if sign==0:
            t=smooth((v.co.z-1.598)/.113)
            obj.vertex_groups['Head'].add([v.index],t,'REPLACE')
            obj.vertex_groups['Spine'].add([v.index],1-t,'REPLACE')
        else:
            nearest=tree.find_n(v.co,4);tot=0;weights={}
            for _,i,d in nearest:
                w=1/(.001+d);tot+=w
                for g in me.vertices[i].groups:weights[g.group]=weights.get(g.group,0)+g.weight*w
            for i,w in weights.items():obj.vertex_groups[i].add([v.index],w/tot,'REPLACE')
    print('SCULPT',title,len(mesh.vertices),len(mesh.polygons),flush=True)
sculpt(set(range(p['Ears'])),0,face,'Crânio, face e pescoço',.00126,maphead)
for sign,(a,b,l,shoe) in zip([-1,1],parts):
    end=next(poly.vertices[0] for poly in me.polygons if a<=poly.vertices[0]<b and poly.material_index==3)
    subset=set(range(a,end))|set(range(b,l-240))
    remove|=subset
    sculpt(subset,0,arms,'Braço e mão '+str(sign),.00152,lambda c:maparm(c,sign),sign)
    # Helix, antihelix, concha and lobe, with projection from the corresponding ear.
    verts=[];faces=[];n=52
    for j in range(19):
        r=.012+.988*j/18
        for i in range(n):
            t=i*pi*2/n;u=r*cos(t);v=r*sin(t)
            d=6*bell(r-.86,.093)+4*bell(r-.56,.118)-4*bell(r,.33)+4*bell(v+.72,.23)-5*r**8
            q=10+u*(17+2*v)-v*5;h=100+v*30
            verts.append(frame(sign*(75+4*v-6*u+d),-q*S,(1558+1.036*h)*S))
            if j:
                k=j*n+i;h0=j*n+(i+1)%n
                faces.append((k-n,k,h0,h0-n)[::(-sign)])
    faces.append(tuple(range(n))[::(-sign)])
    mesh=bpy.data.meshes.new('Orelha');mesh.from_pydata(verts,[],faces);mesh.update()
    ear=attach(mesh,face,'Orelha '+str(sign),lambda c:maphead(c,True))
    ear.vertex_groups['Head'].add(list(range(len(verts))),1,'REPLACE')
    thick=ear.modifiers.new('Espessura','SOLIDIFY');thick.thickness=.006
# Layer the profile hair over the scalp using a separate UV channel.
bm=bmesh.new();bm.from_mesh(me)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index in remove],context='VERTS')
bm.to_mesh(me);bm.free();me.update()
for o in bpy.context.scene.objects:
    if o.type=='LIGHT':o.data.energy*=.88
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.033,.041,.049,1)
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
            obj=orig.copy();obj.parent=None;obj.modifiers.clear()
            for md in orig.modifiers:
                if md.type=='SOLIDIFY':obj.modifiers.new('Espessura','SOLIDIFY').thickness=md.thickness
            bpy.context.collection.objects.link(obj);obj.location.x=x;obj.rotation_euler.z=math.radians(t);obj.hide_render=False
            orig.hide_render=True
lineup([0,90,180,-90],.312)
cam((0,0,1.738),1.25,1600,525)
render('Perfis')
bpy.ops.wm.open_mainfile(filepath=str(out/'Marley.blend'));scene=bpy.context.scene;rig=bpy.data.objects['Marley'].parent
lineup([0,65,180],.70)
cam((0,0,.95),2.15,1210,1160)
render('Corpo')
