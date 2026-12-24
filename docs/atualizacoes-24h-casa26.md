# Atualizações 24h — Onda 26 casa (2026-12-23)

Continuação da onda 25: **polimento, otimização e espaço**.
Um gesto por canto que faltava, sem mover móvel nem
estreitar rota — prateleira alta no quarto 2, trio de
quadros no estar superior, mangueira e ferramentas no
muro do quintal, prateleira de toalhas no banheiro,
pendente sobre a mesinha da sala, sino de vento balançando
na sacada e cesto de mantas no estar superior — mais uma
passada de otimização só no que o diagnóstico da base
mediu de verdade (peça de faixa 50/42/38/22 m, miúdo de
faixa 15 m, `lod_bias` 0,75 de faixa ≥ 54 m, omnis de
alcance 3,85–4,1 m e omnis grandes 6,2–7,05 m, spots
azuis das janelas, comprimento do fade de luz, rótulo
além da leitura, partícula de faixa 19/25,5 m e margem
2 m de perto, áudio 3D de geladeira/ventilador/relógio/
fogo/TV/chuva/mar e MultiMesh de faixa > 41 m). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada
foi publicado por esta frente. Zero luz nova, nenhum
asset novo.

**Contagem explícita: 24 itens** (7 visual/espaço + 14
otimização + 3 fechamento/QA). O dedupe de material/
forma, a peça sem faixa nenhuma, o GI em peça < 2,8 m de
faixa ≥ 50 m, a margem ≥ 2,6 m em faixa ≥ 60 m, a
limpeza de skeleton sem skin e a poda de vazio entraram
no código mas mediram **0 trocas / 0 apertadas / 0
desligados / 0 limpos / 0 podados** na base (tudo sob
exclusão/isento das frentes donas) e **não** são
contados. O diagnóstico também mediu o bucket grande de
faixa 48 m miúda (151 visíveis) e faixa 80 m: são
sobrancelha/corpo de personagem da rua e ave no fio —
excluídos, não tocados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Prateleira alta na parede leste do quarto 2
   (-1,08/2,25/-17,35), sobre a penteadeira e longe da
   cama e da rota da porta: quatro livros, caixa com
   tampa e planta. No depois, livro caído. (As capturas
   pegaram tapeçaria na parede oeste e janela na sul —
   movida duas vezes.)
2. Trio de quadros de paisagem na divisória sul do
   estar superior (x2,15–3,59/4,78/-12,42), altos e sem
   colisão sobre a rota de chegada. No depois, quadro
   caído encostado na divisória.
3. Mangueira enrolada e ferramentas (pá e enxada) no
   muro oeste do quintal (-5,62/1,12/-3,55), entre a
   fonte e a caixa de correio, fora da rota do portão.
   No depois, mangueira caída no piso. (As capturas
   pegaram planta pendente, janela e catavento nos
   trechos da parede da casa — movida para o muro.)
4. Prateleira de toalhas na parede leste do banheiro
   (0,68/1,95/-17,45), entre o box e o roupeiro,
   suspensa longe da porta: três toalhas dobradas e
   dois frascos. No depois, toalha caída no piso. (A
   primeira posição ficava embutida na divisória — a
   captura pegou e foi recuada.)
5. Pendente sobre a mesinha de mármore da sala
   (0,9/2,42/-8,5), cúpula e lâmpada quente desenhadas
   sem luz nova, alto e fora da rota. No depois, cúpula
   caída no piso.
6. Sino de vento de cinco tubos preso à grade leste da
   sacada (1,95/4,5/-6,15), longe da mesinha e da
   cadeira, balançando na brisa da noite (1 malha local,
   animação em tempo absoluto alternando metade por
   quadro com as ondas 2–25). No depois, tubo caído no
   piso da sacada.
7. Cesto de mantas no canto sudoeste do estar superior
   (-5,9/3,42/-12,0), fora da rota da janela ampla e do
   baú do estar: cesto com três mantas enroladas; 1
   colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, manta caída. (A
   primeira posição, no canto sudeste, bloqueava a rota
   da janela ampla — o QA pegou e foi movido.)

### Otimização (passada pós-onda 25, medida no diagnóstico)

8. Peça de faixa 50 m com tamanho < 2,8 m apertada para
   faixa 47 m e margem ≤ 2,0 m em **23 malhas** (a que a
   onda 25 apertou para 50 m; silhueta ≥ 2,8 m mantém a
   faixa).
