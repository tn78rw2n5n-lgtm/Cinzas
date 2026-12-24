"""Mantém a cena 3D no Layout e acrescenta a montagem de referência."""
import bpy
from pathlib import Path
import sys
p=Path(bpy.data.filepath).parent
c=bpy.context.scene
for m in bpy.data.materials:
    if not m.use_nodes:continue
    tree=m.node_tree
    bs=next((k for k in tree.nodes if k.type=='BSDF_PRINCIPLED'),None)
    if bs:
        socket=bs.inputs['Base Color']
        if socket.is_linked:
            node=socket.links[0].from_node
            if node.type=='TEX_IMAGE':tree.nodes.active=node
for s in c.timeline_markers:
    if s.name.startswith('Plantão • Já há'):s.frame=204
c.frame_set(353)
c.sync_mode='AUDIO_SYNC'
seq=c.sequence_editor_create()
amb=seq.strips.new_sound('Aracaju • ambientes CC0',sys.argv[-1],1,1)
amb.sound.pack()
c.render.use_sequencer=False
c.use_audio_scrub=False
ref=bpy.data.scenes.new('Filme • referência')
ref.render.resolution_x=1280;ref.render.resolution_y=720
ref.render.resolution_percentage=100;ref.render.fps=24
ref.frame_start=1;ref.frame_end=2376
ref.sync_mode='AUDIO_SYNC'
ed=ref.sequence_editor_create()
filme=ed.strips.new_movie('Imagem e legendas','//Prologo.mp4',2,1)
faixa=ed.strips.new_sound('Ambiente','//Prologo.mp4',1,1)
ref.view_settings.view_transform='Standard'
ref.render.use_sequencer=True
ref.use_fake_user=True
bpy.data.texts.new('LEIA-ME').write('Uma noite qualquer • 12 qps\nA cena abre no jantar. Use Shift + seta para a esquerda para voltar ao início. Espaço reproduz.\nOs movimentos e as câmeras estão na cena 3D. O vídeo final está em Prologo.mp4. A cena Filme • referência usa esse MP4 no Sequenciador.\n')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(p/'Uma-noite-qualquer.blend'),compress=False)
print('DESFECHO',c.camera.name,amb.frame_final_duration,filme.frame_final_duration,faixa.frame_final_duration)
