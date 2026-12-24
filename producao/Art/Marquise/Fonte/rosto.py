"""Modelagem facial da Marquise. Unidades locais do FBX em centímetros."""
import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector


def transicao(x, a, b):
    t = min(1., max(0., (x-a)/(b-a)))
    return t*t*(3-2*t)


def alinhar_contorno(obj, pontos):
    # O FBX separa os cantos das faces inclusive nas superfícies contínuas.
    # Ajusta a iluminação das costuras deslocadas, sem soldar vértices ou UVs.
    malha = obj.data
    grupos = {}
    for i, canto in enumerate(malha.loops):
        p = pontos[canto.vertex_index]
        if (p.z > 1.8 and 165.1 < p.y < 173 and
                (abs(p.x) > 2.1 or (p.y < 168.52 and p.z > 9.3))):
            grupos.setdefault(tuple(round(c, 4) for c in p), []).append(i)
    for _ in range(4):
        bpy.context.view_layer.update()
        aval = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
        atuais = [n.vector.copy() for n in aval.corner_normals]
        base = [n.vector.copy() for n in malha.corner_normals]
        for indices in grupos.values():
            if len(indices) < 2:
                continue
            media = sum((atuais[i] for i in indices), Vector()).normalized()
            for i in indices:
                base[i] = (base[i]+media-atuais[i]).normalized()
        malha.normals_split_custom_set(base)
        malha.update()
    bpy.context.view_layer.update()


# Pontos da boca na malha head2, agrupados pelas posições na forma de
# referência. O mesmo deslocamento em mm vale para cada cópia de uma costura.
# Cada linha contém |X| e Y locais em cm, seguidos de lateral, altura e avanço.
PERFIL_DA_BOCA = (
    (0.00,168.20, 0.00,  .00,-.25), (1.00,168.30,-.15,-.14,-.18),
    (0.00,167.76, 0.00, -.62,-1.75), (.99,167.88,-.42,-.49,-1.28),
    (2.17,167.55,-.25,-1.33,-.59), (3.36,167.44,-.37,-1.12,-.18),
    (0.00,167.14, 0.00,  .63,-1.40), (1.04,167.29,-.38,-.32,-.56),
    (0.00,166.94, 0.00,  .63,-.24), (1.10,166.98,-.28, .31, .13),
    (2.37,167.17,-.31,-.95, .21), (3.14,166.64,-.15,-.25, .05),
    (0.00,166.45, 0.00, 1.36,-1.31), (1.15,166.56, .03, .51,-.85),
    (2.02,166.33,-.18,  .21,-.13), (1.01,165.88, .16,1.44,-1.58),
    (0.00,165.83, 0.00, 1.45,-1.93), (0.00,165.42,0.00, .10, .18),
)


def perfil_labial(pontos, contorno, escala):
    for i, (x, y, z) in enumerate(pontos):
        if not (165.3 < y < 168.42 and abs(x) < 3.5 and z > 9.41):
            continue
        for a,h,dx,dy,dz in PERFIL_DA_BOCA:
            if abs(abs(x)-a)<.04 and abs(y-h)<.045:
                contorno.data[i].co += Vector((math.copysign(1,x)*dx,dy,dz))/escala
                break


