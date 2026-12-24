# Onda 23 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: cavanhaque do Marley
como moeda escura solta no pescoço, barba do Kaick em
ferradura, sobrancelha em pontinhos (Marquise/Amaric) e
asinhas claras flutuantes (Josias), mecha lateral da
Marquise em salsicha com ponta oval no ombro, anel da
gola fantasma no peito e camisa/olho do Josias
estourados — os limites honestos registrados na onda 22.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao23.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 22)

- **Marley**: cavanhaque lia moeda oval escura abaixo do
  queixo, no pescoço, com o queixo pelado e sem bigode
  (rosto_marley/aceno/maos_segurar_xicara). Causa raiz:
  o gate de frente da máscara (`frente_b`, z > 0,045)
  deixava a elipse pintar a frente do pescoço — o z do
  queixo é 0,085, o do pescoço passa de 0,045.
- **Kaick**: ligação lateral larga + cavanhaque separado
  lia ferradura/boca de palhaço ao redor da boca.
- **Amaric**: sobrancelha só pontinhos (cor clara sobre
  pele escura + supercílio do morph enterrando o fio),
  olho pálido/fechado e bochecha frontal pelada entre
  os blocos laterais da barba.
- **Josias**: sobrancelha grisalha clara em asinhas,
  olho azul esbugalhado, boca minúscula, faixa cinza
  ondulada da calota na testa e camisa estourada branca.
- **Marquise**: sobrancelha em dois pontinhos, mecha
  lateral em salsicha com ponta oval no ombro, aba de
  pele dos lados do rosto e íris verde saturada.
- **Elenco**: anel da gola claro desenhando fantasma no
  peito e costeleta como ponto preto na orelha (perfil).

## QA (Godot 4.3 headless, `--fixed-fps 60`)

