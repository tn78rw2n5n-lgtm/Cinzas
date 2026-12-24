# Atualizações 24h — Onda 8 casa/rua/otimização (2026-12-23)

Continuação da onda 7: otimização primeiro, detalhe novo só
fundido/flat reusando texturas CC0 já no repo (mármore,
granito, veludo, couro, metal, pedra, deck), zero luz nova e
nenhum asset novo. Uma passada pós-fusão
(`_otimizacao_onda8`, depois de `_otimizacao_onda7`) aperta a
faixa mais um degrau, desliga sombra de peça <1,4 m, deduplica
material de superfície de `ArrayMesh` (a onda 7 só deduplicou
`material_override`), desliga GI onde não há GI no Mobile,
poda `Node3D` vazio que sobrou das fusões e o vento das copas
passa a atualizar metade por quadro. Só `scripts/mundo.gd` +
este documento. Roteiro/falas intactos; âncoras preservadas
(spawn `(0, 0.1, -11)`, mesa `(3.1, 0, -13.4)`, janela ampla
`(1.4, 4.7, -7)`); continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Otimização (pós-fusão, contagem do harness)
1. Faixa de visibilidade mais um degrau no miúdo/médio em 449
   meshes: interior casa/mercado miúdo (<1,1 m) some a 22 m,
   médio (<2,6 m) a 30 m; quintal 26/38 m; rua 34/56 m;
   estrutura (70/115 m) e praça do farol intocadas. Faixa
   média dos meshes visíveis: 64,8 → 62,8 m.
2. Sombra projetada desligada em mais 23 meshes (peça <1,4 m
   e flat <6 cm, exceto raio de 5,5 m do plafon da sala).
   Projetando sombra entre os visíveis: 376 → 356 (−20, já
   contando o detalhe novo).
3. Material de superfície de `ArrayMesh` idêntico
   deduplicado: 23 trocas para a instância canônica (mesma
   assinatura completa da onda 7; emissivo/transparente
   fora). Materiais de superfície únicos entre visíveis:
   71 → 48.
4. GI desligado em 628 meshes de interior/quintal/miúdo
   (Mobile não tem SDFGI/VoxelGI e não há lightmap na cena;
   estrutura grande de rua/praça mantém). `gi_mode` ligado
   entre visíveis: 981 → 536.
5. `lod_bias` 0,55 em 321 meshes miúdos (<1,4 m): modelo
   importado com LOD troca mais cedo; malha sem LOD ignora.
6. MultiMesh: faixa apertada em 156 lotes e GI desligado em
   156 lotes, pela AABB do lote.
7. Poda de 888 `Node3D` puros vazios (sobra das fusões: sem
   filho, sem script, sem grupo, sem nome de âncora e fora de
   qualquer lista/dicionário referenciado do mundo — copas,
   vento, vizinhos, aves, portas, tráfego, ondas 2–8 etc.).
   Nós totais do mundo: 5.921 → 5.068 (−853, já com o
   detalhe novo); vazios: 1.101 → 259.
8. Vento das copas: metade das 59 copas por quadro,
   alternando, com ângulo por tempo absoluto (sem deriva) —
   metade do custo de CPU do vento por quadro.
9. Áudio 3D: 1 emissor sem teto ganhou `max_distance` 45 m.
10. Exclusões da passada iguais às das fusões/onda 7:
    personagem/vizinho/cachorro/itens/loot/porta/rádio/
    animados e feixes não são tocados; nada muda de lugar,
    colisão ou cor — só faixa, sombra, GI, LOD e instância
    de recurso. Zero luz nova (omnis visíveis continuam 63,
    fade da onda 7 intacto em 68/68).

### Casa (flat/fundido, rota livre, sem luz nova)
11. Quadro de mármore CC0 na parede leste da sala (flat,
    alto) com miolo emissivo azul de vidro; no depois, o
    mesmo quadro caído no chão da sala.
12. Prateleira de granito CC0 na cozinha (parede leste, sul
    do relógio da onda 6) com 2 potes fundidos.
13. Painel de couro CC0 no quarto 3 (parede sul, flat) com
    faixa emissiva azul.
14. Prateleira de granito CC0 no banheiro sobre os ganchos
    da onda 7, com 3 frascos fundidos.
15. Painel de veludo CC0 no corredor superior (flat, sobre o
    rodapé da onda 7) e tapete de couro CC0 rente no estar
    superior (oeste, fora da rota da janela ampla/sacada)
    com faixa azul costurada emissiva; no depois, tapete
    enrolado.
16. Prateleira alta de metal azul CC0 na garagem (parede
    oeste, norte do painel de deck da onda 7) com 2 caixas.
17. Sino de vento na sacada (leste do móbile da onda 7)
    balançando em pêndulo (animação medida no QA em tempo
    real, só antes, sem colisão).