9. Peça de faixa 41–43 m com tamanho < 2,8 m apertada
   para faixa 38 m e margem ≤ 1,9 m em **57 malhas**
   (copa de árvore ≥ 2,8 m mantém a faixa).
10. Peça de faixa 37–39 m com tamanho 1–1,5 m (janela
    viva/acesa da rua) apertada para faixa 35 m e
    margem ≤ 1,8 m em **30 malhas**.
11. Peça de faixa 21–23 m com tamanho < 2,8 m (detalhe
    fundido da casa/rua) apertada para faixa 20 m e
    margem ≤ 1,6 m em **103 malhas** (inspecionável fora
    pela exclusão).
12. Miúdo (< 1 m) de faixa 14–16 m (detalhe de interior)
    apertado para faixa 13,5 m e margem ≤ 1,4 m em
    **147 malhas**. Faixa média das malhas visíveis
    55,97 → 55,38 m (já contando o detalhe novo).
13. `lod_bias` 0,75 em peça de faixa ≥ 54 m apertado
    para 0,6 em **56 malhas** (quem tem LOD troca antes;
    sem LOD nada muda).
14. Omnis de alcance 3,85–4,1 m e atenuação ≥ 1,55 sem
    sombra apertados em **25 luzes**: alcance −0,25 m
    com energia +7% (o miolo fica igual pela curva;
    corta a cauda). Fade begin acompanha (alcance + 3,5).
15. Omnis grandes 6,2–7,05 m sem sombra apertados em
    **8 luzes** (postes 6,25 m, azuis de poste 6,7 m e
    rebote 7,0 m; fogo fora pela exclusão): alcance
    −0,4 m com energia +8%. Fade begin acompanha
    (alcance + 3,5). Fade begin médio das luzes
    posicionais 7,67 → 7,52 m.
16. Spots azuis das janelas apertados em **2 luzes**:
    alcance 4,0/3,3 → 3,8/3,1 m com energia +6%. Fade
    begin acompanha (alcance + 3,5).
17. Comprimento do fade de luz posicional apertado de
    2,5 → 2,2 m em **65 luzes** (begin igual; a luz some
    0,3 m antes no fim do fade, onde já está quase
    apagada).
18. Rótulo além da leitura apertado em **33 rótulos**:
    pixel 0,004/0,003 com faixa 21 → 19,5 m, pixel
    0,002 com faixa 16,5 → 15 m e margem → 1,0 m. Faixa
    média dos rótulos 18,20 → 17,11 m.
19. Faixa de partícula além da leitura apertada em
    **10 emissores**: fogo/fumaça 19 → 17,5 m (poeira de
    ambiente fica), coluna de fumaça 25,5 → 24 m e
    margem 2 → 1,4 m no vapor/poeira de perto (faixa
    ≤ 13 m). Faixa média das partículas visíveis
    13,96 → 13,40 m.
20. Áudio 3D com `max_distance` além da audibilidade
    apertado em **9 emissores** (`unit_size` e volume no
    miolo iguais): geladeira e ventilador 9 → 8 m,
    relógio 7 → 6 m, fogo do carro e do mercado
    12,5 → 11,5 m, TV da sala 9,5 → 8,5 m, chuva na
    telha 10,5 → 9,5 m, TV da janela 11 → 10 m e mar do
    farol 25,5 → 24 m. `max_distance` médio
    11,83 → 10,78 m.
21. MultiMesh de faixa > 41 m apertado em **13
    instâncias**: faixa > 58 m ×0,94 e faixa 41–50 m
    ×0,95, margem ≤ 1,7 m (peça fundida de rua, guarda
    da ponte, mureta, faixas e janelas do prédio norte).
    Faixa média dos MultiMesh visíveis 45,46 → 43,91 m.

### Fechamento/QA

22. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    sino de vento em malha local faixa 36 m; 1 colisão
    nova nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
23. Exclusões iguais às das fusões 13–25, agora
    incluindo `_onda26` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 326 (igual).
24. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 20/20 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.215, malhas visíveis 1.143 (na caixa da
casa 367), projetando sombra 326, faixa média 55,97 m,
materiais override únicos 437, superfícies 1.186,
vértices 1.290.632, GI ligado 264, corpos 1.073, formas
1.081, MultiMesh visíveis 27 (2.655 instâncias), omnis
63, partículas 8 (amount 149), vazios 235, margem média
2,36 m, fade de luz begin médio 7,67 m, faixa média de
rótulo 18,20 m, de MultiMesh 45,46 m, de partícula
13,96 m, `max_distance` médio de áudio 11,83 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **20 PASS, 0 FAIL, 0 erros de script**
(os 2 checks da onda são o empurrão do cesto do estar
superior e o balanço do sino de vento; as capturas e o
QA pegaram o cesto na rota da janela, a prateleira do
quarto 2 sobre tapeçaria/janela, a mangueira sobre
planta/janela/catavento e as toalhas embutidas na
divisória — movidos e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,08 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do cesto parou em `x=-4,94` (limite -5,35).
  Sino balançando PASS (delta 0,143 amostrado — balanço
  contínuo em tempo absoluto); porta do corredor abriu
  por proximidade (`rot=-1,64` rad); era depois oculta o
  sino e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.223 (5.215, +8 do detalhe/colisão/sino), malhas
visíveis 1.145 (1.143, +2 do detalhe fundido/sino),
malhas na casa 367 (igual), projetando sombra 326
(igual), faixa média 55,38 m (55,97), materiais override
únicos 437 (igual), superfícies 1.188 (1.186), vértices
1.296.398 (1.290.632, +5.766 do detalhe), GI ligado 264
(igual), corpos 1.074 e formas 1.082 (+1 colisão nova),
MultiMesh visíveis 27 (igual, instâncias iguais 2.655),
omnis 63 (zero luz nova), partículas 8/149 (igual),
vazios 235 (igual), margem média 2,35 m (2,36), fade
begin médio 7,52 m (7,67), faixa média de rótulo
17,11 m (18,20), de MultiMesh 43,91 m (45,46), de
partícula 13,40 m (13,96), `max_distance` médio de
áudio 10,78 m (11,83).

Capturas: `~/workspace/cinzas-capturas-24h-casa26/`
(8 PNGs: prateleira do quarto 2 sobre a penteadeira,
quadros do estar superior, mangueira no muro do quintal,
toalhas do banheiro, pendente da sala, sino sobre a
grade da sacada, cesto do estar superior e sala geral
legíveis no enquadramento; o sino fica perto do
catavento da onda 25 na vista da sacada. VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe). `MONTAR_MS` variou demais para
  provar ganho. Ganho de FPS/calor no aparelho não foi
  medido aqui: o que foi medido é contagem de malha/nó/
  faixa, alcance/fade de luz, faixa de rótulo/partícula/
  MultiMesh e `max_distance` de áudio e a rota física.
  O detalhe novo adiciona +2 malhas líquidas visíveis na
  era antes.
- Peça de faixa 50 m some a 47 m, de faixa 42 m a 38 m,
  janela viva de faixa 38 m a 35 m, detalhe fundido de
  faixa 22 m a 20 m e miúdo de interior de faixa 15 m a
  13,5 m: de longe o detalhe some antes (já ilegível
  nessa distância); a silhueta grande continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho se
  algum detalhe some cedo demais na vista do farol.
  Peça fundida de rua, guarda da ponte, mureta, faixas e
  janelas do prédio norte somem ~5–6% antes, pelo mesmo
  motivo.
- Rótulo pixel 0,004/0,003 some a 19,5 m em vez de 21 m
  e o pixel 0,002 a 15 m em vez de 16,5 m: de longe o
  texto some (já ilegível nessa distância).
- Alcance menor dos omnis médios/grandes e dos spots
  das janelas com energia compensada é calculado pela
  curva de atenuação, não medido em pixel: o miolo deve
  ficar igual e a cauda mais contida, mas só o print no
  aparelho confirma que a casa, a rua e os feixes azuis
  não escureceram. Fade de luz 0,3 m mais curto pode
  deixar o fim do fade um pouco mais perceptível ao se
  afastar — conferir andando pela rua no aparelho.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas geladeira, ventilador, relógio, fogo, TVs, chuva
  e mar do farol somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Fogo/fumaça somem alguns metros antes (19 → 17,5 m) e
  a coluna de fumaça também (25,5 → 24 m): de muito
  longe a fumaça some antes do resto da cena — conferir
  da sacada no aparelho.
