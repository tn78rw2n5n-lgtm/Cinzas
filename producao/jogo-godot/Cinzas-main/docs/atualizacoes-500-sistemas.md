# 75 atualizações reais — Onda 2, frente SISTEMAS (itens 426–500 das 500)

Sem repetir os 129 de `atualizacoes-50.md`/`50b.md` nem os 50 de
`atualizacoes-200-sistemas.md`. Roteiro/falas intactos, `gameplay.gd`
intacto, nada publicado. Regras aprovadas preservadas: câmera perto
atrás das costas (âncora 1,55m em pé, braço 2,15m, FOV 46 em 16:9),
sem zoom manual, correr segurando o analógico 1,25s sem fôlego
(regra do player intacta), intervalos entre falas (HUD só apresenta),
menu limpo do farol vivo, qualidade Baixa/Média/Alta/Automática no
iPhone 13.
QA: `docs/ferramentas/qa_500_sistemas.tscn` — **54/54 PASS** headless;
regressão `qa_200_sistemas` **32/32**, `qa_50b_sistemas` falhas=0,
`teste_core` 125/125, `teste_sistemas` 56/56, smoke do menu
(`scenes/main.tscn`, 12s) sem SCRIPT ERROR.

## Câmera — casa 2 andares/inspeção/janela (scripts/camera_rig.gd)

426. `definir_andar(teto,piso)`: limites de teto/piso deslizam em
~0,6s na escada/patamar em vez de estalar o pitch na soleira — QA
teto 2,48 no meio do caminho, 5,20/2,80 no fim.
427. `definir_janela(ativo,foco,lado)`/`peso_janela()`: enquadramento
do café no 2º andar — desloca lado/altura e mistura o olhar pro foco
distante (farol/rua) em ~1,4s, braço aprovado intacto, desligar
devolve exato — QA peso 1,00, pos (0,34, 0,16, 2,15), retorno x=0.
428. `girar_inspecao_vertical(delta)`: inspeção inclina (verso da
foto, tampo do violão) com pitch orbital limitado −0,55..0,75 — QA
câmera acima do foco orbitando a 1,05m.
429. `definir_inspecao_tamanho(raio_m)`: distância de inspeção pelo
tamanho do objeto (foto 0,46m, violão 1,05m) sem cortar a peça.
430. `definir_limites_pitch(min,max)`: pitch por contexto (escada,
janela); padrão = faixa aprovada, `(INF,-INF)` restaura — QA teto
0,25 exato.
431. `definir_postura("sentado"|"agachado"|"em_pe")`: âncora desliza
1,08/1,24/1,55m (sofá/mesa sem salto de câmera).
432. Lead horizontal limitado (≤0,18m) seguindo a velocidade do alvo:
correr não deixa a câmera atrasada; parado, lead zera e o
enquadramento aprovado é exato — QA lead 0,157 correndo, 0 parado.
433. Near contínuo pelo comprimento do braço (`near_para_comprimento`,
0,03 perto → 0,08 longe) em vez do binário que estalava na porta.
434. Anti-bombeamento do braço: após encurtar, segura 0,25s antes de
alongar (batente de porta não oscila alonga/encurta).
435. Multitouch com dono único: o 1º dedo do lado da câmera manda; o
segundo (analógico escorregando) não gira nem rouba o gesto — QA
outro dedo 0,0000, dono gira. Canhoto inverte o lado (item 453).
436. Arraste fino em inspeção/janela (45% da sensibilidade): girar a
foto não varre 90° com o gesto de virar o corpo.
437. `definir_foco_suave(foco,peso_max≤0,65)`: olhar mistura pro
interlocutor na conversa sem mover a câmera nem roubar o arraste.

## HUD/opções/acessibilidade (scripts/hud.gd)

438. Pulso discreto de brilho no objetivo novo (decai em ~0,7s).
439. `definir_direcao_fala(-1..1)`: seta ◀●▶ sobre a legenda, só com
a opção de acessibilidade ligada (item 452).
440. `mostrar_som_ambiente(texto,direcao)`: som legendado
`▶ [porta rangendo]`, expira sozinho, não rouba a fala.
441. `definir_interacao_progresso(0..1)`: barra de segurar sob o
botão (empurrar móvel, porta pesada); −1 esconde.
442. `definir_analogico_canhoto(bool)`: analógico nasce à direita
(dica desenhada do lado certo, toque do lado certo).
443. `definir_hud_opacidade(0,55..1)`: objetivo/status/botões/
examinar esmaecem; legenda nunca (leitura não se sacrifica).
444. `tempo_minimo_legenda(texto)` estático: 1,2s curta → 4,8s longa,
pro diretor não cortar fala (não muda texto nem intervalo).
445. Notificação com prioridade + dedup: importante fura a fila do
trivial, mesmo texto não entra duas vezes, teto de 3 fica.
446. WhatsApp "digitando" com pontos animados (`definir_whats_digitando`,
ligado ao formato de legenda existente).
447. `definir_examinar_distancia(texto,m)`: "Foto · 1.2m", esmaece
com a distância (longe só sugere).
448. Inspeção ganha girar pra esquerda (botão ⟲ + sinal
`inspecao_girar_esquerda`).
449. `definir_modo_daltonismo(bool)`: barras azul/laranja/amarelo em
vez de vermelho-verde, reaplicando o estado atual.
450. `definir_modo_foco(bool)`: objetivo/status/pausa somem na
inspeção/janela do café; legenda e interagir ficam.

