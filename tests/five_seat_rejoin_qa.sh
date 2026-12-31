#!/bin/sh
# Mixed resident five-seat (four local host seats plus one ENet guest).
# Real Main join/leave, Game and SaveGame; scoped world/title presentation.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d /tmp/five-seat-rejoin-qa-XXXXXX)
H=""
G=""
trap 'if [ -n "$H" ];then kill "$H" 2>/dev/null || true;fi; if [ -n "$G" ];then kill "$G" 2>/dev/null || true;fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest"
FIVE_REJOIN_ROLE=host FIVE_REJOIN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 100 "$GODOT" --headless --path . --max-fps 120 tests/five_seat_rejoin_qa.tscn >"$TMP/host.log" 2>&1 & H=$!
FIVE_REJOIN_ROLE=guest FIVE_REJOIN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 100 "$GODOT" --headless --path . --max-fps 120 tests/five_seat_rejoin_qa.tscn >"$TMP/guest.log" 2>&1 & G=$!
A=0;B=0
wait "$H" || A=$?
H=""
wait "$G" || B=$?
G=""
cat "$TMP/host.log" "$TMP/guest.log"
[ "$A" -eq 0 ] && [ "$B" -eq 0 ]
! grep -qE 'SCRIPT ERROR|^ERROR:' "$TMP/host.log" "$TMP/guest.log"
