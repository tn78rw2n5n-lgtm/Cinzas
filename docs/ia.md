# IA dos contaminados — profundidade (Frente AE)

Contaminados são **humanos alterados por radiação, não zumbis**: hesitam,
erram, têm medo ou coragem conforme o indivíduo, gritam pros próximos com
atraso e erro, vasculham onde o Marley provavelmente foi e desistem por
frustração. Tudo é lógica pura e determinística (seed por indivíduo) em
`scripts/ia/`, sem acoplamento com HUD/cena — só sinais. Este documento
complementa `docs/ia-e-sistemas.md` (visão geral + sistemas do jogador).

## Arquivos (posse desta frente)

| Arquivo | Papel |
|---|---|
| `scripts/ia/percepcao.gd` | Visão/audição puras + caminho rápido sem Dictionary pro tick |
| `scripts/ia/contaminado_ia.gd` | FSM, memória de observação, busca, reações, steering, LOD |
| `scripts/ia/grupo_alerta.gd` | Gritos do grupo: atraso, alcance, erro, escalonamento |
| `scripts/ia/contaminado_no.gd` | Casca `CharacterBody3D`: raycast, sondas, contexto, sinais |
| `scripts/ia/testes_headless.gd` | Suíte determinística (109 testes) |

## Estados e transições

Enum e grafo **inalterados** (compatibilidade com `personagem.gd`/
`capitulo1.gd`): `REPOUSO → PATRULHA → SUSPEITA → INVESTIGAR →
PERSEGUIR → ATACAR` (telegraph 0,45s) / `BUSCAR → PERDER_ALVO → rotina`,
mais `RECUAR_FERIDO`, `FUGINDO`, `NEUTRALIZADO`. O grafo declarado é
`ContaminadoIA.TRANSICOES`, validado pela FSM estrita do core; transição
fora do grafo é recusada com aviso. Comportamentos novos vivem **dentro**
dos estados (ofuscado/susto são modificadores temporários, não estados),
então nenhum consumidor de `estado_nome()`/sinais antigos quebra.

## Furtividade: sem tracking perfeito

Regra central: **quebrou a linha de visão, a IA não sabe a posição exata.**

- `pos_alvo` do contexto só entra em percepção, distância do LOD e
  contato físico do golpe. Decisão sem ver usa **última posição vista +
  predição curta** (`posicao_prevista()`): velocidade **observada**
  enquanto via (de `vel_alvo` do ctx, se vier, ou derivada das posições
  vistas), projetada por no máximo ~1,1s × 0,85.
- Vendo, a perseguição intercepta um pouco à frente do movimento
  observado; sem ver, vai ao ponto previsto e, ao chegar (ou após 2,2s
  sem ver), entra em `BUSCAR`.
- O golpe trava a direção no fim do telegraph (posição vista/prevista) e
  só acerta se o Marley ainda estiver na frente dele (contato físico):
  sair da frente durante o telegraph faz errar — sem homing.
- Hesitação inicial encara a última posição vista, não a real.
- Agachado + parado + escuro é muito mais difícil: postura 0,32 (contra
  0,45 andando) e "congelou na sombra" corta o fator de movimento.
  Medido: a 7m no escuro (luz 0,12), parado o alerta fica 0 em 5s;
  agachado andando levanta suspeita (>0,3).

## Busca inteligente e frustração

Ao perder o alvo, `_montar_pontos_busca()` monta até **5 pontos**, nesta
ordem contextual:

1. **Ponto previsto** na direção da fuga observada (velocidade × 1,7s,
   jitter lateral) — primeiro se fugiu correndo (>1,8 m/s);
2. **Última posição vista**;
3. Até **2 esconderijos** fornecidos via `ctx["esconderijos"]` ou
   `params["esconderijos"]` (perto da última posição e na direção da
   fuga valem mais; além de 10m são ignorados);
4. Um **flanco** (canto do lado, onde alguém dobraria pra sumir);
5. Anel aleatório ao redor, se faltar ponto.

Anti-loop: ponto duplicado (<1,4m), já vasculhado (<1,5m) ou onde a IA
já está não entra; ponto inalcançável tem **timeout** (2,5–6s conforme
distância) e é pulado em vez de empurrar parede até o fim. Ruído ou
grito de colega durante a busca **redireciona** os pontos preservando os
já vasculhados.

