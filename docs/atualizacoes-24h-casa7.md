# Atualizações 24h — Onda 7 casa/rua/otimização (2026-12-23)

Detalhe saturou nas ondas 1–6 (medido no harness antes desta
onda: 973 meshes visíveis no mundo, 315 na caixa da casa, 503
projetando sombra, 63 omnis visíveis sem `distance_fade`,
508 materiais override únicos, faixa média 77,1 m). A onda 7
é **otimização primeiro**: zero luz nova, nenhum asset novo
(reusa texturas CC0 das ondas 1–6), detalhe novo só
fundido/flat, e uma passada pós-fusão
(`_otimizacao_onda7`, depois de `_fundir_estaticos`/
`_fundir_geometria`/`_fundir_interior_bw`) apertando
faixa/sombra e deduplicando material/malha idênticos. Só
`scripts/mundo.gd` + este documento. Roteiro/falas intactos;
âncoras preservadas (spawn `(0, 0.1, -11)`, mesa
`(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`); continuam
exatamente 10 inspecionáveis. Nada foi publicado por esta
frente.

## Lista numerada (só mudança real, verificada)

### Otimização de meshes (pós-fusão, contagem do harness)
1. Faixa de visibilidade apertada por zona × tamanho em 613
   meshes: interior casa/mercado miúdo (<1,1 m) some a 26 m,
   médio (<2,6 m) a 34 m, estrutura a 70 m; quintal
   30/42/70 m; rua 40/64/115 m; praça do farol intocada.
   Faixa média dos meshes visíveis: 77,1 → 64,8 m.
2. Sombra projetada desligada em 161 meshes: interior
   casa/mercado (exceto raio de 5,5 m do plafon da sala, que
   projeta de propósito e continua), peça fina/flat
   (<4,5 cm) e miúdo (<1,15 m). Projetando sombra entre os
   visíveis: 503 → 376 (−127, −25%).
3. Materiais idênticos deduplicados: 156 trocas de
   `material_override` para a instância canônica (assinatura
   completa do que o shader lê; emissivo/transparente fora).
   Materiais override únicos entre visíveis: 508 → 424.
4. Primitivas idênticas deduplicadas: 8 malhas
   (caixa/cilindro/esfera/cápsula/quad/plano/prisma/toro sem
   material próprio) passam a compartilhar a mesma instância
   — `_caixa_cc0` criava `BoxMesh` novo por caixa.
5. MultiMesh: faixa apertada em 152 lotes e sombra desligada
   em 54 lotes de interior/miúdo, pela AABB do lote.
6. Rótulos `Label3D` com faixa por zona (6 apertados:
   interior 30 m, rua 60 m — placa continua legível de longe).
7. Partículas com faixa por zona (8 apertadas: casa/quintal
   30 m, rua 55 m, praça intocada).
8. Exclusões da passada iguais às das fusões:
   personagem/vizinho/cachorro/itens/loot/porta/rádio/
   animados e feixes não são tocados; nada muda de lugar,
   colisão ou cor — só faixa, sombra e instância de recurso.

### Otimização de luzes
9. Zero luz nova nesta onda (omnis visíveis continuam 63,
   spots 2) — o detalhe novo usa só emissivo azul.
10. Todas as 68 luzes posicionais (66 omnis + 2 spots) ganham
    `distance_fade` casado com o orçamento da otimização
    (corte em alcance+18): fade de alcance+9 a alcance+17,
    sombra da luz até alcance+6 — some suave um metro antes
    do corte duro, sem apagar luz que ainda alcança a câmera.
11. A única omni com sombra continua sendo o plafon da sala
    (orçamento da otimização manda; Média/Baixa já desligam).

### Casa (flat/fundido, rota livre, sem luz nova)
12. Rodapés da parede leste da sala, da divisória do hall,
    do estar superior (norte) e do corredor superior (flat,
    duas eras — completa os rodapés das ondas 5/6).
13. Quadro de deck CC0 na parede norte da sala (oeste, flat)
    com vidro emissivo azul refletindo a noite; no depois,
    o mesmo quadro caído no chão da sala.
14. Prateleira alta de deck no quarto 3 (parede sul, flat,
    acima da estante da onda 4) com 2 caixas.
15. Ganchos de metal atrás da porta do banheiro com toalha
    de rosto azul pendurada (flat).
16. Painel de tijolo aparente CC0 no escritório superior
    (parede leste, flat, norte do arquivo da onda 4).
17. Móbile de conchas na sacada girando no vento (animação
    medida no QA em tempo real, só antes, sem colisão).

