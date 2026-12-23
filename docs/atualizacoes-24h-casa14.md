# Atualizações 24h — Onda 14 casa/rua/fusão (2026-12-23)

Continuação da onda 13, que fundiu a peça pequena (<2,6 m)
escapada e o MultiMesh em célula de 16 m: esta onda também
**não aperta faixa nenhuma**. O diagnóstico da base mediu
onde ainda havia duplicação/fusão real: material e forma de
colisão duplicados com parâmetros idênticos, peça plana
grande (2,6–8 m) fora do teto de tamanho da fusão anterior,
MultiMesh iguais separados só pela fronteira da célula de
16 m e Node3D folha auto-nomeado vazio (pai cuja peça
fundiu). Uma passada pós-fusão (`_fusao_onda14`, depois de
`_fusao_onda13`, com as faixas já finais) trata os cinco.
O detalhe novo segue fundido/flat reusando materiais CC0 já
cacheados pelas ondas 6–12 (veludo, granito, deck e jeans;
mesmos parâmetros = mesma instância de material), zero luz
nova e nenhum asset novo. Só `scripts/mundo.gd` + este
documento. Roteiro/falas intactos; âncoras preservadas
(spawn `(0, 0.1, -11)`, mesa `(3.1, 0, -13.4)`, janela
ampla `(1.4, 4.7, -7)`); continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.

**Contagem explícita: 15 itens** (5 de fusão/dedupe/poda,
4 de casa, 3 de quintal/rua, 3 de fechamento/QA abaixo —
só mudança real, verificada no harness).

## Lista numerada (só mudança real, verificada)

### Fusão/dedupe/poda (pós-fusão da onda 13, contagem do harness)

1. Material `StandardMaterial3D` duplicado (todas as
   propriedades de armazenamento iguais, recurso/textura
   aninhados idênticos por instância, sem meta) trocado por
   uma instância canônica só no override e no override de
   superfície: **35 trocas, 35 instâncias eliminadas**.
   Material referenciado (ondas 2–14, água/TV/vela, cache
   CC0 — coletado recursivamente de arrays/dicionários
   aninhados) e peça de personagem/inspecionável/feixe não
   entram; meta de fusão (`otim_isento`/`nao_fundir`) não
   bloqueia, porque trocar recurso idêntico não muda o
   desenho. Materiais override únicos entre visíveis
   441 → 437 e override de superfície únicos 81 → 65
   (já contando o detalhe novo).
2. Forma de colisão duplicada (mesma classe e parâmetros —
   tamanho, margem, bias) trocada por um recurso canônico
   só: **218 trocas, 218 instâncias eliminadas** de 939
   instâncias distintas na base (diagnóstico: 269
   excedentes no total; o resto é de peça
   referenciada/personagem/inspecionável, fora de
   propósito). Colisão idêntica — transform continua no
   nó, nenhuma rota muda (QA de rotas/empurrões abaixo).
   Malha primitiva duplicada foi medida e rendeu **0**:
   as repetições já compartilham a mesma instância de
   malha (415 repetições de chave, nenhuma instância
   distinta duplicada) — a passada fica como guarda, sem
   contar como ganho.
3. Peça plana grande (2,6–8 m, espessura ≤0,4 m) estática
   de superfície única que ficou fora do teto da onda 13
   fundida por assinatura de material (albedo assado em
   cor de vértice) ou, quando a assinatura não cobre, pelo
   material exato — só emissivo opaco nesse caminho. Grupo
   sempre dentro da mesma era, cômodo (interior/quintal/
   mercado) ou célula de 12 m (rua), faixa exata, sombra,
   GI e tangente; grupo mínimo 2, teto de 120 mil vértices
   e AABB do grupo ≤16 m no maior eixo. Resultado medido:
   **8 peças em 4 grupos**; projetando sombra entre os
   visíveis 298 → 294. A faixa do fundido ganha a folga do
   centroide (mesma regra das fusões anteriores) para a
   peça da borda não sumir antes da hora; nada muda de
   lugar, colisão ou cor.
