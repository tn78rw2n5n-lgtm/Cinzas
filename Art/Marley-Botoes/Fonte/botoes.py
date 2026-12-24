"""Adiciona dois botões à polo do Marley. Blender 4.5 LTS em segundo plano."""
from pathlib import Path
import sys
import bpy
import numpy as np

pasta=Path(__file__).resolve().parents[1]
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
out=Path(args[0]).resolve() if args else pasta
mapas=out/'Fonte'/'Mapas'
mapas.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(pasta.parent/'Marley-Gola'/'Marley.blend'))
c=bpy.context.scene
camisa=next(o for o in c.objects if 'tshirt' in o.name)
m=camisa.data
original=m.materials[0]
uv=m.uv_layers[0].data
material=original.copy()
material.name='Marley_Polo_Dois_Botoes'
camisa.data.materials.append(material)
# Ampliar só a faixa do peito. As UVs exteriores e o segundo canal continuam iguais.
u0,v0,du,dv=188.,716.,176.,208.
poligonos={8,11,12,162,169,247,250,251,400,407}
for i in poligonos:
    p=m.polygons[i]
    p.material_index=1
    for l in p.loop_indices:
        a,b=uv[l].uv
        s,t=(a*1024-u0)/du,(b*1024-v0)/dv
        assert 0.<s<1. and 0.<t<1.
        uv[l].uv=(s,t)
m.update()
# Espaço dos mapas originais. A frente da polo tem cerca de 9,6 texels por cm.
CENTRO=276.37
BOTOES=(841.8,784.25)
RAIO=7.20
N=512
v,u=np.indices((N,N),dtype='f')
u=(u+.5)*du/N+u0
v=(v+.5)*dv/N+v0
x=u-CENTRO
rng=np.random.default_rng(1728)

def recuperar(img):
    w,h=img.size
    assert w==h==1024 and not img.is_float
    data=np.empty(w*h*4,dtype='f')
    img.pixels.foreach_get(data)
    data=data.reshape((h,w,4))[:,:,:3]*255
    a=np.floor(u-.5).astype('i')
    b=np.floor(v-.5).astype('i')
    f=(u-.5-a)[...,None]
    g=(v-.5-b)[...,None]
    return ((1-f)*((1-g)*data[b,a]+g*data[b+1,a])+f*((1-g)*data[b,a+1]+g*data[b+1,a+1]))
def mistura(a,b,w):
    return a+(b-a)*w[...,None]
def faixa(z,l,h):
    f=np.clip((z-l)/(h-l),0,1)
    return f*f*(3.-2.*f)
def gauss(z,r):
    return np.exp(-(z/r)**2)
def gravar(tag,cor):
    nome='Marley_Botoes_'+tag+'.png'
    im=bpy.data.images.new(nome,width=N,height=N,alpha=False)
    if tag!='BaseColor':im.colorspace_settings.name='Non-Color'
    rgba=np.ones((N,N,4),dtype='f')
    rgba[:,:,:3]=np.clip(cor/255.,0,1)
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.file_format='PNG'
    im.filepath_raw=str(mapas/nome)
    im.save()
    im.pack()
    im.filepath_raw='//Fonte/Mapas/'+nome
    return im