**Frustração** (0..1, `frustracao()`, sai na saída do tick): sobe com o
tempo de busca e a cada ponto vazio, cai ao ver o alvo ou receber
informação nova. Tempo máximo contextual: 6,5 + persistência×4,5 +
agressividade×1,5 (+0,8 se viu bem, −2,2 se ferido grave), limitado a
4,5–12,5s. Ao desistir emite `desistiu_busca(frustracao)` e o
`perdeu_alvo` histórico. Persistente insiste; ferido/covarde desiste
antes — desistência é do indivíduo, não um cronômetro igual pra todos.

## Comunicação: grito com atraso, alcance e erro

`grupo_alerta.gd` — sem telepatia nem enxame perfeito:

- O grito viaja **de quem grita até quem ouve**: atraso 0,45s +
  0,045s/m (teto 2,2s), **escalonado** +0,16s por ouvinte adicional
  (ninguém vira a cabeça em sincronia).
- **Alcance por tipo**: confirmação 38m, dor/ferido 42m, tiro 60m.
  Além disso, não ouviu.
- **Força decai com a distância** e o **ponto chega com erro em anel**
  (0,35m + 0,055m/m, teto 2,4m, × fator do tipo: dor localiza bem,
  direção de tiro é vaga). Cada ouvinte sorteia o próprio ponto —
  ninguém converge no mesmo pixel.
- Quem já persegue/ataca ignora grito (tem o próprio alvo); quem busca
  redireciona a vasculha; **covarde** (coragem <0,35) chamado por
  confirmação hesita em `SUSPEITA` antes de investigar.
- Gritos: confirmar alvo, re-gritar vendo de novo (cooldown 3s), dano
  (urgente, fura cooldown), tiro ouvido, **ferido recuando/fugindo**
  (`ferido_recuando`). Sinal `gritou_alerta(tipo, posicao)` na IA e no nó.
- Correção: tipos reais de ruído (`tiro_pistola`, `tiro_espingarda`,
  `queda_objeto`…) agora casam com as categorias — antes tiro de verdade
  virava ruído fraco, sem alerta de grupo.

## Reação contextual e indivíduo

Cada indivíduo tem, além de agressividade/limiar de dor/sentidos:
**coragem** (medo↔corajoso) e **persistência**, derivadas da seed sem
consumir o RNG histórico (mesma agressividade, pessoas diferentes;
sobrescrevíveis via `params`).

- **Lanterna no rosto** (`ctx["lanterna_no_rosto"]` 0..1, ou derivada de
  `alvo_iluminado` + `frente_alvo`, ou feixe parcial presumido): ofusca
  por 0,3–0,8s (coragem encurta), avança a 30% da velocidade, desvia o
  olhar, foca mal (força de visão ×0,45) e atrasa o golpe. **Cooldown
  4,5s** impede stunlock segurando o feixe. Sinal `ofuscado_lanterna`.
  O sentado da Cena 7 é isento — a luz continua levantando ele.
- **Barulho alto perto assusta**: tiro/grito/queda/vidro a ≤6m (ou
  qualquer ruído colado e certo) congela 0,25–0,65s encarando o ponto
  antes de investigar. Sinal `assustado(posicao)`. Investigação anda
  mais devagar quanto maior o medo.
- **Ferido grave** (HP <25%): covarde (coragem <0,42 e HP ≤15%) **foge
  de vez** gritando; corajoso fica **errático** — oscilação lateral e
  arrancos de velocidade maiores, sob o teto de 3,2 m/s (Marley corre
  3,15: escapar continua possível). Recuo por dor decide voltar a caçar
  / fugir / desistir por agressividade **e** coragem.
- Hesitação ao confirmar alvo agora é pela coragem (0,15–0,95s).
- Varredura de cabeça **oscila** ±51° em volta da frente-base (antes
  integrava rotação e o contaminado girava 360° no repouso).

## Otimização / LOD

- LOD por distância mantido e ampliado: ≤18m todo frame, ≤35m a 0,2s,
  ≤70m a 0,5s, além a 1s (movimento segue integrando entre ticks).
- Hot path sem alocação pesada: contexto lido **uma vez** por tick pros
  membros (sem reler Dictionary/`Validacao` em cada função), percepção
  por `forca_visao()` primitiva (sem Dictionary), separação do grupo com
  cache de 0,15s, `grupo_alerta.atualizar()` sem array novo quando nada
  vence, pontos de busca montados só na transição.
- Medido headless (Godot 4.3, VM compartilhada — tempos variam):
  8 IAs perseguindo × 3600 ticks: **111,6 µs/tick/IA antes** →
  **20–51 µs/tick/IA depois** conforme carga da VM; objetos novos em
  28.800 ticks com grupo ligado: **0** (`OBJECT_COUNT` estável).

