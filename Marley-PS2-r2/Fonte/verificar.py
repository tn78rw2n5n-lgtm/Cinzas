from pathlib import Path
import bpy,json
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'Marley.glb'))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
mesh=obj.data;mesh.calc_loop_triangles()
rig=obj.find_armature()
info=json.loads((root/'Conferencia.json').read_text())
assert abs(obj.dimensions.z-info['altura_m'])<.001
assert len(mesh.loop_triangles)==info['triangulos']
assert len(rig.data.bones)==info['ossos']
assert not mesh.validate(verbose=True)
assert all(abs(sum(w.weight for w in v.groups)-1)<.0003 for v in mesh.vertices)
assert len(mesh.uv_layers)
tex=[n.image for m in mesh.materials for n in m.node_tree.nodes if n.type=='TEX_IMAGE']
assert sorted(list(i.size) for i in tex)==sorted(info['mapas'].values())
info['reabertura_blender']=bpy.app.version_string
info['triangulos_reimportados']=len(mesh.loop_triangles)
info['texturas_reimportadas']=len(tex)
print('VALIDADO',info)
(root/'Conferencia.json').write_text(json.dumps(info,ensure_ascii=False,indent=2))
