# Cenário — Frente G (Operação Marley 10h)

Referências do usuário (01:09–01:12): fotos/vídeo da Farolândia real —
farol treliçado, praça com anéis coloridos, avenida larga com ciclovia
vermelha, torres branco/azul e verde/branco, quarteirões de telhado
cerâmico. Pedido: **mais volume no menu**, farol conforme o real,
praça detalhada, vegetação densa, modelos 3D profissionais de cenário
primeiro. Menu limpo, feixe/vento/violino aprovados preservados.

## Kit de modelagem profissional (`scripts/construtor.gd`)

Snapshot só aceita texto → modelagem detalhada por código, fundida por
material (cor de vértice + PBR procedural do `visual.gd`):

- `Malha` — construtor de malha fundida: `caixa`, `viga` (entre 2
  pontos: treliça/galho/corda/gradil), `cilindro`, `esfera`, `anel`,
  `lathe` (revolução: tambor/cúpula), `extrude` (perfil: carroceria),
  `telhado_quatro_aguas` (beiral, testeira, cumeeira, espigões).
  Normais externas verificadas por teste (soma normal·radial > 0 em
  todas as primitivas; winding horário do Godot respeitado).
- `modelo_farol(altura, dano, semente, com_colisao)` — **farol real**:
  8 pernas (pilotis) com contraventos em X, **tambor cilíndrico branco
  elevado** (ferrugem/grafite por segmento, porta, escada de
  marinheiro, gradil no topo), **treliça piramidal preta/branca**
  (metade inferior branca, superior preta, como nas fotos), coluna
  central preto/branco com janelinhas, galeria com gradil, lanterna
  com vidro/lâmpada emissiva e **cúpula branca**. 5 draws, ~4,1k tris
  (17 m) / ~4,3k (30 m). `dano` remove contraventos/gradil.
- `modelo_carro(cor, queimado, dano, semente, com_colisao)` — hatch
  brasileiro: perfil extrudado, cabine de vidro com pilares, rodas com
  calota/raios/caixa de roda, para-choques, faróis/lanternas, grade,
  espelhos, maçanetas, placa, escapamento, limpadores. Queimado: sem
  vidro, capô/porta abertos, roda faltando. 4 draws, ~1,4k tris.
- `modelo_arvore(tipo, semente, viva, escala)` — tronco afunilado com
  raízes tabulares + galhos recursivos fundidos e **copa de cards de
  folhas** (textura alpha procedural nova em `visual.textura_folhas`,
  alpha-scissor + vento no shader + cor por card). Tipos: `copa`,
  `flamboyant` (flores), `coqueiro` (palmas em tiras curvadas + cocos),
  `morta`. 2 draws, ~0,85–1,0k tris.
- `material_vertice(tipo, rugosidade, metalico)` — PBR com cor de
  vértice para os modelos fundidos.
- `NOMES` — **fonte única dos nomes de rua/praça** das placas
  (avenida principal/leste, canais 3/4/5, praças, bairro, mercado,
  universidade, beco sul). O usuário troca os nomes depois editando só
  esse dicionário; nenhum nome real novo foi fixado em placa solta.

## Biblioteca CC0 — rota provada (não embarcada ainda)

Prioridade 01:12: biblioteca livre profissional + sob medida. Teste
realizado com **Poly Haven (CC0 1.0, domínio público)**:

- `sofa_02` (1k): glTF + 3 texturas = 427 KB. Convertido para GLB com
  texturas reduzidas a 512² JPEG q72 → **152.492 bytes**; em base64
  (texto, como `assets/corpo_humano.json`) = **203.324 caracteres**.
- Importação provada no Godot 4.3 headless: `GLTFDocument.
  append_from_buffer(Marshalls.base64_to_raw(...))` → erro 0, cena
  gerada, 2 meshes, 2.728 tris.
- Candidatos CC0 do catálogo p/ cenário: `street_lamp_01/02`,
  `painted_wooden_bench`, `plastic_monobloc_chair_01` (cadeira de
  plástico, muito brasileira), `modular_chainlink_fence` (alambrado),
  `covered_car`, `metal_trash_can`, `fire_hydrant`, `sofa_02/03`,
  `dining_table`, `wooden_bookshelf_worn`, `old_bed_frame`,
  `potted_plant_01`, caixotes/barris. Tamanhos 1k crus: 0,4–7 MB por
  modelo (texturas); com o pipeline acima (512²) caem p/ ~150–600 KB
  de GLB cada. Árvores Poly Haven são inviáveis (65–210 MB).
- **Não embarquei asset externo nesta rodada**: o arquivo de biblioteca
  (`assets/*.json`) está fora da posse exclusiva da frente G e o custo
  de snapshot/texto precisa de decisão do orquestrador. Rota, licença
  (CC0), fonte (polyhaven.com / api.polyhaven.com) e tamanhos estão
  provados acima; os modelos de cenário desta entrega são sob medida
  (farol/casa/carro/vegetação nas referências reais, sem choque de
  estilo low-poly de kits genéricos).

## Menu (`scripts/main_menu.gd`) — mais volume, praça das fotos

