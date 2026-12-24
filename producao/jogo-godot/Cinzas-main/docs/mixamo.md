# Mixamo em "Cinzas de Aracaju" — avaliação, licença, acesso e integração proposta

Data: 2026-12-23. Nada foi publicado; roteiro/falas e
`mundo.gd`/`gameplay.gd` intactos (`personagem.gd` editado na
integração). Entregas: este doc, `docs/ferramentas/mixamo/`
(conversor + reparo de truncado + montagem + QA + mapa de ossos),
`assets/animacoes_mixamo.json` e `docs/atualizacoes-24h-mixamo.md`.

**Estado atual (2026-12-23, depois dos arquivos do usuário):**
11 FBX baixados por ele convertidos e integrados — 13 clipes em
`assets/animacoes_mixamo.json`, chamáveis por
`tocar_animacao(nome)` / `info_animacao(nome)`:
`sentar_rindo_mesa_mixamo`, `sentar_rindo_sofa_mixamo` (loop
8,33 s), `correr_mixamo` (loop 0,70 s, 4,51 m/s na duração
original), `comecar_andar_mixamo` (2,93 s, desloca 1,89 m
acelerando — perfil no meta), `andar_rifle_mixamo` (loop 3,37 s,
1,22 m/s), `pegar_objeto_mixamo` (3,42 s, contato fase 0,30, mão
em (0,08, 1,30, 0,60)) e `pegar_chao_mixamo` (4,78 s recortado de
9,55 s, contato fase 0,30, mão em (0,10, 0,40, 0,37)).
Segunda leva (Drinking/Lifting/Opening/Standing/Walking_Turn_180):
`beber_cafe_mixamo` (loop 8,87 s, xícara na mão esquerda, gole
fase 0,47), `levantar_peso_mixamo` (7,20 s, contato fase 0,20,
mão em (0,19, 0,23, 0,42)), `abrir_porta_mixamo` (5,23 s,
maçaneta fase 0,18 em (-0,04, 1,03, 0,45), pegada até ~0,72),
`levantar_assento_mixamo` + `sentar_assento_mixamo` (2,77 s,
assento implícito ~0,39 m — o "Standing" é levantar, não idle;
idle em pé segue pendente) e `virar_180_mixamo` (1,0 s, sem yaw
da bacia; `info_animacao` expõe `giro` p/ o diretor girar o nó).
Calibração aprovada numericamente (frente/espelho/contato no
chão); sete FBX vieram truncados e foram enxertados de um
íntegro (`reparar_truncado.py`, curvas enxertadas neutralizadas
no repouso — perda só no tornozelo esquerdo do virar_180) —
rebaixar íntegros quando der, sobretudo o Walking_Turn_180.
O que falta é encenação no gameplay/diretor (seção 7) e o
veredito no iPhone.
As seções 1-6 abaixo são a avaliação original, mantidas como
registro; onde divergirem do estado atual, vale este bloco e a
seção 7.

**Resposta curta: sim, dá.** As animações prontas do Mixamo podem ser
adaptadas ("modeladas") para cada situação do jogo: o conversor desta
frente transforma o FBX do Mixamo em quadros-chave no formato que
`personagem.gd` já usa (pose por osso + raiz), então elas entram no
mesmo sistema de blend/crossfade/facial que já existe — sem trocar o
rig Mint, sem AnimationPlayer, sem refazer skinning. O único bloqueio
é o download: ele exige login Adobe no site do Mixamo, que só o
usuário pode fazer (lista exata no fim deste doc). Nenhum arquivo
Mixamo real foi baixado ou convertido ainda; o conversor foi validado
com QA numérico sintético (35 verificações, ver abaixo).

## 1. Licença (fontes Adobe, consultadas em 2026-12-23)

- **Uso comercial em jogo: permitido, sem royalties e sem assinatura.**
  O FAQ oficial da Adobe diz que o Mixamo é gratuito para quem tem
  Adobe ID, não exige Creative Cloud, e que personagens e animações
  podem ser usados "royalty free for personal, commercial, and
  non-profit projects", incluindo "Create video games":
  https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html
- **Atribuição: não exigida.** O FAQ de licenciamento fixado na
  comunidade Adobe (post da equipe Mixamo) diz que crédito a
  Adobe/Mixamo/Fuse é opcional:
  https://community.adobe.com/questions-696/mixamo-faq-licensing-royalties-ownership-eula-and-tos-589400
