"""Original figure construction in millimetres. X lateral, Y height, Z anterior."""
import bpy, math, random
from math import pi, sin, cos, exp, sqrt, atan2
from mathutils import Vector as V
TAU = 2*pi
def sat(t):return min(1,max(t,0))
def smooth(t):
    t=sat(t)
    return t*t*(3-2*t)
def bell(x,w):return exp(-(x/w)**2)
def tint(c,t):return tuple(sat(v*t) for v in c)
def blend(a,b,t):return tuple(x+(y-x)*sat(t) for x,y in zip(a,b))
def rgb(h):return tuple(v/255 for v in bytes.fromhex(h))
def xyz(p):return (p[0]*.001,-p[2]*.001,p[1]*.001)
def pair(a,b,t):
    t=sat(t)
    if t<=0:return a
    if t>=1:return b
    return [(a,1-t),(b,t)]
def interp(rows,y):
    if y<=rows[0][0]:return rows[0][1:]
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        if y>b[0]:continue
        m=rows[max(0,i-1)];n=rows[min(len(rows)-1,i+2)]
        d=b[0]-a[0];t=(y-a[0])/d
        return [x+(z-x)*smooth(t)+d*t*(1-t)*((1-t)*(z-m[k])/(b[0]-m[0])-t*(n[k]-x)/(n[0]-a[0])) for k,(x,z) in enumerate(zip(a,b)) if k]
    return rows[-1][1:]

