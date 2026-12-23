# Atualizações 24h — Frente A: rostos/corpos + animações

Prints de referência: 2026-12-23 02:16 (Marley frontal, Marquise na
cozinha/jantar, Marley no jantar). Capturas antes/depois nos mesmos
enquadramentos em `~/workspace/cinzas-capturas-24h-rostos/`
(`antes/`, `depois/`, `animacao/` — tempos diferentes).
QA: `docs/ferramentas/qa_24h_rostos.gd` (17/17) e
`docs/ferramentas/qa_24h_animacao.gd` (70/70), headless + xvfb.

Contagem honesta: **44 itens verificados** abaixo. O pedido de
"2000 só em animação" não é atingível com itens reais e verificados
nesta rodada sem inflar a lista — cada item aqui tem assert numérico
ou captura. Animação é a maior parte (29 de 44).

## Rostos/corpos (15) — correção na raiz

1. Peças soltas removidas do rosto (flutuavam no perfil): fios
   soltos da franja, bochechas-esfera, sulco/asa do nariz, hélice/
   concha/lóbulo da orelha, ruga da glabela, linha da testa, arco
   do cupido/filtro, cantos da boca, sombra da órbita, dobra da
   pálpebra, carúncula, anel da íris, pomo de adão. QA assert 1.
2. Tendão do pescoço e clavícula (palitos no peito) removidos.
3. Cabelo uma forma escura: fade claro da borda e rarefação clara
   do Josias removidos (faixa bicolor/bege dos prints); borda
   escurece p/ a linha do cabelo, mecha sutil (força 0,20→0,10).
   Amplitude de luminância do cap: Marley 0,097–0,108 (antes até
   0,207), Josias 0,333–0,360 (antes 0,360–0,513). QA assert 3.
4. Barba/cavanhaque só pela máscara suave do shader; zona pintada
   por vértice removida (virava estrela/mancha). Marley: **só o
   queixo** (faixa sob o lábio e bigode removidos), força 0,62→0,55.
5. Limpeza de zonas na malha por osso/região: manga curta não vaza
   p/ antebraço (75→0 vértices de camisa no antebraço do Marley),
   cabeça sem zona de camisa (77→0), ombro sem mancha de pele,
   manga comprida feminina até o pulso. QA asserts 4–6.
6. Mistura de zonas contida (máx 0,361→0,176) com transição
   completa dentro do anel de fronteira (sem rasgo nem serrilha).
   QA assert 7.
7. Gola: anel menor/achatado, contraste menor; faixa pintada da
   gola no shader reajustada (fecha o V sem mancha no peito).
8. Colar do Marley sem pingente (ponto amarelo flutuando no
   peito), cordão fino encostado no pescoço.
9. Olhos ancorados/recuados: globo menor, pálpebras e cílios
   3–4mm p/ dentro (não destacam da silhueta no perfil).
10. Sobrancelha mais fina e recuada (não é mais bloco).
11. Lábios recuados e estreitos (colados na superfície).
12. Costeleta fina e recuada.
13. Cabelo comprido da Marquise: laterais recuadas (x ±0,100→
    ±0,092, z p/ trás), gradiente p/ pontas contido (sem franja
    bege nem massa clara ao lado do rosto).
14. Mão menos deformada: encolhimento dedo 0,86→0,91 / palma
    0,93→0,96 (masc.), 0,76→0,84 / 0,87→0,91 (fem.); unhas seguem
    o mesmo fator da malha (flutuavam além da ponta), menores.
15. Pele sem arranhão: normal map da pele 0,26→0,08 de profundidade
    e variação de textura da pele apertada (risco escuro no braço).

## Animações novas — pegar cada objeto / gestos de mão (17)

Todas via `tocar_animacao(nome)`, com antecipação/contato/
assentamento; QA mede desvio do pulso/cabeça > 0,03m e flexão do
indicador > 0,08rad em cada uma. Capturas em 3 tempos:
pegar_xicara, pegar_fotografia, pegar_chave, caminhada.

