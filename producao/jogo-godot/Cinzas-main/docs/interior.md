# Interior — casa do Marley e Mercado Ultra (Frente BD)

Auditoria visual/física do interior nos enquadramentos do prólogo
(planos de `prologo.gd`) e do gameplay, nas duas eras. Posse:
`scripts/mundo.gd`. Capturas antes/depois nos mesmos enquadramentos
em `~/workspace/frente-bd-capturas/{antes,depois}/` (harness
`harness_bd.gd` na mesma pasta, roda numa cópia isolada).

## Layout e alturas de encenação (medidas, não estimadas)

Casa x −4,35..4,35 / z −15..−7; sala z > −11,4, cozinha a leste,
quarto a oeste da divisória x = −1,2.

| Peça | Medida | Encenação |
|---|---|---|
| Sofá CC0 (−2,9/−9,2) | 2,16 × 0,98 × 0,79 m | Marley/Amaric sentam a −2,6/−9,3; bacia sentada 0,46 + 0,06 = 0,52 sobre assento ≈ 0,47 (compressão da almofada) |
| Mesa de jantar CC0 (3,1/−13,4) | 1,49 × 0,75 × 0,92 m | tampo a 0,75 m: posta, jornal (0,76), celular (0,758) e pertences faca/garrafa (0,80) apoiam nela |
| Cadeiras de madeira | 0,43 × 0,96 × 0,54 m, assento ≈ 0,45 m | 4 lugares nos mesmos pontos dos atores (2,3/−12,55 · 3,32/−12,52 · 2,35/−14,25 · 3,32/−14,18) |
| Fogão CC0 (4,0/−11,9) | 0,79 × 0,88 × 0,61 m | tampo ≈ 0,90 m; panela (base 0,885), chaleira e chama azul apoiam nele |
| Geladeira antes (4,02/−12,55) | 0,72 × 1,84 × 0,68 m | portas/friso/puxadores/ímãs/foto/recado na face −X |
| Cama antes × depois (−3,55/−13,9) | estrado 1,40 m × ferro 1,34 m de largura, 2,06 m | mesma cama nas duas eras; colchão sujo topo 0,62, mochila apoia a 0,66 |
| Guarda-roupa (−4,0/−11,6) | 0,7 × 2,1 × 1,6 m | antes portas/molduras; depois portas abertas, roupa caindo, gaveta aberta |
| Escrivaninha (−3,4/−12,2) | tampo 1,4 × 0,7 m a 0,77 m | caderno/livro/luminária/porta-retrato/caneca/carregador; loot pano a 0,78 |
| TV antes / depois | plana 1,45 m no rack × tubo CC0 caído | tarja/manchete na face do sofá; depois rack quebrado + antenas tortas |
| Balcão do mercado (36,2/−7,6) | 2,65 × 1,10 × 0,85 m | tampo a 1,10 m; pistola do gameplay apoia a 1,16 m em 36,6/−7,5 (trecho livre) |
| Gôndolas (36,6/39/41,4, −10,5) | 1,9 × 1,6 × 0,52 m | topo a 1,60 m; loot pano/álcool apoia a 1,62 m |
| Freezer (42,3/−9,2) | 1,9 × 0,9 × 0,92 m | kit incompleto apoia a 0,92 m na metade fechada |

Colisão dos CC0 é em unidades do modelo e escala com a raiz
(`construtor.modelo_cc0`): conferida peça a peça contra o AABB
visual (sofá 2,05×0,72, mesa 1,45×0,89, cama 1,22×2,0, fogão
0,76×0,61, estante 0,43×1,20) — fiel, sem parede invisível e sem
atravessar móvel. Scan de cápsula r = 0,34 m no harness confirma
os centros dos móveis ocupados e as rotas livres.

## Correções desta frente

1. **Quarto selado (rota)**: a divisória x = −1,2 era contínua e o
   único acesso era a fresta de 0,5 m entre braço do sofá e
   divisória — a cápsula de 0,68 m não passava e a mochila
   (interação a 1,7 m) era inalcançável a pé. Agora há vão de
   porta de 1,15 m (z −11,35..−10,2) com batente/verga, folha
   aberta encostada na divisória no antes e arrancada encostada na divisória no
   depois. Espelho/rodape saíram do vão.
2. **Geladeira caída invadia fogão e mesa**: deitava ao longo de Z
   (1,7 m num vão de 0,68 m). Agora caiu de costas pra cozinha
   (comprimento em X, topo na parede leste), porta do freezer
   fechada, porta principal arrancada no chão a oeste, cavidade
   com prateleiras/potes, vedação, dobradiças, pés e poças do
   degelo. Cadeira torta e pratos quebrados saíram de baixo dela;
   pilha de entulho que estava dentro dela e outra dentro do
   criado-mudo foram removidas.
3. **Mercado: era e bloco**: gôndolas/balcão/freezer/produtos
   tombados não tinham tag de era e apareciam dentro do mercado
   funcionando do prólogo, atrás de uma parede branca
   ("InteriorAceso"). Agora o depois é raiz `era_depois` e o antes
   tem interior de verdade nos mesmos lugares: gôndolas retas e
   cheias, balcão limpo, registradora fechada, freezer fechado,
   luminárias de teto, placa de corredor. Gôndola deixou de ser
   bloco sólido: laterais, painel, 4 prateleiras dos dois lados e
   produtos sem marca (caixa/lata/garrafa com faixa de rótulo
   lisa; depois com buracos e poeira). Balcão ganhou vitrine com
   potes, gaveta do caixa aberta e vazia; registradora com
   display/teclas/gaveta; freezer com tampa aberta, gelo e poça;
   produtos caídos variados, cacos da vitrine, poeira no piso,
   caixa de papelão e saco rasgado nos cantos (sem colisão, fora
   da rota). Carrinhos (tombados e enfileirados) viraram cesto
   aramado com alça e rodinhas.
