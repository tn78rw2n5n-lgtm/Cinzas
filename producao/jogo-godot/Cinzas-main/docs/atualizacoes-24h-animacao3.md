# Onda 3 de animação/rostos — operação 24h "Cinzas de Aracaju"

Frente: animação/rostos. Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h3`, `_dedos_24h3`,
`_pecas_24h3`, `_anims_24h3`, gestos/idle/conversa novos,
limitador de transição por junta) e `scripts/corpo_mint.gd`
(peças do rosto recuadas/ancoradas no morph). QA novo
`docs/ferramentas/qa_24h_animacao3.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado (usuário dormindo, cartões expirando).

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao3` (novo) | 77 pass / 93 fail | **170 pass / 0 fail** |
| `qa_24h_animacao2` (onda 2) | 124/124 | 124/124 |
| `qa_24h_animacao` (onda 1) | 70/70 | 70/70 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. Deslize do pé inalterado
(0,285 m/s andando a 1,4; 0,314 correndo a 3,6 — mesmos da
onda 2). Capturas em `~/workspace/cinzas-capturas-24h-animacao3/`:
12 PNG persistiram em disco e foram inspecionados (render por
software é lento; a rodada completa de 24 não coube) —
`abrir_janela`, `pegar_caixa_chao` e `segurar_mao` em 3 tempos,
elenco frente e perfil, close de `expr_ansiedade`. Na captura,
`segurar_mao` abria os braços demais: ombros corrigidos para
adução e QA re-rodado verde (170/170). Harness por software
não substitui o teste no iPhone 13.

Métricas antes/depois medidas no QA novo:

- **Escada descendo** (inclinação + degraus avisados):
  tornozelo máximo 0,31 → **0,51 rad** (ponta alcança o degrau);
  abertura dos braços p/ equilíbrio 1,15 → **1,37 m**; subindo,
  variação de roll do tronco 0,169 → **0,253 rad** (peso
  transfere de lado a lado) e mão do corrimão x 0,622 → 0,683 m.
- **Assinatura idle por personagem** (olhar travado, 8 s):
  tronco médio Josias 0,075 vs Kaick −0,015 (antes ~0,000 p/
  todos); variação da raiz Kaick 0,030 vs Amaric 0,011 m
  (quica no calcanhar); pulso esquerdo máximo Marquise
  1,68 m (ajeita o cabelo) vs Vizinha 1,09 m; cabeça média
  Vizinha 0,063 vs Amaric −0,015 rad.
- **Mãos**: apontar com indicador estendido (flexão do
  indicador 0,024 vs médio 0,267 rad); polegar alisando ao
  segurar a mão varia 0,107 rad; dedos alternando ao lavar
  variam 0,225 rad; pegar caixa desce a raiz a −0,427 m com
  joelho a 1,24 rad (peso no corpo).
- **Transição sem salto**: salto máximo por frame 0,032–0,131
  rad nos 6 pares novos; cabeça ≤0,117 rad/frame (limitador
  próprio de 9 rad/s p/ cabeça/tronco/bacia).
- **Rosto ancorado**: ponte dos óculos do Kaick dz p/ o aro
  0,0009 → **0,0000 m** (ponte agora nasce do landmark do
  olho); fio da sobrancelha z −0,0041 → −0,0060 m e escala z
  0,28 → 0,24; lábio superior z −0,0066 → −0,0081 m; pálpebra
  z 0,0134 → 0,0106 m; costeleta x 0,066 → 0,063 m; cabelo
  comprido lateral da Marquise x máx. 0,095 → 0,091 m.

## Lista numerada — 145 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–34)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 34.

1. `pegar_mochila_chao` (agacha, pega a alça, sobe com peso)
2. `colocar_mochila_chao` (desce, solta, confere)
3. `abrir_janela` (destrava, empurra a folha, olha fora)
4. `fechar_janela` (puxa, trava com o pulso)
5. `acender_luz` (indicador no interruptor, olha a luz)
6. `apagar_luz` (indicador desce, olhar cai)
7. `encher_copo` (loop; copo numa mão, torneira na outra)
8. `lavar_maos` (loop; palmas e dedos entrelaçando)
9. `secar_maos` (toalha, alterna as mãos)
10. `pentear_cabelo` (loop; mão atravessa o cabelo)
11. `escovar_dentes` (loop; vaivém curto na boca)
12. `bocejar` (mão cobre a boca, tronco arqueia)
13. `espirrar` (antecipação p/ trás, dobra rápido no cotovelo)
14. `solucar` (loop; ombros sobem no soluço)
15. `rir_mesa` (loop sentado, boca "rindo", rajadas)
16. `chorar_contido` (loop; soluço segurado, mãos no rosto)
17. `consolar` (segura; mão no ombro do outro, tapinha)
18. `segurar_mao` (segura; as duas mãos, polegar alisa)
19. `apontar_longe` (segura; aponta e faz sombra nos olhos)
20. `escutar_porta` (segura; orelha e palma na porta)
21. `espiar_janela` (segura; afasta a cortina e espreita)
22. `pegar_caixa_chao` (duas mãos nas laterais, sobe pesado)
23. `colocar_caixa_chao` (desce com joelho, solta devagar)
24. `segurar_caixa` (segura; peso acomoda nos braços)
25. `sentar_degrau` (mãos procuram o degrau; liga `sentado`)
26. `levantar_degrau` (inclina, empurra; limpa `sentado`)
27. `descer_escada_lado` (loop; de lado, mão no corrimão)
28. `subir_escada_pesado` (loop lento; mão no joelho/corrimão)
29. `trancar_porta` (chave gira 2x, testa a maçaneta)
30. `destrancar_porta` (chave gira, empurra e recua)
31. `pendurar_quadro` (levanta, endireita, recua e avalia)
32. `alimentar_papagaio` (pinça com semente, espera bicar)
33. `procurar_bolso` (remexe os dois bolsos, acha e levanta)
34. `sentar_chao_cruzado` (desce com apoio; liga `sentado`)

### Expressões novas (35–42), postura (43–50) e peças (51–56)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura e piscar ao trocar de emoção.

35. `ansiedade` 36. `panico` 37. `luto` 38. `gratidao`
39. `frustracao` 40. `curiosidade` 41. `tedio` 42. `serenidade`
43. Ansiedade: ombros sobem, mãos inquietas, tronco à frente
44. Pânico: recua com mãos de guarda, cabeça varre o ambiente
45. Luto: tronco curva, cabeça cai, raiz desce
46. Gratidão: peito abre, mão vem ao peito, cabeça inclina
47. Frustração: tronco tenso à frente, cabeça nega
48. Curiosidade: tronco avança, cabeça inclina de lado
49. Tédio: recosta, ombros caem, cabeça rola
50. Serenidade: ombros soltam, tronco abre, raiz sobe um tico
51. Segmentos da sobrancelha por emoção nova (curiosidade
    levanta mais um lado)
52. Pálpebra inferior (gratidão/serenidade sobem, luto/tédio caem)
53. Pupila (pânico/ansiedade/curiosidade dilatam)
54. Lábio superior (gratidão sobe, frustração/ansiedade apertam)
55. Lábio inferior (ansiedade morde, luto treme contido)
56. Rotação da boca (frustração/tédio/curiosidade)

### Gestos do diretor (57–64) e conversa (65–68)
57. `silencio_dedo` 58. `escuta_so` 59. `respira_fundo`
60. `segura_ai` 61. `por_favor` 62. `desculpa_maos`
63. `olha_ali` 64. `tanto_faz`
65. Sorteio novo: dedo nos lábios conversando
66. Sorteio novo: mão na orelha
67. Sorteio novo: palmas juntas no peito
68. Sorteio novo: um ombro só ("tanto faz")

### Idle vivo novo (69–74) e assinatura por personagem (75–81)
69. Sentado balança a perna cruzada na ponta do pé
70. Sentado queixo na mão, cotovelo no joelho
71. Ajeitar o cabelo com as duas mãos p/ trás
72. Girar anel/dedo com as mãos juntas
73. Mão na testa fazendo sombra p/ olhar longe
74. Sacudir o calcanhar sentado (perna ansiosa)
75. Marley: episódio mão no cabelo, ombro direito cai
76. Amaric: peito aberto/cabeça alta, episódio mão na cintura
77. Marquise: episódio ajeita o cabelo comprido (esquerda)
78. Josias: curva de avô no idle, episódio mão nas costas
79. Kaick: quica no calcanhar, troca o peso, cabeça varre
80. Vizinha: cabeça baixa, episódio mãos juntas à frente
81. Contaminado: cabeça tomba de lado, braço arrasta

### Escada aprofundada (82–90)
82. Peso transfere de lado a lado (tronco/bacia/raiz)
83. Subindo: calcanhar do apoio empurra tarde o degrau
84. Subindo: mão no joelho em quem tem curva (Josias/Amaric)
85. Subindo: olhar alterna degrau e destino
86. Descendo: ponta alcança bem mais (0,31 → 0,51 rad)
87. Descendo: joelho do apoio absorve, pé em dois tempos
88. Descendo: braços abrem p/ equilíbrio, cabeça vigia o pé
89. Degrau subindo: tronco/mão de corrimão respondem ao pouso
90. Degrau descendo: braços abrem, joelho de apoio absorve

### Micro-tempo ao pegar objetos e emoção corporal (91–103)
91. Pesado (caixa/mochila): joelhos/tronco cedem no contato
92. Janela/quadro/porta: olhar lidera a mão e confere depois
93. Peça fina (luz/chave/semente/bolso): cabeça aproxima,
    pulso gira no contato
94. Higiene: cabeça acompanha a mão em vaivém
95. Bocejar: tronco arqueia e raiz sobe
96. Espirrar: tronco/cabeça dobram no pico
97. Soluçar: ombros e raiz pulsam
98. Rir à mesa: rajadas de ombro/tronco/cabeça
99. Chorar: soluço sobe os ombros
100. Consolar: tapinha ritmado do cotovelo
101. Segurar mão/apontar: tronco e cabeça acompanham o alvo
102. Escada de lado/pesado: balanço lateral e olhar no degrau
103. Sentar/levantar degrau e chão: tronco cede no contato

### Conversa, escuta, risada e vida (104–111)
104. Beat da sílaba bate na mão que gesticula
105. Pausa da fala desvia o olhar; retomada avança o tronco
106. Conversando sentado, tronco gira p/ o interlocutor
107. Escuta com backchannel em episódios (aceno curto)
108. Risada em rajadas (ombros/cabeça/tronco)
109. Sentado alterna cotovelos nos joelhos e recostar
110. Explorando varre o ambiente com cabeça e tronco
111. Suspiro derruba os ombros na expiração

### Mãos/dedos (112–122) e boca das animações (123–128)
112. Perfis de dedos das 34 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
113. Apontar/acender/apagar: indicador estendido, resto fechado
114. Pinça gira/aperta (chave, semente do papagaio)
115. Polegar alisa ao segurar a mão (variação 0,107 rad)
116. Lavar/secar: dedos alternam entre as mãos (0,225 rad)
117. Pentear: dedos abrem ao atravessar o cabelo
118. Consolar: dedos aliviam a cada tapinha
119. Peso: dedos apertam mais no contato (caixa/mochila)
120. Gesto do diretor com dedos (silêncio, por favor, segura)
121. Idle novo com dedos (anel, cabelo, sombra na testa)
122. Emoção na mão (ansiedade/frustração fecham, pânico treme,
     gratidão/serenidade/tédio abrem)
123. Bocejar abre a mandíbula 124. Espirrar abre no pico
125. Soluçar pulsa a mandíbula 126. Rir à mesa pulsa e varre
127. Chorar treme o lábio 128. Escovar varre o lábio de lado

### Transições (129–131)
129. Limitador por junta: cabeça/tronco/bacia 9 rad/s,
     ombro/quadril 13, cotovelo/joelho 16, pulso/tornozelo 20
130. Raiz com vertical contida (1,7 m/s) separada da horizontal
131. `sentar_degrau`/`sentar_chao_cruzado` ligam `sentado`;
     `levantar_degrau`/escadas novas desligam

### Rosto sem peças flutuando — `corpo_mint.gd` (132–145)
132. Cap do cabelo: borda recolhe mais p/ a cabeça, centro e
     raio z contidos
133. Pálpebra recuada e achatada
134. Cílios recuados e achatados
135. Pálpebra inferior recuada e achatada
136. Fios da sobrancelha colados (z e escala z menores)
137. Lábios superior/inferior colados na superfície
138. Linha da boca recuada
139. Costeleta junto à cabeça (x, z e escala z menores)
140. Cabelo comprido das costas ancorado no morph (wz)
141. Cabelo comprido lateral ancorado no morph (wx/wz)
142. Coque ancorado no morph e achatado
143. Aro dos óculos recuado p/ o rosto
144. Haste dos óculos termina na orelha sem atravessar
145. Ponte dos óculos nasce do landmark do olho (dz 0,0000)

## Contagem

**145 itens** nesta onda. Acumulado honesto da operação:
~475 + 145 = **~620 / 3.500**.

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
  com forma, não fios. As peças foram recuadas/ancoradas, mas
  quem confirma se lê "gente de verdade" é o print no iPhone.
- Assinatura idle é episódio/postura, não troca o esqueleto:
  em close longo o repertório ainda repete.
- QA numérico e captura de harness não são o veredito: FPS,
  calor e qualidade percebida só o iPhone 13 do Pietro
  confirma. Nada aqui promete salto visual garantido.
