# Atualizações 24h — Onda 32 casa (2026-12-23)

Continuação da onda 31: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — móbile de aviõezinhos
girando no quarto do Marley, quadro de recados na
cozinha, revisteiro ao lado da estante da sala,
bicicleta pendurada na garagem, skate encostado no
hall, prateleira de troféus no quarto superior e
planta pendente na grade da sacada — mais uma passada
de otimização só no que o diagnóstico da base mediu
de verdade (bandas de faixa 42,2/31,7/28,8/35,2/46,7/
54/58,2/15,5/14,5/11,5/10,1/16,8/17,5/18,8/20/23,4/
27,3 m por tamanho, omnis médios 3,18–3,31 m e
grandes 4,72–5,57 m, spots azuis das janelas,
comprimento do fade de luz, rótulo além da leitura,
partícula de faixa 14,1/20,2 m e margem de perto,
áudio 3D de geladeira/ventilador/relógio/fogo/TV/
chuva/mar e MultiMesh de faixa > 35 m). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente. Zero luz nova,
nenhum asset novo.

**Contagem explícita: 28 itens** (7 visual/espaço +
17 otimização + 4 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em peça
< 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em faixa
≥ 55 m, o `lod_bias` 0,75 restante, a limpeza de
skeleton sem skin, o GI de MultiMesh, a poda de vazio
e a banda de faixa 62 m miúda entraram no código mas
mediram **0 trocas / 0 apertadas / 0 desligados / 0
apertadas / 0 apertados / 0 limpos / 0 desligados / 0
podados / 0 apertadas** na base (tudo sob
exclusão/isento das frentes donas) e **não** são
contados. O diagnóstico também mediu o bucket grande
de faixa 48 m miúda (150 visíveis) e faixa 80 m: são
sobrancelha/corpo de personagem da rua e ave no fio —
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Móbile de aviõezinhos no quarto do Marley
   (-3,3/2,32/-12,9), sobre a cabeceira e longe da
   prancha/violino da parede leste: quatro aviõezinhos
   coloridos girando devagar (1 malha local, animação
   em tempo absoluto alternando metade por quadro com
   as ondas 2–31), fios até o teto. No depois, avião
   caído no piso.
2. Quadro de recados na divisória leste da cozinha
   (3,58/1,78/-12,75), longe do calendário da parede
   sul e do pano de prato: cortiça com foto do farol
   e seis recadinhos coloridos. No depois, recado
   caído no piso. (A primeira posição era um
   calendário sobre a janela/calendário existente — a
   captura pegou e virou quadro na divisória.)
3. Revisteiro ao lado da estante da sala
   (0,85/0,2/-10,55), fora da rota sala–cozinha:
   caixa de madeira com cinco revistas coloridas e
   jornal dobrado; 1 colisão própria fora das rotas.
   No depois, revista caída no piso. (As primeiras
   posições ficavam escondidas atrás da mesa lateral
   do sofá e do piano — as capturas pegaram e foi
   deslocado para o canto da estante.)
4. Bicicleta pendurada na parede leste da garagem
   (6,3/1,05/-14,9), longe das ferramentas da parede
   oeste: quadro vermelho, rodas com raios, selim e
   guidão nos ganchos. No depois, roda solta
   encostada no piso. (A bancada fica na frente:
   legível de perto.)
5. Skate encostado na parede leste do hall
   (6,32/0,52/-8,65), trecho norte além dos patins e
   longe do suporte de guarda-chuvas: shape azul com
   faixa amarela, rodas e capacete no piso. No
   depois, skate caído de rodas para cima. (As
   primeiras posições caíam fora do hall, na parede
   da piscina — as capturas pegaram e foi deslocado
   para dentro; canto escuro, atrás do corrimão da
   escada, legível de perto.)
6. Prateleira de troféus na parede sul do quarto
   superior (-0,75/4,82/-14,74), trecho leste longe
   do cavalete e do teclado: três troféus dourados e
   medalhas penduradas. No depois, troféu caído no
   piso. (A primeira posição, na parede leste, caía
   dentro do guarda-roupa — a captura pegou e foi
   deslocada para a parede sul.)
7. Planta pendente na grade da sacada
   (-1,4/4,32/-6,18), trecho oeste longe da rede, do
   catavento e do telescópio do leste: vaso de barro
   pendurado com folhas caindo. No depois, vaso
   quebrado no piso da sacada. (A primeira posição
   ficava na frente da porta da sacada — deslocada
   para oeste; as folhas leem pouco atrás da grade.)

### Otimização (passada pós-onda 31, medida no diagnóstico)

8. Peça de faixa 42,2 m com tamanho 1,5–4 m apertada
   para faixa 41,5 m e margem ≤ 1,75 m em **30
   malhas**; peça de faixa 31,7 m com tamanho
   1,5–4 m apertada para faixa 31,0 m e margem
   ≤ 1,5 m em **32 malhas** (detalhe das ondas é
   isento e fica).
9. Peça de faixa 28,8 m com tamanho 1–2,8 m apertada
   para faixa 28,2 m e margem ≤ 1,4 m em **31
   malhas**; peça de faixa 35,2 m com tamanho
   1,5–2,8 m apertada para faixa 34,7 m e margem
   ≤ 1,5 m em **23 malhas**.
10. Peça de faixa 46,7 m com tamanho 2,8–5 m apertada
    para faixa 46,0 m e margem ≤ 1,8 m em **26
    malhas**; peça de faixa 54 m com tamanho
    2,8–4 m apertada para faixa 53,4 m e margem
    ≤ 1,85 m em **34 malhas** (silhueta maior mantém
    a faixa).
11. Peça de faixa 58,2 m com tamanho ≥ 4 m apertada
    para faixa 57,3 m e margem ≤ 2,1 m em **40
    malhas**. Faixa média das malhas visíveis
    52,47 → 52,21 m (já contando o detalhe novo;
    harness próprio desta onda, consistente entre
    base e depois).
12. Peça de faixa 15,5 m com tamanho 1–2,8 m apertada
    para faixa 15,0 m e margem ≤ 1,2 m em **41
    malhas**; peça de faixa 14,5 m com tamanho
    1–1,5 m apertada para faixa 14,0 m e margem
    ≤ 1,15 m em **11 malhas** (inspecionável fora
    pela exclusão).
13. Peça de faixa 11,5 m com tamanho 0,6–1,5 m
    apertada para faixa 11,0 m e margem ≤ 1,1 m em
    **69 malhas**; peça de faixa 10,1 m com tamanho
    < 1 m apertada para faixa 9,7 m e margem ≤ 1,0 m
    em **76 malhas**.
14. Peça de faixa 16,8 m com tamanho 1,5–2,8 m
    apertada para faixa 16,3 m e margem ≤ 1,4 m em
    **33 malhas**; peça de faixa 17,5 m com tamanho
    0,6–2,8 m apertada para faixa 17,0 m e margem
    ≤ 1,35 m em **8 malhas**.
15. Peça de faixa 18,8 m com tamanho 0,6–2,8 m
    apertada para faixa 18,3 m e margem ≤ 1,3 m em
    **20 malhas**; peça de faixa 20 m com tamanho
    1,5–4 m apertada para faixa 19,4 m e margem
    ≤ 1,45 m em **25 malhas**.
16. Peças de faixa 23,4/27,3 m apertadas em **11 / 9
    malhas** (23,4 → 22,9 m tamanho 1–2,8 m;
    27,3 → 26,8 m tamanho 1,5–2,8 m).
17. Omnis médios de alcance 3,18–3,31 m e atenuação
    ≥ 1,6 sem sombra apertados em **39 luzes**:
    alcance −0,08 m com energia +3% (o miolo fica
    igual pela curva; corta a cauda). Fade begin
    acompanha (alcance + 3,5).
18. Omnis grandes 4,72–5,57 m sem sombra apertados
    em **10 luzes**: alcance −0,14 m com energia
    +4%. Fade begin acompanha (alcance + 3,5). Fade
    begin médio das luzes posicionais 7,16 → 7,10 m.
19. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,30/2,60 → 3,24/2,54 m com energia +2%.
    Fade begin acompanha (alcance + 3,5).
20. Comprimento do fade de luz posicional apertado
    de 1,50 → 1,42 m em **65 luzes** (begin igual; a
    luz some 0,08 m antes no fim do fade, onde já
    está quase apagada).
21. Rótulo além da leitura apertado em **39
    rótulos**: pixel ≥ 0,003 com faixa 15,5 → 15,0 m,
    pixel 0,002 com faixa 11,5 → 11,0 m e margem de
    faixa ≥ 11,0 m → 0,75 m. Faixa média dos rótulos
    13,95 → 13,50 m.
22. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 14,1 → 13,7 m
    (poeira de ambiente fica), coluna de fumaça
    20,2 → 19,7 m, margem 0,9 → 0,86 m nesses e
    margem 0,85 → 0,81 m no vapor/poeira de perto
    (faixa ≤ 13 m). Faixa média das partículas
    visíveis 12,08 → 11,98 m.
23. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    5,9 → 5,7 m, relógio 4,6 → 4,4 m, fogo do carro
    e do mercado 9,4 → 9,1 m, TV da sala 6,4 → 6,2 m,
    chuva na telha 7,4 → 7,2 m, TV da janela
    7,9 → 7,7 m e mar do farol 20,2 → 19,7 m.
    `max_distance` médio 8,57 → 8,31 m.
24. MultiMesh de faixa > 35 m apertado ×0,97 em **1
    instância**, margem ≤ 1,25 m.

### Fechamento/QA

25. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    móbile em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada. Exclusões iguais às das fusões 13–31,
    agora incluindo `_onda32` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz
    nova), projetando sombra 325 (igual).
26. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
27. QA físico da rota (abaixo): 10/10 PASS nos checks
    distintos, 0 erros de script.
28. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 31 (só acréscimos e os 3 registros de
    chamada da onda).

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes; harness próprio desta onda — bate com o
fechamento da onda 31): nós 5.238, malhas visíveis
1.056 (na caixa da casa 365), projetando sombra 325,
faixa média 52,47 m, materiais override únicos 437,
superfícies 1.099, vértices 1.279.041, GI ligado 256,
corpos 1.079, formas 1.087, MultiMesh visíveis 108
(3.803 instâncias), omnis 63, spots 2, partículas 8
(amount 149), vazios 180, margem média 2,39 m, fade
de luz begin médio 7,16 m, faixa média de rótulo
13,95 m, de MultiMesh 20,91 m, de partícula 12,08 m,
`max_distance` médio de áudio 8,57 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): a rota fez **10 PASS, 0 FAIL, 0 erros de
script**; as capturas pegaram o calendário sobre o
existente, o revisteiro escondido atrás da mesa do
sofá e depois do piano, o skate fora do hall na
parede da piscina, os troféus dentro do guarda-roupa
e a planta na frente da porta da sacada —
corrigidos/deslocados, capturas refeitas e a rota
rodou de novo com **10/10 PASS**. Os 2 checks da onda
são o empurrão do revisteiro e o giro do móbile.

