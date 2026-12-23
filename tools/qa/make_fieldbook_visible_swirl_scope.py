#!/usr/bin/env python3
"""Install the visible flank-swirl comparison in the existing full inventory scope.

Usage:
  git show 77c393b8:shaders/pause_fieldbook.gdshader > /tmp/previous-swirl.gdshader
  python3 tools/qa/make_fieldbook_visible_swirl_scope.py SOURCE_ROOT SCOPE_ROOT /tmp/previous-swirl.gdshader
  godot --path SCOPE_ROOT --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script test_visible_swirl.gd

SCOPE_ROOT must be the separate native integrated Tarot inventory/FrameLife
fixture with host_scope.gd and pause_scope.gd (not the campaign). The test
samples paired transparent shader viewports for all 4 finishes, measures
explicit exposed flank RGB deltas, then renders the actual wide inventory
using the previous slight shader and the updated clearly visible swirl.
It writes 48 native sampled frames at 12fps (4 seconds), not a crossfade.
"""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 4:
    raise SystemExit("usage: make_fieldbook_visible_swirl_scope.py SOURCE_ROOT SCOPE_ROOT PREVIOUS_SHADER")
source, scope, previous = (Path(arg).resolve() for arg in sys.argv[1:])
if source == scope:
    raise SystemExit("scope must be separate from the game checkout")
for required in ("scripts/host_scope.gd","scripts/pause_scope.gd","scripts/pause_fieldbook.gd"):
    if not (scope / required).is_file():
        raise SystemExit("Missing prior native UI scope dependency: " + required)
if "func _inventory_page" not in (scope / "scripts/pause_scope.gd").read_text():
    raise SystemExit("Use the integrated full inventory scope, not the Settings-only fixture")
shutil.copyfile(source / "shaders/pause_fieldbook.gdshader",
                scope / "shaders/pause_fieldbook.gdshader")
shutil.copyfile(previous, scope / "shaders/pause_fieldbook_previous.gdshader")
shutil.copyfile(source / "tools/qa/fixtures/fieldbook_visible_swirl_scope_qa.gd.txt",
                scope / "test_visible_swirl.gd")
(scope / "swirl-shots").mkdir(exist_ok=True)
print("Native visible swirl probe ready. Run it with graphical Compatibility, not headless.")
