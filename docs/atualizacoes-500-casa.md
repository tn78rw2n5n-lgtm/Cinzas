# 75 atualizações reais — casa/cenário (onda 2, itens 351–425)

Pedido acumulado: casa maior e explorável antes da explosão, à
noite, 2 andares — texturas/móveis realistas (CC0 documentado ou
procedural PBR), luz azul de janela + pontos práticos (clima de
noite íntima do prólogo de referência, sem cópia), rua viva da
Farolândia (farol longe, crianças, cachorro, carros/motos),
quintal/garagem/quartos, objetos inspecionáveis, colisões e
performance medida. Nenhum item repete os 129 de
`atualizacoes-50.md`/`50b.md` nem os 50 de
`atualizacoes-200-casa.md`. Roteiro/falas intactos; textos de
exame são descrição de objeto, não fala.

Base técnica nova desta onda: helpers de modelagem no
`construtor.gd` (`caixa_chanfrada`, `tubo_curvo` Catmull-Rom,
`cortina` pregueada ondulada, `folha_planta`, `livro`, `garrafa`
por revolução, `grade`) e `tecido.material_casa()` — shader de
tecido da casa com trama procedural, sheen de fresnel e balanço
de cortina preso no topo, sem textura binária. Detalhe miúdo em
5 malhas fundidas por era (`Casa500Antes/Sempre/Depois` +
`Casa500TecidoAntes/Depois`), sem sombra projetada e faixa de
visibilidade curta.

## Luz azul de janela, práticos e acabamento (351–365)

351. Spot azul frio entrando pela janela da frente da sala
    (`SpotAzulJanelaSala`, ângulo fechado, sem sombra) + volume
    de feixe azul (`FeixeAzulJanelaSala`) cortando a sala.
352. Spot azul + feixe na janela lateral do quarto do Marley
    (`SpotAzulJanelaQuarto`/`FeixeAzulJanelaQuarto`).
353. Coifa sobre o fogão com faixa emissiva e luz prática quente
    curta (`LuzPraticaFogao`).
354. Arandela quente da sacada com cúpula e luz curta
    (`LuzArandelaSacada`).
355. Arandela fria do quintal com globo azulado e luz curta
    (`LuzArandelaQuintal`).
356. Cornija de teto no 2º andar e nos quartos/banheiro do anexo.
357. Vigas aparentes de madeira no forro da sala; no depois, viga
    caída no chão sem selar rota.
358. Tábua corrida na sala com tom alternado e junta por tábua.
359. Passadeira de tecido na entrada com borda e franjas.
360. Voil pregueado translúcido na janela da sala (tecido com
    balanço e translucidez contra o azul).
361. Blackout pregueado verde no quarto dos pais.
362. Persiana veneziana na cozinha: 11 lâminas inclinadas, cordas
    e trilho.
363. Condensação no vidro da sala: gradiente de névoa na base +
    gotas escorrendo.
364. Lambris de madeira de meia parede na sala com painéis e
    moldura superior (respeita o vão da porta).
365. Forro ripado e viga central no 2º andar.

## Sala e cozinha (366–380)

366. Relógio cuco na cozinha com pêndulo animado, inspecionável.
367. Vitrola sobre o aparador com disco girando, braço e capa de
    disco encostada, inspecionável.
368. Pendente sobre a mesa da cozinha com cúpula e bulbo aceso.
369. Três almofadas chanfradas no sofá com botão central (tecido).
370. Rede de descanso na sala com trama de fios, balanço leve,
    inspecionável.
371. Bandeja na mesa de centro com revistas e óculos de leitura.
372. Soundbar no rack da TV com LED e cabos curvos descendo atrás.
373. Costela-de-adão em vaso de cerâmica no canto da sala, folhas
    procedurais, colisão e inspeção; vaso quebrado no depois.
374. Adega aberta na cozinha: garrafas sem rótulo por revolução e
    taças penduradas, inspecionável.
375. Panela de pressão no fogão e frigideira pendurada na parede.
376. Filtro acoplado, garrafa de detergente sem marca e esponja
    junto à pia.
377. Tábua de corte, facas em barra magnética e rolo de massa.
378. Despensa aberta na divisória: potes de vidro e caixas sem
    marca em duas prateleiras.
379. Garrafão de água com suporte e torneirinhas, com colisão.
380. Avental pregueado pendurado na cozinha (tecido balançando).

## Quartos, banheiro, corredor e 2º andar (381–395)

381. Caderno de desenho aberto na escrivaninha do Marley com
    desenho do farol e lápis de cor, inspecionável e pegável.
382. Luz prática quente da escrivaninha do Marley + poço de luz
    assado na parede.
383. Prateleira no quarto do Marley com troféu, bola e livros com
    lombada/páginas.
384. Chinelos, meia enrolada e livro no chão do quarto do Marley.
385. Espelho e adesivos sem marca no guarda-roupa do Marley.
386. Banco estofado ao pé da cama dos pais, robe pregueado
    pendurado e chinelos, com colisão.
387. Porta-joias de madeira e relógio de pulso no criado,
    inspecionável e pegável.
388. Móbile de estrelas girando no teto do quarto 3 +
    caixa de brinquedos com blocos coloridos, inspecionável.
389. Mural de cortiça no quarto 3 com papéis e alfinetes,
    inspecionável.
390. Toalha pregueada na argola e cesto de roupa suja no banheiro.
391. Prateleira do box com frascos sem marca, porta-papel e
    lixeira de inox no banheiro.
392. Cabideiro no corredor sul com ganchos curvos, bolsa de tecido
    e chapéu de palha.
393. Arandela quente do corredor sul (emissiva, sem luz nova).
394. Passadeira de tecido em todos os degraus da escada +
    balizadores emissivos a cada 3 degraus.
