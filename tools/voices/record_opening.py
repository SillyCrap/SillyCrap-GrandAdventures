#!/usr/bin/env python3
"""Record the opening's father/daughter lines with Claude's existing Kokoro pipeline.

Uses record.py unmodified, including the same voice cache, pronunciation table,
narrator performer, original deeper/slower processing and loudness/encoding.
The owner approved the existing narrator and Bella daughter voice. Only opening assets are written.
Run `python3 tools/voices/record_opening.py` or `--check`.
"""
import json
import re
import sys
from pathlib import Path
import record

HERE = Path(__file__).resolve().parent
GAME = HERE.parent.parent
SOURCE = GAME / "scripts/story/opening_voice_lines.gd"
OUT = GAME / "assets/voices/opening"
BOOK = OUT / "recorded.json"


def lines():
    table = SOURCE.read_text(encoding="utf-8").split("const LINES := {", 1)[1].split("\n}", 1)[0]
    out = {}
    for row in table.splitlines():
        if not row.strip() or row.lstrip().startswith("#"):
            continue
        m = re.fullmatch(r'\s*"(\w+)":\s*(\[.*\]),?\s*', row)
        if not m:
            raise ValueError(f"Bad dialogue row {row}")
        key = m.group(1)
        role, words = json.loads(m.group(2))
        if key in out or role not in ("narrator", "daughter") or not words:
            raise ValueError(f"Bad or duplicate voice line {key}")
        out[key] = (role, words)
    return out


def main():
    cfg = json.loads((HERE / "voices.json").read_text())
    opening = json.loads((HERE / "opening_voices.json").read_text())
    by_role = {"narrator": cfg, "daughter": {**cfg, "narrator": opening["daughter"]}}
    if opening["narrator"] != cfg["narrator"]:
        raise ValueError("Opening narrator must retain the exact original performer and processing")
    table = lines()
    book = json.loads(BOOK.read_text()) if BOOK.exists() else {}
    todo = {}
    for key, (role, words) in table.items():
        voice = by_role[role]
        if "--all" in sys.argv or book.get(key) != record.mark(words, voice) or not (OUT / f"{key}.ogg").is_file():
            todo.setdefault(role, {})[key] = words
    count = sum(map(len, todo.values()))
    if "--check" in sys.argv:
        print(f"{len(table)} opening lines, {count} to record")
        return 1 if count else 0
    # The original recorder's globals are just redirected for this distinct
    # voice bank; no existing narrator asset or stamp is edited.
    record.OUT, record.BOOK = OUT, BOOK
    for role, batch in todo.items():
        record.record(batch, by_role[role])
    print(f"{len(table)} opening lines, {count} recorded")
    return 0


if __name__ == "__main__":
    sys.exit(main())
