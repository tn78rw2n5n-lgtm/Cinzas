# Personagens — identidades, LOD e limites

**Corpo atual (2026-12-22, pedido do usuário): Mint CC0.**
`assets/corpo_mint_m.json` (A-Pose Male Character, 19.554 tris) e
`assets/corpo_mint_f.json` (Realistic Female Character, 19.404 tris),
biblioteca Mint (mint.gg), **CC0 1.0 Universal** verificado na página
de cada modelo. GLB estático sem rig: esqueleto de 35 ossos, pesos,
zonas de cor e LOD longe gerados por
`docs/ferramentas/mint_converter.py`; montagem/identidades em
`scripts/corpo_mint.gd` (mesma API do corpo anterior, animações de
`personagem.gd` intactas). Texturas PBR embutidas com padding do
atlas dilatado (difusa 2048). LOD perto/médio/distante ~19,5k tris,
longe ~4,2–4,6k + proxy de sombra. Referências fotográficas do
usuário entram como **forma e cor** — nunca foto como textura, sem
boné, sem logo. O corpo MakeHuman anterior (`corpo_humano.gd/json`)
fica no repo sem uso (snapshot não apaga arquivo); o histórico abaixo
é dele.

**Correção do print do sofá (2026-12-22 noite):** zona de cor no
shader agora é `varying flat` (interpolada desenhava costura
branca/marrom entre pele/camisa/cabelo); zonas do conversor por
geometria (ombro da camisa não fura mais); pesos do pescoço com
transição longa tronco↔cabeça; peças faciais antigas (calota,
cílios-caixa, sobrancelha-caixa, lábios-esfera) removidas — olho
discreto com íris, sobrancelha em segmentos, lábios da
textura/morph; cavanhaque/barba só na superfície do queixo;
pose sentada com mãos visíveis e cotovelo sem torção. Captura de
regressão: `docs/ferramentas/qa_sofa.tscn` (enquadramento do print).

## Identidade: opção explícita ou inferência

`montar(opcoes)` aceita `"identidade"` (`marley`, `amaric`, `marquise`,
`josias`, `kaick`, `vizinha`, `contaminado`). Quem chama nem sempre
passa (gameplay/mundo montam por opções), então sem a opção o elenco é
reconhecido pela combinação que só ele tem (ex.: óculos+cacheado+
cavanhaque = Kaick; barba+grisalho+idade ≥ 0,85 = Josias; feminino+
comprido+estampa+baixinha = Marquise). Vizinho/sobrevivente genérico
não casa com nenhuma regra e segue com as opções recebidas. A
identidade corrige pele/cabelo/olhos/camisa que vinham genéricos ou
errados nas opções — sem exigir mudança fora de `corpo_humano.gd`.
Recomendação p/ integração futura: passar `"identidade"` explícito nos
atores nomeados e aposentar a inferência.

| Personagem | Referência aplicada |
|---|---|
| Marley (1,90 m) | pele morena clara, olhos castanho-esverdeados, sobrancelha grossa (pintada com pluma + volume fino), lábio cheio, bigode fino, cavanhaque em faixa no queixo com bochecha limpa, cabelo preto ondulado com franja irregular e laterais curtas (orelha aparente), atlético enxuto |
| Amaric (1,88 m) | moreno escuro quente, cabelo preto curto **cacheado** com volume, barba cheia com **grisalho forte no queixo/laterais baixas** e bigode escuro, robusto/acima do peso, sem chapéu, camisa marrom legível |
| Marquise (1,58 m) | pele clara rosada, cabelo **castanho escuro avermelhado** comprido ondulado descendo pelas costas por fora da camisa, rosto redondo, olhos claros, sobrancelha fina castanha, lábio rosado, um pouco acima do peso, blusa verde-azulada com estampa miúda (nunca cor de pele) |
| Josias (1,70 m) | idoso magro, pele **clara bronzeada**, cabelo grisalho **fino** (gap menor, entradas), barba grisalha curta e escura o bastante p/ não virar máscara, postura curvada via opção, camisa de botões, sem boné |
| Kaick (1,75 m) | moreno de pele clara, cacheado curto com volume, óculos (aro/lente/haste/ponte), cavanhaque |
| Vizinha (Marta) | castanho já grisalhando preso em coque, camisa rosa queimado (não gira mais p/ verde-água) |
| Contaminado | pálido doente dessaturado (não verde-zumbi), manchas contidas sem buraco preto, magro/curvado via opção |
| Sobreviventes/vizinhos | opções de quem chama preservadas + variedade determinística por identidade nos eixos que faltavam (Frente AZ abaixo) |

## Problemas dos prints e o que foi feito

- **Cabelo capacete/fragmentado**: borda sem recorte em scallop
  (força da onda de borda 0,15→0,07), mistura com a pele só no fio da
  borda (`pow(peso,3)`), franja do Marley mais regular, fios soltos
  contidos (comprido 24→14, mais curtos), cacheado com volume
  (gap 1,08→1,22), grisalho fino (gap 0,74→0,62), shader de cabelo com
  menos brilho de calota (ALBEDO 1,26→1,12, sheen pela metade).