4. MultiMesh de mesma malha, material, faixa, sombra, GI
   e era separados só pela célula de 16 m fundidos em
   célula de 32 m, com as instâncias somadas e cores
   preservadas: **8 lotes em 4 grupos, 29 instâncias** —
   MultiMesh visíveis 111 → 110 já contando o detalhe novo
   (sem ele seriam −4 draws), sem mover instância nenhuma.
5. Node3D folha auto-nomeado (`@Node3D@N`) vazio — pai cuja
   peça fundiu nas passadas anteriores — sem script nem
   referência, só com meta `rotulo` (interno do mundo) e
   grupo de era/decor, podado: **43 nós**. A coleta
   recursiva de referências (item 1) é o que separa esses
   43 dos 17 auto-nomeados vazios que alguém ainda segura
   (pombos da onda 3, papéis/folhas do vento): a primeira
   versão da poda, sem a coleta recursiva, liberou nó
   referenciado e o QA acusou erro de script em
   `_atualizar_onda3`/`_atualizar_vida`; com a coleta, 0
   erros. Nós totais 5.127 → 5.095 já contando o detalhe
   novo.

### Casa (flat/fundido, rota livre, sem luz nova)

6. Painel estreito de veludo CC0 na parede oeste do quarto
   superior (flat, alto, no vão entre os painéis de
   couro/deck das ondas 9/6) com faixa emissiva âmbar; no
   depois, o mesmo painel caído.
7. Prateleira curta de granito CC0 na cozinha (parede
   leste, entre as prateleiras de mármore/pedra, alta sobre
   a rota) com 2 caixas fundidas.
8. Painel de deck CC0 na parede oeste da garagem (flat, no
   vão entre os painéis de deck/jeans das ondas 6/10) com
   faixa emissiva âmbar.
9. Leque de vento na sacada (entre a girandola da onda 10
   e a janela ampla) girando no plano da fachada (animação
   medida no QA em tempo real, só antes, sem colisão).

### Quintal e rua viva

10. Vaso de jeans CC0 junto ao muro da frente do quintal
    (oeste, entre o banco de deck e o vaso de pedra, longe
    do portão), planta, faixa âmbar emissiva e colisão
    alta — QA empurrou do sul e bloqueou na face
    (z=-4,03); no depois, vaso quebrado.
11. Floreira de veludo CC0 na calçada sul (oeste, fora da
    faixa z=0,9, entre a floreira de mármore da onda 13 e
    a de pedra da onda 7), 3 plantas, faixa âmbar emissiva
    e colisão — QA empurrou e bloqueou na face (z=0,85);
    no depois, tombada.
12. Floreira de granito CC0 na calçada norte (oeste, fora
    da faixa z=11,1, entre a floreira de couro da onda 13
    e o banco de pedra da onda 9), 3 plantas, faixa âmbar
    emissiva e colisão — QA empurrou e bloqueou na face
    (z=11,80); no depois, tombada.

### Fechamento

13. Detalhe novo em malhas fundidas por era
    (antes/depois/emissivo) sem sombra projetada e com a
    mesma faixa da onda 13 (36/36/62 m), sem malha
    "sempre" vazia; 3 colisões novas nomeadas, todas fora
    das rotas do QA. As calçadas sul e norte continuam
    andáveis de ponta a ponta.
14. Exclusões da passada iguais às das fusões/ondas 7–13,
    agora com coleta recursiva de referências aninhadas
    (pombos, vento, vizinhos, tráfego, portas, efeitos,
    copas): personagem/vizinho/cachorro/itens/loot/porta/
    rádio/animados, feixes, inspecionáveis e a praça do
    farol não são tocados. GI ligado segue 262 e omnis
    visíveis seguem 63 (zero luz nova).
15. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 13, com métricas de mesh/sombra/material/GI/nó/luz/
faixa/margem/LOD/fade/rótulo/áudio/partícula/MultiMesh e
diagnóstico de duplicação de material/malha/forma e de
nó vazio), Godot 4.3 headless `--fixed-fps 60` para
física. Cápsula r=0,34 h=1,9, analógico 0,78, câmera fixa
olhando -Z, `Engine.time_scale=2,5`.

