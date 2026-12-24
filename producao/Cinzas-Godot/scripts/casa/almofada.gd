## Almofada de tecido com dois painéis abaulados e uma costura perimetral.
extends MeshInstance3D

func _ready():
    var surface = SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var n = 24
    for side in [-1.,1.]:
        for j in n:
            for k in n:
                var y = j*2./n-1.
                var z = k*2./n-1.
                var step = 2./n
                var seq = [0,1,2,0,2,3] if side<0. else [0,2,1,0,3,2]
                var tone = Color("925032")
                if k in [0,n-1] or j in [0,n-1]: tone = Color("693c29")
                elif k in [3,n-4]: tone = Color("d5a75e")
                elif k in [5,n-6]: tone = Color("e3cc9c")
                for idx in seq:
                    var u = y+(step if idx in [1,2] else 0.)
                    var v = z+(step if idx in [2,3] else 0.)
                    var amount = pow(maxf(0.,(1.-u*u)*(1.-v*v)),.55)
                    var height = .161*amount*(1.-.13*exp(-15.*(u*u+v*v)))
                    surface.set_color(tone)
                    surface.add_vertex(Vector3(side*height,.321*u*(1.-.09*v*v),.296*v*(1.-.081*u*u)))
    surface.index()
    surface.generate_normals()
    mesh = surface.commit()
    var mat = StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    mat.roughness = 1.
    mat.metallic_specular = .06
    material_override = mat
    position = Vector3(-.837,.82,6.749)
    rotation.z = .48

