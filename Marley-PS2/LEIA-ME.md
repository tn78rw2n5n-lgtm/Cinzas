# Marley • estudo PS2

Abra Marley.blend para girar e editar o personagem. O esqueleto está oculto na vista inicial. No viewport, use Alt + H para revelar o esqueleto e ative as sobreposições pelo ícone de dois círculos no topo da vista 3D.

O arquivo Apresentacao.blend guarda a composição da prévia. A pose nela está congelada. Marley.glb contém apenas o personagem e o esqueleto de 17 ossos. Confira as medidas e a reimportação em Conferencia.json. O rig é básico, sem controle facial ou dos dedos. Não foram criados clipes de animação nem foi feita integração com o jogo.

O bigode fino, a faixa de cavanhaque, os olhos e as sobrancelhas são parte da pintura facial. A camiseta verde-petróleo, o pequeno farol, a calça escura, o relógio e os tênis são propostas de figurino. O detalhe de farol é uma ilustração livre. Para o figurino leve, levei em conta o [clima de Aracaju descrito no anuário municipal](https://transparencia.aracaju.se.gov.br/wp-content/uploads/relatorios_estatisticos/anuario_estatistico/ANUARIO_2024_Ano_Base_2023.pdf#page=17).

Usei como referência visual [Resident Evil 4 para PS2](https://www.mobygames.com/game/16373/resident-evil-4/screenshots/ps2/135710/) e [Resident Evil Outbreak File #2](https://www.evilresource.com/resident-evil-outbreak-file-2). Os mapas e a malha foram feitos para este estudo. A contagem de triângulos é uma escolha artística para o Marley. A prévia foi renderizada no Blender em 640 × 480.

## Fontes

A pasta Fonte inclui o desenho da malha e a pintura procedural no Blender. A estampa de roupa foi criada com o gerador de imagens integrado. O pedido usado está em Fonte/prompt.txt. Os quatro mapas finais estão em Texturas e incorporados ao modelo.

Para repetir a construção no Blender 4.5, faça uma cópia da pasta e rode os scripts abaixo na cópia, a partir dela. Eles regravam os arquivos de mesmo nome.

```bash
blender -b --factory-startup --python-exit-code 1 -P Fonte/modelo.py
blender -b --factory-startup --python-exit-code 1 -P Fonte/entrega.py
blender -b --factory-startup --python-exit-code 1 -P Fonte/verificar.py
```
