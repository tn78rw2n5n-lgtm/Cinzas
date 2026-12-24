# Atualizações 24h — Onda 19: sistemas (integração onda 18)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas19`). A onda 18 de
animação corrigiu as duas mãos das animações antigas
(palmas se encontram a 0,31 m, livro 0,31, examinar 0,33,
foto 0,28) e a casa 18 pôs painel de ferramentas na
garagem, prateleira no quarto e móbile de conchas na
varanda leste — esta onda liga o que estava sem chamador.
Auditoria antes de mexer: 8 animações do catálogo sem
nenhum chamador fora de `personagem.gd` (`cocar_cabeca`,
`alongar_pescoco_mao`, `ajeitar_oculos`, `ler_livro`,
`examinar_objeto`, `pegar_chave`, `limpar_mesa`,
`bater_palmas`). Roteiro/falas intactos. Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa19-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA18/17/16 re-rodados na árvore
assentada da onda 18 — 44/44, 22/22, 42/42, sem falha de
integração. Depois: QA novo `qa_24h_sistemas19` **44/44**,
regressões `qa_24h_sistemas18` 44/44,
`qa_24h_sistemas17` 22/22, `qa_24h_sistemas16` 42/42,
`qa_24h_sistemas15` 105/105, `qa_24h_sistemas14` 106/106,
`qa_24h_sistemas13` 116/116, `qa_24h_sistemas12` 108/108,
`qa_24h_cutscenes` 99/99, `qa_playthrough --cenario=menu`
17/17 e `--cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60. A frente de animação 19 estava
mexendo em `personagem.gd`/`corpo_mint.gd` durante a
rodada (fora da cópia de QA); integração final re-roda
QA19 + regressões com as frentes 19 assentadas.

## Ouvinte sentado e idle vivo (animações sem chamador)

1. Ouvinte sentado à mesa ganhou `cocar_cabeca` no
   repertório determinístico (coça a cabeça pensando).
2. Idem `alongar_pescoco_mao` (alonga o pescoço com a
   mão ouvindo a conversa).
3. Josias ouvinte ganhou `ajeitar_oculos`.
4. Josias ouvinte ganhou `cocar_cabeca`.
5. Josias ouvinte ganhou `ler_livro` (loop sentado
   antigo; duas mãos a 0,31 m depois da onda 18 — em pé
   ele afundaria, por isso só no ouvinte sentado).
6. Os quatro cedem pra conversa Mixamo quando o ouvinte
   vira falante (entraram na lista do falante sentado).
7. Idle longo na parede: depois de ajeitar a camiseta,
   `cocar_cabeca` (idle vivo pedido desde o desenho dos
   personagens; mesmos guardas de parado/escada/café).
8. E depois `alongar_pescoco_mao`; andar cancela pelos
   guardas de velocidade/predecessora.

## Ciclos de girar da inspeção (append, sem quebrar QA)

9. Caderno: + `examinar_objeto` (duas mãos a 0,33 m;
   prateleira do quarto da casa 18 ao fundo).
10. Bancada: + `pegar_chave` (chave do painel de
    ferramentas que a casa 18 pôs na garagem).
11. Bancada: + `limpar_mesa` (limpa a bancada do pai).
12. Papagaio: + `bater_palmas` chamando o bicho — as
    mãos se encontram desde a onda 18 (0,31 m; antes
    palma no ar a 0,75 m).
13. Caixinha: + `examinar_objeto` (a lembrança nas duas
    mãos).
14. Quadro era o único giro de uma ação só repetida:
    virou ciclo endireitar → `olhar_fotografia` (mãos a
    0,28 m na onda 18) → `examinar_objeto`.
15. Encerrar a inspeção para as novas (loop/segura não
    vazam pra exploração).

## Som no contato dos quadros + móbile da casa 18

16. `_som_no_contato` aceita fase lida dos quadros
    (animação antiga não tem contato nos metadados):
    mesmo guarda de cancelar se outra animação tomou o
    corpo antes do encontro.
17. Palma soa nos dois encontros de `bater_palmas`
    (fases 0,36 e 0,74), não no disparo.
18. Chave tilinta (metal) na fase 0,28 de `pegar_chave`,
    quando a mão chega nela.
19. Móbile de conchas da varanda leste (casa 18) tilinta
    no vento quando o Marley está a menos de 3,6 m na
    exploração, a cada 13–21 s; longe, silêncio.
    Contador `_conchas_ouvidas19` pro QA medir sem ouvir.
20. `Audio.palma_som(variacao)`: estalo seco sintetizado,
    cacheado por variação.
21. `Audio.conchas_mobile(variacao)`: tilintar irregular
    de conchas sobre vento leve, cacheado.
22. `preaquecer_casa_noite` inclui palma e conchas (não
    sintetiza no frame do gesto).

## Câmera, HUD, visual, otimização (guardas de escrita)

23. Câmera: rotação do rig assentada não reescreve o nó
    (contador `escritas_evitadas19`).
24. Câmera: posição base assentada idem (janela/teto/
    inspeção continuam escrevendo por cima como antes).
25. Câmera: `camera_suavidade` lida direto da propriedade
    do Config (o setter já clampa 0,7–1,4); `get`/`in`
    por frame durante o arraste, não.
26. Câmera: nível de qualidade lido 1× no `_process` e
    passado pra varredura final (era +2 chamadas de
    `nivel_atual()` por frame dentro dela).
27. HUD: margens de safe area cacheadas por
    viewport+janela — `_posicionar` durante o letterbox
    chamava `DisplayServer` 2× por frame; rotação/resize
    muda a chave e recalcula (contador
    `margens_evitadas19`).
28. Visual: `atualizar_luzes_praticas` pula luz invisível
    ou fora da árvore (era outra/cômodo fechado não
    respira).
29. Visual: energia assentada não reescreve; o retorno
    agora conta escritas reais, não luzes visitadas.
30. Otimização: monitor de processo só é lido quando há
    fila de pré-aquecimento pra drenar (fila vazia ou
    pausada não paga a leitura por frame).

## Contagem

**30 itens** nesta onda. Acumulado da frente de sistemas:
~3.639 + 30 = **~3.669** (sem somar as frentes paralelas
de animação/casa das ondas 18–19, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- `ler_livro` é pose sentada (raiz −0,42 m): só entrou
  no ouvinte sentado do Josias, não em giro em pé —
  livro em pé na prateleira do quarto continua sem gesto
  próprio; é frente de animação se quiserem.
- Fase de contato das antigas é lida dos quadros pelo
  diretor (0,36/0,74 palma, 0,28 chave), não metadado do
  corpo: se a frente de animação retocar os quadros, a
  fase aqui dessincroniza — registrado sem maquiar.
- Conchas do móbile são por distância ao ponto fixo da
  casa 18 (3,55/2,62/−6,55), não por nó do mundo: se a
  frente casa mover o móbile, o som fica no lugar velho.
- Guardas/cache são medidos por contador no QA headless,
  não FPS no aparelho: Baixa/Média/Alta no iPhone 13 é
  o teste do Pietro.
