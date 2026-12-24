"""Blender 4.5. Dois botões nas pontas da gola, com o peito da camisa liso."""
from pathlib import Path
import sys
import bpy
import numpy as np

pasta=Path(__file__).resolve().parents[1]
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
out=Path(args[0]).resolve() if args else pasta
mapas=out/'Fonte'/'Mapas'
mapas.mkdir(parents=True,exist_ok=True)
# Partir da polo sem carcela. O material do corpo da camisa permanece intacto.
bpy.ops.wm.open_mainfile(filepath=str(pasta.parent/'Marley-Gola'/'Marley.blend'))
c=bpy.context.scene
camisa=next(o for o in c.objects if 'tshirt' in o.name)
assert len(camisa.data.materials)==1
gola=bpy.data.objects['Marley_Gola_Polo']
m=gola.data
mat=m.materials[0]
mat.name='Marley_Gola_Dois_Botoes'
nodes=mat.node_tree.nodes
albedo=next(n for n in nodes if n.type=='TEX_IMAGE')
original=albedo.image
w,h=original.size
assert (w,h)==(512,256)
data=np.empty(w*h*4,dtype='f')
original.pixels.foreach_get(data)
data=data.reshape(h,w,4)[:,:,:3]*255
# As duas abas compartilham o tecido mas têm diagonais distintas.
# Uma cópia do padrão de algodão por lado permite compensar a perspectiva do UV.
W,H=2048,512
v,u=np.indices((H,W),dtype='f')
s=((u+.5)*2/W % 1.)*w-.5
t=(v+.5)*h/H-.5
a,b=np.floor(s).astype(int),np.floor(t).astype(int)
f,g=(s-a)[...,None],(t-b)[...,None]
cor=((1-f)*((1-g)*data[b%h,a%w]+g*data[(b+1)%h,a%w])+
     f*((1-g)*data[b%h,(a+1)%w]+g*data[(b+1)%h,(a+1)%w]))
relevo=np.zeros((H,W),dtype='f')
uv=m.uv_layers[0].data
for poly in m.polygons:
    lado=int(poly.center.x>0)
    for j in poly.loop_indices:
        uv[j].uv.x=(uv[j].uv.x+lado)*.5
m.update()
m.calc_loop_triangles()
rng=np.random.default_rng(1768)
RAIO=7.2
# Posição de cada botão em relação à ponta da respectiva aba, em cm.
X,Y=5.93,148.54
RX,RY=.675,.593

def mistura(a,b,w):
    return a+(b-a)*w[...,None]
def faixa(z,l,h):
    f=np.clip((z-l)/(h-l),0,1)
    return f*f*(3.-2.*f)
def gauss(z,r):
    return np.exp(-(z/r)**2)
def gravar(tag,cor):
    nome='Marley_Gola_'+tag+'.png'
    im=bpy.data.images.new(nome,width=W,height=H,alpha=False)
    if tag!='BaseColor':im.colorspace_settings.name='Non-Color'
    rgba=np.ones((H,W,4),dtype='f')
    rgba[:,:,:3]=np.clip(cor/255.,0,1)
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.file_format='PNG'
    im.filepath_raw=str(mapas/nome)
    im.save()
    im.pack()
    im.filepath_raw='//Fonte/Mapas/'+nome
    return im


for i,lado in enumerate((-1,1)):
    # Rasterizar no atlas a posição física dos dois painéis próximos à ponta.
    pos=np.zeros((H,W,2),dtype='f')
    for tri in m.loop_triangles:
        if tri.polygon_index%14 not in (9,11):continue
        xyz=np.array([m.vertices[j].co[:] for j in tri.vertices])
        if xyz[:,0].mean()*lado<0:continue
        coords=np.array([uv[l].uv[:] for l in tri.loops])*[W,H]-.5
        x0,y0=np.maximum(0,np.floor(coords.min(0)).astype(int)-1)
        x1,y1=np.minimum([W,H],np.ceil(coords.max(0)).astype(int)+2)
        yi,xi=np.mgrid[y0:y1,x0:x1]
        bar=np.stack((xi,yi,np.ones_like(xi)),axis=-1)@np.linalg.inv(np.c_[coords,np.ones(3)])
        ok=bar.min(2)>=-1.e-6
        pos[y0:y1,x0:x1][ok]=bar[ok]@xyz[:,:2]
    rows,cols=np.where((abs(pos[:,:,0]-lado*X)<2.1)&(abs(pos[:,:,1]-Y)<1.95))
    x=(pos[rows,cols,0]-lado*X)*RAIO/RX
    y=(pos[rows,cols,1]-Y)*RAIO/RY
    assert np.hypot(x,y).min()<.65
    # Casa, sombra de contato e aro arredondado.
    r=np.hypot(x,y)
    luz=(-.49*x+.84*y)/np.maximum(r,.025)
    casa=faixa(abs(y),8.25,7.45)*gauss(x-.14,.61)
    a=faixa(r,RAIO+.23,RAIO-.23)
    sombra=.62*gauss(np.hypot(x-.61,y+1.08),8.1)**1.1+.26*gauss(r-6.4,1.65)+.27*casa
    local=cor[rows,cols]
    local*=1-sombra[...,None]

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
    cor[rows,cols]=mistura(local,resina,a)
    relevo[rows,cols]=(espessura+.31*fio)*a-.19*casa


# O relevo usa os eixos tangentes da própria gola.
dy,dx=np.gradient(relevo)
n=np.stack((-dx*1.21,-dy*1.82,np.ones_like(dx)),axis=-1)
n/=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),.0001)
albedo.image=gravar('BaseColor',cor)
mapa=nodes.new('ShaderNodeTexImage')
mapa.image=gravar('Normal',(n+1)*127.5)
mapa.location=(-720,-210)
normal=nodes.new('ShaderNodeNormalMap')
normal.location=(-310,-175)
normal.inputs['Strength'].default_value=.86
mat.node_tree.links.new(mapa.outputs[0],normal.inputs['Color'])
mat.node_tree.links.new(normal.outputs[0],nodes.get('Principled BSDF').inputs['Normal'])
gola['botoes']=2
if original.users==0:bpy.data.images.remove(original)
bpy.ops.object.select_all(action='DESELECT')
for o in c.objects:
    if o.type in {'MESH','ARMATURE'}:o.select_set(True)
bpy.context.view_layer.objects.active=gola
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=str(out/'Marley.glb'),export_format='GLB',
    use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
    export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
    export_all_influences=True,export_yup=True)
bpy.ops.object.select_all(action='DESELECT')
gola.select_set(True)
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

