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
var world_host
var presenter
var runtimes:Array[Node3D]=[]
var house:Node3D
var cave:Node3D
var lower_at:Vector3
var upper_at:Vector3
var guest_at:Vector3
var low_keys:PackedStringArray
var high_keys:PackedStringArray
var camera:Camera3D
var camera_controller:Node3D
func make_board():
	board=Board.new();board.name="Board";root.add_child(board);board.add_child(board.level);board.join(1);board.larry=board.stiffles
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net);net.set_process(false);net.set_physics_process(false)
	if role=="guest":
		camera_controller=load("res://scripts/pet_camera.gd").new().setup(board.player(1).pet,"p1_");board.add_child(camera_controller);camera_controller.set_process(false);camera_controller.set_physics_process(false);camera=camera_controller.cam;camera.make_current();board.player(1).cam=camera_controller;board.player(1).vp=root
func sources()->bool:
	var dir:String=OS.get_environment("LAN_STREAM_DRAFTS")
	var reg:Dictionary=load(dir.path_join("world_stream_checkpoint_registry.draft.res")).get_meta("checkpoint_registry_v1")
	var have_low:=false;var have_high:=false;var have_guest:=false
	for key in reg.pads:
		if not have_low and reg.owners[key][0]=="lower":lower_at=reg.pads[key][0];have_low=true
		if not have_high and reg.owners[key][1]=="high":upper_at=reg.pads[key][1];have_high=true
	for key in reg.pads:
		if reg.owners[key][1]=="high" and reg.pads[key][1].distance_to(upper_at)>120. and reg.pads[key][1].distance_to(lower_at)>120.:guest_at=reg.pads[key][1];have_guest=true;break
	if not have_low or not have_high or not have_guest:print("SOURCE REGISTRY selection missing ",have_low," ",have_high," ",have_guest);return false
	var initial:=lower_at if role=="host" else guest_at
	board.guest_start=guest_at;board.player(1).pet.global_position=initial
	if is_instance_valid(camera_controller):camera_controller.snap()
	for n in ["lower","high"]:
		var draft=load(dir.path_join(n+"-actual-authoring.draft.res"));var plan:Dictionary=draft.get_meta("plan").duplicate(true)
		var raw=load("res://assets/land/lower_slopes.res") if n=="lower" else load(dir.path_join("high-prepared-audit.prepared-draft.res"))
		if n=="lower" and plan.source_sha!=FileAccess.get_sha256("res://assets/land/lower_slopes.res"):return false
		if n=="high" and not load("res://scripts/land/high_prepared_generation.gd").verify_draft(raw):return false
		plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true;plan.auto_interest=false;plan.lead_radius=48.;plan.vertical_lead=40.
		var selected:Dictionary={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":initial,"requires_here":n==("lower" if role=="host" else "high")}],"pins":[],"cameras":[]}
		var provider:Node3D=raw.build_stream_candidate(plan,selected)
		if provider==null:print("SOURCE provider missing ",n);return false
		provider.name=n;board.level.add_child(provider);runtimes.append(provider.get_meta("cell_stream"))
	low_keys=runtimes[0].interested(lower_at,0.);high_keys=runtimes[1].interested(upper_at,0.)
	return not low_keys.is_empty() and not high_keys.is_empty()
func owners()->bool:
	var land=load("res://scripts/world/lantern_land.gd");land.old=load("res://scripts/world/lower_slopes.gd").ground_y
	var town=load("res://scripts/world/lantern_town.gd");var house_row:Array=[]
	for h in town.HOUSES:
		if h[0]=="LanternInn":house_row=h;break
	var authored:Node3D=town._make_house(house_row,land.ground_y);authored.free()
	house=town._make_house(house_row,land.ground_y,{"runtime_admission":true,"expanded_admission":true});board.level.add_child(house)
	if not house.has_method("resident") or house.resident():print("SOURCE house cold unavailable");return false
	var dir:String=OS.get_environment("LAN_STREAM_DRAFTS")
	var artifact=load(dir.path_join("queen_cave_stream_exact.res"));var v=load("res://scripts/valley.gd").new();v._cavern(artifact,true);board.level.add_child(v);cave=v.cave_chamber.rock_stream
	return is_instance_valid(cave) and load("res://scripts/world/verified_world_stream_package.gd").live_cave_payload_matches(artifact,cave._proof,false,cave._mobile_profile) and cave.state==cave.State.COLD
func ready_cells(rt:Node3D,keys:PackedStringArray)->bool:
	return not keys.is_empty() and Array(keys).all(func(k):return rt.state(k)==rt.CellState.READY)
func floor_at(rt:Node3D,at:Vector3)->bool:
	var exclude:Array[RID]=[]
	for p in board.all_pets():exclude.append(p.get_rid())
	var hit:Dictionary=board.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at-Vector3.UP*.35,at-Vector3.UP*2.,1,exclude))
	return not hit.is_empty() and rt.owns_ready_floor(hit.collider,hit.position) and absf(hit.position.y-at.y+1.)<.045