- Inspecionáveis 10/10; empurrão da caixa de som
  (onda 31) parou em `z=-8,63` (limite -7,95);
  empurrão do revisteiro parou em `z=-9,99` (limite
  -10,0 — face norte do revisteiro).
- Sofá bloqueia (`z=-8,48`); estar superior livre
  para leste (`x=3,16`) e para sul (`z=-8,15`);
  calçada sul livre (`x=1,62`); móbile girando PASS
  (delta 0,072–0,074 amostrado — giro contínuo em
  tempo absoluto); era depois oculta os
  inspecionáveis do antes e a volta para antes os
  restaura (10/10).

Métricas depois (era antes, diagnóstico isolado): nós
5.246 (5.238, +8 do detalhe/colisão/móbile), malhas
visíveis 1.058 (1.056, +2 do detalhe fundido/móbile),
malhas na casa 366 (+1), projetando sombra 325
(igual), faixa média 52,21 m (52,47), materiais
override únicos 437 (igual), superfícies 1.101
(1.099), vértices 1.290.315 (1.279.041, +11.274 do
detalhe), GI ligado 256 (igual), corpos 1.080 e
formas 1.088 (+1 colisão nova), MultiMesh visíveis
108 (igual, instâncias iguais 3.803), omnis 63 (zero
luz nova), partículas 8/149 (igual), vazios 180
(igual), margem média 2,38 m (2,39), fade begin
médio 7,10 m (7,16), faixa média de rótulo 13,50 m
(13,95), de MultiMesh 20,90 m (20,91), de partícula
11,98 m (12,08), `max_distance` médio de áudio 8,31 m
(8,57).

Capturas: `~/workspace/cinzas-capturas-24h-casa32/`
(móbile do quarto, quadro de recados, revisteiro,
bicicleta da garagem — bancada na frente, legível de
perto —, skate do hall — escuro atrás do corrimão —,
troféus do quarto superior e planta da sacada —
folhas pouco legíveis atrás da grade; VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho).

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
- O móbile fica à altura da cabeça sobre a cabeceira,
  sem colisão (como a rede e o telescópio): andar até
  lá atravessa os aviõezinhos visualmente. Conferir
  no aparelho se vale subir o móbile ou tirar.
- Peça de faixa 42,2 m some a 41,5 m, de faixa
  31,7 m a 31,0 m, de faixa 28,8 m a 28,2 m, de faixa
  35,2 m a 34,7 m, silhueta de faixa 46,7/54 m a
  46,0/53,4 m, de faixa 58,2 m a 57,3 m, detalhe
  fundido de faixa 15,5/14,5 m a 15,0/14,0 m, miúdo
  de interior de faixa 11,5/10,1 m a 11,0/9,7 m e
  peça de faixa 16,8/17,5/18,8/20/23,4/27,3 m a
  16,3/17,0/18,3/19,4/22,9/26,8 m: de longe o detalhe
  some antes (já ilegível nessa distância); a
  silhueta maior que a banda continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho
  se algum detalhe some cedo demais na vista do
  farol.
- Rótulo pixel ≥ 0,003 some a 15,0 m em vez de 15,5 m
  e o pixel 0,002 a 11,0 m em vez de 11,5 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,08 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (14,1 →
  13,7 m) e a coluna de fumaça também (20,2 →
  19,7 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
