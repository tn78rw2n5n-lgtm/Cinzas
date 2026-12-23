# Atualizações 24h — frente Mixamo (2026-12-23)

Itens reais e verificados desta frente. Nada publicado; roteiro/
falas e `mundo.gd`/`gameplay.gd` intocados (`personagem.gd` foi
editado na integração, itens 9+). Os itens 1-8 são da avaliação
antes dos arquivos; a partir do 9, os FBX que o usuário baixou e
mandou em 2026-12-23 (Sitting_Laughing, Running, Start_Walking,
Walk_With_Rifle, Picking_Up_Object, Picking_Up) convertidos e
integrados. FBX crus fora do repositório; só o JSON do jogo entra
(licença, seção 1 de `docs/mixamo.md`).

1. Licença Mixamo/Adobe verificada nas fontes oficiais: uso
   comercial em jogo permitido sem royalties/assinatura, atribuição
   opcional, redistribuição dos arquivos crus proibida, treino de
   IA/ML proibido — com as consequências práticas para o repositório
   privado e para os JSONs derivados (`docs/mixamo.md` seção 1).
2. Acesso verificado: conta Adobe conectada ao Muse está ativa, mas
   o connector não tem operação Mixamo; download exige login do
   usuário em mixamo.com. Bloqueio exato documentado, sem pedir
   credenciais (`docs/mixamo.md` seção 2).
3. Formato de animação atual lido de `personagem.gd`/`corpo_mint.gd`
   (quadros `[fase, pose euler YXZ por osso, raiz]`, rig Mint de 35
   ossos, repouso com braços ao lado) e usado como alvo da conversão.
4. Conversor `docs/ferramentas/mixamo/mixamo_para_mint.py`: lê FBX
   binário 7.4/7.5 e ASCII sem skin (hierarquia, PreRotation,
   curvas), retarget por delta mundial com alinhamento de repouso
   T-pose → Mint, espelho de eixo p/ frente +Z/esquerdo −X, colapso
   de espinhas/pescoço/clavícula/dedo do pé/segmento 3 dos dedos,
   raiz escalada p/ bacia Mint, redução de quadros com erro
   limitado, flags `--loop/--segura/--achatar-raiz-y/
   --altura-assento/--sem-yaw-bacia/--inverter/--somente-ossos`.
5. Mapa de ossos Mixamo → Mint dos 35 ossos documentado em
   `docs/ferramentas/mixamo/mapeamento.json`.
6. QA numérico `docs/ferramentas/mixamo/qa_mixamo.py`: 35
   verificações passando (idle → pose ~zero, T-pose, cotovelo 90°,
   sentado com raiz escalada, tronco/cabeça, virada p/ esquerda,
   loop sem drift, decimação, inverter/máscara/altura de assento,
   FBX ASCII e binário 7400/7500 ponta a ponta). Limite: fixtures
   sintéticas; calibração com o 1º FBX real está descrita em
   `docs/mixamo.md` seção 6.
7. Lista de downloads para o usuário (17 clipes + opcionais) com
   configurações exatas (FBX Binary, Without Skin, 30 fps,
   Keyframe Reduction none, In Place onde cabe) e flags do
   conversor por situação (`docs/mixamo.md` seção 5).
8. Integração proposta sem tocar nas frentes ativas: loader JSON
   fundindo clipes `_mixamo` em `_anims`, flag de dedos, locomoção
   do player continua procedural na primeira rodada
   (`docs/mixamo.md` seção 4).

9. Calibração com os arquivos reais: FBX 7.7 com skin (o conversor
   ignora a geometria), Hips 104,275 cm, nenhum osso ausente,
   frente +Z e espelho corretos provados no andar com rifle (mão
   esquerda à frente no guarda-mão, direita no gatilho) e na
   corrida contralateral. Arquivos vieram sem "In Place" (raiz
   desloca 3,16 m/ciclo correndo, 4,11 m com rifle): o drift linear
   sai na conversão e a velocidade média fica no meta do clipe
   (correr 4,51 m/s, rifle 1,22 m/s, começar a andar 0,64 m/s com
   perfil de deslocamento por fase).
