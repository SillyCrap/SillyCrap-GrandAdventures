#!/usr/bin/env python3
"""Disposable native QA for the real opening journal/physical compass."""
from pathlib import Path
import re,shutil
# Build a small disposable scope from the actual current repository.
# Only unavailable world/actor/entry-page dependencies are adapter fixtures.
# The journal, target authority, compass, carrier resolution and game source
# are extracted/copied unmodified, never patched by this tool.
import argparse
parser=argparse.ArgumentParser()
parser.add_argument("--source",type=Path,default=Path(__file__).resolve().parents[2])
parser.add_argument("--out",type=Path,required=True)
args=parser.parse_args()
B=args.source.resolve();S=args.out.resolve()
if S==B or (S.exists() and any(S.iterdir())):
 raise SystemExit("Choose a new empty scope directory.")
for d in ['scripts','shaders','assets/ui/tarot','assets/ui/roster_cards','assets/textures/painted']:
 (S/d).mkdir(parents=True,exist_ok=True)
for name in ['pause_adventure','quest_compass','opening_chapter_state','opening_chapter_route','quest_carrier_seats','tarot_chain','game','pause_fieldbook','ui_theme','snow_encounter_state','chick_camp_landform','chick_camp_training_landform']:
 shutil.copyfile(B/'scripts'/f'{name}.gd',S/'scripts'/f'{name}.gd')
for name in ['pause_fieldbook','pause_hero_outline']:
 shutil.copyfile(B/'shaders'/f'{name}.gdshader',S/'shaders'/f'{name}.gdshader')
for asset in ['assets/ui/tarot/deck.gd','assets/ui/roster_cards/Caveat_700Bold.ttf','assets/textures/painted/timber.png','assets/textures/map_piece_1.png','assets/textures/map_piece_2.png','assets/textures/map_piece_3.png']:
 shutil.copyfile(B/asset,S/asset)
shutil.copyfile(B/'tools/qa/opening_quest_journal_scope.gd.txt',S/'test.gd')
(S/'project.godot').write_text('''config_version=5
[application]
config/name="Opening Quest Journal source scope"
[autoload]
Game="*res://scripts/game.gd"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
[input_devices]
pointing/emulate_mouse_from_touch=true
[rendering]
renderer/rendering_method="gl_compatibility"
''')
(S/'scripts/pet.gd').write_text('''extends CharacterBody3D
class_name Pet
var controlled:=true
var puppet:=false
var prefix:="p1_"
var bubble_visit=null
var fainted:=false
var frozen:=false
var roster_dormant:=false
var menu_input_blocked:=false
var body_h:=1.2
var facing:=Vector3.FORWARD
var power:=""
var power_t:=0.0
var power_until:=0.0
func can_return_to_checkpoint()->bool:return true
''')
(S/'scripts/npc.gd').write_text('''extends CharacterBody3D
class_name Npc
var role:=""
var home:=Vector3.ZERO
var char_name:=""
var model:Node3D
''')
(S/'scripts/story.gd').write_text('''extends Node
class_name Story
const PIECES:=3
const BEAR_HUNGER:=12
var found:=0
var beaten:=false
var fight:=false
var hunger:=BEAR_HUNGER
var bear: Node3D
var pieces:Array=[]
var mask:=0
func save_map()->int:return mask
func has_map()->bool:return found>=PIECES
''')
(S/'scripts/rocco_bell_quest.gd').write_text('''extends Node
enum Stage {OFFER,FIND,RETURN,DONE}
var stage:=0
var cache:Node3D
var referee:Node3D
var carrier_seat:=1
''')
(S/'scripts/pet_camera.gd').write_text('''extends Node
class_name PetCamera
const VIEWS:=[["Default"]]
''')
(S/'scripts/host_scope.gd').write_text('''extends Node3D
class Player:
	var slot:=1
	var pet:Pet
	var remote:=false
	var leaving:=false
	var device:=0
	var view:Control
	var cam=null
class Folk extends Node:
	var by_name:Dictionary={}
class Jobs extends Node:
	var state:Dictionary={}
	var carrier_seat:Dictionary={}
	var hat_recovered:=false
	var props:Dictionary={}
	var rocco_job
class Net:
	var mode:=0
	var my_slot:=1
class Producer extends Node:
	func preflight_actual_world()->bool:return true
var story:Story
var quests:Jobs
var folk:Folk
var net:=Net.new()
var guest:=false
var players:Array=[]
var menus:Dictionary={}
var quest_compass
var exploration_map=null
var menu_start_guard:Dictionary={}
var producer:Producer
func _ready():
	story=Story.new(); add_child(story)
	quests=Jobs.new();add_child(quests)
	quests.rocco_job=load("res://scripts/rocco_bell_quest.gd").new();quests.add_child(quests.rocco_job)
	folk=Folk.new();add_child(folk)
	producer=Producer.new();producer.name="OpeningStoryAmbush";add_child(producer);producer.add_to_group("opening_story_ambush_director")
	quest_compass=load("res://scripts/quest_compass.gd").new().setup(self);add_child(quest_compass)
func player(slot:int):
	for pl in players:
		if pl.slot==slot:return pl
	return null
func menu_for(slot:int):return menus.get(slot)
func is_playing()->bool:return true
func local_split_menu_mode()->bool:return players.size()>1
func free_slot()->int:return 0
func open_menu(_slot:int):pass
func _flash(_s:String):pass
func add_player(slot:int,area:Rect2):
	var pl:=Player.new();pl.slot=slot;pl.device=slot-1;pl.pet=Pet.new()
	pl.pet.prefix="p%d_"%slot;add_child(pl.pet)
	pl.view=Control.new();pl.view.position=area.position;pl.view.size=area.size;add_child(pl.view)
	players.append(pl);return pl
func target(who:String,which:String,at:Vector3)->Node3D:
	var a:=Npc.new();a.role=which;a.char_name=who;a.model=Node3D.new();a.add_child(a.model);add_child(a);a.global_position=at
	if which=="mayor_chuanshan":a.set_meta("owner_source_id","mayor_chuanshan")
	folk.by_name[who]=a;return a
''')
src=(B/'scripts/pause_menu.gd').read_text()
def method(name):
 m=re.search(r'^func '+re.escape(name)+r'\(',src,re.M); assert m,name
 # exact body plus blank lines only; stop before next nonindented line.
 lines=src[m.start():].splitlines();out=[lines[0]]
 for l in lines[1:]:
  if l and not l.startswith('\t'):break
  out.append(l)
 return '\n'.join(out)+'\n'
