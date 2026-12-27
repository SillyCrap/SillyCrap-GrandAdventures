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
	make_board();await ticks(4)
	var p=board.player(1).pet
	var q=board.join(2,101).pet
	p.set_injury_health(2,&"townfolk")
	check(p.get_injury_health(&"townfolk")==2 and p.injury_orbit_active() and not q.injury_orbit_active(),"first hit per-seat only")
	var fx=p._injury_effect
	check(fx.count==2 and fx.dolls[0].joints.size()==6 and fx.dolls[1].joints.size()==6,"each full-body original SillyPad doll consists of six distinct parts")
	var shapes_ok:=true
	for doll in fx.dolls:
		for part in doll.order:
			var j:Dictionary=doll.joints[part]
			shapes_ok=shapes_ok and is_instance_valid(j.piece) and j.material.get_shader_parameter("art") is Texture2D
	check(shapes_ok,"all 12 actual authored WebP textures loaded on billboard quads")
	var motion:Dictionary={}
	for i in 65:
		p.global_position+=Vector3(.014,0,.009)
		p.model_root.rotation.y+=.018
		await physics_frame
		for index in 2:
			for name in fx.dolls[index].joints:
				var key: String=str(index)+":"+name
				var a:float=absf(float(fx.dolls[index].joints[name].angle))
				motion[key]=maxf(float(motion.get(key,0.0)),a)
	print("ARTICULATED joint peak radians ",motion)
	check(float(motion["0:legs_front"])>.02 and float(motion["0:legs_back"])>.02 and float(motion["0:head"])>.02 and float(motion["0:bell"])>.02 and float(motion["1:scarf"])>.02 and float(motion["1:legs_front"])>.02,"actual independent spring head/legs/bell/scarf articulation over varied frames")
	var popped:=false
	for i in 200:
		await physics_frame
		if is_instance_valid(fx) and fx.droplets.multimesh.visible_instance_count>0:popped=true
		if not p.injury_orbit_active():break
	check(popped and not p.injury_orbit_active() and p.get_injury_health(&"townfolk")==2,"brief honey-pop then clean expiry while logical HP persists")
	p.set_injury_health(1,&"townfolk")
	check(p.injury_orbit_active() and p._injury_effect.count==1 and not p._injury_effect.dolls[1].visible,"second accepted hit only Stiffles")
	q.adopt_injury_health(p)
	check(not p.injury_orbit_active() and q.get_injury_health(&"townfolk")==1 and q.injury_orbit_active(),"seat swap transfers only remaining transient and logical state")
	q.set_injury_health(2,&"snow:test")
	check(q._injury_effect.count==1,"most injured currently active source wins visual")
	q.clear_injury_health(&"snow:test")
	check(q.get_injury_health(&"townfolk")==1 and not q.injury_orbit_active(),"source recovery never clears other logical injury")
	q.clear_all_injury_health()
	check(q.get_injury_health(&"townfolk")==3 and not q.injury_orbit_active(),"recovery clears all")
	p.puppet=true
	check(not p.apply_network_injury_event([4,3,2.]) and p.apply_network_injury_event([5,2,2.0]) and p.injury_orbit_active(),"bounded authority-row visual rejects invalid and accepts valid")
	var remote=p._injury_effect
	await ticks(20)
	var left:float=remote.remaining
	p.apply_network_injury_event([5,2,2.0])
	check(remote.remaining<=left,"same serial does not extend lifetime")
	await ticks(135)
	check(not p.injury_orbit_active() and p.apply_network_injury_event([5,2,2.0]) and not p.injury_orbit_active(),"expired serial cannot restart on idle sync")
	check(not p.apply_network_injury_event([4,1,2.0]) and p.apply_network_injury_event([6,1,2.0]) and p._injury_effect.count==1,"older packet rejected, next event starts correct count")
	p.apply_network_death_state(1,true)
	check(p.death_active and not p.injury_orbit_active(),"authoritative death instantly clears visual")
	print("INJURY ORBIT NATIVE ",checks," checks ",failed," failures")
	quit(1 if failed else 0)