10. Três FBX chegaram truncados no download (Start_Walking,
    Picking_Up_Object, Picking_Up — cortados dentro de Objects, sem
    Connections). `reparar_truncado.py` enxerta a estrutura de um
    FBX íntegro do mesmo exportador depois de conferir prefixo
    exato de objetos e repouso idêntico (nos íntegros, sequência de
    642 objetos e 666 conexões são idênticas entre arquivos). Em
    Picking_Up as 4 curvas faltantes são órfãs (sem osso). Clipe
    reparado é provisório: rebaixar íntegro e reconverter quando
    der. Parser agora acusa truncamento com erro claro.
11. Conversor refinado no arquivo real: 1º frame no ramo euler de
    menor norma; redução de quadros por erro de rotação (slerp),
    não euler (perto do gimbal o euler enrolado inflava a
    contagem); `--sem-deslocamento-raiz` p/ transição;
    `--recortar` p/ trecho útil (Picking_Up 9,55 s → 4,78 s);
    meta com deslocamento/velocidade/perfil da raiz.
12. `assets/animacoes_mixamo.json` (7 clipes, ~716 KB) montado por
    `docs/ferramentas/mixamo/montar_assets.py` (configuração por
    clipe versionada): `sentar_rindo_mesa_mixamo` e
    `sentar_rindo_sofa_mixamo` (loop 8,33 s, âncoras de assento
    mesa/sofa, boca "rindo"), `correr_mixamo` (loop 0,70 s),
    `comecar_andar_mixamo` (transição 2,93 s),
    `andar_rifle_mixamo` (loop 3,37 s, capítulo futuro),
    `pegar_objeto_mixamo` (3,42 s, contato fase 0,30) e
    `pegar_chao_mixamo` (4,78 s recortado, contato fase 0,30),
    estes dois p/ micro-cutscene pegar/examinar dos 10 objetos.
13. Loader em `personagem.gd`: lê o JSON uma vez (cache estático),
    funde clipes `*_mixamo` em `_anims` sem sobrescrever
    procedurais, valida fases/duração e degrada p/ só procedurais
    se o arquivo faltar/quebrar. `tocar_animacao` ganha crossfade/
    facial/LOD existentes; `info_animacao(nome)` expõe
    dur/loop/contato p/ o diretor encenar sem número mágico.
14. Interpolação e mistura por quaternion (squad/slerp) só nos
    clipes Mixamo (flag `slerp`): perto do gimbal do YXZ o euler
    convertido enrola y/z (quadril sentado até 9 rad) e interpolar
    em linha reta torcia o membro (joelho desviava 0,11 m no
    snap). Dedos do clipe preservados por cima do `_fechar_dedos`
    procedural (flag `dedos`): abrem antes do contato e fecham
    nele, indicador estendido no gatilho do rifle.
15. Adaptações de estado: `sentar_rindo_*` liga `sentado` (parar
    não levanta; quem levanta é levantar_mesa/sofa); locomoção
    (caminhar/correr/mancar + clipes Mixamo de andar/correr)
    desliga `sentado`; compensação de queda do assento só com
    `sentado` de verdade (antes afundava o corpo pelo chão no
    crossfade de saída, medido tornozelo y −0,21 → 0,09).
16. QA numérico `docs/ferramentas/qa_24h_mixamo.gd`: 40/40
    (registro, movimento por fase, contato da mão, dedos, costura
    de loop sem giro, crossfade p/ procedural, sinal de término,
    procedurais intactas) + capturas em tempos diferentes em
    `~/workspace/cinzas-capturas-24h-mixamo/` (18 imagens).
    Regressão `qa_24h_animacao`: 64/70, 6 falhas de dedos em
    animações procedurais (fechar_gaveta/despedir/bater_palmas/
    espreguicar/limpar_mesa/pegar_prato, indicador_d 0,03-0,08 rad
    contra limiar 0,08) — determinísticas e fora do caminho dos
    clipes Mixamo; verificar com a frente de animação.

Segunda leva (2026-12-23, 03:04): Drinking, Lifting, Opening,
Standing, Walking_Turn_180 em `~/workspace/user/files/` (nomes
exatos conferidos; nenhum outro arquivo novo). Itens 17+.

