# Onda 500 — frente Animação/Rostos (itens 276–350)

Continuação das 129 anteriores (`atualizacoes-50.md` +
`atualizacoes-50b.md`) e dos 50 da Frente 200
(`atualizacoes-200-animacao.md`), sem repetir nenhum deles.
Arquivos: `scripts/personagem.gd`, `scripts/corpo_mint.gd`,
`scripts/player.gd`. Roteiro intacto. Verificação:
`docs/ferramentas/qa_500_animacao.tscn` (85 asserts numéricos,
headless e Xvfb/opengl3) + regressões `qa_200_animacao` (89/89) e
`qa_50b_rostos` (19/19). Capturas em
`~/workspace/cinzas-capturas-500-animacao/`.

API nova para integração (gameplay posiciona objetos/câmera):

- Animações em loop via `tocar_animacao`: `mexer_panela`,
  `lavar_louca`, `varrer_chao`, `ler_livro` (sentado, raiz y −0,42),
  `acenar_rua`, `passear_cachorro`, `regar_planta`, `dobrar_roupa`.
- Gestos do diretor via `gesto_pedido`: `apontar`, `vem_ca`, `espera`.
- Player já alimenta `cansaco` visual e `taxa_curva` suavizada;
  nenhuma regra de gameplay muda (correr segurando 1,25 s igual).

## Locomoção, peso e transições (276–290)

276. Base da passada estreita correndo e alarga andando/devagar/
cansado/mancando (quadril z). QA: diferença média 0,150 andando
contra 0,069 correndo.
277. Clearance da ponta do pé no balanço (joelho/tornozelo extras);
cansado levanta menos. QA: joelho máx. 0,924 sem cansaço, 0,901 com.
278. Inversão/eversão do calcanhar contato→carga→desprendimento
(tornozelo z). QA: faixa −0,144..0,046 andando.
279. Rotação tibial no apoio/balanço (joelho y). QA: −0,068..0,084.
280. Queda pélvica com atraso/mola em relação ao apoio (bacia z lag).
QA: faixa −0,064..0,068.
281. Torácica atrasa em relação à bacia no yaw da marcha.
QA: tronco y −0,143..0,133.
282. Ângulo de carregamento do cotovelo varia com o balanço do braço.
QA: cotovelo_d z faixa 0,100.
283. Desvio radial/ulnar e yaw do pulso acompanhando o balanço.
QA: pulso_d z faixa 0,180, y 0,140.
284. Cabeça estabiliza o roll contra a bacia com atraso próprio.
QA: cabeça z faixa −0,017..0,011 andando.
285. Antecipação lateral: peso transfere e tronco contra-inclina no
primeiro frame do passo para o lado. QA: tronco z −0,006→0,053.
286. Follow-through lateral da parada em mola (raiz x + roll).
QA: raiz x oscila 0,063 após parar de lado.
287. Recuo sustentado: guarda sobe progressivamente, tronco recolhe.
QA: ombro_e x −0,284 (0,4 s) → −0,470 (3 s).
288. Agachado andando: joelhos abrem, bob achata, braços baixos.
QA: direção da coxa esquerda x média −0,199.
289. Carregando: contra-inclinação/yaw a cada apoio, raiz baixa e
desloca. QA: tronco y faixa 0,276→0,425 carregando.
290. Mancando: mergulho do tronco sobre o lado bom e mão apoia na
coxa em episódios. QA: tronco z faixa 0,064→0,094.

## Idle e NPC vivo na casa/rua (291–305)