- **Cabelo comprido dentro da camisa**: a camada `long` nasce colada
  nas costas (z ≥ −6 cm) e ficava dentro da camisa — Marquise lia
  cabelo curto e costas nuas. Agora desce por fora, afastando ao descer.
- **Rosto áspero/sujo**: deslocamento fino do LOD perto contido
  (poro/arco/mandíbula), pele dessaturada no shader e na cor base
  (menos laranja sob luz quente), poro/relevo do shader de pele pela
  metade, fresnel quente contido.
- **Olhos fora da órbita (Amaric)**: o morph de peso sobe a face mais
  do que a correção antiga do landmark (globos ~2 cm abaixo da órbita
  no close). Correção por volume 0,055→0,13; globo recuado e menor,
  íris maior, esclera contida, pálpebra cobrindo o topo.
- **Sobrancelha**: peça 3D enterrava o meio na testa curva (sobravam
  dois pontos pretos) — agora pintada na pele com pluma seguindo a
  testa + peça fina só de volume.
- **Cavanhaque/barba mancha**: centro definido, pluma só na borda
  (mistura 0,38 fixa → `0,08 + pow(peso,2,5)·0,62`), cavanhaque mais
  fino (gap 0,62→0,50), boca livre com recuo maior.
- **Roupa trama de rede**: a UV é o corpo inteiro em 0..1, mas quem
  chama passava `escala_trama 680` / `escala_fio 460–620` (fio de
  ~2 mm que aliasa a 2 m). `tecido.gd` remapeia p/ a faixa que a UV
  sustenta (trama ≤ 240, fio ≤ 210) sem mudar a API; amplitude/relevo
  da trama e contraste de costura/cava/pala contidos, fade por
  `fwidth` mais cedo. Roupa em camada com movimento segue no vertex
  shader (vento/inércia/mola de impulso, clamp anti-atravessar pele).
- **Camisa girando de matiz**: o anti-cor-de-pele (distância < 0,34)
  transformava a camisa rosa da Marta em verde-água e a marrom do
  Amaric em petróleo. Agora só gira genérico realmente cor de pele
  (distância < 0,15 e mesmo matiz), e identidade curada nunca gira.
- **Sombra serrilhada no pescoço**: proxy de sombra inflado 3 mm
  (menos acne sem custo de triângulo).

## Triângulos por personagem × LOD (medido, harness headless)

Qualidade percebida acima de contagem: o LOD perto subdivide só onde
o olho vai (cabeça/mãos, frente/topo do cabelo, centro da barba);
roupa e nuca ficam na malha base com detalhe de material/cor.

| Personagem | perto antes | perto depois | médio | distante | longe | sombra |
|---|---:|---:|---:|---:|---:|---:|
| Marley | 61.650 | 60.379 | 29.293 | 12.336 | 4.450 | 4.107 |
| Amaric | 62.932 | 62.596 | 30.253 | 13.296 | 4.450 | 4.155 |
| Marquise | 63.796 | 63.619 | 30.133 | 13.176 | 4.450 | 4.947 |
| Josias | 62.629 | 62.467 | 30.193 | 13.236 | 4.450 | 4.095 |
| Kaick | 63.122 | 61.887 | 30.465 | 13.060 | 5.126 | 4.155 |
| Vizinha (Marta) | 61.428 | 61.374 | 29.536 | 12.471 | 4.594 | 4.538 |
| Contaminado | 60.547 | 60.169 | 29.293 | 12.336 | 4.450 | 4.107 |

Medido na Frente S (2026-12-17) com as **opções exatas do gameplay**
(Marquise loira de camisa verde-azulada/estampa e Josias de pele
escura/camisa de botões nas opções — a identidade curada corrige
p/ castanho avermelhado e pele clara bronzeada, ver tabela acima;
confirmar com o usuário se a correção é a desejada). Tris **não
subiram** em nenhum personagem: a camada 3D do cavanhaque saiu
(virou pintura com pluma) e devolveu ~1,2 mil tris ao Marley/Kaick.
A contagem varia ±40 tris conforme a ordem de montagem (topologia
de subdivisão cacheada por peça, pré-existente). Cache de montagem
por identidade+LOD com teto de 1,1 M tris e LRU.

## Frente S — close final (2026-12-17)

Restos conhecidos atacados com capturas antes/depois no mesmo
harness (frontal/lateral/close/close 3/4/mãos dos 7 + jantar +
grupo; closes em LOD perto, jantar/grupo em médio, Marley perto):

- **Ilhas claras nas têmporas/linha do cabelo**: a mistura do cabelo
  com a pele clareava p/ pele pura numa faixa larga. Agora a pluma é
  estreita (`pow(peso,3,4)`), mira pele tingida da cor do cabelo, o
  corpo sob o cabelo pinta um anel dilatado de sombra de raiz e a
  testa ganha sombra suave de linha do cabelo. Ilhas sumiram.