## Antes/depois medido (probe determinístico, mesmo script)

| Cenário | Antes | Depois |
|---|---|---|
| Perseguição com visão quebrada (alvo oculto atrás) | rumo dot **+0,43** pra posição real oculta | dot **−0,68** pra oculta, **+0,97** pra última vista |
| Busca após fuga correndo + esconderijo dado | ponto aleatório; dist. mín. ao previsto 1,19m, ao esconderijo 1,43m, 10,5s fixos | previsto **0,19m**, esconderijo **0,05m**, tempo contextual |
| `tiro_pistola` a 20m | alerta 0,39, **0** alertas de grupo | alerta 0,65, grito pro grupo |
| Lanterna no rosto em perseguição | avançou 1,69m em 0,6s | avançou **0,51m** (hesitou/protegeu) |
| Grito a 3m | andou 0,65m em 0,4s | **0,00m** (susto), depois investiga |
| Custo por tick (8 IAs) | 111,6 µs | 20–51 µs (VM compartilhada) |

## API: o que é novo (tudo aditivo)

- `params`: `coragem`, `persistencia`, `esconderijos` (além dos antigos).
- `ctx` opcional: `vel_alvo` (Vector3), `frente_alvo` (Vector3),
  `lanterna_no_rosto` (0..1), `esconderijos` (Array de Vector3).
  Sem eles, a IA deriva do que observou — integração atual não quebra.
- Saída de `atualizar()`: chaves novas `ofuscado`, `frustracao`,
  `posicao_prevista` (as antigas intactas).
- Sinais novos: `ofuscado_lanterna`, `assustado(posicao)`,
  `desistiu_busca(frustracao)`, `gritou_alerta(tipo, posicao)` — também
  repassados por `contaminado_no.gd`.
- Getters: `frustracao()`, `pontos_busca()`, `tempo_busca_maximo()`,
  `velocidade_alvo_observada()`, `esta_ofuscado()`, `posicao_prevista()`,
  `ponto_interesse()`; vars públicas `coragem`, `persistencia`.
- `receber_alerta_grupo(pos, tipo, forca, erro_m = -1)` — parâmetro
  novo opcional. `percepcao.forca_visao(...)`/`ultimo_visivel()` —
  caminho rápido; `avaliar_visao()` com o mesmo contrato de antes.
- `contaminado_no.gd`: `esconderijos`/`definir_esconderijos()`,
  `ouvir_ruido(..., abafamento)`, `frustracao()`, `esta_ofuscado()`;
  o contexto do nó já inclui `vel_alvo`, `frente_alvo` e esconderijos.

### Linha fora da posse (integração central, opcional)

O provedor de contexto próprio do `gameplay.gd`
(`_contexto_contaminado`) sobrescreve o do nó e hoje não passa
`vel_alvo`/`frente_alvo`/`esconderijos` — a IA funciona derivando, mas
predição e lanterna-no-rosto ficam precisas com 3 linhas lá:
`ctx["vel_alvo"] = vel` (vetor já calculado), `ctx["frente_alvo"] =
_marley.global_transform.basis.z` e, por área, `ctx["esconderijos"] =
[...cantos...]`. Não editado aqui: fora da posse desta frente.

## Limites (honestos)

- **Sem navmesh real**: steering é rumo + tangente em obstáculos
  circulares (sondas do nó) + separação + anti-travamento. Ponto de
  busca/investigação atrás de parede pode ser inalcançável — mitigado
  com timeout de ponto e teto de investigação (18s), não resolvido
  como pathfinding. Cenário linear/delimitado foi a premissa.
- Predição é linear e curta de propósito: Marley que dobra duas
  esquinas some de verdade (é o ponto da furtividade).
- Esconderijos dependem de quem monta a cena fornecê-los; sem eles a
  busca usa previsto/última/flanco/anel.
- Ofuscamento sem `frente_alvo` presume feixe parcial (0,65×): com a
  frente real do Marley, lanterna de costas não ofusca (testado).
- Tempos de CPU são da VM compartilhada em headless; o aparelho
  (iPhone 13/Xogot) é quem confirma FPS — aqui só custo relativo.

## Testes

```
godot --headless --path . --script res://scripts/ia/testes_headless.gd
# TESTES IA+SISTEMAS: 109 passaram, 0 falharam (83 históricos + 26 AE)
```

