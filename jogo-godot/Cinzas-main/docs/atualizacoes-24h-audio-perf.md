# Frente D — voz/áudio/performance (operação 24h, 2026-12-23)

Arquivos tocados (só os da frente): `scripts/audio_sintetico.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd`, `scripts/configuracoes.gd`.
QA novo: `docs/ferramentas/qa_24h_audio_perf.gd/.tscn`.
Roteiro/falas, `mundo.gd`, `personagem.gd` e `gameplay.gd` não foram tocados.
Nada foi publicado.

**Honestidade primeiro:** a voz continua sendo vocalização sintética por
formantes — não é dublagem humana e não soa como ator. O que esta rodada
faz é tirar os defeitos que faziam ela soar robô (envelope zerando entre
sílabas, f0 em degrau, voz grave sem formante alto, jitter rápido demais).
FPS/calor reais só o iPhone 13 confirma; os tempos abaixo são da VM.

## Medições antes/depois (QA numérico, HOME limpo)

| Métrica | Antes | Depois |
|---|---|---|
| QA 24h | 15 FAIL | **76 PASS, 0 FAIL** |
| Agudo Amaric (proxy formante alto) | 0,030 | 0,050 |
| Piso do envelope Marley (junção de sílaba) | 0,13 | 0,37 |
| Diferença espectral "a" vs "i" | 0,009 | 0,015 |
| Voz a 10 m / presença (agudo) | 0,17 | 0,46 |
| Fila de pré-aquecimento, 40 iguais | 40 enfileiradas | 1 |
| Cabeça/meio loop trilha violão | 0,42 | 0,74 |
| Cabeça/meio loop trilha piano | 0,42 | 0,60 |
| Cabeça/meio loop rua_noite | 0,38 | 0,53 |
| Violão 329,6 Hz vs 334,1 Hz (Goertzel) | 334 mais forte | 329,6 ~15x mais forte |
| Noite casa_noite (azul−vermelho) | −0,10 (quente) | +0,24 |
| Noite antes (azul−vermelho) | −0,07 | +0,24 |
| 40 cores vizinhas → materiais novos | 11 | 2 |
| Luz prioritária a 40 m (alcance 5 m) | visível, roubava orçamento | fora |
| Volume 0 | −60 dB sem mute | mute real do bus |
| Tick LOD 50x (cena sintética) | 5,9 ms | 0,3 ms |
| Síntese de voz média (VM) | 189,5 ms/fala | ~211 ms/fala (mais harmônicos; ver limite) |
| Trilha fria violão+piano (VM) | 8.437 ms | ~8.600 ms (idem; cache em disco zera) |

Regressões: `qa_500_voz` 83 PASS/0 FAIL; playthrough `--cenario=menu`
17/17; `--cenario=audio` 3/3.

## Lista numerada (só mudança real, verificada no QA acima)

### Voz (síntese honesta)
1. Harmônicos por frequência, não por contagem: Baixa até 3,8 kHz, Média
   5,2 kHz, Alta 6,5 kHz (8–48). Antes o Amaric (90 Hz) parava em ~810 Hz
   e F2/F3 nunca soavam.
2. Rolamento espectral por frequência (ref. 136 Hz), não por índice do
   harmônico — voz grave não perde mais o formante alto.
3. Presença F4/F5 entra depois do tilt (antes era multiplicada por ~1e-6
   e não existia no som); Marquise volta a ser mais aberta que Amaric.
4. Banda dos formantes estreitada (90+0,12F) e base plana menor: "a"/"i"
   se separam no espectro.
5. Envelope com piso entre sílabas (0,38 na palavra, 0,14 antes de pausa,
   0,05 na última) — fim do "ba-ba-ba" com zero nas junções.
6. Contorno de f0 desliza da sílaba anterior (45% iniciais) — sem degrau.
7. Jitter virou processo lento com retorno ao centro; shimmer/vibrato com
   fase contínua entre sílabas.
8. Fricativa limitada a ~90 ms e oclusão de plosiva a ~55 ms (não escalam
   mais como fração da sílaba).
9. Pausa escala igual à sílaba (antes sqrt fazia fala comprimida vazar da
   legenda).
10. Normalização por RMS ativo (janelas de 20 ms): pausa longa não abaixa
    mais o volume da fala.
