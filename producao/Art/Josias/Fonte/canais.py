"""Cores, textura dos pelos e costuras do traje. Entrada em centímetros e UVs nativos."""
from pathlib import Path
import sys,cv2,numpy as np

src,out,geo=map(Path,sys.argv[1:4])
out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(18871)

def sat(x):
    return np.clip(x,0,1)
def faixa(x,a,b):
    q=sat((x-a)/(b-a))
    return q*q*(3-2*q)
def mistura(a,b,m):
    return a+(b-a)*m[...,None]
def ruido(forma,sy=1,sx=1):
    h,w=forma
    r=rng.standard_normal((max(1,int(h/sy)),max(1,int(w/sx)))).astype('f')
    return cv2.resize(r,(w,h),interpolation=cv2.INTER_CUBIC)
def salvar(nome,cor):
    assert cv2.imwrite(str(out/nome),np.uint8(np.clip(np.rint(cor),0,255)),[cv2.IMWRITE_PNG_COMPRESSION,3])
def superficie(parte,h,w):
    mapa=np.zeros((h,w,3),'f')
    for tri in np.load(geo/(parte+'.npy')):
        uv=tri[:,3:]*[w,-h]+[-.5,h-.5]
        x0,y0=np.maximum(np.floor(uv.min(0)).astype(int)-1,0)
        x1,y1=np.minimum(np.ceil(uv.max(0)).astype(int)+2,[w,h])
        mat=np.c_[uv,np.ones(3)]
        if abs(np.linalg.det(mat))<1.e-7:continue
        ys,xs=np.mgrid[y0:y1,x0:x1]
        b=np.stack([xs,ys,np.ones_like(xs)],axis=-1)@np.linalg.inv(mat)
        ok=(b.min(2)>=-1.e-6)
        mapa[y0:y1,x0:x1][ok]=b[ok]@tri[:,:3]
    # Estende as bordas da estampa até os texels de margem do UV.
    mask=(mapa[:,:,1]==0).astype('uint8')
    dist,idx=cv2.distanceTransformWithLabels(mask,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    mapa[mask==1]=mapa[mask==0][idx[mask==1]-1]
    return mapa.transpose(2,0,1)


import shutil,math
cv2.setNumThreads(4)
base=src/'Marley-NPC'/'Fonte'/'Mapas'
familia=src/'Amaric'/'Fonte'/'Mapas'
def ler(p):
    ar=cv2.imread(str(p),cv2.IMREAD_COLOR)
    if ar is None:raise FileNotFoundError(p)
    return ar.astype('f')
def fundir(cor,x,y,z,masc=1):
    altura=np.interp(z,[-12,-8.25,-7.31,-4.77,-1.72,1.20,3.78,5.21,5.72,8],
                          [167.44,167.44,167.32,167.07,166.16,164.34,161.97,161.12,160.78,160.78])
    m=faixa(abs(y-altura),1.85,.23)*faixa(abs(x),7.23,6.43)*masc
    ruido_fino=cor-cv2.GaussianBlur(cor,(0,0),1.67)
    tez=np.array([86.,110.,153.])+ruido_fino*.73
    return mistura(cor,tez,m)
def rosto(alb):
    a=cv2.resize(alb,(2048,1024),interpolation=cv2.INTER_CUBIC)
    h,w=a.shape[:2]
    x,y,z=superficie('head2',h,w)
    v,u=(np.indices((h,w),dtype='f')+.5)*.5
    d=abs(u-512)
    ax=abs(x)
    # Registro anatômico entre a fotografia de textura do atlas e o UV do NPC.
    atlas=ler(src/'Textures'/'Family.png')
    py=np.interp(y,[160,162,163.2,164.5,165.92,166.65,167.29,168.94,169.59,170.25,172.2,173.80,174.57,175.91,178,182,184.6,188],
                   [1228,1204,1187,1154,1099,1075,1054,1011,993,975,934,888,869,848,790,707,647,632]).astype('f')
    centro=faixa(ax,3.4,.7)
    sx=23.9+1.4*faixa(y,171,167)-2.55*faixa(ax,4.6,8.25)
    sx-=2.0*centro*np.exp(-((y-170)/1.25)**2)
    px=946.4+x*sx
    heranca=cv2.remap(atlas,px.astype('f'),py,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
    # Orelhas, nuca e laterais ficam no UV de origem.
    pele=a*[1.105,1.076,1.043]
    # Unificar a tez na costura de materiais e dessaturar de leve as orelhas.
    lisas=cv2.GaussianBlur(pele,(0,0),6.1)
    pele=mistura(pele,pele-lisas+np.array([90.,114.,156.]),faixa(y,169.,165.8)*faixa(z,6.1,1.))
    pele=mistura(pele,pele*.74+pele.mean(2)[...,None]*.26,faixa(ax,8.02,8.6))
    mapa=faixa(z,1.72,5.45)*faixa(y,161.45,162.74)*faixa(y,184.65,182.65)*faixa(ax,8.13,6.36)
    mapa*=1-.54*faixa(ax,5.35,7.1)*faixa(y,175.,177.9)
    foto=heranca*[1.01,1,1.01]
    cor=mistura(pele,foto,mapa)
    r=ruido((h,w))
    m=ruido((h,w),2,2)
    fios=ruido((h,w),6,1.3)
    mescla=ruido((h,w),9,5)
    # Completar a barba em torno da mandíbula, incluindo a parte inferior do queixo.
    bordo=np.interp(d,[0,34,58,74,97,138,164,204,226],[428,426,412,397,388,350,318,283,231])
    pelo=faixa(v-bordo+4*fios+4*m+3*r,-8,13)*faixa(d,231,206)*faixa(z,1.4,3.6)*faixa(v,501,473)
    pelo*=np.maximum(faixa(d,65,147),faixa(v,426,465))
    pelo=np.maximum(pelo,faixa(ax,6.5,7.5)*faixa(z,.45,1.8)*faixa(z,5.65,3.28)*faixa(y,169,173)*faixa(y,178,175))
    s=28*z+4*np.sin(.94*y+z*.71)+18*ax+8*y
    ruido_fibra=rng.normal(0,1,(160,2048)).astype('f')
    gris=cv2.remap(ruido_fibra,(s-900).astype('f'),((y-156)*4.6).astype('f'),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT)
    tom=105+14*fios+8*m+10*r+5*mescla+23*gris
    cor=mistura(cor,tom[...,None]*[.966,1,1.061],pelo*.706)
    # Base rarefeita sob os planos de cabelo. As entradas seguem a curvatura do crânio.
    borda=np.interp(z,[-15,-9.2,-6.5,-4,-2,0,2.7,3.8,4.8,5.85,6.8,7.9,9],
                      [168.7,169.1,171.5,175,175.88,175.74,175.8,177.99,180.35,183.75,184,183.55,183.22])
    borda+=.65*faixa(z,5.1,7.1)*faixa(ax,2.,4.7)
    cob=faixa(y-borda+.14*m+.088*fios+.07*r,-.48,.52)
    # Penteado sobre a pele nas têmporas e na nuca.
    ang=np.arctan2((y-174.16)/13.1,(z+1.21)/10.46)
    lon=np.arctan2(x/8.57,np.hypot((y-174.16)/13.1,(z+1.21)/10.46))
    fibras=lon*293+4*np.sin(4*ang+lon*9)+2*np.cos(12*ang+lon*17)
    ru=rng.normal(0,1,(96,1024)).astype('f')
    rastro=cv2.remap(ru,(fibras+512).astype('f'),(ang*11+12).astype('f'),cv2.INTER_CUBIC,borderMode=cv2.BORDER_WRAP)
    tom=95+12*fios+8*r+7*mescla+5*m+14*faixa(ax,4.8,7.8)+16*rastro
    cor=mistura(cor,tom[...,None]*[.966,1.,1.052],cob*.912)
    return fundir(cor,x,y,z)

def camisa(alb):
    h,w=alb.shape[:2]
    x,y,z=superficie('tshirt',h,w)
    a=abs(x)
    frente=faixa(z,1.1,4.2)
    costas=faixa(z,-2.6,-5.8)
    frente*=faixa(a,20,17)
    tom=alb.mean(2)
    tom+=ruido((h,w),1,1)*6+ruido((h,w),7,6)*3.6
    # Sarja gasta com risca dupla, discretamente desalinhada nas dobras.
    t=x+.07*np.sin(y*.41+x*.15)+.30*np.sin(.16*y+.3*x)*faixa(y,146,105)
    def risca(t):
        f=(t+1.02)%2.04-1.02
        return 28*np.exp(-(f/.076)**2)-12*np.exp(-((f+.155)/.115)**2)+13*np.exp(-((f-.21)/.067)**2)
    fundo=tom[...,None]*[.604,.481,.354]
    viés=faixa(a,22,17)*faixa(y,155,151)
    cor=fundo+(viés*risca(t))[...,None]
    def relevo(v,l=.09):
        return 23*np.exp(-((v-l)/l)**2)-49*np.exp(-((v+.07)/(.78*l+.062))**2)
    def costura(v,dir):
        return np.exp(-(v/.059)**2)*(27+22*np.sin(19*dir))
    # Pala dorsal e bainha das mangas curtas.
    l=y-146.5+.017*x*x
    cor+=((relevo(l)+costura(l-.33,x))*costas*faixa(a,20,17))[...,None]
    l=a-.31*(y-143)
    cor+=((relevo(l-30.8)+costura(l-31.12,y+z)+costura(l-32.65,y+z))*faixa(a,22,26))[...,None]
    # Bolsos duplos com ponta central e pala pespontada.
    c=a-9.25
    b=y-131-.045*c
    lateral=5.34-abs(c)
    baixo=b-.37*abs(c)
    topo=12.65-b
    m=np.minimum(np.minimum(lateral,baixo),topo)
    bolsa=fundo*1.06+risca(c-.63)[...,None]*.86
    aba=b-8.4-.311*abs(c)
    bolsa+=((faixa(aba,0,.3)*11-31*np.exp(-((aba+.25)/.42)**2)+relevo(aba)*.71+
            costura(aba-.27,c)+costura(topo-.36,c)+costura(lateral-.3,b)+costura(baixo-.31,c)))[...,None]
    cor=mistura(cor,bolsa,frente*faixa(m,-.09,.09))
    cor+=((relevo(m)*.85-14*np.exp(-((m+.2)/.32)**2))*frente)[...,None]
    fita=fundo*.96+(costura(a-1,y)+relevo(a-1.22)*.69+costura(a-.81,y)*.66)[...,None]
    cor=mistura(cor,fita,faixa(a,1.55,1.22)*frente)
    cor-=(frente*(np.exp(-((x-1.42)/.2)**2)*33+np.exp(-((x+1.4)/.21)**2)*18))[...,None]
    for xp,yp in botoes:
        d=np.hypot(x-xp,y-yp)
        cor-=((35*np.exp(-((d-.36)/.25)**2)+25*np.exp(-((y-yp)/.10)**2)*faixa(abs(x-xp),.95,.23))*frente)[...,None]
    # Sombra da gola.
    cor*=1-(.26*faixa(y,146,151)*frente*faixa(a,11,8))[...,None]
    return cor

botoes=[(0,i) for i in (148,140.2,132.4,124.6,116.8,109,101.2)]+[(s*9.25,141.1) for s in (-1,1)]
def detalhes():
    # Atlas próprio para a gola com dobra, filete claro e botões de quatro furos.
    h,w=256,256
    v,u=(np.indices((h,w),dtype='f')+.5)/256
    d=np.minimum(v,.67-v)
    n=ruido((h,w),1,1)*5+ruido((h,w),6,4)*4
    b=212+n-28*faixa(v,.29,.65)-34*np.exp(-((v-.605)/.06)**2)
    b+=np.exp(-((d-.049)/.008)**2)*(43+34*np.cos(u*200))
    b-=np.exp(-((d-.02)/.011)**2)*32
    a=b[...,None]*[.619,.497,.374]
    u=(u-.5)*7
    v=(v-.833)*7
    r=np.hypot(u,v)
    t=170+38*np.exp(-((r-.81)/.12)**2)-68*np.exp(-((r-.63)/.08)**2)-55*faixa(r,.88,1.)+n
    t-=129*faixa(np.hypot(abs(u)-.218,abs(v)-.218),.14,.068)
    a=mistura(a,t[...,None]*[.74,.92,1.05],faixa(v,-1.22,-1.11))
    salvar('Josias_Gola.png',a)
def cabelos():
    # Fios seguem curvas compartilhadas com pequenas diferenças de direção.
    # Uma faixa para a base e três para as mechas com recorte nas laterais.
    def pintar(largura,carta):
        h=512
        v,u=np.indices((h,largura),dtype='f')
        v=1.-(v+.5)/h
        u=(u+.5)/largura
        def fibra(d,co):
            n=max(4,round(largura/d))
            r=rng.normal(size=n)
            return np.interp(co,np.arange(n)/n,r,period=1)
        lado=faixa(u,0,.2)*faixa(u,1,.8) if carta else 1.
        fase=2*np.pi*(v*(1.36 if carta else 2.6)+.056*np.cos(v*19+u*13))
        caminho=u+lado*(.052 if carta else .021)*(np.sin(fase+u*4)+.23*np.sin(2.05*fase+u*7))
        s=caminho+lado*(1.6/largura)*np.cos(u*largura*.084+v*32)
        mecha=fibra(15,s)
        feixe=fibra(5.6,caminho)
        fio=fibra(1.22,s+.003*np.cos(v*13+u*21))
        fino=fibra(1.,s+.009*np.sin(v*22+u*28))
        irregular=fibra(1.,s+.018*np.cos(v*35+u*55))
        brilho=(.5+.5*np.cos(2*math.pi*(v*(2.91 if carta else 4.65)-.31)+.42*feixe))**3
        base=(97 if carta else 92)+brilho*12+5*mecha+8*feixe+14*fio+12*fino+6*irregular
        base+=rng.normal(0,6,u.shape)
        base+=10*np.sin(v*np.pi)-12*faixa(v,.26,0)-10*faixa(v,.74,1)
        raiz=faixa(v+.032*fio+.025*fino+.017*feixe,.019,.058)
        ponta=faixa(v+.04*fio+.023*fino+.05*feixe,.979,.91)
        if carta:
            largura_fio=.315+.088*fio+.087*fino+.056*feixe-.205*v**3-.16*faixa(v,.22,0)
            borda=faixa(largura_fio-abs(s-.5),-.03,.015)*faixa(abs(u-.5),.49,.385)
            mascara=borda*raiz*ponta*faixa(fino+.66*fio+.45*irregular,-1.03,-.30)
        else:
            borda=faixa(abs(u-.5)+.019*fio+.013*fino,.493,.44)
            mascara=borda*raiz*ponta
        return np.dstack([base*.963,base,base*1.045,255*mascara])
    salvar('Josias_Cabelo.png',np.hstack([pintar(640,False)]+[pintar(128,True) for i in range(3)]))

for f in sorted(familia.glob('*.png')):
    n=f.name
    if 'BaseColor' not in n:
        if 'face' in n:
            a=ler(base/n)
            if 'ORM' in n:a[:,:,1]=np.maximum(a[:,:,1],172)
            salvar(n,a)
        else:shutil.copyfile(f,out/n)
        continue
    if 'face' in n:cor=rosto(ler(base/n))
    elif 'body' in n:
        a=cv2.resize(ler(base/n),(1024,1024),interpolation=cv2.INTER_AREA)
        manchas=faixa(ruido((1024,1024),3.3,2.4),1.31,2.35)
        cor=a*[1.026,.994,.958]-(manchas*16+ruido((1024,1024))*3.3)[...,None]
        x,y,z=superficie('pescoco',1024,1024)
        v,u=np.indices(x.shape,dtype='f')
        m=faixa(v,297,309)*faixa(v,477,464)*faixa(u,702,674)
        cor=fundir(cor,x,y,z,m)
    elif 'tshirt' in n:cor=camisa(ler(base/n))
    elif 'pants' in n:cor=ler(f).mean(2)[...,None]*[.826,.972,1.065]
    else:cor=ler(f)*[.87,.978,1.05]
    salvar(n,cor)
detalhes()
cabelos()

