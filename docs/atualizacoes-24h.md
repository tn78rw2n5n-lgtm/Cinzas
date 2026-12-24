# Operação 24h — resumo final (2026-12-23 → 2026-12-24)

Meta combinada: **3.500 itens reais verificados em 24h**, roteiro/falas
intactos, item só conta se for mudança real verificada, número honesto
sem inflar. **Total final reconciliado: 5.069 itens** (recontagem doc a
doc abaixo; a meta fechou na onda 15, com 3.566). Entrega marcada para
2026-12-24 às 02:16 (America/Maceio). O veredito que conta continua
sendo o teste no iPhone 13/Xogot do autor — QA headless não substitui
o aparelho.

## O que mudou na tela

- **Rostos**: peças do rosto ancoradas no corpo (olho/sobrancelha/boca/
  cabelo junto à cabeça, sem peça flutuando fora do rosto), identidade
  por personagem (Marley, Amaric, Marquise, Josias, Kaick, vizinha)
  refinada onda a onda em `scripts/corpo_mint.gd`/`personagem.gd`.
  Limite honesto: é aproximação sobre o modelo Mint genérico, não
  escultura dos rostos das fotos; cabelo é calota com forma, não fios;
  mãos seguem o ponto fraco.
- **Casa grande e espaçosa**: planta maior, sala/cozinha/3 quartos/
  garagem/quintal com respiro entre móveis e cômodos, menos poluição
  visual; **escada nova acessível e 2º andar** jogável (bug da escada
  colada na parede corrigido); passagem cozinha/quarto 3 → garagem
  aberta e provada com player real nos dois sentidos (onda 35).
- **10 objetos bem feitos** inspecionáveis (não 34 mal feitos), cada um
  com animação/micro-cutscene própria, espalhados pelos cômodos:
  pegar fotografia, violão, papagaio, relógio, caderno, caixinha,
  mural, bancada, janela do 2º andar, xícara de café.
- **Cutscenes sem corte seco**: abertura (Marquise chama para jantar,
  Marley levanta do sofá, exploração livre), depois da janta o jogador
  controla, pega a xícara, sobe e só perto da janela começa a cena do
  café olhando a Farolândia (farol longe, crianças, cachorro, carros/
  motos, trilha leve); iluminação noturna azulada pela janela + luzes
  práticas, sem luz quente genérica.
- **Animação (frente maior) + Mixamo**: **23 clipes Mixamo** convertidos
  e integrados (`assets/animacoes_mixamo.json`: sentar/levantar de
  cadeira e assento, sentado conversando mesa/sofá, sentar rindo,
  pegar por altura, juntar objetos, levantar objeto/peso, beber café,
  abrir porta, falando ao celular, andar/correr/parar/virar, rifle,
  sentado com arma) com fallback procedural; repertório procedural
  enorme por cima (gestos, idle vivo, conversa, expressões, dedos,
  marcha/escada por identidade, transições sem salto). Só animação:
  2.265 itens + 44 de rostos.
- **Física/colisões**: colisões apertadas ao visual, passagens provadas
  com cápsula/player real, empurrões auditados, zero parede invisível
  (bloqueio só físico/natural).
- **Texturas CC0** reais (Poly Haven) embutidas como texto
  (`assets/texturas_cc0/*.jpg.b64.txt`, loader com fallback procedural):
  piso, parede, azulejo, madeira, couro, concreto, asfalto etc.
- **Otimização por nível gráfico** (Baixa/Média/Alta/Automática):
  fusão de malhas, MultiMesh, faixas de visibilidade/LOD por tamanho,
  luzes/áudio/partículas com alcance por nível, dedupe de material/
  forma, poda de vazio — medido por contagem de malha/nó/faixa no
  harness. FPS/calor reais só o iPhone 13 confirma.
- **Áudio/voz**: identidade melancólica original, áudio espacial por
  superfície, voz sintetizada com identidade por personagem (presença
  vocal, **não** é dublagem humana — dublagem real vem depois, se o
  jogo ficar bom).

## Recontagem honesta (doc a doc)

Método: soma dos totais declarados em cada `docs/atualizacoes-24h-*.md`
(onde o doc não declara total, contagem dos itens numerados; nas ondas
2–14 de animação os itens agrupados em linha contam um a um, como o
próprio doc declara). **Não** se soma o "acumulado da frente de
sistemas" (~4.296 no doc da onda 35) com as frentes paralelas: esse
acumulado já embute as outras frentes até certo ponto — somar de novo
seria dupla contagem. A reconciliação abaixo fecha com os acumulados
declarados no caminho (onda 13: 3.260; onda 14: 3.499; onda 15:
3.566, quando a meta de 3.500 fechou).