- **Orelha escura lateral**: a camada de cabelo colava sobre a
  orelha. Agora a zona da orelha recolhe p/ cima/dentro (fade
  lateral genérico + zona expandida p/ trás, inclusive comprido) e
  o corpo na caixa da orelha é sempre pele. Orelha de pele aparece
  no frontal/lateral de todos; resta aba escura atrás da orelha em
  alguns ângulos e cacos claros junto à orelha do Josias.
- **Topo do cabelo escuro de frente**: mechas com contraste maior e
  lift quente em cabelo preto, brilho de mecha no shader, franja
  descendo mais, onda de borda mais fraca (sem serrilha), SPECULAR
  do cabelo pela metade (grisalho sem brilho de capacete). Ainda é
  camada sólida — sem hair cards, o topo lê mecha pintada, não fio.
- **Cavanhaque no close**: a camada 3D fina virava caco/espinho no
  queixo e no bigode (Marley/Kaick). Removida; cavanhaque vive
  pintado com pluma (bigode fino, alma, faixa no queixo, bochecha
  limpa) p/ qualquer cavanhaque, não só Marley. Barba cheia mantém
  camada, mais fina (gap 0,58→0,42) e com pluma no topo da bochecha.
- **Marquise/Josias nas capturas**: opções exatas do gameplay
  (acima). Marquise: comprido recolhe laterais p/ trás (sem caco na
  mandíbula), gap extra no peito da camisa, olhos menos claros.
  Josias: sem manchas pretas no grisalho, sobrancelha-palito fora
  (peça menor/mais baixa/mais rente; pintada carrega a forma),
  carcela de botões fina com botão pontual (sem risca preta),
  barba grisalha mais escura sem máscara.
- **NPCs/mãos/olhos**: coque da Marta era bola branca solta —
  agora escuro, menor e encostado na nuca; óculos do Kaick menores
  com hastes rente à cabeça; esclera menos branca, íris mais
  escura/menor, pálpebra genérica mais alta (olho menos fechado),
  sobrancelha pintada mais forte na altura certa; cinto sem dentes
  de serra (contorno suavizado + borda enrolada); bolso só no
  vértice (sem blob duplicado do shader); idle com ombro/pulso
  naturais e dedos fechando mais (sem garra); contaminado com
  cabeça menos curvada no close.

Testes headless (Godot 4.3, cópia isolada): elenco completo × 4
LODs + genéricos, personagem (LOD/era/expressão/animação) e tecido
(pool/atualizar/impulso/nível) — 235 verificações, 0 falhas, 0
erros de script. Capturas Xvfb/llvmpipe validam forma/cor, não
FPS/calor/luz do iPhone 13 — veredito continua do aparelho.

## Frente AA — animação contextual + vida NPC (2026-12-17)

Só `personagem.gd`/`tecido.gd` (geometria intacta: tris perto
idênticos antes/depois nos 7 — Marley 60.379, Amaric 62.605,
Marquise 63.433, Josias 62.467, Kaick 61.887, Marta 61.374,
contaminado 60.181, opções do harness). Harness de poses em cópia
isolada + capturas antes/depois mesmos enquadramentos em
`~/workspace/frente-aa-capturas/`.

- **Microvida**: respiração assimétrica (inspira rápido, expira
  devagar) com profundidade irregular por perfil, ofego que continua
  depois de parar de correr, peito expande mais na largura, ombros/
  cabeça atrasam em relação ao peito; transferência de peso por
  eventos (segura ~3,5–8,5 s, transfere em ~1,5 s; perna livre solta
  joelho e gira o pé) no lugar do seno sincronizado de 30 s; cabeça
  em mola (acelera/desacelera), sacadas que decaem, piscar assimétrico
  (fecha rápido/abre devagar) com piscar-duplo e piscar na troca de
  olhar; dedos em cascata relaxada, pulso solto, assimetria de ombro.
  Bob vertical da respiração caiu de 20 mm p/ ~10 mm (idle) e de
  45 mm p/ ~20 mm (cansado) — respira sem flutuar.
- **Secundário**: mochila em mola própria (atrasa na aceleração/
  parada/curva/impacto, quica com a passada, gira pelo topo sem
  enterrar nas costas; pico ~0,17 rad na parada, assenta a zero);
  tecido e cabelo com molas diferentes (`atualizar(..., perfil)`:
  roupa lenta/pesada viaja ~2,2 cm, cabelo leve/rápido ~1,7 cm e
  assenta antes — antes idênticos e o pico só vinha depois de parar);
  onda do vertex shader viaja até a ponta (fase por peso); clamp
  anti-atravessar a pele 60%→50% do gap; `aplicar_impacto` agora
  empurra roupa/cabelo/mochila junto com o tronco.
