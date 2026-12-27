extends SceneTree
## Actual ENet, remote authenticated controls, physical campfire and ordinary Bear.
const ORIGIN=Vector3.ZERO
var role:String
var sync_dir:String
var board
var net
var checks:=0
var failed:=0
var specials
var powers
class Level:
	extends Node3D
	const TERRACE_TOP=0.
	const SHELF_TOP=0.
	var mine
	var snow_ground
	var campfires: Array=[]
class Seat:
	var slot:int
	var pet
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
class Cam:
	var yaw:=0.
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:Level
	var exploration_map
	var hud
	var touch
	var weather
	var folk
	var story
	var narrator
	var quest_compass
	var in_cutscene:=false
	var victories:=0
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	func _refresh_menu_pause():pass
	func _flash(_s):pass
	func react(_p,_m,_c,_important:=false):pass
	func feel(_at,_v,_r):pass
	func bear_beaten():victories+=1
	func all_pets():
		var out:=extra_pets.duplicate()
		for s in players:
			if not out.has(s.pet):out.append(s.pet)
		return out
	func player(slot:int):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,slot:int):
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").named(n),"p%d_"%slot)
		add_child(p)
		p.global_position=Vector3(-7.0,.04,.25) if n=="Cheeks" else Vector3(80.,.04,8.)
		p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Cheeks",slot)
		s.cam=Cam.new();add_child(s.view);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		if s.pet.who=="cheeks":folk.set_played("Cheeks",true)
		return s
	func leave(s):
		s.pet.controlled=false
		if s.pet.who=="cheeks":folk.set_played("Cheeks",false)
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,1)
		p.puppet=true;extra_pets.append(p)
		if n=="Cheeks":folk.set_played(n,true)
		return p
	func become_guest(n):
		guest=true
		var old=player(1).pet
		var p=puppet_pet(n)
		if p!=old:
			old.controlled=false
			extra_pets.append(old)
			player(1).pet=p
		for pet in all_pets():pet.puppet=true
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var file=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE)
	file.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=14.)->bool:
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func ticks(n:int)->void:
	for i in n:await physics_frame

func make_board():
	board=Board.new();board.name="Main";root.add_child(board);board.add_to_group("stiffles_graphics_host")
	board.level=Level.new();board.add_child(board.level)
	var ground:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(260.,2.,260.);shape.shape=box;ground.position.y=-1.;ground.add_child(shape);board.add_child(ground)
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new();board.folk.name="Folk";board.folk.main=board;board.add_child(board.folk);board.folk.set_process(false)
	var bear=board.folk._add({"name":"The Bear","role":"bear","model":"bear","height":3.0,"at":Vector3(60.,0.,0.),"voice":"bear","vary":false})
	var chick=board.folk._add({"name":"Cheeks","role":"cheeks","model":"cheeks","height":1.05,"at":Vector3(65.,0.,0.),"voice":"chick","vary":false})
	chick.set_physics_process(false)
	var fire=load("res://scripts/props/campfire.gd").new().build(Vector3.ZERO,2.6)
	fire.set_meta("checkpoint_site","east_terraces")
	fire.seat_pads=PackedVector3Array([Vector3(0,.04,2),Vector3(-1,.04,2),Vector3(1,.04,2),Vector3(-1,.04,-2),Vector3(1,.04,-2)])
	board.level.add_child(fire);board.level.campfires.append(fire)
	var old=load("res://scripts/props/campfire.gd").new().build(Vector3(-14,0,0),2.3)
	old.set_meta("checkpoint_site","lantern_town")
	old.seat_pads=PackedVector3Array([Vector3(-14,.04,2),Vector3(-15,.04,2),Vector3(-13,.04,2),Vector3(-15,.04,-2),Vector3(-13,.04,-2)])
	board.level.add_child(old);board.level.campfires.append(old)
	var next=load("res://scripts/props/campfire.gd").new().build(Vector3(12,0,0),2.3)
	next.set_meta("checkpoint_site","plaza_steps")
	next.seat_pads=PackedVector3Array([Vector3(12,.04,2),Vector3(11,.04,2),Vector3(13,.04,2),Vector3(11,.04,-2),Vector3(13,.04,-2)])
	board.level.add_child(next);board.level.campfires.append(next)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.build();board.story.set_process(false)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)

