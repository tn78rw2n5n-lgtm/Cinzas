# Atualizações 24h — Onda 17 casa (2026-12-23)

Continuação da onda 16: **polimento visual, otimização e
espaço**. A casa ganha leitura de circulação e respiro sem
mover móvel nem estreitar rota — passadeira definindo o
caminho sala→hall, espelho alto no vão estreito da ala da
escada, quadros subindo a parede leste, runner na mesa
posta, pedras no caminho porta→portão, sapateira organizada
na varanda oeste e placa de boas-vindas balançando junto à
porta — mais uma passada de otimização só no que o
diagnóstico da base mediu de verdade (merge de MultiMesh
próximo, dedupe pós-onda 16, poda de vazio só-grupo-era e
alcance de plafon morando no cômodo). Só `scripts/mundo.gd`
+ este documento. Roteiro/falas intactos; continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta
frente. Zero luz nova, nenhum asset novo.

**Contagem explícita: 15 itens** (7 visual/espaço + 5
otimização + 3 fechamento/QA). O dedupe de malha primitiva
e de forma de colisão entrou no código mas mediu **0
trocas** na base (as repetições já compartilham instância)
e **não** é contado. O diagnóstico também mediu 0 para
material de superfície duplicado dentro de ArrayMesh,
transparência ociosa e faixa/sombra de peça interior —
frentes já fechadas pelas ondas anteriores, sem item novo.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (respiro e organização, sem poluir rota)

1. Passadeira de circulação na sala (x0,2–4,4, z=-10,35)
   com borda e listras, rente ao piso (topo 0,085 m, sem
   colisão): o caminho sala→vão do hall se lê no chão, sem
   mover móvel nenhum. No depois, torta, empoeirada e com
   a ponta enrolada.
2. Espelho alto (1,7 m) rente à parede oeste do hall da
   escada, com moldura de madeira e faixa diagonal de
   reflexo azulado (sem luz nova): amplia o
   vão estreito da ala (x4,65–6,35) e devolve o azul da
   janela leste. No depois, rachado e torto.
3. Dois quadros subindo a parede leste da escada,
   acompanhando os lances (y2,05 no primeiro, y3,65 no
   segundo), rente à parede e fora da rota de 1,30 m, com
   passe-partout. No depois, um torto na parede e um caído
   encostado no hall.
4. Runner na mesa posta com faixa central, pontas caídas
   nas extremidades e franja (tampo medido ~0,75 m, runner
   rente sob os pratos). No depois, amassado no chão da
   cozinha.
5. Cinco pedras achatadas no caminho porta da frente→
   portão do quintal (step livre, sem colisão): leitura de
   entrada sem fechar o quintal. No depois, duas
   deslocadas e uma rachada.
6. Sapateira organizada na varanda oeste, contra a parede
   da frente e longe da porta: corpo com prateleira e três
   pares de sapato alinhados em cima e embaixo, 1 colisão
   própria fora das rotas (empurrão do QA bloqueia na
   face). No depois, tombada.
7. Placa de boas-vindas pendurada junto à porta da frente,
   balançando no vento da noite (1 malha local, animação
   em tempo absoluto alternando metade por quadro com as
   ondas 2–16). No depois, caída na varanda.

### Otimização (passada pós-onda 16, medida no diagnóstico)

8. Merge de `MultiMeshInstance3D` de mesma assinatura
   (era/malha/material/faixa/sombra/GI/layers) com centros
   a menos de 8 m — sacada e canteiro: **5 nós fundidos em
   5 grupos, 132 instâncias**, transforms convertidos para
   o espaço do destino e AABB local recalculado. Os grupos
   distantes (36 excedentes brutos no diagnóstico) ficam
   separados de propósito: são célula de cull, fundir
   pioraria o frustum. MultiMesh visíveis na era antes
   111 → 108, na depois 102 → 99, instâncias iguais.
9. Dedupe de material duplicado surgido depois da passada
   da onda 14 (props/almofadas da onda 16): **2 trocas, 2
   instâncias eliminadas**, mesma chave de identidade e
   mesmas exclusões de material referenciado da onda 14.
   Materiais override únicos entre visíveis 438 → 436 (já
   contando o detalhe novo).
10. Poda de `Node3D` folha vazio só-grupo-era, sem
    meta/script/referência: **3 nós podados**. O resto dos
    78 candidatos do diagnóstico é rosto de vizinho
    (Olho/Boca), animado (catavento/gato/pombo) ou nome
    protegido — fora de propósito pelo `fora()`/excluídos.
