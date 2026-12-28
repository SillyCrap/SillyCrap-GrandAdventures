"""Reproduce the scoped native Hall coordinator proof, outside repo only.
No Main modifications, live campaign site, or production wallet.
Run: python tools/review/dungeon_session/build_session_review.py NEW_PATH
"""
from pathlib import Path
import json, hashlib, subprocess, shutil, sys

here = Path(__file__).resolve().parent
repo = here.parents[2]
out = Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out != repo
deps = json.loads((here / "dependency_manifest.json").read_text())
for rel, sha in deps.items():
    source = repo / rel
    assert source.is_file(), f"Missing exact input: {rel}"
    assert hashlib.sha256(source.read_bytes()).hexdigest() == sha, f"Review input changed: {rel}"
subprocess.run([sys.executable, str(repo / "tools/review/hall_portal/build_review.py"), str(out)], check=True)
for rel in deps:
    if rel.endswith(".json"):
        continue
    dst = out / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(repo / rel, dst)
for template, dest in [
    ("review_main.gd.review", "review/review_main.gd"),
    ("hall_review_qa.gd.review", "tests/hall_review_qa.gd"),
    ("dungeon_catalog.scoped.gd.review", "scripts/dungeons/dungeon_catalog.gd"),
]:
    shutil.copyfile(here / template, out / dest)
print("Scoped source-only fixture ready; native import and run hall_review_qa.gd -- --qa.")
