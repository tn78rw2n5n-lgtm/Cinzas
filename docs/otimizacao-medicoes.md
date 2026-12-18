# Otimização gráfica — medições antes/depois (Frente E)

Prioridade: iPhone 13 sem quedas constantes de FPS, superaquecimento ou
memória excessiva, sem deixar feio. Entregues: `scripts/configuracoes.gd`
(refinado), `scripts/otimizacao.gd` (novo), harness reutilizável em
`docs/ferramentas/medicao.gd/.tscn` (fora do runtime) e 2 chaves seguras
no `project.godot` (listadas no fim).

## Método (e limites honestos)

- **Antes**: cópia isolada `/tmp` do projeto às 21:37 UTC de 2026-12-16
  (referência conhecida 9ef97d46; md5 de cada script registrado), antes
  das minhas mudanças. Outras frentes mudaram o projeto em paralelo —
  o "depois" limpo da Frente E é essa mesma cópia + só os meus arquivos.
  Um smoke separado na árvore atual (com personagens MakeHuman/visual)
  está no fim.
- **Harness**: instancia menu e gameplay de verdade, aplica cada nível
  (Alta/Média/Baixa) e conta por ponto de câmera replicando as regras do
  renderer Mobile: visível na árvore + `visibility_range` + frustum da
  AABB (custom_aabb quando existe), superfícies = draw calls estimados,
  triângulos reais das malhas × instâncias, passe de sombra do sol à
  parte. Sem occlusion culling (o Mobile também não faz por padrão).
  Câmeras: menu (a do menu), spawn (casa destruída olhando pra rua),
  rua (vão olhando pro mercado), mercado (fachada), prólogo interior
  (era antes). FOV 62 no harness vs 46 do jogo: contagens são teto,
  não o enquadramento real.
- **Drivers**: contagens em Xvfb+opengl3 (Compatibility/llvmpipe) porque
  o driver dummy do `--headless` **não retém transforms de MultiMesh**
  (tudo volta identidade — chunking não roda headless, roda no aparelho).
  llvmpipe não é o iPhone: tempo de frame dele (menu ~1,9s/frame) não
  significa nada pro A15. Validação cruzada: primitivas reais do
  Compatibility no menu Alta = 129.822 vs estimativa tris+sombra
  122.654 (+6%, céu/UI/glow) — a estimativa de triângulos é confiável.
  Draw calls reais do Compatibility (933 no menu) **superestimam**: ele
  redesenha por luz adicional; o Mobile é single-pass. CPU de
  script/física foi medida headless (dummy): frame total 6,9–9,6ms
  nesta VM — script não é o gargalo aqui; no A15 só o aparelho confirma.

## Antes (estado encontrado)

| cena | nós | MeshInst | MultiMesh/inst | materiais | texturas | luzes | partículas |
|---|---|---|---|---|---|---|---|
| menu | 722 | 522 | 19 / 2.969 | 122 | 118 ≈ 17,0MB | 2 dir + 4 omni + 1 spot | 8 sist. / 674 |
| gameplay | 4.115 | 1.364 | 32 / 3.325 | 551 | 13 ≈ 4,3MB | 1 dir + 8 omni (5 da era antes ocultas) | 5 sist. / 356 |

- Build da cena: **menu 9–17s** nesta VM (texturas procedurais por loop
  de pixel em GDScript) vs gameplay 0,65–0,94s. É o maior risco de
  travamento de carregamento do projeto — no iPhone tende a ser alguns
  segundos de tela congelada ao abrir. Recomendação pras frentes
  menu/visual: cachear as texturas geradas em `user://` na primeira vez,
  gerar em 256², ou trocar loop de pixel por `NoiseTexture2D`.
- 644 StaticBody/645 CollisionShape no gameplay; malhas únicas 1.386
  (215.760 tris somadas). RAM estática medida: ~54MB (menu) / ~118MB
  (gameplay, com caches e áudio) nesta VM.
- O mundo já tinha LOD por `visibility_range`, MultiMesh e cache de
  material — mas lote de MultiMesh com AABB do bairro inteiro (grama
  900 instâncias em 88×50m) **nunca sai por frustum**: desenhava tudo
  sempre que a origem estava na faixa. Prólogo interior era o ponto
  mais caro: 595 draw calls / 161k tris desenhando o bairro pela parede.

## Depois (Frente E sobre a mesma cópia)

Draw calls estimados / triângulos estimados por ponto×nível:

| ponto | nível | draw antes→depois | tris antes→depois | sombra (draw) |
|---|---|---|---|---|
| menu | Alta | 447→450 | 101.856→97.558 (−4%) | 214→166 (−22%) |
| menu | Média | 447→430 | 88.724→82.734 | 211→163 |
| menu | Baixa | 397→345 (−13%) | 71.560→61.188 (−14%) | 0→0 |
| spawn | Alta | 497→552 (+11%) | 161.178→137.274 (−15%) | 338→345 |
| spawn | Média | 497→537 | 131.454→115.936 | 323→304 |
| spawn | Baixa | 479→513 | 95.982→88.672 | 0→0 |
| rua | Alta | 356→381 (+7%) | 133.074→101.034 (−24%) | 268→261 |
| rua | Média | 356→371 | 105.366→79.914 | 267→242 |
| rua | Baixa | 345→303 (−12%) | 72.366→46.372 (−36%) | 0→0 |
| mercado | Alta | 203→217 (+7%) | 94.654→54.214 (−43%) | 154→150 |
| mercado | Média | 203→215 | 72.982→42.190 | 154→141 |
| mercado | Baixa | 201→204 | 47.602→29.470 (−38%) | 0→0 |
| prólogo interior | Alta | 595→592 | 161.204→109.806 (−32%) | 388→384 |

Leitura honesta: triângulos/instâncias caem em todo ponto (mercado
−43%, prólogo −32% com modo interior, rua −24%); draw calls sobem
~7–11% na Alta onde as células de MultiMesh entram no frustum (spawn é
o pior: câmera dentro da casa vendo o bairro inteiro) e caem na Baixa.
É a troca certa pro A15 (vértice/instância e fill custam mais que
submissão nessa escala), mas draw call continua sendo o teto a vigiar:
~550 no spawn Alta com FOV 62; o enquadramento real (FOV 46, câmera
colada nas costas) vê bem menos. Auditoria do gameplay: 7 lotes
divididos em 60 células, 71 setores, 44 sombras de detalhe desligadas,
394 AABBs corrigidas (partículas/personagem/vento).

### O que mudou

**configuracoes.gd** (API compatível): Automática vira resolução
dinâmica de verdade (escala 0,55–1,0, alvo 60fps, desce rápido/sobe
devagar com histerese, nível de recursos por faixa de escala; manual
continua escala fixa 0,65/0,85/1,0); MSAA 2x em todos os níveis (FXAA
só como rede se a escala cair abaixo de 0,6 — FXAA borra placa/textura
e não resolve cintilação); atlas de sombra direcional 1024/1024/2048
em runtime via RenderingServer; PSSM 4→2 splits (metade dos passes de
sombra; ortogonal do menu intocado); atlas posicional 1024; teto de
60fps (tela do iPhone 13 é 60Hz); flag `mostrar_fps` persistida.
**FSR1/FSR2 são Forward+-only** (docs oficiais + erro real do motor
medido aqui): no Mobile o upscale é bilinear por hardware, quase de
graça; nitidez vem de MSAA+anisotropia 4x+mipmap bias automático
(log2 da escala). `USAR_FSR=false` documentado no código.

