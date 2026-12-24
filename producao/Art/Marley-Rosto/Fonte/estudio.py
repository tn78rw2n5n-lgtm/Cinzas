"""Prepara uma cópia para examinar o modelo editável com a luz de Previa/rosto_0.png."""
import bpy
from pathlib import Path
from mathutils import Vector
import sys

base=Path(bpy.data.filepath)
saida=base.with_name("Marley-Estudio.blend")
if base.name!="Marley.blend" or saida.exists():
    raise RuntimeError("Abra Marley.blend e escolha um caminho livre para a cópia de estúdio.")
c=bpy.context.scene
c.render.engine="CYCLES"
c.cycles.samples=10
c.cycles.use_denoising=True
c.cycles.preview_samples=12
c.cycles.use_preview_denoising=True
c.cycles.preview_denoising_start_sample=1
c.render.resolution_x=610
c.render.resolution_y=620
c.render.resolution_percentage=100
c.render.image_settings.file_format="PNG"
c.view_settings.view_transform="AgX"
c.view_settings.look="AgX - Medium High Contrast"
c.world=bpy.data.worlds.new("Estúdio")
c.world.color=(.10,.11,.13)
colecao=bpy.data.collections.new("Estúdio · câmera e luzes")
c.collection.children.link(colecao)

def colocar(dados,posicao,foco):
    obj=bpy.data.objects.new(dados.name,dados)
    colecao.objects.link(obj)
    obj.location=posicao
    obj.rotation_euler=(Vector(foco)-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj

for nome,x,y,z,energia,tamanho in [
    ("Principal",-3,-4,4,320,3.5),("Preenchimento",2.5,-2,2,85,2.8),("Recorte",1,1.8,3.2,170,2)]:
    luz=bpy.data.lights.new(nome,'AREA')
    luz.energy=energia
    luz.size=tamanho
    colocar(luz,(x,y,z),(0,0,1.3))

dados=bpy.data.cameras.new("Marley · frente")
dados.type='ORTHO'
dados.ortho_scale=.39
dados.passepartout_alpha=.96
cam=c.camera=colocar(dados,(0,-4,1.835),(0,0,1.765))
bpy.ops.object.select_all(action='DESELECT')
obj=next(o for o in c.objects if 'head2' in o.name)
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
bpy.context.view_layer.update()
for area in bpy.context.screen.areas:
    if area.type!='VIEW_3D':
        continue
    v=area.spaces.active
    v.camera=cam
    v.shading.type='MATERIAL'
    v.shading.use_scene_lights=True
    v.shading.use_scene_world=True
    v.shading.use_scene_lights_render=True
    v.shading.use_scene_world_render=True
    v.overlay.show_overlays=False
    v.show_gizmo=False
    rv=v.region_3d
    rv.view_location=(0,0,1.765)
    rv.view_distance=.67
    rv.view_rotation=cam.matrix_world.to_quaternion()
    rv.view_camera_zoom=0
    rv.view_camera_offset=(0,0)
    rv.view_perspective='CAMERA'
bpy.ops.wm.save_as_mainfile(filepath=str(saida),compress=True)