Novos cenários determinísticos: sem tracking pra posição oculta,
agachado/parado/escuro, busca com previsto+esconderijo+frustração,
redirecionamento por ruído, tiro real chamando grupo, alcance/erro/
atraso escalonado do grito, covarde hesitando, ferido recuando
chamando, lanterna no rosto + cooldown + de costas, susto, ferido
grave covarde/corajoso errático sob o teto, variação por seed, golpe
que erra sem homing, LOD distante.

## Balanceamento do encontro simulado — Cena 7 (Frente BF)

Simulação determinística headless da lógica real (IA + grupo +
estado do jogador + dificuldade), sem cena/física:
`scripts/ia/simulacao_encontro.gd` (20 runs/célula, dt=1/30,
seed de cada indivíduo deslocada por run; mesma entrada = mesma
saída). Geometria/indivíduos espelham `gameplay.CONTAMINADOS_AREA`
(4 contaminados, 1 sentado), Marley entra a oeste com máscara e
faca (pistola: assume já pegou a do balcão, com 12/8/5 tiros por
dificuldade), luz do mercado 0,45, plano aberto com linha de visão
sempre livre e área delimitada x[24,50] z[-12,12]. Bot competente
mas não perfeito: aproxima agachado com a faca, hit-and-run/kite
tangencial, esquiva lendo 75% dos telegraphs com reação de 0,25s,
faca erra 15% em combate, mira da pistola probabilística, corrida
só após 1,25s segurando e ferido não corre (player.gd). Fecha =
regra do gameplay (escapou x>48,5, todos neutralizados, ou
primeiro perseguiu e restantes==0). Dano = golpes + sangramento
até coagular; contaminação começa em 0 na entrada.

### Sonda de detecção (tempo até confirmar, Marley em frente)

| Dificuldade | Modo | Lanterna | 5m | 10m | 15m |
|---|---|---|---|---|---|
| Fácil | em pé andando | off/on | 2,3/2,1s | 3,9/2,2s | >30s |
| Fácil | agachado andando | off/on | 6,0/4,1s | 10,0/5,7s | >30s |
| Normal | em pé andando | off/on | 1,4/1,6s | 2,0/1,1s | 3,4/1,9s |
| Normal | agachado andando | off/on | 3,9/3,0s | 5,4/3,0s | 8,6/5,0s |
| Difícil | em pé andando | off/on | 1,0/1,3s | 1,3/0,7s | 1,8/1,0s |
| Difícil | agachado andando | off/on | 2,8/2,3s | 3,5/2,0s | 4,8/2,7s |

Lanterna denuncia de longe e protege de perto (ofuscamento atrasa
a confirmação a 5m em pé). Agachado parado no escuro a 10m:
Normal 10,2s, Difícil 6,7s, Fácil >30s.

### Antes → depois (fecha vivo % / dano médio; 20 runs/célula)

| Dificuldade | Estratégia | Lanterna | Fecha antes→depois | Dano antes→depois | Tiros (esgotou) depois | Contam. depois | t_det |
|---|---|---|---|---|---|---|---|
| Fácil | faca | off | 5% → 100% | 102 → 52 | — | 5,7 | 5,7s |
| Fácil | faca | on | 20% → 100% | 105 → 31 | — | 4,3 | 3,7s |
| Fácil | pistola | off | 100% → 100% | 36 → 7 | 11,0 (30%) | 1,5 | 0,3s |
| Fácil | pistola | on | 100% → 100% | 29 → 4 | 11,2 (35%) | 1,3 | 0,3s |
| Fácil | fugir agachado | off | 95% → 100% | 5 → 0 | — | 1,8 | 9,2s |
| Fácil | fugir agachado | on | 70% → 80% | 32 → 20 | — | 3,2 | 3,7s |
| Normal | faca | off | 0% → 100% | 104 → 34 | — | 6,2 | 3,8s |
| Normal | faca | on | 5% → 95% | 103 → 73 | — | 8,0 | 2,6s |
| Normal | pistola | off | 70% → 100% | 90 → 8 | 8,0 (90%) | 2,0 | 0,2s |
| Normal | pistola | on | 75% → 100% | 67 → 3 | 8,0 (90%) | 1,8 | 0,2s |
| Normal | fugir agachado | off | 60% → 75% | 41 → 26 | — | 4,8 | 4,2s |
| Normal | fugir agachado | on | 10% → 10% | 92 → 95 | — | 11,5 | 2,3s |
| Difícil | faca | off | 10% → 65% | 108 → 95 | — | 10,7 | 2,7s |
| Difícil | faca | on | 0% → 20% | 112 → 96 | — | 12,0 | 1,5s |
| Difícil | pistola | off | 25% → 100% | 101 → 19 | 5,0 (100%) | 5,3 | 0,2s |
| Difícil | pistola | on | 25% → 95% | 89 → 23 | 5,0 (100%) | 5,4 | 0,1s |
| Difícil | fugir agachado | off | 45% → 60% | 66 → 41 | — | 7,4 | 2,8s |
| Difícil | fugir agachado | on | 15% → 35% | 103 → 67 | — | 9,7 | 1,6s |

