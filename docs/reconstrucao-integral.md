# Reconstrução integral — Cinzas

## Decisão de produção

A reconstrução começa novamente pela qualidade visual, sem apagar o histórico do repositório nem destruir sistemas que já funcionam. A campanha e o roteiro continuam como referência de comportamento; cenas, modelos, materiais, animações e encenação serão refeitos e aprovados em bancadas isoladas antes da integração.

**Alvo:** Godot 4.3, renderer Mobile, iPhone 13, paisagem 1280×720.

## Marley — visual aprovado

- Altura de referência: 1,90 m.
- Roupa: polo preta fosca, gola e carcela curtas; bermuda jeans azul com barra visível, costuras e bolsos; calçado coerente com a cena.
- A polo precisa ter gola construída como volume, não apenas uma camisa escura com botões.
- A bermuda precisa terminar na metade da coxa, com barra e costura reais. A solução temporária de cor abaixo da barra serve apenas para inspeção inicial; não é aprovação de modelagem final.
- Rosto completo: crânio, mandíbula, orelhas, olhos com pálpebras, sobrancelhas, nariz, lábios, dentes quando visíveis e cabelo com mechas/silhueta natural.
- Rig corporal e facial separados em testes; nenhuma deformação será considerada pronta sem inspeção de close e movimento.

## Ordem obrigatória

1. **Personagem-piloto:** validar escala, anatomia, roupa, rig, expressões, mãos e deformações.
2. **Casa-base:** bloquear arquitetura, medidas, portas, janelas, circulação, móveis e pontos de contato; depois materiais PBR, objetos e iluminação.
3. **Atuação:** construir ciclos de respiração, olhar, piscar, fala, transferência de peso, gestos e ações do prólogo com transições contínuas.
4. **Cutscene inicial:** storyboard por plano, câmera, duração, blocking, atuação, som e transição para controle do jogador.
5. **Integração:** substituir os elementos antigos por partes aprovadas, sem alterar diálogos, escolhas, progressão ou lógica por conveniência.
6. **Validação:** importar e executar no Godot/Xogot; testar no iPhone 13, registrar falhas e corrigir antes de avançar.

## Regras de qualidade

- Não chamar de realista uma peça que seja apenas uma primitiva sem acabamento.
- Não usar cor para fingir geometria: golas, barras, bolsos, costuras e dobras importantes precisam de volume ou textura adequada.
- Não usar movimento senoidal genérico como substituto de atuação.
- Cada ação precisa de antecipação, contato, peso, recuperação e variação orgânica.
- Close facial exige olhos que acompanhem o alvo, pálpebras, piscada, boca articulada e expressão coerente.
- O cenário deve sustentar a atuação: pés apoiados, mãos alcançando objetos, móveis sem interpenetração e câmera sem atravessar paredes.
- Manter orçamento de polígonos, materiais, luzes e sombras compatível com o iPhone 13; medir no aparelho, não presumir desempenho.

## Estado desta primeira rodada

Foi iniciado um perfil visual separado para o Marley no estúdio: camisa preta, cor azul de jeans, carcela de botões e opção de bermuda. A implementação atual ainda usa a camada de roupa procedural existente; a cor de pele abaixo da barra é uma aproximação temporária, não uma bermuda modelada. A gola polo, os volumes reais da bermuda, o rig definitivo e a cutscene nova continuam pendentes e serão construídos como geometria/animação real. A cena ainda precisa ser executada no Godot para validar sintaxe, aparência e deformação.


## Estado da segunda rodada — lookdev do figurino

- A opção `polo` foi separada de `botoes`: a polo usa carcela curta com dois pontos de botão e uma leitura inicial das pontas da gola, enquanto camisas comuns preservam a lógica antiga.
- A bermuda recebeu linha de barra, pesponto e variação tonal inspirada em denim.
- A bancada abre agora em corpo inteiro para que o figurino seja o primeiro elemento avaliado; o close facial continua disponível no inspetor.
- O perfil de Marley ativa explicitamente `polo=true`.

**Limite ainda aberto:** a camada procedural continua sendo uma superfície derivada da malha corporal. A gola ainda não tem volume de malha separado. Não houve execução no Godot nesta rodada, portanto a sintaxe e o resultado visual precisam de validação no editor. A próxima etapa técnica é construir gola/carcela com volume e revisar deformações nos ossos do quadril, tronco e ombros.


## Estado da terceira rodada — recorte geométrico inicial da bermuda

- A malha da camada de calça agora descarta triângulos abaixo da linha de barra configurada em 42,5% da altura do personagem quando a opção bermuda está ativa; a perna do corpo volta a ser exibida como pele nessa região.
- A máscara que pinta o corpo sob a roupa também respeita a opção de bermuda, evitando que a perna continue marcada como tecido azul depois do recorte.
- Para a opção de bermuda, a malha corporal usa novamente os triângulos completos em vez da versão otimizada que remove áreas normalmente cobertas por calça; isso permite renderizar a pele das pernas abaixo da barra, com custo adicional de geometria apenas nesse perfil.
- O identificador do cache de pintura inclui o tipo de peça, para não reutilizar a máscara de bermuda em personagens com calça comprida.
- Triângulos que atravessam a linha da barra são mantidos nesta etapa para reduzir o risco de buracos. Isso significa que o contorno ainda segue a tesselação original e pode ficar irregular; a barra contínua, o acabamento e a geometria independente continuam pendentes.

**Validação:** alteração confirmada em commit no GitHub. Não foi possível executar a cena no Godot/Xogot nesta rodada; portanto, ainda não afirmo que o recorte esteja visualmente aprovado ou livre de falhas de parsing/deformação.


## Estado da quarta rodada — gola polo em malha skinned

- A camada da camisa agora recebe dois painéis de gola como geometria adicional, em vez de depender apenas das pontas desenhadas por cor na superfície.
- Os painéis têm frente, verso e bordas laterais finas; os novos vértices herdam os quatro pesos de skinning do vértice original mais próximo para acompanhar o tronco.
- A carcela e os botões ainda são leitura de superfície, e a gola é uma primeira peça geométrica simples, não um molde de alfaiataria final. O caimento precisa ser avaliado em close e durante rotação/inclinação do tronco.

**Validação:** código gravado no GitHub; sem execução no Godot/Xogot nesta rodada. Não há aprovação visual nem medição de desempenho no iPhone 13.


- Os detalhes geométricos da gola e dos botões foram ampliados em commits posteriores desta rodada. Ainda não há validação visual no editor, e a distribuição dos pesos herdados do vértice mais próximo precisa ser observada em movimento.

## Estado da quinta rodada — integridade de malha e lookdev

- O recorte da barra da bermuda agora reutiliza a mesma interseção geométrica para cada aresta compartilhada entre triângulos. Isso evita vértices duplicados no mesmo ponto, microfendas e falsas bordas internas na bainha.
- Foi adicionada uma validação de desenvolvimento antes de criar o `ArrayMesh`: confere alinhamento dos atributos por vértice, índices, quatro influências de skinning e soma dos pesos. Ela só roda em build de debug; não acrescenta essa varredura ao build final.
- A bancada recebeu ambiente e luz principal controlados para facilitar a inspeção de volume do rosto e do figurino.

**Validação pendente:** os avisos da nova verificação só poderão ser avaliados ao executar a cena no Godot. Não houve compilação nem teste visual nesta rodada. A iluminação também precisa ser ajustada a partir de uma captura real do editor, não presumida como definitiva.
