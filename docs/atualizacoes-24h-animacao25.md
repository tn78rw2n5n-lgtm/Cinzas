# Onda 25 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: dois bugs de comentário
comendo código (pálpebra com escala zero desde a onda 24 e
"peito" do Josias comentado), cílios lendo segunda
sobrancelha, olhar arregalado, sobrancelha em pontinhos,
gola fantasma no peito, testa em zigzag de zona, cavanhaque
em carimbo, bochecha quadrada do Amaric e ponta em bola da
mecha da Marquise — limites das capturas da onda 24.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao25.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 24)

- **Bug 1 (pálpebra)**: na onda 24 o `Vector3(1.05, 0.14,
  0.128)` da escala ficou depois do `#` na mesma linha —
  a pálpebra nascia com escala `(0, 0, inclinação)`, ou
  seja, invisível, e o piscar animava uma peça de tamanho
  zero. O QA24 aprovava porque só exigia teto de escala
  (`scale.y <= 0.15`); escala zero passava.
- **Bug 2 (Josias)**: `"peito": 0.92` ficou dentro do
  comentário da linha da sobrancelha — o Josias vinha com
  peito padrão 1.0, não o estreito da identidade.
- **Olho**: cílios a 9,8 mm acima do centro liam segunda
  sobrancelha; íris de 12,8 mm deslocada para cima +
  branco estourado = olhar arregalado (Josias/Marquise).
- **Sobrancelha**: segmentos espaçados 19 mm liam
  pontinhos na Marquise e faixa longe do olho no masculino.
- **Gola**: a elipse da `gola21` pintava também sobre a
  zona camisa (segunda gola fantasma) e o anel da gola,
  escurecido 38% e baixo, desenhava arco no peito.
- **Testa**: triângulos de zona cabelo vazavam abaixo da
  calota em zigzag marrom/preto/cinza nos cinco.
- **Barba**: cavanhaque do Marley em carimbo retangular,
  bochecha do Amaric em quadrados laterais, lábios só
  emergindo nos cantos (risquinhos vermelhos no Josias).
- **Marquise**: ponta da mecha lateral em bola no ombro;
  pele do elenco laranja saturada; riscos pretos de
  normal map/bolso/costura fortes demais na roupa.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa25-animacao`)
por causa das ondas paralelas na mesma máquina.

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 52 pass / **9 fail** (as 10 asserções novas, menos a da sombra da calota somada depois) |
| `qa_24h_animacao25` (novo, +10 asserções sobre o 24) | **62 pass / 0 fail** |
| `qa_24h_animacao24` (regressão) | **52/52** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
Um parse error por comentário depois de `\` (mesma classe
dos bugs corrigidos) foi pego no `--check-only` e corrigido
antes de capturar; uma auditoria de comentários com código
dentro (`; cabelo = ...` depois do `#`) pegou cinco
atribuições que o próprio patch tinha comentado sem querer.
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao25-antes/` e
`~/workspace/cinzas-capturas-24h-animacao25/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira; harness,
não substitui o teste no iPhone 13). Quatro rodadas de
captura: a 1ª mostrou sobrancelha da Marquise enterrada ao
descer (feminino não desce), gola clara pior (mistura de
zona não coberta) e lábios em risquinhos; a 2ª, faixa de
pele atravessando a calota (testa pintada acima da borda)
e lábios rosados demais; a 3ª fechou QA25+QA24 e a 4ª
conteve gola estourada, franja dentada e canto de lábio.

Métricas medidas (antes → depois):

- Pálpebra: escala `(0, 0, 0,0675)` → **`(1.05, 0.14,
  0.128)`**; frente 0,1062 → **0,1070** (superfície 0,104).
- Peito do Josias (frente, z > 0,06): max_x **0,1505**
  com `peito 0.92` aplicado (antes o parâmetro nem existia).
- Sobrancelha M: y do nó 0,2169 → **0,2139** (~18 mm do
  centro do olho); vão entre segmentos 19 → **17 mm**,
  escala_x 1,52 → **1,62**.
- Íris: raio 6,4 → **6,25 mm** (Josias **5,9 mm**),
  centro +0,8 → **+0,3 mm**.
- Calota: max_x 0,1009 → **0,1028** (borda recolhe
  7 → 4 mm; curto/grisalho 9 mm contra a aba lateral).
