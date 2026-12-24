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

def rosto(alb):
    h,w=1024,2048
    a=cv2.resize(alb,(w,h),interpolation=cv2.INTER_CUBIC).astype('f')
    v,u=(np.indices((h,w),dtype='f')+.5)*.5
    d=abs(u-512)
    x,y,z=superficie('head2',h,w)
    def zona(cx,cy,rx,ry):
        return sat(1-((d-cx)/rx)**2-((v-cy)/ry)**2)
    def sino(cx,cy,rx,ry):
        return np.exp(-((d-cx)/rx)**2-((v-cy)/ry)**2)
    noise=ruido((h,w))
    grain=ruido((h,w),2,2)
    lado=.76*a[:,1024:]+.24*a[:,:1024][:,::-1]
    a=mistura(a,np.concatenate([lado[:,::-1],lado],1),sat(zona(95,185,90,73)*3))
    # Pigmentação da pele, pálpebra e suavização pontual dos poros.
    base=a[:,:,:3]*[.89,.856,.892]
    tela=cv2.GaussianBlur(base,(0,0),3.65)
    base=mistura(base,tela,.35+.43*faixa(v,295,367))
    pele=cv2.remap(base,(2*u-.5).astype('f'),(2*(116+.3*(v-145))-.5).astype('f'),cv2.INTER_LINEAR)
    arco=faixa(d,26,42)*faixa(d,179,156)*faixa(v,123,140)*faixa(v,189,179)
    base=mistura(base,pele*.986,arco)
    # Sobrancelha castanha com mudança de inclinação em cada ponta.
    centro=np.interp(d,[34,48,71,91,111,126,155,171],[161,159,154,149,148,152,164,174])
    larg=np.interp(d,[33,46,65,100,116,136,165],[0,5.4,7.1,6.2,4.9,3.3,.45])
    fio=ruido((h,w),6,1.9)
    t=v-centro+grain*.65+.65*noise
    cor=(1+.15*fio+.12*noise)[...,None]*[35,43,65]
    sob=faixa(abs(t)-larg,3.7,-1.8)*faixa(d,34,50)*faixa(d,168,148)
    base=mistura(base,cor,sob*.88)
    # Sombras de expressão, sulcos e blush.
    def tom(rgb,area):
        nonlocal base
        base*=1+area[...,None]*np.array(rgb)
    tom([-.105,-.143,-.028],sino(134,288,57,39))
    tom([.02,.015,.075],sino(126,260,47,24))
    tom([-.08,-.10,-.02],sino(0,296,40,24))
    tom([-.10,-.135,-.08],sino(107,236,53,14))
    tom([-.13,-.16,-.11],sino(26,256,12,45))
    tom([.08,.07,.06],sino(0,253,13,52))
    tom([-.19,-.26,-.17],sino(94,183,57,18))
    r=np.hypot(d-96,v-209)
    # Limbo, pupila, raios da íris e brilho em cada olho.
    orb=faixa(d,66,73)*faixa(d,126,119)*faixa(v,196,201)*faixa(v,223,218)
    base=mistura(base,a[:,:,:3]*[.82,.83,.84],orb*.72)
    ang=np.arctan2(v-209,d-96)
    iris=(.79+.12*np.cos(ang*41+r*.3)+.08*noise+.13*grain+.12*np.sin(ang*24)-.035*(209-v))[...,None]*[99,119,99]
    iris=mistura(iris,np.array([48,89,128]),.52*np.exp(-((r-6.1)/1.9)**2))
    iris=mistura(iris,np.array([26,38,35]),faixa(r,10.3,13.5))
    iris=mistura(iris,np.array([18,18,22]),faixa(r,6.85,5.41))
    base=mistura(base,iris,orb*faixa(r,14.7,13.5))
    brilho=np.exp(-((abs(u-509)-96)**2+(v-205.5)**2)/3.3)
    base=mistura(base,np.array([254,254,255]),brilho)
    alta=198.5+.016*(d-97)**2-.097*(d-96)
    sombra=faixa(d,59,78)*faixa(d,141,118)
    base=mistura(base,np.array([29,23,36]),sombra*.926*np.exp(-((v-alta+.47*noise)/2.45)**2))
    tom([-.26,-.27,-.23],sombra*np.exp(-((v-alta+8)/2.4)**2))
    tom([-.26,-.26,-.23],sino(94,199,27,5))
    for k in (.08,.37,.59):
        linha=v-216-k*(d-125)+1.6*np.sin(d*.12)
        tom([-.165,-.18,-.155],sino(138,224,17,18)*np.exp(-(linha/1.1)**2))
    sulco=d-53-.57*(v-312)+.004*(v-312)**2
    tom([-.116,-.14,-.131],sino(61,346,26,53)*np.exp(-(sulco/4)**2))
    tom([-.083,-.102,-.09],sino(73,370,14,24)*np.exp(-((d-73-.155*(v-369)+.007*(v-369)**2)/4.3)**2))
    tom([-.086,-.099,-.083],sino(98,242,44,27)*np.exp(-((v-241+.0049*(d-75)**2)/1.85)**2))
    tom([-.065,-.083,-.059],sino(163,353,40,49))
    tom([-.095,-.13,-.077],sino(50,182,24,33))
    tom([-.075,-.111,-.067],sino(35,180,18,33))
    for yy in (87,102):
        t=v-yy+.00055*d*d+1.8*np.sin(u*.06)
        tom([-.085,-.094,-.082],(np.exp(-(t/1.45)**2)-.53*np.exp(-((t-1.8)/1.6)**2))*zona(0,yy,95,24))
    # Arco do cupido e o centro do lábio inferior.
    sup=np.interp(d,[0,16,30,42,54,69],[362,357,357,362,371,379])
    inf=np.interp(d,[0,19,30,49,62,70],[397,395,393,386,381,379])
    labio=faixa(v-sup,-3.8,2.1)*faixa(v-inf,2.5,-3.4)*faixa(d,72,60)
    base=mistura(base,a[:,:,:3]*[.77,.647,.848],labio*.96)
    tom([.104,.085,.055],sino(10,388,26,4))
    tom([-.14,-.16,-.14],sino(0,404,48,9))
    tom([-.09,-.11,-.08],sino(63,380,7,6))
    # Transição sob a risca e as mechas. Evita o couro cabeludo aparente.
    linha=np.interp(z,[-12,-6,0,4.6,6.7,8.8,10.9],[168.5,170,175,177.4,179.6,181.25,180.85])
    raiz=faixa(y-linha+noise*.06,-.65,.18)
    raiz*=1-faixa(abs(x),8.4,9.7)*faixa(y,177,174)
    base=mistura(base,(1+.12*grain+.08*noise)[...,None]*[26,31,58],raiz)
    return base,np.maximum.reduce([raiz,arco,faixa(v,330,375)])*.76,noise,fio

