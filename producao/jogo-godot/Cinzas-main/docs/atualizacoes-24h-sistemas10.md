# Atualizações 24h — Onda 10: sistemas (integração onda 9)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas10`) e uma expectativa atualizada no QA da
onda 4 (devolver a caixinha fecha as abas da caixa).
Roteiro/falas intactos (nenhum texto alterado; emoção/gesto
lidos das falas existentes). Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa10-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas; `/tmp` da VM estava cheio, cópia foi pro workspace):
antes de mexer, QA9 re-rodado na árvore assentada com
animação/casa 9 integradas — **99/99**, como a onda 9 pediu.
Depois: QA novo `qa_24h_sistemas10` **103/103**, regressões
`qa_24h_sistemas9` 99/99, `qa_24h_sistemas8` 105/105,
`qa_24h_sistemas7` 89/89, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50 (1
expectativa atualizada: devolver caixinha),
`qa_24h_cutscenes` 99 ok, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA é a árvore assentada da onda 9 + os 6
arquivos desta frente — a edição em andamento das frentes
animação/casa da onda 10 (`personagem.gd`/`corpo_mint.gd`/
`mundo.gd` mexidos durante a rodada) não entrou; a integração
final com animação/casa 10 assentadas precisa re-rodar QA10 +
regressões, igual ao ciclo anterior. A regressão pegou a
cadeia nova da cozinha disparando a partir do teste de remap
(timer sem guarda de predecessora) e o léxico de reencontro
perdendo pra alegria; corrigidos no código e re-rodados
verdes.

## Diretor, cozinha e ouvinte com o corpo da onda 9

1. `pegar_prato` → `pegar_prato_armario` (remap do diretor).
2. `procurar_caixa` → `abrir_caixa_papelao`.
3. `segurar_caixa` → `carregar_caixa_papelao` (loop).
4. `pegar_caixa_chao` → `pegar_caixa_papelao`.
5. `colocar_caixa_chao` → `pousar_caixa_papelao`.
6. Marquise escolheu o talher → `mexer_arroz_panela` em
   sequência (guardado pelo prólogo, corpo em pé e animação
   predecessora — timer de remap não vaza pra cadeia).
7. Mexeu o arroz → `provar_arroz_colher`.
8. Pousou a travessa → `servir_sopa_tigela`.
9. Serviu a sopa → `passar_tigela_mesa`.
10. Passou a tigela → `abrir_garrafa_suco`.
11. Abriu o suco → `servir_suco_copo`.
12. Ouvinte sentado à mesa come a sopa
    (`comer_sopa_sentado`, loop sentado).
13. Josias sentado lê a receita (`ler_receita_sentado`).
14. Josias sentado anota a lista (`anotar_lista_compras`).
15. Marquise em pé ouvindo tira a assadeira do forno
    (`tirar_assadeira_forno`).
16. Marquise em pé corta a cebola (`cortar_cebola`).
17. Marquise em pé tempera a salada (`temperar_salada`).

## Falante: expressão e gesto lidos da fala

18. `_expressao_da_fala` lê as 8 rubricas novas:
    entusiasmo, hesitação, proteção, despedida, reencontro,
    apetite, descanso e pertencimento.
19. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `vem_cozinha`, `prova_isso`, `serve_sopa`,
    `brinda_comigo`, `senta_cozinha`, `guarda_caixa`,
    `vem_quintal`, `olha_receita` (antes dos genéricos que
    roubariam a frase — "vem pra cozinha" não é o `vem_ca`,
    "guarda a caixa" não é o `guarda_isso`).

## Exploração e café na janela

20. Descanso na parede: nostalgia assenta em
    `expr_descanso` (timer guardado pela exploração/animação).
21. Café na janela, vestir o casaco: `expr_pertencimento`.

## Inspeção dos 10 objetos com o corpo da onda 9

Ciclos estendidos no fim (giros antigos intactos, regressões
5–9 continuam valendo nos primeiros giros):

22. Violão girar ganha `brindar_copo` no ciclo.
23. Foto girar ganha `cheirar_flor` no ciclo.
24. Papagaio girar ganha `lavar_fruta_torneira` no ciclo.
25. Xícara girar ganha `soprar_sopa_quente` no ciclo.
26. Xícara girar ganha `brindar_copo` no ciclo.
27. Janela girar ganha `borrifar_agua_planta` no ciclo.
28. Caderno girar ganha `anotar_lista_compras` no ciclo.
29. Caderno girar ganha `conferir_lista_compras` no ciclo.
30. Caderno girar ganha `guardar_lista_bolso` no ciclo.
31. Caixinha girar ganha `abrir_caixa_papelao` no ciclo.
32. Caixinha girar ganha `fechar_caixa_papelao` no ciclo.
33. Bancada girar ganha `abrir_pote_tempero` no ciclo.
34. Bancada girar ganha `fechar_pote_tempero` no ciclo.
35. Bancada girar ganha `pendurar_casaco_cabide` no ciclo.
36. Bancada girar ganha `tirar_casaco_cabide` no ciclo.
37. Mural girar ganha `ler_receita_sentado` no ciclo.
38. Mural girar ganha `anotar_lista_compras` no ciclo.
39. Relógio girar ganha `pegar_prato_armario` no ciclo.
40. Relógio girar ganha `guardar_prato_armario` no ciclo.
41. Caderno terceira visita examina lendo a receita
    (`ler_receita_sentado`, loop sentado).
