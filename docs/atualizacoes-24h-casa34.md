# Atualizações 24h — Onda 34 casa (2026-12-23)

Continuação da onda 33: **colisão que faltava,
polimento e otimização**. Primeiro o conserto: a
cadeira de balanço da sacada (onda 33) e o telescópio
(onda 29) ganharam colisão rente ao móvel, sem fechar
a faixa da porta da sacada. Depois um gesto por canto
que faltava, sem mover móvel nem estreitar rota —
ventilador de pé girando e oscilando no estar
superior, caixa de correio na calçada, cafeteira e
bule na mesa da cozinha, prateleira alta na garagem,
aspirador de pó no quarto 3 e pintura da Farolândia
na parede leste da sala — mais uma passada de
otimização só no que o diagnóstico da base mediu de
verdade (bandas de faixa 40,9/30,4/27,7/34,2/45,4/
52,9/56,5/55/14,6/13,6/10,6/9,4/15,9/17/17,9/19/
22,5/26,4/42/21,4 m por tamanho, omnis pequenos
2,2–3,0 m, médios 3,0–3,2 m e grandes 4,35–5,4 m,
spots azuis das janelas, comprimento do fade de luz,
rótulo além da leitura, partícula de faixa 13,4/19,3 m
e margem de perto, áudio 3D de geladeira/ventilador/
relógio/fogo/TV/chuva/mar e MultiMesh de faixa
> 35 m). Só `scripts/mundo.gd` + este documento +
harness `docs/ferramentas/qa_24h_casa34.*`. Roteiro/
falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.
Zero luz nova, nenhum asset novo.

