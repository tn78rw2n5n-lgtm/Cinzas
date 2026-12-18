# Direção de arte — Cinzas
## Realismo cinematográfico

**Decisão aprovada:** realismo cinematográfico inspirado na linguagem visual de *The Last of Us Part II*. A referência orienta materiais, iluminação, atuação, enquadramento e composição; não significa copiar personagens, modelos proprietários ou assets do jogo de referência.

## Escopo desta reconstrução

A primeira vertical slice fica restrita a:
1. Personagens do prólogo dentro da casa.
2. Sala, cozinha e quarto da casa do Marley.
3. Câmeras e iluminação necessárias para avaliar os dois itens acima.

Não expandir rua, bairro, mercado ou praça nesta etapa. Não reescrever roteiro, diálogos, progressão ou sistemas de gameplay para resolver problemas que são essencialmente visuais.

## Princípios

- **Identidade antes de quantidade:** cada personagem precisa ser reconhecível por silhueta, rosto, cabelo, idade aparente, proporções e roupa.
- **Anatomia coerente:** olhos assentados na órbita, pálpebras envolvendo o globo, boca com volume e abertura realistas, orelhas com forma legível, mãos e dedos proporcionais.
- **Materiais PBR:** pele, cabelo, algodão, jeans, madeira, metal, vidro e cerâmica devem responder de forma diferente à luz. Evitar brilho plástico, cores lavadas e textura procedural repetitiva.
- **Atuação legível:** expressões, direção do olhar, respiração, microgestos, antecipação e acomodação corporal devem funcionar em close e em plano médio.
- **Casa habitada:** móveis com escala correta, tecidos com espessura e pregas, superfícies com desgaste localizado e objetos posicionados de acordo com o uso e a história.
- **Cinematografia:** luz principal suave, rebote controlado, contraste preservando detalhe nas sombras, profundidade de campo usada com parcimônia e câmera sem atravessar paredes ou móveis.
- **Performance real:** o alvo é o iPhone 13 com renderer Mobile. A referência visual é aspiracional; não se promete equivalência técnica com hardware de console.

## Base de personagens e licenças

O projeto já contém `assets/corpo_humano.json`, derivado da malha base MakeHuman/MPFB2 e identificado no inventário atual como CC0 1.0. A primeira decisão não é descartar essa base: é avaliar a qualidade real da malha, do rig, das UVs, dos materiais e da deformação facial antes de trocar a fundação.

MPFB2 é a rota principal para gerar/ajustar personagens humanos CC0 e exportar modelos com rig. As licenças do código-fonte do gerador e dos assets gráficos são distintas; somente os assets e resultados cobertos pela licença CC0 entram no jogo. Qualquer roupa, cabelo, textura ou animação de terceiros precisa de verificação própria.

Um modelo humano CC0 externo pode entrar como comparação técnica, mas não vira personagem definitivo apenas por ser bonito em uma imagem. Deve passar por inspeção de malha, rig, expressões faciais, materiais, peso do arquivo e deformação no Godot.

## Reconstrução da casa

A casa já tem layout, medidas, rotas e cenas de objetos documentados. Preservar essas medidas e pontos de interação. Substituir primeiro os elementos que dominam a imagem:
1. Sofá, mesa de jantar e cadeiras.
2. Armários, bancada, pia e eletrodomésticos.
3. Cama, guarda-roupa, escrivaninha e cortinas.
4. Pequenos objetos narrativos, louças, fotos, livros, tecidos e ferragens.

Poly Haven é a biblioteca prioritária para modelos, materiais PBR e HDRIs CC0. Cada item selecionado deve ter sua página de origem e licença registradas. Não importar um asset apenas por ter licença livre: proporção, estilo, qualidade de textura e custo de renderização também contam.

## Critérios de aprovação

### Personagens
- Silhueta e proporções consistentes com as fichas de identidade.
- Rosto legível em close, sem olhos flutuantes, boca colada ou cabelo em formato de capacete.
- Pele e roupa sem aspecto de plástico ou ruído de trama.
- Testes de piscar, fala, sorriso, tristeza, medo, surpresa e sofrimento.
- Ombros, cotovelos, punhos, dedos, pescoço e quadril sem deformações evidentes nas animações do prólogo.
- Personagens sentados e em pé com pés, mãos e contato com móveis coerentes.

### Casa
- Escala conferida com personagens de 1,58 m a 1,90 m.
- Colisões e rotas preservadas; portas e móveis não bloqueiam a encenação.
- Materiais com mapas PBR coerentes e resolução compatível com a distância da câmera.
- Versões antes/depois da explosão mantêm a mesma arquitetura e mudam apenas os elementos previstos pela narrativa.
- Nenhum móvel flutua, atravessa outro ou perde o ponto de apoio.

### Dispositivo
- Perfis de LOD para close, plano médio e fundo.
- Texturas comprimidas e dimensionadas para o uso real.
- Luzes e sombras dinâmicas limitadas aos elementos que realmente precisam delas.
- Capturas e medição no iPhone 13 antes de aprovar a versão final.

## Ordem de execução

**Fase 1 — auditoria e bancada:** validar a cena isolada `scenes/estudio_casa.tscn`, registrar referências de câmera e separar defeitos de malha, material, rig e iluminação.

**Fase 2 — personagem-piloto:** reconstruir Marley como primeiro padrão de qualidade; só depois aplicar a mesma pipeline ao restante do elenco, preservando identidades e animações.

**Fase 3 — casa-piloto:** substituir um conjunto de alta visibilidade (sala) e validar escala, materiais, colisão e desempenho antes de avançar para cozinha e quarto.

**Fase 4 — integração:** integrar as cenas aprovadas ao prólogo sem alterar falas, tempos ou posições narrativas sem necessidade comprovada.

**Fase 5 — validação:** rodar a cena isolada e o prólogo no Godot/Xogot, comparar capturas equivalentes e corrigir regressões.

## Limites desta etapa

Esta branch registra a direção aprovada e o processo de reconstrução. A criação deste documento não significa que novos modelos já tenham sido importados ou que o resultado tenha sido validado no iPhone. Cada asset e cada mudança de cena será registrada quando realmente entrar no repositório.
