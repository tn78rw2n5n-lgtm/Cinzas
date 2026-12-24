"""Read the original rigs and render separate Blender material studies in Art/EstudoPele."""
import bpy, json, math, sys
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root/'Art/EstudoPele'
names=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
def detail(mat,im,dims,amount,age):
    nodes=mat.node_tree.nodes; link=mat.node_tree.links.new
    bs=nodes.get('Principled BSDF')
    base=bs.inputs['Base Color'].links[0].from_socket
    bs.location=(550,110);nodes.get('Material Output').location=(900,110)
    def add(kind,x,y,label):
        n=nodes.new('ShaderNode'+kind);n.location=(x,y);n.label=label;return n
    coord=add('TexCoord',-1250,-430,'Coordenadas de repouso')
    scale=add('VectorMath',-1020,-430,'Escala física');scale.operation='MULTIPLY'
    scale.inputs[1].default_value=Vector(dims)/(.174 if age else .155)
    link(coord.outputs['Generated'],scale.inputs[0])
    img=add('TexImage',-800,-430,'Pele • pigmentação e poros')
    img.image=im;img.projection='BOX';img.projection_blend=.52
    link(scale.outputs[0],img.inputs['Vector'])
    norm=add('VectorMath',-450,-430,'Preservar o tom de cada personagem');norm.operation='MULTIPLY'
    norm.inputs[1].default_value=(2.05,6.12,18.5)
    link(img.outputs[0],norm.inputs[0])
    gray=add('RGBToBW',-235,-445,'Microvariação');link(norm.outputs[0],gray.inputs[0])
    tint=add('MixRGB',0,-175,'Pigmento');tint.inputs[0].default_value=.72
    link(norm.outputs[0],tint.inputs[1]);link(gray.outputs[0],tint.inputs[2])
    mix=add('MixRGB',240,100,'Albedo da pele');mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=amount
    link(base,mix.inputs[1]);link(tint.outputs[0],mix.inputs[2]);link(mix.outputs[0],bs.inputs['Base Color'])
    rough=add('MapRange',50,-430,'Rugosidade variável')
    for i,x in enumerate((.62,1.38,.63,.39),1):rough.inputs[i].default_value=x
    link(gray.outputs[0],rough.inputs[0]);link(rough.outputs[0],bs.inputs['Roughness'])
    bump=add('Bump',310,-565,'Micro-relevo')
    bump.inputs['Strength'].default_value=.38 if amount>.5 else .19
    bump.inputs['Distance'].default_value=.00038 if age else .00026
    link(gray.outputs[0],bump.inputs['Height']);link(bump.outputs[0],bs.inputs['Normal'])
    bs.inputs['Specular IOR Level'].default_value=.32
    bs.inputs['Subsurface Weight'].default_value=.055
    bs.inputs['Subsurface Scale'].default_value=.002
def camera(name,pos,target,width,w,h):
    bpy.ops.object.camera_add(location=pos)
    cam=bpy.context.object;cam.name=name;cam.data.type='ORTHO';cam.data.ortho_scale=width
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.camera=cam;scene.render.resolution_x=w;scene.render.resolution_y=h
    return cam
def render(name,samples=8):
    scene.cycles.samples=samples;scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)
