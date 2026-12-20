#!/usr/bin/env bash
# Exercises the real pause UI with an isolated subprocess and inert mock bytes.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export UPDATE_QA_ROOT="$tmp" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
install -m 700 tests/fixtures/update_mock_gh.py "$tmp/fake-gh"
printf missing >"$tmp/mode"
printf old >"$tmp/test-game"
python3 - "$tmp/source-game" <<'PY'
from pathlib import Path
import struct, sys
elf=bytearray(40960)
elf[:6]=b"\x7fELF\x02\x01"
struct.pack_into("<H",elf,18,62)
pck=b"GDPC"+bytes(252)
Path(sys.argv[1]).write_bytes(elf+pck+struct.pack("<Q",len(pck))+b"GDPC")
PY
"${1:-godot}" --headless --rendering-method gl_compatibility --script tests/update_ui_qa.gd