17. Truncamento da segunda leva diagnosticado arquivo a arquivo:
    só Opening íntegro. Drinking/Lifting com os 642 objetos
    (faltam só Connections — enxerto sem perda), Standing com
    562/642 (as 24 curvas faltantes são órfãs também na
    referência — sem perda) e Walking_Turn_180 com 422/642,
    faltando curvas conectadas de verdade (LeftLeg Y/Z,
    LeftFoot e LeftToeBase XYZ). `reparar_truncado.py` agora
    neutraliza toda curva enxertada p/ constante no repouso do
    canal e nomeia as conectadas no relatório: sem isso a perna
    esquerda do virar animava com o movimento do Opening e a
    duração esticava p/ 5,23 s (a real é 1,0 s). Clipe reparado
    segue provisório; rebaixar íntegro, sobretudo o
    Walking_Turn_180 (tornozelo esquerdo rígido até lá).
18. `beber_cafe_mixamo` (Drinking, loop fechado 8,87 s): xícara
    na mão esquerda na altura do peito, gole com cabeça p/ trás
    na fase 0,47 (contato declarado, mão em (-0,15, 1,68,
    0,06)), baixa e espera — ritmo p/ a janela do café.
    `levantar_peso_mixamo` (Lifting, 7,20 s): dobra com giro de
    tronco, mão direita pega em (0,19, 0,23, 0,42) na fase 0,20,
    sobe ao peito (y 1,27), segura e devolve até ~0,80.
    `abrir_porta_mixamo` (Opening, 5,23 s): mão direita na
    maçaneta (-0,04, 1,03, 0,45) na fase 0,18, pegada mantida
    até ~0,72 p/ o diretor sincronizar folha/gaveta, pés
    parados. Dedos/slerp do clipe nos três, como na 1ª leva.
19. Standing não é idle em pé: é levantar de assento baixo
    (bacia 0,39 m, cabeça 0,83 -> 1,54 em 2,77 s). Entrou como
    par `levantar_assento_mixamo`/`sentar_assento_mixamo`
    (invertido, segura a pose sentada); a cauda de 0,83 s é só
    assentamento, não ciclo de respiração — idle em pé segue
    pendente de download (Breathing Idle). Estado em
    `personagem.gd`: sentar_assento liga `sentado` sem a
    compensação de queda do assento (a descida já está na raiz
    do clipe; com ela afundava o dobro), levantar_assento e
    virar_180 desligam.
20. `virar_180_mixamo` (Walking_Turn_180, 1,0 s): sem yaw da
    bacia e sem drift de raiz; pose local final igual à inicial,
    então o diretor gira o nó seguindo o perfil `giro`
    (fase -> graus, -2,7 a 177,3) que `montar_assets.py` mede
    do FBX e `info_animacao` agora expõe (loader copia o campo;
    sem isso vinha vazio, pego pelo QA). Raiz avança até ~0,32 m
    no meio da virada: diretor não deve transladar o nó em
    velocidade cheia junto, senão o pé desliza.
21. QA `qa_24h_mixamo`: 64/64 (24 verificações novas: registro,
    contato/boca/maçaneta/objeto baixo, cabeça sobe/desce,
    sentado liga/desliga, pés sem afundar no sentar, giro ~180,
    pose final == inicial, término) + 15 capturas novas em
    tempos diferentes (beber/levantar peso/abrir/levantar
    assento/virar com giro aplicado ao nó) em
    `~/workspace/cinzas-capturas-24h-mixamo/` (33 no total).
    Os 7 clipes da 1ª leva remontados sem mudança de movimento
    (4 idênticos byte a byte; 3 só ganharam campos no
    meta.reparo — 0 curvas enxertadas em dois, 4 órfãs no
    terceiro). Regressão `qa_24h_animacao`: mesmas 6 falhas de
    dedos procedurais já registradas no item 16. JSON agora com
    13 clipes (~1,13 MB). Encenação (props presos à mão, folha
    da porta, giro do nó, assento de 0,39 m) é do diretor em
    mundo/gameplay, intocados nesta frente.

Terceira leva (2026-12-23): Walking_Left_Turn, Stand_To_Sit,
Sitting_Gun_Motion, Stop_Walking, Gathering_Objects em
`~/workspace/user/files/` (nomes exatos conferidos). Itens 22+.

