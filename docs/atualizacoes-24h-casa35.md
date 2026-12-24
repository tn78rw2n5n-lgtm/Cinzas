# Atualizações 24h — Onda 35 casa (2026-12-24)

**Prioridade 1: abrir de verdade a passagem
cozinha/quarto 3 → garagem**, que a onda 34 mediu
cunhando em móveis pré-existentes (estante leste do
quarto 3 + parede fundo deixavam 0,65 m para a
cápsula de 0,68 m; cadeiras/mesa/carrinho cunhavam
pela cozinha). A passagem abriu movendo/apertando
móvel de origem, sem poluição visual e com respiro —
e foi **provada com player real nos dois sentidos**
pelas duas vias (ver Testes). Depois, detalhe visual
espaçado com versão "depois" e otimização medida no
diagnóstico da base pós-onda 34 (bandas de faixa
40,5/30/27,3/33,8/45/52,5/55,9/54,7/14,3/13,3/
10,3/9,1/15,6/16,7/17,6/18,7/22,2/26,1/21,1 m por
tamanho, omnis pequenos/médios/grandes, spots azuis,
fade de luz, rótulos, partículas, áudio 3D e
MultiMesh de faixa > 35 m). Só `scripts/mundo.gd` +
este documento + harness
`docs/ferramentas/qa_24h_casa35.*`. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente. Zero luz nova,
nenhum asset novo.

**Contagem explícita: 29 itens** (9 passagem +
6 visual + 11 otimização + 3 fechamento/QA). O
dedupe de material/forma, a peça sem faixa, o GI em
peça miúda de faixa longa, a margem larga em faixa
longa, o `lod_bias` restante, a limpeza de skeleton
sem skin, o GI de MultiMesh e a poda de vazio
entraram no código mas mediram **0** na base e
**não** são contados. O bucket de faixa 48 m miúda
e o de faixa 80 m (personagem da rua/ave) seguem
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Passagem cozinha/quarto 3 → garagem (prioridade 1)

1. Pia da cozinha sobe 0,75 m para junto da
   geladeira: o gabinete saía de `z-14,85..-13,75`
   (em frente à porta da garagem) para
   `z-14,1..-13,0`, liberando a abordagem da porta.
   Filtro de barro, térmica, escorredor, talheres,
   copos, filtro acoplado, garrafa, esponja e a
   sombra de contato acompanharam; tábua e rolo, que
   flutuavam na parede sul, foram para o tampo.
2. Carrinho auxiliar sai da parede leste (cunhava
   pia/geladeira/porta) para a divisória norte, sob
   a despensa aberta, com potes e colisão girados.
3. Planta alta sai do canto fogão/geladeira para o
   canto noroeste da cozinha, com colisão/empurrão.
4. Sacola de mercado no chão sai da faixa oeste da
   mesa para junto da parede oeste (`x0,65/z-13,85`),
   abrindo a descida ao corredor sul; versão depois
   amassada acompanhou.
5. Cadeiras do sul da mesa encostadas 0,24 m para
   norte e colisão mais rasa (0,5 → 0,46 m de
   profundidade); almofada/âncora dos lugares
   SO/SE acompanharam em `lugares_mesa`. É o único
   toque nos lugares do jantar (ver Limites).
6. Colisão da mesa apertada ao visual:
   2,2×1,35 → 1,62×1,02 m (a caixa antiga era bem
   maior que o tampo e selava os lados).
7. Recesso raso de 0,18 m na parede sul da cozinha
   atrás das cadeiras (`x1,75..3,7`): corredor sul
   0,35 → 0,79 m para a cápsula de 0,68 m.
   Calendário, ímã de facas e facas foram para a
   face do recesso; a prateleira de temperos, que
   nascia dentro da parede (lado do quarto 3), foi
   para a face da cozinha com os potes.
8. Estante alta do quarto 3 sai da parede leste
   (sobre a cama, fechando o vão em 0,65 m) para a
   parede oeste, ao lado da escrivaninha;
   brinquedos do topo acompanharam e a cadeira da
   escrivaninha deslocou 0,2 m para não sobrepor.
9. Corredor norte/entrada do quarto 3 livres:
   estante baixa da parede norte (cunhava a porta
   com a divisória — vão entre cantos de 0,655 m)
   virou prateleira alta suspensa com livros, sem
   colisão; aspirador (onda 34) saiu do canto
   noroeste, que selava a entrada, para o pé da
   cama; caixa de brinquedos visual que bloqueava
   o corredor norte foi para sob a escrivaninha.

