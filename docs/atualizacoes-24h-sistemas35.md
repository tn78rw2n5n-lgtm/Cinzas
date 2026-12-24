# Atualizações 24h — Onda 35: sistemas (integração casa 34)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas35`). A casa 34
pôs ventilador de pé girando/oscilando no estar
superior, caixa de correio na calçada, cafeteira e
bule na mesa da cozinha, prateleira alta na garagem,
aspirador de pó no quarto 3 e pintura da Farolândia
na parede leste da sala, mais as colisões da cadeira
de balanço e do telescópio da sacada (colisão é da
frente casa; nada a ligar aqui); não há animação 34
nova pra ligar. Como nas ondas anteriores, esta liga
os props da casa 34 por gesto temático já existente
no ciclo certo (append no fim, sem quebrar os giros
anteriores), som no contato e ambiente por
proximidade onde faz sentido. Roteiro/falas intactos
(md5 de `prologo-roteiro-usuario.md` 52a26ab6…,
`capitulo1-roteiro-usuario.md` 24e2fb50…,
`prologo.gd` 7e5d0775… e `capitulo1.gd` 3b099cc4…
conferidos antes/depois, iguais). Nada publicado.

Verificação (cópia isolada em `~/workspace/.qa35-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas35` **49/49**; regressão
`qa_24h_sistemas34` **45/45**. Arquivos da frente
idênticos entre o repositório e a cópia do QA
(`diff` vazio nos 6 scripts + QA).

## Gestos da casa 34 nos ciclos (append temático)

1. Janela (45→46): + `ajustar_ventilador_mesa`
   (cabeça do ventilador de pé do trecho oeste do
   estar superior).
2. Caderno (37→38): + `pegar_correio_caixa` (carta/
   jornal da caixa de correio da calçada; o gesto já
   existia no ciclo da caixinha, entra também aqui).
3. Xícara (37→38): + `passar_cafe` (cafeteira e bule
   da mesa da cozinha).
4. Bancada (62→63): + `pegar_caixa_papelao` (caixa
   etiquetada da prateleira alta da garagem).
5. Caixinha (43→44): + `passar_pano_chao` (chão do
   quarto 3, junto do aspirador de pó do canto
   noroeste).
6. Quadro (21→22, ciclo mais curto): +
   `olhar_ceu_noite` (farol, lua e mar da pintura da
   Farolândia da parede leste da sala).
7. Encerrar a inspeção para `pegar_correio_caixa`,
   `passar_cafe` e `pegar_caixa_papelao` (ajustar o
   ventilador, passar o pano e olhar o céu já estavam
   na lista; loop não vaza pra exploração).

## Som no contato (cinco gestos novos)

8. Ventilador ajusta no contato de
   `ajustar_ventilador_mesa` (plástico, fase 0,40).
9. Correio sai no contato de `pegar_correio_caixa`
   (papel, fase 0,40).
10. Café passa no contato de `passar_cafe` (metal do
    bule, fase 0,40).
11. Caixa sai no contato de `pegar_caixa_papelao`
    (papelão, fase 0,45).
12. Pano passa no contato de `passar_pano_chao`
    (tecido, fase 0,45). Nenhum dos cinco tinha som
    de contato antes — vale também nos ciclos/cenas
    antigos onde esses gestos já apareciam.
    `olhar_ceu_noite` já tinha som, não conta de novo.

## Ambiente da casa 34 (perto ouve, longe silêncio)

13. Ventilador de pé zumbe no estar superior a menos
    de 2,5 m, a cada 10–17 s (ele já gira/oscila no
    mundo; o som acompanha). Contador
    `_ventilador_pe_ouvido35`.
14. Cafeteira borbulha baixo na mesa da cozinha a
    menos de 2,5 m, a cada 14–24 s. Contador
    `_cafeteira_ouvida35`. Distância ao quadrado nos
    dois, sem sqrt por frame; intervalos longos e
    raio curto pra não empilhar com os ambientes das
    ondas 19–34. Caixa de correio, prateleira,
    aspirador desligado e pintura não ganharam
    ambiente (parados não soam sozinhos); entraram
    pelos gestos.
15. `Audio.ventilador_pe_estar(variacao)`: motor
    zumbindo baixo e pás cortando o ar, cacheado.
16. `Audio.cafeteira_cozinha(variacao)`: borbulha da
    jarra e gota no café, cacheado.
17. `preaquecer_casa_noite` inclui os dois.

## Câmera, HUD, visual, otimização, áudio (guardas)

18. Câmera: `definir_inspecao` exata assentada (mesmo
    foco/distância, giro 0, pitch 0,12) não paga os
    3 `is_equal_approx` (contador
    `escritas_evitadas35`, snap igual).
19. Câmera: `definir_janela` com lado exato (±1)
    idem, sem approx.
20. Câmera: `definir_inspecao_tamanho` com raio exato
    repetido idem.
21. Câmera: `definir_limites_pitch` com limites
    exatos repetidos idem.
22. Câmera: `definir_postura` com altura exata
    assentada idem.
23. HUD: `animar_fade` com alvo exato assentado não
    paga os 2 approx (contador `escritas_evitadas35`).
24. HUD: `mostrar_som_ambiente` repetido (mesmo texto
    e bucket de direção guardado) renova o expira sem
    montar a string do rótulo de novo.
25. HUD: `definir_direcao_fala` com direção exata
    repetida não paga `signf`/`absf` nem reescreve.
26. Visual: membership de retrato de
    `textura_quadro()` por `match` — o Array alocava
    a cada geração (contador `leituras_evitadas35`,
    tipos iguais).
27. Visual: índices do quad `[0, 1, 2, 0, 2, 3]` em
    constante partilhada nos 4 sites (grama/rocha/
    copa) — o literal alocava Array a cada malha
    gerada.
28. Otimização: `registrar_objeto_casa` com corte
    exato repetido não paga approx (contador
    `intervalos_evitados35_static`).
29. Otimização: `registrar_andar` com faixa exata
    repetida idem.
30. Áudio: ação de `inspecao_som()` por `match` — o
    Array de membership alocava a cada som de contato
    (contador `leituras_evitadas35`).
31. Áudio: material de `inspecao_som()` com um
    `to_lower()` só (eram dois por chamada; maiúsculo
    continua caindo no mesmo cache).

## Contagem

**31 itens** nesta onda. Acumulado da frente de sistemas:
~4.265 + 31 = **~4.296** (sem somar as frentes paralelas
de animação/casa das ondas 34–35, que a integração final
fecha — número honesto, sem inflar com contagem alheia).

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 caixa/pano, 0,40 os outros três), não
  metadado do corpo: se a frente de animação retocar
  os quadros, dessincroniza.
