# Atualizações 24h — Onda 3: sistemas/voz/perf/cutscenes

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`,
`scripts/audio_sintetico.gd`, `scripts/otimizacao.gd` + QA novo.
Roteiro/falas intactos (nenhum texto alterado; rubrica só deixou
de ser vocalizada). Nada publicado.

Verificação (HOME isolado, Godot 4.3 headless, zero SCRIPT ERROR
em todas): QA novo `qa_24h_sistemas3` **28/28** (antes: 0 PASS /
15 FAIL — os defeitos abaixo reproduzidos), regressões
`qa_24h_sistemas2` 38/38, `qa_24h_cutscenes` 99/99,
`qa_24h_audio_perf` 76 PASS/0 FAIL, `qa_playthrough
--cenario=menu` 17/17 e `--cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60.

## O defeito maior: prompt apagado no frame seguinte

1. `_atualizar_interacao` rodava depois do diretor do prólogo/
   exploração e apagava o botão que ele acabara de mostrar:
   "Pular ▸" do prólogo, "Examinar …", "Sentar pra jantar",
   "Pegar cafe" e "Ver a noite" nasciam e morriam no mesmo
   frame — a exploração ficava sem como interagir pelo botão.
   Agora o loop de interação do capítulo não toca no prompt
   durante `Etapa.PROLOGO` e limpa a interação velha em cutscene.

## Voz: síntese fria fora da main thread (limite da onda 2)

2. `preaquecer_voz_async`: render puro (amostras locais, semente
   fixa, nenhum cache/disco/recurso) no WorkerThreadPool, **um
   por vez** pra não disputar CPU com o jogo, inserção no cache
   LRU de volta na main via deferred — mesmo desenho da trilha.
   Dedup por chave, teto de fila 24 (cheia descarta o pedido
   mais velho aguardando, nunca o ativo).
3. PCM byte a byte idêntico ao caminho síncrono (QA compara os
   dois despejando o cache entre eles); `_voz_fala_impl` virou
   wrapper de `_voz_fala_amostras`.
4. `_dizer` pré-aquece a fila inteira ao enfileirar (rádio,
   recomposição, resgate, Kaick, diálogo dinâmico): a primeira
   fala pode ainda cair no síncrono se tocar no mesmo frame, as
   seguintes chegam prontas. QA: zero sínteses na main ao
   enfileirar, fila pronta em ~0,75–1,4 s de worker (VM).
5. Prólogo pré-aquece as 3 primeiras falas na abertura e as 2
   seguintes a cada intervalo (antes: 1, síncrona, no frame do
   intervalo — hitch de 124–177 ms medido na onda 2).
6. `preaquecer_voz_passo` (fila incremental) agenda no worker:
   o "passo" era síntese síncrona disfarçada de incremental.
7. Trocar o nível gráfico reagenda async as falas da fila e o
   próximo passo do prólogo (a chave da voz carrega a
   qualidade; sem isso a próxima fala sintetizava fria).
8. `voz_pronta()` consulta cache/gravação sem sintetizar nem
   promover LRU (QA e decisões de integração).
9. Encerramento limpo: `VozDialogo._exit_tree` espera o render
   em curso e descarta a fila — sem isso o worker chamava
   função de script já descarregado no quit (SCRIPT ERROR
   reproduzido no QA de cutscenes).
10. Rubrica entre parênteses não é mais falada: "MARLEY:
    (sussurrando) Vem cá" vocalizava a palavra "sussurrando".
    `texto_da_fala` remove `[]` e `()` e colapsa o espaço duplo.

## Cutscenes e câmera sem corte seco

11. Lado dos terços desliza (~0,45 s): inverter o sinal de uma
    vez saltava a câmera 0,56 m lateral a cada troca de fala
    (plano/contraplano virava corte). Salto medido: 0,42 m →
    0,02 m no primeiro frame, assenta em −0,28 m.
12. Foco suave desligado não aponta pra origem: quem chama
    passa `Vector3.ZERO` com peso 0 e o olhar varria pro
    (0,0,0) enquanto o peso decaía na saída da cutscene.
13. `definir_yaw` (teleporte/restore) zera o lead de corrida.
14. Gestos corporais não acumulam na exploração: sem o
    `_gestos_remover` do diretor, `_gestos_aplicar` somava
    posição/rotação frame a frame (desvio permanente de
    0,099 m medido; agora 0,000 m).
