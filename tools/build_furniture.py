"""Blender furniture authoring/export; run with -- /workspace/root."""
import os, bpy, json, sys, math
from pathlib import Path
from mathutils import Vector, Euler
root=Path(sys.argv[sys.argv.index('--')+1]).resolve();out=root/'Art/Furniture';res=root/'UnityPrototype/Assets/Resources/Furniture';res.mkdir(parents=True,exist_ok=True)
cat=json.loads((out/'catalog.json').read_text());manifest=[]
def vec(d):return Vector((d['x'],-d['z'],d['y']))
for item in cat['models']:
 if os.getenv('ONLY') and item['name'] not in os.getenv('ONLY').split(','):
  previous=json.loads((out/'manifest.json').read_text())
  manifest.append(next(v for v in previous if v['name']==item['name']))
  continue
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 for i,p in enumerate(item['parts']):
  if p['kind'] in ('cube','cushion'):bpy.ops.mesh.primitive_cube_add(size=1)
  elif p['kind']=='cylinder':bpy.ops.mesh.primitive_cylinder_add(vertices=20,radius=.5,depth=1)
  else:bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
  ob=bpy.context.object;ob.name=f"{item['name']}_parte_{i:02d}";ob.location=vec(p['position'])
  sc=p['scale'];ob.scale=(sc['x'],sc['z'],sc['y'])
  # Compose rotation using the same X/Y/Z axes as the runtime recipe.
  r=p['rotation'];q=Euler(tuple(math.radians(r[k])for k in ['x','y','z']),'XYZ').to_quaternion()
  ob.rotation_mode='QUATERNION';ob.rotation_quaternion=(q.w,q.x,-q.z,q.y)
  bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
  if p['kind'] in ('cube','cushion'):
   bevel=ob.modifiers.new('Bordas arredondadas','BEVEL');bevel.width=min(sc.values())*.42 if p['kind']=='cushion' else min(min(sc.values())*.16,.018);bevel.segments=5
   ob.modifiers.new('Normais ponderadas','WEIGHTED_NORMAL')
  else:
   for poly in ob.data.polygons:poly.use_smooth=True
  c=p['color'];col=tuple(c[k]for k in ['r','g','b'])
  mat=bpy.data.materials.new(f"{item['name']}_material_{i}");mat.diffuse_color=(*col,1);mat.use_nodes=True
  bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*[v**2.2 for v in col],1);bs.inputs['Roughness'].default_value=.7
  ob.data.materials.append(mat)
 vertices=[];normals=[];indices=[];colors=[]
 deps=bpy.context.evaluated_depsgraph_get()
 for ob in list(bpy.context.scene.objects):
  if ob.type!='MESH':continue
  evaluated=ob.evaluated_get(deps);me=evaluated.to_mesh();me.calc_loop_triangles();offset=len(vertices)
  c=ob.data.materials[0].diffuse_color
  for v in me.vertices:
   p=ob.matrix_world@v.co;n=ob.matrix_world.to_3x3()@v.normal;n.normalize()
   vertices.append(dict(x=p.x,y=p.z,z=-p.y));normals.append(dict(x=n.x,y=n.z,z=-n.y));colors.append(dict(r=c[0],g=c[1],b=c[2],a=1))
  for t in me.loop_triangles:indices.extend([offset+t.vertices[0],offset+t.vertices[1],offset+t.vertices[2]])
  evaluated.to_mesh_clear()
 data=dict(vertices=vertices,normals=normals,triangles=indices,colors=colors)
 (res/(item['name']+'.json')).write_text(json.dumps(data,separators=(',',':')))
 bpy.ops.wm.save_as_mainfile(filepath=str(out/(item['name']+'.blend')))
 bpy.ops.export_scene.fbx(filepath=str(out/(item['name']+'.fbx')),use_selection=False,object_types={'MESH'},bake_anim=False,axis_forward='-Z',axis_up='Y')
 manifest.append(dict(name=item['name'],vertices=len(vertices),triangles=len(indices)//3,editable=f"{item['name']}.blend",exchange=f"{item['name']}.fbx"))
 print('FURNITURE_EXPORTED',item['name'],len(vertices),flush=True)
(res/'Catalog.json').write_text(json.dumps(cat,separators=(',',':')))
(out/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
print('ALL_FURNITURE_EXPORTED',flush=True)
