extends SceneTree
## Scope the real menu and imported model previews; fake only world ownership/transport.
## Full Main ownership regression remains tests/roster_cards_qa.gd.
class Seat:
	var slot:=1
	var device:=0
	var pet
	var remote:=false
	var leaving:=false
	var view
	var cam
class SampleCompass extends RefCounted:
	func available_fragments(_slot:=1)->int:return 2
	func selected_quest(_slot:int)->String:return ""
	func can_track(_slot:int,id:String)->bool:return id in ["story","delivery","rocco"]
class MockNet:
	var mode:=0
class PreviewMain extends Node:
	var players:Array=[]
	var menus:Dictionary={}
	var pause
	var menu_start_guard:Dictionary={}
	var level=null
	var quest_compass=SampleCompass.new()
	var net
	var narrator
	var guest:=false
	var story
	var quests
	var exploration_map
	func player(slot: int):
		for p in players: if p.slot==slot:return p
		return null
	func _refresh_menu_pause(): pass
	func local_split_menu_mode()->bool:return players.size()>1 and (net==null or net.mode==0)
	func is_playing()->bool:return false
	func menu_for(slot:int):return menus.get(slot)
	func free_slot()->int:return 0
	func play_as(pl,who:String)->bool:
		pl.pet.char_name=who
		return true
func _initialize()->void: run.call_deferred()
var good:=0
var bad:=0
func check(ok:bool,desc:String)->void:
	if ok:good+=1;print("ROSTER_SCOPE_PASS ",desc)
	else:bad+=1;printerr("ROSTER_SCOPE_FAIL ",desc)
func settle(menu)->void:
	for i in 6:await process_frame
	menu._fit_to_player()
	for i in 5:await process_frame
func tap(menu,device:int,button:int)->void:
	var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=true
	menu._input(e)
	e.pressed=false;menu._input(e)
func card_in_view(menu,idx:int)->bool:
	return menu.roster_scroll.get_global_rect().grow(1.).encloses(menu.roster_cards.cards[idx].get_global_rect())
func visible_count(menu)->int:
	var n:=0
	for i in menu.roster_cards.cards.size():n+=int(card_in_view(menu,i))
	return n
func key(menu,code:Key)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true
	menu._input(e);e.pressed=false;menu._input(e)
