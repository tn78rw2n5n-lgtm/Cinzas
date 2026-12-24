"""Head profiles, facial anatomy and groom. Dimensions in mm relative to chin."""
from figure import *

def portrait(m,name,p,origin,scale):
    rng=random.Random(name)
    woman=name=='Marquise';old=name=='Josias';dad=name=='Amaric'
    skin,hair,eye=[rgb(p[k]) for k in ('skin','hair','eye')]
    jaw,cheek,bridge,space,lip=p['face']
    m.part('Face')
    def world(x,y,z):
        return (scale*x,origin[1]+scale*y,origin[2]+scale*z)
    sections=[(-4,6,58,52),(0,24,76,27),(11,40*jaw,87,3),(26,53*jaw,86,-28),
        (42,63*jaw,86,-55),(66,69*cheek,84,-79),(91,73*cheek,85,-94),
        (110,74,83,-100),(130,76,87,-102),(152,77,87,-98),(178,73,80,-85),
        (198,63,65,-72),(217,42,41,-47),(226,18,13,-25),(228,1,-5,-7)]
    def detail(x,y):
        u=abs(x);dx=u-space
        # Malar plane, chin, orbital rim and socket.
        z=6*bell(u-42,19)*bell(y-89,18)-8*bell(dx,20)*bell(y-109,11)
        z+=5*bell(dx,23)*bell(y-125,9)+3*bell(x,29)*bell(y-43,19)
        z-=3*bell(x,16)*bell(y-24,4)+2*bell(u-48,17)*bell(y-57,19)
        z+=1.3*bell(u-4,2.5)*bell(y-54,7)
        # Nose, alar folds, philtrum and nasolabial line.
        z+=bridge*(15*bell(x,11)*bell(y-94,28)+23*bell(x,11)*bell(y-76,10)+8*bell(x,6)*bell(y-67,6))
        z+=12*bell(u-12,6)*bell(y-70,6)
        z-=(2.2 if old or dad else .8)*bell(u-19-(65-y)*.38,3)*bell(y-49,18)
        if old:
            z-=sum(.65*bell(y-v-1.3*cos(.09*x),1.25)*bell(x,52) for v in [140,148,157])
            z+=2*bell(dx,16)*bell(y-99,3)
        return z
    def front(x,y):
        rx,f,b=interp(sections,y)
        t=sqrt(max(0,1-(x/rx)**2))
        return (f+b)/2+(f-b)/2*t**.77+detail(x,y)*smooth(t*3)
    def surf(x,y,d=0):return world(x,y,front(x,y)+d)
    def beard(x,y):
        if woman:return 0
        if name=='Marley':return smooth((27-y)/7)*smooth((20-abs(x))/6)
        top=24+53*smooth((abs(x)-21)/45)
        return smooth((top-y)/10)*smooth((y+4)/9)
    def head(u,v):
        # Denser samples on the anterior hemisphere.
        a=(u-.5)*TAU;a-=.53*sin(a)
        y=-4+v*232;rx,f,b=interp(sections,y)
        x=sin(a)*rx;t=cos(a)
        z=front(x,y) if t>=0 else (f+b)/2+(f-b)*.5*t
        col=skin
        if t>0:
            flush=bell(abs(x)-44,18)*bell(y-84,17)+.45*bell(x,20)*bell(y-73,9)
            col=blend(col,rgb('ba5349'),.16*flush)
            shadow=.16*bell(abs(x)-space,20)*bell(y-110,10)+.15*bell(x,18)*bell(y-64,4)
            col=tint(col,1-shadow)
            roots=blend(hair,rgb('817975'),.73*bell(y-12,18) if dad else 0)
            col=blend(col,roots,beard(x,y)*.84)
            if not woman:col=blend(col,tint(hair,.9),.67*bell(y-52+abs(x)*.25,4.8)*smooth((27-abs(x))/4))
            if old:
                col=tint(col,1-.17*bell(y-98,3)*bell(abs(x)-space,17)-.12*bell(abs(x)-20-(67-y)*.35,2)*bell(y-48,20))
                for v in [140,148,157]:col=tint(col,1-.105*bell(y-v-1.3*cos(.09*x),1.5))

        return world(x,y,z),col,2
    m.grid(112,105,head,cap=True)
    dark=tint(skin,.39);liner=rgb('39231f')
    def trace(xy,r,c,depth=.9,sides=6):
        m.line([surf(x,y,depth) for x,y in xy],r*scale,c,2,sides)
    for s in (-1,1):
        # Helix and concha.
        m.oval(world(s*75,101,-1),(11*scale,30*scale,15*scale),tint(skin,.97),2)
        m.oval(world(s*78,102,11),(6*scale,17*scale,3*scale),tint(skin,.73),2)
        m.line([world(s*(76+8*cos(i*.25)),102+24*sin(i*.25),8) for i in range(-5,18)],2.9*scale,skin,2)
        trace([(s*(6+i*.95),66+1.6*sin(i*.39)) for i in range(9)],1.2,dark,1.4)
        # Eye surface is bounded by the eyelid curves, including the iris.
        def eye_pt(t,v):
            x=s*(space+14*t)
            y=110+1.15*t+(1-t*t)*(-3.5+v*(9.1 if woman else 8.25))
            z=front(x,y)+1.35+(1-t*t)*(3.2+sin(v*pi)*1.2)
            return x,y,z
        def eye_patch(u,v):
            x,y,z=eye_pt((u-.5)*1.999,v);r=math.hypot(abs(x)-space,y-111.3)
            color=blend(rgb('d7c3ae'),rgb('382a1f'),smooth((6.25-r)*3))
            color=blend(color,eye,smooth((5.4-r)*3))
            color=blend(color,rgb('180f0e'),smooth((2.8-r)*4))
            return world(x,y,z),tint(color,.72+.28*sin(pi*v)),2
        m.grid(36,13,eye_patch,False,flip=s<0)
        m.oval(surf(s*space-1.75,112.6,6.35),(.62*scale,)*3,rgb('e4d9c2'),2,8,6)
        for top in [0,1]:
            def lid(u,v):
                x,y,z=eye_pt(u*2-1,top)
                h=y+(1 if top else -1)*v*(5-2*abs(2*u-1))
                return world(x,h,(1-v)*z+v*front(x,h)+sin(pi*v)*1.2),tint(skin,.87+.13*v),2
            m.grid(22,5,lid,False,flip=(s<0)==bool(top))
            m.line([world(*eye_pt(i/10-1,top)) for i in range(21)],(.59 if top else .23)*scale,liner if top else tint(skin,.68),2)
        trace([(s*(space+13*t),116.5+1.3*t-4*t*t) for t in [i/10 for i in range(-9,11)]],.44,tint(skin,.62),1.6)
        for i in range(32):
            t=i/31;x=s*(space-20+41*t);y=125+5*sin(pi*t)-2*t+rng.uniform(-1.2,1.2)
            trace([(x,y),(x+3*s,y+2.7-3*t),(x+6*s,y+3.8-6*t)],(.65 if woman else 1.0)*(1-.55*t),tint(hair,rng.uniform(.48,.98)),1.7,4)
    # Lip contours and corners.
    def mouth(t):return 40+2.3*t*t+1.1*bell(t,.18)-(2.8*t*t if old else 0)
    for upper in [False,True]:
        def patch(u,v):
            t=2*u-1;x=t*25
            y=mouth(t)+v*lip*(1-t*t)*((5+2*bell(abs(t)-.27,.2)) if upper else -7)
            c=blend(skin,rgb('aa3841' if woman else '853b34'),.57 if upper else .42)
            return surf(x,y,.65+(1-t*t)*(3.1+sin(pi*v)*1.85)*(1-v*v)),c,2
        m.grid(38,7,patch,False,flip=not upper)
    m.line([surf(i,mouth(i/25),.85+3.25*(1-(i/25)**2)) for i in range(-25,26)],.56*scale,dark,2)

    from groom import groom,card
    m.part('Hair')
    if not woman:
        for i in range(205 if dad or old else 65):
            x=rng.uniform(-1,1)*(63 if dad or old else 19)
            y=rng.uniform(6,65 if dad or old else 25)
            if abs(x)>interp(sections,y)[0]-3 or beard(x,y)<.34:continue
            c=tint(hair,rng.uniform(.92,1.16))
            if dad and rng.random()<.78*bell(y-12,19):c=rgb('716762')
            length=rng.uniform(5,10 if dad else 8)
            path=[surf(x*(1-.10*t),y-length*t,1.1+.85*t) for t in [0,.33,.66,1]]
            card(m,path,[5,6,5,4],[(x/50,-.32,1)]*4,c)
        for s in [-1,1]:
            for i in range(18):
                x=s*rng.uniform(1,21);y=55-abs(x)*.24+rng.uniform(-1,1)
                card(m,[surf(x+s*t*5,y-7*t,1+t*2.5) for t in [0,.5,1]],[2.2,3,3],[(0,0,1)]*3,tint(hair,rng.uniform(.8,1.4)))
    groom(m,name,world,hair,scale,rng)
