# Arquitetura — Cinzas de Aracaju

Mapa de sistemas, dependências, núcleo reutilizável (`scripts/core/`),
IA/sistemas, suíte de testes consolidada e auditoria de
acoplamento/duplicação (atualizado na Operação Marley, 2026-12-17;
~31 mil linhas GDScript contando testes — frentes em andamento movem
o número). Convenção do projeto mantida: **sem `class_name`**,
módulos entram por `const X := preload("res://scripts/...")` — o
acoplamento fica visível no topo de cada arquivo, e o preload também
serve de **tipo** (`var ia: ContaminadoIA`), então chamada errada
vira erro de parse em vez de surpresa em runtime no aparelho.

## Mapa de sistemas

| Script | Linhas | Papel | Depende de (preload) |
|---|---|---|---|
| `configuracoes.gd` | ~300 | Autoload `Config`: opções persistidas + qualidade adaptativa (Baixa/Média/Alta/Automática) | core/salvamento, core/validacao, core/eventos |
| `main_menu.gd` | 2.119 | Cena inicial: menu vivo do farol, opções, cache de texturas em `user://` | construtor, audio_sintetico, Config |
| `gameplay.gd` | 1.529 | Orquestrador da campanha: prólogo → escombros → Capítulo 1, encenação | mundo, player, personagem, camera_rig, hud, audio, prologo, construtor, otimizacao, capitulo1, Config |
| `mundo.gd` | 3.414 | Cidade (Farolândia/Augusto Franco, canais 3/4/5, farol), eras antes/depois | construtor, visual, personagem (preload interno), Config via `/root/Config` |
| `player.gd` | 1.111 | Marley jogável: movimento, escalada, passos (sinais) | audio_sintetico |
| `personagem.gd` | 1.756 | NPCs: corpo, animações, idle vivo | corpo_humano, tecido, construtor, Config via `/root/Config` |
| `corpo_humano.gd` | 2.994 | Corpo MakeHuman CC0 embutido + LOD (fábrica estática) | — |
| `audio_sintetico.gd` | 2.745 | Síntese de áudio + ambiente da cidade, cache em `user://cache_audio` | — (load dinâmico de si mesmo p/ classe interna) |
| `visual.gd` | 1.234 | Materiais PBR/shaders, decals, feixe, vento (fábrica estática) | — |
| `tecido.gd` | 762 | Física de tecido da roupa (estático) | — |
| `construtor.gd` | 382 | Primitivas de cenário com colisão/material (estático) | visual |
| `capitulo1.gd` | ~1.200 | Lógica pura do Capítulo 1 "O Farol": 20 etapas (manda na sequência), diálogos como dados, escolha moral, Kaick, encontro Cena 7, salvar/carregar estado | ia/contaminado_ia, ia/grupo_alerta, sistemas/estado_jogador, core/validacao |
| `ia/contaminado_ia.gd` | ~820 | IA do contaminado humano: FSM estrita do core (grafo declarado), percepção, memória, steering, LOD de tick | ia/percepcao, core/maquina_estados, core/validacao |
| `ia/percepcao.gd` | ~130 | Visão/audição puras (cone, luz/lanterna, agachado, cobertura, ruído) | core/validacao |
| `ia/grupo_alerta.gd` | ~160 | Alerta coletivo com atraso por distância, sem telepatia; espelha alertas em core/eventos | ia/contaminado_ia, core/eventos, core/validacao |
| `ia/contaminado_no.gd` | ~190 | Casca CharacterBody3D da IA: raycast de visão, sondas, move_and_slide | ia/contaminado_ia, ia/grupo_alerta, core/validacao |
| `sistemas/*.gd` | ~850 | Saúde/ferimento, radiação/contaminação, inventário/armas, interação contextual, furtividade/ruído + fachada estado_jogador | core/validacao (estado_jogador agrega os demais) |
| `prologo.gd` | 327 | Roteiro do prólogo como dados (passos/falas com intervalos) | — |
| `hud.gd` | 629 | HUD/legendas/controles touch (sinais interagir/pausa) | — |
| `camera_rig.gd` | 96 | Câmera 3ª pessoa quadril-pra-cima, sem zoom | Config (sensibilidade) |
| `otimizacao.gd` | 914 | LOD/streaming de cena, overlay de FPS | Config via `/root/Config` |
| `core/*.gd` | ~775 | Núcleo reutilizável (abaixo) | — (zero dependência do jogo; salvamento usa validacao) |

