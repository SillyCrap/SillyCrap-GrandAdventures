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
	var hold:=0.
	var device:=-1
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
	func ferry_wire_offer(p):return fare_gate.wire_offer(p)
	func ferry_receive_offer(row):fare_gate.apply_wire(row)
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
		add_child(s.view);s.view.size=Vector2(640,400);add_child(s.tag);players.append(s)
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
	board.fare_gate=load("res://scripts/ferry_fare_gate.gd").new().setup(board);board.add_child(board.fare_gate)

class Fare extends Node:
	var pet
	var id:="board:port:2:7"
	var accepts:=0
	var declines:=0
	func fare_offer_id(p):return id if p==pet else ""
	func fare_cost():return 6
	func accept_fare(p):
		if p!=pet or id.is_empty():return false
		accepts+=1;id="";return true
	func decline_fare(p):
		if p!=pet or id.is_empty():return false
		declines+=1;id="";return true
func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	root.get_node("Game").reset();make_board();await physics_frame
	if role=="host":
		check(net.host(),"native ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"authoritative remote seat connected")
		var p=board.player(2).pet
		var fare:=Fare.new();fare.pet=p;board.add_child(fare)
		root.get_node("Game").restore_wallets({"1":{"gold":12,"honey":0},"2":{"gold":8,"honey":0}})
		check(board.fare_gate.offer(fare,p),"host opens remote seat record")
		check(board.fare_gate.wire_offer(board.player(1).pet).is_empty(),"host P1 cannot see remote offer")
		check(await wait_for(func():return exists("badnonce")),"guest attempted wrong token")
		check(fare.accepts==0 and fare.id!="","stale token rejected")
		check(await wait_for(func():return exists("guarded")),"guest exercised modal action")
		check(not p.forced.get("action",false) and not p.forced.get("jump",false),"host receives neutral modal gameplay")
		mark("allow")
		check(await wait_for(func():return fare.accepts==1),"host receives actual guest selection once")
		check(await wait_for(func():return exists("closed")),"guest waits for authority before closing")
		check(fare.accepts==1 and fare.declines==0 and root.get_node("Game").gold_for(2)==8,"UI never touches host wallet or repeats acceptance")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"server ready")
		check(net.join("127.0.0.1"),"real loopback join")
		check(await wait_for(func():return net.is_guest() and board.fare_gate.offers.has(1)),"guest receives seat-private centered popup")
		var row:Dictionary=board.fare_gate.offers[1]
		check(row.panel.balance.text=="Your gold: 8" and not row.panel.selection,"real host wallet and default decline")
		net.reply_ferry_fare("stale:9",true);await create_timer(.25).timeout;mark("badnonce")
		Input.action_press("p1_action");await create_timer(.22).timeout;Input.action_release("p1_action");mark("guarded")
		check(await wait_for(func():return exists("allow")),"host checked neutral")
		Input.action_press("p1_left");await create_timer(.12).timeout;Input.action_release("p1_left")
		check(row.panel.selection,"guest actual input picks Accept")
		Input.action_press("p1_jump");await create_timer(.12).timeout;Input.action_release("p1_jump")
		check(await wait_for(func():return not board.fare_gate.offers.has(1)),"reliable host answer clears popup");mark("closed")
		check(await wait_for(func():return exists("done")),"host finished")
	net.stop();print("FARE LAN SUMMARY ",checks-failed,"/",checks);quit(0 if failed==0 else 1)
