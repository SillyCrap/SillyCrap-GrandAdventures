"""Build only native empty-catalog and stream-interest source checks.
No campaign site, full Main, guest scene or ordinary save is mounted.
Run on exact verified base:
 python tools/dungeon_campaign_integration/build_isolated_checks.py /path/to/base /tmp/new-review
 godot --headless --path /tmp/new-review --script res://tests/empty_catalog_qa.gd
 godot --headless --path /tmp/new-review --script res://tests/stream_interest_qa.gd
"""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys,tempfile
here=Path(__file__).resolve().parent
base=Path(sys.argv[1]).resolve();out=Path(sys.argv[2]).resolve()
assert not out.exists() and base not in out.parents and out!=base
manifest=json.loads((here/"source_manifest.json").read_text())
def blob(p):
 b=p.read_bytes();return hashlib.sha1(b"blob "+str(len(b)).encode()+b"\0"+b).hexdigest()
with tempfile.TemporaryDirectory(prefix="isolated-dungeon-patch-") as d:
 work=Path(d)
 for rel,sha in manifest["base_git_blobs"].items():
  src=base/rel;assert src.is_file() and blob(src)==sha,rel
  dst=work/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
 assert not (base/manifest["new_file"]).exists()
 subprocess.run(["git","apply",str(here/"production_candidate.patch")],cwd=work,check=True)
 for rel,sha in manifest["candidate_git_blobs"].items():assert blob(work/rel)==sha,rel
 assert blob(here/"dungeon_campaign_runtime.gd.review")==manifest["candidate_git_blobs"][manifest["new_file"]]
 assert not (here.parent.parent/"scripts").exists() and not list(here.rglob("*.gd")) and not list(here.rglob("project.godot"))
 for rel in ["scripts/dungeons/dungeon_campaign_runtime.gd","scripts/dungeons/dungeon_catalog.gd","scripts/dungeons/dungeon_entry_policy.gd","scripts/world/lan_stream_seats.gd"]:
  dst=out/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(work/rel,dst)
for name in ["empty_catalog_qa.gd","stream_interest_qa.gd"]:
 dst=out/"tests"/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+".review"),dst)
shutil.copyfile(here/"project.godot.review",out/"project.godot")
print("Built isolated real-source checks; no campaign activation.")
