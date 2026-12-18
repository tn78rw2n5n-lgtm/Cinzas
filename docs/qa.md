# QA playthrough + bugs — Frente Q (Operação Marley, 2026-12-17)

Playthrough headless completo e caça a regressões das frentes E–P.
Harness novo e permanente: `docs/ferramentas/qa_playthrough.gd`
(+ `.tscn`, padrão da medição — fora do runtime do jogo). Ele
instancia menu/gameplay de verdade, dirige por teleporte + interação
real (`_atualizar_interacao`/`_interagir`, botões reais da pausa e
do menu) e passos manuais de `_process`, conferindo etapa, controle,
inventário, UI e save a cada marco. Critério: exit 0 **e** zero
`SCRIPT ERROR` no log (o renderer dummy do headless cospe
`Parameter "m" is null`, que não é erro de script).

## Como rodar

```sh
G=~/workspace/.tools/Godot_v4.3-stable_linux.x86_64
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=menu
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=audio
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=ajudar --prologo=inteiro
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=playthrough --escolha=recusar --prologo=pular
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=restore
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=morte
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn -- --cenario=reinicio
# troca de cena real do menu (quem encerra é o --quit-after):
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn --quit-after 900 -- --cenario=continuar
$G --headless --path . res://docs/ferramentas/qa_playthrough.tscn --quit-after 900 -- --cenario=novo
```

**Atenção:** o harness mexe em `user://progresso.json` (apaga/cria
checkpoint). Quem rodar com um save que importa preserva/restaura o
arquivo por fora. `morte`/`reinicio` usam marcador em `user://`
porque `reload_current_scene` recarrega a cena do harness; a fase 2
instancia o gameplay e confere o que o reload restauraria no jogo.

Cobertura: menu sem/com save (Continuar/Novo/Opções/confirmação),
qualidades Baixa/Média/Alta/Automática (incl. dinâmica da Automática
por FPS simulado e roundtrip de opções), prólogo inteiro (135 passos)
e pulado, movimento real com física+analógico, escombros →
pertences/foto → rádio (pular) → recomposição (pular) → placa/
lanterna → porta/ponte → voz → resgate → escolha ajudar **e**
recusar (custo no inventário real) → máscara → contaminados (sentado
levanta por visão/lanterna, fuga pelo limite leste) → viga/carro/
corda/alambrado/fenda/concreto sem-volta → tiros/abrigo → encontro
Kaick → suprimentos/foto → cooperativo → despedida → tela final →
FIM + checkpoint; pausa abrir/fechar/salvar; save/load no meio
(MERCADO, ESCOLHA, PERTENCES, RECOMPOR, RESGATE, FAROL-encontro,
COOPERATIVO, DESPEDIDA); morte → reload → checkpoint; reiniciar do
zero pelo botão real da pausa.

## Bugs achados e corrigidos (todos com teste vermelho → verde)

1. **Áudio espacial morto** (`audio_sintetico.gd`): `cast_shadow`
   atribuído a `AudioStreamPlayer3D` em `criar_emissor_espacial` e no
   `_init` do pool `SonsEspaciais` — erro de script abortava as duas
   funções: emissor retornava `null` e o pool nascia com **0 vozes**
   (todo som espacial do jogo caía no vazio, com `SCRIPT ERROR` a
   cada abertura do gameplay). Corrigido pela frente dona do arquivo
   durante esta rodada; verificado aqui (`--cenario=audio`: pool com
   8 vozes, emissor criado, zero erro).
2. **Menu escondia o Continuar de ESCOLHA em diante**
   (`main_menu.gd`): `_detectar_progresso` rejeitava `etapa > 10`,
   mas o enum do gameplay vai até DESPEDIDA=16 (FIM=10 no meio).
   Checkpoint da escolha/rota/farol/suprimentos/cooperativo/
   despedida não mostrava Continuar — e o "Novo jogo" ia direto sem
   confirmação, mas o gameplay retomava o save mesmo assim (não
   havia como recomeçar pelo menu). Critério igualado ao do gameplay
   (1..16) + guarda de tipo da posição.
