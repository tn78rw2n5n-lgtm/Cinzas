"""Render every other frame of the four-second joint test at 12 fps."""
import bpy,sys,subprocess,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root/'Teste-de-flexao.blend'))
sc=bpy.context.scene
sc.render.resolution_x=480;sc.render.resolution_y=360
sc.cycles.samples=2;sc.render.use_persistent_data=True
sc.render.image_settings.file_format='PNG'
with tempfile.TemporaryDirectory(prefix='marley-flexao-') as temp:
    for idx,frame in enumerate(range(1,97,2)):
        sc.frame_set(frame);sc.render.filepath=str(Path(temp)/f'{idx:03d}.png')
        bpy.ops.render.render(write_still=True)
    subprocess.run(['ffmpeg','-v','error','-y','-framerate','12','-i',str(Path(temp)/'%03d.png'),
        '-filter_complex','split[a][b];[a]palettegen[pal];[b][pal]paletteuse=dither=bayer:bayer_scale=4',
        '-loop','0',str(root/'Previa/Flexao.gif')],check=True)
