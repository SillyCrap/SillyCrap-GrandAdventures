#!/bin/sh
# Actual separate production ENet authentication peers, no campaign.
# Requires a free UDP 47810. Run apart from the huge full-world proof.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
export DUNGEON_LAN_OLD_PROTOCOL=${DUNGEON_LAN_OLD_PROTOCOL:-14}
TMP=$(mktemp -d)
HOST=
OLD=
trap 'for p in "$HOST" "$OLD"; do [ -z "$p" ] || kill "$p" 2>/dev/null || true; done; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/old14"
DUNGEON_LAN_ROLE=host DUNGEON_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" timeout 90 "$GODOT" --headless --path . --max-fps 45 --script tests/doc_dungeon_lan_old_token_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
DUNGEON_LAN_ROLE=old14 DUNGEON_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/old14" timeout 90 "$GODOT" --headless --path . --max-fps 45 --script tests/doc_dungeon_lan_old_token_qa.gd > "$TMP/old14.log" 2>&1 &
OLD=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$OLD" || b=$?;OLD=
cat "$TMP/host.log" "$TMP/old14.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
grep -q 'LAN OLD TOKEN HOST PASS' "$TMP/host.log"
grep -q 'LAN OLD TOKEN CLIENT PASS' "$TMP/old14.log"
! grep -q 'SCRIPT ERROR' "$TMP/host.log" "$TMP/old14.log"
