"""Exact scoped native Cauldron replication review; no campaign changes."""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and repo not in out.parents and out!=repo
for rel,digest in json.loads((here/"dependency_manifest.json").read_text()).items():
    source=repo/rel
    assert source.is_file() and hashlib.sha256(source.read_bytes()).hexdigest()==digest, f"Exact input required: {rel}"
subprocess.run([sys.executable,str(repo/"tools/review/cauldron_group_handoff/build_shared_review.py"),str(out)],check=True)
shutil.copy2(repo/"scripts/dungeons/cauldron_replication.gd",out/"scripts/dungeons/cauldron_replication.gd")
for template,dest in [
    ("cauldron_replication_net_bridge.gd.review","review/cauldron_replication_net_bridge.gd"),
    ("cauldron_replication_qa.gd.review","tests/cauldron_replication_qa.gd"),
    ("cauldron_replication_qa.tscn.review","tests/cauldron_replication_qa.tscn"),
]:
    shutil.copy2(here/template,out/dest)
print("Exact Cauldron native presentation-only replication review ready")
