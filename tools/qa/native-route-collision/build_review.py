"""Build isolated actual baked terrain/bridge/stump native proof from exact sources.
No live game, save, source checkout or project cache changes. The review-only
material/metadata/animation adapters are explicit; the tested collision source is real.
"""
from pathlib import Path
import hashlib,shutil,sys,os,re
here=Path(__file__).resolve().parent
source=Path(sys.argv[1]).resolve();out=Path(sys.argv[2]).resolve()
assert not out.exists() and source not in out.parents and source!=out
def blob(p):
    b=p.read_bytes()
    return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
files={
    "scripts/land/things.gd":{"e8b2e88b9c766727c1882a6be8be5ef78bf324b2","00e248a3c401ffce76783c7ea687dd1d777e171d"},
    "scripts/land/scatter_batch_stream.gd":{"78e25e91eb92b1f959edf13d6b7d3d3f46d295d2","6e20dc5abe7ab0e70d6e6a9cb6710e5ebf217f19"},
    "scripts/land/plants.gd":{"d28e8ac6a6927e93481fbf5d9bb9a26a8e49d842"},
    "scripts/land/collision_faces.gd":{"d990a7f47b5532f32abda8332a2a05d79826c97b"},
    "scripts/land/shed.gd":{"8d383902e2eae003eabbd689b7868823d3604919"},
    "scripts/visual/how_fine.gd":{"600e743e0b568f0dbeb5466fa2804c49a1a56433"},
    "scripts/visual/timber_batch.gd":{"7283795a5d8d7204e6416d10bed0f7330fece16f"},
    "scripts/props/rope_bridge.gd":{"23f0a03f080998c4ea119c4064a0117a07370b8b"},
    "assets/land/high_mountain.res":{"68e6a35a2a8ced6a41df402d49d6c619b933a4f6"},
    "assets/land/lower_slopes.res":{"f901311dcaef3c54cb6d0eb4b2416bce5b4f8143"},
}
baseline=blob(source/"scripts/land/things.gd")=="e8b2e88b9c766727c1882a6be8be5ef78bf324b2"
assert baseline==(blob(source/"scripts/land/scatter_batch_stream.gd")=="78e25e91eb92b1f959edf13d6b7d3d3f46d295d2"),"do not mix baseline/candidate"
# Actual source route constants and original threshold function must match
# exactly, even if unrelated visual changes update their containing script.
high=(source/"scripts/high_mountain.gd").read_text()
route='extends RefCounted\n'+'\n'.join(re.search(r'^const '+n+r' := \[[\s\S]*?\]',high,re.M).group() for n in ("TRAIL","MINE_SPUR"))+'\n'
assert route==(here/"routes.gd.review").read_text(),"route constants differ"
spire=(source/"scripts/visual/spires_gorge.gd").read_text()
threshold=spire[spire.index("static func thresholds("):]
assert ("extends RefCounted\n# Exact thresholds source extracted unchanged for isolated native review.\n"+threshold)==(here/"thresholds.gd.review").read_text(),"threshold source differs"
for rel,allowed in files.items():
    p=source/rel
    assert p.is_file() and blob(p) in allowed,rel
    dst=out/rel;dst.parent.mkdir(parents=True,exist_ok=True)
    if rel.startswith("assets/"):
        try:os.link(p,dst)
        except OSError:shutil.copyfile(p,dst)
    else:shutil.copyfile(p,dst)
for name in ["project.godot","mats_fixture.gd","thresholds.gd","routes.gd","route_scan.gd","seam_scan.gd","bridge_scan.gd","stump_qa.gd","scatter_qa.gd"]:
    shutil.copyfile(here/(name+".review"),out/name)
for name in ["baked_land.gd","life.gd","dress.gd"]:
    shutil.copyfile(here/(name+".review"),out/"scripts/land"/name)
print("Built verified native review; "+("baseline" if baseline else "candidate")+"; no production bootstrap")
