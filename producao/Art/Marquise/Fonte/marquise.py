"""Blender 4.5. Recupera os controles nativos do FBX 7.1 e personaliza o NPC."""
import bpy, sys, math
import numpy as np
from pathlib import Path
from io_scene_fbx import parse_fbx
from mathutils import Vector

argv=sys.argv[sys.argv.index('--')+1:]
fonte,mapas,destino=[Path(a).resolve() for a in argv[:3]]
destino.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
cena=bpy.context.scene
cena.unit_settings.system='METRIC'
valores=dict(athletic=.0,underweight=0.,overweight=.31,hands=-.33,belly=.13,chest=.06,
             brows_angle=-.12,brows_depth=-.59,brows_height=.29,
             eyes_angle=.08,eyes_depth=.49,eyes_distance=.02,eyes_height=-.19,eyes_size=.39,
             eyescorners_depth=.19,ears_length=-.05,ears_pointing=-.03,ears_width=-.23,
             cheekbone_height=.07,cheekbone_size=.32,cheeks_size=.29,
             nosebridge_depth=-.37,nosebridge_width=-.26,nose_depth=-.64,nose_width=-.18,nose_angle=-.32,
             lips_size=.69,mouth_height=.22,mouth_width=.28,mouthcorners_height=.38,
             jaw_height=-.24,jaw_width=-.33,chin_depth=.23,chin_height=-.28,chin_width=-.33,doublechin=.08)
ajustes={'arms2':{'fit_01':.09},'head2':{'fit_01':.12},'pants':{'fit_01':.18,'fit_03':.18},'shoe':{'fit_01':.25}}
pecas={'head2':('hmn_body_01m_01_01','hmn_face_01m_01_01'),
       'arms2':('hmn_body_01m_01_01',),'pants':('csl_pants_00m_01_01',),
       'tshirt':('csl_tshirt_00m_01_01',),'shoe':('csl_shoe_01_00_01',)}
materiais={}
def material(nome):
    if nome in materiais:return materiais[nome]
    mat=bpy.data.materials.new('Marquise_'+nome)
    mat.use_nodes=True
    nos=mat.node_tree.nodes
    link=mat.node_tree.links.new
    p=nos.get('Principled BSDF')
    def novo(tipo,x,y):
        o=nos.new(tipo)
        o.location=(x,y)
        return o
    def textura(tag,y):
        node=novo('ShaderNodeTexImage',-870,y)
        arquivo='Marquise_Rosto.png' if 'face' in nome and tag=='BaseColor' else 'npc_'+nome+'_'+tag+'.png'
        img=bpy.data.images.load(str(mapas/arquivo))
        if tag!='BaseColor':img.colorspace_settings.name='Non-Color'
        img.pack()
        node.image=img
        return node
    cor=textura('BaseColor',550)
    link(cor.outputs['Color'],p.inputs['Base Color'])
    normal=novo('ShaderNodeNormalMap',-465,-350)
    if "hmn" in nome:p.inputs["Specular IOR Level"].default_value=.235
    if "face" in nome:normal.inputs["Strength"].default_value=.52
    link(textura('Normal',-340).outputs[0],normal.inputs['Color'])
    link(normal.outputs[0],p.inputs['Normal'])
    rgb=novo('ShaderNodeSeparateColor',-470,50)
    link(textura('ORM',80).outputs[0],rgb.inputs[0])
    link(rgb.outputs[1],p.inputs['Roughness'])
    link(rgb.outputs[2],p.inputs['Metallic'])
    grupo=bpy.data.node_groups.get('glTF Material Output')
    if grupo is None:
        grupo=bpy.data.node_groups.new('glTF Material Output','ShaderNodeTree')
        grupo.interface.new_socket(name='Occlusion',in_out='INPUT',socket_type='NodeSocketFloat')
        grupo.nodes.new('NodeGroupInput')
    ao=novo('ShaderNodeGroup',-170,-470)
    ao.node_tree=grupo
    link(rgb.outputs[0],ao.inputs['Occlusion'])
    materiais[nome]=mat
    return mat