**Contagem explícita: 29 itens** (7 visual/colisão +
18 otimização + 4 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em
peça < 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em
faixa ≥ 55 m, o `lod_bias` 0,75 restante, a limpeza
de skeleton sem skin, o GI de MultiMesh, a poda de
vazio e a banda de faixa 42 m (2,8–4 m) entraram no
código mas mediram **0 trocas / 0 apertadas / 0
desligados / 0 apertadas / 0 apertados / 0 limpos /
0 desligados / 0 podados / 0 apertadas** na base
(tudo sob exclusão/isento das frentes donas) e
**não** são contados. O diagnóstico também mediu o
bucket grande de faixa 48 m miúda (150 visíveis) e
faixa 80 m: são sobrancelha/corpo de personagem da
rua e ave no fio — excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/colisão (cantos guardados, sem poluir rota)

1. Colisões da sacada que faltavam: cadeira de balanço
   (0,75/3,62/-6,72, caixa 0,62×1,0×0,66) e telescópio
   (1,82/3,62/-6,42, caixa 0,56×1,0×0,56), só na era
   antes e rentes ao móvel — não atravessa mais a
   cadeira nem o tripé, e a faixa da porta da sacada
   continua livre (rota física da sacada PASS).
   Empurrão da cadeira no QA parou em `x=-0,12`
   (limite 0,35; a mesinha ao lado também bloqueia
   esse trecho, as duas caixas se somam).
2. Ventilador de pé no trecho oeste do estar superior
   (-4,55/3,13/-10,55), longe do sofá, da poltrona de
   leitura e da rota da janela ampla: base, coluna,
   grade circular e três pás girando com oscilação
   lenta da cabeça (malhas locais, animação em tempo
   absoluto alternando metade por quadro com as ondas
   2–33); 1 colisão própria fora das rotas. No depois,
   ventilador tombado no piso.
3. Caixa de correio na calçada em frente ao muro
   (-2,35/0/-1,95), borda oeste do caminho de entrada
   e fora da rota do portão: caixa azul de poste com
   bandeirinha vermelha e jornal enrolado no tubo;
   1 colisão própria. No depois, caixa tombada na
   calçada. (A primeira posição, dentro do quintal,
   ficava atrás do muro vista da rua — a captura pegou
   e foi deslocada para a calçada.)
4. Cafeteira elétrica e bule na mesa da cozinha
   (2,34/0,92/-13,78 e 2,62/-14,12), longe do jornal,
   da fruteira e do liquidificador do canto leste:
   corpo escuro com jarra de café e bule de inox ao
   lado. No depois, jarra tombada sobre a mesa. (A
   mesa já é cheia de itens antigos; a cafeteira lê de
   perto, atrás da fruteira vista de cima.)
5. Prateleira alta na parede oeste da garagem
   (4,68/2,28/-16,4), acima da faixa de passagem ao
   lado do carro e longe das varas e do compressor:
   três caixas etiquetadas e galão. No depois, caixa
   caída na faixa.
6. Aspirador de pó no canto noroeste do quarto 3
   (1,7/0/-15,65), oeste do mural e longe da estante,
   do baú e da porta da garagem: corpo vermelho,
   rodinhas, mangueira enrolada e tubo encostado;
   1 colisão própria. No depois, aspirador tombado.
   (As primeiras posições caíam sobre a escrivaninha
   e atrás da planta do canto — as capturas pegaram e
   foi deslocado duas vezes.)
7. Pintura da Farolândia na parede leste da sala
   (4,3/1,88/-11,0), trecho sul longe do mapa do
   bairro e do console: farol listrado sobre a praia
   à noite, feixe varrendo o mar, lua e reflexo na
   água. No depois, pintura caída no piso. (As
   primeiras posições caíam sobre o retrato/relógio
   da divisória e dentro da parede leste — as
   capturas pegaram e foi deslocada/ajustada; lê de
   perto, parcialmente atrás do cabideiro.)

### Otimização (passada pós-onda 33, medida no diagnóstico)

8. Peça de faixa 40,9 m com tamanho 1,5–4 m apertada
   para faixa 40,5 m e margem ≤ 1,6 m em **30
   malhas**; peça de faixa 30,4 m com tamanho 1,5–4 m
   apertada para faixa 30,0 m e margem ≤ 1,38 m em
   **32 malhas** (detalhe das ondas é isento e fica).
9. Peça de faixa 27,7 m com tamanho 1–2,8 m apertada
   para faixa 27,3 m e margem ≤ 1,28 m em **36
   malhas**; peça de faixa 34,2 m com tamanho 1,5–4 m
   apertada para faixa 33,8 m e margem ≤ 1,41 m em
   **23 malhas**.
10. Peça de faixa 45,4 m com tamanho 2,8–5 m apertada
    para faixa 45,0 m e margem ≤ 1,65 m em **50
    malhas**; peça de faixa 52,9 m com tamanho
    2,8–5 m apertada para faixa 52,5 m e margem
    ≤ 1,7 m em **34 malhas** (silhueta maior mantém
    a faixa).
11. Peça de faixa 56,5 m com tamanho ≥ 4 m apertada
    para faixa 55,9 m e margem ≤ 1,95 m em **40
    malhas**; peça de faixa 55 m com tamanho ≥ 5 m
    apertada para faixa 54,7 m e margem ≤ 2,1 m em
    **13 malhas**. Faixa média das malhas visíveis
    51,99 → 51,74 m (já contando o detalhe novo;
    harness próprio desta onda, consistente entre
    base e depois).
12. Peça de faixa 14,6 m com tamanho 1–2,8 m apertada
    para faixa 14,3 m e margem ≤ 1,09 m em **41
    malhas**; peça de faixa 13,6 m com tamanho
    1–1,5 m apertada para faixa 13,3 m e margem
    ≤ 1,05 m em **11 malhas** (inspecionável fora
    pela exclusão).
13. Peça de faixa 10,6 m com tamanho 0,6–1,5 m
    apertada para faixa 10,3 m e margem ≤ 0,99 m em
    **69 malhas**; peça de faixa 9,4 m com tamanho
    < 1 m apertada para faixa 9,15 m e margem
    ≤ 0,91 m em **76 malhas**.
14. Peça de faixa 15,9 m com tamanho 1,5–2,8 m
    apertada para faixa 15,6 m e margem ≤ 1,28 m em
    **33 malhas**; peça de faixa 17 m com tamanho
    < 1,5 m apertada para faixa 16,7 m e margem
    ≤ 1,24 m em **15 malhas**.
15. Peça de faixa 17,9 m com tamanho 0,6–2,8 m
    apertada para faixa 17,6 m e margem ≤ 1,19 m em
    **20 malhas**; peça de faixa 19 m com tamanho
    1,5–4 m apertada para faixa 18,7 m e margem
    ≤ 1,34 m em **25 malhas**.
16. Peças de faixa 22,5/26,4 m apertadas em **11 / 9
    malhas** (22,5 → 22,2 m tamanho 1–2,8 m;
    26,4 → 26,1 m tamanho 1,5–2,8 m).
17. Peça miúda de faixa 21,4 m com tamanho < 0,6 m
    apertada para faixa 21,1 m e margem ≤ 1,31 m em
    **4 malhas**.
18. Omnis pequenos de alcance 2,2–3,0 m e atenuação
    ≥ 1,7 sem sombra apertados em **4 luzes**
    (alcance −0,05 m, energia +2%) e omnis médios
    3,0–3,2 m e atenuação ≥ 1,6 sem sombra em **43
    luzes** (alcance −0,06 m, energia +2,2%; o miolo
    fica igual pela curva, corta a cauda). Fade begin
    acompanha (alcance + 3,5).
19. Omnis grandes 4,35–5,4 m sem sombra apertados em
    **11 luzes**: alcance −0,10 m com energia +3%.
    Fade begin acompanha (alcance + 3,5). Fade begin
    médio das luzes posicionais 7,04 → 6,98 m.
20. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,19/2,49 → 3,15/2,45 m com energia
    +1,5%. Fade begin acompanha (alcance + 3,5).
21. Comprimento do fade de luz posicional apertado
    de 1,35 → 1,29 m em **65 luzes** (begin igual; a
    luz some 0,06 m antes no fim do fade, onde já
    está quase apagada).
22. Rótulo além da leitura apertado em **36
    rótulos**: pixel ≥ 0,003 com faixa 14,6 → 14,3 m,
    pixel 0,002 com faixa 10,6 → 10,3 m e margem de
    faixa ≥ 10,3 m → 0,67 m. Faixa média dos rótulos
    13,14 → 12,87 m.
23. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 13,4 → 13,15 m
    (poeira de ambiente fica), coluna de fumaça
    19,3 → 19,0 m, margem 0,83 → 0,80 m nesses e
    margem 0,78 → 0,75 m no vapor/poeira de perto
    (faixa ≤ 13 m). Faixa média das partículas
    visíveis 11,79 → 11,69 m.
24. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    5,55 → 5,42 m, relógio 4,25 → 4,12 m, fogo do
    carro e do mercado 8,9 → 8,72 m, TV da sala
    6,05 → 5,92 m, chuva na telha 7,0 → 6,85 m, TV da
    janela 7,5 → 7,35 m e mar do farol 19,3 → 19,0 m.
    `max_distance` médio 8,11 → 7,95 m.
25. MultiMesh de faixa > 35 m apertado ×0,98 em **1
    instância**, margem ≤ 1,2 m.

### Fechamento/QA

26. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    ventilador em malhas locais faixa 36 m; 5 colisões
    novas nomeadas, fora das rotas. Update da onda
    alterna metade por quadro e é defensivo contra
    referência liberada. Exclusões iguais às das
    fusões 13–33, agora incluindo `_onda34` nas
    referências vivas: personagem/vizinho/
    inspecionável/feixe não são tocados. Omnis
    visíveis seguem 63 (zero luz nova), projetando
    sombra 325 (igual).
27. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
28. QA físico da rota completa (abaixo): 22/22 PASS
    nos checks distintos, 0 erros de script.
29. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 33 (só acréscimos e os 3 registros de
    chamada da onda). Integridade conferida: 266
    funções, nenhuma duplicada.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes; harness próprio desta onda — bate com o
fechamento da onda 33): nós 5.254, malhas visíveis
1.060 (na caixa da casa 367), projetando sombra 325,
faixa média 51,99 m, materiais override únicos 437,
superfícies 1.103, vértices 1.296.387, GI ligado 256,
corpos 1.081, formas 1.089, MultiMesh visíveis 108
(3.803 instâncias), omnis 63, spots 2, partículas 8
(amount 149), vazios 180, margem média 2,38 m, fade
de luz begin médio 7,04 m, faixa média de rótulo
13,14 m, de MultiMesh 20,89 m, de partícula 11,79 m,
`max_distance` médio de áudio 8,11 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo; harness `docs/ferramentas/qa_24h_casa34.gd`,
player nomeado `Marley` porque as portas abrem por
proximidade do nó irmão): a rota fez **22 PASS,
0 FAIL, 0 erros de script** — sala → hall (contornando
mesinha de mármore e baú jeans pelo sul) → escada
1,30 m com patamar (y=1,61) → topo (y=3,02) → janela
ampla → sacada pela porta que abre → quarto superior
→ garagem até encostar na bancada, mais empurrões
nos móveis novos e nas colisões da sacada. As
capturas pegaram a caixa de correio atrás do muro, o
aspirador sobre a escrivaninha e depois atrás da
planta, e a pintura sobre o retrato/relógio e depois
dentro da parede — deslocados, capturas refeitas e a
rota rodou de novo com **22/22 PASS**.

