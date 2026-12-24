# Atualizações 24h — Onda 14: sistemas (integração onda 13)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas14`). Roteiro/falas intactos (nenhum texto
alterado; emoção/gesto lidos das falas existentes). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa14-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA13 re-rodado na árvore assentada
com animação/casa 13 integradas — **116/116**, como a onda
13 pediu. Depois: QA novo `qa_24h_sistemas14` **106/106**,
regressões `qa_24h_sistemas13` 116/116,
`qa_24h_sistemas12` 108/108, `qa_24h_sistemas11` 101/101,
`qa_24h_sistemas10` 103/103, `qa_24h_sistemas9` 99/99,
`qa_24h_sistemas8` 105/105, `qa_24h_sistemas7` 89/89,
`qa_24h_sistemas6` 92/92, `qa_24h_sistemas5` 77/77,
`qa_24h_sistemas4` 50/50, `qa_24h_cutscenes` 99/99,
`qa_24h_audio_perf` 0 falhas, `qa_playthrough
--cenario=menu` 17/17 e `--cenario=playthrough
--escolha=ajudar --prologo=pular` 60/60. A cópia de QA é a
árvore assentada da onda 13 + os 6 arquivos desta frente —
a edição em andamento das frentes animação/casa da onda 14
(`personagem.gd`/`mundo.gd`/`corpo_mint.gd` mexidos durante
a rodada) não entrou; a integração final com animação/casa
14 assentadas precisa re-rodar QA14 + regressões, igual ao
ciclo anterior.

## Diretor, casa e ouvinte com o corpo da onda 13

1. `abrir_portao` → `abrir_portao_pedestre` (remap do
   diretor; o portão da saída do capítulo empurra como
   portão de pedestre).
2. `fechar_portao` → `fechar_portao_pedestre`.
3. `sentar_cadeira` → `sentar_cadeira_varanda` (liga
   `sentado` pelo corpo da onda 13).
4. `levantar_cadeira` → `levantar_cadeira_varanda`.
5. `sentar_rede` → `sentar_rede_varanda`.
6. `levantar_rede` → `levantar_rede_varanda`.
7. `pegar_correio` → `pegar_correio_caixa` (pinça tira
   o correio da caixa).
8. Marquise dobrou o lençol → `regar_vaso_varanda` em
   sequência (guardado pelo prólogo, corpo em pé e
   animação predecessora — timer de remap não vaza pra
   cadeia).
9. Regou o vaso → `limpar_mesa_varanda_pano` (loop).
10. Ouvinte sentado balança a cadeira da varanda
    (`balancar_cadeira_varanda`, loop sentado).
11. Josias ouvinte lê a carta da varanda
    (`ler_carta_varanda`, segura).
12. Marquise em pé ouvindo rega o vaso
    (`regar_vaso_varanda`, loop).
13. Marquise em pé limpa a mesa da varanda
    (`limpar_mesa_varanda_pano`).
14. Marquise em pé acaricia o gato
    (`acariciar_gato_varanda`). Repertório do ouvinte
    em pé usa os slots livres 15–17 do `% 19` (sem
    tirar nenhum antigo; regressões 4–13 verdes).

## Falante: expressão e gesto lidos da fala

15. `_expressao_da_fala` lê as 8 rubricas novas:
    contentamento, sossego, expectativa, cordialidade,
    atenção, receio, descontração e apreço ("atento"
    continua alerta, lido antes; atenção entra por
    "com atenção"/"prestando atenção").
16. `_gesto_da_fala` lê os 7 gestos novos do conteúdo:
    `vem_calcada`, `traz_carta`, `olha_portao`,
    `chama_gato_gesto`, `senta_cadeira_gesto`,
    `rega_vaso_gesto`, `acende_lanterna_gesto` (antes
    dos genéricos que roubariam a frase — "vem pra
    calçada" não é o `vem_ca`, "senta na cadeira" não
    é o `senta_ai`, "acende a lanterna" não é o
    `traz_lanterna`; `vem_varanda` já existia da onda 8
    e continua lido).

## Exploração e café na janela

