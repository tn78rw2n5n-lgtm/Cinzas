# Marquise

Mãe de Marley. A ficha de Cinzas descreve uma mulher de 1,58 m com rosto redondo, pele clara rosada, olhos claros e porte levemente acima do peso. O corpo segue a versão com o tronco e os membros mais finos. O cabelo castanho-avermelhado cai pelas costas em ondas. A blusa verde-azulada traz uma estampa floral miúda. Para completar a roupa, escolhi jeans escuro e calçado marrom.

## Arquivos

- `Marquise.blend` abre de corpo inteiro em vista ortográfica livre, com materiais incorporados. No Blender 4.5.7 LTS, pressione **Z** e escolha **Renderizado** para ver as três luzes do estúdio.
- `Marquise.glb` inclui 3.998 triângulos, 54 ossos, 66 chaves de forma e 16 imagens incorporadas. As cinco peças do corpo e da roupa ocupam 3.514 triângulos. O cabelo usa 484 triângulos e um material com recorte alfa nos dois lados.
- `Previa` contém vistas geradas pela reimportação do GLB. Braços abaixados e gestos são poses temporárias. A personagem fica em pose A nos arquivos. A imagem `comparacao.png` documenta o ajuste anterior das proporções do corpo. Em `comparacao_rosto.png`, o rosto anterior aparece à esquerda e o atual à direita.
- `Conferencia.json` registra as verificações no Blender e no GLB reaberto. A verificação inclui a deformação do braço e a passagem das mechas junto ao rosto e à blusa em cinco posições. O cabelo acompanha os ossos da cabeça, do pescoço e da coluna. Poses extremas podem exigir ajustes de peso.

## Cabelo

Em `Previa/comparacao_cabelo.png`, a versão anterior está à esquerda e a nova à direita. A revisão manteve a risca lateral e o comprimento. As duas mechas sobre os ombros agora usam mais segmentos ao longo da curva. O atlas `Fonte/Mapas/Ondas.png` suaviza a raiz e varia a espessura dos fios nas pontas. A geometria fica em `Fonte/cabelo.py` e o desenho das mechas em `Fonte/fios.py`. A vista das costas está em `Previa/torso_154.png`.

## Ajuste do rosto

Selecione a malha `npc_hmn_01m_head2_lod0` e abra as chaves de forma em **Dados do objeto**. Os três controles novos podem ser ajustados de forma independente. Cada um aceita valores de 0 a 1.

- `Marquise_Contorno` suaviza a mandíbula e modela o nariz, o queixo, as maçãs e os lábios. A versão atual afina as maçãs abaixo das pálpebras e reduz a altura e a projeção do lábio superior. A textura acompanha esse contorno no valor 1.
- `Marquise_Olhar` ajusta a abertura, a posição e a profundidade das pálpebras. O valor 1 corresponde ao olhar revisado.
- `Marquise_Sorriso` eleva os cantos da boca e as bochechas. O valor inicial é 0,79. Em 0, a expressão volta ao repouso da base.

O material difuso `Marquise_Rosto.png` incorpora o desenho das sobrancelhas, cílios, íris e lábios. O albedo anterior continua em `Fonte/Mapas` como entrada para gerar a textura. As íris verdes acompanham a cabeça e têm direção fixa. O script `cor_rosto.py` usa a posição dos triângulos na vista frontal para compensar a distorção da textura nas pupilas. Se alterar as proporções da região dos olhos, confira o alinhamento de frente e em três quartos.

Em `Previa/comparacao_rosto.png`, compare o contorno dos lábios de frente sob a mesma luz. As vistas aproximadas estão em `Previa/labios_frente.png` e `Previa/labios_perfil.png`. As comparações anteriores ficam em `Previa/comparacao_macas.png` e `Previa/comparacao_olhar.png`. A revisão foi conferida com a expressão salva e as poses de teste. As prévias não avaliam fala nem animação facial.

## Origem e reconstrução

O pacote gratuito autorizado [NPC Casual Set 00](https://assetstore.unity.com/packages/3d/characters/humanoids/humans/npc-casual-set-00-326131) forneceu a topologia de base, os materiais de origem e o esqueleto. O pacote contém um corpo masculino. Para a Marquise foram remodelados a silhueta, as proporções faciais, a posição das articulações e o caimento da roupa. A malha e a textura das mechas foram criadas para ela.

Para abrir e editar o modelo pronto, basta o Blender. Para reconstruí-lo, use Python 3 com NumPy e OpenCV e o Blender 4.5.7 LTS. Defina a variável `NPC` com o caminho de `Assets/npc_casual_set_00` do pacote extraído. Execute na raiz do repositório. A saída vai para uma pasta temporária nova.

```bash
set -e
test -d "$NPC/Mesh"
test -d "$NPC/Textures"
B=.tools/blender-4.5.7-linux-x64/blender
F=Art/Marquise/Fonte
tmp=$(mktemp -d)
echo "$tmp"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/marquise.py" -- "$NPC" "$tmp" "$tmp" superficies
python3 "$F/canais.py" "$NPC" "$tmp/Mapas" "$tmp"
python3 "$F/fios.py" "$tmp/Mapas"
python3 "$F/cor_rosto.py" "$tmp/Mapas" "$tmp/Mapas"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/marquise.py" -- "$NPC" "$tmp/Mapas" "$tmp" glb
"$B" -b --factory-startup --python-exit-code 1 -P "$F/conferir.py" -- "$tmp"
"$B" -b --factory-startup --python-exit-code 1 -P "$F/previa.py" -- "$tmp/Previa" "$tmp/Marquise.glb" marquise_15 campo_-15 campo_0 campo_72 jogo_0 jogo_90 jogo_180 gesto_24 rosto_0 rosto_90 detalhe_15 torso_154 corpo_0 retrato_-22 pose_24
```
