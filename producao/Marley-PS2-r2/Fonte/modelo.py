"""Marley PS2. Original low-poly construction for Blender 4.5.
Coordinates throughout the pattern are lateral, anterior, up, in millimetres.
"""
from pathlib import Path
import bpy,sys,math,random,json
from math import sin,cos,pi,exp,sqrt,atan2
from mathutils import Vector as V,Quaternion
base=Path(__file__).resolve().parents[1];sys.path.insert(0,str(base/'Fonte'))
import pintura
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def xyz(p):return V((p[0],-p[1],p[2]))*.001
def sat(t):return max(0,min(1,t))
def bell(x,w):return exp(-(x/w)**2)
def mix(a,b,t):return a+(b-a)*t
def lerp(keys,z):
    if z<=keys[0][0]:return keys[0][1:]
    for a,b in zip(keys,keys[1:]):
        if z<=b[0]:return [mix(v,w,(z-a[0])/(b[0]-a[0])) for v,w in zip(a[1:],b[1:])]
    return keys[-1][1:]
def mat(name,col):
    m=bpy.data.materials.new(name);m.use_nodes=True
    bs=m.node_tree.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.91
    bs.inputs['Specular IOR Level'].default_value=.11
    if isinstance(col,bpy.types.Image):
        tex=m.node_tree.nodes.new('ShaderNodeTexImage');tex.image=col;tex.location=(-360,230)
        m.node_tree.links.new(tex.outputs[0],bs.inputs[0])
    else:
        bs.inputs[0].default_value=(*col,1);m.diffuse_color=(*col,1)
    return m
folder=base/'Texturas'
fabric=bpy.data.images.load(str(base/'Fonte/Tecido.png'))
fabric.scale(512,512);fabric.filepath_raw=str(folder/'Roupa.png');fabric.file_format='PNG';fabric.save();fabric.pack()
cloth=mat('Algodão e sarja • 512',fabric);skin=mat('Pele • 128',pintura.limb(base))
portrait=mat('Rosto • 256',pintura.face(base));hair=mat('Ondas • 256',pintura.aux(base))
ink=mat('Preto',(.012,.010,.013));rib=mat('Malha escura',(.009,.037,.035))
cream=mat('Marfim',(.56,.41,.21));suede=mat('Camurça',(.087,.054,.035));rubber=mat('Borracha',(.024,.021,.021));sole=mat('Entressola',(.32,.26,.18));metal=mat('Aço',(.20,.18,.146))
gold=mat('Latão',(.35,.18,.055));nails=mat('Unhas',(.51,.248,.145));skinshadow=mat('Cartilagem',(.23,.082,.038))
P=[];W=[];F=[];materials=[];M=[];UV=[]
def vert(q,b):
    P.append(xyz(q));W.append({b:1} if isinstance(b,str) else b);return len(P)-1
def poly(ids,m,uv=None,flip=False):
    if m not in materials:materials.append(m)
    F.append(tuple(ids[::-1] if flip else ids));M.append(materials.index(m))
    uv=uv or [(.5,.5)]*len(ids);UV.append(uv[::-1] if flip else uv)
def surface(grid,ma,uv=lambda u,v:(u,v),flip=False,wrap=True,cap=False):
    n=len(grid[0]);cols=n if wrap else n-1
    for j in range(len(grid)-1):
        for i in range(cols):
            idx=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
            uv1=uv(i,j,idx) if getattr(uv,'perface',False) else [uv(k/cols,l/(len(grid)-1)) for k,l in idx]
            poly([grid[l][k%n] for k,l in idx],ma,uv1,flip)
    if cap:
        poly(grid[0],ma,[uv(i/n,0) for i in range(n)] if not getattr(uv,'perface',False) else None,flip=not flip);poly(grid[-1],ma,[uv(i/n,1) for i in range(n)] if not getattr(uv,'perface',False) else None,flip=flip)
