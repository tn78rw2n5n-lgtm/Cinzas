"""Cinzas | Uma noite qualquer. Executar com Blender 4.5.7."""
import bpy,sys,math,random,json
import numpy as np
from math import sin,cos,pi,radians as rad
from mathutils import Vector,Matrix,Euler
from pathlib import Path
fonte=Path(__file__).resolve().parent
sys.path.insert(0,str(fonte))
from roteiro import *
p=fonte.parent
art=p.parent/'Art'
externos=art/'Casa/Fonte/Externos'
tex=fonte/'Mapas'
tex.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
c=bpy.context.scene
c.name='Uma noite qualquer'
c.frame_start=1;c.frame_end=frame(fim)-1;c.render.fps=fps
c.render.resolution_x=1280;c.render.resolution_y=720
c.render.use_persistent_data=True
c.cycles.max_bounces=3
c.cycles.samples=6
c.unit_settings.system='METRIC'
c.world=bpy.data.worlds.new('Céu')
c.world.color=(.114,.158,.223)
c.render.engine='CYCLES'
c.cycles.samples=15
c.cycles.use_denoising=True
c.cycles.preview_samples=12
c.cycles.use_preview_denoising=True
c.cycles.preview_denoising_start_sample=1
c.view_settings.view_transform='AgX'
c.view_settings.look='AgX - Medium High Contrast'
c.render.resolution_percentage=100
c.render.image_settings.file_format='PNG'
c.render.image_settings.color_mode='RGB'
rng=np.random.default_rng(97)
random.seed(971)
def col(nome):
    q=bpy.data.collections.new(nome)
    c.collection.children.link(q)
    return q
sal=col('01 · Sala')
cop=col('02 · Copa e cozinha')
palco=col('03 · Paredes e piso de estudo')
luz=col('04 · Iluminação e câmeras')
mat={}
def cor(hexadecimal):
    return tuple((int(hexadecimal[i:i+2],16)/255)**2.2 for i in (0,2,4))
def material(nome,tom,arq=None,brilho=0,asp=.79,metal=0):
    m=bpy.data.materials.new(nome)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*cor(tom),1)
    m.diffuse_color=(*cor(tom),1)
    bs.inputs['Roughness'].default_value=asp
    bs.inputs['Specular IOR Level'].default_value=.24
    bs.inputs['Metallic'].default_value=metal
    if arq:
        t=m.node_tree.nodes.new('ShaderNodeTexImage')
        t.location=(-410,100)
        t.image=bpy.data.images.load(str(arq),check_existing=True)
        m.node_tree.links.new(t.outputs[0],bs.inputs['Base Color'])
    if brilho:
        bs.inputs['Emission Color'].default_value=(*cor(tom),1)
        bs.inputs['Emission Strength'].default_value=brilho
    mat[nome]=m
    return m
def mapa(nome,dados,tom,brilho=0,asp=.79):
    y,x=dados.shape[:2]
    f=tex/(nome+'.png')
    im=bpy.data.images.new(nome,width=x,height=y,alpha=False)
    rgba=np.ones((y,x,4),dtype='f')
    rgba[:,:,:3]=np.clip(dados/255.,0,1)
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.filepath_raw=str(f);im.file_format='PNG';im.save()
    bpy.data.images.remove(im)
    material(nome,tom,f,brilho,asp)
def leitura(nome):
    im=bpy.data.images.load(str(externos/nome/(nome+'.jpg')))
    w,h=im.size
    ar=np.empty(w*h*4,dtype='f')
    im.pixels.foreach_get(ar)
    bpy.data.images.remove(im)
    return ar.reshape(h,w,4)[:,:,:3]*255.