### Quintal, garagem e rua viva
18. Vaso grande de pedra CC0 junto ao muro da frente (leste
    do portão, longe do caminho de placas e do banco de deck
    da onda 6), planta, faixa azul emissiva e colisão alta —
    QA empurrou e bloqueou; no depois, vaso quebrado.
19. Painel de deck CC0 na parede oeste da garagem (alto e
    flat, sobre a faixa do carro — não estreita nada).
20. Floreira de pedra CC0 na calçada sul (oeste, fora da
    faixa de passeio z=0,9), 3 plantas, faixa azul emissiva
    e colisão — QA empurrou e bloqueou; a calçada continua
    andável; no depois, floreira seca/quebrada.
21. Floreira de metal azul CC0 na calçada norte (leste, fora
    da faixa z=11,1, oeste do totem-relógio da onda 5),
    3 plantas, faixa azul emissiva e colisão — QA empurrou e
    bloqueou; no depois, floreira entortada.
22. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) sem sombra projetada e
    com faixa curta (55/70/55/90 m); 3 colisões novas
    nomeadas, todas fora das rotas do QA.
23. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10).

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness (adaptado do harness da
onda 4, com métricas de mesh/sombra/material/luz), Godot 4.3
headless para física e Xvfb/OpenGL3 para capturas. Cápsula
r=0,34 h=1,9, analógico 0,78, câmera fixa olhando -Z,
`Engine.time_scale=2,5`. A cópia rodou sem nenhum `.jpg` em
`assets/texturas_cc0/` (só `.b64.txt`).

- **Base antes da onda 7** (mesmo harness, código da onda 6):
  14/14 PASS; nós na caixa da casa 2260, meshes visíveis na
  caixa 315, omnis visíveis 63; mundo: 973 meshes visíveis,
  123 MultiMesh visíveis, 503 projetando sombra, 508
  materiais override únicos, faixa média 77,1 m, 0 luzes com
  fade.
- **QA onda 7: 18/18 PASS** — inspecionáveis 10/10; rota
  sala→hall→escada→patamar→topo→estar→janela ampla
  (dist=2,31 m); sacada alcançável e grades da frente/oeste/
  leste segurando; quarto superior; mesa bloqueia; quintal
  alcançável; portão fechado bloqueia; garagem até 1,08 m da
  bancada; calçadas sul e norte andáveis de ponta a ponta;
  empurrões de 3 s bloqueando no vaso de pedra do quintal e
  nas floreiras das calçadas sul e norte; móbile da sacada
  girando (medido em tempo real).
- **Métricas depois**: meshes visíveis no mundo 981 (+8 do
  detalhe novo), na caixa da casa 318 (+3), MultiMesh
  visíveis 124, projetando sombra 376 (−127), materiais
  override únicos 424 (−84), faixa média 64,8 m (−12,3 m),
  68/68 luzes posicionais com fade, omnis visíveis 63
  (zero luz nova). `montar()` mediu 9,1–12,0 s entre rodadas
  na VM sob carga de outras frentes — número contaminado,
  não é medição do aparelho nem prova de regressão.
- **Regressão pega e corrigida no caminho**: a cápsula subia
  em cima do vaso do quintal (colisão de 0,92 m) — vaso e
  colisão subiram (0,95/1,2 m) e o empurrão bloqueou.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa7/`
  (12 vistas do harness a 854×480: sala, hall, estar
  superior, janela do café, sacada, quarto superior, cozinha,
  quintal, garagem, rua viva, fachada e calçada norte).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo
  o teste no aparelho. Física e capturas são da VM
  (llvmpipe), com a VM sob carga de outras frentes. Ganho de
  FPS/calor no aparelho não foi medido aqui: o que foi
  medido é contagem de sombra/material/faixa/luz.
- Faixa mais curta pode mostrar surgimento (pop) de miúdo de
  interior a ~26 m e de detalhe médio de rua a ~64 m, com
  margem de histerese de 2–6 m; estrutura grande da casa/rua
  fica até 70/115 m e a praça do farol não foi tocada.
- Interior sem sombra projetada (exceto raio do plafon da
  sala): na era depois, móvel de dentro da casa não projeta
  sombra do sol — contato assado segura o volume, mas é uma
  troca visual consciente por passe de sombra mais leve.
- Dedup de malha rendeu pouco (8): a maioria das caixas CC0
  tem tamanho único. O ganho maior foi sombra (−25% dos
  projetores visíveis), material (−84 únicos visíveis) e
  faixa média (−12,3 m).
- O móbile é geometria simples (4 conchas) sem reação ao
  jogador; as floreiras/vaso reusam rotinas e texturas
  existentes, sem interação nova.
