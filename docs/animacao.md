# Movimentação, animações e facial — Frente F

Posse: `scripts/personagem.gd`, `scripts/player.gd`, este doc.
Câmera intocada; correr segurando 1,25 s sem fôlego preservado
(medido: corrida ativa em 1,250 s, vmax 3,150 m/s, parada 0,305 m —
idênticos aos números anteriores).

## Blend: camada própria, sem fingir AnimationTree

Não há clipes assados: a pose é procedural por osso a cada frame.
Um `AnimationTree` exigiria `AnimationPlayer` com clipes e perderia
a mistura contínua locomoção+ação+facial, então o blend é uma pilha
de camadas com pesos sempre contínuos (nenhum peso salta num frame):

1. **Locomoção direcional** (vetor local suavizado, ver abaixo)
2. **Posturas** sentado/agachado/curvado/carregando/mancando —
   pesos com amortecimento exponencial (antes: linear, chegava com
   velocidade cheia e parava seco)
3. **Idle vivo** (coçar cabelo, limpar ombro, mão na nuca, cruzar
   braços, mão na cintura — por fora do tronco) e gestos do diretor
4. **Conversa/risada/carregando**
5. **Contaminado / cansaço / dor / morte** (overlay aditivo)
6. **Impacto** (mola amortecida pitch/roll)
7. **Escalada** 3 alturas (pequeno/medio/grande, smoothstep nas pontas)
8. **Animação do diretor** (`tocar_animacao`) com **crossfade real**
   de 0,28 s entre ações (antes trocar de ação cortava pra pose nova)
9. **Facial** (expressão, olhar, piscar, boca) por cima de tudo

## Movimentação com peso

- `velocidade_local: Vector2` — x lateral (+ direita), y frente
  (+ frente, − recuando). ZERO = usa `velocidade_visual` como frente
  (compatível com quem só alimenta o escalar). `definir_movimento(
  local, taxa_curva, inclinacao_terreno)` alimenta os três de uma vez.
- **Lateral**: perna abre/fecha em z (medido: abertura 0,361 rad vs
  0,020 andando pra frente), passada mais curta, tronco gira pra
  direção. **Trás**: balanço da perna inverte (calcanhar lidera,
  medido +0,301 → −0,301 na mesma fase), braços abrem em guarda.
- **Inércia**: a derivada da velocidade local vira aceleração;
  arrancando o tronco inclina pra frente, freando segura atrás,
  braços atrasam, raiz desloca contra a aceleração lateral.
- **Curva**: `taxa_curva` (rad/s) inclina o tronco pra dentro
  (medido roll −0,235 a 2,5 rad/s correndo vs −0,004 reto) e a
  cabeça compensa olhando pra curva.
- **Terreno/escadas**: `inclinacao_terreno` x = subida (rad),
  y = inclinação lateral. Pé acompanha (tornozelo +0,28 numa subida
  de 0,35 rad), joelho absorve subindo, tronco compensa metade.
  O player alimenta da normal do chão, suavizada.
- **Player**: arrancada com rampa de aceleração (~0,18 s, jerk
  limitado; vmax/parada intactos); virada com inércia angular —
  parado 7 rad/s, correndo teto 3,4 rad/s (medido pico 3,94 na
  reversão de 180°, usando a velocidade pedida pra não girar no
  lugar quando a real passa por zero). Durante a virada o corpo
  anda de lado/recua na animação (lateral medida 1,63 m/s).
  Pouso pesado chama `aplicar_impacto` no corpo; `ferido` alimenta
  `dor = 0,4` (rosto/guarda), além do mancar que já existia.
- **Agachar/levantar/sentar**: pesos exponenciais; maior salto de
  osso por frame medido 0,284 rad (agachar) e 0,230 (crossfade).
- **Cansaço** (`cansaco` 0..1, só visual, sem efeito de gameplay):
  respiração mais rápida/funda, tronco e cabeça baixam, passada e
  balanço de braço encolhem, piscar lento, suspiros periódicos.
- **Dor** (`dor` 0..1): pulsos irregulares de sofrimento no rosto,
  mão protege o tronco, tronco encolhe. **Ferimento/mancar**:
  assimetria de perna/braço e roll que já existiam, agora somados
  à dor. **Impacto**: `aplicar_impacto(dir_local, forca)` — mola
  (medido desvio 0,087 rad a força 1,6, resíduo 0,018 após assentar)
  + careta automática se força > 0,8.

## Animações (44)

As 30 existentes, intactas: caminhar, correr, mancar, sentar_sofa,
levantar_sofa, sentar_mesa, levantar_mesa, comer, beber, desligar_tv,
deitar_cama, levantar_cama, mexer_celular, digitar, abrir_porta,
abracar, tapinha_ombro, rastejar, tossir, empurrar, puxar,
subir_corda, passar_apertado, mirar_arma, abaixar_arma,
procurar_caixa, guardar_mochila, segurar_lanterna, chamar,
sentar_chao_exausto. Portas = `abrir_porta` + `empurrar`/`puxar`
(carregando porta continua no player); obstáculos 3 alturas =
`definir_escalada` do player.