### Visual espaçado (um gesto por canto, com "depois")

10. Banheiro: cesto de roupa suja no canto noroeste,
    tampa entreaberta e roupa aparecendo; colisão +
    empurrão. Depois: tombado, roupa espalhada.
11. Quarto dos pais: mala de viagem azul encostada
    na parede, faixa, alça, rodinhas e etiqueta;
    colisão + empurrão. Depois: revirada/aberta.
12. Sacada: vaso grande de barro no canto oeste com
    planta; colisão + empurrão. Depois: tombado/
    quebrado, planta caída e caco.
13. Estar superior: abajur de pé no canto leste
    (visual, **sem luz nova**); colisão + empurrão.
    Depois: tombado.
14. Sala: relógio de pêndulo na parede oeste, entre
    o quadro de paisagem e a divisória, pêndulo
    balançando em tempo absoluto (`anim_ref`).
    Depois: caído no piso, mostrador solto.
15. Quintal da frente: mangueira enrolada na parede
    com suporte, torneira e registro. Depois:
    desenrolada no chão.

### Otimização (passada pós-onda 34, medida)

16. Bandas de faixa longa 40,5/30/27,3/33,8 m por
    tamanho apertadas: 30+33+36+23 = **122 peças**.
17. Bandas 45/52,5/55,9/54,7 m: 50+34+40+15 =
    **139 peças**.
18. Bandas curtas 14,3/13,3/10,3/9,1 m:
    41+11+69+76 = **197 peças**.
19. Bandas médias 15,6/16,7/17,6/18,7 m:
    34+15+20+24 = **93 peças**.
20. Bandas 22,2/26,1/21,1 m: 11+9+4 = **24 peças**.
    Total de faixas apertadas: **575 peças**.
21. Omnis pequenos (alcance 2,1–2,95 m, −0,05 m,
    energia ×1,02): **8**; omnis médios
    (2,95–3,12 m, −0,06 m, ×1,022, fade begin =
    alcance + 3,5 m): **39**.
22. Omnis grandes sem sombra (4,3–5,25 m, −0,10 m,
    ×1,03): **11**.
23. Spots azuis sem sombra (−0,04 m, ×1,015): **2**;
    comprimento do fade posicional 1,29 → 1,23 m:
    **65 luzes**.
24. Rótulos além da leitura (faixa 14,3 → 14 m e
    10,3 → 10 m por pixel, margem 0,64 m): **39**;
    partículas (coluna 19 → 18,7 m, fogo/fumaça
    13,15 → 12,9 m, margens apertadas): **10**.
25. Áudio 3D com `max_distance` novo (geladeira e
    ventilador 5,3 m, relógio 4 m, fogo 8,55 m,
    TV sala 5,8 m, chuva na telha 6,7 m, TV janela
    7,2 m, mar do farol 18,7 m): **9 emissores**.
26. MultiMesh de faixa > 35 m (faixa ×0,98, margem
    máx. 1,2 m, GI desligado se ligado): **1**.

### Fechamento/QA

27. Detalhe da onda fundido por era (1 draw antes +
    1 depois, faixa 36 m, margem 3,2 m), pêndulo
    como malha local isenta, 4 colisões novas com
    empurrão registrado e exclusões da fusão
    cobrindo `_onda34` + `_onda35`; **zero luz
    nova** (omnis 63 → 63).
28. Exatamente **10 inspecionáveis** mantidos
    (QA: 10/10 visíveis; era depois oculta e volta
    restaura 10/10).
29. QA físico completo em cópia isolada
    (`~/workspace/.qa35-casa`) com player real
    nomeado Marley: **35/35 PASS, 0 SCRIPT ERROR**,
    incluindo as duas passagens nos dois sentidos;
    `mundo.gd` do repo idêntico ao da cópia de QA,
    269 funções, zero duplicadas.

## Testes (harness isolado, player real `player.gd`)

- Diagnóstico da base pós-onda 34 reproduziu as
  métricas do doc da onda 34 (nós 5.274, malhas
  visíveis 1.064, faixa média 51,74 m, omnis 63) e
  confirmou os bloqueios medidos por scan de
  colisões (gabinete da pia em frente à porta,
  estante leste + parede fundo = 0,65 m, cadeiras
  do sul com corredor de 0,35 m).
