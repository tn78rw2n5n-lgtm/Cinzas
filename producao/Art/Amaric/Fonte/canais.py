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
    a=cv2.resize(alb,(2048,1024),interpolation=cv2.INTER_CUBIC).astype('f')
    h,w=a.shape[:2]
    v,u=(np.indices((h,w),dtype='f')+.5)*.5
    x,y,z=superficie('head2',h,w)
    ax=abs(x)
    d=abs(u-512)
    def zona(cx,cy,rx,ry):
        return sat((1-((d-cx)/rx)**2-((v-cy)/ry)**2)*2.1)
    base=a*[.345,.364,.46]
    # Olhos castanhos, íris quente e reflexo discreto.
    r=np.hypot(d-96,v-209)
    sclera=sat((a.min(2)-96)/66)*zona(96,211,30,14)
    iris=sat(14.8-r)*zona(96,211,29,15)
    base=mistura(base,a*[.74,.76,.78],sclera*.85)
    cor=a.mean(2)[:,:,None]*[.245,.405,.645]
    base=mistura(base,cor,iris)
    base*=1-(.25*np.exp(-((r-12)/1.5)**2)*iris+.28*zona(96,199,38,13))[:,:,None]
    ponto=np.exp(-((abs(u-509)-96)**2+(v-206)**2)/2.5)
    base=mistura(base,np.array([202,229,247]),ponto*.85)
    sombra=zona(98,182,73,32)*.17+zona(98,234,45,12)*.11
    # Dobras das pálpebras e linhas de expressão, modeladas sobre o albedo.
    for yy,esc in [(95,.064),(113,.08),(127,.045)]:
        t=v-yy+.00064*d**2+1.3*np.sin(u*.064)
        sombra+=esc*(np.exp(-(t/1.05)**2)-.65*np.exp(-((t-1.6)/1.12)**2))*sat(1-(d/112)**2)
    for k in (0.,.28,.54):
        linha=v-219-k*(d-128)+1.8*np.sin(d*.16)
        sombra+=.16*zona(139,227,21,22)*np.exp(-(linha/1.05)**2)
    sulco=d-55-.47*(v-310)+.004*(v-310)**2
    sombra+=zona(63,344,24,51)*(.18*np.exp(-(sulco/3)**2)-.095*np.exp(-((sulco-5)/4)**2))
    base*=1-sombra[...,None]
    base=mistura(base,base*[1.19,1.09,1.04],zona(0,383,71,20))
    # Corte bem rente com linha de testa limpa, entradas discretas e degradê.
    noise=ruido((h,w))
    grain=ruido((h,w),2.5,2.1)
    dens=ruido((h,w),6,4)
    curva=np.interp(z,[-14,-8.6,-5.5,-3,-1,1.4,3.6,4.4,5.6,6.25,7.7,8.9,10.6],
                    [168.9,169.1,170,174.8,175.9,175.65,175.5,178.65,179.5,181.25,181.6,181.05,180.58])
    dist=y-curva+.05*noise+.055*grain
    cerca=faixa(dist,-.22,.22)
    fade=faixa(dist,-.7,2.8)
    frente=faixa(z,5.3,7.9)
    buzz=cerca*(.36+.635*np.maximum(frente,fade))
    cinza=faixa(ax,5.9,8.2)*faixa(y,181,174)
    val=21+5*noise+8*grain+4*dens+cinza*(22+12*grain)
    cabelo=val[:,:,None]*[.94,.94,1.0]
    base=mistura(base,cabelo,buzz)
    # Barba curta sal e pimenta, fechada nas laterais e com bigode escuro.
    lateral=np.interp(d,[0,20,36,52,66,78,104,128,157,183,203,225,239],
                        [405,410,423,411,393,364,350,321,292,267,237,231,232])
    fiapos=ruido((h,w),5.4,1.45)
    franja=2.3*noise+2.3*grain+2*fiapos+dens*1.05
    barba=faixa(v-lateral+franja,-5,6)*faixa(d,231,218)*faixa(z,1.2,3.3)
    barba*=faixa(v,503,479)
    costeleta=faixa(z,1.15,2.3)*faixa(z,5.1,3.4)*faixa(y,170,173)*faixa(y,178,175)*faixa(ax,6.8,7.7)
    barba=np.maximum(barba,costeleta)
    meio=344+.0028*d*d+2*np.exp(-(d/6)**2)
    bigode=faixa(14.5-abs(v-meio)+franja*.58,-2.7,3.8)*faixa(d,87,68)
    bigode*=faixa(v,321,335)
    barba=np.maximum(barba,bigode)
    gris=faixa(v,342,451)*(.58+.42*faixa(d,56,9))
    gris=np.maximum(gris,faixa(d,166,225)*.37)*(1-bigode)
    fibra=ruido((h,w),7.5,1.2)
    prata=faixa(.8*fibra+.36*noise+.53*dens+.46*fiapos+2.48*gris,1.42,2.84)
    val=(23+noise*6+grain*6+fiapos*9+fibra*6+prata*(77+37*gris))*(1-.35*faixa(v,458,492))
    base=mistura(base,val[:,:,None]*[.96,.99,1.02],barba*.975)
    # Responsividade difusa das fibras.
    return base,np.maximum(barba,buzz),noise,fiapos

