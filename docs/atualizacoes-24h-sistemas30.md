# Atualizações 24h — Onda 30: sistemas (integração onda 29)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas30`). A casa 29
pôs telescópio na sacada, bateria no quarto do Marley,
telefone fixo na cozinha, cesta de basquete no quintal,
máquina de escrever no estar superior, xadrez na mesa
do quintal e patins com capacete no hall; a animação 29
mexeu só em `corpo_mint.gd` (rosto/roupa), sem animação
nova pra ligar. Como nas ondas anteriores, esta liga os
props da casa 29 por gesto temático já existente no
ciclo certo (append no fim, sem quebrar os giros
anteriores), som no contato e ambiente por
proximidade. Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa30-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas30` **51/51**; regressão
`qa_24h_sistemas29` **55/55**.

## Gestos da casa 29 nos ciclos (append temático)

1. Janela (41→42): + `olhar_ceu_noite` (olho no
   telescópio da sacada).
2. Instrumento (30→31): + `tamborilar_mesa`
   (baquetas na bateria do quarto do Marley).
3. Xícara/cozinha (33→34): + `atender_celular`
   (monofone do telefone fixo da cozinha no ouvido).
4. Animal/quintal (32→33): + `apontar_longe` (mira
   no aro da cesta de basquete do quintal).
5. Mural (32→33): + `anotar_caderno_estudo` (teclas
   da máquina de escrever do estar superior).
6. Quadro (16→17, ciclo mais curto): +
   `apontar_lapis_caderno` (peça do xadrez da mesa
   do quintal aponta no tabuleiro;
   `examinar_quadro` já estava no ciclo).
7. Relógio/hall (32→33): + `amarrar_cadarco`
   (cadarço dos patins do hall amarra).
8. Encerrar a inspeção para os gestos novos que
   faltavam (`tamborilar_mesa`, `apontar_longe`,
   `apontar_lapis_caderno`; `olhar_ceu_noite`,
   `anotar_caderno_estudo`, `amarrar_cadarco` e
   `atender_celular` já estavam — loop não vaza pra
   exploração).

## Som no contato (telescópio, bateria, telefone, cesta, máquina, xadrez, patins)

9. Céu olha no contato de `olhar_ceu_noite`
   (metal, fase 0,40).
10. Baqueta bate no contato de `tamborilar_mesa`
    (madeira, fase 0,35).
11. Monofone pega no contato de `atender_celular`
    (plástico, fase 0,40).
12. Mira aponta no contato de `apontar_longe`
    (plástico, fase 0,45).
13. Tecla anota no contato de
    `anotar_caderno_estudo` (metal, fase 0,35).
14. Peça aponta no contato de
    `apontar_lapis_caderno` (madeira, fase 0,40).
15. Cadarço amarra no contato de `amarrar_cadarco`
    (tecido, fase 0,45). Nenhum dos sete tinha som
    de contato antes — vale também nos ciclos/cenas
    antigos onde esses gestos já apareciam.

## Ambiente da casa 29 (perto ouve, longe silêncio)

16. Telescópio varre o céu na sacada a menos de
    2,5 m, a cada 16–28 s. Contador
    `_telescopio_ouvido30`.
17. Telefone fixo toca curto na cozinha a menos de
    2,5 m, a cada 24–40 s. Contador
    `_telefone_fixo_ouvido30`.
18. Rede da cesta balança no quintal a menos de
    2,7 m, a cada 15–26 s. Contador
    `_cesta_basquete_ouvida30`.
19. Rodas dos patins giram no hall a menos de
    2,5 m, a cada 18–30 s. Contador
    `_patins_ouvidos30`. Distância ao quadrado nos
    quatro, sem sqrt por frame; intervalos longos e
    raio curto pra não empilhar com os ambientes das
    ondas 19–29. Bateria, máquina de escrever e
    xadrez não ganharam ambiente (parados não soam
    sozinhos); entraram pelos gestos.
20. `Audio.telescopio_sacada(variacao)`: atrito
    seco do eixo varrendo, cacheado.
21. `Audio.telefone_fixo_cozinha(variacao)`: toque
    curto de sino abafado, cacheado.
22. `Audio.cesta_basquete_quintal(variacao)`: rede
    no vento contra o aro, sem quique, cacheado.
23. `Audio.patins_hall(variacao)`: roda curta no
    piso, cacheado.
24. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

25. Câmera: tremor sem alvo e rotação já zerada sai
    cedo, sem ler `Config.reduzir_tremor` por frame
    (contador `escritas_evitadas30`).
26. Câmera: `near` assentado exato não paga
    `is_equal_approx` por frame.
27. Câmera: `fov` assentado exato idem.
28. Câmera: limiares de olhar (inspeção/janela/foco
    suave) por `length_squared`, sem raiz nos três
    sítios.
29. HUD: aviso assentado exato não paga
    `is_equal_approx` por frame — era o último fade
    sem o guarda da onda 29 (contador
    `escritas_evitadas30`).
30. HUD: checagem de dormir com exato primeiro
    (`or` curto-circuita) — assentado não paga os 11
    `is_equal_approx` por frame.
31. Visual: `misturar_perfis_em` com t≥1 devolve o
    perfil b exato por `merge`, simétrico ao t=0 da
    onda 29 (contador `leituras_evitadas30`).
32. Visual: fase base do respiro (`tempo * 2.1`)
    calculada 1× fora do loop de luzes práticas.
33. Visual: slot do material do vidro da noite —
    leitura repetida não paga `has` + índice (dois
    hash); `limpar_cache` solta o slot junto.
34. Otimização: `intervalo_scan_inspecao` por
    `match` — o literal de tabela alocava um Array
    novo a cada chamada (contador
    `intervalos_evitados30_static`, valores iguais).
35. Otimização: `intervalo_mult_sistemas` idem.
36. Otimização: `intervalo_andar_casa` idem.
37. Otimização: `intervalo_prompt_casa` idem.

## Contagem

**37 itens** nesta onda. Acumulado da frente de sistemas:
~4.100 + 37 = **~4.137** (sem somar as frentes paralelas
de animação/casa das ondas 29–30, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 mira/cadarço, 0,40 céu/monofone/peça, 0,35
  baqueta/tecla), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Ambiente da casa 29 é por distância ao ponto fixo
  (1,82/4,12/−6,42; 2,35/1,62/−14,82; 2,55/2,72/−6,84;
  6,28/0,16/−7,9), não por nó do mundo: se a frente
  casa mover os props, o som fica no lugar velho
  (mesmo limite das ondas 19–29). Telescópio e cesta
  ficam perto na fachada/quintal leste e podem
  empilhar — conferir de ouvido no aparelho;
  intervalos longos/raio curto mitigam, não garantem.
  Telefone fixo tocando sozinho é escolha de ambiente
  (toque curto e raro); se soar como evento de
  roteiro no aparelho, é só tirar o ambiente dele.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 29), não animação nova — qualidade do
  gesto é o teste no iPhone 13. `apontar_longe` é mira
  genérica, não arremesso de basquete.
  `segurar_rosto_outro` segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. A mistura t≥1 só
  economiza no fim da transição; o slot do vidro só
  no pedido repetido; as tabelas por `match`
  economizam a alocação do Array, não a chamada.
- A primeira rodada do QA pegou um erro real: a
  reescrita da checagem de dormir do HUD por regex
  quebrou os parênteses de `float(...)` e do ternário
  do interagir (parse error) — corrigido e o QA
  fechou 51/51 com zero `SCRIPT ERROR`.
