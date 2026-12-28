"""Verified detached Dragon native ENet scoped test, no campaign edits."""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out!=repo
for rel,digest in json.loads((here/"dependency_manifest.json").read_text()).items():
    src=repo/rel
    assert src.is_file() and hashlib.sha256(src.read_bytes()).hexdigest()==digest, f"Exact input required: {rel}"
subprocess.run([sys.executable,str(repo/"tools/review/dragon_group_handoff/build_handoff_review.py"),str(out)],check=True)
shutil.copy2(repo/"scripts/dungeons/dragon_replication.gd",out/"scripts/dungeons/dragon_replication.gd")
for template,dest in [
    ("dragon_replication_net_bridge.gd.review","review/dragon_replication_net_bridge.gd"),
    ("dragon_replication_qa.gd.review","tests/dragon_replication_qa.gd"),
    ("dragon_replication_qa.tscn.review","tests/dragon_replication_qa.tscn"),
]:
    shutil.copy2(here/template,out/dest)
print("Exact Dragon native presentation-only replication review ready")
