extends SceneTree
var r
var data = {}
var errors = 0
func _initialize(): call_deferred("go")
func cloud(mesh_name):
    if not data.has(mesh_name):
        var m = r.actor.find_children("*"+mesh_name+"*","MeshInstance3D",true,false)[0]
        var a = m.mesh.surface_get_arrays(0)
        data[mesh_name]=[m.skin,a[0],a[Mesh.ARRAY_BONES],a[Mesh.ARRAY_WEIGHTS]]
    var info = data[mesh_name]
    var skin = info[0]
    var matrices = []
    for i in skin.get_bind_count():
        matrices.append(r.sk.global_transform*r.sk.get_bone_global_pose(skin.get_bind_bone(i))*skin.get_bind_pose(i))
    var pts = PackedVector3Array()
    var j = 0
    for v in info[1]:
        var p = Vector3.ZERO
        for k in range(j,j+4):
            if info[3][k]>0: p+= (matrices[info[2][k]]*v)*info[3][k]
        pts.append(p)
        j+=4
    return pts

func check(ok, label):
    if not ok:
        printerr("FALHA ",label)
        errors += 1

func go():
    var sala = load("res://scripts/casa/sala.gd").new()
    root.add_child(sala)
    r = sala.m
    var half = sala.phone.get_child(0).mesh.size * .5
    for i in 6:
        sala.sit(1.,i>=3,(i%3)*.5,0.,0.)
        var inv = sala.phone.global_transform.affine_inverse()
        var inside = 0
        for v in cloud("arms"):
            var d = (inv*v).abs()
            if d.x<half.x and d.y<half.y and d.z<half.z: inside += 1
        var y = INF
        for v in cloud("pants"):
            if v.z>6.42: y = minf(v.y,y)
        print("Sofá ",i+1," | assento ",snappedf(y,.0001)," m | vértices no celular ",inside)
        check(inside==0,"dedos no celular")
        check(absf(y-.528)<.012,"apoio do quadril")
    sala.free()
    data.clear()
    # Reproduz a mesma biblioteca e as mesmas misturas usadas na partida.
    var p = preload("res://scripts/casa/marley.gd").new()
    root.add_child(p)
    r = p.rig
    for speed in [0.,.725,1.45,1.925,2.40,2.875,3.35]:
        var lowest = INF
        var highest = -INF
        var wrist = INF
        var angles = 0.
        var last = []
        for i in 65:
            p.pose_at(speed,1./64. if i>0 else 0.)
            var y = INF
            for v in cloud("shoe"): y = minf(y,v.y)
            lowest = minf(lowest,y)
            highest = maxf(highest,y)
            for side in ["Right","Left"]:
                var pt = r.at(side+"Hand")
                wrist = minf(wrist,Vector2(pt.x,pt.z).length())
            for k in r.sk.get_bone_count():
                var q = r.sk.get_bone_pose_rotation(k)
                if i==0: last.append(q)
                angles = maxf(angles,rad_to_deg(last[k].angle_to(q)))
                last[k]=q
        print("%.3f m/s | sola %.1f a %.1f mm | punho %.3f m | giro máximo %.2f°" % [speed,1000.*lowest,1000.*highest,wrist,angles])
        check(lowest>=-.001,"sola atravessa o piso")
        check(highest<.04,"perda de contato")
        check(wrist>.17,"punho perto do centro do corpo")
        check(angles<12.,"salto de rotação")
    p.free()
    print("Falhas ",errors)
    quit(errors)
