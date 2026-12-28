"""Build isolated native Dragon shared-group proof. No campaign edits.
Run python tools/review/dragon_shared_group/build_shared_review.py NEW_PATH
Then Godot native import and:
 godot --headless --fixed-fps 60 --path NEW_PATH res://tests/dragon_shared_group_qa.tscn
"""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys
here=Path(__file__).resolve().parent;repo=here.parents[2];out=Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out!=repo
deps=json.loads((here/"dependency_manifest.json").read_text())
for rel,sha in deps.items():
 p=repo/rel
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Exact input required: {rel}"
subprocess.run([sys.executable,str(repo/"tools/review/dragon_portal/build_review.py"),str(out)],check=True)
for rel in deps:
 if rel.startswith("tools/review/"): continue
 dst=out/rel
 if rel.startswith("tools/dungeon_reward_guard_review/"):
  dst=out/"fixture_only"/Path(rel).name.removesuffix(".review")
 dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(repo/rel,dst)
for template,dest in [("shared_main.gd.review","review/shared_main.gd"),("shared_main.tscn.review","review/shared_main.tscn"),("shared_net_bridge.gd.review","review/shared_net_bridge.gd"),("dragon_shared_group_qa.gd.review","tests/dragon_shared_group_qa.gd"),("dragon_shared_group_qa.tscn.review","tests/dragon_shared_group_qa.tscn"),("dungeon_catalog.scoped.gd.review","scripts/dungeons/dungeon_catalog.gd")]:
 shutil.copyfile(here/template,out/dest)
with (out/"project.godot").open("a") as f:
 f.write('\n[autoload]\nSfx="*res://fixture_only/sfx.gd"\n\n[shader_globals]\nliquid_now={\n"type": "float",\n"value": 0.0\n}\nwindow_dusk={\n"type": "float",\n"value": 0.3\n}\n')
print("Exact isolated Dragon shared group ready. No campaign activation.")
