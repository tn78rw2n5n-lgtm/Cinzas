# Atualizações 24h — Onda 6 casa/rua/física (2026-12-23)

Aprofundamento das ondas 1–5 (`atualizacoes-24h-casa.md` a
`atualizacoes-24h-casa5.md`): 3 texturas CC0 novas (chapa de
metal, jeans, deck de madeira), baú jeans na sala, puff jeans
no estar superior, banco de deck no quintal com vizinho
sentado, cata-vento de metal girando, caixa de ferramentas de
metal na garagem, paraciclo com bicicleta e lixeira de metal
nas calçadas, vizinha de jeans passeando. Só
`scripts/mundo.gd` + `assets/texturas_cc0/*.b64.txt` (texto) +
este documento. Roteiro/falas intactos; âncoras preservadas
(spawn `(0, 0.1, -11)`, mesa `(3.1, 0, -13.4)`, janela ampla
`(1.4, 4.7, -7)`); continuam exatamente 10 inspecionáveis.
Nada foi publicado por esta frente.

## Lista numerada (só mudança real, verificada)

### Texturas CC0 novas (fonte e licença)
1. Pesquisa e download via API oficial do Poly Haven
   (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
   9 mapas 1k antes de reduzir para 512×512 JPEG q82
   (~425 KB de JPG; no repo só os `.b64.txt`, ~573 KB de texto —
   o loader decodifica igual às ondas anteriores, provado no QA
   rodando sem nenhum `.jpg` na cópia isolada).
2. `metal_chapa_{diff,nor,rough}.jpg.b64.txt` ← "Metal Plate",
   Rob Tuytel, polyhaven.com/a/metal_plate, CC0 1.0.
3. `jeans_tecido_{diff,nor,rough}.jpg.b64.txt` ← "Denim
   Fabric", Rob Tuytel, polyhaven.com/a/denim_fabric, CC0 1.0.
4. `deck_madeira_{diff,nor,rough}.jpg.b64.txt` ← "Wood Floor
   Deck", Dimitrios Savva, polyhaven.com/a/wood_floor_deck,
   CC0 1.0.
5. Deck fotográfico no deck da sacada (`DeckSacada`) e chapa
   de metal no portão da garagem (`PortaoGaragemAntes`) —
   5 superfícies trocadas nesta passada (contagem do harness),
   materiais em cache.
6. Jeans no baú da sala, puff e almofada do estar superior,
   colcha do banco ao pé da cama, cortina e tapete do quarto
   do Marley e toalha do banheiro; deck na tampa do baú, banco
   e plataforma do quintal, prateleira do corredor sul e
   painel do quarto superior; metal nos pés do banco do
   quintal, caixa de ferramentas, caixa de correio, relógio
   da cozinha, lixeira da calçada norte e pás do cata-vento.

### Casa térrea espaçosa (jeans, deck e metal, rota livre)
7. Baú jeans junto à parede norte da sala (leste, fora da
   rota sala→hall), tampa de deck, fecho de metal e colisão
   alta de 0,9 m — QA empurrou e bloqueou.
8. Cortina jeans com varão de metal e tapete jeans rente no
   quarto do Marley (flat, sem degrau novo).
9. Prateleira alta de deck no corredor sul com 3 caixas
   (alta e flat, sobre as arandelas azuis da onda 5).
10. Espelho do banheiro com brilho azul emissivo de janela e
    toalha jeans pendurada (flat).
11. Relógio de parede de metal na cozinha (parede leste) com
    mostrador emissivo azul e ponteiros.
12. Rodapé da sala (parede norte) e do corredor sul (flat,
    duas eras).

### 2º andar e sacada
13. Puff jeans no canto nordeste do estar superior (sul do
    arquivo, longe da rota da janela ampla), almofada jeans
    claro e colisão alta — QA empurrou e bloqueou.
14. Colcha jeans dobrada sobre o banco ao pé da cama superior
    (flat, sobre o banco existente).
15. Painel de deck com moldura na parede oeste do quarto
    superior (flat).
16. Deck fotográfico CC0 no piso da sacada (item 5) — a
    sacada continua alcançável e as grades seguram (QA).
17. Continuidade no depois: puff jeans tombado no estar.

### Quintal e garagem
18. Banco de deck CC0 com pés de metal junto ao muro da
    frente (oeste do portão, longe do caminho de placas),
    vizinho sentado olhando a rua, azul curto e colisão —
    QA empurrou e bloqueou.
19. Plataforma de deck rente no quintal oeste (sem colisão,
    fora do caminho de placas e da fonte da onda 5).
20. Cata-vento de metal azul no quintal girando com o vento
    da noite (rotor animado no update, medido no QA em tempo
    real), sem colisão.
21. Caixa de ferramentas de metal azul na garagem (parede
    leste, norte da bancada, fora da faixa norte), tampa,
    alça e colisão — QA empurrou e bloqueou; a rota até a
    bancada continua livre.
22. Caixa de correio de metal no muro da frente (leste do
    portão) com número emissivo azul.
23. Continuidade no depois: banco de deck quebrado e caixa
    de ferramentas amassada.

### Rua viva à noite
24. Paraciclo de metal na calçada sul leste (3 arcos, fora da
    faixa de passeio z=0,9) com bicicleta encostada (quadro e
    2 rodas) e colisão — QA empurrou e bloqueou; a calçada
    continua andável.
25. Lixeira de metal na calçada norte oeste (fora da faixa
    z=11,1), tampa verde, faixa refletiva emissiva azul,
    azul curto e colisão — QA empurrou e bloqueou.
26. Vizinha de jeans passeando na calçada norte oeste (ida e
    volta longe da vizinha da sacola).
27. Chapa de metal CC0 no portão da garagem (item 5).
28. Continuidade no depois: lixeira tombada e paraciclo
    entortado.

### Os 10 objetos, luz e otimização
29. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10) — nenhum objeto novo
    entrou no grupo de inspeção.
