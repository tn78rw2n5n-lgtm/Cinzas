# Atualizações 24h — Onda 27 casa (2026-12-23)

Continuação da onda 26: **integridade do splice
reconstruído + polimento, otimização e espaço**.
Primeiro a verificação do `mundo.gd` reconstruído na
onda 26 depois do splice duplicado: o backup quebrado
(`~/workspace/cinzas-qa-onda26/mundo-quebrado-backup.gd`,
32.560 linhas) tinha 266 funções com 24 duplicadas
(ondas 18–26 em dobro, `_atualizar/_fusao` da 18 e o
trio completo 19–26); o arquivo vigente tinha 26.781
linhas, 242 funções e **zero duplicada**, com prefixo
comum de 25.920 linhas e sufixo comum de 756 linhas
contra o backup — o trecho exclusivo do backup é só o
bloco duplicado mais a primeira versão da cabeça da
onda 26 (mangueira na parede da casa), e a vigente
guarda a versão corrigida (mangueira no muro oeste,
-5,62/1,12/-3,55, como no doc da onda 26). Nenhuma
função única se perdeu. A base montou no harness
isolado com 0 erros de script e métricas iguais às do
doc da onda 26 (1.145 malhas visíveis, faixa média
55,38 m, 63 omnis, 326 projetando sombra). Sobre essa
base, um gesto por canto que faltava, sem mover móvel
nem estreitar rota — comedouro de pássaros e casinha
do cachorro no quintal/varanda, cabideiro de chapéus
na varanda, prateleira de plantas no estar superior,
quadro de formatura na sala, nicho com vela no
corredor e móbile de origami girando no quarto 3 —
mais uma passada de otimização só no que o diagnóstico
da base mediu de verdade (peça de faixa 47/38/35/20/
13,5/24/60/54 m, GI em peça < 2,8 m de faixa ≥ 47 m,
`lod_bias` 0,75 de faixa 40–54 m, omnis de alcance
3,55–3,85 m e omnis grandes 5,8–6,35 m, spots azuis
das janelas, comprimento do fade de luz, rótulo além
da leitura, partícula de faixa 17,5/24 m e margem
1,4 m de perto, áudio 3D de geladeira/ventilador/
relógio/fogo/TV/chuva/mar e MultiMesh de faixa
> 35 m). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.
Zero luz nova, nenhum asset novo.

**Contagem explícita: 27 itens** (1 integridade +
7 visual/espaço + 16 otimização + 3 fechamento/QA).
O dedupe de material/forma, a peça sem faixa nenhuma,
a margem ≥ 2,6 m em faixa ≥ 55 m, a limpeza de
skeleton sem skin e a poda de vazio entraram no
código mas mediram **0 trocas / 0 apertadas /
0 apertadas / 0 limpos / 0 podados** na base (tudo sob
exclusão/isento das frentes donas) e **não** são
contados. O diagnóstico também mediu o bucket grande
de faixa 48 m miúda (151 visíveis) e faixa 80 m: são
sobrancelha/corpo de personagem da rua e ave no fio —
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Integridade

1. Splice duplicado da onda 26 conferido contra o
   backup quebrado: 24 funções duplicadas fora,
   nenhuma função única perdida, cabeça da onda 26 na
   versão corrigida (mangueira no muro), chamadas
   `_casa_rua_24h_onda26`/`_fusao_onda26`/
   `_atualizar_onda26` únicas e ligadas (montar,
   fusão e metade alternada do `_process`). Base
   remontada no harness: 0 erros de script, métricas
   iguais às do doc da onda 26.

### Visual/espaço (cantos guardados, sem poluir rota)

2. Comedouro de pássaros em poste fino no quintal
   centro-oeste (-3,9/1,9/-4,15), longe da fonte e da
   rota do portão: casinha com telhado, bandeja de
   sementes e dois passarinhos. No depois, bandeja
   caída. (Bandeirinhas juninas já existiam no
   quintal — trocado por este item.)
