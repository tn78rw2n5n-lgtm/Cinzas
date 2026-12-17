# Capítulo 1 "O Farol" — rota jogável (Frente I, Operação Marley)

Destino reconciliado e **jogável de ponta a ponta**: o Capítulo 1
termina no **Farol** (não Mercado Ultra/quadra). `capitulo1.gd` manda
em etapas/objetivos/diálogos; `gameplay.gd` alimenta eventos físicos,
toca as falas transcritas do roteiro pela fila com intervalos e
executa efeitos (objetivo, lanterna, checkpoint, Kaick, tela).
**Nenhuma fala nova foi inventada**: diálogos com `"completo": false`
(Cenas 4/8/9) tocam só as falas transcritas; as lacunas seguem
marcadas nos dados aguardando o texto do chat de 2026-12-16 21:58.

## Sequência jogável (ordem geográfica construída)

As 20 etapas foram reordenadas no `capitulo1.gd` para o mapa real
(cenas/falas/puzzles do roteiro intactos; `cena` virou referência,
não ordem): escombros → pertences/celular → rádio (Barra; fragmento
agora cita "farol", não "quadra") → recomposição → **placa da
Farolândia caída (8.6, 0.9): objetivo CHEGAR AO FAROL + lanterna no
peito** → porta-ponte sobre o vão → voz da vizinha → resgate →
**escolha moral** (UI: entregar comida+kit+água ou ficar com os
recursos; mochila traz comida+kit pra escolha pesar; custo/flags
persistem no save) → **área comercial/Cena 7**: 4 contaminados com IA
(sentado levanta por proximidade/lanterna; confronto fecha por
neutralização ou fuga) → **limite leste** (passagem física ao lado
dos carros empilhados x=47, verificada por raycast) → avenida do
farol: **viga z17** (escorrega na 1ª vez, firma na 2ª, passa por
baixo), **carro z20,8** (empurrar, capô, atravessar), **corda/tábuas
sobre o Canal 4**, **alambrado tombado z29,6** (abertura), **passagem
estreita 1,3 m z32,5** (mover madeira; concreto cai atrás e sela a
fenda — sem volta físico) → praça do Farol (63,33): vista do farol →
**tiros** (som espacial) e abrigo atrás do carro de cobertura →
**encontro com Kaick** ("É MARLEY? SE FOR, DIGA LOGO! AQUI É
KAIQUE!") → **suprimentos** (comida/kit/água/munição + foto opcional
com diálogo dinâmico) com **Kaick acompanhando** (`decidir_kaick`:
seguir/esperar/explorar/correr/reposicionar) → **saída cooperativa**
(estrutura leste da praça: Marley move, Kaick sustenta, atravessa,
ajuda o Kaick) → despedida com violino → **tela CAPÍTULO 1
CONCLUÍDO / O FAROL / CAPÍTULO 2 / ATALAIA** (desbloqueia o Cap. 2).

Prólogo preservado palavra por palavra (`prologo.gd` intocado);
sequência casa→rádio→porta→vizinha preservada. Save/checkpoint
(core/salvamento) salva também placa, Kaick ativo, suprimentos,
estrutura e concreto sem-volta; retomar restaura a rota. IA e
sistemas (saúde/radiação na área comercial/inventário/ruído) ligados
como na Frente H. Etapas novas do gameplay (ESCOLHA/ROTA/FAROL/
SUPRIMENTOS/COOPERATIVO/DESPEDIDA) entraram no fim do enum: save
antigo continua legível.

## Kaick acompanhando + cooperativo (Frente Y)

Steering sem navmesh pesado (`gameplay.gd`): decisão do
`capitulo1.gd` (`decidir_kaick`: seguir/esperar/explorar/correr com
histerese/catch-up) + corpo sondado no espaço físico — leque de
direções pontuado por progresso + folga (raycasts em duas alturas),
cada passo validado por cast de cápsula (raio 0,34) nos mesmos
colisores que o Marley respeita, deslize tangencial ao bater e
waypoint lateral se ficar preso ~0,85s. Slot de conversa atrás/ao
lado (troca de lado se bloqueado), separação mínima de 1,15 m
(recua se o Marley andar pra cima dele), velocidade casada com a do
Marley (a dele + aproximação proporcional ao atraso; tetos 2,1
andando / 3,65 correndo / 1,15 explorando), inércia de aceleração e
giro. Esperando: olha pro Marley ou pro objetivo (farol/saída) com
varredura lenta; explorando: vai até o suprimento não pego mais
perto. Na fenda da estrutura ele espera na boca e retoma depois.
Catch-up discreto SÓ fora de vista real (frustum da câmera + linha
de visão): destino atrás da câmera, validado livre; visível, ele
corre de verdade — sem teleporte na frente do jogador, mesmo preso.

