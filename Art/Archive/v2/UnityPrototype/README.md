# Cinzas — protótipo Unity 6.7

Recorte jogável da exploração antes do jantar e da cutscene da família.
Editor usado: **6000.7.1f1**. Executável Linux em `Builds/Linux/Cinzas.x86_64`.
Na pasta acima deste projeto, execute `./jogar-unity.sh`.

## Controles

- WASD ou setas: andar; Shift: correr.
- Segurar botão direito e mover mouse: câmera.
- E perto da cadeira vazia (lado da sala): iniciar jantar.
- Tab: pular jantar. Ao terminar ou pular, Marley volta ao controle.
- R: voltar ao início da casa; Esc: pausa e botão de sair.
- F10: salvar imagem da câmera em `Application.persistentDataPath/capture.png`.

## Escopo e fidelidade

A sequência `Assets/Resources/Dinner.json` foi extraída dos 47 passos de jantar do `scripts/prologo.gd` vigente no repositório https://github.com/tn78rw2n5n-lgtm/Cinzas. Mantém os textos e a ordem desse trecho, com durações explícitas ou derivadas da regra de leitura do Godot e intervalos simplificados. Os planos foram refeitos para o cenário deste protótipo. Não é uma reprodução visual da gameplay filmada: nenhuma gravação foi fornecida.

Os quatro familiares agora usam variantes individuais criadas no Blender, com alturas, corpos, rostos, cores, cabelo e barba conforme as descrições do Godot. Cada um tem seu próprio esqueleto, com articulações nas mãos. A casa tem 30 modelos e conjuntos de móveis/utensílios, distribuídos em 41 instâncias; as malhas têm bordas arredondadas exportadas do Blender. Fontes `.blend`, exportações `.fbx`, catálogos e prévia estão em `../Art/`. Prefabs reutilizáveis estão em `Assets/Resources/FurniturePrefabs/`.

Ainda são modelos de protótipo. Cenário e animações não reproduzem todo o acabamento do Godot. Não há áudio, sincronização labial, save, capítulo de sobrevivência ou validação de desempenho no iPhone neste recorte.

O jogo completo foi informado pelo usuário como tendo **7 capítulos**. Este protótipo cobre somente o recorte do prólogo, sem inventar conteúdo dos capítulos seguintes.

## Abrir e compilar

No Unity Hub, adicione esta pasta e abra `Assets/Scenes/Prototype.unity`. Pressione Play. A cena cria o cenário em execução. Em `Cinzas > Gerar executável Linux`, gere o player.

Compilação por terminal:

```bash
Unity -batchmode -nographics -quit -projectPath /caminho/UnityPrototype \
  -executeMethod Cinzas.Prototype.Editor.PrototypeBuild.BuildLinux \
  -logFile /tmp/cinzas-build.log
```

O projeto usa Built-in Render Pipeline e entrada clássica, sem pacotes externos de assets. O método de preparação inclui os shaders usados dinamicamente e configura a entrada clássica.

## Verificação

Os dados da malha foram verificados quanto a contagem de vértices/índices, validade de índices e hierarquia dos ossos. O projeto foi compilado na Unity 6000.7.1f1. O teste automático executou os 47 passos e terminou com `SMOKE_RESULT: PASS` e código 0. Foi conferida a janela renderizada, e entradas de teclado WASD/E iniciaram o jantar na versão Linux. Para verificar automaticamente os 47 passos e o retorno do controle, execute o player com `--smoke-test` (jantar acelerado, encerra com código 0 em sucesso). Esse teste não comprova qualidade de animação, movimento por teclado ou desempenho no celular.

Compare jogabilidade no mesmo computador. Esta casa pequena não tem a carga gráfica do jogo Godot inteiro: diferenças de FPS aqui não demonstram superioridade de um motor.

## Modelos da família

A segunda versão foi construída do zero em Blender por scripts da pasta `../tools`. Veja `../Art/README.md` para reabrir, editar e gerar os modelos. Os quatro JSON de `Assets/Resources/Characters` usam coordenadas de ponto flutuante em metros. O alfa da cor de vértice identifica as mechas que usam `Fios.png`. A primeira versão está arquivada fora da Unity em `../Art/Archive/v1`.

Use `./jogar-unity.sh --smoke-test --capture-dinner` a partir da pasta superior para registrar também os planos 0, 4 e 5 em `Application.persistentDataPath`. O teste fecha o jogo ao terminar.
