# Capítulo 1 "O Farol" — integração do módulo `scripts/capitulo1.gd`

Frente E (2026-12-16). Módulo de dados/lógica pronto e testado headless
(37/37, playthrough completo nos dois ramos da escolha).

**Ligação mínima feita na integração da rodada correção visual/cidade
viva/animações (2026-12-16, publicação 00:30): modo sombra.**
`gameplay.gd` instancia o módulo no fim do prólogo (`iniciar({})`),
alimenta `escombros_afastados` + `controle_assumido` na interação dos
escombros e `adicionar_item("agua", 1)` ao pegar a garrafa. O módulo
NÃO toma HUD, objetivo nem diálogos: a sequência jogável atual segue
até o Mercado Ultra, e o estado do capítulo fica aguardando
`celular_examinado` (Cena 1) porque a reconciliação de destino
(Farol, placa, área jogável, escolha moral) é a rodada seguinte —
ligar o destino novo sem a área do Farol quebraria a sequência.
Esta nota continua sendo o mapa pra integração completa.

## Como ligar (contrato)

```gdscript
const Capitulo1 := preload("res://scripts/capitulo1.gd")
var cap := Capitulo1.new()
cap.iniciar({"comida": 1, "kit_medico": 1, "agua": 1}) # o que ele já carrega
# mundo/interação/cutscene -> evento; retorno diz etapa, objetivo,
# diálogos a tocar (ids em Capitulo1.DIALOGOS) e efeitos nomeados:
var r: Dictionary = cap.registrar_evento("placa_examinada")
# escolha moral (UI própria, checkpoint antes):
var r2: Dictionary = cap.escolher_vizinha("ajudar") # ou "recusar"
# persistência (consequência sobrevive ao capítulo):
var salvo: Dictionary = cap.salvar_estado()  # JSON-safe
cap.carregar_estado(salvo)
```

- Eventos fora da ordem da etapa são rejeitados sem mudar estado — a
  integração pode disparar por volume/interação sem medo de pular cena.
- Falas: `Capitulo1.falas(id)` → `[falante, texto, tipo]`; tocar pela
  fila existente (`gameplay._dizer`, intervalos entre falas vigentes).
  Diálogos com `"completo": false` têm lacuna (ver abaixo) — não tocar
  o resumo como legenda.
- Objetivo: retorno/`objetivo_mudou` → `hud.definir_objetivo` (discreto;
  o objetivo do capítulo é `CHEGAR AO FAROL`, definido na placa).
- Efeitos nomeados pra integração executar: `checkpoint:<etapa>`,
  `lanterna_peito:acender`, `sem_volta:passagem_estreita`,
  `kaick:cooperando|aguardando_ajuda|seguindo`,
  `desbloquear:capitulo2_atalaia`, `escolha_vizinha:ajudar|recusar`.
- Contaminação: `atualizar_contaminacao(delta, exposicao, contato)` por
  frame nas áreas da Cena 7; HUD mostra só indicador simples da faixa.
- Kaick: `decidir_kaick(dist, marley_parado_s, explorando, visivel)`
  devolve ação (seguir/esperar/explorar/correr/reposicionar discreto);
  navegação/animação ficam na integração.

## Sequência (20 etapas, ordem do roteiro)

escombros → placa Farolândia/mapa (objetivo Farol + lanterna no peito) →
rua → Puzzle 1 viga (escorrega 1ª vez) → Puzzle 2 carro/janela → voz da
vizinha → Puzzle 3 resgate → **escolha moral** → Puzzle 4 corda →
Puzzle 5 passagem estreita (**sem volta**, concreto cai) → Puzzle 6
último obstáculo → Farol ao longe → contaminados ~4 → pós-confronto →
tiros/abrigo → encontro Kaick no Farol → suprimentos com Kaick
acompanhando + diálogo dinâmico → Puzzle 7 cooperativo → violino/
despedida → tela Capítulo 1 concluído / Capítulo 2 Atalaia.