Fluxo: `main.tscn` (main_menu) → `gameplay.tscn` (gameplay orquestra
mundo+player+personagens+hud+áudio e alimenta eventos físicos;
prologo/capitulo1 são lógica/dados sem cena). **Quem manda na
sequência do Capítulo 1 é `capitulo1.gd`** (20 etapas até o Farol —
Mercado Ultra é cenário da Cena 7, não destino); gameplay executa
efeitos (objetivo, lanterna, checkpoint, Kaick, tela) e as etapas do
próprio gameplay rodam na FSM do core. IA (4 contaminados + grupo) e
sistemas do jogador estão ligados no loop (ataque→saúde/contaminação,
ruído do player→IA, HUD por sinais) e o progresso salva em
`user://progresso.json` via core/salvamento (checkpoint com backup).
Comunicação entre sistemas: sinais tipados, barramentos core/eventos
por instância (`Config.eventos`, `grupo.eventos`), grupos da árvore
(`sol`, `ambiente`, `particulas`, `vegetacao_densa`,
`decor_distante`, `era_antes/depois`, `visual_*`) e o autoload `Config`.

## Núcleo reutilizável — `scripts/core/`

Todos `extends RefCounted`, tipagem estática, sem dependência do jogo,
sem autoload novo. Testes: `scripts/core/testes/teste_core.gd`
(87 checagens, headless, exit 0 — suíte consolidada abaixo).

### `salvamento.gd` — save/load confiável (estático)
```gdscript
const Salvamento := preload("res://scripts/core/salvamento.gd")
Salvamento.salvar("user://progresso.json", dados: Dictionary, versao: int = 1) -> Error
Salvamento.carregar(caminho, versao_maxima: int = 1, migrador: Callable = Callable()) -> Dictionary
#   {"ok": bool, "dados": Dictionary, "versao": int,
#    "origem": "principal"|"backup"|"", "erro": String}
Salvamento.existe(caminho) -> bool
Salvamento.apagar(caminho) -> Error
```
Envelope JSON `{versao, salvo_em, checksum SHA-256, dados}`; escrita
atômica (`.tmp` → rename), anterior vira `.bak`; corrupção detectada
pelo checksum cai pro backup automaticamente; versão futura recusada;
`migrador(dados, versao) -> Dictionary` opcional. **Já em uso**:
`configuracoes.gd` (com migração do formato antigo, abaixo). Uso
sugerido: progresso do capítulo (`capitulo1.salvar_estado()` já devolve
Dictionary — é só persistir com isto).

### `maquina_estados.gd` — FSM genérica tipada por int
```gdscript
var fsm := MaquinaEstados.new()
fsm.registrar_estado(id: int, nome: String = "", ao_entrar: Callable = Callable(), ao_sair: Callable = Callable()) -> bool
fsm.permitir(de: int, para: int, guarda: Callable = Callable()) -> bool  # guarda(de,para,ctx)->bool
fsm.definir_estrito(estrito: bool) -> void   # padrão true: só o declarado
fsm.iniciar(id: int, contexto: Dictionary = {}) -> bool
fsm.ir_para(para: int, contexto: Dictionary = {}) -> bool
fsm.pode_ir(para: int, contexto: Dictionary = {}) -> bool
fsm.atual() -> int ; fsm.nome_atual() -> String ; fsm.esta_em(id) -> bool
fsm.tempo_no_estado() -> float ; fsm.historico() -> Array[int]
signal mudou(de, para) ; signal transicao_recusada(de, para, motivo)
```
Transição inválida/vetada retorna `false` + sinal com motivo, nunca
crasha nem ignora calado. **Em uso**: etapas de `gameplay.gd` e IA do
contaminado (`contaminado_ia.gd` declara o grafo completo das
transições alcançáveis em `TRANSICOES` e roda estrita — caminho novo
que esquecer de declarar a transição é recusado com aviso em teste,
não em silêncio no aparelho; `historico_estados()` expõe o histórico).
Adoção futura possível: Kaick em `capitulo1.gd`, animação em
`personagem.gd`.

