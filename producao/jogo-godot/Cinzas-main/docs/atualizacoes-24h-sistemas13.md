# Atualizações 24h — Onda 13: sistemas (integração onda 12)

Escopo: `scripts/gameplay.gd`, `scripts/audio_sintetico.gd`,
`scripts/camera_rig.gd`, `scripts/hud.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas13`). Roteiro/falas intactos (nenhum texto
alterado; emoção/gesto lidos das falas existentes). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa13-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA12 re-rodado na árvore assentada
com animação/casa 12 integradas — **108/108**, como a onda
12 pediu. Depois: QA novo `qa_24h_sistemas13` **116/116**,
regressões `qa_24h_sistemas12` 108/108,
`qa_24h_sistemas11` 101/101, `qa_24h_sistemas10` 103/103,
`qa_24h_sistemas9` 99/99, `qa_24h_sistemas8` 105/105,
`qa_24h_sistemas7` 89/89, `qa_24h_sistemas6` 92/92,
`qa_24h_sistemas5` 77/77, `qa_24h_sistemas4` 50/50,
`qa_24h_cutscenes` 99/99, `qa_24h_audio_perf` 0 falhas,
`qa_playthrough --cenario=menu` 17/17 e `--cenario=playthrough
--escolha=ajudar --prologo=pular` 60/60. A cópia de QA é a
árvore assentada da onda 12 + os 6 arquivos desta frente —
a edição em andamento das frentes animação/casa da onda 13
(`personagem.gd`/`mundo.gd`/`corpo_mint.gd` mexidos durante
a rodada) não entrou; a integração final com animação/casa
13 assentadas precisa re-rodar QA13 + regressões, igual ao
ciclo anterior. A primeira rodada do `qa_24h_cutscenes`
falhou (17/36, exploração não abriu) com a VM sob carga das
frentes paralelas; re-executado sozinho, 99/99 sem mudar
código. O QA novo pegou dois defeitos reais: o flicker da
TV nunca achava a tela (`TelaTV` é a própria malha e
`find_children` não inclui o próprio nó — item 58) e o
ambiente remontava a agenda na mesma era/área enquanto o
stream estava pendente (item 63).

## Diretor, casa e ouvinte com o corpo da onda 12

1. `abrir_garagem` → `abrir_porta_garagem_manual` (remap
   do diretor; empurra a porta pra cima).
2. `fechar_garagem` → `fechar_porta_garagem_manual`.
3. `abrir_carro` → `abrir_porta_carro_garagem`.
4. `fechar_carro` → `fechar_porta_carro_garagem`.
5. `sentar_carro` → `sentar_banco_carro` (liga `sentado`
   pelo corpo da onda 12).
6. `levantar_carro` → `levantar_banco_carro`.
7. Marquise conferiu a hora → `limpar_maos_pano_garagem`
   em sequência (guardado pelo prólogo, corpo em pé e
   animação predecessora — timer de remap não vaza pra
   cadeia).
8. Limpou as mãos → `dobrar_lencol_lavanderia` (loop).
9. Marquise em pé ouvindo torce o pano no balde
   (`torcer_pano_balde`, loop).
10. Marquise em pé sacode o lençol do varal
    (`sacudir_lencol_varal`).
11. Marquise em pé prende o prendedor no varal
    (`prender_prendedor_varal`). Repertório do ouvinte
    em pé foi de `% 16` pra `% 19` (itens 9–11 entram
    sem tirar nenhum antigo; regressões 4–12 verdes).

## Falante: expressão e gesto lidos da fala

12. `_expressao_da_fala` lê as 8 rubricas novas:
    realização, desafogo, empenho, distração,
    perplexidade, zelo, afobação e relaxamento.
