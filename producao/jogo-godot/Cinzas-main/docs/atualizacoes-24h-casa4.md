# Atualizações 24h — Onda 4 casa/rua/física (2026-12-23)

Aprofundamento das ondas 1–3 (`atualizacoes-24h-casa.md`,
`atualizacoes-24h-casa2.md`, `atualizacoes-24h-casa3.md`): 3
texturas CC0 novas, móveis de parede com física nos cômodos que
ainda tinham parede vazia, 2º andar/sacada com acabamento,
quintal e garagem com respiro, rua viva com ponto de ônibus,
carrinho de pipoca, árvores nos canteiros e vizinhos novos, e
noite azul reforçada. Só `scripts/mundo.gd` +
`assets/texturas_cc0/*.b64.txt` (texto) + este documento.
Roteiro/falas intactos; âncoras preservadas (spawn `(0, 0.1,
-11)`, mesa `(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`);
continuam exatamente 10 inspecionáveis. Nada foi publicado por
esta frente.

## Lista numerada (só mudança real, verificada)

### Texturas CC0 novas (fonte e licença)
1. Pesquisa e download via API oficial do Poly Haven
   (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
   9 mapas 1k antes de reduzir para 512×512 JPEG q82
   (~303 KB de JPG; no repo só os `.b64.txt`, ~410 KB de texto —
   o loader decodifica igual às ondas anteriores, provado no QA
   rodando sem nenhum `.jpg` na cópia isolada).
2. `pedra_calcada_{diff,nor,rough}.jpg.b64.txt` ← "Cobblestone
   Pavement", Charlotte Baglioni,
   polyhaven.com/a/cobblestone_pavement, CC0 1.0.
3. `granito_bancada_{diff,nor,rough}.jpg.b64.txt` ← "Granite
   Tile", Charlotte Baglioni, polyhaven.com/a/granite_tile,
   CC0 1.0.
4. `tapete_tecido_{diff,nor,rough}.jpg.b64.txt` ← "Dirty
   Carpet", Rohit Seervi, polyhaven.com/a/dirty_carpet, CC0 1.0.
5. Pedra fotográfica nos 3 pilares da sacada e no muro da
   frente do lote (aplicação por rótulo com UV pela dimensão
   real); granito no peitoril da janela da frente — 5
   superfícies trocadas nesta passada (contagem do harness),
   materiais em cache.
6. Pedra em faixa da varanda (3 placas), nas 3 placas do
   caminho lateral leste do quintal e no trecho de calçada sul
   em frente à casa, tudo rente ao piso, sem degrau novo.
7. Granito no tampo do carrinho da cozinha, na soleira da
   garagem e na soleira do portão.
8. Tecido de tapete CC0 na sala da TV, no quarto dos pais, na
   passadeira do corredor sul, no estar superior e no quarto
   superior (sobre os tapetes existentes, rentes) e na
   cabeceira estofada do quarto superior.
9. Madeira CC0 (onda 1) nas estantes/sapateira/arquivo/banco do
   ponto novos; tijolo CC0 (onda 3) na floreira do quintal e
   nas jardineiras da calçada sul; telha CC0 (onda 3) na
   cobertura do ponto de ônibus.

### Casa térrea espaçosa (parede vazia ganha uso, rota livre)
10. Estante alta no quarto do Marley (parede oeste) com 6
    livros, troféu e caixa, com colisão — QA empurrou e
    bloqueou.
11. Sapateira da entrada na parede da frente da sala com 3
    pares de sapato e colisão, fora da rota do hall.
12. Quadro grande na parede da frente da sala.
13. Planta alta no canto sudeste da sala com colisão.
14. Carrinho auxiliar da cozinha na parede leste com tampo de
    granito CC0, 3 potes e colisão, longe da mesa.
15. Prateleira de temperos na parede sul da cozinha (6 potes).
16. Toalheiro com 2 toalhas na parede sul do banheiro.
17. Quadro na parede oeste do quarto dos pais.
18. Estante de brinquedos/livros no quarto 3 (parede leste)
    com colisão, longe da porta da garagem.
19. Espelho de corpo inteiro no hall térreo (parede oeste).
20. Fita antiderrapante escura no focinho dos 18 degraus da
    escada nova (duas eras, rente ao degrau).
21. Rodapé de acabamento na sala (oeste e frente).

### 2º andar e sacada
22. Estante alta do estar superior na parede oeste (entre a
    planta e o baú da onda 3) com 6 livros, vaso e colisão —
    QA empurrou e bloqueou.
23. Estante baixa na divisória do estar superior com 5 livros
    e colisão. A primeira posição (x=-0,7) selava o vão da
    porta do quarto superior para a cápsula — o QA pegou, foi
    movida para oeste (x=-1,15) e a rota voltou a passar.
24. Arquivo baixo do escritório na parede norte (leste da
    janela ampla) com 4 pastas e colisão, fora da rota do café.
25. Quadro na parede oeste do estar superior.
26. Luz azul curta do lado oeste do estar superior (alcance
    4,0 m, sem sombra) — noite azul, não banho quente.
27. Cabeceira estofada de tecido CC0 no quarto superior com
    6 botões.
28. Luminária de mesa na escrivaninha do quarto superior com
    prático quente curto (2,6 m, sem sombra).
29. Balizadores azuis emissivos no patamar da escada (3).
30. Quadro na parede leste da ala na chegada do 2º andar.
31. Vasos suspensos com flores na grade da sacada (3).
32. Continuidade no depois: estante do estar tombada e tapete
    enrolado na divisória.

### Quintal e garagem
33. Floreira de tijolo CC0 na parede da frente (leste) com
    flores e colisão — QA empurrou e bloqueou.
34. Faixa de pedra CC0 na varanda e placas de pedra no caminho
    lateral leste (item 6), com respiro em volta do caminho de
    placas da onda 2.
35. Rede de descanso no quintal (fios em catenária, 2 postes),
    sem colisão.
36. Cata-vento colorido no quintal com rotor girando em
    rajadas no update (animação medida no QA em tempo real).
37. Campainha emissiva no pilar do portão e luz azul curta do
    portão (4,5 m, sem sombra).
38. Bicicleta encostada no muro leste do quintal (quadro de
    vigas, rodas em anel, selim e guidão) com colisão fina —
    QA empurrou e bloqueou.
39. Painel de ferramentas na parede leste da garagem (6
    ferramentas) e prateleira alta na parede sul com 3 caixas.
40. Soleira de granito CC0 da garagem, rente ao piso.
41. Luz azul curta da garagem (4,2 m, sem sombra).
42. Continuidade no depois: bicicleta tombada, floreira
    quebrada e cata-vento caído no quintal.

### Rua viva à noite
43. Ponto de ônibus na calçada norte (oeste): cobertura de
    telha CC0 em 4 postes, banco de madeira CC0 com encosto e
    colisão — QA empurrou e bloqueou — e placa emissiva azul
    sem texto (nomes das ruas vêm do usuário depois).
44. Vizinho esperando sentado no banco do ponto de ônibus
    (rotina "sentado" existente).
45. Carrinho de pipoca na calçada sul (leste da rota das
    crianças) com vidro, pipoca, toldo, rodas e colisão — QA
    empurrou e bloqueou.
46. Vaporzinho de partículas subindo do carrinho de pipoca
    (só antes).
47. Bicicleta estacionada no paraciclo da calçada sul.
48. Árvores de verdade nos 3 canteiros da calçada norte
    (tronco + 3 copas cada; a colisão do canteiro da onda 3 já
    bloqueia o tronco).
49. Jardineiras de tijolo CC0 na calçada sul (oeste e leste,
    fora da faixa de passeio) com flores e colisão baixa.
50. Poste azul a leste com poste, braço, luminária emissiva,
    colisão e luz curta sem sombra (9,5 m) — a rua continua
    azulada dos dois lados da casa.
51. Trecho de pedra CC0 na calçada sul em frente à casa e
    soleira de granito no portão (item 6/7).
52. Vizinha varrendo a calçada sul a oeste (rotina "varrer"
    existente).
53. Poça com reflexo azul na calçada sul (plano translúcido,
    sem colisão).
54. Continuidade no depois: cobertura do ponto quebrada,
    carrinho de pipoca tombado e copa caída no canteiro central.

### Os 10 objetos, luz e otimização
55. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10) — nenhum objeto novo
    entrou no grupo de inspeção.
