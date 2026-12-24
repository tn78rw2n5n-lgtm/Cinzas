#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
exec "$PWD/.tools/blender-4.5.7-linux-x64/blender" "${@:-Art/Characters/Elenco.blend}"
