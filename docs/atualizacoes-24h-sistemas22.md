# Atualizações 24h — Onda 22: sistemas (integração onda 21)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas22`). A casa 21 pôs
aparador com retratos/fruteira na sala, canecas penduradas
na cozinha, prateleira de troféus no quarto, penteadeira
no quarto dos pais, roupão no banheiro, mangueira enrolada
na garagem e bandeirinhas na grade da sacada; a animação
21 pôs as peças do rosto na superfície de cada asset. Esta
onda liga os props da casa 21 com animações órfãs do
catálogo (173 órfãs auditadas antes de mexer: definidas em
`personagem.gd`, sem chamador fora dele) e som ambiente por
proximidade. Roteiro/falas intactos. Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa22-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas22` **54/54**; regressões
`qa_24h_sistemas21` 51/51,
`qa_24h_sistemas20` 48/48, `qa_24h_sistemas19` 44/44 e
`qa_24h_cutscenes` 99/99. A cópia guarda `mundo.gd`/`corpo_mint.gd` da
onda 21 (frentes casa/animação 22 rodando em paralelo na
árvore principal durante a rodada) — a integração final
re-roda na árvore assentada.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `sentar_poltrona` (sala do aparador,
   casa 21).
2. Violão: + `levantar_poltrona`.
3. Violão: + `ajustar_antena_tv`.
4. Violão: + `pegar_almofada_chao`.
5. Xícara: + `guardar_copo_armario` (canecas da cozinha,
   casa 21).
6. Xícara: + `por_jarra_mesa`.
7. Xícara: + `abrir_forno`.
8. Xícara: + `fechar_forno`.
9. Janela: + `pendurar_camisa_varal` (bandeirinhas da
   sacada, casa 21 — varal no mesmo vento).
10. Janela: + `recolher_camisa_varal`.
11. Janela: + `sacudir_roupa_varal`.
12. Janela: + `pendurar_toalha_varal`.
13. Caderno: + `abrir_caderno_estudo` (quarto da
    prateleira de troféus, casa 21).
14. Caderno: + `sublinhar_caderno_estudo`.
15. Caderno: + `apontar_lapis_caderno`.
16. Caderno: + `guardar_lapis_estojo`.
17. Bancada: + `guardar_mangueira_suporte` (mangueira da
    garagem, casa 21).
18. Bancada: + `abrir_torneira_quintal`.
19. Bancada: + `fechar_torneira_quintal`.
20. Bancada: + `limpar_parabrisa_carro`.
21. Bancada: + `passar_cera_carro_pano`.
22. Caixinha: + `ajeitar_gola_espelho` (penteadeira dos
    pais, casa 21).
23. Caixinha: + `aplicar_pomada`.
24. Caixinha: + `pegar_oculos_criado_mudo`.
25. Caixinha: + `abrir_gaveta_criado_mudo`.
26. Foto: + `abrir_chuveiro` (roupão do banheiro,
    casa 21).
27. Foto: + `fechar_chuveiro`.
28. Foto: + `lavar_cabelo`.
29. Foto: + `secar_maos`.
30. Encerrar a inspeção para as 29 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 21

31. Mangueira no suporte no contato de
    `guardar_mangueira_suporte` (tecido, fase 0,45).
32. Copo no armário no contato de `guardar_copo_armario`
    (cerâmica, fase 0,40).
33. Antena da TV no contato de `ajustar_antena_tv`
    (metal, fase 0,35).
34. Camisa no varal no contato de `pendurar_camisa_varal`
    (tecido, fase 0,45).
35. Bandeirinhas da grade da sacada (casa 21) tremulam
    quando o Marley está a menos de 2,7 m na exploração,
    a cada 7–13 s; longe, silêncio. Contador
    `_bandeirinhas_ouvidas22`.
36. Torneira sob a mangueira da garagem (casa 21) pinga
    a menos de 3,0 m, a cada 11–19 s. Contador
    `_torneira_ouvida22`. Distância ao quadrado nos dois,
    sem sqrt por frame.
37. `Audio.bandeirinhas_vento(variacao)`: tecido em
    rajada lenta com estalos macios, cacheado.
38. `Audio.torneira_pingo(variacao)`: pingos esparsos em
    metal/concreto, cacheado.
39. `preaquecer_casa_noite` inclui bandeirinhas e
    torneira.

## Câmera, HUD, visual, otimização (guardas de escrita)

40. Câmera: altura da âncora assentada no alvo não paga
    `move_toward` por frame parado (contador
    `escritas_evitadas22`).
41. Câmera: idem lado cinematográfico e peso do foco
    suave assentados.
42. HUD: examinar apagado assentado (alfa/alvo 0 e alfa
    escrito já 0) não consulta o cache de alfa nem monta
    fator de distância por frame.
43. HUD: idem legenda e botão interagir apagados
    assentados (contador `escritas_evitadas22` nos três).
44. Visual: luz prática com `energia_base` mas sem meta
    `fase_respiro` (montada fora de `luz_pratica`)
    respira com fase 0 em vez de erro de `get_meta` a
    cada chamada de `atualizar_luzes_praticas`.
45. Otimização: sem personagem registrado, o timer de
    LOD não acumula nem acorda `_avaliar_lods` para
    retornar vazio (contador `lod_evitados22`); registrar
    já avalia na hora, então o primeiro LOD não atrasa.

## Contagem

**45 itens** nesta onda. Acumulado da frente de sistemas:
~3.750 + 45 = **~3.795** (sem somar as frentes paralelas
de animação/casa das ondas 21–22, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 mangueira/varal, 0,40 copo, 0,35
  antena), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Bandeirinhas/torneira são por distância ao ponto fixo
  da casa 21 (0/4,22/−6,0 e 4,68/1,1/−16,4), não por nó
  do mundo: se a frente casa mover os props, o som fica
  no lugar velho (mesmo limite do vinil/catavento).
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13. O ciclo
  do caderno é gesto de estudo no quarto dos troféus,
  não gesto de troféu (não há órfã de troféu/medalha).
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho.