for name in names or ['Marley','Amaric','Marquise','Josias']:
    bpy.ops.wm.open_mainfile(filepath=str(root/'Art/Characters'/(name+'.blend')))
    scene=bpy.context.scene;body=bpy.data.objects[name];me=body.data;rig=body.parent
    im=bpy.data.images.load(str(out/'Pele.png'));im.pack()
    data=json.loads((root/'UnityPrototype/Assets/Resources/Characters'/(name+'.json')).read_text())
    assert len(me.vertices)==data['verts']
    parts=data['parts'];bones=rig.data.bones
    h=body.dimensions.z
    if name=='Marley':
        old=body.copy();old.data=me.copy();old.parent=None;old.modifiers.clear()
    skin=me.materials[0].copy();skin.name=name+' | Pele';me.materials.append(skin)
    # Exclude watch, jewelry, nails, shoes, seams and fabric.
    use=set(range(parts['Face']))
    use.update(range(parts['Ears'],parts['Hair']-(384 if name=='Marquise' else 0)))
    for side,sign in [('L','-1'),('R','1')]:
        a=parts['Arm.'+sign];b=parts['Hand.'+sign]
        start=next(p.vertices[0] for p in me.polygons if a<=p.vertices[0]<b and p.material_index==3)
        use.update(range(a,start))
        use.update(range(b,parts['Leg.'+sign]-4*42-72))
    for poly in me.polygons:
        if poly.material_index==0 and poly.vertices[0] in use:poly.material_index=6
    # Local warmth, elbow and knuckle landmarks on the original vertex tint.
    col=me.color_attributes['Color'].data
    for side,sign in [('L','-1'),('R','1')]:
        joints=[bones[s+'.'+side].head_local.copy() for s in ['Forearm','Hand','Thumb','Index','Middle','Ring','Little']]
        for j in range(parts['Arm.'+sign],parts['Leg.'+sign]):
            if j not in use:continue
            v=me.vertices[j].co
            hot=sum(math.exp(-((v-p).length/r)**2) for p,r in zip(joints,[.065,.036,.019,.016,.016,.016,.016]))
            r,g,b,a=col[j].color
            col[j].color=(r*(1+.085*hot),g*(1-.12*hot),b*(1-.09*hot),a)
    detail(skin,im,body.dimensions,.84,name=='Josias')
    detail(me.materials[2],im,body.dimensions,.21,name=='Josias')
    print('CHECK',name,'height',round(h,3),'bones',len(bones),'body faces',sum(p.material_index==6 for p in me.polygons),'head/chin',round(h/(h-min(me.vertices[i].co.z for i in range(parts['Face'],parts['Ears']))),2),'hand',round(bones['Hand.L'].head_local.z-min(me.vertices[i].co.z for i in range(parts['Hand.-1'],parts['Leg.-1'])),3),flush=True)
    scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.042,.052,.065,1)
    scene.view_settings.view_transform='AgX'
    for pos,power,size,c in [((2,-2,3),164,1.55,(1,.90,.81)),((-2,-2,1.9),78,2.4,(.76,.84,1)),((-.3,1.6,2.7),215,1.35,(1,.87,.74))]:
        bpy.ops.object.light_add(type='AREA',location=pos);l=bpy.context.object;l.data.energy=power;l.data.color=c;l.data.shape='DISK';l.data.size=size
        l.rotation_euler=(Vector((0,0,1.29))-l.location).to_track_quat('-Z','Y').to_euler()
    camera('Retrato',(2,-5,h-.25),(0,0,h*.705),h*.66,960,1400)
    bpy.ops.object.select_all(action='DESELECT')
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active;space.shading.type='MATERIAL';space.overlay.show_overlays=False
            space.region_3d.view_perspective='CAMERA';space.region_3d.view_camera_zoom=10
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')),compress=True)
    if name!='Marley':continue
    render('Marley',12)
    bpy.context.collection.objects.link(old)
    # Align both outer forearms and move the torsos behind them.
    for ob,x in [(old,-.104),(rig,.104)]:
        ob.rotation_euler.z=-math.pi/2
        ob.location=(x+.03,.275,0)
    camera('Antebraço',(0,-4,1.022),(0,0,1.022),.678,860,1320)
    render('Comparacao',12)
    old.hide_render=True
    rig.location=(0,0,0);rig.rotation_euler.z=0
    for i,rot in enumerate([0,65,180]):
        ob=rig if i==0 else body.copy()
        if i:ob.parent=None;ob.modifiers.clear();bpy.context.collection.objects.link(ob)
        ob.location=((i-1)*.716,0,0);ob.rotation_euler.z=math.radians(rot)
    camera('Silhueta',(0,-5,1),(0,0,.95),2.19,1440,1350)
    render('Corpo')
    clay=bpy.data.materials.new('Argila');clay.use_nodes=True
    clay.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.36,.34,.31,1)
    for i in [0,2,3,4,5,6]:me.materials[i]=clay
    render('Volumes')