def two(a,b,t):
    t=sat(t)
    return {a:1-t,b:t} if 0<t<1 else (a if t==0 else b)
def ring(rows,n,ma,weight,f=None,uv=None,cap=True):
    grid=[]
    for j,(z,cx,cy,w,d) in enumerate(rows):
        row=[]
        for i in range(n):
            a=2*pi*i/n;x=cx+w*sin(a);y=cy+d*cos(a);h=z
            if f:x,y,h=f(a,x,y,h,j)
            row.append(vert((x,y,h),weight(x,y,h) if callable(weight) else weight))
        grid.append(row)
    surface(grid,ma,uv or (lambda u,v:(u,v)),cap=cap);return grid
def tube(points,r,material,w,n=6):
    points=list(map(V,points));ref=V((0,1,0));grid=[]
    for j,point in enumerate(points):
        tangent=(points[min(j+1,len(points)-1)]-points[max(j-1,0)]).normalized()
        if abs(ref.dot(tangent))>.96:ref=V((1,0,0))
        side=tangent.cross(ref).normalized();ref=side.cross(tangent).normalized()
        a=r if isinstance(r,(float,int)) else r[j]
        grid.append([vert(point+a*(ref*cos(k*2*pi/n)+side*sin(k*2*pi/n)),w) for k in range(n)])
    surface(grid,material,flip=True,cap=True)
bones=[('Quadril',(0,0,970),(0,1,1110),None),('Coluna',(0,1,1110),(0,0,1320),'Quadril'),('Peito',(0,0,1320),(0,0,1540),'Coluna'),('Pescoço',(0,0,1540),(0,25,1688),'Peito'),('Cabeça',(0,25,1688),(0,23,1870),'Pescoço')]
# The 26 rings of the face change cross-section at each feature, including both lips.
angles=[0,.125,.25,.37,.49,.63,.82,1.05,1.34,1.63,1.98,2.36,2.74,pi]
theta=[-v for v in angles[:0:-1]]+angles
rows=[(-150,90,82,-90),(-102,63,69,-69),(-66,54,65,-57),(-30,52,70,-55),(-12,53,79,-56),(-4,46,104,-57),
      (2,44,117,-53),(12,56,120,-58),(24,62,116,-63),(32,61,118,-66),(38,62,122,-67),
      (42,64,119,-69),(47,65,121,-71),(56,66,115,-73),(64,68,114,-76),(71,70,114,-78),
      (83,72,111,-81),(96,74,110,-83),(106,75,110,-85),(116,75,112,-86),(125,76,116,-86),
      (144,77,112,-85),(168,75,104,-81),(190,66,88,-70),(209,48,63,-49),(222,26,37,-21),(226,6,13,2)]
def skull(t,h):
    r,f,b=lerp(rows,h);l=abs(t);u=l*71
    c=cos(t);front=sat(c*3)
    if h<40:
        r+=sat((l-.6)/.9)*max(0,54-r)*bell(h,23)
    x=r*sin(t);y=(f+b)*.5+(f-b)*.5*(c**(.67 if h>0 else .90) if c>0 else c)
    if h>=0:
        y+=front*(9*bell(u-47,21)*bell(h-87,22)-7*bell(u-31,18)*bell(h-109,9)+
           4*bell(u-32,14)*bell(h-106,6)+3.7*bell(u-35,23)*bell(h-124,9)+
           12*bell(u,10)*bell(h-89,28)+13*bell(u,12)*bell(h-72,10)+7*bell(u-11,7)*bell(h-68,7)+
           3*bell(u,16)*bell(h-44,7)-3*bell(u-26,7)*bell(h-44,14))
    if h<0:y+=4*bell(l-.76,.19)*bell(h+40,35)
    h+=max(0,1-c)*9*bell(h-15,42)
    if c<0 and h<44:
        y+=min(0,-57+.22*(-h)-y)*sat(-c*1.6)*bell(h-4,40)
    y+=bell(h+67,50)*bell(l-.69,.25)*3
    if h<57:
        blend=sat((l-.73)/.61)*sat((56-h)/37)*sat((h+98)/59)
        x=mix(x,(1 if t>0 else -1)*(53+.22*max(h,0)+.053*max(-h,0))*abs(sin(t)),blend)
        y=mix(y,6+(59+.09*max(h,0))*c,blend)
        y+=5*sat((h+76)/70)*sat((57-h)/40)
        x*=1-.01*bell(h,25)
    return V((x,y+6*sat((h+92)/80),1649+h))
