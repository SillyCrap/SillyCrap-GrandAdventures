#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO_ROOT:-$(cd "$HERE/../../.." && pwd)}"
GODOT="${GODOT_BIN:-godot}"
SCOPE="$(mktemp -d "${TMPDIR:-/tmp}/tarot-state-qa.XXXXXX")"
cleanup() {
    if [[ "${KEEP_SCOPE:-0}" == "1" ]]; then
        printf 'Kept QA scope: %s\n' "$SCOPE"
    else
        rm -rf -- "$SCOPE"
    fi
}
trap cleanup EXIT
mkdir -p "$SCOPE/scripts" "$SCOPE/assets/ui/tarot" "$SCOPE/conf" "$SCOPE/data" "$SCOPE/cache"
for source in game.gd save_game.gd dev_cheats.gd tarot_chain.gd tarot_boss_battle.gd tarot_boss_encounter.gd; do
    cp "$REPO/scripts/$source" "$SCOPE/scripts/"
done
cp "$REPO/assets/ui/tarot/deck.gd" "$SCOPE/assets/ui/tarot/"
cp "$HERE"/stubs/*.gd "$SCOPE/scripts/"
cp "$HERE/project.godot" "$HERE/test_state.gd" "$HERE/test_battle.gd" "$SCOPE/"
export XDG_CONFIG_HOME="$SCOPE/conf" XDG_DATA_HOME="$SCOPE/data" XDG_CACHE_HOME="$SCOPE/cache"
"$GODOT" --headless --editor --import --path "$SCOPE" --quit >"$SCOPE/import.log" 2>&1 || { cat "$SCOPE/import.log"; exit 1; }
timeout 60 "$GODOT" --headless --path "$SCOPE" -s res://test_state.gd | tee "$SCOPE/test.log"

timeout 60 "$GODOT" --headless --path "$SCOPE" -s res://test_battle.gd | tee "$SCOPE/battle.log"