Novas (9), todas com antecipação/absorção e diff de pose medido:

| Animação | Tipo | Diff pose |
|---|---|---|
| pegar_objeto | agacha, alcança, pega, levanta guardando | 1,02 |
| examinar_objeto | loop, gira objeto nas mãos, cabeça inclina | 1,22 |
| recarregar | solta pente, encaixa, arma o ferrolho | 2,24 |
| trocar_equipamento | guarda nas costas, puxa o outro | 1,33 |
| impacto | recua, protege o tronco, se recompõe | 0,86 |
| tropecar | tropeça, braços equilibram, recupera | 0,57 |
| proteger_rosto | segura pose, antebraços no rosto | 1,91 |
| morte | segura; marca `morto`, olhos fecham, respiração para | raiz y −0,60 |
| levantar_chao | do chão de volta a em pé; limpa `morto` | raiz y → 0 |

`animacao_terminou` agora também dispara uma vez nas animações que
seguram pose (morte, proteger_rosto, mirar_arma...), ao fim da
duração — o diretor não precisa cronometrar por fora.

## Facial (Marley, família, Kaick, vizinha, sobreviventes)

- `definir_expressao(nome, intensidade, duracao)`: neutro, medo,
  tristeza, raiva, surpresa, sofrimento, alegria, contaminado.
  Cada uma move sobrancelhas (altura + ângulo do canto interno),
  pálpebras, boca (largura/abertura/posição/rotação), cabeça
  (pitch/roll) e ritmo de piscar — pesos suavizados, `duracao > 0`
  volta a neutro sozinha. Medido: medo sobe sobrancelha +0,006 m,
  raiva desce −0,005 m, surpresa olho 1,28×/boca 1,85×, tristeza
  baixa a cabeça.
- `olhar_para(pos_mundo, duracao)` / `limpar_olhar()`: olhos giram
  primeiro (resíduo alvo−atual + sacadas), cabeça segue com atraso
  (medido yaw 0,95 mirando alvo lateral). Sem alvo, o olhar vagueia
  por estado (falando/movendo/idle) como antes, agora com sacadas.
- **Piscar**: ritmo por expressão (medo 2,2×, raiva 0,45×, surpresa
  quase para), duração cresce com cansaço, morto fecha de vez.
- **Fala**: envelope de sílaba com pausas (não é seno contínuo),
  boca até 2,44× medido; cabeça acompanha como antes.
- `definir_perfil("marley"|"familia"|"kaick"|"vizinha"|
  "contaminado"|"sobrevivente")` ou opção `"perfil"` no `montar`;
  `contaminado: true` no montar já liga o perfil contaminado.
  Perfis não-contaminados compartilham o sistema facial/idle (a
  identidade visual continua vindo do corpo/roupa/cabelo).

## Contaminados (estados da IA)

`definir_estado_contaminado(estado, alerta)` aceita os estados de
`docs/ia-e-sistemas.md`: repouso, patrulha, suspeita, investigar,
perseguir, atacar, buscar, perder_alvo, recuar_ferido, fugindo,
neutralizado. São humanos alterados, não zumbis:

- **Tremor** contínuo (tronco/cabeça/braços, frequências
  desencontradas; amplitude sobe com alerta e perseguição; medido
  movimento médio 0,014 rad/frame parado), respiração rápida e
  funda, cabeça tombada pro lado, sobrancelha assimétrica, braço
  pendurado assimétrico, dedos em garra, boca entreaberta torta.
- **Repouso/patrulha/buscar/investigar**: curvado, olhar desorientado
  derivando devagar pra pontos vazios, sacadas raras.
- **Suspeita/perseguir/atacar**: olhar trava no alvo (quase não
  pisca), tronco sobe na suspeita.
- **Atacar**: telegraph de 0,45 s (encolhe, levanta o braço) e golpe
  — sincronizado com o telegraph da IA; diff telegraph→golpe 1,29.
- **Recuar_ferido/fugindo**: guarda o lado ferido; combinando com
  `velocidade_local` y negativo, recua de frente pra ameaça.
- **Neutralizado**: corpo cede e assenta no chão (raiz y −0,60),
  olhos fecham — sem presumir morte em tela além da pose.

Integração (arquivos de outras frentes, não tocados aqui): no
`contaminado_no.gd`/gameplay, a cada tick chamar
`corpo.definir_estado_contaminado(ia.estado_nome(), alerta)` e
`corpo.definir_movimento(vel_local, taxa_curva)` com a velocidade
real no espaço do corpo; `ataque_acertou` → `aplicar_impacto` no
Marley; diretor usa `definir_expressao`/`olhar_para` nas falas.

## Testes headless (Godot 4.3, harness temporário removido)

