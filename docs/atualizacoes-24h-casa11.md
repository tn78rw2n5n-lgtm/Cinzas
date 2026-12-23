# Atualizações 24h — Onda 11 casa/rua/otimização (2026-12-23)

Continuação da onda 10: otimização primeiro, detalhe novo só
fundido/flat reusando materiais CC0 já cacheados pelas ondas
6–10 (mesmos parâmetros = mesma instância de material;
couro, pedra, mármore, metal azul e tijolo), zero luz nova
e nenhum asset novo. Uma passada pós-fusão
(`_otimizacao_onda11`, depois de `_otimizacao_onda10`)
aperta faixa e margem de histerese mais um degrau, desliga
sombra de peça <2,5 m, antecipa LOD, aproxima o
`distance_fade` das luzes posicionais, baixa partícula
para `fixed_fps` 20 e `amount` ×0,85 e confere a poda de
vazios. `_atualizar_rua_viva` e `_atualizar_casa_500` do
`_process` passam a alternar metade por quadro com delta
dobrado, junto dos updates das ondas 2–11.
Só `scripts/mundo.gd` + este documento. Roteiro/falas
intactos; âncoras preservadas (spawn `(0, 0.1, -11)`, mesa
`(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`); continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta
frente.

## Lista numerada (só mudança real, verificada)

### Otimização (pós-fusão, contagem do harness)
1. Faixa de visibilidade mais um degrau no miúdo/médio em
   477 meshes: interior casa/mercado miúdo (<1,1 m) some a
   16 m, médio (<2,6 m) a 23 m; quintal 20/29 m; rua
   25/44 m; estrutura (70/115 m) e praça intocadas. Faixa
   média dos meshes visíveis: 60,9 → 59,8 m.
2. Margem de histerese da faixa apertada em 992 meshes
   (clamp de 3,5% da faixa, entre 0,9 e 2,0 m; antes 4%,
   entre 1,0 e 2,4 m): o ponto de surgimento não muda, o
   desenho além da faixa encolhe. Margem média:
   2,97 → 2,74 m. MultiMesh: 159 faixas e 159 margens
   apertadas pela AABB do lote.
3. Sombra projetada desligada em mais 17 meshes (peça
   <2,5 m e flat <14 cm, exceto raio de 5,5 m do plafon da
   sala e a praça). Projetando sombra entre os visíveis:
   318 → 302 (−16, já contando o detalhe novo).
4. `lod_bias` antecipado em 596 meshes: miúdo (<1,4 m)
   0,3, médio (<2,6 m) 0,55, grande (<4 m) 0,8; modelo
   importado com LOD troca mais cedo, malha sem LOD ignora.
   Meshes visíveis com `lod_bias` <1: 416 → 421.
5. `distance_fade` das luzes posicionais apertado em 68/68:
   começa a apagar em alcance+4 m (antes +5), comprimento
   5 m (antes 6) e sombra da luz some em alcance+2,5 m
   (antes +3) — luz longe apaga mais cedo, perto não muda.
   Fade médio: início 10,0 → 9,0 m, comprimento 6 → 5 m.
   Zero luz nova (omnis visíveis continuam 63, 1 com sombra).
6. Rótulo 3D com faixa mais curta em 37 (interior 18 m,
   rua 38 m; faixa média dos visíveis 35,7 → 32,4 m),
   partícula em 10 (interior/quintal 20 m, rua 38 m) com
   `fixed_fps` 24 → 20 em 15 emissores e `amount` ×0,85
   nos mesmos 15 (partículas vivas visíveis 202 → 168;
   `amount_ratio` continua sendo da qualidade, por isso o
   corte é no `amount` base), e áudio 3D com teto por zona
   em 1 emissor (interior/quintal 26 m, rua 35 m; alcance
   máximo médio 19,6 → 19,2 m).
