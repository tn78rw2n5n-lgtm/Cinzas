# Atualizações 24h — Onda 7: sistemas (integração onda 6)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas7`) e expectativas atualizadas nos QA das
ondas 5/6 onde o comportamento mudou de propósito.
Roteiro/falas intactos (nenhum texto alterado; emoção/gesto
lidos das falas existentes). Nada publicado.

Verificação (cópia isolada em /tmp, HOME isolado, Godot 4.3
headless, zero `SCRIPT ERROR` em todas): QA novo
`qa_24h_sistemas7` **88/88**, regressões `qa_24h_sistemas6`
90/90, `qa_24h_sistemas5` 75/75, `qa_24h_cutscenes` 99/99,
`qa_24h_audio_perf` 0 falhas, `qa_playthrough --cenario=menu`
17/17 e `--cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60. A regressão pegou dois vazamentos
antes do fechamento (escuta do degrau segurando o sentar e
timer de item disparando no item seguinte — itens 18 e 77);
corrigidos no código e re-rodados verdes.

## Diretor do prólogo com o corpo da onda 6

1. `servir_mesa` → `pegar_panela` (panela com as duas mãos;
   `passar_cafe` é coador, não jantar).
2. `lavar_louca` → `lavar_prato` na pia.
3. Marquise lavou → `secar_prato` em sequência (guardado
   pelo prólogo, não vaza pra exploração).
4. Marquise pegou a panela → `tampar_panela` em sequência.
5. `levantar_sofa` → `levantar_sofa_deitado` (empurra com
   as duas mãos e senta).
6. `verificar_febre` → `medir_temperatura_outro` (mão na
   testa do outro).
7. Amaric entra em casa → `pendurar_chave` no gancho.
8. Cena do sofá: `ajeitar_almofada` antes de `deitar_sofa`
   (deitar direto era pop de pose).
9. Sofá: `pegar_controle_tv` → `trocar_canal_tv` até o
   celular vibrar e mandar na cena.
10. Ouvinte ganha `espera_um_pouco`/`chega_mais`/
    `abaixa_cabeca` no repertório de escuta.
11. Ouvinte sentado à mesa mexe o café (`mexer_cafe_xicara`,
    loop sentado).
12. Ouvinte sentado cruza a perna
    (`sentar_sofa_perna_cruzada`) no repertório de mesa.

## Falante: expressão e gesto lidos da fala

13. `_expressao_da_fala` lê as 8 rubricas novas: admiração,
    desapontamento, empolgação, constrangimento, enjoo,
    pressa, dor contida (antes do sofrimento genérico) e
    vigília.
14. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `olha_cima`, `abaixa_cabeca`, `chega_mais`,
    `espera_um_pouco`, `mostra_isso`, `esconde_isso`,
    `segura_firme`, `solta_devagar` (antes dos genéricos
    que roubariam a frase).

## Exploração, escada e café

15. Escada pós-janta sobe `subir_escada_cansado` (tronco
    dobra, mão no corrimão).
16. Escada pós-janta desce `descer_escada_cansado`.
17. Parado no degrau: `parar_degrau_escuta` escuta a casa
    antes de decidir sentar.
18. Segunda sentada no degrau é `sentar_degrau_lateral`
    (sentar tem prioridade: cede a escuta em curso).
19. Levanta do jeito que sentou: `levantar_degrau_lateral`
    quando sentou de lado.
20. Parado >8 s na exploração: `apoiar_parede_descanso`
    uma vez por parada (andar rearma; escada não usa).
21. Pegar café: `pegar_copo_armario` → passar café →
    pegar a xícara cheia (antes o café nascia pronto).
22. Café na janela: `expr_admiracao` ao apoiar e olhar a
    noite.

## Inspeção dos 10 objetos com o corpo da onda 6

23. Foto girar cicla enxugar o rosto → `ajustar_quadro_parede`.
24. Foto devolver endireita o retrato na parede.
25. Quadro girar: `ajustar_quadro_parede` com as duas mãos.
26. Mural girar cicla anotar → `ajustar_quadro_parede`.
27. Relógio girar cicla alcançar o cuco →
    `ajustar_quadro_parede`.
28. Papagaio girar: `colher_fruta` (oferece uma fruta).
29. Xícara devolver: `guardar_copo_armario` alcançando alto.
30. Encerrar a inspeção para os loops/segura novos (quadro,
    fruta, escuta no degrau, descanso) — nada vaza.

## Capítulo 1 com o corpo da onda 6

Timers guardados por etapa/cutscene: pular não vaza animação.

31. Rádio: `girar_antena_radio` escutando entre as sintonias.
32. Rádio morrendo: `trocar_pilha_radio` na pinça antes de
    enxugar o rosto.
33. Recomposição sentado: `trocar_curativo` com
    `expr_dor_contida`.
34. Escombros: `expr_dor_contida` e descanso de ombro na
    parede depois de empurrar/tossir.
35. Garrafa dos pertences: `enxaguar_boca` de cinza depois
    de pegar.
36. Faca do pai: `expr_admiracao` ao pegar.
37. Resgate: Marta `expr_dor_contida` sob a viga, depois
    `expr_desespero` quando percebe que não sai sozinha.
38. Escolha ajudar: `medir_temperatura_outro` nela antes
    de seguir pra avenida.
39. Escolha recusar: `expr_constrangimento` quando ele
    vira as costas (a teimosia não segura).
40. Empurrar o carro: descanso na parede antes de subir
    no capô.
41. Corda do canal: `expr_dor_contida` + gesto
    `segura_firme`.
42. Abrigo atrás do carro: `expr_pressa` no susto, depois
    `expr_vigilia` varrendo a praça.
43. Tiros do Farol: `expr_vigilia` depois do alerta.
44. Placa da Farolândia: gesto `olha_cima` pro farol alto
    depois de apontar.
45. Confronto fechado: `expr_enjoo` do cheiro dos
    contaminados.
46. Reconhecimento: Kaick `expr_empolgacao` antes do
    `fica_perto`.
47. Soltar o abraço: Marley `expr_empolgacao`, o plano
    volta a andar.
48. Saída da praça: `abrir_portao` na estrutura (puxa e
    recua abrindo caminho).
49. Despedida: `fechar_portao` atrás dos dois.
50. Suprimento comida: `amarrar_sacola` depois de guardar
    na mochila.

## Item usado e corpo do sistema

Só com o corpo livre e fora de cutscene.

51. Kit/bandagem: `expr_dor_contida` durante o curativo.
52. Água: `enxaguar_boca` depois de fechar a garrafa.
53. Sangramento abrindo: `expr_dor_contida` no aviso.
54. Efeito interrompido por golpe: `expr_desapontamento`.
55. Contaminação crítica: `expr_enjoo` no aviso.

## Voz com as emoções da onda 6

56. `admiracao` na tabela de voz (faixa aberta, final
    suspenso).
57. `desapontamento` (final que desce e não volta).
58. `empolgacao` (rápido e largo, sem virar urgência).
59. `constrangimento` (baixo, pausas de procurar a palavra).
60. `enjoo` (aspereza e banda estreita, segura o ar).
61. `pressa` (cortado, pausas curtas, sem tremor de pânico).
62. `dor_contida` (pequeno e soprado, segura o gemido).
63. `vigilia` (contido, pausa de escuta entre frases).
64. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem pressa"
    não vira pressa — QA).
65. Rubricas novas na inferência (`(admirado)`,
    `(desapontada)`, `(empolgado)`, `(constrangido)`,
    `(enjoado)`, `(com pressa)`, `(com dor)`,
    `(vigiando)`…).
66. `_emocao_da_acao`: `expr_*` da onda 6 vira emoção de
    voz própria — rosto e voz dizem a mesma coisa. QA: PCM
    de admiração/empolgação/enjoo/dor/vigília ≠ neutro na
    mesma fala; 16 inferências certas.

## Performance por nível (Baixa/Média/Alta/Automática)

67. `otimizacao.gd` vira fonte única dos tetos novos
    (`intervalo_andar_casa`, `intervalo_viewport_camera`,
    `alcance_lanterna`), expostos na `tabela_niveis()`.
68. Andar da casa assentado (térreo/2º andar) varre na
    taxa do nível: Baixa 0,3 s, Média 0,18 s, Alta 0,08 s —
    escada e mudança de altura varrem na hora, limite de
    pitch nunca atrasa. QA mede intervalo e não-revarredura.
69. Rect do viewport da câmera conferido na taxa do nível
    (Baixa 0,5 s, Média 0,3 s, Alta 0,15 s); entre
    conferências o cache manda o FOV.
70. Far da câmera só escreve quando o nível muda (array
    novo + escrita todo frame, não).
71. Lanterna de peito com alcance por nível: Baixa 11 m,
    Média 13 m, Alta 15 m (ângulo/leitura intactos).
72. Cache da inferência de emoção por texto exato (teto
    48): pré-aquecer, tocar e envelope resolvem a mesma
    fala sem revarrer o léxico 3×. QA mede o hit.
73. Duck de diálogo: `volume_db` assentado não reescreve
    os players todo frame (só muda >0,05 dB).
74. Luz de preenchimento do rosto: energia assentada não
    reescreve a luz.
75. HUD: pausa/status/WhatsApp/notificação com visível e
    alfa guardados — assentado não suja o canvas a 60 Hz.
76. `visual.parametros_luz_destaque(nivel)` fonte única
    dos parâmetros da luz de inspeção (QA confere sem
    criar luz; `luz_destaque` lê daqui).
77. Timer de item usado com sequência do uso: o enxaguar
    da água não dispara no meio do comer se o jogador
    encadear usos (regressão pegou).

## Contagem

**77 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 43 animações
da onda 6, 29 ganharam chamador real nesta integração
(+ `deitar_sofa`, que já tinha);
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: `puxar_lencol`/`rolar_cama`
  (nenhum dos 10 inspecionáveis é cama), `abrir_forno`/
  `fechar_forno` (forno não é objeto curado nem cena
  encenada), `lavar_cabelo` (sem banho encenado),
  `aplicar_pomada` (nasce sentado; nenhum contexto sentado
  pede pomada hoje), `acender_vela`/`apagar_vela_sopro`
  (vela seria prop inventado nos escombros),
  `varrer_quintal`/`juntar_folhas`/`regar_horta`/
  `carregar_balde`/`despejar_balde` (rotina de NPC do
  quintal é da frente casa/mundo, não do gameplay).
- FK sem IK continua: escada cansada é pose + tempo; a mão
  procura o corrimão sem grudar nele, sentar de lado no
  degrau é visual (o controle continua ativo pra levantar
  andando) e o descanso na parede não exige parede real
  atrás — é ombro encostado no ar se parar no meio do
  cômodo (só dispara parado >8 s, fora da escada).
- Throttles, cache e guardas de escrita são tetos medidos
  por contador/intervalo no QA headless, não FPS no
  aparelho: Baixa/Média/Alta no iPhone 13 (calor, queda de
  FPS, prompt na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
