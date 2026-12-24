# Vozes — estado, limite honesto e caminho pra gravação real

## O que existe hoje

Vocalização **sintética formante local** (`scripts/audio_sintetico.gd`,
seção "vozes por personagem"): cada personagem tem perfil paramétrico
próprio (f0, formantes, sopro, rouquidão, vibrato, jitter, shimmer,
respiração, ritmo, pausas, ataque de consoante, dinâmica) e cada fala
é sintetizada a partir do texto da legenda — sílabas, vogais,
consoantes, entonação de pergunta/exclamação/reticências, pausas e
respiração nas pausas. Emoção vem da encenação (`expr_*`) ou é
inferida do texto quando a encenação não declara.

Personagens: Marley, Amaric, Marquise, Josias, Kaick, Dona Marta
(vizinha), Jornalista e Jornalista 2 (TV, broadcast), contaminado.
WhatsApp e rubrica não vocalizam. `[rádio] AMARIC: ...` vocaliza
abafado (canal rádio). A voz termina antes de a legenda sair — o
intervalo entre falas continua sendo respiro, sem overlap.

## Limite honesto

**Isto não é dublagem humana e não é fala inteligível.** É presença
vocal prosódica: dá pra reconhecer *quem* fala, *como* está (medo,
carinho, raiva, cansaço, alegria, tristeza, urgência) e o ritmo da
frase, mas não as palavras. Nenhuma síntese formante local vira voz
humana de verdade — prometer isso seria mentira. O que ela faz é a
cena não ficar muda e cada personagem ter identidade sonora até
existir gravação.

## Caminho pra voz real (o próximo passo de verdade)

A estrutura já aceita gravação por fala, sem mudar quem chama:

- **Pasta/convenção:** `audio/vozes/<personagem>/<hash>.ogg`, onde
  `<hash>` são os 12 primeiros hex do MD5 do texto falável (sem
  prefixo `NOME:` e sem rubricas). `Audio.caminho_gravacao_voz(
  "marley", "MARLEY: Já vou!")` devolve o caminho exato de cada fala.
- Se o arquivo existe (`.ogg` ou `.wav` importados pelo Godot), ele
  **vence a síntese** em `tocar_voz`; se não existe, cai pra síntese
  sem erro e sem custo repetido. Trocar uma palavra da fala muda o
  hash: nunca toca gravação de outra fala — volta pra síntese até
  regravar.
- **Usuário dublar o Marley no celular:** gravar cada fala em lugar
  quieto (armário com roupa abafa eco), celular a ~20 cm, falar a
  frase inteira no tom da cena, exportar/converter pra `.ogg` mono,
  renomear pelo hash que `caminho_gravacao_voz` indicar e colocar em
  `audio/vozes/marley/`. Não precisa gravar tudo de uma vez: fala
  gravada entra, o resto continua sintético. O mesmo vale pros
  outros personagens com vozes originais/licenciadas — sem imitar
  ator real.
- Boca: o envelope hoje vem da síntese; com gravação, a integração
  pode gerar o envelope do PCM gravado do mesmo jeito (pico por bin
  de 20 ms em `_envelope_da_voz`).

## API (resumo pra integração)

```gdscript
Audio.voz_fala(personagem, texto, duracao_legenda, emocao, qualidade,
               canal, distancia_m)  # canal "" decide: [rádio]/TV
Audio.emocao_inferida(legenda)      # medo/carinho/raiva/cansaco/...
Audio.canal_da_legenda(legenda)     # "", "radio", "tv"
Audio.preaquecer_voz(...) / Audio.preaquecer_voz_lote([[p, t, d, e], ...])
Audio.definir_voz_ligada(false)     # opção dublagem off (legenda segue)
Audio.caminho_gravacao_voz(p, texto)
voz.tocar_voz(p, texto, dur, emocao, canal, distancia_m)
```

Casa maior à noite + inspeção:

```gdscript
Audio.tocar_violao("acorde"|"arpejo", "Am"|"Em"|"F"|"C"|"G"|"Dm"|"E"|"D"|"A", variacao)
Audio.papagaio_reagir("aproximar"|"falar"|"susto"|"comida"|"assobio", variacao)
Audio.passos_comodo("sala"|"cozinha"|"quarto"|"banheiro"|"corredor"|"garagem"|"quintal"|"varanda", variacao)
Audio.porta_garagem(abrir)
Audio.criar_emissor_localizado("quintal_noite"|"tv_fundo", posicao)
Audio.inspecao_som("pegar"|"girar"|"devolver", "papel"|"foto"|"madeira"|"vidro"|"quadro"|"ceramica"|"metal"|"tecido"|"plastico", variacao)
var duck = Audio.criar_duck_inspecao(ambiente, sons)  # add_child
duck.entrar()  # abrir inspeção: ambiente abaixa
duck.sair()    # fechar: volta após hold de 0,4 s
Audio.preaquecer_casa_noite()  # no carregamento da casa
```

Inspeção sugerida: foto = `inspecao_som("pegar","papel")` +
`("girar","papel")` + `("devolver","papel")`; quadro = material
`"quadro"`/`"vidro"`; violão = `("pegar","madeira")` e ao tocar
`tocar_violao(...)`; papagaio = `papagaio_reagir("aproximar")` ao
abrir, `"falar"`/`"assobio"` durante, `"susto"` se fechar rápido.
Tudo dentro do `duck.entrar()/sair()`.

QA: `docs/ferramentas/qa_200_voz.tscn` (headless) mede f0 por
personagem, emoções, durações, RMS/pico sem clipping, TV vocaliza,
WhatsApp não, voz dentro da legenda, canais, cache, toggle e os
sons da casa/inspeção.
