# Atualizações 24h — Onda 27: sistemas (integração onda 26)

Escopo: `scripts/gameplay.gd` (diretor), `camera_rig.gd`,
`hud.gd`, `audio_sintetico.gd`, `otimizacao.gd`,
`visual.gd` + QA novo (`qa_24h_sistemas27`). A casa 26
pôs prateleira alta no quarto 2, trio de quadros no
estar superior, mangueira e ferramentas no muro do
quintal, prateleira de toalhas no banheiro, pendente
sobre a mesinha da sala, sino de vento na grade da
sacada e cesto de mantas no estar superior; a animação
26 mexeu só em `corpo_mint.gd` (rosto/roupa), sem
animação nova pra ligar. As órfãs ligáveis do catálogo
já tinham esgotado na onda 25 (restou
`segurar_rosto_outro`, gesto em outra pessoa), então
esta onda liga os props da casa 26 por gesto temático
já existente no ciclo certo (append no fim, sem quebrar
os giros anteriores), som no contato e ambiente por
proximidade. Roteiro/falas intactos (md5 de
`prologo-roteiro-usuario.md`,
`capitulo1-roteiro-usuario.md`, `prologo.gd` e
`capitulo1.gd` conferidos antes/depois, iguais). Nada
publicado.

Verificação (cópia isolada em `~/workspace/.qa27-sistemas/`,
HOME isolado, Godot 4.3 headless, zero `SCRIPT ERROR`):
QA novo `qa_24h_sistemas27` **46/46**;
regressão `qa_24h_sistemas26` **48/48**.

## Gestos da casa 26 nos ciclos (append temático)

1. Quadro (13→14, ciclo mais curto): +
   `trocar_lampada` (pendente sobre a mesinha da sala).
2. Caderno (34→35): + `guardar_livro_estante`
   (prateleira alta do quarto 2, livros).
3. Foto (35→36, ciclo do banheiro): +
   `secar_maos_toalha` (prateleira de toalhas).
4. Caixinha (40→41): + `dobrar_cobertor` (cesto de
   mantas do estar superior).
5. Animal/quintal (27→28): + `enrolar_mangueira`
   (mangueira no muro do quintal).
6. Animal/quintal (28→29): + `juntar_po_pa_lixo`
   (pá e enxada no muro do quintal).
7. Encerrar a inspeção para os seis gestos novos
   (loop `dobrar_cobertor`/`enrolar_mangueira` não
   vazam pra exploração).

## Som no contato (pendente, prateleira, toalha, manta, muro)

8. Lâmpada rosqueia no contato de `trocar_lampada`
   (vidro, fase 0,40).
9. Livro volta à prateleira no contato de
   `guardar_livro_estante` (papel, fase 0,45).
10. Toalha seca a mão no contato de
    `secar_maos_toalha` (tecido, fase 0,35).
11. Manta dobra no contato de `dobrar_cobertor`
    (tecido, fase 0,40).
12. Mangueira enrola no contato de
    `enrolar_mangueira` (tecido, fase 0,40).
13. Pá junta o pó no contato de `juntar_po_pa_lixo`
    (metal, fase 0,35).

## Ambiente da casa 26 (perto ouve, longe silêncio)

14. Sino de vento da grade leste da sacada tilinta a
    menos de 2,7 m, a cada 10–18 s. Contador
    `_sino_vento_ouvido27`.
15. Pendente sobre a mesinha da sala zumbe/balança a
    menos de 2,5 m, a cada 18–30 s. Contador
    `_pendente_sala_ouvido27`.
16. Pá e enxada do muro do quintal tilintam a menos
    de 2,7 m, a cada 20–34 s. Contador
    `_ferramentas_muro_ouvidas27`.
17. Frascos da prateleira de toalhas do banheiro
    tilintam a menos de 2,5 m, a cada 16–28 s.
    Contador `_frascos_toalha_ouvidos27`. Distância ao
    quadrado nos quatro, sem sqrt por frame; intervalos
    longos e raio curto pra não empilhar com os
    ambientes das ondas 19–26. Trio de quadros e cesto
    de mantas não ganharam ambiente (quadro/manta
    parados não soam sozinhos); entraram pelos gestos.
18. `Audio.sino_vento_sacada(variacao)`: cinco tubos
    metálicos na brisa, cacheado.
19. `Audio.pendente_mesinha_sala(variacao)`: zumbido
    grave curto + toque do suporte, cacheado.
20. `Audio.ferramentas_muro_quintal(variacao)`: metal
    oco raro contra o muro, cacheado.
21. `Audio.frascos_prateleira_toalha(variacao)`:
    vidro leve no azulejo, cacheado.
22. `preaquecer_casa_noite` inclui os quatro.

## Câmera, HUD, visual, otimização (guardas de escrita)

23. Câmera: `pitch_min` do teto por entradas exatas
    cacheadas (sobra + comprimento) — parado dentro
    de casa não paga `asin`/`clampf` por frame
    (contador `escritas_evitadas27`).
24. Câmera: `pitch_max` do piso idem (falta +
    comprimento).
25. HUD: largura da barra de saúde por valor exibido
    exato cacheado — barra assentada com fundo visível
    não paga multiplicação/divisão/`absf` por frame
    (contador `escritas_evitadas27`).
26. HUD: largura da barra de contaminação idem.
27. Visual: último perfil de cômodo em slot
    (cômodo+nível) — pedido repetido não monta chave
    String + hash (contador `leituras_evitadas27`).
28. Visual: `limpar_cache` solta o slot de cômodo
    junto (pressão de memória não segura dicionário
    pelo atalho).
29. Otimização: resto dos timers de setor/memória por
    subtração no caso comum (< 2 intervalos); `fmod`
    só no hitch grande (contador `fmod_evitados27`).
30. Otimização: wrap do anel de amostras de frame por
    comparação, sem módulo por frame.

## Contagem

**30 itens** nesta onda. Acumulado da frente de sistemas:
~4.001 + 30 = **~4.031** (sem somar as frentes paralelas
de animação/casa das ondas 26–27, que a integração final
fecha — número honesto, sem inflar com contagem alheia).
Onda menor porque as órfãs ligáveis esgotaram: gesto só
entrou onde havia prop novo da casa 26 pedindo lugar,
não append em todos os ciclos pra fazer número.

## Limites honestos

- Fases de contato são lidas dos quadros pelo diretor
  (0,45 livro, 0,40 lâmpada/manta/mangueira, 0,35
  toalha/pá), não metadado do corpo: se a frente de
  animação retocar os quadros, dessincroniza.
- Ambiente da casa 26 é por distância ao ponto fixo
  (1,95/4,5/−6,15; 0,9/2,42/−8,5; −5,62/1,12/−3,55;
  0,68/1,95/−17,45), não por nó do mundo: se a frente
  casa mover os props, o som fica no lugar velho
  (mesmo limite das ondas 19–26). Sino de vento perto
  do catavento central (onda 26) e do catavento do
  canto leste pode empilhar na sacada — conferir de
  ouvido no aparelho; intervalos longos/raio curto
  mitigam, não garantem.
- Gestos são poses antigas do catálogo com lugar novo
  (props da casa 26), não animação nova — qualidade do
  gesto é o teste no iPhone 13. `segurar_rosto_outro`
  segue órfã de propósito.
- Guardas/cache são medidos por contador no QA
  headless, não FPS no aparelho. Caches de pitch e de
  largura são por entrada exata: andando/animando
  recalcula (correto), só o assentado economiza. Slot
  de cômodo guarda referência ao perfil somente-leitura
  já cacheado; `limpar_cache` solta o slot.
