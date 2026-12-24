# Marley aos 18 anos | revisão do rosto

Abra `Marley.blend` no Blender 4.5. As imagens estão incorporadas ao arquivo. `Marley.glb` é a versão portátil. A pasta `Previa` contém renders feitos depois de reimportar o GLB.

## Estudo do rosto

Abra `Comparar.html` para alternar entre as duas versões em quatro ângulos. Os dois conjuntos de imagens vieram dos GLBs reimportados, com a mesma câmera, a mesma luz e as mesmas dimensões. A versão anterior está em `../Marley-NPC-18`.

Ajustei os ângulos do maxilar, das maçãs do rosto e das pálpebras para reforçar a expressão séria. A pintura das sobrancelhas e dos olhos foi equilibrada entre os dois lados. A íris ganhou uma borda mais definida e pequenos reflexos. Mantive a franja ondulada irregular, o cavanhaque sem bigode, o porte esguio, o figurino e a altura.

A chave de forma `Marley_Expressao` reúne os ajustes locais de simetria e as correções de relevo. O maxilar, o queixo, as sobrancelhas e as proporções gerais também usam os controles nativos do pacote. Para consultar a versão anterior exata, abra o outro arquivo, pois as texturas também mudaram.

A conferência de simetria mede a distância de cada ponto da metade direita refletida ao vértice mais próximo da outra metade. Foram amostradas 107 posições distintas da região facial. A medida exclui cabelo, barba e material. A franja e os fios não têm espelhamento obrigatório.

## Base

A base é o [NPC Casual Set 00](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/npc-casual-set-00-326131) da Unity Asset Store, pacote gratuito 326131. O conjunto escolhido conserva camiseta, jeans, tênis e esqueleto do modelo. Corpo e roupas usam LOD0, cabelo A_01 usa LOD1 e barba B_01 usa LOD2. Essa combinação soma 3.947 triângulos antes e depois da edição dos vértices. O cabelo LOD0 do personagem de origem já levaria o conjunto a 4.097 triângulos sem a barba.

No Blender, selecione a cabeça `npc_hmn_01m_head2_lod0` e abra **Dados da malha → Chaves de forma**. `Marley_Contorno` afina as laterais do rosto. Os controles `cheeks_size`, `jaw_height` e `jaw_width` permitem refinar a silhueta. Mudanças grandes de queixo podem exigir um novo ajuste do cavanhaque, que é uma malha separada. Mantenha `Marley_Aparado` em 1 para conservar todos os fios no queixo.

## Conferência

O relatório `Conferencia.json` compara as duas versões. Foram conferidos altura, triângulos, pesos, vínculos, mapas, ilhas UV e valores das chaves de forma. A pose de teste fica só na prévia. Ela verifica a deformação estática e não testa ciclos de locomoção. Nenhuma cena do jogo foi modificada.

## Reprodução

Para gerar uma nova cópia a partir dos FBX do pacote, execute o bloco abaixo na raiz do projeto com a variável `NPC` apontando para a pasta original `Assets/npc_casual_set_00`. O Python externo usa NumPy e OpenCV. Os mapas convertidos já estão em `Fonte/Mapas`.

```bash
set -e
: "${NPC:?Defina NPC com a pasta npc_casual_set_00 do pacote da Unity}"
A="$PWD/Art/Marley-Rosto"
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
NOVA="$(mktemp -d "$A/revisao-XXXXXXXX")"
python3 "$A/Fonte/canais.py" "$NPC" "$NOVA/Fonte/Mapas"
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/marley.py" -- "$NPC" "$NOVA/Fonte/Mapas" "$NOVA" glb
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/conferir.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/previa.py" -- "$NOVA/Previa" "$NOVA/Marley.glb" retrato_18 marley_24 rosto_0 rosto_-40 rosto_90 jogo_0 jogo_90 jogo_180 corpo_0 detalhe_10 pose_24 torso_-15
python3 "$A/Fonte/comparar.py" "$PWD/Art/Marley-NPC-18" "$NOVA"
```
