"""Exact scoped enemy footwork fixture; use a NEW destination outside repo.
Full overworld, Pet and General model are not part of this test.
""" 
from pathlib import Path
import hashlib,json,shutil,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
out=Path(sys.argv[1]).resolve()
ordinary='--ordinary' in sys.argv[2:]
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
if ordinary:copy(here/'project.ordinary.godot.review','project.godot')
print("Exact scoped enemy footwork fixture built:",out)
