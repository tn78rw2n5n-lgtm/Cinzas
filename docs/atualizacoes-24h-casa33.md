# Atualizações 24h — Onda 33 casa (2026-12-23)

Continuação da onda 32: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — cadeira de balanço
balançando na sacada, alvo de dardos na garagem,
cesta de piquenique no quintal, varal de fotos no
quarto do Marley, câmera fotográfica e binóculo no
topo da estante da sala, liquidificador na mesa da
cozinha e mala de viagem sobre o guarda-roupa do
quarto superior — mais uma passada de otimização só
no que o diagnóstico da base mediu de verdade
(bandas de faixa 41,5/31/28,2/34,7/46/53,4/57,3/15/
14/11/9,7/16,3/17,5/18,3/19,4/22,9/26,8/48/22 m por
tamanho, omnis médios 3,10–3,23 m e grandes
4,58–5,43 m, spots azuis das janelas, comprimento
do fade de luz, rótulo além da leitura, partícula
de faixa 13,7/19,7 m e margem de perto, áudio 3D de
geladeira/ventilador/relógio/fogo/TV/chuva/mar e
MultiMesh de faixa > 35 m). Só `scripts/mundo.gd` +
este documento. Roteiro/falas intactos; continuam
exatamente 10 inspecionáveis. Nada foi publicado por
esta frente. Zero luz nova, nenhum asset novo.

