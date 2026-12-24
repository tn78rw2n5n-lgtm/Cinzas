# Atualizações 24h — Onda 28 casa (2026-12-23)

Continuação da onda 27: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — piscina inflável no quintal
leste, aquário em prateleira alta na cozinha, teclado
musical no quarto superior, globo terrestre girando no
estar superior, varas de pesca na garagem, porta-chaves
no hall e máquina de costura no quarto dos pais — mais
uma passada de otimização só no que o diagnóstico da
base mediu de verdade (peça de faixa 47/36/33/18,5/
12,5/22/60/51,5/14/20/64 m, `lod_bias` 0,75 restante,
omnis de alcance 3,35–3,52 m e grandes 5,45–6,1 m,
spots azuis das janelas, comprimento do fade de luz,
rótulo além da leitura, partícula de faixa 16,5/23 m e
margem 1,2 m de perto, áudio 3D de geladeira/
ventilador/relógio/fogo/TV/chuva/mar e MultiMesh de
faixa > 35 m). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.
Zero luz nova, nenhum asset novo.

**Contagem explícita: 29 itens** (7 visual/espaço +
20 otimização + 2 fechamento/QA). O dedupe de
material/forma, a peça sem faixa nenhuma, o GI em peça
< 2,8 m de faixa ≥ 47 m, a margem ≥ 2,6 m em faixa
≥ 55 m, a limpeza de skeleton sem skin, o GI de
MultiMesh e a poda de vazio entraram no código mas
mediram **0 trocas / 0 apertadas / 0 desligados /
0 apertadas / 0 limpos / 0 desligados / 0 podados** na
base (tudo sob exclusão/isento das frentes donas) e
**não** são contados. O diagnóstico também mediu o
bucket grande de faixa 48 m miúda (151 visíveis) e
faixa 80 m: são sobrancelha/corpo de personagem da rua
e ave no fio — excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Piscina inflável redonda no quintal leste
   (5,02/0,37/-5,65), longe da horta, da casinha e da
   rota do portão, sob a borda da rede existente:
   dois anéis coloridos, água, boia e bola; 1 colisão
   própria fora das rotas (empurrão do QA bloqueia na
   face norte). No depois, anel murcho achatado.
2. Aquário em prateleira alta na parede sul da cozinha
   (3,3/2,06/-14,76), entre o calendário e os
   armários, longe do cuco e da mesa de jantar: água,
   plantas, cascalho e três peixinhos. No depois,
   aquário vazio inclinado. (A primeira posição caía
   no armário alto — a captura da base pegou e foi
   deslocada; vidro clareado e peixes trazidos para a
   frente depois da primeira captura.)
3. Teclado musical em suporte em X na parede sul do
   quarto superior (-5,3/3,92/-14,82), sob a janela e
   longe da cama e do guarda-roupa: teclas brancas/
   pretas e display. No depois, tecla solta no piso.
   (A primeira posição ficava do lado do estar da
   divisória — a captura pegou e foi movida para
   dentro do quarto.)
4. Globo terrestre sobre o arquivo do escritório no
   estar superior (3,3/4,55/-7,32), longe da rota da
   janela ampla: esfera azul com continentes girando
   devagar no eixo inclinado (1 malha local, animação
   em tempo absoluto alternando metade por quadro com
   as ondas 2–27). No depois, globo caído no piso.
   (Deslocado e erguido depois das capturas, atrás das
   caixas sobre o arquivo.)
5. Varas de pesca encostadas na parede oeste da
   garagem (4,85/0,06/-17,62 e -17,4), longe da
   bancada e do carro: duas varas com molinete e
   caixa de iscas no canto sul. No depois, vara
   quebrada no piso.
6. Porta-chaves e correspondência na parede leste do
   hall (4,34/1,84/-9,85), alto sobre o console e
   longe da janela e da sapateira: quadro com três
   ganchos, chaves e cartas. No depois, carta caída.
   (A primeira posição caía sobre a janela do hall —
   a captura pegou e foi movida; erguido 0,12 m para
   não cruzar o mapa abaixo.)
7. Máquina de costura em mesinha na parede norte do
   quarto dos pais (-2,2/0,86/-15,42), trecho leste
   longe da cama e do guarda-roupa: máquina branca
   com tecido azul e carretel vermelho. No depois,
   tecido caído no piso. (A primeira posição, no
   trecho oeste, ficava atrás de planta/guarda-roupa
   em todos os enquadramentos — movida.)

### Otimização (passada pós-onda 27, medida no diagnóstico)

8. Peça de faixa 47 m com tamanho 2,2–2,8 m apertada
   para faixa 45 m e margem ≤ 1,9 m em **21 malhas**
   (a que a onda 27 deixou ao apertar as < 2,2 m).
