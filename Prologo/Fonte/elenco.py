# Direção dos quatro intérpretes. As rotações são calculadas no espaço da cadeira.
from mathutils import Quaternion
from math import exp
def Q(a,axis='Z'):return R(a,axis).to_quaternion()
def chave(o,prop,t):
    o.keyframe_insert(data_path=prop,frame=frame(t))
def posar(b,a,t):
    b.rotation_mode='QUATERNION'
    if b.rotation_quaternion.dot(a)<0:a.negate()
    b.rotation_quaternion=a
    chave(b,'rotation_quaternion',t)
def curva(x,a,b):
    u=min(1,max(0,(x-a)/(b-a)))
    return u*u*(3-2*u)
def entre(t,a,b,s=.33):return curva(t,a-s,a+s)*curva(t,b+s,b-s)
def pico(t,a,r):return exp(-((t-a)/r)**2)
def expressao(o,i):
    if not o.data.shape_keys:o.shape_key_add(name='Base')
    jaw=o.shape_key_add(name='Conversa',from_mix=False)
    smile=o.shape_key_add(name='Sorriso',from_mix=False)
    eyes=o.shape_key_add(name='Pálpebras',from_mix=False)
    for j,vert in enumerate(o.data.vertices):
        x,y,z=vert.co;a=abs(x)
        fac=curva(z,2,8)
        baixo=fac*curva(y,167.15,166.29)*curva(a,6,1.9)*curva(y,157,161)
        jaw.data[j].co.y-=.725*baixo
        jaw.data[j].co.z-=.154*baixo
        ac=fac*exp(-((a-2.51)/1.59)**2-((y-166.9)/1.83)**2)
        smile.data[j].co.x+=ac*math.copysign(.45,x)
        smile.data[j].co.y+=.63*ac
        eye=fac*curva(a,1.,2.2)*curva(a,6.16,5.02)*curva(abs(y-173.72),1.91,.68)
        eyes.data[j].co.y-=eye*(y-173.58)*.94
        eyes.data[j].co.z-=eye*.09
    for a,b,k,txt in falas:
        if k!=i:continue
        chave(jaw,'value',a-.13)
        t=a
        while t<b-.15:
            jaw.value=random.uniform(.59,1.0)
            chave(jaw,'value',t)
            jaw.value=random.uniform(.02,.29)
            chave(jaw,'value',t+.117)
            t+=random.choice([.22,.26,.34,.32])
        jaw.value=0;chave(jaw,'value',b)
    t=16+random.random()*3
    while t<fim:
        for dt,w in [(-.15,0),(0,1),(.16,0)]:
            eyes.value=w;chave(eyes,'value',t+dt)
        t+=random.uniform(2.6,5.95)
    for j in range(16*4,fim*4):
        t=j/4
        smile.value=min(1,alegria(i,t)+.12*entre(t,29,97))
        chave(smile,'value',t)
def alegria(i,t):
    return max([entre(t,a,b,.45) for a,b in {
        'M':[(32.1,32.6),(47.6,49.9),(55,56),(66.7,70.3),(90,90.3),(92.7,98.5)],
        'A':[(28,31.7),(43.7,47.7),(51.9,56),(63,72),(74.3,81),(84.5,97.9)],
        'Q':[(33,35),(41,45),(51.6,55.5),(62,69),(77.4,79),(82.1,85.1),(91,98)],
        'J':[(34.1,36.4),(48,55.6),(64.5,69),(79,83),(85,87),(92,98)]}[i]])
def estado(i,t):
    dst={'M':{'Q':36,'J':-36,'A':0},'Q':{'M':-54,'A':54,'J':0},
         'A':{'M':0,'Q':-36,'J':36},'J':{'M':54,'A':-54,'Q':0}}[i]
    direcao={'M':'A','A':'M','Q':'M','J':'M'}
    for a,b,k,s in falas:
        if a>t+.16:break
        if k=='T':continue
        if i!=k:direcao[i]=k
        elif i=='J':direcao[i]='A' if a>80 else 'M'
        elif i=='Q':direcao[i]='A' if a>80 else 'M'
        elif i=='A':
            direcao[i]='Q' if a==43.6 or a==64.1 else 'M'
        elif i=='M':
            direcao[i]='J' if 36<=a<=39 or a==54 else 'Q' if a==60.3 else 'A'
    return dst[direcao[i]]
boca={}
def colherada(i,t):
    horarios={'M':[42.1,57.85,68.1,96.3],'J':[30.2,42,60.5,79.5,95.1],
       'Q':[29.2,46.1,73.9,97.61],'A':[35,41.6,58,83.5,97.1]}
    return max(entre(t,u-.32,u+.29,.625) for u in horarios[i])
