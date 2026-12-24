# Atualizações 24h — Onda 10 casa/rua/otimização (2026-12-23)

Continuação da onda 9: otimização primeiro, detalhe novo só
fundido/flat reusando materiais CC0 já cacheados pelas ondas
6–9 (mesmos parâmetros = mesma instância de material; veludo,
mármore, granito, jeans e deck), zero luz nova e nenhum asset
novo. Uma passada pós-fusão (`_otimizacao_onda10`, depois de
`_otimizacao_onda9`) aperta faixa e margem de histerese mais
um degrau, desliga sombra de peça <2,2 m, antecipa LOD,
aproxima o `distance_fade` das luzes posicionais, baixa
partícula para `fixed_fps` 24 e confere a poda de vazios.
Roupas do varal, TV, pombos, bandeira, água, fogo e pássaros
do `_process` passam a alternar metade por quadro (tempo
absoluto, sem deriva), junto dos updates das ondas 2–10.
Só `scripts/mundo.gd` + este documento. Roteiro/falas intactos;
âncoras preservadas (spawn `(0, 0.1, -11)`, mesa
`(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`); continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Otimização (pós-fusão, contagem do harness)
1. Faixa de visibilidade mais um degrau no miúdo/médio em
   468 meshes: interior casa/mercado miúdo (<1,1 m) some a
   18 m, médio (<2,6 m) a 25 m; quintal 22/32 m; rua
   28/48 m; estrutura (70/115 m) e praça intocadas. Faixa
   média dos meshes visíveis: 61,9 → 60,9 m.
2. Margem de histerese da faixa apertada em 982 meshes
   (clamp de 4% da faixa, entre 1,0 e 2,4 m; antes 6%,
   entre 1,2 e 3 m): o ponto de surgimento não muda, o
   desenho além da faixa encolhe. Margem média:
   3,43 → 2,97 m. MultiMesh: 158 faixas e 158 margens
   apertadas pela AABB do lote.
3. Sombra projetada desligada em mais 26 meshes (peça
   <2,2 m e flat <12 cm, exceto raio de 5,5 m do plafon da
   sala e a praça). Projetando sombra entre os visíveis:
   343 → 318 (−25, já contando o detalhe novo).
4. `lod_bias` antecipado em 591 meshes: miúdo (<1,4 m)
   0,35, médio (<2,6 m) 0,6, grande (<4 m) 0,85; modelo
   importado com LOD troca mais cedo, malha sem LOD ignora.
   Meshes visíveis com `lod_bias` <1: 340 → 416.
5. `distance_fade` das luzes posicionais apertado em 68/68:
   começa a apagar em alcance+5 m (antes +9), comprimento
   6 m (antes 8) e sombra da luz some em alcance+3 m
   (antes +6) — luz longe apaga mais cedo, perto não muda.
   Fade médio: início 14,0 → 10,0 m, comprimento 8 → 6 m.
   Zero luz nova (omnis visíveis continuam 63, 1 com sombra).
6. Rótulo 3D com faixa mais curta em 30 (interior 20 m,
   rua 42 m; faixa média dos visíveis 39,7 → 35,7 m),
   partícula em 10 (interior/quintal 22 m, rua 42 m) com
   `fixed_fps` 30 → 24 em 15 emissores, e áudio 3D com
   teto por zona em 1 emissor (interior/quintal 28 m,
   rua 38 m; alcance máximo médio 20,0 → 19,6 m).
7. Poda de `Node3D` puro vazio conferida com a mesma
   proteção da onda 9 + `_onda10`: 0 podados nesta onda
   (as fusões não deixaram vazio novo). Nós totais do
   mundo: 5.085 → 5.106 (+21, já com o detalhe novo).
8. `_process` em metade dos quadros: roupas do varal, luz
   da TV, pombos e bandeira numa metade; água dos canais,
   fogo do carro e metade dos pássaros na outra — tudo por
   tempo absoluto, sem deriva e sem salto. Os updates das
   ondas 2–10 seguem alternando (4 numa metade, 5 na outra).
9. Exclusões da passada iguais às das fusões/ondas 7–9:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados e feixes não são tocados; nada muda de lugar,
   colisão ou cor — só faixa, margem, sombra, LOD e fade.
   GI ligado entre visíveis segue 262 (praça + exclusões,
   como na onda 9).
10. Detalhe novo reusa instância de material CC0 cacheada:
    materiais de superfície únicos entre visíveis seguem
    48 e os override únicos foram de 431 → 434 (+3: o
    material das pás da girandola, o emissivo da camada e
    a fusão do detalhe; nenhum material CC0 novo).

### Casa (flat/fundido, rota livre, sem luz nova)
11. Quadro de veludo CC0 na parede leste (flat, alto, entre
    o quadro de jeans da onda 9 e a cozinha) com faixa
    emissiva violeta; no depois, o mesmo quadro caído.
12. Prateleira de mármore CC0 na cozinha (parede leste, sul
    da prateleira de granito da onda 8, alta) com 2 potes
    fundidos.
13. Painel de veludo CC0 na parede oeste do quarto superior
    (flat, norte do painel de couro da onda 9) com faixa
    emissiva violeta.
14. Painel de jeans CC0 na parede oeste da garagem (flat,
    sul do painel de deck da onda 7) com faixa emissiva azul.
