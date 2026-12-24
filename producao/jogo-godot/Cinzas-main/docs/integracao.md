# Integração gameplay + áudio + luz — Frente H (Operação Marley)

Liga de verdade o que as frentes anteriores deixaram pronto, sem mudar
a sequência jogável, o prólogo (palavra por palavra, intervalos
intactos — `prologo.gd` não foi tocado) nem as falas existentes.
Kaick continua gritando **"É MARLEY? SE FOR, DIGA LOGO! AQUI É
KAIQUE!"** (capitulo1.gd). Arquivos: `scripts/gameplay.gd`,
`scripts/audio_sintetico.gd` (adições), este documento.

## O que ligou

### IA dos contaminados (×4, área comercial)
- Quatro `contaminado_no.gd` com corpo visual filho e `GrupoAlerta`
  compartilhado na frente do Mercado Ultra: o primeiro **sentado**
  (Cena 7), dois em patrulha curta, um em repouso; agressividades
  0,48–0,84, seeds próprias. Nascem dormentes (invisíveis, sem
  processar) e acordam no mesmo gatilho de suspense de antes
  (etapa MERCADO, x > 27, mesmas falas) — o vulto roteirizado saiu.
- **Ataque → saúde**: `ataque_acertou` → `receber_ataque_contaminado`
  (dano + contaminação), som de impacto/dano, Marley mancando, HUD.
- **Ruído do player → IA**: `passo_dado` (superfície/velocidade/
  agachado/correndo), pouso e escalada viram ruído do sistema de
  furtividade e chegam aos 4 via `ruido_emitido`; interações
  (empurrar escombro, porta) também emitem ruído.