Cooperativo com estados explícitos (`indo_sustentar` →
`sustentando` → `aguardando` → `atravessando`): a estrutura abre
quando o Kaick chega e sustenta (teto de 2,4 s anti-soft-lock;
preso longe e fora de vista entra discreto no ponto), pra posição
absoluta — repetir interação não repete diálogo/timer/empurrão.
Marley que atravessa e sai da zona encontra o Kaick aguardando na
boca, olhando pra ele; a ajuda vale perto da estrutura ou do Kaick.
Ao ajudar, o Kaick atravessa contornando a estrutura aberta pelo
lado do Marley (waypoints + steering) e assenta ao lado dele.
Suprimentos: repetir coleta não duplica item/contagem/diálogo;
diálogo opcional com a fila principal ocupada fica pendente e toca
depois da fala + intervalo, com o Kaick por perto — não atropela
nem se perde. Encontro com guarda anti-duplicação e retomada pelo
próximo evento.

Restore em qualquer etapa pós-Kaick: Kaick ao lado do Marley em
ponto livre validado (anel de candidatos; `kaick_pos` salva só vale
se livre e perto), ou no ponto roteirizado do cooperativo
(sustentando/aguardando, estrutura aberta sem depender de timer);
no FAROL volta ao ponto da revelação e o encontro retoma.
`kaick_coop`/`kaick_pos`/`kaick_correndo` são campos opcionais:
save antigo restaura igual e build antiga ignora as chaves novas.

## Lacunas e limites honestos

1. Falas completas das Cenas 4, 8 e 9 seguem em lacuna marcada
   (`completo: false`) — colar o chat de 2026-12-16 21:58.
2. Puzzles da avenida são interações físicas + zonas sobre os props
   construídos (viga/carro/corda/alambrado/fenda); não há animação
   nova de escorar/empurrar/subir na corda — corpo usa o existente.
3. Kaick não tem corpo físico próprio nem navmesh: o steering
   respeita os colisores físicos do mundo (os mesmos do Marley);
   props só-visuais sem colisão (ex.: bancos de malha fundida da
   praça) não bloqueiam ninguém, nem ele. Sem animação nova de
   sustentar/empurrar — corpo usa locomoção/idle existentes.
4. Vizinha continua sendo a Dona Marta do jogo (roteiro não nomeia).
5. Desempenho/FPS só o iPhone 13 confirma.

## Teste headless

Playthrough completo simulado (Godot 4.3 headless, harness fora do
repo): prólogo pulado → escombros → pertences → placa/lanterna/
objetivo → porta-ponte → voz/resgate → escolha AJUDAR (custo saiu,
flag persiste) → contaminados (sentado levantou pela IA, fuga pelo
limite leste) → viga/carro/corda/alambrado/estreita (concreto
selou) → tiros/abrigo → Kaick revelado e seguindo → suprimentos →
cooperativo → tela → concluído → save/restore. Ver relatório da
Frente I para a contagem exata; zero SCRIPT ERROR é o critério.

### Métricas Frente Y (2026-12-17, headless)

Harness `docs/ferramentas/qa_kaick.tscn`: **80 passaram, 0 falharam,
0 SCRIPT ERROR**. Playthrough existente nos dois ramos da escolha
moral (ajudar/recusar, prólogo pulado): **60/60 cada, 0 SCRIPT
ERROR**.

- Seguir andando: distância final 2,40 m, mínima 2,20 m, caminho do
  Kaick 8,4 m, penetrações 0.
- Correr: distância ao fim da corrida 5,81 m, final 2,41 m,
  velocidade máxima do Kaick 3,65 m/s, penetrações 0.
- Contorno de carro rotacionado: reencontro a 2,34 m, desvio lateral
  2,51 m, caminho 10,9 m, preso máximo 0,03 s, penetrações 0.
- Parede com vão: reencontro a 2,25 m, caminho 25,8 m, preso máximo
  2,52 s, penetrações 0 (rota local em grade quando o steering não
  progride).
- Separação: mínima 0,90 m quando o Marley anda pra cima dele;
  assenta na distância de conversa.