3. **Soft-lock após o encontro com o Kaick** (`gameplay.gd`): a
   cutscene do reconhecimento desligava `controle_ativo` e nada
   religava — SUPRIMENTOS (e o resto do capítulo) nascia sem
   movimento; só reload do checkpoint salvava. Raiz: fim/pular de
   cutscene devolve o controle por padrão em `_ao_terminar_cutscene`
   (quem encadeia outra cutscene desliga de novo no `_dizer`).
4. **Escolha moral não era modal** (`gameplay.gd`): com a UI aberta
   dava pra andar até a praça do Farol, escolher lá e cair em
   MERCADO longe dos contaminados, sem o confronto nunca fechar.
   `_mostrar_escolha_vizinha` trava o controle; decidir devolve;
   escolha recusada (toque duplo) mantém a UI aberta em vez de
   esconder e travar ESCOLHA sem saída.
5. **Restore em soft-lock em 6 etapas** (`gameplay.gd`): checkpoint
   (manual ou automático) em ESCOLHA restaurava sem a UI; em
   RESGATE/RECOMPOR sem cutscene nem interação; em FAROL durante o
   encontro sem os timers; em COOPERATIVO antes da estrutura abrir
   sem como abrir; em DESPEDIDA sem a tela final. O restore agora
   rearma cada uma (UI da escolha, fechamento da cena pelo mesmo
   caminho do fim da cutscene, retomada do encontro, estrutura
   aberta com evento do Kaick, tela final). Kaick também nascia ao
   lado do spawn em vez de ao lado do Marley restaurado — corrigido.
6. **Confronto podia nunca fechar** (`gameplay.gd`): fechar exigia
   ter visto o "primeiro levantou" na sessão. Restore no meio do
   confronto fugindo pelo leste, ou neutralizar os 4 em silêncio,
   deixava MERCADO sem virar ROTA. Fuga/neutralização total fecha
   (registrando o evento do primeiro antes, na ordem do capítulo);
   `restantes==0` sozinho continua não fechando na ativação.
   Flags `primeiro_levantou`/`confronto_fechado` agora persistem.
7. **Mochila duplicava no restore** (`gameplay.gd`): registro de
   interagíveis nasce completo; item já pego podia ser pego de novo
   (comida/kit infinitos a cada reload). `_pegar_item` recusa
   repetido e o restore remove os pegos do registro.
8. **Checkpoint de morto / Marley zumbi** (`gameplay.gd`,
   `sistemas/saude.gd`): pausar na tela da morte e salvar gravava
   HP 0; o reload restaurava morto sem regen e sem morrer de novo.
   Salvar morto é recusado e `saude.carregar` nunca restaura HP ≤ 0
   (revive estabilizado no teto da regen sem kit).
9. **Pular a fala da morte avançava a história** (`gameplay.gd`):
   `_ao_terminar_cutscene` não tinha guarda de morte — pular em
   RESGATE/RÁDIO/RECOMPOR executava o fechamento da cena e salvava
   checkpoint antes do reload. Guarda no topo. Toque duplo na tela
   final também não reconfirma mais.

## Observações sem correção (decisão/escopo de outra frente)

- **Dificuldade — nota histórica superada (2026-12-18):** o registro acima
  descrevia o estado anterior à integração. No código atual, `gameplay.gd`
  aplica `Dificuldade.normalizar(Config.dificuldade)` ao jogador e aos
  contaminados; `Config.dificuldade_mudou` reaplica o perfil durante a
  partida. `scripts/sistemas/dificuldade.gd` centraliza os multiplicadores
  de dano, percepção, alerta, radiação, recuperação, cura, recursos,
  sangramento, sintomas e necessidades. O README já descreve esse
  comportamento. Não considerar a dificuldade como pendência aberta.
  **Validação pendente:** percorrer Fácil/Normal/Difícil no aparelho e
  confirmar percepção, dano recebido, exposição, cura e quantidade de loot.
