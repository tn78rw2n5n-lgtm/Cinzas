# Onda 21 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação/personagem. Tema: peças do rosto na
superfície certa de cada asset (landmark z copiado entre
masculino e feminino enterrava num e flutuava no outro),
óculos do Kaick, barba na garganta, cabelo/costeleta dentro
da cabeça, calota recolhida e gola/bainha serrilhadas.
Arquivo de jogo mexido: `scripts/corpo_mint.gd`. QA
`docs/ferramentas/qa_24h_animacao21.gd/.tscn`.
Roteiro/falas intactos; `personagem.gd`/`gameplay.gd`/
`mundo.gd` não tocados nesta onda. Nada publicado.

## Retomada após erro (estado encontrado)

O trabalho parcial existia e foi aproveitado, não refeito:
QA 21 escrito, implementação da onda no `corpo_mint.gd`,
23 capturas "antes" e só 4 capturas "depois" (elenco e
rosto/perfil/3-4 do Marley) — a rodada tinha parado no
meio das capturas, sem este documento. Na retomada o QA
passou de primeira (22/22), mas a captura parcial mostrava
defeitos que o QA não pegava, corrigidos nesta retomada:
sobrancelha lendo só pontinhos escuros na testa, estrela
de pele no peito/ombro apesar da `gola21` parcial, bainha
ainda serrilhada e costeleta como risco vertical na
bochecha (perfil). A primeira correção da bainha ainda
pintou o pulso dos braços como pulseira no elenco —
detectado na captura e contido por |x| antes de fechar.

## Auditoria (superfícies medidas no asset)

- **Landmark z único, superfícies diferentes**: olho
  M z=0,104 / F z=0,089; sobrancelha M 0,109–0,118 /
  F 0,070–0,086; boca M 0,116 / F 0,095. Antes: íris
  M 0,1034 (enterrada) e F 0,0984 (flutuando ~9 mm);
  fio M 0,107 (enterrado) e F 0,101 (flutuando 15–31 mm);
  lábio M 0,109 (enterrado ~7 mm) e F 0,102 (flutuando).
- **Óculos do Kaick enterrados**: aro em z=0,1045 contra
  testa/bochecha 0,107–0,111 e raio externo de 24,5 mm —
  só o arco de baixo aparecia (rosto_kaick "antes").
- **Barba na garganta nos tipos 2/3/4** (Josias/Marley/
  Kaick): o fundo fixo da máscara pintava a frente do
  pescoço; no Kaick lia retângulo preto abaixo do queixo.
  O tipo 1 (Amaric) já tinha a correção na onda 20.
- **Cabelo dentro da cabeça**: costeleta em x=0,0545
  (lateral da cabeça M x 0,092–0,103), mecha lateral da
  Marquise em x=0,0735 (lateral F x 0,105–0,115) e cabelo
  longo em z=-0,080 (nuca z=-0,125) — a pele vazava por
  fora da mecha no perfil.
- **Calota recolhida**: a borda recolhia 15 mm para dentro
  e expunha a fronteira de zona cabelo/pele em triângulos
  claros nas têmporas/nuca.
- **Gola/bainha**: triângulos de pele da fronteira de zona
  como estrela clara no peito/ombro e dente de serra
  escuro na barra da camisa.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao21` (novo, +5 asserções na retomada) | **27 pass / 0 fail** |
| `qa_24h_animacao20` | 23/23 |
| `qa_24h_animacao19` | 31/31 |
| `qa_24h_animacao18` | 39/39 |
| `qa_24h_animacao17` | 55/55 |
| `qa_24h_animacao16` | 34/34 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_mixamo` | 121/121 |

Zero `SCRIPT ERROR` em todos. Capturas antes/depois no
mesmo harness: `~/workspace/cinzas-capturas-24h-animacao21-antes/`
e `~/workspace/cinzas-capturas-24h-animacao21/` (23 PNG
cada: elenco, rosto/perfil/3-4 dos cinco, aceno de corpo
inteiro, mãos idle/celular/fotografia/xícara/palmas,
gesto de coceira; harness, não substitui o teste no
iPhone 13). No "antes" o aro do Kaick some na testa e a
garganta dele é um retângulo preto; no "depois" o aro
fecha o círculo sobre os olhos e a garganta limpou. A
sobrancelha do Marley, pontinhos na captura parcial da
retomada, lê faixa grossa contínua no fechamento.

Métricas medidas (antes → depois):

- Frente da íris: M 0,1034 → **0,1070** (superfície
  0,104), F 0,0984 → **0,0920** (superfície 0,089).
- Frente do fio da sobrancelha: M 0,107 → **0,1161**
  (superfície ~0,114), F 0,101 → **0,0742** (~0,070).
