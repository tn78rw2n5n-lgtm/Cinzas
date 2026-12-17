# Personagens — identidades, LOD e limites (Frente E, Operação Marley)

Corpo MakeHuman/MPFB2 CC0 embutido (`assets/corpo_humano.json`), montado
por `scripts/corpo_humano.gd` (fábrica estática) com materiais de
`scripts/tecido.gd` (roupa/cabelo/pele em shader, movimento de tecido
no vertex shader). Referências fotográficas do usuário entram como
**forma e cor** — nunca foto como textura, sem boné, sem logo.

## Identidade: opção explícita ou inferência

`montar(opcoes)` aceita `"identidade"` (`marley`, `amaric`, `marquise`,
`josias`, `kaick`, `vizinha`, `contaminado`). Quem chama nem sempre
passa (gameplay/mundo montam por opções), então sem a opção o elenco é
reconhecido pela combinação que só ele tem (ex.: óculos+cacheado+
cavanhaque = Kaick; barba+grisalho+idade ≥ 0,85 = Josias; feminino+
comprido+estampa+baixinha = Marquise). Vizinho/sobrevivente genérico
não casa com nenhuma regra e segue com as opções recebidas. A
identidade corrige pele/cabelo/olhos/camisa que vinham genéricos ou
errados nas opções — sem exigir mudança fora de `corpo_humano.gd`.
Recomendação p/ integração futura: passar `"identidade"` explícito nos
atores nomeados e aposentar a inferência.

| Personagem | Referência aplicada |
|---|---|
| Marley (1,90 m) | pele morena clara, olhos castanho-esverdeados, sobrancelha grossa (pintada com pluma + volume fino), lábio cheio, bigode fino, cavanhaque em faixa no queixo com bochecha limpa, cabelo preto ondulado com franja irregular e laterais curtas (orelha aparente), atlético enxuto |
| Amaric (1,88 m) | moreno escuro quente, cabelo preto curto **cacheado** com volume, barba cheia com **grisalho forte no queixo/laterais baixas** e bigode escuro, robusto/acima do peso, sem chapéu, camisa marrom legível |
| Marquise (1,58 m) | pele clara rosada, cabelo **castanho escuro avermelhado** comprido ondulado descendo pelas costas por fora da camisa, rosto redondo, olhos claros, sobrancelha fina castanha, lábio rosado, um pouco acima do peso, blusa verde-azulada com estampa miúda (nunca cor de pele) |
| Josias (1,70 m) | idoso magro, pele **clara bronzeada**, cabelo grisalho **fino** (gap menor, entradas), barba grisalha curta e escura o bastante p/ não virar máscara, postura curvada via opção, camisa de botões, sem boné |
| Kaick (1,75 m) | moreno de pele clara, cacheado curto com volume, óculos (aro/lente/haste/ponte), cavanhaque |
| Vizinha (Marta) | castanho já grisalhando preso em coque, camisa rosa queimado (não gira mais p/ verde-água) |
| Contaminado | pálido doente dessaturado (não verde-zumbi), manchas contidas sem buraco preto, magro/curvado via opção |
| Sobreviventes/vizinhos | opções de quem chama, com os consertos gerais abaixo (trama, borda de cabelo, olhos, camisa cor de pele) |

## Problemas dos prints e o que foi feito

- **Cabelo capacete/fragmentado**: borda sem recorte em scallop
  (força da onda de borda 0,15→0,07), mistura com a pele só no fio da
  borda (`pow(peso,3)`), franja do Marley mais regular, fios soltos
  contidos (comprido 24→14, mais curtos), cacheado com volume
  (gap 1,08→1,22), grisalho fino (gap 0,74→0,62), shader de cabelo com
  menos brilho de calota (ALBEDO 1,26→1,12, sheen pela metade).
- **Cabelo comprido dentro da camisa**: a camada `long` nasce colada
  nas costas (z ≥ −6 cm) e ficava dentro da camisa — Marquise lia
  cabelo curto e costas nuas. Agora desce por fora, afastando ao descer.
- **Rosto áspero/sujo**: deslocamento fino do LOD perto contido
  (poro/arco/mandíbula), pele dessaturada no shader e na cor base
  (menos laranja sob luz quente), poro/relevo do shader de pele pela
  metade, fresnel quente contido.
