# Marley aos 18 anos | revisão do cabelo e do porte

Abra `Marley.blend` no Blender 4.5. As imagens estão incorporadas ao arquivo. `Marley.glb` é a versão portátil. A pasta `Previa` contém renders feitos depois de reimportar o GLB.

## Cabelo, físico e rosto

A versão anterior permanece em `../Marley-NPC`. Esta revisão curva oito mechas sobre a testa, ajusta o volume na coroa e usa os fios ondulados do próprio atlas de cabelo nas mechas da frente. A chave de forma `Marley_Ondas` do cabelo regula a ondulação da malha. Deixe `Marley_Franja` em 1 como base.

Ajustei o volume dos braços, do tronco e das pernas com os controles nativos. O valor de `athletic` foi de 0,43 para 0,045 e o de `underweight`, de 0,07 para 0,205. Mantenha os valores alinhados nas partes do corpo e nas roupas para preservar o caimento.

Mantive o rosto estreito e o cavanhaque cheio sem bigode. Suavizei as sobrancelhas, as maçãs do rosto e o perfil do queixo. Reposicionei as mechas da barba sobre a nova superfície do rosto.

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
A="$PWD/Art/Marley-NPC-18"
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
NOVA="$(mktemp -d "$A/revisao-XXXXXXXX")"
python3 "$A/Fonte/canais.py" "$NPC" "$NOVA/Fonte/Mapas"
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/marley.py" -- "$NPC" "$NOVA/Fonte/Mapas" "$NOVA" glb
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/conferir.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$A/Fonte/previa.py" -- "$NOVA/Previa" "$NOVA/Marley.glb" retrato_18 marley_24 rosto_0 rosto_-40 rosto_90 jogo_0 jogo_90 jogo_180 corpo_0 detalhe_10 pose_24 torso_-15
```