- **Redistribuição dos arquivos crus: proibida.** O mesmo FAQ lista
  como proibido: pacotes de assets/templates/blueprints que
  redistribuam os arquivos crus de personagem/animação, pacotes para
  lojas de assets e "any type of free distribution of character or
  animation raw files". Colaboração em equipe é permitida (quem é do
  projeto pode acessar os arquivos); distribuir para clientes ou
  não-membros, não.
- **Treinar IA/ML com o conteúdo: proibido.** Os Termos Adicionais do
  Mixamo (vigentes desde 2021-06-23), seção 1, proíbem usar o serviço
  ou qualquer conteúdo/dado/saída dele para criar, treinar, testar ou
  melhorar sistemas de ML/IA:
  https://wwwimages2.adobe.com/content/dam/cc/en/legal/servicetou/Mixamo-Addl-Terms-en_US-20210623.pdf
  Converter os clipes com script determinístico para usar no jogo é
  uso no projeto, não treinamento; mesmo assim, os arquivos e os
  JSONs derivados **não** devem virar dataset nem ser usados para
  treinar/testar modelo nenhum.
- Restrições de conta do FAQ oficial: não funciona com Enterprise/
  Federated ID nem com código de país da China. Biblioteca e
  auto-rigger são só para humanoides bípedes (o elenco do jogo é).

### O que isso significa para este projeto (leitura prática, não parecer jurídico)

1. Usar as animações **dentro do jogo** (inclusive comercial) é o uso
   previsto e permitido. Converter FBX → JSON de quadros-chave não
   muda a natureza do dado: o JSON continua sendo o dado de animação
   embutido no jogo, como qualquer asset de qualquer jogo.
2. O que **não** pode: publicar os FBX crus, nem os JSONs como pacote
   de animações reutilizável, nem deixar o repositório público com os
   clipes extraíveis como produto. O repositório "Cinzas" é privado e
   o acesso é do próprio usuário (dono do projeto/equipe) — manter
   assim enquanto houver dado Mixamo nele. Se um dia o jogo for
   distribuído, distribuir o jogo (não os clipes separados).
3. Guardar os FBX originais fora do repositório (pasta local/Drive do
   usuário) e commitar só o JSON convertido que o jogo carrega,
   reduzindo a superfície de redistribuição acidental.
4. Crédito nos créditos do jogo é opcional; uma linha "Animações:
   Mixamo (Adobe)" é cortesia barata e evita dúvida futura.

## 2. Acesso: onde trava

- A conta Adobe conectada ao Muse foi verificada (`status:
  connected`), mas o connector Adobe **não tem nenhuma operação
  Mixamo** (a lista de comandos é Creative Cloud/Express/Fonts/
  Photoshop/Lightroom/PDF). Conectar a Adobe ao Muse não dá acesso à
  biblioteca do Mixamo nem baixa animação.