func remote_step(p):
	var inp: Dictionary=p._read_input()
	p.power_t+=1./60.
	powers.steer(p,inp,1./60.)
	var mv:Vector3=inp.get("move",Vector3.ZERO)
	p.velocity=mv*5.0+Vector3.DOWN*.25
	p.move_and_slide()


func run():
	role=OS.get_environment("BEAR_LAN_ROLE");sync_dir=OS.get_environment("BEAR_LAN_SYNC")
	powers=load("res://scripts/powers.gd")
	make_board();await ticks(4)
	var d=board.story.checkpoint_bear
	if role=="host":
		check(net.host(),"actual ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"authenticated remote seat")
		if not board.player(2):quit(1);return
		var p=board.player(2).pet
		root.get_node("Game").set_checkpoint(board.level.campfires[1].checkpoint_position(),2)
		check(await wait_for(func():return net.snow_remote_ready(2) and exists("ready")),"remote input ready")
		await ticks(35);mark("walk")
		for i in 300:
			remote_step(p);await physics_frame
			if d.site=="east_terraces":break
		check(d.site=="east_terraces","actual guest movement enters real kettle")
		check(await wait_for(func():return d.landed),"authentic Bear landed")
		mark("fight")
		var b=board.story.bear
		for n in range(1,4):
			for i in 400:
				if p.death_active or p.get_injury_health(&"checkpoint_bear")==3-n:break
				p.global_position=b.global_position+Vector3(0,0,2.05)
				p.velocity=Vector3.ZERO
				await physics_frame
			if n<3:
				check(p.get_injury_health(&"checkpoint_bear")==3-n and p.injury_orbit_active() and p._injury_effect.count==3-n,"actual Bear paw strike %d shows %d original full-body dolls"%[n,3-n])
				check(not board.player(1).pet.injury_orbit_active(),"uninjured other seat has no effect")
			else:check(p.death_active and not p.injury_orbit_active(),"actual third Bear strike ragdolls and removes orbit")
			mark("hit%d"%n)
			if n==1:
				p.global_position=Vector3(-17,.04,3.)
				p.velocity=Vector3.ZERO
				check(await wait_for(func():return exists("seen1")),"guest observed first strike")
				check(await wait_for(func():return not p.injury_orbit_active(),5.),"idle first-hit orbit expires")
				mark("expired")
				check(await wait_for(func():return exists("expired_seen")),"guest effect expires without idle replay")
			elif n==2:
				p.global_position=Vector3(-15,.04,3.)
				check(await wait_for(func():return exists("seen2")),"guest observed second strike")
			else:check(await wait_for(func():return exists("seen3")),"guest receives actual death and no orbit")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host available")
		check(net.join("127.0.0.1"),"real ENet loopback")
		check(await wait_for(func():return net.is_guest() and board.story._guest_bear_initialized),"guest authoritative projection")
		var p=board.player(1).pet
		mark("ready")
		check(await wait_for(func():return exists("walk")),"host walk ready")
		Input.action_press("p1_right")
		check(await wait_for(func():return exists("fight")),"host real fight")
		Input.action_release("p1_right")
		check(await wait_for(func():return exists("hit1") and p.injury_orbit_active() and p._injury_effect.count==2),"guest first hit shows two original dolls")
		var serial:int=p._injury_remote_serial
		check(p._injury_effect.dolls[0].joints.size()==6 and p._injury_effect.dolls[1].joints.size()==6,"both genuine modular paper dolls projected")
		mark("seen1")
		check(await wait_for(func():return exists("expired") and not p.injury_orbit_active(),6.),"guest temporary orbit expires")
		await ticks(35)
		check(not p.injury_orbit_active() and p._injury_remote_serial==serial,"idle snapshots of same event never restart it")
		mark("expired_seen")
		check(await wait_for(func():return exists("hit2") and p.injury_orbit_active() and p._injury_effect.count==1),"guest second hit only Stiffles")
		mark("seen2")
		check(await wait_for(func():return exists("hit3") and p.death_active and not p.injury_orbit_active()),"guest third hit real ragdoll no orbit")
		mark("seen3")
		check(await wait_for(func():return exists("done")),"both finish")
	print("INJURY ORBIT LAN ",role," checks=",checks," failures=",failed)
	net.stop();quit(1 if failed else 0)
