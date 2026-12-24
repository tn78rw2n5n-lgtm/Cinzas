# Atualizações 24h — Onda 34: sistemas (integração casa 33)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas34`). A casa 33
pôs cadeira de balanço balançando na sacada, alvo de
dardos na garagem, cesta de piquenique no quintal,
varal de fotos no quarto do Marley, câmera/binóculo no
topo da estante da sala, liquidificador na mesa da
cozinha e mala sobre o guarda-roupa do quarto superior;
não há animação 33 nova pra ligar. Como nas ondas
anteriores, esta liga os props da casa 33 por gesto
temático já existente no ciclo certo (append no fim,
sem quebrar os giros anteriores), som no contato e
ambiente por proximidade onde faz sentido. Roteiro/falas
intactos (md5 de `prologo-roteiro-usuario.md`
52a26ab6…, `capitulo1-roteiro-usuario.md` 24e2fb50…,
`prologo.gd` 7e5d0775… e `capitulo1.gd` 3b099cc4…
conferidos antes/depois, iguais). Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa34-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas34` **45/45**; regressão
`qa_24h_sistemas33` **46/46**. A primeira rodada pegou
`carregar_cesto` inexistente no corpo Mint (3 falhas);
trocado por `carregar_balde`, recopiada e rerodada
limpa. Nenhum arquivo de outra frente foi capturado no
meio da edição nesta onda.

## Gestos da casa 33 nos ciclos (append temático)

1. Janela (44→45): + `balancar_cadeira_varanda`
   (cadeira de balanço do centro-leste da sacada).
2. Bancada (61→62): + `mirar_arma` (mira no alvo de
   dardos da parede norte da garagem).
3. Animal/papagaio (34→35): + `carregar_balde`
   (cesta de piquenique ao lado da mesa plástica do
   quintal, carregada pela alça).
4. Foto (38→39): + `prender_prendedor_varal` (foto
   presa no varal da divisória sul do quarto do
   Marley).
5. Quadro (20→21, ciclo mais curto): +
   `examinar_objeto` (câmera/binóculo do topo da
   estante da sala na mão).
6. Xícara (36→37): + `abrir_garrafa_suco` (suco do
   liquidificador da mesa da cozinha).
7. Caixinha (42→43): + `fechar_mala` (mala sobre o
   guarda-roupa do quarto superior).
8. Encerrar a inspeção para `mirar_arma`,
   `prender_prendedor_varal`, `abrir_garrafa_suco` e
   `fechar_mala` (balançar a cadeira, carregar o
   balde/cesta e examinar o objeto já estavam na
   lista; prender o prendedor já vazava do ciclo da
   janela — loop não vaza pra exploração).

## Som no contato (os sete gestos)

9. Cadeira range no contato de
   `balancar_cadeira_varanda` (madeira, fase 0,45).
10. Mira assenta no contato de `mirar_arma`
    (plástico, fase 0,40).
11. Cesta carrega no contato de `carregar_balde`
    (tecido, fase 0,40).
12. Pregador prende no contato de
    `prender_prendedor_varal` (papel, fase 0,40).
13. Câmera/binóculo examina no contato de
    `examinar_objeto` (plástico, fase 0,40).
14. Suco abre no contato de `abrir_garrafa_suco`
    (vidro, fase 0,40).
15. Mala fecha no contato de `fechar_mala` (tecido,
    fase 0,45). Nenhum dos sete tinha som de contato
    antes — vale também nos ciclos/cenas antigos onde
    esses gestos já apareciam.

## Ambiente da casa 33 (perto ouve, longe silêncio)

16. Cadeira de balanço range devagar na sacada a
    menos de 2,5 m, a cada 13–22 s (ela já balança no
    mundo; o som acompanha). Contador
    `_balanco_sacada_ouvido34`.
17. Fotos do varal mexem no vento do quarto do
    Marley a menos de 2,5 m, a cada 15–26 s. Contador
    `_varal_fotos_ouvido34`. Distância ao quadrado nos
    dois, sem sqrt por frame; intervalos longos e raio
    curto pra não empilhar com os ambientes das ondas
    19–33. Alvo de dardos, cesta, câmera/binóculo,
    liquidificador desligado e mala não ganharam
    ambiente (parados não soam sozinhos); entraram
    pelos gestos.
18. `Audio.balanco_sacada(variacao)`: patins de
    madeira rangendo baixo no vai-e-vem, cacheado.
19. `Audio.varal_fotos_quarto(variacao)`: papel e
    pregadores no vento, cacheado.
20. `preaquecer_casa_noite` inclui os dois.

## Câmera, HUD, visual, otimização (guardas de escrita)

21. Câmera: `definir_yaw` com yaw exato assentado
    (corte repetido com o mesmo valor, rig já na
    âncora) não paga os 3 `is_equal_approx` (contador
    `escritas_evitadas34`, snap igual).
22. Câmera: `definir_enquadramento_cinematografico`
    com lado exato (±1) idem, sem approx.
23. HUD: `definir_interacao_progresso` com fração
    exata repetida não paga approx (contador
    `escritas_evitadas34`).
24. HUD: `definir_hud_opacidade` com opacidade exata
    repetida idem.
25. Visual: membership da célula celular de
    `conjunto()` por `match` — o Array de 10 tipos
    alocava a cada geração (contador
    `leituras_evitadas34`, tipos iguais).
26. Visual: membership de `com_altura` idem (Array
    de 8 tipos).
27. Otimização: fator de `_aplicar_objetos_casa` por
    `match` — o literal alocava Array a cada chamada
    (contador `intervalos_evitados34_static`, valores
    iguais).
28. Otimização: `alfa_feixe(nivel)` por `match` nos
    2 sites (criar/aplicar feixe do farol).
29. Otimização: `segmentos_feixe(nivel)` idem nos 2
    sites.
30. Otimização: `corte_sombra(nivel)` idem nos 2
    sites (`_aplicar_sombras` e
    `_avaliar_sombras_distancia`, tick de 4x/s).

## Contagem

**30 itens** nesta onda. Acumulado da frente de sistemas:
~4.235 + 30 = **~4.265** (sem somar as frentes paralelas
de animação/casa das ondas 33–34, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 cadeira/mala, 0,40 os outros cinco), não
  metadado do corpo: se a frente de animação retocar
  os quadros, dessincroniza.
- Ambiente da casa 33 é por distância ao ponto fixo
  (0,75/3,7/−6,75; −1,9/2,06/−11,5), não por nó do
  mundo: se a frente casa mover os props, o som fica
  no lugar velho (mesmo limite das ondas 19–33). O
  rangido do balanço não é sincronizado com a fase da
  animação da cadeira no mundo — é ambiente raro e
  baixo; se soar fora de fase no aparelho, é só tirar
  o ambiente dela.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 33), não animação nova — qualidade
  do gesto é o teste no iPhone 13. `mirar_arma` mira,
  não arremessa o dardo; `carregar_balde` carrega
  pela alça, não abre a tampa da cesta;
  `examinar_objeto` examina na mão, não olha pelo
  binóculo nem fotografa; `abrir_garrafa_suco` abre o
  suco, não liga o liquidificador. O ciclo da bancada
  já vai a 62 giros: o gesto do alvo só aparece
  girando muito — é o preço do append sem quebrar os
  giros anteriores. `segurar_rosto_outro` segue órfã
  de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. O `conjunto()` visual
  só economiza a alocação dos Arrays de membership na
  geração (cache hit já não pagava); as tabelas de
  otimização economizam a alocação do Array, não a
  chamada; as guardas exatas de câmera/HUD só valem
  no valor repetido exato — valor próximo mas
  diferente segue pagando o approx de sempre.
