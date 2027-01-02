#!/usr/bin/env python3
"""Restore an isolated Godot 4.8 material fixture from the current real repo.
No game/source modifications. Reimports original project assets into a fresh disposable fixture."""
from pathlib import Path
import argparse, hashlib, json, shutil
HERE=Path(__file__).resolve().parent
p=argparse.ArgumentParser(description=__doc__)
p.add_argument("--repo",type=Path,required=True)
p.add_argument("--out",type=Path,required=True)
p.add_argument("--fixture",choices=("native","painted"),required=True)
args=p.parse_args()
repo=args.repo.resolve(); out=args.out.resolve()
if not (repo/"project.godot").is_file() or out.exists() or repo==out or repo in out.parents:
    raise SystemExit("Require real project and NEW output outside repository.")
manifest={}
def copy(src):
    src=Path(src)
    origin=repo/src
    if not origin.is_file(): raise SystemExit(f"Missing authored source {src}")
    dest=out/src
    dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(origin,dest)
    manifest[str(src)]=hashlib.sha256(origin.read_bytes()).hexdigest()
def install_code(src,dst):
    dest=out/dst;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,dest)
out.mkdir(parents=True)
for f in HERE.joinpath("helpers").glob("*.gd.txt"):
    install_code(f,Path("scripts/visual")/f.name.removesuffix(".txt"))
for f in HERE.joinpath("fixtures",args.fixture).glob("*.gd.txt"):
    install_code(f,Path("tests")/f.name.removesuffix(".txt"))
if args.fixture=="native":
    for f in ("scripts/land/rocks.gd","scripts/visual/how_fine.gd","shaders/land_rock.gdshader","shaders/climate.gdshaderinc"):
        copy(f)
    for stem in ("ground","ground_n","close","close_n"):
        for suf in (".webp",".webp.import"):copy("assets/textures/land/"+stem+suf)
else:
    mats=repo/"scripts/mats.gd"
    weather=repo/"scripts/visual/weathered_rock.gdshaderinc"
    s=mats.read_text()
    if s.count('const SNOWY := """')!=1:raise SystemExit("Unexpected Mats.SNOWY layout; stop, don't guess.")
    shader=s.split('const SNOWY := """',1)[1].split('"""',1)[0]
    if shader.count("ROCK_WEATHERING_INCLUDE")!=1:raise SystemExit("Unexpected weathered shader include.")
    shader=shader.replace("ROCK_WEATHERING_INCLUDE",weather.read_text())
    dest=out/"scripts/visual/original_rock.gdshader";dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(shader)
    for f in (mats,weather):manifest[str(f.relative_to(repo))]=hashlib.sha256(f.read_bytes()).hexdigest()
    for stem in ("cobbles","planks","rock","snow","tiles","timber"):
        for suf in ("","_h","_n"):
            for ext in (".png",".png.import"):copy("assets/textures/painted/"+stem+suf+ext)
(out/"project.godot").write_text('''config_version=5
[application]
config/name="SPOM research fixture"
[display]
window/size/viewport_width=960
window/size/viewport_height=540
[rendering]
renderer/rendering_method="gl_compatibility"
[shader_globals]
stiffles_spom_quality={
"type": "int",
"value": 0
}
''')
(out/"author_sources.json").write_text(json.dumps({"fixture":args.fixture,"sha256_files":manifest},indent=2,sort_keys=True))
print("Restored fixture only:",out)
