#!/usr/bin/env bash
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT_BIN:-godot}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work"/{local,host,guest,sync}
run() { AUDIT_FIXED=1 ROPE_LAN_ROLE="$1" ROPE_LAN_SYNC="$work/sync" XDG_DATA_HOME="$work/$1" "$godot" --headless --path "$project" --script res://tests/quest_local_later_jobs_qa.gd; }
run local
run host >"$work/host.log" 2>&1 & h=$!
run guest >"$work/guest.log" 2>&1 & g=$!
set +e
wait "$h"; hs=$?; wait "$g"; gs=$?
set -e
cat "$work/host.log" "$work/guest.log"
(( hs == 0 && gs == 0 ))
