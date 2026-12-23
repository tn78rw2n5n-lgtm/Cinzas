# Atualizações 24h — Onda 15: sistemas (integração onda 14)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas15`). Roteiro/falas intactos (nenhum texto
alterado; emoção/gesto lidos das falas existentes). Nada
publicado (checkpoint publicando em paralelo).

Verificação (cópia isolada em `~/workspace/.qa15-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA14 re-rodado na árvore assentada
com animação/casa 14 integradas — **106/106**, como a onda
14 pediu. Depois: QA novo `qa_24h_sistemas15` **105/105**,
regressões `qa_24h_sistemas14` 106/106,
`qa_24h_sistemas13` 116/116, `qa_24h_sistemas12` 108/108,
`qa_24h_sistemas11` 101/101, `qa_24h_sistemas10` 103/103,
`qa_24h_sistemas9` 99/99, `qa_24h_sistemas8` 105/105,
`qa_24h_sistemas7` 89/89, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50,
`qa_24h_cutscenes` 99/99, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA é a árvore assentada da onda 14 + os
6 arquivos desta frente — a edição em andamento das frentes
animação/casa/mixamo da onda 15 não entrou; a integração
final com essas frentes assentadas precisa re-rodar QA15 +
regressões, igual ao ciclo anterior. Uma falha real achada
e corrigida no caminho: `expr_determinacao_estudo` caía na
determinação genérica (substring) em `_emocao_da_acao`; a
leitura específica subiu pra antes da genérica e o QA15
confere rosto e voz dizendo a mesma coisa.

## Diretor, casa e ouvinte com o corpo da onda 14

1. `sentar_estudo` → `sentar_cadeira_estudo` (remap do
   diretor; liga `sentado` pelo corpo da onda 14).
2. `levantar_estudo` → `levantar_cadeira_estudo`.
3. `abrir_notebook` → `abrir_notebook_mesa` (duas mãos
   levantam a tampa).
4. `fechar_notebook` → `fechar_notebook_mesa`.
5. `por_fone` → `por_fone_ouvido_estudo`.
6. `tirar_fone` → `tirar_fone_ouvido_estudo`.
7. `pegar_mochila` → `pegar_mochila_cadeira_estudo`
   (peso de lado da cadeira).
8. Marquise limpou a mesa da varanda →
   `arrumar_mesa_estudo_pano` em sequência (guardado pelo
   prólogo, corpo em pé e animação predecessora — timer
   de remap não vaza pra cadeia).
9. Arrumou a mesa de estudo → `colar_postit_parede_estudo`
   (pinça cola e alisa).
10. Ouvinte sentado gira a cadeira de estudo
    (`girar_cadeira_estudo`, loop sentado).
11. Ouvinte sentado apoia o queixo pensando
    (`apoiar_queixo_estudo`, segura).
12. Josias ouvinte lê o livro de estudo
    (`ler_livro_estudo_mesa`, segura).
13. Josias ouvinte anota no caderno
    (`anotar_caderno_estudo`, loop).
14. Marquise em pé ouvindo arruma a mesa de estudo
    (`arrumar_mesa_estudo_pano`, loop). É o último slot
    livre (18) do `% 19`, dividido com o fallback: na
    outra metade a sopa/cabelo de sempre continuam —
    tomar o slot inteiro derrubou as regressões 6/8
    (Marquise parava de mexer a sopa/prender o cabelo nas
    janelas curtas daqueles QA), medido e corrigido.

## Falante: expressão e gesto lidos da fala

15. `_expressao_da_fala` lê as 8 rubricas novas:
    foco de estudo, interesse, compreensão, confusão de
    estudo, esforço mental, alívio de estudo, espanto de
    estudo e determinação de estudo (lidas antes dos
    genéricos que roubariam a frase — "determinado a
    estudar" não é a determinação genérica, "aliviado do
    estudo" não é o desafogo, "com foco" não é alerta).
16. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `vem_mesa_estudo`, `vem_estudo`, `senta_estudo`,
    `olha_mapa`, `traz_caderno`, `acende_luminaria_gesto`,
    `poe_fone_gesto`, `mostra_notebook` (antes dos
    genéricos — "vem pra mesa de estudo" não é o
    `senta_mesa`, "senta pra estudar" não é o `senta_ai`,
    "mostra o notebook" não é o `mostra_isso`, "acende a
    luminária" não é o `acende_luz_gesto`).

## Exploração e café na janela

17. Descanso na parede: descontração assenta em
    `expr_alivio_estudo` (timer guardado pela
    exploração/animação).
18. Café na janela, apoiar: expectativa vaga pra
    `expr_interesse` com o olhar preso na rua.
19. Café na janela, beber: contentamento assenta em
    `expr_compreensao` (guardado pela fase `beber`).

## Inspeção dos 10 objetos com o corpo da onda 14

Ciclos estendidos no fim (giros antigos intactos,
regressões 4–14 continuam valendo nos primeiros giros):

20. Violão girar ganha `por_fone_ouvido_estudo` no ciclo.
21. Foto girar ganha `pendurar_mapa_parede_estudo` no
    ciclo.
22. Papagaio girar ganha `ajustar_fone_ouvido_estudo` no
    ciclo.
23. Xícara girar ganha `beber_agua_garrafa_estudo` no
    ciclo.
24. Janela girar ganha `acender_luminaria_mesa` no ciclo.
25. Janela girar ganha `apagar_luminaria_mesa` no ciclo.
26. Caderno girar ganha `virar_pagina_caderno_estudo` no
    ciclo.
27. Caderno girar ganha `apagar_borracha_caderno` no
    ciclo.
28. Caixinha girar ganha `procurar_gaveta_mesa_estudo`
    no ciclo.
29. Caixinha girar ganha `pegar_calculadora_gaveta` no
    ciclo.
30. Bancada girar ganha `abrir_gaveta_mesa_estudo` no
    ciclo.
31. Bancada girar ganha `fechar_gaveta_mesa_estudo` no
    ciclo.
32. Bancada girar ganha `usar_calculadora_mesa` no ciclo.
33. Mural girar ganha `colar_postit_parede_estudo` no
    ciclo.
34. Mural girar ganha `apontar_mapa_parede_estudo` no
    ciclo.
35. Relógio girar ganha `ajustar_luminaria_mesa` no
    ciclo.
36. Relógio girar ganha `espreguicar_cadeira_estudo` no
    ciclo.
37. Caderno décima visita examina anotando no caderno de
    estudo (`anotar_caderno_estudo`, loop; a 9ª continua
    carta da varanda, como QA14 espera).
38. Encerrar a inspeção para os loops/segura novos
    (cadeira, queixo, livro, caderno, borracha, gaveta,
    calculadora, mesa de estudo) — nada vaza pra
    exploração.

## Capítulo 1, item e sistemas com a onda 14

Timers guardados por etapa/cutscene/sequência do item:
pular não vaza animação.

39. Rádio entre sintonias: `expr_esforco_mental` depois
    da expectativa, antes da nostalgia do rádio morto.
40. Recomposição, plano montado:
    `expr_determinacao_estudo` depois do contentamento.
41. Escolha ajudar: Marta `expr_interesse` depois do
    apreço.
42. Escolha recusar: `expr_confusao_estudo` depois do
    receio.
43. Reconhecimento: Marley `expr_alivio_estudo` depois
    da cordialidade.
44. Tiros do Farol: `expr_foco_estudo` depois da atenção.
45. Item água: `expr_alivio_estudo` depois do sossego.
46. Sintomas exposto: `expr_esforco_mental` depois do
    receio.
47. Suprimento comida: `expr_compreensao` depois do
    apreço.

## Voz com as emoções da onda 14

48. `foco_estudo` na tabela de voz (contido e firme,
    final que não solta).
49. `interesse` (aberto e curioso, final que pergunta
    querendo mais).
50. `compreensao` (quente e assentado, final que pousa
    entendendo).
51. `confusao_estudo` (suspenso e torto, final que não
    fecha a conta).
52. `esforco_mental` (apertado e lento, final que
    empurra a palavra).
53. `alivio_estudo` (lento e solto, final que desce
    aliviado).
54. `espanto_estudo` (alto e curto, final que abre sem
    fechar).
55. `determinacao_estudo` (firme e assentado, final que
    crava).
56. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "não tô focado
    demais aqui" não vira foco — QA).
57. Rubricas novas na inferência (`(focado no estudo)`,
    `(interessado)`, `(compreendendo)`, `(confuso com)`,
    `(esforço mental)`, `(alívio do estudo)`,
    `(espantado)`, `(determinado a estudar)`…).
58. `_emocao_da_acao`: `expr_*` da onda 14 vira emoção
    de voz própria — rosto e voz dizem a mesma coisa
    (determinação de estudo lida antes da genérica, ver
    correção no topo). QA: PCM das 8 ≠ neutro na mesma
    fala; 16 inferências certas.

## Performance por nível (Baixa/Média/Alta/Automática)

59. Alcance da lanterna de peito acompanha a troca de
    nível (`_ao_mudar_qualidade` reaplica
    `Otimizacao.alcance_lanterna(nivel)`; antes só nascia
    com o nível do montar e baixar pra Baixa no meio do
    capítulo mantinha o feixe da Alta). Assentado não
    reescreve; contador `_lanterna_alcance_escritas`.
60. `otimizacao.definir_alvo` assentado não revarre
    setor/luz/sombra (`atualizar_agora` inteiro); o tick
    periódico continua avaliando o movimento. Contador
    `escritas_otim`.
61. `otimizacao.definir_modo_interior` assentado não
    revarre o mundo.
62. `otimizacao.definir_camera_referencia` assentada não
    revarre o mundo; trocar/limpar avalia na hora.
63. Sons espaciais: qualidade assentada não varre as 8
    vozes nem ordena ativos; contador
    `escritas_qualidade_espacial`.
64. HUD: vibração assentada não sincroniza seletores nem
    conta escrita; só a mudança conta em `escritas_hud`.
65. HUD: tremor reduzido assentado idem.
66. Câmera: andar assentado não rearma a transição de
    limites nem conta escrita; contador
    `escritas_andar_cam`.
67. `visual.estado_cache` enxerga registro de auditoria e
    materiais de parallax (o `limpar_cache` já soltava
    os dois, o retrato não mostrava; QA confere as
    chaves).

## Contagem

**67 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 45 animações
da onda 14, 28 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos. Acumulado
honesto: ~3.499 + 67 = **~3.566 / 3.500** — a meta
numérica já estava fechada na onda anterior; esta onda
existe pela integração real do canto de estudo, não pra
fechar número, e o excedente não é inflação: cada item
tem chamador ou guarda medido no QA15.

## Limites honestos

- Sem chamador, de propósito:
  `digitar_notebook_mesa`/`usar_mouse_mesa`/
  `clicar_mouse_mesa`/`abrir_caderno_estudo`/
  `sublinhar_caderno_estudo`/`apontar_lapis_caderno`/
  `guardar_lapis_estojo`/`pegar_caneta_estojo` (notebook/
  estojo sem cena curada nos 10 objetos nem no diretor),
  `abrir_livro_estudo_mesa`/`marcar_pagina_livro_estudo`/
  `fechar_livro_estudo_mesa`/`empilhar_livros_mesa`
  (o livro entra lendo no ouvinte, sem pilha curada),
  `guardar_caderno_mochila_estudo`/
  `tirar_caderno_mochila_estudo`/
  `fechar_ziper_mochila_estudo` (a mochila entra pegando
  da cadeira pelo remap, sem zíper curado),
  `tirar_postit_parede_estudo` (o post-it cola na casa e
  no mural, sem cena de tirar),
  `seguir_rota_mapa_estudo` (o mapa entra pendurando/
  apontando, sem rota curada).
- FK sem IK continua: fone/mapa/luminária/gaveta na
  inspeção e no ouvinte são pose + tempo sem grudar na
  peça, cadeira de estudo do remap liga `sentado` pelo
  corpo da onda 14 sem assento garantido na cena,
  post-it/mesa de estudo da Marquise não travam o
  controle.
- Escolha ajudar/recusar e reconhecimento ganharam timer
  guardado sem teste novo no QA15 (mesmo desenho dos
  timers já testados de rádio/tiros/suprimento; o QA14
  também não exercitava esses ramos).
- A verificação rodou sobre a árvore assentada da onda
  14 + os 6 arquivos desta frente; integração final com
  as frentes 15 assentadas precisa re-rodar QA15 +
  regressões na árvore assentada.
- Guardas de escrita e alcance por nível são medidos por
  contador/valor no QA headless, não FPS no aparelho:
  Baixa/Média/Alta no iPhone 13 (calor, queda de FPS,
  feixe da lanterna) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
