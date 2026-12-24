# Atualizações 24h — Onda 19 casa (2026-12-23)

Continuação da onda 18: **polimento, otimização e espaço**.
A casa habitada nos detalhes de uso diário, um gesto por
cômodo sem mover móvel nem estreitar rota — relógio de
pêndulo balançando na sala, porta-chaves no hall,
prateleira de temperos sobre a pia, tapete e chinelos ao
lado da cama, frascos no banheiro, prateleira alta de
caixas/latas na garagem e planta com luminária de chão e
livros no canto do estar superior — mais uma passada de
otimização só no que o diagnóstico da base mediu de
verdade (sombra omni do plafon da sala em modo cubo,
postes da rua com alcance se sobrepondo, luzes azuis da
noite vazando, margem de histerese de 6 m, textura
metálica ociosa e faixa longa em emissor pequeno). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 16 itens** (7 visual/espaço + 6
otimização + 3 fechamento/QA). O dedupe de material/forma,
a poda de vazio, o aperto de faixa de peça pequena
distante e a correção de malha sem faixa entraram no
código mas mediram **0 trocas / 0 podados / 0 apertadas /
0 corrigidas** na base (as peças pequenas de faixa longa e
as 2 malhas sem faixa estão sob exclusão/isentas das
frentes donas) e **não** são contados. O diagnóstico
também mediu 0 para decal, `visibility_range_begin` maior
que 0, fade de faixa ligado, sombra em peça interior
pequena e material de superfície duplicado dentro de
`ArrayMesh` — frentes já fechadas pelas ondas anteriores,
sem item novo. A primeira posição do item 7 (suporte de
vasos no quintal) foi descartada no QA: o quintal já tem
banco de jardim, marquise e floreira dos dois lados, e o
suporte nasceria dentro do banco; o gesto foi para o canto
oeste do estar superior, medido livre.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (uso diário, sem poluir rota)

1. Relógio de pêndulo na parede da frente da sala
   (-4,9/1,95/-7,19), oeste da TV: caixa de madeira,
   mostrador creme com marcas das horas e ponteiros das
   sete da noite, pêndulo de latão balançando (1 malha
   local, animação em tempo absoluto alternando metade por
   quadro com as ondas 2–18). No depois, caído encostado
   na parede com o mostrador no chão.
2. Porta-chaves no hall, rente à parede oeste (x4,68,
   z-8,15), sul do espelho da onda 17 e fora do bolso da
   escada: placa de madeira, quatro ganchos, três chaves
   penduradas e envelope guardado. No depois, placa torta
   e chave no chão do hall.
3. Prateleira de temperos na parede leste da cozinha
   (x4,3, y1,74, z-12,45), entre o armário e o fogão,
   sobre a faixa de azulejo: cinco potinhos de tempero com
   tampa e garrafa de azeite. No depois, potinho caído e
   tempero derramado no chão.
4. Tapete de beira de cama no quarto do Marley
   (-2,35/-13,05), leste da cama, rente ao piso e sem
   colisão, com o par de chinelos alinhado em cima. No
   depois, tapete torto e chinelo virado longe da cama.
5. Prateleira de vidro com frascos no banheiro do anexo
   (parede leste x0,8, y1,48, z-17,7): quatro frascos de
   shampoo e copo com escovas de dente. No depois, frasco
   caído no chão.
6. Prateleira alta na parede norte da garagem (y1,98,
   z-13,85), acima da faixa de passagem e longe da bancada
   e do painel da onda 18: duas caixas de papelão e três
   latas de tinta guardadas. No depois, caixa caída no
   canto da garagem.
7. Planta grande em vaso de barro, luminária de chão
   apagada e pilha de três livros no canto oeste do estar
   superior (-5,55/3,15/-10,35), longe da sacada, do banco
   da janela e da porta do quarto superior; 1 colisão
   própria fora das rotas (empurrão do QA bloqueia na
   face). No depois, vaso tombado e cúpula caída no piso.

### Otimização (passada pós-onda 18, medida no diagnóstico)

8. Sombra omni do `PlafonSala` (única omni com sombra):
   modo cubo → dual paraboloid. O modo cubo era o padrão
   nunca configurado e renderiza 6 faces da cena por
   quadro; o dual paraboloid renderiza 2. Blur (1,6),
   opacidade (0,55) e bias (0,06) iguais — a sombra suave
   de contato do sofá/móvel continua, só a projeção muda.
9. Postes da rua: alcance 11 → 9 m com energia +18% em
   **4 luzes** (atenução 1,25: a iluminância a 4 m fica
   igual pela curva e a 7 m até sobe um fio; corta a cauda
   fraca de 9–11 m que se sobrepunha ao poste vizinho,
   espaçado 14 m). Volume de influência −45%; o
   `distance_fade_begin` acompanha (14,5 → 12,5 m).
10. Luzes azuis da noite com alcance contido no trecho,
    energia compensada pela atenução em cada uma
    (**8 luzes**): poste azul central 10 → 8,5 m, postes
    azuis laterais 9,5 → 8,5 m, sacada e totem 6,5 → 5,6 m,
    quintal 7 → 6 m, spot azul da janela da sala
    6,5 → 5,8 m e do quarto 5,5 → 4,9 m. Volume de
    influência −25% a −36% por luz; fade acompanha
    (begin = alcance + 3,5 m).
