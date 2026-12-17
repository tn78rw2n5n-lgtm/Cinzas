# PRÓLOGO — encenação final (Frentes AM+AS, Operação Marley, 2026-12-17)

Posse: `scripts/prologo.gd` + este doc. Roteiro do usuário
(`docs/prologo-roteiro-usuario.md`) palavra por palavra: nenhuma fala
cortada, reescrita ou reordenada; intervalos reais entre falas;
pulável (botão "Pular ▸" do gameplay, intocado).

## Prova mecânica (antes/depois)

Dump headless dos 136 passos (`Prologo.passos()` +
`duracao_exibicao()` + `intervalo_entre()`) antes e depois das
edições, comparando passo a passo
`índice|duração|exibição|intervalo|legenda`:

- **Idêntico nos 136 passos.** SHA-256 das 136 linhas
  (índice/duração/exibição/intervalo/legenda), antes e depois:
  `4db356888c9e3f39fcf5e83ca5b3f955cef468f44a56f044a13984794860d42b`
- **Total: 397,4269 s** (6min37,4) antes e depois — nenhum tempo
  mudou, logo nenhuma justificativa de tempo foi necessária.
- Intervalos: mínimo 0,35 s (WhatsApp), máximo 0,80 s (emocional);
  nunca zero, nunca fala em cima da outra.
- Posição/alvo de câmera idênticos nos 136 passos; só `acao`
  (gesto/expr/olhar/anim) e 3 derivas mudaram — 44 passos.
- Expressões `expr_`: 65 → 68. Olhares `olhar_<ator>`: 67 → 82
  (a contagem anterior de 68 incluía o `anim:olhar_tv` removido).
- Gesto corporal repetido em passos seguidos p/ o mesmo ator:
  13 ocorrências antes (celular 11× no WhatsApp, enfase 3× nos
  escombros) → **0 depois** (verificação mecânica sobre o dump).
- Duas `anim:` do mesmo ator no mesmo passo: 6 antes → 0 depois
  (a segunda substituía a primeira no mesmo frame em
  `personagem.gd:2139 tocar_animacao`).

Headless: dump com 0 `SCRIPT ERROR`;
`qa_playthrough.tscn --cenario=playthrough --escolha=ajudar
--prologo=inteiro` (HOME isolado, sem tocar o harness): "novo jogo:
PRÓLOGO" ok, "prólogo inteiro terminou (480s simulados)" ok,
"135 passos percorridos" ok, `duracao_total=397.4269`,
"pós-prólogo: ESCOMBROS/controle ativo" ok, **0 `SCRIPT ERROR`**.
As falhas posteriores do cenário (pertences/garrafa em diante) são
pós-prólogo, fora desta posse, com outras frentes editando
gameplay/personagem/mundo ao mesmo tempo — não atribuídas a esta
frente. Uma primeira rodada sem HOME isolado falhou já em "novo
jogo: PRÓLOGO" por colisão de `user://progresso.json` com QA
concorrente; a rodada isolada acima é a válida.

## Regras de encenação aplicadas (também no cabeçalho de prologo.gd)

1. Gesto corporal nunca repete em passos seguidos p/ o mesmo ator.
2. `gesto:<ator>:olhar` (varredura de cabeça ±0,45 rad) só **sem
   interlocutor**: procurar coisas no quarto (120), origem do som
   (123), escutar no "[sem resposta]" (129). Com interlocutor vai
   `olhar_<ator>`: o `olhar_para` do personagem vence o
   `olhar_desvio` automático do gameplay (`personagem.gd:1418`,
   `gameplay.gd:1424 _atualizar_falante`) e **persiste** até ser
   reemitido — por isso reemiti a cada troca de interlocutor onde o
   olhar estava vencido (Marley olhando pra Marquise enquanto o
   Josias/Amaric falava etc.).
3. Uma `anim:` por ator por passo.
4. Deriva de câmera nunca cruza divisória: no quarto, x final
   sempre < −1,2 (divisória x=−1,2, z −15..−10,2).
5. `expr_`/`olhar_` antes do gesto corporal do passo (já era a
   regra; conferida em todos os passos, sem violação).