def modelar(obj):
    # Preserva as chaves de forma existentes e os vértices das costuras UV.
    chaves = obj.data.shape_keys.key_blocks
    nomes = ('Marquise_Contorno', 'Marquise_Olhar', 'Marquise_Sorriso')
    if any(n in chaves for n in nomes):
        raise RuntimeError('Esta malha já recebeu a revisão facial.')
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    pontos = [v.co.copy() for v in obj.evaluated_get(deps).data.vertices]
    contorno, olhar, sorriso = [obj.shape_key_add(name=n, from_mix=False) for n in nomes]

    for i, (x,y,z) in enumerate(pontos):
        if y < 160 or y > 179.5 or z < .35:
            continue
        a = abs(x)
        s = 1 if x>0 else -1
        frente = transicao(z,.35,5.2)
        def g(cx,cy,rx,ry):
            return math.exp(-((a-cx)/rx)**2-((y-cy)/ry)**2)
        def deslocar(chave,dx,dy,dz):
            chave.data[i].co += frente*Vector((s*dx*transicao(a,.012,.32),dy,dz))

        # Arco malar suave, terço inferior mais estreito e mento arredondado.
        lateral = transicao(a,1.45,5.2)
        maxilar = lateral*g(5.5,166.65,5.45,3.18)
        maca = g(4.87,171.18,2.2,1.44)
        mento = g(0,164.02,2.55,1.43)
        bochecha = g(4.97,168.93,2.8,1.72)
        mandibula = transicao(y,160.75,164.25)*transicao(y,167.6,164.32)
        dx = -.71*maxilar-.15*bochecha-.20*g(2.2,164.61,1.45,1.75)
        dy = .214*maca+.116*bochecha-.19*mandibula*math.exp(-(a/3.6)**2)
        dz = .125*maca-.132*bochecha-.092*g(3.28,166.17,1.67,1.48)+.125*mento+.105*g(1.7,164.5,1.42,1.29)
        dz -= .24*g(1.36,162.36,3.42,1.48)
        # Afina a faixa malar entre a pálpebra e a base do nariz.
        # O limite superior acompanha a órbita sem alterar os vértices dos olhos.
        faixa = transicao(y,166.55,169.7)*transicao(y,172.98,171.1)
        lado = transicao(a,2.12,6.45)
        tempora = transicao(a,5.6,7.78)*transicao(y,174.68,171.36)
        dx -= (.655*lado*faixa+.46*tempora*(1-faixa)*transicao(y,167.1,169.58))
        dy -= .075*faixa*g(5.2,171.08,2.22,1.45)
        dz -= .252*faixa*g(4.92,170.59,2.23,1.97)*transicao(a,1.94,3.65)
        # Transição entre a testa, a raiz nasal e a ponta.
        asa = g(1.4,170.2,.97,.95)
        ponta = g(0,170.55,1.05,1.0)
        dorso = g(.8,172.6,1.02,1.85)
        dx-=.17*asa+.10*dorso
        dy+=.121*ponta+.063*asa+.072*g(.1,169.8,.92,.63)
        dz-=.161*ponta+.167*dorso+.127*asa
        # O contorno superior desce mais nos dois picos que no centro.
        # A linha de contato sobe um pouco, mantendo o sorriso fechado.
        dx+=.096*g(2.12,167.1,1.41,.94)
        labio = transicao(a,2.8,1.22)*transicao(z,9.4,10.24)
        dy+=.062*g(.91,167.79,1.03,.43)-.031*g(.2,166.19,1.48,.39)
        dz+=.135*g(.85,167.59,1.18,.47)+.122*g(.6,166.39,1.43,.48)
        dy+=labio*(.079*g(.16,166.99,1.99,.36)-.092*g(0,167.77,1.3,.47)
                   -.146*g(1.15,167.81,.83,.47))
        dz-=labio*(.164*g(.28,167.61,1.97,.71)+.051*g(.64,167.21,1.62,.41))
        # Transição curta entre o contorno do lábio superior e o inferior.
        dz+=labio*(.042*g(.24,167.57,1.54,.49)+.186*g(.27,166.97,2.21,.208))
        dx+=.055*g(1.42,166.38,.91,.52)*labio
        dy+=labio*(.079*g(1.25,165.87,1.12,.45)-.025*g(.28,167,1.86,.34))
        dz-=labio*(.059*g(.12,166.31,1.36,.54)+.056*g(.75,165.87,1.48,.38))
        deslocar(contorno,dx,dy,dz)

        # Reduz a abertura e recua as pálpebras sob o arco superciliar.
        orbita = math.exp(-((a-3.55)/2.66)**4-((y-173.85)/1.65)**4)
        supercilio = g(3.84,175.93,2.16,.92)
        dx = orbita*(.022-(a-3.57)*.067)
        dy = orbita*((a-3.5)*.018-(y-173.74)*.074-.01)
        dy += .074*supercilio+.022*g(5.32,174.31,1.31,1.15)
        dz = -.115*orbita-.155*supercilio-.11*g(1.78,175.6,1.7,1.1)
        deslocar(olhar,dx,dy,dz)

        # O canto da boca arrasta a bochecha, sem abrir a linha dos lábios.
        canto = g(2.93,167.03,1.76,1.16)
        dobra = g(3.98,168.45,1.58,1.47)
        dx = .203*canto+.078*dobra
        dy = .345*canto+.138*dobra+.085*maca+.088*g(3.8,173.03,1.67,.53)
        dz = -.082*canto+.106*dobra+.073*maca
        deslocar(sorriso,dx,dy,dz)

    perfil_labial(pontos, contorno, 1000*obj.matrix_world.to_scale().x)
    contorno.value = 1.
    olhar.value = 1.
    sorriso.value = .79
    obj.data.update()
    alinhar_contorno(obj, pontos)
    bpy.context.view_layer.update()


def revisar_arquivo():
    args=sys.argv[sys.argv.index('--')+1:]
    pasta=Path(args[0]).resolve()
    pasta.mkdir(exist_ok=True,parents=True)
    mapa=Path(args[1]).resolve()/'Marquise_Rosto.png'
    obj=next(o for o in bpy.context.scene.objects if 'head2' in o.name)
    modelar(obj)
    nos=obj.data.materials[1].node_tree.nodes
    cor=next(n for n in nos if n.type=='TEX_IMAGE' and 'BaseColor' in n.image.name)
    anterior=cor.image
    cor.image=bpy.data.images.load(str(mapa))
    cor.image.pack()
    if anterior.users==0:
        bpy.data.images.remove(anterior)
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.type in {'MESH','ARMATURE'}:
            o.select_set(True)
        if o.type=='ARMATURE':
            bpy.context.view_layer.objects.active=o
    bpy.context.view_layer.update()
    for imagem in bpy.data.images:
        if imagem.source=='FILE' and imagem.packed_file:
            imagem.filepath_raw='//Fonte/Mapas/'+imagem.name
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(pasta/'Marquise.blend'),compress=True,relative_remap=False)
    if 'glb' in args:
        bpy.ops.export_scene.gltf(filepath=str(pasta/'Marquise.glb'),export_format='GLB',
            use_selection=True,export_texcoords=True,export_normals=True,export_tangents=True,
            export_skins=True,export_morph=True,export_morph_normal=True,export_animations=False,
            export_all_influences=True,export_yup=True)


if __name__=='__main__':
    revisar_arquivo()
