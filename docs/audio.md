# Áudio, ambiente e efeitos — Frente T (Operação Marley)

Posse: `scripts/audio_sintetico.gd`, `scripts/otimizacao.gd`, este doc.
Tudo sintetizado em código (mono 22050 Hz, determinístico, cache em
memória + `user://cache_audio` com validação MD5; teto de disco 20 MB).
Nenhum som existente mudou de síntese nesta frente — `VERSAO_CACHE_DISCO`
segue 1 e o cache já gravado no aparelho continua válido. Só entraram
sons novos (chaves novas).

## Mapa era × área (`stream_ambiente` / `AmbienteCidade`)

| área | antes (cidade viva) | depois (silêncio com valor) |
|---|---|---|
| `casa` | rua abafada pela parede, TV de janela, pássaro, cachorro atrás do muro | vento com vales, assobio de fresta, estrutura rangendo, goteira, fogo raro |
| `rua` | vizinhos ininteligíveis, TV, **rádio de vizinho**, pássaros, cachorro, trânsito longe, crianças | vento com vales de quase-silêncio, fogo longe, chapa, rangido, 1 pássaro solitário, **corvo** |
| `quadra` | crianças brincando, pássaros, cachorro solto, conversa de banco | balanço rangendo sozinho, chapa, corvo raro |
| `mercado` | (= rua) | fogo estalando entre prateleiras, chapa do telhado, goteira em lata |
| `canal` | (= quadra) | água continua correndo, vento, pássaro ocasional |
| `farol`/`praca` | **mar** atrás da cidade viva, vizinhos, rádio, pássaros | **mar presente** (onda incha/quebra/recolhe ~7,3 s), vento com vales, **corvo**, fogo longe, chapa da torre rangendo |

RMS normalizado por era: antes ≈ 0,048; depois 0,026–0,036 (medido:
rua 0,048→0,030; farol 0,048→0,025). O depois é mais quieto de
propósito — o silêncio entre eventos é o desenho, não falta de som.

Eventos agendados (`eventos_ambiente`, intervalos longos na era
depois): antes = `passaro_perto`, `cachorro_longe`,
`carro_passando_longe`, `bicicleta_longe`, `criancas_longe`,
`radio_vizinho` (novo); depois = `rangido_estrutura`, `chapa_solta`,
`escombro_caindo`, `passaro_ocasional`, `corvo_longe` (novo, 2
variações). Conversa/TV/rádio/crianças são sempre abafados e
ininteligíveis — presença de gente, sem fingir dublagem.

### Sem vazamento de era

- Trocar era/área cancela a agenda e apaga os eventos tocando (fade
  0,7 s); se a base nova ainda não sintetizou numa troca de era, a
  antiga apaga pra silêncio em vez de continuar.
- **Novo:** `tocar_evento` manual consulta `evento_permitido(antes,
  nome)` — cachorro/rádio/crianças recusados na era depois, corvo/
  rangido/chapa/escombro recusados na era antes (retorna `false`,
  conta em `estado().eventos_recusados`).

## Vozes e orçamento (iPhone 13)

| sistema | vozes físicas | teto audível Baixa/Média/Alta |
|---|---|---|
| `AmbienteCidade` bases (crossfade) | 3 | 2 audíveis (crossfade) |
| `AmbienteCidade` eventos | 3 | **1 / 2 / 3** (`definir_qualidade`) |
| `SonsEspaciais` (posicional) | 8 | **4 / 6 / 8** (`definir_qualidade`) |
| player (passos/escalada, fora desta posse) | 6 | — |

`SonsEspaciais.tocar(stream, pos, db, alcance, prioridade)`:
prioridade 0 fundo / 1 normal / 2 crítico (tiro, alerta, dano). Sem
voz livre dentro do teto, rouba a de menor prioridade (desempate:
mais antiga) se a nova for ≥; senão recusa — passo de NPC nunca corta
um tiro. Rebaixar qualidade corta o excedente de menor prioridade.

