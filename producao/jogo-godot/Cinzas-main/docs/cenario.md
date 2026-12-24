# Cenário — Frente G (Operação Marley 10h)

Referências do usuário (01:09–01:12): fotos/vídeo da Farolândia real —
farol treliçado, praça com anéis coloridos, avenida larga com ciclovia
vermelha, torres branco/azul e verde/branco, quarteirões de telhado
cerâmico. Pedido: **mais volume no menu**, farol conforme o real,
praça detalhada, vegetação densa, modelos 3D profissionais de cenário
primeiro. Menu limpo, feixe/vento/violino aprovados preservados.

## Kit de modelagem profissional (`scripts/construtor.gd`)

Snapshot só aceita texto → modelagem detalhada por código, fundida por
material (cor de vértice + PBR procedural do `visual.gd`):

- `Malha` — construtor de malha fundida: `caixa`, `viga` (entre 2
  pontos: treliça/galho/corda/gradil), `cilindro`, `esfera`, `anel`,
  `lathe` (revolução: tambor/cúpula), `extrude` (perfil: carroceria),
  `telhado_quatro_aguas` (beiral, testeira, cumeeira, espigões).
  Normais externas verificadas por teste (soma normal·radial > 0 em
  todas as primitivas; winding horário do Godot respeitado).
- `modelo_farol(altura, dano, semente, com_colisao)` — **farol real**:
  8 pernas (pilotis) com contraventos em X, **tambor cilíndrico branco
  elevado** (ferrugem/grafite por segmento, porta, escada de
  marinheiro, gradil no topo), **treliça piramidal preta/branca**
  (metade inferior branca, superior preta, como nas fotos), coluna
  central preto/branco com janelinhas, galeria com gradil, lanterna
  com vidro/lâmpada emissiva e **cúpula branca**. 5 draws, ~4,1k tris
  (17 m) / ~4,3k (30 m). `dano` remove contraventos/gradil.
- `modelo_carro(cor, queimado, dano, semente, com_colisao)` — hatch
  brasileiro: perfil extrudado, cabine de vidro com pilares, rodas com
  calota/raios/caixa de roda, para-choques, faróis/lanternas, grade,
  espelhos, maçanetas, placa, escapamento, limpadores. Queimado: sem
  vidro, capô/porta abertos, roda faltando. 4 draws, ~1,4k tris.
- `modelo_arvore(tipo, semente, viva, escala)` — tronco afunilado com
  raízes tabulares + galhos recursivos fundidos e **copa de cards de
  folhas** (textura alpha procedural nova em `visual.textura_folhas`,
  alpha-scissor + vento no shader + cor por card). Tipos: `copa`,
  `flamboyant` (flores), `coqueiro` (palmas em tiras curvadas + cocos),
  `morta`. 2 draws, ~0,85–1,0k tris.
- `material_vertice(tipo, rugosidade, metalico)` — PBR com cor de
  vértice para os modelos fundidos.
- `NOMES` — **fonte única dos nomes de rua/praça** das placas
  (avenida principal/leste, canais 3/4/5, praças, bairro, mercado,
  universidade, beco sul). O usuário troca os nomes depois editando só
  esse dicionário; nenhum nome real novo foi fixado em placa solta.

## Biblioteca CC0 — rota provada (não embarcada ainda)

Prioridade 01:12: biblioteca livre profissional + sob medida. Teste
realizado com **Poly Haven (CC0 1.0, domínio público)**:

- `sofa_02` (1k): glTF + 3 texturas = 427 KB. Convertido para GLB com
  texturas reduzidas a 512² JPEG q72 → **152.492 bytes**; em base64
  (texto, como `assets/corpo_humano.json`) = **203.324 caracteres**.
- Importação provada no Godot 4.3 headless: `GLTFDocument.
  append_from_buffer(Marshalls.base64_to_raw(...))` → erro 0, cena
  gerada, 2 meshes, 2.728 tris.
- Candidatos CC0 do catálogo p/ cenário: `street_lamp_01/02`,
  `painted_wooden_bench`, `plastic_monobloc_chair_01` (cadeira de
  plástico, muito brasileira), `modular_chainlink_fence` (alambrado),
  `covered_car`, `metal_trash_can`, `fire_hydrant`, `sofa_02/03`,
  `dining_table`, `wooden_bookshelf_worn`, `old_bed_frame`,
  `potted_plant_01`, caixotes/barris. Tamanhos 1k crus: 0,4–7 MB por
  modelo (texturas); com o pipeline acima (512²) caem p/ ~150–600 KB
  de GLB cada. Árvores Poly Haven são inviáveis (65–210 MB).
- **Não embarquei asset externo nesta rodada**: o arquivo de biblioteca
  (`assets/*.json`) está fora da posse exclusiva da frente G e o custo
  de snapshot/texto precisa de decisão do orquestrador. Rota, licença
  (CC0), fonte (polyhaven.com / api.polyhaven.com) e tamanhos estão
  provados acima; os modelos de cenário desta entrega são sob medida
  (farol/casa/carro/vegetação nas referências reais, sem choque de
  estilo low-poly de kits genéricos).

## Menu (`scripts/main_menu.gd`) — mais volume, praça das fotos

- Farol sólido octogonal **substituído** pelo `modelo_farol` treliçado
  (17,5 m, dano 0,42, inclinação leve), trecho de treliça caído no
  gramado, feixe reposicionado na lanterna (shader/spot/poeira e
  cintilação intactos).
- Praça: disco de pedra + **anéis concêntricos vermelho/laranja/
  amarelo** desgastados ao redor da base, **caminhos azuis sinuosos**,
  **pergolado vermelho** com banco e bougainvillea, bancos e
  luminárias existentes mantidos.
- Volume/camadas: **ciclovia vermelha** da avenida em primeiro plano,
  fileira de árvores + arbustos densos atrás da praça e nas laterais,
  morro/mata ao fundo, copa de moldura à esquerda e coqueiro à direita
  da câmera, **torres altas branco/azul, verde/branco e bege**
  flanqueando a praça (faixas verticais + sacadas), casas com telhado
  cerâmico de 4 águas, carros modelo (queimado + hatch abandonado).
- Câmera um pouco mais alta/recuada e luz ambiente/sol levemente
  acima p/ os anéis e o tambor lerem; UI limpa intacta.

## Mundo (`scripts/mundo.gd`) — arquitetura sergipana + rota

- **Destino do Capítulo 1**: farol treliçado de 30 m com colisão
  (passa sob o tambor) + praça completa (anéis, caminhos azuis,
  pergolado, bancos, luminárias acesas, árvores ao redor, placa via
  `NOMES`). Era antes inteiro / depois inclinado (`_casas_era`).
  Saiu do grupo `decor_distante` (não some na qualidade Baixa).
- Casas vizinhas: telhado cerâmico 4 águas com beiral/calha/condutor,
  molduras, grade nas janelas, peitoril, porta com degrau,
  ar-condicionado. Blocos do conjunto: faixas branco/azul ou
  verde/branco + fileiras de sacada.
- Avenida: ciclovia vermelha nas duas avenidas com tracejado, postes
  com **fiação em catenária** fundida (1 draw, um trecho caído).
- Carros e árvores do bairro trocados pelos modelos do kit (colisão
  de tronco/carro preservada).
- Materiais sem salpicado: grão fino e poros reduzidos em
  asfalto/concreto/calçada (`visual.gd`); reboco/tinta já eram lisos.

### Rota do Capítulo 1 (props físicos, sequência atual intacta)

```
casa -> placa do bairro caida (8.6,0.9) "FAROL ->"  [cena 2]
     -> avenida principal (ciclovia/fiação) -> limite leste atual
        (carros empilhados x=47, abre na integração)
     -> avenida do farol (x=59) norte:
        VIGA de concreto (z=17, passagem por baixo)
        CARRO atravessado + tábua no capô (z=20.8)
        CORDA/poste caído sobre o Canal 4 (x=56.4, z=23.6..28.4)
        ALAMBRADO tombado c/ abertura (z=29.6)
        PASSAGEM ESTREITA no prédio desabado (fenda 1,3 m, z=32.5)
     -> PRAÇA DO FAROL (63,33): anéis, pergolado, encontro com Kaick
Eixo sul opcional: Canal 5 + caçamba (x=31.5) -> praça sul.
```

Tudo físico e visível, passagens ≥ 1,2 m, zero parede invisível. Os
puzzles ficam além do limite leste atual: não quebram a sequência
casa → Marta → mercado; a integração (frente do capítulo) libera o
trecho e liga os gatilhos.

## Métricas (contagem estática, harness headless)

| cena | draws antes | draws depois | tris antes | tris depois |
|---|---|---|---|---|
| menu | 541 | **411** (−24%) | 105.468 | 135.232 |
| mundo | 1.184 | 1.215 (+2,6%) | 259.680 | 280.922 |

Tris sobem pelo volume pedido; draws do menu caem (modelos fundidos
substituem dezenas de primitivas). LOD: farol do mundo com
`visibility_range` 210 m, modelos com `otim_isento` (não entram na
fusão de estáticos), arbustos/grama nos grupos de qualidade
existentes. Medição Xvfb/llvmpipe anterior (frente E) já era ~0,3 fps
no harness — número de iPhone 13 só no aparelho.

## Testes

- Headless: boot menu e gameplay `--quit-after 40` — **zero SCRIPT
  ERROR**; `aplicar_era(true/false)` ok; contagem acima.
- Capturas Xvfb (960×540): menu, rua e farol em
  `~/workspace/frente-g-capturas/`.
- Normais do kit verificadas; CC0 import provado (acima).

## Limites honestos

- Asset CC0 não embarcado (posse/decisão de snapshot — rota provada).
- Puzzles da rota são cenário físico; gatilhos/diálogos do capítulo
  são da frente de integração. Limite leste continua fechado.
- Copas de cards são estilizadas de perto; longe leem como massa de
  folhas com vento. Sem Nanite/ray tracing (Mobile) — volume vem de
  camadas, fog, sombra longa e modelos fundidos.
- Desempenho real (FPS/calor) só o iPhone 13 confirma.

---

# Cenário — Frente J (modelos CC0 + interior)

Prioridade do usuário executada: **biblioteca CC0 profissional embarcada**
(rota provada pela frente G) + interior da casa brasileira com móveis
reconhecíveis nas duas eras. Posse: `construtor.gd`, `mundo.gd`,
`visual.gd` (sem mudança), `assets/cenario_cc0.json` (novo), este doc.
Nada publicado pela frente.

## Asset embarcado: `assets/cenario_cc0.json` (3.933.926 bytes de texto)

