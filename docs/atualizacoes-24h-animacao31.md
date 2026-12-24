# Onda 31 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem (retomada). Parcial verificado:
não havia onda 31 iniciada — a 30 estava completa
(doc + QA 122/0 + capturas) e `scripts/corpo_mint.gd`
estava no md5 `81a5c9c7…` da entrega da onda 30.
Tema: limites das capturas da onda 30 — losango claro
da gola, capacete/testa alta, mancha branca na calota
do Josias, barba do Amaric em manchas, olho verde em
slit, boca em pontos e rachaduras na camisa.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`
(md5 final `8a270d30…`). QA
`docs/ferramentas/qa_24h_animacao31.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 30)

- **Gola**: losango claro facetado no peito dos cinco,
  triângulos escuros no ombro.
- **Cabelo**: calota em capacete de borda reta, testa
  alta (Marley/Kaick), franja da Marquise em tigela,
  mancha branca de brilho no topo do Josias.
- **Barba/boca**: Amaric em duas manchas no ângulo da
  mandíbula, cavanhaque do Marley em patch solto, boca
  do Josias em dois pontos, boca da Marquise apagada.
- **Olho/pele**: íris verde saturada e pequena, olho em
  slit sob pálpebra grossa, sobrancelha-barra, pele da
  Marquise/Josias ainda quente/lavada.
- **Roupa**: rachaduras pretas de normal/textura na
  camisa e costuras marcadas demais.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa31-animacao`)
por causa das ondas paralelas; md5 do arquivo real e
da cópia conferidos idênticos a cada rodada.

| QA | Resultado |
|---|---|
| `qa_24h_animacao31` v1 (harness novo, +12 asserções) | 123 pass / 11 fail medidos |
| `qa_24h_animacao31` final (v4) | **134 pass / 0 fail** |
| `qa_24h_animacao30` (regressão) | **122 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas
fechadas. No caminho: a v1 afinou sobrancelha/globo/
linha da boca além dos pisos das ondas 23/27/28
(presença) e apagou marcadores de shader das ondas
27/30 — corrigido na v2/v3 mantendo o polimento dentro
dos pisos; a captura da v3 mostrou a pintura da gola
virando bloco claro no peito, corrigida na v4 (razão
0,90 casando com a camisa texturizada) e a mancha do
Josias era especular da calota, desligado na v4.
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao30/` (antes) e
`~/workspace/cinzas-capturas-24h-animacao31/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13).

Métricas medidas (antes → depois):

- Borda frontal da calota: min_y **1,8004** (não desceu
  na medição; quem desceu foi a linha pintada da testa).
- Rugosidade da calota: 0,84/0,92 → **0,90/0,96** e
  especular desligado.
- Íris do Marley: g−r 0,020 → **0,015**.
- Pálpebra: y 0,0114 → **0,0120**, escala_y 0,13 → **0,11**.
- Sobrancelha do Marley: escala_y 0,330 → **0,315**;
  da Marquise **0,324**.
- Lábios: escala_x inferior 1,15 → **1,24**, superior
  → **1,20** (com `boca_larg`).
- Anel da gola: luminância 0,297 → **0,318** (camisa 0,353).
- Pele da Marquise: r−b 0,125 → **0,105**.

## Itens reais

### Gola/roupa (1–3)
1. **`gola31` feather + razão**: fronteira dissolvida
   em x/y e pintura a 0,90 do tom da camisa (casa com
   a camisa texturizada) — losango/bloco bem mais leves;
   compensação da clavícula 0,64 → 0,56.
2. **Anel da gola** no tom da camisa (escurece 0,10 em
   vez de 0,16).
3. **`roupa31`**: razão da textura apertada
   (0,955–1,026), normal map contido (pele 0,018,
   roupa 0,024) e costuras/bainha mais fracas — sem
   rachadura preta na camisa.

### Cabelo/testa (4–6)
4. **`testa31` linha do cabelo**: desce 10 mm no centro
   (1,794 → 1,784), curva mais nas têmporas e quebra
   com fio mais largo/difuso — testa menos alta.
5. **`cabelo31` borda**: arco frontal desce, franja
   ondula mais (Marquise 0,060) e borda recolhe mais
   (8 mm) — menos capacete/tigela.
6. **Calota fosca**: rugosidade 0,90/0,96, especular
   desligado, destaque do Josias neutro e mechas
   contidas (0,06) — mancha do Josias contida, mas
   ainda lê facetada no close (normal da calota).

### Barba/boca (7–9)
7. **`barba31` Amaric uniforme**: ângulo da mandíbula
   contido (0,85), lateral difusa mais larga, bochecha
   presente (0,84), costeleta sem mancha (0,62) e teto
   de mistura 0,74 — cheia, não duas manchas.
8. **Cavanhaque do Marley** em elipse mais larga e
   força contida (0,58) — sem patch-carimbo solto.
9. **`boca31` forma/cor**: lábios mais largos
   (1,14/1,18), linha larga e fina; lábio do Josias
   dessaturado e da Marquise presente — sem pontos.

### Olho/pele/sobrancelha (10–12)
10. **`olho31`**: branco quente mais contido, globo
    assentado, pálpebra abre e afina, cílios finos —
    sem slit.
11. **Íris dessaturada** (Marley/Marquise verde).
12. **`pele31` + sobrancelha fina**: Marquise/Josias
    dessaturados; fio do Marley/Marquise mais fino,
    sem barra (dentro dos pisos de presença).

## Limites honestos

- A calota continua elipsoide: borda ainda lê capacete
  no close e a testa do Marley/Kaick segue alta; a
  medição da borda frontal não desceu (1,8004).
- A fronteira de zona da gola ainda lê no close
  (geometria da clavícula + malha esparsa) e os
  triângulos no ombro/costas persistem.
- Barba do Amaric ainda concentra no ângulo da
  mandíbula; cavanhaque do Marley lê patch, boca do
  Josias segue discreta/em pontos e a da Marquise
  discreta. Olho continua peça sobre malha esparsa.
- Mãos-pá, flap da calça e poses (aceno/coceira) são
  de `personagem.gd`/malha e não foram tocados nesta
  onda.
- Regressão completa das ondas 16–29 não rodou nesta
  rodada (só a 30, 122/0). O julgamento continua
  sendo o teste no iPhone 13.
