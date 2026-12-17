# Cinzas de Aracaju — Godot/Xogot

Jogo 3D de sobrevivência/drama em terceira pessoa, ambientado em Aracaju
destruída. Protagonista: **Marley** (18 anos, 1,90m, olhos verdes,
cavanhaque, cabelo ondulado médio no corte social). Capítulo 1: até
encontrar **Kaick**.

> **Estado atual: PERSONAGENS REAIS + ESCALADA + FÍSICA + VISUAL +
> OTIMIZAÇÃO (2026-12-16).** Corpo humano real MakeHuman CC0 em todos
> os personagens (Marley >100 mil triângulos de perto), subir
> obstáculos pequenos/médios/grandes, roupa em camada com tecido,
> física corrigida, visual PBR procedural e otimização medida
> antes/depois (docs/otimizacao-medicoes.md).
> Cutscene inicial com o roteiro do autor (docs/prologo-roteiro-usuario.md):
> uma noite qualquer — notícias da guerra, jantar com a família (piada do
> Amaric), sofá/WhatsApp com o Kaick, último momento com o pai e a
> explosão. Depois: apagão de dois dias, escombros, pertences, rádio
> fragmentado do Amaric, recomposição e a sequência até o Mercado Ultra.
> A Farolândia segue construída sobre a planta do bairro (canais 3, 4 e 5).
> Personagens são o **modelo humano real** (MakeHuman CC0 embutido
> como texto em assets/corpo_humano.json, sem binário); cenário e
> áudio seguem construídos em código.

## Como testar no Xogot (iPhone)

1. Com o **Xogot Pro**, primeiro teste o **pull direto** no painel Git
   do projeto já clonado. Se o painel abrir vazio (aconteceu no
   aparelho do autor antes do Pro), o método garantido é: **apagar o
   projeto** na tela inicial (pressionar e segurar → Apagar — o jogo
   está salvo no GitHub) e **clonar de novo**:
   ícone de download → **Clonar Repositório...** → colar a URL
   `https://github.com/tn78rw2n5n-lgtm/Cinzas` (usuário
   `tn78rw2n5n-lgtm` + token pessoal gerado pelo próprio autor em
   github.com/settings/tokens, escopo `repo`).
2. Abra o projeto clonado (se perguntar da versão do Godot, **Continuar**).
3. Toque em **Play/Jogar** — abre no menu do farol.
4. **Iniciar campanha** entra no prólogo (dá pra pular com o botão
   "Pular ▸" — cai direto acordando nos escombros).

## O que tem nesta rodada

- **Menu limpo**: farol da Farolândia destruído (torre octogonal em faixas
  preto/branco, inclinada e quebrada), feixe de luz girando, neblina,
  folhas voando, **violino melancólico suave** sintetizado em código
  (melodia original) + vento. Só "Iniciar campanha" e "Opções".
