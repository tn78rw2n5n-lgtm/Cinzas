# Onda 22 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: forma da barba (bigode
do Kaick lia barra retangular desconectada do cavanhaque),
sobrancelha da Marquise invisível, mecha lateral com aba
de pele/ponta em salsicha, costeleta como risco preto,
estrela de pele na gola/ombro, bainha lendo cinto, olho
pálido e canto poligonal da calota — os limites honestos
registrados na onda 21. Arquivo de jogo mexido:
`scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao22.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 21)

- **Kaick**: bigode retangular sobre a boca, dois blocos
  soltos nas laterais e cavanhaque separado no queixo —
  a máscara era retângulos com canto vivo (rosto_kaick21).
- **Marquise**: sobrancelha não lia (fio fino/claro e
  segmento interno enterrado: a superfície F varia
  0,070–0,086 e o slope do fio só compensava 4,4 mm);
  aba de pele clara dos lados do rosto e ponta da mecha
  lateral pendurada no pescoço (rosto/perfil_marquise21).
- **Costeleta** lia risco preto vertical ao lado do rosto
  na frente (Marley/Kaick), mesmo na superfície lateral.
- **Gola**: triângulos claros no topo do ombro/clavícula
  e anel da gola claro/largo lendo faixa no peito.
- **Bainha**: faixa escura de 95 mm a 0,82 da camisa lia
  cinto no elenco.
- **Olho**: íris de 5,9 mm de raio pálida em luz forte e
  pálpebra cobrindo demais o topo.

## QA (Godot 4.3 headless, `--fixed-fps 60`)

| QA | Resultado |
|---|---|
| `qa_24h_animacao22` (novo, +9 asserções sobre o 21) | **36 pass / 0 fail** |
| `qa_24h_animacao21` | 27/27 |
| `qa_24h_animacao20` | 23/23 (após corrigir a pálpebra: a primeira versão cobria 0 mm da íris maior e falhava 2 asserções) |
| `qa_24h_animacao19` | 31/31 |
| `qa_24h_animacao18` | 39/39 |
| `qa_24h_animacao17` | 55/55 |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR` nos QA acima (um erro de parse por
comentário antes de continuação de linha foi pego e
corrigido antes de fechar). Capturas antes/depois no
mesmo harness: `~/workspace/cinzas-capturas-24h-animacao22-antes/`
e `~/workspace/cinzas-capturas-24h-animacao22/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno de corpo
inteiro, mãos idle/celular/fotografia/xícara/palmas,
gesto de coceira; harness, não substitui o teste no
iPhone 13). A primeira captura "depois" mostrou a ponta
da mecha da Marquise como oval marrom no ombro —
corrigida (ponta afina/sobe/volta para trás e mecha em
4 peças) e recapturada antes de fechar; o patch do
Marley também encolheu (lia sombra sob o queixo).

Métricas medidas (antes → depois):

- Íris: raio 0,0059 → **0,0064**, frente M 0,1070 →
  **0,1072** / F 0,0920 → **0,0922** (superfície
  0,104 / 0,089, sem flutuar).
- Sobrancelha Marquise: escala_y do fio 0,289 →
  **0,367**, luminância da cor → **0,067**, slope por
  segmento F 2,2 → **6,0 mm** (interno à frente, ponta
  recuando com a superfície 0,070–0,086), 6 mm mais
  perto do olho.
- Mecha lateral Marquise: x 0,096 → **0,100**
  (normalizado 0,1059 no QA), escala_x 0,46 → **0,60**
  afinando para 0,30 na ponta.
- Costeleta: z 0,018 → **0,004**, x 0,090 → **0,086**,
  escala z 0,34 → **0,42** (faixa, não risco).
- Calota: 80×22 → **96×26** (10.560 → **14.976**
  vértices na peça, só no LOD perto/médio), max_x
  0,1047 e borda lateral até y 1,7593 mantidos.

## Itens reais

### Barba — forma, não retângulo (1–3)
1. **Kaick (`barba22`, tipo 4)**: cavanhaque em elipse,
   ligação lateral mais larga descendo até ele e bigode
   com taper (topo cai nas pontas, sulco no centro);
   força 0,84 → 0,78. A barra sobre a boca vira forma
   fechada ligando bigode e queixo.
2. **Marley (tipo 3)**: patch do queixo em elipse em vez
   de retângulo de canto vivo.
3. **Josias (tipo 2)**: largura da faixa afunila no topo
   e no fundo seguindo a mandíbula.

### Marquise — sobrancelha e cabelo (4–6)
4. **Sobrancelha com presença**: grossura 0,85 → 1,08,
   cor escurecida, slope por segmento acompanhando a
   superfície F e posição 6 mm mais perto do olho.
5. **Mecha lateral larga e fora da bochecha** (x e
   escala_x acima), mais à frente no topo, em 4 peças
   sobrepostas (3 deixavam a ponta solta como oval no
   ombro/pescoço nas duas primeiras capturas) e com a
   ponta afinando/subindo/voltando para trás.
6. **Cabelo longo mais largo** (escala_x 1,10 → 1,22)
   cobrindo a nuca.

### Gola/bainha/costeleta (7–9)
7. **`gola22`**: abertura do pescoço menor (elipse
   x/0,046) e camisa até y 1,63 no topo do ombro longe
   do pescoço, sem pintar a mandíbula; anel da gola
   menor, mais escuro e assentado.
8. **`bainha22`**: faixa estreita (y 0,975–1,035) e
   clara (0,90 da camisa) — bainha, não cinto.
9. **Costeleta recuada** para a frente da orelha e mais
   colada/larga, girada com a lateral da cabeça.

### Olho/calota (10–11)
10. **Íris/pupila maiores, globo mais alto e menos
    branco, pálpebra mais fina cobrindo só o topo da
    íris** (asserção da onda 20 mantida) e cílios na
    borda nova.
11. **Calota 96×26** com entradas suaves
    (`smoothstep` no recuo das têmporas) e franja com
    amplitude menor — menos canto poligonal no perfil.

## Limites honestos

- A barba continua máscara em shader, sem volume de fio:
  a forma fechou, mas no close extremo ainda lê pintura
  sobre a pele, não pelo.
- Sobram triângulos claros pequenos na borda da abertura
  da gola no close (fronteira de zona da malha; o shader
  pinta por cima, não move vértice).
- A sobrancelha da Marquise agora lê escura, mas ainda
  como pontinhos curtos, não faixa contínua como a do
  Marley (fio F sobre superfície bem recuada; engrossar
  mais flutua no perfil).
- Mechas laterais ainda são peças elipsoidais sobrepostas:
  a aba de pele reduziu, mas a transição cabelo/rosto no
  close continua sendo a peça mais fraca do feminino.
- Olho ainda lê pálido no harness em luz forte e a mão
  continua a do Mint (palma plana, dedos fundidos no
  close), como nas ondas anteriores.
- Calota mais fina custa +4.416 vértices por personagem
  no LOD perto/médio (peça estática presa à cabeça, sem
  custo por frame além do desenho); conferir no iPhone 13
  com o elenco inteiro em cena.
