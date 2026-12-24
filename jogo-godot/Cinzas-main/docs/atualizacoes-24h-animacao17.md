# Onda 17 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação. Tema: polir mãos/rosto/transições e 16
animações curtas novas da casa do prólogo. Arquivos de jogo
mexidos: `scripts/personagem.gd` e `scripts/corpo_mint.gd`.
QA novo `docs/ferramentas/qa_24h_animacao17.gd/.tscn`.
Roteiro/falas intactos; `gameplay.gd`/`mundo.gd` não tocados.
Nada publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao17` (novo) | **55 pass / 0 fail** |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR`. Capturas em
`~/workspace/cinzas-capturas-24h-animacao17/`: 19 PNG (elenco
em ações novas, Amaric de perfil p/ barba, close das mãos na
fotografia, cada animação nova na fase de contato; harness,
não substitui o teste no iPhone 13).

Métricas medidas no QA novo:

- Transições idle→cada nova: maior passo 0,032–0,173 rad/frame
  e raiz ≤ 0,021 m/frame (acenar é o mais rápido, braço sobe).
- Troca no meio da entrada (peso 0,45, cadarço→acenar):
  0,131 rad/frame, raiz 0,008 — sem o salto da fração andada.
- Entrar na conversa Mixamo na fase 0,5: crossfade
  dimensionado p/ 1,10 s pela pose de entrada, passo máximo
  0,035 rad / 0,018 m por frame.
- Poses-chave: mãos da fotografia a 0,27 m uma da outra no
  peito; mão do aceno a 1,85 m (cabeça 1,55); cadarço com
  cabeça a 0,95 m e mão a 0,37 m; mãos do esfregar-rosto a
  0,35 m da cabeça; cumprimento com mão a z=0,48 m.
- Dedos: pinça da fotografia indicador 0,58 rad × médio 0,38;
  indicador do interruptor gira 0,62 rad até o contato; leque
  do aceno indicador×mindinho 0,25 rad.
- Mão na malha: ponta do médio a 0,150 m do centroide do
  pulso (proporcional p/ 1,90 m), palma com 0,121 m de
  espalhamento — encurtou no eixo sem afinar.

## Itens reais

### Transições (1–6)
1. Crossfade parte da **pose final do último frame** (base +
   animação + camadas, já limitada, `_pose_ant2/_raiz_ant2`):
   trocar de animação no meio da entrada/saída (peso ≤ 0,5)
   partia da pose base pura e a junta saltava a fração que já
   tinha andado.
2. Duração do crossfade dimensionada pela **pose de entrada**
   (fase inicial/offset de identidade/família mesa↔sofá
   amostrada em `tocar_animacao`), não pelo quadro 0 do
   clipe — entrar no meio da conversa de 44 s ficava curto.
3. Re-tocar o mesmo loop **durante a saída** cancela a saída e
   mantém a fase (antes reiniciava do zero: gesto/boca
   saltavam p/ o início se o diretor reafirmasse o estado).
4. Boca da animação entra junto com o crossfade do corpo
   (trocar comer→outra saltava a boca num frame).
5. Preensão base dos dedos acompanha o crossfade (trocar de
   animação com peso cheio fechava/abria a mão num frame;
   agora solta e repega durante a mistura).
6. Dedos do overlay Mixamo (onda 16) idem: preensão entra
   com o crossfade, não no primeiro frame.

### Animações curtas novas (7–22)
Todas com antecipação/contato/absorção, `contato`/`prop` em
`info_animacao` p/ o diretor encenar sem número mágico,
preensão base + perfil fino de dedos (item 24) e camada de
vida (item 23). Durações 1,3–3,4 s.
7. `segurar_fotografia` (loop 3,4 s, boca `ternura`,
   prop `entre_maos`) — segurar a foto com as duas mãos,
   olhar varre a imagem.
8. `guardar_celular_bolso` (1,7 s, contato 0,62 no bolso).
9. `tirar_celular_bolso` (1,6 s, contato 0,38) — par do
   WhatsApp do prólogo sem depender só do `mexer_celular`.
10. `apagar_luz_interruptor` (1,3 s, contato 0,50, índice
    aperta — ver item 24).
11. `encher_copo_torneira` (2,6 s, copo na esquerda
    `pulso_e`, direita abre/fecha a torneira, boca
    `concentrado`).
12. `lavar_maos_pia` (loop 2,8 s, esfrega alternada).
13. `secar_maos_toalha` (2,4 s, prop `entre_maos`, sacode
    as mãos no fim).
14. `acariciar_papagaio` (loop 3,2 s, boca `ternura`,
    carinho lento com a direita, cabeça inclinada).
