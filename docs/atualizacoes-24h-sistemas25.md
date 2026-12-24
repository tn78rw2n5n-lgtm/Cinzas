# Atualizações 24h — Onda 25: sistemas (integração onda 24)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas25`). A casa 24 pôs
móbile de conchas na janela norte da sala, panelas
suspensas sobre a mesa da cozinha, prateleira de toalhas
no banheiro, varal de fotos no quarto superior, cantinho
de jardinagem na varanda, painel de ferramentas na
garagem e guarda-chuveiro no hall de entrada; a animação
24 mexeu só em `corpo_mint.gd` (rosto/roupa), sem animação
nova pra ligar. Esta onda liga os props da casa 24 com as
animações órfãs restantes do catálogo (41 órfãs auditadas
antes de mexer: definidas em `personagem.gd`, sem chamador
fora dele; restou 1 — `segurar_rosto_outro`, gesto em
outra pessoa, sem lugar na inspeção solo) e som ambiente
por proximidade. Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa25-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas25` **68/68**; regressões
`qa_24h_sistemas24` 67/67, `qa_24h_sistemas23` 66/66 e
`qa_24h_cutscenes` 99/99.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `abrir_tranca_janela` (móbile de conchas
   na janela norte da sala, casa 24).
2. Violão: + `apagar_luz_quintal`.
3. Violão: + `descruzar_pernas`.
4. Violão: + `desenrolar_manga`.
5. Xícara: + `sentar_cadeira_cozinha` (panelas
   suspensas sobre a mesa, casa 24).
6. Xícara: + `levantar_cadeira_cozinha`.
7. Xícara: + `empurrar_cadeira_mesa`.
8. Xícara: + `pousar_sacola_mercado`.
9. Janela: + `abrir_torneira_jardim_frente` (jardinagem
   da varanda, casa 24).
10. Janela: + `fechar_torneira_jardim_frente`.
11. Janela: + `encher_regador_torneira_frente`.
12. Janela: + `regar_horta`.
13. Caderno: + `seguir_rota_mapa_estudo` (varal de
    fotos do quarto superior, casa 24, estudo ao fundo).
14. Caderno: + `subir_escada_pesado`.
15. Caderno: + `descer_escada_lado`.
16. Caderno: + `levantar_degrau`.
17. Mural: + `esfregar_chao` (cozinha das panelas
    suspensas, casa 24, ao fundo).
18. Mural: + `borrifar_agua_camisa_tabua`.
19. Mural: + `por_roupa_maquina_lavar`.
20. Mural: + `por_sabao_maquina_lavar`.
21. Bancada: + `ajustar_espelho_carro` (painel de
    ferramentas da garagem, casa 24).
22. Bancada: + `olhar_retrovisor`.
23. Bancada: + `segurar_volante`.
24. Bancada: + `girar_chave_ignicao`.
25. Caixinha: + `cobrir_outro_cobertor` (varal de fotos
    do quarto superior, casa 24, ao fundo).
26. Caixinha: + `sentar_degrau`.
27. Caixinha: + `descer_escada_garagem_apoiado`.
28. Caixinha: + `despejar_po_lixo_garagem`.
29. Foto: + `recolher_toalha_varal` (prateleira de
    toalhas do banheiro, casa 24).
30. Foto: + `torcer_roupa_tanque`.
31. Foto: + `fechar_tampa_maquina_lavar`.
32. Foto: + `tirar_roupa_maquina_lavar`.
33. Papagaio: + `podar_galho_arvore` (jardinagem da
    varanda, casa 24).
34. Papagaio: + `juntar_folhas`.
35. Papagaio: + `despejar_folhas_saco`.
36. Papagaio: + `empurrar_bicicleta`.
37. Relógio: + `abrir_guarda_chuva` (guarda-chuveiro do
    hall de entrada, casa 24).
38. Relógio: + `fechar_guarda_chuva`.
39. Relógio: + `buzinar_volante_garagem`.
40. Relógio: + `trocar_marcha`.
41. Encerrar a inspeção para as 40 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 24

42. Cadeira da cozinha recebe o peso no contato de
    `sentar_cadeira_cozinha` (madeira, fase 0,45).
43. Guarda-chuva abre no contato de
    `abrir_guarda_chuva` (tecido, fase 0,40).
44. Regador trabalha no contato de `regar_horta`
    (tecido, fase 0,35).
45. Chave de ignição gira no contato de
    `girar_chave_ignicao` (metal, fase 0,35).
46. Móbile de conchas da janela norte da sala (casa 24)
    roça na brisa quando o Marley está a menos de 3,2 m
    na exploração, a cada 8–15 s; longe, silêncio.
    Contador `_mobile_sala_ouvido25`. É o segundo móbile
    da casa (o da varanda, casa 18, segue no ponto dele).
47. Panelas suspensas sobre a mesa da cozinha (casa 24)
    tilintam a menos de 3,0 m, a cada 14–25 s. Contador
    `_panelas_ouvidas25`. Distância ao quadrado nos
    dois, sem sqrt por frame.
48. `Audio.mobile_conchas_sala(variacao)`: conchas
    agudas e esparsas, cacheado.
49. `Audio.panelas_suspensas(variacao)`: metal leve no
    trilho, cacheado.
50. `preaquecer_casa_noite` inclui móbile da sala e
    panelas.

## Câmera, HUD, visual, otimização (guardas de escrita)

51. Câmera: peso cine assentado no alvo (fora de
    cutscene, o caso comum) não paga move_toward por
    frame (contador `escritas_evitadas25`).
52. Câmera: peso de inspeção assentado idem.
53. Câmera: relógio do respiro da inspeção só anda com
    peso vivo; fora dela congela sem salto de fase ao
    retomar (mesmo guarda do cine, onda 24).
54. HUD: alfa do interagir assentado no alvo não paga
    ternário + `move_toward` por frame (contador
    `escritas_evitadas25`).
55. HUD: pulso do objetivo zerado (repouso) não paga
    `maxf` por frame.
56. Visual: `misturar_perfis_em(saida, a, b, t)` novo —
    a transição entre eras escreve num rascunho estático
    reutilizado em vez de alocar um dicionário novo
    (~35 chaves) por frame; `misturar_perfis` segue
    devolvendo cópia própria pra quem guarda a
    referência.
57. Otimização: sem subida pendente da Automática
    (manual ou estável, o caso comum), o timer de
    histerese não acumula por frame (contador
    `nivel_evitados25`).

## Contagem

**57 itens** nesta onda. Acumulado da frente de sistemas:
~3.909 + 57 = **~3.966** (sem somar as frentes paralelas
de animação/casa das ondas 24–25, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 cadeira, 0,40 guarda-chuva, 0,35
  horta/ignição), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Móbile/panelas são por distância ao ponto fixo da
  casa 24 (−4,9/2,62/−7,5 e 3,1/2,52/−13,4), não por nó
  do mundo: se a frente casa mover os props, o som fica
  no lugar velho (mesmo limite do pêndulo/chaveiro).
  Dois móbiles de conchas na casa (varanda casa 18 +
  sala casa 24) pode soar dobrado perto da sala —
  conferir de ouvido no aparelho.
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13. O ciclo
  da caixinha usa escada/garagem ao fundo pelo varal de
  fotos (não há órfã de foto nova); o do relógio usa
  buzina/marcha do carro da garagem junto ao
  guarda-chuva do hall. Restou 1 órfã no catálogo
  (`segurar_rosto_outro`): gesto em outra pessoa, sem
  lugar na inspeção solo — a frente de sistemas esgotou
  as órfãs ligáveis neste formato.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O rascunho da mistura
  é compartilhado: quem guardar a referência entre
  chamadas vê o conteúdo trocar — o único chamador
  (transição) lê na hora, e `misturar_perfis` segue
  existindo pra quem precisa guardar.
