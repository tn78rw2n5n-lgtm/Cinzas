# Atualizações 24h — Onda 24: sistemas (integração onda 23)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas24`). A casa 23 pôs
relógio de pêndulo na parede sul da sala, banco com
almofadas na varanda leste, skate/bola/tênis no quarto 3,
prateleira alta na garagem, cadeira com roupa no quarto
dos pais, prateleira de temperos na cozinha e chaveiro
com espelho no hall de entrada; a animação 23 mexeu só em
`corpo_mint.gd` (barba/sobrancelha/cabelo), sem animação
nova pra ligar. Esta onda liga os props da casa 23 com
animações órfãs do catálogo (86 órfãs auditadas antes de
mexer: definidas em `personagem.gd`, sem chamador fora
dele; restam 46) e som ambiente por proximidade.
Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa24-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas24` **67/67**; regressões
`qa_24h_sistemas23` 66/66,
`qa_24h_sistemas22` 54/54, `qa_24h_sistemas21` 51/51,
`qa_24h_sistemas20` 48/48, `qa_24h_sistemas19` 44/44 e
`qa_24h_cutscenes` 99/99. A cópia guarda `mundo.gd`/`corpo_mint.gd` da
onda 23 (frentes casa/animação 24 rodando em paralelo na
árvore principal durante a rodada) — a integração final
re-roda na árvore assentada.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `sentar_banco_quintal` (banco com almofadas
   da varanda leste, casa 23).
2. Violão: + `levantar_banco_quintal`.
3. Violão: + `encostar_parede` (parede sul do pêndulo).
4. Violão: + `sair_parede`.
5. Xícara: + `por_leite_geladeira` (temperos da cozinha,
   casa 23).
6. Xícara: + `beber_garrafa`.
7. Xícara: + `comer_lata`.
8. Xícara: + `puxar_cadeira_mesa`.
9. Janela: + `pendurar_rede_varanda` (varanda do banco,
   casa 23).
10. Janela: + `desamarrar_rede_varanda`.
11. Janela: + `ligar_ventilador_teto`.
12. Janela: + `desligar_ventilador_teto`.
13. Caderno: + `abrir_gaveta` (quarto 3 do skate/bola/
    tênis, casa 23 — estudo ao fundo).
14. Caderno: + `fechar_gaveta`.
15. Caderno: + `colocar_mochila_chao`.
16. Caderno: + `tirar_mochila_cabide_quarto`.
17. Mural: + `acender_vela` (divisória dos temperos,
    casa 23, ao fundo).
18. Mural: + `apagar_vela_sopro`.
19. Mural: + `escutar_porta`.
20. Mural: + `bater_porta`.
21. Bancada: + `acender_luz_garagem` (prateleira alta da
    garagem, casa 23).
22. Bancada: + `apagar_luz_garagem`.
23. Bancada: + `encher_pneu_bicicleta` (bicicleta do
    hall, sob o chaveiro).
24. Bancada: + `girar_roda_bicicleta`.
25. Caixinha: + `fechar_gaveta_criado_mudo` (cadeira com
    roupa do quarto dos pais, casa 23).
26. Caixinha: + `sentar_cama_beira`.
27. Caixinha: + `levantar_cama_beira`.
28. Caixinha: + `rolar_cama`.
29. Foto: + `acender_luz_banheiro` (espelho do hall de
    entrada, casa 23, ao fundo).
30. Foto: + `apagar_luz_banheiro`.
31. Foto: + `abrir_torneira_tanque`.
32. Foto: + `fechar_torneira_tanque`.
33. Papagaio: + `por_racao_cachorro` (quintal da varanda
    do banco, casa 23).
34. Papagaio: + `trocar_agua_cachorro`.
35. Papagaio: + `por_milho_galinha`.
36. Papagaio: + `colher_limao_pe`.
37. Relógio: + `empurrar_porta_pesada` (pêndulo da parede
    sul e chaveiro do hall, casa 23).
38. Relógio: + `atender_celular`.
39. Relógio: + `guardar_celular`.
40. Relógio: + `tirar_celular_tomada`.
41. Encerrar a inspeção para as 40 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 23

42. Banco da varanda recebe o peso no contato de
    `sentar_banco_quintal` (madeira, fase 0,45).
43. Leite pousa na geladeira no contato de
    `por_leite_geladeira` (vidro, fase 0,40).
44. Bomba do pneu trabalha no contato de
    `encher_pneu_bicicleta` (metal, fase 0,35).
45. Gaveta do criado-mudo fecha no contato de
    `fechar_gaveta_criado_mudo` (madeira, fase 0,40).
46. Pêndulo da parede sul da sala (casa 23, sobre o
    aparador) tic-taca quando o Marley está a menos de
    3,6 m na exploração, a cada 4–7 s; longe, silêncio.
    Contador `_pendulo_sul_ouvido24`. É o segundo
    relógio da casa (o da casa 19 segue no ponto dele).
47. Chaves do chaveiro do hall de entrada (casa 23)
    tilintam a menos de 2,2 m, a cada 15–27 s. Contador
    `_chaveiro_ouvido24`. Distância ao quadrado nos
    dois, sem sqrt por frame.
48. `Audio.pendulo_parede_sul(variacao)`: tic-tac seco
    de madeira, toques alternados, cacheado.
49. `Audio.chaveiro_hall(variacao)`: chaves metálicas
    tilintando leve, cacheado.
50. `preaquecer_casa_noite` inclui pêndulo sul e
    chaveiro.

## Câmera, HUD, visual, otimização (guardas de escrita)

51. Câmera: braço assentado no comprimento desejado
    (espaço livre, o caso comum) não paga `exp`/lerp
    por frame (contador `escritas_evitadas24`).
52. Câmera: relógio do respiro cine só anda com peso
    vivo; fora de cutscene congela sem salto de fase
    ao retomar.
53. HUD: alfa do examinar assentado no alvo não paga
    `move_toward` por frame (contador
    `escritas_evitadas24`).
54. HUD: alfa do objetivo assentado idem.
55. HUD: alfa da legenda assentado (sem fala, o caso
    comum) não paga ternário + `move_toward` por frame.
56. Visual: `aplicar_atmosfera` e a transição entre
    eras usam o perfil somente-leitura cacheado
    (`perfil_atmosfera_leitura`, onda 10) em vez do
    `duplicate()` por chamada — `_aplicar_perfil` e
    `misturar_perfis` leem sem mutar (conferido: zero
    escrita em `p[...]`).
57. Otimização: estado da fila de pré-aquecimento
    resolvido 1× por frame (eram dois `is_empty()` +
    ternário); fila vazia/pausada não lê o monitor de
    processo (contador `preaquecimento_evitados24`).

## Contagem

**57 itens** nesta onda. Acumulado da frente de sistemas:
~3.852 + 57 = **~3.909** (sem somar as frentes paralelas
de animação/casa das ondas 23–24, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 banco, 0,40 leite/gaveta, 0,35
  pneu), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Pêndulo sul/chaveiro são por distância ao ponto fixo
  da casa 23 (2,6/2,02/−11,16 e 3,98/1,64/−7,2), não
  por nó do mundo: se a frente casa mover os props, o
  som fica no lugar velho (mesmo limite do
  samambaia/correio). Dois relógios tic-tacando na casa
  (casa 19 + casa 23) pode soar dobrado perto da sala —
  conferir de ouvido no aparelho.
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13. O ciclo
  do caderno é gesto de estudo no quarto do skate, não
  gesto de skate (não há órfã de skate/bola); o do
  violão usa banco de quintal pelo banco da varanda
  (mesma forma de sentar/levantar).
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O perfil somente-
  leitura é compartilhado: quem mutar o dicionário
  retornado quebra o cache — os dois chamadores atuais
  não mutam, e `perfil_atmosfera` (com duplicate) segue
  existindo pra quem precisa mutar.
