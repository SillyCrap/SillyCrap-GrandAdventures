"""Exact-source isolated non-Bog wardrobe art + transaction QA.
Run from repository: python tools/review/retail_quality_wave14/build_review.py NEW_OUTSIDE_DIR
Copies original verified current hero/asset files; does not alter game or save.
"""
from pathlib import Path
import hashlib,json,shutil,sys
here=Path(__file__).resolve().parent
repo=here.parents[2]
if len(sys.argv)!=2:sys.exit('Usage: build_review.py <new directory outside source repository>')
out=Path(sys.argv[1]).resolve()
if out.exists() or out==repo or repo in out.parents:sys.exit('Review must use a new directory outside the repository')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
inputs=json.loads((here/'review_input_manifest.json').read_text())
templates=json.loads((here/'template_manifest.json').read_text())
for rel,digest in inputs.items():
 p=repo/rel
 if not p.is_file() or sha(p)!=digest:sys.exit('Missing or changed exact input; revalidate: '+rel)
for rel,digest in templates.items():
 p=here/rel
 if not p.is_file() or sha(p)!=digest:sys.exit('Missing or changed review template: '+rel)
net=(repo/'scripts/net_coop.gd').read_text()
a=net.index('func _sync_wardrobe(');b=net.index('\n\n',net.index('p.remove_meta(&"cosmetic_remote_id")',a))
if net[a:b] not in (here/'review/net_wardrobe_scope.gd.review').read_text():sys.exit('NetCoop source-slice mismatch')
a=net.index('func _install_protocol_auth()');b=net.index('\n# ------------------------------------------------------------------ hosting',a)
assert net[a:b].strip('\n') in (here/'review/net_wardrobe_scope.gd.review').read_text(), "Protocol authentication source-slice mismatch"
assert 'const PROTO := 8' in net and 'const PROTO := 8' in (here/'review/net_wardrobe_scope.gd.review').read_text(), "Protocol mismatch"
game=(repo/'scripts/game.gd').read_text()
import re
wallet=(here/'review/game_stub.gd.review').read_text()
for name in ['_wallet_total','gold_for','wallet_owner','add_gold','spend_gold','input_slot']:
    match=re.search(r'^func '+re.escape(name)+r'\([^\n]*\n(?:(?:\t[^\n]*|)[\n])*',game,re.M)
    if not match or match.group(0).strip('\n') not in wallet:sys.exit('Game numbered wallet source-slice mismatch: '+name)
signs=(repo/'scripts/cosmetic_shop_signs.gd').read_text()
a=signs.index('static func stolen_state(');b=signs.index('static func location(',a)
if signs[a:b] not in (here/'review/shop_sign_projection_scope.gd.review').read_text():sys.exit('Shop signs scope mismatch')
folk=(repo/'scripts/folk.gd').read_text()
a=folk.index('func restore_shop_stock(');b=folk.index('\n\nfunc setup',a)
if folk[a:b] not in (here/'review/stock_migration_scope.gd.review').read_text():sys.exit('Folk legacy stock source slice mismatch')
out.mkdir(parents=True)
def cp(src,dst):
 target=out/dst;target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,target)
for rel in inputs:
 if rel not in ['scripts/net_coop.gd','scripts/cosmetic_shop_signs.gd','scripts/folk.gd','scripts/game.gd','scripts/pause_menu.gd','scripts/quest_compass.gd','scripts/lan_shop_map.gd','scripts/save_game.gd','scripts/pet.gd']:cp(repo/rel,rel)
for rel in templates:cp(here/rel,rel.removesuffix('.review'))
print('Built exact review fixture. Import it first. Run native local tests and paired ENet tests per docs.')
