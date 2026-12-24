# Onda 7 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h7`, `_dedos_24h7`,
`_pecas_24h7`, `_anims_24h7`, gestos/idle/conversa novos,
assinatura 5 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (peças do rosto recuadas mais um
passo contido). QA novo
`docs/ferramentas/qa_24h_animacao7.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao7` (novo) | 196 pass / 1 fail | **197 pass / 0 fail** |
| `qa_24h_animacao6` (onda 6) | 197/197 | 197/197 |
| `qa_24h_animacao5` (onda 5) | 194/194 | 194/194 |
| `qa_24h_animacao4` (onda 4) | 190/190 | 190/190 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. A falha da primeira rodada
(peso do `abrir_capo_carro`: raiz descia pouco) e uma segunda
rodada com `empurrar_bicicleta` no limite lateral foram
corrigidas no código, não no QA: raiz do capô desce mais no
contato e a bicicleta ganhou giro de tronco/abertura de
braços. Capturas em `~/workspace/cinzas-capturas-24h-animacao7/`:
5 PNG persistiram em disco e foram inspecionados (elenco
frente e perfil, close de `expr_melancolia`, `expr_euforia`,
`expr_timidez`; render por software é lento e a rodada
completa não coube no timeout — harness, não substitui o
teste no iPhone 13). Na captura, o elenco lê com identidades
distintas e nenhuma peça facial nova flutua; o close ainda
mostra o limite conhecido do rosto (pupila/sobrancelha como
bits no close, igual às ondas anteriores — não é regressão
desta onda) e o flap de calça/espigões de pele no braço já
existiam nas capturas anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 5** (episódio disparado, episódios das
  ondas 3/4/5/6 silenciados, olhar travado): tronco máximo
  Josias 0,336 (segura o pulso) vs Amaric −0,020 (mãos na
  cintura, peito aberto); mão direita máxima Marley 1,42 m
  (mão no peito) vs Vizinha 1,13 m (mãos juntas baixas);
  variação da raiz Kaick 0,046 m (gira e quica) vs Amaric
  0,011 m; variação lateral do pulso Kaick 0,244 m vs
  Amaric 0,121 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,743 m → descendo **1,221 m** (equilíbrio +
  mãos nas paredes) e subindo **1,048 m** (mão direita no
  corrimão somada à esquerda da onda 6); cabeça descendo
  0,618 rad vs 0,056 no plano (olhar no degrau).
- **Mãos**: dedilhar violão alterna os dedos (variação
  0,105 rad); folhear livro vira a página na pinça
  (0,182 rad); girar a chave gira/aperta a pinça
  (0,216 rad); abrir capô desce a raiz a −0,136 m com
  joelho a 0,67 rad (peso no corpo); empurrar bicicleta
  varre o pulso 0,268 m na lateral.
- **Escuta**: tronco inclina para quem fala em episódio,
  cabeça rola até 0,201 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0079 m e escala z 0,15; lábio superior
  z −0,0099 m; pálpebra z 0,0087 m; costeleta x 0,055 m;
  cabelo comprido lateral da Marquise x máx. 0,083 m.

## Lista numerada — 153 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–43)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 43.