g=[]
for h,*_ in rows:
    g.append([vert(skull(t,h),two('Pescoço','Cabeça',(h+40)/56)) for t in theta[:-1]])
def faceuv(i,j,indices):return [(.5+theta[k]/(2*pi),max(.015,(rows[l][0]+92)/332)) for k,l in indices]
faceuv.perface=True
surface(g,portrait,faceuv,cap=True)
# Compact planes around the pinna, eyes and small tuft under the lip.
for sign in (-1,1):
    g=[]
    for rad,depth in [(.12,73),(.48,79),(.74,76),(.9,84),(1,77)]:
        g.append([vert((sign*(depth-4*cos(t)+4*sin(t)),13+rad*15*cos(t)-5*sin(t),1745+rad*29*sin(t)),'Cabeça') for t in [2*pi*i/10 for i in range(10)]])
    surface(g,skin,lambda u,v:(.5+v*.42,.28+u*.4),flip=sign<0)
    poly(g[0],skinshadow);tube([(sign*80,22,1739),(sign*82,20,1752),(sign*81,15,1759)],[1,3,1],skinshadow,'Cabeça',4)
# Layered short waves. Each lock uses three edge loops and a ridgeline.
rng=random.Random(25)
def lock(path,widths,vary=.1):
    grid=[];u0=rng.uniform(.02,.61);span=rng.uniform(.16,.33)
    path=list(map(V,path))
    for j,p in enumerate(path):
        t=(path[min(j+1,len(path)-1)]-path[max(0,j-1)]).normalized()
        n=(p-V((0,9,1780))).normalized()
        right=t.cross(n).normalized()
        grid.append([vert(p+right*k*widths[j]+n*(1-k*k)*widths[j]*.34,'Cabeça') for k in [-1,0,1]])
    surface(grid,hair,lambda u,v:(u0+span*u,.06+v*.91),wrap=False)
def crown(a,t,extra):
    y=cos(a)
    end=1.67-.44*max(0,y)+.52*max(0,-y)
    b=t*end
    return V(((82+extra)*sin(b)*sin(a)-7*cos(b),(108+extra)*sin(b)*cos(a)+8,1777+(110+extra)*cos(b)))
grid=[[vert(crown(i*pi/9,1-j/6 if j<6 else .015,0),'Cabeça') for i in range(18)] for j in range(7)]
surface(grid,hair)
poly(grid[-1],hair)
for i in range(26):
    a=i*2.39996
    t0=rng.uniform(-.1,.31);t1=rng.uniform(.95,1.085)
    path=[crown(a+.39*cos(t*pi)+.14*sin(6.5*t+i),mix(t0,t1,t),[0,5,8,6,1][j]) for j,t in enumerate((0,.27,.51,.79,1))]
    lock(path,[8,17,19,13,.6])
for x,h,dx in [(-69,117,-4),(-56,144,-5),(-36,125,-10),(-23,145,2),(-4,129,-9),(8,112,-14),(24,137,-4),(38,154,-4),(55,145,6),(67,127,6)]:
    p=[]
    for t in (0,.3,.62,.84,1):
        xx=mix(x*.70+9,x+dx,t)+6*sin(6.5*t)
        height=mix(216,h,t)
        depth=11+sqrt(max(.035,1-(xx/88)**2-((height-133)/110)**2))*115
        p.append((xx,depth+4*sin(pi*t),1649+height))
    lock(p,[4,13,14,8,.5])