11. Margem de histerese de faixa longa 6 → 3 m em
    **42 malhas** de faixa ≥ 40 m (fora das exclusões/
    isentas): 3 m ainda evita flicker andando, e a peça
    para de ser desenhada 3 m antes ao se afastar. Margem
    média das malhas visíveis 2,63 → 2,48 m.
12. `metallic_texture` ociosa desligada em **33 materiais**
    com `metallic = 0` (18 deles visíveis na era antes): o
    metálico final é 0 com ou sem textura, então o sample
    sai do shader sem mudar um pixel. Materiais
    referenciados por outras frentes e com meta ficam como
    estão.
13. Faixa de emissor de partícula pequeno apertada
    (× 0,65, piso de 8 m) em **4 emissores**: mariposas do
    poste 30 → 19,5 m, vapor da pipoca e fumaça da
    churrasqueira 14 → 9,1 m, vapor do café 12 → 8 m.
    Fogo, fumaça e poeira (leitura de longe) ficam como
    estão. Faixa média das partículas visíveis
    23,5 → 20,5 m.

### Fechamento/QA

14. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    pêndulo em malha local faixa 30 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna metade
    por quadro e é defensivo contra referência liberada.
15. Exclusões iguais às das fusões 13–18, agora incluindo
    `_onda19` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
16. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 20/20 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, mesma rota):
**18 PASS, 0 FAIL** (sem os checks de empurrão/animação
da onda 19, que não existia). Métricas da base na era
antes: nós 5.126, malhas visíveis 1.030 (na caixa da casa
336), projetando sombra 294, faixa média 59,20 m,
materiais override únicos 436, superfícies 1.073,
vértices 1.124.609, GI ligado 262, corpos 1.062, formas
1.070, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,63 m, fade de luz begin médio 8,53 m.

Depois da onda (cópia fresca, rodada completa):
**20 PASS, 0 FAIL, 0 erros de script** (os 2 checks a
mais são o empurrão da planta do estar e a animação do
pêndulo; a amostragem da animação foi corrigida no
harness para 5 amostras — com 1 amostra em 2 s o pêndulo
de período 1,85 s caiu perto da fase inicial e mediu
delta 0,023, com amostragem múltipla mediu 0,272).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,04 m)
  PASS; calçadas sul e norte PASS.
- Empurrão da planta do estar parou em `x=-4,83`
  (face da colisão em -5,175 + cápsula 0,34; limite
  -5,05). Pêndulo animando PASS (delta 0,272 amostrado);
  porta do corredor abriu por proximidade (`rot=-1,78`
  rad); era depois oculta o pêndulo e a volta para antes
  o restaura.

Métricas depois (era antes): nós 5.134 (5.126, +8 do
detalhe/colisão/pêndulo), malhas visíveis 1.032 (1.030,
+2 do detalhe fundido/pêndulo), malhas na casa 337 (336),
projetando sombra 294 (igual), faixa média 59,13 m
(59,20), materiais override únicos 436 (igual),
superfícies 1.075 (1.073), vértices 1.136.381
(1.124.609, +11.772 do detalhe), GI ligado 262 (igual),
corpos 1.063 e formas 1.071 (+1 colisão nova), MultiMesh
visíveis 108 (igual, instâncias iguais 3.803), omnis 63
(zero luz nova), partículas 8/149 (igual), vazios 226
(igual), margem média 2,48 m (2,63), fade begin médio
8,30 m (8,53).

Capturas: `~/workspace/cinzas-capturas-24h-casa19/`
(7 PNGs: sala/relogio, hall/porta-chaves, cozinha/
temperos, quarto do Marley, estar superior/planta,
garagem/prateleira e mesa/cozinha; VM/llvmpipe via
Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho. A da sala mostra o relógio de pêndulo na parede
da frente, a do estar mostra planta/livros no canto oeste
e a da garagem mostra a prateleira alta com caixas/latas;
o enquadramento da cozinha ficou atrás da geladeira e não
prova a prateleira de temperos).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes; `MONTAR_MS` variou demais para provar ganho.
  Ganho de FPS/calor no aparelho não foi medido aqui: o
  que foi medido é contagem de malha/nó/faixa/margem,
  modo de sombra omni, alcance/fade de luz, textura
  ociosa e a rota física. O detalhe novo adiciona +2
  malhas líquidas visíveis na era antes.
- Dual paraboloid distorce a sombra perto dos polos
  (teto/chão bem abaixo do plafon): com blur 1,6 e
  opacidade 0,55 a sombra de contato deve ler igual, mas
  só o print no aparelho confirma que não apareceu
  artefato no piso da sala. Se aparecer, voltar ao cubo é
  uma linha.
- Alcance menor de poste/luz azul com energia compensada
  é calculado pela curva de atenuação, não medido em
  pixel: o miolo deve ficar igual e a cauda mais contida,
  mas só o print no aparelho confirma que a rua entre
  postes e o azul da sacada/quintal não escureceram.
- Margem de histerese 3 m em vez de 6 m: virar a câmera
  rápido na borda da faixa pode mostrar pop de peça
  distante que antes ficava desenhada; são peças de faixa
  ≥ 40 m, longe do miolo da casa.