### `eventos.gd` — barramento tipado por instância (sem global)
```gdscript
var bus := Eventos.new()
bus.definir_evento(nome: StringName, tipos: Array = []) -> bool  # [TYPE_INT, ...]
bus.assinar(nome, ouvinte: Callable) -> bool
bus.desassinar(nome, ouvinte) -> bool
bus.emitir(nome, argumentos: Array = []) -> int  # ouvintes chamados; -1 = inválido
bus.assinantes(nome) -> int ; bus.tem_evento(nome) -> bool ; bus.limpar(nome = &"")
```
Quem cria é o dono do sistema e passa a instância a quem precisa —
acoplamento visível, morre com o dono. Argumento de tipo/quantidade
errada é recusado antes de chamar qualquer ouvinte. **Em uso**:
`Config.eventos` espelha `qualidade_mudou` e `grupo_alerta.eventos`
espelha `alerta_emitido`/`alerta_entregue` (origem/destino, posição,
tipo validados) — os sinais continuam sendo a API principal.

### `pool.gd` — pool genérico de objetos
```gdscript
var pool := Pool.new(fabrica: Callable, ao_pegar: Callable = Callable(),
    ao_devolver: Callable = Callable(), capacidade_max: int = 64,
    ao_descartar: Callable = Callable())
pool.pegar() -> Variant ; pool.devolver(obj) -> bool
pool.preaquecer(n: int) ; pool.disponiveis() -> int ; pool.em_uso() -> int
pool.esvaziar() ; pool.estatisticas() -> Dictionary
```
Reuso LIFO; devolução dupla/objeto estranho recusados; excedente da
capacidade descartado (queue_free p/ Node). Não mexe na árvore — pai e
visible/process_mode são do dono via callbacks. Adoção sugerida:
partículas avulsas, sons curtos, decals temporários.

### `validacao.gd` — leitura segura (estático)
```gdscript
Validacao.numero(dados, chave, padrao, minimo, maximo) -> float
Validacao.inteiro(dados, chave, padrao, minimo, maximo) -> int
Validacao.booleano(dados, chave, padrao) -> bool
Validacao.texto(dados, chave, padrao) -> String
Validacao.vetor3(dados, chave, padrao) -> Vector3
Validacao.dicionario(dados, chave) -> Dictionary  # {} se tipo errado
Validacao.lista(dados, chave) -> Array            # [] se tipo errado
Validacao.propriedade_bool(objeto, nome, padrao) -> bool
Validacao.propriedade_objeto(objeto, nome) -> Object  # ou null
Validacao.no_valido(no) -> bool
Validacao.filho(pai: Node, nome: StringName) -> Node  # ou null
```
Tipo errado cai no padrão (bool não conta como número). **Em uso** em
`configuracoes.gd`, `capitulo1.gd` (save/inventário/eventos),
`ia/*` (params/contexto de percepção) e `sistemas/*` (ctx/save).
Substitui o padrão `clampf(float(d.get(...)), ...)` que explode se o
valor gravado for String/Dictionary. `propriedade_*` é a **fronteira
única** de leitura dinâmica de propriedade (objeto de outra frente
sem tipo compartilhado, ex.: `player.agachado_forcado` lido pela IA):
existência e tipo conferidos num lugar só, em vez de `.get("nome")`
espalhado.