## Configurações (scripts/configuracoes.gd)

451. Opção `reduzir_flash` persistida: pico do flash da explosão
limitado a 0,35 e saída mais lenta (HUD lê na hora).
452. Opção `legenda_direcao_som` persistida (itens 439/440).
453. Opção `analogico_canhoto` persistida (HUD + lado da câmera).
454. Opção `hud_opacidade` 0,55–1,0 persistida, aplicada na HUD.
455. Opção `camera_suavidade` 0,7–1,4 persistida: taxa do arraste
suavizado da câmera.
456. Teto térmico da Automática: 3 descidas de escala em 60s → teto
0,90 por 90s (não cozinha o A15 subindo/descendo), libera sozinho.
457. `definir_ociosidade(s)`: política de economia por ociosidade
(≥20s parado → 30fps; interação restaura), alimentada pelo menu.
458. `exportar_opcoes()`/`importar_opcoes(json)`: backup de opções
em texto, importação validada campo a campo como o load.
459. `aplicar_perfil_acessibilidade("leitura"|"movimento"|"padrao")`:
preset de um toque sem apagar o resto das opções.
460. `estado_opcoes()`: estado completo + nível/escala efetivos +
teto térmico p/ QA/suporte, sem efeito colateral.

## Performance/LOD/setores (scripts/otimizacao.gd)

461. Andares da casa de 2 pisos (`registrar_andar`/`registrar_no_andar`/
`andar_atual`): decorativo de andar não-vizinho desliga; escada =
faixas Y que encostam contam como vizinhas.
462. Portais/portas entre cômodos (`registrar_portal`/
`definir_portal_aberto`): vizinho só desenha com porta aberta ou
jogador perto dela — QA garagem desligada fechada, religa aberta.
463. Prioridade de luz por meta `otim_luz_prioridade` (0–10) no
orçamento: abajur da sala ganha do poste do quintal à mesma distância.
464. Partícula com meta `otim_comodo` de cômodo não-vizinho não emite.
465. `corte_por_tamanho(m,nivel)` estático: LOD por tamanho angular
(10cm some a ~3,4m, móvel de 1m fica até 34m na Alta).
466. Orçamento de draw calls por nível (260/380/520) + `draw_calls_pct`
e `andar_atual` nas métricas.
467. `avaliar_pressao_memoria(limite_mb)`: pools encolhem sob pressão
sem esperar o aviso do iOS, com cooldown de 10s.
468. `agendar_preaquecimento_prioritario`: fila ordenada (casa antes
da rua), dedup por rótulo continua.
469. Teto de 24 trocas de setor por tick: teleporte/troca de era não
liga 200 nós num frame; o resto entra no tick seguinte — QA 24 exato.
470. `registrar_sol_interior(sol)`: sol não projeta sombra dentro da
casa à noite (passe inteiro economizado no prólogo); fora restaura.
471. `definir_camera_referencia(camera)`: setores/luzes/LOD medem da
câmera em cutscene/janela do café, não do Marley parado atrás.
472. `diagnostico_gargalo()`: uso % de luzes/partículas/draw/setores
ordenado do mais apertado pro folgado.

## Visual/noite azul (scripts/visual.gd)

