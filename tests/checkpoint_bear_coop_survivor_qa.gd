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
	powers=load("res://scripts/powers.gd")
	make_board();await ticks(4)
	var d=board.story.checkpoint_bear
	var g=root.get_node("Game")
	var p1=board.player(1).pet
	var seat=board.join(2,101)
	var p2=seat.pet
	var prior:Vector3=board.level.campfires[1].checkpoint_position()
	g.set_checkpoint(prior,2)
	p2.forced={"move":Vector3(0,0,0)}
	await ticks(35)
	p2.forced={"move":Vector3.RIGHT*.65}
	for i in 180:
		remote_step(p2);await physics_frame
		if d.site=="east_terraces":break
	check(d.site=="east_terraces" and g.checkpoint_for(2).is_equal_approx(prior),"P2 new kettle proposes without save")
	if d.site.is_empty():quit(1);return
	p2.forced={"move":Vector3.ZERO}
	check(await wait_for(func():return d.landed),"real Bear landed")
	var bear=board.story.bear
	p1.global_position=Vector3(0,.04,12.)
	for i in 780:
		if p2.death_active:break
		p2.global_position=bear.global_position+Vector3(0,0,2.05)
		p2.velocity=Vector3.ZERO
		await physics_frame
	check(p2.death_active,"actual third Bear strike kills P2")
	await ticks(15)
	check(d.site=="east_terraces" and not d.retrying and d.retry_slot==0 and not d.receipts.has("east_terraces"),"surviving P1 keeps current fight, no reset")
	p1.global_position=Vector3(80,.04,8.)
	await ticks(4)
	check(d.site.is_empty() and d.retry_slot==2 and d.pending.has("east_terraces"),"after survivor moves away retry belongs to actual defeated P2")
	for i in 250:
		if p2.death_active:p2._death_step(1./60.)
		await physics_frame
		if d.retrying and d.landed:break
	check(not p2.death_active and d.site=="east_terraces" and d.retrying and d.hp==d.HITS and d.anchor.distance_to(prior)<1.0 and g.checkpoint_for(2).is_equal_approx(prior),"actual P2 respawn, authentic Bear full-HP retry at P2 prior kettle, no false reward")
	print("CHECKPOINT BEAR TWO LOCAL SEATS ",checks," checks ",failed," failures")
	quit(1 if failed else 0)
