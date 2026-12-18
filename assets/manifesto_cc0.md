# Inventário de assets CC0 — Cinzas

Este inventário registra a origem e o papel de cada biblioteca. A presença de uma fonte aqui não significa que todos os seus modelos já tenham sido importados para o jogo.

| Fonte | Licença dos assets | Uso previsto | Estado |
|---|---|---|---|
| **Mint — Realistic Human** | CC0 1.0 Universal, incluindo malha e 3 texturas | Personagem-piloto visual e referência para a nova pipeline de personagens | **Escolhido pelo usuário.** GLB estático de 19.602 triângulos, 1 malha, 1 material e 1,3 MB; ainda precisa de rigging e testes faciais antes de uso animado |
| MakeHuman / MPFB2 | CC0 1.0 para os assets gráficos centrais; código do gerador tem licença própria | Base anatômica, morphs, rig, pele e roupas-base dos personagens | Já existe uma malha derivada em `corpo_humano.json`; manter como referência e comparar com Mint |
| Poly Haven | CC0 para modelos, texturas e HDRIs | Móveis, objetos domésticos, materiais PBR e iluminação de estúdio | Biblioteca aprovada; selecionar modelos individualmente |

## Fontes oficiais

- Mint — Realistic Human: https://mint.gg/free-3d-models/realistic-human
- Creative Commons CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/
- MakeHuman / MPFB — licença: https://static.makehumancommunity.org/about/license.html
- MPFB2 — licença dos assets: https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md
- Poly Haven — licença: https://polyhaven.com/license

## Decisão para o personagem-piloto

O modelo Mint Realistic Human foi escolhido como referência visual para a reconstrução de Marley. O arquivo original deve ser preservado sem alterações como fonte CC0. O processo de rigging/retopologia deve gerar uma cópia de trabalho, mantendo o original intacto.

O Mint Realistic Human é uma malha estática: não inclui esqueleto, pesos de skinning nem clipes de animação. Portanto, não deve substituir diretamente o ator do prólogo. Antes de aprová-lo para gameplay, é necessário:
1. Inspecionar a topologia e as texturas no Blender.
2. Criar ou adaptar um esqueleto humanoide e pintar pesos com cuidado.
3. Testar deformação de ombros, cotovelos, punhos, quadris, joelhos, tornozelos e pescoço.
4. Avaliar a malha facial; rig corporal sozinho não cria expressões. Para atuação facial, será necessário rig facial/morph targets ou uma cabeça preparada separadamente.
5. Criar LOD e testar importação, materiais e desempenho no Godot 4.3/Xogot.

## Regras de entrada no projeto

1. Registrar nome do asset, autor, URL da página, licença exata e data de verificação.
2. Preferir CC0 1.0. Não tratar “grátis para baixar” como sinônimo de CC0.
3. Separar licença do modelo, das texturas, do rig, das animações e de qualquer software usado para produzi-lo.
4. Não incorporar assets que dependam de atribuição, uso não comercial ou restrições incompatíveis sem aprovação explícita e cumprimento dos termos.
5. Guardar a licença e os créditos junto do asset, mesmo quando CC0 não exigir atribuição.
6. Testar o arquivo importado no Godot 4.3 e no Xogot antes de substituir qualquer cena da campanha.

## Observação de desempenho

O iPhone 13 é o alvo de execução. O Mint Realistic Human tem 19.602 triângulos e 3 texturas embutidas, uma base moderada para um personagem próximo, mas a versão com rig, acessórios, cabelo, sombras e materiais adicionais ainda precisa ser medida no aparelho. Priorizar LOD, materiais eficientes, texturas dimensionadas e validação no dispositivo.
