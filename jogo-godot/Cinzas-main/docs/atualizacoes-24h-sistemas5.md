# Atualizações 24h — Onda 5: sistemas (integração onda 4)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo.
Roteiro/falas intactos (nenhum texto alterado; ação antiga do
diretor executa com o corpo novo, emoção/gesto lidos das falas
existentes). Nada publicado.

Verificação (cópia isolada em /tmp, HOME isolado, Godot 4.3
headless, zero `SCRIPT ERROR` em todas): QA novo
`qa_24h_sistemas5` **75/75**, regressões `qa_24h_sistemas4`
50/50, `qa_24h_sistemas3` 28/28, `qa_24h_sistemas2` 38/38,
`qa_24h_cutscenes` 99/99, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. O playthrough pegou dois defeitos desta onda antes do
fechamento (itens 63 e 69), corrigidos e re-rodados verdes.

## Diretor do prólogo com o corpo da onda 4 (remap)

A ação do roteiro não muda; quem executa muda:

1. `beijar_cabeca` → `beijar_testa` (segura os ombros, beija,
   confere — o beijo da Marquise antes de sair).
2. `tossir` → `tossir_cotovelo` (escombros, vira o rosto).
3. `servir_mesa` → `passar_cafe` (despeja em círculos servindo
   o arroz do jantar).
4. `lavar_louca` → `limpar_janela` (círculos esfregando na pia).
5. `pegar_controle` → `celular_uma_mao` (controle da TV numa
   mão só, Amaric sentando no sofá).
6. Ouvinte sentado à mesa sem animação em curso ganha corpo de
   mesa da onda 4 — `tamborilar_mesa`, `apoiar_queixo_mesa`,
   `cruzar_pernas_sentado` ou `espreguicar_sentado`,
   determinístico pela fala, nunca pisando em comer/beber/rir
   nem em ação explícita do passo.

## Falante: expressão e gesto lidos da fala

7. `_expressao_da_fala` lê as 8 rubricas novas: saudade,
   desamparo, teimosia, impaciência, dúvida, confiança, sono
   (bocejando vira sono, não tédio) e frio.
8. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
   `vem_comigo`, `fica_aqui`, `abaixa_ai`, `levanta_ai`,
   `olha_pra_mim`, `deixa_comigo`, `confia_em_mim`,
   `sai_da_frente`.

## Inspeção dos 10 objetos: segunda ação no girar

9. Foto: `expr_saudade` (era ternura genérica); girar enxuga
   o rosto (`enxugar_rosto`).
10. Janela: girar cicla `abrir_cortina` → `limpar_janela` →
    `fechar_cortina` → `espiar_janela`.
11. Caderno: primeira visita folheia, segunda escreve
    (`escrever_caderno`); girar também escreve.
12. Mural: girar anota (`escrever_caderno`).
13. Bancada: girar esfrega em círculos (`limpar_janela`).
14. Caixinha: girar rosqueia a tampa (`fechar_garrafa`).
15. Xícara da sacada: examinar bebe olhando a noite
    (`beber_cafe_paisagem`, loop).
16. Expressões novas na inspeção: caderno/desenho confiança,
    mural dúvida.
17. Encerrar a inspeção para os loops/seguras novos (escrever,
    beber, cortina, limpar, fechar garrafa, enxugar) — nada
    vaza pra exploração.

## Casa e café na janela

18. Pegar o café pós-janta: `passar_cafe` no coador e só
    depois `pegar_xicara` (timer guardado pela exploração).
19. Cutscene do café abre a cortina (`abrir_cortina`) antes de
    apoiar na janela.
20. Depois de beber, vento da noite: `esfregar_bracos_frio` +
    `expr_frio` (fase nova "frio", 2,2 s).
21. Saída com bocejo e `expr_sono` (era neutro).

## Capítulo 1 com o corpo da onda 4

Timers de cena guardados por etapa/cutscene: pular não vaza
animação pra cena seguinte.

22. Rádio: `sintonizar_radio` em loop com a pinça enquanto a
    voz fragmenta + `expr_duvida` (era gesto de escuta).