## Mudanças por cena (só encenação; índices 0-based do dump)

### Cena 1 — notícias (0–11)
- 0: removido `anim:marley:olhar_tv` (fallback = varredura de
  cabeça, contradizia o `olhar_tv` fixo; tela preta ainda por cima).
- 5: `anim:marley:mexer_celular` na rubrica "distraído entre a TV e
  o celular" (antes sem ação nenhuma).
- 6: `olhar_tv` reemitido — ele volta pra TV na última notícia.
- 11: `mexer_celular` removido (cancelava `levantar_sofa` no mesmo
  frame; roteiro: celular fica no sofá) + `olhar_tv` — "olha uma
  última vez para a televisão", como o roteiro pede.
- Mantido: `enfase` da Marquise em 7 e 10 (chamando da cozinha,
  separados por 2 passos — motivo, não repetição em sequência).

### Cena 2 — jantar alegre (12–68)
- Olhares vencidos corrigidos: 21 Marley→Josias, 24/35/40/66
  Marley→Amaric, 30 Josias varredura→`olhar_marley`, 37 Marquise
  varredura→`olhar_marley`, 44 Marley→Josias, 45 Amaric→Josias,
  48 Josias→Marley, 68 Josias→Marley no riso final.
- 22/23: `servir_mesa` só no 23 ("Quero." — ela serve ao ouvir o
  sim; antes reiniciava em dois passos seguidos).
- 43/44: `anim:josias:beber` movido de 44 (Josias falando e
  bebendo ao mesmo tempo) p/ 43 (roteiro: "Josias bebe água" antes
  da fala dele).
- 52: `enfase` do Amaric na punchline da piada (antes só no setup).
- 61/67: `pegar_prato` (61) e `lavar_louca` (67) separados —
  antes os dois no 61, o primeiro nunca aparecia; no 67 ela fala
  da pia lavando, coerente.
- Expressões do jantar já estavam certas (alegria geral, neutro do
  Marley na piada, suspiros) — intocadas.

### Cena 3 — sofá/WhatsApp (69–99)
- 69: removidos `espreguicar`+`mexer_celular` (o segundo cancelava
  o `deitar_sofa` que `cena_sofa` agenda; celular ainda só vibrou,
  ele pega no 70).
- 70–82 WhatsApp: alternância ler/responder — mensagem do Kaick =
  `gesto:marley:celular` (lendo, cabeça baixa), resposta do Marley
  = `anim:marley:digitar`. Antes: `celular` em 11 passos seguidos
  reiniciando o gesto a cada ~1,4 s. Legibilidade intocada
  (exibição 1,05–1,70 s + intervalo 0,35 s, como já estava).
- 83: removido `enfase` do Marley sorrindo (braço de ênfase sem
  fala); expr/olhares carregam.
- 85: `expr_neutro` do Marley ao responder a mãe (o sorriso do
  WhatsApp não fica congelado a conversa inteira).
- 88: Marquise `expr_tristeza`→`expr_neutro`+suspiro em
  "Rapidinho… Sei." (desconfiança carinhosa, não tristeza);
  tristeza fica só no 93 "Marley…" (o olhar de mãe), que trocou a
  varredura pro vazio por `olhar_marley` fixo nele.
- 99: removido `anim:marquise:abracar` enquanto ela já anda pra
  cozinha (abraço foi no 97, beijo na cabeça).

### Cena 4 — último momento com Amaric (100–122)
- 100: varredura de cabeça → `olhar_tv` (a TV voltou ao
  noticiário; ele olha pra ela, medo no rosto).
- 110: `expr_alegria` do Marley em "Tá bom, pai." (roteiro:
  "Marley sorri") — despedida banal e leve, ninguém sabe.
- 111: removido `anim:amaric:chamar` (fallback = enfase) porque o
  112 já é `enfase` no "Ô, Marley!" — dois enfases seguidos.
- 113: removida varredura após `olhar_amaric` no "Oi?" (ele vira
  pro pai e fica nele).
- 120: `guardar_mochila` removido (cancelava `procurar_caixa`);
  varredura de cabeça procurando as coisas no quarto.
