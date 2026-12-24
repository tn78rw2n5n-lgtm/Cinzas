# Atualizações 24h — Onda 31 casa (2026-12-23)

Continuação da onda 30: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — rede de descanso balançando
na sacada oeste, estojo de violino no quarto do Marley,
prateleira de temperos na cozinha, caixa de ferramentas
e capacete na garagem, tapete de ioga no quarto
superior, suporte de guarda-chuvas no hall e caixa de
som portátil no estar superior — mais uma passada de
otimização só no que o diagnóstico da base mediu de
verdade (bandas de faixa 43/32,5/29,5/16,1/10,6/19,4/
55,2/47,8/12/17,4/59,5/36/52,6/28/24/15 m por tamanho,
omnis médios 3,28–3,43 m e grandes 4,85–5,85 m, spots
azuis das janelas, comprimento do fade de luz, rótulo
além da leitura, partícula de faixa 14,6/20,8 m e
margem de perto, áudio 3D de geladeira/ventilador/
relógio/fogo/TV/chuva/mar e MultiMesh de faixa > 35 m).
Só `scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente. Zero luz nova,
nenhum asset novo.

**Contagem explícita: 28 itens** (7 visual/espaço +
17 otimização + 4 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em peça
< 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em faixa
≥ 55 m, o `lod_bias` 0,75 restante, a limpeza de
skeleton sem skin, o GI de MultiMesh e a poda de vazio
entraram no código mas mediram **0 trocas / 0
apertadas / 0 desligados / 0 apertadas / 0 apertados /
0 limpos / 0 desligados / 0 podados** na base (tudo sob
exclusão/isento das frentes donas) e **não** são
contados. O diagnóstico também mediu o bucket grande
de faixa 48 m miúda (150 visíveis) e faixa 80 m: são
sobrancelha/corpo de personagem da rua e ave no fio —
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Rede de descanso na sacada oeste
   (-3,15/4,12/-7,12), longe da porta e do telescópio
   do canto leste: rede listrada com almofada
   balançando devagar (1 malha local, animação em
   tempo absoluto alternando metade por quadro com as
   ondas 2–30), cordas até os ganchos. No depois, rede
   caída no piso da sacada. (As primeiras capturas
   mostraram a rede vazando para fora da laje da
   sacada — deslocada para leste, sobre a laje; de
   cima lê como faixa laranja, as listras são pouco
   legíveis nesse ângulo.)
2. Estojo de violino encostado na parede leste do
   quarto do Marley (-0,82/0,52/-11,18), entre a
   prancha do trecho norte e a bateria do canto
   sudeste: estojo preto com faixa de madeira, arco e
   partitura enrolada. No depois, estojo caído aberto
   no piso.
3. Prateleira de temperos na parede sul da cozinha
   (2,82/1,32/-14,78), abaixo do aquário e ao lado do
   telefone fixo: cinco potinhos coloridos com tampa.
   No depois, potinho caído no piso.
4. Caixa de ferramentas e capacete na parede oeste da
   garagem (4,82/0,17/-16,05 e capacete pendurado a
   1,48 m), entre o compressor do trecho norte e as
   varas do fundo: caixa vermelha com alça, capacete
   azul de moto e rolo de fita. No depois, caixa
   tombada no piso. (Garagem escura e planta na
   frente: legível de perto.)
5. Tapete de ioga enrolado na parede sul do quarto
   superior (-4,68/3,72/-14,62), entre o teclado do
   trecho oeste e a cama: tapete roxo com cinta e
   garrafa ao lado. No depois, tapete desenrolado
   torto no piso. (A primeira posição caía sobre a
   cama — a captura pegou e foi deslocado para oeste.)
6. Suporte de guarda-chuvas na parede leste do hall
   (6,28/0,28/-7,25), trecho norte ao lado dos
   patins: suporte cilíndrico com dois guarda-chuvas
   fechados, azul e vermelho. No depois, um
   guarda-chuva caído no piso.
7. Caixa de som portátil no canto leste do estar
   superior (4,28/3,42/-7,3), longe do pebolim e da
   rota da janela ampla: caixa com alça, dois
   alto-falantes virados para o estar e pilha de CDs
   ao lado; 1 colisão própria fora das rotas. No
   depois, CD caído no piso. (Canto apertado, atrás
   do puff existente: legível de perto.)

### Otimização (passada pós-onda 30, medida no diagnóstico)

8. Peça de faixa 43 m com tamanho 1,5–2,8 m apertada
   para faixa 42,2 m e margem ≤ 1,6 m em **26
   malhas**; peça de faixa 32,5 m com tamanho
   1,5–2,8 m apertada para faixa 31,7 m e margem
   ≤ 1,45 m em **32 malhas** (detalhe das ondas é
   isento e fica).
9. Peça de faixa 29,5 m com tamanho 1–1,5 m (janela
   viva/acesa da rua) apertada para faixa 28,8 m e
   margem ≤ 1,35 m em **31 malhas**.
10. Peça de faixa 16,1 m com tamanho 1–1,5 m (detalhe
    fundido da casa/rua) apertada para faixa 15,5 m e
    margem ≤ 1,15 m em **41 malhas** (inspecionável
    fora pela exclusão).
11. Miúdo (< 0,6 m) de faixa 10,6 m (detalhe de
    interior) apertado para faixa 10,1 m e margem
    ≤ 0,95 m em **76 malhas**. Faixa média das malhas
    visíveis 52,78 → 52,47 m (já contando o detalhe
    novo; harness próprio desta onda, consistente
    entre base e depois).
12. Peça de faixa 19,4 m com tamanho 0,6–1 m apertada
    para faixa 18,8 m e margem ≤ 1,25 m em **20
    malhas**; peça de faixa 17,4 m com tamanho
    1,5–2,8 m apertada para faixa 16,8 m e margem
    ≤ 1,35 m em **32 malhas**.
13. Peça de faixa 55,2 m com tamanho 2,8–4 m apertada
    para faixa 54,0 m e margem ≤ 1,9 m em **34
    malhas**; peça de faixa 47,8 m com tamanho
    2,8–4 m apertada para faixa 46,7 m e margem
    ≤ 1,7 m em **26 malhas** (silhueta maior mantém a
    faixa).
14. Peça de faixa 12 m com tamanho 0,6–1 m apertada
    para faixa 11,5 m e margem ≤ 1,05 m em **69
    malhas**.
15. Peça de faixa 59,5 m com tamanho 4–5 m apertada
    para faixa 58,2 m e margem ≤ 2,0 m em **40
    malhas**; peça de faixa 52,6 m com tamanho 4–5 m
    apertada para faixa 51,6 m e margem ≤ 1,85 m em
    **2 malhas** (silhueta ≥ 5 m mantém a faixa).
16. Peças de faixa 36/28/24/15 m apertadas em **23 /
    9 / 9 / 11 malhas** (36 → 35,2 m tamanho
    1,5–2,8 m, detalhe isento das ondas mantém os
    36 m dele; 28 → 27,3 m; 24 → 23,4 m; 15 → 14,5 m).
17. Omnis médios de alcance 3,28–3,43 m e atenuação
    ≥ 1,6 sem sombra apertados em **36 luzes**:
    alcance −0,10 m com energia +3,5% (o miolo fica
    igual pela curva; corta a cauda). Fade begin
    acompanha (alcance + 3,5).
18. Omnis grandes 4,85–5,85 m sem sombra apertados em
    **9 luzes**: alcance −0,18 m com energia +4,5%.
    Fade begin acompanha (alcance + 3,5). Fade begin
    médio das luzes posicionais 7,24 → 7,16 m.
19. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,37/2,67 → 3,30/2,60 m com energia
    +2,5%. Fade begin acompanha (alcance + 3,5).
20. Comprimento do fade de luz posicional apertado de
    1,60 → 1,50 m em **65 luzes** (begin igual; a luz
    some 0,10 m antes no fim do fade, onde já está
    quase apagada).
21. Rótulo além da leitura apertado em **39 rótulos**:
    pixel ≥ 0,003 com faixa 16,1 → 15,5 m, pixel
    0,002 com faixa 12,0 → 11,5 m e margem de faixa
    ≥ 11,5 m → 0,8 m. Faixa média dos rótulos
    14,46 → 13,95 m.
22. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 14,6 → 14,1 m
    (poeira de ambiente fica), coluna de fumaça
    20,8 → 20,2 m, margem 0,95 → 0,9 m nesses e
    margem 0,9 → 0,85 m no vapor/poeira de perto
    (faixa ≤ 13 m). Faixa média das partículas
    visíveis 12,28 → 12,08 m.
23. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    6,2 → 5,9 m, relógio 4,8 → 4,6 m, fogo do carro e
    do mercado 9,7 → 9,4 m, TV da sala 6,7 → 6,4 m,
    chuva na telha 7,7 → 7,4 m, TV da janela
    8,2 → 7,9 m e mar do farol 20,8 → 20,2 m.
    `max_distance` médio 8,89 → 8,57 m.
24. MultiMesh de faixa > 35 m apertado ×0,97 em **1
    instância**, margem ≤ 1,3 m.

### Fechamento/QA

25. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    rede em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada. Exclusões iguais às das fusões 13–30,
    agora incluindo `_onda31` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 325 (igual).
26. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
27. QA físico da rota (abaixo): 10/10 PASS nos checks
    distintos, 0 erros de script.
28. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 30 (só acréscimos e os 3 registros de
    chamada da onda).

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes; harness próprio desta onda — os números
absolutos diferem dos da onda 30 por método de
contagem, a comparação base/depois é consistente):
nós 5.230, malhas visíveis 1.054 (na caixa da casa
364), projetando sombra 325, faixa média 52,78 m,
materiais override únicos 437, superfícies 1.097,
vértices 1.272.633, GI ligado 256, corpos 1.078,
formas 1.086, MultiMesh visíveis 108 (3.803
instâncias), omnis 63, spots 2, partículas 8 (amount
149), vazios 180, margem média 2,39 m, fade de luz
begin médio 7,24 m, faixa média de rótulo 14,46 m, de
MultiMesh 20,93 m, de partícula 12,28 m,
`max_distance` médio de áudio 8,89 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): a rota fez **10 PASS, 0 FAIL, 0 erros de
script**; as capturas pegaram a rede vazando para fora
da laje da sacada, o tapete de ioga sobre a cama, o
estojo de violino atrás da divisória, a frente da
caixa de som virada para a parede e as ferramentas
atrás da planta — corrigidos/deslocados, capturas
refeitas e a rota rodou de novo com **10/10 PASS** e
as métricas iguais. Os 2 checks da onda são o
empurrão da caixa de som e o balanço da rede. Um
replace global de coordenada durante o ajuste atingiu
a base da cópia QA; a cópia foi restaurada do
repositório, a onda reaplicada e o QA final rodou
sobre arquivo idêntico ao aplicado (`diff` vazio).

- Inspecionáveis 10/10; empurrão do pebolim (onda 30)
  parou em `z=-11,07` (limite -11,20); empurrão da
  caixa de som parou em `z=-8,63` (limite -7,95 —
  partida sobre a mesa do escritório, check fraco:
  prova colisão no canto, não a face exata da caixa).
- Sofá bloqueia (`z=-8,48`); estar superior livre
  para leste (`x=3,16`) e para sul (`z=-8,15`);
  calçada sul livre (`x=1,62`); rede balançando PASS
  (delta 0,026–0,030 amostrado — balanço contínuo em
  tempo absoluto); era depois oculta os
  inspecionáveis do antes e a volta para antes os
  restaura (10/10).

Métricas depois (era antes, diagnóstico isolado): nós
5.238 (5.230, +8 do detalhe/colisão/rede), malhas
visíveis 1.056 (1.054, +2 do detalhe fundido/rede),
malhas na casa 365 (+1), projetando sombra 325
(igual), faixa média 52,47 m (52,78), materiais
override únicos 437 (igual), superfícies 1.099
(1.097), vértices 1.279.041 (1.272.633, +6.408 do
detalhe), GI ligado 256 (igual), corpos 1.079 e
formas 1.087 (+1 colisão nova), MultiMesh visíveis
108 (igual, instâncias iguais 3.803), omnis 63 (zero
luz nova), partículas 8/149 (igual), vazios 180
(igual), margem média 2,39 m (igual), fade begin
médio 7,16 m (7,24), faixa média de rótulo 13,95 m
(14,46), de MultiMesh 20,91 m (20,93), de partícula
12,08 m (12,28), `max_distance` médio de áudio 8,57 m
(8,89).

Capturas: `~/workspace/cinzas-capturas-24h-casa31/`
(rede da sacada, estojo de violino, temperos da
cozinha, ferramentas da garagem — escura, legível de
perto —, tapete de ioga, guarda-chuvas do hall e
caixa de som do estar — canto apertado atrás do puff;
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
- A rede da sacada fica à altura do peito sobre a
  faixa oeste da sacada, sem colisão (como o
  telescópio e a pipa): andar até lá atravessa a rede
  visualmente. De cima as listras leem pouco; é faixa
  laranja com almofada. Conferir no aparelho se vale
  subir a rede ou tirar.
- Peça de faixa 43 m some a 42,2 m, de faixa 32,5 m a
  31,7 m, janela viva de faixa 29,5 m a 28,8 m,
  detalhe fundido de faixa 16,1 m a 15,5 m, miúdo de
  interior de faixa 10,6 m a 10,1 m, peça de faixa
  19,4 m a 18,8 m, silhueta de faixa 55,2/47,8 m a
  54,0/46,7 m, peça de faixa 12 m a 11,5 m, de faixa
  17,4 m a 16,8 m, de faixa 59,5 m a 58,2 m, de faixa
  36 m a 35,2 m, de faixa 52,6 m a 51,6 m e de faixa
  28/24/15 m a 27,3/23,4/14,5 m: de longe o detalhe
  some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir
  da sacada/janela ampla no aparelho se algum detalhe
  some cedo demais na vista do farol.
- Rótulo pixel ≥ 0,003 some a 15,5 m em vez de 16,1 m
  e o pixel 0,002 a 11,5 m em vez de 12,0 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,10 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (14,6 →
  14,1 m) e a coluna de fumaça também (20,8 →
  20,2 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
