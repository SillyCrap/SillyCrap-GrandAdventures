"""Exact detached lifecycle Hall native fixture. Registry verifies all five
canonical scene/codec identities without importing all their art.
Run from canonical repository root.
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
for rel,sha in json.loads((here/'registry_git_manifest.json').read_text()).items():
 if rel=='base':continue
 data=(repo/rel).read_bytes()
 assert hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()==sha,f"Exact registry required: {rel}"
subprocess.run([sys.executable,str(repo/'tools/review/hall_group_handoff/build_handoff_review.py'),str(out)],check=True)
for rel in ['scripts/dungeons/hall_dungeon_replication.gd','scripts/dungeons/dungeon_visual_lifecycle.gd']:
 shutil.copyfile(repo/rel,out/rel)
for name,prefix in [('lifecycle_net_bridge.gd','review'),('dungeon_visual_lifecycle_qa.gd','tests'),('dungeon_visual_lifecycle_qa.tscn','tests')]:
 shutil.copyfile(here/(name+'.review'),out/prefix/name)
print("Exact Hall-based generic lifecycle fixture built:",out)
