extends SceneTree
## Native actual home terrain and Campfire registration, real Pet/Npc, and a
## compact native static public floor fixture. No campaign-wide world build.
var WOOD:Script
var HOME:Script
var ROUTES:Script
var PRIVACY:Script
class Level extends Node3D:
	const TERRACE_TOP=0.0
	const SHELF_TOP=0.0
	var campfires:Array=[]
	var mine
	var snow_ground
class Seat extends RefCounted:
	var slot:int=1
	var pet
	var leaving:=false
	var remote:=false
class Board extends Node3D:
	var net
	var players:Array=[]
	var guest:=false
	var state:=1
	var level:Level
	var folk
	var story
	var weather
	var narrator
	var quest_compass
	var in_cutscene:=false
	var flashes:Array=[]
	func is_playing():return state==1
	func all_pets():return players.map(func(x):return x.pet)
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func _flash(s):flashes.append(s)
	func feel(_at,_amount,_range):pass
	func react(_p,_m,_c,_important:=false):pass
	func has_mirror_assignments():return false
var checks:=0
var fails:=0
var board:Board
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1;fails+=int(not ok);print("SAFE HOME BEAR ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for _i in n:await physics_frame
func support(at:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new();body.position=at
	var box:=BoxShape3D.new();box.size=size
	var c:=CollisionShape3D.new();c.shape=box;body.add_child(c);board.level.add_child(body);return body
func approach(p,fire)->void:
	p.global_position=fire.global_position+Vector3(0,.06,5.5)
	p.velocity=Vector3.ZERO
	await frames(30)
	for i in 55:
		p.global_position.z-=.075
		await physics_frame
		if fire.overlaps_body(p):
			await frames(5)
			break
func run()->void:
	var pet_script:Script=load("res://scripts/pet.gd")
	var npc_script:Script=load("res://scripts/npc.gd")
	var story_script:Script=load("res://scripts/story.gd")
	check(pet_script.can_instantiate() and npc_script.can_instantiate() and story_script.can_instantiate(),"production actor and story scripts parse with autoloads")
	if not pet_script.can_instantiate() or not npc_script.can_instantiate() or not story_script.can_instantiate():quit(2);return
	WOOD=load("res://scripts/world/stump_wood.gd")
	HOME=load("res://scripts/world/stump_home.gd")
	ROUTES=load("res://scripts/upper_route_checkpoints.gd")
	PRIVACY=load("res://scripts/world/stump_privacy.gd")
	load("res://scripts/visual/how_fine.gd").lite=true
	board=Board.new();board.name="Main";root.add_child(board)
	board.level=Level.new();board.add_child(board.level)
	# Genuine home yard grade from the original LandMaker, not a fabricated
	# floor under the private location. Public test floor is deliberately scoped.
	var wood:Node3D=WOOD.land().build();board.level.add_child(wood)
	var terrace:=Vector3(50,6.,23.25)
	var public_floor:=support(terrace+Vector3.DOWN*.5,Vector3(55,1,55))
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new()
	board.folk.main=board;board.add_child(board.folk);board.folk.set_process(false)
	var bear=board.folk._add({"name":"The Bear","role":"bear","model":"bear","height":3.0,"at":Vector3(70,6,35),"voice":"bear","vary":false,"state":"sleep"})
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.bear=bear;board.story.set_process(false)
	var d=board.story.checkpoint_bear
	var p=load("res://scripts/pet.gd").new();p.setup("stiffles","p1_");board.add_child(p);p.set_physics_process(false);p.global_position=Vector3(70,6.1,30)
	var seat:=Seat.new();seat.pet=p;board.players.append(seat)
	await ROUTES.install(board.level,["stump_home","east_terraces"])
	await frames(10)
	var home=d._fire_for("stump_home")
	var fire=d._fire_for("east_terraces")
	check(is_instance_valid(home) and is_instance_valid(fire) and home.seat_pads.size()==5 and fire.seat_pads.size()==5,"actual original home and public kettle register all five pads")
	if home==null or fire==null:quit(2);return
	var g=root.get_node("Game")
	var physical:Array=d.registered_ids();var rewards:Array=d.required_ids()
	check(physical.size()==58 and rewards.size()==57 and physical.has("stump_home") and not rewards.has("stump_home") and rewards.all(func(id):return physical.has(id)),"retain every physical site; only private home is excluded from Bear rewards")
	check(g.finite_pot_ids().size()==29 and g.finite_pot_ids().has("pot:stump_home"),"original ordinary home honey pot remains required and separate")
	d.restore({"rewarded":["stump_home","plaza_steps"],"pending":["stump_home"],"retry_slot":1,"proposed_slots":[1]})
	check(d.receipts.keys()==["plaza_steps"] and not d.has_pending() and d.retry_slot==0,"old erroneous home receipt/pending migration removes only retired fight")
	d.restore({})
	var bear_origin:Vector3=bear.home
	await approach(p,home)
	check(home.lit and g.checkpoint_for(1).is_equal_approx(home.checkpoint_position()),"actual moving Pet crosses genuine private checkpoint and lights/saves")
	check(d.site.is_empty() and d.pending.is_empty() and d.queued.is_empty() and d.receipts.is_empty() and bear.home==bear_origin,"home contact cannot propose, relocate or reward Bear")
	check(not d._landing(home.global_position,p,"stump_home").is_finite() and not d._start("east_terraces",home.global_position,p),"direct and forged public-id private landing refused")
	await approach(p,fire)
	for _i in 150:
		if d.landed:break
		await physics_frame
	var floor:Dictionary=d._floor(bear.global_position,.24)
	check(d.site=="east_terraces" and d.landed and bear.is_on_floor() and floor.get("collider")==public_floor and absf(bear.global_position.y-floor.get("position",Vector3.INF).y)<.18,"real normal Bear completes public native gravity landing on actual static support")
	check(d.pending.has("east_terraces") and not fire.lit and g.checkpoint_for(1).is_equal_approx(home.checkpoint_position()),"valid first battle remains unresolved and prior peaceful checkpoint is saved")
	# A genuine held arrival is overlapped before controlling again, just like a ferry.
	d.restore({})
	p.global_position=fire.global_position+Vector3(0,.06,4.5);p.frozen=true;p.velocity=Vector3.ZERO
	await frames(30)
	for i in 35:
		p.global_position.z-=.075
		await physics_frame
		if fire.overlaps_body(p):break
	await frames(5)
	check(fire.overlaps_body(p) and fire._checkpoint_pending.has(p),"actual Area entry while control is unavailable is recorded")
	p.frozen=false
	await frames(30)
	check(fire._checkpoint_pending.has(p) and d.site.is_empty() and d.pending.is_empty(),"stationary released seat does not create phantom public fight")
	for i in 30:
		p.global_position.x-=.015
		await physics_frame
	await frames(150)
	check(fire.overlaps_body(p) and d.site=="east_terraces" and d.landed,"genuine in-trigger movement after control restored starts original public encounter")
	# No static teleport may become a new proposal, even after physics settles.
	d.restore({})
	p.global_position=fire.global_position+Vector3(0,.06,5.5)
	await frames(40)
	p.global_position=fire.global_position+Vector3(0,.06,0.5)
	await frames(40)
	check(fire.overlaps_body(p) and d.site.is_empty() and d.pending.is_empty() and not fire._checkpoint_pending.has(p),"direct stationary teleport remains rejected")
	# An interrupted transit entry cancels immediately on physical exit.
	p.global_position=fire.global_position+Vector3(0,.06,4.5);p.frozen=true
	await frames(30)
	for i in 35:
		p.global_position.z-=.075
		await physics_frame
		if fire.overlaps_body(p):break
	await frames(3)
	check(fire._checkpoint_pending.has(p),"second held entry queues")
	p.frozen=false
	for i in 12:
		p.global_position.z+=.15
		await physics_frame
	await frames(30)
	check(not fire.overlaps_body(p) and not fire._checkpoint_pending.has(p) and d.pending.is_empty(),"voluntary exit cancels deferred entry before movement is genuine")
	await approach(p,fire)
	for i in 150:
		if d.landed:break
		await physics_frame
	check(d.site=="east_terraces" and d.landed and d.receipts.is_empty() and not fire.lit,"ordinary actual reentry starts unchanged unresolved Bear without a reward")
	print("TRANSIT QA ",checks-fails,"/",checks)
	board.queue_free();await process_frame;quit(int(fails>0))
