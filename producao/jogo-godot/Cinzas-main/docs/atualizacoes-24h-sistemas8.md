# Atualizações 24h — Onda 8: sistemas (integração onda 7)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas8`) e expectativas atualizadas nos QA das
ondas 4/5/6/7 onde o comportamento mudou de propósito.
Roteiro/falas intactos (nenhum texto alterado; emoção/gesto
lidos das falas existentes). Nada publicado.

Verificação (cópia isolada em /tmp, HOME isolado, Godot 4.3
headless, zero `SCRIPT ERROR` em todas): QA novo
`qa_24h_sistemas8` **101/101**, regressões
`qa_24h_sistemas7` 88/88, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50,
`qa_24h_cutscenes` 99 ok, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA usou `personagem.gd`/`mundo.gd`/
`corpo_mint.gd` da onda 7 (cópia do QA7): na árvore, as
frentes animação/casa da onda 8 estavam no meio da edição
(o `personagem.gd` em andamento não parseava no momento da
cópia) — a integração aqui é sobre o corpo/mundo da onda 7,
que é o baseline desta onda. A regressão pegou 3
expectativas antigas (rádio dúvida/desespero, ciclo da
foto) e um erro de indentação meu no encontro do Kaick;
corrigidos e re-rodados verdes.

## Diretor, cozinha e ouvinte com o corpo da onda 7

1. `pegar_violao` → `tirar_violao_suporte` (remap do
   diretor; vale pra inspeção e ação do roteiro).
2. `guardar_violao` → `pousar_violao`.
3. `pegar_retrato` → `pegar_foto_moldura` (inspeção,
   pertences e suprimento).
4. `espiar_janela` → `olhar_janela_noite`.
5. Marquise secou o prato → `cortar_legumes` em sequência
   (guardado pelo prólogo e corpo em pé).
6. Marquise tampou a panela → `provar_tempero`.
7. Provou → `servir_prato` com as duas mãos.
8. Ouvinte ganha `olha_atras`/`fica_quieto`/`fala_baixo`/
   `nao_olha` no repertório de escuta.
9. Ouvinte sentado à mesa descasca fruta
   (`descascar_fruta`, loop sentado).
10. Josias sentado folheia/fecha o livro na pinça
    (`folhear_livro`/`fechar_livro`).
11. Marquise em pé ouvindo mexe a sopa
    (`mexer_sopa_panela`) entre prender/soltar o cabelo.

## Falante: expressão e gesto lidos da fala

12. `_expressao_da_fala` lê as 8 rubricas novas:
    melancolia, euforia, timidez, preocupação, assombro,
    resignação, saciedade e desdém.
13. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `olha_atras`, `fica_quieto`, `anda_logo`,
    `mostra_maos`, `senta_ai`, `vem_por_aqui`,
    `fala_baixo`, `nao_olha` (antes dos genéricos que
    roubariam a frase — "não olha" não é o `olha_ali`,
    "fala baixo" não é o `silencio_dedo`).

## Exploração, escada com café e café na janela

14. Subir a escada com a xícara: `subir_escada_maos_ocupadas`
    em loop enquanto sobe (antes era gesto único).
15. Descer com a xícara: `descer_escada_maos_ocupadas`.
16. Parado no degrau com café: `segurar_xicara_janela`
    com `expr_preocupacao` (uma vez por parada).
17. Descanso na parede ganha rosto: melancolia pós-janta,
    preocupação antes.
18. Café na janela: fase `peitoril` —
    `apoiar_xicara_peitoril` com melancolia antes do frio.
19. Fase `persiana` — `fechar_persiana` com resignação
    antes do bocejo de saída (pulável como o resto).

## Inspeção dos 10 objetos com o corpo da onda 7

20. Violão: tirar do suporte e `dedilhar_violao` ao
    examinar.
21. Violão girar cicla dedilhar → afinar.
22. Violão devolver: `pousar_violao`.
23. Foto examinar: `olhar_fotografia` perto do peito.
24. Foto girar cicla enxugar → olhar → endireitar.
25. Foto devolver: `guardar_fotografia`.
26. Papagaio examinar: `oferecer_semente_papagaio`.
27. Papagaio girar cicla fruta → semente.
28. Xícara examinar: `segurar_xicara_janela`.
29. Xícara girar cicla apoiar no peitoril → segurar.
30. Janela examinar: `olhar_janela_noite`.
31. Janela girar cicla cortina → `fechar_persiana` →
    limpar → olhar a noite.
32. Caderno girar cicla escrever → `dobrar_carta`.
33. Mural girar ganha `dobrar_carta` no ciclo.
34. Caixinha girar cicla `abrir_envelope` → rosquear →
    revirar.
35. Bancada girar ganha `verificar_oleo_carro` →
    `abrir_capo_carro` → `fechar_capo_carro` no ciclo.
36. Expressões de inspeção da onda 7: foto/janela
    melancolia, papagaio/caderno/caixinha timidez,
    xícara saciedade, mural resignação, relógio assombro,
    bancada preocupação.
37. Encerrar a inspeção para os loops/segura novos
    (dedilhar, olhar foto/janela, segurar xícara, semente,
    peitoril, persiana, envelope, carta, capô…) — nada
    vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 7

Timers guardados por etapa/cutscene/corpo livre: pular
não vaza animação.