**otimizacao.gd** (novo, coordenador chama): chunking de MultiMesh em
células de 24m (só lote com ≥120 instâncias e diagonal ≥28m — medido:
dividir lote pequeno só adiciona draw call), AABB correta de
partículas/vento/tecido, `visibility_range` por importância onde a
cena não definiu + teto por nível (0,65×/0,85×/1,0×) com margem
anti-pop (fade por alpha rejeitado: joga opaco pro passe transparente),
cast_shadow por tamanho (detalhe <0,85m, transparente, Label3D e
partículas fora; Média corta em 1,4m; personagem sempre projeta),
auditoria de backface (duplo-lado só roupa/cabelo/folha/vento/
transparente — hoje 0 correções, já estava certo), setores de
decorativo/partículas com histerese (colisão/estrutura/gameplay nunca
entram), modo interior registrado (esconde decorativo externo),
orçamento de luzes posicionais (2/4/6 ativas, sombras 0/0/1) e de
partículas (teto absoluto 220/450/800 com rateio), LOD de personagem
por distância+orçamento (perto >100k tris: máx. 0/1/2 simultâneos;
médio 3/5/8; histerese + intervalo mínimo), pooling genérico e overlay
de debug atrás de flag. Opt-out por nó: `set_meta("otim_isento", true)`.

## Gargalos (ordem)

1. **Personagens** (árvore atual, smoke abaixo): perto subdividido
   >100k tris + sombra dele = maior custo isolado. Sem registrar no
   orçamento de LOD, vários "perto" estouram qualquer nível.
2. **Draw calls** de MeshInstance individual (1.364 no gameplay):
   spawn/prólogo na casa dos ~550 estimados (FOV do harness).
3. **Fill rate**: escala 1,0 na tela 2532×1170 + glow + MSAA — é o que
   a resolução dinâmica da Automática protege.
4. **Passe de sombra** do sol (agora PSSM2, atlas por nível).
5. **Build do menu** (texturas por pixel): segundos de congelamento.
6. CPU de script/física: folgada nas medições headless.

## Smoke na árvore atual (outras frentes integradas)

Gameplay com MakeHuman/visual, otimização ligada: build 4,1s; spawn
Alta 514 draw / **368.627 tris**; prólogo interior 437 draw / 299.701
tris com **265.613 tris só no passe de sombra** (personagem perto
projetando). Menu igual ao depois limpo (450 draw / 97.558 tris Alta,
build ~9s). Ou seja: a integração não quebra, mas o orçamento de LOD
de personagem e sombra de personagem com malha mais leve são o próximo
passo obrigatório — registrar cada personagem (Marley prioridade
máxima) e, se a frente de personagens expuser, sombra com LOD
médio/longe mesmo quando o corpo está em perto.

## Avaliações pedidas

- **LightmapGI/baked no Mobile**: suportado no Mobile (não no
  Compatibility), mas não cabe agora: exige UV2 por malha (primitivas
  procedurais não têm; gerar UV2 em código pra 1.386 malhas é projeto
  à parte), bake é passo de editor sobre cena salva (o cenário nasce
  em código), e as duas eras pediriam dois bakes. Substitutos já em
  uso: ambiente do céu, AO no material (frente visual), sombras de
  contato. Reavaliar se o cenário virar `.tscn`.
- **SSAO/SSR/SSIL/SDFGI/VoxelGI/fog volumétrico/TAA/FSR**: Forward+
  only, não existem no Mobile. Nada a ligar; substitutos honestos já
  estão nas frentes visual/menu.
- **Skybox**: `ProceduralSkyMaterial` é shader por pixel só onde o céu
  aparece — barato e já usado. Panorama com textura trocaria ALU por
  sample e ocuparia VRAM; não compensa.
- **Texture atlasing**: não vale — gameplay usa cor sem textura (551
  materiais por cor; atlas não reduz draw call de MeshInstance), e as
  texturas do menu são seamless com tiling (atlas quebra o repeat).
  O ganho real é tamanho/cache das texturas do menu (17MB).
- **Compressão de textura procedural**: `ImageTexture` nasce RGB8 sem
  compressão (ETC2/ASTC do project.godot só vale pra asset importado).
  `Image.compress(COMPRESS_ASTC)` em runtime cortaria os 17MB do menu
  pra ~4MB, com custo de CPU no load e risco de artefato — experimento
  atrás de flag pra frente menu/visual, medindo no aparelho. As 13
  NoiseTexture2D 256² do gameplay (4,3MB) poderiam ir pra 128².
- **Memória estimada**: texturas 17MB (menu) / 4,3MB (gameplay) +
  malhas ~20MB (tris únicas) + atlas de sombra 8MB (2048² 16bit) ou
  2MB (1024²) + framebuffers da tela cheia (dezenas de MB a escala
  1,0, menos com resolução dinâmica). Ordem de grandeza: 60–90MB de
  VRAM — confortável no iPhone 13. O risco é banda/calor, não
  capacidade. RAM estática medida na VM: 54–118MB.
- **Monitorar no aparelho**: `Config.mostrar_fps = true` (persistido)
  liga o overlay do otimizacao (FPS, frame ms, nível/escala, draw,
  primitivas, objetos, RAM/VRAM, setores, interior). Sinal de thermal
  throttling: FPS caindo após minutos com a escala dinâmica descendo
  junto — se acontecer, baixar `FPS_ALVO_AUTO` pra 30 no
  configuracoes.gd (uma constante, documentada).

## Integração (coordenador)

```gdscript
const Otimizacao := preload("res://scripts/otimizacao.gd")
var otim: Node = Otimizacao.new()
add_child(otim)
otim.iniciar(self)              # depois de montar mundo/menu
otim.definir_alvo(marley)       # gameplay; no menu pode omitir (câmera)
otim.registrar_interior(AABB(Vector3(-5, 0, -15.5), Vector3(10, 4, 9)))  # casa
otim.registrar_personagem(raiz_marley, 100, func(lod: String) -> void:
    pass)  # remontar/trocar malha pro lod pedido ("perto"|"medio"|"longe")
# após aplicar_era() ou montar conteúdo novo:
otim.reavaliar()
```

Avisos: chamar `iniciar()` depois de montar (referências antigas a
MultiMeshInstance3D de lote dividido morrem — viram células com os
mesmos grupos/meta); `reavaliar()` após troca de era pra não
ressuscitar luz/partícula que a era escondeu; qualidade é ouvida do
Config automaticamente. Pool: `otim.criar_pool(nome, fabrica, maximo)`
com `obter()`/`devolver(no)`/`preaquecer(n)`.

## project.godot (2 chaves seguras adicionadas)

```ini
textures/default_filters/anisotropic_filtering_level=2
lights_and_shadows/positional_shadow/atlas_size.mobile=1024
```

Anisotropia 4x explícita (rua/calçada em ângulo rasante; era o padrão,
agora está registrada) e atlas posicional mobile 1024 (só o spot do
farol usa, só na Alta). Nada mais foi mexido no project.godot.

## O que só o iPhone 13 confirma

FPS e calor reais por nível (principalmente Alta escala 1,0 + glow +
sombra 2048 sustentado por minutos), comportamento da resolução
dinâmica (se oscila ou assenta), custo real do MSAA 2x vs FXAA na
Baixa, tempo de build do menu no aparelho, e se o spawn/prólogo com o
enquadramento real (FOV 46) fica abaixo do teto de draw calls que o
harness estima. Rodar com `mostrar_fps` ligado e anotar FPS/escala em
menu, spawn, rua e mercado, em cada nível manual e na Automática.

## Polimento contínuo (2026-12-16, noite) — sombra leve, cache, fusão, escalada

Medição integrada (mesmo harness, Xvfb/opengl3, FOV 62, `otimizar`),
comparando com o smoke da árvore anterior:

| ponto (Alta) | draw antes→depois | tris sombra antes→depois |
|---|---|---|
| spawn | 514→328 | —→30.166 |
| prólogo interior | 437→271 | 265.613→24.526 (−91%) |
| rua | —→184 | —→12.910 |
| mercado | —→128 | —→10.012 |
| menu | 450→450 | 20.316 (inalterado) |