23. Rádio morrendo: `enxugar_rosto` + `expr_desamparo`.
24. Recomposição: `assoar_nariz` entre as falas (depois do
    choro do rádio).
25. Recomposição: `aquecer_maos_sopro` + `expr_frio` antes de
    montar o plano.
26. Resgate: Marta `expr_desamparo`, Marley `ajoelhar` do lado
    dela (era consolar em pé).
27. Resgate: `verificar_pulso` aos 6 s.
28. Resgate: `verificar_febre` aos 9 s.
29. Resgate: `enxugar_lagrima_outro` aos 12 s.
30. Resgate: `oferecer_mao_ajuda` perto do fim do diálogo.
31. Resgate: `puxar_pessoa_chao` com o peso do corpo no fim.
32. Fim do resgate: `levantar_ajoelhado` e só então
    `segurar_mao`.
33. Escolha ajudar: `fazer_curativo` com o kit entregue,
    depois `consolar`; ela gratidão.
34. Escolha recusar: `expr_teimosia` nele (culpa continua na
    voz), ela `expr_desamparo` soluçando.
35. Tiros do Farol: gesto `abaixa_ai` no susto.
36. Abrigo atrás do carro: `ajoelhar` e depois cobrir o rosto,
    nessa ordem.
37. Reconhecimento: Marley `expr_duvida`, Kaick
    `olha_pra_mim`.
38. Abraço do reencontro: `expr_saudade` no Marley,
    `expr_confianca` no Kaick.
39. Ao soltar o abraço, Kaick gesticula `confia_em_mim`.
40. Kaick sustentando a estrutura: `expr_impaciencia` de quem
    segura peso esperando.
41. Ajudar o Kaick a atravessar: Marley chama `vem_comigo`
    antes do aperto de mão.
42. Escombros: `tossir_cotovelo` depois do espirro de poeira.
43. Empurrar o carro da rota: `expr_teimosia`.
44. Suprimento foto: `expr_saudade` ao pegar o retrato.

## Item usado e fabricar moram no corpo

Só com o corpo livre e fora de cutscene — nunca rouba a
animação da cena.

45. Kit médico/bandagem: `fazer_curativo`.
46. Água: `abrir_garrafa` e `fechar_garrafa` 4 s depois.
47. Comida: `cortar_pao`.
48. Fabricar na pausa: bandagem `costurar` o pano, kit
    `fazer_curativo` (a árvore pausada segura animação e parar
    juntos; o corpo faz ao sair da pausa).

## Voz com as emoções da onda 4

49. `saudade` na tabela de voz (quente, final suspenso).
50. `desamparo` (pequeno, soprado, pausas longas).
51. `teimosia` (curto e seco, ataque duro).
52. `impaciencia` (rápido e cortado, sem pânico).
53. `duvida` (hesita, final de pergunta interna).
54. `confianca` (firme, final que assenta).
55. `sono` (mais lento e arrastado que o cansaço).
56. `frio` (tremor no corpo da voz, banda estreita).
57. Léxico de inferência das 8 emoções (fronteira de palavra e
    negação colada valem igual; "não vou desistir" continua
    determinação, não teimosia — QA).
58. Rubricas novas na inferência (`(com saudade)`,
    `(desamparada)`, `(teimoso)`, `(impaciente)`,
    `(em dúvida)`, `(confiante)`, `(bocejando)`, `(com frio)`…).
59. `_emocao_da_acao`: `expr_*` da onda 4 vira emoção de voz
    própria — rosto e voz dizem a mesma coisa. QA: PCM de
    saudade/frio/sono/teimosia ≠ neutro na mesma fala; 10
    inferências certas, incluindo a fala real da Marta
    ("Não me deixa aqui, por favor…" → desamparo).
60. "saudade" saiu do léxico de tristeza e "sono" do de
    cansaço: emoção própria não perde o empate pra antiga.

## Performance por nível (Baixa/Média/Alta/Automática)

