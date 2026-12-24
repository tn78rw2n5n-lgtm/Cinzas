# 50 atualizações reais — Frente D: sistemas/câmera/HUD/performance/menu (200)

Rodada "200 melhorias", frente D. Sem repetir os 129 itens de
`atualizacoes-50.md`/`50b.md`. Roteiro/falas intactos, `gameplay.gd`
intacto, nada publicado. Regras aprovadas preservadas: câmera perto
atrás das costas (âncora 1,55m, braço 2,15m, FOV 46 em 16:9), sem
zoom manual, correr segurando o analógico (regra do player intacta),
intervalos entre falas (HUD só apresenta), menu limpo do farol vivo,
qualidade Baixa/Média/Alta/Automática no iPhone 13.
QA: `docs/ferramentas/qa_200_sistemas.tscn` — **32/32 PASS** headless
(medições citadas abaixo). Casa maior à noite (3 quartos, garagem,
sala, quintal, cozinha) e micro-cutscene de inspeção incluídas.

## Câmera (scripts/camera_rig.gd)

1. Piso + limites por cômodo (`definir_piso`, `definir_limites_comodo(teto,piso)`): pitch e posição final nunca entram no chão/forro de quarto, garagem ou quintal — QA cam_y=1,150 exato no piso+folga.
2. Near/far adaptativos: braço encurtado contra parede baixa o near 0,08→0,03 (não corta parede/rosto no close); far por qualidade 150/190/230m (menos overdraw distante) — QA near 0,030/0,080.
3. FOV por aspecto (`fov_para_aspecto`): mantém o campo horizontal aprovado em tela mais estreita, 46° em 16:9 → 54° em 4:3, sem distorcer no largo.
4. Varredura final escala x/y junto com z: deslocamento cinematográfico lateral não fica dentro da parede do lado — QA cam_x=−0,109 com face da parede em −0,35 (raio 0,24).
5. Curva de arraste: gesto longo/rápido gira até 1,6× (virar pra trás sem 3 arrastes); gesto curto mantém a sensibilidade exata das opções — QA razão 32× para 20× px.
6. `definir_alvo()`: troca de alvo limpa exclusão da varredura, snap da âncora e braço cheio (sem deslizar pela parede nem colidir com o corpo novo).
7. `estado_camera()` diagnóstico (comprimento/yaw/pitch/teto/piso/cine/encurtamentos/varreduras/near/far/FOV/inspeção) para QA/debug sem efeito colateral.
8. **Câmera de inspeção** (`definir_inspecao(ativo, foco_global, distancia)`, `girar_inspecao(delta)`, `peso_inspecao()`): micro-cutscene de foto/violão/papagaio/quadros — aproxima com ease smoothstep em ~0,9s, órbita ao girar, olhar mistura pro objeto, varredura final continua valendo (não atravessa parede/objeto), desligar devolve suave à câmera aprovada exata; só apresentação, não trava gameplay — QA distância 0,55m, giro 0,55m, retorno z=2,15.

## HUD / touch / acessibilidade (scripts/hud.gd)

9. Safe area do iPhone (notch/Dynamic Island): margens convertidas pro canvas deslocam objetivo, pausa, status, legenda, interagir, WhatsApp e examinar — QA margens 23,8px dos dois lados.
10. Analógico com zona morta radial 12% + curva de resposta 1,35 (precisão devagar, fundo continua 1,0) — QA meio=0,39, fundo=1,00.
11. Origem flutuante do analógico: dedo além do raio arrasta a base junto, sem travar no teto nem perder direção ao girar — QA origem acompanhou até x=346.
12. Toque cancelado e perda de foco do app soltam o analógico (ligação/troca de app não deixa o Marley andando sozinho ao voltar).
13. Legenda multilinha mede a maior linha (antes media o texto todo numa linha e o painel nascia largo demais) — QA 340px vs 1100px.
14. Fila de notificações (máx. 3): segunda notificação não apaga a primeira no meio da leitura; entra quando a atual expira.
15. Teto de 30 bolhas no painel WhatsApp: conversa longa não acumula centenas de controles (layout/memória) — QA 35 mensagens → 30 bolhas.
16. Cooldown anti toque-duplo no interagir (350ms): não abre+fecha porta nem pega+usa com dois toques — QA 3 toques = 1 emissão.
17. Barras de saúde/contaminação deslizam até o valor (número continua exato e imediato; a barrinha não teleporta no dano/cura).
18. **Examinar discreto da casa maior** (`definir_examinar(texto)`): nome pequeno sem fundo nem marcador brilhante acima da legenda, some no letterbox; confirmação continua no botão de interagir de sempre.
19. **HUD mínimo de inspeção** (`definir_inspecao(texto)`, sinais `inspecao_girar`/`inspecao_devolver`) + **luz de destaque** (`Visual.luz_destaque`, omni curta quente sem sombra, fora do orçamento de sombras): nome + Girar/Devolver discretos, pulável pelo Devolver — QA botão emite, luz range 2,2m sem sombra.