- **Sombra de personagem com malha leve**: proxy `SHADOWS_ONLY` com a
  malha far (~3,2k tris) + silhueta de cabelo; Marley perto
  140.924→4.152 tris de sombra (−97%), médio −88%. Silhueta
  equivalente em captura, um tico mais fina (sem volume de roupa).
- **Cache de montagem** por identidade+LOD (LRU, teto 1,1M tris):
  ciclo de 24 trocas de LOD 2.940ms→18ms; montar quente ~0-1ms.
- **Fusão de estáticos repetidos** em MultiMesh por célula de 24m:
  MeshInstance 1.152→769, colisões idênticas (645 shapes); draw Alta
  spawn −15%, rua −18%, mercado −22%, prólogo −30% na medição
  isolada da frente. Triplanar saiu das superfícies planares grandes
  (9 amostras/pixel a menos), parallax 12→7 camadas na Alta, probes
  mais curtos e fora na Baixa, texturas procedurais menores
  (3,71→2,69MB no gameplay).
- **Cabelo/rosto**: mechas com deslocamento por estilo, linha do
  cabelo irregular com pluma, fios soltos baratos, cor por mechas;
  pele com variação em 2 escalas e micro-relevo no perto, olhos
  recuados com anel limbal, sobrancelha em arco, lábios em 2 peças.
  Visível +2,4% perto / +5,3% médio, trocado pela sombra leve.
- **Escalada/física**: root motion em fases com micro-pausa e
  transferência de peso (pico 8,2→1,6-2,1 m/s), som por fase e
  superfície, pisada por distância real; step-up não sobe mais
  bloco de 0,38m andando; meio analógico proporcional; tecido com
  mola de impulso e clamps anti-explosão. Harness físico 84/84.
- Integração: sons de movimento agora são só do player (duplicidade
  removida do gameplay); harness de integração 12/12, medição sem
  erro de script. Build do menu segue ~9,5s nesta VM (texturas por
  pixel) — frente seguinte é cachear em `user://`/gerar menor.

### Segunda/terceira passadas (mesma noite)

- **Detalhe percebido (direção do autor)**: subdivisão seletiva —
  parou de subdividir pé dentro do calçado/torso sob a camisa/perna
  sob a calça (~37k tris invisíveis); 2º nível em dedos distais e
  frente/topo do cabelo/barba. Marley perto 147.416→140.945 tris com
  mãos 21.721→36.682 e cabelo 4.896→11.664; rosto ganhou escultura
  (sobrancelha/maçã/nasolabial/mandíbula), córnea/cílios/dobra de
  pálpebra, óculos do Kaick corrigidos (estavam deitados), roupa com
  costura/bolso/braguilha/pesponto/calçado detalhado. Longe e sombra
  leve intactos.
- **Cache de texturas do menu** em `user://` (hash de parâmetros,
  validação, regenera se corrompido): textura+geometria quente
  7,20s→0,24s; memória de textura 17,78→5,87MB (−67%); frio×quente
  pixel a pixel idênticos. Build total do menu medido integrado:
  9.548ms→1.226ms (quente, VM).
- **Cache de áudio em disco** `user://cache_audio/` (PCM idêntico,
  MD5 validado, teto 12MB): menu violino+vento+grilos
  ~2.100ms→17-19ms quente (~110×); catálogo 167 sons 5,87s→53ms.
  Primeira abertura ainda sintetiza.
- **Listras do cabelo**: energia de alta frequência do shader
  −85% close / −90% distância média (mechas em vez de seno coerente,
  fade antes do Nyquist). Prewarm de movimento espalhado 1 som/frame
  (38 sons, inclui variações que antes sintetizavam em jogo).

## Reengenharia Frente D (2026-12-17) — mundo/visual/otimização

Posse: `otimizacao.gd`, `visual.gd`, `mundo.gd`, `construtor.gd`,
`tecido.gd`. Método: cópia isolada do projeto (head 8d90d3f) em
`/tmp`, antes/depois só com os arquivos da frente (outras frentes em
paralelo não contaminam), Xvfb+opengl3, harness `medicao.tscn --
otimizar sem-frames` + sonda por categoria (mundo × personagem) no
estado real do gameplay. llvmpipe não é o iPhone 13: valem as
contagens e os tempos relativos de CPU de script nesta VM.

### Auditoria (antes)

- Spawn/prólogo: personagens dominam — 255–270k dos ~305k tris
  estimados; mundo é 304–370 draw calls / 50–64k tris (sem occlusion
  culling no Mobile, detalhe atrás de parede desenhava).
- Gameplay: 3.983 nós, 1.085 MeshInstance, 222 MultiMesh (4.679
  instâncias), 729 materiais, 1.130 malhas únicas, 647 colisores/646
  corpos, 14 omni + 3 direcionais (sol + 2 fills sem sombra),
  10 sistemas de partículas. Build gameplay ~6,5s nesta VM (menu
  ~0,83s quente); montar o mundo sozinho é fração disso.
- Troca de era era hitch: `aplicar_era` 16–30ms + `reavaliar`
  63–81ms (Xvfb) por troca — `aplicar_era` varria a subárvore de
  cada nó de era (O(n²)) e a auditoria fazia 5 `find_children`
  tipados + subida de árvore por malha pra detectar personagem.
- `_process` do mundo: `set_process` + 2–3 `set("flag")` por NPC por
  frame, `get_child` por pássaro, distância com raiz quadrada;
  `otimizacao` duplicava e ordenava luzes com `global_position` no
  comparador 4×/s. CPU total de script já era folgada — o ganho aqui
  é alocação/wakeup, não FPS prometido.

### O que mudou

- **Interior de detalhe** (`otimizacao.gd`): MeshInstance pequeno
  (<2,6m, faixa ≤80m) dentro de casa/mercado tem a faixa encolhida
  pra 20m (via `visibility_range`, não `visible` — era/reavaliar não
  brigam; faixa base guardada em meta). Fora de interior, nada muda.
- **Auditoria em 1 passada** com memo de personagem, dedup de setor
  O(1), backface com skip de material já decidido; luzes/LOD sem
  alocação por avaliação (arrays reutilizados, `dist2`
  pré-calculada), setores por distância ao quadrado. Relatório ganha
  `auditoria_ms`.
- **`aplicar_era` em 1 passada** herdando a decisão do ancestral de
  era mais próximo (semântica idêntica: visible na raiz, colisão/
  partícula seguem a era mais próxima, itens/porta/rádio forçados
  depois como antes).
- **Cache de primitivas** (`construtor.gd`): Box/Cylinder/Sphere/
  CapsuleMesh e shapes compartilhados por assinatura; material de
  lote com cor por instância 1 só (antes `duplicate()` por lote).
- **Quad unitário compartilhado** (`visual.gd`): decal, feixe e
  quadro escalam o nó; material de feixe cacheado por cor/
  intensidade; `malha_grama`/`malha_rocha` cacheadas; `_borrar`
  morto removido.
- **Helpers no mundo**: `_luz_omni` (8 blocos → 1) e
  `_particulas_esfera` (5 blocos → 1, valores idênticos; poeira de
  3,5cm e poeira de feixe com esfera 5×3 em vez de 6×4). Fusão de
  estáticos sem `duplicate()`/malha unitária por peça (cache por
  assinatura). `_atualizar_vida`: flag só quando muda, `set_process`
  só na transição, papel/folha/ave longe da câmera não atualiza
  (posição é função do tempo, volta no lugar certo); exposição
  recalcula alvo 10×/s. `tecido.gd`: uniforms/limites cacheados.

### Depois (mesmos pontos)

