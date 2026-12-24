# Atualizações 24h — Onda 23 casa (2026-12-23)

Continuação da onda 22: **polimento, otimização e espaço**.
Um gesto por canto que faltava, sem mover móvel nem
estreitar rota — relógio de pêndulo balançando na parede
sul da sala, banco com almofadas na varanda leste,
skate/bola/tênis no canto do quarto 3, prateleira alta
com caixas e latas na garagem, cadeira com roupa no
quarto dos pais, prateleira de temperos na cozinha e
chaveiro com espelho no hall de entrada — mais uma
passada de otimização só no que o diagnóstico da base
mediu de verdade (peça de faixa 68 m e de faixa 60–62 m
pequena, postes do norte/mercado com alcance ≥ 7,5 m,
fade da luz da casa além do padrão, omnis azuis de
alcance 4,6–5,2 m, spots azuis das janelas, rótulo além
da leitura, partícula além da leitura, áudio 3D com
`max_distance` além da audibilidade, MultiMesh de faixa
> 44 m, margem de histerese ≥ 3 m em faixa ≥ 40 m e
`lod_bias` 1 em miúdo de faixa longa). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 22 itens** (7 visual/espaço + 12
otimização + 3 fechamento/QA). O dedupe de material/forma,
a peça sem faixa nenhuma, o desligamento de GI em peça
pequena de faixa longa, a limpeza de skeleton sem skin e
a poda de vazio entraram no código mas mediram **0
trocas / 0 apertadas / 0 desligados / 0 limpos / 0
podados** na base (tudo sob exclusão/isento das frentes
donas) e **não** são contados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Relógio de pêndulo na parede sul da sala (2,6/2,02/
   -11,16), suspenso sobre o aparador, ao lado do quadro
   da família: caixa de madeira, mostrador com ponteiros
   marcando quase dez da noite e pêndulo balançando no
   plano da parede (1 malha local, animação em tempo
   absoluto alternando metade por quadro com as ondas
   2–22). No depois, relógio caído no chão. (A primeira
   posição, parede leste, duplicava o relógio redondo que
   já existia ali — a captura pegou e foi movido.)
2. Banco com almofadas no trecho leste da varanda
   (1,25/0,45/-6,52), encostado na fachada e livre da
   porta e da rota do quintal: banco de madeira com duas
   almofadas e livro esquecido; 1 colisão própria fora
   das rotas (empurrão do QA bloqueia na face). No
   depois, almofada no piso da varanda.
3. Skate, bola e tênis no canto leste do quarto 3
   (2,52/-17,42), livre da escrivaninha e da rota da
   porta: skate com rodas, bola listrada e par de tênis.
   No depois, skate virado e bola murcha.
4. Prateleira alta na parede leste da garagem (6,3/2,18/
   -15,7), sobre o carro e livre da rota da bancada:
   caixas de papelão, três latas de tinta e capacete.
   No depois, lata caída no chão.
5. Cadeira com roupa no quarto dos pais (-4,15/0,5/
   -16,35), canto livre longe do baú e da penteadeira:
   roupa dobrada no assento e calça no encosto; 1
   colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, roupa no chão.
6. Prateleira de temperos na divisória sul da cozinha
   (1,55/1,82/-11,56), lado da cozinha e suspensa longe
   da rota da mesa: seis potinhos de tempero e garrafa
   de azeite. No depois, potinho caído no chão. (Três
   posições na parede do fundo/leste falharam na captura
   — atrás do armário suspenso, da persiana e da
   geladeira — movida para a divisória sul.)
7. Chaveiro e espelho na parede norte do hall de entrada
   (3,98/1,64/-7,2), suspensos sobre a bicicleta e longe
   da rota da escada: régua com quatro chaves penduradas
   e espelho pequeno. No depois, chave no chão.

### Otimização (passada pós-onda 22, medida no diagnóstico)

