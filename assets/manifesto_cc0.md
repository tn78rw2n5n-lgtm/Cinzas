# Inventário de assets CC0 — Cinzas

Este inventário registra a origem e o papel de cada biblioteca. A presença de uma fonte aqui não significa que todos os seus modelos já foram importados para o jogo.

| Fonte | Licença dos assets | Uso previsto | Estado |
|---|---|---|---|
| MakeHuman / MPFB2 | CC0 1.0 para os assets gráficos centrais; código do gerador tem licença própria | Base anatômica, morphs, rig, pele e roupas-base dos personagens | Já existe uma malha derivada em `corpo_humano.json`; avaliar antes de substituir |
| Poly Haven | CC0 para modelos, texturas e HDRIs | Móveis, objetos domésticos, materiais PBR e iluminação de estúdio | Biblioteca aprovada; selecionar modelos individualmente |
| Grab3D — Man Base Mesh | CC0 1.0 conforme página do modelo | Candidato de comparação para rig e deformação em Godot | Não aprovado como personagem final; variante de alta qualidade tem custo poligonal elevado |

## Fontes oficiais

- MakeHuman / MPFB — licença: https://static.makehumancommunity.org/about/license.html
- MPFB2 — licença dos assets: https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md
- Poly Haven — licença: https://polyhaven.com/license
- Grab3D — Man Base Mesh: https://grab3d.com/models/characters/man-base-character/

## Regras de entrada no projeto

1. Registrar nome do asset, autor, URL da página, licença exata e data de verificação.
2. Preferir CC0 1.0. Não tratar “grátis para baixar” como sinônimo de CC0.
3. Separar licença do modelo, das texturas, do rig, das animações e de qualquer software usado para produzi-lo.
4. Não incorporar assets que dependam de atribuição, uso não comercial ou restrições incompatíveis sem aprovação explícita e cumprimento dos termos.
5. Guardar a licença e os créditos junto do asset, mesmo quando CC0 não exigir atribuição.
6. Testar o arquivo importado no Godot 4.3 e no Xogot antes de substituir qualquer cena da campanha.

## Observação de desempenho

O iPhone 13 é o alvo de execução. Modelos de demonstração com centenas de milhares de triângulos podem ser úteis para inspeção, mas não devem ser assumidos como malhas de runtime. Priorizar retopologia/LOD, materiais eficientes, texturas dimensionadas e validação no dispositivo.