- **Passagem cozinha → garagem (ida):** sala →
  entrada da cozinha (0,84/-12,73) → corredor sul
  atrás das cadeiras encostadas (3,42/-14,62) →
  porta da garagem (5,10/-14,45) → bancada
  (5,52/-14,38, encostando). **Volta:** garagem →
  corredor sul (2,20/-14,64) → sala (-1,02/-9,45).
  Sem cunhar nos dois sentidos.
- **Passagem quarto 3 → garagem (ida):** corredor →
  quarto 3 (1,96/-16,13) → corredor norte
  (3,55/-15,77) → garagem (5,10/-14,47).
  **Volta:** garagem → quarto 3 (2,66/-16,10) →
  corredor (0,35/-15,67). Sem cunhar nos dois
  sentidos. Empurrões curtos do modo `passagem`
  confirmaram: leste pelo corredor sul até x3,42,
  oeste saindo do corredor, e leste pelo quarto 3
  até x4,0 no corredor norte.
- Rota completa mantida: sala → hall → escada
  (patamar y1,61, topo y3,02) → janela ampla →
  sacada → quarto superior; sofá bloqueia, estar
  superior e calçada sul livres.
- Empurrões registrados (ondas 34+35) todos PASS,
  incluindo aspirador no pé da cama, cesto, mala,
  vaso da sacada e abajur de pé.
- Animação: pêndulo da onda 35 se move
  (delta 0,438) e ventilador da onda 34 idem.
- Métricas antes → depois: nós 5.274 → 5.290,
  malhas visíveis 1.064 → 1.066, malhas na casa
  370 → 371, projetando sombra 325 → 325, faixa
  média 51,74 → 51,56 m, materiais override 437,
  superfícies 1.107 → 1.109, vértices
  1.302.525 → 1.310.061, GI ligado 256, corpos
  1.086 → 1.091, formas 1.094 → 1.099, MultiMesh
  108/3.803 instâncias, omnis 63 → 63, spots 2,
  partículas 8/149, vazios 180, margem média
  2,37 → 2,36 m, fade begin médio 6,98 → 6,92 m,
  faixa média de rótulo 12,87 → 12,6 m, de
  MultiMesh 20,88 → 20,87 m, de partícula
  11,69 → 11,59 m, `max_distance` médio de áudio
  7,95 → 7,79 m.
- Capturas (11) em
  `~/workspace/cinzas-capturas-24h-casa35/`,
  conferidas visualmente: pia junto da geladeira
  com porta livre, cadeiras encostadas com corredor
  atrás, prateleira de temperos/calendário na face
  do recesso, estante oeste + escrivaninha,
  prateleira alta de livros, abajur e relógio ao
  lado do quadro. Mala, vaso, cesto e mangueira
  ficaram mal enquadrados nas vistas da casa densa
  (existência/posição provadas pelo empurrão do
  QA, leitura visual fina fica p/ o aparelho). Uma
  correção saiu das capturas: o relógio saiu de
  cima do quadro de paisagem.

## Limites honestos

- Não testado no iPhone 13/Xogot: física e capturas
  são da VM (headless + Xvfb/llvmpipe). O veredito
  continua sendo o aparelho.
- Cadeiras do sul encostadas 0,24 m: os atores do
  jantar (Josias/Marquise) têm assento hardcoded em
  `prologo.gd`/`gameplay.gd`, que esta frente não
  pode mexer (só `mundo.gd`, roteiro intacto).
  Conferir no aparelho se continuam bem sentados;
  se ficarem 0,24 m fora da cadeira, a correção é
  nos scripts do jantar, fora desta onda.
- O recesso da parede sul é um nicho raso de
  0,18 m: funciona como respiro atrás das cadeiras,
  mas a leitura visual (parece nicho ou erro?) só o
  aparelho confirma. A prateleira da cozinha
  (cena) pode flutuar ~0,25 m na ponta leste, sobre
  o recesso.
- Faixas/luzes/áudio/partículas apertados podem
  sumir, escurecer ou calar um pouco antes no
  aparelho; conferir nos níveis gráficos.
- O empurrão do cesto do banheiro passa raspando
  entre cesto e roupeiro (fim x0,04) e o do abajur
  de pé termina sobre a base (y3,41, step-up);
  ambos PASS no limite, sem fechar rota.
- Rede da sacada oeste continua sem colisão
  (limite já registrado em ondas anteriores).
