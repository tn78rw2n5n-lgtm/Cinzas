# Cinzas — 50 melhorias profundas para a casa

Esta revisão prioriza circulação, leitura visual e coerência entre a geometria, as colisões, as câmeras e os personagens. A lista separa o que foi implementado no código nesta rodada do que fica como próxima etapa. A validação automática não substitui a inspeção visual no iPhone.

## Implementadas nesta rodada

1. **Separação entre os ambientes:** a sala foi deslocada 1,76 m para deixar de ficar praticamente colada à copa.
2. **Passagem de ligação:** foi criado um corredor de 1,30 m entre os dois ambientes.
3. **Vão alinhado na copa:** a passagem preserva o acesso existente na divisória.
4. **Segundo vão:** a entrada da sala foi reconstruída alinhada ao corredor, evitando uma parede fechada no fim da passagem.
5. **Paredes laterais do corredor:** a ligação ganhou limites físicos e visuais próprios.
6. **Paredes laterais da sala:** foram reconstruídas para acompanhar a nova posição.
7. **Parede de fundo reposicionada:** o fechamento do ambiente acompanha o novo comprimento da casa.
8. **Verga da entrada:** o vão mantém uma estrutura superior em vez de parecer um corte improvisado.
9. **Batentes internos:** acabamento discreto de madeira marca a transição sem acrescentar móveis.
10. **Extensão do piso:** a área construída acompanha o novo limite da sala.
11. **Extensão do teto:** o teto cobre a área ampliada e evita um trecho visualmente descoberto.
12. **Limites externos de colisão:** piso, teto e paredes foram redimensionados para o novo comprimento.
13. **Colisão do corredor:** o jogador não atravessa as paredes laterais da passagem.
14. **Colisão da entrada da sala:** a abertura permite passagem, mas mantém os segmentos sólidos da parede.
15. **Estante reposicionada:** o volume de colisão da estante acompanha o móvel real.
16. **Televisão reposicionada:** a colisão da TV acompanha o novo local do conjunto.
17. **Sofá reposicionado:** a colisão do sofá acompanha a sala deslocada.
18. **Mesas laterais reposicionadas:** os volumes de colisão acompanham os criados-mudos.
19. **Menos obstáculos na copa:** o aparador deixou de bloquear a circulação por colisão.
20. **Menos plantas repetidas:** plantas decorativas redundantes da sala são ocultadas sem apagar o cenário inteiro.
21. **Menos pequenos enfeites:** três peças pequenas do móvel da TV deixam de competir com o televisor e com o farol.
22. **Objeto narrativo preservado:** o farol continua presente como elemento importante da cena.
23. **Câmeras do sofá ajustadas:** os planos dirigidos da sala recebem o mesmo deslocamento da arquitetura.
24. **Animação de Marley alinhada:** as chaves de posição do trecho do sofá são corrigidas em runtime para acompanhar o novo espaço.
25. **Câmeras da conversa ajustadas:** os enquadramentos da conversa no sofá acompanham a nova posição.
26. **Entrada da Marquise ajustada:** o percurso da personagem acompanha o novo espaço da sala.
27. **Tapete ajustado:** a função de altura do tapete acompanha a nova posição do sofá.
28. **Interação com o farol ajustada:** a área de proximidade foi deslocada junto com o objeto.
29. **Interação com o sofá ajustada:** o gatilho de interação acompanha o novo espaço.
30. **Ponto inicial da exploração ajustado:** Marley começa na posição correta da sala ampliada.
31. **Luz do corredor:** a passagem recebe uma luz quente e mais contida para guiar o olhar.
32. **Luz da sala:** as luzes de TV, abajur e pendente foram reposicionadas e suavizadas.
33. **Teste de circulação atualizado:** o percurso de QA atravessa a nova passagem e alcança os dois ambientes.
34. **Teste de arquitetura atualizado:** o QA confere a substituição da estrutura antiga e a presença da nova arquitetura.
35. **Teste de redução visual atualizado:** o QA verifica que pelo menos um elemento redundante foi retirado.
36. **CI ampliado:** o workflow passa a executar também o teste de percurso da casa em modo headless.

## Próximas melhorias — próximas etapas

37. **Porta funcional:** adicionar folha, dobradiças e abertura com animação suave.
38. **Maçaneta interativa:** permitir uma interação física com o puxador.
39. **Passos por superfície:** variar o som de passos entre madeira, cerâmica e tapete.
40. **Reverberação por cômodo:** diferenciar acusticamente copa, corredor e sala.
41. **Transição sonora:** suavizar a mudança do ambiente sonoro ao atravessar o corredor.
42. **Poeira volumétrica:** partículas discretas visíveis apenas nos feixes de luz.
43. **Luz natural controlada:** reforçar a entrada de luz pelas janelas sem estourar a exposição.
44. **Sombras móveis otimizadas:** reduzir custo de sombras em objetos pequenos no iPhone.
45. **LOD de mobiliário:** reduzir detalhes de objetos distantes sem alterar a silhueta.
46. **Oclusão por cômodo:** evitar renderizar detalhes fora do campo de visão quando o jogador muda de ambiente.
47. **Configuração de mobiliário:** centralizar posições e dimensões dos móveis em dados editáveis.
48. **Validador de folgas:** detectar móveis que invadam a faixa mínima de circulação.
49. **Colisão inteligente da câmera:** impedir que a câmera atravesse paredes e móveis.
50. **Perfil de desempenho móvel:** medir tempo de quadro, memória e custo de renderização em dispositivo real.

## Critério de aceite

A casa só deve ser considerada visualmente aprovada depois de abrir `res://scenes/casa.tscn` no Godot e conferir a passagem, a sala, o sofá, a TV e os enquadramentos em uma tela de iPhone. O CI verifica estrutura, scripts, colisões e percurso; ele não comprova sozinho a qualidade visual final.
