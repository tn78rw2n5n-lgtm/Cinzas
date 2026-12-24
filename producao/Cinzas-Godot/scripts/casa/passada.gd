## Autoria dos ciclos no próprio esqueleto do personagem.
## +Y altura, -Z frente. Ângulos em radianos e comprimentos em metros.
extends RefCounted

const WALK = 1.42
const RUN = 2.56

static func supported(phase,sprint):
    var span = RUN if sprint else WALK
    var touch = .355 if sprint else .605
    var front = .278 if sprint else .347
    var heel = .11 if sprint else .168
    var push = .88 if sprint else .68
    var pitch = heel*(1.-smoothstep(0.,touch*.22,phase))-push*smoothstep(touch*.61,touch*1.13,phase)
    # Rotação em torno do calcanhar ou da ponta. O apoio não escorrega.
    var pivot = Vector3(0.,-.1315,.049 if pitch>=0. else -.222)
    var pos = Vector3(0.,.134,-front+span*phase)+pivot-Basis(Vector3.RIGHT,pitch)*pivot
    pos.y = sole(pitch)
    return [pos,pitch]

static func sole(pitch):
    # Perfil inferior medido na malha do tênis do Marley, relativo ao tornozelo.
    return sole_projection(cos(pitch),sin(pitch))

static func sole_projection(cs,sn):
    return maxf(.132*cs+maxf(.055*sn,-.181*sn),maxf(.125*cs-.224*sn,.112*cs-.25*sn))+.0017

static func foot(phase,sprint):
    var touch = .355 if sprint else .605
    if phase<=touch: return supported(phase,sprint)
    var start = supported(touch,sprint)
    var end = supported(0.,sprint)
    var u = (phase-touch)/(1.-touch)
    var f = smoothstep(0.,1.,u)
    var arch = sin(PI*u)
    var pos = start[0].lerp(end[0],f)
    var reach = .137 if sprint else .047
    pos.z += reach*arch*(1.-u)*1.6 - .084*arch*u
    pos.y += (.232 if sprint else .038)*arch*arch*(1.18-.62*u)
    var pitch = lerpf(start[1],end[1],smoothstep(.23,.96,u))-.15*arch
    pos.y = maxf(pos.y,sole(pitch)+(.083 if sprint else .033)*arch*arch)
    return [pos,pitch]

static func build(r,kind,t):
    var run = kind=="Correr"
    var moving = kind!="Repouso"
    var phase = TAU*t
    var sway = sin(phase-.25)
    var roll = cos(phase)
    var hip_y = .974
    var yaw = 0.
    var shift = .007*sway
    var tilt = .031+.008*sin(phase)
    var chest = -.025*roll
    if moving:
        tilt = .195 if run else .052
        yaw = -(.102 if run else .089)*roll
        chest = (.164 if run else .117)*roll
        shift = -(.019 if run else .033)*sin(phase+.22)
        hip_y = .911-.04*cos(2.*(phase-1.035)) if run else .949-.024*cos(2.*(phase-.28))
    var scale_actor = r.point("Hips").y/.989207
    hip_y *= scale_actor
    shift *= scale_actor
    var legs = []
    r.sk.reset_bone_poses()
    var pelvis = Vector3(-tilt*.32,yaw,.023*sway if moving else .008*sway)
    for s in [-1.,1.]:
        var side = "Left" if s<0. else "Right"
        var leg = side+"UpLeg"
        var f = foot(fposmod(t+(.5 if s>0. else 0.),1.),run) if moving else [Vector3(0,.134,.042+.023*s),0.]
        var goal = f[0]
        goal.x = s*((.093 if run else .104) if moving else .151)
        goal *= scale_actor
        var off = Basis.from_euler(pelvis)*(r.point(leg)-r.point("Hips"))
        var extent = r.point(leg).distance_to(r.point(side+"Leg"))+r.point(side+"Leg").distance_to(r.point(side+"Foot"))-.003
        var d = goal - (Vector3(shift,0.,0.)+off)
        hip_y = minf(hip_y,goal.y-off.y+sqrt(maxf(0.,extent*extent-d.x*d.x-d.z*d.z)))
        legs.append([side,s,goal,f[1]])
    r.hips(Vector3(shift,hip_y,0.))
    r.offset("Hips",pelvis)
    r.offset("Spine",Vector3(-tilt*.74,chest*.45,.012*sway))
    r.offset("Spine1",Vector3(-tilt,chest,-.018*sway))
    r.offset("Neck",Vector3(-tilt*.57,chest*.56,.005*sway))
    r.offset("Head",Vector3(-.041+.009*cos(phase*2.),chest*.17,.008*sway))
    for leg in legs:
        var side = leg[0]
        var s = leg[1]
        r.solve(side+"UpLeg",side+"Leg",side+"Foot",leg[2],Vector3(s*.077,0,-1.))
        r.offset(side+"Foot",Vector3(leg[3],s*(.045 if moving else -.03),0.))
        # Uma flexão controlada mantém o antebraço no lado externo do tronco.
        var beat = s*cos(phase-.14) if moving else .043*sin(phase)
        var a = -.125+.31*beat if moving else -.113+.019*sway
        var b = .248+.073*beat if moving else .206
        if run:
            a = -.386+.585*beat
            b = 1.22+.265*beat
        var out = .233+.07*abs(beat)
        var upper = Vector3(s*out,-cos(a),-sin(a)).normalized()
        var lower = Vector3(-s*(.02+.055*max(0.,beat)+(.13 if run else 0.)),-cos(a+b),-sin(a+b)).normalized()
        r.aim(side+"Arm",side+"ForeArm",upper)
        r.aim(side+"ForeArm",side+"Hand",lower)
        var line = Vector3(-s*.07,-cos(a+b-.041),-sin(a+b-.041))
        var thumb = Vector3(-s*.21,sin(a+b),-cos(a+b))
        r.palm(side,line,thumb,.86 if run else .39)

