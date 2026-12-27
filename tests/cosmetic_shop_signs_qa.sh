#!/bin/sh
# Existing exact authored sites plus two authenticated ordinary NetCoop peers.
set -eu
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
TMP=$(mktemp -d); HOST=; GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
mkdir -p "$TMP/sync" "$TMP/host" "$TMP/guest" "$TMP/local"
SNOW_LAN_ROLE=local XDG_DATA_HOME="$TMP/local" XDG_CACHE_HOME="$TMP/local" timeout 160 "$GODOT" --headless --path . --script tests/cosmetic_shop_signs_qa.gd
SNOW_LAN_ROLE=host SNOW_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/host" XDG_CACHE_HOME="$TMP/host" timeout 130 "$GODOT" --headless --path . --script tests/cosmetic_shop_signs_qa.gd >"$TMP/host.log" 2>&1 &
HOST=$!
SNOW_LAN_ROLE=guest SNOW_LAN_SYNC="$TMP/sync" XDG_DATA_HOME="$TMP/guest" XDG_CACHE_HOME="$TMP/guest" timeout 130 "$GODOT" --headless --path . --script tests/cosmetic_shop_signs_qa.gd >"$TMP/guest.log" 2>&1 &
GUEST=$!
a=0; b=0
wait "$HOST" || a=$?; HOST=
wait "$GUEST" || b=$?; GUEST=
cat "$TMP/host.log" "$TMP/guest.log"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
