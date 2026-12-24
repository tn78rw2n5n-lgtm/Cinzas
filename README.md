# Cinzas · Uma noite qualquer

Esta é a versão independente do prólogo jogável em Godot 4.3. O projeto inclui a sala e a copa, o elenco, o jantar, a conversa no sofá e a exploração da casa.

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

## Como jogar no computador

[Baixar o projeto em ZIP](https://github.com/tn78rw2n5n-lgtm/Cinzas/archive/refs/heads/codex/godot.zip)

1. No gerenciador do Godot 4.3, clique em **Importar** e selecione o ZIP.
2. Escolha uma pasta vazia e aguarde a importação. Se já extraiu o ZIP, selecione `project.godot`.
3. Pressione **F5** para iniciar o jogo.

Use **WASD** para andar, **Shift** para correr e o mouse para olhar. **E** interage, **Esc** pausa e **Tab** pula a cena. **F6** mostra o sofá, **F7** abre o jantar e **F8** reinicia o prólogo.

A cena principal é [scenes/casa.tscn](scenes/casa.tscn). A conversa com Kaick e Marquise usa o texto de [docs/prologo-roteiro-usuario.md](docs/prologo-roteiro-usuario.md). Ao exportar o jogo, inclua esse arquivo no filtro de recursos adicionais.

Os [créditos e as fontes dos recursos](https://github.com/tn78rw2n5n-lgtm/Cinzas/blob/main/producao/Prologo/LEIA-ME.md#fontes-e-autoria) e os [arquivos de produção](https://github.com/tn78rw2n5n-lgtm/Cinzas/tree/main/producao) ficam na branch principal. Este pacote é um recorte da versão do jogo disponível na data do commit.