- **Transições sem pop** (ângulo real entre frames, harness):
  gesto idle interrompido por andar 2,62→0,11 rad/frame; gesto do
  diretor trocado no meio 0,99→0,10 (crossfade 0,28 s); reiniciar a
  mesma animação 0,24→0,016 (crossfade também no restart); parar
  animação 0,106→0,069 (saída mais lenta); gesto natural inteiro
  0,039. Folga braço×tronco nos gestos idle (cápsula aprox.):
  limpar ombro −11 cm→−0,3 cm, cruzar +0,8→+4,0 cm, coçar
  −7,8→−3,0 cm (contato no cabelo), nuca −5,3→−2,0 cm (contato).
- **Passada casada com a velocidade**: comprimento do passo cresce
  com v e a amplitude do quadril é derivada dele (`asin(passada/2L)`,
  L = quadril→tornozelo real). Razão excursão do pé × distância do
  corpo: andar 1,43→0,98, correr 1,22→1,00, recuar 1,27→1,00,
  lateral 1,19→1,00, devagar 0,83→0,98, diagonal 1,35→1,00.
  Balanço de braço acompanha a passada (andar ~0,27 rad).
- **Indivíduo**: seed por pessoa (opção `semente_anim` > identidade
  do elenco fixo > instância p/ contaminado/vizinho/sobrevivente):
  fase de respiração/vento/tremor/conversa, frequência/profundidade
  de respiração, preferência/amplitude de apoio, assimetria de ombro,
  ritmo de piscar e relógios iniciais próprios. Trajetória de
  microvida de 6 vizinhos idênticos: RMS entre pares 0→~13 mm;
  4 contaminados 0→~16 mm (antes: clones sincronizados).
- **Custo/LOD**: `_animar` ~150 µs/frame na VM antes e depois (ruído
  da VM compartilhada cobre a diferença; sem alocação nova por frame
  fora de gesto ativo), tecido ~4 µs igual. LOD de animação intacto:
  longe amostra ~15 Hz com tempo inteiro e telegraph segue full-rate
  (progresso 1,0 aos 0,45 s mesmo em LOD longe). Testes headless:
  harness AA 12/12, IA+sistemas 83/83, core 87/87, 0 SCRIPT ERROR.

## Frente AP — roupa/cabelo/rosto no close (2026-12-17)

Só `personagem.gd`/`corpo_humano.gd`/`tecido.gd`. Capturas
antes/depois mesmos enquadramentos (rosto frente/lateral, torso,
inteiro dos 7 + mochila costas/frente, falando, gesto) em
`~/workspace/frente-ap-capturas/` (`antes/`, `depois/`,
`comparativo_*.jpg`, harness/rodar.sh). Pose de idle varia um tico
entre rodadas (rng do personagem); câmera/luz/opções são as mesmas.

- **Detalhe único, sem duplicar**: bolso de peito, cava, braguilha,
  bolso frontal, joelho gasto e cadarço viviam na cor do vértice E
  no shader de roupa, deslocados — duas linhas = risca/mancha no
  close. Shader ficou com gola/punho/barra (banda + sombra fina de
  aresta = espessura legível), bolso traseiro, sola e furo de cinto.
  Banda/pesponto/costura do vértice, dobra (vértice+shader), sujeira
  e estampa da Marquise contidos; camisa menos balão (gap
  2,05→1,78) e sem imprimir peito/músculo (offset de peito pela
  metade, folga feminina maior); calça 1,62→1,58, tênis 1,9→2,05.
  Roupa sem lift de albedo e SPECULAR 0,15→0,08 (menos plástico).
- **Mochila**: corpo/bolso/tampa macios em tecido (esfera achatada,
  não caixa flutuante), fita vertical com fivela metálica, alças em
  fita achatada descendo sobre o ombro até o peito (antes ficavam
  dentro do torso). Sem logo/marca. Clamp AA do tecido intacto
  (50% do gap); gesto/falando nas capturas sem tecido atravessando.
- **Cabelo**: mecha com mais contraste de cor/relevo e direção de
  fio no shader, sem lift que branqueava o grisalho (ALBEDO
  1,17→1,05, roughness mínima 0,66→0,78, sheen contido) — Josias
  saiu do capacete branco/prateado p/ grisalho fosco quente com fio;
  entrada do grisalho suave (sem fenda no topo); franja do Marley
  irregular e assimétrica; cacheado sem espinho (ruído do gap
  contido); aba sobre a orelha sobe p/ a linha do fade (laterais
  curtas, orelha aparente); comprido da Marquise desce em rampa
  atrás da mandíbula abraçando as costas (lasca em laço atrás da
  orelha reduzida — ainda há ponta lateral na altura da mandíbula
  no frontal, é o limite da camada sem hair cards); coque da Marta
  menor, encostado e fosco.
- **Barba**: camada mais rente e suave (gap 0,42→0,30, suavização
  3→5), pluma da bochecha mais larga, grisalho do queixo do Amaric
  e barba do Josias contidos — menos máscara/caco, sem prometer
  fio individual.
