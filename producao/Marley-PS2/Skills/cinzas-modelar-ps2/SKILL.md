---
name: cinzas-modelar-ps2
description: Modelar personagens originais de Cinzas no Blender com a linguagem visual de survival horror de PS2. Use para criar ou revisar malha, anatomia, roupa, cabelo e pintura de personagens desse projeto.
---
Trabalhe numa pasta de arte independente. Abra os arquivos com o Blender local em .tools/blender-4.5.7-linux-x64/blender, ou um Blender compatível. Inspecione a cena com bpy. Use os modelos de jogos da época apenas para comparar o nível de simplificação e a leitura na tela. Para Cinzas, a orientação do autor é criar os personagens do zero e deixar os assets do Godot fora desse processo.

Use a ficha escrita de cada personagem. O Marley mede 1,90 m, tem porte atlético enxuto, pele morena clara, olhos castanho-esverdeados, sobrancelhas grossas, lábios cheios, bigode fino e cavanhaque em faixa no queixo. Mantenha as bochechas limpas. Desenhe a franja irregular em mechas grandes, com cabelo preto ondulado curto nas laterais e orelhas visíveis. Considere o contexto de Aracaju ao propor figurinos e pesquise referências locais para mudanças ligadas à cidade.

O modelo de referência deste projeto tem cerca de seis mil triângulos e mapas difusos de 128 a 512 px. Esses números orientam o detalhamento. Priorize silhueta, olhos e cabelo, deixando costuras, desgaste e pregas menores na pintura. Mantenha a densidade de malha nas juntas. Renderize a 640 × 480 para escolher o detalhe que ainda aparece durante o jogo.

Em Marley-PS2/Fonte, modelo.py constrói a cena, pintura.py define as pinturas procedurais e entrega.py gera a apresentação e exporta o GLB. Esses scripts escrevem na pasta que contém Fonte. Trabalhe numa cópia versionada quando houver edições manuais. Guarde os originais, os arquivos editáveis e as prévias. Para a rodada de aprovação do Marley, mostre primeiro o modelo e aguarde o autor antes de tocar no jogo.
