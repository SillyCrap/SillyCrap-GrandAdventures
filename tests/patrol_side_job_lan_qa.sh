#!/bin/sh
# Requires native Godot assets imported in the assembled project. Two real
# ENet processes on the local loopback, no full-world memory duplication.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d)
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest" "$TMP/local"
PATROL_LAN_ROLE=host PATROL_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 180 "$GODOT" --headless --path . --script tests/patrol_side_job_lan_qa.gd >"$TMP/host.log" 2>&1 &
HOST=$!
PATROL_LAN_ROLE=guest PATROL_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 180 "$GODOT" --headless --path . --script tests/patrol_side_job_lan_qa.gd >"$TMP/guest.log" 2>&1 &
GUEST=$!
a=0; b=0
wait "$HOST" || a=$?
HOST=
wait "$GUEST" || b=$?
GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
PATROL_LAN_ROLE=local PATROL_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/local" XDG_CACHE_HOME="$TMP/local" timeout 170 "$GODOT" --headless --path . --script tests/patrol_side_job_lan_qa.gd