- Explorar/esperar e retomar, espera na fenda estreita, catch-up só
  fora de vista (visível longe: nenhum reposicionamento, passo
  máximo 0,122 m), suprimentos sem duplicar, diálogo opcional após
  a fila principal, cooperativo completo com repetição/sair da
  zona/voltar/ajudar, restores pós-Kaick (SUPRIMENTOS save antigo,
  `kaick_pos` inválida, COOPERATIVO sustentando/aguardando,
  DESPEDIDA, FAROL) — todos aprovados no harness.

Limites: rota local é grade curta calculada só quando preso/sem
progresso (não é navmesh do mapa); custo de planejamento e FPS só
o iPhone 13/Xogot confirma. Nenhuma fala nova foi criada.

## Ritmo/pacing (Frente BX, 2026-12-17)

Auditoria medida a partir do código (fórmulas reais da fila de
falas + coordenadas dos marcos; andar 1,45 m/s, correr 3,15 m/s
com trava de 1,25 s, ferido 1,04 m/s sem correr até o resgate).
Nenhuma fala inventada/cortada; intervalos reais entre falas
intactos. Ajustes só de tempos/gatilhos em `gameplay.gd`
(`capitulo1.gd` intocado).

### Achado principal: diálogo do capítulo ~2x o padrão do prólogo

`_tocar_dialogo_cap` segurava cada linha `2,4 + len*0,055`
(piso 2,6 s, teto 5,2 s) — linha curta e rubrica de cena
ficavam ~2x o tempo de leitura do prólogo, e a fila empilhava
legenda velha dentro de cutscene travada. Nova conta: fala
`clamp(0,8 + len/18, 1,3, 3,8)`, rubrica/som
`clamp(0,9 + len/50, 1,1, 2,2)` e rubrica pura sem o piso de
`duracao_legenda` em `_exibicao_fala` ("[rádio] AMARIC:" mantém
o piso). Tempo de fila por diálogo (exibição + intervalos):

| diálogo | antes | depois | diálogo | antes | depois |
|---|---|---|---|---|---|
| cena2_placa | 21,2 s | 10,5 s | cena7_pos | 22,5 s | 12,7 s |
| cena4_voz | 28,0 s | 15,1 s | cena8_tiros | 12,6 s | 5,9 s |
| cena4_resgate+pos | 28,3 s | 17,8 s | cena8_reconhecimento | 31,4 s | 17,9 s |
| cena4_escolha (ajudar/recusar) | 9,6/12,0 s | 5,3/5,9 s | cena8_abraco | 10,5 s | 5,6 s |
| cena3_viga / cena3_carro | 13,1/14,9 s | 6,6/7,2 s | cena9_foto / cena9_dinamico | 12,0/8,1 s | 7,0/4,9 s |
| cena5_corda / cena5_estreita | 9,2/9,3 s | 4,6/4,8 s | cena10_cooperativo | 14,8 s | 8,6 s |
| cena6_farol | 12,6 s | 6,7 s | cena10_despedida | 19,0 s | 10,2 s |
| cena7_encontro / confronto | 17,6/12,7 s | 9,2/6,5 s | rádio / recomposição (gameplay) | 32,4/28,4 s | idem |

### Atropelos de timer fixo corrigidos (agora pela fila real)

`_tempo_dialogo_cap(id)` mede a fila do diálogo; os timers de
encenação agendam por ele, então as falas completas das lacunas
(Cenas 4/8/9), quando coladas, mantêm o respiro sozinhas:

- **Vista do Farol → tiros**: o fixo de 5 s atirava com "Tomara
  que tenha alguém…" na tela e trocava o objetivo no meio da
  fala. Agora espera a cena6 acabar (−0,2 s entra no intervalo
  final, não na fala).
- **Encontro com Kaick**: o fixo de 16 s disparava o abraço com
  o reconhecimento ainda tocando e fechava o encontro antes da
  última fala do abraço — objetivo de suprimentos atropelava o
  reencontro. Agora abraço entra no fim do reconhecimento
  (cutscene mantida) e o fechamento espera o abraço + 0,8 s de
  respiro.
- **Despedida → tela**: o fixo de 9 s cobria "Tem que ter,
  mano." e a rubrica final. Agora tela em fila da despedida
  + 0,5 s de violino sozinho.

### Objetivo sempre claro (sem HUD exagerado)

