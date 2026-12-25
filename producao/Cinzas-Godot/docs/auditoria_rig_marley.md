# Auditoria técnica do rig do Marley

## Objetivo

Impedir que o personagem entre em jogo com um esqueleto incompleto, uma hierarquia incoerente, skinning inválido ou canais faciais ausentes. A auditoria também cobre as conversões de espaço usadas pelo IK e a camada de animação Mixamo.

## Ordem de inicialização

1. Carregar a cena do personagem e localizar um `Skeleton3D` não vazio.
2. Localizar os ossos estruturais e confirmar as relações de ancestralidade das cadeias de tronco, braços e pernas.
3. Normalizar a orientação do ator sem descartar a escala importada do modelo.
4. Guardar os transforms de repouso no espaço estável do solver.
5. Verificar malhas com Skin, índices de bind, arrays de pesos, influências e normalização por vértice.
6. Confirmar a presença dos blend shapes de piscada, fala e sorriso.
7. Só então marcar `valid = true`.

Se uma etapa estrutural falhar, o controlador não inicia o personagem com uma pose parcialmente configurada.

## Espaços de coordenadas

- `Rig.at()` e `Rig.world()` retornam dados no espaço anatômico local do ator, independente da translação e do yaw do Node3D.
- `Rig.at_parent()` converte a posição para o espaço do pai do ator. É destinada a objetos irmãos, como o telefone segurado na cena do sofá.
- `Rig.turn()` converte a orientação desejada usando o frame do pai multiplicado pelo rest local do osso.
- `Rig.hips()` escreve a posição de pose no espaço do pai do osso, sem reaplicar o rest.

Não misturar os resultados de `at()` com posições de objetos irmãos sem a conversão explícita.

## IK

O solver de dois segmentos mede os comprimentos a partir da pose de repouso. Ele limita o alcance ao intervalo geometricamente possível e verifica:
- segmentos com comprimento nulo;
- alvo coincidente com a origem da cadeia;
- alcance inválido;
- vetor de polo paralelo à direção do alvo.

Quando o polo degenerar, um eixo alternativo é projetado no plano perpendicular ao alvo. Isso evita normalizar um vetor nulo e reduz o risco de cotovelo/joelho colapsar.

## Camada Mixamo

A camada é aplicada depois da locomoção procedural. O deslocamento da raiz é substituível: a posição-base do quadril é preservada e o offset do quadro anterior é retirado antes de aplicar o novo. Se a animação procedural tiver atualizado a posição-base entre os ticks, essa nova base é mantida.

Ao trocar diretamente de uma ação para outra, o reprodutor mantém a amostra anterior e interpola as rotações e o deslocamento do quadril até o novo clipe. Canais presentes apenas na ação anterior retornam gradualmente à pose-base; canais comuns interpolam entre as duas ações. Isso evita saltos instantâneos e membros presos em uma pose antiga quando os clipes têm conjuntos diferentes de ossos. Reconfigurar o esqueleto limpa o estado de reprodução, a transição e o offset anterior. Deltas não finitos ou não positivos são ignorados, durações de mistura inválidas usam um padrão finito e grandes saltos de frame são limitados para evitar avanços instáveis.

O validador dos clipes exige duração positiva, quadros bem formados, fases ordenadas cobrindo de 0 a 1, canais consistentes entre amostras, ao menos um canal reconhecido pelo mapa do rig, valores finitos e deslocamento de raiz dentro do envelope permitido.

## Comandos de auditoria

Executar dentro do diretório `producao/Cinzas-Godot`, com Godot 4.3:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://docs/testar_rig_marley.gd
godot --headless --path . --script res://docs/testar_contato.gd
godot --headless --path . --script res://docs/testar_mixamo.gd
godot --headless --path . --script res://docs/testar_casa.gd
```

## Conferência visual obrigatória

Os testes headless não comprovam aparência. Antes de considerar o personagem concluído, conferir no renderer real e no iPhone 13:

- vista frontal, perfil e costas em pose neutra;
- alinhamento dos olhos, pálpebras, nariz, boca, orelhas e barba;
- ombros, cotovelos, punhos, quadril, joelhos e tornozelos em repouso;
- transições entre repouso, caminhada, corrida e ações Mixamo;
- contato das solas com o chão e ausência de atravessamento;
- telefone realmente apoiado nos dedos durante a cena do sofá;
- ausência de deformação extrema em roupa, cabelo e mãos;
- estabilidade térmica e de FPS em uma sessão contínua.

Um CI verde é evidência de consistência estrutural e matemática, não substituto para essa inspeção visual.


**Custo de validação:** o runtime verifica até 256 vértices por superfície; `docs/testar_rig_marley.gd` mantém a inspeção exaustiva de todos os pesos e vértices.