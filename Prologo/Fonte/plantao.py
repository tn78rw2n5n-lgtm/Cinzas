# Imagens de cobertura fictícias. O mar e os navios fazem parte do arquivo 3D.
grupo=col('00 • Plantão • Oceano Atlântico')
for a,b in [('mar','355a70'),('crista','638087'),('casco','6b7679'),('ponte','979d9a'),('linha agua','313e46'),('radar','c0c4b9'),('vigia','1a3541')]:
    material(a,b)
random.seed(41)
def fragata(x,y,f,a):
    global base
    base=T((x+21,y,0))@R(a)@Matrix.Scale(f,4)
    V=[];F=[]
    perf=[(-3.26,.337,.387),(-2.29,.457,.389),(-.67,.449,.426),(1.45,.427,.449),(2.41,.355,.50),(3.20,.13,.616),(3.51,.012,.73)]
    for k,(xx,w,z) in enumerate(perf):
        V.extend([(xx*.92,-w*.77,-.106),(xx,-w,z),(xx,w,z),(xx*.92,w*.77,-.106)])
        if k:
            j=k*4
            for h in range(4):
                F.append((j+h-4,j+h,j+(h+1)%4,j-4+(h+1)%4))
    mesh('Fragata • costado',V,F+[(0,1,2,3),(27,26,25,24)],'casco')
    for sig in [-1,1]:
        for j in range(len(perf)-1):
            xx,w,z=perf[j];x2,w2,z2=perf[j+1]
            barra('linha agua',(xx*.952,sig*w*.83,.019),(x2*.952,sig*w2*.83,.019),.022)
            barra('ponte',(xx,sig*w,z+.057),(x2,sig*w2,z2+.057),.009)
            for k in range(4):
                r=k*.25;t=xx+(x2-xx)*r;u=sig*(w+(w2-w)*r);h=z+(z2-z)*r
                barra('ponte',(t,u,h),(t,u,h+.063),.007)
        for k in range(4):
            box('vigia',(-1.21+.129*k,sig*.33,.64),(.081,.04,.047),.003)
        for k in range(6):box('vigia',(.63+.122*k,sig*.303,.961),(.083,.019,.074),.001)
    box('casco',(-.195,0,.488),(3.76,.746,.18),.053)
    box('ponte',(-1.48,0,.654),(1.21,.653,.354),.055)
    box('casco',(.549,0,.684),(1.936,.662,.33),.037)
    box('ponte',(.879,0,.934),(1.016,.587,.256),.03)
    box('casco',(.892,0,1.079),(1.066,.681,.056))
    for j in range(-2,3):box('vigia',(1.391,.105*j,.963),(.021,.083,.069))
    for j in [-1,1]:
        for k in range(3):
            lat('casco',(-.568+k*.141,j*.193,.755),.078,.53,9,R(-26,'Y'))
        barra('grafite',(-.59,.19*j,.958),(-.397,.19*j,.958),.039)
    box('casco',(-.297,0,.935),(.366,.411,.491),.068)
    box('linha agua',(-.297,0,1.165),(.37,.419,.102),.045)
    for u,w,h in [(.549,.17,1.958),(-1.468,.115,1.597)]:
        for q in [-1,1]:
            barra('ponte',(u+w*q,-w,.78),(u,0,h),.021)
            barra('ponte',(u+w*q,w,.78),(u,0,h),.021)
            barra('grafite',(u,.301*q,h-.35),(u,0,h-.56),.012)
        box('casco',(u,0,h-.35),(.204,.812,.036))
        box('radar',(u,0,h-.137),(.156,.554,.111),.017,31)
        lat('linha agua',(u,0,h+.06),.018,.384)
        lat('led',(u,0,h+.252),.024,.047)
    torneado('ponte',(2.132,0,.483),[(.226,0),(.197,.147),(.103,.237)],10)
    barra('linha agua',(2.201,0,.642),(2.812,0,.764),.026)
    for i in [1.51,.182,-1.588]:
        lat('janela',(i,-.343,.611),.023,.033,9,R(90,'X'))
    for h in [-1,1]:
        barra('marfim',(-2.891,.21*h,.41),(-2.21,.21*h,.41),.014)
        barra('crista',(-3.17,.326*h,.038),(-6.2,.739*h,.022),.035)
fragata(0,0,1,4)
fragata(-5.83,4.22,.83,14)
fragata(4.92,7.18,.87,1)
base=T((21,0,0))
Vf=[(u*4,w*4,-.18) for w in range(-4,26) for u in range(-25,26)]
mesh('Linha do horizonte',Vf,[(j-52,j-51,j,j-1) for j in range(52,len(Vf)) if j%51],'mar')
V=[];F=[]
for j in range(113):
    for i in range(111):
        xx=i*.365-20;yy=j*.229-11
        V.append((xx+random.uniform(-.075,.075),yy,.023*sin(yy*14+xx*3.85)+random.uniform(-.041,.041)))
        if j and i:
            q=j*111+i;F.extend([(q-112,q-111,q),(q-112,q,q-1)])
mar=mesh('Ondulação',V,F,'mar')
mar.location.y=.02;mar.keyframe_insert('location',frame=1)
mar.location.y=-1.22;mar.keyframe_insert('location',frame=193)
mar['oceano']=True
light((18,2.6,5.3),919,(1,.624,.325),5,(21,0,0),'Plantão • sol')
light((23,-5,4.2),653,(.4,.58,1),6,(21,0,0),'Plantão • céu')
base=I

