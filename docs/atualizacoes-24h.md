# Operação 24h — lista acumulada (2026-12-23)

Meta combinada: 3.500 itens reais verificados em 24h (roteiro/falas
intactos). Item só conta se for mudança real verificada; número
honesto, sem inflar. Esta lista soma as frentes da **onda 1** e a
integração/QA/publicação. Detalhe de cada item nos arquivos da
frente.

## Contagem honesta por frente (onda 1)

| Frente | Itens | Arquivo |
|---|---|---|
| Rostos/animação | 44 | `docs/atualizacoes-24h-rostos.md` |
| Casa grande | 75 | `docs/atualizacoes-24h-casa.md` |
| Cutscenes/interações | 52 | `docs/atualizacoes-24h-cutscenes.md` |
| Áudio/performance | 56 | `docs/atualizacoes-24h-audio-perf.md` |
| Mixamo (licença, conversão, 13 clipes) | 21 | `docs/atualizacoes-24h-mixamo.md` |
| **Subtotal antes da integração** | **248** | |
| Integração + QA (abaixo) | 9 | este arquivo |
| **Total acumulado** | **257 / 3.500** | |

## Integração (itens 249–257, verificados no QA abaixo)

249. Helper `_animacao_mixamo` no gameplay: toca o clipe Mixamo e
     cai no gesto procedural equivalente se o clipe/JSON faltar;
     `parar_em` agenda `parar_animacao()` (loop volta à pose do
     diretor). Nenhuma encenação congela sem o asset.
250. Inspeção dos objetos pegáveis usa o clipe pela altura real da
     peça: baixa (<0,55 m do piso) `pegar_chao_mixamo`, média
     `pegar_objeto_mixamo`; peça fixa mantém o gesto procedural.
251. Café na janela: fase beber usa `beber_cafe_mixamo` (loop,
     para em 5,6 s), fallback `beber_cafe_paisagem`.
252. Amaric entrando pela porta usa `abrir_porta_mixamo`,
     fallback `abrir_porta` procedural.
253. Risada coletiva sentado à mesa (`[todos riem]` do roteiro,
     só leitura) toca `sentar_rindo_mesa_mixamo` em quem está
     sentado, sem pisar em comer/beber em curso.
254. Objeto de inspeção atrás do Marley (>150°): vira com
     `virar_180_mixamo` aplicando o perfil `giro` ao nó em 1 s,
     sem giro seco nem lerp brigando durante a virada.
255. Trilha noite/café pré-aquecida no carregamento
     (`trilha_pronta()` + síntese deferred das duas camadas): a
     cutscene da janela não sintetiza 40 s de áudio no frame.
256. Texturas CC0 da casa viajam como texto: JPGs embutidos em
     `assets/texturas_cc0/*.jpg.b64.txt` com loader em
     `mundo.gd` (`_textura_cc0`: JPG importado → base64 decodificado
     → fallback procedural). O snapshot de publicação só aceita
     texto; os JPG binários ficam fora do repo sem perder a textura.
257. Correção das 6 falhas de dedos procedurais do
     `qa_24h_animacao` (fechar_gaveta, despedir, bater_palmas,
     espreguicar, limpar_mesa, pegar_prato): perfis de flexão do
     `_DEDOS_24H` reforçados; QA refeito abaixo.

## QA de integração (Godot 4.3 headless, HOME isolado)

- Menu: 17/17, zero SCRIPT ERROR.
- Playthrough ajudar (prólogo pulado): 60/60, zero SCRIPT ERROR.
- Playthrough recusar (prólogo pulado): 60/60, zero SCRIPT ERROR.
- `qa_24h_rostos`: 17 pass, 0 fail.
- `qa_24h_animacao`: 64 pass, 6 fail antes do item 257; após a
  correção dos dedos: **70 pass, 0 fail**, zero SCRIPT ERROR.
- `qa_24h_mixamo`: 64 pass, 0 fail.
- `qa_24h_cutscenes`: 99/99.
- `qa_24h_audio_perf`: 0 falhas.
- Roteiro/falas: nenhum texto de fala alterado (integração só lê
  prefixos/marcadores existentes).

## Limites honestos

- Voz continua vocalização sintética por formantes, não dublagem
  humana.
- FPS/calor/qualidade percebida só o iPhone 13 do autor confirma;
  QA headless não substitui o teste no aparelho.
- Encenação fina dos clipes (prop preso à mão no contato exato,
  folha da porta sincronizada) segue parcial: o corpo faz o gesto
  real, o prop acompanha pelo sistema existente.
