#!/usr/bin/env python3
"""Install slight background swirl and its native GL probe in an existing UI scope.

Usage:
  python3 tools/qa/make_fieldbook_swirl_scope.py SOURCE_ROOT SCOPE_ROOT
  godot --path SCOPE_ROOT --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script test_swirl.gd

SCOPE_ROOT is a separate working native fieldbook graphics/Extras scope
with host_scope.gd, pause_scope.gd, current assets and FrameLife. Actual GL
is required: paired off/on transparent viewports are sampled in the same
frame, then again after movement. A native 36-frame menu capture is also
written, at 12 sampled frames/sec. This isn't full-world or physical GPU QA.
"""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 3:
    raise SystemExit("usage: make_fieldbook_swirl_scope.py SOURCE_ROOT SCOPE_ROOT")
source, scope = (Path(arg).resolve() for arg in sys.argv[1:])
if source == scope:
    raise SystemExit("scope must be separate from the game's actual checkout")
for required in ("scripts/host_scope.gd","scripts/pause_scope.gd","scripts/pause_fieldbook.gd"):
    if not (scope / required).is_file():
        raise SystemExit("Missing prior native UI scope dependency: " + required)
shutil.copyfile(source / "shaders/pause_fieldbook.gdshader",
                scope / "shaders/pause_fieldbook.gdshader")
shutil.copyfile(source / "tools/qa/fixtures/fieldbook_swirl_scope_qa.gd.txt",
                scope / "test_swirl.gd")
(scope / "swirl-shots").mkdir(exist_ok=True)
print("Native swirl probe ready. Run it with graphical Compatibility, not headless.")
