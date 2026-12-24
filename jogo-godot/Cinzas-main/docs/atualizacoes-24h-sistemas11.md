# Atualizações 24h — Onda 11: sistemas (integração onda 10)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas11`). Roteiro/falas intactos (nenhum texto
alterado; emoção/gesto lidos das falas existentes). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa11-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA10 re-rodado na árvore assentada
com animação/casa 10 integradas — **103/103**, como a onda
10 pediu. Depois: QA novo `qa_24h_sistemas11` **101/101**,
regressões `qa_24h_sistemas10` 103/103,
`qa_24h_sistemas9` 99/99, `qa_24h_sistemas8` 105/105,
`qa_24h_sistemas7` 89/89, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50,
`qa_24h_cutscenes` 99 ok, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA é a árvore assentada da onda 10 + os
6 arquivos desta frente — a edição em andamento das
frentes animação/casa da onda 11 (`personagem.gd`/
`corpo_mint.gd` mexidos durante a rodada) não entrou; a
integração final com animação/casa 11 assentadas precisa
re-rodar QA11 + regressões, igual ao ciclo anterior. A
regressão pegou o jornal do caderno na 4ª visita roubando
a receita da 3ª do QA10 (visitas são cumulativas); o
jornal foi pra 5ª visita e QA10/QA11 voltaram verdes sem
mudar expectativa antiga.

## Diretor, cozinha e ouvinte com o corpo da onda 10

1. `pegar_sacola` → `pegar_sacola_mercado` (remap do diretor).
2. `guardar_compras` → `guardar_compras_geladeira`.
3. `fazer_cafe` → `coar_cafe_pano`.
4. `olhar_ceu` → `olhar_ceu_noite`.
5. `chamar_cachorro` → `chamar_cachorro_quintal`.
6. Marquise serviu o suco → `esquentar_leite_fogao` em
   sequência (guardado pelo prólogo, corpo em pé e animação
   predecessora — timer de remap não vaza pra cadeia).
7. Esquentou o leite → `coar_cafe_pano`.
8. Coou o café → `por_acucar_cafe`.
9. Pôs o açúcar → `soprar_cafe_xicara`.
10. Ouvinte sentado à mesa come o bolo
    (`comer_bolo_sentado`, loop sentado).
11. Josias sentado lê o jornal (`ler_jornal_sentado`).
12. Marquise em pé ouvindo lava a xícara na pia
    (`lavar_xicara_pia`).
13. Marquise em pé seca a xícara no pano
    (`secar_xicara_pano`).
14. Marquise em pé guarda a xícara no armário
    (`guardar_xicara_armario`).

## Falante: expressão e gesto lidos da fala

15. `_expressao_da_fala` lê as 8 rubricas novas:
    aconchego, inquietação, devaneio, cumplicidade,
    estranheza, mansidão, aperto no peito e leveza.
16. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `vem_banco_quintal`, `olha_ceu`, `traz_sacola`,
    `guarda_compras`, `faz_cafe`, `senta_banco`,
    `chama_cachorro`, `fecha_portao_gesto` (antes dos
    genéricos que roubariam a frase — "senta no banco"
    não é o `senta_ai`, "guarda as compras" não é o
    `guarda_isso`, "olha o céu" não é o `olha_cima`).

## Exploração e café na janela

17. Descanso na parede: descanso assenta em
    `expr_aconchego` (timer guardado pela exploração/animação).
18. Café na janela, apoiar: contemplação vira
    `expr_devaneio` com a noite assentada.
19. Café na janela, vestir o casaco: pertencimento
    assenta em `expr_aconchego`.

## Inspeção dos 10 objetos com o corpo da onda 10

Ciclos estendidos no fim (giros antigos intactos, regressões
4–10 continuam valendo nos primeiros giros):

20. Violão girar ganha `anotar_recado_geladeira` no ciclo.
21. Foto girar ganha `olhar_ceu_noite` no ciclo.
22. Papagaio girar ganha `chamar_cachorro_quintal` no ciclo.
23. Xícara girar ganha `soprar_cafe_xicara` no ciclo.
24. Xícara girar ganha `lavar_xicara_pia` no ciclo.
25. Janela girar ganha `acender_luz_quintal` no ciclo.
26. Janela girar ganha `apontar_estrela_ceu` no ciclo.
27. Caderno girar ganha `anotar_recado_geladeira` no ciclo.
28. Caixinha girar ganha `dobrar_toalha_mesa` no ciclo.
29. Bancada girar ganha `empurrar_portao_garagem` no ciclo.
30. Bancada girar ganha `puxar_portao_garagem` no ciclo.
31. Mural girar ganha `anotar_recado_geladeira` no ciclo.
32. Mural girar ganha `ler_jornal_sentado` no ciclo.
33. Relógio girar ganha `pegar_xicara_armario` no ciclo.
34. Relógio girar ganha `guardar_xicara_armario` no ciclo.
35. Caderno quinta visita examina lendo o jornal
    (`ler_jornal_sentado`, loop sentado; a 3ª continua
    receita e a 4ª também, como o QA10 espera).
36. Encerrar a inspeção para os loops/segura novos
    (mangueira, tanque, sacola, escada com sacola,
    compras, leite, café, bolo, xícara, toalha, jornal,
    céu, soprar café) — nada vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 10

Timers guardados por etapa/cutscene/sequência do item:
pular não vaza animação.

37. Rádio entre sintonias: `expr_inquietacao` depois da
    hesitação.
38. Recomposição, plano assentado: `expr_mansidao`
    depois do descanso.