def camisa(alb):
    # Chita floral, impressa em coordenadas do tecido. A estampa acompanha
    # a posição da malha nas ilhas UV das mangas, do peito e das costas.
    h,w=alb.shape[:2]
    x,y,z=superficie('tshirt',h,w)
    a=abs(x)
    g=ruido((h,w))
    tecido=(.30*cv2.GaussianBlur(alb,(11,11),2.2)+.70*alb)/215
    tecido*=1+.018*g+.017*ruido((h,w),1,6)
    base=np.ones_like(x)[...,None]*[103,112,37]
    lin,col=np.indices((h,w),dtype='f')
    u=(col+.239*lin)*141/w
    v=(lin-.246*col)*137/h
    ix=np.floor(u/8.6)
    iy=np.floor(v/8.6)
    r=np.sin(12.28*ix+23.541*iy)
    dx=(u/8.6-ix-.50-.101*r)*8.6
    dy=(v/8.6-iy-.50-.093*np.cos(31.8*ix-10.04*iy))*8.6
    an=r*3.1
    ca,sa=np.cos(an),np.sin(an)
    tx=dx*ca+dy*sa
    ty=dy*ca-dx*sa
    cor=np.where((r>-.3)[...,None],np.array([158,198,230]),np.array([150,205,154]))
    def elipse(du,dv,rx,ry,rot):
        u=du*np.cos(rot)+dv*np.sin(rot)
        v=dv*np.cos(rot)-du*np.sin(rot)
        return faixa((u/rx)**2+(v/ry)**2,1.44,.59)
    base=mistura(base,np.array([104,159,157]),.92*elipse(tx+.06*ty**2,ty+.3,.105,2.65,0))
    for cx,cy,k in [(.64,-.52,.66),(-1.08,-1.33,-.62),(.35,-2.03,.75)]:
        base=mistura(base,np.array([139,184,164]),.87*elipse(tx-cx,ty-cy,.90,.31,k))
    for cx,cy,raio in [(0,1.27,1),(-1.76,.19,.54)]:
        t=np.arctan2(ty-cy,tx-cx)
        dist=np.hypot(tx-cx,ty-cy)/raio
        flor=faixa(dist+.265*np.cos(t*5),1.14,.84)
        base=mistura(base,cor,.83*flor)
        base=mistura(base,np.array([55,127,203]),faixa(dist,.45,.24))
    # Viés no decote e faixa tecida na barra com filete claro.
    gola=np.sqrt((x/8.9)**2+((z+2.72)/8.1)**2)
    reg=faixa(y,145,151)
    barra=faixa(y,101.3,100.75)
    base=mistura(base,np.array([68,77,27]),np.maximum(faixa(gola,1.28,1.21)*reg,barra))
    filete=reg*faixa(abs(gola-1.175),.033,.012)+faixa(abs(y-100.05),.27,.11)
    base=mistura(base,np.array([125,165,155]),.82*filete)
    return base*tecido[...,None]
