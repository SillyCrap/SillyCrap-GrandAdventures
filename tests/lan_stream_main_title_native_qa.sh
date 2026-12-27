#!/bin/sh
# Current exact source-native artifact input. This runner never writes a
# signed certificate or modifies the supplied author folder. Large test:
# two real Main processes coexist, allow sufficient RAM and disk.
set -eu
cd "$(dirname "$0")/.."
[ "$#" -ge 1 ] || { echo "usage: tests/lan_stream_main_title_native_qa.sh /absolute/current-native-author-drafts [godot]" >&2; exit 2; }
DRAFTS="$1"; GODOT="${2:-godot}"; TMP="$(mktemp -d)"; HOST=; GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; if [ "${KEEP_LAN_MAIN_LOGS:-0}" = 1 ]; then echo "Full Main LAN logs: $TMP"; else rm -rf "$TMP"; fi' EXIT INT TERM
mkdir -p "$TMP/sync"
for role in host guest; do
  DATA="$TMP/$role/godot/app_userdata/The Grand Adventures of Stiffles & Larry"
  mkdir -p "$DATA"
  for f in lower-actual-authoring.draft.res high-actual-authoring.draft.res high-prepared-audit.prepared-draft.res world_stream_checkpoint_registry.draft.res queen_cave_stream_exact.res land_cell_packs building_assembly_bakes_v3 building_stream_proxy_v1 region_bakes; do
    [ -e "$DRAFTS/$f" ] || { echo "missing exact source artifact $f" >&2; exit 2; }
    cp -a "$DRAFTS/$f" "$DATA/"
  done
done
export LAN_STREAM_SYNC="$TMP/sync" LIGHT_WORLD=0
run_role() {
  role="$1"
  LAN_STREAM_ROLE="$role" XDG_DATA_HOME="$TMP/$role" XDG_CACHE_HOME="$TMP/$role/cache" XDG_CONFIG_HOME="$TMP/$role/config" timeout 850 "$GODOT" --headless --path . --script tests/lan_stream_main_title_native_qa.gd -- --staged-title-startup --spawn-local-production-qa --experimental-world-stream-select --experimental-baked-cell-stream --experimental-world-stream-host --experimental-lan-guest-presentation --building-bake-read --skip-shader-warmup
}
run_role host >"$TMP/host.log" 2>&1 & HOST=$!
run_role guest >"$TMP/guest.log" 2>&1 & GUEST=$!
a=0; b=0; wait "$HOST" || a=$?; HOST=; wait "$GUEST" || b=$?; GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
