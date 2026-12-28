"""Build isolated native Mountain of Knives active review using exact verified
repository input files. Never alters campaign catalog, Main, scenes or saves.
Run from repo root: python tools/review/knives_portal_original_packs/build_review.py <new-dir>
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
 # This standalone art review verifies real source encounter provenance,
 # but intentionally does not substitute or fake a compiled combat/wallet
 # package. The mounted room must fail closed with absent/unbound guardian.
 if name=='scripts/dungeons/dungeon_enemy_encounter.gd':continue
 target=out/name;target.parent.mkdir(parents=True,exist_ok=True)
 if name=='scripts/dungeons/dungeon_catalog.gd':
  # Exact, scoped authoring override only. Production catalog remains untouched.
  shutil.copyfile(here/'dungeon_catalog.scoped.gd.review',target)
 else:shutil.copyfile(repo/name,target)
for name in ['review_main.gd','framed_gateway_review.gd','review_net_bridge.gd','hall_portal_review.tscn']:
 target=out/'review'/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+'.review'),target)
(out/'tests').mkdir()
shutil.copyfile(here/'knives_review_qa.gd.review',out/'tests/knives_review_qa.gd')
shutil.copyfile(here/'capture_knives_native.gd.review',out/'tests/capture_knives_native.gd')
for name in ['capture_environment_native.gd','knives_environment_geometry_qa.gd','knives_original_pack_qa.gd','knives_original_pack_edge_qa.gd','knives_mesh_census.gd','knives_guardian_site_qa.gd','mountain_shared_scene_qa.gd','mountain_of_knives_native_qa.gd']:
 shutil.copyfile(here/(name+'.review'),out/'tests'/name)
shutil.copyfile(here/'project.godot.review',out/'project.godot')
print("Isolated review built. Native import then run standalone. No campaign edits:",out)