def recuperar(arquivo):
    raiz,_=parse_fbx.parse(str(arquivo))
    dados={d.id:d.elems for d in raiz.elems}
    obj={n.props[0]:n for n in dados[b'Objects']}
    ligacoes={n.props[1]:n.props[2] for n in dados[b'Connections'] if n.props[0]==b'OO'}
    for g in obj.values():
        if g.id==b'Geometry' and g.props[2]==b'Mesh':
            nome=obj[ligacoes[g.props[0]]].props[1].split(b'\x00')[0].decode()
            yield nome,g

def formas(o,geo,parte):
    base=np.array(next(e.props[0] for e in geo.elems if e.id==b'Vertices'),dtype='f').reshape(-1,3)
    assert np.max(np.abs(base-np.array([v.co[:] for v in o.data.vertices])))<1e-5
    o.shape_key_add(name='Basis',from_mix=False)
    for e in geo.elems:
        if e.id!=b'Shape':continue
        nome=e.props[0].decode()
        tabela={a.id:a.props[0] for a in e.elems}
        delta=np.array(tabela[b'Vertices'],dtype='f').reshape(-1,3)
        verts=base.copy()
        verts[np.array(tabela[b'Indexes'],dtype='i')]+=delta
        k=o.shape_key_add(name=nome,from_mix=False)
        k.data.foreach_set('co',verts.ravel())
        k.slider_min=-1
        k.value=ajustes.get(parte,{}).get(nome,valores.get(nome,0))
    o.data.update()

partes={}
rig=None
def importar(nome,lod):
    global rig
    path=fonte/'Mesh'/('npc_'+nome+'.fbx')
    antes=set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(path),use_anim=False,use_custom_props=False,use_image_search=False)
    novos=set(bpy.data.objects)-antes
    esqueleto=next(o for o in novos if o.type=='ARMATURE')
    if rig is None:
        rig=esqueleto
        rig.name='Marquise'
        rig.data.name='Marquise · NPC humanoide'
        rig.show_in_front=False
    bpy.context.view_layer.update()
    geos=dict(recuperar(path))
    manter={rig}
    for o in novos:
        if o.type!='MESH' or not o.name.endswith('_lod'+str(lod)):continue
        geo=geos[o.name]
        parte=next(k for k in pecas if k in o.name)
        manter.add(o)
        world=o.matrix_world.copy()
        o.parent=rig
        o.matrix_world=world
        for mod in o.modifiers:
            if mod.type=='ARMATURE': mod.object=rig
        assert all(vg.name in rig.data.bones for vg in o.vertex_groups)
        o.data.calc_loop_triangles()
        custo=len(o.data.loop_triangles)
        formas(o,geo,parte)
        for i,mtl in enumerate(pecas[parte]):
            if 'superficies' not in argv:o.data.materials[i]=material(mtl)
        o.data.name=o.name
        o['triangulos_fonte']=custo
        o['origem']=path.name
        partes[parte]=o
        print('MALHA',o.name,custo)
    for o in novos-manter:
        bpy.data.objects.remove(o,do_unlink=True)

importar('csl_00_character_01m',0)
def alinhar_normais(obj):
    # Os FBX usam vértices distintos nas costuras. A deformação desloca as
    # normais de cada face. Reunimos apenas as que coincidiam no original.
    malha=obj.data
    grupos={}
    for i,l in enumerate(malha.loops):
        p=malha.vertices[l.vertex_index].co
        n=malha.corner_normals[i].vector
        if p.y>158:
            chave=tuple(round(v,3) for v in p)+tuple(round(v,2) for v in n)
            grupos.setdefault(chave,[]).append(i)
    for _ in range(3):
        bpy.context.view_layer.update()
        aval=obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        atuais=[n.vector.copy() for n in aval.corner_normals]
        base=[n.vector.copy() for n in malha.corner_normals]
        for indices in grupos.values():
            if len(indices)<2:continue
            media=sum((atuais[i] for i in indices),Vector()).normalized()
            for i in indices:
                base[i]=(base[i]+media-atuais[i]).normalized()
        malha.normals_split_custom_set(base)
        malha.update()


# Os eixos locais da malha de origem são X transversal, Y altura e Z frente, em cm.
def faixa(x,a,b):
    f=min(1,max(0,(x-a)/(b-a)))
    return f*f*(3-2*f)

