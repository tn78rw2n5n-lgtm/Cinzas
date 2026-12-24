# Cinzas · produção do prólogo

O [projeto do Godot](Cinzas-Godot/project.godot) reúne a abertura na TV, a exploração da casa em Aracaju, o jantar e as mensagens no sofá. O elenco usa os modelos de Marley, Amaric, Marquise e Josias preparados para essa versão. A [prévia de 19 segundos](Prologo/Previa/Godot/Marley-movimento.mp4) mostra as passadas e as poses do Marley.

## Como abrir

1. No gerenciador de projetos do Godot 4.3, importe `Cinzas-Godot/project.godot`.
2. Aguarde a importação do áudio e aperte **F5**.
3. Use **WASD** para andar, **Shift** para correr, **E** para interagir e **Esc** para pausar. **F6** abre o sofá, **F7** o jantar e **F8** reinicia o prólogo.

O arquivo `.gdignore` nesta pasta evita que a campanha da raiz importe os recursos de produção. Os programas de edição, caches, builds locais e saves ficam fora do Git. No Linux, execute `./jogar.sh` com o Godot 4.3 no PATH ou indique o caminho do executável em `GODOT_BIN`. Consulte os [atalhos e testes](Cinzas-Godot/README.md).

## Onde editar

| Conteúdo | Local |
| --- | --- |
| Jogo e testes de movimento | [Cinzas-Godot](Cinzas-Godot/) |
| Roteiros e testes do percurso | [Documentação do jogo](Cinzas-Godot/docs/) |
| Casa, elenco e montagem | [Prólogo](Prologo/LEIA-ME.md) |
| Personagens do prólogo | [Marley](Art/Marley-Gola/) · [Amaric](Art/Amaric/) · [Marquise](Art/Marquise/) · [Josias](Art/Josias/) |
| Cenário e miniatura do farol | [Casa](Art/Casa/) |
| Ferramentas de criação | [Scripts do Blender](Prologo/Fonte/) · [Ferramentas de produção](tools/) |
| Arquivos de entrega | [Entrega](Entrega/) |

Para os créditos e as origens dos modelos, das texturas e dos sons, consulte [Fontes e autoria](Prologo/LEIA-ME.md#fontes-e-autoria). O elenco deriva do pacote gratuito NPC Casual Set 00 da Unity Asset Store. A licença desse pacote é distinta da licença CC0 dos materiais da Poly Haven.

## Versões anteriores

A pasta [UnityPrototype](UnityPrototype/) contém o protótipo Unity. A [cópia anterior do Godot](jogo-godot/Cinzas-main/) preserva o ponto de partida do trabalho local. Para acessar a campanha atualizada, use o projeto na raiz do repositório compartilhado.

Os primeiros estudos do personagem estão em [Marley-PS2](Marley-PS2/) e [Marley-PS2-r2](Marley-PS2-r2/). As variações antigas de personagens e objetos estão em [Art/Archive](Art/Archive/).
