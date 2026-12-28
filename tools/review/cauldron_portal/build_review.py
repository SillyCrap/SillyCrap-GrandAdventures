"""Build isolated native Cauldron of Reincarnation active review using exact verified
repository input files. Never alters campaign catalog, Main, scenes or saves.
Run from repo root: python tools/review/cauldron_portal/build_review.py <new-dir>
Use a new directory OUTSIDE the source repository. Fails on changed exact
inputs; inspect and revalidate rather than silently substituting assets.
"""
import json,pathlib,sys,hashlib,shutil
here=pathlib.Path(__file__).resolve().parent
repo=here.parents[2] if len(sys.argv)<3 else pathlib.Path(sys.argv[2]).resolve()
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
 target=out/name;target.parent.mkdir(parents=True,exist_ok=True)
 if name=='scripts/dungeons/dungeon_catalog.gd':
  # Exact, scoped authoring override only. Production catalog remains untouched.
  shutil.copyfile(here/'dungeon_catalog.scoped.gd.review',target)
 else:shutil.copyfile(repo/name,target)
for name in ['review_main.gd','framed_gateway_review.gd','review_net_bridge.gd','cauldron_portal_review.tscn']:
 target=out/'review'/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+'.review'),target)
(out/'tests').mkdir()
shutil.copyfile(here/'cauldron_review_qa.gd.review',out/'tests/cauldron_review_qa.gd')
shutil.copyfile(here/'project.godot.review',out/'project.godot')
(out/'fixture_only').mkdir(exist_ok=True)
for name in ['anime.gd','jui_grove.gd','power_up.gd','powers.gd','sfx.gd']:
 shutil.copyfile(here/(name+'.fixture.review'),out/'fixture_only'/name)
shutil.copyfile(here/'cauldron_combat_reward_qa.tscn.review',out/'tests/cauldron_combat_reward_qa.tscn')
print("Isolated review built. Native import then run standalone. No campaign edits:",out)
