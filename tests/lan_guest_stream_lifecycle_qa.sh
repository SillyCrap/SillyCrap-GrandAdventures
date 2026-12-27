#!/bin/sh
# Actual source-only ENet guest presentation and native local geometry.
# Exact native authoring drafts from original source are inputs, never a
# production package. Host builds its scoped providers before guest for RAM.
set -eu
cd "$(dirname "$0")/.."
[ "$#" -ge 1 ] || { echo 'usage: tests/lan_guest_stream_lifecycle_qa.sh /absolute/native-author-drafts [godot]' >&2; exit 2; }
DRAFTS="$1"; GODOT="${2:-godot}"
for f in lower-actual-authoring.draft.res high-actual-authoring.draft.res high-prepared-audit.prepared-draft.res world_stream_checkpoint_registry.draft.res queen_cave_stream_exact.res; do [ -f "$DRAFTS/$f" ] || { echo "Missing exact native draft $f" >&2; exit 2; }; done
TMP="$(mktemp -d)"; HOST=; GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; if [ "${KEEP_LAN_GUEST_LOGS:-0}" = 1 ]; then echo "Native LAN guest QA logs: $TMP"; else rm -rf "$TMP"; fi' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
export LAN_STREAM_DRAFTS="$DRAFTS" LAN_STREAM_SYNC="$TMP/sync" LIGHT_WORLD=0
LAN_STREAM_ROLE=host XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" XDG_CONFIG_HOME="$TMP/host" timeout 240 "$GODOT" --headless --path . --script res://tests/lan_guest_stream_lifecycle_qa.gd -- --experimental-baked-cell-stream --experimental-world-stream-host --experimental-lan-guest-presentation --building-bake-read --building-bake-write --building-stream-proxy-write --building-stream-proxy-write-expanded >"$TMP/host.log" 2>&1 & HOST=$!
LAN_STREAM_ROLE=guest XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" XDG_CONFIG_HOME="$TMP/guest" timeout 240 "$GODOT" --headless --path . --script res://tests/lan_guest_stream_lifecycle_qa.gd -- --experimental-baked-cell-stream --experimental-world-stream-host --experimental-lan-guest-presentation --building-bake-read --building-bake-write --building-stream-proxy-write --building-stream-proxy-write-expanded >"$TMP/guest.log" 2>&1 & GUEST=$!
a=0; b=0; wait "$HOST" || a=$?; HOST=; wait "$GUEST" || b=$?; GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
