#!/usr/bin/env python3
"""Apply exact card-turn methods to the prior regional graphics scope harness.
Usage: python3 make_fieldbook_flip_scope.py PATH_TO_CANDIDATE_PAUSE_MENU SCOPE_ROOT
Only the scope harness is modified. Unrelated actual Main world loading remains omitted.
"""
from pathlib import Path
import re,sys
source,scope=Path(sys.argv[1]).read_text(),Path(sys.argv[2])
def func(src,name):
    lines=src.splitlines(keepends=True)
    start=next(i for i,l in enumerate(lines) if re.match(r"^func "+re.escape(name)+r"\(",l))
    end=start+1
    while end<len(lines) and (not lines[end].strip() or lines[end][0].isspace()):end+=1
    return "".join(lines[start:end])
def replace_func(src,name,replacement):
    return src.replace(func(src,name),replacement.rstrip()+"\n\n",1)
path=scope/"scripts/pause_scope.gd"
s=path.read_text()
begin=source.index("const PAGE_FLIP_SECONDS")
end=source.index("\nvar fieldbook_spread",begin)
decls=source[begin:end]
s=s.replace("var main\n",decls+"\nvar title_root_page := \"settings\"\nvar _dev_parent := \"game\"\nconst DEV_CHEATS := preload(\"res://scripts/flip_dev_scope.gd\")\nvar main\n",1)
(scope/"scripts/flip_dev_scope.gd").write_text("extends RefCounted\nstatic func available(_main,_slot:int)->bool:return false\n")
for name in ("_panel","_page_button","_split_input","_input","_back","_back_from_event"):
    s=replace_func(s,name,func(source,name))
for name in ("_navigate_page","_flip_face_extent","_reset_flip_face","_cancel_page_flip","_set_flip_pose","_advance_page_flip","_guard_flip_input","_unhandled_input","_menu_navigation","_is_start"):
    if re.search(r"(?m)^func "+name+r"\(",s):s=replace_func(s,name,func(source,name))
    else:s+="\n"+func(source,name)
