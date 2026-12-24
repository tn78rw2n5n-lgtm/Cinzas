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
valores=dict(athletic=.43,underweight=.07,overweight=0,hands=-.07,
             brows_angle=.40,brows_depth=.38,brows_height=-.41,
             eyes_angle=.24,eyes_depth=.22,eyes_distance=.08,eyes_height=-.03,eyes_size=-.04,
             ears_length=-.25,ears_pointing=-.18,ears_width=-.17,
             cheekbone_height=.49,cheekbone_size=.13,cheeks_size=-.61,
             nosebridge_depth=.15,nosebridge_width=.04,nose_depth=.07,nose_width=.13,
             lips_size=.59,mouth_height=.01,mouth_width=.20,mouthcorners_height=-.14,
             jaw_height=.39,jaw_width=-.24,chin_depth=.49,chin_height=.20,chin_width=-.12,doublechin=-.51)
ajustes={'arms2':{'fit_01':.20},'head2':{'fit_01':.20},'pants':{'fit_01':.10,'fit_03':.30},'shoe':{'fit_01':.2}}
pecas={'head2':('hmn_body_01m_01_01','hmn_face_01m_01_01'),
       'arms2':('hmn_body_01m_01_01',),'pants':('csl_pants_00m_01_01',),
       'tshirt':('csl_tshirt_00m_01_01',),'shoe':('csl_shoe_01_00_01',),
       'haircut':('hair_01',),'hairfacial':('hair_01',)}
materiais={}
def material(nome):
    if nome in materiais:return materiais[nome]
    mat=bpy.data.materials.new('Marley_'+nome)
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
        img=bpy.data.images.load(str(mapas/('npc_'+nome+'_'+tag+'.png')))
        if tag!='BaseColor':img.colorspace_settings.name='Non-Color'
        img.pack()
        node.image=img
        return node
    cor=textura('BaseColor',550)
    link(cor.outputs['Color'],p.inputs['Base Color'])
    if 'hair' in nome:
        p.inputs['Specular IOR Level'].default_value=.045
        corte=novo('ShaderNodeMath',-490,360)
        corte.operation='GREATER_THAN'
        corte.inputs[1].default_value=.5
        link(cor.outputs['Alpha'],corte.inputs[0])
        link(corte.outputs[0],p.inputs['Alpha'])
        mat.surface_render_method='DITHERED'
    normal=novo('ShaderNodeNormalMap',-465,-350)
    if "hair" in nome:normal.inputs["Strength"].default_value=.65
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
        rig.name='Marley'
        rig.data.name='Marley · NPC humanoide'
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
            o.data.materials[i]=material(mtl)
        o.data.name=o.name
        o['triangulos_fonte']=custo
        o['origem']=path.name
        partes[parte]=o
        print('MALHA',o.name,custo)
    for o in novos-manter:
        bpy.data.objects.remove(o,do_unlink=True)

importar('csl_00_character_01m',0)
importar('haircut_a_01',1)
importar('hairfacial_b_01',2)
def ilhas(malha):
    adj={v.index:set() for v in malha.vertices}
    for e in malha.edges:
        a,b=e.vertices
        adj[a].add(b)
        adj[b].add(a)
    while adj:
        fila=[next(iter(adj))]
        vistos=set()
        while fila:
            i=fila.pop()
            if i not in vistos:
                vistos.add(i)
                fila.extend(adj.pop(i))
        yield sorted(vistos)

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

