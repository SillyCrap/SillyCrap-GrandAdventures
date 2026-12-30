extends Node
## Actual two independent resident ENet peers, imported Pet rigs and native
## floor. Tests the ordinary NetCoop snapshot and real mapped guest input,
## not a complete mountain, streamed package, or physical device run.
const MOTION := preload("res://scripts/visual/lan_loop_motion.gd")
var role := ""
var sync_dir := ""
var board: Board
var net: NetCoop
var passed := 0
var failed := 0

class World extends Node3D:
	var mine

class Cam extends RefCounted:
	var yaw := 0.
	func follow(_p):pass

class Seat extends RefCounted:
	var slot := 1
	var pet: Pet
	var remote := false
	var leaving := false
	var view := Control.new()
	var cam := Cam.new()
	var tag := Label.new()

class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null

class Board extends Node3D:
	const HONEY_SWAP = Swap
	var level: World
	var net: NetCoop
	var stiffles: Pet
	var players: Array = []
	var extra_pets: Array = []
	var folk
	var hud
	var weather
	var touch
	var story
	var quests
	var exploration_map
	var bubble_world
	var dungeon_campaign: Node
	var world_stream_decision: Dictionary = {}
	var world_stream_host: Node
	var in_cutscene := false
	var guest := false
	var state := 1
	func is_playing() -> bool:return true
	func has_mirror_assignments() -> bool:return false
	func menu_for(_slot:int):return null
	func _flash(_line:String):pass
	func _layout(_changed:bool):pass
	func _refresh_menu_pause():pass
	func all_pets() -> Array:return players.map(func(s):return s.pet)+extra_pets
	func player(slot:int):
		for s in players:
			if s.slot == slot:return s
		return null
	func free_slot() -> int:
		for i in range(1,6):
			if player(i)==null:return i
		return -1
	func make_pet(n:String,at:Vector3,slot:int) -> Pet:
		var p := Pet.new()
		p.setup(Characters.named(n),"p%d_" % slot)
		add_child(p)
		p.global_position = at
		p.controlled = true
		p.forced = {"move":Vector3.ZERO}
		p.next_fidget = 10000.
		p.next_idle_fart = 10000.
		return p
	func join(slot:int,device:=-1):
		var s := Seat.new()
		s.slot = slot
		s.remote = device >= 300
		s.pet = make_pet("Stiffles" if slot==1 else "Larry",Vector3(float(slot)*6.,.2,0.),slot)
		players.append(s)
		add_child(s.view);add_child(s.tag)
		if slot==1:stiffles=s.pet
		return s
	func leave(s) -> void:
		players.erase(s)
		if is_instance_valid(s.pet):s.pet.queue_free()
		s.view.queue_free();s.tag.queue_free()
	func puppet_pet(n:String) -> Pet:
		for p:Pet in all_pets():
			if p.char_name==n:return p
		var p := make_pet(n,Vector3.ZERO,1)
		p.puppet=true;p.controlled=false;extra_pets.append(p)
		return p
	func become_guest(n:String) -> void:
		guest=true
		var s=player(1)
		var original:Pet=s.pet
		var p:=puppet_pet(n)
		if p!=original:
			extra_pets.erase(p)
			original.controlled=false;original.puppet=true
			extra_pets.append(original);s.pet=p
		for actor:Pet in all_pets():actor.puppet=true
		p.controlled=true
	func stop_being_guest():guest=false

func _ready() -> void:run.call_deferred()
func check(ok:bool,line:String) -> void:
	if ok:passed+=1
	else:failed+=1
	print("LAN LOOP ENET ","PASS " if ok else "FAIL ",line)

func mark(n:String) -> void:
	var f:=FileAccess.open(sync_dir.path_join(n),FileAccess.WRITE)
	f.store_string(n)
func exists(n:String) -> bool:return FileAccess.file_exists(sync_dir.path_join(n))
func wait_for(c:Callable,seconds:=10.) -> bool:
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000.:
		await get_tree().process_frame
	return c.call()

