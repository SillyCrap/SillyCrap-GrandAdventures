#!/bin/sh
# Network co-op end to end: a host game and a guest game, two processes, over localhost.
# usage: tests/net_test.sh /path/to/godot
G=${1:-godot}
cd "$(dirname "$0")/.."
$G --headless --path . --fixed-fps 60 --script tools/net_host.gd > /tmp/net_host.log 2>&1 &
HOST=$!
sleep 6
$G --headless --path . --fixed-fps 60 --script tools/net_guest.gd 2>&1 | grep -E "^GUEST|^NET TEST" | tee /tmp/net_guest.log
wait $HOST
grep -E "^HOST" /tmp/net_host.log
grep -q "NET TEST PASS" /tmp/net_guest.log