57 verificações, **0 falhas, 0 erros de script**: presença e diff
de pose das 9 animações novas; locomoção frente/lateral/trás;
inclinação em curva e terreno; transições agachar/levantar/
crossfade com salto máximo por frame (ângulo entre quaternions);
expressões (sobrancelha/olho/boca/cabeça); fala; olhar; impacto
desvia e assenta; cansaço/dor; morte/levantar; contaminado
(tremor, telegraph→golpe, guarda recuando, neutralizado); player
(corrida em 1,250 s, vmax 3,150, virada em arco 3,94 rad/s,
lateral na virada, parada 0,305 m). Suíte da IA segue 51/51.
Cena principal sobe headless (só o `Parameter "m" is null` do
renderer dummy, pré-existente).

## Limites honestos

- O rig já tem IK de pé no jogador e cadeias de mão opcionais; o solve
  visual em escadas/rampas e o contato real das mãos ainda precisam de
  inspeção no iPhone e de alvos ligados a cada objeto da casa.
- Facial é por peças (sobrancelha/olho/boca/cabeça), sem blendshapes
  de malha: canto de boca e bochecha não deformam; emoção lê pela
  combinação, não por microexpressão.
- Expressões/perfis são sistema pronto pra ligar: quem decide quando
  cada NPC sente o quê é o diretor/gameplay (não tocado nesta frente).
- Números de sensação (rampa de arrancada, teto de virada, amplitude
  de tremor/inclinação) só o teste no iPhone valida; estão isolados
  e comentados nos dois scripts.


## Ações domésticas dedicadas do prólogo (2026-12-18)

Foram adicionadas cinco animações nomeadas para substituir os gestos genéricos usados em momentos da rotina familiar:

- `servir_mesa`: alcance e entrega com as duas mãos em alturas diferentes.
- `pegar_prato`: inclinação do tronco e alcance para retirar o prato da mesa.
- `lavar_louca`: ciclo contínuo com alternância dos braços e pequenas mudanças de postura.
- `beijar_cabeca`: aproximação do tronco e inclinação da cabeça para o beijo da Marquise em Marley.
- `pegar_controle`: alcance lateral/baixo a partir da postura sentada do Amaric.

A suíte `teste_animacoes_diretor.gd` verifica que os nomes existem e percorre todos os comandos `anim:` declarados no roteiro do prólogo, impedindo que uma alteração de nome deixe uma ação cair silenciosamente no gesto de fallback. A suíte passou com 25/25 checagens no GitHub Actions (Godot 4.3). A validação é estrutural/headless; o contato exato entre mãos, prato, pia, controle e personagens ainda precisa de inspeção visual no aparelho.


## IK de contato (2026-12-18)

O rig procedural agora recebe modifiers `SkeletonIK3D` (FABRIK) nas duas pernas e nos dois braços:

- **Pés:** o jogador ativa as duas cadeias quadril → joelho → tornozelo. Sondas físicas espaçadas (55 ms) partem da posição atual dos tornozelos, encontram a superfície sob cada pé e orientam o alvo pela normal do chão. A influência cai a zero quando o jogador está no ar. NPCs não fazem raycasts: continuam no caminho FK leve.
- **Mãos:** as cadeias ombro → cotovelo → pulso existem, mas começam desligadas para não sobrescrever poses de armas e gestos. O diretor/interação pode fornecer um `Transform3D` mundial por `definir_alvo_ik_mao(lado, transform, peso)` e desligar com `limpar_alvo_ik_mao(lado)`.
- Os modifiers usam 8 iterações e ficam encapsulados em `personagem.gd`. A classe `SkeletonIK3D` está disponível no Godot 4.3, embora marcada como deprecated pelo motor; a API está isolada para facilitar uma migração futura para um `SkeletonModifier3D` próprio.

A suíte `teste_ik_personagem.gd` passou com 22/22 checagens na CI Godot 4.3: valida as quatro cadeias, os caminhos dos alvos, os pesos da mão e o desligamento dos pés no ar. Isso valida a montagem/API, não a qualidade visual do solve: ainda é necessário conferir no iPhone o pé assentando em escadas, rampas e degraus, e conectar alvos de mão aos pontos reais de apoio/objetos nas interações.


## Continuidade de movimento e tecido reativo (2026-12-18)

As animações do diretor agora interpolam os quadros com Catmull-Rom limitado: a velocidade angular atravessa as chaves sem parar em cada uma, enquanto um limite por componente impede que cotovelos, joelhos e raiz ultrapassem muito os valores autorados. Loops tratam a chave duplicada do fim como fechamento do ciclo, usando os quadros vizinhos corretos.

A roupa e o cabelo já tinham shader de tecido com trama, costuras, rugas procedurais, gravidade e mola de inércia. A nova integração mede a variação da velocidade angular combinada de tronco, ombros e cotovelos e injeta um impulso tangencial pequeno nessa mola. Assim, servir, lavar, abraçar, alcançar e gesticular também movimentam mangas, barra e cabelo mesmo quando a raiz do personagem está parada. A mochila recebe uma reação secundária reduzida. Os impulsos são limitados para evitar rajadas em retomadas de frame.

A suíte do diretor agora verifica os extremos da curva, o limite de overshoot e a continuidade entre amostras próximas. Isso valida a matemática e os nomes de animação, mas não substitui a inspeção visual do tecido e das articulações em close-up no iPhone 13.
