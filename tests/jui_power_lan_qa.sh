#!/bin/sh
# Native Godot actual asset project, two scoped ENet scenes, no full mountain.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
JUI_LAN_ROLE=host JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 110 "$GODOT" --headless --path . --script tests/jui_power_lan_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
JUI_LAN_ROLE=guest JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 110 "$GODOT" --headless --path . --script tests/jui_power_lan_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$GUEST" || b=$?;GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
grep -q 'JUI LAN RESULT host 22 passed 0 failed' "$TMP/host.log"
grep -q 'JUI LAN RESULT guest 16 passed 0 failed' "$TMP/guest.log"
! grep -Eq 'SCRIPT ERROR|ERROR:' "$TMP/host.log" "$TMP/guest.log"
