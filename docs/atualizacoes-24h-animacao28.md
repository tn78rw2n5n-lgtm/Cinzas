# Onda 28 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: losango escuro da gola
no peito, barba do Amaric só em manchas laterais (queixo/
bigode pelados), boca em traço rosa pálido/apagada, olho-
ponto fechado pela pálpebra, borda ondulada/faixa preta
da calota, pele lavada e camisa manchada — limites das
capturas da onda 27.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao28.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 27)

- **Gola**: losango/diamante escuro facetado sob o anel
  nos cinco — a faixa `gola21` pintava o peito até
  y 1,38 com compensação fixa de 0,86, e o anel lia
  crescente preto-azul (escurecido 0,44).
- **Barba**: Amaric com duas manchas laterais na
  mandíbula e queixo/bigode frontais pelados; cavanhaque
  do Marley/Kaick fraco demais contra a pele lavada.
- **Boca**: traço rosa pálido solto abaixo da boca
  (Amaric/Kaick), boca da Marquise apagada, linha fina
  demais em repouso (escala_y 0,048).
- **Olho**: íris/pupila lendo ponto dentro de slit —
  pálpebra baixa (y 0,0098), globo achatado (0,685).
- **Cabelo**: borda da calota ondulada/babado (Kaick),
  faixa preta na linha do cabelo (Amaric), testa enorme
  sob capacete alto, mecha da Marquise como protetor de
  orelha, cabelo preto chapado.
- **Pele/roupa**: pele lavada/pálida e brilhando na
  testa, camisa com manchas (razão 0,885–1,075, axila/
  dobra/bainha fortes), aro do Kaick enterrado na
  bochecha de um lado.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa28-animacao`)
por causa das ondas paralelas na mesma máquina; o
arquivo real estava idêntico ao da cópia ao aplicar
(md5 conferido antes/depois, diff zero).

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 10 fails medidos nas asserções novas (+2 réguas apertadas depois: lábio/aro) |
| `qa_24h_animacao28` (novo, +12 asserções sobre o 27) | **95 pass / 0 fail** |
| `qa_24h_animacao27` (regressão) | **83 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
Um parse error por `//` em código GDScript (comentário
do patch) foi pego na rodada 3 e corrigido antes de
capturar. Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao28-antes/` e
`~/workspace/cinzas-capturas-24h-animacao28/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira; harness,
não substitui o teste no iPhone 13). Três rodadas de
captura: a 1ª mostrou losango ainda escuro e traço rosa;
a 2ª, losango claro facetado e dois pontinhos de lábio;
a 3ª fechou QA28 com losango bem mais leve e pontas do
lábio contidas.

Métricas medidas (antes → depois):

- Anel da gola: luminância 0,198 → **0,247** (camisa
  0,353; escurecimento 0,44 → 0,30).
- Linha da boca: escala_y 0,048 → **0,060**.
- Globo escala_y 0,685 → **0,700**, íris escala_x
  1,00 → **1,06**, pálpebra y 0,0098 → **0,0104**.
- Fio da sobrancelha do Marley: escala_y 0,420 →
  **0,390**.
- Pele do Marley: luminância 0,441 → **0,421**; cabelo
  0,152 → **0,167**; lábio 0,316 contra pele 0,421.
- Boca da Marquise: luminância 0,392 → **0,323**;
  mecha x 0,0937 → **0,0972**, z −0,0592 → **−0,0637**.
- Aro do Kaick: centro z ~0,1125 → **≥0,1135**
  (asserção; +3 mm de avanço total na onda).

## Itens reais

### Gola/roupa (1–4)
1. **`gola28` faixa**: a pintura da abertura só fecha a
   faixa junto ao pescoço (y ≥ 1,492), não o peito
   inteiro — sem losango escuro sob a gola.
2. **`gola28` cima**: compensação só na face virada
   p/ cima (normal de mundo), frontal no tom da camisa;
   razão da pintura apertada e mistura da zona camisa
   contida (0,55).
3. **Anel da gola** no tom da sombra sem crescente
   preto-azul (escurecimento acima).
4. **`roupa28`**: razão de textura apertada
   (0,915–1,055), axila/dobra do cotovelo/bainha
   contidas — camisa sem mancha nem faixa-cinto.

### Barba/boca (5–8)
5. **`barba28` Amaric**: cobertura frontal própria de
   queixo/bigode, bochecha recua (0,30 → 0,22) e lateral
   difusa — barba cheia, não duas manchas.
6. **Cavanhaque presente**: Marley/Kaick com patch/
   ligação/bigode mais fortes e `barba_forca` maior nos
   três barbados.
7. **`boca28` cor**: lábio escuro/saturado nos cinco,
   lendo contra a pele; boca da Marquise presente.
8. **`boca28` forma**: lábios assentados/recuados,
   pontas estreitas sem pontinho rosa, linha presente
   em repouso sem dente.

### Olho/sobrancelha (9–11)
9. **`olho28`**: globo/íris presentes, pupila menor,
   pálpebra abre o olho — menos ponto em slit.
10. **Sobrancelha fina e castanha**: fio mais fino no
    Marley/Kaick e cor castanha nos três, sem barra
    (Amaric/Josias mantêm presença da régua antiga).
11. **Óculos do Kaick** avançam p/ fora do rosto, ponte
    presente e aro mais claro.

### Cabelo/pele (12–16)
12. **`cabelo28` borda**: cacho some antes da borda,
    franja sem dente, borda assentada e clareada — sem
    babado nem faixa preta.
13. **Linha frontal desce** ~4 mm (Marquise mais):
    testa menos enorme sob a calota.
14. **Cabelo castanho legível** (Marley/Amaric/
    Marquise/Kaick) e mecha do Marley presente — sem
    capacete preto chapado.
15. **Mecha da Marquise** mais fora e atrás da
    bochecha; costeleta mais fina/clara, sem aba preta.
16. **`pele28`**: pele aprofundada nos cinco, brilho
    da testa/zona T contido e veia da mão discreta —
    sem lavado de plástico.

## Limites honestos

- Sobrou um losango claro facetado sob a gola no close
  (triângulos de mistura pintados com normal/textura de
  pele); bem mais leve que o diamante escuro, mas a
  fronteira de zona ainda lê no harness.
- A faixa preta na linha do cabelo do Amaric e os
  triângulos claros dentro da calota dele continuam —
  é a fronteira de zona da malha sob a borda, não a
  cor da borda.
- Pontinhos rosa ainda aparecem sob a boca do Amaric/
  Kaick no close extremo e o ponto rosa sob o queixo da
  Marquise persiste; lábio é elipsoide sobre malha
  esparsa.
- Franja da Marquise segue reta/capacete e as mechas
  laterais ainda emolduram o rosto; olho continua
  pequeno no close (íris/pupila elipsoidais).
- Regressão completa das ondas 16–26 não rodou nesta
  rodada (só a 27, 83/0). O julgamento continua sendo
  o teste no iPhone 13.
