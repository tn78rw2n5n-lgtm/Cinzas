# Onda 5 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h5`, `_dedos_24h5`,
`_pecas_24h5`, `_anims_24h5`, gestos/idle/conversa novos,
assinatura 3 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (peças do rosto recuadas mais um
passo contido). QA novo
`docs/ferramentas/qa_24h_animacao5.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao5` (novo) | — | **194 pass / 0 fail** |
| `qa_24h_animacao4` (onda 4) | 190/190 | 190/190 |
| `qa_24h_animacao3` (onda 3) | 170/170 | 170/170 |
| `qa_24h_animacao2` (onda 2) | 124/124 | 124/124 |
| `qa_24h_animacao` (onda 1) | 70/70 | 70/70 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao5/`: 3 PNG
persistiram em disco e foram inspecionados (elenco frente e
perfil, close de `expr_desespero`; render por software é
lento e a rodada completa não coube no timeout — harness,
não substitui o teste no iPhone 13). Na captura, o
desespero lê pela cabeça baixa e sobrancelha oblíqua; o
close ainda mostra o limite conhecido do rosto
(pupila/sobrancelha como bits no close, igual às ondas
anteriores — não é regressão desta onda) e o flap de
calça/espigões de pele no braço já existiam nas capturas
anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 3** (episódio disparado, episódios das
  ondas 3/4 silenciados, olhar travado): tronco máximo
  Josias 0,278 (inclina girando o pulso) vs Amaric −0,020
  (mãos nas costas, peito aberto); mão esquerda máxima
  Marquise 1,64 m (toca a orelha) vs Vizinha 1,08 m;
  variação da raiz Kaick 0,041 m (quica no calcanhar) vs
  Amaric 0,011 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,731 m → descendo **1,143 m** (equilíbrio) e
  subindo **0,968 m** (mão procura o apoio); cabeça descendo
  0,519 rad vs 0,042 no plano (olhar no degrau).
- **Mãos**: limpar óculos alterna os dedos (variação
  0,214 rad); afinar violão testa a corda dedo a dedo
  (0,117 rad); pinça do zíper da mochila aperta/solta
  (indicador varia 0,287 rad); carregar cadeira desce a
  raiz a −0,252 m com joelho a 1,13 rad (peso no corpo);
  varrer lanterna varre o pulso 0,578 m na lateral.
- **Escuta**: inclinar a orelha em episódio rola a cabeça
  até 0,182 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0072 m e escala z 0,19; lábio superior
  z −0,0092 m; pálpebra z 0,0094 m; costeleta x 0,059 m;
  cabelo comprido lateral da Marquise x máx. 0,087 m.

## Lista numerada — 152 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–42)
Cada uma com antecipação/contato/assentamento; loops fecham
no primeiro quadro, "segura" mantém a pose final. QA:
registrada + desvio de movimento + dedos mexendo, nas 42.

1. `subir_escada_apoiado` (loop; mão no corrimão, joelho alto)
2. `descer_escada_apoiado` (loop; ponta alcança, mão apoia)
3. `parar_patamar` (segura; apoia, olha p/ trás e confere)
4. `virar_patamar` (gira o corpo no patamar com passo)
5. `sentar_escada` (mãos no degrau atrás; liga `sentado`)
6. `levantar_escada` (inclina, empurra; limpa `sentado`)
7. `acender_lanterna` (polegar no interruptor, levanta o feixe)
8. `apagar_lanterna` (baixa, desliga e guarda a postura)
9. `varrer_lanterna` (loop; feixe varre os dois lados)
10. `abrir_mochila` (agacha e abre o zíper com pinça)
11. `fechar_mochila` (fecha o zíper e confere)
12. `tirar_item_mochila` (revira, tira e levanta o item)
13. `guardar_item_mochila` (guarda, acomoda e fecha)
14. `abrir_lata` (pinça gira a tampa e confere)
15. `comer_lata` (loop sentado com boca "mastigar")
16. `beber_cantil` (loop; cabeça vai p/ trás no gole)
17. `encher_cantil` (loop agachado sob a torneira/fonte)
18. `ajustar_tenis` (sentado; aperta o cadarço com pinça)
19. `vestir_casaco` (braço a braço, ajeita a frente)
20. `tirar_casaco` (solta os ombros e recolhe no braço)
21. `enrolar_manga` (loop; enrola e alisa a manga)
22. `desenrolar_manga` (desce a manga e confere o punho)
23. `limpar_oculos` (loop; dedos alternam nas lentes)
24. `colocar_oculos` (duas mãos, haste atrás da orelha)
25. `tirar_oculos` (tira e segura à frente olhando)
26. `prender_cabelo` (mãos sobem por fora, prende atrás)
27. `soltar_cabelo` (solta e sacode as mechas)
28. `lavar_rosto` (loop inclinado; palmas varrem o rosto)
29. `podar_planta` (loop; pinça corta e confere a folha)
30. `trocar_lampada` (alcança alto, rosqueia e confere)
31. `pendurar_roupa` (loop; estica e prende no varal)
32. `recolher_roupa` (tira do varal e dobra no braço)
33. `passar_pano_chao` (loop ajoelhado; pano em vaivém)
34. `esfregar_chao` (loop ajoelhado; esfrega com peso)
35. `carregar_cadeira` (agacha, levanta com as pernas)
36. `arrastar_mesa` (segura, puxa com o corpo e assenta)
37. `abrir_guarda_roupa` (puxa a porta, recua e olha)
38. `fechar_guarda_roupa` (empurra e confere o fecho)
39. `procurar_gaveta` (loop inclinado; dedos reviram)
40. `guardar_livro_estante` (alcança alto e encaixa)
41. `afinar_violao` (loop sentado; cravelha e corda)
42. `guardar_violao` (pousa com cuidado e confere o apoio)

### Expressões novas (43–50), postura (51–58) e peças (59–64)
Tabela facial, intensidade de cena, taxa própria de ataque/
soltura, piscar ao trocar de emoção e corpo inteiro junto.

43. `desespero` 44. `coragem` 45. `carinho` 46. `irritacao`
47. `alerta` 48. `calor` 49. `fome` 50. `sede`
51. Desespero: tronco dobra, mãos sobem ao rosto, treme
52. Coragem: peito abre, queixo firme, raiz avança
53. Carinho: cabeça inclina, mão vem ao peito
54. Irritação: mão na cintura, tamborila, cabeça nega
55. Alerta: cabeça varre, braços em guarda leve
56. Calor: abana o rosto com a mão, ombros caem
57. Fome: tronco curva, mãos juntas na barriga
58. Sede: mão sobe à boca, olhar cai p/ o cantil
59. Segmentos da sobrancelha (desespero só interno;
    alerta levanta a sobrancelha inteira)
60. Pálpebra inferior (carinho/alerta sobem, calor cai)
61. Pupila (alerta/desespero dilatam, calor/coragem contraem)
62. Lábio superior (carinho sobe, coragem/irritação apertam)
63. Lábio inferior (aperta/treme/solta por emoção nova)
64. Rotação da boca (desespero/irritação/carinho/coragem)

### Gestos do diretor (65–72) e conversa (73–76)
65. `vem_devagar` 66. `para_ai` 67. `olha_chao`
68. `escuta_isso` 69. `pega_isso` 70. `guarda_isso`
71. `fica_perto` 72. `vai_na_frente`
73. Sorteio novo: palmas abertas medindo o tamanho
74. Sorteio novo: mão contando no ar
75. Sorteio novo: dedo p/ cima (ideia)
76. Sorteio novo: palmas virando ("mais ou menos")

### Idle vivo novo (77–82) e assinatura 3 por personagem (83–89)
77. Sentado balança os ombros no ritmo de uma música
78. Mão na nuca alongando as costas
79. Sentado cotovelos nos joelhos, olhar longe
80. Girar o pulso alongando com a outra mão apoiando
81. Sentado cruza os braços e inclina p/ trás
82. Sacudir as mãos soltas p/ soltar a tensão
83. Marley: episódio esfrega a nuca e olha longe
84. Amaric: episódio mãos atrás das costas, peito abre
85. Marquise: episódio ajeita a manga e toca a orelha
86. Josias: episódio inclina e gira o pulso devagar
87. Kaick: episódio quica no calcanhar e gira o ombro
88. Vizinha: episódio alisa a roupa, mão no quadril
89. Contaminado: episódio arranha o peito, cabeça cai

### Marcha por identidade 2 (90–93) e escada (94–97)
90. Bob vertical por personagem (Kaick quica, Josias não)
91. Joelho no balanço por personagem (Josias rígido)
92. Pé p/ fora por personagem na marcha
93. Roll da bacia/tronco por personagem na marcha
94. Subindo: mão direita procura parede/corrimão
95. Subindo: tronco lidera e olhar fica no degrau
96. Descendo: braços abrem p/ equilíbrio (0,73 → 1,14 m)
97. Descendo: olhar no degrau e joelhos absorvem

### Micro-tempo ao pegar objetos e emoção corporal (98–107)
98. Escada/patamar: olhar lidera e pulso apoia no contato
99. Lanterna: cabeça segue o feixe e pulso corrige
100. Mochila: tronco/joelhos cedem com o peso
101. Lata/cantil: cabeça encontra a mão no gole/garfada
102. Casaco/manga/óculos/cabelo: cabeça inclina p/ a ação
103. Lavar/pano/esfregar: tronco acompanha o vaivém
104. Cadeira/mesa/guarda-roupa/livro/lâmpada/roupa: peso
105. Podar/gaveta/afinar: cabeça aproxima, pulso gira
106. Ajustar tênis: peso transfere p/ o pé ajustado
107. Guardar violão: tronco cede e confere o apoio

### Conversa, escuta, risada e vida (108–113)
108. Pulso gira no beat da fala (os dois, alternando)
109. Pausa desvia o olhar e volta p/ o interlocutor
110. Escuta inclinando a orelha em episódio (0,182 rad)
111. Risada: cobre a boca nas rajadas fortes
112. Sentado troca a perna de apoio devagar
113. Explorando agacha um tico p/ olhar embaixo

### Mãos/dedos (114–125) e boca das animações (126–132)
114. Perfis de dedos das 42 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
115. Zíper da mochila: pinça desliza apertando (0,287 rad)
116. Lanterna: polegar procura e aperta o interruptor
117. Limpar óculos/lavar/pano: dedos alternam (0,214 rad)
118. Afinar violão: cravelha em pinça, corda dedo a dedo
119. Cabelo/casaco/roupa: dedos separam mecha/tecido
120. Cadeira/mesa/escada: dedos apertam no contato/peso
121. Pinça fina gira/aperta (lata, poda, lâmpada, tênis)
122. Procurar gaveta: dedos reviram um a um
123. Gesto do diretor novo com dedos (aponta, palma, pega)
124. Idle novo com dedos (ritmo, nuca, pulso, sacudir)
125. Emoção nova na mão (fecha/treme/tamborila/relaxa)
126. Comer lata mastiga lateral depois da garfada
127. Beber/encher cantil avança o lábio no gole
128. Lavar rosto treme e abre o lábio com a água
129. Lata/lâmpada/afinar/gaveta/poda apertam o lábio
130. Prender cabelo/colocar óculos seguram com o lábio
131. Cadeira/mesa apertam a mandíbula no esforço
132. Varrer lanterna/patamar entreabre a boca escutando

### Transições e flags (133–135)
133. `sentar_escada` liga `sentado` no fim
134. `levantar_escada` desliga `sentado` no início
135. Animações novas já nascem sentadas (`comer_lata`,
     `ajustar_tenis`, `afinar_violao`) e escada apoiada/
     patamar desligam `sentado` (locomoção não senta)

### Rosto sem peças flutuando — `corpo_mint.gd` (136–149)
Recuo final contido (0,4–0,8 mm, escala z menor), sem peça
nova e sem enterrar a leitura do rosto:

136. Pálpebra recuada e achatada
137. Cílios recuados e achatados
138. Pálpebra inferior recuada e achatada
139. Fios da sobrancelha colados (z menor)
140. Fios da sobrancelha achatados (escala z 0,21 → 0,19)
141. Lábio superior colado e achatado
142. Lábio inferior colado e achatado
143. Linha da boca recuada e achatada
144. Costeleta junto à cabeça (x, z e escala z menores)
145. Cabelo comprido das costas mais perto do corpo
146. Cabelo comprido lateral ancorado (x 0,085 → 0,083)
147. Coque ancorado e achatado
148. Aro/ponte dos óculos recuados juntos (dz 0,0000)
149. Haste dos óculos mais curta e junto à cabeça

### Integração dos nomes novos (150–152)
150. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
151. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
152. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**152 itens** nesta onda. Acumulado honesto da operação:
~1.007 + 152 = **~1.159 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("subir_escada_apoiado")` etc. —
  nomes completos nos itens 1–42. Loops
  (`subir_escada_apoiado`, `descer_escada_apoiado`,
  `varrer_lanterna`, `comer_lata`, `beber_cantil`,
  `encher_cantil`, `enrolar_manga`, `limpar_oculos`,
  `lavar_rosto`, `podar_planta`, `pendurar_roupa`,
  `passar_pano_chao`, `esfregar_chao`, `procurar_gaveta`,
  `afinar_violao`) rodam até `parar_animacao()`; "segura"
  (`parar_patamar`) mantém a pose final até parar ou tocar
  outra.
