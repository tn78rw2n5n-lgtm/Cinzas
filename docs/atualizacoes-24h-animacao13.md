# Onda 13 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Tema: varanda/frente da
casa (portão, cadeira, mureta, vizinho, correio/carta,
vaso, calçada, saco de lixo, mangueira, regador, gato,
rede, lanterna, mesa). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h13`,
`_dedos_24h13`, `_pecas_24h13`, `_anims_24h13`,
gestos/idle/conversa novos, assinatura 11 e
marcha/escada por identidade; cauda do sorteio de
conversa rebalanceada) e `scripts/corpo_mint.gd`
(olho/peças do rosto ancorados mais um passo contido de
0,1 mm, gola/colar/unha junto ao corpo). QA novo
`docs/ferramentas/qa_24h_animacao13.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao13` (novo) | **205 pass / 0 fail** |
| `qa_24h_animacao12` (onda 12) | 202/202 |
| `qa_24h_animacao11` (onda 11) | 202/202 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 64/64 |
| `qa_24h_cutscenes` | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 |

Zero `SCRIPT ERROR` em todos. Capturas em
`~/workspace/cinzas-capturas-24h-animacao13/`: 24 PNG
(elenco frente e perfil, close das 8 expressões novas,
`abrir_envelope_varanda`, `sentar_cadeira_varanda`,
`juntar_folhas_calcada`, `apoiar_cotovelos_mureta`,
`acenar_vizinho_rua`, `regar_vaso_varanda` e
`pendurar_lanterna_varanda` em dois tempos; harness, não
substitui o teste no iPhone 13). Na captura, o elenco foi
fotografado no meio de gestos idle/episódios (render por
software lento, delta grande por quadro) e o flap de
calça/espigões de pele no braço levantado já existiam nas
capturas anteriores; nenhuma peça facial nova flutua.

Métricas medidas no QA novo:

- **Assinatura idle 11** (episódio disparado, episódios das
  ondas 3–12 silenciados, olhar travado): tronco máximo
  Marley 0,235 (abre o portão) vs Josias 0,131 (mão na
  mureta); mão direita máxima Vizinha 1,570 m (lanterna no
  gancho) vs Amaric 1,367 m (cotovelos na mureta);
  variação da raiz Kaick 0,040 m (acena e quica) vs Amaric
  0,017 m; variação lateral do pulso Kaick 0,317 m vs
  Amaric 0,134 m.
- **Escada pelo terreno** (andando a 1,0 m/s): abertura dos
  braços plano 0,824 m → descendo **0,989 m** e subindo
  **0,884 m** (equilíbrio/apoio; mão direita procura o
  corrimão); cabeça descendo 1,159 rad vs 0,045 no plano
  (olhar no degrau). A primeira versão subia só 0,830 m
  (marcha nova já abre os braços no plano); corrigido
  abrindo mais o ombro e esticando o cotovelo, medido de
  novo até 0,884 m.
- **Mãos**: abrir envelope alterna os dedos (variação
  0,097 rad); trancar o portão segura/gira na pinça
  (0,154 rad); chamar o gato esfrega a pinça (0,217 rad);
  juntar folhas desce a raiz a −0,332 m com joelho a
  1,36 rad (peso no corpo); acenar varia o pulso 0,359 m.
- **Escuta**: mão na orelha em episódio, cabeça rola até
  0,324 rad sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0096 m e escala z 0,075; lábio superior
  z −0,0116 m; pálpebra z 0,0070 m; pupila z 0,0052 m e
  escala z 0,29; lente escala z 0,048; costeleta x 0,0503 m;
  cabelo comprido lateral da Marquise x máx. 0,0784 m.

## Lista numerada — 156 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–45)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 45.

1. `abrir_portao_pedestre` (empurra o portão)
2. `fechar_portao_pedestre` (palma empurra e fecha)
3. `trancar_portao_pedestre` (pinça gira a chave)
4. `destrancar_portao_pedestre` (destranca e confere)
5. `acender_luz_varanda` (alcança e acende a luz)
6. `apagar_luz_varanda` (apaga a luz da varanda)
7. `sentar_cadeira_varanda` (desce à cadeira; liga `sentado`)
8. `levantar_cadeira_varanda` (empurra e levanta; limpa `sentado`)
9. `balancar_cadeira_varanda` (loop; balança sentado)
10. `apoiar_cotovelos_mureta` (segura; cotovelos na mureta)
11. `olhar_rua_mureta` (segura; olha a rua da mureta)
12. `acenar_vizinho_rua` (acena alto p/ vizinho)
13. `chamar_vizinho_portao` (chama o vizinho no portão)
14. `pegar_correio_caixa` (pinça tira o correio)
15. `abrir_envelope_varanda` (dedos rasgam o envelope)
16. `ler_carta_varanda` (segura; lê a carta)
17. `dobrar_carta_bolso` (dobra e guarda no bolso)
18. `regar_vaso_varanda` (loop; regador desenha o jato)
19. `podar_folha_vaso` (loop; pinça poda a folha)
20. `trocar_vaso_lugar` (peso com as duas mãos)
21. `varrer_calcada_frente` (loop; varre a calçada)
22. `juntar_folhas_calcada` (agacha e junta as folhas)
23. `despejar_folhas_saco` (despeja as folhas no saco)
24. `amarrar_saco_lixo_calcada` (pinça dá o nó no saco)
25. `por_saco_lixo_portao` (peso de lado até o portão)
26. `lavar_calcada_mangueira` (loop; jato varre a calçada)
27. `guardar_mangueira_suporte` (enrola no suporte alto)
28. `abrir_torneira_jardim_frente` (pinça gira a torneira)
29. `fechar_torneira_jardim_frente` (fecha e confere)
30. `encher_regador_torneira_frente` (segura o regador baixo)
31. `carregar_regador_varanda` (peso numa mão, corpo compensa)
32. `alimentar_gato_calcada` (agacha e põe a ração)
33. `acariciar_gato_varanda` (loop; palma acaricia o gato)
34. `por_agua_gato_tigela` (pousa a tigela com as duas mãos)
35. `chamar_gato_varanda` (pinça esfrega chamando o gato)
36. `pendurar_rede_varanda` (alcança alto e amarra a rede)
37. `desamarrar_rede_varanda` (pinça desata o nó alto)
38. `sentar_rede_varanda` (desce à rede; liga `sentado`)
39. `levantar_rede_varanda` (empurra e levanta; limpa `sentado`)
40. `balancar_rede_varanda_pe` (loop; palma balança a rede)
41. `pendurar_lanterna_varanda` (pinça alcança o gancho alto)
42. `acender_lanterna_varanda` (pinça aperta o botão)
43. `apagar_lanterna_varanda` (apaga e confere)
44. `limpar_mesa_varanda_pano` (loop; pano em círculo na mesa)
45. `arrumar_cadeira_varanda` (empurra a cadeira p/ lugar)

### Expressões novas (46–53), postura (54–61) e peças (62–67)
Tabela facial, intensidade de cena, taxa própria de
ataque/soltura, piscar ao trocar de emoção e corpo inteiro junto.

46. `contentamento` 47. `sossego` 48. `expectativa`
49. `cordialidade` 50. `atencao` 51. `receio`
52. `descontracao` 53. `apreco`
54. Contentamento: peito abre, braços abrem, raiz sobe
55. Sossego: ombros soltam, cabeça rola, raiz desce
56. Expectativa: tronco avança, cabeça p/ rua, raiz sobe
57. Cordialidade: tronco avança, mão estende cumprimentando
58. Atenção: cabeça vira escutando, mão sobe à orelha
59. Receio: tronco recua, mãos fecham no peito, raiz desce
60. Descontração: ombros soltam p/ trás, raiz desce
61. Apreço: tronco avança cuidando, mãos abertas
62. Segmentos da sobrancelha (atenção/receio só interno;
    expectativa/contentamento inteira; apreço/cordialidade interno)
63. Pálpebra inferior (contentamento/apreço sobem,
    descontração/sossego caem)
64. Pupila (expectativa/atenção/contentamento dilatam)
65. Lábio superior (contentamento/cordialidade sobem, receio aperta)
66. Lábio inferior (aperta/solta/treme por emoção nova)
67. Rotação da boca (expectativa/receio/contentamento/atenção)

### Gestos do diretor (68–75) e conversa (76–80)
68. `vem_varanda` 69. `traz_carta` 70. `olha_portao`
71. `chama_gato_gesto` 72. `senta_cadeira_gesto`
73. `rega_vaso_gesto` 74. `acende_lanterna_gesto`
75. `vem_calcada`
76. Sorteio novo: palmas desenham a mureta
77. Sorteio novo: dedo aponta o portão
78. Sorteio novo: mãos seguram a carta
79. Sorteio novo: palma acena contando
80. Cauda do sorteio rebalanceada: onda 12 de 0,3% p/ 0,15% e
    onda 13 entra com 0,15% (repertórios antigos intactos)

### Idle vivo novo (81–86) e assinatura 11 por personagem (87–93)
81. Sentado balança a cadeira da varanda
82. Em pé apoia na mureta e olha a rua
83. Sentado lê a carta, cabeça acompanha a linha
84. Em pé chama o gato esfregando os dedos
85. Sentado rede balança, pé empurra devagar
86. Em pé rega o vaso, pulso desenha o jato
87. Marley: episódio abre o portão e olha a rua
88. Amaric: episódio cotovelos na mureta, firme
89. Marquise: episódio rega o vaso imaginário
90. Josias: episódio mão na mureta, peso numa perna
91. Kaick: episódio acena pro vizinho e quica
92. Vizinha: episódio pendura a lanterna no gancho
93. Contaminado: episódio bate no portão, tronco torce

### Marcha por identidade 10 (94–97) e escada (98–101)
94. Bacia rola no passo por personagem
95. Ombros contrariam a bacia no passo
96. Cabeça balança no passo por personagem
97. Braço vivo andando (não pendurado)
98. Subindo: mão direita procura o corrimão
99. Subindo: cotovelo estica e braços abrem p/ apoio
100. Descendo: calcanhar alcança o degrau
101. Descendo: tronco gira, olhar no degrau, braços em equilíbrio

### Micro-tempo ao pegar objetos e emoção corporal (102–111)
102. Rede/lanterna/aceno: olhar lidera a mão
103. Rede/lanterna/aceno: pulso fino e olhar confere
104. Ritmo (regar/varrer/mangueira/mesa): pulso trabalha
105. Ritmo: cabeça acompanha a mão
106. Peso baixo (folhas/gato/tigela/regador): joelhos cedem
107. Peso baixo: raiz desce no contato
108. Carta/mureta/lanterna/gato: olhar confere o resultado
109. Cadeira/rede/mureta: tronco cede e assenta
110. Portão/vaso/saco/regador: peso transfere p/ pernas
111. Portão/vaso/saco/regador: raiz desce com a carga

### Conversa, escuta, risada e vida (112–117)
112. Tronco assenta no beat da fala
113. Cabeça contraria o beat da conversa
114. Escuta com a mão na orelha em episódio
115. Risada: cabeça cai e ombros sacodem nas rajadas
116. Sentado pé bate devagar na cadeira
117. Explorando olha p/ portão/varanda em episódio

### Mãos/dedos (118–129) e boca das animações (130–136)
118. Perfis de dedos das 45 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
119. Abrir envelope: direita alterna os dedos
120. Chave/luz/lanterna/torneira: pinça gira e solta
121. Vassoura/mangueira/regador/poda: garra pulsa no ritmo
122. Chamar/alimentar gato: pinça esfrega
123. Portão/vaso/rede/saco/regador: dedos apertam no peso
124. Mesa/gato/rede/portão: palmas alternam os dedos
125. Carta/mureta/aceno/cadeira: mão relaxa e abre com cuidado
126. Gesto do diretor novo com dedos (chama, pinça, garra, palma)
127. Idle novo com dedos (cadeira, mureta, carta, gato, rede, vaso)
128. Emoção nova na mão (fecha/tamborila/abre/relaxa)
129. Preensão base por grupo (garra/pinça/suave/palma/busca) e
     fechamento sequencial com soltura em ordem inversa
130. Correio/carta avança o lábio
131. Chamar gato/vizinho projeta o lábio
132. Envelope/carta/poda/saco apertam o lábio
133. Vaso/saco/rede/cadeira apertam a mandíbula
134. Mureta/cadeira/gato entreabrem a boca macia
135. Vassoura/mangueira/regador/mesa tremem o lábio no ritmo
136. Luz/lanterna seguram com o lábio; boca gira nas emoções

### Transições e flags (137–139)
137. `sentar_cadeira_varanda`/`sentar_rede_varanda` ligam `sentado`
138. `levantar_cadeira_varanda`/`levantar_rede_varanda` desligam
     `sentado` no início
139. `balancar_cadeira_varanda` já nasce sentado

### Rosto/corpo sem peças flutuando — `corpo_mint.gd` (140–153)
Ancoragem fina contida (0,1 mm), sem peça nova e sem enterrar a
leitura do rosto:

140. Globo ocular/íris recuados e achatados
141. Pupila/brilho recuados e achatados
142. Pálpebra/cílios/pálpebra inferior recuados e achatados
143. Fios da sobrancelha colados e achatados (escala z 0,075)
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
~3.024 + 156 = **~3.180 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("abrir_envelope_varanda")` etc. —
  nomes completos nos itens 1–45. Loops
  (`balancar_cadeira_varanda`, `regar_vaso_varanda`,
  `podar_folha_vaso`, `varrer_calcada_frente`,
  `lavar_calcada_mangueira`, `acariciar_gato_varanda`,
  `balancar_rede_varanda_pe`, `limpar_mesa_varanda_pano`);
  "segura" (`apoiar_cotovelos_mureta`, `olhar_rua_mureta`,
  `ler_carta_varanda`).
- Expressões: `definir_expressao("contentamento")` ou
  `gesto_pedido = "expr_contentamento"` (idem itens 46–53).
- Gestos do diretor: `gesto_pedido = "vem_varanda"` etc.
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
