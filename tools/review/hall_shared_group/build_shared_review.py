"""Reproduce isolated actual Hall shared-group combat/movement proof.
No campaign Main edits or activation. Requires exact pinned source.
Run: python tools/review/hall_shared_group/build_shared_review.py NEW_PATH
Then native Godot editor import and:
godot --headless --path NEW_PATH --fixed-fps 60 res://tests/hall_shared_group_qa.tscn
Fixture-only audio/UI/power constants are existing review adapters; actual
SnowEnemy source, owner rig/mesh, controller/scene and Jui state are real.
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
    if rel.startswith("tools/review/"):
        continue
    if rel.startswith("tools/dungeon_reward_guard_review/"):
        dst = out / "fixture_only" / Path(rel).name.removesuffix(".review")
    else:
        dst = out / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(repo / rel, dst)
for template, dest in [
    ("shared_main.gd.review", "review/shared_main.gd"),
    ("shared_main.tscn.review", "review/shared_main.tscn"),
    ("shared_net_bridge.gd.review", "review/shared_net_bridge.gd"),
    ("hall_shared_group_qa.gd.review", "tests/hall_shared_group_qa.gd"),
    ("hall_shared_group_qa.tscn.review", "tests/hall_shared_group_qa.tscn"),
    ("dungeon_catalog.scoped.gd.review", "scripts/dungeons/dungeon_catalog.gd"),
]:
    shutil.copyfile(here / template, out / dest)
with (out / "project.godot").open("a") as f:
    f.write('\n[autoload]\nSfx="*res://fixture_only/sfx.gd"\n')
print("Scoped shared native Hall ready. No campaign catalog/site edits.")
