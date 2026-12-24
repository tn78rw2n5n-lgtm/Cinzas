# Onda 26 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: olho em bola branca,
sobrancelha em barra preta flutuante, halo claro da gola,
ponto preto na testa do Amaric, zigzag da linha do cabelo,
bochecha quadrada do Amaric, lábios em pontinhos, óculos
redondos dominando o Kaick e pele laranja — limites das
capturas da onda 25.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao26.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 25)

- **Olho**: globo exposto inteiro (escala_y 0,85, branco
  0,80) com íris/pupila centradas lia bola de gude
  (Josias/Kaick/Marquise); cílios a 8,2 mm flutuavam
  sobre o branco e a pálpebra inferior não cobria a base.
- **Sobrancelha**: barra preta grossa a ~18 mm do olho,
  cor quase preta nos quatro de cabelo escuro; Marquise
  em pontinhos no close (fio F enterrado, frente em
  0,0748 de 0,075 — sem espaço para avançar).
- **Gola**: halo/chevron claro em volta do pescoço nos
  cinco — a elipse repintava a zona camisa com razão de
  textura clampada e a fronteira de mistura (triângulos
  meio pele) não fechava.
- **Testa**: ponto preto isolado na linha do cabelo do
  Amaric (borda da calota recolhendo 9 mm virava ilha de
  vértices fora da cabeça) e zigzag nas têmporas (gate da
  `testa25` parava em |x| 0,075 e ignorava zona barba).
- **Barba/boca**: quadrados laterais do Amaric ainda
  fortes, cavanhaque do Marley em mancha oval, lábios
  emergindo só nos cantos (pontinhos rosas no Amaric/
  Kaick, risco vermelho no queixo da Marquise).
