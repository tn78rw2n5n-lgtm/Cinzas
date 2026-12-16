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