Ducking sob diálogo: ambiente −7 dB (ataque rápido, volta lenta;
evento agendado nem dispara durante a fala, espera 3–6 s) e
`SonsEspaciais.definir_ducking(true)` = −4 dB nas vozes posicionais.

Emissor localizado: `Audio.criar_emissor_espacial(stream, db, alcance)`
devolve `AudioStreamPlayer3D` com atenuação inversa pra fonte com
lugar no mundo (fogo no mercado, mar na direção da praia, TV numa
janela). Usar 2–4 por área e liberar ao trocar de era/área — a voz
continua alocada mesmo longe.

Pré-aquecimento: `preaquecer_ambiente_cidade(antes, area)` enfileira,
o controlador drena 1 som por intervalo (0,45/0,30/0,22 s por
qualidade). Síntese fria de um loop é cara (nesta VM compartilhada,
segundos; no aparelho, dezenas de ms) — nunca sintetizar no caminho
quente; da segunda abertura o cache em disco resolve.

## Passos por material (`passo_superficie`, 11 superfícies)

`asfalto`, `concreto`, `entulho`, `terra`, `madeira`, `metal`,
`piso`, `vegetacao` + novos **`vidro`** (caco trincando — mercado/
loja depois), **`areia`** (afunda e arrasta), **`agua`** (splash +
gotas — poça/canal raso). 3 variações por superfície, pico ≤ 0,92,
anti-estalo. Escalada (`escalada_som`) agrupa areia/água em "solto".

## Efeitos de partículas (`otimizacao.criar_efeito`)

| tipo | amount (Alta) | vida | faixa | desenho |
|---|---|---|---|---|
| `poeira` | 48 | 2,8 s | 55 m | suspensa, deriva lenta, alfa baixo |
| `fumaca` | 40 | 4,5 s | 70 m | coluna que sobe e espalha |
| `fogo` | 64 | 0,85 s | 60 m | chama aditiva laranja→vermelho |
| `folhas` | 36 | 6 s | 48 m | vento lateral, caixa 22×22 m, gira |
| `cinzas` | 40 | 5,5 s | 42 m | caindo devagar sobre a cidade depois |

Todos: sem sombra, `local_coords=false`, textura radial gerada em
código (sem asset), AABB de visibilidade = emissão + deriva,
registrados no setor por distância e no teto global
`TETO_PARTICULAS` (220/450/800) com ratio 0,35/0,7/1,0 — se a soma
passar do teto, todos cedem proporcionalmente, ninguém some.
`criar_efeito(tipo, pai, true)` = rajada one-shot pra pool
(`otim.criar_pool("poeira_passo", func(): return otim.criar_efeito("poeira", cena, true), 12)`).
Pai deve estar dentro da cena auditada pra `reavaliar()` reencontrar
o sistema. Nota: o grupo `"particulas"` também recebe ratio do
Config; quem manda no fim é o `otimizacao` (roda no sinal, depois).

Feixe do farol: `otim.criar_feixe_farol(comprimento, raio_boca, pai)`
— cone com shader fresnel + fade ao longo, aditivo, sem sombra nem
depth write, eixo +Y com boca em −Y (girar o pai varre a praça).
Qualidade: segmentos 12/18/24, alfa 0,10/0,14/0,18 (na Baixa o feixe
continua — é a identidade do menu — só mais barato). Poeira dentro do
cone: `criar_efeito("poeira", feixe)` se quiser partículas varrendo.

## Métricas

`Audio.metricas()` (sons/PCM em memória, fila, cache em disco),
`amb.estado()` (era/área, duck, vozes, teto, tocados/recusados),
`sons.estado()` (ativos/teto/duck/roubados/recusados),
`otim.metricas()` (partículas emitindo estimadas vs teto, luzes,
setores, LOD, feixes).