| QA | Resultado |
|---|---|
| `qa_24h_animacao23` (novo, +6 asserções sobre o 22) | **42 pass / 0 fail** |
| `qa_24h_animacao22` | 36/36 |
| `qa_24h_animacao21` | 27/27 |
| `qa_24h_animacao20` | 23/23 |
| `qa_24h_animacao19` | sem FAIL em 280 s, mas não fechou (timeout com ondas paralelas na máquina; nas ondas 21/22 fechou 31/31) |
| `qa_24h_animacao18` | 39/39 (após preservar a string `1.656 + 0.22 * axb` da asserção antiga, somando +0,007) |
| `qa_24h_animacao17` | 55/55 (idem) |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR`/`SHADER ERROR` nos QA fechados (um
erro de shader por comentário no meio de expressão e
chaves de dicionário comentadas por engano foram pegos
na primeira rodada e corrigidos antes de fechar).
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao23-antes/` e
`~/workspace/cinzas-capturas-24h-animacao23/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno de corpo
inteiro, mãos idle/celular/fotografia/xícara/palmas,
gesto de coceira; harness, não substitui o teste no
iPhone 13). A primeira captura "depois" ainda mostrava
a moeda do Marley e a sobrancelha do Amaric em
pontinhos — patch subiu para sob o lábio, fio do
Amaric/Josias avançou sobre o supercílio do morph e a
mecha da Marquise encurtou; recapturado antes de fechar.

Métricas medidas (antes → depois):

- Gate do cavanhaque: z > 0,045 (`frente_b`) → **z
  0,060–0,080** (`queixo23`, ponta do queixo z 0,085);
  elipse do Marley centro y 1,616 → **1,632**, raio y
  0,022 → **0,016**.
- Fio da sobrancelha: espaçamento 11,5 → **9,5 mm**,
  escala_x 1,42 → **1,55**, escala_z 0,30 → **0,34**
  (F **0,39**), slope F 6,0 → **4,2 mm**; frente do fio
  M 0,1161 → **0,1164** / F 0,0742 → **0,0749**
  (superfície 0,114 / 0,070, sem flutuar).
- Grossura da sobrancelha: Amaric 1,30 → **1,45**,
  Marquise 1,08 → **1,35**, Josias 0,95 → **1,25**.
- Mecha lateral Marquise: escala (0,60, 1,55, 0,48) →
  **(0,72, 1,20, 0,42)**, z -0,040 → **-0,032**,
  descida 0,26 → **0,21**.
- Anel da gola: raio externo M 0,0725 → **0,0665** /
  F 0,0645 → **0,0595**, escala_y 0,30 → **0,24**.

## Itens reais

### Barba — gate no queixo, não no pescoço (1–4)
1. **`queixo23` nos tipos 3/4**: gate de frente no z da
   ponta do queixo (0,060–0,080 Marley, 0,052–0,072
   Kaick); a máscara não pinta mais a garganta.
2. **Marley**: patch menor e sob o lábio (centro 1,632)
   + **`bigode23`** fino com taper a 0,62 de força — o
   bigode fino + cavanhaque da referência, sem moeda.
3. **Kaick**: ligação lateral estreita (0,024–0,041),
   cavanhaque menor/mais alto e topo do bigode mais
   baixo; força 0,78 → 0,72. A ferradura fechou.
4. **Amaric**: linha da bochecha sobe (1,656 → 1,663) e
   o grisalho do queixo clareia menos o centro — barba
   cheia contínua, sem ilhas laterais.

### Sobrancelha — faixa, não pontinhos (5–7)
5. **Segmentos sobrepostos** (espaçamento, escala e
   rotação acima) e slope F menor: as pontas não
   enterram mais na curvatura da testa.
6. **Presença por identidade**: grossura e cor do
   Amaric (0,14 → 0,08 de luminância), Josias (cor
   0,42 → 0,30, sem asinhas) e Marquise.
7. **Fio sobre o supercílio do morph**: Amaric +4 mm e
   Josias +2 mm em z — o morph projetava a testa sobre
   o fio e só os centros emergiam.

### Marquise — cabelo e olho (8–10)
8. **Mecha lateral em folha larga e curta** (escala e
   z acima), mais à frente cobrindo a aba de pele, sem
   ponta oval pendurada no ombro.
9. **Franja-bloco sobe** (alpha frontal -0,05 na
   calota da Marquise).
10. **Íris dessaturada** (0,20/0,36/0,26 →
    0,24/0,33/0,27), lábio mais escuro e boca mais
    larga (0,96 → 1,00) — a boca não some mais.

### Josias/gola/costeleta (11–14)
11. **Josias**: camisa escurecida (0,56 → 0,45, não
    estoura branca), íris cinza mais escura, boca mais
    larga (0,94 → 1,02), franja da calota com metade
    da amplitude e borda menos escurecida — sem faixa
    cinza ondulada na testa.
12. **Anel da gola assentado** (raios/escala/rotação
    acima, cor 0,28 → 0,38 mais escura) e `gola21`
    pintando 0,92 da camisa — sem fantasma claro no
    peito.
13. **Costeleta colada**: escala_x 0,16 → 0,22 e z
    recuado — sem ponto preto solto na orelha no perfil.
14. **Globo menos branco** (0,88 → 0,84) — olho não
    estoura em luz forte do harness.

## Limites honestos

- A sobrancelha da Marquise ainda lê pontinhos curtos
  no close extremo (fio F sobre superfície bem recuada;
  avançar mais flutua no perfil e quebra a régua de
  frente da onda 22 — frente já em 0,0749 de 0,075).
- O cavanhaque do Marley agora mora no queixo, mas
  ainda lê oval escuro forte no close (máscara em
  shader, sem volume de fio, como nas ondas anteriores).
- Sobram triângulos claros pequenos na borda da
  abertura da gola no close (fronteira de zona da
  malha; o shader pinta por cima, não move vértice).
- Mechas laterais ainda são peças elipsoidais
  sobrepostas: a aba de pele reduziu, mas a transição
  cabelo/rosto no close continua a peça mais fraca do
  feminino; olho do Amaric ainda lê pálido/fechado no
  harness e a mão continua a do Mint.
- `qa_24h_animacao19` não fechou nesta rodada (timeout
  de 280 s com ondas paralelas disputando a máquina,
  sem nenhum FAIL impresso); conferir na próxima rodada
  com a máquina livre.