## Decisões

1. **Sem autoload/global novo.** O único global continua `Config`.
   Eventos são por instância; FSM/pool pertencem ao dono.
2. **Sem `class_name`** (convenção atual do projeto): preload explícito
   mostra a dependência e evita poluir o namespace global / ordem de
   parse. Tipos nas assinaturas usam os tipos nativos.
3. **Configurações migradas de formato sem quebrar API**: opções agora
   em `user://configuracoes.json` (salvamento novo); o antigo
   `user://configuracoes.cfg` (ConfigFile) é lido uma vez e migrado
   automaticamente. API pública idêntica (vars, `carregar/salvar/
   aplicar_volume/aplicar_qualidade/nivel_atual/escala_atual`, sinal
   `qualidade_mudou`, constantes). Adições compatíveis:
   `CAMINHO_NOVO`, `VERSAO_CONFIG`, `caminho_arquivo/caminho_legado`
   (redirecionáveis em teste), `eventos`.
4. **Falha de disco nunca derruba o jogo**: salvar/carregar retornam
   erro/ok=false e o jogo segue com padrões ou backup.
5. **Tipo = script preloaded; ciclo quebrado por Callable.** Sem
   `class_name`, `const ContaminadoIA := preload(...)` também é o tipo
   das variáveis/parâmetros/sinais e de `Array[ContaminadoIA]`. Onde
   dois módulos se referenciariam (grupo ↔ IA), só um preload o outro
   (`grupo_alerta` → `contaminado_ia`); a direção inversa recebe
   Callables tipados em `registrar()` (`definir_callbacks_grupo`) —
   sem ciclo de preload e sem chamada por nome em string.
   `contaminado_ia.definir_grupo(grupo)` ficou como shim de
   compatibilidade que extrai os Callables uma vez, na fronteira.
6. **JSON, não binário**: inspecionável/depurável no aparelho; custo
   irrelevante no tamanho dos saves. Inteiros voltam como float do
   JSON — ler sempre via `validacao.gd` ou `int()`.

## Suíte de testes consolidada (QA headless)

Duas suítes no repo (determinísticas, exit 0/1) + parse + smoke das
cenas. Rodar da raiz do projeto com o binário do Godot 4.3 (no Xogot
não há terminal: isto é QA de desenvolvimento, o veredito final é o
iPhone 13).

```sh
# 1) Núcleo (FSM/eventos/salvamento/pool/validação + configuracoes)
godot --headless --path . -s res://scripts/core/testes/teste_core.gd
#    -> TESTE_CORE: 87 passaram, 0 falharam

# 2) IA + sistemas + ligação do Capítulo 1 (percepção, grupo, busca,
#    ataque/recuo, saúde, radiação, inventário, interação/furtividade,
#    20 etapas com escolha moral e encontro, determinismo por seed,
#    FSM da IA, eventos do grupo, etapa_enum)
godot --headless --path . --script res://scripts/ia/testes_headless.gd
#    -> TESTES IA+SISTEMAS: 57 passaram, 0 falharam
#    (aviso de vazamento de objetos na saída é pré-existente do harness)

# 3) Parse de todos os scripts da posse arquitetura/IA/sistemas/core
for f in scripts/capitulo1.gd scripts/ia/*.gd scripts/sistemas/*.gd \
    scripts/core/*.gd scripts/core/testes/*.gd; do
  godot --headless --path . --check-only --script "res://$f" || echo "PARSE FALHOU $f"
done
#    -> 18/18 ok

# 4) Smoke das cenas (sobe, roda 180 frames, sai; critério = exit 0 e
#    zero SCRIPT ERROR — o renderer dummy do headless cospe erros de
#    mesh/RID que não são erro de script)
godot --headless --path . --quit-after 180
godot --headless --path . res://scenes/gameplay.tscn --quit-after 180
```

