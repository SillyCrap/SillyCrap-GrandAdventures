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
func visible_count(menu)->int:
	return menu.roster_cards.cards.filter(func(card):return card.visible).size()
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	root.disable_3d=false
	var bg:=ColorRect.new(); bg.color=Color("#263645"); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(bg)
	var game:=PreviewMain.new(); root.add_child(game)
	var pl:=Seat.new(); var pet=load("res://scripts/pet.gd").new();pet.char_name="Stiffles";pet.controlled=true;pl.pet=pet;game.players.append(pl)
	game.story=load("res://scripts/story.gd").new();game.story.found=2;game.story._scraps=3;game.add_child(game.story);game.story.set_process(false)
	game.quests=load("res://scripts/quests.gd").new();game.quests.state={"delivery":"on","hat":"done"};game.quests.carrier_seat={"delivery":1};game.add_child(game.quests);game.quests.set_process(false)
	game.quests.rocco_job=load("res://scripts/rocco_bell_quest.gd").new();game.quests.rocco_job.stage=2;game.quests.rocco_job.carrier_seat=1;game.quests.add_child(game.quests.rocco_job)
	game.exploration_map=load("res://scripts/exploration_map.gd").new();game.exploration_map.restore(["lantern_town","west_pass","jade_valley","cloud_dock","summit_camp","lantern_pass","wind_bell","frost_spires","monastery"]);game.exploration_map._markers[1]="jade_valley"
	var state=root.get_node("Game");state.gold=32;state.honey=7
	var m=load("res://scripts/pause_menu.gd").new().setup(game);m.name="PreviewPause";root.add_child(m);m.open(1)

	Characters.set_slug(false);m._show("chars");await settle(m)
	check(m.roster_cards.cards.size()==12 and m.pick_button.disabled,"starter count / own hero disabled")
	Characters.set_slug(true)
	for dim in [Vector2i(1280,720),Vector2i(420,700),Vector2i(640,360),Vector2i(403,403)]:
		root.size=dim;await settle(m)
		var expect:=13 if dim.x==1280 else (3 if dim.x==420 else 4)
		for who in ["Walter","Belton","Casey","Super Slug","Cheeks"]:
			var idx:=Characters.ALL.find(Characters.named(who))
			m._char(idx,1);await settle(m)
			check(visible_count(m)==expect and m.roster_cards.cards[idx].visible and m.char_name_label.text==who and not m.pick_button.disabled,"imported selected %s / %s strip"%[who,dim])
			var fit:Rect2=m.fit_rect.grow(1.)
			for c in [m.char_name_label,m.char_info,m.roster_hint,m.pick_button,m.char_back]:
				check(fit.encloses(c.get_global_rect()),"inside owning seat %s %s %s"%[who,dim,c.name])
			var preview=m.turntable.get_child(0)
			var want:String=m._preview_path(Characters.named(who))
			check(who=="Super Slug" and preview.has_method("pose") or preview.scene_file_path==want,"true playable model "+who)
			check(m.root_box.scale.x*20.>=12.0,"readable 20pt info %s scale %.3f"%[dim,m.root_box.scale.x])
			if who=="Super Slug":
				check(not m.char_info.text.contains("pending") and m.char_info.text.contains("Fly"),"authentic Slug move text")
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
		# Card's real pressed callback uses its original sparse index.
		var old:int=m.char_i
		var next:=old-1
		var position:Vector2=m.roster_cards.cards[next].get_global_rect().get_center()
		var mouse:=InputEventMouseButton.new();mouse.position=position;mouse.global_position=position;mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
		root.push_input(mouse,true);mouse.pressed=false;root.push_input(mouse,true)
		await settle(m)
		check(m.char_i==next,"visible card click browses original index")
	# Same exact UI code, real input events and separate P1/P2/P5 menuboxes.
	root.size=Vector2i(1280,720)
	var menus: Array=[m]
	game.menus[1]=m;game.pause=m
	for slot in [2,3,4,5]:
		var seat:=Seat.new();seat.slot=slot;seat.device=slot-1
		seat.pet=load("res://scripts/pet.gd").new();seat.pet.char_name=Characters.ALL[slot-1].name;seat.pet.controlled=true;game.players.append(seat)
		seat.view=Control.new();seat.view.position=Vector2(640 if slot%2==0 else 0,0 if slot<=2 else 360);seat.view.size=Vector2(640,360) if slot!=5 else Vector2(403.2,403.2);root.add_child(seat.view)
		if slot in [2,5]:
			var other=load("res://scripts/pause_menu.gd").new().setup(game);root.add_child(other);other.open(slot);other._show("chars");game.menus[slot]=other;menus.append(other)
	pl.view=Control.new();pl.view.size=Vector2(640,360);root.add_child(pl.view)
	for menu in menus:await settle(menu)
	var p2=menus[1];var p5=menus[2];var one:int=m.char_i;var five:int=p5.char_i;var two:int=p2.char_i
	check(p5.fit_rect.size.is_equal_approx(Vector2(403.2,403.2)) and p5.fit_rect.grow(1.).encloses(p5.pick_button.get_global_rect()) and p5.fit_rect.grow(1.).encloses(p5.char_back.get_global_rect()),"actual fifth-seat rectangle and controls contained")
	check(p5.root_box.scale.x*20.>=12.0,"fifth-seat readable info")
	tap(p2,1,JOY_BUTTON_DPAD_RIGHT)
	check(p2.char_i==posmod(two+1,13) and m.char_i==one and p5.char_i==five,"P2 dpad only moves its roster")
	p2._char(0,1);await settle(p2)
	check(not p2.pick_button.disabled and p2.char_taken.text.begins_with("Also"),"offline same character remains allowed")
	tap(p2,1,JOY_BUTTON_A);await process_frame
	check(game.player(2).pet.char_name==game.player(1).pet.char_name,"P2 selection only changes own seat")
	p5._char(12,1);await settle(p5)
	check(p5.roster_cards.cards[12].visible and not p5.pick_button.disabled,"P5 can browse to and select earned slug")
	Characters.set_slug(false);p5._char(0,1);await settle(p5)
	check(p5.roster_cards.cards.size()==12,"unearned slug excluded")
	game.net=MockNet.new();game.net.mode=1
	p5._char(0,1);await settle(p5)
	check(p5.pick_button.disabled and p5.char_taken.text.begins_with("Taken"),"LAN duplicate blocked")
	game.net.mode=0
	tap(p5,4,JOY_BUTTON_B);await process_frame
	check(p5.page!="chars" and m.page=="chars","P5 back does not close P1")
	for seat in game.players:
		if is_instance_valid(seat.pet):seat.pet.free()
		if is_instance_valid(seat.view):seat.view.queue_free()
	for menu in menus:menu.queue_free()
	game.queue_free();await process_frame
	print("ROSTER_SCOPE_FINISH ",good," failures ",bad)
	quit(1 if bad else 0)
