# Atualizações 24h — Onda 25 casa (2026-12-23)

Continuação da onda 24: **polimento, otimização e espaço**.
Um gesto por canto que faltava, sem mover móvel nem
estreitar rota — prateleira suspensa no quarto superior,
prateleira alta na parede leste da garagem, mapa
emoldurado na parede leste da sala, xícaras penduradas
na cozinha, catavento girando na grade da sacada,
armário de espelho no banheiro e baú de brinquedos no
quarto 3 — mais uma passada de otimização só no que o
diagnóstico da base mediu de verdade (peça de faixa
50–55 m com tamanho < 2,8 m, miúdo de faixa 40–49 m, GI
em miúdo de faixa ≥ 36 m, omnis grandes 6,6–7,1 m de
atenuação ≤ 1,3, omnis de alcance 4,2 m, spots azuis das
janelas, rótulo além da leitura, partícula de faixa
21/27 m, áudio 3D de fogo/TV/chuva/mar e MultiMesh de
faixa > 38 m). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.
Zero luz nova, nenhum asset novo.

**Contagem explícita: 20 itens** (7 visual/espaço + 10
otimização + 3 fechamento/QA). O dedupe de material/
forma, a peça sem faixa nenhuma, a margem de histerese
de faixa 42–54 m, a limpeza de skeleton sem skin, o
`lod_bias` em miúdo de faixa ≥ 40 m e a poda de vazio
entraram no código mas mediram **0 trocas / 0 apertadas
/ 0 limpos / 0 podados** na base (tudo sob exclusão/
isento das frentes donas) e **não** são contados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Prateleira suspensa na parede sul do quarto superior
   (-3,4/4,62/-14,7), trecho oeste livre longe do varal
   de fotos e da rota da porta: cinco livros, caixa com
   tampa e planta pendente. No depois, livro caído.
2. Prateleira alta na parede leste da garagem
   (6,38/2,12/-15,7), suspensa sobre o carro e longe da
   rota da bancada: duas caixas de papelão, três latas
   de tinta e pneu reserva. No depois, lata caída.
3. Mapa emoldurado na parede leste da sala
   (4,39/1,42/-9,55), sobre o console entre o relógio e
   o quadro: rio, mar, estrada e três pinos vermelhos.
   No depois, moldura caída encostada no console.
4. Xícaras penduradas na parede sul da cozinha (trilho
   a 2,22 m, x1,85–2,79/z-14,88), sobre a pia e longe
   da rota: cinco xícaras de cores pelos ganchos. No
   depois, xícara quebrada no piso. (A primeira posição,
   mais a leste, ficava atrás dos armários suspensos —
   a captura pegou e foi movida.)
5. Catavento de seis pás coloridas preso à grade da
   sacada no trecho central (-1,6/4,42/-6,14), longe da
   cadeira, do vaso e da copa do canto oeste, girando
   na brisa da noite com rajada lenta
   (1 malha local, animação em tempo absoluto alternando
   metade por quadro com as ondas 2–24). No depois, pá
   caída no piso da sacada.
6. Armário de espelho na parede oeste do banheiro
   (-0,74/1,72/-18,0), suspenso longe da toalha de argola
   e da porta: espelho, copo com três escovas e frasco.
   No depois, frasco caído na pia.
7. Baú de brinquedos no canto sudeste do quarto 3
   (2,45/0,3/-17,62), fora da rota da escrivaninha e da
   porta: baú com cintas, bola listrada e pipa enrolada
   encostada; 1 colisão própria fora das rotas (empurrão
   do QA bloqueia na face). No depois, tábua caída.

### Otimização (passada pós-onda 24, medida no diagnóstico)

8. Peça de faixa 50–55 m com tamanho < 2,8 m apertada
   para faixa 50 m e margem ≤ 2,2 m em **24 malhas** (a
   que a onda 24 apertou para 54 m; silhueta ≥ 2,8 m
   mantém a faixa).
9. Miúdo (< 1,5 m) de faixa 40–49 m apertado em **32
   malhas**: faixa −4 m e margem ≤ 2,0 m (detalhe de
   rua/quintal; silhueta ≥ 1,5 m mantém a faixa). Faixa
   média das malhas visíveis 55,03 → 54,81 m (já contando
   o detalhe novo).
10. GI desligado em **1 malha** miúda (< 1 m) de faixa
    ≥ 36 m (o resto é personagem/isento, fora pela
    exclusão). GI ligado segue 261 (o detalhe novo
    fundido entra com GI e compensa).
11. Omnis grandes da rua/casa apertados em **5 luzes**
    (postes sul 6,8 m e rebote 7,0 m, atenuação ≤ 1,3):
    alcance −0,55 m com energia +10% (o miolo fica igual
    pela curva; corta a cauda). Fade begin acompanha
    (alcance + 3,5).
12. Omnis de alcance 4,2 m e atenuação ≥ 1,55 sem sombra
    apertados em **12 luzes**: alcance −0,3 m com energia
    +8%. Fade begin acompanha (alcance + 3,5). Fade begin
    médio das luzes posicionais 7,77 → 7,67 m.
13. Spots azuis das janelas apertados em **2 luzes**:
    alcance 4,25/3,55 → 4,0/3,3 m com energia +7%.
    Fade begin acompanha (alcance + 3,5).
14. Rótulo além da leitura apertado em **33 rótulos**:
    pixel 0,004/0,003 com faixa 23 → 21 m (margem
    > 1,3 → 1,15 m) e pixel 0,002 com faixa 18 → 16,5 m.
    Faixa média dos rótulos 19,58 → 18,20 m.