- Ambiente da casa 34 é por distância ao ponto fixo
  (−4,55/4,2/−10,55; 2,34/1,05/−13,78), não por nó do
  mundo: se a frente casa mover os props, o som fica
  no lugar velho (mesmo limite das ondas 19–34). O
  zumbido do ventilador não é sincronizado com a fase
  da oscilação no mundo — é ambiente raro e baixo; se
  soar fora de fase no aparelho, é só tirar o
  ambiente dele. A cafeteira borbulha mesmo sem
  ninguém ter ligado — lê como café recém-passado;
  se incomodar no aparelho, sai o ambiente e fica o
  gesto.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 34), não animação nova — qualidade
  do gesto é o teste no iPhone 13.
  `ajustar_ventilador_mesa` ajusta a cabeça, não liga/
  desliga o ventilador de pé; `pegar_correio_caixa`
  pega a carta, não abre a tampa nem a bandeirinha;
  `passar_cafe` passa o café, não liga a cafeteira
  nem serve do bule; `pegar_caixa_papelao` pega a
  caixa, não alcança a prateleira alta com escada;
  `passar_pano_chao` limpa o chão junto do aspirador,
  não aspira (não há gesto de aspirar no catálogo);
  `olhar_ceu_noite` contempla a pintura, não pendura
  nem endireita (esses já estavam no ciclo). O ciclo
  da bancada já vai a 63 giros: o gesto da prateleira
  só aparece girando muito — é o preço do append sem
  quebrar os giros anteriores. `segurar_rosto_outro`
  segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. As guardas exatas de
  câmera/HUD/otimização só valem no valor repetido
  exato — valor próximo mas diferente segue pagando o
  approx de sempre; o `mostrar_som_ambiente` só
  economiza a montagem da string no repetido exato;
  os índices partilhados e o retrato por `match` só
  economizam a alocação na geração (cache hit já não
  pagava); `inspecao_som` economiza a alocação do
  Array e um `to_lower()` por som de contato, não a
  síntese (cacheada).
