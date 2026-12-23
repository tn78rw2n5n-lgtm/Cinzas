# Onda 8 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h8`, `_dedos_24h8`,
`_pecas_24h8`, `_anims_24h8`, gestos/idle/conversa novos,
assinatura 6 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (peças do rosto recuadas mais um
passo contido). QA novo
`docs/ferramentas/qa_24h_animacao8.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao8` (novo) | 199 pass / 1 fail | **200 pass / 0 fail** |
| `qa_24h_animacao7` (onda 7) | 197/197 | 197/197 |
| `qa_24h_animacao6` (onda 6) | 197/197 | 197/197 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. A falha da primeira rodada
(variação lateral do pulso do Kaick no episódio-assinatura 6:
0,100 m, abaixo do Amaric de braços cruzados) foi corrigida no
código, não no QA: os braços do Kaick balançam junto ao bater
o pé (variação final 0,243 m vs 0,168 m do Amaric). Capturas em
`~/workspace/cinzas-capturas-24h-animacao8/`: 7 PNG persistiram
em disco e foram inspecionados (elenco frente e perfil, close de
`expr_nostalgia`, `expr_encanto`, `expr_apreensao`,
`expr_contemplacao`, `expr_arrependimento`; render por software
é lento e a rodada completa não coube — harness, não substitui
o teste no iPhone 13). Na captura, o elenco lê com identidades
distintas e nenhuma peça facial nova flutua; o close ainda
mostra o limite conhecido do rosto (pupila/sobrancelha como bits
no close, igual às ondas anteriores — não é regressão desta
onda) e o flap de calça/espigões de pele no braço já existiam
nas capturas anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 6** (episódio disparado, episódios das
  ondas 3–7 silenciados, olhar travado): tronco máximo Josias
  0,414 (mão no joelho) vs Amaric −0,020 (braços cruzados,
  queixo firme); mão direita máxima Marquise 1,345 m (mão no
  queixo) vs Vizinha 1,097 m (alisa a roupa baixa); variação
  da raiz Kaick 0,038 m (bate o pé) vs Amaric 0,011 m;
  variação lateral do pulso Kaick 0,243 m vs Amaric 0,168 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,745 m → descendo **1,140 m** (dois braços de
  equilíbrio) e subindo **1,090 m** (mão esquerda na parede
  somada às anteriores); cabeça descendo 0,712 rad vs 0,028
  no plano (olhar no degrau).
- **Mãos**: escrever diário alterna os dedos (variação
  0,077 rad); ler carta segura/vira na pinça (0,089 rad);
  pegar talher gira/aperta a pinça (0,371 rad); pegar cesto
  desce a raiz a −0,190 m com joelho a 1,05 rad (peso no
  corpo); sacudir tapete varre o pulso 0,396 m na lateral.
- **Escuta**: acenos curtos de cabeça baixa em episódio,
  cabeça rola até 0,179 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0083 m e escala z 0,13; lábio superior
  z −0,0103 m; pálpebra z 0,0083 m; costeleta x 0,053 m;
  cabelo comprido lateral da Marquise x máx. 0,081 m.

## Lista numerada — 154 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–44)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 44.

1. `abrir_armario_cozinha` (alcança alto e abre a porta)
2. `fechar_armario_cozinha` (fecha e confere o fecho)
3. `pegar_travessa_mesa` (pega a travessa com as duas mãos)
4. `por_travessa_mesa` (pousa a travessa na mesa)
5. `fatiar_bolo` (loop; faca no ritmo, outra mão segura)
6. `passar_prato_mesa` (estende o prato p/ o outro)
7. `encher_jarra_agua` (loop; jarra sob a torneira)
8. `por_jarra_mesa` (pousa a jarra com cuidado)
9. `abrir_gaveta_talheres` (puxa a gaveta inclinado)
10. `pegar_talher_gaveta` (pinça escolhe o talher)
11. `arrumar_mesa_jantar` (loop; ajeita pratos e copos)
12. `tirar_mesa_jantar` (loop; recolhe a louça)
13. `abrir_mala` (agacha, destrava e levanta a tampa)
14. `fechar_mala` (pressiona a tampa e trava)
15. `dobrar_cobertor` (loop; dobra e alisa com as palmas)
16. `guardar_roupa_gaveta` (loop; guarda a roupa dobrada)
17. `pegar_almofada_chao` (agacha e pega a almofada)
18. `ler_carta_sentado` (loop sentado; lê e vira a folha)
19. `escrever_diario` (loop sentado; escreve alternando)
20. `olhar_espelho` (segura; olha o reflexo inclinando)
21. `ajeitar_gola_espelho` (ajeita a gola no espelho)
22. `apontar_controle_tv` (aponta o controle e aperta)
23. `sentar_banqueta` (desce apoiando; liga `sentado`)
24. `levantar_banqueta` (empurra e levanta; limpa `sentado`)
25. `bater_palma_musica` (loop sentado; palma no ritmo)
26. `dancar_devagar` (loop; dança devagar na sala)
27. `girar_par_danca` (loop; gira com o par)
28. `abrir_torneira_quintal` (inclina e gira a torneira)
29. `fechar_torneira_quintal` (fecha e sacode a mão)
30. `encher_regador` (loop inclinado; regador enchendo)
31. `carregar_regador` (loop; carrega o regador cheio)
32. `varrer_varanda` (loop; vassoura varre a varanda)
33. `sacudir_tapete` (sacode o tapete com as duas mãos)
34. `pendurar_toalha_varal` (alcança alto e prende a toalha)
35. `recolher_toalha_varal` (recolhe a toalha do varal)
36. `por_racao_cachorro` (agacha e põe a ração)
37. `acariciar_cachorro` (loop inclinado; carinho alternado)
38. `assobiar_papagaio` (segura; assobia p/ o papagaio)
39. `subir_escada_bandeja` (loop; bandeja nas duas mãos)
40. `descer_escada_bandeja` (loop; olhar no degrau)
41. `carregar_cesto_roupa` (loop; cesto nas duas mãos)
42. `pousar_cesto_roupa` (desce o cesto com joelho)
43. `pegar_cesto_roupa` (agacha e levanta o cesto)
44. `empurrar_porta_pesada` (ombro e mãos empurram a porta)