def rgb(h):return np.array([int(h[i:i+2],16) for i in (0,2,4)])
def ru(n,t):return np.repeat(np.repeat(rng.normal(size=(n//t,n//t)),t,axis=1),t,axis=0)
def materializar():
    for nome,tom in [('palha','dcc294'),('ouro','b98a52'),('linha','b2976a'),('creme','e4d7b9'),('areia','ae9774'),('preto','191d1c'),('azul','2c575a'),('concha','ddd7bd'),('areia2','92724a'),('terracota','a75739'),('cafe','382521'),('verde','576646'),('vidro','669697'),('sombra','292526'),('grafite','383c40'),('barro','ab492d'),('canela','774831'),('folha','40562e'),('folha2','69814b'),('carvao','202425'),('espuma','faf2d3'),('vermelho','aa4930'),('manga','e29c36'),('azeitona','738058'),('madeira','75402c'),('esmalte','266665'),('friso','754126'),('ferro','3d3a35')]:
        material(nome,tom,asp=.53 if nome in ('vidro','esmalte','concha') else .74)
    material('inox','9b9b91',asp=.39,metal=.43)
    material('luz','ffd29a',brilho=3.5)
    material('led','ff7951',brilho=1.1)
    material('noite','39648b',brilho=.47)
    escura=leitura('dark_wood')
    clara=leitura('rosewood_veneer1')
    for nome,base,tom in [('cedro',clara,'925536'),('jatoba',escura,'593329'),('freijo',clara,'bc8756'),('imbuia',escura,'6b4131'),('ninho',escura,'375a54')]:
        y=base.mean(2)
        y=(y-y.mean())/max(y.std(),1.)
        madeira=rgb(tom)*(1+.158*y[...,None])
        mapa(nome,madeira,tom,asp=.66)
    tecido=leitura('wool_boucle').mean(2)
    tecido=tecido[::2,::2]
    tc=1+.144*(tecido-tecido.mean())/tecido.std()
    for nome,tom in [('linho','d5bd90'),('musgo','41685c'),('cobre','b35937'),('bordo','833e35'),('teal','215052')]:
        mapa(nome,tc[...,None]*rgb(tom),tom)
    n=512
    y,x=np.indices((n,n),dtype='f')/n
    def diamantes(x,y,ax,ay):
        return abs((x*ax)%1-.5)+abs((y*ay)%1-.5)
    tap=diamantes(x,y,8,6)
    d=np.minimum(np.minimum(x,1-x)*1.5,np.minimum(y,1-y))
    cores=np.where((tap[...,None]<.49),rgb('a07450'),rgb('c59465'))
    cores=np.where((tap[...,None]<.34),rgb('83533d'),cores)
    cores=np.where((tap[...,None]<.245),rgb('355354'),cores)
    cores=np.where((tap[...,None]<.142),rgb('cd9a65'),cores)
    cores=np.where((tap[...,None]<.082),rgb('d5c195'),cores)
    for z,k in [(.111,'3a4b47'),(.102,'9a5738'),(.094,'dbb478'),(.086,'463f36'),(.067,'935638'),(.039,'392f2a'),(.033,'cb9d68'),(.026,'344845'),(.008,'ddd0ab')]:
        cores=np.where(d[...,None]<z,rgb(k),cores)
    mapa('Tapete',cores*tc[:n,:n,None],'93624b')
    geo=diamantes(x,y,4,4)
    bordado=np.where((abs(geo[...,None]-.39)<.086)|(geo[...,None]<.2),rgb('a7462b'),rgb('d4a860'))
    bordado=np.where((abs(geo[...,None]-.69)<.055),rgb('fff0c0'),bordado)
    mapa('Bordado',bordado*tc[:n,:n,None],'be7335')
    gran=ru(n,1)*2.4+ru(n,4)*1.6+ru(n,16)*1+ru(n,32)*.55
    for nome,tom in [('cal','e6d4b5'),('parede','827d60'),('mare','466761'),('chao','bdaa8f'),('argila','b16848'),('pedra','504d49'),('tinta','dddac9'),('louca','cfc8aa'),('castanha','826849')]:
        z=gran*(4.7 if nome=='pedra' else 1.)
        if nome=='chao':
            z=z-32*(ru(n,2)>2.12)+21*(ru(n,2)<-2.25)-37*(np.minimum.reduce((x,y,1-x,1-y))<.003)
        mapa(nome,rgb(tom)+z[...,None],tom,asp=.54 if nome in ['tinta','louca','pedra'] else .8)
    for nome,tom in [('caju','df5a21'),('amarelo','eb9d25'),('goiaba','ac2b1c')]:
        mapa(nome,rgb(tom)+gran[...,None]*1.25+np.sin(y*5)[...,None]*[25,34,7],tom)
    # Bandeira de ladrilhos inspirada nas ondas da orla.
    mosaico=np.ones((n,n,3))*rgb('e6d5b1')
    curva=np.sin(x*2*pi)*.17
    ondas=np.abs(((y-curva)*2)%1-.5)
    mosaico[ondas<.237]=rgb('397270')
    mosaico[ondas<.104]=rgb('285154')
    mosaico[abs(ondas-.315)<.024]=rgb('cb8545')
    mosaico[np.minimum.reduce((x,y,1-x,1-y))<.012]=rgb('99866e')
    mapa('Ondas',mosaico+gran[...,None]*1.5,'618575')
materializar()

import bmesh
I=Matrix.Identity(4)
T=Matrix.Translation
def R(a,axis='Z'):return Matrix.Rotation(rad(a),4,axis)
def v(x):return Vector(x)
def inserir(o):
    grupo.objects.link(o)
    return o
def mesh(nome,V,F,m,b=0,esc=.55):
    geo=bpy.data.meshes.new(nome)
    geo.from_pydata(V,[],F)
    geo.update()
    if b:
        bm=bmesh.new()
        bm.from_mesh(geo)
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=b,segments=1,affect='EDGES',clamp_overlap=True)
        bm.to_mesh(geo);bm.free();geo.update()
    geo.materials.append(mat[m])
    uv=geo.uv_layers.new()
    for f in geo.polygons:
        a=max(range(3),key=lambda i:abs(f.normal[i]))
        i,j=[k for k in range(3) if k!=a]
        for l in f.loop_indices:
            pt=geo.vertices[geo.loops[l].vertex_index].co
            uv.data[l].uv=(pt[i]/esc+.5,pt[j]/esc+.5)
    o=inserir(bpy.data.objects.new(nome,geo))
    o.matrix_world=base
    return o
def box(m,pos,d,b=.004,rot=0,esc=.55,nome=''):
    x,y,z=[a*.5 for a in d]
    V=[(a*x,j*y,h*z) for h in [-1,1] for a,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    o=mesh(nome or m,V,[(0,3,2,1),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],m,b,esc)
    o.matrix_world=base@T(pos)@(R(rot) if isinstance(rot,(int,float)) else rot)
    return o
def torneado(m,pos,rz,n=16,rot=I,nome=''):
    V=[(r*cos(j*2*pi/n),r*sin(j*2*pi/n),z) for r,z in rz for j in range(n)]
    F=[tuple(reversed(range(n)))]
    for k in range(len(rz)-1):
        for j in range(n):
            a=k*n+j;h=k*n+(j+1)%n
            F.append((a,h,h+n,a+n))
    F.append(tuple(range(len(V)-n,len(V))))
    o=mesh(nome or m,V,F,m,0,.22)
    o.matrix_world=base@T(pos)@rot
    return o
def lat(m,pos,r,h,n=14,rot=I):
    return torneado(m,pos,[(r,-h*.5),(r,h*.5)],n,rot)
def barra(m,a,b,r,n=8):
    w=v(b)-v(a)
    return lat(m,(v(a)+v(b))*.5,r,w.length,n,w.to_track_quat('Z','Y').to_matrix().to_4x4())
def asset(key,pos,sc=1,rot=0):
    caminho=art/'Casa/Farol/Farol.glb' if key=='Farol' else externos/key/(key+'.gltf')
    bpy.ops.import_scene.gltf(filepath=str(caminho))
    sel=list(bpy.context.selected_objects)
    obs=[(o,o.matrix_world.copy()) for o in sel if o.type=='MESH']
    pts=[a@v.co for o,a in obs for v in o.data.vertices]
    bb=[(min(t[i] for t in pts),max(t[i] for t in pts)) for i in range(3)]
    piv=v((sum(bb[0])/2,sum(bb[1])/2,bb[2][0]))
    for o,a in obs:
        o.parent=None
        for g in list(o.users_collection):g.objects.unlink(o)
        inserir(o)
        o.matrix_world=base@T(pos)@R(rot)@Matrix.Scale(sc,4)@T(-piv)@a
    for o in sel:
        if o.type!='MESH':bpy.data.objects.remove(o,do_unlink=True)
def light(pos,power,color,size,alvo,nome):
    d=bpy.data.lights.new(nome,'AREA')
    d.color=color;d.energy=power;d.shape='DISK';d.size=size
    o=bpy.data.objects.new(nome,d)
    luz.objects.link(o);o.location=pos
    o.rotation_euler=(v(alvo)-v(pos)).to_track_quat('-Z','Y').to_euler()
    return o
material('ceu','31506c',brilho=.48)
material('janela','ffbe70',brilho=1.3)
material('salvia','879785')
material('marfim','eae2d5')
material('feijao','622e22')
material('farinha','f7d995')
material('suco','ed8b1c',asp=.31)
material('tela','a2e2ff',brilho=.8)
material('telaTV','ffffff',fonte/'Plantao.png')
nd=mat['telaTV'].node_tree
bs=nd.nodes.get('Principled BSDF')
nd.links.new(bs.inputs['Base Color'].links[0].from_socket,bs.inputs['Emission Color'])
bs.inputs['Emission Strength'].default_value=.93
base=I
grupo=palco
def comodo(cx):
    box('chao',(cx,0,-.055),(5.5,6,.11),0,esc=.49)
    box('cal',(cx,0,3.08),(5.5,6,.12),0)
    box('mare',(cx,-3.,1.5),(5.5,.1,3.1),0)
    box('imbuia',(cx,-2.93,.065),(5.5,.06,.13))
    for i in [-1,1]:
        box('parede' if i>0 else 'mare',(cx+i*2.72,0,1.51),(.1,6,3.08),0)
        box('imbuia',(cx+2.65*i,0,.06),(.05,6,.12))
        box('creme',(cx+2.65*i,0,2.95),(.08,6,.14))
    box('cal',(cx,2.47,1.5),(5.5,.1,3.1),0)
    box('imbuia',(cx,2.39,.055),(5.5,.06,.11))
def janela(larg=1.96):
    box('jatoba',(0,0,1.6),(larg+.22,.08,1.5))
    box('ceu',(0,-.047,1.6),(larg,.018,1.36))
    for k in range(17):
        x=random.uniform(-larg*.45,larg*.45);h=random.uniform(.14,.68)
        box('grafite',(x,-.059,.942+h/2),(.145,.012,h),0)
        for i in range(1,int(h/.078)):
            if random.random()>.57:box('janela',(x-.025,-.073,.943+i*.078),(.035,.006,.027),0)
    for x in (-larg/2,-larg/4,0,larg/4,larg/2):
        box('freijo',(x,-.097,1.6),(.036,.061,1.39))
    for z in (1.,1.57,2.27):box('cedro',(0,-.09,z),(larg+.08,.062,.046))
    box('imbuia',(0,-.11,.91),(larg+.34,.21,.065))
    barra('ouro',(-larg*.69,-.22,2.45),(larg*.69,-.22,2.45),.016)
    for s in [-1,1]:
        V=[];F=[]
        for j,(z,dx,w) in enumerate([(2.46,0,1),(2.38,0,1),(1.78,.025,.82),(1.29,.09,.56),(.85,.044,.95)]):
            for k in range(25):
                x=s*(larg*.48+dx+(k/24-.5)*.52*w)
                V.append((x,-.24+.043*cos(k*1.31),z+.016*sin(.9*k)))
                if k and j:
                    a=j*25+k;F.append((a-26,a-25,a,a-1))
        mesh('Cortina franzida',V,F,'linho')
        box('cobre',(s*(larg*.48+.09),-.255,1.29),(.31,.103,.065),.021)
def pratos(x,y,z):
    torneado('louca',(x,y,z),[(.074,.002),(.091,.004),(.129,.022),(.128,.029),(.115,.028),(.083,.011)],28,nome='Porcelana')
    torneado('esmalte',(x,y,z),[(.126,.029),(.128,.030),(.124,.030)],28)
    for j,(m,a,h,r) in enumerate([('marfim',-.041,.044,.051),('feijao',.034,.033,.049),('barro',.018,.041,.035)]):
        px=x+a;py=y+(-.036 if j==2 else .017)
        torneado(m,(px,py,z+.011),[(r,.001),(r*.91,h*.53),(r*.58,h*.77),(r*.19,h*.9)],9)
        for k in range(12):
            u=random.uniform(-.027,.027);w=random.uniform(-.02,.02)
            box(random.choice([m,m,'areia' if j==0 else 'canela' if j==1 else 'azeitona']),(px+u,py+w,z+.012+h*.76-(abs(u)+abs(w))*.18),(.011,.015,.01),.002,random.random()*180)
    for sign in [-1,1]:
        ax=x+.151*sign
        box('inox',(ax,y-.023,z+.007),(.013,.128,.006),.002)
        if sign==1:box('inox',(ax,y+.068,z+.007),(.015,.069,.003),.001)
        else:
            box('inox',(ax,y+.049,z+.008),(.025,.023,.004),.001)
            for k in range(4):box('inox',(ax+(k-1.5)*.007,y+.071,z+.009),(.003,.03,.003),0)
    ax=x+.202;ay=y-.093
    torneado('vidro',(ax,ay,z),[(.029,0),(.033,.01),(.04,.126),(.037,.129),(.034,.124),(.032,.086)],12)
    lat('suco',(ax,ay,z+.099),.035,.009,12)
    torneado('concha',(ax,ay,z+.12),[(.0401,0),(.04,.005),(.038,.006)],12)
def cadeira():
    box('cedro',(0,.01,.424),(.47,.45,.067),.023)
    box('musgo',(0,.004,.468),(.444,.433,.062),.029)
    for s in [-1,1]:
        x=s*.195
        for k in [-1,1]:
            barra('imbuia',(x*1.14,.203*k,.01),(x,.18*k,.422),.028)
        barra('cedro',(x,.17,.4),(x,.258,1.08),.029)
        barra('imbuia',(x,-.183,.20),(x,.185,.20),.016)
    for i in range(-2,3):
        box('freijo',(i*.065,.225,.791),(.045,.027,.415),.006,R(-7,'X'))
    for z,y in [(.63,.2),(.98,.25),(1.055,.26)]:
        box('cedro',(0,y,z),(.459,.061,.082),.015)
def jarro(m,pos,s=1):
    x,y,z=pos
    torneado(m,pos,[(.058*s,0),(.08*s,.038*s),(.087*s,.14*s),(.052*s,.18*s),(.051*s,.234*s),(.059*s,.249*s),(.049*s,.247*s),(.045*s,.21*s)],18)
    for h in [.065,.085,.092]:
        lat('palha',(x,y,z+h*s),(.081+.044*h)*s,.005*s)
    for a,b in [((.042,.207),(.129,.183)),((.129,.183),(.128,.111)),((.128,.111),(.067,.083))]:
        barra(m,(x+a[0]*s,y,z+a[1]*s),(x+b[0]*s,y,z+b[1]*s),.011*s)
comodo(0);comodo(8)
grupo=cop
base=T((0,2.401,0))
janela(1.67)
base=T((-2.65,.1,0))@R(90)
janela(2.09)
base=I
box('jatoba',(0,0,.727),(1.71,1.107,.069),.021,nome='Mesa de jantar')
box('cedro',(0,0,.76),(1.715,1.11,.027),.012,esc=.93)
for i in [-1,1]:
    box('freijo',(0,.543*i,.733),(1.67,.011,.011))
    for j in [-1,1]:
        torneado('imbuia',(.742*i,.434*j,0),[(.05,0),(.053,.04),(.043,.065),(.039,.13),(.052,.46),(.058,.53),(.049,.55),(.055,.59),(.055,.7)],8)
box('Bordado',(0,0,.776),(1.716,.315,.006),0,esc=.352)
for i in [-1,1]:
    box('Bordado',(.863*i,0,.68),(.006,.315,.195),0,esc=.352)
    for j in range(16):barra('linho',(.864*i,-.15+j*.02,.598),(.865*i,-.15+j*.02,.542),.003,5)
loc={'M':(-1.076,0,90,.58),'A':(1.098,0,-90,.585),'Q':(0,.761,0,.566),'J':(0,-.765,180,.579)}
for nome,(x,y,a,h) in loc.items():
    base=T((x,y,0))@R(a)
    cadeira()
    box('teal',(0,-.423,.781),(.467,.327,.005),.002,nome='Lugar americano')
    for i in [-1,1]:box('ouro',(i*.217,-.423,.784),(.006,.316,.002),0)
    pratos(0,-.426,.785)
base=I
jarro('barro',(.267,-.105,.78),.95)
torneado('esmalte',(-.079,0,.779),[(.088,0),(.122,.023),(.175,.093),(.169,.099),(.159,.087),(.107,.035)],24)
for k in range(8):
    a=2*pi*k/7
    x=-.079+.092*cos(a)*(k!=7);y=.09*sin(a)*(k!=7);z=.858+.04*(k==7)
    rot=R(360*k/7+90)@R(49,'X')
    torneado(['amarelo','caju','goiaba'][k%3],(x,y,z),[(.029,-.04),(.04,-.025),(.037,.007),(.024,.046),(.012,.052)],9,rot,'Caju')
    torneado('castanha',v((x,y,z))+rot@v((0,0,-.039)),[(.005,-.024),(.011,-.014),(.008,.001)],7,rot@R(30,'Y'))

exec((fonte/"ambiente.py").read_text())
exec((fonte/"elenco.py").read_text())
exec((fonte/"plantao.py").read_text())
exec((fonte/"cortes.py").read_text())
