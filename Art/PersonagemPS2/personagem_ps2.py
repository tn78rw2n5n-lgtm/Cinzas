"""Personagem de 18 anos em A-pose, para Blender 4.5 LTS.

ATENÇÃO — execute em uma cena descartável. A execução apaga os objetos
selecionáveis da cena atual e substitui personagem_ps2.glb no destino.

No Blender, abra este script em Scripting e use Executar Script.
No terminal, use blender --background --factory-startup --python personagem_ps2.py

O GLB vai para a pasta do .blend salvo. Sem .blend salvo, vai para a pasta
do script em modo background ou para a pasta pessoal na interface gráfica.

A malha estática mede 1,90 m da sola ao cabelo, cerca de 7,72 cabeças.
Tem 3.984 triângulos e usa uma camisa com blazer aberto. As mechas e os
acabamentos são superfícies sobrepostas, com áreas ocultas omitidas.
Não inclui esqueleto nem animação. Os detalhes finos do rosto são pintados.
Duas pinturas originais geradas com ImageGen estão incorporadas ao código.
O Blender calcula os mapas finais e a oclusão por vértice localmente.
"""
from base64 import b64decode
from math import sin, cos, pi, radians, atan2, exp
from pathlib import Path
from tempfile import TemporaryDirectory

import bmesh
import bpy
import numpy as np
from mathutils import Matrix
from mathutils.bvhtree import BVHTree


def fonte(dados):
    with TemporaryDirectory() as tmp:
        nome = Path(tmp)/"base.jpg"
        nome.write_bytes(b64decode(dados))
        img = bpy.data.images.load(str(nome),check_existing=False)
        w,h = img.size
        rgb = np.array(img.pixels[:]).reshape(h,w,4)[:,:,:3]*255
        bpy.data.images.remove(img)
    return rgb

def retrato():
    base = fonte(ROSTO_JPG)
    z,x = np.mgrid[:256,:256]+.5
    x = abs(x-128)
    # Máscaras da íris e da sombra da arcada.
    r = np.hypot(x-48.5,z-156.7)
    iris = np.clip(8.7-r,0,1)*np.clip(6.3-abs(z-154),0,1)
    iris *= np.clip((r-2.5)/2,0,1)
    luz = np.exp(-((x-48)/32)**2-((z-155)/10)**2)
    base = base*.87+.13*base.mean(axis=2,keepdims=True)
    base *= 1+.33*luz[...,None]
    base += iris[...,None]*[12,31,20]
    # Cavanhaque aparado, com variação de densidade no queixo.
    pelos = np.random.default_rng(81).uniform(.33,.77,z.shape)
    faixa = np.clip((24-z)/8,0,1)*np.clip((19-x)/5,0,1)
    base *= (1-pelos*faixa)[...,None]
    return mapa("Rosto_256",base)

def mapa(nome,px):
    h,w = px.shape[:2]
    rgba = np.ones((h,w,4),dtype=np.float32)
    rgba[:,:,:3] = np.clip(px/255,0,1)
    img = bpy.data.images.new(nome,w,h,alpha=False)
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img

# Atlas difuso. À esquerda, torso e casaco. À direita, mangas e pernas.
def sarja():
    z,x = np.mgrid[:512,:512]+.5
    rng = np.random.default_rng(99)
    gr = rng.normal(0,9,x.shape)+5*np.sin(2*x+z*3)
    gr += 4*np.sin(x*.57)+3*np.sin(z*.39-x*.12)
    val = 2.05*fonte(SARJA_JPG).mean(axis=2)+.55*gr+19
    def vinco(u,h,l,a,d,forca):
        t = (x-u)/l
        y = (z-h-a*t-4*t*t)/d
        val[:] += forca*np.exp(-t*t*1.6)*(.63*np.exp(-(y-1.5)**2)-np.exp(-y*y))
    for u,h,l,a,d in [(104,142,90,24,5),(154,168,58,22,6),(137,215,61,-27,8),
                       (62,243,55,-23,3),(126,321,95,44,8),(195,350,46,31,5),
                       (115,378,64,-26,3),(39,91,62,24,3),(64,188,48,14,5)]:
        vinco(u,h,l,a,d,21)
    for h in [68,85,100,119,216,237,256,271,291,405,424,447]:
        vinco(384+rng.uniform(-35,35),h,rng.uniform(43,92),
              rng.uniform(-37,38),rng.uniform(3,8),rng.uniform(12,41))
    for u in [12,161,209,307,386,461]:
        t = x-u-3*np.sin(z/39)
        val += 22*np.exp(-((t+3)/2)**2)-36*np.exp(-(t/1.6)**2)
    val -= 39*np.exp(-((x-116+20*np.sin(z/120))/10)**2)
    return mapa("Sarja_512",val[...,None])

def fios():
    z,x = np.mgrid[:128,:128]
    rng = np.random.default_rng(2)
    t = x+1.2*np.sin(z*.078+x*.08)
    fibra = rng.normal(0,1,128)[np.clip(t.astype(int),0,127)]
    val = 143+17*fibra+17*np.sin(t*.23)+17*np.cos(t*.075)
    val += 55*np.exp(-((z-82+5*np.sin(.09*x))/18)**2)
    val += 23*np.sin(z*.029)+rng.normal(0,6,t.shape)
    img = bpy.data.images.new("Mechas_128",128,128,alpha=True)
    px = np.ones((128,128,4),dtype=np.float32)
    px[:,:,:3] = np.clip(val[...,None]/255,0,1)
    px[:,:,3] = z>np.maximum(0,18+12*np.sin(.33*t)+9*fibra)
    img.pixels.foreach_set(px.ravel())
    img.pack()
    return img


