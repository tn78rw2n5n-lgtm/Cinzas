# Atualizações 24h — Onda 9 casa/rua/otimização (2026-12-23)

Continuação da onda 8: otimização primeiro, detalhe novo só
fundido/flat reusando materiais CC0 já cacheados pelas ondas
6–8 (mesmos parâmetros = mesma instância de material; jeans,
deck, couro, granito, pedra e metal azul), zero luz nova e
nenhum asset novo. Uma passada pós-fusão
(`_otimizacao_onda9`, depois de `_otimizacao_onda8`) desliga
o GI fora da praça do farol, aperta faixa e margem de
histerese mais um degrau, desliga sombra de peça <1,8 m,
antecipa LOD do miúdo/médio e poda o vazio que sobrou das
fusões do detalhe novo. Os updates animados das ondas 2–9
passam a alternar metade por quadro (tempo absoluto, sem
deriva). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; âncoras preservadas
(spawn `(0, 0.1, -11)`, mesa `(3.1, 0, -13.4)`, janela ampla
`(1.4, 4.7, -7)`); continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Otimização (pós-fusão, contagem do harness)
1. GI desligado em mais 342 meshes fora da praça (a onda 8
   manteve a estrutura grande da rua; sem SDFGI/VoxelGI no
   Mobile e sem lightmap na cena, era só custo de estado —
   a praça do farol mantém o GI para um bake futuro).
   `gi_mode` ligado entre visíveis: 536 → 262 (o restante é
   praça + exclusões: personagem/vizinho/itens/animados).
2. Faixa de visibilidade mais um degrau no miúdo/médio em
   462 meshes: interior casa/mercado miúdo (<1,1 m) some a
   20 m, médio (<2,6 m) a 28 m; quintal 24/35 m; rua
   31/52 m; estrutura (70/115 m) e praça intocadas. Faixa
   média dos meshes visíveis: 62,8 → 61,9 m.
3. Margem de histerese da faixa apertada em 973 meshes
   (clamp de 6% da faixa, entre 1,2 e 3 m; antes 12%,
   entre 2 e 6 m): o ponto de surgimento não muda, o
   desenho além da faixa encolhe. MultiMesh: 157 faixas e
   157 margens apertadas pela AABB do lote.
4. Sombra projetada desligada em mais 24 meshes (peça
   <1,8 m e flat <9 cm, exceto raio de 5,5 m do plafon da
   sala e a praça). Projetando sombra entre os visíveis:
   356 → 343 (−13, já contando o detalhe novo).
5. `lod_bias` antecipado em 474 meshes: miúdo (<1,4 m)
   0,45, médio (<2,6 m) 0,7; modelo importado com LOD
   troca mais cedo, malha sem LOD ignora. Meshes visíveis
   com `lod_bias` <1: 229 → 340.
6. Rótulo 3D com faixa mais curta em 10 (interior 24 m,
   rua 48 m), partícula em 10 (interior/quintal 26 m, rua
   48 m) e áudio 3D com teto por zona em 1 emissor
   (interior/quintal 32 m, rua 42 m).
7. Poda de 6 `Node3D` puros vazios que sobraram das fusões
   do detalhe novo (mesma proteção da onda 8 + `_onda9`).
   Nós totais do mundo: 5.068 → 5.085 (+17, já com o
   detalhe novo); vazios: 213 → 207.
8. Updates animados das ondas 2–9: metade por quadro,
   alternando (pares/ímpares), com ângulo/posição por
   tempo absoluto — sem deriva e sem salto, metade do
   custo de CPU dessas animações por quadro. O vento das
   copas da onda 8 continua como estava.
9. Exclusões da passada iguais às das fusões/ondas 7–8:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados e feixes não são tocados; nada muda de lugar,
   colisão ou cor — só faixa, margem, sombra, GI e LOD.
   Zero luz nova (omnis visíveis continuam 63, fade da
   onda 7 intacto em 68/68 luzes posicionais).
10. Detalhe novo reusa instância de material CC0 cacheada:
    materiais de superfície únicos entre visíveis seguem
    48 e os override únicos foram de 429 → 431 (+2: o
    material dos prismas do pingente e o emissivo da
    camada; nenhum material CC0 novo).

### Casa (flat/fundido, rota livre, sem luz nova)
11. Quadro de jeans CC0 na parede leste da sala (flat,
    alto, sul do quadro de mármore da onda 8) com faixa
    emissiva azul; no depois, o mesmo quadro caído.
12. Prateleira de deck CC0 na cozinha (parede leste, entre
    o relógio da onda 6 e a prateleira de granito da onda
    8, alta) com 2 potes fundidos.
13. Painel de couro CC0 na parede oeste do quarto superior
    (flat, norte do painel de deck da onda 6) com faixa
    emissiva azul.
14. Painel de granito CC0 na parede sul da garagem (flat,
    alto, oeste do armário alto) com faixa emissiva azul.
15. Prateleira de metal azul CC0 no hall da escada (parede
    leste da ala, alta sobre a estante baixa) com 2 caixas
    fundidas.