Detalhe de cada etapa/puzzle/contaminado/Kaick: constantes `ETAPAS`,
`PUZZLES`, `CONTAMINADOS`, `CONTAMINACAO`, `LANTERNA_PEITO`, `KAICK`,
`ESCOLHA_VIZINHA` no próprio módulo. Puzzles são físicos, sem marcador
brilhante, bloqueios naturais, falha sem punição dura.

## Reconciliação: destino é o FAROL (não Mercado Ultra/quadra)

| Hoje no jogo | Com o roteiro novo |
|---|---|
| `gameplay` RECOMPOR: "Acha o Kaick na quadra da escola"; rádio cita "…Kaick… quadra…" | Destino imediato nasce da **placa** (Farol); encontro é **no Farol**. Ajustar fala/objetivo na integração. Fio Barra/família do rádio permanece, sem contato recorrente |
| Etapas `MERCADO`/`FIM` encerram a sequência | Saem como destino/fim. Fachada/ruína do Mercado Ultra pode virar a área comercial da Cena 7 ou cenário lateral |
| Quadra da escola (`mundo` -7,0,19.2) é ponto de encontro | Sai do caminho principal do Capítulo 1 |
| Farol só decorativo ao longe (`_farol_distante` 63,0,33) | Vira destino: precisa área jogável (praça/base, cobertura de carro pros tiros, suprimentos, saída do Puzzle 7) |
| Resgate da Dona Marta sem escolha | Cena 4 ganha passos físicos + **escolha moral** com consequência persistente. Roteiro novo não nomeia a vizinha — decidir se continua Marta |
| 1 contaminado em suspense | ~4 contaminados **humanos** + contaminação simples do Marley |

## Reaproveitamento (não duplicar)

Escombros/pertences/rádio do prólogo → Cenas 1–2. Porta-ponte
(`_apoiar_ponte`) → mecânica da viga. VOZ/RESGATE + Marta agachada sob
viga + `escombros_marta` → Cena 4. Contaminado em suspense → 1 dos ~4.
`hud.definir_objetivo`/legendas com intervalo → objetivo/falas. Áudio
`vento()`/`violino_*`/`contaminado()` → Cenas 3/7/10. Itens
mochila/faca/garrafa/foto → base de inventário. Kaick placeholder com
identidade → ator da Cena 8 em diante. (Tabela completa em
`Capitulo1.REAPROVEITAMENTO`.)

## Lacunas e decisões pendentes

1. **Falas completas das Cenas 4, 8 e 9** estão no chat de 2026-12-16
   21:58, não no arquivo-resumo `docs/capitulo1-roteiro-usuario.md`.
   Diálogos afetados estão marcados `"completo": false` com o resumo na
   lacuna; nenhuma fala foi inventada. Colar o texto do chat antes de
   fechar as cenas.
2. **"É PIETRO? SE FOR, DIGA LOGO! AQUI É KAIQUE!"** mantido palavra por
   palavra. Confirmar com o usuário se é intencional ou troca por Marley.
3. Nome da vizinha (Marta?) e consequência futura da escolha nos
   capítulos seguintes: a definir com o usuário; o estado já persiste.
4. Sistemas que ainda não existem (só a lógica está aqui): área jogável
   do Farol, carro arrastável, corda, UI de escolha, lanterna no peito
   (SpotLight no tronco), combate/IA dos contaminados, navegação do
   Kaick, inventário/crafting da Cena 9, tela de conclusão.
5. Garantir comida/kit/água alcançáveis antes da escolha (o módulo
   entrega o que houver, sem soft-lock, mas a escolha só pesa se ele
   tiver os itens).

## Teste

Godot 4.3 headless carregando o módulo: `validar_dados()` sem erros,
playthrough das 20 etapas nos ramos ajudar/recusar, rejeição fora de
ordem, objetivo/lanterna na placa, sem-volta, confronto, contaminação
+ kit, decisões do Kaick, diálogo dinâmico (não atropela/não repete),
save/load preservando escolha — **37/37 PASS, 0 erros**.