19 modelos **Poly Haven, licença CC0 1.0** (domínio público; autores
registrados no JSON e na tabela abaixo mesmo sem obrigação). Pipeline:
glTF 1k da API → texturas reduzidas (difusa 512/384, normal/ARM
256/192, JPEG q70–82) → **gltfpack 0.24** (meshoptimizer, simplificação
com atributos `-sv`, `-noq` porque o Godot 4.3 rejeita
`KHR_mesh_quantization` — testado) → GLB único → base64 no JSON texto
(mesmo padrão de `corpo_humano.json`). Variantes duplicadas do catálogo
(hidrante/lixeira limpo × enferrujado) podadas antes do pack: só a
variante usada embarca (sem isso o Godot instanciava as duas).
**Snapshot total do projeto: 7.158.162 bytes (~6,8 MiB) < 16 MiB**
(3.175.037 antes desta frente; inclui trabalho simultâneo de outras
frentes).

| chave | fonte Poly Haven | autor | tris orig. → embarcado | GLB |
|---|---|---|---|---|
| sofa | sofa_03 | Fran Calvente | 8.004 → 4.801 | 219 KB |
| mesa_jantar | dining_table (toalha xadrez) | Aron Łyczek | 1.048 → 1.048 | 103 KB |
| cadeira_madeira | painted_wooden_chair_01 | Kuutti Siitonen | 724 → 724 | 76 KB |
| cadeira_plastico | plastic_monobloc_chair_01 | Kuutti Siitonen | 3.356 → 2.516 | 142 KB |
| fogao | electric_stove | Kuutti Siitonen | 13.914 → 4.869 | 290 KB |
| cama_ferro | old_bed_frame | Luca B | 49.990 → 4.997 | 304 KB |
| tv_tubo | television_02 | Benny Weimer | 2.310 → 1.847 | 97 KB |
| planta_vaso | potted_plant_02 | Rico Cilliers | 69.806 → 4.798 | 181 KB |
| luminaria_praca | street_lamp_01 | Josh Dean | 30.610 → 4.891 | 176 KB |
| banco_praca | painted_wooden_bench | Kirill Sannikov | 630 → 630 | 55 KB |
| lixeira_metal | metal_trash_can (enferrujada) | GurJas Studios | 13.960 → 3.012 | 134 KB |
| hidrante | fire_hydrant (aged) | Gonçalo Felício | 86.316 → 2.116 | 85 KB |
| carro_coberto | covered_car | MP | 12.592 → 6.925 | 306 KB |
| tambor | barrel_03 | Serhii Khromov | 1.473 → 1.473 | 76 KB |
| engradado | plastic_crate_01 | PierreB3D | 18.320 → 1.687 | 59 KB |
| mesinha | side_table_01 | James Ray Cock | 2.756 → 1.928 | 122 KB |
| armario | painted_wooden_cabinet | Kirill Sannikov | 2.227 → 2.227 | 143 KB |
| estante | wooden_bookshelf_worn | Ulan Cabanilla | 10.106 → 4.546 | 206 KB |
| luminaria_mesa | desk_lamp_arm_01 | Yann Kervran, Kuutti Siitonen | 25.710 → 3.354 | 176 KB |

Total GLB 2.946.952 bytes → base64 3.929.296 caracteres. Sem geladeira
no catálogo CC0: a de antes segue procedural detalhada (portas, ímãs,
recado) e a caída ganhou portas/friso/puxador/poça de degelo. Carro
"de verdade" segue o hatch do kit (frente G); o CC0 é o sob lona.
Vegetação grande segue o kit (árvores Poly Haven inviáveis); a planta
de vaso é CC0.

## Carregamento (`construtor.modelo_cc0`)

- Preguiçoso com **cache por chave**: decodifica/parseia 1× (template
  fora da árvore; aquecer os 19 = 370 ms nesta VM), instâncias duplicam
  a cena compartilhando malha/texturas — **1–2 draws por modelo**,
  63 instâncias no mundo, 51 com colisão caixa fiel ao volume.
- **Tint por era** (limpo antes × poeira depois) via material duplicado
  em cache (44 materiais), nunca muta o template. Double-sided do
  catálogo vira cull-back em opaco fechado (folha/vidro mantêm).
- **LOD**: `visibility_range_end` automático pelo tamanho escalado
  (42–140 m, margem 6) + o `_aplicar_lod` do mundo por cima; sombra
  desligável por opção. Bulbo de luminária com emissão opcional.
- **Fallback procedural**: catálogo/modelo ausente ou GLB inválido →
  caixa reconhecível no lugar + aviso único por chave (testado).
- **VRAM**: textura de GLB em runtime nasce sem compressão (~19 MiB
  medidos no harness). No iOS comprime pra **ASTC 4×4** 1× por textura
  (~8,4 MiB estimados p/ as 63 texturas, cor conferida em captura
  forçada via `CINZAS_CC0_COMPRESS=1`; ETC2 rendeu preto no
  llvmpipe/Compatibility e foi descartado). Desktop/VM mantém RGBA.

## Interior (duas eras, mesmos lugares da encenação)

- **Sala**: sofá CC0 íntegro antes (almofadas/manta/tapete por cima,
  assento ~0,45 m — Marley deita/Amaric senta nos mesmos pontos) e
  empoeirado/torto depois; TV de tubo caída depois (antes segue a TV
  ligada do noticiário); planta de vaso viva/murcha; estante CC0 com
  livros nas prateleiras; aparador CC0; mesinha de canto com livro.
- **Cozinha**: mesa com toalha xadrez CC0 (tampo 0,75 m, posta/jornal/
  pratos nos mesmos lugares), 4 cadeiras de madeira CC0 nos lugares
  dos atores (norte encara −Z, sul +Z), fogão branco CC0 limpo/
  empoeirado com panela/chaleira/chama no tampo; depois mesa torta,
  cadeira torta + caída, geladeira caída detalhada.
- **Quarto**: cama de ferro enferrujada CC0 depois (+ colchão sujo/
  lençol; antes segue a cama arrumada procedural), cadeira CC0 na
  escrivaninha, luminária articulada CC0, mesinha de criado-mudo,
  guarda-roupa com porta aberta e roupa caindo.
- **Telha cerâmica aparente** (referência do usuário): fileiras de
  telha em geometria fundida nas 4 águas do kit (casa do Marley antes
  trocou o telhado antigo pelo quatro-águas com calha/condutor;
  vizinhas e menu ganham as fileiras junto), tom alternado por fileira.

## Rua/praça/mercado

Cadeiras de plástico (quintal limpas antes, suja+tombada depois,
mercado, varanda da Marta), engradados empilhados no mercado, tambores
(beco/mercado, um deitado), lixeiras de metal, hidrantes de esquina,
carro sob lona limpo antes/empoeirado depois no mesmo lugar, bancos e
luminárias de praça CC0 (praça sul/oeste e 6 luminárias + 2 bancos na
praça do farol, substituindo poste+globo procedural), carros
estacionados do antes agora são o hatch do kit. Tudo fora dos caminhos
jogáveis, com colisão onde bloqueia — zero parede invisível.

## Métricas (harness `medicao.tscn -- otimizar`, nível Alto)

Baseline refeita com cache quente (a primeira medição "antes" era
artefato de cache frio: build 10,3 s → 5,7 s e LOD de personagem
diferente; números abaixo são quente × quente, determinísticos).

| ponto | draws antes → depois | tris antes → depois |
|---|---|---|
| menu | 247 → 247 | 117.210 → 117.930 (+720, fileiras de telha) |
| spawn (interior depois) | 306 → 308 | 309.365 → 304.210 |
| prólogo interior (antes) | 323 → 315 | 298.415 → 292.978 |
| rua | 223 → 233 | 128.162 → 154.014 (props CC0 no frustum) |
| mercado | 115 → 122 | 16.586 → 33.111 (engradados/cadeiras/lixeira) |

Interior não regrediu (móvel CC0 substitui dezenas de primitivas);
rua/mercado sobem por desenho — modelo profissional no lugar de caixa,
+7–10 draws. Texturas únicas 66 → 129 no gameplay; bytes estimados
3,4 → 22,4 MiB sem compressão (VM/desktop) e ~8,4 MiB de ASTC no
iPhone só das CC0. Montar o mundo: ~3,0 s nesta VM (headless).

## Testes

- Headless: boot menu e gameplay `--quit-after` — **zero SCRIPT ERROR**
  (o `Parameter "m" is null` do dummy renderer é pré-existente, igual
  no projeto original). `medicao` completa zero erro.
- Era antes/depois ×2: visibilidade e colisão de sofá/fogão/cama/
  carro/planta corretas nas duas eras; fallback de chave inexistente
  vira caixa sem quebrar; `cc0_stats`: 19/19 templates, 0 falhas.
- Capturas Xvfb 960×540 antes/depois nos mesmos enquadramentos
  (menu, sala/cozinha/quarto nas duas eras, frente da casa, rua,
  mercado, praças) em `~/workspace/frente-j-capturas/`
  (`folha_antes.png`/`folha_depois.png`, `modelos_cc0.png`).
  Cozinha antes é o cartão-postal: toalha xadrez, cadeiras brancas,
  fogão com panela, geladeira com recado.

## Limites honestos

- FPS/calor/VRAM reais só o iPhone 13 confirma; ASTC no aparelho não
  foi medido (caminho forçado na VM rendeu cor correta).
- Sofá CC0 é clássico/ornamental (o de tecido simples do catálogo é
  couro preto); tint aproxima da paleta da casa, mas o estilo é dele.
- Fogão é elétrico (bocas lisas), não a gás — lê como fogão branco
  brasileiro de longe e de perto; chama azul do antes fica sobre a boca.
- Engradado tem texto estrangeiro pequeno na lateral ("GALLER").
- Luminária de praça é ornamental clássica; poste de avenida com
  fiação segue o kit. Banco de praça CC0 é de madeira pintada.

---

# Cenário profundo — Frente R (Operação Marley)

Posse exclusiva: `scripts/mundo.gd`, `scripts/construtor.gd`,
`scripts/visual.gd`, este doc. Nada publicado pela frente.
Sem caixa d'água aparente em casa/bloco (pedido do usuário) e sem
salpicado: superfícies novas são de contraste baixo e grão fino;
dano da era depois entra por fuligem em gradiente, decal e geometria.

## Casas sergipanas (`construtor.modelo_casa_sergipana`)

Modelo fundido por material — **5 draws/casa** (parede reboco, telha,
detalhe, grade metal, vidro) + folha do portão + número; antes eram
~21 meshes/casa. Origem no centro, fachada +Z, opções em Dictionary
(largura/profundidade/altura/cor/cor_detalhe/cor_telha/estilo/
destruida/semente/grade_frontal/frente_z/portao/
portao_aberto_depois/numero/com_colisao). Retorna `{raiz, vidro}` —
o vidro troca de material entre eras (aceso antes, escuro depois).