### Quintal e rua viva
18. Cachepô de metal azul CC0 junto ao muro oeste do quintal
    (longe do banco/vizinho da onda 6 e da rota do portão),
    planta, faixa azul emissiva e colisão alta — QA empurrou
    e bloqueou; no depois, cachepô amassado.
19. Banco de pedra CC0 com assento de deck na calçada norte
    (oeste, fora da faixa z=11,1), 2 almofadas, faixa azul
    emissiva e colisão — QA empurrou e bloqueou; no depois,
    banco quebrado.
20. Floreira de metal azul CC0 na calçada sul (centro-leste,
    fora da faixa z=0,9, oeste do paraciclo da onda 6),
    3 plantas, faixa azul emissiva e colisão — QA empurrou e
    bloqueou; as calçadas continuam andáveis; no depois,
    floreira tombada.
21. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa curta (50/65/50/85 m); 3 colisões novas
    nomeadas, todas fora das rotas do QA.
22. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 4, com métricas de mesh/sombra/material/GI/nó/luz),
Godot 4.3 headless `--fixed-fps 60` para física e
Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9, analógico
0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`. A
cópia rodou sem nenhum `.jpg` em `assets/texturas_cc0/` (só
`.b64.txt`).

- **Base antes da onda 8** (mesmo harness, código da onda 7):
  14/14 PASS; nós na caixa da casa 2.271, meshes visíveis na
  caixa 318, omnis visíveis 63; mundo: 981 meshes visíveis,
  124 MultiMesh visíveis, 376 projetando sombra, 424
  materiais override únicos, 71 materiais de superfície
  únicos, faixa média 64,8 m, GI ligado em 981, 5.921 nós
  totais (1.101 vazios), 0 erros de script.
- **QA onda 8: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→topo→
  estar→janela ampla (dist=2,31 m); sacada alcançável e
  grades da frente/oeste/leste segurando; quarto superior;
  mesa bloqueia; quintal alcançável; portão fechado bloqueia;
  garagem até 1,08 m da bancada; calçadas sul e norte
  andáveis de ponta a ponta; empurrões de 3 s bloqueando no
  cachepô do quintal e no banco/floreira das calçadas; sino
  da sacada balançando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 994 (+13 do
  detalhe novo), na caixa da casa 326 (+8), MultiMesh
  visíveis 125, projetando sombra 356 (−20), materiais de
  superfície únicos 48 (−23), materiais override únicos 429
  (+5, os CC0 do detalhe novo), faixa média 62,8 m (−1,9 m),
  GI ligado 536 (−445), nós totais 5.068 (−853), vazios 259,
  omnis visíveis 63 (zero luz nova). `montar()` mediu
  18,8 s na base e 19,4 s depois na VM sob carga de outras
  frentes — número contaminado, não é medição do aparelho
  nem prova de regressão.
- **Regressões pegas e corrigidas no caminho**: a primeira
  poda libertou nós ainda referenciados — copas fundidas em
  MultiMesh (o `_process` ainda gira o nó) e itens de vento
  guardados como dicionário em `_vento_itens` — gerando
  spam de "cast de objeto livre" e abortando o `_process`
  (sino parado e rota da sacada falhando naquela rodada). A
  poda passou a proteger qualquer nó em lista/dicionário do
  mundo; rodada final com 0 erros e 18/18.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa8/`
  (12 vistas do harness a 854×480: sala, hall, estar
  superior, janela do café, sacada, quarto superior, cozinha,
  quintal, garagem, rua viva, fachada e calçada norte;
  conferidas sala/quintal/calçada norte, sem peça flutuando).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo
  o teste no aparelho. Física e capturas são da VM
  (llvmpipe), com a VM sob carga de outras frentes. Ganho de
  FPS/calor no aparelho não foi medido aqui: o que foi
  medido é contagem de sombra/material/faixa/GI/nó.
- Faixa mais curta pode mostrar surgimento (pop) de miúdo de
  interior a ~22 m e de detalhe médio de rua a ~56 m, com
  margem de histerese de 2–6 m; estrutura grande da casa/rua
  fica até 70/115 m e a praça do farol não foi tocada.
- Peça de rua/quintal <1,4 m não projeta mais sombra do sol
  — contato assado segura o volume, mas é troca visual
  consciente por passe de sombra mais leve.
- GI desligado em interior/miúdo parte do fato atual (sem
  SDFGI/VoxelGI no Mobile, sem lightmap na cena); se um dia
  houver bake de lightmap, a estrutura grande manteve o GI e
  o miúdo precisaria ser revisto.
- Tetos de decal/partícula/rótulo/sombra dupla-face já
  estavam aplicados ou não existiam na cena (0 mudanças
  nesta onda — código da passada cobre, sem item contado).
- O sino é geometria simples (3 sininhos) sem reação ao
  jogador; banco/floreira/cachepô reusam rotinas e texturas
  existentes, sem interação nova.
