extends SceneTree
## Two native ENet processes, actual source terrain pair and real authored cold house.
## No production LAN stream admission granted.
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
		guest=true;player(1).pet.char_name=n;player(1).pet.puppet=true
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
var host
var seats
var lease
var lower_at:Vector3
var upper_at:Vector3
var upper_key:Vector3i
func make_board():
	board=Board.new();board.name="Board";root.add_child(board);board.add_child(board.level)
	board.join(1);board.larry=board.stiffles
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net);net.set_process(false);net.set_physics_process(false)
	seats=load("res://scripts/world/lan_stream_seats.gd")
func sources()->bool:
	var draft_dir:String=OS.get_environment("LAN_STREAM_DRAFTS")
	var r=load(draft_dir.path_join("world_stream_checkpoint_registry.draft.res"));var reg:Dictionary=r.get_meta("checkpoint_registry_v1")
	var game=root.get_node("Game")
	var low_key:Vector3i;var have_low:=false;var have_high:=false
	for key:Vector3i in reg.pads:
		if not have_low and reg.owners[key][0]=="lower":low_key=key;have_low=true
		if not have_high and reg.owners[key][1]=="high":upper_key=key;have_high=true
		if have_low and have_high:break
	if not have_low or not have_high:return false
	lower_at=reg.pads[low_key][0];upper_at=reg.pads[upper_key][1]
	print("LAN STREAM original registered P1 ",lower_at," P2 ",upper_at)
	game.register_checkpoint_pads(Vector3(low_key)/10.,reg.pads[low_key]);game.register_checkpoint_pads(Vector3(upper_key)/10.,reg.pads[upper_key]);game.set_checkpoint(Vector3(low_key)/10.,1);game.set_checkpoint(Vector3(upper_key)/10.,2)
	board.player(1).pet.global_position=lower_at;board.player(1).pet.velocity=Vector3.ZERO
	host=load("res://scripts/world/world_stream_host_candidate.gd").new();host.admitted=true;board.world_stream_host=host;board.add_child(host);host.set_physics_process(false)
	for n in ["lower","high"]:
		var draft=load(draft_dir.path_join(n+"-actual-authoring.draft.res"));var plan:Dictionary=draft.get_meta("plan").duplicate(true)
		var raw=load("res://assets/land/lower_slopes.res") if n=="lower" else load(draft_dir.path_join("high-prepared-audit.prepared-draft.res"))
		if n=="lower" and plan.source_sha!=FileAccess.get_sha256("res://assets/land/lower_slopes.res"):return false
		if n=="high" and not load("res://scripts/land/high_prepared_generation.gd").verify_draft(raw):return false
		plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true;plan.auto_interest=false;plan.lead_radius=48.;plan.vertical_lead=40.
		var selected:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":lower_at,"requires_here":n=="lower"}],"pins":[],"cameras":[]}
		var provider:Node3D=raw.build_stream_candidate(plan,selected)
		if provider==null:return false
		provider.name=n;board.level.add_child(provider);host.runtimes.append(provider.get_meta("cell_stream"))
	return true
