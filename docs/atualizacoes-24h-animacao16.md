# Onda 16 de animação — operação 24h "Cinzas de Aracaju"

Frente: animação. Tema: integrar os Mixamo novos da quarta leva
(`sentado_conversando_mesa/sofa_mixamo` 44,05 s,
`falando_celular_mixamo` 38,83 s, `levantar_objeto_mixamo`
11,5 s — convertidos na frente Mixamo, itens 30–34 de
`docs/atualizacoes-24h-mixamo.md`) com o procedural, polir
transições e corrigir o skinning da mão/antebraço. Meta de
3.500 já fechada (~3.566): foco em qualidade, itens reais
abaixo sem inflar. Arquivos de jogo mexidos:
`scripts/personagem.gd` e `scripts/corpo_mint.gd`. QA novo
`docs/ferramentas/qa_24h_animacao16.gd/.tscn`. Roteiro/falas
intactos; `gameplay.gd`/`mundo.gd` não tocados. Nada publicado.

## QA (Godot 4.3 headless, `--fixed-fps 60`, HOME isolado)

| QA | Resultado |
|---|---|
| `qa_24h_animacao16` (novo) | **34 pass / 0 fail** |
| `qa_24h_mixamo` | 121/121 |
| `qa_24h_rostos` | 17/17 |
| `qa_24h_animacao14` | 165 pass / 0 fail até o timeout de 240 s (CPU disputada com as outras frentes; não concluiu nesta rodada) |

Zero `SCRIPT ERROR`. Capturas em
`~/workspace/cinzas-capturas-24h-animacao16/`: 14 PNG (elenco
nos três clipes, close do celular, cada clipe em 3 fases;
harness, não substitui o teste no iPhone 13).

Métricas medidas no QA novo:

- **Bug de transição achado e corrigido**: entrar em pé →
  `sentado_conversando` afundava o dobro (compensação do
  assento somava sobre a raiz do clipe durante o crossfade) e
  saltava **0,446 m num frame** quando a raiz cruzava −0,2.
  Depois: maior passo de raiz **0,013 m/frame**. Vale p/
  qualquer clipe cuja raiz já codifica a queda (rindo também).
- Transições (maior passo/frame, rotação quadril/cabeça e
  raiz): pé→conversando 0,039 rad / 0,013 m;
  conversando→`levantar_mesa` 0,081 / 0,011;
  sentado→celular 0,073 / 0,014; idle→levantar_objeto
  0,069 / 0,015; objeto→`caminhar` 0,045 rad; parar celular
  0,044 rad. Mão do celular a 0,23 m da cabeça na fase 0,30.
- Offset de conversa por identidade: Marley entra na fase
  0,285, Marquise 0,696 (determinístico por personagem).
- Envelope de frase: 0,11 (escuta) a 1,00 (fala); pé que bate
  desvio 0,080 rad, cabeça viva 0,515 rad por cima do clipe.
- Pesos: nenhum vértice abaixo do meio do antebraço com peso
  de mão (pior 0,000) e soma dos pesos = 1 após a migração.

## Itens reais

### Transições e entrada nos clipes longos (1–8)
1. Correção do salto de 0,446 m/frame (acima):
   `_anim_raiz_min_y` medido dos quadros em `tocar_animacao`;
   compensação do assento só quando o clipe não codifica a
   queda na raiz.
2. `tocar_animacao(nome, duracao, fase_inicial)`: entrar no
   meio de loop longo (38–44 s) sem esperar o ciclo.
3. Re-tocar o mesmo loop não reinicia (diretor reafirmando o
   estado não faz gesto/boca saltarem).
4. Trocar mesa↔sofá da mesma família (conversando/rindo)
   preserva a fase e só desliza a raiz no crossfade
   (cabeça mesa 1,07 → sofá 1,01 medida).
5. `sentado_conversando_*` sem `fase_inicial` entra em ponto
   próprio da conversa por identidade (janta sem coro).
6. `falando_celular_mixamo` continua começando do zero de
   propósito: mão sobe ao ouvido na fase 0,15 (contato).
7. `fase_animacao()` pública (0..1, −1 sem animação) p/ o
   diretor sincronizar prop/contato sem contar tempo.
