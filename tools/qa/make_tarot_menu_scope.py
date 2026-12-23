import re,sys
from pathlib import Path
scope=Path(sys.argv[2]);p=scope/"scripts/pause_scope.gd";s=p.read_text()
src=Path(sys.argv[1]).read_text()
def func(n):
 m=re.search(r'^func '+n+r'\(.*?(?=^func |\Z)',src,re.M|re.S);assert m,n;return m[0].rstrip()+'\n\n'
s=s.replace('const ADVENTURE := preload("res://scripts/pause_adventure_scope.gd")','const ADVENTURE := preload("res://scripts/pause_adventure.gd")\nconst TAROT_ALBUM := preload("res://scripts/tarot_inventory.gd")\nvar tarot_album\nvar _inventory_tarot: Button\nvar _inventory_back: Button\nvar _fragment_use: Button\nvar _fragment_stop: Button\nvar _fragment_slots := []\nvar _inventory := {}\nvar fieldbook_inventory_spread: BoxContainer\nvar fieldbook_inventory_left: VBoxContainer\nvar fieldbook_inventory_right: VBoxContainer\nvar fieldbook_inventory_spine: Control\nvar fieldbook_resources: GridContainer\nvar _scope_owned: Array = []\nvar _scope_cheat := false')
s=s.replace('const PAGE_PARENT := {"track_quest"','const PAGE_PARENT := {"tarot":"inventory","track_quest"')
s=s.replace('pages.settings = _settings_page()','pages.settings = _settings_page()\n\tpages.inventory = _inventory_page()\n\tpages.tarot = _tarot_page()')
s=s.replace('\t_refresh_graphics()\n\t_refresh_settings_sliders()','\tif page=="inventory": _fit_to_player.call_deferred()\n\tif page=="tarot":\n\t\t_refresh_tarot()\n\t\t_fit_to_player.call_deferred()\n\t_refresh_graphics()\n\t_refresh_settings_sliders()',1)
# Only dependencies unrelated to album are stubbed. Exact layout and nav source below.
s+='\n'+func('_inventory_page')+func('_tarot_page')+func('_link_vertical')+'\nfunc _stop_track() -> void: pass\nfunc _refresh_tarot() -> void:\n\ttarot_album.set_access(_scope_owned,_scope_cheat)\n'
# track quest target not opened by tests
p.write_text(s)
