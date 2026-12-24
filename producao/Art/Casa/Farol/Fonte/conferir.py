"""Validar o GLB em cena limpa."""
from pathlib import Path
import bpy,json,struct,sys,math
pasta=Path(sys.argv[sys.argv.index('--')+1]).resolve()
caminho=pasta/'Farol.glb'
with caminho.open('rb') as f:
    magic,v,n,lj,t=struct.unpack('<4sIIII',f.read(20))
    assert magic==b'glTF' and v==2 and n==caminho.stat().st_size
    gltf=json.loads(f.read(lj))
    assert not gltf.get('cameras') and not gltf.get('animations')
    assert 'KHR_lights_punctual' not in gltf.get('extensionsUsed',[])
    assert all('bufferView' in i and 'uri' not in i for i in gltf['images'])
    assert all('TEXCOORD_0' in a['attributes'] for m in gltf['meshes'] for a in m['primitives'])
def medir(objs):
    bpy.context.view_layer.update()
    assert len(objs)==8
    total=0
    pts=[]
    for o in objs:
        assert o.type=='MESH'
        m=o.data
        m.calc_loop_triangles()
        assert all(t.area>1.e-13 for t in m.loop_triangles)
        total+=len(m.loop_triangles)
        assert len(m.uv_layers) and all(math.isfinite(x) for l in m.uv_layers[0].data for x in l.uv)
        pts.extend(o.matrix_world@v.co for v in m.vertices)
    lo=[min(p[i] for p in pts) for i in range(3)]
    hi=[max(p[i] for p in pts) for i in range(3)]
    assert abs(lo[2])<1e-6 and abs(hi[2]-.355)<1e-6 and total==3842
    return dict(malhas=len(objs),triangulos=total,altura_cm=round(100*hi[2],3),largura_cm=round(100*(hi[0]-lo[0]),3))
bpy.ops.wm.open_mainfile(filepath=str(pasta/'Farol.blend'))
blend=medir(list(bpy.data.collections['Farol · Miniatura'].objects))
assert all(i.packed_file for i in bpy.data.images if i.source=='FILE')
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(caminho))
glb=medir(list(bpy.context.scene.objects))
assert blend==glb
res=dict(blend=blend,glb=glb,texturas_embutidas=len(gltf['images']))
(pasta/'Conferencia.json').write_text(json.dumps(res,indent=2)+'\n')
print('INFOCASA',res)

