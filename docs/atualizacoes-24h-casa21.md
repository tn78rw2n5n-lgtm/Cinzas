# Atualizações 24h — Onda 21 casa (2026-12-23)

Continuação da onda 20: **polimento, otimização e espaço**.
A casa guardada nos cantos que faltavam, um gesto por
cômodo sem mover móvel nem estreitar rota — aparador com
retratos e fruteira na parede sul da sala, canecas
penduradas na parede do fundo da cozinha, prateleira de
troféus na divisória do quarto, penteadeira na parede
leste do quarto dos pais, roupão pendurado no banheiro,
mangueira enrolada na parede oeste da garagem e
bandeirinhas balançando na grade da sacada — mais uma
passada de otimização só no que o diagnóstico da base
mediu de verdade (margem de histerese de 6 m fora de
personagem, peça pequena com faixa de 100 m ou mais, placa
de rua com faixa 36 m, fogo/fumaça do antes e poeira do
feixe com faixa longa, postes do norte com alcance 9 m se
sobrepondo, spots azuis das janelas com alcance longo e
áudio 3D com `max_distance` além da audibilidade). Só
`scripts/mundo.gd` + este documento. Roteiro/falas
intactos; continuam exatamente 10 inspecionáveis. Nada foi
publicado por esta frente. Zero luz nova, nenhum asset
novo.

**Contagem explícita: 17 itens** (7 visual/espaço + 7
otimização + 3 fechamento/QA). O dedupe de material/forma
e a poda de vazio entraram no código mas mediram **0
trocas / 0 podados** na base e **não** são contados. O
diagnóstico também mediu que as 161 peças pequenas de
faixa 48 m são sobrancelha/corpo de personagem — fora de
alcance, sem item.

## Lista numerada (só mudança real, verificada)

### Visual/espaço (cantos guardados, sem poluir rota)

1. Aparador na parede sul da sala (1,3/-11,08), trecho
   leste livre entre os vinis da onda 20 e a rota do hall:
   aparador baixo com três porta-retratos, fruteira com
   frutas e livros empilhados; 1 colisão própria fora das
   rotas (empurrão do QA bloqueia na face). No depois,
   retrato, fruta e fruteira no chão.
2. Canecas penduradas na parede do fundo da cozinha
   (x0,3–0,81, y1,52, z-14,78), oeste do papel-toalha da
   onda 20 e suspensas fora da bancada: trilho com ganchos
   e quatro canecas coloridas com alça. No depois, caneca
   caída no chão.
3. Prateleira de troféus na divisória leste do quarto
   (x-1,42, y1,58, z-13,7), suspensa longe da cama e da
   escrivaninha: três troféus dourados, medalha pendurada
   na ponta e bola guardada. No depois, troféu no chão.
4. Penteadeira na parede leste do quarto dos pais
   (-1,25/-17,35), longe do baú da onda 20 e da rota da
   porta: tampo com espelho, três frascos, caixinha e
   banquinho redondo; 1 colisão própria fora das rotas,
   alta até o espelho (caixa baixa deixava a cápsula subir
   e atravessar por cima — o QA pegou e foi corrigido). No
   depois, frasco caído e banquinho tombado.
5. Roupão pendurado na parede oeste do banheiro do anexo
   (x-0,79, y1,24, z-17,28), trecho norte livre do
   toalheiro da onda 20: cabide, roupão com gola, cinto
   amarrado e mangas. No depois, roupão no chão.
6. Mangueira enrolada na parede oeste da garagem
   (x4,68, y1,42, z-16,4), entre a porta e o carro: três
   voltas de mangueira verde no suporte, esguicho
   pendurado e torneira com registro vermelho embaixo. No
   depois, mangueira caída no chão.
7. Bandeirinhas coloridas presas na grade da frente da
   sacada (x-1,05–1,05, y4,22, z-6,0), acima da rota da
   sacada e fora do alcance da cápsula, balançando no
   vento da noite com rajada lenta (1 malha local,
   animação em tempo absoluto alternando metade por quadro
   com as ondas 2–20). No depois, bandeirinha caída no
   piso da sacada.

### Otimização (passada pós-onda 20, medida no diagnóstico)

8. Margem de histerese ≥ 6 m em peça de faixa ≥ 55 m
   apertada para 3 m em **19 malhas** (a base tinha 215
   malhas visíveis com margem 6–11 m, mas 167 são
   personagem de faixa 48 e o resto está isento/protegido
   das frentes donas; margem não quebra referência viva,
   então casa de era/copa/vento entraram sem o `fora()` das
   fusões — personagem, inspecionável e feixe continuam
   fora pelo grupo/script). Margem média 2,48 → 2,45 m.