3. Casinha do cachorro na varanda oeste junto à
   parede da frente (-2,6/0,42/-6,2), longe da
   sapateira, do banco de almofadas e da porta:
   telhado de duas águas, abertura, tigelas e osso;
   1 colisão própria fora das rotas (empurrão do QA
   bloqueia na face norte). No depois, telha caída.
   (As capturas pegaram o canto nordeste sob a rede
   existente do quintal e o sudoeste atrás do varal —
   movida duas vezes.)
4. Cabideiro de chapéus na parede da frente da
   varanda leste (3,35/2,02/-6,84), alto e longe da
   porta e do banco: trilho, três chapéus e bolsa de
   praia. No depois, chapéu caído. (Rede de balanço
   já existia no quintal leste — trocado por este
   item.)
5. Prateleira de plantas na parede norte do estar
   superior (3,55/5,18/-7,32), alta e longe da rota
   de chegada: três vasos com folhagem e regador. No
   depois, vaso caído. (A primeira posição cruzava a
   janela ampla — a captura pegou e foi deslocada
   para leste.)
6. Quadro de formatura na divisória sul da sala
   (3,55/2,18/-11,26), entre a estante e o relógio
   de pêndulo, alto e sem colisão: diploma com linhas,
   selo dourado e fita vermelha. No depois, moldura
   caída encostada na divisória.
7. Nicho com vela na face leste da divisória do
   corredor (-1,02/2,2/-12,6), entre os quadros
   existentes e longe da porta que abre por
   proximidade: vela acesa desenhada sem luz nova e
   foto pequena. No depois, vela caída no piso. (A
   primeira posição, no corredor sul, ficava dentro
   da divisória — a captura pegou e foi movida.)
8. Móbile de origami no teto do quarto 3
   (1,4/2,66/-16,2), longe do baú e da escrivaninha:
   quatro pássaros de papel coloridos girando devagar
   na brisa (1 malha local, animação em tempo absoluto
   alternando metade por quadro com as ondas 2–26).
   No depois, pássaro de papel caído.

### Otimização (passada pós-onda 26, medida no diagnóstico)

9. Peça de faixa 47 m com tamanho < 2,2 m apertada
   para faixa 44 m e margem ≤ 1,9 m em **4 malhas**
   (a que a onda 26 apertou para 47 m; silhueta
   ≥ 2,2 m mantém a faixa).
10. Peça de faixa 38 m com tamanho 1,5–2,2 m apertada
    para faixa 36 m e margem ≤ 1,8 m em **34 malhas**.
11. Peça de faixa 35 m com tamanho 1–1,5 m (janela
    viva/acesa da rua) apertada para faixa 33 m e
    margem ≤ 1,7 m em **31 malhas**.
12. Peça de faixa 20 m com tamanho < 1,5 m (detalhe
    fundido da casa/rua) apertada para faixa 18,5 m e
    margem ≤ 1,5 m em **61 malhas** (inspecionável
    fora pela exclusão).
13. Miúdo (< 0,6 m) de faixa 13,5 m (detalhe de
    interior) apertado para faixa 12,5 m e margem
    ≤ 1,3 m em **79 malhas**. Faixa média das malhas
    visíveis 55,38 → 55,06 m (já contando o detalhe
    novo).
14. Peça de faixa 24 m com tamanho < 1 m apertada
    para faixa 22 m e margem ≤ 1,6 m em **24 malhas**.
15. Peça de faixa 60 m com tamanho 2,8–3,4 m apertada
    para faixa 57 m e margem ≤ 2,2 m em **4 malhas**;
    peça de faixa 54 m com tamanho 2,8–3,4 m apertada
    para faixa 51,5 m e margem ≤ 2,1 m em **16
    malhas** (silhueta maior mantém a faixa).
