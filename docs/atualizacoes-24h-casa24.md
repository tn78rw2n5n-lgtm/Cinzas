# Atualizações 24h — Onda 24 casa (2026-12-23)

Continuação da onda 23: **polimento, otimização e espaço**.
Um gesto por canto que faltava, sem mover móvel nem
estreitar rota — móbile de conchas balançando na janela
da sala, panelas suspensas sobre a mesa da cozinha,
prateleira de toalhas no banheiro, varal de fotos no
quarto superior, cantinho de jardinagem na varanda,
painel de ferramentas na garagem e guarda-chuveiro no
hall de entrada — mais uma passada de otimização só no
que o diagnóstico da base mediu de verdade (peça de
faixa 59–63 m com tamanho < 3,2 m, peça de faixa
70–73 m com tamanho < 5 m, GI em miúdo de faixa longa,
omnis azuis dos postes da rua com alcance 7,4 m, omnis
de alcance 4,4–4,7 m, spots azuis das janelas, rótulo
além da leitura, partícula de faixa 24/29 m, áudio 3D
de fogo com `max_distance` 16 m e MultiMesh de faixa
> 40 m). Só `scripts/mundo.gd` + este documento.
Roteiro/falas intactos; continuam exatamente 10
inspecionáveis. Nada foi publicado por esta frente.
Zero luz nova, nenhum asset novo.

**Contagem explícita: 20 itens** (7 visual/espaço + 10
otimização + 3 fechamento/QA). O dedupe de material/
forma, a peça sem faixa nenhuma, a margem de histerese
de faixa 55–65 m, a limpeza de skeleton sem skin, o
`lod_bias` em miúdo de faixa longa e a poda de vazio
entraram no código mas mediram **0 trocas / 0 apertadas
/ 0 limpos / 0 podados** na base (tudo sob exclusão/
isento das frentes donas — o diagnóstico confirmou que
as 161 peças pequenas de faixa 48 m e margem 6 m são
sobrancelha/corpo de personagem) e **não** são contados.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Móbile de conchas pendurado no teto junto à janela
   norte da sala (-4,9/2,62/-7,5), trecho oeste longe
   da porta e do rack: aro de madeira, seis fios com
   conchas girando e balançando na brisa (1 malha local,
   animação em tempo absoluto alternando metade por
   quadro com as ondas 2–23). No depois, aro e conchas
   caídos no chão.
2. Panelas suspensas sobre a mesa da cozinha (trilho a
   2,52 m, x2,45–3,75/z-13,4), longe da rota e das
   cabeças: três panelas e uma frigideira penduradas por
   ganchos. No depois, panela caída no chão.
3. Prateleira de toalhas na parede sul do banheiro
   (-0,48/1,88/-18,18), suspensa sobre o vaso e longe
   da porta: três toalhas dobradas e frasco. No depois,
   toalha no chão.
4. Varal de fotos na parede sul do quarto superior
   (x-1,62–0,08, y~5,0, z-14,82), suspenso sobre a
   escrivaninha: oito fotos presas por pregadores. No
   depois, foto caída no piso. (A primeira posição, no
   quarto do Marley, ficava atrás da prateleira de
   livros e dos quadros — a captura pegou e foi movido.)
5. Cantinho de jardinagem no trecho oeste da varanda
   (-3,35/0,62/-6,35), livre da sapateira, do tanque e
   da rota do quintal: bancada baixa com três vasos de
   mudas, regador, saco de terra e vasos empilhados;
   1 colisão própria fora das rotas (empurrão do QA
   bloqueia na face). No depois, vaso quebrado e terra
   espalhada. (Rede não: já havia uma rede listrada no
   quintal e a bancada embaixo dela ficava escondida;
   a primeira posição na varanda também ficou apertada
   entre sapateira e tanque — capturas pegaram, movida
   duas vezes.)
6. Painel de ferramentas na parede oeste da garagem
   (4,66/1,72/-13,25), suspenso longe da porta e da
   rota da bancada: painel com martelo, três chaves de
   fenda, chave inglesa, serrote e alicate. No depois,
   martelo no chão.