`_cap_evento` reaplicava "CHEGAR AO FAROL" a **todo** evento do
capítulo, apagando a orientação específica da etapa (ex.: o
primeiro contaminado levantar trocava o objetivo do confronto
pelo geral no meio da briga). Agora o objetivo geral só entra
quando a etapa o muda (efeito `objetivo:`, a placa); as
orientações curtas por etapa (porta/vão/voz/escolha/avenida/
viga/carro/corda/fenda/tiros/suprimentos/saída/ajudar Kaick)
persistem até a próxima. Sem marcador brilhante novo.

### Travessias e duração estimada (premissa explícita)

Rota em reta entre marcos: **124 m** (casa → placa/porta 22 m →
vão → Marta 15 m → mercado/contaminados 22 m → fuga leste →
viga 18 m → puzzles da avenida z15,6→34,3 ≈ 25 m → praça →
saída). Caminho real com desvios/obstáculos ≈ ×1,25. Andando
puro seria ~85 s de travessia; o capítulo é diálogo, puzzle e
confronto, não distância.

| trecho | direto (1ª vez, sem pular) | explorando |
|---|---|---|
| escombros + pertences (ferido, 3 itens) | ~1,0 min | + foto/loot da casa ~1,5 min |
| rádio + recomposição (travados) | ~1,2 min | idem |
| placa + porta + ponte | ~0,8 min | + farmácia (desvio z13,5) ~1,3 min |
| voz + resgate + escolha moral | ~1,0 min | idem (decisão sem pressa) |
| contaminados (fuga leste) | ~1,2 min | neutralizar + pistola/loot mercado + espingarda (desvio ~20 m) + posto: 4–6 min |
| puzzles da avenida (viga→fenda) | ~1,5 min | + kit da avenida/pausas ~2 min |
| vista do Farol + tiros + encontro Kaick | ~0,8 min | idem |
| suprimentos (mín. 3 / todos + foto + dinâmico) | ~0,7 min | 2–3 min |
| cooperativo + despedida + tela | ~0,6 min | idem |
| **total Capítulo 1** (prólogo fora: +6m37) | **~9 min fluente; 13–18 min primeira vez** (procurar sem marcador, errar puzzle/confronto) | **~22–35 min** |

**Honestidade sobre a meta de ~1h30**: ela é direção, não
promessa — e hoje está longe. O mapa jogável tem 124 m de rota;
mesmo explorando tudo (loot, espingarda, foto, suprimentos) o
capítulo fecha em ~1/3 da meta. As falas completas das lacunas
(Cenas 4/8/9) somam poucos minutos. Chegar perto de 1h30 pede
conteúdo novo (áreas/interiores/exploração/diálogo), não espera
artificial — inflar timer ou segurar legenda seria trecho morto
disfarçado, e esta frente removeu justamente isso.

### Respiros e checkpoints (verificados, sem ajuste)

- Pós-escolha moral: diálogo do ramo (5,3/5,9 s) toca andando;
  o gatilho dos contaminados (x>27, 4 m da Marta) acorda a área
  com ~1,5–2,5 s da última fala ainda na fila — sem atropelo de
  legenda (a cena7 entra atrás na fila) e o sentado só levanta
  por proximidade/lanterna. Mantido (mover o gatilho quebraria
  o respiro de outro jeito: área acordando tarde demais).
- Pós-encontro: suprimentos é exploração livre com Kaick, saída
  só após 3 itens, foto opcional não conta — respiro real antes
  do cooperativo. Pós-confronto: cena7_pos (12,7 s) cobre a
  travessia até a viga andando; correndo, sobra fila atrás do
  diálogo da viga, sem travar controle.
- Checkpoint justo antes de cada risco: pós-escolha (antes dos
  contaminados; morte volta à Marta, ~13 m de retorno), início
  da rota e a cada puzzle da avenida (viga/carro/corda/fenda),
  concreto sem-volta (antes dos tiros), abrigo (antes do
  encontro), suprimentos e cooperativo. Sem checkpoint só em
  trechos curtos sem risco (caminho_rua, vizinha_voz,
  ultimo_obstaculo, contaminados_pos, despedida).
- Lacuna de ritmo registrada, sem mexer: `cena1_escombros`,
  `cena1_rua` e `cena3_rua` existem nos dados mas o gameplay
  não as toca (usa falas próprias equivalentes nos escombros/
  pertences). Ligá-las empilharia fila sobre rádio/porta;
  decidir com o usuário se entram e onde.

### Testes (Frente BX)

HOME isolado fora de /tmp, progresso preservado pela guarda:
playthrough ajudar **60/60**, recusar **60/60**, qa_kaick
**80/80**, 0 SCRIPT ERROR nos três.