16. GI desligado em **4 malhas** < 2,8 m de faixa
    ≥ 47 m (contribuição invisível nessa distância).
    GI ligado 264 → 260.
17. `lod_bias` 0,75 em peça de faixa 40–54 m apertado
    para 0,6 em **51 malhas** (quem tem LOD troca
    antes; sem LOD nada muda).
18. Omnis de alcance 3,55–3,85 m e atenuação ≥ 1,6
    sem sombra apertados em **33 luzes**: alcance
    −0,15 m com energia +5% (o miolo fica igual pela
    curva; corta a cauda). Fade begin acompanha
    (alcance + 3,5).
19. Omnis grandes 5,8–6,35 m sem sombra apertados em
    **8 luzes** (postes 5,85 m, azuis de poste 6,3 m
    e mercado 6,05 m; fogo fora pela exclusão):
    alcance −0,3 m com energia +7%. Fade begin
    acompanha (alcance + 3,5). Fade begin médio das
    luzes posicionais 7,52 → 7,41 m.
20. Spots azuis das janelas apertados em **2 luzes**:
    alcance 3,8/3,1 → 3,65/2,95 m com energia +5%.
    Fade begin acompanha (alcance + 3,5).
21. Comprimento do fade de luz posicional apertado de
    2,2 → 2,0 m em **65 luzes** (begin igual; a luz
    some 0,2 m antes no fim do fade, onde já está
    quase apagada).
22. Rótulo além da leitura apertado em **32 rótulos**:
    pixel 0,004/0,003 com faixa 19,5 → 18,5 m, pixel
    0,002 com faixa 15 → 14 m e margem → 1,0 m. Faixa
    média dos rótulos 17,11 → 16,31 m.
23. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 17,5 → 16,5 m
    (poeira de ambiente fica), coluna de fumaça
    24 → 23 m e margem 1,4 → 1,2 m no vapor/poeira
    de perto (faixa ≤ 13 m). Faixa média das
    partículas visíveis 13,40 → 13,03 m.
24. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume
    no miolo iguais): geladeira e ventilador 8 → 7,5 m,
    relógio 6 → 5,5 m, fogo do carro e do mercado
    11,5 → 11 m, TV da sala 8,5 → 8 m, chuva na telha
    9,5 → 9 m, TV da janela 10 → 9,5 m e mar do farol
    24 → 23 m. `max_distance` médio 10,78 → 10,22 m.
25. MultiMesh de faixa > 35 m apertado ×0,96 em **41
    instâncias**, margem ≤ 1,6 m (peça fundida de rua,
    guarda da ponte, mureta, faixas e janelas do
    prédio norte). Faixa média dos MultiMesh visíveis
    43,91 → 42,18 m.

### Fechamento/QA

26. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    móbile em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada. Exclusões iguais às das fusões 13–26,
    agora incluindo `_onda27` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz
    nova), projetando sombra 326 (igual).
27. Continuam exatamente 10 inspecionáveis, visíveis
    na era antes (contagem do harness: 10/10). Nenhum
    objeto novo entrou no grupo. QA físico completo da
    rota (abaixo): 20/20 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.223, malhas visíveis 1.145 (na caixa da
casa 368), projetando sombra 326, faixa média 55,38 m,
materiais override únicos 437, superfícies 1.188,
vértices 1.296.398, GI ligado 264, corpos 1.074,
formas 1.082, MultiMesh visíveis 27 (2.655 instâncias),
omnis 63, partículas 8 (amount 149), vazios 235,
margem média 2,35 m, fade de luz begin médio 7,52 m,
faixa média de rótulo 17,11 m, de MultiMesh 43,91 m,
de partícula 13,40 m, `max_distance` médio de áudio
10,78 m.

