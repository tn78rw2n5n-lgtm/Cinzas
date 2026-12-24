# Farol da Farolândia

Miniatura decorativa para uma prateleira da casa de Marley. Usei como referências o [histórico municipal do antigo Farol de Aracaju](https://www.aracaju.se.gov.br/noticias/64588), a [altura publicada pela prefeitura](https://www.aracaju.se.gov.br/noticias/37710/) e a [descrição da torre no Lighthouse Directory, seção Sergipe](https://ibiblio.org/lighthouse/brne.htm). A forma octogonal, as faixas horizontais e a treliça orientaram a modelagem. O pedestal, o acabamento da cúpula e a lente acesa são escolhas decorativas. As proporções dos componentes são aproximadas.

O conjunto mede 35,5 cm incluindo a base de 15,44 cm de diâmetro. São 3.842 triângulos em oito malhas com origem comum no centro inferior. Os seis mapas incorporados são materiais procedurais. A lente usa emissão fixa. O GLB inclui só o objeto, sem luzes do estúdio, câmera ou chão. As prévias mostram a reimportação do GLB no Blender. O ativo permanece separado do jogo.

## Gerar outra cópia

Execute na raiz de Cinzas com o Blender local.

```bash
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
F="$PWD/Art/Casa/Farol/Fonte"
NOVA="$(mktemp -d)"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/farol.py" -- "$NOVA"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$NOVA"
printf 'Arquivos em %s\n' "$NOVA"
```