9. Peça de faixa ≥ 100 m com tamanho < 6 m apertada para
   faixa 72 m e margem ≤ 3 m em **60 malhas** (detalhe de
   carro, casa e bloco longe, ilegível nessa distância;
   silhueta grande ≥ 6 m mantém a faixa do bairro — 125
   malhas). Faixa média das malhas visíveis 59,07 →
   56,48 m.
10. Placa de rua/praça (pixel 0,003–0,004) com faixa
    36 → 30 m e margem 2 → 1,6 m em **23 rótulos**: texto
    ilegível além disso. Número de casa (pixel 0,002) já
    tinha ido para 24 m na onda 20. Faixa média dos
    rótulos 28,1 → 24,65 m.
11. Faixa de partícula além da leitura apertada em
    **4 emissores**: fogo e fumaça do antes sem nome
    (gêmeos dos nomeados do depois já apertados na onda
    20) 33 → 27 m, poeira do feixe do depois 19 → 15 m.
    Coluna de fumaça e poeira do bairro (leitura de longe)
    ficam como estão. Faixa média das partículas visíveis
    19,15 → 17,65 m.
12. Postes do norte (4 omnis, alcance 9 m, atenuação 1,25,
    espaçamento de 14 m se sobrepondo): alcance → 7,6 m
    com energia +18% (o miolo fica igual pela curva; corta
    a cauda que invadia o poste vizinho). Volume de
    influência −40%; o `distance_fade_begin` acompanha
    (12,5 → 11,1 m).
13. Spots azuis das janelas: sala 5,8 → 5,0 m e quarto
    4,9 → 4,3 m, energia +12% nos dois (atenuação 1,6: o
    feixe no miolo fica igual, a cauda no cômodo vizinho
    corta). Fade begin acompanha (alcance + 3,5). Fade
    begin médio das luzes posicionais 8,24 → 8,14 m.
14. Áudio 3D com `max_distance` além da audibilidade
    apertado em **6 emissores** (TV da janela 16 → 14 m,
    chuva na telha 15 → 13 m, TV da sala 14 → 12 m,
    ventilador e geladeira 11 → 10 m, relógio 8 → 7 m;
    `unit_size` e volume no miolo iguais). Mar do farol
    (unit 9, leitura de longe) fica como está.
    `max_distance` médio 16,2 → 15,2 m.

### Fechamento/QA

15. Detalhe novo em malhas fundidas por era
    (antes/depois) sem sombra projetada e faixa 36 m;
    bandeirinhas em malha local faixa 36 m; 2 colisões
    novas nomeadas, fora das rotas. Update da onda alterna
    metade por quadro e é defensivo contra referência
    liberada.
16. Exclusões iguais às das fusões 13–20, agora incluindo
    `_onda21` nas referências vivas:
    personagem/vizinho/inspecionável/feixe não são
    tocados. Omnis visíveis seguem 63 (zero luz nova),
    projetando sombra 294 (igual), GI ligado 262 (igual).
17. Continuam exatamente 10 inspecionáveis, visíveis na
    era antes (contagem do harness: 10/10). Nenhum objeto
    novo entrou no grupo. QA físico completo da rota
    (abaixo): 21/21 PASS, 0 erros de script.

## Testes (harness isolado, player real `player.gd`)

Base (antes da onda, cópia isolada, diagnóstico na era
antes): nós 5.142, malhas visíveis 1.034 (na caixa da
casa 338), projetando sombra 294, faixa média 59,07 m,
materiais override únicos 436, superfícies 1.077,
vértices 1.141.097, GI ligado 262, corpos 1.064, formas
1.072, MultiMesh visíveis 108 (3.803 instâncias), omnis
63, partículas 8 (amount 149), vazios 226, margem média
2,48 m, fade de luz begin médio 8,24 m, faixa média de
rótulo 28,1 m, de MultiMesh 21,78 m, de partícula
19,15 m, `max_distance` médio de áudio 16,2 m.

Depois da onda (cópia isolada com só o `mundo.gd` novo,
rodada completa): **21 PASS, 0 FAIL, 0 erros de script**
(os 3 checks da onda são os empurrões do aparador e da
penteadeira e a animação das bandeirinhas; a primeira
rodada pegou a cápsula subindo na colisão baixa da
penteadeira — colisão erguida até o espelho e rodada
refeita).

