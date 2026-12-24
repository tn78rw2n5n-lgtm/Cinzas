# Menu Continuar + HUD de sistemas + telegraph — Frente K

Posse: `scripts/main_menu.gd`, `scripts/hud.gd`,
`scripts/personagem.gd`, este doc. Farol/feixe/vento/violino do menu,
legendas e intervalos entre falas intactos. Nada publicado nesta
frente — integração no gameplay é 1 linha (HUD) e zero linhas
(telegraph), ver abaixo.

## Menu: Continuar / Novo jogo / Opções

- Na montagem, o menu lê `user://progresso.json` pelo
  `core/salvamento.gd` com o **mesmo caminho/versão do gameplay**
  (`CAMINHO_SAVE`/`VERSAO_SAVE` espelhados — mudar um exige mudar o
  outro) e o **mesmo critério de validade** do
  `gameplay._ler_checkpoint`: envelope/checksum ok, etapa pós-prólogo
  (1–10) e posição presente. Save corrompido/incompleto **não**
  oferece Continuar.
- Com checkpoint válido: **Continuar** (foco inicial), **Novo jogo**,
  **Opções** + resumo discreto sob os botões
  ("Capítulo 1 · <objetivo salvo>", truncado). Sem save: **Novo
  jogo** (foco inicial) e **Opções**. O antigo "Iniciar campanha"
  saiu; `_iniciar()` continua existindo como compatibilidade.
- Continuar só troca pra cena do gameplay, que já retoma do
  checkpoint ao abrir. Novo jogo sem progresso vai direto.
