# Onda 18 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação. Tema: corrigir o ombro Z das animações
antigas de duas mãos (limite registrado na onda 17) e polir
rosto/barba/mãos. Arquivos de jogo mexidos:
`scripts/personagem.gd` e `scripts/corpo_mint.gd`. QA novo
`docs/ferramentas/qa_24h_animacao18.gd/.tscn`; asserção da
barba do `qa_24h_animacao17` atualizada p/ o marcador novo.
Roteiro/falas intactos; `gameplay.gd`/`mundo.gd` não tocados.
Nada publicado.

## Auditoria (antes de mexer)

Distância entre pulsos das **635 animações procedurais**
(658 no catálogo, Mixamo fora) em 5 fases, harness próprio:
a convenção antiga (ombro Z p/ fora + cotovelo Y fraco)
deixava as mãos longe segurando o mesmo objeto —
`mexer_celular` 0,76 m, `olhar_fotografia` 0,76 m,
`digitar` 0,88 m, `segurar_volante` 1,08 m e
`bater_palmas` **nunca abaixo de 0,75 m** (palma no ar).
Mediana das medianas do catálogo: 0,97 m.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao18` (novo) | **39 pass / 0 fail** |
| `qa_24h_animacao17` | 55/55 |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR`. Capturas antes/depois no mesmo
harness: `~/workspace/cinzas-capturas-24h-animacao18-antes/`
e `~/workspace/cinzas-capturas-24h-animacao18/` (23 PNG
cada: elenco, Amaric frente/perfil/3-4, close das mãos no
celular, cada duas-mãos na fase de trabalho; harness, não
substitui o teste no iPhone 13).

Métricas medidas no QA novo (antes → depois):

- Duas mãos no mesmo objeto: celular 0,76 → **0,42 m**,
  fotografia 0,76 → **0,28**, digitar 0,88 → **0,48**,
  ler livro 0,68 → **0,31**, folhear 0,77 → **0,28**,
  envelope 0,77 → **0,28**, carta 0,87 → **0,32**,
  examinar objeto 0,70 → **0,33**, xícara na janela
  0,62 → **0,19**, volante 1,08 → **0,50**, lavar louça
  0,71 → **0,32**, comer 0,62 → **0,30**.
- `bater_palmas`: mínimo do ciclo 0,75 → **0,31 m** (as
  mãos se encontram).
- Direção do dedo (pulso→indicador): |x| 0,77–0,89
  (p/ fora, nadadeira) → **0,48–0,70** com z 0,65–0,80
  (p/ frente/cima) nas ações medidas.
- Largura intencional preservada: jornal aberto 1,09 m,
  caixa de papelão 1,01, abraço 1,01, dança a dois 1,35,
  sacudir roupa no varal 1,11, caminhar e sentar à mesa
  inalterados (mínimo de apoio 0,51 m, sem cruzar).
- Catálogo: 351 das 635 procedurais mudaram a mediana
  > 0,05 m; mediana das medianas 0,97 → 0,77 m; nenhum
  colapso novo abaixo de 0,10 m além de
  `apagar_borracha_caderno` (mãos se tocando na borracha,
  0,097 m no mínimo).
- Dedo: pivô do indicador x 0,293 → **0,352** (pulso em
  0,290); flexionar 0,65+0,45 rad move a ponta
  0,146 → **0,078 m** e a palma 0,000 m.

## Itens reais

### Ombro Z / cotovelo Y — correção sistêmica (1–5)
1. `_corrigir_ombro_z_18` roda na montagem do catálogo
   (antes de fundir o Mixamo, que não é tocado) e corrige
   só o quadro em que a anatomia pede trabalho de duas
   mãos: dois ombros à frente (x < −0,36), dois cotovelos
   dobrados (x < −0,40) e antebraços angulados p/ dentro
   (cotovelo Y com sinal de entrada). Locomoção, sentado,
   uma mão só e braço ao lado do corpo não disparam — o
   limiar do ombro protege a pose sentada à mesa
   (−0,32/−0,30, mãos apartadas na mesa).
2. Ombro Z vira pequeno p/ dentro
   (`0,20·|Z| + 0,02`, teto 0,16) preservando a variação
   autoral comprimida: o quadro de contato das palmas
   (Z 0,20) continua mais fechado que o de abertura
   (Z 0,44). Só inverter o sinal com a magnitude antiga
   juntava os pulsos mas mantinha os dedos p/ fora.
3. Cotovelo Y acompanha (`1,5·|Y| + 0,20`, teto 0,85):
   sem girar o antebraço p/ dentro, os pulsos juntam e
   os dedos continuam apontando p/ fora como nadadeira
   (close do celular). É o conjunto que junta e orienta;
   `celular_duas_maos` (cotovelo Y 0,78 autoral) já
   apontava p/ cima e serviu de referência.