Medido headless (Godot 4.3, VM compartilhada com as outras frentes):
um de cada efeito emitindo = **80 / 160 / 228** partículas em
Baixa/Média/Alta contra tetos 220/450/800; ambiente 3+3 vozes com
teto de eventos 1 na Baixa; espacial 4 ativos no teto da Baixa com
1 roubo e 1 recusa corretos; duck ambiente 0,45 e espacial −4 dB.

## Integração na cena (Frente V — feito, sem tocar em gameplay.gd)

Quem liga é o `otimizacao.gd`: ele já ouve `Config.qualidade_mudou`,
já segue o Marley e nasce depois do áudio no `_ready` do gameplay.
Os nós são achados por nome na raiz auditada (`AmbienteCidade`,
`SonsEspaciais`); sem eles, tudo é no-op.

1. **Zona do farol**: o gameplay continua mapeando `x>50, z>12` pra
   `"canal"` e só chama `definir_era_area` em mudança de chave. No
   tick de setor (4×/s), `otim.atualizar_audio_agora()` troca
   canal→`"farol"` dentro da zona (era depois) e farol→canal ao sair
   dela continuando no canal; sair pra casa/rua/mercado muda a chave
   no gameplay e ele manda. Era antes nunca é tocada. Verificado na
   cena real: base `amb_depois_farol` tocando na praça e volta pra
   canal fora da zona.
2. **Qualidade**: `definir_nivel()` propaga `definir_qualidade(nivel)`
   pros dois controladores (eventos 1/2/3, espacial 4/6/8) — cobre o
   nível inicial e toda troca do Config, inclusive a Automática.
3. **Ducking**: o mesmo tick espelha o `dialogo` do estado do
   ambiente em `SonsEspaciais.definir_ducking` (−4 dB sob fala).
   `otim.estado_audio()` expõe nível/tetos/ducking/zona pra QA.
4. **Superfícies vidro/areia/agua**: player classifica por rótulo
   (vidro, agua/poca, areia/praia — antes dos genéricos; "caco"
   sozinho continua entulho) e o mundo grava meta `superficie` onde
   o visual já dizia: leitos dos 3 canais + fundo da vala = `agua`,
   lajes finas de 4 cm sobre os focos de caco (frente do mercado e
   da casa, só era depois, colisão desligada na era antes) =
   `vidro`, laje de areia de obra na calçada norte da Josino =
   `areia`.
5. **Efeitos na cena** via `criar_efeito`, criados pelo mundo quando
   a otimização irmã aparece (poll de 0,5 s, dedup), raiz
   `EfeitosCenaDepois` só-depois: fogo (amount 44) + fumaça (30) nas
   prateleiras do mercado, fumaça (22) na porta de enrolar e cinzas
   (3×22) sobre a Josino. Amounts abaixo do padrão do tipo e poeira
   do bairro 220→170 pra caber no teto: medido 217/443/782
   partículas emitindo estimadas contra tetos 220/450/800
   (fator global 0,79/0,81/1,0; antes da frente era 0,92/0,94/1,0
   sem os 6 sistemas novos). Setor reativando não ressuscita
   `emitting` sob raiz de era escondida. Sem omni nova: a luz do
   fogo continua a do carro queimado, no orçamento de luzes.
6. **Poeira de pouso**: player pega rajada one-shot do pool
   `poeira_pouso` da otimização (6 nós, devolvida ao fim da vida) em
   pouso ≥3,2 m/s sobre entulho/concreto/asfalto/terra/areia, só era
   depois; água/piso/madeira/metal/vidro não empoeiram.

Pendente de verdade: folhas na quadra na era antes (não entrou —
orçamento de partículas já encosta no teto na Baixa/Média) e
emissores localizados (`criar_emissor_espacial`) de fogo/mar, que
pedem decisão de cena do coordenador.

## Testes

