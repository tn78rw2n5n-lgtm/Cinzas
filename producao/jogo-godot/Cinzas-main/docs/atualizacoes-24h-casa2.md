# Atualizações 24h — Onda 2 casa/2º andar/rua (2026-12-23)

Aprofundamento da casa grande da onda 1 (`atualizacoes-24h-casa.md`):
2º andar caprichado, sacada com física lateral e vista composta,
rua viva animada à noite, texturas CC0 novas em mais superfícies,
quintal/garagem com física auditada. Só `scripts/mundo.gd` +
`assets/texturas_cc0/*` (texto `.b64.txt` junto) + este documento.
Roteiro/falas intactos; âncoras preservadas (spawn `(0, 0.1, -11)`,
mesa `(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`); continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Texturas CC0 novas (fonte e licença)
1. Pesquisa e download via API oficial do Poly Haven
   (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
   9 mapas 1k antes de reduzir para 512×512 JPEG q82
   (~405 KB no total, normal OpenGL, PBR difusa+normal+rugosidade).
2. `concreto_calcada_{diff,nor,rough}.jpg` ← "Concrete Pavement",
   Charlotte Baglioni, polyhaven.com/a/concrete_pavement, CC0 1.0.
3. `asfalto_rua_{diff,nor,rough}.jpg` ← "Asphalt 02", Rob Tuytel,
   polyhaven.com/a/asphalt_02, CC0 1.0.
4. `azulejo_interior_{diff,nor,rough}.jpg` ← "Interior Tiles",
   Charlotte Baglioni, polyhaven.com/a/interior_tiles, CC0 1.0.
5. Asfalto fotográfico na Josino, na Murilo e nas avenidas dos
   canais (Caçula Barreto, Adel Nunes, José Tomaz), UV pela
   dimensão real de cada trecho; sarjetas com o mesmo mapa em
   tint escuro/oleoso.
6. Concreto fotográfico nas calçadas sul/norte e nos meios-fios.
7. Concreto na laje da sacada e no piso da garagem (tint frio).
8. Azulejo fotográfico no piso e nas paredes do banheiro
   (tint azulado), no azulejo da cozinha e no piso do corredor
   sul (tint quente).
9. Plaster CC0 (onda 1) estendido aos pilares da sacada e aos
   muros sul do lote.
10. Aplicação por rótulo com escala UV por tamanho da caixa:
    38 superfícies trocadas numa passada, materiais em cache;
    o `_chao_planar` ignora material sem triplanar (sem custo
    triplanar novo) e sem import o fallback procedural mantém
    a cena de pé (`.b64.txt` decodifica igual à onda 1).
11. Deck de madeira CC0 (`madeira_mesa`, onda 1) em 5 placas
    sobre a laje da sacada, topo rente ao piso do estar
    (sem degrau na porta da sacada).
12. Caminho do quintal em 6 placas de concreto CC0 do portão
    à varanda, sobre o caminho de cimento existente.

### 2º andar caprichado
13. Escritório leste: cadeira de escritório com colisão própria
    (antes a escrivaninha não tinha cadeira).
14. Luminária de mesa articulada acesa no escritório, prático
    quente curto (3,2 m, sem sombra).
15. Prateleira na parede leste com 7 livros e caixa de arquivo.
16. Mapa emoldurado na parede leste (continente + mar), vista
    de quem chega da escada.
17. Tapete sob a escrivaninha e lixeira com papel amassado
    (colisão própria).
18. Poltrona do canto de leitura superior ganhou colisão —
    antes dava para atravessá-la.
19. Mesinha lateral da leitura com livro (colisão) e manta
    dobrada sobre a poltrona.
20. Quadro grande na divisória do estar superior e relógio de
    parede com ponteiros.
21. Rodapé de acabamento no estar superior (oeste, leste e
    divisória), fora das rotas.
22. Chegada da escada: tapete, quadro na parede da ala e
    colisão da mureta sul do vão (antes só visual).
23. Quarto superior: cortina pregueada com varão na janela sul.
24. Criado do outro lado da cama com livro e copo d'água
    (colisão própria).
25. Banco pé de cama com roupa dobrada (colisão), longe da
    porta do quarto.
26. Puxadores metálicos nas portas do guarda-roupa superior.

### Sacada e vista (o café da janela)
27. Colisão das grades laterais da sacada (oeste e leste) —
    antes só a frente bloqueava e dava para cair pelo lado;
    QA empurrou 4 s para cada lado e não caiu.
28. Colisão das 3 cadeiras, da mesinha da xícara e dos 2 vasos
    da sacada (antes atravessava tudo).
29. Jardineiras com flores em 3 trechos da grade da sacada.
30. Cordão de 13 luzinhas quentes sobre a grade da sacada,
    com fio e luz prática curta; brilho respira devagar.
31. Vista norte composta: 27 janelas acesas nos prédios do
    outro lado da rua (quente, fria e TV azul), só na era
    antes, em 1 malha emissiva fundida.
32. Caixas d'água e antenas de TV nos telhados do norte
    (silhueta sergipana contra o céu da noite).
33. Lua cheia e 70 estrelas a nordeste, visíveis da sacada/
    janela ampla (só antes, mesma malha emissiva).
34. Luz azul curta do poste norte em frente à casa — rua
    azulada, sem banho quente genérico; o farol longe com
    feixe girando da onda 200 continua sendo o fundo da vista.

### Rua viva à noite
35. Bola das crianças agora quica e rola de um lado para o
    outro da calçada (antes ficava parada no meio).
36. Cachorro de passeio ganhou rabo animado e balanço do
    corpo acompanhando o passo do dono.
37. Segunda moto no sentido contrário (faixa norte, -8,5 m/s),
    com modelo e feixe do farol virados — `_moto_rua` passou
    a respeitar o sinal da velocidade.
38. Vizinha com sacola passeando na calçada norte (rotina de
    passeio do sistema de vizinhos, ida e volta).
39. Amarelinha de giz desenhada na calçada sul, junto das
    crianças.
40. Poça de luz do farol sob cada veículo em movimento
    (2 carros + 2 motos), quad translúcido sem sombra que
    acompanha o veículo.
41. Tráfego total da rua: 4 veículos (antes 3), todos só na
    era antes e com farol/lanterna acesos.

### Quintal e garagem
42. Canteiro de flores junto ao muro oeste do quintal, com
    colisão própria.
43. Mangueira enrolada (3 voltas) e torneira com registro
    vermelho na parede da frente.
44. Colisão da mesa plástica, da horta e da casinha do
    cachorro do quintal (antes atravessava os três).
45. Painel de ferramentas na parede leste da garagem
    (6 ferramentas penduradas), sobre o carro encostado,
    fora da faixa norte de passagem.
46. Prateleira alta com caixas na garagem, acima da cabeça e
    sem colisão (não sela a faixa até a bancada).
47. Pneu encostado na parede sul da garagem com colisão e
    mancha de óleo no piso de concreto.
48. Portão de enrolar da garagem com 7 ripas horizontais e
    puxador, por dentro.
49. Extintor vermelho na parede da garagem e luz fria curta
    no teto (prático, sem sombra).
50. Continuidade no depois: pneu caído na garagem e canteiro
    seco/quebrado no quintal.

### Os 10 objetos bem feitos (mantidos, verificados)
51. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes: violão (sala), retrato (hall), cuco (cozinha),
    caderno (quarto Marley), porta-joias (pais), mural
    (quarto 3), bancada (garagem), papagaio (varanda), janela
    ampla (2º andar) e xícara (sacada) — contagem do harness.
52. Xícara da sacada alcançável a pé com a mesinha bloqueando
    (QA chegou a 1,66 m dela) e bancada da garagem a 0,84 m
    pela faixa norte, mesmo com o painel/prateleira novos.

### Otimização
53. Detalhe novo em 4 malhas fundidas por era (antes/sempre/
    depois/emissivo) com faixa de visibilidade — draws novos
    contáveis nos dedos, sem sombra projetada no emissivo.
54. Só 4 luzes novas, curtas e sem sombra (luminária do
    escritório, cordão da sacada, poste azul, garagem fria).
55. Animação nova barata no `_process` (bola, rabo/balanço do
    cachorro, respiro do emissivo), só na era antes.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness, Godot 4.3 headless para
física e Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9.

- **QA onda 2** (`qa3`, 16/16 PASS): escritório alcançável + cadeira
  bloqueia, leitura alcançável + poltrona bloqueia, sacada
  alcançável + cadeira bloqueia + grades laterais não caem
  (oeste/leste), xícara perto, quintal alcançável + portão
  fechado bloqueia, mesa do quintal bloqueia, bancada perto,
  pneu da garagem bloqueia, bola quica e moto contrária se
  move (medido em tempo real).
- **QA rota escada** (`qa`, regressão da onda 1): sala → hall
  → base → patamar → topo → estar → janela (2,16 m < 2,2 m)
  e descida de volta, 11/11 PASS.
- **QA física** (`qa2`, regressão, 15/15 PASS): quartos, cozinha,
  corredor, banheiro, quarto 3, garagem, bloqueios de
  mesa/sofá/parede oeste, quarto superior e sacada — a rota
  da sacada foi ajustada para não mirar dentro da cadeira
  que agora tem colisão (item 28).
- **Contagens**: inspecionáveis 10/10 visíveis; superfícies
  CC0 trocadas 38; janelas acesas do norte 27; tráfego 4;
  nós na caixa da casa 2021, meshes visíveis 264 (onda 1:
  1962/261); `montar()` ~7,5–8,1 s na VM (llvmpipe).
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa2/`:
  vista da janela do café, sacada para a rua, rua viva,
  escritório, leitura, quarto superior, quintal, garagem,
  banheiro e fachada à noite, além dos planos da onda 1.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo
  o teste no aparelho. Física e capturas são da VM.
- Texturas novas também a 512 px: asfalto/calçada de perto são
  aproximação fotográfica, não 1k/2k; o pacote novo soma
  ~405 KB de JPG (~540 KB em base64 de publicação).
- A lua/estrelas/janelas acesas são emissivo sem sombra —
  compõem a vista, não iluminam a rua; quem ilumina é o
  poste azul curto + práticos existentes.
- O quintal continua sendo só o da frente (o lote não tem
  fundo nem beco lateral livres na planta atual); garagem
  segue estreita com o carro dentro, faixa norte é o caminho.
- A bola quica em trajetória fixa entre as crianças (não é
  física de rigidbody nem segue a mão delas).
