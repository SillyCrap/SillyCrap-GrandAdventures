"""Build exact isolated native Mountain shared group review. No campaign changes."""
from pathlib import Path
import hashlib,json,shutil,sys
here=Path(__file__).resolve().parent
repo=here.parents[2] if len(sys.argv)<3 else Path(sys.argv[2]).resolve()
out=Path(sys.argv[1]).resolve()
assert not out.exists() and out!=repo and repo not in out.parents
deps=json.loads((here/"dependency_manifest.json").read_text())
for name,sha in deps.items():
 p=repo/name
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha, name
out.mkdir(parents=True)
for name in deps:
 dst=out/name;dst.parent.mkdir(parents=True,exist_ok=True)
 shutil.copyfile(here/"dungeon_catalog.scoped.gd.review" if name=="scripts/dungeons/dungeon_catalog.gd" else repo/name,dst)
for name in ["shared_main.gd","shared_main.tscn","shared_net_bridge.gd","framed_gateway_review.gd"]:
 dst=out/"review"/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+".review"),dst)
for name in ["knives_shared_group_qa.gd","knives_shared_group_qa.tscn","knives_group_handoff_injury_qa.gd","knives_group_handoff_injury_qa.tscn"]:
 dst=out/"tests"/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+".review"),dst)
for name in ["anime.gd","jui_grove.gd","power_up.gd","powers.gd","sfx.gd"]:
 dst=out/"fixture_only"/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+".fixture.review"),dst)
shutil.copyfile(here/"project.godot.review",out/"project.godot")
print("Native Mountain review built with exact",len(deps),"source inputs; no campaign edits.")
