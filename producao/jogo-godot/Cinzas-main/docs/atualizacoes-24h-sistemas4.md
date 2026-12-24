# Atualizações 24h — Onda 4: sistemas (integração ondas 2–3)

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`,
`scripts/audio_sintetico.gd` + QA novo. Roteiro/falas intactos
(nenhum texto alterado; a ação antiga do diretor executa com o
corpo novo, emoção/gesto são lidos das falas existentes).
Nada publicado.

Verificação (HOME isolado, Godot 4.3 headless, zero
`SCRIPT ERROR` em todas): QA novo `qa_24h_sistemas4` **50/50**,
regressões `qa_24h_sistemas3` 28/28, `qa_24h_sistemas2` 38/38,
`qa_24h_cutscenes` 99 ok/0 falha, `qa_playthrough
--cenario=menu` 17/17 e `--cenario=playthrough
--escolha=ajudar --prologo=pular` 60/60. (A primeira rodada do
QA novo pegou a frente de animação 4 no meio da edição de
`personagem.gd` — parse error dela, não desta frente; os
defeitos abaixo foram reproduzidos antes/depois no mesmo QA.)

## Os defeitos que travavam a integração

1. `_anim_parar_em` só decrementava no diretor do prólogo:
   loop/segura iniciado na exploração, inspeção, café, diálogo
   ou capítulo **nunca parava** (folhear, apoiar, espiar,
   abraço vazavam pra pose seguinte). Agora
   `_processar_anim_agendadas` roda no `_process` em todo
   contexto, com o relógio de cena no prólogo e delta real
   fora dele.
2. `_virar180` da inspeção idem: girava só no diretor; na
   exploração o giro travava no meio e o encarar suave ficava
   bloqueado. QA: yaw 0 → 3,14 na exploração.
3. Gestos de raiz (`_gestos_aplicar`) só rodavam no prólogo e
   na exploração: gesto pedido no capítulo acumulava na lista
   sem aplicar nem expirar. Agora o `_process` aplica fora do
   diretor (sem dobrar dentro dele).
4. Kaick não mora em `_atores`: `_animacao("kaick", …)` e
   `_gesto("kaick", …)` eram no-op silencioso. `_corpo_de` e
   `_gesto` resolvem o Kaick.
5. Duração de parar era 4,0 s genérico: loop cortava no meio
   do ciclo, segura soltava cedo/tarde. Agora vem do
   `info_animacao`: loop = 2 ciclos (clamp 3–7 s), segura =
   dur + 1,2 s, normal = dur + 0,15 s. QA: folhear (3,2 s)
   para em 6,40 s.
6. Renovar loop reiniciava a pose do zero (digitar do WhatsApp
   a cada 2,6 s). Mesma animação já tocando só estende o
   parar — vale pra `_animacao` e pro clipe Mixamo.
7. Lanterna acendendo roubava a animação em curso (placa:
   apontar pro farol morria no clique). Só anima com o corpo
   livre.
8. Expressão de cena posta antes do `_dizer` era apagada pelo
   foco da primeira fala (recomposição perdia a determinação).
   Rádio, recomposição, resgate, escolha, abraço, tiros e
   primeiro contaminado põem expressão/gesto **depois** do
   diálogo enfileirar.

## Diretor do prólogo com o corpo das ondas 2–3 (remap)

A ação do roteiro não muda; quem executa muda:

9. `digitar` → `celular_duas_maos` (polegares alternam).
10. `mexer_celular` → `celular_uma_mao` (sofá, distraído).
11. `comer` sentado → `comer_colher` (com som de colher).
12. `abracar` → `abracar_forte`.
13. `proteger_rosto` → `cobrir_rosto` (explosão).
14. Todos riem sentado sem clipe Mixamo → `rir_mesa` (antes
    fallback vazio: nada acontecia).

## Falante e ouvintes

15. Ouvinte sem ação explícita alterna escuta com repertório
    (`escuta`/`escuta_so`/`por_favor`), determinístico pela
    fala — sem sorteio novo a cada passo.
16. Falante sem `expr_` declarado no passo ganha a expressão
    inferida da rubrica (antes ficava com a cara do passo
    anterior).
17. Falante em pé, sem gesto/animação explícitos, gesticula
    pelo conteúdo da fala (`_gesto_da_fala`).
18. `_expressao_da_fala` lê 14 rubricas novas: pânico, luto
    (soluçando), ansiedade, gratidão, determinação, esperança,
    culpa, frustração, curiosidade, nojo, orgulho, ternura,
    serenidade, tédio.
19. `_gesto_da_fala` lê 13 gestos do conteúdo: `silencio_dedo`,
    `segura_ai`, `olha_ali`, `por_favor`, `desculpa_maos`,
    `acalmar_palma`, `respira_fundo`, `mao_peito`, `tanto_faz`,
    `contar_dedos`, `escuta_so`, `vem_ca`, `pergunta_palmas`.
20. Foco do diálogo do capítulo aplica expressão **e** gesto
    em quem fala (Kaick/Marta inclusos; sentado não gesticula
    em pé).

## Inspeção dos objetos em duas fases

Pegar → examinar → devolver, cada tipo com seu corpo:

21. Caderno/desenho: `pegar_caderno` → `folhear_caderno`.
22. Caixinha: `pegar_caixinha` → `abrir_caixinha`.
23. Relógio cuco: `examinar_relogio` (loop, mão no queixo).
24. Bancada: `apoiar_bancada` (loop, peso nas mãos).
25. Papagaio: `papagaio_mao` → `alimentar_papagaio`.
26. Janela: `abrir_janela` → `espiar_janela` →
    `fechar_janela` ao devolver.
27. Foto: `pegar_retrato`.
28. Quadro/mural: examinar → `pendurar_quadro` (endireita).
29. Devolver peça que pega: `devolver_objeto` (estende, solta
    abrindo os dedos).
30. Encerrar inspeção para loop/segura da peça (folhear,
    apoiar, espiar, alimentar, pendurar, violão, papagaio) —
    nada vaza pra exploração.
31. Expressão por tipo com repertório novo: foto/gato/casinha
    ternura, instrumento/janela/xícara/planta/rede
    serenidade, caderno/desenho/mural orgulho,
    relógio/caixinha/móbile/sino/vitrola/ventilador/adega/
    mesa/churrasqueira curiosidade, papagaio alegria, bancada
    concentração.

## Casa, café e lanterna

32. Café na janela: beber com `expr_serenidade` (era alegria).
33. Sair do café: `bocejar` (noite longa).
34. Lanterna de peito: `acender_luz`/`apagar_luz` no corpo.

## Capítulo 1 com o corpo das ondas 2–3

35. Rádio: ansiedade + `escuta_so`.
36. Recomposição: `sentar_chao_cruzado` (era só agachado).
37. Recomposição: determinação + `respira_fundo`.
38. Recomposição levanta na rubrica final pelo tempo real da
    fila (exibição + intervalos) com `levantar_chao` — era
    tween fixo de 17 s dessincronizado da legenda.
39. Pular a recomposição não deixa Marley sentado andando.
40. Escombros: `empurrar` + `espirrar` agendado (poeira).
41. Pegar a porta: `segurar_caixa` (peso nos braços).
42. Apoiar a ponte: `colocar_caixa_chao`.
43. Mochila: `pegar_mochila_chao`.
44. Foto dos pertences: `pegar_retrato` + esperança.
45. Garrafa: `pegar_garrafa`.
46. Faca e demais pertences: `pegar_objeto`.
47. Resgate: Marta `chorar_contido` + luto sob a viga.
48. Resgate: Marley `consolar`.
49. Fim do resgate: Marta gratidão, Marley `segurar_mao`.
50. Escolha ajudar: `consolar` + gratidão dela.
51. Escolha recusar: `cruzar_bracos` + culpa; ela `solucar`.
52. Viga: `pegar_caixa_chao`.
53. Carro: `empurrar`.
54. Corda: `segurar_corrimao` (mão desliza na corda).
55. Madeira da fenda: `pegar_caixa_chao`.
56. Abrigo atrás do carro: `cobrir_rosto` + pânico.
57. Placa: `procurar_bolso` → `apontar_longe` + determinação.
58. Primeiro contaminado levanta: pânico + `segura_ai`.
59. Tiros do Farol: ansiedade.
60. Reconhecimento: Kaick `apontar_longe`.
61. Reconhecimento: Marley `mao_no_peito` + esperança.
62. Abraço do reencontro: os dois em `abracar_forte`,
    gratidão/alegria (`_iniciar_abraco_kaick`).
63. `soltar_abraco` agendado pros dois.
64. Suprimento foto: `pegar_retrato` + esperança.
65. Suprimento água: `pegar_garrafa`.
66. Suprimentos em caixa: `pegar_caixa_chao`.
67. Pickup kit médico: `pegar_caixa_chao`.
68. Pickup espingarda: `segurar_caixa`.
69. Pickup pistola: `inspecionar_objeto` + ansiedade.
70. Pickup máscara/loot: `inspecionar_objeto`/`pegar_objeto`.
71. Mover a estrutura da saída: `segurar_caixa`.
72. Kaick sustentando: `segurar_caixa` + determinação.
73. Despedida: `apertar_mao` dos dois + gratidão do Kaick.
74. Aceno do Kaick agendado depois da travessia.

## Voz com as emoções novas

75. `ansiedade` na tabela de voz (rápido, agudo, tremor).
76. `panico` (urgência com medo, sopro e tremor altos).
77. `determinacao` (firme, final que pousa).
78. `esperanca` (final suspenso pra cima).
79. `gratidao` (quente e devagar).
80. `culpa` (baixo, pausas longas, final arrastado).
81. `frustracao` (tenso e seco, ataque duro).
82. `serenidade` (lento, faixa estreita).
83. `curiosidade` (pergunta na voz).
84. `nojo` (aspereza, banda estreita).
85. Léxico de inferência das emoções novas (fronteira de
    palavra e negação colada valem igual).
86. Rubricas novas na inferência (`(ansioso)`, `(em pânico)`,
    `(determinado)`, `(grato)`, `(culpado)`, `(frustrado)`,
    `(sereno)`, `(curioso)`, `(soluçando)`…).
87. `_emocao_da_acao`: `expr_*` das ondas 2–3 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA: PCM de
    ansiedade ≠ neutro na mesma fala; 7 inferências certas.

## Performance por nível (Baixa/Média/Alta/Automática)

88. Teto de pré-aquecimento de voz por nível no `_dizer`:
    Baixa 2 falas, Média 4, Alta livre — o worker (1 por vez)
    não disputa CPU com o jogo enfileirando a cena inteira no
    aparelho fraco; o intervalo pré-aquece a seguinte.
89. Abertura do prólogo respeita o mesmo teto.
90. Intervalo do prólogo na Baixa pré-aquece só a próxima
    fala (Média/Alta: as duas seguintes).
91. Ponto do café cacheado: era varredura do grupo de
    inspecionáveis **por frame** na exploração pós-janta.
92. Scan de inspecionável com throttle de 0,12 s no prompt
    (QA: 1 scan em 5 frames parado), com varredura imediata
    ao mover >0,35 m ou virar >0,5 rad desde o último scan e
    forçada no interagir — prompt não atrasa ao chegar.
93. Câmera: varredura final cacheada em pose parada (diálogo
    parado não paga `cast_motion` todo frame; QA: 1 varredura
    em 3 chamadas na mesma pose).

## Contagem

**93 itens** nesta onda (agrupando repertórios: as 14
rubricas, os 13 gestos e os tipos de inspeção contam como
item de tabela cada, não um por nome).

## Limites honestos

- FK sem IK continua: mão não "gruda" no objeto/personagem;
  abraço, segurar mão e consolar são pose + tempo, o contato
  fino depende da posição que a encenação já tinha.
- Animações de escada nomeadas (`subir_escada`/
  `descer_escada`/`segurar_corrimao` em loop) **não** foram
  ligadas na locomoção da exploração: quem manda ali é a
  marcha procedural + camadas de inclinação/degrau das ondas
  2–3 (já ligadas via `inclinacao_terreno`/`avisar_degrau`
  do player); trocar por loop nomeado brigaria com a
  velocidade real do analógico. `segurar_corrimao` entrou na
  corda do canal, onde a mão desliza de verdade.
- Sentar/levantar de banco/degrão, bater/trancar porta,
  atender/guardar celular, encher copo/lavar mãos e higiene
  seguem sem chamador: não há momento encenado pra eles no
  prólogo/capítulo atuais sem inventar cena fora do roteiro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
- QA headless prova nomes de animação, tempos, expressões,
  PCM e contadores — não prova que o abraço/contato lê bem
  no iPhone 13. Isso é o teste do Pietro.
