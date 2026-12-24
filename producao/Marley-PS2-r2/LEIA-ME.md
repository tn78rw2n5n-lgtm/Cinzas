# Marley PS2 • revisão dos braços

Abra Teste-de-flexao.blend no Blender e pressione Espaço para ver a flexão dos cotovelos. A cena abre no quadro 46 com o antebraço aproximadamente horizontal. O quadro 1 mostra a pose de repouso da malha. A prévia Flexao.gif mostra o mesmo teste a 12 quadros por segundo.

Marley.blend contém o personagem editável com os 17 ossos. Marley.glb leva a malha, o esqueleto e as texturas. A ação de teste fica somente no arquivo separado. Apresentacao.blend é uma cena estática para comparar o rosto e o corpo em 640 × 480.

## O que mudou

- Corrigido o sentido da rotação dos dois antebraços na pose de apresentação. Na versão anterior, a rotação do antebraço direito isolada deslocava o punho para trás.
- Refeito o contorno do cotovelo, com mais seções de malha na dobra e relevo diferente nas faces interna e externa. Ajustado o volume do antebraço em direção ao punho, incluindo a transição para a palma, as bases dos dedos, o relógio e o encontro do braço com a manga.
- Redistribuído o peso dos ossos entre o braço e o antebraço. A cor da dobra acompanha sua posição pela coordenada UV. As imagens Antes.png e Bracos.png usam as mesmas poses de teste.

## Conferência

Flexao.json registra 20 amostras bilaterais, com rotação adicional de 0 a 95 graus em relação ao repouso. A inclinação do antebraço no perfil inclui a inclinação inicial. O teste de cruzamentos usa os triângulos não adjacentes da região do cotovelo. As mãos têm dedos fixos e não há simulação de pronação independente. Nenhuma modificação foi aplicada ao jogo.

Conferencia.json registra os resultados de exportação e reimportação do GLB. A malha tem 6.484 triângulos. As quatro imagens estão incorporadas ao modelo.

## Reconstrução opcional

O conteúdo de Fonte é mantido com o modelo. Rode os scripts abaixo apenas numa cópia da pasta para preservar edições manuais. O último usa FFmpeg para gerar o GIF. A versão anterior fica em Marley-PS2 e só é lida ao chamar cotovelos.py com o argumento adicional -- --antes.

```bash
for etapa in modelo cotovelos teste_flexao entrega verificar previa_flexao
do
  blender -b --factory-startup --python-exit-code 1 -P "Fonte/$etapa.py" || break
done
```