- Inspecionáveis 10/10; empurrões: cesta de piquenique
  (onda 33) `z=-5,95`, cadeira de balanço `x=-0,12`
  (limite 0,35), ventilador de pé `x=-3,91` (limite
  -4,2), caixa de correio `z=-2,09` (limite -1,65,
  face norte da caixa), aspirador `z=-16,27` (limite
  -16,15).
- Sofá bloqueia (`z=-8,48`); estar superior livre para
  leste (`x=3,16`) e para sul (`z=-8,15`); calçada sul
  livre (`x=1,62`); ventilador girando PASS (delta
  10,97 amostrado — giro contínuo em tempo absoluto)
  e cadeira de balanço balançando PASS (delta 0,029);
  era depois oculta os inspecionáveis do antes e a
  volta para antes os restaura (10/10).

Métricas depois (era antes, diagnóstico isolado): nós
5.274 (5.254, +20 do detalhe/colisões/ventilador),
malhas visíveis 1.064 (1.060, +4 do detalhe fundido/
ventilador), malhas na casa 370 (+3), projetando
sombra 325 (igual), faixa média 51,74 m (51,99),
materiais override únicos 437 (igual), superfícies
1.107 (1.103), vértices 1.302.525 (1.296.387, +6.138
do detalhe), GI ligado 256 (igual), corpos 1.086 e
formas 1.094 (+5 colisões novas), MultiMesh visíveis
108 (igual, instâncias iguais 3.803), omnis 63 (zero
luz nova), partículas 8/149 (igual), vazios 180
(igual), margem média 2,37 m (2,38), fade begin
médio 6,98 m (7,04), faixa média de rótulo 12,87 m
(13,14), de MultiMesh 20,88 m (20,89), de partícula
11,69 m (11,79), `max_distance` médio de áudio 7,95 m
(8,11).