def construir():
    if bpy.context.object and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    cena = bpy.context.scene
    cena.unit_settings.system = 'METRIC'
    cena.unit_settings.scale_length = 1

    bm = bmesh.new()
    painel = bm.faces.layers.int.new("Molde")
    parte = 0
    uv = bm.loops.layers.uv.new("UVMap")
    cor = bm.loops.layers.float_color.new("Cor")
    tom = bm.verts.layers.float.new("Luz")
    PELE, ROSTO, CAB, COURO = 0xab7c62, 0xffffff, 0x362d28, 0x493328
    FIO = 0x312922
    CAMISA, CALCA, VINCO = 0xb8b3a7, 0x4d5155, 0x252229
    GOLA, PUNHO, PRETO = 0xc5bfb1, 0xbeb9a9, 0x1c191b
    def grao(escala):
        z,x = np.mgrid[:128,:128]
        v = np.random.default_rng(5).normal(0,9,z.shape)
        v += 6*np.cos(.42*z+.19*x)*np.sin(.4*x-.2*z)
        v += 9*np.sin(.23*x)*np.cos(.31*z)
        return mapa("Superficie_"+str(escala),(221+escala*v)[...,None])

    texturas = dict(Face=retrato(),Sarja=sarja(),Mechas=fios(),Pele=grao(.88),Couro=grao(1.45))
    texturas["Cabelo"] = texturas["Mechas"]
    MATS = []
    for nome,bruto in [('Sarja',.94),('Pele',.87),('Cabelo',.89),('Couro',.73),('Face',.87),('Mechas',.93)]:
        mat = bpy.data.materials.new(nome)
        mat.use_nodes = True
        nos, link = mat.node_tree.nodes, mat.node_tree.links.new
        p = nos.get("Principled BSDF")
        p.inputs['Roughness'].default_value = bruto
        p.location = (0,250)
        spec = p.inputs.get('Specular IOR Level')
        if spec:
            spec.default_value = .09 if nome=='Couro' else 0.
        vc = nos.new("ShaderNodeVertexColor")
        vc.layer_name = "Cor"
        vc.location = (-680,60)
        tex = nos.new("ShaderNodeTexImage")
        tex.image = texturas[nome]
        tex.location = (-680,410)
        if nome == 'Mechas':
            corte = nos.new("ShaderNodeMath")
            corte.location = (-300,-90)
            corte.operation = 'GREATER_THAN'
            corte.inputs[1].default_value = .49
            link(tex.outputs['Alpha'],corte.inputs[0])
            link(corte.outputs[0],p.inputs['Alpha'])
        mix = nos.new("ShaderNodeMixRGB")
        mix.location = (-300,300)
        mix.blend_type = 'MULTIPLY'
        mix.inputs[0].default_value = 1
        link(tex.outputs[0], mix.inputs[1])
        link(vc.outputs[0], mix.inputs[2])
        link(mix.outputs[0],p.inputs['Base Color'])
        MATS.append(mat)

    def v(x,y,z,k=1):
        p = bm.verts.new((x,y,z))
        p[tom] = k
        return p

    def face(pts,c,lisa=True):
        f = bm.faces.new(pts)
        f.smooth = lisa
        f[painel] = parte
        f.material_index = (5 if c==FIO else 4 if c==ROSTO else 1 if c==PELE else
                            2 if c==CAB else 3 if c==COURO else 0)
        rgb = [((c>>s & 255)/255)**2.2 for s in (16,8,0)]
        for l in f.loops:
            l[cor] = (*rgb,1)
        return f

    def unir(a,b,c,fechar=True,lisa=True):
        for i in range(len(a)-int(not fechar)):
            j = (i+1)%len(a)
            face([a[i],b[i],b[j],a[j]],c,lisa)

    def volta(n,offset=0):
        return [2*pi*(i+offset)/n for i in range(n)]

    def aro(x,y,z,w,d,n,offset=0):
        return [v(x+w*sin(t),y-d*cos(t),z) for t in volta(n,offset)]

    def meio(z,w,y,d,n,k=1):
        return [v(w*sin(t),y-d*cos(t),z,k) for t in volta(2*n)[:n+1]]

    def placa(coords,c):
        face([v(*p) for p in coords],c,False)

    # Do queixo ao alto do crânio. Cada perfil define o relevo da linha
    # mediana até a têmpora e a profundidade da nuca.
    cabeca = [
     (1654,25, 87,87,86,85,83,75,55, 40,  8),
     (1664,43, 97,97,96,95,92,84,67, 28, 31),
     (1679,59, 93,93,92,91,88,74,53, 14, 56),
     (1688,62, 99,98,97,95,90,74,53,  9, 68),
     (1697,65,103,102,100,97,91,75,55,  4, 76),
     (1705,65,102,101,99,95,90,76,56,  0, 82),
     (1713,67, 99,98,97,94,89,78,58, -3, 90),
     (1721,69,105,104,102,99,91,80,62,-7, 98),
     (1726,71,116,114,106,103,93,83,65,-9,101),
     (1733,72,120,117,103,96,91,85,67,-9,105),
     (1757,76,108,104,94,90,91,87,68,-8,110),
     (1765,76,104,100,93,92,95,89,66,-7,111),
     (1772,76,103,100,93,90,91,86,67,-7,111),
     (1781,76,102,101,99,98,97,92,71,-7,110),
     (1798,77, 99,99,98,97,94,88,72,-6,106),
     (1827,77, 91,90,90,89,86,82,67,-7,100),
     (1863,55, 58,58,57,56,54,50,40,-4, 69)]
    anterior = None
    for z,w,*ys,lat,nuca in cabeca:
        xs = [0,6,11,16,28,45,61]
        a = [v(x*min(1,w/73),-y,z) for x,y in zip(xs,ys)]
        a += [v(w*.94,-(ys[-1]+lat)*.52,z),v(w,-lat,z),
              v(w*.91,nuca*.52,z),v(w*.59,nuca*.87,z),v(0,nuca,z)]
        if anterior:
            unir(a,anterior,ROSTO,False)
        else:
            face(a[::-1],PELE)
        anterior = a
    apice = v(0,8,1884)
    for i in range(len(a)-1):
        face([apice,a[i],a[i+1]],PELE)
    # Pavilhão da orelha e concha.
    orelha = None
    for x,w,h,k in [(71,19,34,.8),(84,16,32,1),(87,10,24,1.1),(81,7,18,.47)]:
        a = [v(x+h*.12*cos(t),5+w*sin(t)+5*cos(t),1743+h*cos(t),k) for t in volta(8)]
        if orelha:
            unir(orelha,a,PELE)
        orelha = a
    face(a[::-1],PELE)

    # Camisa e carcela. Omitimos o tecido oculto sob as costas do blazer.
    ang = [0,.061]+[i*pi/10 for i in range(1,11)]
    tronco = []
    for j,(z,w,y,d) in enumerate([
     (1104,155,10,104),(1133,170,8,115),(1203,159,9,111),
     (1318,179,11,119),(1418,198,5,130),(1496,200,1,122),
     (1567,184,9,99),(1598,60,9,66)]):
        a = []
        for i,t in enumerate(ang):
            h = z
            if j==6:
                h -= 20*sin(t)**2+max(0,cos(t))**8*48
            if j==7:
                h -= 36*max(0,cos(t))**4
            k = .61 if j==0 else 1
            if j in (1,2,3):
                h += 13*sin(7*t+j)*sin(t)
                k *= 1+.145*sin(8*t+j)*sin(t)
            a.append(v(w*sin(t),y-d*cos(t)-(2 if i<2 else 0),h,k))
            if j==7 and i==2:
                a[-1].co = (37,-59,1570)
        if j:
            for i in range(11):
                if 1 <= j <= 6 and i>=3:
                    continue
                c = PELE if j==7 and i<2 else PUNHO if i==0 else CAMISA
                unir(a[i:i+2],tronco[-1][i:i+2],c,False)
        tronco.append(a)
    for z,w,y,d,k in [(1620,56,5,59,.9),(1660,51,7,60,.67),(1710,58,13,63,.77)]:
        b = meio(z,w,y,d,11,k)
        unir(b,a,PELE,False)
        a = b
    for j in range(1,6):
        p = tronco[j][0].co
        face([v(5*sin(t),p.y-2,p.z+5*cos(t)) for t in volta(10)[:6]][::-1],VINCO,False)
    # Gola aberta com pontas dobradas.
    a = meio(1612,68,7,76,10)
    b = meio(1593,66,8,78,10,.79)
    a[0].co = (21,-84,1589)
    a[1].co = (34,-82,1606)
    a[2].co = (49,-62,1608)
    b[0].co = (7,-119,1514)
    b[1].co = (58,-140,1488)
    b[2].co = (62,-118,1555)
    unir(a,b,GOLA,False,False)

    # Blazer independente, com abertura frontal, forro aparente e lapelas.
    PALETO, LAPELA = 0x595248, 0x675e54
    parte = 1
    casaco = []
    for j,(z,w,y,d,inicio) in enumerate([
     (936,225,9,160,.45),(1064,196,6,146,.33),(1189,182,6,138,.28),
     (1315,200,7,145,.32),(1418,214,5,155,.38),(1495,214,3,147,.39),
     (1572,221,6,124,.41),(1609,72,3,89,.65)]):
        a = []
        for i in range(11):
            t = inicio+(pi-inicio)*i/10
            h = z
            if j==0:
                h += 35*max(1-i,0)-7*sin(t)
            if j==6:
                h -= 18*sin(t)**2+54*max(0,cos(t))**5
            if j==7:
                h -= 17*max(0,cos(t))
            x = w*sin(t)
            if j in (4,5,6):
                x = w*sin(.4+(pi-.4)*i/10)
            a.append(v(x,y-d*cos(t)-(10 if i==0 else 0),h,.8 if i==1 else 1))
        if j:
            for i in range(10):
                if j in (5,6) and 3<=i<7:
                    continue
                unir(a[i:i+2],casaco[-1][i:i+2],PALETO,False)
        casaco.append(a)
    borda = [a[0] for a in casaco[::-1]]+casaco[0][1:]
    forro = [v(x*.96,y*.93,z+3,.52) for x,y,z in (p.co for p in borda)]
    unir(borda,forro,PALETO,False,False)
    parte = 4
    lapela = [(52,-141,1190),(65,-156,1322),(83,-163,1424),(74,-156,1481),(61,-99,1586)]
    ponta = [(58,-141,1190),(123,-146,1346),(168,-126,1460),(111,-153,1473),(66,-92,1589)]
    unir([v(*p) for p in lapela],[v(*p) for p in ponta],LAPELA,False,False)
    placa([(111,-153,1473),(151,-130,1510),(72,-86,1594),(64,-94,1588)],0x49443e)
    # Abas dos bolsos, em dois planos.
    unir([v(90,-131,1089),v(150,-93,1081),v(185,-47,1072)],
         [v(93,-135,1040),v(156,-104,1034),v(193,-53,1028)],LAPELA,False,False)
    parte = 2
    # A cava do blazer é o primeiro anel da manga.
    manga = [casaco[5][3]]+casaco[6][3:8]+[casaco[5][7]]+casaco[4][7:2:-1]
    # Eixo da manga inclinado com o braço. Pregas junto ao cotovelo e ao punho.
    for j,(x,y,z,w,d,grau) in enumerate([
     (250,5,1475,77,91,49),(282,8,1398,67,76,27),(334,13,1296,57,63,28),
     (349,12,1276,62,67,24),(359,9,1257,57,61,25),(385,1,1207,59,63,25),
     (443,-24,1085,51,57,25),(468,-39,1029,51,55,25),
     (466,-37,1031,36,42,25),(480,-44,1002,36,42,25)]):
        u = radians(grau)
        a = []
        for t in volta(12):
            s = 14*sin(3*t+j) if j in (2,3,4,6) else 0
            r = (w+s*.32)*sin(t)
            a.append(v(x+r*cos(u)-s*sin(u),y-d*cos(t),z+r*sin(u)+s*cos(u),
                       .52 if j in (2,6,8) else 1+.014*s))
        unir(manga,a,PUNHO if j==9 else PALETO)
        manga = a


    # Palma afilada e quatro dedos que partem de arestas comuns nos nós.
    for x,y,z,w,d in [(478,-44,1006,27,35),(495,-51,957,26,46)]:
        b = [v(x+w*sin(t),y-d*cos(t),z+.38*w*sin(t)) for t in volta(12)]
        if z==957:
            unir(a[:11],b[:11],PELE,False)
            polegar = a[10:]+[a[0],b[0],b[11],b[10]]
        else:
            unir(a,b,PELE)
        a = b
    b = [v(502,-97,929)]
    for i in range(5):
        b.append(v(522,-94+21*i,914+2*(i-1)**2))
    b.append(v(506,-6,942))
    for i in reversed(range(5)):
        b.append(v(488,-94+21*i,904+2*(i-1)**2))
    unir(a,b,PELE)
    face([b[0],b[11],b[1]],PELE)
    face([b[5],b[7],b[6]],PELE)
    for i,L in enumerate([80,89,84,65]):
        a = [b[i+1],b[i+2],b[10-i],b[11-i]]
        for j,(dx,t,w) in enumerate([(6,.4,12),(2,.72,10),(-5,.94,8),(-9,1,5)]):
            y = -83.5+21*i+(i-1.5)*t*3
            z = 909+2*(i-.5)**2-L*t
            r = 9-.7*j-.42*i
            q = [v(505+dx+s*w,y+u*r,z+s*(3-j*2)) for s,u in [(1,-1),(1,1),(-1,1),(-1,-1)]]
            unir(a,q,PELE)
            a = q
        face(a[::-1],PELE)
    a = polegar
    for x,y,z,w in [(476,-94,944,16),(474,-108,920,12),(478,-115,897,10),(481,-114,891,7)]:
        b = aro(x,y,z,w,w,6,-1)
        unir(a,b,PELE)
        a = b
    face(a[::-1],PELE)

    parte = 3
    # Cós e quadril. Os dois últimos vértices da virilha ficam no plano de simetria.
    a = None
    for z,w,y,d in [(1104,166,10,113),(1064,170,11,116),(1017,186,18,124),
                    (958,193,23,130),(912,195,20,124)]:
        b = meio(z,w,y,d,9)
        if not a:
            borda = tronco[0]
            for i in range(9):
                unir(borda[i+1:i+3],b[i:i+2],COURO,False,False)
            face([borda[0],b[0],borda[1]],COURO,False)
            face([borda[10],b[9],borda[11]],COURO,False)
        else:
            unir(a,b,COURO if z==1064 else CALCA,False)
        a = b
    a += [v(0,51,901,.6),v(0,-38,900,.55)]
    for j,(x,y,z,w,d) in enumerate([
     (101,14,850,96,109),(128,3,694,83,91),(152,-13,564,69,74),
     (157,-15,534,68,73),(163,-9,502,70,71),(174,8,423,70,80),
     (192,9,263,59,66),(200,2,153,61,67),(201,1,122,69,76),(202,-4,90,67,86)]):
        b = []
        for t in volta(12,-1.5):
            dobra = j in (2,3,4,7,8,9)
            dy = 14*abs(cos(t))**14 + (7*sin(4*t+j) if dobra else 0)
            h = z+(10*sin(3*t+2*j) if dobra else 0)
            b.append(v(x+w*sin(t),y-(d+dy)*cos(t),h,
                       (.54 if j in (3,7) else 1)*(.9+.13*abs(cos(t))**8)))
        unir(a,b,CALCA)
        a = b
    # Fivela, passador e sapato com biqueira ligeiramente aberta para fora.
    placa([(0,-108,1067),(30,-107,1067),(30,-107,1101),(0,-108,1101)],0x92877a)
    placa([(0,-109,1073),(24,-108,1073),(24,-108,1095),(0,-109,1095)],COURO)
    placa([(57,-102,1056),(73,-96,1056),(70,-95,1108),(54,-100,1108)],CALCA)
    sola = [(0,-209),(43,-202),(60,-169),(60,-99),(48,-21),(44,63),
            (33,87),(-28,87),(-43,64),(-43,-14),(-58,-104),(-54,-171),(-35,-201)]
    a = None
    for j,(z,esc) in enumerate([(0,.97),(20,1),(26,.95),(42,.93),(56,.79),(128,.72)]):
        b = []
        for x,y in sola:
            q = y if j<4 else (y*.84 if j==4 else y*.33+12)
            h = z + (6 if y<-170 else 0)
            if j in (3,4):
                h += (14 if j==3 else 27)*min(1,max(0,(y+165)/125))
            b.append(v(202+esc*x-.13*q,q+.13*x,h))
        if a:
            unir(b,a,PRETO if j<3 else COURO,True,j>2)
        else:
            face(b[::-1],PRETO,False)
        a = b

    # Tiras de cadarço sobre o peito do pé.
    for i in range(4):
        y = -129+12*i
        z = 91.6+7.4*i
        tiras = [[v(202+x-.13*y,y+.13*x+dy,z+dy*.62-.091*abs(x))
                  for x in (-23,0,23)] for dy in (0,4)]
        unir(tiras[1],tiras[0],PRETO,False,False)

    # Espelhar a anatomia e o vestuário. A franja e os aviamentos são assimétricos.
    bmesh.ops.delete(bm,geom=[p for p in bm.verts if not p.link_faces],context='VERTS')
    bmesh.ops.mirror(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
                     matrix=Matrix.Identity(4),merge_dist=.01,axis='X')


    bmesh.ops.reverse_faces(bm,faces=[f for f in bm.faces if f.calc_center_median().x < 0])
    # Botões em apenas uma aba e bolso superior embutido.
    parte = 4
    for x,y,z in [(79,-133,1093),(68,-138,1183)]:
        face([v(x+9*sin(t),y+3*sin(t),z+9*cos(t)) for t in volta(8,0)][::-1],PRETO,False)
    placa([(133,-128,1360),(179,-83,1370),(179,-86,1380),(133,-130,1370)],LAPELA)
    # Calota e mechas curvas, com recorte feito pela silhueta das placas.
    a = None
    for j,(w,d,z) in enumerate([(43,54,1890),(74,90,1863),(86,110,1820),(83,106,1768)]):
        b = []
        for t in volta(18):
            h = z
            if j==2:
                h -= 14*(1-cos(t))
            if j==3:
                h += 50*cos(t)-28*max(0,-cos(t))
            b.append(v(w*sin(t)-6*max(0,2-j),6-d*cos(t),h+2*sin(t*4),.72 if j==3 else 1.14))
        if a:
            unir(a,b,CAB)
        else:
            topo = v(-19,4,1900)
            for i in range(18):
                face([topo,b[i-1],b[i]],CAB)
        a = b

    def mecha(pontos,t):
        a = None
        for j,(x,y,z,w) in enumerate(pontos):
            if not w:
                p = v(x,y,z,.68)
                for i in range(2):
                    f = face([a[i],p,a[i+1]],FIO)
                    for l,(u,h) in zip(f.loops,[(i/2,.25),(.5,.01),((i+1)/2,.25)]):
                        l[uv].uv = (u,h)
                return
            b = [v(x+s*w*cos(t),y+s*w*sin(t),z+s*3*cos(t+j),.85) for s in [-1,1]]
            b.insert(1,v(x+3*sin(t),y-3*cos(t),z,1.39))
            if a:
                for i in range(2):
                    f = face([a[i],b[i],b[i+1],a[i+1]],FIO)
                    for l,u,h in zip(f.loops,[i,i,i+1,i+1],[j-1,j,j,j-1]):
                        l[uv].uv = (u*.49+.01,.99-h*.74/(len(pontos)-2))
            a = b

    for i in range(2,15):
        t = i*pi/8
        h = 1750+43*cos(t)+13*sin(5*t)
        pts = []
        for j,(w,d,z,r) in enumerate([(63,77,1872,16),(86,109,1830,24),
                                      (88,112,h+25,21),(80,103,h-17,0)]):
            u = t+.10*sin(j*1.9+i*.36)
            pts.append((w*sin(u),7-d*cos(u),z,r))
        mecha(pts,t)
    for s in [-1,1]:
        mecha([(63*s,-51,1850,18),(77*s,-63,1820,23),(80*s,-46,1786,18),
               (78*s,-38,1738,0)],s*1.19)
    # Ondas assimétricas que emolduram os dois olhos.
    for i in range(7):
        x = -70+21*i
        k = -1 if i<3 else 1
        y = -116+.008*x*x
        mecha([(x*.48-19,-27,1885-abs(x)*.18,12),
               (x*.75-11,y+41,1868-abs(x)*.21,18),
               (x-5*k,y+5,1842-abs(x)*.24,19),
               (x+5*k,y-1,1818-abs(x)*.21,16),
               (x+7*k,y+3,1806+11*sin(i*3.8),11),
               (x-3*k,y+6,1788+10*sin(i*3.8)-.16*abs(x),0)],x/103)
    for i in range(4):
        x = -56+i*33
        mecha([(x*.46-16,27,1888,11),(x*.67-11,-32,1899-abs(x)*.24,18),
               (x-6,-87+.24*abs(x),1872-abs(x)*.2,21),(x+5,-110+.008*x*x,1842-abs(x)*.31,18),
               (x+7,-120+.008*x*x,1802+11*sin(i*5),0)],x/100)

    # Normais, UV frontais e oclusão ambiente suave nos vértices.
    for e in bm.edges:
        if e.is_manifold and e.calc_face_angle() > .98:
            e.smooth = False
    bm.normal_update()
    for f in bm.faces:
        for l in f.loops:
            x,y,z = l.vert.co
            if f.material_index==4:
                u = .5+x/166 if y<10 else (.992 if f.calc_center_median().x>0 else .008)
                h = np.interp(z,[1654,1688,1697,1721,1765,1781,1855,1884],
                               [1251,1055,985,828,492,393,26,5])
                l[uv].uv = (u,1-h/1254)
            elif f.material_index==2:
                angulo = atan2(x-16,8-y)
                if f.calc_center_median().x>16 and angulo<0:
                    angulo += 2*pi
                l[uv].uv = (angulo*1.7,.32+.66*(z-1680)/220)
            elif f.material_index in (1,3):
                l[uv].uv = ((x+.63*y)/128,(z+.5*y)/128)
            elif f.material_index==0:
                lado = 1 if f.calc_center_median().x>0 else -1
                if f[painel]==3:     # calça
                    u = 380+abs(x)-209+.13*z+.14*y
                    w = (z-65)/962+lado*.014
                elif f[painel]==2:   # manga
                    u = 390-1.21*(abs(x)-350+.47*(z-1260))+.13*y
                    w = (z-1015)/530+lado*.024+.0007*y
                elif f[painel]==1:   # blazer
                    u = abs(x)+.12*abs(y) if y<0 else 130+.5*abs(x)
                    w = (z-880)/768+lado*.015*min(1,abs(x)/85)
                elif f[painel]==4:   # lapelas, botões, bolsos
                    u,w = 42+.65*abs(x),.54+(z-1200)/1000
                else:               # camisa
                    u,w = 118+.65*x,(z-1080)/825
                l[uv].uv = (max(3,min(509,u))/512,max(.006,min(.994,w)))
    arvore = BVHTree.FromBMesh(bm)
    for p in bm.verts:
        n = p.normal
        eixo = n.orthogonal().normalized()
        outro = n.cross(eixo)
        sombra = 0
        for i in range(12):
            t = i*2.39996
            h = ((i+.5)/12)**.5
            d = h*n+(1-h*h)**.5*(cos(t)*eixo+sin(t)*outro)
            dist = arvore.ray_cast(p.co+n*.65,d,105)[3]
            if dist is not None:
                sombra += (1-dist/105)/12
        p[tom] *= (1-.77*sombra)*(.90+.23*n.z-.075*n.y-.07*n.x)
    for f in bm.faces:
        for l in f.loops:
            k = l.vert[tom]
            x,y,z = l.vert.co
            if f.material_index==1 and 1590<z<1711:
                k *= .92-.43*exp(-((z-1655)/27)**2)
            if f.material_index==4:
                k *= 1-.46*exp(-((z-1800)/18)**2)
            r,g,b,_ = l[cor]
            l[cor] = (r*k,g*k,b*k,1)
    bmesh.ops.scale(bm,vec=(.001,.001,.001),verts=list(bm.verts))
    malha = bpy.data.meshes.new("Social_190")
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    malha.color_attributes.active_color = malha.color_attributes["Cor"]
    malha.color_attributes.render_color_index = 0
    obj = bpy.data.objects.new("Personagem_PS2",malha)
    cena.collection.objects.link(obj)
    for mat in MATS:
        malha.materials.append(mat)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.context.view_layer.update()
    malha.calc_loop_triangles()
    total = len(malha.loop_triangles)
    print(f"{obj.dimensions.z:.6f} m | {total} triângulos")
    assert abs(obj.dimensions.z-1.90)<1e-6
    assert 2500 <= total <= 4000
    assert all(t.area > 1e-10 for t in malha.loop_triangles)
    if not bpy.app.background and bpy.context.screen:
        for area in bpy.context.screen.areas:
            if area.type == 'VIEW_3D':
                vista = area.spaces.active
                vista.shading.type = 'MATERIAL'
                vista.region_3d.view_location = (0,0,.97)
                vista.region_3d.view_distance = 3.65
                vista.region_3d.view_rotation = (.70710678,.70710678,0,0)



# Dados JPEG em Base64. As imagens de origem são lidas em memória temporária.
ROSTO_JPG = """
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
"""