- O download no Mixamo exige login com Adobe ID no próprio site
  (a ajuda oficial manda "Visit Mixamo.com and log in with your Adobe
  ID": https://helpx.adobe.com/creative-cloud/help/mixamo-rigging-animation.html).
  Sem login não há download legal dos FBX, e esta frente não pediu
  nem deve pedir credenciais. Sites de terceiros que repostam clipes
  Mixamo seriam justamente a redistribuição proibida — não usar.
- **Bloqueio exato:** falta o usuário, logado com o Adobe ID dele em
  mixamo.com, baixar os FBX da lista da seção 5 e entregar os
  arquivos (anexo na conversa ou Google Drive já conectado). A partir
  daí a conversão é automática com a ferramenta desta frente.

## 3. Como a adaptação funciona (o que já está pronto)

`docs/ferramentas/mixamo/mixamo_para_mint.py` (Python + numpy, sem
Blender):

1. Lê FBX binário (7.4/7.5) ou ASCII, sem skin: hierarquia,
   PreRotation/Lcl Rotation/Lcl Translation e curvas de animação.
2. Calcula rotação/posição mundial de cada osso Mixamo no repouso
   (T-pose) e em cada frame amostrado a 30 fps.
3. Retarget por delta mundial com alinhamento de repouso: o Mint tem
   braços ao lado do corpo (A-pose assada no conversor Mint) e o
   Mixamo tem T-pose; o alinhamento faz o idle do Mixamo virar pose
   ~zero no Mint (a pose base que `personagem.gd` espera), em vez de
   braço atravessando o corpo.
4. Espelha o eixo X na conversão: no FBX típico a esquerda é +X; no
   personagem, frente é +Z e esquerdo é −X. A frente do FBX é
   detectada pela direção do dedo do pé no repouso.
5. Colapsa os ossos que o Mint não tem (mapa completo em
   `docs/ferramentas/mixamo/mapeamento.json`, 35 ossos):
   Spine+Spine1+Spine2 → `tronco`; Neck+Head → `cabeca`;
   clavícula (Shoulder) → `ombro_e/d`; ToeBase → `tornozelo_e/d`
   (a flexão do dedo do pé se perde); segmento 3 dos dedos é
   descartado (Mint tem 2 por dedo).
6. Raiz = deslocamento do Hips escalado para a bacia Mint (0,99 m),
   com opções: `--achatar-raiz-y` (locomoção/escada: quem sobe é o
   nó do player, a raiz guarda só o balanço), remoção de drift em
   loop, `--altura-assento` (reancora sentar na altura do sofá/mesa
   da casa), `--sem-yaw-bacia` (turn: quem gira é o nó),
   `--inverter` (sentar vira levantar, deitar vira levantar),
   `--somente-ossos` (máscara: conversa só tronco/braços/cabeça,
   pernas continuam procedurais).
7. Redução de quadros com erro limitado (padrão 0,012 rad /
   0,003 m): um clipe de 30 fps vira dezenas de quadros-chave, não
   centenas; `--eps 0` mantém 30 fps cheio.
8. Saída JSON no formato de `_definir_anims`: `{nome, dur, loop,
   segura, quadros: [[fase, {osso: [x,y,z]}, [raiz]], ...]}` —
   euler YXZ em radianos (ordem do `Quaternion.from_euler`), fases
   0..1 monotônicas, último quadro = primeiro em loop, como as
   animações atuais.

### QA numérico (`qa_mixamo.py`, 35 verificações, todas passando)

Sem arquivo real (bloqueio da seção 2), o QA usa esqueleto sintético
em T-pose (frente +Z, esquerda +X, cm) com poses conhecidas e
confere por FK nas juntas Mint: idle → pose ~zero (maior euler
0,122 rad, que é a inclinação de repouso do braço Mint); T-pose →
braço horizontal para −X; cotovelo flexionado 90° → antebraço para
+Z (frente); sentado → coxa para frente, canela para baixo, raiz
y = −0,4455 m para queda de 45 cm; tronco +30° somando as 3
espinhas com cabeça compensando; cabeça virando para a esquerda dele
(rosto para −X); loop de caminhada sem drift de raiz e com
decimação; `--inverter`, `--somente-ossos`, `--altura-assento`;
FBX ASCII e binário 7400/7500 ponta a ponta (braço desce, raiz
escala cm→m, dedos ausentes reportados).

**Limite honesto:** o QA prova a matemática e o parser contra
fixtures construídas aqui; ele não prova um FBX real do Mixamo
(ordem de euler/PreRotation reais, nomes exatos). A primeira
conversão real precisa da calibração da seção 6 antes de qualquer
clipe entrar no jogo. Também não prova qualidade visual no iPhone —
isso continua sendo o teste do usuário no aparelho.

## 4. Integração proposta (não executada; frentes ativas intocadas)

Quando os FBX chegarem e forem convertidos para
`assets/animacoes_mixamo.json` (um JSON com vários clipes), a frente
de animação liga assim, sem mudar a arquitetura:

1. Em `personagem.gd`, um loader pequeno que lê o JSON uma vez
   (cache estático, como `corpo_mint.gd` faz com os modelos) e funde
   os clipes em `_anims` convertendo `[x,y,z]` para `Vector3`.
   Nomes com sufixo `_mixamo` (ex.: `caminhar_mixamo`) para não
   colidir com as animações procedurais atuais; o diretor escolhe.
2. `tocar_animacao("sentar_sofa_mixamo")` já ganha crossfade,
   antecipação de peso, camada facial/fala por cima e LOD de
   animação, porque tudo isso opera sobre a pose resultante.
3. Dedos: hoje `_fechar_dedos` roda depois da pose e sobrescreve os
   dedos. Para os dedos do Mixamo valerem, a integração precisa de
   uma flag (ex.: clipe com `"dedos": true` pula o `_fechar_dedos`
   enquanto `_anim_peso` estiver alto, ou mistura). Sem isso, os
   dedos continuam procedurais — aceitável na primeira rodada.
4. Locomoção do player: **não** trocar de cara. A caminhada/corrida
   procedural é casada com a velocidade (pé não desliza em média) e
   responde a lateral/ré/curva/terreno. Clipe Mixamo de walk/run
   entra primeiro em NPC/diretor/cutscene; no player, só depois de
   casar velocidade do clipe com `velocidade_visual` e comparar no
   aparelho. O mesmo vale para escada (o player já alimenta
   inclinação de terreno) e escalada (`definir_escalada` é pose por
   progresso do player; clipe serve NPC/cutscene).
5. Situações com contato (xícara na mão, abraço a dois, sentar no
   sofá/mesa da casa): o clipe dá o corpo; o contato continua sendo
   encenação do diretor (posição do prop em `pulso_d`, distância
   entre personagens, `--altura-assento` com a altura real do móvel).
   Mixamo não resolve IK de mão/pé — o limite atual continua.

## 5. Lista para o usuário baixar (quando puder, sem pressa)

Em mixamo.com, logado com o Adobe ID dele, aba **Animations**.
Personagem padrão qualquer (X Bot/Y Bot) — **não** precisa subir o
modelo do jogo. Para cada animação, botão **Download** com:

- Format: **FBX Binary (.fbx)**
- Skin: **Without Skin**
- Frames per Second: **30**
- Keyframe Reduction: **none**
- **In Place**: marcado onde a tabela diz "sim" (locomoção/escada/
  conversa em pé); nos demais, tanto faz — o conversor trata a raiz.
- Overdrive e Character Arm-Space: padrão (não mexer).

Os nomes abaixo são termos de busca da biblioteca; se o nome exato
diferir, vale o clipe equivalente que ele achar bonito no preview.
Um arquivo por linha; pode baixar em lotes e mandar os .fbx na
conversa ou pelo Google Drive.

| # | Situação no jogo | Buscar no Mixamo | In Place | Uso no conversor |
|---|---|---|---|---|
| 1 | Idle em pé | Breathing Idle (ou Standing Idle) | sim | `--loop` |
| 2 | Caminhar | Walking | sim | `--loop --achatar-raiz-y` |
| 3 | Correr | Running | sim | `--loop --achatar-raiz-y` |
| 4 | Sentar (sofá e mesa) | Standing To Sitting (ou Sitting) | não | `--segura --altura-assento 0.47` (sofá) / `0.53` (mesa), mesmo arquivo |
| 5 | Levantar do sofá/mesa | Sit To Stand (ou Standing Up) | não | direto; se não achar, `--inverter` no nº 4 |
| 6 | Sentado conversando (mesa/sofa) | Sitting Talking | sim | `--loop --somente-ossos tronco,cabeca,ombro_e,ombro_d,cotovelo_e,cotovelo_d,pulso_e,pulso_d` |
| 7 | Pegar objeto | Picking Up (ou Pick Up Object) | não | direto |
| 8 | Beber café | Drinking (buscar "drink") | sim | `--loop` ou direto |
| 9 | Abraço | Hugging | não | `--segura` |
| 10 | Deitar | Lying Down | não | `--segura` |
| 11 | Levantar da cama/chão | Getting Up (ou Stand Up) | não | direto; ou `--inverter` no nº 10 |
| 12 | Conversa em pé (gestos) | Talking (ou Standing Talking) | sim | `--loop --somente-ossos` (mesma máscara do nº 6) |
| 13 | Subir escada | Climbing Stairs | sim, se houver | `--loop --achatar-raiz-y` |
| 14 | Descer escada | Descending Stairs (ou Walking Down Stairs) | sim, se houver | `--loop --achatar-raiz-y` |
| 15 | Virar (90/180) | Standing Turn (ou Turn) | sim | `--sem-yaw-bacia` se o nó girar junto |
| 16 | Agachar parado | Crouching Idle | sim | `--loop --segura` |
| 17 | Escalar (escada de mão/parede) | Climbing Ladder (ou Climbing) | sim, se houver | `--loop --achatar-raiz-y` |

Opcionais, se ele quiser aproveitar a viagem: Eating, Talking On
Phone, Opening Door, Pushing, Injured Walking (mancar), Sad Idle,
Crouch Walk (andar agachado), Falling (queda). Mesmas configurações.

## 6. Calibração com o primeiro arquivo real (antes de usar no jogo)

1. Converter o idle (nº 1) e conferir o relatório: altura do Hips,
   ossos ausentes (esperado: nenhum; dedos vêm no FBX sem skin),
   raiz y perto de 0.
2. Conferir numericamente: pose média perto de zero, braços ao lado
   (ombro z pequeno), cabeça para frente. Se esquerda/direita sair
   trocado, reconverter com `--sem-espelho`; se a frente sair
   invertida, `--frente -z`/`+z`.
3. Converter caminhar e sentar; conferir quadril/joelho e raiz y do
   sentar contra as alturas atuais (`sentar_sofa` raiz −0,52,
   `sentar_mesa` −0,46).
4. Só então a frente de animação integra (seção 4) e o usuário julga
   no iPhone, no mesmo enquadramento dos prints dele. Clipe bonito
   no preview do Mixamo não garante contato certo com o sofá/mesa/
   xícara da casa — isso é ajuste de encenação, não do clipe.

## 7. Integração executada e o que falta encenar

Executado em `personagem.gd` (sem tocar `gameplay.gd`/`mundo.gd`):
loader com cache estático fundindo `*_mixamo` em `_anims`,
interpolação/mistura por quaternion nos clipes Mixamo (euler
enrolado perto do gimbal não torce o membro), dedos do clipe por
cima do procedural, boca "rindo", `sentar_rindo_*` ligando
`sentado`, locomoção desligando `sentado`, `info_animacao(nome)`
com dur/loop/contato. QA 40/40 em
`docs/ferramentas/qa_24h_mixamo.gd`; capturas em
`~/workspace/cinzas-capturas-24h-mixamo/`.

Pendente de encenação (frente casa/gameplay, quando liberar):

1. **Pegar/examinar os 10 objetos:** no `match _inspecao_tipo` do
   gameplay, o caso padrão (`inspecionar_objeto`) pode tocar
   `pegar_objeto_mixamo` p/ objeto alto (prateleira/mesa, contato
   mão a 1,30 m e 0,60 m à frente) ou `pegar_chao_mixamo` p/
   objeto baixo (contato a 0,40 m), conforme a altura do objeto;
   tipos especiais (violão, papagaio, foto, xícara, janela) seguem
   com as animações próprias. A peça deve ir p/ `pulso_d` na fase
   de contato (`info_animacao(nome)["contato"]`) e o ponto de
   exame atual (frente do peito, 1,28 m) casa com o fim dos dois
   clipes (mão a ~1,20 m). `pegar_chao_mixamo` é lento (4,78 s):
   tocar com duração ~3,2 s se a micro-cutscene pedir.
2. **Janta/conversa:** NPC sentado pode alternar
   `sentar_rindo_mesa_mixamo` (ou `_sofa_`) nos momentos de risada;
   ele já liga `sentado` e a boca pulsa. Não usar junto com
   `comer` no mesmo personagem (corpo inteiro); alternar.
3. **Correr/começar a andar:** clipes de diretor/NPC. Casar a
   velocidade do nó com a do clipe esticando a duração
   (`tocar_animacao("correr_mixamo", 1.0)` ≈ 3,16 m/s);
   `comecar_andar_mixamo` desloca 1,89 m acelerando (perfil de
   deslocamento por fase no meta do JSON) e termina em passo,
   pronto p/ crossfade p/ `caminhar`. Locomoção do player continua
   procedural.
4. **Rifle:** `andar_rifle_mixamo` + prop em `pulso_d` pelo
   gameplay (`definir_arma_porte("espingarda")` só posa os braços
   no idle/locomoção; durante o clipe quem manda é o clipe, e o
   alinhamento do prop com a mão esquerda no guarda-mão é ajuste
   de encenação do capítulo futuro).
5. **Rebaixar íntegros** Start_Walking/Picking_Up_Object/
   Picking_Up quando der e rodar `montar_assets.py` de novo; o
   enxerto é provisório (embora validado). Chegaram também
   Drinking/Lifting/Opening/Standing/Walking_Turn_180 em
   `~/workspace/user/files/` — ainda não convertidos.
