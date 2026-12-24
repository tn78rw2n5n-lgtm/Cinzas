# Atualizações 24h — Onda 6: sistemas (integração onda 5)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas6`) e expectativas atualizadas nos QA das
ondas 4/5 onde o comportamento mudou de propósito.
Roteiro/falas intactos (nenhum texto alterado; emoção/gesto
lidos das falas existentes). Nada publicado.

Verificação (cópia isolada em /tmp, HOME isolado, Godot 4.3
headless, zero `SCRIPT ERROR` em todas): QA novo
`qa_24h_sistemas6` **90/90**, regressões `qa_24h_sistemas5`
75/75, `qa_24h_sistemas4` 50/50, `qa_24h_sistemas3` 28/28,
`qa_24h_sistemas2` 38/38, `qa_24h_cutscenes` 99/99,
`qa_24h_audio_perf` 0 falhas, `qa_playthrough --cenario=menu`
17/17 e `--cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60. O QA novo pegou um vazamento antes do
fechamento (item 41) e a regressão pegou o timing do item 48;
corrigidos e re-rodados verdes.

## Diretor do prólogo com o corpo da onda 5 (remap e ouvinte)

1. `acender_luz` → `acender_lanterna` (polegar no interruptor,
   feixe levantado).
2. `apagar_luz` → `apagar_lanterna` (baixa e guarda a postura).
3. `procurar_bolso` → `abrir_mochila` (a lanterna sai da
   mochila na placa da Farolândia, zíper com pinça).
4. Ouvinte em pé ganha `escuta_isso` no repertório de escuta.
5. Josias sentado à mesa limpa/coloca/tira os óculos ouvindo
   a conversa (repertório próprio, determinístico pela fala).
6. Marquise em pé ouvindo prende/solta o cabelo entre falas,
   sem pisar em ação explícita nem em comer/beber.

## Falante: expressão e gesto lidos da fala

7. `_expressao_da_fala` lê as 8 rubricas novas: desespero,
   coragem, carinho, irritação, alerta, calor, fome e sede
   ("irritado" saiu de frustração — ver item 65).
8. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
   `vem_devagar`, `para_ai`, `olha_chao`, `escuta_isso`,
   `pega_isso`, `guarda_isso`, `fica_perto`, `vai_na_frente`
   (`escuta isso` antes do `escuta` genérico).

## Inspeção dos 10 objetos com o corpo da onda 5

9. Violão: `expr_carinho` (era serenidade genérica).
10. Violão devolver: `guardar_violao` (pousa e confere o
    apoio, não o devolver genérico).
11. Bancada girar cicla esfregar → `procurar_gaveta` →
    `trocar_lampada` → `passar_pano_chao`.
12. Caixinha girar cicla rosquear → `procurar_gaveta`
    (revira dentro).
13. Caderno/desenho devolver: `guardar_livro_estante`
    (alcança alto e encaixa).
14. Relógio girar: `trocar_lampada` (alcança o cuco alto).
15. Encerrar a inspeção para os loops novos (gaveta, lâmpada,
    pano, cantil, óculos, varrer lanterna) — nada vaza.
16. Papagaio: `expr_carinho` (era alegria genérica).

## Escada da casa e café na janela

Máquina `_atualizar_escada_exploracao` (com xícara na mão
manda o `subir_escada_xicara` existente):

17. Subindo: `subir_escada_apoiado` (mão procura o corrimão).
18. Descendo: `descer_escada_apoiado` (equilíbrio, olhar no
    degrau).
19. Chegar no 2º andar (ou voltar ao térreo): `parar_patamar`
    uma vez por subida.
20. Girar o corpo parado no degrau: `virar_patamar`.
21. Parado >5 s no degrau: `sentar_escada`.
22. Andar de novo: `levantar_escada` (limpa o sentado).
23. Café na janela: depois do frio, `vestir_casaco` contra o
    vento (fase nova "casaco", 2,4 s) antes do bocejo/sono.

## Capítulo 1 com o corpo da onda 5

Timers guardados por etapa/cutscene: pular não vaza animação.

24. Mochila dos pertences: pegar → `abrir_mochila` confere o
    que sobrou → `fechar_mochila`.
25. Foto dos pertences: `expr_carinho` (era esperança).
26. Garrafa dos pertences: `expr_sede` ao pegar.
27. Rádio morrendo: `expr_desespero` (era desamparo).
28. Recomposição: `ajustar_tenis` sentado antes de levantar
    pra rota (o `levantar_chao` limpa o sentado do ajuste).
29. Recomposição: `expr_coragem` ao levantar com o plano.
30. Resgate: Marta `expr_desespero` sob a viga.
31. Resgate: `expr_carinho` nele ao enxugar a lágrima dela.
32. Escolha recusar: ela `expr_desespero` soluçando.
33. Placa: depois de apontar pro farol, `fechar_mochila`.
34. Primeiro contaminado levanta: `expr_alerta` + gesto
    `para_ai` (era pânico/segura_aí).
35. Viga da rota: `carregar_cadeira` (agacha e levanta com
    as pernas).
36. Empurrar o carro: `expr_irritacao` (era teimosia).
37. Madeira da fenda: `arrastar_mesa` (puxa com o corpo).
38. Tiros do Farol: `expr_alerta` no susto.
39. Reconhecimento: Kaick gesticula `fica_perto`.
40. Abraço do reencontro: `expr_carinho` no Marley,
    `expr_coragem` no Kaick.
41. Soltar o abraço guardado pela etapa (FAROL/SUPRIMENTOS):
    o timer vazava pra cena seguinte — o QA novo pegou.
42. Suprimento pego: `guardar_item_mochila` e zíper fecha.
43. Suprimento água: `encher_cantil` agachado.
44. Mover a estrutura da saída: `expr_coragem`.
45. Ajudar o Kaick a atravessar: chama `vem_devagar`.

## Item usado, fabricar e corpo do sistema

Só com o corpo livre e fora de cutscene.

46. Kit/bandagem: `tirar_item_mochila` e só depois
    `fazer_curativo`.
47. Água: `expr_sede`, abre a garrafa e `beber_cantil` com a
    cabeça pra trás no gole.
48. Fechar a garrafa aos 8,6 s aceitando o loop do cantil —
    aos 6,4 s o corpo ocupado barrada o fechar e a garrafa
    ficava aberta pra sempre (regressão pegou).
49. Comida: `abrir_lata` na pinça + `expr_fome`, depois
    corta o pão (`comer_lata` nasce sentado; em pé não usa).
50. Fabricar na pausa: tira o material da mochila antes de
    costurar/montar o kit.
51. Sobrecarga da mochila: `enrolar_manga` + `expr_calor`
    na travessia pra sobrecarga.
52. Lanterna acende com `acender_lanterna` e `varrer_lanterna`
    conferindo o escuro 2,6 s depois (guardado pela etapa).
53. Fome <25: aviso com `expr_fome` no rosto.
54. Sede <25: aviso com `expr_sede` no rosto.

## Voz com as emoções da onda 5

55. `desespero` na tabela de voz (quebrado, sopro/tremor).
56. `coragem` (peito aberto, final que assenta alto).
57. `irritacao` (contida e cortante, mais seca que a raiva).
58. `alerta` (tenso e contido, sem virar urgência).
59. `calor` (arrastado e soprado).
60. `fome` (pequeno e lento, final caindo).
61. `sede` (seco e raspado, aspereza alta). `carinho` já
    existia na tabela.
62. Léxico de inferência das 7 emoções (fronteira de palavra
    e negação colada valem igual; "não tenho coragem" não
    vira coragem — QA).
63. Rubricas novas na inferência (`(desesperada)`,
    `(com coragem)`, `(irritado)`, `(em alerta)`,
    `(com calor)`, `(com fome)`, `(com sede)`…).
64. `_emocao_da_acao`: `expr_*` da onda 5 vira emoção de voz
    própria — rosto e voz dizem a mesma coisa. QA: PCM de
    desespero/coragem/alerta/sede ≠ neutro na mesma fala;
    14 inferências certas.
65. "irritado" saiu de frustração na expressão e na voz:
    irritação contida não é frustração.

## Performance por nível (Baixa/Média/Alta/Automática)

66. `otimizacao.gd` vira fonte única dos tetos novos de CPU
    (`intervalo_scan_inspecao`, `intervalo_mult_sistemas`,
    `intervalo_arma_mao`, `intervalo_varredura_camera`),
    expostos na `tabela_niveis()`.
67. Scan do prompt de inspeção na exploração por nível:
    Baixa 0,18 s, Média 0,12 s (o de sempre), Alta 0,06 s —
    mover/virar continua forçando varredura na hora. QA mede
    o intervalo gravado nos dois extremos.
68. Multiplicadores sintomas×carga×necessidades por nível:
    Baixa 0,34 s, Média 0,2 s, Alta 0,1 s (era 0,2 s fixo).
69. Conferência da arma na mão por nível: Baixa 2 s,
    Média/Alta 1 s (era 1 s fixo).
70. Varredura final da câmera: dentro do intervalo do nível
    (Baixa 0,25 s, Média 0,12 s, Alta todo frame) a
    tolerância do cache dobra — diálogo assentado com respiro
    de mm não paga `cast_motion` a 60 Hz na Baixa/Média.
71. Luz de destaque da inspeção com energia/atenução por
    nível: Baixa 0,45 concentrada (1,8), Média 0,7 (1,4),
    Alta 0,85 aberta (1,2). QA mede os extremos.
72. Gameplay sem override solto da energia da luz de inspeção
    (dessincronizava do visual por nível).
73. HUD: alfa só escreve quando muda >0,4% ou assenta em
    0/1 (examinar, inspeção, aviso, legenda, interagir) —
    modulate idêntico por frame sujava o canvas a 60 Hz.
    QA: 10 escritas iguais = 0 writes, valor novo = 1.
74. HUD: cor de objetivo/status com a mesma guarda.
75. HUD: barras de saúde/contaminação só redimensionam
    quando andam >0,5 px.

## Contagem

**75 itens** nesta onda (agrupando repertórios: as 8 rubricas
e os 8 gestos contam como item de tabela cada). Das 42
animações da onda 5, 31 ganharam chamador real nesta
integração; as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito: `comer_lata` e `afinar_violao`
  (nascem sentados — em pé afundariam o corpo 0,5 m; nenhum
  contexto sentado os pede hoje), `desenrolar_manga`/
  `tirar_casaco` (sem momento de tirar encenado),
  `lavar_rosto` (sem água encenada no rosto),
  `podar_planta`/`pendurar_roupa`/`recolher_roupa`/
  `abrir_guarda_roupa`/`fechar_guarda_roupa` (nenhum dos 10
  inspecionáveis é planta/varal/guarda-roupa — inventar
  objeto fora da curadoria), `esfregar_chao` (o pano da
  bancada já cobre o chão da garagem no ciclo).
- FK sem IK continua: escada apoiada é pose + tempo; a mão
  procura o corrimão sem grudar nele, e sentar no degrau é
  visual (o controle continua ativo pra levantar andando).
- A cutscene do café ficou 2,4 s mais longa com o casaco;
  continua pulável no toque, sem corte seco.
- Throttles e guardas de escrita são tetos medidos por
  contador/intervalo no QA headless, não FPS no aparelho:
  Baixa/Média/Alta no iPhone 13 (calor, queda de FPS, prompt
  na mão) é o teste do Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