# Ribcage, shoulder slope and folded shirt hem.
def torso(x,y,z):
    return two('Quadril','Coluna',(z-978)/205) if z<1183 else two('Coluna','Peito',(z-1183)/216)
def unwrap(n,rows,side,front,back):
    def project(i,j,idx):
        forward=cos(2*pi*(i+.5)/n)>0
        x0,y0,w,h=front if forward else back
        return [(x0+w*(.50+.487*sin(2*pi*k/n)*side),y0+h*sat((rows[l][0]-rows[0][0])/(rows[-1][0]-rows[0][0]))) for k,l in idx]
    project.perface=True;return project
r=[(938,0,2,184,137),(952,0,0,188,140),(990,0,6,176,128),(1022,0,7,180,129),
   (1070,0,8,161,110),(1145,0,10,163,110),(1236,0,9,183,125),(1335,0,4,208,135),
   (1402,0,2,216,130),(1495,0,-3,211,109),(1537,0,-5,160,97),(1580,0,-6,96,79),(1588,0,-5,69,66)]
def drape(t,x,y,z,i):
    fold=(4*sin(5*t+i*2)+3*sin(10*t+i*.5))*bell(z-1029,100)
    y+=cos(t)*fold+max(0,cos(t))*(8*bell(z-1360,75)*bell(abs(x)-88,53)-6*bell(x,16)*bell(z-1370,87))
    z+=6*sin(3*t+.6*i)*bell(z-990,70)-24*max(0,cos(t))**2*sat((z-1518)/66)-13*bell(z-1492,35)*abs(sin(t))
    return x+sin(t)*fold,y,z
shirtUV=unwrap(16,r,1,(.003,.505,.494,.461),(.503,.505,.494,.461))
def shirt(i,j,idx):
    m=shirtUV(i,j,idx)
    return [(u,v-.028*sat((v-.915)/.04)) for u,v in m]
