# Marley com gola polo

A nova gola branca é uma malha independente de 52 triângulos ajustada à camiseta de `Art/Marley-Rosto/Marley-Corpo-Inteiro.blend`. A dobra, as duas pontas e a faixa interna têm geometria. A textura canelada e o pesponto ficam em `Fonte/Mapas/Marley_Gola.png`. Todos os mapas necessários estão incorporados ao Blender e ao GLB.

`Marley.blend` abre em vista livre com luzes de estúdio. A peça se chama `Marley_Gola_Polo`. A chave de forma `Marley_DecotePolo` na camiseta abre o V central. Para recuperar o decote redondo, oculte a gola e ajuste essa chave para zero. A versão anterior continua intacta em `Art/Marley-Rosto`.

A exportação `Marley.glb` contém 3.999 triângulos, 54 ossos e 20 imagens. Em `Conferencia.json`, os testes de encaixe comparam os 14 pontos da costura com a borda da camisa em repouso e em pose com braços abaixados, pescoço e cabeça girados. As imagens em `Previa` são renders do GLB reimportado. As poses de conferência são estáticas e o modelo permanece em pose A.

Para gerar outra cópia na raiz do projeto, use o Blender 4.5.7 LTS local e mantenha a pasta de origem no lugar.

```bash
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
F="$PWD/Art/Marley-Gola/Fonte"
NOVA="$(mktemp -d)"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/gola.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/previa.py" -- "$NOVA/Previa" "$NOVA/Marley.glb" marley_24 gola_75 gola_137 jogo_0 jogo_90 jogo_180 pose_24 busto_0 gola_50
printf 'Arquivos em %s\n' "$NOVA"
```

