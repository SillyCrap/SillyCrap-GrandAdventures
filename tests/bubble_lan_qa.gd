extends SceneTree
## Native real ENet peers, actual Campfire/rigged Pets/Bubble Garden and PetCamera.
var role:String
var sync_dir:String
var board
var net
var checks:=0
var failed:=0
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.
class Level:
	var high:Node3D
	var campfires:Array=[]
	var mine
class Seat:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
	var hold:=0.
	var device:=-1
	var map_notice:=Label.new()
	var route_hint:=Label.new()
class Cam:
	var yaw:=0.
	var pending_drag:=Vector2.ZERO
	var menu_input_blocked:=false
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class SlugModel:
	extends Node3D
	var swig:=0.
	func pose(_a,_b,_c,_d):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:=Level.new()
	var exploration_map
	var hud
	var touch
	var weather
	var folk
	var bubble_world
	var notice:=""
	func _show_local_notice(_pl,text):notice=text
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	var fare_gate
	func _refresh_menu_pause():
		for seat in players:
			seat.pet.menu_input_blocked=ferry_input_blocked(seat.slot)
	func ferry_input_blocked(slot):return fare_gate and fare_gate.blocks(slot)
	func ferry_wire_offer(_p):return []
	func ferry_receive_offer(_row):pass
	func ferry_remote_reply(p,id,accept):return fare_gate.reply_remote(p,id,accept)
	func consume_menu_back(_slot):pass
	func _flash(_s):pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,at:Vector3):
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").named(n),"p1_")
		p.controlled=true
		add_child(p);p.global_position=at;p.set_physics_process(false)
		p.checkpoint_contact.connect(bubble_world.contact.bind(p))
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Larry",Vector3(4.,.1,0.))
		s.pet.prefix="p%d_"%slot;s.cam=load("res://scripts/pet_camera.gd").new().setup(s.pet,"p%d_"%slot);add_child(s.cam);s.cam.set_process(false);s.cam.set_physics_process(false)
		add_child(s.view);s.view.size=Vector2(640,400);s.view.add_child(s.map_notice);s.view.add_child(s.route_hint);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		bubble_world.release(s);players.erase(s);s.pet.queue_free();s.view.queue_free();s.cam.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(4.,.1,0.));extra_pets.append(p);return p
	func become_guest(n):
		guest=true
		var seat=player(1)
		var old=seat.pet
		old.controlled=false;old.puppet=true
		var p=puppet_pet(n)
		p.puppet=true;p.controlled=true
		seat.pet=p;seat.cam.follow(p)
		if old!=p:extra_pets.append(old)
		for pet in all_pets():pet.puppet=true;pet.set_physics_process(true)
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func make_board():
	board=Board.new();board.name="Board";root.add_child(board)
	var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground";var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(80.,2.,110.);shape.shape=box;ground.add_child(shape)
	ground.position=Vector3(0.,-1.,0.);land.add_child(ground)
	board.bubble_world=load("res://scripts/bubble_world.gd").new();board.add_child(board.bubble_world);board.bubble_world.setup(board)
	var fire=load("res://scripts/props/campfire.gd").new().build(Vector3.ZERO)
	land.add_child(fire);board.level.campfires.append(fire)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)



