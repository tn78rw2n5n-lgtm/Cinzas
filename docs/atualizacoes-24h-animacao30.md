# Onda 30 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: testa atravessando a
calota (ilha de pele + faixa-tiara), losango da gola,
barba em manchas, cavanhaque quadrado, olho verde de
boneco, boca em pontos e franja reta — limites das
capturas da onda 29.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao30.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 29 + malha medida)

- **Causa-raiz do cabelo**: topo da malha Mint em
  y 1,903 e topo da calota em 1,871 — a testa
  atravessava a calota, lendo ilha de pele entre o
  cabelo e a faixa preta da borda (Marley/Kaick),
  zigzag no Amaric/Josias e corte reto na Marquise.
  Frente da malha medida: z 0,117 em y 1,80 e 0,105
  em y 1,86 (testa vertical; elipsoide recua).
- **Gola**: losango claro facetado no peito e
  triângulos escuros no ombro/costas.
- **Barba/boca**: Amaric em duas manchas no ângulo da
  mandíbula, cavanhaque do Marley quadrado e solto,
  pontinhos sob a boca do Kaick, boca do Josias em
  dois pontos vermelhos, boca da Marquise apagada.
- **Olho/pele**: íris verde saturada, branco do olho
  claro demais, pálpebra em slit, sobrancelha-barra,
  pele da Marquise/Josias/Kaick ainda quente.
- **Óculos/roupa**: aro do Kaick largo e enterrado de
  um lado; rachaduras pretas de normal/textura na
  camisa e mancha de brilho na calota do Josias.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa30-animacao`)
por causa das ondas paralelas; o arquivo real estava
idêntico ao da cópia ao aplicar (md5 conferido
antes/depois: `d600cee0…` → `81a5c9c7…`).

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 110 pass / **12 fail** medidos |
| `qa_24h_animacao30` (novo, +13 asserções sobre o 29) | **122 pass / 0 fail** |
| `qa_24h_animacao29` (regressão) | **109 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas
fechadas. No caminho: 3 fails da v1 (costeleta
escala_x, marcador `roupa27` apagado, max_x da
calota) corrigidos na v2; uma rodada de captura
bateu o timeout de 300 s sob carga das ondas
paralelas com as 122 asserções já verdes, e a rodada
final fechou limpa. Capturas antes/depois no mesmo
harness: `~/workspace/cinzas-capturas-24h-animacao30-antes/`
e `~/workspace/cinzas-capturas-24h-animacao30/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13). A
captura final é da v3; a v4 (rugosidade da calota)
rodou só QA, sem recapturar.

Métricas medidas (antes → depois):

- Topo da calota: y 1,8706 → **1,8941** (malha 1,903).
- Frente alta da calota (y 1,83–1,885): z 0,1022 →
  **0,1255**; lateral max_x 0,1006 → **0,1068**;
  borda frontal min_y **1,7994**.
- Branco do olho: luminância 0,653 → **≤0,60**.
- Pálpebra: y 0,0107 → **0,0114** (escala_y do Marley
  na sobrancelha 0,352 → **0,330**).
- Lábio inferior: y −0,0012 → **−0,0004**, escala_x
  1,11 → **1,15**.
- Anel da gola: luminância 0,275 → **0,297** (camisa
  0,353).
- Aro do Kaick: escala_x 1,18 → **1,14**, centro z
  0,1185 → **0,1195**.
- Mecha da Marquise: z −0,0725 → **−0,0760**,
  escala_z 0,29 → **0,27**.
- Pele da Marquise: r−b 0,145 → **0,125**.

## Itens reais

### Cabelo (1–5)
1. **`cabelo30` calota cobre a malha**: centro no
   crânio medido (y 1,758) e raios maiores — sem
   ilha de pele atravessando o topo.
2. **`cabelo30` avanço frontal**: a calota avança no
   meio do arco (testa vertical da malha) e volta a
   zero na borda/topo — sem faixa-tiara nem aba de
   capacete; avanço lateral contido idem.
3. **`testa30` linha do cabelo curva**: acima da
   linha quem aparece é a zona cabelo da malha,
   abaixo vira pele; a linha sobe nas têmporas e
   quebra com fio — sem banda preta/clara.
4. **Linha frontal ondula** (Marquise mais, 5 ondas):
   franja sem corte reto de tigela; borda recolhe
   mais (6,5 mm) e funde na cabeça.
5. **Mecha/brilho contidos**: força de mecha menor,
   destaque do Josias quase neutro e calota mais
   fosca (rugosidade 0,92 curto/grisalho, 0,84
   demais) — sem mancha clara de brilho.

### Gola/roupa (6–8)
6. **`gola30` feather + compensação**: fronteira da
   pintura dissolvida em x/y e face virada p/ cima
   compensada a 0,64 — losango bem mais leve.
7. **Anel da gola** no tom da camisa (escurece 0,16
   em vez de 0,22).
8. **`roupa30`**: razão da textura da roupa apertada
   (0,938–1,038), normal map contido (pele 0,022,
   roupa 0,033) e costuras mais fracas — sem
   rachadura/faceta preta na camisa.

### Barba/boca (9–12)
9. **`barba30` Amaric uniforme**: lateral funde mais
   longe, bochecha presente (0,72), costeleta sem
   virar mancha (0,72), topo difuso mais largo e
   teto de mistura 0,80 — cheia, não duas manchas.
10. **Cavanhaque redondo**: patch do Marley em
    elipse larga/redonda com ligação larga e força
    contida; Kaick menor e sem pontinhos laterais;
    Josias com topo mais baixo.
11. **`boca30` forma**: lábio inferior assentado e
    largo, superior/linha contidos — sem pontos sob
    a boca; boca feminina emerge 0,8 mm.
12. **`boca30` cor**: lábio do Josias dessaturado
    (sem pontos vermelhos) e da Marquise presente.

### Olho/pele/óculos (13–16)
13. **`olho30`**: branco quente contido, globo
    assentado, pupila menor, pálpebra abre e afina,
    cílios finos na linha — sem slit nem bolinha.
14. **Íris dessaturada** (Marley/Marquise verde,
    Josias azul) e sobrancelha do Marley/Kaick fina,
    sem barra.
15. **`pele30`**: Marquise/Josias/Kaick dessaturados,
    sem quente saturado.
16. **Óculos do Kaick** contidos (escala_x 1,14),
    avançam 1 mm e haste/ponte acompanham — aro fora
    do rosto dos dois lados; mecha da Marquise mais
    atrás/fina e costeleta assentada sem palito claro.

## Limites honestos

- A faixa-tiara sumiu nos cinco e a linha do cabelo
  lê contínua, mas a calota continua elipsoide:
  testa ainda alta no Marley/Kaick, franja da
  Marquise em tigela mais suave e mancha de brilho
  do Josias só conferida por QA na v4, sem captura.
- O losango da gola ficou mais leve, mas a fronteira
  de zona ainda lê no close (é a geometria da
  clavícula + mistura de zona da malha esparsa);
  triângulos no ombro/costas persistem.
- Barba do Amaric ainda concentra no ângulo da
  mandíbula; cavanhaque do Marley lê patch, boca do
  Josias segue em pontos e a da Marquise discreta.
  Olho continua peça sobre malha esparsa.
- Mãos-pá, flap da calça e poses (aceno/coceira) são
  de `personagem.gd`/malha e não foram tocados nesta
  onda.
- Regressão completa das ondas 16–28 não rodou nesta
  rodada (só a 29, 109/0). O julgamento continua
  sendo o teste no iPhone 13.
