"""Cria uma gola polo independente sobre a última versão do Marley.
Blender 4.5, em modo background. Ver o comando em LEIA-ME.md.
"""
import sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

args=sys.argv[sys.argv.index('--')+1:]
pasta=Path(__file__).resolve().parents[1]
destino=Path(args[0]).resolve() if args else pasta
origem=pasta.parent/'Marley-Rosto'/'Marley-Corpo-Inteiro.blend'
mapas=destino/'Fonte'/'Mapas'
mapas.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.open_mainfile(filepath=str(origem))
c=bpy.context.scene
rig=next(o for o in c.objects if o.type=='ARMATURE')
camisa=next(o for o in c.objects if o.type=='MESH' and 'tshirt' in o.name)

def avaliar(o):
    bpy.context.view_layer.update()
    return [v.co.copy() for v in o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.vertices]

# Abertura frontal em V, limitada ao vértice da borda central e às cópias UV.
pts=avaliar(camisa)
k=camisa.shape_key_add(name='Marley_DecotePolo',from_mix=False)
centro=Vector((0,150.68,6.02))
atingidos=0
for i,p in enumerate(pts):
    if (p-Vector((0,152.69,4.60))).length < .12:
        k.data[i].co+=centro-p
        atingidos+=1
assert atingidos
k.value=1.
camisa.data.update()
pts=avaliar(camisa)
faces=[list(p.vertices) for p in camisa.data.polygons]
arvore=BVHTree.FromPolygons(pts,faces)
def pesos_em(p):
    co,_,idx,_=arvore.find_nearest(p)
    ids=faces[idx]
    fatores=poly_3d_calc([pts[i] for i in ids],co)
    pesos={}
    for i,f in zip(ids,fatores):
        for g in camisa.data.vertices[i].groups:
            nome=camisa.vertex_groups[g.group].name
            pesos[nome]=pesos.get(nome,0)+max(0.,f)*g.weight
    principais=sorted(pesos.items(),key=lambda a:-a[1])[:4]
    tot=sum(w for n,w in principais)
    return {n:w/tot for n,w in principais if w>0.000001}

