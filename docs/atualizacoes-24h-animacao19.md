# Onda 19 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação. Tema: polimento de rosto/mãos/marcha sobre
o corpo Mint. Arquivos de jogo mexidos:
`scripts/personagem.gd` e `scripts/corpo_mint.gd`. QA novo
`docs/ferramentas/qa_24h_animacao19.gd/.tscn`; asserção da
barba do `qa_24h_animacao18` atualizada p/ o fundo novo.
Roteiro/falas intactos; `gameplay.gd`/`mundo.gd` não tocados.
Nada publicado.

## Auditoria (antes de mexer)

- **Barba em ilhas**: nas capturas da onda 18/19 o Amaric lia
  três manchas (bochechas + bigode + faixa no pescoço) com o
  queixo pelado. Causa medida nos landmarks do asset (boca
  y=1,645, queixo y=1,585): a elipse de exclusão da boca no
  shader (raio vertical 0,021) apagava o queixo inteiro e o
  fundo da máscara (1,588 + subida na frente) cortava acima
  da ponta do queixo.
- **Unha no meio do dedo**: a tabela de pontas da onda 18 era
  ~3 cm curta vs a malha (indicador: tabela x=0,412, ponta
  medida x=0,446). Distância unha→ponta em repouso:
  0,068–0,121 m nos cinco dedos.
- **Marcha flutuando**: tornozelo nunca descia abaixo de
  0,114 m andando / 0,130 m correndo (repouso = 0,09 m) — o
  pé flutuava 2–4 cm e deslizava. Joelho de balanço cheio
  andando levantava o tornozelo a 0,37 m (passo de desfile).
  Amplitude do quadril (passada/2) era 22% curta p/ a fração
  de apoio: o pé plantado era arrastado p/ frente
  (deslize z +0,82 m/s no miolo do apoio). Sway/roll/yaw de
  bacia somados das camadas 500/24h faziam o tornozelo
  varrer 19 cm p/ lado a cada passo. Arrancada/parada de
  corrida batiam no limitador de junta (0,24 rad/frame).
- **Lâmina no braço**: ~45% de peso de tronco no braço
  superior do asset; levantar o braço (gesto de coceira)
  esticava a pele entre ombro e cotovelo. Cotovelo dos
  gestos idle torcia z=1,28–1,50 (pronação no osso errado).
- **Olho enterrado**: pálpebra/cílios ficavam atrás da íris
  e o fio da sobrancelha dentro da testa (risquinho).

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao19` (novo) | **31 pass / 0 fail** |
| `qa_24h_animacao18` | 39/39 |
| `qa_24h_animacao17` | 55/55 |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR`. Capturas antes/depois no mesmo
harness: `~/workspace/cinzas-capturas-24h-animacao19-antes/`
(24 PNG; a rodada antes estourou o timeout na marcha) e
`~/workspace/cinzas-capturas-24h-animacao19/` (38 PNG:
elenco, rosto/perfil/3-4 dos cinco, mãos idle/celular/
fotografia/xícara/palmas, gesto de coceira, marcha de
perfil andando e correndo em 8 quadros; harness, não
substitui o teste no iPhone 13).

Métricas de marcha medidas no QA novo (antes → depois):

| Velocidade | min_y tornozelo | max_y | deslize miolo do apoio | z | \|x\| |
|---|---|---|---|---|---|
| 0,7 m/s | 0,100 → **0,093** | 0,229 → 0,199 | 0,55 → **0,27** | −0,12 | 0,14 |
| 1,4 m/s | 0,114 → **0,097** | 0,367 → 0,283 | — → **0,56** | −0,20 | 0,31 |
| 2,8 m/s | 0,123 → **0,098** | 0,635 → 0,480 | — → **0,81** | −0,25 | 0,51 |
| 4,2 m/s | 0,130 → **0,095** | 0,815 → 0,650 | — → **1,03** | −0,03 | 0,64 |

(antes o pé nem tocava o chão nas velocidades altas, por
isso o deslize de apoio não existia p/ medir; lateral
0,60 → 0,59 e ré 0,60 → 0,38 na mesma métrica antiga de
tornozelo baixo. Transições arrancada/parada andar e
corrida: máx 0,178 rad/frame, sem bater no limitador.)

- Unha→ponta do dedo em repouso: 0,068–0,121 →
  **0,010–0,016 m**, unha recuada da ponta (não flutua além).
- Tornozelo varrendo p/ lado andando: 0,192 → **0,128 m**
  de faixa x; contato 0,242 → 0,132 m.

## Itens reais

### Rosto/barba — `corpo_mint.gd` shader + peças (1–5)
1. Elipse de exclusão da boca apertada nos lábios
   (x/0,030, (y−1,655)/0,013, smoothstep 0,70–1,15): queixo
   e canto da boca voltam a ter barba, lábio continua limpo
   (conferido analiticamente no QA).