| ponto | antes → depois |
|---|---|
| menu Alta/Média/Baixa (draw/tris) | 450/97,6k, 430/82,7k, 345/61,2k — **idêntico** |
| gameplay cena | nós 3.983→3.974; MeshInst 1.085→1.074; MultiMesh 222→224; materiais 729→632 (−13%); malhas únicas 1.130→643 (−43%); texturas 3,4MB iguais; build 6.493→6.153ms |
| spawn, mundo (sonda, interior ativo) | draw 370→305 (−18%); tris 64.052→50.736 (−21%) |
| prólogo, mundo (sonda) | draw 304→280 (−8%); tris 50.502→49.050 |
| personagens spawn/prólogo (sonda) | 73 draw/255.006 tris e 123/269.922 — **idênticos** |
| prólogo harness `medicao` Alta | draw 359→358; tris de sombra 26.109→25.869 |
| troca de era | `aplicar_era` ~17–18ms; `reavaliar` 53–61ms (antes 63–81) com setores 152→675 |
| colisores/luzes/partículas | 647 colisores iguais; 14 omni gerenciadas, ativas 2/4/6 por nível |

Artefato declarado: no harness `medicao`, spawn/rua/mercado sobem
(ex.: rua Alta 221→262 draw) porque o harness instancia uma **segunda**
otimização sem interior registrado, que restaura as faixas
encolhidas pela otimização do gameplay antes de medir. No estado
real (sonda, uma otimização só, interior do gameplay ativo) o mundo
cai nos dois pontos internos. Rua/mercado fora de interior não têm
mudança de faixa por esta frente.

### Riscos / só o aparelho confirma

- Detalhe pequeno além de 20m some dentro de casa/mercado: pela
  janela/porta vê-se rua e estrutura (não encolhida), não detalhe
  <2,6m a 20m+; conferir no prólogo/spawn no iPhone se algum prop
  narrativo pequeno longe faz falta — opt-out é `otim_isento` ou
  faixa >80m no nó.
- Malha/shape compartilhada pressupõe que ninguém muta a primitiva
  depois de criada (verificado por grep nas frentes atuais;
  material continua por instância).
- FPS/calor reais, custo das 2 luzes direcionais de preenchimento e
  dos ~255–270k tris de personagem no spawn/prólogo seguem sendo o
  teto — isso é frente de personagens/LOD, não desta.

## Frente L (2026-12-17) — personagens/build + adoção do core

Posse: `corpo_humano.gd`, `otimizacao.gd`, `tecido.gd`. Método: cópia
isolada, antes/depois só com esses 3 arquivos sobre a mesma base,
harness próprio (montagem por identidade×LOD, build do gameplay com
tris de personagem visível no spawn, capturas Xvfb antes/depois).
VM compartilhada com outras frentes (load ~4): tempos absolutos
inflados, valem as razões e as contagens.

### Gargalos atacados

- Spawn/prólogo: 255–270k tris de personagem (Marley perto 76k +
  Marquise perto 78k — 2º "perto" ia pro ator mais próximo — +
  família medio 40k cada + vizinhos longe). LOD antigo: perto até
  7m e medio até 26m p/ todo NPC.
- Corpo medio 31,3k dos 39,4k tris: cabeça 8,8k, dedos ~5,9k, pé
  dentro do calçado ~4,3k, torso/perna sob a roupa desenhados e
  descartados no depth test.
- Montagem fria 0,43–1,22s/identidade×LOD repetia topologia que não
  depende da identidade (suavização de pesos com Dictionary+sort por
  vértice, 2 passes/camada; erosão por varredura de triângulos;
  contorno de borda) e cada LOD frio reconstruía morphs/camadas.

### O que mudou

- **Triângulo invisível não desenha** (`corpo_humano`): perto/medio
  perdem os tris sob camisa/calça/cinto/calçado (interior erodido
  2 anéis; a faixa de borda pintada continua cobrindo fenda) e o pé
  dentro do calçado; cabeça sob cabelo/barba não subdivide no perto.
  Perto 76,1k→61,7k tris, medio 39,4k→29,6k, sem mudar a imagem
  (diff de captura antes/depois: média 0,01/255, cintura idêntica,
  pé sem os dedos vazando sob a bota).
- **LOD "distante" novo** (~12,6k tris): corpo far pintado + camadas
  reais de roupa/cabelo/barba — silhueta/cor da identidade sem o
  corpo denso. Fica entre medio (30k) e longe (4,6k).
- **LOD agressivo fora de cutscene** (`otimizacao`): protagonista
  perto (Média/Alta) / medio (Baixa); NPC perto só <3,4m (conversa/
  resgate), medio até 8m, distante até 17m, longe além (Alta).
  Orçamento de tris de personagem visível por nível
  (105k/160k/195k) rebaixa o excedente, sem tirar "medio" de quem
  está em conversa (≤3,6m). Oculto não conta nem troca.
  `definir_cutscene(true, foco)`: foco+protagonista perto, distância
  da câmera, orçamento maior (125k/185k/230k) — **integração
  pendente do gameplay** (prólogo/diálogos); sem a chamada vale a
  política de gameplay também no prólogo.
- **Sombra por distância**: proxy/malha far de personagem desliga
  além de 11/17/24m por nível (~4,3k tris de sombra cada).
- **Montagem fria**: topologia pré-calculada 1x em `_carregar()`
  (pesos suavizados, interiores, UV/ossos base, contorno) + cache
  de brutas por identidade compartilhado entre LODs (LRU 6).
  Medio frio de identidade nova 432–555ms→180–260ms; perto depois
  do medio 220–320ms (só subdivisão); distante depois do medio
  35–62ms; longe depois do distante ~1ms. Quente segue ~1ms.
- **Pré-aquecimento escalonado**: `CorpoHumano.preaquecer(opcoes)` +
  `otim.agendar_preaquecimento(callable, rotulo)` (1 tarefa/0,12s,
  dedup por rótulo) p/ aquecer Marta/Kaick/contaminados durante
  prólogo/menu — integração do gameplay pendente.
- **Adoção core/pool**: pool de nós do `otimizacao` (partículas/
  sons avulsos) agora é adaptador do `core/pool.gd` (devolução
  dupla/estranha recusada, `estatisticas()`); `tecido` ganhou pool
  de materiais por tipo (`obter_material`/`devolver_material`,
  teto 12, estado da mola resetado na devolução).

### Depois (mesmos pontos)

| ponto | antes → depois |
|---|---|
| personagem perto / medio / distante / longe | 76,1k/39,4k/—/4,5k → **61,7k/29,6k/12,6k/4,5k tris** |
| spawn, tris de personagem visível Alta | 265.855 → **183.568 (−31%)** |
| spawn Média / Baixa | 227.614/137.409 → **183.568/99.592 (−19%/−28%)** |
| montagem fria medio (identidade nova) | 432–555ms → **180–260ms** |
| troca medio→perto / medio→distante (fria) | reconstruía tudo → **220–320ms / 35–62ms** |
| build gameplay (mesma base, VM sob load) | razão **−27% a −36%** em 2 rodadas |
| cache de malhas pós-build | 747k tris/28 entradas → 525k/26 |

Spawn Alta depois: Marley perto 61,7k + família medio ~30k cada +
vizinhos longe do mundo 31k (não registrados no LOD — frente do
mundo). Contaminados (4× medio ocultos) e Marta seguem montados no
build pelo gameplay; com pré-aquecimento + LOD distante eles podem
nascer longe/distante e subir na aproximação (integração).

### Riscos / só o aparelho confirma

- Sem `definir_cutscene` no prólogo, família pode cair p/ distante
  na Baixa/Média em plano aberto (identidade de silhueta/cor fica,
  rosto vira simples). Chamar no início do prólogo e nos diálogos,
  com o foco em quem fala.