def personalizar():
    # Cada mecha preserva os próprios UVs, vértices e a ligação com Head.
    cabelo=partes['haircut']
    franja=cabelo.shape_key_add(name='Marley_Franja',from_mix=False)
    for ilha in ilhas(cabelo.data):
        coords=[cabelo.data.vertices[i].co for i in ilha]
        altura=min(p.y for p in coords)
        frente=max(p.z for p in coords)
        raiz=sum(p.x for p in coords)/len(coords)
        mecha=altura>179 and frente>6 and len(ilha)<35 and abs(raiz)<6.25
        for i in ilha:
            x,y,z=cabelo.data.vertices[i].co
            topo=min(1,max(0,(y-180)/7.5))
            u=min(1,max(0,(z-5)/3.4))
            t=min(1,max(0,(187-y)/6))
            altura_extra=topo*(.78+.22*math.sin(x*1.1+z*.31))
            nx=x+.38*topo*math.sin(z*.84)
            ny=y+altura_extra
            nz=z+.29*topo
            if mecha:
                t*=min(1,max(0,(z-.5)/5))
                a=math.sin(ilha[0]*3.1)
                nx+=t*.65*math.sin(raiz+1)+1.32*math.sin(t*4.1)+(x-raiz)*t*.25
                ny-=t*(3.65+.86*a+.62*math.sin(x*1.3))
                nz+=t*(1.39+.37*a)+.48*math.sin(t*math.pi)
            elif altura>179:
                ny-=u*t*(2.02+.71*math.sin(x*1.6))
                nz+=1.02*u*t
            if mecha and nx>3.5:
                # Acompanha a curvatura da testa na passagem para a têmpora.
                excedente=max(0,.766*nx+.643*nz-9.32)
                nx-=.82*excedente
                nz-=.64*excedente
            franja.data[i].co=(nx,ny,nz)
    franja.value=1.0
    # Controle editável para o contorno do maxilar e a passagem para o pescoço.
    cabeca=partes['head2']
    bpy.context.view_layer.update()
    vista=cabeca.evaluated_get(bpy.context.evaluated_depsgraph_get())
    posicoes=[v.co.copy() for v in vista.data.vertices]
    contorno=cabeca.shape_key_add(name='Marley_Contorno',from_mix=False)
    for i,(x,y,z) in enumerate(posicoes):
        lateral=min(1,max(0,(abs(x)-2.4)/3.8))
        intensidade=np.interp(y,[157,159,163,166,168,171,174,176],[0,.035,.070,.112,.089,.028,.016,0])
        contorno.data[i].co.x-=x*lateral*intensidade
        contorno.data[i].co.y-=.30*lateral*math.exp(-((y-165.6)/1.5)**2-((z-2.5)/3.4)**2)
    contorno.value=1.0
    alinhar_normais(cabeca)
    # Deslocar as placas do lábio superior para preencher o mento.
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    pele=BVHTree.FromObject(partes['head2'],dg)
    barba=partes['hairfacial']
    fios=barba.data.materials[0].copy()
    fios.name='Marley_FiosCurtos'
    barba.data.materials[0]=fios
    nos=fios.node_tree.nodes
    next(n for n in nos if n.type=='MATH').inputs[1].default_value=.76
    mapa=next(n for n in nos if n.type=='TEX_IMAGE' and 'BaseColor' in n.image.name)
    mapa.image=bpy.data.images.load(str(mapas/'npc_barba_BaseColor.png'))
    mapa.image.pack()
    bsdf=nos.get('Principled BSDF')
    bsdf.inputs['Specular IOR Level'].default_value=.13
    aval=barba.evaluated_get(dg)
    original=[v.co.copy() for v in aval.data.vertices]
    corte=barba.shape_key_add(name='Marley_Aparado',from_mix=False)
    for ilha in ilhas(barba.data):
        superior=max(barba.data.vertices[i].co.y for i in ilha)>166.9
        for i in ilha:
            x,y,z=barba.data.vertices[i].co
            if superior:
                xx=x*.68
                yy=164.80+.455*(y-168.84)-.04*(x/3.8)**2
                extra=.247+.026*math.sin(i*1.5)+.095*min(1,abs(x)/2)
            else:
                xx=x*.724
                yy=162.10+(y-159.6)*.414-.55*(x/4)**2+.15*max(163-y,0)*(x/4)**2
                extra=.385+.051*math.sin(i*.72)
                if min(barba.data.vertices[j].co.y for j in ilha)>162:
                    yy-=.70
                    xx*=.87
                # Duas placas menores suavizam a junção das mechas externas.
                if i in {69,70,71,72,73,74,75,76}:
                    xx=math.copysign(1.60 if i in {71,72,73,76} else 2.36,xx)
                    yy=164.13 if i in {69,72,75,76} else 163.12
                    extra=.32
            pos=pele.ray_cast((xx,yy,22),(0,0,-1))[0]
            alvo=Vector((xx,yy,pos.z+extra))
            corte.data[i].co+=alvo-original[i]
    corte.value=1.0
personalizar()

def limites():
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    pontos=[]
    for o in partes.values():
        aval=o.evaluated_get(dg)
        pontos.extend((aval.matrix_world@v.co).z for v in aval.data.vertices)
    return min(pontos),max(pontos)

piso,topo=limites()
fator=1.90/(topo-piso)
rig.scale*=fator
rig.location.z=-piso*fator
piso,topo=limites()
assert abs(topo-1.90)<.00001 and abs(piso)<.00001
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
assert 3500<=total<=4000
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        vista=area.spaces.active
        vista.shading.type='MATERIAL'
        vista.region_3d.view_rotation=(.70710678,.70710678,0,0)
        vista.region_3d.view_perspective='ORTHO'
        vista.region_3d.view_location=(0,0,1.67)
        vista.region_3d.view_distance=1.46
        vista.overlay.show_overlays=False
        vista.shading.studio_light='studio.exr'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(destino/'Marley.blend'),compress=True,relative_remap=True)
if 'glb' in argv:
    bpy.ops.export_scene.gltf(filepath=str(destino/'Marley.glb'),export_format='GLB',
        use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
        export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
        export_all_influences=True,export_yup=True)
