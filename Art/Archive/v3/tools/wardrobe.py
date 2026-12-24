from figure import *
from portrait import portrait

CAST={
    'Marley':dict(height=1900,shoulder=205,waist=159,depth=115,hip=170,skin='ab785c',hair='241b19',eye='696c3c',face=(1,.99,.94,31,1.12),shirt='293f38',pants='39485a',shoes='60402d'),
    'Amaric':dict(height=1880,shoulder=216,waist=202,depth=159,hip=197,skin='915d46',hair='241e1b',eye='71452a',face=(1.1,1.085,1.015,33,1),shirt='73422e',pants='48413b',shoes='43291f'),
    'Marquise':dict(height=1580,shoulder=186,waist=166,depth=130,hip=195,skin='bb826a',hair='48231b',eye='607860',face=(1.0,1.04,.84,31,1.1),shirt='225248',pants='303b51',shoes='7d4533'),
    'Josias':dict(height=1700,shoulder=188,waist=149,depth=111,hip=160,skin='b98467',hair='a7a39d',eye='634431',face=(.95,.96,1.16,30,.82),shirt='495763',pants='615646',shoes='392922')
}

def build(name,p,shape):
    m=Mesh();joints=[None]*35
    skin,shirt,pants,shoe=[rgb(p[k]) for k in ('skin','shirt','pants','shoes')]
    sw,waist,depth,hip=[p[k] for k in ('shoulder','waist','depth','hip')]
    dad=name=='Amaric';old=name=='Josias';woman=name=='Marquise'
    chest=sw-13; neck=44 if woman else 58 if dad else 51
    size=.92 if woman else 1.04 if dad else .97 if old else 1
    joints[:3]=[(0,912,0),(0,1080,-10),(0,1540,0)]
    def spine(pt):return pair(0,1,smooth((pt[1]-947)/215))
    m.part('Neck')
    m.loft([(1410,0,0,84,69),(1480,0,-2,neck+4,neck-1),(1535,0,3,neck,neck),(1590,0,2,neck+4,neck+5),(1625,0,2,neck,neck)],skin,lambda pt:pair(1,2,smooth((pt[1]-1490)/95)))
    portrait(m,name,p,(0,1558,13 if not old else 26),1.068 if woman else 1.067 if dad else 1.036)
    m.part('Shirt')
    belly=27 if dad else 9
    # Draped cloth. The placket and piping follow the exact same surface as the shirt.
    rows=[(921,0,5,hip+12,depth+21),(933,0,5,hip+12,depth+23),(951,0,6,hip+7,depth+17),
          (985,0,10,hip+8,depth+15),(1020,0,belly,waist+10,depth+8),(1105,0,belly,waist+6,depth),
          (1190,0,11,(waist+chest)/2,depth+1),(1290,0,7,chest,145 if woman else 156 if dad else 130),
          (1355,0,2,chest+8,132 if not dad else 151),(1407,0,0,sw+5,116),(1445,0,0,sw-18,97),
          (1469,0,0,sw-62,78),(1490,0,-4,neck+18,neck+10),(1497,0,-4,neck+5,neck+1)]
    def fabric(pt,a,c):
        x,y,z=pt
        fold=sin(9*a+.008*y)*2.2+sin(17*a-.02*y)*1.5
        fold+=(4*sin(y*.102+3*sin(a*3))+2*cos(y*.19-4*sin(a)))*bell(y-980,70)
        fold*=smooth((1440-y)/165)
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
    m.loft(rows,shirt,spine,100,7,fabric)
    for h,r,c,w in [(1491,6,tint(shirt,.66),1),(1483,2,tint(shirt,1.15),1),(930,1.7,tint(shirt,.76),0)]:
        m.line([surface(h,i*TAU/80,1) for i in range(81)],r,c,w)
    if old or dad:
        for s in [-1,1]:
            def collar(u,v):
                a=s*(.05+.65*u+.23*v)
                y=1496-14*u-v*(74-54*u)
                return surface(y,a,8+7*v),tint(shirt,1.14-.12*u),1
            m.grid(14,10,collar,False,flip=s>0)
        for s in [-1,1]:
            m.line([surface(y,s*.065,1) for y in range(1180 if dad else 950,1481,10)],1.6,tint(shirt,.68),1)
        for y in range(1210 if dad else 965,1460,79):
            m.oval(surface(y,0,4),(5,5,2.3),rgb('d7cba8'),spine((0,y,0)),12,6)
    # Waistband and seat, entirely under the bottom of the shirt.
    m.wrap(m.parts['Shirt'],len(m.p),0)
    m.part('Trousers')
    m.loft([(828,0,-6,72,44),(861,0,-6,hip-29,94),(907,0,-5,hip,112),(947,0,0,hip,114),(1000,0,0,hip-15,105)],pants,0,40)
    m.wrap(m.parts["Trousers"],len(m.p),1)
    for s,arm,leg,finger in [(-1,3,9,15),(1,6,12,25)]:
        sx=sw-8;el=sw+33;wx=sw+53
        wrist=(s*wx,872,46)
        joints[arm:arm+3]=[(s*sx,1413,-1),(s*el,1126,-12),wrist]
        def armw(pt):
            y=pt[1]
            if y>1200:return pair(1,arm,.64+.36*smooth((1440-y)/105))
            if y>960:return pair(arm,arm+1,smooth((1180-y)/112))
            return pair(arm+1,arm+2,smooth((912-y)/58))
        m.part('Arm.'+str(s))
        def path(rows):
            return [(h,s*x,z,w*size,d*size) for h,x,z,w,d in rows]
        armrows=path([(865,wx,46,16,28),(891,wx,44,19,32),(930,wx-3,34,24,33),
              (991,wx-9,18,34,42),(1054,el+4,4,41,49),(1100,el+2,-8,38,46),(1129,el,-12,37,44),
              (1162,el-3,-9,42,47),(1230,el-13,2,48,56),(1320,el-26,1,42,52),(1396,sx,0,40,48)])
        m.loft(armrows,skin,armw,28)
        hem=1083 if old or woman else 1204 if dad else 1247
        sleeve=path([(hem,el-(hem-1125)*.15,-2,60,69),(hem+12,el-(hem-1125)*.15,-2,61,70),
            (hem+24,el-(hem-1125)*.15,-2,58,67),(1325,sw,0,61,78),(1380,sx,0,65,86),
            (1420,sx-7,0,62,75),(1445,sx-18,0,46,56),(1461,sx-38,0,16,22)])
        sleeve_start=len(m.p)
        m.loft(sleeve,shirt,armw,36,3,lambda pt,a,c:(pt,tint(c,.79 if pt[1]<hem+13 else 1+.054*sin(a*9+pt[1]*.02))))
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
        def denim(pt,a,c):
            x,y,z=pt
            wave=sin(5*a+y*.009)*1.6+sin(y*.118+4*sin(2*a))*4*(bell(y-462,48)+bell(y-165,73))
            shade=.98+wave*.02-.19*bell(sin(a-s*pi/2),.093)
            return (x+wave*sin(a),y,z+wave*cos(a)),tint(c,shade)
        m.loft([(95,s*116,0,55,58),(109,s*116,-1,56,59),(132,s*116,1,54,57),
            (166,s*114,-1,52,55),(235,s*113,-8,54,61),(335,s*110,-7,64,74),
            (430,s*108,6,61,66),(493,s*106,12,63,73),(560,s*105,9,68,76),
            (675,s*101,8,hip*.45,90),(768,s*96,6,hip*.5,104),(830,s*legx,0,hip*.54,110),
            (896,s*legx,-1,hip*.536,115),(942,s*legx,-1,hip*.5,94)],pants,legw,36,4,denim)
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
    # Trapezius and shoulder line. Keep all face and hand dimensions rigid.
    def stance(pt):
        x,y,z=pt
        return (x,y+32*smooth((y-1010)/370)*(1-smooth((y-1498)/50)),z)
    m.p=[stance(pt) if not m.parts['Face']<=i<m.parts['Shirt'] else pt for i,pt in enumerate(m.p)]
    joints=[stance(pt) for pt in joints]
    factor=p['height']/max(pt[1] for pt in m.p)
    m.p=[tuple(x*factor for x in pt) for pt in m.p]
    return m,[tuple(x*factor for x in pt) for pt in joints]