15. Prateleira de deck CC0 no hall da escada (parede leste
    da ala, sul da prateleira de metal da onda 9, alta sobre
    a rota) com 2 caixas fundidas.
16. Girandola na sacada (longe do móbile, do sino e do
    pingente das ondas 7–9 e da janela ampla) girando no
    vento (animação medida no QA em tempo real, só antes,
    sem colisão).

### Quintal e rua viva
17. Vaso de granito CC0 junto ao muro da frente oeste do
    quintal (oeste do caminho do portão, longe dos vasos
    das ondas 7/9), planta, faixa violeta emissiva e
    colisão alta — QA empurrou e bloqueou na face
    (z=-4,20); no depois, vaso quebrado.
18. Floreira de granito CC0 na calçada sul (leste, fora da
    faixa z=0,9, leste da floreira de metal da onda 8),
    3 plantas, faixa violeta emissiva e colisão — QA
    empurrou e bloqueou na face (z=0,85); no depois, tombada.
19. Floreira de mármore CC0 na calçada norte (centro, fora
    da faixa z=11,1, entre o banco da onda 8 e a floreira
    de metal da onda 7), 3 plantas, faixa violeta emissiva
    e colisão — QA empurrou e bloqueou na face (z=11,84);
    no depois, tombada.
20. Detalhe novo em malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa mais curta que a da onda 9 (42/54/42/72 m);
    3 colisões novas nomeadas, todas fora das rotas do QA.
    As calçadas sul e norte continuam andáveis de ponta a
    ponta.
21. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 8, com métricas de mesh/sombra/material/GI/nó/luz/faixa/
margem/LOD/fade/rótulo/áudio), Godot 4.3 headless
`--fixed-fps 60` para física. Cápsula r=0,34 h=1,9, analógico
0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`.

- **Base antes da onda 10** (mesmo harness, código da onda 9):
  14/14 PASS; nós na caixa da casa 1.640, meshes visíveis na
  caixa 329, omnis visíveis 63; mundo: 1.003 meshes visíveis,
  126 MultiMesh visíveis, 343 projetando sombra, 431
  materiais override únicos, 48 materiais de superfície
  únicos, faixa média 61,9 m, margem média 3,43 m, GI ligado
  em 262, 5.085 nós totais, 0 erros de script.
- **QA onda 10: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→topo→
  estar→janela ampla (dist=2,31 m); sacada alcançável e
  grades da frente/oeste/leste segurando; quarto superior;
  mesa bloqueia; quintal alcançável; portão fechado bloqueia;
  garagem até 1,08 m da bancada; calçadas sul e norte
  andáveis de ponta a ponta; empurrões de 3 s bloqueando na
  face do vaso do quintal e das floreiras das calçadas;
  girandola da sacada girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.011 (+8 do
  detalhe novo, já fundido), na caixa da casa 332 (+3),
  MultiMesh visíveis 127, projetando sombra 318 (−25),
  materiais de superfície únicos 48 (igual), materiais
  override únicos 434 (+3), faixa média 60,9 m (−1,0 m),
  margem média 2,97 m (−0,46 m), `lod_bias` <1 em 416
  meshes (+76), fade de luz médio 10,0/6,0 m (antes
  14,0/8,0 m), GI ligado 262 (igual), nós totais 5.106
  (+21), omnis visíveis 63 (zero luz nova). `montar()`
  mediu 10,9 s na base e 12,2 s depois na VM sob carga de
  outras frentes — número contaminado, não é medição do
  aparelho nem prova de regressão.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa10/`:
  4 das 7 vistas rápidas saíram (sala, estar superior, vista
  da janela do café e quintal a 854×480; sala e quintal
  conferidas sem peça nova flutuando) — o render llvmpipe
  estourou o timeout de 420 s sob carga de outras frentes.
  As outras 3 vistas não foram conferidas nesta onda.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo
  o teste no aparelho. Física é da VM (headless), com a VM
  sob carga de outras frentes. Ganho de FPS/calor no aparelho
  não foi medido aqui: o que foi medido é contagem de
  sombra/faixa/margem/LOD/fade/nó.
- Faixa e margem mais curtas podem mostrar surgimento (pop)
  de miúdo de interior a ~18 m e de detalhe médio de rua a
  ~48 m; estrutura grande da casa/rua fica até 70/115 m e a
  praça do farol não foi tocada.
- Peça <2,2 m não projeta mais sombra do sol (exceto perto
  do plafon da sala) — contato assado segura o volume, mas
  é troca visual consciente por passe de sombra mais leve.
- Luz posicional apaga mais cedo quando longe (fade a partir
  de alcance+5 m): de longe, ponto de luz some um pouco
  antes; perto do jogador nada muda.
- Updates em metade dos quadros: a 60 fps cada animação
  dessas atualiza a 30 Hz (roupas, TV, pombos, bandeira,
  água, fogo, pássaros e ondas 2–10) — movimento continua
  contínuo pelo tempo absoluto, mas é metade da taxa.
  Partícula a `fixed_fps` 24 também é troca consciente.
- A girandola é geometria simples (4 pás) sem reação ao
  jogador; vaso/floreiras reusam rotinas e texturas
  existentes, sem interação nova.
