"""Transpõe os canais dos materiais Unity (TIFF) para os slots do glTF."""
import sys
from pathlib import Path
import numpy as np
import cv2

src, out = map(Path,sys.argv[1:3])
out.mkdir(exist_ok=True,parents=True)
for n in ['npc_csl_pants_00m_01_01','npc_csl_shoe_01_00_01','npc_csl_tshirt_00m_01_01',
          'npc_hair_01','npc_hmn_body_01m_01_01','npc_hmn_face_01m_01_01']:
    def ler(sufixo):
        path=src/'Textures'/(n+suffix(sufixo)+'.tif')
        img=cv2.imread(str(path),cv2.IMREAD_UNCHANGED)
        if img is None:raise FileNotFoundError(path)
        return img
    def suffix(s):
        return 'bw_c' if 'tshirt' in n and s=='_c' else s
    albedo=ler('_c')
    if albedo.ndim==2:
        albedo=cv2.cvtColor(albedo,cv2.COLOR_GRAY2BGR)
    if 'hmn' in n or 'hair' in n:
        bgr=albedo[:,:,:3].astype(np.float32)/255
        if 'hmn' in n:
            tint=[.607,.644,.714]
            if 'face' in n:
                v,u=np.mgrid[:512,:1024]+.5
                x=abs(u-512)
                # A base tem a mesma malha nas duas órbitas, mas a pintura difere.
                # Igualar o desenho mantendo um pouco da variação natural da pele.
                def zona_uv(cx,cy,rx,ry,borda=.25):
                    return np.clip((1-((x-cx)/rx)**2-((v-cy)/ry)**2)/borda,0,1)
                direita=bgr[:,512:].copy()
                esq=bgr[:,:512][:,::-1].copy()
                centro=.89*direita+.11*esq
                alvo=np.concatenate((centro[:,::-1],centro),axis=1)
                sim=np.maximum(.96*zona_uv(100,183,86,65),.74*zona_uv(17,345,82,72))
                bgr+=(alvo-bgr)*sim[:,:,None]
                r=np.hypot(x-96,v-209)
                iris=np.clip(14-r,0,1)*np.clip(218-v,0,1)*np.clip(v-200,0,1)
                iris*=np.clip((r-3)/1.5,0,1)
                # Preserva a pupila e o relevo da íris sob a pigmentação verde.
                verde=bgr.mean(2,keepdims=True)*[.705,1.14,.82]
                bgr=bgr+(verde-bgr)*iris[:,:,None]
                # Escurecimento das sobrancelhas limitado aos fios já pintados.
                t=(abs(u-512)-98)/65
                linha=163-10*np.sin(t*3)+9*t**2
                pelos=np.clip((.64-bgr.mean(2))/.39,0,1)
                zona=np.clip((25-abs(v-linha))/7,0,1)*np.clip((1-abs(t))*6,0,1)
                bgr*=1-.42*(zona*pelos)[:,:,None]
                # Suavizar o arco, estruturar a pálpebra superior e marcar os cílios.
                sombra=.12*zona_uv(94,184,77,30)+.07*zona_uv(48,192,31,39)
                bgr*=1-sombra[:,:,None]
                # Realce dos lábios e sombra curta sob o lábio inferior.
                labio=zona_uv(0,377,70,18,.7)
                bgr*=1-labio[:,:,None]*[.043,.048,.016]
                bgr*=1-.105*zona_uv(0,401,46,13,1)[:,:,None]
                # Retoques tonais preservando as pintas e a textura do pacote.
                bgr*=1+(.049*zona_uv(129,272,54,37,.98)
                    -.057*zona_uv(141,334,42,54,.97)
                    -.059*zona_uv(28,262,13,46,.95)
                    +.035*zona_uv(0,260,17,58,.89))[:,:,None]
                # A pigmentação do cavanhaque cobre o mento sem tocar os lábios.
                x=abs(u-512)
                corte=np.random.default_rng(29).normal(size=u.shape)
                largura=52-.016*(v-449)**2-.11*(v-445)
                mento=np.clip((largura-x+3*corte)/14,0,1)*np.clip((v-413+2*corte-.006*x**2)/10,0,1)
                mento*=np.clip((484-v)/15,0,1)
                bgr*=1-np.clip(.72*mento*(1+.28*corte),0,.9)[:,:,None]
                tint=1-(1-np.array(tint))*(1-.71*np.clip((18-r)/3,0,1)[:,:,None])
                # Oclusão sutil da pálpebra superior nas duas íris.
                olho=zona_uv(96,211,33,16,.35)
                limbo=np.exp(-((r-12.6)/1.5)**2)*olho
                palpebra=np.clip((214-v)/12,0,1)*olho
                bgr*=1-(.32*limbo+.32*palpebra)[:,:,None]
                bgr*=1-.11*np.clip((5.4-r)/2,0,1)[:,:,None]
                brilho=np.exp(-((abs(u-512+3.4)-96)**2+(v-205.6)**2)/2.7)
                bgr+=(.99-bgr)*brilho[:,:,None]
        else:
            tint=[.107,.12,.147]
        albedo[:,:,:3]=np.clip(np.rint(bgr*tint*255),0,255).astype(np.uint8)
    if 'hair' in n:
        # Reutiliza o atlas em uma segunda tonalidade para os pelos curtos.
        barba=albedo.copy()
        h,w=barba.shape[:2]
        rng=np.random.default_rng(83)
        fios=cv2.resize(rng.normal(0,1,(h//9,w)),(w,h),interpolation=cv2.INTER_LINEAR)
        pelos=np.clip(1.64+.41*fios+.13*rng.normal(0,1,(h,w)),.91,2.60)
        barba[:,:,:3]=np.clip(albedo[:,:,:3]*pelos[:,:,None],0,255)
        barba[:,:,3]=albedo[:,:,3]*np.clip(1.01+.26*fios,.3,1)
        assert cv2.imwrite(str(out/'npc_barba_BaseColor.png'),barba)
        # Maior variação de luz entre fios usando os tons do mapa do pacote.
        valor=bgr.mean(2)
        escala=np.clip((valor-.741)*4.7+1.18,.6,2.02)
        albedo[:,:,:3]=np.rint(albedo[:,:,:3].astype(float)*escala[:,:,None]).astype(np.uint8)
    metal=ler('_m')
    occ=ler('_o')
    rugosidade=255-metal[:,:,3]
    if 'hair' in n:
        rugosidade=np.maximum(192,rugosidade)
    orm=cv2.merge([metal[:,:,2],rugosidade,occ])
    for tag,pixels in [('BaseColor',albedo),('Normal',ler('_n')),('ORM',orm)]:
        assert cv2.imwrite(str(out/(n+'_'+tag+'.png')),pixels,[cv2.IMWRITE_PNG_COMPRESSION,2])