names=['_panel','_button','_page_button','_track_focus','_first_focus','_player_rect','_fit_to_player','_track_quest_page','_compass','_refresh_track_chooser','_choose_track','_stop_track','_journal_page','_set_journal_filter','_layout_journal','_refresh_adventure','_split_event_owner','_split_focus_valid','_split_selection','_split_move','_split_input','_link_vertical']
header='''extends CanvasLayer
const ADVENTURE := preload("res://scripts/pause_adventure.gd")
const FIELD_BOOK := preload("res://scripts/pause_fieldbook.gd")
const GRAPHICS_PAGES := ["graphics","graphics_advanced"]
var main
var by_slot:=1
var page:=""
var pages:Dictionary={}
var menu_buttons:Dictionary={}
var root_box:Control
var remembered_focus:Control
var fit_rect:Rect2
var _quest_cards:Dictionary={}
var _quest_empty:Label
var _journal_filters:HBoxContainer
var _journal_groups:Dictionary={}
var _journal_buttons:Dictionary={}
var _journal_filter:="main"
var _journal_compact:=false
var _pause_summary:Label
var _pause_location:Label
var _track_note:Label
var _track_back:Button
var _track_buttons:Dictionary={}
var _inventory:Dictionary={}
var _fragment_slots:Array=[]
var _fragment_use:Button
var _fragment_stop:Button
var _inventory_back:Button
var tarot_album
var fieldbook_shells:Array[PanelContainer]=[]
var fieldbook_spread:BoxContainer
var fieldbook_bearer:BoxContainer
var fieldbook_avatar_frame:Control
var fieldbook_main_spine:Control
var fieldbook_bearer_panel:PanelContainer
var fieldbook_nav:VBoxContainer
var fieldbook_caption:Label
var fieldbook_inventory_spread:BoxContainer
var fieldbook_inventory_left:VBoxContainer
var fieldbook_inventory_right:VBoxContainer
var fieldbook_resources:GridContainer
var fieldbook_inventory_spine:Control
var map_count:Label
var _plate_open:=false
var title_settings:=false
var live_atlas:Control
var map_pan:Button
var char_i:=0
var poster_i:=0
var graphics_buttons:Dictionary={}
var split_stick:=Vector2i.ZERO
var closed_count:=0
func setup_scope(host,slot:int):
	main=host;by_slot=slot
	process_mode=Node.PROCESS_MODE_ALWAYS
	root_box=Control.new();root_box.clip_contents=true;root_box.theme=UiTheme.make();FIELD_BOOK.game_theme(root_box.theme);add_child(root_box)
	_pause_summary=Label.new();_pause_location=Label.new()
	root_box.add_child(_pause_summary);root_box.add_child(_pause_location);_pause_summary.hide();_pause_location.hide()
	pages.journal=_journal_page();pages.track_quest=_track_quest_page()
	pages.settings=Control.new()
	# Inventory is represented just enough for Back to return without
	# invoking unrelated avatar/card album dependencies; actual entry
	# and paid tracking button methods are extracted unmodified.
	pages.inventory=_panel("INVENTORY")
	var col=pages.inventory.find_child("List",true,false)
	col.add_child(pages.inventory.get_meta("title"))
	_fragment_use=_button("Use Map Fragment",col,func():_show("track_quest"))
	_inventory_back=_button("Back",col,_back)
	pages.posters=_panel("WANTED")
	pages.posters.find_child("List",true,false).add_child(pages.posters.get_meta("title"))
	_button("Back",pages.posters.find_child("List",true,false),_back)
	for panel in pages.values():root_box.add_child(panel);_track_focus(panel)
	_show("journal")
func close():closed_count+=1;hide()
func _back():
	_show("inventory" if page=="track_quest" else "journal")
func _back_from_event(_e:InputEvent):_back()
func _show(which:String):
	page=which
	for k in pages:pages[k].visible=k==which
	if which=="journal":_refresh_adventure()
	if which=="track_quest":_refresh_track_chooser()
	_fit_to_player()
	remembered_focus=_first_focus(pages[page].find_child("List",true,false))
	if remembered_focus and not main.local_split_menu_mode():remembered_focus.grab_focus()
	_fit_to_player.call_deferred()
func _navigate_page(target:String):_show(target)
func _refresh_tarot():pass
func _guard_flip_input(_e:InputEvent)->bool:return false
func _fit_roster_layout(_size:Vector2):pass
func _ui_sound(_k:String,_db:float,_pitch:float):pass
func _cycle_plate(_v:int):pass
func _char(_i:int,_dir:int):pass
func _poster(_i:int,_dir:int):pass
func _cycle_graphic(_k:String,_dir:int):pass
func _input(e:InputEvent):
	if visible and main.local_split_menu_mode():_split_input(e)
'''
(S/'scripts/menu_scope.gd').write_text(header+'\n\n'.join(method(n) for n in names))
