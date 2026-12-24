# Atualizações 24h — Onda 18 casa (2026-12-23)

Continuação da onda 17: **polimento, otimização e espaço**.
A casa arrumada para a noite, um gesto de organização por
cômodo sem mover móvel nem estreitar rota — cesto de mantas
no canto de leitura, tapete de pia na cozinha, prateleira
sobre a escrivaninha do quarto, tapete de banheiro, painel
de ferramentas na garagem, livros/manta no banco da janela
ampla e móbile de conchas balançando na varanda leste —
mais uma passada de otimização só no que o diagnóstico da
base mediu de verdade (AABB de partícula 8×8×8 em todos os
emissores, fade de luz posicional longo demais, rótulo
interior com faixa ilegível, plafon da garagem vazando e
portas/papagaio do `_process` todo quadro). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 15 itens** (7 visual/espaço + 5
otimização + 3 fechamento/QA). O dedupe de material/forma
e a poda de vazio pós-onda 17 entraram no código mas
mediram **0 trocas / 0 podados** na base e **não** são
contados. O diagnóstico também mediu 0 para decal (não há
nenhum), `visibility_range_begin` maior que 0 e material
de superfície duplicado dentro de `ArrayMesh` — frentes já
fechadas pelas ondas anteriores, sem item novo. MultiMesh
próximo de mesma assinatura que sobrou tem era diferente
(antes × sempre): fundir quebraria a era depois, então
ficou de propósito.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (organização, sem poluir rota)

1. Cesto de mantas trançado no canto de leitura, leste da
   poltrona (-4,35/-8,75), fora da passadeira sala→hall e
   do sofá, com duas mantas dobradas e uma caindo pela
   borda; 1 colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, tombado com a manta no
   chão.
2. Tapete de pia na cozinha (x3,78, z-13,65..-11,75) com
   borda e listras, rente ao piso e sem colisão: a área de
   trabalho da pia/fogão se lê no chão. No depois,
   enrolado junto à parede leste.
3. Prateleira sobre a escrivaninha do quarto do Marley
   (parede norte, y1,78), com seis livros em pé e caixa
   organizados, fora do vão da porta. No depois, prateleira
   e livro caídos no chão do quarto.
4. Tapete de banheiro no anexo (x0, z-17,62) com borda e
   faixa central, rente ao piso, sem colisão. No depois,
   torto e escurecido.
5. Painel de ferramentas na parede leste norte da garagem
   (x6,42, z-13,15), longe da bancada e da faixa de
   passagem: quatro chaves em ganchos e faixa de
   ferramentas. No depois, painel torto e chave no chão.
6. Livros empilhados e manta dobrada na ponta leste do
   banco da janela ampla (estar superior, y3,5), sem
   ocupar o lugar de sentar. No depois, manta e livro no
   piso do estar.
7. Móbile de conchas pendurado na varanda leste
   (3,55/2,62/-6,55), balançando no vento da noite
   (1 malha local, animação em tempo absoluto alternando
   metade por quadro com as ondas 2–17). No depois, caído
   na varanda.

### Otimização (passada pós-onda 17, medida no diagnóstico)

8. `visibility_aabb` de partícula calculado por emissor
   (extents da forma de emissão + deriva máxima
   velocidade×vida + ½·gravidade×vida² + espalhamento do
   cone perpendicular à direção + raio da esfera na escala
   máxima): os 15 emissores tinham o mesmo AABB padrão de
   8×8×8 m. **11 apertaram** (soma de volume
   5.632 → 994 m³; vapor do café 512 → 0,08 m³, poeira da
   janela da sala 512 → 30 m³, fogo 512 → 4,2 m³) e
   **4 corrigiram para cima** porque o AABB era menor que a
   emissão/viagem real e a partícula sumia com o emissor
   fora da tela (poeira do bairro emite em caixa de
   68×32 m; as três colunas de fumaça sobem ~15–25 m). A
   faixa de visibilidade de cada emissor não mudou.
9. `distance_fade_length` das luzes posicionais
   4,5 → 2,5 m em **68 luzes** (63 omnis visíveis na era
   antes + spots e luzes da outra era): o fade começa
   depois do alcance da luz (begin = alcance + 3,5 m em
   todas), então o length longo só mantinha a luz no
   cluster por mais 2 m de distância da câmera; o miolo
   iluminado não muda.
10. Rótulo 3D interior com faixa 14–17 m → 12 m
    (**7 rótulos** dentro da caixa da casa, margem
    acompanhando até 1,8 m): texto de parede ilegível além
    disso; rótulo de rua/praça fica como está.