Medição de desempenho (draw calls/triângulos por ponto de câmera) é
ferramenta separada, fora do runtime: `docs/ferramentas/medicao.tscn`
(comandos no cabeçalho de `docs/ferramentas/medicao.gd` e números em
`docs/otimizacao-medicoes.md`). Playthrough completo do Capítulo 1 e
do prólogo são harnesses de integração das frentes (fora do repo;
relatos em `docs/integracao.md` e `docs/capitulo1-integracao.md`).

### Frente O — redução de acessos dinâmicos (antes → depois)

Escopo medido: `capitulo1.gd` + `ia/` + `sistemas/` + `core/`
(produção, 16 arquivos; contagem por grep, comentários incluídos):

| Métrica | Antes | Depois |
|---|---|---|
| `.call("nome")` (método por string + lambda) | 25 | **0** |
| `.call(` total (restante = Callable tipado: pool, guarda da FSM, migrador, callbacks do grupo, provedor de contexto) | 35 | 12 |
| `.get(` total (restante = dentro de `core/validacao.gd`, a fronteira única, + 1 exemplo em comentário) | 108 | 12 |
| `: RefCounted` genérico onde o tipo é conhecido | 24 | 1 (shim `definir_grupo`) |
| `: RefCounted` genérico nos testes | 23 | 0 |
| Número mágico de enum (`para == 4`) | 1 | 0 (`ContaminadoIA.Estado.PERSEGUIR`) |
| Fase de ataque como int solto 0/1/2 | 3 atribuições | enum `FaseAtaque` |
| Checagens das suítes | core 78 + IA 51 | **core 87 + IA 57** |

Comportamento e falas intactos: FSM da IA declara todas as
transições alcançáveis, grupo mantém sinais/atrasos/forças, leitura
de save/ctx só muda para entrada inválida (padrão seguro em vez de
erro de script) e `kaick_estado` de save fora do enum é limitado à
faixa. O que continua dinâmico de propósito: Dictionary de
dados/roteiro (ETAPAS/DIALOGOS/PUZZLES são dados), ctx de percepção
montado pela integração (lido via Validacao) e a fronteira
`propriedade_*` pro player/personagem.

## Auditoria de acoplamento/duplicação (achados)

Severidade = risco de bug/custo de mudança, não estética.

### Alta
- **A1. `gameplay.gd` é o gargalo**: preload de 10 módulos, orquestra
  prólogo+encenação+capítulo; qualquer mudança de fluxo passa por ele.
  Mitigação em curso: lógica pura já separada (`capitulo1.gd`,
  `prologo.gd`); próximo passo natural é a FSM de etapas dele usar
  `core/maquina_estados.gd` em vez de enum + ifs.
- **A2. Acesso dinâmico sem tipo** (parcialmente resolvido): na posse
  arquitetura/IA/sistemas/core zerou (métricas da Frente O acima) e
  `gameplay.gd` caiu de 75 → 58 na integração (referências cacheadas).
  Restante conhecido fora dessa posse: `.set("agachado", ...)` e
  afins em gameplay/personagem e `_audio.call(...)` em
  `audio_sintetico.gd`. Erro de digitação aí só aparece em runtime no
  aparelho; o padrão a seguir é o da Frente O (tipo = preload,
  Callable na fronteira, `validacao.propriedade_*`/`filho()`).
- **A3. Estado espalhado em enums + variáveis soltas** (parcialmente
  resolvido): etapas do `gameplay.gd` e estados do contaminado já
  rodam na FSM estrita do core (transição ilegal é recusada com
  aviso). Restam os enums de `capitulo1.gd` (Etapa agora tem
  `etapa_enum()` tipado; EscolhaVizinha/EstadoKaick são variáveis
  tipadas pelo enum; EstadoContaminado é vocabulário de roteiro, com
  mapeamento pra IA em `docs/ia-e-sistemas.md`) — Kaick é o próximo
  candidato natural à FSM.

