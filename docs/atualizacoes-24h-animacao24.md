# Onda 24 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: triângulo de pele da
gola V solto no peito, cavanhaque do Marley ainda moeda
oval separada da boca, sobrancelha 30 mm acima do olho
em arco grosso/pontinhos, olho do Amaric fechado, faixa
da calota, mecha da Marquise em protetor de orelha,
óculos do Kaick dominando o rosto e elenco inteiro de
tênis branco genérico — limites das capturas da onda 23.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao24.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Auditoria (capturas da onda 23)

- **Amaric/Josias**: triângulo laranja de pele solto no
  peito, separado do pescoço por faixa de camisa. Causa:
  a gola V do shader descia até y 1,44 e a faixa da
  `gola21` cortava o topo dela.
- **Marley**: cavanhaque oval escuro separado da boca
  por faixa de pele; sobrancelha arco preto grosso
  (~8,7 mm) flutuando 30 mm acima do olho; losango
  preto na têmpora no perfil; ponto preto na orelha.
- **Amaric**: olho fechado/pálido (supercílio do morph
  enterrando o globo), barba só nas laterais com centro
  pelado em contorno de focinho, faixa preta da calota
  na testa.
- **Marquise**: sobrancelha em dois pontinhos, mecha
  lateral em protetor de orelha com ponta no ombro,
  franja-bloco, boca invisível, camisa verde brilhante.
- **Josias**: faixa cinza ondulada da calota, olho
  esbugalhado, boca em risquinhos vermelhos, pele
  estourando amarela.
- **Kaick**: aro redondo enorme dominando o rosto,
  cavanhaque em pilares de ferradura.
- **Elenco**: tênis branco genérico em todos, riscos
  pretos de dobra/costura na camisa, rosto estourado
  pelo fill/rim do shader.

## QA (Godot 4.3, xvfb/opengl3, `--fixed-fps 60`)

Rodado em cópia isolada (`~/workspace/.qa24-animacao`)
por causa das ondas paralelas na mesma máquina.

| QA | Resultado |
|---|---|
| `qa_24h_animacao24` (novo, +10 asserções sobre o 23) | **52 pass / 0 fail** |
| baseline antes do patch (mesmo harness) | 42/42 |
| `qa_24h_animacao23` (regressão) | **42/42** |

Zero `SCRIPT ERROR`/`SHADER ERROR` (um parse error por
comentário depois de `\` foi pego no `--check-only` e
corrigido antes de capturar). As duas primeiras
rodadas bateram o timeout de 260–280 s depois dos PASS
e das capturas (máquina dividida com ondas paralelas);
a rodada final fechou limpa: QA24 exit 0 com 52 PASS
e regressão do QA23 42/42.
Capturas antes/depois no mesmo harness:
`~/workspace/cinzas-capturas-24h-animacao24-antes/` e
`~/workspace/cinzas-capturas-24h-animacao24/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno,
mãos idle/celular/fotografia/xícara/palmas, coceira;
harness, não substitui o teste no iPhone 13). A
primeira captura "depois" ainda mostrava olho do
Amaric em pontinho, fronteira de zona exposta na
testa (calota subida demais) e cavanhaque separado —
avanço do globo subiu para 6 mm, calota voltou a
cobrir a fronteira cobrindo a têmpora e a ligação do
cavanhaque engrossou/encostou no lábio; recapturado.

Métricas medidas (antes → depois):

- Gola V: fundo y 1,44 → **1,505**, largura 0,055 →
  **0,034**, pele ×0,80 → **×0,72** a 0,75 de força.
- Sobrancelha: centro 30 mm → **21 mm** acima do olho
  (y do nó 0,2259 → **0,2169**), espessura escala_y
  Marley 0,51 → **0,42**, frente do fio M 0,1164 →
  **0,1176** / F **0,0749** (superfície 0,114 / 0,070).
- Calota: max_x 0,1047 → **0,1009**, raio z 0,133 →
  **0,128**.
- Óculos: raio externo 0,0210 → **0,0190**.
- Calçado Marley: luminância ~0,74 → **0,304**.

## Itens reais

### Gola/peito (1–3)
1. **`gola24`**: V raso e contíguo ao pescoço (fundo,
   largura e sombra acima); gola quadrada da Marquise
   idem (y 1,498–1,550, pele sombreada).
2. **Abertura da gola menor e borda suave** (elipse
   x/0,042, smoothstep 0,68–1,50): menos triângulo
   claro serrilhado no pescoço/ombro.
3. **Riscos da camisa contidos**: normal map da roupa
   0,22 → 0,15, dobra do cotovelo/axila/costura do
   ombro/bainha da manga com metade do escurecimento,
   textura da roupa apertada (razão 0,72–1,28 →
   0,78–1,18).

### Barba (4–7)
4. **Marley (`barba24`)**: patch menor (raio x 0,024 →
   0,019), mais alto (centro 1,642, encostando no
   lábio), borda quebrada por fio senoidal e ligação
   estreita sob o lábio (`liga24`) — sem moeda solta.