- **Pele/rosto**: dessaturação maior e menos oleosidade/fresnel
  quente (menos laranja), poro com relevo contido (rosto menos
  áspero), calor de bochecha/orelha e sobrancelha pintada contidos,
  manchas do contaminado sem leopardo; íris maior e mais à frente
  (disco cheio, menos crescente branco), córnea menos leitosa,
  pálpebra/cílios mais altos e finos, sobrancelha-peça mais rente
  e fina (sem graveto; a pintada carrega a forma), lábios em
  largura humana (~42 mm; antes ~23 mm lia boca pequena na fala).
- **Tris perto caíram** (peças do rosto seg 20→18 compensam fios/
  subdivisão que a nova forma move): Marley 60.379→59.313, Amaric
  62.596→61.518, Marquise 63.619→62.598, Josias 62.467→61.398,
  Kaick 61.929→60.676, Marta 61.374→60.198, contaminado
  60.181→59.061. Médio/distante/longe idênticos; sombra idêntica
  (Marta 4.538→4.458, coque). Mochila: ~+0,5 mil tris só quando
  anexada (esferas/cápsulas baixas), fora da contagem do elenco.
- **Adendo AM**: canal do diretor aceita `olhar_limpar`
  (→ `limpar_olhar()`) e `expr_limpar` (→ neutro; `expr_neutro` já
  existia e segue). Sem isto o olhar de uma cena vazava p/ seguinte.
- Testes: harness AP 71 verificações (elenco×4 LODs, genérico,
  personagem expressão/animação/era/LOD/mochila, tecido pool,
  olhar/expr limpar), 0 falhas, 0 SCRIPT ERROR (Xvfb e headless).

Restos honestos do close: cabelo continua camada sólida (mecha
pintada/relevo, não fio com alpha), orelha em sombra da calota lê
escura no lateral, Amaric ainda mostra crescente branco quando
olha p/ baixo, gola segue a fronteira dos triângulos (serrilha
fina na aresta) e a camisa ainda acompanha o tronco mais que um
tecido real cairia. llvmpipe ≠ iPhone: forma/cor validadas aqui,
luz/FPS/calor só no aparelho.

## Frente AZ — vizinhos/sobreviventes/contaminados (2026-12-17)

Só `personagem.gd`/`corpo_humano.gd`/`tecido.gd`. Capturas grupo
antes/depois mesmos enquadramentos (7 vizinhos, 4 sobreviventes,
4 contaminados, grupo de 11; médio + perto p/ sobreviventes/
contaminados) em `~/workspace/frente-az-capturas/` (`antes/`,
`depois/`, `comparativo_*.jpg`, harness/rodar.sh), opções exatas do
`mundo.gd`/`gameplay.gd`.

- **O clone era de porte, não de cor**: os 11 já tinham altura/pele/
  camisa/estilo próprios, mas volume/largura/ombros/etnia/barba/
  cavanhaque/calçado/botões/estampa/olhos/postura eram TODOS default
  — 11 corpos idênticos de silhueta. Os 4 contaminados dividiam
  cabelo/calça/largura/estilo/idade de classe.
- **`CorpoHumano.aplicar_variedade(opcoes)`** (fonte única; montar
  chama dentro, personagem chama antes p/ sincronizar material/
  postura/cansaço, pré-aquecimento deriva igual): seed FNV da
  identidade + altura/pele/camisa quantizados, eixos independentes
  quantizados em conjuntos pequenos. Identidade de pessoa
  (`vizinho_*`/`vizinha_*`/`sobrevivente_*`) preserva o que quem
  chama deu e preenche o resto (porte 0,86–1,18, etnia com viés leve
  do tom de pele, grisalho parcial por idade, barba/cavanhaque,
  tênis/bota+cor, botões, estampa, cinto, olhos, postura). Classe
  (contaminado/genérico) varia também cabelo/calça/estilo/idade/
  feminino/altura que eram default — os 4 contaminados viraram:
  castanho de barba e bota, alto de botões e cavanhaque, careca
  idoso de barba grisalha, mulher de cabelo comprido.
- **Elenco principal nunca tocado**: marley/amaric/marquise/josias/
  kaick/vizinha (Marta), explícito ou inferido, voltam intactos da
  variedade (check de igualdade no harness); tris do elenco
  idênticos antes/depois nos 4 LODs. Genérico sem identidade é
  carimbado `generico` p/ cavanhaque derivado não cair na
  heurística do Marley na remontagem; personagem injeta balde
  `semente_variedade = instância % 8` só p/ genérico idêntico não
  clonar lado a lado (teto: 8 assinaturas por opções iguais).
- **Roupa nunca cor de pele no fundo inteiro**: o anti-cor-de-pele
  só valia p/ identidade vazia — vizinho/sobrevivente com identidade
  explícita passava (camisa mostarda do conversa, calça marrom da
  regadora/varredor lendo perna nua). Agora camisa E calça do fundo
  escurecem+saturam p/ tecido tingido quando perto da pele no mesmo
  matiz e saturação apagada (laranja vivo da passeando fica: lê
  tecido). Sem logo em peça nenhuma.
