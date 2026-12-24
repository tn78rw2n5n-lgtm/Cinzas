"""Confere o arquivo editável e uma nova importação do GLB em memória."""
import bpy
import json
import math
import struct
import sys
from pathlib import Path
from mathutils import Matrix
from bpy_extras.mesh_utils import mesh_linked_uv_islands

destino=Path(sys.argv[sys.argv.index('--')+1]).resolve()
caminho=destino/'Marquise.glb'
with caminho.open('rb') as arquivo:
    magic,versao,tamanho,n,tipo=struct.unpack('<4sIIII',arquivo.read(20))
    assert magic==b'glTF' and versao==2 and tamanho==caminho.stat().st_size
    gltf=json.loads(arquivo.read(n))
    assert all('bufferView' in tex and 'uri' not in tex for tex in gltf['images'])
    assert len(gltf['skins'])==1 and len(gltf['skins'][0]['joints'])==54
    assert 'cameras' not in gltf and 'KHR_lights_punctual' not in gltf.get('extensionsUsed',[])
    assert any(m.get('alphaMode')=='MASK' and m.get('doubleSided') for m in gltf['materials'])
    assert all('TANGENT' in p['attributes'] for m in gltf['meshes'] for p in m['primitives'])
    assert all(p.get('mode',4)==4 for m in gltf['meshes'] for p in m['primitives'])
    assert sum(gltf['accessors'][p['indices']]['count'] for m in gltf['meshes']
               for p in m['primitives'])==3998*3

def pontos(objeto):
    aval=objeto.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [aval.matrix_world@v.co for v in aval.data.vertices]

def conferir_mechas(rig,malhas):
    from mathutils.bvhtree import BVHTree
    def girar(nome,eixo,graus):
        b=rig.pose.bones[nome]
        mundo=rig.matrix_world@b.matrix
        p=Matrix.Translation(mundo.translation)
        b.matrix=rig.matrix_world.inverted()@p@Matrix.Rotation(math.radians(graus),4,eixo)@p.inverted()@mundo
        bpy.context.view_layer.update()
    def arvore(nome):
        m=next(o for o in malhas if nome in o.name)
        return BVHTree.FromPolygons(pontos(m),[p.vertices[:] for p in m.data.polygons])
    resultados={}
    for grau in (0,5,-10,20,-23):
        if grau:
            for lado,sinal in [('Left',1),('Right',-1)]:
                girar(lado+'Arm','Y',55*sinal)
                girar(lado+'ForeArm','X',-8)
            girar('Head','Z',grau)
        mecha=arvore('Cabelo')
        resultados[str(grau)]=dict(blusa=len(mecha.overlap(arvore('tshirt'))),
                                    rosto=len(mecha.overlap(arvore('head2'))))
        for b in rig.pose.bones:
            b.matrix_basis=Matrix.Identity(4)
        bpy.context.view_layer.update()
    print('Teste de mechas',resultados)
    return resultados

def analisar():
    bpy.context.view_layer.update()
    cena=bpy.context.scene
    rig=next(o for o in cena.objects if o.type=='ARMATURE')
    malhas=sorted([o for o in cena.objects if o.type=='MESH'],key=lambda o:o.name)
    assert len(malhas)==6 and len(rig.data.bones)==54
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
    assert total==3998
    print('Medidas',min(alturas),max(alturas),total)
    assert abs(max(alturas)-1.58)<1e-5 and abs(min(alturas))<1e-5
    # Teste sem salvar a pose. A mão deve acompanhar o antebraço.
    bracos=next(m for m in malhas if 'arms2' in m.name)
    indice=bracos.vertex_groups['LeftHand'].index
    mao=[v.index for v in bracos.data.vertices if any(g.group==indice and g.weight>.75 for g in v.groups)]
    cruzamentos=conferir_mechas(rig,malhas)
    antes=pontos(bracos)
    osso=rig.pose.bones['LeftForeArm']
    pos=rig.matrix_world@osso.matrix
    p=Matrix.Translation(pos.translation)
    osso.matrix=rig.matrix_world.inverted()@p@Matrix.Rotation(math.radians(30),4,'Z')@p.inverted()@pos
    bpy.context.view_layer.update()
    depois=pontos(bracos)
    mov=max((antes[i]-depois[i]).length for i in mao)
    assert mov>.05
    return dict(altura_m=round(max(alturas)-min(alturas),6),triangulos=total,ossos=len(rig.data.bones),
                mapas_incorporados=sum(1 for i in bpy.data.images if i.packed_file),
                deslocamento_mao_m_teste=round(mov,4),
                cruzamentos_cabelo_por_angulo=cruzamentos,malhas=resumo),chaves

bpy.ops.wm.open_mainfile(filepath=str(destino/'Marquise.blend'))
blend,a=analisar()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(caminho),disable_bone_shape=True)
glb,b=analisar()
assert a==b
face=next(v for nome,v in b.items() if 'head2' in nome)
controles={n:face[n] for n in ('Marquise_Contorno','Marquise_Olhar','Marquise_Sorriso')}
assert all(0 <= v <= 1 for v in controles.values())
assert blend['mapas_incorporados']==glb['mapas_incorporados']==len(gltf['images'])==16
resultado=dict(blend=blend,glb=glb,controles_rosto=controles,controles_preservados=sum(len(v) for v in b.values()))
(destino/'Conferencia.json').write_text(json.dumps(resultado,indent=2)+'\n',encoding='utf-8')
print('Conferência concluída')