Headless (script fora do repo, Godot 4.3 `--headless -s`): **60/60
PASS, 0 FAIL** — bases farol/rua/mercado nas duas eras (loop, RMS,
pico), praça→farol, silêncio depois < antes, corvo/rádio, guarda de
era nas tabelas e no disparo manual, 11 superfícies de passo, teto
de eventos na Baixa, ducking ambiente/espacial, teto/roubo/recusa
espacial, emissor localizado, 5 efeitos + rajada, feixe
(segmentos por nível), orçamento de partículas nos 3 níveis e pool
reutilizando nó. Erros restantes no log são do harness (autoload
`Config` ausente em modo `-s`; leak de objetos do próprio teste ao
sair) — nenhum nos arquivos desta frente. Não publicado.

Frente V (integração): harness fora do repo **50/50 PASS** (qualidade
→ tetos nos dois controladores, ducking espelhado −4 dB e volta,
zona farol entra/sai/sem roubar área/era antes intacta, 14 casos de
superfície, metas agua×4/vidro×2/areia×2 no mundo montado, 6 efeitos
com dedup e era liga/desliga, setor não ressuscita efeito na era
antes, partículas dentro do teto nos 3 níveis, poeira de pouso só
onde deve) + probe na cena real do gameplay **5/5** (efeitos criados
pelo poll, qualidade inicial aplicada, área farol com base tocando
na praça, volta pra canal) + gameplay 900 frames e QA
`--cenario=audio`, tudo com **zero SCRIPT ERROR** (só o
`Parameter "m" is null` do renderer dummy, igual ao baseline).
Save `progresso.json` preservado/restaurado nas rodadas de cena.


## Vozes sintéticas por personagem + emissores localizados — Frente AB

Posse desta frente: `scripts/audio_sintetico.gd` e este doc. Nada
publicado; integração fora da posse está em linhas exatas no fim
desta seção. Nenhum som existente mudou de síntese (violino do menu
intacto, verificado: 37,6 s em loop) — `VERSAO_CACHE_DISCO` segue
**1**, o cache já gravado no aparelho continua válido e só entraram
chaves novas (`fogo_local`, `mar_local`, `tv_janela_local`).

### O que a voz é (e o que não é)

Vocalização **provisória e ininteligível de propósito**: sílabas,
formantes da vogal (a/e/i/o/u), ataque consonantal
(fricativa/plosiva/nasal), pausas de pontuação e entonação
(declinação, acento, final de pergunta/afirmação, grito em CAIXA
ALTA) derivados do texto e da duração da legenda, com timbre
paramétrico distinto por personagem. **Não é dublagem** e não imita
ator real. A API é a que a dublagem pt-BR real vai usar depois —
troca-se a fonte do stream por fala gravada, quem chama não muda.
Rubrica, WhatsApp e TV/jornalista não vocalizam
(`personagem_da_legenda` retorna `""`); `[rádio] AMARIC:` vocaliza
como Amaric. A voz termina ~8% antes da legenda sair (nunca vaza
pro intervalo entre falas) e fala curta em legenda longa não estica
em câmera lenta (teto de +35% sobre o natural).

| personagem | f0 perfil | f0 medido* | desenho |
|---|---|---|---|
| contaminado | 76 Hz | 80 Hz | rouco: jitter + sub-harmônico + sopro, lento |
| amaric | 92 Hz | 94 Hz | grave robusto, formante baixo, encorpado |
| josias | 116 Hz | 119 Hz | idoso fino: pouco harmônico, sopro, tremor, lento |
| marley | 130 Hz | 134 Hz | jovem neutro |
| kaick | 150 Hz | 155 Hz | jovem claro, ritmo rápido (`kaique`/`desconhecido` = alias) |
| marta | 172 Hz | 178 Hz | feminina mais velha, sopro leve (`vizinha` = alias) |
| marquise | 198 Hz | 206 Hz | feminina quente, entonação mais larga |