class Mesh:
    def __init__(self):
        self.p=[];self.faces=[];self.colors=[];self.weights=[];self.parts={};self.detail_uv={}
    def wrap(self,first,last,fabric):
        # Project within one quadrant. Front and back use mirrored coordinates to hide seams.
        verts=self.p[first:last]
        x0=min(p[0] for p in verts);x1=max(p[0] for p in verts)
        y0=min(p[1] for p in verts);y1=max(p[1] for p in verts)
        for i,(x,y,z) in enumerate(verts,first):
            u=(x-x0)/(x1-x0);v=(y-y0)/(y1-y0)
            self.detail_uv[i]=(.012+u*.476+(fabric%2)*.5,.012+v*.476+(fabric//2)*.5)
    def part(self,label):self.parts[label]=len(self.p)
    def point(self,p,color,w):
        self.p.append(tuple(p));self.colors.append(color);self.weights.append([(w,1)] if isinstance(w,int) else w)
        return len(self.p)-1
    def grid(self,cols,rows,f,loop=True,cap=False,flip=False):
        start=len(self.p)
        for j in range(rows):
            for i in range(cols):
                self.point(*f(i/(cols if loop else cols-1),j/(rows-1)))
        for j in range(rows-1):
            for i in range(cols if loop else cols-1):
                a=start+j*cols+i;b=start+j*cols+(i+1)%cols
                q=(a,b,b+cols,a+cols)
                self.faces.append(q[::-1] if flip else q)
        if cap:
            for k in [0,1]:
                ring=tuple(range(start+k*(rows-1)*cols,start+k*(rows-1)*cols+cols))
                self.faces.append(ring if bool(k)!=flip else ring[::-1])
    def oval(self,c,r,col,w,n=16,m=10):
        def f(u,v):
            a=u*TAU;l=(v-.5)*3.12
            return (c[0]+r[0]*cos(l)*sin(a),c[1]+r[1]*sin(l),c[2]+r[2]*cos(l)*cos(a)),col,w
        self.grid(n,m,f,cap=True)
    def line(self,path,r,col,w,sides=7):
        pts=[V(p) for p in path];basis=[];ref=V((0,0,1))
        for j,p in enumerate(pts):
            t=(pts[min(len(pts)-1,j+1)]-pts[max(0,j-1)]).normalized()
            if abs(t.dot(ref))>.97:ref=V((1,0,0))
            b=t.cross(ref).normalized();ref=b.cross(t).normalized()
            basis.append((b,ref))
        def f(u,v):
            j=round(v*(len(path)-1));b,ref=basis[j]
            rad=r[j] if isinstance(r,list) else r
            return pts[j]+rad*(b*sin(TAU*u)+ref*cos(TAU*u)),col,w
        self.grid(sides,len(path),f,cap=True)
    def loft(self,rows,col,weight,n=32,sub=2,adjust=None):
        # height, centre X, centre Z, half width, half depth
        def f(u,v):
            q=v*(len(rows)-1);j=min(int(q),len(rows)-2)
            y=rows[j][0]+(rows[j+1][0]-rows[j][0])*(q-j)
            x,z,rx,rz=interp(rows,y);a=TAU*u
            p=(x+rx*sin(a),y,z+rz*cos(a))
            c=col
            if adjust:p,c=adjust(p,a,c)
            return p,c,weight(p) if callable(weight) else weight
        self.grid(n,(len(rows)-1)*sub+1,f,cap=True)

def hand_shape():
    """Relaxed right hand. Voxel union joins the webbing and then retopologizes the skin."""
    m=Mesh();c=(1,1,1)
    m.loft([(-110,-5,2,3,6),(-99,-3,3,13,29),(-88,0,1,16,40),(-70,1,0,17,42),(-46,0,0,17,40),(-24,0,0,17,33),(-8,0,0,17,29),(2,0,0,17,28),(14,0,-1,16,26)],c,0)
    # Slight fan, progressively more flexion toward the little finger.
    nails=[];axes=[]
    for i,(z,length,r,curve) in enumerate([(30,82,10.3,14),(10,90,10.4,19),(-10,83,9.6,25),(-29,67,8.6,29)]):
        base=-82+(i==3)*8
        path=[];rows=[]
        for t,k in [(0,1.13),(.18,.99),(.39,.92),(.48,.96),(.58,.82),(.74,.81),(.81,.74),(.9,.76),(.96,.61),(.995,.3),(1,.06)]:
            x=1+4*sin(t*pi)-curve*t*t
            y=base-length*t+(curve**2/90)*t*t
            p=(x,y,z+(1.5-i)*5*t)
            path.append(p);rows.append((y,x,p[2],r*k*1.04,r*k*.91))
        m.loft(rows[::-1],c,0,16)
        axes.append([path[1],path[4],path[-1]])
        nails.append((path[6],path[9],r))
    thumb=[(-114,-34,56,1,1),(-111,-34,56,8,7),(-105,-33,55,10,10),(-92,-32,54,11,11),(-82,-31,52,12,12),(-65,-26,46,13,14),(-52,-19,38,17,17),(-37,-10,28,18,16),(-21,-4,22,13,10),(-11,0,17,4,4)]
    m.loft(thumb,c,0,20);axes.insert(0,[(-16,-45,33),(-30,-82,52),(-34,-114,56)])
    me=bpy.data.meshes.new('Hand sculpt');me.from_pydata([xyz(p) for p in m.p],[],m.faces);me.update()
    ob=bpy.data.objects.new('Hand sculpt',me);bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active=ob;ob.select_set(True)
    me.remesh_voxel_size=.0015
    bpy.ops.object.voxel_remesh()
    sm=ob.modifiers.new('Palm smoothing','SMOOTH');sm.iterations=6;sm.factor=.65
    dec=ob.modifiers.new('Topology','DECIMATE');dec.ratio=.065
    bpy.ops.object.convert(target='MESH')
    p=[(v.co.x*1000,v.co.z*1000,-v.co.y*1000) for v in ob.data.vertices]
    faces=[tuple(f.vertices) for f in ob.data.polygons]
    bpy.data.objects.remove(ob,do_unlink=True)
    return p,faces,axes,nails

def hand(m,shape,origin,s,size,skin,wrist,first,joints):
    verts,faces,axes,nails=shape
    def world(p):return (origin[0]+s*p[0]*size,origin[1]+p[1]*size,origin[2]+p[2]*size)
    for k,(a,b,_) in enumerate(axes):
        joints[first+2*k]=world(a);joints[first+2*k+1]=world(b)
    m.part('Hand.'+str(s))
    start=len(m.p)
    for x,y,z in verts:
        finger=0 if x<-17 and z>24 else min(4,max(1,round((30-z)/21)+1))
        a,b,end=axes[finger]
        root=first+2*finger
        w=pair(wrist,root,smooth((a[1]+9-y)/20))
        if y<b[1]+8:w=pair(root,root+1,smooth((b[1]+8-y)/16))
        flush=smooth((-y-95)/60)*.18
        color=blend(skin,rgb('bc6551'),flush)
        m.point(world((x,y,z)),tint(color,1+.05*sin(z*.34)*bell(y+65,25)),w)
    m.faces.extend(tuple(start+i for i in (face if s>0 else face[::-1])) for face in faces)
    nail=blend(skin,rgb('efb2a4'),.5)
    for i,(a,b,r) in enumerate(nails):
        def patch(u,v):
            t=(u-.5)*2
            p=V(a).lerp(V(b),v*.78+.04)
            p.x+=r*(.86-.24*t*t-.19*v*v)
            p.z+=r*.55*t*(.87+.13*sin(pi*v))
            return world(p),nail,first+2*i+3
        m.grid(7,6,patch,False,flip=s<0)
    m.oval(world((-33,-101,63)),(5.8*size,7*size,1.2*size),nail,first+1,12,6)