16. Pingente de vidro na sacada oeste (longe do móbile e do
    sino das ondas 7/8) girando devagar (animação medida
    no QA em tempo real, só antes, sem colisão).

### Quintal e rua viva
17. Vaso de deck CC0 junto ao muro da frente leste do
    quintal (leste do vaso de pedra da onda 7, fora do
    caminho de placas e do portão), planta, faixa azul
    emissiva e colisão alta — QA empurrou e bloqueou na
    face (x=4,38); no depois, vaso quebrado.
18. Floreira de deck CC0 na calçada sul (centro-oeste, fora
    da faixa z=0,9, entre as floreiras das ondas 7/8),
    3 plantas, faixa azul emissiva e colisão — QA empurrou
    e bloqueou na face (z=0,86); no depois, tombada.
19. Banco de pedra CC0 com assento de deck na calçada norte
    leste (fora da faixa z=11,1, entre o totem da onda 5 e
    o canteiro de árvore), 2 almofadas, faixa azul emissiva
    e colisão — QA empurrou e bloqueou na face (z=11,84);
    no depois, banco quebrado.
20. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa mais curta que a da onda 8 (46/60/46/80 m);
    3 colisões novas nomeadas, todas fora das rotas do QA.
    As calçadas sul e norte continuam andáveis de ponta a
    ponta.
21. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 7, com métricas de mesh/sombra/material/GI/nó/luz),
Godot 4.3 headless `--fixed-fps 60` para física e
Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9, analógico
0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`. A
cópia rodou sem nenhum `.jpg` em `assets/texturas_cc0/` (só
`.b64.txt`).

- **Base antes da onda 9** (mesmo harness, código da onda 8):
  18/18 PASS; nós na caixa da casa 1.639, meshes visíveis na
  caixa 326, omnis visíveis 63; mundo: 994 meshes visíveis,
  125 MultiMesh visíveis, 356 projetando sombra, 429
  materiais override únicos, 48 materiais de superfície
  únicos, faixa média 62,8 m, GI ligado em 536, 5.068 nós
  totais (213 vazios), 0 erros de script.
- **QA onda 9: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→topo→
  estar→janela ampla (dist=2,31 m); sacada alcançável e
  grades da frente/oeste/leste segurando; quarto superior;
  mesa bloqueia; quintal alcançável; portão fechado bloqueia;
  garagem até 1,08 m da bancada; calçadas sul e norte
  andáveis de ponta a ponta; empurrões de 3 s bloqueando na
  face do vaso do quintal e da floreira/banco das calçadas;
  pingente da sacada girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.003 (+9 do
  detalhe novo), na caixa da casa 329 (+3), MultiMesh
  visíveis 126, projetando sombra 343 (−13), materiais de
  superfície únicos 48 (igual), materiais override únicos
  431 (+2), faixa média 61,9 m (−0,9 m), GI ligado 262
  (−274), nós totais 5.085 (+17), vazios 207, omnis
  visíveis 63 (zero luz nova). `montar()` mediu 14,5 s na
  base e 19,2 s depois na VM sob carga de outras frentes —
  número contaminado, não é medição do aparelho nem prova
  de regressão.
- **Regressão pega e corrigida no caminho**: o primeiro
  empurrão do vaso do quintal partia do sul e mal se moveu
  (bloqueio de NPC/objeto no caminho, não a face do vaso);
  o empurrão passou a partir do caminho lateral leste e
  bloqueia na face do vaso (x=4,38, limite 4,25).
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa9/`:
  só 2 das 12 vistas do harness saíram (sala e hall/escada a
  854×480, conferidas sem peça flutuando) — o render
  llvmpipe estourou o timeout de 600 s sob carga de outras
  frentes (e o `/tmp` da VM encheu no caminho). As outras 10
  vistas não foram conferidas nesta onda.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo
  o teste no aparelho. Física e capturas são da VM
  (llvmpipe), com a VM sob carga de outras frentes. Ganho de
  FPS/calor no aparelho não foi medido aqui: o que foi
  medido é contagem de sombra/faixa/margem/GI/LOD/nó.
- Faixa e margem mais curtas podem mostrar surgimento (pop)
  de miúdo de interior a ~20 m e de detalhe médio de rua a
  ~52 m; estrutura grande da casa/rua fica até 70/115 m e a
  praça do farol não foi tocada.
- Peça de rua/quintal <1,8 m não projeta mais sombra do sol
  — contato assado segura o volume, mas é troca visual
  consciente por passe de sombra mais leve.
- GI desligado fora da praça parte do fato atual (sem
  SDFGI/VoxelGI no Mobile, sem lightmap na cena); se um dia
  houver bake de lightmap, a praça manteve o GI e o resto
  precisaria ser revisto.
- Updates das ondas em metade dos quadros: a 60 fps cada
  animação atualiza a 30 Hz (bola, pombos, cataventos,
  móbile, sino, pingente e emissivos) — movimento continua
  contínuo pelo tempo absoluto, mas é metade da taxa.
- O pingente é geometria simples (3 prismas) sem reação ao
  jogador; vaso/floreira/banco reusam rotinas e texturas
  existentes, sem interação nova.