30. Só 2 luzes novas, ambas azuis, curtas e sem sombra
    (banco de deck do quintal, lixeira da calçada norte);
    nenhum prático quente novo — o azul manda na noite.
31. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) com faixa de visibilidade
    e sem sombra projetada; 6 colisões novas nomeadas, todas
    fora das rotas do QA.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 4), Godot 4.3 headless para física e Xvfb/OpenGL3 para
capturas. Cápsula r=0,34 h=1,9, analógico 0,78, câmera fixa
olhando -Z, `Engine.time_scale=2,5`. A cópia rodou sem nenhum
`.jpg` em `assets/texturas_cc0/` (só `.b64.txt`), provando o
decode base64 das texturas novas e das anteriores.

- **QA onda 6: 21/21 PASS** — inspecionáveis 10/10; rota
  sala→hall→escada→patamar→topo→estar→janela ampla
  (dist=2,31 m); sacada alcançável e grades da frente/oeste/
  leste segurando; quarto superior; mesa bloqueia; quintal
  alcançável; portão fechado bloqueia; garagem até 1,08 m da
  bancada; calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando no baú jeans da sala, puff
  jeans do estar superior, banco de deck do quintal, caixa
  de ferramentas da garagem, paraciclo da calçada sul e
  lixeira da calçada norte; cata-vento girando (medido em
  tempo real); superfícies CC0 novas = 5.
- **Regressões pegas e corrigidas no caminho**: a cápsula
  subia em cima do baú e do puff de ~0,5 m (colisões subiram
  para 0,9–0,95 m de altura); o baú nasceu no quarto do
  Marley, onde a cama ocupa a parede oeste e o empurrão era
  inválido — foi para a parede norte da sala; a caixa de
  ferramentas escorregava/escalava na parede sul e na faixa
  do carro da garagem — foi para a parede leste, norte da
  bancada; limites de empurrão do paraciclo estavam
  otimistas e foram corrigidos pela medição.
- **Contagens** (caixa do harness da onda 4): nós na caixa da
  casa 2261, meshes visíveis 315, luzes omni visíveis 63,
  colisões novas 6, superfícies CC0 por rótulo 5 nesta onda.
  `montar()` mediu 8,4–18,4 s entre rodadas na VM sob carga
  de outras frentes — número contaminado, não é medição do
  aparelho nem prova de regressão.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa6/`
  (12 vistas do harness a 854×480: sala, hall, estar superior, janela do café, sacada, quarto superior, cozinha, quintal, garagem, rua viva, fachada e calçada norte).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo o
  teste no aparelho. Física e capturas são da VM (llvmpipe),
  com a VM sob carga de outras frentes.
- Texturas novas também a 512 px e só em `.b64.txt` no repo
  (~573 KB de texto): metal/jeans/deck de perto são
  aproximação fotográfica, não 1k/2k. Sem import no Xogot o
  loader decodifica o base64 (o `load()` do `.jpg` ausente só
  imprime erro no log, como já acontecia nas ondas 1–5).
- O cata-vento é geometria simples (4 pás) sem reação ao
  jogador; a bicicleta do paraciclo é quadro + rodas flat,
  sem colisão própria (a colisão é a do paraciclo).
- O vizinho do banco de deck e a vizinha de jeans usam as
  rotinas existentes ("sentado"/"passeando"), sem interação
  nova.
- A garagem continua estreita com o carro dentro (faixa norte
  é o caminho) e o quintal continua sendo só o da frente,
  como registrado nas ondas 1–5.
