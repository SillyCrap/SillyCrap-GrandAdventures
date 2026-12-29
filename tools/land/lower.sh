#!/bin/bash
# The lower slopes again (everything round the lower places: scripts/world/lower_slopes.gd), and the ranges on the skyline: surveys what's
# built there, sculpts the rock between, bakes assets/land/lower_slopes.res and far_ranges.res
# (its carved detail is a picture: assets/textures/land/far_ranges.webp), and then the valley city's hill, which meets ours. About four minutes.
# Needs python3 with numpy, scipy, numba and pyfqmr, and godot 4.8. After tools/land/mountain.sh run this too: it starts on that one's edge.
#   tools/land/lower.sh [godot] [work folder]
set -e -o pipefail
cd "$(dirname "$0")/../.."
GODOT=${1:-godot}; WORK=${2:-$(mktemp -d)}; mkdir -p "$WORK"
echo "1/4 surveying"; OUT=$WORK XDG_DATA_HOME=$WORK/data "$GODOT" --headless --path . --script res://tools/land/survey_lower.gd -- --full-world-startup-reference | grep SURV
echo "2/4 sculpting"; python3 tools/land/sculpt_lower.py "$WORK" "$WORK/lower.npz" "$WORK/lower.png"; python3 tools/land/sculpt_far.py "$WORK" "$WORK/far.bin" "$WORK/far.png"
"$GODOT" --headless --path . --import > "$WORK/import.txt" 2>&1 || true
echo "3/4 baking"; "$GODOT" --headless --path . --script res://tools/land/bake_lower.gd -- "$WORK/lower.bin" | grep BAKE; "$GODOT" --headless --path . --script res://tools/land/bake_far.gd -- "$WORK/far.bin" | grep BAKE
echo "4/4 the valley city"; "$GODOT" --headless --path . --script res://tools/land/bake_city.gd | grep "CITY hill\|CITY saved"
echo "Maps of them: $WORK/lower.png, $WORK/far.png. Now run tests/lower_slopes_qa.gd and tests/valley_city_qa.gd, and look at it in the game."
