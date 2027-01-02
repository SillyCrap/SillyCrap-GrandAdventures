extends SceneTree
## Scoped native Campfire/Bear interaction on original authored site coordinates;
## flat public support fixture, not a whole-world traversal proof.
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
	checks+=1;fails+=int(not ok);print("OPENING ESCORT BEAR ","PASS " if ok else "FAIL ",label)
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
	var g=root.get_node("Game")
	var held_ids:Array=["jade_valley","honey_bog","bee_cave"]
	for row in ROUTES.SITES:
		if row[3] in held_ids:support(row[1]+Vector3.DOWN*.5,Vector3(39.,1.,39.))
	await ROUTES.install(board.level,held_ids+["stump_home","east_terraces"])
	await frames(10)
	var home=d._fire_for("stump_home")
	var jade=d._fire_for("jade_valley")
	var east=d._fire_for("east_terraces")
	if home==null or jade==null or east==null:quit(2);return
	var original_position:Vector3=bear.global_position
	for stage in ["initial_ambush","meet_queen","meet_mayor","walk_to_cave","cave_reveal"]:
		g.opening_chapter.restore({"version":1,"stage":stage,"route_leg":0})
		for id in held_ids:
			d.restore({})
			var fire=d._fire_for(id)
			if fire==null:check(false,"missing original registered "+id);continue
			await approach(p,fire)
			await frames(20)
			check(d.site.is_empty() and d.pending.is_empty() and d.queued.is_empty() and not fire.lit and not d.receipts.has(id),stage+" real approach holds "+id+" without new reward or pending challenge")
			check(not d._start(id,fire.global_position,p),stage+" direct start cannot bypass "+id)
		check(not d._opening_reserved("east_terraces") and not d._opening_reserved("stump_home"),stage+" unrelated checkpoints unchanged")
	# A pre-fix saved pending fight is not cleared or minted, and does not
	# chase the player during the opening. It is eligible again afterwards.
	g.opening_chapter.restore({"version":1,"stage":"meet_mayor","route_leg":0})
	d.restore({"pending":["jade_valley"],"retry_slot":1,"proposed_slots":[1]})
	await approach(p,jade);await frames(20)
	check(d.pending.has("jade_valley") and d.site.is_empty() and d.queued.is_empty() and not d.receipts.has("jade_valley"),"historical pending Jade challenge retained without starting")
	check(d.required_ids().has("jade_valley") and d.required_ids().has("honey_bog") and d.required_ids().has("bee_cave") and d.required_ids().size()==57,"all original public reward requirements retained")
	# Test fixture enters saved completed stage; production stage still comes
	# only from real story completion, not from the checkpoint director.
	g.opening_chapter.restore({"version":1,"stage":"opening_complete","route_leg":0})
	d.restore({})
	await approach(p,jade)
	for i in 150:
		if d.landed:break
		await physics_frame
	check(d.site=="jade_valley" and d.landed and d.hp==d.HITS and d.pending.has("jade_valley"),"completed opening restores full-health native Jade Bear after real approach")
	if d.landed:
		for i in d.HITS:
			p.global_position=bear.global_position+Vector3(0,0,2.05);p.velocity=Vector3.ZERO
			bear.get_hit(Vector3.FORWARD,1.4,p);await frames(41)
	check(d.receipts.has("jade_valley") and d.receipts.size()==1 and jade.lit,"native full five-hit victory still lights and earns only original Jade reward")
	d.restore({})
	g.opening_chapter.restore(null)
	await approach(p,jade)
	for i in 150:
		if d.landed:break
		await physics_frame
	check(d.site=="jade_valley" and d.landed and d.hp==d.HITS,"legacy unenrolled save keeps original public challenge")
	print("OPENING ESCORT BEAR QA ",checks-fails,"/",checks)
	board.queue_free();await process_frame;quit(int(fails>0))