4. **Objetos enterrados/flutuando**: xícaras a 0,56 m dentro da
   mesa de 0,75 m → prateleira da cozinha com potes; jornal
   queimado a 0,53 m dentro da mesa → tampo a 0,79 m; lixeira
   atravessando a cadeira do Josias → canto oeste da cozinha.
5. **Duplicados entre eras**: quadro da família (parede + caído ao
   mesmo tempo) → só-antes na parede, depois marca clara + prego e
   o caído no chão; cortina íntegra + queimada sobrepostas →
   íntegra só-antes (pregas estreitas, lê tecido) e queimada
   depois; luminária da escrivaninha acesa depois da bomba →
   antes acesa, depois apagada/empoeirada/torta.
6. **História e leitura**: relógio de parede completo (aro, 12
   marcas, dois ponteiros parados às 19h07 nas duas eras, vidro
   rachado depois); violão com boca/braço (era esfera achatada);
   mochila antes/item com bolso, fecho e alças (era bloco verde);
   porta-retrato, caneca e carregador na escrivaninha; travesseiro
   sujo na cama de ferro; antenas tortas na TV de tubo; poeira
   assentada nos tampos depois; fuligem da cozinha em manchas
   suaves (era retângulo duro); estrado/cabeceira da cama antes na
   largura da cama de ferro do depois.

## Adendo BK — piso da praça do farol

O piso visual `PracaFarolCores` era plataforma de 0,20 m sem
colisão sobre o chão físico y = 0 (anéis a 0,21–0,235, caminhos e
pedra portuguesa a 0,24): pés enterrados ~0,2 m na praça inteira,
enquanto suprimentos/carro/estrutura assumem y = 0. Agora o topo
visual fica a 0,02 m, disco a 0,025 m, anéis a 0,032/0,037/0,042 m
e caminhos/pedra a 0,047 m — degraus de 5 mm entre camadas,
legíveis sem z-fight e com o pé no chão; props da praça
(pergolado, bancos, luminárias, quiosque, parque, academia,
bicicletário, bebedouro, mastro, ixora) assentam a 0,02 m em vez
de flutuar a 0,20 m. Comentário da saída leste corrigido para a
estrutura aberta vigente em 69,0. Prova no harness: raio pra baixo
no centro/anéis/pedra/faixas (chão físico y ≈ 0) + AABB do piso
visual (topo < 0,06 m) + capturas `praca_pes_depois`/
`praca_geral_depois`.

## Draws (fusão W respeitada)

Detalhe novo entra fundido: interior do mercado depois = 1 Malha
(+ vidro da vitrine), antes = 1 Malha (+ luminárias emissivas),
carrinhos = 1 Malha por era; relógio/violão/gaveta/antenas/
carregador/batente = 1 Malha cada. Peça de era fica sob raiz
`era_antes`/`era_depois` (fora da fusão entre eras, como já era);
colisão nunca é fundida. Contagem de GeometryInstance visíveis
com centro no interior (harness, mesmo código de contagem nos
dois lados): casa 126 → 126 (antes) e 137 → 136 (depois);
mercado 19 → 14 (antes) e 28 → 25 (depois). Nenhum draw subiu.

## Prova

- Capturas antes/depois, mesmos 13 enquadramentos (sala, jantar,
  cozinha/fogão, quarto, sala/cozinha/geladeira/quarto depois,
  mercado antes/depois/balcão, praça pés/geral depois) em
  `~/workspace/frente-bd-capturas/{antes,depois}/`, logs ao lado.
  Baseline (código anterior no mesmo harness): quarto/mochila e
  escrivaninha inalcançáveis, topo visual da praça a 0,240 m.
- Scan BFS de cápsula (r = 0,34 m, grade 0,1 m) era depois, tudo
  PASS: spawn → porta, foto, mesa, quarto/mochila, escrivaninha,
  fogão; entrada do mercado → balcão/pistola, gôndolas, freezer,
  fundo; centros de sofá/mesa/cama/geladeira/balcão/gôndola/
  fogão/guarda-roupa ocupados; praça: chão físico y = 0,000 em 6
  pontos (centro/anéis/pedra/faixas) e AABB do piso visual com
  topo a 0,047 m. `BD_FALHAS=0` no log final.
- Boot gameplay headless (`qa_playthrough --cenario=novo`,
  cópia isolada) exit 0 com 0 `SCRIPT ERROR`; troca de era ×2 e
  sinal de qualidade com o mundo fora da árvore (adendo AV:
  guarda `is_inside_tree()` + desconexão no `_exit_tree` +
  reconexão no `_enter_tree`) provados headless sem
  `SCRIPT ERROR`.

## Limites

- Assento do sofá/cadeira é leitura do modelo CC0 (≈0,45–0,47 m),
  não medição de vértice; quem manda é o print no aparelho com os
  atores sentados.
- TV do antes é plana e a do depois é de tubo (catálogo CC0):
  lê como troca de aparelho, não o mesmo objeto quebrado.
- Poeira é filme translúcido nos tampos + partículas existentes;
  não há decal de poeira por móvel.
- Mercado antes não tem clientes/funcionário (fora do escopo:
  prólogo não entra na loja).
- Capturas são llvmpipe/OpenGL na VM: provam enquadramento e
  leitura, não desempenho nem o visual final no iPhone/Xogot.
