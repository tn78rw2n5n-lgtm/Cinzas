# 50+ atualizações reais — casa + corpos + animações (2026-12-23)

Pedido: corrigir rostos e animações, pelo menos 50 atualizações reais, todas as pastas menos roteiro. Roteiro/falas intactos.

1. Animação: pé sem deslizar (apoio 61% do ciclo; deslize médio andar 33%→12%, correr 38%→14%) — QA numérico qa_animacao_real
2. Animação: sinais bacia/tronco/peso corrigidos (peso sobre pé de apoio) — QA sinais medidos
3. Animação: joelho por eventos (contato/carga/apoio/pré-balanço) — QA pose
4. Animação: compensação quadril×joelho no apoio — QA varredura tornozelo
5. Animação: tornozelo por fase (calcanhar/plano/ponta/dorsiflexão) — QA pose
6. Animação: quadril assimétrico + cadência recasada — QA
7. Animação: bob com peso 5,5cm andar/9,9cm correr + absorção — QA excursão
8. Animação: arrancada/parada sem salto (7,42→3,69 rad/s) — QA
9. Animação: mancar com apoio assimétrico — QA
10. Animação: braços cotovelo lidera, pulso atrasa, respiro correndo — QA
11. Animação: curva cabeça/pelve/raiz pra dentro, cabeça estabiliza — QA
12. Animação: keyframes Catmull-Rom sem pulso (comer mão 0,62→0,95 rad/s) — QA
13. Animação: forward-fill de quadros (abraço sem salto 12,3 rad/s) — QA
14. Animação: crossfade adaptativo sem teleporte (máx 5,20 rad/s) — QA
15. Animação: conversa por frases gestuais sem metrônomo (desvio 0,01→0,82s) — QA
16. Animação: idle 8 gestos sem repetição imediata — QA 90s
17. Animação: sentar/levantar sofá/mesa com apoio de mãos — QA ombro 0,42→0,61
18. Animação: cama senta borda/cotovelo/pernas juntas; levantar rola e empurra — QA transições
19. Animação: variação loop (olhar entre garfadas, celular, engolir, tapinha abraço) — QA
20. Animação: dedos por contexto (abraço/garfo/copo/celular/conversa) — QA
21. Animação: pesos postura em mola amortecida + pálpebra segue olhar — QA
22. Animação: escalada mistura 10%→30% (≤~7 rad/s) — QA 3 alturas
23. Player: peso frenagem/arco/mola virada — QA código
24. Player: pisada sincronizada com contato visível — QA fase_marcha
25. Rostos: olhos completos por personagem (íris/pupila/brilho/pálpebra/cílios/dobra) — captura Xvfb+QA peças
26. Rostos: landmarks calibrados 6–13mm (peças enterradas) — captura close
27. Rostos: sobrancelha espessura/taper/arco/cor por personagem — captura
28. Rostos: lábios nomeados cheios/finos por personagem, fala mexe lábio — QA peças
29. Rostos: barba/cavanhaque máscara shader por personagem c/ grisalho — captura
30. Rostos: cabelo cap volume/cacheado/mechas, Marquise comprido gradiente — captura
31. Pele: tons aprofundados, variação apertada, rubor bochecha — captura
32. Luz rosto: fill faixa rosto + rim quente + specular — captura
33. Normal map ligado com tangentes cacheadas — QA montagem
34. Morphs nariz/maçãs/pescoço/orelha/testa/mandíbula — QA elenco
35. Mãos menores dedos×0,86 palma×0,93 — captura/QA
36. Gola/manga/colar/óculos torus orientação certa — captura
37. Roupa/altura por identidade (Marley 1,90 Kaick 1,75) — QA
38. Bug cache barba corrigido — QA cache distinto
39. Conversor Mint: mão taper/pescoço anti-serrilha/manga reta/costeleta/landmarks — py_compile (vale próxima regeneração)
40. Casa: cor autoral cenas restaurada (armário/cama não branco) — captura antes/depois
41. Casa: piso cerâmica sem salpico — captura
42. Casa: madeira sem salpico — captura
43. Casa: teto/forro UV larga+sanca — parse/QA (captura final pendente)
44. Casa: objeto rosa sofá eliminado, almofadas/manta/tapete tons certos — QA scan rosa=0
45. Casa: almofadas recuadas fora zona sentar — captura
46. Casa: tapete duplo removido — captura
47. Casa: porta frente completa batente/maçaneta/olho mágico/colisão — QA/captura
48. Casa: janelas frente caixilho/peitoril/feixe rua — captura
49. Casa: cortina prega/barra/voil — captura
50. Casa: mesa cabeceira fora escrivaninha, abajur/copo/despertador — QA posição
51. Casa: abajur escrivaninha sem duplicado — captura
52. Casa: cama dois travesseiros/lençol/colcha limites — captura
53. Casa: roupa cadeira jeans/tênis/cabideiro — captura
54. Casa: cozinha azulejo/filtro barro/térmica/copos/chita/torneira única — captura
55. Casa: mesa posta jarra suco/pratos/talheres/panela/frango — captura
56. Casa: banheiro/corredor porta/toalha/chinelos/tapete — captura
57. Casa: rodapés partidos nos vãos — captura
58. Casa: janelas laterais basculantes cozinha/quarto — captura
59. Casa: luz quente respiro reduzido, fontes reais — captura
60. Casa: colisões móveis antes 51/depois 60 — QA eras
61. Casa: exterior caminho/canteiros/capacho/número/portão grade/torneira — captura
62. Casa: interruptores/tomadas/livro páginas — captura/QA
63. Áudio: geladeira+relógio nos loops casa — QA RMS/pico
64. Áudio: 4 emissores casa localizados ligados no mundo — QA loops
65. Áudio: oclusão parede TV abafada — QA raycast
66. Áudio: ducking hold/rampa dB sem pumping — QA
67. Áudio: ducking pool espacial idem — QA
68. Áudio: reverb interior bus compartilhado + definir_interior ligado gameplay — QA bus
69. Áudio: passos tapete/cerâmica/piso refeitos + player mapeia superfície — QA RMS/cauda
70. Áudio: louça/porta casa one-shots pré-aquecidos — QA variantes
71. Câmera: transição cutscene sem deslizar parede — QA corte 0,6m
72. Câmera: arraste ignorado em cutscene — QA yaw
73. Performance: varredura esfera economizada espaço livre — QA 147 evitadas
74. Performance: otimização pula tick parado — QA avaliações evitadas
75. Performance: config sem _process manual + volume taper — QA
76. HUD: legenda encolhe pra fala (336 vs 947px) — QA medida
77. Tecido respira idle + save recusa NaN/Inf/gigante — QA roundtrip

QA integração: qa_animacao_real 29 PASS/0 FAIL; menu 17/17; audio 3/3; playthrough ajudar 60/60; zero SCRIPT ERROR (erros mesh dummy headless são artefato). Capturas casa/rostos antes/depois conferidas pelas frentes. Limites: semelhança fina aproximação modelo genérico; cabelo calota com forma, não fios; mãos ponto fraco; FPS/calor/visual só iPhone 13.
