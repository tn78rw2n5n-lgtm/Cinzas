"""Validate exported, reusable meshes without launching Blender or Unity."""
import base64,json,math,struct
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
res=ROOT/'UnityPrototype/Assets/Resources';hashes=[]
for name in ['Marley','Amaric','Marquise','Josias']:
 d=json.loads((res/'Characters'/f'{name}.json').read_text());n=d['verts'];hashes.append(d['pos'])
 for key,bytes_per in [('pos',12),('nor',3),('uv',4),('colors',4),('ossos',4),('pesos',4)]:assert len(base64.b64decode(d[key]))==n*bytes_per,(name,key)
 indices=list(struct.iter_unpack('<I',base64.b64decode(d['idx'])))
 assert len(indices)==d['tris']*3 and max(i[0]for i in indices)<n
 assert len(d['joints'])==len(d['names'])==len(d['parents'])==35
 assert all(p<i for i,p in enumerate(d['parents']))
 assert max(base64.b64decode(d['ossos']))<35
 assert all(sum(w)==255 for w in struct.iter_unpack('<BBBB',base64.b64decode(d['pesos'])))
 for ext in ['blend','fbx']:assert (ROOT/'Art/Characters'/f'{name}.{ext}').stat().st_size>10000
 print(name,n,'vértices,',d['tris'],'triângulos, rig válido')
assert len(set(hashes))==4,'Os personagens não podem compartilhar geometria idêntica'
catalog=json.loads((res/'Furniture/Catalog.json').read_text());names=set()
for model in catalog['models']:
 name=model['name'];names.add(name);d=json.loads((res/'Furniture'/f'{name}.json').read_text());n=len(d['vertices'])
 assert n==len(d['normals'])==len(d['colors']) and len(d['triangles'])%3==0
 assert min(d['triangles'])>=0 and max(d['triangles'])<n
 assert all(math.isfinite(v) for p in d['vertices'] for v in p.values())
 for ext in ['blend','fbx']:assert (ROOT/'Art/Furniture'/f'{name}.{ext}').stat().st_size>1000
assert all(i['model']in names for i in catalog['instances'])
print(len(names),'modelos de móveis e conjuntos,',len(catalog['instances']),'instâncias; referências válidas.')
# Runtime precision and skinning regression checks for the new cast.
assert (res/'Characters/Fios.png').read_bytes()==(ROOT/'Art/Characters/Fios.png').read_bytes()
for entry in json.loads((ROOT/'Art/Characters/catalog.json').read_text()):
 name=entry['name']
 d=json.loads((res/'Characters'/f'{name}.json').read_text())
 positions=list(struct.iter_unpack('<fff',base64.b64decode(d['pos'])))
 assert all(math.isfinite(x) for p in positions for x in p)
 assert abs(max(y for x,y,z in positions)-entry['height'])<.0001
 assert abs(min(y for x,y,z in positions))<.0001
 assert entry['triangles']==d['tris'] and entry['vertices']==d['verts']
 assert len(set(d['names']))==35
 bones=list(struct.iter_unpack('<4B',base64.b64decode(d['ossos'])))
 weights=list(struct.iter_unpack('<4B',base64.b64decode(d['pesos'])))
 for side,root,wrist in [(-1,15,5),(1,25,8)]:
  start=d['parts']['Hand.'+str(side)]
  end=d['parts']['Leg.'+str(side)]
  used={k for i in range(start,end) for k,w in zip(bones[i],weights[i]) if w}
  assert used==set(range(root,root+10))|{wrist},(name,side,used)
  assert .125<d['joints'][wrist]['y']-min(y for x,y,z in positions[start:end])<.205
 assert {0,128,255}<=set(base64.b64decode(d['colors'])[3::4])
 print(name,'altura, dedos, influência dos ossos e máscara de cabelo conferidos')
# Unity's local furniture coordinates (x,z,-y) preserve the Blender orientation.
def vector(p):return p['x'],p['y'],p['z']
for name in names:
 d=json.loads((res/'Furniture'/f'{name}.json').read_text())
 v=list(map(vector,d['vertices']));n=list(map(vector,d['normals']));ids=d['triangles'];voted=0
 for i,j,k in zip(ids[::3],ids[1::3],ids[2::3]):
  x,y,z=(a-b for a,b in zip(v[j],v[i]))
  u,h,w=(a-b for a,b in zip(v[k],v[i]))
  normal=(y*w-z*h,z*u-x*w,x*h-y*u)
  vote=sum(a*(b+c+f) for a,b,c,f in zip(normal,n[i],n[j],n[k]))
  voted+=vote>0
 assert voted>=len(ids)*.98/3,(name,voted,len(ids)//3)
print('Orientação de faces dos móveis conferida')
for tex in ['Family','Fibers','Shirts']:
 assert (ROOT/f'Art/Textures/{tex}.png').read_bytes()==(res/f'Characters/{tex}.png').read_bytes()
for row in json.loads((ROOT/'Art/Characters/catalog.json').read_text()):
 name=row['name']
 assert (res/f'CharacterPrefabs/{name}.prefab').exists()
 assert (res/f'CharacterPrefabs/{name}.asset').stat().st_size>100000
 assert (ROOT/f'Art/Animations/{name}.blend').is_file()
 for motion in ('Repouso','Caminhar','Correr','Sentar','Sentado','Conversa'):
  path=res.parent/'Animations'/f'{name}_{motion}.anim'
  assert path.read_text().count('    path: Corpo/Pelvis')>=36,path
for name in names:assert (res/f'FurniturePrefabs/{name}.prefab').exists()
print('4 prefabs de personagens, 24 animações e todos os prefabs de móveis presentes')
