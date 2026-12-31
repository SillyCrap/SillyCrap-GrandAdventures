"""Replay the scoped native wardrobe and stock migration checks.
Usage: python rebuild_scope.py /current-repo /tmp/wardrobe25
The physical Main and actual terrain are not loaded; actual GLBs and
catalogue/shop source are loaded, with scoped actor and wallet adapters.
"""
from pathlib import Path
import shutil,sys,re
repo,dst=map(lambda s:Path(s).resolve(),sys.argv[1:3])
review=Path(__file__).parent/'review'
for p in ('scripts','review','assets/models/cosmetics','xdg/data','xdg/config','xdg/cache'):
    (dst/p).mkdir(parents=True,exist_ok=True)
for name in ('cosmetic_wardrobe','shop_stock','shop_site_registry','high_lake_market_plan','bog_retail_sites'):
    shutil.copy2(repo/'scripts'/f'{name}.gd',dst/'scripts'/f'{name}.gd')
w=(dst/'scripts/cosmetic_wardrobe.gd').read_text()
ids=re.search(r'^const IDS:=\[(.*)\]$',w,re.M).group(1).split(',')
assert len(ids)==95
new_ids=[x.strip('"') for x in ids[-2:]]
old=w
for id in new_ids:
    old=old.replace(',"'+id+'"','',1)
    old=re.sub(r'^ "'+id+r'":.*\n','',old,flags=re.M)
old=old.replace(',\n}\nstatic func display_vendor','\n}\nstatic func display_vendor',1)
(dst/'scripts/old_cosmetic_wardrobe.gd').write_text(old)
folk=(repo/'scripts/folk.gd').read_text()
fort=(repo/'scripts/world/wind_bell.gd').read_text()
saddle=(repo/'scripts/world/saddle_folk.gd').read_text()
assert 'Vector3(-93.8,315.0,-529.0)' in fort.replace(' ','') or re.search(r'STAND.*Vector3\(-93\.8,\s*315(?:\.0)?,\s*-529(?:\.0)?\)',fort)
assert 'Copper Nose' in saddle and 'market_bells' in saddle and 'FORT.STAND' in saddle
start=folk.index('func restore_shop_stock(')
end=folk.index('\n\nfunc setup(',start)
adapter='extends Node\nconst SHOP_STOCK:=preload("res://scripts/shop_stock.gd")\nvar shop_stock=SHOP_STOCK.new()\nvar by_name:Dictionary={}\nvar rows:Dictionary={}\nvar fallback_calls:=0\nfunc _configure_shop_stock():\n\tfallback_calls+=1\n\tshop_stock.configure(rows,1,0)\n\n'
(dst/'review/folk_ledger_adapter.gd').write_text(adapter+folk[start:end]+'\n')
# Copy actual released garments for the two characters and all new gear,
# not synthetic blank geometry or the full game's assets.
for line in w.splitlines():
    if '"character":"stiffles"' not in line and '"character":"larry"' not in line:continue
    a=re.search(r'"assets":\[(.*?)\]',line)
    if not a:continue
    for file in re.findall(r'"([^"]+\.glb)"',a.group(1)):
        shutil.copy2(repo/'assets/models/cosmetics'/file,dst/'assets/models/cosmetics'/file)
shutil.copy2(review/'wardrobe_scope.gd.review',dst/'review/wardrobe_scope.gd')
(dst/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Original attire wave25 scoped QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
