"""Build a fresh isolated Dragon King's Vault project from exact repository inputs.

Run at repository root: python tools/review/dragon_portal/build_review.py OUTSIDE_NEW_PATH
No world placement, campaign catalog edit, save mutation, or existing directory write.
"""
from pathlib import Path
import hashlib
import json
import shutil
import sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
if len(sys.argv)!=2:
    sys.exit("Usage: build_review.py <NEW directory outside source repository>")
out=Path(sys.argv[1]).resolve()
if out.exists() or out==repo or repo in out.parents:
    sys.exit("Review must use a new directory outside the repository")
manifest=json.loads((here/"review_input_manifest.json").read_text())
for name,expected in manifest.items():
    path=repo/name
    if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest()!=expected:
        sys.exit(f"Missing or changed exact repository input; revalidate: {name}")
def copy(source,target):
    target=out/target; target.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(source,target)
out.mkdir(parents=True)
for name in manifest:
    # Only the isolated copy receives the single approved review site row.
    if name=="scripts/dungeons/dungeon_catalog.gd":
        copy(here/"dungeon_catalog.scoped.gd.review",name)
    elif name.startswith("tools/review/hall_portal/"):
        # Reuse the canonical shared framed gate and sender bridge templates.
        copy(repo/name,"review/"+Path(name).name.removesuffix(".review"))
    else:
        copy(repo/name,name)
for name in ["review_main.gd","dragon_portal_review.tscn","dragon_review.gd","dragon_review.tscn",
             "capture_native.sh","capture_xorg.sh","dummy_xorg.conf"]:
    copy(here/(name+".review"),"review/"+name)
copy(here/"dragon_portal_qa.gd.review","tests/dragon_portal_qa.gd")
copy(here/"project.godot.review","project.godot")
print("Isolated review built, exact source hashes verified. Import the new project before using:",out)