- **Depois**: sobrevivente/contaminado com camisa/calça/calçado
  desbotados, rasgo contido pintado (~6 cm, núcleo gasto + borda
  desfiada na camisa e num joelho, posição do indivíduo, zero tri
  novo), desgaste de borda no shader de tecido (0,55; pool reseta
  sujeira/desgaste p/ não vazar pro próximo NPC), postura 0,20–0,52
  e cansaço 0,35–0,70 (respiração/piscar/ombros do personagem).
  Contaminado com palidez por indivíduo (0,20/0,30/0,40) em alvo
  quente dessaturado — pálido doente, sem verde-zumbi.
- **Cache não explode**: grupo de 11 = 11 chaves em longe, 22 com
  médio, 33 com perto, antes E depois (tris de cache 1.026.278 →
  1.036.698, teto 1,1 M; brutas no teto de 6). Remontar os 11 em
  longe: 11 acertos, 0 chave nova. Pré-aquecimento dos 4
  contaminados acerta no montar via personagem (4/4). Assinaturas
  de variedade: 15/15 distintas; baldes genéricos 8/8.
- **Tris perto do fundo não subiram de faixa**: antes 58.590–61.893,
  depois 58.731–61.767 (barba cheia soma ~2,7 mil em quem ganhou;
  careca/sem cinto devolve em outros). Sombra igual.
- Testes headless/Xvfb (Godot 4.3, cópia isolada): harness AZ 80
  verificações (cache 11×LOD, pré-aquecimento, assinaturas,
  idempotência, elenco protegido, anti-cor-de-pele, tris fundo+
  elenco×LOD, personagem fundo LOD longe→médio→perto→longe),
  0 falhas, 0 SCRIPT ERROR.

Limites: variedade é de eixos combinados sobre a mesma malha base —
rosto continua o mesmo modelo com morphs de etnia/idade/porte, não
15 esculturas; rasgo é pintura contida, não tecido aberto com pele
por baixo; quem troca de era no mesmo nó mantém os eixos derivados
da primeira montagem (sujeira muda, rasgo não nasce na troca —
vizinhos de antes/depois são nós separados no mundo). llvmpipe ≠
iPhone: forma/cor validadas aqui, luz/FPS/calor só no aparelho.

## Frente BM — facial/fala close (2026-12-17)

Só `personagem.gd`/`corpo_humano.gd` (`tecido.gd` intacto).
Capturas fala 3 tempos × 7 + expressões (neutro+7) × 7 em
`~/workspace/frente-bm-capturas/depois/` (montagens
`montagem_fala_3tempos.jpg`/`montagem_expressoes.jpg`, harness
`harness_bm.gd`/`rodar.sh`, log com os números). **Tris perto
idênticos antes/depois nos 7** (Marley 59.313, Amaric 61.518,
Marquise 62.598, Josias 61.398, Kaick 60.676, Marta 60.198,
contaminado 59.730 nas opções do harness): nenhuma peça nova —
a cavidade é a antiga `LinhaBoca` escurecida/recuada.

- **O boneco era a boca escalar inteira**: `scale.y` até 2,44
  inflava os dois lábios simétricos, pausa binária saltava
  6,8–7,5 mm num frame, sobrancelha imóvel falando, cabeça em
  seno de ±0,144 rad de pitch e o MESMO envelope p/ todo o
  elenco. Agora a boca abre por peças: lábio inferior desce
  como mandíbula (até ~6 mm) e recua, superior sobe ~2 mm,
  cavidade escura abre entre eles avançando p/ frente da pele
  (sem furo na malha, recuada ela sumia e o vão mostrava pele),
  lábios afinam ao abrir, largura acompanha a vogal, abertura
  negativa aperta os lábios (raiva/tristeza). Sem dente p/
  atravessar e lábio inferior longe do queixo.
- **Sílabas por eventos com perfil**: duração/amplitude/largura
  por sílaba, consoante fecha, tônica abre e levanta a
  sobrancelha (com assimetria), soltura no fim da sílaba, pausa
  de frase com boca fechada + piscar provável + micro-pose de
  cabeça nova. Amaric sílaba 0,24–0,36 s/amplitude 0,52 (grave
  lento), Marquise 0,12–0,19 s/1,0 com sobrancelha 1,3×,
  Josias pausas 0,55–1,15 s, Kaick 0,11–0,17 s, Marta
  0,15–0,22 s/0,85, Marley contido 0,58. Seed do indivíduo:
  elenco repete o ritmo próprio, fundo não fala em coro.
  `definir_fala_amplitude(0..1)` aceita o envelope real da voz
  sintética por frame (integração AQ/gameplay); −1 = procedural.
