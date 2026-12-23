# Onda 11 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h11`, `_dedos_24h11`,
`_pecas_24h11`, `_anims_24h11`, gestos/idle/conversa novos,
assinatura 9 e marcha/escada por identidade; cauda do sorteio
de conversa rebalanceada) e `scripts/corpo_mint.gd`
(olho/peças do rosto ancorados mais um passo contido,
gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao11.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao11` (novo) | **202 pass / 0 fail** |
| `qa_24h_animacao10` (onda 10) | 202/202 |
| `qa_24h_animacao9` (onda 9) | 202/202 |
| `qa_24h_animacao8` (onda 8) | 200/200 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 64/64 |
| `qa_24h_cutscenes` | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao11/`: 24 PNG
(elenco frente e perfil, close das 8 expressões novas,
`procurar_lanterna_gaveta`, `sentar_peitoril_janela`,
`pegar_tenis_prateleira`, `olhar_rua_janela`,
`acenar_janela_rua`, `pentear_cabelo_espelho` e
`pendurar_mochila_cabide_quarto` em dois tempos; harness, não
substitui o teste no iPhone 13). Na captura, o elenco lê com
identidades distintas e nenhuma peça facial nova flutua; o
close ainda mostra o limite conhecido do rosto
(pupila/sobrancelha como bits no close, igual às ondas
anteriores — não é regressão desta onda) e o flap de
calça/espigões de pele no braço levantado já existiam nas
capturas anteriores (ex.: `apontar_estrela_ceu` da onda 10).

Métricas medidas no QA novo:

- **Assinatura idle 9** (episódio disparado, episódios das
  ondas 3–10 silenciados, olhar travado): tronco máximo Josias
  0,468 (mão nas costas) vs Amaric 0,019 (confere a tranca);
  mão direita máxima Vizinha 1,235 m (xícara no peito) vs
  Marquise 1,138 m (dobra roupa no colo); variação da raiz
  Kaick 0,040 m (gira a chave e quica) vs Amaric 0,011 m;
  variação lateral do pulso Kaick 0,311 m vs Amaric 0,238 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,794 m → descendo **0,837 m** e subindo
  **0,943 m** (equilíbrio/apoio na parede); cabeça descendo
  0,941 rad vs 0,057 no plano (olhar no degrau).
- **Mãos**: procurar lanterna alterna os dedos (variação
  0,098 rad); abrir tranca segura/gira na pinça (0,614 rad);
  pôr pasta gira/aperta a pinça (0,204 rad); pegar tênis
  desce a raiz a −0,372 m com joelho a 1,36 rad (peso no
  corpo); acenar na janela varia o pulso 0,416 m.
- **Escuta**: mão na nuca em episódio, cabeça rola até
  0,347 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0093 m e escala z 0,09; lábio superior
  z −0,0113 m; pálpebra z 0,0073 m; pupila z 0,0054 m e
  escala z 0,32; lente escala z 0,06; costeleta x 0,051 m;
  cabelo comprido lateral da Marquise x máx. 0,079 m.

## Lista numerada — 155 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–44)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 44.

1. `acender_luz_corredor` (alcança e acende a luz)
2. `apagar_luz_corredor` (apaga a luz do corredor)
3. `abrir_porta_quarto_devagar` (empurra a porta devagar)
4. `fechar_porta_quarto_devagar` (fecha a porta sem bater)
5. `pendurar_mochila_cabide_quarto` (alcança alto e pendura)
6. `tirar_mochila_cabide_quarto` (tira a mochila do cabide)
7. `por_tenis_prateleira` (agacha e põe o tênis)
8. `pegar_tenis_prateleira` (agacha e pega o tênis)
9. `dobrar_pijama_cama` (loop; dobra o pijama na cama)
10. `estender_lencol_cama` (loop; estende/alisa o lençol)
11. `sacudir_travesseiro_cama` (sacode o travesseiro)
12. `por_cobertor_cama` (põe o cobertor na cama)
13. `sentar_peitoril_janela` (desce apoiando; liga `sentado`)
14. `levantar_peitoril_janela` (empurra e levanta; limpa `sentado`)
15. `olhar_rua_janela` (segura sentado; olha a rua)
16. `acenar_janela_rua` (acena da janela, cabeça acompanha)
17. `abrir_tranca_janela` (pinça abre a tranca)
18. `fechar_tranca_janela` (fecha e confere a tranca)
19. `ligar_ventilador_teto` (alcança alto e liga)
20. `desligar_ventilador_teto` (desliga o ventilador)
21. `ajustar_ventilador_mesa` (loop; gira/ajusta o ventilador)
22. `carregar_celular_tomada` (agacha e encaixa o cabo)
23. `tirar_celular_tomada` (tira o celular da tomada)
24. `por_despertador_criado_mudo` (põe o despertador)
25. `desligar_despertador_criado_mudo` (aperta e desliga)
26. `conferir_hora_relogio` (segura; confere a hora)
27. `guardar_oculos_criado_mudo` (guarda os óculos)
28. `pegar_oculos_criado_mudo` (pega os óculos)
29. `beber_agua_criado_mudo` (copo à boca, cabeça inclina)
30. `por_copo_criado_mudo` (põe o copo de volta)
31. `abrir_gaveta_criado_mudo` (puxa a gaveta recuando)
32. `fechar_gaveta_criado_mudo` (empurra a gaveta)
33. `procurar_lanterna_gaveta` (loop; dedos procuram na gaveta)
34. `acender_luz_banheiro` (acende a luz do banheiro)
35. `apagar_luz_banheiro` (apaga a luz do banheiro)
36. `abrir_torneira_pia_banheiro` (pinça gira a torneira)
37. `fechar_torneira_pia_banheiro` (fecha e confere)
38. `molhar_rosto_pia` (loop; palmas molham o rosto)
39. `secar_rosto_toalha_banheiro` (duas mãos secam o rosto)
40. `pendurar_toalha_banheiro` (alcança e pendura a toalha)
41. `por_pasta_escova_dentes` (pinça põe a pasta)
42. `enxaguar_escova_dentes` (loop; enxágua a escova)
43. `pentear_cabelo_espelho` (loop; penteia olhando o espelho)
44. `ajeitar_camisa_espelho` (alisa a camisa no espelho)

### Expressões novas (45–52), postura (53–60) e peças (61–66)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

45. `abrigo` 46. `sobressalto` 47. `sonolencia`
48. `intimidade` 49. `pudor` 50. `desvelo`
51. `quietude` 52. `aguardo`
53. Abrigo: tronco acolhe, mãos se seguram, raiz desce
54. Sobressalto: tronco recua, braços abrem, raiz sobe
55. Sonolência: tronco cede, cabeça cai, ombros soltam
56. Intimidade: tronco avança de lado, mão estende
57. Pudor: olhar cai de lado, mãos se seguram baixas
58. Desvelo: tronco avança cuidando, mãos abertas
59. Quietude: ombros soltam p/ trás, raiz desce
60. Aguardo: tronco gira p/ porta, cabeça vigia
61. Segmentos da sobrancelha (desvelo/aguardo só interno;
    sobressalto/intimidade inteira; abrigo/pudor interno macio)
62. Pálpebra inferior (intimidade/abrigo sobem,
    sonolência/quietude caem)
63. Pupila (sobressalto/intimidade/abrigo dilatam)
64. Lábio superior (intimidade/abrigo sobem, pudor aperta)
65. Lábio inferior (aperta/solta/treme por emoção nova)
66. Rotação da boca (intimidade/pudor/abrigo/aguardo)

### Gestos do diretor (67–74) e conversa (75–79)
67. `vem_quarto` 68. `olha_rua` 69. `traz_lanterna`
70. `poe_celular_carregar` 71. `senta_peitoril`
72. `fecha_janela_gesto` 73. `acende_luz_gesto`
74. `vem_banheiro`
75. Sorteio novo: mão no peito contando segredo
76. Sorteio novo: palmas desenham a casa
77. Sorteio novo: dedo aponta a porta
78. Sorteio novo: mãos seguram a xícara
79. Cauda do sorteio rebalanceada: repertórios das ondas
    6–10 eram ~0,2% cada e nunca apareciam; agora ~1,5% cada

### Idle vivo novo (80–85) e assinatura 9 por personagem (86–92)
80. Sentado mão no peitoril, olha a rua
81. Em pé confere a tranca e escuta o corredor
82. Sentado cabeça na mão, olhos pesados
83. Em pé alisa o lençol e confere o quarto
84. Sentado gira o pulso conferindo o relógio
85. Em pé mão atrás da orelha escutando o corredor
86. Marley: episódio mão no peitoril, olhar longe
87. Amaric: episódio confere a tranca da porta
88. Marquise: episódio dobra/alisa roupa no colo
89. Josias: episódio mão nas costas, tronco cede
90. Kaick: episódio gira a chave no dedo e quica
91. Vizinha: episódio xícara com as duas mãos no peito
92. Contaminado: episódio cabeça bate, tronco torce

### Marcha por identidade 8 (93–96) e escada (97–100)
93. Tornozelo gira no passo por personagem
94. Ombro rola no passo por personagem
95. Cabeça rola lateral no passo
96. Pé vivo andando (não bloco no chão)
97. Subindo: mão direita procura a parede
98. Subindo: pulso apoia e cabeça varre
99. Descendo: braços abrem p/ equilíbrio
100. Descendo: tronco recua, joelho cede, olhar no degrau

### Micro-tempo ao pegar objetos e emoção corporal (101–110)
101. Cabide/ventilador/toalha/janela: olhar lidera a mão
102. Cabide/ventilador/toalha/janela: pulso fino e olhar confere
103. Ritmo (pijama/lençol/pia/espelho): pulso trabalha
104. Ritmo: cabeça acompanha a mão
105. Peso baixo (tênis/tomada/gaveta): joelhos cedem
106. Peso baixo: raiz desce no contato
107. Relógio/copo/rua/pasta: olhar confere o resultado
108. Peitoril/cobertor/despertador: tronco cede e assenta
109. Porta/luz/torneira: peso transfere p/ pernas
110. Porta/luz/torneira: raiz desce com a carga

### Conversa, escuta, risada e vida (111–116)
111. Cabeça assente no beat da fala
112. Bacia acompanha o beat da conversa
113. Escuta com a mão na nuca em episódio
114. Risada: mão na boca nas rajadas
115. Sentado calcanhar bate devagar
116. Explorando olha p/ porta/corredor em episódio

### Mãos/dedos (117–128) e boca das animações (129–135)
117. Perfis de dedos das 44 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
118. Procurar lanterna: direita alterna os dedos
119. Tranca/torneira/luz/despertador: pinça vira e solta
120. Ventilador/escova/pente/pia: garra pulsa no ritmo
121. Pasta/relógio/óculos: pinça gira
122. Mochila/tênis/porta/travesseiro: dedos apertam no peso
123. Pijama/lençol/camisa/porta: palmas alternam os dedos
124. Rua/janela/toalha/rosto: mão relaxa e abre com cuidado
125. Gesto do diretor novo com dedos (chama, pinça, palma)
126. Idle novo com dedos (peitoril, tranca, lençol, relógio)
127. Emoção nova na mão (fecha/tamborila/abre/relaxa)
128. Preensão base por grupo (garra/pinça/suave/palma/ritmo) e
     fechamento sequencial com soltura em ordem inversa
129. Água/pasta avança o lábio
130. Molhar/secar rosto projeta o lábio
131. Lanterna/relógio/tranca apertam o lábio
132. Tênis/porta/peitoril/mochila apertam a mandíbula
133. Rua/aceno/pente entreabrem a boca macia
134. Pijama/lençol/escova/ventilador tremem o lábio no ritmo
135. Ventilador/toalha/mochila seguram com o lábio; boca gira nas emoções

### Transições e flags (136–138)
136. `sentar_peitoril_janela` liga `sentado` no fim
137. `levantar_peitoril_janela` desliga `sentado` no início
138. `olhar_rua_janela` já nasce sentado

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (139–152)
Ancoragem fina contida, sem peça nova e sem enterrar a
leitura do rosto:

139. Globo ocular/íris recuados e achatados
140. Pupila/brilho recuados e achatados
141. Pálpebra/cílios/pálpebra inferior recuados e achatados
142. Fios da sobrancelha colados e achatados (escala z 0,09)
143. Lábio superior/inferior colados e achatados
144. Linha da boca recuada e achatada
145. Costeleta junto à cabeça (x e escala menores)
146. Cabelo comprido das costas mais perto do corpo
147. Cabelo comprido lateral ancorado
148. Coque ancorado e achatado
149. Lente dos óculos achatada; haste mais curta e junto
150. Gola da camisa junto ao pescoço
151. Colar do Marley junto ao peito
152. Unha junto à ponta do dedo

### Integração dos nomes novos (153–155)
153. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
154. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
155. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**155 itens** nesta onda. Acumulado honesto da operação:
~2.542 + 155 = **~2.697 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("procurar_lanterna_gaveta")` etc. —
  nomes completos nos itens 1–44. Loops
  (`dobrar_pijama_cama`, `estender_lencol_cama`,
  `ajustar_ventilador_mesa`, `procurar_lanterna_gaveta`,
  `molhar_rosto_pia`, `enxaguar_escova_dentes`,
  `pentear_cabelo_espelho`); "segura"
  (`olhar_rua_janela`, `conferir_hora_relogio`).
- Expressões: `definir_expressao("abrigo")` ou
  `gesto_pedido = "expr_abrigo"` (idem itens 45–52).
- Gestos do diretor: `gesto_pedido = "vem_quarto"` etc.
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