- Pop de LOD na aproximação (distante→medio a 8m, medio→perto a
  3,4m): troca quente é ~1–10ms com cache; pré-aquecer os LODs de
  quem vai ser encontrado evita o frio de 35–320ms no encontro.
- FPS/calor reais e leitura do distante a 12–17m no iPhone 13.

## Frente W (2026-12-17) — draws do cenário profundo: fusão por zona

Posse: `otimizacao.gd`, `mundo.gd`, `construtor.gd`, este doc. Os
draws que subiram com o cenário profundo (Frente R: rua 302→361,
mercado 147→186, praça 118→159 no Alto) estavam em MeshInstance
solto de malha única por peça — copa/tronco de árvore por semente,
camada de casa/bloco/mercado, lataria de carro, prop CC0, placa —
que o MultiMesh de `_fundir_estaticos` não alcança.

### Método (determinístico)

Cópia isolada do projeto, antes/depois só com os arquivos da
frente, Xvfb+opengl3, diagnóstico próprio com a mesma contagem do
`medicao.gd` (visível + `visibility_range` + frustum da AABB,
superfícies = draws, FOV 62 = teto, não o enquadramento real),
câmeras fixas spawn/rua/mercado/praça do farol (era depois) e
prólogo interior (era antes), alvo da otimização na câmera (jogador
naquele ponto), processo congelado logo após o build — sem isso
vizinho anda e LOD de personagem troca entre rodadas (o
não-determinismo que a Frente R registrou). Depois rodado 2x:
draws/tris idênticos. Números absolutos não comparam com os da
Frente R (método/alvo e árvore diferentes); vale o antes/depois.

### O que mudou

- **Fusão geométrica por zona/material** (`mundo._fundir_geometria`,
  roda no fim do `montar()`): peça estática vira 1 MeshInstance por
  célula de 20m × assinatura de material × banda de faixa × sombra
  × grupos × classe de tamanho, geometria assada no lugar (volume,
  cor, UV, normal e tangente idênticos). Assinatura em
  `construtor.assinatura_fusao`: StandardMaterial3D só funde quem
  difere no máximo no albedo (chave = todas as propriedades menos
  albedo/vertex_color; uv1_scale/offset assam no UV), albedo/tint
  vai pra cor de vértice e o material fundido vai branco +
  vertex_color; shader só o vento da folhagem (tint assado). Fora:
  emissão, heightmap, transparência alpha (alpha-scissor funde),
  billboard, personagem, animado (varal/pombo/pássaro/bandeira/
  ventilador/porta/rádio/itens/vizinho/cachorro/ave/papel no vento/
  TV/vidro de era/água/janela TV-vela/puzzle da rota). Colisão não
  é tocada (shape é irmão; 807 colisores antes e depois na cópia).
- **Era sem atravessar**: peça de era (grupo ou nome de destruição)
  funde sob raiz própria da mesma era (`FundidoGeoEraAntes/Depois`,
  `aplicar_era` liga/desliga junto); casa/farol de `_casas_era`
  fundem dentro do próprio nó (inclinação da era continua).
- **MultiMesh pequeno absorvido** (≤320 instâncias, ≤70k vértices)
  na mesma chave, em duas fases: lote só entra se todos os grupos
  das instâncias forem fundir — remover lote com instância em grupo
  não fundido apagaria geometria. Lote grande (grama/mato/pedras)
  continua instanciado + chunking da otimização. Headless o driver
  dummy não retém transform de instância e a absorção se recusa
  (origens todas zero); no aparelho/opengl absorve.
- **Faixa em bandas** (38/48/62/76/92/110/150, vale o mínimo da
  banda) + folga até a peça mais longe do centroide (teto 7m,
  `otim_faixa_extra`); `otim_tamanho` guarda a classe de tamanho
  da peça pra corte de sombra/setor da otimização continuar por
  peça, não pela célula. Marcador de faixa encolhida do setor
  interior virou meta próprio (`otim_faixa_encolhida`) pra não
  colidir com o `otim_faixa_base` do nó fundido.
- **Placa** (`construtor.placa`): faixa do texto por tamanho do
  letreiro — rua 75→48m (ilegível além disso; fundo físico fica),
  letreiro grande (mercado/UNIT) 90m.

### Depois (mesmos pontos, draws antes → depois)

| ponto | Alta | Média | Baixa | tris Alta | sombra Alta |
|---|---|---|---|---|---|
| spawn | 443→359 (−19%) | 438→357 | 403→318 | 227k→214k (−6%) | 246→206 |
| rua | 444→386 (−13%) | 428→370 | 360→312 | 201k→205k (+2%) | 278→220 |
| mercado | 237→201 (−15%) | 235→200 | 206→185 | 105k→105k (−0%) | 150→116 |
| praça do farol | 166→135 (−19%) | 164→134 | 145→118 | 89k→85k (−4%) | 117→90 |
| prólogo interior | 389→315 (−19%) | 383→309 | 318→248 | 205k→208k (+2%) | 209→165 |

Cena gameplay: MeshInstance 1.355→1.242, MultiMesh 183→83
(instâncias 4.628→2.988 absorvidas), materiais 673→615, nós
4.552→4.341, colisores 807 iguais. Preço honesto: tris de malhas
únicas 579k→642k (+63k, ~9MB de vértice estimado pela expansão de
instância) e tris contados na Baixa sobem até +18% no mercado
(77k→91k, ainda abaixo dos 105k da Alta; escala 0,65 protege o
fill) — AABB da célula entra no frustum desenhando peça fora do
enquadramento, e o harness conta caixa grande de forma
conservadora. Na Alta tris ficam −6% a +2% por ponto.

### Testes e capturas

- Diagnóstico antes/depois ×2 determinístico, zero SCRIPT ERROR;
  era depois/antes e nível Alta/Média/Baixa em cada ponto (o
  próprio diagnóstico troca era e nível). Boot headless do menu
  zero SCRIPT ERROR; parse dos 3 arquivos limpo. Na árvore real
  integrada (com a Frente V em paralelo) o mesmo diagnóstico deu
  rua 389/mercado 202/praça 135 no Alto, zero SCRIPT ERROR.
- Capturas Xvfb 960×540 antes/depois (spawn/rua/mercado/praça/
  prólogo) em `~/workspace/frente-w-capturas/`: cena idêntica a
  olho (copa/tronco, casa, carro, mercado, UNIT, ixora, interior);
  diff de pixel do miolo ~5/255 médio é exposição adaptativa/HUD
  entre as duas rodadas, não geometria. Câmera da praça cai dentro
  de geometria nos dois lados (ponto serve pra contagem, não foto).

### Riscos / só o aparelho confirma

- Copa fundida perde a micro-rotação do `_process` (±0,02 rad) e a
  fase/peso do vento no shader passam a ser da célula: balanço
  continua, dessincronizado por zona em vez de por árvore. Conferir
  no iPhone se árvore vizinha balançando junto incomoda.
- Triplanar assado: padrão de textura de parede/telha desloca de
  fase (densidade igual, ruído procedural) — captura não mostrou
  diferença legível; conferir fachada de perto no aparelho.
- Peça na borda da banda de faixa pode sumir até ~10m antes da
  faixa original dela (mínimo da banda + folga do centroide);
  placa de rua some o texto a 48m (fundo fica). Pop percebido só
  andando no aparelho.
- FPS/calor reais e se o ganho de draw (~−15% no Alto) aparece no
  A15 com o enquadramento real (FOV 46) — harness é teto FOV 62.

## Frente AO (2026-12-17) — streaming/build/setor