8. `info_animacao` ganha `familia`, `assento` (mesa 0,53 /
   sofá 0,47), `prop` (`pulso_d` celular, `entre_maos`
   objeto), `contato2` (pouso do objeto, fase 0,66),
   `deslocamento` (celular passeia: raiz até 0,26 m de lado
   e 0,41 m p/ frente e volta — diretor dá folga, não cola
   em parede/mesa) e `loop_longo`.

### Procedural sobre o mocap — `_camada_24h16` (9–20)
Envelope único `_frase_conversa16()` (seed da identidade)
lido por boca, corpo e dedos no mesmo frame; amplitude por
identidade (Marquise 1,25 / Kaick 1,35 / Amaric 0,65 /
Josias 0,55 / Marley 0,85). Overlay pequeno de propósito:
não briga com a mão do clipe.
9. Conversando: tronco acompanha a frase falando, recosta
   escutando.
10. Conversando: aceno de escuta (cabeça) nas pausas.
11. Conversando: olhar varre os interlocutores devagar
    (cede p/ `olhar_para` do diretor quando ativo).
12. Conversando: respiração nos ombros no ritmo do
    personagem, por cima do ritmo do ator do mocap.
13. Conversando: pé direito bate em rajadas quando anima;
    joelho esquerdo balança escutando.
14. Conversando: transferência de peso sentada (raiz x/y
    micro, irregular).
15. Celular: cabeça inclina p/ o aparelho após o contato e
    contra-respiração no braço direito (mão não balança
    junto com o peito).
16. Celular: aceno/tronco na escuta, pulso da mão livre
    marca a frase, joelho livre troca o peso por cima do
    passeio do clipe.
17. Objeto: cabeça olha o objeto na pega e no pouso (por
    fase, não tempo absoluto — encurtar a duração não
    dessincroniza).
18. Objeto: tremor fino de esforço nos ombros + peito
    comprimido + joelhos assentam sob o peso no transporte.
19. Objeto: alívio no pouso — ombros caem, tronco expira,
    mãos sacodem de leve ao soltar.
20. Boca: `falando` com seed da identidade (antes o mesmo
    seno p/ todo o elenco) no mesmo envelope do corpo;
    boca nova `esforco` no levantar_objeto (aperta na
    subida, segura no transporte, solta o ar no pouso).

### Dedos — `_dedos_24h16` (21–23)
21. Celular: mão direita fecha segurando o prop após o
    contato; esquerda gesticula no envelope.
22. Objeto: preensão das duas mãos fecha no contato
    (fase 0,08–0,16) e abre no pouso (0,62–0,72), em
    cascata por dedo com polegar em oposição.
23. Conversando: cascata gestual dos dedos no envelope da
    frase, repousando na escuta, mãos dessincronizadas.

### Corpo Mint — skinning mão/antebraço (24–25)
24. Peso de pulso começava no meio do antebraço (t≈0,47 de
    cotovelo→pulso no asset M) e peso de dedo na palma: com
    cotovelo dobrado fundo e pulso girado (mão no ouvido) a
    pele esticava como nadadeira. Regra anatômica em
    `corpo_mint.gd`: pulso só manda perto do pulso
    (smoothstep 0,55–1,00 ao longo cotovelo→pulso, largo p/
    não colapsar o antebraço em tubo na torção), dedo só
    depois da palma (0,95–1,10); excedente migra p/
    cotovelo/pulso do mesmo lado, soma preservada. Vale p/
    M/F, perto/longe, e p/ qualquer pose de pulso girado
    (não só o celular).
25. QA de pesos na malha real: pior peso de mão abaixo do
    meio do antebraço 0,000; soma = 1.

## Limites honestos / encenação pendente (diretor)

- Na captura close o antebraço do celular ainda lê fino e os
  dedos longos na pose mão-no-ouvido (torção extrema do
  pulso no clipe + juntas de dedo do conversor que não
  casam com a malha, já registrado nas unhas). Melhorou o
  espigão, não virou mão de gente — conferir no iPhone.
- Encenação continua do diretor em mundo/gameplay: cadeira/
  sofá nas âncoras `assento`, prop do celular em `pulso_d`
  (folga p/ o passeio `deslocamento`), objeto entre as mãos
  pegando na fase 0,13 e pousando 0,66 (`contato2`).
- `qa_24h_animacao14` não concluiu nesta rodada por timeout
  de CPU (165/0 até parar); rerodar quando a máquina folgar.