7. Poda de `Node3D` puro vazio conferida com a mesma
   proteção da onda 10 + `_onda11`: 0 podados nesta onda
   (as fusões não deixaram vazio novo). Nós totais do
   mundo: 5.106 → 5.131 (+25, já com o detalhe novo).
8. `_process` em metade dos quadros com delta dobrado:
   `_atualizar_rua_viva` numa metade e
   `_atualizar_casa_500` na outra — os integradores
   (tráfego, feixe do farol, disco, entrega, ônibus)
   preservam a velocidade e as partes de tempo absoluto
   não derivam. Os updates das ondas 2–11 seguem
   alternando (5 numa metade, 5 na outra).
9. Exclusões da passada iguais às das fusões/ondas 7–10:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados e feixes não são tocados; nada muda de lugar,
   colisão ou cor — só faixa, margem, sombra, LOD e fade.
   GI ligado entre visíveis segue 262 (praça + exclusões,
   como nas ondas 9–10).
10. Detalhe novo reusa instância de material CC0 cacheada:
    materiais de superfície únicos entre visíveis seguem
    48 e os override únicos foram de 434 → 435 (+1: o
    material das pás do catavento; nenhum material CC0
    novo).

### Casa (flat/fundido, rota livre, sem luz nova)
11. Quadro de couro CC0 na parede leste da sala (flat,
    alto, no vão entre o quadro de mármore da onda 8 e o
    de jeans da onda 9) com faixa emissiva âmbar; no
    depois, o mesmo quadro caído.
12. Prateleira de pedra CC0 na cozinha (parede leste, sul
    da prateleira de mármore da onda 10, alta) com 2 potes
    fundidos.
13. Painel de metal azul CC0 na parede leste do escritório
    superior (flat, norte do painel de tijolo da onda 7)
    com faixa emissiva âmbar.
14. Painel de tijolo CC0 na parede sul da garagem (flat,
    leste do painel de granito da onda 9) com faixa
    emissiva âmbar.
15. Prateleira de mármore CC0 no hall da escada (parede
    leste da ala, no vão entre as prateleiras das ondas
    9 e 10, alta sobre a rota) com 2 caixas fundidas.
16. Catavento na ponta oeste da sacada (longe do móbile,
    do sino, do pingente e da girandola das ondas 7–10 e
    da janela ampla) girando no vento (animação medida no
    QA em tempo real, só antes, sem colisão).

### Quintal e rua viva
17. Vaso de tijolo CC0 junto ao muro da frente leste do
    quintal (leste do vaso de deck da onda 9, longe do
    caminho do portão), planta, faixa âmbar emissiva e
    colisão alta — QA empurrou do oeste e bloqueou na face
    (x=4,91); no depois, vaso quebrado.
18. Floreira de pedra CC0 na calçada sul (leste, fora da
    faixa z=0,9, leste da floreira de granito da onda 10),
    3 plantas, faixa âmbar emissiva e colisão — QA
    empurrou e bloqueou na face (z=0,86); no depois,
    tombada.
19. Floreira de tijolo CC0 na calçada norte (oeste, fora
    da faixa z=11,1, oeste do vaso da onda 7), 3 plantas,
    faixa âmbar emissiva e colisão — QA empurrou e
    bloqueou na face (z=11,84); no depois, tombada.
20. Detalhe novo em malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa mais curta que a da onda 10 (38/50/38/66 m);
    3 colisões novas nomeadas, todas fora das rotas do QA.
    As calçadas sul e norte continuam andáveis de ponta a
    ponta.
21. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 10, com métricas de mesh/sombra/material/GI/nó/luz/
faixa/margem/LOD/fade/rótulo/áudio/partícula), Godot 4.3
headless `--fixed-fps 60` para física. Cápsula r=0,34
h=1,9, analógico 0,78, câmera fixa olhando -Z,
`Engine.time_scale=2,5`.

