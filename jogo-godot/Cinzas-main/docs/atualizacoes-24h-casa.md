# Atualizações 24h — Frente B: casa grande (2026-12-23)

Casa consideravelmente maior e espaçosa, escada nova larga com patamar
acessível de verdade, 2º andar caprichado, só 10 objetos inspecionáveis
bem feitos, física/colisões testadas com o player real e texturas
fotográficas CC0 documentadas. Roteiro/falas intactos; âncoras do
prólogo (sofá, mesa, spawn, janela) preservadas nas mesmas coordenadas.
Nada foi publicado por esta frente.

## Planta nova (coordenadas de integração)

- **Spawn**: `(0, 0.1, -11)` — inalterado (`pos_spawn`).
- **Mesa de jantar**: `(3.1, 0, -13.4)` — inalterada; cadeiras e
  celular sobre a mesa nas coordenadas de sempre.
- **Janela ampla do 2º andar**: nó `JanelaAmplaSegundoAndar` em
  `(1.4, 4.7, -7)` — inalterada; QA chegou a 2,16 m dela (< 2,2 m do
  gameplay).
- **Escada nova** (ala leste, centrada em `x=5.52`, largura 1,30 m):
  bolso de entrada `(5.52, 0, -7.55)`, primeiro degrau em `z=-8.05`,
  patamar `(5.52, 1.60, -10.69)` (0,95 m de descanso, z=-10,21..-11,16), topo
  `(5.52, 3.13, -13.15)`, saída oeste pelo vão `x=4.5, z=-13.35..-12.45`
  para o estar superior. 18 espelhos de 0,170 m, piso de 0,24 m,
  dois lances de 9 degraus.
- **Hall da escada**: vão na parede leste da sala `z=-8.75..-7.45`
  (verga acima de y=2,2); console com o retrato da família em
  `(4.08, 0.86, -9.55)`.
- **Parede oeste nova**: `x=-6.5` (sala, quarto do Marley, quarto dos
  pais e 2º andar ganharam 2 m de largura).
- **Quarto superior novo** (sul do 2º andar): divisória `z=-12.55`,
  porta `x=-0.5..0.4`, cama casal em `(-3.4, 3.13, -14.05)`.
- **Sacada larga**: `x=-6.5..2.4` na frente do 2º andar, grade/mureta
  com colisão (QA empurrou e não caiu).
- **Porta da garagem**: parede leste `x=4.5`, vão largo
  `z=-15.3..-14.2` entre quarto 3/cozinha e garagem, folha de 1,10 m
  abrindo 168° encostada na parede leste da cozinha; painel fixo sul
  sem colisão (com colisão selava a passagem da cápsula).
- **Garagem**: `z=-18.4..-13.55`; carro encostado leste/sul em
  `(5.8, 0.02, -16.6)` escala 0,82; faixa norte livre até a bancada
  inspecionável em `(6.18, 0, -14.3)`.

## Lista numerada (só mudança real, verificada)

### Planta e espaço
1. Parede oeste da casa recuada de x=-4,5 para x=-6,5: sala, quarto do
   Marley, quarto dos pais, anexo e 2º andar 2 m mais largos.
2. Ala leste nova (x=4,5..6,5, z=-13,55..-7) com hall + escada,
   paredes, forro, telhado de duas águas e janelas próprias.
3. Vão largo (1,30 m) na parede leste da sala para o hall, com verga.
4. Laje do 2º andar inteira (x=-6,5..4,5), sem o vão antigo da escada
   colada na parede — não há mais buraco para cair no estar.
5. Sacada do 2º andar alargada acompanhando a parede oeste nova,
   com grade, mureta, pilares e colisões refeitos.
6. Quarto superior novo no sul do 2º andar (divisória, porta, cama
   casal, criado com abajur, guarda-roupa, tapete, espelho, janela
   sul) — o 2º andar deixou de ser um estar único.
7. Canto de leitura na sala oeste (poltrona, abajur, violão
   inspecionável) usando o espaço ganho.
8. Escritório do 2º andar movido para leste, longe da janela ampla
   (antes a escrivaninha tapava a janela do café).
9. Leitura do 2º andar movida para oeste; banco sob a janela ampla;
   planta e rede/vasos na sacada larga.
10. Muro da frente estendido (x=-6,6..6,6); muro sul com abertura no
    lote e fundo fechado em z=-18,55 — quintais respiram.
11. Bug antigo corrigido: o muro sul (z=-16,6) passava por dentro do
    anexo, cortando quarto dos pais, banheiro e quarto 3.
12. Garagem reorganizada: itens do norte descidos, carro encostado
    leste/sul, faixa norte livre até a bancada.
13. Porta da garagem reposicionada para a parede leste (x=4,5) com
    vão largo — pela ala a escada ocupa o caminho e pela cozinha a
    mesa/cadeiras do jantar selam o leste (medido no QA).