- Estilos variados por casa: **varanda** coberta de telha com piso,
  pilares, guarda-corpo de grade com vão na porta; **platibanda** com
  pingadeira escondendo telhado de duas águas (oitões na malha de
  parede); **grade** com telhado de quatro águas aparente.
- Fachada: rodapé, faixa, pilastras, porta com moldura/frisos/
  maçaneta/degrau/luminária/número, janelas com moldura, cortina,
  veneziana de palhetas, grade de ferro, peitoril; janela lateral;
  split com suporte e cano; calha + condutor.
- Quintal: muro baixo + grade de barras + muros laterais + pilares do
  portão com capitel, caixa de correio, campainha e **folha de portão
  de grade** (fechada antes / aberta depois onde a rota pede: vizinha
  oeste, fundo oeste e Dona Marta; vizinha leste sem vão, como antes).
  Colisão fiel: corpo, muros, grade da varanda, portão fechado, telhado.
- Dano coerente com `destruida`: fuligem em gradiente
  (`Malha.quad_gradiente`), rachadura em zigzag, descascado, buraco
  no telhado com ripas, lona azul parcial, vidro quebrado com cacos.
- As 6 casas vizinhas usam o modelo (estilo/cor/número por casa);
  era antes reta, depois inclinação leve do conjunto todo. Sobrados
  ganharam telhado de duas águas do kit, grade de varanda com barras,
  molduras/grades nas janelas, fuligem e portão de grade torto.
  Prédios do norte: fachada fundida por zona (platibanda, marquise,
  grade térrea, splits, calha). Blocos do conjunto: platibanda,
  grade térrea, splits, varais, calha e fuligem no topo. Lojas: grade
  de enrolar meio descida + calha.
- `Malha` ganhou `quad_gradiente` e `telhado_duas_aguas` (fileiras de
  telha cerâmica aparente, cumeeira, testeira, oitão opcional).

## Rua PBR (`visual.gd` + `mundo.gd`)

Superfícies procedurais novas no conjunto PBR (albedo/normal/ORM/
altura, cache por tipo): **ciclovia** (vermelho gasto, trechos comidos
até o asfalto, trinca fina), **asfalto_remendado** (remendo escuro e
liso, junta de betume), **pedra_portuguesa** (onda preto/branco com
junta), **meio_fio** (branco com tinta comida), **faixa_pintura**
(tinta viária gasta). Decal novo **cinza** (véu de poeira da era
depois). Textura/material de **flores** (cachos claros tingidos por
vértice) pro ipê/ixora; cache do shader de vento agora inclui a
textura na chave (folhas × flores × grama não colidem mais).

- Ciclovia vermelha das duas avenidas e dos canais com material
  próprio, tracejado gasto, símbolo de bicicleta pintado, tachões
  refletivos e **balizadores flexíveis laranja** (retos antes, alguns
  tombados depois).
- Asfalto com **remendos retangulares** alinhados à rua + junta de
  betume nas bordas (fundidos), sarjeta escura rente ao meio-fio,
  meio-fio pintado com juntas de dilatação a cada ~3 m, faixa de
  pedestre com tinta gasta.
- **Bueiros** com tampa ranhurada e **bocas de lobo** com grade na
  sarjeta (fundidos), **piso tátil** amarelo com pontos no ponto de
  ônibus/travessias e **rampas de acessibilidade** nas esquinas.

## Postes e fiação (`construtor.poste_na_malha`)

Poste de concreto brasileiro desenhado em malhas compartilhadas por
zona (oeste/leste/Murilo, pro frustum cortar): poste afunilado, base,
duas cruzetas de madeira com isoladores de vidro e mão-francesa,
transformador com aletas/buchas, braço curvo de luminária com lente,
degraus, placa de identificação e fio de aterramento. Fiação em
catenária completa: **3 fases + neutro** nas cruzetas, **cabo
telefônico** mais baixo com flecha maior e **ramais aéreos** dos
postes pras casas/lojas/mercado. Era depois: **fio caído** do poste
x=14 até o asfalto, enrolado no chão. Luz quente do prólogo mantida
nas luminárias da rua.

## Vegetação por espécie

`modelo_arvore` ganhou **ipe** (copa florida rosa ou amarela por
semente, cards de flores separados), **palmeira** imperial (tronco
liso alto, palmas longas), **cajueiro** (copa baixa e larga) e
**bananeira** (pseudocaule, folhas grandes, cacho e coração).
`modelo_arbusto` novo: ixora florida em **1 draw** (folha+flor na
mesma malha de cards). Plantio: ipês na avenida/praças, palmeiras no
canteiro da Murilo e na entrada da praça do farol, cajueiros,
bananeiras de quintal/margem, ixora junto aos muros e em anel na
praça. Árvore caída/em pé agora são do kit (sem esfera de copa).

## Praça do farol e praças menores

Anel de **pedra portuguesa** ao redor dos anéis coloridos, quiosque
com balcão/grade/telha cerâmica (fuligem depois), parque infantil
(balanço inteiro + um caído depois, gangorra, escorregador), academia
ao ar livre (barras paralelas, prancha, barra fixa), bicicletário de
arcos, bebedouro, mastro com bandeira só na era antes, canteiros de
ixora em anel e placa do quiosque. Praças sul/oeste: caminho de pedra
portuguesa, ixora e ipê. Escombro detalhado fundido nos pontos de
destruição (tijolo, telha, vergalhão torto, viga, monte de poeira,
colisão baixa, só era depois); entulho comum ganhou cores de
tijolo/telha. Cinza assentada e fuligem nas lojas entram por decal.

## Nomes parametrizáveis (`NOMES`)

Fonte única continua em `construtor.NOMES`; chaves novas `farol`,
`ponto_onibus` e `perigo_canal_5` (antes fixos em placa solta) e
placas novas do cruzamento Josino × Murilo lendo `avenida_principal`,
`avenida_leste` e `farol`. Nenhum nome real novo foi inventado;
números de casa são só números.

## Desempenho: draws/tris antes × depois

Harness `medicao.tscn -- otimizar sem-frames` (headless, contagem
estática por frustum/faixa) é **não-determinístico** neste projeto:
os vizinhos andam em tempo real e mudam de LOD entre rodadas (spawn
antes: 149k→299k tris em duas rodadas idênticas; menu é determinístico
e ficou idêntico: 246 draws/117.710 tris no Alto). Por isso o delta
abaixo é de um diagnóstico determinístico equivalente (mesma contagem
do harness, câmeras fixas logo após montar, nível Alto), antes
(cópia intacta) × depois:

| ponto | draws antes → depois | tris antes → depois |
|---|---|---|
| spawn | 347 → 357 | 329.787 → 259.660 |
| rua | 302 → 361 | 190.730 → 210.729 |
| mercado | 147 → 186 | 129.038 → 149.476 |
| praça do farol | 118 → 159 | 121.480 → 139.670 |
| casa vizinha | 288 → 299 | 206.414 → 217.527 |
| prólogo interior | 309 → 321 | 220.876 → 235.851 |

Mesmo o diagnóstico varia entre rodadas pelo LOD/posição dos
vizinhos (spawn depois já mediu 352k tris); draws são a coluna mais
estável: +10 a +59 por ponto no Alto, o volume do cenário profundo.

Totais da cena gameplay (medicao, determinísticos): MeshInstance
1.264 → 1.369, tris de malhas únicas 496.723 → 535.416, materiais
735 → 756, texturas 129 → 145 (superfícies/decals/flores novos).
O custo é o cenário profundo pedido; ele vem com LOD por camada
(casa: parede/telha 150 m, detalhe/vidro 92 m, grade 76 m; copa
62 m, tronco 98 m; arbusto 52 m; praça 100 m; fiação/postes por zona
com frustum culling) e `_aplicar_lod` agora respeita a faixa
explícita de malha `otim_isento` (antes sobrescrevia até o farol).
FPS/calor reais só o iPhone 13 confirma.

## Testes e capturas

- Headless: boot menu e gameplay — zero SCRIPT ERROR novo (o
  `Parameter "m" is null` do dummy renderer e um erro pré-existente
  em `audio_sintetico.gd` já existiam na cópia intacta).
- Eras antes/depois ×2, 6 casas com camadas/colisão, NOMES,
  espécies e superfícies novas: harness próprio, zero falha.
- Capturas Xvfb 960×540 (rua, casas varanda/platibanda/Marta,
  avenida/ciclovia, praça do farol, era antes) em
  `~/workspace/frente-r-capturas/`.

## Limites honestos

- Draws sobem ~10–59 por ponto no Alto pelo volume pedido; na Baixa
  quem corta é faixa de visibilidade/setores da otimização, não
  medido de forma determinística aqui.
- Fiação/postes fundidos por zona têm origem na origem do mundo: a
  faixa de visibilidade mede daí (dentro do mapa, sem corte errado),
  quem corta de verdade é o frustum pela AABB da zona.
- Ipê/ixora são cards estilizados de perto; longe leem como copa
  florida com vento. Sem Nanite/ray tracing (Mobile).

## Iluminação/atmosfera cinematográfica — Frente Z (2026-12-17)

Fonte única nova em `visual.gd`: `perfil_atmosfera(era, nivel)` (puro) +
`aplicar_atmosfera(env, ceu_mat, era, nivel, sol, frio, rebote)` (luzes
opcionais, nenhuma luz nova criada, não toca em
`shadow_enabled`/`directional_shadow_max_distance` — isso segue de
`configuracoes.gd` pelos grupos `sol`/`ambiente`). Eras: `"menu"`
(entardecer pós-bomba), `"depois"` (dia cinza/poeira, mar presente),
`"antes"` (noite quente de casa). Menu já usa o perfil
(`main_menu._montar_ambiente` + reaplica em `_ao_mudar_qualidade`).

Coesão (antes → depois): menu e jogo eram gradings soltos (saturação
0,93 × 0,82 no mundo/0,85 no gameplay, branco ACES 1,12 × 1,25, bloom
0,06 × 0,03, fog 0,0095 escuro × 0,0068 claro). Agora é uma família só:
contraste 1,05 e branco 1,22 nos dois (rolloff suave, pele/parede
branca sem estourar), saturação menu 0,93 / depois 0,87 / antes 0,94,
exposição 1,0 / 1,0 / 1,08, glow softlight contido, fog de poeira
quente com `fog_sky_affect` 0,42 (céu/mar presentes atrás do véu;
prédio distante ganha profundidade sem virar borrão branco), sol menu
1,12 (direção aprovada intacta) / depois 1,18, `shadow_opacity`
0,95/0,93 (sombra sem preto esmagado no personagem). Qualidade: glow
desligado na Baixa (nenhum custo novo), intensidade/bloom
0/0,22/0,26 e 0/0,025/0,035, fog ×1,12/×1,0/×0,9 (Baixa esconde pop
de LOD, Alta limpa a profundidade), `shadow_blur` 1,0/1,1/1,15.
Nada por frame: perfil só monta Dictionary na troca de era/qualidade.