- Expressões: `definir_expressao("desespero", 0.85)` ou pelo
  canal que o diretor já usa, `gesto_pedido = "expr_desespero"`
  (idem `coragem`, `carinho`, `irritacao`, `alerta`, `calor`,
  `fome`, `sede`).
- Gestos: `gesto_pedido = "vem_devagar"` (idem `para_ai`,
  `olha_chao`, `escuta_isso`, `pega_isso`, `guarda_isso`,
  `fica_perto`, `vai_na_frente`).
- Idle 33–38, assinatura 3, marcha/escada por identidade,
  conversa/escuta/risada e emoção no corpo são automáticos
  (sem chamada nova): entram no idle/conversa/marcha que já
  existem. A escada pelo terreno usa o `inclinacao_terreno`
  que o player já alimenta.

## Limites honestos

- FK sem IK: mão não "gruda" no objeto; o prop precisa ser
  posicionado pelo gameplay/diretor na altura da mão. As
  animações/gestos/expressões novos só aparecem no jogo se
  forem chamados pelo nome — a integração no diretor/gameplay
  é de outra frente (esta só podia mexer em
  `personagem.gd`/`corpo_mint.gd`).
- Dedos do asset Mint têm pivô imperfeito; a flexão é contida
  para não rasgar a malha. Mão continua sendo o ponto fraco.
- Rosto é aproximação sobre o Mint genérico; cabelo é calota
  com forma, não fios. As peças foram recuadas mais um passo
  contido, mas quem confirma se lê "gente de verdade" é o
  print no iPhone.
- Assinatura 3 é episódio/postura, não troca o esqueleto: em
  close longo o repertório ainda repete, só repete menos.
- QA numérico e captura de harness não são o veredito: FPS,
  calor e qualidade percebida só o iPhone 13 do Pietro
  confirma. Nada aqui promete salto visual garantido.