**Contagem explícita: 29 itens** (7 visual/espaço +
18 otimização + 4 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em
peça < 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em
faixa ≥ 55 m, o `lod_bias` 0,75 restante, a limpeza
de skeleton sem skin, o GI de MultiMesh, a poda de
vazio, a banda de faixa 17 m (1–1,5 m), a banda de
faixa 62 m (0,6–1 m) e a banda de faixa 42 m
(2,8–4 m) entraram no código mas mediram **0 trocas
/ 0 apertadas / 0 desligados / 0 apertadas / 0
apertados / 0 limpos / 0 desligados / 0 podados / 0
apertadas / 0 apertadas / 0 apertadas** na base
(tudo sob exclusão/isento das frentes donas) e
**não** são contados. O diagnóstico também mediu o
bucket grande de faixa 48 m miúda (150 visíveis) e
faixa 80 m: são sobrancelha/corpo de personagem da
rua e ave no fio — excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Cadeira de balanço no centro-leste da sacada
   (0,75/3,2/-6,75), longe da rede do oeste, da
   porta e do telescópio do leste: cadeira de
   madeira de patins curvos, ripas e almofada
   balançando devagar (1 malha local, animação em
   tempo absoluto alternando metade por quadro com
   as ondas 2–32, sem colisão como a rede e o
   telescópio). No depois, cadeira tombada no piso.
2. Alvo de dardos na parede norte da garagem
   (5,15/1,45/-13,72), abaixo da prateleira alta e
   de frente para a faixa de passagem: anéis
   coloridos e três dardos fincados com penas. No
   depois, alvo caído no piso. (As primeiras
   posições, nas paredes oeste e leste, ficavam
   atrás da geladeira e do carro — as capturas
   pegaram e foi deslocado para a divisória; legível
   da faixa de passagem, com a borda leste encostada
   no eletro ao lado.)
3. Cesta de piquenique ao lado da mesa plástica do
   quintal (-0,9/0,19/-5,35), fora da rota da
   varanda: cesta de vime com tampa dupla e alça,
   garrafa térmica e copos ao lado; 1 colisão
   própria fora das rotas. No depois, cesta tombada
   e garrafa no piso.
4. Varal de fotos na divisória sul do quarto do
   Marley (-1,9/2,06/-11,5), trecho oeste da porta
   e acima da bateria: fio com cinco fotos presas
   por pregadores. No depois, foto caída no piso.
   (A primeira posição, na parede do fundo, caía
   sobre a prateleira de troféus — a captura pegou
   e foi deslocado para a divisória.)
5. Câmera fotográfica e binóculo no topo da estante
   de livros da sala (0,0–0,42/1,96/-11,02), longe
   do revisteiro: câmera com lente azul e binóculo
   ao lado. No depois, câmera caída no piso da sala.
6. Liquidificador no canto leste da mesa da cozinha
   (3,62/0,85/-13,95), longe do jornal e da
   fruteira: base vermelha, jarra com suco, tampa e
   alça. No depois, jarra tombada sobre a mesa.
7. Mala de viagem sobre o guarda-roupa do quarto
   superior (-6,05/5,42/-13,6), longe da cama e dos
   troféus: mala azul com faixas, alça e adesivos.
   No depois, mala caída no piso do quarto.

### Otimização (passada pós-onda 32, medida no diagnóstico)

8. Peça de faixa 41,5 m com tamanho 1,5–4 m apertada
   para faixa 40,9 m e margem ≤ 1,65 m em **30
   malhas**; peça de faixa 31 m com tamanho 1,5–4 m
   apertada para faixa 30,4 m e margem ≤ 1,42 m em
   **32 malhas** (detalhe das ondas é isento e fica).
9. Peça de faixa 28,2 m com tamanho 1–2,8 m apertada
   para faixa 27,7 m e margem ≤ 1,32 m em **36
   malhas**; peça de faixa 34,7 m com tamanho
   1,5–4 m apertada para faixa 34,2 m e margem
   ≤ 1,45 m em **23 malhas**.
10. Peça de faixa 46 m com tamanho 2,8–5 m apertada
    para faixa 45,4 m e margem ≤ 1,7 m em **50
    malhas**; peça de faixa 53,4 m com tamanho
    2,8–5 m apertada para faixa 52,9 m e margem
    ≤ 1,75 m em **34 malhas** (silhueta maior mantém
    a faixa).
11. Peça de faixa 57,3 m com tamanho ≥ 4 m apertada
    para faixa 56,5 m e margem ≤ 2,0 m em **40
    malhas**. Faixa média das malhas visíveis
    52,21 → 51,99 m (já contando o detalhe novo;
    harness próprio desta onda, consistente entre
    base e depois).
12. Peça de faixa 15 m com tamanho 1–2,8 m apertada
    para faixa 14,6 m e margem ≤ 1,12 m em **41
    malhas**; peça de faixa 14 m com tamanho
    1–1,5 m apertada para faixa 13,6 m e margem
    ≤ 1,08 m em **11 malhas** (inspecionável fora
    pela exclusão).
13. Peça de faixa 11 m com tamanho 0,6–1,5 m
    apertada para faixa 10,6 m e margem ≤ 1,02 m em
    **69 malhas**; peça de faixa 9,7 m com tamanho
    < 1 m apertada para faixa 9,4 m e margem ≤ 0,94 m
    em **76 malhas**.
14. Peça de faixa 16,3 m com tamanho 1,5–2,8 m
    apertada para faixa 15,9 m e margem ≤ 1,32 m em
    **33 malhas**; peça miúda de faixa 17,5 m com
    tamanho < 1 m apertada para faixa 17,0 m e
    margem ≤ 1,28 m em **7 malhas**.
15. Peça de faixa 18,3 m com tamanho 0,6–2,8 m
    apertada para faixa 17,9 m e margem ≤ 1,22 m em
    **20 malhas**; peça de faixa 19,4 m com tamanho
    1,5–4 m apertada para faixa 19,0 m e margem
    ≤ 1,38 m em **25 malhas**.
16. Peças de faixa 22,9/26,8 m apertadas em **11 / 9
    malhas** (22,9 → 22,5 m tamanho 1–2,8 m;
    26,8 → 26,4 m tamanho 1,5–2,8 m).
17. Peça de faixa 48 m com tamanho 2,8–5 m apertada
    para faixa 47,4 m e margem ≤ 1,8 m em **1
    malha** (o bucket miúdo de faixa 48 m é
    personagem e fica); peça miúda de faixa 22 m
    apertada para faixa 21,4 m em **4 malhas**.
18. Omnis médios de alcance 3,10–3,23 m e atenuação
    ≥ 1,6 sem sombra apertados em **39 luzes**:
    alcance −0,07 m com energia +2,5% (o miolo fica
    igual pela curva; corta a cauda). Fade begin
    acompanha (alcance + 3,5).
19. Omnis grandes 4,58–5,43 m sem sombra apertados
    em **10 luzes**: alcance −0,12 m com energia
    +3,5%. Fade begin acompanha (alcance + 3,5).
    Fade begin médio das luzes posicionais
    7,10 → 7,04 m.
20. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,24/2,54 → 3,19/2,49 m com energia
    +1,8%. Fade begin acompanha (alcance + 3,5).
21. Comprimento do fade de luz posicional apertado
    de 1,42 → 1,35 m em **65 luzes** (begin igual; a
    luz some 0,07 m antes no fim do fade, onde já
    está quase apagada).
22. Rótulo além da leitura apertado em **39
    rótulos**: pixel ≥ 0,003 com faixa 15,0 → 14,6 m,
    pixel 0,002 com faixa 11,0 → 10,6 m e margem de
    faixa ≥ 10,6 m → 0,70 m. Faixa média dos rótulos
    13,50 → 13,14 m.
23. Faixa de partícula além da leitura apertada em
    **7 emissores**: fogo/fumaça 13,7 → 13,4 m
    (poeira de ambiente fica), coluna de fumaça
    19,7 → 19,3 m, margem 0,86 → 0,83 m nesses e
    margem 0,81 → 0,78 m no vapor/poeira de perto
    (faixa ≤ 13 m). Faixa média das partículas
    visíveis 11,98 → 11,79 m.
24. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    5,7 → 5,55 m, relógio 4,4 → 4,25 m, fogo do
    carro e do mercado 9,1 → 8,9 m, TV da sala
    6,2 → 6,05 m, chuva na telha 7,2 → 7,0 m, TV da
    janela 7,7 → 7,5 m e mar do farol 19,7 → 19,3 m.
    `max_distance` médio 8,31 → 8,11 m.
25. MultiMesh de faixa > 35 m apertado ×0,98 em **1
    instância**, margem ≤ 1,2 m.

### Fechamento/QA

26. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    cadeira de balanço em malha local faixa 36 m; 1
    colisão nova nomeada, fora das rotas. Update da
    onda alterna metade por quadro e é defensivo
    contra referência liberada. Exclusões iguais às
    das fusões 13–32, agora incluindo `_onda33` nas
    referências vivas: personagem/vizinho/
    inspecionável/feixe não são tocados. Omnis
    visíveis seguem 63 (zero luz nova), projetando
    sombra 325 (igual).
27. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
28. QA físico da rota (abaixo): 10/10 PASS nos checks
    distintos, 0 erros de script.
29. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 32 (só acréscimos e os 3 registros de
    chamada da onda).

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes; harness próprio desta onda — bate com o
fechamento da onda 32): nós 5.246, malhas visíveis
1.058 (na caixa da casa 366), projetando sombra 325,
faixa média 52,21 m, materiais override únicos 437,
superfícies 1.101, vértices 1.290.315, GI ligado 256,
corpos 1.080, formas 1.088, MultiMesh visíveis 108
(3.803 instâncias), omnis 63, spots 2, partículas 8
(amount 149), vazios 180, margem média 2,38 m, fade
de luz begin médio 7,10 m, faixa média de rótulo
13,50 m, de MultiMesh 20,90 m, de partícula 11,98 m,
`max_distance` médio de áudio 8,31 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): a rota fez **10 PASS, 0 FAIL, 0 erros de
script**; as capturas pegaram o alvo de dardos atrás
da geladeira e depois do carro, e o varal de fotos
sobre a prateleira de troféus — deslocados, capturas
refeitas e a rota rodou de novo com **10/10 PASS**. Os 2 checks
da onda são o empurrão da cesta de piquenique e o
balanço da cadeira da sacada.

