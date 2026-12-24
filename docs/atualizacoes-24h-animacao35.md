# Onda 35 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Parte da onda 34 (doc
`docs/atualizacoes-24h-animacao34.md`) e ataca os limites
que ela deixou: calota elipsoide lê capacete no close/testa
alta/fio é listra; anel do Josias contido não sumiu;
losango sob a gola lê no close + triângulos pequenos
pescoço/ombro; peito da Marquise facetado; boca dela
discreta + risquinho vermelho sob o queixo (origem não
isolada); arco fantasma de sobrancelha dela; mãos
espalmadas no close.
Arquivos de jogo mexidos: `scripts/corpo_mint.gd`
(md5 final `988bc68f…`, era `20881837…`) e
`scripts/personagem.gd` (md5 final `0f938cd8…`, era
`be9537f8…`). QA `docs/ferramentas/qa_24h_animacao35.gd/.tscn`
(harness da 34 + 17 asserções novas). Roteiro/falas
intactos; `mundo.gd`/sistemas não tocados. Nada publicado.

## Isolamento do risquinho e do arco fantasma

Sonda em cópia isolada (capturas com peças ligadas/
desligadas): o risquinho some ao esconder o nó `Boca`,
não some ao desligar a sombra das peças nem o normal
map. Posição global das peças está certa (boca y 1,457
na Marquise de 1,68 m); o problema é que as peças
estavam centradas abaixo da protrusão dos lábios da
malha F (perfil medido no asset: z 0,094 em y 1,64,
0,102 em 1,65–1,67, e penhasco p/ z 0,01–0,03 abaixo
de 1,64) — só a borda inferior do lábio emergia onde a
superfície recua, lendo como risquinho sob o queixo.
O arco fantasma fica sem as sobrancelhas e sem a
calota: é a crista da malha (landmark 1,76) acima do
fio rebaixado p/ 1,7476 na onda 33.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa35-animacao`);
md5 do arquivo real e da cópia conferidos idênticos.

| QA | Resultado |
|---|---|
| `qa_24h_animacao34` baseline (antes de mexer) | 158 pass / 0 fail |
| `qa_24h_animacao35` baseline (harness novo, +17) | 160 pass / 15 fail medidos |
| `qa_24h_animacao35` final | **175 pass / 0 fail** |
| `qa_24h_animacao34` regressão (arquivo final) | **158 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas fechadas.
No caminho: variável duplicada no QA novo (parse error,
cena pendurada até o timeout), marcadores
`roupa27/roupa30/roupa33/cabelo33` apagados num
comentário (restaurados), comentário após `\` nas
juntas dos dedos (removido antes de rodar), losango
clareado demais na primeira tentativa (razão 0,985 →
0,965 conferindo a captura) e pronação pelo pulso
virando garra na sonda (trocada por giro do braço).
Capturas: `~/workspace/cinzas-capturas-24h-animacao35/`
(23 PNG: elenco, rosto/perfil/3-4 dos cinco, aceno,
mãos idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13).

Métricas medidas (antes → depois):

- Borda frontal da calota (centro): y 1,7927 → **1,7824**;
  variação da borda nas faixas centrais: 0,0093 →
  **0,0107**; têmpora min_y 1,7784 → **1,7732**.
- Grisalho do Josias (faixa de luminância no topo/frente):
  0,0429 → **0,0272** (desvio de fio 0,0112 → 0,0074).
- Costura de normais no peito da Marquise (ângulo médio
  entre normais de vértices duplicados, 297 pares):
  35,4° no asset cru → **4,37°**.
- Boca: centro Marley y 1,6520 → **1,6555**, Marquise
  1,6470 → **1,6525**; lábio dela luminância 0,230 →
  **0,193**, escala_y 0,402 → **0,522**; frente da linha
  0,1006 → **0,1033**. Kaick escala_x do lábio 1,28 →
  **1,382**.
- Sobrancelha da Marquise: y 1,7476 → **1,7526**.
- Mão: max |x| 0,4421 → **0,4313**; espalhamento z da
  palma 0,1175 → **0,1115**. Dedo médio no idle
  (rot_z): −0,057 → **−0,108**.
- Idle: pulso direito x 0,298 (dentro do teto da 34);
  pitch médio da cabeça em 90 frames 0,017 na rodada
  final (oscila entre rodadas pelo tempo real das
  camadas; teto do QA 0,065).

## Itens reais (15)

### Gola/ombro/roupa (1–3)

1. **`gola35` losango no tom**: pintura da gola razão
   0,94 → 0,965 e compensação da clavícula 0,70 → 0,78
   (0,985 clareou demais e foi recuado); gola quadrada
   da Marquise força 0,62 → 0,50, sem retângulo no peito.
2. **`ombro35` triângulos do pescoço**: gate abre p/
   |x| > 0,078 (era 0,092), sobe até y 1,64 e zona
   cabelo pinta camisa também na gola quadrada longe do
   centro — triângulos junto ao pescoço/ombro menores.
3. **`roupa35` sem rachadura**: normal map pele
   0,005 → 0,0035, roupa 0,007 → 0,005.

### Cabelo (4–6)

4. **`testa35`/`cabelo35` testa menos alta**: linha do
   cabelo no shader 1,778 → 1,772 com irregularidade
   fina; borda frontal da calota desce (centro 1,7824),
   quebra o arco do elipsoide com irregularidade por
   direção e recolhe mais p/ a cabeça (0,013).
5. **Fio direcional, grisalho sem banda**: o fio segue
   o penteado (phi × 44 manda, alpha só torce; no
   grisalho alpha × 1,5 em vez de × 11, que desenhava
   bandas concêntricas) e contraste do grisalho contido
   — faixa de luminância 0,0429 → 0,0272.
6. **Calota mais fina**: malha 96×26 → 128×40, anel/
   faceta da borda menos legível no close.

### Peito/rosto (7–11)

7. **`peito35` normais soldadas**: normal do asset (s8
   quantizada, pré-morph) facetava peito/ombro/pescoço;
   agora normal suave soldada por posição (duplicados de
   costura compartilham), misturada 85% — ângulo de
   costura no peito da Marquise 35,4° → 4,37°, triângulos
   verdes bem mais fracos na captura.
8. **`barba35` cavanhaque sem patch**: elipse mais
   larga/achatada, borda mais quebrada por fio e força
   0,46 → 0,43.
9. **`boca35` centrada nos lábios**: centro da boca sobe
   p/ a protrusão da malha (Marley 1,6555, Marquise
   1,6525) — a borda inferior não emerge mais sozinha
   sob o queixo.
10. **Boca da Marquise presente**: lábios maiores
    (escala_x 1,40/1,44, escala_y 0,522), linha avança
    (frente 0,1033) e mais alta, cor mais escura
    (luminância 0,193), dentro dos tetos de superfície
    do QA da 34.
11. **Sobrancelha/Kaick**: fio da Marquise sobe 5 mm
    (1,7526) cobrindo a crista fantasma; Kaick ganha
    `boca_larg` 1,08 (lábio escala_x 1,382).

### Mãos/idle (12–15)

12. **`mao35` palma estreita**: dedo encurta mais
    (0,82 M / 0,74 F), largura 0,87/0,85 e palma
    0,90/0,86, com os mesmos fatores nas juntas dos
    dedos e nas unhas — max |x| da mão 0,4313.
13. **Dedos relaxados**: `fechar` base do idle
    0,085 → 0,155 (`personagem.gd`) — curvatura de
    repouso de verdade, rot_z do médio −0,057 → −0,108.
14. **`_camada_24h35` cabeça erguida**: parado em pé,
    sem animação/gesto/arma, pitch −0,085 sobre o idle
    (cabeça não olha p/ o chão nas capturas).
15. **Palma p/ a coxa**: giro do braço no eixo longo
    (ombro y ∓0,30) + pulso solto — mão menos espalmada
    na horizontal; pronação pelo pulso foi testada na
    sonda e descartada (virava garra).

## Limites honestos

- A calota continua elipsoide: borda mais baixa e
  irregular, mas no close ainda lê massa de cabelo
  moldada, e a franja do Kaick ganhou ondulação visível.
  O anel/banda do Josias enfraqueceu (faixa de
  luminância −37%) mas ainda lê na captura de rosto.
- O losango sob a gola virou sombra/patch suave mas
  ainda lê no close (geometria da clavícula + malha
  esparsa); restam triângulos pequenos no ombro.
- Boca da Marquise segue discreta no close e um pontinho
  vermelho sob o queixo ainda aparece na captura (borda
  do lábio inferior emergindo; avançar mais romperia o
  teto de superfície do QA da 34, cuja medida de
  superfície F parece baixa vs o perfil do asset —
  decisão p/ uma próxima onda). Arco fantasma reduziu,
  não sumiu. Olhos leem fenda em algumas capturas
  (fase do piscar/expressão do harness).
- Mãos ainda grandes e meio espalmadas no close (palma
  da malha é larga; encurtar/estreitar mais deformaria
  os dedos) e restam rachadurinhas de textura no
  antebraço.
- Regressão completa das ondas 16–33 não rodou (só a
  34, 158/0, cujas asserções também estão dentro da 35).
  O julgamento continua sendo o teste no iPhone 13.
