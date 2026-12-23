# 50 atualizações reais — casa ampliada (rodada 200, frente C)

Pedido acumulado: casa maior e explorável antes da explosão, à
noite — 3 quartos, garagem, sala, quintal, cozinha, banheiro/
corredor, segundo andar com sacada, rua viva, objetos com vida
(papagaio, violão, foto, quadros inspecionáveis), portas que
abrem, colisões em tudo. Luz no clima de noite íntima: azul frio
entrando pelas janelas + pontos práticos quentes curtos (abajur,
TV, cozinha), sem banho quente genérico. Roteiro/falas intactos.
Nenhum item repete os 129 de `atualizacoes-50.md`/`50b.md`.

Planta nova: anexo sul (z −15…−18,4) com quarto dos pais,
corredor, banheiro e quarto 3; garagem lateral leste
(x 4,5…6,6, z −18,4…−12,4) com saída pra rua do fundo; segundo
andar sobre a casa principal com escada na sala e sacada frontal.
Depois da explosão a mesma planta vira ruína explorável (folhas
caídas, carro queimado, paredes do 2º andar quebradas baixas),
sem selar rota nenhuma.

## Ampliação e estrutura

1. Anexo sul completo: paredes/divisórias com colisão e vãos de
   porta, vão novo na parede do fundo ligando o corredor antigo
   ao corredor sul (a porta falsa do banheiro virou porta real).
2. Quarto dos pais mobiliado: cama de casal com colcha e dois
   travesseiros, criados com abajur/livro/copo, guarda-roupa,
   tapete e espelho; depois colchão torto e cabeceira caída.
3. Quarto 3 (hóspedes/estudo): cama de solteiro, escrivaninha
   com luminária e cadernos, cadeira, estante com livros, tapete;
   depois cama torta e livros no chão.
4. Banheiro de verdade no fim do corredor: vaso com caixa
   acoplada, pia com cuba/torneira, box de vidro, azulejo nas
   paredes e janela basculante com noite lá fora.
5. Corredor sul com tapete de passadeira, roupeiro embutido com
   enxoval dobrado e quadro examinável na parede.
6. Garagem lateral leste: paredes, piso de cimento, prateleira
   de ferramentas, painel com martelo/chave/serrote, pneu
   reserva, galão, escada e vassoura.
7. Portão de enrolar CC0 da garagem (Poly Haven
   `rollershutter_door`, já no catálogo) com rampa pra rua do
   fundo; depois amassado e meio aberto.
8. Carro hatch da família dentro da garagem com colisão; depois
   o mesmo carro queimado, capô aberto e roda arrancada.
9. Telhados/forros novos: anexo e garagem com telha de duas
   águas, telhado principal sobre o segundo andar, calha e
   condutor reposicionados; depois laje caída e telhas no chão.
10. Janelas novas com noite lá fora (quartos do anexo, banheiro,
    garagem, laterais do 2º andar): caixilho, vidro azul
    profundo, lua, estrelas, reflexo diagonal, grade por fora e
    cortina pregueada aberta; depois cacos e farrapo de cortina.
11. Luz no clima da noite íntima: azul frio entrando pelas
    janelas (omnis azuis + feixe azul na janela ampla), pontos
    práticos quentes e curtos (abajur dos pais, luminária do
    quarto 3, abajur do estar superior, faixa do espelho),
    corredor e garagem frios — nenhum plafon quente genérico
    novo; sombras suaves e contraste ficam com os plafons e a
    TV que já existiam.
12. Pisos por cômodo com PBR procedural sem salpico: madeira
    nos quartos novos, cerâmica no corredor, azulejo no
    banheiro, concreto na garagem, madeira na laje do 2º andar.

## Segundo andar, sacada e rua viva

13. Segundo andar sobre a casa principal: laje de madeira com
    colisão nas duas eras e vão da escada, paredes com base
    quebrada permanente e parte alta só-antes, forro sob o
    telhado novo.
14. Escada interna na faixa leste da sala: 15 degraus de madeira
    com colisão um a um, espelho fechado, viga lateral, armário
    embaixo, corrimão com balaústres e guarda-corpo do vão;
    depois corrimão caído no chão. A estante da sala mudou pra
    divisória pra liberar a faixa.
15. Sacada frontal com laje, pilares com colisão, grade e
    corrimão de madeira, mureta que permanece no depois,
    cadeiras de varanda, tapete e mesinha.
