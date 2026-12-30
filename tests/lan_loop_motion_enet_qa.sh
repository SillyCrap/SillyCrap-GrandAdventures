#!/bin/sh
# Actual independent resident ENet peers using imported Pet rigs on an isolated native floor.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
H=
G=
trap 'if [ -n "$H" ]; then kill "$H" 2>/dev/null || true;fi; if [ -n "$G" ]; then kill "$G" 2>/dev/null || true;fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
MOTION_LAN_ROLE=host MOTION_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 170 "$GODOT" --headless --path . tests/lan_loop_motion_enet_qa.tscn >"$TMP/host.log" 2>&1 &
H=$!
MOTION_LAN_ROLE=guest MOTION_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 170 "$GODOT" --headless --path . tests/lan_loop_motion_enet_qa.tscn >"$TMP/guest.log" 2>&1 &
G=$!
A=0;B=0
wait "$H" || A=$?
H=
wait "$G" || B=$?
G=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$A" -eq 0 ] && [ "$B" -eq 0 ]
