# Onda 33 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Não havia onda 32 de
animação no disco — a 31 estava completa (doc + QA
134/0 + capturas) e `scripts/corpo_mint.gd` estava no
md5 `8a270d30…` da entrega dela; esta onda parte da 31.
Tema: retângulo escuro no peito, rachaduras pretas,
triângulo laranja na axila, bainha em zigzag, calota-
capacete/testa alta, mancha branca do Josias, boca da
Marquise apagada e óculos do Kaick incompleto —
limites das capturas da onda 31.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`
(md5 final `999201b9…`). QA
`docs/ferramentas/qa_24h_animacao33.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 31)

- **Peito**: retângulo escuro no centro da camisa dos
  cinco (pintura da gola sobre camisa pura, sem
  textura) e losango claro sob a gola no close.
- **Roupa/pele**: rachaduras pretas em manga, braço e
  calça; triângulo laranja na axila; bainha da camisa
  em zigzag; mancha escura na barra.
- **Cabelo**: calota em capacete de borda reta, testa
  alta, têmpora em triângulos, mancha branca em anéis
  no topo do Josias, franja da Marquise em tigela.
- **Rosto**: boca da Marquise apagada com arco
  fantasma de sobrancelha acima do fio, boca do Josias
  em dois pontos, barba do Amaric em manchas na
  bochecha, cavanhaque do Marley em patch, pontinhos
  no queixo do Kaick e aro dos óculos incompleto.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa33-animacao`)
por causa das ondas paralelas; md5 do arquivo real e
da cópia conferidos idênticos a cada rodada.

| QA | Resultado |
|---|---|
| `qa_24h_animacao33` baseline (harness novo, +10 asserções) | 138 pass / 6 fail medidos |
| `qa_24h_animacao33` final | **144 pass / 0 fail** |
| `qa_24h_animacao31` (regressão) | **134 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas
fechadas. No caminho: dois parse errors de comentário
após barra de continuação, globo/linha da boca além
dos tetos/pisos das ondas 27/28 e marcadores de
shader apagados — corrigidos mantendo o polimento
dentro dos limites; duas rodadas de captura bateram o
timeout de 280 s sob carga das ondas paralelas com as
asserções já verdes, e a captura final fechou os
23 PNG. Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao31/` (antes)
e `~/workspace/cinzas-capturas-24h-animacao33/`
(23 PNG: elenco, rosto/perfil/3-4 dos cinco, aceno,
mãos idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13).

Métricas medidas (antes → depois):

- Borda frontal da calota: min_y 1,8004 → **1,7951**.
- Anel da gola: luminância 0,318 → **0,335**
  (camisa 0,353).
- Lábio da Marquise: luminância 0,304 → **0,267**.
- Cabelo do Josias: luminância 0,379 → **0,334**.
- Lábios do Marley: escala inf **(1,281, 0,422, 0,17)**,
  sup **(1,239, 0,403, 0,16)**.
- Aro do Kaick: centro z → **0,1205** (escala_x 1,14).
- Normal map: pele 0,018 → **0,008**, roupa
  0,024 → **0,010**.

## Itens reais

### Gola/peito/roupa (1–4)

1. **`gola33` só na fronteira**: a pintura do peito
   agora só fecha pele/mistura (camisa pura não é
   repintada), feather mais largo, razão 0,96 e
   compensação da clavícula 0,72 — retângulo escuro
   sumiu no elenco, losango do close bem mais leve.
2. **Anel da gola** no tom da camisa (escurece 0,05
   em vez de 0,10).
3. **`roupa33` sem rachadura**: razão da textura
   apertada (0,965–1,018), normal map contido
   (pele 0,008, roupa 0,010), AO 0,03, especular
   contido e sujeira a 0,55 — rachaduras e mancha da
   barra bem mais leves.
4. **`manga33` + `bainha33`**: manga fecha a axila
   também na fronteira de mistura (sem triângulo
   laranja) e a bainha desce com feather/força
   contidos (sem zigzag).

### Cabelo/testa (5–7)

5. **`cabelo33` borda desce**: arco frontal desce
   (min_y 1,7951), grisalho desce junto e o avanço
   frontal recua no comprido/grisalho — testa menos
   alta, menos aba de capacete.
6. **`testa33` linha do cabelo**: desce para 1,778 e
   o gate cobre a têmpora (|x| até 0,104) — sem
   triângulos de zona na lateral.
7. **Calota suave/fosca**: vértices soldados
   (`SurfaceTool.index()`) com normal suave, cacho
   do grisalho contido (0,12), cor do grisalho
   uniforme, mechas a 0,04 e rugosidade 0,93/0,97 —
   faceta/anel bem mais leves; Marquise menos laranja.

### Barba/boca (8–10)

8. **`barba33` uniforme**: Amaric com lateral difusa
   mais larga, bochecha contida e centro presente
   (teto 0,72); cavanhaque do Marley mais largo e
   fraco; Kaick sem pontinhos; Josias rala larga e
   baixa, sem faixa na bochecha.
9. **`boca33` forma/cor**: lábios mais largos e com
   volume (z 0,16/0,17), linha larga; Marquise com
   lábio presente e linha emergindo no feminino;
   Josias/Kaick dessaturados — sem pontos.
10. **Sobrancelha da Marquise** sobe 1,5 mm sobre o
    arco fantasma, fina mas presente (escala_y 0,324).

### Olho/óculos (11–12)

11. **`olho33`**: globo no teto de presença
    (1,098/0,698), pálpebra abre e afina, cílios
    finos e branco quente contido — sem slit.
12. **`oculos33` Kaick**: aro e ponte avançam 1 mm
    (z 0,1205) — aro inteiro fora do rosto.

## Limites honestos

- A calota continua elipsoide: borda ainda lê
  capacete no close, a testa segue alta e a mancha
  em anéis do Josias apenas conteve (normal da
  calota/malha por baixo), não sumiu.
- O losango claro sob a gola ainda lê no close
  (geometria da clavícula + malha esparsa) e os
  triângulos no ombro/costas persistem.
- Boca da Marquise segue discreta, com arco fantasma
  e linha vermelha no queixo; boca do Josias segue
  em pontos discretos; barba do Amaric ainda
  concentra no ângulo da mandíbula e o cavanhaque
  do Marley lê patch. Olho continua peça sobre
  malha esparsa.
- Mãos-pá, flap da calça e poses (aceno/coceira)
  são de `personagem.gd`/malha e não foram tocados
  nesta onda.
- Regressão completa das ondas 16–30 não rodou
  nesta rodada (só a 31, 134/0). O julgamento
  continua sendo o teste no iPhone 13.
