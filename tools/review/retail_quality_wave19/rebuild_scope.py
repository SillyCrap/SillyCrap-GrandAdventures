"""Offline isolated Wardrobe + ShopStock native regression fixture.

Run: python tools/review/retail_quality_wave19/rebuild_scope.py /repo /tmp/review
Then cd /tmp/review, set writable XDG dirs, import and launch native Godot.
The two real new and two prior independently equipped art files are copied; this fixture never loads Main/world.
"""
import shutil,sys,re
from pathlib import Path
repo, dst=map(lambda x:Path(x).resolve(),sys.argv[1:3])
review=Path(__file__).parent/'review'
for sub in ('scripts','review','assets/models/cosmetics','xdg/data','xdg/config','xdg/cache'):
    (dst/sub).mkdir(parents=True,exist_ok=True)
for name in ('cosmetic_wardrobe','shop_stock','shop_site_registry','bog_retail_sites'):
    shutil.copy2(repo/'scripts'/f'{name}.gd',dst/'scripts'/f'{name}.gd')
fort=(repo/'scripts/wind_bell_fortress.gd').read_text()
yard=(repo/'scripts/world/lantern_yard.gd').read_text()
folk=(repo/'scripts/folk.gd').read_text()
assert 'CENTER := Vector3(-72.0, 79.0, -486.0)' in fort
assert '"name":"Copper Nose","job":"ridge trader"' in fort and '[Vector2(34.,1.8),"sell",13.,PI,"market_bells"]' in fort
assert '"noodles": ["noodles", Vector2(10.4, -5.5), 306.0, "NOODLES"]' in yard
assert 'LANTERN_YARD.seller("noodles")' in folk and '"name": "Noodles"' in folk
assert 'seller(which: String)' in yard and 't[1] - Vector2(sin(turn), cos(turn)) * 0.95' in yard
ids=['wind_bell_slug_try_medal','lantern_chef_dinner_bell']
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
for filename in ('slug_wind_bell_try_medal.glb','chef_lantern_dinner_bell.glb','slug_cloud_dock_emergency_milk_flask.glb','chef_lantern_pass_spice_rack.glb'):
    shutil.copy2(repo/'assets/models/cosmetics'/filename,dst/'assets/models/cosmetics'/filename)
shutil.copy2(review/'wardrobe_scope.gd.review',dst/'review/wardrobe_scope.gd')
(dst/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Exact wave19 wardrobe scope"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
