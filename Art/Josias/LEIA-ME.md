# Josias, avô de Marley

Josias tem 1,70 m, porte magro, ombros levemente projetados para a frente e pele clara bronzeada. Usei o retrato da família de Cinzas para alinhar os olhos, as rugas e a barba grisalha à malha. Escolhi uma camisa azul de manga curta com riscas finas, dois bolsos, gola dobrada e nove botões. A calça é marrom escura e os sapatos são castanhos.

## Abrir e conferir

- `Josias.blend` abre em vista ortográfica livre com iluminação de estúdio. A cena contém o personagem em pose A, três luzes e uma câmera. Para orbitar sem teclado numérico, arraste com o botão do meio do mouse. Para ampliar, gire a roda.
- `Josias.glb` leva sete malhas, 54 ossos, 65 chaves de forma e 17 imagens incorporadas. A exportação inclui apenas o personagem e seu esqueleto. As cinco malhas de base somam 3.514 triângulos. O cabelo usa 334 e a gola com os botões usa 144, totalizando 3.992.
- `Previa/josias_15.png` e `Previa/campo_0.png` mostram o GLB com os braços abaixados temporariamente. As vistas `jogo_0`, `jogo_90`, `jogo_180` e `gesto_-27` mostram a silhueta a 640 × 480. As imagens de rosto permitem avaliar a textura de perto.
- `Conferencia.json` registra as medidas do Blender e do GLB reimportado. Também foram verificados os pesos, as UVs, os materiais incorporados, a posição da mão após flexionar o cotovelo, a posição dos botões com o tronco inclinado e a rotação do cabelo com a cabeça.

O olhar e os pelos da barba estão pintados na textura. A direção dos olhos é fixa. Os testes cobrem poses estáticas. Não foram incluídas animações nem alterações nos projetos de jogo.

## Origem e edição

Usei a base do pacote gratuito NPC Casual Set 00 já disponível no projeto por meio de `Art/Amaric/Amaric.blend`. O gerador retira as feições específicas de Amaric, ajusta as proporções, modela o rosto e a postura e reposiciona o esqueleto. Os mapas usam o quadrante de Josias em `Art/Textures/Family.png` e materiais de `Art/Marley-NPC/Fonte/Mapas` e `Art/Amaric/Fonte/Mapas`. As mechas, a gola e os botões foram construídos para Josias. Os originais permanecem intactos.

Em **Dados do objeto → Chaves de forma**, a cabeça tem o controle `Josias_Feicoes`. A camisa tem `Josias_Decote`. A chave `Josias_Postura` de cada peça base corresponde à posição do esqueleto, do cabelo e da gola no valor 1. Para editar a pose, use o esqueleto. Mudanças intensas nas proporções podem exigir novo ajuste do encaixe da roupa, dos olhos e do cabelo.

## Reconstrução em uma pasta temporária

Os mapas finais ficam em `Fonte/Mapas`. A reconstrução completa usa o Blender 4.5.7 LTS local, Python 3, NumPy e OpenCV. Execute na raiz de Cinzas. O script cria outra pasta e imprime o caminho de saída.

```bash
bash Art/Josias/Fonte/reconstruir.sh
```

Para usar os mapas prontos, execute apenas o gerador do Blender na raiz de Cinzas.

```bash
destino="$(mktemp -d)"
.tools/blender-4.5.7-linux-x64/blender -b --factory-startup --python-exit-code 1 \
    -P Art/Josias/Fonte/josias.py -- "$destino" glb
printf 'Arquivos em %s\n' "$destino"
```

