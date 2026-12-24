# Atualizações 24h — Onda 16 casa/encenação Mixamo (2026-12-23)

Continuação da onda 14 (a 15 foi das outras frentes): o
diretor já toca os clipes Mixamo de sentar/conversar/pegar/
virar, então esta onda dá o **cenário físico que os clipes
pressupõem** — almofada nas cadeiras da mesa na altura do
quadril do clipe, âncoras por lugar, objetos de chão na
altura de contato de pegar/juntar/levantar, sofá pronto
para sentar/conversar e escada legível no escuro — mais uma
passada de otimização medida no diagnóstico da base
(ArrayMesh idêntica duplicada, margem de cull de tecido,
vazio nomeado, `nao_fundir` respeitado na fusão de
interior). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente. Zero
luz nova, nenhum asset novo.

**Contagem explícita: 18 itens** (4 mesa/sofá + 4 objetos
de chão + 2 escada + 4 otimização + 4 fechamento/QA). A
guarda de faixa angular para peça minúscula entrou no
código mas mediu **0 ajustes** na base (o detalhe estático
minúsculo já está fundido; o que resta é
personagem/prop/referenciado) e **não** é contada.

## Lista numerada (só mudança real, verificada)

### Encenação Mixamo — mesa e sofá

1. Almofada de assento nas 4 cadeiras da mesa posta
   (veludo CC0 cacheado, amarras no encosto, costura):
   assento do modelo `cadeira_madeira` medido nos vértices
   do GLB em 0,44–0,45 m (+0,02 da posição = topo 0,47 m);
   com a almofada o topo vai a **0,50 m**, fechando o vão
   para o quadril do clipe de mesa (âncora 0,53 m +
   `SENTADO_Y` do diretor). No depois, almofada caída.
2. Âncoras `Marker3D` por lugar da mesa (NO/NE/SO/SE, nos
   lugares reais das cadeiras/atores, giro para a mesa,
   meta `altura_assento=0.50`, `clipe` de conversa e
   `clipe_transicao=sentar_cadeira_mixamo`) e do sofá
   (Marley em `(-2.6, -9.3)`, lugar oeste; assento do sofá
   medido no GLB em 0,50–0,52 m, meta 0,51) — fonte única
   para o diretor encenar sem coordenada chutada.
3. Tapete sob a mesa de jantar com borda e marcas de
   arrastar das cadeiras (área da janta definida; no
   depois, torto e empoeirado).
4. Sofá pronto para a cena: manta dobrada sobre o braço
   leste (topo do braço medido 0,89 m) com aba e franja e
   controle remoto com botões no assento leste, na altura
   de `pegar_objeto`; no depois, manta arrastada e
   controle no tapete.

### Objetos de chão (pegar/juntar/levantar)

5. Caixa de papelão baixa na varanda leste, topo a
   **0,28 m** = contato das duas mãos do
   `levantar_objeto_mixamo`, com fita, rótulo e aba
   animada no vento; 1 malha local (1 draw, move com o
   nó), colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, amassada.
6. Sacola de mercado no chão a oeste da mesa (perto de
   quem serve em pé), alças e itens aparecendo, 1 malha
   local e colisão baixa — peça de `pegar_chao_mixamo`.
   No depois, tombada.
7. Mochila no chão do hall, oeste do cabideiro e fora da
   rota da escada, com bolso e alças, 1 malha local e
   colisão própria. No depois, caída de lado.
8. Livros e óculos agrupados no chão do canto de leitura
   (`juntar_objetos_mixamo`), longe do violão
   inspecionável. No depois, livro empoeirado.

### Escada (rota do QA)

9. Focinho contrastante nas laterais da passadeira dos
   18 degraus + patamar (38 faixas, duas eras): o degrau
   se lê na noite azul sem luz nova.
10. Guia emissiva âmbar na parede oeste do patamar
    (antes, respirando no update alternado) e âncora
    `AncoraPatamarEscada` para o `virar_180_mixamo` no
    descanso.

### Otimização/polimento (passada pós-onda 14)

11. Dedupe de `ArrayMesh` idêntica: chave por
    AABB/formato/material e confirmação dos arrays de
    todas as superfícies antes de trocar; exclui
    personagem/inspecionável/feixe/referenciado/skin/
    blend shape/meta. Medido: **15 trocas, 15 instâncias
    eliminadas, 5.304 vértices duplicados removidos**.
12. Margem de cull de 0,06 m nas malhas com
    `ShaderMaterial` de tecido (vento desloca vértice;
    sem margem a peça some na borda da tela). Medido:
    **83 malhas ajustadas** (`cull_maior0=68` visíveis,
    `cull_max=0,06`).
13. Poda de `Node3D` folha nomeado vazio (sem filhos/
    script/grupo/meta além de `rotulo`, não referenciado,
    fora de personagem/inspecionável/ave/porta). Medido:
    **5 nós podados**. Corpos com shape desativado na era
    antes **não** são podados (são da era depois).
