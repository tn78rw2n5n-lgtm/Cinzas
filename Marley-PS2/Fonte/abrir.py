"""Open in a free, orbitable 3D view. Temporary viewport changes only."""
import bpy
from mathutils import Vector
body=bpy.data.objects['Marley']
bpy.context.view_layer.objects.active=body
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        v=area.spaces.active;v.overlay.show_overlays=False
        v.region_3d.view_perspective='ORTHO'
        v.region_3d.view_location=(0,0,.95)
        v.region_3d.view_rotation=Vector((-.36,1,-.04)).to_track_quat('-Z','Y')
        v.region_3d.view_distance=2.65
        v.shading.type='MATERIAL';v.shading.studiolight_background_alpha=0
print('CINZAS_MODELO_ABERTO',bpy.data.filepath,body.dimensions.z,len(body.data.loop_triangles),bpy.app.version_string,flush=True)