- Farol sólido octogonal **substituído** pelo `modelo_farol` treliçado
  (17,5 m, dano 0,42, inclinação leve), trecho de treliça caído no
  gramado, feixe reposicionado na lanterna (shader/spot/poeira e
  cintilação intactos).
- Praça: disco de pedra + **anéis concêntricos vermelho/laranja/
  amarelo** desgastados ao redor da base, **caminhos azuis sinuosos**,
  **pergolado vermelho** com banco e bougainvillea, bancos e
  luminárias existentes mantidos.
- Volume/camadas: **ciclovia vermelha** da avenida em primeiro plano,
  fileira de árvores + arbustos densos atrás da praça e nas laterais,
  morro/mata ao fundo, copa de moldura à esquerda e coqueiro à direita
  da câmera, **torres altas branco/azul, verde/branco e bege**
  flanqueando a praça (faixas verticais + sacadas), casas com telhado
  cerâmico de 4 águas, carros modelo (queimado + hatch abandonado).
- Câmera um pouco mais alta/recuada e luz ambiente/sol levemente
  acima p/ os anéis e o tambor lerem; UI limpa intacta.

## Mundo (`scripts/mundo.gd`) — arquitetura sergipana + rota

- **Destino do Capítulo 1**: farol treliçado de 30 m com colisão
  (passa sob o tambor) + praça completa (anéis, caminhos azuis,
  pergolado, bancos, luminárias acesas, árvores ao redor, placa via
  `NOMES`). Era antes inteiro / depois inclinado (`_casas_era`).
  Saiu do grupo `decor_distante` (não some na qualidade Baixa).
- Casas vizinhas: telhado cerâmico 4 águas com beiral/calha/condutor,
  molduras, grade nas janelas, peitoril, porta com degrau,
  ar-condicionado. Blocos do conjunto: faixas branco/azul ou
  verde/branco + fileiras de sacada.
- Avenida: ciclovia vermelha nas duas avenidas com tracejado, postes
  com **fiação em catenária** fundida (1 draw, um trecho caído).
- Carros e árvores do bairro trocados pelos modelos do kit (colisão
  de tronco/carro preservada).
- Materiais sem salpicado: grão fino e poros reduzidos em
  asfalto/concreto/calçada (`visual.gd`); reboco/tinta já eram lisos.

### Rota do Capítulo 1 (props físicos, sequência atual intacta)

```
casa -> placa do bairro caida (8.6,0.9) "FAROL ->"  [cena 2]
     -> avenida principal (ciclovia/fiação) -> limite leste atual
        (carros empilhados x=47, abre na integração)
     -> avenida do farol (x=59) norte:
        VIGA de concreto (z=17, passagem por baixo)
        CARRO atravessado + tábua no capô (z=20.8)
        CORDA/poste caído sobre o Canal 4 (x=56.4, z=23.6..28.4)
        ALAMBRADO tombado c/ abertura (z=29.6)
        PASSAGEM ESTREITA no prédio desabado (fenda 1,3 m, z=32.5)
     -> PRAÇA DO FAROL (63,33): anéis, pergolado, encontro com Kaick
Eixo sul opcional: Canal 5 + caçamba (x=31.5) -> praça sul.
```

Tudo físico e visível, passagens ≥ 1,2 m, zero parede invisível. Os
puzzles ficam além do limite leste atual: não quebram a sequência
casa → Marta → mercado; a integração (frente do capítulo) libera o
trecho e liga os gatilhos.

## Métricas (contagem estática, harness headless)

| cena | draws antes | draws depois | tris antes | tris depois |
|---|---|---|---|---|
| menu | 541 | **411** (−24%) | 105.468 | 135.232 |
| mundo | 1.184 | 1.215 (+2,6%) | 259.680 | 280.922 |

Tris sobem pelo volume pedido; draws do menu caem (modelos fundidos
substituem dezenas de primitivas). LOD: farol do mundo com
`visibility_range` 210 m, modelos com `otim_isento` (não entram na
fusão de estáticos), arbustos/grama nos grupos de qualidade
existentes. Medição Xvfb/llvmpipe anterior (frente E) já era ~0,3 fps
no harness — número de iPhone 13 só no aparelho.

## Testes

- Headless: boot menu e gameplay `--quit-after 40` — **zero SCRIPT
  ERROR**; `aplicar_era(true/false)` ok; contagem acima.
- Capturas Xvfb (960×540): menu, rua e farol em
  `~/workspace/frente-g-capturas/`.
- Normais do kit verificadas; CC0 import provado (acima).

## Limites honestos

- Asset CC0 não embarcado (posse/decisão de snapshot — rota provada).
- Puzzles da rota são cenário físico; gatilhos/diálogos do capítulo
  são da frente de integração. Limite leste continua fechado.
- Copas de cards são estilizadas de perto; longe leem como massa de
  folhas com vento. Sem Nanite/ray tracing (Mobile) — volume vem de
  camadas, fog, sombra longa e modelos fundidos.
- Desempenho real (FPS/calor) só o iPhone 13 confirma.