- Inspecionáveis 10/10; empurrão do revisteiro
  (onda 32) parou em `z=-9,99` (limite -10,0);
  empurrão da cesta de piquenique parou em
  `z=-5,95` (limite -5,85 — face sul da cesta).
- Sofá bloqueia (`z=-8,48`); estar superior livre
  para leste (`x=3,16`) e para sul (`z=-8,15`);
  calçada sul livre (`x=1,62`); cadeira de balanço
  balançando PASS (delta 0,023 amostrado — balanço
  contínuo em tempo absoluto); era depois oculta os
  inspecionáveis do antes e a volta para antes os
  restaura (10/10).

Métricas depois (era antes, diagnóstico isolado): nós
5.254 (5.246, +8 do detalhe/colisão/cadeira), malhas
visíveis 1.060 (1.058, +2 do detalhe fundido/
cadeira), malhas na casa 367 (+1), projetando sombra
325 (igual), faixa média 51,99 m (52,21), materiais
override únicos 437 (igual), superfícies 1.103
(1.101), vértices 1.296.387 (1.290.315, +6.072 do
detalhe), GI ligado 256 (igual), corpos 1.081 e
formas 1.089 (+1 colisão nova), MultiMesh visíveis
108 (igual, instâncias iguais 3.803), omnis 63 (zero
luz nova), partículas 8/149 (igual), vazios 180
(igual), margem média 2,38 m (igual), fade begin
médio 7,04 m (7,10), faixa média de rótulo 13,14 m
(13,50), de MultiMesh 20,89 m (20,90), de partícula
11,79 m (11,98), `max_distance` médio de áudio 8,11 m
(8,31).

