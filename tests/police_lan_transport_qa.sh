#!/bin/sh
# Two real ENet sessions using native imported Pet and original ridge patrol
# actors, not duplicated complete mountains. Run with current combined NetCoop.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
POLICE_LAN_ROLE=host POLICE_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 105 "$GODOT" --headless --path . --script tests/police_lan_transport_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
POLICE_LAN_ROLE=guest POLICE_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 105 "$GODOT" --headless --path . --script tests/police_lan_transport_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$GUEST" || b=$?;GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
grep -q 'POLICE LAN RESULT host 13 passed 0 failed' "$TMP/host.log"
grep -q 'POLICE LAN RESULT guest 11 passed 0 failed' "$TMP/guest.log"