- **Ambiente luz/lanterna**: `definir_ambiente(luz_da_área, lanterna)`
  por frame; a lanterna de peito acende ao fim do resgate ("tem uns
  barulhos à noite") — SpotLight quente sem sombra (orçamento) que
  ajuda a ver e denuncia o Marley: sentado levanta com luz no rosto.
- Corpo reage ao estado: `velocidade_visual` da velocidade real,
  sentado só em repouso sentado, neutralizado cai de joelhos (sem
  presumir morte) e desliga. Sons espaciais de alerta/ataque/ferido
  com respiro por indivíduo; camada de tensão sob perseguição.
- **Bug encontrado fora da posse**: em `contaminado_no.gd`,
  `query.exclude.append(...)` não escreve de volta na propriedade —
  o raio de visão sempre batia no Marley e a IA nunca enxergava.
  Contorno pela API pública (`definir_provedor_contexto`) com o
  exclude numa atribuição só; correção na origem é de 1 linha.

### Sistemas no loop + HUD por sinais
- `capitulo1.sistemas_jogador()` vira o estado vivo: saúde e
  inventário atualizam por frame; radiação pelo capítulo (delega pra
  `radiacao.gd`, nível em sincronia, sem contar em dobro). Área
  comercial irradia 0,6/s (roteiro); fora dela, ar limpo.
- Pegar faca equipa a faca; garrafa vira água no inventário real.
- Interação: registro do sistema escolhe o item (distância/frente);
  a etapa decide o que está habilitado. Perto de contaminado com arma
  equipada, o mesmo botão vira **golpear/atirar** (faca silenciosa
  1,6 m; pistola/espingarda por alcance/arco + ruído do tiro que
  chama o bairro — prontas pra quando houver pickup).
- HUD discreto por sinais: ferimento/faixa de contaminação anexados
  ao objetivo (`[machucado]`, `[exposto à radiação]`...), sem barra
  gigante. Morte volta ao último checkpoint com fade.

### Save/checkpoint + FSM
- `core/salvamento.gd` em `user://progresso.json` (atômico + backup
  + checksum): etapa, posição/rotação, pertences, porta/ponte,
  encontro, lanterna, objetivo, capítulo e sistemas. Salva ao fim do
  prólogo, na recomposição, no resgate e no fim; pausa tem **Salvar
  checkpoint** e **Reiniciar do zero**. Abrir o jogo com checkpoint
  válido retoma de onde parou (sem replay do prólogo).
- Etapas do gameplay na FSM do core (`maquina_estados.gd`): fluxo
  declarado, transição fora da sequência avisa e ressincroniza em
  vez de travar ou passar calada.
- Acoplamento: referências cacheadas (`_corpo_marley`, `_rig`) e
  chamadas diretas no lugar de `.call("...")` — acessos dinâmicos
  (`.call(`/`.set(`/`has_method`) de **75 → 58** mesmo com ~670
  linhas de integração novas. Preloads novos: contaminado_no,
  grupo_alerta, maquina_estados, salvamento.

### Áudio
- Ambiente por era/área, crossfade, ducking e anti-vazamento entre
  eras já existiam (cidade viva); a integração garante a parada de
  TV/jantar/camada/extra/espaciais na troca de era e estende o
  ducking pro extra/camada (ataque rápido, volta lenta).
- **Espacial**: pool de 8 `AudioStreamPlayer3D` (atenuação inversa,
  teto 34 m) — contaminado, tiro, impacto e interação soam de onde
  acontecem. Passos por material continuam do player
  (`passo_superficie`), sem duplicar.
- Sons novos sintetizados e cacheados: pegar, empurrar escombro,
  porta de madeira, faca, impacto, tiros, recarga, contaminado
  alerta/ataque/ferido, dano do Marley (respiração, sem voz fingida),
  clique da lanterna, nota de checkpoint (família do violino).
  Pré-aquecidos no fim do prólogo. **Violino do menu intacto.**

### Luz/atmosfera
- Era antes quente/viva e depois tensa já vinham do mundo; o
  grading do pós-bomba foi alinhado ao menu (saturação 0,85,
  contraste 1,06 vs 0,85/1,08 do menu) pra transição não mudar de
  filme. Exposição adaptativa interior/exterior continua do mundo.
- Luz de preenchimento quente e fraca acompanha o Marley no
  pós-bomba (casa 0,55 / mercado 0,45 / rua 0,30 / canal 0,22, com
  transição suave): rosto não apaga em interior nem contraluz.
  Lanterna e preenchimento são isentos da otimização
  (`otim_isento`) — luz de narrativa não some por setor.

## Testes headless (Godot 4.3, harness temporário fora do repo)

56/56 PASS, zero erro de script: prólogo 136 passos / 397 s /
intervalo mínimo 0,35 s; fala do Kaick; 15 sons sintetizados;
sequência completa escombros → pertences → rádio → recompor → porta
→ ponte → voz → resgate → mercado; faca equipada/água no inventário;
lanterna; encontro ×4; radiação subindo na área comercial; IA
reagindo a **visão/lanterna** (sentado levanta e persegue) e a
**ruído** (patrulha investiga); ataque derrubando HP e contaminando;
faca ferindo contaminado; som espacial; ducking; grading 0,85;
save/load restaurando etapa/posição/inventário/encontro/FSM.
Regressão: IA+sistemas 51/51, core 78/78.

## Limites honestos
- Sem pickup de pistola/espingarda/máscara/kit no mundo ainda — o
  disparo/recarga/ruído estão ligados e testáveis, falta o item.
- Animação do contaminado é locomoção + postura (curvado/sentado/
  joelhos); telegraph de ataque ainda não tem animação própria.
- Contaminados fora do LOD dinâmico (corpo médio fixo): dormentes
  longe da câmera, custo previsível pros 4.
- Checkpoint retoma direto na etapa salva; menu ainda não tem
  "Continuar/Novo jogo" (reiniciar do zero fica na pausa).
- Destino continua Mercado Ultra nesta sequência; a reconciliação
  pro Farol (placa, escolha moral, Kaick em cena) é a rodada do
  capítulo — sistemas/IA/save já estão prontos pra ela.

---

# Integração gameplay total — Frente AQ (2026-12-17)

Posse: `scripts/gameplay.gd` + esta seção. Nada publicado. Liga as
pendências documentadas das frentes Z/AK, AE, AB, AC, AF+AN e AM sem
mudar falas, intervalos, sequência nem formato de save (chaves
existentes: `pickups_pegos`, necessidades opcionais da AF).

## 1. Atmosfera (Z/AK) — ligado
`_aplicar_grading_depois()` esvaziado (só comentário + `pass`): o
perfil `visual.aplicar_atmosfera` do mundo não é mais sobrescrito.
Medido no gameplay pós-prólogo (Média): saturação **0,87**, contraste
**1,05**, glow **0,22**, fog ligado — valores do perfil "depois".

## 2. IA (AE) — ligado
`_contexto_contaminado` passa `vel_alvo` (vetor XZ do Marley),
`frente_alvo` (`global_transform.basis.z` real — lanterna de costas
não ofusca) e `esconderijos` (6 pontos de cobertura real da área
comercial: interior do mercado ×3, carro queimado, calçada da
máscara, esquina leste). Cenário AJ `ia` confirma as chaves no ctx
do gameplay; lanterna rosto/costas 0,51m × 1,69m de avanço em 0,6s.

## 3. Voz (AB) — ligado
`criar_voz_dialogo` no `_montar_audio` + `definir_qualidade` na
criação e em `_ao_mudar_qualidade`. `tocar_voz` em cada passo do
prólogo (duração da legenda; emoção do `expr_*` do passo quando há)
e em cada fala do gameplay (duração = max(roteiro, leitura)).
WhatsApp/TV/rubrica recusam dentro do sistema (medido: WhatsApp não
incrementa `falas_tocadas`). `parar_voz` ao pular cutscene, ao
preparar pós-prólogo (pular/fim/restore) e na morte. Próxima fala é
pré-aquecida no intervalo (prólogo e fila de falas; cache 1→2 medido
no harness AQ). A voz termina antes da legenda sair (desenho AB):
não vaza pro intervalo nem atropela legenda; ducking segue do
gameplay. Timbre/inteligibilidade só o aparelho julga — é
vocalização provisória, não dublagem.

## 4. Pausa (AC) — ligado
Painel 480×648 em (-240,-324) (offsets medidos; aberta mantém
480×648), `criar_painel_acessibilidade(true, false, true)` — nota
"Vale já e fica salvo." — e runtime de verdade:
`Config.dificuldade_mudou` → `_jog.aplicar_dificuldade` + cada
contaminado `ia.definir_dificuldade` (conexão única; medido
Normal→Difícil→Normal valendo já nos dois). A lista da pausa virou
rolável (mesmo desenho das Opções da AL) pra caber acessibilidade +
sobrevivência sem encolher toque nem estourar a tela.

## 5. Sistemas (AF+AN) — ligado
- Ataque de contaminado: `receber_ataque_contaminado(dano, true)` —
  golpe ≥8 abre sangramento (medido: dano 12 → taxa 0,36 hp/s).
- Multiplicadores 5×/s em `_atualizar_sistemas`:
  sintomas×carga×necessidades → `definir_multiplicadores_sistemas`,
  **sem ferimento** (divide fora `saude.velocidade_mult/mira_mult`;
  tremor é só o de sintomas — decisão AN, `player.ferido` já cobra
  0,72). Medido em contaminação crítica + ferido grave: velocidade
  alvo 0,850 (com ferimento seria 0,782), mira 0,68, tremor 0,60.
- Necessidades ativadas e decaindo no loop (sede 100→98 em 60s;
  penalidade só <25, com aviso único de fome/sede; valores do save
  preservados no restore).
- `dispersao_mira_rad` no `_golpear` (base 0,02 pistola / 0,045
  espingarda; faca corpo a corpo sem desvio; sorteio dentro do raio
  gira a frente antes do teste de arco).
- Usos graduais + crafting **na pausa** (UI existente, sem tela
  nova): grade Kit/Comer/Beber água/Bandagem/Fabricar bandagem/
  Fabricar kit com contagem real, resultado/motivo em linha própria
  e fome/sede lidos ao abrir. Medido: pano+álcool→2 bandagens,
  bandagem estanca, kit_incompleto+álcool→kit, kit cura ao longo do
  tempo (HP 37,2 → imediato 37,2 → +6s 62,1), comer/beber consomem
  e agendam. Espelho narrativo do capítulo acompanha (usar debita,
  fabricar kit credita) pra escolha moral não dessincronizar.
- Sinais novos → HUD existente (toast `mostrar_aviso`, sem barra
  nova): `sangramento_mudou`, `sintomas_mudaram` por faixa,
  `peso_mudou` só na travessia pra sobrecarga, `efeito_interrompido`,
  `item_usado` com som.

## 6. Loot (AK) — ligado
Os 8 pontos do grupo `loot_sobrevivencia`/`mundo.loot_sobrevivencia`
registrados no mesmo `_pickups` (11 com máscara/pistola/kit): botão
existente coleta, some da cena, entra no inventário real, persiste
em `pickups_pegos`, restore marca pego/invisível sem duplicar e
pegar de novo é recusado (tudo medido). Mochila cheia **não** consome
o ponto. Aviso discreto ensina a receita (pausa). Loot da casa não
compete com escombros/pertences (álcool a 1,2m da garrafa roubava o
botão — gate por etapa; continua coletável do rádio em diante).

## 7. Prólogo (AM) — ligado
Renovação do `digitar` a cada 2,6s só em passo de responder (ação do
passo declara `anim:marley:digitar`); no passo de "ler"
(`whats_recebe`/`gesto:celular`) não renova mais sobre a alternância
ler/digitar. Medido nos dois tipos de passo. Falas/intervalos
intactos (playthrough prólogo inteiro verde).

## Correção extra na posse (playthrough)
Pertence colado (<1,7m) não some do botão só por estar de costas
(fallback no ramo PERTENCES quando o candidato por frente vem
vazio). Sem isso o playthrough ajudar+prólogo inteiro falhava em
12/27 — **falha pré-existente idêntica** com o gameplay anterior à
AQ (conferido por troca de arquivo); com o fallback, 62/62.

## Testes (Godot 4.3 headless, 0 SCRIPT ERROR em todos)
- Harness AQ temporário (apagado após rodar): **40/40** — atmosfera,
  ctx IA, pausa/tamanho/nota, dificuldade runtime, sangramento,
  multiplicadores sem ferimento, dispersão, necessidades, crafting,
  usos graduais, loot coleta/save/restore, voz toca/WhatsApp
  recusa/pré-aquece/para ao pular, digitar ler×responder.
- Playthrough ajudar + prólogo inteiro: **62/62**; recusar + pular:
  **60/60**.
- Cenários AJ: atmosfera **36/36**, ia **11/11**, dificuldade
  **19/19**, kaick **4/7** — as 3 falhas do kaick (dist_final 3,99)
  são **pré-existentes idênticas** com o gameplay anterior à AQ
  (conferido por troca de arquivo; fora desta posse).
- `qa_kaick`: **76/80** (correr/restore cooperativo — mesma raiz
  pré-existente do cenário kaick, não tocada aqui).
- `progresso.json` e `configuracoes.json` preservados/restaurados
  por fora (md5 do save idêntico ao inicial).

## Limites honestos
- Voz é vocalização sintética provisória; custo de síntese no
  iPhone 13 não medido (pré-aquecimento no intervalo mitiga).
- Fome/sede sem barra própria: leitura na pausa + aviso no fundo.
- Pausa rolável: sobrevivência fica abaixo da dobra em 720p —
  decisão pra manter 480×648 e toque ≥56px; veredito é do aparelho.
- Bug fora da posse visto no harness: `hud._rolar_whatsapp` acessa
  `get_tree()` com a cena liberada (SCRIPT ERROR ao liberar gameplay
  logo após fala de WhatsApp) — dono é `hud.gd`, não corrigido aqui.

---

# Coordenadas praça no gameplay — Frente BB (2026-12-17)

Posse: `scripts/gameplay.gd`, esta seção. Nada publicado. Tabela da
Frente AR (`docs/cenario.md`) aplicada exatamente, conferida na doc:
carro de cobertura (59,9; 0; 36,6) rot Y 45° + centro do gatilho
`rota_abrigo` no mesmo ponto; água (57,2; 0,35; 38,6); kit
(65,2; 0,35; 35,6); munição (63,2; 0,3; 35,9);
`ESTRUTURA_X_ABERTA` 68,4 → 69,0; waypoint Kaick da travessia
(67,9; 0; 30,0)/(67,9; 0; 36,0). Comida/foto/Kaick revelação
(65,5; 36,5)/sustentar (65,95; 33)/estrutura fechada 66,8 sem
mudança, como a tabela manda.

## Kaick: causas medidas e correções na raiz (gameplay)

Antes (geografia AR já no mundo, coordenadas velhas no gameplay):
AJ `kaick` **4/7** (dist_final 3,99 — idêntico ao registrado pela
AQ), `qa_kaick` **77/80** (3 falhas do cenário correr). Depois das
coordenadas + correções abaixo: AJ `kaick` **7/7** (seguir 1,98,
parado explorando, retomada 2,97, restore 4,19), playthrough
ajudar+prólogo inteiro **62/62** e recusar+pular **60/60**,
`qa_kaick` **75/80**, 0 SCRIPT ERROR em todos.

Correções (sem afrouxar teste, sem teleporte visível novo):

1. **Slot impossível devolvido como alvo**: Marley encostado em
   prédio/parede punha o slot de conversa dentro da geometria e
   `_kaick_alvo_seguir` devolvia o slot mesmo assim — Kaick
   empurrava a face sem assentar (raiz do AJ 4/7: Marley atravessa
   o prédio desabado, slot dentro dele). Agora, slot e candidato
   bloqueados caem pra ponto livre do anel ao redor do Marley
   (raios 1,7–3,1) mais próximo do slot.
2. **"Preso" nunca acumulava encostado**: a detecção usava o desejo
   pós-empurrão de contato, que o empurrão cancelava (desejada
   0,49 < limiar 0,8 com o Kaick congelado na saída norte da
   fenda, medido) — sem preso, sem rota/desvio, congelado pra
   sempre. Preso/progresso agora medem intenção
   (`vel_max > 0 e dist_alvo > parar + 0,25`).
3. **Travessia cooperativa pelo vão do portão**: waypoint lateral
   novo (67,9; 30/36) fica a leste do muro da saída (x=66,8, AR);
   diagonal direta cruzava o muro. Waypoints agora
   (66,1; 33) → (67,9; 33) → (67,9; z_lado), e a separação no
   modo `atravessando` é 0,8 (1,15 barrava a passagem perto do
   Marley no portão). Cooperativo termina (67,97; 35,31), pen=0.
4. **Separação fora dos modos roteirizados**: sustentando/
   aguardando/indo_sustentar com separação 0 — Marley fica a
   0,85 m do ponto de sustentar por desenho e a separação
   empurrava o Kaick pra fora do ponto (restore COOPERATIVO
   intermitente).

## Falhas restantes do qa_kaick (medidas, fora do gameplay legítimo)

- **correr (4)**: o cenário coloca o Kaick em (52,0; 40,8) e o
  Marley correndo em z=40 até x=68 — com a face norte do aterro
  recuada pra z=40,4 (AR), o Kaick **nasce 0,4 m dentro do
  `AterroPracaNorte`** (pen=12 amostras, classe 4) e a faixa
  z≈39–40 tem academia/bebedouro/bicicletário no caminho do slot.
  Ele sai do aterro e contorna, mas dist_fim=11,93/dist_final=4,49
  e o catch-up discreto fora de vista conta como velocidade
  231 no amostrador. Sem teleporte visível não há como zerar a
  penetração de quem já nasce dentro; corrigir é atualizar a
  colocação do cenário (dono do `qa_kaick.gd`) pra faixa livre
  pós-AR — não afrouxei o teste nem a posse permitia editá-lo.
- **restore SUPRIMENTOS acompanhamento (1)**: Marley anda
  (63; 36) → (58; 36) em linha reta atravessando o carro de
  cobertura novo (59,9; 36,6, diagonal); Kaick fica no bolsão
  NE entre carro, plinto do farol e caixas de suprimento — A*
  fecha só 76 células sem achar saída com cápsula cheia, e a
  rota pelo norte (quando acha, com grade fina testada e
  revertida por regredir parede) não cabe no tempo do cenário.
  Em jogo real o Marley contorna o carro e o Kaick acompanha
  (playthrough 62/62 + 60/60 com o encontro completo).

`progresso.json` preservado: backup antes, md5 idêntico ao
inicial no fim (testes finais com HOME isolado; `/tmp` cheio de
outras frentes derrubou logs no meio — ambiente, não código).

---

# Explosão sem duck — Frente BI (2026-12-17)

Posse: `scripts/gameplay.gd`, esta nota. Nada publicado. Pendência
da Frente BE (`docs/audio.md`) fechada: a explosão do prólogo
tocava pelo `_tocar_extra` sob o duck de diálogo (0,45 = −6,9 dB)
e o passo está em legenda no estrondo, então soava RMS ≈ −25 /
pico ≈ 0,36 em vez dos −18,1 / 0,79 medidos a −1 dB.

Correção só no gameplay, sem mudar a mix dos demais:
`_tocar_extra(stream, db, sem_duck=false)` ganhou o parâmetro de
isenção e a flag `_extra_sem_duck` (só pro som extra atual). A
ação `"explosao"` chama `_tocar_extra(Audio.explosao(), -1.0, true)`;
o `_process` mantém `_extra_db` puro enquanto a isenção vale (sem
isso o duck reaplicado por frame derrubaria de novo). O próximo
extra sem o parâmetro volta ao duck normal e, ao parar de tocar, a
isenção cai sozinha — nada vaza pra fala seguinte. Nenhum outro
som do mesmo caminho é impacto maior equivalente (risada, celular,
TV, sirene, rádio, violino seguem duckados; tiro/impacto são
espaciais, fora deste caminho), então só a explosão foi isentada.

Prova headless (Godot 4.3, harness temporário apagado após rodar,
HOME isolado): **11/11 PASS, 0 SCRIPT ERROR** — com duck assentado
em 0,45 (−6,936 dB) e legenda na tela, a ação real `"explosao"`
toca a **−1,000 dB** e mantém −1,000 nos frames seguintes (com
duck seria −7,936); RMS efetivo **−18,08 dBFS / pico 0,793**
(stream 0,1400/0,8898 × −1 dB), contra −25,01 dBFS / 0,357 no
contrafactual duckado — bate com a medição da BE. Camada segue
duckada (−8 → −14,936), o extra seguinte (risada −15) volta ao
duck (−21,936 e mantém nos frames) e a isenção cai ao parar.
Playthrough ajudar + prólogo inteiro: **62/62, 0 SCRIPT ERROR**
(só o `Parameter "m" is null` do renderer dummy, baseline).
`progresso.json` preservado: backup antes, md5 idêntico ao
inicial no fim (testes com HOME isolado).

---

# Espingarda pickup + armas na mão — Frente BO (2026-12-17)

Posse: `scripts/gameplay.gd`, esta nota. Nada publicado. Fecha o
limite documentado "espingarda sem pickup na rota" e liga as
animações de arma que existiam sem uso.

## Pickup: fundo do Mercado Ultra (41,9; 0,09; -15,15)
Espingarda deitada junto à parede do fundo, atrás das gôndolas,
~9 m da entrada, modelo próprio (cano/tubo/bomba/coronha de
madeira), sem colisão nem marcador, oculta no prólogo, coletada
pelo botão existente ("Pegar a espingarda"), persistida em
`pickups_pegos` e restaurada pega/invisível sem duplicar (pegar
de novo é recusado). Escolha de local: nos suprimentos do Farol
seria recompensa morta (nenhum combate depois do encontro com
Kaick); no fundo do mercado é opcional fora do caminho crítico
(a rota passa na frente, rumo ao farol) com risco real — a Cena 7
já acordou (gatilho x > 27) e o interior irradia. Não trivializa
a Cena 7: quem chega lá já se expôs aos 4 contaminados, o botão
de atirar só aparece com contaminado a <2,1 m, cadência 1,1 s,
recarga 2,6 s vulnerável e cada tiro (ruído 62 m) chama o bairro.

## Balanceamento (escassez preservada)
Base 5 cartuchos escalada pela dificuldade
(`quantidade_recurso`): **Fácil 8** (pente 4 + reserva 4),
**Normal 5** (4 + 1), **Difícil 3** (pente nem enche, reserva 0).
Pegar equipa e já recarrega (sem botão de equipar/recarregar,
como a pistola); aviso de UI (sem fala nova inventada): "poucos
cartuchos, cada tiro chama o bairro". HUD arma/munição existente
reflete por sinais; tiro/ruído/IA já ligados (110 de dano
neutraliza em 1 tiro a curta distância — BF).

## Armas na mão + animações
Prop de cada arma equipável (faca/pistola/espingarda, mesmo
modelo do pickup) preso ao osso `pulso_d` via `BoneAttachment3D`,
visível só o da equipada e fora do prólogo; sincroniza por
`arma_trocada`, na troca de etapa, no restore e 1x/s no loop
(recria o anexo quando o rebuild de LOD/era do corpo libera a
raiz antiga). `trocar_equipamento` toca ao equipar (faca/trocas);
`recarregar` toca em toda recarga, esticada pra duração real
(pistola 1,6 s, espingarda 2,6 s); no pickup de pistola/
espingarda a recarga assume o corpo pelo crossfade. Cutscene e
prólogo nunca são atropelados. Bônus na posse: restore com pente
vazio e reserva recarrega sozinho (checkpoint salvo no meio da
recarga não deixa arma morta — vale também pra pistola).

## Testes (Godot 4.3 headless, HOME isolado, 0 SCRIPT ERROR)
Harness BO temporário (apagado após rodar): **33/33** — munição
por dificuldade (8/5/3 com pente/reserva certos), pickup
oculto no prólogo/visível depois, botão oferece
`pickup:espingarda` no local, pegar equipa + some + anima
recarregar + prop na mão, HUD 4/1, pegar de novo recusado, tiro
consome + ruído `tiro_espingarda` 62 m + neutraliza, pente zera
→ recarga automática animada → 1/0, prop recriado após rebuild
de LOD, `pickups_pegos` persiste, restore pego/invisível/
equipada 1/0/na mão sem duplicar. Playthrough ajudar + prólogo
inteiro **62/62**, recusar + pular **60/60**.
`progresso.json` real preservado (md5 idêntico antes/depois;
testes com HOME isolado).

## Limites honestos
- Prop na mão é modelo simples de primitivas (legível, sem
  colisão); empunhadura de duas mãos da espingarda em idle/
  locomoção não existe — ela vai na mão direita, e as poses de
  trocar/recarregar é que trazem as duas mãos pra arma. Veredito
  visual é do aparelho.
- Sem botão de trocar de arma: equipada é sempre a última pega
  (faca → pistola → espingarda); voltar pra pistola/faca segue
  sem UI, como já era.

## Boca sincronizada com a voz (Frente BQ, gameplay)
O `VozDialogo` não expõe envelope/nível, mas o stream da fala é
cacheado e legível: o gameplay extrai o envelope real do PCM do
mesmo stream que toca (`Audio.voz_fala` com os mesmos argumentos
do `tocar_voz`, cache acerta) — pico por bin de 20ms (50Hz, stride
3, medido igual ao stride 1), mapeado `pow(clamp((pico-0,02)/0,55),
0,75)`, cache FIFO de 10 falas. Extração roda no pré-aquecimento
do intervalo junto da síntese (1,5–5,9ms desktop); por frame é só
indexar pelo relógio real e chamar `definir_fala_amplitude` no
corpo de quem fala (0,58µs/chamada medido). `_tocar_voz_com_boca`
substitui os dois `tocar_voz` (prólogo e fila `_dizer`) e liga
também o `falando` — fora do prólogo ninguém ligava, a boca do
gameplay nem mexia. Só o falante: Marley/Kaick/Marta no gameplay,
família no prólogo; rádio (voz sem corpo em cena), WhatsApp, TV e
rubrica não mexem boca nenhuma. Desliga (amplitude −1, `falando`
cai) no fim do envelope, no intervalo e em todo pular/interrupção
via `_parar_voz`. Sem envelope legível, cai no procedural do
personagem (−1) com `falando` ligado. API que falta no áudio, se
um dia quiserem: `VozDialogo.amplitude_atual()` — hoje desnecessária,
o envelope do PCM é a própria voz. Testes: harness temporário
28/28 (prólogo/gameplay amplitude 0→1 com 24–36 valores distintos
amostrados, intervalo/pular zeram, rádio/WhatsApp/rubrica sem
boca), playthrough ajudar+inteiro 62/62 e recusar+pular 60/60,
0 SCRIPT ERROR, `progresso.json` real com md5 idêntico.

## Painel de sobrevivência na pausa (Frente BU, painel BT)
A grade própria da pausa (`Nome (n)` + `✓`, fome/sede só em texto no
aviso) saiu; no lugar entrou `hud.criar_painel_sobrevivencia()`
(barras saúde/fome/sede/contaminação + cartões 207×120 com efeito e
motivo escrito quando desabilitado), ligado por
`sobrevivencia_pressionado -> _ao_botao_sobrevivencia` (mesma lógica
de uso gradual/crafting e espelho narrativo do capítulo de antes).
`_atualizar_pausa_sobrevivencia()` monta o `dados` de `_jog`
(`saude.fracao()*100`, `fome()`, `sede()`, `radiacao.nivel()`,
quantidades, `receitas()` + `hud.motivo_falta()` pra falta exata,
ex. "Falta pano ×1 e álcool ×1.") e roda só por evento: ao montar,
ao abrir a pausa (aviso de uso anterior limpa, como o do salvar) e
depois de cada uso/fabricação, com o resultado no `aviso` do painel.
Sem `_jog` (prólogo): cartões desabilitados com "Disponível depois
do prólogo." e barras omitidas ("—", sem 100 inventado). Bandagem
com corpo inteiro e sem sangrar já nasce desabilitada com "Sem
ferimento pra tratar." (a recusa anti-desperdício do sistema, sem
precisar tocar pra descobrir). Bônus BT aplicado: a pausa chama
`criar_painel_acessibilidade(true, true, true)` — legenda/vibração
também na pausa, não só nas Opções do menu; a lista já era rolável
(conteúdo medido 2128px em dobra de 592px), então o custo é só
altura de rolagem, sem quebrar layout nem encolher toque.
Dificuldade runtime (AC) intacta. Testes headless (Godot 4.3, cópia
isolada + HOME fora de /tmp, harness temporário fora do repo):
**38/38** — prólogo desabilitado com motivo, grade antiga ausente,
legenda/vibração presentes e aplicando, rolagem até o fim, barras
[60,30,20,48], kit/comer/beber/bandagem pelos cartões (consumo,
aviso, fome 30→75, sede 20→70, barras relidas), fabricar bandagem
(+2) e kit (+1) com ingredientes debitados, motivos de falta
exatos, dificuldade Difícil→Normal valendo já em jogador +
contaminado, reabrir com aviso limpo e barra relida. Playthrough
ajudar+prólogo inteiro **62/62** e recusar+pular **60/60**, 0 SCRIPT
ERROR nas três rodadas; `progresso.json` real com md5 idêntico.

