# Atualizações 24h — Onda 3 casa/rua/física (2026-12-23)

Aprofundamento das ondas 1–2 (`atualizacoes-24h-casa.md`,
`atualizacoes-24h-casa2.md`): 3 texturas CC0 novas, marquise de
telha da varanda, móveis de parede com física nos cômodos que ainda
tinham parede vazia, 2º andar/sacada com acabamento, quintal e
garagem com respiro, rua viva com banco/canteiros/banca/pombos e
noite azul reforçada. Só `scripts/mundo.gd` +
`assets/texturas_cc0/*.b64.txt` (texto) + este documento. Roteiro/
falas intactos; âncoras preservadas (spawn `(0, 0.1, -11)`, mesa
`(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`); continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Texturas CC0 novas (fonte e licença)
1. Pesquisa e download via API oficial do Poly Haven
   (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
   9 mapas 1k antes de reduzir para 512×512 JPEG q82
   (~441 KB de JPG; no repo só os `.b64.txt`, ~588 KB de texto —
   o loader decodifica igual às ondas anteriores, provado no QA
   rodando sem os `.jpg`).
2. `telha_barro_{diff,nor,rough}.jpg.b64.txt` ← "Clay Roof Tiles",
   Amal Kumar, polyhaven.com/a/clay_roof_tiles, CC0 1.0.
3. `tijolo_vermelho_{diff,nor,rough}.jpg.b64.txt` ← "Red Brick 03",
   Rob Tuytel, polyhaven.com/a/red_brick_03, CC0 1.0.
4. `grama_quintal_{diff,nor,rough}.jpg.b64.txt` ← "Grass Ground",
   Charlotte Baglioni, polyhaven.com/a/grass_ground, CC0 1.0.
5. Tijolo fotográfico nos muros do fundo do lote (2 trechos,
   aplicação por rótulo com UV pela dimensão real).
6. Azulejo CC0 (onda 2) no piso da cozinha; concreto CC0 no piso
   do Mercado Ultra, na laje caída da casa, nas paredes da vala
   e na laje do beco — 8 superfícies trocadas nesta passada
   (contagem do harness), materiais em cache.
7. Telha de barro em 3 placas inclinadas da marquise da varanda
   (item 11) — a vista do café na sacada vê telha, não laje lisa.
8. Tijolo no rodapé da fachada (2 trechos), nos pilares do portão
   e na borda dos canteiros da calçada norte.
9. Grama fotográfica em 6 placas do quintal (fora do caminho de
   placas de concreto) e nos 3 canteiros de árvore da rua.
10. Madeira CC0 (onda 1) nos baús, estantes, peitoril da janela
    ampla, corrimão da sacada, banco de jardim, banco da calçada
    norte, armário da garagem e soleiras; azulejo na bica do
    quintal; plaster nos pilares da marquise; concreto nas
    rampas de meio-fio.

### Casa térrea espaçosa (parede vazia ganha uso, rota livre)
11. Marquise da varanda: 3 placas de telha inclinadas + calha e
    condutor, alta (y≈2,98) e sem colisão no caminho.
12. Pilares da marquise em plaster CC0 com capitel e colisão,
    fora da diagonal portão→porta e da rota do quintal.
13. Baú de madeira na parede oeste da sala (sul da leitura), com
    manta e livro e colisão própria.
14. Estante baixa no fundo do hall da escada (parede leste, sob o
    segundo lance) com 6 livros e caixa; colisão sem estreitar o
    bolso de entrada da escada.
15. Quadro no fundo do hall da escada.
16. Luz azul curta da janela da frente da ala no hall térreo
    (3,6 m, sem sombra) — noite azul, não banho quente.
17. Soleiras de madeira CC0 em 3 portas (hall, quarto superior,
    garagem), rentes ao piso, sem degrau novo.
18. Banco alto da cozinha encostado na parede sul, com colisão,
    e fruteira com 5 frutas ao lado.
19. Espelho do banheiro com luz fria curta de prático (2,6 m).
20. Prateleira alta no quarto do Marley com 4 objetos.
21. Quadro sobre a cabeceira do quarto dos pais.
22. Caixa de brinquedos com bola no canto sul do quarto 3, com
    colisão, fora das rotas das portas e da garagem.
23. Corredor sul: 2 quadros de família e rodapé de acabamento.
24. Luz azul curta da janela da frente reforçando a sala
    (referência casa do Joel: azul manda, prático é pontual).

### 2º andar e sacada
25. Baú do estar superior na parede oeste (entre leitura e
    planta), com manta, livro e colisão — QA empurrou e bloqueou.
26. Estante baixa na parede leste do estar com 5 livros e
    colisão. A primeira posição (junto à saída da escada) selava
    o vão para a cápsula — o QA pegou, foi movida para o norte
    da planta da chegada e a rota escada→janela voltou a passar.
27. Luminária de arco da leitura superior com prático quente
    curto (3,0 m, sem sombra).
28. Cortinas laterais pregueadas da janela ampla (centro livre:
    a vista do café continua aberta).
29. Peitoril de madeira CC0 da janela ampla com 2 vasos de ervas.
30. Corrimão de madeira CC0 sobre a grade da sacada + 7 postes.
31. Jardim vertical (treliça + 8 plantas) na parede da sacada.
32. Tapete da sacada e 2 almofadas de chão baixas, sem travar a
    passagem para a xícara.
33. Luz azul de lua sobre a sacada (6,5 m, sem sombra).
34. Escrivaninha do quarto superior com livro e colisão (parede
    leste, longe da porta e da cama).
35. Espelho de corpo inteiro na divisória do quarto superior.
36. Corrimão da parede leste da escada nos dois lances.
37. Quadro no patamar da escada (parede leste).
38. Planta da chegada do 2º andar com colisão no canto leste.
39. Continuidade no depois: baú quebrado no estar superior e
    corrimão caído na sacada.

### Quintal e garagem
40. Grama CC0 nas 6 placas do quintal (item 9) com respiro em
    volta do caminho de placas da onda 2.
41. Rodapé de tijolo na fachada e pilares de tijolo do portão
    com esfera de acabamento.
42. Bica de azulejo CC0 na parede da frente com torneira e
    tanque de pedra com colisão.
43. Banco de jardim de madeira CC0 no leste do quintal, com
    colisão — QA empurrou e bloqueou.
44. Pergolado sobre o banco oeste do quintal com trepadeira.
45. Luz azul de lua sobre o quintal (7,0 m, sem sombra).
46. Armário alto de madeira CC0 na parede sul da garagem, com
    colisão, fora da faixa norte até a bancada.
47. Escada de alumínio encostada na parede oeste da garagem
    (6 degraus) com colisão fina, longe da faixa de passagem.
48. Demarcação amarela e tapete de borracha no piso da garagem
    junto à bancada.
49. Continuidade no depois: banco do quintal quebrado, grama
    seca e placa de telha caída no quintal.

### Rua viva à noite
50. Banco da calçada norte em madeira CC0 com encosto e colisão,
    fora da faixa de passeio (a vizinha da onda 2 passa livre).
51. Três canteiros de árvore da calçada norte (grama CC0, borda
    de tijolo, arbustos) com colisão baixa.
52. Lixeira da rua com tampa e colisão na calçada norte.
53. Segundo poste azul a oeste (9,5 m, sem sombra) — a rua
    continua azulada dos dois lados da casa.
54. Onze tachões refletivos emissivos no eixo da Josino.
55. Paraciclo em U na calçada sul, a leste da rota das crianças,
    com colisão.
56. Banca de jornal da calçada norte com toldo, 6 revistas
    coloridas e colisão.
57. Vizinha regando as plantas da casa oeste (rotina curta de
    passeio, ida e volta na frente da casa vizinha).
58. Três pombos bicando e andando em passinhos na calçada norte
    (animação medida no QA em tempo real).
59. Fio com 13 lâmpadas quentes entre postes da rua (emissivo
    que respira devagar no update).
60. Três poças com reflexo azul no asfalto (planos translúcidos,
    sem colisão).
61. Carro estacionado na faixa norte (modelo do kit, com
    colisão), além do tráfego em movimento das ondas anteriores.
62. Rampas de meio-fio em concreto CC0 dos dois lados da rua
    (2 pares, inclinação suave, sem colisão nova).
63. Continuidade no depois: banco da calçada quebrado, lixeira
    tombada e canteiro seco na rua.

### Os 10 objetos, luz e otimização
64. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10) — nenhum objeto novo
    entrou no grupo de inspeção.
