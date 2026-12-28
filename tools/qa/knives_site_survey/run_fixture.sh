#!/bin/sh
set -eu
ROOT=$1
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
python "$HERE/../hall_site_survey/prepare.py" "$2" "$ROOT" "$3"
for f in scatter_wide.gd knives_gate_screen.gd knives_final.gd; do cp "$HERE/$f.review" "$ROOT/project/$f"; done
cp "$HERE/render_knives_map.py" "$ROOT/"
mkdir -p "$ROOT/profile/data" "$ROOT/profile/config" "$ROOT/profile/cache"
export XDG_DATA_HOME="$ROOT/profile/data" XDG_CONFIG_HOME="$ROOT/profile/config" XDG_CACHE_HOME="$ROOT/profile/cache"
godot --headless --path "$ROOT/project" -s scatter_wide.gd > "$ROOT/knives-scatter.log" 2>&1
cp "$ROOT/project/knives_wide_clear.json" "$ROOT/project/knives_wide_full.json"
godot --headless --path "$ROOT/project" --fixed-fps 60 -s knives_gate_screen.gd > "$ROOT/knives-policy.log" 2>&1
python - "$ROOT" <<'PY'
from pathlib import Path
import sys,json
r=Path(sys.argv[1]);p=r/'project'
robust=json.loads((p/'knives_policy_candidates.json').read_text())
assert len(robust)==62
robust.sort(key=lambda a:(a[3],a[4]))
assert robust[0][0][1][3]=='(-100.25, -616.5)' and robust[0][0][1][5]==195
(p/'knives_selected_options.json').write_text(json.dumps([a[0] for a in robust]))
PY
godot --headless --path "$ROOT/project" --fixed-fps 60 -s knives_final.gd > "$ROOT/knives-route.log" 2>&1
python - "$ROOT" <<'PY'
from pathlib import Path
import sys
r=Path(sys.argv[1]);s=(r/'knives-route.log').read_text()
assert 'SCRIPT ERROR' not in s and 'GATE_STEP_BLOCKED' not in s
assert 'Actual source face return clearance true' in s
assert 'GATE_TRAVERSE stiffles true source policy in_front true' in s and 'GATE_TRAVERSE larry true source policy in_front true' in s
assert 'NATIVE_BODY_PASS stiffles' in s and 'NATIVE_BODY_PASS larry' in s and s.count('off-floor frames 0')==2
assert 'SCOPED_GATE_RESULT' in s
print('Native Mountain of Knives terrain/stepping survey passed, no campaign portal approval.')
PY
python "$ROOT/render_knives_map.py"