Posse: `otimizacao.gd`, `construtor.gd`, este doc. Método: diagnóstico
próprio em cópia isolada (Xvfb+opengl3, FOV 62 = teto, processo
congelado após o build, alvo nos pontos spawn/rua/mercado/praça do
farol era depois + prólogo interior era antes, níveis 2/1/0, HOME
limpo por rodada — checkpoint/config persistidos mudam o estado e
quebram o determinismo; com HOME limpo o depois rodou 2x idêntico).
VM compartilhada com outras frentes e reiniciada no meio (cópia do
antes perdida): tempos absolutos de build variam com o load e a base
de personagem/gameplay andou entre antes/depois — valem contagens,
razões e o quente×frio. llvmpipe/VM ≠ iPhone 13.

### Profile de build (etapas, processo fresco)

| etapa | antes | depois | leitura |
|---|---|---|---|
| CC0: catálogo + 19 templates | 1.421ms (load alto) | 698ms; quente 0ms | parse é 1x/sessão; aquecer no menu tira do build do gameplay |
| `mundo.montar()` sozinho | 16,3s | 12,5s | maior fatia do build; fusão+kit+CC0 dentro |
| Marley perto (frio) | 1,62s | 1,30s | cache de corpo quente cai pra ~ms |
| áudio menu (violino+vento+grilos) | 94ms quente (disco) | 4,81s frio (HOME limpo) | 1ª abertura sintetiza; depois cache em disco |
| menu build | 4,79s frio / 1,47s quente | 11,1s frio HOME limpo / **0,33s quente** | menu NÃO constrói o mundo do gameplay (só a praça dele) |
| gameplay build | 24,4s frio / 6,5s quente | 26,2s frio HOME limpo / **2,0s quente** | frio = síntese de áudio + texturas + personagens + mundo, sob load |
| auditoria otimizacao | 123–291ms | 53–171ms | 1 varredura só (chunking na mesma passada) |
| troca de era `aplicar_era`+`reavaliar` | 53+65ms / 22+97ms | 34–89 + 92–170ms (load) | hitch de era segue existindo: é varredura de árvore, não frame de jogo |
| `definir_nivel` | 6–8ms | 8–16ms (load) | troca de nível não é hitch |

Menu abre rápido no quente e não monta o bairro; o congelamento que
sobra é o `change_scene` síncrono pro gameplay (build procedural no
`_ready`): sem tela de carregamento escalonada (frente gameplay/menu)
o jogador vê o menu congelado pelo tempo do build frio. Mitigações
prontas pra integração: `Construtor.cc0_aquecer()` durante o menu
(move ~0,4–0,7s de parse CC0 pra fora do build) e o pré-aquecimento
de personagens já agendado no prólogo. Pré-aquecimento auditado e
corrigido: tarefa cara (medido 509ms sob load) espaça a próxima
(intervalo 0,12→até 0,6s pelo custo), frame pesado (>34ms) não ganha
tarefa, rótulo é liberado ao executar (reagendar volta a aquecer),
callable inválida é pulada e a fila tem teto 64.

### O que mudou

- **Folga anti-pop da fusão** (`otimizacao._aplicar_faixas`): banda
  de faixa da Frente W (76 guardava peça de até 90m, 92→110, 110→140)
  ganha folga por banda (0,5/2/2/3,5/4,5/5m) + margem de histerese
  proporcional. Metade da perda custava +3% de draw no spawn
  (medido e rejeitado); 1/4 + margem cobre o pop sem devolver draw.
- **Setor coerente com a faixa**: limite do setor decorativo =
  max(raio do setor, faixa do nó no nível) com teto raio+25m —
  fundido/decorativo não some pelo setor antes da própria faixa.
  Chunk de MultiMesh ganha folga de meia célula (teto 12m) na faixa:
  instância da borda não some com o centro da célula longe.
- **Sombra por distância**: detalhe <1,4m projeta até 28/38/50m e
  médio <2,6m até 45/60/80m (Baixa/Média/Alta), histerese 6m, tick
  de setor. Estrutura, personagem e quem a regra de tamanho/material
  desligou não religam por distância.
- **Automática sem oscilar**: subir de nível exige pedido sustentado
  por 3s nesta camada (descer imediato, manual imediato) — a escala
  cruzando 0,92 no Config ligava/desligava faixa/sombra/partícula em
  ciclo de poucos segundos. Recomendação pro Config (fora da posse):
  banda de histerese no limiar (sobe ≥0,92, desce de nível <0,88).
- **Memória/caches com teto** (`construtor`): malhas 1024, formas
  384, materiais 1280, texturas 64, assinatura de fusão 1024, tint
  CC0 256 (uso medido: 489/165/532/1/467–487/44 — assinatura cresce
  ~20 por rebuild de gameplay, agora despeja e recalcula igual).
  Cheio = não guarda o novo, nunca despeja o compartilhado em uso.
- **Bug de identidade corrigido**: cache de assinatura de fusão e de
  textura comprimida CC0 eram chaveados por `instance_id` puro —
  id reciclado após troca de cena herdaria assinatura/cor/textura de
  outro material. Agora valida com WeakRef. Assinatura só inclui
  propriedade fora do padrão (chave curta, hash barato por peça;
  semântica idêntica) e `Malha.absorver` pré-dimensiona e escreve
  por índice (laço quente da fusão, saída idêntica).
- **CC0 solta o base64**: template pronto apaga o `glb_b64` do
  catálogo (~3,8MB dos 19 modelos não ficam na RAM a sessão toda;
  `b64_pendente` no `cc0_stats`). Novo `cc0_liberar()` solta
  templates/tints/texturas/catálogo sob pressão de memória
  (instância viva não quebra; próximo uso relê o JSON). Colisão CC0
  usa shape cacheada. `otimizacao._exit_tree` solta registros/
  pools/fila e desassina o Config; `reavaliar` poda personagem/feixe
  morto; interior registrado não duplica.

### Depois (mesmos pontos; draws antes→depois, sombra Alta)

| ponto | Alta | Média | Baixa | sombra draw Alta | sombra tris Alta |
|---|---|---|---|---|---|
| spawn | 402→400 | 401→389 | 390→363 | 209→154 (−26%) | 113,9k→87,5k |
| rua | 428→425 | 417→418 | 376→377 | 220→168 (−24%) | 109,9k→88,0k |
| mercado | 215→217 | 215→217 | 205→205 | 116→94 (−19%) | 52,1k→41,0k |
| praça | 124→124 | 124→121 | 114→107 | 84→67 (−20%) | 46,5k→39,5k |
| prólogo | 343→332 | 340→326 | 301→289 | 135→74 (−45%) | 87,6k→53,0k |

Tris Alta estáveis (spawn 308k→308k, rua 208k→210k, mercado
107k→108k, praça 73k→75k, prólogo 288k→285k; base de personagem
andou entre as rodadas). Partículas seguem no teto 220/450/800 com
rateio (fator 1,0 medido). Memória estática VM: menu ~46MB pós-free,
gameplay ~118–157MB montado e ~134MB pós-free (caches quentes
intencionais: construtor 489 malhas/532 materiais, corpo ~515k tris
de cache, CC0 19 templates sem base64). Boot headless menu e
gameplay: 0 SCRIPT ERROR; diagnóstico completo 0 SCRIPT ERROR.

### Riscos / só o aparelho confirma

- Pop residual da banda: folga cobre ~1/4 da perda + margem; peça
  de faixa 90m na banda 76 ainda pode sumir alguns metros antes do
  original andando pra longe — conferir rua/praça no iPhone.
- Sombra de detalhe desligando a 50m (Alta) com histerese: se o
  corte for lido em sombra de árvore/carro médio, subir
  `DIST_SOMBRA_DETALHE` (uma constante).
- Build frio de primeira abertura (áudio sintetizando + texturas +
  mundo) é o maior congelamento; só o iPhone diz quanto, e a tela
  de carregamento escalonada é integração de gameplay/menu.
