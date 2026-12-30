#!/bin/sh
# Cauldron of Reincarnation: full resident worlds, real ENet, isolated profiles. Expects imported
# project assets and free UDP 47810; memory for two native worlds.
# Run the small old-token protocol check separately, not concurrently.
# Default to the documented supported handheld source setting on low RAM.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
export LIGHT_WORLD=${LIGHT_WORLD:-1}
TMP=$(mktemp -d)
HOST=
GUEST=
trap 'for p in "$HOST" "$GUEST"; do [ -z "$p" ] || kill "$p" 2>/dev/null || true; done; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
DUNGEON_LAN_ROLE=host DUNGEON_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" timeout 1200 "$GODOT" --headless --path . --max-fps 45 --script tests/doc_cauldron_lan_main_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
DUNGEON_LAN_ROLE=guest DUNGEON_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" timeout 1200 "$GODOT" --headless --path . --max-fps 45 --script tests/doc_cauldron_lan_main_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
a=0;b=0
wait "$HOST" || a=$?;HOST=
wait "$GUEST" || b=$?;GUEST=
for role in host guest; do
 echo "===== $role"
 cat "$TMP/$role.log"
done
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
grep -q 'DUNGEON LAN host RESULT' "$TMP/host.log"
grep -q 'DUNGEON LAN guest RESULT' "$TMP/guest.log"
! grep -q 'SCRIPT ERROR' "$TMP/host.log" "$TMP/guest.log"
