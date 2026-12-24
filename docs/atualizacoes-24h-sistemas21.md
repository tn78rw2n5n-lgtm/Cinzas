# Atualizações 24h — Onda 21: sistemas (integração onda 20)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas21`). A casa 20 pôs
quadro do farol sobre a cabeceira, baú de cobertores,
suporte de papel-toalha, prateleira de vinis com
toca-discos, toalheiro, escada de mão/baldes/vassoura na
garagem e catavento na grade da sacada; a animação 20
corrigiu peso de dedo na calça, olho enterrado, barba na
garganta e gola/cabelo no corpo Mint. Esta onda liga os
props da casa 20 com animações órfãs do catálogo (sem
chamador fora de `personagem.gd`, auditadas antes de
mexer) e som ambiente por proximidade. Roteiro/falas
intactos. Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa21-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
antes de mexer, QA20 re-rodado na árvore assentada da
onda 20 — 48/48, sem falha de integração. Depois: QA novo
`qa_24h_sistemas21` **51/51** (já com `mundo.gd`/
`corpo_mint.gd` da onda 21 das frentes paralelas copiados
para a cópia), regressões `qa_24h_sistemas20` 48/48 e
`qa_24h_sistemas19` 44/44 e `qa_24h_cutscenes` 99/99. O QA19 testava a volta do
ciclo do quadro no giro 4 (ciclo de 3); com o append da
onda 21 o ciclo tem 5 e a volta é no giro 6 — expectativa
do QA19 atualizada com nota no arquivo, contagem igual. As
primeiras rodadas do QA21 morreram no meio sob carga/
memória das capturas paralelas das frentes casa/animação
21 (44 ok sem falha, log cortado; QA20 conhecido também
morreu igual na mesma janela) — re-rodado com o ambiente
livre, verde de ponta a ponta. Erros de loader de textura
CC0 na cópia são pré-existentes de outra frente, sem
`SCRIPT ERROR`.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `sentar_banco` (ouvir o vinil da sala,
   casa 20).
2. Violão: + `levantar_banco`.
3. Janela: + `acenar_vizinho_rua` (catavento da sacada,
   casa 20).
4. Janela: + `acenar_rua`.
5. Janela: + `chamar_vizinho_portao`.
6. Mural: + `mexer_panela` (cozinha do papel-toalha,
   casa 20).
7. Mural: + `provar_comida`.
8. Mural: + `escorrer_macarrao`.
9. Mural: + `acender_fogao`.
10. Bancada: + `varrer_garagem_vassoura` (vassoura do
    fundo da garagem, casa 20).
11. Bancada: + `carregar_balde` (baldes empilhados).
12. Bancada: + `despejar_balde`.
13. Bancada: + `juntar_po_pa_lixo`.
14. Bancada: + `subir_escada` (escada de mão da garagem).
15. Bancada: + `descer_escada`.
16. Caixinha: + `por_cobertor_cama` (baú de cobertores,
    casa 20).
17. Caixinha: + `dobrar_roupa`.
18. Caixinha: + `sacudir_travesseiro_cama`.
19. Caixinha: + `puxar_lencol`.
20. Foto: + `pendurar_toalha_banheiro` (toalheiro,
    casa 20).
21. Foto: + `secar_rosto_toalha_banheiro`.
22. Foto: + `enxugar_cabelo_toalha`.
23. Foto: + `lavar_maos`.
24. Quadro: + `examinar_quadro` (quadro do farol,
    casa 20).
25. Quadro: + `pendurar_quadro`.
26. Encerrar a inspeção para as 25 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 20

27. Quadro encosta na parede no contato de
    `pendurar_quadro` (fase 0,45 dos quadros), não no
    disparo.
28. Colher na panela no contato de `mexer_panela`
    (metal, fase 0,35).
29. Toalha no toalheiro no contato de
    `pendurar_toalha_banheiro` (tecido, fase 0,45).
30. Vassoura no chão no contato de
    `varrer_garagem_vassoura` (tecido, fase 0,35).
31. Vinil da prateleira da sala (casa 20) estala quando
    o Marley está a menos de 3,2 m na exploração, a cada
    9–16 s; longe, silêncio. Contador `_vinil_ouvidos21`.
32. Catavento da grade da sacada (casa 20) gira no vento
    a menos de 2,7 m, a cada 6–11 s. Contador
    `_catavento_ouvidos21`. Distância ao quadrado nos
    dois, sem sqrt por frame.
33. `Audio.vinil_estalido(variacao)`: chiado de agulha e
    estalos secos sintetizados, cacheado por variação.
34. `Audio.catavento_giro(variacao)`: pás cortando o
    vento em rajada lenta com tique por volta, cacheado.
35. `preaquecer_casa_noite` inclui vinil e catavento.

## Câmera, HUD, visual, otimização (guardas de escrita)

36. Câmera: lead assentado em zero não paga
    lerp/`length` por frame parado (contador
    `escritas_evitadas21`).
37. HUD: objetivo apagado assentado (alfa/alvo/pulso 0
    e alfa escrito já 0) não monta `Color` nem consulta
    o cache de cor por frame.
38. HUD: idem status apagado assentado (contador
    `escritas_evitadas21` nos dois).
39. Visual: luz prática fraca demais para o respiro
    passar do limiar de escrita (base × amp ≤ 0,0005)
    assenta exata na base uma vez e não paga sin/meta
    de fase em `atualizar_luzes_praticas`.
40. Otimização: overlay de debug escondido não acumula
    timer nem chama a montagem a cada 0,5 s para
    retornar vazia (contador `debug_evitados21`); ao
    ligar, o primeiro texto sai no próximo tick.

## Contagem

**40 itens** nesta onda. Acumulado da frente de sistemas:
~3.710 + 40 = **~3.750** (sem somar as frentes paralelas
de animação/casa das ondas 20–21, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 quadro/toalha, 0,35 panela/
  vassoura), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Vinil/catavento são por distância ao ponto fixo da
  casa 20 (−4,5/1,52/−11,28 e 2,02/4,48/−6,08), não por
  nó do mundo: se a frente casa mover os props, o som
  fica no lugar velho (mesmo limite do pêndulo/chaves).
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13.
  `subir_escada`/`descer_escada` são o ciclo de degrau
  genérico aplicado à escada de mão da garagem.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho.
