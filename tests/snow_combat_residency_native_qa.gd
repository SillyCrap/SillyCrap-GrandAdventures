extends SceneTree
## Two real ENet peers with production NetCoop, director, enemy models and
## Pet damage entry; isolated surveyed flat floor instead of two full mountains.
const EAST="snow_east_approach"
var role: String
var sync_dir: String
var board
var net
var director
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
class Cam:
	var yaw:=0.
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
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	func _refresh_menu_pause():pass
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
		p.char_name=n;p.who="stiffles";p.kit="goat";p.controlled=true
		p.model_root=Node3D.new();p.add_child(p.model_root)
		p.model=SlugModel.new();p.model_root.add_child(p.model)
		p.col=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(.55,1.,.65)
		p.col.shape=box;p.col.position.y=.5;p.add_child(p.col)
		add_child(p);p.global_position=at;p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet("Stiffles" if slot==1 else "Larry",Vector3(100.,.025,-276.))
		s.pet.prefix="p%d_"%slot;s.cam=Cam.new()
		add_child(s.view);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(100.,.025,-276.));extra_pets.append(p);return p
	func become_guest(n):
		guest=true;player(1).pet.char_name=n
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
	ground.position=Vector3(100.,-1.,-275.);land.add_child(ground)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	director=load("res://scripts/snow_enemy_encounters.gd").new().setup(board,317,true);board.add_child(director)
	director.set_physics_process(false)

func run():
	root.get_node("Game").reset()
	make_board();await physics_frame
	var p=board.player(1).pet
	var ids=["snow_east_approach","snow_west_approach","snow_spires_approach"]
	var specs=[
		{"key":"qa_native_a","bounds":Rect2(83.,-285.,18.,18.),"center":Vector2(92.,-276.),"axis":Vector2.RIGHT,"jitter":Vector2.ZERO,"pack_count":1},
		{"key":"qa_native_b","bounds":Rect2(105.,-285.,18.,18.),"center":Vector2(114.,-276.),"axis":Vector2.RIGHT,"jitter":Vector2.ZERO,"pack_count":1},
		{"key":"qa_native_c","bounds":Rect2(124.,-285.,15.,18.),"center":Vector2(131.5,-276.),"axis":Vector2.RIGHT,"jitter":Vector2.ZERO,"pack_count":1}]
	for id in director.zones.keys():
		if not id in ids:director.zones.erase(id);director.available_stretches.erase(id)
	for i in ids.size():
		director.zones[ids[i]].stretch=specs[i]
		director.available_stretches[ids[i]]=[specs[i]]
	p.global_position=Vector3(81.,.025,-276.)
	await physics_frame;director._physics_process(1./60.)
	for i in range(1,68):
		p.global_position.x=81.+float(i)*.4
		await physics_frame;director._physics_process(1./60.)
		if director.zones[ids[0]].active and director.zones[ids[1]].active:break
	check(director.zones[ids[0]].active and director.zones[ids[1]].active,"one real local seat walks two genuine entries, two nearby packs concurrently")
	if director.pack_for(ids[0]).is_empty() or director.pack_for(ids[1]).is_empty():
		print(director.encounter_status());quit(1);return
	var a=director.pack_for(ids[0])[0]
	var b=director.pack_for(ids[1])[0]
	check(is_instance_valid(a) and is_instance_valid(b) and a!=b and not a.network_replica and not b.network_replica,"actual independent authored enemy model instances")
	check(director.zones[ids[0]].entry_rolls==1 and director.zones[ids[1]].entry_rolls==1,"each route rolls independently exactly once")
	check(director._pack_budget_full(ids[2]),"third nearby pack bounded for one player")
	var p2=board.join(2).pet
	p2.global_position=Vector3(97.,.025,-276.)
	await physics_frame;director._physics_process(1./60.)
	check(director.zones[ids[0]].occupants.has(2),"second actual local seat joins first existing pack")
	check(director.zones[ids[0]].active and director.zones[ids[1]].active,"joining another seat does not reset either pack")
	p.global_position=Vector3(138.,.025,-276.)
	await physics_frame;director._physics_process(1./60.)
	check(director.zones[ids[0]].active and is_instance_valid(a) and director.zones[ids[0]].occupants.has(2),"remaining seat keeps its pack alive while first leaves")
	p2.global_position=Vector3(137.,.025,-276.)
	await physics_frame;director._physics_process(1./60.)
	check(director.zones[ids[0]].active and is_instance_valid(a),"both players outside former boundary retain same active pack")
	p.global_position=Vector3(350.,.025,-276.)
	p2.global_position=Vector3(350.,.025,-276.)
	await physics_frame;director._physics_process(1./60.)
	check(director.zones[ids[0]].active,"true far exit receives bounded grace")
	for i in 14:director._physics_process(.1)
	check(not director.zones[ids[0]].active and is_instance_valid(a) and a.burrow_left>0.,"genuine far departure after grace triggers original harmless snow bury")
	check(root.get_node("Game").snow_zone_ready(ids[0]),"abandoned pack never awards clear")
	check(not director.zones[ids[1]].active,"distant second group independently ends when every seat leaves")
	print("SNOW COMBAT RESIDENCY NATIVE ",checks-failed,"/",checks)
	quit(1 if failed else 0)
