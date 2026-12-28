"""Focused exact native Hall Astra phase compatibility test.
Build only an isolated directory outside the repository. All original
canonical input files (except proposed codecs) and review templates pinned.
"""
from pathlib import Path
import hashlib,json,shutil,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
assert not out.exists() and out!=repo and repo not in out.parents
inputs=json.loads((here/'review_input_manifest.json').read_text())
templates=json.loads((here/'template_manifest.json').read_text())
for rel,sha in inputs.items():
 p=repo/rel
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Exact input required: {rel}"
def copy(src,rel):
 dst=out/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
out.mkdir(parents=True)
for rel in inputs:
 copy(here/templates[rel] if rel in templates else repo/rel,rel)
for rel,name in templates.items():
 if rel not in inputs:copy(here/name,rel)
print("Exact scoped updated Hall compatibility fixture built:",out)