Feixe do farol (menu): cones mais largos e tênues (externo raio
4,6→5,2 intensidade 0,095→0,09; núcleo 2,5→2,9, 0,15→0,13 — pico
somado menor), shader com silhueta macia + piso de fresnel 0,22
(olhando ao longo do eixo o cone sumia), teto junto à lâmpada,
estrias lentas de poeira, `depth_draw_never`; spot 3,1→2,75 ângulo
10,5→11,5 atenuação 0,85→1,0 (pool sem círculo branco estourado),
omni 1,5→1,3, emissão da lâmpada 3,4→3,0, halo 0,5→0,4, poeira do
cone maior/mais legível (mesma contagem, ratio por qualidade já
existia). `visual.feixe` (janelas do jogo) ganhou o mesmo tratamento
(borda macia, nascimento sem disco duro, estrias). Vegetação do jogo
(`material_vento`): `BACKLIGHT` quente `(0,60;0,52;0,36)×albedo` e
specular 0,18→0,14 (contraluz sem faiscar branco nem lavar a copa).
`visual.aplicar_qualidade` agora também atualiza o nível cacheado de
`nivel()`.

### Integração pendente (fora da posse da Frente Z — linhas exatas)

1. `mundo.gd::_ambiente()` — após criar env/céu/sol/frio/rebote
   (mantendo modo/distância de sombra, grupos e probes), substituir
   os blocos de valores por:
   `Visual.aplicar_atmosfera(env, ceu_mat, "depois", Visual.nivel(), sol, _luz_fria, _luz_rebote)`
2. `mundo.gd::aplicar_era(antes)` — substituir as atribuições de
   `_env`/`_ceu_mat`/`_sol`/`_luz_fria`/`_luz_rebote` por:
   `Visual.aplicar_atmosfera(_env, _ceu_mat, "antes" if antes else "depois", Visual.nivel(), _sol, _luz_fria, _luz_rebote)`
   e trocar `_exposicao_atual = 1.12 if antes else 1.0` por
   `_exposicao_atual = 1.08 if antes else 1.0`.
3. `mundo.gd::_atualizar_exposicao()` — alvo da era antes
   `1.07` → `1.08` (interior 1,12 e depois 1,0 ficam).
4. `gameplay.gd::_aplicar_grading_depois()` — esvaziar o corpo (o
   perfil já entrega saturação 0,87/contraste 1,05/glow por nível) e
   apagar o comentário com os valores velhos do menu (0,85/1,08).
   Sem isso, o gameplay sobrescreve o perfil com 0,85/1,06/0,28.
5. Opcional (dono do `construtor.gd`): vegetação do menu usa
   `material_vertice` (StandardMaterial3D, sem backlight); contraluz
   de copa no menu só via shader tipo `visual.material_vento`.

### Prova (Frente Z)

Capturas Xvfb/opengl3 960×540 antes/depois nos mesmos enquadramentos
em `~/workspace/frente-z-capturas/` (`antes_*`/`depois_*`: menu com
feixe atravessando o quadro em pose fixa + harness isolado de
atmosfera depois/antes com mesma geometria/câmera; harness em
`harness_z.gd`, cópias `.antes` dos dois scripts). Menu: 723→728
draws (variação de partículas/LOD entre rodadas), 182.280 tris nos
dois; atmosfera: 26 draws/3.130 tris (depois) e 25/3.118 (antes),
idênticos antes×depois. Headless menu: 0 SCRIPT ERROR. Limites:
llvmpipe/Compatibility ≠ Mobile do iPhone 13 (glow/fog/ACES aproximam,
não provam FPS/calor nem o branco exato no aparelho); harness de
atmosfera é perfil isolado, não a cena do mundo (integração acima
pendente); veredito final é do aparelho.

---

# Integração mundo — Frente AK (2026-12-17)

Posse: `scripts/mundo.gd`, esta seção, marcação do bug em
`docs/qa.md`. Nada publicado. Liga as pendências documentadas das
frentes X (rota), Z (atmosfera), AB (emissores), AF (loot) e V
(folhas — conta abaixo, não forçado).

## 1. Rota alambrado → fenda (bug Frente X, resolvido)

Três selos físicos empilhados, não um:

- **Alambrado**: a abertura era o segmento i=3 (x≈61,2, contra a
  face sul do prédio) e o segmento i=2 (x=59) selava a boca da
  fenda. Agora i=2 é a abertura (vão ≈57,9–60,1, alinhado ao eixo
  x=59 da fenda) e i=3 fecha a face do prédio. Sem atalho novo:
  laterais seguem geometria real (scan abaixo).
- **Fenda em cunha**: giro Y das metades do prédio (7°/−6°) fechava
  o vão de 1,60 m na boca sul pra 0,37 m na saída norte — raio
  passava, a cápsula do Marley (r=0,34) não. Giro Y agora 1,5°/−1,5°
  (tombo segue em X/Z), centros 55,5/62,5: vão medido por raio
  (y=1,0) 1,30 m em z=29,6 → 1,07 m em z=34,0. Passagem estreita
  de verdade, atravessável em pé.
- **Saída norte selada**: profundidade 6 m/centro z=32,5 punha a
  face norte em z=35,5, colada na perna sudoeste do farol
  (colisão x≈59, z≈35,6) — BFS de cápsula não saía. Profundidade
  4,8 m/centro z=31,9 (face norte z≈34,3): sai desviando da perna
  visível. Entulho da boca também saiu do eixo (duas pilhas
  laterais 56,6/61,4 em vez de uma em 59,29,6).
- Comentário da viga alinhado: fundo a **1,275 m** (não 1,4 m);
  cápsula agachada de 1,22 m passa (Frente X).

Prova headless (harness descartável `/tmp/ak_teste.gd`, mundo real
montado, Godot 4.3): scan de raios y=1,0 de z=28,2 — x=54,6 e 56,8
batem `AlambradoRota` em z≈29,57; x=61,2 e 63,4 batem
`PredioDesabadoNorte` em z≈29,4; x=59 atravessa a fenda e só bate
na perna do farol em z=35,37 (já na praça). Colunas livres na
grade fina: x=58,75–59,5. Cápsula r=0,34/h=1,9 livre em
z=29,6/31/32,5/34/35 no eixo; **BFS de cápsula (grade 0,2 m) de
(59; 28,4) chega à praça (z≥36,6)** desviando da perna. Limite:
BFS prova caminho físico pra cápsula, não sensação de controle —
piloto a pé da rota inteira (Frente X) vale re-rodar na integração.

## 2. Atmosfera (Frente Z, ligada)

`_ambiente()` mantém só estrutura (céu/env/sol/frio/rebote, modo e
distância de sombra, grupos `sol`/`ambiente`) e chama
`Visual.aplicar_atmosfera(env, ceu_mat, "depois", Visual.nivel(),
sol, _luz_fria, _luz_rebote)`; `aplicar_era` reaplica com
`"antes"/"depois"` e `_exposicao_atual = 1,08/1,0` (alvo do
adaptativo da era antes também 1,07→1,08; interior 1,12 fica).
Troca de qualidade (`_ao_mudar_qualidade_visual`) reaplica o perfil
da era corrente preservando a exposição adaptativa em curso.
**Nenhuma luz nova.** Medido: depois saturação 0,87/contraste
1,05/fog ligado/sol 1,18/exposição 1,0; antes 0,94/sem fog/sol
0,3/exposição 1,08 (×2 voltas); Baixa sem glow + fog 0,00829,
Alta bloom 0,035 + fog 0,00666. Pendente fora da posse: item 4 da
Frente Z (`gameplay._aplicar_grading_depois` esvaziar) — enquanto
existir, o gameplay pode sobrescrever o perfil depois do mundo.

## 3. Emissores localizados (Frente AB, ligados)

Criados no mundo (`_emissores_audio_localizados`, API estática do
`audio_sintetico` — não precisou do nó do gameplay nem de poll;
síntese dos loops sai no `montar`, cache em disco da 2ª abertura).
Era via `definir_ativo` em `aplicar_era`; teto 2/3/4 propagado em
`_ao_mudar_qualidade_visual` (`Audio.definir_qualidade_emissores`).

| nó | tipo | posição | era |
|---|---|---|---|
| `EmissorFogoCarro` | fogo | (30; 0,7; 8,8) carro queimado | depois |
| `EmissorFogoMercado` | fogo | (37,8; 0,7; −10,2) prateleiras | depois |
| `EmissorMarFarol` | mar | (78; 1,0; 42) direção da praia | ambas |
| `EmissorTVJanela` | tv_janela | (−10,5; 1,8; −6,9) janela vizinha oeste | antes |

Medido: 4 registrados; depois fogo×2+mar ativos/TV inativo; antes
TV+mar ativos/fogo inativo; teto Baixa=2/Alta=4. Na Baixa os dois
fogos (prioridade 1) ganham o orçamento quando todos estão no
alcance — mar/TV cedem, como desenhado na AB.

## 4. Loot de sobrevivência (Frente AF, fonte no mundo)

8 pontos fora do caminho crítico, sem colisão, só era depois,
visual reconhecível (pilha de panos com faixa azul; frasco
translúcido com rótulo/tampa azul; caixa de kit aberta com vão
vazio). Interação é do gameplay: raízes no grupo
`loot_sobrevivencia` e em `mundo.loot_sobrevivencia[id]`, meta
`pickup_id`/`item`/`quantidade`/`texto_interacao` pronta pra
registrar como `pickup:<id>` no padrão existente de lá (esconder
ao pegar + `inventario.adicionar(item, quantidade)` + save de
pegos). Fora de `mundo.itens` de propósito (pertences têm fluxo
próprio). `otim_isento` na raiz: fusão de estáticos não dissolve.

| id | item | posição (base) | onde |
|---|---|---|---|
| `pano_casa` | pano | (−3,35; 0,78; −12,15) | escrivaninha do quarto |
| `alcool_casa` | alcool | (3,95; 0,97; −14,72) | tampo da pia da cozinha |
| `pano_mercado` | pano | (41,4; 1,62; −10,5) | prateleira leste do mercado |
| `alcool_mercado` | alcool | (36,6; 1,62; −10,5) | prateleira oeste do mercado |
| `kit_incompleto_mercado` | kit_incompleto | (42,3; 0,92; −9,2) | sobre o freezer tombado |
| `alcool_farmacia` | alcool | (5,9; 0,03; 13,55) | frente da farmácia (fileira norte) |
| `kit_incompleto_posto` | kit_incompleto | (27,9; 0,03; 13,55) | frente do posto de saúde |
| `pano_avenida` | pano | (21,6; 0,13; −4,35) | calçada sul, perto da Marta |

