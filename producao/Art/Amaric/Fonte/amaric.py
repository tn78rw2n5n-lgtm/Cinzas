"""Blender 4.5. Recupera os controles nativos do FBX 7.1 e personaliza o NPC."""
import bpy, sys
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
valores=dict(athletic=.24,underweight=0.,overweight=.76,hands=.13,belly=.36,chest=.1,
             brows_angle=.115,brows_depth=.43,brows_height=-.32,
             eyes_angle=.29,eyes_depth=.17,eyes_distance=.07,eyes_height=-.045,eyes_size=.20,
             ears_length=.12,ears_pointing=-.18,ears_width=.05,
             cheekbone_height=.30,cheekbone_size=.26,cheeks_size=.035,
             nosebridge_depth=.075,nosebridge_width=.38,nose_depth=.05,nose_width=.47,nose_height=.04,
             lips_size=.81,mouth_height=.04,mouth_width=.59,mouthcorners_height=.07,
             jaw_height=.23,jaw_width=.30,chin_depth=.36,chin_height=.12,chin_width=.30,doublechin=.02)
ajustes={'arms2':{'fit_01':.20},'head2':{'fit_01':.20},'pants':{'fit_01':.10,'fit_03':.30},'shoe':{'fit_01':.2}}
pecas={'head2':('hmn_body_01m_01_01','hmn_face_01m_01_01'),
       'arms2':('hmn_body_01m_01_01',),'pants':('csl_pants_00m_01_01',),
       'tshirt':('csl_tshirt_00m_01_01',),'shoe':('csl_shoe_01_00_01',)}
materiais={}
def material(nome):
    if nome in materiais:return materiais[nome]
    mat=bpy.data.materials.new('Amaric_'+nome)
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
    normal=novo('ShaderNodeNormalMap',-465,-350)
    if "hmn" in nome:p.inputs["Specular IOR Level"].default_value=.29
    if "face" in nome:normal.inputs["Strength"].default_value=.74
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
        rig.name='Amaric'
        rig.data.name='Amaric · NPC humanoide'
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


def familia():
    # Contorno das pálpebras e volumes da face expressos em cm no espaço do FBX.
    o=partes['head2']
    pts=o.data.vertices
    def idp(p):return tuple(round(v,3) for v in (abs(p.x),p.y,p.z))
    tabela={162:(-.01,-.06,.03),209:(.0,-.086,.04),117:(.03,-.05,.04),
            166:(.02,.13,.06),167:(0,.14,.08),164:(0,.06,.02),168:(.04,.04,.0),
            116:(.06,.055,.03),122:(.0,-.06,.035),119:(.03,-.02,.03),
            219:(.04,.0,.11),193:(.025,.015,.07),205:(0,.03,.06),
            204:(0,-.03,.055),154:(.03,-.055,.04),157:(.02,-.08,.055)}
    mudar={idp(pts[i].co):d for i,d in tabela.items()}
    k=o.shape_key_add(name='Amaric_Traços',from_mix=False)
    for v in pts:
        x,y,z=v.co
        dx,dy,dz=mudar.get(idp(v.co),(0,0,0))
        k.data[v.index].co+=Vector((dx if x>0 else -dx,dy,dz))
    k.value=1.
    bpy.context.view_layer.update()
    av=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    pos=[v.co.copy() for v in av.data.vertices]
    k=o.shape_key_add(name='Amaric_CorteRente',from_mix=False)
    for i,(x,y,z) in enumerate(pos):
        h=min(1,max(0,(y-178)/5))
        if h:
            k.data[i].co+=Vector((x*.018,(y-177)*.042,z*.018))*h
    k.value=1.
    alinhar_normais(o)

familia()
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

def limites():
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    pontos=[]
    for o in partes.values():
        aval=o.evaluated_get(dg)
        pontos.extend((aval.matrix_world@v.co).z for v in aval.data.vertices)
    return min(pontos),max(pontos)

piso,topo=limites()
fator=1.88/(topo-piso)
rig.scale*=fator
rig.location.z=-piso*fator
piso,topo=limites()
assert abs(topo-1.88)<.00001 and abs(piso)<.00001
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
assert total==3514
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

dados=bpy.data.cameras.new("Amaric · frente")
dados.type='ORTHO'
dados.ortho_scale=2.04
dados.passepartout_alpha=.96
cam=c.camera=colocar(dados,(0,-4,1.01),(0,0,.94))
bpy.context.view_layer.update()
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        vista=area.spaces.active
        vista.shading.type='MATERIAL'
        vista.region_3d.view_rotation=(.70710678,.70710678,0,0)
        vista.region_3d.view_perspective='ORTHO'
        vista.region_3d.view_location=(0,0,.94)
        vista.region_3d.view_distance=2.75
        vista.overlay.show_overlays=False
        vista.show_gizmo=False
        vista.camera=cam
        vista.shading.use_scene_lights=True
        vista.shading.use_scene_world=True
        vista.shading.use_scene_lights_render=True
        vista.shading.use_scene_world_render=True
bpy.context.preferences.filepaths.save_version=0
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(destino/'Amaric.blend'),compress=True,relative_remap=True)
if 'glb' in argv:
    bpy.ops.export_scene.gltf(filepath=str(destino/'Amaric.glb'),export_format='GLB',
        use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
        export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
        export_all_influences=True,export_yup=True)