22. Truncamento da terceira leva diagnosticado arquivo a
    arquivo: só Stop_Walking íntegro. Stand_To_Sit e
    Sitting_Gun_Motion com os 642 objetos (faltam só
    Connections — enxerto sem perda). Walking_Left_Turn com
    379/642: curvas das duas pernas inteiras e de 3 dedos da
    mão esquerda não vieram. Gathering_Objects com 324/642:
    pernas, braço esquerdo inteiro e 3 dedos da mão direita
    não vieram. Curvas enxertadas neutralizadas e nomeadas no
    `meta.reparo` de cada clipe, como nas levas anteriores;
    os dois graves seguem provisórios (rebaixar íntegros
    devolve as pernas do mocap).
23. `virar_esquerda_andando_mixamo` (Walking_Left_Turn, 1,18 s,
    curva de ~36° deslocando 1,59 m): sem as pernas do FBX, o
    clipe inteiro deslizaria com perna rígida — entra como
    overlay tronco/braços (`somente_ossos` sem pernas) sobre a
    locomoção procedural, sem yaw da bacia; o diretor gira o
    nó pelo perfil `giro` (negativo = esquerda, -2,9 a -39,1)
    e move o nó junto (perfil de deslocamento no meta).
24. Par `sentar_cadeira_mixamo`/`levantar_cadeira_mixamo`
    (Stand_To_Sit, 2,23 s, invertido p/ levantar): gira o
    quadril, recua 0,46 m e assenta em cadeira ancorada a
    0,51 m (pé no chão medido, tornozelo mínimo y 0,06);
    sentar segura a pose final. Diretor posiciona a cadeira
    atrás do ponto inicial. Diferente do par assento baixo
    (0,39 m) da segunda leva.
25. `sentado_arma_mixamo` (Sitting_Gun_Motion, loop fechado
    4,8 s, capítulo futuro): tronco inclinado p/ frente em
    banco alto ancorado a 0,64 m, mão direita fixa na arma,
    mão esquerda mexe nela com contato declarado na fase
    0,45. Prop/porte e encenação do diretor, como
    andar_rifle.
26. `parar_andar_mixamo` (Stop_Walking íntegro, 3,0 s): entra
    em passo, desacelera deslocando 1,15 m e termina em pé
    parado (perfil no meta p/ o diretor mover o nó
    desacelerando); sem deslocamento de raiz no clipe.
27. `juntar_objetos_mixamo` (Gathering_Objects, 5,97 s): sem
    pernas/braço esquerdo, o clipe inteiro afundaria o pé
    0,52 m — entra como overlay bacia/tronco/braço direito
    sobre a pose agachada procedural (diretor liga
    `agachado` junto). Mão direita pega baixo no contato
    fase 0,22, guarda atrás do corpo e levanta. Novo flag do
    conversor `--escala-raiz-y` (0,74 aqui) amortece a queda
    da raiz: com a queda cheia o tornozelo afundava 0,15 m
    mesmo sobre o agachado (medido no QA, corrigido p/ 0,01);
    QA sintético do conversor agora 36 verificações.
28. Estado em `personagem.gd`: sentar_cadeira/sentado_arma
    ligam `sentado` (compensação de queda do assento não se
    aplica ao sentar_cadeira, a descida já está na raiz);
    levantar_cadeira, virar_esquerda_andando e parar_andar
    desligam.
29. QA `qa_24h_mixamo`: 94/94 (30 verificações novas: registro,
    giro negativo, overlay sem pernas com pernas procedurais
    andando por baixo, cabeça desce/sobe, sentado liga/
    desliga, pés sem afundar, mão esquerda mexe e direita
    fixa na arma, entra em passo e para em pé, mão no chão
    agachado, término) + 18 capturas novas em tempos
    diferentes em `~/workspace/cinzas-capturas-24h-mixamo/`
    (51 no total). Os 13 clipes anteriores remontados
    idênticos byte a byte. Regressão `qa_24h_animacao`:
    70/70 (as 6 falhas de dedos do item 16/21 não aparecem
    mais). JSON agora com 19 clipes (~1,54 MB). Encenação
    (giro/deslocamento do nó, cadeira atrás, banco de 0,64 m
    e prop da arma, desaceleração do nó, `agachado` junto e
    objetos no chão) é do diretor em mundo/gameplay,
    intocados nesta frente.