def camisa(alb):
    h,w=alb.shape[:2]
    x,y,z=superficie('tshirt',h,w)
    ax=abs(x)
    alb=.56*alb+.44*cv2.GaussianBlur(alb,(13,13),3)
    base=alb[:,:,None]*[.221,.314,.477]
    noise=ruido((h,w))
    base+=noise[:,:,None]*2.1
    # Carcela de uma camisa henley, pesponto duplo e três botões foscos.
    frente=faixa(z,3,9)
    def faixa_ret(c,l,a,b):
        return faixa(abs(x-c),l+.13,l-.08)*faixa(y,a-.1,a+.1)*faixa(y,b+.1,b-.1)*frente
    def costura(dist,largura=.084):
        return np.exp(-(dist/largura)**2)
    f=faixa_ret(0,2.13,138.4,160)
    base*=1-.39*f[:,:,None]
    pesp=(costura(ax-1.73,.105)+costura(y-138.85,.12))*(.32+.28*(np.cos(y*13)>0))
    base+=f[:,:,None]*pesp[:,:,None]*[54,66,81]
    base*=1-.31*(costura(x+.08,.17)*f)[:,:,None]
    for yy in (140.95,145.16,149.37):
        dist=np.hypot(x,y-yy)
        base=mistura(base,np.array([15,17,19]),faixa(dist,.86,.68)*frente)
        base=mistura(base,np.array([77,102,132]),faixa(dist,.70,.54)*frente)
        base=mistura(base,np.array([28,38,50]),faixa(dist,.50,.35)*frente)
        base+=costura(dist-.31,.08)[:,:,None]*frente[:,:,None]*[9,14,21]
    # Reforço de tecido no ombro direito.
    raio=np.hypot((x+17)/8.1,(y-155)/12)
    reforco=faixa(raio,1.05,1)*faixa(z,0,7)
    base=mistura(base,base*[.65,.64,.61],reforco)
    base+=(costura(raio-.955,.012)*reforco*(.35+.45*(np.cos((x-y)*11)>0)))[:,:,None]*[45,56,70]
    return base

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
        cor=a*[.88,.84,.84] if 'pants' in n else a*[.86,.90,.95]
    elif 'tshirt' in n:cor=camisa(ler('bw_c').astype('f'))
    elif 'body' in n:cor=ler('_c')*[.345,.364,.46]
    else:
        cor,masc,noise,fibra=rosto(ler('_c'))
        norm=cv2.resize(norm,(2048,1024),interpolation=cv2.INTER_LINEAR)
        norm[:,:,:3]=np.clip(mistura(norm[:,:,:3].astype('f'),np.stack([np.full_like(noise,245),128+12*noise,128+14*fibra],2),masc),0,255)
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