- **Opções persistidas**: sensibilidade da câmera, volume, dificuldade
  (Fácil/Normal/Difícil) e qualidade gráfica
  (Baixa/Média/Alta/**Automática** — ajusta por FPS com tetos pro iPhone 13,
  sem crashar).
- **Farolândia sobre a planta** (reconhecível, sem copiar literalmente):
  **Av. Josino José de Almeida** como rua principal, **Av. Murilo Dantas**
  cruzando a leste com canteiro central, avenidas dos canais com ciclovia,
  blocos de 4 pavimentos do **Conjunto Augusto Franco**, casas térreas e
  sobrados com varanda/portão (mais inteiros longe do epicentro, destruídos
  perto), comércio na fileira norte (farmácia, padaria, posto de saúde,
  escola com quadra, mercearia), **Mercado Ultra**, **UNIT** e o **farol
  antigo** ao longe na Praça Tenente Domingues Fontes. Casa do Marley no
  meio do quarteirão, interior explorável. Limites só físicos (prédio
  desabado, carros empilhados, muros, canais) — **zero parede invisível**.
- **Canais 3, 4 e 5** (os reais do Augusto Franco): Canal 3 na
  Av. Caçula Barreto com a ponte da Josino **quebrada** bloqueando o oeste;
  Canal 4 ao norte (Josino/Adel Nunes) com ponte íntegra na Murilo e o
  norte soterrado; Canal 5 ao sul (Av. Dr. José Tomaz D'Ávila Nabuco) com
  **caçamba atravessada** no beco da Rua Agenor Machado — travessia
  opcional pra **Praça Acrísio Garcez**. Leito com água suja escorrendo,
  taludes/muretas de concreto, ciclovia, pneus e lixo nas margens; cair
  dentro tem rampa de entulho pra sair.
- **Vegetação e vida**: mangueiras, coqueiros, flamboyants e amendoeiras
  (queimadas perto do epicentro, vivas longe, copas balançando no vento),
  mato/grama/pedras em MultiMesh, fogo e fumaça nos carros queimados,
  poeira suspensa, pássaros ao longe, fios caídos, pessoas caídas
  cobertas. Materiais com textura procedural (ruído) — asfalto rachado,
  concreto e parede suja sem asset binário.
- **Desempenho**: LOD por distância de desenho, MultiMesh pra vegetação e
  janelas dos blocos, qualidade Baixa/Média/Alta/Automática reduzindo
  partículas, vegetação densa e decorativo distante sem crashar.
- **Personagens reais** (MakeHuman/MPFB2 CC0, malha única com
  skinning, dedos unidos à mão, morphs de identidade): Marley 1,90m
  olhos verdes/cavanhaque/cabelo social, Amaric negro alto acima do
  peso sem chapéu, Marquise loira baixinha olhos verdes, Josias idoso
  magro, Kaick 1,75m cacheado/óculos/cavanhaque (pronto, entra no
  encontro), Dona Marta e contaminado com variação. **Polígonos
  medidos por personagem**: perto (subdivisão) **149–151 mil tris**,
  médio (malha completa) **~40 mil**, longe **~4,4 mil**. 100k em
  todo mundo ao mesmo tempo mataria o iPhone 13 (a sombra dobra o
  custo): perto é pra quem está perto da câmera, com orçamento por
  qualidade (Baixa 0, Média 1, Alta 2) — o Marley é sempre o primeiro.
- **Detalhe onde o olho vai** (passada final de polimento, a pedido do
  autor: usar bem os ~146 mil polígonos pra parecer gente de verdade,
  não bloco mais liso): rosto com íris natural (sem neon), anel
  limbal, pupila, brilho de vida, pálpebra + **cílios**, sobrancelha
  no lugar, asa do nariz/sulco sombreados, lábios contidos, cavanhaque
  com volume e boca livre; **óculos do Kaick virados pra frente**
  (estavam deitados atravessando os olhos); cabelo com volume no topo,
  lateral curta, franja ondulada irregular, costeletas e mais fios
  soltos; **pele com shader próprio** (poro/micro-relevo, oleosidade
  na zona T, veia/tendão do antebraço, sujeira de cinza nas
  extremidades, fresnel quente aproximando SSS sem fingir SSS);
  **unhas** nos dedos (malha única com skinning); roupa mais solta
  (não imprime mais o peito) com **gola canelada, punho, barra
  enrolada, bolso de peito, costura da cava e pala das costas** na
  camisa, **braguilha, bolsos frontais/traseiros, joelho gasto** na
  calça, **cadarços, sola e calcanhar** no calçado, furos do cinto,
  dobras com vinco e trama sem moiré — tudo por zona no shader de
  tecido, seguindo o corpo, com o movimento de barra/manga preservado.
  Medido depois: perto **148,9–151,4 mil tris** (Marley 148.912),
  médio **~39,5–40,2 mil**, longe **4.462** (inalterado); sombra por
  proxy ~4,2 mil. O custo novo é detalhe de superfície, não polígono
  inflado: +~1,5 mil tris de cílios/unhas/fios no perto.
- **Animação**: andar/correr naturais (braços com atraso, ombros
  contra-rotando o quadril, transferência de peso, pé rolando),
  idle vivo sem atravessar o corpo, sentado/falando/rindo no prólogo,
  dedos que fecham, e **subir obstáculos** em três animações por
  altura (pequeno vault / médio joelho / grande puxada) com
  antecipação, apoio, transferência e absorção — botão contextual
  "Subir/Passar por cima" perto de muro, mesa, caçamba, escombro.
- **Roupa em camada** deslocada da superfície real (não PNG colada),
  com trama/costura/sujeira procedurais e movimento de tecido nas
  bordas (vento, inércia, gravidade) por shader.
- **Física corrigida**: sem atravessar parede/teto/móvel, sem
  tunneling correndo, deslize em parede/canto, step-up só até 0,36m
  com teto livre verificado, agachar sob teto baixo, câmera com
  varredura esférica sem atravessar cenário (enquadramento aprovado
  intocado).
- **Visual extremo (equivalentes honestos do Mobile)**: PBR
  procedural completo (albedo/normal/ORM/altura, parallax perto,
  triplanar), GI aproximada (céu IBL, preenchimento, rebote,
  AO assado, probes), feixes volumétricos por shader + poeira, fog,
  decals procedurais, vegetação com vento dessincronizado, ACES +
  grading dessaturado. Não existem no renderer Mobile: SSAO/SSIL/
  SDFGI/VoxelGI/fog volumétrico/SSR/TAA/FSR; não existem no Godot:
  DLSS/XeSS/Nanite/virtual texturing/tessellation — substitutos
  acima, sem fingir.
- **Otimização medida** (docs/otimizacao-medicoes.md): culling por
  distância/importância, chunking de MultiMesh, LOD com orçamento,
  resolução dinâmica adaptativa com histerese, MSAA, sombras por
  importância. Antes→depois (Alta): mercado 94,7k→54,2k tris (−43%),
  prólogo interior 161k→110k (−32%), rua 133k→101k; Baixa melhora
  draw calls e tris em todos os pontos. Estabilidade primeiro.
- **Prólogo jogável em cutscene** (roteiro do autor, diálogos exatos,
  letterbox, câmeras dirigidas, pulável): tela preta com TV → notícias da
  guerra Brasil×EUA → jantar natural com Amaric, Marquise e Josias (a
  piada do computador) → sofá e WhatsApp com o **Kaick** → último momento
  banal com o pai na porta → explosão (clarão, tremor, silêncio, zumbido)
  → corte pra preto e apagão de dois dias. Casa decorada e texturizada
  nas duas eras (piso, tapete, quadros, cortina, TV ligada, jornal com
  manchete, mesa posta, varal, ventilador girando; depois, destruída).
- **Sequência obrigatória do início**, na ordem: acordar e sair dos
  escombros ferido → pertences na casa **sem marcador** (mochila menor,
  com forma e alças; faca, garrafa; foto da família opcional) → **rádio
  no meio dos escombros** com o Amaric fragmentado ("Marley*]€'&/@38:
  s...corro$2'elaksj... estou na Barr2&3&&3") e corte definitivo →
  Marley associa as peças e se recompõe (Barra dos Coqueiros + Kaick na
  quadra da escola) → porta de madeira carregada e apoiada como ponte
  sobre o vão da rua → voz entre os escombros → resgate da **Dona Marta**
  com diálogo → Mercado Ultra como destino nascendo da conversa →
  primeiro contato com contaminado em suspense (som e vulto).
- **Menu vivo**: Praça Tenente Domingues Fontes completa (rotatória,
  bancos, luminárias, placa), prédios do Augusto Franco e torres atrás
  do farol, texturas PBR procedurais, feixe do farol girando com
  volumetria varrendo a praça, vento com folhas/papéis/copas, pássaros,
  fumaça distante, nuvens e grilos — menu continua limpo, só título +
  Iniciar campanha/Opções.
- **Áudio sintetizado**: violino do menu, vento, chiado do rádio, passos,
  som do contaminado. Nenhum arquivo de áudio binário.
- **Polimento (rodada de 2h)**: direção de câmera por cena no prólogo
  (planos nomeados, cortes entre quem fala, deriva lenta, FOV por plano),
  tempos de legenda proporcionais à fala, com intervalo/respiro entre
  cada fala (0,35–0,80s conforme o contexto; prólogo ~6,6 min sem pular,
  nenhuma fala cortada e nenhuma fala em cima da outra), WhatsApp visual com bolhas, família sentada à
  mesa/sofá com gestos de conversa e risada, personagens com identidades
  mais próximas (cabelo social do Marley, Amaric sem chapéu, Marquise
  loira, Josias curvado suave, Kaick pronto: cacheado/óculos/cavanhaque),
  casa/mapa/HUD refinados e áudio de cena (TV, jantar, tensão, avião,
  explosão com clarão antes do estrondo, violino da recomposição).

## Controles

- **Analógico esquerdo** (toque e arraste na metade esquerda): andar.
  Segurar a direção por **1,25s** ativa corrida (sem sistema de fôlego).
- **Arraste na metade direita**: câmera (sem zoom manual).
- **Botão "Interagir"** aparece perto do que dá pra usar.
- Teclado/mouse (teste): WASD/setas anda, arrastar com botão direito gira
  a câmera, Shift corre.

## Estrutura

- `scenes/` — `main.tscn` (menu), `gameplay.tscn` (Capítulo 1); as cenas
  são mínimas e o mundo é montado pelos scripts.
- `scripts/` — `main_menu.gd`, `gameplay.gd` (sequência/diálogos),
  `mundo.gd` (quarteirão), `personagem.gd` (animação procedural nos
  ossos), `corpo_humano.gd` (modelo real + LODs), `tecido.gd`
  (shader de roupa/cabelo), `player.gd` (física + escalada),
  `camera_rig.gd`, `hud.gd`, `configuracoes.gd` (opções + qualidade
  adaptativa), `otimizacao.gd` (culling/LOD/orçamento),
  `visual.gd` (ambiente/grading/feixes), `audio_sintetico.gd`,
  `construtor.gd` (primitivas com colisão + materiais PBR),
  `prologo.gd` (roteiro/direção do prólogo) e `capitulo1.gd`
  (Capítulo 1 "O Farol": máquina de 20 etapas do roteiro novo,
  ligada em modo sombra — ver docs/capitulo1-integracao.md).
- `assets/` — `corpo_humano.json`: corpo MakeHuman CC0 em texto
  (1,7 MB); binários futuros vão pelo Git LFS do Xogot Pro.
- `audio/` — gravações reais futuras (dublagem/trilha); hoje é síntese.

## Limites honestos desta rodada

- Personagens são corpo humano real CC0 com roupa/cabelo em camada
  derivada da superfície — não é escultura AAA de estúdio nem textura
  fotográfica de pele; cabelo em close ainda lê um pouco "capacete"
  e o rosto não é AAA. Cenário é procedural PBR, sem asset fotográfico.
- Nota do autor registrada p/ próxima rodada de roteiro: falas com
  piada demais (parece reality show) — consertar depois, sem mexer
  nesta rodada.
- O prólogo usa os diálogos exatos do roteiro do autor em ritmo ágil de
  legenda com intervalos entre falas: ~6,6 min sem pular (o roteiro estima 12–15 min em atuação;
  nenhuma fala foi cortada e dá pra pular). Sem dublagem: legendas com
  som sintetizado (TV, celular, explosão, zumbido, rádio picotado).
- Diálogos são legendas (sem dublagem ainda); violino é síntese, não
  gravação de estúdio.
- Validado com Godot 4.3 headless/Xvfb: física+escalada 36/36,
  personagens 7×3 LODs com poses/capturas, tecido com deslocamento
  medido, visual com capturas antes/depois e colisores idênticos
  (644), otimização com harness antes/depois, integração 12/12
  (pular prólogo, sequência, LODs, escalada média no gameplay) e
  menu/gameplay sem erro de script. **FPS, calor, enquadramento na
  mão, som e sensação dos controles só o iPhone 13 confirma** —
  inclusive se o pull direto do Xogot Pro funciona.

## Próximos passos

1. Consertar as falas (piada demais) a pedido do autor.
2. Interior do Mercado Ultra e caminho até o Kaick na quadra
   (Kaick já montado no modelo real, esperando o encontro).
3. Puzzles do caminho (beco, canal, portão) usando a escalada.
4. Cache de texturas do menu em disco (build mais rápido; sombra de
   personagem leve e cache de montagem já entregues no polimento).
5. Dublagem pt-BR (síntese por personagem ou gravação do próprio autor).

## Fontes da planta da Farolândia (pesquisa desta rodada)

- Canais do Conjunto Augusto Franco e seus nomes de avenida — Canal 3:
  Av. Caçula Barreto; Canal 4: Josino J. de Almeida/Dr. Adel Nunes;
  Canal 5: Av. Dr. José Tomaz D'Ávila Nabuco; ciclovias/passeios nas
  margens e cobertura/urbanização dos canais:
  https://www.aracaju.se.gov.br/noticias/3682/manutencao_dos_canais_do_conjunto_augusto_franco_esta_quase_terminada.html
  e https://www.aracaju.se.gov.br/noticias/75033/
- Conjunto Augusto Franco (1982): 4.510 unidades, casas e blocos de
  4 pavimentos, 3 km de canais, escolas, mercado setorial, posto de
  saúde, praças e quadras; bairro entre Aeroporto, São Conrado, Inácio
  Barbosa, Coroa do Meio e Atalaia:
  https://pt.wikipedia.org/wiki/Farol%C3%A2ndia
- Farol antigo (1861; estrutura de ferro francesa de 1888, ~35 m,
  desativado em 1991, tombado em 1995) e Praça Tenente Domingues Fontes:
  https://www.aracaju.se.gov.br/noticias/37710/edvaldo_e_deda_entregam_revitalizacao_do_antigo_farol_de_aracaju.html
- Av. Murilo Dantas (UNIT, Farol Center) e Av. Josino José de Almeida
  (Praça Acrísio Garcez, ciclovia do Canal 3), ruas do bairro (Agenor
  Machado de Freitas, Cezartina Régis, conjuntos Santa Lúcia/J.K./Sol
  Nascente): Prefeitura de Aracaju (Emsurb/SMTT) e listagens de endereços
  da Farolândia consultadas na pesquisa.

## Polimento final (21:30) — bug de borda dos personagens

- Causa raiz dos dentes na barra/manga/gola e dos fragmentos no
  cabelo/cavanhaque: em GDScript, `PackedInt32Array` dentro de
  Array/Dictionary é copiado na leitura, então
  `(adj[a] as PackedInt32Array).append(b)` perdia o append —
  adjacência, grupos de solda e anéis do peso de tecido nasciam
  vazios e nenhuma suavização de camada rodava. Corrigidos os 12
  pontos com assign-back em `scripts/corpo_humano.gd`.
- Com a suavização real: gola redonda, manga/barra lisas, camisa com
  caimento; contorno suavizado só pelos vizinhos da aresta de
  fronteira; pesos de skinning suavizados na borda; cabelo social
  com menos volume no topo e linha sem buracos; cavanhaque com mais
  folga; calça sem pontos de pele furando; camisa sem imprimir o
  mamilo; fios soltos menos numerosos e mais curtos.
- Medido: Marley perto 140.285 tris (corpo 101.839 + roupa 27.442 +
  cabelo ~11 mil), médio 40.353, longe 4.462; Amaric/Marquise/
  Josias/Kaick perto 142,9–146,6 mil. Harness 5 identidades × 3
  LODs sem falha; menu e gameplay headless sem erro de script.
  FPS/calor/visual final só o iPhone 13 confirma.

## Reta final (21:30) — unhas soltas e cavanhaque

- Pontinhos de unha ao lado dos dedos: causa raiz é que as juntas
  dos dedos do JSON não seguem os morphs de identidade (a malha
  anda ~8 cm em Z no morph masculino, a junta não), então a placa
  de unha 3D com skinning descolava na pose. Placa desligada; a
  unha vive pintada na ponta do dedo em `_cor_pele`, agora no
  dorso certo (±X, palma p/ dentro na pose base — antes usava a
  normal frontal e pintava a lateral). Capturas de mão lado/frente
  conferidas sem pontinhos.
- Cavanhaque/bigode lendo como mancha: fio fino vertical
  (~7 mm) sem a faixa larga com mancha cinza, menos contraste,
  borda mais plumeada, camada mais perto da pele (gap 0,82) e
  mais suavizada; relevo mais fino. Ainda é camada procedural —
  no close extremo não é fio de verdade.
- Testes: 5 identidades × LODs montando sem erro (Marley perto
  138,1 mil tris), menu e gameplay headless sem erro de script.
  Diálogos e câmera intocados.

## QA final de regressão (entrega 21:30, 2026-12-16)

Harness headless (Godot 4.3) sobre o head publicado, **34/34 PASS**,
zero erros de script:

- Menu carrega e roda; gameplay monta Marley + mundo.
- Prólogo **sem pular** até os escombros (136 passos, duração
  397,4 s ≈ 6min37; intervalo mínimo entre falas 0,35 s).
- Sequência completa: escombros → pertences (mochila/faca/garrafa/
  foto) → rádio + recomposição → porta/ponte → atravessar → voz →
  resgate da Dona Marta → Mercado Ultra, com o contaminado ativando
  em suspense no caminho → FIM.
- Escalada nas 3 alturas (pequeno 0,55 m / médio 1,0 m / grande
  1,6 m): detecção com tipo certo, execução e término no topo.
- Física: parede bloqueia sem atravessar (parou na face + raio da
  cápsula), sem afundar/flutuar.
- Qualidade Baixa/Média/Alta/Automática aplicadas em sequência sem
  quebrar a cena.
- Reinício da cena volta ao prólogo sem vazar estado (pertences e
  contaminado limpos); pular o prólogo cai nos escombros.

Nenhum bug de regressão encontrado nesta passada — diálogos e
câmera intocados. FPS, calor, som e visual final só o iPhone 13
confirma. Atualizar no Xogot Pro: testar o pull direto no painel
Git; se abrir vazio, apagar o projeto e clonar de novo.

## Correção visual, cidade viva e animações (2026-12-16, entrega 00:30)

Rodada de correção a partir dos prints do autor, em seis frentes
integradas numa publicação só:

- **Personagens**: cabelo fosco sem cara de capacete (rugosidade alta,
  fio fino, sheen mínimo por estilo); pele limpa na era antes e poeira
  de cinza na era depois (opção `era` em `montar`, ligada no prólogo e
  trocada sob o preto do apagão com `definir_era`); blusa da Marquise
  verde-azulada estampada (guarda anti-cor-de-pele no corpo: camisa
  perto do tom da pele gira o matiz e ganha estampa); trama de roupa
  sutil sem moiré; triângulos de perto ~146 mil → ~80 mil.
- **Animações de verdade**: a causa do "sem animação" era amplitude
  minúscula + clamp de delta + FPS; corrigido e medido por diff de
  frame. `tocar_animacao(nome)` com 30 ações (caminhar, correr,
  mancar, sentar/levantar sofá e mesa, comer, beber, desligar_tv,
  deitar/levantar cama, mexer_celular, digitar, abrir_porta, abracar,
  tapinha_ombro, rastejar, tossir, empurrar, puxar, subir_corda,
  passar_apertado, mirar_arma, abaixar_arma, procurar_caixa,
  guardar_mochila, segurar_lanterna, chamar, sentar_chao_exausto),
  24 chamadas pela encenação do prólogo com fallback pra gesto.
- **Casa**: paredes de tinta lisa (sem granito), quadros com imagem,
  móveis reconhecíveis, travessa de jantar refeita, luz quente sem
  laranja, TV com apresentador; cadeiras das cabeceiras fora da
  geladeira/pia (estavam dentro dos eletros).
- **Encenação**: Marley fora da cama, Marquise fora da geladeira,
  caminhos sem atravessar parede/móvel, celular fino com tela acesa
  preso à mão/mesa; causa do deslize sem animar perna era
  `velocidade_visual` setada no player em vez do corpo — corrigido.
  Diálogos intactos: 136 passos, ~6min37 sem pular.
- **Cidade viva**: 7 vizinhos com rotina na era antes (conversa,
  varrer, regar, compras, passeio, vitrine), 4 sobreviventes tensos
  na era depois, cachorro caramelo nas duas eras, placas do bairro.
  NPC longe sem sombra, LOD longe e some na qualidade Baixa.
- **Áudio da cidade**: loops de ambiente por era/área
  (antes: casa/rua/quadra; depois: casa/rua/quadra/mercado/canal) +
  eventos distantes (cachorro, carro, bicicleta, crianças, pássaro,
  chapa, escombro), crossfade sem clique, ducking sob diálogo,
  silêncio antes da explosão e troca de era sem vazamento do som da
  cidade viva pro pós-bomba. Pré-aquecimento no menu e no prólogo
  (síntese espaçada, sem engasgo).
- **Capítulo 1 "O Farol"** (roteiro novo do autor): módulo
  `scripts/capitulo1.gd` com máquina de 20 etapas, diálogos como
  dados, escolha moral da vizinha, contaminação e Kaick acompanhando
  — testado 37/37. Ligado em **modo sombra** (instancia e recebe os
  marcos existentes) sem quebrar a sequência atual até o Mercado
  Ultra; destino Farol/placa/área jogável é a reconciliação da
  próxima rodada (docs/capitulo1-integracao.md). Falas completas das
  Cenas 4/8/9 ainda não estão no arquivo do roteiro — lacunas
  marcadas, nenhuma fala inventada.
- **Correr** ativa segurando a direção por **1,25s** (antes 1,5s),
  medido no quadro 75 a 60 fps; sem sistema de fôlego.

### QA da integração (headless + Xvfb, Godot 4.3)

Harness sobre a árvore integrada, **43/43 PASS**, zero erro de script:

- Menu com pré-aquecimento do ambiente; 30 animações disponíveis e
  todas tocando via `tocar_animacao`; capítulo 1 com dados válidos e
  playthrough completo nos ramos ajudar/recusar até `concluido`.
- Prólogo **sem pular** até os escombros (119 legendas distintas na
  tela), Marley limpo na era antes (sujeira 0,05) e sujo pós-bomba
  (0,42), áudio antes/casa com ducking sob diálogo e troca pra era
  depois sem vazamento; capítulo 1 em sombra iniciado.
- Sequência completa até o Mercado Ultra (pertences → rádio →
  recomposição → porta/ponte → voz → resgate → contaminado em
  suspense → FIM), área de áudio acompanhando (casa→rua→mercado).
- Física (cai e pousa no piso), escalada real em caixa de 1,0 m
  (detecta médio, sobe e termina no topo), qualidade
  Baixa/Média/Alta/Automática em sequência, reinício sem vazar
  estado e pular o prólogo caindo nos escombros já na era depois.

FPS, calor, som e visual final só o iPhone 13 confirma. Capturas da
rodada em `correcao-visual-capturas/final/` no workspace do autor
(fora do repo).

## Polimento final (entrega 00:30, 2026-12-17)

- QA de regressão completo headless: 145 verificações PASS, zero erro
  de script (menu, prólogo sem pular 6min37, sequência até o Mercado
  Ultra, 30 animações mudando pose de verdade, Capítulo 1 nos ramos
  ajudar/recusar, física/climb nas 3 alturas, correr a 1,25s medido
  no frame 74, cidade viva, áudio, 4 qualidades, reinício sem vazar).
- Draw calls rua (estimativa do harness, Alta): antes 261/49k tris,
  depois 323/89k — rua depois −15% draw e −12% tris vs. a medição
  anterior do doc, mesmo com a cidade viva (que custa 62 draw/18k
  tris no frustum; fundir superfícies do NPC/cachorro é o próximo
  ganho). NPCs/cachorro animados com diff medido, sem vazamento de
  era nem de áudio; animações com diff de frame confirmado.
- Capturas nos enquadramentos dos prints: a escuridão era fade da
  captura, mas a silhueta era real (albedo linear + fill fraco).
  Corrigido: plafons/fill/ambiente/exposição da era antes, albedo de
  roupa/cabelo levantado, cabelo menos fosco com mecha legível.
- Identidade do Marley pelas referências do autor (forma, sem foto
  como textura, sem boné/logo): pele morena clara bronzeada, olhos
  castanho-esverdeados estreitos/caídos, sobrancelha grossa contínua
  rente à testa, lábios cheios sem dente aparecendo, bigode fino,
  cavanhaque em faixa no queixo, franja ondulada irregular, laterais
  curtas, físico atlético enxuto, camisa azul-marinho legível.
- Bug do sofá: animação nomeada apagava a queda do sentado na raiz
  (Marley empoleirado); corrigido, celular na palma com dedos
  fechando. Grisalho do Josias fosco (sem metálico), camisa do
  Amaric sem virar silhueta.
- Residuais honestos: cabelo ainda lê massa com pouca mecha no close
  lateral e mancha sobre a orelha; cavanhaque ainda fragmentado no
  close extremo; semelhança fina com a referência ainda não é
  retrato. FPS/calor/visual final só o iPhone 13 confirma.

### Reta final (antes das 00:30, 2026-12-17)

- Cabelo close lateral: zona da orelha encosta na pele, sobe e
  esmaece pra pele (sem mancha preta flutuando); costeleta mais
  curta; mecha com mais contraste/lift no lateral. Cavanhaque:
  borda mais suave, menos contraste de fio, base levantada e mais
  mistura com a pele — menos fragmento/mancha no close extremo.
  Residual honesto: cabelo ainda é camada sólida e o cavanhaque
  ainda lê fragmentado no close frontal extremo das capturas.
- Fusão de superfícies da cidade viva (cor por vértice, pivô
  animado preservado): rosto do NPC 10->4 peças (olho fundido por
  olho, sobrancelhas juntas, boca junta; piscar/boca intactos) e
  cachorro 20->7 (corpo/cabeça/pernas/rabo). Medido headless:
  MeshInstances da cena 1164->1085, NPC 123->63, cachorro 20->7.
- Build do gameplay (headless, VM): 8,31s -> 7,88s com 2 passes
  de suavização de pesos de skinning (era 3). Mundo ~2,8s e
  família ~3,7s seguem dominando; FPS/calor/visual final só o
  iPhone 13 confirma.