- Anel da gola: y 1,498 → **1,528**, raio externo
  0,0664 → **0,0624**, escurecimento 38% → **18%**.

## Itens reais

### Bugs de comentário (1–2)
1. **Pálpebra de verdade**: escala restaurada e peça a
   9,8 mm — o piscar/expressão de `personagem.gd` volta a
   mover uma peça visível. QA novo exige escala mínima,
   não só teto (foi o teto que escondeu o bug).
2. **`peito` do Josias restaurado** (0,92): tronco
   estreito da identidade aplicado na malha.

### Olho/sobrancelha (3–6)
3. **Cílios na borda da pálpebra** (9,8 → 8,2 mm, mais
   finos/curtos) e pálpebra inferior discreta — sem
   segunda sobrancelha sobre o olho.
4. **Olho sem arregalar**: globo com fenda natural
   (escala_y 0,92 → 0,85), branco contido, íris/pupila
   menores e centradas, brilho menor.
5. **Sobrancelha contínua e perto**: masculino desce
   3 mm, segmentos sobrepostos (vão/escala acima), ponta
   com presença (taper 0,45 → 0,38); feminino não desce
   (enterrava na superfície) e ganha volume sem avançar
   a frente (escala_y 0,28 → 0,30, escala_z 0,39 → 0,44
   recuando o fio 0,5 mm).
6. **Boca lê sem barra**: linha mais fina/curta, lábios
   avançam conforme a finura (centro enterrado deixava só
   os cantos), cantos contidos (escala_x menor) e cor de
   lábio dessaturada em quem tem barba.

### Gola/testa (7–10)
7. **`gola25`**: a elipse fecha só pele e mistura de zona
   (força pela mistura), pintando com a razão de textura
   da camisa — sem segunda gola fantasma nem mancha clara
   flat no peito. V e gola quadrada mais rasos/suaves.
8. **Anel da gola no pescoço** (y/raio/cor acima, sem
   sombra) e colar do Marley acompanhando.
9. **`testa25`**: zona cabelo (e mistura dela) na testa
   central abaixo da borda da calota vira pele com razão
   de textura — sem zigzag marrom/preto/cinza; acima da
   borda quem manda é a calota.
10. **Calota sem faixa**: sem projeção de sombra, borda
    recolhendo menos (curto/grisalho mais, contra a aba
    lateral), franja sem dentes e franja da Marquise
    cobrindo a zona.

### Barba/cor/roupa (11–16)
11. **`barba25` Marley**: patch menor, borda larga e
    quebrada por fio, força menor (patch/ligação/bigode/
    `barba_forca`) — cavanhaque, não carimbo.
12. **Amaric sem quadrados**: bochecha frontal com feather
    largo, lateral da mandíbula difusa, força 0,88 → 0,80.
13. **Kaick/Josias suaves**: cavanhaque/ligação/bigode com
    menos força; topo da barba rala difuso.
14. **Mecha da Marquise afina**: ponta lateral e cabelo
    longo com taper real — sem bola no ombro.
15. **Pele dessaturada** nos cinco (menos laranja no
    harness e na luz de casa) e lábio da Marquise/Josias
    com presença.
16. **Roupa sem risco preto**: normal map da roupa
    0,15 → 0,09, bolso/costura/barra da calça e
    bainha/costura da camisa contidos; costeleta mais
    perto da cor do cabelo (sem ponto preto na orelha).

## Limites honestos

- A sobrancelha da Marquise ainda lê pontinhos no close
  extremo (fio F sobre superfície recuada; avançar quebra
  a régua de frente — frente em 0,0749 de 0,075). O volume
  maior ajudou na distância do elenco, não no close.
- O cavanhaque do Marley suavizou, mas ainda lê mancha
  oval no close (máscara em shader, sem volume de fio).
- Sobram triângulos claros pequenos na borda da abertura
  da gola e resíduo da fronteira de zona na linha do
  cabelo em alguns ângulos (o shader pinta por cima, não
  move vértice); a borda da calota do Kaick ainda ondula.
- Lábios de quem tem barba ainda emergem mais nos cantos
  que no centro no close extremo; mechas laterais seguem
  peças elipsoidais e a mão continua a do Mint.
- Regressão completa das ondas 16–23 não rodou nesta
  rodada (só a 24, 52/52); fica para máquina livre.