7. Guarda-chuveiro no canto nordeste do hall de entrada
   (6,12/0,34/-7,48), livre da escada e do console:
   cilindro de cerâmica com dois guarda-chuvas e uma
   bengala; 1 colisão própria fora das rotas (empurrão
   do QA bloqueia na face). No depois, guarda-chuva
   caído no piso.

### Otimização (passada pós-onda 23, medida no diagnóstico)

8. Peça de faixa 59–63 m com tamanho < 3,2 m apertada
   para faixa 54 m e margem ≤ 2,4 m em **27 malhas** (a
   que a onda 23 apertou de 68/60–62 m; silhueta
   ≥ 3,2 m mantém a faixa).
9. Peça de faixa 70–73 m com tamanho < 5 m apertada
   para faixa 64 m e margem ≤ 2,6 m em **35 malhas**
   (detalhe de bairro longe; silhueta ≥ 5 m mantém a
   faixa). Faixa média das malhas visíveis 55,45 →
   55,03 m (já contando o detalhe novo).
10. GI desligado em **1 malha** miúda (< 1 m) de faixa
    ≥ 44 m (o resto é sobrancelha de personagem, fora
    pela exclusão). GI ligado 262 → 261.
11. Omnis azuis dos postes da rua apertados em **3
    luzes**: alcance 7,4 → 6,7 m com energia +13% (o
    miolo fica igual pela curva; corta a cauda que
    invadia a calçada oposta). Fade begin acompanha
    (alcance + 3,5).
12. Omnis de alcance 4,4–4,7 m e atenuação ≥ 1,5 sem
    sombra apertados em **5 luzes** (rebote da sala,
    plafon da garagem, hall da escada, janela ampla e
    lua do quintal): alcance −0,45 m com energia +11%.
    Fade begin acompanha (alcance + 3,5). Fade begin
    médio das luzes posicionais 7,84 → 7,77 m.
13. Spots azuis das janelas apertados em **2 luzes**:
    alcance 4,6/3,9 → 4,25/3,55 m com energia +9%.
    Fade begin acompanha (alcance + 3,5).
14. Rótulo além da leitura apertado em **29 rótulos**:
    pixel 0,004/0,003 com faixa 26 → 23 m (23, margem
    > 1,45 → 1,3 m) e pixel 0,002 com faixa 20 → 18 m
    (6). Faixa média dos rótulos 21,60 → 19,58 m.
15. Faixa de partícula além da leitura apertada em **8
    emissores**: fogo/fumaça/poeira 24 → 21 m (5),
    coluna de fumaça 29 → 27 m (3) e margem 2 → 1,4 m
    nos de faixa ≥ 20 m. Vapor de perto fica como está.
    Faixa média das partículas visíveis 15,65 → 14,65 m.
16. Áudio 3D com `max_distance` além da audibilidade
    apertado em **3 emissores** (`unit_size` e volume
    no miolo iguais): fogo do carro e do mercado
    16 → 13,5 m, mar do farol 29 → 27 m.
    `max_distance` médio 13,33 → 12,56 m.
17. MultiMesh de faixa > 40 m apertado ×0,92 em **4
    instâncias** (guarda da ponte do canal 4, poste do
    alambrado e peças do farol), margem ≤ 2,3 m e GI
    desligado em 1. Faixa média dos MultiMesh visíveis
    21,37 → 21,24 m.

### Fechamento/QA

18. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    móbile em malha local faixa 36 m; 2 colisões novas
    nomeadas, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
19. Exclusões iguais às das fusões 13–23, agora
    incluindo `_onda24` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual).
20. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 21/21 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.172, malhas visíveis 1.040 (na caixa da
casa 341), projetando sombra 294, faixa média 55,45 m,
materiais override únicos 436, superfícies 1.083,
vértices 1.170.236, GI ligado 262, corpos 1.070, formas
1.078, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,43 m, fade de luz begin médio 7,84 m, faixa média de
rótulo 21,60 m, de MultiMesh 21,37 m, de partícula
15,65 m, `max_distance` médio de áudio 13,33 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **21 PASS, 0 FAIL, 0 erros de script**
(os 3 checks da onda são os empurrões da bancada de
jardinagem e do guarda-chuveiro e a animação do móbile;
as capturas pegaram o varal de fotos atrás da
prateleira do quarto do Marley, a rede duplicando a que
já existia no quintal e a bancada escondida sob ela/
apertada na varanda — movidos e rodada refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,01`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,49`);
  quintal/portão PASS; garagem até a bancada (1,08 m)
  PASS; calçadas sul e norte PASS.
- Empurrão da bancada parou em `z=-5,51` (limite -5,95);
  empurrão do guarda-chuveiro parou em `x=5,53` (limite
  6,30). Móbile balançando PASS (delta 0,29 amostrado em
  2 s — oscilação, não salto); porta do corredor abriu
  por proximidade (`rot=-1,78` rad); era depois oculta o
  móbile e a volta para antes o restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.182 (5.172, +10 do detalhe/colisões/móbile), malhas
visíveis 1.042 (1.040, +2 do detalhe fundido/móbile),
malhas na casa 342 (341), projetando sombra 294
(igual), faixa média 55,03 m (55,45), materiais override
únicos 436 (igual), superfícies 1.085 (1.083), vértices
1.182.458 (1.170.236, +12.222 do detalhe), GI ligado
261 (262), corpos 1.072 e formas 1.080 (+2 colisões
novas), MultiMesh visíveis 108 (igual, instâncias
iguais 3.803), omnis 63 (zero luz nova), partículas
8/149 (igual), vazios 226 (igual), margem média 2,42 m
(2,43), fade begin médio 7,77 m (7,84), faixa média de
rótulo 19,58 m (21,60), de MultiMesh 21,24 m (21,37),
de partícula 14,65 m (15,65), `max_distance` médio de
áudio 12,56 m (13,33).

Capturas: `~/workspace/cinzas-capturas-24h-casa24/`
(13 PNGs: móbile na janela da sala, panelas sobre a
mesa, toalhas no banheiro, varal de fotos no quarto
superior, bancada de jardinagem ao lado do tanque e
guarda-chuveiro no hall legíveis no enquadramento; o
painel da garagem só apareceu em fatia atrás do carro
na primeira vista e as demais vistas da garagem ficaram
dentro de objeto escuro — vale pela posição suspensa
fora das rotas. A primeira rodada de capturas foi
cortada pelo timeout com a VM sob carga de outras
frentes e a VM reiniciou no meio da onda, apagando o
`/tmp` — bloco reconstruído e QA refeito do zero.
VM/llvmpipe via Xvfb/OpenGL3 — não são prova de textura
final nem do aparelho).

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
- Peça de faixa 59–63 m com tamanho < 3,2 m some a 54 m
  e a de faixa 70–73 m com tamanho < 5 m some a 64 m:
  de longe o detalhe de bairro some antes (já ilegível
  nessa distância); a silhueta grande continua na faixa
  antiga. Conferir da sacada/janela ampla no aparelho se
  algum detalhe some cedo demais na vista do farol.
  Guarda da ponte, poste do alambrado e peças do farol
  somem ~8% antes, pelo mesmo motivo.
- Rótulo pixel 0,004/0,003 some a 23 m em vez de 26 m e
  o pixel 0,002 a 18 m em vez de 20 m: de longe o texto
  some (já ilegível nessa distância).
- Alcance menor dos postes azuis da rua, dos omnis
  médios e dos spots das janelas com energia compensada
  é calculado pela curva de atenuação, não medido em
  pixel: o miolo deve ficar igual e a cauda mais
  contida, mas só o print no aparelho confirma que a
  rua e os feixes azuis não escureceram.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas o fogo e o mar do farol somem alguns metros antes
  ao se afastar — conferir de ouvido no aparelho.
- Fogo/fumaça/poeira somem alguns metros antes
  (24 → 21 m) e a coluna de fumaça também (29 → 27 m):
  de muito longe a fumaça some antes do resto da cena —
  conferir da sacada no aparelho.
