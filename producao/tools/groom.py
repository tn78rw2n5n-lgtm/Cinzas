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
        if old:edge-=front*(.34+.13*sin(a*2)**2)
        if woman:edge+=.02*front
        if dad:edge+=.17*front
        if name=='Marley':edge+=.18*max(cos(a-.52),0)**8
        edge+=.021*sin(17*a)+.015*sin(26*a+1.4)+.013*cos(a*33)
        b=edge*t
        dx=sin(a)*sin(b);dz=cos(a)*sin(b);dy=cos(b)
        volume=(6 if old else 6 if woman else 8 if dad else 10)+offset
        # Feather the undercoat into the temple and disrupt the outline of the curls.
        volume-=smooth((t-.76)/.24)*(1 if old else 7)
        volume+=sin(b)*(1.8*sin(9*a+3*b)+.8*cos(15*a-7*b))
        if dad:volume+=sin(18*a+5*b)*cos(21*b-2*a)*2.2*sin(b)
        return world(dx*(80+volume),129+(100+volume)*dy,-7+dz*(103+volume)),(dx,dy,dz)
    # Undercoat closes any gaps. The final contour comes from the individual strands.
    def base(u,v):
        pt,n=h(u*TAU,.99-.987*v,-2)
        return pt,tint(hair,.59+.16*sin(u*217+v*3)),2
    m.grid(96,23,base,cap=True)
    m.wrap(m.parts['Hair'],len(m.p),3 if dad else 2)
    # Short flyaways reveal the underlying texture rather than covering it with solid layers.
    for i in range(220 if not old else 120):
        a=i*2.39996+rng.uniform(-.075,.075)
        end=rng.uniform(.945,1.065) if i%3==0 else rng.uniform(.2,1.02)
        start=end-rng.uniform(.28,.65 if not dad else .36)
        width=rng.uniform(2.4,5.5) if not old else rng.uniform(2,4)
        arc=rng.uniform(.9,4 if not old else 1.6)
        sweep=(.82 if name=='Marley' else -.65 if woman else .4 if old else .12)*rng.uniform(.55,1.3)
        freq=rng.uniform(5,11);phase=rng.random()*TAU
        points=[];widths=[];normals=[]
        for j in range(11):
            t=j/10
            phi=a+sweep*t+(.155 if dad else .057)*sin(t*freq+phase)
            bump=arc*sin(pi*t)+(1.9 if not dad else 4.4)*cos(freq*t+phase)
            pt,n=h(phi,start+(end-start)*t,bump+.7)
            points.append(pt);normals.append(n);widths.append(scale*width*(.87+.13*sin(pi*t)))
        card(m,points,widths,normals,tint(hair,rng.uniform(.82,1.91)))
    if not old:
        for j in range(102):
            a=rng.uniform(-1.47,1.47)
            length=rng.uniform(.18,.32);sweep=rng.uniform(.07,.23)*(-1 if woman else 1)
            path=[];widths=[];normals=[]
            for k in range(6):
                t=k/5
                pt,n=h(a+sweep*(t-.6),.81+t*length,1+3*sin(pi*t)+1.85*sin(8*t+3*a))
                path.append(pt);normals.append(n);widths.append(3.8*scale)
            card(m,path,widths,normals,tint(hair,rng.uniform(.86,1.38)))
    if name=='Marley':
        # Longer swept locks taper down over the hairline.
        for j in range(106):
            root=rng.uniform(-1.58,.42)
            length=rng.uniform(.64,.97)
            path=[];normals=[];widths=[]
            for k in range(13):
                t=k/12
                a=root+length*smooth(t)+.054*sin(9*t+root)
                p,n=h(a,.34+.71*t,4+6*sin(t*pi)+2.9*cos(t*10+root*4))
                path.append(p);normals.append(n);widths.append(3.8*(1.15-.78*t*t))
            card(m,path,widths,normals,tint(hair,rng.uniform(.78,1.5)))
    if woman:
        for i in range(94):
            a=1.34+3.6*(i+.5)/94;length=rng.uniform(274,365)
            depth=rng.uniform(-4,10);phase=a*3+rng.uniform(-.62,.62)
            width=rng.uniform(9,23)
            path=[];widths=[];normals=[]
            for j in range(23):
                t=j/22
                x=sin(a)*(62+depth+50*t)+(4+9*t)*sin(t*13+phase)
                z=cos(a)*(99+depth)-8-109*smooth((t-.18)/.45)+9*cos(13*t+phase)
                path.append(world(x,182-length*t,z))
                widths.append(scale*width*(1-.48*t**4))
                normals.append((sin(a),.12,cos(a)-.15))
            card(m,path,widths,normals,tint(hair,rng.uniform(.81,1.68)))
