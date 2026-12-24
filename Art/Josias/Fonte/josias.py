"""Josias, Blender 4.5.7 LTS.

Execução em segundo plano na raiz de Cinzas, com os mapas já gerados:
.tools/blender-4.5.7-linux-x64/blender -b --factory-startup --python-exit-code 1 -P Art/Josias/Fonte/josias.py -- /tmp/estudo-josias glb
Para reconstruir os mapas também, use o script reconstruir.sh.
"""
from pathlib import Path
import bpy, math, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
sys.dont_write_bytecode=True
argv=sys.argv[sys.argv.index('--')+1:]
fonte=Path(__file__).resolve().parent
sys.path.insert(0,str(fonte))
saida=Path(argv[0]).resolve()
saida.mkdir(parents=True,exist_ok=True)
mapas=saida/'Fonte'/'Mapas'
if 'superficies' not in argv and not mapas.is_dir():
    import shutil
    shutil.copytree(fonte/'Mapas',mapas)
arte=fonte.parents[1]
bpy.ops.wm.open_mainfile(filepath=str(arte/'Amaric'/'Amaric.blend'))
cena=bpy.context.scene
rig=next(o for o in cena.objects if o.type=='ARMATURE')
rig.name='Josias'
rig.data.name='Josias · Esqueleto'
partes={k:next(o for o in cena.objects if k in o.name) for k in ('head2','arms2','tshirt','pants','shoe')}
valores=dict(athletic=.015,underweight=.68,overweight=0.,hands=.05,belly=.11,chest=-.18,
    brows_angle=-.24,brows_depth=.19,brows_height=-.04,
    eyes_angle=-.23,eyes_depth=-.18,eyes_distance=.035,eyes_size=-.07,eyescorners_depth=.10,
    ears_length=.56,ears_width=.20,ears_pointing=-.24,cheekbone_height=.16,
    cheekbone_size=.35,cheeks_size=-.38,nosebridge_depth=.40,nosebridge_width=-.05,
    nose_depth=.37,nose_height=-.14,nose_width=.11,nose_angle=.31,
    lips_size=-.25,mouth_height=.02,mouth_width=.21,mouthcorners_height=-.10,
    jaw_height=.07,jaw_width=-.14,chin_depth=.28,chin_height=.11,chin_width=-.04,doublechin=.055)
for parte,o in partes.items():
    for k in list(o.data.shape_keys.key_blocks)[1:]:
        if k.name.startswith("Amaric"):
            o.shape_key_remove(k)
        else:
            k.value=valores.get(k.name,0.)
    o.data.update()
bpy.context.view_layer.update()
def aval(obj):
    return obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
def faixa(x,a,b):
    t=min(1.,max(0.,(x-a)/(b-a)))
    return t*t*(3-2*t)
def g(x,a,w):
    return math.exp(-((x-a)/w)**2)
def forma_cabeca():
    o=partes['head2']
    pts=[v.co.copy() for v in aval(o).vertices]
    k=o.shape_key_add(name='Josias_Feicoes',from_mix=False)
    for i,(x,y,z) in enumerate(pts):
        if y<159: continue
        a=abs(x)
        def volume(x0,y0,w,h):
            return g(a,x0,w)*g(y,y0,h)
        face=faixa(z,1.3,6.)
        # Pálpebra superior caída, têmporas fundas e maçãs altas.
        orb=volume(3.58,174.12,2.15,.99)
        dx=-.26*volume(6.0,169.8,2.5,1.73)-.22*volume(6.9,175.9,1.9,1.63)
        dy=-.045*volume(3.8,174.47,2.13,.57)-.09*volume(5.12,173.84,1.1,1.)+.13*volume(4.3,171.6,2.08,.97)
        dz=-.10*orb+.13*volume(3.84,172.65,2.02,.62)+.17*volume(4.74,171.36,2.21,1.04)
        dz-=.25*volume(4.65,169.01,1.6,1.53)+.15*volume(2.6,168.89,.7,1.26)
        # Ponta do nariz, arco da boca e queixo sob a barba.
        dy-=.15*volume(.4,170.39,1.1,.81)
        dz-=.48*volume(.27,170.08,1.42,1.6)
        dz+=.115*volume(.43,171.53,.94,1.44)+.17*volume(0.,164.49,2.16,1.37)
        dx+=.14*volume(4.54,165.78,1.55,1.30)
        dy+=.067*volume(2.45,167.03,1.36,.78)
        k.data[i].co+=face*Vector((math.copysign(1,x)*dx*faixa(a,0,.65),dy,dz))
    k.value=1
    o.data.update()
    bpy.context.view_layer.update()
