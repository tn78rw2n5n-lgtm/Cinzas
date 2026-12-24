# Atualizações 24h — Onda 30 casa (2026-12-23)

Continuação da onda 29: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — pipa empinada balançando
sobre o quintal leste, pebolim no estar superior,
prancha de surf no quarto do Marley, cavalete de
pintura no quarto superior, cesta de feira na
cozinha, cesto de roupa e balança no banheiro e
compressor de ar na garagem — mais uma passada de
otimização só no que o diagnóstico da base mediu de
verdade (peça de faixa 44/33,5/30,5/16,8/11,2/20,2/
56,5/49/12,6/18,2/61/37/53,8 m, omnis de alcance
3,41–3,55 m e grandes 5,0–5,35 m, spots azuis das
janelas, comprimento do fade de luz, rótulo além da
leitura, partícula de faixa 15,2/21,5 m e margem de
perto, áudio 3D de geladeira/ventilador/relógio/fogo/
TV/chuva/mar e MultiMesh de faixa > 35 m). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente. Zero luz nova,
nenhum asset novo.

**Contagem explícita: 30 itens** (7 visual/espaço +
19 otimização + 4 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em peça
< 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em faixa
≥ 55 m, o `lod_bias` 0,75 restante, a limpeza de
skeleton sem skin, o GI de MultiMesh e a poda de vazio
entraram no código mas mediram **0 trocas / 0
apertadas / 0 desligados / 0 apertadas / 0 apertados /
0 limpos / 0 desligados / 0 podados** na base (tudo sob
exclusão/isento das frentes donas) e **não** são
contados. O diagnóstico também mediu o bucket grande
de faixa 48 m miúda (151 visíveis) e faixa 80 m: são
sobrancelha/corpo de personagem da rua e ave no fio —
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Pipa empinada sobre o quintal leste
   (3,6/3,55/-4,35), alto longe da cesta da parede da
   frente e da piscina: losango colorido com rabiola
   balançando no vento (1 malha local, animação em
   tempo absoluto alternando metade por quadro com as
   ondas 2–29), fio até o carretel no banquinho. No
   depois, pipa rasgada no chão. (A primeira captura
   mostrou o losango sumindo de costas pelo cull do
   material — material próprio sem cull, +1 material
   override único.)
2. Pebolim no piso livre do estar superior
   (2,45/3,78/-11,85), trecho sudeste longe da rota
   da janela ampla e da mesa do escritório: campo
   verde, quatro varões com bonequinhos azuis/
   vermelhos, gols e bola; 1 colisão própria fora das
   rotas (empurrão do QA bloqueia na face norte). No
   depois, varão e bonequinho caídos no piso.
3. Prancha de surf encostada na parede leste do
   quarto do Marley (-0,74/1,08/-10,72), trecho norte
   longe da bateria do canto sudeste: prancha
   turquesa com faixa amarela. No depois, prancha
   partida no piso. (A primeira posição ficava no
   meio da passagem sala–quarto — a captura pegou e
   foi encostada na parede, de perfil.)
4. Cavalete de pintura na parede sul do quarto
   superior (-1,55/4,16/-14,52), trecho leste longe
   do teclado e da cama: tela com o farol pintado,
   paleta e potes de tinta no piso. No depois, tela
   caída no piso. (A primeira posição caía sobre a
   cabeceira da cama — deslocada para leste.)
5. Cesta de feira no canto oeste da cozinha
   (1,45/0,21/-14,4), encostada na parede sul e longe
   da mesa de jantar: cesta de palha com alça e
   frutas. No depois, cesta virada e frutas no piso.
6. Cesto de roupa e balança no banheiro
   (-0,58/0,27/-18,02 e -0,12/0,04/-17,58), canto
   sudoeste ao lado do vaso e longe do box e do
   espelho: cesto com toalha pendurada e balança no
   piso. No depois, cesto tombado. (Canto apertado;
   as primeiras posições ficavam atrás do box — as
   capturas pegaram e foi movido; legível de perto.)
7. Compressor de ar na parede oeste da garagem
   (4,92/0,36/-15,35), trecho norte longe da bancada
   e das varas de pesca do fundo: tanque vermelho com
   motor, manômetro, rodas e mangueira enrolada na
   parede. No depois, mangueira caída no piso. (A
   primeira posição, na parede leste do fundo, ficava
   atrás do carro/plantas — movido para a oeste.)

### Otimização (passada pós-onda 29, medida no diagnóstico)

8. Peça de faixa 44 m com tamanho 1,5–2,8 m apertada
   para faixa 43 m e margem ≤ 1,7 m em **25 malhas**
   (a que a onda 29 apertou para 44 m).
9. Peça de faixa 33,5 m com tamanho 1,5–2,8 m
   apertada para faixa 32,5 m e margem ≤ 1,5 m em
   **34 malhas** (detalhe das ondas é isento e fica).
10. Peça de faixa 30,5 m com tamanho 1–1,5 m (janela
    viva/acesa da rua) apertada para faixa 29,5 m e
    margem ≤ 1,4 m em **31 malhas**.
11. Peça de faixa 16,8 m com tamanho 1–1,5 m (detalhe
    fundido da casa/rua) apertada para faixa 16,1 m e
    margem ≤ 1,2 m em **44 malhas** (inspecionável
    fora pela exclusão).
12. Miúdo (< 0,6 m) de faixa 11,2 m (detalhe de
    interior) apertado para faixa 10,6 m e margem
    ≤ 1,0 m em **79 malhas**. Faixa média das malhas
    visíveis 54,37 → 54,04 m (já contando o detalhe
    novo).
13. Peça de faixa 20,2 m com tamanho 0,6–1 m apertada
    para faixa 19,4 m e margem ≤ 1,3 m em **20
    malhas**.
14. Peça de faixa 56,5 m com tamanho 2,8–4 m apertada
    para faixa 55,2 m e margem ≤ 2,0 m em **31
    malhas**; peça de faixa 49 m com tamanho 2,8–4 m
    apertada para faixa 47,8 m e margem ≤ 1,8 m em
    **28 malhas** (silhueta maior mantém a faixa).
15. Peça de faixa 12,6 m com tamanho 0,6–1 m apertada
    para faixa 12,0 m e margem ≤ 1,1 m em **68
    malhas**.
16. Peça de faixa 18,2 m com tamanho 1,5–2,8 m
    apertada para faixa 17,4 m e margem ≤ 1,4 m em
    **34 malhas**.
17. Peça de faixa 61 m com tamanho 4–5 m apertada
    para faixa 59,5 m e margem ≤ 2,1 m em **42
    malhas** (silhueta ≥ 5 m mantém a faixa).
18. Peça de faixa 37 m com tamanho 1,5–2,8 m apertada
    para faixa 36 m e margem ≤ 1,6 m em **23 malhas**
    (detalhe isento das ondas mantém os 36 m dele);
    peça de faixa 53,8 m com tamanho 4–5 m apertada
    para faixa 52,6 m e margem ≤ 1,9 m em **2 malhas**
    (silhueta ≥ 5 m e detalhe isento mantêm a faixa).
19. Omnis de alcance 3,41–3,55 m e atenuação ≥ 1,6
    sem sombra apertados em **17 luzes**: alcance
    −0,12 m com energia +4% (o miolo fica igual pela
    curva; corta a cauda). Fade begin acompanha
    (alcance + 3,5).
20. Omnis grandes 5,0–5,35 m sem sombra apertados em
    **7 luzes** (postes norte 5,1 m, mercado 5,3 m,
    varanda 5,0 m e rebote frio do depois 5,2 m;
    plafon com sombra fica): alcance −0,2 m com
    energia +5%. Fade begin acompanha (alcance + 3,5).
    Fade begin médio das luzes posicionais
    7,30 → 7,24 m.
21. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,45/2,75 → 3,37/2,67 m com energia +3%.
    Fade begin acompanha (alcance + 3,5).
22. Comprimento do fade de luz posicional apertado de
    1,72 → 1,60 m em **65 luzes** (begin igual; a luz
    some 0,12 m antes no fim do fade, onde já está
    quase apagada).
23. Rótulo além da leitura apertado em **39 rótulos**:
    pixel ≥ 0,003 com faixa 16,8 → 16,1 m, pixel
    0,002 com faixa 12,6 → 12,0 m e margem de faixa
    ≥ 12 m → 0,85 m. Faixa média dos rótulos
    15,02 → 14,46 m.
24. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 15,2 → 14,6 m
    (poeira de ambiente fica), coluna de fumaça
    21,5 → 20,8 m, margem 1,0 → 0,95 m nesses e margem
    0,95 → 0,9 m no vapor/poeira de perto (faixa
    ≤ 13 m). Faixa média das partículas visíveis
    12,51 → 12,28 m.
25. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    6,6 → 6,2 m, relógio 5,0 → 4,8 m, fogo do carro e
    do mercado 10,1 → 9,7 m, TV da sala 7,1 → 6,7 m,
    chuva na telha 8,1 → 7,7 m, TV da janela
    8,6 → 8,2 m e mar do farol 21,4 → 20,8 m.
    `max_distance` médio 9,29 → 8,89 m.
26. MultiMesh de faixa > 35 m apertado ×0,97 em **13
    instâncias**, margem ≤ 1,35 m (peça fundida de
    rua, guarda da ponte, mureta, faixas e janelas do
    prédio norte). Faixa média dos MultiMesh visíveis
    40,15 → 39,46 m.

### Fechamento/QA

27. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    pipa em malha local faixa 36 m com material sem
    cull; 1 colisão nova nomeada, fora das rotas.
    Update da onda alterna metade por quadro e é
    defensivo contra referência liberada. Exclusões
    iguais às das fusões 13–29, agora incluindo
    `_onda30` nas referências vivas: personagem/
    vizinho/inspecionável/feixe não são tocados.
    Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 326 (igual).
28. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
29. QA físico completo da rota (abaixo): 20/20 PASS
    nos checks distintos, 0 erros de script.
30. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 29 (só acréscimos e os 3 registros de
    chamada da onda).

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.247, malhas visíveis 1.151 (na caixa da
casa 371), projetando sombra 326, faixa média 54,37 m,
materiais override únicos 437, superfícies 1.194,
vértices 1.321.778, GI ligado 260, corpos 1.077,
formas 1.085, MultiMesh visíveis 27 (2.655
instâncias), omnis 63, partículas 8 (amount 149),
vazios 235, margem média 2,34 m, fade de luz begin
médio 7,30 m, faixa média de rótulo 15,02 m, de
MultiMesh 40,15 m, de partícula 12,51 m,
`max_distance` médio de áudio 9,29 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): a rota completa fez **20 PASS, 0 FAIL, 0 erros
de script** na primeira versão; as capturas pegaram a
pipa sumindo de costas (cull), a prancha no meio da
passagem, o cavalete sobre a cama, o cesto atrás do
box e o compressor atrás do carro — corrigidos/
movidos, capturas refeitas e o resto da rota
(inspecionáveis, empurrão do pebolim, balanço da pipa,
sofá, porta, eras) rodou de novo com **7/7 PASS** e as
métricas iguais. Os 2 checks da onda são o empurrão
do pebolim e o balanço da pipa.

