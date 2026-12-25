# Cinzas · Uma noite qualquer

A versão jogável em Godot 4.3 começa com o plantão, passa pela sala, pelo jantar na copa e pela conversa de Marley com Kaick e Marquise. Depois da conversa, o controle volta à exploração da casa. Este recorte adapta as cenas 1 a 3 do [roteiro](docs/prologo-roteiro-usuario.md). Ainda faltam as cenas 4 e 5 e os capítulos seguintes.

## Jogar

Execute os comandos a partir da pasta que contém `Cinzas-Godot`.

| Comando | Início |
| --- | --- |
| `./jogar.sh` | Plantão de TV |
| `./ver-casa.sh` | Controle de Marley na sala |
| `./ver-sofa.sh` | Mensagens no sofá depois do jantar |
| `./jogar.sh -- --jantar` | Família à mesa |
| `./jogar.sh --editor` | Editor do projeto novo |

Use **WASD** para andar, **Shift** para correr, o mouse para olhar e a roda para mudar a distância da câmera. **E** interage com a mesa, o sofá ou a miniatura do farol. **Esc** pausa e libera o mouse. **Tab** pula a cena. Durante o jogo, **F6** abre o sofá, **F7** o jantar e **F8** o início.

O projeto usa o diretório local `.godot-local/novo`. Os roteiros em `docs` preservam a base narrativa; a biblioteca Mixamo em `assets/casa` alimenta a camada de ações do personagem. O protótipo anterior continua acessível por `./jogar-anterior.sh` com os dados dele.

## Cena e personagens

A [casa](scenes/casa.tscn) usa o mesmo interior na exploração e nas cenas dirigidas. Nesta revisão, a sala foi afastada 1,76 m da copa e conectada por uma passagem de 1,30 m, com vãos alinhados, colisões próprias e extensão do piso e do teto. A decoração redundante do móvel da TV foi reduzida sem remover o farol, a televisão, o sofá ou a iluminação de cena. O inventário das 50 melhorias e seus estados está em [50 melhorias da casa](docs/50-melhorias-casa.md). A porta do corredor pode ser aberta ou fechada pela interação de proximidade; passos, acústica por cômodo, poeira na luz e LOD foram adicionados. Para medir o perfil em um dispositivo, execute `res://docs/perfilar_casa.gd`; as amostras são gravadas em `user://perfil_casa.csv`. O plantão inicial é um vídeo de 16 segundos. O restante roda em 3D, com legendas e som ambiente. O jantar usa a animação da nova cena de Blender. Veja as [fontes do elenco, cenário e áudio](../Prologo/LEIA-ME.md#fontes-e-autoria).

- [rig.gd](scripts/casa/rig.gd) mede o esqueleto de cada modelo e resolve cotovelos, joelhos e mãos.
- [passada.gd](scripts/casa/passada.gd) define os ciclos. [gravar.gd](scripts/casa/gravar.gd) grava a biblioteca de animação do Marley.
- [marley.gd](scripts/casa/marley.gd) combina repouso, caminhada e corrida pela velocidade real no chão e ajusta o apoio do tênis após a interpolação.
- [sala.gd](scripts/casa/sala.gd) controla as duas poses no sofá, o celular e a entrada da Marquise. A cena lê as linhas da seção 3 do roteiro. Inclua `docs/prologo-roteiro-usuario.md` no filtro de arquivos adicionais ao exportar um pacote do Godot.

## Conferência

[Vídeo de 19 segundos](../Prologo/Previa/Godot/Marley-movimento.mp4) · [Sala](../Prologo/Previa/Godot/g-casa.jpg) · [Sofá](../Prologo/Previa/Godot/g-celular.jpg)

```bash
./jogar.sh --windowed -s res://docs/testar_contato.gd
./jogar.sh --windowed --fixed-fps 60 --resolution 1280x720 -s res://docs/testar_casa.gd
```

O primeiro teste aplica os pesos dos ossos aos vértices. Mede os tênis em sete velocidades, com 65 amostras por velocidade, e testa seis poses com o celular. O segundo percorre a casa, confere os estados de câmera e controle, valida o deslocamento da sala, a passagem, a redução de decoração e grava imagens em `Prologo/Previa/Godot`. Os testes cobrem esses casos específicos. O roteiro de teste avança o relógio nos diálogos.

## Verificação contínua

O workflow `.github/workflows/cinzas-godot-qa.yml` instala Godot 4.3 em runner Linux, importa os recursos em modo headless e executa o teste de reprodução dos clipes. O workflow importa os recursos, valida a biblioteca Mixamo e percorre a casa em modo headless para conferir layout, colisões, porta, folgas, acústica, partículas e câmera. O perfilador de desempenho deve ser executado no dispositivo-alvo para obter números representativos. O resultado fica na aba **Actions** do GitHub para cada push ou pull request que altere o projeto.

## Biblioteca Mixamo

A biblioteca de execução fica em `assets/casa/animacoes_mixamo.json`. O carregador valida duração, quadros, vetores e ordem temporal antes de disponibilizar um clipe; entradas incompletas são ignoradas sem impedir o restante da biblioteca. A interação **Examinar o farol** chama `pegar_objeto_mixamo`, bloqueando o deslocamento enquanto a ação está ativa.

Para revisar visualmente todos os clipes sem entrar na campanha, abra `scenes/preview_mixamo.tscn` no editor ou execute:

```bash
godot --path producao/Cinzas-Godot res://scenes/preview_mixamo.tscn
```

A cena mostra Marley sob iluminação simples e avança automaticamente pela biblioteca; toque na tela ou use as setas para navegar manualmente. O inventário e a cobertura de ossos estão em `docs/inventario-mixamo.md`.

Para conferir a integração no Godot 4.3:

```bash
./jogar.sh --headless -s res://docs/testar_mixamo.gd
```

O teste verifica a leitura da biblioteca, o mapeamento do esqueleto, a inicialização dos clipes válidos e o crossfade de saída. Ele não substitui a inspeção visual das poses no dispositivo.

## Reconstruir os recursos 3D

Os arquivos de execução já estão em `assets/casa`. Se alterar o cenário ou os modelos no Blender, use os comandos abaixo. Para alterações apenas nos ciclos, basta o último comando.

```bash
.tools/blender-4.5.7-linux-x64/blender -b -t 6 Prologo/Uma-noite-qualquer.blend --python-exit-code 1 -P Prologo/Fonte/casa.py
./jogar.sh --headless -s res://scripts/casa/preparar.gd
./jogar.sh --headless -s res://scripts/casa/gravar.gd
```