- FPS/calor reais e se a Automática assentou sem oscilar no A15.

## Frente AU (2026-12-17) — histerese da Automática + extremos de config

Posse: `scripts/configuracoes.gd`, esta seção. Implementa a
recomendação da Frente AO: banda de histerese no limiar do Config —
sobe pra Alta com escala ≥0,92, só sai abaixo de 0,88 (Média: sobe
≥0,75, sai abaixo de 0,71; banda 0,04 > passo de subida 0,03).
Manual Baixa/Média/Alta intacto (0,65/0,85/1,0), Automática 0,55–1,0
mirando 60fps, interface nunca reduzida, tetos iPhone 13 iguais.
Ritmo: desce na 1ª avaliação ruim (janela 0,5s, FPS médio <56, passo
proporcional 0,05–0,20), sobe +0,03 só com folga sustentada (FPS
>58,5 por 4 avaliações = 2s); entre 56 e 58,5 é zona morta. Entrar
na Automática vindo de manual reinicia em 0,85/Média; permanecer
nela entre cenas preserva a adaptação. Hitch único não despenca a
escala: frame >0,25s reseta a janela sem amostrar e a pior amostra
de cada janela sai da média; delta NaN/INF/negativo é ignorado.

Sinais só em mudança efetiva: `aplicar_qualidade` reaplica recursos
sempre (cena nova), mas `qualidade_mudou` só emite se o nível mudou
ou entrou ouvinte novo desde a última emissão (menu voltando do
gameplay conecta e chama aplicar pra sincronizar atmosfera/sombra do
farol — sem isso ele ficaria com default). `definir_*` repetido já
era no-op.

Extremos: tipo errado/fora de faixa em arquivo (novo, legado ou
backup) cai em clamp/padrão sem apagar vizinho válido; campo
desconhecido de build futura é preservado na regravação; arquivo de
versão futura é recusado na leitura e NÃO é sobrescrito ao salvar
(opções valem em memória, aviso 1x no log); principal corrompido lê
backup e o próximo `salvar()` repara o principal; tudo corrompido
mantém opções em memória. Atribuição direta fora de faixa é limitada
por setter (qualidade 99→3, volume NaN→padrão etc.). `salvar()`
repetido sem mudança é no-op (não reescreve nem rotaciona backup;
arquivo apagado por fora é regravado; carregar+salvar sem mudança
também é no-op).

Medições (harness headless temporário, sequência FPS simulada
chamando `_process`, HOME limpo): 58 PASS, 0 SCRIPT ERROR; regressão
`teste_core` 125 PASS. Subida a 60fps sustentado de 0,85/Média:
Alta em 9,5s incluindo aquecimento de 3s (escala 0,94, 1 emissão);
alternar 60/57fps por 20s em Alta: 0 trocas de nível; pairar escala
0,88–0,93 (e 0,71–0,76): 1 troca só, a subida inicial. Descida:
30fps de Alta pra Baixa em 1,0s (emissões Média, Baixa), piso 0,55;
50fps sai da Alta em até 1,0s (janela de avaliação); recuperação a
60fps sobe Média→Alta com 1 emissão por nível, sem oscilar. Só o
iPhone 13 confirma se a Automática assentou sem oscilar no A15 com
carga real (a camada da otimização ainda exige 3s sustentados pra
subir de nível, por cima desta banda).

## Frente BP (2026-12-17) — medição final da Operação Marley

Posse: `scripts/otimizacao.gd` (sem correção — ver veredito) e esta
seção. Nada publicado. Método: cópia isolada da árvore (manifest md5
conferido antes/depois; mundo editado em paralelo durante a rodada
foi recopiado e a medição refeita — a tabela é da cópia final, com a
integração CC0 da Frente BV já dentro), HOME isolado fora do `/tmp`
(cheio), Xvfb+opengl3 com `disable_3d` (llvmpipe renderizando a cena
cheia levava dezenas de segundos por frame e estourou 900s só
esperando frame; a contagem é manual e o driver continua retendo
transform de MultiMesh). Estado **real** da cena: gameplay usa a
`Otimizacao` que ele mesmo cria (sem a segunda otimização artificial
do `medicao.gd` antigo) e o menu mede como o jogo é (só Config, sem
otimização — linha artificial separada abaixo). Contagem da mesma
família W/AO: visível + `visibility_range`+margem + frustum da AABB,
superfícies = draws, tris reais × instâncias, FOV 62 (teto, não o
enquadramento FOV 46 real), sombra do sol à parte (1 conjunto de
passes; PSSM2 real redesenha por split). Diferença declarada:
`SHADOWS_ONLY` fora do passe principal na tabela; a comparação com
W/AO usa a contagem compatível que o inclui (spawn Alta 432 draws /
373.685 tris compatíveis vs 429 / 360.536 da tabela). Sequência fixa
spawn→rua→mercado→praça (era depois, família do prólogo ainda em
cena no spawn = pior caso histórico) e prólogo interior (era antes)
por último, Alta→Média→Baixa em cada ponto, cena congelada após o
build, alvo da otimização na câmera do ponto. Praça: câmera
(56; 2,1; 27)→(63; 5; 33) — a coordenada exata de W/AO não ficou
registrada, delta da praça é indicativo. Rodado 2× na cópia final:
contagens idênticas nos 15 pontos do gameplay (e menu idêntico em 3
rodadas). VM compartilhada (load 1–6, outras frentes): tempos de
parede são teto pessimista; llvmpipe/VM ≠ iPhone 13 — valem
contagens e razões.

### Tabela final (draws/tris do passe principal)

| ponto | nível | draws | tris | sombra draws/tris | materiais | partículas (sist/emit) | personagem tris (n) |
|---|---|---|---|---|---|---|---|
| menu | Alta | 376 | 130.974 | 148 / 43.654 | 118 | 6 / 434 | 0 (0) |
| menu | Média | 376 | 117.842 | 148 / 43.654 | 118 | 6 / 304 | 0 (0) |
| menu | Baixa | 306 | 100.498 | 0 / 0 | 108 | 2 / 108 | 0 (0) |
| spawn | Alta | 429 | 360.536 | 222 / 122.136 | 335 | 1 / 130 | 189.475 (6) |
| spawn | Média | 426 | 324.877 | 144 / 72.015 | 334 | 1 / 91 | 157.010 (6) |
| spawn | Baixa | 411 | 266.878 | 0 / 0 | 329 | 0 / 0 | 106.511 (6) |
| rua | Alta | 386 | 227.849 | 214 / 118.607 | 233 | 4 / 254 | 14.950 (3) |
| rua | Média | 379 | 217.631 | 191 / 101.216 | 231 | 5 / 283 | 14.950 (3) |
| rua | Baixa | 336 | 187.263 | 0 / 0 | 209 | 3 / 83 | 14.950 (3) |
| mercado | Alta | 218 | 146.292 | 115 / 66.566 | 166 | 2 / 166 | 5.906 (1) |
| mercado | Média | 217 | 139.424 | 102 / 55.885 | 165 | 2 / 116 | 5.906 (1) |
| mercado | Baixa | 208 | 128.552 | 0 / 0 | 159 | 1 / 6 | 5.906 (1) |
| praça do farol | Alta | 112 | 63.130 | 73 / 37.652 | 84 | 0 / 0 | 0 (0) |
| praça do farol | Média | 110 | 56.030 | 69 / 34.480 | 83 | 0 / 0 | 0 (0) |
| praça do farol | Baixa | 100 | 50.398 | 0 / 0 | 78 | 0 / 0 | 0 (0) |
| prólogo interior | Alta | 343 | 268.659 | 85 / 66.870 | 285 | 0 / 0 | 131.602 (8) |
| prólogo interior | Média | 340 | 268.653 | 83 / 66.798 | 285 | 0 / 0 | 131.602 (8) |
| prólogo interior | Baixa | 315 | 221.342 | 0 / 0 | 277 | 0 / 0 | 84.625 (8) |