65. Só 7 luzes novas, todas curtas e sem sombra (hall azul,
    espelho do banheiro, sala azul, arco da leitura, lua da
    sacada, lua do quintal, poste azul oeste); o azul manda na
    noite, os quentes são práticos pontuais.
66. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) com faixa de visibilidade;
    21 colisões novas nomeadas, todas fora das rotas do QA.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness, Godot 4.3 headless para
física e Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9,
analógico 0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`.
Baseline antes da onda (mesmo harness, sem a onda 3): rota da
escada, sacada, quarto superior, mesa, quintal, portão, garagem
e calçada sul PASS; 10 inspecionáveis; nós na caixa da casa
2075, meshes visíveis 276.

- **QA onda 3: 18/18 PASS** — inspecionáveis 10/10; rota
  sala→hall→escada→patamar→topo→estar→janela (2,59 m da janela
  ampla) e sacada alcançável; grades laterais da sacada não
  caem (oeste/leste, empurrão de 3 s); quarto superior; mesa de
  jantar bloqueia; quintal alcançável; portão fechado bloqueia;
  garagem até a bancada (1,13 m); calçada sul e calçada norte
  andáveis; superfícies CC0 novas = 8; baú do estar superior,
  estante do hall e banco de jardim bloqueiam (empurrão de 3 s);
  pombos se movem (medido em tempo real).
- **Regressões pegas e corrigidas no caminho**: a estante baixa
  do estar superior selava a saída da escada (item 26) e a rota
  da calçada norte do harness mirava num poste antigo (x=2) —
  rota ajustada pelo desvio real, sem mexer no poste.
- **Contagens**: nós na caixa da casa 2075 → 2150; meshes
  visíveis 276 → 289 (detalhe fundido, draws novos contáveis);
  colisões novas 21; luzes novas 7; superfícies CC0 por rótulo
  8 nesta onda (46 somando a onda 2).
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa3/`:
  sala/leitura, hall/escada, estar superior, vista da janela do
  café, sacada para a rua, quarto superior, quintal, garagem,
  rua viva, fachada à noite, cozinha/mesa e escritório superior.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo o
  teste no aparelho. Física e capturas são da VM (llvmpipe), com
  a VM sob carga de outras frentes (`montar()` mediu 19–27 s nas
  rodadas desta onda contra 7,6 s do baseline em VM livre —
  número contaminado, não é medição do aparelho nem prova de
  regressão; meshes/nós são a conta confiável aqui).
- Texturas novas também a 512 px e só em `.b64.txt` no repo
  (~588 KB de texto): telha/tijolo/grama de perto são
  aproximação fotográfica, não 1k/2k. Sem import no Xogot o
  loader decodifica o base64 (o `load()` do `.jpg` ausente só
  imprime erro no log, como já acontecia nas ondas 1–2).
- A marquise da varanda não tem colisão (é alta, y≈2,98): quem
  pular da sacada atravessa a placa visualmente — a grade da
  sacada continua bloqueando a queda, então é caso raro.
- Os pombos andam em trajetória senoidal fixa na calçada (não é
  IA nem fogem do jogador); a vizinha regando usa a rotina de
  passeio existente, sem regador na mão.
- O carro estacionado novo fica na faixa norte (x=19,5); o
  tráfego em movimento das ondas anteriores não desvia dele —
  visual a conferir no aparelho.
- O quintal continua sendo só o da frente e a garagem segue
  estreita com o carro dentro (faixa norte é o caminho), como
  registrado nas ondas 1–2.