56. Só 5 luzes novas, todas curtas e sem sombra (azul do estar
    superior oeste, luminária do quarto superior, azul do
    portão, azul da garagem, poste azul leste); o azul manda
    na noite, os quentes são práticos pontuais.
57. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) com faixa de visibilidade;
    15 colisões novas nomeadas, todas fora das rotas do QA.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness, Godot 4.3 headless para
física e Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9,
analógico 0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`.
Baseline antes da onda (mesmo harness, sem a onda 4): 14/14
PASS — inspecionáveis 10/10; rota sala→hall→escada→patamar→
topo→estar→janela (2,31 m da janela ampla); sacada alcançável
e grades frente/oeste/leste não caem; quarto superior; mesa
bloqueia; quintal alcançável; portão fechado bloqueia; garagem
até 1,04 m da bancada; calçadas sul e norte andáveis. Nós na
caixa da casa 2084, meshes visíveis 273, luzes omni visíveis 52.

- **QA onda 4: 27/27 PASS** — os 14 do baseline continuam
  verdes e mais 13 novos: empurrões de 3 s bloqueando na
  estante do quarto do Marley, sapateira da entrada, planta da
  sala, carrinho da cozinha, estante do quarto 3, estante do
  estar superior, estante da divisória, arquivo do escritório,
  floreira do quintal, bicicleta do quintal, banco do ponto de
  ônibus e carrinho de pipoca; cata-vento girando (medido em
  tempo real); superfícies CC0 novas = 5.
- **Regressão pega e corrigida no caminho**: a estante baixa
  da divisória do estar superior selava o vão da porta do
  quarto superior (item 23) — movida para oeste e a rota
  voltou a passar no mesmo harness.
- **Contagens**: nós na caixa da casa 2084 → 2151; meshes
  visíveis 273 → 284 (detalhe fundido, draws novos contáveis);
  luzes omni visíveis 52 → 57; colisões novas 15; superfícies
  CC0 por rótulo 5 nesta onda.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa4/`
  (7 vistas a 854×480 — a VM sob carga das outras frentes não
  fechou a rodada completa a 1280×720 no tempo): sala, estar
  superior, vista da janela do café, quintal, rua viva,
  fachada à noite e calçada norte.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo o
  teste no aparelho. Física e capturas são da VM (llvmpipe),
  com a VM sob carga de outras frentes (`montar()` mediu
  10,4–11,9 s nas rodadas desta onda contra 7,7 s do baseline
  — número contaminado pela carga, não é medição do aparelho
  nem prova de regressão; meshes/nós são a conta confiável
  aqui).
- Texturas novas também a 512 px e só em `.b64.txt` no repo
  (~410 KB de texto): pedra/granito/tecido de perto são
  aproximação fotográfica, não 1k/2k. Sem import no Xogot o
  loader decodifica o base64 (o `load()` do `.jpg` ausente só
  imprime erro no log, como já acontecia nas ondas 1–3).
- A rede do quintal e os vasos suspensos da sacada não têm
  colisão (tecido/flat): atravessar a rede é possível se o
  jogador insistir por baixo dela.
- O vizinho do ponto e a vizinha varrendo usam as rotinas
  existentes ("sentado"/"varrer"), sem vassoura na mão nem
  interação nova; o vapor da pipoca é partícula simples.
- As copas das árvores dos canteiros são esferas fundidas
  (mesmo padrão do resto da rua), não folhagem de verdade.
- O quintal continua sendo só o da frente e a garagem segue
  estreita com o carro dentro (faixa norte é o caminho), como
  registrado nas ondas 1–3.
