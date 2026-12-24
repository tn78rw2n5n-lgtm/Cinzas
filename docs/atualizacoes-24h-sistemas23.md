# Atualizações 24h — Onda 23: sistemas (integração onda 22)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas23`). A casa 22 pôs
caixa de correio com jornal no muro do quintal, samambaia
suspensa na varanda, cabideiro com chapéus no hall da
escada, quadro de cortiça no escritório superior,
prateleira de miniaturas no quarto 3, cesto de revistas
no estar superior e prateleira suspensa no quarto
superior; a animação 22 mexeu só em `corpo_mint.gd`
(forma de barba/cabelo/olho), sem animação nova pra
ligar. Esta onda liga os props da casa 22 com animações
órfãs do catálogo (174 órfãs auditadas antes de mexer:
definidas em `personagem.gd`, sem chamador fora dele) e
som ambiente por proximidade. Roteiro/falas intactos
(md5 de `prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa23-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas23` **66/66**; regressões
`qa_24h_sistemas22` 54/54, `qa_24h_sistemas21` 51/51,
`qa_24h_sistemas20` 48/48, `qa_24h_sistemas19` 44/44 e
`qa_24h_cutscenes` 99/99. A cópia guarda
`mundo.gd`/`corpo_mint.gd` da onda 22 (frentes
casa/animação 23 rodando em paralelo na árvore principal
durante a rodada) — a integração final re-roda na árvore
assentada.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `pegar_cesto_roupa` (cesto de revistas do
   estar superior, casa 22).
2. Violão: + `pousar_cesto_roupa`.
3. Violão: + `sentar_banqueta`.
4. Violão: + `levantar_banqueta`.
5. Xícara: + `amassar_alho` (cozinha do jantar).
6. Xícara: + `partir_bolo_mao`.
7. Xícara: + `por_assadeira_forno`.
8. Xícara: + `tirar_leite_geladeira`.
9. Janela: + `acender_luz_varanda` (varanda da samambaia,
   casa 22).
10. Janela: + `apagar_luz_varanda`.
11. Janela: + `balancar_rede`.
12. Janela: + `deitar_rede`.
13. Caderno: + `pegar_caneta_estojo` (quarto 3 das
    miniaturas, casa 22 — estudo ao fundo).
14. Caderno: + `guardar_caderno_mochila_estudo`.
15. Caderno: + `tirar_caderno_mochila_estudo`.
16. Caderno: + `fechar_ziper_mochila_estudo`.
17. Mural: + `tirar_postit_parede_estudo` (cortiça do
    escritório superior, casa 22).
18. Mural: + `digitar_notebook_mesa`.
19. Mural: + `clicar_mouse_mesa`.
20. Mural: + `usar_mouse_mesa`.
21. Bancada: + `amarrar_saco_lixo_calcada` (correio no
    muro do quintal, casa 22 — portão ao lado).
22. Bancada: + `por_saco_lixo_portao`.
23. Bancada: + `juntar_folhas_calcada`.
24. Bancada: + `varrer_quintal`.
25. Caixinha: + `abrir_guarda_roupa` (quarto superior da
    prateleira suspensa, casa 22).
26. Caixinha: + `fechar_guarda_roupa`.
27. Caixinha: + `pendurar_roupa`.
28. Caixinha: + `recolher_roupa`.
29. Foto: + `abrir_torneira_pia_banheiro` (banheiro do
    roupão, casa 21).
30. Foto: + `fechar_torneira_pia_banheiro`.
31. Foto: + `por_pasta_escova_dentes`.
32. Foto: + `aparar_barba`.
33. Papagaio: + `carregar_regador_varanda` (samambaia
    suspensa da varanda, casa 22).
34. Papagaio: + `trocar_agua_vaso`.
35. Papagaio: + `trocar_vaso_lugar`.
36. Papagaio: + `catar_folhas_chao`.
37. Relógio: + `tirar_casaco` (cabideiro do hall da
    escada, casa 22).
38. Relógio: + `vestir_mochila`.
39. Relógio: + `acender_luz_corredor`.
40. Relógio: + `apagar_luz_corredor`.
41. Encerrar a inspeção para as 40 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 22

42. Cesto pousa no contato de `pousar_cesto_roupa`
    (tecido, fase 0,45).
43. Post-it sai da cortiça no contato de
    `tirar_postit_parede_estudo` (papel, fase 0,35).
44. Saco de lixo amarra no contato de
    `amarrar_saco_lixo_calcada` (tecido, fase 0,40).
45. Regador pega no contato de
    `carregar_regador_varanda` (metal, fase 0,35).
46. Folhas da samambaia suspensa da varanda (casa 22)
    farfalham quando o Marley está a menos de 2,7 m na
    exploração, a cada 8–15 s; longe, silêncio. Contador
    `_samambaia_ouvida23`.
47. Tampa de metal da caixa de correio do muro do
    quintal (casa 22) bate a menos de 3,0 m, a cada
    13–23 s. Contador `_correio_ouvido23`. Distância ao
    quadrado nos dois, sem sqrt por frame.
48. `Audio.samambaia_folhas(variacao)`: farfalho de
    folhas em rajada lenta, cacheado.
49. `Audio.correio_tampa(variacao)`: metal fino batendo
    com farfalho de jornal, cacheado.
50. `preaquecer_casa_noite` inclui samambaia e correio.

## Câmera, HUD, visual, otimização (guardas de escrita)

51. Câmera: peso da janela do café assentado no alvo
    (fora do café, o caso comum) não paga `move_toward`
    por frame (contador `escritas_evitadas23`).
52. Câmera: segura do braço já zerada não paga `maxf`
    por frame parado.
53. HUD: alfa da inspeção assentado no alvo não paga
    `move_toward` por frame (contador
    `escritas_evitadas23`).
54. HUD: painel de inspeção apagado e escondido
    assentado não consulta o cache de alfa por frame.
55. HUD: barras de saúde/contaminação assentadas no
    valor real não pagam dois `move_toward` por frame.
56. Visual: ponta da transição de atmosfera (t≤0/t≥1, o
    repouso entre eras) aplica o perfil direto, sem
    alocar o dicionário misturado por chamada. (Uma
    primeira versão mexia na luz de base 0 e o QA da
    onda 20 provou o contrato contrário — base 0 é
    "não mexer" — revertida antes de fechar.)
57. Otimização: tick de pressão de memória dentro da
    trava interna de 10 s (após pressão real) não chama
    `avaliar_pressao_memoria` pra retornar `false`
    (contador `memoria_evitadas23`).

## Contagem

**57 itens** nesta onda. Acumulado da frente de sistemas:
~3.795 + 57 = **~3.852** (sem somar as frentes paralelas
de animação/casa das ondas 22–23, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 cesto, 0,40 saco, 0,35 post-it/
  regador), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Samambaia/correio são por distância ao ponto fixo da
  casa 22 (−4,3/2,62/−6,25 e −5,9/1,2/−2,78), não por nó
  do mundo: se a frente casa mover os props, o som fica
  no lugar velho (mesmo limite do vinil/catavento).
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13. O ciclo
  do caderno é gesto de estudo no quarto das miniaturas,
  não gesto de miniatura (não há órfã de carrinho/
  aviãozinho); o do violão usa cesto de roupa pelo cesto
  de revistas (mesma forma de pegar/pousar).
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho.