## Porte de arma ligado (Frente CA, API da Frente BY)
Uma chamada em `_sincronizar_arma_mao()`, junto do liga/desliga
dos props BO (intactos): `_corpo_marley.definir_arma_porte(
equipada if _etapa != Etapa.PROLOGO else "")`. Nenhum outro ponto
precisou mudar — pickup/troca chegam pelo sinal `arma_trocada`
(faca auto-equipa no `adicionar`; pistola/espingarda via
`equipar()` do pickup), etapa por `_ir_etapa()`, restore pelo fim
de `_restaurar_checkpoint()`/montagem dos sistemas, e o tick de
1×/s ressincroniza após rebuild de LOD/era do corpo. No prólogo o
porte é `""` e nenhum prop aparece, mesmo com arma equipada no
inventário; voltar a uma etapa pós-bomba religa porte+prop sem
trocar de arma. Escalada/animação do diretor/sentado/carregando
soltam o porte sozinhos no personagem (Frente BY) — o gameplay
não desliga nada. Testes headless (Godot 4.3, cópia isolada +
HOME fora de /tmp, harness temporário fora do repo): **51/51** —
prólogo vazio, pós-prólogo sem arma, pickup faca/pistola/
espingarda, troca faca↔pistola, etapa PROLOGO com pistola
equipada escondendo porte+prop e volta religando, restore com
espingarda equipada já nascendo com porte+prop; em cada estado,
só o prop da equipada visível. Playthrough ajudar+prólogo
inteiro **62/62** e recusar+pular **60/60**, 0 SCRIPT ERROR nas
três rodadas; `progresso.json` real com md5 idêntico.