forma_cabeca()
def superficies():
    for parte,mtl in [('head2',1),('pescoco',0),('tshirt',0),('pants',0),('arms2',0),('shoe',0)]:
        m=aval(partes['head2' if parte=='pescoco' else parte])
        m.calc_loop_triangles()
        uv=m.uv_layers[0]
        dados=np.array([[(*m.vertices[m.loops[l].vertex_index].co,*uv.data[l].uv) for l in t.loops]
                        for t in m.loop_triangles if t.material_index==mtl])
        np.save(saida/(parte+'.npy'),dados)
        print(parte,dados.min((0,1)).round(2),dados.max((0,1)).round(2))
    if 'inspecao' in argv:
        for nome in ('tshirt','head2'):
            m=aval(partes[nome])
            uvs=m.uv_layers[0].data
            pontos={}
            for l in m.loops:
                p=m.vertices[l.vertex_index].co
                if p.x<-.02:continue
                if nome=='tshirt' and (p.y<149 or p.x>13):continue
                if nome=='head2' and p.y<147:continue
                chave=tuple(round(x,2) for x in p)
                if chave not in pontos:pontos[chave]=(l.vertex_index,*uvs[l.index].uv)
            for (x,y,z),(i,u,v) in sorted(pontos.items(),key=lambda t:-t[0][1]):
                print('%s %4d %5.2f %6.2f %6.2f   %5.1f %5.1f'%(nome,i,x,y,z,abs(u-.5)*1024,(1-v)*512))
if 'superficies' in argv:
    superficies()
    sys.exit(0)

def carregar(nome,cor='sRGB'):
    arq=mapas/nome
    im=bpy.data.images.load(str(arq))
    im.colorspace_settings.name=cor
    im.pack()
    im.filepath_raw='//Fonte/Mapas/'+nome
    return im

for mat in list(bpy.data.materials):
    if not mat.name.startswith('Amaric_'):continue
    mat.name=mat.name.replace('Amaric_','Josias_')
    for no in mat.node_tree.nodes:
        if no.type=='TEX_IMAGE':
            im=no.image
            nome=im.name
            im.name='orig_'+nome
            no.image=carregar(nome,im.colorspace_settings.name)
        elif no.type=='BSDF_PRINCIPLED':
            no.inputs['Specular IOR Level'].default_value=.21
        elif no.type=='NORMAL_MAP' and 'face' in mat.name:
            no.inputs['Strength'].default_value=.51

def tecido(nome,recorte=False):
    mat=bpy.data.materials.new(nome)
    mat.use_nodes=True
    ns=mat.node_tree.nodes
    conectar=mat.node_tree.links.new
    principal=ns.get('Principled BSDF')
    principal.inputs['Roughness'].default_value=.86
    principal.inputs['Specular IOR Level'].default_value=.19
    textura=ns.new('ShaderNodeTexImage')
    textura.location=(-620,180)
    textura.image=carregar(nome+'.png')
    conectar(textura.outputs[0],principal.inputs['Base Color'])
    if recorte:
        teste=ns.new('ShaderNodeMath')
        teste.operation='GREATER_THAN'
        teste.location=(-270,-145)
        teste.inputs[1].default_value=.5
        conectar(textura.outputs['Alpha'],teste.inputs[0])
        conectar(teste.outputs[0],principal.inputs['Alpha'])
    return mat

def bvh(parte,filtrar=False):
    m=aval(partes[parte])
    coords=[v.co.copy() for v in m.vertices]
    polys=[list(p.vertices) for p in m.polygons if not filtrar or all(abs(coords[i].x)<8.66 for i in p.vertices)]
    return BVHTree.FromPolygons(coords,polys),coords,polys