Mix: pano×3 + alcool×3 + kit_incompleto×2 (tetos do inventário
6/3/2) — dá pra fabricar bandagem e completar kit sem sobrar
álcool pra tudo: escolha, não power fantasy. Medido: 8 no grupo,
meta completa, zero `CollisionShape3D`, ocultos na era antes,
visíveis na depois. **Ainda não coletável** até a frente de
integração registrar os pickups no gameplay (linhas acima).

## 5. Folhas na quadra (era antes) — não coube, não forçado

Conta com o medido da Frente V (217/443/782 partículas emitindo
estimadas contra tetos 220/450/800 em Baixa/Média/Alta): o efeito
`folhas` padrão tem amount 36; com ratio 0,35/0,7/1,0 soma
≈+13/+25/+36 → **230/468/818, estoura os três tetos**. E o
orçamento da otimização soma todo sistema registrado
(`emitindo_base`), mesmo o de outra era — ou seja, folhas só-antes
também diluiria poeira/cinzas/fogo da era depois pelo fator
global. Amount 8 caberia no papel (≈220/449/790) mas 8 folhas
numa caixa de 22×22 m sobre a quadra não lê como nada e ainda
rouba fator do depois. Decisão: **não entrar**; reabrir só se
algum sistema atual ceder amount ou o orçamento passar a contar
por era. (Na era antes o total realmente emitindo é baixo —
poeira/fogo/cinzas são só-depois — o gargalo é a conta registrada,
não o frame do prólogo.)

## Testes (Frente AK)

Harness `/tmp/ak_teste.gd` (mundo real, headless): **49/49 PASS,
0 SCRIPT ERROR** — scan/BFS da fenda, atmosfera depois/antes ×2 +
qualidade Baixa/Alta, emissores por era + tetos, loot (grupo/meta/
sem colisão/eras). Boot gameplay 300 frames: exit 0, **0 SCRIPT
ERROR**. Boot menu na mesma rodada pegou parse error em
`main_menu.gd` (outra frente editando o arquivo ao mesmo tempo,
fora desta posse) — retestar na integração. `progresso.json`
preservado (não existia nesta VM; boot não criou). Limites:
visual/audição/FPS só o iPhone 13; loot ainda não coletável (item
4); grading do gameplay pode sobrescrever atmosfera (item 2).

## Geografia praça/farol — Frente AR (2026-12-17)

Correção das inconsistências da Frente Y, só em `scripts/mundo.gd`
(gameplay não foi editado; coordenadas novas abaixo são para a
integração aplicar). Diagnóstico confirmado por scan de cápsula
(r=0,34) antes/depois — não era só caixa maior que o visual:

- **Prédio desabado**: metade leste era x59,7–65,3 / z29,5–34,3 e
  cobria o centro da praça/farol (63,33), o carro de cobertura e
  selava a faixa sul. Estreitada para **x59,7–62,5** (centro
  61,1; tamanho 2,8×4,4×4,8), com laje caída baixa a sudeste
  (63,6; 29,9). Face oeste da fenda (x=59,7) e giros intactos:
  **vão da AK não regrediu** (1,30 m boca sul → 1,07 m).
- **Farol**: base cheia do modelo de 30 m tinha plinto r=6,26 e
  pernas r=5,3 — engolia centro, carro, suprimentos e o ponto do
  Kaick e vazava para aterros/canal. Nó em **escala XZ 0,60**
  (altura segue 30 m): plinto r=3,76, pernas r=3,18, tambor
  r=2,77. Dá para circular a base; centro (63,33) livre.
- **Bolsão NE do perímetro**: aterros recuam só no trecho da praça
  — face norte **z=40,4** (antes 37,4) para x≥42, face leste
  **x=70,4** (antes 67,4) para z≥22 — com degraus de escombro nos
  cantos (43,2; 40,1) e (70,1; 23,2) e chão de base estendido.
  Comida (60,5; 38,3), foto (63,8; 38,4) e estrutura aberta
  (69,0; 33) saem de dentro dos aterros **sem mudar de
  coordenada**. Bolsão segue fechado por geometria física
  (aterro/escombro/alambrado), zero parede invisível, sem fuga.
- **Praça recortada pelo chão real**: disco r=13,5 vira plataforma
  + disco r=10,8 e anéis 4,6–5,9 / 5,9–7,2 / 7,2–8,6 + pedra
  portuguesa 8,6–10,8, cada segmento só onde há bolsão (não flutua
  sobre o Canal 4, não some no aterro nem dentro do prédio).
  Caminhos azuis encurtados (r7,4–10,6) com o mesmo recorte.
  Pergolado (51,2; 36,6), bancos, 5 luminárias, quiosque
  (50,5; 29,2), parque infantil (68,2; 26,6), academia
  (55,5; 39,3), bicicletário (67,2; 39,6), bebedouro (50,8; 39,6),
  mastro (69,4; 38,2), ixoras e árvores reposicionados para dentro
  do bolsão (antes: anéis r=12–15,5 no aterro/canal/avenida).
  Silhuetas de fundo norte foram para z=44,5, atrás dos aterros
  (estavam dentro da praça, sem colisão).
- **Saída leste cooperativa**: muro de escombros físico na linha
  x=66,8 (sul z28,4–31,3; norte z34,7–40,4) com pilares/viga de
  portão no vão z31,3–34,7 — exatamente o que a estrutura do
  gameplay fecha em (66,8; 33) e abre deslizando para (69,0; 33).
  Antes dava para contornar a estrutura pelas pontas; agora
  fechada sela e aberta atravessa para o bolsão leste
  (x67,2–70,4), fechado pelo aterro. `marley_atravessou`
  (x>67,15) continua válido.

### Coordenadas para a integração aplicar no gameplay

| item | antes | novo (exato) | motivo |
|---|---|---|---|
| carro de cobertura | (60,5; 0; 34,5) rot Y 24° | **(59,9; 0; 36,6) rot Y 45°** | estava dentro da metade leste do prédio e do plinto; novo fica fora de geometria, eixo NW–SE como cobertura dos tiros vindos do Kaick (65,5; 36,5), logo ao sair da fenda. Atualizar também o centro do gatilho `rota_abrigo` para (59,9; 0; 36,6) |
| suprimento água | (57,6; 0,35; 35,8) | **(57,2; 0,35; 38,6)** | posição antiga cai dentro do carro novo; nova em chão livre da faixa norte |
| suprimento kit médico | (66,2; 0,35; 30,6) | **(65,2; 0,35; 35,6)** | faixa sudeste antiga é bolsão selado por laje/entulho/pernas do farol/muro da saída (BFS cápsula não entra); novo na faixa nordeste da praça, alcançável |
| suprimento munição | (64,6; 0,3; 28,4) | **(63,2; 0,3; 35,9)** | idem: antiga no bolsão sudeste selado (e dentro do escorregador do parque reposicionado); nova na faixa norte, ao lado da base do farol |
| estrutura aberta (`ESTRUTURA_X_ABERTA`) | 68,4 | **69,0** | deslize de 1,6 m deixava vão de 0,9 m entre muro do portão e estrutura (pinçamento p/ cápsula/Kaick); 69,0 abre vão de 1,5 m e ainda sobra corredor leste de 1,05 m até o aterro (x=70,4) |
| waypoint Kaick sul | (67,1; 0; 29,9) | **(67,9; 0; 30,0)** | antigo dentro do muro sul da saída; novo no bolsão leste, contornando a estrutura aberta pelo sul. Lado norte equivalente: (67,9; 0; 36,0) no lugar de z=36,1 |
| comida / foto / Kaick revelação (65,5; 36,5) / sustentar (65,95; 33) / estrutura fechada 66,8 | — | **sem mudança** | bolsão novo libera as coordenadas vigentes |

### Prova (Frente AR)

Harness em `~/workspace/frente-ar-capturas/harness_ar.gd` (cópia
isolada do projeto, gameplay real, era depois): scan de cápsula
r=0,34 nos pontos da praça + BFS em grade de 0,25 m
(fenda→praça/carro/suprimentos/Kaick com estrutura fechada;
saída selada fechada; fenda→saída/waypoints com estrutura aberta;
sem fuga além das faces x=70,4/z=40,4), capturas antes/depois nos
mesmos enquadramentos em `~/workspace/frente-ar-capturas/`.
Resultados medidos: **antes** — comida/foto dentro do aterro
norte, estrutura aberta dentro do aterro leste, Kaick revelação
dentro da colisão do farol, carro dentro do prédio, e BFS da
fenda só alcançava o carro (praça/suprimentos/saída
inalcançáveis, 216 células). **Depois** — todos os 14 pontos
livres; BFS fenda→centro/carro/comida/foto/água/kit/munição/
Kaick/frente da estrutura **OK** com estrutura fechada, saída
leste **selada** fechada e **atravessável** aberta (incl.
waypoints sul/norte do Kaick), fuga=false em tudo; boot gameplay
300 frames exit 0, **0 SCRIPT ERROR** em todos os logs. `progresso.json`
preservado (backup + restauração conferida por md5).
Limites: visual/FPS só o iPhone 13; coordenadas da tabela só
valem depois que a integração aplicá-las no gameplay (o harness
"depois" simula exatamente essa aplicação).

## Materiais PBR de rua — Frente AW (2026-12-17)

Close de rua legível sem ruído, só em `scripts/visual.gd` (nenhum
material/draw/tri novo no jogo; cache e compartilhamento intactos).
Regra aplicada: contraste baixo + grão fino — a variação mora na
escala média (mancha/remendo/desgaste), o grão só quebra a luz.
Diagnóstico do antes (harness isolado, seção de rua em escala real,
atmosfera "depois" do perfil Z): asfalto salpicado tipo granito,
pedra portuguesa "vaca malhada", reboco ainda pontilhado no close,
ciclovia salmão, faixa branca estourada sem desgaste legível, telha
como placa ondulada (canal 33 cm/fileira 50 cm), meio-fio manchado.

| superfície | mudança | desvio albedo antes→depois | desvio normal antes→depois |
|---|---|---|---|
| asfalto | agregado fino contido, rachadura fina/rara, AO 0,89→0,96 | 0,113→0,057 (p5–p95 131–227→183–222) | 0,141→0,049 |
| asfalto_remendado | agregado celular fino, junta de betume contida | 0,064→0,041 | 0,068→0,033 |
| ciclovia | vermelho fundo (g/r 0,41→0,32, sem rosa/salmão), comida mais rara | albedo (0,56;0,23;0,19)→(0,50;0,16;0,13) | 0,052→0,015 |
| calcada/concreto | umidade contida, junta 3px dura→2px com ombro macio, escurecimento 0,20→0,13 | 0,076→0,038 | 0,052→0,019 |
| pedra_portuguesa | preto 0,20→0,34 / branco 0,80→0,74, onda 3 ciclos/repetição (~0,74 m), junta de areia fina | 0,278→0,188 | 0,040→0,017 |
| meio_fio | tinta comida sem mancha (0,60→0,74 no gasto) | 0,092→0,038 | 0,021→0,007 |
| faixa_pintura | base 0,95→0,88 (não estoura), desgaste + agregado furando | média 0,853→0,786 | 0,022→0,009 |
| reboco | descasca/fio raros e fracos; dano legível segue nos decals | 0,035→0,017 | 0,005→0,004 |
| telha | 10 canais (~20 cm) × 6 fileiras (~33 cm), variação por peça (hash com wrap, ~1/6 queimada), musgo contido | 0,089→0,086 (média 0,917→0,891) | 0,082→0,082 |
| metal_pintado (novo) | farol preto/branco: casca de laranja, ferrugem contida, risco até o metal | — | 0,008 |

