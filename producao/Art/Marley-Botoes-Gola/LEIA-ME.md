# Marley com botões nas pontas da gola

A frente da camisa está lisa. Cada ponta da gola tem um botão cinza com linha clara. Os dois botões estão nos mapas de cor e de normais da malha `Marley_Gola_Polo`. O tecido do peito e o restante do personagem vêm da versão `Art/Marley-Gola`. A versão com os botões no peito ficou separada.

O arquivo `Marley.blend` e o GLB reimportado têm 3.999 triângulos, 54 ossos e 1,90 m de altura. O relatório `Conferencia.json` registra os testes das malhas, UVs, mapas, esqueleto e pontos de contato entre a camisa e a gola em duas poses. As imagens em `Previa` foram geradas com o GLB. O jogo não foi modificado.

## Reconstrução

Execute na raiz do projeto com o Blender local. Para mudar o tamanho e a posição, ajuste as variáveis `RX`, `RY`, `X` e `Y` em `Fonte/botoes.py`.

```bash
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
F="$PWD/Art/Marley-Botoes-Gola/Fonte"
NOVA="$(mktemp -d)"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/botoes.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/previa.py" -- "$NOVA/Previa" "$NOVA/Marley.glb" botoes_0 botoes_45 marley_24 jogo_0 jogo_90 jogo_180 pose_24
printf 'Arquivos em %s\n' "$NOVA"
```