func wheel(menu,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=menu.roster_scroll.get_global_rect().get_center();e.global_position=e.position
	e.button_index=MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	e.pressed=true;root.push_input(e,true);e.pressed=false;root.push_input(e,true)
func click_control(control:Control)->void:
	var mouse:=InputEventMouseButton.new()
	mouse.position=control.get_global_rect().get_center();mouse.global_position=mouse.position
	mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;root.push_input(mouse,true)
	mouse.pressed=false;root.push_input(mouse,true)
func swipe(menu)->void:
	var box:Rect2=menu.roster_scroll.get_global_rect()
	var start:=box.position+Vector2(box.size.x*.5,box.size.y*.8)
	var segment:=box.size.y*.57/6.0
	var press:=InputEventScreenTouch.new();press.index=0;press.position=start;press.pressed=true
	Input.parse_input_event(press);await process_frame
	for step in range(1,7):
		var drag:=InputEventScreenDrag.new();drag.index=0;drag.position=start+Vector2(0,-segment*step);drag.relative=Vector2(0,-segment);drag.velocity=Vector2(0,-segment*15.)
		Input.parse_input_event(drag);await process_frame
	var release:=InputEventScreenTouch.new();release.index=0;release.position=start+Vector2(0,-segment*6.);release.pressed=false;Input.parse_input_event(release)
func touch_card(menu,idx:int)->void:
	var at:Vector2=menu.roster_cards.cards[idx].get_global_rect().get_center()
	var press:=InputEventScreenTouch.new();press.index=0;press.position=at;press.pressed=true
	Input.parse_input_event(press);await process_frame
	var release:=InputEventScreenTouch.new();release.index=0;release.position=at;release.pressed=false
	Input.parse_input_event(release);await process_frame
func broadcast_pad(device:int,button:int)->void:
	var e:=InputEventJoypadButton.new();e.device=device;e.button_index=button;e.pressed=true;root.push_input(e,true)
	e.pressed=false;root.push_input(e,true)
func stick(menu,device:int,y:float)->void:
	var e:=InputEventJoypadMotion.new();e.device=device;e.axis=JOY_AXIS_LEFT_Y;e.axis_value=y;menu._input(e)

func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	root.disable_3d=false
	var bg:=ColorRect.new(); bg.color=Color("#263645"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	var game:=PreviewMain.new(); root.add_child(game)
	var pl:=Seat.new(); var pet=load("res://scripts/pet.gd").new();pet.char_name="Stiffles";pet.controlled=true;pl.pet=pet;game.players.append(pl)
	game.exploration_map=load("res://scripts/exploration_map.gd").new();game.exploration_map.restore(["lantern_town","west_pass","jade_valley","cloud_dock","summit_camp","lantern_pass","wind_bell","frost_spires","monastery"]);game.exploration_map._markers[1]="jade_valley"
	var state=root.get_node("Game");state.gold=32;state.honey=7
	var m=load("res://scripts/pause_menu.gd").new().setup(game);m.name="PreviewPause";root.add_child(m);m.open(1)

	Characters.set_slug(false);m._show("chars");await settle(m)
	check(m.roster_cards.cards.size()==12 and m.pick_button.disabled,"starter count / own hero disabled")
	Characters.set_slug(true)
	for dim in [Vector2i(1280,720),Vector2i(420,700),Vector2i(640,720),Vector2i(640,360),Vector2i(403,403)]:
		root.size=dim;await settle(m)
		var cols:=6 if dim.x==1280 else (3 if dim.y>=500 else 4)
		check(m.roster_cards.columns==cols,"responsive real grid columns %s"%dim)
		for who in ["Walter","Belton","Casey","Super Slug","Cheeks"]:
			var idx:=Characters.ALL.find(Characters.named(who))
			m._char(idx,1);await settle(m)
			check(m.roster_cards.cards.filter(func(card):return card.visible).size()==13 and card_in_view(m,idx) and visible_count(m)>0 and m.char_name_label.text==who and not m.pick_button.disabled,"imported selected %s / %s scroll view"%[who,dim])
			var fit:Rect2=m.fit_rect.grow(1.)
			for c in [m.char_name_label,m.char_info,m.roster_hint,m.pick_button,m.char_back,m.roster_scroll]:
				check(fit.encloses(c.get_global_rect()),"inside owning seat %s %s %s"%[who,dim,c.name])
			var preview=m.turntable.get_child(0)
			var want:String=m._preview_path(Characters.named(who))
			check(who=="Super Slug" and preview.has_method("pose") or preview.scene_file_path==want,"true playable model "+who)
			check(m.root_box.scale.x*20.>=12.0,"readable 20pt info %s scale %.3f"%[dim,m.root_box.scale.x])
			if who=="Super Slug":
				check(not m.char_info.text.contains("pending") and m.char_info.text.to_lower().contains("fly"),"authentic Slug move text")
				var before:float=preview.age
				m._process(.11)
				check(preview.age>before,"authentic Slug poses in preview")
			# Test eight full-turntable views against actual camera projection.
			var cam:Camera3D=m.preview_vp.get_node("Cam")
			var vrect:=Rect2(Vector2.ZERO,Vector2(m.preview_vp.size)).grow(-2.)
			var inside:=true
			for phase in 8:
				m.turntable.rotation.y=phase*TAU/8
				for mesh:MeshInstance3D in preview.find_children("*","MeshInstance3D",true,false):
					var box:=mesh.get_aabb()
					for k in 8:
						var corner:=mesh.to_global(box.get_endpoint(k))
						inside=inside and not cam.is_position_behind(corner) and vrect.has_point(cam.unproject_position(corner))
			check(inside,"eight camera angles within viewport %s %s"%[who,dim])
			check(m.remembered_focus==m.pick_button,"browse targets enabled Play")
		# Manual scrolling moves only the viewport, never the selected
		# preview/actor; periodic status refresh must not snap it back.
		m._char(0,0);await settle(m)
		var before_scroll:int=m.roster_scroll.scroll_vertical
		var before_pick:String=pl.pet.char_name
		wheel(m,true);await settle(m)
		check(m.roster_scroll.scroll_vertical>before_scroll and m.char_i==0 and pl.pet.char_name==before_pick,"mouse wheel scroll does not select/pick %s"%dim)
		var manual:int=m.roster_scroll.scroll_vertical
		await create_timer(.5).timeout
		check(m.roster_scroll.scroll_vertical==manual and m.char_i==0,"manual scroll persists across status refresh %s"%dim)
		# Use true keyboard row navigation and confirm the selected card
		# is revealed. Down does not accidentally focus/pick Back.
		key(m,KEY_DOWN);await settle(m)
		check(m.char_i==cols and card_in_view(m,cols) and pl.pet.char_name==before_pick,"keyboard down browses next row %s"%dim)
		key(m,KEY_UP);await settle(m)
		check(m.char_i==0 and card_in_view(m,0),"keyboard up reveals prior row %s"%dim)
		# Touch-friendly explicit Up/Down buttons are regular Godot controls.
		click_control(m.pages.chars.find_child("RosterDown",true,false));await settle(m)
		check(m.char_i==cols and card_in_view(m,cols) and pl.pet.char_name==before_pick,"visible down control browses next row without picking %s"%dim)
		click_control(m.pages.chars.find_child("RosterUp",true,false));await settle(m)
		check(m.char_i==0 and card_in_view(m,0),"visible up control reveals first row %s"%dim)
		# The native ScrollContainer accepts touch drag on touch-capable
		# displays. Observe emulated gesture without falsely asserting
		# physical mobile hardware; a drag must never commit the preview.
		var swipe_before:int=m.roster_scroll.scroll_vertical
		await swipe(m);await settle(m)
		print("ROSTER TOUCH SIMULATION ",dim," delta ",m.roster_scroll.scroll_vertical-swipe_before)
		check(m.roster_scroll.scroll_vertical>swipe_before and m.char_i==0 and pl.pet.char_name==before_pick,"touch drag scrolls without selecting/picking %s"%dim)
		var card_tap:=-1
		for idx in range(1,13):
			if m.roster_scroll.get_global_rect().has_point(m.roster_cards.cards[idx].get_global_rect().get_center()):
				card_tap=idx;break
		check(card_tap>=1,"scrolled card has a touch-visible target %s"%dim)
		if card_tap>=1:
			await touch_card(m,card_tap);await settle(m)
			check(m.char_i==card_tap and card_in_view(m,card_tap) and pl.pet.char_name==before_pick,"touch tap browses highlighted card without committing %s"%dim)
		m._char(0,0);await settle(m)
		# Down to the ragged final row reaches the 13th authored card.
		for row in range(1,ceili(13.0/cols)):
			key(m,KEY_DOWN);await settle(m)
		check(m.char_i==12 and card_in_view(m,12) and m.char_name_label.text=="Super Slug","vertical navigation reaches actual thirteenth card %s"%dim)
		# A visible real card is clickable after scroll (no sparse strip).
		key(m,KEY_UP);await settle(m)
		var old:int=m.char_i
		var next:=old+1
		if not card_in_view(m,next):next=old-1
		if next>=0 and next<13 and card_in_view(m,next):
			var position:Vector2=m.roster_cards.cards[next].get_global_rect().get_center()
			var mouse:=InputEventMouseButton.new();mouse.position=position;mouse.global_position=position;mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
			root.push_input(mouse,true);mouse.pressed=false;root.push_input(mouse,true)
			await settle(m)
			check(m.char_i==next and pl.pet.char_name==before_pick,"scrolled card click browses original index %s"%dim)
	# Same exact UI code, real input events and separate P1/P2/P5 menuboxes.
	root.size=Vector2i(1280,720)
	var menus: Array=[m]
	game.menus[1]=m;game.pause=m
	for slot in [2,3,4,5]:
		var seat:=Seat.new();seat.slot=slot;seat.device=slot-1
		seat.pet=load("res://scripts/pet.gd").new();seat.pet.char_name=Characters.ALL[slot-1].name;seat.pet.controlled=true;game.players.append(seat)
		seat.view=Control.new();seat.view.position=Vector2(640 if slot%2==0 else 0,0 if slot<=2 else 360);seat.view.size=Vector2(640,360) if slot!=5 else Vector2(403.2,403.2)
		if slot==5:seat.view.position=Vector2(438.4,158.4)
		root.add_child(seat.view)
		if slot in [2,3,4,5]:
			var other=load("res://scripts/pause_menu.gd").new().setup(game);root.add_child(other);other.open(slot);other._show("chars");game.menus[slot]=other;menus.append(other)
	pl.view=Control.new();pl.view.size=Vector2(640,360);root.add_child(pl.view)
	for menu in menus:await settle(menu)
	var p2=menus[1];var p5=menus[4];var one:int=m.char_i;var five:int=p5.char_i;var two:int=p2.char_i
	check(p5.fit_rect.size.is_equal_approx(Vector2(403.2,403.2)) and p5.fit_rect.grow(1.).encloses(p5.pick_button.get_global_rect()) and p5.fit_rect.grow(1.).encloses(p5.char_back.get_global_rect()),"actual fifth-seat rectangle and controls contained")
	check(p5.root_box.scale.x*20.>=12.0,"fifth-seat readable info")
	for individual in menus:
		var own_rect:Rect2=individual.fit_rect.grow(1.)
		check(own_rect.encloses(individual.roster_scroll.get_global_rect()) and own_rect.encloses(individual.pick_button.get_global_rect()) and own_rect.encloses(individual.char_back.get_global_rect()) and individual.root_box.scale.x*20.>=12.0,"scroll and actions within owning local P%d seat"%individual.by_slot)
	var indices_before:Array=menus.map(func(menu):return menu.char_i)
	broadcast_pad(1,JOY_BUTTON_DPAD_DOWN);await settle(p2)
	check(p2.char_i==mini(two+p2.roster_cards.columns,12) and m.char_i==one and p5.char_i==five and menus[2].char_i==indices_before[2] and menus[3].char_i==indices_before[3],"broadcast P2 vertical D-pad only moves its own roster")
	var moved:int=p2.char_i
	stick(p2,1,-.85);await settle(p2)
	check(p2.char_i==maxi(0,moved-p2.roster_cards.columns) and m.char_i==one and p5.char_i==five,"P2 vertical thumbstick only moves its own roster")
	stick(p2,1,0.)
	p2._char(0,1);await settle(p2)
	check(not p2.pick_button.disabled and p2.char_taken.text.begins_with("Also"),"offline same character remains allowed")
	tap(p2,1,JOY_BUTTON_A);await process_frame
	check(game.player(2).pet.char_name==game.player(1).pet.char_name,"P2 selection only changes own seat")
	p5._char(12,1);await settle(p5)
	check(card_in_view(p5,12) and not p5.pick_button.disabled,"P5 can browse to and select earned slug")
	Characters.set_slug(false);p5._char(0,1);await settle(p5)
	check(p5.roster_cards.cards.size()==12,"unearned slug excluded")
	var DEV=load("res://scripts/dev_cheats.gd")
	check(DEV.opt_in(game,1) and DEV.run_code(game,1,DEV.ROSTER_CODE).contains("13"),"offline ROSTERALL enables all real cards in split UI")
	p5._char(0,0);await settle(p5)
	for i in 3:tap(p5,4,JOY_BUTTON_DPAD_DOWN);await settle(p5)
	check(p5.char_i==12 and card_in_view(p5,12) and not p5.pick_button.disabled and Characters.ALL.size()==12,"P5 can vertically reach cheated thirteenth card without normal unlock")
	game.net=MockNet.new();game.net.mode=1
	p5._char(0,1);await settle(p5)
	check(p5.pick_button.disabled and p5.char_taken.text.begins_with("Taken"),"LAN duplicate blocked")
	game.net.mode=0
	tap(p5,4,JOY_BUTTON_B);await create_timer(.7,true).timeout
	check(p5.page!="chars" and m.page=="chars","P5 back does not close P1")
	for seat in game.players:
		if is_instance_valid(seat.pet):seat.pet.free()
		if is_instance_valid(seat.view):seat.view.queue_free()
	for menu in menus:menu.queue_free()
	game.queue_free();await process_frame
	print("ROSTER_SCOPE_FINISH ",good," failures ",bad)
	quit(1 if bad else 0)
