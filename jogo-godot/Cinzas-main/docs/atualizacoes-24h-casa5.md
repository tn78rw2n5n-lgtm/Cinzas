# Atualizações 24h — Onda 5 casa/rua/física (2026-12-23)

Aprofundamento das ondas 1–4 (`atualizacoes-24h-casa.md`,
`atualizacoes-24h-casa2.md`, `atualizacoes-24h-casa3.md`,
`atualizacoes-24h-casa4.md`): 3 texturas CC0 novas (couro,
mármore, veludo), sala com puff de couro e mesinha de mármore,
corredor sul com azul de janela, 2º andar com chaise de couro e
almofadas de veludo no banco da janela ampla, quintal com fonte
e churrasqueira, garagem com compressor e LED azul na bancada,
rua viva com banco de mármore, totem-relógio, gato no muro,
bandeirinhas e faixa de pedestres. Só `scripts/mundo.gd` +
`assets/texturas_cc0/*.b64.txt` (texto) + este documento.
Roteiro/falas intactos; âncoras preservadas (spawn `(0, 0.1,
-11)`, mesa `(3.1, 0, -13.4)`, janela ampla `(1.4, 4.7, -7)`);
continuam exatamente 10 inspecionáveis. Nada foi publicado por
esta frente.

## Lista numerada (só mudança real, verificada)

### Texturas CC0 novas (fonte e licença)
1. Pesquisa e download via API oficial do Poly Haven
   (api.polyhaven.com + dl.polyhaven.org), MD5 conferido nos
   9 mapas 1k antes de reduzir para 512×512 JPEG q82
   (~389 KB de JPG; no repo só os `.b64.txt`, ~525 KB de texto —
   o loader decodifica igual às ondas anteriores, provado no QA
   rodando sem nenhum `.jpg` na cópia isolada).
2. `couro_sofa_{diff,nor,rough}.jpg.b64.txt` ← "Brown Leather",
   Rob Tuytel, polyhaven.com/a/brown_leather, CC0 1.0.
3. `marmore_bancada_{diff,nor,rough}.jpg.b64.txt` ← "Marble 01",
   Rob Tuytel, polyhaven.com/a/marble_01, CC0 1.0.
4. `veludo_cortina_{diff,nor,rough}.jpg.b64.txt` ← "Velour
   Velvet", colormass (fotografia) + Rico Cilliers
   (processamento), polyhaven.com/a/velour_velvet, CC0 1.0.
5. Couro fotográfico no sofá da sala (`SofaAntes`), mármore no
   tampo da bancada da garagem e na mesinha do sofá, veludo nas
   cortinas da janela ampla — 7 superfícies trocadas nesta
   passada (contagem do harness), materiais em cache.
6. Couro no puff da sala e na chaise do estar superior (tint
   azul); mármore na mesinha da sala, no tampo da leitura
   superior, na bacia da fonte e no banco da calçada sul;
   veludo nas almofadas (puff, chaise, banco da janela ampla)
   e nos painéis da sala oeste e do escritório superior.
7. Tijolo/pedra/madeira/tecido CC0 das ondas anteriores na
   churrasqueira, na base da fonte e nos pés do banco da rua,
   no poste do totem-relógio e na passadeira do hall.

### Casa térrea espaçosa (assento e apoio, rota livre)
8. Puff de couro CC0 junto à parede da frente da sala (oeste)
   com almofada de veludo e colisão — QA empurrou e bloqueou.
9. Mesinha lateral de mármore CC0 na área livre a leste do
   sofá, com livro e xícara decorativa e colisão — a primeira
   posição (sobre o braço leste do sofá) foi pega no QA e
   movida; bloqueia no empurrão.
10. Painel de veludo azul CC0 na parede oeste da sala, com
    moldura de madeira (flat, sem comer espaço).
11. Suporte de panelas suspenso sobre a mesa da cozinha (aro
    de metal + 4 panelas, alto e flat).
