extends SceneTree
class Seat extends RefCounted:
	var slot:int
class MenuFixture extends Node:
	var players:Array=[]
	var menus:Dictionary={}
	func player(_slot):return null
	func menu_for(slot):return menus.get(slot)
	func local_split_menu_mode()->bool:return true
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,label)
	checks+=1
	print("PASS ",label)
func frames(n:=3):
	for i in n:await process_frame
func menu(host:MenuFixture,slot:int,pause_script):
	var p=pause_script.new()
	p.main=host
	p.by_slot=slot
	p.title_settings=true
	p.root_box=Control.new()
	p.root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(p.root_box)
	root.add_child(p)
	p.set_process(false)
	p.set_process_input(false)
	var basic:Control=p._graphics_page(false)
	var advanced:Control=p._graphics_page(true)
	p.root_box.add_child(basic)
	p.root_box.add_child(advanced)
	basic.hide()
	p.pages.graphics=basic
	p.pages.graphics_advanced=advanced
	p.page="graphics_advanced"
	p.visible=true
	p._refresh_graphics()
	host.menus[slot]=p
	var seat:=Seat.new();seat.slot=slot;host.players.append(seat)
	return p
func action(name:String):
	for pressed in [true,false]:
		var e:=InputEventAction.new();e.action=StringName(name);e.pressed=pressed;e.strength=1.0 if pressed else 0.0
		root.push_input(e,true)
func pad_right():
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_DPAD_RIGHT;e.pressed=pressed;e.pressure=1.0 if pressed else 0.0
		root.push_input(e,true)
func pad_left():
	for pressed in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_DPAD_LEFT;e.pressed=pressed;e.pressure=1.0 if pressed else 0.0
		root.push_input(e,true)
func run():
	var saves=load("res://scripts/save_game.gd")
	var panels=load("res://scripts/visual/opaque_panel_runtime.gd")
	var pause_script=load("res://scripts/pause_menu.gd")
	saves.load_settings()
	check(saves.get_setting("opaque_panel_occlusion")==1 and saves.get_setting("decorative_particle_rest")==1,"fresh settings default on")
	saves.apply_settings(false)
	check(panels.panel_requested() and panels.particle_requested(),"startup applies both default runtime preferences")
	var gfx=load("res://scripts/game_graphics.gd")
	check(gfx.clean_value("opaque_panel_occlusion",1.25)==0 and gfx.clean_value("decorative_particle_rest",NAN)==0,"invalid fractional and nonfinite save preference rejected")
	var host:=MenuFixture.new();root.add_child(host)
	var one=menu(host,1,pause_script)
	var two=menu(host,2,pause_script)
	await frames()
	var left:Button=one.graphics_buttons.decorative_particle_rest
	var right:Button=two.graphics_buttons.opaque_panel_occlusion
	check(left.text.contains("On") and right.text.contains("On"),"real Advanced Graphics entries default on")
	check(left.focus_mode==Control.FOCUS_ALL and right.focus_mode==Control.FOCUS_ALL and not left.disabled and not right.disabled,"both real controls enabled and focusable")
	check(one.pages.graphics_advanced is ScrollContainer and one.pages.graphics_advanced.follow_focus,"real advanced page scrolls with control focus")
	check(one.graphics_buttons.asset_physics.focus_mode==Control.FOCUS_ALL and two.graphics_buttons.snow_footprints.focus_mode==Control.FOCUS_ALL,"existing controls remain focusable")
	# Native GUI input to selected actual Button; second open menu updates
	# via the production _cycle_graphic loop without moving focus.
	one.remembered_focus=left
	two.remembered_focus=right
	left.grab_focus()
	await frames()
	check(root.gui_get_focus_owner()==left,"native GUI focus reaches distant CPU switch")
	pad_left()
	await frames()
	check(saves.get_setting("decorative_particle_rest")==0 and not panels.particle_requested(),"native D-pad left disables actual saved CPU runtime request")
	check(left.text.contains("Off") and two.graphics_buttons.decorative_particle_rest.text.contains("Off"),"other visible menu refreshed from actual control callback")
	check(root.gui_get_focus_owner()==left and two.remembered_focus==right,"native and other-seat logical focus retained")
	right.grab_focus()
	await frames()
	pad_left()
	await frames()
	check(saves.get_setting("opaque_panel_occlusion")==0 and not panels.panel_requested(),"native D-pad left disables actual occlusion runtime request")
	check(one.graphics_buttons.opaque_panel_occlusion.text.contains("Off") and root.gui_get_focus_owner()==right and one.remembered_focus==left,"other menu labels update without stealing focus")
	pad_right()
	await frames()
	check(saves.get_setting("opaque_panel_occlusion")==1 and panels.panel_requested() and not panels.particle_requested(),"native D-pad right independently re-enables occlusion")
	pad_left()
	await frames()
	left.grab_focus()
	await frames()
	pad_right()
	await frames()
	check(saves.get_setting("decorative_particle_rest")==1 and panels.particle_requested(),"native D-pad enables CPU rest")
	pad_left()
	await frames()
	check(saves.get_setting("decorative_particle_rest")==0 and not panels.particle_requested(),"native D-pad independently disables CPU rest")
	saves.load_settings()
	check(saves.get_setting("opaque_panel_occlusion")==0 and saves.get_setting("decorative_particle_rest")==0,"saved reload retains independently disabled preferences")
	one.queue_free()
	two.queue_free()
	host.queue_free()
	await frames()
	print("PERFORMANCE ADVANCED MENU ",checks," PASS; actual buttons and D-pad, scoped host, no full world")
	quit(0)
