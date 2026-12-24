"""Sculpt a continuous head with eyelids, orbital rims, alar folds and lips.
Landmarks in pixels on the original 1254-square Family atlas."""
from figure import *
from groom import groom
# nose centre, eye height, nostril line, lip seam, chin, interpupillary half width
FEATURES={'Marley':(323,276,369,443,567,80),'Amaric':(946,263,350,427,594,84),
          'Marquise':(324,899,997,1074,1197,81),'Josias':(947,888,994,1075,1204,85)}

def portrait(m,name,p,origin,scale):
    rng=random.Random(name)
    woman=name=='Marquise';old=name=='Josias';dad=name=='Amaric'
    skin,hair=rgb(p['skin']),rgb(p['hair'])
    jaw,cheek,bridge,space,lip=p['face']
    cx,cy,nostril,mouth,chin,half=FEATURES[name]
    m.part('Face');m.face_uv={};m.coverage={}
    def world(x,y,z):return (scale*x,origin[1]+scale*y,origin[2]+scale*z)
    sections=[(-4,4,58,56),(0,22,75,29),(10,37*jaw,88,5),(24,52*jaw,88,-24),
        (42,62*jaw,87,-55),(68,68*cheek,85,-81),(91,72*cheek,85,-94),
        (110,75,84,-101),(128,76,88,-101),(152,77,87,-98),(178,72,79,-88),
        (198,62,63,-71),(217,42,41,-47),(226,18,13,-25),(228,1,-5,-7)]
    def head(u,v):
        a=(u-.5)*TAU;a-=.48*sin(a)
        y=-4+v*232;rx,f,b=interp(sections,y)
        x=sin(a)*rx;t=cos(a);w=abs(x);dx=w-space
        # Continuous surface carries the entire facial albedo. No detached eye or lip pieces.
        z=(f+b)*.5+(f-b)*.5*(t**.79 if t>0 else t)
        detail=6*bell(w-42,18)*bell(y-87,19)-7*bell(dx,22)*bell(y-110,13)
        detail+=5*bell(dx,22)*bell(y-125,8)+4*bell(x,26)*bell(y-43,17)
        detail+=5.1*bell(dx,12)*bell(y-110,6)-1.8*bell(dx,14)*bell(y-117,1.85)
        detail+=2.5*bell(dx,15)*bell(y-101,3)
        detail-=4*bell(x,17)*bell(y-26,4)+(4 if old else 1.7)*bell(w-47,17)*bell(y-58,19)
        detail+=bridge*(14*bell(x,10)*bell(y-95,28)+18*bell(x,11)*bell(y-76,10)+7*bell(x,6)*bell(y-67,6))
        detail+=10*bell(w-12,6)*bell(y-71,6)-3*bell(w-10,3.2)*bell(y-67,2)
        detail-=(2.65 if old or dad else 1.2)*bell(w-19-(67-y)*.38,3)*bell(y-50,19)
        detail+=1.3*bell(w-4,2)*bell(y-55,6)+lip*bell(x,22)*(3.8*bell(y-46,4)+5*bell(y-36,4)-1.7*bell(y-41,2))
        if old:detail+=sum(-.58*bell(y-h-1.2*cos(x*.09),1.4)*bell(x,45) for h in [140,148,157])
        z+=smooth(t*2.5)*detail
        tex_y=interp([(-4,chin+6),(0,chin),(41,mouth),(67,nostril),(110,cy),(150,cy-105),(228,cy-293)],y)[0]
        # Compress across the temples, then fade into the side plane before the ears.
        k=half/space
        tx=cx+x*k*(1-.065*smooth((w-46)/26))
        ty=tex_y+1.4*bell(x-26,15)
        col=skin
        if not woman and name!='Marley' and t>0:
            col=blend(skin,tint(hair,.78),smooth((54-y+.55*(w-44))/14)*smooth(t*4)*.86)
        coverage=smooth((t-.1)/.4)*smooth((y+4)/11)*smooth((209-y)/26)
        i=len(m.p);m.coverage[i]=coverage
        m.face_uv[i]=(max(.002,min(.998,tx/1254)),max(.502 if cy<620 else .002,min(.998 if cy<620 else .498,1-ty/1254)))
        return world(x,y,z),col,2
    m.grid(96,98,head,cap=True)
    m.part('Ears')
    for s in (-1,1):
        m.oval(world(s*74,100,-1),(11*scale,30*scale,15*scale),tint(skin,.92),2)
        m.oval(world(s*78,102,11),(6*scale,17*scale,3*scale),tint(skin,.62),2)
        m.line([world(s*(76+8*cos(i*.25)),102+24*sin(i*.25),8) for i in range(-5,18)],2.9*scale,skin,2)
        if woman:
            m.oval(world(s*78,79,9),(3,3,3),rgb('d7ac62'),2)
    m.part('Hair')
    groom(m,name,world,hair,scale,rng)