## Configurações / qualidade adaptativa (scripts/configuracoes.gd)

20. Opção inverter câmera vertical, persistida e aplicada na hora no rig.
21. Opção legenda de alto contraste (fundo ≥0,92 + contorno reforçado), persistida e aplicada na HUD sem reiniciar.
22. Opção tamanho da interface 90/100/115% (fonte de legenda/objetivo e alvo de toque acompanham), persistida.
23. Opção brilho 0,85–1,15 multiplicando a exposição do grading (`visual.gd` lê na troca de era), persistida.
24. Opção limite de FPS 30/60 (bateria/calor): vale já, respeita economia de tela e a Automática passa a mirar o teto escolhido — QA max_fps=30 e persiste.
25. Automática detecta jank por variância: média boa com coeficiente de variação >0,55 desce um passo curto mesmo com FPS médio no alvo; subida exige frame estável — QA escala 0,85→0,82 em janela 6/30ms.
26. Escala da Automática quantizada em 0,01: passo arbitrário não realoca o buffer 3D por diferença invisível.
27. Viewport/atlas sem realocar à toa: mipmap bias acompanha a escala (nitidez do upscale, teto −0,35), MSAA↔FXAA com histerese 0,58/0,62, atlas de sombra só realoca quando o tamanho muda — QA bias −0,12 em 0,85 e FXAA segura em 0,60.
28. Salvar coalescido (`salvar_agendado`, debounce 0,4s): arrastar slider não gera escrita atômica+backup por passo; fechar opções garante o salvar direto — QA valor gravado após 0,55s.
29. `restaurar_padroes()`: volta todas as opções ao padrão (Automática inclusa), persiste uma vez e avisa todos os ouvintes.
30. Painel de Opções do menu ganha os controles novos (inverter Y, alto contraste, tamanho da interface, brilho, limite de FPS, restaurar padrões), sincronizados sem emitir sinal ao abrir.

## Performance / LOD / casa maior (scripts/otimizacao.gd)

31. **Setores por cômodo da casa maior** (`registrar_comodo(nome, AABB, vizinhos)`, `registrar_no_comodo`, `comodo_atual()` com histerese de porta): decorativo de cômodo não-vizinho desliga mesmo perto em linha reta (atrás de 2 paredes não se vê; sem occlusion no Mobile desenhava) — QA sala visível, quarto3 desligado.
32. **Orçamento da casa** (`metricas_casa()`): cômodos, nós ativos/total por cômodo, objetos pequenos, teto de luzes/partículas do nível — QA 3 cômodos, teto_luzes=6 na Alta.
33. Streaming preditivo de setor: avalia 0,5s à frente pela velocidade estimada do alvo (teto 6m, teleporte ignorado) — correr pelo quintal não chega antes do decorativo ligar.
34. Histerese no orçamento de luzes: luz já ativa ganha 15% de vantagem na fila (duas luzes à mesma distância não trocam piscando o cômodo).
35. `metricas()` com memória/VRAM/draw calls/primitivas/p95/cômodo atual para medição real (antes só orçamento estimado).
36. Frame p95 (anel de 120 amostras) no overlay de debug e nas métricas: média esconde engasgo, p95 mostra o frame que o jogador sente.
37. Pressão de memória do iOS (`NOTIFICATION_OS_MEMORY_WARNING`): esvazia pools e fila de pré-aquecimento antes de o sistema matar o app; cache recria sob demanda.
38. Poda de registros mortos na reavaliação (malhas/partículas/luzes/setores de era/cena antiga não crescem nem custam `is_instance_valid` por tick).
39. Pré-aquecimento com orçamento de frame: tarefa só entra se o processo está leve (<9ms); frame pesado adia em vez de empilhar hitch.

