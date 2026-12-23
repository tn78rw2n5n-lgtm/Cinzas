# Atualizações 24h — Onda 12 casa/rua/otimização (2026-12-23)

Continuação da onda 11: otimização primeiro, detalhe novo só
fundido/flat reusando materiais CC0 já cacheados pelas ondas
6–11 (mesmos parâmetros = mesma instância de material;
jeans, deck e granito), zero luz nova e nenhum asset novo.
Uma passada pós-fusão (`_otimizacao_onda12`, depois de
`_otimizacao_onda11`) aperta faixa e margem de histerese
mais um degrau, desliga sombra de peça <2,7 m, antecipa
LOD, aproxima o `distance_fade` das luzes posicionais,
baixa partícula para `fixed_fps` 18 e `amount` ×0,9 e
confere a poda de vazios. `_atualizar_exposicao` e
`_atualizar_vida` do `_process` passam a alternar metade
por quadro com delta dobrado, junto dos updates das ondas
2–12 (portas e papagaio seguem todo quadro, por serem
interação). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; âncoras preservadas (spawn
`(0, 0.1, -11)`, mesa `(3.1, 0, -13.4)`, janela ampla
`(1.4, 4.7, -7)`); continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Otimização (pós-fusão, contagem do harness)
1. Faixa de visibilidade mais um degrau no miúdo/médio em
   480 meshes: interior casa/mercado miúdo (<1,1 m) some a
   15 m, médio (<2,6 m) a 22 m; quintal 19/28 m; rua
   24/42 m; estrutura (70/115 m) e praça intocadas. Faixa
   média dos meshes visíveis: 59,8 → 59,3 m.
2. Margem de histerese da faixa apertada em 998 meshes
   (clamp de 3,2% da faixa, entre 0,8 e 1,8 m; antes 3,5%,
   entre 0,9 e 2,0 m): o ponto de surgimento não muda, o
   desenho além da faixa encolhe. Margem média:
   2,74 → 2,61 m. MultiMesh: 160 faixas e 160 margens
   apertadas pela AABB do lote (faixa média do MultiMesh
   visível 22,7 → 21,7 m).
3. Sombra projetada desligada em mais 5 meshes (peça
   <2,7 m e flat <16 cm, exceto raio de 5,0 m do plafon da
   sala e a praça). Projetando sombra entre os visíveis:
   302 → 298 (−4, já contando o detalhe novo).
4. `lod_bias` antecipado em 596 meshes: miúdo (<1,4 m)
   0,28, médio (<2,6 m) 0,5, grande (<4 m) 0,75; modelo
   importado com LOD troca mais cedo, malha sem LOD ignora.
   Meshes visíveis com `lod_bias` <1 seguem 421 (o degrau
   mexe no valor, não na contagem).
5. `distance_fade` das luzes posicionais apertado em 68/68:
   começa a apagar em alcance+3,5 m (antes +4), comprimento
   4,5 m (antes 5) e sombra da luz some em alcance+2,2 m
   (antes +2,5) — luz longe apaga mais cedo, perto não
   muda. Fade médio: início 9,0 → 8,5 m, comprimento
   5 → 4,5 m. Zero luz nova (omnis visíveis continuam 63,
   1 com sombra).
6. Rótulo 3D com faixa mais curta em 38 (interior 17 m,
   rua 36 m; faixa média dos visíveis 32,4 → 30,7 m),
   partícula em 10 (interior/quintal 19 m, rua 33 m; faixa
   média visível 24,4 → 23,5 m) com `fixed_fps` 20 → 18
   em 15 emissores e `amount` ×0,9 em 14 (partículas vivas
   visíveis 168 → 149; `amount_ratio` continua sendo da
   qualidade, por isso o corte é no `amount` base), e
   áudio 3D com teto por zona em 1 emissor (interior/
   quintal 24 m, rua 33 m; alcance máximo médio
   19,2 → 19,0 m).
7. Poda de `Node3D` puro vazio conferida com a mesma
   proteção da onda 11 + `_onda12`: 0 podados nesta onda
   (as fusões não deixaram vazio novo). Nós totais do
   mundo: 5.131 → 5.147 (+16, já com o detalhe novo).
8. `_process` em metade dos quadros com delta dobrado:
   `_atualizar_exposicao` numa metade e `_atualizar_vida`
   na outra — o timer/lerp da exposição e os integradores
   da vida (vizinho andando, cachorro) preservam o ritmo
   e as partes de tempo absoluto não derivam. Portas e
   papagaio continuam todo quadro. Os updates das ondas
   2–12 seguem alternando (5 numa metade, 6 na outra).
9. Exclusões da passada iguais às das fusões/ondas 7–11:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados e feixes não são tocados; nada muda de lugar,
   colisão ou cor — só faixa, margem, sombra, LOD e fade.
   GI ligado entre visíveis segue 262 (praça + exclusões,
   como nas ondas 9–11).
10. Detalhe novo reusa instância de material CC0 cacheada:
    materiais de superfície únicos entre visíveis seguem
    48 e os override únicos foram de 435 → 436 (+1: o
    material das peças da espiral de vento; nenhum
    material CC0 novo).

### Casa (flat/fundido, rota livre, sem luz nova)
11. Quadro de jeans CC0 na parede leste da sala (flat,
    alto, no vão entre o quadro de jeans da onda 9 e o
    de veludo da onda 10) com faixa emissiva âmbar; no
    depois, o mesmo quadro caído.
12. Painel de deck CC0 na parede leste do escritório
    superior (flat, norte do painel de metal da onda 11)
    com faixa emissiva âmbar.
13. Prateleira de granito CC0 no hall da escada (parede
    leste da ala, norte da prateleira de metal da onda 9,
    alta sobre a rota) com 2 caixas fundidas.
