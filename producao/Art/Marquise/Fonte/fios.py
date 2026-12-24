"""Atlas difuso de mechas. As duas metades da risca compartilham a raiz."""
import sys
from pathlib import Path
import cv2
import numpy as np


def rampa(t, a, b):
    x = np.clip((t-a)/(b-a),0.,1.)
    return x*x*(3.-2.*x)


def mechas(largura, carta, seed):
    rng = np.random.default_rng(seed)
    v, u = np.indices((1024,largura), dtype='f')
    u, v = (u+.5)/largura, (v+.5)/1024.
    def fibra(l, caminho):
        n = max(5,round(largura/l))
        pts = rng.normal(size=n)
        pts = (pts-pts.mean())/pts.std()
        return np.interp(caminho,np.arange(n)/n,pts,period=1.)
    # Fibras finas seguem a mesma curva que as mechas grandes.
    fase = 2*np.pi*(v*(2.63 if carta else 3.07)+.035*np.sin(7*u+4*v))
    ondula = np.sin(fase)+.19*np.sin(fase*1.63+u*4.7)
    s = u+(.075 if carta else .033)*ondula*(.36+.64*rampa(v,0,.48))
    s += (.016 if carta else .011)*np.cos(v*21+u*13)
    # A risca arredonda a passagem entre as duas primeiras fileiras da coroa.
    if not carta:
        curva = np.exp(-((v-.029)/.024)**2)+.82*np.exp(-((v-.084)/.028)**2)
        s -= .022*curva*np.cos(np.pi*u)
        s += .025*np.cos(15*u+27*v)*np.exp(-((v-.095)/.126)**2)
    else:
        s = u+(s-u)*rampa(u,.0,.28)*rampa(u,1.,.72)
    f = s + (2.52/largura)*np.sin(u*largura*.079+v*26)
    grupo = fibra(20 if carta else 31,s)
    fita = fibra(8.,s)
    fio = fibra(2.5,f)
    fino = fibra(1.14,f+.002*np.sin(v*15+f*86))
    franja = fibra(1.,u+.002*np.sin(v*35))
    # Luz difusa em curvas largas, com variação entre os grupos de fios.
    arco = (.5+.5*np.cos(2*np.pi*(v*(3.8 if carta else 4.8)-.515)
                            +.53*np.sin(11*u+v*10)+.22*grupo))**3
    profundidade = .93-.275*np.exp(-v*33)-.121*rampa(v,.70,1.)
    if not carta:
        profundidade -= .086*np.exp(-((u-.5)/.13)**2)
    trama = .090*grupo+.073*fita+.104*fio+.083*fino+.035*rng.normal(size=u.shape)
    realce = arco*(.219+.069*fita+.083*fio)
    luz = rampa(fita+.66*fio,.12,1.57)
    realce += luz*(.108 if carta else .063)*(.75+.25*np.sin(33*v+u*14))
    # Menos contraste junto à raiz, onde a textura ocupa mais área na tela.
    raiz = rampa(v,.002,.24)
    trama *= (.71 if carta else .51)+(.29 if carta else .49)*raiz
    realce *= .58+.42*raiz
    fios_cruzados = fibra(1.7, f+.013*np.sin(v*21+u*6.)+.01*np.cos(v*35))
    trama += (.073-.025*raiz)*fios_cruzados
    valor = np.clip(profundidade*(1.+trama)+realce,.48,1.58)
    rgb = valor[...,None]*[31.,38.,65.]+np.maximum(valor[...,None]-.94,0)*[12,15,12]
    # Recorte em tufos progressivamente mais soltos, com pontas desiguais.
    ponta = .935+.024*grupo+.022*fita+.018*fio+.013*fino
    alpha = rampa(ponta-v,-.006,.006)
    if carta:
        borda = (.441-.17*(1-rampa(v,.010,.10))-.23*v**3-.131*v**7
                 +.022*fita+.038*fio+.037*fino+.013*franja)
        alpha *= rampa(borda-abs(s-.5),-.008,.008)
        alpha *= rampa(.496-abs(u-.5),.005,.022)
        alpha *= rampa(v+.013*fio+.019*fino,.012,.019)
    else:
        borda = np.minimum(u,1-u)
        alpha *= rampa(borda-.013+.008*franja+.004*fio,-.002,.002)
    return np.dstack([rgb,alpha*255])


def pintar(pasta):
    atlas=np.hstack([mechas(768,False,851),mechas(256,True,1087)])
    pasta.mkdir(exist_ok=True,parents=True)
    assert cv2.imwrite(str(pasta/'Ondas.png'),np.clip(atlas,0,255).astype('uint8'))


if __name__=='__main__':
    pintar(Path(sys.argv[-1]))