def material():
    # Malha canelada, pesponto duplo e sombra do pé de gola.
    h,w=256,512
    rng=np.random.default_rng(2075)
    v,u=np.indices((h,w),dtype='f')
    v=(v+.5)/h
    u=(u+.5)/w
    def gauss(d,r):
        return np.exp(-(d/r)**2)
    ruido=rng.standard_normal(u.shape)
    ponto=u*2*np.pi*91+.16*np.sin(v*128)
    fio=v*2*np.pi*51+.7*np.cos(ponto)
    mescla=np.zeros_like(u)
    for n in [2,4,8,16]:
        bloco=rng.standard_normal((h//n,w//n))
        mescla+=np.repeat(np.repeat(bloco,n,axis=0),n,axis=1)
    trama=7*np.cos(ponto)+5.1*np.cos(fio)+5.2*ruido+mescla*2.35
    dist=np.minimum(.993-v,(.993-u)*3.5)
    pesponto=(.49+.51*np.cos(u*531+v*128))
    beira=gauss(dist-.062,.012)*(24*pesponto-29)+gauss(dist-.044,.011)*15
    beira+=gauss(dist-.105,.009)*(12*pesponto-16)+12*gauss(dist-.019,.013)
    base=200+trama+beira+10*gauss(v-.43,.049)-21*gauss(v-.37,.034)
    base-=np.clip((.382-v)/.356,0,1)*71
    base-=18*gauss(u-.975,.032)*gauss(v-.392,.38)
    rgb=np.clip(base[...,None]*[1.005,1.,.992],0,255)/255.
    im=bpy.data.images.new('Marley_Gola.png',width=w,height=h,alpha=False)
    rgba=np.concatenate((rgb,np.ones((h,w,1))),axis=2).astype('f')
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.file_format='PNG'
    im.filepath_raw=str(mapas/im.name)
    im.save()
    im.pack()
    im.filepath_raw='//Fonte/Mapas/'+im.name
    mat=bpy.data.materials.new('Marley · Gola de algodão')
    mat.use_nodes=True
    p=mat.node_tree.nodes.get('Principled BSDF')
    p.inputs['Roughness'].default_value=.89
    p.inputs['Specular IOR Level'].default_value=.18
    no=mat.node_tree.nodes.new('ShaderNodeTexImage')
    no.image=im
    no.location=(-420,160)
    mat.node_tree.links.new(no.outputs['Color'],p.inputs['Base Color'])
    return mat

# Coordenadas locais do esqueleto, em centímetros. Das costas até o peito.
assento=[(0,158.59,-9.33),(4.08,158.63,-8.54),(7.07,159.16,-6.68),
         (8.31,158.9,-2.89),(6.81,155.89,.72),(4.93,153.88,3.22),(3.07,153.06,4.11),tuple(centro)]
vinco=[(0,162.01,-8.79),(4.07,161.96,-8.06),(6.83,161.84,-6.39),
       (7.47,161.02,-2.09),(6.55,158.81,1.89),(3.71,155.78,4.41),(.71,152.00,6.25)]
aba=[(0,157.10,-10.19),(4.87,157.26,-9.66),(9.61,158.09,-7.76),
     (11.31,158.56,-3.21),(10.71,152.80,5.23),(6.34,146.68,9.40),(.73,150.12,7.32)]
verts=[]
pol=[]
uv=[]
pesos=[]
base={}
def secao(indice,lista,us,v,s):
    ids=[]
    for j,(x,y,z) in enumerate(lista):
        pos=Vector((x*s,y,z))
        chave=(indice,j)
        if x==0 and chave in base:
            ids.append(base[chave])
            continue
        if indice==0:
            ponto=min(range(len(pts)),key=lambda i:(pts[i]-pos).length_squared)
            assert (pts[ponto]-pos).length<.05
            pos=pts[ponto]
            pesos.append({camisa.vertex_groups[g.group].name:g.weight for g in camisa.data.vertices[ponto].groups})
        else:
            pesos.append(pesos_em(pos))
        ids.append(len(verts))
        if x==0:base[chave]=ids[-1]
        verts.append(pos)
        uv.append((us[j],v))
    return ids
def face(ids,fora):
    a,b,c=[verts[i] for i in ids[:3]]
    if (b-a).cross(c-a).dot(Vector(fora))<0:ids=list(reversed(ids))
    pol.append(ids)
for s in [-1,1]:
    a=secao(0,assento,[.01,.148,.279,.43,.596,.741,.847,.985],.023,s)
    b=secao(1,vinco,[.01,.149,.288,.451,.632,.798,.949],.385,s)
    d=secao(2,aba,[.01,.149,.29,.48,.705,.912,.992],.992,s)
    for j,(nx,nz) in enumerate([(.18,-1),(.62,-.81),(.99,-.29),(.92,.35),(.53,.84),(.12,1)]):
        face([a[j],b[j],b[j+1],a[j+1]],(-s*nx,.14,-nz))
        face([b[j],d[j],d[j+1],b[j+1]],(s*nx,.48,nz))
    face([a[6],b[6],a[7]],(-s,.3,.1))
    face([a[7],b[6],d[6]],(-s,.16,.31))

malha=bpy.data.meshes.new('Gola polo · Marley')
malha.from_pydata(verts,[],pol)
malha.update()
malha.calc_loop_triangles()
assert len(malha.loop_triangles)==52
obj=bpy.data.objects.new('Marley_Gola_Polo',malha)
camisa.users_collection[0].objects.link(obj)
obj.parent=rig
obj.matrix_parent_inverse=camisa.matrix_parent_inverse.copy()
obj.matrix_basis=camisa.matrix_basis.copy()
for camada in camisa.data.uv_layers:
    layer=malha.uv_layers.new(name=camada.name)
    for i,l in enumerate(malha.loops):
        layer.data[i].uv=uv[l.vertex_index]
malha.uv_layers.active_index=0
malha.uv_layers[0].active_render=True
malha.materials.append(material())
for i,d in enumerate(pesos):
    for nome,peso in d.items():
        grupo=obj.vertex_groups.get(nome) or obj.vertex_groups.new(name=nome)
        grupo.add([i],peso,'REPLACE')
for p in malha.polygons:p.use_smooth=True
for e in malha.edges:
    if all(abs(uv[i][1]-.385)<.001 for i in e.vertices):
        e.use_edge_sharp=True
obj.modifiers.new('Esqueleto','ARMATURE').object=rig
obj['triangulos']=52
obj['peca']='Gola polo em algodão branco'
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
total=0
for o in c.objects:
    if o.type=='MESH':
        o.data.calc_loop_triangles()
        total+=len(o.data.loop_triangles)
        o.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active=obj
assert total==3999,total
print('Triângulos com a gola',total)
bpy.ops.export_scene.gltf(filepath=str(destino/'Marley.glb'),export_format='GLB',
    use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
    export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
    export_all_influences=True,export_yup=True)
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
bpy.context.preferences.filepaths.save_version=0
c.render.filepath='//Previa/Marley.png'
for area in bpy.context.screen.areas:
    if area.type!='VIEW_3D':continue
    vista=area.spaces.active
    vista.region_3d.view_location=(0,0,1.619)
    vista.region_3d.view_rotation=(.70710678,.70710678,0,0)
    vista.region_3d.view_distance=.96
    vista.region_3d.view_perspective='ORTHO'
    vista.shading.type='RENDERED'
    vista.shading.use_scene_lights_render=True
    vista.shading.use_scene_world_render=True
    vista.overlay.show_overlays=False
    vista.show_gizmo=False
bpy.ops.wm.save_as_mainfile(filepath=str(destino/'Marley.blend'),compress=True,relative_remap=False)