- Inspecionáveis 10/10; rota sala → hall → escada →
  topo PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior
  PASS; mesa bloqueia (`z=-11,91`), sofá bloqueia
  (`z=-8,48`); quintal/portão PASS; garagem até a
  bancada (1,08 m) PASS; calçadas sul e norte PASS.
- Empurrão do pebolim parou em `z=-10,87` (limite
  -11,20). Pipa balançando PASS (delta 0,265–0,323
  amostrado — balanço contínuo em tempo absoluto);
  porta do corredor abriu por proximidade
  (`rot=-1,58` a `-1,73` rad); era depois oculta a
  pipa e a volta para antes a restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.255 (5.247, +8 do detalhe/colisão/pipa), malhas
visíveis 1.153 (1.151, +2 do detalhe fundido/pipa),
malhas na casa 371 (igual), projetando sombra 326
(igual), faixa média 54,04 m (54,37), materiais
override únicos 438 (437, +1 da pipa sem cull),
superfícies 1.196 (1.194), vértices 1.334.678
(1.321.778, +12.900 do detalhe), GI ligado 260
(igual), corpos 1.078 e formas 1.086 (+1 colisão
nova), MultiMesh visíveis 27 (igual, instâncias
iguais 2.655), omnis 63 (zero luz nova), partículas
8/149 (igual), vazios 235 (igual), margem média
2,33 m (2,34), fade begin médio 7,24 m (7,30), faixa
média de rótulo 14,46 m (15,02), de MultiMesh
39,46 m (40,15), de partícula 12,28 m (12,51),
`max_distance` médio de áudio 8,89 m (9,29).

