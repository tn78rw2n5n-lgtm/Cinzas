"""Procedural diffuse paint layers for the Blender mesh. Dimensions in mm."""
import numpy as np, bpy
from math import pi
def tile(root,name,pixels):
    h,w=pixels.shape[:2]
    im=bpy.data.images.new(name,width=w,height=h,alpha=False)
    a=np.ones((h,w,4),dtype=np.float32)
    a[:,:,:3]=np.clip(pixels/255,0,1)
    im.pixels.foreach_set(a.ravel()); im.update()
    im.filepath_raw=str(root/'Texturas'/(name+'.png'));im.file_format='PNG'
    im.save();im.pack();return im
def face(root):
    # Latitude lines keyed to the mesh, features painted in local polar coordinates.
    v,u=np.mgrid[0:256,0:256]/255
    theta=(u-.5)*2*pi
    x=theta*71;y=v*332-92;d=np.abs(x);a=d-31
    rng=np.random.default_rng(41)
    noise=rng.normal(0,1,x.shape)
    def g(t,w):return np.exp(-(t/w)**2)
    def ramp(t):return np.clip(t,0,1)
    c=np.zeros((*x.shape,3))+[183,129,96]
    def shade(l):
        c[:]+=l[:,:,None]*[1,.935,.83]
    def fill(mask,rgb):
        t=ramp(mask)[:,:,None];c[:]=c*(1-t)+t*rgb
    shade(noise*5+6*np.sin(.17*y+.08*x)*np.sin(.08*y-.18*x))
    shade(7*g(d,50)*g(y-145,33)+14*g(x,28)*g(y-10,19)-18*g(y+5,12)*g(d,62))
    shade(-22*g(d-85,26)*g(y-95,80)-18*g(d-63,15)*g(y-52,20))
    shade(17*g(d-48,22)*g(y-84,13)-13*g(d-41,23)*g(y-65,13))
    fill(.15*g(y-75,19)*g(d-47,21),[179,70,52])
    # Under the jaw, nape and sternocleidomastoids.
    k=ramp((2-y)/8)
    shade(k*(-38*g(y+7,38)*g(d,86)-13*g(d-37+.42*y,9)+13*g(d-47+.39*y,9)))
    shade(-19*g(y-52,42)*g(d-125,32))
    shade(-16*g(y-63,50)*g(d-72,14)+14*g(d-22,10)*g(y-77,14))
    shade(8*g(d-38-.34*y,6)*g(y+55,26)-11*g(d-46-.37*y,8)*g(y+46,25))
    # Orbit and lid.
    shade(-67*g(a,24)*g(y-111,14)-25*g(a,20)*g(y-100,9))
    shade(14*g(a,17)*g(y-96,4)+12*g(a,26)*g(y-133,8))
    top=106+6.1*(1-(a/15)**2)+.063*a
    bottom=106-3.8*(1-(a/15)**2)+.063*a
    shade(-32*g(y-top-4,1.4)*g(a,14)+9*g(y-top-2,1.5)*g(a,15))
    eye=ramp((top-y+.5)*1.5)*ramp((y-bottom+.7)*1.8)*ramp(16-d*0-np.abs(a))
    fill(eye,[166,151,131]);r=np.hypot(a,y-107)
    fill(eye*ramp(6.5-r),[43,35,25]);fill(eye*ramp(5.1-r),[83,74,42])
    fill(eye*ramp(4.7-r)*g(y-104,1.5),[157,130,67])
    fill(eye*ramp(3.2-r),[22,20,18]);fill(eye*g(x-32*np.sign(x)+2,1.02)*g(y-108,1.1),[246,234,201])
    fill(g(y-top,1.2)*ramp(17-np.abs(a)),[33,22,17])
    shade(-25*g(y-bottom,1.1)*g(a,13))
    brow=124+.18*a-.024*np.maximum(a-5,0)**2
    w=4.3-.062*a+.59*noise
    fill(ramp((w-np.abs(y-brow)+1.6)/2)*ramp((d-7)/10)*ramp((61-d)/7),[34,24,21])
    shade(5*g(y-brow,3)*g(a,22)*np.sin(2.3*d-.89*y))
    # Nose and philtrum
    shade(-25*g(d-9,4)*g(y-92,21)+19*g(x,6)*g(y-92,19))
    shade(24*g(x,7)*g(y-72,5)-37*g(x,14)*g(y-64,4))
    shade(-22*g(d-16,2)*g(y-70,6)+7*g(d-12,5)*g(y-72,3))
    fill(g(d-10,4.2)*g(y-66,1.9),[45,23,16])
    shade(-16*g(x,3)*g(y-56,6)-13*g(d-17-(64-y)*.43,4)*g(y-56,13))
    # Full lips. Thin moustache and separated strip of beard.
    lip=42-.002*d*d-.9*g(x,3)
    upper=lip+6+1.6*g(d-6,4)-.013*d*d
    lower=lip-8+.016*d*d
    fill(ramp(upper-y+.6)*ramp(y-lip+.6)*ramp(25-d),[116,60,49])
    fill(ramp(lip-y+.5)*ramp(y-lower+.8)*ramp(24-d),[167,89,72])
    shade(17*g(y-38,1.6)*g(x,13)-34*g(y-31,3)*g(x,16))
    fill(g(y-lip,1.05)*ramp(26-d),[55,26,20])
    mo=54-.008*d*d+1*g(d-10,7)
    fill(ramp((3.24+noise*.54-np.abs(y-mo))/1.8)*(.65+.35*ramp(d/5))*ramp((32-d)/6),[39,26,20])
    fill(g(x,7)*g(y-28,4)*.8,[51,32,24])
    width=14+10*g(y,10)-3*g(y-18,6)+noise*1.3
    goatee=ramp((width-d+2)/3)*ramp((25-y+noise*1.6)/5)*ramp((y+9)/7)
    fill(goatee,[34,26,21]);shade(goatee*(noise*6+7*np.sin(x*1.8+y*.23)))
    # Cropped temples fade into black hair, with no sideburn on the cheek.
    hairline=np.interp(d,[0,54,78,89,105,128,148,194,227],[167,160,135,101,127,103,65,45,42])
    fill(ramp((y-hairline+noise*2)/13),[26,23,23])
    shade(ramp((y-hairline)/30)*(noise*5+3*np.sin(2*x+.21*y)))
    return tile(root,'Marley',c)
