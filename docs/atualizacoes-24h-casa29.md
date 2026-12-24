# Atualizações 24h — Onda 29 casa (2026-12-23)

Continuação da onda 28: **polimento, otimização e
espaço**. Um gesto por canto que faltava, sem mover
móvel nem estreitar rota — telescópio varrendo o céu
na sacada, bateria no quarto do Marley, telefone fixo
na cozinha, cesta de basquete no quintal, máquina de
escrever no estar superior, xadrez na mesa do quintal
e patins com capacete no hall — mais uma passada de
otimização só no que o diagnóstico da base mediu de
verdade (peça de faixa 45/34,5/31,5/17,5/11,8/21/58/
50/13,2/19/62,5/38/55 m, omnis de alcance
3,55–3,65 m e grandes 5,2–5,6 m, spots azuis das
janelas, comprimento do fade de luz, rótulo além da
leitura, partícula de faixa 15,8/22,2 m e margem de
perto, áudio 3D de geladeira/ventilador/relógio/fogo/
TV/chuva/mar e MultiMesh de faixa > 35 m). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente. Zero luz nova,
nenhum asset novo.

**Contagem explícita: 30 itens** (7 visual/espaço +
21 otimização + 2 fechamento/QA). O dedupe de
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

1. Telescópio em tripé no canto leste da sacada
   (1,82/4,12/-6,42), encostado na grade e longe da
   porta e da mesinha: tubo azul com objetiva dourada
   apontando para a rua/céu, varrendo devagar (1 malha
   local, animação em tempo absoluto alternando metade
   por quadro com as ondas 2–28). No depois, tubo
   caído na sacada. (A primeira captura mostrou o tubo
   apontando para dentro da casa — invertido; a
   varredura inicial era lenta demais para o check de
   animação e foi acelerada.)
2. Bateria no canto sudeste do quarto do Marley
   (-1,92/0,45/-12,25), longe da cama e da entrada:
   bumbo vermelho, caixa, tom, prato dourado e
   baqueta; 1 colisão própria fora das rotas (empurrão
   do QA bloqueia na face norte). No depois, prato e
   baqueta caídos no piso.
3. Telefone fixo de parede na parede sul da cozinha
   (2,35/1,62/-14,82), trecho oeste alto entre o cuco
   e o calendário, longe da mesa de jantar: aparelho
   bege, monofone no gancho e fio enrolado. No depois,
   monofone pendurado pelo fio. (As primeiras posições
   caíam atrás da geladeira e do armário alto da
   parede leste — as capturas pegaram e foi movido.)
4. Cesta de basquete na parede da frente, trecho
   leste sobre o quintal (2,55/2,72/-6,84), longe do
   portão e da piscina: tabela branca, aro e rede,
   bola laranja no chão. No depois, aro torto e bola
   murcha. (Deslocada para oeste depois da primeira
   captura, que a mostrava sobre os chapéus e o
   ventilador de parede.)
5. Máquina de escrever sobre a mesa do escritório no
   estar superior (4,08/3,96/-9,62), trecho leste
   longe da cadeira e do arquivo/globo: corpo escuro,
   teclas claras, carro e folha de papel. No depois,
   folha caída no piso.
6. Xadrez sobre a mesa plástica do quintal
   (0,9/0,92/-4,2), longe das rotas do portão:
   tabuleiro com casas claras/escuras e peças dos dois
   lados. No depois, tabuleiro girado e peças
   espalhadas na mesa.
7. Patins e capacete na parede leste do hall
   (6,28/0,16/-7,9), trecho norte longe da escada e do
   guarda-chuva: par azul/vermelho com rodas amarelas
   e capacete pendurado. No depois, patim virado.
   (A primeira posição caía dentro da ala da escada na
   garagem — a captura pegou e foi movida para o hall;
   canto escuro, legíveis de perto.)

### Otimização (passada pós-onda 28, medida no diagnóstico)

8. Peça de faixa 45 m com tamanho 1,5–2,8 m apertada
   para faixa 44 m e margem ≤ 1,8 m em **25 malhas**
   (a que a onda 28 apertou para 45 m).
9. Peça de faixa 34,5 m com tamanho 1,5–2,8 m
   apertada para faixa 33,5 m e margem ≤ 1,6 m em
   **34 malhas** (detalhe das ondas é isento e fica).
10. Peça de faixa 31,5 m com tamanho 1–1,5 m (janela
    viva/acesa da rua) apertada para faixa 30,5 m e
    margem ≤ 1,5 m em **31 malhas**.
11. Peça de faixa 17,5 m com tamanho 1–1,5 m (detalhe
    fundido da casa/rua) apertada para faixa 16,8 m e
    margem ≤ 1,3 m em **44 malhas** (inspecionável
    fora pela exclusão).