11. Plafons de cozinha e quarto: alcance 5,2 → 4,6 m com
    energia +9% — o miolo do cômodo fica igual, o
    vazamento para o cômodo vizinho cai e o volume de
    influência da luz cai 31% (menos pixel pagando omni no
    Mobile). Plafon da sala (única omni com sombra) e
    práticos fracos/azuis ficam como estão.
12. Respiro central da casa (`_luz_casa`): alcance 9 → 7 m,
    sem vazar para a rua; a energia segue a de
    `aplicar_era` (0,15 antes / 0,7 depois).

### Fechamento/QA

13. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa
    36 m; 1 colisão nova nomeada, fora das rotas. Update da
    onda alterna metade por quadro e é defensivo contra
    referência liberada.
14. Exclusões iguais às das fusões 13–16, agora incluindo
    `_onda17` nas referências vivas: personagem/
    vizinho/inspecionável/feixe não são tocados. Omnis
    visíveis seguem 63 (zero luz nova), projetando sombra
    294 (igual), GI ligado 262 (igual).
15. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 24/24 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, mesma rota):
**22 PASS, 0 FAIL**. Métricas da base na era antes: nós
5.096 (na caixa da casa 1.631), malhas visíveis 1.026 (na
casa 374), projetando sombra 294, faixa média 59,33 m,
materiais override únicos 438, superfícies 1.069, vértices
1.153.710, GI ligado 262, corpos 1.060, formas 1.068
(ativas 746), MultiMesh visíveis 111 (3.803 instâncias),
omnis 63, partículas 8 (amount 149), vazios 183.

Depois da onda (cópia fresca, rodada completa):
**24 PASS, 0 FAIL, 0 erros de script** (os 2 checks a mais
são o empurrão da sapateira e a animação da placa).

- Inspecionáveis 10/10; rota sala → passadeira → vão do
  hall → bolso/base da escada → patamar PASS (`y=1,61`),
  parada no patamar sem deslizar PASS, topo PASS
  (`y=3,26`), vão oeste → estar superior → janela ampla a
  2,11 m PASS.
- Sacada alcançável e grade bloqueando PASS (`z=-6,33`);
  descida pela borda leste PASS (`y=0,07`); mesa bloqueia
  (`z=-11,92`), sofá bloqueia (`z=-8,48`); quintal pelas
  pedras porta→portão PASS.
- Empurrão novo PASS: sapateira parou em `z=-6,07`
  (limite -6,30). Placa animando PASS (amplitude 0,134 rad
  amostrada).

Métricas depois (era antes): nós 5.096 (igual à base; na
caixa da casa 1.629), malhas visíveis 1.028 (1.026, +2 do
detalhe fundido/placa), malhas na casa 376 (374),
projetando sombra 294 (igual), faixa média 59,26 m
(59,33), materiais override únicos 436 (438), superfícies
1.071 (1.069), vértices 1.156.242 (1.153.710, +2.532 do
detalhe), GI ligado 262 (igual), corpos 1.061 e formas
1.069 (+1 colisão nova), MultiMesh visíveis 108 (111,
instâncias iguais 3.803), omnis 63 (zero luz nova),
partículas 8/149 (igual), vazios 180 (183). Na era depois:
malhas visíveis 860 (859), MultiMesh 99 (102).

Capturas: `~/workspace/cinzas-capturas-24h-casa17/`
(4 PNGs: sala/passadeira, hall/espelho, mesa/runner e
quintal/pedras; VM/llvmpipe via Xvfb/OpenGL3 — não são
prova de textura final nem do aparelho. A primeira
captura do hall mostrou a faixa de reflexo do espelho
clara demais, como um X neon: ela foi refeita fina e na
malha comum da era, sem emissivo, e recapturada).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes; `MONTAR_MS` variou demais para provar ganho.
  Ganho de FPS/calor no aparelho não foi medido aqui: o
  que foi medido é contagem de malha/nó/MultiMesh/faixa,
  alcance de omni e a rota física. O detalhe novo adiciona
  +2 malhas líquidas visíveis na era antes.
- O ajuste de plafon (alcance menor, energia +9%) é
  calculado pela curva de atenuação, não medido em pixel:
  o miolo do cômodo deve ficar igual e a borda mais
  contida, mas só o print no aparelho confirma que não
  escureceu canto nenhum.
- Espelho é vidro com faixa de reflexo pintada,
  não reflexo real (Mobile sem planar reflection aqui) —
  amplia a leitura do hall, não reflete o Marley.
- A passadeira passa sob a borda da mochila do hall (onda
  16): visual de casa vivida, rota física passa ao norte
  dela como antes — nenhum dos dois foi movido.