- **Salvar checkpoint durante o prólogo — nota histórica superada
  (2026-12-18):** a recusa continua intencional (não existe posição
  pós-prólogo para retomar), mas já não é silenciosa. `gameplay.gd`
  chama `_avisar_resultado_salvar("prologo")`; `hud.gd` traduz isso
  em mensagem explícita: o checkpoint libera assim que Marley acorda
  nos escombros. A linha antiga não é uma pendência atual.
- **Faca/garrafa próximas — cobertura automatizada adicionada em 2026-12-18:**
  `teste_sistemas.gd` agora verifica seleção por direção, troca ao virar
  o olhar, filtro por etapa, alcance horizontal em balcão, contato imediato,
  bloqueio de interações desabilitadas e coleta de uso único. A sensação
  tátil e a leitura do botão com os dois objetos próximos ainda precisam
  de conferência no iPhone 13.
- Prólogo inteiro no harness mede ~480 s simulados com passos de
  0,5 s (quantização: 135 passos arredondam pra cima); o roteiro
  (`Prologo.duracao_total()`, exibição + intervalos) é 397 s ≈
  6min37, que é o que o aparelho vê com delta real.
- Parse `--check-only` isolado falha nos 4 arquivos que usam o
  autoload `Config` (camera_rig, gameplay, main_menu, harness) —
  falso positivo conhecido: nas cenas o autoload existe e o smoke
  roda com zero `SCRIPT ERROR`.

## Frente Y — regressão da interação contextual (2026-12-18)

Expandida a suíte `scripts/sistemas/testes/teste_sistemas.gd` com testes determinísticos do seletor usado pelos pertences: prioridade de prefixo, escolha pelo olhar entre faca/garrafa, histerese ao trocar de alvo, distância horizontal para itens sobre balcão, exclusão de objetos atrás, tolerância de contato, interações desabilitadas e coleta de uso único. A suíte foi executada no Godot 4.3 pelo GitHub Actions em 2026-12-18: 65/65 checagens passaram, incluindo os novos casos. A validação visual/tátil do botão continua sendo feita no aparelho.

## Resultados do playthrough (2026-12-17, Godot 4.3 headless nesta VM)

| Suíte | Resultado |
|---|---|
| QA menu (save/qualidades/automática/opções) | 17/17 |
| QA áudio espacial | 3/3 |
| QA playthrough ajudar + prólogo inteiro | 62/62 |
| QA playthrough recusar + prólogo pulado | 60/60 |
| QA restore (save/load, cenas pendentes, morto) | 84/84 |
| QA morte → reload → checkpoint | 3/3 (fase 2) |
| QA reinício do zero (botão da pausa) | 2/2 (fase 2) |
| QA menu Continuar / Novo+confirmar (troca real) | sem erro; save mantido/apagado |
| Parse de 35 scripts | ok (4 falsos positivos de autoload) |
| Smoke menu + gameplay (300 frames) | exit 0, 0 SCRIPT ERROR |

## CI de regressão (2026-12-18, GitHub Actions / Godot 4.3)

| Suíte | Resultado |
|---|---|
| Core (`teste_core.gd`) | 125/125 |
| Sistemas (`teste_sistemas.gd`) | 65/65 |
| IA+sistemas (`testes_headless.gd`) | 109/109 |
| Otimizador (`teste_otimizacao.gd`) | 2/2 |
| Animações do diretor (`teste_animacoes_diretor.gd`) | 25/25 |
| IK do personagem (`teste_ik_personagem.gd`) | 22/22 |
| Total | 348 checagens; execução concluída com sucesso |

Observação do CI: `teste_core.gd` termina com exit 0, mas o Godot reporta `ObjectDB instances leaked at exit` e `3 resources still in use at exit`. As 125 checagens passam; o aviso de liberação de recursos fica registrado para investigação separada, sem mascará-lo como falha funcional.
Observação do CI: `teste_core.gd` termina com exit 0, mas o Godot reporta `ObjectDB instances leaked at exit` e `3 resources still in use at exit`. As 125 checagens passam; o aviso de liberação de recursos fica registrado para investigação separada, sem mascará-lo como falha funcional.


