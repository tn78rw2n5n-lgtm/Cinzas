---
name: cinzas-revisar-modelo
description: Revisar um modelo de personagem de Cinzas no Blender e conferir a versão portátil GLB antes de mostrar ao autor. Use na avaliação visual e técnica das entregas de arte de Cinzas.
---
Avalie o personagem nas vistas frontal, lateral, traseira e em uma pose simples. Mostre o render do modelo real e guarde os mapas de textura como fonte. Confira a leitura do rosto no tamanho de jogo. Procure recortes pretos, quinas inesperadas, interseções, dedos unidos, mãos deslocadas, olhos desalinhados e mechas soltas.

No Blender, use as dimensões em metros e calc_loop_triangles para conferir a escala e o custo da malha. Verifique os pesos por vértice, as ilhas UV, a presença dos arquivos de imagem incorporados e o esqueleto. Para a exportação GLB, use o complemento glTF 2.0 e selecione apenas o personagem e o esqueleto. Reabra o arquivo numa sessão limpa e confira a altura, os mapas, o vínculo da malha com os ossos e os triângulos. A divisão por materiais pode alterar a contagem de vértices na exportação.

Registre as escolhas visuais propostas, o que foi validado e onde há limitações. Uma pose estática não demonstra caminhada, corrida nem animação facial. Mantenha a revisão separada da integração no jogo até receber a direção do autor.
