"""Material difuso do rosto. Todas as regiões usam o UV original da cabeça."""
from pathlib import Path
import cv2
import numpy as np
import sys

def curva(q, a, b):
    r = np.clip((q-a)/(b-a),0,1)
    return r*r*(3-2*r)

def projetar_olhos(d,v):
    # Correspondência UV -> plano frontal em mm na forma neutra da Marquise.
    # Coordenada vertical relativa à altura de 1454 mm. O atlas é espelhado.
    pontos=np.array([
        (58.054,212.041,14.336,.349), (59.154,228.045,15.548,-5.096),
        (67.568,191.898,22.405,5.874), (70.441,219.648,17.336,-2.808),
        (72.767,202.875,23.149,3.034), (87.987,229.862,25.841,-6.243),
        (93.015,184.678,32.498,7.425), (94.165,195.608,32.400,5.026),
        (108.252,229.094,37.083,-5.231), (118.166,201.136,40.609,2.830),
        (119.487,186.829,40.950,5.211), (130.466,220.160,44.016,-1.879),
        (137.444,216.781,47.062,.002), (79.368,243.456,24.441,-11.210),
        (108.919,248.678,39.781,-10.740), (52.485,242.893,15.051,-10.660),
        (29.911,195.123,9.533,6.838), (147.807,190.771,51.370,11.86)])
    faces=[(4,0,3),(1,5,3),(13,14,8),(13,8,5),(14,11,8),(0,2,16),
           (7,6,2),(7,2,4),(1,3,0),(1,15,13),(3,5,4),(9,7,8),(8,11,9),
           (11,12,9),(2,0,4),(10,6,7),(10,7,9),(7,4,5),(7,5,8),
           (1,13,5),(9,12,10),(17,10,12)]
    regiao=(d>54)&(d<143)&(v>182)&(v<238)
    uv=np.stack((d[regiao],v[regiao],np.ones_like(d[regiao])),axis=1)
    mm=np.full((len(uv),2),-99.0)
    for t in faces:
        p=pontos[list(t)]
        pesos=uv@np.linalg.inv(np.column_stack((p[:,:2],np.ones(3))))
        dentro=np.min(pesos,axis=1)>=-1e-6
        mm[dentro]=pesos[dentro]@p[:,2:]
    x,y=np.full_like(d,-99),np.full_like(v,-99)
    x[regiao],y[regiao]=mm.T
    return x,y

