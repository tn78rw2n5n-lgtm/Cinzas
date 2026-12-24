# Atualizações 24h — Onda 18: sistemas (integração onda 17)

Escopo: `scripts/gameplay.gd` (diretor) + QA novo
(`qa_24h_sistemas18`). As 16 animações curtas da onda 17
(`personagem.gd`, que não foi tocado) agora são chamadas
pelo diretor nos lugares certos da casa/prólogo/capítulo.
Roteiro/falas intactos. Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa18-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): QA novo `qa_24h_sistemas18` **44/44**, regressões
`qa_24h_sistemas17` 22/22, `qa_24h_sistemas16` 42/42,
`qa_24h_sistemas15` 105/105, `qa_24h_sistemas14` 106/106,
`qa_24h_sistemas13` 116/116, `qa_24h_sistemas12` 108/108,
`qa_24h_cutscenes` 99/99, `qa_playthrough --cenario=menu`
17/17 e `--cenario=playthrough --escolha=ajudar
--prologo=pular` 60/60. Árvore com animação/casa 17
assentadas; integração final re-roda QA18 + regressões se
outra frente 18 mexer no diretor.

## Fotografia e papagaio (inspeção)

1. Examinar a foto agora é `segurar_fotografia` (loop,
   duas mãos a 0,27 m no peito) em vez de
   `olhar_fotografia` (mãos a 0,75 m — o defeito que a
   onda 17 mediu e deixou pro diretor).
2. Foto dos suprimentos da praça idem: pegou o retrato,
   segura com as duas mãos.
3. Papagaio: ofereceu a semente, `acariciar_papagaio`
   entra em seguida se ainda estiver examinando
   (devolver antes cancela pelo guarda de fase/tipo).
4. Devolver a xícara é `pousar_xicara_mesa` (dedos
   abrem ao soltar) em vez de guardar no armário alto.

## Cozinha da Marquise em sequência (prólogo)

5. Colou o post-it → `encher_copo_torneira`.
6. Encheu o copo → `lavar_maos_pia` (loop).
7. Lavou as mãos → `secar_maos_toalha`.
8. Secou → `apagar_luz_interruptor` ao sair da cozinha.
   Mesmo guarda da cadeia inteira (prólogo, em pé,
   predecessora, sem vazar pra exploração).

## Celular ambiente, idle e café (exploração)

9. Ligação ambiente da Marquise termina com
   `guardar_celular_bolso` quando o clipe Mixamo para.
10. E o ciclo seguinte começa com `tirar_celular_bolso`
    logo antes de falar — mesmos guardas de longe/em
    pé/livre; perto do Marley não rouba a cena.
11. Idle longo na parede: depois do descanso,
    `amarrar_cadarco` (só parado de verdade, fora da
    escada/café/inspeção; andar cancela).
12. Levantou do cadarço → `ajustar_camiseta`.
13. Café da cozinha: pegou a xícara, `servir_cafe_garrafa`
    nela antes de subir — só parado na cozinha; quem já
    saiu andando não serve café no ar na escada.

## Conversa, rádio e despedida

14. Ouvinte sentado ganhou `encolher_ombros` e
    `ajustar_camiseta` no repertório determinístico da
    mesa; os dois cedem pra conversa Mixamo quando ele
    vira falante (entraram na lista do falante sentado).
15. Rádio morto: `esfregar_rosto_cansaco` em vez de só
    enxugar o rosto.
16. Despedida do Kaick: `cumprimentar_mao` dos dois
    lados (sacudida dupla + aceno de cabeça).
17. Aceno dele depois é `acenar_despedida`.

## Ciclos de girar da inspeção (append, sem quebrar QA)

18. Foto: + segurar/esfregar rosto/ajustar camiseta.
19. Papagaio: + acariciar/acenar de despedida.
20. Xícara: + pousar na mesa/servir da garrafa/encher
    o copo na torneira.
21. Janela: + apagar luz no interruptor/encolher ombros.
22. Bancada: + amarrar cadarco (sapateira da garagem).
23. Caixinha: + tirar/guardar celular do bolso.
24. Relógio/cozinha: + lavar mãos na pia/secar na toalha.
25. Encerrar a inspeção para loops/curtas da onda 17
    (não vazam pra exploração); `pousar_xicara_mesa`
    fica fora de propósito — é o devolver, termina
    sozinha como o `devolver_objeto` de sempre.

## Som no contato e perf do diretor

26. `_som_no_contato`: clique do interruptor, cerâmica
    da xícara pousando, tecido do celular no bolso e
    vidro do copo na torneira soam na fase de contato
    de `info_animacao` (fase × dur, sem número mágico),
    e só se aquela animação ainda estiver no corpo —
    nada de clique com a mão longe. Contador
    `_sons_contato18` pro QA medir sem ouvir.
27. Cache de `info_animacao` no diretor: a def é a mesma
    pra todo corpo e montar o Dictionary (contato/giro
    duplicados) a cada encenação era alocação repetida
    no frame da fala/inspeção. Contador de hits no QA.

## Contagem

**27 itens** nesta onda. Acumulado da frente de sistemas:
~3.612 + 27 = **~3.639** (sem somar as frentes paralelas
de animação/casa das ondas 17–18, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- `olhar_fotografia`/`mexer_celular` antigos seguem no
  corpo (mãos longe, item 26 da onda 17): o diretor não
  chama mais o olhar na foto, mas corrigir a convenção
  dentro das animações antigas é frente de animação.
- Tirar o celular do bolso da Marquise entra ~1,4 s
  antes do próximo ciclo de ligação (timer de 45 s da
  onda 16): se o jogador se aproximar nesse intervalo,
  o guarda de distância cancela a ligação seguinte e
  ela fica com o celular na mão até o próximo ciclo —
  comportamento aceitável, registrado sem maquiar.
- Som no contato é agendado por timer do diretor, não
  por evento do corpo: troca de animação antes do
  contato cancela (guardado), mas pausa/hitch longo
  pode atrasar o som junto do resto da cena.
- Guardas/cache são medidos por contador no QA headless,
  não FPS no aparelho: Baixa/Média/Alta no iPhone 13 é
  o teste do Pietro.