- Novo jogo **com** progresso abre confirmação ("Apagar o
  progresso? … não pode ser desfeito"), foco inicial no **Voltar**.
  Só o botão "Apagar e recomeçar" chama `Salvamento.apagar`. Se
  apagar falhar, o jogo **não** inicia (senão retomaria o save velho
  fingindo jogo novo) e o painel avisa o erro.
- Clique duplo travado (`_saindo` desabilita os botões na saída).

## HUD de sistemas (discreta, só sinais)

Painel pequeno no canto superior direito, sob a pausa. Linhas só
aparecem quando o estado pede; inteiro + limpo + sem arma = nenhum
painel. Some no letterbox como o objetivo. **Sem polling e sem
alocação por frame**: nós criados uma vez em `montar()`, texto/barra
só mudam quando o valor em balde muda (% inteiro, nome, contagens),
handlers retornam cedo em valor repetido, e o `_process` continua
dormindo quando tudo assenta (provado em teste).

- **Saúde/ferimento**: "Machucado/Ferido/Ferido grave" + barrinha
  fina âmbar (vermelha no crítico) + pulso breve ao tomar dano.
- **Contaminação**: "Exposto à radiação/Contaminado/Contaminação
  crítica" + barrinha verde-doente (vermelha no crítico); máscara
  equipada aparece junto ("· máscara").
- **Arma/munição**: "Pistola 7 / 4", "Faca" (sem números),
  "· recarregando…", pente vazio em vermelho discreto.
- **Interação**: mesmo botão de sempre; `definir_interacao(texto,
  combate)` pinta a borda de vermelho quando o botão vira
  golpear/atirar. `mostrar_interagir` continua igual.

API: `definir_saude(fracao, nivel)`, `definir_contaminacao(fracao,
faixa)`, `definir_arma(nome, no_pente, reserva)`,
`definir_interacao(texto, combate := false)` — e o atalho completo:

```gdscript
# gameplay, depois de _hud.montar() e de criar _jog (1 linha):
_hud.ligar_sistemas(_jog)
```

`ligar_sistemas(estado_jogador)` conecta `saude`
(ferimento_mudou/dano_recebido/curado), `radiacao`
(nivel_mudou/faixa_mudou — o handler só age quando o % inteiro ou a
faixa mudam, então o tick de exposição não gera texto por frame) e
`inventario` (arma_trocada/disparou/sem_municao/recarga_*/item_mudou
de munição/mascara_mudou), sincroniza uma vez e depois é só evento.
Religar desconecta o estado anterior sem duplicar conexão.
Limite honesto: a regeneração lenta da saúde não emite sinal
(`sistemas/saude.gd`), então a barrinha acompanha no próximo evento
(dano/cura/mudança de ferimento) — nunca por polling. As marcas
`[machucado]` anexadas ao objetivo no gameplay podem sair quando
`ligar_sistemas` entrar (duplicariam a informação); não foram
tocadas aqui por posse.

## Telegraph sincronizado (0,45s) + expressões

Achado da frente: o gameplay **nunca chamava**
`definir_estado_contaminado` — o corpo do contaminado só recebia
`velocidade_visual`/`sentado`, então o telegraph existia mas não
disparava no jogo. Correção dentro da posse: o corpo se liga
sozinho aos sinais do nó pai quando ele é um `contaminado_no`
(`estado_mudou`, `ataque_iniciado`, `neutralizado`, `recuou_ferido`;
pai sem esses sinais = nada acontece, Marley/família/Marta
intactos). **Zero linhas de integração.**

- `ataque_iniciado` → `iniciar_ataque_contaminado()`: zera o relógio
  no mesmo frame em que a IA começa os 0,45s
  (`TELEGRAPH_ATAQUE_S`, mesmo tempo de `contaminado_ia._atacar`;
  golpe `GOLPE_ATAQUE_S = 0,22`). O encolhe/braço levantado chega no
  auge exatamente quando o dano cai.
- Contrato anti-dessincronia: repetir
  `definir_estado_contaminado("atacar", …)` (polling por frame de
  uma integração futura) **não** reinicia o telegraph — só a
  transição pra "atacar" ou o sinal reiniciam.
- Leitura: `fase_ataque()` (""|telegraph|golpe|cooldown) e
  `progresso_telegraph()` (0..1) pra áudio/HUD/testes.
- Expressão por estado, só na transição: repouso/patrulha
  contaminado 0,55; suspeita/investigar/buscar/perder_alvo
  contaminado 0,8; perseguir raiva 0,85; atacar raiva 1,0;
  recuar_ferido sofrimento (e careta+impacto imediatos no sinal
  `recuou_ferido`); fugindo medo; neutralizado sofrimento breve.
  O diretor continua podendo mandar `definir_expressao` entre
  transições — o estado seguinte retoma.

## LOD de animação de NPC distante

A pose procedural é o custo por NPC; agora ela amostra por taxa,
com o delta acumulado (velocidade do movimento idêntica, só a taxa
da pose muda):

- Explícito: `definir_lod_animacao("perto"|"medio"|"longe"|"")`
  (toda frame / 30Hz / 15Hz / automático) ou
  `definir_taxa_animacao(hz)`.
- Automático: malha `longe` → pose a 20Hz (quem já troca LOD de
  malha ganha junto); contaminado/sobrevivente por distância à
  câmera (>32m = 15Hz, 18–32m = 30Hz, perto = taxa cheia), medindo
  a cada ~0,3s dessincronizado por instância, sem alocação. Marley
  e elenco de cutscene (perfis marley/familia/kaick/vizinha) nunca
  entram no automático por distância.
- Taxa cheia forçada onde a leitura importa: telegraph/golpe e
  perseguição do contaminado, animação do diretor, escalada, fala
  e impacto assentando. Telegraph nunca espera o LOD.

## Testes headless (Godot 4.3, harness temporário fora do repo)

- HUD/sistemas: **24/24** — painel some limpo; dano→Machucado/barra
  70%/pulso; grave→Ferido; cura some; exposto/máscara/crítico/limpo;
  pistola 0/0 → reserva por `item_mudou` → recarregando → 8/4 →
  disparo 7/4 → faca; interação de combate; legenda entra/sai
  intacta; HUD dorme assentada; religar sem duplicar e sem ouvir o
  estado antigo.
- Personagem: **19/19** — constantes 0,45/0,22; corpo liga no pai
  IA; estado/expressão via sinal; telegraph começa no sinal, meio
  ~0,55 aos 0,25s, polling não reinicia, golpe após 0,45s;
  recuar/neutralizado; LOD longe medido **15 poses/s** com tempo
  total ~1s, perto 30/30, telegraph 20/20 em LOD longe; auto-LOD
  45m = 15Hz e 10m = taxa cheia.
- Menu: **17/17** — corrompido sem Continuar; sem save Novo+Opções
  e painel de opções abre; com save Continuar + resumo; Novo abre
  confirmação sem apagar, Voltar preserva, confirmar apaga.
  Capturas Xvfb (960×540, qualidade Baixa sob contenção de CPU das
  outras frentes): menu sem progresso, com Continuar+resumo,
  confirmação de apagar e HUD de sistemas — conferidas visualmente,
  farol/feixe presentes nas três do menu.

## Limites honestos

- `ligar_sistemas` ainda precisa da 1 linha no gameplay (posse de
  outra frente); até lá o painel só aparece via setters diretos.
- Sincronia telegraph é de relógio (mesmo frame do sinal, mesmos
  0,45s); a fase render×física pode deslocar a pose até 1 frame do
  dano — imperceptível, mas não é trava de frame.
- LOD automático por distância usa a câmera do viewport; em
  cutscene com câmera longe de um contaminado/sobrevivente ele
  amostra a 15–30Hz (fala/animação do diretor forçam taxa cheia).

## Acessibilidade: legenda, dificuldade na pausa, feedback — Frente AC

Posse: `scripts/hud.gd`, `scripts/configuracoes.gd`, este doc.
Nada publicado. Painel de pausa é do gameplay e Opções é do menu:
o seletor nasce pronto na HUD e a integração são as linhas exatas
no fim desta seção.

### Config (formato intacto)

- Campos novos **opcionais** no JSON de opções (versão continua 1):
  `legenda_tamanho` (0 Pequena, 1 Normal=padrão, 2 Grande),
  `legenda_fundo` (bool, padrão ligado), `vibracao` (bool, padrão
  ligada). Arquivo antigo sem eles carrega com os padrões; tipo
  errado cai no padrão (`core/validacao.gd`); migração do
  ConfigFile legado idem.
- Setters `definir_dificuldade(nivel)`,
  `definir_legenda(tamanho, fundo)`, `definir_vibracao(ligada)`:
  clamp, **repetido é no-op** (nem salva nem emite), persiste via
  `core/salvamento.gd` e emite `dificuldade_mudou` /
  `legenda_mudou` / `vibracao_mudou` (também no barramento
  `Config.eventos`). Atribuir a variável direto (menu atual)
  continua valendo, só não emite.

### Legenda acessível

- Fonte 24/29/35 (Pequena/Normal/Grande; Normal é a de sempre),
  fundo ligado = painel escuro de sempre, desligado = painel
  transparente + contorno 10px (legível sobre rua/céu claro).
- A HUD lê `Config.legenda_*` no `montar()` e ouve
  `Config.legenda_mudou` (busca dinâmica do autoload, sem
  referenciar o identificador — `hud.gd` segue carregando em
  harness `--script`): trocar aplica **na hora, sem reiniciar**,
  com relayout (o botão de interação sobe acima da legenda maior).
- Medido em 1280×720 com fala longa sintética (~260 caracteres,
  bem maior que a maior fala real): nos 3 tamanhos × fundo
  ligado/desligado o painel fica dentro da tela (Grande: 943×314,
  y 388–702) e **não cobre** o botão de interação.
- Bônus da frente: painel do objetivo nascia esticado (altura
  mínima do texto com autowrap explodia: 1006px pra uma linha) até
  o próximo relayout; agora nasce no tamanho certo (378×54).

### Painel de opções reutilizável (pausa/menu)

`hud.criar_painel_acessibilidade(incluir_dificuldade := true,
incluir_legenda := true, dificuldade_runtime := false)` devolve um
`VBoxContainer` (`PROCESS_MODE_ALWAYS`, funciona pausado):

- Dificuldade: Fácil/Normal/Difícil, botões de 64px de altura
  (≈42pt no iPhone 13 horizontal), selecionado âmbar com borda
  grossa, foco borda clara grossa. Trocar persiste via
  `Config.definir_dificuldade` e emite `hud.dificuldade_mudou`.
  Nota honesta sob o seletor: sem a linha de runtime abaixo,
  "Salvo · vale no próximo checkpoint."; com ela, passar
  `dificuldade_runtime = true` e a nota vira "Vale já e fica
  salvo." — não passar `true` sem a linha ligada.
- Legenda: Pequena/Normal/Grande + "Fundo da legenda:
  ligado/desligado" + "Vibração de dano: ligada/desligada",
  aplicados/persistidos na hora, sinais
  `opcoes_legenda_mudou`/`vibracao_mudou`.
- Vários painéis coexistem sincronizados (seleção reflete troca
  feita em outro painel ou direto no Config); painel liberado é
  podado na sincronização. Só evento: nenhum polling, nenhuma
  alocação por frame; chamadas repetidas são no-op.

### Feedback contido + toque/foco

- Pulso do painel de status (já existia no dano) agora também na
  piora de faixa pra contaminado/crítico; tick de % na mesma faixa
  não pulsa. Fundo do painel um pouco mais opaco (0,55) pra ler
  sobre rua clara; pulso ~0,45s, sem vinheta nova.
- Vibração curta (60ms) **só** em transição pra ferido
  grave/crítico ou contaminação crítica — dano comum não vibra.
  Desligável no painel de opções (`Config.vibracao`).
- Pausa 76×64 → **84×72** (≈55×47pt); interagir segue 248×88.
  Foco/hover/pressionado definidos em pausa, interagir e
  seletores (borda clara grossa no foco, âmbar no pressionado).

### Integração fora da posse (linhas exatas)

Pausa do gameplay (`scripts/gameplay.gd`, `_montar_pausa`): trocar
`_pausa.position = Vector2(-240, -300)` /
`_pausa.custom_minimum_size = Vector2(480, 600)` por
`Vector2(-240, -324)` / `Vector2(480, 648)` (medido: lista mínima
532 + margens, painel 36–684 em 720p) e, logo após
`lista.add_child(_pausa_aviso)`, inserir:

```gdscript
	lista.add_child(_hud.criar_painel_acessibilidade(true, false))
```

Só isso já persiste e vale no próximo checkpoint/continuar (a
nota da UI diz exatamente isso). Pra valer **em runtime** na hora
(jogador + contaminados vivos; `ia` é o `contaminado_ia.gd`, que
já suporta `definir_dificuldade`), em `_ligar_sistemas`, logo após
`_jog.aplicar_dificuldade(_dificuldade_atual())`, inserir:

```gdscript
	Config.dificuldade_mudou.connect(func(nivel: int) -> void:
		_jog.aplicar_dificuldade(nivel)
		for no: Node in _contaminados:
			no.get("ia").definir_dificuldade(nivel))
```

e trocar a linha da pausa pra
`_hud.criar_painel_acessibilidade(true, false, true)`.

Opções do menu (`scripts/main_menu.gd`): o painel atual já está
no limite de altura em 720p — **não** só encaixar o painel de
legenda (256px) ou estoura a tela. Recomendado: lista das Opções
dentro de `ScrollContainer` (painel 600×660, posição
`Vector2(-300, -330)`) e então, antes do botão Voltar:

```gdscript
const HudScript := preload("res://scripts/hud.gd")  # topo do arquivo
	# dentro da montagem das Opções, antes do Voltar:
	var hud_opcoes: CanvasLayer = HudScript.new()
	add_child(hud_opcoes)
	lista.add_child(hud_opcoes.criar_painel_acessibilidade(false, true))
```

(`add_child` mantém a instância viva pros callables dos botões;
sem `montar()`, ela não desenha nada.) Trocar a legenda no menu
persiste e a HUD do gameplay lê no `montar()` — sem reiniciar o
app. Opcional: trocar o `OptionButton` de dificuldade do menu por
`Config.definir_dificuldade(i)` no `item_selected` pra emitir o
sinal também dali.

### Testes (Godot 4.3 headless, harness temporário fora do repo)

- **55/55 PASS, 0 SCRIPT ERROR**: padrões/persistência/recarga das
  opções novas; setters emitem 1× e repetido é no-op; arquivo
  antigo sem campos novos e tipos errados caem nos padrões;
  migração legado; HUD lê Config no montar e aplica troca sem
  reiniciar; legenda nos 3 tamanhos × fundo dentro de 1280×720
  sem cobrir interação, fonte conferida; fundo desligado =
  transparente + contorno; seletor da pausa troca/persiste/emite/
  seleciona, nota honesta nas duas variantes; painel completo
  (legenda/fundo/vibração) aplica e persiste; toast aparece;
  pausa 84×72 com foco; dano comum não vibra, transição grave
  vibra 1×, pulso só na piora de faixa; HUD dorme assentada.
- Capturas Xvfb 1280×720 em `~/workspace/frente-ac-capturas/`:
  legenda Grande com/sem fundo sobre fundo claro, Pequena, pausa
  simulada com seletor (Normal selecionado, nota visível) e
  painel de opções de acessibilidade — conferidas visualmente.

### Limites honestos

- Seletor na pausa e legenda nas Opções só aparecem depois das
  linhas de integração acima (posse de outras frentes); até lá o
  mecanismo está pronto e testado, mas o jogador não alcança.
- Sem a linha de runtime, dificuldade trocada na pausa vale no
  próximo checkpoint/continuar — a nota da UI diz isso.
- Toque e vibração reais só no aparelho (iPhone 13): tamanhos em
  pt são estimativa pela escala do canvas; `vibrate_handheld` sem
  suporte é no-op do motor.

## Opções do menu roláveis + acessibilidade — Frente AL

Posse: `scripts/main_menu.gd`, este doc. Nada publicado. A
recomendação da Frente AC (ScrollContainer + painel 600×660) foi
aplicada, com uma troca deliberada: **seletores próprios chamando
Config**, não `hud.criar_painel_acessibilidade`. Motivo medido:
instância da HUD sem `montar()` roda `_process`/`_unhandled_input`
sobre nós nulos (SCRIPT ERROR por frame em `hud.gd:702`, analógico
nulo no toque) — reutilizar exigiria desligar process/input antes
do `add_child`, frágil. Os seletores do menu seguem o mesmo padrão
visual do painel da pausa (64px de altura, selecionado âmbar com
borda grossa, foco borda clara grossa) e escrevem pelas APIs
existentes: `Config.definir_dificuldade/definir_legenda/
definir_vibracao` (persistem + emitem sinal) e, pra
sensibilidade/volume/qualidade, os campos + `Config.salvar()`
(com `aplicar_volume()`/`aplicar_qualidade()` na hora, como antes).

### Painel

- **Preguiçoso**: nada de Opções existe até o primeiro toque no
  botão; depois o painel é reutilizado e sincronizado com o Config
  vigente a cada abertura (sem reconstruir, sem reescrever opção).
  Menu principal continua limpo: título + Continuar/Novo/Opções
  (+ resumo com save), foco inicial no Continuar ou no Novo jogo.
- **600×660 centrado** (em 1280×720: x 340–940, y 30–690, 30px de
  respiro em cima/embaixo). Título + dica "role para ver tudo" e
  **Voltar fixos fora da rolagem** — voltar alcançável sem rolar
  até o fim. Lista de 516px de largura (respiro pra barra de
  rolagem não cobrir os controles), ~1250px de altura em área
  visível de 470px: rola de verdade, com barra visível.
- Ao abrir, título/botões somem atrás do painel (nada focável ou
  clicável escondido; a praça continua visível em volta), foco no
  primeiro controle e rolagem no topo. Voltar (botão ou
  `ui_cancel`) fecha sem perder nada — cada troca já persistiu na
  hora e o fechar salva de novo como garantia — e devolve o foco
  pro botão Opções. `ui_cancel` também fecha a confirmação de
  apagar progresso, como o Voltar dela.
- Sem alocação por frame: nenhum `_process` novo; só eventos de
  controle. Contagem de nós estável por 30 frames com painel
  aberto (teste).

### Conteúdo, na ordem

1. **Sensibilidade da câmera** e **Volume**: slider de 56px de
   altura com valor em % ao lado; volume responde na hora
   (violino/vento), sensibilidade idem no gameplay.
2. **Dificuldade** Fácil/Normal/Difícil + descrição curta do
   efeito real espelhando `sistemas/dificuldade.gd` (ex.: Difícil
   = dano 1,45×, percepção maior, radiação 1,5×, munição 0,65×,
   cura mais fraca; Normal = tudo 1,0×), com a nota "vale ao
   iniciar ou continuar". Se a tabela mudar, `DESC_DIFICULDADE`
   no menu muda junto.
3. **Qualidade gráfica** Baixa/Média/Alta/Automática + descrição
   honesta espelhando `configuracoes.gd` (escala 3D 65/85/100%,
   sombra/glow/partículas/vegetação, Automática 55–100% mirando
   60 fps, interface nunca reduzida). Aplica no menu na hora.
   `DESC_QUALIDADE` idem: mudou a tabela, muda a descrição.
4. **Acessibilidade — Legenda** Pequena/Normal/Grande + "Fundo da
   legenda: ligado/desligado", com **prévia viva** ("Marley ·
   Precisamos chegar ao farol.") na mesma fonte por tamanho
   (24/29/35), mesmo fundo escuro ou contorno 10px sem fundo da
   HUD — o que a prévia mostra é o que a legenda do jogo mostra.
   A HUD do gameplay lê no `montar()` e ouve `legenda_mudou`:
   sem reiniciar o app.
5. **Vibração de dano: ligada/desligada** + descrição de quando
   vibra (só ferimento grave/contaminação crítica). Ligar dá uma
   vibração curta de confirmação (60ms, a mesma do alerta).

Armadilha registrada: descrição com `Label` + autowrap explode a
altura mínima (medido: lista de 1784px, botões esticados pra
81px). Descrições e prévia usam `RichTextLabel` com
`fit_content`, como a HUD já fazia.

### Testes (Godot 4.3 headless, harness temporário fora do repo)

- **61/61 PASS, 0 SCRIPT ERROR** (Config redirecionado pra arquivo
  de teste; progresso real guardado/restaurado, principal +
  backup): menu limpo sem/com save e foco inicial certo; painel
  inexistente antes de abrir; painel 600×660 inteiro em 1280×720;
  lista 516×1250 rolável em área de 470px, último item e sua
  descrição alcançáveis no fim, Voltar fixo visível rolado;
  alturas de toque 56–64px exatas; trocar dificuldade/qualidade/
  legenda/fundo/vibração/sensibilidade/volume aplica e reflete
  nas descrições/prévia (fonte 35 e contorno 10 no pior caso);
  **tudo persiste e recarrega** numa instância nova do Config
  lendo do disco; voltar e `ui_cancel` sem perder, foco devolvido;
  reabrir reusa o painel, volta ao topo e reflete os valores;
  nós estáveis por 30 frames.
- Capturas Xvfb 1280×720 em `~/workspace/frente-al-capturas/`:
  menu limpo, opções no topo, meio (qualidade Automática +
  acessibilidade), fim rolado (legenda Grande sem fundo, prévia,
  vibração) e Difícil + Baixa selecionados — conferidas
  visualmente, farol/feixe presentes e nada cortado em 720p.

### Limites honestos

- Rolagem por arraste sobre slider/botão e tamanhos em pt só se
  confirmam no aparelho (iPhone 13); aqui a rolagem foi provada
  programaticamente e nas capturas. Se o arraste brigar com o
  slider no toque real, o ajuste é no `ScrollContainer`/slider,
  sem mexer no conteúdo.
- Dificuldade trocada no menu vale ao iniciar/continuar (o
  gameplay lê `Config.dificuldade` na montagem); a descrição diz
  isso. Runtime durante a partida continua dependendo da linha
  de integração da Frente AC no gameplay.
- A prévia da legenda é sobre o painel escuro das Opções; sem
  fundo, sobre rua/céu claros quem garante leitura é o contorno
  (provado nas capturas da Frente AC sobre fundo claro).

## Pré-aquecimento CC0 + carregamento honesto — Frente AT

Posse: só `scripts/main_menu.gd` (+ esta seção). Contexto (Frente
AO): menu não constrói o mundo (quente 0,33s), gameplay quente
2,0s, frio congela na 1ª abertura (áudio + CC0 0,70s + mundo/
personagens) e o `change_scene` era síncrono sem nenhum retorno
visual do toque.

### Pré-aquecimento escalonado

- Enquanto o jogador está no menu (inclusive com Opções abertas),
  os 19 templates CC0 parseiam um a um via
  `Construtor.cc0_aquecer([chave])`: atraso inicial de 0,9s (menu,
  violino e feixe assentam primeiro), depois 1 passo a cada 0,32s
  no fim do `_process`. Ordem = casa do prólogo primeiro (primeira
  tela do Novo jogo), rua/cap. 1 depois; conclusão em ~7–8s de
  menu. `AQUECER_CC0_CHAVES` espelha `assets/cenario_cc0.json`:
  modelo novo fora da lista só parseia no gameplay como antes;
  chave removida vira 1 aviso do construtor + fallback procedural.
- Passo 0 é só o catálogo (`cc0_stats()` carrega o JSON de ~3,9MB
  sem parsear modelo): separa o maior custo único do primeiro
  template e encerra sem 19 avisos se o catálogo faltar ou já
  estiver todo quente (reabertura do menu).
- **Main thread de propósito**: o cache estático do construtor e a
  compressão ASTC das texturas no iOS não são seguros em outra
  thread, e iniciar o jogo no meio não pode disputar o cache com o
  build do gameplay. Um passo é indivisível (parse de 1 GLB), então
  o escalonamento é por tempo, não por fatia de frame.
- Iniciar antes do fim **não bloqueia nem duplica**: `_saindo` para
  o escalonador, template quente é cache estático compartilhado e o
  gameplay parseia só o que falta (chave quente reaquecida custa
  ~0,04ms no total das 19, medido).
- Só CC0 entrou: o áudio da cidade já pré-aquecia no menu (fila de
  1 som/0,22s) e o corpo humano depende de `opcoes` por personagem/
  LOD que o gameplay já agenda na fila de pré-aquecimento dele —
  adivinhar essas opções no menu aqueceria a malha errada.
- Custo honesto: os templates (malhas + texturas; ASTC no iPhone)
  passam a morar na memória já no menu em vez de só no gameplay —
  é o mesmo conjunto que o build seguraria minutos depois, só
  antecipado. O base64 do catálogo é liberado modelo a modelo
  (`b64_pendente` 19→0), como já acontecia no build.

### Transição "Carregando…"

- Continuar, Novo jogo (direto ou após confirmar apagar) passam
  por `_ir_para_jogo()`: trava todos os botões (menu + confirmação),
  mostra véu discreto (praça escurecida + "Carregando…", **sem
  barra de progresso falsa** — o build síncrono não reporta
  progresso real), espera 2 frames de processo (≥1 frame desenhado
  com o véu) e só então `change_scene_to_file`. Antes, o toque
  parecia ignorado até o gameplay aparecer.
- Duplo toque impossível: `_saindo` fecha botões, Opções,
  `ui_cancel` e o Voltar da confirmação. Confirmação de apagar
  intacta: sem véu e sem apagar antes do "Apagar e recomeçar";
  falha ao apagar continua sem iniciar.
- Véu preguiçoso (nasce na saída): menu assentado não ganha nó
  novo e o escalonador concluído/parado custa só duas comparações
  por frame, sem alocação (lote de 1 chave reutilizado).

### Testes (Godot 4.3 headless, harness temporário fora do repo)

VM compartilhada e disputada por outras frentes durante a medição
(build do menu 1,4–5,2s aqui contra 0,33s quente da AO): tempos
absolutos são teto pessimista, não previsão de iPhone.

- Custos isolados do CC0 nesta VM: catálogo sozinho ~285ms;
  modelo a modelo 6–95ms; total ~1,6s (AO mediu 0,70s no caminho
  dela). O passo do catálogo é o maior engasgo indivisível.
- **30/30 PASS, 0 SCRIPT ERROR** em 3 modos: completo (aquecimento
  conclui no menu em ~8,0s com frame máximo de 423ms no passo do
  catálogo sob disputa e p95 de 86ms nos modelos; assentado
  mediano 16,7ms = teto de 60fps, nós 592→592 em 90 frames; véu
  visível no toque, botões travados, Opções não abre carregando,
  duplo toque ignorado, troca após 2 frames), cedo (sai aos 0,35s
  com 0/19 aquecidos, sem esperar o escalonador; gameplay completa
  19/19 templates, 62 instâncias, 0 falhas) e confirmação (painel
  abre sem véu, progresso intacto ao abrir e ao voltar, apaga só
  ao confirmar, véu + troca em seguida).
- `aquecimento_cc0()` expõe `{catalogo, modelos, total,
  concluido}` pra QA/medição futura sem instrumentar o menu.

### Limites honestos

- O engasgo do passo do catálogo (~285ms nesta VM; no iPhone só o
  aparelho diz) acontece uma vez, ~0,9s depois do menu abrir —
  feixe/violinada podem tropeçar nesse instante. Fatiar o parse do
  JSON exigiria API nova no construtor (fora da posse); se o
  tropeço incomodar no aparelho, as alavancas são atraso/intervalo
  (`AQUECER_CC0_*`) ou essa API.
- Tempo toque→primeiro frame jogável continua dominado pelo build
  do gameplay (fora da posse): o véu só garante retorno imediato e
  honesto, não encurta o build além do CC0 já aquecido. Build frio
  real (1ª abertura, cache de texturas do menu vazio, ASTC) só se
  confirma no iPhone 13.

## HUD: bug WhatsApp ao trocar de cena + ciclo de vida — Frente BA

Posse: `scripts/hud.gd` (+ esta seção). Visual do WhatsApp intacto
(bolhas, rolagem pro fim, legenda AC, toast, painel de sistemas,
pausa de acessibilidade) — a correção é de ciclo de vida.

### Causa (bug da Frente AQ, reproduzido headless)

`adicionar_mensagem_whatsapp` fazia `call_deferred("_rolar_whatsapp")`
e `_rolar_whatsapp` começava com `await get_tree().process_frame`.
Sair/trocar de cena com o WhatsApp aberto retomava o deferred com a
HUD já fora da árvore: `get_tree()` nulo (`Parameter "data.tree" is
null`) + `SCRIPT ERROR: Invalid access to property 'process_frame'
on null instance` em `_rolar_whatsapp`. Guarda só no `get_tree()`
não bastava: `await` numa instância que pode ser liberada é a raiz.

### Correção

- **Rolagem sem await na HUD**: o pedido viaja em lambda que só
  captura `weakref(self)` + geração (deferred → `process_frame`
  one-shot, mesmo tempo de antes: layout da bolha, depois rola).
  Cena liberada no meio = lambda acorda, não acha a HUD, morre em
  silêncio. Geração nova (mensagem seguinte, `fechar_whatsapp`,
  `mostrar_whatsapp`, sair da árvore) invalida pedido velho —
  rajada de mensagens rola uma vez só, pela última. Aplicar confere
  geração + `is_inside_tree()` + `is_instance_valid` da rolagem.
- **`_exit_tree` cancela tudo que é pendente**: invalida a rolagem,
  cancela os timers de fechar sozinho (WhatsApp/notificação/toast),
  mata os tweens de fade/flash assentando a cor no alvo (voltar pra
  árvore não deixa véu preso no meio), zera o analógico no Marley
  (soltar o dedo nunca chega se a HUD sai no meio do toque),
  desconecta viewport/Config/sistemas e dorme o `_process`.
  `_enter_tree` religa tudo, relê o Config vigente e ressincroniza
  os sistemas (o que mudou fora aparece; conexão repetida é no-op).
  Efeito honesto: painel aberto ao sair continua aberto ao voltar,
  sem o timer de fechar sozinho — quem fecha é o gameplay.
- **Nasce dormindo**: `_init` desliga `_process`/`_unhandled_input`
  até o `montar()` (antes, entrar na árvore um frame antes do
  montar era SCRIPT ERROR em nós nulos); `montar()` repetido é
  no-op (não duplica painéis/conexões); `_posicionar` é no-op
  durante a montagem e fora da árvore (status reaplicado no
  `montar` chamava `_posicionar` antes das barras existirem).
- **API antes do `montar()` não quebra**: objetivo/fade/flash/
  letterbox guardam o valor e o montar aplica; legenda/WhatsApp/
  notificação/interação são ignorados até montar (sem guardar, pra
  não bloquear a fala igual depois). O gameplay monta logo após o
  `add_child`, então isto é só rede de segurança.
- **Revisão do resto do arquivo**: todo `get_viewport()`/`get_tree()`
  restante está atrás de `is_inside_tree()`; `create_tween` só
  dentro da árvore (fora, fade/flash assentam já, sem tween
  pendente); `marley` conferido com `is_instance_valid`; vibração
  só dentro da árvore; seletores de acessibilidade já podavam
  botão liberado via `is_instance_valid` (mantido). Repetidos
  no-op novos: `fechar_whatsapp`/`definir_letterbox` assentados não
  acordam a HUD, `animar_fade` pro mesmo alvo não reinicia (flash
  repetido reinicia de propósito: é evento novo), estilos do toast
  cacheados (sem StyleBox novo por aviso). HUD assentada continua
  dormindo (`is_processing() == false` medido).

### Testes (Godot 4.3 headless, harness temporário fora do repo)

- **56/56 PASS, 0 SCRIPT ERROR**: WhatsApp abrir/bolhas (minha à
  direita)/rolagem até o fim (`scroll+page == max`)/fechar, legenda
  formato WhatsApp abre e legenda comum fecha, notificação expira,
  liberar cena no meio da rolagem em 4 modos (`queue_free` do pai,
  `free()` imediato, remove/readd rolando de novo, fechar com
  rolagem pendente), legenda 3 tamanhos (fontes 24/29/35) + fundo
  ligado/desligado + repetido no-op, toast sucesso/erro/expira,
  painel de sistemas por sinal + some/volta no letterbox +
  desconecta fora da árvore e ressincroniza ao voltar, painel de
  acessibilidade (8 botões) persistindo no Config real (valores da
  VM salvos e restaurados) + Config não chama HUD fora da árvore e
  é relido ao voltar, analógico zerado ao sair, tween assentado e
  sem referência vazada, timer cancelado ao sair, HUD assentada
  dormindo e repetidos sem acordar, API pré-montar e montar
  repetido. Os dois harnesses de reprodução do bug (que antes
  imprimiam o SCRIPT ERROR) rodam limpos depois da correção.
- Nota: `--script` carrega o autoload Config nesta versão — harness
  de HUD lê/persiste o Config real da VM; salvar e restaurar os
  valores ao testar o painel de acessibilidade.

## Pré-aquecimento CC0: eletro novos — Frente BH (2026-12-17)

Posse: `scripts/main_menu.gd` + esta nota. Nada publicado. Catálogo
CC0 cresceu 19 → 45 modelos (Frente BG, tabela/uso sugerido em
`docs/cenario.md`); a lista `AQUECER_CC0_CHAVES` do menu ganhou só
os eletro/objetos do prólogo e do início do cap. 1 que a integração
do mundo vai usar, inseridos na ordem da casa (não no fim):

- **Sala**: `ventilador_teto`, `ventilador_coluna`, `ar_split`,
  `relogio_parede` (após sofá/TV).
- **Cozinha**: `geladeira`, `microondas`, `botijao_gas` (após o
  fogão; botijão ao lado dele).
- **Fecha a casa / abre o cap. 1**: `comida_enlatada` (despensa/
  prateleira do mercado), antes dos props de rua/praça.

Lista final: **27 chaves** (19 originais + 8 novas), sem
duplicatas, todas conferidas no catálogo. As outras **18 chaves**
do catálogo (máquina de lavar, condensadora, parabólica, poste,
barreira, gerador, galões, dressing de rua/obra etc.) ficam fora
de propósito: parseiam no 1º uso no gameplay, sem quebra, como a
BG documentou. Se a integração puser alguma delas na primeira
tela, ela entra aqui na posição da casa/rua correspondente.

Tempo: agenda teórica 0,9s de atraso + 27 passos a cada 0,32s =
**~9,5s de menu** até concluir (antes ~7s com 19) — dentro do
razoável, sem precisar priorizar corte; atraso/intervalo da AT
intactos. Iniciar antes continua livre: `_saindo` para o
escalonador, template quente é cache estático e o gameplay parseia
só o que falta/usa.

Correção junto: o atalho de "já está tudo quente" no passo do
catálogo comparava `templates >= tamanho da lista` — com catálogo
(45) maior que a lista (27), templates quentes de chaves fora da
lista encerrariam o aquecimento com chave da lista fria. Agora
compara com o tamanho do catálogo; fora isso, chave quente no
passo custa ~0 como antes.

### Testes (Godot 4.3 headless, cópia isolada, VM disputada)

Load ~7,5 com ~10 processos Godot de outras frentes durante a
medição (boot do menu 2,1–2,7s aqui contra 0,33s quente da AO):
tempo de parede é teto pessimista, o relógio interno do menu é a
agenda real.

- **Completo 21/21, 0 SCRIPT ERROR**: 27 chaves sem duplicata e
  todas no catálogo de 45, 8 novas antes da rua; aquecimento
  conclui com **9,88s de tempo de menu** (12,69s de parede nesta
  VM), frame máximo 490ms no passo do catálogo (JSON de 7,8MB,
  o maior custo indivisível, como na AT), frames dos passos de
  modelo 8–73ms, p95 49ms, mediano 17ms; `cc0_stats` templates
  27/45 e `b64_pendente` 18 (só a lista aqueceu), 0 falhas; menu
  assentado 596 → 596 nós em 60 frames.
- **Sair cedo 19/19, 0 SCRIPT ERROR**: saiu com 3/27 aquecidos,
  véu "Carregando…" visível no mesmo frame e botões travados,
  troca de cena concluída sem esperar o escalonador (19,2s de
  parede = build síncrono do gameplay nesta VM, não espera de
  aquecimento); gameplay parseou o que usa (20 templates, 62
  instâncias, 0 falhas — as chaves novas ainda não estão
  colocadas no mundo, integração é de outra frente).
- `progresso.json` preservado (md5 idêntico antes/depois).

Limites honestos: engasgo do passo do catálogo cresceu com o JSON
(3,9 → 7,8MB); no iPhone 13 só o aparelho diz se tropeça no
feixe/violino ~0,9s após abrir. Templates das 8 chaves novas
passam a morar na memória já no menu (mesmo conjunto que o build
seguraria depois, só antecipado; ASTC no iOS como os demais).

## Pausa sobrevivência legível — Frente BT (2026-12-17)

Posse: `scripts/hud.gd` + esta nota. Nada publicado; gameplay não
tocado. A grade que o gameplay monta hoje na pausa (`Nome (n)` +
`✓`, fome/sede só em texto no aviso) continua funcionando — o que
segue é o componente reutilizável pronto pra substituí-la, mais
melhorias no que a HUD já controla.

### Painel novo (API pronta, falta a linha no gameplay)

- `criar_painel_sobrevivencia() -> VBoxContainer` — título, barras
  finas de **saúde/fome/sede/contaminação** com número à direita
  (alerta avermelha barra E número: <25 nas necessidades, ≥60 na
  contaminação) e grade 2×3 de cartões **207×120** (≈79pt de
  altura no iPhone 13 horizontal) nos 424px úteis da pausa
  rolável. Cada cartão: chip com ícone textual simples sem emoji
  (✚ ▬ ● ≈ ▬+ ✚+, glifos conferidos na captura, sem tofu), nome,
  contagem `×n`, efeito/tempo ("Cura e limpa · 12s", "Mata a
  fome · 45s", "Hidrata · 20s", "Estanca o sangue", "Pano +
  álcool → 2", "Completa com álcool") e, desabilitado, o **motivo
  escrito no cartão** em vermelho claro com o conteúdo esmaecido
  a 0,62 (legível, não some) — não precisa tocar pra descobrir.
  Foco/hover/pressionado nos mesmos estilos dos seletores de
  acessibilidade; `PROCESS_MODE_ALWAYS` como o painel da AC.
- Toque emite `sobrevivencia_pressionado(id)` com os ids que o
  gameplay já usa (`kit_medico`, `bandagem`, `comida`, `agua`,
  `fabricar_bandagem`, `fabricar_kit`). A HUD não usa/fabrica
  nada: quem decide é o gameplay.
- `atualizar_painel_sobrevivencia(dados)` — chaves opcionais
  `saude/fome/sede/contaminacao` (0..100), `itens {id:
  {quantidade, disponivel, motivo}}` e `aviso` (linha de resultado
  sob a grade, altura reservada pra grade não pular). Chave
  ausente mantém o anterior; `disponivel` ausente = quantidade
  > 0; motivo ausente num desabilitado vira "Nada na mochila." /
  "Faltam ingredientes." — nunca silêncio. Estado normalizado em
  balde inteiro: **repetido idêntico é no-op total** (nenhum nó
  tocado, provado com sentinela), sem polling e sem alocação por
  frame — chamar ao abrir a pausa e depois de cada uso/fabricação.
  Painel criado depois nasce no último estado; painel liberado é
  podado na próxima atualização.
- `motivo_falta(falta)` estático: `{pano: 1, alcool: 2}` →
  "Falta pano ×1 e álcool ×2." (formato do `falta` de
  `inventario.receitas()`/`fabricar()`).

Integração (3 pontos no gameplay, quando a frente dele rodar):
trocar `_montar_pausa_sobrevivencia(lista)` por
`lista.add_child(_hud.criar_painel_sobrevivencia())` +
`_hud.sobrevivencia_pressionado.connect(_ao_botao_sobrevivencia)`;
em `_atualizar_pausa_sobrevivencia`/`_alternar_pausa`, montar o
`dados` de `_jog.saude.fracao()*100`, `_jog.fome()`, `_jog.sede()`,
`_jog.radiacao.nivel()`, `_jog.inventario.quantidade(id)` e
`pode_fabricar` + `motivo_falta` da receita; em
`_ao_botao_sobrevivencia`, o texto de resultado vai no `aviso`.
Sem `_jog` (prólogo): `itens` todos `disponivel: false` com motivo
"Disponível depois do prólogo." — hoje esse motivo só aparece
depois do toque.

### Melhorias no que a HUD já controla (valem já, sem integração)

- **Painel de sistemas com número**: "Ferido · 62%",
  "Contaminado · 48%" (antes só o nome + barrinha pra estimar).
- **Toast não cobre o objetivo**: com objetivo na tela, o aviso
  desce pra baixo dele (antes o painel central de 640px passava
  por cima do texto à esquerda — visto na captura 03).
- **Toast repetido é no-op**: mesmo texto/sucesso já na tela só
  renova o prazo, sem relayout nem piscar.
- Legenda acessível (AC) e foco/toque dos botões já estavam no
  padrão; nada mudou aí. Nota: a pausa do gameplay chama
  `criar_painel_acessibilidade(true, false, true)` — legenda/
  vibração só nas Opções do menu; incluir na pausa é trocar o
  segundo argumento pra `true` (custa altura de rolagem).

### Limite honesto de altura

A seção de sobrevivência mede **657px** (título + 4 barras +
grade 3×120 + aviso de 2 linhas) contra 592px de dobra da pausa
em 720p: ela rola ~65px pra ver o aviso inteiro, e na pausa
completa continua abaixo de Continuar/Salvar/Dificuldade como
hoje. Encurtar exigiria cartão menor (toque pior) ou tirar
efeito/motivo (legibilidade pior) — ficou o toque e a leitura.

### Testes (Godot 4.3, harness temporário fora do repo)

- **Headless 21/21, 0 SCRIPT ERROR/ERROR**: cartões
  habilitado/desabilitado por quantidade e por `disponivel`,
  contagem `×0`, motivos padrão e de falta, 4 barras em balde
  inteiro, toque ≥88px (120), sinal com id, repetido idêntico
  no-op (sentinela intacta), atualização parcial mantendo o
  resto, painel novo sincronizado, atualizar após liberar painel,
  `motivo_falta` vazio/composto, status com %, toast repetido
  sem relayout.
- **Capturas Xvfb 1280×720** (`~/workspace/frente-bt-capturas/`,
  réplica fiel da pausa 480×648/424 úteis, `--rendering-driver
  opengl3` — sem ele o Xvfb desta VM segfaulta): `01_pausa_topo`
  (dificuldade runtime + barras já na primeira dobra),
  `02_pausa_sobrevivencia` (barras/cartões/motivos/aviso),
  `03_hud_status_legenda_toast` (status com %, legenda Grande,
  toast abaixo do objetivo). 0 SCRIPT ERROR. Fundo liso de
  propósito: é leitura de UI, não cena.

## Sombra do menu por qualidade — Frente BZ (2026-12-17)

Posse: `scripts/main_menu.gd` + esta nota. Nada publicado;
otimização/visual/gameplay/mundo/configurações não tocados. Menu
limpo, atmosfera do perfil Z, pré-aquecimento CC0 e Opções da AL
intactos (só a descrição da Média virou "sombra reduzida").

Achado da BP confirmado na cena atual: o menu não instancia a
otimização do gameplay, então distância/atlas do Config sozinhos
não tiravam caster nenhum do passe — Média pagava a mesma sombra
da Alta. Correção local e leve, sem otimização inteira:

- **Catálogo 1× no `_ready`** (`_catalogar_sombra_menu`, depois de
  `_desligar_sombras_distantes`): 168 casters com base, maior
  dimensão da AABB e distância à câmera base. Quem não projeta na
  base nem entra; Alta restaura a base, nunca inventa sombra.
- **Baixa**: nenhum passe de sombra — sol e spot do farol
  desligados (casters na base, sem passe não custam).
- **Média**: sol curto (46m, contra 55m genéricos do Config — a
  câmera é fixa e praça/farol estão a ~15–48m), atlas 1024, spot
  do farol sem sombra (cones/pool/alcance 58m intactos) e fora do
  passe o detalhe (<1,4m, mesmo corte da Média na otimização:
  pássaros, cones, pés da placa…), o médio distante (1,4–2,6m a
  >38m), partícula/Label3D e alpha de verdade. Alpha-scissor
  (copa das árvores) continua projetando — é a sombra que se vê
  na praça. Restam 111/168 casters.
- **Alta**: como hoje — base restaurada, 70m, atlas 2048, sombra
  do spot ligada. Atlas espelha `SOMBRA_ATLAS` do Config
  ([1024, 1024, 2048]); mudou lá, muda `SOMBRA_MENU_ATLAS` junto.
- **Reaplica na hora**: sinal `qualidade_mudou`, chamada direta no
  `_ready` e nas Opções (Média → Automática com efetivo Média não
  emite pelo dedup do Config, mas o aplicar repunha os 55m — o
  seletor reaplica direto) e um deferred no boot cobrindo o
  `aplicar_qualidade` adiado do Config. Automática chega resolvida
  (`nivel_atual`). Só na troca: nenhum trabalho nem alocação por
  frame; nós estáveis (592) em todos os níveis. `sombra_menu()`
  expõe nível/casters/sol/spot pra QA.

### Medição antes/depois (cópia isolada, HOME fora de /tmp)

Estimador igual ao de `docs/ferramentas/medicao.gd`, câmera do
menu, sequência Alta → Média → Baixa → Alta → Média. Os absolutos
da BP (376 draws/148 sombra) eram de uma cena anterior; hoje são
285/105 — a igualdade Alta = Média reproduziu, e é ela que some:

| nível | draws est. antes → depois | sombra est. antes → depois | tris sombra depois |
|---|---|---|---|
| Alta | 285 → 285 | 105 → 105 | 36.150 |
| Média | 285 → 285 | **105 → 69 (−34%)** | 33.722 (−6,7%) |
| Baixa | 247 → 247 | 0 → 0 | 0 |

Draw do passe principal não muda na Média (o alívio é o passe de
sombra + atlas metade + spot sem passe); tris de sombra caem
pouco porque quem domina é estrutura, que continua projetando.
Volta pra Alta restaura 105 e Média de novo 69, sem resíduo.

Xvfb/opengl3 960×540 (llvmpipe, VM disputada — não é o iPhone),
depois: draws reais Alta 702–716, **Média 477**, Baixa 322;
sombra estimada 121/80–81/0 no frustum dessa resolução;
primitivas ~195k/163k/99k. Capturas conferidas: Média mantém
sombra de árvore/pergolado/farol na praça e o feixe; Baixa é o
menu sem sombra e com fog mais denso, como já era. Troca pelas
Opções (painel aberto, como o jogador) em 1 → 3 → 2 → 0 → 1 com
estados certos em cada passo, inclusive o dedup Média →
Automática (46m/111 casters mantidos). Boot do menu headless
(240 frames) e harness inteiro: **0 SCRIPT ERROR** (o
`Parameter "m" is null` do renderer dummy headless já existia no
antes; no Xvfb não aparece).

Limite honesto: na Média somem sombras de detalhe/pássaro e de
peça média distante, e o mapa de sombra cobre a praça, não o
fundo — ganho real de banda/calor só o iPhone 13 confirma.
