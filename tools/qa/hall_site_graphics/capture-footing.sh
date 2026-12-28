#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
mkdir -p shots xdg/{data,cache,config}
P=39174
AUTH="$(mktemp)"
xauth -f "$AUTH" add "127.0.0.1:$P" MIT-MAGIC-COOKIE-1 "$(mcookie)"
Xorg ":$P" -config "$PWD/dummy.conf" -auth "$AUTH" -noreset -listen tcp -nolisten unix -logfile "$PWD/xorg.log" >xorg-stdout.log 2>&1 &
XP=$!; trap 'kill "$XP" 2>/dev/null||true; rm -f "$AUTH"' EXIT
sleep 2
LP_NUM_THREADS=8 DISPLAY="127.0.0.1:$P.0" XAUTHORITY="$AUTH" XDG_CONFIG_HOME="$PWD/xdg/config" XDG_DATA_HOME="$PWD/xdg/data" XDG_CACHE_HOME="$PWD/xdg/cache" timeout 240 godot --disable-vsync --audio-driver Dummy --rendering-method gl_compatibility --path "$PWD/project" res://review/footing_review.tscn -- "$PWD/shots" >render-footing.log 2>&1
