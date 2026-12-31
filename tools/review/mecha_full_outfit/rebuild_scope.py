"""Replay scoped outfit compatibility on Godot 4.8. Supply current repo, older
pre-rework cosmetic_wardrobe.gd (blob d40c38ead9a83264f10bc7e282d198e1d0d42ab8), output folder."""
from pathlib import Path
import shutil,sys,re
repo,old,dst=map(lambda s:Path(s).resolve(),sys.argv[1:4])
for d in ('scripts','review','assets/models/cosmetics','xdg/data','xdg/config','xdg/cache'):
 (dst/d).mkdir(parents=True,exist_ok=True)
for name in ('cosmetic_wardrobe','shop_stock','shop_site_registry','high_lake_market_plan','bog_retail_sites'):
 shutil.copy2(repo/'scripts'/f'{name}.gd',dst/'scripts'/f'{name}.gd')
shutil.copy2(old,dst/'scripts/old_cosmetic_wardrobe.gd')
w=(dst/'scripts/cosmetic_wardrobe.gd').read_text()
for line in w.splitlines():
 if '"character":"stiffles"' not in line and '"character":"larry"' not in line:continue
 a=re.search(r'"assets":\[(.*?)\]',line)
 if not a:continue
 for f in re.findall(r'"([^"]+\.glb)"',a.group(1)):
  shutil.copy2(repo/'assets/models/cosmetics'/f,dst/'assets/models/cosmetics'/f)
shutil.copy2(Path(__file__).parent/'review/outfit_scope.gd.review',dst/'review/outfit_scope.gd')
(dst/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Full outfit compatibility QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
