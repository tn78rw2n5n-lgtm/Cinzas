# 200 melhorias — Frente A: voz + áudio (50 itens)

Voz por personagem/emoção, casa maior explorável à noite e
micro-cutscene de inspeção. Roteiro/falas intactos — a voz interpreta
o texto, não reescreve. Sem repetir os 129 itens de
`atualizacoes-50.md`/`atualizacoes-50b.md`. Cada item é mudança
audível/mensurável verificada em `docs/ferramentas/qa_200_voz.tscn`
(headless, 81 PASS / 0 FAIL na rodada). Limite honesto em
`docs/vozes.md`: síntese formante não é dublagem humana.

## Identidade por personagem (1–9)

1. Marley jovem: f0 130→136 Hz, vibrato leve 5,6 Hz, jitter baixo — QA f0≈140 Hz medido, pico 0,60
2. Amaric grave encorpado: f0 90 Hz, formante 0,86, reforço de peito ~180 Hz — QA f0≈92 Hz, o mais grave da família
3. Marquise aberta: f0 202 Hz, formantes largos (brilho 1,12), vibrato 5,9 Hz — QA f0≈210 Hz
4. Josias idoso: f0 112 Hz, tremor + jitter/shimmer altos, sopro e pausas 1,35× — QA f0≈115 Hz, fala mais lenta
5. Kaick rápido e seco: f0 154 Hz, ritmo 4,7 sílabas/s, ataque de consoante 1,15×, pausas curtas — QA f0≈160 Hz
6. Dona Marta/vizinha: f0 168 Hz, rouquidão leve, respiração e pausas longas — QA f0≈174 Hz
7. Jornalista TV ligado (antes mudo): perfil broadcast f0 162 Hz, faixa de entonação estreita, dinâmica comprimida 0,55, canal TV automático — QA legenda `JORNALISTA (TV):` vocaliza
8. Jornalista 2 distinto: f0 208 Hz broadcast — QA `JORNALISTA 2 (TV):` → perfil próprio, f0≈212 Hz
9. Contaminado mais áspero: f0 74 Hz, rouquidão/sub-harmônico 0,62, jitter alto — QA f0≈79 Hz, pico 0,76 sem clipping

## Emoção adaptada ao momento (10–17)

10. Medo: f0 +13%, sopro 1,7×, jitter 2,2×, pausas curtas, respiração 1,8× — QA dur 4,39 s vs 5,19 s neutro, f0≈161 Hz
11. Carinho (novo): f0 −4%, ritmo 0,88×, ataque macio 0,65×, final suave — QA dur 5,93 s, RMS menor
12. Raiva: ganho +12%, aspereza, ataque de consoante 1,45× — QA RMS 0,168, o maior
13. Cansaço (novo): ritmo 0,78×, pausas 1,6×, respiração 2×, final caindo 1,65× — QA dur 6,71 s, a mais longa
14. Alegria (novo): f0 +9%, faixa 1,3×, final subindo — QA f0≈155 Hz, dur 4,72 s
15. Tristeza: faixa 0,55×, pausas 1,45×, final caindo — QA dur 6,36 s, f0≈125 Hz
16. Urgência (novo) + surpresa (novo): urgência ritmo 1,32× e pausas 0,55×; surpresa f0 +16% — QA urgência 3,91 s (mais curta), 9 emoções com PCM distinto
17. Inferência quando a encenação não declara: léxico pt-BR + pontuação/caixa alta (`emocao_inferida`), `expr_alegria/surpresa/carinho/cansaco/urgencia` ligados no gameplay, jornalista sempre neutro — QA 9/9 casos

## Prosódia humana (18–32)

18. Pergunta sobe em rampa nas 2 últimas sílabas e alonga o final — QA PCM distinto e duração maior que afirmação
19. Exclamação com pico de entonação no começo da frase, não só volume — QA PCM distinto (fricativa urgente)
20. Reticências desaceleram e derrubam o final (queda 1,35×) — QA dur 3,17 s vs 2,90 s com ponto
21. Pausas por pontuação escaladas por personagem×emoção (Josias/cansaço respira, urgência corta) — QA com pausas > sem pausas
22. Respiração audível sutil nas pausas longas, abaixo da voz — QA RMS da janela de pausa ≈0,006 (não é silêncio digital)
23. Jitter ciclo a ciclo (passeio aleatório limitado, por perfil×emoção) — QA PCM distinto por emoção/perfil
24. Shimmer de amplitude ~10 Hz — QA idem, sem envelope de metrônomo
25. Vibrato tardio em sílaba tônica (entra após 35% da sílaba, Hz por personagem) — QA perfis distintos
26. Formantes por vogal com largura por personagem (brilho) + reforço de peito e formante nasal ~250 Hz — QA f0/timbre por perfil
27. Fricativas com duração/força por emoção e sibilo extra no "s" — QA energia aguda da fricativa urgente ≫ fala base
28. Plosiva com oclusão, estouro e aspiração pós-estouro — QA PCM/RMS da fala com consoantes
29. Nasal com murmúrio ~250 Hz sob a vogal — QA idem
30. Líquidas: "r" vibra ~25 Hz, "l" desliza macio — QA idem
31. Ritmo variável por sílaba (variação determinística ±7%, pesos somados no cálculo da duração — alongamento não trunca a última sílaba) — QA durações por emoção
32. Acentuação: tônica mais longa/alta, átona curta, alongamento pré-pausa e final — QA idem