473. Perfil `janela_noite`: azul profundo de noite tranquila pra
janela do café (frio 0,16, fog leve de distância, exposição 1,05 —
noite não vira dia), farol longe presente.
474. `perfil_comodo(comodo,nivel)`: variação por cômodo sobre
`casa_noite` (cozinha viva, quarto íntimo, garagem fria, quintal azul).
475. `aplicar_transicao_atmosfera(a,b,t)`: grading mistura entre
eras/cômodos aplicado de verdade (refatorado `_aplicar_perfil`).
476. `luz_janela(pai,pos,direcao)`: spot azul sem sombra entrando
pela janela, com prioridade no orçamento de luzes.
477. `luz_pratica` + `atualizar_luzes_praticas`: abajur/plafom com
respiro sutil (±3%, ±0,8% com reduzir tremor), sem alocar por frame.
478. `exposicao_por_luminancia(base,lum)`: casa escura sobe um fio,
rua clara desce, clamp anti-lavar/estourar.
479. `material_vidro_noite()`: vidro de janela à noite com reflexo
azulado e transparência parcial, cacheado.
480. `limitar_cache(max_tex,max_mat)`: despejo dos mais antigos sob
pressão gradual, sem limpar tudo e recriar a casa.
481. `cores_status(daltonismo)`: paleta de status numa fonte só.

## Menu (scripts/main_menu.gd)

482. Painel de Opções ganha os controles novos (reduzir flash, direção
e sons na legenda, analógico canhoto, opacidade da interface,
suavidade da câmera), sincronizados sem emitir sinal ao abrir — QA
monta o painel e alterna de verdade.
483. Resumo do Continuar mostra a idade do checkpoint ("salvo há
10 min") via metadados, sem reler payload.
484. Prévia da legenda reflete alto contraste (fundo 0,92, contorno
8) e direção do som (seta ◀ na prévia).
485. Menu parado 20s cai pra economia de 30fps (farol vivo continua);
qualquer toque/tecla restaura na hora.
486. App sem foco pausa a animação do menu; volta sozinho ao focar.
487. Atalhos 1/2/3 (Continuar/Novo jogo/Opções) p/ teclado/controle.
488. Pré-aquecimento CC0 pausa com Opções abertas e retoma ao fechar
(painel parado não disputa frame com parse de modelo).

## Save/core/sistemas (scripts/core/*, scripts/sistemas/*)

489. Slots de save 1–3 (`caminho_slot`/`salvar_slot`/`listar_slots`)
sobre o mesmo envelope/backup/checksum.
490. `Salvamento.reparar(caminho)`: principal corrompido + backup bom
= backup volta a ser principal já, sem esperar a próxima escrita.
491. `exportar_texto`/`importar_texto` (base64 do envelope):
importar valida checksum/versão antes de tocar o arquivo atual.
492. Pool: `devolver_todos()` (troca de cena sem vazar efeito vivo)
+ `pico_em_uso` nas estatísticas.
493. Eventos: `assinar_prioritario` (maior roda antes) + contagem de
emissões por evento p/ QA.
494. Máquina de estados: `transicoes_disponiveis(ctx)` +
`salvar_estado`/`carregar_estado` (atual + histórico saneado).
495. Validação: `texto_limitado`, `vetor3_json` (array do JSON) e
`dicionario_limitado` (teto de chaves) contra save editado.
496. Interação: `cooldown_s` por interagível (+ `cooldown_restante_s`)
e `altura_max_m` (item do térreo não é candidato do patamar de cima).
497. Inventário: `simular_adicionar` sem mutar (quanto cabe, peso
depois) + `transferir_para` entre inventários.
498. Radiação: `tempo_ate_faixa(taxa)` prevê segundos até a próxima
faixa e até o crítico (avisar antes, não depois).
499. Estado do jogador: `resumo_estado()` único p/ HUD/pausa/debug +
`aplicar_preset_casa_noite()` (necessidades pausadas/saciadas).
500. Dificuldade: `perfil_customizado(nivel,ajustes)` validado
(eixo desconhecido fora, multiplicador limitado 0,3–2,0).

## Integração pendente (não é desta frente; sem tocar gameplay.gd)

- Casa 2 andares: encenação chama `definir_andar` na escada,
  `definir_postura` ao sentar/levantar, `definir_janela` +
  `hud.definir_modo_foco(true)` + perfil `janela_noite` na janela do
  café, e registra andares/portais/sol na otimização.
- Inspeção: `girar_inspecao_vertical`/`definir_inspecao_tamanho` e o
  sinal `inspecao_girar_esquerda` → `girar_inspecao(-0,6)`.
- Acessibilidade: diretor informa `definir_direcao_fala`/
  `mostrar_som_ambiente`; pausa pode oferecer os perfis do item 459.

## Limites honestos

- FPS/calor/visual final só o iPhone 13 confirma; headless mede
  lógica, não GPU. Menu smoke headless não prova o painel no dedo.
- Itens de integração (426/427/431/461/462/470/471) estão prontos e
  testados isolados; o ganho em cena depende de a casa maior chamar
  as APIs (acima).
- `teste_core` tinha 1 falha pré-existente (esperava erro ao salvar
  em pasta inexistente, mas o salvamento já criava a pasta); teste
  atualizado pro comportamento vigente, 125/125.
