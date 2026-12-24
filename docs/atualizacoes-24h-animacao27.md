# Onda 27 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: sobrancelha em barra
longa/preta, olho em bolinha verde/azul, sobrancelha da
Marquise enterrada (pontinhos pálidos = segundo par de
olhos), crescente claro da gola, quadrado de barba do
Amaric, franja dentada/faixa preta da calota, dente
branco em repouso, aro grosso dos óculos e camisa
manchada — limites das capturas da onda 26.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao27.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 26)

- **Sobrancelha**: segmentos espaçados 17 mm com
  meia-largura de 13,8 mm = barra de ~44 mm, cor ainda
  quase preta no elenco; a da Marquise lia pontinhos
  pálidos acima dos olhos (segundo par de olhos).
- **Causa medida (Marquise)**: decodificando
  `assets/corpo_mint_f.json` (posições int16/1000), a
  superfície na sobrancelha F é z 0,081–0,089 e na boca
  z 0,102 — as réguas antigas (0,070/0,095) enterravam
  o fio 6–14 mm e o lábio; os pontinhos eram a
  interseção do fio enterrado com a testa.
- **Olho**: globo largo (escala_x 1,12) com íris clara
  (lum 0,235 no Marley) lia bolinha verde/azul no
  branco; cílios na mesma cor da sobrancelha.
- **Gola**: crescente azul-claro sob o queixo nos cinco
  — triângulos de zona camisa com mistura dentro da
  abertura ficavam meio pele, e o topo do anel da gola
  pegava a luz de cima.
- **Barba/boca**: quadrados laterais do Amaric ainda
  fortes, cavanhaque do Marley em mancha, dente branco
  visível com a boca fechada (Amaric/Kaick), ponto rosa
  no queixo da Marquise.
