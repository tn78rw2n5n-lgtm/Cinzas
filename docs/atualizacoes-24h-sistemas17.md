# Atualizações 24h — Onda 17: sistemas (integração onda 16)

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`,
`scripts/hud.gd`, `scripts/audio_sintetico.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas17`). Roteiro/falas intactos. Nada
publicado (checkpoint publicando em paralelo).

Verificação (cópia isolada em `~/workspace/.qa17-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA16 re-rodado na árvore assentada
da onda 16 (animação/casa/sistemas) — **41/42**, falha real
de integração (item 1). Depois: QA novo `qa_24h_sistemas17`
**22/22**, regressões `qa_24h_sistemas16` **42/42** (a falha
fechou), `qa_24h_sistemas15` 105/105,
`qa_24h_sistemas14` 106/106, `qa_24h_sistemas13` 116/116,
`qa_24h_sistemas12` 108/108, `qa_24h_cutscenes` 99/99,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA foi atualizada com a árvore corrente
(animação 17 já assentada nela; casa 17 em andamento fora
desta frente) — integração final re-roda QA17 + regressões,
igual ao ciclo anterior.

## Integração onda 16: loop reafirmado consta

1. `_animacao_mixamo` confere a pós-condição: reafirmar o
   loop durante a saída (`parar_animacao`) mantém a fase no
   corpo, mas quem parou limpou `animacao_atual` e o estado
   público ficava `""` com o clipe tocando. Era a falha do
   QA16 na árvore assentada (ambiente Marquise no celular
   41/42) e, no jogo, a conversa sentada do mesmo falante
   voltando após o intervalo não constava — a troca de
   falante não parava o clipe e guardas de "corpo livre"
   viam o ator livre conversando.
2. `_animacao` genérico idem (loop procedural reafirmado
   após parar consta em `animacao_atual`).

## Cutscenes: pular limpa a cena

3. Pular cutscene de diálogo agora para quem falava
   (`_atualizar_falante("")`: conversa sentada para,
   `falando`/`gesticulando` caem), fecha o WhatsApp da fala
   pulada e registra `_ultima_fala_texto` — antes o ator
   seguia conversando/gesticulando no gameplay, o painel do
   WhatsApp ficava aberto sobre a cena e o intervalo da
   próxima fala nascia sem referência.

## Voz: pré-aquecimento sem furar o teto

4. Trocar de qualidade no meio de cutscene longa
   pré-aquecia a fila inteira no worker (disputa de CPU com
   o jogo); agora vale o mesmo teto por nível do `_dizer`
   (Baixa 2, Média 4) e o intervalo entre falas aquece a
   seguinte.
5. `_dizer` conta a janela de pré-aquecimento da frente da
   fila total: diálogo enfileirado atrás de cutscene longa
   não fura o teto nem rouba o worker das próximas falas.
6. Pedir de novo uma fala já na fila async (o intervalo
   pré-aquecendo a seguinte) promove o pedido pra frente —
   antes a próxima fala esperava atrás de pedido velho.
7. `definir_voz_ligada` assentada não conta escrita
   (menu/pausa reaplicam por cena); contador em
   `metricas_voz`.
8. Teto no cache de gravação ausente (512, despeja metade):
   uma entrada por fala do jogo inteiro crescia sem limite.

## HUD

9. A seta de direção de quem fala some quando a legenda
   fecha (intervalo/fim/pular) — ficava acesa apontando pra
   ninguém até a próxima fala.

## Otimização: registros assentados, portal sem fantasma

10. `registrar_portal` deduplica: remontar a casa registrava
    o mesmo portal de novo e o duplicado velho (aberto)
    continuava permitindo o cômodo vizinho depois de fechar
    a porta (`definir_portal_aberto` só atualizava o
    primeiro). Mesmo portal assentado não reescreve.
11. `registrar_no_comodo` assentado (mesmo nó/cômodo) não
    revarre o mundo por decorativo na remontagem.
12. `registrar_no_andar` idem.
13. `registrar_decorativo` já registrado não revarre
    (dedup O(1) pelo `_setores_por_no` existente).
14. `registrar_comodo` assentado não reescreve caixa/vizinhos.
15. `registrar_andar` assentado não reescreve a faixa Y.
16. `registrar_objeto_casa` com o mesmo corte não reaplica a
    lista inteira de objetos pequenos.
17. `registrar_personagem` assentado não reescreve;
    prioridade nova reavalia o orçamento de LOD na hora
    (antes só no tick, o close-up atrasava).

## Câmera e visual por nível

18. `transicao_de_pose` com a mesma pose de origem e a
    transição em curso não rearma o relógio (o diretor
    reaplicava no corte e a entrada cutscene→gameplay
    recomeçava do zero); contador `escritas_transicao_cam`.
19. `cancelar_transicao` já cancelado não conta escrita.
20. `aplicar_qualidade` só escreve a propriedade de parallax
    que muda (material já no nível não suja o shader a cada
    troca vizinha Baixa/Média/Alta).
21. Idem `texture_filter` dos materiais com textura (só
    escreve quando o filtro muda de verdade).

## Contagem

**21 itens** nesta onda. Acumulado honesto: ~3.591 + 21 =
**~3.612 / 3.500** — a meta numérica já estava fechada;
esta onda existe pela integração real da onda 16 (falha
achada e fechada) e pelos vazamentos de cutscene/voz/perf
acima, não pra fechar número.

## Limites honestos

- A sincronização de `animacao_atual` é no diretor (minha
  frente); o corpo continua dono da fase/peso — se a frente
  de animação preferir restaurar o estado público no
  `tocar_animacao`, o guarda do diretor vira no-op.
- Guardas de escrita são medidos por contador no QA
  headless, não FPS no aparelho: Baixa/Média/Alta no
  iPhone 13 é o teste do Pietro.
- A verificação rodou sobre a árvore corrente com a
  animação 17 assentada e a casa 17 ainda em andamento;
  integração final com todas as frentes 17 assentadas
  precisa re-rodar QA17 + regressões.