39. Escolha ajudar: Marta `expr_cumplicidade` depois do
    pertencimento.
40. Escolha recusar: `expr_aperto_peito` depois da
    despedida.
41. Reconhecimento: Marley `expr_leveza` depois do
    reencontro.
42. Tiros do Farol: `expr_inquietacao` entre proteção e
    vigília.
43. Item água: `expr_leveza` depois do enxaguar a boca.
44. Sintomas exposto: `expr_aperto_peito` depois da
    proteção.
45. Suprimento comida: `expr_cumplicidade` depois do
    apetite.

## Voz com as emoções da onda 10

46. `aconchego` na tabela de voz (quente e perto, final
    que pousa).
47. `inquietacao` (contido e tremido, pausa de quem não
    assenta).
48. `devaneio` (o mais macio e suspenso, final que não
    pousa).
49. `cumplicidade` (perto e vivo, final que sobe leve).
50. `estranheza` (faixa torta, pausa longa).
51. `mansidao` (lento e assentado, final que desce macio).
52. `aperto_peito` (contido e tremido, final que não solta).
53. `leveza` (claro e solto, final pra cima).
54. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem aconchego"
    não vira aconchego — QA).
55. Rubricas novas na inferência (`(aconchegado)`,
    `(inquieta)`, `(devaneando)`, `(cúmplice)`,
    `(estranhando)`, `(mansa)`, `(peito apertado)`,
    `(com leveza)`…).
56. `_emocao_da_acao`: `expr_*` da onda 10 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA:
    PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

57. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_boca_amplitude`), exposto na
    `tabela_niveis()`.
58. Amplitude da boca (envelope da voz) escrita na taxa
    do nível: Baixa 0,04 s, Média 0,02 s, Alta todo
    frame — o bin anda pelo relógio real, só a escrita
    no corpo respira. QA mede ≤3 escritas em 6 frames
    na Baixa.
59. Cache de envelope da boca promove o hit pra cauda
    (LRU): o envelope da fala repetida da cena atual
    sobrevive ao despejo. QA confere a promoção na ordem.
60. Celular pousado na mesa assentado não reescreve o
    transform; contador `_celular_escritas`. QA mede
    1 escrita em 5 frames.
61. HUD: examinar com distância assentado (mesmo texto e
    mesma distância exibida de 0,1 m) não reescreve nem
    acorda; contador `escritas_hud`.
62. HUD: modo foco assentado não acorda a HUD.
63. HUD: opacidade assentada não acorda a HUD.
64. Câmera: janela do café assentada (mesmo foco/lado)
    não reescreve o alvo; contador `escritas_janela`.
65. Câmera: limites de pitch assentados não reescrevem
    nem reclampam o alvo; contador
    `escritas_limites_pitch`.
66. `visual.perfil_comodo` cacheado por cômodo+nível e
    `perfil_comodo_leitura` somente-leitura — quem só lê
    não paga duplicate de ~39 chaves (QA confere
    read-only e que mutar a cópia não envenena o cache);
    `limpar_cache` solta os caches de perfil também.
67. Ambiente: diálogo assentado não rearma o hold de
    saída do ducking (chamada repetida adiava a volta
    do ambiente pra sempre); contador `escritas_dialogo`.
68. Ambiente: silêncio assentado não reescreve; contador
    `escritas_silencio`.

## Contagem

**68 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 44 animações
da onda 10, 20 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: `apagar_luz_quintal` (a luz
  do quintal acende na inspeção da janela, sem apagar em
  cena), `regar_planta_mangueira`/`enrolar_mangueira`/
  `abrir_torneira_tanque`/`fechar_torneira_tanque`/
  `lavar_roupa_tanque`/`torcer_roupa_tanque`/
  `pendurar_camisa_varal`/`recolher_camisa_varal`/
  `sacudir_roupa_varal` (quintal explorável sem tanque/
  varal curados nos 10 objetos), `catar_folhas_chao`/
  `podar_galho_arvore`/`colher_limao_pe`/
  `por_milho_galinha`/`trocar_agua_cachorro` (sem objeto
  curado), `sentar_banco_quintal`/`levantar_banco_quintal`
  (banco é do gesto do diretor, sem sentar em cena),
  `carregar_sacola_mercado`/`pousar_sacola_mercado`/
  `subir_escada_sacola`/`descer_escada_sacola` (sacola
  pega no remap, sem carregar pela casa em cena),
  `por_leite_geladeira`/`tirar_leite_geladeira` (o leite
  esquenta na cadeia, sem ir/voltar da geladeira em
  cena), `partir_bolo_mao` (bolo come sentado no
  ouvinte, sem partir em cena).
- FK sem IK continua: bolo/jornal nascem sentados e
  tocam na mesa/inspeção (pose do corpo da onda 10, sem
  assento garantido), leite/café/açúcar na cozinha são
  pose + tempo sem grudar na peça, sacola do remap não
  trava o controle.
- Escolha ajudar/recusar e reconhecimento ganharam timer
  guardado sem teste novo no QA11 (mesmo desenho dos
  timers já testados de rádio/tiros/suprimento; o QA10
  também não exercitava esses dois ramos).
- A verificação rodou sobre a árvore assentada da onda
  10 + os 6 arquivos desta frente; integração final com
  as frentes 11 assentadas precisa re-rodar QA11 +
  regressões na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não FPS
  no aparelho: Baixa/Média/Alta no iPhone 13 (calor,
  queda de FPS, boca na fala) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