8. Peça de faixa 68 m com tamanho < 4 m apertada para
   faixa 60 m e margem ≤ 3 m em **14 malhas** (a que a
   onda 22 apertou de 80 m; silhueta ≥ 4 m mantém a
   faixa).
9. Peça de faixa 60–62 m com tamanho < 2,5 m apertada
   para faixa 52 m e margem ≤ 2,6 m em **9 malhas**
   (detalhe de bairro longe, ilegível nessa distância).
   Faixa média das malhas visíveis 55,69 → 55,45 m (já
   contando o detalhe novo).
10. Postes do norte e omni do mercado apertados em **5
    luzes**: postes 7,6 → 6,8 m com energia +14% e
    mercado 7,8 → 7,0 m com energia +16% (o miolo fica
    igual pela curva; corta a cauda que invadia a rua
    vizinha). Fade begin acompanha (alcance + 3,5).
11. Fade da luz ambiente da casa corrigido: o alcance
    tinha caído de 9 para 7 m numa onda anterior e o
    `distance_fade_begin` ficou em 12,5 m; volta para
    10,5 m (alcance + 3,5), sem mudar alcance nem
    energia em nenhuma era. Fade begin médio das luzes
    posicionais 8,02 → 7,84 m.
12. Omnis azuis restantes (alcance 4,6–5,2 m, atenuação
    1,6) apertados em **10 luzes**: alcance −0,55 m com
    energia +12% (o feixe no miolo fica igual, a cauda
    no cômodo vizinho corta). Fade begin acompanha
    (alcance + 3,5).
13. Spots azuis das janelas apertados em **2 luzes**:
    alcance 5,0/4,3 → 4,6/3,9 m com energia +10%. Fade
    begin acompanha (alcance + 3,5).
14. Rótulo além da leitura apertado em **12 rótulos**:
    pixel 0,003 com faixa 30 → 26 m (2), pixel 0,002 com
    faixa 17 → 15 m (3), margem > 1,9 → 1,4 m (letreiro
    do mercado) e faixa 12 m com margem 1,8 → 1,2 m (6).
    Faixa média dos rótulos 21,95 → 21,60 m.
15. Faixa de partícula além da leitura apertada em **6
    emissores**: coluna de fumaça do depois 33 → 29 m
    (2, igual à do antes), poeira do feixe 15 → 13 m
    (2), mariposas do poste 15 → 12 m e poeira da janela
    da sala 11 → 10 m. Vapor de perto fica como está.
    Faixa média das partículas visíveis 16,15 → 15,65 m.
16. Áudio 3D com `max_distance` além da audibilidade
    apertado em **6 emissores** (`unit_size` e volume no
    miolo iguais): mar do farol 33 → 29 m, TV da janela
    14 → 12 m, chuva na telha 13 → 11,5 m, TV da sala
    12 → 10,5 m, geladeira e ventilador 10 → 9 m.
    `max_distance` médio 14,56 → 13,33 m.
17. MultiMesh de faixa > 44 m apertado ×0,9 em **3
    instâncias** (guarda da ponte do canal 4, poste do
    alambrado e peça do farol), margem ≤ 2,6 m e GI
    desligado nos 3. Faixa média dos MultiMesh visíveis
    21,55 → 21,37 m.
18. Margem de histerese ≥ 3 m em peça de faixa ≥ 40 m
    apertada para 2,6 m em **33 malhas** (personagem e
    itens fora). Margem média 2,45 → 2,43 m.
19. `lod_bias` 1 em miúdo (< 1 m) de faixa ≥ 40 m
    apertado para 0,6 em **1 malha** (quem tem LOD troca
    antes; sem LOD nada muda).

### Fechamento/QA

20. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    pêndulo em malha local faixa 36 m; 2 colisões novas
    nomeadas, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
21. Exclusões iguais às das fusões 13–22, agora
    incluindo `_onda21` e `_onda23` nas referências
    vivas: personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
22. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 21/21 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.162, malhas visíveis 1.038 (na caixa da
casa 341), projetando sombra 294, faixa média 55,69 m,
materiais override únicos 436, superfícies 1.081,
vértices 1.161.848, GI ligado 262, corpos 1.068, formas
1.076, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,45 m, fade de luz begin médio 8,02 m, faixa média de
rótulo 21,95 m, de MultiMesh 21,55 m, de partícula
16,15 m, `max_distance` médio de áudio 14,56 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **21 PASS, 0 FAIL, 0 erros de script**
(os 3 checks da onda são os empurrões do banco da
varanda e da cadeira dos pais e a animação do pêndulo; a
captura pegou o relógio duplicando o redondo da parede
leste e os temperos atrás do armário/persiana/geladeira
— movidos e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,12`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,08 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do banco parou em `z=-5,92` (limite -6,15);
  empurrão da cadeira parou em `x=-3,78` (limite -4,50).
  Pêndulo balançando PASS (delta 0,63 amostrado em 2 s —
  oscilação, não salto); porta do corredor abriu por
  proximidade (`rot=-1,78` rad); era depois oculta o
  pêndulo e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.172 (5.162, +10 do detalhe/colisões/pêndulo), malhas
visíveis 1.040 (1.038, +2 do detalhe fundido/pêndulo),
malhas na casa 342 (341), projetando sombra 294
(igual), faixa média 55,45 m (55,69), materiais override
únicos 436 (igual), superfícies 1.083 (1.081), vértices
1.170.236 (1.161.848, +8.388 do detalhe), GI ligado 262
(igual), corpos 1.070 e formas 1.078 (+2 colisões novas),
MultiMesh visíveis 108 (igual, instâncias iguais 3.803),
omnis 63 (zero luz nova), partículas 8/149 (igual),
vazios 226 (igual), margem média 2,43 m (2,45), fade
begin médio 7,84 m (8,02), faixa média de rótulo 21,60 m
(21,95), de MultiMesh 21,37 m (21,55), de partícula
15,65 m (16,15), `max_distance` médio de áudio 13,33 m
(14,56).

Capturas: `~/workspace/cinzas-capturas-24h-casa23/`
(11 PNGs: relógio ao lado do quadro da família sobre o
aparador, banco da varanda, prateleira da garagem,
temperos na divisória e chaveiro do hall legíveis no
enquadramento; a do quarto 3 ficou dentro de um objeto
escuro e a da cadeira dos pais dentro do guarda-roupa —
essas valem pela posição fora das rotas e, no caso da
cadeira, pelo empurrão do QA. A rodada de capturas foi
cortada pelo timeout com a VM sob carga de outras
frentes, depois de 11 vistas. VM/llvmpipe via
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
- Peça de faixa 68 m com tamanho < 4 m some a 60 m e a
  de faixa 60–62 m com tamanho < 2,5 m some a 52 m: de
  longe o detalhe de bairro some antes (já ilegível
  nessa distância); a silhueta grande continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho se
  algum detalhe some cedo demais na vista do farol.
  Guarda da ponte, poste do alambrado e peça do farol
  somem ~10% antes, pelo mesmo motivo.
- Rótulo pixel 0,003 some a 26 m em vez de 30 m e o
  pixel 0,002 a 15 m em vez de 17 m: de longe o texto
  some (já ilegível nessa distância).
- Alcance menor dos postes do norte, do omni do mercado,
  dos omnis azuis e dos spots das janelas com energia
  compensada é calculado pela curva de atenuação, não
  medido em pixel: o miolo deve ficar igual e a cauda
  mais contida, mas só o print no aparelho confirma que
  a rua, o mercado e os feixes azuis não escureceram.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas o mar do farol e os sons da casa somem alguns
  metros antes ao se afastar — conferir de ouvido no
  aparelho.
- Coluna de fumaça do depois e poeira do feixe somem
  alguns metros antes (33 → 29 m e 15 → 13 m): de muito
  longe a fumaça/poeira some antes do resto da cena —
  conferir da sacada no aparelho.