Depois da onda (cópia isolada com só o `mundo.gd`
novo, rodada completa): **20 PASS, 0 FAIL, 0 erros de
script** (os 2 checks da onda são o empurrão da
casinha do cachorro e o giro do móbile de origami; as
capturas e o QA pegaram bandeirinhas e rede já
existentes no quintal, a casinha sob a rede/atrás do
varal, a prateleira de plantas cruzando a janela
ampla e o nicho dentro da divisória — trocados/
movidos e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada →
  topo PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior
  PASS; mesa bloqueia (`z=-11,91`), sofá bloqueia
  (`z=-8,48`); quintal/portão PASS; garagem até a
  bancada (1,08 m) PASS; calçadas sul e norte PASS.
- Empurrão da casinha parou em `z=-5,33` (limite
  -5,55). Móbile girando PASS (delta 0,056 amostrado —
  giro contínuo em tempo absoluto); porta do corredor
  abriu por proximidade (`rot=-1,58` rad); era depois
  oculta o móbile e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.231 (5.223, +8 do detalhe/colisão/móbile), malhas
visíveis 1.147 (1.145, +2 do detalhe fundido/móbile),
malhas na casa 368 (igual), projetando sombra 326
(igual), faixa média 55,06 m (55,38), materiais
override únicos 437 (igual), superfícies 1.190
(1.188), vértices 1.303.502 (1.296.398, +7.104 do
detalhe), GI ligado 260 (264), corpos 1.075 e formas
1.083 (+1 colisão nova), MultiMesh visíveis 27
(igual, instâncias iguais 2.655), omnis 63 (zero luz
nova), partículas 8/149 (igual), vazios 235 (igual),
margem média 2,35 m (igual), fade begin médio 7,41 m
(7,52), faixa média de rótulo 16,31 m (17,11), de
MultiMesh 42,18 m (43,91), de partícula 13,03 m
(13,40), `max_distance` médio de áudio 10,22 m
(10,78).

Capturas: `~/workspace/cinzas-capturas-24h-casa27/`
(comedouro do quintal, casinha do cachorro, cabideiro
da varanda, prateleira de plantas, quadro de
formatura, nicho do corredor e móbile do quarto 3
legíveis no enquadramento, mais as vistas gerais da
base; VM/llvmpipe via Xvfb/OpenGL3 — não são prova de
textura final nem do aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da
  VM (headless/llvmpipe). `MONTAR_MS` variou demais
  para provar ganho. Ganho de FPS/calor no aparelho
  não foi medido aqui: o que foi medido é contagem de
  malha/nó/faixa, alcance/fade de luz, faixa de
  rótulo/partícula/MultiMesh e `max_distance` de áudio
  e a rota física. O detalhe novo adiciona +2 malhas
  líquidas visíveis na era antes.
- Peça de faixa 47 m some a 44 m, de faixa 38 m a
  36 m, janela viva de faixa 35 m a 33 m, detalhe
  fundido de faixa 20 m a 18,5 m, miúdo de interior
  de faixa 13,5 m a 12,5 m, peça de faixa 24 m a 22 m
  e silhueta de faixa 60/54 m a 57/51,5 m: de longe o
  detalhe some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir
  da sacada/janela ampla no aparelho se algum detalhe
  some cedo demais na vista do farol. Peça fundida de
  rua, guarda da ponte, mureta, faixas e janelas do
  prédio norte somem ~4% antes, pelo mesmo motivo.
- Rótulo pixel 0,004/0,003 some a 18,5 m em vez de
  19,5 m e o pixel 0,002 a 14 m em vez de 15 m: de
  longe o texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo
  deve ficar igual e a cauda mais contida, mas só o
  print no aparelho confirma que a casa, a rua e os
  feixes azuis não escureceram. Fade de luz 0,2 m mais
  curto pode deixar o fim do fade um pouco mais
  perceptível ao se afastar — conferir andando pela
  rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (17,5 →
  16,5 m) e a coluna de fumaça também (24 → 23 m): de
  muito longe a fumaça some antes do resto da cena —
  conferir da sacada no aparelho.
