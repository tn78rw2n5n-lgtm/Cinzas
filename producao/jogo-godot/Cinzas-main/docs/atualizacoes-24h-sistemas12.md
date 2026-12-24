# Atualizações 24h — Onda 12: sistemas (integração onda 11)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas12`). Roteiro/falas intactos (nenhum texto
alterado; emoção/gesto lidos das falas existentes). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa12-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA11 re-rodado na árvore assentada
com animação/casa 11 integradas — **101/101**, como a onda
11 pediu. Depois: QA novo `qa_24h_sistemas12` **108/108**,
regressões `qa_24h_sistemas11` 101/101,
`qa_24h_sistemas10` 103/103, `qa_24h_sistemas9` 99/99,
`qa_24h_sistemas8` 105/105, `qa_24h_sistemas7` 89/89,
`qa_24h_sistemas6` 92/92, `qa_24h_sistemas5` 77/77,
`qa_24h_sistemas4` 50/50, `qa_24h_cutscenes` 99 ok,
`qa_24h_audio_perf` 0 falhas, `qa_playthrough
--cenario=menu` 17/17 e `--cenario=playthrough
--escolha=ajudar --prologo=pular` 60/60. A cópia de QA é a
árvore assentada da onda 11 + os 6 arquivos desta frente —
a edição em andamento das frentes animação/casa da onda 12
(`personagem.gd`/`mundo.gd` mexidos durante a rodada) não
entrou; a integração final com animação/casa 12 assentadas
precisa re-rodar QA12 + regressões, igual ao ciclo
anterior. A regressão pegou a conferência de hora do
caderno na 6ª visita roubando o jornal da 5ª do QA11
(visitas são cumulativas); ela foi pra 7ª visita e
QA11/QA12 voltaram verdes sem mudar expectativa antiga.
Dois substrings também foram pegos pelo QA novo:
"intimidade" contém "timida" (a rubrica lia timidez) e
"expr_sonolencia" contém "expr_sono" (a voz lia sono) —
as leituras novas entraram antes das antigas.

## Diretor, cozinha e ouvinte com o corpo da onda 11

1. `abrir_porta` → `abrir_porta_quarto_devagar` (remap do
   diretor; é a porta do prólogo).
2. `fechar_porta` → `fechar_porta_quarto_devagar`.
3. `sentar_janela` → `sentar_peitoril_janela`.
4. `levantar_janela` → `levantar_peitoril_janela`.
5. `pentear_cabelo` → `pentear_cabelo_espelho`.
6. `ajeitar_camisa` → `ajeitar_camisa_espelho`.
7. Marquise soprou a xícara → `por_copo_criado_mudo` em
   sequência (guardado pelo prólogo, corpo em pé e
   animação predecessora — timer de remap não vaza pra
   cadeia).
8. Pôs o copo → `conferir_hora_relogio`.
9. Ouvinte sentado à mesa bebe água
   (`beber_agua_criado_mudo`).
10. Josias sentado guarda os óculos
    (`guardar_oculos_criado_mudo`).
11. Marquise em pé ouvindo ajusta o ventilador de mesa
    (`ajustar_ventilador_mesa`, loop).
12. Marquise em pé confere a hora (`conferir_hora_relogio`,
    segura).
13. Marquise em pé põe o celular pra carregar
    (`carregar_celular_tomada`).

## Falante: expressão e gesto lidos da fala

14. `_expressao_da_fala` lê as 8 rubricas novas: abrigo,
    sobressalto, sonolência, intimidade, pudor, desvelo,
    quietude e aguardo (intimidade antes da timidez;
    sonolência com termo próprio — "sonolento" continua
    sono; abrigo sem "abrigado", que é obrigado).
15. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `vem_quarto`, `olha_rua`, `traz_lanterna`,
    `poe_celular_carregar`, `senta_peitoril`,
    `fecha_janela_gesto`, `acende_luz_gesto`,
    `vem_banheiro` (antes dos genéricos que roubariam a
    frase — "vem pro quarto" não é o `vem_ca`, "senta no
    peitoril" não é o `senta_ai`, "fecha a janela" não é
    o `fecha_porta_gesto`).