- **Cabelo/roupa**: franja do Kaick em dentes, faixa
  preta na linha do cabelo, mecha da Marquise como
  protetor de orelha, camisa com manchas escuras
  (razão de textura 0,78–1,18), faixa-cinto na bainha,
  testa brilhando como plástico (zona T).

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa27-animacao`)
por causa das ondas paralelas na mesma máquina; o
arquivo real estava idêntico ao da cópia ao aplicar
(md5 conferido antes/depois).

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 72 pass / **11 fail** (as 11 asserções novas) |
| `qa_24h_animacao27` (novo, +11 asserções sobre o 26) | **83 pass / 0 fail** |
| `qa_24h_animacao26` (regressão) | **70/72** — os 2 fails são a régua antiga da Marquise (fio frente 0,0848 contra surf 0,070; lábio 0,1015 contra 0,095), corrigida no QA27 pela superfície medida no asset; antes da correção de superfície a regressão fechou 72/72 |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
Um parse error por comentário no meio da expressão da
franja (mesma classe dos bugs das ondas 24/25) foi pego
no `--check-only` e corrigido antes de capturar.
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao26/` (antes) e
`~/workspace/cinzas-capturas-24h-animacao27/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira; harness,
não substitui o teste no iPhone 13). Quatro rodadas de
captura: a 1ª mostrou gola ainda clara, faixa preta na
testa do Amaric e sobrancelha da Marquise em pontinhos;
a 2ª, gola em babador escuro ao compensar demais
(revertido p/ 0,86) e fio F ainda enterrado; a medição
do asset achou a causa (superfície F errada) e a 3ª/4ª
fecharam QA27 com o fio emergindo.

Métricas medidas (antes → depois):

- Sobrancelha: vão entre segmentos 17,0 → **14,6 mm**;
  luminância do fio do Marley 0,126 → **≥0,155**
  (castanha); fio da Marquise frente 0,0748 → **0,0848**
  (superfície medida 0,082), lábio F 0,098 → **0,1015**
  (superfície 0,102).
- Globo: escala `(1.12, 0.72)` → **`(1.085, 0.685)`**;
  íris do Marley lum 0,235 → **≤0,20** (verde escuro).
- Linha da boca: escala_y 0,070 → **0,048**, recuada
  0,8 mm atrás dos lábios.
- Óculos: tubo do aro 2,5 → **1,7 mm**.
- Costeleta: centro y 1,722 → **1,713** (frente da
  orelha); mecha da Marquise z −0,051 → **−0,059**
  (escala da captura).

## Itens reais

### Sobrancelha/olho (1–5)
1. **Sobrancelha curta e castanha**: segmentos juntos
   (vão acima), ponta afina mais, cor castanha nos
   cinco — sem barra longa/preta.
2. **Fio da Marquise emerge**: avanço de 10 mm p/ a
   superfície medida, segmentos laterais avançam com a
   curvatura da testa, arco contido (sem barra dupla) e
   fio mais fino — sobrancelha de verdade, não segundo
   par de olhos.
3. **Globo contido**: branco quente menor em largura/
   altura; a íris manda no olho.
4. **Íris escura legível** nos cinco (verde/azul/castanho
   escuros, sem bolinha clara).
5. **Cílios escuros próprios** (mais escuros que a
   sobrancelha) e pálpebra inferior em tom de pele, sem
   faixa escura sob o olho.

### Gola/roupa (6–8)
6. **`gola27`**: a fronteira de mistura dentro da
   abertura fecha p/ camisa (sem crescente meio pele),
   tom compensado p/ a face virada p/ cima, anel da
   gola escuro, baixo e achatado.
7. **`roupa27`**: razão de textura fora da pele
   apertada (0,885–1,075) — camisa/calça sem mancha
   escura; bainha sem faixa-cinto.
8. **Pele sem plástico**: zona T com brilho contido,
   pele dessaturada nos cinco, sulcos do nariz/
   mandíbula e rubor da Marquise contidos.

### Barba/boca (9–11)
9. **`barba27` Amaric**: topo e lateral da mandíbula
   difusos, bochecha leve (0,58 → 0,30), força menor e
   barba mais clara — sem quadrado preto.
10. **Cavanhaque suave**: Marley/Kaick menores e mais
    leves (patch/ligação/bigode), sem mancha oval.
11. **Boca fechada sem dente**: linha fina/recuada,
    faixa de dentes só com a boca aberta e dente menos
    branco; lábio inferior junto do superior e cor da
    Marquise sem ponto rosa.

### Cabelo/óculos (12–14)
12. **Calota sem dente/faixa**: franja com amplitude
    menor, cacho some na borda, entradas contidas,
    borda sem faixa preta e franja da Marquise cobrindo
    a faixa clara da testa; cacheado do Kaick contido.
13. **Mecha da Marquise atrás da bochecha** (z acima,
    ponta mais fina) — menos protetor de orelha.
14. **Óculos de aro fino** do Kaick (tubo/cor/lente/
    haste/ponte contidos) e costeleta descendo p/ a
    frente da orelha, sem aba preta ao lado do olho.

## Limites honestos

- Sobram pontinhos pálidos acima da sobrancelha da
  Marquise no close extremo (relevo/textura do asset
  feminino na testa) e um ponto rosa sob o queixo dela;
  o fio agora emerge, mas a testa F continua a mais
  fraca do elenco.
- O crescente da gola suavizou, mas a face da clavícula
  virada p/ cima ainda lê mais clara que o peito no
  harness (luz de cima); compensar mais vira babador
  escuro, como a 2ª rodada mostrou.
- Bochecha do Amaric suavizou mas ainda lê mancha
  lateral no close (máscara em shader, sem volume de
  fio); cavanhaque do Marley idem, menor.
- A regressão do QA26 fecha 70/72 só pela régua antiga
  da Marquise (documentado acima); regressão completa
  das ondas 16–25 não rodou nesta rodada.
- Olhos seguem peças elipsoidais, mechas são elipsoides
  e a mão é a do Mint; o julgamento continua sendo o
  teste no iPhone 13.
