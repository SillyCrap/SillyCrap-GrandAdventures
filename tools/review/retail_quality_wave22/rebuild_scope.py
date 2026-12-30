"""Offline isolated Wardrobe + ShopStock native regression fixture.

Run: python tools/review/retail_quality_wave22/rebuild_scope.py /repo /tmp/review
Then cd /tmp/review, set writable XDG dirs, import and launch native Godot.
Two new and five prior independently equipped art files are copied; this fixture never loads Main/world.
"""
import shutil,sys,re
from pathlib import Path
repo, dst=map(lambda x:Path(x).resolve(),sys.argv[1:3])
review=Path(__file__).parent/'review'
for sub in ('scripts','review','assets/models/cosmetics','xdg/data','xdg/config','xdg/cache'):
    (dst/sub).mkdir(parents=True,exist_ok=True)
for name in ('cosmetic_wardrobe','shop_stock','shop_site_registry','bog_retail_sites','high_lake_market_plan'):
    shutil.copy2(repo/'scripts'/f'{name}.gd',dst/'scripts'/f'{name}.gd')
ids=['spires_alf_peace_pick_wrap','spires_gomez_evidence_notebook']
# Reconstruct the prior exact wardrobe catalog from the two additive edits.
s=(dst/'scripts/cosmetic_wardrobe.gd').read_text()
for id in ids:
    s=s.replace(',"'+id+'"','',1)
    s=re.sub(r'^ "'+id+r'":.*\n','',s,flags=re.M)
s=s.replace(',\n}\nstatic func display_vendor','\n}\nstatic func display_vendor',1)
(dst/'scripts/old_cosmetic_wardrobe.gd').write_text(s)
s=(repo/'scripts/folk.gd').read_text()
method=s[s.index('func restore_shop_stock('):s.index('\n\nfunc setup(',s.index('func restore_shop_stock('))]
adapter='extends Node\nconst SHOP_STOCK:=preload("res://scripts/shop_stock.gd")\nconst WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")\nvar shop_stock=SHOP_STOCK.new()\nvar by_name:Dictionary={}\nvar rows:Dictionary={}\nvar fallback_calls:=0\nfunc _configure_shop_stock():\n\tfallback_calls+=1\n\tshop_stock.configure(rows,1,0)\n\n'
(dst/'review/folk_ledger_adapter.gd').write_text(adapter+method+'\n')
for filename in ('alf_spires_peace_pick_wrap.glb','gomez_spires_evidence_notebook.glb','alf_bog_festival_anklet_left.glb','alf_bog_festival_anklet_right.glb','alf_spires_pick_case.glb','gomez_bog_detective_magnifier.glb','gomez_bog_tackle_pouch.glb'):
    shutil.copy2(repo/'assets/models/cosmetics'/filename,dst/'assets/models/cosmetics'/filename)
shutil.copy2(review/'wardrobe_scope.gd.review',dst/'review/wardrobe_scope.gd')
(dst/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Exact wave22 wardrobe scope"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
