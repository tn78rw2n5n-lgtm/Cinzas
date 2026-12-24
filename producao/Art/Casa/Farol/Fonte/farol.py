"""Farol antigo da Farolândia · maquete para a casa de Marley.
Blender 4.5.7. Execute em modo background como descrito em LEIA-ME.md.
"""
import bpy,sys,math,json
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
from math import pi,sin,cos
argv=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
destino=Path(argv[0]).resolve() if argv else Path(__file__).resolve().parents[1]
texturas=destino/'Fonte'/'Materiais'
prev=destino/'Previa'
for p in (texturas,prev):p.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
c=bpy.context.scene
c.name='Farolândia · Aracaju'
c.unit_settings.system='METRIC'
c.unit_settings.length_unit='CENTIMETERS'
def colecao(nome):
    g=bpy.data.collections.new(nome)
    c.collection.children.link(g)
    return g
modelo=colecao('Farol · Miniatura')
estudio=colecao('Estúdio · Fora da exportação')
materiais={}
rng=np.random.default_rng(1888)
def textura(nome,rgb):
    h,w=rgb.shape[:2]
    img=bpy.data.images.new(nome+'.png',width=w,height=h,alpha=False)
    a=np.ones((h,w,4),dtype='f')
    a[:,:,:3]=np.clip(rgb/255.,0,1)
    img.pixels.foreach_set(a.ravel())
    img.update()
    img.filepath_raw=str(texturas/img.name)
    img.file_format='PNG'
    img.save()
    img.pack()
    img.filepath_raw='//Fonte/Materiais/'+img.name
    return img
def material(nome,tom,metal=.0,asp=.72,em=0,imagem=None):
    m=bpy.data.materials.new(nome)
    m.use_nodes=True
    m.diffuse_color=tuple((np.array(tom)/255.)**2.2)+(1.,)
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=m.diffuse_color
    b.inputs['Metallic'].default_value=metal
    b.inputs['Roughness'].default_value=asp
    b.inputs['Specular IOR Level'].default_value=.265
    if imagem is not None:
        node=m.node_tree.nodes.new('ShaderNodeTexImage');node.location=(-450,170)
        node.image=textura(nome,imagem)
        m.node_tree.links.new(node.outputs[0],b.inputs['Base Color'])
    if em:
        b.inputs['Emission Color'].default_value=m.diffuse_color
        b.inputs['Emission Strength'].default_value=em
    materiais[nome]=m
    return m