### Média
- **M1. `Config` acessado de dois jeitos**: direto (`Config.` em
  camera_rig/gameplay/main_menu) e via `get_node_or_null("/root/Config")`
  (mundo, otimizacao ×3, personagem) — o segundo é defesa pra rodar
  sem autoload em teste, mas duplica o padrão e perde tipagem.
  Padronizar quando houver harness comum.
- **M2. Persistência artesanal em 3 lugares**: opções (ConfigFile —
  resolvido nesta frente), cache de texturas do menu e cache de áudio,
  cada um com seu esquema de pasta/versão em `user://`. Caches são
  descartáveis (ok), mas o padrão de escrita não é atômico; se um dia
  guardarem algo importante, usar `core/salvamento.gd`.
- **M3. Funções gigantes**: `corpo_humano.montar` (~909 linhas),
  `personagem._definir_anims` (~674), `visual.conjunto` (~250),
  `audio_sintetico.criar_ambiente_cidade` (~285). São fábricas de dados
  em grande parte — risco é de manutenção, não de runtime; fatiar só
  quando forem mexidas por outro motivo.
- **M4. Grupos da árvore como contrato implícito**: 13 nomes de grupo
  (`sol`, `ambiente`, `particulas`, ...) escritos como string solta em
  quem adiciona e quem lê (`configuracoes.aplicar_qualidade` lê 5).
  Renomear um lado quebra o outro em silêncio. Candidato futuro:
  constantes de grupo num módulo só.
- **M5. Duplicação de material**: `construtor.material_superficie` e
  `visual.material_superficie` coexistem (construtor delega parte ao
  visual). Quem chama precisa saber qual usar; documentar no topo dos
  dois ou unificar quando as frentes donas mexerem.

### Baixa
- **B1.** `randf/randi` direto em mundo (119), main_menu (101), audio
  (62) sem semente central — cidade/menu mudam a cada abertura por
  desenho; só vira problema se precisarem de reprodutibilidade em teste.
- **B2.** Zero `print/push_warning` nos 15 scripts: bom pra release,
  mas falha silenciosa (ex.: save que não salvou) não deixa rastro —
  o núcleo novo avisa via `push_warning` nos pontos de falha.
- **B3.** Preload dentro de função (`mundo.gd:2835` Personagem) e
  `load()` de si mesmo (`audio_sintetico.gd:2464`): funcionam, mas
  escondem dependência do topo do arquivo.
- **B4.** Testes automatizados: suíte consolidada acima (core 87 +
  IA/sistemas/capítulo 57 + parse + smoke). Fora dela, playthroughs
  de prólogo/capítulo seguem em harnesses das frentes fora do repo —
  trazê-los pra dentro é o próximo ganho de QA.

### Pontos fortes (manter)
- Lógica pura separada da cena (`capitulo1`, `prologo`, IA/sistemas,
  fábricas estáticas) — testável headless, com suíte no repo.
- Sinais tipados onde existem; qualidade adaptativa centralizada no
  `Config` com tetos pro iPhone 13 documentados.
- Cabeçalhos de arquivo explicam decisões e limites com honestidade
  (ex.: FSR Forward+-only) — manter o padrão nos módulos novos.

## Frente AF — sobrevivência profunda + core extremos (2026-12-17)

Posse: `scripts/sistemas/`, `scripts/core/`, esta seção. Tudo
aditivo/opt-in: **padrão = comportamento anterior** (dano comum não
sangra, `usar_kit_medico/comer/beber_agua` instantâneos intactos —
são contrato testado em `scripts/ia/testes_headless.gd`, que espera
o HP exato imediato; necessidades desligadas; peso não bloqueia
coleta). Save do jogador continua `versao: 1`; campos novos são
opcionais (save antigo carrega, código antigo ignora as chaves).

