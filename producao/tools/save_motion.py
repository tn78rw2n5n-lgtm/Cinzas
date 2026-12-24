"""Convert the actual Unity animation samples into reusable native Blender actions."""
from pathlib import Path
from mathutils import Quaternion,Vector
import bpy,sys,re,math
root=Path(sys.argv[sys.argv.index('--')+1]).resolve()
base=root/'Art/Characters';out=root/'Art/Animations';out.mkdir(exist_ok=True)
def parse(text,section,end):
    source=text.split('  m_'+section+'Curves:')[1].split('  m_'+end+'Curves:')[0]
    for curve in source.split('  - curve:')[1:]:
        name=curve.split('    path: ')[1].splitlines()[0].split('/')[-1]
        values=re.findall(r'value: \{([^}]+)\}',curve)
        yield name,[tuple(float(p.split(': ')[1]) for p in v.split(', ')) for v in values]

for name in ['Marley','Amaric','Marquise','Josias']:
    bpy.ops.wm.open_mainfile(filepath=str(base/(name+'.blend')))
    rig=next(ob for ob in bpy.context.scene.objects if ob.type=='ARMATURE')
    rig.hide_set(False);bpy.context.view_layer.objects.active=rig;rig.select_set(True)
    rig.animation_data_create();bones=rig.pose.bones;scene=bpy.context.scene
    scene.render.fps=30
    for clip in sorted((root/'UnityPrototype/Assets/Animations').glob(name+'_*.anim')):
        text=clip.read_text()
        rotations=dict(parse(text,'Rotation','CompressedRotation'))
        pos=dict(parse(text,'Position','Scale'))['Pelvis']
        assert len(rotations)==35 and all(len(v)==len(pos) for v in rotations.values())
        act=bpy.data.actions.new(clip.stem);act.use_fake_user=True
        rig.animation_data.action=act
        for i,(x,y,z) in enumerate(pos):
            pelvis=bones['Pelvis']
            R=pelvis.bone.matrix_local.to_3x3()
            pelvis.location=R.inverted()@(Vector((x,z,y))-pelvis.bone.head_local)
            pelvis.keyframe_insert('location',frame=i+1,group='Pelvis')
            for key,values in rotations.items():
                qx,qy,qz,qw=values[i]
                rot=Quaternion((qw,-qx,-qz,-qy)).to_matrix()
                bone=bones[key];R=bone.bone.matrix_local.to_3x3()
                q=(R.inverted()@rot@R).to_quaternion()
                if i and bone.rotation_quaternion.dot(q)<0:q.negate()
                bone.rotation_quaternion=q
                bone.keyframe_insert('rotation_quaternion',frame=i+1,group=key)
        print('ACTION',clip.stem,len(pos),flush=True)
    assert len(bpy.data.actions)==6
    rig.animation_data.action=bpy.data.actions[name+'_Caminhar']
    scene.frame_end=int(rig.animation_data.action.frame_range[1])-1;scene.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')),compress=True)