func deep_floor()->Vector3:
	var exclude:Array[RID]=[]
	for n in board.find_children("*","CollisionObject3D",true,false):
		if n!=cave.body:exclude.append(n.get_rid())
	var space:PhysicsDirectSpaceState3D=board.get_world_3d().direct_space_state
	for pair in [Vector2(-27,-20),Vector2(0,-15),Vector2(22,-18),Vector2(-22,-8),Vector2(18,-8)]:
		var origin:Vector3=cave.cave.global_position+Vector3(pair.x,12.,pair.y)
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*30.,1,exclude))
		if not hit.is_empty() and hit.collider==cave.body and int(hit.shape)==1 and hit.normal.y>.55:return hit.position+Vector3.UP
	return Vector3.INF
func make_folk_rows(order:Array)->Dictionary:
	var group:=FolkRows.new();group.main=board;board.add_child(group);board.folk=group
	var result:Dictionary={}
	for k in order:
		# Same authored name and role on different vertical strata; only
		# the immutable origin differentiates these original Npc instances.
		var at:=Vector3(-18,16. if k=="low" else (165. if k=="high" else 252.),-20)
		var n=load("res://scripts/npc.gd").new().setup({"name":"Twin Keeper","role":"local","model":"goat","height":1.,"at":at,"roam":0.,"voice":"ram"},group)
		group.add_child(n);group.all.append(n);n.set_physics_process(false);result[k]=n
	return result

func send_target(peer_id:int,marker:String,target:Vector3)->bool:
	var p=board.player(2).pet;p.global_position=target
	var start:=Time.get_ticks_msec()
	while not exists(marker) and Time.get_ticks_msec()-start<45000:
		var rows:Array=[]
		for item in board.all_pets():rows.append([item.char_name,item.global_position,item.model_root.rotation.y,item.cur_anim,true,"",[],0,[],item.network_death_state()])
		rows[0][6]=[[1,"Stiffles"],[2,"Larry"]];rows[0][7]=root.get_node("Game").honey_for(2)
		# Actual production authority-only snapshot RPC, on real ENet. Only
		# the minimal ordinary actor/wallet fields needed by this scope.
		net.rpc_id(peer_id,"_snapshot",rows,[],"snow",root.get_node("Game").gold_for(2),[])
		for item in board.all_pets():
			var pose:PackedByteArray=item.death_pose_packet()
			if not pose.is_empty():net.rpc_id(peer_id,"_death_pose",item.char_name,item.death_serial,Time.get_ticks_msec(),pose)
		await create_timer(.12).timeout
	return exists(marker)
func wait_target(old:Vector3)->bool:
	return await wait_for(func():return board.player(1).pet.net_pos.is_finite() and not board.player(1).pet.net_pos.is_equal_approx(old),50.)
