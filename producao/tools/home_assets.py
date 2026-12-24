"""Furnishings in local metres. One entry creates one editable object set and one prefab."""
from math import sin,cos,radians
def design(D,put,part,legs):
    cedar=[.48,.28,.145];edge=[.33,.168,.095];cane=[.74,.55,.32]
    linen=[.69,.59,.44];teal=[.19,.31,.295]; brass=[.61,.415,.185];ink=[.12,.13,.13]
    # Open back chair with turned wooden stiles, woven seat and mortise rails.
    chair=[part((0,.433,0),(.565,.062,.545),edge,solid=True),part((0,.483,0),(.55,.054,.526),cane,'cushion',True)]
    for x in [-.239,.239]:
        for z in [-.231,.231]:
            chair += [part((x,.218,z),(.046,.435,.046),cedar,'cylinder',True)]
            for h in [.044,.338,.376]:chair.append(part((x,h,z),(.056,.033,.056),edge,'sphere'))
        chair += [part((x,.195,0),(.026,.026,.46),edge,'cylinder',r=(90,0,0)),
                  part((x,.8,-.265),(.049,.732,.055),cedar,solid=True,r=(-5,0,0))]
    for y in (.68,1.085,1.14):
        chair.append(part((0,y,-.265-(y-.8)*.084),(.505,.05,.052),cedar))
    for i in range(7):
        chair.append(part(((i-3)*.058,.88,-.274),(.019,.4,.019),edge,'cylinder',r=(-5,0,0)))
    D['CadeiraJantar']=chair
    D['MesaJantar']=legs(2.16,1.39,.767,edge)+[part((0,.798,0),(2.58,.101,1.78),cedar,solid=True)]
    for i in range(9):D['MesaJantar'].append(part((0,.852,(i-4)*.196),(2.565,.016,.195),[c*(1-.044*(i%3)) for c in cedar]))
    for s in [-1,1]:
        D['MesaJantar'].extend([part((0,.717,s*.685),(2.14,.073,.055),edge),part((s*1.072,.717,0),(.055,.073,1.39),edge)])
    D['CaminhoMesa']=[part((0,.003,0),(2.52,.006,.34),linen)]
    for x in [-1.16,-1.11,1.11,1.16]:D['CaminhoMesa'].append(part((x,.007,0),(.027,.003,.341),teal))
    put('CaminhoMesa',0,.86,4.2)
    setting=[part((0,.01,0),(.43,.012,.35),[.32,.305,.18],'cushion'),
        part((0,.024,0),(.275,.019,.275),[.85,.82,.71],'cylinder'),
        part((0,.035,0),(.24,.005,.24),[.4,.57,.55],'cylinder'),
        part((0,.039,0),(.233,.005,.233),linen,'cylinder'),
        part((-.042,.048,.022),(.134,.039,.122),[.87,.81,.62],'sphere'),
        part((.066,.052,-.016),(.082,.037,.125),[.46,.219,.1],'sphere'),
        part((.185,.071,.125),(.072,.137,.072),[.16,.39,.41],'cylinder'),
        part((.185,.141,.125),(.065,.003,.065),[.11,.21,.2],'cylinder')]
    for s in [-1,1]:
        setting.append(part((s*.165,.025,-.025),(.012,.007,.147),[.59,.55,.52]))
    for i in range(3):setting.append(part((-.171+i*.006,.026,.069),(.003,.005,.055),linen))
    setting.append(part((.167,.026,.066),(.018,.006,.071),linen))
    D['LugarMesa']=setting
    for x,z,a in [(0,3.55,0),(0,4.85,180),(-1.03,4.2,90),(1.03,4.2,-90)]:put('LugarMesa',x,.86,z,a)
    D['MesaPosta']=[part((0,.884,0),(.63,.04,.34),linen,'sphere'),part((0,.914,0),(.52,.068,.26),[.54,.25,.11],'sphere')]
    D['Sofa']=legs(2.26,.74,.22,edge)+[part((0,.28,0),(2.6,.24,.93),teal,'cushion',True),part((0,.71,-.43),(2.6,.89,.24),teal,'cushion',True)]
    for x in [-.795,0,.795]:
        D['Sofa']+=[part((x,.475,.075),(.789,.18,.865),[.247,.37,.32],'cushion',True),
            part((x,.825,-.229),(.78,.65,.231),[.235,.355,.31],'cushion',True,r=(-12,0,0))]
    for s in [-1,1]:
        D['Sofa']+=[part((s*1.289,.585,.027),(.225,.53,.969),teal,'cushion',True),
            part((s*.881,.747,.15),(.415,.42,.163),cane if s>0 else [.52,.229,.139],'cushion',r=(-12,0,s*17))]
    D['Aparador']=legs(1.6,.365,.85,edge)+[part((0,.86,0),(1.88,.078,.515),cedar,solid=True),part((0,.23,0),(1.65,.043,.405),edge)]
    for i in [-1,0,1]:D['Aparador'] += [part((i*.532,.726,0),(.523,.18,.44),cedar),part((i*.532,.73,-.25),(.04,.04,.05),brass,'sphere')]
    put('Aparador',-3.5,0,8.48);put('VasoPlanta',-4.1,.9,8.47);put('LivrosMesa',-3.56,.905,8.45)
    D['BancoRipado']=legs(.98,.32,.414,ink)+[part((0,.44,i*.091),(1.2,.065,.083),cedar,solid=True) for i in [-2,-1,0,1,2]]
    put('BancoRipado',5.92,0,3.5,90)
    D['Cristaleira']=legs(1.12,.37,.18,edge)+[part((0,1.125,.196),(1.26,1.96,.058),edge,solid=True)]
    for s in [-1,1]:
        D['Cristaleira']+=[part((s*.61,1.125,0),(.09,1.96,.45),cedar,solid=True),part((s*.286,.448,-.177),(.554,.55,.087),cedar,solid=True),part((s*.096,.54,-.233),(.054,.054,.054),brass,'sphere')]
    for h in [.16,.765,1.2,1.63,2.09]:D['Cristaleira'].append(part((0,h,0),(1.32,.062,.499),cedar,solid=True))
    for i in range(4):
        for h in [.805,1.238,1.667]:D['Cristaleira'].append(part(((i-1.5)*.233,h+.088,-.02),(.12,.174,.12),[linen,teal,cane,linen][i],'cylinder'))
    put('Cristaleira',-5.517,0,8.43)
    D['MolduraFarolandia']=[part((0,0,0),(1.04,1.52,.047),edge),part((0,0,-.029),(.98,1.46,.018),linen)]
    put('MolduraFarolandia',-3.5,1.966,8.815)
    D['Pendente']=[part((0,.296,0),(.016,.553,.016),ink,'cylinder'),part((0,.09,0),(.14,.16,.14),brass,'cylinder'),part((0,0,0),(.542,.196,.542),teal,'sphere'),part((0,-.063,0),(.47,.05,.47),linen,'cylinder')]
    put('Pendente',0,2.64,4.2)
    D['Banqueta']=legs(.31,.31,.646,edge)+[part((0,.665,0),(.52,.082,.52),cedar,'cylinder',True)]
    for s in [-1,1]:D['Banqueta'].append(part((s*.16,.23,0),(.043,.044,.31),edge))
    put('Banqueta',5.5,0,6.91)
    D['NichoParede']=[part((0,0,0),(1.38,.06,.27),cedar)]+[part((x,.195,0),(.046,.42,.27),cedar) for x in [-.65,.65]]+[part((0,.403,0),(1.38,.06,.27),cedar)]
    put('NichoParede',-6.72,1.48,4.25,-90)
    put('LivrosMesa',-6.73,1.515,4.33,-90);put('Bule',-6.73,1.524,3.87,-90)
