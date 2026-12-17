# Arquitetura — Cinzas de Aracaju

Mapa de sistemas, dependências, núcleo reutilizável (`scripts/core/`) e
auditoria de acoplamento/duplicação (2026-12-17, 15 scripts, 21.294
linhas GDScript). Convenção do projeto mantida: **sem `class_name`**,
módulos entram por `const X := preload("res://scripts/...")` — o
acoplamento fica visível no topo de cada arquivo.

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
| `capitulo1.gd` | 1.028 | Lógica pura do Capítulo 1 "O Farol": etapas, escolha da vizinha, Kaick, contaminados, salvar/carregar estado | — (sinais próprios) |
| `prologo.gd` | 327 | Roteiro do prólogo como dados (passos/falas com intervalos) | — |
| `hud.gd` | 629 | HUD/legendas/controles touch (sinais interagir/pausa) | — |
| `camera_rig.gd` | 96 | Câmera 3ª pessoa quadril-pra-cima, sem zoom | Config (sensibilidade) |
| `otimizacao.gd` | 914 | LOD/streaming de cena, overlay de FPS | Config via `/root/Config` |
| `core/*.gd` | ~800 | Núcleo reutilizável (abaixo) | — (zero dependência do jogo) |

Fluxo: `main.tscn` (main_menu) → `gameplay.tscn` (gameplay orquestra
mundo+player+personagens+hud+áudio; prologo/capitulo1 são lógica/dados
sem cena). Comunicação entre sistemas hoje: sinais pontuais
(`Config.qualidade_mudou`, sinais de player/hud/capitulo1), grupos da
árvore (`sol`, `ambiente`, `particulas`, `vegetacao_densa`,
`decor_distante`, `era_antes/depois`, `visual_*`) e o autoload `Config`.

## Núcleo reutilizável — `scripts/core/`

Todos `extends RefCounted`, tipagem estática, sem dependência do jogo,
sem autoload novo. Testes: `scripts/core/testes/teste_core.gd`
(78 checagens, headless, exit 0 — comando no cabeçalho do arquivo).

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
crasha nem ignora calado. Adoção sugerida (frentes donas decidem):
etapas de `gameplay.gd` (enum Etapa), Kaick/contaminado em
`capitulo1.gd`, estados de animação em `personagem.gd`.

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
errada é recusado antes de chamar qualquer ouvinte. **Já em uso**:
`Config.eventos` espelha `qualidade_mudou` com validação de tipo
(o sinal continua sendo a API principal).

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
Validacao.no_valido(no) -> bool
Validacao.filho(pai: Node, nome: StringName) -> Node  # ou null
```
Tipo errado cai no padrão (bool não conta como número). **Já em uso**
em `configuracoes.gd`. Substitui o padrão
`clampf(float(d.get(...)), ...)` que explode se o valor gravado for
String/Dictionary.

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
5. **JSON, não binário**: inspecionável/depurável no aparelho; custo
   irrelevante no tamanho dos saves. Inteiros voltam como float do
   JSON — ler sempre via `validacao.gd` ou `int()`.

## Auditoria de acoplamento/duplicação (achados)

Severidade = risco de bug/custo de mudança, não estética.

### Alta
- **A1. `gameplay.gd` é o gargalo**: preload de 10 módulos, orquestra
  prólogo+encenação+capítulo; qualquer mudança de fluxo passa por ele.
  Mitigação em curso: lógica pura já separada (`capitulo1.gd`,
  `prologo.gd`); próximo passo natural é a FSM de etapas dele usar
  `core/maquina_estados.gd` em vez de enum + ifs.
- **A2. Acesso dinâmico sem tipo**: ~135 ocorrências de
  `.call(`/`.set(`/`has_method` (ex.: `gameplay.gd` faz
  `_marley.get_node("CorpoMarley").set("agachado", ...)` 8+ vezes;
  `audio_sintetico.gd` chama a si mesmo via `_audio.call(...)`).
  Erro de digitação só aparece em runtime no aparelho. Onde o tipo é
  conhecido, guardar referência tipada; `validacao.filho()` cobre o
  `get_node` que explode.
- **A3. Estado espalhado em enums + variáveis soltas**: 4 enums de
  estado em `capitulo1.gd` (Etapa/EscolhaVizinha/EstadoKaick/
  EstadoContaminado) com transições em ifs; `gameplay.gd` idem.
  Transição ilegal hoje é silenciosa. `core/maquina_estados.gd`
  resolve com declaração + guarda + recusa sinalizada.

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
- **B4.** Sem testes automatizados fora de `docs/ferramentas/medicao.gd`
  e agora `core/testes/`: lógica pura (`capitulo1`, `prologo`) é a
  candidata mais barata a ganhar harness igual ao do núcleo.

### Pontos fortes (manter)
- Lógica pura separada da cena (`capitulo1`, `prologo`, fábricas
  estáticas) — testável headless.
- Sinais tipados onde existem; qualidade adaptativa centralizada no
  `Config` com tetos pro iPhone 13 documentados.
- Cabeçalhos de arquivo explicam decisões e limites com honestidade
  (ex.: FSR Forward+-only) — manter o padrão nos módulos novos.