11. Respiração/suspiro com dois polos de filtragem (menos chiado agudo).
12. Telefone na faixa real ~300–3400 Hz com dois polos (nem sumido, nem
    mais brilhante que a presença).
13. Distância abafa devagar (`exp(-m/26)`, piso 0,42): a 10 m a voz segue
    inteligível.
14. Duração quantizada igual à chave do cache (repetir = mesmo PCM).
15. Fila de pré-aquecimento com teto 32 e dedup por personagem+texto.
16. Crossfade do controlador de voz equal-power.
17. Métricas de voz ganharam tempo máximo de síntese.
18. Loop interno da voz sem fmod/módulo/lerpf por amostra (coeficientes
    por bloco).

### Trilha, rua, cômodos, ducking
19. Violão Karplus-Strong com feedback fracionário calibrado por Goertzel
    (corda aguda dentro de ~15 cents; antes ~+45).
20. Excitação do violão macia no grave, brilhante no agudo; corda morta
    para de renderizar.
21. Piano com passos/amplitudes pré-computados e envelopes recursivos;
    harmônicos por frequência até ~7,5 kHz.
22. Fechamento de loop equal-power (sin/cos) em trilha, rua, árvore,
    cômodos, quintal e TV de fundo — emenda sem afundar.
23. Cama constante de rumble no loop da rua à noite (cabeça sem buraco).
24. Chaves de cache novas (`_24he`) só onde a síntese mudou; versão do
    cache em disco mantida (não invalida o que já está no aparelho).
25. `trilha_pronta()` nova p/ integração evitar síntese fria na janela do
    café (integração em gameplay é de outra frente — pendente).
26. Pré-aquecimento não renderiza mais a camada "completa" que ninguém
    toca (controlador usa violão+piano): menos memória/tempo, contagem
    retornada cai 1.
27. Cache geral de áudio com teto de 24 MB de PCM + 160 sons, LRU, violino
    do menu protegido.
28. Ambiente: repetir mesma era/área não reseta agenda nem apaga eventos.
29. Eventos adiados por diálogo voltam escalonados (sem rajada).
30. Ambiente só escreve `volume_db` quando o ganho realmente moveu,
    incluindo a escrita final ao alcançar o alvo.
31. Sons espaciais só processam enquanto o ducking se move.
32. Duck de prioridades O(n) por tick e volume só em fonte que moveu.
33. Emissores: distância pré-computada antes de ordenar; oclusão
    escalonada por instância (sem vários raios no mesmo frame).

### Luz de noite / visual
34. Perfis `antes`/`casa_noite`/`janela_noite` azulados (ambiente
    ~(0,44–0,46, 0,52–0,54, 0,68–0,70), frio sobe, rebote quente cai):
    noite azul pela janela, calor só dos pontos práticos.
35. Perfis de atmosfera cacheados por era+nível e devolvidos como cópia
    (mutação externa não envenena o cache).
36. `material_superficie()` quantiza cor (1/32), escala UV (0,05) e
    rugosidade (0,05): cor vizinha reusa material.
37. Registro de materiais com dedup e teto de 160; `limpar_cache()` limpa
    também parallax/perfis/quad; `limitar_cache()` sem `keys()[0]` em loop.
38. Decal e vidro sem anisotropia (mipmap linear basta, é frontal).
39. Luz de destaque de inspeção com prioridade no orçamento de luzes.

### Performance / otimização
40. Luz: distância penalizada só ordena; quem decide "dentro do alcance"
    é a distância real (luz longe prioritária não rouba orçamento).
41. Partícula de cômodo religa ao voltar a cômodo visível; cômodo
    cacheado na auditoria; troca de cômodo reaplica.
42. Sombra de personagem com cache de estado (`find_children` só quando o
    estado muda).
43. Objetos pequenos da casa sem `FADE_SELF` (opaco fora do passe
    transparente), margem de 18% como histerese, poda sem `filter`.
44. Sombra por distância com distância ao quadrado (sem sqrt por malha).
45. Anel de amostras de frame com índice circular (sem `pop_front`).
46. Pressão de memória limpa índice do anel e objetos mortos da casa;
    métricas ganharam avaliações evitadas e pressões.
47. Orçamento de draw calls com dente: acima do teto do nível por 3 ticks
    a faixa de visibilidade encolhe 15% (mín. 0,55x); folgado por 8
    ticks devolve devagar. Antes o teto era só diagnóstico.
