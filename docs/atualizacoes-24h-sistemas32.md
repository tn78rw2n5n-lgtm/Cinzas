# Atualizações 24h — Onda 32: sistemas (integração onda 31)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas32`). A casa 31
pôs rede de descanso na sacada oeste, estojo de violino
no quarto do Marley, prateleira de temperos na cozinha,
caixa de ferramentas e capacete na garagem, tapete de
ioga no quarto superior, suporte de guarda-chuvas no
hall e caixa de som portátil no estar superior; não há
animação 31 nova pra ligar. Como nas ondas anteriores,
esta liga os props da casa 31 por gesto temático já
existente no ciclo certo (append no fim, sem quebrar os
giros anteriores), som no contato e ambiente por
proximidade. Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa32-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas32` **41/41**; regressão
`qa_24h_sistemas31` **47/47**.

## Gestos da casa 31 nos ciclos (append temático)

1. Janela (42→43): + `balancar_rede_varanda_pe`
   (balança a rede de descanso da sacada oeste com o pé).
2. Instrumento (32→33): + `tirar_violao_suporte`
   (instrumento sai do estojo de violino do quarto do
   Marley).
3. Xícara/cozinha (35→36): + `provar_tempero` (prova
   na prateleira de temperos da cozinha).
4. Bancada (59→60): + `procurar_chave_fenda_caixa`
   (procura na caixa de ferramentas da garagem; o
   capacete ao lado entra pelo mesmo canto).
5. Quadro (18→19, ciclo mais curto): +
   `alongar_pescoco_mao` (alongamento no tapete de
   ioga do quarto superior).
6. Relógio/hall (34→35): + `pendurar_casaco_cabide`
   (pendura no suporte de guarda-chuvas do hall;
   abrir/fechar guarda-chuva já estavam no ciclo).
7. Mural (33→34): + `sintonizar_radio` (sintoniza a
   caixa de som portátil do estar superior).
8. Encerrar a inspeção para `provar_tempero` e
   `sintonizar_radio` (os outros cinco já estavam na
   lista — loop não vaza pra exploração).

## Som no contato (rede, violino, tempero, caixa, ioga, caixa de som)

9. Rede balança no contato de
   `balancar_rede_varanda_pe` (tecido, fase 0,45).
10. Instrumento sai no contato de
    `tirar_violao_suporte` (madeira, fase 0,40).
11. Tempero prova no contato de `provar_tempero`
    (vidro, fase 0,40).
12. Chave procura no contato de
    `procurar_chave_fenda_caixa` (metal, fase 0,35).
13. Pescoço alonga no contato de
    `alongar_pescoco_mao` (tecido, fase 0,45).
14. Sintoniza no contato de `sintonizar_radio`
    (plástico, fase 0,35). Nenhum dos seis tinha som
    de contato antes — vale também nos ciclos/cenas
    antigos onde esses gestos já apareciam.
    `pendurar_casaco_cabide` já tinha contato, não
    conta de novo.

## Ambiente da casa 31 (perto ouve, longe silêncio)

15. Corda da rede range na sacada oeste a menos de
    2,5 m, a cada 15–26 s. Contador
    `_rede_sacada_ouvida32`.
16. Caixa de som chia curto em standby no estar
    superior a menos de 2,5 m, a cada 21–35 s.
    Contador `_caixa_som_ouvida32`.
17. Gota pinga dos guarda-chuvas no suporte do hall
    a menos de 2,5 m, a cada 17–29 s. Contador
    `_guarda_chuvas_ouvidos32`. Distância ao quadrado
    nos três, sem sqrt por frame; intervalos longos
    e raio curto pra não empilhar com os ambientes
    das ondas 19–31. Estojo de violino, temperos,
    caixa de ferramentas/capacete e tapete de ioga
    não ganharam ambiente (parados não soam
    sozinhos); entraram pelos gestos.
18. `Audio.rede_sacada(variacao)`: corda rangendo no
    balanço, cacheado.
19. `Audio.caixa_som_estar_superior(variacao)`:
    chiado curto de standby, sem música, cacheado.
20. `Audio.guarda_chuvas_hall(variacao)`: gota
    pingando no suporte, cacheado.
21. `preaquecer_casa_noite` inclui os três.

## Câmera, HUD, visual, otimização (guardas de escrita)

22. Câmera: far por nível via `match` — o literal
    `[150, 190, 230][nivel]` alocava Array na troca
    de nível (contador `escritas_evitadas32`, valores
    iguais).
23. HUD: alfa assentado exato (0/1) não paga
    `is_equal_approx` em `_escrever_alfa` (contador
    `escritas_evitadas32`).
24. HUD: cor assentada exata idem em
    `_escrever_cor`, sem os 4 `absf` por escrita.
25. Visual: glow intensidade/bloom do perfil de
    atmosfera por `match` era×nível — os 10 Arrays
    de tabela alocavam na criação do cache (contador
    `leituras_evitadas32`, valores iguais nas 5 eras).
26. Otimização: `subpasso_kaick` por `match` — o
    literal de tabela alocava um Array novo a cada
    chamada (contador `intervalos_evitados32_static`,
    valores iguais).
27. Otimização: `intervalo_arma_mao` idem.
28. Otimização: `intervalo_viewport_camera` idem.
29. Otimização: `alcance_lanterna` idem.
30. Otimização: teleporte da velocidade alvo por
    `length_squared > 64`, sem raiz (contador
    `raizes_evitadas32`).

## Contagem

**30 itens** nesta onda. Acumulado da frente de sistemas:
~4.174 + 30 = **~4.204** (sem somar as frentes paralelas
de animação/casa das ondas 31–32, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 rede/alongamento, 0,40 violino/tempero, 0,35
  chave/sintonizar), não metadado do corpo: se a
  frente de animação retocar os quadros, dessincroniza.
- Ambiente da casa 31 é por distância ao ponto fixo
  (−3,15/4,12/−7,12; 4,28/3,42/−7,3; 6,28/0,28/−7,25),
  não por nó do mundo: se a frente casa mover os
  props, o som fica no lugar velho (mesmo limite das
  ondas 19–31). Caixa de som chiando em standby e
  gota no guarda-chuva são escolhas de ambiente
  (curtas e raras); se soarem como evento de roteiro
  no aparelho, é só tirar o ambiente deles.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 31), não animação nova — qualidade
  do gesto é o teste no iPhone 13.
  `tirar_violao_suporte` é violão saindo do suporte,
  não violino do estojo; `pendurar_casaco_cabide` é
  casaco no cabide, não guarda-chuva no suporte;
  `alongar_pescoco_mao` é alongamento de pescoço, não
  postura de ioga. O ciclo da bancada já vai a 60
  giros: o gesto da caixa de ferramentas só aparece
  girando muito — é o preço do append sem quebrar os
  giros anteriores. `segurar_rosto_outro` segue órfã
  de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O glow visual só
  economiza na criação do cache (depois é slot); as
  tabelas de otimização economizam a alocação do
  Array, não a chamada; o far da câmera só troca com
  o nível. A velocidade ao quadrado não tem check
  próprio no QA (precisa da otimização iniciada);
  o contador marca a passagem pelo caminho novo.
