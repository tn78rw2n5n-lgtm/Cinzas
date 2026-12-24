# Cinzas · Uma noite qualquer

## Versão jogável em Godot

O projeto atual está em [Cinzas-Godot](../Cinzas-Godot/README.md). Use `./jogar.sh` para começar pelo plantão, `./ver-casa.sh` para entrar na sala ou `./ver-sofa.sh` para ver a conversa depois do jantar. A [prévia de movimento](Previa/Godot/Marley-movimento.mp4) mostra o Marley no Godot.

## Filme de referência

A abertura dura 1 min 39 s. A montagem usa um recorte das duas primeiras cenas do [roteiro](../jogo-godot/Cinzas-main/docs/prologo-roteiro-usuario.md). O plantão fictício anuncia a guerra entre Brasil e Estados Unidos. A câmera recua até revelar a TV em Aracaju. Marquise chama Marley. O jantar passa pela louça, pela conta de luz e pela piada do computador. A cena termina com a família ainda à mesa, antes do desastre.

| Tempo aproximado | Ação |
| --- | --- |
| 00:00 | Plantão, fragatas e escalada do conflito |
| 00:16 | Televisor e miniatura do Farol da Farolândia |
| 00:20 | Marley com o celular e o chamado da cozinha |
| 00:28 | Jantar dos quatro |
| 00:56 | Conta de luz |
| 01:09 | A piada de Amaric |
| 01:33 | A conversa continua em plano aberto |

## Arquivos

- [Prologo.mp4](Prologo.mp4) contém a montagem em 1280 × 720, H.264, 24 qps, estéreo e legendas incorporadas à imagem. Os movimentos 3D têm a cadência de 12 qps. Há som ambiente. As vozes ainda não foram gravadas.
- [Dialogos.srt](Dialogos.srt) registra os tempos e os locutores para revisão ou gravação. Ativá-lo sobre o vídeo repetirá o texto.
- [Uma-noite-qualquer.blend](Uma-noite-qualquer.blend) é o projeto de animação do Blender 4.5, com 30 planos, quatro esqueletos, câmeras marcadas na linha do tempo, materiais e som ambiente incorporados. Abre no jantar. Use **Shift + seta para a esquerda** para voltar à abertura e **Espaço** para reproduzir. A cena **Filme • referência** usa o MP4 ao lado do Blender no Sequenciador. Os grafismos e as legendas do vídeo vêm da montagem. A prévia da vista 3D usa a iluminação do Blender.
- [Jantar.glb](Jantar.glb) contém a copa e um clipe sincronizado de aproximadamente 71 s, com os quatro personagens, os gestos e as expressões. O clipe começa no corte para a mesa. A iluminação e as câmeras ficam no Blender. [Conferência do arquivo reimportado](Previa/Jantar-GLB.png).
- [Fonte](Fonte) guarda o roteiro de montagem, as gravações, as texturas, os geradores em Python e o rasterizador de prévia em C++.

## Protótipo anterior em Unity 6000.7.1f1

Na raiz de Cinzas, execute `./jogar-unity.sh`. Para entrar diretamente na copa, use `./jogar-unity.sh --jantar`. No editor, abra [Prologo.unity](../UnityPrototype/Assets/Scenes/Prologo.unity) e pressione Play.

O plantão e a sala usam o trecho de abertura em WebM até 27,83 s. A partir desse ponto, a Unity renderiza os modelos do [prefab Jantar](../UnityPrototype/Assets/Prologo/Jantar.prefab) e aplica [Jantar.anim](../UnityPrototype/Assets/Prologo/Jantar.anim). A direção do jantar, as legendas e o foco ficam em [Direcao.json](../UnityPrototype/Assets/Prologo/Direcao.json). A cena usa uma faixa de ambiente de 99 s. A iluminação, a tipografia e o foco da versão em tempo real podem diferir do MP4.

**Espaço** ou **Esc** pausa e retoma. **R** reinicia. **Tab** leva à exploração da casa no protótipo existente. Durante a exploração, **F8** repete o prólogo e **E** perto da mesa repete o jantar. A versão jogável da casa conserva a geometria e os personagens da etapa anterior.

## Fontes e autoria