def volume(u,v):
    return math.exp(-u*u-v*v)

def proporcoes(parte,p):
    x,y,z=p
    a=abs(x)
    s=-1 if x<0 else 1
    if parte=='head2':
        # Transição contínua da nuca até o queixo e o arco das maçãs.
        pesc=faixa(y,153,160)*faixa(y,166,161)
        frente=faixa(z,1,7)
        maxilar=faixa(y,161,164)*faixa(y,170,164)
        cr=faixa(y,162,171)
        x*=1-.196*pesc-.036*maxilar+.034*cr+.021*volume((y-169)/3.9,(a-5)/2.8)
        z-=.79*pesc*(z+1)/6
        z+=frente*(.32*volume((y-171)/2.2,(a-4.6)/2.2)-.24*volume((y-176)/1.6,(a-3)/2.7))
        z+=.06*volume((y-165)/2.4,a/3)*frente
        y+=.055*frente*volume((y-166.5)/1.9,(a-2.3)/.85)
        y+=.26*faixa(y,154,161)*faixa(y,172,162)
    if parte=='pants':
        pernas=faixa(y,78,96)*faixa(y,123,98)
        coxa=faixa(y,49,81)*faixa(y,97,83)
        x*=1+.176*pernas+.10*coxa-.038*faixa(y,58,22)
        z*=1+.092*coxa+.097*pernas
        z-=1.10*faixa(z,0,-12)*volume((y-92)/9,0)
        z*=1-.035*faixa(y,55,28)
        z*=1-.091*faixa(y,91,98)
        x*=1-.066*faixa(y,90,98)
    if parte=='shoe':
        x=s*((a-15)*.93+14.36)
        z=(z-1)*.923+1
    if parte=='tshirt':
        cintura=volume((y-116.5)/9.5,0)
        quadril=faixa(y,118,97)
        x*=1+.222*quadril-.015*cintura+.030*volume((y-135)/9,0)
        z*=1+.113*quadril-.113*cintura
        z-=.75*quadril*faixa(z,-1,-13)
        # Tecido solto sobre o busto e passagem suave para o abdômen.
        f=faixa(z,1,11)*faixa(a,21,14)
        z+=f*(5.30*volume((y-136.2)/8.4,(a-7.8)/11.8)+1.38*volume((y-136.8)/10,a/14))
        z+=f*1.15*volume((y-122)/9,0)
        z+=.81*faixa(z,0,-11)*faixa(y,121,143)*faixa(a,22,16)
        z-=.54*faixa(a,19,26)*faixa(z,-4,-8)
        y-=.93*faixa(y,142,149)*faixa(z,3,7.8)*faixa(a,12,6)
    if parte in ('tshirt','arms2','osso'):
        manga=faixa(a,9,28)*faixa(y,125,139) if parte=='tshirt' else faixa(a,9,26)
        x-=s*(2.40*manga+.017*max(a-30,0))
        t=faixa(a,22,36)*faixa(a,60,46)
        z0=-1.7+max(0,a-46)*1.03
        z=z0+(z-z0)*(1-.097*t)
        centro=149.5-(a-18)*.313
        y=centro+(y-centro)*(1-.084*t)
        if parte=='arms2':
            manga=faixa(a,40,31.3)
            z+=manga*(.73-.15*(z+3.5))
            y-=.12*manga*(y-centro)
    return Vector((x,y,z))

