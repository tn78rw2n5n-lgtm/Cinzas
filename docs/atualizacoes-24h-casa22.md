# Atualizações 24h — Onda 22 casa (2026-12-23)

Continuação da onda 21: **polimento, otimização e espaço**.
Um gesto por canto que faltava, sem mover móvel nem
estreitar rota — caixa de correio com jornal no muro do
quintal, samambaia suspensa balançando na varanda,
cabideiro com chapéus no hall da escada, quadro de
cortiça no escritório superior, prateleira de miniaturas
no quarto 3, cesto de revistas no estar superior e
prateleira suspensa no quarto superior — mais uma passada
de otimização só no que o diagnóstico da base mediu de
verdade (peça de faixa 80 m e de faixa 70–72 m com
tamanho < 4 m, omnis de rua/mercado com alcance ≥ 8,5 m,
luzes azuis de lua/janela/totem com alcance ≥ 5,2 m,
rótulo além da leitura, partícula além da leitura, áudio
de fogo com `max_distance` 19 m, MultiMesh de faixa
> 60 m e poça do farol com faixa 115 m). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 19 itens** (7 visual/espaço + 9
otimização + 3 fechamento/QA). O dedupe de material/forma,
a poda de vazio e o desligamento de GI em peça pequena de
faixa longa entraram no código mas mediram **0 trocas /
0 podados / 0 desligados** na base (as 33 peças de GI
estão sob exclusão/isentas das frentes donas) e **não**
são contados. O diagnóstico também mediu que a margem de
histerese ≥ 6 m restante é personagem (Corpo faixa 80,
19 malhas) ou isento do farol/palmeira — fora de alcance,
sem item.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Caixa de correio no muro oeste do portão (-5,9/-2,78),
   canto sudoeste livre da rota do portão, do canteiro e
   da fonte: caixa azul com tampa curva, bandeirinha,
   jornal enrolado e cartas; 1 colisão própria fora das
   rotas (empurrão do QA bloqueia na face). No depois,
   tampa e jornal no chão. (A primeira posição, a leste
   do portão, ficou espremida entre a horta e o muro e o
   QA não provava a colisão — movida para o canto livre
   e rodada refeita.)
2. Samambaia suspensa na viga da varanda (-4,3/2,62/
   -6,25), trecho oeste livre da sapateira e da porta:
   vaso de barro pendurado por três cordas, folhas
   caindo em volta, balançando no vento da noite com
   rajada lenta (1 malha local, animação em tempo
   absoluto alternando metade por quadro com as ondas
   2–21). No depois, vaso quebrado no piso da varanda.
3. Cabideiro na parede leste do hall da escada (x6,36,
   y1,78, z-8,8), suspenso longe da rota da escada:
   régua com ganchos, dois chapéus e uma bolsa pendurada.
   No depois, chapéu caído no degrau.
4. Quadro de cortiça na parede leste do escritório
   superior (x4,38, y4,52, z-9,6), suspenso sobre a mesa, abaixo da prateleira de livros existente,
   superior: cortiça com seis recados presos por
   percevejos. No depois, recado caído sobre a mesa.
5. Prateleira de miniaturas na parede sul do quarto 3
   (x1,15, y1,62, z-18,24), suspensa sobre a
   escrivaninha: três carrinhos de coleção com rodas e
   um aviãozinho na ponta. No depois, carrinho caído no
   chão.
6. Cesto de revistas na ponta oeste do sofá do estar
   superior (-2,98/3,38/-9,3), longe da rota da sacada:
   cesto de palha com quatro revistas e jornal dobrado;
   1 colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, revista espalhada no
   piso.
7. Prateleira suspensa na divisória sul do quarto
   superior (x-4,95, y4,95, z-12,42), trecho oeste livre
   da rota da porta: cinco livros, caixinha e planta
   pendente na ponta. No depois, livro caído no piso.

### Otimização (passada pós-onda 21, medida no diagnóstico)