38. Rádio sintonizando: `expr_preocupacao`.
39. Rádio morto, enxugando: `expr_melancolia`.
40. Recomposição ao assoar o nariz: `expr_resignacao`.
41. Escolha ajudar: Marta `expr_timidez` ao conferir a
    febre dela.
42. Escolha recusar: `expr_desdem` quando ele vira as
    costas.
43. Carro empurrado: `abrir_capo_carro` com peso.
44. Depois `verificar_oleo_carro` na vareta.
45. Depois `fechar_capo_carro` antes de subir no capô.
46. Abrigo atrás do carro: `expr_assombro` no susto,
    depois vigília.
47. Tiros do Farol: `expr_assombro`, depois vigília.
48. Reconhecimento: Kaick `expr_euforia`.
49. Soltar o abraço: Marley `expr_euforia`.
50. Suprimento foto: moldura com melancolia e
    `olhar_fotografia` em sequência.
51. Suprimento comida amarrado: `expr_saciedade`.
52. Item comida: `expr_saciedade` ao cortar/comer.
53. Item água: saciedade depois de enxaguar a boca.
54. Item kit/bandagem: resignação durante o curativo.
55. Efeito interrompido por golpe: `expr_resignacao`.
56. Sintomas exposto/contaminado: `expr_preocupacao`
    no aviso (crítico continua enjoo).
57. Contaminado atacando: `expr_assombro` no bote.

## Voz com as emoções da onda 7

58. `melancolia` na tabela de voz (lento, soprado, final
    que cai sem choro).
59. `euforia` (mais rápido e largo que a empolgação).
60. `timidez` (baixo, pausas de procurar coragem).
61. `preocupacao` (contido, tremor leve, pausa de varrer).
62. `assombro` (faixa larga, ataque súbito, final
    suspenso).
63. `resignacao` (o mais lento e baixo, sem desespero).
64. `saciedade` (macio, final que pousa).
65. `desdem` (seco, faixa estreita, final cortado).
66. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem
    preocupação" não vira preocupação — QA).
67. Rubricas novas na inferência (`(melancólico)`,
    `(eufórico)`, `(tímida)`, `(preocupado)`,
    `(assombrado)`, `(resignado)`, `(satisfeito)`,
    `(com desdém)`…).
68. `_emocao_da_acao`: `expr_*` da onda 7 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA:
    PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

69. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_prompt_casa`), exposto na `tabela_niveis()`.
70. Prompt da exploração da casa recalculado na taxa do
    nível: Baixa 0,2 s, Média 0,12 s, Alta todo frame —
    mover de verdade recalcula na hora, o botão nunca
    atrasa. QA mede intervalo e não-revarredura.
71. Grupo `inspecionaveis_casa` cacheado na primeira
    varredura do prompt (sem alocar array do grupo a cada
    scan; visibilidade conferida nó a nó como antes).
72. Cache da expressão da fala por legenda exata (teto
    64, despeja metade): pré-aquecer e falante não
    revarrem a rubrica. QA mede o hit.
73. Cache do gesto da fala, mesmo teto/despejo. QA mede
    o hit.
74. Cache de inferência de emoção despeja a metade mais
    antiga no teto, não o cache inteiro — a fala recente
    da cena continua acertando. QA enche além do teto e
    mede tamanho + hit.
75. HUD: limpar legenda já limpa não reposiciona nem suja
    o canvas (gameplay chama `""` por frame).
76. HUD: botões Girar da inspeção com estado guardado —
    assentado não reescreve `disabled`/`modulate`.
77. Câmera: transform assentado (inspeção/janela/foco/
    transição parados) não reescreve a câmera todo frame;
    contador `escritas_camera` pro QA medir.
78. `visual.parametros_luz_destaque(nivel)` cacheado e
    somente-leitura por nível — inspeção não aloca
    dicionário novo por objeto (QA confere read-only e
    valores).

## Contagem

**78 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 43 animações
da onda 7, 25 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: rede
  (`deitar_rede`/`balancar_rede`/`levantar_rede` — a rede
  saiu dos 10 inspecionáveis na curadoria, sem âncora de
  gameplay), `girar_chave_ignicao`/`ajustar_espelho_carro`
  (nascem sentados no carro; nenhum contexto sentado no
  carro é encenado), `abrir_chuveiro`/`fechar_chuveiro`/
  `enxugar_cabelo_toalha`/`aparar_barba` (sem banho
  encenado), `ajustar_antena_tv` (TV da cena do sofá é
  controle remoto, não antena), `sentar_poltrona`/
  `levantar_poltrona` (poltrona não é inspecionável nem
  âncora), `acender_abajur`/`apagar_abajur`/
  `ajeitar_travesseiro` (sem objeto curado), 
  `empurrar_bicicleta` e guarda-chuva (sem bicicleta/
  chuva encenadas na rota).
- FK sem IK continua: dedilhar violão e folhear livro
  nascem sentados e tocam em pé na inspeção/mesa (pose do
  corpo da onda 7, sem assento garantido), capô/óleo na
  bancada e no carro da rota são pose + tempo sem grudar
  na peça, escada de mãos ocupadas não trava o controle.
- A verificação rodou sobre personagem/mundo da onda 7
  (frentes da onda 8 em edição na árvore no momento);
  integração final com animação/casa 8 precisa re-rodar
  QA8 + regressões na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não FPS
  no aparelho: Baixa/Média/Alta no iPhone 13 (calor,
  queda de FPS, prompt na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