16. Janela ampla do segundo andar (`JanelaAmplaSegundoAndar`)
    com vidro transparente, cortinas abertas e peitoril: da
    sacada se vê a Farolândia de cima, a rua viva e o farol bem
    longe.
17. Farol com luz acesa e feixe duplo girando devagar sobre o
    bairro na era antes (apagado no depois).
18. Estar superior: sofá virado pra sacada, mesa de centro,
    tapete, canto de leitura com poltrona e abajur prático,
    estante baixa e caixas de mudança; depois destruído.
19. Xícara de café na mesinha da sacada (`XicaraCafeSacada`,
    pires, café, alça e vapor em partículas) com meta de
    interação/inspeção pronta pra encenação pós-janta.
20. Rua viva à noite: duas crianças brincando na calçada (com
    bola), pessoa passeando com cachorro de coleira e guia,
    somando aos vizinhos que já conversavam/varriam/passeavam.
21. Tráfego noturno na Josino: dois carros e uma moto com
    faróis acesos e feixe de luz passando nos dois sentidos
    (procedural do kit, sem colisão, só era antes).

## Portas e objetos com vida

22. Sistema de portas que abrem de verdade: pivô na dobradiça,
    folha com colisão girando junto, abertura por proximidade
    do Marley e API `alternar_porta_casa(nome)` pra integração
    ligar no botão de interagir.
23. Porta do corredor sul abrindo no vão novo da parede do
    fundo, com batente e soleira que já existiam.
24. Portas do quarto dos pais, quarto 3, banheiro, garagem
    (pro beco lateral) e sacada, cada uma com folha, molduras,
    maçanetas dos dois lados e dobradiças; no depois as folhas
    estão caídas no chão sem bloquear a passagem.
25. Papagaio-verdadeiro vivo na gaiola pendurada da varanda:
    cabeça que olha pros lados com pausas e inclina curiosa,
    asa que abre em rajada, cauda que balança, corpo que
    respira no poleiro; comedouro, bebedouro e meta com gancho
    de som (`papagaio_assobio`) pra frente de áudio.
26. Continuidade do papagaio no depois: gaiola vazia tombada no
    quintal, portinha aberta e comedouro caído.
27. Violão de nylon encostado na sala (`ViolaoSala`): corpo com
    boca e roseta, cavalete, braço com trastes, mão e seis
    cordas; meta examinável/tocável com gancho `violao_acorde`
    (o som é da frente de voz/áudio). Depois: quebrado no chão.
28. Objetos inspecionáveis com meta completa pra micro-cutscene
    (grupo `inspecionaveis_casa`: `nome_exibicao`,
    `tipo_inspecao`, `texto_exame`, `pode_pegar`,
    `posicao_original`/`rotacao_original`/`escala_original` pra
    devolver ao lugar): foto da família em porta-retrato na
    mesinha do sofá (moldura, passe-partout, família na praia,
    vidro com reflexo, pé de apoio; depois caído e trincado) e
    três quadros examináveis (paisagem da Atalaia na sala,
    foto do casal no quarto dos pais, desenho da casa no
    corredor sul), retos antes e tortos/empoeirados depois.
29. Chaveiro atrás da porta da frente: placa de madeira, três
    ganchos com argolas e chaves penduradas e chaveiro de
    borracha.

## Sala, cozinha, quartos e banheiro (detalhe)

30. Abajur de pé no canto da sala com cúpula quente, poço de luz
    assado na parede e colisão; depois cúpula caída.
31. Manta listrada com franjas sobre o braço do sofá e franjas
    nas pontas do tapete da sala.
32. Estante da sala (reposicionada) com fileira nova de lombadas
    coloridas e vaso com planta no topo.
33. Rack da TV com aparelho de streaming aceso e cabos descendo
    atrás; abraçadeiras com borla nas cortinas da sala.
34. Fruteira na mesa da cozinha com laranja, maçã, limão, pera e
    banana.
35. Chaleira de inox na boca do fogão, com bico e alça; depois
    tombada no chão.
36. Potes de mantimento na bancada com tampa colorida e rótulo
    liso (sem marca).
37. Escorredor de talheres e copos americanos virados ao lado da
    pia da cozinha.
38. Bainha xadrez caída nas laterais da toalha da mesa posta e
    lixeira da cozinha com pedal e saco virado na borda.