def postura(pos):
    x,y,z=pos
    a=abs(x)
    elev=faixa(y,131,169)
    ombro=faixa(a,10,25)*faixa(y,112,135)
    # Arco torácico, ombros projetados e inclinação suave da cabeça.
    dx=x*(1.-.057*faixa(y,98,135)*faixa(y,167,157))
    dy=y-1.06*faixa(y,136,159)-.071*z*faixa(y,143,163)-.059*max(a-15,0)*faixa(y,111,130)
    dz=z-1.86*g(y,131,18)+5.55*elev+.067*(y-166)*faixa(y,155,170)+2.55*ombro
    return Vector((dx,dy,dz))

# Abrir levemente a garganta da camisa, mantendo a pele por baixo.
camisa=partes['tshirt']
pts=[v.co.copy() for v in aval(camisa).vertices]
decote=camisa.shape_key_add(name='Josias_Decote',from_mix=False)
for i,(x,y,z) in enumerate(pts):
    if abs(x)<.05 and abs(y-152.46)<.08 and z>3.5:
        decote.data[i].co+=Vector((0,-1.79,1.88))
decote.value=1
camisa.data.update()
bpy.context.view_layer.update()
tronco,ct,ft=bvh('tshirt')
cranio,_,_=bvh('head2',True)

def apoio(p):
    from mathutils.interpolate import poly_3d_calc
    ponto,normal,id,dist=tronco.find_nearest(p)
    indices=ft[id]
    valores=poly_3d_calc([ct[j] for j in indices],ponto)
    pesos={}
    for j,w in zip(indices,valores):
        for g in camisa.data.vertices[j].groups:
            n=camisa.vertex_groups[g.group].name
            pesos[n]=pesos.get(n,0)+max(w,0)*g.weight
    pesos=sorted(pesos.items(),key=lambda f:-f[1])[:4]
    total=sum(w for n,w in pesos)
    return {n:w/total for n,w in pesos if w>0}

class Aplicacao:
    def __init__(self):
        self.v,self.f,self.uv,self.pesos=[],[],[],[]
    def ponto(self,p,u,v,cabeca=False):
        p=Vector(p)
        self.v.append(postura(p))
        self.uv.append((u,v))
        self.pesos.append({'Head':1.0} if cabeca else apoio(p))
        return len(self.v)-1
    def face(self,ids,fora):
        a,b,c=[self.v[i] for i in ids[:3]]
        if (b-a).cross(c-a).dot(Vector(fora))<0:ids=list(reversed(ids))
        self.f.append(ids)
    def criar(self,nome,mat,suave):
        m=bpy.data.meshes.new(nome)
        m.from_pydata(self.v,[],self.f)
        m.update()
        o=bpy.data.objects.new(nome,m)
        camisa.users_collection[0].objects.link(o)
        o.parent=rig
        for layer in camisa.data.uv_layers:
            uv=m.uv_layers.new(name=layer.name)
            for i,l in enumerate(m.loops):uv.data[i].uv=self.uv[l.vertex_index]
        m.uv_layers.active_index=0
        m.uv_layers[0].active_render=True
        for p in m.polygons:p.use_smooth=suave
        for i,pesos in enumerate(self.pesos):
            for nome_osso,peso in pesos.items():
                g=o.vertex_groups.get(nome_osso) or o.vertex_groups.new(name=nome_osso)
                g.add([i],peso,'REPLACE')
        m.materials.append(mat)
        o.modifiers.new('Esqueleto','ARMATURE').object=rig
        partes[nome]=o
        return o

def frente(x,y):
    p,n,i,d=tronco.ray_cast(Vector((x,y,45)),Vector((0,0,-1)))
    if p is None:raise ValueError((x,y))
    return p,n if n.z>0 else -n

