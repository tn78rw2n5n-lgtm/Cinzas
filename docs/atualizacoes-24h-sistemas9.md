# Atualizações 24h — Onda 9: sistemas (integração onda 8)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas9`) e expectativas atualizadas nos QA das
ondas 5/6/7/8 onde o comportamento mudou de propósito
(cozinha em sequência, café com armário, expressões da
onda 8, caderno/diário, remap do controle).
Roteiro/falas intactos (nenhum texto alterado; emoção/gesto
lidos das falas existentes). Nada publicado.

Verificação (cópia isolada em /tmp, HOME isolado, Godot 4.3
headless, zero `SCRIPT ERROR` em todas): antes de mexer,
QA8 re-rodado na árvore assentada com animação/casa 8
integradas — **101 ok, 0 falhas**, como a onda 8 pediu.
Depois: QA novo `qa_24h_sistemas9` **99/99**, regressões
`qa_24h_sistemas8` 105/105 (4 itens novos da cozinha),
`qa_24h_sistemas7` 89/89, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50,
`qa_24h_cutscenes` 99 ok, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA já incluía a
edição em andamento das frentes animação/casa da onda 9
(`personagem.gd`/`corpo_mint.gd`/`mundo.gd` mexidos durante
a rodada) — parseou e rodou verde, mas a integração final
com animação/casa 9 assentadas precisa re-rodar QA9 +
regressões, igual ao ciclo anterior. A regressão pegou
expectativas antigas (foto/rádio/violão/caderno/café/
controle) e dois erros meus (precedência `bool == float`
no HUD e "senta na mesa" lido como "ta na mesa");
corrigidos e re-rodados verdes.

## Diretor, cozinha e ouvinte com o corpo da onda 8

1. `pegar_controle` → `apontar_controle_tv` (remap do
   diretor; antes era celular genérico numa mão).
2. `pegar_travessa` → `pegar_travessa_mesa`.
3. `por_travessa` → `por_travessa_mesa`.
4. `abrir_bolsa` → `abrir_mala`.
5. `fechar_bolsa` → `fechar_mala`.
6. `olhar_no_espelho` → `olhar_espelho`.
7. Marquise cortou os legumes → `abrir_gaveta_talheres`
   em sequência (guardado pelo prólogo e corpo em pé).
8. Abriu a gaveta → `pegar_talher_gaveta` na pinça.
9. Serviu o prato → `passar_prato_mesa`.
10. Passou o prato → `por_travessa_mesa` com as duas mãos.
11. Ouvinte sentado à mesa lê a carta
    (`ler_carta_sentado`, loop sentado).
12. Josias sentado lê a carta e escreve no diário
    (`ler_carta_sentado`/`escrever_diario`).
13. Marquise em pé ouvindo fatia o bolo (`fatiar_bolo`).
14. Marquise em pé enche a jarra (`encher_jarra_agua`).
15. Marquise em pé arruma a mesa (`arrumar_mesa_jantar`).

## Falante: expressão e gesto lidos da fala

16. `_expressao_da_fala` lê as 8 rubricas novas:
    nostalgia, encanto, apreensão, contemplação,
    arrependimento, incredulidade, satisfação e
    acolhimento.
17. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `chama_jantar`, `senta_mesa`, `passa_isso`,
    `olha_foto`, `escuta_radio`, `fecha_porta_gesto`,
    `vem_varanda`, `cuida_papagaio` (antes dos genéricos
    que roubariam a frase — "escuta o rádio" não é o
    `escuta_so`, "senta na mesa" não é o `senta_ai` nem
    o `chama_jantar`).

## Exploração, café e café na janela

18. Pegar café: `abrir_armario_cozinha` antes de pegar a
    xícara (timers guardados pelo corpo livre).
19. Parado no degrau com café: `expr_contemplacao`.
20. Descanso na parede: nostalgia pós-janta, apreensão
    antes.
21. Café na janela, apoiar: `expr_contemplacao`.
22. Gole: `expr_satisfacao`.
23. Fase `peitoril`: `expr_nostalgia`.
24. Fase `persiana`: `expr_arrependimento` (pulável como
    o resto).

## Inspeção dos 10 objetos com o corpo da onda 8

25. Violão girar ganha `bater_palma_musica` no ciclo.
26. Violão examinar: `expr_encanto`.
27. Foto examinar: `expr_nostalgia`.
28. Papagaio girar ganha `assobiar_papagaio` no ciclo.
29. Papagaio devolver: `assobiar_papagaio` de despedida.
30. Papagaio examinar: `expr_encanto`.
31. Xícara examinar: `expr_satisfacao`.
32. Janela examinar: `expr_nostalgia`.
33. Caderno girar ganha `escrever_diario` no ciclo.
34. Caderno segunda visita examina escrevendo no diário
    (`escrever_diario`, loop sentado).
35. Caderno examinar: `expr_contemplacao`.
36. Caixinha girar ganha `ler_carta_sentado` no ciclo.
37. Caixinha examinar: `expr_arrependimento`.
38. Bancada girar ganha `abrir_gaveta_talheres` no ciclo.
39. Bancada girar ganha `pegar_talher_gaveta` no ciclo.
40. Bancada examinar: `expr_apreensao`.
41. Mural girar ganha `ler_carta_sentado` no ciclo.
42. Mural examinar: `expr_nostalgia`.
43. Relógio girar ganha `fechar_armario_cozinha` no ciclo.
44. Relógio devolver: `fechar_armario_cozinha`.
45. Relógio examinar: `expr_incredulidade`.
46. Encerrar a inspeção para os loops/segura novos
    (bater palma, carta, diário, assobio, espelho, bolo,
    jarra, mesa, cobertor, dança, regador, varanda,
    cachorro, bandeja, cesto…) — nada vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 8

