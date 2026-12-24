"""Run with Blender --background --python tools/build_characters.py -- /project/root.
Author reusable, rigged character variants from the project's CC0 Mint bases.
No external Blender add-ons. Coordinates in source/JSON: X right, Y up, Z forward.
"""
import bpy, math, json, base64, struct, sys, random
from pathlib import Path
from mathutils import Vector
ROOT=Path(sys.argv[sys.argv.index('--')+1]).resolve()
OUT=ROOT/'Art/Characters'; OUT.mkdir(parents=True,exist_ok=True)
RES=ROOT/'UnityPrototype/Assets/Resources/Characters';RES.mkdir(parents=True,exist_ok=True)
NAMES=['bacia','tronco','cabeca','ombro_e','cotovelo_e','pulso_e','ombro_d','cotovelo_d','pulso_d','quadril_e','joelho_e','tornozelo_e','quadril_d','joelho_d','tornozelo_d']
PARENTS=[-1,0,1,1,3,4,1,6,7,0,9,10,0,12,13]
for side,wrist in [('e',5),('d',8)]:
 for finger in ['polegar','indicador','medio','anelar','mindinho']:
  PARENTS.append(wrist);NAMES.append(finger+'_'+side);PARENTS.append(len(NAMES)-1);NAMES.append(finger+'_'+side+'_meio')
PROFILES={
 'Marley':dict(sex='m',height=1.90,width=1.0,depth=1.0,belly=0,jaw=1.04,cheek=.97,nose=.3,skin=(.57,.40,.29),shirt=(.20,.29,.21),pants=(.16,.20,.29),hair=(.045,.030,.022),iris=(.26,.31,.13),beard='goatee',age=.05),
 'Amaric':dict(sex='m',height=1.88,width=1.24,depth=1.20,belly=.055,jaw=1.12,cheek=1.08,nose=.45,skin=(.44,.29,.20),shirt=(.39,.28,.16),pants=(.20,.19,.16),hair=(.035,.028,.023),iris=(.17,.10,.055),beard='full',age=.5),
 'Marquise':dict(sex='f',height=1.58,width=1.13,depth=1.13,belly=.015,jaw=.94,cheek=1.16,nose=.1,skin=(.74,.55,.45),shirt=(.13,.36,.34),pants=(.21,.22,.29),hair=(.16,.065,.035),iris=(.18,.35,.25),beard='',age=.25),
 'Josias':dict(sex='m',height=1.70,width=.83,depth=.86,belly=0,jaw=.92,cheek=.86,nose=.65,skin=(.64,.48,.36),shirt=(.48,.54,.59),pants=(.24,.22,.19),hair=(.43,.44,.43),iris=(.27,.30,.31),beard='grey',age=.95)
}
def clamp(v,a=0,b=1):return max(a,min(b,v))
def gauss(x,c,w):return math.exp(-((x-c)/w)**2)
def mix(a,b,t):return tuple(x*(1-t)+y*t for x,y in zip(a,b))
def xyz(v):return (v[0],-v[2],v[1])
def morph(v,p):
 x,y,z=v;front=clamp(z/.10);scale=p['height']/1.9
 wx=p['width'];wz=p['depth']
 # Width changes mostly affect torso; avoid oversized crania on stocky people.
 torso=gauss(y,1.15,.42)
 xx=x*(1+(wx-1)*torso);zz=z*(1+(wz-1)*torso)
 if z>0:zz+=p['belly']*gauss(y,1.08,.22)*clamp(z/.12)
 if y>1.5:
  xx*=1+(p['jaw']-1)*gauss(y,1.62,.055)+(p['cheek']-1)*gauss(y,1.68,.06)
  zz+=p['nose']*.009*gauss(y,1.697,.034)*gauss(x,0,.028)*front
  zz-=p['age']*.004*gauss(y,1.718,.012)*gauss(abs(x),.034,.02)*front
  zz+=.004*gauss(y,1.65,.018)*gauss(x,0,.035)*front
 return (xx*scale,y*scale,zz*scale)