14. Declutter da sala: rede foi para a varanda, planta grande para o
    canto sudoeste, vitrola/aparador e quadro para a parede oeste
    nova, violão decorativo duplicado ocultado (sobra o inspecionável).
15. Guarda-roupas, pôster, janela, cortina, rodapés e tomadas dos
    quartos acompanharam a parede oeste nova (nada flutuando).
16. Tambores/pneu do beco leste (que virou a ala da escada) movidos
    para quintal/garagem; bicicleta, escada encostada e vassoura da
    garagem descidas para o sul da ala.
17. Banco pé de cama dos pais movido para a parede norte — ele
    tapava a única passagem para o fundo do quarto (faixa de 0,47 m).
18. Estante do quarto 3 encostada na parede norte com colisão
    recuada — liberou as passagens da porta e da garagem.
19. Pia da cozinha recuada 0,18 m para oeste — o gabinete cunhava
    com o carro e selava a passagem para a garagem.
20. Noite azul da casa do Joel mantida e reforçada no hall/2º andar
    (luz azul das janelas + práticos quentes pontuais, sem luz
    quente genérica).

### Escada e 2º andar (bug crítico)
21. Escada antiga (0,88 m, colada na parede leste da sala, íngreme,
    topo abaixo da laje) removida por completo.
22. Escada nova larga: 1,30 m, centrada na ala com ~0,22 m de folga
    para cada parede mais corrimão — longe da parede, como pedido.
23. Dois lances de 9 degraus com patamar de 0,95 m no meio
    (y=1,60): dá para parar e virar no meio da subida.
24. 18 espelhos de 0,170 m e piso de 0,24 m (step-up do player
    aguenta 0,36 m; espelho fechado, bloco sólido por degrau).
25. Bolso de entrada de 0,9 m entre a parede da frente e o primeiro
    degrau: a cápsula (0,68 m) entra, vira e sobe.
26. Rampas de colisão invisíveis sobre os dois lances (35°): a
    cápsula desliza pelos focinhos sem cunhar no espelho — foi o que
    destravou o segundo lance no QA.
27. Passadeira de tecido e balizadores quentes a cada 3 degraus.
28. Corrimão de madeira dos dois lados com balaústres e pilastras;
    no depois, um trecho caído no hall.
29. Chegada no 2º andar pelo vão oeste com guarda-corpo/mureta só
    onde não é a saída.
30. Luz azul da janela leste da ala + arandela quente no patamar.
31. QA automatizado com o player real subiu sala → hall → base →
    patamar → topo → estar → janela e desceu de volta à sala,
    todos os trechos PASS (ver Testes).

### Só 10 inspecionáveis bem feitos
32. Curadoria por whitelist: de 34 inspecionáveis (30 visíveis na
    era antes) restam exatamente 10, um por cômodo/área.
33. Violão na sala (canto de leitura, -5,55/-10,35).
34. Retrato da família no hall da escada, sobre console novo.
35. Relógio cuco na cozinha.
36. Caderno de desenho no quarto do Marley.
37. Porta-joias no quarto dos pais.
38. Mural de cortiça no quarto 3.
39. Bancada na garagem (alcançável a pé pela faixa norte).
40. Papagaio na varanda.
41. Janela ampla no 2º andar.
42. Xícara de café na sacada.
43. Os demais saíram do grupo `inspecionaveis_casa` e perderam o
    texto de exame — viraram decoração (não poluem a interação).

