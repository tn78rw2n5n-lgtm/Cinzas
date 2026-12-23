# Onda 12 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h12`, `_dedos_24h12`,
`_pecas_24h12`, `_anims_24h12`, gestos/idle/conversa novos,
assinatura 10 e marcha/escada por identidade; cauda do sorteio
de conversa rebalanceada) e `scripts/corpo_mint.gd`
(olho/peças do rosto ancorados mais um passo contido,
gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao12.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao12` (novo) | **202 pass / 0 fail** |
| `qa_24h_animacao11` (onda 11) | 202/202 |
| `qa_24h_animacao10` (onda 10) | 202/202 |
| `qa_24h_animacao9` (onda 9) | 202/202 |
| `qa_24h_animacao8` (onda 8) | 200/200 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 64/64 |
| `qa_24h_cutscenes` | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao12/`: 24 PNG
(elenco frente e perfil, close das 8 expressões novas,
`procurar_chave_fenda_caixa`, `sentar_banco_carro`,
`juntar_po_pa_lixo`, `olhar_espelho_retrovisor_garagem`,
`sacudir_lencol_varal`, `martelar_prego_bancada` e
`abrir_porta_garagem_manual` em dois tempos; harness, não
substitui o teste no iPhone 13). Na captura, o elenco foi
fotografado no meio de gestos idle/episódios (render por
software lento, delta grande por quadro) e o flap de
calça/espigões de pele no braço levantado já existiam nas
capturas anteriores (ex.: `apontar_estrela_ceu` da onda 10);
nenhuma peça facial nova flutua no close das expressões.

Métricas medidas no QA novo:

- **Assinatura idle 10** (episódio disparado, episódios das
  ondas 3–11 silenciados, olhar travado): tronco máximo Marley
  0,251 (martela) vs Josias 0,084 (alonga as costas); mão
  direita máxima Vizinha 1,446 m (prendedor no varal) vs Amaric
  1,136 m (confere o pneu); variação da raiz Kaick 0,035 m
  (gira a roda e pedala) vs Amaric 0,011 m; variação lateral do
  pulso Kaick 0,313 m vs Amaric 0,205 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,797 m → descendo **0,913 m** e subindo
  **0,882 m** (equilíbrio/apoio); cabeça descendo 1,084 rad vs
  0,049 no plano (olhar no degrau). A primeira versão da camada
  fechava o vão descendo (0,668 m — z do ombro somado passava do
  horizontal); corrigido esticando o cotovelo e trazendo o ombro
  de volta ao horizontal, medido de novo até 0,913 m.
- **Mãos**: procurar chave de fenda alterna os dedos (variação
  0,099 rad); apertar parafuso segura/gira na pinça (0,161 rad);
  prender prendedor gira/aperta a pinça (0,401 rad); juntar pó
  desce a raiz a −0,332 m com joelho a 1,67 rad (peso no corpo);
  sacudir lençol varia o pulso 0,376 m.
- **Escuta**: mão no queixo de lado em episódio, cabeça rola
  até 0,337 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0095 m e escala z 0,08; lábio superior
  z −0,0115 m; pálpebra z 0,0071 m; pupila z 0,0052 m e
  escala z 0,30; lente escala z 0,05; costeleta x 0,0505 m;
  cabelo comprido lateral da Marquise x máx. 0,0786 m.

## Lista numerada — 155 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–44)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 44.

1. `abrir_porta_garagem_manual` (empurra a porta p/ cima)
2. `fechar_porta_garagem_manual` (puxa a porta p/ baixo)
3. `acender_luz_garagem` (alcança e acende a luz)
4. `apagar_luz_garagem` (apaga a luz da garagem)
5. `pegar_caixa_ferramentas_bancada` (peso com as duas mãos)
6. `pousar_caixa_ferramentas_bancada` (pousa a caixa)
7. `abrir_caixa_ferramentas` (abre a tampa com as duas mãos)
8. `fechar_caixa_ferramentas` (fecha e assenta a tampa)
9. `procurar_chave_fenda_caixa` (loop; dedos procuram na caixa)
10. `apertar_parafuso_bancada` (loop; pinça gira o parafuso)
11. `martelar_prego_bancada` (loop; martela o prego)
12. `serrar_madeira_bancada` (loop; serra vai e vem)
13. `lixar_madeira_bancada` (loop; lixa com as palmas)
14. `encher_pneu_bicicleta` (loop; bomba com o corpo)
15. `girar_roda_bicicleta` (agacha e gira a roda)
16. `passar_cera_carro_pano` (loop; pano em círculo)
17. `limpar_parabrisa_carro` (loop; limpa o para-brisa)
18. `abrir_porta_carro_garagem` (puxa a porta lateral)
19. `fechar_porta_carro_garagem` (empurra a porta do carro)
20. `sentar_banco_carro` (desce ao banco; liga `sentado`)
21. `levantar_banco_carro` (empurra e levanta; limpa `sentado`)
22. `olhar_espelho_retrovisor_garagem` (segura sentado; confere)
23. `buzinar_volante_garagem` (palma na buzina, sentado)
24. `pegar_escada_garagem` (peso alto, uma mão acima)
25. `apoiar_escada_parede` (empurra e apoia a escada)
26. `descer_escada_garagem_apoiado` (desce segurando dos lados)
27. `varrer_garagem_vassoura` (loop; varre a garagem)
28. `juntar_po_pa_lixo` (agacha e junta o pó na pá)
29. `despejar_po_lixo_garagem` (despeja a pá de lado)
30. `ligar_maquina_lavar` (pinça aperta o botão)
31. `desligar_maquina_lavar` (desliga e confere)
32. `por_roupa_maquina_lavar` (empurra a roupa p/ dentro)
33. `tirar_roupa_maquina_lavar` (puxa a roupa com peso)
34. `fechar_tampa_maquina_lavar` (fecha a tampa com as palmas)
35. `por_sabao_maquina_lavar` (pinça despeja o sabão)
36. `prender_prendedor_varal` (pinça alcança alto e prende)
37. `tirar_prendedor_varal` (tira o prendedor do varal)
38. `sacudir_lencol_varal` (sacode o lençol com as duas mãos)
39. `dobrar_lencol_lavanderia` (loop; dobra o lençol)
40. `borrifar_agua_camisa_tabua` (pinça borrifa a camisa)
41. `pendurar_camisa_cabide_lavanderia` (alcança alto e pendura)
42. `encher_balde_tanque` (segura o balde baixo no tanque)
43. `torcer_pano_balde` (loop; torce o pano com as duas mãos)
44. `limpar_maos_pano_garagem` (loop; palmas limpam no pano)

### Expressões novas (45–52), postura (53–60) e peças (61–66)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

45. `realizacao` 46. `desafogo` 47. `empenho`
48. `distracao` 49. `perplexidade` 50. `zelo`
51. `afobacao` 52. `relaxamento`
53. Realização: peito abre, braços abrem, raiz sobe
54. Desafogo: tronco solta, ombros caem, raiz desce
55. Empenho: tronco avança focado, mãos na tarefa
56. Distração: tronco gira, cabeça vaga p/ lado
57. Perplexidade: cabeça rola, mão sobe confusa
58. Zelo: tronco avança cuidando, mãos abertas
59. Afobação: tronco avança, braços abrem, raiz sobe
60. Relaxamento: ombros soltam p/ trás, raiz desce
61. Segmentos da sobrancelha (empenho/zelo só interno;
    perplexidade/realização inteira; afobação/distração interno)
62. Pálpebra inferior (realização/zelo sobem,
    relaxamento/desafogo caem)
63. Pupila (afobação/perplexidade/realização dilatam)
64. Lábio superior (realização/desafogo sobem, empenho aperta)
65. Lábio inferior (aperta/solta/treme por emoção nova)
66. Rotação da boca (perplexidade/distração/realização/afobação)

### Gestos do diretor (67–74) e conversa (75–79)
67. `vem_garagem` 68. `traz_ferramenta` 69. `segura_escada`
70. `olha_pneu` 71. `fecha_garagem_gesto` 72. `vem_lavanderia`
73. `estende_roupa_gesto` 74. `desliga_maquina_gesto`
75. Sorteio novo: palmas desenham a bancada
76. Sorteio novo: dedo aponta o pneu
77. Sorteio novo: palmas seguram o lençol
78. Sorteio novo: mão limpa a outra contando
79. Cauda do sorteio rebalanceada: onda 11 de 0,6% p/ 0,3% e
    onda 12 entra com 0,3% (repertórios antigos intactos)

### Idle vivo novo (80–85) e assinatura 10 por personagem (86–92)
80. Sentado mãos no volante, olha o retrovisor
81. Em pé limpa as mãos no pano
82. Sentado confere o parafuso na pinça
83. Em pé escuta a máquina de lavar
84. Sentado gira a chave de fenda no dedo
85. Em pé alonga as costas, mãos na lombar
86. Marley: episódio martela no ritmo e confere
87. Amaric: episódio confere o pneu com a ponta do pé
88. Marquise: episódio sacode o lençol imaginário
89. Josias: episódio mão na lombar, alonga as costas
90. Kaick: episódio gira a roda e pedala
91. Vizinha: episódio prende o prendedor no varal
92. Contaminado: episódio ombro bate na parede da garagem

### Marcha por identidade 9 (93–96) e escada (97–100)
93. Bacia gira no passo por personagem
94. Pulso balança no passo por personagem
95. Tronco contraria a bacia no passo
96. Braço vivo andando (não pendurado)
97. Subindo: mão esquerda procura o corrimão
98. Subindo: joelho lidera e raiz sobe
99. Descendo: calcanhar alcança o degrau
100. Descendo: cotovelo estica, ombro no horizontal, olhar no degrau

### Micro-tempo ao pegar objetos e emoção corporal (101–110)
101. Porta da garagem/escada/varal: olhar lidera a mão
102. Porta da garagem/escada/varal: pulso fino e olhar confere
103. Ritmo (bancada/cera/vassoura/pano): pulso trabalha
104. Ritmo: cabeça acompanha a mão
105. Peso baixo (roda/pá/balde/máquina): joelhos cedem
106. Peso baixo: raiz desce no contato
107. Retrovisor/buzina/máquina/sabão: olhar confere o resultado
108. Banco do carro/tampa: tronco cede e assenta
109. Luz/caixa/porta do carro: peso transfere p/ pernas
110. Luz/caixa/porta do carro: raiz desce com a carga

### Conversa, escuta, risada e vida (111–116)
111. Ombros assentam no beat da fala
112. Cabeça contraria o beat da conversa
113. Escuta com a mão no queixo de lado em episódio
114. Risada: ombros sacodem nas rajadas
115. Sentado joelho balança devagar
116. Explorando olha p/ bancada/varal em episódio

### Mãos/dedos (117–128) e boca das animações (129–135)
117. Perfis de dedos das 44 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
118. Procurar chave de fenda: direita alterna os dedos
119. Parafuso/prendedor/luz/máquina: pinça vira e solta
120. Serra/lixa/martelo/pano torcido: garra pulsa no ritmo
121. Sabão/borrifador/roda: pinça gira
122. Porta da garagem/caixa/escada/lençol: dedos apertam no peso
123. Cera/para-brisa/lençol/pano: palmas alternam os dedos
124. Retrovisor/buzina/cabide/caixa: mão relaxa e abre com cuidado
125. Gesto do diretor novo com dedos (chama, pinça, garra, palma)
126. Idle novo com dedos (volante, pano, parafuso, chave)
127. Emoção nova na mão (fecha/tamborila/abre/relaxa)
128. Preensão base por grupo (garra/pinça/suave/palma/ritmo) e
     fechamento sequencial com soltura em ordem inversa
129. Sabão/borrifador avança o lábio
130. Limpar mãos/torcer pano projeta o lábio
131. Chave de fenda/parafuso/prendedor apertam o lábio
132. Porta da garagem/escada/lençol/roupa apertam a mandíbula
133. Retrovisor/buzina/cabide entreabrem a boca macia
134. Serra/lixa/martelo/vassoura tremem o lábio no ritmo
135. Luz/máquina seguram com o lábio; boca gira nas emoções

### Transições e flags (136–138)
136. `sentar_banco_carro` liga `sentado` no fim
137. `levantar_banco_carro` desliga `sentado` no início
138. `olhar_espelho_retrovisor_garagem`/`buzinar_volante_garagem`
     já nascem sentados

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (139–152)
Ancoragem fina contida, sem peça nova e sem enterrar a
leitura do rosto:

139. Globo ocular/íris recuados e achatados
140. Pupila/brilho recuados e achatados
141. Pálpebra/cílios/pálpebra inferior recuados e achatados
142. Fios da sobrancelha colados e achatados (escala z 0,08)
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
~2.786 + 155 = **~2.941 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("procurar_chave_fenda_caixa")` etc. —
  nomes completos nos itens 1–44. Loops
  (`procurar_chave_fenda_caixa`, `apertar_parafuso_bancada`,
  `martelar_prego_bancada`, `serrar_madeira_bancada`,
  `lixar_madeira_bancada`, `encher_pneu_bicicleta`,
  `passar_cera_carro_pano`, `limpar_parabrisa_carro`,
  `varrer_garagem_vassoura`, `dobrar_lencol_lavanderia`,
  `torcer_pano_balde`, `limpar_maos_pano_garagem`); "segura"
  (`olhar_espelho_retrovisor_garagem`).
- Expressões: `definir_expressao("realizacao")` ou
  `gesto_pedido = "expr_realizacao"` (idem itens 45–52).
- Gestos do diretor: `gesto_pedido = "vem_garagem"` etc.
  (itens 67–74).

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
