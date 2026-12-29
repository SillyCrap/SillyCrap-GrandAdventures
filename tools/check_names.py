#!/usr/bin/env python3
"""Looks for names nobody should be using any more (docs/NAMES.md, last column) in the words of the game and in the main notes.
Run from the project's folder: python3 tools/check_names.py        (says "NAMES OK", or where they are, and ends with 1)"""
import pathlib, re, sys

NOTES = ["AGENTS.md", "docs/DESIGN_BIBLE.md", "docs/CHARACTER_BIBLE.md", "docs/WORLD_ROUTE.md", "docs/ASTRA_CHARACTER_HANDOFF.md", "docs/ASTRA_STORYBOARD_HANDOFF.md"]
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')
SAFE = re.compile(r"[/_]|^[a-z0-9]+$|^[A-Z][A-Za-z0-9]*$|^[A-Z]+$")          # paths, ids, node names and cheat codes aren't names anybody reads


def never():
    for line in pathlib.Path("docs/NAMES.md").read_text(encoding="utf-8").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if line.startswith("|") and len(cells) == 3 and cells[2] and cells[0] not in ("Name", "---"):
            for wrong in cells[2].split(","):
                yield wrong.strip(), cells[0]


def main():
    rules = [(re.compile(r"(?<![\w-])" + re.escape(w) + r"(?![\w-])", re.I if " " in w or "-" in w else 0), w, right) for w, right in never() if w != "---"]
    found = 0
    for path in sorted(pathlib.Path("scripts").rglob("*.gd")):
        for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            for text in STRING.findall(line.split("\t#")[0]):
                if SAFE.search(text) and " " not in text:
                    continue
                for rule, wrong, right in rules:
                    if rule.search(text):
                        print(f"{path}:{n}: \"{wrong}\" should be \"{right}\": {text[:90]}"); found += 1
    for note in NOTES:
        for n, line in enumerate(pathlib.Path(note).read_text(encoding="utf-8").splitlines(), 1):
            for rule, wrong, right in rules:
                if rule.search(line) and "stand-in" not in line:
                    print(f"{note}:{n}: \"{wrong}\" should be \"{right}\""); found += 1
    print("NAMES OK" if not found else f"NAMES: {found} to put right (docs/NAMES.md)")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
