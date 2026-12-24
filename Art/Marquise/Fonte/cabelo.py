"""Mechas em coordenadas locais da cabeça, com pesos graduais até a coluna."""
import bpy
from mathutils import Vector
import math
import numpy as np

def cabelo(cena,partes,rig,mapas,faixa):
    # Da risca ao meio das costas. Cada linha acompanha uma curva transversal.
    secoes=[
    [(-2.25,180.5,9.85),(-2.06,183.45,8.91),(-1.88,186.57,5.86),(-1.58,188.37,1.7),(-1.2,188.97,-2.4),(-.55,188,-5.8),(0,186.5,-8.35)],
    [(2.56,181.04,10.55),(3.15,184.65,9.36),(3.37,187.45,6.35),(3.44,188.83,1.5),(3.21,188.5,-3.6),(2.8,187.3,-7.85),(0,184.15,-11.1)],
    [(5.56,179.6,9.04),(6.85,183.15,8.71),(7.48,185.41,5.38),(7.74,186.55,-.2),(7.5,185.3,-6.4),(5.4,183.4,-10.7),(0,181,-12.63)],
    [(7.84,176.9,6.82),(9.25,179.1,6.37),(10.5,180.55,3.8),(10.8,181.7,-2.1),(9.96,181.1,-7.48),(6.34,179.1,-11.82),(0,176.6,-13.73)],
    [(8.35,171.8,4.7),(10,173.6,4.32),(11.54,175.1,.64),(11.5,175.8,-3.9),(9.9,174.8,-9.28),(6.3,173.3,-12.8),(0,170.2,-14.1)],
    [(9.17,166.7,4.15),(10.25,167.4,2.47),(11.85,168.7,-1.26),(11.8,169,-5.9),(9.93,168.3,-10.58),(5.8,166.1,-13.41),(0,164.3,-13.7)],
    [(9.14,161.7,1.79),(9.67,161.6,-.85),(11.63,162.8,-4.58),(11.7,163.1,-8.8),(9.22,162.4,-12.66),(5.3,160.7,-13.13),(0,159.8,-13.9)],
    [(8.45,158.5,-4.9),(10.61,158.3,-6.46),(12.45,158.2,-8.91),(12.25,157.4,-11.7),(8.66,156.5,-14.05),(5.2,155.2,-15.83),(0,154.1,-15.95)],
    [(10.6,154.8,-11.75),(12.93,154.3,-12.08),(13.8,153.6,-12.06),(12.9,152.4,-14.44),(9.1,151.2,-16.9),(4.7,150.25,-16.5),(0,148.9,-17.6)],
    [(10.58,150.9,-13.91),(13.9,150.4,-13.5),(14.3,149.46,-15.31),(11.42,147.5,-16.31),(9.09,146.5,-16.96),(4.77,144.9,-18.2),(0,143.8,-18.3)],
    [(9.8,146.3,-15.76),(11.86,145.25,-15.92),(13,144.4,-16.63),(11.16,142.5,-17.86),(7.32,141.38,-18.36),(4.07,139.2,-19.74),(0,138.6,-18.41)],

    [(9.1,137.48,-16.57),(10.54,134.79,-17.53),(11.72,133.8,-18.44),(9.38,132.69,-17.95),(6.1,130.02,-18.55),(3.19,128.2,-17.64),(0,129.6,-17.8)],
    [(10.5,132.58,-16.4),(11.71,129.35,-17.14),(9.67,126.9,-18.71),(8.21,128.2,-18.31),(5.6,123.24,-18.10),(2.72,121.6,-19.9),(0,124.74,-18.78)]]
    vs=[]
    fs=[]
    uvs=[]
    def superficie(filas,uvs_x,uvs_y,inv=False):
        n=len(filas[0])
        inicio=len(vs)
        for fila in filas:vs.extend(fila)
        for i,(u0,u1) in enumerate(zip(uvs_y,uvs_y[1:])):
            for j,(a,b) in enumerate(zip(uvs_x,uvs_x[1:])):
                k=inicio+i*n+j
                indices=(k,k+n,k+n+1,k+1)
                tex=((a,1-u0),(a,1-u1),(b,1-u1),(b,1-u0))
                fs.append(indices[::-1] if inv else indices)
                uvs.append(tex[::-1] if inv else tex)
    for lado in [1,-1]:
        rede=[]
        for i,secao in enumerate(secoes):
            fila=[]
            for j,(x,y,z) in enumerate(secao):
                if lado<0 and i>0 and j<6:
                    x=-x-(1.43 if i==1 else .66 if i==2 else 0)
                    y-=.44 if i<5 else .68*math.cos(j*2.8+i*.82)
                    z-=.77*math.sin(j*.91+i*.6)
                if i>6 and j!=6:
                    x+=.68*math.sin(1.67*i+.5*j)
                fila.append((x,y,z))
            rede.append(fila)
        # Passagem mais suave da coroa às têmporas, com a mesma malha.
        origem=np.array(rede)
        for i in range(1,len(rede)-1):
            for j in range(6):
                p=origem[i,j]
                media=(origem[i-1,j]+origem[i+1,j])*.5
                t=.15 if i<5 else .22 if i<8 else .30
                rede[i][j]=p+(media-p)*t
        ux=[.008,.114,.222,.34,.461,.572,.692]
        superficie(rede,ux if lado>0 else [.750-u for u in ux],[.001,.055,.112,.17,.242,.311,.378,.453,.53,.607,.69,.885,.993],lado<0)
    # Redistribui as faces das duas mechas da frente ao longo das ondas.
    # A interpolação cúbica suaviza a silhueta sem aumentar o número de faces.
    def mecha(linha,inverter=False):
        grade=[]
        pontos=np.array(linha)
        for k in range(2*len(pontos)-1):
            i=k//2
            p=pontos[i]
            if k%2:
                ant=pontos[max(0,i-1)]
                seg=pontos[i+1]
                prox=pontos[min(i+2,len(pontos)-1)]
                p=(9*(p+seg)-(ant+prox))/16
            x,y,z,lx,ly,lz=p
            centro=Vector((x,y,z+.16))
            d=Vector((lx,ly,lz))*(-1 if inverter else 1)
            grade.append([centro-d,centro+d])
        superficie(grade,[.752,.998],np.linspace(.012,.995,len(grade)))
    # Cachos angulares moldam as têmporas e descem sobre a blusa.
    mecha([(-2.21,181.37,10.16,.15,1.26,-.42),(1.15,181.96,10.68,.28,2.08,-1.43),
        (5.15,180.75,9.93,1.35,2.25,-1.43),(8.18,177.96,8.11,1.97,1.67,-1.47),
        (9.49,173.36,6.36,1.87,.34,-1.83),(9.15,168.82,5.36,1.94,-.26,-1.87),
        (9.28,164.31,4.68,2.12,.28,-2.04),(11.31,158.41,5.74,2.33,-.3,-1.81),
        (10.94,152.1,9.05,2.35,.38,-1.32),(9.78,147.97,13.03,2.31,.44,-1.18),
        (10.76,143.6,16.4,2.29,.44,-1.52),(12.34,139.38,18.61,1.92,-.13,-1.55),
        (11.78,135.86,21.71,1.03,-.55,-1.28),(9.93,131.85,22.42,.56,.1,-.65)])
    mecha([(-2.29,181.19,10.14,-.17,1.32,-.57),(-5.12,180.82,9.32,-.95,2.04,-1.28),
        (-7.95,178.56,7.34,-1.91,1.46,-1.72),(-9.59,174.73,5.44,-2.03,.42,-1.75),
        (-9.34,169.49,4.62,-1.69,-.01,-1.72),(-9.49,165.73,4.31,-1.82,.12,-1.66),
        (-10.39,161.3,3.95,-2.05,.85,-1.32),(-10.54,157.5,4.71,-1.61,.42,-1.11),
        (-8.45,152.39,7.25,-1.81,.11,-.98),(-8.36,148,11.58,-1.41,.08,-.54),
        (-10.1,144.08,16.44,-.31,.35,-.23)],True)
    def fio(linha,inv=False):
        grade=[[Vector((x,y,z))+s*Vector((u,v,w)) for s in (-1,1)] for x,y,z,u,v,w in linha]
        superficie(grade,[.751,.999],np.linspace(.012,.998,len(linha)),inv)
    for lado in [1,-1]:
        fio([(lado*x,y,z,lado*dx,dy,dz) for x,y,z,dx,dy,dz in [
          (5.89,183.95,5.88,.68,-1.8,1.12),(9.61,180.3,3.4,.16,-.54,2.54),(10.52,175.4,1.92,.08,.4,2.72),
          (10.53,169.4,1.41,.37,-.88,3.12),(11.61,165.3,-1.12,.49,-.8,2.75),
          (11.26,161.6,-3.1,.74,-.66,2.73),(11.03,157.34,-8.25,.91,-1.45,2.43),
          (13.21,153.2,-11.5,1.03,-1.16,1.12),(13.64,149.26,-14.6,1.03,-1.02,.66),
          (12.24,144.22,-16.1,.84,-.51,.52)]],lado>0)
    for lado in (1,-1):
        fio([(lado*x,y-.72*lado,z,dx,dy,dz*lado) for x,y,z,dx,dy,dz in [
            (3.5,184.66,-9.26,1.52,0,.89),
            (6.24,175.4,-12.53,2.52,.61,1.51),(6.14,166.9,-13.38,2.88,0,1.51),
            (7.71,159.9,-14.06,3.16,0,1.31),(9.7,153,-16.29,3.22,-.17,.93),
            (8.17,146.02,-18.32,3.33,.21,.94),(6.87,140.2,-19.71,3.59,.75,1.35),
            (8.63,134.82,-19.27,3.68,.37,.8),(8.39,129,-20.42,3.17,.19,.72),
            (5.86,123.9,-19.46,2.91,.56,.42),(7.9,119.1,-19.15,1.18,.66,.51)]],True)
    # Fios mais finos delineiam a risca e rompem a borda das mechas maiores.
    fio([(-2.25,181.01,10.39,-.20,.87,-.21),(1.22,180.44,11.22,.15,.95,-.50),
         (4.32,179.38,10.71,.58,1.07,-.62),(6.72,177.62,9.40,.96,.8,-.49),
         (7.82,175.54,8.18,.82,.18,-.48),(7.24,172.23,7.96,.85,-.02,-.41),
         (6.98,169.16,7.83,.59,-.18,-.24),(7.63,165.01,6.93,.26,-.14,-.32)])
    fio([(-2.18,181.52,10.64,-.28,1.10,-.32),(-5.18,181.48,9.98,-.51,1.20,-.52),
         (-7.33,179.27,8.61,-.77,.97,-.63),(-8.68,176.51,7.47,-1,.16,-.67),
         (-8.5,173.72,7.19,-.93,-.08,-.72),(-7.67,170.35,7.54,-.82,-.17,-.61),
         (-7.15,166.83,7.09,-.63,-.14,-.35),(-8.57,163.08,6.27,-.29,-.06,-.31)],True)
    # Folga da mecha em relação à superfície da blusa, em centímetros.
    from mathutils.bvhtree import BVHTree
    tecido=BVHTree.FromObject(partes['tshirt'],bpy.context.evaluated_depsgraph_get())
    def ajustar(p):
        x,y,z=p
        if y>162:return p
        # Mantém o contato visual com a blusa mais estreita sem mudar o corte.
        f=faixa(y,157,137)*faixa(z,3,10)
        p=Vector((x*(1-.082*f),y,z*(1-.134*f)))
        topo=faixa(y,148,159)
        frente=faixa(z,0,8)-faixa(z,0,-10)
        n=Vector((0,topo,frente)).normalized()
        if n.length<.1:return p
        q=tecido.ray_cast(p+n*56,-n)[0]
        if q is None:return p
        folga=.95+1.25*topo*faixa(z,1,-8)
        recuo=(q-p).dot(n)+folga
        return p+n*max(0,min(5,recuo))
    vs=[ajustar(Vector(p)) for p in vs]
    malha=bpy.data.meshes.new('Marquise · Cabelo ondulado')
    malha.from_pydata(vs,[],fs)
    malha.update()
    for nome in ('UVMap','UVMap.001'):
        uv=malha.uv_layers.new(name=nome)
        for pol,lista in zip(malha.polygons,uvs):
            pol.use_smooth=True
            for l,co in zip(pol.loop_indices,lista):
                uv.data[l].uv=co
    malha.uv_layers.active_index=0
    malha.uv_layers[0].active_render=True
    obj=bpy.data.objects.new('Marquise_Cabelo',malha)
    cena.collection.objects.link(obj)
    obj.parent=rig
    obj.matrix_world=partes['head2'].matrix_world.copy()
    grupos={n:obj.vertex_groups.new(name=n) for n in ('Head','Neck','Spine1','Spine')}
    for i,(x,y,z) in enumerate(vs):
        h=faixa(y,154,168)
        n=(1-h)*faixa(y,149,163)
        c=faixa(y,129,145)
        for nome,peso in [('Head',h),('Neck',n),('Spine1',(1-h-n)*c),('Spine',(1-h-n)*(1-c))]:
            if peso>.000001:grupos[nome].add([i],peso,'REPLACE')
    obj.modifiers.new('Esqueleto','ARMATURE').object=rig
    mat=bpy.data.materials.new('Marquise · Castanho avermelhado')
    mat.use_nodes=True
    mat.surface_render_method='DITHERED'
    nos=mat.node_tree.nodes
    link=mat.node_tree.links.new
    p=nos.get('Principled BSDF')
    p.inputs['Specular IOR Level'].default_value=.087
    p.inputs['Roughness'].default_value=.78
    cor=nos.new('ShaderNodeTexImage')
    cor.location=(-676,184)
    cor.image=bpy.data.images.load(str(mapas/'Ondas.png'))
    cor.image.pack()
    corte=nos.new('ShaderNodeMath')
    corte.location=(-310,-74)
    corte.operation='GREATER_THAN'
    corte.inputs[1].default_value=.5
    link(cor.outputs['Alpha'],corte.inputs[0])
    link(corte.outputs[0],p.inputs['Alpha'])
    link(cor.outputs['Color'],p.inputs['Base Color'])
    malha.materials.append(mat)
    malha.calc_loop_triangles()
    obj['triangulos_fonte']=len(malha.loop_triangles)
    partes['cabelo']=obj
    print('CABELO',len(malha.loop_triangles))
