# 500 melhorias — Onda 2, frente voz/áudio (itens 201–275)

75 melhorias reais sobre a Frente A/200 (itens 1–50 de
`atualizacoes-200-voz.md`), sem repetir os 129 de
`atualizacoes-50.md`/`atualizacoes-50b.md`. Roteiro/falas
intactos — a voz interpreta o texto, não reescreve. Cada item é
mudança audível/mensurável verificada em
`docs/ferramentas/qa_500_voz.tscn` (headless, 83 PASS / 0 FAIL
na rodada; regressão `qa_200_voz` 81 PASS / 0 FAIL). Limite honesto:
síntese formante **não é dublagem humana** — aprofunda prosódia,
consoantes e formantes, mas continua vocalização provisória até
gravação real entrar pela convenção `audio/vozes/` (item 40 da
rodada anterior). Voz é cache em memória; sons novos usam chaves
novas de disco — nenhum som existente mudou de chave,
`VERSAO_CACHE_DISCO` segue 1.

## Fonética pt-BR na voz (201–210)

201. Ditongo desliza o formante: a sílaba mistura a wavetable da vogal forte pra fraca ao longo dela ("pai" a→i, "pau" a→u) — QA destino do ditongo detectado e PCM distinto de monotongo
202. Vogal nasal de verdade (ã/õ/ẽ/ĩ/ũ e vogal+m/n): formante nasal reforçado 2,6× e anti-formante ~500 Hz roubando energia — QA flag nasal e PCM distinto de "mau"
203. "ch" /ʃ/ mais grave e cheio que "s" /s/: cor de ruído por fricativa (ch palatal grave, s sibilo agudo, f sopro difuso) — QA energia aguda "cha" < "sa"
204. Dígrafos "lh" /ʎ/ e "nh" /ɲ/ como som único com formante palatal ~2,3 kHz — QA códigos 1002/1003 e PCM distinto
205. "rr" e "r" inicial vibrante forte (oclusões profundas ~25 Hz), distinto do "r" brando intervocálico — QA código 1004 e PCM "carro"≠"caro"
206. Plosiva sonora (b/d/g) com barra de vozeamento na oclusão e VOT menor; surda (p/t/k) com silêncio, estouro maior e aspiração — QA RMS do início "ba" > "pa"
207. Fricativa sonora vozeada (v/z/j escala 0,55–0,6 sob o ruído) vs surda (f/s escala 0,35) — QA RMS do início "va" > "fa"
208. Coda nasal (bem/também): murmúrio ~250 Hz na cauda da sílaba e vogal nasalizada — QA coda detectada e PCM distinto
209. Coda "s" (mas/três): sibilo crescente na cauda com a vogal recuando — QA energia aguda "mas" > "má"
210. Coda "r" (mar/sair): vibração curta na cauda — QA coda detectada e PCM distinto

## Prosódia (211–218)

211. Acento lexical pt-BR: acento gráfico manda, terminação i/u/l/r/z/x/ão/õe é oxítona, resto paroxítona (antes era sempre penúltima) — QA tônica de sofá/mesa/papel
212. Palavra-função átona (de/a/o/que/pra/com…) comprimida no ritmo (peso 0,62, sem acento) — QA frase de funções bem mais curta que sílabas cheias
213. Coarticulação: o formante desliza da vogal anterior nos primeiros 25% da sílaba, sem degrau entre vogais — QA maior salto entre amostras abaixo do limiar
214. Reset entoacional: a declinação da frase recomeça após pausa longa (grupo entoacional novo sobe de novo) — QA f0 depois da vírgula não desaba
215. Ênfase de palavra em caixa alta no meio da frase ("MUITO"): f0, duração e ganho só nela, sem virar grito total — QA duração maior e PCM distinto
216. Hesitação com reticências no meio: f0 suspenso (não cai) + respiração na pausa — QA duração maior que com vírgula
217. Pergunta QU- (quem/onde/como/por que/cadê) cai no final; pergunta sim/não sobe em rampa — QA f0 final sim/não > QU-
218. Enumeração: item antes da vírgula sobe suspensivo, só o último pousa — QA PCM/duração distintos da frase sem vírgulas

## Emoção, respiração e formantes (219–226)