func press_action()->void:
	Input.action_press("p1_action");await create_timer(.13).timeout;Input.action_release("p1_action")
	await create_timer(.16).timeout

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	root.get_node("Game").reset();make_board();await physics_frame
	var world=board.bubble_world
	var game=root.get_node("Game")
	if role=="host":
		check(world.DURATION==120.,"latest owner two-minute duration")
		check(net.host(),"native ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"actual remote host seat connected")
		var p=board.player(2).pet
		var p1=board.player(1).pet
		var fire=board.level.campfires[0]
		p.global_position=Vector3(.95,.03,0);p.facing=Vector3.LEFT;p.velocity=Vector3.ZERO
		p.set_physics_process(true)
		check(await wait_for(func():return p.is_on_floor()),"remote real Pet grounded at physical checkpoint bowl")
		var p1_origin:Vector3=p1.global_position
		var cp1:Vector3=game.checkpoint_for(1)
		var cp2:Vector3=game.checkpoint_for(2)
		mark("at_fire")
		check(await wait_for(func():return world.armed.get(2)==fire),"first real action over ENet strikes authored bowl")
		check(world.visits.is_empty() and not p.bubble_visit,"one physical hit only arms")
		check(await wait_for(func():return world.visits.has(p)),"second fresh action actually admits remote Pet")
		var visit:Dictionary=world.visits[p]
		var origin:Vector3=visit.origin
		var face:Vector3=visit.facing
		check(visit.seat.remote and visit.timer==null and visit.veil==null and not world.visits.has(p1) and p1.global_position==p1_origin,"only visitor moves; no hidden host remote clock")
		check(origin.distance_to(Vector3(.95,.03,0))<.15 and p.global_position.distance_to(world.CENTER)<10. and visit.remaining>119.,"exact previsit position saved and 120-second start")
		check(await wait_for(func():return exists("entry_seen")),"guest confirms authentic garden and camera lease")
		check(await wait_for(func():return visit.bounces>=1),"real host Pet falls and rebounds on original pillow")
		p.set_physics_process(false)
		var arena=world.garden
		var orb=arena.orbs[1]
		p.global_position=orb.global_position-Vector3.UP*.6;p.velocity=Vector3.ZERO
		var pops:int=visit.pops
		world.fly(p,{"move":Vector3.ZERO,"jump":false,"action":false},1./60.)
		check(visit.pops>pops and not orb.visible and p.velocity.y>10.,"actual authority pop contact launches visitor")
		mark("popped")
		check(await wait_for(func():return exists("pop_seen")),"guest receives original orb pop visual and score")
		# Staggered second own local seat; one shared actual garden, independent timer.
		world.enter(board.player(1))
		check(world.visits.has(p1) and world.garden==arena and world.visits[p1].remaining==120.,"local second visit reuses one garden and independent clock")
		var before:float=visit.remaining
		var ctrl={"move":Vector3.ZERO,"jump":false,"action":false}
		var frames:=0
		while world.visits.has(p) and frames<7202:
			world.fly(p,ctrl,1./60.);frames+=1
			if frames%300==0:await process_frame
		check(absf(float(frames)/60.-before)<.03 and not world.visits.has(p) and world.visits.has(p1),"host exactly expires remote clock while local remains")
		check(p.global_position.distance_to(origin)<.01 and p.facing.is_equal_approx(face) and game.checkpoint_for(2).is_equal_approx(cp2) and game.checkpoint_for(1).is_equal_approx(cp1),"exact original return and checkpoints unchanged")
		check(await wait_for(func():return exists("returned")),"guest confirms exact return and freed visual lease")
		# A fresh visit then actual client disconnect exercises host player leave.
		p.set_physics_process(false);p.global_position=origin;p.facing=face
		world.contact(true,p);world.contact(true,p)
		check(world.visits.has(p),"fresh same checkpoint strikes can reenter after expiry")
		mark("disconnect_visit")
		check(await wait_for(func():return board.player(2)==null),"guest disconnect frees its seat")
		check(not world.visits.has(p) and world.visits.has(p1) and world.garden==arena,"disconnect releases only guest visit and preserves other owner")
		world.release(board.player(1))
		check(world.visits.is_empty() and world.garden==null and p1.global_position==p1_origin,"last release frees arena and restores local position")
	else:
		check(await wait_for(func():return exists("server")),"server ready")
		check(net.join("127.0.0.1"),"native ENet guest")
		check(await wait_for(func():return net.is_guest() and exists("at_fire")),"actual numbered seat ready")
		var p=board.player(1).pet
		check(world.garden==null and not p.bubble_visit,"mountain guest no sky allocation")
		await press_action()
		check(await wait_for(func():return board.notice=="One more hit for Bubble World!"),"first-hit notice only returns to actual guest")
		check(world.garden==null and world.guest_visit.is_empty(),"one hit cannot create guest lease")
		await press_action()
		check(await wait_for(func():return not world.guest_visit.is_empty()),"reliable host entry installs guest visual lease")
		var view=world.guest_visit
		var origin:Vector3=view.origin
		var arena=world.garden
		check(p.puppet and p.bubble_visit==world and world.visits.is_empty() and arena.replica,"guest is visual-only; no local authoritative visit")
		check(arena.orbs.size()==42 and arena.pillows.size()==15 and arena.pearl_shapes.size()==110 and view.timer.get_parent()==board.player(1).view and view.timer.text.contains("2:00"),"actual original full sky and private clock")
		check(board.player(1).cam.global_position.distance_to(p.global_position)<5. and absf(board.player(1).cam.pitch+.28)<.01,"actual camera snap at guest sky")
		var counts:int=view.pops
		var no_contact:Vector3=arena.pop_near(arena.orbs[0].position)
		check(not no_contact.is_finite() and view.pops==counts and world.host_visit(1).is_empty(),"client cannot mint pop or authoritative state")
		mark("entry_seen")
		check(await wait_for(func():return exists("popped") and not arena.orbs[1].visible and view.pops>counts),"host physical pop and points replicated into actual garden")
		mark("pop_seen")
		check(await wait_for(func():return world.guest_visit.is_empty()),"only reliable host expiry ends local lease")
		check(p.bubble_visit==null and world.garden==null and p.global_position.distance_to(origin)<.1,"guest exact return and no orphan arena or physics")
		mark("returned")
		check(await wait_for(func():return exists("disconnect_visit") and not world.guest_visit.is_empty()),"second genuine host-issued lease")
		net.stop()
		check(world.guest_visit.is_empty() and world.garden==null and not p.bubble_visit,"disconnect clears private scene and camera flag")
		print("BUBBLE LAN SUMMARY guest ",checks-failed,"/",checks);quit(1 if failed else 0);return
	net.stop();print("BUBBLE LAN SUMMARY host ",checks-failed,"/",checks);quit(1 if failed else 0)