def gola_e_botoes():
    pecas=Aplicacao()
    # Base do pé de gola, dobra e ponta externa em cada seção.
    secoes=[
        [(0,158.3,-8.7),(0,161.03,-8.05),(0,157.55,-10.17)],
        [(3.94,158.13,-7.84),(3.72,160.93,-7.42),(4.42,157.55,-9.37)],
        [(6.59,158.34,-6.18),(6.23,160.54,-5.65),(7.72,157.66,-7.31)],
        [(7.65,157.85,-3.15),(7.05,159.85,-2.63),(9.42,157.18,-3.36)],
        [(6.4,155.28,.23),(6.39,157.98,.45),(9.96,154.96,1.89)],
        [(5.2,153.62,2.59),(5.28,156.,2.71),(9.79,152.17,5.07)],
        [(3.3,152.9,3.63),(3.89,154.08,4.14),(8.82,149.55,7.94)],
        [(2.75,152.26,4.27),(3.17,153.34,4.76),(7.26,147.62,9.03)],
        [(1.65,151.62,4.93),(2.04,152.34,5.45),(5.86,146.25,9.67)],
        [(.08,150.58,6.06),(.72,151.06,6.23),(1.15,150.39,7.49)]]
    for s in [-1,1]:
        for j,fila in enumerate(secoes):
            ids=[]
            for k,(x,y,z) in enumerate(fila):
                if k==2 and j>=5:
                    z=max(z,frente(s*x,y)[0][2]+.65)
                ids.append(pecas.ponto((s*x,y,z),.021+.952*j/(len(secoes)-1),(.334,.381,.994)[k]))
            if j:
                for k in (0,1):
                    pecas.face([ant[k],ids[k],ids[k+1],ant[k+1]],(s*math.sin(.35*j),.72*k,-math.cos(.35*j)))
            ant=ids
    for x,y in [(0,i) for i in (148,140.2,132.4,124.6,116.8,109,101.2)]+[(s*9.25,141.1) for s in (-1,1)]:
        p,n=frente(x,y)
        L=Vector((0,1,0)).cross(n).normalized()
        V=n.cross(L)
        centro=pecas.ponto(p+.24*n,.5,.167)
        borda=[]
        for i in range(8):
            t=2*math.pi*i/8
            c,b=math.cos(t),math.sin(t)
            borda.append(pecas.ponto(p+.113*n+.545*(c*L+b*V),.5+.143*c,.167+.143*b))
        for i in range(8):pecas.face([centro,borda[i-1],borda[i]],n)
    pecas.criar('Josias_Gola_Botoes',tecido('Josias_Gola'),False)
gola_e_botoes()

def prateado():
    raiz=Vector((0,174.16,-1.21))
    mechas=Aplicacao()
    def calota(lon,theta,altura):
        t,q=map(math.radians,(lon,theta))
        d=Vector((8.57*math.sin(t),13.1*math.cos(t)*math.sin(q),10.46*math.cos(t)*math.cos(q))).normalized()
        p,n,i,dist=cranio.ray_cast(raiz+d*23,-d)
        if p is None: raise ValueError((lon,theta))
        return p+d*altura
    def fileira(lado,inicio,fim,tam,altura,curva,passos,ui,uf):
        for j in range(passos+1):
            f=j/passos
            h=math.sin(f*math.pi)
            q=inicio+(fim-inicio)*f
            centro=lado+curva*h
            ids=[]
            for k in [0,1]:
                t=centro+(k-.5)*tam*(1-.56*f**3)
                p=calota(t,q+(k-.5)*6,-.031+h*altura)
                ids.append(mechas.ponto(p,ui if k==0 else uf,.01+.98*f,True))
            if j:mechas.face([ant[0],ids[0],ids[1],ant[1]],p-raiz)
            ant=ids
    # Mechas acompanhando o couro cabeludo, têmporas rarefeitas e penteado para trás.
    colunas=[-78,-66,-55,-44,-33,-22,-11,0,11,22,33,44,55,66,78]
    linha=[20,8,24,49,59,50,44,42,42,49,58,46,25,8,20]
    margem=[165,194,202,206,205,203,204,203,204,203,205,206,202,194,166]
    grade=[]
    for j,f in enumerate([0,.111,.235,.368,.497,.625,.758,.89,1]):
        fila=[]
        for i,t in enumerate(colunas):
            q=linha[i]+(margem[i]-linha[i])*f
            vol=-.015+math.sin(f*math.pi)*(.395+.055*math.sin(i*2.4)+.218*g(t,0,27))
            vol+=g(f,.69,.205)*(.113+.201*g(t,0,49))-.158*g(abs(t),77,10)
            p=calota(t+5.8*math.sin(f*math.pi)*g(t,0,47),q,vol)
            fila.append(mechas.ponto(p,.001+.623*i/14,.008+.988*f,True))
            if j and i:
                mechas.face([grade[-1][i-1],grade[-1][i],fila[-1],fila[-2]],p-raiz)
        grade.append(fila)
    for j,(ang,inicio,extensao,largura,alto,arco) in enumerate([
            (-63,15,115,14,.61,-2),(-48,42,126,17,.72,-2),(-29,54,131,17,.87,5),
            (-14,42,134,20,1.13,13),(-2,39,121,18,1.37,14),(11,41,128,18,1.2,12),
            (26,52,139,19,1.05,8),(44,48,135,17,.81,5),(63,16,126,15,.68,2)]):
        u=.626+(j%3)*.125
        fileira(ang,inicio,extensao,largura*1.34,alto*.73,arco,5,u,u+.123)
    for s in [-1,1]:
        fileira(58*s,16,77,11,.49,5*s,5,.751,.874)
    mechas.criar('Josias_Grisalho',tecido('Josias_Cabelo',True),True)