- Inspecionáveis 10/10; rota sala → hall → escada → topo
  PASS (`y=2,95`), janela ampla a 2,31 m PASS.
- Sacada alcançável e grades bloqueando PASS
  (`z=-6,32`, `x=-6,03`, `x=2,12`); quarto superior PASS;
  mesa bloqueia (`z=-11,91`), sofá bloqueia (`z=-8,49`);
  quintal/portão PASS; garagem até a bancada (1,04 m)
  PASS; calçadas sul e norte PASS.
- Empurrão do aparador parou em `z=-10,52` (limite
  -10,45); empurrão da penteadeira parou em `x=-1,99`
  (limite -1,72). Bandeirinhas balançando PASS (delta
  0,24 amostrado em 2 s — oscilação de vento, não salto);
  porta do corredor abriu por proximidade (`rot=-1,78`
  rad); era depois oculta as bandeirinhas e a volta para
  antes as restaura.

Métricas depois (era antes, diagnóstico isolado): nós
5.152 (5.142, +10 do detalhe/colisões/bandeirinhas),
malhas visíveis 1.036 (1.034, +2 do detalhe
fundido/bandeirinhas), malhas na casa 339 (338),
projetando sombra 294 (igual), faixa média 56,48 m
(59,07), materiais override únicos 436 (igual),
superfícies 1.079 (1.077), vértices 1.150.874
(1.141.097, +9.777 do detalhe), GI ligado 262 (igual),
corpos 1.066 e formas 1.074 (+2 colisões novas),
MultiMesh visíveis 108 (igual, instâncias iguais 3.803),
omnis 63 (zero luz nova), partículas 8/149 (igual),
vazios 226 (igual), margem média 2,45 m (2,48), fade
begin médio 8,14 m (8,24), faixa média de rótulo 24,65 m
(28,1), de MultiMesh 21,78 m (igual), de partícula
17,65 m (19,15), `max_distance` médio de áudio 15,2 m
(16,2).

Capturas: `~/workspace/cinzas-capturas-24h-casa21/`
(14 PNGs: sala/aparador, cozinha/canecas, quarto/troféus,
pais/penteadeira, garagem/mangueira e sacada/bandeirinhas
legíveis no enquadramento; a do banheiro ficou dentro da
divisória do corredor e não prova o roupão — esse vale
pela posição fora das rotas, sem colisão nova. VM/llvmpipe
via Xvfb/OpenGL3 — não são prova de textura final nem do
aparelho).

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua
  sendo o teste no aparelho. Física e capturas são da VM
  (headless/llvmpipe), com a VM sob carga de outras
  frentes (o `/tmp` chegou a 100% durante a rodada e o
  serviço reiniciou no meio das capturas). `MONTAR_MS`
  variou demais para provar ganho. Ganho de FPS/calor no
  aparelho não foi medido aqui: o que foi medido é
  contagem de malha/nó/faixa/margem, alcance/fade de luz,
  faixa de rótulo/partícula, `max_distance` de áudio e a
  rota física. O detalhe novo adiciona +2 malhas líquidas
  visíveis na era antes.
- Peça de faixa ≥ 100 m com tamanho < 6 m some a 72 m em
  vez de 100–130 m: de muito longe o detalhe de carro/
  casa/bloco some antes (já ilegível nessa distância); a
  silhueta grande do bairro continua na faixa antiga.
  Conferir da sacada/janela ampla no aparelho se algum
  detalhe some cedo demais na vista do farol.
- Placa de rua some a 30 m em vez de 36 m: de longe a
  placa some (texto já ilegível nessa distância); número
  de casa continua a 24 m.
- Alcance menor dos postes do norte e dos spots azuis com
  energia compensada é calculado pela curva de atenuação,
  não medido em pixel: o miolo deve ficar igual e a cauda
  mais contida, mas só o print no aparelho confirma que a
  rua norte e os feixes das janelas não escureceram.
- `max_distance` de áudio menor corta o emissor mais
  cedo: no fim da faixa antiga a atenuação já era ~0,
  mas TV/chuva de fundo somem alguns metros antes ao se
  afastar — conferir de ouvido no aparelho.
- Margem de histerese menor (6–11 → 3 m) pode fazer peça
  distante piscar ao cruzar a faixa repetidamente andando
  para frente e para trás no limite; 3 m ainda é histerese
  de sobra para o passo do jogador.