Capturas: `~/workspace/cinzas-capturas-24h-casa30/`
(pipa do quintal, pebolim do estar, prancha do quarto,
cavalete do quarto superior, cesta da cozinha, cesto
do banheiro — canto apertado, legível de perto — e
compressor da garagem legíveis no enquadramento;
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
- Peça de faixa 44 m some a 43 m, de faixa 33,5 m a
  32,5 m, janela viva de faixa 30,5 m a 29,5 m,
  detalhe fundido de faixa 16,8 m a 16,1 m, miúdo de
  interior de faixa 11,2 m a 10,6 m, peça de faixa
  20,2 m a 19,4 m, silhueta de faixa 56,5/49 m a
  55,2/47,8 m, peça de faixa 12,6 m a 12,0 m, de faixa
  18,2 m a 17,4 m, de faixa 61 m a 59,5 m, de faixa
  37 m a 36 m e de faixa 53,8 m a 52,6 m: de longe o
  detalhe some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir
  da sacada/janela ampla no aparelho se algum detalhe
  some cedo demais na vista do farol. Peça fundida de
  rua, guarda da ponte, mureta, faixas e janelas do
  prédio norte somem ~3% antes, pelo mesmo motivo.
- Rótulo pixel ≥ 0,003 some a 16,1 m em vez de 16,8 m
  e o pixel 0,002 a 12,0 m em vez de 12,6 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,12 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (15,2 →
  14,6 m) e a coluna de fumaça também (21,5 →
  20,8 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