## Exploração e café na janela

16. Descanso na parede: aconchego assenta em
    `expr_sonolencia` (timer guardado pela
    exploração/animação).
17. Café na janela, apoiar: devaneio vira
    `expr_quietude` com a noite assentada.
18. Café na janela, vestir o casaco: aconchego assenta
    em `expr_abrigo`.

## Inspeção dos 10 objetos com o corpo da onda 11

Ciclos estendidos no fim (giros antigos intactos,
regressões 4–11 continuam valendo nos primeiros giros):

19. Violão girar ganha `pendurar_mochila_cabide_quarto`
    no ciclo.
20. Foto girar ganha `pentear_cabelo_espelho` no ciclo.
21. Papagaio girar ganha `acenar_janela_rua` no ciclo.
22. Xícara girar ganha `beber_agua_criado_mudo` no ciclo.
23. Xícara girar ganha `por_copo_criado_mudo` no ciclo.
24. Janela girar ganha `olhar_rua_janela` no ciclo.
25. Janela girar ganha `fechar_tranca_janela` no ciclo.
26. Caderno girar ganha `procurar_lanterna_gaveta` no
    ciclo.
27. Caixinha girar ganha `dobrar_pijama_cama` no ciclo.
28. Bancada girar ganha `pegar_tenis_prateleira` no
    ciclo.
29. Bancada girar ganha `por_tenis_prateleira` no ciclo.
30. Mural girar ganha `conferir_hora_relogio` no ciclo.
31. Relógio girar ganha `por_despertador_criado_mudo` no
    ciclo.
32. Relógio girar ganha `desligar_despertador_criado_mudo`
    no ciclo.
33. Caderno sétima visita examina conferindo a hora
    (`conferir_hora_relogio`, segura; a 5ª continua
    jornal e a 6ª também, como o QA11 espera).
34. Encerrar a inspeção para os loops/segura novos
    (pijama, lençol, ventilador, lanterna, pia, escova,
    espelho, rua, relógio) — nada vaza pra exploração.

## Capítulo 1, item e sistemas com a onda 11

Timers guardados por etapa/cutscene/sequência do item:
pular não vaza animação.

35. Rádio entre sintonias: `expr_aguardo` depois da
    inquietação.
36. Recomposição, plano assentado: `expr_quietude`
    depois da mansidão.
37. Escolha ajudar: Marta `expr_desvelo` depois da
    cumplicidade.
38. Escolha recusar: `expr_pudor` depois do aperto no
    peito.
39. Reconhecimento: Marley `expr_intimidade` depois da
    leveza.
40. Tiros do Farol: `expr_sobressalto` depois da
    vigília.
41. Item água: `expr_quietude` depois da leveza.
42. Sintomas exposto: `expr_aguardo` depois do aperto
    no peito.
43. Suprimento comida: `expr_desvelo` depois da
    cumplicidade.

## Voz com as emoções da onda 11

44. `abrigo` na tabela de voz (quente e fechado, final
    que pousa dentro).
45. `sobressalto` (ataque seco, faixa larga, final que
    não assenta).
46. `sonolencia` (o mais lento e pesado, pausa longa).
47. `intimidade` (perto e macio, final suspenso).
48. `pudor` (contido e baixo, final que se esconde).
49. `desvelo` (quente e atento, final que pousa
    cuidando).
50. `quietude` (lento e assentado, final que desce
    macio).
51. `aguardo` (contido e suspenso, final que espera
    resposta).
52. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem abrigo"
    não vira abrigo — QA).
53. Rubricas novas na inferência (`(em abrigo)`,
    `(sobressalto)`, `(olhos pesados)`,
    `(com intimidade)`, `(com pudor)`, `(com desvelo)`,
    `(em quietude)`, `(aguardando)`…).
54. `_emocao_da_acao`: `expr_*` da onda 11 vira emoção
    de voz própria — rosto e voz dizem a mesma coisa
    (sonolência lida antes do sono, substring). QA: PCM
    das 8 ≠ neutro na mesma fala; 16 inferências certas.