s+="\nfunc _player_rect() -> Rect2:\n\treturn main.player(by_slot).area\nfunc _compass(): return null\nfunc _close_plate() -> void: _plate_open=false\n"
s=s.replace('func _show(which: String) -> void:\n','func _show(which: String, from := "") -> void:\n\tif page_flipping and not _flip_swapping:\n\t\t_cancel_page_flip()\n',1)
s=s.replace('\tremembered_focus = _first_focus(pages[page].find_child("List", true, false))','\tremembered_focus = _first_focus(pages[page].find_child("List", true, false))\n\tif not from.is_empty() and menu_buttons.has(from) and menu_buttons[from].is_visible_in_tree():remembered_focus=menu_buttons[from]\n\tif not main.local_split_menu_mode() and is_instance_valid(remembered_focus):remembered_focus.grab_focus()',1)
s=s.replace("func _process(_dt: float) -> void:\n","func _process(_dt: float) -> void:\n\tif visible and page_flipping:_advance_page_flip(_dt)\n",1)
s=replace_func(s,"close","func close() -> void:\n\t_cancel_page_flip()\n\thide()")
path.write_text(s)
path=scope/"scripts/host_scope.gd"
s=path.read_text().replace("func local_split_menu_mode() -> bool: return true","var split_mode := true\nfunc local_split_menu_mode() -> bool: return split_mode\nfunc title_menu_accepts_pad(_e:InputEvent)->bool:return true\nfunc consume_menu_back(_slot:int)->void:pass")
path.write_text(s)
path=scope/"test_final_scope.gd"
s=path.read_text()
# Match actual Game startup: Godot's ui_accept/ui_cancel defaults can lack
# gamepad A/B in the isolated fixture's tiny autoload.
mapping = '''\tfor pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_cancel", JOY_BUTTON_BACK]]:
\t\tvar has := false
\t\tfor event in InputMap.action_get_events(pair[0]):
\t\t\tif event is InputEventJoypadButton and event.button_index == pair[1]:has = true
\t\tif not has:
\t\t\tvar jb:=InputEventJoypadButton.new(); jb.device=-1; jb.button_index=pair[1]
\t\t\tInputMap.action_add_event(pair[0],jb)
'''
s=s.replace('\tvar saves:Script=load("res://scripts/save_game.gd")',mapping+'\tvar saves:Script=load("res://scripts/save_game.gd")',1)
insert='''
	# Exact transition, ownership, midpoint and cancellation methods.
	one.title_settings=false
	two.title_settings=false
	p1.area=Rect2(0,0,640,720)
	p2.area=Rect2(640,0,640,720)
	two.show();one.show()
	one._show("settings");two._show("graphics")
	one.remembered_focus=one.menu_buttons.graphics
	two.remembered_focus=two.graphics_buttons.anti_aliasing
	await frames()
	one.set_process(false);two.set_process(false) # deterministic visual phase sampling
	var old_music:float=saves.get_setting("music")
	var other_focus=two.remembered_focus
	await shot("card-turn-front")
	tap(0,JOY_BUTTON_A)
	expect(one.page_flipping and one.page=="settings" and one._flip_target=="graphics","native P1 Select begins an outgoing turn, not an instant swap")
	one._advance_page_flip(.04)
	expect(one.pages.settings.scale.x<.92 and one.pages.settings.scale.x>.2 and one.pages.settings.modulate.a==1. and one.pages.graphics.visible==false,"real front compresses in depth, no fade or overlapping card")
	await shot("card-turn-outgoing")
	expect(not two.page_flipping and two.remembered_focus==other_focus,"P1 turn leaves P2 selection and pane alone")
	tap(0,JOY_BUTTON_A)
	expect(one._flip_target=="graphics" and one.page=="settings","rapid repeat Select cannot queue a second page")
	# A touch during the turn is consumed before native GUI input.
	var touch:=InputEventScreenTouch.new();touch.position=Vector2(320,360);touch.pressed=true;touch.index=0
	root.push_input(touch,true)
	touch=InputEventScreenTouch.new();touch.position=Vector2(320,360);touch.index=0;touch.pressed=false
	root.push_input(touch,true)
	expect(one.page=="settings" and one._flip_target=="graphics","touch during the turn cannot activate another row")
	tap(0,JOY_BUTTON_B)
	expect(not one.page_flipping and one.page=="settings" and one.pages.settings.scale==Vector2.ONE,"Back before the halfway point restores the front")
	one.remembered_focus=one.menu_buttons.graphics
	tap(0,JOY_BUTTON_A)
	one._advance_page_flip(.09)
	expect(one.page_flipping and one.page=="graphics" and one.pages.graphics.scale.x<.09 and not one.pages.settings.visible and one._flip_edge.visible and (one.pages.graphics.pivot_offset+one.pages.graphics.position).is_equal_approx(one.root_box.size*.5),"midpoint changes only the single edge-on card face on the fixed center hinge")
	await shot("card-turn-edge")
	one._advance_page_flip(.04)
	expect(one.pages.graphics.scale.x>.2 and one.pages.graphics.scale.x<1.25 and one.pages.graphics.modulate.a==1.,"destination opens from the other side, still opaque")
	await shot("card-turn-incoming")
	tap(0,JOY_BUTTON_B)
	expect(one.page_flipping and one._flip_direction<0. and one.page=="graphics","Back after midpoint reverses the physical turn")
	one._advance_page_flip(.18)
	expect(one.page=="settings" and not one.page_flipping and one.pages.settings.scale==Vector2.ONE and not one._flip_edge.visible and one.remembered_focus==one.menu_buttons.graphics,"reverse turn restores exact face and returning controller focus")
	await shot("card-turn-back")
	# Independent seats can both turn; resize/Start must not strand a transform.
	one.remembered_focus=one.menu_buttons.graphics
	two._show("settings");two.remembered_focus=two.menu_buttons.graphics
	tap(0,JOY_BUTTON_A);tap(1,JOY_BUTTON_A)
	expect(one.page_flipping and two.page_flipping,"both seats can turn independently")
	p1.area=Rect2(0,0,600,720);one._fit_to_player()
	tap(1,JOY_BUTTON_START)
	one._advance_page_flip(.18)
	expect(one.page=="graphics" and one.pages.graphics.scale==Vector2.ONE and not two.visible and not two.page_flipping and two.pages.settings.scale==Vector2.ONE,"resize and other player's Start close leave no stuck transform")
	expect(is_equal_approx(float(saves.get_setting("music")),old_music),"turn and rejected repeat preserve saved audio values")
	# Title/native GUI focus rather than the split logical-selection route.
	host.split_mode=false
	p1.area=Rect2(0,0,1280,720)
	one.title_settings=true
	one._show("settings")
	one.menu_buttons.graphics.grab_focus()
	await frames()
	tap(0,JOY_BUTTON_A)
	expect(one.page_flipping and one.page=="settings","title native controller activation also turns the card")
	one.set_process(true)
	await create_timer(.25,true).timeout
	expect(not one.page_flipping and one.page=="graphics" and one.pages.graphics.scale==Vector2.ONE,"always-processing turn finishes without a manual clock or deferred extra selection")
	await shot("card-turn-title-settled")
'''
i=s.rfind('\tprint("SCOPED FINAL GRAPHICS QA')
assert i!=-1
s=s[:i]+insert+s[i:]
path.write_text(s)
print("Card turn scope patched.")