- **Olhos fora da órbita (Amaric)**: o morph de peso sobe a face mais
  do que a correção antiga do landmark (globos ~2 cm abaixo da órbita
  no close). Correção por volume 0,055→0,13; globo recuado e menor,
  íris maior, esclera contida, pálpebra cobrindo o topo.
- **Sobrancelha**: peça 3D enterrava o meio na testa curva (sobravam
  dois pontos pretos) — agora pintada na pele com pluma seguindo a
  testa + peça fina só de volume.
- **Cavanhaque/barba mancha**: centro definido, pluma só na borda
  (mistura 0,38 fixa → `0,08 + pow(peso,2,5)·0,62`), cavanhaque mais
  fino (gap 0,62→0,50), boca livre com recuo maior.
- **Roupa trama de rede**: a UV é o corpo inteiro em 0..1, mas quem
  chama passava `escala_trama 680` / `escala_fio 460–620` (fio de
  ~2 mm que aliasa a 2 m). `tecido.gd` remapeia p/ a faixa que a UV
  sustenta (trama ≤ 240, fio ≤ 210) sem mudar a API; amplitude/relevo
  da trama e contraste de costura/cava/pala contidos, fade por
  `fwidth` mais cedo. Roupa em camada com movimento segue no vertex
  shader (vento/inércia/mola de impulso, clamp anti-atravessar pele).
- **Camisa girando de matiz**: o anti-cor-de-pele (distância < 0,34)
  transformava a camisa rosa da Marta em verde-água e a marrom do
  Amaric em petróleo. Agora só gira genérico realmente cor de pele
  (distância < 0,15 e mesmo matiz), e identidade curada nunca gira.
- **Sombra serrilhada no pescoço**: proxy de sombra inflado 3 mm
  (menos acne sem custo de triângulo).

## Triângulos por personagem × LOD (medido, harness headless)

Qualidade percebida acima de contagem: o LOD perto subdivide só onde
o olho vai (cabeça/mãos, frente/topo do cabelo, centro da barba);
roupa e nuca ficam na malha base com detalhe de material/cor.

| Personagem | perto | médio | longe | sombra (proxy) |
|---|---:|---:|---:|---:|
| Marley | 76.059 | 39.435 | 4.450 | 4.122 |
| Amaric | 77.410 | 40.147 | 4.450 | 4.164 |
| Marquise | 78.268 | 40.027 | 4.450 | 4.956 |
| Josias | 77.068 | 40.087 | 4.450 | 4.104 |
| Kaick | 77.651 | 40.601 | 5.126 | 4.164 |
| Vizinha (Marta) | 75.855 | 39.424 | 4.594 | 4.541 |
| Contaminado | 75.004 | 39.193 | 4.450 | 4.122 |
| Sobrevivente (amostra) | 74.941 | 39.193 | 4.450 | 4.122 |
| Vizinha de coque (amostra) | 75.873 | 39.424 | 4.594 | 4.541 |
| Vizinho (amostra) | 75.025 | 39.193 | 4.450 | 4.122 |

Antes desta rodada o perto era 76–80 mil (cabelo/barba subdivididos
inteiros); a subdivisão seletiva tirou 1,1–2,7 mil por personagem sem
perder a frente. Médio ~40 mil é a malha completa; longe ~4,5 mil com
zonas pintadas. Cache de montagem por identidade+LOD com teto de
1,1 M tris e LRU (acerto pula morphs/normais/construção).

## Limites honestos

- Não é escultura AAA de estúdio: sem hair cards com alpha, sem SSS
  real (fresnel quente aproximado), sem blendshapes de expressão —
  rosto ganha por forma/cor/peças, não por textura fotográfica.
- Montagem fria custa ~0,65–1,1 s por identidade+LOD na VM de
  desenvolvimento (CPU compartilhada); no iPhone 13 tende a ser menos,
  mas troca de LOD/era continua dependendo do cache p/ não travar.
- Kaick ainda não é instanciado em cena pelo gameplay (só placeholder
  nos bastidores do capítulo 1); a identidade está pronta p/ quando
  entrar — opções esperadas: 1,75 m, cacheado, óculos, cavanhaque.
- Veredito final é do aparelho: capturas Xvfb (llvmpipe) validam
  forma/cor/identidade, não FPS/calor nem a luz exata do Xogot.