Limite honesto: teleporte + interação real prova fluxo, etapas,
save e controle — não prova navegação/colisão da rota inteira a pé,
nem FPS/visual. Isso continua sendo o veredito do iPhone 13.

## Frente X — navegação a pé + física da rota (2026-12-17)

Rota inteira **a pé, sem teleporte**, headless: gameplay real
instanciado, pular-prólogo real, `_process` do gameplay congelado
(cutscenes/etapas fora do escopo), física do player + câmera reais,
analógico simulado relativo à câmera com yaw girando atrás do rumo
(arraste), interações reais (escombros, pegar/apoiar porta-ponte),
detecção de travamento com tentativa de escalada/desvio e monitor de
penetração da câmera (esfera r=0,06 no centro dela, todo frame).
Harness descartável em `/tmp/nav_x.gd` (cenários `rota|climb|camera|scan`,
`godot --headless --path . -s /tmp/nav_x.gd -- --cenario=rota`);
save preservado/restaurado pelo próprio harness.

Resultado rota: casa → portão → calçada → porta-ponte sobre a vala →
Marta → mercado (entra/sai pela porta de enrolar) → limite leste →
Murilo → sob a viga agachado → tábua/capô do carro → tábuas da corda
sobre o Canal 4 → margem norte → **praça do farol/área do Kaick pelo
contorno oeste do prédio caído**. 175,7 m percorridos, 221 s
simulados, zero queda em vala/canal, **câmera 0 frames dentro de
geometria** em toda a rota. 43/45 checks (as 2 falhas são o trecho
pretendido alambrado→fenda, abaixo).

### Bugs achados e corrigidos em `scripts/player.gd` (vermelho → verde)

1. **Cunha sob a viga**: fundo da viga a 1,275 m, cápsula agachada
   tinha 1,28 m — entrava agachado e travava embaixo (normal pra
   baixo, zero progresso). `ALTURA_AGACHADO` 1,28 → 1,22.
2. **Agachamento io-iô na boca da viga**: a cápsula de consulta tinha
   a altura cheia + 0,03 de folga dos pés, então a sonda agachada
   batia no fundo da viga e ele levantava antes de entrar (bateu de
   pé na viga). Consulta agora encolhe 4 cm também na altura;
   aproximação andando e correndo (time_scale 1 e 3) agacha uma vez
   e passa.
3. **Tábuas da corda sem prompt de escalada**: caixa flutuante
   (fundo 0,44 m, topo 0,56 m) caía no vão entre os raios de face de
   0,32 e 0,55 m. Raio extra a 0,45 m; sobe nas tábuas e atravessa.
4. **Muro de frente (1,5 m, topo de 0,24 m) inescalável**: vault só
   existia no tipo pequeno. Vault em topo fino agora vale
   médio/grande com queda do outro lado ≤ 2,3 m (mureta de canal,
   queda de 2,6 m pro leito, continua barrada).

Checks dirigidos (`climb`, teleporte rotulado): 21/21 — balcão do
mercado, carro atravessado, vault do muro, tábuas, caçamba do Canal 5
andando (ida e volta), step-up de calçada, parede não atravessa,
viga nos dois ritmos. Câmera (`camera`): giro 360° com pitch extremo
em 8 pontos (casa, porta, vala, mercado, fenda, viga, tábuas, canto
do guarda-roupa) — limpo em 7; no canto do guarda-roupa, 13 frames
com a câmera dentro do móvel **só no assentamento do teleporte pra
dentro da geometria** (âncora dentro da caixa); andando, a rota
inteira deu 0 frames.

### Bug fora da posse (documentar, não corrigido aqui)

