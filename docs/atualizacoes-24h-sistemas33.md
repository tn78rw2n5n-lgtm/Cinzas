# Atualizações 24h — Onda 33: sistemas (integração onda 32)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas33`). A casa 32
pôs móbile de aviõezinhos no quarto do Marley, quadro
de recados na cozinha, revisteiro na sala, bicicleta
pendurada na garagem, skate no hall, prateleira de
troféus no quarto superior e planta pendente na grade
da sacada; não há animação 32 nova pra ligar. Como nas
ondas anteriores, esta liga os props da casa 32 por
gesto temático já existente no ciclo certo (append no
fim, sem quebrar os giros anteriores), som no contato
e ambiente por proximidade. Roteiro/falas intactos (md5
de `prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa33-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas33` **46/46**; regressão
`qa_24h_sistemas32` **41/41**. A primeira cópia capturou
`corpo_mint.gd` no meio da edição da frente de animação
33 (parse error alheio); recopiada com a frente assentada,
passou limpa.

## Gestos da casa 32 nos ciclos (append temático)

1. Quadro (19→20, ciclo mais curto): +
   `apontar_estrela_ceu` (aponta os aviõezinhos do
   móbile sobre a cabeceira do quarto do Marley).
2. Mural (34→35): + `examinar_quadro` (lê os recados
   do quadro da divisória da cozinha).
3. Caderno (36→37): + `folhear_livro` (folheia a
   revista do revisteiro ao lado da estante da sala).
4. Bancada (60→61): + `empurrar_bicicleta` (bicicleta
   sai do gancho da parede leste da garagem).
5. Relógio/hall (35→36): + `segurar_corrimao` (segura
   o corrimão pelo equilíbrio do skate do hall).
6. Foto (37→38): + `limpar_mesa` (limpa a prateleira
   de troféus do quarto superior).
7. Janela (43→44): + `regar_vaso_varanda` (rega a
   planta pendente na grade da sacada).
8. Encerrar a inspeção para `folhear_livro` e
   `segurar_corrimao` (os outros cinco já estavam na
   lista — loop não vaza pra exploração).

## Som no contato (recados, revista, bicicleta, skate, troféus, planta)

9. Recados leem no contato de `examinar_quadro`
   (papel, fase 0,40).
10. Revista folheia no contato de `folhear_livro`
    (papel, fase 0,35).
11. Bicicleta empurra no contato de
    `empurrar_bicicleta` (metal, fase 0,40).
12. Corrimão segura no contato de `segurar_corrimao`
    (madeira, fase 0,40).
13. Prateleira limpa no contato de `limpar_mesa`
    (tecido, fase 0,40).
14. Vaso rega no contato de `regar_vaso_varanda`
    (plástico, fase 0,40). Nenhum dos seis tinha som
    de contato antes — vale também nos ciclos/cenas
    antigos onde esses gestos já apareciam.
    `apontar_estrela_ceu` já tinha contato, não conta
    de novo.

## Ambiente da casa 32 (perto ouve, longe silêncio)

15. Móbile de aviõezinhos gira e tilinta leve no
    quarto do Marley a menos de 2,5 m, a cada
    16–27 s. Contador `_mobile_avioes_ouvido33`.
16. Corrente/aro da bicicleta pendurada tilinta raro
    na garagem a menos de 2,5 m, a cada 23–38 s.
    Contador `_bicicleta_garagem_ouvida33`.
17. Folhas da planta pendente mexem no vento da
    sacada a menos de 2,5 m, a cada 14–24 s.
    Contador `_planta_sacada_ouvida33`. Distância ao
    quadrado nos três, sem sqrt por frame; intervalos
    longos e raio curto pra não empilhar com os
    ambientes das ondas 19–32. Quadro de recados,
    revisteiro, skate e troféus não ganharam ambiente
    (parados não soam sozinhos); entraram pelos
    gestos.
18. `Audio.mobile_avioes_quarto(variacao)`: fio e
    madeira tilintando no giro, cacheado.
19. `Audio.bicicleta_garagem(variacao)`: corrente/aro
    tilintando no gancho, sem pedalar, cacheado.
20. `Audio.planta_pendente_sacada(variacao)`: folhas
    no vento da sacada, cacheado.
21. `preaquecer_casa_noite` inclui os três.

## Câmera, HUD, visual, otimização (guardas de escrita)

22. Câmera: arraste curto (≤18 px, gesto de precisão)
    tem fator 1,0 exato por `length_squared`, sem
    `length()` — só o arraste longo paga a raiz da
    curva (contador `escritas_evitadas33`, curva e
    sensibilidade iguais).
23. HUD: letterbox assentado exato (0/1) não paga os
    2 `is_equal_approx` do repetido em
    `definir_letterbox` (contador
    `escritas_evitadas33`).
24. HUD: fade e flash assentados exatos idem em
    `definir_fade`/`definir_flash`, sem approx quando
    o alfa repete e não há tween vivo.
25. Visual: tamanho da textura de `conjunto()` por
    `match` — os 2 Arrays de membership alocavam a
    cada chamada, até no acerto de cache (contador
    `leituras_evitadas33`, tamanhos iguais).
26. Otimização: `intervalo_luz_inspecao` por `match`
    — o literal de tabela alocava um Array novo a
    cada chamada (contador
    `intervalos_evitados33_static`, valores iguais).
27. Otimização: `intervalo_celular_mao` idem.
28. Otimização: `intervalo_boca_amplitude` idem.
29. Otimização: `intervalo_brilho_celular` idem.
30. Otimização: `intervalo_flicker_tv` idem.
31. Otimização: `intervalo_luz_rosto` idem.

## Contagem

**31 itens** nesta onda. Acumulado da frente de sistemas:
~4.204 + 31 = **~4.235** (sem somar as frentes paralelas
de animação/casa das ondas 32–33, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,40 recados/bicicleta/corrimão/troféus/planta,
  0,35 revista), não metadado do corpo: se a frente
  de animação retocar os quadros, dessincroniza.
- Ambiente da casa 32 é por distância ao ponto fixo
  (−3,3/2,32/−12,9; 6,3/1,05/−14,9; −1,4/4,32/−6,18),
  não por nó do mundo: se a frente casa mover os
  props, o som fica no lugar velho (mesmo limite das
  ondas 19–32). Bicicleta tilintando pendurada é
  escolha de ambiente (curta e rara); se soar como
  evento de roteiro no aparelho, é só tirar o
  ambiente dela.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 32), não animação nova — qualidade
  do gesto é o teste no iPhone 13.
  `apontar_estrela_ceu` aponta pro teto, não gira o
  móbile na mão; `segurar_corrimao` é equilíbrio no
  corrimão, não andar de skate; `limpar_mesa` limpa
  superfície, não o troféu na mão. O ciclo da bancada
  já vai a 61 giros: o gesto da bicicleta só aparece
  girando muito — é o preço do append sem quebrar os
  giros anteriores. `segurar_rosto_outro` segue órfã
  de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O `conjunto()` visual
  só economiza a alocação dos Arrays de membership (a
  geração/cache da textura não muda); as tabelas de
  otimização economizam a alocação do Array, não a
  chamada; o arraste curto da câmera economiza a raiz
  no gesto de precisão, não no arraste longo.