\* Autocorrelação no trecho central, mesma fala de 2,8 s pra todos.
RMS normalizado igual pra todos: **0,150** (pico 0,56–0,72, sem
clip), pontas em zero. Emoção opcional modula sutil — medido no
Marley: medo f0 134→154 Hz, tristeza 134→119 Hz e RMS menor,
raiva RMS 0,168 contra 0,135 da tristeza. Emoções aceitas:
`neutro` (padrão), `medo`, `tristeza`, `raiva`; outra = neutro.

API:

```gdscript
var voz = Audio.criar_voz_dialogo(); add_child(voz)   # nó "VozDialogo"
voz.tocar_voz("marley", "Já vou!", 1.4)               # personagem, texto, duração da legenda
voz.tocar_voz("", "AMARIC: Olha quem apareceu.", 2.2) # falante lido da legenda
voz.tocar_voz("kaick", texto, duracao, "medo")        # emoção opcional
voz.parar_voz()                                       # fade limpo (mín. 30 ms, sem clique)
voz.definir_qualidade(nivel)                          # ver abaixo
voz.estado()                                          # tocando/personagem/ganho/contadores
# sinal fala_terminou(personagem) ao acabar sozinha
Audio.voz_fala("marta", texto, duracao)               # stream puro (ex.: tocar espacial via SonsEspaciais prioridade 2)
Audio.preaquecer_voz("marley", proxima_fala, dur)     # sintetiza no intervalo, toca sem custo
Audio.metricas_voz()                                  # perfis/cache em memória
```

Comportamento: 2 tocadores com crossfade de 70 ms ao interromper
(nunca duas vozes atropeladas, nunca clique), fade de entrada de
30 ms. Cache de voz é **só em memória** (24 falas, FIFO; ~1,3 MB
medido com 12) — fala é texto único e não deve inchar o cache em
disco. Síntese fria de uma fala de 2,74 s: **~180–200 ms nesta VM
compartilhada** com as outras frentes (wavetable por sílaba +
blocos de 16 amostras; no aparelho deve ser bem menos, mas não foi
medido lá) — por isso `preaquecer_voz` durante o intervalo entre
legendas ou no carregamento da cena é o caminho recomendado pra
falas longas; repetir a mesma fala é grátis (cache).

Ducking: quem gerencia hoje é o gameplay pela legenda (ambiente
−7 dB, espacial −4 dB via otimização) e a voz só toca por cima —
não ligue nada. Se um dia o gameplay parar de gerenciar,
`voz.ligar_ducking(ambiente, sons, true)` faz a voz gerenciar
(medido: ambiente 1,0→0,447 e espacial 0→−4,0 dB sob a fala,
voltando ao parar). Não ligar os dois ao mesmo tempo.

Qualidade: a fala é prioridade máxima e **nunca é cortada**.
`voz.definir_qualidade(0)` (Baixa) sintetiza as próximas falas com
menos harmônicos (6/9/12 por nível; RMS percebido igual, medido
0,150 na Baixa) e reduz o teto de emissores localizados (abaixo).
Quem reduz ambiente/eventos/espacial continua sendo a otimização
(1/2/3 e 4/6/8), como já estava.

### Emissores localizados gerenciados (`criar_emissor_localizado`)

Fonte com lugar no mundo e ciclo de vida: atenuação inversa do
`AudioStreamPlayer3D` + **fade suave na borda do alcance** (cheio
até 70%, zero no limite — sem corte seco do `max_distance`) +
**orçamento de vozes** com reavaliação a cada 0,2 s (nunca por
frame, sem alocação no caminho quente). Quem perde o orçamento ou
sai do alcance apaga com fade e **para de verdade** (libera a voz;
retoma de onde parou ao voltar). `criar_emissor_espacial` antigo
continua existindo pra uso manual simples; o gerenciado é o
preferido pra fonte fixa de cenário.

| tipo | stream (loop) | dB base | alcance | unidade | prioridade |
|---|---|---|---|---|---|
| `fogo` | `fogo_local()` 8 s, RMS 0,029 | −10 (BE) | 24 m | 2,5 m | 1 |
| `mar` | `mar_local()` 11 s, RMS 0,055 | −9 (BE) | 70 m | 9 m | 0 |
| `tv_janela` | `tv_janela_local()` 10 s, RMS 0,040 | −14 (BE) | 20 m | 2 m | 0 |