14. `_fundir_interior_bw()` passa a respeitar
    `nao_fundir` do ancestral, como `_fundir_geometria()`
    já fazia: antes ela fundia prop encenável marcado, o
    nó animado (aba da caixa) esvaziava e era podado
    pelas otimizações seguintes — erro de cast a cada
    update. Só `nao_fundir`: respeitar também
    `otim_isento` foi medido e custava +39 draws de malha
    de era já fundida, então ficou como estava.

### Fechamento/QA

15. Detalhe novo em malhas fundidas por era
    (antes/depois/sempre/emissivo) sem sombra projetada e
    faixa 36/36/36/62 m; 3 colisões novas nomeadas, todas
    fora das rotas. Update da onda alterna metade por
    quadro com as ondas 2–14 (tempo absoluto, sem deriva)
    e é defensivo contra referência liberada.
16. Exclusões iguais às das fusões 13–14, agora incluindo
    `_onda16` nas referências vivas das duas: personagem/
    vizinho/inspecionável/feixe não são tocados. Omnis
    visíveis seguem 63 (zero luz nova).
17. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo.
18. QA físico completo da rota da escada e dos props
    (abaixo): 31/31 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada): 14/14 PASS,
inspecionáveis 10, rota da escada até o topo `y=2,95`,
janela ampla a 2,31 m. Métricas da base: nós na caixa da
casa 1.639, malhas visíveis na casa 330, malhas visíveis
no mundo 1.019, projetando sombra 294, faixa média
59,58 m, materiais override únicos 437, superfícies 1.062,
vértices ArrayMesh 1.111.151, GI ligado 262, nós totais
5.095, corpos 1.057, formas de colisão 1.065, MultiMesh
visíveis 110 (3.799 instâncias), omnis 63, partículas 149.

Depois da onda (cópia fresca, rodada completa):
**31 PASS, 0 FAIL, 0 erros de script**.

- Inspecionáveis 10/10; rota principal sala → hall →
  escada → topo PASS (`y=2,95`); janela ampla 2,31 m;
  sacada/grades, quarto superior, mesa bloqueia, quintal/
  portão, garagem até a bancada (1,08 m), calçadas sul e
  norte PASS.
- Escada: subida pela borda oeste até o patamar PASS
  (`y=1,61`), parada no patamar sem deslizar PASS,
  continuação ao topo PASS (`y=2,97`), descida pela
  borda leste PASS.
- Frente do sofá alcançável e sofá bloqueando PASS
  (`z=-8,49`).
- Empurrões novos PASS: caixa da varanda parou em
  `z=-5,17` (limite -5,45), sacola em `x=0,80` (limite
  1,00), mochila em `x=2,93` (limite 3,15).
- Âncoras 7/7 e alturas de assento PASS; topo das
  almofadas 0,5025 m PASS; focinhos da escada 38 PASS;
  props caixa/sacola/mochila visíveis na era antes PASS;
  aba da caixa animando PASS (delta 0,102 rad em 2 s).

Métricas depois: nós na caixa da casa 1.634 (base 1.639),
malhas visíveis na casa 334 (330), malhas visíveis no
mundo 1.026 (1.019, +7 líquidos de encenação/props
separados), projetando sombra 294 (igual), faixa média
59,33 m (59,58), materiais override únicos 438 (437),
superfícies 1.069 (1.062), vértices 1.115.003
(1.111.151), GI ligado 262 (igual), nós totais 5.118
(5.095), nós vazios 229 (234), corpos 1.060 e formas
1.068 (+3 colisões novas), MultiMesh 111 (3.803
instâncias), omnis 63 (zero luz nova), partículas 149
(igual), `cull_maior0=68`, `cull_max=0,06`.

Capturas: `~/workspace/cinzas-capturas-24h-casa16/`
(4 PNGs: sala, mesa de janta, sofá e patamar; a vista da
varanda não saiu — timeout da VM sob carga na compilação
de shader — e os enquadramentos de mesa/patamar ficaram
ruins, então não provam esses dois; na do sofá a manta no
braço aparece e na da mesa a sacola no chão e a almofada
na cadeira aparecem. VM/llvmpipe, texturas CC0 em
fallback procedural quando o JPG não está no repositório
de texto — não são prova de textura final).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes; `MONTAR_MS` variou demais para provar ganho.
  Ganho de FPS/calor no aparelho não foi medido aqui: o
  que foi medido é contagem de malha/faixa/nó e a rota
  física. A encenação adiciona +7 malhas líquidas.
- As âncoras são infraestrutura de encenação: o diretor
  ainda posiciona os atores pelas coordenadas dele (que
  batem com as âncoras); ligar o diretor nas âncoras é
  trabalho da frente de gameplay, fora de `mundo.gd`.
- Altura de assento medida nos vértices do GLB e nas
  âncoras declaradas dos clipes; o encaixe final
  quadril/almofada só o print no aparelho confirma.
- Objetos de chão são cenário encenável (altura/clipe em
  meta), sem interação nova: quem pega é a micro-cutscene
  do diretor; nenhum virou inspecionável (seguem 10).