texturas={n.image.name.split('_')[-1][:-4]:n for n in material.node_tree.nodes if n.type=='TEX_IMAGE'}
cor=recuperar(texturas['BaseColor'].image)
normal=recuperar(texturas['Normal'].image)
orm=recuperar(texturas['ORM'].image)
# Vista com costura dupla e arremate na extremidade inferior.
d=np.minimum(15.8-abs(x),v-762.5)
masc=faixa(v,899,863)
pano=faixa(d,-.6,.7)*masc
linha=gauss(d-2.12,.41)*(.46+.54*np.cos(v*2.01+x*2.23))
bainha=-34*gauss(d+.65,.81)-15*gauss(d+1.5,2.15)+12*gauss(d-1.14,.64)
bainha+=-15*gauss(d-2.1,.56)+linha*24
tira=197+(cor.mean(2)-198)*.57+4.4*np.cos(x*5.85)+rng.normal(0,2.8,x.shape)
cor=mistura(cor,tira[...,None]*[1.006,1.,.995],pano)
cor+=(masc*bainha)[...,None]
relevo=.58*pano+masc*(.106*linha-.12*gauss(d-2.1,.585)-.16*gauss(d+.35,.71))
cobertura=np.zeros_like(x)
for i,cy in enumerate(BOTOES):
    y=(v-cy)*.985
    # Casa, sombra de contato e aro arredondado.
    r=np.hypot(x,y)
    luz=(-.49*x+.84*y)/np.maximum(r,.025)
    casa=faixa(abs(y),10.15,9.15)*gauss(x-.14,.67)
    a=faixa(r,RAIO+.23,RAIO-.23)
    sombra=.62*gauss(np.hypot(x-.61,y+1.08),8.1)**1.1+.26*gauss(r-6.4,1.65)+.27*casa
    cor*=1-sombra[...,None]
    relevo-=.27*casa
    forma=faixa(r,RAIO,RAIO-1.12)
    aro=gauss(r-5.84,.89)
    rebaixo=gauss(r-4.49,.56)
    borda=gauss(r-6.87,.61)
    valor=69+23*aro-21*rebaixo-27*borda+10*luz+26*luz*(borda-rebaixo)
    valor+=11*gauss(r-5.69,.27)+rng.normal(0,3.5,x.shape)+3*np.cos(.55*y-.74*x)
    resina=valor[...,None]*[.943,.986,1.02]
    espessura=1.21*forma+.52*aro-.14*rebaixo
    # Quatro furos com dois pontos de linha cruzada.
    ang=(.145,-.24)[i]
    xx=x*np.cos(ang)+y*np.sin(ang)
    yy=y*np.cos(ang)-x*np.sin(ang)
    f=np.hypot(abs(xx)-1.98,abs(yy)-1.98)
    furo=faixa(f,1.12,.64)
    resina=mistura(resina,np.array([19.,18.,16.]),furo)
    espessura-=furo*.52
    borda_fio=faixa(np.maximum(abs(xx),abs(yy)),2.13,1.54)
    eixo=np.minimum(abs(xx-yy),abs(xx+yy))*.707
    fio=faixa(eixo,.66,.22)*borda_fio
    resina*=1-.49*(gauss(eixo,.93)*borda_fio)[...,None]
    resina=mistura(resina,(186+11*np.sin(7*xx))[...,None]*[1.018,1.,.952],fio)
    cor=mistura(cor,resina,a)
    relevo+=(espessura+.31*fio)*a
    cobertura=np.maximum(cobertura,a)
    orm=mistura(orm,np.array([250.,168.,0.]),a)
    orm[:,:,0]-=np.clip(sombra,0,1)*39*(1-a)
# O relevo é convertido para as normais tangentes do glTF.
dy,dx=np.gradient(relevo,dv/N,du/N)
n=normal/127.5-1.
n[:,:,:2]*=(1.-cobertura[...,None])
n[:,:,0]-=dx*.92
n[:,:,1]-=dy*.92
n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.0001)
for tag,data in [('BaseColor',cor),('Normal',(n+1)*127.5),('ORM',orm)]:
    texturas[tag].image=gravar(tag,data)
camisa['botoes']=len(BOTOES)
bpy.ops.object.select_all(action='DESELECT')
for o in c.objects:
    if o.type in {'MESH','ARMATURE'}:o.select_set(True)
bpy.context.view_layer.objects.active=camisa
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=str(out/'Marley.glb'),export_format='GLB',
    use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
    export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
    export_all_influences=True,export_yup=True)
bpy.ops.object.select_all(action='DESELECT')
camisa.select_set(True)
bpy.context.preferences.filepaths.save_version=0
for area in bpy.context.screen.areas:
    if area.type!='VIEW_3D':continue
    vista=area.spaces.active
    vista.region_3d.view_location=(0,0,1.605)
    vista.region_3d.view_distance=.97
    vista.region_3d.view_perspective='ORTHO'
    vista.shading.type='RENDERED'
    vista.shading.use_scene_lights_render=True
    vista.shading.use_scene_world_render=True
    vista.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Marley.blend'),compress=True,relative_remap=False)

