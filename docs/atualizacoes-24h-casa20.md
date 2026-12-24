# Atualizações 24h — Onda 20 casa (2026-12-23)

Continuação da onda 19: **polimento, otimização e espaço**.
A casa guardada nos cantos que faltavam, um gesto por
cômodo sem mover móvel nem estreitar rota — quadro do farol
sobre a cabeceira do quarto superior, baú de cobertores no
quarto dos pais, suporte de papel-toalha na cozinha,
prateleira de vinis na sala, toalheiro no banheiro, escada
de mão e baldes no fundo da garagem e catavento girando na
grade leste da sacada — mais uma passada de otimização só
no que o diagnóstico da base mediu de verdade (skeleton
path ocioso em malha estática, MultiMesh distante com
margem de 6 m, omni do mercado com alcance 11 m, fade de
luz fora do padrão, número de casa com faixa 36 m, faixa
de partícula além da leitura e áudio 3D com
`max_distance` além da audibilidade). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 17 itens** (7 visual/espaço + 7
otimização + 3 fechamento/QA). O dedupe de material/forma,
a poda de vazio e o aperto de peça pequena com faixa
> 60 m entraram no código mas mediram **0 trocas / 0
podados / 0 apertadas** na base (as peças pequenas de
faixa longa estão sob exclusão/isentas das frentes donas
ou na área do farol, onde a faixa é necessária para ler
da sacada) e **não** são contados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Quadro do farol sobre a cabeceira do quarto superior
   (-3,4/5,08/-14,92), entre a janela oeste e o espelho
   leste: paisagem pintada com céu, mar, areia, torre
   listrada, feixe e lua. No depois, torto com o vidro
   rachado.
2. Baú de cobertores no canto sudoeste do quarto dos pais
   (-5,55/-17,75), longe da poltrona e da rota da porta:
   baú de madeira com fecho, manta dobrada e travesseiro
   guardado em cima; 1 colisão própria fora das rotas
   (empurrão do QA bloqueia na face). No depois, baú
   deslocado e manta no chão.
3. Suporte de papel-toalha na parede do fundo da cozinha
   (x1,55, y1,58, z-14,72), oeste do filtro e suspenso
   fora da área de trabalho: rolo com ponta solta e pano
   de prato listrado no gancho ao lado. No depois, rolo
   caído e folha no chão.
4. Prateleira de vinis na parede sul da sala (-4,5/1,52/
   -11,28), sobre a passadeira e longe do sofá: seis
   capas encostadas e toca-discos com disco e braço ao
   lado. No depois, capa e disco no chão.
5. Toalheiro na parede oeste do banheiro do anexo
   (x-0,82, y1,42, z-17,7), em frente aos frascos da
   onda 19: barra de metal com duas toalhas dobradas e
   listra na barra. No depois, toalha no chão.
6. Escada de mão encostada, baldes empilhados e vassoura
   no fundo da garagem (parede sul, x4,3–5,42, z-18,05),
   oeste do carro e longe da bancada/painel/prateleira.
   No depois, escada caída e balde tombado.
7. Catavento de pás coloridas preso na grade leste da
   sacada (2,02/4,48/-6,08), acima do vaso e fora da rota
   da sacada, girando no vento da noite com rajada lenta
   (1 malha local, animação em tempo absoluto alternando
   metade por quadro com as ondas 2–19). No depois, pá
   caída no piso da sacada.

### Otimização (passada pós-onda 19, medida no diagnóstico)

8. `skeleton` path ocioso limpo em **890 malhas**
   estáticas sem skin/blend shape (o padrão `".."` da
   primitiva): o renderer deixa de resolver caminho de
   esqueleto para peça que nunca deforma. Personagem,
   vizinho, inspecionável e animado ficam fora pelas
   exclusões de sempre.
9. MultiMesh distante com faixa × 0,8 e margem de
   histerese 6 → 3 m em **4 MultiMesh** de faixa ≥ 50 m
   (guarda da ponte do canal 4: 130 → 104 m; poste do
   alambrado: 80 → 64 m; bloco: 62 → 49,6 m). Faixa média
   dos MultiMesh visíveis 22,29 → 21,78 m.
10. Omni do mercado: alcance 11 → 9 m com energia +15%
    (atenuação 1,0: a iluminância a 4 m fica igual pela
    curva; corta a cauda que vazava para a rua). Volume
    de influência −45%; o `distance_fade_begin` acompanha
    (14,5 → 12,5 m).
11. `distance_fade_begin` fora do padrão corrigido em
    **3 luzes** (begin > alcance + 3,6 volta para
    alcance + 3,5, como nas outras 65): o respiro central
    da casa tinha begin 12,5 m para alcance 7 m e ficava
    no cluster 2 m além do padrão. Fade begin médio
    8,30 → 8,24 m.
12. Número de casa (rótulo de fachada, pixel 0,002, texto
    curto) com faixa 36 → 24 m e margem 2 → 1,6 m em
    **6 rótulos**: ilegível além disso. Placa de
    rua/praça (pixel 0,003–0,004) fica como está. Faixa
    média dos rótulos 29,9 → 28,1 m.
