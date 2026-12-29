#!/bin/sh
# Native authenticated same-build fixture with the actual private projection.
# Port 47810 must be free. This never opens a real campaign/save.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
JUI_LAN_ROLE=host JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 110 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
JUI_LAN_ROLE=guest JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 110 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$GUEST" || b=$?;GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
grep -q 'DOC MARTY LAN host 9/9' "$TMP/host.log"
grep -q 'DOC MARTY LAN guest 11/11' "$TMP/guest.log"
! grep -Eq 'SCRIPT ERROR|ERROR:' "$TMP/host.log" "$TMP/guest.log"