func setup() -> void:
	board=Board.new();board.name="Main";get_tree().root.add_child(board)
	board.level=World.new();board.add_child(board.level)
	var floor_:=StaticBody3D.new()
	var hit:=CollisionShape3D.new();var box:=BoxShape3D.new()
	box.size=Vector3(220.,.2,220.);hit.shape=box;hit.position.y=-.1;floor_.add_child(hit)
	board.level.add_child(floor_)
	board.join(1)
	net=NetCoop.new().setup(board);board.net=net;board.add_child(net)

func admitted_loop(p:Pet,clip:String) -> bool:
	return p.cur_anim==clip and p._lan_loop_motion.target_clip==clip and p._lan_loop_motion._speed_owner==p.anim

func run() -> void:
	role=OS.get_environment("MOTION_LAN_ROLE");sync_dir=OS.get_environment("MOTION_LAN_SYNC")
	get_tree().root.get_node("Game").reset()
	setup();await get_tree().physics_frame
	if role=="host":
		check(net.host(),"real host binds ENet");mark("server")
		var joined:=await wait_for(func():return board.player(2)!=null and net.snow_remote_ready(2) and not net.dungeon_wire.peers.is_empty())
		check(joined,"authenticated resident guest hello and fresh input")
		if not joined:get_tree().quit(2);return
		var p:Pet=board.player(2).pet
		check(await wait_for(func():return p.is_on_floor() and not p.network_loop_motion_row().is_empty()),"authoritative remote Pet has actual admitted ground loop")
		mark("walk")
		check(await wait_for(func():return p.cur_anim=="walk" and not p.network_loop_motion_row().is_empty()),"host real guest walking input produces native gait")
		check(await wait_for(func():return exists("guest_walk")),"guest receives ordinary walk")
		mark("run")
		check(await wait_for(func():return p.cur_anim=="run" and not p.network_loop_motion_row().is_empty() and bool(p.network_loop_motion_row()[4])),"host actual native stride transition carries phase")
		check(await wait_for(func():return exists("guest_run")),"guest actual native run phase/rate")
		mark("reverse")
		check(await wait_for(func():return p.facing.z<-.5 and p.cur_anim=="run"),"host receives real reversal input")
		check(await wait_for(func():return exists("guest_reverse")),"guest receives native reversal and gait")
		# Hold only the authoritative player snapshot clock for a bounded
		# testing gap; input and ENet remain live.
		net.send_t=.85
		mark("gap")
		check(await wait_for(func():return exists("guest_gap")),"guest observes deliberate snapshot gap")
		net.send_t=0.
		check(await wait_for(func():return exists("guest_resumed")),"guest resumes on fresh real snapshots")
		mark("stop")
		check(await wait_for(func():return p.cur_anim=="idle" and not p.network_loop_motion_row().is_empty()),"host real input release produces native idle")
		check(await wait_for(func():return exists("guest_stop")),"guest has actual idle transition")
		mark("action")
		check(await wait_for(func():return p.scooting and p.network_loop_motion_row().is_empty()),"host real Larry scoot has no ordinary timing row")
		check(await wait_for(func():return exists("guest_action")),"guest original scoot presentation remains")
		mark("release_action")
		check(await wait_for(func():return not p.scooting and p.cur_anim=="idle" and not p.network_loop_motion_row().is_empty()),"host returns to ordinary idle")
		check(await wait_for(func():return exists("guest_idle")),"guest ordinary timing owner returns")
		# Synthetic host visual transport receipt only; actual mapped water contact
		# was independently verified in water_shake_native_qa.
		p._water_shake_motion.state._start(1)
		mark("water")
		check(await wait_for(func():return exists("guest_water")),"guest receives one host water visual event")
		# Test fixture replacement really creates another imported Pet
		# with the same canonical name; no production character API change.
		var old_id:=p.get_instance_id()
		var replacement:=board.make_pet("Larry",p.global_position+Vector3(3.,0.,0.),2)
		board.player(2).pet=replacement
		p.queue_free()
		check(replacement.get_instance_id()!=old_id,"actual new same-name host Pet identity")
		mark("replace")
		check(await wait_for(func():return exists("guest_replace")),"guest observes new source actor ID")
		board.in_cutscene=true
		mark("cutscene")
		check(await wait_for(func():return exists("guest_cutscene")),"cutscene omits ordinary timing row")
		board.in_cutscene=false
		check(await wait_for(func():return exists("guest_final")),"guest ordinary row restored")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"actual authenticated loopback join")
		check(await wait_for(func():return net.is_guest() and exists("walk")),"welcome in resident guest")
		if not net.is_guest():get_tree().quit(2);return
		var p:Pet=board.player(1).pet
		check(p.char_name=="Larry" and p.puppet and not p.model.find_children("*","Skeleton3D",true,false).is_empty(),"actual independent imported Larry guest puppet")
		Input.action_press("p1_down")
		check(await wait_for(func():return admitted_loop(p,"walk")),"guest ordinary walk gets native authority sample")
		mark("guest_walk")
		check(await wait_for(func():return exists("run")),"host schedules actual sprint input")
		Input.action_press("p1_sprint")
		check(await wait_for(func():return admitted_loop(p,"run") and p._lan_loop_motion.target_carry and p._lan_loop_motion.target_rate>1.08),"guest actual run carries authored cycle and real rate")
		check(absf(p.anim.speed_scale-p._lan_loop_motion.target_rate)<.51 and p.network_loop_motion_row().is_empty(),"guest rate bounded, puppet cannot become source authority")
		mark("guest_run")
		check(await wait_for(func():return exists("reverse")),"host schedules guest reversal")
		Input.action_release("p1_down");Input.action_press("p1_up")
		check(await wait_for(func():return admitted_loop(p,"run") and cos(p.model_root.rotation.y)<-.5),"guest native yaw and sprint reverse")
		mark("guest_reverse")
		check(await wait_for(func():return exists("gap")),"host starts deliberate snapshot gap")
		check(await wait_for(func():return p._lan_loop_motion.target_age>MOTION.STALE and p._lan_loop_motion._speed_owner==null,3.),"real ENet snapshot gap releases timing owner")
		mark("guest_gap")
		check(await wait_for(func():return admitted_loop(p,"run") and not p._lan_loop_motion.seed_pending),"fresh real ENet sample resumes with no phase restart")
		mark("guest_resumed")
		check(await wait_for(func():return exists("stop")),"host schedules guest stop")
		Input.action_release("p1_up");Input.action_release("p1_sprint")
		check(await wait_for(func():return admitted_loop(p,"idle")),"guest actual gait-to-idle transition")
		mark("guest_stop")
		check(await wait_for(func():return exists("action")),"host schedules guest action")
		Input.action_press("p1_action")
		check(await wait_for(func():return p.cur_anim=="scoot" and p._lan_loop_motion._speed_owner==null and p._lan_loop_motion.target_serial==0),"original replicated scoot does not inherit ordinary rate")
		mark("guest_action")
		check(await wait_for(func():return exists("release_action")),"host schedules action release")
		Input.action_release("p1_action")
		check(await wait_for(func():return admitted_loop(p,"idle")),"fresh native ordinary idle after scoot")
		var prior_actor:=p._lan_loop_motion.target_actor
		var water_before:int=p._water_shake_motion.droplet_events
		mark("guest_idle")
		check(await wait_for(func():return exists("water") and p._water_shake_motion.droplet_events==water_before+1 and p._water_shake_motion._remote_source==prior_actor),"actual ENet host water visual received once")
		for i in 10:await get_tree().physics_frame
		check(p._water_shake_motion.droplet_events==water_before+1,"repeated ordinary snapshot cannot replay water burst")
		mark("guest_water")
		check(await wait_for(func():return exists("replace") and admitted_loop(p,"idle") and p._lan_loop_motion.target_actor!=prior_actor),"same guest character puppet accepts fresh actual source identity")
		mark("guest_replace")
		check(await wait_for(func():return exists("cutscene") and p._lan_loop_motion._speed_owner==null and p._lan_loop_motion.target_serial==0),"real cutscene snapshot excludes ordinary timing")
		mark("guest_cutscene")
		check(await wait_for(func():return admitted_loop(p,"idle")),"source-inactive cutscene ends and actual idle resyncs")
		mark("guest_final")
		check(await wait_for(func():return exists("done")),"host finishes authoritative test")
	print("LAN LOOP ENET ",role," ",passed,"/",passed+failed)
	net.stop()
	get_tree().quit(1 if failed else 0)