| Frente | Itens |
|---|---|
| Animação (ondas 2–35, sem 15 e 32) | 2.265 |
| Sistemas (ondas 2–35) | 1.663 |
| Casa (ondas 1–35, sem 15) | 944 |
| Áudio/performance (onda 1) | 56 |
| Cutscenes/interações (onda 1) | 52 |
| Rostos (onda 1) | 44 |
| Mixamo (21 na onda 1 + 13 nas levas seguintes, itens 22–34) | 34 |
| Integração onda 1 | 9 |
| Integração final (assento do Josias, abaixo) | 1 |
| Correção final pré-entrega (Kaick, abaixo) | 1 |
| **Total** | **5.069 / 3.500** |

| Onda | Itens | Acumulado | Frentes |
|---|---|---|---|
| 1 | 257 | 257 | audio-perf 56, casa 75, cutscenes 52, mixamo 21, rostos 44, integração 9 |
| 2 | 218 | 475 | animacao 133, casa 55, sistemas 30 |
| 3 | 233 | 708 | animacao 145, casa 66, sistemas 22 |
| 4 | 299 | 1007 | animacao 149, casa 57, sistemas 93 |
| 5 | 261 | 1268 | animacao 152, casa 40, sistemas 69 |
| 6 | 259 | 1527 | animacao 153, casa 31, sistemas 75 |
| 7 | 253 | 1780 | animacao 153, casa 23, sistemas 77 |
| 8 | 254 | 2034 | animacao 154, casa 22, sistemas 78 |
| 9 | 258 | 2292 | animacao 154, casa 21, sistemas 83 |
| 10 | 250 | 2542 | animacao 154, casa 21, sistemas 75 |
| 11 | 244 | 2786 | animacao 155, casa 21, sistemas 68 |
| 12 | 238 | 3024 | animacao 155, casa 20, sistemas 63 |
| 13 | 236 | 3260 | animacao 156, casa 15, sistemas 65 |
| 14 | 239 | 3499 | animacao 156, casa 15, sistemas 68 |
| 15 | 67 | 3566 | sistemas 67 |
| 16 | 68 | 3634 | animacao 25, casa 18, sistemas 25 |
| 17 | 66 | 3700 | animacao 30, casa 15, sistemas 21 |
| 18 | 54 | 3754 | animacao 12, casa 15, sistemas 27 |
| 19 | 60 | 3814 | animacao 14, casa 16, sistemas 30 |
| 20 | 67 | 3881 | animacao 9, casa 17, sistemas 41 |
| 21 | 69 | 3950 | animacao 12, casa 17, sistemas 40 |
| 22 | 75 | 4025 | animacao 11, casa 19, sistemas 45 |
| 23 | 93 | 4118 | animacao 14, casa 22, sistemas 57 |
| 24 | 97 | 4215 | animacao 20, casa 20, sistemas 57 |
| 25 | 93 | 4308 | animacao 16, casa 20, sistemas 57 |
| 26 | 75 | 4383 | animacao 16, casa 24, sistemas 35 |
| 27 | 71 | 4454 | animacao 14, casa 27, sistemas 30 |
| 28 | 79 | 4533 | animacao 16, casa 29, sistemas 34 |
| 29 | 81 | 4614 | animacao 16, casa 30, sistemas 35 |
| 30 | 83 | 4697 | animacao 16, casa 30, sistemas 37 |
| 31 | 77 | 4774 | animacao 12, casa 28, sistemas 37 |
| 32 | 58 | 4832 | casa 28, sistemas 30 |
| 33 | 72 | 4904 | animacao 12, casa 29, sistemas 31 |
| 34 | 75 | 4979 | animacao 16, casa 29, sistemas 30 |
| 35 | 75 | 5054 | animacao 15, casa 29, sistemas 31 |

Notas de reconciliação: não há doc de animação/casa da onda 15 (só
sistemas, 67) nem de animação da onda 32 (casa 28 + sistemas 30);
os 13 itens Mixamo das levas 3–4 (itens 22–34 do doc da frente)
entraram depois da onda 1 e estão fora do acumulado por onda acima
(5.054 + 13 + 1 da integração final + 1 da correção
final pré-entrega do Kaick = 5.069).