### Expressões novas (45–52), postura (53–60) e peças (61–66)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

45. `nostalgia` 46. `encanto` 47. `apreensao`
48. `contemplacao` 49. `arrependimento`
50. `incredulidade` 51. `satisfacao` 52. `acolhimento`
53. Nostalgia: tronco cede, olhar longe, mão no peito
54. Encanto: peito abre, braços abrem macios, raiz sobe
55. Apreensão: tronco inclina, cabeça varre, mãos se seguram
56. Contemplação: ombros soltam, olhar alto macio
57. Arrependimento: tronco e cabeça caem, raiz desce
58. Incredulidade: queixo sobe, cabeça inclina de lado
59. Satisfação: tronco solta, mão na barriga
60. Acolhimento: braços abrem p/ receber, avança um tico
61. Segmentos da sobrancelha (arrependimento/apreensão/
    nostalgia só interno; encanto/acolhimento inteira;
    incredulidade só externa)
62. Pálpebra inferior (encanto/acolhimento sobem,
    arrependimento/nostalgia caem)
63. Pupila (encanto/apreensão/incredulidade dilatam)
64. Lábio superior (encanto/acolhimento sobem, apreensão aperta)
65. Lábio inferior (aperta/solta/treme por emoção nova)
66. Rotação da boca (incredulidade/nostalgia/encanto/apreensão)

### Gestos do diretor (67–74) e conversa (75–78)
67. `chama_jantar` 68. `senta_mesa` 69. `passa_isso`
70. `olha_foto` 71. `escuta_radio` 72. `fecha_porta_gesto`
73. `vem_varanda` 74. `cuida_papagaio`
75. Sorteio novo: mão no coração contando
76. Sorteio novo: palmas afastam medindo a casa
77. Sorteio novo: dedo aponta p/ baixo ("aqui")
78. Sorteio novo: mãos seguram uma à outra

### Idle vivo novo (79–84) e assinatura 6 por personagem (85–91)
79. Sentado braços cruzados sobre a mesa
80. Em pé ombro apoiado, peso numa perna
81. Sentado estica as pernas e recosta
82. Em pé mãos nos bolsos, balança nos calcanhares
83. Sentado confere o pulso e tamborila a mesa
84. Em pé entrelaça os dedos e alonga os braços
85. Marley: episódio esfrega a nuca, olhar no chão
86. Amaric: episódio braços cruzados, queixo firme
87. Marquise: episódio mão no queixo, segura o cotovelo
88. Josias: episódio mão no joelho, tronco inclina
89. Kaick: episódio mãos nos bolsos, bate o pé
90. Vizinha: episódio alisa a roupa baixa
91. Contaminado: episódio arrasta o braço, cabeça tomba

### Marcha por identidade 5 (92–95) e escada (96–99)
92. Pulso gira no passo por personagem
93. Cotovelo abre no apoio por personagem
94. Tronco gira contra o passo por personagem
95. Cabeça assente e compensa o giro por personagem
96. Subindo: mão esquerda procura a parede
97. Subindo: pulso apoia e tronco acompanha
98. Descendo: dois braços abrem p/ equilíbrio
99. Descendo: tronco gira e olhar varre o degrau

