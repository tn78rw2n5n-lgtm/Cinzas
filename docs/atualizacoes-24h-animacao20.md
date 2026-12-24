# Onda 20 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação. Tema: lâmina da calça (peso de dedo na
coxa), olho enterrado/desalinhado, barba na garganta e
polimento de gola/cabelo sobre o corpo Mint. Arquivo de jogo
mexido: `scripts/corpo_mint.gd`. QA novo
`docs/ferramentas/qa_24h_animacao20.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados. Nada publicado.

## Auditoria (antes de mexer)

- **Lâmina da calça**: a regra da onda 17 migrava peso de
  mão/dedo por distância do pulso (> 0,25 m), mas em repouso
  a lateral da coxa fica a < 0,25 m da mão. Medido na malha
  montada: **218 slots (M) / 618 (F)** de vértice de
  calça/calçado com peso de dedo > 0,01, máximo **0,58 /
  0,63**. Levantar o braço ou flexionar o dedo arrastava a
  coxa como folha — a lâmina azul do aceno e o espigão da
  mão da Marquise nas capturas da onda 19.
- **Soma de pesos furada**: as migrações das ondas 16/19
  zeravam o slot substituído ao trocar o osso; a soma por
  vértice caía a **0,836** no feminino (asset cru:
  0,996–1,004) e o vértice colapsava para a origem na pose.
- **Olho enterrado e desalinhado**: íris/pupila 3,8 mm acima
  do centro do globo, topo da íris fora do branco
  (0,0102 > 0,0065), cílios atravessando o centro da íris
  (y = 0,0048) e a frente da íris em z = 0,095 contra
  z ≈ 0,104 da superfície do olho no asset M — **8,6 mm
  enterrada**, só o topo aparecia. É o "olho pálido/fechado"
  registrado como limite na onda 19. Lábios/linha também
  estavam ~6–13 mm atrás da superfície da boca.
- **Barba na garganta**: no centro do pescoço (z ≈ 0,04) o
  fundo da máscara do Amaric ficava em 1,578 e pintava a
  garganta com listras verticais (fio com amplitude 0,035).
- **Gola em código de barras**: rib da gola descia pelo
  peito (y 1,488–1,548) com amplitude 0,03 em listras de
  9 mm. **Calota de cabelo** 64×14 desenhava dente de serra
  na linha frontal da testa.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao20` (novo) | **23 pass / 0 fail** (antes: 9/12) |
| `qa_24h_animacao19` | 31/31 |
| `qa_24h_animacao18` | 39/39 |
| `qa_24h_animacao17` | 55/55 |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR`. Capturas antes/depois no mesmo
harness: `~/workspace/cinzas-capturas-24h-animacao20-antes/`
e `~/workspace/cinzas-capturas-24h-animacao20/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno de corpo
inteiro, mãos idle/celular/fotografia/xícara/palmas, gesto
de coceira; harness, não substitui o teste no iPhone 13).
No aceno antes a folha azul desce do cotovelo ao tornozelo;
depois a calça fica na perna.

Métricas medidas (antes → depois):

- Slots de dedo em calça/calçado: 218 → **0** (M),
  618 → **0** (F); peso máximo 0,58/0,63 → **0**.
- Soma de pesos por vértice: 0,984–1,004 → **0,999–1,000**
  (M) e 0,836–1,004 → **0,999–1,000** (F).
- Íris: dy do centro do globo 0,0038 → **0,0008**; topo
  0,0102 → **0,0067** dentro do branco (topo 0,0076);
  cílios y 0,0048 → **0,0076** (borda da pálpebra); frente
  da íris z 0,095 → **0,1034** (superfície ≈ 0,104).
- Fundo da barba: garganta 1,578 → **1,623** (não pinta o
  pescoço), ponta do queixo **1,583** (cobertura da onda 19
  preservada).
- Calota de cabelo: 5.376 → **10.560** vértices (80×22).

## Itens reais

### Pesos — calça não segue dedo (1–3)
1. **Migração por zona, não por distância**: vértice de
   calça/calçado (zona 2/4) nunca guarda peso de dedo; o
   peso migra para quadril/joelho/tornozelo do lado do dedo
   conforme a altura. Some a folha da coxa no aceno, no
   gesto de coceira e em qualquer flexão de dedo com a mão
   perto da perna.
2. **Slot substituído não é mais zerado** nas migrações das
   ondas 16/19 (pulso, tronco no braço, bacia na perna): o
   peso do slot trocado fica com o osso novo.
3. **Normalização final** da soma de pesos de cada vértice
   para 1 na montagem da malha (fica no cache): nenhum
   vértice colapsa para a origem por soma furada.

### Olho/rosto — peças na superfície (4–7)
4. **Íris/pupila centradas no globo** (y 0,0038 → 0,0008,
   íris 0,0064 → 0,0059, pupila 0,0030 → 0,0027, globo
   y 0,68 → 0,80, brilho acompanhando): íris inteira dentro
   do branco, sem topo vazando por cima.
5. **Peças do olho avançam 8 mm** (forma, pálpebra, cílios,
   pálpebra inferior): a frente da íris sai de 8,6 mm
   enterrada para a superfície da malha; cílios sobem para
   a borda da pálpebra (não cortam mais o centro da íris) e
   a pálpebra cobre só o topo. O piscar do `personagem.gd`
   (viagem de 9,2 mm) continua fechando o olho.
6. **Lábios/linha da boca avançam 6 mm**: estavam atrás da
   superfície e só a pintura do shader lia; agora a peça
   participa da fala no close. (Avançar o fio da
   sobrancelha foi testado e revertido: lia dois traços
   pretos soltos sobre os olhos na captura.)
7. **Barba fora da garganta**: termo `garganta20` sobe o
   fundo da máscara só no centro e atrás do queixo, e o
   fundo lateral sobe atrás da mandíbula (triângulos no
   pescoço); fio da barba com amplitude 0,035 → 0,018, sem
   listra vertical.

### Gola/cabelo (8–9)
8. **Rib da gola contido**: faixa mais alta e estreita
   (y 1,512–1,552, |x| < 0,065) e amplitude 0,03 → 0,010 —
   textura de gola, não código de barras no peito.
9. **Calota de cabelo 80×22** (antes 64×14): linha frontal
   e nuca sem dente de serra no close; custo é uma malha
   estática por personagem, sem custo por frame.

## Limites honestos

- O olho agora está na superfície e alinhado, mas continua
  lendo pálido no harness em luz forte (íris clara do
  Marley + expressão de semicerrar do idle); conferir no
  iPhone 13, na luz da casa, se lê aberto de verdade.
- A barba do Amaric ainda lê mancha pintada nas bochechas
  de frente (máscara em shader, sem volume de fio) e sobra
  um vão de pele no ângulo da mandíbula — a garganta
  limpou, a forma da bochecha é rodada própria.
- Mão continua a do Mint (palma plana, dedos fundidos no
  close) e o flap lateral da calça (bolso cargo) continua
  visível como volume da malha — o que sumiu foi a folha
  esticada até o braço, não o bolso.
- Avançar as peças do rosto invalida as asserções de
  "peça colada/recuada" dos QA das ondas 3–14 (a onda 19
  já tinha quebrado as de pálpebra); a régua vigente é a
  do QA 20 (frente da íris na superfície).
