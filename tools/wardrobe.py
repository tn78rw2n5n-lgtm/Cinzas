from figure import *
from portrait import portrait

CAST={
    'Marley':dict(height=1900,shoulder=210,waist=148,depth=115,hip=174,skin='ab785c',hair='241b19',eye='696c3c',face=(1,.99,.94,31,1.12),shirt='444737',pants='39485a',shoes='60402d'),
    'Amaric':dict(height=1880,shoulder=212,waist=211,depth=159,hip=197,skin='915d46',hair='241e1b',eye='71452a',face=(1.1,1.085,1.015,33,1),shirt='73422e',pants='48413b',shoes='43291f'),
    'Marquise':dict(height=1580,shoulder=178,waist=153,depth=130,hip=198,skin='bb826a',hair='48231b',eye='607860',face=(1.0,1.04,.84,31,1.1),shirt='374844',pants='303b51',shoes='7d4533'),
    'Josias':dict(height=1700,shoulder=184,waist=153,depth=111,hip=160,skin='b98467',hair='a7a39d',eye='634431',face=(.95,.96,1.16,30,.82),shirt='495763',pants='615646',shoes='392922')
}

def build(name,p,shape):
    m=Mesh();joints=[None]*35
    skin,shirt,pants,shoe=[rgb(p[k]) for k in ('skin','shirt','pants','shoes')]
    sw,waist,depth,hip=[p[k] for k in ('shoulder','waist','depth','hip')]
    dad=name=='Amaric';old=name=='Josias';woman=name=='Marquise'
    # Shape and drape differ by person rather than scaling one torso in X.
    athlete=name=='Marley'
    chest=sw-(9 if athlete else 14 if old else 8); neck=44 if woman else 58 if dad else 51
    size=.92 if woman else 1.04 if dad else .97 if old else 1
    joints[:3]=[(0,912,0),(0,1080,-10),(0,1540,0)]
    def spine(pt):
        x,y,z=pt
        if y<950 and z>0:
            return pair(0,12 if x>0 else 9,.38*smooth((950-y)/85)*smooth(z/100)*smooth(abs(x)/64))
        return pair(0,1,smooth((y-947)/215))
    m.part('Neck')
    m.loft([(1410,0,0,84,69),(1480,0,-2,neck+4,neck-1),(1535,0,3,neck,neck),(1590,0,2,neck+4,neck+5),(1625,0,2,neck,neck)],skin,lambda pt:pair(1,2,smooth((pt[1]-1490)/95)))
    portrait(m,name,p,(0,1558,13 if not old else 26),1.068 if woman else 1.067 if dad else 1.036)
    m.part('Shirt')
    belly=36 if dad else 14 if old else 9
    # Draped cloth. The placket and piping follow the exact same surface as the shirt.
    rows=[(889,0,1,hip+15,depth+17),(901,0,1,hip+16,depth+18),(940,0,3,hip+9,depth+16),
          (985,0,10,hip+8,depth+15),(1020,0,belly,waist+10,depth+8),(1105,0,belly,waist+6,depth),
          (1190,0,11,(waist+chest)/2,depth+1),(1290,0,7,chest,145 if woman else 156 if dad else 130),
          (1355,0,2,chest+8,132 if not dad else 151),(1407,0,0,sw+5,116),(1445,0,0,sw-18,97),
          (1469,0,0,sw-62,78),(1490,0,-4,neck+18,neck+10),(1497,0,-4,neck+5,neck+1)]
    def fabric(pt,a,c):
        x,y,z=pt
        fold=sin(9*a+.008*y)*2.2+sin(17*a-.02*y)*1.5
        fold+=(4*sin(y*.102+3*sin(a*3))+2*cos(y*.19-4*sin(a)))*bell(y-980,70)
        fold*=smooth((1440-y)/165)
        front=max(0,cos(a))
        # Clavicles, ribcage, paired pectoral planes, waist tension and side seams.
        z+=front*(bell(y-1310,67)*(21 if woman else 12 if athlete else 6)*bell(abs(x)-73,63)
                  -5*bell(y-1230,36)*bell(x,116)+6*bell(y-1413,19)*bell(abs(x)-85,66))
        z-=(9 if woman else 4)*bell(y-1100,118)*max(0,-cos(a))
        fold+=3.4*sin(.082*y+6*sin(a*2+.4))*bell(y-1210,154)*abs(sin(a))**3
        fold+=2.5*bell(cos(a),.04)
        y-=bell(y-885,82)*(12*cos(a*2)+5*sin(a*3))

        drop=(38 if woman else 29)*smooth((y-1380)/110)*max(0,cos(a))**3
        col=tint(c,1+.018*fold)
        if name=='Marley':
            if 1280<y<1355:col=tint(col,.65)
            if 1328<y<1348 or 1293<y<1303:col=rgb('978e72')
        if dad:
            col=tint(col,.69+.13*math.cos(18*a)+.15*math.cos(y*.10))
            if cos(y*.10)>.82 or cos(18*a)>.91:col=blend(col,rgb('b59070'),.29)
        if woman:
            dot=bell(sin(a*15+y*.025),.38)*bell(sin(y*.088),.38)
            col=blend(col,rgb('d9bc85'),dot*.94)
        if old:
            col=tint(col,.91+.13*cos(a*45))
            if z>0:col=blend(col,rgb('838e88'),smooth(((y-1250)*.29-abs(x))/23))
        return (x+sin(a)*fold,y-drop,z+cos(a)*fold),col
    def surface(y,a,extra=0):
        _,z,w,d=interp(rows,y)
        return fabric(((w+extra)*sin(a),y,z+(d+extra)*cos(a)),a,shirt)[0]
    # UV panel from the front of the actual shirt. Back and sleeves retain fabric grain.
    m.garment={}
    tile=list(CAST).index(name)
    def textile(u,v):
        a=(u-.5)*TAU
        y=889+v*608
        pt=surface(y,a)
        front=max(0,cos(a))
        k=(.5+.397*sin(a)) if front>0 else (.5+.397*sin(a))
        if front<=0 and (old or dad):k=.18+.105*sin(a)
        if front<=0 and woman:k=.22+.12*sin(a)
        h=.025+v*(.896 if woman else .942)
        if front<=0:h=.033+v*.87
        m.garment[len(m.p)]=((tile%2+k)*.5,(1-tile//2+h)*.5)
        return pt,(1,1,1),spine(pt)
    m.grid(88,70,textile,cap=True)
    seam=len(m.p)
    for h,r,c,w in [(1491,6,tint(shirt,.66),1),(1483,2,tint(shirt,1.15),1),(896,1.5,tint(shirt,.76),0)]:
        m.line([surface(h,i*TAU/80,1) for i in range(81)],r,c,w)
    if old or dad:
        for s in [-1,1]:
            def collar(u,v):
                a=s*(.05+.65*u+.23*v)
                y=1496-14*u-v*(74-54*u)
                return surface(y,a,8+7*v),tint(shirt,1.14-.12*u),1
            m.grid(14,10,collar,False,flip=s>0)
    m.wrap(seam,len(m.p),0)
    # The left and right trouser panels share their inseam and rise continuously to the waist.
    m.part('Trousers')
    weld={}
    for s,arm,leg,finger in [(-1,3,9,15),(1,6,12,25)]:
        sx=sw-6
        el=sw+(49 if dad or woman else 34 if old else 39)
        wx=max(hip+55,sw+(68 if dad else 52))
        bulk=1.09 if athlete else 1.15 if dad else .97 if woman else .94
        wrist=(s*wx,872,46)
        joints[arm:arm+3]=[(s*sx,1413,-1),(s*el,1126,-12),wrist]
        def armw(pt):
            y=pt[1]
            if y>1200:
                attachment=smooth((abs(pt[0])-sx+66)/84)
                return pair(1,arm,1-(1-attachment)*smooth((y-1285)/134))
            if y>960:return pair(arm,arm+1,smooth((1180-y)/112))
            return pair(arm+1,arm+2,smooth((912-y)/58))
        m.part('Arm.'+str(s))
        def path(rows):
            return [(h,s*x,z,w*size,d*size) for h,x,z,w,d in rows]
        armrows=path([(865,wx,46,16,28),(891,wx,44,19,32),(930,wx-3,34,24,33),
              (991,(wx+el)/2,18,34,42),(1054,el+(wx-el)*.24,4,41,49),(1100,el+2,-8,38,46),(1129,el,-12,37,44),
              (1162,el-3,-9,42,47),(1230,el-13,2,48,56),(1320,el-26,1,42,52),(1396,sx,0,40,48)])
        def forearm(pt,a,c):
            x,y,z=pt
            flex=(bulk-1)*smooth((y-870)/105)
            radius=1+flex+.072*sin(2*a+.006*y)*bell(y-1020,78)
            centre,depth,_,_=interp(armrows,y)
            x=centre+(x-centre)*radius
            z=depth+(z-depth)*radius+2.7*bell(y-1097,27)*cos(a)
            occlusion=1-.12*bell(y-1125,18)*max(0,cos(a))-.07*max(0,-s*sin(a))
            # Skin under the fabric terminates inside the hem, even when the elbow bends.
            taper=1-.51*smooth((y-hem+3)/55)
            return (centre+(x-centre)*taper,y,depth+(z-depth)*taper),tint(c,occlusion+.02*cos(a*5))
        hem=1112 if old else 1135 if woman else 1204 if dad else 1255
        armrows=[r for r in armrows if r[0]<hem+54]+[(hem+55,*interp(armrows,hem+55))]
        m.loft(armrows,skin,armw,32,3,forearm)
        sleeve=path([(hem,el-(hem-1125)*.15,-2,60,69),(hem+12,el-(hem-1125)*.15,-2,61,70),
            (hem+24,el-(hem-1125)*.15,-2,58,67),(1325,sw,0,61,78),(1380,sx,0,65,86),
            (1420,sx-7,0,62,75),(1445,sx-18,0,46,56),(1461,sx-38,0,16,22)])
        sleeve_start=len(m.p)
        def drape(pt,a,c):
            x,y,z=pt
            cx,cz,_,_=interp(sleeve,y)
            t=smooth((y-hem)/(1461-hem))
            gather=1.9*sin(9*a+.03*y)+1.4*sin(y*.14+sin(a)*3)
            width=1+(bulk-1)*.82*(1-t)
            x=cx+(x-cx)*width+sin(a)*gather
            z=cz+(z-cz)*width+cos(a)*gather
            y+=s*sin(a)*(-12+6*t)
            c=tint(c,(.72 if pt[1]<hem+12 else 1)+gather*.025)
            if dad:c=tint(c,.69+.13*cos(8*a)+.15*cos(y*.10))
            if old:c=tint(c,.86+.1*cos(a*17))
            return (x,y,z),c
        m.loft(sleeve,shirt,armw,40,5,drape)
        m.wrap(sleeve_start,len(m.p),0)
        if name=='Marley' and s<0:
            band=rgb('271d1a')
            m.loft(path([(907,wx-2,39,25,36),(931,wx-4,33,28,38)]),band,arm+1,20,1)
            m.oval((-wx-24,920,38),(6,19,19),rgb('857961'),arm+1)
            m.oval((-wx-28,920,38),(4,16,16),rgb('202321'),arm+1)
        hand(m,shape,wrist,s,size,skin,arm+2,finger,joints)
        m.part('Leg.'+str(s))
        legx=hip*.54
        joints[leg:leg+3]=[(s*legx,912,0),(s*106,486,14),(s*116,86,-3)]
        def legw(pt):
            y=pt[1]
            if y>770:return pair(leg,0,smooth((y-820)/156))
            if y>215:return pair(leg+1,leg,smooth((y-416)/142))
            return pair(leg+2,leg+1,smooth((y-76)/82))
        # A single bifurcating surface avoids an overlapping pelvis and two cylinder caps.
        width=.93 if woman else 1.07 if old or dad else 1
        profile=[(92,115,0,54*width,58),(105,115,-1,54*width,58),(132,115,1,52*width,57),
            (167,114,-1,49*width,55),(238,113,-9,52*width,62),(341,109,-10,66*width,76),
            (425,106,5,60*width,65),(496,105,12,61*width,71),(565,103,7,69*width,78),
            (670,99,6,hip*.44,96),(771,hip*.514,5,hip*.487,107),(801,hip*.5,1,hip*.50,109),
            (878,hip*.50,0,hip*.50,115),(953,hip*.50,0,hip*.50,112)]
        def panel(u,v):
            a=(u*2-.5)*pi
            y=92+v*861
            cx,cz,rx,rz=interp(profile,y)
            join=smooth((y-791)/103)
            x=(cx+sin(a)*rx)*(1-join)+hip*sin(pi*u)*join
            z=(cz+cos(a)*rz)*(1-join)+(cos(pi*u)*121-7)*join
            wave=sin(5*a+y*.009)*1.6+sin(y*.111+4*sin(2*a))*4*(bell(y-462,48)+bell(y-165,73))
            wave+=3.1*sin(y*.108+.053*x)*bell(y-805,75)*max(cos(a),0)
            x+=wave*sin(a)*smooth(x/55)
            z+=wave*cos(a)*smooth(x/55)
            x=max(x,0)
            seam=smooth(1-x/45)*smooth((y-765)/46)
            weight=legw((x,y,z))
            if seam:
                blendleg=smooth((y-820)/156)
                weight=[(0,blendleg),(leg,(1-blendleg)*(1-.5*seam)),(21-leg,(1-blendleg)*.5*seam)]
            tone=.98+wave*.02-.2*bell(u-.5,.013)-.13*bell(x,8)*join
            tone+=.11*bell(y-492,84)*max(cos(a),0)
            if y<106:tone*=.79
            return (s*x,y,z),tint(pants,tone),weight
        m.grid(49,92,panel,False,flip=s<0)
        first=m.parts['Leg.'+str(s)]
        for j in range(92):
            a=first+j*49;b=a+48
            if abs(m.p[a][2]-m.p[b][2])<.01:weld[b]=a
            if s>0 and abs(m.p[a][0])<.01:
                for pt in [a,b]:weld[pt]=m.parts['Leg.-1']+pt-first
        for j in range(1,47):
            m.faces.append((first,first+j+1,first+j) if s>0 else (first,first+j,first+j+1))
        m.wrap(m.parts['Leg.'+str(s)],len(m.p),1)
        m.part('Shoe.'+str(s))
        def toe(pt,a,c):
            x,y,z=pt
            return (x+s*max(0,z)*.09,y,z),c
        sole=rgb('c8b998') if name=='Marley' else rgb('2c2421')
        m.loft([(0,s*116,55,54,128),(6,s*116,55,57,131),(19,s*116,55,57,132),(24,s*116,55,55,130)],sole,leg+2,32,1,toe)
        m.loft([(20,s*116,55,54,130),(44,s*116,55,53,127),(59,s*116,49,51,119),
            (72,s*116,25,49,92),(100,s*116,0,43,67),(127,s*116,-7,38,53)],shoe,leg+2,32,3,toe)
        for i in range(4):
            m.line([(s*116+j*9+s*8,72+i*7-j*j*.65,115-i*12) for j in range(-3,4)],2.1,tint(sole,1.3),leg+2)
    def remap(i):
        while i in weld:i=weld[i]
        return i
    m.faces=[tuple(remap(i) for i in face) for face in m.faces]
    # Trapezius and shoulder line. Keep all face and hand dimensions rigid.
    def stance(pt):
        x,y,z=pt
        return (x,y+(30-11*smooth((abs(x)-110)/112))*smooth((y-1010)/370)*(1-smooth((y-1498)/50)),z)
    m.p=[stance(pt) if not m.parts['Face']<=i<m.parts['Shirt'] else pt for i,pt in enumerate(m.p)]
    joints=[stance(pt) for pt in joints]
    # Remove coincident seam vertices, keeping all per-vertex attributes in lockstep.
    keep=[i for i in range(len(m.p)) if i not in weld];ids={j:i for i,j in enumerate(keep)}
    for field in ('p','colors','weights'):
        seq=getattr(m,field);setattr(m,field,[seq[i] for i in keep])
    for field in ('detail_uv','card_uv','face_uv','garment','coverage'):
        setattr(m,field,{ids[k]:v for k,v in getattr(m,field).items() if k in ids})
    m.parts={label:ids[j] for label,j in m.parts.items()}
    m.faces=[tuple(ids[i] for i in face) for face in m.faces]
    factor=p['height']/max(pt[1] for pt in m.p)
    m.p=[tuple(x*factor for x in pt) for pt in m.p]
    return m,[tuple(x*factor for x in pt) for pt in joints]
