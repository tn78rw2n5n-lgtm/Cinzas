# Onda 2 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (a maior da operação). Arquivos mexidos:
`scripts/personagem.gd` (camada `_camada_24h2`, `_dedos_24h2`,
`_pecas_24h2`, `_anims_24h2`, assinatura em `_aplicar_perfil_atuacao`)
e o QA novo `docs/ferramentas/qa_24h_animacao2.gd/.tscn`.
`scripts/mundo.gd`, `scripts/gameplay.gd` e o roteiro **não** foram
tocados. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao2` (novo) | 55 pass / 69 fail | **124 pass / 0 fail** |
| `qa_24h_animacao` (onda 1) | 70/70 | 70/70 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |

Zero `SCRIPT ERROR` em todos. (Os erros de mesh dummy do renderer
headless já existiam e não são de script.)

Métricas medidas antes/depois:

- **Pé sem deslizar** (velocidade do tornozelo no meio do apoio, raiz
  andando de verdade): andando a 1,4 m/s, média 0,322 → **0,285 m/s**
  (sinal −0,128 → −0,052); correndo a 3,6 m/s, média 0,667 →
  **0,314 m/s** (sinal −0,430 → −0,076). Correndo o deslize caiu
  mais da metade.
- **Assinatura andando a 1,4 m/s** (pulso/passada/bob/tronco):
  Marley 0,352/0,846/0,054/0,028; Amaric 0,252/0,788/0,041/0,065;
  Marquise 0,455/0,811/0,051/0,009; Josias 0,245/0,739/0,039/0,120;
  Kaick 0,468/0,857/0,060/0,018; Vizinha 0,328/0,789/0,047/0,053.
  Antes quase todos tinham a mesma passada (0,833) e o mesmo bob.
- **Assinatura correndo a 3,6 m/s**: tronco médio Kaick 0,255+ vs
  Josias 0,229− (antes ~0,189 para todos); passada Marley 1,119 vs
  Josias 1,041.
- **Transição sem salto**: salto máximo por frame entre poses
  distantes 0,042–0,153 rad nos 5 pares testados.
- **Levantar**: tronco sentado 0,074 → inclina até 0,369 rad antes
  de subir (antes não inclinava nada).
- **Escada por degraus** (`avisar_degrau`): joelho máximo 1,55 rad.
- **Conversa**: desvio 0,712 m com 21 posições distintas de pulso.

Capturas em 3 tempos em `~/workspace/cinzas-capturas-24h-animacao2/`
(10 PNG: subir/descer escada, abraço forte, celular duas mãos; a
rodada completa foi interrompida por restart do runtime e o render
por software é lento — harness, não substitui o teste no iPhone).
A captura pegou pulsos largos demais nas animações de segurar com
duas mãos; corrigido e medido: abraço forte ±0,52 → ±0,31 m,
celular duas mãos ±0,38 → ±0,20 m, pegar caderno ±0,42 → ±0,22 m
(distância lateral do pulso ao centro). Espigões de pele no
antebraço e flap da calça nas capturas são do rig/Mint e já
aparecem nas animações antigas equivalentes (ex.: `abracar`).

## Lista numerada — 133 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–28)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 28.

1. `subir_escada` (loop, joelho alto alternado, tronco à frente)
2. `descer_escada` (loop, ponta alcança, joelho absorve)
3. `segurar_corrimao` (loop, mão direita desliza no corrimão)
4. `pegar_caderno` (alcança, levanta, abre e olha)
5. `folhear_caderno` (loop, vira página com a direita)
6. `pegar_caixinha` (pega o porta-joias com as duas mãos)
7. `abrir_caixinha` (segura; tampa abre com pulso girando)
8. `examinar_relogio` (loop, mão no queixo olhando o cuco)
9. `apoiar_bancada` (loop, peso nas duas mãos na bancada)
10. `pegar_retrato` (pega a foto e inclina a cabeça)
11. `devolver_objeto` (estende, solta abrindo os dedos, recolhe)
12. `abracar_forte` (segura; mais perto que `abracar`, cabeça do
    outro lado)
13. `soltar_abraco` (mãos deslizam, recua um passo)
14. `celular_uma_mao` (loop, polegar rola, outra mão apoia)
15. `celular_duas_maos` (loop, polegares alternam)
16. `atender_celular` (segura; leva ao ouvido e escuta)
17. `guardar_celular` (bolso, com quadril girando)
18. `comer_colher` (loop com boca "mastigar")
19. `beber_garrafa` (loop, cabeça vai para trás no gole)
20. `sentar_banco` (assento mais baixo que mesa/sofá; liga `sentado`)
21. `levantar_banco` (inclina antes, empurra; limpa `sentado`)
22. `acenar_cumprimento` (braço alto, pulso acena 2x)
23. `apertar_mao` (estende, dois apertos, solta)
24. `bater_porta` (duas batidas com punho, depois escuta)
25. `cruzar_bracos` (segura; braços cruzados de verdade)
26. `mao_no_peito` (segura; mão espalmada no peito)
27. `cobrir_rosto` (segura; as duas mãos no rosto, tronco dobra)
28. `alongar_pescoco_mao` (mão puxa a cabeça de lado)

### Expressões novas (29–34) e peças faciais (35–42)
Tabela facial, intensidade de cena, taxa própria de ataque/soltura
e piscar ao trocar de emoção. QA mede sobrancelha/boca/cabeça.

29. `nojo` 30. `ternura` 31. `orgulho` 32. `culpa`
33. `determinacao` 34. `esperanca`
35. Segmentos interno/externo da sobrancelha por emoção nova
36. Pálpebra inferior, pupila e sulco do nariz (quando a peça existe)
37. Lábio superior sobe no nojo
38. Lábio inferior "morde" na culpa
39. Boca aperta em orgulho/determinação
40. Boca relaxa na ternura
41. Boca gira de leve (nojo/orgulho/culpa)
42. Mastigar lateral do lábio inferior em `comer`/`comer_colher`

### Postura corporal por emoção (43–51)
A emoção mora no corpo todo, não só no rosto:

43. Nojo recua a raiz e vira o rosto 44. Ternura inclina a cabeça
45. Orgulho abre o peito e sobe a raiz 46. Culpa encolhe e baixa
47. Determinação avança a raiz 48. Esperança levanta o olhar
49. Medo treme contido 50. Tristeza curva ombros/tronco
51. Raiva avança com ombros tensos

### Gestos novos do diretor (52–57) e conversa (105–110)
52. `contar_dedos` 53. `acalmar_palma` 54. `mao_peito`
55. `polegar_atras` 56. `pergunta_palmas` 57. `bater_mesa`

### Idle vivo novo (58–63) e camada de idle (64–67)
58. Ajeitar a camisa 59. Mão no queixo/barba pensando
60. Olhar para trás por cima do ombro (tronco gira junto)
61. Soltar/rolar os ombros 62. Cruzar tornozelo em pé
63. Alongar braço cruzado no peito
64. Tensão de ombros sobe e solta em episódio
65. Peso desloca bacia/raiz parado
66. Perna livre gira e dobra de leve
67. Fidget: dedos tamborilam na coxa

### Assinatura de caminhada/corrida (68–78)
Desvio em relação ao neutro por personagem (genérico não muda):

68. Comprimento do passo 69. Balanço de braço 70. Bob vertical
71. Tronco andando 72. Tronco correndo 73. Pé para fora (toe-out)
74. Joelho no balanço 75. Cabeça estabiliza/balança
76. Largura de ombro andando 77. Curva da coluna
78. Perfil de atuação do contaminado (antes caía no genérico)

### Pé sem deslizar (79–82)
79. Compensação de quadril só na janela de apoio (calibrada pelo QA)
80. Tornozelo plano no apoio (sola plantada)
81. Empurrão de ponta mais tarde/forte na corrida
82. Joelho recolhe na fase aérea da corrida

### Escada pela inclinação do terreno (83–86)
83. Subindo: joelho lidera mais alto a cada apoio
84. Descendo: ponta alcança e joelho absorve
85. Tronco/cabeça de escada (sobe inclinado, desce olhando o degrau)
86. Corrimão em episódio: mão direita procura apoio e solta

### Sentar/levantar e sentado vivo (87–91)
87. Levantar inclina o tronco antes de subir (0,074 → 0,369 rad)
88. Mãos empurram as coxas ao levantar
89. Tornozelos plantam e a raiz avança ao levantar
90. Sentar procura o assento com as mãos para trás
91. Sentado vivo: ombros relaxam na expiração, peso alterna de quadril

### Comer/beber (92–96), celular (97–99), abraço (100–104)
92. Mastigar com assentimento de cabeça
93. Olhar levanta entre garfadas
94. Gole com cabeça para trás 95. Pulso inclina a garrafa/xícara
96. Engolir assenta cabeça e ombros
97. Correção de pescoço em episódio no celular
98. Ombros tensos segurando o celular
99. Transferência de peso parado no celular
100. Aperto cíclico do abraço 101. Compressão do peito no abraço
102. Tapinhas alternados nas costas 103. Balanço conjunto do abraço
104. Soltar: mãos deslizam e cabeça/tronco recuam

### Conversa e escuta (105–110)
105. Tronco/cabeça/ombro no beat da fala 106. Pausa recua o corpo
107. Escuta inclina cabeça e tronco em episódio
108. Sorteio novo: enumerar nos dedos
109. Sorteio novo: palmas para baixo acalmando
110. Sorteio novo: mão no peito falando

### Mãos/dedos (111–119)
111. Perfis de dedos por objeto/animação (28 novas + violão, quadro,
     janela, inspecionar)
112. Fechamento sequencial dedo a dedo
113. Soltura em ordem inversa 114. Polegar em oposição
115. Abertura lateral diminui ao fechar
116. Pulso de aperto (abraço/apertar mão)
117. Indicador alivia ao folhear o caderno
118. Onda de dedos acompanhando a marcha
119. Tremor/punho contido por medo/raiva/determinação
     (clipe Mixamo com dedos próprios não é apagado)

### Transições sem salto (120–123)
120. Limitador de velocidade angular por junta (~16 rad/s, quaternion)
121. Limitador de velocidade da raiz (~2,4 m/s)
122. Reset do limitador ao reconstruir/montar (1ª pose livre)
123. Exceção para clipe Mixamo (o limitador achatava o clipe:
     QA mixamo 53/64 → de volta a 64/64 com a exceção)

### Micro-gesto por objeto — os 10 inspecionáveis (124–133)
Cada peça pede um corpo diferente sobre a animação base:
124. Violão 125. Retrato/foto 126. Relógio cuco 127. Caderno
128. Caixinha/porta-joias 129. Mural de cortiça 130. Bancada
131. Papagaio 132. Janela do 2º andar 133. Xícara de café

## Contagem

**133 itens** nesta onda. Acumulado honesto da operação:
257 + 133 = **390 / 3.500**.

## Limites honestos

- FK sem IK: mão não "gruda" no objeto; o prop precisa ser
  posicionado pelo gameplay/diretor na altura da mão. As animações
  novas só aparecem no jogo se forem chamadas pelo nome
  (`tocar_animacao`) — a integração no diretor/gameplay é de outra
  frente (esta não podia mexer em `gameplay.gd`).
- Dedos do asset Mint têm pivô imperfeito; a flexão é contida para
  não rasgar a malha. Mão continua sendo o ponto fraco visual.
- Rosto é aproximação sobre o Mint genérico; cabelo é calota com
  forma, não fios. Nenhuma peça facial solta foi reintroduzida.
- Deslize do pé melhorou muito correndo (−53%) e pouco andando
  (−11%); ainda resta 0,285 m/s andando — o resto é da curva base
  da marcha, não da compensação.
- QA numérico e captura de harness não são o veredito: FPS, calor e
  qualidade percebida só o iPhone 13 do Pietro confirma. Nada aqui
  promete salto visual garantido.
