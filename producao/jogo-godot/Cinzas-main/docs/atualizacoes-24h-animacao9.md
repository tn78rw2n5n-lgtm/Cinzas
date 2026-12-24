# Onda 9 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h9`, `_dedos_24h9`,
`_pecas_24h9`, `_anims_24h9`, gestos/idle/conversa novos,
assinatura 7 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (olho/peças do rosto ancorados mais
um passo contido, gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao9.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao9` (novo) | 201 pass / 1 fail | **202 pass / 0 fail** |
| `qa_24h_animacao8` (onda 8) | 200/200 | 200/200 |
| `qa_24h_animacao7` (onda 7) | 197/197 | 197/197 |
| `qa_24h_animacao6` (onda 6) | 197/197 | 197/197 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. As falhas das primeiras rodadas
foram corrigidas no código, não no QA: a tabela de durações do
idle não tinha os gestos 57–62 (índice fora do array ao sortear
o gesto 62) e a postura de `pertencimento` era fraca demais
(dtronco 0,004 → 0,176 após reforçar tronco/cabeça).
Capturas em
`~/workspace/cinzas-capturas-24h-animacao9/`: 20 PNG persistiram
em disco e foram inspecionados (elenco frente e perfil, close das
8 expressões novas, `anotar_lista_compras`, `comer_sopa_sentado`,
`pegar_caixa_papelao`, `cheirar_flor` e `brindar_copo` em dois
tempos; render por software é lento e a rodada completa estourou
o timeout de 900 s antes das últimas animações — harness, não
substitui o teste no iPhone 13). Na captura, o elenco lê com
identidades distintas e nenhuma peça facial nova flutua; o close
ainda mostra o limite conhecido do rosto (pupila/sobrancelha como
bits no close, igual às ondas anteriores — não é regressão desta
onda) e o flap de calça/espigões de pele no braço já existiam
nas capturas anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 7** (episódio disparado, episódios das
  ondas 3–8 silenciados, olhar travado): tronco máximo Josias
  0,491 (duas mãos nos joelhos) vs Amaric −0,020 (mãos no
  quadril, peito aberto); mão direita máxima Marquise 1,585 m
  (ajeita o cabelo) vs Vizinha 1,110 m (mãos juntas baixas);
  variação da raiz Kaick 0,038 m (quica nos pés) vs Amaric
  0,011 m; variação lateral do pulso Kaick 0,195 m vs Amaric
  0,127 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,766 m → descendo **1,140 m** (equilíbrio +
  joelhos cedem) e subindo **1,042 m** (duas mãos procuram
  apoio); cabeça descendo 0,769 rad vs 0,079 no plano
  (olhar no degrau).
- **Mãos**: anotar lista alterna os dedos (variação
  0,077 rad); conferir lista segura/vira na pinça (0,086 rad);
  abrir garrafa gira/aperta a pinça (0,204 rad); pegar caixa
  desce a raiz a −0,210 m com joelho a 1,28 rad (peso no
  corpo); passar tigela avança o pulso 0,443 m p/ frente.
- **Escuta**: mão na bochecha em episódio, cabeça rola até
  0,155 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0087 m e escala z 0,11; lábio superior
  z −0,0107 m; pálpebra z 0,0079 m; pupila z 0,0061 m e
  escala z 0,36; lente escala z 0,08; costeleta x 0,052 m;
  cabelo comprido lateral da Marquise x máx. 0,080 m.

## Lista numerada — 154 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–44)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 44.

1. `tirar_assadeira_forno` (inclina e tira a assadeira)
2. `por_assadeira_forno` (põe a assadeira no forno)
3. `mexer_arroz_panela` (loop; colher mexe a panela)
4. `provar_arroz_colher` (prova e confere o tempero)
5. `escorrer_macarrao` (vira a panela no escorredor)
6. `temperar_salada` (loop; mãos misturam a salada)
7. `lavar_fruta_torneira` (loop; esfrega a fruta na água)
8. `cortar_cebola` (loop; faca no ritmo, outra mão segura)
9. `descascar_alho` (loop; pinça descasca o dente)
10. `amassar_alho` (pressiona e amassa o alho)
11. `abrir_pote_tempero` (pinça gira a tampa)
12. `fechar_pote_tempero` (fecha e confere o pote)
13. `pegar_prato_armario` (alcança alto e pega o prato)
14. `guardar_prato_armario` (guarda o prato no alto)
15. `servir_sopa_tigela` (loop; concha serve a tigela)
16. `soprar_sopa_quente` (segura; sopra a sopa quente)
17. `comer_sopa_sentado` (loop sentado; colher à boca)
18. `passar_tigela_mesa` (estende a tigela p/ o outro)
19. `abrir_garrafa_suco` (pinça gira a tampa)
20. `servir_suco_copo` (serve o suco no copo)
21. `brindar_copo` (levanta o copo p/ brindar)
22. `sentar_cadeira_cozinha` (desce apoiando; liga `sentado`)
23. `levantar_cadeira_cozinha` (empurra e levanta; limpa `sentado`)
24. `empurrar_cadeira_mesa` (empurra a cadeira p/ mesa)
25. `puxar_cadeira_mesa` (puxa a cadeira p/ sentar)
26. `abrir_caixa_papelao` (agacha e abre as abas)
27. `fechar_caixa_papelao` (fecha as abas com as palmas)
28. `carregar_caixa_papelao` (loop; caixa nas duas mãos)
29. `pousar_caixa_papelao` (desce a caixa com joelho)
30. `pegar_caixa_papelao` (agacha e levanta a caixa)
31. `subir_escada_caixa` (loop; caixa nas duas mãos)
32. `descer_escada_caixa` (loop; olhar no degrau)
33. `pendurar_casaco_cabide` (alcança alto e pendura)
34. `tirar_casaco_cabide` (tira o casaco do cabide)
35. `dobrar_camisa_mesa` (loop; dobra e alisa a camisa)
36. `passar_ferro_roupa` (loop; ferro vai e volta)
37. `borrifar_agua_planta` (loop; borrifa a planta)
38. `trocar_agua_vaso` (inclina e troca a água)
39. `arranjar_flores_vaso` (loop; ajeita as flores)
40. `cheirar_flor` (segura; cheira a flor inclinando)
41. `ler_receita_sentado` (loop sentado; lê a receita)
42. `anotar_lista_compras` (loop sentado; anota alternando)
43. `conferir_lista_compras` (segura; confere a lista)
44. `guardar_lista_bolso` (dobra e guarda no bolso)

### Expressões novas (45–52), postura (53–60) e peças (61–66)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

45. `entusiasmo` 46. `hesitacao` 47. `protecao`
48. `despedida` 49. `reencontro` 50. `apetite`
51. `descanso` 52. `pertencimento`
53. Entusiasmo: peito abre, braços abrem, raiz sobe
54. Hesitação: tronco cede de lado, mão no queixo
55. Proteção: tronco avança, braços fazem cerca
56. Despedida: tronco cede, mão acena contida
57. Reencontro: braços abrem p/ abraçar, avança
58. Apetite: tronco inclina p/ prato, mãos sobem
59. Descanso: ombros soltam p/ trás, raiz desce
60. Pertencimento: braços acolhem, mãos se seguram
61. Segmentos da sobrancelha (hesitação/despedida/proteção
    só interno; entusiasmo/reencontro inteira; apetite externa)
62. Pálpebra inferior (entusiasmo/reencontro sobem,
    despedida/descanso caem)
63. Pupila (entusiasmo/reencontro/apetite dilatam)
64. Lábio superior (entusiasmo/reencontro sobem, hesitação aperta)
65. Lábio inferior (aperta/solta/treme por emoção nova)
66. Rotação da boca (hesitação/despedida/entusiasmo/proteção)

### Gestos do diretor (67–74) e conversa (75–78)
67. `vem_cozinha` 68. `prova_isso` 69. `serve_sopa`
70. `brinda_comigo` 71. `senta_cozinha` 72. `guarda_caixa`
73. `vem_quintal` 74. `olha_receita`
75. Sorteio novo: palmas p/ cima oferecendo a casa
76. Sorteio novo: dedo conta a receita no ar
77. Sorteio novo: mãos desenham a caixa
78. Sorteio novo: palma no peito agradecendo

### Idle vivo novo (79–84) e assinatura 7 por personagem (85–91)
79. Sentado cotovelo na mesa, mão na testa
80. Em pé mãos no quadril, alonga as costas
81. Sentado braços cruzados, recosta balançando
82. Em pé confere o bolso e a chave
83. Sentado queixo nas duas mãos, olhar longe
84. Em pé gira os ombros e solta os braços
85. Marley: episódio mão atrás da cabeça, olhar de lado
86. Amaric: episódio mãos no quadril, peito aberto
87. Marquise: episódio ajeita o cabelo com as duas mãos
88. Josias: episódio duas mãos nos joelhos, tronco inclina
89. Kaick: episódio quica nos pés e gira os pulsos
90. Vizinha: episódio mãos juntas baixas segurando a bolsa
91. Contaminado: episódio cabeça gira, braço pendura

### Marcha por identidade 6 (92–95) e escada (96–99)
92. Tornozelo gira no apoio por personagem
93. Bacia rola no passo por personagem
94. Ombro sobe alternado por personagem
95. Joelho cede no balanço por personagem
96. Subindo: mão direita também procura apoio
97. Subindo: pulso apoia e cabeça varre o degrau
98. Descendo: joelhos cedem e tronco recua
99. Descendo: pulsos abrem e olhar varre o degrau

### Micro-tempo ao pegar objetos e emoção corporal (100–109)
100. Forno/armário/cabide: olhar lidera a mão
101. Forno/armário/cabide: pulso fino e olhar confere no fim
102. Ritmo (arroz/salada/cebola/camisa/ferro): pulso trabalha
103. Ritmo: cabeça acompanha a mão
104. Peso baixo (macarrão/caixa/vaso): joelhos cedem
105. Peso baixo: raiz desce no contato
106. Papel/flor/sopa: olhar confere o resultado
107. Cadeira/brinde/tigela: tronco cede e assenta
108. Carga/cadeira/planta: peso transfere p/ as pernas
109. Carga/cadeira/planta: raiz desce com a carga

### Conversa, escuta, risada e vida (110–115)
110. Tronco assente no beat da fala
111. Cabeça acompanha o beat da conversa
112. Escuta com a mão na bochecha em episódio
113. Risada: mão na barriga nas rajadas
114. Sentado cruza o tornozelo e balança devagar
115. Explorando olha baixo (chão/pé) em episódio

### Mãos/dedos (116–127) e boca das animações (128–134)
116. Perfis de dedos das 44 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
117. Anotar lista: direita alterna os dedos
118. Lista/alho/tempero/flores: pinça vira e solta
119. Arroz/cebola/ferro/salada: garra pulsa no ritmo
120. Garrafa/borrifador/bolso/sopa: pinça gira
121. Assadeira/caixa/cadeira: dedos apertam no peso
122. Camisa/salada/fruta/caixa: palmas alternam os dedos
123. Flor/brinde/tigela/soprar: mão relaxa e abre com cuidado
124. Gesto do diretor novo com dedos (chama, pinça, palma)
125. Idle novo com dedos (testa, quadril, chave, ombros)
126. Emoção nova na mão (fecha/tamborila/abre/relaxa)
127. Preensão base por grupo (garra/pinça/suave/palma/ritmo) e
     fechamento sequencial com soltura em ordem inversa
128. Provar/sopa/tigela avança o lábio
129. Soprar sopa projeta o lábio
130. Lista/receita/alho/flores apertam o lábio
131. Assadeira/caixa/escada/cadeira apertam a mandíbula
132. Flor/brinde/fruta entreabrem a boca macia
133. Arroz/salada/cebola/camisa/ferro tremem o lábio no ritmo
134. Prato/casaco seguram com o lábio; boca gira nas emoções

### Transições e flags (135–137)
135. `sentar_cadeira_cozinha` liga `sentado` no fim
136. `levantar_cadeira_cozinha` desliga `sentado` no início
137. Animações novas já nascem sentadas
     (`comer_sopa_sentado`, `ler_receita_sentado`,
     `anotar_lista_compras`) e escada/caixa desligam
     `sentado` (locomoção não senta)

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (138–151)
Ancoragem fina contida, sem peça nova e sem enterrar a
leitura do rosto:

138. Globo ocular recuado e achatado
139. Íris recuada e achatada
140. Pupila recuada e achatada
141. Brilho do olho recuado e menor
142. Pálpebra/cílios/pálpebra inferior recuados e achatados
143. Fios da sobrancelha colados e achatados (escala z 0,11)
144. Lábio superior/inferior colados e achatados
145. Linha da boca recuada e achatada
146. Costeleta junto à cabeça (x e escala menores)
147. Cabelo comprido das costas mais perto do corpo
148. Cabelo comprido lateral ancorado
149. Coque ancorado e achatado
150. Lente dos óculos achatada; haste mais curta e junto
151. Gola da camisa, colar do Marley e unha junto ao corpo

### Integração dos nomes novos (152–154)
152. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
153. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
154. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**154 itens** nesta onda. Acumulado honesto da operação:
~2.034 + 154 = **~2.188 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("anotar_lista_compras")` etc. —
  nomes completos nos itens 1–44. Loops
  (`mexer_arroz_panela`, `temperar_salada`,
  `lavar_fruta_torneira`, `cortar_cebola`, `descascar_alho`,
  `servir_sopa_tigela`, `comer_sopa_sentado`,
  `carregar_caixa_papelao`, `subir_escada_caixa`,
  `descer_escada_caixa`, `dobrar_camisa_mesa`,
  `passar_ferro_roupa`, `borrifar_agua_planta`,
  `arranjar_flores_vaso`, `ler_receita_sentado`,
  `anotar_lista_compras`); "segura" (`soprar_sopa_quente`,
  `cheirar_flor`, `conferir_lista_compras`).
- Expressões: `definir_expressao("entusiasmo")` ou
  `gesto_pedido = "expr_entusiasmo"` (idem itens 45–52).
- Gestos do diretor: `gesto_pedido = "vem_cozinha"` etc.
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
