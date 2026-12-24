# IA + Sistemas de Gameplay — Cinzas de Aracaju

Frente B da reengenharia. Contaminados são **humanos alterados por
radiação, não zumbis**: hesitam, erram direção de ruído, recuam com
dor, buscam onde viram o Marley pela última vez e desistem.

Tudo é **lógica pura e determinística** (seed por indivíduo) em
`RefCounted`, sem depender de cena/HUD — só sinais. O único nó de
cena é a casca fina `contaminado_no.gd`. Isso permite testar headless
e ligar no gameplay sem acoplar.

## Arquivos

| Arquivo | Papel |
|---|---|
| `scripts/ia/percepcao.gd` | Visão (cone/distância/luz/agachado/cobertura) e audição (raio/abafamento) como funções puras |
| `scripts/ia/contaminado_ia.gd` | Máquina de estados + memória + steering + variação individual + LOD |
| `scripts/ia/grupo_alerta.gd` | Alerta coletivo com atraso por distância, sem telepatia |
| `scripts/ia/contaminado_no.gd` | `CharacterBody3D`: raycast de visão, sondas de obstáculo, `move_and_slide` |
| `scripts/ia/testes_headless.gd` | Suíte determinística (51 testes) |
| `scripts/sistemas/saude.gd` | HP, ferimento (manca/treme), regeneração lenta com teto |
| `scripts/sistemas/radiacao.gd` | Contaminação ambiental/contato, máscara, faixas do roteiro |
| `scripts/sistemas/inventario.gd` | Itens, faca/pistola 9mm/espingarda, munição escassa, recarga com tempo |
| `scripts/sistemas/interacao.gd` | Registro de interagíveis (distância/prioridade/frente do olhar) |
| `scripts/sistemas/furtividade.gd` | Raios de ruído por ação/superfície, visibilidade, cobertura pura |
| `scripts/sistemas/estado_jogador.gd` | Fachada: saúde+radiação+inventário+interação+emissão de ruído |
| `scripts/sistemas/dificuldade.gd` | Perfil único Fácil/Normal/Difícil (multiplicadores; Normal = 1,0) |
| `scripts/ia/simulacao_encontro.gd` | Simulação do encontro que calibrou o dano das armas (Frente BF) |

## IA do contaminado

### Estados

`REPOUSO` (parado/sentado, varre o olhar) → `PATRULHA` (waypoints com
pausas) → `SUSPEITA` (medidor ≥ 0,35: para e foca) → `INVESTIGAR`
(vai ao ponto do ruído/alerta e olha em volta) → `PERSEGUIR` (alvo
confirmado, com **hesitação** inicial e oscilação lateral — não corre
reto) → `ATACAR` (telegraph 0,45s + golpe de **12** de dano base
(`DANO_ATAQUE`, × agressividade × dificuldade) + cooldown; contato
contamina) → `BUSCAR` (perdeu de vista: última posição + arredores)
→ `PERDER_ALVO` (desistiu, volta pra casa) → rotina. `RECUAR_FERIDO`
quando HP ≤ limiar de dor do indivíduo (recua de frente pra ameaça,
procura lado; agressivo volta a caçar, covarde foge → `FUGINDO`).
`NEUTRALIZADO` é terminal (não presume morte em tela).

Mapeamento pro `EstadoContaminado` do `capitulo1.gd`: sentado =
`REPOUSO`+`sentado`, alerta = `SUSPEITA`, descontrolado =
`PERSEGUIR`, atacando = `ATACAR`, neutralizado/fugindo iguais.

### Percepção

- **Visão**: alcance 22m × variação individual, cone de 110°,
  proximidade 2,2m percebe mesmo fora do cone. Força 0–1 combina
  distância, centro do cone, luz ambiente, **lanterna no peito**
  (`alvo_iluminado`), agachado (×0,45), movimento e cobertura. A
  força enche o medidor de alerta (taxa ~1,5/s × agressividade):
  exposto confirma em ~1s; agachado no escuro a 14m não confirma.
