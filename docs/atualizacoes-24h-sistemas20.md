# Atualizações 24h — Onda 20: sistemas (integração onda 19)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas20`). A casa 19 pôs
relógio de pêndulo na sala, porta-chaves no hall,
prateleira de temperos, tapete/chinelos, frascos no
banheiro, prateleira alta na garagem e planta/luminária/
livros no estar superior; a animação 19 poliu rosto/mãos/
marcha sem animação nova. Esta onda liga os props da
casa 19 com animações órfãs do catálogo (sem chamador
fora de `personagem.gd`, auditadas antes de mexer) e som
ambiente por proximidade. Roteiro/falas intactos. Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa20-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
antes de mexer, QA19/18/17 re-rodados na árvore assentada
da onda 19 — 44/44, 44/44, 22/22, sem falha de integração.
Depois: QA novo `qa_24h_sistemas20` **48/48**, regressões
`qa_24h_sistemas19` 44/44, `qa_24h_sistemas18` 44/44,
`qa_24h_sistemas17` 22/22, `qa_24h_cutscenes` 99/99 e
`qa_playthrough --cenario=menu` 17/17 (uma rodada do menu
deu 12/5 sob carga paralela das outras frentes — cenário
sensível a FPS; re-rodado 2× verde, inclusive com os
arquivos desta onda revertidos na cópia pra isolar).
As frentes animação/casa 20 mexiam em
`personagem.gd`/`corpo_mint.gd`/`mundo.gd` durante a
rodada (fora da cópia de QA); integração final re-roda
QA20 + regressões com as frentes 20 assentadas. Erros de
loader de textura CC0 na cópia são pré-existentes de
outra frente, sem `SCRIPT ERROR`.

## Ciclos de girar da inspeção (append, sem quebrar QA)

1. Violão: + `tocar_violao` (órfão; tocar de verdade).
2. Xícara: + `servir_cafe`.
3. Xícara: + `encher_copo`.
4. Janela: + `acender_abajur` (luminária do estar
   superior, casa 19).
5. Janela: + `apagar_abajur`.
6. Janela: + `regar_planta` (planta do estar superior).
7. Janela: + `podar_planta`.
8. Caderno: + `pegar_livro` (livros do estar/prateleira
   do quarto, casas 18–19).
9. Caderno: + `abrir_livro_estudo_mesa`.
10. Caderno: + `marcar_pagina_livro_estudo`.
11. Caderno: + `fechar_livro_estudo_mesa`.
12. Caderno: + `empilhar_livros_mesa` (pilha do estar).
13. Mural: + `abrir_geladeira` (cozinha dos temperos).
14. Mural: + `fechar_geladeira`.
15. Bancada: + `pousar_caixa_ferramentas_bancada`.
16. Bancada: + `pegar_escada_garagem` (prateleira alta
    da garagem, casa 19).
17. Bancada: + `apoiar_escada_parede`.
18. Caixinha: + `sacudir_tapete` (tapete de beira de
    cama, casa 19).
19. Caixinha: + `ajeitar_travesseiro`.
20. Caixinha: + `arrumar_cama`.
21. Foto: + `pegar_fotografia` (órfão).
22. Foto: + `escovar_dentes` (frascos do banheiro,
    casa 19, no espelho).
23. Foto: + `lavar_rosto`.
24. Papagaio: + `alimentar_gato_calcada`.
25. Papagaio: + `por_agua_gato_tigela`.
26. Relógio: + `destrancar_porta` (porta-chaves do
    hall, casa 19).
27. Relógio: + `trancar_porta`.
28. Encerrar a inspeção para as 27 novas (loop/segura
    não vazam pra exploração).

## Som no contato + ambiente da casa 19

29. Fechadura soa no contato de
    `destrancar_porta`/`trancar_porta` (metal, fase
    0,45 dos quadros), não no disparo.
30. Clique do abajur no contato de
    `acender_abajur`/`apagar_abajur` (fase 0,40).
31. Papel do livro no contato de
    `pegar_livro`/`empilhar_livros_mesa` (fase 0,35).
32. Pêndulo da sala (casa 19) tic-taca quando o Marley
    está a menos de 4,2 m na exploração, a cada 4–7 s;
    longe, silêncio. Contador `_pendulo_ouvidos20`.
33. Porta-chaves do hall (casa 19) tilinta a menos de
    2,2 m, a cada 17–29 s. Contador `_chaves_ouvidas20`.
    Distância ao quadrado nos dois, sem sqrt por frame.
34. `Audio.pendulo_relogio(variacao)`: tic-tac de
    madeira sintetizado, cacheado por variação.
35. `Audio.chaves_porta(variacao)`: tilintar metálico
    curto, cacheado.
36. `preaquecer_casa_noite` inclui pêndulo e chaves.

## Câmera, HUD, visual, otimização (guardas de escrita)

37. Câmera: âncora assentada não reescreve
    `global_position` (contador `escritas_evitadas20`).
38. Câmera: âncora a menos de 0,1 mm do destino assenta
    exata uma vez (lerp assintótico nunca chegava e
    escrevia todo frame parado).
39. HUD: `visible=false` assentado do painel de
    inspeção não reescreve por frame (contador
    `escritas_evitadas20`).
40. Visual: luz prática apagada (energia_base 0) não
    paga sin/meta de fase em `atualizar_luzes_praticas`.
41. Otimização: overlay de debug monta o texto local e
    escreve 1× no rótulo (eram 3 escritas = 3 relayouts
    por atualização), e só se o texto mudou.

## Contagem

**41 itens** nesta onda. Acumulado da frente de sistemas:
~3.669 + 41 = **~3.710** (sem somar as frentes paralelas
de animação/casa das ondas 19–20, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato das antigas são lidas dos quadros
  pelo diretor (0,45 fechadura, 0,40 abajur, 0,35
  livro), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Pêndulo/chaves são por distância ao ponto fixo da
  casa 19 (−4,9/1,95/−7,19 e 4,68/1,5/−8,15), não por
  nó do mundo: se a frente casa mover os props, o som
  fica no lugar velho (mesmo limite das conchas).
- Animações órfãs ligadas são poses antigas do
  catálogo: gesto com lugar na casa, não animação nova
  — qualidade do gesto é o teste no iPhone 13.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho.