def cor_facial(textura):
    # Domínio do rosto no atlas. Orelhas, couro cabeludo e pescoço são preservados.
    base=textura.copy()
    pele=base[176:900,608:1440,::-1].astype(np.float32)
    v,u=(np.indices(pele.shape[:2],dtype=np.float32)+.5)*.5
    v+=88
    u-=208
    d=abs(u)
    rng=np.random.default_rng(1173)
    grao=rng.normal(size=d.shape)
    def g(x,y,l,h):
        return np.exp(-((d-x)/l)**2-((v-y)/h)**2)
    def tinta(c,f):
        pele[:]+=np.clip(f,0.,1.)[...,None]*(np.asarray(c)-pele)
    def tom(c,f):
        pele[:]*=1.+np.array(c)*f[...,None]
    def linha(dy,largura):
        return np.exp(-(dy/np.maximum(.05,largura))**2)
    # Uniformiza a base só nos pontos em que havia sombra artificial concentrada.
    sulco=d-53-.57*(v-312)+.004*(v-312)**2
    tom((.077,.091,.088),g(61,346,26,53)*linha(sulco,4))
    tom((.039,.05,.043),g(73,370,14,24)*linha(d-73-.155*(v-369)+.007*(v-369)**2,4.3))
    tom((.036,.065,.055),g(46,179,25,33))
    tom((.048,.061,.041),g(94,178,51,16))
    tom((.035,.045,.055),g(100,236,53,17))
    # Substitui a faixa pigmentada das sobrancelhas por um arco de fios finos.
    faixa=curva(d,26,39)*curva(d,175,156)*curva(v,123,137)*curva(v,185,177)
    a=pele[61:80].mean(0)[None,:,:]
    b=pele[187:195].mean(0)[None,:,:]
    q=curva(v,130,186)[...,None]
    tom_pele=a+(b-a)*q*.81+grao[...,None]*1.25
    tinta(tom_pele,faixa)
    tom((.058,.066,.058),g(111,162,43,9))
    arco=np.interp(d,[30,46,63,80,96,108,117,129,141,153,164],
                    [155,153,150.25,146.8,143.2,141.74,143.17,148,156,165,175])
    largura=np.interp(d,[31,43,57,80,105,121,144,166],[1.3,5.15,5.72,5.19,4.04,3.20,1.9,.06])
    delta=v-arco
    fibras=(d-.44*delta-.0016*(d-102)*delta+.016*delta**2)
    ruido=np.interp(fibras,np.arange(0,210,.55),rng.normal(size=len(np.arange(0,210,.55))))
    forca=curva(d,30,55)*curva(d,164,147)
    sombra=linha(delta,largura+2.8)*forca
    tinta((113,64,46),.29*sombra)
    tinta((71,46,36),curva(abs(delta)+.58*grao-.45*ruido-largura,2.45,-1.41)*forca*(.823+.084*ruido))
    # As margens das pálpebras e a circunferência das íris são traçadas
    # em milímetros. Isso compensa o estiramento dos UV perto do nariz.
    x,y=projetar_olhos(d,v)
    sup=np.interp(x,[14,17.6,19.5,22,25,28,31,34,37,39.7,42,43.6,46,48],
                    [-1.6,-.98,-.23,1.09,2.15,2.77,3.04,2.97,2.57,1.78,.93,.32,.56,1])
    inf=np.interp(x,[14,17.6,20,23,26,29,32,35,38,40,42,43.6,46],
                    [-1.3,-1.09,-1.58,-2.9,-3.64,-3.99,-3.98,-3.63,-2.92,-2.12,-.99,.32,.69])
    t=sup-y
    b=y-inf
    area=curva(x,14.3,17.1)*curva(x,46.7,43.2)
    # Fundo contínuo para cobrir por inteiro a íris da textura de origem.
    leito=area*curva(t,-2.73,-.67)*curva(b,-2.32,-.53)
    fundo=np.array([163,105,88])+(grao*2.35)[...,None]
    fundo=fundo+curva(x,18,27)[...,None]*[5,5,4]
    tinta(fundo,leito)
    tom((-.13,-.18,-.185),area*linha(t+2.4,2.6))
    tom((.087,.066,.057),area*linha(t+1.46,.81))
    tom((-.125,-.174,-.16),area*linha(t+3.18,.54))
    tom((.121,.12,.11),area*linha(b+.68,.35))
    tom((-.11,-.16,-.16),area*linha(b+.08,.45))
    janela=curva(x,17.36,18.1)*curva(x,43.98,43.25)*curva(t,-.3,.29)*curva(b,-.26,.37)
    canto=curva(x,19.75,23.74)*curva(x,44.95,38.62)
    esclera=np.array([132,73,63])+canto[...,None]*[40,87,86]
    esclera+=(grao*1.33)[...,None]
    tinta(esclera,janela)
    # Uma só pupila por olho. A pálpebra cobre parte da íris e projeta sombra.
    centro=31.34
    dx=x-centro
    dy=y+.075
    r=np.hypot(dx,dy)
    ang=np.arctan2(dy,dx)
    rad=.082*np.sin(58*ang+r*.6)+.071*np.sin(37*ang-.63*r)+.046*grao
    luz=.72+.28*curva(dy,1.6,-3.1)+rad
    iris=luz[...,None]*[84,105,87]
    iris+=(linha(r-3.02,.76)*(.65+rad*1.7))[...,None]*[39,14,-6]
    iris+=(linha(r-4.03,.43)*curva(dy,0,-3.1))[...,None]*[13,14,11]
    iris+=(np.array([31,37,32])-iris)*curva(r,4.61,5.38)[...,None]
    iris+=(np.array([18,16,19])-iris)*curva(r,2.66,2.19)[...,None]
    tinta(iris,janela*curva(r,5.88,5.32))
    tom((-.39,-.411,-.436),janela*linha(t,2.45))
    tinta((167,93,82),.73*janela*curva(x,21.85,19.37))
    tinta((236,192,159),area*linha(b+.34,.21)*(.14+.44*linha(x-20.75,.81)+.3*linha(x-34.7,2.36)))
    tom((-.13,-.16,-.18),janela*linha(b,.81))
    brilho=linha(dx+np.sign(u)*1.59,.62)*linha(dy-1.33,.56)
    tinta((242,238,221),brilho*janela*.96)
    tinta((191,196,177),janela*.53*linha(dx-np.sign(u)*2.82,.37)*linha(dy+2.2,.32))
    # Linha de cílios graduada, mais fina junto ao canal lacrimal.
    esp=np.interp(x,[17,22,30,38,42,46],[.12,.33,.55,.71,.52,.03])
    margem=curva(x,17.5,21.4)*curva(x,46,43.25)
    tinta((43,24,22),margem*linha(t+.12+.043*grao,esp)*.96)
    for j in range(10):
        raiz=32.5+j*1.08
        k=(x-raiz)/(1.36+j*.207)
        peso=curva(k,0,.15)*curva(k,1,.34)
        dist=t+(1.06+.44*np.sin(j*.27))*np.maximum(k,0)**1.27
        tinta((43,23,19),peso*linha(dist,.21)*.74)
    tom((-.03,-.08,-.068),g(115,229,13.7,3.95))
    # Cor e relevo difuso das maçãs. Mantém pintas e pequenas linhas de expressão.
    abaixo=curva(v,237,256)*curva(v,365,317)
    tom((.025,.016,.014),g(114,265,39,15)*(1.-abaixo))
    tom((.013,.008,.006),g(110,264,32,14)*abaixo)
    tom((-.034,-.031,-.026),g(139,298,30,29)*abaixo*curva(d,191,165))
    tom((.000,-.016,.001),g(125,285,50,37))
    tom((-.051,-.084,-.065),g(145,332,45,42))
    tom((.035,.029,.023),g(42,310,11,10))
    tom((.062,.05,.039),g(0,273,8,30))
    tom((-.027,-.037,-.023),g(24,266,10,32))
    tom((.023,.026,.028),g(0,338,59,21))
    # Lábios em tom de rosa queimado, com transição contínua nos cantos.
    # Comprime o pigmento original até a linha de contato, preservando
    # as estrias e o arco do cupido que já existem no material de base.
    borda=np.interp(d,[0,8,19,29,42,54,69],[361,358,356.5,357,362,371,379])
    deslocamento=np.interp(d,[0,8,19,29,42,54,65],[2.23,2.99,3.78,4.14,5.19,2.19,0])
    sup=borda+deslocamento
    ajuste=curva(v,339,sup)*curva(v,np.maximum(sup+2.,373.),sup)*curva(d,57,49)
    linhas,colunas=np.indices(d.shape,dtype=np.float32)
    # Recupera a curvatura do encontro dos lábios e encurta o pigmento
    # nos cantos, sem deslocar a pele ao redor da boca.
    contato=np.interp(d,[0,7,15,24,34,43,52,65],[379,378.3,376.9,375.6,375.7,378,382,382])
    onda=.92*linha(d-14,10)-1.35*linha(d-36,8)
    fim=curva(d,41,62)*curva(d,72,61)*curva(v,354,371)*curva(v,400,386)
    amostra=(linhas-2*deslocamento*ajuste+2*onda*linha(v-contato,6.5)
             +2.58*g(18,396,17,5.6)).astype(np.float32)
    amostra_x=(colunas+np.sign(u)*fim*4.3).astype(np.float32)
    pele[:]=cv2.remap(pele,amostra_x,amostra,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    inf=np.interp(d,[0,19,30,49,62,70],[397,395,393,386,381,379])
    jun=contato-onda
    labios=curva(v-sup,-4.,2.3)*curva(v-inf,3.,-2.47)*curva(d,71,62)
    tom((-.039,-.029,-.031),labios)
    tom((-.034,-.016,-.036),labios*curva(jun-v,0,9))
    tinta((171,105,94),.142*labios)
    tinta((85,34,31),.62*linha(v-jun,1.5)*curva(d,65,53))
    tom((.072,.088,.082),g(9,386.8,23,3)*labios)
    tom((.036,.039,.031),linha(v-sup+3.0,2.4)*curva(d,40,19))
    tom((-.064,-.068,-.067),g(0,405,32,5.3))
    tom((.047,.04,.031),g(4,421,35,10))
    base[176:900,608:1440,::-1]=np.clip(np.round(pele),0,255).astype('uint8')
    return base

if __name__=='__main__':
    entrada,destino=map(Path,sys.argv[1:3])
    textura=cv2.imread(str(entrada/'npc_hmn_face_01m_01_01_BaseColor.png'),cv2.IMREAD_COLOR)
    if textura is None:
        raise FileNotFoundError('É preciso o albedo base da cabeça.')
    destino.mkdir(exist_ok=True,parents=True)
    assert cv2.imwrite(str(destino/'Marquise_Rosto.png'),cor_facial(textura))

