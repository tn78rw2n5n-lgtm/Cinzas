# 50 atualizações reais — Frente B: animação + rostos/corpos (200)

Casa maior explorável à noite (abertura/exploração/inspeção) +
animação natural + rostos/corpos. Sem repetir os 129 itens de
`atualizacoes-50.md`/`50b.md`. Roteiro/falas intactos. Arquivos:
`scripts/personagem.gd`, `scripts/corpo_mint.gd`, `scripts/player.gd`.
QA: `docs/ferramentas/qa_200_animacao.gd` (89 asserts numéricos,
headless) + capturas Xvfb em `~/workspace/cinzas-capturas-200-animacao/`.
Regressão: `qa_50b_rostos` 19/19, `qa_animacao_real` 0 falhas.

## API p/ integração (gameplay liga câmera/objeto/staging)

- `tocar_animacao("examinar_quadro")` loop; `"pegar_violao"` segura
  pose final → `"tocar_violao"` loop; `"papagaio_mao"` segura;
  `"reagir_chamado"` (sentado, vira pra voz); `"levantar_sofa_abertura"`
  (espreguiça→apoia→levanta→ajeita camisa, desliga `sentado`).
- Inspeção (micro-cutscene pulável): `tocar_animacao("inspecionar_objeto"[, dur])`
  (padrão 4,6s). Objeto preso em `pulso_d` da fase **0,30** (contato)
  até **0,88** (devolve ao lugar); gira no pulso entre 0,45–0,72.
  `animacao_terminou(nome)` avisa o fim; `parar_animacao()` pula com
  crossfade — nenhum movimento travado.
- `explorando = true` no personagem: olhar varre a casa andando/parado.
- Gestos do diretor novos via `gesto_pedido`: `"reagir_susto"`,
  `"reagir_ternura"`, `"reagir_riso"`.
- Janela/café: `tocar_animacao("janela_apoiar")` loop (apoia e olha
  fora); `"pegar_xicara"` segura (xícara em `pulso_d` de 0,42) →
  `"subir_escada_xicara"` loop (passos curtos, xícara nivelada,
  outra mão no corrimão; gameplay move a raiz na escada) →
  `"beber_cafe_paisagem"` loop (gole lento + olhar longe).
- Player já alimenta `queda_visual` e `avisar_pouso(forca)` sozinho.

## Interações da casa (1–8)

1. `examinar_quadro`: aproxima, cabeça inclina pros dois lados lendo
   (roll −0,140..0,168), mão sobe e endireita a moldura (ombro −0,95) — QA
2. `inspecionar_objeto`: antecipação, alcança, pega, gira no pulso
   examinando, devolve e recua; dedos abrem/fecham por fase — QA pulso/ombro
3. Violão: `pegar_violao` levanta com peso e acomoda no colo
   (tronco 0,52) + `tocar_violao` dedilhado sequencial nos dedos
   (diff 0,55), pulso varre cordas, mão esquerda troca acorde, pé
   marca tempo — QA
4. `papagaio_mao`: estende indicador-poleiro devagar (−0,88), recua
   no susto (−0,33), ri e reestende firme (−0,92), dedo treme no recuo — QA
5. `reagir_chamado`: Marquise chama — cabeça vira rápido pra voz
   (yaw 0,59), tronco segue, mão apoia pra levantar; + reações do
   diretor susto/ternura/riso contido — QA
6. `levantar_sofa_abertura`: espreguiça (ombro −1,57), apoia mãos,
   levanta devagar, ajeita camisa; raiz −0,51→0,00 — QA
7. Explorando + janela: olhar varre pontos com fixações e tronco
   atrasado (yaw −0,44..0,33); `janela_apoiar` antebraços no
   peitoril, peso transfere, olhar varre a paisagem — QA
8. Café sem derramar: `pegar_xicara` pela alça, `subir_escada_xicara`
   passos curtos com pulso nivelando e mão no corrimão,
   `beber_cafe_paisagem` gole lento olhando longe — QA

## Animação natural (9–30)

