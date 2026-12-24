#!/usr/bin/env bash
# Gera outra cópia. Não altera os modelos de aprovação.
set -euo pipefail
fonte="$(cd -- "$(dirname -- "$0")" && pwd)"
raiz="$(cd "$fonte/../../.." && pwd)"
blender="${BLENDER:-$raiz/.tools/blender-4.5.7-linux-x64/blender}"
destino="$(mktemp -d "${TMPDIR:-/tmp}/Josias-XXXXXXXX")"
printf 'Saída em %s\n' "$destino"
mkdir -p "$destino/Superficies"
executar_blender() {
    "$blender" -b -t 8 --factory-startup --python-exit-code 1 -P "$fonte/$1" -- "${@:2}"
}
executar_blender josias.py "$destino/Superficies" superficies
python3 "$fonte/canais.py" "$raiz/Art" "$destino/Fonte/Mapas" "$destino/Superficies"
executar_blender josias.py "$destino" glb
executar_blender conferir.py "$destino"
executar_blender previa.py "$destino/Previa" "$destino/Josias.glb" \
    rosto_0 rosto_90 rosto_154 retrato_-25 josias_15 jogo_0 jogo_90 jogo_180 gesto_-27 campo_0
printf 'Reconstrução concluída em %s\n' "$destino"

