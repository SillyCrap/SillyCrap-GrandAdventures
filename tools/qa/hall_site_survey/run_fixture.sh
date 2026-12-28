#!/bin/sh
set -eu
ROOT=$1
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
python "$HERE/prepare.py" "$2" "$ROOT" "$3"
mkdir -p "$ROOT/profile/data" "$ROOT/profile/config" "$ROOT/profile/cache"
export XDG_DATA_HOME="$ROOT/profile/data" XDG_CONFIG_HOME="$ROOT/profile/config" XDG_CACHE_HOME="$ROOT/profile/cache"
godot --headless --path "$ROOT/project" -s scatter_short.gd > "$ROOT/scatter.log" 2>&1
python - "$ROOT" <<'PY'
from pathlib import Path
import sys,json
r=Path(sys.argv[1]); actual=json.loads((r/'project/scatter_short_pad.json').read_text())
expected=json.loads((r/'expected-pad.json').read_text())[0]
matches=[a for a in actual if a[0]==0 and a[1][3]==expected[1][3] and a[1][5]==expected[1][5] and a[1][7]==expected[1][7] and a[1][8]==expected[1][8]]
assert len(matches)==1 and matches[0][2]==[]
(r/'project/scatter_final_pad.json').write_text(json.dumps(matches))
PY
godot --headless --path "$ROOT/project" --fixed-fps 60 -s route_final.gd > "$ROOT/route.log" 2>&1
python - "$ROOT" <<'PY'
from pathlib import Path
import sys
r=Path(sys.argv[1]);s=(r/'route.log').read_text()
assert 'SCRIPT ERROR' not in s and 'GATE_STEP_BLOCKED' not in s
assert 'support_samples": 9' in s
assert 'Actual source face return clearance true' in s
assert 'GATE_TRAVERSE stiffles true source policy in_front true' in s and 'GATE_TRAVERSE larry true source policy in_front true' in s
assert 'NATIVE_BODY_PASS stiffles' in s and 'NATIVE_BODY_PASS larry' in s and s.count('off-floor frames 0')==2
assert 'SCOPED_GATE_RESULT' in s
print('Native terrain/stepping survey passed; not a campaign portal approval.')
PY
python "$ROOT/render_middle_map.py"