15. `amarrar_cadarco` (3,0 s, agacha raiz −0,45, pinça nas
    duas mãos, puxa o laço, boca `concentrado`).
16. `acenar_despedida` (2,2 s, braço sobe pela frente e
    acena com o antebraço, dedos em leque).
17. `encolher_ombros` (1,6 s, ombros sobem, palmas p/ cima,
    cabeça inclina — "não sei" sem fala).
18. `esfregar_rosto_cansaco` (2,6 s, mãos no rosto esfregam,
    solta o ar no fim, boca `cansaco`).
19. `ajustar_camiseta` (1,8 s, puxa a barra e alisa a frente).
20. `pousar_xicara_mesa` (1,9 s, contato 0,58, dedos abrem
    ao soltar — par do café na janela).
21. `servir_cafe_garrafa` (2,8 s, garrafa inclina sobre a
    xícara da outra mão, boca `concentrado`).
22. `cumprimentar_mao` (2,0 s, estende, aperta sacudindo
    duas vezes, acena com a cabeça, boca `ternura`).

### Camada, dedos e boca das novas (23–26)
23. `_camada_24h17`: respiração nos ombros, cabeça viva
    micro com seed da identidade, transferência de peso e
    tremor fino de tarefa nos loops, assentamento de 4 mm
    do corpo no contato e **piscar curto no contato**
    (interruptor/bolso/xícara/aperto marcam no rosto).
24. `_dedos_24h17`: perfil fino por ação — pinça
    (fotografia/cadarço/camiseta: polegar+indicador lideram),
    índice que aperta (interruptor), palma aberta em leque
    (acenar/acariciar/encolher), esfrega alternada
    (pia/toalha/rosto), preensão que fecha no contato e abre
    ao soltar (bolso/xícara/cumprimento). Entra com o
    crossfade.
25. Bocas novas no mesmo sistema das existentes: `ternura`
    (sorriso contido que nasce e assenta), `concentrado`
    (lábio aperta leve na tarefa) e `cansaco` (solta o ar
    no fim do gesto).
26. Ombro Z p/ dentro nas ações de duas mãos: com a
    convenção antiga (ombro Z p/ fora + cotovelo Y) as mãos
    ficavam a 0,71–0,85 m uma da outra segurando foto/celular
    (medido também em `olhar_fotografia`/`mexer_celular`
    existentes, não mexidos nesta onda); nas novas, 0,25 m.

### Corpo Mint — mão e rosto (27–30)
27. Encurtamento da mão só no **eixo cotovelo→pulso**
    (comprimento do dedo 0,87/0,80) preservando a largura
    (0,98/0,95): o encolhimento uniforme afinava a mão junto
    (dedo longo E fino no close do celular da onda 16).
    Unha acompanha o mesmo encurtamento axial.
28. **Nadadeira do quadril corrigida**: o asset tem ~120
    slots de vértice longe do pulso (> 0,25 m, coxa) com peso
    de pulso/dedo até 0,19 — quando a mão saía de perto do
    corpo, a coxa esticava até ela (capturas desta onda).
    Peso de mão longe do pulso agora migra p/ o quadril do
    mesmo lado (ou cotovelo acima da cintura); QA mede zero
    slots restantes. O encolhimento da mão também só age a
    < 0,20 m do pulso.
29. Barba (shader): borda superior segue a mandíbula (alta
    na costeleta, baixa no queixo) com irregularidade de
    fio e transição mais larga — a reta horizontal lia
    retângulo colado na bochecha no perfil do Amaric
    (captura da onda 16). Bigode afina nas pontas.
30. Fio da barba: listra fina demais lia código de barras
    no perfil; fio diagonal suave e cobertura um tico menor.

## Limites honestos / encenação pendente (diretor)

- As 16 novas ainda não são chamadas pelo diretor
  (mundo/gameplay fora desta frente): fotografia, papagaio,
  xícara e celular do prólogo podem trocar p/ elas usando
  `contato`/`prop` de `info_animacao`.
- `olhar_fotografia`/`mexer_celular` antigos seguem com as
  mãos a 0,75–0,85 m (item 26): corrigir a convenção neles é
  mexer em animação já encenada — fica p/ rodada própria
  com captura antes/depois.
- Mão continua sendo a do Mint com juntas de dedo do
  conversor que não casam perfeitamente com a malha;
  encurtar no eixo e tirar o peso errado da coxa melhora a
  leitura, não vira mão esculpida — conferir no iPhone 13.
- Nas capturas ainda aparece o flap triangular da calça no
  quadril e a barba do Amaric ainda lê faixa na bochecha no
  perfil (melhorou o envolvimento do pescoço, não sumiu):
  são defeitos pré-existentes da malha/máscara, registrados
  aqui sem maquiar.