13. `_gesto_da_fala` lê os 8 gestos novos do conteúdo:
    `vem_garagem`, `traz_ferramenta`, `segura_escada`,
    `olha_pneu`, `fecha_garagem_gesto`, `vem_lavanderia`,
    `estende_roupa_gesto`, `desliga_maquina_gesto` (antes
    dos genéricos que roubariam a frase — "vem pra
    garagem/lavanderia" não é o `vem_ca`, "fecha a
    garagem" não é o `fecha_porta_gesto`).

## Exploração e café na janela

14. Descanso na parede: sonolência assenta em
    `expr_relaxamento` (timer guardado pela
    exploração/animação).
15. Café na janela, apoiar: quietude vaga pra
    `expr_distracao` com o olhar perdido na rua.
16. Café na janela, beber: satisfação assenta em
    `expr_relaxamento` (guardado pela fase `beber`).

## Inspeção dos 10 objetos com o corpo da onda 12

Ciclos estendidos no fim (giros antigos intactos,
regressões 4–12 continuam valendo nos primeiros giros):

17. Violão girar ganha `limpar_maos_pano_garagem` no
    ciclo.
18. Foto girar ganha `pendurar_camisa_cabide_lavanderia`
    no ciclo.
19. Papagaio girar ganha `encher_balde_tanque` no ciclo.
20. Xícara girar ganha `torcer_pano_balde` no ciclo.
21. Janela girar ganha `sacudir_lencol_varal` no ciclo.
22. Janela girar ganha `prender_prendedor_varal` no
    ciclo.
23. Caderno girar ganha `procurar_chave_fenda_caixa` no
    ciclo.
24. Caixinha girar ganha `abrir_caixa_ferramentas` no
    ciclo.
25. Caixinha girar ganha `fechar_caixa_ferramentas` no
    ciclo.
26. Bancada girar ganha `pegar_caixa_ferramentas_bancada`
    no ciclo.
27. Bancada girar ganha `apertar_parafuso_bancada` no
    ciclo.
28. Bancada girar ganha `martelar_prego_bancada` no
    ciclo.
29. Bancada girar ganha `serrar_madeira_bancada` no
    ciclo.
30. Bancada girar ganha `lixar_madeira_bancada` no ciclo.
31. Mural girar ganha `tirar_prendedor_varal` no ciclo.
32. Relógio girar ganha `ligar_maquina_lavar` no ciclo.
33. Relógio girar ganha `desligar_maquina_lavar` no
    ciclo.
34. Caderno oitava visita examina dobrando o lençol
    (`dobrar_lencol_lavanderia`, loop; a 5ª/6ª continuam
    jornal e a 7ª continua hora, como QA11/QA12 esperam).
35. Encerrar a inspeção para os loops/segura novos
    (pano, balde, lençol, chave de fenda, parafuso,
    martelo, serra, lixa, varal, retrovisor) — nada vaza
    pra exploração.

## Capítulo 1, item e sistemas com a onda 12

Timers guardados por etapa/cutscene/sequência do item:
pular não vaza animação.

36. Rádio entre sintonias: `expr_perplexidade` depois do
    aguardo, antes da nostalgia do rádio morto.
37. Recomposição, plano montado: `expr_realizacao`
    depois da quietude.
38. Escolha ajudar: Marta `expr_zelo` depois do desvelo.
39. Escolha recusar: `expr_afobacao` depois do pudor.
40. Reconhecimento: Marley `expr_desafogo` depois da
    intimidade.
41. Tiros do Farol: `expr_empenho` depois do
    sobressalto.
42. Item água: `expr_relaxamento` depois da quietude.
43. Sintomas exposto: `expr_distracao` depois do
    aguardo.
44. Suprimento comida: `expr_realizacao` depois do
    desvelo.

## Voz com as emoções da onda 12

45. `realizacao` na tabela de voz (quente e firme, final
    que pousa orgulhoso).
46. `desafogo` (ar que sai, final que desce aliviado).
47. `empenho` (firme e contido, final que não larga).
48. `distracao` (longe e macio, final que se perde).
49. `perplexidade` (faixa larga, final que pergunta).
50. `zelo` (quente e atento, final que guarda cuidando).
51. `afobacao` (rápido e atropelado, final que não
    espera).
52. `relaxamento` (lento e solto, final sem pressa).
53. Léxico de inferência das 8 emoções (fronteira de
    palavra e negação colada valem igual; "sem
    relaxamento" não vira relaxamento — QA).
54. Rubricas novas na inferência (`(realizado)`,
    `(aliviado)`, `(empenhado)`, `(distraído)`,
    `(perplexo)`, `(zeloso)`, `(afobado)`, `(relaxado)`…).
55. `_emocao_da_acao`: `expr_*` da onda 12 vira emoção
    de voz própria — rosto e voz dizem a mesma coisa.
    QA: PCM das 8 ≠ neutro na mesma fala; 16 inferências
    certas.

## Performance por nível (Baixa/Média/Alta/Automática)

56. `otimizacao.gd` vira fonte única do teto novo
    (`intervalo_flicker_tv`), exposto na `tabela_niveis()`.
57. Escrita do material do flicker da TV na taxa do
    nível: Baixa 0,05 s, Média 0,025 s, Alta todo frame —
    o tempo do flicker anda pelo relógio real, só a
    escrita no material respira; contador
    `_tv_flicker_escritas`. QA mede ≤3 escritas em 6
    frames na Baixa.
58. Flicker acha a tela de verdade: `TelaTV` é a própria
    malha (plano de imagem) e `find_children` não inclui
    o próprio nó — antes o flicker nunca piscava a tela.
59. Câmera: inspeção assentada (mesmo ativo/foco/
    distância, giro/pitch no padrão) não reescreve o
    alvo; contador `escritas_inspecao_cam`. Objeto novo
    ou giro em curso continua resetando como antes.
60. Câmera: tamanho de inspeção assentado (mesmo raio)
    não reescreve a distância; contador
    `escritas_inspecao_tamanho`.
61. HUD: objetivo assentado não acorda nem conta
    escrita; só a mudança conta em `escritas_hud`.
62. HUD: interação assentada não reescreve nem conta.
63. Ambiente: era/área assentada não remonta a agenda
    nem conta escrita — inclusive com stream pendente da
    mesma era/área (o `_process` aplica quando ficar
    pronto; antes remontava a agenda a cada chamada);
    contador `escritas_era_area`.
64. Trilha da noite: diálogo assentado (duck já no alvo)
    não acorda o `_process`; contador
    `escritas_dialogo_trilha`.
65. `visual.estado_cache` enxerga malhas, cores de
    status e perfis de atmosfera, e `limpar_cache` solta
    as cores de status também (QA confere os dois).

## Contagem

**65 itens** nesta onda (agrupando repertórios: as 8
rubricas e os 8 gestos contam como item de tabela cada;
as 8 emoções de voz contam uma a uma). Das 44 animações
da onda 12, 24 ganharam chamador real nesta integração;
as 8 expressões e os 8 gestos entraram todos.

## Limites honestos

- Sem chamador, de propósito:
  `acender_luz_garagem`/`apagar_luz_garagem` (o remap de
  luz continua lanterna; garagem sem cena curada),
  `pousar_caixa_ferramentas_bancada` (a caixa pega na
  inspeção da bancada, sem pousar em cena),
  `encher_pneu_bicicleta`/`girar_roda_bicicleta` (sem
  bicicleta curada nos 10 objetos),
  `passar_cera_carro_pano`/`limpar_parabrisa_carro`/
  `olhar_espelho_retrovisor_garagem`/
  `buzinar_volante_garagem` (o carro abre/fecha/senta
  pelo remap, sem cena de garagem curada; o retrovisor
  só entrou na lista de parar ao encerrar a inspeção),
  `pegar_escada_garagem`/`apoiar_escada_parede`/
  `descer_escada_garagem_apoiado` (escada da casa é a do
  andar, sem escada de garagem curada),
  `varrer_garagem_vassoura`/`juntar_po_pa_lixo`/
  `despejar_po_lixo_garagem` (garagem sem objeto curado
  nos 10), `por_roupa_maquina_lavar`/
  `tirar_roupa_maquina_lavar`/
  `fechar_tampa_maquina_lavar`/`por_sabao_maquina_lavar`
  (a máquina liga/desliga na inspeção do relógio, sem
  lavanderia curada), `borrifar_agua_camisa_tabua`
  (sem tábua de passar curada).
- FK sem IK continua: pano/lençol na casa e no ouvinte
  são pose + tempo sem grudar na peça, ferramentas/
  lençol/máquina na inspeção não travam o controle,
  banco do carro do remap liga `sentado` pelo corpo da
  onda 12 sem assento garantido no carro da cena.
- Escolha ajudar/recusar e reconhecimento ganharam
  timer guardado sem teste novo no QA13 (mesmo desenho
  dos timers já testados de rádio/tiros/suprimento; o
  QA12 também não exercitava esses dois ramos).
- A verificação rodou sobre a árvore assentada da onda
  12 + os 6 arquivos desta frente; integração final com
  as frentes 13 assentadas precisa re-rodar QA13 +
  regressões na árvore assentada. O `qa_24h_cutscenes`
  falhou uma vez sob carga da VM (17/36) e passou
  99/99 na re-execução sem mudança de código — flake de
  carga, registrado aqui em vez de escondido.
- Throttles, caches e guardas de escrita são tetos
  medidos por contador/intervalo no QA headless, não
  FPS no aparelho: Baixa/Média/Alta no iPhone 13
  (calor, queda de FPS, flicker da TV) é o teste do
  Pietro.
- Voz continua vocalização formante provisória, não
  dublagem; emoção nova muda prosódia, não vira atuação.