Rugosidade/metallic coerentes: tinta viária/ciclovia 0,86–0,97
(desgaste mais áspero), asfalto ~0,93, pedra/calcada ~0,92–0,95,
reboco 0,94, telha 0,88–0,93; metallic 0 em tudo que é pedra/tinta.
`normal_scale` e força de normal/AO assado agora por superfície
(asfalto 0,42; rua/pedra 0,34–0,38; telha 0,45; faixa/metal 0,22;
`ao_light_affect` 0,5 na rua, antes 0,7). Escala UV não mudou
(triplanar 0,5 = repetição ~2 m; vértice 0,45/m = ~2,2 m) — os
tamanhos de peça acima foram calibrados para essa repetição.
`generico`, `metal_ferrugem`, `tinta`, madeira/tecido/cerâmica/
folhagem/tronco/terra/pedra: **não mexidos** (já estavam bons ou
fora do escopo de rua).

### Integração do farol (construtor) — FEITA pela Frente BC

> **Integrado em 2026-12-17 (Frente BC):** as duas linhas de
> `modelo_farol` em `construtor.gd` (1225–1226) agora usam
> `material_vertice("metal_pintado", 1.0)` sem `metalico`, como
> prescrito abaixo. Prova na seção "Farol metal pintado — Frente BC"
> no fim deste doc.

O farol preto/branco ainda usava `material_vertice("generico", …)`
em `construtor.gd` — sem ferrugem possível. Trocar as duas linhas
por `material_vertice("metal_pintado", 1.0)` (sem `metalico`: o ORM
é absoluto — tinta rug ~0,5/metallic 0, ferrugem rug 0,95, risco
metallic 0,85; passar rugosidade 0,5 multiplicaria o ORM e deixaria
a ferrugem glossy). Custo: +1 conjunto de texturas 96² (~110 KB com
mips) no cache, mesmos 2 materiais/draws (substituem os `generico`
do farol). Ferrugem é multiplicador: aparece no branco e só escurece
o preto — limitação do contrato cor-de-vértice, declarada.
Borda retangular do remendo de asfalto continua sendo geometria;
quebrar a borda é decal `cinza`/`mancha` por cima (Frente R), não
textura triplanar.

### Prova (Frente AW)

Harness `~/workspace/frente-aw-capturas/harness_aw.gd` em cópia
isolada (`/tmp/aw-proj`, OpenGL/llvmpipe via Xvfb): estatísticas de
albedo/ORM/normal por tipo + 3 capturas antes/depois nos mesmos
enquadramentos em `~/workspace/frente-aw-capturas/{antes,depois}/`
(`rua_close`, `parede_telha_farol`, `chao_close`; logs ao lado).
Materiais registrados no harness: **12 antes → 12 depois** (o
`metal_pintado` ocupa o lugar do `generico` do farol). Boot headless
do projeto (cópia isolada, 240 frames): exit 0, **0 SCRIPT ERROR**.
Limites: llvmpipe ≠ iPhone 13 — cor final sob o sol/ACES do aparelho,
faiscamento de normal no rasante e custo por pixel só o teste no
Xogot confirma; nada aqui sobe draws/tris nem tamanho de textura.

## Farol metal pintado — Frente BC (2026-12-17)

Integração da superfície `metal_pintado` da Frente AW, só em
`scripts/construtor.gd` + esta marcação. Nada publicado.
`modelo_farol` linhas 1225–1226: `FarolPreto`/`FarolBranco` trocam
`material_vertice("generico", 0.5, 0.6)` / `("generico", 0.58, 0.25)`
por `material_vertice("metal_pintado", 1.0)` nos dois, sem
`metalico` (ORM absoluto: rugosidade 1,0 não multiplica o canal G;
metallic segue 1,0 × canal B — tinta ~0, risco 0,85). Menu
(`main_menu.gd:1183`, 17,5 m) e mundo (`mundo.gd:1841`, 30 m com
colisão) chamam o mesmo `modelo_farol` — um ponto só de troca cobre
os dois, sem tocar em menu/mundo/visual.

### Prova (Frente BC)

Harness em cópias isoladas antes/depois (Godot 4.3, Xvfb/opengl3,
`~/workspace/frente-bc-capturas/{antes,depois}/`, logs ao lado),
`modelo_farol` nos parâmetros exatos do menu e do mundo:

| modelo | draws | materiais únicos | texturas únicas | tris |
|---|---|---|---|---|
| menu 17,5 m | 5 → **5** | 5 → **4** | 6 → **6** | 4.058 → 4.058 |
| mundo 30 m | 5 → **5** | 5 → **4** | 6 → **6** | 4.128 → 4.128 |

Materiais caem um: preto e branco agora compartilham o mesmo
material cacheado (`vert|metal_pintado|1.00|0.00`, mesmo instance id
nos dois meshes e entre chamadas repetidas). Texturas do farol não
sobem (o conjunto `metal_pintado` 96² substitui o `generico` 96²
dele); no jogo inteiro é o +1 conjunto já contado pela AW, porque
`generico` segue usado em outros lugares. Material medido:
`vertex_color_use_as_albedo`, roughness 1,0 com textura ORM canal G,
metallic 1,0 com a mesma ORM canal B, `normal_scale` 0,22.
Capturas close antes/depois nos mesmos enquadramentos
(`farol_close`, `farol_trelica_close`): ferrugem legível no tambor/
treliça brancos; no preto só escurece (multiplicador, limitação
declarada pela AW). Boot headless cópia isolada: menu 240 frames e
gameplay 300 frames, exit 0, **0 SCRIPT ERROR** nos dois
(`boot_menu.log`/`boot_gameplay.log` nas capturas).
Limites: llvmpipe/Compatibility ≠ Mobile do iPhone 13 — leitura da
ferrugem sob o sol/ACES e custo por pixel só o aparelho confirma.

## CC0 cenário complemento — Frente BG (2026-12-17)

Posse: `scripts/construtor.gd` (só comentários da seção CC0),
`assets/cenario_cc0.json`, esta seção. Nada publicado; **integração
na cena é da frente do mundo** — nenhum modelo novo foi colocado no
mundo/menu nesta frente, `modelo_cc0` já instancia qualquer chave.
Catálogo: **19 → 45 modelos**; os 19 antigos intactos (base64
conferido idêntico). Arquivo 3.933.926 → **7.805.363 bytes**;
projeto total 8.050.168 → **11.923.071 bytes (~11,37 MiB) < 16 MiB**
(folga ~4,6 MiB; medido na árvore local, inclui docs).

### Fontes e licença (verificadas)

- **Poly Haven** (CC0 1.0, catálogo completo de 522 modelos
  consultado via API): não tem geladeira, bicicleta, moto, carro,
  máquina de lavar, rede, parabólica nem fogão a gás. Tem
  ventilador de teto, tanque LPG, porta de enrolar, barreira,
  gerador etc. — 16 embarcados abaixo, pipeline da Frente J
  (textura difusa 384/256, normal/ARM 192/128, gltfpack `-noq -sv`).
- **3DAssets.dev** (CC0 1.0 Universal declarado no manifesto dos
  packs; geometria **gerada por IA** — pack de eletrodomésticos
  "Claude Fable 5.1", pack de rua "Claude Opus 5" — registrado no
  campo `autor` de cada modelo): eletrodomésticos de geometria
  detalhada (dobradiça, gaxeta, puxador, grade) mas **material liso
  sem textura**; julgados em render antes de embarcar — forma
  simples/eletro lê bem, veículo não (abaixo). Pipeline: GLB
  quantizado → gltfpack `-noq` (desquantiza; Godot 4.3 rejeita
  `KHR_mesh_quantization`) → merge por material (transform assado
  nos vértices, animações de porta descartadas, WebP→JPEG 256):
  draws = materiais (3–5 nos eletro, antes 8–11 primitivas).
- Avaliados e **não embarcados**: Mint (CC0, image-to-3D ~19k tris
  por modelo, escala normalizada — geladeira/fogão/bicicleta/moto/
  rede com suporte; risco de forma derretida e proporção errada,
  não valeu contra as opções acima); Kenney/Quaternius (CC0 mas
  low-poly estilizado, destoa do realista); Sketchfab CC0 (download
  exige conta/OAuth); ambientCG (modelos escassos, sem as lacunas).
  Caixa d'água não foi buscada (proibição do usuário).

### Modelos novos (chave → uso sugerido p/ integração)

