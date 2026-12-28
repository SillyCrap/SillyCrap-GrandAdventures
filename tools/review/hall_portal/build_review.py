"""Build isolated native Hall of Mirrors active review using exact verified
repository input files. Never alters campaign catalog, Main, scenes or saves.
Run from repo root: python tools/review/hall_portal/build_review.py <new-dir>
Use a new directory OUTSIDE the source repository. Fails on changed exact
inputs; inspect and revalidate rather than silently substituting assets.
"""
import json,pathlib,sys,hashlib,shutil
here=pathlib.Path(__file__).resolve().parent
repo=here.parents[2]
out=pathlib.Path(sys.argv[1]).resolve()
assert not out.exists(),"Choose a NEW standalone project directory"
assert repo not in out.parents and out!=repo,"Output must be outside source repository"
manifest=json.loads((here/'review_input_manifest.json').read_text())
for name,sha in manifest.items():
 p=repo/name
 assert p.is_file(),f"Required real repository input missing: {name}"
 assert hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Changed input requires review: {name}"
out.mkdir(parents=True)
for name in manifest:
 # Mounted guard now blocks final tool until actual encounter completes.
 # The art-only legacy review verifies the exact real encounter source
 # hash, but deliberately does not compile or substitute the full combat
 # package. Actual strict combat is a separate native fixture; this room
 # must deny the pickup with its missing/unbound actual encounter.
 if name=='scripts/dungeons/dungeon_enemy_encounter.gd':continue
 target=out/name;target.parent.mkdir(parents=True,exist_ok=True)
 if name=='scripts/dungeons/dungeon_catalog.gd':
  # Exact, scoped authoring override only. Production catalog remains untouched.
  shutil.copyfile(here/'dungeon_catalog.scoped.gd.review',target)
 else:shutil.copyfile(repo/name,target)
for name in ['review_main.gd','framed_gateway_review.gd','review_net_bridge.gd','hall_portal_review.tscn']:
 target=out/'review'/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+'.review'),target)
(out/'tests').mkdir()
shutil.copyfile(here/'hall_review_qa.gd.review',out/'tests/hall_review_qa.gd')
shutil.copyfile(here/'project.godot.review',out/'project.godot')
print("Isolated review built. Native import then run standalone. No campaign edits:",out)
