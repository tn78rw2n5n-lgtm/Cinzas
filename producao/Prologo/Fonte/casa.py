"""Extrai a casa da cena de filmagem e conecta os cômodos para o Godot."""
import bpy, numpy as np, struct, math
from pathlib import Path
from collections import defaultdict
from mathutils import Vector
from math import pi,cos,sin

root=Path(__file__).resolve().parents[2]
dest=root/'Cinzas-Godot'
cache=dest/'.godot/preparo'
maps=cache/'mapas'
maps.mkdir(exist_ok=True,parents=True)
scene=bpy.context.scene
scene.frame_set(353)
groups=defaultdict(lambda:defaultdict(list))
materials={}
def add(group,m,points,norms,uvs):
    mat=m if isinstance(m,str) else m.name
    materials[mat]=bpy.data.materials[mat]
    a=np.concatenate([points[:,[0,2,1]],norms[:,[0,2,1]],uvs],axis=1).astype('<f4')
    a[:,[2,5]]*=-1
    groups[group][mat].append(a.reshape(-1,3,8)[:,[0,2,1]].reshape(-1,8))
def block(group,mat,x,y,z,w,d,h):
    V=np.array([[x+i*w/2,y+j*d/2,z+k*h/2] for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])
    for face in [(0,3,2,1),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)]:
        p=V[list(face)][[0,1,2,0,2,3]]
        n=np.cross(p[1]-p[0],p[2]-p[0]);n=n/np.linalg.norm(n)
        ids=[i for i in range(3) if i!=abs(n).argmax()]
        uv=p[:,ids]/(.49 if mat=='chao' else .55)
        uv[:,1]=1-uv[:,1]
        add(group,mat,p,np.tile(n,(6,1)),uv)
def read(a,k,w,typ='f'):
    buf=np.empty(len(a)*w,dtype=typ)
    a.foreach_get(k,buf)
    return buf.reshape(-1,w)
for o in scene.objects:
    if o.type!='MESH' or not o.users_collection:continue
    cat=o.users_collection[0].name[:2]
    if cat not in ['01','02','03']:continue
    center=sum([o.matrix_world@Vector(q) for q in o.bound_box],Vector())/8
    x,y,z=center
    sala=x>4
    if cat=='02' and 1.08<x<2.41 and y<-2.55:continue
    if o.name in ['mare','imbuia','cal.003','imbuia.007','mare.005']:continue
    if o.name.startswith('chao') or (cat=='03' and z>3):continue
    me=o.data
    mat=np.array(o.matrix_world,'f')
    pos=read(me.vertices,'co',3)@mat[:3,:3].T+mat[:3,3]
    ns=read(me.corner_normals,'vector',3)@np.linalg.inv(mat[:3,:3])
    ns/=np.maximum(np.linalg.norm(ns,axis=1,keepdims=True),.00001)
    uv=read(me.uv_layers.active.data,'uv',2) if me.uv_layers else np.zeros((len(me.loops),2))
    uv[:,1]=1-uv[:,1]
    loops=read(me.loop_triangles,'loops',3,'i')
    vs=read(me.loops,'vertex_index',1,'i').ravel()
    ids=read(me.loop_triangles,'material_index',1,'i').ravel()
    if sala:
        pos-=np.array([8,-0.,0])
        pos[:,1]-=5.64
        if cat=='03':group='Sala • estrutura'
        elif y>1.52:group='Sala • estante e televisão'
        elif y< -2:group='Sala • janela e abajur'
        elif z>2:group='Sala • pendente'
        else:group='Sala • sofá e tapete'
        if 'Vidro • SE' in o.name:group='Sala • tela'
    else:
        if cat=='03':group='Copa • estrutura'
        elif x>1.67:group='Copa • louceiro e geladeira'
        elif y>1.45:group='Copa • bancada'
        elif abs(x)<1.5 and abs(y)<1.3:group='Copa • mesa e cadeiras' if z<.787 else 'Copa • jantar'
        else:group='Copa • acabamento'
    for mi,m in enumerate(me.materials):
        tri=loops[ids==mi].ravel()
        if tri.size:add(group,m,pos[vs[tri]],ns[tri],uv[tri])
# O vão ocupa o lugar da folha cenográfica à direita do cabideiro.
portal='Passagem • batente de madeira'
for x1,x2 in [(-2.72,1.225),(2.495,2.72)]:
    mid=(x1+x2)*.5;w=x2-x1
    block(portal,'mare',mid,-3.105,1.5,w,.31,3.0)
    for side in [-1,1]:block(portal,'imbuia',mid,-3.105+.176*side,.067,w,.052,.134)
block(portal,'mare',1.86,-3.105,2.654,1.27,.31,.692)
for x in [1.236,2.484]:
    block(portal,'cedro',x,-3.105,1.17,.109,.407,2.34)
    for s in [-1,1]:
        block(portal,'freijo',x,-3.105+s*.213,1.15,.047,.023,2.3)
        block(portal,'imbuia',x,-3.105+s*.218,.115,.14,.032,.23)
block(portal,'cedro',1.86,-3.105,2.31,1.363,.423,.146)
for s in [-1,1]:
    block(portal,'freijo',1.86,-3.105+s*.219,2.32,1.395,.029,.053)