## Canal, mix e sistema (33–40)

33. Volume/distância: `distancia_m` derruba ganho 1/(1+0,16·m) e fecha o agudo sem renormar RMS — QA 12 m: RMS 0,048 vs 0,150 perto
34. Rádio abafado automático em `[rádio]`: bandpass, saturação leve e chiado — QA energia aguda 0,011 vs 0,030 em presença
35. Canal TV: presença broadcast + compressão suave, nível próprio — QA TV vocaliza com pico ≤0,88
36. Ducking da voz com hold anti-pumping de 0,35 s após a fala — QA estado do controlador antes/depois do hold
37. Cache de voz LRU (uso promove, não despeja quem acabou de tocar) + métricas de hits/misses/bytes — QA hit contado, 24 entradas
38. Performance: wavetable reusada por vogal dentro da fala + `preaquecer_voz_lote` pras próximas falas — QA síntese fria de fala longa ≈200 ms headless, lote 3/3
39. Dublagem on/off: `definir_voz_ligada(false)` recusa voz e mantém legenda (ponto de integração da opção) — QA off recusa, on volta
40. Gravações reais futuras: convenção `audio/vozes/<personagem>/<hash>.ogg` com fallback pra síntese, documentada em `docs/vozes.md` (usuário dublar o Marley no celular) — QA caminho determinístico, síntese segue sem arquivo

## Casa maior à noite + inspeção (41–50)

41. Violão tocável: acorde rasgueado e arpejo dedilhado (Karplus-Strong, 9 acordes Am/Em/F/C/G/Dm/E/D/A) via `tocar_violao(modo, acorde, variacao)` — QA dur/RMS/pico, acorde≠arpejo, Am≠G
42. Papagaio com vocalização: `papagaio_reagir(aproximar|falar|susto|comida|assobio)` + `papagaio_assobio()` — QA 5 reações com PCM distinto
43. Passos por cômodo à noite: `passos_comodo` sala/cozinha/quarto/banheiro/corredor/garagem/quintal/varanda (superfície+eco+ganho do cômodo, tábua rangendo na varanda) — QA 8 cômodos, cerâmica mais aguda que tapete
44. Porta da garagem: `porta_garagem(abrir)` chapa/roldana/rangido/batida final — QA abrir≠fechar, dur 2,2 s
45. Ambiente noturno do quintal (loop): grilos em 2 camadas, folhas ao vento, coruja distante — QA loop 12 s, RMS 0,040, pico 0,27
46. TV ao fundo de outro cômodo à noite (loop): jornal abafado pela parede + vinheta surda — QA RMS/agudo abaixo da TV da sala
47. Emissores localizados `quintal_noite`/`tv_fundo` (alcance/prioridade, TV no bus Interior com oclusão) + `preaquecer_casa_noite()` — QA emissores criados, 34 sons pré-aquecidos
48. Inspeção pegar por material: `inspecao_som("pegar", papel|foto|madeira|vidro|quadro|ceramica|metal|tecido|plastico)` — QA materiais distintos, sem clipping
49. Inspeção girar/devolver suaves por material (fricção contínua ao girar, pouso macio ao devolver) — QA pegar≠girar≠devolver
50. Ducking durante a inspeção: `criar_duck_inspecao(ambiente, sons)` com `entrar()/sair()` e hold de 0,4 s anti-pumping — QA entrar/hold/sair

## Garantias preservadas

- Sem overlap: voz termina antes de a legenda sair (QA 1,2/2,5/4/7 s).
- WhatsApp/rubrica continuam sem voz; boca só em corpo em cena
  (TV/rádio sem boca), envelope resolvido com a mesma emoção da voz.
- Nenhum som existente mudou de chave de cache em disco; sons novos
  usam chaves novas.