def ruido(n):
    return np.repeat(np.repeat(rng.normal(size=(256//n,256//n)),n,0),n,1)
v,u=(np.indices((256,256),dtype='f')+.5)/256.
ru=ruido(1)*.57+ruido(2)*.37+ruido(4)*.22+ruido(8)*.18
def pintura(nome,tom,metal,asp,desgaste):
    pigmento=np.array(tom)+ru[...,None]*7
    oxido=np.clip((ru+2.15*(np.abs(v-.5)**8*256)-1.33)*.47,0,1)*desgaste
    sujo=np.exp(-np.minimum(v,1-v)*27)
    pigmento=pigmento*(1-.165*sujo[...,None])
    rgb=pigmento+(np.array([130,76,48])-pigmento)*oxido[...,None]
    material(nome,tom,metal,asp,imagem=rgb)
pintura('Ferro grafite',(39,48,50),.32,.61,.44)
pintura('Marfim',(222,217,194),.13,.69,.53)
pintura('Latão',(179,124,64),.60,.41,.34)
pintura('Cobre escuro',(52,87,82),.48,.53,.46)
pintura('Concreto',(145,142,129),.0,.93,.29)
material('Vão',(13,19,21))
material('Vidraça',(35,66,80),.18,.29)
material('Luz da lente',(255,172,76),0,.29,3.8)
material('Cristal âmbar',(255,213,119),.06,.23,1.5)
material('Porcelana',(236,225,184),.1,.43)
material('Pedra',(46,41,36),.07,.59,imagem=(np.array([54,48,43])+ru[...,None]*11))
preto='Ferro grafite';branco='Marfim';ouro='Latão';cobre='Cobre escuro'
# As dimensões locais são em centímetros. Um objeto por grupo de peças.
def inicio(nome):
    global vtx,faces,uvs,mp,suaves,grupo
    vtx=[];faces=[];uvs=[];mp=[];suaves=[];grupo=nome
def addface(f,m,uv=None,smooth=False):
    faces.append(f);mp.append(m);suaves.append(smooth)
    if uv is None:
        pts=np.array([vtx[i] for i in f])
        e=pts[1]-pts[0];e=e/np.linalg.norm(e)
        nor=np.cross(e,pts[2]-pts[0]);nor=nor/np.linalg.norm(nor)
        co=pts@np.array([e,np.cross(nor,e)]).T
        uv=(co-co.min(0))/np.maximum(np.ptp(co,axis=0),.00001)
    uvs.extend(uv)
def fim():
    me=bpy.data.meshes.new(grupo)
    me.from_pydata([tuple(Vector(q)*.01) for q in vtx],[],faces)
    me.update()
    lista=list(dict.fromkeys(mp))
    for m in lista:me.materials.append(materiais[m])
    for f,tag,s in zip(me.polygons,mp,suaves):
        f.material_index=lista.index(tag)
        f.use_smooth=s
    uv=me.uv_layers.new(name='UVMap')
    uv.data.foreach_set('uv',np.asarray(uvs,dtype='f').ravel())
    ob=bpy.data.objects.new(grupo,me);modelo.objects.link(ob)
    me.calc_loop_triangles()
    print('INFOCASA',grupo,len(me.loop_triangles))
    assert all(t.area>1.e-13 for t in me.loop_triangles),grupo
    return ob
def perfil(lista,mat,n=12,centro=(0,0,0),eixo=(0,0,1),tampas=(True,True),angulo=0,suave=False):
    q=Vector((0,0,1)).rotation_difference(Vector(eixo).normalized())
    origem=Vector(centro)
    base=len(vtx)
    for r,z in lista:
        for i in range(n):
            a=2*pi*i/n+angulo
            vtx.append(origem+q@Vector((cos(a)*r,sin(a)*r,z)))
    for j in range(len(lista)-1):
        tag=mat if isinstance(mat,str) else mat[j]
        for i in range(n):
            a=base+j*n+i;b=base+j*n+(i+1)%n
            addface([a,b,b+n,a+n],tag,[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)],suave)
    for f,usar in enumerate(tampas):
        if usar:
            ix=[base+f*(len(lista)-1)*n+i for i in range(n)]
            addface(ix if f else ix[::-1],mat if isinstance(mat,str) else mat[-1 if f else 0])
def vara(p1,p2,r,mat,n=5,tampas=(False,False),r2=None):
    d=Vector(p2)-Vector(p1)
    perfil([(r,0),(r2 or r,d.length)],mat,n,p1,d,tampas)
def aro(r,z,s,m,n=12):
    for j in range(n):vara(polar(r,j*2*pi/n,z),polar(r,(j+1)*2*pi/n,z),s,m,4)
def bloco(pos,dim,m,a=0):
    R=Matrix.Rotation(a,3,'Z')
    k=len(vtx)
    for z in (-1,1):
        for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]:
            vtx.append(Vector(pos)+R@Vector((x*dim[0]/2,y*dim[1]/2,z*dim[2]/2)))
    for ids in [[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]:
        addface([k+j for j in ids],m)
def polar(r,a,z):return Vector((r*sin(a),-r*cos(a),z))
def zcil(r,z1,z2,m,n=12,ta=(False,False)):
    perfil([(r,z1),(r,z2)],m,n,tampas=ta)
def circ(p,r,a,mat,k=6):
    vara(p,Vector(p)+Vector((sin(a),-cos(a),0))*.052,r,mat,k,(False,True))
inicio('01 · Pedestal e sapatas')
perfil([(7.55,0),(7.72,.18),(7.72,.7),(7.57,.83),(7.48,.89),(7.35,1.13),(7.19,1.21)],
       ['Pedra','Pedra',ouro,preto,'Pedra','Pedra'],24)
perfil([(6.9,1.205),(6.78,1.26)],'Concreto',20,tampas=(False,True))
# Apoios das oito colunas de ferro fundido.
ang=[pi/8+i*pi/4 for i in range(8)]
for a in ang:
    bloco(polar(5.99,a,1.45),(.85,.93,.40),'Concreto',a)
    bloco(polar(5.99,a,1.71),(.69,.78,.12),preto,a)
    vara(polar(5.99,a,1.746),polar(5.95,a,2.17),.29,preto,5,(False,True),.20)
fim()
inicio('02 · Fuste e cintas')
perfil([(1.64,1.25),(1.64,1.65),(1.39,1.81),(1.36,2.1),(1.26,7.65),(1.22,12.63),(1.175,17.68),(1.13,22.54),(1.12,27.38)],
       [preto,preto,branco,branco,preto,branco,preto,branco],12,tampas=(False,False))
for z,r in [(2.08,1.397),(7.64,1.32),(12.62,1.29),(17.67,1.244),(22.55,1.20),(26.71,1.23)]:
    zcil(r,z-.057,z+.057,preto,12)
# Abertura de acesso e vigias.
bloco((0,-1.32,3.07),(1.09,.18,2.43),preto)
bloco((0,-1.425,3.07),(.88,.056,2.25),cobre)
bloco((0,-1.485,4.35),(1.25,.47,.12),preto)
circ((.285,-1.457,3.03),.071,0,ouro)
for j in range(2):
    bloco((0,-2.04+.35*j,1.385+.135*j),(1.38,.42,.26+.27*j),'Concreto')
for j,(r,z) in enumerate([(1.31,5.84),(1.25,10.37),(1.21,15.22),(1.17,20.10),(1.14,24.42)]):
    for a in (0,):
        circ(polar(r-.045,a,z),.307,a,ouro if j%2 else preto)
        circ(polar(r+.005,a,z),.216,a,'Vidraça')
fim()
inicio('03 · Oito montantes')
niveis=[(5.99,1.77),(4.93,8.38),(4.0,14.23),(3.20,19.31),(2.54,23.54),(1.95,27.35)]
for a in ang:
    vara(polar(5.99,a,1.77),polar(1.95,a,27.35),.184,preto,5,(False,False),.124)
    for j,(r,z) in enumerate(niveis[1:]):
        vara(polar(r+.017,a,z-.135),polar(r-.017,a,z+.135),.212 if j<2 else .182,preto,4,(False,False))
fim()
inicio('04 · Treliça de ferro')
for j,((r,z),(rr,zz)) in enumerate(zip(niveis,niveis[1:])):
    for i,a in enumerate(ang):
        b=ang[(i+1)%8]
        vara(polar(rr,a,zz),polar(rr,b,zz),.086,preto,3)
        if j==0 and i==7:continue
        vara(polar(r+.035,a,z+.06),polar(rr+.035,b,zz-.06),.052,preto,3)
        vara(polar(r-.035,b,z+.06),polar(rr-.035,a,zz-.06),.052,preto,3)
        if j in (0,2):
            vara(polar(1.09,a,zz),polar(rr,a,zz),.067,preto,3)
fim()
inicio('05 · Vigia e galerias')
perfil([(1.86,26.78),(2.38,27.16),(2.45,27.29),(2.45,27.43),(2.13,27.51),(2.13,29.94),(2.24,30.08),(2.77,30.19),(2.77,30.37),(2.69,30.45)],
       [preto,preto,ouro,preto,branco,preto,branco,preto,preto],8,tampas=(True,True),angulo=pi/8)
for j in range(8):
    a=j*pi/4
    r=2.13*cos(pi/8)+.028
    bloco(polar(r,a,28.84),(.61,.098,.94),preto,a)
    bloco(polar(r+.061,a,28.84),(.458,.047,.774),'Vidraça',a)
    bloco(polar(r+.097,a,29.34),(.72,.29,.077),preto,a)
fim()
inicio('06 · Guarda-corpo')
for j in range(12):
    a=j*pi/6
    vara(polar(2.398,a,30.372),polar(2.398,a,31.48),.046,preto,4)
aro(2.398,31.46,.058,preto)
aro(2.398,30.935,.032,preto)
fim()
inicio('07 · Lanterna e lente')
perfil([(1.59,30.44),(1.59,30.72),(1.39,30.87),(1.39,31.25),(1.51,31.31),(1.51,31.43)],
       [branco,preto,preto,ouro,preto],10,tampas=(False,True))
for j in range(10):
    a=pi/10+j*pi/5
    vara(polar(1.365,a,31.39),polar(1.365,a,33.25),.065,preto,4)
perfil([(.64,31.43),(.64,31.59),(.74,31.73),(.758,32.05),(.862,32.18),(.873,32.47),(.766,32.61),(.687,32.92),(.61,33.21)],
       [ouro,'Cristal âmbar','Luz da lente','Cristal âmbar','Luz da lente','Cristal âmbar','Luz da lente','Cristal âmbar'],10,tampas=(False,False))
for z,r in [(31.94,.793),(32.72,.779)]:zcil(r,z-.044,z+.044,ouro,10)
fim()
inicio('08 · Cúpula')
perfil([(1.465,33.12),(1.59,33.22),(1.69,33.28),(1.69,33.38),(1.47,33.45),(1.28,33.91),(.91,34.31),(.37,34.65),(.27,34.71),(.27,34.87)],
       [preto,preto,ouro,preto,cobre,cobre,cobre,preto,ouro],10,tampas=(True,True))
perfil([(.103,34.85),(.206,34.99),(.148,35.15),(.069,35.21),(.022,35.5)],ouro,8,tampas=(False,True))
fim()

def luz(nome,loc,energia,tam,rgb,ponto=(0,0,.18)):
    d=bpy.data.lights.new(nome,'AREA')
    d.energy=energia;d.color=rgb;d.shape='DISK';d.size=tam
    o=bpy.data.objects.new(nome,d)
    estudio.objects.link(o)
    o.location=loc
    o.rotation_euler=(Vector(ponto)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
luz('Luz difusa',(-.37,-.49,.64),5.05,.45,(1,.867,.677))
luz('Preenchimento',(.48,-.40,.29),2.65,.49,(.68,.85,1))
luz('Recorte',(-.1,.31,.52),6.15,.29,(1,.79,.51))
c.world=bpy.data.worlds.new('Estúdio')
c.world.color=(.178,.205,.235)
piso=material('Fundo',(100,113,119),.0,.96)
d=bpy.data.meshes.new('Chão')
d.from_pydata([(-15,-15,0),(15,-15,0),(15,15,0),(-15,15,0)],[],[(0,1,2,3)])
d.materials.append(piso)
chao=bpy.data.objects.new('Chão do estúdio',d)
estudio.objects.link(chao)
chao.location.z=-.00001
cam=bpy.data.objects.new('Câmera do estúdio',bpy.data.cameras.new('Retrato'))
estudio.objects.link(cam)
c.camera=cam
c.render.engine='CYCLES'
c.cycles.samples=16
c.cycles.use_denoising=True
c.cycles.preview_samples=12
c.cycles.use_preview_denoising=True
c.cycles.preview_denoising_start_sample=1
c.view_settings.view_transform='AgX'
c.view_settings.look='AgX - Medium High Contrast'
c.render.resolution_percentage=100
c.render.image_settings.file_format='PNG'
c.render.filepath='//Previa/Farol.png'
def enquadrar(ang,altura,foco,abertura,rx,ry):
    cam.location=(sin(ang),-cos(ang),foco+altura)
    cam.rotation_euler=(Vector((0,0,foco))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=abertura
    cam.data.clip_start=.001
    c.render.resolution_x=rx;c.render.resolution_y=ry
enquadrar(.226,.174,.173,.413,696,940)
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        s=a.spaces.active
        s.region_3d.view_perspective='ORTHO'
        s.region_3d.view_distance=.54
        s.region_3d.view_location=(0,0,.174)
        s.region_3d.view_rotation=cam.rotation_euler.to_quaternion()
        s.clip_start=.001
        s.shading.type='RENDERED'
        s.shading.use_scene_world_render=True
        s.shading.use_scene_lights_render=True
        s.overlay.show_overlays=False;s.show_gizmo=False
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for o in modelo.objects:o.select_set(True)
bpy.context.view_layer.objects.active=modelo.objects[0]
print('INFOCASA total',sum(len(o.data.loop_triangles) for o in modelo.objects))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(destino/'Farol.blend'),relative_remap=False,compress=True)
bpy.ops.export_scene.gltf(filepath=str(destino/'Farol.glb'),use_selection=True,export_format='GLB',
        export_yup=True,export_animations=False,export_normals=True,export_texcoords=True,
        export_cameras=False,export_lights=False)
# A prévia usa somente as peças reimportadas do GLB, com o estúdio em volta.
for o in list(modelo.objects):bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(destino/'Farol.glb'))
def render(nome):
    c.render.filepath=str(prev/(nome+'.png'))
    bpy.ops.render.render(write_still=True)
render('Farol')
enquadrar(-.26,.26,.306,.121,768,714)
render('Lanterna')
enquadrar(.04,.19,.172,.585,640,480)
render('Jogo')

