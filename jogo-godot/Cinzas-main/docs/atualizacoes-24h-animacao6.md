# Onda 6 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h6`, `_dedos_24h6`,
`_pecas_24h6`, `_anims_24h6`, gestos/idle/conversa novos,
assinatura 4 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (peças do rosto recuadas mais um
passo contido). QA novo
`docs/ferramentas/qa_24h_animacao6.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao6` (novo) | 194 pass / 3 fail | **197 pass / 0 fail** |
| `qa_24h_animacao5` (onda 5) | 194/194 | 194/194 |
| `qa_24h_animacao4` (onda 4) | 190/190 | 190/190 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. As 3 falhas da primeira rodada
foram corrigidas no código, não no QA: postura da
`empolgacao` (tronco/cabeça mais marcados), pulso do Kaick
no episódio-assinatura 4 (braço sai da cintura e varre) e
peso do `despejar_balde` (raiz desce mais no contato).
Capturas em `~/workspace/cinzas-capturas-24h-animacao6/`:
6 PNG persistiram em disco e foram inspecionados (elenco
frente e perfil, close de `expr_admiracao`,
`expr_desapontamento`, `expr_empolgacao`,
`expr_constrangimento`; render por software é lento e a
rodada completa não coube no timeout — harness, não
substitui o teste no iPhone 13). Na captura, o elenco lê
com identidades distintas e nenhuma peça facial nova
flutua; o close ainda mostra o limite conhecido do rosto
(pupila/sobrancelha como bits no close, igual às ondas
anteriores — não é regressão desta onda) e o flap de
calça/espigões de pele no braço já existiam nas capturas
anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 4** (episódio disparado, episódios das
  ondas 3/4/5 silenciados, olhar travado): tronco máximo
  Josias 0,377 (mãos nos joelhos) vs Amaric −0,020 (alisa a
  barba, peito aberto); mão esquerda máxima Marquise
  1,64 m (ajeita o brinco) vs Vizinha 1,12 m; variação da
  raiz Kaick 0,032 m (bate a ponta do pé) vs Amaric
  0,011 m; variação lateral do pulso Kaick 0,317 m vs
  Amaric 0,161 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,732 m → descendo **1,243 m** (equilíbrio +
  mão esquerda na parede) e subindo **1,063 m**; cabeça
  descendo 0,575 rad vs 0,060 no plano (olhar no degrau).
- **Mãos**: lavar prato alterna os dedos (variação
  0,105 rad); girar antena testa dedo a dedo (0,269 rad);
  pinça da colher no café gira/aperta (indicador varia
  0,224 rad); despejar balde desce a raiz a −0,171 m com
  joelho a 0,73 rad (peso no corpo); varrer quintal varre
  o pulso 0,193 m na lateral.
- **Escuta**: mão atrás da orelha em episódio rola a
  cabeça até 0,225 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0076 m e escala z 0,17; lábio superior
  z −0,0096 m; pálpebra z 0,0090 m; costeleta x 0,057 m;
  cabelo comprido lateral da Marquise x máx. 0,085 m.

## Lista numerada — 153 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–43)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 43.

1. `subir_escada_cansado` (loop; tronco dobra, mão no corrimão)
2. `descer_escada_cansado` (loop; ponta alcança, olhar no degrau)
3. `parar_degrau_escuta` (segura; para no degrau e escuta)
4. `sentar_degrau_lateral` (de lado no degrau; liga `sentado`)
5. `levantar_degrau_lateral` (empurra de lado; limpa `sentado`)
6. `apoiar_parede_descanso` (segura; ombro na parede, descansa)
7. `deitar_sofa` (gira e deita de lado no sofá)
8. `levantar_sofa_deitado` (empurra com as duas mãos e senta)
9. `sentar_sofa_perna_cruzada` (loop sentado, perna cruzada)
10. `ajeitar_almofada` (sentado; bate e ajeita a almofada)
11. `puxar_lencol` (puxa e alisa o lençol da cama)
12. `rolar_cama` (loop; rola de lado na cama)
13. `pegar_panela` (alcança a panela com as duas mãos)
14. `tampar_panela` (tampa gira e assenta com o pulso)
15. `mexer_cafe_xicara` (loop sentado; colher gira na xícara)
16. `lavar_prato` (loop; palmas e dedos alternam no prato)
17. `secar_prato` (loop; pano gira no prato)
18. `abrir_forno` (agacha, puxa a porta e olha dentro)
19. `fechar_forno` (empurra a porta e confere o fecho)
20. `pegar_copo_armario` (alcança alto no armário)
21. `guardar_copo_armario` (encaixa o copo e confere)
22. `lavar_cabelo` (loop inclinado; mãos massageiam o cabelo)
23. `enxaguar_boca` (copo à boca, bochecha e cospe inclinado)
24. `aplicar_pomada` (loop sentado; pinça espalha a pomada)
25. `trocar_curativo` (sentado; tira, limpa e cola o curativo)
26. `medir_temperatura_outro` (segura; mão na testa do outro)
27. `acender_vela` (pinça acende e protege a chama)
28. `apagar_vela_sopro` (inclina e sopra a vela)
29. `trocar_pilha_radio` (pinça troca a pilha e confere)
30. `girar_antena_radio` (loop; gira a antena escutando)
31. `pendurar_chave` (pendura a chave no gancho)
32. `pegar_controle_tv` (sentado; alcança o controle ao lado)
33. `trocar_canal_tv` (loop sentado; polegar troca o canal)
34. `ajustar_quadro_parede` (duas mãos endireitam o quadro)
35. `varrer_quintal` (loop; vassoura varre com o tronco)
36. `juntar_folhas` (agacha e junta as folhas com as palmas)
37. `abrir_portao` (puxa o portão e recua abrindo caminho)
38. `fechar_portao` (empurra o portão e confere a trava)
39. `regar_horta` (loop; regador varre a horta)
40. `colher_fruta` (alcança alto, pinça gira e colhe)
41. `carregar_balde` (loop; balde pesado de um lado só)
42. `despejar_balde` (inclina o balde com o corpo todo)
43. `amarrar_sacola` (pinça amarra e aperta o nó)