def src(name):return json.loads((ROOT/f'jogo-godot/Cinzas-main/assets/corpo_mint_{name}.json').read_text())['modelo']
def decode(s,fmt):return list(struct.iter_unpack('<'+fmt,base64.b64decode(s)))
def make(name,p):
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 model=src(p['sex']);base=model['perto'];raw=[tuple(v/1000 for v in a) for a in decode(base['pos'],'hhh')]
 verts=[morph(v,p) for v in raw];faces=[(a,c,b) for a,b,c in decode(base['idx'],'III')]
 uv=[(a/65535,1-b/65535) for a,b in decode(base['uv'],'HH')]
 sourcezones=decode(base['zonas'],'BBB');bones=decode(base['ossos'],'BBBB');weights=decode(base['pesos'],'BBBB')
 skinweights=[[(bones[i][j],weights[i][j]/255) for j in range(4) if weights[i][j]>0] for i in range(len(verts))]
 colors=[]
 palette=[p['skin'],p['shirt'],p['pants'],p['hair'],(.075,.055,.04)]
 for i,(x,y,z) in enumerate(raw):
  zone,zone2,blend=sourcezones[i];dominant=bones[i][0]
  # Clean anatomical paint boundaries, independent of noisy legacy zone labels.
  zone=0
  if dominant==0:zone=2 if y<1.0 else 1
  elif dominant==1:zone=1 if y<1.49 else 0
  elif dominant in (3,6):zone=1 if y>1.29 or p['sex']=='f' else 0
  elif dominant in (4,7):zone=1 if p['sex']=='f' else 0
  elif dominant in (9,10,12,13):zone=2
  elif dominant in (11,14):zone=4 if y<.16 else 2
  if y>1.55:zone=0
  if y<.12:zone=4
  zone2=zone;blend=0
  color=mix(palette[min(zone,4)],palette[min(zone2,4)],min(blend/255,.2))
  if zone==1:
   weave=(math.sin(x*850)*math.sin(y*850))*.012
   color=tuple(clamp(v+weave) for v in color)
   if name=='Marquise':
    # Sparse woven floral dots, not large camouflage patches.
    dot=math.sin(x*160)*math.sin(y*180)*math.sin(z*170)
    if dot>.72:color=mix(color,(.73,.66,.45),.65)
   if name=='Josias':
    stripe=abs(math.sin(x*300))
    color=tuple(v*(.89 if stripe>.88 else 1) for v in color)
  if zone==0 and y>1.55 and z>0:
   lip=gauss(y,1.65 if p['sex']=='m' else 1.645,.010)*gauss(x,0,.031)*clamp((z-.06)/.04)
   color=mix(color,(.48,.26,.23) if name!='Marquise' else (.58,.30,.29),lip*.8)
   # Flush, under-eye tint and age lines are painted into the actual mesh.
   cheek=gauss(y,1.69,.025)*gauss(abs(x),.06,.023)*clamp(z/.08)
   color=mix(color,(.59,.33,.28),cheek*.12)
   wrinkle=gauss(y,1.79,.0025)+gauss(y,1.78,.002)+gauss(y,1.765,.002)
   if name=='Josias':color=mix(color,(.40,.29,.23),min(.25,wrinkle*.3)*front if (front:=clamp(z/.08)) else 0)
   if p['beard']:
    chin=gauss(x,0,.035)*clamp((1.637-y)/.024)*clamp((y-1.57)/.035)
    moustache=gauss(y,1.667,.005)*clamp((.032-abs(x))/.01)
    coverage=max(chin,moustache)
    if p['beard'] in ('full','grey'):
     coverage=max(coverage,clamp((1.69-y)/.035)*clamp((y-1.575)/.025))
    coverage*=clamp((z-.01)/.055)
    hair=p['hair']
    if name=='Amaric':hair=mix(hair,(.48,.47,.43),gauss(y,1.605,.036)*.75)
    if name=='Josias':hair=(.40,.42,.40)
    color=mix(color,hair,min(.9,coverage*.92))
  colors.append(tuple(color)+(1,))
 def append_mesh(vs,fs,col,weight):
  offset=len(verts);verts.extend(vs);faces.extend(tuple(offset+j for j in f) for f in fs)
  for v in vs:
   colors.append(tuple(col(v) if callable(col) else col)+(1,));skinweights.append(weight(v) if callable(weight) else weight);uv.append((0,0))
 def ellipsoid(center,radii,color,bone=2,segments=16,rings=10):
  vs=[];fs=[]
  for j in range(rings+1):
   lat=math.pi*j/rings
   for i in range(segments):
    a=2*math.pi*i/segments
    vs.append(tuple(center[k]+radii[k]*t for k,t in enumerate((math.sin(lat)*math.cos(a),math.cos(lat),math.sin(lat)*math.sin(a)))))
  for j in range(rings):
   for i in range(segments):
    a=j*segments+i;b=j*segments+(i+1)%segments;c=b+segments;d=a+segments
    fs.extend([(a,b,c),(a,c,d)])
  append_mesh(vs,fs,color,[(bone,1)])
 # Hair follows the actual cranium's topology instead of using a sphere proxy.
 scalp=[];mapping={};hf=[]
 for face in faces[:base['tris']]:
  if all(raw[i][1] > (1.795 if raw[i][2]>.035 else (1.76 if abs(raw[i][0])>.075 else 1.71)) for i in face):
   for i in face:
    if i in mapping:continue
    x,y,z=raw[i];r=Vector((x,y-1.735,z-.005));r.normalize()
    if name=='Josias':
     # Receding hairline leaves the top/front exposed.
     if z>.035 and y>1.835:continue
    amp=.012 if name=='Josias' else .023 if name=='Amaric' else .016
    ripple=math.sin(x*250+z*110)*math.sin(y*210+z*160)*.0025
    q=Vector(morph(raw[i],p))+Vector(r)*(amp+ripple)
    mapping[i]=len(scalp);scalp.append(tuple(q))
   if all(i in mapping for i in face):hf.append(tuple(mapping[i] for i in face))
 append_mesh(scalp,hf,lambda v:tuple(c*(1+.12*math.sin(v[0]*240+v[1]*170)) for c in p['hair']),[(2,1)])
 s=p['height']/1.9
 # Marquise's long wavy hair forms a connected curtain around the back and temples.
 if name=='Marquise':
  vs=[];fs=[];nu=56;nv=22
  for j in range(nv+1):
   t=j/nv;y=1.81-.57*t
   for i in range(nu+1):
    a=.65+(2*math.pi-1.3)*i/nu
    width=.09+.035*math.sin(t*math.pi/2)
    xx=math.sin(a)*width;zz=math.cos(a)*(.105+.07*t)-.02*t
    xx+=.005*math.sin(t*15+i*.8)*t;zz+=.005*math.sin(t*17+i*.65)
    vs.append((xx*s,y*s,zz*s))
  for j in range(nv):
   for i in range(nu):
    a=j*(nu+1)+i;fs.extend([(a,a+1,a+nu+2),(a,a+nu+2,a+nu+1)])
  append_mesh(vs,fs,lambda v:mix(p['hair'],(.27,.12,.055),.14+.12*math.sin(v[0]*430)),lambda v:[(2,clamp((v[1]/s-1.29)/.36)),(1,1-clamp((v[1]/s-1.29)/.36))])
 # Irises, pupils, eyebrow volumes. Small enough to remain in the socket.
 for side in ['e','d']:
  q=Vector(morph(model['landmarks']['olho_'+side],p));q.z-=.002*s
  ellipsoid(q,(.008*s,.0038*s,.002*s),(.65,.62,.54))
  ellipsoid(q+Vector((0,0,.0029*s)),(.0033*s,.0033*s,.0010*s),p['iris'])
  ellipsoid(q+Vector((0,0,.004*s)),(.0015*s,.0023*s,.0006*s),(.015,.013,.01))
  q=Vector(morph(model['landmarks']['sobrancelha_'+side],p));q.z-=.005*s
  ellipsoid(q,(.022*s,(.0036 if name=='Marley' else .0025)*s,.002*s),p['hair'])
 # Collars, shirt plackets and buttons are separate geometry, all attached to torso.
 if name in ['Josias','Amaric']:
  for y in [1.17,1.25,1.33,1.41]:
   q=Vector(morph((0,y,.125 if y<1.3 else .13),p));q.z+=p['belly']*.3
   ellipsoid(q,(.0035*s,.0035*s,.002*s),(.13,.12,.10),bone=1,segments=8,rings=6)
 # Blender native mesh, colors and armature, all available for manual refinement.
 me=bpy.data.meshes.new(name+'_Geometry');me.from_pydata([xyz(v) for v in verts],[],faces);me.update()
 ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
 attr=me.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
 for i,c in enumerate(colors):attr.data[i].color=(*[max(0,min(1,v))**2.2 for v in c[:3]],1)
 for poly in me.polygons:poly.use_smooth=True
 mat=bpy.data.materials.new(name+'_VertexPaint');mat.use_nodes=True
 nodes=mat.node_tree.nodes;bsdf=nodes.get('Principled BSDF');vcol=nodes.new('ShaderNodeVertexColor');vcol.layer_name='Color';mat.node_tree.links.new(vcol.outputs['Color'],bsdf.inputs['Base Color']);bsdf.inputs['Roughness'].default_value=.72
 ob.data.materials.append(mat)
 joints=[morph(model['juntas'][n],p) for n in NAMES]
 arm=bpy.data.armatures.new(name+'_Rig');rig=bpy.data.objects.new(name+'_Rig',arm);bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True)
 bpy.ops.object.mode_set(mode='EDIT')
 for i,n in enumerate(NAMES):
  b=arm.edit_bones.new(n);b.head=xyz(joints[i]);b.tail=Vector(b.head)+Vector((0,0,.045))
  if PARENTS[i]>=0:b.parent=arm.edit_bones[NAMES[PARENTS[i]]]
 bpy.ops.object.mode_set(mode='OBJECT');rig.show_in_front=True
 for n in NAMES:ob.vertex_groups.new(name=n)
 for i,ww in enumerate(skinweights):
  total=sum(w for _,w in ww) or 1
  for bi,w in ww:
   if w>0:ob.vertex_groups[bi].add([i],w/total,'REPLACE')
 mod=ob.modifiers.new('Skin_35_bones','ARMATURE');mod.object=rig;ob.parent=rig
 # Export runtime data from the actual authored Blender mesh (not a separate representation).
 me.calc_loop_triangles()
 normals=[(v.normal.x,v.normal.z,-v.normal.y) for v in me.vertices]
 triangles=[(t.vertices[0],t.vertices[2],t.vertices[1]) for t in me.loop_triangles]
 def enc(fmt,items):return base64.b64encode(b''.join(struct.pack('<'+fmt,*v) for v in items)).decode()
 def quantweights(ww):
  ww=sorted(ww,key=lambda v:-v[1])[:4];total=sum(w for _,w in ww)or 1
  vals=[round(w/total*255) for _,w in ww];vals[0]+=255-sum(vals)
  return [i for i,_ in ww]+[0]*(4-len(ww)),vals+[0]*(4-len(ww))
 bw=[quantweights(w) for w in skinweights]
 out=dict(names=NAMES,parents=PARENTS,joints=[dict(x=x,y=y,z=z) for x,y,z in joints],verts=len(verts),tris=len(triangles),
  pos=enc('hhh',[(round(x*1000),round(y*1000),round(z*1000))for x,y,z in verts]),
  nor=enc('bbb',[tuple(round(clamp(v,-1,1)*127)for v in n)for n in normals]),
  uv=enc('HH',[(round(clamp(u)*65535),round(clamp(1-v)*65535))for u,v in uv]),
  idx=enc('III',triangles),zonas=base64.b64encode(bytes(len(verts)*3)).decode(),
  colors=enc('BBBB',[tuple(round(clamp(v)*255)for v in c)for c in colors]),
  ossos=enc('BBBB',[w[0]for w in bw]),pesos=enc('BBBB',[w[1]for w in bw]))
 (RES/(name+'.json')).write_text(json.dumps(out,separators=(',',':')))
 # Preserve all editable parts and a standard interchange format per identity.
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=ob
 bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')))
 bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'.fbx')),use_selection=True,add_leaf_bones=False,bake_anim=False,axis_forward='-Z',axis_up='Y',use_mesh_modifiers=False)
 print('CHARACTER_EXPORTED',name,len(verts),len(triangles),flush=True)
 return dict(name=name,height=p['height'],vertices=len(verts),triangles=len(triangles),bones=35,source='Mint CC0 / Cinzas',editable=f'Art/Characters/{name}.blend',exchange=f'Art/Characters/{name}.fbx',runtime=f'Assets/Resources/Characters/{name}.json')
manifest=[make(n,p)for n,p in PROFILES.items()]
(OUT/'catalog.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
print('ALL_CHARACTERS_EXPORTED',flush=True)
