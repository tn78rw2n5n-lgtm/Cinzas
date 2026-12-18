# Estúdio da casa e dos personagens

A cena `scenes/estudio_casa.tscn` é uma cena de trabalho isolada. Ela monta a casa do Marley sem montar rua, mercado ou bairro, instancia o ator de referência e usa luzes de inspeção sem sombras dinâmicas.

## Como abrir

1. Atualize o projeto na branch `realismo-cinematografico-cc0`.
2. Abra `scenes/estudio_casa.tscn` no Godot/Xogot.
3. Execute a cena atual.
4. No inspetor do nó raiz, altere `enquadramento` entre `ROSTO` e `CORPO`.
5. Selecione `era_visual` no nó MarleyEstudio: `antes` mostra a aparência limpa do jantar; `depois` mostra a versão com sujeira/fuligem.
6. Selecione `lod_visual`: `perto` para inspeção facial; `medio` para avaliar o custo e a leitura em distância de jogo.

## O que observar

- A sequência automática do Marley passa por neutro, surpresa, medo, tristeza, raiva e sofrimento.
- Durante algumas etapas, a boca acompanha a fala procedural; o olhar muda de alvo.
- Dor, cansaço e postura são misturados às expressões para evitar que a emoção fique restrita à face.
- O rosto usa o modelo humano de `corpo_humano.gd`, com olhos, pálpebras, sobrancelhas, orelhas e peças de lábios já existentes no sistema.
- `exibir_luzes_de_estudio` permite comparar o ator com e sem o rig de inspeção.

## Limites desta cena

Esta é uma bancada de revisão, não uma alteração do prólogo nem uma substituição do personagem usado pela campanha. A montagem completa do mundo continua como padrão. O modo isolado é ativado apenas por `modo_foco_casa`.

A cena e os scripts estão no GitHub, mas precisam ser executados no Godot para validar compilação, enquadramento real e desempenho no iPhone 13. A malha de LOD `perto` é deliberadamente pesada e deve ser usada somente para inspeção de um personagem próximo.


## Roupa aprovada do Marley — reconstrução

A roupa-piloto é polo preta fosca e bermuda jeans azul. A bancada usa `roupa_override=true`, `bermuda=true` e `botoes=true` para impedir que a identidade do elenco sobrescreva as cores escolhidas. A camada de bermuda atual é somente uma prévia de cor: o corte real da malha, a gola polo em volume, a carcela, os bolsos e as costuras precisam ser modelados como geometria/UV antes da aprovação final. Não confundir a prévia com asset final.
