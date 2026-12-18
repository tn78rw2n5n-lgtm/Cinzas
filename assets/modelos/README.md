# Modelo humano de referência — Mint

## Arquivo esperado

- Caminho: `assets/modelos/realistic-human.glb`
- Fonte oficial: https://mint.gg/free-3d-models/realistic-human
- Download direto: https://mint.gg/free-3d-models/download/realistic-human.glb
- Licença declarada: CC0 1.0 Universal
- Formato: GLB / glTF 2.0 binário
- Tamanho publicado: 1.327.104 bytes
- Geometria publicada: 19.602 triângulos, uma malha, um material e três texturas incorporadas
- Dimensões publicadas: 0,722 × 1,9 × 0,369 m (Y para cima)

## Estado de integração

O GLB original ainda precisa ser baixado e colocado neste diretório. Não criar um arquivo placeholder com essa extensão: o importador do Godot precisa receber os bytes originais.

O script `res://scripts/referencia_modelo_mint.gd` carrega o GLB como referência visual quando o arquivo estiver presente. Ele não troca automaticamente o Marley da campanha.

## Rigging e versão de produção

A página da fonte confirma que o GLB original é estático: sem esqueleto, pesos de skinning ou clipes de animação. Preservar este arquivo sem alterações e gerar uma segunda cópia de trabalho, por exemplo `realistic-human-rigged.glb`, depois de preparar o esqueleto e os pesos no Blender.

Antes de usar no Marley:
1. Conferir orientação, escala e pose no Blender/Godot.
2. Criar e testar o rig humano completo, incluindo mãos, pescoço e face.
3. Preservar as três texturas e validar materiais PBR na importação.
4. Adaptar roupa para polo preta e bermuda jeans; o modelo de origem usa roupa diferente.
5. Testar animações, expressões faciais e desempenho no iPhone 13.

Não declarar o Marley substituído até a versão rigada passar por inspeção visual e teste dentro do jogo.