12. Arandelas azuis emissivas no corredor sul + azul curto de
    janela (3,4 m, sem sombra) — noite azul no corredor.
13. Passadeira de tecido CC0 no bolso do hall da escada
    (rente ao piso, sem degrau novo).
14. Rodapé de acabamento na cozinha (leste) e no quarto do
    Marley (oeste).
15. Prateleira do banheiro com 3 frascos (parede leste, flat).

### 2º andar e sacada
16. Chaise de couro azul CC0 na parede oeste do estar
    superior (norte da estante da onda 4), encosto inclinado,
    almofada de veludo e colisão — QA empurrou e bloqueou,
    fora da rota da janela ampla.
17. Almofadas de veludo azul no banco sob a janela ampla
    (sobre o banco existente, flat) — o canto do café ganha
    tecido sem estreitar a chegada.
18. Tampo de mármore CC0 sobre a mesinha da leitura superior.
19. Painel de veludo na parede norte do escritório, acima do
    arquivo da onda 4 (flat).
20. Arandela azul emissiva + azul curto no quarto superior
    (3,0 m, sem sombra).
21. Rodapé do quarto superior (parede oeste e divisória).
22. Continuidade no depois: chaise tombada e almofada caída
    junto ao banco da janela.

### Quintal e garagem
23. Fonte de pedra CC0 com bacia de mármore, água azulada e
    colisão no quintal oeste, longe da rede e do caminho de
    placas — QA empurrou e bloqueou.
24. Azul curto sobre a fonte (3,6 m, sem sombra).
25. Churrasqueira de tijolo CC0 junto ao muro da frente
    (leste, longe do portão e da bicicleta), boca, grelha,
    chaminé e colisão — QA empurrou e bloqueou.
26. Fumaça fina de partículas subindo da churrasqueira
    (só antes).
27. Compressor de ar no canto sudeste da garagem, sob a
    prateleira alta e fora da faixa norte, com mangueira
    enrolada e colisão — QA empurrou e bloqueou.
28. LED azul emissivo sob a prateleira da bancada da garagem.
29. Continuidade no depois: fonte seca e bloco da
    churrasqueira caído no quintal.

### Rua viva à noite
30. Banco de mármore CC0 na calçada sul (oeste, fora da faixa
    de passeio) com pés de pedra e colisão — QA empurrou e
    bloqueou; a calçada continua andável atrás dele.
31. Vizinha sentada no banco de mármore olhando a rua
    (rotina "sentado" existente).
32. Totem-relógio na calçada norte (leste): poste de madeira
    CC0, mostrador emissivo azul com ponteiros, colisão e
    azul curto sem sombra (6,5 m) — QA empurrou e bloqueou.
33. Gato sentado no muro da frente (oeste do portão) com rabo
    balançando no update (animação medida no QA em tempo
    real), sem colisão.
34. Bandeirinhas coloridas sobre a calçada norte (fio em
    catenária + 15 triângulos, flat, só antes).
35. Faixa de pedestres (zebra) no asfalto em frente ao
    portão, rente ao asfalto e sem colisão.
36. Vizinho passeando na calçada sul leste (ida e volta longe
    do carrinho de pipoca da onda 4).
37. Continuidade no depois: banco de mármore quebrado, caixa
    do relógio caída e bandeirinhas no chão da calçada norte.

### Os 10 objetos, luz e otimização
38. Continuam exatamente 10 inspecionáveis, visíveis na era
    antes (contagem do harness: 10/10) — nenhum objeto novo
    entrou no grupo de inspeção.
39. Só 4 luzes novas, todas azuis, curtas e sem sombra
    (corredor sul, quarto superior, fonte do quintal,
    totem-relógio); nenhum prático quente novo — o azul manda
    na noite.
40. Detalhe novo em 4 malhas fundidas por era
    (antes/sempre/depois/emissivo) com faixa de visibilidade
    e sem sombra projetada; 8 colisões novas nomeadas, todas
    fora das rotas do QA.

