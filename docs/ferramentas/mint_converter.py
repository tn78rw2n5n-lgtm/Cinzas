#!/usr/bin/env python3
"""Converte modelos Mint CC0 (GLB estatico, sem rig) para os assets
de texto do jogo: assets/corpo_mint_m.json / corpo_mint_f.json.

Uso:
  1. Baixe os GLB (CC0 1.0 Universal, verificado na pagina):
     https://mint.gg/free-3d-models/a-pose-male-character
     https://mint.gg/free-3d-models/realistic-female-character
     (download: https://mint.gg/free-3d-models/download/<slug>.glb)
  2. MINT_DIR=/caminho/com/glbs python3 docs/ferramentas/mint_converter.py
     Saida em $MINT_DIR/out/ (padrao /tmp/mint/out); copie os JSON
     para assets/.

Gera: esqueleto de 35 ossos compativel com personagem.gd, pesos de
skin por segmentacao+suavizacao, zonas de cor (pele/camisa/calca/
cabelo/calcado), LOD longe por clustering, texturas PBR embutidas
com padding do atlas dilatado. Winding invertido (glTF CCW -> Godot
CW) e frente +Z preservada.
"""
import struct,json,base64,io,math,os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

def load(f):
    d=open(f,'rb').read(); ln=struct.unpack('<I',d[12:16])[0]; g=json.loads(d[20:20+ln])
    off=20+ln; bln=struct.unpack('<I',d[off:off+4])[0]; buf=d[off+8:off+8+bln]
    def acc(i):
        a=g['accessors'][i]; bv=g['bufferViews'][a['bufferView']]
        dt={5126:'f4',5123:'u2',5125:'u4',5121:'u1'}[a['componentType']]
        n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        return np.frombuffer(buf,dtype=dt,count=a['count']*n,offset=bv.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    prim=g['meshes'][0]['primitives'][0]
    imgs={}
    for im in g['images']:
        bv=g['bufferViews'][im['bufferView']]
        imgs[im['name']]=Image.open(io.BytesIO(buf[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']])).convert('RGB')
    return (acc(prim['attributes']['POSITION']).astype(np.float64),
            acc(prim['attributes']['NORMAL']).astype(np.float64),
            acc(prim['attributes']['TEXCOORD_0']).astype(np.float64),
            acc(prim['indices']).ravel().astype(np.int64), imgs)

def seg_dist(p,a,b):
    ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); q=a+t[:,None]*ab
    return np.linalg.norm(p-q,axis=1),t

def smoothstep(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)

BONES=["bacia","tronco","cabeca","ombro_e","cotovelo_e","pulso_e","ombro_d","cotovelo_d","pulso_d",
"quadril_e","joelho_e","tornozelo_e","quadril_d","joelho_d","tornozelo_d"]
FINGERS=["polegar","indicador","medio","anelar","mindinho"]

def build(name,path,sexo):
    p,n,uv,idx,imgs=load(path)
    p=p.copy(); p[:,1]+=0.95  # pes no chao, altura base 1.9
    # Mint: frente +Z, igual ao jogo (camera nas costas -Z).
    idx=idx.reshape(-1,3)[:,::-1].ravel()  # glTF CCW -> Godot CW
    if sexo=='m':
        sh,el,wr=0.205,0.315,0.425; torso_w=0.20
    else:
        sh,el,wr=0.185,0.270,0.345; torso_w=0.175
    J={}
    J['bacia']=np.array([0,0.99,0.]); J['tronco']=np.array([0,1.24,0.]); J['cabeca']=np.array([0,1.54,0.01])
    for s,suf in [(-1,'e'),(1,'d')]:
        J[f'ombro_{suf}']=np.array([s*sh,1.465,0.]); J[f'cotovelo_{suf}']=np.array([s*el,1.175,0.005]); J[f'pulso_{suf}']=np.array([s*wr,0.925,0.01])
        J[f'quadril_{suf}']=np.array([s*0.10,0.96,0.]); J[f'joelho_{suf}']=np.array([s*0.11,0.50,0.01]); J[f'tornozelo_{suf}']=np.array([s*0.12,0.09,0.])
    N=len(p); W=np.zeros((N,35))
    x,y,z=p[:,0],p[:,1],p[:,2]
    # tronco/bacia base
    wb=1-smoothstep(0.95,1.28,y); W[:,0]=wb; W[:,1]=1-wb
    # cabeca: transicao longa no pescoco (antes 1.50-1.60 fragmentava
    # a juncao cabeca/pescoco no print do sofa)
    wh=smoothstep(1.46,1.68,y)*(1-smoothstep(0.14,0.22,np.abs(x)))
    W[:,2]=np.maximum(W[:,2],wh*1.6)
    # pernas
    for s,suf,base in [(-1,'e',9),(1,'d',12)]:
        side=(x*s>0.015)
        leg=side&(y<1.04)
        # distancia ao eixo da perna
        dleg=np.abs(np.abs(x)-0.11)
        m=leg&(dleg<0.14)
        wq=smoothstep(0.62,0.92,y); wk=smoothstep(0.30,0.55,y)*(1-smoothstep(0.55,0.85,y)); wa=1-smoothstep(0.10,0.32,y)
        # quadril domina coxa, joelho meio, tornozelo baixo
        wq=np.where(y>0.72,1.0,wq*0.7); wk=np.where((y>0.35)&(y<0.68),1.0,wk)
        for bi,w in [(base,wq),(base+1,wk),(base+2,wa)]:
            W[m,bi]=np.maximum(W[m,bi],w[m]*2.2)
        W[m,0]*=0.25; W[m,1]*=0.1
    # bracos por distancia a polilinha
    arm_w=np.zeros(N); arm_side=np.zeros(N)
    for s,suf,base in [(-1,'e',3),(1,'d',6)]:
        A,B,C=J[f'ombro_{suf}'],J[f'cotovelo_{suf}'],J[f'pulso_{suf}']
        d1,t1=seg_dist(p,A,B); d2,t2=seg_dist(p,B,C)
        d=np.minimum(d1,d2)
        m=(x*s>torso_w*0.72)&(y<1.56)&(y>0.68)&(d<0.115)
        # mao: alem do pulso
        hand_dir=(C-B)/np.linalg.norm(C-B); along=(p-C)@hand_dir
        mh=(x*s>torso_w)&(along>-0.02)&(along<0.24)&(y<1.05)&(np.abs(z-C[2])<0.11)
        m=m|mh
        strength=np.clip(1.25-d/0.10,0.25,1.4)
        # ombro/cotovelo/pulso por projecao
        proj=np.where(d1<=d2,t1*0.5,0.5+t2*0.5)
        wo=1-smoothstep(0.28,0.55,proj); wc=smoothstep(0.30,0.52,proj)*(1-smoothstep(0.62,0.85,proj)); wp=smoothstep(0.65,0.92,proj)
        for bi,w in [(base,wo),(base+1,wc),(base+2,wp)]:
            W[m,bi]=np.maximum(W[m,bi],(w*strength)[m]*2.4)
        # dedos: mao alem do pulso, tiras por z/x
        fbase=15 if suf=='e' else 25
        hm=mh&(along>0.035)
        if hm.sum()>20:
            coord=z[hm]*1.4 - s*x[hm]*0.35
            qs=np.quantile(coord,[0.18,0.38,0.58,0.78])
            grp=np.digitize(coord,qs)  # 0..4
            # polegar fica na frente (z alto): inverte p/ polegar=0 ser frente
            grp=4-grp
            ids=np.where(hm)[0]
            for k,i in enumerate(ids):
                meio=1 if along[i]>0.105 else 0
                W[i,fbase+grp[k]*2+meio]=3.2
                W[i,base+2]*=0.35
        W[m,0]*=0.08; W[m,1]*=0.18; W[m,2]*=0.05
        arm_w[m]=np.maximum(arm_w[m],np.clip(strength[m],0,1))
        arm_side[m]=s
    # suavizar na malha
    tris=idx.reshape(-1,3)
    adj=[[] for _ in range(N)]
    for a,b,c in tris:
        adj[a]+= [b,c]; adj[b]+=[a,c]; adj[c]+=[a,b]
    for _ in range(4):
        Wn=W.copy()
        for i in range(N):
            if adj[i]: Wn[i]=0.55*W[i]+0.45*np.mean(W[adj[i]],axis=0)
        W=Wn
    # Pescoco: mistura forcada tronco<->cabeca por altura, sem degrau
    # de peso entre vertices vizinhos (juncao suave em qualquer pose).
    mn=(y>1.44)&(y<1.70)&(np.abs(x)<0.13)
    if mn.any():
        t=smoothstep(1.48,1.66,y[mn])
        soma=W[mn,1]+W[mn,2]+1e-9
        W[mn,2]=soma*t; W[mn,1]=soma*(1-t)
    # Limpeza: braco nao puxa calca/quadril e perna nao puxa tronco
    # (aba azul esticada ate a mao nas capturas).
    W[(y<1.06)&(np.abs(x)<0.38),3:9]=0
    W[y>1.06,9:15]=0
    W=np.maximum(W,0); W/=np.maximum(W.sum(1,keepdims=True),1e-9)
    # Maos do modelo sao grandes/espalmadas no print: encolhe o que
    # esta alem do pulso (comprimento x0.84, largura x0.88, com taper
    # extra nos dedos) antes do bake. ATENCAO: corpo_mint.gd encolhe
    # em runtime (dedo 0.86/palma 0.93) enquanto o asset e o antigo;
    # ao regenerar com este conversor, zerar o encolhimento runtime
    # p/ nao encolher duas vezes.
    for s,suf in [(-1,'e'),(1,'d')]:
        C=J[f'pulso_{suf}']; B=J[f'cotovelo_{suf}']
        hd=(C-B)/np.linalg.norm(C-B); rel=p-C; along=rel@hd
        mh=(p[:,0]*s>torso_w)&(along>0.015)&(along<0.26)&(p[:,1]<1.06)
        if mh.any():
            perp=rel[mh]-np.outer(along[mh],hd)
            taper=np.clip(1.0-0.10*np.clip((along[mh]-0.09)/0.12,0,1),0.90,1.0)
            p[mh]=C+np.outer(along[mh]*0.84,hd)+perp*(0.88*taper)[:,None]
    x,y,z=p[:,0],p[:,1],p[:,2]
    # assar A-pose -> bracos ao lado (rotacao em z ao redor do ombro)
    ang=0.24 if sexo=="m" else 0.18
    p2=p.copy(); n2=n.copy()
    for s,suf in [(-1,'e'),(1,'d')]:
        m=(arm_side==s)&(arm_w>0.02)
        if not m.any(): continue
        a=-s*ang  # esquerdo (-x) gira +? vetor braco p/ baixo-fora: rot z positivo leva -x p/ baixo? testa abaixo via junta
        # rotacao z: (x,y)->(x cos - y sin, x sin + y cos); braco direito (+x,-y) quer x menor: sin negativo
        ca,sa=math.cos(a),math.sin(a)
        rel=p[m]-J[f'ombro_{suf}']
        rot=np.stack([rel[:,0]*ca-rel[:,1]*sa, rel[:,0]*sa+rel[:,1]*ca, rel[:,2]],axis=1)+J[f'ombro_{suf}']
        w=np.clip(arm_w[m],0,1)[:,None]**1.2
        p2[m]=p[m]*(1-w)+rot*w
        reln=n[m]; rotn=np.stack([reln[:,0]*ca-reln[:,1]*sa, reln[:,0]*sa+reln[:,1]*ca, reln[:,2]],axis=1)
        n2[m]=n[m]*(1-w)+rotn*w
        for jn in [f'cotovelo_{suf}',f'pulso_{suf}']:
            rel=J[jn]-J[f'ombro_{suf}']
            J[jn]=np.array([rel[0]*ca-rel[1]*sa, rel[0]*sa+rel[1]*ca, rel[2]])+J[f'ombro_{suf}']
    p,n=p2,n2
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    x,y,z=p[:,0],p[:,1],p[:,2]  # zonas usam posicao pos-bake, nao a da A-pose
    # juntas dedos
    for s,suf in [(-1,'e'),(1,'d')]:
        wrp=J[f'pulso_{suf}']; elp=J[f'cotovelo_{suf}']
        d=(wrp-elp)/np.linalg.norm(wrp-elp)
        for fi,fn in enumerate(FINGERS):
            lat=(fi-2)*0.018
            J[f'{fn}_{suf}']=wrp+d*0.055+np.array([s*lat*0.4,0,0.02-fi*0.011])
            J[f'{fn}_{suf}_meio']=wrp+d*0.115+np.array([s*lat*0.4,0,0.02-fi*0.011])
    # zonas por cor da textura + posicao
    dif=imgs['diffuse']; Wd,Hd=dif.size
    px=np.asarray(dif).astype(np.float64)/255.0
    u=np.clip((uv[:,0]%1.0)*(Wd-1),0,Wd-1).astype(int); v=np.clip((uv[:,1]%1.0)*(Hd-1),0,Hd-1).astype(int)
    col=px[v,u]; lum=col.mean(1)
    zona=np.zeros(N,dtype=np.uint8)  # 0 pele 1 camisa 2 calca 3 cabelo 4 calcado
    # Zonas por GEOMETRIA + cor so como desempate: a regra antiga por
    # luminancia furava o ombro (pele marrom no meio da camisa) e a
    # linha do cabelo. Camisa masculina e preta (lum~0.09), pele
    # lum~0.65: limiar 0.35 separa limpo. Feminino: blusa clara e
    # pele tem lum parecida, entao manda a posicao.
    if sexo=='m':
        zona[(y<1.04)&(np.abs(x)<0.26)]=2
        zona[y<0.11]=4
        # camisa: torso + ombro + manga curta (braco alto)
        zona[(y>1.00)&(y<1.58)&(np.abs(x)<0.24)&(lum<0.35)]=1
        zona[(y>1.28)&(y<1.58)&(np.abs(x)>=0.24)&(np.abs(x)<0.36)&(lum<0.35)]=1
        zona[(y>1.42)&(y<1.62)&(np.abs(x)<0.30)&(np.abs(x)>0.055)&(lum<0.35)]=1
        # antebraco/mao sempre pele
        zona[(np.abs(x)>=0.27)&(y<1.28)]=0
        # cabelo: topo/tras/laterais, nunca rosto/pescoco
        zona[(y>1.64)&(lum<0.25)&((z<0.055)|(y>1.79)|(np.abs(x)>0.068))]=3
        zona[(y>1.56)&(y<1.70)&(np.abs(x)<0.075)&(z>0.03)]=0  # rosto/pescoco
    else:
        zona[y<1.02]=2
        zona[(y<0.26)&(lum<0.35)]=4  # bota escura
        # blusa: torso e bracos ate o punho, exceto pescoco/maos
        zona[(y>0.98)&(y<1.52)]=1
        zona[(y>1.40)&(y<1.56)&(np.abs(x)>0.10)]=1  # ombro/manga
        zona[(np.abs(x)>=0.31)&(y<1.02)]=0  # maos
        zona[(y>1.50)&(np.abs(x)<0.085)]=0  # pescoco/rosto
        zona[(y>1.58)&(lum<0.25)&((z<0.05)|(y>1.78)|(np.abs(x)>0.065))]=3
        zona[(y>1.56)&(y<1.72)&(np.abs(x)<0.07)&(z>0.03)]=0
    # Fronteiras forcadas por geometria (print 23:45: nuca com pele
    # serrilhada invadindo a camisa e ombro da Marquise rasgado).
    # Pescoco e um cilindro central; fora dele, ombro/costas e roupa.
    if sexo=='m':
        zona[(y>1.02)&(y<1.58)&(z<-0.035)&(np.abs(x)<0.30)]=1
        zona[(y>1.36)&(y<1.58)&(np.abs(x)>0.055)&(np.abs(x)<0.34)&(lum<0.50)]=1
        zona[(y>1.44)&(y<1.58)&(z>0.02)&(np.abs(x)>0.04)&(np.abs(x)<0.18)&(lum<0.50)]=1
        zona[(y>1.50)&(y<1.68)&(np.abs(x)<0.05)&(np.abs(z)<0.075)]=0
        zona[(y>1.60)&(z<-0.02)&(lum<0.30)]=3
        zona[(y>1.56)&(y<1.80)&(z>0.045)&(np.abs(x)<0.075)]=0
        zona[(np.abs(x)>0.078)&(y>1.66)&(y<1.78)&(z>-0.015)&(z<0.055)]=0  # orelha
    else:
        zona[(y>0.98)&(y<1.54)&((np.abs(x)>0.07)|(z<-0.04))]=1
        zona[(y>1.34)&(y<1.56)&(np.abs(x)>0.065)]=1
        zona[(y>1.42)&(y<1.56)&(z>0.02)&(np.abs(x)>0.038)&(np.abs(x)<0.16)]=1
        zona[(y>1.48)&(y<1.68)&(np.abs(x)<0.048)&(np.abs(z)<0.07)]=0
        zona[(np.abs(x)>=0.31)&(y<1.02)]=0
        zona[(y>1.58)&(z<-0.02)&(lum<0.30)]=3
        zona[(y>1.56)&(y<1.80)&(z>0.045)&(np.abs(x)<0.072)]=0
        zona[(np.abs(x)>0.074)&(y>1.65)&(y<1.77)&(z>-0.015)&(z<0.05)]=0
    # Pescoco e cilindro fino: fora do raio, na faixa da gola, e
    # roupa (frente/lado) ou cabelo (nuca) — sem triangulo de pele
    # serrilhado invadindo a camisa (nuca do print).
    raio_pesc=np.sqrt(x**2+(z-0.01)**2)
    faixa_gola=(y>1.44)&(y<1.62)&(raio_pesc>0.058)&(np.abs(x)<0.20)
    zona[faixa_gola&(z>=-0.03)]=1
    zona[faixa_gola&(z<-0.03)&(y>1.54)]=3
    zona[(y>1.48)&(y<1.66)&(raio_pesc<=0.058)]=0
    # Corte da manga reto, perpendicular ao braco: camisa so ate a
    # fracao do ombro->cotovelo (masc. manga curta; fem. ate o pulso
    # pela projecao cotovelo->pulso). Fronteira por luminancia
    # rasgava a manga no ombro da Marquise.
    for sgn,suf in [(-1,'e'),(1,'d')]:
        A,B,Cc=J[f'ombro_{suf}'],J[f'cotovelo_{suf}'],J[f'pulso_{suf}']
        # juntas ja rotacionadas pelo bake da A-pose; projecao ok
        ab=B-A; proj=((p-A)@ab)/(ab@ab)
        no_braco=(x*sgn>torso_w*0.80)&(y<1.54)&(y>0.80)
        if sexo=='m':
            zona[no_braco&(proj>0.46)]=0   # antebraco/mao pele
            zona[no_braco&(proj<=0.46)&(proj>0.05)&(lum<0.55)]=1
        else:
            bc=Cc-B; proj2=((p-B)@bc)/(bc@bc)
            zona[no_braco&(proj>0.95)&(proj2>0.92)]=0  # so a mao
            zona[no_braco&~((proj>0.95)&(proj2>0.92))]=1
    # Costeleta: faixa de cabelo a frente da orelha (masc.).
    if sexo=='m':
        zona[(y>1.64)&(y<1.74)&(np.abs(x)>0.066)&(np.abs(x)<0.082)
             &(z>0.018)&(z<0.05)&(lum<0.35)]=3
    # Suaviza fronteira de zona por maioria dos vizinhos (linha do
    # cabelo/gola em zig-zag e triangulo solto preto no braco).
    # Duas passadas, reaplicando rosto/orelha/pescoco no fim p/ a
    # maioria nao comer a orelha nem a linha da testa.
    for _ in range(2):
        nova=zona.copy()
        for i in range(N):
            if adj[i]:
                cont=np.bincount(zona[adj[i]],minlength=5)
                if cont.max()>=len(adj[i])*0.62:
                    nova[i]=int(cont.argmax())
        zona=nova
    zona[(y>1.56)&(y<1.80)&(z>0.045)&(np.abs(x)<0.075)]=0  # rosto
    zona[(np.abs(x)>0.074)&(y>1.65)&(y<1.78)&(z>-0.015)&(z<0.055)]=0  # orelha
    zona[(y>1.48)&(y<1.66)&(raio_pesc<=0.058)]=0  # pescoco
    base=[]
    for zz in range(5):
        m=zona==zz
        base.append([round(float(c),3) for c in (np.median(col[m],axis=0) if m.any() else [0.5,0.5,0.5])])
    # top4 pesos
    order=np.argsort(-W,axis=1)[:,:4]
    pesos=np.take_along_axis(W,order,axis=1); pesos/=pesos.sum(1,keepdims=True)
    def b64(arr): return base64.b64encode(arr.tobytes()).decode()
    def tex(img,size,q=82):
        # Atlas por triangulo: ilhas minusculas cercadas de padding
        # preto. Sem dilatar, filtro/mipmap mistura o padding e o
        # rosto vira mascara preta. Preenche o padding com a cor da
        # ilha mais proxima (EDT sobre mascara rasterizada dos UVs).
        im=img.resize((size,size))
        mascara=Image.new('L',(size,size),0)
        desenho=ImageDraw.Draw(mascara)
        tris=idx.reshape(-1,3)
        for t in tris:
            pts=[(float(uv[i,0])*(size-1),float(uv[i,1])*(size-1)) for i in t]
            desenho.polygon(pts,fill=255)
        cob=np.asarray(mascara)>0
        _,indices=ndimage.distance_transform_edt(~cob,return_indices=True)
        arr=np.asarray(im)
        dilatada=arr[indices[0],indices[1]]
        o=io.BytesIO(); Image.fromarray(dilatada).save(o,'JPEG',quality=q)
        return base64.b64encode(o.getvalue()).decode()
    # LOD longe: clustering em grade
    cell=0.038
    key=np.floor(p/cell).astype(np.int64)
    _,inv=np.unique(key,axis=0,return_inverse=True)
    nv=inv.max()+1
    def agg(arr):
        out=np.zeros((nv,arr.shape[1])); cnt=np.bincount(inv,minlength=nv)
        for k in range(arr.shape[1]): out[:,k]=np.bincount(inv,weights=arr[:,k],minlength=nv)/cnt
        return out
    lp,ln_,luv=agg(p),agg(n),agg(uv)
    ln_/=np.maximum(np.linalg.norm(ln_,axis=1,keepdims=True),1e-9)
    # Feather de fronteira: cada vertice guarda (zona, zona2, mistura).
    # Zona dura por vertice + flat no shader = dente de serra em toda
    # fronteira (nuca/ombro/cintura). Vertice de fronteira mistura
    # com a zona vizinha; o shader interpola so a mistura.
    def feather(zz,tt):
        nn=len(zz); adjz=[[] for _ in range(nn)]
        for a,b,c in tt:
            adjz[a]+=[b,c]; adjz[b]+=[a,c]; adjz[c]+=[a,b]
        out=np.zeros((nn,3),dtype=np.uint8); out[:,0]=zz; out[:,1]=zz
        for i in range(nn):
            if not adjz[i]: continue
            cont=np.bincount(zz[adjz[i]],minlength=5).astype(np.float64)
            cont[zz[i]]=0
            if cont.max()>0:
                out[i,1]=int(cont.argmax())
                frac=cont.max()/len(adjz[i])
                out[i,2]=int(round(255*np.clip(0.14+0.50*frac,0.14,0.45)))
        return out
    zona_f=feather(zona,tris)
    lz=np.zeros(nv,dtype=np.uint8)
    for i in range(nv):
        m=inv==i; lz[i]=np.bincount(zona[m],minlength=5).argmax()
    lW=agg(W); lo=np.argsort(-lW,axis=1)[:,:4]; lpes=np.take_along_axis(lW,lo,axis=1); lpes/=lpes.sum(1,keepdims=True)
    lt=inv[tris]; lt=lt[(lt[:,0]!=lt[:,1])&(lt[:,1]!=lt[:,2])&(lt[:,0]!=lt[:,2])]
    # landmarks rosto (aprox por proporcao; frente +z)
    lm={'olho_e':[-0.034,1.735,0.105],'olho_d':[0.034,1.735,0.105],'boca':[0,1.645,0.112],
        'sobrancelha_e':[-0.036,1.765,0.108],'sobrancelha_d':[0.036,1.765,0.108],'queixo':[0,1.585,0.085],'testa':[0,1.80,0.095]}
    if sexo=='f':
        lm={'olho_e':[-0.032,1.73,0.10],'olho_d':[0.032,1.73,0.10],'boca':[0,1.64,0.105],
            'sobrancelha_e':[-0.034,1.76,0.102],'sobrancelha_d':[0.034,1.76,0.102],'queixo':[0,1.58,0.08],'testa':[0,1.795,0.09]}
    # Refina o z de cada landmark na superficie real (max z na caixa
    # ao redor) p/ peca de rosto nao flutuar nem afundar; adiciona
    # nariz/orelhas/pescoco p/ uso futuro sem quebrar o formato.
    def z_superficie(cx,cy,rx=0.02,ry=0.02):
        m=(np.abs(x-cx)<rx)&(np.abs(y-cy)<ry)
        return round(float(z[m].max()),4) if m.any() else None
    # z nominal dos landmarks fica como esta: corpo_mint.gd compensa
    # o recuo medido (olho +6mm, sobrancelha +13mm, boca +11mm);
    # refinar aqui empurraria as pecas p/ fora do rosto.
    lm['nariz']=[0,1.695,z_superficie(0,1.695) or 0.12]
    lm['orelha_e']=[-0.082,1.715,0.02]; lm['orelha_d']=[0.082,1.715,0.02]
    lm['pescoco']=[0,1.52,z_superficie(0,1.52,0.03,0.03) or 0.06]
    # QA numerico de fronteira: pele na nuca/gola tem que ser ~0.
    nuca_pele=int(((zona==0)&(y>1.44)&(y<1.62)&(z<-0.04)&(np.abs(x)>0.06)).sum())
    print(' QA zonas',name,'nuca_pele_fora_pescoco',nuca_pele,
          'landmarks_z',{k:v[2] for k,v in lm.items()})
    def pack(pp,nn,uu,ii,zz,oo,pe):
        return {'pos':b64(np.round(pp*1000).astype('<i2')),'nor':b64(np.round(nn*127).astype('i1')),
                'uv':b64(np.round(np.clip(uu,0,1)*65535).astype('<u2')),'idx':b64(ii.astype('<u4')),
                'zonas':b64(zz.astype('u1')),'ossos':b64(oo.astype('u1')),
                'pesos':b64(np.round(pe*255).astype('u1')),'verts':int(len(pp)),'tris':int(len(ii)//3)}
    modelo={'sexo':sexo,'altura_base':1.9,
      'juntas':{k:[round(float(c),4) for c in v] for k,v in J.items()},
      'landmarks':lm,'base_zonas':base,
      'perto':pack(p,n,uv,idx,zona_f,order,pesos),
      'longe':pack(lp,ln_,luv,lt.ravel(),feather(lz,lt),lo,lpes),
      'texturas':{'difusa':tex(imgs['diffuse'],2048,85),'normal':tex(imgs['normal'],1024,80),'orm':tex(imgs['orm'],512,80)}}
    print(name,'verts',N,'tris',len(idx)//3,'longe tris',len(lt),'zonas',np.bincount(zona,minlength=5),'base',base)
    print(' juntas pulso_e',J['pulso_e'],'cotovelo_e',J['cotovelo_e'])
    return modelo

meta={'fonte':'Mint (mint.gg) biblioteca CC0 1.0 Universal','licenca':'CC0 1.0 Universal (dominio publico, uso comercial, sem atribuicao)',
 'modelos_origem':[
  {'nome':'A-Pose Male Character','url':'https://mint.gg/free-3d-models/a-pose-male-character','licenca':'CC0 1.0 Universal','tris_origem':19554},
  {'nome':'Realistic Female Character','url':'https://mint.gg/free-3d-models/realistic-female-character','licenca':'CC0 1.0 Universal','tris_origem':19404}],
 'nota':'GLB estatico sem rig; rig/pesos/zonas/LOD gerados por docs/ferramentas/mint_converter.py; texturas PBR embutidas com padding dilatado (difusa 2048, normal 1024, orm 512).'}
MINT_DIR=os.environ.get('MINT_DIR','/tmp/mint')
out_m=dict(meta); out_m['modelo']=build('masculino',MINT_DIR+'/a-pose-male-character.glb','m')
out_f=dict(meta); out_f['modelo']=build('feminino',MINT_DIR+'/realistic-female-character.glb','f')
os.makedirs(MINT_DIR+'/out',exist_ok=True)
for fn,out in [('corpo_mint_m.json',out_m),('corpo_mint_f.json',out_f)]:
    s=json.dumps(out,separators=(',',':'))
    open(MINT_DIR+'/out/'+fn,'w').write(s); print(fn,len(s))
