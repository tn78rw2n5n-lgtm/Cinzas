# Marley com dois botões na gola polo

O arquivo de origem é `Art/Marley-Gola/Marley.blend`. A nova versão tem dois botões cinza-escuros de quatro furos, com linha clara cruzada. O material `Marley_Polo_Dois_Botoes` cobre apenas a parte central da camisa. Os mapas de cor, relevo e acabamento estão em `Fonte/Mapas` e incorporados nos arquivos finais. Os botões acompanham a malha do tecido e não são objetos separados.

O Marley mantém 1,90 m, 3.999 triângulos e 54 ossos. `Conferencia.json` traz os testes do arquivo editável e do GLB reimportado. As imagens de `Previa` foram produzidas a partir do GLB, incluindo poses temporárias. A versão anterior continua em `Art/Marley-Gola`. O projeto do jogo não foi alterado.

## Gerar outra cópia

Na raiz do projeto, execute com o Blender local. Ajuste `BOTOES` e `RAIO` em `Fonte/botoes.py` para alterar a posição ou o tamanho.

```bash
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
F="$PWD/Art/Marley-Botoes/Fonte"
NOVA="$(mktemp -d)"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/botoes.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/previa.py" -- "$NOVA/Previa" "$NOVA/Marley.glb" botoes_0 botoes_45 marley_24 jogo_0 jogo_90 jogo_180 pose_24
printf 'Arquivos em %s\n' "$NOVA"
```