def atuar(i,arq):
    global grupo,base
    grupo=col('Elenco • '+nomes[i])
    bpy.ops.import_scene.gltf(filepath=str(art/(arq+'.glb')),disable_bone_shape=True)
    sel=list(bpy.context.selected_objects)
    rig=next(o for o in sel if o.type=='ARMATURE')
    rig.name=nomes[i]
    for o in sel:
        for g in list(o.users_collection):g.objects.unlink(o)
        inserir(o)
        if o.type=='MESH':
            o['interprete']=i
            if 'head2' in o.name or 'hairfacial' in o.name:expressao(o,i)
            o.name=nomes[i]+' • '+o.name
            for m in o.data.materials:
                if m and m.use_nodes:
                    bs=m.node_tree.nodes.get('Principled BSDF')
                    if bs:bs.inputs['Specular IOR Level'].default_value=.18
    m0=rig.matrix_world.copy()
    B=rig.pose.bones
    world={b.name:m0@b.matrix for b in B}
    ponto={a:b.translation for a,b in world.items()}
    inv={a:b.to_quaternion().inverted() for a,b in world.items()}
    def local(nome,d):return inv[nome]@d@inv[nome].inverted()
    def align(n,k,par,d):
        return (par@(ponto[k]-ponto[n])).rotation_difference(v(d))@par
    x,y,ang,h=loc[i]
    elevado=h-ponto['Hips'].z
    def colocar(x,y,ang,e,t):
        rig.matrix_world=T((x,y,e))@R(ang)@m0
        chave(rig,'location',t);chave(rig,'rotation_quaternion',t)
    rig.rotation_mode='QUATERNION'
    if i=='M':
        colocar(8,-1.22,180,elevado-.096,0)
        colocar(8,-1.22,180,elevado-.096,26.53)
        colocar(8,-1.12,180,elevado-.039,27.3)
        colocar(8,-1.03,180,elevado+.14,27.75)
        colocar(x-.08,y,ang,elevado+.17,27.83)
        colocar(x-.03,y,ang,elevado+.04,28.4)
        colocar(x,y,ang,elevado,28.94)
    else:colocar(x,y,ang,elevado,1)
    arms=[]
    for s,side in [(1,'Left'),(-1,'Right')]:
        f=side+'UpLeg';g=side+'Leg';b=side+'Foot'
        for t,graus in ([(15,83),(26.75,83),(27.75,54),(27.83,59),(28.96,83)] if i=='M' else [(1,83)]):
            posar(B[f],local(f,Q(graus*-1,'X')@Q(s*-5)),t)
            posar(B[g],local(g,Q(graus+6,'X')),t)
            posar(B[b],local(b,Q(-6,'X')),t)
        up=side+'Arm';low=side+'ForeArm';hand=side+'Hand';mid=side+'HandMiddle1'
        for n in B:
            if n.name.startswith(hand) and n.name[-1:] in ('2','3'):
                posar(n,Q(18 if 'Thumb' not in n.name else 8,'X'),1)
        arms.append((s,side,up,low,hand,mid))
    phase={'M':.1,'Q':1.79,'A':3.2,'J':4.36}[i]
    for j in range(16*4-1,fim*4+1):
        t=j/4
        wave=sin(t*2.15+phase)
        fala=sum(entre(t,a,b,.26) for a,b,k,txt in falas if k==i)
        punho=sum((.99*pico(t,a+.55,.46)+.68*pico(t,b-.51,.39)) for a,b,k,txt in falas if k==i)
        sorrir=alegria(i,t)
        rir=sorrir*(entre(t,53,55)+entre(t,66.7,68.5)+entre(t,76.8,80.9)+entre(t,92.6,96.9))
        olhar=sum(estado(i,t+dt)/5 for dt in [-.28,-.14,0,.14,.28])
        baixo=sum(entre(t,a,b,.37) for a,b in {'M':[(29,30),(52.9,54),(72,73.6),(94.6,96.3)],'J':[(29,31),(41,45),(62,64),(71,73),(82,83)],'Q':[(29,31.5),(36,37),(46,47),(66,67),(80,82)],'A':[(33,35),(39.4,41.6),(57,59)]}[i])
        comer=colherada(i,t)
        baixo=max(baixo,.84*comer)
        olhar=olhar*(1-.94*baixo)+3*wave
        inclin=4+2.7*sin(t*1.29+phase)+13*baixo-3*rir+3.8*fala*sin(t*6.7)+rir*6*sin(t*10)
        torso=3.6+wave*1.19+baixo*4+fala*1.42+rir*(3.0*sin(10*t)-3.1)
        tv=i=='M' and t<27.8
        if tv:
            olhar=7-39*entre(t,21.55,25.52,.47)
            inclin=5+18*entre(t,19.6,21.4)+20*entre(t,25,27)
            torso=1.1+25*curva(t,26.44,27.65)
        if i=='M' and 27.8<=t<29.4:torso+=17*curva(t,29.33,27.8)
        if i=='M' and 77.3<t<81.35:inclin=1.5+1.5*wave;olhar=2.8*cos(3*t)
        if i=='A':
            inclin-=8*pico(t,75,1.05)
            olhar+=27*entre(t,69.7,71.28)+32*entre(t,75.48,76.49)
        if i=='Q':olhar+=8*sin(10*t)*entre(t,81.3,83.5)
        tilt=2.9*sin(1.67*t+phase)+fala*3.5*sin(t*4.4)+4*baixo
        par=Quaternion()
        for n,rx,rz,ry in [('Spine',torso*.51,olhar*.13,0),('Spine1',torso*.49,olhar*.115,tilt*.18),('Neck',inclin*.3,olhar*.19,tilt*.23),('Head',inclin*.70,olhar*.565,tilt*.59)]:
            d=Q(rz)@Q(rx,'X')@Q(ry,'Y')
            posar(B[n],local(n,d),t)
            par=par@d
            if n=='Spine1':chest=par
        for s,side,up,low,hand,mid in arms:
            # Assimetria entre o apoio da mão e a mão que gesticula.
            lado=-1 if i in 'MA' else 1
            acento=punho*(1 if lado==s else .19)
            if i=='A' and s==1:acento+=.95*pico(t,76.4,.44)+.93*pico(t,91.15,.57)
            if i=='M' and t>77 and t<81:acento*=.07
            altura={'Q':.18,'J':.12,'A':-.01,'M':0}[i]
            dir1=(s*(.245+.085*acento+.033*wave),-.35-.18*acento+.035*wave,-1)
            dir2=(-s*(.31+.21*acento+.13*wave),-1,.17+altura+acento*.75+.027*wave+baixo*.102)
            dir3=(-s*(.59+.22*acento),-1,-.156-.028*wave+.72*acento)
            if tv:
                dir1=(s*.215,-.27,-1)
                dir2=(-s*.63,-1,.64) if s==-1 else (-.38,-1,.16)
                dir3=(-s*.72,-1,.32 if s==-1 else -.21)
            if s==1 and comer>0:
                dir1=v(dir1).normalized().lerp(v((.26,-.74,-.63)).normalized(),comer)
                dir2=v(dir2).normalized().lerp(v((-.394,-.22,.94)).normalized(),comer)
                dir3=v(dir3).normalized().lerp(v((-.762,.21,.58)).normalized(),comer)
            w1=align(up,low,chest,dir1)
            w2=align(low,hand,w1,dir2)
            w3=align(hand,mid,w2,dir3)
            w3=Quaternion(v(dir3).normalized(),rad(s*(12+acento*47)))@w3
            for name,anterior,prox in [(up,chest,w1),(low,w1,w2),(hand,w2,w3)]:
                posar(B[name],local(name,anterior.inverted()@prox),t)
    if i=='M':
        # O celular acompanha a palma por uma restrição do esqueleto.
        c.frame_set(frame(20.55));bpy.context.view_layer.update()
        mw=rig.matrix_world@B['RightHand'].matrix
        p1=mw.translation;p2=(rig.matrix_world@B['RightHandMiddle1'].matrix).translation
        base=T(p2+v((-.01,.012,.046)))@R(-19)@R(58,'X')
        for o in [box('preto',(0,0,0),(.08,.159,.012),.006),box('tela',(0,0,.007),(.074,.135,.002),.001)]:
            mw2=o.matrix_world.copy()
            o.name='Celular • '+o.name
            o.parent=rig;o.parent_type='BONE';o.parent_bone='RightHand'
            bpy.context.view_layer.update()
            o.matrix_world=mw2
            o['interprete']='M'
            chave(o,'scale',27.75);o.scale*=.00001;chave(o,'scale',27.83)
        base=I
    c.frame_set(1)
    base=I
    talher=[barra('inox',(-.061,0,0),(.083,0,0),.004,7),box('inox',(.102,0,0),(.045,.029,.007),.003)]
    for o in talher:
        o['interprete']=i;o.name='Colher • '+nomes[i]
        o.rotation_mode='QUATERNION'
        if i=='M':
            chave(o,'scale',27.83);o.scale*=.000001;chave(o,'scale',27.75)
    for f in range(334,frame(fim)+1,3):
        c.frame_set(f)
        a=(rig.matrix_world@B['LeftHandMiddle1'].matrix).translation
        e=(rig.matrix_world@B['Head'].matrix)
        boca=e.translation+(e.to_quaternion()@inv['Head']@v((0,-.102,-.005)))
        # O cabo passa pela mão e a concha sobe em direção ao lábio inferior.
        alpha=colherada(i,(f-1)/fps)
        dirA=R(ang)@v((-.84,-.29,-.34))
        frente=dirA.normalized().lerp((boca-a).normalized(),alpha).normalized()
        rotacao=frente.to_track_quat('X','Z')
        for j,o in enumerate(talher):
            o.location=a+frente*(.103 if j else .011)+v((0,0,-.014))
            posar(o,rotacao if j else rotacao@Q(90,'Y'),(f-1)/fps);o.keyframe_insert('location',frame=f)
for i,arq in [('M','Marley-Gola/Marley'),('A','Amaric/Amaric'),('Q','Marquise/Marquise'),('J','Josias/Josias')]:
    atuar(i,arq)

