"""Build scoped native shared Cauldron review after exact input verification.
No campaign Main or site changes. Run from repository root using a new
directory outside the checkout:
 python tools/review/cauldron_group_handoff/build_shared_review.py NEW_PATH
 godot --headless --editor --import --path NEW_PATH
 godot --headless --fixed-fps 60 --path NEW_PATH res://tests/cauldron_shared_group_qa.tscn
"""
from pathlib import Path
import hashlib, json, shutil, subprocess, sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out!=repo
deps=json.loads((here/"dependency_manifest.json").read_text())
for rel,sha in deps.items():
    p=repo/rel
    assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha, f"Exact input required: {rel}"
# Canonical Cauldron review verifies authentic scene, art, SnowEnemy, Jui wallet
# and guard source. Its fixture-only UI/audio/power adapters remain unchanged.
subprocess.run([sys.executable,str(repo/"tools/review/cauldron_portal/build_review.py"),str(out)],check=True)
for rel in deps:
    dst=out/rel
    dst.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(repo/rel,dst)
for template,dest in [
    ("shared_main.gd.review","review/shared_main.gd"),
    ("shared_main.tscn.review","review/shared_main.tscn"),
    ("shared_net_bridge.gd.review","review/shared_net_bridge.gd"),
    ("cauldron_shared_group_qa.gd.review","tests/cauldron_shared_group_qa.gd"),
    ("cauldron_shared_group_qa.tscn.review","tests/cauldron_shared_group_qa.tscn"),
    ("cauldron_shared_baseline_qa.gd.review","tests/cauldron_shared_baseline_qa.gd"),
    ("cauldron_shared_baseline_qa.tscn.review","tests/cauldron_shared_baseline_qa.tscn"),
    ("dungeon_catalog.scoped.gd.review","scripts/dungeons/dungeon_catalog.gd"),
]:
    shutil.copyfile(here/template,out/dest)
print("Scoped native shared Cauldron ready; no campaign edits.")
