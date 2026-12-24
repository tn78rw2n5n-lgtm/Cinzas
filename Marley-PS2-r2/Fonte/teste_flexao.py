"""Sweep both elbows in Blender. No corrective modifiers, no engine required."""
from pathlib import Path
import bpy, math, json
from mathutils import Vector as V, Quaternion
from mathutils.bvhtree import BVHTree
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root/'Marley.blend'))
scene=bpy.context.scene;body=bpy.data.objects['Marley'];arm=body.parent
pose=arm.pose.bones
sides=('D','E')
def flex(side,deg):
    b=pose['Antebraço.'+side]
    b.rotation_quaternion=Quaternion(b.bone.matrix_local.to_3x3().inverted()@V((-1,0,0)),math.radians(deg))
def profile(side):
    b=pose['Antebraço.'+side];v=b.tail-b.head
    return round(math.degrees(math.atan2(-v.y,-v.z)),2)
# Restrict the collision query to the elbow band. Garments, watch and
# finger components have intentional overlap outside that band.
band={}
for side in sides:
    gid=body.vertex_groups['Antebraço.'+side].index
    ids={v.index for v in body.data.vertices if 1.028<v.co.z<1.295 and any(w.group==gid for w in v.groups)}
    band[side]=[list(t.vertices) for t in body.data.loop_triangles if any(i in ids for i in t.vertices)]
    assert len(band[side])>100
def crossings(pts,faces):
    bvh=BVHTree.FromPolygons(pts,faces,all_triangles=True)
    return sum(i<j and not set(faces[i]).intersection(faces[j]) for i,j in bvh.overlap(bvh))
results=[]
for a in range(0,96,5):
    for s in sides:flex(s,a)
    bpy.context.view_layer.update()
    mesh=body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    pts=[v.co.copy() for v in mesh.vertices]
    assert all(math.isfinite(k) for p in pts for k in p)
    c=[crossings(pts,band[side]) for side in sides]
    angles=[profile(s) for s in sides]
    results.append(dict(extra=a,perfil=angles,cruzamentos=c))
    print('FLEX',a,angles,c)
    assert abs(angles[0]-angles[1])<.1
(root/'Flexao.json').write_text(json.dumps(results,indent=1))
if any(any(row['cruzamentos']) for row in results):raise ValueError('Cruzamento na dobra')
for key,degrees in [(1,0),(11,15),(26,47),(46,78),(56,78),(71,47),(86,15),(96,0)]:
    for side in sides:
        flex(side,degrees)
        bone=pose['Antebraço.'+side]
        bone.keyframe_insert(data_path='rotation_quaternion',frame=key,group=bone.name)
scene.frame_start=1;scene.frame_end=96;scene.render.fps=24
scene.frame_set(46)
arm.animation_data.action.name='Teste de flexão'
camera=scene.camera
camera.location=(-5.6,-2.65,1.81)
camera.rotation_euler=(V((-.16,-.155,1.188))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.ortho_scale=1.23
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active;space.shading.type='MATERIAL';space.overlay.show_overlays=False
        space.region_3d.view_perspective='CAMERA';space.region_3d.view_camera_zoom=10
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Teste-de-flexao.blend'),compress=True)
scene.render.filepath=str(root/'Previa/Flexao.png')
scene.cycles.samples=5;bpy.ops.render.render(write_still=True)
