# Biblioteca reutilizável — Cinzas

Todos os novos personagens, móveis e objetos foram preservados individualmente. Não dependem da cena do jantar para existir. As cenas usam instâncias dos mesmos modelos.

## Personagens da segunda versão

Em `Characters`, cada familiar tem seu próprio arquivo Blender, FBX e esqueleto de 35 ossos. O catálogo registra alturas, contagens e caminhos. As prévias são `Elenco.png`, `Rostos.png` e `Sentados.png`. A última é uma conferência das articulações sem a mesa. Abra `Elenco.blend` para ver todos em pé. No Blender, use a prévia de material para visualizar a cor e a transparência do cabelo. Os esqueletos individuais ficam ocultos no visor e podem ser mostrados pelo Outliner.

| Personagem | Altura | Aparência |
|---|---|---|
| Marley | 1,90 m | Camiseta verde, cabelo escuro de lado, bigode e cavanhaque |
| Amaric | 1,88 m | Tronco mais largo, camisa marrom e barba grisalha no queixo |
| Marquise | 1,58 m | Blusa estampada verde-azulada, cabelo comprido castanho avermelhado |
| Josias | 1,70 m | Camisa azul, cabelos grisalhos com entradas e barba curta |

A construção é procedural e usa apenas as descrições dos personagens como referência narrativa. A geometria, o esqueleto, os pesos, a pintura e a máscara dos fios foram criados do zero. A versão anterior e os materiais de referência antigos estão em `Archive/v1`, fora do projeto Unity. Os arquivos do Godot continuam independentes.

- `tools/figure.py` constrói as superfícies e une as partes da mão por remalhagem de voxels.
- `tools/portrait.py` define o relevo do rosto, olhos, pálpebras, lábios e barba.
- `tools/groom.py` cria as mechas e a máscara de transparência `Fios.png`.
- `tools/wardrobe.py` contém as proporções, roupas, calçados e articulações de cada pessoa.
- `tools/build_characters.py` monta os arquivos e grava os dados da Unity com posições em metros e precisão de ponto flutuante.

O estilo ainda é semirrealista. A animação é procedural, sem captura de movimentos, expressões faciais ou simulação de fios e tecido. A sequência usa poses aproximadas para comer e beber. Não existe contato físico automático dos dedos com os objetos. A geometria de cada personagem passa de 95 mil triângulos e ainda não possui níveis de detalhe para celular.

## Móveis e objetos

`Furniture/`: 30 modelos e conjuntos, cada um salvo em `.blend` e `.fbx`, incluindo mesa e cadeiras do jantar, mesa posta, sofá, poltrona, estante, rack com TV, armários, pia, fogão, geladeira, janela, cortina, abajur, ventilador de teto, relógio, plantas e utensílios.

- `Furniture/manifest.json`: inventário de geometria e caminhos editáveis/exportados.
- `Furniture/catalog.json`: receitas em metros, cores, colisões e 41 instâncias da casa. O mesmo modelo pode ser colocado em várias cenas.
- `UnityPrototype/Assets/Resources/FurniturePrefabs/` (na pasta acima de Art): prefabs Unity reutilizáveis com malhas, material e colisões. Arraste-os para outras cenas.
- `UnityPrototype/Assets/Resources/Furniture/`: dados exportados das malhas efetivas do Blender, usados também para reconstruir a biblioteca.

As imagens dentro dos porta-retratos são preenchimentos provisórios; não são fotografias da família. A casa mobiliada é a área de teste do protótipo, não uma cópia completa da arquitetura do Godot.

## Reabrir e regenerar

Da pasta principal:

```bash
./abrir-blender.sh Art/Characters/Elenco.blend
python3 tools/furniture_catalog.py
.tools/blender-4.5.7-linux-x64/blender --background --factory-startup --python tools/build_characters.py -- "$PWD"
.tools/blender-4.5.7-linux-x64/blender --background --factory-startup --python tools/build_furniture.py -- "$PWD"
for etapa in render_portraits render_gallery check_pose; do
  .tools/blender-4.5.7-linux-x64/blender -b --factory-startup --python-exit-code 1 -P "tools/$etapa.py" -- "$PWD"
done
python3 tools/validate_assets.py
```

Os scripts regeneram os arquivos de mesmo nome. Para alterações manuais, salve uma cópia com outro nome antes de executar a geração. Os `.blend1` são versões anteriores preservadas pelo Blender. O FBX preserva geometria/rig/pintura; em outro motor, é necessário configurar um material que leia cores de vértices. Para usar o cabelo fora do Blender, multiplique a cor de vértice do material Hair pelo RGB de `Fios.png` e aplique o canal alfa como recorte. A Unity usa o shader `Cinzas/Character` e os dados de `Assets/Resources/Characters`.
