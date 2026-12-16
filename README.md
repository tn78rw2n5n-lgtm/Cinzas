# Cinzas de Aracaju — Godot/Xogot

Jogo 3D de sobrevivência/drama em terceira pessoa, ambientado em Aracaju
destruída. Protagonista: **Marley** (18 anos, 1,90m, olhos verdes,
cavanhaque, cabelo ondulado médio no corte social). Capítulo 1: até
encontrar **Kaick**.

> **Estado atual: primeira rodada real do Capítulo 1 (fundação jogável).**
> Menu do farol destruído com violino melancólico, quarteirão da Farolândia
> e a sequência obrigatória do início jogável até a porta do Mercado Ultra.
> Cenário, personagens e áudio são construídos **em código** nesta rodada
> (sem assets binários no repositório): o Marley é um personagem articulado
> procedural — placeholder honesto até o modelo 3D real entrar.

## Como testar no Xogot (iPhone)

1. Abra o **Xogot** e o projeto **Cinzas de Aracaju**.
2. Faça **pull** do repositório (ícone de Git/ramificação → Pull) pra pegar
   esta versão.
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
- **Quarteirão da Farolândia**: casa do Marley no meio do quarteirão
  (interior explorável: sofá, TV quebrada, cozinha, quarto), vizinhas,
  rua com escombros, carros queimados, árvores caídas, placas da
  **Av. Josino José de Almeida** e da **Av. Murilo Dantas**, fachada do
  **Mercado Ultra**. Limites só físicos (prédio desabado, carros
  empilhados, muros) — **zero parede invisível**.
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
- Validado com Godot 4.3 headless + harness que joga a sequência inteira
  (12/12) e capturas renderizadas. **FPS, calor, enquadramento na mão e
  sensação dos controles só o iPhone 13 confirma.**

## Próximos passos

1. Modelo 3D real dos personagens (MakeHuman CC0 via LFS) + animações.
2. Cutscene de abertura completa e interior do Mercado Ultra.
3. Caminho até o Kaick (puzzles: beco, canal, portão, quadra).
4. Texturas/materiais reais, vegetação e iluminação refinada.
5. Dublagem pt-BR (síntese por personagem ou gravação do próprio autor).