2. Fundo da barba cheia abaixo da ponta do queixo
   (1,578, subindo atrás da mandíbula p/ não descer pelo
   pescoço) e gate da máscara até 1,565. Mesmo fundo p/
   Josias (1,580), Marley (patch 1,586–1,642, cobre o
   queixo até embaixo) e Kaick (1,584); bigodes descem
   ~7 mm p/ conectar com o canto da boca.
3. Pálpebra/cílios/pálpebra inferior avançam ~8 mm p/
   frente da íris — o piscar passa a cobrir o olho em vez
   de acontecer atrás dele.
4. Fio da sobrancelha sai da testa (z −0,01045 → −0,0045,
   profundidade 0,073 → 0,16): lê sobrancelha, não risquinho.

### Mãos/braço — pontas, unha, pesos, cotovelo (5–8)
5. **Tabela de pontas medida na malha** (média dos 12
   vértices mais externos de cada dedo, M e F); frações do
   pivô (base 0,40/meio 0,58; polegar 0,34/0,55) preservam
   a posição absoluta do pivô da onda 18 sobre o dedo de
   verdade. Unha recuada 10 mm da ponta e assentada no
   dorso (+2,5 mm).
6. **Peso de tronco/bacia/cabeça fora de braço e perna**:
   vértice além da junta do ombro migra p/
   ombro/cotovelo/pulso do mesmo lado conforme a altura
   (peito intacto) — é a lâmina do gesto de coceira/braço
   levantado. Abaixo do quadril, peso de bacia/tronco
   (~12% no pé, vértices do tênis até 100%) migra p/
   quadril/joelho/tornozelo: era o espigão branco do bico
   do tênis na saída do apoio (captura de perfil).
7. Teto anatômico de torção do cotovelo na pose final
   (z tanh 0,90, x ≥ −2,50; catálogo quase nunca passa de
   0,85; Mixamo fora).

### Marcha — contato, amplitude, bacia, transições (8–14)
8. Bacia assenta na marcha (afundamento
   0,016·movimento + 0,018·corrida no bob): o pé de apoio
   toca o chão em toda velocidade (min_y 0,093–0,098).
9. Amplitude do quadril pela fração de apoio
   (`passada·fator/L`, fator 0,54 andando caindo no meio da
   corrida): o pé plantado para de ser arrastado p/ frente
   (deslize z do miolo do apoio −0,20 andando, −0,03
   correndo).
10. Joelho de balanço por velocidade (0,60 + 0,55·corrida;
    carga 0,30 → 0,23): andando não é mais passo de
    desfile (max_y 0,37 → 0,28), correndo o calcanhar
    ainda sobe (0,65).
11. Perna de apoio compensa roll/sway/yaw da bacia em
    qz/yaw (a de balanço acompanha): pé plantado desliza
    menos de lado.
12. Teto suave do balanço lateral durante a marcha
    (sway da raiz tanh 0,038, bacia yaw 0,085/roll 0,065,
    quadril z 0,20; animação do diretor fora): as camadas
    500/24h não somam mais sway até virar marcha bêbada.
13. `v_fase` com estado próprio (sobe 4,5/s, desce 3,0/s):
    passada/amplitude não saltam num frame na arrancada.
14. Velocidade visual sobe/desce sem chicote (5,0/3,5 em
    vez de 8,0) e balanço de braço acompanha a amplitude
    nova do quadril (fator 0,52, teto 0,44): arrancada/
    parada de corrida sem bater no limitador de junta.

## Limites honestos

- Sem IK de pé plantado, o deslize residual do miolo do
  apoio continua medido e travado como regressão no QA
  (0,27 andando devagar a 1,03 correndo, dominado pelo
  eixo lateral e pelo rolamento do pé) — melhorou muito
  vs flutuar/arrastar, mas não é pé colado de mocap.
- A barba conectou queixo/canto, mas ainda lê mancha
  pintada no perfil/3-4 (máscara em shader, sem volume de
  fio) e as bochechas seguem em patch com vão de pele no
  ângulo da mandíbula de frente.
- Olho ainda lê pálido/fechado no close de frente (íris
  pequena + pálpebra de pele sobre o globo em luz forte);
  pálpebra/cílios agora estão na frente, o tamanho/leitura
  do globo é rodada própria.
- Mão continua a do Mint: palma plana e dedos fundidos no
  close; unha e pivô agora estão no lugar certo, a forma
  não virou mão esculpida.
- O teto de sway da marcha achata também sway intencional
  de camada durante locomoção (dentro do teto, não some);
  conferir no iPhone 13 se a marcha não ficou dura demais.
- Flap triangular da calça no quadril continua visível nas
  capturas (defeito pré-existente da malha, fora desta
  frente).
