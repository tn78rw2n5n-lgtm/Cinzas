# Ferramentas Mixamo

Conversão de animações Mixamo (FBX sem skin) para o formato de
quadros-chave de `scripts/personagem.gd` (rig Mint, 35 ossos).
Contexto, licença, acesso e integração proposta: `docs/mixamo.md`.

- `mixamo_para_mint.py` — conversor (FBX binário 7.4/7.5 ou ASCII,
  retarget por delta mundial com alinhamento T-pose → braços ao
  lado, colapso de clavícula/pescoço/espinhas/dedo do pé, raiz
  escalada, redução de quadros com erro limitado). Só numpy.
- `mapeamento.json` — mapa Mixamo → Mint dos 35 ossos + colapsados.
- `qa_mixamo.py` — QA numérico sintético (35 verificações):
  `python3 qa_mixamo.py`
- `reparar_truncado.py` — converte FBX truncado no download
  enxertando a estrutura de um FBX íntegro do mesmo exportador
  (confere prefixo de objetos e repouso; aborta se divergir).
  Curva enxertada é neutralizada p/ constante no repouso (nunca
  anima com o movimento do clipe de referência) e as conectadas
  a osso são nomeadas no relatório como perda real.
- `montar_assets.py` — monta `assets/animacoes_mixamo.json` com a
  configuração de cada clipe (flags + contato/boca/dedos/slerp):
  `python3 montar_assets.py` (FBX em `~/workspace/user/files/`).
  QA no jogo: `docs/ferramentas/qa_24h_mixamo.tscn`.

Exemplos (depois que o usuário baixar os FBX; ver lista em
`docs/mixamo.md` seção 5):

```bash
python3 mixamo_para_mint.py BreathingIdle.fbx --nome idle_mixamo \
    --loop --saida idle_mixamo.json
python3 mixamo_para_mint.py Walking.fbx --nome caminhar_mixamo \
    --loop --achatar-raiz-y --saida caminhar_mixamo.json
python3 mixamo_para_mint.py StandingToSitting.fbx \
    --nome sentar_sofa_mixamo --segura --altura-assento 0.47 \
    --saida sentar_sofa_mixamo.json
python3 mixamo_para_mint.py StandingToSitting.fbx \
    --nome levantar_sofa_mixamo --inverter \
    --saida levantar_sofa_mixamo.json
```

Não commitar FBX crus nem publicar os JSONs como pacote de
animações: a licença do Mixamo permite usar dentro do jogo, não
redistribuir os dados de animação (ver `docs/mixamo.md` seção 1).