9. Peça de faixa 36 m com tamanho 1,5–2,8 m apertada
   para faixa 34,5 m e margem ≤ 1,7 m em **34 malhas**
   (detalhe das ondas é isento e fica).
10. Peça de faixa 33 m com tamanho 1–1,5 m (janela
    viva/acesa da rua) apertada para faixa 31,5 m e
    margem ≤ 1,6 m em **31 malhas**.
11. Peça de faixa 18,5 m com tamanho < 1,5 m (detalhe
    fundido da casa/rua) apertada para faixa 17,5 m e
    margem ≤ 1,4 m em **61 malhas** (inspecionável
    fora pela exclusão).
12. Miúdo (< 0,6 m) de faixa 12,5 m (detalhe de
    interior) apertado para faixa 11,8 m e margem
    ≤ 1,2 m em **79 malhas**. Faixa média das malhas
    visíveis 55,06 → 54,70 m (já contando o detalhe
    novo).
13. Peça de faixa 22 m com tamanho 0,6–1 m apertada
    para faixa 21 m e margem ≤ 1,5 m em **20 malhas**.
14. Peça de faixa 60 m com tamanho 3,2–4 m apertada
    para faixa 58 m e margem ≤ 2,2 m em **27 malhas**;
    peça de faixa 51,5 m com tamanho 2,8–3,4 m
    apertada para faixa 50 m e margem ≤ 2,0 m em
    **16 malhas** (silhueta maior mantém a faixa).
15. Peça de faixa 14 m com tamanho 0,6–1 m apertada
    para faixa 13,2 m e margem ≤ 1,3 m em **68
    malhas**.
16. Peça de faixa 20 m com tamanho 1,5–2,2 m apertada
    para faixa 19 m e margem ≤ 1,6 m em **34 malhas**.
17. Peça de faixa 64 m com tamanho 4–5 m apertada
    para faixa 62,5 m e margem ≤ 2,3 m em **39
    malhas** (silhueta ≥ 5 m mantém a faixa).
18. `lod_bias` 0,75 restante (fora das faixas que as
    ondas 26/27 apertaram) apertado para 0,6 em **2
    malhas** (quem tem LOD troca antes; sem LOD nada
    muda).
19. Omnis de alcance 3,35–3,52 m e atenuação ≥ 1,6
    sem sombra apertados em **19 luzes**: alcance
    −0,12 m com energia +4% (o miolo fica igual pela
    curva; corta a cauda). Fade begin acompanha
    (alcance + 3,5).
20. Omnis grandes 5,45–6,1 m sem sombra apertados em
    **8 luzes** (postes 5,55 m, azuis de poste 6,0 m
    e mercado 5,75 m; fogo fora pela exclusão):
    alcance −0,25 m com energia +6%. Fade begin
    acompanha (alcance + 3,5). Fade begin médio das
    luzes posicionais 7,41 → 7,35 m.
21. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,65/2,95 → 3,53/2,83 m com energia +4%.
    Fade begin acompanha (alcance + 3,5).
22. Comprimento do fade de luz posicional apertado de
    2,0 → 1,85 m em **65 luzes** (begin igual; a luz
    some 0,15 m antes no fim do fade, onde já está
    quase apagada).
23. Rótulo além da leitura apertado em **38 rótulos**:
    pixel ≥ 0,003 com faixa 18,5 → 17,5 m, pixel
    0,002 com faixa 14 → 13,2 m e margem de faixa
    ≥ 12 m → 1,0 m. Faixa média dos rótulos
    16,31 → 15,56 m.
24. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 16,5 → 15,8 m
    (poeira de ambiente fica), coluna de fumaça
    23 → 22,2 m e margem 1,2 → 1,05 m no vapor/poeira
    de perto (faixa ≤ 13 m). Faixa média das
    partículas visíveis 13,03 → 12,75 m.
25. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    7,5 → 7,0 m, relógio 5,5 → 5,2 m, fogo do carro e
    do mercado 11 → 10,5 m, TV da sala 8 → 7,5 m,
    chuva na telha 9 → 8,5 m, TV da janela 9,5 → 9,0 m
    e mar do farol 23 → 22 m. `max_distance` médio
    10,22 → 9,69 m.
26. MultiMesh de faixa > 35 m apertado ×0,97 em **29
    instâncias**, margem ≤ 1,5 m (peça fundida de rua,
    guarda da ponte, mureta, faixas e janelas do
    prédio norte). Faixa média dos MultiMesh visíveis
    42,18 → 41,05 m.

### Fechamento/QA

27. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    globo em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada. Exclusões iguais às das fusões 13–27,
    agora incluindo `_onda28` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz
    nova), projetando sombra 326 (igual).
28. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
29. QA físico completo da rota (abaixo): 20/20 PASS,
    0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.231, malhas visíveis 1.147 (na caixa da
casa 369), projetando sombra 326, faixa média 55,06 m,
materiais override únicos 437, superfícies 1.190,
vértices 1.303.502, GI ligado 260, corpos 1.075,
formas 1.083, MultiMesh visíveis 27 (2.655 instâncias),
omnis 63, partículas 8 (amount 149), vazios 235,
margem média 2,35 m, fade de luz begin médio 7,41 m,
faixa média de rótulo 16,31 m, de MultiMesh 42,18 m,
de partícula 13,03 m, `max_distance` médio de áudio
10,22 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): **20 PASS, 0 FAIL, 0 erros de script**, em duas
rodadas do mesmo harness — a primeira, com a VM sob
carga das outras frentes (11 processos Godot em
paralelo, `MONTAR_MS` 46 s contra ~19 s da base),
estourou o timeout de 600 s depois de 13 checks
verdes (inspecionáveis até calçada sul); a segunda
rodou o restante (calçada norte, empurrão da piscina,
giro do globo, sofá, porta, eras) com 8/8 PASS e as
métricas. Os 2 checks da onda são o empurrão da
piscina e o giro do globo; as capturas pegaram o
aquário no armário alto, o teclado do lado errado da
divisória, o globo atrás das caixas, o porta-chaves
sobre a janela e a costura escondida — movidos/
ajustados e capturas refeitas.

- Inspecionáveis 10/10; rota sala → hall → escada →
  topo PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior
  PASS; mesa bloqueia (`z=-11,91`), sofá bloqueia
  (`z=-8,48`); quintal/portão PASS; garagem até a
  bancada (1,08 m) PASS; calçadas sul e norte PASS.
- Empurrão da piscina parou em `z=-4,37` (limite
  -4,85). Globo girando PASS (delta 0,147 amostrado —
  giro contínuo em tempo absoluto); porta do corredor
  abriu por proximidade (`rot=-1,63` rad); era depois
  oculta o globo e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.239 (5.231, +8 do detalhe/colisão/globo), malhas
visíveis 1.149 (1.147, +2 do detalhe fundido/globo),
malhas na casa 369 (igual), projetando sombra 326
(igual), faixa média 54,70 m (55,06), materiais
override únicos 437 (igual), superfícies 1.192
(1.190), vértices 1.312.340 (1.303.502, +8.838 do
detalhe), GI ligado 260 (igual), corpos 1.076 e formas
1.084 (+1 colisão nova), MultiMesh visíveis 27
(igual, instâncias iguais 2.655), omnis 63 (zero luz
nova), partículas 8/149 (igual), vazios 235 (igual),
margem média 2,34 m (2,35), fade begin médio 7,35 m
(7,41), faixa média de rótulo 15,56 m (16,31), de
MultiMesh 41,05 m (42,18), de partícula 12,75 m
(13,03), `max_distance` médio de áudio 9,69 m (10,22).

Capturas: `~/workspace/cinzas-capturas-24h-casa28/`
(piscina do quintal, aquário da cozinha, teclado do
quarto superior, globo do estar, varas da garagem —
canto escuro, legíveis de perto — porta-chaves do hall
e máquina de costura legíveis no enquadramento;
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
- Peça de faixa 47 m some a 45 m, de faixa 36 m a
  34,5 m, janela viva de faixa 33 m a 31,5 m, detalhe
  fundido de faixa 18,5 m a 17,5 m, miúdo de interior
  de faixa 12,5 m a 11,8 m, peça de faixa 22 m a 21 m,
  silhueta de faixa 60/51,5 m a 58/50 m, peça de faixa
  14 m a 13,2 m, de faixa 20 m a 19 m e de faixa 64 m
  a 62,5 m: de longe o detalhe some antes (já ilegível
  nessa distância); a silhueta grande continua na
  faixa antiga. Conferir da sacada/janela ampla no
  aparelho se algum detalhe some cedo demais na vista
  do farol. Peça fundida de rua, guarda da ponte,
  mureta, faixas e janelas do prédio norte somem ~3%
  antes, pelo mesmo motivo.
- Rótulo pixel ≥ 0,003 some a 17,5 m em vez de 18,5 m
  e o pixel 0,002 a 13,2 m em vez de 14 m: de longe o
  texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,15 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (16,5 →
  15,8 m) e a coluna de fumaça também (23 → 22,2 m):
  de muito longe a fumaça some antes do resto da cena
  — conferir da sacada no aparelho.
