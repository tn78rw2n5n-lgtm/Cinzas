# Atualizações 24h — Frente C: cutscenes e interações

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`, `scripts/hud.gd`
(só o painel de inspeção) e QA novo em `docs/ferramentas/`.
Roteiro/falas intactos (nenhum texto alterado; expressões e foco são
lidos das falas existentes). `mundo.gd`/`personagem.gd` não tocados:
coordenação só pela meta existente (`inspecionaveis_casa`,
`nome_exibicao`, `tipo_inspecao`, `texto_exame`, `pode_pegar`) e por
busca de nome (`JanelaAmplaSegundoAndar`). Nada publicado.

Verificação: `qa_24h_cutscenes` 99/99, `qa_playthrough --cenario=menu`
17/17, `qa_playthrough --cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60, zero SCRIPT ERROR nas três rodadas
(HOME isolado, Godot 4.3 headless).

## Transições e câmera (sem corte seco)

1. Transição cutscene→gameplay no rig (`transicao_de_pose`): a câmera
   nasce na pose exata do plano dirigido (posição/basis/FOV) e desliza
   pra pose aprovada em 1,15s smootherstep — velocidade zero nas pontas.
2. `definir_yaw` (teleporte/restore) cancela a transição: nenhum
   deslize herdado atravessando parede.
3. Varredura final suspensa durante a transição (as duas poses já são
   seguras; varrer deformava o deslize escalando x/y).
4. Foco de inspeção persegue a peça (`atualizar_foco_inspecao`):
   pegar/devolver desliza o olhar atrás do objeto, sem estalo.
5. FOV de foco: inspeção estreita ~4° e janela ~2° pelo peso dos
   modos; desligado volta o FOV aprovado exato (por aspecto).
6. Respiração de mão no close de inspeção (6mm, lenta;
   `reduzir_tremor` zera).
7. Respiração de câmera nos planos dirigidos do prólogo (8mm sobre o
   plano, sem deriva nova; explosão mantém o tremor próprio).
8. Enquadramento cinematográfico (terços) ligado de verdade nas
   cutscenes de diálogo e no café — antes a API existia sem uso.
9. Foco suave de conversa ligado: olhar mistura pra quem fala
   (peso 0,5 em cutscene, 0,35 em diálogo comum), sem roubar arraste.
10. Lado dos terços alterna Marley × interlocutor (plano/contraplano
    suave) a cada troca de fala.
11. Letterbox animado entra/sai nas cutscenes de diálogo
    (`_dizer(cutscene=true)`: rádio, recomposição, resgate, Kaick).
12. Fim/skip de diálogo limpa cine, foco e letterbox de forma animada
    (antes o skip só limpava a fila).

## Abertura e exploração da casa

13. Entrada na exploração (antes do jantar e pós-janta) usa a
    transição de câmera do item 1 a partir do plano dirigido.
14. Bug corrigido: o `fade_meio` pós-janta deixava a exploração meio
    preta; agora o fade clareia ao entrar.
15. Pós-janta Marley levanta da mesa animado (`levantar_mesa`), sem
    pop de sentado pra em pé.
16. Saída da exploração (sentar pra jantar / fim do café) é fade curto
    com letterbox entrando + fade-in do plano seguinte; toque de novo
    assenta na hora (pulável, sem travar).
17. Andar da casa detectado pela altura, com teto/piso derivados da
    janela do 2º andar (nó nomeado): térreo, escada (pitch contido
    −0,45..0,5, limites deslizando) e 2º andar.
18. Objetivo pós-janta se corrige se o jogador subir sem café
    ("O cafe ta na cozinha...") em vez de ficar mandando subir.

## Inspeção: micro-cutscene em fases (pegar → examinar → devolver)

19. Fases reais com tempos curtos: pegar 0,65s, examinar pelo tempo
    de leitura do `texto_exame` (4–9s; repetido lê 40% mais rápido),
    devolver 0,55s. Pulável em qualquer fase; 2º toque assenta já.
20. Bug corrigido: o match esperava tipos `violao`/`papagaio`, mas a
    meta real é `instrumento`/`animal` — violão e papagaio caíam no
    genérico. Agora todos os tipos da meta têm encenação própria.
21. Bug corrigido: sinais `inspecao_girar`/`inspecao_devolver` do HUD
    não tinham ouvinte — os botões Girar/Devolver eram decoração.
22. Mão encontra o objeto: peça `pode_pegar` desliza do lugar até a
    frente do peito (0,42m, altura de exame) sincronizada com a
    animação de pegar; Marley encara a peça com giro suave do corpo.
23. Peça fixa (`pode_pegar=false`: papagaio, mural, bancada, janela,
    cuco) é examinada no lugar, com órbita/inclinação de câmera.
24. Centro e raio reais da peça pelas malhas filhas (AABB global):
    foco e distância da câmera pelo tamanho, sem coordenada chutada.
25. Girar: peça na mão gira ±0,65 rad deslizando; peça fixa orbita a
    câmera. Girar renova o tempo de leitura (mín. 4s).