# Silhueta vestida na pose de descanso. O afinamento dos membros é radial,
# em torno do eixo de cada segmento, preservando o comprimento dos ossos.
def afinar(parte,p):
    x,y,z=p
    s=-1 if x<0 else 1
    a=abs(x)
    if parte=='head2':
        return p
    if parte=='tshirt':
        # A costura da gola conserva seu contorno junto à base do pescoço.
        gola=faixa(y,146,154)*faixa(a,15,8)
        manga=faixa(a,17.6,25.4)*faixa(y,132,140)
        cintura=volume((y-116)/11.7,0)
        torax=faixa(y,97,113)
        lateral=.066+.054*torax+.046*cintura
        recuo=(1-manga)*min(2.85,a*lateral)+manga*2.55
        a-=recuo*(1-gola)
        a*=1-.061*faixa(y,112,99)
        fundo=.093+.031*torax+.044*cintura
        f=1-fundo*(1-gola)*(1-manga)-.022*faixa(y,111,100)
        z=(z+1.1)*f-1.1
        z+=faixa(z,6,13)*faixa(a,17,12)*(.83*volume((y-143.2)/3.8,0)-.38*volume((y-135.85)/3.3,0))
        y-=faixa(a,9.5,19)*faixa(y,140,155)*(1-manga)*.86
        eixo=149.34-(abs(x)-17)*.345
        y-=manga*(.83+.164*(y-eixo))
        z-=manga*.169*(z+2.55)
        return Vector((s*a,y,z))
    if parte in ('arms2','braco'):
        q=Vector((a,y,z))
        ombro=Vector((16.98,149.34,-1.82))
        cotovelo=Vector((43.24,140.26,-.74))
        pulso=Vector((61.32,135.13,20.23))
        def projetar(o,fim):
            d=(fim-o).normalized()
            return o+d*(q-o).dot(d)
        t=faixa(a+.43*z,38.7,48.8)
        u=faixa(a+.72*z,71.8,81.5)
        eixo=projetar(ombro,cotovelo).lerp(projetar(cotovelo,pulso),t)
        radial=.133+.080*t-.072*u+.057*volume((a-45)/6.5,0)
        v=q-radial*(q-eixo)
        v-=u*.108*(eixo-pulso)
        v.x-=2.55
        v.y-=.83
        v.x*=s
        return v
    if parte in ('pants','perna'):
        junta=faixa(y,75,88)
        perna=1-junta
        coxa=faixa(y,51,74)
        canela=faixa(y,54,34)
        radial=.13+.026*coxa+.045*canela
        centro=14.35-.017*y
        # Estreita as pernas do jeans, preservando a costura central no quadril.
        a=(a-radial*(a-centro)-1.58)*perna+a*.941*junta
        lateral=faixa(a,9,21)
        a-=lateral*(1.28*volume((y-87.5)/7,0)-.42*volume((y-97)/3.7,0))
        z0=-3.9+5.02*faixa(y,30,69)
        z-=radial*perna*(z-z0)
        z*=1-junta*(.085+.067*faixa(y,90,108))
        z+=faixa(z,-6,-13)*(.64*volume((y-91)/3.7,0)-.88*volume((y-83.8)/4.5,0))
        z+=1.35*faixa(y,21,12)*faixa(z,-3,3)
        return Vector((s*a,y,z))
    if parte=='shoe':
        a=14.36+(a-14.36)*.879-1.58
        z=(z+3.9)*.951-3.9
        return Vector((s*a,y,z))
    return p


def escultura():
    # Chaves separadas, editáveis sobre os controles recuperados do pacote.
    for parte,obj in partes.items():
        bpy.context.view_layer.update()
        aval=obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        pontos=[v.co.copy() for v in aval.vertices]
        k=obj.shape_key_add(name='Marquise_'+dict(head2='Rosto',arms2='Bracos',tshirt='Blusa',pants='Quadril',shoe='Calcados')[parte],from_mix=False)
        for i,p in enumerate(pontos):
            k.data[i].co+=afinar(parte,proporcoes(parte,p))-p
        k.value=1.
        obj.data.update()
    alinhar_normais(partes['head2'])
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    for b in rig.data.edit_bones:
        if 'Left' not in b.name and 'Right' not in b.name:continue
        p=b.head.copy()
        if 'Arm' in b.name or 'Hand' in b.name:
            d=afinar('braco',proporcoes('osso',p))-p
        elif 'Leg' in b.name:
            d=afinar('perna',p+Vector((p.x*(.085 if 'Up' in b.name else .008),0,0)))-p
        elif 'Foot' in b.name or 'Toe' in b.name:
            d=afinar('shoe',proporcoes('shoe',p))-p
        else:continue
        b.translate(d)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.context.view_layer.update()