## Performance por nível (Baixa/Média/Alta/Automática)

55. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_brilho_celular`), exposto na
    `tabela_niveis()`.
56. Emissão da tela do celular (brilho da notificação)
    escrita na taxa do nível: Baixa 0,05 s, Média
    0,025 s, Alta todo frame — o brilho decai pelo
    relógio real, só a escrita no material respira, e o
    valor final assentado escreve uma vez; contador
    `_celular_brilho_escritas`. QA mede ≤3 escritas em 6
    frames na Baixa.
57. Câmera: enquadramento cinematográfico assentado
    (mesmo ativo/lado) não reescreve; contador
    `escritas_cine`.
58. Câmera: limites do cômodo assentados não reescrevem
    teto/piso (com transição de andar em curso, o
    instantâneo continua mandando); contador
    `escritas_limites_comodo`.
59. HUD: letterbox assentado não acorda nem conta
    escrita; só a mudança conta em `escritas_hud`.
60. HUD: fade assentado não reescreve nem conta.
61. HUD: flash assentado não reescreve nem conta.
62. Ambiente: qualidade assentada não revarre os slots
    nem reescreve teto/intervalo; contador
    `escritas_qualidade`.
63. Trilha da noite: peso do piano assentado não acorda
    o `_process`; contador `escritas_peso_piano`.
    `visual.estado_cache` enxerga perfis de cômodo e luz
    de destaque, e `limpar_cache` solta os parâmetros da
    luz também (QA confere os dois).

## Contagem

**63 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma; o item 63 junta
trilha + cache visual). Das 44 animações da onda 11, 22
ganharam chamador real nesta integração; as 8 expressões
e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito:
  `acender_luz_corredor`/`apagar_luz_corredor` (o remap
  de luz continua lanterna; corredor sem cena curada),
  `tirar_mochila_cabide_quarto` (a mochila pendura na
  inspeção do violão, sem tirar em cena),
  `estender_lencol_cama`/`sacudir_travesseiro_cama`/
  `por_cobertor_cama` (quarto sem cama curada nos 10
  objetos), `abrir_tranca_janela` (a tranca fecha na
  inspeção da janela, sem abrir em cena),
  `ligar_ventilador_teto`/`desligar_ventilador_teto`
  (ventilador de mesa entra no ouvinte, o de teto não),
  `tirar_celular_tomada` (o celular carrega no ouvinte,
  sem tirar em cena), `pegar_oculos_criado_mudo` (Josias
  guarda os óculos ouvindo, sem pegar de volta em cena),
  `abrir_gaveta_criado_mudo`/`fechar_gaveta_criado_mudo`
  (a gaveta da lanterna abre na inspeção do caderno,
  sem gaveta curada), `acender_luz_banheiro`/
  `apagar_luz_banheiro`/`abrir_torneira_pia_banheiro`/
  `fechar_torneira_pia_banheiro`/`molhar_rosto_pia`/
  `secar_rosto_toalha_banheiro`/
  `pendurar_toalha_banheiro`/`por_pasta_escova_dentes`/
  `enxaguar_escova_dentes` (banheiro explorável sem
  objeto curado nos 10).
- FK sem IK continua: copo/hora na cozinha e na mesa
  são pose + tempo sem grudar na peça, mochila/tênis/
  despertador na inspeção não travam o controle,
  peitoril do remap liga `sentado` pelo corpo da onda
  11 sem assento garantido na janela da cena.
- Escolha ajudar/recusar e reconhecimento ganharam
  timer guardado sem teste novo no QA12 (mesmo desenho
  dos timers já testados de rádio/tiros/suprimento; o
  QA11 também não exercitava esses dois ramos).
- A verificação rodou sobre a árvore assentada da onda
  11 + os 6 arquivos desta frente; integração final com
  as frentes 12 assentadas precisa re-rodar QA12 +
  regressões na árvore assentada.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não
  FPS no aparelho: Baixa/Média/Alta no iPhone 13
  (calor, queda de FPS, brilho do celular) é o teste do
  Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
