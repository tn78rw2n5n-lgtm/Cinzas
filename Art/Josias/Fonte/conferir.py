"""Confere o arquivo editável e uma nova importação do GLB em memória."""
import bpy
import json
import math
import struct
import sys
from pathlib import Path
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
from bpy_extras.mesh_utils import mesh_linked_uv_islands

destino=Path(sys.argv[sys.argv.index('--')+1]).resolve()
caminho=destino/'Josias.glb'
with caminho.open('rb') as arquivo:
    magic,versao,tamanho,n,tipo=struct.unpack('<4sIIII',arquivo.read(20))
    assert magic==b'glTF' and versao==2 and tamanho==caminho.stat().st_size
    gltf=json.loads(arquivo.read(n))
    assert all('bufferView' in tex and 'uri' not in tex for tex in gltf['images'])
    assert any(m.get('alphaMode')=='MASK' and m.get('doubleSided') and m['name']=='Josias_Cabelo'
               for m in gltf['materials'])
    assert len(gltf['skins'])==1 and len(gltf['skins'][0]['joints'])==54
    assert 'cameras' not in gltf and 'KHR_lights_punctual' not in gltf.get('extensionsUsed',[])
    assert all('TANGENT' in p['attributes'] for m in gltf['meshes'] for p in m['primitives'])
    assert all(p.get('mode',4)==4 for m in gltf['meshes'] for p in m['primitives'])
    assert sum(gltf['accessors'][p['indices']]['count'] for m in gltf['meshes']
               for p in m['primitives'])==3992*3

def pontos(objeto):
    aval=objeto.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [aval.matrix_world@v.co for v in aval.data.vertices]

def analisar():
    bpy.context.view_layer.update()
    cena=bpy.context.scene
    rig=next(o for o in cena.objects if o.type=='ARMATURE')
    malhas=sorted([o for o in cena.objects if o.type=='MESH'],key=lambda o:o.name)
    assert len(malhas)==7 and len(rig.data.bones)==54
    assert all(i.packed_file for i in bpy.data.images if i.source=='FILE')
    alturas=[]
    resumo={}
    chaves={}
    for obj in malhas:
        m=obj.data
        assert any(mod.type=='ARMATURE' and mod.object==rig for mod in obj.modifiers)
        assert all(g.name in rig.data.bones for g in obj.vertex_groups)
        assert all(abs(sum(g.weight for g in v.groups)-1)<.002 for v in m.vertices)
        assert len(m.uv_layers)==2
        assert all(math.isfinite(x) for uv in m.uv_layers for l in uv.data for x in l.uv)
        ilhas=mesh_linked_uv_islands(m)
        assert sum(len(i) for i in ilhas)==len(m.polygons)
        alturas.extend(v.z for v in pontos(obj))
        m.calc_loop_triangles()
        ks=m.shape_keys.key_blocks if m.shape_keys else []
        chaves[obj.name]={k.name:round(k.value,5) for k in list(ks)[1:]}
        resumo[obj.name]=dict(triangulos=len(m.loop_triangles),vertices=len(m.vertices),
                              ilhas_uv=len(ilhas),controles=max(0,len(ks)-1))
    total=sum(o['triangulos'] for o in resumo.values())
    assert total==3992
    print('Medidas',min(alturas),max(alturas),total)
    assert abs(max(alturas)-1.70)<1e-5 and abs(min(alturas))<1e-5
    # Teste sem salvar a pose. A mão deve acompanhar o antebraço.
    bracos=next(m for m in malhas if 'arms2' in m.name)
    indice=bracos.vertex_groups['LeftHand'].index
    mao=[v.index for v in bracos.data.vertices if any(g.group==indice and g.weight>.75 for g in v.groups)]
    antes=pontos(bracos)
    osso=rig.pose.bones['LeftForeArm']
    pos=rig.matrix_world@osso.matrix
    p=Matrix.Translation(pos.translation)
    osso.matrix=rig.matrix_world.inverted()@p@Matrix.Rotation(math.radians(30),4,'Z')@p.inverted()@pos
    bpy.context.view_layer.update()
    depois=pontos(bracos)
    mov=max((antes[i]-depois[i]).length for i in mao)
    assert mov>.05
    # Os centros estão no meio da célula reservada aos botões no atlas.
    gola=next(m for m in malhas if 'Gola_Botoes' in m.name)
    camisa=next(m for m in malhas if 'tshirt' in m.name)
    cabelo=next(m for m in malhas if 'Grisalho' in m.name)
    uv=gola.data.uv_layers[0].data
    centros={l.vertex_index for l in gola.data.loops if abs(uv[l.index].uv.x-.5)<.001
             and abs(uv[l.index].uv.y-.167)<.001}
    posicoes=pontos(gola)
    assert len({tuple(round(c,5) for c in posicoes[i]) for i in centros})==9
    def distancia_botoes():
        coords=pontos(gola)
        corpo=BVHTree.FromPolygons(pontos(camisa),[p.vertices[:] for p in camisa.data.polygons])
        return max(corpo.find_nearest(coords[i])[3] for i in centros)
    distancia=distancia_botoes()
    coluna=rig.pose.bones['Spine1']
    pos=rig.matrix_world@coluna.matrix
    p=Matrix.Translation(pos.translation)
    coluna.matrix=rig.matrix_world.inverted()@p@Matrix.Rotation(math.radians(15),4,'X')@p.inverted()@pos
    bpy.context.view_layer.update()
    distancia_pose=distancia_botoes()
    print('Distância máxima dos centros dos botões em mm',distancia*1000,distancia_pose*1000)
    assert max(distancia,distancia_pose)<.005
    # Conferir se o cabelo segue o osso da cabeça durante a rotação.
    cabeca=rig.pose.bones['Head']
    pos=rig.matrix_world@cabeca.matrix
    p=Matrix.Translation(pos.translation)
    giro=p@Matrix.Rotation(math.radians(-27),4,'Z')@p.inverted()
    origem=pontos(cabelo)
    cabeca.matrix=rig.matrix_world.inverted()@giro@pos
    bpy.context.view_layer.update()
    erro=max((giro@a-b).length for a,b in zip(origem,pontos(cabelo)))
    assert erro<.0001
    return dict(altura_m=round(max(alturas)-min(alturas),6),triangulos=total,ossos=len(rig.data.bones),
                mapas_incorporados=sum(1 for i in bpy.data.images if i.packed_file),
                deslocamento_mao_m_teste=round(mov,4),
                distancia_maxima_botoes_mm=round(1000*distancia,3),
                distancia_maxima_botoes_coluna_15_graus_mm=round(1000*distancia_pose,3),
                erro_cabelo_cabeca_27_graus_mm=round(1000*erro,4),
                malhas=resumo),chaves

bpy.ops.wm.open_mainfile(filepath=str(destino/'Josias.blend'))
blend,a=analisar()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(caminho),disable_bone_shape=True)
glb,b=analisar()
assert a==b
assert blend['mapas_incorporados']==glb['mapas_incorporados']==len(gltf['images'])==17
resultado=dict(blend=blend,glb=glb,controles_preservados=sum(len(v) for v in b.values()))
(destino/'Conferencia.json').write_text(json.dumps(resultado,indent=2)+'\n',encoding='utf-8')
print('Conferência concluída')