4. A família já corrigida (ações da onda 17,
   `celular_duas_maos`) entra na mesma regra de orientação
   — `segurar_fotografia` tinha dedo |x| 0,77–0,83 —,
   exceto as que já se tocavam e afastariam ao
   transformar (`lavar_maos_pia`, `secar_maos_toalha`,
   `amarrar_cadarco`, `ajustar_camiseta`,
   `esfregar_rosto_cansaco`, `esfregar_bracos_frio`,
   medido na re-auditoria).
5. Exceções de largura intencional por nome: jornal,
   lençol/cobertor, abraço, espreguiçar, caixa/cesto/
   sacola/cadeira/regador carregados, dobrar camisa/
   toalha/pijama, corrimão, violão, vassoura/rodo,
   sentar/levantar com apoio, dança a dois, roupa no
   varal, cortina, quadro/mapa pendurados, arrastar mesa,
   puxar/balançar cadeira, escada, mangueira, rede e
   empurrar/apoiar na parede. Quadro que referencia a
   pose base compartilhada é duplicado antes de mutar
   (não vaza p/ `pe`/`sent_mesa`).

### Barba/rosto — `corpo_mint.gd` shader (6–9)
6. Amaric (tipo 1): a faixa da bochecha não flutua mais —
   o fundo da máscara desce até embaixo da linha da
   mandíbula (1,588, subindo só atrás dela e na frente
   do pescoço, p/ não descer pela garganta) e a lateral
   cobre até a orelha, sumindo só atrás dela. No perfil
   da onda 17 era um retângulo escuro com queixo e
   pescoço pelados embaixo.
7. Linha da bochecha sobe e conecta bochecha→queixo
   (`1,656 + 0,22·|x| − 0,22·(z−0,03)`, teto 1,680) com
   irregularidade de fio em dois eixos; de frente a
   barba lia em três manchas separadas (bochecha, bigode,
   queixo) com vão de pele nos cantos da boca.
8. Costeleta desce e funde na mandíbula (antes era um
   segundo retângulo separado por vão de pele no perfil)
   e o bigode afina (era barra preta grossa sobre o lábio).
9. Josias (tipo 2) e Kaick (tipo 4): mesmo fundo até a
   mandíbula (1,592/1,596) — o corte alto deixava a
   faixa rala/cavanhaque flutuando igual.

### Mãos — pivô dos dedos e unha (10–12)
10. **Pivô dos dedos na junta do dedo**: as juntas do
    conversor punham a base do dedo no pulso (x 0,293,
    pulso 0,290) e o meio abaixo da mão; flexionar
    girava o dedo inteiro num arco de ~13 cm em volta do
    pulso e arrastava a palma. Base (~52% pulso→ponta
    medida na malha, polegar 42%) e meio (~76%) agora
    moram no eixo pulso→ponta, com o mesmo encurtamento
    axial da malha (onda 17). Rest e bind usam a mesma
    junta efetiva: a malha em repouso não muda, só o
    pivô da flexão (vale p/ procedural e mocap).
11. Unha ancorada na junta efetiva (knuckle), menor
    (escala x 1,04 → 0,85), mais perto do tom da pele
    (luminância 0,66 → 0,58) e assentada 1 mm — lia
    ponto branco solto no close das mãos.
12. Tabela de pontas dos dedos compartilhada entre pivô
    e unha (uma fonte só; antes a unha tinha a própria
    cópia e podia dessincronizar da junta).

## Limites honestos

- No close, a mão continua sendo a do Mint: palma e dedos
  leem como lâmina fundida com dedos segmentados ao
  flexionar, não mão esculpida. Pulsos juntaram e dedos
  apontam p/ frente, mas a palma ainda fica plana p/ cima
  segurando celular/foto — orientação fina de pulso por
  ação é rodada própria com captura por ação.
- A barba melhorou a conexão, mas ainda lê mancha pintada
  no perfil/3-4 (máscara em shader sobre malha esparsa,
  sem volume de fio). Conferir no iPhone 13 antes de
  anunciar salto.
- A correção sistêmica mexe em 351 animações de uma vez:
  as exceções foram medidas na re-auditoria, mas ação
  larga fora da lista pode ter fechado demais — o QA
  trava os casos conhecidos (jornal/caixa/abraço/dança/
  varal/sentar), não o catálogo inteiro.
- Flap triangular da calça no quadril continua visível
  nas capturas (defeito pré-existente da malha, fora
  desta frente).
