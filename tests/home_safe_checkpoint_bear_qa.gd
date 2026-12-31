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
	# Actual restored retry after a prior genuine defeat. The safe seat
	# respawn is the original surveyed home pad, not a fake Bear arena.
	d.restore({"pending":["east_terraces"],"retry_slot":1,"proposed_slots":[1]})
	p.global_position=g.checkpoint_spawn_for(1);p.velocity=Vector3.ZERO
	await frames(12)
	check(d.retry_slot==0 and d.site.is_empty() and d.queued.is_empty() and d.pending.has("east_terraces") and bear.home==bear_origin,"recovered home seat retains unresolved public reward without pursuing Bear")
	await approach(p,fire)
	for _i in 150:
		if d.landed:break
		await physics_frame
	check(d.site=="east_terraces" and d.landed and not d.retrying and d.hp==d.HITS,"genuine return to original public challenge restarts full-health normal Bear")
	if d.landed:
		for _i in d.HITS:
			p.global_position=bear.global_position+Vector3(0,0,2.05);p.velocity=Vector3.ZERO
			bear.get_hit(Vector3.FORWARD,1.4,p)
			await frames(41)
		check(d.receipts.has("east_terraces") and d.receipts.size()==1 and not d.has_pending(),"normal real five-hit Bear victory gives original single public receipt")
		if d.receipts.has("east_terraces"):check(fire.lit and g.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()),"public victory lights and saves the actual proposed kettle")
		else:check(false,"public victory saved checkpoint")
	d.restore({"rewarded":rewards})
	g.restore_finite_pot_receipts(g.finite_pot_ids())
	check(d.all_rewarded() and board.story.honey_gate_unlocked() and d.receipts.size()+g.finite_pot_receipts_to_save().size()==86,"all 57 valid Bear plus all 29 ordinary receipts open final gate, no ghost home receipt")
	g.restore_finite_pot_receipts([])
	d.restore({})
	check(not d._landing(Vector3(500,6,500),p,"east_terraces").is_finite(),"no native floor means no fabricated Bear landing")
	# CharacterBody floor state is stale at relocation before the next
	# physics step; a starved/frozen landing must remain invulnerable and
	# return to its original owner rather than hang above the scenery.
	p.global_position=fire.global_position+Vector3(0,.06,3.5)
	await frames(10)
	d.pending["east_terraces"]=true
	var started:bool=d._start("east_terraces",fire.global_position,p)
	bear.set_physics_process(false)
	if started:d.tick(.016)
	check(started and not d.landed,"stale prior floor flag cannot activate a midair arrival")
	if started:d.tick(3.05)
	check(d.site.is_empty() and d.pending.has("east_terraces") and bear.home==bear_origin,"unsupported delayed arrival retires peacefully without minting reward")
	bear.set_physics_process(true)
	print("SAFE HOME BEAR QA ",checks-fails,"/",checks)
	board.queue_free();await process_frame;quit(int(fails>0))