## Integração final

- **Assento do Josias (alerta da onda 35 casa)**: as cadeiras do sul da
  mesa encostaram 0,24 m para norte (SO em z=-14,01, almofada/âncora
  acompanharam em `lugares_mesa`), mas o ator Josias nascia/resetava em
  z=-14,25 hardcoded em `scripts/gameplay.gd` — sentado 0,24 m fora da
  cadeira. Corrigido nos dois pontos (nascimento e `_iniciar_prologo`)
  para z=-14,01, igual à âncora SO. Marquise serve em pé a oeste da
  mesa, sem assento sul. Nenhuma fala tocada. Item contado só por esta
  correção real verificada.
- **Roteiro intacto** (md5): `docs/prologo-roteiro-usuario.md`
  52a26ab66083fcf95e64cbcacdbd6116, `docs/capitulo1-roteiro-usuario.md`
  24e2fb50fe9803f0e1acd68f66db9ca0, `scripts/prologo.gd`
  7e5d07756d4fb632171d1faea91a9313, `scripts/capitulo1.gd`
  3b099cc4ff7f66702ddf90a6ba4af0b3. `scripts/mundo.gd` sem funções
  duplicadas.

## QA final (árvore assentada, cópia isolada)

Godot 4.3, cópia isolada `~/workspace/.qa-final-24h`, HOME isolado,
`--fixed-fps 60`, zero `SCRIPT ERROR` em todas as suítes:

- `qa_24h_sistemas35`: **49 PASS, 0 FAIL**.
- `qa_24h_casa35 -- tudo` (diag+rota): **35 ok, 0 falha**;
  `-- passagem`: **6/6, RESULTADO passagem ok** (corredor sul leste/
  oeste, desce oeste mesa, porta/entrada/norte quarto 3).
- `qa_24h_animacao35`: **175 pass, 0 fail**.
- `qa_24h_rostos`: **17 pass, 0 fail**.
- `qa_24h_mixamo`: **121 pass, 0 fail** (23 clipes).
- `qa_24h_cutscenes`: **99 passaram, 0 falharam**.
- `qa_24h_audio_perf`: **76 PASS, 0 FAIL**.
- Playthrough menu: **17/17**; ajudar (prólogo pulado): **60/60**;
  recusar (prólogo pulado): **60/60**.
- Playthrough bateria: **103 passaram, 0 falharam** (correção final
  pré-entrega, +1 item): as 2 falhas determinísticas do cenário
  Kaick ("retoma o acompanhamento" dist_final=5,03 m e "restore
  pós-Kaick" dist=6,45 m) foram corrigidas na raiz em
  `scripts/gameplay.gd` — teto de correr ao seguir atrasado >3,2 m,
  chegada suave sem desacelerar abaixo do ritmo do Marley andando e
  restore só aceitando posição salva a ≤3,6 m (senão ponto ao lado).
  Depois: retomada dist_final=2,90 m (min 1,54), restore dist=4,20 m;
  ajudar 60/60, recusar 60/60, `qa_24h_sistemas35` 49/49, zero
  SCRIPT ERROR em todas.

## Estado de publicação

Checkpoint publicado: `tn78rw2n5n-lgtm/Cinzas` main em
`c720666165f3306756cc4207b90a6e7526c532d8` (confirmado na integração
final). As ondas ~18–35 + esta integração estão **locais, não
publicadas**; o manifesto de lotes (diff por blob SHA local×remoto,
jogável primeiro, sem FBX/JPG crus, .pyc, capturas ou cópias de QA)
está em `~/workspace/cinzas-final-24h-lotes.json`, aguardando decisão
do coordenador/autor para enviar lote a lote com aprovação.

## Limites honestos

- FPS, calor, memória e qualidade percebida só o iPhone 13/Xogot do
  autor confirma; nada aqui promete AAA, Nanite, DLSS ou ray tracing
  (não existem neste renderer).
- Rostos são aproximação sobre modelo genérico; cabelo é calota com
  forma; mãos são o ponto fraco; encenação fina de prop preso à mão
  no contato exato segue parcial.
- Voz é vocalização sintética por formantes, não dublagem humana.
- Contagem de itens não é prova de qualidade: o julgamento é o teste
  no aparelho, começando pelos bugs dos personagens.