escultura()
def exportar_superficies():
    # Envia coordenadas em cm e UVs para os materiais procedurais.
    bpy.context.view_layer.update()
    for parte,mtl in [('head2',1),('tshirt',0),('shoe',0),('pants',0)]:
        m=partes[parte].evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        m.calc_loop_triangles()
        tri=[t for t in m.loop_triangles if t.material_index==mtl]
        uv=m.uv_layers[0]
        dados=np.array([[(*m.vertices[m.loops[l].vertex_index].co,*uv.data[l].uv) for l in t.loops] for t in tri])
        np.save(destino/(parte+'.npy'),dados)
        print(parte,len(tri),dados.min((0,1)).round(2),dados.max((0,1)).round(2))

if 'superficies' in argv:
    exportar_superficies()
    sys.exit(0)

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cabelo import cabelo
from rosto import modelar
cabelo(cena,partes,rig,mapas,faixa)
modelar(partes['head2'])

def limites():
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    pontos=[]
    for o in partes.values():
        aval=o.evaluated_get(dg)
        pontos.extend((aval.matrix_world@v.co).z for v in aval.data.vertices)
    return min(pontos),max(pontos)

piso,topo=limites()
fator=1.58/(topo-piso)
rig.scale*=fator
rig.location.z=-piso*fator
piso,topo=limites()
assert abs(topo-1.58)<.00001 and abs(piso)<.00001
bpy.ops.object.select_all(action='DESELECT')
total=0
for o in partes.values():
    o.data.calc_loop_triangles()
    assert len(o.data.loop_triangles)==o['triangulos_fonte']
    total+=len(o.data.loop_triangles)
    assert all(v.groups for v in o.data.vertices)
    o.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
print('MEDIDAS',round(piso,6),round(topo,6),total,len(rig.data.bones))
assert total==3998
c=bpy.context.scene
c.render.engine="CYCLES"
c.cycles.samples=10
c.cycles.use_denoising=True
c.cycles.preview_samples=12
c.cycles.use_preview_denoising=True
c.cycles.preview_denoising_start_sample=1
c.render.resolution_x=910
c.render.resolution_y=1080
c.render.resolution_percentage=100
c.render.image_settings.file_format="PNG"
c.view_settings.view_transform="AgX"
c.view_settings.look="AgX - Medium High Contrast"
c.world=bpy.data.worlds.new("Estúdio")
c.world.color=(.10,.11,.13)
colecao=bpy.data.collections.new("Estúdio · câmera e luzes")
c.collection.children.link(colecao)

def colocar(dados,posicao,foco):
    obj=bpy.data.objects.new(dados.name,dados)
    colecao.objects.link(obj)
    obj.location=posicao
    obj.rotation_euler=(Vector(foco)-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj

for nome,x,y,z,energia,tamanho in [
    ("Principal",-3,-4,4,320,3.5),("Preenchimento",2.5,-2,2,85,2.8),("Recorte",1,1.8,3.2,170,2)]:
    luz=bpy.data.lights.new(nome,'AREA')
    luz.energy=energia
    luz.size=tamanho
    colocar(luz,(x,y,z),(0,0,1.3))

dados=bpy.data.cameras.new("Marquise · frente")
dados.type='ORTHO'
dados.ortho_scale=1.74
dados.passepartout_alpha=.96
cam=c.camera=colocar(dados,(0,-4,.86),(0,0,.79))
bpy.context.view_layer.update()
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        vista=area.spaces.active
        vista.shading.type='MATERIAL'
        vista.region_3d.view_rotation=(.70710678,.70710678,0,0)
        vista.region_3d.view_perspective='ORTHO'
        vista.region_3d.view_location=(0,0,.79)
        vista.region_3d.view_distance=2.35
        vista.overlay.show_overlays=False
        vista.show_gizmo=False
        vista.camera=cam
        vista.shading.use_scene_lights=True
        vista.shading.use_scene_world=True
        vista.shading.use_scene_lights_render=True
        vista.shading.use_scene_world_render=True
bpy.context.preferences.filepaths.save_version=0
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(destino/'Marquise.blend'),compress=True,relative_remap=True)
if 'glb' in argv:
    bpy.ops.export_scene.gltf(filepath=str(destino/'Marquise.glb'),export_format='GLB',
        use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
        export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
        export_all_influences=True,export_yup=True)