- **Audição**: raio por tipo de ruído (ver furtividade), abafamento
  por parede informado por quem tem a física. Ruído fraco entra com
  **imprecisão de direção** (até ±2,4m). Tiro alerta o grupo; covarde
  ferido foge do tiro.
- **Grupo**: confirmar alvo / levar dano / ouvir tiro avisa os outros
  com atraso 0,45s + 0,045s/m (máx. 2,2s). Quem recebe ganha ponto
  pra investigar + alerta parcial — nunca a posição em tempo real.
- **Memória**: última posição conhecida; sem ver por 2,2s entra em
  `BUSCAR` (máx. 10s), depois desiste.
- **Steering**: rumo + ponto tangente ao redor de obstáculos
  (círculos `{pos, raio}`; o nó de cena gera via 3 sondas raycast) +
  separação dos colegas + anti-travamento (sem progresso por 0,8s →
  desvio lateral). Cenário linear não precisa de navmesh.
- **Indivíduo**: `agressividade` (hesitação, velocidade de perseguição
  2,55–3,2 m/s — Marley corre 3,15, dá pra escapar), `limiar_dor`,
  visão/audição ±20%. Ferido manca (velocidade ×0,88/×0,74).
- **LOD de IA**: tick por distância ao Marley — ≤18m todo frame,
  ≤35m a cada 0,2s, além a cada 0,5s (movimento continua integrando).

### API mínima

```gdscript
const ContaminadoIA := preload("res://scripts/ia/contaminado_ia.gd")
var ia := ContaminadoIA.new({"seed": 7, "posicao": pos,
    "waypoints": [...], "agressividade": 0.7, "sentado": false})
var saida: Dictionary = ia.atualizar(delta, {
    "pos_alvo": marley.global_position, "alvo_presente": true,
    "alvo_agachado": false, "alvo_velocidade": 1.4,
    "alvo_iluminado": 1.0, "luz_ambiente": 0.3,
    "linha_visao_livre": true, "cobertura": 0.0, "obstaculos": []})
# saida = {velocidade_desejada, direcao_olhar, estado, estado_nome,
#          alerta, ve_alvo, sentado}
ia.ouvir_ruido(pos, "corrida", 11.0)
ia.aplicar_dano(50.0, pos_do_tiro)  # dano da pistola (Frente BF)
# sinais: estado_mudou, alvo_confirmado, perdeu_alvo, ataque_iniciado,
#         ataque_acertou(dano), recuou_ferido, neutralizado
```

Na cena, prefira `contaminado_no.gd` (`configurar(params, marley,
grupo)`): ele monta o contexto sozinho (raycast olho→peito, lê
`correndo`/`agachado_forcado`/`personagem.agachado` do player) e
move o corpo. `definir_ambiente(luz, lanterna)` alimenta luz/lanterna.
O corpo visual (personagem.gd) entra como filho; animação reage aos
sinais/`estado_nome()` — integração visual é da frente de personagens.

## Sistemas do jogador

```gdscript
const EstadoJogador := preload("res://scripts/sistemas/estado_jogador.gd")
var jog := EstadoJogador.new()
jog.ruido_emitido.connect(func(pos, tipo, raio):
    for ia in contaminados: ia.ouvir_ruido(pos, tipo, raio))
jog.atualizar(delta, {"taxa_ambiental": 0.6, "em_contato": false})
```

- **Saúde**: 100 HP; ferimento inteiro/machucado/grave/crítico manca
  (×0,92/0,78/0,62) e treme; regeneração 1,1 HP/s só após 9s sem dano
  e só até 55 — acima, kit/comida. Sinais `dano_recebido`, `curado`,
  `ferimento_mudou`, `morreu`.
- **Radiação**: 0–100, mesmas taxas/faixas de `capitulo1.CONTAMINACAO`
  (área 0,6/s, contato 4/s, recuperação 0,15/s, kit −25). Máscara
  corta 75% da ambiental e 30% do contato. Sinais `nivel_mudou`,
  `faixa_mudou` (HUD discreto, sem barra gigante).
