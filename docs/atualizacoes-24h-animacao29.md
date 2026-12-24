# Onda 29 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: faixa preta/clara da
linha do cabelo, losango claro da gola, pontinhos rosa
sob a boca, barba em manchas, sobrancelha-barra, aro do
Kaick enterrado de um lado, mecha-protetor da Marquise,
costeleta-palito, pele laranja e rachadura de normal
map — limites das capturas da onda 28.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao29.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 28)

- **Cabelo**: faixa preta de "tiara" nos homens e faixa
  clara ondulada no Josias entre a borda da calota e a
  testa; testa enorme sob capacete flutuante (calota
  elipsoide ~2 cm à frente da testa); franja reta da
  Marquise e mechas como protetor de orelha; costeleta
  do Josias como palito/oval claro ao lado da orelha.
- **Gola/roupa**: losango claro facetado no peito sob a
  gola, triângulos de pele no ombro/costas e laranja na
  axila, barra da camisa com dente escuro em zigzag,
  rachaduras pretas de normal map em braço/camisa/calça.
- **Rosto**: pontinhos rosa sob a boca do Amaric/Kaick,
  boca da Marquise apagada, boca vermelha solta do
  Josias, barba do Amaric em duas manchas laterais,
  cavanhaque do Marley em borrão, sobrancelha-barra,
  olho-ponto, pele laranja saturada.
- **Óculos**: aro do Kaick completo de um lado e
  enterrado do outro, sobrancelha atravessando a
  moldura.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa29-animacao`)
por causa das ondas paralelas; o arquivo real estava
idêntico ao da cópia ao aplicar (md5 conferido
antes/depois).

| QA | Resultado |
|---|---|
| baseline antes do patch (harness novo) | 9 fails medidos (+4 réguas apertadas depois) |
| `qa_24h_animacao29` (novo, +14 asserções sobre o 28) | **109 pass / 0 fail** |
| `qa_24h_animacao28` (regressão) | **95 pass / 0 fail** |

Zero `SCRIPT ERROR`/`SHADER ERROR` nas rodadas
fechadas. Erros pegos e corrigidos no caminho:
comentário após continuação de linha `\` (parse error,
2×), `#` dentro da string do shader (SHADER ERROR) e
uma v1 do gate da testa que pintava careca no topo —
revertida na v2 antes de fechar. Capturas antes/depois
no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao29-antes/` e
`~/workspace/cinzas-capturas-24h-animacao29/` (23 PNG:
elenco, rosto/perfil/3-4 dos cinco, aceno, mãos
idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13).

Métricas medidas (antes → depois):

- Borda frontal da calota: y 1,8107 → **1,8010**;
  lateral max_x 0,1011 → 0,1006.
- Sobrancelha do Marley: escala_y 0,390 → **0,352**.
- Pupila: raio 0,0022 → **0,0019**; pálpebra y
  0,0104 → 0,0108.
- Lábio inferior: y −0,0024 → **−0,0012**.
- Pele do Marley: r−b 0,155 → **0,135** (dessaturada).
- `barba_forca`: Marley 0,56 → **0,63**, Amaric
  0,79 → **0,84**, Kaick 0,76 → 0,80.
- Aro do Kaick: centro z 0,1155 → **0,1185**,
  escala_y 0,82 → 0,78.
- Mecha da Marquise: z −0,0637 → **≤−0,068**,
  escala_z 0,34 → 0,29.
- Boca da Marquise: luminância 0,323 → **≤0,31**.

## Itens reais

### Cabelo (1–4)
1. **`testa29`**: zona cabelo da malha vira pele só
   abaixo da borda da calota e até a têmpora — sem
   banda preta/clara entre calota e testa (a v1 que
   pintava careca foi revertida).
2. **`cabelo29` calota encosta**: centro recua, raios
   menores e volume contido — menos capacete flutuante
   e avesso da borda lendo faixa.
3. **Linha frontal desce** (Marquise mais): testa
   menos enorme; borda funde sem faixa.
4. **Mecha da Marquise** mais atrás e fina, sem
   protetor de orelha; **costeleta** recuada p/ a
   orelha, faixa larga e cor assentada, Josias curta —
   sem palito claro.

### Gola/roupa (5–8)
5. **`gola29` tom**: pintura da gola no tom exato da
   camisa, sem razão da textura da pele que desenhava
   o losango claro; compensação da face p/ cima forte
   na frente e contida nas costas.
6. **`gola29` centro/ombro**: centro do peito e topo
   do ombro/costas fecham a fronteira de mistura —
   sem triângulo de pele nem losango.
7. **`manga29`/`bainha29`**: axila sem triângulo
   laranja (sem pintar o antebraço de punho claro) e
   barra da camisa fechando o dente escuro da calça.
8. **Normal map contido** (pele 0,045→0,028, roupa
   0,07→0,042): sem rachadura preta em braço/roupa;
   anel da gola no tom da camisa.

### Barba/boca (9–12)
9. **`barba29` Amaric**: centro/lateral fundem,
   bochecha presente, bigode forte e cor de barba
   legível — cheia, não duas manchas.
10. **Cavanhaque presente**: patch/ligação/bigode do
    Marley e do Kaick mais fortes, grisalho sem apagar
    o centro.
11. **`boca29` forma**: lábio inferior assentado/
    recuado e linha mais curta — sem pontinho rosa sob
    a boca; boca feminina emerge.
12. **`boca29` cor**: lábio dessaturado nos cinco,
    boca da Marquise presente e Josias sem boca
    vermelha solta.

### Olho/pele/óculos (13–16)
13. **`olho29`**: pupila menor e pálpebra abre —
    menos ponto preto em slit.
14. **Sobrancelha fina** no Marley/Kaick, sem barra
    (Amaric/Josias/Marquise mantêm a régua antiga).
15. **`pele29`**: pele dessaturada nos cinco, sem
    laranja saturado.
16. **Óculos do Kaick** avançam, descem e ovalizam —
    aro fora do rosto dos dois lados, sobrancelha fora
    da moldura.

## Limites honestos

- A faixa da borda da calota diminuiu (sumiu no
  Amaric) mas ainda lê no Marley/Kaick e a faixa clara
  do Josias persiste no perfil: a calota elipsoide não
  acompanha a testa da malha, e a linha do cabelo do
  Amaric agora mostra triângulos em zigzag.
- O losango da gola ficou bem mais leve, mas a
  fronteira de zona ainda lê no close; triângulos de
  pele no ombro/costas do Josias continuam.
- Barba do Amaric ainda concentra nas laterais do
  ângulo da mandíbula; pontinho sob a boca quase
  sumiu, mas o lábio continua elipsoide sobre malha
  esparsa. Boca da Marquise segue discreta e a franja
  reta/capacete.
- Mãos-pá, flap da calça e poses (aceno/coceira) são
  de `personagem.gd`/malha e não foram tocados nesta
  onda; a captura `maos_idle` saiu em pose de gesto
  pelo tempo de frame sob carga das ondas paralelas.
- Regressão completa das ondas 16–27 não rodou nesta
  rodada (só a 28, 95/0). O julgamento continua sendo
  o teste no iPhone 13.
