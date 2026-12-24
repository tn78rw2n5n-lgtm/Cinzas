"""Blender 4.5. Build the family from parametric surfaces and a custom albedo atlas."""
import sys,base64,struct,json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from wardrobe import *
from groom import make_mask

ROOT=Path(sys.argv[sys.argv.index('--')+1]).resolve()
OUT=ROOT/'Art/Characters'
RES=ROOT/'UnityPrototype/Assets/Resources/Characters'
OUT.mkdir(parents=True,exist_ok=True);RES.mkdir(parents=True,exist_ok=True)
names=['Pelvis','Spine','Head']
parents=[-1,0,1]
for label,base in [(('UpperArm','Forearm','Hand'),1),(('Thigh','Shin','Foot'),0)]:
    for side in ['L','R']:
        k=len(names);names.extend(n+'.'+side for n in label);parents.extend([base,k,k+1])
for side,hand_id in [('L',5),('R',8)]:
    for finger in ['Thumb','Index','Middle','Ring','Little']:
        parents.extend([hand_id,len(names)]);names.extend([finger+'.'+side,finger+'Tip.'+side])

def material(name,mask=None,atlas=None,fiber=None):
    mat=bpy.data.materials.new(name);mat.use_nodes=True
    nodes=mat.node_tree.nodes;link=mat.node_tree.links.new
    shader=nodes.get('Principled BSDF');shader.inputs['Roughness'].default_value=.67 if mask else .74
    shader.inputs['Specular IOR Level'].default_value=.18 if mask else .26
    paint=nodes.new('ShaderNodeVertexColor');paint.layer_name='Color';paint.location=(-640,160)
    color=paint.outputs['Color']
    if mask:
        image=nodes.new('ShaderNodeTexImage');image.image=mask;image.location=(-640,-60)
        multiply=nodes.new('ShaderNodeMixRGB');multiply.blend_type='MULTIPLY';multiply.inputs[0].default_value=1
        multiply.location=(-300,170);link(color,multiply.inputs[1]);link(image.outputs[0],multiply.inputs[2])
        link(image.outputs['Alpha'],shader.inputs['Alpha'])
        color=multiply.outputs[0]
    if atlas:
        texture=nodes.new('ShaderNodeTexImage');texture.image=atlas;texture.location=(-640,-160)
        mix=nodes.new('ShaderNodeMixRGB');mix.location=(-290,140)
        link(paint.outputs['Alpha'],mix.inputs[0]);link(color,mix.inputs[1]);link(texture.outputs[0],mix.inputs[2])
        color=mix.outputs[0]
    if fiber:
        img=nodes.new('ShaderNodeTexImage');img.image=fibers;img.location=(-900,-180)
        contrast=nodes.new('ShaderNodeVectorMath');contrast.operation='MULTIPLY_ADD'
        contrast.inputs[1].default_value=(fiber[0],)*3;contrast.inputs[2].default_value=(fiber[1],)*3
        contrast.location=(-525,-95);link(img.outputs[0],contrast.inputs[0])
        mix=nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1
        mix.location=(-294,145);link(color,mix.inputs[1]);link(contrast.outputs[0],mix.inputs[2]);color=mix.outputs[0]
    link(color,shader.inputs['Base Color'])
    return mat

def pack(fmt,rows):
    f=struct.Struct('<'+fmt)
    return base64.b64encode(b''.join(f.pack(*row) for row in rows)).decode()

def runtime(name,m,me,joints):
    me.calc_loop_triangles()
    triangles=[(a,c,b) for a,b,c in (t.vertices for t in me.loop_triangles)]
    ids=[];weights=[]
    for row in m.weights:
        q=[round(t*255) for _,t in row];q[q.index(max(q))]+=255-sum(q)
        weights.append(q+[0]*(4-len(q)));ids.append([i for i,t in row]+[0]*(4-len(row)))
    points=[tuple(v*.001 for v in pt) for pt in m.p]
    data=dict(names=names,parents=parents,joints=[dict(x=x*.001,y=y*.001,z=z*.001) for x,y,z in joints],
              verts=len(points),tris=len(triangles),pos=pack('fff',points),
              nor=pack('bbb',((round(v.normal.x*127),round(v.normal.z*127),round(-v.normal.y*127)) for v in me.vertices)),
              idx=pack('III',triangles),ossos=pack('BBBB',ids),pesos=pack('BBBB',weights),
              uv=pack('HH',((round(u*65535),round((1-v)*65535)) for u,v in (m.card_uv.get(i,m.face_uv.get(i,m.detail_uv.get(i,m.garment.get(i,(0,0))))) for i in range(len(points))))),
              colors=pack('BBBB',[tuple(round(sat(v)*255) for v in c)+(0 if i in m.card_uv else 64 if i in m.detail_uv else 96 if i in m.garment else 255-round(127*m.coverage.get(i,0)),) for i,c in enumerate(m.colors)]),
              parts=m.parts)
    (RES/(name+'.json')).write_text(json.dumps(data,separators=(',',':')))
    return len(triangles)

