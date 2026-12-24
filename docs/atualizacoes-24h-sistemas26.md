# Atualizações 24h — Onda 26: sistemas (integração onda 25)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas26`). A casa 25
pôs prateleira suspensa no quarto superior, prateleira
alta na garagem, mapa emoldurado na parede leste da
sala, xícaras penduradas na cozinha, catavento na grade
da sacada, armário de espelho no banheiro e baú de
brinquedos no quarto 3; a animação 25 mexeu só em
`corpo_mint.gd` (rosto/roupa), sem animação nova pra
ligar. Auditoria de órfãs refeita antes de mexer: 530
animações no catálogo de `personagem.gd`, restou 1 órfã
(`segurar_rosto_outro`, gesto em outra pessoa, sem
lugar na inspeção solo) — as órfãs ligáveis esgotaram
na onda 25, então esta onda liga os props da casa 25
pelo ciclo que ficou parado (quadro, 5 gestos desde a
onda 21 contra 28–57 dos outros), som no contato dos
gestos temáticos e ambiente por proximidade. Roteiro/
falas intactos (md5 de `prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa26-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas26` **48/48**; regressões
`qa_24h_sistemas25` 68/68, `qa_24h_sistemas24` 67/67 e
`qa_24h_cutscenes` 99/99.

## Ciclo do quadro: mapa da sala (append, sem quebrar QA)

1. Quadro: + `seguir_rota_mapa_estudo` (mapa
   emoldurado da parede leste da sala, casa 25).
2. Quadro: + `apontar_mapa_parede_estudo` (pino no mapa).
3. Quadro: + `pendurar_mapa_parede_estudo`.
4. Quadro: + `colar_postit_parede_estudo`.
5. Quadro: + `tirar_postit_parede_estudo`.
6. Quadro: + `encostar_parede`.
7. Quadro: + `sair_parede`.
8. Quadro: + `pegar_foto_moldura`.
9. Encerrar a inspeção para os gestos novos do quadro
   (loop/segura não vazam pra exploração).

## Som no contato (mapa, xícaras, espelho)

10. Mapa encosta na parede no contato de
    `pendurar_mapa_parede_estudo` (quadro, fase 0,45).
11. Dedo no papel no contato de
    `apontar_mapa_parede_estudo` (papel, fase 0,35).
12. Rota traçada no contato de
    `seguir_rota_mapa_estudo` (papel, fase 0,35).
13. Moldura sai na mão no contato de
    `pegar_foto_moldura` (quadro, fase 0,35).
14. Xícara sai do trilho no contato de
    `pegar_xicara_armario` (cerâmica, fase 0,40 —
    xícaras penduradas da cozinha, casa 25).
15. Xícara volta ao gancho no contato de
    `guardar_xicara_armario` (cerâmica, fase 0,40).
16. Escova trabalha no contato de `escovar_dentes`
    (plástico, fase 0,35 — armário de espelho do
    banheiro, casa 25).
17. Pente passa no contato de
    `pentear_cabelo_espelho` (tecido, fase 0,35).

## Ambiente da casa 25 (perto ouve, longe silêncio)

18. Xícaras penduradas no trilho da cozinha tilintam
    a menos de 2,7 m, a cada 16–28 s. Contador
    `_xicaras_pend_ouvidas26`.
19. Catavento central da grade da sacada gira a menos
    de 2,7 m, a cada 9–16 s. Contador
    `_catavento_central_ouvido26`. É o segundo
    catavento da sacada (o do canto leste, casa 20,
    segue no ponto dele).
20. Planta pendente da prateleira suspensa do quarto
    superior roça a menos de 2,5 m, a cada 12–21 s.
    Contador `_planta_pendente_ouvida26`.
21. Latas de tinta da prateleira alta da garagem
    tilintam a menos de 2,7 m, a cada 20–34 s.
    Contador `_latas_garagem_ouvidas26`. Distância ao
    quadrado nos quatro, sem sqrt por frame; intervalos
    longos e raio curto pra não empilhar com os
    ambientes das ondas 19–25.
22. `Audio.xicaras_penduradas(variacao)`: cerâmica
    leve nos ganchos, cacheado.
23. `Audio.catavento_central(variacao)`: giro mais
    lento/grave que o do canto leste, cacheado.
24. `Audio.planta_pendente(variacao)`: folhas em
    sussurro, cacheado.
25. `Audio.latas_prateleira_garagem(variacao)`: metal
    oco raro, cacheado.
26. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

27. Câmera: near por comprimento exato cacheado —
    braço assentado (espaço livre, o caso comum) não
    paga `smoothstep` por frame (contador
    `escritas_evitadas26`).
28. Câmera: FOV base por tamanho de viewport
    cacheado — sem `atan`/`tan` por frame parado.
29. HUD: pulso do status zerado (repouso) não paga
    `maxf` por frame (contador `escritas_evitadas26`).
30. HUD: alfa do status assentado no alvo não paga
    `move_toward` por frame — eram os últimos dois
    sem guarda no `_process` do HUD.
31. Visual: `misturar_perfis_em` itera o dicionário
    direto — `a.keys()` alocava um Array de ~35 chaves
    por frame da transição, o lixo que o rascunho da
    onda 25 veio evitar.
32. Visual: últimos dois perfis de leitura em slots
    (era+nível) — a transição pede era_a/era_b
    alternados por frame e montava chave String + hash
    a cada pedido; um slot só erraria sempre na
    alternância (contador `leituras_evitadas26`).
33. Visual: `limpar_cache` solta os slots de leitura
    junto (pressão de memória não segura dicionário
    pelo atalho).
34. Otimização: timer de LOD já zerado (sem
    personagem registrado) não reescreve por frame
    (contador `timer_evitados26`).
35. Otimização: timer de debug já zerado (overlay
    escondido) idem.

## Contagem

**35 itens** nesta onda. Acumulado da frente de sistemas:
~3.966 + 35 = **~4.001** (sem somar as frentes paralelas
de animação/casa das ondas 25–26, que a integração final
fecha — número honesto, sem inflar com contagem alheia).
Onda menor que as anteriores porque as órfãs ligáveis
esgotaram: gesto reaproveitado em ciclo novo só entrou
onde havia buraco real (quadro parado desde a onda 21),
não append em todos os ciclos pra fazer número.

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 mapa, 0,40 xícara, 0,35 papel/moldura/escova/
  pente), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Ambiente da casa 25 é por distância ao ponto fixo
  (2,32/2,22/−14,88; −1,6/4,42/−6,14; −3,4/4,62/−14,7;
  6,38/2,12/−15,7), não por nó do mundo: se a frente
  casa mover os props, o som fica no lugar velho
  (mesmo limite das ondas 19–25). Dois cataventos na
  sacada (canto leste casa 20 + central casa 25) pode
  soar dobrado no meio da sacada — conferir de ouvido
  no aparelho. Baú de brinquedos e mapa não ganharam
  ambiente (madeira/papel parado não soa sozinho); o
  mapa entrou pelo ciclo do quadro.
- Gestos do quadro são poses antigas do catálogo com
  lugar novo (mapa da sala), não animação nova —
  qualidade do gesto é o teste no iPhone 13.
  `segurar_rosto_outro` segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O cache de near é por
  comprimento exato: braço andando recalcula (correto),
  só o assentado economiza. Slots de leitura guardam
  referência ao perfil somente-leitura já cacheado;
  `limpar_cache` solta os dois.
