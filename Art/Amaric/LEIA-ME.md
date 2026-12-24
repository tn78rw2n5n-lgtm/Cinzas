# Amaric

Pai de Marley. A altura de 1,88 m, a barba cheia com grisalho concentrado no queixo e a camisa marrom seguem a ficha de Cinzas. O buzzcut tem degradê discreto nas laterais. A camisa tem reforço costurado no ombro direito.

## Abrir e editar

Abra `Amaric.blend` no Blender 4.5.7 LTS. O arquivo inclui as texturas, a câmera e as três luzes de estúdio. A vista inicial é ortográfica livre, de corpo inteiro. Pressione **Z** e escolha **Renderizado** para ver a luz das prévias. Arraste o botão central do mouse para girar e use **Shift** com o botão central para deslocar a vista.

A pose de descanso é a mesma da base de Marley. As poses das prévias são temporárias.

`Amaric.glb` contém 3.514 triângulos. Inclui o esqueleto de 54 ossos, 60 chaves de forma e 15 imagens incorporadas. As luzes, a câmera e as poses de teste ficaram fora da exportação. O relatório `Conferencia.json` compara o arquivo editável com a reimportação do GLB no Blender. A pasta `Previa` contém renderizações do GLB reimportado.

## Origem e reconstrução

A malha humana, o esqueleto, as roupas e as texturas de base vieram do pacote gratuito autorizado [NPC Casual Set 00](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/npc-casual-set-00-326131). Os scripts adaptam as proporções e feições e geram os materiais. Para editar o arquivo pronto basta o Blender.

Para reconstruir, execute na raiz do repositório com a variável de ambiente `NPC` apontando para a pasta `Assets/npc_casual_set_00` do pacote extraído. A geração de texturas usa Python 3 com NumPy e OpenCV. A saída fica em uma pasta temporária nova para preservar as edições.

```bash
set -e
test -d "$NPC/Mesh"
test -d "$NPC/Textures"
B=.tools/blender-4.5.7-linux-x64/blender
F=Art/Amaric/Fonte
tmp=$(mktemp -d)
echo "$tmp"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/amaric.py" -- "$NPC" "$tmp" "$tmp" superficies
python3 "$F/canais.py" "$NPC" "$tmp/Mapas" "$tmp"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/amaric.py" -- "$NPC" "$tmp/Mapas" "$tmp" glb
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$tmp"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/previa.py" -- "$tmp/Previa" "$tmp/Amaric.glb" amaric_18 campo_-12 rosto_0 rosto_90 jogo_0 jogo_90 jogo_180 pose_24 gesto_24 corpo_0 retrato_25
```