291. Idle: um ombro sobe/rola sozinho em episódio, lado sorteado.
QA: ombro_d z máx. 0,271 em 36 s de idle.
292. Idle: calcanhar do pé livre levanta ao transferir o peso.
QA: tornozelo_e x 0,276 com apoio 0,92.
293. Idle: joelho do apoio trava/destrava devagar.
QA: joelho_d x 0,163..0,314 em 24 s.
294. Sentado: desliza a bacia para frente/trás em episódios, tronco
compensa. QA: raiz z faixa 0,045 em 34 s.
295. Sentado: calcanhar esquerdo bate no chão em episódios.
QA: tornozelo_e x faixa 0,300.
296. Sentado conversando: inclina para o interlocutor, mãos aos
joelhos. QA: tronco x médio 0,034 calado → 0,157 falando.
297. Beat de pulso/cotovelo na sílaba tônica, junto da sobrancelha.
QA: pulso_d x faixa 0,207 falando/gesticulando.
298. `mexer_panela`: mexe circular, outra mão segura a panela, olhar
no fogão. QA: pulso_d x faixa 0,501.
299. `lavar_louca`: esfrega, enxágua/sacode, peso troca de pé.
QA: ombro_d x faixa 0,733.
300. `varrer_chao`: varre lateral, tronco gira, olhar segue.
QA: tronco y faixa 0,400.
301. `ler_livro`: sentado, olhar varre as linhas e vira a página.
QA: cabeça y faixa 0,342, raiz y −0,420.
302. `acenar_rua`: braço alto acena, cabeça acompanha, peso num pé.
QA: ombro_d z máx. 2,632.
303. `passear_cachorro`: guia na mão baixa, olhar desce ao cão, braço
cede no puxão. QA: cabeça x máx. 0,341.
304. `regar_planta`: pulso inclina o regador e varre os vasos.
QA: pulso_d x mín. −0,647.
305. `dobrar_roupa`: alisa, dobra para o centro, empilha ao lado.
QA: ombro_e y faixa 0,416.

## Exploração, inspeção, café e janela (306–315)

306. `examinar_quadro`: aproxima o rosto para ler o detalhe e limpa o
vidro em círculo curto. QA: raiz z máx. 0,099, pulso faixa 0,531.
307. `inspecionar_objeto`: traz o objeto perto do rosto; mão livre
apoia embaixo. QA: ombro_e x mín. −0,823.
308. Inspeção: dedos aliviam e refecham em sequência reposicionando
a pegada. QA: indicador_d z faixa 0,388.
309. Violão: tronco balança no ritmo; olhar desce à mão esquerda na
troca de acorde. QA: tronco z faixa 0,076, cabeça y mín. −0,470.
310. Papagaio: cabeça inclina curiosa; mão livre sobe devagar na
segunda tentativa. QA: cabeça z máx. 0,312, ombro_e mín. −0,451.
311. Janela: mão espalma o vidro em episódio e testa aproxima.
QA: ombro_d x faixa 0,963 em 16 s.
312. Café na paisagem: sopra a xícara antes do gole; segura com duas
mãos em episódio. QA: cabeça x máx. 0,172, ombro_e faixa 0,249.
313. Escada com xícara: olhar alterna degrau/xícara, tronco
contra-balança. QA: cabeça x faixa 0,316.
314. Pegar xícara: mão livre apoia o fundo ao levantar.
QA: ombro_e x mín. −0,540.
315. Explorando: para e olha para baixo ou para cima em episódios,
tronco/joelhos acompanham. QA: cabeça x faixa 0,795 em 34 s.

## Gestos, mãos e dedos (316–325)

316. Gesto idle novo: passar a mão no rosto/testa.
QA: ombro_d z máx. 0,609.
317. Gesto idle novo: esfregar as mãos. QA: cotovelo_d x faixa 0,959.
318. Gesto idle novo: mão no bolso. QA: ombro_d x máx. 0,305.
319. Gesto idle novo: alongar o pescoço puxando a cabeça com a mão.
QA: cabeça z máx. 0,331.
320. Gestos do diretor novos `apontar`/`vem_ca`/`espera` (um sistema).
QA: ombro_d x mín. −1,350 / cotovelo faixa 1,366 / −0,950.
321. Polegar em oposição ao fechar a mão.
QA: |polegar_d y| 0,076 aberto → 0,306 fechado.
322. Abertura sequencial ao soltar: indicador abre antes, mindinho
por último. QA: diferença mindinho−indicador 0,200 no soltar.
323. Indicador aponta em episódios gesticulando.
QA: indicador_d z máx. −0,030 (quase reto).
324. Sentado com mãos juntas: dedos entrelaçam e apertam devagar.
QA: indicador_e y faixa 0,203.
325. Pronação do pulso gesticulando. QA: pulso_d y faixa 0,400.

## Facial e olhar (326–335)