11. Plafon da garagem: alcance 5,2 → 4,4 m com energia
    +7% — a garagem é estreita (x4,5..6,6), o miolo fica
    igual, o vazamento para cozinha/quarto cai e o volume
    de influência da luz cai 39%. Plafon da sala (única
    omni com sombra) e práticos fracos/azuis ficam como
    estão.
12. Portas da casa e papagaio do `_process` alternam
    metade por quadro, como exposição/vida (onda 12) e
    rua viva/casa 500 (onda 11): portas com delta dobrado
    (velocidade de abrir igual, proximidade conferida
    30×/s) e papagaio em tempo absoluto (sem deriva).
    Metade do custo de CPU dos dois por quadro; o QA
    confere a porta do corredor abrindo por proximidade.

### Fechamento/QA

13. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    1 colisão nova nomeada, fora das rotas. Update da onda
    alterna metade por quadro e é defensivo contra
    referência liberada.
14. Exclusões iguais às das fusões 13–17, agora incluindo
    `_onda18` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
15. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 22/22 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, mesma rota):
**17 PASS, 0 FAIL**. Métricas da base na era antes: nós
5.118, malhas visíveis 1.028 (na caixa da casa 335),
projetando sombra 294, faixa média 59,26 m, materiais
override únicos 436, superfícies 1.071, vértices
1.117.535, GI ligado 262, corpos 1.061, formas 1.069
(ativas 747), MultiMesh visíveis 108 (3.803 instâncias),
omnis 63, partículas 8 (amount 149), vazios 226.

Depois da onda (cópia fresca, rodada completa):
**22 PASS, 0 FAIL, 0 erros de script** (os 5 checks a mais
são o empurrão do cesto, a animação do móbile, a porta do
corredor abrindo e a era depois — móbile oculto e colisão
do cesto desligada).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,04 m)
  PASS; calçadas sul e norte PASS.
- Empurrões PASS: sapateira da onda 17 (`z=-6,08`) e
  cesto de mantas novo parou em `x=-3,68` (limite -3,95).
  Móbile animando PASS (delta 0,367 amostrado); porta do
  corredor abriu por proximidade (`rot=-1,78` rad).

Métricas depois (era antes): nós 5.126 (5.118, +8 do
detalhe/colisão/móbile), malhas visíveis 1.030 (1.028,
+2 do detalhe fundido/móbile), malhas na casa 336 (335),
projetando sombra 294 (igual), faixa média 59,20 m
(59,26), materiais override únicos 436 (igual),
superfícies 1.073 (1.071), vértices 1.124.609
(1.117.535, +7.074 do detalhe), GI ligado 262 (igual),
corpos 1.062 e formas 1.070 (+1 colisão nova), MultiMesh
visíveis 108 (igual, instâncias iguais 3.803), omnis 63
(zero luz nova), partículas 8/149 (igual), vazios 226
(igual).

Capturas: `~/workspace/cinzas-capturas-24h-casa18/`
(7 PNGs: sala, mesa/cozinha, hall/escada, estar superior,
quintal, garagem e corredor sul; VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho. A do estar superior mostra a manta/livros no
banco da janela e a da sala mostra a prateleira do quarto
pelo vão da porta; os enquadramentos de garagem e quintal
ficaram ruins e não provam o painel de ferramentas nem o
móbile).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes; `MONTAR_MS` variou demais para provar ganho.
  Ganho de FPS/calor no aparelho não foi medido aqui: o
  que foi medido é contagem de malha/nó/faixa, AABB de
  partícula, fade/alcance de luz e a rota física. O
  detalhe novo adiciona +2 malhas líquidas visíveis na
  era antes.
- O AABB de partícula é um limite conservador calculado
  (deriva máxima + cone + escala máxima), não o envelope
  medido quadro a quadro: emissor pequeno culla muito
  antes, mas o volume total somado sobe por causa das
  4 correções para cima (poeira do bairro e colunas de
  fumaça), que antes sumiam cedo demais — é correção de
  pop, não ganho de cull nesses quatro.
- O ajuste de plafon da garagem (alcance menor, energia
  +7%) e o fade de luz mais curto são calculados pela
  curva de atenuação/fade, não medidos em pixel: o miolo
  deve ficar igual e a borda mais contida, mas só o print
  no aparelho confirma que não escureceu canto nenhum.
- Portas conferindo proximidade 30×/s em vez de 60×/s:
  a abertura pode começar até um quadro depois; a
  velocidade de abrir é a mesma (delta dobrado).