Teto de emissores audíveis por qualidade: **2/3/4**
(Baixa/Média/Alta, `Audio.definir_qualidade_emissores(nivel)` —
também propagado por `voz.definir_qualidade`). Desempate:
prioridade maior primeiro, depois mais perto do ouvinte (câmera
ativa; `Audio.definir_ouvinte_emissores(pos)` força um ouvinte,
pra cutscene/teste). Era é decisão de quem cria:
`emissor.definir_ativo(false)` apaga com fade ao trocar de era
(TV só na era antes, fogo só depois, mar nas duas).
`emissor.estado_emissor()` e `Audio.estado_emissores()` expõem
tipo/distância/fator/permitido/teto pra QA.

### Integração (linhas exatas, fora da posse — não aplicadas)

**1. Criar a voz e ligar a qualidade** (`scripts/gameplay.gd`):
declarar junto de `_ambiente_cidade`, criar no `_montar_audio`
depois do `add_child(_sons_espaciais)` e propagar no
`_ao_mudar_qualidade`:

```gdscript
var _voz_dialogo: Node
# em _montar_audio(), depois de add_child(_sons_espaciais):
_voz_dialogo = Audio.criar_voz_dialogo()
add_child(_voz_dialogo)
_voz_dialogo.definir_qualidade(Config.nivel_atual())
# em _ao_mudar_qualidade(nivel):
if _voz_dialogo != null:
	_voz_dialogo.definir_qualidade(nivel)
```

**2. Vocalizar prólogo e falas do Capítulo 1** (`scripts/gameplay.gd`):
em `_proximo_passo()`, depois de `_duracao_atual = Prologo.duracao_exibicao(passo)`;
em `_processar_falas()`, dentro do `if not _fala_ativa:` depois do
`_hud.mostrar_legenda(...)`; e parar ao pular/terminar (junto dos
`_hud.mostrar_legenda("")` de fim de cena e em `_terminar_prologo()`).
O ducking atual pela legenda já cobre a voz — nada a ligar.

```gdscript
_voz_dialogo.tocar_voz("", String(passo[1]), _duracao_atual)
_voz_dialogo.tocar_voz("", String(atual[0]),
	maxf(float(atual[1]), Prologo.duracao_legenda(String(atual[0]))))
_voz_dialogo.parar_voz()  # pular cena / fim de diálogo
# opcional, no intervalo entre falas, pré-aquecer a próxima:
Audio.preaquecer_voz("", proxima_legenda, duracao_da_proxima)
```

**3. Emissores na cena** (mundo/gameplay — posições dos props
existentes; ajustar a do mar à praia e a da TV à janela real):

```gdscript
# Fogo do carro queimado/mercado (era depois; mesmo ponto do _fogo do mundo):
var emissor_fogo = Audio.criar_emissor_localizado("fogo", Vector3(30, 0.7, 8.8))
add_child(emissor_fogo)  # sob a raiz da era depois; definir_ativo(false) na era antes
# Mar na direção da praia a partir da praça do farol (duas eras):
var emissor_mar = Audio.criar_emissor_localizado("mar", Vector3(78, 1.0, 42))
add_child(emissor_mar)
# TV numa janela de vizinha (só era antes):
var emissor_tv = Audio.criar_emissor_localizado("tv_janela", janela.global_position)
add_child(emissor_tv)  # definir_ativo(false) ao entrar na era depois
```

### Testes (Frente AB)

