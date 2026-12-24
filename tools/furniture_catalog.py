"""Reusable furniture recipes, in meters; Unity coordinates (Y up)."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
wood=[.26,.14,.075]; dark=[.12,.075,.045]; cream=[.72,.65,.52]; metal=[.11,.13,.14]; green=[.19,.29,.23]
def part(p,s,c=wood,kind='cube',solid=False,r=(0,0,0)):
 return dict(position=dict(zip('xyz',p)),scale=dict(zip('xyz',s)),color=dict(zip('rgb',c)),kind=kind,solid=solid,rotation=dict(zip('xyz',r)))
def legs(width,depth,height,c=wood):
 return [part((x,height/2,z),(.065,height,.065),c,solid=True)for x in [-width/2,width/2]for z in [-depth/2,depth/2]]
D={}
D['Sofa']=[part((0,.40,0),(2.5,.45,.92),green,solid=True),part((0,.94,-.4),(2.5,.92,.22),green,solid=True)]+[part((x,.7,0),(.22,.6,1),green,solid=True)for x in [-1.34,1.34]]+legs(2.3,.7,.22,dark)+[part((x,.68,-.15),(.62,.43,.18),[.53,.39,.22],r=(9,0,0))for x in [-.75,.75]]
D['Poltrona']=[part((0,.44,0),(.8,.38,.8),[.48,.34,.20],solid=True),part((0,.94,-.32),(.85,.8,.2),[.48,.34,.20],solid=True)]+legs(.7,.6,.3)+[part((x,.65,0),(.15,.35,.8),wood,solid=True)for x in [-.5,.5]]
D['MesaCentro']=legs(1.25,.65,.36)+[part((0,.38,0),(1.5,.08,.85),wood,solid=True),part((0,.16,0),(1.2,.045,.6),wood)]
D['Estante']=[part((x,1,0),(.06,2,.4),dark,solid=True)for x in [-.64,.64]]+[part((0,y,0),(1.3,.055,.4),wood,solid=True)for y in [.05,.6,1.15,1.7,2]]
for row in range(3):
 for i in range(9):D['Estante'].append(part((-.5+i*.115,.8+row*.55,0),(.075,.31+(i%3)*.035,.27),[[.38,.15,.12],[.2,.3,.38],[.6,.47,.22]][i%3]))
D['RackTV']=[part((0,.35,0),(2.15,.6,.48),dark,solid=True),part((0,.67,0),(2.3,.055,.6),wood)]+[part((x,.35,-.25),(.83,.45,.02),wood)for x in [-.52,.52]]+[part((0,1.26,0),(1.95,1.05,.085),metal),part((0,1.26,-.05),(1.8,.9,.01),[.16,.24,.29])]
D['Abajur']=[part((0,.055,0),(.38,.1,.38),metal,'cylinder'),part((0,.78,0),(.035,1.5,.035),metal,'cylinder'),part((0,1.55,0),(.5,.38,.5),cream,'cylinder')]
D['VasoPlanta']=[part((0,.16,0),(.35,.32,.35),[.45,.22,.12],'cylinder'),part((0,.4,0),(.045,.6,.045),[.2,.27,.1],'cylinder')]+[part(((-1 if i%2 else 1)*.12,.38+i*.055,0),(.3,.07,.15),[.16,.32,.12],'sphere',r=(0,i*38,(-1 if i%2 else 1)*28))for i in range(9)]
D['ArmarioBaixo']=[part((0,.45,0),(1.4,.9,.7),wood,solid=True),part((0,.94,0),(1.46,.07,.76),[.2,.22,.21])]+[part((x,.47,-.361),(.63,.73,.03),cream)for x in [-.35,.35]]+[part((x,.68,-.397),(.18,.025,.025),metal)for x in [-.35,.35]]
D['ArmarioAlto']=[part((0,.4,0),(1.4,.8,.37),cream,solid=True)]+[part((x,.4,-.2),(.64,.72,.03),wood)for x in [-.35,.35]]+[part((x,.24,-.23),(.02,.15,.02),metal)for x in [-.15,.15]]
D['Fogao']=[part((0,.46,0),(.8,.92,.74),[.62,.65,.65],solid=True),part((0,.92,0),(.81,.05,.74),metal),part((0,.42,-.38),(.65,.46,.03),metal)]+[part((x,.96,z),(.24,.025,.24),metal,'cylinder')for x in [-.2,.2]for z in [-.19,.19]]+[part((x,.78,-.39),(.065,.065,.02),metal,'cylinder',r=(90,0,0))for x in [-.25,-.08,.08,.25]]
D['Geladeira']=[part((0,1.04,0),(.84,2.08,.78),[.72,.75,.73],solid=True),part((0,1.65,-.4),(.79,.72,.035),[.8,.81,.76]),part((0,.66,-.4),(.79,1.19,.035),[.8,.81,.76])]+[part((-.29,y,-.44),(.035,.28,.045),metal)for y in [.88,1.56]]
D['Pia']=[part((0,.45,0),(1.25,.9,.7),wood,solid=True),part((0,.93,0),(1.35,.06,.78),[.26,.28,.27]),part((0,.97,0),(.58,.03,.42),[.15,.18,.19]),part((0,1.12,.20),(.04,.32,.04),metal,'cylinder'),part((0,1.27,.10),(.04,.04,.22),metal),part((0,.47,-.37),(1.1,.72,.035),cream)]
D['Janela']=[part((x,0,0),(.07,1.65,.1),wood)for x in [-.9,.9]]+[part((0,y,0),(1.88,.07,.1),wood)for y in [-.82,.82,0]]+[part((0,0,.035),(1.73,1.49,.025),[.11,.2,.29]),part((0,0,-.035),(.045,1.6,.1),wood)]
D['Cortina']=[part((0,1,0),(2.3,.04,.04),metal,'cylinder',r=(0,0,90))]+[part((x,0,.05),(.17,1.9,.095),[.65,.57,.43],'cylinder')for x in [-1,-.85,-.70,.70,.85,1]]
D['VentiladorTeto']=[part((0,0,0),(.06,.35,.06),metal,'cylinder'),part((0,-.2,0),(.24,.13,.24),metal,'cylinder')]+[part((0,-.2,0),(.16,.035,1.8),wood,r=(0,a,0))for a in [0,60,120]]
D['Relogio']=[part((0,0,0),(.5,.05,.5),dark,'cylinder',r=(90,0,0)),part((0,0,-.033),(.45,.01,.45),cream,'cylinder',r=(90,0,0)),part((0,.08,-.045),(.015,.18,.014),metal),part((.07,0,-.045),(.15,.014,.014),metal)]
D['Sapateira']=[part((0,y,0),(1,.05,.4),wood,solid=True)for y in [.08,.32]]+legs(.9,.3,.36)+[part((x,.15,-.015),(.17,.11,.28),metal,'sphere')for x in [-.35,-.12,.12,.35]]
D['Bule']=[part((0,.11,0),(.19,.22,.19),[.42,.16,.10],'sphere'),part((0,.23,0),(.12,.035,.12),metal,'cylinder'),part((.12,.12,0),(.2,.07,.07),[.42,.16,.10],'cylinder',r=(0,0,55)),part((-.12,.12,0),(.08,.13,.035),metal)]
D['Caneca']=[part((0,.06,0),(.10,.12,.10),cream,'cylinder'),part((.065,.07,0),(.06,.07,.025),cream),part((0,.122,0),(.085,.004,.085),[.12,.055,.02],'cylinder')]
D['Panela']=[part((0,.1,0),(.28,.19,.28),metal,'cylinder'),part((0,.2,0),(.31,.025,.31),[.24,.26,.27],'cylinder'),part((0,.23,0),(.07,.04,.07),metal,'cylinder')]+[part((x,.16,0),(.12,.035,.04),metal)for x in [-.19,.19]]
D['Fruteira']=[part((0,.025,0),(.42,.05,.3),wood,'sphere')]+[part((x,.09,z),(.10,.11,.10),[.6,.14,.08]if i%2 else[.56,.62,.15],'sphere')for i,(x,z) in enumerate([(-.1,0),(0,.06),(.1,0),(0,-.07)])]
D['LivrosMesa']=[part((0,.02+i*.035,0),(.28,.035,.2),c)for i,c in enumerate([[.35,.14,.12],[.22,.32,.4],[.52,.43,.24]])]
D['Almofada']=[part((0,0,0),(.42,.16,.42),[.57,.4,.22],'sphere')]
D['QuadroFamilia']=[part((0,0,0),(.52,.68,.05),dark),part((0,0,-.029),(.43,.59,.01),[.5,.56,.44])]
D['Lixeira']=[part((0,.2,0),(.28,.4,.28),metal,'cylinder'),part((0,.41,0),(.3,.025,.3),[.3,.32,.31],'cylinder')]
D['MesaLateral']=legs(.45,.4,.6)+[part((0,.63,0),(.62,.06,.57),wood,solid=True)]
D['PrateleiraTemperos']=[part((0,0,0),(.9,.055,.26),wood)]+[part((x,.10,0),(.09,.18,.09),c,'cylinder')for x,c in zip([-.3,-.1,.1,.3],[[.55,.33,.10],[.32,.43,.18],[.68,.48,.20],[.4,.18,.12]])]
D['MesaJantar']=legs(2.2,1.4,.76)+[part((0,.8,0),(2.6,.12,1.8),wood,solid=True)]
D['CadeiraJantar']=legs(.5,.5,.43)+[part((0,.46,0),(.62,.1,.62),wood,solid=True),part((0,.95,-.32),(.62,.9,.08),wood,solid=True)]
D['MesaPosta']=[]
for x,z in [(0,-.55),(0,.55),(-.9,0),(.9,0)]:
 D['MesaPosta'] += [part((x,.88,z),(.43,.025,.43),[.88,.85,.73],'cylinder'),part((x,.905,z),(.25,.035,.25),[.7,.42,.16],'sphere'),part((x+.25,.97,z),(.10,.18,.10),[.28,.5,.55],'cylinder'),part((x-.25,.89,z),(.025,.012,.22),metal)]
D['MesaPosta'].append(part((0,.94,0),(.75,.16,.4),[.7,.55,.25],'sphere'))
# Instances keep the route from spawn (0,-4) to the dinner chair (0,2.6) clear.
I=[]
def put(name,x,y,z,yaw=0):I.append(dict(model=name,position=dict(x=x,y=y,z=z),yaw=yaw))
for args in [('Sofa',-4,0,-4,0),('Poltrona',-5,0,-.2,-35),('MesaCentro',-3.6,0,-2,0),('RackTV',-4,0,1.25,0),('Estante',-6.65,0,-.1,90),('Abajur',-6.1,0,-5.6,0),('VasoPlanta',-6.0,0,2,0),('VasoPlanta',6.3,0,-6,0),('MesaLateral',-5.95,0,-3.8,0),('Caneca',-5.95,.66,-3.8,0),('LivrosMesa',-3.9,.43,-2,12),('Bule',-3.3,.43,-2,0),('Caneca',-3.4,.43,-1.8,0),('Sapateira',4.8,0,-7.8,0),('Janela',6.86,1.85,-3,90),('Cortina',6.78,1.85,-3,90),('Janela',-6.86,1.85,-5.8,-90),('Cortina',-6.77,1.85,-5.8,-90),('VentiladorTeto',-3,3.05,-3,0),('Relogio',2.3,2,8.85,0),('Geladeira',6,0,7.8,0),('ArmarioBaixo',2.3,0,8.4,0),('Pia',3.65,0,8.4,0),('Fogao',4.75,0,8.4,0),('ArmarioAlto',2.3,1.75,8.6,0),('ArmarioAlto',3.8,1.75,8.6,0),('PrateleiraTemperos',5,1.8,8.6,0),('Panela',4.55,.98,8.3,0),('Bule',2.2,.98,8.4,0),('Fruteira',2.6,.98,8.4,0),('Lixeira',5.7,0,6.2,0),('VasoPlanta',6.1,0,3,0)]:put(*args)
for i in range(3):put('QuadroFamilia',-6.85,1.7,-3.4+i*.85,-90)
put('MesaJantar',0,0,4.2)
put('MesaPosta',0,0,4.2)
for x,z,yaw in [(0,2.65,0),(0,5.75,180),(-1.8,4.2,90),(1.8,4.2,-90)]:put('CadeiraJantar',x,0,z,yaw)
from home_assets import design
design(D,put,part,legs)
cat=dict(models=[dict(name=k,parts=v)for k,v in D.items()],instances=I)
path=ROOT/'Art/Furniture/catalog.json';path.parent.mkdir(parents=True,exist_ok=True);path.write_text(json.dumps(cat,ensure_ascii=False,indent=2))
print(len(D),'modelos,',len(I),'instâncias')