Leitura do "antes": faca era inviável em qualquer dificuldade
(0–20%, dano ~105 = morte), pistola no Normal fechava 70–75%
gastando os 8 tiros e tomando 67–90 de dano, Difícil pistola
25%. No "depois" o bot fecha quase tudo no Fácil/Normal —
teto do bot (ver Limites), não promessa pro aparelho; o que
importa é nenhuma estratégia morta, Difícil claramente pior
na faca/fuga e munição continuando escassa (esgota 90–100%
no Normal/Difícil).
Fuga agachado de lanterna desligada já era o caminho viável e
monotônico (95/60/45%); de lanterna ligada é punida por design
(detecta em ~2s e o grupo intercepta) — desligar pra fugir é a
decisão que o encontro ensina.

### Ajustes (só números/comportamento em ia/ e sistemas/)

Normal mudou (era a base) com justificativa aritmética medida;
multiplicadores de dificuldade intactos e monotônicos:

- **Armas** (`sistemas/inventario.gd`): pistola 42→50 (2 tiros
  neutralizam HP 100; antes 3, e os 8 tiros do Normal nem com
  mira perfeita neutralizavam — só faziam recuar); faca 34→40,
  alcance 1,6→1,9m (bate de fora do alcance do golpe do
  contaminado, 1,7m), cadência 0,55→0,48s; espingarda 95→110
  (1 tiro neutraliza; antes nem isso, com pente de 4).
- **Golpe do contaminado** (`ia/contaminado_ia.gd`):
  `DANO_ATAQUE` 14→12 (~6 golpes pra matar no Normal com
  sangramento vira ~7–8; Fácil ~9–10, Difícil ~5) e cooldown
  do golpe 1,05→1,15s (ciclo 1,82s, respiro contra grupo).
- **Velocidade de perseguição** 2,55+agr·0,65 → 2,42+agr·0,65
  (2,73–2,97 m/s): margem real pra corrida do Marley (3,15,
  após 1,25s) abrir espaço; andando ele continua alcançado.
- **Sangramento** (`sistemas/estado_jogador.gd`): taxa
  0,03·dano/30s → 0,02·dano/24s (um golpe isolado sem tratar
  custava ~14 HP extras, quase outro golpe; agora ~7–8).
- **Ferido grave não reengaja**: HP ≤25% e coragem <0,65 recua
  em vez de voltar a perseguir (antes voltava a 10–20 HP e o
  confronto nunca fechava por recuo); corajoso segue errático.

Testes: ia 109, sistemas 56, core 125 — todos verdes (uma
expectativa atualizada: dano Normal 15,4→13,2).

### Limites (simulação lógica, não sensação no aparelho)

- Plano aberto sem cobertura/parede: pior caso pra furtividade
  e pra quebrar linha de visão (mercado/carros reais ajudam o
  Marley); em compensação o bot kiteia/esquiva/mira melhor que
  um dedo no analógico com câmera atrás das costas — pistola
  "100% dano ~2" é teto do bot, não promessa pro aparelho.
- Pistola assume pickup já feito; a ida ao balcão entre os
  contaminados não é medida. Espingarda não tem pickup no
  mundo ainda, então não entrou como estratégia (só aritmética).
- Ferido sem correr e 0,72× (player.gd, fora desta posse) é a
  espiral de morte dominante depois do 1º golpe; se o playtest
  mostrar frustração, é lá — não nos números da IA.
- Fuga de lanterna ligada no Normal (10%) ficou abaixo do
  Difícil (35%) depois do ajuste: timing emergente de
  detectar/congelar/interceptar, não multiplicador; com 60
  runs no "antes" era 37% vs 50%. Não perseguir isso com
  número sem playtest — a decisão ensinada é desligar.
- `docs/ia-e-sistemas.md` (fora da posse) ainda cita dano
  antigo das armas (34/42/95, 1,6m): atualizar na integração.
