# Cinzas de Aracaju — Godot/Xogot

Fundação do jogo 3D de sobrevivência/drama em terceira pessoa, ambientado em
Aracaju destruída. Protagonista: **Marley** (1,90m, olhos verdes, cavanhaque,
cabelo ondulado médio no corte social). Capítulo 1: até encontrar **Kaick**.

> **Estado atual: esqueleto funcional.** Menu do farol, cena de gameplay com
> chão, Marley placeholder (cápsula marcada — modelo real entra depois),
> câmera próxima do quadril pra cima, controles touch + teclado/mouse,
> movimento com colisão e HUD mínima. Não é o jogo completo.

## Como abrir no Xogot (iPhone)

1. Abra o **Xogot** no iPhone.
2. Na tela inicial, use a opção de **Git / clonar repositório**.
3. Conecte sua conta do GitHub se o Xogot pedir.
4. Clone o repositório privado **`tn78rw2n5n-lgtm/Cinzas`** (branch `main`).
5. Abra o projeto clonado e toque em **Play** — abre no menu do farol.
6. Para atualizar depois de novas entregas: no Xogot, faça **pull** do
   repositório antes de rodar.

## Controles

- **Analógico esquerdo** (toque e arraste na metade esquerda): andar.
  Segurar a direção por **1,5s** ativa corrida (sem sistema de fôlego).
- **Arraste na metade direita**: câmera (sem zoom manual).
- Teclado/mouse (teste): WASD anda, arrastar com botão direito gira a câmera,
  Shift corre.

## Estrutura

- `scenes/` — `main.tscn` (menu do farol), `gameplay.tscn` (mundo inicial)
- `scripts/` — `main_menu.gd`, `player.gd`, `camera_rig.gd`, `hud.gd`
- `assets/` — modelos/texturas (placeholder por enquanto)
- `audio/` — trilha e efeitos (violino melancólico do menu entra aqui)

## Direção do jogo (resumo)

Câmera próxima (quadril pra cima), mapa linear denso sem parede invisível,
sequência obrigatória do início (rádio com Amaric só no começo → sair dos
escombros → pertences sem marcador → porta-ponte → voz → resgate da vizinha
→ Mercado Ultra → contaminados em suspense), qualidade gráfica
Baixa/Média/Alta/Automática pensando no iPhone 13.

## Próximos passos

1. Modelo 3D real do Marley e dos personagens (substituir placeholder).
2. Farolândia: quarteirão inicial, casa destruída, escombros.
3. Cutscene de abertura + rádio com Amaric.
4. Trilha do menu (violino melancólico) e áudio espacial.
5. Puzzles ambientais e IA dos contaminados.