Cena: menu 592 nós, 392 MeshInstance + 19 MultiMesh (3.218
instâncias), 131 materiais, 133 texturas ≈ 6,3MB, 8 sistemas de
partículas (674 emitindo na Alta, cena inteira). Gameplay era
depois: 4.700 nós, 1.315 MeshInstance + 93 MultiMesh (3.249
instâncias), 827 colisores, 883 materiais, 206 texturas ≈ 33,9MB
em RGBA na VM (no iOS o construtor comprime CC0 pra ASTC 4x4:
ordem de 8–9MB), 876 malhas únicas / 702k tris, 10 sistemas de
partículas, CC0 catálogo 45 / templates 45 / 107 instâncias /
base64 pendente 0. Auditoria da otimização 56–80ms, 717 setores
(825 na era antes), 14 luzes posicionais gerenciadas (0–2 ativas
nos pontos, teto 2/4/6 respeitado).

### Delta vs W/AO: volume novo, não regressão da otimização

Comparando a contagem compatível (com `SHADOWS_ONLY`) na Alta com a
AO: draws spawn +8%, rua −9%, mercado +0%, praça −10%, prólogo +5%;
tris spawn +21%, rua +8%, mercado +35%, praça −16%, prólogo +0%;
sombra draws +9% a +44% e sombra tris +26% a +62% fora da praça
(−5%). Contra a W os draws voltaram ao patamar dela em rua/mercado
e ficaram acima em spawn/prólogo. Leitura com prova A/B: só a
integração CC0 da BV (medida antes/depois na mesma sessão de
trabalho) somou +22 draws / +27,6k tris de mundo no spawn, +16 /
+31,2k na rua, +15 / +28,0k no mercado e +25 / +22,2k no prólogo,
com tris de personagem **idênticos** e praça inalterada — ou seja,
o delta é volume colocado (interior/CC0 45, cenário profundo,
praça AR), consumindo parte do ganho de sombra da AO, não
regressão do `otimizacao.gd`. O corte de sombra por distância
segue funcionando onde deve: praça Alta desliga 107 sombras de
detalhe/médio por distância (210 na Baixa), spawn Média corta a
sombra pra 144 draws / 72k tris (−41% de tris vs Alta). Menu com
otimização artificial (comparável ao histórico 450/430/345 draws):
390/384/303 draws (−11% a −13%) mas 126,8k/112,8k/94,0k tris
(+30% a +54% de volume da praça do menu) e sombra Alta 124 draws
(−25%) / 42,9k tris. No menu **real** a Média não alivia draws nem
sombra (376/148, igual à Alta; só tris de vegetação, partículas e
escala caem) porque o menu não instancia a otimização — integrar
isso é posse do menu; a linha artificial mostra o tamanho do
prêmio (sombra Média 104 vs 148 draws).

### Orçamentos conferidos

- **LOD de personagem**: spawn Alta 3 perto / 193,6k de 195k do
  orçamento (família em conversa na casa; no jogo real pós-prólogo
  ela está escondida e no prólogo vale cutscene com teto 230k),
  Média 160,6k (piso de conversa, +0,4% sobre 160k), Baixa 103k de
  105k. Prólogo sem cutscene no harness: 119k (Alta/Média, LOD
  idêntico — Média alivia por escala 0,85, não por personagem),
  69k na Baixa. Rua/mercado/praça: só Marley perto no orçamento
  (76,8k), personagem visível no frustum 0–15k.
- **Partículas**: teto 220/450/800 respeitado em todos os pontos
  (máximo de cena 552 na Alta, mercado; fator de orçamento 1,0 —
  a base já cabe, quem manda é o ratio 0,35/0,7/1,0).
- **Automática (AU)**: aqui só níveis manuais; a histerese segue a
  medição da AU (58 PASS) + 3s sustentados desta camada pra subir.

### Build e memória

Build quente de verdade (2ª montagem no mesmo processo, caches
estáticos quentes — o estado menu→gameplay do jogador): menu
0,24–0,39s, gameplay 1,4–2,1s nesta VM (AO: 0,33s / 2,0s —
comparável). Processo fresco com HOME quente: menu 1,4–4,9s,
gameplay 10,1–21,5s de parede sob load de outras frentes (o
primeiro build do gameplay paga parse CC0 dos 45, personagens e
mundo; o pré-aquecimento do menu move parte disso pra fora do
caminho). HOME limpo (1ª abertura, síntese de áudio + texturas,
load alto): menu 27,1s, gameplay 46,6s de parede na VM — teto
pessimista, não previsão pro A15. Memória estática VM: menu
~53MB; gameplay 115–140MB logo após montar e 250MB (depois) /
294MB (antes) após a medição encher os caches de LOD (corpo 31
entradas / 620k tris de cache, construtor dentro dos tetos da AO,
áudio PCM 1,9MB). VRAM do llvmpipe (105–110MB) não é a do iPhone.
O risco de memória é cache+textura, não vazamento: tetos existem,
`cc0_liberar()` existe e ninguém chama — se o aparelho acusar
pressão, é o primeiro botão.

### Veredito e boot

Nenhuma regressão clara e segura pra corrigir no
`otimizacao.gd`: orçamentos, tetos, setores e corte de sombra se
comportam como projetado; o custo que subiu é volume novo
medido. Mexer em constante de LOD/sombra sem o aparelho trocaria
pop/identidade por número de harness — não feito. Boot menu e
gameplay (headless 240/300 frames + menu em Xvfb): exit 0, **0
SCRIPT ERROR**; harness completo idem nas duas rodadas. Só o
iPhone 13 confirma: FPS/calor por nível com FOV 46 real
(principalmente spawn/prólogo na Alta e o menu na Média sem corte
de sombra), se a Automática assenta, tempo real do primeiro build
e pressão de memória com os caches cheios.


## Atualização posterior — integração do menu (2026-12-18)

A medição BP acima descreve o menu **antes** da integração. O menu agora
instancia `Otimizacao` depois de montar e fechar seus lotes, usando a câmera
móvel como alvo. O módulo passa a gerenciar setores decorativos, orçamento de partículas e
orçamento de luzes posicionais. As faixas explícitas já definidas pelo menu
são preservadas: `definir_faixas_externas(true)` impede que o otimizador
invente cortes genéricos que poderiam apagar o skyline no horizonte. Lua,
nuvens, estrelas e pássaros também ficam isentos dos setores de gameplay.

As sombras continuam sob responsabilidade do catálogo específico do menu:
`definir_sombras_externas(true)` faz o otimizador preservar `cast_shadow`
e não executar seu corte por distância. O menu também mantém seus
`cull_mode` autorais: `definir_backface_externo(true)` evita reescrever
materiais e evita a consulta de superfícies no renderer dummy. O catálogo do menu é montado depois
do chunking, para incluir os novos lotes. O spot e o brilho do farol ficam
isentos do orçamento genérico de luzes, pois são elementos de identidade da
cena.

O smoke test do menu e a suíte específica passaram na CI (Godot 4.3):
boot da cena principal concluído, teste de propriedade de sombras/faixas
2/2. A execução completa passou 301 checagens (core 125, sistemas 65,
IA+integração 109, otimizador 2), sem `SCRIPT ERROR`. O renderer dummy
do modo headless ainda imprime mensagens `Parameter "m" is null` durante
o boot, e o teste core mantém o aviso de três recursos em uso ao sair.
**Ainda não há medição pós-integração** de draws/FPS nem validação no
iPhone 13; não atribuir ganhos numéricos à mudança.
