"""Install the actual embedded inventory + carousel into a fresh fieldbook flip test scope.

Usage: python3 make_tarot_menu_scope.py scripts/pause_menu.gd /tmp/new-fieldbook-scope
Use the earlier graphics/fieldbook scope generator first, copy actual pause_adventure.gd,
actual tarot_inventory.gd, actual assets/ui/tarot and map images into it. In that
scope only the unused snapshot Game wallet references are stubbed. Copy the
companion tarot_menu_integration_qa.gd to the scope and run with Godot.
"""
import re,sys
from pathlib import Path
scope=Path(sys.argv[2]); p=scope/"scripts/pause_scope.gd";s=p.read_text()
src=Path(sys.argv[1]).read_text()
def fn(n):
    m=re.search(r'^func '+n+r'\(.*?(?=^func |\Z)',src,re.M|re.S);assert m,n
    return m[0].rstrip()+"\n\n"
s=s.replace('const ADVENTURE := preload("res://scripts/pause_adventure_scope.gd")','''const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const TAROT_ALBUM := preload("res://scripts/tarot_inventory.gd")
var tarot_album
var _inventory_back: Button
var _fragment_use: Button
var _fragment_stop: Button
var _fragment_slots := []
var _inventory := {}
var fieldbook_inventory_spread: BoxContainer
var fieldbook_inventory_left: VBoxContainer
var fieldbook_inventory_right: VBoxContainer
var fieldbook_inventory_spine: Control
var fieldbook_resources: GridContainer
var _scope_owned: Array = []
var _scope_cheat := false''')
s=s.replace('pages.settings = _settings_page()','pages.settings = _settings_page()\n\tpages.inventory = _inventory_page()')
s=s.replace('\t_refresh_graphics()\n\t_refresh_settings_sliders()','\tif page=="inventory":\n\t\t_refresh_tarot()\n\t\t_fit_to_player.call_deferred()\n\t_refresh_graphics()\n\t_refresh_settings_sliders()',1)
s=s.replace('\tvar area: Rect2 = main.player(by_slot).area\n','''	var area: Rect2 = main.player(by_slot).area
	if is_instance_valid(fieldbook_inventory_spread) and page == "inventory":
		var spread: bool = area.size.x>=990.0 and area.size.x/maxf(1.0,area.size.y)>=1.35
		fieldbook_inventory_spread.vertical=not spread
		fieldbook_inventory_left.custom_minimum_size.x=448. if spread else 0.
		fieldbook_inventory_right.custom_minimum_size.x=448. if spread else 0.
		fieldbook_resources.columns=1 if spread else 2
		fieldbook_inventory_spine.visible=spread
''',1)
s=s.replace('func _split_move(control: Control, dir: Vector2i) -> void:\n','func _split_move(control: Control, dir: Vector2i) -> void:\n\tif page=="inventory" and is_instance_valid(tarot_album) and dir.x!=0 and tarot_album.is_card_control(control):\n\t\ttarot_album.cycle(dir.x)\n\t\treturn\n')
s=s.replace('\tif main.local_split_menu_mode():\n\t\t_split_input(e)\n\t\treturn','\tif not page_flipping and page=="inventory" and is_instance_valid(tarot_album) and tarot_album.handle_pointer(e):\n\t\tget_viewport().set_input_as_handled()\n\t\treturn\n\tif main.local_split_menu_mode():\n\t\t_split_input(e)\n\t\treturn',1)
s+='\n'+fn('_inventory_page')+fn('_link_vertical')+'\nfunc _stop_track() -> void: pass\nfunc _refresh_tarot() -> void:\n\ttarot_album.set_access(_scope_owned,_scope_cheat)\n'
p.write_text(s)