shirt.perface=True
ring(r,16,cloth,torso,drape,shirt)
def collar(t,x,y,z,i):return x,y,z-24*max(0,cos(t))**2
ring([(1577,0,-5,101,81),(1591,0,-5,72,70)],16,rib,'Peito',collar,cap=False)
ring([(1582,0,-5,96,80),(1587,0,-5,85,77)],16,cream,'Peito',collar,cap=False)
center={}
for s,side in [(-1,'D'),(1,'E')]:
    up,lo,palm,thigh,shin,foot=[a+'.'+side for a in ('Braço','Antebraço','Mão','Coxa','Canela','Pé')]
    shoulder=(s*201,-2,1512);elbow=(s*256,-14,1169);wrist=(s*286,42,905)
    hip=(s*97,0,967);knee=(s*119,27,534);ankle=(s*132,-1,87)
    bones.extend([(up,shoulder,elbow,'Peito'),(lo,elbow,wrist,up),(palm,wrist,(s*284,50,803),lo),
        (thigh,hip,knee,'Quadril'),(shin,knee,ankle,thigh),(foot,ankle,(s*148,167,50),shin)])
    def arm_w(x,y,h):
        if h>1380:return two(up,'Peito',sat((h-1390)/126)*sat((230-abs(x))/101))
        if h<956:return two(palm,lo,(h-882)/47)
        # Broader blend on the inside of the elbow prevents a folded surface.
        # The point at the rear travels with the proximal ulna.
        inside=sat((y+39)/62)
        span=94+68*inside
        midpoint=1175-7*inside
        t=sat(.5+(h-midpoint)/span)
        w=t*(.72+.28*t*(3-2*t))
        return two(lo,up,w)
    def mirror(rows):return [(z,x*s,y,w,d)for z,x,y,w,d in rows]
    sleeve=mirror([(1295,243,1,62,72),(1306,243,1,61,72),(1360,238,3,63,78),(1430,222,-2,66,80),
                   (1482,205,-6,61,75),(1510,185,-6,43,58),(1525,139,-6,21,38)])
    def tilt(a,x,y,z,j):return (x,y,z-s*sin(a)*(9+10*bell(z-1490,70))-2*bell(z-1513,21))
    # Ease the sleeve under the shoulder. Keep the top cap inside the torso.
    ring(sleeve,12,cloth,arm_w,tilt,lambda u,v:(.61+u*.255,.602+.166*v))
    for z,c,h in [(1294,rib,15),(1300,cream,4)]:
        ring(mirror([(z,243,1,63,73),(z+h,243,1,62,74)]),12,c,arm_w,tilt,cap=False)
    # Each station describes height, lateral offset, anterior offset, half breadth,
    # and half depth. The elbow is wider across the epicondyles than in profile.
    fore=mirror([
        (799,284,50,10,35),(813,286,50,16,43),(839,287,50,19,44),
        (868,288,48,20,39),(890,287,45,19,33),(908,286,41,20,31),
        (926,285,37,22,32),(958,282,30,24,33),(996,278,21,28,35),
        (1039,273,11,33,39),(1076,268,4,39,43),(1106,263,-3,42,45),
        (1129,259,-8,42,44),(1149,257,-10,40,44),(1166,256,-12,40,43),
        (1183,255,-11,39,42),(1204,253,-8,40,44),(1231,251,-5,43,49),
        (1260,248,-1,45,53),(1293,244,1,47,54),(1335,239,1,44,51)])
    def sculpt(t,x,y,z,j):
        # Thumb side faces forward in a relaxed hand. The outside of each
        # forearm has a high extensor ridge, the inner contour a lower belly.
        front=cos(t);outside=s*sin(t)
        ridge=bell(z-1115,70)*max(0,.72*outside+.69*front)**4
        flexor=bell(z-1080,63)*max(0,-.83*outside+.56*front)**4
        elbow=bell(z-1160,29)*max(0,-front)**5
        epicondyle=bell(z-1174,16)*outside**6
        tendon=bell(z-1005,73)*max(0,front)**6
        bicep=bell(z-1253,42)*max(0,front)**3
        indentation=bell(z-1180,19)*max(0,front)**5
        width=4.0*ridge+3.8*flexor+1.6*epicondyle-1.6*elbow
        depth=5*ridge+3*flexor+5.5*elbow+1.5*tendon+2.8*bicep-1.0*indentation
        x+=sin(t)*width
        y+=front*depth
        # The rings tilt across the joint and along the wrist.
        z+=front*(2*bell(z-1160,57)+5*bell(z-945,74))
        if j<2:z+=max(0,-front)**2*(15 if j==0 else 9)+abs(front)*2
        if j<=4:
            # Arch of the palm and the metacarpophalangeal joints
            x-=s*3.8*(front**2)*bell(z-828,38)
        return x,y,z
    def arm_uv(i,j,idx):
        # Keep the painted fold on the inner elbow of each mirrored arm.
        return [((k/12 if s>0 else 1-k/12),.03+.95*(fore[l][0]-805)/530) for k,l in idx]
    arm_uv.perface=True
    arm_grid=ring(fore,12,skin,arm_w,sculpt,arm_uv)
    # Curved individual fingers, thumb in opposition and knuckle ridges.
    for i,(l,cy,rad,curl) in enumerate([(85,32,10.2,17),(91,11,10.3,23),(83,-10,9.7,27),(66,-30,8.7,30)]):
        path=[]
        for t in [0,.3,.56,.79,1]:
            path.append((s*(285+3*sin(pi*t)-curl*t*t),50+cy*(1+.025*t)-2*t*t,823-l*t+(8 if i==3 else 0)+curl*.32*t*t))
        tube(path,[rad*1.15,rad,rad*.89,rad*.80,rad*.49],skin,palm,6)
    tube([(s*284,60,874),(s*277,76,855),(s*269,88,837),(s*263,98,817),(s*261,100,802)],[11,15,12,10,7],skin,palm,7)
    if s<0:
        ring(mirror([(934,284,35,27,37),(957,282,30,28,37)]),12,rubber,lo)
        tube([(-306,33,945),(-313,33,945)],[20,20],metal,lo,10)
        tube([(-313,35,945),(-315,35,945)],[16,16],ink,lo,10)
        tube([(-316,45,949),(-316,35,945),(-316,31,938)],1.25,cream,lo,4)
    # Continuous trouser rise, each half sewn along centre line.
    legrows=[(92,131,2,64,74),(110,131,6,64,78),(139,132,10,58,66),(164,132,12,62,73),
       (222,131,-2,53,62),(347,129,-15,67,78),(429,125,1,62,68),(489,120,15,66,70),
       (518,119,24,63,74),(546,118,25,66,77),(603,117,17,74,86),(702,112,6,83,100),
       (797,99,2,92,111),(840,95,1,95,112),(899,94,-4,94,117),(945,88,-3,88,114),(991,82,0,82,109)]
    def legw(z):
        if z>796:return two(thigh,'Quadril',(z-815)/171)
        if z<190:return two(foot,shin,(z-75)/75)
        return two(shin,thigh,(z-461)/148)
    grid=[]
    for j,(z,c,d,w,radius) in enumerate(legrows):
        q=[]
        for i in range(13):
            a=i*pi/6-pi/2
            t=sat((z-840)/60);xx=mix(c+w*sin(a),2*w*sin(i*pi/12),t)
            f=mix(cos(a),cos(i*pi/12),t)
            ripple=sin(5*a+j*1.8+s)*sat((800-z)/100)*(3+3*bell(z-145,50))
            y=d+f*(radius+ripple)-7*t*max(0,-f)
            h=z+sin(2*a+j*.84+s)*sat((795-z)/146)*7
            if i==12 and t==0:q.append(q[0]);continue
            if i in [0,12] and z>=840 and s<0:
                center[(j,i)]=vert((0,y,h),'Quadril');q.append(center[(j,i)]);continue
            if i in [0,12] and z>=840 and s>0:q.append(center[(j,i)]);continue
            q.append(vert((s*xx,y,h),legw(z)))
        if z==840 and s<0:center[(j,12)]=q[0]
        grid.append(q)
    def jeans(i,j,indices):
        return [((.503 if i>=6 else .004)+.49*(abs(k-6)/6),
                .007+.485*(legrows[l][0]-92)/899) for k,l in indices]
    jeans.perface=True
    surface(grid,cloth,jeans,flip=s<0,wrap=False)
    poly(grid[0][:-1],rubber,flip=s>0)
    # Worn sneakers, raised side stripe, toe bumper and flat cotton laces.
    def sneaker(t,x,y,z,j):
        return x+s*y*.116,y,z+8*sat((y-124)/75)**2
    for material,shape in [(rubber,[(0,132,54,56,137),(7,132,54,59,139)]),
        (sole,[(7,132,54,59,139),(25,132,54,58,138)]),
        (suede,[(25,132,54,57,137),(47,132,54,55,134),(62,132,46,53,128),
              (76,132,15,51,93),(108,132,3,46,65),(126,132,0,43,55)])]:
        ring(mirror(shape),12,material,foot,sneaker)
    for i in range(4):
        y=121-13*i;z=76+5*i
        tube([(s*(132+q*23+y*.116),y+q*4,z-q*q*4) for q in (-1,0,1)],2.4,cream,foot,4)
    tube([(s*186, -15,53),(s*193,48,37),(s*193,94,50)],[3,4,2],cream,foot,4)