61. `otimizacao.gd` vira fonte única dos tetos novos de CPU
    (`intervalo_scan_interacao`, `intervalo_sistemas_lentos`,
    `subpasso_kaick`, `tolerancia_cache_camera`), expostos na
    `tabela_niveis()` — gameplay/câmera leem daqui, sem número
    solto em cada frente.
62. Scan de interação do capítulo (pickups/suprimentos/
    contaminados/escalada) com throttle por nível: Baixa
    0,15 s, Média 0,08 s, Alta todo frame. QA: 1 scan em 5
    frames parado na Baixa.
63. O throttle não atrasa a ação: mover >0,35 m, trocar
    etapa/evento do capítulo ou tocar no botão força varredura
    na hora. (Primeira versão executava a interação anterior
    com o prompt velho — o playthrough pegou na madeira da
    fenda; corrigido e re-rodado 60/60.)
64. Sistemas lentos (saúde gradual, contaminação, necessidades)
    acumulam o delta e rodam na taxa do nível com o total
    exato: Baixa 0,25 s, Média 0,1 s, Alta todo frame. QA: 1
    rodada em 0,32 s na Baixa. Inventário segue por frame
    (relógio próprio dos efeitos).
65. Subpasso do steering do Kaick por nível (cada subpasso
    sonda a cápsula na física): Baixa 0,05 s, Média 0,04 s,
    Alta 0,033 s. QA: delta 0,5 = 10 subpassos na Baixa, 16 na
    Alta.
66. Cache da varredura final da câmera com tolerância por
    nível: Baixa 3 cm (a esfera de 24 cm já provou o caminho),
    Média/Alta os 2 cm de sempre — menos `cast_motion` no
    diálogo parado do aparelho fraco.
67. Luz de destaque da inspeção com alcance por nível: Baixa
    1,5 m (só a peça), Média 2,2 m, Alta 2,6 m. QA mede os dois
    extremos.
68. HUD: "digitando…" do WhatsApp só reescreve o texto quando
    o número de pontos muda (era relayout do rótulo por frame),
    com reset ao reentrar no estado.
69. Timers da rota vencidos no mesmo frame disparam na ordem
    em que venceram (mais atrasado primeiro): a ordem reversa
    antiga invertia sequências encenadas num hitch — enxugar o
    rosto antes de sintonizar, oferecer a mão depois de puxar.
    O QA novo pegou; corrigido em `_processar_rota`.

## Contagem

**69 itens** nesta onda (agrupando repertórios: as 8 rubricas,
os 8 gestos e o repertório de mesa contam como item de tabela
cada, não um por nome). Das 42 animações da onda 4, 28 ganharam
chamador real nesta integração; as 8 expressões e os 8 gestos
entraram todos.

## Limites honestos

- Sem chamador, de propósito: `arrumar_cama`,
  `sentar_cama_beira`/`levantar_cama_beira` (nenhum objeto dos
  10 é cama), `abrir_geladeira`/`fechar_geladeira`/
  `acender_fogao` (a Marquise serve em pé a oeste da mesa;
  levá-la à geladeira/fogão seria inventar encenação fora do
  roteiro), `encostar_parede`/`sair_parede`/`descruzar_pernas`
  (sem parede encenada pra encostar sem flutuar no vazio),
  `segurar_volante`/`trocar_marcha`/`olhar_retrovisor` (ninguém
  dirige no prólogo/capítulo atuais), `segurar_rosto_outro` e
  `cobrir_outro_cobertor` (sem momento nem cobertor encenados;
  o resgate já tem pulso/febre/lágrima/mão/puxar).
- FK sem IK continua: ajoelhar/pulso/febre/lágrima/puxar são
  pose + tempo; o contato fino depende da posição que a
  encenação já tinha (Marta sob a viga, Kaick no abraço).
- Expressão de cena posta depois do `_dizer` dura até o foco
  da fala seguinte ler a rubrica dela — mesmo comportamento das
  ondas anteriores, não foi mexido nesta.
- Throttles são tetos de CPU medidos por contador no QA
  headless, não FPS no aparelho: Baixa/Média/Alta no iPhone 13
  (calor, queda de FPS, prompt na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não dublagem;
  emoção nova muda prosódia, não vira atuação.