- **Inventário/armas**: comida/água/kit/munições/documentos com teto
  de mochila; faca (**40** dano, silenciosa, alcance **1,9m** —
  bate de fora do alcance do golpe do contaminado, 1,7m), pistola
  9mm (**50**, pente 8, recarga 1,6s, ruído 45m), espingarda
  (**110**, pente 4, recarga 2,6s, ruído 62m). Dano calibrado na
  simulação do encontro (Frente BF, `ia/simulacao_encontro.gd`)
  contra HP 100 do contaminado: pistola 2 tiros neutralizam, faca
  2 golpes deixam 20 HP (recua/foge) e 3 neutralizam, espingarda
  1 tiro a curta distância neutraliza. `atirar()`/`recarregar()` retornam
  dicionários; quem resolve acerto é a integração (raycast), o ruído
  sai por `jog.atirar(pos)`.
- **Interação**: `registrar(id, pos, {raio_m, prioridade, texto,
  dados, uso_unico})`, `melhor_candidato(pos, frente)` pontua
  prioridade/distância/frente do olhar e emite `candidato_mudou`
  (HUD mostra/esconde o botão sem polling), `interagir(id)` emite
  `interagiu(id, dados)`. Texto vem de quem registra.
- **Furtividade/ruído**: passo 4,5m, agachado 1,6m, corrida 11m,
  queda 8m, vidro 9m, grito 16m, tiros 45/62m; superfície multiplica
  (vidro ×1,8, grama ×0,55...). Ligar `player.passo_dado` em
  `jog.ruido_de_passo(...)`. Cobertura pura por segmento×círculos
  pra quando não há raycast.
- **Save**: `salvar()`/`carregar()` JSON-safe em cada sistema e na
  fachada (`versao: 1`).

## Ligação no Capítulo 1 (já feita, aditiva)

`capitulo1.gd` ganhou, sem tocar nas 20 etapas/eventos/diálogos:

- `sistemas_jogador()` — fachada semeada com o inventário do capítulo;
  `atualizar_contaminacao()` passa a delegar pra `radiacao.gd`
  (mesmas taxas + máscara) quando os sistemas existem.
- Escolha moral sincroniza o custo no inventário real
  (`sincronizar_sistemas()` chamado em `escolher_vizinha`).
- `criar_encontro_contaminados(posicoes, seed, waypoints)` — 4
  contaminados em grupo, o primeiro **sentado** (Cena 7); sinais da
  IA registram sozinhos `primeiro_contaminado_levantou` (primeiro a
  perseguir) e `confronto_resolvido` (ninguém ativo). Fuga do Marley
  continua manual: `registrar_evento("confronto_resolvido",
  {"escapou": true})`.
- `atualizar_ia(delta, ctx)` e `ruido_para_contaminados(pos, tipo,
  raio)` pro loop do gameplay.

## Ligação no gameplay (estado real)

Já ligado em `gameplay.gd`: os 4 contaminados instanciados na área
comercial com corpo visual, `ataque_acertou` → dano+contaminação no
jogador, `definir_ambiente` com luz/lanterna do peito,
`jog.ruido_emitido` → nós da IA, HUD reagindo aos sinais, pickups de
máscara/pistola/kit e loot no mundo pelo botão de interação
(persistidos no checkpoint) e raycast de tiro/faca →
`aplicar_dano`. Dificuldade Fácil/Normal/Difícil aplicada de verdade
(`dificuldade.gd`; trocar na pausa vale na hora nos contaminados já
instanciados). Ainda falta: pickup da **espingarda** na rota (o
sistema existe, o item no mundo não) e animação própria de
telegraph do ataque (hoje locomoção+postura).

## Testes

```
godot --headless --path . --script res://scripts/ia/testes_headless.gd
```

51 testes determinísticos: percepção (cone/distância/agachado/
lanterna/parede), ruído atrai investigação, alerta em grupo com
atraso, busca e perda de alvo, ataque com telegraph, recuo por dor,
contorno de obstáculo sem travar, saúde/regeneração, radiação/máscara,
inventário/recarga/escassez, interação/furtividade, capítulo 1
inteiro (20 etapas + escolha moral + encontro resolvido pela IA) e
determinismo por seed.
