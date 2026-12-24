"""Montagem de Cinzas. A animação 3D está a 12 qps. Os grafismos passam a 24."""
from pathlib import Path
import subprocess,sys,math,functools,time
from roteiro import *
import numpy as np
from PIL import Image,ImageDraw,ImageFont
import cv2
cv2.setNumThreads(2)
P=Path(__file__).resolve().parents[1]
pasta=Path(sys.argv[1])
test='--teste' in sys.argv
W,H=1280,720
def tempo(s):
    secs=int(s)
    return '00:%02d:%02d,%03d'%(secs//60,secs%60,round((s-secs)*1000))
(P/'Dialogos.srt').write_text(''.join('%d\n%s --> %s\n%s: %s\n\n'%(i,tempo(a),tempo(b),nomes[k],s) for i,(a,b,k,s) in enumerate(falas,1)))
@functools.lru_cache(None)
def letra(z,n='M'):
    return ImageFont.truetype('/usr/share/fonts/truetype/ubuntu/Ubuntu-'+n+'.ttf',z)
def palavra(d,x,y,s,z,cor,tipo='M',anchor='lm',sombra=0):
    d.text((x,y),s,font=letra(z,tipo),fill=cor,anchor=anchor,stroke_width=sombra,stroke_fill=(6,8,10,228))
def r(d,x,y,w,h,cor):d.rectangle((x,y,x+w-1,y+h-1),cor)
def suave(u):
    u=max(0,min(1,u))
    return u*u*(3-2*u)
def tela(w,h):
    im=Image.new('RGBA',(w,h));return im,ImageDraw.Draw(im)
@functools.lru_cache(None)
def legenda(k,s):
    linhas=s.split('\n')
    m=tela(1280,148)
    im,d=m
    altura=104-(len(linhas)-1)*41
    pal={'A':'#ffbe79','Q':'#ffd68f','M':'#ffe1ad','J':'#f1cb8c','T':'#badeee'}
    if k!='T':
        palavra(d,642,altura-35,' '.join(nomes[k].upper()),21,pal[k],'B','mm',1)
    for j,l in enumerate(linhas):
        palavra(d,640,altura+j*41,l,36,'#fff8e7','M','mm',2)
    return im
def noticiario(im,t):
    # Grafismos editoriais desenhados em código. Canal fictício.
    d=ImageDraw.Draw(im,'RGBA')
    marinho='#0c2432';red='#bc352c';papel='#eeeade'
    cut=0 if t<5.8 else 1 if t<11 else 2
    headline=['SOBE A TENSÃO ENTRE BRASIL E EUA','BRASÍLIA DENUNCIA VIOLAÇÃO TERRITORIAL','BRASIL E ESTADOS UNIDOS EM GUERRA'][cut]
    secondary=['Delegações encerram negociações sem acordo','Washington nega incursão em águas brasileiras','Confrontos no Atlântico agravam a crise'][cut]
    r(d,0,0,W,4,'#d44933')
    r(d,66,64,101,34,marinho);palavra(d,117,81,'19:42',21,papel,'B','mm')
    r(d,167,64,223,34,(2,11,22,155));palavra(d,181,81,'IMAGENS DE ARQUIVO',16,'#f3f2e9','B')
    palavra(d,1211,78,'SE  24',39,'#fdf1df','B','rm',1)
    r(d,1156,59,3,37,red)
    a=suave((t-.46)/.44)
    if a>0:
        lower,l=tela(1222,146)
        r(l,0,5,190,35,red)
        palavra(l,95,21,'P L A N T Ã O',20,'#ffffff','B','mm')
        r(l,190,5,221,35,marinho)
        palavra(l,300,21,'ATLÂNTICO SUL',18,papel,'M','mm')
        r(l,0,40,1150,64,papel)
        r(l,0,104,1150,39,(10,30,44,242))
        r(l,0,40,9,64,red)
        palavra(l,27,70,headline,43,marinho,'B')
        palavra(l,28,123,secondary,24,'#f9ebcc','R')
        # Separador de mudança de manchete
        change=min(abs(t-5.8),abs(t-11))
        if change<.14:r(l,0,40,max(1,int(1150*(1-change/.14))),64,red)
        im.paste(lower,(int(-1170+1235*a),393),lower)
    if t<.86:
        d=ImageDraw.Draw(im,'RGBA')
        x=int(-1280*suave((t-.39)/.47))
        r(d,x,0,1280,720,marinho)
        for j in range(13):r(d,x+j*104,0,2,H,(83,126,138,46))
        r(d,x,263,1280,194,red)
        palavra(d,x+641,352,'PLANTÃO',131,'#fff3df','B','mm')
        palavra(d,x+640,222,'S E    2 4     /     J O R N A L I S M O',23,papel,'M','mm')
        r(d,x,457,1280,5,'#e3bd79')
    if t>15.65:
        a=suave((t-15.65)/.33)
        d=ImageDraw.Draw(im,'RGBA')
        r(d,0,0,W,H,(4,9,17,int(a*236)))
def local(im,t):
    a=suave((t-17.96)/.55)*suave((22.74-t)/.57)
    if not a:return
    key,d=tela(450,105)
    r(d,0,8,4,64,'#eea75d')
    palavra(d,21,25,'Aracaju, Sergipe',32,'#fff5dd','M','lm',1)
    palavra(d,22,59,'1 9 H 4 2',18,'#ffc583','B','lm',1)
    key.putalpha(key.getchannel('A').point(lambda v:int(v*a)))
    im.paste(key,(61,67),key)
def compor(ar,t):
    if t<16:
        fr=cv2.addWeighted(ar,.88,cv2.GaussianBlur(ar,(5,5),1),.12,0)
        fr[::3,:,:]=(fr[::3,:,:]*.87).astype('uint8')
    else:fr=ar
    im=Image.fromarray(fr)
    d=ImageDraw.Draw(im,'RGBA')
    if t<16:noticiario(im,t)
    else:
        r(d,0,0,1280,20,'#080908')
        r(d,0,700,1280,20,'#080908')
        local(im,t)
    for a,b,k,s in falas:
        if a<=t<b:
            lab=legenda(k,s)
            im.paste(lab,(0,546),lab)
            break
    fade=suave(t/.22)*suave((fim-.2-t)/1.9)
    if 16<=t<16.28:fade*=.12+.88*suave((t-16)/.28)
    if fade<1:
        d=ImageDraw.Draw(im,'RGBA');r(d,0,0,W,H,(3,5,7,int(255*(1-fade))))
    return im
def produzir():
    testtimes=[.32,3,7.3,12.7,16.6,19.6,21.5,28.8,35,41.2,49,52.6,58,66,71,76,79,82,89,92,94.3]
    if test:(pasta.parent/'revisao').mkdir(exist_ok=True)
    if not test:
        prog=subprocess.Popen(['ffmpeg','-y','-hide_banner','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-r','24','-s','1280x720','-i','-','-c:v','libx264','-threads','6','-preset','veryfast','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart','-metadata','title=Cinzas • Uma noite qualquer',str(pasta.parent/'imagem.mp4')],stdin=subprocess.PIPE)
    for f in ([frame(t) for t in testtimes] if test else range(1,fps*fim+1)):
        origem=pasta/('%04d.jpg'%f)
        if not origem.exists():
            if test:continue
            for tentativa in range(160):
                if origem.exists():break
                time.sleep(.25)
        a=cv2.imread(str(origem))
        if a is None:raise RuntimeError(origem)
        ar=cv2.cvtColor(cv2.resize(a,(W,H),interpolation=cv2.INTER_CUBIC),cv2.COLOR_BGR2RGB)
        # Suaviza o serrilhado fino da amostragem PS2 preservando as feições.
        ar=cv2.GaussianBlur(ar,(3,3),.52)
        ar[-165:]=(ar[-165:]*np.linspace(1,.31,165,dtype='f')[:,None,None]).astype(np.uint8)
        t=(f-1)/fps
        im=compor(ar,t)
        if test:
            im.save(pasta.parent/'revisao'/('%04d.jpg'%f),quality=92)
            continue
        if f in [frame(12.7),frame(19),frame(23.75),frame(41.4),frame(76.15),frame(79.4),frame(94.25)]:
            path=P/'Previa';path.mkdir(exist_ok=True)
            im.save(path/('%04d.jpg'%f),quality=95)
        if f%120==1:print('SEGUNDOS',round(t,2),flush=True)
        first=im.tobytes()
        prog.stdin.write(first)
        if t<23 or t>96 or any(abs(t-a)<.11 or abs(t-b)<.11 for a,b,_,_ in falas):
            prog.stdin.write(compor(ar,t+1/24).tobytes())
        else:prog.stdin.write(first)
    if not test:
        prog.stdin.close()
        if prog.wait()!=0:raise RuntimeError('FFmpeg')
if __name__=='__main__':produzir()