219. Sussurro (emoção nova): quase sem vozeamento (0,10), o ar moldado pelos formantes carrega a fala — QA energia aguda acima do neutro, sem clipping
220. Choro contido (emoção nova): soluço quebra envelope e f0 em saltos irregulares ~3,7 Hz sobre a tristeza — QA variância de envelope maior que tristeza
221. Falando e rindo (emoção nova): pulsos de risada ~5,5 Hz sobre a fala com f0 quicando junto — QA variância de envelope maior que alegria
222. Pensativo (emoção nova): ritmo lento, pausas 1,75× e final suspenso (a frase não pousa) — QA duração > neutro
223. Respiração inicial: fala longa ou emocional começa com o fôlego entrando, dentro do tempo da legenda (não vaza no intervalo) — QA RMS inicial da fala longa > curta, duração cabe na legenda
224. Suspiro final: tristeza/cansaço/carinho/choro/pensativo soltam o ar na cauda em vez de silêncio digital — QA RMS da cauda > neutro
225. Presença F4/F5 por perfil (derivada do brilho: Marquise corta na mix, Amaric quase não) + largura de banda de formante por emoção (medo estreita 0,68, carinho alarga 1,32) — QA agudo Marquise > Amaric
226. Inclinação espectral dentro da sílaba: ataque brilhante, fim escuro (passa-baixa que fecha ao longo da vogal) — QA agudo do início ≥ fim da vogal longa

## Personagem, inferência e canais (227–236)

227. Perfil do Ray: calmo demais pra situação — f0 118 Hz, faixa de entonação estreita (0,045), ritmo medido; a pista é o controle, não voz de vilão — QA legenda `RAY:` resolve, faixa < Marley
228. Perfil de criança (rua/sacada): f0 258 Hz, formantes curtos de trato vocal pequeno, faixa larga — QA f0 medido > 200 Hz
229. Inferência respeita negação: "não corre" não é urgência, "não é perigo" não é medo (janela de negação antes do termo) — QA 3/3 casos
230. Intensidade inferida da escrita (`intensidade_inferida` 0–1): "!" repetido, caixa alta e reforços sobem ganho/f0 na emoção "auto"; jornalista tem teto 0,55 — QA monotônica e teto da TV
231. Blend de emoções `"medo+tristeza"`: parâmetros interpolados (média) — QA duração entre as duas emoções puras
232. Transição de emoção `"neutro>medo"`: f0/faixa/sopro/ataque deslizam ao longo da fala — QA PCM distinto e f0 do fim ≥ início
233. Estados físicos da voz (`voz_fala_estado`): ferido, doente (nasal extra), frio (tremor de queixo 13 Hz) e sem_folego por cima de perfil+emoção — QA 4 PCM distintos, sem_folego mais longo
234. Canal "parede": voz do outro cômodo, passa-baixa forte sem chiado — QA agudo e RMS abaixo da presença
235. Canal "telefone": bandpass estreito + compressão dura, limpo (sem o chiado do rádio) — QA agudo entre parede e presença
236. Canal "eco_rua": voz longe com eco da fachada do outro lado (~180 ms, abafado) — QA energia na cauda acima da presença

## Trilha leve noite/café (237–247)

237. Trilha de violão dedilhado original em lá menor (Am–F–C–E, 20 s loop): frases com respiro nos compassos pares e melodia esparsa nas cordas agudas — QA loop/RMS/pico/emenda contínua
238. Piano sintetizado (harmônicos inarmônicos de corda rígida, martelo de feltro, decay por altura) com pedal de ressonância simpática — QA cauda com pedal > seco
239. Trilha de piano melancólico original (melodia que pergunta e não pousa, notas longas com pedal, mesma progressão) — QA loop/RMS/pico/emenda
240. Camadas da trilha (`trilha_noite_cafe("violao"|"piano"|"completa")`) pra integração cruzar casa→janela — QA 3 camadas distintas
241. Stingers de cena: "saudade" (foto/objeto, violão+piano pousando) e "tensao" (janela/rua, grave+dissonância leve) — QA distintos, sem clipping
242. Harmônico natural do violão (dedo leve na 12ª casa): sine cristalino uma oitava acima, decay longo — QA agudo e cauda audível
243. Violão abafado (palma na corda): batida rítmica seca de decay curtíssimo — QA cauda abaixo do acorde aberto
244. Controlador da trilha (`criar_trilha_noite`): duas camadas com crossfade por peso de piano (0=casa, 1=janela/café), entrada/saída suaves e parada limpa — QA estado ganho/peso/dB e sair para
245. Ducking da trilha sob diálogo assimétrico: −9 dB com ataque ~80 ms e retorno ~1,2 s (não bombeia) — QA duck cai rápido e volta devagar
246. Xícara de café: pegar (cerâmica + líquido balançando), pousar no pires e colher mexendo (tilintar circular) — QA 3 ações distintas
247. Sorver o café: líquido subindo, gole e suspiro leve — o som da pausa na janela — QA duração/RMS

## Rua viva da sacada (248–257)

