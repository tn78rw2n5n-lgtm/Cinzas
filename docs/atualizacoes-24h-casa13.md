# Atualizações 24h — Onda 13 casa/rua/fusão (2026-12-23)

Continuação da onda 12, que registrou que apertar
faixa/margem rende cada vez menos e arrisca pop: esta onda
**não aperta faixa nenhuma**. O ganho vem de fusão: uma
passada pós-otimização (`_fusao_onda13`, depois de
`_otimizacao_onda12`, com as faixas já finais) funde a peça
pequena estática que escapou das fusões anteriores, funde
MultiMesh de mesma malha/material/faixa num lote só e poda
malha vazia. O detalhe novo segue fundido/flat reusando
materiais CC0 já cacheados pelas ondas 6–12 (couro,
mármore, pedra e tijolo; mesmos parâmetros = mesma
instância de material), zero luz nova e nenhum asset novo.
Só `scripts/mundo.gd` + este documento. Roteiro/falas
intactos; âncoras preservadas (spawn `(0, 0.1, -11)`, mesa
`(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`);
continuam exatamente 10 inspecionáveis. Nada foi publicado
por esta frente.

## Lista numerada (só mudança real, verificada)

### Fusão (pós-otimização, contagem do harness)

1. Peça pequena (<2,6 m) estática de superfície única que
   escapou das fusões anteriores fundida por assinatura de
   material (albedo assado em cor de vértice) ou, quando a
   assinatura não cobre, pelo material exato — só emissivo
   opaco nesse caminho, porque alpha mudaria a ordem de
   desenho. Grupo sempre dentro da mesma era, cômodo
   (interior/quintal/mercado) ou célula de 12 m (rua),
   faixa exata, sombra, GI e tangente; grupo mínimo 2
   (como a fusão BW) e teto de 120 mil vértices por grupo.
   Material efetivo inclui override de superfície e
   material da superfície (peça sem override escapava de
   todas as fusões). Resultado medido: **16 peças em 8
   grupos** — o diagnóstico mostrou 230 grupos candidatos,
   222 deles com 1 peça só: o resto já estava fundido ou
   fragmentado por era/cômodo/faixa, e forçar esses grupos
   custaria AABB grande ou pop. A faixa do fundido ganha a
   folga do centroide (mesma regra da fusão BW: 1,5–3 m
   interior, 2–5 m rua) para a peça da borda não sumir
   antes da hora; nada muda de lugar, colisão ou cor.
2. MultiMesh de mesma malha, material, faixa, sombra, GI,
   era e célula de 16 m fundidos num lote só, com as
   instâncias somadas e cores preservadas: **36 lotes em
   11 grupos, 277 instâncias** — MultiMesh visíveis
   129 → 111 (−18 draws) sem mover instância nenhuma.
3. Malha vazia (0 superfícies, sobra das camadas "sempre"
   das ondas anteriores) sem referência podada: **5 nós**
   que não desenhavam nada. A camada da onda 13 já nasce
   sem malha "sempre" vazia.
4. Exclusões da passada iguais às das fusões/ondas 7–12
   mais as referências animadas das ondas 2–13:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados, feixes, inspecionáveis e a praça do farol não
   são tocados. Projetando sombra entre os visíveis segue
   298 e GI ligado segue 262 (igual à base, já contando o
   detalhe novo).
5. Detalhe novo reusa instância de material CC0 cacheada:
   materiais de superfície únicos entre visíveis seguem
   48; os override únicos foram de 436 → 441 (+5: emissivo
   da camada, material das pás da hélice e materiais de
   assinatura dos grupos fundidos; nenhum material CC0
   novo).

### Casa (flat/fundido, rota livre, sem luz nova)

6. Quadro de couro CC0 na parede leste da sala (flat,
   alto, no vão norte do quadro de couro da onda 11) com
   faixa emissiva âmbar; no depois, o mesmo quadro caído.
7. Painel de mármore CC0 na parede oeste do quarto
   superior (flat, entre os painéis de couro/veludo das
   ondas 9–10) com faixa emissiva âmbar.
8. Prateleira de pedra CC0 na cozinha (parede leste, entre
   as prateleiras de mármore/granito, alta sobre a rota)
   com 2 caixas fundidas.
9. Painel de tijolo CC0 na parede leste do hall da escada
   (flat, sul da prateleira de granito da onda 12, alto)
   com faixa emissiva âmbar.
10. Hélice de vento na sacada (entre o catavento e o
    pingente das ondas 9/11, longe da janela ampla)
    girando no plano da fachada (animação medida no QA em
    tempo real, só antes, sem colisão).

### Quintal e rua viva

11. Vaso de pedra CC0 junto ao muro da frente do quintal
    (entre o vaso de deck da onda 9 e o de tijolo da onda
    11, longe do caminho do portão), planta, faixa âmbar
    emissiva e colisão alta — QA empurrou do sul e
    bloqueou na face (z=-4,03); no depois, vaso quebrado.
