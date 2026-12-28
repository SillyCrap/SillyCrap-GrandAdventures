"""Exact detached Hall visual replication fixture. No campaign mount or saves.
Run from repository root:
 python tools/review/hall_replication/build_replication_review.py /tmp/new-hall-wire
 godot --headless --editor --import --path /tmp/new-hall-wire
 godot --headless --fixed-fps 60 --path /tmp/new-hall-wire res://tests/hall_replication_qa.tscn -- --qa
"""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and out!=repo and repo not in out.parents
deps=json.loads((here/'dependency_manifest.json').read_text())
for rel,sha in deps.items():
 p=repo/rel
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Exact input required: {rel}"
subprocess.run([sys.executable,str(repo/'tools/review/hall_group_handoff/build_handoff_review.py'),str(out)],check=True)
p='scripts/dungeons/hall_dungeon_replication.gd'
shutil.copyfile(repo/p,out/p)
for name,prefix in [('hall_replication_net_bridge.gd','review'),('hall_replication_qa.gd','tests'),('hall_replication_qa.tscn','tests')]:
 shutil.copyfile(here/(name+'.review'),out/prefix/name)
print("Exact Hall visual replication source built:",out)