### API nova e balanceamento (Normal; dificuldade escala monotônico)

- **Sangramento** (`saude.gd`): `iniciar_sangramento(taxa, duracao)`,
  `estancar_sangramento()`, `sangrando()`, sinal
  `sangramento_mudou`. Drena hp/s, bloqueia regen, coagula após a
  duração (HP perdido não volta), pode matar. Tetos 2,0 hp/s / 120s.
  Via fachada: `receber_ataque_contaminado(dano, true)` com dano ≥8
  abre `clamp(dano*0.03, 0.25, 0.9) × eixo sangramento` por 30s.
- **Cura gradual** (`saude.aplicar_cura_gradual(total, duracao,
  fonte)`): mesmo total do item, ao longo do tempo; regen não
  empilha durante o efeito; dano ≥10 interrompe comida/água (kit/
  bandagem continuam), sinal `efeito_interrompido`. Fachada:
  `usar_kit_medico_gradual()` 45hp/12s + estanca + limpa 25 de
  contaminação/12s; `comer_gradual()` 18hp/45s; `beber_agua_gradual()`
  6hp/20s + limpa 4 de contaminação; `usar_bandagem()` 8hp/20s +
  estanca (recusa desperdício com HP cheio sem sangrar). Totais
  escalam pelo eixo `cura` existente. Item só consome se o efeito
  couber (fila máx. 8).
- **Sintomas de contaminação** (`radiacao.sintomas()` + sinal
  `sintomas_mudaram`): por estágio, `mira_mult` 1/0,97/0,85/0,68,
  `velocidade_mult`/`ritmo_mult` 1/0,99/0,94/0,85, `nausea`
  0/0,15/0,45/0,8, `tosse_intervalo_s` 0/25/12/6 (determinístico,
  integração agenda), `visao_mult` 1/0,98/0,92/0,82, `tremor`.
  Eixo novo `sintomas` [0,7/1,0/1,3] escala o desvio de 1,0.
  `iniciar_limpeza_gradual(total, duracao)` compete com a exposição
  do tick; `carga_acumulada()` registra exposição integral.
- **Crafting** (`inventario.receitas()/pode_fabricar()/fabricar()`,
  fachada `fabricar()`): `pano+alcool → 2 bandagem`,
  `kit_incompleto+alcool → kit_medico`. Atômico (confere ingrediente
  e teto do produto antes de consumir). Itens novos empilháveis:
  pano (teto 6), alcool (3), bandagem (4), kit_incompleto (2).
- **Peso/capacidade suave**: `peso_total_kg()`, `carga_fracao()`,
  `sobrecarregado()`, `velocidade_mult_carga()`, sinal `peso_mudou`.
  Capacidade 12kg; acima, ritmo cai linear até 0,75 em 150% — pegar
  item nunca bloqueia (item de história não trava).
- **Necessidades opt-in** (`ativar_necessidades(true)`, `fome()`,
  `sede()`, `atualizar_necessidades(delta)`): 0–100, fome
  −1,2/min, sede −2,0/min × eixo `necessidades` [0,6/1,0/1,4];
  comer +45, beber +50; penalidade só abaixo de 25.
- **Multiplicadores combinados** (`estado_jogador.multiplicadores()`):
  `{velocidade, mira, tremor, ritmo, sintomas}` = ferimento ×
  sintomas × carga × necessidades; tudo 1,0 inteiro/limpo/leve.
- **Dificuldade**: eixos novos `sangramento` [0,6/1,0/1,4],
  `sintomas` [0,7/1,0/1,3], `necessidades` [0,6/1,0/1,4] — Fácil
  ajuda, Normal é a base, Difícil aperta (testado).

### Core extremos (buracos reais fechados)