### Expressões novas (44–51), postura (52–59) e peças (60–65)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

44. `admiracao` 45. `desapontamento` 46. `empolgacao`
47. `constrangimento` 48. `enjoo` 49. `pressa`
50. `dor_contida` 51. `vigilia`
52. Admiração: olhar sobe, mão vem ao peito, raiz sobe
53. Desapontamento: tronco/ombros caem, olhar desce
54. Empolgação: quica no calcanhar, braços abrem
55. Constrangimento: olhar desvia, mão segura o cotovelo
56. Enjoo: recua, mão cobre a boca, tronco dobra
57. Pressa: bate a ponta do pé, cabeça varre, mãos na cintura
58. Dor contida: tronco dobra tremendo, mão aperta o corpo
59. Vigília: cabeça varre o escuro, braços em guarda leve
60. Segmentos da sobrancelha (desapontamento/dor só interno;
    admiração/vigília levantam a inteira)
61. Pálpebra inferior (empolgação/admiração sobem,
    desapontamento/enjoo caem)
62. Pupila (vigília/admiração/empolgação dilatam)
63. Lábio superior (empolgação/enjoo sobem, pressa aperta)
64. Lábio inferior (aperta/treme/solta por emoção nova)
65. Rotação da boca (constrangimento/enjoo/empolgação/pressa)

### Gestos do diretor (66–73) e conversa (74–77)
66. `olha_cima` 67. `abaixa_cabeca` 68. `chega_mais`
69. `espera_um_pouco` 70. `mostra_isso` 71. `esconde_isso`
72. `segura_firme` 73. `solta_devagar`
74. Sorteio novo: mão no queixo duvidando
75. Sorteio novo: palmas juntas pedindo
76. Sorteio novo: polegar para trás ("ontem")
77. Sorteio novo: mãos afastam ("chega")

### Idle vivo novo (78–83) e assinatura 4 por personagem (84–90)
78. Sentado testa apoiada na mão, cotovelo no joelho
79. Bate a ponta do pé impaciente, mãos na cintura
80. Sentado gira o tornozelo devagar
81. Alongar a lateral do tronco, braço por cima da cabeça
82. Sentado caça o antebraço com as unhas
83. Ajeitar a barra da camisa/calça e conferir o bolso
84. Marley: episódio esfrega o antebraço e olha a porta
85. Amaric: episódio alisa a barba, peito aberto
86. Marquise: episódio ajeita o brinco e alisa a roupa
87. Josias: episódio mãos nos joelhos, tronco inclina
88. Kaick: episódio bate a ponta do pé e gira o pescoço
89. Vizinha: episódio segura o cotovelo, cabeça baixa
90. Contaminado: episódio espasmo de ombro, cabeça tomba

### Marcha por identidade 3 (91–94) e escada (95–98)
91. Contra-rotação ombros/bacia por personagem
92. Cabeça estabiliza contra a rotação (corrida)
93. Pé arrasta por personagem (Josias/contaminado)
94. Largura do passo por personagem (quadril abre/fecha)
95. Descendo: mão esquerda procura a parede
96. Descendo: joelho de apoio absorve assimétrico
97. Subindo: olhar varre o destino
98. Subindo: tronco rola no passo e braço livre apoia

### Micro-tempo ao pegar objetos e emoção corporal (99–108)
99. Escada/patamar: olhar lidera e pulso apoia no contato
100. Sofá/cama: tronco cede com o peso
101. Sofá/cama: olhar confere o apoio ao assentar
102. Cozinha: pulso gira no contato (panela/prato/forno)
103. Cuidado: cabeça aproxima e mão alivia no contato
104. Peça fina: olhar confere o resultado (vela/quadro)
105. Quintal: peso transfere para as pernas
106. Quintal: joelhos cedem no contato (balde/portão)
107. Quintal: raiz desce com a carga
108. Escada cansado: tronco respira no contato do degrau