15. Agendadas cruzadas não se comem: o loop da inspeção só
    decrementa `inspecao_*` (antes expirava sentar/explosão do
    prólogo em silêncio), o diretor do prólogo não executa
    `inspecao_*`, e iniciar/terminar inspeção/exploração limpa
    `inspecao_*` velha.
16. Som de pegar não toca depois do devolver (devolver durante
    a fase pegar fazia o contato soar após o som de devolver).
17. Trilha do café que só fica pronta na fase beber entra com
    peso de piano 0,75 (antes 0,5, meio-termo); na fase sair
    nem entra.

## Inspeção dos 10 objetos

18. Luz de destaque quente na peça (`Visual.luz_destaque`,
    existia sem ninguém ligar): segue o centro real da peça,
    sem sombra, Baixa acende mais fraca (0,45 vs 0,85), apaga
    ao encerrar/sair da exploração. Close-up legível na noite
    azulada sem achatar a luz da casa.

## Performance por nível (Baixa/Média/Alta/Automática)

19. Trocar o foco de cutscene a cada fala não reavalia LOD na
    hora: forçava rebuild de malha dos dois atores no frame da
    legenda (toggle medido 916 ms na VM). O foco novo é guardado
    e o tick de LOD (0,3 s, intervalo mínimo de 1 s por
    personagem) promove o close-up. Alternar foco 6×: 7 trocas
    → 0.
20. Entrada/saída de cutscene avalia LOD sem forçar (primeira
    decisão passa, quem trocou há <1 s segura): toggle
    471 ms → 14–24 ms na VM.
21. Pressão de memória solta os caches residentes: voz + sons
    (`liberar_memoria`, trilha/violino protegidos), e no aviso
    do iOS também texturas/materiais do visual. Antes só pools
    encolhiam e até ~30 MB de PCM ficavam residentes.
22. `avaliar_pressao_memoria` ganhou chamador: checagem a cada
    5 s no `_process` da otimização (cooldown de 10 s interno;
    antes existia sem ninguém chamar). QA: cache de voz
    2.532.212 → 1.255.430 bytes sob pressão.

Tabela de tetos por nível segue a da frente D
(`docs/atualizacoes-24h-audio-perf.md`), sem mudança nesta onda:
Baixa cede primeiro em sombra/glow/parallax/aniso/textura/
detalhe distante e agora também na luz de inspeção e nos
harmônicos da voz async (qualidade entra na chave como antes).

## Medições (VM, headless — não é FPS do iPhone)

| Métrica | Antes | Depois |
|---|---|---|
| QA sistemas3 | 0 PASS / 15 FAIL | **28 PASS / 0 FAIL** |
| Chamada `preaquecer_voz_async` (main) | 124–177 ms síncrono | 0–3 ms |
| Fala pronta via worker | — | ~0,45 s (1 fala, VM) |
| Sínteses na main ao `_dizer` (3 falas) | até 3 | 0 |
| Prompt Pular/Examinar após 1 frame | apagado ("") | visível |
| Salto lateral na troca de lado | 0,42 m | 0,02 m |
| Desvio de gesto na exploração | 0,099 m | 0,000 m |
| Toggle cutscene LOD (foco) | 916 ms | 14–24 ms |
| Trocas de LOD em 6 alternâncias de foco | 7 | 0 |
| Cache de voz sob pressão | 2.532.212 B | 1.255.430 B |
| Envelope da boca (cache quente) | — | 3–6 ms, 146 bins |

## Limites honestos

- Voz continua vocalização formante provisória, não dublagem.
  A primeira fala de um `_dizer` que toca no mesmo frame ainda
  pode sintetizar síncrona se estiver fria (a legenda não
  espera o worker); o ganho é que isso vira exceção, não a
  regra de cada fala/intervalo.
- Worker de voz é 1 por vez de propósito (CPU do iPhone): fila
  longa de falas futuras drena a ~0,15–0,45 s por fala na VM;
  no aparelho pode ser mais lento, e a fila cheia descarta o
  pedido mais velho.
- `_dizer` ainda custa 44–65 ms totais na VM sob carga do
  worker (avaliação de LOD de entrada + HUD), sem síntese.
- LOD do foco novo sobe em até ~0,3 s + intervalo de 1 s:
  close-up pode nascer em "medio" por um instante em troca
  rápida de falante — troca consciente contra rebuild no frame
  da legenda.
- Luz de inspeção é 1 omni sem sombra fora do orçamento de
  luzes da otimização; custo real só o iPhone 13 confirma.
- Headless prova lógica/tempos/transforms/PCM, não FPS, calor
  nem beleza do enquadramento no aparelho.
