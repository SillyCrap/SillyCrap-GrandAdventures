"""Build a tiny standalone native fixture from known exact source; never modifies supplied checkout."""
from pathlib import Path
import hashlib,shutil,sys
here=Path(__file__).resolve().parent
source=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
assert not out.exists() and source not in out.parents and source!=out
def blob(p):
    b=p.read_bytes()
    return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\x00'+b).hexdigest()
files={
    'scripts/world_budget.gd':{'162ecfb61fe31c2c45dbb362ae40031b03e5f50b','8ff42e3ec34297f35af6f5690e41ba9ae215a25c'},
    'scripts/startup_profile.gd':{'e0d3ab2b3e20ae7e5f98b425002b04a0afead708'},
    'scripts/visual/how_fine.gd':{'600e743e0b568f0dbeb5466fa2804c49a1a56433'},
    'scripts/land/rocks.gd':{'155c0013c445c20a4ff6c93170eabe664e78b5fc'},
}
for rel,allowed in files.items():
    src=source/rel
    assert src.is_file() and blob(src) in allowed,rel
    dst=out/rel;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,dst)
for name in ['popins_qa.gd','popins_pixel_qa.gd']:
    dst=out/'tests'/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+'.review'),dst)
shutil.copyfile(here/'project.godot.review',out/'project.godot')
print('Built isolated native source review, no campaign assets/placement loaded')
