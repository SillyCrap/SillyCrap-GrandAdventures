#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO_ROOT:-$(cd "$HERE/../../.." && pwd)}"
GODOT="${GODOT_BIN:-godot}"
SCOPE="$(mktemp -d "${TMPDIR:-/tmp}/tarot-mansion-pickup-qa.XXXXXX")"
cleanup() {
    if [[ "${KEEP_SCOPE:-0}" == "1" ]]; then
        printf 'Kept QA scope: %s\n' "$SCOPE"
    else
        rm -rf -- "$SCOPE"
    fi
}
trap cleanup EXIT
mkdir -p "$SCOPE/scripts/visual" "$SCOPE/shaders" "$SCOPE/assets/ui/tarot" "$SCOPE/assets/textures/painted" "$SCOPE/assets/shared/world_detail" "$SCOPE/assets/models/kit" "$SCOPE/conf" "$SCOPE/data" "$SCOPE/cache"
for f in game.gd save_game.gd dev_cheats.gd tarot_chain.gd scary_mansion.gd scary_mansion_plan.gd rider_waite_anomalies.gd rider_waite_boundary.gd step_up.gd tarot_mansion_pickup.gd; do
    cp "$REPO/scripts/$f" "$SCOPE/scripts/"
done
cp "$HERE/../tarot_state_scope/stubs/"*.gd "$SCOPE/scripts/"
cp "$HERE/stubs/"*.gd "$SCOPE/scripts/"
for f in closed_room.gd painted_mesh.gd window_rooms.gd; do cp "$REPO/scripts/visual/$f" "$SCOPE/scripts/visual/"; done
for f in closed_room_glass.gdshader closed_room_interior.gdshader jade_window_room.gdshader rider_waite_boundary.gdshader rider_waite_cracked_earth.gdshader; do cp "$REPO/shaders/$f" "$SCOPE/shaders/"; done
for f in face_01.jpg back.jpg deck.gd; do cp "$REPO/assets/ui/tarot/$f" "$SCOPE/assets/ui/tarot/"; done
for f in cobbles.png cobbles_n.png planks.png rock_n.png tiles.png tiles_n.png timber.png timber_n.png; do cp "$REPO/assets/textures/painted/$f" "$SCOPE/assets/textures/painted/"; done
for f in window_occupant_bakes.webp window_room_bakes.webp; do cp "$REPO/assets/textures/$f" "$SCOPE/assets/textures/"; done
for f in stony_dirt_path_normal.webp stony_dirt_path_color.webp; do cp "$REPO/assets/shared/world_detail/$f" "$SCOPE/assets/shared/world_detail/"; done
cp "$REPO/assets/models/kit/rocks_b.glb" "$SCOPE/assets/models/kit/"
cp "$REPO/assets/models/stiffles.glb" "$REPO/assets/models/larry.glb" "$SCOPE/assets/models/"
cp "$HERE/project.godot" "$HERE/test_pickup.gd" "$HERE/test_actual_mansion_pickup.gd" "$HERE/render_card.gd" "$SCOPE/"
export XDG_CONFIG_HOME="$SCOPE/conf" XDG_DATA_HOME="$SCOPE/data" XDG_CACHE_HOME="$SCOPE/cache"
"$GODOT" --headless --editor --import --path "$SCOPE" --quit >"$SCOPE/import.log" 2>&1 || { cat "$SCOPE/import.log"; exit 1; }
timeout 60 "$GODOT" --headless --fixed-fps 120 --path "$SCOPE" -s res://test_pickup.gd | tee "$SCOPE/ownership.log"
timeout 100 "$GODOT" --headless --fixed-fps 120 --path "$SCOPE" -s res://test_actual_mansion_pickup.gd | tee "$SCOPE/actual-route.log"