5. **Amaric**: bochecha frontal cheia (`bochecha24`),
   buraco da boca menor (raio 0,030×0,013 →
   0,026×0,011) e grisalho contido (fio da textura
   0,50 → 0,26, queixo 0,16 → 0,10, teto 0,80 → 0,55)
   — barba cheia contínua, centro não apaga.
6. **Kaick**: pilares da ligação a 0,55 de força e
   cavanhaque a 0,92 — ferradura suave.
7. **Josias**: barba mais escura (0,48 → 0,40) e mais
   presente (força 0,55 → 0,62).

### Sobrancelha/olho/boca (8–12)
8. **Sobrancelha desce 9 mm** nos dois sexos e afina
   (base 0,34 → 0,28, taper da ponta 0,38 → 0,45,
   cor do Marley 0,07 → 0,11): faixa perto do olho,
   não arco flutuante. Josias engrossa (1,25 → 1,45)
   para a grisalha manter presença.
9. **Pontas emergem**: slope M 0,0032 → 0,0022 e F
   invertido (−0,0010, pontas avançam e centro recua).
10. **Olho do Amaric abre**: globo avança 6 mm (Josias
    1 mm), pálpebra/cílios acompanham 0,7×, pálpebra
    sobe (y 8,8 → 10,2 mm) e afina (0,17 → 0,14),
    globo mais aberto (escala_y 0,86 → 0,92), íris do
    Amaric clareia e a do Josias escurece, supercílio
    do morph recua (Amaric 0,95 → 0,80, Marley
    0,85 → 0,75).
11. **Boca lê**: lábios com mais corpo, linha mais
    larga e fina (1,30×0,11 → 1,36×0,09), lábio da
    Marquise/Josias mais escuro, Josias com lábio
    0,1 → 0,3 e boca 1,02 → 1,10 de largura.
12. **Costeleta em faixa**: escala (0,22, comp, 0,42)
    → (0,18, comp×1,08, 0,50), x 0,086 → 0,084 e cor
    clareada 15% — sem ponto preto na orelha no perfil.

### Cabelo (13–16)
13. **Calota sem laje**: raios (0,105, 0,133) →
    (0,102, 0,128), recolhe da borda 5 → 7 mm e
    cobertura da têmpora (+0,05 de alpha na diagonal)
    — losango escuro do perfil some.
14. **Faixa da borda por estilo (`cap24`)**: grisalho
    escurece 0,55 para fundir (sem faixa cinza
    ondulada; franja senoidal 0,0035 → 0,0012),
    curto só 0,30 (sem faixa preta), franja
    social/cacheado 0,005 → 0,0022.
15. **Linha do cabelo**: entradas do Josias sobem
    (−0,24), franja da Marquise sobe (−0,08) sem
    expor a fronteira de zona em zigzag.
16. **Marquise**: mecha lateral folha estreita
    (escala_x 0,72 → 0,56), mais atrás (z −0,038),
    ponta acima do ombro (descida 0,21 → 0,19) e
    costas com menos massa (1,22 → 1,10).

### Cor/identidade (17–20)
17. **Calçado por identidade** quando a opção não
    manda: Marley/Amaric/Kaick escuros, Marquise
    marrom claro, Josias cinza — fim do tênis branco
    genérico no elenco.
18. **Pele sem estourar**: Josias 0,64/0,48/0,36 →
    0,58/0,43/0,32, Marquise e Marley um tom abaixo,
    fill de rosto 0,06 → 0,03 e rim 0,04 → 0,022.
19. **Roupa dessaturada**: camisa da Marquise
    0,22/0,45/0,42 → 0,20/0,38/0,36, camisa do Josias
    um tom abaixo, mecha clara do cabelo contida
    (shader 0,14 → 0,08, calota do Marley 0,10 → 0,07).
20. **Óculos proporcionais**: aro 21 → 19 mm de raio,
    formato mais retangular (1,14×0,88), lente e ponte
    acompanhando, haste na borda do aro.

## Limites honestos

- A sobrancelha da Marquise ainda lê pontinhos no
  close extremo (fio F sobre superfície recuada;
  avançar quebra a régua de frente da onda 22/23 —
  frente já em 0,0749 de 0,075).
- O cavanhaque do Marley encostou no lábio, mas ainda
  lê mancha oval escura no close (máscara em shader,
  sem volume de fio, como nas ondas anteriores).
- Sobram triângulos claros pequenos na borda da
  abertura da gola e resíduo faint do V no peito do
  Josias/Amaric no close (fronteira de zona da malha;
  o shader pinta por cima, não move vértice).
- Linha do cabelo ainda mostra fronteira de zona em
  alguns ângulos; mechas laterais continuam peças
  elipsoidais sobrepostas e a mão continua a do Mint
  (dedos da pose da xícara são da animação em
  `personagem.gd`, fora desta frente).
- Regressão completa das ondas 16–22 não rodou nesta
  rodada (só a 23, 42/42); fica para máquina livre.
