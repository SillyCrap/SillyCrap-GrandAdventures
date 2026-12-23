#!/usr/bin/env python3
"""Install the actual fieldbook animation and native test in an existing UI scope.

Usage:
 python3 tools/qa/make_fieldbook_life_scope.py SOURCE_ROOT SCOPE_ROOT
 godot --headless --editor --path SCOPE_ROOT --import --quit
 godot --headless --path SCOPE_ROOT --fixed-fps 60 --script test_fieldbook_life.gd

SOURCE_ROOT is the game checkout. SCOPE_ROOT is the already-created small
native graphics/card-turn UI fixture, not the campaign world; preserve an
unmodified scope copy before running. The native test checks the real
Fieldbook/Shader/FrameLife resources and extracted pause functions, not a
whole-world or physical hardware performance claim.
"""
from pathlib import Path
import shutil
import sys

if len(sys.argv) != 3:
    raise SystemExit("usage: make_fieldbook_life_scope.py SOURCE_ROOT SCOPE_ROOT")
source, scope = (Path(arg).resolve() for arg in sys.argv[1:])
if source == scope:
    raise SystemExit("Scope must be separate from the actual game checkout")
pause = scope / "scripts/pause_scope.gd"
s = pause.read_text()
for node in ("shell", "carved"):
    registration = f"\tfieldbook_shells.append({node})"
    call = f"\tFIELD_BOOK.decorate({node},func():return remembered_focus)"
    if registration in s and call not in s:
        s = s.replace(registration, registration + "\n" + call, 1)
if "FIELD_BOOK.decorate(shell," not in s:
    raise SystemExit("The scoped _panel does not register its actual framed shell")
pause.write_text(s)
for path in ("scripts/pause_fieldbook.gd", "shaders/pause_fieldbook.gdshader"):
    shutil.copyfile(source / path, scope / path)
shutil.copyfile(source / "tools/qa/fixtures/fieldbook_life_scope_qa.gd.txt",
                scope / "test_fieldbook_life.gd")
print("Native animation fixture ready.")
