# Onda 4 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação (frente maior). Arquivos de jogo mexidos:
`scripts/personagem.gd` (camadas `_camada_24h4`, `_dedos_24h4`,
`_pecas_24h4`, `_anims_24h4`, gestos/idle/conversa novos,
assinatura 2 e marcha por identidade) e `scripts/corpo_mint.gd`
(peças do rosto recuadas mais um passo). QA novo
`docs/ferramentas/qa_24h_animacao4.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não foram tocados por esta
frente. Nada foi publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Antes | Depois |
|---|---|---|
| `qa_24h_animacao4` (novo) | 189 pass / 1 fail | **190 pass / 0 fail** |
| `qa_24h_animacao3` (onda 3) | 170/170 | 170/170 |
| `qa_24h_animacao2` (onda 2) | 124/124 | 124/124 |
| `qa_24h_animacao` (onda 1) | 70/70 | 70/70 |
| `qa_24h_rostos` | 17/17 | 17/17 |
| `qa_24h_mixamo` | 64/64 | 64/64 |
| `qa_24h_cutscenes` | 99/99 | 99/99 |
| `qa_playthrough --cenario=menu` | 17/17 | 17/17 |

Zero `SCRIPT ERROR` em todos. A falha inicial era o episódio do
Kaick (variação do pulso 0,130 vs 0,122 do Amaric): balanço do
braço/tamborilar reforçados no código e QA re-rodado verde
(190/190). Capturas em `~/workspace/cinzas-capturas-24h-animacao4/`:
17 PNG persistiram em disco e foram inspecionados (render por
software é lento; a rodada completa de 24 não coube no timeout)
— elenco frente e perfil, close das 8 expressões novas,
`abrir_cortina`, `ajoelhar` e `segurar_rosto_outro` em 2 tempos
e `tamborilar_mesa`. Na captura, `abrir_cortina` abria os
braços demais: ombros corrigidos para adução e QA re-rodado
verde (190/190). O close de expressão ainda mostra o limite
conhecido do rosto (pupila/sobrancelha como bits no close,
igual à captura da onda 3 — não é regressão desta onda) e o
flap de calça/rasgo de malha no braço já existia nas capturas
anteriores. Harness por software não substitui o teste no
iPhone 13.

Métricas medidas no QA novo:

- **Assinatura idle 2** (episódio disparado, olhar travado):
  tronco máximo Josias 0,298 (apoia nos joelhos) vs Amaric
  −0,020; mão esquerda máxima Marquise 1,67 m (prende o cabelo)
  vs Vizinha 1,25 m; variação da raiz Kaick 0,037 m (quica/
  tamborila) vs Amaric 0,011 m.
- **Marcha por identidade** (andando a 1,4): variação z do
  pulso direito Kaick 0,556 m vs Josias 0,215 m e Amaric
  0,270 m — braço amplo do Kaick, curto do Josias, contido do
  Amaric, sem trocar a passada.
- **Mãos**: verificar pulso com indicador estendido (flexão do
  indicador 0,043 vs anelar 0,238 rad); tamborilar alterna os
  dedos em sequência (variação 0,141 rad); esfregar os braços
  alterna as mãos (0,156 rad); puxar pessoa desce a raiz a
  −0,194 m com joelho a 1,09 rad (peso no corpo); ajoelhar
  desce a raiz a −0,480 m.
- **Escuta**: mão no queixo em episódio sobe o pulso a 1,73 m
  (Marley 1,90 m) sem competir com quem fala.
- **Rosto ancorado**: ponte dos óculos dz 0,0000 m; fio da
  sobrancelha z −0,0066 m e escala z 0,21; lábio superior
  z −0,0087 m; pálpebra z 0,0099 m; costeleta x 0,061 m;
  cabelo comprido lateral da Marquise x máx. 0,089 m.

## Lista numerada — 149 itens reais verificados

### Animações novas chamáveis por `tocar_animacao(nome)` (1–42)
Cada uma com antecipação/contato/assentamento; loops fecham no
primeiro quadro, "segura" mantém a pose final. QA: registrada +
desvio de movimento + dedos mexendo, nas 42.

1. `abrir_cortina` (puxa a folha, olha fora)
2. `fechar_cortina` (fecha e alisa o tecido)
3. `arrumar_cama` (loop; estica e alisa o lençol)
4. `limpar_janela` (loop; círculos no vidro)
5. `abrir_geladeira` (puxa a porta, recua, olha dentro)
6. `fechar_geladeira` (empurra e confere o fecho)
7. `acender_fogao` (gira o botão com pinça, confere a chama)
8. `cortar_pao` (loop; serra com a outra mão segurando)
9. `passar_cafe` (loop; despeja em círculos no coador)
10. `abrir_garrafa` (segura o corpo, gira a tampa)
11. `fechar_garrafa` (rosqueia e confere)
12. `sentar_cama_beira` (mãos no colchão; liga `sentado`)
13. `levantar_cama_beira` (inclina, empurra; limpa `sentado`)
14. `ajoelhar` (segura; desce com apoio das mãos)
15. `levantar_ajoelhado` (empurra no joelho e sobe)
16. `encostar_parede` (segura; ombro na parede, perna cruzada)
17. `sair_parede` (desencosta e retoma a postura)
18. `esfregar_bracos_frio` (loop; braços cruzados esfregando)
19. `aquecer_maos_sopro` (loop; mãos em concha, sopra)
20. `enxugar_rosto` (loop; palmas varrem o rosto)
21. `assoar_nariz` (lenço nas duas mãos, pico no meio)
22. `tossir_cotovelo` (vira o rosto e tosse no cotovelo)
23. `tamborilar_mesa` (loop sentado; dedos em sequência)
24. `cruzar_pernas_sentado` (segura; perna sobre a outra)
25. `descruzar_pernas` (desfaz e volta aos pés no chão)
26. `apoiar_queixo_mesa` (loop sentado; queixo na mão)
27. `espreguicar_sentado` (braços sobem, tronco arqueia)
28. `segurar_volante` (loop sentado; corrige a direção)
29. `trocar_marcha` (mão na alavanca, pé na embreagem)
30. `olhar_retrovisor` (mão ajusta, cabeça confere)
31. `oferecer_mao_ajuda` (segura; mão estendida p/ levantar)
32. `puxar_pessoa_chao` (duas mãos, peso p/ trás, abraça)
33. `verificar_pulso` (segura; indicador/médio apalpam)
34. `fazer_curativo` (loop; enrola e aperta a atadura)
35. `sintonizar_radio` (loop; pinça gira, orelha escuta)
36. `escrever_caderno` (loop; escreve e volta a linha)
37. `costurar` (loop sentado; agulha entra e puxa o fio)
38. `beijar_testa` (segura os ombros, beija, confere)
39. `segurar_rosto_outro` (segura; palmas no rosto do outro)
40. `enxugar_lagrima_outro` (polegar varre a bochecha)
41. `verificar_febre` (segura; palma na testa do outro)
42. `cobrir_outro_cobertor` (estica o cobertor e alisa)

### Expressões novas (43–50), postura (51–58) e peças (59–64)
Tabela facial, intensidade de cena, piscar ao trocar de emoção
e corpo inteiro acompanhando.

43. `saudade` 44. `desamparo` 45. `teimosia` 46. `impaciencia`
47. `duvida` 48. `confianca` 49. `sono` 50. `frio`
51. Saudade: tronco inclina, mão vem ao peito, olhar longe
52. Desamparo: tronco curva, ombros caem, raiz desce
53. Teimosia: braços cruzam, queixo firme, cabeça nega leve
54. Impaciência: tamborila, cabeça varre, peso troca de lado
55. Dúvida: mão no queixo, cabeça inclina de lado
56. Confiança: peito abre, ombros soltam, raiz sobe um tico
57. Sono: cabeça pesca em episódios, ombros caem
58. Frio: encolhe tremendo, braços cruzam apertando
59. Segmentos da sobrancelha por emoção nova (dúvida levanta
    mais um lado)
60. Pálpebra inferior (confiança/saudade sobem,
    desamparo/sono caem)
61. Pupila (dúvida/impaciência dilatam, sono contrai)
62. Lábio superior (confiança/saudade sobem, teimosia aperta)
63. Lábio inferior (teimosia/impaciência apertam, frio treme)
64. Rotação da boca (dúvida/teimosia/impaciência/confiança)

### Gestos do diretor (65–72) e conversa (73–76)
65. `vem_comigo` 66. `fica_aqui` 67. `abaixa_ai`
68. `levanta_ai` 69. `olha_pra_mim` 70. `deixa_comigo`
71. `confia_em_mim` 72. `sai_da_frente`
73. Sorteio novo: mão no queixo pensando conversando
74. Sorteio novo: palma p/ si ("eu")
75. Sorteio novo: dedo levantado ("pera aí")
76. Sorteio novo: palmas espalmadas p/ fora ("calma, ouve")

### Idle vivo novo (77–82) e assinatura 2 por personagem (83–89)
77. Sentado cruza os tornozelos e balança a ponta do pé
78. Sentado cabeça apoia na mão lateral (braço do sofá)
79. Ajeitar a barra da camisa/blusa com as duas mãos
80. Girar os ombros um de cada vez p/ soltar a tensão
81. Mão no bolso e outra no queixo, peso numa perna
82. Sentado esfrega os joelhos (frio/cansaço)
83. Marley: episódio cruza os braços, peso p/ a direita
84. Amaric: episódio mãos na cintura, peito abre
85. Marquise: episódio prende o cabelo p/ trás
86. Josias: episódio apoia as mãos nos joelhos, inclinado
87. Kaick: episódio tamborila na coxa e balança os braços
88. Vizinha: episódio segura o cotovelo e ajeita o coque
89. Contaminado: episódio coça o antebraço, cabeça cai e volta

### Marcha por identidade (90–93)
90. Balanço de braço por personagem (Kaick amplo 0,556 m de
    variação do pulso, Josias curto 0,215 m, Amaric contido)
91. Cotovelo acompanha o balanço (fecha quando o braço vem)
92. Cabeça na marcha por personagem (Kaick varre, Josias baixa)
93. Tronco gira contra o balanço do braço

### Micro-tempo ao pegar objetos e emoção corporal (94–103)
94. Cortina/geladeira/janela: olhar lidera a mão e confere
95. Peça fina (fogão/garrafa/rádio/escrita/costura/curativo/
    pulso): cabeça aproxima, pulso gira no contato
96. Peso/tecido (cama/cobertor/puxar pessoa): joelhos e tronco
    cedem no contato
97. Cozinha (pão/café): cabeça acompanha a mão em vaivém
98. Esfregar braços: ombros fecham e tronco encolhe no frio
99. Aquecer mãos: tronco/cabeça vêm no sopro, ombros fecham
100. Assoar/tossir/enxugar: tronco e cabeça dobram no pico
101. Ternura (beijar/segurar rosto/lágrima/febre/mão de
     ajuda): tronco vem perto e confere a reação
102. Contato com móvel/parede (beira/ajoelhar/parede): tronco
     cede e olhar confere
103. Sentado (mesa/pernas/queixo/volante): peso transfere

### Conversa, escuta, risada e vida (104–109)
104. Beat da sílaba alterna o ombro que acompanha
105. Cabeça da conversa inclina com o beat e a ênfase
106. Escuta com mão no queixo em episódios
107. Risada: mão vai à barriga nas rajadas fortes
108. Sentado troca o apoio e estica uma perna
109. Explorando para e olha p/ trás por cima do ombro

### Mãos/dedos (110–120) e boca das animações (121–128)
110. Perfis de dedos das 42 animações novas (sequencial,
     polegar em oposição, abertura some ao fechar)
111. Tamborilar: dedos batem em sequência na mesa (0,141 rad)
112. Esfregar/alizar: dedos alternam entre as mãos (0,156 rad)
113. Cortar pão: dedos apertam no vai da serra
114. Pinça gira/aperta (fogão, rádio, garrafa, costura,
     curativo, escrita)
115. Segurar rosto: dedos aliviam em ondas na palma
116. Puxar pessoa: dedos apertam mais no contato (peso)
117. Verificar pulso: indicador/médio estendidos apalpando
118. Gesto do diretor novo com dedos (vem comigo, fica aqui,
     abaixa/levanta, olha pra mim, confia)
119. Idle novo com dedos (barra, bolso/queixo, joelhos)
120. Emoção nova na mão (teimosia fecha, impaciência
     tamborila, frio treme, confiança/sono abrem)
121. Aquecer mãos abre e avança o lábio no sopro
122. Assoar abre a mandíbula no pico
123. Tossir pulsa a mandíbula
124. Beijar testa faz bico no contato
125. Espreguiçar sentado abre a mandíbula
126. Curativo/costura/escrita apertam o lábio (concentração)
127. Enxugar lágrima/segurar rosto tremem o lábio contido
128. Cortar pão/passar café varrem o lábio de lado

### Transições e flags (129–131)
129. `sentar_cama_beira` liga `sentado` no fim
130. `levantar_cama_beira`/`levantar_ajoelhado` desligam
131. Animações de mesa/carro/costura já nascem sentadas
     (`tamborilar_mesa`, `segurar_volante`, `costurar` etc.)

### Rosto sem peças flutuando — `corpo_mint.gd` (132–146)
132. Cap do cabelo: borda recolhe mais p/ a cabeça
133. Pálpebra recuada e achatada
134. Cílios recuados e achatados
135. Pálpebra inferior recuada e achatada
136. Fios da sobrancelha colados (z menor)
137. Fios da sobrancelha achatados (escala z 0,24 → 0,21)
138. Lábio superior colado e achatado
139. Lábio inferior colado e achatado
140. Linha da boca recuada
141. Costeleta junto à cabeça (x, z e escala z menores)
142. Cabelo comprido das costas mais perto do corpo
143. Cabelo comprido lateral ancorado (x 0,088 → 0,085)
144. Coque ancorado e achatado
145. Aro/ponte dos óculos recuados p/ o rosto (dz 0,0000)
146. Haste dos óculos mais curta e junto à cabeça

### Integração dos nomes novos (147–149)
147. Expressões novas aceitas por `definir_expressao` e pelo
     canal do diretor `expr_<nome>` com intensidade de cena
148. Gestos novos aceitos por `gesto_pedido` com duração
     própria e crossfade do gesto anterior
149. Animações novas registradas em `animacoes_disponiveis()`/
     `info_animacao(nome)` pelo mesmo `tocar_animacao`

## Contagem

**149 itens** nesta onda. Acumulado honesto da operação:
~708 + 149 = **~857 / 3.500**.

## Como o diretor/gameplay chama (integração)

- Animações: `tocar_animacao("abrir_cortina")` etc. — nomes
  completos nos itens 1–42. Loops (`arrumar_cama`,
  `limpar_janela`, `cortar_pao`, `passar_cafe`,
  `esfregar_bracos_frio`, `aquecer_maos_sopro`, `enxugar_rosto`,
  `tamborilar_mesa`, `apoiar_queixo_mesa`, `segurar_volante`,
  `fazer_curativo`, `sintonizar_radio`, `escrever_caderno`,
  `costurar`) rodam até `parar_animacao()`; "segura"
  (`ajoelhar`, `encostar_parede`, `cruzar_pernas_sentado`,
  `oferecer_mao_ajuda`, `verificar_pulso`,
  `segurar_rosto_outro`, `verificar_febre`) mantém a pose
  final até parar ou tocar outra.
- Expressões: `definir_expressao("saudade", 0.85)` ou pelo
  canal que o diretor já usa, `gesto_pedido = "expr_saudade"`
  (idem `desamparo`, `teimosia`, `impaciencia`, `duvida`,
  `confianca`, `sono`, `frio`).
- Gestos: `gesto_pedido = "vem_comigo"` (idem `fica_aqui`,
  `abaixa_ai`, `levanta_ai`, `olha_pra_mim`, `deixa_comigo`,
  `confia_em_mim`, `sai_da_frente`).
- Idle 27–32, assinatura 2, marcha por identidade, conversa/
  escuta/risada e emoção no corpo são automáticos (sem chamada
  nova): entram no idle/conversa/marcha que já existem.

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
  com forma, não fios. As peças foram recuadas mais um passo,
  mas quem confirma se lê "gente de verdade" é o print no
  iPhone.
- Assinatura 2 é episódio/postura, não troca o esqueleto: em
  close longo o repertório ainda repete, só repete menos.
- QA numérico e captura de harness não são o veredito: FPS,
  calor e qualidade percebida só o iPhone 13 do Pietro
  confirma. Nada aqui promete salto visual garantido.