## Visual / luz / grading (scripts/visual.gd)

40. **Perfil `casa_noite`** (casa maior à noite): interior quente de plafom/abajur sobre azul de janela, exposição 1,12, saturação viva, glow contido para lâmpada/TV, ambiente segurando o preto sem achatar; iluminação é das omnis por cômodo sob o orçamento de luzes.
41. `misturar_perfis(a, b, t)`: transição de grading entre eras/cômodos sem salto (cor/número/Vector3 interpolam, bool vira no meio) — QA exposição 1,08→1,12, mistura 1,10.
42. Cache sob controle: poda de materiais parallax mortos ao trocar qualidade + `estado_cache()` (contagem/bytes estimados) e `limpar_cache()` para pressão de memória.

## Menu (scripts/main_menu.gd)

43. Opções abertas ligam economia de tela (30 FPS) e fechar restaura: painel quase parado não esquenta, farol vivo continua atrás.
44. Painel de Opções responsivo (`tamanho_painel_opcoes`): 600×660 no padrão, encolhe com respiro em janela baixa/estreita, nunca fora da tela — QA 600×418 em 800×450.
45. "Reduzir tremor" também acalma a deriva de câmera do menu (25% da amplitude).
46. "Carregando…" mostra o progresso real do pré-aquecimento CC0 em % enquanto ele não concluiu (sem barra falsa: é o contador de modelos).

## Save / core (scripts/core/*)

47. Segunda geração de backup no salvamento (`.bak2` com rotação e fallback principal→backup→backup2) + `ler_info()` (origem/bytes/idade sem entregar payload) — QA principal e backup corrompidos, carregou v=1 do backup2.
48. Pool: `reduzir_para(n)` encolhe livres sob pressão mantendo os recentes + taxa de reuso nas estatísticas — QA cortou 4, restaram 2.
49. Eventos: `assinar_uma_vez()` desassina sozinho após a primeira emissão (primeiro checkpoint, fim de aquecimento) — QA 2 emissões = 1 chamada.
50. Validação: `vetor2`/`cor`/`lista_limitada` seguros para JSON (array, NaN, clamp 0..1, teto de itens contra save editado gigante).

## Integração pendente (não é desta frente; sem tocar gameplay.gd)

- Casa maior: quem montar registra cômodos/vizinhos e nós (`registrar_comodo`/`registrar_no_comodo`), limites de câmera por cômodo (`definir_limites_comodo`) e examinar (`hud.definir_examinar`).
- Inspeção: ao interagir, `camera_rig.definir_inspecao(true, pos_objeto)` + `hud.definir_inspecao(nome)` + `Visual.luz_destaque(pai, pos)`; sinais `inspecao_girar`→`girar_inspecao(0.6)`, `inspecao_devolver`→desligar os três e remover a luz.
- Grading noturno: `Visual.aplicar_atmosfera(env, ceu, "casa_noite", nivel, ...)` ao entrar na casa à noite; transição com `misturar_perfis`.

## Limites honestos

- FPS/calor/visual final só o iPhone 13 confirma; headless mede lógica, não GPU.
- Setores por cômodo e inspeção estão prontos e testados isolados; o ganho real depende de a casa maior registrar cômodos/nós e de a encenação chamar a inspeção (integração acima).
- Safe area usa `DisplayServer.get_display_safe_area()`; no headless é a tela toda (margem zero) — o valor do notch só aparece no aparelho.