12. Floreira de mármore CC0 na calçada sul (oeste, fora da
    faixa z=0,9, entre o banco de mármore e a floreira de
    pedra da onda 11), 3 plantas, faixa âmbar emissiva e
    colisão — QA empurrou e bloqueou na face (z=0,86); no
    depois, tombada.
13. Floreira de couro CC0 na calçada norte (oeste, fora da
    faixa z=11,1, entre a floreira de tijolo da onda 11 e
    o banco da calçada norte), 3 plantas, faixa âmbar
    emissiva e colisão — QA empurrou e bloqueou na face
    (z=11,84); no depois, tombada.
14. Detalhe novo em malhas fundidas por era
    (antes/depois/emissivo) sem sombra projetada e com a
    mesma faixa da onda 12 (36/36/62 m); 3 colisões novas
    nomeadas, todas fora das rotas do QA. As calçadas sul
    e norte continuam andáveis de ponta a ponta.
15. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 12, com métricas de mesh/sombra/material/GI/nó/luz/
faixa/margem/LOD/fade/rótulo/áudio/partícula/MultiMesh e
diagnóstico de grupos de fusão), Godot 4.3 headless
`--fixed-fps 60` para física. Cápsula r=0,34 h=1,9,
analógico 0,78, câmera fixa olhando -Z,
`Engine.time_scale=2,5`.

- **Base antes da onda 13** (mesmo harness, código da onda
  12): 14/14 PASS; nós na caixa da casa 1.661, meshes
  visíveis na caixa 336, omnis visíveis 63; mundo: 1.025
  meshes visíveis, 129 MultiMesh visíveis, 298 projetando
  sombra, 436 materiais override únicos, 48 materiais de
  superfície únicos, faixa média 59,3 m, margem média
  2,61 m, GI ligado em 262, 5.147 nós totais, partículas
  vivas visíveis 149, 0 erros de script.
- **QA onda 13: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→
  topo→estar→janela ampla (dist=2,31 m); sacada alcançável
  e grades da frente/oeste/leste segurando; quarto
  superior; mesa bloqueia; quintal alcançável; portão
  fechado bloqueia; garagem até 1,08 m da bancada;
  calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando na face do vaso do quintal
  e das floreiras das calçadas; hélice de vento da sacada
  girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.018
  (−7, já com o detalhe novo fundido), na caixa da casa
  333 (−3), MultiMesh visíveis 111 (−18), instâncias de
  MultiMesh 3.796 (base 3.792; +4 do detalhe novo),
  projetando sombra 298 (igual), materiais de superfície
  únicos 48 (igual), materiais override únicos 441 (+5),
  faixa média 59,7 m (+0,4 m — efeito mecânico de saírem
  meshes de faixa curta da média e da folga de centroide
  dos fundidos; nenhuma faixa foi apertada nem afrouxada
  por peça), margem média 2,64 m (+0,03 m, mesmo efeito),
  `lod_bias` <1 em 410 meshes (base 421; o fundido fica
  com o menor `lod_bias` do grupo), GI ligado 262
  (igual), nós totais 5.127 (−20), omnis visíveis 63
  (zero luz nova), partículas vivas visíveis 149 (igual).
  `montar()` mediu 9,5 s na base e 12,4 s depois na VM sob
  carga variável de outras frentes — número contaminado,
  não é medição do aparelho nem prova de ganho/perda.
- **Diagnóstico que guiou a passada**: 555 meshes visíveis
  pequenos (<2,6 m) na base; agrupando os candidatos da
  fusão por era/cômodo/material/faixa/sombra/GI/tangente
  sobraram 230 grupos, 222 com 1 peça só e 8 com 2 — ou
  seja, a fusão de peça avulsa está perto do teto sem
  forçar AABB grande; o ganho real desta onda veio do
  MultiMesh (−18 draws) e da poda de vazios.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa13/`:
  as 7 vistas rápidas saíram (sala, estar superior, vista
  da janela do café, quintal, rua viva, fachada e calçada
  norte a 854×480, Xvfb/OpenGL3; sala e quintal conferidas
  sem peça nova flutuando). As texturas CC0 não estão no
  repositório de texto, então as capturas da VM usam o
  fallback procedural — não são prova de textura.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes. Ganho de FPS/calor no aparelho não foi medido
  aqui: o que foi medido é contagem de mesh/MultiMesh/nó.
- Fusão de peça avulsa rendeu pouco (16 peças): o mundo já
  estava bem fundido pelas passadas anteriores e os
  grupos restantes são unitários. Apertar a célula ou
  ignorar era/faixa fundiria mais, ao custo de AABB
  grande desenhando cômodo inteiro ou pop de peça — não
  foi feito de propósito.
- MultiMesh fundido tem AABB do lote inteiro (célula de
  16 m): o frustum pode desenhar o lote com poucas
  instâncias na tela. A faixa é a mesma dos lotes
  originais, então nada aparece mais longe; o custo é
  vértice de instância fora da tela dentro da faixa.
- A hélice de vento é geometria simples (4 pás) sem
  reação ao jogador; vaso/floreiras reusam rotinas e
  texturas existentes, sem interação nova.
