# Controle fino + multiplicadores de sistemas — Frente AN (2026-12-17)

Posse: `scripts/player.gd`, `scripts/camera_rig.gd`. Nada publicado;
integração no gameplay é linha pronta abaixo, pra quem tem a posse dele.

## O que não mudou (medido antes e depois, harness headless temporário)

| Medida | Antes | Depois |
|---|---|---|
| Correr segurando analógico | ativa em 1,250s | 1,250s |
| vmax correndo | 3,150 m/s | 3,150 m/s |
| Parada ao soltar | 0,305 m | 0,305 m |
| Enquadramento câmera (livre) | âncora 1,55 / braço 2,15 / FOV 46 | idêntico |
| Câmera 360° em canto (paredes a 0,55m) | máx x/z 0,761 (face em 1,0), braço mín 0,312 | 0,761 / 0,312 |
| Viga fundo 1,275m | atravessa agachado 1,22 | atravessa, 2 transições de agachar (sem io-iô) |
| Step-up | 0,36 sobe, 0,40 não | idêntico (0,40 continua sendo escalada) |
| Distância 3s analógico cheio a 30/60/120 ticks/s | 6,956 / 6,894 / 6,833 m | idêntico (±0,9%, discreto do move_toward) |

Sem fôlego, sem zoom manual, climb 3 alturas e rota Frente X intactos
(nenhuma linha dessas foi tocada).

## 1. API de multiplicadores (sintomas/carga — Frente AF)

```gdscript
# player.gd — padrão 1/1/0 = comportamento medido de sempre.
_marley.definir_multiplicadores_sistemas(velocidade, mira, tremor)
```

- **velocidade** (clamp 0,35–1,25): escala o vmax de andar/correr e a
  taxa de aceleração de arrancada/virada. **Não** muda o tempo de
  ativação do correr (1,25s) nem a frenagem ao soltar — parada
  continua firme (com vmax menor, a distância até encurta).
- **mira** (clamp 0,3–1): não há tiro no player (é
  `gameplay._golpear` → `_jog.atirar`). Quem atira aplica
  `_marley.dispersao_mira_rad(base_rad)`: base intacta com mira=1 e
  tremor=0; mira=0,75 → 1,33× a base; tremor soma até +35%.
- **tremor** (0–1): visual contido na câmera — `camera_rig` lê
  `alvo.tremor_atual` e aplica rotação local máxima de ~0,24°
  (yaw 0,0032 rad, pitch 0,0024, roll 0,0016; senos lentos
  dessincronizados). Posição/braço/colisão não mudam; zero no padrão
  = rotação exatamente zero.
- **Transição sem tranco**: amortecimento exponencial (tau ~0,42s
  velocidade, ~0,5s mira, ~0,62s tremor), independente do FPS, com
  fechamento exato no alvo. Medido: voltar de 0,85→1,0 correndo, o
  maior salto de velocidade num frame foi 0,019 m/s.
- Medido com 0,85/0,75/0,6: correr ativa em 1,250s, vmax final
  2,678 m/s (= 3,15×0,85), dispersão 1,61× a base.

### Linhas de integração no gameplay (não aplicadas — posse alheia)

```gdscript
# 1x por frame onde os sistemas já atualizam (ou nos sinais
# sintomas_mudaram/peso_mudou/ferimento_mudou — a API só guarda
# três floats, chamar por frame não aloca nada):
var mult: Dictionary = _jog.multiplicadores()
_marley.definir_multiplicadores_sistemas(
    float(mult["velocidade"]), float(mult["mira"]), float(mult["tremor"]))

# No _golpear(), ao resolver o tiro (desvio dentro do raio):
var desvio_rad: float = _marley.dispersao_mira_rad(0.02)  # base da arma
```

⚠️ **Dupla cobrança do ferimento — decisão de integração**:
`multiplicadores()["velocidade"]` já inclui
`saude.velocidade_mult()` (0,92/0,78/0,62) e `player.ferido` já cobra
0,72 + trava a corrida. Ligar os dois cobra o ferimento duas vezes.
Opções: (a) manter `ferido` como está (mancar/trava corrida) e passar
só sintomas×carga×necessidades; ou (b) passar o combinado inteiro e
deixar `ferido` só pra animação/mancar — aí a trava de corrida some
(ferido grave correria a 3,15×0,62). Recomendação: (a), preserva o
comportamento atual aprovado.

