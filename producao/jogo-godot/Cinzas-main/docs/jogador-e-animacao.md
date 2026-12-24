# Jogador, câmera, animação e HUD — Frente C

Reengenharia de `scripts/player.gd`, `scripts/camera_rig.gd` e
`scripts/hud.gd` sem mudar comportamento aprovado: enquadramento
quadril-pra-cima atrás das costas (âncora 1,55 m, braço 2,15 m,
FOV 46, sem zoom manual), analógico esquerdo + arraste direito,
correr segurando o analógico por 1,25 s sem fôlego, intervalos
entre falas do prólogo intocados. `personagem.gd` não foi tocado;
só a API pública existente é usada (`velocidade_visual`,
`mancando`, `carregando`, `agachado`, `definir_escalada`).

## Auditoria (o que estava ruim)

- `player.gd`: `_physics_process` monolítico (~130 linhas) misturando
  entrada, regra de corrida, desejo, velocidade, movimento e pós;
  estado de movimento implícito espalhado em flags (`correndo`,
  `escalando`, `agachado_forcado`, `ferido`, `controle_ativo`);
  `PhysicsShapeQueryParameters3D`/`PhysicsRayQueryParameters3D` +
  array de exclusão alocados a cada query (várias por frame);
  dict literal de volumes alocado a cada evento de escalada;
  busca de câmera todo frame mesmo parado.
- `camera_rig.gd`: âncora deslizava (lerp) através do cenário em
  teleporte/corte — câmera dentro da geometria da vala por vários
  frames (reproduzido no harness: pior z = 5,02 com face da parede
  em 4,7); encurtamento a 16 m/s clipava ~0,27 m/frame ao girar
  rápido contra parede; nenhuma verificação da posição final.
- `hud.gd`: `_process` rodava para sempre mesmo assentada;
  `mostrar_interagir`/`definir_objetivo`/`definir_fade`/
  `definir_flash` refeitos por completo a cada chamada repetida
  (o gameplay chama por frame), incluindo relayout e medição de
  fonte; escrita de `direcao_analogico` a cada evento de arraste
  mesmo sem mudança.

O que já estava bom e foi mantido: substeps anti-tunneling,
step-up medido por raio com teto verificado, caches de
superfície/teto/escalada, pool de sons, pré-aquecimento fatiado,
SpringArm com esfera, fade de legenda.

## O que mudou

### player.gd
- **Máquina de estados explícita** `EstadoMovimento`
  {PARADO, ANDAR, CORRER, AGACHADO, MANCAR, ESCALAR, INTERAGIR,
  CUTSCENE}, somente leitura em `estado_atual` /
  `estado_movimento()` (nome), com sinal `estado_mudou(de, para)`
  só na transição. Prioridade: ESCALAR > CUTSCENE > INTERAGIR >
  AGACHADO > MANCAR > CORRER > ANDAR > PARADO.
  `interagindo` é flag novo que o gameplay pode ligar durante
  interação (padrão `false`, nenhum comportamento muda sem ele).
- `_physics_process` virou orquestrador de etapas com uma
  responsabilidade cada (`_ler_entrada`, `_direcao_desejada`,
  `_integrar_velocidade`, `_virar_para`, `_projetar_parede`,
  `_pos_movimento`), corpos movidos verbatim: mesma ordem, mesmos
  números (1,45/3,15 m/s, 1,25 s, taxas 15/6,5/12, step-up
  0,36 m, deslize, snap).
- **Camada de transição/blend de animação**: a `velocidade_visual`
  entregue ao personagem nunca salta — blend `move_toward`
  (sobe 14 m/s², desce 11 m/s²; corrida cheia em ~0,23 s, parada
  visual em ~0,29 s). Antes, bater na parede correndo derrubava a
  locomoção a 0 num frame (corte seco). Prioridade ação >
  locomoção > idle vem do estado: escalar alimenta 0 (pose é do
  `definir_escalada`), locomoção alimenta a velocidade real
  blendada, idle 0. Os pesos internos do personagem (`_p_*`)
  continuam; aqui garante-se entrada contínua. LOD de animação
  distante não se aplica ao player (sempre perto da câmera); NPC
  distante já é responsabilidade do gameplay via `definir_lod`.
