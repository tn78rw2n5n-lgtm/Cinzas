"""Exporta a copa, os objetos e as quatro atuações num único clipe do jantar."""
import bpy
from pathlib import Path
c=bpy.context.scene
p=Path(bpy.data.filepath).parent
c.frame_start=335
c.frame_end=1188
c.frame_set(335)
# Evita que a transformação de repouso do sofá seja gravada no nó da copa
# quando o exportador considera a rotação constante no intervalo.
marley=bpy.data.objects['Marley']
for curva in list(marley.animation_data.action.fcurves):
    if curva.data_path in ('location','rotation_quaternion'):
        for key in list(curva.keyframe_points)[::-1]:
            if key.co.x<335:curva.keyframe_points.remove(key,fast=True)
        curva.update()
c.frame_set(336);c.frame_set(335)
bpy.ops.object.select_all(action='DESELECT')
moveis=[]
for o in list(c.objects):
    if o.type not in {'ARMATURE','MESH'}:continue
    g=o.users_collection[0].name
    if g.startswith('Elenco') and not o.name.startswith('Celular'):
        continue
    if ('Copa' in g or 'Paredes' in g) and o.matrix_world.translation.x<4:
        moveis.append(o);o.select_set(True)
    else:bpy.data.objects.remove(o,do_unlink=True)
bpy.context.view_layer.objects.active=moveis[0]
bpy.ops.object.join()
estatico=bpy.context.view_layer.objects.active
estatico.name='Copa • cenário'
bpy.ops.object.select_all(action='DESELECT')
for obj in c.objects:
    if obj.type not in {'ARMATURE','MESH'}:continue
    obj.select_set(True)
    if obj.type!='MESH':continue
    # Na cópia de intercâmbio, proporções permanentes passam para a base.
    if obj.data.shape_keys:
        ch=obj.data.shape_keys.key_blocks
        dynamic=['Conversa','Sorriso','Pálpebras']
        import numpy as np
        base=np.empty(len(obj.data.vertices)*3,'f')
        ch[0].data.foreach_get('co',base)
        delta=np.zeros_like(base);tmp=np.zeros_like(base)
        for k in list(ch)[1:]:
            if k.name in dynamic:continue
            if k.value!=0:
                k.data.foreach_get('co',tmp)
                delta+=(tmp-base)*k.value
            obj.shape_key_remove(k)
        for k in ch:
            k.data.foreach_get('co',tmp)
            k.data.foreach_set('co',tmp+delta)
        if len(ch)==1:obj.shape_key_clear()
    for m in obj.data.materials:
        if not m or not m.use_nodes:continue
        nodes=m.node_tree.nodes
        bs=nodes.get('Principled BSDF')
        if not bs:continue
        for k in ['Metallic','Normal','Roughness']:
            for conn in list(bs.inputs[k].links):m.node_tree.links.remove(conn)
        bs.inputs['Roughness'].default_value=.81
        bs.inputs['Metallic'].default_value=0
bpy.ops.export_scene.gltf(filepath=str(p/'Jantar.glb'),export_format='GLB',use_selection=True,
 export_animation_mode='SCENE',export_animations=True,export_anim_scene_split_object=False,
 export_frame_range=True,export_anim_slide_to_zero=True,export_frame_step=1,
 export_morph=True,export_morph_normal=False,export_morph_animation=True,export_optimize_animation_size=True,
 export_optimize_animation_keep_anim_object=True,export_cameras=False,export_lights=False,export_skins=True,export_yup=True)

