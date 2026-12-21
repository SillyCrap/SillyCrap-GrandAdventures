#!/bin/sh
# Two real game instances with isolated user data, on the loopback interface.
set -eu
GODOT=${1:-godot}
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
mkdir -p "$TMP/host" "$TMP/guest"
HOST=
GUEST=
trap 'if [ -n "$HOST" ]; then kill "$HOST" 2>/dev/null || true; fi; if [ -n "$GUEST" ]; then kill "$GUEST" 2>/dev/null || true; fi; rm -rf "$TMP"' EXIT INT TERM
COOP_TEST_SYNC="$TMP" COOP_TEST_ROLE=host XDG_DATA_HOME="$TMP/host" LP_NUM_THREADS=1 \
	timeout 160 "$GODOT" --headless --max-fps 40 --script res://tests/title_online_coop_qa.gd > "$TMP/host.log" 2>&1 &
HOST=$!
# Don't build several complete maps concurrently while the host reloads.
i=0
while [ ! -e "$TMP/host-ready" ]; do
	if ! kill -0 "$HOST" 2>/dev/null || [ "$i" -ge 110 ]; then cat "$TMP/host.log"; exit 1; fi
	i=$((i+1)); sleep 1
done
COOP_TEST_SYNC="$TMP" COOP_TEST_ROLE=guest XDG_DATA_HOME="$TMP/guest" LP_NUM_THREADS=1 \
	timeout 105 "$GODOT" --headless --max-fps 40 --script res://tests/title_online_coop_qa.gd > "$TMP/guest.log" 2>&1 &
GUEST=$!
rc=0
wait "$GUEST" || rc=1
wait "$HOST" || rc=1
cat "$TMP/host.log" "$TMP/guest.log"
[ "$rc" -eq 0 ]
grep -q 'TITLE ONLINE HOST PASS' "$TMP/host.log"
grep -q 'TITLE ONLINE GUEST PASS' "$TMP/guest.log"