395. Escrivaninha do 2º andar junto à janela ampla com notebook
    fechado e caneca, colisão e inspeção — posto da cena do café.

## Garagem, quintal, fachada e sacada (396–410)

396. Suporte de bicicleta, bomba de ar com mangueira curva e
    capacete pendurado na garagem.
397. Bancada de trabalho na garagem com morsa, madeira presa,
    luminária articulada e luz fria curta, inspecionável.
398. Caixa de ferramentas aberta com chaves na garagem.
399. Ventilador de pé oscilando na garagem (cabeça gira, grade
    radial), inspecionável.
400. Latas de tinta sem marca, rolo e bandeja de pintura na
    garagem.
401. Churrasqueira de tijolo no quintal com grelha, carvão,
    chaminé, colisão e inspeção; quebrada no depois.
402. Mesa plástica redonda, cadeiras e guarda-sol fechado no
    quintal, com colisão.
403. Bandeirinhas de tecido e fio de luzinhas acesas atravessando
    o quintal (emissão respirando).
404. Horta em canteiro elevado com mudas de folha procedural,
    tomateiro com tomates e regador.
405. Casinha de cachorro com tigela e cachorro dormindo
    (respiração e cauda), colisão e inspeção.
406. Gato sentado no muro da frente com cabeça e cauda animadas,
    inspecionável.
407. Sino de vento na varanda balançando, com gancho de som
    (`sino_vento`) pra frente de áudio, inspecionável.
408. Campainha e interfone na fachada junto à porta.
409. Jardineira com flores na janela da sala e trepadeira subindo
    a parede lateral.
410. Vasos de ervas e regador pequeno no peitoril da sacada.

## Rua viva e céu da Farolândia (411–420)

411. Senhor de cabelo grisalho lendo jornal no banco da calçada.
412. Adolescente de skate indo e voltando na calçada (deslocamento
    e virada animados).
413. Entregador de bicicleta com caixa térmica pedalando na rua
    (rodas com raios, quadro tubular).
414. Ônibus noturno passando com janelas acesas, silhuetas de
    passageiros, faróis e lanternas.
415. Janela da vizinha com luz de TV azul tremulando.
416. Poça no asfalto com reflexo quente do poste + mariposas em
    partículas ao redor da lâmpada.
417. Luz vermelha de aviação no topo do farol piscando.
418. Lua crescente e faixa de estrelas/via láctea sobre o bairro
    na era antes.
419. Pipa presa no fio do poste balançando com rabiola e laços.
420. Cachorro solto farejando a calçada (cabeça baixa, cauda
    abanando, vai-e-vem curto).

## Registro, colisão e performance (421–425)

421. Registro de inspecionáveis da onda: 21 nós no grupo
    `casa_500`, 16 com meta completa de inspeção e `item_500`
    351–425 (interativos da casa 14 → 30, inspecionáveis 18 → 34).
422. Colisões novas auditadas por raycast no QA: planta, bancada,
    churrasqueira, casinha e mesa do quintal bloqueiam; caminho
    da porta segue livre (zero parede invisível).
423. Faixas de visibilidade nas malhas da onda (38–70 m) e
    nenhuma projeta sombra.
424. Fusão em 5 malhas por era com materiais compartilhados
    (vértice PBR + 2 tecidos): meshes do mundo 1.112 → 1.158
    (+46) e nós 4.996 → 5.228 na medição desta frente, antes das
    outras frentes da onda somarem os delas.
425. Orçamento de luzes novas auditado: 7 luzes em `luzes_500`,
    todas sem sombra; omnis com alcance ≤ 4,5 m e spots azuis de
    ângulo ≤ 36° — nenhum banho quente genérico novo.

## Fontes e licenças

- Nenhum asset novo baixado: tudo é geometria procedural própria
  (helpers novos do construtor) com PBR procedural do projeto
  (`visual.gd`) e o shader de tecido da casa (`tecido.gd`).
  O catálogo CC0 já embutido (Poly Haven, CC0 1.0 —
  https://polyhaven.com/license, conferido na rodada 200) não
  ganhou item novo nesta onda; nenhum binário solto no repo.
- Clima de luz (azul de janela + práticos curtos) é direção de
  arte genérica de noite íntima, sem copiar cenário, layout ou
  asset de obra alguma.

## Verificação

- `qa_500_casa` headless: 77 PASS / 0 FAIL (malhas por era e
  tecido, spots azuis, orçamento de luzes, inspecionáveis com
  `item_500`, rua viva, pêndulo/disco/skate/ônibus/entrega se
  mexendo, colisões por raycast, troca de era, contagem).
- Regressão `qa_200_casa`: 64 PASS / 0 FAIL.
- Contagem medida: meshes do mundo 1.112 → 1.158, tris da caixa
  da casa (qa_200) 144.849 → 183.097 com o detalhe novo fundido
  e sem sombra; montar o mundo ~7,5–10 s na VM sob carga das
  outras frentes (medir de novo com a onda fechada).
- Capturas Xvfb/opengl3 em `~/workspace/cinzas-capturas-500-casa/`
  (sala azul/voil, rede/vitrola, cozinha, quartos, garagem,
  quintal, sacada, estar superior, rua viva, fachada e depois).
- Limites honestos: FPS/calor/visual final só o iPhone 13
  confirma; 7 luzes novas sem sombra ainda são 7 luzes a mais no
  Mobile — se o aparelho acusar, os primeiros cortes são
  `LuzArandelaQuintal` e `LuzBancadaGaragem` (emissivo fica);
  ônibus/skate/entrega não têm colisão (tráfego de fundo, como o
  da rodada 200); som do sino/vitrola é da frente de áudio, com
  os ganchos de meta deixados aqui.