1. `tirar_violao_suporte` (tira o violão com as duas mãos)
2. `dedilhar_violao` (loop sentado; dedilha e troca acorde)
3. `pousar_violao` (pousa o violão com cuidado)
4. `pegar_foto_moldura` (pega a foto emoldurada)
5. `olhar_fotografia` (segura; olha a foto perto do peito)
6. `guardar_fotografia` (guarda a foto de volta)
7. `segurar_xicara_janela` (segura; xícara na janela, café)
8. `apoiar_xicara_peitoril` (apoia a xícara no peitoril)
9. `oferecer_semente_papagaio` (pinça oferece a semente)
10. `deitar_rede` (senta e gira deitando na rede)
11. `balancar_rede` (loop deitado; balança devagar)
12. `levantar_rede` (empurra com as mãos e sai da rede)
13. `abrir_capo_carro` (agacha, levanta o capô com peso)
14. `fechar_capo_carro` (desce o capô e confere o fecho)
15. `verificar_oleo_carro` (puxa a vareta e confere)
16. `girar_chave_ignicao` (sentado; gira a chave e escuta)
17. `ajustar_espelho_carro` (sentado; ajusta o espelho)
18. `abrir_chuveiro` (alcança alto e gira o registro)
19. `fechar_chuveiro` (fecha o registro e sacode a mão)
20. `enxugar_cabelo_toalha` (loop inclinado; toalha no cabelo)
21. `aparar_barba` (loop; pinça apara o cavanhaque)
22. `cortar_legumes` (loop; faca no ritmo, outra mão segura)
23. `mexer_sopa_panela` (loop; colher gira na panela)
24. `provar_tempero` (colher à boca, prova e avalia)
25. `servir_prato` (concha serve o prato com as duas mãos)
26. `descascar_fruta` (loop sentado; pinça descasca girando)
27. `ajustar_antena_tv` (alcança alto e gira a antena)
28. `sentar_poltrona` (desce apoiando nos braços; liga `sentado`)
29. `levantar_poltrona` (empurra dos braços; limpa `sentado`)
30. `folhear_livro` (loop sentado; vira a página na pinça)
31. `fechar_livro` (sentado; fecha e alisa a capa)
32. `dobrar_carta` (sentado; dobra e aperta o vinco)
33. `abrir_envelope` (pinça rasga e puxa o papel)
34. `olhar_janela_noite` (segura; mãos no peitoril, noite)
35. `fechar_persiana` (puxa a persiana até embaixo)
36. `acender_abajur` (pinça gira o interruptor do abajur)
37. `apagar_abajur` (apaga e confere o escuro)
38. `ajeitar_travesseiro` (bate e ajeita o travesseiro)
39. `subir_escada_maos_ocupadas` (loop; caixa nas duas mãos)
40. `descer_escada_maos_ocupadas` (loop; olhar no degrau)
41. `empurrar_bicicleta` (loop; empurra pelo guidão)
42. `abrir_guarda_chuva` (levanta e abre por cima da cabeça)
43. `fechar_guarda_chuva` (fecha e sacode a água)

### Expressões novas (44–51), postura (52–59) e peças (60–65)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

44. `melancolia` 45. `euforia` 46. `timidez`
47. `preocupacao` 48. `assombro` 49. `resignacao`
50. `saciedade` 51. `desdem`
52. Melancolia: tronco cede, olhar longe, raiz desce
53. Euforia: quica no calcanhar, braços abrem alto
54. Timidez: olhar desvia, mãos se seguram, recua
55. Preocupação: tronco inclina, cabeça varre, mão no queixo
56. Assombro: recua, peito abre, braços em guarda aberta
57. Resignação: ombros e cabeça caem, raiz desce mais
58. Saciedade: tronco solta, mão na barriga, olhar macio
59. Desdém: queixo sobe, olhar de lado, mão na cintura
60. Segmentos da sobrancelha (melancolia/preocupação/
    resignação só interno; euforia/assombro inteira;
    desdém só externa)
61. Pálpebra inferior (euforia/assombro sobem,
    melancolia/resignação caem)
62. Pupila (assombro/euforia/preocupação dilatam)
63. Lábio superior (euforia/desdém sobem, preocupação aperta)
64. Lábio inferior (aperta/solta/treme por emoção nova)
65. Rotação da boca (desdém/melancolia/euforia/timidez)

### Gestos do diretor (66–73) e conversa (74–77)
66. `olha_atras` 67. `fica_quieto` 68. `anda_logo`
69. `mostra_maos` 70. `senta_ai` 71. `vem_por_aqui`
72. `fala_baixo` 73. `nao_olha`
74. Sorteio novo: palmas para cima perguntando
75. Sorteio novo: dedo para si e depois para o outro
76. Sorteio novo: mãos medindo um tantinho
77. Sorteio novo: mão aberta contando no peito

### Idle vivo novo (78–83) e assinatura 5 por personagem (84–90)
78. Sentado esfrega a palma no joelho devagar
79. Em pé balança o peso calcanhar-ponta, mãos atrás
80. Sentado cotovelos nos joelhos, dedos entrelaçados
81. Em pé sacode um ombro solto e gira o pescoço
82. Sentado bate a palma na coxa no ritmo
83. Em pé ajeita a manga e confere o pulso
84. Marley: episódio mão no peito, olhar para a janela
85. Amaric: episódio mãos na cintura, peito aberto
86. Marquise: episódio alisa a roupa com as duas mãos
87. Josias: episódio segura o pulso, tronco inclina
88. Kaick: episódio gira o tronco, balança e quica
89. Vizinha: episódio mãos juntas baixas, cabeça baixa
90. Contaminado: episódio espasmo de pescoço, braço pendura

### Marcha por identidade 4 (91–94) e escada (95–98)
91. Ombro sobe no apoio por personagem
92. Cabeça rola de leve no passo por personagem
93. Bacia rola contra o passo por personagem
94. Cotovelo fecha na corrida no lado do apoio
95. Subindo: mão direita procura o corrimão
96. Subindo: pulso apoia e olhar varre o destino
97. Descendo: tronco recua contra a queda
98. Descendo: mão direita na parede e olhar varre

