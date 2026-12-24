"""Blender 4.5. Converter o GLB final e as câmeras para importação no Editor Unity."""
from pathlib import Path
import struct,sys,json
import bpy
import numpy as np
from mathutils import Vector
p=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(p/'Fonte'))
from roteiro import falas,nomes
u=p.parent/'UnityPrototype'
dest=u/'Assets/Prologo'
maps=dest/'Mapas'
maps.mkdir(parents=True,exist_ok=True)
scene=bpy.context.scene
frames=[]
def espaco(vec):return dict(x=vec.x,y=vec.z,z=vec.y)
for i in range(335,1189):
    scene.frame_set(i)
    cam=scene.camera
    m=cam.matrix_world
    frames.append(dict(pos=espaco(m.translation),dir=espaco(-m.col[2].xyz),lens=cam.data.lens,focus=cam.data.dof.focus_distance))
subs=[dict(inicio=a,fim=b,quem=nomes[n].upper(),texto=t) for a,b,n,t in falas if a>=27.8]
(dest/'Direcao.json').write_text(json.dumps(dict(cameras=frames,falas=subs),ensure_ascii=False))
with (p/'Jantar.glb').open('rb') as file:
    file.seek(12)
    n=struct.unpack('<I4s',file.read(8))[0]
    doc=json.loads(file.read(n))
    n=struct.unpack('<I4s',file.read(8))[0]
    buf=file.read(n)
def view(v):
    obj=doc['bufferViews'][v]
    start=obj.get('byteOffset',0)
    assert 'byteStride' not in obj
    return buf[start:start+obj['byteLength']]
def bloco(ob,size,width,tp):
    cc={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[tp]
    if 'bufferView' not in ob:return np.zeros((size,width),cc)
    return np.frombuffer(view(ob['bufferView']),cc,size*width,offset=ob.get('byteOffset',0)).reshape(size,width).copy()
def dados(i):
    a=doc['accessors'][i];n=a['count']
    width={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    arr=bloco(a,n,width,a['componentType'])
    if 'sparse' in a:
        s=a['sparse'];ind=s['indices']
        ids=bloco(ind,s['count'],1,ind['componentType'])
        arr[ids.ravel()]=bloco(s['values'],s['count'],width,a['componentType'])
    return arr
def flip(a):return a*np.array([1,1,-1])
def writeS(s):
    b=s.encode('utf-8');writeI(len(b));out.write(b)
def writeI(*v):out.write(np.asarray(v,dtype='<i4').tobytes())
def writeF(a):out.write(np.asarray(a,dtype='<f4').tobytes())
def seq(items):writeI(len(items));return items
def tracks(vals,path):
    if path=='translation':return flip(vals)
    if path=='rotation':return np.array([-1,-1,1,1])*vals
    return vals
with (u/'Library/Prologo.bin').open('wb') as out:
    writeI(19024)
    for i,m in enumerate(seq(doc['materials'])):
        a=m['pbrMetallicRoughness']
        writeS(m.get('name',str(i)))
        writeF(a.get('baseColorFactor',[1,1,1,1]));writeF(m.get('emissiveFactor',[0,0,0]))
        name=''
        if 'baseColorTexture' in a:
            tx=doc['textures'][a['baseColorTexture']['index']]['source']
            im=doc['images'][tx]
            name='Mapa_%03d.'%tx+('png' if im['mimeType']=='image/png' else 'jpg')
            path=maps/name;imdata=view(im['bufferView'])
            if not path.exists() or path.read_bytes()!=imdata:path.write_bytes(imdata)
        writeS(name)
    nodes=doc['nodes']
    par={i:j for j,o in enumerate(nodes) for i in o.get('children',[])}
    for j,node in enumerate(seq(nodes)):
        writeS(node['name'].replace('/','_'))
        writeI(par.get(j,-1),node.get('mesh',-1),node.get('skin',-1))
        for a,v in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:
            writeF(tracks(node.get(a,v),a))
    for skin in seq(doc['skins']):
        writeI(len(skin['joints']),*skin['joints'])
        f=np.diag([1,1,-1,1])
        writeF(f@dados(skin['inverseBindMatrices']).reshape(-1,4,4)@f)
    for mesh in seq(doc['meshes']):
        names=mesh.get('extras',{}).get('targetNames',[])
        for k in seq(names):writeS(k)
        for prm in seq(mesh['primitives']):
            a=prm['attributes'];pos=dados(a['POSITION'])
            writeI(prm['material'],len(pos))
            writeF(flip(pos));writeF(flip(dados(a['NORMAL'])))
            uv=dados(a['TEXCOORD_0']);uv[:,1]=1-uv[:,1];writeF(uv)
            if 'JOINTS_0' in a:
                writeI(1);out.write(dados(a['JOINTS_0']).astype('uint8').tobytes());writeF(dados(a['WEIGHTS_0']))
            else:writeI(0)
            for target in prm.get('targets',[]):writeF(flip(dados(target['POSITION'])))
            indices=dados(prm['indices']).reshape(-1,3)[:,[0,2,1]]
            writeI(indices.size);out.write(indices.astype('<i4').tobytes())
    ani=doc['animations'][0]
    for ch in seq(ani['channels']):
        node=ch['target']['node'];path=ch['target']['path']
        s=ani['samplers'][ch['sampler']]
        times=dados(s['input']);vs=tracks(dados(s['output']),path).reshape(len(times),-1)
        if path=='weights':vs=vs*100
        if path=='rotation':
            for i in range(1,len(vs)):
                if vs[i-1]@vs[i]<0:vs[i]*=-1
        if len(vs)>2 and np.max(np.ptp(vs,axis=0))<1.e-6:
            times=times[[0,-1]];vs=vs[[0,-1]]
        writeI(node);writeS(path);writeI(vs.shape[1],len(vs))
        writeF(times);writeF(vs.T)
print('CINZAS_UNITY',len(frames),'quadros',len(nodes),'nós',len(subs),'falas')