Headless fora do repo (Godot 4.3 `--headless -s`): **91/91 PASS,
0 SCRIPT ERROR** — 7 perfis com RMS/pico/duração/pontas/pitch
medidos e ordenados, emoções (medo/tristeza/raiva), legenda curta
sem vazar pro intervalo, fala curta sem câmera lenta, leitura de
legenda (rádio/Kaique/vizinha/WhatsApp/TV/rubrica), cache em
memória reaproveitando stream, Baixa com mesmo RMS, tocar/
interromper/parar com fade (ganho 1,0→0,386 no meio da parada,
sem corte seco), ducking gerenciado ambiente/espacial e volta,
3 streams de emissor em loop, orçamento 4/5 na Alta e 2 na Baixa
com prioridade do fogo, excedente liberando a voz, fade de borda
(fator 0,053 a 23 m de 24 m), longe para e perto retoma,
`definir_ativo(false)`, e regressão leve (violino 37,6 s em loop,
passos vidro/areia/água, base do farol). Limites honestos: timbre
e inteligibilidade só o ouvido no aparelho julga; custo de síntese
no iPhone 13 não medido (VM compartilhada não é referência);
emissores ainda não estão na cena (linhas acima aguardam o
coordenador).


## Mix/master medido — Frente BE

Posse: `scripts/audio_sintetico.gd` e este doc. Nada publicado.
Método: harness headless temporário decodificando o PCM de cada
stream (RMS, pico, crista, janela curta de 100 ms, percentis de
vale, pontas/emenda) e aplicando o ganho real de quem toca
(gameplay/player/menu, lidos sem tocar). Valores abaixo são
**efetivos na saída** (stream × ganho de reprodução), em dBFS;
espacial sem atenuação de distância (que só abaixa mais).
Só ganho/envelope mudou — nenhuma síntese, nenhuma melodia:
o trim novo (`_com_trim`) roda **depois** do `_cacheado`, sobre
cópia cacheada do stream, com teto de pico 0,92 e fade/emenda
opcionais. Cache em disco segue **v1** e válido no aparelho;
violino do menu intacto (37,6 s, RMS 0,1838, pico 0,534 — quem
estava fora do lugar era o acompanhamento, não ele).

| categoria (ganho de reprodução) | antes RMS/pico | depois RMS/pico | decisão |
|---|---|---|---|
| violino menu (−7 dB) | −21,7 / −12,5 | idem | aprovado, intacto |
| vento menu (−13 dB) | −58,4 / −44,4 | −44,2 / −30,8 | trim +14: era inaudível (37 dB sob o violino) |
| grilos menu (−27 dB) | −64,4 / −50,5 | −48,6 / −33,2 | trim +16 + emenda fechada |
| voz diálogo (−6 dB, RMS stream 0,150) | −22,5 / −10,3 | idem | âncora da mix; grito −20,3/−7,5, sem gritar |
| base antes rua | −42,4 / −27,1 | −38,4 / −23,1 | tabela +4 dB: cidade viva presente, 16 dB sob a voz (23 sob ducking −7) |
| base depois rua | −45,5 / −26,7 | −41,4 / −22,9 | +4 dB; vales (p10) ≈ −51: silêncio com vales preservado |
| base depois farol | −46,9 / −21,9 | −44,0 / −18,9 | +3 dB (corvo do loop já pica); mar no p50 ≈ −49, grasno presente |
| evento corvo (farol) | −47,7 / −26,9 | −44,7 / −24,0 | tabela +3 dB |
| evento carro / pássaro ocasional | −37,1/−25,0 · −51,4/−31,4 | −36,1/−24,0 · −48,4/−28,4 | +1 / +3 dB seletivo por evento |
| passos piso × areia (@−14 andar) | −46,7/−28,2 · −40,6/−29,1 | −42,6/−23,9 · −42,7/−31,1 | trim por superfície (`TRIM_PASSO_DB`): RMS das 11 igualado em 0,034–0,039 (era 0,021–0,046); pico correndo (@−10,5) ≤ 0,10 |
| respiração escalada (@−13) | −53,2 / −35,9 | −48,2 / −31,1 | trim +5 (mãos/roupa +1,5; pouso intacto) |
| tiro pistola/espingarda (−4 espacial) | −31,3 / −4,7 (janela 100 ms −17) | idem | teto 0,92 do stream; tiro+impacto+base somam ≤ 0,83 sem atenuação — sem clipping |
| impacto corpo (−9) / dano Marley (−12) | −29,5/−16,0 · −47,5/−26,6 | idem · −42,5/−21,5 | dano trim +5 (feedback sumia) |
| explosão (−1, corta o resto) | −18,1 / −2,0 | idem | impacto sem estourar; ver pendência do duck abaixo |
| rádio Amaric (−7; duck extra −6,9 sob fala) | −31,0/−18,4 (duckado −37,9) | −28,0/−15,4 (duckado −34,9) | trim +3 + fade nas pontas (última amostra era 0,031: clique); picotado legível ~12 dB sob a voz sintética |
| chiado do rádio (−16, sem duck) | −50,5 / −40,9 | −44,3 / −34,9 | trim +6 + emenda fechada: cama do rádio presente |
| TV notícias prólogo (−12, sem duck) | −35,0 / −22,2 | −38,0 / −25,2 | trim −3 + emenda: não compete com a voz |
| jantar/sala/tensão/apagão/risada | −47…−55 RMS | +2…+4 dB de trim | camadas do prólogo no lugar sob o diálogo |
| emissores fogo/mar/TV (sem atenuação) | −43,7 · −36,2 · −45,0 RMS | −40,8 · −34,2 · −42,0 | `db_base` −10/−9/−14; com atenuação típica (fogo 3 m, mar 15–25 m, TV 5 m) ≈ −48/−44/−53 |