8. Peça de faixa 80 m com tamanho < 4 m apertada para
   faixa 68 m e margem ≤ 3 m em **14 malhas** (o
   diagnóstico mediu 35 candidatas; 21 estão sob
   exclusão/isentas das frentes donas e ficaram como
   estão; silhueta ≥ 4 m mantém a faixa).
9. Peça de faixa 70–72 m com tamanho < 4 m apertada
   para faixa 60 m e margem ≤ 3 m em **54 malhas**
   (detalhe de bairro longe, ilegível nessa distância;
   silhueta ≥ 4 m mantém a faixa). Faixa média das
   malhas visíveis 56,48 → 55,69 m (já contando o
   detalhe novo).
10. Omnis de rua/mercado com alcance ≥ 8,5 m apertados
    em **4 luzes**: postes azuis da rua 8,5 → 7,4 m com
    energia +15% e omni do mercado 9 → 7,8 m com energia
    +18% (o miolo fica igual pela curva; corta a cauda
    que invadia a rua/casa vizinha). Fade begin acompanha
    (alcance + 3,5).
11. Luzes azuis de lua/janela ampla/totem (alcance
    5,2–6,0 m, atenuação ~1,6) apertadas em **4 luzes**:
    alcance −0,8 m com energia +12% (o feixe no miolo
    fica igual, a cauda no cômodo/rua vizinha corta).
    Fade begin acompanha (alcance + 3,5). Fade begin
    médio das luzes posicionais 8,14 → 8,02 m.
12. Rótulo além da leitura apertado em **27 rótulos**:
    placa pixel 0,004 com faixa 30 → 26 m (21) e número
    pixel 0,002 com faixa 24 → 20 m (6), margem → 1,4 m:
    texto ilegível além disso. Faixa média dos rótulos
    24,65 → 21,95 m.
13. Faixa de partícula além da leitura apertada em
    **7 emissores**: coluna de fumaça 33 → 29 m, poeira
    do bairro do depois 28 → 24 m, fogo/fumaça 27 → 24 m
    (antes e depois), poeira da janela da sala 13 → 11 m.
    Vapor e mariposas de perto ficam como estão. Faixa
    média das partículas visíveis 17,65 → 16,15 m.
14. Áudio de fogo com `max_distance` 19 → 16 m em
    **2 emissores** (carro e mercado; `unit_size` 2,5 e
    volume no miolo iguais; mar do farol, unit 9, fica
    como está). `max_distance` médio 15,2 → 14,6 m.
15. MultiMesh de faixa > 60 m apertado ×0,85 em
    **2 instâncias**: guarda da ponte do canal 4
    104 → 88,4 m e poste do alambrado 64 → 54,4 m,
    margem ≤ 3 m. Faixa média dos MultiMesh visíveis
    21,78 → 21,55 m.
16. Poça do farol (faixa 115 m, chão longe) apertada
    para faixa 90 m e margem ≤ 3 m em **4 malhas**: a
    poça some antes de muito longe, já ilegível nessa
    distância; a silhueta grande do bairro continua na
    faixa antiga.

### Fechamento/QA

17. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    samambaia em malha local faixa 36 m; 2 colisões
    novas nomeadas, fora das rotas. Update da onda
    alterna metade por quadro e é defensivo contra
    referência liberada.
18. Exclusões iguais às das fusões 13–21, agora
    incluindo `_onda22` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
19. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 21/21 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.152, malhas visíveis 1.036 (na caixa da
casa 340), projetando sombra 294, faixa média 56,48 m,
materiais override únicos 436, superfícies 1.079,
vértices 1.150.874, GI ligado 262, corpos 1.066, formas
1.074, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,45 m, fade de luz begin médio 8,14 m, faixa média de
rótulo 24,65 m, de MultiMesh 21,78 m, de partícula
17,65 m, `max_distance` médio de áudio 15,2 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **21 PASS, 0 FAIL, 0 erros de script**
(os 3 checks da onda são os empurrões do correio e do
cesto de revistas e a animação da samambaia; a primeira
rodada pegou o correio espremido entre a horta e o muro
sem provar a colisão — movido para o canto sudoeste do
quintal e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,49`);
  quintal/portão PASS; garagem até a bancada (1,08 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do correio parou em `z=-3,36` (limite -3,10);
  empurrão do cesto de revistas parou em `x=-3,62`
  (limite -3,35). Samambaia balançando PASS (delta 0,14
  amostrado em 2 s — oscilação de vento, não salto);
  porta do corredor abriu por proximidade (`rot=-1,78`
  rad); era depois oculta a samambaia e a volta para
  antes a restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.162 (5.152, +10 do detalhe/colisões/samambaia), malhas
visíveis 1.038 (1.036, +2 do detalhe fundido/samambaia),
malhas na casa 340 (igual), projetando sombra 294
(igual), faixa média 55,69 m (56,48), materiais override
únicos 436 (igual), superfícies 1.081 (1.079), vértices
1.161.848 (1.150.874, +10.974 do detalhe), GI ligado 262
(igual), corpos 1.068 e formas 1.076 (+2 colisões novas),
MultiMesh visíveis 108 (igual, instâncias iguais 3.803),
omnis 63 (zero luz nova), partículas 8/149 (igual),
vazios 226 (igual), margem média 2,45 m (igual), fade
begin médio 8,02 m (8,14), faixa média de rótulo 21,95 m
(24,65), de MultiMesh 21,55 m (21,78), de partícula
16,15 m (17,65), `max_distance` médio de áudio 14,6 m
(15,2).

Capturas: `~/workspace/cinzas-capturas-24h-casa22/`
(14 PNGs: varanda/samambaia, hall/cabideiro,
escritório/cortiça — baixada depois da primeira captura,
que a mostrava parcialmente atrás da prateleira de
livros existente — e quarto superior/prateleira legíveis
no enquadramento; correio aparece pequeno atrás da grade
do muro e cesto parcialmente atrás do braço do sofá; a
do quarto 3 ficou dentro de um objeto escuro e não prova
as miniaturas — essas valem pela posição suspensa fora
das rotas, sem colisão nova. VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes. `MONTAR_MS` variou demais para provar ganho.
  Ganho de FPS/calor no aparelho não foi medido aqui: o
  que foi medido é contagem de malha/nó/faixa, alcance/
  fade de luz, faixa de rótulo/partícula/MultiMesh,
  `max_distance` de áudio e a rota física. O detalhe novo
  adiciona +2 malhas líquidas visíveis na era antes.
- Peça de faixa 80 m com tamanho < 4 m some a 68 m e a
  de faixa 70–72 m some a 60 m: de longe o detalhe de
  bairro some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir da
  sacada/janela ampla no aparelho se algum detalhe some
  cedo demais na vista do farol. Poça do farol some a
  90 m em vez de 115 m e guarda da ponte/poste do
  alambrado somem ~15% antes, pelo mesmo motivo.
- Placa some a 26 m em vez de 30 m e número de casa a
  20 m em vez de 24 m: de longe o texto some (já
  ilegível nessa distância).
- Alcance menor dos postes azuis, do omni do mercado e
  das luzes azuis de lua/janela/totem com energia
  compensada é calculado pela curva de atenuação, não
  medido em pixel: o miolo deve ficar igual e a cauda
  mais contida, mas só o print no aparelho confirma que
  a rua, o mercado e os feixes azuis não escureceram.
- `max_distance` de áudio de fogo menor corta o emissor
  mais cedo: no fim da faixa antiga a atenuação já era
  ~0, mas o fogo de fundo some alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Coluna de fumaça e poeira do bairro somem alguns
  metros antes (33 → 29 m e 28 → 24 m): de muito longe
  a fumaça/poeira some antes do resto da cena — conferir
  da sacada no aparelho.
