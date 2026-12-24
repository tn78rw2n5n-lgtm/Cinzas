# Onda 34 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Parte da onda 33 (doc
`docs/atualizacoes-24h-animacao33.md`) e ataca os limites
que ela deixou: calota-capacete no close, mancha em anéis
do Josias, losango sob a gola, triângulos no ombro, boca
da Marquise/Josias discreta/em pontos, mãos-pá, flap da
calça e poses/idle em `personagem.gd`.
Arquivos de jogo mexidos: `scripts/corpo_mint.gd`
(md5 final `20881837…`, era `999201b9…`) e
`scripts/personagem.gd` (md5 final `be9537f8…`, era
`181f50e0…`). QA `docs/ferramentas/qa_24h_animacao34.gd/.tscn`
(harness da 33 + 14 asserções novas). Roteiro/falas
intactos; `mundo.gd`/sistemas não tocados. Nada publicado.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa34-animacao`);
md5 do arquivo real e da cópia conferidos idênticos.

| QA | Resultado |
|---|---|
| `qa_24h_animacao33` baseline (antes de mexer) | 144 pass / 0 fail |
| `qa_24h_animacao34` baseline (harness novo, +14) | 148 pass / 10 fail medidos |
| `qa_24h_animacao34` final | **158 pass / 0 fail** |
| `qa_24h_animacao33` regressão (arquivo final) | **144 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
No caminho: comentário engolindo o resto da linha nos
lábios (corrigido), marcadores `roupa27/roupa30` apagados
num comentário (restaurados) e lábio da Marquise 1,1 mm
além do teto da superfície (recuado p/ dentro do teto).
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao33/` (antes) e
`~/workspace/cinzas-capturas-24h-animacao34/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira; harness,
não substitui o teste no iPhone 13).

Métricas medidas (antes → depois):

- Têmpora coberta pela calota: min_y 1,7870 → **1,7784**.
- Fio na calota (desvio de luminância por vértice):
  0,0000 → **0,0069**.
- Franja da Marquise (centro − lado): 0,0052 → **0,0171**
  (repartido; centro 1,7608, lado 1,7437).
- Lábios do Marley: escala_x sup 1,24 → **1,34**,
  inf 1,28 → **1,39**, linha 1,26 → **1,37**;
  frente do lábio 0,1195 (superfície 0,116, teto +0,004).
- Lábio da Marquise: luminância 0,267 → **0,230**;
  frente 0,1039 (superfície 0,100). Josias: 0,273 →
  **0,248**.
- Sobrancelha do Marley: escala_y 0,315 → **0,323**
  (teto 0,33). Íris: escala_x 1,06 → **1,10**.
- Costeleta do Josias: escala_y 1,10 → **0,93**,
  x 0,0917 → **0,0844**.
- Flap (slots de dedo/pulso abaixo da cintura perto do
  tronco): 13 → **0**.
- Mão (max |x| na faixa da mão): 0,4485 → **0,4421**.
- Idle (x do pulso direito parado): 0,3223 → **0,2969**.
- Normal map: pele 0,008 → **0,005**, roupa
  0,010 → **0,007**; razão de textura da roupa
  0,965–1,018 → **0,978–1,012**.

## Itens reais (16)

### Gola/ombro/roupa (1–5)

1. **`gola34` losango fecha**: a fronteira de mistura
   agora fecha inteira (mistura ×9, força 0,97; fronteira
   da abertura ×4 até 0,92) e a pintura casa com a camisa
   texturizada (razão 0,94, compensação da clavícula
   0,70) — o losango claro virou sombra suave da gola,
   sem retângulo escuro (a primeira tentativa a 0,90/0,66
   escureceu demais e foi recuada conferindo a captura).
2. **`ombro34` triângulo do ombro**: zona cabelo/pele/
   mistura fora da cabeça (|x| > 0,092, z > −0,02,
   y 1,42–1,60) pinta camisa — triângulos pretos junto
   ao pescoço bem menores; costas fora do gate p/ o
   cabelo comprido não virar blusa, e zona cabelo não
   pinta em gola quadrada (Marquise).
3. **`roupa34` sem rachadura**: razão de textura
   apertada (pele 0,992–1,012, roupa 0,978–1,012),
   normal map contido (0,005/0,007) e sujeira a 0,45 —
   linhas pretas de costura em braço/camisa/calça bem
   mais leves nas capturas de mãos/elenco.
4. **`bainha34`**: feather mais largo e força 0,44 —
   barra da camisa sem faixa escura nem zigzag.
5. **`manga34` axila**: fecha mais baixo (y desde 1,22,
   |x| desde 0,138) — triângulo laranja da axila some
   no idle/aceno.

### Cabelo (6–9)

6. **`cabelo34`/`testa34` têmpora coberta**: borda
   lateral-frontal da calota desce (min_y da têmpora
   1,7784), entrada contida e gate da testa mais largo
   (|x| até 0,112) — triângulo pálido da têmpora some.
7. **Fio na calota**: listra direcional torcida por
   vértice (desvio de luminância 0,0069) e borda que
   recolhe mais p/ a cabeça (0,0105) — massa lisa de
   capacete quebra; a primeira frequência lia veludo
   cotelê regular e foi trocada por uma irregular.
8. **Grisalho sem anel**: cacho do grisalho zerado
   (era 0,12 na 33) e fio cinza por vértice mais forte —
   anéis ovais do Josias bem mais fracos, lê fio grisalho.
9. **Marquise sem tigela**: repartido no centro (franja
   sobe 17 mm no meio em relação aos lados), mecha
   lateral folha mais presente (escala_x 0,57) junto à
   bochecha e pontas menos clareadas.

### Rosto (10–13)

10. **`boca34` ponta a ponta**: lábios/linha mais largos
    (escala_x 1,28/1,32/1,30 × largura da boca), lábio
    avança 1,5 mm no masculino e 0,6 mm no feminino
    (dentro dos tetos de superfície do QA), cor mais
    presente na Marquise/Josias/Kaick e cavidade
    dessaturada — boca do Josias vira linha contínua,
    pontinhos do Kaick/Amaric fundem na boca.
11. **`barba34` sem mancha**: cavanhaque do Marley mais
    largo/redondo, borda quebrada por fio e força 0,46
    (sem carimbo quadrado); Amaric com bochecha/mandíbula
    difusas (0,68/0,80, sem mancha no ângulo); Josias
    rala mais larga, topo mais baixo e difuso.
12. **Sobrancelha/olho presentes**: fio do Marley
    escala_y 0,323 (sem barra) e íris mais larga
    (1,10 × 1,08) — olho menos ponto, sem arregalar.
13. **Costeleta do Josias assentada**: mais curta
    (0,95) e 8% p/ dentro — palitos pretos ao lado das
    orelhas sumiram.

### Mãos/flap/idle (14–16)

14. **`flap34` calça não segue a mão**: a regra da onda
    20 só cobria zona calça/calçado; agora qualquer
    vértice abaixo da cintura perto do tronco perde peso
    de dedo **e** de pulso p/ a perna (13 slots → 0) —
    folha na coxa ao levantar o braço some no aceno.
15. **`mao34` sem pá**: dedo encurta mais no eixo
    (0,84 M / 0,76 F), largura e palma contidas
    (0,94/0,93 M), com os mesmos fatores nas juntas dos
    dedos e nas unhas p/ nada flutuar — max |x| da mão
    0,4421 e mão lê menor no idle.
16. **`_camada_24h34` idle vivo** (`personagem.gd`):
    parado em pé, sem animação/gesto/arma, o braço
    recolhe ~2,6° p/ junto do corpo (pulso x 0,322 →
    0,297), cotovelo dobra assimétrico e lento, pulso
    solta, peso transfere e a cabeça acompanha um fio —
    elenco parado não lê mais pose em A simétrica.

## Limites honestos

- A calota continua elipsoide: no close a borda ainda
  lê capacete, a testa segue alta e o fio por vértice
  é listra, não cabelo de verdade. O anel do Josias
  conteve de novo, não sumiu de vez.
- O losango sob a gola virou sombra suave mas ainda lê
  no close (geometria da clavícula + malha esparsa), e
  restam triângulos pequenos junto ao pescoço/ombro.
  O peito da Marquise ainda facetado em verde.
- Boca da Marquise segue discreta no close e o risquinho
  vermelho sob o queixo dela persiste (não é a linha da
  boca; origem não isolada nesta onda). Arco fantasma de
  sobrancelha dela continua. Boca do Kaick lê pequena e
  baixa; cavanhaque do Marley ainda lê patch suave.
- Mãos ainda grandes/espalmadas no close (palma da malha
  é larga; encurtar mais deformaria os dedos) e restam
  rachadurinhas de textura no antebraço.
- Regressão completa das ondas 16–32 não rodou (só a 33,
  144/0, cujas asserções também estão dentro da 34).
  O julgamento continua sendo o teste no iPhone 13.