12. Miúdo (< 0,6 m) de faixa 11,8 m (detalhe de
    interior) apertado para faixa 11,2 m e margem
    ≤ 1,1 m em **79 malhas**. Faixa média das malhas
    visíveis 54,70 → 54,37 m (já contando o detalhe
    novo).
13. Peça de faixa 21 m com tamanho 0,6–1 m apertada
    para faixa 20,2 m e margem ≤ 1,4 m em **20
    malhas**.
14. Peça de faixa 58 m com tamanho 2,8–4 m apertada
    para faixa 56,5 m e margem ≤ 2,1 m em **31
    malhas**; peça de faixa 50 m com tamanho 2,8–4 m
    apertada para faixa 49 m e margem ≤ 1,9 m em **28
    malhas** (silhueta maior mantém a faixa).
15. Peça de faixa 13,2 m com tamanho 0,6–1 m apertada
    para faixa 12,6 m e margem ≤ 1,2 m em **68
    malhas**.
16. Peça de faixa 19 m com tamanho 1,5–2,8 m apertada
    para faixa 18,2 m e margem ≤ 1,5 m em **34
    malhas**.
17. Peça de faixa 62,5 m com tamanho 4–5 m apertada
    para faixa 61 m e margem ≤ 2,2 m em **42 malhas**
    (silhueta ≥ 5 m mantém a faixa).
18. Peça de faixa 38 m com tamanho 1,5–2,8 m apertada
    para faixa 37 m e margem ≤ 1,7 m em **23 malhas**;
    peça de faixa 55 m com tamanho 4–5 m apertada para
    faixa 53,8 m e margem ≤ 2,0 m em **2 malhas**
    (silhueta ≥ 5 m e detalhe isento mantêm a faixa).
19. Omnis de alcance 3,55–3,65 m e atenuação ≥ 1,6
    sem sombra apertados em **17 luzes**: alcance
    −0,12 m com energia +4% (o miolo fica igual pela
    curva; corta a cauda). Fade begin acompanha
    (alcance + 3,5).
20. Omnis grandes 5,2–5,6 m sem sombra apertados em
    **6 luzes** (postes norte 5,3 m, mercado 5,5 m e
    rebote frio do depois 5,4 m; plafon com sombra
    fica): alcance −0,2 m com energia +5%. Fade begin
    acompanha (alcance + 3,5). Fade begin médio das
    luzes posicionais 7,35 → 7,30 m.
21. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,53/2,83 → 3,45/2,75 m com energia +3%.
    Fade begin acompanha (alcance + 3,5).
22. Comprimento do fade de luz posicional apertado de
    1,85 → 1,72 m em **65 luzes** (begin igual; a luz
    some 0,13 m antes no fim do fade, onde já está
    quase apagada).
23. Rótulo além da leitura apertado em **39 rótulos**:
    pixel ≥ 0,003 com faixa 17,5 → 16,8 m, pixel
    0,002 com faixa 13,2 → 12,6 m e margem de faixa
    ≥ 12 m → 0,9 m. Faixa média dos rótulos
    15,56 → 15,02 m.
24. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 15,8 → 15,2 m
    (poeira de ambiente fica), coluna de fumaça
    22,2 → 21,5 m, margem 1,1 → 1,0 m nesses e margem
    1,05 → 0,95 m no vapor/poeira de perto (faixa
    ≤ 13 m). Faixa média das partículas visíveis
    12,75 → 12,51 m.
25. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador
    7,0 → 6,6 m, relógio 5,2 → 5,0 m, fogo do carro e
    do mercado 10,5 → 10,1 m, TV da sala 7,5 → 7,1 m,
    chuva na telha 8,5 → 8,1 m, TV da janela
    9,0 → 8,6 m e mar do farol 22 → 21,4 m.
    `max_distance` médio 9,69 → 9,29 m.
26. MultiMesh de faixa > 35 m apertado ×0,97 em **20
    instâncias**, margem ≤ 1,4 m (peça fundida de rua,
    guarda da ponte, mureta, faixas e janelas do
    prédio norte). Faixa média dos MultiMesh visíveis
    41,05 → 40,15 m.

### Fechamento/QA

27. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    telescópio em malha local faixa 36 m; 1 colisão
    nova nomeada, fora das rotas. Update da onda
    alterna metade por quadro e é defensivo contra
    referência liberada. Exclusões iguais às das
    fusões 13–28, agora incluindo `_onda29` nas
    referências vivas: personagem/vizinho/
    inspecionável/feixe não são tocados. Omnis
    visíveis seguem 63 (zero luz nova), projetando
    sombra 326 (igual).
28. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo.
29. QA físico completo da rota (abaixo): 20/20 PASS
    nos checks distintos, 0 erros de script.
