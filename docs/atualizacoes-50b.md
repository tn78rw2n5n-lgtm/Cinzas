# Mais 52 atualizações reais — casa + corpos + animações (2026-12-23)

Pedido: "Melhore mais, quero mais 50 melhorias". Continuação de
`docs/atualizacoes-50.md` (77 itens) — nenhum item repetido.
Roteiro/falas intactos. Cada item: mudança + verificação.

## Rostos/corpos (scripts/corpo_mint.gd; QA qa_50b_rostos 19/19, antes 1/17)

1. Assimetria natural (bochecha/mandíbula/sobrancelha/boca 1–2mm por identidade) — QA dy sobrancelha Marley +1,5mm/Amaric −1,3mm
2. Orelha com relevo (hélice/concha/lóbulo) — QA 6 peças × elenco + captura perfil
3. Nariz (ponta/sulco alar/columela + narinas/sulco nasolabial por idade no shader) — QA shader + captura
4. Dentes discretos na cavidade da boca (some fechada, lê na fala) — captura boca aberta antes/depois
5. Expressão com relevo (glabela/testa solidárias à sobrancelha) — QA raiva desloca 9,4mm
6. Olhar/sacada legível (origem no centro do globo; íris desloca 4,1mm, antes 1,3mm) — QA numérico
7. Piscar corrigido (pálpebra/cílios/dobra eram inalcançáveis; agora desce 8,7mm) — QA integração personagem
8. Canto do olho (carúncula + pálpebra inferior) — QA + captura
9. Queixo/mandíbula (sulco labiomental, sombra da linha, fenda sutil) — QA shader + captura
10. Pescoço/clavícula (pomo de adão masculino, tendões, clavículas) — QA presença/ausência por personagem
11. Unhas nas pontas reais dos dedos da malha (10, seguem skinning) — QA posição
12. Mãos vivas (veias do dorso, manchas por idade, sombra nos nós) — QA shader + captura
13. Cabelo costeleta + entradas + franja irregular + nuca afunilada — QA masculino/Marquise

## Animações (personagem.gd/player.gd; QA qa_50b_animacao 23/23, baseline 18 FAIL; regressão qa_animacao_real 29/29)

14. Virar no lugar com passos alternados (joelho 0,17→0,75 rad; 180° em 0,9s sem pião) — QA
15. Degrau/soleira subir e descer (perna lidera alternando, absorção) — QA joelho/tornozelo/raiz
16. Respiração acoplada à passada + torácica no esforço — QA razão resp/passada e escala peito
17. Mastigação sincronizada (mandíbula lateral, pausa pra garfada, engole) — QA abertura lábio
18. Beber em goles (copo e cabeça oscilam juntos, correlação −0,98) — QA
19. Celular: polegar rola por eventos e para pra ler, olhar desce a tela — QA excursão/fração lendo
20. Abraço com compressão (peito cede, ombros fecham, apertos em ciclo) — QA escala/correlação
21. Levantar do sofá com passo de ajuste de equilíbrio — QA assimetria quadril
22. Sentar à mesa puxando a cadeira (mão procura encosto, desliza pra mesa) — QA ombro/raiz
23. Porta com peso (tensão + tremor, recuo quando cede, mão segue arco) — QA tronco/raiz/pulso
24. Gestos nega/afirma (cabeça excursão 0,72; dois acenos decrescentes) — QA
25. Encolher ombros (idle novo + gesto do diretor) — QA ombro z 0,19→0,73
26. Esfregar antebraço (idle novo espelhável, olhar acompanha) — QA cotovelo 0,02→1,06
27. Apoiar mão na parede/mesa ao parar bruscamente encostado — QA ombro/roll/raiz

## Casa (mundo.gd/visual.gd; QA qa_50b_casa 22/22 headless, 27/27 Xvfb; +9 nós, ≈7 draws)

28. Desgaste de uso (rodapé encardido/riscado, canto lascado, marca de mão, halo nas maçanetas) — captura
29. Vidros vivos (poeira no feixe, sujeira/escorrido, reflexo diagonal janela/TV; Baixa desliga) — captura
30. Sombra de contato sob fogão/pia/estante/lixeira/máquina/botijão (42→48, mesmo draw) — QA Xvfb
31. Geladeira: desenho de criança + lista de compras; depois caído/chamuscado — capturas duas eras
32. Fogão: luva térmica, forma de pizza, colher de pau; depois luva no chão — captura
33. Pia: detergente, esponja duas faces, palha de aço; depois esponja na cuba — captura
34. Guarda-roupa: caixas/mala em cima, cabides vazios; depois caixa caída aberta — capturas
35. Escrivaninha: espiral do caderno, caneta, borracha, fone deitado — captura
36. Sala: revista dobrada + óculos de leitura, almofada caída amassada — geometria na malha (sem prova visual direta)
37. Espelho do quarto com moldura/mancha/prateleira/reflexo — captura
38. Porta da frente: corrente de segurança com catenária + ferrolho — captura
39. Infiltração sutil no forro (anéis, escorrido, bolha de tinta) — malha/QA
40. Rede de dormir no quintal (listrada, cordas em leque; some depois) — captura

## Áudio/câmera/HUD/performance/acessibilidade (QA qa_50b_sistemas 15/15)

41. Chuva distante na telha (loop localizado, oclusão, prioridade baixa; emissor ligado no mundo) — QA RMS/pico/bus
42. Rangido de móvel ao sentar/levantar (ligado no gesto, posição do ator) — QA duração/RMS/diferença
43. Colher mexendo no prato ao comer (ligado no gesto) — QA variações distintas
44. Câmera enquadramento cinematográfico (terços + respiração ±1,2cm, entra/sai suave) — QA deslocamento
45. Câmera teto de cômodo baixo (pitch limitado, posição ≤ teto−0,25m) — QA y=1,950 exato
46. Opção "Reduzir tremor da câmera" persistida (tremor a 20%, sem respiração) — QA roundtrip/painel
47. Vibração por evento pisada/impacto/grave com cooldown — QA dispara/barra/desligada
48. Economia de tela parada (pausa 30 FPS, volta 60; ligado no _alternar_pausa) — QA 30→60
49. Legenda fundo com contraste adaptativo por cor/comprimento (texto intacto) — QA alfas
50. Save metadados de checkpoint (rótulo/capítulo/miniatura, lê do backup sem payload) — QA corrupção forçada
51. LOD objetos pequenos da casa por nível com histerese anti-piscada — QA cortes Baixa/Média
52. Pool de poeira da casa pré-aquecido/reusado — QA reuso mesma instância

QA integração: ver relatório da rodada (menu/áudio/playthrough +
QAs 50b). Limites honestos: semelhança fina segue aproximação
sobre modelo genérico; cabelo calota com forma, não fios; mãos
ponto fraco da malha Mint; gestos nega/afirma/encolhe prontos via
diretor (chamada é da encenação); reflexo é quad alpha (sem SSR
no Mobile); FPS/calor/visual/som final só o iPhone 13 confirma.
