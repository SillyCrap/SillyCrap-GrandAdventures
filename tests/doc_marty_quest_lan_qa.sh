#!/bin/sh
# Native authenticated same-build fixture with the actual private projection.
# Port 47810 must be free. This never opens a real campaign/save.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
HOST=
GUEST=
OLD=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; if [ -n "$OLD" ]; then kill "$OLD" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest" "$TMP/old9" "$TMP/old10" "$TMP/old11" "$TMP/old12" "$TMP/old13"
JUI_LAN_ROLE=host JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 540 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
JUI_LAN_ROLE=old9 JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old9" XDG_CACHE_HOME="$TMP/old9" timeout 100 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/old9.log" 2>&1 &
OLD=$!
o9=0;wait "$OLD" || o9=$?;OLD=
JUI_LAN_ROLE=old10 JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old10" XDG_CACHE_HOME="$TMP/old10" timeout 100 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/old10.log" 2>&1 &
OLD=$!
o=0;wait "$OLD" || o=$?;OLD=
JUI_LAN_ROLE=old11 JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old11" XDG_CACHE_HOME="$TMP/old11" timeout 120 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/old11.log" 2>&1 &
OLD=$!
o11=0;wait "$OLD" || o11=$?;OLD=
JUI_LAN_ROLE=old12 JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old12" XDG_CACHE_HOME="$TMP/old12" timeout 120 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/old12.log" 2>&1 &
OLD=$!
o12=0;wait "$OLD" || o12=$?;OLD=
JUI_LAN_ROLE=old13 JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old13" XDG_CACHE_HOME="$TMP/old13" timeout 120 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/old13.log" 2>&1 &
OLD=$!
o13=0;wait "$OLD" || o13=$?;OLD=
JUI_LAN_ROLE=guest JUI_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 420 "$GODOT" --headless --path . --script tests/doc_marty_quest_lan_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$GUEST" || b=$?;GUEST=
cat "$TMP/host.log" "$TMP/old9.log" "$TMP/old10.log" "$TMP/old11.log" "$TMP/old12.log" "$TMP/old13.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ] && [ "$o" -eq 0 ] && [ "$o9" -eq 0 ] && [ "$o11" -eq 0 ] && [ "$o12" -eq 0 ] && [ "$o13" -eq 0 ]
grep -q 'DOC MARTY LAN host 20/20' "$TMP/host.log"
grep -q 'DOC MARTY LAN guest 27/27' "$TMP/guest.log"
grep -q 'DOC MARTY LAN old9 4/4' "$TMP/old9.log"
grep -q 'DOC MARTY LAN old10 4/4' "$TMP/old10.log"
grep -q 'DOC MARTY LAN old11 4/4' "$TMP/old11.log"
grep -q 'DOC MARTY LAN old12 4/4' "$TMP/old12.log"
grep -q 'DOC MARTY LAN old13 4/4' "$TMP/old13.log"
! grep -Eq 'SCRIPT ERROR|ERROR:' "$TMP/host.log" "$TMP/old9.log" "$TMP/old10.log" "$TMP/old11.log" "$TMP/old12.log" "$TMP/old13.log" "$TMP/guest.log"