| chave | fonte | autor | tris orig. → embarcado | draws | tam. m | GLB |
|---|---|---|---|---|---|---|
| geladeira | 3DAssets.dev fridge freezer 600 | IA Claude Fable 5.1 | 1.836 → 1.836 | 4 | 0,60×1,85×0,77 | 83 KB |
| maquina_lavar | 3DAssets.dev top load 400 | IA Claude Fable 5.1 | 1.590 → 1.590 | 4 | 0,44×0,87×0,71 | 73 KB |
| ventilador_coluna | 3DAssets.dev pedestal fan | IA Claude Fable 5.1 | 2.172 → 2.172 | 4 | 0,42×1,22×0,41 | 79 KB |
| microondas | 3DAssets.dev countertop 500 | IA Claude Fable 5.1 | 1.600 → 1.600 | 5 | 0,51×0,30×0,49 | 73 KB |
| ar_split | 3DAssets.dev split indoor | IA Claude Fable 5.1 | 936 → 936 | 4 | 0,90×0,29×0,25 | 41 KB |
| ar_condensadora | 3DAssets.dev outdoor unit | IA Claude Fable 5.1 | 2.316 → 2.316 | 3 | 0,81×0,61×0,44 | 96 KB |
| banquinho | 3DAssets.dev plastic stool | IA Claude Opus 5 | 288 → 288 | 1 | 0,34×0,44×0,34 | 13 KB |
| parabolica | 3DAssets.dev satellite dish | IA Claude Opus 5 | 384 → 384 | 4 | 0,70×1,23×0,95 | 39 KB |
| poste_transformador | 3DAssets.dev utility pole | IA Claude Opus 5 | 1.700 → 1.700 | 5 | 1,50×7,04×0,72 | 95 KB |
| caixa_medidor | 3DAssets.dev meter boxes | IA Claude Opus 5 | 560 → 560 | 4 | 1,40×1,80×0,37 | 36 KB |
| ventilador_teto | Poly Haven ceiling_fan | Ulan Cabanilla | 16.356 → 4.499 | 1 | 1,46×0,52×1,46 | 183 KB |
| botijao_gas | Poly Haven small_lpg_tank | Ulan Cabanilla | 15.042 → 2.999 | 1 | 0,41×0,64×0,41 | 134 KB |
| porta_enrolar | Poly Haven rollershutter_door | MP | 552 → 552 | 1 | 1,08×2,40×0,30 | 90 KB |
| barreira_concreto | Poly Haven concrete_road_barrier | Amal Kumar | 60.928 → 2.996 | 1 | 1,55×0,83×0,64 | 111 KB |
| pneu_velho | Poly Haven old_tyre | MP | 2.880 → 2.880 | 1 | 0,60×0,60×0,17 | 122 KB |
| saco_lixo | Poly Haven trashbag | Benny Weimer | 4.482 → 2.998 | 1 | 0,53×0,58×0,46 | 109 KB |
| saco_cimento | Poly Haven cement_bag | PierreB3D | 844 → 844 | 1 | 0,46×0,18×0,70 | 55 KB |
| caixa_papelao | Poly Haven cardboard_box_01 | Rahul Chaudhary | 16.952 → 3.000 | 1 | 0,39×0,34×0,52 | 106 KB |
| gerador | Poly Haven portable_generator | James Ray Cock | 26.419 → 5.881 | 2 | 0,82×0,58×0,56 | 329 KB |
| comida_enlatada | Poly Haven long_life_food | Mia Pecina Zorko | 4.712 → 3.198 | 1 | 0,52×0,24×0,11 | 131 KB |
| caixa_utilidade | Poly Haven utility_box_01 | James Ray Cock | 4.404 → 3.198 | 1 | 0,52×1,12×0,43 | 123 KB |
| relogio_parede | Poly Haven wall_clock | PierreB3D | 3.658 → 2.998 | 2 | 0,32×0,32×0,05 | 149 KB |
| boombox | Poly Haven boombox | Thomas Paul Mouilleron | 10.168 → 4.229 | 2 | 0,72×0,47×0,19 | 192 KB |
| galao_plastico | Poly Haven plastic_bottle_gallon | Rahul Chaudhary | 13.728 → 2.998 | 1 | 0,17×0,27×0,13 | 90 KB |
| galao_combustivel | Poly Haven metal_jerrycan_green | Ulan Cabanilla | 9.636 → 2.999 | 1 | 0,36×0,50×0,17 | 136 KB |
| mangueira_parede | Poly Haven garden_hose_wall_mounted_01 | Kuutti Siitonen | 11.684 → 3.998 | 1 | 0,47×0,55×0,25 | 144 KB |

Origem/frente (conferir antes de posicionar): chão y=0 e frente
+Z em geladeira (freezer embaixo, duplex), máquina de lavar
(estreita: escala sugerida ~(1,35; 1,05; 0,95) → ~0,59 m de
largura), ventilador de coluna, micro-ondas, condensadora,
banquinho (rosa — tint resolve), poste (branco/cruzeta laranja —
tint cinza-marrom), caixa de medidor (painel de parede 1,4×1,8
com caixas e cabos; encostar na parede), botijão (vermelho gasto,
forma de P13 — tint laranja/azul por distribuidora), porta de
enrolar (variante limpa; a grafite com texto estrangeiro foi
podada), barreira, sacos, caixa, gerador (amarelo), galões, caixa
de utilidade (quadro elétrico azul de rua). Exceções: **ventilador
de teto** origem no teto, pendura até y=−0,52; **relógio** e
**pneu** origem no centro; **mangueira** centro aprox.
(y −0,30…+0,26); **ar_split** base y=0 com x deslocado
(−0,48…+0,42); **parabólica** base no suporte de parede, prato
p/ +Z inclinado p/ cima (atrás pode não ter face — não expor as
costas); **comida_enlatada** fileira de latas/caixa de leite
0,52 m (prateleira do mercado/despensa, rótulo estrangeiro
pequeno); **saco_cimento** tem "CEMENT" pequeno na lateral.
Eletro 3DAssets.dev é branco liso: tint de poeira da era depois
funciona; ímã/recado na geladeira segue por cima no mundo se a
integração trocar a procedural (a procedural detalhada da cozinha
não foi mexida).

Uso sugerido: geladeira 2ª casa/caída (rot. X 90°), máquina de
lavar na área de serviço/quintal, ventiladores sala/quarto,
micro-ondas na bancada, split dentro + condensadora fora nas
casas vizinhas, banquinho no quintal/mercado, parabólica em
telhado/parede das vizinhas, poste com transformador na avenida
(complementa a fiação do kit; colisão caixa fina), caixa de
medidor na fachada, botijão ao lado do fogão/quintal, porta de
enrolar no Mercado Ultra/comércio (escala X p/ vão maior),
barreira na avenida/bloqueio, pneu/saco de lixo/caixa de papelão/
saco de cimento como dressing de rua/obra, gerador no mercado/
beco, latas na prateleira, relógio/boombox no interior, galões e
mangueira no quintal.

### Rejeitados no render (não embarcar lixo)

- **Bicicleta/moto/scooter 3DAssets.dev** (1.076/932/540 tris):
  roda vira disco liso sem raio, cor pastel flat — kit low-poly,
  destoa dos props Poly Haven de perto. Lacuna segue p/ modelo
  sob medida ou biblioteca melhor.
- **Fogão a gás brasileiro**: o range 900 da 3DAssets.dev é preto
  premium 5 bocas/forno duplo — o fogão branco atual lê mais
  brasileiro. Não embarcado.
- **Rede de dormir**: só Mint com suporte de jardim (não é rede
  nordestina de gancho). **Carro brasileiro**: nada CC0 realista
  (Poly Haven só o sob lona já embarcado; Kenney é toy).
- Poly Haven `modular_electricity_poles` é folha de kit (13 m,
  42k tris após simplificar), `vintage_microwave` é madeira
  anos 70 de 1,07 m, `propane_tank` perde p/ o LPG no formato.

### Carregamento / menu

Chaves novas **não estão na lista de pré-aquecimento do menu**
(posse do menu): sem quebra — o JSON do catálogo já parseia no
menu pelas chaves antigas e cada chave nova só decodifica/parseia
no 1º `modelo_cc0` (gameplay). Se a integração puser eletro no
interior do prólogo, vale acrescentar essas chaves à lista do
menu p/ não pagar parse na cutscene. Fallback procedural e tint
valem p/ todas as chaves novas sem mudança de código.

### Prova (Frente BG)

Render de julgamento (Godot 4.3 Xvfb/opengl3, folhas em
`~/workspace/frente-bg-cc0/folha*.png`) de 34 candidatos antes da
escolha. Harness headless em cópia isolada instanciando as 26
chaves via `modelo_cc0` com tint+colisão: **26/26 carregam**,
tris/draws medidos = tabela, colisão presente; chave desconhecida
→ caixa de fallback sem quebrar; `cc0_stats` catálogo 45, falhas
só a chave de teste; parse das 26 ≈1,6 s nesta VM (inclui JSON).
Boot headless cópia isolada: menu 240 frames e gameplay 300
frames, exit 0, **0 SCRIPT ERROR** nos dois. Limites: visual/FPS/
VRAM (texturas novas em ASTC no iOS) só o iPhone 13 confirma;
eletro sem textura pode ler liso de perto — julgamento final no
aparelho, começando pela geladeira.


## CC0 novos na cena — Frente BV (2026-12-17)

Posse: `scripts/mundo.gd`, esta seção. Nada publicado. Os 26
modelos novos da Frente BG entraram na cena — **todas as 26
chaves usadas**: 18 instâncias visíveis na era antes, 29 na era
depois (contagem por meta `cc0` no harness). Par antes limpo ×
depois empoeirado/tombado no mesmo lugar via `_cc0_era` (grupo de
era na raiz, `aplicar_era` liga/desliga visível e colisão; nunca
os dois visíveis juntos). Escala/origem/tint da tabela BG;
colisão fiel só onde bloqueia de verdade (parede, tampo e miúdo
baixo sem colisão — pisa por cima, zero parede invisível); LOD
curto no interior/quintal (30–45 m) e sombra desligada no miúdo
de interior. Sem caixa d'água; sem texto estrangeiro legível
(latas com rótulo virado pro painel da gôndola, sacos de cimento
com a lateral do texto pra parede, porta de enrolar é a variante
limpa podada pela BG). Fusão W/era respeitadas: `modelo_cc0` já
nasce `otim_isento`, fora da fusão de estáticos.

### Casa (antes vivida × depois empoeirada/tombada)

- **Geladeira duplex CC0 em pé** na cozinha substituindo a
  procedural (frente −X, 0,65×1,85 m, ímãs/foto/recado por cima
  na face nova) + **micro-ondas sobre ela** (clássico BR; armário
  de parede encurtado pra não invadir). Depois: geladeira caída
  procedural detalhada da BD mantida (cavidade/prateleiras leem
  melhor que o modelo fechado deitado) e micro-ondas caído no
  chão ao norte dela, fora da faixa oeste da mesa.
- **Ventilador de teto CC0** na sala substituindo o procedural
  (origem no teto a 3,03 m, pás a ~2,52 m; mesmo nó nas duas
  eras — gira no antes, torto e parado no depois, `_ventilador`
  preservado). **Ventilador de coluna** no quarto encarando a
  cama; depois tombado ao longo da divisória.
- **Ar split** alto na parede do fundo do quarto +
  **condensadora** no quintal do fundo, do outro lado da mesma
  parede; depois poeira e leve tombo, presos no lugar.
- **Relógio de parede CC0** na divisória do quarto (o da sala
  segue o procedural das 19h07); depois torto no prego.
  **Boombox** no fundo do criado-mudo (livro foi pra frente do
  tampo); depois empoeirado no mesmo lugar.
- Quintal da frente como área de serviço: **máquina de lavar**
  encostada na parede oeste (escala BG 1,35/1,05/0,95),
  **mangueira** no suporte ao lado, **galão plástico** e
  **banquinho** perto do varal, **botijão de gás** encostado na
  parede leste. Depois: máquina empoeirada com colisão, miúdo
  tombado, botijão deitado — rota porta→portão (x~0) livre.
- Fachada/muro: **parabólica** no suporte da parede leste
  (prato pra rua, costas nunca expostas; depois pendurada torta)
  e **caixa de medidor** (padrão de energia) encostada no muro
  da frente, com colisão nas duas eras.