- **Base antes da onda 14** (mesmo harness, código da onda
  13): 14/14 PASS; nós na caixa da casa 1.639, meshes
  visíveis na caixa 333, omnis visíveis 63; mundo: 1.018
  meshes visíveis, 111 MultiMesh visíveis, 298 projetando
  sombra, 441 materiais override únicos, 81 override de
  superfície únicos, 48 materiais de superfície únicos,
  faixa média 59,7 m, margem média 2,64 m, GI ligado em
  262, 5.127 nós totais, 231 Node3D folha vazios,
  partículas vivas visíveis 149, 0 erros de script.
  Diagnóstico que guiou a passada: 49 instâncias de
  material override excedentes por chave completa, 269
  instâncias de forma de colisão excedentes (939
  distintas, 670 chaves), malha primitiva sem instância
  distinta duplicada, 60 Node3D auto-nomeados vazios (32
  só com meta `rotulo`).
- **QA onda 14: 18/18 PASS, 0 erros de script** —
  inspecionáveis 10/10; rota sala→hall→escada→patamar→
  topo→estar→janela ampla (dist=2,31 m); sacada alcançável
  e grades da frente/oeste/leste segurando; quarto
  superior; mesa bloqueia; quintal alcançável; portão
  fechado bloqueia; garagem até 1,08 m da bancada;
  calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando na face do vaso do quintal
  e das floreiras das calçadas; leque de vento da sacada
  girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 1.019
  (+1 líquido — o detalhe novo fundido entra e a fusão de
  planas tira 4), na caixa da casa 330 (−3), MultiMesh
  visíveis 110 (−1 líquido; −4 da fusão, detalhe novo
  soma instâncias), instâncias de MultiMesh 3.799 (base
  3.796; +3 do detalhe novo), projetando sombra 294
  (−4), materiais override únicos 437 (−4), override de
  superfície únicos 65 (−16), materiais de superfície
  únicos 48 (igual), faixa média 59,6 m (−0,1 m — efeito
  mecânico da composição; nenhuma faixa foi apertada nem
  afrouxada por peça), margem média 2,65 m,
  `lod_bias` <1 em 409 meshes (base 410), GI ligado 262
  (igual), nós totais 5.095 (−32 líquido, já com o
  detalhe novo), Node3D folha vazios 171 (base 231; os
  podados eram auto-nomeados sem referência, os restantes
  têm nome/referência e ficam), omnis visíveis 63 (zero
  luz nova),
  partículas vivas visíveis 149 (igual). `montar()` mediu
  13,7 s na base e 21,8 s depois na VM sob carga variável
  de outras frentes — número contaminado, não é medição
  do aparelho nem prova de ganho/perda.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa14/`:
  as 7 vistas rápidas (sala, estar superior, vista da
  janela do café, quintal, rua viva, fachada e calçada
  norte a 854×480, Xvfb/OpenGL3; sala e quintal conferidas
  sem peça nova flutuando). As texturas CC0 não estão no repositório de
  texto, então as capturas da VM usam o fallback
  procedural — não são prova de textura.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes. Ganho de FPS/calor no aparelho não foi medido
  aqui: o que foi medido é contagem de
  material/forma/mesh/MultiMesh/nó.
- Dedupe rendeu onde havia duplicação de verdade (forma
  de colisão e material) e zero em malha primitiva, que já
  era compartilhada. O restante duplicado (material/forma
  de peça referenciada, personagem e inspecionável) ficou
  de fora de propósito: trocar ali arriscaria quebrar quem
  segura a referência.
- Fusão de plana grande rendeu pouco (8 peças): a maioria
  das planas grandes já estava fundida ou fragmentada por
  era/cômodo/faixa, e forçar esses grupos custaria AABB
  grande ou pop. MultiMesh em célula de 32 m tem AABB do
  lote inteiro: o frustum pode desenhar o lote com poucas
  instâncias na tela; a faixa é a mesma dos lotes
  originais, então nada aparece mais longe.
- O leque de vento é geometria simples (3 pás) sem reação
  ao jogador; vaso/floreiras reusam rotinas e texturas
  existentes, sem interação nova.
