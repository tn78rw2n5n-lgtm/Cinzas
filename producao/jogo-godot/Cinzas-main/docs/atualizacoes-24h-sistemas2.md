# Atualizações 24h — Onda 2: cutscenes/voz/perf (sistemas2)

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`,
`scripts/hud.gd`, `scripts/audio_sintetico.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo.
Roteiro/falas intactos (nenhum texto alterado; emoção/expressão
são lidas das falas existentes). Nada publicado.

Verificação (HOME isolado, Godot 4.3 headless, zero SCRIPT ERROR
em todas): QA novo `qa_24h_sistemas2` **38/38** (antes: 17 PASS /
18 FAIL — os defeitos abaixo reproduzidos), regressões
`qa_24h_cutscenes` 99/99, `qa_24h_audio_perf` 76/76,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular` 60/60.

## Trilha do café (o defeito maior da onda)

1. Bug: o café tocava a camada `"completa"` no `_som_camada`,
   mas o loop principal sobrescrevia `volume_db` com
   `_camada_db` todo frame — a trilha saía inaudível ou no
   volume da camada anterior do prólogo. Agora quem toca é o
   controlador `TrilhaNoite` (violão+piano, fade/duck próprios).
2. Peso do piano cruza com a cena: 0,35 ao apoiar na janela,
   0,75 ao beber; sair/pular/terminar exploração é `sair()`
   em fade, nunca corte.
3. `"completa"` nunca era pré-aquecida (o pré-aquecimento era
   violão+piano separados): entrar na janela sintetizava as
   duas camadas frias no frame da cutscene. Com o controlador,
   só camadas pré-aquecidas tocam.
4. Pré-aquecimento assíncrono novo (`preaquecer_trilha_async`):
   render puro no WorkerThreadPool, inserção cache/disco na
   main via deferred; disco quente resolve sem worker. Antes
   era `call_deferred` síncrono = segundos de hitch no
   carregamento. Medido: chamada 3 ms na main, camadas prontas
   em 7,9 s de worker (VM; depois da 1ª vez, disco).
5. Se a trilha ainda não estiver pronta ao chegar na janela,
   ela entra quando ficar pronta (`_cafe_trilha_pendente`) —
   nunca síntese fria síncrona no frame da cutscene.
6. Ducking da trilha sob diálogo ligado no mesmo sinal que já
   duckava ambiente/extra (−9 dB, ataque rápido, volta lenta).

## Cutscenes e exploração sem corte seco

7. Fade de tela com smootherstep (velocidade zero nas pontas);
   o linear começava/parava com estalo de velocidade. Alvo ou
   velocidade novos no meio recomeçam do valor atual.
8. Limites de câmera da escada acompanham a subida
   continuamente (congelados na entrada, o teto empurrava a
   câmera pra baixo perto do topo: teto 3,80 → 5,00 medido).
9. Histerese nas soleiras de andar (terreo/escada/2º): sem ela
   o andar piscava no degrau da fronteira e os limites de
   pitch ligavam/desligavam.
10. Nó da janela do 2º andar cacheado: `find_child` recursivo
    rodava por frame em `_atualizar_andar_casa` e
    `_perto_janela_ampla`.
11. Encarar suave (pegar café, janela): o giro desliza em
    ~0,6 s em vez de pop de rotação; inspeção também perdeu o
    `_encarar` instantâneo (o lerp da fase pegar já girava).
12. Expressão facial só da rubrica (parênteses/colchetes):
    "não tenho medo" dentro da fala não faz mais cara de medo,
    idem "ferido"/"rindo" no texto falado.

## Inspeção dos 10 objetos

13. Objeto atrás (>150°, giro 180): a peça pousava atrás das
    costas (frente calculada antes do giro; dot −0,37 medido).
    Agora o ponto da mão usa o yaw final (dot +0,42).
14. Centro da peça em coordenadas locais na base nova: o
    offset cru girava errado em peça com rotação própria;
    foco da câmera usa o centro real transformado.
15. Girar gira em torno do centro da peça (antes orbitava a
    origem do nó — foto/caderno balançavam na mão; desvio do
    centro 0,037 m → 0,000 m medido).
16. Som de pegar no contato mão↔peça (0,55 s, fim da fase
    pegar), não no clique do prompt; violão ganha o som de
    madeira no contato além do arpejo.
17. Agendadas da inspeção (`inspecao_*`) são limpas ao
    encerrar — não vazam pro diretor do prólogo.
18. Botões Girar do HUD desabilitados fora da fase examinar
    (eram decoração clicável durante pegar/devolver).
19. Prompt de examinar com histerese (segura até 1,9 m, dois
    objetos vizinhos não alternam o botão) e objeto atrás da
    câmera só entra colado (<0,75 m).

## Voz por personagem e emoção

20. Emoção de rubrica lida do texto cru: `[sussurra]`,
    `[chora]`, `[ri]`, `(sussurrando)`, `(gritando)` etc.
    Antes a rubrica era removida antes da inferência e a fala
    saía neutra em volume cheio.
21. Léxico com fronteira de palavra: "corredor" não é mais
    urgência ("corre"), "sonolento" não é cansaço.
22. Negação só cancela colada no termo: "não sei, corre!"
    volta a ser urgência; "não corre" continua não sendo.
23. Falante com parênteses reconhecido: "MARLEY
    (sussurrando):" vocaliza como Marley em sussurro (antes
    recusava a fala inteira).
24. Intensidade da escrita sempre aplicada (grito/caixa/
    reticências), não só no modo "auto" — o gameplay resolve
    a emoção e passa explícita, então grito e fala calma
    saíam no mesmo ganho/tom.

## HUD

25. Legenda de rádio/TV com falante destacado e cor própria:
    "[rádio] AMARIC:" lia como narração em itálico e
    "JORNALISTA (TV):" caía no formato genérico; KAIQUE,
    MARTA e VIZINHA ganharam cor (antes só KAICK/DONA MARTA).

## Câmera

26. Teto/piso do cômodo não comem mais o pitch alvo: olhar
    pra cima dentro de casa não apaga a intenção ao sair.
27. Varredura final sem piso artificial de 0,1 m (empurrava a
    câmera pra dentro da parede a <10 cm), escala uniforme da
    posição local (direção preservada) e re-olhar pro foco de
    inspeção depois do encurtamento.
28. Lead da câmera ignora teleporte curto (>0,35 m/frame não
    é corrida); contador de encurtamentos conta eventos, não
    frames encurtando.

## Performance por nível (Baixa/Média/Alta/Automática)

29. `definir_cutscene` repetido com mesmo foco não reavalia
    LOD (sort+varredura por fala seguida do mesmo ator);
    contador `avaliacoes_lod` exposto em `metricas()`.
30. Troca de nível aplica filtro de textura em todos os
    materiais cacheados com textura (vidro/quadro/decal
    mantinham anisotropia na Baixa, pagando banda igual).

## Medições (VM, headless — não é FPS do iPhone)

| Métrica | Antes | Depois |
|---|---|---|
| QA sistemas2 | 17 PASS / 18 FAIL | **38 PASS / 0 FAIL** |
| Chamada de pré-aquecer trilha (main) | segundos (síncrono) | 3 ms |
| Camadas da trilha prontas | frias na janela | 7,9 s worker / disco |
| Volume da trilha no café | sobrescrito (`_camada_db`) | ganho 1,00, −18,9 dB |
| Peça atrás (dot frente) | −0,37 (atrás) | +0,42 (na frente) |
| Desvio do centro ao girar | 0,037 m | 0,000 m |
| Teto da escada subindo | 3,80 congelado | 3,80 → 5,00 |
| Fade em 0,1 s (alvo 1, vel 1) | 0,100 linear | 0,009 ease-in |
| Síntese de voz fria Baixa/Média/Alta | — | 124 / 175 / 177 ms |

Tabela de tetos por nível segue a da frente D
(`docs/atualizacoes-24h-audio-perf.md`): Baixa cede primeiro
em sombra/glow/parallax/aniso/textura/detalhe distante;
Automática sobe com histerese de 3 s e desce na hora
(`otimizacao.gd`), escala dinâmica no Config.

## Limites honestos

- Voz continua vocalização formante provisória, não dublagem.
  Síntese fria ainda custa ~124–177 ms na main thread quando
  a fala não foi pré-aquecida no intervalo; async de voz não
  foi feito nesta onda (o de trilha foi, por ser o hitch de
  segundos).
- Primeira vez da trilha: ~7,9 s de worker na VM (main livre);
  no iPhone o tempo de parede pode ser maior — se o jogador
  chegar na janela antes, a trilha entra quando ficar pronta,
  sem travar a cutscene. Depois, cache em disco.
- Contato fino dedo↔objeto continua sem IK de mão: a
  sincronização é de tempo/posição/centro.
- Headless prova lógica/tempos/transforms/PCM, não FPS,
  calor nem beleza do enquadramento no iPhone 13.
