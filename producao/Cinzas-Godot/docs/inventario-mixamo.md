# Inventário da biblioteca Mixamo

A biblioteca JSON contém 23 entradas. O carregador de runtime valida metadados, quadros e vetores antes de liberar cada clipe. A auditoria estática encontrou 22 clipes com duração e amostras válidas. Os 35 canais de osso presentes na biblioteca têm entrada no mapa de retarget; cada clipe válido contém entre 16 e 35 canais. A cobertura real do esqueleto é medida separadamente pelo teste headless. A entrada `sentado_conversando_sofa_mixamo` está incompleta e é ignorada pelo carregador.

| Clipe | Duração | Ossos animados | Comportamento |
|---|---:|---:|---|
| Sentar e rir à mesa (`sentar_rindo_mesa_mixamo`) | 8.33 s | 35 | Loop |
| Sentar e rir no sofá (`sentar_rindo_sofa_mixamo`) | 8.33 s | 35 | Loop |
| Correr (`correr_mixamo`) | 0.70 s | 35 | Loop |
| Começar a andar (`comecar_andar_mixamo`) | 2.93 s | 35 | Ação única |
| Andar carregando objeto longo (`andar_rifle_mixamo`) | 3.37 s | 35 | Loop |
| Pegar objeto (`pegar_objeto_mixamo`) | 3.42 s | 35 | Ação única |
| Pegar objeto no chão (`pegar_chao_mixamo`) | 4.78 s | 35 | Ação única |
| Beber café (`beber_cafe_mixamo`) | 8.87 s | 35 | Loop |
| Levantar peso (`levantar_peso_mixamo`) | 7.20 s | 35 | Ação única |
| Abrir porta (`abrir_porta_mixamo`) | 5.23 s | 35 | Ação única |
| Levantar do assento (`levantar_assento_mixamo`) | 2.77 s | 35 | Ação única |
| Sentar no assento (`sentar_assento_mixamo`) | 2.77 s | 35 | Mantém pose final |
| Virar 180 graus (`virar_180_mixamo`) | 1.00 s | 35 | Ação única |
| Virar à esquerda andando (`virar_esquerda_andando_mixamo`) | 1.18 s | 29 | Ação única |
| Sentar na cadeira (`sentar_cadeira_mixamo`) | 2.23 s | 35 | Mantém pose final |
| Levantar da cadeira (`levantar_cadeira_mixamo`) | 2.23 s | 35 | Ação única |
| Sentado segurando objeto (`sentado_arma_mixamo`) | 4.80 s | 35 | Loop |
| Parar de andar (`parar_andar_mixamo`) | 3.00 s | 35 | Ação única |
| Juntar objetos (`juntar_objetos_mixamo`) | 5.97 s | 16 | Ação única |
| Conversar sentado à mesa (`sentado_conversando_mesa_mixamo`) | 44.05 s | 35 | Loop |
| `sentado_conversando_sofa_mixamo` | — | — | Incompleto; ignorado |
| Falar ao celular (`falando_celular_mixamo`) | 38.83 s | 35 | Loop |
| Levantar objeto (`levantar_objeto_mixamo`) | 11.50 s | 35 | Ação única |

## Notas de integração

- Os clipes usam nomes de ossos retargeteados para o esqueleto de Marley; o mapeamento também tenta localizar os mesmos nomes no rig de Marquise.
- A camada Mixamo é aplicada após a locomação procedural. Ações únicas bloqueiam temporariamente o deslocamento do jogador.
- `pegar_objeto_mixamo` está associado à interação com o farol na exploração da casa.
- A auditoria estrutural não confirma fidelidade visual nem substitui a execução do projeto no Godot 4.3.