- **Óculos/cabelo/pele**: aro redondo de 19 mm dominando
  o rosto do Kaick, franja em dentes, borda da calota em
  faixa preta, mecha da Marquise como protetor de orelha
  e pele laranja saturada no elenco.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa26-animacao`)
por causa das ondas paralelas na mesma máquina; o arquivo
real estava idêntico ao da cópia ao aplicar (md5 conferido).

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 62 pass / **10 fail** (as 10 asserções novas) |
| `qa_24h_animacao26` (novo, +10 asserções sobre o 25) | **72 pass / 0 fail** |
| `qa_24h_animacao25` (regressão) | **62/62** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
Dois parse errors por comentário no meio da expressão
(mesma classe dos bugs da onda 25) foram pegos e corrigidos
antes de fechar; `--check-only` limpo no arquivo aplicado.
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao25/` (antes) e
`~/workspace/cinzas-capturas-24h-animacao26/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira; harness,
não substitui o teste no iPhone 13). Três rodadas de
captura: a 1ª mostrou chevron da gola persistindo
(fronteira de mistura) e faixa pelada no Josias ao baixar
a calota grisalha (revertido); a 2ª, calota do Josias em
ilhas (revertido) e ponto do Amaric sobrevivendo ao gate
de testa — era a borda da calota, não a zona; a 3ª fechou
QA26+QA25 com o ponto sumido.

Métricas medidas (antes → depois):

- Globo: escala `(1.03, 0.85)` → **`(1.12, 0.72)`**
  (amêndoa), branco 0,80 → **0,72** quente.
- Cílios: y 8,2 → **6,9 mm**; pálpebra inferior
  −7,2 → **−6,0 mm**; pupila r 2,6 → **2,3 mm**;
  brilho r 1,1 → **0,9 mm**, emissão 0,9 → **0,55**.
- Sobrancelha M: y do nó 0,2139 → **0,2119** (~16 mm do
  centro do olho); luminância do fio do Marley
  0,085 → **0,127** (castanha, não barra).
- Anel da gola: raio externo 0,0624 → **0,0585**,
  interno 0,0462 → **0,0440** (tubo fino).
- Óculos: raio externo 19,0 → **18,0 mm**, escala
  `(1.14, 0.88)` → **`(1.18, 0.82)`** (oval).
- Frentes preservadas: íris M 0,1072 / F 0,0922, fio
  M 0,1176 / F 0,0748, lábio M 0,1183 — dentro das
  réguas da onda 25 (regressão 62/62).

## Itens reais

### Olho/sobrancelha (1–5)
1. **Globo amêndoa**: mais largo e baixo, branco quente
   contido — a pálpebra/cílios cortam o topo e o olho
   deixa de ler bola branca com ponto no meio.
2. **Cílios na linha da pálpebra** (6,9 mm) e pálpebra
   larga sobre o globo (escala_x 1,05 → 1,18).
3. **Base do olho coberta**: pálpebra inferior sobe e
   ganha volume; pupila/brilho proporcionais.
4. **Sobrancelha colada e castanha**: desce 2 mm (M) /
   1,5 mm (F), cor castanha nos cinco, taper de ponta e
   cabeça mais forte, feminino mais fino — sem barra
   preta flutuante.
5. **Íris dessaturada** (Marquise/Josias): verde/azul
   contidos, sem olho de boneca.

### Gola/testa (6–9)
6. **`gola26`**: a elipse não repinta mais a zona camisa
   pronta (era o halo claro); só pele e fronteira de
   mistura fecham, com força pela mistura e tom igual ao
   da camisa. Abertura justa (x 42 → 37 mm, centro sobe).
7. **Anel da gola fino** (raios acima), sem halo no peito.
8. **`testa26`**: gate mais largo (|x| até 0,088) e
   cobrindo também zona barba vazada na testa — zigzag
   das têmporas contido.
9. **Calota sem ilha/faixa**: borda recolhe 9 → 5,5 mm
   no curto/grisalho (ponto preto do Amaric sumiu na
   captura), franja sem dentes (amplitudes menores) e
   borda sem faixa preta (escurecimento menor).

### Barba/boca/cor (10–14)
10. **`barba26` Amaric**: bochecha difusa (feather largo,
    força 0,84 → 0,58), topo da mandíbula difuso e
    lateral sem quadrado.
11. **Cavanhaque suave**: Marley menor e mais leve
    (0,62 → 0,52), Kaick idem — mancha oval contida.
12. **Lábios emergem no centro**: avanço conforme a
    finura + volume em z, mais estreitos e cor
    dessaturada (Amaric/Kaick/Marquise) — sem pontinhos
    rosas nem risco vermelho.
13. **Pele dessaturada** nos cinco e cabelo/sobrancelha
    castanhos (menos laranja/preto puro no elenco).
14. **Roupa sem risco**: bolso/costura lateral e normal
    map contidos; costeleta mais perto da cor do cabelo
    (sem quadrado preto na orelha).

### Óculos/mecha (15–16)
15. **Óculos ovais proporcionais** do Kaick (raio/escala
    acima, lente acompanhando).
16. **Mecha da Marquise recua** atrás da bochecha
    (z −38 → −48 mm) — menos protetor de orelha.

## Limites honestos

- A sobrancelha da Marquise ainda lê pontinhos no close
  extremo: a frente do fio está em 0,0748 de 0,075 da
  régua — avançar quebra a superfície medida. Cor e
  finura ajudaram na distância do elenco, não no close.
- Sobram triângulos claros na abertura da gola e
  resíduo de fronteira de zona na linha do cabelo
  (Josias com remendos laterais da calota); o shader
  pinta por cima, não move vértice.
- Bochecha do Amaric suavizou mas ainda lê mancha
  lateral no close (máscara em shader, sem volume de
  fio); cavanhaque do Marley idem, menor.
- Lábios de quem tem barba ainda emergem mais nos
  cantos; olhos seguem peças elipsoidais e a mão é a
  do Mint.
- Regressão completa das ondas 16–24 não rodou nesta
  rodada (só a 25, 62/62); fica para máquina livre.