prateado()

for nome,o in partes.items():
    if not o.data.shape_keys:continue
    pos=[v.co.copy() for v in aval(o).vertices]
    k=o.shape_key_add(name='Josias_Postura',from_mix=False)
    for i,p in enumerate(pos): k.data[i].co+=postura(p)-p
    k.value=1.
    o.data.update()

def suavizar_contorno(obj):
    m=obj.data
    grupos={}
    for i,l in enumerate(m.loops):
        p=m.vertices[l.vertex_index].co
        if p.y>158:
            grupos.setdefault(tuple(round(x,3) for x in p),[]).append(i)
    for _ in range(3):
        bpy.context.view_layer.update()
        atuais=[n.vector.copy() for n in aval(obj).corner_normals]
        base=[n.vector.copy() for n in m.corner_normals]
        for ids in grupos.values():
            if len(ids)<2:continue
            media=sum((atuais[i] for i in ids),Vector()).normalized()
            for i in ids:base[i]=(base[i]+media-atuais[i]).normalized()
        m.normals_split_custom_set(base)
        m.update()
suavizar_contorno(partes['head2'])
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
desloc={b.name:postura(b.head)-b.head for b in rig.data.edit_bones}
for b in rig.data.edit_bones:b.translate(desloc[b.name])
bpy.ops.object.mode_set(mode='OBJECT')
def limites():
    bpy.context.view_layer.update()
    alturas=[(o.matrix_world@v.co).z for o in partes.values() for v in aval(o).vertices]
    return min(alturas),max(alturas)
piso,topo=limites()
escala=1.7/(topo-piso)
rig.scale*=escala
rig.location.z-=piso*escala
piso,topo=limites()
total=0
for o in partes.values():
    o.data.calc_loop_triangles()
    total+=len(o.data.loop_triangles)
    assert all(v.groups for v in o.data.vertices)
    o.select_set(True)
print('MEDIDAS',round(piso,6),round(topo,6),total,len(rig.data.bones))
assert abs(topo-1.70)<.00001 and abs(piso)<.00001
assert 2500<=total<=4000
cam=cena.camera
cam.name=cam.data.name='Josias · corpo inteiro'
cam.location=(0,-4,.92)
cam.rotation_euler=(Vector((0,0,.85))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=1.86
cena.render.filepath='//Previa/Josias.png'
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        vista=area.spaces.active
        vista.region_3d.view_location=(0,0,.85)
        vista.region_3d.view_distance=2.46
        vista.region_3d.view_perspective='ORTHO'
        vista.shading.type='RENDERED'
        vista.shading.use_scene_lights_render=True
        vista.shading.use_scene_world_render=True
        vista.overlay.show_overlays=False
        vista.show_gizmo=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(saida/'Josias.blend'),compress=True,relative_remap=False)
if 'glb' in argv:
    bpy.ops.export_scene.gltf(filepath=str(saida/'Josias.glb'),export_format='GLB',
        use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
        export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
        export_all_influences=True,export_yup=True)

