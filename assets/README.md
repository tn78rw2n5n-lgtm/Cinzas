# Assets

`corpo_humano.json` (1,7 MB de texto) é o corpo humano real do jogo:
base mesh hm08 + morphs macro + rig/pesos do MakeHuman/MPFB2,
**licença CC0 1.0** (domínio público; fonte
github.com/makehumancommunity/mpfb2, src/mpfb/data), convertido da
versão web. Geometria embutida como texto porque o snapshot do GitHub
só aceita UTF-8 — nenhum binário precisou entrar, e o Xogot clona
igual. `scripts/corpo_humano.gd` decodifica e monta cada personagem
(morphs de identidade, roupa/cabelo em camada, LODs).
