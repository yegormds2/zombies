#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ -x build/neon-outbreak.x86_64 && -z ${GODOT:-} && ${1:-} != --export && ${1:-} != --smoke && ${1:-} != --source ]]; then
    exec ./build/neon-outbreak.x86_64 -- "$@"
fi
if [[ ${1:-} == --source ]]; then shift; fi
if [[ -z ${GODOT:-} ]]; then
    for candidate in godot4 godot; do
        if command -v "$candidate" >/dev/null; then
            GODOT=$candidate
            break
        fi
    done
fi
if [[ -z ${GODOT:-} ]]; then
    echo "Godot 4.3+ is required. Set GODOT to the executable path. See README.md." >&2
    exit 127
fi
version=$("$GODOT" --version)
if [[ ! $version =~ ^4\.([0-9]+) ]] || (( BASH_REMATCH[1] < 3 )); then
    echo "Expected Godot 4.3 or newer in the 4.x series, found $version" >&2
    exit 1
fi
if [[ ! -d .godot/imported || -n $(find art sound -type f ! -name '*.import' -newer .godot/imported -print -quit) || ${1:-} == --export || ${1:-} == --smoke ]]; then
    "$GODOT" --headless --single-threaded-scene --path . --import
fi
case "${1:-}" in
    --export)
        mkdir -p build
        touch build/.gdignore
        "$GODOT" --headless --path . --export-release "Linux" build/neon-outbreak.x86_64
        chmod +x build/neon-outbreak.x86_64
        du -h build/neon-outbreak.x86_64
        ;;
    --smoke)
        log=$(mktemp)
        trap 'rm -f "$log"' EXIT
        timeout 90 "$GODOT" --headless --path . --quit-after 20 -- --smoke 2>&1 | tee "$log"
        grep -q 'NEON SMOKE  0 failures' "$log" && ! grep -q 'SCRIPT ERROR\|^ERROR:' "$log" || exit 1
        ;;
    *) exec "$GODOT" --path . -- "$@" ;;
esac
