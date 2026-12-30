"""Offline isolated Wardrobe + ShopStock native regression fixture.

Run: python tools/review/retail_quality_wave23/rebuild_scope.py /repo /tmp/review
Then cd /tmp/review, set writable XDG dirs, import and launch native Godot.
Two new items and nine prior independently equipped art files are copied; this fixture never loads Main/world.
"""
import shutil,sys,re
from pathlib import Path
repo, dst=map(lambda x:Path(x).resolve(),sys.argv[1:3])
review=Path(__file__).parent/'review'
for sub in ('scripts','review','assets/models/cosmetics','xdg/data','xdg/config','xdg/cache'):
    (dst/sub).mkdir(parents=True,exist_ok=True)
for name in ('cosmetic_wardrobe','shop_stock','shop_site_registry','bog_retail_sites','high_lake_market_plan'):
    shutil.copy2(repo/'scripts'/f'{name}.gd',dst/'scripts'/f'{name}.gd')
yard=(repo/'scripts/world/lantern_yard.gd').read_text()
folk=(repo/'scripts/folk.gd').read_text()
assert '"noodles": ["noodles", Vector2(10.4, -5.5), 306.0, "NOODLES"]' in yard
assert 'LANTERN_YARD.seller("noodles")' in folk and '"name": "Noodles"' in folk
assert 'seller(which: String)' in yard and 't[1] - Vector2(sin(turn), cos(turn)) * 0.95' in yard
ids=['jade_slug_victory_sweatband','lantern_chef_emergency_takeout_pack']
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
for filename in ('slug_jade_victory_sweatband.glb','chef_lantern_emergency_takeout_pack.glb','chef_bog_soup_crock.glb','slug_cloud_dock_flight_anklet_left.glb','slug_cloud_dock_flight_anklet_right.glb','chef_jade_kitchen_clog_left.glb','chef_jade_kitchen_clog_right.glb','slug_cloud_dock_emergency_milk_flask.glb','slug_wind_bell_try_medal.glb','chef_lantern_pass_spice_rack.glb','chef_lantern_dinner_bell.glb'):
    shutil.copy2(repo/'assets/models/cosmetics'/filename,dst/'assets/models/cosmetics'/filename)
shutil.copy2(review/'wardrobe_scope.gd.review',dst/'review/wardrobe_scope.gd')
(dst/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Exact wave23 wardrobe scope"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