15. Faixa de partícula além da leitura apertada em **8
    emissores**: fogo/fumaça/poeira 21 → 19 m (5),
    coluna de fumaça 27 → 25,5 m (3) e margem
    1,4 → 1,1 m nos de faixa ≥ 19 m. Vapor de perto fica
    como está. Faixa média das partículas visíveis
    14,65 → 13,96 m.
16. Áudio 3D com `max_distance` além da audibilidade
    apertado em **6 emissores** (`unit_size` e volume no
    miolo iguais): fogo do carro e do mercado
    13,5 → 12,5 m, mar do farol 27 → 25,5 m, TV da sala
    10,5 → 9,5 m, chuva na telha 11,5 → 10,5 m e TV da
    janela 12 → 11 m. `max_distance` médio
    12,56 → 11,83 m.
17. MultiMesh de faixa > 38 m apertado ×0,93 em **4
    instâncias** (guarda da ponte do canal 4, poste do
    alambrado e peças do farol), margem ≤ 2,1 m. Faixa
    média dos MultiMesh visíveis 21,24 → 21,14 m.

### Fechamento/QA

18. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    catavento em malha local faixa 36 m; 1 colisão nova
    nomeada, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
19. Exclusões iguais às das fusões 13–24, agora
    incluindo `_onda25` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual).
20. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 20/20 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.182, malhas visíveis 1.042 (na caixa da
casa 342), projetando sombra 294, faixa média 55,03 m,
materiais override únicos 436, superfícies 1.085,
vértices 1.182.458, GI ligado 261, corpos 1.072, formas
1.080, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,42 m, fade de luz begin médio 7,77 m, faixa média de
rótulo 19,58 m, de MultiMesh 21,24 m, de partícula
14,65 m, `max_distance` médio de áudio 12,56 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **20 PASS, 0 FAIL, 0 erros de script**
(os 2 checks da onda são o empurrão do baú do quarto 3
e a animação do catavento; as capturas pegaram as
xícaras atrás dos armários suspensos e o espelho
embutido na parede — movidos e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,48`);
  quintal/portão PASS; garagem até a bancada (1,08 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do baú parou em `z=-16,96` (limite -17,05).
  Catavento girando PASS (delta 8,20 amostrado — giro
  contínuo em tempo absoluto); porta do corredor abriu
  por proximidade (`rot=-1,78` rad); era depois oculta o
  catavento e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.190 (5.182, +8 do detalhe/colisão/catavento), malhas
visíveis 1.044 (1.042, +2 do detalhe fundido/catavento),
malhas na casa 343 (342), projetando sombra 294
(igual), faixa média 54,81 m (55,03), materiais override
únicos 436 (igual), superfícies 1.087 (1.085), vértices
1.189.880 (1.182.458, +7.422 do detalhe), GI ligado
261 (igual), corpos 1.073 e formas 1.081 (+1 colisão
nova), MultiMesh visíveis 108 (igual, instâncias
iguais 3.803), omnis 63 (zero luz nova), partículas
8/149 (igual), vazios 226 (igual), margem média 2,42 m
(igual), fade begin médio 7,67 m (7,77), faixa média de
rótulo 18,20 m (19,58), de MultiMesh 21,14 m (21,24),
de partícula 13,96 m (14,65), `max_distance` médio de
áudio 11,83 m (12,56).

Capturas: `~/workspace/cinzas-capturas-24h-casa25/`
(8 PNGs: prateleira do quarto superior sobre a
cabeceira, prateleira da garagem com latas, mapa da
sala com pinos, xícaras sobre a pia, catavento sobre a
grade da sacada visto do quintal, espelho do banheiro e
baú do quarto 3 legíveis no enquadramento; as xícaras
ficam parcialmente atrás da persiana/calendário na vista
da cozinha. VM/llvmpipe via Xvfb/OpenGL3 — não são
prova de textura final nem do aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe). `MONTAR_MS` variou demais para
  provar ganho. Ganho de FPS/calor no aparelho não foi
  medido aqui: o que foi medido é contagem de malha/nó/
  faixa, alcance/fade de luz, faixa de rótulo/partícula/
  MultiMesh e `max_distance` de áudio e a rota física.
  O detalhe novo adiciona +2 malhas líquidas visíveis na
  era antes.
- Peça de faixa 50–55 m com tamanho < 2,8 m some a 50 m
  e miúdo de faixa 40–49 m some 4 m antes: de longe o
  detalhe some antes (já ilegível nessa distância); a
  silhueta grande continua na faixa antiga. Conferir da
  sacada/janela ampla no aparelho se algum detalhe some
  cedo demais na vista do farol. Guarda da ponte, poste
  do alambrado e peças do farol somem ~7% antes, pelo
  mesmo motivo.
- Rótulo pixel 0,004/0,003 some a 21 m em vez de 23 m e
  o pixel 0,002 a 16,5 m em vez de 18 m: de longe o
  texto some (já ilegível nessa distância).
- Alcance menor dos omnis grandes, dos omnis de 4,2 m e
  dos spots das janelas com energia compensada é
  calculado pela curva de atenuação, não medido em
  pixel: o miolo deve ficar igual e a cauda mais
  contida, mas só o print no aparelho confirma que a
  rua e os feixes azuis não escureceram.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas fogo, mar do farol, TVs e chuva somem alguns
  metros antes ao se afastar — conferir de ouvido no
  aparelho.
- Fogo/fumaça/poeira somem alguns metros antes
  (21 → 19 m) e a coluna de fumaça também (27 → 25,5 m):
  de muito longe a fumaça some antes do resto da cena —
  conferir da sacada no aparelho.