17. Descanso na parede: relaxamento assenta em
    `expr_descontracao` (timer guardado pela
    exploração/animação).
18. Café na janela, apoiar: distração vaga pra
    `expr_expectativa` com o olhar esperando a rua.
19. Café na janela, beber: relaxamento assenta em
    `expr_contentamento` (guardado pela fase `beber`).

## Inspeção dos 10 objetos com o corpo da onda 13

Ciclos estendidos no fim (giros antigos intactos,
regressões 4–13 continuam valendo nos primeiros giros):

20. Violão girar ganha `arrumar_cadeira_varanda` no
    ciclo.
21. Foto girar ganha `ler_carta_varanda` no ciclo.
22. Papagaio girar ganha `chamar_gato_varanda` no ciclo.
23. Papagaio girar ganha `acariciar_gato_varanda` no
    ciclo.
24. Xícara girar ganha `limpar_mesa_varanda_pano` no
    ciclo.
25. Janela girar ganha `olhar_rua_mureta` no ciclo.
26. Janela girar ganha `apoiar_cotovelos_mureta` no
    ciclo.
27. Caderno girar ganha `abrir_envelope_varanda` no
    ciclo.
28. Caixinha girar ganha `dobrar_carta_bolso` no ciclo.
29. Caixinha girar ganha `pegar_correio_caixa` no ciclo.
30. Bancada girar ganha `trancar_portao_pedestre` no
    ciclo.
31. Bancada girar ganha `destrancar_portao_pedestre` no
    ciclo.
32. Bancada girar ganha `varrer_calcada_frente` no
    ciclo.
33. Mural girar ganha `pendurar_lanterna_varanda` no
    ciclo.
34. Relógio girar ganha `acender_lanterna_varanda` no
    ciclo.
35. Relógio girar ganha `apagar_lanterna_varanda` no
    ciclo.
36. Caderno nona visita examina lendo a carta da
    varanda (`ler_carta_varanda`, segura; a 8ª continua
    lençol, como QA13 espera).
37. Encerrar a inspeção para os loops/segura novos
    (vaso, poda, calçada, mangueira, gato, rede, mesa,
    mureta, carta, cadeira) — nada vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 13

Timers guardados por etapa/cutscene/sequência do item:
pular não vaza animação.

38. Rádio entre sintonias: `expr_expectativa` depois da
    perplexidade, antes da nostalgia do rádio morto.
39. Recomposição, plano montado: `expr_contentamento`
    depois da realização.
40. Escolha ajudar: Marta `expr_apreco` depois do zelo.
41. Escolha recusar: `expr_receio` depois da afobação.
42. Reconhecimento: Marley `expr_cordialidade` depois
    do desafogo.
43. Tiros do Farol: `expr_atencao` depois do empenho.
44. Item água: `expr_sossego` depois do relaxamento.
45. Sintomas exposto: `expr_receio` depois da
    distração.
46. Suprimento comida: `expr_apreco` depois da
    realização.

## Voz com as emoções da onda 13

47. `contentamento` na tabela de voz (quente e leve,
    final que pousa contente).
48. `sossego` (lento e assentado, final que desce
    sossegado).
49. `expectativa` (suspenso, final que espera a
    resposta).
50. `cordialidade` (quente e aberto, final que
    cumprimenta).
51. `atencao` (contido e focado, final que não larga
    o som).
52. `receio` (baixo e contido, final que se encolhe).
53. `descontracao` (solto e leve, final que ri por
    dentro).
54. `apreco` (quente e grato, final que guarda com
    carinho).
55. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem
    sossego" não vira sossego — QA).
56. Rubricas novas na inferência (`(contente)`,
    `(sossegado)`, `(na expectativa)`, `(cordial)`,
    `(com atenção)`, `(com receio)`, `(descontraído)`,
    `(com apreço)`…).
57. `_emocao_da_acao`: `expr_*` da onda 13 vira emoção
    de voz própria — rosto e voz dizem a mesma coisa.
    QA: PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

58. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_luz_rosto`), exposto na `tabela_niveis()`.
59. Escrita da energia da luz de preenchimento do rosto
    na taxa do nível: Baixa 0,05 s, Média 0,025 s, Alta
    todo frame — a transição anda pelo delta acumulado,
    só a escrita na luz respira; contador
    `_luz_rosto_escritas`. QA mede ≤3 escritas em 6
    frames na Baixa.
60. Câmera: alvo assentado (mesmo nó) não re-exclui o
    corpo da varredura nem limpa o conhecido; contador
    `escritas_alvo_cam`. Troca de alvo continua como
    antes.
61. Câmera: teto assentado não reescreve; contador
    `escritas_teto_cam`.
62. Câmera: piso assentado não reescreve; contador
    `escritas_piso_cam`.
63. HUD: analógico canhoto assentado não solta o
    analógico nem redesenha (opção reaplicada por cena
    derrubava o dedo no meio do arraste); só a mudança
    conta em `escritas_hud`.
64. HUD: WhatsApp digitando assentado não reseta o
    relógio/pontos nem reescreve o status (legenda
    reaplica por fala; os pontos nunca avançavam).
65. HUD: modo daltonismo assentado não reaplica
    saúde/contaminação.
66. Sons espaciais: interior assentado não reescreve o
    bus das 8 vozes nem relê o bus; contador
    `escritas_interior`.
67. Sons espaciais: ducking assentado não rearma a
    espera nem acorda o tick (repetir o `false` adiava
    a volta do volume); contador `escritas_ducking`.
68. `visual.estado_cache` enxerga perfis de leitura e
    copas das árvores (eram os últimos caches fora do
    retrato), e `limpar_cache` solta as copas também
    (QA confere os dois).

## Contagem

**68 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 7 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 45 animações
da onda 13, 24 ganharam chamador real nesta integração;
as 8 expressões entraram todas e dos 8 gestos, 7 são
novos aqui (`vem_varanda` já era lido desde a onda 8).

## Limites honestos

- Sem chamador, de propósito:
  `acender_luz_varanda`/`apagar_luz_varanda` (o remap de
  luz continua lanterna; varanda sem cena curada),
  `acenar_vizinho_rua`/`chamar_vizinho_portao` (vizinho
  sem cena curada na varanda), `trocar_vaso_lugar`/
  `podar_folha_vaso` (a poda só entrou na lista de parar
  ao encerrar a inspeção), `juntar_folhas_calcada`/
  `despejar_folhas_saco`/`amarrar_saco_lixo_calcada`/
  `por_saco_lixo_portao` (calçada sem objeto curado nos
  10), `lavar_calcada_mangueira` (só na lista de parar)/
  `guardar_mangueira_suporte`/
  `abrir_torneira_jardim_frente`/
  `fechar_torneira_jardim_frente`/
  `encher_regador_torneira_frente`/
  `carregar_regador_varanda` (sem mangueira/torneira
  curadas), `alimentar_gato_calcada`/
  `por_agua_gato_tigela` (o gato entra chamando/
  acariciando, sem tigela curada),
  `pendurar_rede_varanda`/`desamarrar_rede_varanda`/
  `balancar_rede_varanda_pe` (a rede senta/levanta pelo
  remap; balançar só entrou na lista de parar).
- FK sem IK continua: vaso/mesa/gato na casa e no
  ouvinte são pose + tempo sem grudar na peça,
  carta/mureta/lanterna/portão na inspeção não travam o
  controle, cadeira/rede do remap ligam `sentado` pelo
  corpo da onda 13 sem assento garantido na cena.
- Escolha ajudar/recusar e reconhecimento ganharam
  timer guardado sem teste novo no QA14 (mesmo desenho
  dos timers já testados de rádio/tiros/suprimento; o
  QA13 também não exercitava esses dois ramos).
- A verificação rodou sobre a árvore assentada da onda
  13 + os 6 arquivos desta frente; integração final com
  as frentes 14 assentadas precisa re-rodar QA14 +
  regressões na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não
  FPS no aparelho: Baixa/Média/Alta no iPhone 13
  (calor, queda de FPS, luz do rosto) é o teste do
  Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