### Rua e mercado

- **Poste com transformador** no beco sul (34,2/−19,2, tint
  cinza-marrom, colisão fina): a avenida já tem os postes do kit
  com fiação; este alimenta as casas do fundo, fora da rota do
  Canal 5. **Caixa de utilidade** (quadro elétrico azul) na
  calçada norte. Os dois nas duas eras, tint meio-termo.
- **Porta de enrolar CC0** do Mercado Ultra substituindo a caixa
  procedural: lâminas escaladas pro vão de 4,2 m, meio descida e
  torta, borda inferior a ~1,95 m (passa por baixo em pé), nome
  em `NOMES_DESTRUICAO` (no antes ela segue enrolada aberta).
- Dressing do depois fora do caminho, miúdo baixo sem colisão:
  **barreira de concreto** reforçando o limite leste sem selar a
  faixa sul (com colisão), **pneu velho** ×2 (rua encostado e
  beco deitado, tint escuro), **saco de lixo** ×2, **saco de
  cimento** ×2 empilhados no canto leste do mercado e **caixa de
  papelão** ×2 na frente do mercado.
- Mercado por dentro: **gerador** trazido depois da bomba no
  canto do fundo (com colisão) + **galão de combustível** ao
  lado; **comida enlatada** em fileira no topo da gôndola
  central nas duas eras (limpa antes, empoeirada depois).

### Métricas (harness BV, mesmos enquadramentos antes/depois)

Contagem estática por frustum (superfícies de GeometryInstance
visível com AABB no frustum e dentro da faixa de visibilidade,
sem passe de sombra e **sem oclusão** — inclui o que está atrás
de parede, é teto, não o draw real do frame). Draws/tris sobem
onde os modelos entraram, como esperado; a praça não mudou.

| ponto | draws antes → depois | tris antes → depois |
|---|---|---|
| cozinha antes | 306 → 316 | 203.948 → 211.982 |
| cozinha depois | 344 → 365 | 220.176 → 252.656 |
| sala antes | 288 → 300 | 166.514 → 182.439 |
| quarto antes | 83 → 98 | 67.996 → 80.647 |
| quarto depois | 94 → 109 | 71.719 → 84.370 |
| quintal antes | 223 → 255 | 108.681 → 141.604 |
| quintal depois | 235 → 269 | 106.759 → 141.026 |
| rua depois | 388 → 404 | 230.972 → 262.170 |
| mercado frente antes | 103 → 109 | 78.881 → 83.779 |
| mercado frente depois | 118 → 132 | 78.893 → 103.897 |
| mercado dentro depois | 76 → 85 | 50.058 → 63.836 |
| beco poste depois | 77 → 85 | 101.601 → 112.181 |
| praça do farol depois | 98 → 98 | 73.488 → 73.488 |

### Prova

- Capturas Xvfb 960×540 antes/depois nos mesmos 17
  enquadramentos (cozinha/sala/quarto/quintal nas duas eras, rua,
  mercado frente/dentro/fundo, beco, praça) em
  `~/workspace/frente-bv-capturas/{antes,depois}/`, logs ao lado,
  harness `harness_bv.gd` na mesma pasta (cópias isoladas
  `proj-antes`/`proj-depois`, HOME fora de /tmp). AABB de cada
  instância nova conferido no log (encosto em parede/tampo/chão;
  mangueira, medidor, relógio e porta de enrolar reajustados
  pelo AABB medido).
- BFS de cápsula (r=0,34 m) era depois, tudo PASS nos dois
  lados: casa spawn→porta/mesa/quarto-mochila/fogão, quintal
  porta→portão→rua, rua casa→mercado, mercado
  entrada→balcão/fundo/freezer e praça fenda→centro.
  `BV_FALHAS=0` antes e depois.
- Era antes/depois ×2: 18 CC0 novos visíveis no antes e 29 no
  depois nas duas voltas, sem quebrar. Boot gameplay headless
  (cópia isolada, 300 frames) exit 0, **0 SCRIPT ERROR** (o
  `Parameter "m" is null` do dummy renderer é pré-existente).

### Limites honestos

- Draws/tris do harness são teto por frustum sem oclusão; o
  custo real por frame (e FPS/calor/VRAM) só o iPhone 13
  confirma. Miúdo de interior com LOD curto e sem sombra ajuda,
  mas boombox/relógio/latas/gerador são modelos de 3–6k tris
  pra objetos pequenos — é o catálogo que existe.
- Eletro 3DAssets.dev é branco liso sem textura (geladeira,
  micro-ondas, máquina, split): lê bem na captura da VM, o
  julgamento final de perto é no aparelho.
- Geladeira do antes é duplex de freezer embaixo e a caída do
  depois é a procedural da BD: mesmo eletro na leitura da cena,
  geometria de portas não é idêntica entre eras.
- Condensadora e gerador ficam em cantos pouco vistos (fundo da
  casa/mercado): estão lá pra exploração, não pro plano aberto.

## Draws interior CC0 — Frente BW (2026-12-17)

Posse: `scripts/mundo.gd`, esta nota. Nada publicado. Sem tirar
modelo nem volume: geometria é a mesma, muda faixa de desenho,
sombra e submissão (fusão). Três frentes:

- **Faixa CC0 respeitada + tabela por cômodo × tamanho.** O
  `lod` explícito do `modelo_cc0` (meta `otim_isento` na raiz)
  era sobrescrito pelo `_aplicar_lod` com 48/80/130 — miúdo de
  interior desenhava do outro lado do bairro. Agora vale o
  menor entre faixa explícita e teto por zona/tamanho da raiz:
  casa 24/30/38 m (miúdo <0,65 m / médio <1,3 m / eletro
  grande), quintal 28/34/44, mercado por dentro 28/36/44
  (porta de enrolar 85, é fachada), rua 32/44/130 (poste,
  barreira e carro coberto ficam). Praça intocada de propósito.
  Interior fundido do mercado (BD) 70→40 m e carrinhos 60→40 m:
  atrás de parede não lê.
- **Sombra desligada onde não lê.** CC0 de interior (casa e
  mercado por dentro, exceto porta de enrolar) não projeta mais
  no passe do sol — dentro de casa a sombra do móvel não lê e o
  contato já vem do AO assado. Quintal/rua mantêm sombra do que
  já projetava (só desliga, nunca religa).
- **Fusão do que a W não alcançava** (`_fundir_interior_bw`,
  depois da fusão W): CC0 nasce com material por superfície
  (1–5 superfícies/modelo) e a W exige `material_override` +
  superfície única, então nenhum CC0 fundia; dressing da era
  antes nasce `visible=false` e a W pula invisível. Funde por
  cômodo × era × material (`assinatura_fusao`, textura por
  identidade, tint na cor de vértice) × banda de faixa × sombra
  × tangente, geometria assada idêntica: 29 superfícies em 12
  grupos (engradados do mercado 4→1, eletro branco da
  cozinha/quintal, dressing do antes). Colisão/nome/meta/era da
  raiz intactos; peça só sai se todas as superfícies fundirem;
  fora animado/referenciado, emissivo/transparente, personagem,
  estrutura grande e a praça. Metas da W
  (`otim_fundido_geo`/`otim_tamanho`/`otim_faixa_base/extra`)
  preservados pra otimizacao auditar igual.

### Métricas (harness BW, mesmos 17 enquadramentos da BV)

Teto por frustum sem oclusão, como na BV (inclui atrás de
parede). Antes medido nesta sessão em cópia isolada — mercado/
praça/beco já diferiam da tabela BV por outras frentes
concorrentes; a comparação válida é antes→depois daqui.
Draws caem em 15/17 pontos e não sobem em nenhum; tris caem
onde o ponto é longe do interior e ficam iguais de perto
(geometria preservada — tris de perto só caem tirando volume,
que não era o pedido). Quarto draws iguais: cada modelo tem
material texturizado único e fusão por material não junta sem
perder textura; o ganho do quarto é sombra (54→48 draws no
passe) e faixa curta vista de fora.

| ponto | draws antes → depois | tris antes → depois | sombra draws |
|---|---|---|---|
| cozinha antes | 316 → 303 | 211.982 → 200.563 | 195 → 179 |
| cozinha depois | 365 → 350 | 252.656 → 232.238 | 193 → 183 |
| sala antes | 300 → 297 | 182.439 → 182.439 | 180 → 167 |
| quarto antes | 98 → 98 | 80.647 → 80.647 | 54 → 49 |
| quarto depois | 109 → 109 | 84.370 → 84.370 | 54 → 48 |
| quintal antes | 255 → 250 | 141.604 → 141.604 | 132 → 108 |
| quintal depois | 269 → 266 | 141.026 → 141.026 | 132 → 113 |
| rua depois | 404 → 393 | 262.170 → 253.014 | 215 → 212 |
| mercado frente antes | 116 → 110 | 88.253 → 88.253 | 86 → 82 |
| mercado frente depois | 139 → 131 | 108.371 → 108.371 | 83 → 79 |
| mercado dentro depois | 92 → 90 | 68.310 → 68.310 | 60 → 58 |
| mercado dentro antes | 69 → 67 | 55.266 → 55.266 | 60 → 58 |
| beco poste depois | 87 → 86 | 112.205 → 112.205 | 59 → 58 |
| praça do farol depois | 99 → 99 | 85.968 → 85.968 | 70 → 70 |
| quintal oeste antes | 203 → 202 | 139.099 → 139.099 | 109 → 100 |
| quintal oeste depois | 192 → 191 | 157.981 → 157.981 | 101 → 91 |
| mercado fundo depois | 240 → 217 | 178.166 → 150.997 | 131 → 120 |

### Prova

- Harness BW (cópias isoladas `proj-antes`/`proj-depois`,
  HOME fora de /tmp, Xvfb/OpenGL 480×270) em
  `~/workspace/frente-bw/`: BFS cápsula casa/quintal/rua/
  mercado/praça tudo PASS antes e depois, era ×2 sem quebrar
  (18 CC0 novos antes / 29 depois nas duas voltas),
  `BW_FALHAS=0` nos dois lados. Capturas do depois nos 17
  enquadramentos conferidas (cozinha/quarto/quintal/mercado
  íntegros, sem geometria/cor quebrada pela fusão).
- Boot gameplay headless (cópia depois, 300 frames) exit 0,
  **0 SCRIPT ERROR**.

### Limites honestos

- Teto por frustum sem oclusão: custo real/FPS/calor só o
  iPhone 13 confirma. O teto continua dominado por vegetação
  (mato/arbustos/grama ~50k tris no frustum da cozinha) e
  luminárias de praça com faixa 130 — fora do escopo interior.
- Faixa curta de interior pode dar pop de miúdo visto de longe
  por janela/porta aberta além de ~24–34 m; de perto (gameplay)
  nada muda. Julgamento final no aparelho.