- `salvamento`: salvar versão ≤0 recusado (antes gravava save que a
  própria leitura recusava); principal corrompido **não** rotaciona
  por cima do backup bom ao salvar (antes destruía a última cópia
  legível); truncado/tipos errados/payload não-Dictionary/versão
  futura caem pro backup ou `ok=false`, sem crash; `.tmp` órfão
  ignorado; migrador inválido preserva dados.
- `validacao`: NaN não atravessa `numero/inteiro` (envenenava HP pra
  sempre), INF limita, faixa invertida tolerada, `inteiro` limita
  como float antes de converter (1e30), `delta_seguro()` novo,
  `propriedade_*` aceita `Variant` (objeto liberado em parâmetro
  tipado explodia na fronteira da chamada).
- `eventos`: esquema de tipos lixo recusado na declaração; teto de
  emissão reentrante `PROFUNDIDADE_MAX=16` (ouvinte recursivo era
  stack overflow); ouvinte liberado/auto-removido/tardio testados.
- `pool`: livre liberado por fora não é reentregue; fábrica que
  devolve instância já em uso é recusada; capacidade 0/preaquecer
  negativo seguros.
- `maquina_estados`: registrar `SEM_ESTADO` recusado (travava
  `iniciar()`); guarda só libera com `true` bool (retornar `"sim"`
  vetava com erro de script na comparação).
- Sistemas: `atualizar` com delta NaN/negativo/INF é no-op seguro;
  dano/cura/limpeza NaN ignorados; `inventario.carregar` saneia
  quantidades/tetos, pente limitado à capacidade da arma, equipada
  só se possuída, máscara equipada só se possuída.

### Integração pendente (fora da posse — linhas exatas)

Nada disto é obrigatório pra não quebrar; cada linha liga um pedaço:

```gdscript
# gameplay.gd _ao_ataque_contaminado (linha ~782): ligar sangramento
_jog.receber_ataque_contaminado(dano, true)

# gameplay.gd _atualizar_sistemas (após _jog.inventario.atualizar):
_jog.atualizar_necessidades(delta)  # só age se ativar_necessidades(true)
# e uma vez na montagem, se quiser fome/sede:
_jog.ativar_necessidades(true)

# player/gameplay: ritmo e mira combinados (1x por frame):
var mult: Dictionary = _jog.multiplicadores()
velocidade *= float(mult["velocidade"])   # ferimento+sintomas+carga
# mira/câmera: tremor = float(mult["tremor"]); precisão *= float(mult["mira"])

# HUD: trocar usos instantâneos pelos graduais quando quiser tempo
# de uso (mesmos retornos + duracao_s); bandagem/crafting novos:
_jog.usar_kit_medico_gradual()  # em vez de usar_kit_medico()
_jog.comer_gradual()            # em vez de comer()
_jog.beber_agua_gradual()       # em vez de beber_agua()
_jog.usar_bandagem()
_jog.inventario.receitas()      # lista pra UI de crafting
_jog.fabricar("bandagem")       # ou "kit_medico"
_jog.saude.sangramento_mudou.connect(...)   # ícone discreto
_jog.radiacao.sintomas_mudaram.connect(...) # tosse/visão/áudio
_jog.inventario.peso_mudou.connect(...)     # mochila pesada
```

Itens `pano/alcool/bandagem/kit_incompleto` precisam de fonte no
mundo (loot) pra crafting existir no jogo — decisão de mundo/roteiro.

### Testes

```sh
godot --headless --path . -s res://scripts/core/testes/teste_core.gd
# TESTE_CORE: 125 passaram, 0 falharam (era 87)
godot --headless --path . -s res://scripts/sistemas/testes/teste_sistemas.gd
# TESTE_SISTEMAS: 56 passaram, 0 falharam (suíte nova da Frente AF)
godot --headless --path . -s res://scripts/ia/testes_headless.gd
# TESTES IA+SISTEMAS: 109 passaram, 0 falharam (sem regressão)
```

Zero `SCRIPT ERROR` nas três; determinístico (sem RNG/tempo real).