- ~~**Alambrado sela a boca da fenda**~~ **RESOLVIDO (Frente AK,
  2026-12-17)**: abertura alinhada à fenda (x=59), cunha da fenda
  e saída norte selada pela perna do farol corrigidas no
  `mundo.gd`; prova por scan de raios + BFS de cápsula em
  `docs/cenario.md` (seção Frente AK). Registro original: o segmento do
  alambrado em x≈59, z=29,6 fica bem na entrada sul da fenda do
  prédio desabado (scan por raio: `AlambradoRota` em (59, 1, 29,57);
  além dele a fenda está livre), e a abertura do alambrado (x≈61,2)
  desemboca na face sul do prédio (bloqueio em z≈29,27). A rota
  pretendida alambrado → fenda não passa a pé; a praça continua
  alcançável contornando o prédio pelo oeste (x≈52,5, provado a pé)
  ou leste (x≈66,2, livre no scan) — ou seja, não é soft-lock, mas
  o puzzle da fenda está furado/bloqueado. Correção sugerida ao dono
  do `mundo.gd`: mover a abertura do alambrado pra x≈59 (alinhada à
  fenda) ou recuar a linha do alambrado pra z≤28,8.
- ~~Comentário da viga em `mundo.gd` diz "1,4 m livres"~~
  **RESOLVIDO (Frente AK)**: comentário agora diz 1,275 m.
- Placa caída (8,6; 0,9) e tronco caído (26,5; 1,0) bloqueiam a
  linha direta calçada→rua/mercado: contornáveis a pé (provado),
  só registrar que o caminho "óbvio" não é o livre.

Limite honesto: piloto por waypoints prova que existe caminho físico
e que colisão/step-up/climb/câmera aguentam a rota; não prova
sensação de controle nem visual no iPhone 13.

## Frente BK — rota a pé pós-geografia (2026-12-17)

Reteste **a pé, sem teleporte** dos trechos novos depois de AK
(alambrado→fenda 1,30→1,07 m), AR (bolsão NE, farol base 0,60,
saída leste muro+portão, carro diagonal) e BB (coordenadas no
gameplay). Harness descartável fora do repo (`/tmp/bk_harness.gd`,
`HOME` isolado — save real preservado, md5 conferido antes/depois):
gameplay real, pular-prólogo real, `_process` do gameplay congelado
(etapas/cutscenes fora do escopo; concreto sem-volta ainda oculto,
como na travessia real), física + câmera reais, analógico relativo
à câmera com arraste atrás do rumo, monitor de penetração da câmera
(esfera r=0,06 no centro dela, todo frame de física). Rota/estrutura
em `time_scale=2,5` (delta físico 1/24 s), regressões dirigidas em
tempo real. Posicionamentos rotulados só no início do trecho
(59; 27,6, sul do alambrado) e nas regressões. Estrutura aberta
simulada sem editar gameplay: mesmo estado do restore
(`position.x=69,0`, `rotation_degrees.z=18`).

**45/45 checks, exit 0, 0 `SCRIPT ERROR`.** 109,3 m percorridos,
149,1 s simulados no total (inclui empurrões contra a sela, giros
de câmera e regressões); trecho alambrado→carro/água: 12,3 m.
Câmera **0/4.293 frames dentro de geometria** na rodada inteira.
Nenhum bug físico em `player.gd`/`camera_rig.gd` — nenhum dos dois
foi tocado.

- **Alambrado→fenda→praça**: cruza a linha do alambrado (z=29,57)
  pelo vão em x=59,00, atravessa a fenda em pé (sem agachar), sai
  pelo norte (z>34,3) desviando do canto do prédio e chega ao lado
  SW do carro de cobertura (59,9; 36,6) a 1,58 m do centro — dentro
  do gatilho `rota_abrigo` (<3,0 m). Escala o carro (topo da caixa
  1,17 m, tipo grande), atravessa por cima e desce pelo noroeste.
- **Suprimentos** (distância física alcançada, interação <2,2 m):
  água (57,2; 38,6) 0,85 m, comida (60,5; 38,3) 1,02 m, foto
  (63,8; 38,4) 0,75 m, munição (63,2; 35,9) 1,39 m, kit
  (65,2; 35,6) 1,25 m. Centro da praça/farol (63; 33) alcançável
  pelo gap norte entre pernas (dist 0,50 m, sob o tambor).
