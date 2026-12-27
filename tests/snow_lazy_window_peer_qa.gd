extends SceneTree
## Two genuine ENet peers and independent actual terrain/house/cave source owners.
## Ordinary guest NetCoop._snapshot and real Pet pose path; no production wire/gate change.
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
class Level extends Node3D:
	var high:Node3D
	var campfires:Array=[]
	var mine
class Seat:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var vp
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
class FolkRows:
	extends Node
	var all:Array=[]
	var main
	func set_played(_n,_v):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var larry
	var players:Array=[]
	var extra_pets:Array=[]
	var world_stream_host
	var state:=1
	var guest:=false
	var level:=Level.new()
	var guest_start:=Vector3.ZERO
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
	func ferry_input_blocked(slot):return fare_gate!=null and fare_gate.blocks(slot)
	func ferry_wire_offer(p):return fare_gate.wire_offer(p) if fare_gate else []
	func ferry_receive_offer(row):
		if fare_gate!=null:fare_gate.apply_wire(row)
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
		var def=load("res://scripts/characters.gd").named(n)
		p.setup(def,"p1_");add_child(p);p.global_position=at;p.controlled=true;p.frozen=false;p.set_physics_process(false)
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
		guest=true
		var pl=player(1);var old=pl.pet
		var next=puppet_pet(n)
		if old!=next and not extra_pets.has(old):extra_pets.append(old)
		extra_pets.erase(next);pl.pet=next;pl.pet.global_position=guest_start
		for p in all_pets():p.puppet=true;p.set_physics_process(false)
		pl.pet.net_pos=Vector3.INF
		if pl.cam is Node3D and pl.cam.has_method("snap"):pl.cam.follow(pl.pet);pl.cam.snap()
	func stop_being_guest():guest=false;player(1).pet.puppet=false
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


func run():
	role="guest";sync_dir=OS.get_environment("SNOW_SYNC")
	root.get_node("Game").reset()
	board=Board.new();board.name="Main";root.add_child(board);board.add_child(board.level);board.join(1);board.larry=board.stiffles
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net);net.set_process(false)
	check(await wait_for(func():return exists("host_ready"),180.),"actual native owner host ready")
	check(net.join("127.0.0.1") and await wait_for(func():return net.is_guest(),60.),"genuine independent NetCoop peer welcomed")
	mark("guest_ready")
	check(await wait_for(func():return exists("done"),180.),"host native support and encounter checked")
	net.stop();await process_frame
	check(net.mode==net.Mode.OFF,"genuine remote disconnect")
	mark("guest_done")
	board.queue_free();await process_frame
	print("SNOW WIRE PEER QA ",checks-failed,"/",checks)
	quit(int(failed>0))