block(portal,'pedra',1.86,-3.105,.005,1.19,.357,.01)
# Piso contínuo evita faces sobrepostas no encontro dos cenários.
block('Estrutura • piso','chao',0,-3.08,-.05,5.49,11.16,.10)
block('Estrutura • teto','cal',0,-3.08,3.061,5.49,11.16,.1)
# Arremates laterais da sala, fora do enquadramento da abertura.
for side in [-1,1]:
    block('Sala • estrutura','imbuia',side*2.625,-5.67,1.59,.047,5.05,.044)
    block('Sala • estrutura','freijo',side*2.625,-5.67,1.574,.052,5.05,.008)
import json
out=(cache/'Casa.bin').open('wb')
def I(k):out.write(struct.pack('<i',k))
def S(s):
    b=s.encode('utf-8');I(len(b));out.write(b)
def F(a):out.write(np.asarray(a,'<f4').tobytes())
I(2412);I(len(materials))
for key,m in materials.items():
    S(key)
    bs=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None) if m.use_nodes else None
    color=list(m.diffuse_color)
    src=None;em=[0,0,0];name=''
    if bs:
        sock=bs.inputs['Base Color']
        color=list(sock.default_value)
        if sock.is_linked:
            node=sock.links[0].from_node
            if node.type=='TEX_IMAGE':src=node.image
            else:src=next((n.image for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and n.image.colorspace_settings.name=='sRGB'),None)
        em=np.array(bs.inputs['Emission Color'].default_value[:3])*bs.inputs['Emission Strength'].default_value
    if src:
        color=[1]*4
        name='Casa_%03d'%list(materials).index(key)+('.jpg' if src.file_format=='JPEG' else '.png')
        src.save(filepath=str(maps/name))
    F(color);F(em);S(name)
I(len(groups))
for name,slots in groups.items():
    S(name);I(len(slots))
    for m,arrays in slots.items():
        S(m)
        verts,idx=np.unique(np.vstack(arrays),axis=0,return_inverse=True)
        I(len(verts));F(verts);I(idx.size);out.write(idx.astype('<i4').tobytes())
out.close()
print('CASA',len(groups),len(materials))

# Preserva a lente e a montagem original. A sala foi encaixada atrás da copa.
import sys
sys.path.insert(0,str(root/'Prologo/Fonte'))
from roteiro import falas,nomes
c=scene
takes=[]
for i in range(193,1189):
    c.frame_set(i)
    cam=c.camera
    m=cam.matrix_world
    x,y,z=m.translation
    a,b,d=-m.col[2].xyz
    if i<335:x-=8;y-=5.64
    takes.append([round(v,6) for v in (x,z,-y,a,d,-b,cam.data.lens,cam.data.dof.focus_distance)])
(cache/'direcao.json').write_text(json.dumps(dict(cameras=takes,falas=[[a,b,nomes[k],t] for a,b,k,t in falas if a>=16]),ensure_ascii=False))
# Só os atores, talheres e o celular. A geometria estática é compartilhada.
c.frame_start=193
c.frame_end=1188
c.frame_set(193)
for obj in list(c.objects):
    if obj.type in {'ARMATURE','MESH'} and not obj.users_collection[0].name.startswith('Elenco'):
        bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT')
for obj in c.objects:
    if obj.type not in {'ARMATURE','MESH'}:continue
    obj.select_set(True)
    if obj.type!='MESH':continue
    # Na cópia de intercâmbio, proporções permanentes passam para a base.
    if obj.data.shape_keys:
        ch=obj.data.shape_keys.key_blocks
        dynamic=['Conversa','Sorriso','Pálpebras']
        import numpy as np
        base=np.empty(len(obj.data.vertices)*3,'f')
        ch[0].data.foreach_get('co',base)
        delta=np.zeros_like(base);tmp=np.zeros_like(base)
        for k in list(ch)[1:]:
            if k.name in dynamic:continue
            if k.value!=0:
                k.data.foreach_get('co',tmp)
                delta+=(tmp-base)*k.value
            obj.shape_key_remove(k)
        for k in ch:
            k.data.foreach_get('co',tmp)
            k.data.foreach_set('co',tmp+delta)
        if len(ch)==1:obj.shape_key_clear()
    for m in obj.data.materials:
        if not m or not m.use_nodes:continue
        nodes=m.node_tree.nodes
        bs=nodes.get('Principled BSDF')
        if not bs:continue
        for k in ['Metallic','Normal','Roughness']:
            for conn in list(bs.inputs[k].links):m.node_tree.links.remove(conn)
        bs.inputs['Roughness'].default_value=.81
        bs.inputs['Metallic'].default_value=0
bpy.ops.export_scene.gltf(filepath=str(cache/'familia.glb'),export_format='GLB',use_selection=True,
 export_animation_mode='SCENE',export_animations=True,export_anim_scene_split_object=False,
 export_frame_range=True,export_anim_slide_to_zero=True,export_frame_step=1,
 export_morph=True,export_morph_normal=False,export_morph_animation=True,export_optimize_animation_size=True,
 export_optimize_animation_keep_anim_object=True,export_cameras=False,export_lights=False,export_skins=True,export_yup=True)