39. Colcha dobrada aos pés da cama do Marley e travesseiros
    amassados na cabeceira.
40. Poster do quarto com fita adesiva nos cantos e canto
    descolado; mochila com garrafa no bolso lateral e chaveiro
    no zíper.
41. Cortina curta na janela lateral do quarto do Marley, com
    varão, grade e noite lá fora.
42. Banheiro: espelho com faixa de luz, prateleirinha com
    escovas de dente e frasco, chuveiro elétrico, registro, ralo
    e tapete de borracha; depois espelho rachado e vidro do box
    no chão.

## Quintal, fachada e acabamento

43. Banco de madeira no quintal com almofada e colisão; depois
    tombado.
44. Samambaia pendurada na varanda com folhas em leque caindo;
    depois vaso quebrado no chão.
45. Torneira do quintal com registro vermelho e poça de goteira
    no cimento; portão da frente com cadeado, corrente e cartas
    saindo da caixa de correio.
46. Barra de pintura verde na base da fachada com filete,
    clássica de casa brasileira, nas duas eras.
47. Tanque de lavar no fundo da garagem com torneira e balde ao
    lado, com colisão.
48. Tinta com identidade por quarto novo (verde suave dos pais,
    azul suave do quarto 3, com filete) e rodapés do anexo/
    garagem com encardido na base, marca de mão junto às
    maçanetas novas e trinca fina no corredor sul.
49. Performance e CC0: todo o detalhe miúdo em malhas fundidas
    por era (antes/sempre/depois, sem sombra projetada, faixa
    de visibilidade curta); o único modelo novo em cena é o
    portão de enrolar já embutido no catálogo CC0 — nenhum
    download novo, nenhum binário solto. Medido no QA:
    meshes da casa 313 → 382 e tris 104.950 → 144.849 na caixa
    ampliada (anexo + garagem + 2º andar + sacada); mundo todo
    986 → 1.112 meshes após a fusão.
50. Colisões auditadas por raycast no QA: porta fechada bloqueia
    e aberta libera, vão do corredor livre no depois (sem
    parede invisível), parede sul do anexo e carro da garagem
    bloqueiam, degrau da escada e laje da sacada sustentam.

## Fontes e licenças (pesquisa CC0)

- Poly Haven: todos os assets (modelos, texturas, HDRIs) são
  CC0 1.0 — uso livre, inclusive comercial, sem atribuição
  obrigatória (https://polyhaven.com/license, conferido nesta
  rodada). O portão de enrolar (`rollershutter_door`, autor MP)
  já estava embutido como texto base64 em
  `assets/cenario_cc0_parte2.json`, no mesmo formato dos demais
  CC0 do projeto; nenhum asset novo foi baixado porque o
  catálogo existente + procedural caprichado cobriram a rodada
  dentro do orçamento do iPhone 13.
- Texturas das superfícies novas são as PBR procedurais do
  projeto (`visual.gd`: madeira, cerâmica, azulejo, concreto,
  tinta lisa sem salpico), sem textura fotográfica nova.
- Papagaio, violão, foto, quadros, moto e móveis do anexo são
  geometria procedural própria em malhas fundidas.

## Verificação

- `qa_200_casa` headless: 64 PASS / 0 FAIL (estrutura, portas
  por proximidade e API, papagaio se mexendo, interativos e
  inspecionáveis com meta, luzes práticas/azuis, escada/sacada
  com colisão, tráfego e feixe do farol se movendo, contagem).
- Regressão `qa_50b_casa`: 22 PASS / 0 FAIL. A fusão geométrica
  passou a respeitar a meta `nao_fundir` das malhas fundidas de
  era (50b e 200): absorver apagava o nó e quebrava a troca de
  era — corrigido em `mundo.gd`.
- Capturas Xvfb/opengl3 em `~/workspace/cinzas-capturas-200-casa/`
  (sala, varanda/papagaio, corredor, quartos novos, banheiro,
  garagem, escada, estar superior, sacada, rua viva, fachada e
  versões depois).
- Limites honestos: FPS/calor/visual final só o iPhone 13
  confirma; a garagem é estreita (carro justo, como casa
  brasileira antiga); janelas novas são vidro aplicado na
  parede com noite desenhada (sem vão real), exceto a janela
  ampla e a porta da sacada; som do violão/papagaio e a
  encenação do café são das frentes de áudio/gameplay, com os
  ganchos de meta deixados aqui.
