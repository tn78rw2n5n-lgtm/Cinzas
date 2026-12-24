# Atualizações 24h — Onda 29: sistemas (integração onda 28)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas29`). A casa 28
pôs piscina inflável no quintal leste, aquário na
cozinha, teclado musical no quarto superior, globo
terrestre no estar superior, varas de pesca na garagem,
porta-chaves no hall e máquina de costura no quarto dos
pais; a animação 28 mexeu só em `corpo_mint.gd`
(rosto/roupa), sem animação nova pra ligar. Como na onda
28, esta liga os props da casa 28 por gesto temático já
existente no ciclo certo (append no fim, sem quebrar os
giros anteriores), som no contato e ambiente por
proximidade. Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa29-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas29` **55/55** +
`qa_24h_sistemas29_otim` **2/2** (cena mínima: o gate
de processo leve do pré-aquecimento não abre com a
cena da casa rodando no headless);
regressão `qa_24h_sistemas28` **52/52**.

## Gestos da casa 28 nos ciclos (append temático)

1. Quadro (15→16, ciclo mais curto): +
   `girar_antena_radio` (globo do estar superior gira
   no eixo inclinado).
2. Instrumento (29→30): + `digitar_notebook_mesa`
   (dedos nas teclas do teclado musical do quarto
   superior; `digitar` puro cai no fallback do celular
   no diretor — o QA pegou e trocou).
3. Animal/quintal (31→32): + `regar_planta_mangueira`
   (mangueira enche a piscina inflável do quintal
   leste).
4. Xícara/cozinha (32→33): + `alimentar_papagaio`
   (ração pros peixinhos do aquário da cozinha).
5. Bancada (57→58): + `amarrar_sacola` (linha/isca
   das varas de pesca da garagem amarra na mão).
6. Relógio/hall (31→32): + `pendurar_chave` (chave no
   gancho do porta-chaves do hall).
7. Caixinha (41→42): + `costurar` (tecido na máquina
   de costura do quarto dos pais).
8. Encerrar a inspeção para os gestos novos que
   faltavam (`girar_antena_radio`, `amarrar_sacola`,
   `pendurar_chave`, `costurar`; `digitar_notebook_mesa`,
   `regar_planta_mangueira` e `alimentar_papagaio` já
   estavam — loop não vaza pra exploração).

## Som no contato (globo, teclado, piscina, aquário, varas, porta-chaves, costura)

9. Globo gira no contato de `girar_antena_radio`
   (plástico, fase 0,40).
10. Tecla aperta no contato de `digitar_notebook_mesa`
    (plástico, fase 0,35).
11. Mangueira verte no contato de
    `regar_planta_mangueira` (plástico, fase 0,40).
12. Ração cai no contato de `alimentar_papagaio`
    (papel, fase 0,35).
13. Linha amarra no contato de `amarrar_sacola`
    (tecido, fase 0,40).
14. Chave pendura no contato de `pendurar_chave`
    (metal, fase 0,45).
15. Tecido costura no contato de `costurar` (tecido,
    fase 0,40). Nenhum dos sete tinha som de contato
    antes — vale também nos ciclos/cenas antigos onde
    esses gestos já apareciam.

## Ambiente da casa 28 (perto ouve, longe silêncio)

16. Água da piscina inflável balança no quintal leste
    a menos de 2,7 m, a cada 14–24 s. Contador
    `_piscina_ouvida29`.
17. Filtro do aquário borbulha na cozinha a menos de
    2,5 m, a cada 11–19 s. Contador `_aquario_ouvido29`.
18. Globo gira no eixo no estar superior a menos de
    2,5 m, a cada 16–28 s. Contador `_globo_ouvido29`.
19. Chaves tilintam no porta-chaves do hall a menos de
    2,5 m, a cada 18–30 s. Contador
    `_porta_chaves_ouvido29`. Distância ao quadrado nos
    quatro, sem sqrt por frame; intervalos longos e
    raio curto pra não empilhar com os ambientes das
    ondas 19–28. Teclado, varas e máquina de costura
    não ganharam ambiente (parados não soam sozinhos);
    entraram pelos gestos.
20. `Audio.piscina_inflavel_quintal(variacao)`: água
    balançando contra o anel de vinil, sem splash,
    cacheado.
21. `Audio.aquario_cozinha(variacao)`: bolhas curtas
    do filtro, sem zumbido contínuo, cacheado.
22. `Audio.globo_estar_superior(variacao)`: atrito
    seco do eixo girando, cacheado.
23. `Audio.porta_chaves_hall(variacao)`: tilinto curto
    de chaves nos ganchos, cacheado.
24. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

25. Câmera: varredura final assentada sai por
    `length_squared` (< 0,0025), sem raiz por frame
    (contador `escritas_evitadas29`).
26. Câmera: tolerância da varredura ao quadrado 1×
    (eram duas contas iguais na condição) e
    comprimento do movimento 1× reusado na fração
    segura (eram duas raízes no acerto).
27. HUD: letterbox assentado exato não paga
    `is_equal_approx` por frame (contador
    `escritas_evitadas29`).
28. HUD: WhatsApp assentado exato idem.
29. HUD: notificação assentada exata idem.
30. Visual: `misturar_perfis_em` com t=0 devolve o
    perfil a exato por `merge`, sem lerp chave a chave
    (contador `leituras_evitadas29`); t>0 segue igual.
31. Visual: slot do último pedido de `cores_status`
    (daltonismo) — leitura repetida não paga hash;
    `limpar_cache` solta o slot junto.
32. Visual: amplitude do respiro das luzes práticas
    calculada 1× fora do loop (era um ternário por
    luz, toda chamada com a casa acesa).
33. Otimização: `tolerancia_cache_camera` por `match`
    — o literal de tabela alocava um Array novo a cada
    chamada da varredura da câmera (contador
    `intervalos_evitados29_static`, valores iguais).
34. Otimização: `intervalo_varredura_camera` idem.
35. Otimização: rótulo da tarefa de pré-aquecimento
    lido 1× ao executar (eram dois `String()` na mesma
    tarefa; contador `intervalos_evitados29`).

## Contagem

**35 itens** nesta onda. Acumulado da frente de sistemas:
~4.065 + 35 = **~4.100** (sem somar as frentes paralelas
de animação/casa das ondas 28–29, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 chave, 0,40 globo/mangueira/linha/tecido, 0,35
  tecla/ração), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Ambiente da casa 28 é por distância ao ponto fixo
  (5,02/0,37/−5,65; 3,3/2,06/−14,76; 3,3/4,55/−7,32;
  4,34/1,84/−9,85), não por nó do mundo: se a frente
  casa mover os props, o som fica no lugar velho
  (mesmo limite das ondas 19–28). Aquário e porta-chaves
  ficam na mesma metade leste da casa e podem empilhar
  perto da cozinha/hall — conferir de ouvido no
  aparelho; intervalos longos/raio curto mitigam, não
  garantem.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 28), não animação nova — qualidade do
  gesto é o teste no iPhone 13. `segurar_rosto_outro`
  segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. A mistura t=0 só
  economiza no início da transição; o slot de cores
  só no pedido repetido; as tabelas por `match`
  economizam a alocação do Array, não a chamada.
- A primeira rodada do QA pegou três coisas reais:
  `digitar` vira celular no fallback do diretor
  (trocado por `digitar_notebook_mesa`), a varredura
  assentada não disparava com a câmera em movimento no
  rig vivo (teste passou a chamar a varredura com a
  câmera assentada) e o gate de processo leve do
  pré-aquecimento não abre com a cena da casa no
  headless (rótulo testado em cena mínima isolada,
  `qa_24h_sistemas29_otim`, mesmo código).