- Params de shape/ray query reutilizados (`_query_forma`,
  `_query_raio`); volumes de evento de escalada viraram const;
  sem entrada, não busca câmera.

### camera_rig.gd (só robustez; enquadramento idêntico)
1. Teleporte/corte (âncora a > 1,2 m do alvo): snap imediato em
   vez de deslizar pelo cenário.
2. Impacto grande (encurtar > 0,35 m): encurta no mesmo frame;
   encurtamento pequeno e recuperação suave inalterados.
3. Varredura final (`cast_motion` da esfera, params reutilizados)
   da âncora até a posição calculada: se bate antes, puxa pra
   fração segura. Em espaço livre não toca em nada.
- Guarda de alvo liberado (`is_instance_valid`).

### hud.gd (apresentação ≠ estado)
- A HUD só lê o que o gameplay manda e emite sinais de toque;
  quem decide gameplay/intervalos é o gameplay/diretor. Única
  escrita pra fora: `direcao_analogico` (o controle).
- Chamadas repetidas com o mesmo valor são no-op
  (`definir_objetivo`, `mostrar_interagir`, `definir_fade`,
  `definir_flash` — respeitando tween ativo); largura do objetivo
  cacheada; analógico só escreve quando o vetor muda.
- `_process` dorme quando tudo assentou (sem animação/timer/fade
  pendente) e acorda em qualquer chamada da API.
- Legenda: taxas de fade e lógica de intervalos **inalteradas**.

## Testes headless (Godot 4.3, cena temporária, removida após)

Harness com chão/parede/degrau/bloco/teto baixo/valas, medindo
antes e depois da refatoração:

| Métrica | Antes | Depois |
|---|---|---|
| Corrida ativa segurando analógico | 1,250 s | 1,250 s |
| Velocidade máxima | 3,150 m/s | 3,150 m/s |
| Distância de parada da corrida | 0,305 m | 0,305 m |
| Parede (face −5,8) | z = −5,444 | z = −5,444 |
| Step-up 0,30 m | y = 0,313 | y = 0,313 |
| Bloco 0,50 m andando | y = 0,009 (não sobe; escalável) | idem |
| Câmera livre | 2,13 m, FOV 46 | 2,13 m, FOV 46 |
| Câmera teleporte p/ vala (face 4,7) | **pior z = 5,021 (dentro)** | pior z = 4,458 |
| Fade de saída da legenda | ~0,18 s | ~0,15–0,20 s (mesma taxa) |

Depois, também: transições parado→andar→correr, mancar,
interagir, cutscene, escalar (inicia, estado, conclui no topo),
agachado sob teto de 1,45 m; salto máximo do blend por frame
= 0,183 (= 11/60, sem corte); HUD dorme assentada, acorda na
legenda e dorme de novo. **Zero erro de script** no harness e na
cena principal (só o `Parameter "m" is null` do renderer dummy
headless, pré-existente e sem relação com estes scripts).

## Riscos de regressão

- Blend da `velocidade_visual`: a locomoção visual agora leva
  ~0,23 s pra chegar à corrida cheia (antes acompanhava a real,
  que já acelera a 6,5 m/s²). Se no aparelho parecer "atrasado",
  subir as taxas 14/11 em `_atualizar_personagem` — é o único
  número novo de sensação.
- Snap de âncora > 1,2 m: cortes de cena que dependiam do
  deslize da câmera passam a cortar junto (era o comportamento
  que clipava; se algum corte quiser deslize, é decisão do
  diretor, não da câmera).
- HUD dormindo: qualquer animação nova precisa chamar `_acordar()`
  (todas as APIs atuais chamam). Tween de fade/flash não depende
  do `_process` da HUD.
- `interagindo`/`estado_atual` são aditivos; nada no gameplay
  atual depende deles ainda.