248. Moto passando ao longe com Doppler: giro sobe até a passagem e o tom cai depois dela, eco da rua — QA f0 da passagem > depois
249. Carro freando ao longe: motor desacelera, freio chia agudo e para (porta no fim) — QA agudo do freio > motor
250. Crianças embaixo da sacada: vozes perto, bola quicando no asfalto e risada curta — QA distinto das crianças de longe
251. Cachorro perto: latido presente, sininho da coleira e patas entre latidos — QA distinto do cachorro de longe
252. Sininho de bicicleta passando: dois toques, corrente e pneu sumindo — QA agudo/RMS
253. Vizinhos conversando na janela ao lado: duas vozes abafadas alternando turnos com risada no meio, zero palavra inteligível — QA energia nos dois turnos
254. Torcida de futebol na TV do vizinho: murmúrio que incha no lance, grito coletivo e apito longe — QA RMS do lance > murmúrio
255. Ônibus ao longe: diesel grave, freio de ar chiando e porta pneumática — QA agudo do freio de ar > diesel
256. Loop da rua à noite (emissor `rua_noite`): trânsito de fundo, voz longe ocasional, grilos fracos e folha ao vento — QA loop 13,4 s/RMS
257. Loop da árvore da rua (emissor `arvore_rua`): copa ao vento em rajadas, galho rangendo, grilo perto; emissores da rua registrados com alcance de bairro — QA loop e emissores criados

## Casa à noite por cômodo (258–262)

258. Cozinha à noite (emissor `cozinha_noite`, bus Interior): geladeira em ciclo, torneira pingando na pia e relógio da sala ao fundo — QA loop/RMS/emissor
259. Quarto à noite (`quarto_noite`): ventilador, rua abafada pela janela fechada e grilo vazando — QA idem
260. Banheiro à noite (`banheiro_noite`): gota com eco de azulejo, cano estalando e exaustor grave — QA idem
261. Garagem à noite (`garagem_noite`): lâmpada fluorescente zumbindo (120 Hz), rua abafada pelo portão e metal esfriando — QA idem
262. Sacada à noite (`sacada_noite`, exterior): vento, grilos, trânsito e voz longe de cima — QA idem; os 5 cômodos têm PCM distinto

## Inspeção, TV e rádio (263–270)

263. Inspeção de foto no álbum: página virando com papel e plástico da foto — QA RMS/pico
264. Tocar no quadro: dedo no vidro, depois na moldura de madeira — QA idem
265. Corda solta do violão encostado: corda desafinada vibrando com pitch escorregando ao encostar — QA idem
266. Grade do papagaio: bico batendo na grade, asa e chamado curto — QA idem
267. TV ligando: clique, estática curta e o jornal entra — QA energia do jornal após a estática
268. TV desligando: clique, colapso de pitch do tubo e silêncio — QA RMS do fim < início
269. Trocar de canal: burst de estática, vinheta do canal novo e voz entrando — QA agudo da estática > vinheta
270. Sintonizar o rádio: chiado varrendo, fragmentos de música e voz passando, estação pousando com vinheta — QA duração/RMS

## Ducking e performance/cache (271–275)

271. Ducking por prioridade (`criar_duck_prioridades`): voz (3) > inspeção (2) > trilha (1) > ambiente (0), cada nível acima abaixa ~7 dB, ataque ~70 ms e retorno ~900 ms por fonte — QA ganhos sob voz e retorno lento
272. Cache de voz com teto também em bytes (6 MB, além das 24 entradas, despejo LRU) e cache de trim LRU de verdade (antes limpava tudo ao encher) — QA entradas/bytes dentro do teto e mesma instância de trim após outros
273. Pré-aquecimento de voz incremental (`enfileirar_voz_lote` + `preaquecer_voz_passo`): uma fala por passo/frame, nunca a fila inteira num frame — QA fila 3→2→0
274. Métricas de tempo de síntese de voz (total, média, contagem) em `metricas_voz` pra integração decidir qualidade — QA média abaixo de 450 ms
275. Pré-aquecimento do pacote da onda (`preaquecer_500_voz`): trilha, stingers, café, rua, cômodos, inspeção extra e TV/rádio no carregamento da casa — QA ≥30 sons prontos

## Garantias preservadas

- Voz termina antes de a legenda sair (respiração inicial e
  suspiro vivem dentro do tempo da fala); WhatsApp/rubrica
  continuam sem voz; boca só em corpo em cena.
- Nenhum som existente mudou de chave de cache em disco; sons
  novos usam chaves novas. Regressão `qa_200_voz` verde.
- Integração pendente (frentes de gameplay/casa): ligar trilha
  na janela/café, emissores de rua/cômodos nas posições da casa
  maior e ducking por prioridade nas fontes reais — as APIs
  acima são o ponto de ligação, sem fingir que já estão ligadas.