Capturas: `~/workspace/cinzas-capturas-24h-casa33/`
(cadeira de balanço da sacada, alvo de dardos da
garagem, cesta de piquenique do quintal, varal de
fotos do quarto, câmera e binóculo da estante,
liquidificador da cozinha e mala do quarto superior;
VM/llvmpipe via Xvfb/OpenGL3 — não são prova de
textura final nem do aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da
  VM (headless/llvmpipe). `MONTAR_MS` variou demais
  sob carga paralela para provar ganho. Ganho de
  FPS/calor no aparelho não foi medido aqui: o que foi
  medido é contagem de malha/nó/faixa, alcance/fade de
  luz, faixa de rótulo/partícula/MultiMesh e
  `max_distance` de áudio e a rota física. O detalhe
  novo adiciona +2 malhas líquidas visíveis na era
  antes.
- A cadeira de balanço fica no centro-leste da
  sacada, sem colisão (como a rede e o telescópio):
  andar até lá atravessa a cadeira visualmente.
  Conferir no aparelho se vale dar colisão ou tirar.
- Peça de faixa 41,5 m some a 40,9 m, de faixa 31 m
  a 30,4 m, de faixa 28,2 m a 27,7 m, de faixa
  34,7 m a 34,2 m, silhueta de faixa 46/53,4 m a
  45,4/52,9 m, de faixa 57,3 m a 56,5 m, detalhe
  fundido de faixa 15/14 m a 14,6/13,6 m, miúdo de
  interior de faixa 11/9,7 m a 10,6/9,4 m e peça de
  faixa 16,3/17,5/18,3/19,4/22,9/26,8/48/22 m a
  15,9/17,0/17,9/19,0/22,5/26,4/47,4/21,4 m: de longe
  o detalhe some antes (já ilegível nessa distância);
  a silhueta maior que a banda continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho
  se algum detalhe some cedo demais na vista do
  farol.
- Rótulo pixel ≥ 0,003 some a 14,6 m em vez de 15,0 m
  e o pixel 0,002 a 10,6 m em vez de 11,0 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,07 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (13,7 →
  13,4 m) e a coluna de fumaça também (19,7 →
  19,3 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