### Micro-tempo ao pegar objetos e emoção corporal (99–108)
99. Objeto querido: olhar lidera a mão
100. Objeto querido: pulso fino e olhar confere no fim
101. Rede/poltrona: tronco cede com o peso
102. Rede/poltrona: raiz assenta no contato
103. Garagem: força no tronco e joelho no contato
104. Garagem: pulso gira na peça (chave/vareta)
105. Banheiro/cozinha: pulso trabalha no ritmo
106. Papel/luz: olhar confere o resultado
107. Escada/bicicleta: peso transfere para as pernas
108. Escada/bicicleta: raiz desce com a carga

### Conversa, escuta, risada e vida (109–114)
109. Aceno micro de cabeça no beat da fala
110. Tronco acompanha o beat da conversa
111. Escuta inclinando o tronco em episódio (0,201 rad)
112. Risada: mão cobre a boca nas rajadas fortes
113. Sentado balança o tronco lateral devagar
114. Explorando olha baixo (chão/escombros) em episódio

### Mãos/dedos (115–126) e boca das animações (127–133)
115. Perfis de dedos das 43 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
116. Dedilhar violão: direita alterna, esquerda aperta (0,105)
117. Folhear/envelope/carta: pinça vira e solta (0,182)
118. Cortar/mexer/descascar: garra pulsa no ritmo
119. Chave/abajur/antena/barba: pinça gira no contato (0,216)
120. Carga/capô/guarda-chuva: dedos apertam no peso
121. Toalha/travesseiro/rede: palmas alternam os dedos
122. Foto/xícara/janela: mão relaxa e abre com cuidado
123. Gesto do diretor novo com dedos (polegar, palma, dedo)
124. Idle novo com dedos (joelho, entrelaçado, ritmo, manga)
125. Emoção nova na mão (fecha/tamborila/abre/relaxa)
126. Preensão base por grupo (garra/pinça/suave/palma) e
     fechamento sequencial com soltura em ordem inversa
127. Provar tempero/xícara avança o lábio
128. Violão/livro/carta/chave/barba apertam o lábio
129. Capô/escada ocupada/bicicleta apertam a mandíbula
130. Foto/janela/rede entreabrem a boca macia
131. Toalha/legumes/sopa tremem o lábio no ritmo
132. Antena/guarda-chuva/persiana seguram com o lábio
133. Boca gira de leve nas emoções novas

### Transições e flags (134–136)
134. `sentar_poltrona` liga `sentado` no fim
135. `levantar_poltrona`/`levantar_rede` desligam
     `sentado` no início
136. Animações novas já nascem sentadas
     (`dedilhar_violao`, `girar_chave_ignicao`,
     `ajustar_espelho_carro`, `descascar_fruta`,
     `folhear_livro`, `fechar_livro`, `dobrar_carta`) e
     escada de mãos ocupadas/bicicleta desligam `sentado`
     (locomoção não senta)

### Rosto sem peças flutuando — `corpo_mint.gd` (137–150)
Recuo final contido (0,4–0,8 mm, escala z menor), sem peça
nova e sem enterrar a leitura do rosto:

137. Pálpebra recuada e achatada
138. Cílios recuados e achatados
139. Pálpebra inferior recuada e achatada
140. Fios da sobrancelha colados (z menor)
141. Fios da sobrancelha achatados (escala z 0,17 → 0,15)
142. Lábio superior colado e achatado
143. Lábio inferior colado e achatado
144. Linha da boca recuada e achatada
145. Costeleta junto à cabeça (x e escala z menores)
146. Cabelo comprido das costas mais perto do corpo
147. Cabelo comprido lateral ancorado (x 0,081 → 0,079)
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
~1.527 + 153 = **~1.680 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("dedilhar_violao")` etc. —
  nomes completos nos itens 1–43. Loops
  (`dedilhar_violao`, `balancar_rede`,
  `enxugar_cabelo_toalha`, `aparar_barba`, `cortar_legumes`,
  `mexer_sopa_panela`, `descascar_fruta`, `folhear_livro`,
  `subir_escada_maos_ocupadas`,
  `descer_escada_maos_ocupadas`, `empurrar_bicicleta`);
  "segura" (`olhar_fotografia`, `segurar_xicara_janela`,
  `olhar_janela_noite`).
- Expressões: `definir_expressao("melancolia")` ou
  `gesto_pedido = "expr_melancolia"` (idem itens 44–51).
- Gestos do diretor: `gesto_pedido = "olha_atras"` etc.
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
