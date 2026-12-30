#!/bin/bash
# The high mountain again, from what's written in scripts/high_mountain.gd and what's built on it: surveys it, sculpts the rock between the
# places, bakes assets/land/high_mountain.res, and opens it where a rebuilt piece lies in it (Two Falls Camp). About two minutes. Needs python3 with numpy, scipy and numba, and godot 4.8.
#   tools/land/mountain.sh [godot] [work folder]
set -e
cd "$(dirname "$0")/../.."
GODOT=${1:-godot}; WORK=${2:-$(mktemp -d)}; mkdir -p "$WORK"
echo "1/4 surveying"; OUT=$WORK XDG_DATA_HOME=$WORK/data "$GODOT" --headless --path . --script res://tools/land/survey_mountain.gd | grep SURV
echo "2/4 sculpting"; python3 tools/land/sculpt_mountain.py "$WORK" "$WORK/mountain.npz" "$WORK/mountain.png"
echo "3/4 baking"; "$GODOT" --headless --path . --script res://tools/land/bake_mountain.gd -- "$WORK/mountain.bin" "$WORK" | grep BAKE
echo "4/4 opening"; "$GODOT" --headless --path . --script res://tools/land/open_mountain.gd | grep OPEN
echo "A map of it: $WORK/mountain.png. Now run tests/mountain_rock_qa.gd and look at it in the game."
