# Estudo de pele e anatomia • Cinzas

Abri as quatro cópias no Blender 4.5.7 e verifiquei o material de pele, as texturas incorporadas e os 35 ossos de cada esqueleto. O arquivo de cada personagem contém a pose de referência e a iluminação do estudo. O projeto Unity e os arquivos originais permaneceram intactos.

## Medidas da malha na pose de referência

| Personagem | Altura com calçado | Altura em cabeças, incluindo cabelo | Punho até a ponta mais baixa dos dedos |
| --- | ---: | ---: | ---: |
| Marley | 190 cm | 7,03 | 17,6 cm |
| Amaric | 188 cm | 6,84 | 18,0 cm |
| Marquise | 158 cm | 6,93 | 13,4 cm |
| Josias | 170 cm | 7,18 | 15,3 cm |

O comprimento da mão é uma projeção vertical a partir da articulação do punho, com os dedos relaxados. O tamanho aparente também depende da curvatura dos dedos. A mão da Marquise é proporcionalmente a menor do grupo. Conferir em uma pose segurando o mesmo copo antes de alterar a escala.

## Material

Em Comparacao.png, a esquerda mostra a versão anterior e a direita mostra o novo material. A pele original dos membros recebia apenas cor por vértice e rugosidade constante. O estudo combina essa cor com a textura sintética Pele.png, criada com a geração de imagens integrada. O prompt está em prompt.txt. O material deriva a rugosidade e o relevo da intensidade da textura. É uma aproximação artística, sem escaneamento real. Há variação de cor nas articulações e uma contribuição mais discreta na face. Reavaliar a projeção nas dobras durante a animação antes de exportar.

## Direção de modelagem

1. As mãos dos quatro personagens estão separadas dos antebraços. Verifiquei que nenhuma aresta atravessa essa divisão. A linha no punho do Marley continua visível com a textura aplicada. Unir os contornos, refazer os pesos do punho e conferir flexão e rotação. Dar volume à base do polegar e definir as articulações e unhas.
2. Em Corpo.png, o jeans do Marley atravessa a camiseta nas costas e o calçado aparece na barra da calça. Conferir a folga das roupas também sentado.
3. Em Volumes.png, o pescoço do Marley termina abruptamente na nuca, os ombros têm quinas nas mangas e o rosto depende muito da pintura para definir os olhos. Trabalhar a transição da nuca, as pálpebras e os globos oculares antes de closes do jantar. A malha vestida só permite avaliar o contorno do tronco.
4. O esqueleto usa um osso para a coluna e não tem controle independente de clavículas, pescoço ou rosto. Essa limitação afeta a naturalidade dos gestos de conversa.

Os renders mostram a pose de referência do Marley. A revisão não inclui teste dos materiais em movimento ou na Unity.