SARJA_JPG = """
/9j//gAQTGF2YzYwLjMxLjEwMgD/2wBDAAgGBgcGBwgICAgICAkJCQoKCgkJCQkKCgoKCgoMDAwKCgoKCgoKDAwMDA0ODQ0NDA0O
Dg8PDxISEREVFRUZGR//xACEAAACAwEBAQAAAAAAAAAAAAADAgUBBAAGBwEBAQEAAAAAAAAAAAAAAAAAAAECEAABAwIDBgQFAwIE
BQUAAwEBAAIRAyExQVFhgXHBEgTwIrGRBaEyE9Hh8UJSIxSCYnIVsgYzQ3OSU6LCYzQkgxEBAQEBAAAAAAAAAAAAAAAAABEBMf/A
ABEIAgACAAMBEgACEgADEgD/2gAMAwEAAhEDEQA/APH/AHLRaBh7fOVlkuMbOSCoMa7iSMP0QnNw22QBqp9504mbZgQo9wPyzQVE
i7vWk5RsOwWUX03voEAbq3cdRxxA/Cyum3AIAJ90g55cOKW/ogBy8unYTB8QrZdx44b0ADLXEm0wTxWoNHSSMyUAZekybbytTxjC
AMvQerMXt7rcxpMEn+XMIAj2hweJBPg+IUg6mBedcN6AKohwbh/TA8c0Lr6ZEg8UFRupVOlpwvYWGMGVjp1yIkkfhBUbfudWMYWE
Y4clkFUe854WQVDVZdPHgh9YMygqODT0iIsfewVfU0RiDyQVHXsS5sdIsNZcguwBM/Q3X+p21ABajhJEZoBeS7egAxESdpSBxO25
yQBdy6+zgi/bHlmcR4sgAfVLpib48EVoaCgAUOdHLxgigDLG/JAAiwmADhYrQ60f7fzgEACdTHln+nFVUuR/txlAHOgDgAg1Sdcg
gAdap6BKfM6crIAoPIv5sfe6K0C+B82HgIAGzuXtwtfb6Jm05IyE+MUAUzvarCCCeEKvskkeMkAHofEawIuYkcUOj29wdqCokqXx
J8tv1YCCMEChRLXQNn7IKjSe46sjEHAkC4wS9HQ0yUFRBsP0jmlbMhAGqnNsB+yqlPzxQBrafLlnPBJMNttugAfc9xYbJHqsXcGT
ZAFMeXumNfRX2+OKANNIXwCNRbnfDkgAlOn1Xi98Y2ZIlLfifRABm0mhxsLcUX+P+Y/NAHBghsACRG4FOSbDPxbBBUcQJZYfxtsA
CapctOYAyyQVAHua6dA4Zcc1VbyMMCEAYu6qtDYWLuXk58UAAeeojxmuaLoA00aeE6I3bgkDxiUACq0YOGa1VadwdvNAGGnMjf4C
Ys6XbkAS/bMD2tEa4IfYvBAE6+qAN47ZsCwwA9UemcpJsJw09kFEb3g6O5fhjeFfxAk93VP+s/IlARnDRLrZbrIYeRMyfKgB/tiT
+dqIyS0209d6ABfbF+KL/GTmdNiAM76YjDW6I+SPf1QBm6SHDDL5JnN84nYgDQw2HjMpqYsCOF+KAKqu6RsSd07pbKAML3S470lP
zPJ2oAk+xES7QfNFpgUe3cTm3x+UAYO8qf3COI9VncS986oAPTp/2a14PQwW29Zy4IraYNKsCTiwCMMHWIwIvqgCnUCKrWgyA1wz
j/uOFhFsFpbDagg4MFoAEFz3cM8rIAB9kNBNvXDei1nBzTM3G5AAQ2M9pC2iiHGBGHy/QICsAJ/f9VpdQ6b+voggxm8RFp33Rei1
xnZAAIMiYwWj7eHD8oAGdmgRA2I4afqgAYNk8W3cygChPXvVkQfZADy4AW1SnPWUAGc/qP54If6IAOHxnmBF9iFg++uaACF0nXG1
4z0uknqMg6oAQtkHGZGfJEabG2iAEaz6c7orThltAQALod8j6LSACbyMeaAMzWW2Ihq9MiLWxz+eiABlh6RBz5apvutc3KSc+AQA
FjJLWuPUehtx/udsHjNFY+7RjDGiR/udsHjNADig3qE680wqDrtrqgC/tCxuMfVWKnV05eqAGDBYC1wLyOSUPJAjGyALa3UzjnGR
SS4C4kmfRADOIEYYlCeSGYZlAHVHxgYsFkfUd1AdM2Hy10QAV5kjgENwOuQ3WQAtWD7D03qnC59DmgChA9h6IhZJHEIApv8ALjOu
aJ0QOP5QBdMYDQo9KnDp25oAFTZe97H0RvptGR9EAU20Toc9iXqbfUAoKg7XhsEahZHVZI+Q90ANUrWgTE2Quif3w9kAYWXCWjiN
EAbKN7eMFdIAAHL2QB1YgN3c0Hu6gaNbeAgDJUMuG5ILlAGrtwJHFNSbBF80AbqQHyPoVVCSBjgfRAB6IjxsXUcRjjrjZAGpt2zt
HuraYa62mmuqAHiwg5kfILi6IG38bkFF1AAWEibDD53VdwelrczAy2oIrB3dSAcfdZ656nHxmggx1Li3gq3xCAEaDG4ogEAcCgA/
bzbHwVdDIIA3lucZ6n90WkJbac0ARldmexbK1ImeGzYgDN2p8w1/VIwlj8PEoAnu3PmaBGA5Kvh7+p9MCMWifZBRGd/UnvK//qO9
Sg92Qe5qH/W71KCBGyZ8Zrqd58ZoA1U5aM8sU9MwPYfIoAUExtlMNs4n0QAlQEiw8Sqfp5oj8oACQS8A6jlwRmAdeGYQAQdIaMAE
lep0tjCf0QBh7uppog1T1FAHdqzqctnY04cDGiACfEH/AG2NZb6eSzfEXh740EfNAGekJIT0crZIA1f2i13V/wDM25GA8ovsvfVX
1u6LC33ydMPt/SZF7Xi8IAVxaHGJH9umBl/AE+NFbzL3i2DBYg4U257EAALzhjw4runEwgDeK8Btw4jL9fxoghnW2dlzOz1QVG5j
2VZxExGJgk4X+V1HNLqZsTa+O3ioqolf8Iekk6jDaNNyz0e+6Qb6Xk2g4jbqiRRT6PSLeLrWajKsmYkXkcIvFyVRFYOi2/ktLqXl
2Tt0QQZOn09Cj9E9OOw79UAZnNPyC0OZbd4lAGYA3HD0RCzjEIA4txsRtTOsDN5G/BAAnWd7clzsc8kALgTfVMR5zvQAzBIzOHNd
TmDu9UAEvaNFTnxH1WmwQAeCSBGZsgmq4vwm40+aAOrU3HCAIFlTaphxIAwQAIUM4J81/ZH+6C0f7uSABtbPSOmPK3Gf6nYTOGiN
TdduY6W2j/U7GR+UAUO36eM/mFo6zckfy2/OEACpULAxnqjfc+n9NiAoLKYDhYjaidXmAF74+JQRQoAIOOPomDiYwi/oggFUAMY5
8k75j35IAyuaLcBxRHDDH6R6IAF0QRu9ETpJeN3ogBGsnqkfPajNgNM+L32IARrJByvy4IrS0yLnGflgEAV9vyjf64o1oAwtpfEo
A4QDlnzVOLeo53No4oAzuIdPA4cFTuMY/MIAHFiYyhc0uh1ssd4QAjKZ9TJzsVop0ycv4m5QA7KXkjONmdv1Wv7fQ1x9hmgK83Qx
ur7e+OCCDVIg8cNyX1ugDF3d3RM4JapmogC2NsE7QSPHBAGikJIyvmroiDvQBro4Hen7cE5DPTagCqZgjWfwmMjovllxQBpYZMTl
rtCRhuf9v4QFGwi/8j84SDUf1TwsgIrvXdDBOJGXEoXfus2dMN6AI+pYu8ZpKjom/iUAD+r3XNQAUtsN6c2aN/qgC6MAt3LmYj8b
EAS3afTuJ2YJO1w3H0QVDvaD1Xy5jBHFP6jHiUAQ9amQcVuq0/aOSACfCnH7zB/qARvh1Etrg4mZw9LIKISr/wB2of8AU5U8TVdO
ZKCC2cMwi0xIjUoA0MmPGidjbb/QYIAQXG/kjdMNnaeSAMz5wGmausPQIA6ek70j+oOAxugDP3DpjD1VOFtqAAtZJbtn1WihT6iD
xyQBsoD7TJgfTqq7gtZTAGmezFAET3L+qqUM+d6ANNIQRhH7JqbZIQARz6QpyRfrffqGpwbFrjPimbTaabOptTB0Fv8AqfUw2Sbo
AWB96qP9briMANiYu89UjOpUx/3kYoAWoPKcfA0VPcS0+qACdkMsbj0+SzdpWA98igCRrdr1ThhrbFaaFRtRpBidgzJQUYPsmm07
ss+aljQa9hiCYB+ccdqIiohrntzwnXTT8rRV7YsndHj1VECNrauIM6bEJ1NwB48kAaRUFtb5i11juIxzQBr6jGyBjxQWvMAHTnKA
L6pxJ8FVNhG31QB1V064clT8d3JAHHKTkqJsEAU433rrdUmMfVADCw3cwraQP/aYQBYFtMVf8cdePqgC4EjdfxkubHl8ZoA4tmcP
BxTYkkHxKAFYzDHHkikwLRjyCALa7piwswQL28zrXn2Czgl1x/SMgP5O2lAGouxBxnTaVn6jLsPEoKgtQiBv5BAJJA4nxdABmfWN
3olaIcN3goAcRJ4KgBJzscUAc7zNHE24xtVkAAb0ADdxP0iVz+nGchiEAX1w/eNZyQyf7m870ALU7kNAibmM/WELoDy0m0Em2e7T
NAGum7ygkQek7SJOGSH9wC2zPigqLqPkjDAa7cNqFUqGRByAQVBaj4Lv82EysplxMT/LKdUFQRpJngdybt6cexQAelSLjcrX27Ik
4+XGMLjegKZjWtd5r8ZicoE3VVqrS+LNyGB/iZ4WUUGXualgLuzIw90CsYGOUAbsUARdD1hNQH08EEBXnfYrqn0+M0AYLl3umbjv
QBoDYamaAWBABKQIdvC5tnfOyAN3bxO9ZqJBqQ6QAZx01xzx1QBucPpkHDjmmaOoN57kALcG/wDTlwwzWp1KxuMsAgAVIWE6ozWD
pMQCDyKCiM79/wDcA/ptnqgd4+apO0+qCDK93UT4zSAyTbxKADUxYceSdmG/LggBnYbuaexgDKPVAAmHzHHP0Smzs80ASXbOIG4j
FZ+3qQN3MIAl2OLgQbYZ8VmpVB80FRpLZccxO2LRxTh0yRBuYw5oKD9pAeb5PN9jXK+3u55Ef9uriP8AQ5RQeaP1uvP7pukS6PF0
EBaIFv8AdqiUbdPFAGtgDQDfF3JcyLC+eiAKc6cLiTJ22XWAEGMeSAM9c3jYLRsVdxG+B8wgDO/6p26ob3eaNqAFOS5l40lAGyhT
DWCeHoiz0sFhN+SAMffPkYHCPnjvQe6d1xHi5QBmYCXb09NvmvqgA9MkO4pmRM7DKAGZ1ltEhxjoZMXsXibR/q/VEZUIdSAEdLKP
0iCf+3AMzayCoA7AnUk55uJVgg02awPndAAnk9CSvYY5WQBnYSx6LUZ0uKANPb9wW23YoDc9ZQB6Lt+5/txJvF7e6je3qO6emcCP
eFFUSrwHxe5Bj3xQBUd0tuc/XXiiA59IBhIaYvjy12wnD5icLibqoDC+nNyIxthkMEWqRFsRNzuVEGM2LfGaeNMboAps4eJTCTN0
AUW66ck4EYzMDBAAi0xEI5bpGAQBncLk/roiOabzrmgCoJPuPAVxLhbxCAFg7tqfpJabXQBzGwBw5q2+WLR+6AKMt6vGaIRd3G3u
gAXW4gccwn6JLcCerxigCqc1C2CJ6W3y+p6KxsBvVEwMI1doT84OxADClDjO29tqZ9S8QMdtkBSljQPf1Q3kxOFzlwsggbqAcMMt
2GKGJLgeHvCAGDw2bZH1QDJJE5IAI6pLRv2wg3sOPJADOd1a4Dxoui+4IAqfM7HNO5sF2OeO9AA8Ix8QnANvGaAELSY3+qK0WuBn
6oAH0eZtv6Voa2CP8vJAAWU5dsvzWlg10MIAJRpgcQDyuitHS0m2GedwgKI7ysIEk9OuFx4lCe8SeAthmEACDemSWHMCTGR8bFn7
qqRgcPc2QBnqPDyBHur7an13JJcgIxUsoyGKH27skAGqGGnHAJiARqgDLTGeN0WIlADA+X39EowQAVv1TfJU0ku3oAv7pp1BAnzc
88cE7aZNQHQ4a8UASNAkhkuBvpjgr7fpIY3b4G1AG4wGnaRsi29MQA3EC49oyCCgT39NKob5bNbIPeOP2nCRFo+dgIQBB1jMnUnN
JVdI90ECMJJPjNWwWQBoZMb+SZgkeNEAO0XHAQERguOAtuQBle2ThkVpewYnQoAH2/j3XN8pMA+CgDTPSZ2/neraOoTOYPqgA3a1
7HESDmPdZCCy4xM5bEFR6Gk8NZWe0C1Gpef9MaSo/sHudSrhwP8A2XD02oKI4N6y6JxGe1aqIZJiMcPfVBA1OnAHHDciio1rekwZ
Jw3IAsjpcDs3XlBqdxu8oQA734TGaj39wcNiAD16nV7AfJYn1JNtnogBjd54lXSb1vvqgA1Clhx5ItJpkEWi2OzxsQBdchjMxbmh
9w4QBPiUAYnQdqYwSPGaAFptBNtqZh0jP0QAwFnRkw/unmGPMfxKAHLg17oawENAuT1GGk2xwi820VVHknuB0AQHCS3SnV22Jyug
AYBbTbbJt/8AKiunoDdOQCAI7upGxX3InNAGuvQ+3U3kFSnd0gcROmE4BAVEOpn5rSaZAdpb1QQD7d0WkZIlFkuPA+P0QBuYJaLi
fmZzVgBvTsEGDjmoqhHi7Rhh8yiVNeGmU2t+6AMxEAAwbm10V0uAvFzntQQBYwWki+3VFDQ2DjobaoCkDRB4cwmdDZGkjLkggprP
Kd2Uaqg8EGJxz3oA7pMtmcArmS3aAgBHCZ46JsJ8ZoAXpAcMZt6bUxxFtEAIBbDTmm6rDcgBeqwnbhxVkYb9NSgCnYu8ZrnZkeLo
A6BA48grLm9InXkgC2gw3CA1twXH+T9eVkL7vQGiCD0Dh9T8OO2UAHc0B2/8oP3XOfv02oAsjyjfyVyOm5zNvZAFtBJF9LbkzYkR
/p4ZIAzvGI2KyLlACAdMX1XOabcTyQA0xYTgOaqcI/pHNADE+c78lxJLowuceCALbeLZWXNEaYFADC4w8XKoR8ggDQ36hAzAwB0S
NdDra7ckAGYIOORyw2BC+6IOBtb3QVB31BENJyAyz+awOrTMbEFQd1SOrMxzxxWR7/KZmbeNqCoVznPqCML/AKlXQxnYb54IAkO1
p9DQZ8eAqonDpOAz4Z6oKPNUnQZVUvHsggkKZ6moFJxEjYUAObyqdefGaAOGF9VzRIQA+B9lwkO3BAB6R8843PNVSaS870AbqTg2
DexvholYzyjjy9kASDXyBMXPphqkY0wzE+2u5BRj+JVLEA9NwceNoWb4i89bvGqAiNqO0SlABaXtZNTBkcOSANLbDOAmaBGPiEAE
a4TacNf9K4C+7b/TqgBiJH+X8Jh0xecMkADFMt6s0YNlpg5D1QBdM2jhkNqtjQJG30CAHbT6okZG8cUWlhiZg8fwgqCUmfb7fuiD
H9qPd7bSiH/+l3MYdA+dRoi2vJBRBsrFpsc+R1QQL21QQHdWIxOviEMiQN+mqAB1qrjF8uStzB1bvRAA/MbbAiRnGiALaw9Q3WWi
kwTO0W9kAFotG2b80zG3zwPznNABgeltvfZBSViGsgfO2SAMVVxc7j+UJxlwQBYm0JmjDh7oAumLSYwTBhi2gQAx+kjMkDLUaq+m
egavYNv1Nwm3vvQAtVzP/wDRDQD1EWnO0BwMH6sErWNDa3TMGq2fNYS+li0ZWgYIAeobYRywXVGzjhkgDFXbIMFNW8rXeMAgD1EC
uzrbMdOlsRFhxzXn/hvxF9F0FxNiMbXyIOKgol30BcG0DnitlCrRrwT5QQZjjrPsqgqOFDzwNZ/dSdSjTp+bqYZE+V3vfGZ91UQZ
CzoicY5QuqVZLcrWwPoLKoALpBbhBBN423OSp1RsjHieJVAIXGL6nKw4ZqnOuT/qNidnBBFJWdDLXsfXxsVPNh4tbCEEAxc3mdp1
4WRCzCRFhnwQAjTbdzXBsdWXHjmgBvuXbuSluG5ABOvG59tqA+p9QnLTagAn3RLR1ft1KqIjpJGR+WaADuaIbM2GMWxSVHzGMXzQ
AR7Q2LibTjmUFxJeIOiALc4O6o8XQybE+MUAK8SL65cPZIOr58kAEptaQJsftt0P8n6c7qwXeW1/tjTNz9APnJQAQMl2FifGCWk4
7UAE+zYGMyq+/wCXS502IKhyyCN21KajXEGT/H0GxAA+m5ka+LJmm+szusUAIW2sM0R2GPiEAAeIyyC55w4flADfyGVx+6Vx8+Yu
OSALF5EwI0Si4ccDEIAJIBOeHvAxQXAz4+aAGdUHVjmcEMsucseaACT5TdDJseA9UAVYTu5pDf5IAb6wdyeizEcPmgAlFogD9kej
RxMQML7SgAlGBlc2+S10aX2xMNAv9XDYiKPH0b5JqOUKiAzQQNLJ8G4ZIARpmfGapuMoAMMN64D1zQA38raBOz6scAEAFogdZxzV
0x5jvQBpYRa2Z1RGNMttOCANElrW2gWtfUpO6PQwROAlBRCd2/rqO8ZoFZ8uzQQCzVMBJQBrpgfJOxviUAEabbynY22WJ9EAcR1S
JPmbEglpwyhO1t58YIAIwWzsOM3G9I18TuvvQBoazySNnPJUyqA3fs04IAceX3N7/wBPBEaQ5uH9WeOA1QFX27QQeB2pqeBkAZD5
IAPWPT2Hc/8A/Mf/AHlV3Uj4bVdMy6mLzf6jCig82wku3lUx1z4zQQHnAeMUgI6t6AOfc+M1dMdRQA7GC0zh+Voa0QOHNABaVOL2
xtZHECN53oAQEYycDaErpDZw8pKAM/dPxzustd56iAgBAfMlaCTigDS0YcE9MAYjxCAGA5c08EN26bkAJHmp2nzjIXvvF4zVgkPp
Tqc4uGuO7igADADTeRTLf7zYO/DX+K4Pf0CWhs1h/Kf/AJLC2FpnVABXzH6bFVT6dcUAYqrrGdT4KSuOdkAW/t+i8xIUxX7eWNOO
U8kBUd2fdVKBBnx41SVaYads/hARNs7t1Vreo8b/AJUKyq8EYqKqJd7xYT5r22T4JWMVPKJy/KiqHqY5nHhiUKq63lgzrIz4fogg
6oCOkAkYTMkkdOSYAEDj6BAHMeWAX6rnHgLblYaTgM+SAHdUkDD6fRK5jjGOHMoAvqkmLKiw9R4ckAW43GdghOm1hgEAEjqLjbPD
FI0nzAbQgAocbQcAUgkxcnFADmSJxueS6D0ztPJAHGxG5NBJGtggBGzBkjwVzmwHcOaAGb0mcRfkghpdYHPkgAzRHT9TfK3EyT5n
3FvzxXOZPQZFmNwy8zrYm3twQBxAk44rmtPScceaAE6NmZzRCD0ixz5IATFw/wAo9E15B/28kAU0N6vf0KZpl+GE+iAOIgHSeSt9
2njyQAF+zT8rjfXAIAr+QvGF08S4ZfT6BAFgWcmg9LheMPXVAAnm9hn4wSvMOEbPRAFE3dvVEEzv5oAQgmdysThwsgDmsPT7H1Wl
jfLvHylADUaRgn/b6rQ1roO70KAD0GO6HGAML5hc0OOAyNvbLVEFO6oSxwJADWHIY3zQO4LGUnTIJsML2PqgDy9EQQroiQFRAUkx
BvZK7PggBQYKsNn5IAMJ6VbWyBuQAWkLzwTU7H2QAel9RvjOKL24E3E39roA10WN6xJwtyT+Vl74k3xzNxNkFGH4nXiwnKccRoo/
vq3VUImBmgIxT1Om/grmYoAdjcIzRKTZLUAa6DJnDL1T0rDTD1QARrMdh5J/45i+eeCAOcAPY62tirJuZvj8tiAMr2m+7H8IzhlO
Y5oAA2oWi4A/ZM5lt/JABG9y6Nx9VncwxE5H1QBJUK4eADrrr+ywNJaPZBUS3xGqP+HAYdVUQJnBrsSsPdu6uxpg2moT7Nz3oKiM
pLqYv7IAM25w1TUGEk79UAHpU7TGi0UqcN9uaAGa0BowwCI1p1028EAOLEkwbHSYyCR7D5ycDOPFBUDqwQYyaeM7UJzcRe5wHFAG
Gowyi1IlxGX5QAOm2DuRGiTuHogDRTYb5WRmMPmP+kWnYgBHjpxM7tmqruPL+qAA1C0vA/0u+nL+26+eHiFiAdUqvgE+Wpgcojxm
gAzQ1tJnT1XquIcTMx9y8ZYrqVENo0vL0y95sZyz23vmgArvMwXjFW4Hp0+X7oAj64tZPWbHsgCXp1i9gBJ5fSsXb1T9JtcFBUdX
ZJi2O32WhzBUBIM4fid6AIwj5SjVafTtugBWEiN/qublON0AHkEW0x3ocmd25AGhkBoOp5IbXW38kAaWm1znpfBCBkTt/KADxYeM
0rXEjIIAZ/1C2Qz2KpLnxsHogBS0HpgZeJRMQLbt6ABhvmItcnmjBnmuP5c48XQAjWjpPjFPA81mi2u1AChnl32+SfqHTheThMCy
AK6cP8ts7JwWk+3jVAAnMseBtG1EcY6pg2y/3IAAIHuOaqGnA5570AV9wMcPJEsbMDHzPuu6Ra4J6Bfy/wBTsenHfdABGv6gcctm
aEPLMeLoAPPU33HyCFJAFox5IA55HWN2ewLoPUN2SAKDvN7pmiDPHmgDi6W2F512JDcb0AdxH8RzTDOR/Eb0AWwwW8Grm4t3aYIA
smxI1/K7HXX5oAFUGeJj0V1CSBwI+f6oASL5THJKXeb88EAO2L8QkaeJugDSwxpiup3gScT7oA0tdAgYT+UzRlt5ICil7Wi22xI2
X1+ay91X+0wtm5xE5TjtKigx/EO568IAmTB009VE91X+4SAdiCBqFhzV0bDbCALPK6s5+M0Acwb1dOw3hAGgNHTbxZWzDfyQA1Jv
nG5Gpj+40CThyQBu7VoDp6c+eKdv9oE3FzlYAIKM/f1S2np5bYaYqN7/ALjr1xQEYK7y5+9KfOd5QA9ISUek3WcUAEoDDmiUwLQg
ArbYbFbTA9uaADCLE3xj3S9R8vi0oAYYHeu6vLhp64IAG+Z3+Lq3CSgCokbyidOE5z6oAC5se3HNFeJac4aJ/RAAI9Rb3RQ33nkg
Bu/8vZUAP66h3jpFlfxMAdv2zRo8/wD2i+mCAIymJd7IlFvmF8wgDXQZYnYUaiAGTGP5QAWm2QeI5okgMJjPl6IAVzg14HCLcECs
9vUNf01QAQ1RFon996zh8tsMY+U6IA55I3mfnokfLvzzQAAnqcYAv+U9Ki4XOe3xiiCtFJgJk6e9kam3DgPkNFRFFcAOqNPnHzsg
dzU6ZtnY/sgIyd28B3HFZ6x63b0AN24PU4s+oNqGd4tjmmoOLHECAftOidepsAWN/ZADUuvpoF09UPJkbGYcJ46p6XX00S+erodj
abU73PugKereN+E+LK6t22OqCDB3AtuTV22KAJOv8Pe1xLRlkfwtHw/4x2/dhlOqAx0RMCLCwtqgoxNDqcyLYXB1U7U7Rj6XW24J
xGQ0324lEBCO6X2sMP3K21+0NOYxBzEfhUBDvpnED1Wp9Ejq8ZoIMN7CMk5ZDhM4oA4T0nPDgmyidPVAFtdj4ySQQDpI5oAM11hA
15IYcABxy3IA1fU4cB6JWPEgnQIAKMGg2x9VXUC0YiJvigB3HzYT5t2KTqIfM58UAPUi+HHelL8bYTjxQAPBu9cTLbXvyQApeQ4X
jBCdJcL6IAKXl3VJtfkh5FADtZnM3CpjXRvGOKAGLOktiw6B/HpnzOvt4q+l46ZBH9sZuNut975cLIAZoxtFx6q5k5/UgBnRAz8B
dlck48kAcQOoTsTZjXy7NEALaDv9DtTBtzkL3O9AAsBvGG9MBszGKAFvBvkE5EB2GAQB1OJZJOXNWy5bJ09roARxib6eqUkebhzC
ABuuLDXkmF24ZnHgEADIh3jRFz09owQAgaTlnyRQRGt0AGoM6SLYCfc5lFpNFybCG/lBUM/yMnOc8bhZe97htNpDZ462KCiM+Idz
iAbkyfZR9R5qv3oIFpMLz7qR7XtiQDZAAGCAd2SYWYgDnHG2ipztNiAGYbYZhdTt7hAGtmAGsp6LOqEAbO3p/wBybw288FoaGM6g
TlpheyIozd1WIbA0J+R191g7+tJO0e1sFQRgrOLjrdIL+6ACU2ExOxEDo6UAGZjwnZkhB8jDVAGhp02+iDTM+xQBoFhvC5skQgAr
CB0p6bDadJyyBQBTSYjC4R2U9OPyQAMNnDXlwWgUvLJwk+LoAGRhwx1krR9syBGnogAfQZNhlyWrpMnjHsgKziiJED+V59lINpwA
RH0zcamcUEVE/GQG/YZpRHzc4pvjrge5Df6adNuH+jH3QQYe3ZLt4T9u2CTfHmgDUyenCZK4SWtE56oAZ7gG4658ElZvWIyvwQBj
q1Jc7pl2OHttWp9Czz5t3FRVGNnULwcYjL5I7JeBEWdpc7fAUQBqXm6ZthwxzWihTHDibCM1oANrPKdAOaI7ys1j8jFAAqr2tFjg
FmquJtGfJBAHuKnU455pftlzt6AAkkuPFaG9vFz85QAtPqYXkW/sO3y9tv3sjSWOf/6BHDztvggDqTi8Upt5X5uIMNp/1QqOFMAE
ENdOE26BePEIAap9PuqLfKgDLVuw/OFzyWgghAEOwvpuHSStj6eFkAbvhfx2p2x6XOMcTzURUpdJsgtR7+j3Xb96zqDm+Zv0m3mt
MYySvC0O7fQIv6qKqPa9x2wv0iZuP3+aie1+Mh7WtfgARE7cv1UxVD1+3hw9/ePF1uc5tVrY42G21/HFBFQ/QASOK1vpQ4zbH0KC
DIWW9uaO8AA5i3qgDGW2kan0CN023oAB1OBF0VwBIi27aUALTebTgrAABtmgApcZtOXoknl6IAcmD/7slXVJnafGqALkxc5rsjxQ
ApbLhl9KbMSTkgCh5Zt4lPa+0HJAFNdjrI8SrHSCeI5oAqSSLj6BnN+p2M57OCYuZ5btMNaLSYPW/GYw2IA4u6TdCc7ETu3oAMHA
tEalZ+ogAD5IA19UEX/p4fJZg4hw3ZIA14zGv5Qw+2HjXFADzDomMML5Ln4g8MOAQArjIJ2jmhzII2jLjmgC+sgt6Tl+UhMFsYwg
CpPmuf2IVuME+M0AcwEjHPkraDEm18I2IAuYd+OGq7p83teNiALaZbO1WwYcfwgDY10M2W10SV6go9sbXt6bkFEJ8TrlziAc7n39
EBrDWfJveUEF9p25dBOql+1oBrRY4+JQAWlR+2069J9LrSW9Eg9R8pGERbOUBXnG3aNy7+I9EEAyb71cSd6ADU2z7o9FkC+ZQBt7
RgDm4m2C0duwMa5xBwbGh+SAqq9SBxnPYbqP73uAOqI9kBEb3VQvqFA6+pxKADNwSF1ohABC4wup0y7HCQgBqLS6/FSPb9vacEAL
QoFww8FSFNgi23LcgALaLWCYyWxtK98OOnBAUEM6ZtlC0EGIbnc+6CKGwQJ6YPqtTKBdDTljt1wQRQGyYFsNmvJb6HbyeqNptlGv
ogigCgHOxH1Rjn7rS7uKPbRZpMzfIe6IBTTay5g6XtfaovufiQqWwA05Qig11u4aXww2sMTJjLDBRnbdT6zTlMTj+tkAV8ULqneP
6sfIPZoCvv7d5Vn/AOQge+/TVBBXbtgSnoUy5lrmDkgBrENnVaaVAy3TbmgBA2B1dJjwVudSa1gBjACCNptZBRjLDUa8T0+YjbEz
pB0nBHeTTmGZ4X2+yigAykGkYEyfk2E33W+UED28aKKBg0ho6tMuGPsgnuGumTAjABAFEYiSIjLbtT/eYQRpGmqAMZo9V74n0Wgl
sW143hBFADG0jf1V1Wk3PLLYgIHUrC0Rqsr6burPHBBUO6s0fdLj/wCGLHPr8aqm02dNbqMH7fuZcYvbJADF0mmRhDtBA6hiBz3L
nBrS1kWDHZAAzUNxGOCACmCBw2bclme/ojggCu4aWtJ48UlWp1M1sgAfRIwunuCLZbUABfTnDNaTTPlPpxQBG1aEKQ+1ggCNb1U8
Frq09EAE7bvXsADifBlAFPMBBUTbO5FTADPmoqk5zHacEFRKkiMdLHQLI2oSN2dkAHIiZ8WQXPJmfaeKALcTYDxcoVzEeMUAH1nX
kqmZ3eiALAlwEWsDwXA30w5IAsD1XNtN9EAMXCLXvj7KokTt/CAOnzDcriHDPDjkgCjiZJiDHi6s3nDA3QBcATfTxuQ+hxm+YQBY
AIaDk0ZPA+t+BdM/5bJiz6JAHkblj5332oAGYM8OaYCBfRACRYb+SJlhryQArRBGGATdNweHgIAdkGeXAqgLHK6ACEkkgQRNvGCR
8DqPogBahI6sMd+aE5w6i6QDMZ8YlADYxP8ASnZDok5BAHdF3E7fVFhvURa87UAK0iN9vZNDAI247kAU4jqAvlhwSucJkW/YIAem
MOKqm+w4nXYgAHxOr1dLAf3EINZhq1erafVADdpQwMGfc+ykuzodPRx+VkBR6VHqIG0kacV3d90zs6ZIN8xf2yTUAned1T7Wietx
LnYC3uvLd33b+7cZRRBfoaF1y0BAF0myZGq09vS6QDEXQBs7enYTn7gfhc+p0N8ukbc0FFd33X2w4NsBGfgqH7isXkgSUBAa9cvc
fyqp9u5xNkADYCVJdv2ezRAA6PbyBOqmKXbYCMggKDQ7aALfspRtLqc1u8kaeMEEUjaIaBMwBJ4laWUepwBnHh80AKGE6i4GWXCV
oDIOOuew4FEAFrC/Zjp4utg6WixBIxNjMkacFUAKnQg3/aEdtYEEgjqNhaIugBft06LLm+vG/pCWoP8AEE/3AbnDOBCAM9fvS0Fr
TOAtNlod2NrkRpjiYk7ggCEqOdW6sc5MYxyUwewa0EtBiQPpOuOO1UBAjtXHEWt81O/bY078ADgLlAGb4Z2zfvs6reaYibTPvZb+
1p9HW4R5adR2FhFN20X2oA8+8fc7lxAmXON9JRu1pecuMRO2IGfyQBuoduG053e6y918Tp0QGtjEbrGUAbKnc06X8oiMl5Wv8RLn
SCfdARN1PiIIbnh6zmvLu7h7zN7oAm6nxAmb4nXjZQZc46oAlX95JGkD5KKh2CAJF3dCLYxrwUf5jKANp7stE9Wiw9DougDezvoN
zecVH/aKAJqn34d0zpndQ3U5iCo9GalN8xE4b/wvP06tafLKAJWs1zh3GTYGkfy3zw3oTK7hSrB4v0sbmfqD93ugDWW9L2tgSKZB
iB/5H5C4tkUrXE1G9Vv7QyH9dTIYSgKStTsME9TzDLwUEEfVHSME/cYbkAFYQ9rZWGlVNr3lAEs1kADxqkpvD2gE5oAN9oOaCNun
iyKGholomML5cEAZnUInSy1P+kk6jLGB6IAw/ZkYTflojOd5bAXPjdsQAB1LpjEXHgJnVJIwGGtv3QAOk0jM4Kx/LgUAG6ZysT+U
rItc2IQA3QBEbck2WWYxQAl/HBORz+SAEeZI4jDcqe6+WXoEAWLg3skovsccstuaACx5dT+y4un3PJAF36huuNyIGy4HhnwQBTRY
7/VNcAjYUAcHG/rpiqb+OaAEcZLf9gPHzu4JnTLTAk024CP5uxub+3BACDdgeau/Vgc+aAOAt78lUmMEAPmNyV0wBwQAzSIx/ltV
Nmd49UAW4SXY6pnR8vnZAGepR6nAh0QYjcMTlGMrRAI38ggCmiIsfpCt4wwwHgoA4wHOF/5cUKp9R380AM+paY8RosryYxzQA5rG
fGiDFxwQAbqNoOvuqa0EjxmgDT29O4m9zyTte2k2SRA8YBAGqr3DO3Z1YQHb1A973JrmAfL+diCoB3fdv7p5JNpPzTdvRwO1AC0a
Fj4xWvojPagANI2bKG0+X5oA2muxrIFjulR1Sb3KAN5qtqNDC7pG/W8qN+6XAC8hBUSjfh7CC5rwb+Nqivu1KRs45HFAHoKHYNj2
+fFRlD4vVY2CbfgoKj0NPt2CAOWsZqMpfFS4i4/ffjdRVRMFvmgZ3vGR2KKb35LgNI9fGKiqJ5rQ1xJ26QSJUV9413BodBv7u4bl
AGyt37GW0aTY7tiha/Z1n9RmbKgjRW+LQHDXaVFP7OpfHJAGj/iz29UONyM1id2rxkUAam/FqsgTAmbflYv8OWjAoAlqHxuqzP8A
AUIZaQgqPX9v8dBd/cqSNDJmAOC8d90jVRVqPoX/ABft3yA9rojKMyTN9OC+ef4lwwJUVUfROtlcWIJjEcd2sLwVL4vWo4E5KKqP
oP3mUO17txv/AGywe4mMV5Hs/wDqAObVZXZ1NcwjKQJFwdVBQtf4k9o6KUwJ/C1dtU+G1CQ17GyI8wOJHsqIqCLK1YkkFeopdv2z
vpc3A4e6CK80zsX56FeqZ2rJEZ2yzzugivNDszh0nJel/wAKw3LgMM9oQQedHbFuXiVPu7UThngLnVAED9iTgfAU3/hdNEAQoobF
Lntom0XxhAEUaOqknduBBN/ZAEb9kaZFbatMNbkMUAR7O3FV0ATdSdBgptLza6AAOp0+0icbWjBYu6rOr1YlADmo57KxH8nMAEx/
F0mNitrzTokAAl1RgubR06YZ4lAGhx85nKmzgILsNmivqNR5Ji9NluANrfJAAi82E5lVVbH7IAFWMtx1SVTDEAYiDTcVu7vtHC7R
OWt8UAJQrGBdZm9TbIAnu3qyDu8aKP7eta+vugCXeQWRjd2Nshms4fLRnjf2QArmSLDPkmJMb+SABdAkbkxPmF8ggAXSfNvsiGJP
+ZACNbAzxCIzMbQgDmgwLZnHdgi9MgA439AgAZkieO3NWZAjG3NAA3g9Qtp6J3NPVbxZACsbDMPHBEaD0ncgBQPphuZ5Jm3Ik5nk
gA8iw6TcjlmukO1tHDJAHEiXWyIk4WV9QbM7fXRAUoc0g54bMClNWxjZbeggR5uOkRIbp/U7Sf2VdQPT9J8jcJA+p2ufCyAKHmdn
mmbPVcDE80AN0iBvT+2PIIAroFjwXacBZAHACTfPmrfInxmgCjB3zyStJj/3IAbAWGfJcAY2zyQBT5twFk/RhhgOaAAPaC4318XR
+lvUf83oUAZPt238itEBojbyQAD7cRY4DREeYvsGHFAFdPSATbndBrPJgD125/hAAq9brsNTol+2X5Z+PdAGfp8wtK1t7cg7tvqg
DqQ6W7pVvJAywCAKJkmLXxVwLwgDIz6FdP6QgCukJ9LoAyVaJFwtnSDAKAMVzYjJbDSE+yAMH29i3CkgDAHOp3AwWt9BAA6dcHUH
ihVKLmG0oA1s7h9N3UJxlY21SIDvEIA9H2vxYWbUw3YZqB6+qCLIKj19L/C9yD0uvAmeN8spXkm91VpGAY3woqo9kPhweTbHA7+C
872/x+vQFnE2iJOEj8KVVE074YDNpAIiwt+6F23/AFNSdAqMFwQY6pk4YnJQAGv8HibYbMeCm6fxLtO6iHsaSB5SdgVRFeWq/ByD
9Oa9e7tm14gCDIkGxgCYVRFeCqfCnjJex7j4e7IThNrRH6KiK8G7sHhesqdn0YjMcPdBB4/7T6RXp/8AAsc4dQH1CZ4oA8k1z2HM
Ke7j4aC9wA/kR80ARlDvatOIeQjv+HFsWzQBsofF6oABdpiVGHtqjTmgD0DPioABIBg2915+KgtdAHqh37HEujGfdeZFSo3UWQB6
5ncte36rEDD9l5lnfVGZuxk7UFR6dx62kgyLc7qHo/EyRB1E2QVEm5pLReMd3gJGdy17QZi1/l6oADUb1QDt9USt0N82xAGXvqop
0msabmCVh7yp9x2zigDNTEvnarp/UgDaypDQ3pma7RrbpYLNxzy4LqJaGs+47pH+IEeY28tO5F7bRdABQQ504SKcWj+Ol0oP9wwe
q1LHGPttjDRADVmwN55IlYEN3n0QBGVYwnL8rqwzQBu7L4hR7loZVgO/qOBXnQXU3WkIA9LX+HSZbMEG+9Yfh3xp9AtbU87NDdAD
O7Z9PZ+im2Hte/b1UnTjIMAjNAVE03lrY239lIVvh5bgI/KCKyC4x1Tmk5gjjZBBWYtkF0FzhGgQBbhd1r3KapInePmgBGMNyNia
l1dMWF/zZABGt8oGcnhkqLoAka+qAKdIInQJcSN235IAc/VON1Qbczt5oA6QAd3ql1uMkANjEbU0AtGeNp2oAYPl0cOSYiHaYZ8E
ADffqvFiqOekIASLRwvvTgETw5oAVrPpJ6R5G2A/1Ox27RZI7q8p1Y0/R0/yffbxQAZpuRxwQGuJJnagDSPLgJueSWmWxmbxjsQA
7CTExhzzXNcARj41QARws4eo2+64vx0uPmgAQZhfVd1Hy4Z4lABOkOFteSUuPSTlafmgqD9AEcOZWSp3Dg2wysd59kFRpIAeeJjN
RVXuajTnmgCSMEDjs2KJHePEHagqJVzA4Nt+MSoxnfOtjmgCQPbWB46/ssze/NpyO3D0QBqbRDMfFkje5lhiMRzQBVV4gRa19xwW
aqS42QAj3dZkaDJGpdu5xCAKZTkcZN8M1Jjtg2mXRFjcxtyQB55g8vt6FJSfZuWHogA3SY8fJHYGvbAPLJAA246zOQ1RvsuZrmgD
g3CdiZpuMckAKGaarQ0Y70AAdTkb9Fp6J98UAYqlDZfRbH0yZEZj0QBE1e1BExmpJ1IkHcgCE+y6ngpg9tMQNiAIbpJUmO1nLVAE
b9jOFJtosGyxQBFGi5l1vq9KAI9tVzP5Ij2A+6ADUvjHddufJUcBMws47Vz8JxQB6Htv+sajB01GNdgJgYAzhhcqE/4cekk6KRVq
PY9v8a+H91P3T9smf9vGLrw7+3fTwJUVaj6IR2Xcf9mqwzeDjJGGWBXz2l3Veg4FrjOxRVR73uvhHn6hHmh2WYGhOuq8nT+N/EKZ
aW1HkRhiLKVVHoHfDHSZ1zjO6ydv/wBR95UhtSn1CIIjAScEAEqfDrusFKdv8Qo92el1ItnC0DC/5RAQdX4Y0HDHNegeylULegty
ib4bfVUB5ep8OEeXT0K9J9ijHU5wwIyE+bTH5IiK8x/wwxdoU5W7jtaTXXwVRFQDvhxaDiIEi21a6/xVglow9bqiKwNbVonHA8UQ
d22qIgXPJBA1au4tN1jrVQSUADquLiqAJyQASi0m60NYRlf9EAW1lqcAEDuZJN4tSwaL+wRW0nkUvN0gdwcXR/8AF9WgtYoAVoH3
DHUIFLHZTaP22Kiemq6b/SJ18jb21QBqrXEjxYKyAWTxQBHdwPLMJ+4HldvQBgq0ZUgaB6cMx+yAIV1Et91LHt+SAIzt61Xt3BzX
EQVsqdrMwLaoAmew+Nis1tPuAM/NFzhjqoNtF4yKCo9g6jTrNBYWkXiI+eeC8/2vcdx28Bskb1FUSlTtgw8AMoVs75lUND2wbZaZ
7PmiIrO+SC6P3naj1ACHXEa63VEVlabb+SsthuWJx4IIA1DeOOe0q3DC2WPugDmCHX1F/ZEaPNhmgBgb++SqJmNCgBDMHiOapxzv
jyKAGa6wHH11StJt4zQBoOI4+MUrjN+JQBROPA4flKbgkaYIA4E3PjFcJugBOtpghseVs4Y9Tsb4/Nd0kxN/I3Z/J2Fhb3QApuTe
11zcTvQBbbDHNdlG3kgBgYImcPylOXD8oAMHX/zYb0EElx/3IAM1wgGRn6IIkeNiACvdYxfDJIcDuQBxvc+LpRNsTigBatPzFOWw
Tv3IAymmI3rR0npnbnwQBn+xbetjWy3fpsQBlHb42zHopJlEuEQf48NyAMIoOEwNFO9v2oElwMQP0CAqM7fsC7EEix91r734rQ7B
rm07vthGRvJQRWg06PZMD3w22Bsb/NeN734nW7yoTJgoCJT4n8Za+1P6eGNr/NQAa55ugDVPl3Dikafp4ckAaqNbpiVnw90ATVOu
xwAOnBRTHm29AE+xtJxHSRlj+ygj3jqeGNkAT5YxvO4/qXnHd++973QVHo3PY3+Qx2QvMf4mq7NAHo3dywD6hivOh1Vw38kAT7u4
pwb58lD02VCgCX/xLBGBudVHdLhn80AbfvtGEDFYOkumJlABKncSCno9hUqESLcEAY4dUgQcVP0uypUYkybYaIAjKPw5z4JBhS1U
vqGGWFhGxAVnFClQbeCcfGqO34dWrG4nLx6III6rXJnpwwheh7b/AKf6v44Y/wC7MaWQFjzTO0qVzYY7F7en8N7ftBNRzGtH8i4T
OzTYiIseX7T/AKeqVntb0zJjZfavU9z8c7HsKLxTcOsjpabW1I2xbeqgvGIf9O0qIbgWNEEuEAuz+dlAd7/1PWqkhrj0yTAKEQr0
FTt+w7bNsgZa74svD1/ib6hMl3uig9V3HxOlTdFMUxBxx6rW8BeLf3jnTdAR6Kr8WPld1RGwaZBeZBqVEFRK918YfUNnO97LDT7U
5g/ugCz3FStiStjO2AAsgDMyk52a29IaPfBAAS37bBgFdS8W0QAAAvO9a6FE4xmgDqVLDgtrafSBiLT80AJAxF4lEqxcDx4lAAH1
GNbTa5hdNaoZjTpkY3mPwuqvZTbS8odL6xww6erE4HBACVxFarAjztt/kYm7k/3apGBqf/lvBAGimeqn7xvSUDIyGE70AZq+Dgid
w13jYgDayjMCBESNsKAp973AsHO90FR6H7Bdjrhh8lHUu8ruYTUJEXmdEFRvd24djAGmGP7KBrd/WLj0uKConHMoUQCXN11OyF5t
1epUxJ90FROO7yg2wEx8ybqGZnfVAEt/jeo2DRcbuawMaWmSgCRHcl03JwvvQGN6dcUAa/uzEiZnjluStiG5oAtzhAGxc5uGAsEA
EpyCbDE58UNsCcZvzQBf3CLRkkiZI0z4hAC9XrvVgeVABKZwEaKqYBcNyACzjjjhbMrsvbxCAEeeN59k0gjPA+pQBQw225oobDb7
EAADeo4EeRt7f1OvifzsRCHAjymCxpFyZHW/I8rIAQgg3lPBLv8AN4sgAQwwGPJFDbRt/KABxMYYcyiFoEWIx9fkgBHAAzOfNW4d
RI4abNyAEHSItmdVUHdKAL6h5hsF96QWxvbmgBpAAm8zyVZe6AGky7fwwVtPmI4+N6AGa0uBHBc2t0g2jDigDVRp2M5Qsw7sDX3O
NkASYdTpMc55/pUa7uaVaWvMC3rmdEFRXe/GnuBp07DCfHjVFb2nbuHlc0+XhdBUebqte+S6TK9B/wAPvJEi0W1QB59nbGMFOf4X
pMAZePZAEUKQAMDIqTd2/kMT1AG0bEAQdOfL4wRKbbDxkgDumUdrDhtQAMtJI3rQafVCAMZpdRFlIt7eSLaIAwN7fXapNtHmgDFT
7dSDaYANvAKAAtotYJ5LY3tn1IaBiZ+SAMv0ttrvwUzR7Gm0dVQgxgNfFigKjqHZVK1yPLqddinQ9jIa0ADQCTfkiIrHR+G06IBM
Sb8AMMNVJsYKjpOE4RgAD+FUBlFI1AWsAxgQMv3Un1UO2AJiPBnPHBVAY6Pw1zpnG0xMhJ33/UdOiB9nQYEC+pz2KoCRpfDqdBsu
LG4YkE+ua8R33x7ue4kBzgCZta6KFeyrfE/h/wAPafMx72i0/wBWWHodF82qPq1LucTKiiPWd9/1g6C2gAMRInOR+xxXkm0TEqKt
RJ1Pi/d987zPN89yj3ONOmekeY+W3zQAnddw5746iQLY47d6Sn2r3m6ABdROClKPw8xPBAEayi969DR7KItmEARNHsSTdegZ2sZR
fQoAjm9o1nsPdSv2JJOgnhcIAxtpAA2zC3fajfe85oAxFhAHjFbTQgnOw9EBWE0XEKQNFrQLxAH5QQYGdqbEtyn5LeQBbx9OaAMz
GWm2PLYiAxETigDn3bYZR8yqcSRj/LDegALrk8RySOmCb4390AI6emjDGlv98y4TBmp74e6GRUij0yPLVwIOJqzb85IKhq16tYz/
AOV3JXUPnrm961TZ/JAFUnmb4WQurpcEAau5aS2Y/irdemf9uO7BAGWn2jWdPVbDTRZO+78kdLM89eCAF73uh/22G3NZe3omqZN0
APRpF91JU6HQLC4QBkPbR8lJfbthcoAxM7a6khRk7hZAGanQBO9bqXbjq1vnxzQAA0sBgpSl2YInOUBWJtAiMiAfXVSNZrabPqwa
Jsc+KCKwmkJBxPl02bkteu0OsbSggR0H2KE2oXyNiACsa0NJtlntSl8CMMOaAFMAHaUhG+/JABKcdQOzkrY0g7tNiAH6ZBPDmmv0
5i/JAFNZb/KTkJ4omsafhAHGzYyJ98VeQxy5oAG1gbBsJa20O/qfe+PorLPtgWElrTEu/qfjOfCyAGdAI47NUMAl+l+aAKtGl/yu
iRaMkAKbjy7VZaYEXxQAzWydPp02IoBaNbN945IAH0Akf7ue5NEGxP1c0ADc0FtsgrdBEZwUAB6doN+SK0W8YoAAQQ7PHL8o5uRJ
09AgDBULo4jmtJpyLiblAEeXEHO/4Wqp25xtkgDCXnXEZIz6JCAM4r1WkQ4/undQ6ckAGpfGa9IeYyBzWOp25vZAEvR+LivboEzO
eY+agQ51B0oKj0Ff4mxjC3p80GSb4hYGtZ3dMvzgzxhBUCotECdOSJRwHBABWAGMrp2Dy78+CAHABgYG9965xgoAM1wDsvnkhdWY
15oA1U+gNmRgbbTCjKjnXvNtUAS4qdvTA6iHXE8FAPqO2oKj0FT4o0WYA2xwXm+t0IAnT8TMTOZ1UGx5J4FAE2zuXF4dOmfMQsdN
+A2IAnKPxBrPKcJ1if2UJUqdLpF/dBUTzmnuAQHzPTmN0XUH2/fvpHGM/wBlFVEjW+EEnWRxy2InbfGWtA6/N9UYHFBRid8GIg6k
wp6j3vb1WO6oxEWvBmfmiIqD/wCEFoBi36r0nRSqAwRHThExF/X1VRFebd8NIGEXPtHgL0D+1LvMAcvl+hVAeff8NB7cO6R5XX1u
39FP/Y6+1rtAlzel2GjoP/MgivLtoinMDNSLqVjbT1QRWamWxvGwZpqtFwBjYgg10qlITcYD5FRZa9nUdnogCcpFjrznnOigWd5U
YbnagD0TafS08B6qJofFJxOYmdEAShDTaBJA9M9uqC3vWP8AMHfLIRbBBUO6wcQc44IFTuAJNjc8RGxBQSoZLht8XWGr3XmJki6C
DU/2gqNqd2MZ1QVGp7rjPDVRlTuod9XiEAb/ALwAPH9VFGu5xxKANju4gwL3HqsYJMwUAa3PtQ6Wj6aknfV2/NCHUR20Ef8Abdaf
9VTZYoAOSC+v/wCtU/5zxV/zrGI/u1N3nOKAAV7QYTVbt3oALQf1NIxWOnV+24wgCOZTNV91Ldj2kkE3vNtiAL7ft+hoMaKUDGgN
AtacEAZ6bLG2zettGnIjbj+EBQhTLpAtkpLtOyNRw2kbURFZmds5zrXwE7eKnDSo9mAXkkzYRlONue5AGHt+y6DLhAnEkRc7dFg7
/wCLy6G2AvF9UUGrue7p0AQ2JwjS2q83X7tz8CTfO5/dARr7nupJGN9vBYGh1R2ePj3QAQvc9xO0p6bQPZAD0xAwExt1xRG/L9UA
VbU4hM0DDbrwQBQuDF76bEUNEb9EAWwGTvRWNBBPjGyAByYi0yd3FXVIDRF4m2iAKeekmIwy3LPUPmOPgjLJAGtuEmTHTzwWVlQw
cMkAW5xAA/0jW/mdhJPLgllzmjIdAyw87/EoAuSXDju91wEEHDDBAHBxAMbFzcDu9UAMHGAlOHCfRABuq2XzQOougNIMNv764Igo
zpGOqQk9JOFxkqIKEjTPTmmBdOGZ8WQAoNpOvJLNvZAFtf5sNOHzVgQdwyQAUDqEERc80zCA6Dr7fhAHfaBGGQ+UrRTiQJAkD1QU
YalHnot76IvhjAyFx+iIiompT2ZDxK21WCI43VEEa+mBC0vb1YTn+UARPc9vbdyW2q2wlAERQqmg68xgn7mlBMIA00TYKqcgC2QQ
Brpuwt4hDpWdvQAR18Jx5JoBB3IAprTG85pmi3jRAA3Mlxwz8YI5ZLsJtnbJAGN1KZWrosdYQBhNKxstj2Q0oAjw2CUVwubZIAIw
2S0zdABX04uEYN6sp/WEAZTSxstJGI2hAGE9bQtLqYI3lAA6fdPbAnwCqdR9OaANtH4o+mYk56XWA0IQVHo+0+NtMNd/SRv4bl51
tFzYhRVR9A7Hue3rtqNa4F1Sk9sCP6ZbOyQvJ/BqdYdzT8xMOjp12RmoKJerQcSRBEzaVnpfEnfdcwgOh5AwmN3HJUAzqPTNrx7Q
VpZ0VQDeS05Ww1RAYH9sDJjFpW0sMG5MBxuPRURULW7STDVJVBcbvVBB5ypSqUzmpStSEk5TnqgCMp13NAbtT1qHSSRqgCn1TePV
DIMmdckALUqOM4pSCSUAIXOIhGZTiEADbSe4ydq1xE28QgAQp6ZIzRPvyQAFrL+/ojtBnZf0QBwIae1sZ6Itl1Fwt7qw4dfbyP8A
xN+bscskAM0eatP/AMlT5PK5pAc6D/5Kn/OeKAKe3Eb8kWC6YjD1QBHP5+iLWpxO8IAlqQawQ3h8slv7XseuHEBoAkyYbPyRFAad
N1V5i2UweGGW5b29z2fYy6WvMWmRe1v1VQUTtey6fM8EQMSCGic43YIL/i3+Mpu6C0DqLoZpBj56pUINtXvqHa0z9oCcAZEm15tn
jaIXj/iHdEE3kmbzlyVBBfiPxiq8vAqOM432RZQ1NpqmUUQX7lSq6/UVu7ftcDtCABUu3JG9SgpABuGPiUAAp0I8ZI86HI+iAAhk
A5W02p4znxdAChgAxzndOKtzokeM0AW1oJbGv4XU3x0+M0AFY2x4jZn80vVAnDzDbmgCy4NDvGay1XkztjnmgDqjzaPXahXcRjhz
QA2Jdv8AUJhnv9UAFYAQbRhzTsPSN45oAVs2kX6RYzH1P15WVhwMXJPSMZ/rfESAfUbUAU2Zbb+nFOCARnfIDXJAC9Njh4KvrA2/
ugBSzy5LnVB0kDUT80Ac1nSBlbOdShuqEiJOxADTexy5Ic7f4gIA0R1PF8Cka9vUMMQgAjKWPDXaEL7zbxPDegApYLHZwvJWZ1Uu
xJ99qANoAmZ0PuFmbXtM/wARE7EAG629Yuc89qzfcb1SIzsgCY6LEiwtF8hP5ugdp3HVY6HegoqpYOG0HPNaqjA5ji3+kWzxGCAI
pwN9kfOyL0u6je0fqgisjhPzR3NBkxcHRBBFd1SEAhbK1OWWvYoAjm4DgraPKEAFZZyUaxogDZTwKugeqRxQA4ZbfyRwyGnDEeiA
FDD1DaBnsRhFp2csEAB6LEn+nxtTeUdXDmgANRg6Du90z7NvssgCOcMeCd4iUAABgjJWRgUAb6HmjPBJ2z7kYfugBnsMmNVpqMkT
rHgoAx9LoMhE6SBPHJACfanpxGPqtTBYTdAGb7cfL8LYWC/PjogDOGCRc4Ioi2aAN3w5o+62/wDIaajXmk7U9FRthi0k+xQVGCrT
LO4eNHun34IvdtI7mrB/8h012IKhqNdzIE65nQhZuuDnN7oKiRHeHpgmbabNSokvOs423IA31O7sIOl+G1RLnTmgDXW7qSYvj6rD
Bc5AGou6xfRNTZA0tptQBlc3pK1upmUAYxSud62fa83ugDP9v15LYynPuMkAZwzxuW0UoEnXkgAAZYbVr6PpnxBQBiazn6I7h6Hd
ZAAAaTatAGA40mYG93C2FiZ/VOwUzUoS65pMBA6cJZa+U5YoAC1ocCbfW/5vcqkBuES53/OUAaGNj2FpQA+B7YbEAPXp+Um+eiI4
9dM8M0AJ3nxolsN6gIiS4zERGi89D6ztUFRq/wATW7p3SCY3qU+EdiAfuPENbc/gIA4N/wAD2ziT53kAcIueEe6xfFO7NesQMB5R
wCCozPqurPWjtKE3hAGntKEhSVCh08JCAHo0oI480dvmwjO/vYeyABQLD8JHVCLRcA8MMkAUfLt8v4STYzsyugCjhe19yR3UQOJ5
IApxmccU3TJMRjlwCAOpGC387fkmkN6cPBKAOc++/JIDMz7oAGQHTu/VMIiNv5QB3RAGCcRA3eqAOY0SYnP1XGWzj+vUgAws04Yj
mswe+8XuOaADBw6WzM9IuZw6n4STbSICQy4NJmegX2hzkAW4gnPHmuMh1zn+EADwkXzRIu6f9QQAKBfdf3RIxGOGCABgYG+afASP
9WXBAAzMcQJKcidPpQBn8wdJJvHJG6fRBUIBc70xs8xmTlkgBHTwVkacfkgBXS3pxuDzTgAtE2xQBndINtRf9URzbeMUAXR7k0ji
ZuhOZjxQBO9j3zaxAcRe3pxXm/uvou8toQVHqO5oCm4OAxy+R2IPwzvmd9S+04j7guOMc4RFAmt6shMaaLS6lD4Gv/N+6oDFVpwx
1oibZRGa1P8AocHY9KCK82Pp9lzB5RKCBpkKsLIA0UakOibH8INMw5qAJpl2YfLCyHSMsaJHDYgAxmDAyHJdh1T+0FACER1Hxmmc
QRkbj0QAKqB0jgPlCur9FoxPoEAR1UiTv/ZLXPmjigBIkK24CyAHonpelbiDAwQBKiDTvrZJTMtAzv6BACH8pnWjWCgC2ugAYY8k
gs3fyQAYmZ2zpsKEHbZufmEAXItjj+FQcLTt9AgDV289QjTYuoO8wztwvdAAviJjvK2vW687V3xT/wDt1T/qn5BBU1HvdcYcUOob
xtQAhd43KmUy44IA5kvItn4hbKNGCLZoAqnRwgarZSY0EG+aAKDPKNv5RukQDx9UABc0D2GmiMRJ2BvJAAvtw+QM0ctPXvQArBDc
B4BTeVg9uaAKJkRAxz4JXuABiD+yAOcbY4Ss5qD2x3oAuW46g+iyOqExwOaACdAfUoWLv7dPEYGaZF9I3xkmouqGpQEDp+3StcSJ
pWOo42QABoPQJiJMDiSi0xDG3xAPugBOjyi1/wBFoDbC035IAAXdDLznZN3LfJtk4cEAA+H9l1HpAkyFJsdT7KhNupw8t9kzvQFA
+Jd2O1p/4ekRP8iNVD1C6tULibICEoUzVfKk+07YWN0AaKHbimBwlHfUYy2YIgSgDRYEWz8arE6vDrGBMwDO4koKjYKgmATiZw0N
1hb3FicLH0QVGjKfqscljFQmccNuxAGokOGJF8BslZuuYwxPJAGg3hIH3bw5oAYmJwxSO80nbr4GSAEIJc3EYeLQmaPOBwQBTRIK
JAAO71QAOCBvCJHlEa8kAdcROgyV36h/lF0AIGyXY+D4xV9YaXeu9AFtZ0jCDIx3pPvOItcThuQBbqhMeYfQLj/c7xkuJLg2QR/b
Gv8AW/XlZAFlxd8tNE04XOA9EAVHmdG1NiTe3m5oAXI8B6qsjGnMIA4fQTtOWwJOf4CACST0cIw4hKJHT6DjggBSJEXTEADefBQA
n/kjEkjVcTDxgPpMoAqBFpyTCGznt3oAqLCBacxsCvqJHA/lAFvbLb4+MkxPlwn9v0QBnLJPH8IpPmwyE2QBi7mjEm61vaDOkckA
RVCs/tqocLQU3c0wDIQB6R3xGm2iyobyAJxiOF9FBfDqzak0HnyuwnJ2RQVE2alPuOp7XDzA64qAqPrdlVIkgD2QVFsu0eMldOzf
ZACub0+6Z4kb0AI2bcVbR1RfNAEl2jrNnKfVd2jfygDUTId4z3IZPDBAHPfDcscuCR4lhy2jhoiKOc+WHifQIbpa285nDYFRBH1X
TV8aJMakoAeLeyZzbHHwUAU12XFILRxQBLULtab48gk7V3lHFAB3MvIGW/D0RTLunhyKAMwaek+M1oa0AZ5a34bNqAMxafnb2R3N
gHiM7YlAGY57DyVvA+eR2IAN213C94iTvV9s7zMnCduqAL+LAiu4Rkw64sacVfxYzWkDFlM//QIAiiyXb+aOB5sM0AVSpgRvWhgw
8ZFAD02iBbMJmiBvCAGpRrjPp4hK1omLgQeGeeqADE2tfHkraQQBOZ00CAKdbeAiFhAEgfSEAD83VvHgopHmwi7c40QABwwiRcYq
6rw0QBgRtQAB8N6p2bNVmq1Zm/z4oAFVJ+aGZd78kANSZOMYFHbShhInByACUz016TWh4miyek2Jmla/zhEa547iD02oU23EiPJY
4jLFAAKbumnTkYtHomYP7bLZN25IAtrjbSVX8unDBAD9yA6iYz/Purr/APa1x3IAyd881342aI91baMiwxOt0AD7TtuqJGUqT7en
0AzsHDYEAXajYDExlkgV6kGc9EAAqHrqSbb9qVklwMe/BADhtmz77kQAxwB9EABIgbiiRM/7eaAAtsDIPgopbAyyQAgm0DMq8I0v
dADF3mbrAylLiRwCAK6rb10QEAFafOPGS5o86AHBmbaK4IFtiAGEEDfySEwNMboAc4i+nLBIXS+DfD5BAHAdU209UwMg3AsEAV0g
DICfey6csb8kAcbxBnyN4fU/aeSYYtgNjoFh/wCo/GwQB0YHCwTubLRbD9UAJHS470/TD88feQgAAdM8MuIXQL4/SUAITYXzVtBO
Wf5QA2hnX1RC22GXoZQAFxIsNSjFtsseSAMrhcHYNUao3CMYQAIfyvqPGKcsvpdACtIvnC5rXCRqCgB3TA00T9JjLH1/ZACEEEXy
RY6unP8AdAAnCRMaWWnpB1+n0PogCLrUwW4LYaYvkEAQH/Zqb1r7yhogDdVDe+7YPsXBvm1tmsPw6uaT+hx6QZGy6AGo3bfQe66i
fKBshAHVMDgrdF9yAKY2YV0zBHHkgCU7cEAWyTduJaOPyQFCcXF8RkZnSNdSiFpB0xz2KKIVsdJtmuEwQdlt6AA9y8inuI+STu3D
o9/RAEez6vZdS+pAGl1wY8XTa+M0AC6baphzQBo7dwbAuh0yWxG1AEtItByxw1QKT3ENt/E390AED9hvb5IRfH/uQAR1wbxhbhsS
k9QP5xwQAKpO3K+4q3CW+yAF7d/S9t8zlwVU2mRbNAGv4tapTI/lRZmNFXxNs/Y/9IerkFRiB82/FM0QRbMYoAJTBgeMkWm22ngo
AZmXEH2VsH07vH5QB15tnK4A2KAG6ulsxn+MdqCbSbWMkCZwx0sgAtOqKjWvaZbG25DiDjGaGSOhsRha+SCoJXrQcsvGKxVX39re
yAKqVTByH6obWdc3QAIDq91upUIGGmMIARlEdO9a4Abhu3WQAGoeimZEWcr7q9Ii2Bz2BAAy/r7jp6hApNy+kxrlhmVeFarBZ5WW
w/pfi4EGbflAC0T/AG6Ytlt/iE1E/wBtsjIZ7M0ADfZ4PjCFdYgOHt7IAfuH/wBkx+mSqsZo34oArt6rX6QIAAsJHzWTsGlsuN78
kASFTuBuGRzPBZKjptsKAFeer2XU6ZugAtJlp2HD2WmjShmZhtxxIQArWT7eqKWkTg2w11xQFDLBfxmhuLmhxBmTAx2/LciIrnNA
k8MkMEvaCdcmnIbVURXRNrYflPYx/txMqoiqiDux9kcMc5xtZUQC+2Zjxkt32eowP6tfEoCs7aJBJyvM78lp6emQCbh3pyQRQekQ
TpGXFI4lsicwZzz9UECvggb0MPcSActu1ADlkOOGfou6zfPH11QAzW2OWGe1D6zcThCADNYCMTjnbJB+5YAz9XJABgeojCzAJk/1
v2nlwQmdAcJtDREf73eiANJu039khLcW4a7z7oAZzvMc7i/slcLzPVcHXIIABN9x00TQQ/35oAVogHDLmnZJBOH7oAI0Exf+J5q2
Gen5+N6AFImRt2RmjBmNtMN6ABOZLbDX5FFNOAOJ5HcgAP25BnGB6DitI8oMnED8IAytpEO8ZjmtZaOoS6PpPyCArPZoIN8Dht/V
M5repwE2Bx/b1QQZy+LwLH1Cf7YgxqD6oAVr5zOJlUQQDGM3jaEAObi2c4g5eLJ6Y6gDn1YcQgDHWpA5Y81sdTgOkxjGXsgDzlem
aZ6hldSPeUJ6ra+iAMtIxHAei6iIDb6IAp+auqL+yAKZJi2aemNdUASfakwBGivt7AYi/JABWt1nPHbwV9Rtc2M/NAAzEO4c1ziI
953IAj+9cOnefRA7x8mNqAB0LHemoc0AGk3TNw3fhAC/orMn5c0AJOGSUn1QBJdsZ6ZJi4QO3f0wJGfzQBrqgXz8yZ+A2/ogABcR
MYQiPYIzwKAFY6Z4hIW9HjagA7covfkhUXXEH+XLRAG34gyW0CMPt/8A7KbvjNPt4P8AB07nHYgDE0X9k7Bvw9EAFAIdbNyYWcLz
5tmqAOZl/uXBxthiEAI4i2ftorIJacMPbBAGTuQegwYJIFzbPkilmM6jPA8EAApktptuScCTwHgwiuZ5QNp5IAD0kuE4WRw2HDE2
8ZoAulTEHW6M23VjgboAtrSWutp6pmkQcTb5SN6AOix3FCr1ulp8ZoAx948dNjr6LJWcahjagDY1gNbuagn6HmOqCB9urrjvucEs
v6+7uA3z2DmkOIa+LYk3xFt6AC0x5GiMh6JqdmtvlzQAOtJvtVVxpkEAcSXUyCN6AHeSIyPqgAtGkGUb7Tbx7I0eWD4sgDPjPDmj
NAGAOW5ABKNO052RRZpi9+SAHafIcMRaN6rpJaA0G53RCArNXqO83TeS0AWvtxy9FpFHqBMjHSwtqpoDJ9v+2wOuSd0gTukraGtM
QM3cs0UGQdvwi/grXLIxMRjY4yfGqigE2lfzWwHy0RPujq37NUEUQNA3nA6SsdSu6YGbtctEBGp1YNNj/LhnpisLX9RBPseeqCoN
/iHOmDiPRCB6QTGSAHLpbvxPDJC688b8kAOwAub4zxXU3AvE6D0QAWAQctnE64JesEHcgCnNkGBEx491ROM7AgCmsnHXknBz22ng
gBCZ6YODBEu6v5v4RwwzSQTBw8o/q/qdh1crIAK1x6um1hzQi7pcbE3QBqNiYjHHxZDY8OLgddEAO4Dr3+902ZiPq0xugBKdgR/p
5hWT5nDCx1QA7f44YnHikDhYXx/CAHLukGBOGHFKCCDOzSTcIAfrIGP8uWAKE8w0wcxzQAQ1o6eog/vgo6q822IAkfvTA8uA3RKi
RXcI4c0ATRIJtFxpa42KPp959M2ylAG0NMHdhxVU6odIDrQccsEFQpgdXCfZGDeu8RLXb7IACxxaCTkRjniufT2WjSwugKJ1NqiY
Ext02rK2oabggIL3DeoHDD/8o7i2pRdGPSbCYsfWEBXnqRENnYqp26Z0QQEeNiqsZQA1K9tqftW9UcUAaQ8tdCFWPniUAb3EwL5B
Dpun0wGXzQBxxJO3mlqES4j/AFeLoAiO7dL1VS9TxqgAlAXHFaO1p+YHagA9KnLTwWhglulsPZAGKq0tniFoqsBm2nNAGEttN8Uf
pnGUAApmCOKZ1MybHFAEnS/uAC2HNZaT+kbj6oAkHMb06npdrrwQm1C6OB5oAVzQcjl6ohcYJtcfhACUqd8MwnZcwMygDR3zOmhQ
MH+f/MPdP8RJ/wANRtm+9rwWoAjjU6cNAhG+uCADiq0HesxFygAwqXk6hAaPVAGhtWx4ILTlCADl/UDxERohA2PEIAcycdeQXE2H
E+iALLo/9qW5jggA4MdXAyfEq2tLZOybx/SgC5gXxjmhV39Iuf4nNAGLuqs9UW/dZ6h6iY8XQB1ESRN/M31RqTPLfVvqgDS/7c92
ekyA8T0x/F2BFo2Z4qn9Bd3V8nGCZNh/SLY/y+SALY/ygSMNvNCdlGQQB1Z0kYYckOoDadOSAENhOxc8DolAEl0/SC6MsEzCTFss
ZzhAV325wGDs+CLRkxacct1tiCKZlCWjOTj+i2sDKbbkBwGWrjhZEAHoDQ0OETNrSRwQ+47pjYDTgCSD/IknO6AFdT6QzygATF7R
hyiFHVu9LrSJjjGKKI1VqkNExAGF9Tj+ii31HOw0xlBUaXVjAwEgILZJBJJwx3IAJ1kuHHfmuaIdln6IA4YymBieCAO6oI2apMHe
/NAF9UzsH4S3vgLcwgC5tliZVC/ugAzYLsJsfRW1oknj6hAHOwNhj+VTshfHQIAVzj5rRhC6AZucfygCmBzhv5Jm7NeQQB3m8s38
jcf9ztAEzeqQcuhtiZzdYaDOEADcx0mbfJHqASZAz8XQBnAcHO8fNNEvPj0QAVtRwnK6oAdJtr6lAFl4Dje1x4skdeoLHHBADdRt
xTUxYXwI1QARp8p4eiUYGLzOWcICkJMHPD1XA2drHNBAJ7fXkmmffTjvQBkfTOhwOHErUWfTicfVAEf0uaN+q1Pol2WSAM7O4cx1
72VPokZeNiAJLt+/baRf1yuoWC3VAHp2uY8WMnDPRQDO+fSONkFRM16LowM3z25WSUPiNOqOl4E670FCU6hpWIN2nPitFah1tDhN
wRLRnfagDzodYcFX8RwQQM4yQFzBJCAJDsmYckbtgG0idEAZax/u7+aC9xNbegDdQNp4ru3+jTJAHVjDYnX0Sdy76sMCEARw8zx4
zTUBLkASPbsiCnpj18bEAFpkjIDy78l1E+mPtZADubLd/Iq3REDXkdUBWN+O8eiO8CCYOPJBBngOBvN/ykmJ4/lABAIaCLYqp8u4
n5oA1UyT0zt8FJSdYTtQAXzf/X5KrbTZAU9PHIH9/GxCa7Gxyz4oA1/FHx23bQQbvk72rP8AEHH/AAvbXMB9TbiGnagIydUtxHuq
YJA4c0AMAS7DRHptvgMo9ggBQyMoujubjn5kAY7tdGI4J+jzoA4C2GiaPLGOHogCjbptmfGqcNktuMfVAD0xdswB+qYNgiBME+MU
ANUcGxh9NhNsNqz13mLAYflBUZe6qT80OrfxsQANrbk7JR2DHhlogC2T0ni31TgeU62/5ggAtRkHupYSSKnmERgdkzsBSuf1P7rz
tdLX5ebB1sfBQFWKcieHoj0wC0Wz5IIMlSnHjYjV228Z5IAx1RDb7VdYHpQBKdvTL/pnTgPeZW/tw3t6Lnm1sxhtccMERQ9GgykO
p+lzGH+nGFg77v3VDDX2gZAYbRsQA/e92BYWMCNmqh63cBxNtn/twzRQVXf1EXOHJCeeo3uYCiiODeozsCK1hJjDDHggBXNMxs5I
rmzUtqgDmMAxO32RGtEGEAcGhom+H6JhZpJEW5oAEQHXC4nSOCAFJvlnnxXEw470Ad02J8Yqw61jmEANTZsOR02SrDierHK+9ADC
wcdqESXA/nigC+oyNJz4q6bMPGaAFbMGSMRgjNYYsNEAUxh4XyxwRmjpExN8NwQFDE+Ukk/224l39T8OoCBwkbVY8zm2IlrSZn+p
3i1kBCuF8MZ12o38hOvHNAGa4ecERw8xiMkAUHS2OPrrvVDDTFAFvbcGdD6b1ZdIE3sMY+SAOHlBvnwVvMmxb9SAOpH+mTP4KVjr
xoboAvptOw5rgQbDQ+hQAIO+ocErhAOpHNAGhhB6ZOewDJY2Vftxx/CAJD7WEW9uGqqhVDyBtsUACNCbwct2K1BoEZ4nM5bEBURV
pDLVbatA3Iwt80EEQ+ibE2x+SkH0hF/6kAQ7i9mBNltrUJ98UAX2nxarSHSXS3Q7RBWF9LpBxwQAUCBuVxYcEAEogItEeIQBINIZ
2xtp43Lu4gUMDPBAES5x+4d6o3f7oAke38wi1yEvamPGgQAvdm+WaTuzfdogAXaNk4InZ4HggDcIk71U4nigBQblDLjc8EAb4HTi
LkeiFTrDpg68kFQb7RgXnG24FOx7YA48cAgKxvoyHRqOa2AANNxjnsCCCNLCPbmt76IeP8u7EoCslMxA4o4owbAmxz4oIBgyPGhR
ftWPv8vmgBG8xzurjpm+nqgKv4g/q7aiP9b/APlal7odXasN5FT28unzQRWSk6Ik+JQeotA0/VBBIiq2d3IKPFSDuGaAJQ3JA155
oNGrJvqgBiJdv5pwD1T/AKvcygBYsMf2RImOJ9AgDmNlw/y6W9/VEd5R7ZDagAb3ANMbfQeyyVqjrganIYoKgdWpI+XzKXpD0ADE
u+S0spYWOCAFDSMdNk3C1fbEmdP/AMoAzXDXSTEX9wjPaCx0f0oASpW83dQ3+NQEzPV5X53V1S0VO6Blrvt1cWR1+WoenYgBe2rg
ECcTmsk9JBuEAStX6Z2IdCqKjY2DHggDNV+iEeuwRYZZYeN6ABVvijyOknyyT8vX5KDZ1P1NuSCo11O5e6duPDRJRouccPdBUM2X
k2zW2l25Bwmc96AKp04kn1stv2+nHGflO5AAIJJG33vsRmg9QwF9NqAB9B6pMYnHeiucM9ttxQAEHpBwwHqFTnA/IIAVz5nHEKgA
LDXH3QBTjIGV1TiYEankgDjYHX9VV3Dfs1QA9JuuBInxCZrobv5IAcCAY/a4VB5iDpz2oAsAFuGavpd07/wgBhHlGH7phi3DAIAI
w9IJOE/qlAlsQMckAOKlMtP+7Za2ZjFCbSAxP8uXjJBUM3pGBDpptk3P8n/1egkJbSAJ+htzFxLojBABjBdAFp2apHw2956psZiS
gDumJ4DkmBsQRHlHugAXTa2RvPBMYvfMXvt1QAJ4JAFsPyncBAvr6oAA8xawwume2QDE+UIAEKkEz/VzSVGw75/KUAHDxM7VmDiH
2wmb8UAaD5hqY/CVrrGeaAA1WSCRqjujpcNqAM1Ksab42291VZkXFsOKAJXtqocW6zfHgo3t67mu6Zzj5oKia6RUbYkjy+uKFQqy
L20J0nx7KKoFXoQDkJ5LbUAqNNxlhmZQRUO5mS0vABttuZyKCKi6jL3m/wCq1V2DHPH5III0SY4BPSHV0oAkO0pTBjJa+0Z9sY4e
2G9AUveWb4hd3J6p8YZoIqHfadf1T1228aoID9q+2n7LN2zzIHNABe6kvO/5J6rATPHegAnbDpbuKNRZ5bWt65fsgCuqQeHoUX7d
iN3zQBlqOkFFfR2Z+soAzfdgb07qEA8eSAOpdx09O/HaUL7REeM0AbG9zkdT6LPBiQIvyQBtPdRHArA4mPdAEmO6YQP9pHqocvcI
jQoAmRUYQeHMKHb3DtfEoAlyQ6Yibeqj6Xd6nGEFRJdxTI7Np/8A5fl0E+qStXFTtGAYfeH/ACFAVHFoj9kYOEXQQZnsuEWAcEAU
x0OjgidAF9iANFKpJg65oQxva4QBvAHTI15LOyqYjIEIAMR5b+86OWetUJaA25vnw2IChVIbJIzO6yp1IG5N+PgeyIiqpuEZ55K6
bdDIwhVEVobgOHNW04C2GlsT7qiB3bDs9lztNuaAM1QkNOvSbBLVael1x9LvRADvYDU7i7nH7b/K4C3kq6WBtbpsue9za/cCP/G4
SWnAsqWi/wA7ygDE8EtHAIvQXMaT/SgAfb1uh8cEN7egygCWqu66UDxbNZadYuYRhbkgqMHa0JUh29ARkMPndADUKNxny2rSwCne
0XGeiAp6NMAgCeN8MystfvBTIjLb4zugitBc1rgXTEzjb5yoo925+ZFjggI3u7gTa2e9RrXGcTmgA76rnXwtySMZIv8ALigC2y73
x3IjW9IGGJ+SALc0AExeeSWo6Rv5IAEXmRbxKsNuMcPygCxMHjpxTgZbUANSpkjzTGMJ2OgARr6IAMym0HCPKOS5tZpMWNhntF7w
USiwUzAgWvlwVE2bE5+9vaFRBcCRlDddiXqJMzfp3oCnaQG4Z4zsQjhEzfLeggt1aWxFuo462QxRwMEwTy+aAFl8tx+huUZuyO9M
GdNgAPI02Mk+Z18BHC6AFcS2Zm7hpjusndibYEeqAO1M5D1VyB1ARh6FAAuogmdmm1W/Uzj+UAd90gbATyQHOEZ4nTP5oAIaodGe
PqhNiw45oAd5BwGQXWtjggAbgQfZc8gx/tQBeHUJ8Slc4GUANNzfdYYK8/GiABPBIHBGIBbhmgDD1Fjii1GbrckAGoV7kEnFY5LC
boA9JSqB7d19sH5xsUV2vcREnxCCiQe0Tefqx/VOHCs2c5nZcabkAYqrPLOz0WpzB9sjTmM/ZAEN2jOqDfT3WjtQGs6gc80EGp9R
tJgA0x8aqN7vuMhEA4oKje2oKzTuHv8AhRXb945rhMRYIA0V7D0+aJ3DQ5nUL4IAjaZiqMpVfzBQBKHzNlJSIdTHEIA10yOnHT5e
MFjdV6LbUAS0NLZ2+ijmd6AL7UASX24bBOY5oVDvWEYgmc9gyQA7qcgWz+S0wHNbEcARb24oCsJpCcMs1udTkP8Ap04ebJBBHfbF
41Wk0wfe1uHyugKyPpNI0xWg0nRjOOA2oIMDu3HryWl1N83FroAjjSjLH53xW37Ri42IAjhSM6YKQFEHLRACPlnaMGtWfZn6o/cU
h/h6Y/8A5HfJoQBh6yQEUUhG9AHMkx4zRQ3CPF0AN+OSbpxJH8eGSAEcSDv5q3Xm2YxQBV4J4aKi+x3IAIIiZzwQC+LBAGp4JZmJ
KyjuPFtm9AB6dINaRMxGWOpVsqtIdYCYAUVUMZDTGmcpmkG+P7IKhQ6XEkewJHzCd8k8YvxCAMtZ1jGbXW3LqrI6r/xcgB3Ob/ia
5vJZH1QZ6ak2jbFjCf7n9+oOlw8gEgAX6HxNxlOGCAEpeZjB/pRe2b5GQMuQ0QACvQ/ZbXUgYJ/T0QBEeakdn6Lf3NFgZJIwGe1A
FCsyky84zFtPVQpqOqDE/JAGyt3pd9M2CyspyDn4zQBX3HPM4rZR7XymRogDPTYTlkpSj29jYDD5kIAz0qMyTopLoAacMBMcf0QB
mFIMacsEz9dtvZAAnYDPFcBMT4koACZPub+ydzCBhqgAYFxwCMxhHyQAoF+LiiCJwzlAFxMcTlola8kZZ6aIAdzbEwDYZWQzVmR4
N1FVBGVTAnbZADnSMDjuQBpL3QeHDNCJmeKAOFSMxjlwVTIiYvyQARtUmLTiY9sEjbRGp5YoAfrkti46GzhbzPsYO+90v3GmJIcf
ttwA/qeYMZ8boAI6oGTbbvQK3UZt4hAFu7jpcRIzWVzD1+6ANJr9euWQ2rI0wcZw3XQBocJEznySh2eNwgCwII35JtDB/cIA5wmL
aqy6REaoAEZG3H1TFww2nkgAcG2GATE28aoAu4cL5BVj052QAZm3Mj0TN8pb4wKAKqMBwH8RotTW9Q8YIAiKtGLkaKQq0iRYZYW1
KAItvkmNi0GjbDNABaPdO6cT+yzNaWCEATNOt1sdhgdVi7eo5rXW/idpQVGGr3PSwBqwElyALc4uiUWnTLoQAopypCl25Ld6AKZ1
fYdI+mFo7iKfbxqfQIAi2tBKeg0udhmgDT27+kEbPxitVPtLTETGP6oAyvaXzbNSf+DhsiMdZ4ICoR9N0afspWp2pjefRBBDio5k
RqttTs3Ae3zQBfb/ABFzAJJWJ/avaDjkgCbpfEWui84XPGV5/wDuU9UAetp91SqkS4WGVua8mO5qUzN0FR7ZraTrdVoxtqSvJU/j
FakRc4DLRRVR65/agtBHmkbdVCdv/wBSm3WMNLfJRVKkKvbGLTc6Hmi0PjXaVgOq3mJvtGOcBEBi+05uRInTYpZrKHcgfbeDf5HO
dbKoionuKZNCkYt1P5Ka7nswe1ZABh5GM/xn0CqIseZMiLaqUPw95yzOvjJURUaHW3qQPY3gDDHCbflBFYuqw4D0W09m4Ee3sUEV
H1iZzjYtz+0+d4tjMFBFRTg4zbxZSh7UATEzIN9koIqHLXdJxtClXUGhvsY3oIIgtc0eM1vfTaQQImxzQBhbUc2cdqOaYOUZoA5l
eIvJlIKWOJ8FAG1tUOi5OA2LGxxBFtEAa6g62mBkcd6SnUcRB2+iADBjfvGcXU2W6SRPTgcbwb7VTHxWaP6mUhOWFPEX1ickAH7Z
vTSZOQHogf4gNotGfSL5TCCg/c942kLGTfGLXUTVDqsGZQEC7vvH1bT7cZXO7aBMoAHSoyB4yUr2/bCZMRvQAPt+zJ8b1KDpY2Nf
6dMLTqgKHToBrTu9dFxqdVpkzrjjYcEAXkSIiQBbjKGahAkn+WE2sEEU8fVIAEjTakdXJBuCZGWzJBAxp9WFzJyE5bEFncXAGJJn
JBQtVkQALxzKdz7GRkI264IIoX2xa+W3jbcuc4OsRFgMbCwQQP0sBiHHDdhdO1ocTlfDdx9UAZnMJMxqfkikWIjI4IAzdNpvgU7o
uM45hACNEyMMERjbGSRhzQAhaZbGF8OKMW9AEXx5IAD0AAm5vyRCDHEnkgAQaQ3DPfcLQML6n0QBnFJxA4nlktPUwNw3ncgDOaZA
aZNqYzyl3yTOLREH+AwBE+Z98EAVAJMlU58GbIAMaLS6BqEjK/mMZ3xQAv8Ah4J2/kLU0tOP5vIQAFlEXFskfoxg6ICgmm0NIHz4
8UWJBmcOYQQYnsF7ZhHcBePF0AYy2Be0HktJpy08R6IAyFsxfM8lrZRwJ15IAWnSJjZpxWtjen5+qAEa3oAMa44YotR0BoG3TG2a
ArqbwYBb+tyhh7hGVz+eCCDQ9rXAQIPmGG1W18NlwxcRxnBBRmqULb+S1FzIIAtI53xQBEvoXNjHBa6zmg3tstn+qCDKPKHC+EYn
DRELA4OjIYcEBUPRpTFlvoULD2QQVSpeqkqPajyza0ygKuhThvHZzTOq06REvEze5QRUZ8ScS9rBls1Wp57Ws/rLwJx9/mgislKk
+myWieHjBaH/ABHtqEhptwH6oIrDV7nvXWAIj2tZNU+M05MMGeQQEB/4l3lLGTuXM7x9YmKIIOxAG7tvjbKnlrCLz8oyWCvQaRJa
GO4oKj0bPsdwAWuBuTG4LzNJ1egQWuds5oKj0dXsSQTGemg/VZu0+KvsKgzx2eyChanYzpl6qSBpVGnp2YEygioF3Y44nBTD6I/i
czvtggg8/U7LipqpQHsMPHFAHnndo4KcNBoxGXqgDz4pVG4Eqf8A8I1wyyQBF9v3ndUj5XHEKYZ2LG466IAL/jqreza9ziD1m2vl
9Fm+N/26PbsZI+pxHExyUVaMz/8AqDuZIm2WSyUOydWMkYoINbfjvcWAvfMStNL4dTpt6nEDwEALS+LVv6b8JSV+4oUhDALTjigK
1D4q8fWBnb2ULU7l9Q2lARKVfimOGP7qMZ21SpFigDW74i50gWT0ex6W38QgBKdV9ScrcFtp0WtsBgOYQFIynESRMLVT7cvtFzKC
ABAAMRlktlPsi4XttJiwO1AVHOacQJvgpN3a02ASWjHPEC+vtsQRUKC8HA45KVcKFMRPm4DUIII6m93XSs539uncEgg/2p6YvsuF
pawOfRJc5rehjcRGNPEiZBzmw2IAiS9/Q0Nk/pxUv29GmWNm+N2oCoppqxgp0UKWQ9EEVCn7pbgVNVKdNrOrCBhO1BFZP8UWMgek
/os7a9J4h1zpAQQLV7t7ibbOGa1Adu4C8SdLIAwivUiwMTyUke2olo/uNuSMYNo3ICsP33QAb3wErU+hTaGxAmc7IIrIe4Mb9diI
5tNvltNz6IIF+65xaMY2ReVzQBkgBHOdOeC0ta0npwsNMsSgBGSCea0BoJtBv8v1QAWmOubgY7LLmPgyYvlvyEoAotgEgZZyMCEd
wDgJtI/q2oCsBxOA4DajVKJaCZEGM+KCKVgaGX1Gek4oLg5oyNxnsQQO6R77slTeqBxnHYgBgeoN4n0RQ2WyYxOeNvdAA3DKZueS
urVaAcQJgYbEACDMLSL5lV98kNDdSL7kAcWtb0yHCaQxz8z77VRhvSIbJpgktwxf89UAcWNJwmSqa+HmwxxQA7aMkHZOOgVCrfLd
GMbEAO1hZJAOGZSiq0h0G8XnjqgA7SbzpjlErL9x0O6chrtCANTnEg3yy48CgMqlwjGxvKAOeLujZrqiNqMg+a8abcEAKyek2vY3
yT9TQDmYy8FAHMubnMeiulBuBnmUAOfKL7fnG9dW6QMRjrGSCoTraGttN3Y4wgOrsAjC7uKCoJ91oGUSN1t5Wf77bwZuNPwgqDvr
28uAOJGepQQWuBzwzQBf3XXNzfG+SdtO2AtBidUACc48cMQtje36gfpw2Y5R80AZGPgHgVtPbBoMxYYiMeMoAyf4in27GukTHzUY
6g6ti8RbAoAJ3Hxp5kMNv0VM+HMj6m5ZoAjnd1VqGSXKTHaUrgQboAif7z9V6Gj2jBc9IG0oAhKXY1apE5r0tKp21C/1GMbeLoAj
u1+CiJeIGp9Sm7v4p9zytsIiyAq+57mj2zftUGgu/q4aKOB8xdjhigg0UKL6p6nySSlPe1KYsIhAEpS7KQJicYUWPilYQTA4cUAT
LuyHSLX0WGn8aIjqFth2oKiY7agaQnpgW+WRWA/Fw5vldFwbkoKiWbRj6i1pJiNp2QVC/wDEHuuCMP6pN1FVE0aNPzXacrLzT+7q
k2MDjJQVHo30WmY82Vr4LzlLv69EjzH3OvsgCeNFwaIFpKw0/j3SAHy7eEFG7+4wtBaTwjFLT+I9r3AEuLLQLjTgEAZ/i1Sie4Z9
wx002iLcddSsXxKlSr9y8h+kXxsAggp/xSnSEU2jwc0Nna9u0DqcAUAAqd5Wr4T+FJtb2dIA9YPtkgCMp9m+rHVKmP8AH9lRjOB+
c0AZqXYgAeXfwRKvxuk0joYLbRplZAGql2pc2QCJJAIGija3xys4eQls5Cw9ggqJ1tCk1p63tGAvxBwj3Xlj3fcVbl2BnHBBUep+
72lMOu10C2OMjC3gLzVOrm+55oKj0NT4wxg8jQy2ICiWtp1BjigqHr/GKzpINssFf+GoR9bccvwgDC7vK9UkySdZ2LUX9rSzBxyF
0ARwNd7r9ULT/jmdXS1soANQp1euhD2/9lkNtMdTcQYv89qel3Hn7cfbbJpNIJjGWxcEfTlO9ABe2aeloMtHm2D6lhd3dQM6bxJ9
d6Colq1csAgSQdmahR3bmwTfHNBUH7nuKzre6o95TePpaDCAP//Z
"""


if __name__ == "__main__":
    if bpy.data.filepath:
        pasta = Path(bpy.path.abspath("//"))
    elif bpy.app.background and "__file__" in globals():
        pasta = Path(__file__).resolve().parent
    else:
        pasta = Path.home()
    saida = pasta / "personagem_ps2.glb"
    construir()
    resultado = bpy.ops.export_scene.gltf(
        filepath=str(saida),
        export_format='GLB',
        use_selection=True,
        export_yup=True,
        export_vertex_color='NAME',
        export_vertex_color_name='Cor',
        export_all_vertex_colors=False,
        export_normals=True,
        export_texcoords=True,
        export_animations=False,
    )
    if 'FINISHED' not in resultado:
        raise RuntimeError(f"Falha na exportação de {saida}")
    print(f"GLB salvo em {saida}")
