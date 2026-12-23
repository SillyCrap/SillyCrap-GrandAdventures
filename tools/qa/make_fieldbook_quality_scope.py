#!/usr/bin/env python3
"""Install quality-pass visuals and native 15-check QA in an existing UI scope.

Usage:
  python3 tools/qa/make_fieldbook_quality_scope.py SOURCE_ROOT SCOPE_ROOT
  godot --headless --editor --path SCOPE_ROOT --import --quit
  godot --headless --path SCOPE_ROOT --fixed-fps 60 --script test_fieldbook_quality.gd

SCOPE_ROOT must be a separate UI fixture with the actual inventory Tarot
carousel, prior animated Fieldbook/card-turn methods, host_scope.gd and
pause_scope.gd. This specifically tests native texture/margin contracts,
contrast, independent regional skins and compact five-seat layout; it does
not claim that the entire campaign is loaded or hardware performance tested.
"""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 3:
    raise SystemExit("usage: make_fieldbook_quality_scope.py SOURCE_ROOT SCOPE_ROOT")
source, scope = (Path(arg).resolve() for arg in sys.argv[1:])
if source == scope:
    raise SystemExit("Scope must be separate from the actual game checkout")
pause = scope / "scripts/pause_scope.gd"
s = pause.read_text()
if "func _inventory_page" not in s or "FIELD_BOOK.decorate(shell" not in s:
    raise SystemExit("Use the integrated inventory/carousel + FrameLife scope")
old = "needed.y + 82.0"
new = "needed.y + (96.0 if area.size.x >= 850.0 and area.size.y >= 600.0 else 82.0)"
if old in s:
    s = s.replace(old, new, 1)
elif new not in s:
    raise SystemExit("Expected existing scope fit formula; check the full-size allowance manually")
pause.write_text(s)
for path in ("scripts/pause_fieldbook.gd", "scripts/pause_adventure.gd",
             "shaders/pause_fieldbook.gdshader"):
    shutil.copyfile(source / path, scope / path)
shutil.copyfile(source / "tools/qa/fixtures/fieldbook_quality_scope_qa.gd.txt",
                scope / "test_fieldbook_quality.gd")
(scope / "quality-shots").mkdir(exist_ok=True)
print("Native quality fixture ready.")