for n in ('csl_pants_00m_01_01','csl_shoe_01_00_01','csl_tshirt_00m_01_01','hmn_body_01m_01_01','hmn_face_01m_01_01'):
    nome='npc_'+n
    def ler(sufixo):
        p=src/'Textures'/(nome+sufixo+'.tif')
        im=cv2.imread(str(p),-1)
        if im is None:raise FileNotFoundError(p)
        return im
    metal=ler('_m')
    norm=ler('_n')
    orm=cv2.merge([metal[:,:,2],255-metal[:,:,3],ler('_o')])
    if 'pants' in n or 'shoe' in n:
        a=cv2.imread(str(src/'Textures'/(nome[:-2]+'02_c.tif')),-1)
        cor=a[:,:,:3].mean(2)[...,None]*[1.15,.928,.746] if 'pants' in n else a*[.69,.72,.80]
    elif 'tshirt' in n:cor=camisa(ler('bw_c').astype('f'))
    elif 'body' in n:cor=ler('_c')*[.89,.856,.892]
    else:
        cor,masc,noise,fibra=rosto(ler('_c'))
        norm=cv2.resize(norm,(2048,1024),interpolation=cv2.INTER_LINEAR)
        norm[:,:,:3]=np.clip(mistura(norm[:,:,:3].astype('f'),np.stack([np.full_like(noise,245),128+3*noise,128+3*fibra],2),masc),0,255)
        orm[:,:,1]=np.maximum(orm[:,:,1],165)
    for tag,img in [('BaseColor',cor),('Normal',norm),('ORM',orm)]:
        # Conserva os fios e o pesponto onde aparecem nos planos próximos.
        limite=512
        if 'body' in n:limite=1024
        if 'face' in n:limite=2048 if tag=='BaseColor' else 1024
        if 'tshirt' in n and tag=='BaseColor':limite=1024
        if 'shoe' in n:limite=256
        h,w=img.shape[:2]
        if w>limite:
            img=cv2.resize(img.astype('f'),(limite,h*limite//w),interpolation=cv2.INTER_AREA)
            if tag=='Normal':
                direcao=img[:,:,:3]-127.5
                img[:,:,:3]=127.5+127.5*direcao/np.maximum(np.linalg.norm(direcao,axis=2,keepdims=True),.01)
        salvar(nome+'_'+tag+'.png',img)