Timers guardados por etapa/cutscene/corpo livre: pular
não vaza animação.

47. Rádio sintonizando: `expr_apreensao`.
48. Rádio morto, enxugando: `expr_nostalgia`.
49. Recomposição ao assoar o nariz: `expr_arrependimento`.
50. Escolha ajudar: Marta `expr_acolhimento` ao conferir
    a febre dela.
51. Escolha recusar: `expr_arrependimento` depois do
    desdém, quando o choro dela fica pra trás.
52. Suprimento foto: moldura com `expr_nostalgia`.
53. Suprimento comida amarrado: `expr_satisfacao`.
54. Item comida: `expr_satisfacao` ao cortar/comer.
55. Item água: satisfação depois de enxaguar a boca.
56. Item kit/bandagem: arrependimento durante o curativo.
57. Efeito interrompido por golpe: `expr_arrependimento`.
58. Sintomas exposto/contaminado: `expr_apreensao`
    no aviso (crítico continua enjoo).
59. Reconhecimento: Marley `expr_incredulidade` antes da
    certeza (Kaick continua euforia).
60. Soltar o abraço: Marley `expr_satisfacao`.
61. Tiros do Farol: `expr_apreensao` assentando o susto,
    depois vigília.
62. Direção da fala (acessibilidade) ligada de verdade:
    `_foco_dialogo` lê a câmera atual e chama
    `hud.definir_direcao_fala` (o rótulo existia sem
    chamador).

## Voz com as emoções da onda 8

63. `nostalgia` na tabela de voz (quente, final suspenso).
64. `encanto` (faixa aberta macia, final pra cima).
65. `apreensao` (contido, tremor maior, pausa de escuta).
66. `contemplacao` (o mais macio, pausa longa).
67. `arrependimento` (baixo, final que arrasta).
68. `incredulidade` (faixa larga, final suspenso).
69. `satisfacao` (macio, final que pousa).
70. `acolhimento` (quente, faixa aberta, perto do carinho).
71. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem nostalgia"
    não vira nostalgia — QA).
72. Rubricas novas na inferência (`(nostálgico)`,
    `(encantada)`, `(apreensivo)`, `(contemplando)`,
    `(arrependido)`, `(incrédulo)`, `(com satisfação)`,
    `(acolhedora)`…).
73. `_emocao_da_acao`: `expr_*` da onda 8 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA:
    PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

74. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_luz_inspecao`), exposto na `tabela_niveis()`.
75. Luz de destaque da inspeção acompanha a peça na taxa
    do nível: Baixa 0,12 s, Média 0,06 s, Alta todo frame
    — foco da câmera continua todo frame, só a escrita da
    luz respira. QA mede 1 escrita em 6 frames na Baixa.
76. Cache de `_emocao_da_acao` por ação exata (teto 32,
    despeja metade): a cadeia de ~70 `in` não roda de novo
    a cada fala. QA mede o hit.
77. Cache de inferência de emoção promove o hit pra cauda
    (LRU): a fala repetida da cena atual sobrevive ao
    despejo da metade antiga. QA enche, toca, despeja e
    mede o hit sobrevivendo.
78. HUD: direção da fala assentada (mesma faixa/visível)
    não reescreve o rótulo nem suja o canvas; contador
    `escritas_hud` pro QA medir.
79. Câmera: foco de inspeção assentado não reescreve o
    alvo todo frame; contador `escritas_foco_inspecao`.
80. Câmera: `definir_andar` com o mesmo teto/piso não
    rearma a transição de limites.
81. `visual.cores_status(daltonismo)` cacheado e
    somente-leitura nas 2 variantes — HUD não aloca
    dicionário novo por leitura (QA confere read-only).
82. Ducking assentado não recalcula `linear_to_db` todo
    frame (cache por fator). QA mede o dB cacheado.
83. Volume da camada de tensão assentado não reescreve o
    player todo frame (mesma guarda do extra/camada).

## Contagem

**83 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 44 animações
da onda 8, 18 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: `por_jarra_mesa`/
  `tirar_mesa_jantar` (a mesa do jantar é encenada pelo
  diretor, sem tirar a mesa em cena), `dobrar_cobertor`/
  `guardar_roupa_gaveta`/`pegar_almofada_chao`/
  `ajeitar_gola_espelho` (sem objeto curado nos 10),
  `sentar_banqueta`/`levantar_banqueta` (banqueta não é
  âncora), `dancar_devagar`/`girar_par_danca` (sem dança
  encenada na rota), torneira do quintal/regador/varrer
  varanda/sacudir tapete/varal/ração/cachorro (quintal
  explorável sem esses objetos curados), bandeja na
  escada (o café já usa mãos ocupadas), cesto de roupa
  (sem lavanderia encenada) e `empurrar_porta_pesada`
  (portas abrem por proximidade).
- FK sem IK continua: bater palma/ler carta/escrever
  diário nascem sentados e tocam na inspeção/mesa (pose
  do corpo da onda 8, sem assento garantido), gaveta/
  talher na bancada e na cozinha são pose + tempo sem
  grudar na peça, abrir o armário do café não trava o
  controle.
- A verificação rodou sobre uma cópia que já incluía a
  edição em andamento de animação/casa da onda 9;
  integração final com as frentes 9 assentadas precisa
  re-rodar QA9 + regressões na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não FPS
  no aparelho: Baixa/Média/Alta no iPhone 13 (calor,
  queda de FPS, prompt na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