13. Faixa de partícula além da leitura apertada em
    **4 emissores**: poeira da janela da sala 19 → 13 m
    (AABB de 3,3 m, detalhe de interior), mariposas do
    poste 19,5 → 15 m, fogo e fumaça nomeados 33 → 27 m.
    Coluna de fumaça e poeira do bairro (leitura de
    longe) ficam como estão. Faixa média das partículas
    visíveis 20,46 → 19,15 m.
14. Áudio 3D com `max_distance` além da audibilidade
    apertado em **8 emissores** (geladeira 14 → 11 m,
    ventilador 13 → 11 m, TV da sala 16 → 14 m, TV da
    janela 20 → 16 m, chuva na telha 18 → 15 m, fogo do
    carro e do mercado 24 → 19 m, relógio 9 → 8 m;
    `unit_size` e volume no miolo iguais). Mar do farol
    (unit 9, leitura de longe) fica como está.
    `max_distance` médio 19,0 → 16,2 m.

### Fechamento/QA

15. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    catavento em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
16. Exclusões iguais às das fusões 13–19, agora incluindo
    `_onda20` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
17. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 20/20 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): métricas da base na era antes: nós 5.134, malhas
visíveis 1.032 (na caixa da casa 338), projetando sombra
294, faixa média 59,13 m, materiais override únicos 436,
superfícies 1.075, vértices 1.136.381, GI ligado 262,
corpos 1.063, formas 1.071, MultiMesh visíveis 108
(3.803 instâncias), omnis 63, partículas 8 (amount 149),
vazios 226, margem média 2,48 m, fade de luz begin médio
8,30 m, faixa média de rótulo 29,9 m, de MultiMesh
22,29 m, de partícula 20,46 m, `max_distance` médio de
áudio 19,0 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **20 PASS, 0 FAIL, 0 erros de script**
(os 2 checks da onda são o empurrão do baú dos pais e a
animação do catavento).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,04 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do baú dos pais parou em `x=-4,68` (face da
  colisão em -5,03 + cápsula 0,34; limite -4,85).
  Catavento girando PASS (delta 11,3 amostrado em 5
  amostras — rotação contínua, não oscilação); porta do
  corredor abriu por proximidade (`rot=-1,78` rad); era
  depois oculta o catavento e a volta para antes o
  restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.142 (5.134, +8 do detalhe/colisão/catavento), malhas
visíveis 1.034 (1.032, +2 do detalhe fundido/catavento),
malhas na casa 339 (338), projetando sombra 294 (igual),
faixa média 59,07 m (59,13), materiais override únicos
436 (igual), superfícies 1.077 (1.075), vértices
1.141.097 (1.136.381, +4.716 do detalhe), GI ligado 262
(igual), corpos 1.064 e formas 1.072 (+1 colisão nova),
MultiMesh visíveis 108 (igual, instâncias iguais 3.803),
omnis 63 (zero luz nova), partículas 8/149 (igual),
vazios 226 (igual), margem média 2,48 m (igual), fade
begin médio 8,24 m (8,30), faixa média de rótulo 28,1 m
(29,9), de MultiMesh 21,78 m (22,29), de partícula
19,15 m (20,46), `max_distance` médio de áudio 16,2 m
(19,0).

Capturas: `~/workspace/cinzas-capturas-24h-casa20/`
(7 PNGs: quarto superior/quadro, quarto dos pais/baú,
cozinha/papel, sala/vinis, banheiro/toalheiro,
garagem/escada e sacada/catavento; VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho. A da sala mostra a prateleira de vinis ao fundo;
os enquadramentos do quarto superior e da sacada ficaram
dentro da divisória/janela ampla e não provam o quadro
nem o catavento — esses dois valem pela rota/animação do
QA, não pela captura).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes (o `/tmp` chegou a 100% durante a rodada e duas
  execuções truncaram o log; a rodada final completa foi
  refeita depois de liberar espaço). `MONTAR_MS` variou
  demais para provar ganho. Ganho de FPS/calor no
  aparelho não foi medido aqui: o que foi medido é
  contagem de malha/nó/faixa/margem, skeleton path,
  alcance/fade de luz, faixa de rótulo/MultiMesh/
  partícula, `max_distance` de áudio e a rota física. O
  detalhe novo adiciona +2 malhas líquidas visíveis na
  era antes.
- Limpar o `skeleton` de malha estática é seguro por
  construção (sem skin/blend, nada deforma), mas o ganho
  é de resolução de caminho no renderer — pequeno por
  malha, somado em 890 malhas; só o aparelho diz se
  aparece em FPS.
- Alcance menor do omni do mercado com energia compensada
  é calculado pela curva de atenuação, não medido em
  pixel: o miolo deve ficar igual e a cauda mais contida,
  mas só o print no aparelho confirma que a frente do
  mercado não escureceu.
- Número de casa some a 24 m em vez de 36 m: de longe a
  fachada perde o número (já ilegível nessa distância);
  placa de rua continua a 36 m.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas TV/chuva de fundo somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