scale=1.90/max(v.z for v in P)
def posture(v):
    x,y,z=v
    # A gentle forward neck, more relaxed elbows and grounded stance.
    y-=.009*sat((z-1.28)/.4)
    z+=.013*bell(z-1.54,.094)
    t=sat((.83-z)/.58)*sat((.236-abs(x))/.034)
    y+=.032*t*(1 if x>0 else -1)
    x+=.018*t*(1 if x>0 else -1)
    return V((x,y,z))*scale
P=[posture(v) for v in P]
mesh=bpy.data.meshes.new('Marley • malha original');mesh.from_pydata(P,[],F);mesh.update()
body=bpy.data.objects.new('Marley',mesh);sc.collection.objects.link(body)
for m in materials:mesh.materials.append(m)
layer=mesh.uv_layers.new(name='Cor')
for f in mesh.polygons:
    f.use_smooth=len(f.vertices)<=4;f.material_index=M[f.index]
    for j,idx in enumerate(f.loop_indices):layer.data[idx].uv=UV[f.index][j]
arm=bpy.data.armatures.new('Marley');rig=bpy.data.objects.new('Esqueleto',arm);sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig;rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for name,pt,end,parent in bones:
    bone=arm.edit_bones.new(name);bone.head=posture(xyz(pt));bone.tail=posture(xyz(end))
    if parent:bone.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for name,*_ in bones:body.vertex_groups.new(name=name)
