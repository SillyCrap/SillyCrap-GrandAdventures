"""Build standalone native Weaver framed portal review with exact canonical inputs.
Run from repo root: python tools/review/weaver_portal/build_review.py <new-dir>
Output must be a NEW directory outside the repository. No campaign files or saves touched.
"""
import json, pathlib, sys, hashlib, shutil
here=pathlib.Path(__file__).resolve().parent
repo=here.parents[2] if len(sys.argv)<3 else pathlib.Path(sys.argv[2]).resolve()
out=pathlib.Path(sys.argv[1]).resolve()
assert not out.exists(),"Choose a NEW standalone project directory"
assert repo not in out.parents and out!=repo,"Output must be outside source repository"
manifest=json.loads((here/'review_input_manifest.json').read_text())
for name,sha in manifest.items():
 p=repo/name
 assert p.is_file(),f"Required repository input missing: {name}"
 assert hashlib.sha256(p.read_bytes()).hexdigest()==sha,f"Changed input requires review: {name}"
out.mkdir(parents=True)
for name in manifest:
 target=out/name;target.parent.mkdir(parents=True,exist_ok=True)
 if name=='scripts/dungeons/dungeon_catalog.gd':
  shutil.copyfile(here/'dungeon_catalog.scoped.gd.review',target)
 else:shutil.copyfile(repo/name,target)
for name in ['review_main.gd','framed_gateway_review.gd','review_net_bridge.gd','weaver_portal_review.tscn']:
 target=out/'review'/name;target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(here/(name+'.review'),target)
(out/'tests').mkdir(exist_ok=True)
shutil.copyfile(here/'weaver_portal_qa.gd.review',out/'tests/weaver_portal_qa.gd')
for name in ['weaver_visual_breath_qa.gd','weaver_cavern_capture.gd']:
 shutil.copyfile(here/(name+'.review'),out/'tests'/name)
shutil.copyfile(here/'project.godot.review',out/'project.godot')
print("Exact isolated review built; native import then play/test. No campaign edits:",out)