- 121/122: ler = `gesto:celular`, digitar = `anim:digitar`
  (antes `mexer_celular`+`digitar` juntos no 121 e gesto de segurar
  no passo "digitando…").
- Derivas do quarto recolhidas: 122 x 0,10→0,02 e 123 x 0,05→−0,04
  (câmera terminava a 5 cm da divisória, dentro do near=0,08).

### Cena 5 — explosão e escombros (123–135)
- 123: varredura de cabeça procurando a origem do som + medo.
  O corte de música/ambiente que o roteiro pede já existe e não é
  desta posse: `gameplay.gd:1602 "pre_explosao"` para
  ambiente/camada/extra e silencia a cidade, agenda a explosão
  1,35 s depois (`gameplay.gd:1611-1612`); `onda` 1619, `apagao`
  1623 (zumbido). Nada a editar aqui — só registrar.
- 124: `anim:proteger_cabeca`→`anim:proteger_rosto` (animação real
  do personagem, antebraços no rosto; o token antigo caía no
  fallback suspiro). Deriva (0,28,−0,34,0,30)→(−0,18,−0,30,0,22):
  a antiga **atravessava a divisória** x=−1,2 do quarto durante o
  tremor (terminava em x=−1,07, do outro lado da parede).
- 126: `expr_sofrimento` já na volta fragmentada da imagem.
- 129 "[sem resposta]": varredura de cabeça escutando/procurando —
  o silêncio com valor narrativo ganha corpo sem fala nova.
- 130–132: enfase / `anim:tossir` (poeira, animação real) / enfase
  — antes enfase 3× seguidas. Sofrimento/tristeza mantidos.
- Ritmo intocado: silêncios de 2,5 s (sem resposta), 4,4 s (preto),
  5,6 s (dois dias), 4,2 s (fresta de luz) e intervalos de 0,80 s
  em toda a cena — como já estavam.

## Câmera (auditoria)

- Planos e alvos intocados. Distância câmera→alvo mínima 1,38 m
  (COZ_MARLEY, fov 42) — plano médio, nenhum close extremo de rosto
  que exponha defeito; TV_CLOSE é close da TV, não do rosto.
- Passos sem corte deslizam dentro do mesmo cômodo/plano (TV,
  cozinha geral, WhatsApp, corredor, quarto, escombros) ou pelo
  vão da sala (passo 5); nenhum caminho cruza parede/móvel —
  conferido contra o layout no cabeçalho de `prologo.gd`. A única
  travessia era a deriva do 124, corrigida acima.

## Fecho olhar_limpar/expr_limpar (Frente AS, 2026-12-17)

A Frente AP adicionou ao canal do diretor
(`personagem.gd _gesto_diretor`) `olhar_limpar` → `limpar_olhar()`
e `expr_limpar` → neutro. Emitidos só onde o interlocutor/cena
acabou — 4 passos alterados, 7× `olhar_limpar` + 5× `expr_limpar`,
sempre antes do gesto corporal do passo:

- **69** (corte jantar→sofá, `cena_sofa`): Amaric/Josias/Marquise
  `expr_limpar`+`olhar_limpar` — o riso do 68 (`expr_alegria`+
  `olhar_marley` nos três) não fica congelado fora de quadro; a
  Marquise entra neutra no WhatsApp e sorri de novo no 83, o
  Amaric volta com `expr_alegria`/`olhar_marley` no 103, o Josias
  não reaparece. Marley já ganhava `expr_neutro`+`olhar_tv`.
- **100** (TV volta ao noticiário): Marquise `expr_limpar`+
  `olhar_limpar` ao voltar pra cozinha (movimentos 99–101) — a
  despedida acabou no 98/99, ela não atravessa a casa de cabeça
  presa no Marley. Não reaparece.
- **120** (quarto, procurando as coisas): Marley `olhar_limpar`
  antes da varredura `gesto:marley:olhar` — o `olhar_amaric` do
  corredor (118/119, interlocutor presente, mantido) não entra no
  quarto/explosão; Amaric `expr_limpar`+`olhar_limpar` (sentou no
  sofá no 118, última aparição). WhatsApp 121/122 e varredura do
  123 herdam o olhar limpo — sem reemissão redundante.