16. `pegar_fotografia` — duas mãos nas bordas, traz perto, polegar alisa.
17. `pegar_livro` — lombada numa mão, outra abre a capa.
18. `pegar_chave` — pinça, levanta contra a luz p/ conferir.
19. `pegar_garrafa` — envolve o corpo, levanta e balança p/ sentir o peso.
20. `pegar_radio` — duas mãos nas laterais, indicador gira o botão.
21. `abrir_gaveta` — gancho nos dedos, corpo recua, olha dentro.
22. `fechar_gaveta` — empurra com a palma, quadril ajuda.
23. `servir_cafe` (loop) — bule inclina sobre a xícara da outra mão.
24. `provar_comida` — colher à boca, pausa de avaliação.
25. `despedir` — braço alto, pulso oscila, abaixa devagar.
26. `bater_palmas` — palmas se encontram 2x com antecipação.
27. `espreguicar` — braços p/ cima, tronco arqueia, solta.
28. `cocar_cabeca` — mão na nuca/top, cabeça inclina p/ a mão.
29. `ajeitar_oculos` — indicador empurra a ponte (Kaick).
30. `amarrar_cadarco` — agacha, mãos no pé, puxa o laço p/ os lados.
31. `vestir_mochila` — alça direita, alça esquerda, ajeita as duas.
32. `limpar_mesa` (loop) — pano em círculos, outra mão apoia na borda.

## Dedos por objeto (camada nova `_dedos_24h`, 21 perfis)

33. Pinça: chave, xícara (pegar/beber/subir escada), colher, óculos.
34. Envolver: garrafa, rádio, bule, alças da mochila, cadarço.
35. Bordas/palma/gancho: fotografia, livro, prato, gaveta
    (abrir gancho / fechar palma), pano de limpar mesa.
36. Mão aberta: despedir, bater palmas, espreguiçar, coçar cabeça.
    Envelope fecha no contato (~30% da animação) com micro-ajuste
    vivo; refinou também pegar_xicara/beber_cafe_paisagem/
    subir_escada_xicara/pegar_prato, que não tinham dedos próprios.

## Expressões faciais novas (5)

37. `vergonha` — sobrancelha sobe por dentro, sorriso contido, cabeça cai.
38. `desconfianca` — franze leve, pálpebra baixa, piscar suprimido.
39. `alivio` — rosto solta, boca relaxa, cabeça levanta.
40. `concentracao` — franze, boca firme, olhar preso.
41. `exausto` — pálpebra pesada, cabeça cai, piscar lento.
    QA: cada uma aceita por `definir_expressao` e move a
    sobrancelha > 0,8mm.
    Também entram no canal do diretor (`expr_vergonha` etc.).

## Assinatura de movimento por personagem (3)

42. Kaick ganhou perfil de atuação (inquieto: gesto 1,18,
    respiração 1,12, piscar 1,15) — antes caía no genérico.
43. Vizinha ganhou perfil (contida: gesto 0,84, respiração 0,92).
44. Caminhada com assinatura medida no osso do pulso (amplitude
    do balanço a 1,4 m/s): Kaick 0,42m, Marquise 0,42m, Marley
    0,35m, Josias 0,30m — ninguém anda igual. QA assert.

## Limites honestos

- Rosto continua aproximação sobre o modelo Mint genérico: sem
  peças soltas ele lê limpo, mas não é escultura dos rostos reais.
- Cabelo é calota com forma, não fios; mão segue o ponto fraco:
  o pivô dos dedos do asset não casa com a malha, então a flexão
  dos dedos foi contida (0,25/0,18) p/ não rasgar a mão — nas
  capturas de animação a mão ainda deforma e os braços abrem
  mais que o pretendido (FK sem IK, calibração visual pendente
  no contexto do jogo).
- Animações novas são FK calibrado sem IK: o prop precisa ser
  posicionado pelo gameplay na mão (pulso_d/pulso_e); pegar cada
  objeto só aparece se o diretor/gameplay chamar o nome novo.
- Veredito real é o teste no iPhone 13; QA/captura são do harness.
