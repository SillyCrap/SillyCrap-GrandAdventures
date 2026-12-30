#!/bin/sh
# Run only after the actual native project imports successfully, on an
# isolated checkout. No public network, save, APK or release is emitted.
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
QA=${1:-tests/jinx_lan_wire_native_qa.gd}
ROOT=${JINX_QA_OUTPUT:-$(mktemp -d)}
mkdir -p "$ROOT/sync" "$ROOT/host" "$ROOT/guest"
host=; guest=
trap '[ -z "$host" ] || kill "$host" 2>/dev/null || true; [ -z "$guest" ] || kill "$guest" 2>/dev/null || true' EXIT INT TERM
JINX_LAN_ROLE=host JINX_LAN_SYNC="$ROOT/sync" XDG_DATA_HOME="$ROOT/host" XDG_CACHE_HOME="$ROOT/host" timeout 360 "$GODOT" --headless --path . --script "$QA" >"$ROOT/host.log" 2>&1 &
host=$!
JINX_LAN_ROLE=guest JINX_LAN_SYNC="$ROOT/sync" XDG_DATA_HOME="$ROOT/guest" XDG_CACHE_HOME="$ROOT/guest" timeout 360 "$GODOT" --headless --path . --script "$QA" >"$ROOT/guest.log" 2>&1 &
guest=$!
a=0; b=0
wait "$host" || a=$?; host=
wait "$guest" || b=$?; guest=
cat "$ROOT/host.log" "$ROOT/guest.log"
printf 'JINX native logs: %s\n' "$ROOT"
[ "$a" -eq 0 ] && [ "$b" -eq 0 ]