Transições: crossfade de base em curva seno (potência constante),
duck ambiente −7 dB (ataque ~0,11 s, volta ~0,35 s), espacial
−4 dB (0,22 s / 0,57 s), eventos apagados em 0,7 s na troca de
era/área com guarda de era — tudo medido no harness, sem degrau
de ganho (maior passo 0,0042/frame a 60 fps) e sem vazamento.
Paradas limpas: voz com fade (ganho intermediário 0,583 no meio
da parada), ambiente/emissor apagam e param de verdade.

**Pendência fora da posse (coordenador):** a explosão toca pelo
`_tocar_extra` do gameplay, que aplica o duck de diálogo
(0,45 = −6,9 dB) — e o passo do prólogo está em legenda durante
o estrondo, então na prática ela soa a RMS ≈ −25 / pico ≈ 0,36,
não −18,1/0,79. Compensar no stream estouraria se o duck sair.
Correção sugerida no gameplay: isentar a explosão do duck
(ex.: tocar num player próprio ou zerar o duck ao agendar
`"explosao"`), mantendo −1 dB. O chiado do rádio também não
recebe duck (player próprio) — com o trim novo isso ficou
desejável (cama constante sob o picotado), só registrar.

### Testes (Frente BE)

Headless fora do repo (Godot 4.3 `--headless -s`, harness
temporário): medição completa antes/depois de todas as
categorias (0 SCRIPT ERROR) + **30/30 PASS, 0 SCRIPT ERROR** —
violino intacto, cache v1, trim reusando instância, RMS dos
passos igualado e pico sob teto, pontas do rádio em zero,
emenda chiado/grilos/TV dentro do passo natural da forma de
onda, voz acima do ambiente, antes vivo/depois quieto, soma de
picos tiro+impacto+base e grito+base duckada sem clipping,
explosão sem estourar, base tocando, duck ambiente −7 dB e
volta, transição de era completa sem degrau e sem vazamento
(cachorro recusado/corvo aceito na era depois), parada limpa
do ambiente, duck espacial −4 dB e volta, parada espacial,
voz toca/para com fade, emissor de mar sobe e desliga limpo.
Limite honesto: timbre e o ponto exato de "presente sem
dominar" só o ouvido no iPhone 13 decide; os números garantem
hierarquia e teto, não gosto.