48. `tabela_niveis()` — tetos por nível num lugar só (QA/log/suporte).

### Configurações
49. Volume 0 = mute real do bus Master; volume > 0 desmuta.
50. `_aplicar_viewport()` idempotente p/ mesma escala; contador exposto em
    `estado_opcoes()` junto com `volume_mudo`.
51. Atlas posicional só reaplicado quando muda.
52. Vegetação: `visible_instance_count` arredondado (lote pequeno não
    zera na Baixa por truncamento).
53. Limite de 30 fps: Automática limitada a escala 0,92 e recursos até
    Média (não sobe pra Alta/escala cheia com teto de 30).
54. Timer de salvar coalescido roda também durante pausa.

### Por nível gráfico (Baixa/Média/Alta/Automática)
55. Baixa sem anisotropia nos materiais de superfície (mipmap linear
    segura a 0,65 de escala); Média/Alta com aniso. Troca de nível
    reaplica nos materiais vivos.
56. Troca de nível despeja do cache conjuntos de textura de tamanho que o
    nível não usa (256 da Alta não fica residente na Média/Baixa).

## Tabela por nível (medido no QA, cena sintética + config real)

| | Baixa | Média | Alta | Automática |
|---|---|---|---|---|
| Escala de resolução | 0,65 | 0,85 | 1,00 | dinâmica 0,55–1,00 |
| MSAA | 2x | 2x | 2x | segue o nível |
| Sombra do sol / distância | off / 40 m | on / 55 m | on / 70 m | segue |
| Glow (casa_noite) | 0 | 0,16 | 0,20 | segue |
| Textura de superfície | 64 px | 128 px | 256 px | segue |
| Parallax / deep | off | on / off | on / on | segue |
| Anisotropia superfície | off | on | on | segue |
| Luzes ativas (teto) | 2 | 4 | 6 | segue |
| Sombras de luz pontual | 0 | 0 | 1 | segue |
| Raio de setor | 48 m | 68 m | 95 m | segue |
| Faixa de visibilidade | 0,65x | 0,85x | 1,00x | + dente de draw |
| Setores na cena-teste (30/60/90 m) | 1/3 | 2/3 | 3/3 | segue |
| Partículas (teto/ratio/dist.) | 220/0,35/42 m | 450/0,70/58 m | 800/1,00/80 m | segue |
| LOD personagem perto/médio/dist. | 0/5/11 m | 2,6/6,5/14 m | 3,4/8/17 m | segue |
| Orçamento tris personagens | 105 mil | 160 mil | 195 mil | segue |
| Orçamento draw calls | 260 | 380 | 520 | segue |
| Áudio eventos/espacial/emissores | 1/4/2 | 2/6/3 | 3/8/4 | segue |
| Voz harmônicos até | 3,8 kHz | 5,2 kHz | 6,5 kHz | segue |

Automática medida: queda sustentada (30 fps simulado) → escala 0,85→0,55,
nível Baixa; folga sustentada (60 fps) → sobe até 1,00/Alta sem passar.
Culling: setores + faixa de visibilidade + cômodo/andar já existentes,
agora com o dente de draw por cima. Pooling: players de áudio fixos por
sistema e tetos por nível acima. Mipmaps: gerados em toda textura
procedural; Baixa cede primeiro em sombra/glow/parallax/aniso/textura e
detalhe distante — cor/luz da casa não achatam.

## Limites e pendências honestas

- Síntese de voz ficou ~11% mais cara na VM (mais harmônicos até 5,2 kHz
  na Média): ~211 ms/fala fria. Mitigação existente: cache LRU, fila de
  pré-aquecimento com dedup e teto por nível. No iPhone pode ser hitch se
  fala fria cair no meio da cena — pré-aquecer continua importante.
- Trilha fria segue ~8,6 s na VM (violão+piano); em disco zera depois da
  primeira vez. `trilha_pronta()` existe, mas quem chama no carregamento
  é gameplay (outra frente) — integração pendente.
- Nenhum número aqui é FPS do iPhone 13: headless não renderiza. Draw
  calls reais, calor e a Automática sob carga real só o aparelho diz.
- Voz é vocalização formante provisória, não dublagem; ouvido final é o
  do usuário no aparelho.
