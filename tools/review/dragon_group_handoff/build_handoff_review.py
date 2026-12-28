"""Exact isolated actual Dragon grouped character handoff test.
Run from checkout:
 python tools/review/dragon_group_handoff/build_handoff_review.py NEW_EXTERNAL_PATH
 godot --headless --editor --import --path NEW_EXTERNAL_PATH
 godot --headless --fixed-fps 60 --path NEW_EXTERNAL_PATH res://tests/dragon_shared_handoff_qa.tscn
No campaign Main/catalog or save changes.
"""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys
here=Path(__file__).resolve().parent;repo=here.parents[2];out=Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out!=repo
deps=json.loads((here/"dependency_manifest.json").read_text())
for rel,sha in deps.items():
 p=repo/rel
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Exact source required: {rel}"
subprocess.run([sys.executable,str(repo/"tools/review/dragon_shared_group/build_shared_review.py"),str(out)],check=True)
for template,dest in [
 ("handoff_main.gd.review","review/handoff_main.gd"),
 ("handoff_main.tscn.review","review/handoff_main.tscn"),
 ("handoff_net_bridge.gd.review","review/handoff_net_bridge.gd"),
 ("dragon_shared_handoff_qa.gd.review","tests/dragon_shared_handoff_qa.gd"),
 ("dragon_shared_handoff_qa.tscn.review","tests/dragon_shared_handoff_qa.tscn"),
]:
 shutil.copyfile(here/template,out/dest)
print("Scoped Dragon grouped handoff source ready.")
