# Atualizações 24h — Onda 28: sistemas (integração onda 27)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas28`). A casa 27
pôs comedouro de pássaros no quintal, casinha do
cachorro e cabideiro de chapéus na varanda, prateleira
de plantas no estar superior, quadro de formatura na
sala, nicho com vela no corredor e móbile de origami
girando no quarto 3; a animação 27 mexeu só em
`corpo_mint.gd` (rosto/roupa), sem animação nova pra
ligar. Como na onda 27, esta liga os props da casa 27
por gesto temático já existente no ciclo certo (append
no fim, sem quebrar os giros anteriores), som no
contato e ambiente por proximidade. Roteiro/falas
intactos (md5 de `prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa28-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas28` **52/52**;
regressão `qa_24h_sistemas27` **46/46**.

## Gestos da casa 27 nos ciclos (append temático)

1. Quadro (14→15, ciclo mais curto): + `limpar_janela`
   (vidro do quadro de formatura da sala).
2. Mural (31→32): + `olhar_fotografia` (foto pequena
   do nicho do corredor).
3. Animal/quintal (29→30): + `borrifar_agua_planta`
   (água da bandeja do comedouro).
4. Animal/quintal (30→31): + `acariciar_cachorro`
   (casinha do cachorro da varanda).
5. Janela (40→41): + `pendurar_casaco_cabide`
   (cabideiro de chapéus da varanda leste).
6. Instrumento (28→29): + `regar_planta` (prateleira
   de plantas do estar superior).
7. Caderno (35→36): + `dobrar_carta_bolso` (papel do
   móbile de origami do quarto 3 dobra na mão).
8. Encerrar a inspeção para os sete gestos novos
   (loop `acariciar_cachorro`/`regar_planta` não vazam
   pra exploração).

## Som no contato (quadro, nicho, comedouro, casinha, cabideiro, plantas, origami)

9. Vidro limpa no contato de `limpar_janela` (vidro,
   fase 0,40).
10. Foto olha no contato de `olhar_fotografia` (papel,
    fase 0,35).
11. Borrifador aperta no contato de
    `borrifar_agua_planta` (plástico, fase 0,35).
12. Mão acaricia no contato de `acariciar_cachorro`
    (tecido, fase 0,40).
13. Chapéu pendura no contato de
    `pendurar_casaco_cabide` (tecido, fase 0,45).
14. Regador verte no contato de `regar_planta`
    (cerâmica, fase 0,40).
15. Papel dobra no contato de `dobrar_carta_bolso`
    (papel, fase 0,40). Nenhum dos sete tinha som de
    contato antes — vale também nos ciclos antigos
    onde esses gestos já apareciam.

## Ambiente da casa 27 (perto ouve, longe silêncio)

16. Passarinhos bicam a bandeja do comedouro do
    quintal a menos de 2,7 m, a cada 12–22 s. Contador
    `_comedouro_ouvido28`.
17. Tigela da casinha do cachorro tilinta na varanda
    oeste a menos de 2,5 m, a cada 18–32 s. Contador
    `_casinha_cachorro_ouvida28`.
18. Chama do nicho de vela do corredor crepita a
    menos de 2,2 m, a cada 14–26 s. Contador
    `_nicho_vela_ouvido28`.
19. Móbile de origami farfalha no quarto 3 a menos de
    2,5 m, a cada 11–20 s. Contador
    `_mobile_origami_ouvido28`. Distância ao quadrado
    nos quatro, sem sqrt por frame; intervalos longos
    e raio curto pra não empilhar com os ambientes das
    ondas 19–27. Cabideiro, prateleira de plantas e
    quadro de formatura não ganharam ambiente
    (chapéu/planta/quadro parados não soam sozinhos);
    entraram pelos gestos.
20. `Audio.comedouro_passaros(variacao)`: bicadas
    curtas na bandeja + grãos rolando, sem canto
    (noite), cacheado.
21. `Audio.casinha_cachorro_varanda(variacao)`: arrasto
    de quem se ajeita + tigela de metal rara, cacheado.
22. `Audio.nicho_vela_corredor(variacao)`: micro-estalos
    de chama, sem zumbido de lâmpada, cacheado.
23. `Audio.mobile_origami_quarto(variacao)`: farfalho
    seco de papel girando, cacheado.
24. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

25. Câmera: comprimento horizontal do salto do alvo
    calculado 1× e teleporte por `length_squared` — o
    lead pagava `length()` 3D + `vel.length()` (duas
    raízes) por frame com alvo vivo (contador
    `escritas_evitadas28`).
26. Câmera: distância² ao destino da âncora 1× por
    frame, reusada no snap, no assentado e na
    varredura livre (eram três contas iguais).
27. Câmera: FOV alvo sem inspeção nem janela é o base
    exato, sem multiplicações dos pesos zerados.
28. HUD: largura já aplicada da barra de saúde
    cacheada — barra assentada com fundo visível não
    paga `absf(size.x - largura)` por frame (contador
    `escritas_evitadas28`).
29. HUD: largura já aplicada da barra de contaminação
    idem.
30. Visual: slot de atmosfera (era+nível) guarda a
    referência do cache — pedido repetido não monta
    chave String + hash; o `duplicate()` mutável
    continua (QA muta a cópia e o cache fica limpo,
    contador `leituras_evitadas28`).
31. Visual: slot da luz de destaque por nível idem,
    sem hash de dicionário por pedido.
32. Visual: `limpar_cache` solta os dois slots junto
    (pressão de memória não segura dicionário pelo
    atalho).
33. Otimização: resto do timer de LOD por subtração
    no caso comum (< 2 intervalos); `fmod` só no hitch
    grande (contador `fmod_evitados28`).
34. Otimização: resto do timer de debug idem.

## Contagem

**34 itens** nesta onda. Acumulado da frente de sistemas:
~4.031 + 34 = **~4.065** (sem somar as frentes paralelas
de animação/casa das ondas 27–28, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 chapéu, 0,40 vidro/cachorro/planta/papel, 0,35
  foto/borrifador), não metadado do corpo: se a frente
  de animação retocar os quadros, dessincroniza.
- Ambiente da casa 27 é por distância ao ponto fixo
  (−3,9/1,9/−4,15; −2,6/0,42/−6,2; −1,02/2,2/−12,6;
  1,4/2,66/−16,2), não por nó do mundo: se a frente
  casa mover os props, o som fica no lugar velho
  (mesmo limite das ondas 19–27). Comedouro e casinha
  ficam perto um do outro na varanda/quintal oeste e
  podem empilhar — conferir de ouvido no aparelho;
  intervalos longos/raio curto mitigam, não garantem.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 27), não animação nova — qualidade do
  gesto é o teste no iPhone 13. `segurar_rosto_outro`
  segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. Largura aplicada só
  economiza assentada; andando/danando recalcula
  (correto). Slot de atmosfera guarda referência ao
  perfil do cache e devolve cópia; `limpar_cache`
  solta os slots.
- A primeira rodada do QA pegou um parse error real
  meu (linha do `_animacao` do ciclo animal comida no
  patch); corrigido e rodada refeita do zero. A
  regressão da onda 27 pegou outro: a distância² reusada
  lia o pré-snap e a varredura encurtava o braço,
  quebrando o cache de pitch (45/46); o snap/assentado
  agora zeram a distância reusada e a regressão fechou
  46/46, com o QA28 refeito depois (52/52).