### Texturas CC0 (fonte e licença)
44. Pesquisa e download via API oficial do Poly Haven
    (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
    9 mapas 1k antes de reduzir.
45. `parede_plaster_{diff,nor,rough}.jpg` ← "White Plaster 02",
    Rob Tuytel, polyhaven.com/a/white_plaster_02, CC0 1.0.
46. `piso_laminado_{diff,nor,rough}.jpg` ← "Laminate Floor 02",
    Charlotte Baglioni (fotografia) + Dario Barresi
    (processamento), polyhaven.com/a/laminate_floor_02, CC0 1.0.
47. `madeira_mesa_{diff,nor,rough}.jpg` ← "Wood Table 001",
    Dimitrios Savva + Rico Cilliers,
    polyhaven.com/a/wood_table_001, CC0 1.0.
48. Mapas reduzidos para 512×512 JPEG q82 (total ~265 KB em
    `assets/texturas_cc0/`), normal OpenGL, PBR difusa+normal+
    rugosidade com tint por cor.
49. Plaster aplicado a paredes externas/internas, divisórias e
    banheiro; laminado a pisos e laje do 2º andar; madeira a
    degraus, patamar e console do hall.
50. Materiais CC0 compartilhados via cache (a fusão de estáticos
    continua barata) e fallback procedural se o `load()` falhar —
    sem import, a cena não quebra.

### Física e colisões (cada uma verificada no QA)
51. Rota completa sala→janela do 2º andar e descida, player real.
52. Porta do quarto do Marley atravessada nos dois sentidos.
53. Cozinha alcançada pelo corredor oeste da mesa.
54. Porta do corredor sul atravessada (folha invertida: abrindo
    para o sul ela tapava a porta do quarto dos pais).
55. Quarto dos pais alcançado (banco pé de cama fora da passagem).
56. Banheiro alcançado (dobradiça leste + colisão da pia recuada;
    antes a folha/pia selavam o banheiro estreito).
57. Quarto 3 alcançado (dobradiça norte da porta; estante encostada
    na parede norte).
58. Garagem alcançada até a bancada (vão largo, folha 168°, carro
    encostado, faixa norte livre).
59. Quarto superior alcançado pela porta nova da divisória.
60. Sacada alcançada pela PortaSacada (folha invertida para abrir
    para dentro do estar; para a sacada ela tapava a passagem).
61. Grade/mureta da sacada: empurrão de 4 s para o norte não cai
    nem atravessa (y continua > 2,9).
62. Deslize diagonal em parede da garagem sem travar em canto.
63. Mesa de jantar bloqueia (empurrão de 3 s não atravessa).
64. Sofá bloqueia (empurrão de 3 s não atravessa).
65. Parede oeste nova da sala bloqueia (empurrão de 3 s).
66. Degraus um a um sem cunhar (rampas de colisão dos dois lances;
    y monotônico até 3,14 no estar superior).
67. Colisão da planta da sala acompanhou a planta movida.
68. Colisões novas com nome próprio: console e cabideiro do hall,
    poltrona de leitura, poltrona dos pais, cama/criado/guarda do
    quarto superior, banco da janela, planta superior, degraus,
    patamar e rampas da escada.
69. Prateleira da garagem sem colisão própria (a caixa cheia selava
    a faixa norte; ela é rasa e encostada na parede).
70. Painel fixo da porta da garagem sem colisão (o canto cunhava
    com o fundo e selava a passagem; quem bloqueia é a folha).

### Otimização
71. Inspecionáveis 34 → 10 (menos nós interativos e textos).
72. Meshes visíveis da caixa da casa: 271 → 261, mesmo com a casa
    maior, ala nova e quarto superior.
73. Nós na caixa da casa: 1831 → 1962 (ala, escada, quarto superior
    e colisões nomeadas; meshes caíram pela fusão).
74. `montar()` na VM: ~27,0 s → ~7,3 s nas medições do harness
    (llvmpipe; número de VM, não do iPhone).
75. Texturas 512 px compartilhadas via cache em vez de material
    novo por parede/piso.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (captura/QA), Godot 4.3 headless
para física e Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9,
analógico 0,78, câmera fixa olhando -Z.

- **QA rota escada** (`qa`): 12/12 PASS — sala_centro, hall_escada,
  entrada_hall, base_escada, patamar (y=1,61), topo_escada
  (y=3,03), estar_superior (y=3,14), janela (distância 2,16 m <
  2,2 m), segundo_andar_y, perto_janela_gameplay e descida_sala.
  Falhas: 0.
- **QA física** (`qa2`): 15/15 PASS — quarto_marley, volta_sala,
  cozinha, corredor_sul, quarto_pais, banheiro, quarto3, garagem,
  deslize_parede_garagem, bloqueio_mesa, bloqueio_sofa,
  bloqueio_parede_oeste, quarto_superior, sacada,
  grade_sacada_nao_cai. Falhas: 0.
- **Contagens**: inspecionáveis total 10, visíveis na era antes 10;
  nós da casa 1962; meshes visíveis 261; `montar()` ~7,3 s na VM.
- **Capturas**: antes (9 planos) e depois (14 planos, incluindo
  hall/escada nova, quarto superior, sacada larga e canto de
  leitura) em `~/workspace/cinzas-capturas-24h-casa/{antes,depois}/`.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo o
  teste no aparelho. Física e capturas são da VM (llvmpipe).
- Texturas reduzidas a 512 px para caber no celular; de perto o
  plaster/laminado é aproximação fotográfica, não 1k/2k.
- A garagem com o carro dentro é estreita por natureza: a faixa
  norte até a bancada é o caminho; não dá para circular o carro.
- O painel fixo da porta da garagem e a prateleira da garagem não
  têm colisão própria (decisão medida no QA, itens 69–70) — a
  cápsula pode encostar visualmente neles.
- A folha da PortaGaragem aberta encosta na parede leste da
  cozinha, sobre a faixa da pia — visual a conferir no aparelho.
- Outras frentes editavam arquivos concorrentemente durante a
  rodada; esta frente só tocou `scripts/mundo.gd`,
  `assets/texturas_cc0/*.jpg` e este documento.
