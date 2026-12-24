# Cinzas de Aracaju — Godot/Xogot

> **[Nova produção de Cinzas](producao/README.md)** · [Prólogo no Godot](producao/Cinzas-Godot/README.md) · [Cena no Blender](producao/Prologo/Uma-noite-qualquer.blend) · [Prévia dos movimentos](producao/Prologo/Previa/Godot/Marley-movimento.mp4)
>
> Para jogar a nova versão, abra `producao/Cinzas-Godot/project.godot`. O projeto da raiz continua sendo a campanha descrita abaixo.

## Como jogar no iPhone

**[Baixar só o prólogo de Cinzas · ZIP de 118 MB](https://github.com/tn78rw2n5n-lgtm/Cinzas/archive/refs/heads/codex/godot.zip)**

1. Instale o [Xogot na App Store](https://apps.apple.com/br/app/xogot-godot-no-ipad-iphone/id6469385251) e abra o app uma vez.
2. No Safari, toque no link acima. Em **Arquivos → Explorar → Downloads**, toque no ZIP para [descompactá-lo](https://support.apple.com/pt-br/102532).
3. Mantenha pressionada a pasta **Cinzas-codex-godot** e escolha **Mover → No Meu iPhone → Xogot**. Mova a pasta inteira para manter as cenas, os modelos e o áudio juntos.
4. Volte ao Xogot e abra **Cinzas • Uma noite qualquer** na lista de projetos. Se ele não aparecer, use a opção de abrir um projeto e selecione a pasta que contém `project.godot`.
5. Aguarde a importação, vire o iPhone na horizontal e toque em **▶︎ Play**. A cena inicial é `scenes/casa.tscn`.

**Controles de toque**

- Arraste à esquerda para andar. Arraste mais longe para correr.
- Arraste à direita para mover a câmera.
- Toque no canto inferior direito para pular uma cena ou interagir quando aparecer **Toque**. Vá até a mesa para jantar e depois volte ao sofá.
- Toque no canto superior direito para pausar. Toque na tela para continuar.

**Se você já tem a campanha antiga**, mantenha as duas pastas separadas. O ZIP acima já contém o projeto novo. Para colaborar pelo Git, use [Clonar repositório no Xogot](https://docs.xogot.com/documentation/xogot/iossourcecontrol/) com a URL `https://github.com/tn78rw2n5n-lgtm/Cinzas.git` e informe `codex/godot` no campo **Branch**.

O prólogo foi testado no Godot 4.3 para computador. A execução no iPhone ainda precisa ser confirmada.

---

## Campanha da raiz do repositório

Jogo 3D de sobrevivência/drama em terceira pessoa, ambientado em Aracaju
destruída. Protagonista: **Marley** (18 anos, 1,90m, olhos verdes,
cavanhaque, cabelo ondulado médio no corte social). Capítulo 1, "O
Farol": da casa destruída até encontrar **Kaick no Farol** da
Farolândia.

> **Estado real (2026-12-24, operação 24h concluída, ondas 1–35):
> casa grande espaçosa (escada nova acessível, 2º andar, passagem
> cozinha→garagem aberta, 10 objetos bem feitos com animação),
> rostos ancorados e animações refinadas, cutscenes sem corte seco,
> voz/áudio e performance por nível gráfico, 23 clipes Mixamo
> convertidos e integrados (sentar/levantar, conversar sentado,
> pegar por altura, beber café, abrir porta, celular, virar) e
> texturas CC0 embutidas como texto. Lista acumulada honesta:
> `docs/atualizacoes-24h.md` (5.069/3.500, recontagem doc a doc).
> Checkpoint publicado em c7206661; ondas ~18–35 locais aguardando
> publicação em lotes. Veredito final é o teste no iPhone 13.**
> Fluxo do capítulo: prólogo do autor palavra por palavra (pulável)
> → escombros → pertences → rádio do Amaric (Barra, corte
> definitivo) → **placa da Farolândia: CHEGAR AO FAROL** (lanterna no
> peito) → porta-ponte → resgate da vizinha + **escolha moral**
> (entregar comida/kit/água ou ficar com os recursos, com consequência
> no save) → área comercial com **4 contaminados humanos com IA**
> (percepção de visão/audição, grupo com atraso sem telepatia, busca,
> recuo por dor; o Mercado Ultra é cenário, não destino) → avenida do
> farol (viga, carro/janela, corda sobre o Canal 4, alambrado,
> passagem estreita sem volta) → praça do Farol, tiros, **encontro com
> Kaick**, suprimentos com Kaick acompanhando, saída cooperativa e
> tela Capítulo 1 concluído / Capítulo 2 Atalaia. Menu com
> **Continuar** (só com checkpoint válido) / **Novo jogo** (confirma
> antes de apagar progresso) / **Opções**; **dificuldade real**
> Fácil/Normal/Difícil (perfil único em
> `scripts/sistemas/dificuldade.gd`: dano do contaminado, percepção,
> alerta, radiação, cura, munição encontrada etc.; Normal = base
> intacta; trocar na pausa vale na hora); **save/checkpoint** atômico
> com backup em `user://progresso.json` (retoma sem replay do
> prólogo). Pickups no mundo: máscara, pistola (balcão do Mercado
> Ultra), kit médico e loot de sobrevivência (pano/álcool/kit
> incompleto), persistidos no checkpoint. Personagens são os
> **modelos Mint CC0** (mint.gg) embutidos como texto, com rig
> próprio de 35 ossos (ver `docs/personagens.md`); cenário
> mistura procedural PBR com **modelos Poly Haven CC0** embutidos
> como texto (`assets/cenario_cc0.json`); áudio e voz seguem
> sintetizados em código (voz provisória, não é dublagem).
> Detalhes por frente em `docs/` (integracao, capitulo1-integracao,
> ia-e-sistemas, arquitetura, cenario, personagens, animacao,
> otimizacao-medicoes, qa). **FPS, calor e visual final só o
> iPhone 13 do autor confirma** — nada aqui promete AAA, Nanite ou
> ray tracing (não existem neste renderer; ver limites honestos).

## Como testar no Xogot (iPhone)

1. Com o **Xogot Pro**, primeiro teste o **pull direto** no painel Git
   do projeto já clonado (é o caminho normal de atualização: baixar as
   mudanças sem apagar nada — o save/checkpoint fica no aparelho, em
   `user://`, e não é apagado pelo pull). Se o painel abrir vazio
   (aconteceu no aparelho do autor antes do Pro), o método garantido
   é: **apagar o projeto** na tela inicial (pressionar e segurar →
   Apagar — o jogo está salvo no GitHub) e **clonar de novo**:
   ícone de download → **Clonar Repositório...** → colar a URL
   `https://github.com/tn78rw2n5n-lgtm/Cinzas` (usuário
   `tn78rw2n5n-lgtm` + token pessoal gerado pelo próprio autor em
   github.com/settings/tokens, escopo `repo`).
2. Abra o projeto clonado (se perguntar da versão do Godot, **Continuar**).
3. Toque em **Play/Jogar** — abre no menu do farol.
4. O menu mostra **Continuar** (só quando há checkpoint válido —
   retoma de onde parou, sem replay do prólogo), **Novo jogo**
   (entra no prólogo, pulável com o botão "Pular ▸" — cai direto
   acordando nos escombros; se já houver progresso, pede confirmação
   antes de apagar) e **Opções**. **Reiniciar do zero** também fica
   no menu de pausa.

## O que tem nesta rodada

- **Menu limpo**: farol da Farolândia destruído (torre octogonal em faixas
  preto/branco, inclinada e quebrada), feixe de luz girando, neblina,
  folhas voando, **violino melancólico suave** sintetizado em código
  (melodia original) + vento. Botões: **Continuar** (só com
  checkpoint válido), **Novo jogo** e **Opções**.
- **Opções persistidas**: sensibilidade da câmera, volume, dificuldade
  **real** (Fácil/Normal/Difícil — perfil único em
  `scripts/sistemas/dificuldade.gd` aplicado a dano do contaminado,
  percepção/alerta da IA, radiação, cura, sangramento, sintomas e
  munição encontrada; Normal é a base intacta e trocar na pausa vale
  na hora, sem reiniciar) e qualidade gráfica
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
- **Personagens reais** (Mint CC0, malha única com skinning e
  texturas PBR, rig próprio, morphs de identidade pelas fotos):
  Marley 1,90m cavanhaque/cabelo social, Amaric forte barba grisalha
  sem chapéu, Marquise baixinha cabelo castanho ondulado, Josias
  idoso magro, Kaick 1,75m cacheado/óculos/cavanhaque, Dona Marta e
  contaminado com variação. **Polígonos por personagem**: perto/
  médio/distante **~19,5 mil tris**, longe **~4,2–4,6 mil** + proxy
  de sombra. Qualidade percebida acima de contagem, com orçamento por
  qualidade (Baixa 0, Média 1, Alta 2) — o Marley é sempre o primeiro.
  Rodada 22/12 23:45 (casa+corpos): fronteira pele/camisa/cabelo sem
  serrilhado (mistura de zona por vértice), rosto legível com fill,
  cabelo com volume/mechas, gola e colar do Marley, mãos menores,
  mesinha/almofadas fora do enquadramento do sofá — ver
  `docs/personagens.md`.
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
- **Capítulo 1 "O Farol" jogável de ponta a ponta** (20 etapas em
  `scripts/capitulo1.gd`, que manda na sequência; ordem segue a
  geografia construída): acordar e sair dos escombros ferido →
  pertences na casa **sem marcador** (mochila, faca, garrafa/água,
  comida/kit, foto opcional) → **rádio no meio dos escombros** com o
  Amaric fragmentado citando a Barra e corte definitivo → recomposição
  → **placa da Farolândia caída: objetivo CHEGAR AO FAROL** + lanterna
  no peito (que ajuda a ver e denuncia o Marley pra IA) → porta de
  madeira como ponte sobre o vão → voz da vizinha → resgate da **Dona
  Marta** → **escolha moral** (entregar comida+kit+água ou ficar com
  os recursos; custo/flags persistem no save) → área comercial com
  **4 contaminados humanos com IA** (sentado levanta por
  proximidade/lanterna; confronto fecha por neutralização ou fuga;
  Mercado Ultra é cenário, não destino) → limite leste → avenida do
  farol: **viga** (escorrega na 1ª, firma na 2ª), **carro** (empurrar,
  capô, atravessar), **corda/tábuas sobre o Canal 4**, **alambrado
  tombado**, **passagem estreita** (concreto cai atrás e sela a volta
  — bloqueio físico, sem parede invisível) → praça do Farol → tiros e
  abrigo atrás do carro → **encontro com Kaick** ("É MARLEY? SE FOR,
  DIGA LOGO! AQUI É KAIQUE!") → suprimentos com **Kaick acompanhando**
  (segue/espera/explora, diálogo dinâmico sem atropelar fala principal)
  → **saída cooperativa** (Marley move, Kaick sustenta) → despedida
  com violino → tela Capítulo 1 concluído / Capítulo 2 Atalaia.
  Nenhuma fala nova inventada: Cenas 4/8/9 tocam só as falas
  transcritas do roteiro (lacunas marcadas nos dados).
- **IA e sistemas ligados no loop**: contaminado humano (não zumbi)
  com percepção de visão/audição (cone, luz, lanterna, agachado,
  cobertura), memória/busca, hesitação, recuo por dor, grupo com
  alerta atrasado sem telepatia e LOD de tick; saúde/ferimento
  (manca/treme), contaminação/radiação com faixas discretas,
  inventário com munição escassa e recarga com tempo, interação
  contextual por distância/prioridade e ruído por ação/superfície
  (passo, corrida, tiro chamam a IA). Ataque do contaminado fere e
  contamina; morte volta ao checkpoint. **Checkpoint/save** atômico
  com backup e checksum em `user://progresso.json` (etapa, posição,
  inventário, escolha, Kaick, rota) — retoma sem replay do prólogo;
  pausa tem Salvar checkpoint e Reiniciar do zero.
- **Cenário CC0 embarcado**: 19 modelos Poly Haven (licença CC0 1.0,
  domínio público) em `assets/cenario_cc0.json` (texto, ~3,9 MB —
  interior da casa, praça/rua), somados ao corpo MakeHuman CC0 e ao
  procedural PBR. Fontes/licenças registradas no próprio arquivo e em
  `docs/cenario.md`/`assets/README.md`.
- **Menu vivo**: Praça Tenente Domingues Fontes completa (rotatória,
  bancos, luminárias, placa), prédios do Augusto Franco e torres atrás
  do farol, texturas PBR procedurais, feixe do farol girando com
  volumetria varrendo a praça, vento com folhas/papéis/copas, pássaros,
  fumaça distante, nuvens e grilos — menu continua limpo, só título +
  Continuar (com checkpoint válido)/Novo jogo/Opções.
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
  `construtor.gd` (primitivas com colisão + materiais PBR + modelos
  CC0), `prologo.gd` (roteiro/direção do prólogo) e `capitulo1.gd`
  (Capítulo 1 "O Farol": 20 etapas, diálogos como dados, escolha
  moral, Kaick — manda na sequência; ver docs/capitulo1-integracao.md).
- `scripts/ia/` — IA do contaminado (`contaminado_ia.gd` com FSM
  estrita do core, `percepcao.gd`, `grupo_alerta.gd`,
  `contaminado_no.gd`, `simulacao_encontro.gd` da calibração de dano)
  e suíte headless `testes_headless.gd`.
- `scripts/sistemas/` — saúde, radiação, inventário/armas, interação,
  furtividade/ruído, `dificuldade.gd` (perfil Fácil/Normal/Difícil),
  a fachada `estado_jogador.gd` e testes em `scripts/sistemas/testes/`.
- `scripts/core/` — núcleo reutilizável sem dependência do jogo:
  máquina de estados, barramento de eventos tipado, salvamento
  atômico com backup/checksum, pool de objetos e leitura segura
  (`validacao.gd`); testes em `scripts/core/testes/`. Mapa completo e
  suíte consolidada em `docs/arquitetura.md`.
- `assets/` — `corpo_humano.json`: corpo MakeHuman CC0 em texto
  (1,7 MB); `cenario_cc0.json`: 19 modelos Poly Haven CC0 em texto
  (~3,9 MB). Texto porque o snapshot do GitHub só aceita UTF-8 — o
  Xogot clona igual, sem Git LFS.
- `audio/` — gravações reais futuras (dublagem/trilha); hoje é síntese.
- `docs/` — documentação por frente (arquitetura, ia-e-sistemas,
  cenario, personagens, animacao, audio, qa etc.) e
  `docs/ferramentas/` — harness de QA/medição fora do runtime
  (`qa_playthrough`, `medicao`, `qa_kaick`, `qa_preservacao`).

## Testes (bateria headless)

Godot 4.3 headless, a partir da raiz do projeto. Critério: exit 0
**e** zero `SCRIPT ERROR` no log (o renderer dummy cospe
`Parameter "m" is null`, que não é erro de script). Detalhes e
cobertura em `docs/qa.md` e `docs/arquitetura.md`. Atenção: o
harness de playthrough mexe em `user://progresso.json`
(apaga/cria checkpoint) — preserve o save antes se ele importa.

```sh
# suítes unitárias determinísticas
godot --headless --path . -s res://scripts/core/testes/teste_core.gd
godot --headless --path . -s res://scripts/sistemas/testes/teste_sistemas.gd
godot --headless --path . -s res://scripts/ia/testes_headless.gd

# playthrough/QA de cena (menu, áudio, capítulo inteiro nos dois
# ramos da escolha, restore, morte, reinício, Continuar/Novo)
G=~/workspace/.tools/Godot_v4.3-stable_linux.x86_64
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=menu
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=audio
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=ajudar --prologo=inteiro
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=recusar --prologo=pular
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=restore
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=morte
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=reinicio
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn --quit-after 900 -- --cenario=continuar
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn --quit-after 900 -- --cenario=novo

# smoke de cena
godot --headless --path . --quit-after 180
godot --headless --path . res://scenes/gameplay.tscn --quit-after 180
```

## Limites honestos desta rodada

- Personagens são corpo humano real CC0 com roupa/cabelo em camada
  derivada da superfície — não é escultura AAA de estúdio nem textura
  fotográfica de pele; cabelo em close ainda lê um pouco "capacete"
  e o rosto não é AAA. Cenário mistura procedural PBR com modelos
  CC0 de catálogo (não é fotogrametria da Farolândia real).
- Falas completas das Cenas 4, 8 e 9 seguem em lacuna marcada nos
  dados (`completo: false` em `capitulo1.gd`): tocam só as falas
  transcritas do roteiro, nenhuma inventada — completar com o texto
  do autor antes de fechar as cenas.
- Puzzles da avenida são interações físicas sobre os props (viga/
  carro/corda/alambrado/fenda) sem animação nova de escorar/empurrar/
  subir na corda; Kaick acompanha com movimento simples (sem colisão
  própria nem navmesh); animação do contaminado é locomoção+postura
  (telegraph sem animação própria ainda).
- Pickups de máscara/pistola/kit e loot de sobrevivência já estão
  no mundo e persistem no checkpoint; a **espingarda** ainda não tem
  pickup no mundo (sistema/disparo/recarga/ruído existem e são
  testáveis, falta o item na rota). Menu já tem Continuar/Novo
  jogo/Opções.
- **Publicação**: o estado descrito no topo é **local, aguardando
  aprovação do autor para publicar** (último head publicado
  `303e81f2`; cartão de aprovação expirado ~02:15 de 2026-12-17).
  Quem clonar/pull do GitHub recebe o head publicado, não este
  estado, até a aprovação sair.
- **Nomes das ruas/praças** das placas vêm da fonte única `NOMES`
  em `scripts/construtor.gd` e aguardam a troca/confirmação do autor
  (editar só esse dicionário; nenhuma placa tem nome fixo solto).
- **Voz sintética provisória** por personagem (presença, sem fala
  inteligível de estúdio): não é dublagem pt-BR nem imita ator real;
  a estrutura é a que a dublagem real usaria depois.
- Nota do autor registrada p/ próxima rodada de roteiro: falas com
  piada demais (parece reality show) — consertar depois, sem mexer
  nesta rodada.
- O prólogo usa os diálogos exatos do roteiro do autor em ritmo ágil de
  legenda com intervalos entre falas: ~6,6 min sem pular (o roteiro estima 12–15 min em atuação;
  nenhuma fala foi cortada e dá pra pular). Sem dublagem: legendas com
  som sintetizado (TV, celular, explosão, zumbido, rádio picotado).
- Diálogos são legendas (sem dublagem ainda); violino é síntese, não
  gravação de estúdio.
- Validado com Godot 4.3 headless/Xvfb nas rodadas anteriores:
  física+escalada 36/36, personagens 7×3 LODs, tecido, visual,
  otimização medida e QA de regressão (histórico abaixo). Na
  Operação Marley: suíte consolidada no repo — core **87/87**,
  IA+sistemas+capítulo **57/57**, parse 18/18 dos scripts de
  arquitetura/IA/sistemas/core e smoke menu+gameplay sem erro de
  script (comandos em `docs/arquitetura.md`); playthroughs completos
  do capítulo e da integração relatados em
  `docs/capitulo1-integracao.md`/`docs/integracao.md`. **FPS, calor,
  enquadramento na mão, som e sensação dos controles só o iPhone 13
  confirma** — inclusive se o pull direto do Xogot Pro funciona.

## Próximos passos

1. Teste no iPhone 13 (Xogot Pro): FPS/calor/controles e se o pull
   direto funciona; ajustes a partir dos prints do autor.
2. Colar as falas completas das Cenas 4, 8 e 9 (lacunas marcadas) e
   consertar as falas com piada demais, a pedido do autor.
3. Pickup da espingarda na rota; animações próprias de
   puzzle/telegraph do contaminado; Kaick com colisão/navmesh;
   nomes definitivos das ruas no `NOMES` (aguardando o autor).
4. Capítulo 2 — Atalaia (desbloqueado ao concluir o Capítulo 1).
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

## Operação Marley — fechamento (2026-12-17, entrega 10:50)

Rodada de 10h (00:50→10:50) com reengenharia total do código,
publicada em lote único sobre o head `303e81f2`. Detalhe por frente
em `docs/` (arquitetura, cenario, personagens, animacao, ia,
audio, interior, menu-hud, controle, prologo-encenacao, integracao,
otimizacao-medicoes, qa).

- **Capítulo 1 jogável até o Farol**: placa/objetivo, lanterna de
  peito, resgate + escolha moral com custo real no inventário/save,
  4 contaminados humanos com IA (percepção visão/audição, grupo com
  atraso, busca, recuo por dor), puzzles físicos na avenida/canal
  (viga, carro/janela, corda, alambrado, passagem sem volta),
  tiros/abrigo, encontro com Kaick ("É MARLEY?"), suprimentos com
  Kaick acompanhando, saída cooperativa, tela de capítulo concluído.
- **Cenário/modelos profissionais**: farol treliçado preto/branco
  com base cilíndrica elevada, praça com anéis coloridos/caminhos
  azuis/pergolado, menu com mais volume e vegetação, casas
  sergipanas, rua PBR, postes/fiação, vegetação por espécie e
  modelos Poly Haven CC0 embutidos como texto
  (`assets/cenario_cc0.json` + `assets/cenario_cc0_parte2.json`,
  catálogo dividido pelo limite de tamanho do snapshot GitHub,
  sem binário/LFS); nomes de rua
  parametrizáveis (`NOMES`), aguardando os nomes do autor.
- **Personagens/NPCs**: Marley e todos os NPCs no mesmo padrão
  (identidades pelas referências do autor), animação contextual,
  facial/fala, porte de arma, vida de NPC/vizinhos/sobreviventes.
- **Reengenharia**: núcleo `scripts/core/` (FSM, eventos, save
  atômico com backup, pool, validação), sistemas
  (saúde/radiação/inventário/interação/furtividade/dificuldade),
  IA em `scripts/ia/`, HUD/menu por sinais, áudio espacial/vozes
  sintéticas provisórias, otimização com orçamentos/LOD/setores.
- **QA de fechamento (headless Godot 4.3, esta VM, zero
  SCRIPT ERROR)**: playthrough ajudar+prólogo inteiro 62/62,
  recusar 60/60, restore 84/84, menu 17/17, áudio 3/3, morte 3/3,
  reinício 2/2, qa_kaick 80/80, núcleo 125/125, IA+sistemas
  109/109, sistemas 56/56. Parse `--check-only` falha só nos 4
  arquivos que usam o autoload `Config` (limitação do modo, as
  cenas rodam sem erro).
- **Limites honestos**: FPS/calor/visual final/som só o iPhone 13
  confirma; cabelo ainda camada sólida no close extremo; voz é
  sintética provisória, não dublagem; draws sobem com o volume de
  cenário pedido (medições em docs/otimizacao-medicoes.md).

## Mais 52 atualizações reais (2026-12-23)

Segunda rodada pedida pelo autor ("quero mais 50 melhorias"),
sem repetir as 77 anteriores e sem tocar no roteiro. Lista
numerada completa em `docs/atualizacoes-50b.md`: rostos/corpos
(assimetria, orelha, nariz, dentes, expressão, sacada, piscar
corrigido, unhas, mãos vivas, costeleta), animações (virar com
passos, degrau, respiração, mastigação, beber em goles, celular,
abraço com compressão, cadeira, porta com peso, nega/afirma,
encolher ombros, esfregar antebraço, apoiar na parede), casa
(desgaste, vidros/poeira, sombra de contato, geladeira/fogão/pia,
guarda-roupa, escrivaninha, espelho, corrente, infiltração,
rede no quintal) e áudio/câmera/HUD/performance (chuva na telha,
rangido de móvel, colher no prato, enquadramento cinematográfico,
teto baixo, reduzir tremor, vibração por evento, economia de
tela na pausa, legenda adaptativa, metadados de checkpoint,
LOD da casa, pool de poeira). QAs novos `qa_50b_*` verdes;
FPS/calor/visual final só o iPhone 13 confirma.

## Correção dos prints 00:53 (2026-12-23)

Peças de rosto recuadas e acompanhando o morph de largura/volume
(não flutuam mais no perfil), pivô do olho aprofundado (sacada
legível), cabelo escuro com mechas sutis (fim da franja loira em
bloco e da faixa branca do Josias), poeira da sala fina e quase
invisível (caixa do bairro + rajada da casa), anéis pretos dos
pulsos removidos, mão feminina menor, mecha lateral da Marquise
atrás do ombro (sem pingente marrom solto), barba sem mancha na
bochecha, gola mais larga/baixa. QA: qa_sofa capturas +
qa_50b_rostos 19/19. Roteiro intacto.

## Onda 1 das 500: 200 melhorias + casa explorável (2026-12-23)

Voz por personagem/emoção (docs/vozes.md, limite honesto:
síntese não é dublagem humana), animações/rostos, casa maior à
noite (3 quartos, garagem, 2º andar, sacada, rua viva, papagaio,
violão, quadros) e sistemas/câmera/HUD/performance. Abertura:
Marquise chama, Marley levanta do sofá e o jogador explora a
casa; pós-janta livre até o café na janela do 2º andar.
Micro-cutscene de inspeção pulável. Listas numeradas em
docs/atualizacoes-200-*.md. Roteiro intacto.

## Onda 2 das 500: mais 300 melhorias (2026-12-23)

Itens 201-500: voz/fonética/prosódia/trilha noite-café/rua viva
(201-275), animação/rostos (276-350), casa/cenário/luz azul de
janela (351-425), sistemas/câmera/HUD/performance (426-500).
Listas em docs/atualizacoes-500-*.md, QAs qa_500_* verdes,
playthrough 60/60. Roteiro intacto. Limite honesto: voz é
síntese com identidade/emoção, não dublagem humana; FPS/visual
final só o iPhone 13 confirma.