Quarta leva (2026-12-23): Sitting_Talking_2, Talking_On_Phone
e Lifting_Object em `~/workspace/user/files/` (nomes exatos
conferidos; Lifting_Object chegou junto e entrou também).
Itens 30+.

30. Truncamento da quarta leva diagnosticado arquivo a
    arquivo: Sitting_Talking_2 íntegro. Talking_On_Phone com
    os 642 objetos (faltam só Connections — enxerto sem
    perda) e Lifting_Object com 638/642, curvas todas
    presentes (enxerto sem perda). Nenhum clipe provisório
    nesta leva.
31. `sentado_conversando_mesa_mixamo` (Sitting_Talking_2,
    loop fechado de 44,05 s, costura maior diferença
    0,002 rad): conversa sentado com gesto de mão contínuo
    (desvio medido 0,23 m mão direita, 0,19 m esquerda) sem
    repetir a cada poucos segundos — janta/conversa longa.
    Âncora de assento 0,53 m como sentar_rindo_mesa.
    `sentado_conversando_sofa_mixamo` é variante sem
    duplicar os 297 quadros no JSON: o loader clona a base
    deslocando a raiz Y −0,06 (âncora 0,47 m; cabeça medida
    1,07 → 1,01). Boca nova `"falando"` em `personagem.gd`
    (frases com pausa p/ ouvir, envelope lento irregular ×
    sílaba rápida; diretor pode somar `falando` por cima p/
    sincronizar com a fala). Nos clipes longos de conversa
    o eps de redução sobe p/ 0,035 rad (2°): 297 quadros/
    ~418 KB contra 416/~586 KB no eps padrão.
32. `falando_celular_mixamo` (Talking_On_Phone, loop fechado
    de 38,83 s, costura 0,000 rad): em pé, mão direita sobe
    ao ouvido (contato declarado fase 0,15, mão em (0,15,
    1,48, 0,11) p/ o diretor prender o prop do celular ao
    pulso_d; distância mão–cabeça medida 0,23 m), esquerda
    gesticula (desvio 0,32 m), pés remexem no lugar sem
    deslocar nem afundar, boca `"falando"`. Na captura a
    mão lê ao lado da cabeça, mas o skinning da mão/
    antebraço Mint estica nessa pose — limite do corpo, não
    do clipe; conferir no aparelho.
33. `levantar_objeto_mixamo` (Lifting_Object, 11,5 s):
    levantar com as DUAS mãos (caixa/mochila), diferente do
    levantar_peso de uma mão só. Dobra e pega baixo (contato
    fase 0,13, mão_e em (−0,03, 0,28, 0,33); prop entre as
    mãos é encenação do diretor), carrega, pousa de novo
    (~fase 0,69) e termina em pé. Estado: sentado_
    conversando_* liga `sentado`; falando_celular e
    levantar_objeto desligam.
34. Conversor otimizado p/ clipe longo (44 s levava ~112 s):
    cache FK por (modelo, tempo), curvas em arrays numpy
    (`searchsorted` reconvertia a lista de ~1.300 chaves a
    cada chamada) e parser pulando arrays de geometria/skin.
    QA sintético segue 36/36; remontagem completa dos 23
    clipes em ~89 s. Dos 19 clipes anteriores, 18 remontados
    idênticos; `juntar_objetos` saiu com 109 quadros contra
    110 (diferenças < 0,0001, arredondamento na fronteira —
    movimento dentro do eps, QA cobre). QA `qa_24h_mixamo`:
    121/121 (27 verificações novas: registro, gesto das duas
    mãos, costura do loop de 44 s, variante sofa 0,06 m
    abaixo, mão no ouvido, boca falando, sentado liga/
    desliga, pés sem afundar, duas mãos no objeto baixo,
    término) + 12 capturas novas em tempos diferentes em
    `~/workspace/cinzas-capturas-24h-mixamo/` (63 no total).
    Regressão `qa_24h_animacao`: 70/70. JSON agora com 23
    clipes (~2,63 MB). Encenação (cadeira/
    sofá nas âncoras, prop do celular no pulso_d, objeto
    entre as mãos) é do diretor em mundo/gameplay, intocados
    nesta frente.