Capturas: `~/workspace/cinzas-capturas-24h-casa34/`
(ventilador do estar, caixa de correio da calçada,
cafeteira da cozinha, prateleira da garagem,
aspirador do quarto 3, pintura da sala e cadeira de
balanço da sacada; VM/llvmpipe via Xvfb/OpenGL3 —
não são prova de textura final nem do aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da
  VM (headless/llvmpipe). `MONTAR_MS` variou demais
  sob carga paralela para provar ganho. Ganho de
  FPS/calor no aparelho não foi medido aqui: o que foi
  medido é contagem de malha/nó/faixa, alcance/fade de
  luz, faixa de rótulo/partícula/MultiMesh e
  `max_distance` de áudio e a rota física. O detalhe
  novo adiciona +4 malhas líquidas visíveis na era
  antes.
- A passagem cozinha/quarto 3 → garagem cunha em
  móveis pré-existentes (medido nesta onda, não
  mexido por ser fora do escopo da frente): pelo
  quarto 3, a estante da parede leste (x3,96–4,41,
  z-17,0–-15,8) com a parede fundo (z=-15,15) deixa
  vão de 0,65 m para cápsula de 0,68 m; pela cozinha,
  cadeiras/mesa/carrinho cunham o steering do QA nos
  cantos. A rota física provada até a bancada foi
  dentro da garagem (faixa norte até encostar). Vale
  conferir andando no aparelho se a porta da garagem
  é alcançável a pé e, se não for, abrir passagem numa
  onda própria.
- A rede da sacada oeste segue sem colisão (tecido
  pendurado a ~0,6 m do piso; colisão ali fecharia a
  sacada oeste inteira). Andar até lá atravessa a rede
  visualmente — conferir no aparelho.
- Peça de faixa 40,9 m some a 40,5 m, de faixa 30,4 m
  a 30,0 m, de faixa 27,7 m a 27,3 m, de faixa
  34,2 m a 33,8 m, silhueta de faixa 45,4/52,9 m a
  45,0/52,5 m, de faixa 56,5/55 m a 55,9/54,7 m,
  detalhe fundido de faixa 14,6/13,6 m a 14,3/13,3 m,
  miúdo de interior de faixa 10,6/9,4 m a 10,3/9,15 m
  e peça de faixa 15,9/17/17,9/19/22,5/26,4/21,4 m a
  15,6/16,7/17,6/18,7/22,2/26,1/21,1 m: de longe o
  detalhe some antes (já ilegível nessa distância);
  a silhueta maior que a banda continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho
  se algum detalhe some cedo demais na vista do
  farol.
- Rótulo pixel ≥ 0,003 some a 14,3 m em vez de 14,6 m
  e o pixel 0,002 a 10,3 m em vez de 10,6 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis pequenos/médios/grandes e
  dos spots das janelas com energia compensada é
  calculado pela curva de atenuação, não medido em
  pixel: o miolo deve ficar igual e a cauda mais
  contida, mas só o print no aparelho confirma que a
  casa, a rua e os feixes azuis não escureceram. Fade
  de luz 0,06 m mais curto pode deixar o fim do fade
  um pouco mais perceptível ao se afastar — conferir
  andando pela rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (13,4 →
  13,15 m) e a coluna de fumaça também (19,3 →
  19,0 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