for i,weights in enumerate(W):
    assert abs(sum(weights.values())-1)<1e-5
    for name,w in weights.items():body.vertex_groups[name].add([i],w,'REPLACE')
body.parent=rig;body.modifiers.new('Pose','ARMATURE').object=rig
# Quad winding follows the rig's forward axis. Normals on free hair cards face out.
for f in mesh.polygons:
    if materials[f.material_index]==hair:
        n=f.center-V((0,-.02,1.783))
        if f.normal.dot(n)<0:f.flip()
mesh.update()
mesh.calc_loop_triangles()
print('MODELO',len(P),len(mesh.loop_triangles),body.dimensions[:],flush=True)
bpy.ops.object.select_all(action='DESELECT')
rig.hide_set(True);bpy.context.view_layer.objects.active=body
sc.render.engine='CYCLES';sc.cycles.samples=3;sc.cycles.use_denoising=True
world=bpy.data.worlds.new('Ardósia');world.use_nodes=True;sc.world=world
world.node_tree.nodes['Background'].inputs[0].default_value=(.019,.027,.034,1)
sc.view_settings.view_transform='Standard'
for xyz0,power,size,c in [((-2,-3,3.7),185,2.4,(1,.91,.8)),((2,-2,2.4),81,2.5,(.66,.8,1)),((1.5,1,3),125,1.5,(1,.92,.81))]:
    bpy.ops.object.light_add(type='AREA',location=xyz0);l=bpy.context.object
    l.data.energy=power;l.data.color=c;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(V((0,0,1.15))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-5,1.2));cam=bpy.context.object;sc.camera=cam
cam.data.type='ORTHO'
def view(x,z,width,w,h,angle=0):
    cam.location=(x+5*sin(angle),-5*cos(angle),z+.04)
    cam.rotation_euler=(V((x,0,z))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=width;sc.render.resolution_x=w;sc.render.resolution_y=h
def shot(label):
    sc.render.filepath=str(base/'Previa'/(label+'.png'));bpy.ops.render.render(write_still=True)
view(0,1.635,.799,640,480,.32)
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active;sp.overlay.show_overlays=False;sp.shading.type='MATERIAL'
        sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=4
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Marley.blend'),compress=True)
shot('Rosto')
rig.location.x=-.72
for i,degrees in enumerate([79,182]):
    clone=body.copy();clone.parent=None;clone.modifiers.clear();sc.collection.objects.link(clone)
    clone.rotation_euler.z=math.radians(degrees);clone.location.x=.72*i
view(0,.95,2.22,870,800)
shot('Corpo')