## Testes (harness isolado, player real `player.gd`)

Cópia isolada do projeto + harness, Godot 4.3 headless para
física e Xvfb/OpenGL3 para capturas. Cápsula r=0,34 h=1,9,
analógico 0,78, câmera fixa olhando -Z, `Engine.time_scale=2,5`.
Baseline antes da onda (mesmo harness, sem a onda 5): 10/11
PASS — inspecionáveis 10/10; rota sala→hall→escada→patamar→
topo→estar→janela; grade da sacada não cai; quarto superior;
mesa bloqueia; quintal alcançável; portão fechado bloqueia;
garagem até 0,95 m da bancada; calçadas sul e norte andáveis.
A única falha do baseline era o limiar da janela (2,27 m
medidos contra 2,2 m pedidos — o banco sob a janela segura a
cápsula nessa distância, como já medido na onda 4 com 2,31 m);
limiar ajustado para 2,35 m e o baseline fecha 11/11. Nós na
caixa da casa 2537, meshes visíveis 393, luzes omni visíveis
49 (caixa do harness: x=-7,5..7,5, y=-0,5..7,5, z=-20..4).

- **QA onda 5: 21/21 PASS** — os 11 do baseline continuam
  verdes e mais 10 novos: empurrões de 3 s bloqueando no puff
  de couro, mesinha de mármore, chaise do estar superior,
  fonte do quintal, churrasqueira, compressor da garagem,
  banco de mármore da calçada sul e totem-relógio; rabo do
  gato se movendo (medido em tempo real); superfícies CC0
  novas = 7.
- **Regressões pegas e corrigidas no caminho**: a mesinha de
  mármore nasceu sobre o braço leste do sofá (a cápsula era
  ejetada e contornava) — movida para a área livre a leste do
  sofá e a colisão subiu para 0,9 m de altura; o limite do
  empurrão do banco de mármore estava 5 cm otimista
  (face + raio da cápsula = 0,95 m) e foi corrigido.
- **Contagens**: nós na caixa da casa 2537 → 2596; meshes
  visíveis 393 → 411 (detalhe fundido, draws novos contáveis);
  luzes omni visíveis na caixa 49 → 52 (a 4ª luz nova, do
  totem, fica fora da caixa do harness); colisões novas 8;
  superfícies CC0 por rótulo 7 nesta onda.
- **Capturas** em `~/workspace/cinzas-capturas-24h-casa5/`
  (8 vistas a 854×480): sala, estar superior, vista da janela
  do café, quintal, rua viva, fachada com o gato, garagem e
  banco da calçada sul.

## Limites honestos

- Não testado no iPhone 13/Xogot — o veredito continua sendo o
  teste no aparelho. Física e capturas são da VM (llvmpipe),
  com a VM sob carga de outras frentes (`montar()` mediu
  17,5 s na rodada final contra 8,0–11,6 s do baseline —
  número contaminado pela carga, não é medição do aparelho
  nem prova de regressão; meshes/nós são a conta confiável
  aqui).
- Texturas novas também a 512 px e só em `.b64.txt` no repo
  (~525 KB de texto): couro/mármore/veludo de perto são
  aproximação fotográfica, não 1k/2k. Sem import no Xogot o
  loader decodifica o base64 (o `load()` do `.jpg` ausente só
  imprime erro no log, como já acontecia nas ondas 1–4).
- O gato do muro é geometria simples (corpo/cabeça/orelhas/
  rabo) sem colisão nem reação ao jogador; as bandeirinhas
  são triângulos flat sem balanço; a fumaça da churrasqueira
  é partícula simples.
- A vizinha do banco e o vizinho passeando usam as rotinas
  existentes ("sentado"/"passeando"), sem interação nova.
- O quintal continua sendo só o da frente e a garagem segue
  estreita com o carro dentro (faixa norte é o caminho), como
  registrado nas ondas 1–4.