42. Caixinha devolver: `fechar_caixa_papelao`.
43. Encerrar a inspeção para os loops/segura novos
    (arroz, salada, fruta, cebola, alho, sopa, caixa,
    escada com caixa, camisa, ferro, planta, flores,
    receita, lista, soprar, flor, conferir lista) — nada
    vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 9

Timers guardados por etapa/cutscene/corpo livre: pular
não vaza animação.

44. Rádio entre sintonias: `expr_hesitacao`.
45. Recomposição, respiro assentado: `expr_descanso`.
46. Escolha ajudar: Marta `expr_pertencimento` depois do
    acolhimento.
47. Escolha recusar: `expr_despedida` depois do
    arrependimento.
48. Reconhecimento: Marley `expr_reencontro` depois da
    incredulidade.
49. Tiros do Farol: `expr_protecao` entre apreensão e
    vigília.
50. Item comida: `expr_apetite` depois da satisfação.
51. Sintomas exposto: `expr_protecao` depois da apreensão.
52. Suprimento comida: `expr_apetite` ao pegar a caixa.

## Voz com as emoções da onda 9

53. `entusiasmo` na tabela de voz (faixa larga, final pra
    cima).
54. `hesitacao` (contido, pausa longa de decisão).
55. `protecao` (firme e perto, final que assenta).
56. `despedida` (baixo, final que desce devagar).
57. `reencontro` (quente e largo, final suspenso).
58. `apetite` (macio e vivo, final que pousa).
59. `descanso` (o mais lento e macio, pausa longa).
60. `pertencimento` (quente e assentado).
61. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem entusiasmo"
    não vira entusiasmo — QA).
62. Rubricas novas na inferência (`(entusiasmado)`,
    `(hesitante)`, `(protetora)`, `(se despedindo)`,
    `(de reencontro)`, `(com apetite)`, `(descansada)`,
    `(pertencente)`…).
63. `_emocao_da_acao`: `expr_*` da onda 9 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA:
    PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

64. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_celular_mao`), exposto na `tabela_niveis()`.
65. Celular na mão segue os ossos na taxa do nível:
    Baixa 0,033 s, Média 0,016 s, Alta todo frame — brilho
    e transição pra mesa continuam todo frame, só a leitura
    dos ossos respira. QA mede ≤2 escritas em 6 frames na
    Baixa.
66. Cache de expressão da fala promove o hit pra cauda
    (LRU): a fala repetida da cena atual sobrevive ao
    despejo da metade antiga. QA enche, toca, despeja e
    mede o hit sobrevivendo.
67. Cache de gesto da fala promove o hit pra cauda (LRU).
68. Cache de `_emocao_da_acao` promove o hit pra cauda
    (LRU).
69. HUD: som ambiente assentado (mesmo texto/direção) não
    reescreve o rótulo nem reposiciona; só renova o expira.
70. HUD: progresso de interação assentado não reescreve a
    barra nem reposiciona.
71. Câmera: foco suave assentado (mesmo ponto/peso) não
    reescreve o alvo; contador `escritas_foco_suave`.
72. Câmera: postura assentada não reescreve a altura alvo;
    contador `escritas_postura`.
73. `visual.perfil_atmosfera_leitura` cacheado e
    somente-leitura — quem só lê não paga duplicate de ~35
    chaves (QA confere read-only; `perfil_atmosfera` segue
    devolvendo cópia mutável pra quem muta).
74. Intensidade do ambiente assentada não reescreve
    (gameplay chama por frame pós-bomba); contador
    `escritas_intensidade`. QA mede 1 escrita em 10.
75. Porta carregada assentada (parado segurando) não
    reescreve o transform; contador `_porta_escritas`.
    QA mede 1 escrita em 5 frames.

## Contagem

**75 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 44 animações
da onda 9, 30 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: `por_assadeira_forno`
  (a assadeira sai na escuta, sem voltar ao forno em cena),
  `escorrer_macarrao`/`descascar_alho`/`amassar_alho` (sem
  objeto curado nos 10), `sentar_cadeira_cozinha`/
  `levantar_cadeira_cozinha`/`empurrar_cadeira_mesa`/
  `puxar_cadeira_mesa` (cadeira da mesa é do diretor, sem
  arrastar em cena), `subir_escada_caixa`/
  `descer_escada_caixa` (escada do café já usa mãos
  ocupadas), `dobrar_camisa_mesa`/`passar_ferro_roupa`
  (sem lavanderia encenada), `trocar_agua_vaso`/
  `arranjar_flores_vaso` (quintal explorável sem vaso
  curado).
- FK sem IK continua: sopa/receita/lista nascem sentados e
  tocam na mesa/inspeção (pose do corpo da onda 9, sem
  assento garantido), assadeira/cebola/salada na cozinha
  são pose + tempo sem grudar na peça, caixa de papelão
  do remap não trava o controle.
- A verificação rodou sobre a árvore assentada da onda 9 +
  os 6 arquivos desta frente; integração final com as
  frentes 10 assentadas precisa re-rodar QA10 + regressões
  na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não FPS
  no aparelho: Baixa/Média/Alta no iPhone 13 (calor,
  queda de FPS, prompt na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