14. Painel de jeans CC0 na parede sul da garagem (flat,
    oeste do painel de granito da onda 9) com faixa
    emissiva âmbar.
15. Espiral de vento na sacada (entre o pingente e a
    girandola das ondas 9–10, longe da janela ampla)
    girando no vento (animação medida no QA em tempo
    real, só antes, sem colisão).

### Quintal e rua viva
16. Vaso de deck CC0 junto ao muro da frente do quintal
    (entre o vaso de pedra da onda 7 e o de deck da onda
    9, longe do caminho do portão), planta, faixa âmbar
    emissiva e colisão alta — QA empurrou do sul e
    bloqueou na face (z=-4,05); no depois, vaso quebrado.
17. Floreira de jeans CC0 na calçada sul (leste, fora da
    faixa z=0,9, leste da floreira de pedra da onda 11),
    3 plantas, faixa âmbar emissiva e colisão — QA
    empurrou e bloqueou na face (z=0,86); no depois,
    tombada.
18. Floreira de deck CC0 na calçada norte (leste, fora da
    faixa z=11,1, entre a floreira de metal da onda 7 e o
    banco de pedra da onda 9), 3 plantas, faixa âmbar
    emissiva e colisão — QA empurrou e bloqueou na face
    (z=11,84); no depois, tombada.
19. Detalhe novo em malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa mais curta que a da onda 11 (36/48/36/62 m);
    3 colisões novas nomeadas, todas fora das rotas do QA.
    As calçadas sul e norte continuam andáveis de ponta a
    ponta.
20. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 11, com métricas de mesh/sombra/material/GI/nó/luz/
faixa/margem/LOD/fade/rótulo/áudio/partícula/MultiMesh),
Godot 4.3 headless `--fixed-fps 60` para física. Cápsula
r=0,34 h=1,9, analógico 0,78, câmera fixa olhando -Z,
`Engine.time_scale=2,5`.

- **Base antes da onda 12** (mesmo harness, código da onda
  11): 14/14 PASS; nós na caixa da casa 1.659, meshes
  visíveis na caixa 336, omnis visíveis 63; mundo: 1.020
  meshes visíveis, 128 MultiMesh visíveis, 302 projetando
  sombra, 435 materiais override únicos, 48 materiais de
  superfície únicos, faixa média 59,8 m, margem média
  2,74 m, GI ligado em 262, 5.131 nós totais, partículas
  vivas visíveis 168, 0 erros de script.
- **QA onda 12: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→
  topo→estar→janela ampla (dist=2,31 m); sacada alcançável
  e grades da frente/oeste/leste segurando; quarto
  superior; mesa bloqueia; quintal alcançável; portão
  fechado bloqueia; garagem até 1,08 m da bancada;
  calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando na face do vaso do quintal
  e das floreiras das calçadas; espiral de vento da sacada
  girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.025 (+5
  do detalhe novo, já fundido), na caixa da casa 336
  (igual), MultiMesh visíveis 129, projetando sombra 298
  (−4), materiais de superfície únicos 48 (igual),
  materiais override únicos 436 (+1), faixa média 59,3 m
  (−0,5 m), margem média 2,61 m (−0,13 m), `lod_bias` <1
  em 421 meshes (igual, valor menor), fade de luz médio
  8,5/4,5 m (antes 9,0/5,0 m), faixa média de rótulo
  30,7 m (antes 32,4 m), partículas vivas visíveis 149
  (antes 168), GI ligado 262 (igual), nós totais 5.147
  (+16), omnis visíveis 63 (zero luz nova). `montar()`
  mediu 9,7 s na base e 9,9 s depois na VM sob carga
  variável de outras frentes — número contaminado, não é
  medição do aparelho nem prova de ganho.
- **Regressão pega e corrigida no caminho**: a primeira
  posição do vaso do quintal (x=1,9) e das floreiras
  (x=-4,6 sul, x=5,7 norte) sobrepunha peças da onda 7
  (vaso de pedra x=1,8; floreiras x=-4,5 e x=5,8) — o
  empurrão do vaso parou longe da face e denunciou. Os
  três itens foram movidos para vãos livres reais
  (quintal x=2,75; sul x=11,8; norte x=8,0) e o QA
  refeito bloqueia na face dos três.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa12/`:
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
  (pop) de miúdo de interior a ~15 m e de detalhe médio
  de rua a ~42 m; estrutura grande da casa/rua fica até
  70/115 m e a praça do farol não foi tocada. Os degraus
  estão ficando pequenos (faixa média −0,5 m nesta onda):
  apertar mais rende pouco e arrisca pop visível — as
  próximas ondas ganham mais de fusão/detalhe do que de
  faixa.
- Peça <2,7 m não projeta mais sombra do sol (exceto
  perto do plafon da sala) — contato assado segura o
  volume, mas é troca visual consciente por passe de
  sombra mais leve.
- Luz posicional apaga mais cedo quando longe (fade a
  partir de alcance+3,5 m): de longe, ponto de luz some
  um pouco antes; perto do jogador nada muda.
- Updates em metade dos quadros: a 60 fps cada animação
  dessas atualiza a 30 Hz (exposição, vida do bairro,
  rua viva, casa 500 e ondas 2–12) — movimento continua
  contínuo pelo delta dobrado/tempo absoluto, mas é
  metade da taxa; vizinho/cachorro andando e o lerp de
  exposição são os pontos a olhar no aparelho. Partícula
  a `fixed_fps` 18 e `amount` ×0,9 também é troca
  consciente (poeira/fumaça um pouco mais rala).
- A espiral de vento é geometria simples (3 peças) sem
  reação ao jogador; vaso/floreiras reusam rotinas e
  texturas existentes, sem interação nova.