## 2. Controle fino (medido antes → depois)

**Analógico** — antes não havia zona morta: dedo pousado a ~8px do
centro (0,114 no vetor do HUD) andava a 0,115 m/s e virava o corpo
(drift); em 0,11 a velocidade saltava de 0 pra 0,115 m/s. Agora zona
morta 0,14 (~10px) com reescala linear [0,14..1]→[0..1] e a curva
`pow(mag, 1,15)` de sempre por cima:

| Magnitude bruta | Antes (m/s) | Depois (m/s) |
|---|---|---|
| 0,11 | 0,115 | 0 (zona morta) |
| 0,15 | 0,164 | 0,009 |
| 0,20 | 0,228 | 0,068 |
| 0,35 | 0,434 | 0,287 |
| 0,50 | 0,653 | 0,533 |
| 1,00 | 1,45/3,15 | idêntico |

Os limiares da corrida foram convertidos pra escala reescalada
(conta 0,674 / mantém 0,360 / zera 0,244), então **em pixels do dedo
nada muda**: conta a partir de 0,72 bruto, histerese igual. Virar o
corpo agora responde a micro-empurrão (limiar 0,03 na escala nova).

**Arraste de câmera** — antes o giro ia direto pro yaw: um evento
coalescido de 300px girava 1,8 rad (103°) num frame, e jitter de 1px
passava inteiro. Agora o arraste move um alvo e yaw/pitch perseguem
com amortecimento exponencial (tau ~55ms): spike de 300px gira
0,47 rad no primeiro frame e assenta em ~0,2s; o **total é o mesmo**
(sensibilidade das opções intacta — medido: 100px × 0,01 = 1,000 rad
após assentar). Sem arraste converge e para exato (zero drift); sem
zona morta comendo micro-giro intencional. `definir_yaw` faz snap do
atual e do alvo (corte de cena sem giro residual).

**Agachar/levantar** — a histerese da viga já era a forma geral
(levanta só com espaço em pé aqui E sem teto baixo à frente; agacha
só com teto à frente) e o harness confirmou 2 transições atravessando
a viga de 1,275m. Nenhum outro caso de io-iô encontrado; sem código
novo aqui (dwell artificial atrasaria re-agachar legítimo).

**Step-up** — já era só degrau/meio-fio (≤0,36m medido por raio, teto
livre verificado); harness reconfirmou 0,36 sobe / 0,40 não.

## 3. Delta variável / alocação

- Física é tick fixo (60Hz, `max_physics_steps_per_frame` padrão 8):
  render lento não vira slow-motion até ~7,5 FPS. Tudo no player usa
  `delta` ou amortecimento exponencial; distância em 3s varia ±0,9%
  entre 30/60/120 ticks/s (antes e depois iguais).
- Câmera: âncora trocou `lerp(delta*14)` por exponencial equivalente
  a 60Hz (k=15,9) — a FPS baixo alcança em tempo real sem virar snap.
  Recuperação do braço: teto de delta 18ms→50ms (a 20–30 FPS ela
  andava ~3× mais lenta que o tempo real; hitch continua limitado).
- **Sem alocação nova por frame**: multiplicadores são floats,
  tremor são senos sobre floats, `has_method` da câmera cacheado por
  alvo. Nenhum Dictionary/Array/Callable novo no caminho por frame.

## Testes

Harness headless temporário (cena mínima: chão, cápsula, rig; removido
após medir — `-s` não compila `camera_rig` por causa do autoload
`Config`, então rodou como cena `.tscn` temporária):

```sh
godot --headless --path . res://docs/ferramentas/an_temp_harness.tscn
# BASE/MICRO/MULT/CAM/DELTA/VIGA/DEGRAU/TREMOR/SENS: 0 falhas, 0 SCRIPT ERROR
```

Pendente de aparelho (iPhone 13): sensação da zona morta 0,14 e do
tau de 55ms do arraste — números são conservadores e reversíveis nas
constantes `ZONA_MORTA_ANALOGICO` (player) e `TAXA_ARRASTE` (rig).
