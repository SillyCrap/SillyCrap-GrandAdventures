extends SceneTree
## Actual grown slug and original native body-check chain
## through the original snow director. Tests late one-edge buffering using
## the existing roster evade and actual combat enrollment.
const EAST="snow_east_approach"
class Level:
	var high:Node3D
	var campfires:Array=[]
class High extends Node3D:
	func land_face_y(_x:float,_z:float)->float:return 0.
class Board extends Node3D:
	var players:Array=[]
	var guest:=false
	var net
	var folk
	var level:=Level.new()
	var exploration_map
	var in_cutscene:=false
	var state:=1
	func is_playing():return state==1
	func local_split_menu_mode():return false
	func all_pets():return players.map(func(s):return s.pet)
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func menu_for(_slot):return null
var board:Board
var director:Node3D
var total:=0
var failed:=0
var at:=Vector3(94,.02,-276.)
func _initialize():run.call_deferred()
func ck(ok:bool,label:String)->void:
	total+=1;failed+=int(not ok);print("SLUG CHAIN ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
	for i in n:await physics_frame
func make_pet(who:String,slot:=1):
	var p=load("res://scripts/pet.gd").new();var spec:Dictionary=(Characters.STARTERS+[Characters.SLUG]).filter(func(x):return x.model==who)[0];p.setup(spec,"p%d_"%slot);p.position=at
	p.forced={"move":Vector3.ZERO};board.add_child(p)
	board.players.append({"slot":slot,"pet":p,"remote":false,"leaving":false})
	p.facing=Vector3.BACK;p.model_root.rotation.y=0.
	return p
func make_enemy(p,dir:Vector3,dist:float)->Node3D:
	var a=load("res://scripts/snow_enemy.gd").new().build(director,EAST,p.global_position+dir*dist,false,1)
	director.add_child(a);a.set_physics_process(false);a.emerge_left=0.;a.mesh_root.position.y=0.
	a.collision_layer=1;a._play("idle");a.ready_at=9999.
	var g:Dictionary=director.zones[EAST]
	g.active=true;g.pack=[a];g.occupants={1:p};g.health={1:3};g.max_players=1
	g.stretch={"bounds":Rect2(83.,-287.,35.,24.),"center":Vector2(94.,-276.),"axis":Vector2.RIGHT}
	return a
func run()->void:
	board=Board.new();board.name="Main";root.add_child(board)
	var high:=High.new();board.add_child(high);board.level.high=high
	var floor:=StaticBody3D.new();floor.position=Vector3(100,-.5,-275);var c:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(75,1,110);c.shape=sh;floor.add_child(c);board.add_child(floor)
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,907,true);board.add_child(director);director.set_physics_process(false)
	var slug=make_pet("super_slug");await frames(25)
	ck(slug.is_on_floor() and is_instance_valid(slug.model.rig),"grown slug has actual native rig and ground")
	var enemy:=make_enemy(slug,Vector3(2.0,0.,.4).normalized(),2.04);await frames(3)
	slug.forced={"move":Vector3.RIGHT,"signature":true,"signature_held":true}
	await frames(9)
	ck(slug.moves.evading and slug.moves.clip.begins_with("moves/shell_bank"),"original procedural shell bank begins")
	slug.forced={"move":Vector3.ZERO,"action":true,"action_held":true,"signature_held":true}
	await frames(1)
	ck(slug.moves.buffered=="slug_check" and slug.moves.evading,"one deliberate X edge queues original body-check through bank")
	slug.forced={"move":Vector3.BACK}
	var saw:=false
	var hp:int=enemy.life
	# Stationary native enemy placed up front beside the predicted bank
	# exit, never teleported toward the strike after the encounter begins.
	for i in 45:
		await physics_frame
		if slug._snow_slug_ram_until>slug.power_t:saw=true
	print("SLUG REBOUND TRACE ",slug.global_position," enemy ",enemy.global_position," hp ",enemy.life)
	ck(saw,"original authoritative body check fired after the native bank")
	ck(slug.model.swig<=0.,"rebound does not trigger the milk special")
	ck(enemy.life==hp-1,"one native rebound contacts the stationary enemy exactly once")
	enemy.queue_free();slug.queue_free();board.players.clear();await frames(6)
	director.zones[EAST].active=false;director.zones[EAST].pack=[];director.zones[EAST].occupants={};director.zones[EAST].health={}
	var local_slug=make_pet("super_slug");await frames(25)
	local_slug.forced={"move":Vector3.RIGHT,"signature":true,"signature_held":true}
	await frames(9)
	local_slug.forced={"move":Vector3.ZERO,"action":true,"action_held":true,"signature_held":true}
	await frames(1)
	ck(local_slug.moves.buffered.is_empty(),"exploration shell bank cannot queue combat-only rebound")
	local_slug.forced={"move":Vector3.ZERO};await frames(50)
	ck(local_slug._snow_slug_ram_until<=local_slug.power_t,"no phantom combat body-check outside encounter")
	local_slug.forced={"move":Vector3.ZERO,"signature":true}
	await frames(2)
	ck(local_slug.model.swig>0.,"original stationary RB honey milk still works")
	local_slug.queue_free();board.players.clear();await frames(3)
	# Same real grown Slug + actual native enemy/contact, but direct
	# physical mapped combat button requests the original sequence.
	var direct_slug=make_pet("super_slug");await frames(25)
	direct_slug.forced={"move":Vector3.ZERO,"combat_strike":true}
	await frames(2)
	ck(not direct_slug.moves.evading and direct_slug._snow_slug_ram_until<=direct_slug.power_t,"new direct control cannot start a bank or body-check outside combat")
	var direct_enemy:=make_enemy(direct_slug,Vector3(2.0,0.,.4).normalized(),2.04);await frames(3)
	var direct_hp:int=direct_enemy.life
	direct_slug.forced={"move":Vector3.RIGHT,"combat_strike":true}
	await frames(2)
	ck(direct_slug.moves.evading and direct_slug.moves.clip.begins_with("moves/shell_bank") and direct_slug.moves.buffered=="slug_check","single dedicated input starts genuine bank and queues native body-check")
	direct_slug.forced={"move":Vector3.BACK}
	var direct_saw:=false
	for i in 60:
		await physics_frame
		if direct_slug._snow_slug_ram_until>direct_slug.power_t:direct_saw=true
	ck(direct_saw and direct_slug.model.swig<=0.,"one-button sequence fires original rebound, never milk")
	ck(direct_enemy.life==direct_hp-1,"actual one-button rebound damages actual enemy exactly once")
	direct_enemy.queue_free();direct_slug.queue_free();board.players.clear();await frames(3)
	print("SLUG CHAIN TOTAL ",total-failed,"/",total)
	quit(0 if failed==0 else 1)
