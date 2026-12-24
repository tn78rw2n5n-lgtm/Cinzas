#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
export XDG_DATA_HOME="$PWD/.godot-local/data"
export XDG_CONFIG_HOME="$PWD/.godot-local/config"
export XDG_CACHE_HOME="$PWD/.godot-local/cache"
exec "$PWD/.tools/Godot_v4.3-stable_linux.x86_64" --path "$PWD/jogo-godot/Cinzas-main" "$@"
