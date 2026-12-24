"""Tapered, overlapping hair cards with a shared procedural strand mask."""
from figure import *
import numpy as np

def make_mask(path):
    # Linear strand coverage and scattering variation, tiled only across each lock.
    rng=np.random.default_rng(3381)
    y,x=np.mgrid[0:512,0:512]/511.
    coverage=np.zeros_like(x);tone=np.zeros_like(x)
    for i in range(112):
        u=(i+rng.random())/112
        root=rng.uniform(-.07,.09);tip=rng.uniform(.66,1.10)-.17*abs(2*u-1)
        center=u+.018*np.sin(y*6+rng.normal(0,.32))+.016*y*rng.normal()
        d=(x-center)/rng.uniform(.002,.008)
        stroke=np.exp(-d*d)*np.clip((tip-y)*14,0,1)*np.clip((y-root)*22,0,1)
        coverage=np.maximum(coverage,stroke)
        tone+=stroke*rng.uniform(.1,.82)
    a=np.clip(coverage*1.95,0,1)*np.clip(np.sin(np.pi*x)*4,0,1)
    value=np.clip(.38+.55*tone+.1*np.sin(9*y+x),.3,1)
    layer=bpy.data.images.new('Cinzas_Fios',512,512,alpha=True)
    layer.pixels.foreach_set(np.stack((value,value,value,a),axis=2).astype(np.float32).ravel())
    layer.filepath_raw=str(path);layer.file_format='PNG';layer.save();layer.pack()
    return layer

def card(m,points,widths,normal,col,bone=2):
    pts=[V(p) for p in points];start=len(m.p)
    if not hasattr(m,'card_uv'):m.card_uv={}
    for j,p in enumerate(pts):
        direction=pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]
        n=V(normal[j]).normalized()
        right=direction.cross(n).normalized()
        for k in [-1,0,1]:
            m.card_uv[len(m.p)]=((k+1)*.5,j/(len(pts)-1))
            m.point(p+right*widths[j]*k-n*(k*k)*widths[j]*.14,col,bone)
        if j:
            for k in range(2):
                a=start+(j-1)*3+k;m.faces.append((a,a+1,a+4,a+3))

def groom(m,name,world,hair,scale,rng):
    old=name=='Josias';dad=name=='Amaric';woman=name=='Marquise'
    def h(a,t,offset=0):
        # Semi-ellipsoidal scalp; the temples recede independently of the fringe.
        front=max(cos(a),0)
        edge=1.69-.72*front**.59+.37*max(-cos(a),0)
        if old:edge-=front*(.33+.19*sin(a*2)**2)
        if woman:edge-=.11*front
        if dad:edge-=.11*front
        if name=='Marley':edge+=.18*max(cos(a-.52),0)**8
        b=edge*t
        dx=sin(a)*sin(b);dz=cos(a)*sin(b);dy=cos(b)
        volume=(3 if old else 10 if woman else 8 if dad else 14)+offset
        return world(dx*(80+volume),129+(100+volume)*dy,-7+dz*(103+volume)),(dx,dy,dz)
    # Undercoat closes any gaps. The final contour comes from the individual strands.
    def base(u,v):
        pt,n=h(u*TAU,.99-.987*v,-2)
        return pt,tint(hair,.59+.16*sin(u*217+v*3)),2
    m.grid(96,23,base,cap=True)
    for i in range(385 if not old else 260):
        a=i*2.39996+rng.uniform(-.075,.075)
        end=rng.uniform(.945,1.04) if i%3==0 else rng.uniform(.2,1.02)
        start=end-rng.uniform(.28,.65 if not dad else .36)
        width=rng.uniform(5,11) if not old else rng.uniform(4,8)
        arc=rng.uniform(.9,4 if not old else 1.6)
        sweep=(.82 if name=='Marley' else -.65 if woman else .4 if old else .12)*rng.uniform(.55,1.3)
        freq=rng.uniform(4,7);phase=rng.random()*TAU
        points=[];widths=[];normals=[]
        for j in range(9):
            t=j/8
            phi=a+sweep*t+(.095 if dad else .022)*sin(t*freq+phase)
            bump=arc*sin(pi*t)+(.95 if not dad else 3.1)*sin(freq*t+phase)
            pt,n=h(phi,start+(end-start)*t,bump+1.5)
            points.append(pt);normals.append(n);widths.append(scale*width*(.87+.13*sin(pi*t)))
        card(m,points,widths,normals,tint(hair,rng.uniform(.82,1.91)))
    if woman:
        for i in range(143):
            a=1.34+3.6*(i+.5)/143;length=rng.uniform(274,365)
            depth=rng.uniform(-4,10);phase=a*3+rng.uniform(-.62,.62)
            width=rng.uniform(9,23)
            path=[];widths=[];normals=[]
            for j in range(17):
                t=j/16
                x=sin(a)*(62+depth+50*t)+9*sin(t*12+phase)
                z=cos(a)*(99+depth)-8-109*smooth((t-.18)/.45)+6*sin(16*t+phase)
                path.append(world(x,182-length*t,z))
                widths.append(scale*width*(1-.48*t**4))
                normals.append((sin(a),.12,cos(a)-.15))
            card(m,path,widths,normals,tint(hair,rng.uniform(.81,1.68)))