O elenco usa os GLBs do projeto nas pastas `Marley-Gola`, `Amaric`, `Marquise` e `Josias` em `Art`. A base veio do pacote gratuito [NPC Casual Set 00](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/npc-casual-set-00-326131) da Unity Asset Store. Mantenha a identificação da licença desse pacote separada dos arquivos CC0.

O [farol](../Art/Casa/Farol/LEIA-ME.md) é a miniatura do projeto. A copa, as cadeiras, a mesa, a cozinha, a louça, a comida, os cajus, a jarra, as janelas, o celular, as fragatas e o mar foram construídos com malhas no Blender. As ondas dos azulejos, a tipografia do canal fictício e os demais grafismos são procedurais. Não há fotografia de família nem imagem gerada por IA.

A biblioteca local da [Poly Haven](https://polyhaven.com/license) forneceu [sofá](https://polyhaven.com/a/sofa_02), [televisor](https://polyhaven.com/a/television_02), [relógio](https://polyhaven.com/a/wall_clock), [planta](https://polyhaven.com/a/potted_plant_04), [madeira escura](https://polyhaven.com/a/dark_wood), [folha de madeira](https://polyhaven.com/a/rosewood_veneer1) e [tecido](https://polyhaven.com/a/wool_boucle). A pasta de origem é `Art/Casa/Fonte/Externos`.

As gravações no Freesound estão sob [CC0](https://creativecommons.org/publicdomain/zero/1.0/). A mixagem recorta as gravações e ajusta seus níveis, filtros e posição no estéreo.

- [Mar e ondas de tawix](https://freesound.org/people/tawix/sounds/547222/)
- [Estática da TV de CHallSmith](https://freesound.org/people/CHallSmith/sounds/870607/)
- [Ambiente noturno em Serrinha do Alambari, Brasil, por Melia Roger](https://freesound.org/people/MeliaRoger/sounds/586172/). Usou-se um trecho de 87 s como ambiente da casa fictícia em Aracaju.
- [Cadeira de madeira de harrietniamh](https://freesound.org/people/harrietniamh/sounds/219677/)
- [Talheres e pratos de bbrocer](https://freesound.org/people/bbrocer/sounds/382648/)

## Reconstrução

Para refazer a cena sem perder alterações manuais, trabalhe em uma cópia de `Prologo` ao lado da pasta `Art`. A receita abaixo, executada na raiz do projeto, regrava os arquivos de saída e a cena da Unity. Usa o Blender local, g++, libjpeg, OpenMP, FFmpeg, Python 3 com NumPy, OpenCV e Pillow e as fontes Ubuntu instaladas neste computador.

```bash
set -e
B="$PWD/.tools/blender-4.5.7-linux-x64/blender"
A="$PWD/Prologo"
F="$A/Fonte"
M="$(mktemp -d)"
"$B" -b -t 8 --factory-startup --python-exit-code 1 -P "$F/cena.py"
g++ -std=c++17 -O3 -ffast-math -march=native -fopenmp -shared -fPIC "$F/previa.cpp" -o "$M/previa.so" -ljpeg
OPENBLAS_NUM_THREADS=1 "$B" -b -t 7 "$A/Uma-noite-qualquer.blend" --python-exit-code 1 -P "$F/filmar.py" -- "$M" filme 1088 1-1188
python3 "$F/montar.py" "$M/filme"
bash "$F/mixar.sh" "$M"
"$B" -b -t 8 "$A/Uma-noite-qualquer.blend" --python-exit-code 1 -P "$F/jantar.py"
ffmpeg -v error -i "$A/Prologo.mp4" -vn -c:a libvorbis -q:a 5 "$M/ambiente.ogg"
"$B" -b -t 6 "$A/Uma-noite-qualquer.blend" --python-exit-code 1 -P "$F/finalizar.py" -- "$M/ambiente.ogg"
"$B" -b -t 6 "$A/Uma-noite-qualquer.blend" --python-exit-code 1 -P "$F/unity.py"
"$HOME/Unity/Hub/Editor/6000.7.1f1/Editor/Unity" -batchmode -nographics -quit -projectPath "$PWD/UnityPrototype" -executeMethod Cinzas.Prototype.Editor.PrologueBuild.ImportAndBuild -logFile "$M/unity.log"
```