- **Números (6 s falando a 60 fps, olhando interlocutor)**:
  distância entre lábios repouso ~7 mm → máx. Marley 12,6,
  Amaric 12,0, Marquise 14,0, Josias 12,4, Kaick 13,5, Marta
  12,9, contaminado 12,6 mm; maior salto/frame 1,1–2,6 mm
  (antes 6,8–7,5); picos de sílaba 7–15 conforme o perfil;
  sobrancelha varia 0,9–1,9 mm falando (antes 0); faixa de
  pitch da cabeça 0,016–0,047 rad (antes 0,144), roll
  0,014–0,024 (antes ~0,073) — micro-movimento por frase +
  aceno acoplado à abertura, sem balançar. Tempos capturados
  reproduzem a série (t1 ~7,1–7,7, t2 ~7,9–9,3, t3
  ~11,7–13,1 mm).
- **Expressão sem pop**: ataque/soltura por expressão (surpresa
  rápida, tristeza lenta, sofrimento solta devagar), mistura
  normalizada a partir do neutro (ordem do dicionário não manda
  mais, dor+medo não estoura), sobrancelha gira menos (0,34×) e
  translada junto — canto externo não sobe na raiva, sem
  gangorra/graveto — e junta no corrugador. Maior passo/frame
  na entrada: sobrancelha ≤1,2 mm, boca ≤0,7 mm nos 7×7.
- **Olhos**: piscar viaja pela pálpebra (desce/estica, cílios
  acompanham) e o globo achata só até ~0,57 (antes íris a 0,10);
  expressão sobe/desce a pálpebra; sacada encolhe falando com
  interlocutor e piscar concentra nas pausas de frase. Íris da
  Marquise nascia ~24 mm acima da órbita (olho fechado no
  close): globo desce 24 mm só nela (varredura dy nas capturas;
  avançar o globo/íris criava disco na testa do Josias e foi
  revertido). Íris de Amaric/Marta/Josias segue pouco legível
  no close llvmpipe (pré-existente, órbita/landmark — não é
  regressão BM e não foi mexido p/ não quebrar identidade).
- **Contaminado**: tremor facial contido (sobrancelha ≤0,55 mm,
  pálpebra/boca vibrando em produto de senos, cabeça treme
  metade do corpo — faixa de pitch 0,075 rad em perseguição).
  Boca das animações do diretor (mastigar/tossir/chamar/aberta)
  virou abertura por peças misturada com a facial.
- Testes: harness BM 134 verificações (fala/expressão/piscar
  ×7, API, amplitude externa, LOD longe falando), 0 falhas,
  0 SCRIPT ERROR (headless e Xvfb).

Limites: sem blendshape/mandíbula óssea — queixo e bochecha não
deformam, a mandíbula é o lábio inferior descendo; cavidade é
oval escuro sem dentes/língua (close extremo de boca escancarada
ainda lê peça); envelope procedural não conhece o fonema — o
casamento fino com a voz depende de quem chama alimentar
`definir_fala_amplitude`. llvmpipe ≠ iPhone: forma/ritmo
validados aqui, luz/FPS só no aparelho.

## Frente BY — porte de arma / empunhadura (2026-12-17)

O prop da Frente BO (faca/pistola/espingarda preso em `pulso_d`,
visível só o equipado) pendurava numa mão só com o braço solto:
espingarda horizontal na coxa, dedos abertos, agachado o cano
subia. Agora `personagem.gd` tem camada de porte em
idle/locomoção/agachado, abaixo da escalada e da animação do
diretor na pilha de poses:

- **API**: `definir_arma_porte("faca"|"pistola"|"espingarda"|"")`
  (+ leitura `arma_porte()`/`arma_porte_atual`). Valor desconhecido
  vira `""`. Trocar de arma cruza as poses (~0,3 s), entrar/sair
  tem fade de peso — nenhum corte.
- **Integração gameplay (1 linha, onde o prop já sincroniza)**:
  em `_sincronizar_arma_mao()`, junto do liga/desliga dos props:
  `_corpo_marley.definir_arma_porte(equipada if _etapa != Etapa.PROLOGO else "")`
  — é a única chamada necessária; o resto é automático.
- **Poses** (Marley vulnerável, não soldado; câmera costas
  quadril-pra-cima lê coronha/cotovelo): faca baixa contida junto
  à coxa, lâmina pra baixo-frente, esquerda livre; pistola numa
  mão baixa na frente do quadril, cano pra baixo-frente, cotovelo
  recolhido, tremor fino no idle, sem mira de duas mãos;
  espingarda em duas mãos atravessada no quadril — direita na
  empunhadura, coronha pra trás ao lado da coxa (fora da mochila),
  esquerda atravessando a barriga até o guarda-mão, cano diagonal
  pra esquerda-baixo-frente, tronco gira um tico com o peso e a
  cabeça compensa. Dedos fecham na empunhadura (esquerda só na
  espingarda; faca/pistola deixam a esquerda relaxada).