### Conversa, escuta, risada e vida (109–114)
109. Ombro sobe no beat da fala (os dois, alternando)
110. Cabeça inclina na pergunta durante a conversa
111. Escuta com a mão atrás da orelha em episódio (0,225 rad)
112. Risada: mão na barriga nas rajadas fortes
113. Sentado estica uma perna de cada vez devagar
114. Explorando olha alto (prateleira/telhado) em episódio

### Mãos/dedos (115–126) e boca das animações (127–133)
115. Perfis de dedos das 43 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
116. Colher do café/controle: pinça gira e aperta (0,224 rad)
117. Lavar/secar prato e lavar cabelo: dedos alternam (0,105)
118. Antena do rádio: dedos testam a posição um a um (0,269)
119. Pinça fina fecha no contato (pilha, curativo, fruta)
120. Balde/portão/panela: dedos apertam no peso
121. Soprar a vela: mão relaxa e abre
122. Gesto do diretor novo com dedos (aponta, palma, segura)
123. Idle novo com dedos (testa, pé, tornozelo, barra)
124. Emoção nova na mão (fecha/tamborila/treme/relaxa)
125. Preensão base por grupo (apoio/palma/garra/pinça/suave)
126. Fechamento sequencial e soltura em ordem inversa
127. Soprar vela/enxaguar boca avança o lábio
128. Café/pilha/curativo/vela/chave apertam o lábio
129. Balde/portão/levantar apertam a mandíbula no esforço
130. Escuta no degrau entreabre a boca
131. Lavar cabelo/prato treme e abre o lábio com a água
132. Colher fruta/copo/quadro seguram com o lábio
133. Boca gira de leve nas emoções novas

### Transições e flags (134–136)
134. `sentar_degrau_lateral` liga `sentado` no fim
135. `levantar_degrau_lateral`/`levantar_sofa_deitado`
     desligam `sentado` no início
136. Animações novas já nascem sentadas
     (`sentar_sofa_perna_cruzada`, `mexer_cafe_xicara`,
     `aplicar_pomada`, `trocar_curativo`) e escada cansado
     desliga `sentado` (locomoção não senta)

### Rosto sem peças flutuando — `corpo_mint.gd` (137–150)
Recuo final contido (0,4–0,8 mm, escala z menor), sem peça
nova e sem enterrar a leitura do rosto:

137. Pálpebra recuada e achatada
138. Cílios recuados e achatados
139. Pálpebra inferior recuada e achatada
140. Fios da sobrancelha colados (z menor)
141. Fios da sobrancelha achatados (escala z 0,19 → 0,17)
142. Lábio superior colado e achatado
143. Lábio inferior colado e achatado
144. Linha da boca recuada e achatada
145. Costeleta junto à cabeça (x e escala z menores)
146. Cabelo comprido das costas mais perto do corpo
147. Cabelo comprido lateral ancorado (x 0,083 → 0,081)
148. Coque ancorado e achatado
149. Aro/ponte dos óculos recuados juntos (dz 0,0000)
150. Haste dos óculos mais curta e junto à cabeça

### Integração dos nomes novos (151–153)
151. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
152. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
153. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**153 itens** nesta onda. Acumulado honesto da operação:
~1.268 + 153 = **~1.421 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("subir_escada_cansado")` etc. —
  nomes completos nos itens 1–43. Loops
  (`subir_escada_cansado`, `descer_escada_cansado`,
  `sentar_sofa_perna_cruzada`, `rolar_cama`,
  `mexer_cafe_xicara`, `lavar_prato`, `secar_prato`,
  `lavar_cabelo`, `aplicar_pomada`, `girar_antena_radio`,
  `trocar_canal_tv`, `varrer_quintal`, `regar_horta`,
  `carregar_balde`); "segura" (`parar_degrau_escuta`,
  `apoiar_parede_descanso`, `medir_temperatura_outro`).
- Expressões: `definir_expressao("vigilia")` ou
  `gesto_pedido = "expr_vigilia"` (idem itens 44–51).
- Gestos do diretor: `gesto_pedido = "olha_cima"` etc.
  (itens 66–73).

## Limites honestos

- FK sem IK: mão não "gruda" no objeto; o prop precisa ser
  posicionado pelo gameplay/diretor na altura da mão. As
  animações novas só aparecem no jogo se forem chamadas pelo
  nome (`tocar_animacao`) — a integração no diretor/gameplay
  é de outra frente (esta não podia mexer em `gameplay.gd`).
- Dedos do asset Mint têm pivô imperfeito; a flexão é contida
  para não rasgar a malha. Mão continua sendo o ponto fraco
  visual.
- Rosto é aproximação sobre o Mint genérico; cabelo é calota
  com forma, não fios. Nenhuma peça facial solta foi
  reintroduzida.
- QA numérico e captura de harness não são o veredito: FPS,
  calor e qualidade percebida só o iPhone 13 do Pietro
  confirma. Nada aqui promete salto visual garantido.