- **Base antes da onda 11** (mesmo harness, código da onda
  10): 14/14 PASS; nós na caixa da casa 1.648, meshes
  visíveis na caixa 332, omnis visíveis 63; mundo: 1.011
  meshes visíveis, 127 MultiMesh visíveis, 318 projetando
  sombra, 434 materiais override únicos, 48 materiais de
  superfície únicos, faixa média 60,9 m, margem média
  2,97 m, GI ligado em 262, 5.106 nós totais, partículas
  vivas visíveis 202, 0 erros de script.
- **QA onda 11: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→
  topo→estar→janela ampla (dist=2,31 m); sacada alcançável
  e grades da frente/oeste/leste segurando; quarto
  superior; mesa bloqueia; quintal alcançável; portão
  fechado bloqueia; garagem até 1,04 m da bancada;
  calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando na face do vaso do quintal
  e das floreiras das calçadas; catavento da sacada
  girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.020 (+9
  do detalhe novo, já fundido), na caixa da casa 336 (+4),
  MultiMesh visíveis 128, projetando sombra 302 (−16),
  materiais de superfície únicos 48 (igual), materiais
  override únicos 435 (+1), faixa média 59,8 m (−1,1 m),
  margem média 2,74 m (−0,23 m), `lod_bias` <1 em 421
  meshes (+5), fade de luz médio 9,0/5,0 m (antes
  10,0/6,0 m), faixa média de rótulo 32,4 m (antes
  35,7 m), partículas vivas visíveis 168 (antes 202),
  GI ligado 262 (igual), nós totais 5.131 (+25), omnis
  visíveis 63 (zero luz nova). `montar()` mediu 14,8 s na
  base e 8,9 s depois na VM sob carga variável de outras
  frentes — número contaminado, não é medição do aparelho
  nem prova de ganho.
- **Regressão pega e corrigida no caminho**: o primeiro
  empurrão do vaso do quintal partia do sul e a cápsula
  deslizou para oeste sem encostar na face (objeto
  existente no caminho); o empurrão passou a partir do
  oeste e bloqueia na face do vaso (x=4,91, limite 5,05).
  E o primeiro corte de partícula era em `amount_ratio`,
  que a qualidade (`otimizacao.gd`) sobrescreve no jogo
  real; o corte passou para o `amount` base, que persiste.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa11/`:
  as 7 vistas rápidas saíram (sala, estar superior, vista
  da janela do café, quintal, rua viva, fachada e calçada
  norte a 854×480, Xvfb/OpenGL3; sala e quintal conferidas
  sem peça nova flutuando). As texturas CC0 não estão no
  repositório de texto, então as capturas da VM usam o
  fallback procedural — não são prova de textura.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes. Ganho de FPS/calor no aparelho não foi medido
  aqui: o que foi medido é contagem de sombra/faixa/
  margem/LOD/fade/rótulo/partícula/nó.
- Faixa e margem mais curtas podem mostrar surgimento
  (pop) de miúdo de interior a ~16 m e de detalhe médio
  de rua a ~44 m; estrutura grande da casa/rua fica até
  70/115 m e a praça do farol não foi tocada.
- Peça <2,5 m não projeta mais sombra do sol (exceto
  perto do plafon da sala) — contato assado segura o
  volume, mas é troca visual consciente por passe de
  sombra mais leve.
- Luz posicional apaga mais cedo quando longe (fade a
  partir de alcance+4 m): de longe, ponto de luz some um
  pouco antes; perto do jogador nada muda.
- Updates em metade dos quadros: a 60 fps cada animação
  dessas atualiza a 30 Hz (rua viva, casa 500 e ondas
  2–11) — movimento continua contínuo pelo delta dobrado/
  tempo absoluto, mas é metade da taxa. Partícula a
  `fixed_fps` 20 e `amount` ×0,85 também é troca
  consciente (poeira/fumaça um pouco mais rala).
- O catavento é geometria simples (4 pás) sem reação ao
  jogador; vaso/floreiras reusam rotinas e texturas
  existentes, sem interação nova.
