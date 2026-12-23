# Onda 10 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h10`, `_dedos_24h10`,
`_pecas_24h10`, `_anims_24h10`, gestos/idle/conversa novos,
assinatura 8 e marcha/escada por identidade) e
`scripts/corpo_mint.gd` (olho/peças do rosto ancorados mais
um passo contido, gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao10.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao10` (novo) | **202 pass / 0 fail** |
| `qa_24h_animacao9` (onda 9) | 202/202 |
| `qa_24h_animacao8` (onda 8) | 200/200 |
| `qa_24h_animacao7` (onda 7) | 197/197 |
| `qa_24h_animacao6` (onda 6) | 197/197 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 64/64 |
| `qa_24h_cutscenes` | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao10/`: 24 PNG
(elenco frente e perfil, close das 8 expressões novas,
`anotar_recado_geladeira`, `comer_bolo_sentado`,
`pegar_sacola_mercado`, `olhar_ceu_noite`,
`apontar_estrela_ceu`, `ler_jornal_sentado` e
`pendurar_camisa_varal` em dois tempos; harness, não
substitui o teste no iPhone 13). Na captura, o elenco lê com
identidades distintas e nenhuma peça facial nova flutua; o
close ainda mostra o limite conhecido do rosto
(pupila/sobrancelha como bits no close, igual às ondas
anteriores — não é regressão desta onda) e o flap de
calça/espigões de pele no braço já existiam nas capturas
anteriores.

Métricas medidas no QA novo:

- **Assinatura idle 8** (episódio disparado, episódios das
  ondas 3–9 silenciados, olhar travado): tronco máximo Josias
  0,511 (mão no joelho) vs Amaric −0,020 (braços cruzados);
  mão direita máxima Marquise 1,591 m (ajeita o cabelo de
  lado) vs Vizinha 1,071 m (mãos juntas baixas); variação da
  raiz Kaick 0,040 m (quica nos pés) vs Amaric 0,011 m;
  variação lateral do pulso Kaick 0,192 m vs Amaric 0,165 m;
  Marley alongando p/ céu chega a 1,913 m de mão.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,765 m → descendo **1,002 m** e subindo
  **1,005 m** (equilíbrio/apoio); cabeça descendo 0,825 rad
  vs 0,070 no plano (olhar no degrau).
- **Mãos**: anotar recado alterna os dedos (variação
  0,087 rad); abrir torneira segura/gira na pinça (0,170 rad);
  comer bolo gira/aperta a pinça (0,215 rad); pegar sacola
  desce a raiz a −0,200 m com joelho a 1,15 rad (peso no
  corpo); apontar estrela avança o pulso 0,444 m.
- **Escuta**: mão no ombro oposto em episódio, cabeça rola
  até 0,274 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0090 m e escala z 0,10; lábio superior
  z −0,0111 m; pálpebra z 0,0076 m; pupila z 0,0057 m e
  escala z 0,34; lente escala z 0,07; costeleta x 0,051 m;
  cabelo comprido lateral da Marquise x máx. 0,079 m.

## Lista numerada — 154 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–44)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 44.

1. `acender_luz_quintal` (alcança e acende a luz)
2. `apagar_luz_quintal` (apaga a luz do quintal)
3. `regar_planta_mangueira` (loop; mangueira rega a planta)
4. `enrolar_mangueira` (loop; enrola a mangueira)
5. `abrir_torneira_tanque` (pinça gira a torneira)
6. `fechar_torneira_tanque` (fecha e confere a torneira)
7. `lavar_roupa_tanque` (loop; esfrega a roupa no tanque)
8. `torcer_roupa_tanque` (torce a roupa com as duas mãos)
9. `pendurar_camisa_varal` (alcança alto e pendura)
10. `recolher_camisa_varal` (recolhe a camisa do varal)
11. `sacudir_roupa_varal` (sacode a roupa antes de pendurar)
12. `catar_folhas_chao` (agacha e cata as folhas)
13. `podar_galho_arvore` (alcança alto e poda o galho)
14. `colher_limao_pe` (pinça colhe o limão no pé)
15. `por_milho_galinha` (agacha e põe o milho)
16. `trocar_agua_cachorro` (agacha e troca a água)
17. `chamar_cachorro_quintal` (bate na coxa chamando)
18. `sentar_banco_quintal` (desce apoiando; liga `sentado`)
19. `levantar_banco_quintal` (empurra e levanta; limpa `sentado`)
20. `olhar_ceu_noite` (segura; olha o céu da noite)
21. `apontar_estrela_ceu` (aponta a estrela, cabeça acompanha)
22. `empurrar_portao_garagem` (palmas empurram o portão)
23. `puxar_portao_garagem` (puxa o portão recuando)
24. `carregar_sacola_mercado` (loop; sacolas nas duas mãos)
25. `pousar_sacola_mercado` (desce a sacola com joelho)
26. `pegar_sacola_mercado` (agacha e levanta a sacola)
27. `subir_escada_sacola` (loop; sacolas nas duas mãos)
28. `descer_escada_sacola` (loop; olhar no degrau)
29. `guardar_compras_geladeira` (loop; guarda as compras)
30. `por_leite_geladeira` (põe o leite na geladeira)
31. `tirar_leite_geladeira` (tira o leite da geladeira)
32. `esquentar_leite_fogao` (loop; mexe o leite no fogão)
33. `coar_cafe_pano` (loop; coa o café no pano)
34. `por_acucar_cafe` (pinça põe o açúcar)
35. `soprar_cafe_xicara` (segura; sopra o café quente)
36. `comer_bolo_sentado` (loop sentado; bolo à boca)
37. `partir_bolo_mao` (parte o bolo com as mãos)
38. `lavar_xicara_pia` (loop; lava a xícara na pia)
39. `secar_xicara_pano` (seca a xícara no pano)
40. `guardar_xicara_armario` (guarda a xícara no alto)
41. `pegar_xicara_armario` (alcança alto e pega a xícara)
42. `dobrar_toalha_mesa` (loop; dobra e alisa a toalha)
43. `ler_jornal_sentado` (loop sentado; lê o jornal)
44. `anotar_recado_geladeira` (anota alternando os dedos)

### Expressões novas (45–52), postura (53–60) e peças (61–66)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

45. `aconchego` 46. `inquietacao` 47. `devaneio`
48. `cumplicidade` 49. `estranheza` 50. `mansidao`
51. `aperto_peito` 52. `leveza`
53. Aconchego: tronco acolhe, mãos se seguram, raiz desce
54. Inquietação: tronco cede de lado, cabeça varre
55. Devaneio: cabeça sobe de lado, ombros soltam
56. Cumplicidade: tronco avança de lado, mão estende
57. Estranheza: cabeça inclina, mão no queixo
58. Mansidão: ombros soltam p/ trás, raiz desce
59. Aperto no peito: tronco fecha, mãos no peito
60. Leveza: peito abre, braços abrem, raiz sobe
61. Segmentos da sobrancelha (aperto/inquietação só interno;
    leveza/cumplicidade inteira; estranheza externa de um lado)
62. Pálpebra inferior (leveza/cumplicidade sobem,
    aperto/mansidão caem)
63. Pupila (leveza/cumplicidade/devaneio dilatam)
64. Lábio superior (leveza/cumplicidade sobem, aperto aperta)
65. Lábio inferior (aperta/solta/treme por emoção nova)
66. Rotação da boca (estranheza/cumplicidade/leveza/aperto)

### Gestos do diretor (67–74) e conversa (75–78)
67. `vem_banco_quintal` 68. `olha_ceu` 69. `traz_sacola`
70. `guarda_compras` 71. `faz_cafe` 72. `senta_banco`
73. `chama_cachorro` 74. `fecha_portao_gesto`
75. Sorteio novo: mãos desenham o quintal
76. Sorteio novo: dedo aponta o céu
77. Sorteio novo: palmas seguram a xícara
78. Sorteio novo: mão estende p/ ombro do outro

### Idle vivo novo (79–84) e assinatura 8 por personagem (85–91)
79. Sentado jornal no colo, olhar longe
80. Em pé espreguica olhando o céu
81. Sentado mãos no banco, pé balança
82. Em pé alisa a camisa e confere a rua
83. Sentado cotovelo no joelho, queixo na mão
84. Em pé gira os punhos e alonga o pescoço
85. Marley: episódio alonga os braços p/ céu
86. Amaric: episódio braços cruzados, queixo firme
87. Marquise: episódio ajeita o cabelo de lado
88. Josias: episódio mão no joelho, tronco inclina
89. Kaick: episódio quica nos pés e gira os pulsos
90. Vizinha: episódio mãos juntas baixas
91. Contaminado: episódio tronco torce, cabeça cai

### Marcha por identidade 7 (92–95) e escada (96–99)
92. Pulso gira no passo por personagem
93. Quadril gira no passo por personagem
94. Cotovelo fecha alternado por personagem
95. Mão viva andando (não pêndulo morto)
96. Subindo: tronco gira p/ corrimão
97. Subindo: pulso esquerdo apoia e cabeça varre
98. Descendo: braços abrem p/ equilíbrio
99. Descendo: cabeça varre o degrau de lado a lado

### Micro-tempo ao pegar objetos e emoção corporal (100–109)
100. Luz/varal/armário/céu: olhar lidera a mão
101. Luz/varal/armário/céu: pulso fino e olhar confere
102. Ritmo (mangueira/tanque/café/xícara): pulso trabalha
103. Ritmo: cabeça acompanha a mão
104. Peso baixo (folhas/milho/sacola): joelhos cedem
105. Peso baixo: raiz desce no contato
106. Café/bolo/jornal/recado: olhar confere o resultado
107. Banco/cachorro/roupa: tronco cede e assenta
108. Portão/sacola/geladeira: peso transfere p/ pernas
109. Portão/sacola/geladeira: raiz desce com a carga

### Conversa, escuta, risada e vida (110–115)
110. Bacia assente no beat da fala
111. Tronco acompanha o beat da conversa
112. Escuta com a mão no ombro oposto em episódio
113. Risada: mão no joelho nas rajadas
114. Sentado gira o tornozelo devagar
115. Explorando olha p/ cima (céu/teto) em episódio

### Mãos/dedos (116–127) e boca das animações (128–134)
116. Perfis de dedos das 44 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
117. Anotar recado: direita alterna os dedos
118. Torneira/açúcar/limão/luz: pinça vira e solta
119. Mangueira/café/leite/xícara: garra pulsa no ritmo
120. Bolo/estrela: pinça gira
121. Sacola/portão/folhas: dedos apertam no peso
122. Tanque/toalha/milho/roupa: palmas alternam os dedos
123. Céu/café/varal/jornal: mão relaxa e abre com cuidado
124. Gesto do diretor novo com dedos (chama, pinça, palma)
125. Idle novo com dedos (jornal, céu, banco, punhos)
126. Emoção nova na mão (fecha/tamborila/abre/relaxa)
127. Preensão base por grupo (garra/pinça/suave/palma/ritmo) e
     fechamento sequencial com soltura em ordem inversa
128. Bolo/açúcar avança o lábio
129. Soprar café projeta o lábio
130. Recado/jornal/limão/compras apertam o lábio
131. Sacola/portão/escada/banco apertam a mandíbula
132. Céu/cachorro/roupa entreabrem a boca macia
133. Mangueira/tanque/café/toalha tremem o lábio no ritmo
134. Varal/armário seguram com o lábio; boca gira nas emoções

### Transições e flags (135–137)
135. `sentar_banco_quintal` liga `sentado` no fim
136. `levantar_banco_quintal` desliga `sentado` no início
137. Animações novas já nascem sentadas
     (`comer_bolo_sentado`, `ler_jornal_sentado`) e
     sacola/escada desligam `sentado` (locomoção não senta)

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (138–151)
Ancoragem fina contida, sem peça nova e sem enterrar a
leitura do rosto:

138. Globo ocular recuado e achatado
139. Íris recuada e achatada
140. Pupila recuada e achatada
141. Brilho do olho recuado e menor
142. Pálpebra/cílios/pálpebra inferior recuados e achatados
143. Fios da sobrancelha colados e achatados (escala z 0,10)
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
~2.292 + 154 = **~2.446 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("anotar_recado_geladeira")` etc. —
  nomes completos nos itens 1–44. Loops
  (`regar_planta_mangueira`, `enrolar_mangueira`,
  `lavar_roupa_tanque`, `carregar_sacola_mercado`,
  `subir_escada_sacola`, `descer_escada_sacola`,
  `guardar_compras_geladeira`, `esquentar_leite_fogao`,
  `coar_cafe_pano`, `comer_bolo_sentado`, `lavar_xicara_pia`,
  `dobrar_toalha_mesa`, `ler_jornal_sentado`); "segura"
  (`olhar_ceu_noite`, `soprar_cafe_xicara`).
- Expressões: `definir_expressao("aconchego")` ou
  `gesto_pedido = "expr_aconchego"` (idem itens 45–52).
- Gestos do diretor: `gesto_pedido = "vem_banco_quintal"` etc.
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