326. Fixação intensa suprime o piscar; ao soltar, pisca em rebote.
QA: 3 piscadas/14 s neutro contra 0 fixado (contaminado).
327. Olhar de quem pensa: na pausa da fala desvia para baixo-lado.
QA: cabeça y faixa 0,561 falando 22 s.
328. Sorriso temporal assimétrico: canto esquerdo sobe antes/mais.
QA: dy esquerdo 0,0012 contra direito 0,0005 aos 0,3 s.
329. Lábio inferior pressiona para cima na tensão.
QA: LabioInferior dy +0,0037 na raiva.
330. Asas/narinas dilatam no medo/esforço, com a respiração.
QA: AsaNarizD dx 0,0014, escala 1,24×.
331. Linhas horizontais da testa aparecem na surpresa.
QA: LinhaTesta escala y 2,60×.
332. Pálpebra segue o olhar vertical com atraso próprio.
QA: Palpebra dy −0,0028 olhando para baixo.
333. Segmentos interno/médio/externo da sobrancelha movem
independente. QA: interno dy −0,0030 contra externo −0,0006.
334. Bochechas respondem à sílaba com assimetria/fase por lado.
QA: diferença E−D faixa 0,00102 falando.
335. Mandíbula/boca avança na raiva e recua no medo.
QA: boca dz +0,0032 raiva, −0,0023 medo.

## Rostos, corpos, roupa e cabelo (336–348)

336. Morph de supercílio/testa por identidade.
QA: z 0,0945 Amaric contra 0,0914 Marquise no ponto de teste.
337. Morph do sulco infraorbital entre maçã e pálpebra.
QA: z 0,0873 Josias contra 0,0884 Kaick.
338. Morph da proporção lábio superior × inferior por identidade.
QA: sup. 0,0970/0,0911 e inf. 0,0961/0,0910 (Marley/Josias).
339. Morph da largura do queixo/ângulo da mandíbula.
QA: x 0,0531 Amaric contra 0,0355 Marquise.
340. Morph do slope clavícula/trapézio por identidade.
QA: y 1,4848 Amaric contra 1,4599 Josias.
341. Cabelo com repartido assimétrico: frente e volume caem para
lados opostos por identidade. QA: média x frontal +0,0028 Marley,
−0,0010 Marquise.
342. Comprimento da costeleta por identidade.
QA: escala y 1,75 Amaric contra 1,05 Marley.
343. Marquise: mechas laterais afinam nas pontas e ondulam mais
embaixo. QA: escala x 0,42 no topo → 0,25 na ponta.
344. Josias: rarefação/clareamento no topo do cabelo, laterais
mantêm o fio. QA: luminância média do topo 0,409 contra 0,000 na
borda inferior medida.
345. Shader da calça: bolso diagonal, costura lateral, barra/dobra
e vinco. QA: marcadores no shader + captura do elenco.
346. Shader de gola por identidade: redonda (Marley/Kaick), V
(Amaric/Josias), quadrada (Marquise/Vizinha). QA: `gola_tipo`
0/1/2 conferido no material.
347. Shader da camisa: dobra do cotovelo e sombra da axila.
QA: marcadores no shader + captura.
348. Shader do calçado: cadarço atravessado e lingueta.
QA: marcadores no shader + captura.

## Player (349–350)

349. Cansaço visual por corrida sustentada (sobe correndo, recupera
parado/devagar; ferido cansa mais rápido). Sem fôlego de gameplay.
QA: 0,258 após 20 s correndo, 0,000 após 20 s parado.
350. `taxa_curva` com passa-baixa e clamp, sem tremor da derivada
crua do yaw. QA: salto de yaw gera 1,81 contra 18,00 cru.

## Limites honestos

- Corpo Mint genérico: morphs/peças aproximam identidade, não
  esculpem os rostos das fotos. Cabelo é calota com forma/repartido,
  não fios. Mãos seguem o ponto fraco do skinning (mão-pá e flap da
  calça já existiam no baseline da Frente 200; as tarefas novas não
  pioraram, mas também não corrigem skinning).
- Animações de tarefa pressupõem objeto/móvel posicionado pelo
  gameplay; sem objeto são poses de corpo, não interação completa.
  `ler_livro` fixa raiz y −0,42: cadeira/sofá precisa casar.
- Gola V/quadrada é pintura de pele sobre a camisa no shader;
  conferir no aparelho se não abre buraco estranho em perfil.
- QA numérico prova mecanismo/faixa, não beleza. Visual, FPS e calor
  só o iPhone 13/Xogot confirma; nada foi publicado nesta frente.