def aux(root):
    y,x=np.mgrid[0:256,0:256]/255
    rng=np.random.default_rng(27)
    n=rng.normal(0,1,x.shape)
    k=x+.045*np.sin(y*7+x*13)+.06*np.sin(y*4+x*5)
    level=8*np.sin(45*k)+4*np.sin(120*k)+3*np.cos(335*k)+2*n
    level+=19*np.exp(-((y-.46-.07*np.sin(8*x))/.15)**2)
    hair=np.array([19,17,18])+level[:,:,None]*[.95,.92,1.02]
    return tile(root,'Ondas',hair)
def limb(root):
    v,u=np.mgrid[0:128,0:128]/127
    def g(t,w):return np.exp(-(t/w)**2)
    rng=np.random.default_rng(11)
    z=805+530*(v-.03)/.95
    inner=np.cos(2*pi*u); outer=np.sin(2*pi*u)
    shade=3*rng.normal(size=v.shape)-28*g(z-1320,43)
    # The crease and the tip of the elbow occupy opposite sides of the arm.
    shade-=21*g(z-1178+7*outer,8)*np.maximum(inner,0)**4
    shade-=9*g(z-1175,26)*np.maximum(inner,0)**2
    shade-=11*g(z-1165,15)*np.maximum(-inner,0)**3
    shade+=9*g(z-1105,74)*np.maximum(.67*inner+.74*outer,0)**4
    shade-=8*g(z-1078,90)*g(outer-.23-(z-1050)*.002,.22)*np.maximum(inner,0)
    shade-=7*g(z-910,8)*np.maximum(-outer,0)
    shade+=7*g(z-982,74)*g(outer-.84,.13)
    return tile(root,'Bracos',np.array([180,126,91])+shade[:,:,None]*[1,.95,.88])