func run():
	role=OS.get_environment("LAN_STREAM_ROLE");sync_dir=OS.get_environment("LAN_STREAM_SYNC")
	root.get_node("Game").reset();make_board();await physics_frame
	if role=="host":
		check(sources(),"actual native lower and prepared-high sources with original survey plan")
		if failed:quit(2);return
		var low=host.runtimes[0];var high=host.runtimes[1]
		check(await wait_for(func():return low.initial_ready() and high.initial_ready(),25.),"initial actual local-only cells certified")
		if failed:quit(2);return
		var upper_keys:PackedStringArray=high.interested(upper_at,0.)
		check(not upper_keys.is_empty() and Array(upper_keys).any(func(k):return high.state(k)!=high.CellState.READY),"genuinely separate high checkpoint initially cold")
		check(net.host(),"real ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null and net.guests.size()==1),"actual host remote seat mapping created by ENet connect")
		if failed:quit(2);return
		var peer_id:int=net.guests.keys()[0];var seat=board.player(2);var pet:CharacterBody3D=seat.pet
		check(host._seat_for_actor(pet)==2 and host._actor_verified(pet),"remote host Pet has exact live seat identity")
		var stale=board.join(3,303);stale.pet.global_position=upper_at
		check(host._seat_for_actor(stale.pet)==0 and not host._actor_verified(stale.pet) and not seats.collect(board).points.has(upper_at),"unmapped remote seat cannot imitate authority or publish distant interest")
		board.leave(stale)
		lease=load("res://scripts/world/lan_stream_checkpoint_reservation.gd").new()
		check(not lease.reserve(host,peer_id+1,2) and not lease.reserve(host,peer_id,3),"wrong peer and different seat cannot reserve destination")
		check(lease.reserve(host,peer_id,2) and not lease.ready(host,peer_id),"exact registered cold P2 checkpoint requested but not instantly admitted")
		check(await wait_for(func():return lease.ready(host,peer_id),35.),"same registered destination becomes native floor/body ready")
		if failed:quit(2);return
		board.player(1).pet.global_position=upper_at
		check(not lease.ready(host,peer_id),"occupied exact destination stays blocked by other live seat")
		board.player(1).pet.global_position=lower_at
		check(lease.ready(host,peer_id),"same destination ready again when vacancy restored")
		pet.global_position=upper_at;pet.velocity=Vector3(2.,0.,0.)
		var union:Dictionary=seats.collect(board)
		check(union.points.has(lower_at) and union.points.has(upper_at) and union.points.has(upper_at+Vector3(8,0,0)) and union.slots.size()==2,"authoritative P1/P2 separated XYZ and 4sec prediction combined")
		var predicted_keys:PackedStringArray=high._anisotropic_interest(upper_at+Vector3(8.,0.,0.))
		var cold_keys:Array=Array(predicted_keys).filter(func(k):return high.state(k)==high.CellState.MISSING)
		host._physics_process(.16)
		check(not cold_keys.is_empty() and cold_keys.all(func(k):return high._requested.has(k) or high.state(k)!=high.CellState.MISSING),"actual host union requests missing predicted upper cells")
		# Actual authored exact LanternInn proxy, not a fabricated cube.
		var land=load("res://scripts/world/lantern_land.gd");land.old=load("res://scripts/world/lower_slopes.gd").ground_y
		var town=load("res://scripts/world/lantern_town.gd");var house_row:Array=[]
		for h in town.HOUSES:
			if h[0]=="LanternInn":house_row=h;break
		# The current source may differ from captured proxy caches. Author the
		# real current full house in isolated user data before requesting proxy.
		var authored:Node3D=town._make_house(house_row,land.ground_y);authored.free()
		var owner:Node3D=town._make_house(house_row,land.ground_y,{"runtime_admission":true,"expanded_admission":true});board.level.add_child(owner);host.building_owners.append(owner)
		check(owner.has_method("resident") and not owner.resident(),"actual authored inn cold before remote visit")
		if failed:quit(2);return
		var at:Vector3=owner.to_global(owner.get_meta("sockets").inside);pet.global_position=at
		check(not host._owners_ready(AABB(at-Vector3.ONE,Vector3.ONE*2.),pet) and owner.state()!=owner.State.PROXY,"remote P2 queues original native building, no premature admission")
		check(await wait_for(func():return owner.resident(),20.),"same original building publishes native collision")
		check(owner.resident() and PhysicsServer3D.body_get_shape_count(owner.body().get_rid())==owner._expected_shapes and owner._expected_shapes>0 and host._owners_ready(AABB(at-Vector3.ONE,Vector3.ONE*2.),pet),"remote authorized native sweep ready after exact shape publication")
		lease.release(peer_id)
		check(Array(upper_keys).all(func(k):return high.state(k)==high.CellState.READY),"cancelled reservation never evicts previously published high physical floor")
		mark("tested");check(await wait_for(func():return not net.guests.has(peer_id),15.),"actual ENet guest disconnect revokes mapping")
		check(not lease.reserve(host,peer_id,2),"stale disconnected peer cannot reserve again")
		check(Array(upper_keys).all(func(k):return high.state(k)==high.CellState.READY),"disconnect leaves exact published floor intact")
		mark("disconnected")
		check(await wait_for(func():return board.player(2)!=null and net.guests.size()==1,15.),"same numbered P2 reconnects through real ENet")
		if failed:quit(2);return
		var new_peer:int=net.guests.keys()[0]
		check(lease.reserve(host,new_peer,2) and lease.ready(host,new_peer),"reconnected P2 reuses same exact registered checkpoint and resident geometry")
		check(root.get_node("Game").checkpoint_spawn_for(2).is_equal_approx(upper_at),"seat checkpoint identity survives ENet disconnect and reconnect")
		lease.release(new_peer)
		check(await wait_for(func():return exists("guest_reconnected"),15.),"guest acknowledges real reconnect welcome before host closes")
		mark("done")
	else:
		check(await wait_for(func():return exists("server"),40.),"server ready")
		check(net.join("127.0.0.1"),"actual loopback join")
		check(await wait_for(func():return net.is_guest()),"real authenticated welcome")
		check(seats.collect(board).points.is_empty() and seats.collect(board).slots.is_empty(),"guest puppet cannot become host physical-interest authority")
		check(await wait_for(func():return exists("tested"),80.),"host actual geometry tested")
		net.stop();check(await wait_for(func():return exists("disconnected"),20.),"host verified disconnect")
		check(net.join("127.0.0.1") and await wait_for(func():return net.is_guest()),"real same numbered seat reconnect welcome")
		if not failed:mark("guest_reconnected")
		check(await wait_for(func():return exists("done"),20.),"host native reconnect checkpoint proof")
	if net.mode!=net.Mode.OFF:net.stop()
	print("LAN STREAM ",role," QA ",checks-failed,"/",checks);quit(0 if failed==0 else 1)