26. Som por material e ação (pegar/girar/devolver): papel, foto,
    madeira, vidro, quadro, cerâmica, metal, tecido — com variação.
27. Devolver restaura o transform original exato (mesmo interrompido
    por saída/troca de era); controle volta só com a peça no lugar.
28. Repetir o exame varia a encenação (papagaio assobia em vez de
    aproximar, sons mudam de variação, leitura mais curta) e o
    letterbox entra durante a micro-cutscene.
29. Porta fora do examinar (abre por proximidade; não rouba o botão
    de quem só quer passar) — vale se a curadoria voltar a incluí-la.
30. Painel Girar/Devolver do HUD sobe acima da legenda do exame
    (antes os dois nasciam na mesma linha e cobriam o texto).

## Os 10 objetos curados, cada um animado

31. Violão da sala (`instrumento`): `pegar_violao`, peça vem à mão,
    arpejo quando a mão já pegou; girar toca acorde.
32. Foto da família (`foto`): `examinar_quadro`, retrato vem à mão,
    expressão de alegria, som de foto/papel.
33. Papagaio da varanda (`animal`): `papagaio_mao` no lugar, reação
    de aproximar; girar faz ele "falar"; expressão de surpresa.
34. Relógio cuco (`relogio`): examinado no lugar com órbita, som de
    metal/madeira ao girar.
35. Caderno de desenho (`caderno`): vem à mão, som de papel,
    expressão de alegria.
36. Caixinha de madeira (`caixinha`): vem à mão, gira na mão com som
    de madeira.
37. Mural de cortiça (`mural`): `examinar_quadro` no lugar, órbita
    de câmera, som de quadro.
38. Bancada da garagem (`bancada`): exame no lugar com distância de
    câmera pelo tamanho real da bancada.
39. Janela do segundo andar (`janela`): `janela_apoiar` no lugar,
    som de vidro; com café na mão o prompt vira "Ver a noite".
40. Xícara de café (`xicara`): `pegar_xicara` com som de cerâmica,
    peça vem à mão e volta exata ao pires.

## Pós-janta: café, escada e janela

41. Pegar café pela meta (xícara no térreo, se a casa a pousar na
    cozinha) com fallback pro ponto da mesa de sempre; Marley encara
    o ponto, `pegar_xicara` + som da cerâmica no mesmo gesto.
42. Subir a escada com a xícara dispara `subir_escada_xicara` uma vez
    por subida (descer reseta), sem travar o controle.
43. Cutscene da janela só começa na janela: `janela_apoiar` →
    `beber_cafe_paisagem` em sequência (antes disparavam juntas e uma
    apagava a outra).
44. Câmera de janela (`definir_janela`, antes sem uso) com foco
    derivado da direção Marley→janela projetada pra noite lá fora,
    terços e FOV de contemplação.
45. Trilha da noite (`trilha_noite_cafe`) entra e sai em fade de
    volume; sons de pousar a xícara e colher nos momentos certos.
46. Pular o café é fade curto de saída (trilha desce junto), sem
    corte seco pra cena do sofá.

## Expressões durante cutscenes

47. Expressão de quem fala lida da própria fala (rubrica/pontuação):
    tossindo→sofrimento, risada→alegria, "?!"→surpresa,
    sussurrando→medo, reticências repetidas→tristeza. Texto intacto.
48. Expressão por objeto inspecionado (foto/violão/caderno/mural:
    alegria; papagaio: surpresa; demais: neutro) e olhar preso na
    peça durante o exame, limpo ao devolver.
49. Café: neutro ao apoiar, alegria leve ao beber, neutro ao sair.
50. Entrada/saída da exploração e fim de inspeção resetam a expressão
    pra neutro — nenhuma careta vaza pra cena seguinte.

## QA

51. QA novo `docs/ferramentas/qa_24h_cutscenes.gd/.tscn`: dirige o
    gameplay real (abertura→exploração, os 10 objetos por tipo,
    jantar, pós-janta→café→janela→skip, diálogo cine, rig) —
    99/99, zero SCRIPT ERROR.
52. Regressão: `qa_playthrough` menu 17/17 e playthrough completo
    (ajudar, prólogo pulado) 60/60.

## Limites honestos

- Planos dirigidos do prólogo mantêm os cortes de plano/contraplano
  do roteiro de encenação (câmera deslizando entre cômodos atravessaria
  parede); o "sem corte seco" vale pra entrada/saída das cutscenes,
  exploração, inspeção, café e diálogo — com respiração nos planos.
- A peça desliza até a frente do peito; o contato fino dedo↔objeto
  depende da animação do corpo (frente de personagens) — aqui a
  sincronização é de tempo/posição, não IK de mão.
- `qa_playthrough --prologo=inteiro` já não atravessa a exploração
  (para nela esperando interação) desde que a exploração entrou;
  quem cobre o prólogo inteiro com exploração é o QA novo. Não mexi
  no QA alheio.
- Julgamento visual continua sendo o teste no iPhone 13; headless
  prova lógica/tempos/transforms, não beleza do enquadramento.
