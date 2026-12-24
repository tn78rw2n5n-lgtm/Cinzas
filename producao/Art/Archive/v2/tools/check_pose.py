"""Preview the in-game sitting pose on the exported Blender geometry."""
import sys,bpy,math
from pathlib import Path
from mathutils import Matrix,Vector
out=Path(sys.argv[sys.argv.index('--')+1]).resolve()/'Art/Characters'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
for i,(name,yaw) in enumerate([('Marley',-50),('Amaric',-21),('Marquise',30),('Josias',78)]):
    with bpy.data.libraries.load(str(out/(name+'.blend')),link=False) as (a,b):b.objects=a.objects
    for ob in b.objects:
        bpy.context.collection.objects.link(ob)
        if ob.type=='MESH':rig=ob.parent
    bones=rig.pose.bones
    def high(n):return bones[n].bone.head_local.z
    hip=.51+high('Pelvis')*.105
    flex=math.degrees(math.acos(min(.48,(hip-high('Shin.L'))/(high('Thigh.L')-high('Shin.L')))))
    for bone in bones:
        n=bone.name.split('.')[0]
        angle={'Thigh':-flex,'Shin':flex,'UpperArm':-[32,32,35,38][i],'Forearm':-[55,56,60.5,61.5][i],'Spine':6 if i==3 else 0,'Head':-4 if i==3 else 0}.get(n,0)
        R=bone.bone.matrix_local.to_3x3()
        rot=Matrix.Rotation(math.radians(angle),3,'X')
        if n=='Hand':
            sign=1 if bone.name.endswith('.R') else -1
            rot=Matrix.Rotation(math.radians(-66*sign),3,'Z') @ Matrix.Rotation(math.radians(9*sign),3,'Y')
        bone.rotation_quaternion=(R.inverted() @ rot @ R).to_quaternion()
    rig.location=((i-1.5)*.96,0,hip-high('Pelvis'));rig.rotation_euler.z=math.radians(yaw)
    rig.location+=Matrix.Rotation(math.radians(yaw),3,'Z') @ Vector((0,-[.125,.125,.128,.076][i],0))
    bpy.ops.mesh.primitive_cube_add(size=1,location=((i-1.5)*.96,0,.46))
    seat=bpy.context.object;seat.scale=(.62,.62,.10);seat.rotation_euler.z=rig.rotation_euler.z
    mat=bpy.data.materials.new('Seat');mat.diffuse_color=(.09,.065,.04,1);seat.data.materials.append(mat)
bpy.ops.mesh.primitive_plane_add(size=200);plane=bpy.context.object
mat=bpy.data.materials.new('Fundo');mat.use_nodes=True
mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.064,.074,.084,1);plane.data.materials.append(mat)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=5;scene.cycles.use_denoising=True
for pos,power,size,c in [((-3,-3,4),400,3,(1,.86,.73)),((3,-3,2),145,4,(.63,.77,1)),((0,2,3),380,3,(1,.89,.78))]:
    bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.color=c;l.data.shape='DISK';l.data.size=size
    l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-7,2.5));cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,.74))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=4.45;scene.camera=cam
scene.render.resolution_x=1584;scene.render.resolution_y=710;scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(out/'Sentados.png');scene.view_settings.view_transform='AgX'
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        view=area.spaces.active;view.shading.type='MATERIAL';view.overlay.show_overlays=False
        view.region_3d.view_perspective='CAMERA';view.region_3d.view_camera_zoom=7

bpy.ops.render.render(write_still=True)
