# Atualizações 24h — Onda 16: sistemas (Mixamo novos no diretor)

Escopo: `scripts/gameplay.gd`, `scripts/camera_rig.gd`,
`scripts/hud.gd`, `scripts/audio_sintetico.gd`,
`scripts/otimizacao.gd`, `scripts/visual.gd` + QA novo
(`qa_24h_sistemas16`). Roteiro/falas intactos (nenhum texto
alterado; encenação lê falante/contexto/conteúdo existentes).
Nada publicado (checkpoint publicando em paralelo).

Verificação (cópia isolada em `~/workspace/.qa16-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR` em
todas): antes de mexer, QA15 re-rodado na árvore assentada
— **105/105**. Depois: QA novo `qa_24h_sistemas16`
**42/42**, regressões `qa_24h_sistemas15` 105/105,
`qa_24h_sistemas14` 106/106, `qa_24h_sistemas13` 116/116,
`qa_24h_sistemas12` 108/108, `qa_24h_cutscenes` 99/99,
`qa_playthrough --cenario=menu` 17/17 e
`--cenario=playthrough --escolha=ajudar --prologo=pular`
60/60. A cópia de QA é a árvore assentada da onda 15 + os
6 arquivos desta frente — a edição em andamento das frentes
animação/casa da onda 16 não entrou; a integração final com
essas frentes assentadas precisa re-rodar QA16 + regressões,
igual ao ciclo anterior. O processo do QA16 imprimiu 42/42 e
saiu com segfault no fechamento do headless (zero
`SCRIPT ERROR`; as regressões saíram limpas) — registrado,
não escondido.

## Sentado conversando: janta e sofá

1. Falante sentado à mesa conversa com o corpo Mixamo
   `sentado_conversando_mesa_mixamo` (loop 44,05s, boca
   falando; parar em 6,5s devolve a pose sentada, mesmo
   falante na fala seguinte estende sem reiniciar).
2. Falante sentado no sofá usa a variante
   `sentado_conversando_sofa_mixamo` (raiz 6cm mais baixa).
3. Troca de falante/intervalo/risada coletiva param a
   conversa de quem não fala no mesmo passo — boca
   "falando" não vaza pro ouvinte e o repertório de ouvinte
   sentado assume já naquela fala.
4. Contexto do assento por ator (`mesa`/`sofa`) declarado
   pelo diretor nas sentadas do roteiro (abertura, janta,
   sofá do Amaric, cena do sofá) com fallback pela posição
   real (mesa 3,1/-13,4, sofá -2,6/-9,3); levantar limpa.
   A conversa não pisa em animação explícita do roteiro,
   comer/beber/deitar/digitar em curso nem deslocamento;
   repertório de ouvinte cede pra fala (crossfade do corpo).

## Sentar/levantar cadeira (janta)

5. Marley senta na cadeira da janta com
   `sentar_cadeira_mixamo` (2,23s, raiz desce/recua;
   fallback `sentar_mesa`; parar devolve a pose sentada
   pra conversa Mixamo assumir na fala seguinte).
6. Marquise senta na cadeira com o mesmo clipe.
7. Marquise levanta da cadeira com o par invertido
   `levantar_cadeira_mixamo` (fallback `levantar_mesa`).
8. Marley levanta da mesa na exploração pós-janta com
   `levantar_cadeira_mixamo`.

## Celular falando

9. Fala de telefone lida do conteúdo (`me liga`, `no
   telefone`, `falando no celular`…) vira gesto
   `falar_celular_gesto` e o falante em pé toca
   `falando_celular_mixamo` (loop 38,83s, parar 6,5s;
   fallback `celular_uma_mao`). "Põe o celular pra
   carregar" continua o gesto de carregar — QA confere
   que não vira ligação. O WhatsApp do roteiro segue
   digitar/ler: ninguém fala no celular ali.
10. Vida ambiente na exploração pré-janta: Marquise em pé
    na cozinha falando no celular (timer 18s, repete a
    cada 45s, parar 12s) só com o Marley longe (>4m),
    corpo livre e fora de inspeção/café — perto dele ela
    não rouba a cena.

## Kaick com o corpo Mixamo (suprimentos)

11. Kaick explorando chegou na caixa: junta os objetos do
    chão (`juntar_objetos_mixamo`, 5,97s) em vez de só
    olhar pra caixa parado.
