#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
export XDG_DATA_HOME="$PWD/.godot-local/novo/data"
export XDG_CONFIG_HOME="$PWD/.godot-local/novo/config"
export XDG_CACHE_HOME="$PWD/.godot-local/novo/cache"
godot="${GODOT_BIN:-$PWD/.tools/Godot_v4.3-stable_linux.x86_64}"
if [[ ! -x "$godot" ]]; then
    godot="$(command -v godot4 || command -v godot || true)"
fi
if [[ -z "$godot" ]]; then
    echo "Instale o Godot 4.3 ou defina GODOT_BIN com o caminho do executável." >&2
    exit 1
fi
project="$PWD/Cinzas-Godot"
if [[ " $* " != *" --import "* ]]; then
    for audio in casa noite; do
        if ! compgen -G "$project/.godot/imported/$audio.ogg-*.oggvorbisstr" >/dev/null; then
            "$godot" --path "$project" --headless --import
            break
        fi
    done
fi
exec "$godot" --path "$project" "$@"
