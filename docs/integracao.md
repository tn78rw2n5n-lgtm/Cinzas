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
