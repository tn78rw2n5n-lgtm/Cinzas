import bpy,sys,ctypes as C,numpy as np,time
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
d=Path(args[0]);out=d/args[1];out.mkdir(exist_ok=True)
W=int(args[2]);H=W*9//16
lib=C.CDLL(str(d/'previa.so'))
lib.draw.argtypes=[C.c_int,C.c_int,C.c_void_p,C.c_void_p,C.c_int,C.c_char_p,C.c_int]
lib.draw.restype=None
lib.mat_add.argtypes=[C.c_int,C.c_int,C.c_float,C.c_void_p];lib.mat_add.restype=None
slots={}
def tex(m):
    if m in slots:return slots[m]
    val=len(slots);slots[m]=val
    color=[.1]*3;im=None;e=0
    if m:
        color=m.diffuse_color[:3]
        if m.use_nodes:
            nodes=m.node_tree.nodes
            bs=next((k for k in nodes if k.type=='BSDF_PRINCIPLED'),None)
            if bs:
                src=bs.inputs['Base Color']
                color=src.default_value[:3]
                e=bs.inputs['Emission Strength'].default_value if any(bs.inputs['Emission Color'].default_value[:3]) or bs.inputs['Emission Color'].is_linked else 0
                if src.is_linked:
                    n=src.links[0].from_node
                    if n.type=='TEX_IMAGE':im=n.image
                    else:im=next((k.image for k in nodes if k.type=='TEX_IMAGE' and k.image and k.image.colorspace_settings.name=='sRGB'),None)
    if im and im.size[0]>1:
        w,h=im.size
        arr=np.empty(w*h*4,'f');im.pixels.foreach_get(arr)
        step=max(1,w//1024)
        pic=np.ascontiguousarray(np.clip(arr.reshape(h,w,4)[::step,::step,:3]*255+.5,0,255),dtype='uint8')
    else:pic=(np.array(color).reshape(1,1,3)**(1/2.2)*255).astype('uint8')
    lib.mat_add(pic.shape[1],pic.shape[0],e,pic.ctypes.data)
    return val
c=bpy.context.scene
def readmesh(o,graph,olda=None):
    go=o.evaluated_get(graph)
    m=go.data
    def get(src,name,num,typ='f'):
        a=np.empty(len(src)*num,dtype=typ)
        src.foreach_get(name,a)
        return a.reshape(-1,num)
    if olda is None:
        tri=get(m.loop_triangles,'loops',3,'i').ravel()
        if not len(tri):return None
        ids=get(m.loops,'vertex_index',1,'i').ravel()[tri]
        ar=np.empty((len(tri),9),'f')
        if len(m.uv_layers):
            ar[:,6:8]=get(m.uv_layers.active.data,'uv',2)[tri]
        else:ar[:,6:8]=0
        matlist=np.array([tex(mm) for mm in m.materials] or [tex(None)])
        ar[:,8]=matlist[np.repeat(get(m.loop_triangles,'material_index',1,'i'),3)]
    else:ar,tri,ids=olda
    a=np.array(go.matrix_world,dtype='f')
    ar[:,:3]=(get(m.vertices,'co',3)@a[:3,:3].T+a[:3,3])[ids]
    if o.get('interprete'):
        ar[:,3:6]=(get(m.vertices,'normal',3)@a[:3,:3].T)[ids]
    else:
        ar[:,3:6]=(get(m.corner_normals,'vector',3)@a[:3,:3].T)[tri]
    return ar,tri,ids
def frs(s):
    for j in s.split(','):
        if '-' in j:
            a,b=j.split('-');yield from range(int(a),int(b)+1)
        else:yield int(j)
secs=time.perf_counter()
stats={};actors={}
for idx,f in enumerate(frs(args[3])):
    c.frame_set(f)
    graph=bpy.context.evaluated_depsgraph_get()
    cam=c.camera;mat=cam.matrix_world
    mode=2 if f<=192 else 1 if f<=334 else 0
    if mode not in stats:
        # Filtragem por cômodo e por intérprete.
        scene=[];casts={}
        for o in c.objects:
            if o.type!='MESH' or o.hide_render:continue
            if o.get('oceano') and mode==2:
                casts[o]=readmesh(o,graph)
                continue
            if o.get('interprete'):
                if mode==0 or (mode==1 and o['interprete']=='M'):
                    casts[o]=readmesh(o,graph)
                continue
            name=o.users_collection[0].name
            if mode==2 and 'Plantão' not in name:continue
            if mode!=2 and 'Plantão' in name:continue
            if mode==0 and ('Sala' in name or o.matrix_world.translation.x>4):continue
            if mode==1 and ('Copa' in name or o.matrix_world.translation.x<4):continue
            y=readmesh(o,graph)
            if y:scene.append(y[0])
        stats[mode]=np.concatenate(scene) if scene else np.empty((0,9),'f')
        actors[mode]=casts
        print('SET',mode,len(stats[mode])//3,'triangulos',len(casts),'malhas animadas',len(slots),'materiais',flush=True)
    layer=[stats[mode]]
    for obj,old in actors[mode].items():
        if old:layer.append(readmesh(obj,graph,old)[0])
    tri=np.concatenate(layer)
    a=mat.to_3x3()
    par=np.array([*mat.translation,*a.col[0],*a.col[1],*(-a.col[2]),cam.data.dof.focus_distance,cam.data.lens],dtype='f')
    lib.draw(W,H,par.ctypes.data,tri.ctypes.data,len(tri),str(out/('%04d.jpg'%f)).encode(),mode)
    if idx%24==0:print('ANIMAÇÃO',f,round(time.perf_counter()-secs,2),flush=True)
print('FINAL',idx+1,round(time.perf_counter()-secs,2))
