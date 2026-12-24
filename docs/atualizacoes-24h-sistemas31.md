# Atualizações 24h — Onda 31: sistemas (integração onda 30)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas31`). A casa 30
pôs pipa empinada sobre o quintal leste, pebolim no
estar superior, prancha de surf no quarto do Marley,
cavalete de pintura no quarto superior, cesta de feira
na cozinha, cesto de roupa e balança no banheiro e
compressor de ar na garagem; a animação 30 mexeu só em
`corpo_mint.gd` (rosto/roupa), sem animação nova pra
ligar. Como nas ondas anteriores, esta liga os props da
casa 30 por gesto temático já existente no ciclo certo
(append no fim, sem quebrar os giros anteriores), som
no contato e ambiente por proximidade. Roteiro/falas
intactos (md5 de `prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa31-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas31` **47/47**; regressão
`qa_24h_sistemas30` **51/51**.

## Gestos da casa 30 nos ciclos (append temático)

1. Animal/quintal (33→34): + `apontar_estrela_ceu`
   (aponta a pipa empinada sobre o quintal leste).
2. Instrumento (31→32): + `girar_roda_bicicleta`
   (varão do pebolim do estar superior gira na mão).
3. Foto (36→37): + `apoiar_parede_descanso` (apoia na
   prancha de surf encostada no quarto do Marley).
4. Quadro (17→18, ciclo mais curto): +
   `escrever_caderno` (pincel na tela do cavalete de
   pintura do quarto superior).
5. Xícara/cozinha (34→35): + `carregar_sacola_mercado`
   (cesta de feira da cozinha carrega pela alça).
6. Relógio/hall (33→34): + `carregar_cesto_roupa`
   (cesto de roupa do banheiro sai no braço; a balança
   ao lado entra pelo mesmo canto).
7. Bancada (58→59): + `lavar_calcada_mangueira`
   (mangueira do compressor de ar da garagem na mão).
8. Encerrar a inspeção para `apontar_estrela_ceu` (os
   outros seis já estavam na lista — loop não vaza pra
   exploração).

## Som no contato (pipa, pebolim, prancha, cavalete, cesta, cesto, compressor)

9. Pipa aponta no contato de `apontar_estrela_ceu`
   (papel, fase 0,45).
10. Varão gira no contato de `girar_roda_bicicleta`
    (metal, fase 0,35).
11. Prancha apoia no contato de
    `apoiar_parede_descanso` (madeira, fase 0,40).
12. Pincel escreve no contato de `escrever_caderno`
    (papel, fase 0,35).
13. Alça carrega no contato de
    `carregar_sacola_mercado` (tecido, fase 0,40).
14. Cesto sai no contato de `carregar_cesto_roupa`
    (tecido, fase 0,45).
15. Mangueira lava no contato de
    `lavar_calcada_mangueira` (plástico, fase 0,40).
    Nenhum dos sete tinha som de contato antes — vale
    também nos ciclos/cenas antigos onde esses gestos
    já apareciam.

## Ambiente da casa 30 (perto ouve, longe silêncio)

16. Rabiola da pipa farfalha no quintal leste a menos
    de 2,7 m do fio/carretel, a cada 13–23 s. Contador
    `_pipa_ouvida31`.
17. Bola do pebolim rola curta no estar superior a
    menos de 2,5 m, a cada 17–29 s. Contador
    `_pebolim_ouvido31`.
18. Prancha range encostada no quarto do Marley a
    menos de 2,5 m, a cada 19–32 s. Contador
    `_prancha_ouvida31`.
19. Compressor liga curto na garagem a menos de 2,5 m,
    a cada 26–42 s. Contador `_compressor_ouvido31`.
    Distância ao quadrado nos quatro, sem sqrt por
    frame; intervalos longos e raio curto pra não
    empilhar com os ambientes das ondas 19–30. Cesta
    de feira, cavalete e cesto/balança não ganharam
    ambiente (parados não soam sozinhos); entraram
    pelos gestos.
20. `Audio.pipa_quintal(variacao)`: rabiola de papel
    no vento, cacheado.
21. `Audio.pebolim_estar_superior(variacao)`: bola
    rolando e batendo no varão, cacheado.
22. `Audio.prancha_surf_quarto(variacao)`: fibra
    rangendo na parede, cacheado.
23. `Audio.compressor_garagem(variacao)`: motor curto
    mantendo pressão, cacheado.
24. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

25. Câmera: salto horizontal do lead por quadrado
    (`salto_h2 < (8·delta)²`) — a raiz só servia pra
    comparar (contador `escritas_evitadas31`).
26. Câmera: limiar de zerar o lead por
    `length_squared`, sem raiz.
27. Câmera: direção do foco de inspeção por
    `length_squared`, sem raiz.
28. HUD: largura do objetivo assentada exata não paga
    `is_equal_approx` a cada `_posicionar` (contador
    `escritas_evitadas31`).
29. HUD: alfa de fundo da legenda exato idem — mesma
    fala/comprimento não reaplica estilo.
30. HUD: alfa da caixa de fabricação exato (1,0/0,62)
    idem, por item.
31. Visual: `parametros_luz_destaque` por `match` — os
    3 Arrays de tabela alocavam na criação do cache
    (contador `leituras_evitadas31`, valores iguais).
32. Visual: multiplicadores de `perfil_comodo` por
    `match` — o literal alocava Dictionary + 6 Arrays
    por criação.
33. Visual: `fator_fog`/`blur` do perfil de atmosfera
    por `match`, sem 2 Arrays.
34. Otimização: `corte_por_tamanho` por `match` — o
    literal de tabela alocava um Array novo a cada
    chamada (contador `intervalos_evitados31_static`,
    valores iguais).
35. Otimização: `orcamento_draw_calls` idem.
36. Otimização: `intervalo_scan_interacao` idem.
37. Otimização: `intervalo_sistemas_lentos` idem.

## Contagem

**37 itens** nesta onda. Acumulado da frente de sistemas:
~4.137 + 37 = **~4.174** (sem somar as frentes paralelas
de animação/casa das ondas 30–31, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 pipa/cesto, 0,40 prancha/cesta/mangueira, 0,35
  varão/pincel), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Ambiente da casa 30 é por distância ao ponto fixo
  (3,6/1,6/−4,35 no fio da pipa, não no losango alto —
  senão o raio nunca alcançava do chão; 2,45/3,78/
  −11,85; −0,74/1,08/−10,72; 4,92/0,36/−15,35), não
  por nó do mundo: se a frente casa mover os props, o
  som fica no lugar velho (mesmo limite das ondas
  19–30). Compressor ligando sozinho é escolha de
  ambiente (curto e raro); se soar como evento de
  roteiro no aparelho, é só tirar o ambiente dele.
  Pebolim/prancha soando parados idem — conferir de
  ouvido no aparelho.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 30), não animação nova — qualidade do
  gesto é o teste no iPhone 13. `girar_roda_bicicleta`
  é giro genérico de roda, não varão de pebolim de
  verdade; `escrever_caderno` é mão escrevendo, não
  pincelada. O ciclo da bancada já vai a 59 giros: o
  gesto do compressor só aparece girando muito — é o
  preço do append sem quebrar os giros anteriores.
  `segurar_rosto_outro` segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. As tabelas visuais só
  economizam na criação do cache (depois é slot); as
  de otimização economizam a alocação do Array, não a
  chamada. O contador da câmera só marca o salto do
  lead; os dois `length_squared` não têm contador
  próprio.