30. Arquivo aplicado no repositório idêntico ao da
    cópia isolada do QA (`diff` vazio entre
    `scripts/mundo.gd` e o `mundo.gd` testado);
    roteiro e âncoras sem nenhuma linha removida da
    base da onda 28 (só acréscimos e os 3 registros de
    chamada da onda).

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.239, malhas visíveis 1.149 (na caixa da
casa 370), projetando sombra 326, faixa média 54,70 m,
materiais override únicos 437, superfícies 1.192,
vértices 1.312.340, GI ligado 260, corpos 1.076,
formas 1.084, MultiMesh visíveis 27 (2.655
instâncias), omnis 63, partículas 8 (amount 149),
vazios 235, margem média 2,34 m, fade de luz begin
médio 7,35 m, faixa média de rótulo 15,56 m, de
MultiMesh 41,05 m, de partícula 12,75 m,
`max_distance` médio de áudio 9,69 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo): a primeira rodada completa fez **19 PASS e 1
FAIL** — o check de animação do telescópio (delta
0,046, limiar 0,05: varredura lenta demais sob a VM
carregada das outras frentes, `MONTAR_MS` 35–67 s
contra ~20 s da base). Acelerada a varredura, o resto
da rota (inspecionáveis, empurrão da bateria, animação
do telescópio, sofá, porta, eras) rodou duas vezes
com **7/7 PASS** (delta da animação 0,053 e 0,051) e
as métricas iguais nas duas. No total, os **20 checks
distintos da rota passaram**, 0 erros de script. Os 2
checks da onda são o empurrão da bateria e a
varredura do telescópio; as capturas pegaram o tubo
apontando para dentro, o telefone atrás da geladeira/
armário, a cesta sobre chapéus/ventilador e os patins
dentro da ala da escada — corrigidos/movidos e
capturas refeitas.

- Inspecionáveis 10/10; rota sala → hall → escada →
  topo PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior
  PASS; mesa bloqueia (`z=-11,91`), sofá bloqueia
  (`z=-8,48`); quintal/portão PASS; garagem até a
  bancada (1,08 m) PASS; calçadas sul e norte PASS.
- Empurrão da bateria parou em `z=-11,42` (limite
  -11,95). Telescópio varrendo PASS (delta
  0,051–0,053 amostrado — varredura contínua em tempo
  absoluto); porta do corredor abriu por proximidade
  (`rot=-1,58` a `-1,78` rad); era depois oculta o
  telescópio e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.247 (5.239, +8 do detalhe/colisão/telescópio),
malhas visíveis 1.151 (1.149, +2 do detalhe
fundido/telescópio), malhas na casa 370 (igual),
projetando sombra 326 (igual), faixa média 54,37 m
(54,70), materiais override únicos 437 (igual),
superfícies 1.194 (1.192), vértices 1.321.778
(1.312.340, +9.438 do detalhe), GI ligado 260
(igual), corpos 1.077 e formas 1.085 (+1 colisão
nova), MultiMesh visíveis 27 (igual, instâncias
iguais 2.655), omnis 63 (zero luz nova), partículas
8/149 (igual), vazios 235 (igual), margem média
2,34 m (2,34), fade begin médio 7,30 m (7,35), faixa
média de rótulo 15,02 m (15,56), de MultiMesh
40,15 m (41,05), de partícula 12,51 m (12,75),
`max_distance` médio de áudio 9,29 m (9,69).

Capturas: `~/workspace/cinzas-capturas-24h-casa29/`
(telescópio da sacada, bateria do quarto, telefone da
cozinha, cesta do quintal, máquina de escrever, xadrez
do quintal e patins do hall — canto escuro, legíveis
de perto — legíveis no enquadramento; VM/llvmpipe via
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
- Peça de faixa 45 m some a 44 m, de faixa 34,5 m a
  33,5 m, janela viva de faixa 31,5 m a 30,5 m,
  detalhe fundido de faixa 17,5 m a 16,8 m, miúdo de
  interior de faixa 11,8 m a 11,2 m, peça de faixa
  21 m a 20,2 m, silhueta de faixa 58/50 m a
  56,5/49 m, peça de faixa 13,2 m a 12,6 m, de faixa
  19 m a 18,2 m, de faixa 62,5 m a 61 m, de faixa
  38 m a 37 m e de faixa 55 m a 53,8 m: de longe o
  detalhe some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir
  da sacada/janela ampla no aparelho se algum detalhe
  some cedo demais na vista do farol. Peça fundida de
  rua, guarda da ponte, mureta, faixas e janelas do
  prédio norte somem ~3% antes, pelo mesmo motivo.
- Rótulo pixel ≥ 0,003 some a 16,8 m em vez de 17,5 m
  e o pixel 0,002 a 12,6 m em vez de 13,2 m: de longe
  o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,13 m
  mais curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (15,8 →
  15,2 m) e a coluna de fumaça também (22,2 →
  21,5 m): de muito longe a fumaça some antes do resto
  da cena — conferir da sacada no aparelho.
