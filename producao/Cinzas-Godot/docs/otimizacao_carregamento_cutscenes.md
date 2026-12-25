# Otimização de carregamento e cutscenes — Cinzas

Alvo mantido: Godot 4.3, renderer Mobile, iPhone 13, orientação horizontal e viewport 1280×720. A meta é reduzir trabalho repetido e picos de CPU sem remover cômodos, personagens, animações, iluminação ou composição cinematográfica.

## Carregamento

- A cena principal agora contém apenas o controlador, o ambiente, Marley, câmera, áudio e interface. As cenas pesadas `interior.scn` e `elenco.scn` deixaram de ser instanciadas automaticamente junto com a cena raiz. O vídeo do plantão, as trilhas de áudio e a biblioteca de locomoção também são solicitados em background junto com os dois PackedScenes.
- O controlador apresenta o véu `Carregando…` antes de solicitar `interior.scn` e `elenco.scn` por `ResourceLoader.load_threaded_request`. Os recursos são anexados em etapas e o jogo só libera o menu de abertura quando casa, personagem, elenco e mídia terminam a preparação.
- A preparação procedural do ambiente, a validação/instanciação do Marley e os rigs da cutscene são escalonados por frames.
- O carregador valida os recursos, metadados de câmera/diálogo e rigs. Falhas exibem uma mensagem em vez de deixar a tela de carregamento presa indefinidamente.
- A entrada do jogador fica bloqueada enquanto o véu está ativo.
- A limpeza de decoração só examina as duas malhas que realmente podem conter os adornos removidos. A malha substituta só é reconstruída quando alguma superfície precisa sair.
- A validação de pesos de skin no runtime examina até 256 vértices distribuídos por superfície. A validação headless continua exaustiva, percorrendo todos os vértices e influências.
- O `Rig` resolve os índices dos ossos uma única vez na inicialização e reutiliza o mapa no solver IK, nas consultas de pose e nas animações. Isso elimina chamadas repetidas a `Skeleton3D.find_bone()` no caminho quente de cada frame.
- A amostragem temporal dos clipes Mixamo usa busca binária para localizar os dois quadros vizinhos, em vez de percorrer os quadros desde o início em cada atualização.
- Os quadros dos clipes Mixamo são compilados uma vez para quaternions e vetores de raiz. O loop de animação deixa de converter Euler para Quaternion a cada frame; a validação e compilação são distribuídas em lotes de dois clipes por frame. Após a compilação, o catálogo mantém apenas duração e flags, liberando as amostras Euler originais em vez de conservar duas representações completas em memória. O perfilador registra o tempo total dessa preparação.
- Durante essa compilação, cada entrada bruta do JSON é removida assim que o clipe correspondente é validado e convertido. Isso evita manter a biblioteca original inteira retida enquanto a preparação cede frames entre lotes; o teste verifica que todas as fontes foram liberadas.
- A validação estrutural e a conversão Euler→Quaternion agora acontecem na mesma passagem pelos quadros. Antes, cada clipe válido era percorrido uma vez para validar e novamente para compilar; a preparação evita esse segundo percurso completo.
- O arquivo JSON é fechado logo após a leitura e o buffer de texto é liberado imediatamente depois do parse, antes da conversão dos clipes. Isso reduz a sobreposição entre o texto de origem e as estruturas compiladas durante o startup.
- Os streams procedurais dos passos são gerados uma vez e reutilizados entre instâncias.
- O cálculo de passada do Marley reutiliza as inversas das bases de repouso dos dois pés, pré-calculadas na inicialização, e uma lista estática de ossos. Evita duas inversões de matriz e a criação repetida do array de nomes em cada tick físico.

Observação: a leitura/parse dos PackedScenes ocorre em background; a chamada final de `instantiate()` e a inserção na árvore continuam na thread principal. O perfilador separa o tempo de carregamento do recurso, instanciação da cena raiz e preparação escalonada para revelar o custo que ainda restar.

## Cutscenes

- Os takes de câmera e as poses importadas são amostrados a 12 Hz. O `AnimationPlayer.seek()` só é executado quando a amostra muda, não repetidamente nos frames intermediários.
- Na cutscene do sofá, a câmera já é conduzida por `sala.intro()`; o diretor não aplica antes outra transformação que seria imediatamente sobrescrita.
- O foco cinematográfico só recebe a alteração quando cruza o ponto previsto.
- O diretor avança pelo roteiro com um cursor temporal, em vez de percorrer todas as falas em todos os frames.
- A encenação do celular usa cursores para a fala ativa e as mensagens. As mensagens só são reconstruídas quando a contagem muda.
- A interface redesenha por mudança real de diálogo/estado; animações de véu e detalhe são limitadas a 30 atualizações por segundo, sem perder a atualização do texto quando uma fala muda.
- A sala só atualiza a visibilidade dos grupos quando o jogador cruza o limite entre cômodos; a reverberação é suavizada em passos de 80 ms, em vez de escrever parâmetros de áudio a cada frame.
- O processamento de acústica e visibilidade da casa é suspenso enquanto Marley está inativo, como no plantão, nas cutscenes e na conversa do celular. A porta e seus tweens continuam funcionando; só o trabalho espacial que não afeta essas fases deixa de rodar.

## Medição

Execute dentro de `producao/Cinzas-Godot`:

```sh
godot --headless --path . --script res://docs/testar_casa.gd
godot --headless --path . --script res://docs/perfilar_casa.gd
```

O perfilador registra:
- tempo de leitura do recurso principal;
- tempo de instanciação da cena raiz;
- tempo e número de frames da preparação escalonada;
- média, P95 e máximo de frame time em exploração, cutscene do sofá, jantar e cena do celular;
- memória estática, quantidade de objetos, objetos renderizados e primitivas.

Os testes de continuidade verificam também que duas chamadas do diretor dentro da mesma amostra não repetem o seek nem reescrevem a câmera. Não há números de FPS declarados nesta documentação: a medição real no iPhone 13 ainda precisa ser executada. Headless confirma lógica e regressões, não desempenho térmico/GPU nem qualidade visual renderizada.
