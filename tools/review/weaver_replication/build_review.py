"""Verify exact source assets and build a new isolated physical Weaver group QA.
No campaign save or location edits; fixture-only Sfx and capsule adapters.
Run from repo root: python tools/review/weaver_replication/build_review.py /tmp/new-weaver-shared
"""
from pathlib import Path
import hashlib,json,shutil,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and out!=repo and repo not in out.parents
manifest=json.loads((here/'review_input_manifest.json').read_text())
for key,sha in manifest.items():
 p=repo/key
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha, f"Missing or changed exact input: {key}"
def copy(p,target):
 dst=out/target;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(p,dst)
out.mkdir(parents=True)
for key in manifest:
 copy(here/'dungeon_catalog.scoped.gd.review' if key=='scripts/dungeons/dungeon_catalog.gd' else repo/key,key)
for name in ['handoff_main.gd','handoff_main.tscn','handoff_net_bridge.gd','replication_net_bridge.gd','framed_gateway_review.gd']:
 copy(here/(name+'.review'),'review/'+name)
for name in ['weaver_replication_qa.gd','weaver_replication_qa.tscn','weaver_replication_full_qa.gd','weaver_replication_full_qa.tscn']:
 copy(here/(name+'.review'),'tests/'+name)
for p in here.glob('fixture_*.gd.review'):
 copy(p,'fixture_only/'+p.name.removeprefix('fixture_').removesuffix('.review'))
copy(here/'project.godot.review','project.godot')
print("Exact Weaver group fixture built: ",out)
