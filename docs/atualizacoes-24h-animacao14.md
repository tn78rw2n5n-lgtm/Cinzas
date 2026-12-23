# Onda 14 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Tema: canto de
estudo/escritório em casa (cadeira, luminária, notebook,
mouse, fone, caderno, livro, mochila, gaveta,
calculadora, post-it, mapa, garrafa, pano). Arquivos de
jogo mexidos: `scripts/personagem.gd` (camadas
`_camada_24h14`, `_dedos_24h14`, `_pecas_24h14`,
`_anims_24h14`, gestos/idle/conversa novos, assinatura 12
e marcha/escada por identidade; cauda do sorteio de
conversa rebalanceada) e `scripts/corpo_mint.gd`
(olho/peças do rosto ancorados mais um passo contido de
0,05 mm, gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao14.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao14` (novo) | **205 pass / 0 fail** |
| `qa_24h_animacao13` (onda 13) | 205/205 |
| `qa_24h_animacao12` (onda 12) | 202/202 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 64/64 |
| `qa_24h_cutscenes` | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao14/`: 24 PNG
(elenco frente e perfil, close das 8 expressões novas,
`digitar_notebook_mesa`, `sentar_cadeira_estudo`,
`procurar_gaveta_mesa_estudo`, `apoiar_queixo_estudo`,
`seguir_rota_mapa_estudo`, `anotar_caderno_estudo` e
`pendurar_mapa_parede_estudo` em dois tempos; harness, não
substitui o teste no iPhone 13). Na captura, o elenco foi
fotografado no meio de gestos idle/episódios (render por
software lento, delta grande por quadro) e o flap de
calça/espigões de pele no braço levantado já existiam nas
capturas anteriores; nenhuma peça facial nova flutua.

Métricas medidas no QA novo:

- **Assinatura idle 12** (episódio disparado, episódios das
  ondas 3–13 silenciados, olhar travado): tronco máximo
  Marley 0,255 (aponta a rota no mapa) vs Josias 0,151 (mão
  na mesa); mão direita máxima Vizinha 1,557 m (pendura o
  mapa) vs Amaric 1,368 m (lendo o caderno); variação da
  raiz Kaick 0,044 m (põe o fone e quica) vs Amaric
  0,017 m; variação lateral do pulso Kaick 0,187 m vs
  Amaric 0,138 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,853 m → descendo **1,077 m** e subindo
  **0,909 m** (mão direita alcança o corrimão à frente,
  esquerda abre atrás p/ equilíbrio); cabeça descendo
  ~1,35 rad vs ~0,02–0,08 no plano (olhar no degrau). A
  primeira versão subia só 0,817–0,837 m (marcha nova já
  abre os braços no plano); corrigido alcançando à frente
  com a direita e abrindo a esquerda atrás, medido de novo
  até 0,909 m.
- **Mãos**: digitar alterna os dedos entre as mãos
  (variação 0,152 rad); acender a luminária segura/aperta
  na pinça (0,176 rad); virar a página esfrega a pinça
  (0,218 rad); procurar na gaveta desce a raiz a −0,108 m
  com joelho a 0,47 rad (peso no corpo); seguir a rota no
  mapa varia o pulso 0,480 m.
- **Escuta**: mão na testa em episódio, cabeça rola até
  0,358 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0096 m e escala z 0,073; lábio superior
  z −0,0117 m; pálpebra z 0,0070 m; pupila z 0,0051 m e
  escala z 0,285; lente escala z 0,046; costeleta x
  0,0502 m; cabelo comprido lateral da Marquise x máx.
  0,0783 m.

## Lista numerada — 156 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–45)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 45.

1. `sentar_cadeira_estudo` (desce à cadeira; liga `sentado`)
2. `levantar_cadeira_estudo` (empurra e levanta; limpa `sentado`)
3. `girar_cadeira_estudo` (loop; gira sentado, já nasce sentado)
4. `acender_luminaria_mesa` (pinça acende a luminária)
5. `apagar_luminaria_mesa` (apaga e confere)
6. `ajustar_luminaria_mesa` (alcança e ajusta o braço da luminária)
7. `abrir_notebook_mesa` (levanta a tampa com as duas mãos)
8. `fechar_notebook_mesa` (palma fecha a tampa)
9. `digitar_notebook_mesa` (loop; dedos alternam no teclado)
10. `usar_mouse_mesa` (loop; pulso desenha com o mouse)
11. `clicar_mouse_mesa` (pinça clica e confere a tela)
12. `por_fone_ouvido_estudo` (as duas mãos põem o fone)
13. `tirar_fone_ouvido_estudo` (tira o fone com as duas mãos)
14. `ajustar_fone_ouvido_estudo` (pinça ajeita um lado do fone)
15. `abrir_caderno_estudo` (abre o caderno na mesa)
16. `virar_pagina_caderno_estudo` (pinça vira a página)
17. `anotar_caderno_estudo` (loop; escreve no caderno)
18. `sublinhar_caderno_estudo` (loop; sublinha a linha)
19. `apagar_borracha_caderno` (loop; borracha vai e volta)
20. `apontar_lapis_caderno` (loop; gira o lápis no apontador)
21. `guardar_lapis_estojo` (pinça guarda o lápis)
22. `pegar_caneta_estojo` (pinça tira a caneta)
23. `abrir_livro_estudo_mesa` (abre o livro com as duas mãos)
24. `ler_livro_estudo_mesa` (segura; lê sentado, já nasce sentado)
25. `marcar_pagina_livro_estudo` (pinça marca a página)
26. `fechar_livro_estudo_mesa` (palma fecha o livro)
27. `empilhar_livros_mesa` (peso com as duas mãos)
28. `pegar_mochila_cadeira_estudo` (peso de lado da cadeira)
29. `guardar_caderno_mochila_estudo` (enfia o caderno na mochila)
30. `tirar_caderno_mochila_estudo` (puxa o caderno da mochila)
31. `fechar_ziper_mochila_estudo` (loop; pinça corre o zíper)
32. `abrir_gaveta_mesa_estudo` (puxa a gaveta com peso)
33. `fechar_gaveta_mesa_estudo` (palma empurra a gaveta)
34. `procurar_gaveta_mesa_estudo` (loop; procura dentro da gaveta)
35. `pegar_calculadora_gaveta` (pinça tira a calculadora)
36. `usar_calculadora_mesa` (loop; dedos nas teclas)
37. `colar_postit_parede_estudo` (pinça cola e alisa o post-it)
38. `tirar_postit_parede_estudo` (pinça descola o post-it)
39. `apontar_mapa_parede_estudo` (dedo aponta o mapa)
40. `seguir_rota_mapa_estudo` (loop; dedo segue a rota)
41. `pendurar_mapa_parede_estudo` (alcança alto e pendura o mapa)
42. `apoiar_queixo_estudo` (segura; queixo na mão, sentado)
43. `espreguicar_cadeira_estudo` (braços altos sentado)
44. `beber_agua_garrafa_estudo` (garrafa à boca e confere)
45. `arrumar_mesa_estudo_pano` (loop; pano em círculo na mesa)

### Expressões novas (46–53), postura (54–61) e peças (62–67)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

46. `foco_estudo` 47. `interesse` 48. `compreensao`
49. `confusao_estudo` 50. `esforco_mental` 51. `alivio_estudo`
52. `espanto_estudo` 53. `determinacao_estudo`
54. Foco: tronco avança p/ página, cabeça desce, mãos na mesa
55. Interesse: tronco avança, cabeça vira, mão estende
56. Compreensão: peito abre, braços abrem, raiz sobe
57. Confusão: cabeça rola, mão sobe à testa, raiz desce
58. Esforço mental: tronco avança, cabeça desce, raiz desce
59. Alívio: ombros soltam p/ trás, cabeça cai, raiz desce
60. Espanto: tronco recua, braços abrem, raiz sobe
61. Determinação: tronco avança firme, mãos fecham
62. Segmentos da sobrancelha (foco/esforço/determinação só
    interno; espanto/interesse inteira; compreensão/confusão
    interno)
63. Pálpebra inferior (compreensão/interesse sobem,
    alívio/esforço caem)
64. Pupila (espanto/interesse/compreensão dilatam)
65. Lábio superior (compreensão/interesse sobem, esforço aperta)
66. Lábio inferior (aperta/solta/treme por emoção nova)
67. Rotação da boca (confusão/determinação/compreensão/foco)

### Gestos do diretor (68–75) e conversa (76–80)
68. `vem_estudo` 69. `senta_estudo` 70. `olha_mapa`
71. `traz_caderno` 72. `acende_luminaria_gesto`
73. `poe_fone_gesto` 74. `mostra_notebook`
75. `vem_mesa_estudo`
76. Sorteio novo: palmas desenham a mesa de estudo
77. Sorteio novo: dedo aponta o mapa
78. Sorteio novo: mãos seguram o caderno
79. Sorteio novo: palma mostra a tela
80. Cauda do sorteio rebalanceada: ondas 12/13 de 0,15% p/
    0,15% e onda 14 entra com 0,15% (repertórios antigos
    intactos)

### Idle vivo novo (81–86, gestos idle 87–92) e assinatura 12 (87–93)
81. Sentado digita no notebook imaginário
82. Em pé aponta o mapa e segue a rota
83. Sentado lê o caderno, dedo acompanha a linha
84. Em pé põe o fone e ajeita com as duas mãos
85. Sentado gira a cadeira, pé empurra no chão
86. Em pé cola o post-it e alisa com a palma
87. Marley: episódio aponta a rota no mapa
88. Amaric: episódio lê o caderno, mão no queixo
89. Marquise: episódio arruma a mesa com o pano
90. Josias: episódio mão na mesa, peso numa perna
91. Kaick: episódio põe o fone e quica no ritmo
92. Vizinha: episódio pendura o mapa na parede
93. Contaminado: episódio bate na mesa, tronco torce

### Marcha por identidade 11 (94–97) e escada (98–101)
94. Bacia rola no passo por personagem
95. Ombros contrariam a bacia no passo
96. Cabeça balança no passo por personagem
97. Braço vivo andando (não pendurado)
98. Subindo: mão direita alcança o corrimão à frente
99. Subindo: esquerda abre atrás e cotovelos esticam
100. Descendo: calcanhar alcança o degrau
101. Descendo: tronco gira, olhar no degrau, braços em equilíbrio

### Micro-tempo ao pegar objetos e emoção corporal (102–111)
102. Luminária/fone/post-it/mapa: olhar lidera a mão
103. Luminária/fone/post-it/mapa: pulso fino e olhar confere
104. Ritmo (digitar/mouse/caderno/calculadora/pano): pulso trabalha
105. Ritmo: cabeça acompanha a mão
106. Peso baixo (estojo/mochila/gaveta): joelhos cedem
107. Peso baixo: raiz desce no contato
108. Notebook/caderno/livro/garrafa: olhar confere o resultado
109. Cadeira/queixo/espreguiçar: tronco cede e assenta
110. Livros/mochila/gaveta: peso transfere p/ pernas
111. Livros/mochila/gaveta: raiz desce com a carga

### Conversa, escuta, risada e vida (112–117)
112. Tronco assenta no beat da fala
113. Cabeça contraria o beat da conversa
114. Escuta com a mão na testa em episódio
115. Risada: cabeça cai e ombros sacodem nas rajadas
116. Sentado pé bate devagar na cadeira de estudo
117. Explorando olha p/ mesa/mapa em episódio

### Mãos/dedos (118–129) e boca das animações (130–136)
118. Perfis de dedos das 45 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
119. Digitar: dedos alternam entre as duas mãos
120. Luminária/mouse/fone/post-it: pinça aperta e solta
121. Mouse/caderno/borracha/calculadora: garra pulsa no ritmo
122. Página/rota: pinça esfrega seguindo a linha
123. Livros/mochila/gaveta/mapa/fone: dedos apertam no peso
124. Pano/tampa/livro/gaveta: palmas alternam os dedos
125. Livro/queixo/cadeira/mapa: mão relaxa e abre com cuidado
126. Gesto do diretor novo com dedos (chama, pinça, garra, palma)
127. Idle novo com dedos (digitar, mapa, caderno, fone, cadeira, post-it)
128. Emoção nova na mão (fecha/tamborila/abre/relaxa)
129. Preensão base por grupo (garra/pinça/suave/palma/busca) e
     fechamento sequencial com soltura em ordem inversa
130. Caneta/calculadora/página avança o lábio
131. Mapa/livro projeta o lábio
132. Caderno/calculadora/zíper/gaveta apertam o lábio
133. Livros/mochila/gaveta/mapa apertam a mandíbula
134. Queixo/cadeira/espreguiçar/garrafa entreabrem a boca macia
135. Digitar/mouse/borracha/pano tremem o lábio no ritmo
136. Luminária/mouse/post-it seguram com o lábio; boca gira nas emoções

### Transições e flags (137–139)
137. `sentar_cadeira_estudo` liga `sentado`
138. `levantar_cadeira_estudo` desliga `sentado` no início
139. `girar_cadeira_estudo`/`digitar_notebook_mesa`/
     `usar_mouse_mesa`/`ler_livro_estudo_mesa`/
     `apoiar_queixo_estudo`/`espreguicar_cadeira_estudo`
     já nascem sentados

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (140–153)
Ancoragem fina contida (0,05 mm), sem peça nova e sem enterrar a
leitura do rosto:

140. Globo ocular/íris recuados e achatados
141. Pupila/brilho recuados e achatados
142. Pálpebra/cílios/pálpebra inferior recuados e achatados
143. Fios da sobrancelha colados e achatados (escala z 0,073)
144. Lábio superior/inferior colados e achatados
145. Linha da boca recuada e achatada
146. Costeleta junto à cabeça (x e escala menores)
147. Cabelo comprido das costas mais perto do corpo
148. Cabelo comprido lateral ancorado
149. Coque ancorado e achatado
150. Lente dos óculos achatada; haste mais curta e junto
151. Gola da camisa junto ao pescoço
152. Colar do Marley junto ao peito
153. Unha junto à ponta do dedo

### Integração dos nomes novos (154–156)
154. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
155. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
156. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**156 itens** nesta onda. Acumulado honesto da operação:
~3.260 + 156 = **~3.416 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("digitar_notebook_mesa")` etc. —
  nomes completos nos itens 1–45. Loops
  (`girar_cadeira_estudo`, `digitar_notebook_mesa`,
  `usar_mouse_mesa`, `anotar_caderno_estudo`,
  `sublinhar_caderno_estudo`, `apagar_borracha_caderno`,
  `apontar_lapis_caderno`, `fechar_ziper_mochila_estudo`,
  `procurar_gaveta_mesa_estudo`, `usar_calculadora_mesa`,
  `seguir_rota_mapa_estudo`, `arrumar_mesa_estudo_pano`);
  "segura" (`ler_livro_estudo_mesa`, `apoiar_queixo_estudo`).
- Expressões: `definir_expressao("foco_estudo")` ou
  `gesto_pedido = "expr_foco_estudo"` (idem itens 46–53).
- Gestos do diretor: `gesto_pedido = "vem_estudo"` etc.
  (itens 68–75).

## Limites honestos

- FK sem IK: mão não "gruda" no objeto; o prop precisa ser
  posicionado pelo gameplay/diretor na altura da mão. As
  animações novas só aparecem no jogo se forem chamadas pelo
  nome (`tocar_animacao`) — a integração no diretor/gameplay
  é de outra frente (esta não tocou em `gameplay.gd`).
- Dedos do asset Mint têm pivô imperfeito; a flexão é contida
  para não rasgar a malha. Mão continua sendo o ponto fraco
  visual.
- Rosto é aproximação sobre o Mint genérico; cabelo é calota
  com forma, não fios. Nenhuma peça facial solta foi
  reintroduzida.
- QA numérico e captura de harness não são o veredito: FPS,
  calor e qualidade percebida só o iPhone 13 do Pietro
  confirma. Nada aqui promete salto visual garantido.