### Micro-tempo ao pegar objetos e emoção corporal (100–109)
100. Cozinha: olhar lidera a mão
101. Cozinha: pulso fino e olhar confere no fim
102. Ritmo (bolo/mesa/cobertor/varanda): pulso trabalha
103. Ritmo: cabeça acompanha a mão
104. Peso baixo (mala/cesto/ração): joelhos cedem
105. Peso baixo: raiz desce no contato
106. Papel/espelho/controle: olhar confere o resultado
107. Banqueta/dança: tronco cede e assenta
108. Carga/varal/cachorro: peso transfere p/ as pernas
109. Carga/varal/cachorro: raiz desce com a carga

### Conversa, escuta, risada e vida (110–115)
110. Ombros assentam no beat da fala
111. Cabeça acompanha o beat da conversa
112. Escuta com acenos curtos de cabeça baixa (0,179 rad)
113. Risada: tronco dobra p/ frente nas rajadas
114. Sentado balança a perna na ponta do pé
115. Explorando olha alto (teto/farol) em episódio

### Mãos/dedos (116–127) e boca das animações (128–134)
116. Perfis de dedos das 44 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
117. Escrever diário: direita alterna os dedos (0,077)
118. Carta/talher/varal: pinça vira e solta (0,089)
119. Bolo/mesa/varanda: garra pulsa no ritmo
120. Armário/gaveta/gola/controle/torneira: pinça gira (0,371)
121. Travessa/tapete/bandeja/cesto/porta: dedos apertam no peso
122. Cobertor/roupa/cachorro/palma: palmas alternam os dedos
123. Espelho/dança/prato: mão relaxa e abre com cuidado
124. Gesto do diretor novo com dedos (chama, pinça, palma)
125. Idle novo com dedos (cruzado, bolso, tamborila, alonga)
126. Emoção nova na mão (fecha/tamborila/abre/relaxa)
127. Preensão base por grupo (garra/pinça/suave/palma/ritmo) e
     fechamento sequencial com soltura em ordem inversa
128. Bolo/prato avança o lábio
129. Diário/carta/talher/gola/controle apertam o lábio
130. Tapete/bandeja/cesto/porta apertam a mandíbula
131. Espelho/dança/cachorro entreabrem a boca macia
132. Mesa/cobertor/varanda/palma tremem o lábio no ritmo
133. Varal/armário seguram com o lábio
134. Assobiar papagaio projeta o lábio; boca gira nas emoções

### Transições e flags (135–137)
135. `sentar_banqueta` liga `sentado` no fim
136. `levantar_banqueta` desliga `sentado` no início
137. Animações novas já nascem sentadas
     (`ler_carta_sentado`, `escrever_diario`,
     `bater_palma_musica`) e escada de bandeja/cesto/
     regador/dança desligam `sentado` (locomoção não senta)

### Rosto sem peças flutuando — `corpo_mint.gd` (138–151)
Recuo final contido (0,4–0,8 mm, escala z menor), sem peça
nova e sem enterrar a leitura do rosto:

138. Pálpebra recuada e achatada
139. Cílios recuados e achatados
140. Pálpebra inferior recuada e achatada
141. Fios da sobrancelha colados (z menor)
142. Fios da sobrancelha achatados (escala z 0,15 → 0,13)
143. Lábio superior colado e achatado
144. Lábio inferior colado e achatado
145. Linha da boca recuada e achatada
146. Costeleta junto à cabeça (x e escala z menores)
147. Cabelo comprido das costas mais perto do corpo
148. Cabelo comprido lateral ancorado (x 0,079 → 0,077)
149. Coque ancorado e achatado
150. Aro/ponte dos óculos recuados juntos (dz 0,0000)
151. Haste dos óculos mais curta e junto à cabeça

### Integração dos nomes novos (152–154)
152. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
153. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
154. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**154 itens** nesta onda. Acumulado honesto da operação:
~1.780 + 154 = **~1.934 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("escrever_diario")` etc. —
  nomes completos nos itens 1–44. Loops
  (`fatiar_bolo`, `encher_jarra_agua`, `arrumar_mesa_jantar`,
  `tirar_mesa_jantar`, `dobrar_cobertor`,
  `guardar_roupa_gaveta`, `ler_carta_sentado`,
  `escrever_diario`, `bater_palma_musica`, `dancar_devagar`,
  `girar_par_danca`, `encher_regador`, `carregar_regador`,
  `varrer_varanda`, `acariciar_cachorro`,
  `subir_escada_bandeja`, `descer_escada_bandeja`,
  `carregar_cesto_roupa`); "segura" (`olhar_espelho`,
  `assobiar_papagaio`).
- Expressões: `definir_expressao("nostalgia")` ou
  `gesto_pedido = "expr_nostalgia"` (idem itens 45–52).
- Gestos do diretor: `gesto_pedido = "chama_jantar"` etc.
  (itens 67–74).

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