- **Dinâmica**: balanço contido da passada (braço armado não
  balança livre), respiração no ombro, ponta quica correndo,
  agachado empurra as mãos pra frente compensando o tronco,
  cansaço/dor derrubam o porte (arma pesando). Gesto idle não
  dispara com arma na mão e a conversa gesticula quase só com a
  cabeça.
- **Solta sozinho** (peso zera e volta ao fim, sem o gameplay
  desligar): escalada/climb, qualquer animação do diretor
  (`trocar_equipamento`, `recarregar`, `pegar_objeto`,
  `examinar_objeto`, `mirar_arma`, cutscene), gesto do diretor,
  sentado, carregando, morto. Trocar/recarregar continuam iguais
  (a animação mistura por cima do porte que sai em fade).
- **Medido** (harness BY, Marley `medio`, prop idêntico ao do
  gameplay, idle): mão direita y 0,89→1,00 (faca), 0,90→1,04
  (pistola), 0,90→1,05 (espingarda); direção da arma de
  (+0,12..+0,19 em y, cano subindo) pra −0,32/−0,33/−0,14
  (baixo-frente); ponta y 0,89→0,85 / 0,88→0,92 / 0,91→0,90 com a
  espingarda diagonal (dir x −0,71); pulso esquerdo ao centro do
  guarda-mão 0,63→0,15 m idle, 0,64→0,14 andando, 0,75→0,07
  agachado; segmento da arma a ≥0,33 m do eixo do tronco nas 9
  combinações arma×pose (não atravessa torso/mochila). Tris
  inalterados: 29.293 (`medio`) antes e depois — é só pose.
- **Testes**: harness BY 31 verificações (3 armas ×
  idle/andar/agachar × costas/frente/lado, API inválida/vazio,
  climb solta e volta, trocar/recarregar tocam e terminam,
  carregando solta), 0 falhas, 0 `SCRIPT ERROR` (Xvfb e headless
  da cena principal). Capturas antes/depois em
  `~/workspace/frente-by-capturas/` (comparativos + folha-resumo).

Limites: sem IK real — FK calibrada pro prop em `pulso_d` (cano em
+Z do osso; o pulso compensa o antebraço p/ o cano não subir).
O pulso esquerdo fica a ~14 cm do centro do guarda-mão em pé
(dedos chegam perto; agachado encosta) — fechar esse resto pede
IK de duas mãos ou mover o prop, que é do gameplay. Porte é do
Marley/elenco que chamar a API; NPC sem chamada não muda. A pose
não mira: disparo continua resolvido pelo gameplay como antes.

## Limites honestos

- Não é escultura AAA de estúdio: sem hair cards com alpha, sem SSS
  real (fresnel quente aproximado), sem blendshapes de expressão —
  rosto ganha por forma/cor/peças, não por textura fotográfica.
- Montagem fria custa ~0,65–1,1 s por identidade+LOD na VM de
  desenvolvimento (CPU compartilhada); no iPhone 13 tende a ser menos,
  mas troca de LOD/era continua dependendo do cache p/ não travar.
- Kaick ainda não é instanciado em cena pelo gameplay (só placeholder
  nos bastidores do capítulo 1); a identidade está pronta p/ quando
  entrar — opções esperadas: 1,75 m, cacheado, óculos, cavanhaque.
- Veredito final é do aparelho: capturas Xvfb (llvmpipe) validam
  forma/cor/identidade, não FPS/calor nem a luz exata do Xogot.

## Rodada casa+corpos (prints 22/12 23:45)

- **Fronteira sem dente de serra**: zona dura por vértice + shader
  flat desenhava serrilhado em nuca/ombro/cintura. O conversor agora
  grava (zona, zona2, mistura) por vértice; o shader mistura só a
  fronteira (~1 anel). Gola/ombro/costas forçados por geometria
  (pescoço = cilindro central), orelha pele, gola da camisa como
  anel no tronco.
- **Rosto legível**: albedo de pele/cabelo das identidades clareado
  (Marquise castanho, não massa preta), fill de rosto da mesa/sala
  mais forte e do lado da câmera (`luz_rebote_familia.tscn`), íris
  castanho-esverdeada p/ Marley/Marquise, peças do olho recuadas
  (bits flutuando no perfil), óculos do Kaick encostados.
- **Cabelo com volume**: calota paramétrica sobre o crânio (franja
  irregular, laterais curtas, nuca baixa, cachos por deslocamento,
  mechas claras por vértice — referência nova do Marley), comprido
  da Marquise mais fino. Colar fino com pingente no Marley, sem logo.
- **Mãos**: modelo encolhido além do pulso no conversor (×0,90/×0,92)
  e pulso sentado girado p/ palma sobre a coxa.
- **Casa**: mesinha rosa saiu do primeiro plano (atrás do braço do
  sofá, tint madeira) e almofadas foram p/ as pontas/encosto, sem
  atravessar a perna.
- Limites: semelhança fina continua aproximação sobre modelo genérico
  (sem escultura dos rostos); cabelo é calota com forma, não fios;
  mãos seguem o ponto fraco do modelo. Veredito é do iPhone 13.