func run():
	role=OS.get_environment("LAN_STREAM_ROLE");sync_dir=OS.get_environment("LAN_STREAM_SYNC");root.get_node("Game").reset();make_board();await physics_frame
	if role=="guest":
		check(await wait_for(func():return exists("host_sources_ready"),90.),"host source build completes before independent guest source build")
		if failed:quit(2);return
	check(sources() and owners(),"both actual terrain sources plus current real authored house and Queen cave owners")
	if failed:mark(role+"_fail");quit(2);return
	check(await wait_for(func():return runtimes[0].initial_ready() and runtimes[1].initial_ready(),35.),"own local initial native cells certified, distant high cold")
	if failed:mark(role+"_fail");quit(2);return
	print("GUEST NATIVE ",role," host lower ",lower_at," guest old ",guest_at," remote upper ",upper_at)
	if role=="host":
		mark("host_sources_ready")
		root.get_node("Game").restore_wallets({"1":{"gold":2,"honey":1},"2":{"gold":13,"honey":7}})
		world_host=load("res://scripts/world/world_stream_host_candidate.gd").new();board.add_child(world_host);world_host.runtimes.assign(runtimes);world_host.building_owners.assign([house]);world_host.cave_owners.assign([cave]);world_host.admitted=true;world_host.set_physics_process(false)
		check(net.host(),"actual host ENet")
		mark("server")
		check(await wait_for(func():return board.player(2)!=null and net.guests.size()==1,90.),"actual remote P2 attaches to host")
		if failed:quit(2);return
		var peer_id:int=net.guests.keys()[0];var p=board.player(2).pet
		var ferries=load("res://scripts/passenger_dolphin_network.gd").new();ferries._main=board
		check(ferries._stream_rider(p)==2 and ferries._stream_rider(board.player(1).pet)==1,"actual live ENet remote and local seats authenticate original ferry reservation slots")
		var saved_row:Dictionary=net.guests[peer_id];net.guests.erase(peer_id)
		check(ferries._stream_rider(p)==0,"unmapped remote flag cannot reserve ferry arrival")
		net.guests[peer_id]=saved_row;ferries.free()
		p.global_position=upper_at
		world_host._physics_process(.16)
		check(await wait_for(func():return ready_cells(runtimes[1],high_keys),30.),"host real separated P1/P2 union publishes remote upper native cells")
		check(floor_at(runtimes[0],lower_at) and floor_at(runtimes[1],upper_at),"both distinct host seat registered source floors physically ready")
		check(await send_target(peer_id,"upper_guest",upper_at),"guest receives and presents authenticated upper snapshot")
		var aerial:Vector3=cave.cave.global_position+Vector3(0,160.,-15.)
		check(await send_target(peer_id,"aerial_guest",aerial),"authenticated high-altitude same-XZ transit presented without waking cave")
		p.global_position=cave.cave.global_position+Vector3(0,6.,-15.)
		var box:=AABB(p.global_position-Vector3.ONE,Vector3.ONE*2.)
		world_host._owners_ready(box,p)
		check(await wait_for(func():return cave.state==cave.State.READY,30.),"host actual remote P2 wakes original cave deep geometry")
		var deep:=deep_floor();check(deep.is_finite(),"host actual deep cave floor native ray")
		if failed:quit(2);return
		check(await send_target(peer_id,"cave_guest",deep),"guest ready on same original native cave floor")
		var at:Vector3=house.to_global(house.get_meta("sockets").inside);p.global_position=at
		world_host._owners_ready(AABB(at-Vector3.ONE,Vector3.ONE*2.),p)
		check(await wait_for(func():return house.resident(),25.),"host remote P2 wakes exact original house")
		check(await send_target(peer_id,"house_guest",at),"guest receives and presents exact authored house target")
		var extra=board.make_pet("Carl",guest_at);board.extra_pets.append(extra)
		check(await send_target(peer_id,"far_actor_guest",at),"real new third actor packet far from this guest")
		extra.global_position=at+Vector3(.2,0,.2)
		check(await send_target(peer_id,"near_actor_guest",at),"same authenticated third actor returns near guest")
		check(p.die(Vector3.RIGHT) and is_instance_valid(p.death_rig),"actual host Larry native articulated death starts")
		check(await send_target(peer_id,"death_guest",at),"same-tick actual death state/pose reaches streamed guest")
		p._cancel_death()
		check(await send_target(peer_id,"return_guest",lower_at),"authoritative actual Pet death-clear row at registered lower target")
		var npcs:=make_folk_rows(["low","high","absent"])
		var rows:Array=[]
		for k in ["low","high","absent"]:
			var n:Node3D=npcs[k]
			rows.append([n.global_position+Vector3(2,0,0),0.4,"idle",k!="high","",false,n.lan_identity])
		var bound:=Time.get_ticks_msec()+15000
		while not exists("folk_guest") and Time.get_ticks_msec()<bound:
			net.rpc_id(peer_id,"_folk_snapshot",5,0,rows)
			await create_timer(.1).timeout
		check(exists("folk_guest"),"actual keyed NPC rows accepted despite opposite local residency list")
		bound=Time.get_ticks_msec()+15000
		while not exists("duplicate_guest") and Time.get_ticks_msec()<bound:
			net.rpc_id(peer_id,"_folk_snapshot",6,999,[[npcs.low.global_position+Vector3(8,0,0),0.2,"idle",true,"",false,npcs.low.lan_identity]])
			await create_timer(.1).timeout
		check(exists("duplicate_guest"),"actual ambiguous keyed NPC row rejected by guest")
		check(root.get_node("Game").gold_for(2)==13 and root.get_node("Game").honey_for(2)==7,"guest presentation never grants host currency or gameplay")
		mark("done");check(await wait_for(func():return exists("guest_done"),15.),"guest verifies final state before disconnect")
	else:
		check(net.configure_guest_presentation(runtimes,[house],[cave]),"NetCoop binds presenter to actual guest providers")
		presenter=net.guest_presentation()
		check(not presenter.present(.016),"before actual authenticated host connection no guest presentation")
		check(not ready_cells(runtimes[0],low_keys) and not ready_cells(runtimes[1],high_keys),"distant host P1 and upper P2 cells both cold in separate guest world")
		check(await wait_for(func():return exists("server"),60.),"host geometry ready")
		check(net.join("127.0.0.1") and await wait_for(func():return net.is_guest()),"real authenticated guest welcome")
		check(await wait_target(Vector3.INF),"actual authority-only NetCoop snapshot supplies local Larry target")
		if failed:quit(2);return
		var p=board.player(1).pet;var old:Vector3=p.global_position;var target:Vector3=p.net_pos
		var old_eye:=camera.global_position
		check(target.is_equal_approx(upper_at) and p.puppet and p.char_name=="Larry","actual guest own selected puppet matches authoritative high target")
		p._physics_process(.016)
		check(p.global_position.is_equal_approx(old) and p.net_pos.is_equal_approx(target) and camera.global_position.is_equal_approx(old_eye),"first cold destination holds visual pose and rendered camera only, never changes network target")
		var data:Dictionary=presenter.diagnostic();check(not data.request.points.has(lower_at) and data.request.cameras.has(old_eye),"guest prefetch includes held actual viewport camera/target, not distant host P1")
		var submitted:int=presenter.diagnostic().broad_submissions
		for i in 5:p._physics_process(.016)
		check(presenter.diagnostic().broad_submissions<=submitted+1,"repeated same-frame presentation checks bound broad streaming submissions")
		p.set_physics_process(true)
		check(await wait_for(func():return p.global_position.is_equal_approx(target),30.),"automatic Pet physics presents only after own exact upper native cells are ready")
		check(camera.is_current() and camera_controller.target==p and camera_controller._current_target.is_equal_approx(target) and camera.global_position.distance_to(target)<9. and presenter.diagnostic().camera_rebases>=1,"actual current PetCamera restores to newly presented target after native collision ready, never traverses cold gap")
		check(floor_at(runtimes[1],target) and p.global_position.is_equal_approx(target) and not ready_cells(runtimes[0],low_keys),"actual guest collision floor matches upper target; distant host P1 floor still cold")
		await create_timer(.18).timeout
		check(presenter.diagnostic().request.cameras.has(camera.global_position),"actual rebased viewport camera becomes next guest visual interest")
		check(root.get_node("Game").gold_for(2)==13 and root.get_node("Game").honey_for(2)==7,"existing host snapshot personal currency preserved by presentation")
		var accepted:Vector3=p.net_pos;p.net_pos=lower_at
		p._physics_process(.016)
		check(p.global_position.is_equal_approx(target),"local changed net target without new authenticated packet cannot publish")
		p.net_pos=accepted;mark("upper_guest")
		check(await wait_target(target),"next authenticated altitude-only transit target")
		target=p.net_pos
		check(await wait_for(func():return p.global_position.is_equal_approx(target),25.) and cave.state==cave.State.COLD,"same XZ high airborne target does not wake lower cave")
		mark("aerial_guest")
		check(await wait_target(target),"next authenticated deep cave destination")
		target=p.net_pos;old=p.global_position
		p._physics_process(.016)
		check(p.global_position.is_equal_approx(old) and cave.state!=cave.State.COLD,"cold original guest cave keeps old presentation while native hall queues")
		check(await wait_for(func():return p.global_position.is_equal_approx(target),30.),"guest original cave deep owner publishes before puppet presentation")
		check(camera.is_current() and camera_controller._current_target.is_equal_approx(target) and camera.global_position.distance_to(target)<9.,"actual guest camera rebase physically follows the admitted original deep cave")
		check(cave.state==cave.State.READY and cave.status().physical_shape_count==2 and deep_floor().is_equal_approx(target) and p.global_position.is_equal_approx(target),"same actual host deep cave floor and original native resident+deep shapes on guest")
		mark("cave_guest")
		check(await wait_target(target),"next authenticated authored house destination")
		target=p.net_pos;old=p.global_position
		p._physics_process(.016)
		check(p.global_position.is_equal_approx(old) and not house.resident(),"cold original guest house holds visual until exact body publication")
		check(await wait_for(func():return p.global_position.is_equal_approx(target),30.),"guest exact original house body becomes ready")
		check(camera.is_current() and camera_controller._current_target.is_equal_approx(target) and camera.global_position.distance_to(target)<9.,"actual guest camera rebase follows the admitted original house")
		check(house.resident() and PhysicsServer3D.body_get_shape_count(house.body().get_rid())==house._expected_shapes and p.global_position.is_equal_approx(target),"actual native house collision count matches source, original puppet now presents")
		check(ready_cells(runtimes[1],high_keys) and cave.state==cave.State.READY,"prior active physical region/cave retained (no premature eviction)")
		mark("house_guest")
		check(await wait_for(func():return board.extra_pets.any(func(q):return q.char_name=="Carl" and q.net_pos.is_equal_approx(guest_at))),"fresh real NetCoop third puppet is created and receives authenticated row")
		var extra:Node3D=board.extra_pets.filter(func(q):return q.char_name=="Carl")[0]
		check(not extra.model_root.visible and not extra.global_position.is_equal_approx(guest_at),"new far puppet cannot direct-snap or show at cold network position")
		extra.set_physics_process(true);mark("far_actor_guest")
		var near:=target+Vector3(.2,0,.2)
		check(await wait_for(func():return extra.global_position.distance_to(near)<.05 and extra.model_root.visible,20.),"same live third puppet resumes visibility and interpolation only near the admitted guest")
		mark("near_actor_guest")
		check(await wait_for(func():return p.death_active and is_instance_valid(p.death_rig) and p.death_rig.cached_pose.size()>=20 and p._net_death_stamp>0,20.),"actual same-network-tick original Larry death pose buffered until native guest presentation")
		check(p.death_rig.replica and p.death_rig.bodies.is_empty(),"guest articulated corpse visual only, no authority physics")
		mark("death_guest")
		check(await wait_for(func():return not p.death_active and not is_instance_valid(p.death_rig) and p.global_position.is_equal_approx(lower_at),30.),"actual death clear and original direct checkpoint return wait for native destination")
		check(floor_at(runtimes[0],lower_at) and camera_controller._current_target.is_equal_approx(lower_at),"native lower floor and original camera rebase restored")
		var npcs:=make_folk_rows(["high","low"])
		mark("return_guest")
		check(await wait_for(func():return npcs.low.net_pos.is_finite() and npcs.high.net_pos.is_finite(),15.),"actual stable authored NPC keys apply in reversed local list")
		check(npcs.low.net_pos.is_equal_approx(npcs.low.global_position+Vector3(2,0,0)) and npcs.high.net_pos.is_equal_approx(npcs.high.global_position+Vector3(2,0,0)) and npcs.low.visible and not npcs.high.visible and board.folk.all.size()==2,"same-name roles at separate elevations get only their own pose/visibility; absent region cannot remap or spawn")
		var duplicate=load("res://scripts/npc.gd").new().setup({"name":"Twin Keeper","role":"local","model":"goat","height":1.,"at":Vector3(-18,16.,-20),"roam":0.,"voice":"ram"},board.folk)
		board.folk.add_child(duplicate);board.folk.all.append(duplicate);duplicate.set_physics_process(false)
		var real_folk=load("res://scripts/folk.gd").new()
		real_folk.main=board;real_folk.all=[duplicate];real_folk._guest_new_roster(0)
		check(duplicate.puppet and not duplicate.visible and not duplicate.lan_snapshot_seen,"actual new regional roster admission hides/stops guest NPC before matching authoritative row")
		real_folk.free()
		var before:Vector3=npcs.low.net_pos
		mark("folk_guest");await create_timer(1.2).timeout
		check(npcs.low.net_pos.is_equal_approx(before) and duplicate.net_pos==Vector3.INF and not duplicate.visible,"duplicate stable identity never applies either candidate to wrong host row")
		mark("duplicate_guest");check(await wait_for(func():return exists("done"),20.),"host gameplay unchanged")
		net.stop();check(not presenter.present(.016),"disconnected guest cannot submit presentation interest")
		mark("guest_done")
	if net.mode!=net.Mode.OFF:net.stop()
	presenter=null;board.queue_free();await process_frame;await physics_frame
	print("LAN GUEST STREAM ",role," QA ",checks-failed,"/",checks);quit(0 if failed==0 else 1)
