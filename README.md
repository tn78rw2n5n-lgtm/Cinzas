# Cinzas de Aracaju — Godot/Xogot

Jogo 3D de sobrevivência/drama em terceira pessoa, ambientado em Aracaju
destruída. Protagonista: **Marley** (18 anos, 1,90m, olhos verdes,
cavanhaque, cabelo ondulado médio no corte social). Capítulo 1: até
encontrar **Kaick**.

> **Estado atual: rodada de MUNDO do Capítulo 1.**
> A Farolândia construída sobre a planta do bairro (avenidas, conjuntos,
> praças e os canais 3, 4 e 5), com a sequência obrigatória do início
> jogável até a porta do Mercado Ultra e o menu do farol com violino.
> Cenário, personagens e áudio são construídos **em código** nesta rodada
> (sem assets binários no repositório): o Marley é um personagem articulado
> procedural — placeholder honesto até o modelo 3D real entrar.

## Como testar no Xogot (iPhone)

1. Se o painel Git do Xogot abrir vazio (aconteceu no aparelho do autor),
   o método garantido é: **apagar o projeto** na tela inicial (pressionar e
   segurar → Apagar — o jogo está salvo no GitHub) e **clonar de novo**:
   ícone de download → **Clonar Repositório...** → colar a URL
   `https://github.com/tn78rw2n5n-lgtm/Cinzas` (usuário
   `tn78rw2n5n-lgtm` + token pessoal gerado pelo próprio autor em
   github.com/settings/tokens, escopo `repo`).
2. Abra o projeto clonado (se perguntar da versão do Godot, **Continuar**).
3. Toque em **Play/Jogar** — abre no menu do farol.
4. **Iniciar campanha** entra direto no rádio com o Amaric (dá pra pular
   com o botão "Pular ▸").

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
- **Marley articulado** (1,90m): andar/correr com balanço de braços e
  pernas, idle vivo (respira, olha em volta, coça o cabelo e limpa o ombro
  sem atravessar o corpo), manca ferido no começo. Câmera próxima do
  quadril pra cima, atrás das costas, sem zoom, com colisão.
- **Sequência obrigatória do início**, na ordem: rádio com Amaric no caos
  (corte definitivo — sem contato recorrente depois) → sair dos escombros
  ferido → pertences na casa **sem marcador** (mochila, faca, garrafa;
  foto da família opcional) → porta de madeira carregada e apoiada como
  ponte sobre o vão da rua → voz entre os escombros → resgate da
  **Dona Marta** com diálogo → Mercado Ultra como destino nascendo da
  conversa → primeiro contato com contaminado em suspense (som e vulto).
- **Áudio sintetizado**: violino do menu, vento, chiado do rádio, passos,
  som do contaminado. Nenhum arquivo de áudio binário.

## Controles

- **Analógico esquerdo** (toque e arraste na metade esquerda): andar.
  Segurar a direção por **1,5s** ativa corrida (sem sistema de fôlego).
- **Arraste na metade direita**: câmera (sem zoom manual).
- **Botão "Interagir"** aparece perto do que dá pra usar.
- Teclado/mouse (teste): WASD/setas anda, arrastar com botão direito gira
  a câmera, Shift corre.

## Estrutura

- `scenes/` — `main.tscn` (menu), `gameplay.tscn` (Capítulo 1); as cenas
  são mínimas e o mundo é montado pelos scripts.
- `scripts/` — `main_menu.gd`, `gameplay.gd` (sequência/diálogos),
  `mundo.gd` (quarteirão), `personagem.gd` (corpo articulado + animação
  procedural), `player.gd`, `camera_rig.gd`, `hud.gd`,
  `configuracoes.gd` (opções + qualidade adaptativa),
  `audio_sintetico.gd` (violino/vento/efeitos), `construtor.gd`
  (primitivas com colisão).
- `assets/` — modelos/texturas reais entram aqui depois (binários vão pelo
  Git LFS do Xogot, não pelo snapshot de texto).
- `audio/` — gravações reais futuras (dublagem/trilha); hoje é síntese.

## Limites honestos desta rodada

- Personagens e cenário são **procedurais por código** (primitivas com
  materiais simples), não modelos/texturas AAA. O salto visual vem com
  assets reais (ex.: corpo MakeHuman CC0 já usado na versão web) importados
  pelo Xogot/Git LFS.
- A cutscene de abertura completa (guerra → casa normal → bomba, 5+ min)
  ainda não entrou: esta rodada começa no rádio/escombros.
- Diálogos são legendas (sem dublagem ainda); violino é síntese, não
  gravação de estúdio.
- Validado com Godot 4.3 headless: harness que joga a sequência inteira
  (25/25), testes de canais (caçamba atravessa andando, Canal 5 bloqueia
  sem caçamba, ponte quebrada do Canal 3 bloqueia, rampa de saída do
  Canal 4) e capturas renderizadas via Xvfb/OpenGL. **FPS, calor,
  enquadramento na mão e sensação dos controles só o iPhone 13 confirma.**

## Próximos passos

1. Modelo 3D real dos personagens (MakeHuman CC0 via LFS) + animações.
2. Cutscene de abertura completa e interior do Mercado Ultra.
3. Caminho até o Kaick (puzzles: beco, canal, portão, quadra).
4. Texturas/materiais reais, vegetação e iluminação refinada.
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