- Lábio superior / linha da boca: M 0,109 → **0,1158 /
  0,1173** (superfície 0,116), F 0,102 → **0,0955 /
  0,0952** (superfície 0,095).
- Aro do Kaick: z 0,1045 → **0,1125**, raio externo
  0,0245 → **0,0210**.
- Costeleta x 0,0545 → **0,0900** (normalizado);
  mecha lateral da Marquise x 0,0735 → **0,1019**;
  cabelo longo z -0,080 → **-0,1220**.
- Calota: max_x **0,1047**, borda lateral desce até
  y **1,7604** cobrindo a fronteira de zona, 10.560
  vértices (80×22, sem custo novo por frame).

## Itens reais

### Rosto — deslocamento por sexo medido (1–4)
1. **Olho por asset** (`dz_olho21` M +3,6 mm / F -6,4 mm):
   íris na superfície nos dois sexos, nem enterrada nem
   flutuando.
2. **Pálpebra/cílios/inferior por asset**
   (`dz_palpebra21` M +4,8 mm / F -5,5 mm): acompanham o
   globo sem cortar a íris; o piscar continua fechando.
3. **Sobrancelha por asset e com volume**
   (`dz_sob21` M +8,0 mm / F -27,9 mm; na retomada fio
   com escala z 0,16 → 0,30, altura 0,25 → 0,34×grossa,
   comprimento e espaçamento maiores): fio sobre a testa
   nos dois sexos, segmento interno à frente (glabella)
   e ponta recuando com a curvatura. Cor da Marquise
   escurecida (lia clara demais no close).
4. **Boca por asset e com volume** (`dz_boca21`/
   `dz_linha21`; lábios e linha mais altos na retomada):
   peça participa da fala no close sem flutuar no
   feminino.

### Óculos/cabelo/costeleta (5–8)
5. **Aro do Kaick +8 mm e menor** (raio externo
   24,5 → 21,0 mm, ponte/haste acompanhando): círculo
   inteiro à frente do rosto, proporcional.
6. **Costeleta na superfície** (x 0,0545 → 0,090) e, na
   retomada, **faixa com largura frente-trás** em vez de
   risco vertical solto na bochecha.
7. **Cabelo longo atrás da nuca** (z -0,080 → -0,112 na
   base, descendo pelas costas).
8. **Mecha lateral da Marquise fora da bochecha**
   (x 0,0735 → 0,096 antes do morph).

### Shader — barba/gola/bainha (9–11)
9. **`garganta21` nos tipos 2/3/4**: fundo da máscara
   sobe atrás do queixo (como o tipo 1 na onda 20);
   cobertura do queixo preservada, pescoço limpo.
10. **`gola21` por elipse de abertura do pescoço**
    (retomada: a faixa parcial deixava a estrela de pele;
    agora tudo fora da elipse e abaixo do ombro é camisa,
    com termo próprio para o topo do trapézio/ombro sem
    pintar a mandíbula): gola redonda fechada no peito,
    clavícula e ombro.
11. **`bainha21` sobre a fronteira inteira** (retomada:
    faixa y 0,965–1,06 sobre camisa e calça, borda
    inferior reta em y~0,98, contida em |x| < 0,20 para
    não pintar o pulso): barra da camisa sem dente de
    serra no elenco.

### Calota (12)
12. **Raios +3 mm e borda sem recolher 15 mm** (recolhe
    5 mm): a calota cobre a fronteira de zona
    cabelo/pele nas têmporas e na nuca.

## Limites honestos

- A gola fechou, mas ainda sobram triângulos claros
  pequenos no topo do ombro e na borda da abertura no
  close (fronteira de zona da malha; shader pinta por
  cima, não move vértice).
- A sobrancelha da Marquise ainda lê fina e clara perto
  da do Marley (fio F sobre superfície bem mais recuada;
  engrossar mais flutua no perfil).
- O bigode/cavanhaque do Kaick ainda lê barra preta
  sobre a boca (máscara em shader, sem volume de fio) —
  a garganta limpou, a forma é rodada própria.
- Mechas laterais da Marquise ainda mostram aba de pele
  clara dos lados do rosto no close e a calota ainda tem
  canto poligonal na têmpora no perfil.
- Olho continua lendo pálido no harness em luz forte e a
  mão continua a do Mint (palma plana, dedos fundidos no
  close), como registrado nas ondas anteriores.
- Avançar as peças do rosto por sexo invalida asserções
  antigas de "peça recuada" dos QA das ondas 3–14; a
  régua vigente é a do QA 21 (frente da peça na
  superfície medida de cada asset).