9. Antecipação do arranque: recua/abaixa antes do 1º passo (dip −2,8cm) — QA
10. Follow-through da parada: tronco passa e volta em mola (−0,13..0,08) — QA
11. Pouso em camadas: joelho absorve @0,08s, tronco @0,25s (player avisa) — QA
12. Queda no ar: pernas buscam chão, braços equilibram (ombro z −0,95) — QA
13. Degrau com contrapeso: braços abrem, cabeça olha o degrau — QA
14. Virada andando: cabeça lidera, quadril atrasa (0,56 vs 0,31) — QA
15. Rotação interna do quadril no apoio da marcha — QA
16. Pronação do pé ao carregar o peso (tornozelo z) — QA
17. Clavícula viva: ombro sobe/fecha ao inspirar, assimétrico — código/QA marcha
18. Pronação do antebraço acompanhando o balanço — QA
19. Abraço com sway conjunto + cabeça encostada de lado — QA roll
20. Cabeça estabiliza olhar contra o bob da passada — QA pitch
21. Olhar chão/destino: pitch sobe correndo/terreno, yaw na curva — QA
22. Escuta viva (backchannel): aceno episódico de quem ouve — QA
23. Gesto prepara antes da fala + beat de cabeça na sílaba tônica — QA
24. Respiração de frase: inspira visível na pausa da fala — QA
25. Micro-passo idle: reposiciona um pé ao trocar o apoio — QA
26. Sentado vivo: cruza/descruza tornozelos, recosta; deitar/levantar
    varre pernas juntas e expira no esforço — QA
27. Tamborila dedos na coxa sentado (espera/ansiedade, episódico) — QA
28. Comer: cabeça encontra o garfo no meio do caminho — QA
29. Beber: mão livre apoia, cabeça volta do gole com overshoot — QA
30. Celular: alterna uma/duas mãos e corrige postura do pescoço — QA

## Rostos/corpos (31–50)

31. Duchenne: pálpebra inferior sobe no sorriso (+2,6mm) — QA
32. Bochechas móveis sobem no sorriso/fala (+3,8mm, peças por elenco) — QA
33. Nariz franze: sulco nasal escala na raiva/dor — QA
34. Queixo treme contido na tristeza/dor (boca dy oscila) — QA
35. Sobrancelha oblíqua da tristeza (interno sobe) — QA rotação
36. Fenômeno de Bell: globo rola pra cima ao piscar (−0,33 rad) — QA
37. Convergência: olhos giram pra dentro em alvo perto (±0,11) — QA
38. Pupila dilata no medo/surpresa/contaminado (×1,45) — QA
39. Anel limbal escuro na íris + sombra de órbita — QA peças elenco
40. Sobrancelha com direção de fio (cabeça vertical, cauda fina) — malha/QA
41. Fios soltos/baby hairs com repartido por identidade — QA peças
42. Fade lateral/nuca do cabelo (gradiente, não capacete) — captura
43. Barba com fio descendo + grisalho concentrado no queixo — shader QA
44. Pele viva: poros, sardas nariz/bochecha, olheira por idade — shader QA
45. Zona T brilha mais que bochecha fosca (specular/roughness) — shader QA
46. Arco do cupido + filtro do lábio superior — QA peças
47. Dentes inferiores discretos na cavidade da boca — shader boca
48. Pomo de adão sobe ao engolir (beber/comer/pausa da fala, +6mm) — QA
49. Mãos: dedos afinam p/ ponta (morph) + unha proporcional ao dedo — QA
50. Corpo/roupa: trapézio/ombro por identidade (morph), rib da gola,
    bainha da manga, costura do ombro e sola/biqueira do calçado — shader/QA

Limites honestos: semelhança fina segue aproximação sobre modelo
genérico Mint; cabelo é calota com forma/fade, não fios; mãos seguem
ponto fraco da malha; violão/papagaio/quadro/objeto e câmera da
inspeção são do gameplay (aqui só corpo/dedos/tempos); visual, FPS e
calor só o iPhone 13/Xogot confirma.