def make(name,profile,shape,mask):
    for obj in list(bpy.context.scene.objects):bpy.data.objects.remove(obj,do_unlink=True)
    m,joints=build(name,profile,shape)
    me=bpy.data.meshes.new(name);me.from_pydata([xyz(p) for p in m.p],[],m.faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
    uv=me.uv_layers.new(name='Albedo')
    for loop in me.loops:uv.data[loop.index].uv=m.card_uv.get(loop.vertex_index,m.face_uv.get(loop.vertex_index,m.detail_uv.get(loop.vertex_index,m.garment.get(loop.vertex_index,(0,0)))))
    attr=me.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
    for i,c in enumerate(m.colors):attr.data[i].color_srgb=(*c,m.coverage.get(i,1))
    me.materials.append(material(name+' | Skin and clothing'));me.materials.append(material(name+' | Hair',mask))
    me.materials.append(material(name+' | Portrait',atlas=atlas))
    me.materials.append(material(name+' | Fabric',fiber=(4.1,.25)))
    me.materials.append(material(name+' | Hair base',fiber=(36,.37)))
    me.materials.append(material(name+' | Garment',atlas=shirts))
    for poly in me.polygons:
        i=poly.vertices[0]
        poly.use_smooth=True
        poly.material_index=5 if i in m.garment else (4 if m.detail_uv[i][1]>.5 else 3) if i in m.detail_uv else 2 if i in m.face_uv else int(i in m.card_uv)
    arm=bpy.data.armatures.new(name+' Skeleton');rig=bpy.data.objects.new(arm.name,arm)
    bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for i,n in enumerate(names):
        b=arm.edit_bones.new(n);b.head=xyz(joints[i])
        if i in (5,8):b.tail=xyz(joints[19 if i==5 else 29])
        elif i in (11,14):b.tail=V(b.head)+V((0,-.13,-.04))
        elif i==2:b.tail=V(b.head)+V((0,0,.2))
        elif i+1<len(names) and parents[i+1]==i:b.tail=xyz(joints[i+1])
        else:b.tail=V(b.head)+.65*(V(b.head)-V(xyz(joints[parents[i]])))
        if parents[i]>=0:b.parent=arm.edit_bones[names[parents[i]]]
    bpy.ops.object.mode_set(mode='OBJECT');arm.display_type='STICK'
    for n in names:ob.vertex_groups.new(name=n)
    for i,row in enumerate(m.weights):
        for k,w in row:ob.vertex_groups[k].add([i],w,'REPLACE')
    ob.parent=rig;ob.modifiers.new('Skeleton','ARMATURE').object=rig
    count=runtime(name,m,me,joints)
    bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=ob
    bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'.fbx')),use_selection=True,add_leaf_bones=False,bake_anim=False,use_mesh_modifiers=False,path_mode='COPY',embed_textures=True)
    bpy.ops.object.select_all(action='DESELECT');rig.hide_set(True)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active;space.shading.type='MATERIAL';space.overlay.show_overlays=False
            space.region_3d.view_distance=2.9;space.region_3d.view_location=(0,0,.96)
            space.region_3d.view_rotation=V((0,1,-.08)).to_track_quat('-Z','Y')
    assert len(bpy.context.scene.objects)==2 and ob.parent==rig
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')),compress=True)
    print('EXPORTED',name,len(m.p),count,flush=True)
    return dict(name=name,height=profile['height']*.001,vertices=len(m.p),triangles=count,bones=len(names),source='Cinzas / procedural v4',editable=f'Art/Characters/{name}.blend',exchange=f'Art/Characters/{name}.fbx',runtime=f'Assets/Resources/Characters/{name}.json')

bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete()
mask=make_mask(RES/'Fios.png')
(OUT/'Fios.png').write_bytes((RES/'Fios.png').read_bytes())
texture_path=ROOT/'Art/Textures/Family.png'
(RES/'Family.png').write_bytes(texture_path.read_bytes())
atlas=bpy.data.images.load(str(texture_path));atlas.pack()
fiber_path=ROOT/'Art/Textures/Fibers.png'
(RES/'Fibers.png').write_bytes(fiber_path.read_bytes())
fibers=bpy.data.images.load(str(fiber_path));fibers.pack()
shirt_path=ROOT/'Art/Textures/Shirts.png'
(RES/'Shirts.png').write_bytes(shirt_path.read_bytes())
shirts=bpy.data.images.load(str(shirt_path));shirts.pack()
shape=hand_shape()
manifest=[make(n,p,shape,mask) for n,p in CAST.items()]
(OUT/'catalog.json').write_text(json.dumps(manifest,indent=2))