- **Estrutura fechada sela**: empurrando pra leste, x máximo
  66,06–66,08 nos cinco pontos — vão (66,8; 33), costuras dos
  pilares (z=31,15 e z=34,85), muro sul (z=29,85) e muro norte
  (z=37,55). Estrutura (altura detectada 2,08 m) e muro de
  escombros (2,2 m) não são escaláveis nem vaultáveis.
- **Estrutura aberta atravessa**: vão → corredor oeste até os
  waypoints do Kaick sul (67,9; 30) e norte (67,9; 36), corredor
  leste entre estrutura aberta e aterro (1,05 m) atravessável a pé
  nos dois sentidos, e volta pra praça pelo vão.
- **Câmera giro 360°** (pitch −0,85 na primeira metade, +0,65 na
  segunda): 0 frames em geometria na fenda (59; 32,5, braço mín
  0,46 m), junto ao carro (braço mín 0,51 m) e no centro da praça
  (braço mín 0,55 m); drift após assentar = 0 nos três.
- **Regressões** (tempo real): correr ativa em 1,250 s, vmax
  3,150 m/s, parada ao soltar 0,305 m (idêntico ao medido na AN);
  zona morta sem drift — magnitude 0,11 e 0,13 deslocam 0,000 m em
  2 s sem virar o corpo, 0,15 dá micro-passo de 0,017 m em 2 s;
  step-up sobe o canteiro da Murilo (degrau 0,20 m, y 0,12→0,23)
  sem escalada e a caixa de suprimento de 0,7 m não sobe andando;
  climb médio na caixa de comida (0,69 m) e grande no carro.

### Bug fora da posse (documentar, não corrigido aqui)

- **Piso visual da praça ~0,20 m acima do chão físico**
  (`mundo.gd`, `PracaFarolCores`): plataforma com topo em y=0,20 e
  anéis em y=0,21–0,235, sem colisão; o chão físico é y=0,00
  (raio pra baixo em (63; 33), (60,5; 39,2) e (65,5; 33)) e os pés
  do Marley andam em y≈0,01 — ou seja, ~0,19–0,22 m enterrados no
  piso visual na praça inteira. Suprimentos (base y=0), carro e
  estrutura assumem chão y=0, então a correção provável é baixar o
  piso visual pra ~0,02 (decisão do dono do `mundo.gd`; se em vez
  disso entrar colisão no topo 0,20, as coordenadas do gameplay
  precisam subir junto).
- Comentário da saída leste em `mundo.gd` ainda diz estrutura
  aberta em 68,4; o gameplay vigente (BB) usa 69,0. Só comentário.

Limite honesto: piloto por waypoints pelos gaps entre pernas do
farol prova caminho físico, sela e câmera; não prova sensação de
controle nem o visual do piso enterrado no iPhone 13.


## Frente — integração de otimização no menu (2026-12-18)

- `main_menu.gd` passa a usar o otimizador central para setores,
  orçamento de partículas e orçamento de luzes posicionais.
- As faixas explícitas do menu são preservadas; o otimizador não inventa
  cortes genéricos que poderiam apagar o skyline. Lua, nuvens, estrelas e
  pássaros ficam fora dos setores de gameplay.
- O catálogo de sombras do menu continua sendo a autoridade para
  `cast_shadow`; o modo de sombras externas evita disputa entre sistemas.
- Os materiais do menu mantêm seus `cull_mode` autorais; a auditoria de
  superfícies/backface fica desativada nessa cena.
- A catalogação de sombras acontece depois do chunking, incluindo os
  MultiMeshes convertidos em lotes menores.
- O workflow inclui boot headless da cena principal e teste dedicado da
  política de sombras/faixas. Execução CI #20, Godot 4.3: boot concluído;
  core 125/125, sistemas 65/65, IA+integração 109/109, otimizador 2/2,
  animações do diretor 25/25, IK do personagem 22/22 —
  348 checagens, 0 `SCRIPT ERROR`. O renderer dummy ainda imprime
  `Parameter "m" is null` no boot e o core mantém aviso de três recursos
  em uso ao sair. A medição no iPhone 13 continua pendente.
