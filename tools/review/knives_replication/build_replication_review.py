"""Exact detached Mountain of Knives visual replication fixture.
Run from repository root; no Main, NetCoop or campaign mount changes.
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
subprocess.run([sys.executable,str(repo/'tools/review/knives_group_handoff/build_shared_review.py'),str(out)],check=True)
p='scripts/dungeons/knives_dungeon_replication.gd'
shutil.copyfile(repo/p,out/p)
for name,prefix in [('knives_replication_net_bridge.gd','review'),('knives_replication_qa.gd','tests'),('knives_replication_qa.tscn','tests')]:
 shutil.copyfile(here/(name+'.review'),out/prefix/name)
print("Exact Mountain visual replication source built:",out)