- **126** (escombros, imagem volta): Marley `olhar_limpar` de novo
  na transição da explosão (idempotente, como a AM prescreveu
  120+126); `expr_sofrimento` deliberado. Daí até o 135 nenhum
  `olhar_<ator>` é reemitido (varredura do 129 é gesto corporal,
  não reativa `olhar_para`) e o gameplay recebe o Marley sem olhar
  preso, com `expr_tristeza` do 135 de propósito.

Não limpos de propósito: olhares do jantar/sala/corredor com
interlocutor presente (persistem entre reemissões, regra 2),
`olhar_tv` durante o WhatsApp (TV presente, distraído entre TV e
celular) e as expressões da explosão/escombros (123–135).

Prova: dump headless Godot dos 136 passos
(`índice|duração|exibição|intervalo|legenda`) antes/depois desta
frente **idêntico**, SHA-256
`9dfcbbbf16b4a4e5ecd909d5562218b9bd32aeed6e42d0c34ae62d958419d075`
nos dois; total **397,4269 s**, igual ao da AM (o SHA
`4db356…` da AM usa formatação de dump não reproduzida aqui — o
total e os 136 passos conferem, e o antes/depois desta frente é
byte a byte igual). Gesto corporal repetido em passos seguidos:
0 (regressão conferida). Token provado no personagem headless:
`olhar_ativo=true/expr=alegria` → `gesto_pedido=olhar_limpar` +
`expr_limpar` → `olhar_ativo=false/expr=neutro`.
`qa_playthrough --cenario=playthrough --escolha=ajudar
--prologo=inteiro` (HOME isolado): "novo jogo: PRÓLOGO",
"prólogo inteiro terminou", "135 passos percorridos",
`duracao_total=397.4269`, "pós-prólogo: ESCOMBROS/controle ativo"
ok, **0 `SCRIPT ERROR`**; as 15 falhas são pós-prólogo
(pertences/garrafa em diante, mesmo padrão relatado pela AM, com
outras frentes editando gameplay/personagem/mundo) — fora desta
posse, não atribuídas a ela.

## Limites / dependências fora da posse (não editados)

1. ~~**Olhar vencido sem token de limpeza**~~ **RESOLVIDO**
   (Frentes AP+AS, ver seção acima): `olhar_limpar`/`expr_limpar`
   existem no canal do diretor e estão emitidos nos passos
   69/100/120/126; o Marley não carrega mais o `olhar_amaric` pelo
   quarto/explosão/escombros. Resíduo fora da posse: após o
   `limpar_olhar`, o `olhar_desvio` automático do gameplay
   (`_atualizar_falante`, alvo padrão Amaric p/ o Marley) volta a
   valer, limitado a ±0,55 rad — comportamento do gameplay, não
   do roteiro.
2. **WhatsApp**: o gameplay renova `anim:digitar` a cada 2,6 s
   durante qualquer passo de WhatsApp (`gameplay.gd:1859-1861`),
   inclusive nos passos de "ler" — a alternância ler/digitar do
   prólogo fica parcialmente sobreposta por essa renovação.
3. **`deitar_sofa` (segura) é substituído** pelo primeiro
   `digitar`/`mexer_celular` (`tocar_animacao` troca `_anim_nome`):
   no WhatsApp o Marley sai da pose deitado. Depende de
   personagem/gameplay (animação de digitar deitado ou blend).
4. **Fallbacks de animação** (`gameplay.gd:142 ANIM_FALLBACK`):
   `servir_mesa→servir`, `pegar_prato/lavar_louca/pegar_controle/
   abrir_porta→enfase`, `beijar_cabeca/abracar→beijo` — gestos de
   raiz genéricos, não as ações nomeadas. Encenação coerente com o
   que existe; animação fina é da frente de personagem.
5. **Áudio da explosão** já corta como o roteiro pede (linhas no
   item Cena 5); qualquer ajuste fino é da frente de áudio/gameplay.
6. Verificação visual no aparelho continua sendo do usuário: esta
   auditoria é mecânica (dump + código + headless), sem captura.