12. Na chegada seguinte levanta o objeto pesado com as
    duas mãos (`levantar_objeto_mixamo`, 11,5s; parar em
    10s, já de pé na fase ~0,85), alternando com o juntar
    e com cooldown de 14s.
13. Juntando/levantando o steering congela (não arrasta o
    corpo agachado); voltar a seguir/correndo solta o
    gesto na hora — nunca agacha deslizando atrás do
    Marley.
14. Chegou no slot e parou (seguindo/correndo → esperando
    com velocidade anterior >0,8 m/s): freia com
    `parar_andar_mixamo` (3s, raiz no lugar com balanço
    pra frente) em vez de cortar pra idle.
15. Virar à esquerda andando: alvo a menos de -0,55 rad
    do yaw dele com velocidade real >0,6 m/s toca
    `virar_esquerda_andando_mixamo` (1,18s) e o perfil
    `giro` (-39°) gira o nó, igual ao virar_180 da
    inspeção; cooldown 2,5s, curva suave segue no lerp.
    O gatilho lê a direção do alvo, não a do
    deslocamento (o steering já vem virado e o limiar
    nunca disparava — medido no QA e corrigido).

## Performance por nível (Baixa/Média/Alta/Automática)

16. Câmera: `definir_yaw` assentado (mesmo yaw, sem
    transição/lead, rig já na âncora) não reescreve
    transform/rotação; contador `escritas_yaw_cam`.
17. HUD: saúde assentada não conta escrita (só a mudança).
18. HUD: contaminação assentada idem.
19. HUD: arma/munição assentada idem.
20. Otimização: portal já no estado pedido não revarre o
    mundo.
21. Otimização: interior já registrado não revarre
    (montagem repetida da casa chamava de novo).
22. Otimização: pausa de pré-aquecimento assentada não
    conta escrita.
23. Áudio: qualidade da voz assentada não reaplica o teto
    de emissores; contador `escritas_qualidade_voz`.
24. Áudio: duck de prioridades com fonte já ativa/inativa
    não acorda o controlador; contador
    `escritas_ativo_duck`.
25. Visual: `aplicar_qualidade` no nível já aplicado não
    revarre parallax/materiais/cache (material novo já
    nasce com `nivel()` certo; `limpar_cache` rearma);
    `estado_cache` expõe `qualidade_escritas` pro QA.

## Contagem

**25 itens** nesta onda. Dos 9 clipes Mixamo novos
convertidos, 9 ganharam chamador real nesta integração
(conversando mesa/sofá, celular, sentar/levantar cadeira,
parar andar, virar esquerda, juntar objetos, levantar
objeto). `sentado_arma_mixamo` ficou sem chamador de
propósito: não há cena sentada com arma no prólogo nem no
Capítulo 1 vigente — encenar seria inventar cena.
Acumulado honesto: ~3.566 + 25 = **~3.591 / 3.500** — a
meta numérica já estava fechada; esta onda existe pela
encenação real dos clipes novos, não pra fechar número.

## Limites honestos

- FK sem IK continua: conversa sentada não gruda a mão na
  mesa/prato, celular da Marquise não tem prop na mão
  (o prop é do Marley), juntar/levantar do Kaick é pose +
  tempo a ~1,3m da caixa sem pegar a peça de verdade, e
  o suprimento não some da caixa por ele.
- Levantar objeto é clipe longo (11,5s): no Kaick ele
  solta se o Marley andar; no Marley jogador não entrou
  (travaria o controle ou deslizaria andando) — pegar
  suprimento segue o gesto procedural curto.
- Parar andar/virar esquerda têm raiz no lugar com
  balanço: o nó continua pelo steering/inércia, então
  algum deslize de pé é possível até o teste no aparelho.
- Sentar cadeira: o `_sentar_ator` ainda sobe/desce o nó
  6cm (SENTADO_Y) no instante da sentada/levantada, por
  cima da raiz do clipe — crossfade disfarça, o print no
  iPhone decide.
- Guardas de escrita são medidos por contador no QA
  headless, não FPS no aparelho: Baixa/Média/Alta no
  iPhone 13 é o teste do Pietro.
- A verificação rodou sobre a árvore assentada da onda
  15 + os 6 arquivos desta frente; integração final com
  as frentes 16 assentadas precisa re-rodar QA16 +
  regressões na árvore assentada.
